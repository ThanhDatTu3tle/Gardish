## Nhân sự: thuê, cho nghỉ, nhận người được tặng, trả lương theo tuần.
## state.staff = [{ id, role, gift, unpaid, owed, head? }]. "gift" = có sẵn / được tặng (bếp trưởng, đầu bếp mặc định, shipper và bác nông dân T2, cashier T3).
## Lương (luật 13): tối Chủ nhật, kèm bảng thống kê. Nhân viên phục vụ được trả lần lượt (đủ tiền người nào trả người đó);
## các vị trí còn lại trả một lần (đủ tiền mới trả). Người bị nợ lương làm chậm, phụng phịu (unpaid_work_factor);
## trả bù được (staff/pay_back); tới kỳ sau vẫn nợ thì người THUÊ nghỉ việc (người có sẵn / được tặng chỉ làm chậm). Nghỉ việc không làm tụt tier.
extends RefCounted

const Result := preload("res://scripts/sim/result.gd")
const Economy := preload("res://scripts/sim/economy.gd")


static func count(g, role: String) -> int:
	var n := 0
	for p in g.state.staff:
		if p.role == role:
			n += 1
	return n


## Số người tối đa của vị trí ở thời điểm hiện tại.
static func cap(g, role: String) -> int:
	var s: Dictionary = g.state
	var tier: Dictionary = g.content.tiers[s.tier]
	match role:
		"helper":
			return int(tier.helpers_max)
		"chef":
			return int(g.content.kitchens[s.kitchen].chefs)
		"shipper":
			return int(tier.get("shippers_max", 0))
		"gardener":
			if not g.is_unlocked("farm"):
				return 0
			var n := 0
			for lv in g.content.staff.gardener_levels:
				if s.level >= int(lv):
					n += 1
			return n
	var def: Dictionary = g.content.roles[role]
	# Vị trí chỉ có khi được tặng (cashier, bác nông dân): không thuê thêm
	if not def.get("hireable", true):
		return count(g, role)
	if s.rank < int(def.get("min_rank", 1)):
		return 0
	# Bảo vệ vừa bị giang hồ đánh nghỉ: chờ vài ngày mới thuê lại được.
	if role == "guard" and s.day < int(s.story.get("guard_back_day", 0)):
		return 0
	return int(def.get("max", 99))


static func add(g, role: String, gift: bool, head: bool = false) -> Dictionary:
	var crew_cfg: Dictionary = g.content.crew
	var p := {"id": g.state.next_staff_id, "role": role, "gift": gift, "unpaid": 0, "owed": 0,
		"energy": float(crew_cfg.max_energy_by_role.get(role, crew_cfg.max_energy))}
	if head:
		p.head = true
	g.state.next_staff_id += 1
	g.state.staff.append(p)
	g.emit_event("staff/joined", {"role": role, "gift": gift})
	return p


static func hire(g, role: String) -> Dictionary:
	var def: Dictionary = g.content.roles.get(role, {})
	if def.is_empty():
		return Result.fail("staff.unknown_role")
	if not def.get("hireable", true):
		return Result.fail("staff.not_hireable")
	if count(g, role) >= cap(g, role):
		return Result.fail("staff.full")
	if not Economy.pay(g, int(def.hire_cost), "hire/" + role):
		return Result.fail("money.not_enough")
	add(g, role, false)
	return Result.ok()


## Cho nghỉ một người thuê (không cho nghỉ người có sẵn / được tặng).
static func fire(g, role: String) -> Dictionary:
	for i in range(g.state.staff.size() - 1, -1, -1):
		var p: Dictionary = g.state.staff[i]
		if p.role == role and not p.gift:
			g.state.staff.remove_at(i)
			g.emit_event("staff/left", {"role": role, "reason": "fired"})
			return Result.ok()
	return Result.fail("staff.none_to_fire")


## Người nhận lương (theo staff.json gifts_paid).
static func _paid(g, p: Dictionary) -> bool:
	return (not p.gift) or g.content.staff.get("gifts_paid", true)


## Bảng lương tuần: { lines: [{ role, count, wage, sum }], total }.
static func payroll_sheet(g) -> Dictionary:
	var by_role := {}
	var order: Array = []
	var total := 0
	for p in g.state.staff:
		if not _paid(g, p):
			continue
		var wage := int(g.content.roles[p.role].wage)
		if not by_role.has(p.role):
			by_role[p.role] = {"role": p.role, "count": 0, "wage": wage, "sum": 0}
			order.append(p.role)
		by_role[p.role].count += 1
		by_role[p.role].sum += wage
		total += wage
	var lines: Array = []
	for role in order:
		lines.append(by_role[role])
	return {"lines": lines, "total": total}


## Trả lương cả tuần (tối Chủ nhật). Không bao giờ đẩy quán vào nợ.
## Trả nhóm "đội chính" (mọi vị trí trừ phục vụ) một lần trước, rồi tới từng nhân viên phục vụ theo thứ tự vào làm.
static func payroll(g) -> void:
	var sheet := payroll_sheet(g)
	var quit_after := int(g.content.staff.get("quit_after_unpaid", 2))
	var gifts_quit: bool = g.content.staff.get("gifts_can_quit", false)
	var core: Array = []
	var helpers: Array = []
	var core_total := 0
	for p in g.state.staff:
		if not _paid(g, p):
			continue
		if p.role == "helper":
			helpers.append(p)
		else:
			core.append(p)
			core_total += int(g.content.roles[p.role].wage)
	var unpaid: Array = []
	var total_paid := 0
	if g.state.money >= core_total:
		g.state.money -= core_total
		total_paid += core_total
	else:
		unpaid.append_array(core)
	for p in helpers:
		var wage := int(g.content.roles[p.role].wage)
		if g.state.money >= wage:
			g.state.money -= wage
			total_paid += wage
		else:
			unpaid.append(p)
	var leaving: Array = []
	for p in core + helpers:
		if unpaid.has(p):
			p.unpaid += 1
			p.owed += int(g.content.roles[p.role].wage)
			if p.unpaid >= quit_after and (gifts_quit or not p.gift):
				leaving.append(p)
		else:
			p.unpaid = 0
			p.owed = 0
	for p in leaving:
		g.state.staff.erase(p)
		g.emit_event("staff/left", {"role": p.role, "reason": "unpaid"})
	g.emit_event("staff/payroll", {"paid": unpaid.is_empty(), "total": sheet.total, "paid_total": total_paid, "unpaid": unpaid.size(), "lines": sheet.lines})


## Tổng lương đang nợ.
static func owed(g) -> int:
	var total := 0
	for p in g.state.staff:
		total += int(p.get("owed", 0))
	return total


## Trả bù toàn bộ lương đang nợ để giữ người lại.
static func pay_back(g) -> Dictionary:
	var total := owed(g)
	if total <= 0:
		return Result.fail("staff.nothing_owed")
	if not Economy.pay(g, total, "wages/back"):
		return Result.fail("money.not_enough")
	for p in g.state.staff:
		p.unpaid = 0
		p.owed = 0
	g.emit_event("staff/paid_back", {"total": total})
	return Result.ok()


## Hệ số làm việc của một người hôm nay: 0 nếu xin nghỉ (sự kiện), chậm lại nếu đang bị nợ lương.
static func work_factor(g, p: Dictionary) -> float:
	if g.state.event.get("absent", -1) == p.id or float(p.get("energy", 1.0)) <= 0.0:
		return 0.0
	if int(p.get("unpaid", 0)) > 0:
		return float(g.content.staff.get("unpaid_work_factor", 1.0))
	return 1.0
