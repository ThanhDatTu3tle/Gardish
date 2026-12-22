extends "res://tests/test_case.gd"


func test_loads_without_errors() -> void:
	var c := Content.new()
	eq(c.load_from(), [] as Array[String], "dữ liệu gốc phải hợp lệ")


func test_numbers_become_int() -> void:
	var c = content()
	eq(typeof(c.balance.money.start), TYPE_INT, "số nguyên trong JSON phải ra int")
	eq(typeof(c.balance.stars.traffic_per_star), TYPE_FLOAT, "số thực giữ float")
	check(c.tiers.has(0) and c.tiers.has(5), "tier 0..5, khoá là int")
	check(not c.balance.has("_doc"), "bỏ khoá ghi chú _doc")


## Tổng ghế theo bảng luật 6: 8, 12, 16, 24, 30, 40.
func test_table_seats_match_rules() -> void:
	var c = content()
	var expected := [8, 12, 16, 24, 30, 40]
	for id in 6:
		var seats := 0
		var caps: Dictionary = c.tiers[id].tables
		for kind in caps:
			seats += int(caps[kind]) * int(c.table_kinds[kind].seats)
		eq(seats, expected[id], "tổng ghế tier %d" % id)


## Bàn tặng ở T1 và T4 đúng bằng phần chênh với bậc trước: vừa lên là đủ bàn.
func test_gift_tables_fill_tier() -> void:
	var c = content()
	for pair in [[0, 1], [3, 4]]:
		var before: Dictionary = c.tiers[pair[0]].tables
		var after: Dictionary = c.tiers[pair[1]].tables
		var gift: Dictionary = c.tiers[pair[1]].gifts.tables
		for kind in after:
			eq(int(before[kind]) + int(gift.get(kind, 0)), int(after[kind]), "bàn %s ở tier %d" % [kind, pair[1]])


func test_each_country_has_festivals() -> void:
	var c = content()
	for country in c.countries:
		var n := 0
		for f in c.festivals:
			if f.country == country:
				n += 1
		check(n >= 10, "%s chỉ có %d ngày lễ" % [country, n])


## Bộ nạp phải bắt được dữ liệu sai (ngày lễ ngoài mùa, quốc gia lạ).
func test_detects_bad_data() -> void:
	var dir := "user://test_bad_data"
	DirAccess.make_dir_recursive_absolute(dir)
	for f in DirAccess.get_files_at("res://data"):
		if f.ends_with(".json"):
			var text := FileAccess.get_file_as_string("res://data/" + f)
			if f == "festivals.json":
				text = text.replace("\"season\": 2, \"day\": 10, \"name\": \"fest.vn_trung_thu\"", "\"season\": 2, \"day\": 30, \"name\": \"fest.vn_trung_thu\"")
			if f == "business_lines.json":
				text = text.replace("\"id\": \"vn_cafe\", \"country\": \"vn\"", "\"id\": \"vn_cafe\", \"country\": \"xx\"")
			var out := FileAccess.open(dir.path_join(f), FileAccess.WRITE)
			out.store_string(text)
			out.close()
	var errors := Content.new().load_from(dir)
	check(errors.size() >= 2, "phải báo ≥ 2 lỗi, được %s" % [errors])
	var joined := "\n".join(errors)
	check(joined.contains("vn_trung_thu"), "báo lỗi ngày Trung thu")
	check(joined.contains("vn_cafe"), "báo lỗi quốc gia lạ")
