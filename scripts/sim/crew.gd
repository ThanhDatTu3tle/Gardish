## Năng lượng của đội (data/crew.json): làm việc tốn sức, hết sức là xỉu (bồi dưỡng mới dậy), nghỉ trưa và tối cả đội ra chợ ăn.
## Sức của người chơi ở state.crew.player; của nhân sự ở từng mục state.staff[].energy.
## state.crew = { player, revives, dinner_ate: [ai đã ăn tối], bill }
extends RefCounted

const Result := preload("res://scripts/sim/result.gd")
const Economy := preload("res://scripts/sim/economy.gd")

const PLAYER := "player"


static func cfg(g) -> Dictionary:
	return g.content.crew


static func max_of(g, role: String) -> int:
	return int(cfg(g).max_energy_by_role.get(role, cfg(g).max_energy))


## Danh sách người trong đội: [{ key, role, ref }] (ref = Dictionary nhân sự, hoặc null cho người chơi).
static func members(g) -> Array:
	var out: Array = [{"key": PLAYER, "role": "player", "ref": null}]
	for p in g.state.staff:
		out.append({"key": str(p.id), "role": p.role, "ref": p})
	return out


static func energy(g, m: Dictionary) -> float:
	return float(g.state.crew.player) if m.ref == null else float(m.ref.get("energy", max_of(g, m.role)))


static func _set_energy(g, m: Dictionary, value: float) -> void:
	var v := clampf(value, 0.0, float(max_of(g, m.role)))
	if m.ref == null:
		g.state.crew.player = v
	else:
		m.ref.energy = v


static func player_ok(g) -> bool:
	return float(g.state.crew.player) > 0.0


## Tốn sức cho một việc. `who` = "player" hoặc Dictionary nhân sự.
static func tire(g, who: Variant, kind: String) -> void:
	var cost := float(cfg(g).cost.get(kind, 0))
	if cost <= 0.0:
		return
	var m := {"key": PLAYER, "role": "player", "ref": null} if typeof(who) == TYPE_STRING else {"key": str(who.id), "role": who.role, "ref": who}
	var before := energy(g, m)
	_set_energy(g, m, before - cost)
	if before > 0.0 and energy(g, m) <= 0.0:
		g.emit_event("crew/fainted", {"who": m.key, "role": m.role})


## Giá bồi dưỡng lần tới hôm nay.
static func revive_cost(g) -> int:
	return int(cfg(g).revive.cost) + int(cfg(g).revive.step) * int(g.state.crew.revives)


static func revive(g, who: String) -> Dictionary:
	for m in members(g):
		if m.key != who:
			continue
		if energy(g, m) > 0.0:
			return Result.fail("crew.not_fainted")
		if not Economy.pay(g, revive_cost(g), "crew/revive"):
			return Result.fail("money.not_enough")
		g.state.crew.revives = int(g.state.crew.revives) + 1
		_set_energy(g, m, float(max_of(g, m.role)) * float(cfg(g).revive.ratio))
		g.emit_event("crew/revived", {"who": who})
		return Result.ok()
	return Result.fail("crew.unknown")


## Bữa ăn của đội (như bản cũ): hết ca sáng / ca tối thì mở bảng gọi món (state.crew.meal) trong order_window phút.
## Người chơi gọi món cho từng người (crew/order, crew/unorder), chốt sớm bằng crew/confirm; quá giờ thì game tự chọn
## cho ai chưa có món (món rẻ mà no, tới khi đầy sức). Trưa ai còn trên 80% sức thì không cần ăn. Tổng không vượt tiền đang có.
## state.crew.meal = { dinner, until, who: [key], orders: { key: [id món] } } (rỗng = không mở).
static func meal_def(g, id: String) -> Dictionary:
	for m in cfg(g).meals:
		if m.id == id:
			return m
	return {}


static func is_meal_open(g) -> bool:
	return not g.state.crew.get("meal", {}).is_empty()


static func open_meal(g, dinner: bool) -> void:
	var who: Array = []
	for m in members(g):
		if dinner or energy(g, m) <= float(max_of(g, m.role)) * float(cfg(g).skip_lunch_above):
			who.append(m.key)
	if who.is_empty():
		return
	g.state.crew.meal = {"dinner": dinner, "until": float(g.state.minute) + float(cfg(g).order_window), "who": who, "orders": {}}
	g.emit_event("crew/meal_open", {"dinner": dinner, "who": who.duplicate()})


## Tổng tiền các món đang gọi.
static func meal_bill(g) -> int:
	var total := 0
	var meal: Dictionary = g.state.crew.get("meal", {})
	for key in meal.get("orders", {}):
		for id in meal.orders[key]:
			total += int(meal_def(g, id).price)
	return total


static func order(g, who: String, meal_id: String) -> Dictionary:
	if not is_meal_open(g):
		return Result.fail("crew.no_meal")
	var meal: Dictionary = g.state.crew.meal
	if not meal.who.has(who):
		return Result.fail("crew.not_eating")
	var d := meal_def(g, meal_id)
	if d.is_empty():
		return Result.fail("crew.unknown_meal")
	if meal_bill(g) + int(d.price) > g.state.money:
		return Result.fail("money.not_enough")
	var list: Array = meal.orders.get(who, [])
	list.append(meal_id)
	meal.orders[who] = list
	return Result.ok()


static func unorder(g, who: String, meal_id: String) -> Dictionary:
	if not is_meal_open(g):
		return Result.fail("crew.no_meal")
	var list: Array = g.state.crew.meal.orders.get(who, [])
	if not list.has(meal_id):
		return Result.fail("crew.not_ordered")
	list.erase(meal_id)
	return Result.ok()


## Chốt bữa ăn: ai chưa gọi thì game tự chọn, cộng sức, trả tiền một lần.
static func close_meal(g) -> int:
	if not is_meal_open(g):
		return 0
	var meal: Dictionary = g.state.crew.meal
	var cheap: Array = cfg(g).meals.duplicate()
	cheap.sort_custom(func(a, b): return float(a.energy) / float(a.price) > float(b.energy) / float(b.price))
	var budget: int = g.state.money - meal_bill(g)
	var ate: Array = []
	var total := 0
	for m in members(g):
		if not meal.who.has(m.key):
			continue
		var list: Array = meal.orders.get(m.key, [])
		var e := energy(g, m)
		if list.is_empty():
			while e < float(max_of(g, m.role)):
				var pick: Dictionary = {}
				for d in cheap:
					if int(d.price) <= budget:
						pick = d
						break
				if pick.is_empty():
					break
				budget -= int(pick.price)
				list.append(pick.id)
				e += float(pick.energy)
		e = energy(g, m)
		for id in list:
			var d := meal_def(g, id)
			e += float(d.energy)
			total += int(d.price)
		if not list.is_empty():
			_set_energy(g, m, e)
			ate.append(m.key)
	Economy.pay(g, total, "crew/meal")
	if meal.dinner:
		g.state.crew.dinner_ate = ate
	g.state.crew.meal = {}
	g.emit_event("crew/meal", {"dinner": meal.dinner, "total": total, "ate": ate.size()})
	return total


## Gọi mỗi bước: quá giờ gọi món thì tự chốt.
static func update(g) -> void:
	if is_meal_open(g) and float(g.state.minute) >= float(g.state.crew.meal.until):
		close_meal(g)


## Sáng ra ngủ dậy đầy sức; tối qua nhịn đói thì chỉ còn 60%.
static func day_start(g) -> void:
	var ate: Array = g.state.crew.get("dinner_ate", [])
	var first_day: bool = g.state.crew.get("first_day", true)
	for m in members(g):
		var ratio := 1.0 if first_day or ate.has(m.key) else float(cfg(g).hungry_wake_ratio)
		_set_energy(g, m, float(max_of(g, m.role)) * ratio)
	g.state.crew.revives = 0
	g.state.crew.first_day = false
	g.state.crew.dinner_ate = []
