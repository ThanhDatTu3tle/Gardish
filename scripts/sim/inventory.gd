## Kho nguyên liệu (luật 14b): không giới hạn sức chứa; hàng tươi hư theo ngày, dùng hàng cũ trước.
## state.inventory = { "<id>": [ { qty, exp } ] } - exp = ngày cuối còn dùng được (0 = không hư). Mua về luôn tươi nguyên.
## Mua hàng ở đâu, giá bao nhiêu: market.gd.
extends RefCounted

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
