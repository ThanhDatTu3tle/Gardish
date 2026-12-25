extends "res://tests/test_case.gd"

const Customers := preload("res://scripts/sim/customers.gd")
const Inventory := preload("res://scripts/sim/inventory.gd")
const Market := preload("res://scripts/sim/market.gd")
const Kitchen := preload("res://scripts/sim/kitchen.gd")
const Bot := preload("res://scripts/sim/bot.gd")
const Floor := preload("res://scripts/sim/floor.gd")


## Chạy đồng hồ (không cho khách lạ tới) tới khi điều kiện đúng hoặc hết `limit` phút.
func _until(g, cond: Callable, limit: float = 120.0) -> bool:
	var t := 0.0
	while t < limit:
		if cond.call():
			return true
		g.state.restaurant.spawn_in = 1.0e9
		g.state.restaurant.since_spawn = 0.0
		g.tick(0.5)
		t += 0.5
	return cond.call()


func _open(g) -> void:
	g.state.minute = 400
	g.state.restaurant.spawn_in = 1.0e9


func test_full_service_loop() -> void:
	var g = new_game()
	_open(g)
	g.state.star_points = 0
	var p: Dictionary = Customers.spawn(g, "table")
	eq(p.phase, "walking", "có bàn trống thì đi vào ngồi, chưa đòi menu")
	check(p.table != "")
	check(_until(g, func(): return p.phase == "wait_menu"), "ngồi xuống rồi mới chờ menu")
	ok(g.dispatch({"type": "service/menu", "party": p.id}))
	check(_until(g, func(): return p.phase == "wait_order"), "mang menu, khách xem xong")
	ok(g.dispatch({"type": "service/order", "party": p.id}))
	check(_until(g, func(): return p.phase == "wait_food"), "ghi món")
	eq(p.orders.size(), int(p.size), "mỗi khách một món")
	check(_until(g, func(): return Kitchen.count(g, "ready") == p.orders.size()), "bếp nấu xong ra quầy line")
	var money: int = g.state.money
	for i in int(ceil(p.orders.size() / 2.0)):
		ok(g.dispatch({"type": "service/pickup"}))
		ok(g.dispatch({"type": "service/serve", "party": p.id}))
	check(_until(g, func(): return p.phase == "eating"), "bưng đủ món thì ăn")
	check(g.state.star_points > 0 and g.state.xp > 0, "món tới khi thanh còn xanh: có XP và điểm sao")
	var table: String = p.table
	check(_until(g, func(): return Customers.find(g, p.id).is_empty()), "ăn xong trả tiền về")
	check(g.state.money > money, "có tiền bán hàng")
	check(g.state.restaurant.dirty.has(table), "bàn dơ")
	ok(g.dispatch({"type": "service/clean", "table": table}))
	check(_until(g, func(): return g.state.restaurant.dirty.is_empty()), "dọn bàn")


func test_ignored_party_walks_out() -> void:
	var g = new_game()
	_open(g)
	g.state.star_points = 250
	g.state.star = 1
	var p: Dictionary = Customers.spawn(g, "table")
	check(_until(g, func(): return Customers.find(g, p.id).is_empty(), 400), "không ai phục vụ thì bỏ về")
	eq(g.state.star_points, 244, "bỏ về −6 điểm sao")
	eq(g.state.star, 0, "tụt sao")
	eq(g.state.restaurant.stats.walkouts, 1)


func test_out_of_stock_walkout() -> void:
	var g = new_game()
	_open(g)
	g.state.inventory = {}
	var p: Dictionary = Customers.spawn(g, "table")
	_until(g, func(): return p.phase == "wait_menu")
	g.dispatch({"type": "service/menu", "party": p.id})
	_until(g, func(): return p.phase == "wait_order")
	g.clear_log()
	g.dispatch({"type": "service/order", "party": p.id})
	_until(g, func(): return Customers.find(g, p.id).is_empty())
	var reason := ""
	for e in g.events_log:
		if e.name == "party/walkout":
			reason = e.data.reason
	eq(reason, "no_stock", "hết nguyên liệu thì khách bỏ về")


func test_takeaway() -> void:
	var g = new_game()
	_open(g)
	var p: Dictionary = Customers.spawn(g, "takeaway")
	eq([p.size, p.table], [1, "take"], "mua mang về: 1 người")
	check(_until(g, func(): return p.phase == "wait_order"), "đi tới chỗ đứng rồi chờ ghi món")
	g.dispatch({"type": "service/order", "party": p.id})
	_until(g, func(): return Kitchen.count(g, "ready") == 1)
	g.dispatch({"type": "service/pickup"})
	g.dispatch({"type": "service/serve", "party": p.id})
	check(_until(g, func(): return Customers.find(g, p.id).is_empty()), "nhận túi rồi đi")
	check(g.state.restaurant.dirty.is_empty(), "mang về không để bàn dơ")


func test_pass_slots_limit_kitchen() -> void:
	var g = new_game()
	_open(g)
	for i in 10:
		Kitchen.add_order(g, 999, "banh_bao")
	_until(g, func(): return false, 300)
	eq(Kitchen.count(g, "ready"), 6, "quầy line bếp mặc định chứa 6 đĩa")
	eq(Kitchen.count(g, "queued"), 4, "còn lại chờ")


func test_helper_serves_alone() -> void:
	var g = new_game()
	g.state.tier = 1
	g.state.money = 300
	ok(g.dispatch({"type": "staff/hire", "role": "helper"}))
	_open(g)
	var p: Dictionary = Customers.spawn(g, "table")
	check(_until(g, func(): return Customers.find(g, p.id).is_empty(), 300), "nhân viên tự phục vụ từ đầu tới cuối")
	eq(g.state.restaurant.stats.served, 1, "khách ăn xong, không bỏ về")


func test_spoilage_fifo() -> void:
	var g = new_game()
	g.state.inventory = {}
	Inventory.add(g, "bread", 5)
	eq(g.state.inventory.bread[0].exp, 2, "bánh mì để 2 ngày (ngày 1, 2)")
	Inventory.add(g, "flour", 5)
	eq(g.state.inventory.flour[0].exp, 0, "đồ khô không hư")
	g.state.day = 2
	Inventory.add(g, "bread", 3)
	check(Inventory.take(g, "bread", 6), "lấy 6")
	eq(Inventory.count(g, "bread"), 2, "lô cũ dùng trước, còn 2 ở lô mới")
	g.state.day = 4
	Inventory.expire(g)
	eq(Inventory.count(g, "bread"), 0, "quá hạn thì bỏ")
	eq(Inventory.count(g, "flour"), 5)
	eq(Inventory.count(g, "glutinous_rice"), Inventory.INFINITE, "gạo nếp luôn có")


func test_market_and_learning() -> void:
	var g = new_game()
	g.state.money = 1000
	var price: int = Market.total(g, {"pork": 10})
	ok(g.dispatch({"type": "market/buy", "item": "pork", "qty": 10}))
	eq(g.state.money, 1000 - price)
	fails(g.dispatch({"type": "market/buy", "item": "glutinous_rice", "qty": 1}), "market.not_for_sale")
	var r: Dictionary = g.dispatch({"type": "menu/learn", "recipe": "ha_cao"})
	fails(r, "req.missing", "há cảo cần cấp 2")
	g.state.level = 2
	ok(g.dispatch({"type": "menu/learn", "recipe": "ha_cao"}))
	check(g.state.menu.active.has("ha_cao"), "học xong bán luôn")


## Bot chơi 7 ngày bằng đồng hồ thật: quán chạy ổn, không phá sản, ít khách bỏ về.
func test_bot_first_week() -> void:
	var g = new_game("vn_banhmi", 7)
	var memo := {"dishes": 30}
	var served := 0
	var walkouts := 0
	Bot.manage(g, memo)
	for d in 7:
		while g.state.phase == "open":
			Bot.play(g)
			g.tick(1.0)
		served += int(g.state.restaurant.stats.served)
		walkouts += int(g.state.restaurant.stats.walkouts)
		memo.dishes = int(g.state.restaurant.stats.dishes)
		g.dispatch({"type": "day/next"})
		Bot.manage(g, memo)
	check(not g.state.game_over, "không phá sản")
	check(served > 50, "phục vụ được %d nhóm" % served)
	check(walkouts * 5 < served, "khách bỏ về ít (%d / %d)" % [walkouts, served])
	check(g.state.level >= 5, "lên cấp (cấp %d)" % g.state.level)


func test_paths_avoid_tables() -> void:
	var g = new_game()
	g.state.tables = {"six": 0, "four": 2, "pair": 3, "single": 2}
	var door := Floor.vec(Floor.layout(g).door)
	for t in Floor.tables(g):
		for target in [Floor.service_spot(g, t.id), t.pos + Floor.seat_offset(0, t.seats)]:
			var pts: Array = Floor.path(g, door, target)
			var at := door
			for wp in pts:
				var steps := int(at.distance_to(wp) / 0.05)
				for i in range(1, steps):
					var v: Vector2 = at.lerp(wp, float(i) / steps)
					if v.distance_to(target) < 0.5:
						continue
					for r in Floor.obstacles(g):
						var core: Rect2 = r.rect.grow(-Floor.BODY - 0.02)
						check(not core.has_point(Floor.turn(v - r.pos, -r.rot)), "đường tới %s cắt qua vật cản ở %s" % [t.id, v])
				at = wp


func test_bench_slows_queue_patience() -> void:
	var g = new_game()
	g.state.minute = 400
	g.state.money = 1000
	ok(g.dispatch({"type": "bench/buy"}))
	fails(g.dispatch({"type": "bench/buy"}), "bench.owned")
	for t in Floor.tables(g):
		g.state.restaurant.dirty.append(t.id)
	var p: Dictionary = Customers.spawn(g, "table")
	eq(p.phase, "queue")
	var before: float = p.patience
	_until(g, func(): return false, 10)
	check(before - float(p.patience) < 9.0, "ngồi ghế đá: 10 phút chỉ mất khoảng 7,7")
