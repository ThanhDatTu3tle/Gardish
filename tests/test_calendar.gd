extends "res://tests/test_case.gd"

const Calendar := preload("res://scripts/sim/calendar.gd")


func test_year_is_84_days() -> void:
	eq(content().days_per_year(), 84)


func test_dates() -> void:
	var c = content()
	var d := Calendar.date_of(c, 1)
	eq([d.year, d.season, d.week, d.day_in_season, d.weekday], [1, 0, 1, 1, 0], "ngày 1")
	d = Calendar.date_of(c, 21)
	eq([d.season, d.week, d.day_in_season, d.weekday], [0, 3, 21, 6], "ngày 21 = cuối Xuân, Chủ nhật")
	d = Calendar.date_of(c, 22)
	eq([d.season, d.week, d.day_in_season], [1, 1, 1], "ngày 22 = đầu Hạ")
	d = Calendar.date_of(c, 84)
	eq([d.year, d.season, d.day_in_season], [1, 3, 21], "ngày 84 = cuối năm")
	d = Calendar.date_of(c, 85)
	eq([d.year, d.season, d.day_in_season, d.weekday], [2, 0, 1, 0], "ngày 85 = năm 2")


func test_festivals_by_country() -> void:
	var c = content()
	eq(Calendar.festival_of(c, "vn", 1).get("id"), "vn_tet")
	eq(Calendar.festival_of(c, "jp", 1).get("id"), "jp_setsubun")
	eq(Calendar.festival_of(c, "kr", 1).get("id"), "kr_seollal")
	eq(Calendar.festival_of(c, "vn", 2), {}, "ngày 2 không có lễ")
	eq(Calendar.festival_of(c, "vn", 85).get("id"), "vn_tet", "năm sau vẫn có Tết")
	# Trung thu: Thu ngày 10 = ngày 42 + 10
	eq(Calendar.festival_of(c, "vn", 52).get("id"), "vn_trung_thu")


func test_payday_is_sunday() -> void:
	check(Calendar.is_payday(content(), 7), "ngày 7 là Chủ nhật")
	check(not Calendar.is_payday(content(), 8), "ngày 8 là Thứ Hai")
