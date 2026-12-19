## Nhân sự: thuê, cho nghỉ, nhận người được tặng, trả lương theo tuần.
## state.staff = [{ id, role, gift, unpaid, head? }]. "gift" = có sẵn / được tặng (bếp trưởng, đầu bếp mặc định, shipper T2, cashier T3).
## Lương (luật 13): trả vào ngày cuối tuần; người không trả được lương bị đánh dấu, tới kỳ sau vẫn thiếu thì nghỉ việc.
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
	return int(g.content.roles[role].get("max", 99))


static func add(g, role: String, gift: bool, head: bool = false) -> Dictionary:
	var p := {"id": g.state.next_staff_id, "role": role, "gift": gift, "unpaid": 0}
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


## Trả lương cả tuần. Trả lần lượt theo thứ tự vào làm; hết tiền thì người còn lại bị nợ lương (không đẩy quán vào nợ).
static func payroll(g) -> void:
	var gifts_paid: bool = g.content.staff.get("gifts_paid", false)
	var quit_after: int = int(g.content.staff.get("quit_after_unpaid", 2))
	var leaving: Array = []
	var total := 0
	for p in g.state.staff:
		if p.gift and not gifts_paid:
			continue
		var wage: int = int(g.content.roles[p.role].wage)
		if g.state.money >= wage:
			g.state.money -= wage
			total += wage
			p.unpaid = 0
		else:
			p.unpaid += 1
			if p.unpaid >= quit_after:
				leaving.append(p)
			else:
				g.emit_event("staff/unpaid", {"id": p.id, "role": p.role})
	for p in leaving:
		g.state.staff.erase(p)
		g.emit_event("staff/left", {"role": p.role, "reason": "unpaid"})
	g.emit_event("staff/payroll", {"total": total})
