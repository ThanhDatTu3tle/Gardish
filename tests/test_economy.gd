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
	var cases := {0: 0, 49: 0, 50: 1, 149: 1, 150: 2, 349: 2, 350: 3, 750: 4, 1550: 5, 99999: 5}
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
	Economy.add_star_points(g, 150)
	eq(g.state.star, 2)
	g.clear_log()
	Economy.on_walkout(g)
	eq(g.state.star, 1, "bỏ về: tụt sao")
	check(g.has_event("star/down"))
	eq(g.state.level, level, "cấp không bao giờ tụt")
	for i in 100:
		Economy.on_walkout(g)
	eq(g.state.star_points, 0, "điểm sao không âm")


func test_bankrupt_and_rescue() -> void:
	var g = new_game()
	Economy.charge(g, 1200)
	eq(g.state.money, -1000)
	check(not g.state.game_over, "nợ đúng 1.000 chưa phá sản")
	Economy.charge(g, 1)
	check(g.state.game_over, "nợ quá 1.000 là phá sản")
	fails(g.dispatch({"type": "tier/up"}), "game.over")
	ok(g.dispatch({"type": "reward/grant", "kind": "rescue"}), "cứu bằng quảng cáo")
	check(not g.state.game_over)
	Economy.charge(g, 5000)
	fails(g.dispatch({"type": "reward/grant", "kind": "rescue"}), "reward.used_up", "chỉ cứu 1 lần")


func test_pay_never_goes_into_debt() -> void:
	var g = new_game()
	check(not Economy.pay(g, 201), "mua không được nợ")
	eq(g.state.money, 200)
