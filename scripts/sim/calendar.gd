## Lịch: ngày 1 = Thứ Hai, ngày 1 mùa Xuân năm 1. 1 năm = 4 mùa × 3 tuần × 7 ngày = 84 ngày (calendar.json).
## Lễ cố định có `day`; lễ trôi có `week` + `length` (Tết: 3 ngày bất kỳ trong tuần 2 mùa Xuân), ngày bắt đầu tung mỗi năm
## và lưu ở state.festival_starts = { "<năm>": { "<id lễ>": <ngày trong mùa> } }.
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


## Tung ngày bắt đầu các lễ trôi của một nước cho cả năm.
static func roll_floating(content, country: String, rng) -> Dictionary:
	var out := {}
	var week_len := int(content.calendar.days_per_week)
	for f in content.festivals:
		if f.country != country or not f.has("week"):
			continue
		var first := (int(f.week) - 1) * week_len + 1
		var last_start := first + week_len - int(f.get("length", 1))
		out[f.id] = rng.range_int(first, last_start)
	return out


## Ngày lễ của nước `country` rơi vào ngày `day` (Dictionary rỗng nếu không có).
## `starts` = state.festival_starts (ngày bắt đầu lễ trôi đã tung theo năm).
static func festival_of(content, country: String, day: int, starts: Dictionary = {}) -> Dictionary:
	var date := date_of(content, day)
	var year_starts: Dictionary = starts.get(str(date.year), {})
	for f in content.festivals:
		if f.country != country or int(f.season) != date.season:
			continue
		if f.has("week"):
			if not year_starts.has(f.id):
				continue
			var start := int(year_starts[f.id])
			if date.day_in_season >= start and date.day_in_season < start + int(f.get("length", 1)):
				return f
		elif int(f.day) == date.day_in_season:
			return f
	return {}


## Hiệu ứng của một lễ: phần khai riêng ghi đè balance.festival_default.
static func festival_effects(content, fest: Dictionary) -> Dictionary:
	var out: Dictionary = (content.balance.festival_default as Dictionary).duplicate()
	out.merge(fest.get("effects", {}), true)
	return out


## Ngày cuối tuần (tối Chủ nhật trả lương - staff.json `payday_weekday`).
static func is_payday(content, day: int) -> bool:
	return date_of(content, day).weekday == int(content.staff.get("payday_weekday", 6))


## Các lễ đang trong "mùa lễ" ở ngày `day`: từ window_before ngày trước lễ tới hết lễ.
## Trả [{ fest, start, end }] với start / end là số ngày tuyệt đối của lễ.
static func festival_windows(content, country: String, day: int, starts: Dictionary) -> Array:
	var date := date_of(content, day)
	var per_season: int = content.days_per_season()
	var year_base: int = (int(date.year) - 1) * int(content.days_per_year())
	var before := int(content.festival_dishes.get("window_before", 0))
	var year_starts: Dictionary = starts.get(str(date.year), {})
	var out: Array = []
	for f in content.festivals:
		if f.country != country:
			continue
		var first: int
		if f.has("week"):
			if not year_starts.has(f.id):
				continue
			first = int(year_starts[f.id])
		else:
			first = int(f.day)
		var start := year_base + int(f.season) * per_season + first
		var end := start + int(f.get("length", 1)) - 1
		if day >= start - before and day <= end:
			out.append({"fest": f, "start": start, "end": end})
	return out


## Lễ `fest_id` có đang trong mùa lễ không.
static func in_window(g, fest_id: String) -> bool:
	for w in festival_windows(g.content, g.state.country, g.state.day, g.state.festival_starts):
		if w.fest.id == fest_id:
			return true
	return false
