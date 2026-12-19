## Lịch: ngày 1 = Thứ Hai, ngày 1 mùa Xuân năm 1. 1 năm = 4 mùa × 3 tuần × 7 ngày = 84 ngày (calendar.json).
extends RefCounted


## { year, season (0..3), week (1..3), day_in_season (1..21), weekday (0 = Thứ Hai .. 6 = Chủ nhật), day_of_year (1..84) }
static func date_of(content, day: int) -> Dictionary:
	var per_season: int = content.days_per_season()
	var per_year: int = content.days_per_year()
	var d := day - 1
	var day_of_year := d % per_year
	return {
		"year": d / per_year + 1,
		"season": day_of_year / per_season,
		"week": (day_of_year % per_season) / int(content.calendar.days_per_week) + 1,
		"day_in_season": day_of_year % per_season + 1,
		"weekday": d % int(content.calendar.days_per_week),
		"day_of_year": day_of_year + 1,
	}


## Ngày lễ của nước `country` rơi vào ngày `day` (Dictionary rỗng nếu không có).
static func festival_of(content, country: String, day: int) -> Dictionary:
	var date := date_of(content, day)
	for f in content.festivals:
		if f.country == country and int(f.season) == date.season and int(f.day) == date.day_in_season:
			return f
	return {}


## Ngày cuối tuần (ngày trả lương theo staff.json `payday_weekday`).
static func is_payday(content, day: int) -> bool:
	return date_of(content, day).weekday == int(content.staff.get("payday_weekday", 6))
