## Sự kiện ngẫu nhiên (luật 12): mỗi ngày tối đa 1 sự kiện, từ tuần 2; ngày lễ tỉ lệ thấp hơn.
## Giang hồ chắc chắn tới 1 lần trong tuần 2 (cốt truyện), sau đó ngẫu nhiên; tiền bảo kê tăng mỗi lần tới.
## Có bảo vệ thì giang hồ tới ít hơn, và có thêm lựa chọn "guard": bảo vệ ra mặt, bị đánh rồi nghỉ việc (không mất bàn, không mất tiền).
## state.event = { id, resolved, refused, absent?, confiscated? } - rỗng nếu hôm nay không có sự kiện.
## Hậu quả (hiệu ứng) chỉ trong ngày: chưa xử lý thì `effects`, từ chối thì `refused_effects`, xử lý xong thì hết.
extends RefCounted

const Result := preload("res://scripts/sim/result.gd")
const Economy := preload("res://scripts/sim/economy.gd")
const Staff := preload("res://scripts/sim/staff.gd")


## Gọi lúc bắt đầu mỗi ngày.
static func roll_day(g) -> void:
	g.state.event = {}
	var events: Dictionary = g.content.events
	var b: Dictionary = g.content.balance.events
	if g.state.day == int(g.state.story.get("gangster_day", 0)) and events.has("gangster") and eligible(g, events.gangster):
		_start(g, "gangster")
		return
	if g.state.day < int(b.from_day):
		return
	var chance := float(b.chance)
	if g.state.today_festival != "":
		chance *= float(b.festival_factor)
	if not g.rng.chance(chance):
		return
	var ids: Array = events.keys()
	ids.sort()
	var pool: Array = []
	var weights: Array = []
	var total := 0.0
	for id in ids:
		var def: Dictionary = events[id]
		if not def.get("ready", true) or not eligible(g, def):
			continue
		var w := float(def.weight) * float(def.get("rank_weight", {}).get(str(g.state.rank), 1.0))
		if def.has("guard_role") and Staff.count(g, def.guard_role) > 0:
			w *= float(def.get("guard_weight", 1.0))
		pool.append(id)
		weights.append(w)
		total += w
	if pool.is_empty():
		return
	var r: float = g.rng.randf() * total
	for i in pool.size():
		r -= float(weights[i])
		if r < 0.0 or i == pool.size() - 1:
			_start(g, pool[i])
			return


## Ngày cốt truyện của giang hồ: tung một lần lúc bắt đầu ván.
static func roll_story(g) -> void:
	var gang: Dictionary = g.content.events.get("gangster", {})
	if gang.has("story_days"):
		g.state.story.gangster_day = g.rng.range_int(int(gang.story_days[0]), int(gang.story_days[1]))


static func eligible(g, def: Dictionary) -> bool:
	if g.state.rank < int(def.get("min_rank", 1)):
		return false
	if def.get("needs_staff", false) and _off_candidates(g).is_empty():
		return false
	return true


## Người có thể xin nghỉ: mọi nhân sự trừ bếp trưởng.
static func _off_candidates(g) -> Array:
	var out: Array = []
	for p in g.state.staff:
		if not p.get("head", false):
			out.append(p.id)
	return out


static func _start(g, id: String) -> void:
	var e := {"id": id, "resolved": false, "refused": false}
	if id == "gangster":
		g.state.story.gangster_visits = int(g.state.story.get("gangster_visits", 0)) + 1
	if id == "staff_off":
		e.absent = g.rng.pick(_off_candidates(g))
		e.resolved = true
	g.state.event = e
	g.emit_event("event/started", {"id": id})


## Người chơi xử lý sự kiện hôm nay. choice = "pay" (trả tiền; ăn xin: `amount` ≥ pay_min) hoặc "refuse".
static func resolve(g, choice: String, amount: int = 0) -> Dictionary:
	var e: Dictionary = g.state.event
	if e.is_empty() or e.resolved:
		return Result.fail("event.none")
	var def: Dictionary = g.content.events[e.id]
	match choice:
		"pay":
			var cost: int
			if def.has("pay_min"):
				if amount < int(def.pay_min):
					return Result.fail("event.pay_too_little", [{"key": "pay", "need": def.pay_min, "have": amount}])
				cost = amount
			elif def.has("pay"):
				cost = pay_cost(g, def)
			else:
				return Result.fail("event.nothing_to_do")
			if not Economy.pay(g, cost, "event/" + e.id):
				return Result.fail("money.not_enough")
			e.resolved = true
		"refuse":
			if not def.has("refuse"):
				return Result.fail("event.nothing_to_do")
			e.refused = true
			e.resolved = true
			if def.refuse == "confiscate_table":
				var kinds: Array = []
				for kind in ["single", "pair", "four", "six"]:
					if int(g.state.tables.get(kind, 0)) > 0:
						kinds.append(kind)
				if not kinds.is_empty():
					var kind: String = g.rng.pick(kinds)
					g.state.tables[kind] = int(g.state.tables[kind]) - 1
					e.confiscated = kind
		"guard":
			if not def.has("guard_role") or Staff.count(g, def.guard_role) == 0:
				return Result.fail("event.no_guard")
			for i in range(g.state.staff.size() - 1, -1, -1):
				if g.state.staff[i].role == def.guard_role:
					g.state.staff.remove_at(i)
					break
			g.emit_event("staff/left", {"role": def.guard_role, "reason": "beaten"})
			g.state.story.guard_back_day = g.state.day + int(g.content.staff.get("guard_rehire_days", 0))
			e.resolved = true
			e.guard_beaten = true
		_:
			return Result.fail("event.bad_choice")
	g.emit_event("event/resolved", {"id": e.id, "choice": choice})
	return Result.ok()


## Hiệu ứng đang áp dụng hôm nay.
static func active_effects(g) -> Dictionary:
	var e: Dictionary = g.state.event
	if e.is_empty():
		return {}
	var def: Dictionary = g.content.events[e.id]
	if e.refused:
		return def.get("refused_effects", {})
	if e.resolved:
		return {} if def.has("pay") or def.has("pay_min") or def.has("refuse") else def.get("effects", {})
	return def.get("effects", {})


## Giá phải trả cho sự kiện có giá cố định; giang hồ tăng pay_step mỗi lần tới (lần 1 = pay).
static func pay_cost(g, def: Dictionary) -> int:
	var cost := int(def.get("pay", 0))
	if def.id == "gangster":
		cost += int(def.get("pay_step", 0)) * maxi(0, int(g.state.story.get("gangster_visits", 1)) - 1)
	return cost
