extends "res://tests/test_case.gd"

const Economy := preload("res://scripts/sim/economy.gd")


func test_xp_curve() -> void:
	var c = content()
	eq(Economy.xp_for_level(c, 1), 50)
	eq(Economy.xp_for_level(c, 4), 400, "50 × 4^1,5")
	eq(Economy.total_xp_to(c, 12), 8957, "tổng XP tới cấp 12 (luật 10.2)")
	check(Economy.total_xp_to(c, 40) < 250000, "cấp 40 phải đạt được trong 1 năm")


func test_add_xp_levels_up() -> void:
	var g = new_game()
	Economy.add_xp(g, 50 + 141 + 10)
	eq(g.state.level, 3, "50 lên cấp 2, 141 lên cấp 3")
	eq(g.state.xp, 10)
	check(g.has_event("level/up"))


func test_star_thresholds() -> void:
	var c = content()
	# Ngưỡng 250, 500, 1.000, 2.000, 4.000 (cộng dồn 250, 750, 1.750, 3.750, 7.750)
	var cases := {0: 0, 249: 0, 250: 1, 749: 1, 750: 2, 1749: 2, 1750: 3, 3750: 4, 7749: 4, 7750: 5, 99999: 5}
	for pts in cases:
		eq(Economy.star_of(c, pts), cases[pts], "%d điểm" % pts)


func test_service_quality() -> void:
	var g = new_game()
	Economy.on_dish_served(g, "green", 50)
	eq(g.state.xp, 25, "xanh: XP = giá × 0,5")
	eq(g.state.star_points, 2)
	Economy.on_dish_served(g, "yellow", 50)
	eq([g.state.xp, g.state.star_points], [25, 2], "vàng: không cộng gì")
	Economy.on_dish_served(g, "red", 50)
	eq([g.state.xp, g.state.star_points], [25, 1], "đỏ: trừ nhẹ điểm sao, không trừ XP")


func test_walkout_drops_star_not_level() -> void:
	var g = new_game()
	Economy.add_xp(g, 1000)
	var level: int = g.state.level
	Economy.add_star_points(g, 750)
	eq(g.state.star, 2)
	g.clear_log()
	Economy.on_walkout(g)
	eq(g.state.star, 1, "bỏ về: tụt sao")
	check(g.has_event("star/down"))
	eq(g.state.level, level, "cấp không bao giờ tụt")
	for i in 200:
		Economy.on_walkout(g)
	eq(g.state.star_points, 0, "điểm sao không âm")


func test_bankrupt_and_rescue() -> void:
	var g = new_game()
	Economy.charge(g, 1200)
	eq(g.state.money, -1000)
	check(not g.state.game_over, "nợ đúng 1.000 chưa phá sản")
	Economy.charge(g, 250)
	check(g.state.game_over, "nợ quá 1.000 là phá sản")
	fails(g.dispatch({"type": "tier/up"}), "game.over")
	ok(g.dispatch({"type": "reward/grant", "kind": "rescue"}), "1 quảng cáo = 100 xu")
	eq(g.state.money, -1150)
	check(g.state.game_over, "vẫn còn nợ quá mức")
	ok(g.dispatch({"type": "reward/grant", "kind": "rescue"}))
	ok(g.dispatch({"type": "reward/grant", "kind": "rescue"}))
	eq(g.state.money, -950)
	check(not g.state.game_over, "xem đủ quảng cáo thì chơi tiếp")
	fails(g.dispatch({"type": "reward/grant", "kind": "rescue"}), "reward.not_needed")


func test_pay_never_goes_into_debt() -> void:
	var g = new_game()
	check(not Economy.pay(g, 201), "mua không được nợ")
	eq(g.state.money, 200)
