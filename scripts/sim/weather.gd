## Thời tiết (data/weathers.json): đổi ngẫu nhiên theo trọng số của mùa; mưa ở hạng lề đường thì chỉ bàn có dù mới có khách.
## state.weather = { id, left }. state.umbrellas = { owned, open: [id bàn] }.
extends RefCounted

const Result := preload("res://scripts/sim/result.gd")
const Economy := preload("res://scripts/sim/economy.gd")
const Calendar := preload("res://scripts/sim/calendar.gd")
const Floor := preload("res://scripts/sim/floor.gd")


static func current(g) -> Dictionary:
	return g.content.weathers.get(g.state.weather.id, {})


static func raining(g) -> bool:
	return current(g).get("rain", false)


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


## Dựng / thu dù ở một bàn (người phục vụ làm khi tới bàn).
static func set_open(g, table_id: String, open: bool) -> bool:
	var list: Array = g.state.umbrellas.open
	if open:
		if list.has(table_id) or list.size() >= int(g.state.umbrellas.owned):
			return false
		list.append(table_id)
	else:
		list.erase(table_id)
	return true
