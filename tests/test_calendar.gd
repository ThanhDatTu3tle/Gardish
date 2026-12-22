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
	for country in ["vn", "jp", "kr"]:
		eq(Calendar.festival_of(c, country, 1), {}, "năm mới không còn rơi vào ngày hướng dẫn (%s)" % country)
	# Trung thu: Thu ngày 10 = ngày 42 + 10
	eq(Calendar.festival_of(c, "vn", 52).get("id"), "vn_trung_thu")
	eq(Calendar.festival_of(c, "vn", 52 + 84).get("id"), "vn_trung_thu", "năm sau lặp lại")


## Năm mới trôi trong tuần 2 mùa Xuân (ngày 8–14), tung lại mỗi năm: Tết, Seollal 3 ngày; Setsubun 1 ngày.
func test_new_year_floats_in_week_two() -> void:
	var c = content()
	for spec in [["vn", "vn_tet", 3], ["kr", "kr_seollal", 3], ["jp", "jp_setsubun", 1]]:
		var starts_seen := {}
		for s in 20:
			var rng = preload("res://scripts/core/rng.gd").new(s + 1)
			var starts := {"1": Calendar.roll_floating(c, spec[0], rng)}
			var start: int = starts["1"][spec[1]]
			check(start >= 8 and start + spec[2] - 1 <= 14, "%s bắt đầu ngày %d phải nằm gọn trong tuần 2" % [spec[1], start])
			starts_seen[start] = true
			var days: Array = []
			for d in range(1, 22):
				if Calendar.festival_of(c, spec[0], d, starts).get("id", "") == spec[1]:
					days.append(d)
			eq(days, range(start, start + spec[2]), "%s đúng %d ngày liền" % [spec[1], spec[2]])
		check(starts_seen.size() > 1, "%s phải đổi ngày theo seed" % spec[1])


func test_removed_festivals() -> void:
	check(content().festival_by_id.has("kr_daeboreum"), "giữ Daeboreum của Hàn")
	for id in ["vn_ram_gieng", "vn_gio_to"]:
		check(not content().festival_by_id.has(id), "đã bỏ %s" % id)


func test_payday_is_sunday() -> void:
	check(Calendar.is_payday(content(), 7), "ngày 7 là Chủ nhật")
	check(not Calendar.is_payday(content(), 8), "ngày 8 là Thứ Hai")
