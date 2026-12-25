extends "res://tests/test_case.gd"


## Mọi khoá chữ ("name") trong dữ liệu phải có bản dịch vi + en trong i18n/strings.csv.
func test_every_name_key_translated() -> void:
	var f := FileAccess.open("res://i18n/strings.csv", FileAccess.READ)
	var header := f.get_csv_line()
	eq(Array(header), ["keys", "vi", "en"])
	var keys := {}
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() < 3 or row[0] == "":
			continue
		check(not keys.has(row[0]), "trùng khoá %s" % row[0])
		check(row[1] != "" and row[2] != "", "thiếu bản dịch %s" % row[0])
		keys[row[0]] = true
	var c = content()
	var names: Array = []
	for dict in [c.countries, c.lines, c.ranks, c.tiers, c.kitchens, c.stat_defs, c.roles, c.sites, c.events, c.items, c.recipes]:
		for id in dict:
			names.append(dict[id].name)
	for id in c.ranks:
		names.append(c.ranks[id].market)
	for s in c.calendar.seasons:
		names.append(s.name)
	names.append_array(c.calendar.weekdays)
	names.append_array(c.market.vendors.map(func(v): return v.name))
	for fest in c.festivals:
		names.append(fest.name)
	for d in c.festival_dishes.dishes:
		names.append(d.name)
	for key in names:
		check(keys.has(key), "chưa dịch khoá %s" % key)
