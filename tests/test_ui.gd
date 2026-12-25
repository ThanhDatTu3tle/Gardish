extends "res://tests/test_case.gd"
## Giao diện: atlas đủ hình, phiếu khách ghi đúng việc, số tiền viết đúng kiểu.

const Kit := preload("res://scripts/ui/kit.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const Rail := preload("res://scripts/ui/ticket_rail.gd")
const Prefs := preload("res://scripts/ui/prefs.gd")
const Guide := preload("res://scripts/ui/guide.gd")
const Speech := preload("res://scripts/ui/speech.gd")
const Stick := preload("res://scripts/ui/stick.gd")
const Talk := preload("res://scripts/ui/market_talk.gd")
const Photo := preload("res://scripts/ui/photo.gd")
const Dishes := preload("res://scripts/view/dishes.gd")


## Mọi hình mà code gọi tên phải có trong atlas (thêm hình thì chạy lại scripts/dev/bake_ui.gd).
func test_atlas_has_every_picture() -> void:
	var g = new_game()
	for w in g.content.weathers:
		check(Hud.WEATHER_ICON.has(w), "thời tiết chưa có icon: " + w)
	var names: Array = Hud.WEATHER_ICON.values() + Rail.ASK.values()
	names += Hud.SHELF.map(func(s): return s[1])
	names += Dishes.LIST.map(func(d): return "mon_" + d)
	names += ["coin", "star", "star_off", "gear", "play", "pause", "bell", "bag", "tip", "sponge", "umbrella", "wait", "warn", "lock", "check", "moon", "bench", "happy", "sad", "plate",
		"do_nuong", "do_noi", "do_xung", "do_du", "main_nam", "main_nu", "p_paper", "p_tag", "p_cal", "p_page", "p_ticket", "p_pin", "p_bubble", "p_bubble_s", "p_plank", "p_shelf", "p_tape", "p_price", "p_card", "p_disc", "p_round", "p_badge", "p_ring", "p_dial"]
	for n in names:
		check(Kit.has(n), "thiếu hình: " + n)


## Cỡ HUD người chơi chỉnh: luôn nằm trong khoảng cho phép, đúng nấc 5%.
func test_hud_size_stays_in_range() -> void:
	var r := Prefs.hud_range()
	eq(Prefs.clean_hud(0.01), r.x)
	eq(Prefs.clean_hud(9.0), r.y)
	check(is_equal_approx(Prefs.clean_hud(0.72), 0.7), "làm tròn theo nấc")
	check(is_equal_approx(Prefs.clean_hud(Prefs.hud_default()), Prefs.hud_default()), "mặc định là một nấc hợp lệ")


## Hướng dẫn: hình có đủ trong atlas, con số khớp dữ liệu đang chạy.
func test_guide_matches_the_rules() -> void:
	var g = new_game()
	var words := ""
	for p in Guide.pages(g):
		check(Kit.has(p.icon), "thiếu hình mục " + p.id)
		for r in p.rows:
			check(Kit.has(r[0]) or Kit.MOOD.has(r[0].trim_prefix("@")), "thiếu hình: " + r[0])
			words += r[2] + "\n"
	for s in g.content.balance.shifts:
		check(words.contains(Guide.span(s.from, s.to)), "chưa ghi ca %s" % Guide.span(s.from, s.to))
	check(words.contains("%d xu" % int(g.content.umbrella_rules.price)), "giá dù")
	check(words.contains("%d món" % int(g.content.balance.service.carry_max)), "số món bưng một lượt")
	var groups := Guide.weather_groups(g.content)
	check(groups.good.has("sunny") and groups.bad.has("rain"), "nắng ấm dễ chịu, mưa mau nản")


func test_number_format() -> void:
	eq(Kit.number(0), "0")
	eq(Kit.number(950), "950")
	eq(Kit.number(1420), "1.420")
	eq(Kit.number(-1234567), "-1.234.567")


func test_ticket_tells_what_the_guest_needs() -> void:
	var g = new_game()
	var p := {"id": 7, "phase": "wait_menu", "patience": 30.0, "patience_max": 60.0, "takeaway": false}
	var t := Rail.look(g, p)
	eq(t.icons, [["menu", true]])
	eq(t.ratio, 0.5)
	check(t.todo and not t.quiet, "chờ menu là việc phải làm")
	p.phase = "wait_food"
	g.state.restaurant.orders = [
		{"id": 1, "party": 7, "recipe": "banh_mi", "state": "cooking"}, {"id": 2, "party": 7, "recipe": "xoi_man", "state": "queued"},
		{"id": 3, "party": 7, "recipe": "ha_cao", "state": "ready"}, {"id": 4, "party": 9, "recipe": "banh_mi", "state": "ready"},
		{"id": 5, "party": 7, "recipe": "banh_mi", "state": "served"}]
	t = Rail.look(g, p)
	eq(t.icons[0], ["mon_ha_cao", true], "món xong xếp trước")
	eq(t.more, 1, "còn một món nữa chưa kể")
	check(t.ready and t.todo, "có món xong thì phải bưng")
	p.phase = "eating"
	check(Rail.look(g, p).quiet, "đang ăn thì không cần gì")


## Câu nào của người bán cũng vừa bong bóng: tối đa 3 dòng, đủ giờ để đọc, nói xong tự tắt.
func test_speech_bubble_fits_every_line() -> void:
	var lines: Array = Talk.SHOP.duplicate()
	for who in Talk.LINES.values():
		for v in who.values():
			for l in (v if v is Array else [v]):
				lines.append(l.replace("%s", "3 phần bánh mì (ổ)"))
	var s = Speech.new()
	for l in lines:
		s.say(l)
		check(s._label.get_line_count() <= 3 and s._box.x <= Speech.WIDE + Speech.PAD.x * 2.0 + 1.0, "tràn bong bóng: " + l)
		check(s.talking(), "vừa mở miệng")
		var room := Rect2(0, 0, 900, 600)
		s.sync(0.5, Vector2(860, 40), 60.0, 1.0, room)   # đầu nằm sát góc trên phải: bong bóng vẫn nằm trong màn hình
		check(room.encloses(Rect2(s.position, s._box)), "bong bóng lòi ra ngoài: " + l)
		s.sync(1.9, Vector2(400, 300), 60.0, 1.0, room)
		check(s.visible, "chưa kịp đọc đã tắt: " + l)
		s.sync(12.0, Vector2(400, 300), 60.0, 1.0, room)
		check(not s.visible and not s.talking(), "nói xong mà không tắt")
	s.free()


func test_photos_never_overwrite() -> void:
	var dir := OS.get_user_data_dir().path_join("thu-chup-hinh")
	DirAccess.make_dir_recursive_absolute(dir)
	var a := Photo._free_name(dir)
	for i in 3:   # chụp liền tay trong cùng một giây
		var f := FileAccess.open(a, FileAccess.WRITE)
		f.store_string("x")
		f.close()
		var b := Photo._free_name(dir)
		check(b != a and not FileAccess.file_exists(b), "đè lên hình cũ")
		a = b
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)


## Cần joystick: đẩy nhẹ đi chậm, đẩy mạnh chạy hết tốc độ, chỉ nghe đúng ngón đang giữ, buông là đứng.
func test_stick_follows_one_finger() -> void:
	var s = Stick.new()
	var c: Vector2 = s._rest()
	var touch := func(i: int, at: Vector2, down: bool):
		var e := InputEventScreenTouch.new()
		e.index = i
		e.position = at
		e.pressed = down
		s._gui_input(e)
	var drag := func(i: int, at: Vector2):
		var e := InputEventScreenDrag.new()
		e.index = i
		e.position = at
		s._gui_input(e)
	check(Rect2(Vector2.ZERO, Stick.ZONE).encloses(Rect2(c - Vector2.ONE * Stick.BASE, Vector2.ONE * Stick.BASE * 2.0)), "đế nằm gọn trong vùng chạm")
	touch.call(2, c, true)
	eq(s.value, Vector2.ZERO, "mới đặt tay thì chưa đi")
	drag.call(2, c + Vector2(30, 0))
	check(s.value.x > 0.3 and s.value.x < 0.8 and is_zero_approx(s.value.y), "đẩy hờ thì đi chậm: %s" % s.value)
	drag.call(2, c + Vector2(0, -300))
	check(s.value.is_equal_approx(Vector2.UP), "đẩy hết cỡ: %s" % s.value)
	check(s._knob.length() <= Stick.TRAVEL + 0.01, "núm không văng khỏi đế")
	drag.call(0, c + Vector2(300, 0))
	touch.call(0, c, false)
	check(s.held and s.value.is_equal_approx(Vector2.UP), "ngón khác không làm lệch cần")
	touch.call(2, c, false)
	check(not s.held and s.value == Vector2.ZERO, "buông là đứng")
	touch.call(1, Vector2(Stick.ZONE.x - 5.0, 5.0), true)
	check(s.value.length() <= 1.0 and s._base.x > c.x and s._base.y < c.y, "chạm ngoài rìa thì đế dời tới gần ngón tay")
	s.free()
