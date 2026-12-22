## Bếp: đầu bếp nhận món theo thứ tự gọi, nấu xong đặt ra quầy line. Quầy line đầy (pass_slots theo bậc bếp) thì bếp chờ.
## Thời gian nấu = cook_base + độ khó × cook_per_difficulty (phút game = giây thực), chia cho tốc độ đầu bếp
## (bếp trưởng nhanh hơn một chút), hệ số tốc độ nấu (nâng cấp, sự kiện cúp điện) và sức làm việc (nợ lương, xin nghỉ).
## state.restaurant.orders = [{ id, party, recipe, state: queued | cooking | ready | carried | served, progress, chef }]
extends RefCounted

const Modifiers := preload("res://scripts/sim/modifiers.gd")
const Staff := preload("res://scripts/sim/staff.gd")
const Menu := preload("res://scripts/sim/menu.gd")
const Crew := preload("res://scripts/sim/crew.gd")


static func add_order(g, party_id: int, recipe_id: String) -> int:
	var rs: Dictionary = g.state.restaurant
	var id := int(rs.next_order)
	rs.next_order = id + 1
	rs.orders.append({"id": id, "party": party_id, "recipe": recipe_id, "state": "queued", "progress": 0.0, "chef": -1})
	return id


static func cook_time(g, recipe_id: String) -> float:
	var s: Dictionary = g.content.balance.service
	return float(s.cook_base) + float(Menu.difficulty(g, recipe_id)) * float(s.cook_per_difficulty)


static func chef_speed(g, p: Dictionary) -> float:
	return float(g.content.balance.service.head_chef_speed) if p.get("head", false) else 1.0


static func count(g, state_name: String) -> int:
	var n := 0
	for o in g.state.restaurant.orders:
		if o.state == state_name:
			n += 1
	return n


static func update(g, dt: float) -> void:
	var rs: Dictionary = g.state.restaurant
	var slots := int(g.content.kitchens[g.state.kitchen].pass_slots)
	var cook_mod := Modifiers.factor(g, "cook_speed")
	var chefs: Array = []
	for p in g.state.staff:
		if p.role == "chef" and Staff.work_factor(g, p) > 0.0:
			chefs.append(p)
	chefs.sort_custom(func(a, b): return a.get("head", false) and not b.get("head", false))
	for chef in chefs:
		var current: Dictionary = {}
		for o in rs.orders:
			if o.state == "cooking" and int(o.chef) == int(chef.id):
				current = o
				break
		if current.is_empty():
			if count(g, "ready") + count(g, "cooking") >= slots:
				continue
			for o in rs.orders:
				if o.state == "queued":
					current = o
					o.state = "cooking"
					o.chef = chef.id
					break
		if current.is_empty():
			continue
		current.progress = float(current.progress) + dt * chef_speed(g, chef) * cook_mod * Staff.work_factor(g, chef) / cook_time(g, current.recipe)
		if float(current.progress) >= 1.0:
			current.state = "ready"
			current.chef = -1
			current.ready_at = float(g.state.minute)
			Crew.tire(g, chef, "cook_dish")
			g.emit_event("order/ready", {"id": current.id, "recipe": current.recipe})
