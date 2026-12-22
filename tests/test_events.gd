extends "res://tests/test_case.gd"

const Modifiers := preload("res://scripts/sim/modifiers.gd")


## Nhảy thẳng tới giờ đóng cửa (bỏ qua khách) rồi sang ngày: test luật theo ngày, không test quán chạy.
func _end_day(g) -> void:
	g.state.minute = int(g.content.balance.time.close_minute)
	g.state.phase = "closed"
	ok(g.dispatch({"type": "day/next"}), "sang ngày")


func _go_to(g, day: int) -> void:
	while g.state.day < day:
		_end_day(g)


func test_no_events_in_first_week_except_story() -> void:
	for s in 10:
		var g = new_game("vn_banhmi", s + 1)
		var story: int = g.state.story.gangster_day
		check(story >= 8 and story <= 14, "giang hồ cốt truyện rơi vào tuần 2 (ngày %d)" % story)
		while g.state.day < 7:
			check(g.state.event.is_empty(), "tuần 1 không có sự kiện (seed %d, ngày %d)" % [s + 1, g.state.day])
			_end_day(g)


func test_story_gangster_and_confiscation() -> void:
	var g = new_game("vn_banhmi", 5)
	_go_to(g, g.state.story.gangster_day)
	eq(g.state.event.get("id"), "gangster", "giang hồ tới đúng ngày cốt truyện")
	var before: Dictionary = g.state.tables.duplicate()
	var traffic := Modifiers.factor(g, "traffic")
	check(traffic < 1.0, "giang hồ làm vắng khách")
	ok(g.dispatch({"type": "event/resolve", "choice": "refuse"}), "không đóng bảo kê")
	var kind: String = g.state.event.confiscated
	eq(int(g.state.tables[kind]), int(before[kind]) - 1, "bị tịch thu 1 bàn")
	g.state.money = 1000
	ok(g.dispatch({"type": "table/buy", "kind": kind}), "mua lại được")
	fails(g.dispatch({"type": "event/resolve", "choice": "pay"}), "event.none", "đã xử lý rồi")


func test_gangster_pay_protection() -> void:
	var g = new_game("vn_banhmi", 5)
	_go_to(g, g.state.story.gangster_day)
	var Events := preload("res://scripts/sim/events.gd")
	g.state.money = Events.pay_cost(g, g.content.events.gangster)
	g.state.weather = {"id": "cloudy", "left": 1.0e9}
	ok(g.dispatch({"type": "event/resolve", "choice": "pay"}), "đóng bảo kê")
	eq(g.state.money, 0)
	check(is_equal_approx(Modifiers.factor(g, "traffic"), 1.0), "trả xong hết ảnh hưởng")


## Có bảo vệ: giang hồ tới ít hơn hẳn.
func test_guard_reduces_gangsters() -> void:
	var g = new_game("vn_banhmi", 11)
	g.state.rank = 2
	g.state.tier = 1
	g.state.money = 500
	ok(g.dispatch({"type": "staff/hire", "role": "guard"}))
	var with_guard := 0
	for i in 200:
		_end_day(g)
		g.state.money = 100000
		if g.state.event.get("id", "") == "gangster":
			with_guard += 1
			g.state.event = {}
	var h = new_game("vn_banhmi", 11)
	h.state.rank = 2
	h.state.tier = 1
	var without := 0
	for i in 200:
		_end_day(h)
		h.state.money = 100000
		if h.state.event.get("id", "") == "gangster":
			without += 1
			h.state.event = {}
	check(with_guard < without, "có bảo vệ ít giang hồ hơn (%d so với %d)" % [with_guard, without])


func test_protection_price_rises() -> void:
	var g = new_game("vn_banhmi", 5)
	var Events := preload("res://scripts/sim/events.gd")
	for visit in 3:
		Events._start(g, "gangster")
		g.state.money = 1000
		ok(g.dispatch({"type": "event/resolve", "choice": "pay"}))
		eq(g.state.money, 1000 - (300 + 100 * visit), "lần %d" % (visit + 1))


func test_guard_takes_the_beating() -> void:
	var g = new_game("vn_banhmi", 5)
	var Events := preload("res://scripts/sim/events.gd")
	Events._start(g, "gangster")
	fails(g.dispatch({"type": "event/resolve", "choice": "guard"}), "event.no_guard", "chưa có bảo vệ")
	g.state.rank = 2
	g.state.tier = 1
	g.state.money = 500
	ok(g.dispatch({"type": "staff/hire", "role": "guard"}))
	var tables: Dictionary = g.state.tables.duplicate()
	g.state.money = 77
	ok(g.dispatch({"type": "event/resolve", "choice": "guard"}), "để bảo vệ ra mặt")
	eq(g.state.tables, tables, "không mất bàn")
	eq(g.state.money, 77, "không mất tiền")
	var guards := 0
	for p in g.state.staff:
		if p.role == "guard":
			guards += 1
	eq(guards, 0, "bảo vệ bị đánh, nghỉ việc")
	g.state.money = 1000
	fails(g.dispatch({"type": "staff/hire", "role": "guard"}), "staff.full", "phải chờ vài ngày mới thuê lại")
	g.state.day += 3
	ok(g.dispatch({"type": "staff/hire", "role": "guard"}), "hết thời gian chờ")


func test_beggar_minimum_and_staying() -> void:
	var g = new_game()
	g.state.event = {"id": "beggar", "resolved": false, "refused": false}
	g.state.money = 200
	fails(g.dispatch({"type": "event/resolve", "choice": "pay", "amount": 30}), "event.pay_too_little", "tối thiểu 50 xu")
	ok(g.dispatch({"type": "event/resolve", "choice": "pay", "amount": 80}), "giúp tuỳ lòng")
	eq(g.state.money, 120)
	g.state.event = {"id": "beggar", "resolved": false, "refused": false}
	ok(g.dispatch({"type": "event/resolve", "choice": "refuse"}))
	check(is_equal_approx(Modifiers.factor(g, "patience"), 0.75), "không giúp: ăn xin ngồi lì, khách mất kiên nhẫn nhanh")


func test_outage_call_electrician() -> void:
	var g = new_game()
	g.state.event = {"id": "outage", "resolved": false, "refused": false}
	check(is_equal_approx(Modifiers.factor(g, "cook_speed"), 0.5), "mất điện: bếp chậm")
	g.state.money = 100
	ok(g.dispatch({"type": "event/resolve", "choice": "pay"}), "gọi thợ 100 xu")
	check(is_equal_approx(Modifiers.factor(g, "cook_speed"), 1.0), "có điện lại")
	g.state.event = {"id": "outage", "resolved": false, "refused": false}
	ok(g.dispatch({"type": "event/resolve", "choice": "refuse"}), "không gọi thợ")
	check(is_equal_approx(Modifiers.factor(g, "cook_speed"), 0.5), "mất điện tới hết ngày")


func test_outage_only_from_eatery_and_rates() -> void:
	var g = new_game("vn_banhmi", 3)
	var counts := {}
	var event_days := 0
	var days := 0
	_go_to(g, 15)
	while g.state.day < 15 + 300:
		_end_day(g)
		g.state.money = 100000
		days += 1
		var id: String = g.state.event.get("id", "")
		if id != "":
			event_days += 1
			counts[id] = counts.get(id, 0) + 1
	check(not counts.has("outage"), "lề đường không cúp điện")
	check(not counts.has("tour_bus"), "sự kiện chưa sẵn sàng thì chưa tung")
	var rate := float(event_days) / days
	check(rate > 0.45 and rate < 0.7, "khoảng 60%% ngày có sự kiện, được %.2f" % rate)


func test_staff_off_marks_absent() -> void:
	var g = new_game("vn_banhmi", 2)
	var Events := preload("res://scripts/sim/events.gd")
	Events._start(g, "staff_off")
	var absent: int = g.state.event.absent
	var Staff := preload("res://scripts/sim/staff.gd")
	for p in g.state.staff:
		if p.id == absent:
			check(not p.get("head", false), "bếp trưởng không xin nghỉ")
			eq(Staff.work_factor(g, p), 0.0, "người nghỉ không làm")


func test_site_change_costs_2000() -> void:
	var g = new_game()
	g.state.level = 12
	g.state.money = 2000
	ok(g.dispatch({"type": "rank/up"}))
	ok(g.dispatch({"type": "site/choose", "slot": 0}))
	var old: String = g.state.site
	fails(g.dispatch({"type": "site/change"}), "money.not_enough")
	g.state.money = 2000
	ok(g.dispatch({"type": "site/change"}), "đổi mặt bằng")
	eq(g.state.money, 0)
	check(not g.state.site_offer.cards.has(old), "bộ thẻ mới không có mặt bằng đang dùng")
	ok(g.dispatch({"type": "site/choose", "slot": 2}))
	check(g.state.site != old)


func test_fallen_to_zero_stars_fewer_guests() -> void:
	var g = new_game()
	var Economy := preload("res://scripts/sim/economy.gd")
	check(is_equal_approx(Modifiers.factor(g, "traffic"), 1.0), "mới mở quán: mức chuẩn")
	Economy.add_star_points(g, 250)
	Economy.add_star_points(g, -250)
	eq(g.state.star, 0)
	check(is_equal_approx(Modifiers.factor(g, "traffic"), 0.7), "tụt về 0 sao: vắng hơn mức chuẩn")
