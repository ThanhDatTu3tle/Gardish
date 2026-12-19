extends "res://tests/test_case.gd"


## Chạy tới hết ngày rồi sang ngày mới.
func _end_day(g) -> void:
	g.tick(2000)
	ok(g.dispatch({"type": "day/next"}), "sang ngày")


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


func test_festival_event() -> void:
	var g = new_game()
	for i in 3:
		_end_day(g)
	g.clear_log()
	_end_day(g)
	eq(g.state.day, 5)
	# Ngày 4 = Rằm tháng Giêng đã qua; kiểm ngày 17 (Giỗ Tổ)
	while g.state.day < 16:
		_end_day(g)
	g.clear_log()
	_end_day(g)
	check(g.has_event("festival/today"), "ngày 17 là Giỗ Tổ")


func test_weekly_payroll() -> void:
	var g = new_game()
	g.state.tier = 1
	g.state.money = 300
	ok(g.dispatch({"type": "staff/hire", "role": "helper"}))
	g.state.money = 1000
	while g.state.day < 7:
		_end_day(g)
	eq(g.state.money, 1000, "chưa tới ngày lương")
	_end_day(g)
	eq(g.state.money, 700, "Chủ nhật trả 300 cho phục vụ; bếp có sẵn không nhận lương (chờ chốt câu 14)")


func test_unpaid_staff_quits_after_a_week() -> void:
	var g = new_game()
	g.state.tier = 1
	g.state.money = 300
	ok(g.dispatch({"type": "staff/hire", "role": "helper"}))
	g.state.money = 0
	while g.state.day < 8:
		_end_day(g)
	check(g.has_event("staff/unpaid"), "tuần 1 thiếu lương: cảnh báo")
	eq(g.state.staff.size(), 3, "vẫn còn làm")
	g.clear_log()
	while g.state.day < 15:
		_end_day(g)
	check(g.has_event("staff/left"), "tuần 2 vẫn thiếu: nghỉ việc")
	eq(g.state.staff.size(), 2)


func test_paid_after_warning_stays() -> void:
	var g = new_game()
	g.state.tier = 1
	g.state.money = 300
	ok(g.dispatch({"type": "staff/hire", "role": "helper"}))
	g.state.money = 0
	while g.state.day < 8:
		_end_day(g)
	g.state.money = 500
	while g.state.day < 15:
		_end_day(g)
	eq(g.state.staff.size(), 3, "trả được lương thì ở lại")
	eq(g.state.staff[2].unpaid, 0)
