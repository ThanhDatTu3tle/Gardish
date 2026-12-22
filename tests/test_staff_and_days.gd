extends "res://tests/test_case.gd"

const Staff := preload("res://scripts/sim/staff.gd")


## Chạy tới hết ngày rồi sang ngày mới.
## Nhảy thẳng tới giờ đóng cửa (bỏ qua khách) rồi sang ngày: test luật theo ngày, không test quán chạy.
func _end_day(g) -> void:
	g.state.minute = int(g.content.balance.time.close_minute)
	g.state.phase = "closed"
	ok(g.dispatch({"type": "day/next"}), "sang ngày")


func _go_to(g, day: int) -> void:
	while g.state.day < day:
		_end_day(g)


func _hire_helper(g) -> void:
	# Dời Tết ra cuối tuần 2 để tiền mừng không chen vào các phép tính lương
	g.state.festival_starts["1"]["vn_tet"] = 12
	g.state.tier = 1
	g.state.money += 300
	ok(g.dispatch({"type": "staff/hire", "role": "helper"}))


## Đồng hồ thật (có khách chạy).
func test_day_cycle() -> void:
	var g = new_game()
	fails(g.dispatch({"type": "day/next"}), "day.not_closed", "chưa đóng cửa")
	g.tick(60)
	eq(int(g.state.minute), 360, "05:00 + 60 phút")
	g.tick(5000)
	eq(g.state.phase, "closed")
	eq(int(g.state.minute), 1380, "dừng ở 23:00")
	check(g.has_event("day/closed"))
	ok(g.dispatch({"type": "day/next"}))
	eq([g.state.day, int(g.state.minute), g.state.phase], [2, 300, "open"])


func test_festival_today_and_gift_once() -> void:
	var g = new_game()
	var start: int = g.state.festival_starts["1"].vn_tet
	_go_to(g, start - 1)
	var money: int = g.state.money
	g.clear_log()
	_end_day(g)
	eq(g.state.today_festival, "vn_tet", "ngày đầu Tết")
	eq(g.state.money, money + 300, "mừng Tết 300 xu")
	_end_day(g)
	eq(g.state.today_festival, "vn_tet", "Tết ngày 2")
	eq(g.state.money, money + 300, "chỉ mừng 1 lần")
	_go_to(g, 20)
	eq(g.state.today_festival, "vn_30_4", "ngày 20 là lễ 30/4")


func test_weekly_payroll_whole_team() -> void:
	var g = new_game()
	_hire_helper(g)
	g.state.money = 2000
	_go_to(g, 7)
	eq(g.state.money, 2000, "chưa tới tối Chủ nhật")
	g.clear_log()
	_end_day(g)
	eq(g.state.money, 2000 - 300 - 800, "trả cả đội: phục vụ 300 + 2 đầu bếp 400")
	var sheet: Dictionary = {}
	for e in g.events_log:
		if e.name == "staff/payroll":
			sheet = e.data
	check(sheet.paid, "đã trả")
	eq(sheet.total, 1100, "bảng lương có tổng")
	eq(sheet.paid_total, 1100)
	eq(sheet.lines.size(), 2, "bảng lương chia theo vị trí")


## Đội chính (2 đầu bếp, 800) trả một lần; phục vụ trả lần lượt khi còn tiền.
func test_payroll_core_lump_then_helpers() -> void:
	var g = new_game()
	_hire_helper(g)
	_hire_helper_extra(g)
	g.state.money = 1100
	_go_to(g, 8)
	eq(g.state.money, 0, "800 cho đội chính + 300 cho phục vụ thứ nhất")
	eq([g.state.staff[2].unpaid, g.state.staff[3].unpaid], [0, 1], "phục vụ thứ hai chưa được trả")
	g = new_game()
	_hire_helper(g)
	g.state.money = 500
	_go_to(g, 8)
	eq(g.state.money, 200, "không đủ 800 cho đội chính, nhưng vẫn trả phục vụ 300")
	eq([g.state.staff[0].unpaid, g.state.staff[2].unpaid], [1, 0])


func _hire_helper_extra(g) -> void:
	g.state.tier = 2
	g.state.money += 300
	ok(g.dispatch({"type": "staff/hire", "role": "helper"}))


func test_unpaid_team_sulks_then_hired_staff_quit() -> void:
	var g = new_game()
	_hire_helper(g)
	g.state.money = 0
	_go_to(g, 8)
	eq(g.state.staff.size(), 3, "chưa ai nghỉ")
	var helper: Dictionary = g.state.staff[2]
	check(is_equal_approx(Staff.work_factor(g, helper), 0.7), "bị nợ lương thì làm chậm")
	eq(Staff.owed(g), 1100)
	while g.state.day < 15:
		g.state.money = 0
		_end_day(g)
	eq(g.state.staff.size(), 2, "tuần sau vẫn nợ: phục vụ thuê nghỉ việc")
	eq(g.state.staff[0].role, "chef", "đầu bếp có sẵn không bỏ đi")
	eq(g.state.tier, 1, "nghỉ việc không làm tụt tier")


func test_pay_back_keeps_staff() -> void:
	var g = new_game()
	_hire_helper(g)
	g.state.money = 0
	_go_to(g, 8)
	g.state.money = 1100
	ok(g.dispatch({"type": "staff/pay_back"}), "trả bù")
	eq(g.state.money, 0)
	eq(Staff.owed(g), 0)
	check(is_equal_approx(Staff.work_factor(g, g.state.staff[2]), 1.0), "trả bù xong làm bình thường")
	fails(g.dispatch({"type": "staff/pay_back"}), "staff.nothing_owed")


func test_guard_from_eatery() -> void:
	var g = new_game()
	g.state.money = 1000
	fails(g.dispatch({"type": "staff/hire", "role": "guard"}), "staff.full", "lề đường chưa thuê bảo vệ")
	g.state.rank = 2
	g.state.tier = 1
	ok(g.dispatch({"type": "staff/hire", "role": "guard"}), "Quán ăn thuê được")
	fails(g.dispatch({"type": "staff/hire", "role": "guard"}), "staff.full", "chỉ 1 bảo vệ")


func test_bankrupt_restart_week() -> void:
	var g = new_game()
	_go_to(g, 8)
	var monday_money: int = g.state.money
	_go_to(g, 10)
	var Economy := preload("res://scripts/sim/economy.gd")
	Economy.charge(g, 5000)
	check(g.state.game_over)
	ok(g.dispatch({"type": "game/restart_week"}), "chơi lại từ đầu tuần")
	eq([g.state.day, g.state.money, g.state.game_over], [8, monday_money, false], "về sáng thứ Hai")
	fails(g.dispatch({"type": "game/restart_week"}), "game.not_over")
