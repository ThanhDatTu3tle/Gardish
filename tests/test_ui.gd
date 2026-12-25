extends "res://tests/test_case.gd"
## Giao diện: atlas đủ hình, phiếu khách ghi đúng việc, số tiền viết đúng kiểu.

const Kit := preload("res://scripts/ui/kit.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const Rail := preload("res://scripts/ui/ticket_rail.gd")
const Prefs := preload("res://scripts/ui/prefs.gd")
const Guide := preload("res://scripts/ui/guide.gd")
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
