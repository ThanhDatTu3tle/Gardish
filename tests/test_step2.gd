extends "res://tests/test_case.gd"

const Crew := preload("res://scripts/sim/crew.gd")
const Customers := preload("res://scripts/sim/customers.gd")
const Inventory := preload("res://scripts/sim/inventory.gd")
const Market := preload("res://scripts/sim/market.gd")
const Kitchen := preload("res://scripts/sim/kitchen.gd")
const Menu := preload("res://scripts/sim/menu.gd")
const Weather := preload("res://scripts/sim/weather.gd")
const Floor := preload("res://scripts/sim/floor.gd")
const Arrange := preload("res://scripts/sim/arrange.gd")


func _quiet_tick(g, minutes: float) -> void:
	var t := 0.0
	while t < minutes:
		g.state.restaurant.spawn_in = 1.0e9
		g.state.restaurant.since_spawn = 0.0
		g.tick(0.5)
		t += 0.5


func _end_day(g) -> void:
	g.state.minute = int(g.content.balance.time.close_minute)
	g.state.phase = "closed"
	ok(g.dispatch({"type": "day/next"}), "sang ngày")


# ---------- năng lượng ----------

func test_chefs_tire_and_faint() -> void:
	var g = new_game()
	g.state.minute = 400
	for i in 40:
		Kitchen.add_order(g, 999, "banh_bao")
	# 400 → 700: chưa tới nghỉ trưa (ăn là hồi sức). Món ra quầy được lấy đi ngay để bếp không phải chờ.
	for i in 600:
		g.state.restaurant.spawn_in = 1.0e9
		g.tick(0.5)
		for o in g.state.restaurant.orders:
			if o.state == "ready":
				o.state = "served"
	for p in g.state.staff:
		eq(float(p.energy), 0.0, "đầu bếp nấu 15 món (2 sức / món) là xỉu")
	var left := Kitchen.count(g, "queued")
	_quiet_tick(g, 40)
	eq(Kitchen.count(g, "queued"), left, "xỉu thì bếp ngừng")
	g.state.money = 1000
	ok(g.dispatch({"type": "crew/revive", "who": str(g.state.staff[0].id)}))
	eq(g.state.money, 950, "bồi dưỡng lần đầu 50 xu")
	eq(float(g.state.staff[0].energy), 15.0, "hồi nửa sức")
	ok(g.dispatch({"type": "crew/revive", "who": str(g.state.staff[1].id)}))
	eq(g.state.money, 875, "lần sau +25")


func test_lunch_and_hungry_morning() -> void:
	var g = new_game()
	g.state.minute = 740
	g.state.crew.player = 10.0
	g.state.money = 1000
	_quiet_tick(g, 15)
	check(g.state.crew.meal.who.has("player"), "hết ca sáng mở bảng gọi món")
	_quiet_tick(g, 35)
	check(float(g.state.crew.player) >= 50.0 - 0.01, "quá giờ: game tự chọn, ăn tới no")
	check(g.state.money < 1000, "trả tiền ăn")
	var money: int = g.state.money
	g.state.minute = 1280
	g.state.money = 0
	_quiet_tick(g, 15)
	_quiet_tick(g, 200)
	ok(g.dispatch({"type": "day/next"}))
	eq(float(g.state.crew.player), 30.0, "tối nhịn đói, sáng còn 60% sức")


# ---------- thời tiết + dù ----------

func test_rain_needs_umbrella_on_cart() -> void:
	var g = new_game()
	g.state.weather = {"id": "rain", "left": 1.0e9}
	g.state.umbrellas.line = true   # dù bàn ra món coi như lo xong, thử riêng ở test khác
	g.state.minute = 400
	var come := 0
	for i in 60:
		var guest: Dictionary = Customers.spawn(g)
		if not guest.is_empty():
			come += 1
			check(guest.takeaway, "mưa, không dù: chỉ có khách mua mang về")
			g.state.restaurant.parties.clear()
	check(come > 5 and come < 40, "khách ngồi lại mất hẳn chứ không đổi thành mang về: %d / 60" % come)
	g.state.money = 1000
	for i in 3:
		ok(g.dispatch({"type": "umbrella/buy"}))
	eq(g.state.money, 100, "300 xu một cây")
	fails(g.dispatch({"type": "umbrella/buy"}), "umbrella.full", "tối đa bằng số bàn")
	ok(g.dispatch({"type": "service/umbrella", "table": "four_1", "open": true}))
	for i in 30:
		g.tick(0.5)
	check(g.state.umbrellas.open.has("four_1"), "dựng dù ở bàn bốn")
	var p: Dictionary = Customers.spawn(g, "table")
	eq(p.table, "four_1", "chỉ ngồi bàn có dù")


func test_no_rain_in_first_week() -> void:
	var g = new_game()
	var wet := 0
	for day in range(1, 60):
		g.state.day = day
		for i in 12:
			g.state.weather = {"id": "cloudy", "left": 0.0}
			Weather.roll(g)
			if Weather.raining(g):
				check(day > 7, "mưa ngay ngày %d" % day)
				wet += 1
	check(wet > 20, "từ tuần 2 có mưa: %d lần" % wet)


func test_weather_changes_patience() -> void:
	var left := {}
	for id in ["breeze", "sunny", "cloudy", "windy", "heat", "rain", "storm"]:
		var g = new_game()
		g.state.weather = {"id": id, "left": 1.0e9}
		g.state.minute = 400
		g.state.umbrellas = {"owned": 3, "open": ["four_1", "pair_1", "pair_2"]}
		var p: Dictionary = Customers.spawn(g, "table")
		p.phase = "wait_menu"
		var before: float = p.patience
		g.tick(20.0)
		left[id] = before - float(p.patience)
	for id in ["breeze", "sunny"]:
		check(left[id] < left.cloudy, "%s: tụt chậm hơn trời mây" % id)
	for id in ["windy", "heat", "rain", "storm"]:
		check(left[id] > left.cloudy, "%s: tụt nhanh hơn trời mây" % id)


## Dù nằm ở góc bừa bộn: nhân vật phải ra lấy, kéo tới bàn rồi mới bung; tạnh thì đem về cất.
func test_player_fetches_and_returns_umbrella() -> void:
	var g = new_game()
	g.state.minute = 400
	g.state.restaurant.spawn_in = 1.0e9
	g.state.umbrellas.owned = 1
	fails(g.dispatch({"type": "service/umbrella"}), "umbrella.all_done", "tạnh, chưa có dù nào ngoài bàn")
	fails(g.dispatch({"type": "service/umbrella", "table": "pair_1", "open": true}), "umbrella.no_rain")
	g.state.weather = {"id": "rain", "left": 1.0e9}
	g.state.umbrellas.line = true   # dù bàn ra món coi như lo xong, thử riêng ở test khác
	eq(Weather.stored(g), 1)
	ok(g.dispatch({"type": "service/umbrella"}), "chạm góc bừa bộn: tự chọn bàn")
	fails(g.dispatch({"type": "service/umbrella"}), "umbrella.none_left", "chỉ có một cây")
	var me: Dictionary = g.state.restaurant.workers[0]
	var dragged := false
	for i in 120:
		g.tick(0.25)
		if me.get("umbrella", false):
			dragged = true
			eq(g.state.umbrellas.open.size(), 0, "đang kéo thì chưa bung")
			eq(Weather.stored(g), 0, "cây đang kéo không còn ở góc")
	check(dragged, "có đoạn kéo dù đi")
	eq(g.state.umbrellas.open.size(), 1, "bung ở bàn")
	g.state.weather = {"id": "cloudy", "left": 1.0e9}
	g.state.umbrellas.line = false
	ok(g.dispatch({"type": "service/umbrella"}), "tạnh: chạm góc bừa bộn để cất")
	for i in 120:
		g.tick(0.25)
	eq(g.state.umbrellas.open.size(), 0)
	eq(Weather.stored(g), 1, "dù về lại góc")
	# đang kéo mà tạnh thì tự đem về, không bung nữa
	g.state.weather = {"id": "rain", "left": 1.0e9}
	g.state.umbrellas.line = true   # dù bàn ra món coi như lo xong, thử riêng ở test khác
	ok(g.dispatch({"type": "service/umbrella", "table": "pair_2"}))
	while not me.get("umbrella", false):
		g.tick(0.25)
	g.state.weather = {"id": "cloudy", "left": 1.0e9}
	g.state.umbrellas.line = false
	for i in 120:
		g.tick(0.25)
	eq(g.state.umbrellas.open.size(), 0)
	eq(Weather.stored(g), 1)


func test_rain_again_when_short_of_umbrellas() -> void:
	for owned in [2, 3]:
		var g = new_game()
		g.state.minute = 400
		g.state.umbrellas.owned = owned
		g.state.weather = {"id": "rain", "left": 1.0e9}
		_quiet_tick(g, 2)
		_end_day(g)
		eq(g.state.rain.again, owned < 3, "có %d dù cho 3 bàn" % owned)
		if owned < 3:
			check(Weather.raining(g), "thiếu dù: hôm sau mưa tiếp")
			_quiet_tick(g, 2)
			_end_day(g)
			check(not g.state.rain.again, "chỉ mưa thêm một ngày")


func test_line_umbrella_is_automatic() -> void:
	var g = new_game()
	g.state.minute = 400
	g.state.weather = {"id": "rain", "left": 1.0e9}
	g.state.umbrellas.owned = 1
	ok(g.dispatch({"type": "service/umbrella", "table": "pair_1"}), "bấm lấy dù cho bàn trước")
	var me: Dictionary = g.state.restaurant.workers[0]
	var spot := Floor.umbrella_spot(g)
	while not me.get("umbrella", false):
		_quiet_tick(g, 0.5)
	check(me.line_umbrella and Vector2(me.pos[0], me.pos[1]).distance_to(spot) < 0.5, "chạy vào góc bừa bộn lấy dù be trước")
	eq(Weather.stored(g), 1, "cây dù be không tính vào số dù đã mua")
	while not g.state.umbrellas.line:
		_quiet_tick(g, 0.5)
	eq(g.state.umbrellas.open.size(), 0, "che bàn ra món xong mới tới bàn khách")
	_quiet_tick(g, 30)
	eq(g.state.umbrellas.open, ["pair_1"])
	g.state.weather = {"id": "cloudy", "left": 1.0e9}
	_quiet_tick(g, 30)
	check(not g.state.umbrellas.line and not me.umbrella, "tạnh: tự đem dù be về cất")
	eq(g.state.umbrellas.open, ["pair_1"], "dù bàn khách để người chơi tự cất")


func test_messy_corner_only_on_sidewalk_rank() -> void:
	var g = new_game()
	check(Floor.prop_ids(g).has("stack"), "Quán lề đường có góc bừa bộn")
	g.state.rank = 2
	check(not Floor.prop_ids(g).has("stack"), "lên hạng thì hết")
	check(not Arrange.ids(g).has("stack"), "và không còn trong chế độ sắp xếp")


# ---------- chợ ----------

func test_market_by_rank_and_season() -> void:
	var g = new_game()
	g.state.money = 1000
	fails(g.dispatch({"type": "market/buy", "item": "beef", "qty": 1}), "market.not_for_sale", "chợ cóc chỉ bày hàng xe bánh mì cần")
	ok(g.dispatch({"type": "market/buy", "item": "pork", "qty": 1}))
	g.state.rank = 2
	ok(g.dispatch({"type": "market/buy", "item": "beef", "qty": 1}), "chợ bình dân bày đủ hàng hạng 1–2")
	fails(g.dispatch({"type": "market/buy", "item": "steak", "qty": 1}), "market.not_for_sale", "thịt chỉ treo trưng bày")
	fails(g.dispatch({"type": "market/buy", "item": "lemongrass", "qty": 1}), "market.not_for_sale", "sả là hàng chợ đầu mối")
	var cabbage: Dictionary = g.content.items.cabbage
	eq(cabbage.seasons, [0, 2])
	check(is_equal_approx(Market.season_factor(g, cabbage), 0.85), "rau cải mùa Xuân rẻ")
	g.state.day = 22
	check(is_equal_approx(Market.season_factor(g, cabbage), 1.3), "mùa Hạ đắt")
	g.state.day = 64
	check(is_equal_approx(Market.season_factor(g, cabbage), 1.3), "mùa Đông luôn đắt")


# ---------- thực đơn quán ăn + món ngày lễ ----------

func test_eatery_menu() -> void:
	var g = new_game()
	fails(g.dispatch({"type": "menu/learn", "recipe": "pho"}), "req.missing", "phở là món quán ăn")
	g.state.level = 14
	g.state.money = 2000
	ok(g.dispatch({"type": "rank/up"}))
	check(g.state.menu.unlocked.has("egg_rice"), "lên quán có sẵn món 0 xu")
	g.state.money = 1000
	ok(g.dispatch({"type": "menu/learn", "recipe": "pho"}))


func test_festival_dish() -> void:
	var g = new_game()
	var start: int = g.state.festival_starts["1"].vn_tet
	g.state.money = 1000
	ok(g.dispatch({"type": "menu/learn", "recipe": "banh_chung"}), "học bánh chưng")
	eq(g.state.money, 800, "học 200 xu")
	check(Menu.festival_on_sale(g).is_empty(), "chưa tới mùa lễ")
	fails(g.dispatch({"type": "market/buy", "item": "la_dong", "qty": 5}), "market.not_for_sale", "lá dong chỉ bày trong mùa lễ")
	while g.state.day < start - 2:
		_end_day(g)
	eq(Menu.festival_on_sale(g), ["banh_chung"], "2 ngày trước Tết đã bán")
	ok(g.dispatch({"type": "market/buy", "item": "la_dong", "qty": 5}))
	eq(Menu.price(g, "banh_chung"), 75, "giá = 1,5 × món đắt nhất (bánh mì 50)")
	while g.state.day <= start + 2:
		_end_day(g)
	check(Menu.festival_on_sale(g).is_empty(), "hết Tết thôi bán")
	eq(Inventory.count(g, "la_dong"), 0, "lá dong mua dư tự mất")


func test_weekly_utilities_from_eatery() -> void:
	var g = new_game()
	g.state.rank = 2
	g.state.tier = 1
	g.state.festival_starts["1"]["vn_tet"] = 12
	g.state.money = 5000
	while g.state.day < 7:
		_end_day(g)
	_end_day(g)
	eq(g.state.money, 5000 - 800 - 300, "lương 2 đầu bếp + điện nước 300")


func test_player_orders_meals() -> void:
	var g = new_game()
	g.state.minute = 745
	g.state.crew.player = 20.0
	for p in g.state.staff:
		p.energy = 29.0
	g.state.money = 100
	_quiet_tick(g, 6)
	eq(g.state.crew.meal.who, ["player"], "trưa chỉ người mệt mới ăn")
	fails(g.dispatch({"type": "crew/order", "who": str(g.state.staff[0].id), "meal": "mi_y"}), "crew.not_eating")
	ok(g.dispatch({"type": "crew/order", "who": "player", "meal": "ga_ran"}))
	ok(g.dispatch({"type": "crew/order", "who": "player", "meal": "mi_y"}))
	fails(g.dispatch({"type": "crew/order", "who": "player", "meal": "ga_ran"}), "money.not_enough", "không gọi quá tiền đang có")
	ok(g.dispatch({"type": "crew/unorder", "who": "player", "meal": "mi_y"}))
	ok(g.dispatch({"type": "crew/confirm"}))
	eq(g.state.money, 58, "trả 42 xu gà rán")
	eq(float(g.state.crew.player), 42.0, "20 + 22 sức")
	check(g.state.crew.meal.is_empty())


# ---------- tên quán, kiểu xe ----------

func test_shop_name_on_cart_sign() -> void:
	var g = new_game()
	var Shop := load("res://scripts/sim/shop.gd")
	eq(Shop.sign_text(g), "Bánh mì", "chưa đặt tên thì vẫn có chữ Bánh mì")
	ok(g.dispatch({"type": "shop/rename", "name": "  Tu3tle "}))
	eq(Shop.sign_text(g), "Bánh mì Tu3tle")
	ok(g.dispatch({"type": "shop/rename", "name": "bánh mì Cô Ba"}))
	eq(Shop.sign_text(g), "Bánh mì Cô Ba", "gõ dư chữ Bánh mì thì không lặp")
	ok(g.dispatch({"type": "shop/rename", "name": "Một cái tên dài ơi là dài"}))
	check(g.state.shop_name.length() <= Shop.NAME_MAX, "cắt cho vừa bảng")
	ok(g.dispatch({"type": "shop/rename", "name": ""}))
	eq(Shop.sign_text(g), "Bánh mì")
	eq(g.state.cart_skin, "inox")
	ok(g.dispatch({"type": "shop/skin", "skin": "go"}))
	fails(g.dispatch({"type": "shop/skin", "skin": "vàng"}), "cmd.unknown")
