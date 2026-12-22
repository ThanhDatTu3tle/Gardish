## Thực đơn: học món (cấp + xu, đúng hạng quán), bật / tắt món đang bán, món ngày lễ.
## state.menu = { unlocked: [id], active: [id], festival: [id món lễ đã học] }.
## Món ngày lễ (luật 2.3): phải học (học một lần dùng mãi), chỉ bán trong mùa lễ, giá = price_mul × món đắt nhất đang bán.
extends RefCounted

const Result := preload("res://scripts/sim/result.gd")
const Economy := preload("res://scripts/sim/economy.gd")
const Inventory := preload("res://scripts/sim/inventory.gd")
const Modifiers := preload("res://scripts/sim/modifiers.gd")
const Calendar := preload("res://scripts/sim/calendar.gd")

const FEST_DIFFICULTY := 20


## Định nghĩa món (món thường hoặc món ngày lễ).
static func def(g, id: String) -> Dictionary:
	if g.content.recipes.has(id):
		return g.content.recipes[id]
	return g.content.fest_dishes.get(id, {})


## Món có sẵn khi vào ván (hạng 1, cấp 1, 0 xu).
static func starting(content, line_id: String) -> Array:
	var out: Array = []
	for id in content.recipes_for(line_id):
		var r: Dictionary = content.recipes[id]
		if int(r.rank) == 1 and int(r.unlock.level) <= 1 and int(r.unlock.cost) == 0:
			out.append(id)
	return out


## Lên hạng: món 0 xu của hạng mới (và đã đủ cấp) tự có, như bản cũ.
static func auto_unlock(g) -> void:
	for id in g.content.recipes_for(g.state.line):
		var r: Dictionary = g.content.recipes[id]
		if int(r.rank) <= g.state.rank and int(r.unlock.cost) == 0 and int(r.unlock.level) <= g.state.level and not g.state.menu.unlocked.has(id):
			g.state.menu.unlocked.append(id)
			g.state.menu.active.append(id)


static func learn(g, recipe_id: String) -> Dictionary:
	if g.content.fest_dishes.has(recipe_id):
		return _learn_festival(g, recipe_id)
	var r: Dictionary = g.content.recipes.get(recipe_id, {})
	if r.is_empty() or r.line != g.state.line:
		return Result.fail("menu.unknown")
	if g.state.menu.unlocked.has(recipe_id):
		return Result.fail("menu.known")
	var miss: Array = []
	if g.state.rank < int(r.rank):
		miss.append({"key": "rank", "need": r.rank, "have": g.state.rank})
	if g.state.level < int(r.unlock.level):
		miss.append({"key": "level", "need": r.unlock.level, "have": g.state.level})
	if not miss.is_empty():
		return Result.fail("req.missing", miss)
	if not Economy.pay(g, int(r.unlock.cost), "learn/" + recipe_id):
		return Result.fail("money.not_enough")
	g.state.menu.unlocked.append(recipe_id)
	g.state.menu.active.append(recipe_id)
	g.emit_event("menu/learned", {"recipe": recipe_id})
	return Result.ok()


static func _learn_festival(g, id: String) -> Dictionary:
	var d: Dictionary = g.content.fest_dishes[id]
	if g.content.festival_by_id[d.festival].country != g.state.country:
		return Result.fail("menu.unknown")
	if g.state.menu.festival.has(id):
		return Result.fail("menu.known")
	if not Economy.pay(g, int(g.content.festival_dishes.get("learn_cost", 0)), "learn/" + id):
		return Result.fail("money.not_enough")
	g.state.menu.festival.append(id)
	g.emit_event("menu/learned", {"recipe": id, "festival": true})
	return Result.ok()


static func toggle(g, recipe_id: String, on: bool) -> Dictionary:
	if not g.state.menu.unlocked.has(recipe_id):
		return Result.fail("menu.not_learned")
	var active: Array = g.state.menu.active
	if on and not active.has(recipe_id):
		active.append(recipe_id)
	elif not on:
		if active.size() <= 1 and active.has(recipe_id):
			return Result.fail("menu.need_one")
		active.erase(recipe_id)
	return Result.ok()


## Món ngày lễ đã học và đang trong mùa lễ.
static func festival_on_sale(g) -> Array:
	var out: Array = []
	for id in g.state.menu.festival:
		if Calendar.in_window(g, g.content.fest_dishes[id].festival):
			out.append(id)
	return out


## Món đang bán mà kho còn đủ nguyên liệu cho `times` phần (kể cả món ngày lễ đang mùa).
static func available(g, times: int = 1) -> Array:
	var out: Array = []
	for id in g.state.menu.active + festival_on_sale(g):
		if Inventory.has_all(g, def(g, id).ingredients, times):
			out.append(id)
	return out


## Giá bán một món hôm nay: giá gốc × món hợp mùa × hệ số tier. Món ngày lễ = price_mul × món đắt nhất đang bán.
static func price(g, id: String) -> int:
	var base: float
	if g.content.fest_dishes.has(id):
		var top := 0.0
		for rid in g.state.menu.active:
			top = maxf(top, float(g.content.recipes[rid].price))
		base = top * float(g.content.festival_dishes.get("price_mul", 1.0))
	else:
		var r: Dictionary = g.content.recipes[id]
		base = float(r.price)
		if r.has("seasons") and r.seasons.has(Calendar.date_of(g.content, g.state.day).season):
			base *= float(g.content.season_bonus)
	return int(round(base * Modifiers.dish_price(g)))


static func difficulty(g, id: String) -> int:
	return int(def(g, id).get("difficulty", FEST_DIFFICULTY))
