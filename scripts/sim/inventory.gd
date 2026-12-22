## Kho nguyên liệu (luật 14b): không giới hạn sức chứa; hàng tươi hư theo ngày, dùng hàng cũ trước.
## state.inventory = { "<id>": [ { qty, exp } ] } - exp = ngày cuối còn dùng được (0 = không hư). Mua về luôn tươi nguyên.
## Chợ tối giản cho bước 1: giá gốc × dao động mỗi ngày; sạp, hạng chợ, giá theo mùa làm ở bước 2.
extends RefCounted

const Result := preload("res://scripts/sim/result.gd")
const Economy := preload("res://scripts/sim/economy.gd")
const Calendar := preload("res://scripts/sim/calendar.gd")

const INFINITE := 999999


static func _def(g, item: String) -> Dictionary:
	return g.content.items.get(item, {})


static func count(g, item: String) -> int:
	var def := _def(g, item)
	if def.get("infinite", false):
		return INFINITE
	var n := 0
	for b in g.state.inventory.get(item, []):
		n += int(b.qty)
	return n


static func add(g, item: String, qty: int) -> void:
	var def := _def(g, item)
	if qty <= 0 or def.get("infinite", false):
		return
	var shelf := int(g.content.shelf_days.get(def.category, 0))
	var expires: int = 0 if shelf <= 0 else int(g.state.day) + shelf - 1
	var batches: Array = g.state.inventory.get(item, [])
	if not batches.is_empty() and int(batches[-1].exp) == expires:
		batches[-1].qty = int(batches[-1].qty) + qty
	else:
		batches.append({"qty": qty, "exp": expires})
	g.state.inventory[item] = batches


## Lấy hàng, lô cũ trước. false (không lấy gì) nếu không đủ.
static func take(g, item: String, qty: int) -> bool:
	if _def(g, item).get("infinite", false):
		return true
	if count(g, item) < qty:
		return false
	var batches: Array = g.state.inventory.get(item, [])
	var left := qty
	while left > 0 and not batches.is_empty():
		var b: Dictionary = batches[0]
		var used := mini(left, int(b.qty))
		b.qty = int(b.qty) - used
		left -= used
		if int(b.qty) <= 0:
			batches.pop_front()
	if batches.is_empty():
		g.state.inventory.erase(item)
	return true


static func has_all(g, ingredients: Dictionary, times: int = 1) -> bool:
	for item in ingredients:
		if count(g, item) < int(ingredients[item]) * times:
			return false
	return true


static func take_all(g, ingredients: Dictionary) -> bool:
	if not has_all(g, ingredients):
		return false
	for item in ingredients:
		take(g, item, int(ingredients[item]))
	return true


## Đầu ngày: bỏ hàng quá hạn, và nguyên liệu mùa lễ khi đã hết lễ.
static func expire(g) -> void:
	var spoiled := {}
	for item in g.state.inventory.keys():
		var keep: Array = []
		var fest: String = _def(g, item).get("festival", "")
		var fest_over := fest != "" and not Calendar.in_window(g, fest)
		for b in g.state.inventory[item]:
			if fest_over or (int(b.exp) > 0 and int(b.exp) < g.state.day):
				spoiled[item] = int(spoiled.get(item, 0)) + int(b.qty)
			else:
				keep.append(b)
		if keep.is_empty():
			g.state.inventory.erase(item)
		else:
			g.state.inventory[item] = keep
	if not spoiled.is_empty():
		g.emit_event("stock/spoiled", {"items": spoiled})


## Số hàng sắp hư (còn đúng 1 ngày) để giao diện cảnh báo.
static func expiring_soon(g) -> Dictionary:
	var out := {}
	for item in g.state.inventory:
		for b in g.state.inventory[item]:
			if int(b.exp) == g.state.day:
				out[item] = int(out.get(item, 0)) + int(b.qty)
	return out


# ---------- chợ tối giản ----------

## Đầu ngày: tung giá hôm nay cho mọi mặt hàng.
static func roll_prices(g) -> void:
	var swing: Array = g.content.balance.get("market_swing", [0.8, 1.25])
	var prices := {}
	var ids: Array = g.content.items.keys()
	ids.sort()
	for id in ids:
		var def: Dictionary = g.content.items[id]
		if def.get("infinite", false):
			continue
		var f: float = lerpf(float(swing[0]), float(swing[1]), g.rng.randf())
		prices[id] = maxi(1, int(round(float(def.base_price) * season_factor(g, def) * f)))
	g.state.prices = prices


## Rau củ đúng mùa rẻ hơn, trái mùa đắt hơn; mùa Đông vườn nghỉ nên luôn đắt. Hàng không có mùa giữ giá.
static func season_factor(g, def: Dictionary) -> float:
	if not def.has("seasons"):
		return 1.0
	var season: int = Calendar.date_of(g.content, g.state.day).season
	var sp: Dictionary = g.content.season_price
	return float(sp.in) if def.seasons.has(season) and season != 3 else float(sp.off)


## Hàng có bày ở chợ hôm nay không. Chợ cóc (hạng 1) chỉ bày hàng mô hình đang chơi cần; hàng mùa lễ chỉ bày trong mùa lễ.
static func on_sale(g, item: String) -> bool:
	var def := _def(g, item)
	if def.is_empty() or def.get("infinite", false) or def.get("display_only", false):
		return false
	if int(def.get("rank", 1)) > g.state.rank:
		return false
	if def.has("festival"):
		return Calendar.in_window(g, def.festival)
	if g.state.rank == 1:
		for id in g.content.recipes_for(g.state.line):
			var r: Dictionary = g.content.recipes[id]
			if int(r.rank) == 1 and r.ingredients.has(item):
				return true
		return false
	return true


static func price_of(g, item: String) -> int:
	return int(g.state.prices.get(item, _def(g, item).get("base_price", 0)))


static func buy(g, item: String, qty: int) -> Dictionary:
	var def := _def(g, item)
	if def.is_empty():
		return Result.fail("market.unknown_item")
	if qty <= 0:
		return Result.fail("market.bad_qty")
	if not on_sale(g, item):
		return Result.fail("market.not_for_sale")
	if not Economy.pay(g, price_of(g, item) * qty, "market/" + item):
		return Result.fail("money.not_enough")
	add(g, item, qty)
	return Result.ok()
