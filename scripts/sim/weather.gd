## Thời tiết (data/weathers.json): đổi ngẫu nhiên theo trọng số của mùa; mưa ở hạng lề đường thì chỉ bàn có dù mới có khách.
## Trời đẹp thì khách kiên nhẫn hơn, trời xấu thì mau nản (effects.patience, dùng ở customers.gd qua Modifiers).
## Dù cất ở góc bừa bộn; người phục vụ ra lấy, kéo tới bàn rồi bung (service.gd).
## state.weather = { id, left }. state.umbrellas = { owned, open: [id bàn], line: dù bàn ra món đang bung }; người đang kéo dù có worker.umbrella = true
## (worker.line_umbrella = true nếu đó là cây của bàn ra món: có sẵn, không tính vào owned, trong việc của service.gd mang id bàn = LINE).
## Hạng lề đường: mưa mà không bàn nào có dù thì chỉ còn khách mua mang về; ngày mưa chưa đủ dù thì hôm sau mưa thêm một ngày.
extends RefCounted

const Result := preload("res://scripts/sim/result.gd")
const Economy := preload("res://scripts/sim/economy.gd")
const Calendar := preload("res://scripts/sim/calendar.gd")
const Floor := preload("res://scripts/sim/floor.gd")


const LINE := "line"


static func current(g) -> Dictionary:
	return g.content.weathers.get(g.state.weather.id, {})


static func raining(g) -> bool:
	return current(g).get("rain", false)


## Sáng ra: hôm qua mưa mà chưa đủ dù cho mọi bàn thì hôm nay mưa tiếp (chỉ thêm một ngày, không nối mãi).
static func day_start(g) -> void:
	var before: Dictionary = g.state.get("rain", {})
	var rules: Dictionary = g.content.umbrella_rules
	var again: bool = before.get("today", false) and not before.get("again", false) and g.state.rank <= int(rules.get("max_rank", 1)) \
			and int(g.state.umbrellas.owned) < Floor.tables(g).size()
	g.state.rain = {"today": false, "again": again}
	if again:
		g.state.weather = {"id": "rain", "left": float(rules.again_minutes)}
		g.emit_event("weather/again", {})
	else:
		roll(g)


static func roll(g) -> void:
	var season: int = Calendar.date_of(g.content, g.state.day).season
	var was_rain := raining(g)
	var no_rain: bool = g.state.day <= int(g.content.weather_rules.get("no_rain_days", 0))
	var ids: Array = g.content.weathers.keys()
	ids.sort()
	var pool: Array = []
	var total := 0.0
	for id in ids:
		var w: Dictionary = g.content.weathers[id]
		if w.get("rain", false) and (no_rain or was_rain):
			continue
		var weight := float(w.season_weights[season])
		if weight > 0.0:
			pool.append([id, weight])
			total += weight
	var x: float = g.rng.randf() * total
	var pick: String = pool[-1][0]
	for p in pool:
		x -= float(p[1])
		if x < 0.0:
			pick = p[0]
			break
	var d: Array = g.content.weathers[pick].duration
	g.state.weather = {"id": pick, "left": float(g.rng.range_int(int(d[0]), int(d[1])))}
	if g.content.weathers[pick].get("rain", false) != was_rain:
		g.emit_event("weather/changed", {"id": pick})


static func update(g, dt: float) -> void:
	if raining(g):
		g.state.get_or_add("rain", {"today": false, "again": false}).today = true
	g.state.weather.left = float(g.state.weather.left) - dt
	if float(g.state.weather.left) <= 0.0:
		roll(g)


## Hạng lề đường + đang mưa: chỉ ngồi bàn có dù đang dựng.
static func needs_umbrella(g) -> bool:
	return raining(g) and g.state.rank <= int(g.content.umbrella_rules.get("max_rank", 1))


static func table_ok(g, table_id: String) -> bool:
	return not needs_umbrella(g) or g.state.umbrellas.open.has(table_id)


static func buy_umbrella(g) -> Dictionary:
	if g.state.rank > int(g.content.umbrella_rules.get("max_rank", 1)):
		return Result.fail("umbrella.not_needed")
	if int(g.state.umbrellas.owned) >= Floor.tables(g).size():
		return Result.fail("umbrella.full")
	if not Economy.pay(g, int(g.content.umbrella_rules.price), "umbrella"):
		return Result.fail("money.not_enough")
	g.state.umbrellas.owned = int(g.state.umbrellas.owned) + 1
	return Result.ok()


## Số dù đang gấp, còn nằm ở góc bừa bộn.
static func stored(g) -> int:
	var held: int = g.state.restaurant.workers.filter(func(w): return w.get("umbrella", false) and not w.get("line_umbrella", false)).size()
	return maxi(0, int(g.state.umbrellas.owned) - g.state.umbrellas.open.size() - held)


## Bàn nên che trước: bàn đang có khách, rồi tới bàn trống. Rỗng = bàn nào cũng có dù (hoặc có người lo rồi).
static func next_table(g, skip: Dictionary = {}) -> String:
	var bare: Array = Floor.tables(g).map(func(t): return t.id).filter(func(id): return not g.state.umbrellas.open.has(id) and not skip.has(id))
	for id in bare:
		if g.state.restaurant.parties.any(func(p): return p.table == id):
			return id
	return bare[0] if not bare.is_empty() else ""


## Sáng ra hoặc lên hạng: dù về hết góc bừa bộn.
static func put_away(g) -> void:
	g.state.umbrellas.open = []
	g.state.umbrellas.line = false
	for w in g.state.restaurant.workers:
		w.umbrella = false
		w.line_umbrella = false
		if w.task.get("kind", "") == "umbrella":
			w.task = {}
		w.queue = w.queue.filter(func(t): return t.kind != "umbrella")


## Dựng / thu dù ở một bàn (người phục vụ làm khi tới bàn).
static func set_open(g, table_id: String, open: bool) -> bool:
	if table_id == LINE:
		g.state.umbrellas.line = open
		return true
	var list: Array = g.state.umbrellas.open
	if open:
		if list.has(table_id):
			return false
		list.append(table_id)
	else:
		list.erase(table_id)
	return true
