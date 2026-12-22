extends "res://tests/test_case.gd"

const Economy := preload("res://scripts/sim/economy.gd")
const Modifiers := preload("res://scripts/sim/modifiers.gd")


## Cho đủ cấp và tiền (đường tắt cho test).
func _boost(g, level: int, money: int) -> void:
	g.state.level = maxi(g.state.level, level)
	g.state.money = money


## Mua bàn tới khi đủ số tối đa của tier hiện tại.
func _fill_tables(g) -> void:
	for kind in g.content.tiers[g.state.tier].tables:
		while int(g.state.tables.get(kind, 0)) < int(g.content.tiers[g.state.tier].tables[kind]):
			g.state.money += 1000
			ok(g.dispatch({"type": "table/buy", "kind": kind}), "mua bàn %s" % kind)


func _missing_keys(r: Dictionary) -> Array:
	var keys: Array = []
	for m in r.get("missing", []):
		keys.append(m.key)
	keys.sort()
	return keys


func test_cart_start() -> void:
	var g = new_game()
	eq([g.state.rank, g.state.tier, g.state.kitchen], [1, 0, 1])
	eq(g.state.tables, {"six": 0, "four": 1, "pair": 2, "single": 0}, "xe: 1 bàn 4 + 2 bàn đôi")
	eq(g.state.staff.size(), 2, "bếp trưởng + 1 đầu bếp")
	check(not g.is_unlocked("farm"), "lề đường khoá Nông trại")
	fails(g.dispatch({"type": "lot/clear"}), "lot.need_rank", "lề đường khoá đất hoang")
	fails(g.dispatch({"type": "staff/hire", "role": "helper"}), "staff.full", "lề đường chưa thuê phục vụ")


func test_rank_up_to_shop_and_site_choice() -> void:
	var g = new_game()
	var r: Dictionary = g.dispatch({"type": "rank/up"})
	fails(r, "req.missing")
	eq(_missing_keys(r), ["level", "pay"], "thiếu cấp 12 và 2.000 xu")
	_boost(g, 12, 2500)
	ok(g.dispatch({"type": "rank/up"}))
	eq([g.state.rank, g.state.tier, g.state.money], [2, 1, 500], "trả 2.000 xu")
	eq(int(g.state.tables.four), 2, "tặng 1 bàn 4")
	var cards: Array = g.state.site_offer.cards
	eq(cards.size(), 3, "3 thẻ mặt bằng")
	var unique := {}
	for id in cards:
		unique[id] = true
		eq(g.content.sites[id].country, "vn")
		eq(int(g.content.sites[id].rank), 2)
	eq(unique.size(), 3, "3 thẻ khác nhau")
	fails(g.dispatch({"type": "tier/up"}), "site.choose_first", "phải chọn mặt bằng trước")


func test_site_reroll_once_per_card() -> void:
	var g = new_game()
	_boost(g, 12, 2000)
	ok(g.dispatch({"type": "rank/up"}))
	var first: String = g.state.site_offer.cards[0]
	ok(g.dispatch({"type": "site/reroll", "slot": 0}))
	var after: String = g.state.site_offer.cards[0]
	check(after != first, "đổi ra thẻ khác")
	eq(g.state.site_offer.cards.count(after), 1, "không trùng thẻ đang có")
	fails(g.dispatch({"type": "site/reroll", "slot": 0}), "site.no_reroll", "mỗi thẻ đổi 1 lần")
	ok(g.dispatch({"type": "site/reroll", "slot": 1}), "thẻ khác vẫn còn lượt")
	ok(g.dispatch({"type": "reward/grant", "kind": "site_reroll"}))
	ok(g.dispatch({"type": "site/reroll", "slot": 0}), "lượt thêm từ quảng cáo")
	eq(g.state.bonus_rerolls, 0)
	var pick: String = g.state.site_offer.cards[2]
	ok(g.dispatch({"type": "site/choose", "slot": 2}))
	eq(g.state.site, pick)
	check(g.state.site_offer.is_empty())


func test_tier2_requirements_and_unlocks() -> void:
	var g = new_game()
	_boost(g, 12, 2000)
	ok(g.dispatch({"type": "rank/up"}))
	ok(g.dispatch({"type": "site/choose", "slot": 0}))
	var r: Dictionary = g.dispatch({"type": "tier/up"})
	eq(_missing_keys(r), ["helpers", "level", "lots", "pay"])
	_boost(g, 20, 3000)
	ok(g.dispatch({"type": "staff/hire", "role": "helper"}), "T1 thuê được 1 phục vụ")
	fails(g.dispatch({"type": "staff/hire", "role": "helper"}), "staff.full", "T1 chỉ 1 phục vụ")
	ok(g.dispatch({"type": "lot/clear"}))
	g.state.money = 2000
	ok(g.dispatch({"type": "tier/up"}))
	eq(g.state.tier, 2)
	eq(g.state.money, 0, "trả đúng 2.000 xu")
	check(g.is_unlocked("farm"), "T2 mở Nông trại")
	check(g.is_unlocked("orders"), "T2 mở đơn hàng")
	check(not g.is_unlocked("online_orders"))
	var shippers := 0
	for p in g.state.staff:
		if p.role == "shipper":
			shippers += 1
			check(p.gift, "shipper được tặng")
	eq(shippers, 1)


func test_full_path_to_tier5() -> void:
	var g = new_game()
	_boost(g, 12, 2000)
	ok(g.dispatch({"type": "rank/up"}))
	ok(g.dispatch({"type": "site/choose", "slot": 0}))
	_boost(g, 20, 10000)
	ok(g.dispatch({"type": "staff/hire", "role": "helper"}))
	ok(g.dispatch({"type": "lot/clear"}))
	ok(g.dispatch({"type": "tier/up"}), "lên T2")
	# T3: cấp 30, 4.000 xu, 2 lô, 2 phục vụ, đủ bàn T2
	_boost(g, 30, 10000)
	ok(g.dispatch({"type": "staff/hire", "role": "helper"}))
	ok(g.dispatch({"type": "lot/clear"}))
	var r: Dictionary = g.dispatch({"type": "tier/up"})
	eq(_missing_keys(r), ["tables_full"], "T3 cần mua đủ bàn T2")
	_fill_tables(g)
	g.state.money = 4000
	ok(g.dispatch({"type": "tier/up"}), "lên T3")
	var cashiers := 0
	for p in g.state.staff:
		if p.role == "cashier":
			cashiers += 1
	eq(cashiers, 1, "T3 tặng cashier")
	fails(g.dispatch({"type": "tier/up"}), "tier.need_rank_up", "T4 phải lên Nhà hàng")
	# Nhà hàng: cấp 30, 5.000 xu, đang ở T3
	g.state.money = 5000
	ok(g.dispatch({"type": "rank/up"}), "lên Nhà hàng")
	eq([g.state.rank, g.state.tier], [3, 4])
	eq(g.state.site_offer.rank, 3, "chọn mặt bằng Nhà hàng")
	ok(g.dispatch({"type": "site/choose", "slot": 1}))
	eq(int(g.content.sites[g.state.site].rank), 3)
	eq(g.state.lots, 2, "lô đất đã mở vẫn tính")
	# T5: cấp 40, 7.000 xu, 3 lô, 3 phục vụ, đủ bàn T4
	_boost(g, 40, 10000)
	ok(g.dispatch({"type": "staff/hire", "role": "helper"}))
	ok(g.dispatch({"type": "lot/clear"}))
	_fill_tables(g)
	g.state.money = 7000
	ok(g.dispatch({"type": "tier/up"}), "lên T5")
	eq(g.state.tier, 5)
	fails(g.dispatch({"type": "tier/up"}), "tier.max")
	fails(g.dispatch({"type": "rank/up"}), "rank.max")


func test_kitchen_follows_tier() -> void:
	var g = new_game()
	_boost(g, 44, 99999)
	eq(_missing_keys(g.dispatch({"type": "kitchen/up"})), ["tier"], "bếp đôi cần T2")
	g.state.tier = 2
	ok(g.dispatch({"type": "kitchen/up"}))
	ok(g.dispatch({"type": "staff/hire", "role": "chef"}), "bếp đôi: 3 đầu bếp")
	fails(g.dispatch({"type": "staff/hire", "role": "chef"}), "staff.full")
	eq(_missing_keys(g.dispatch({"type": "kitchen/up"})), ["tier"], "bếp lớn cần T3")
	g.state.tier = 3
	ok(g.dispatch({"type": "kitchen/up"}))
	g.state.tier = 4
	ok(g.dispatch({"type": "kitchen/up"}), "bếp công nghiệp cần T4")
	eq(g.content.kitchens[g.state.kitchen].chefs, 6)
	fails(g.dispatch({"type": "kitchen/up"}), "kitchen.max")


func test_stat_upgrade_limited_by_stars() -> void:
	var g = new_game()
	g.state.money = 99999
	var r: Dictionary = g.dispatch({"type": "stat/upgrade", "stat": "waiter_speed"})
	fails(r, "stat.need_star", "0 sao chưa nâng được")
	Economy.add_star_points(g, 250)
	ok(g.dispatch({"type": "stat/upgrade", "stat": "waiter_speed"}), "1 sao: bậc 1")
	eq(g.state.money, 99999 - 500, "bậc 1 giá 500")
	fails(g.dispatch({"type": "stat/upgrade", "stat": "waiter_speed"}), "stat.need_star")
	ok(g.dispatch({"type": "stat/upgrade", "stat": "cook_speed"}), "mỗi chỉ số có bậc riêng")
	check(is_equal_approx(Modifiers.factor(g, "waiter_speed"), 1.08), "+8% mỗi bậc")
	Economy.on_walkout(g)
	eq(g.state.star, 0, "tụt sao")
	eq(int(g.state.stat_levels.waiter_speed), 1, "tụt sao vẫn giữ bậc đã mua")


func test_traffic_modifier() -> void:
	var g = new_game()
	check(is_equal_approx(Modifiers.factor(g, "traffic"), 1.0), "xe, 0 sao: hệ số 1")
	Economy.add_star_points(g, 750)
	g.state.tier = 2
	check(is_equal_approx(Modifiers.factor(g, "traffic"), 1.1 * 1.3 * 1.3), "T2 × 2 sao")
	g.state.site = "vn_corner"
	check(is_equal_approx(Modifiers.factor(g, "traffic"), 1.1 * 1.3 * 1.3 * 1.12), "thêm mặt bằng góc ngã tư")
	check(is_equal_approx(Modifiers.dish_price(g), 1.0), "T2 chưa tăng giá món")
	g.state.tier = 3
	check(is_equal_approx(Modifiers.dish_price(g), 1.03), "T3 giá món +3%")
