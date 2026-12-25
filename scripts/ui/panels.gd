extends Control
## Các bảng giữa màn hình, chung kiểu "sổ menu": tờ giấy kem, biển gỗ cam đóng đinh, băng keo, mác giá.
## open(id): start | menu | shop | settings | guide | day. Mở bảng thì game dừng, đóng thì chạy lại như trước.

const Kit := preload("res://scripts/ui/kit.gd")
const Prefs := preload("res://scripts/ui/prefs.gd")
const Guide := preload("res://scripts/ui/guide.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const Slide := preload("res://scripts/ui/slide.gd")
const Menu := preload("res://scripts/sim/menu.gd")
const Inventory := preload("res://scripts/sim/inventory.gd")
const Floor := preload("res://scripts/sim/floor.gd")
const Shop := preload("res://scripts/sim/shop.gd")
const Weather := preload("res://scripts/sim/weather.gd")

const CARD := Vector2(330, 404)
const GEAR_PIC := {"bếp nướng": "do_nuong", "nồi hấp": "do_noi", "xửng hấp": "do_xung"}
const CLOSABLE := ["menu", "shop", "settings", "guide"]   ## bấm ra ngoài hoặc Esc là đóng

var host
var current := ""
var scrim: ColorRect
var frame: Control                      ## cả bảng đang mở (giấy + biển + nút đóng)
var body: VBoxContainer
var tab := "have"
var guide_page := "serve"
var _back := ""                         ## Hướng dẫn mở từ bảng nào thì đóng lại quay về bảng đó
var _was_paused := false


func setup(p_host) -> void:
	host = p_host
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = Kit.theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	scrim = ColorRect.new()
	scrim.color = Color(Kit.INK, 0.5)
	scrim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	scrim.visible = false
	scrim.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and CLOSABLE.has(current):
			close())
	add_child(scrim)
	resized.connect(func():
		if current != "":
			_place())


func open(id: String) -> void:
	if current == id:
		return
	if current == "":
		_was_paused = host.paused
	host.paused = true
	_back = current if id == "guide" else ""
	current = id
	if id == "menu":
		tab = "learn" if not host.learnable().is_empty() else "have"
	_build(true)


func close() -> void:
	if current == "":
		return
	if _back != "":
		current = _back
		_back = ""
		_build(true)
		return
	current = ""
	host.hud.visible = true
	host.paused = _was_paused
	scrim.visible = false
	if frame != null:
		var old := frame
		frame = null
		var t := create_tween().set_parallel()
		t.tween_property(old, "modulate:a", 0.0, 0.12)
		t.tween_property(old, "scale", Vector2(0.95, 0.95), 0.12)
		t.chain().tween_callback(old.queue_free)


func _unhandled_key_input(event: InputEvent) -> void:   # Esc trên máy tính, nút lùi trên Android
	if event.is_action_pressed("ui_cancel") and CLOSABLE.has(current):
		close()


func refresh() -> void:
	if current != "":
		_build(false)


func _build(pop: bool) -> void:
	if frame != null:
		frame.queue_free()
	scrim.visible = true
	host.hud.visible = current != "start" and _back != "start"
	scrim.color.a = {"start": 0.16, "settings": 0.14}.get(current, 0.5)   # Cài đặt để nền sáng cho thấy HUD đổi cỡ ngay
	match current:
		"start": _start()
		"menu": _menu()
		"shop": _shop()
		"settings": _settings()
		"guide": _guide()
		"day": _day()
	_place()
	if pop:
		frame.scale = Vector2(0.9, 0.9)
		frame.modulate.a = 0.0
		var t := create_tween().set_parallel()
		t.tween_property(frame, "modulate:a", 1.0, 0.12)
		t.tween_property(frame, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _place() -> void:
	if frame == null:
		return
	frame.position = (size - frame.size) / 2.0 + Vector2(0, 14)
	if current == "start":   # chừa bên trái để thấy xe và bảng tên đổi theo chữ đang gõ
		frame.position.x = size.x - frame.size.x - 60.0 - host.hud.safe.z * host.hud.zoom
	frame.pivot_offset = frame.size / 2.0


## Tờ giấy có biển gỗ. Trả về cột để xếp nội dung.
func _sheet(title: String, box: Vector2, closable := true) -> VBoxContainer:
	frame = Control.new()
	frame.size = Vector2(minf(box.x, size.x * 0.94), minf(box.y, size.y - 96.0))
	add_child(frame)
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", Kit.lift(Kit.PAPER, Kit.LINE, 34, 10.0, Vector4(40, 74, 40, 44)))
	sheet.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	frame.add_child(sheet)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 18)
	sheet.add_child(body)
	var plank := PanelContainer.new()
	plank.add_theme_stylebox_override("panel", Kit.patch("p_plank", Vector4(50, 20, 50, 26), Vector4(74, 8, 74, 20)))
	var l := Kit.label(plank, title.to_upper(), 46, Kit.LIGHT, 700)
	l.add_theme_color_override("font_outline_color", Color("#6B2F12"))
	l.add_theme_constant_override("outline_size", 12)
	frame.add_child(plank)
	plank.reset_size()
	plank.position = Vector2((frame.size.x - plank.size.x) / 2.0, -48)
	plank.pivot_offset = plank.size / 2.0
	plank.rotation_degrees = -1.0
	if closable:
		var x := Kit.button(frame, "", "main", close)
		for st in [["normal", 0.0], ["hover", 0.0], ["pressed", 5.0]]:
			x.add_theme_stylebox_override(st[0], Kit.lift(Kit.CHILI, Kit.LINE, 50, 7.0, Vector4.ZERO, st[1]))
		x.size = Vector2(100, 106)
		x.position = Vector2(frame.size.x - 66, -34)
		x.draw.connect(func():
			var c := Vector2(50, 49)
			for d in [Vector2(15, 15), Vector2(15, -15)]:
				x.draw_line(c - d, c + d, Kit.LIGHT, 10, true)
				for e in [c - d, c + d]:
					x.draw_circle(e, 5, Kit.LIGHT, true, -1.0, true))
	return body


func _row(parent: Node, sep := 16) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", sep)
	parent.add_child(r)
	return r


func _col(parent: Node, sep := 12) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", sep)
	parent.add_child(c)
	return c


# ---------- mở hàng ----------

func _start() -> void:
	var v := _sheet("Mở hàng", Vector2(860, 850), false)
	var top := _row(v, 20)
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	for who in [["main_nam", "Nam"], ["main_nu", "Nữ"]]:
		var on: bool = host.hero == who[0]
		var b := Button.new()
		b.focus_mode = FOCUS_NONE
		b.custom_minimum_size = Vector2(250, 252)
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, Kit.lift(Kit.TURMERIC.lerp(Kit.LIGHT, 0.45) if on else Kit.LIGHT, Kit.LINE if on else Kit.WOOD, 28, 7.0))
		b.pressed.connect(func():
			host.pick_hero(who[0])
			refresh())
		top.add_child(b)
		var face := Kit.picture(b, who[0], 236)
		face.position = Vector2(8, 6)
		face.size = Vector2(234, 234)
		if not on:
			face.modulate = Color(1, 1, 1, 0.6)
		else:
			var tick := Kit.picture(b, "check", 62)
			tick.position = Vector2(184, 6)
			tick.size = Vector2(62, 62)
	var line := _row(v, 14)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	Kit.label(line, "Bánh mì", 42, Kit.BRICK, 700)
	var name_box := LineEdit.new()
	name_box.text = host.game.state.shop_name
	name_box.placeholder_text = "tên quán của bạn"
	name_box.max_length = Shop.NAME_MAX
	name_box.custom_minimum_size = Vector2(430, 88)
	var field := Kit.lift(Kit.LIGHT, Kit.WOOD, 20, 0.0, Vector4(24, 6, 24, 6))
	name_box.add_theme_stylebox_override("normal", field)
	name_box.add_theme_stylebox_override("focus", Kit.lift(Kit.LIGHT, Kit.CHILI, 20, 0.0, Vector4(24, 6, 24, 6)))
	name_box.add_theme_font_override("font", Kit.bold())
	name_box.add_theme_font_size_override("font_size", 38)
	name_box.add_theme_color_override("font_color", Kit.BRICK)
	name_box.add_theme_color_override("font_placeholder_color", Color(Kit.MUTED, 0.7))
	name_box.add_theme_color_override("caret_color", Kit.CHILI)
	name_box.text_changed.connect(func(t: String): host.game.dispatch({"type": "shop/rename", "name": t}))   # bảng trên xe đổi theo ngay
	line.add_child(name_box)
	var how := _col(v, 4)
	how.size_flags_horizontal = SIZE_SHRINK_CENTER
	for tip in [["menu", "Khách ngồi xuống: chạm để mang menu"], ["note", "Khách gọi món: chạm để ghi phiếu"], ["bell", "Món xong có chuông: chạm khách để bưng ra"]]:
		var r := _row(how, 14)
		Kit.picture(r, tip[0], 58).custom_minimum_size.x = 70
		Kit.label(r, tip[1], 29)
	Kit.gap(v).size_flags_vertical = SIZE_EXPAND_FILL
	var foot := _row(v, 20)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	Kit.button(foot, "Hướng dẫn", "plain", open.bind("guide"), "tip", 32).custom_minimum_size = Vector2(310, 116)
	Kit.button(foot, "Mở hàng", "main", host._start, "", 44).custom_minimum_size = Vector2(400, 116)


# ---------- thực đơn ----------

func _menu() -> void:
	var g = host.game
	var have: Array = g.state.menu.unlocked
	var more: Array = host.to_learn()
	var rows := ceili(maxi(have.size(), more.size()) / 4.0)   # hai tab cao bằng nhau để bấm qua lại không giật
	var v := _sheet("Thực đơn", Vector2(1506, 262.0 + rows * (CARD.y + 34.0)))
	_wallet(_tabs(v, [["have", "Món đang có", have.size()], ["learn", "Món chưa học", more.size()]]))
	var grid := _grid(v)
	if tab == "have":
		for id in have:
			_dish_card(grid, id, true)
	else:
		for id in more:
			_dish_card(grid, id, false)
		if more.is_empty():
			Kit.label(grid, "Đã học hết món của hạng này.", 32, Kit.MUTED)


func _tabs(v: Node, list: Array) -> HBoxContainer:
	var r := _row(v, 12)
	for t in list:
		var b := Kit.button(r, "%s  %d" % [t[1], t[2]], "gold" if tab == t[0] else "plain", func():
			tab = t[0]
			refresh(), "", 31)
		b.custom_minimum_size = Vector2(290, 92)
	Kit.gap(r).size_flags_horizontal = SIZE_EXPAND_FILL
	return r


## Tiền đang có, để lúc mua khỏi phải nhìn ra ngoài bảng.
func _wallet(parent: Node) -> void:
	var r := _row(parent, 8)
	Kit.label(r, "Trong ví", 26, Kit.MUTED)
	Kit.label(r, Kit.number(int(host.game.state.money)), 40, Kit.INK, 700)
	Kit.picture(r, "coin", 56)


func _grid(v: Node) -> GridContainer:
	var s := ScrollContainer.new()
	s.size_flags_vertical = SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(s)
	var m := MarginContainer.new()   # chừa chỗ cho băng keo dán lố lên mép thẻ
	for side in ["left", "right", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 10)
	m.add_theme_constant_override("margin_top", 22)
	m.size_flags_horizontal = SIZE_EXPAND_FILL
	s.add_child(m)
	var grid := GridContainer.new()
	grid.columns = maxi(1, int((frame.size.x - 100.0) / (CARD.x + 18.0)))
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 34)
	m.add_child(grid)
	return grid


## Thẻ giấy dán băng keo tên. Trả [khung để đặt hình tự do, cột dưới để xếp chữ + nút].
func _card(grid: Node, title: String, image: String, seed_value: int, tall := CARD.y) -> Array:
	var c := Panel.new()
	c.custom_minimum_size = Vector2(CARD.x, tall)
	c.add_theme_stylebox_override("panel", Kit.patch("p_card", Vector4(20, 20, 20, 26)))
	c.mouse_filter = MOUSE_FILTER_PASS
	grid.add_child(c)
	var p := Kit.picture(c, image, 196)
	p.position = Vector2(8, 22)
	p.size = Vector2(206, 196)
	var t := Kit.tape(c, title, 27 if Kit.width(title, 27) < CARD.x - 70 else 22, [-1.8, 1.4, -1.0][seed_value % 3])
	t.reset_size()
	t.position = Vector2((CARD.x - t.size.x) / 2.0, -16)
	var low := _col(c, 10)
	low.position = Vector2(20, 214)
	low.size = Vector2(CARD.x - 40, tall - 214 - 26)
	return [c, low]


func _dish_card(grid: Node, id: String, have: bool) -> void:
	var g = host.game
	var r: Dictionary = host.content.recipes[id]
	var made := _card(grid, tr(r.name), "mon_" + id if Kit.has("mon_" + id) else "plate", grid.get_child_count())
	var c: Control = made[0]
	var low: VBoxContainer = made[1]
	var tag := Kit.price(c, Menu.price(g, id), 32)
	tag.reset_size()
	tag.position = Vector2(CARD.x - tag.size.x - 12, 52)
	var left := 99
	var chips := _row(low, 4)
	chips.custom_minimum_size.y = 74
	for item in r.ingredients:
		var need := int(r.ingredients[item])
		var endless: bool = host.content.items[item].get("infinite", false)
		var n := Inventory.count(g, item)
		if not endless:
			left = mini(left, n / maxi(1, need))
		var chip := _col(chips, -6)
		chip.size_flags_horizontal = SIZE_EXPAND_FILL
		if Kit.has("it_" + item):
			Kit.picture(chip, "it_" + item, 42).size_flags_horizontal = SIZE_SHRINK_CENTER
		else:
			Kit.label(chip, tr(host.content.items[item].name), 18, Kit.MUTED)
		var short := not endless and n < need
		Kit.label(chip, "×%d" % need, 23, Kit.BRICK if short else Kit.MUTED, 700).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if have:
		var words := "%d phần" % left if left > 0 else "Thiếu đồ"
		var l := Kit.label(c, words, 23, Kit.MUTED if left > 0 else Kit.BRICK, 700)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.position = Vector2(CARD.x - 168, 116)
		l.size = Vector2(150, 34)
		var on: bool = g.state.menu.active.has(id)
		var b := Kit.button(low, "Đang bán" if on else "Bán lại", "good" if on else "gold", func():
			host._cmd({"type": "menu/toggle", "recipe": id, "on": not on}, "Tạm ngưng bán món này" if on else "Bán lại món này")
			refresh())
		b.size_flags_vertical = SIZE_SHRINK_END | SIZE_EXPAND
		if not on:
			c.get_child(0).modulate = Color(1, 1, 1, 0.55)
		return
	var gear: String = host.new_gear(id)
	if gear != "":   # học món này thì quán có thêm đồ nấu
		var g_pic := Kit.picture(c, GEAR_PIC[gear], 92)
		g_pic.position = Vector2(CARD.x - 126, 102)
		g_pic.size = Vector2(100, 92)
		var g_text := Kit.label(c, "+ " + gear, 21, Kit.LEAF, 700)
		g_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		g_text.position = Vector2(CARD.x - 146, 186)
		g_text.size = Vector2(136, 30)
	var level := int(r.unlock.level)
	var cost := int(r.unlock.cost)
	var ok: bool = int(g.state.level) >= level
	var b := Kit.button(low, "Học  %s" % Kit.number(cost) if ok else "Cần cấp %d" % level, "main", func():
		host._learn(id)
		refresh(), "coin" if ok else "lock")
	if ok:
		b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.disabled = not ok or int(g.state.money) < cost
	b.size_flags_vertical = SIZE_SHRINK_END | SIZE_EXPAND


# ---------- mua sắm ----------

func _shop() -> void:
	var g = host.game
	var v := _sheet("Mua sắm", Vector2(860, 690))
	Kit.gap(v, Vector2(0, 2))
	var row := _row(v, 40)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var tables := Floor.tables(g).size()
	var owned := int(g.state.umbrellas.owned)
	var rules: Dictionary = host.content.umbrella_rules
	var street: bool = g.state.rank <= int(rules.get("max_rank", 1))
	_ware(row, "Dù che mưa", "do_du", int(rules.price), "Có %d/%d cây. Mưa thì bàn có dù mới có khách ngồi." % [owned, tables],
		"" if street and owned < tables else ("Đủ dù rồi" if street else "Có mái che"), {"type": "umbrella/buy"}, "Đã mua một cây dù, cất ở góc bừa bộn")
	var bench: Dictionary = host.content.balance.bench
	_ware(row, "Ghế đá chờ", "bench", int(bench.price), "Khách chờ bàn được ngồi nên kiên nhẫn lâu hơn.",
		"" if int(g.state.get("bench", 0)) == 0 else "Đã có", {"type": "bench/buy"}, "Đã mua ghế đá cho khách chờ bàn")
	var foot := _row(v)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	_wallet(foot)


func _ware(row: Node, title: String, image: String, cost: int, words: String, done: String, cmd: Dictionary, said: String) -> void:
	var made := _card(row, title, image, row.get_child_count() + 1, 460)
	var tag := Kit.price(made[0], cost, 32)
	tag.reset_size()
	tag.position = Vector2(CARD.x - tag.size.x - 12, 150)
	var l := Kit.label(made[1], words, 25, Kit.MUTED, 600, true)
	l.custom_minimum_size = Vector2(CARD.x - 40, 104)
	var b := Kit.button(made[1], done if done != "" else "Mua", "main", func():
		host._cmd(cmd, said)
		refresh())
	b.disabled = done != "" or int(host.game.state.money) < cost
	b.size_flags_vertical = SIZE_SHRINK_END | SIZE_EXPAND


# ---------- cài đặt ----------

func _settings() -> void:
	var v := _sheet("Cài đặt", Vector2(900, 800))
	_hud_size(v)
	_setting(v, "Tốc độ")
	var r := _row(v, 14)
	for s in [1.0, 2.0, 3.0]:
		var b := Kit.button(r, "x%d" % int(s), "gold" if host.speed == s else "plain", func():
			host._set_speed(s)
			refresh(), "", 36)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
	_setting(v, "Để thử game")
	var t := _row(v, 14)
	var auto := Kit.button(t, "Tự phục vụ: %s" % ("bật" if host.auto_serve else "tắt"), "good" if host.auto_serve else "plain", func():
		host.auto_serve = not host.auto_serve
		refresh())
	auto.size_flags_horizontal = SIZE_EXPAND_FILL
	var load_test := Kit.button(t, "FPS", "plain", func(): get_tree().change_scene_to_file("res://scenes/stress_test.tscn"))
	load_test.size_flags_horizontal = SIZE_EXPAND_FILL
	Kit.gap(v).size_flags_vertical = SIZE_EXPAND_FILL
	var foot := _row(v, 20)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	Kit.button(foot, "Hướng dẫn", "plain", open.bind("guide"), "tip", 34).custom_minimum_size = Vector2(340, 104)
	Kit.button(foot, "Chơi tiếp", "main", close, "", 38).custom_minimum_size = Vector2(340, 104)


## Thanh chỉnh cỡ HUD: kéo tới đâu HUD phía sau đổi tới đó, thả tay thì nhớ lại cho lần sau.
func _hud_size(v: Node) -> void:
	var head := _row(v, 14)
	_setting(head, "Cỡ nút và bảng trên màn hình")
	var now := Kit.label(head, "", 31, Kit.CHILI, 700)
	now.size_flags_horizontal = SIZE_EXPAND_FILL
	var r := _row(v, 6)
	Kit.picture(r, "menu", 44).size_flags_vertical = SIZE_SHRINK_CENTER
	var bar := Slide.new()
	var span := Prefs.hud_range()
	bar.low = span.x
	bar.high = span.y
	bar.step = Prefs.HUD_STEP
	bar.value = host.hud.zoom
	bar.custom_minimum_size = Vector2(0, 100)
	bar.size_flags_horizontal = SIZE_EXPAND_FILL
	r.add_child(bar)
	Kit.picture(r, "menu", 84).size_flags_vertical = SIZE_SHRINK_CENTER
	Kit.gap(r, Vector2(6, 0))
	var apply := func(k: float) -> void:
		host.hud.set_zoom(k)
		now.text = "%d%%" % roundi(k * 100.0)
	apply.call(host.hud.zoom)
	bar.moved.connect(apply)
	bar.dropped.connect(Prefs.save_hud_scale)
	Kit.button(r, "Mặc định", "plain", func():
		bar.set_to(Prefs.hud_default())
		apply.call(bar.value)
		Prefs.save_hud_scale(bar.value), "", 28).size_flags_vertical = SIZE_SHRINK_CENTER


func _setting(v: Node, words: String) -> void:
	Kit.label(v, words, 31, Kit.LINE, 700)


# ---------- hướng dẫn: sổ tay mở sẵn, mục bên trái, trang bên phải ----------

func _guide() -> void:
	var v := _sheet("Hướng dẫn", Vector2(1560, 900))
	var book := _row(v, 28)
	book.size_flags_vertical = SIZE_EXPAND_FILL
	var list := _col(book, 10)
	var page: Dictionary
	for p in Guide.pages(host.game):
		var on: bool = p.id == guide_page
		if on:
			page = p
		var b := Kit.button(list, p.title, "gold" if on else "plain", func():
			guide_page = p.id
			refresh(), p.icon, 29)
		b.custom_minimum_size = Vector2(400, 108)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var right := _page_of(book, page.title)
	right.add_theme_constant_override("separation", 14)
	match page.art:
		"day": _art_day(right)
		"gear": _art_gear(right)
		"weather": _art_weather(right)
	for r in page.rows:
		var line := _row(right, 20)
		line.size_flags_vertical = SIZE_EXPAND_FILL
		var pic: Control = _mood_ring(line, r[0].trim_prefix("@")) if r[0].begins_with("@") else Kit.picture(line, r[0], 84)
		pic.custom_minimum_size = Vector2(92, 92)
		pic.size_flags_vertical = SIZE_SHRINK_CENTER
		var words := _col(line, -2)
		words.size_flags_horizontal = SIZE_EXPAND_FILL
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		Kit.label(words, r[1], 31, Kit.LINE, 700)
		Kit.label(words, r[2], 27, Kit.INK, 600, true)


func _art(parent: Node, tall: float, how: Callable) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, tall)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.draw.connect(func(): how.call(c))
	parent.add_child(c)
	return c


## Vòng kiên nhẫn như trên đầu khách.
func _mood_ring(parent: Node, mood: String) -> Control:
	return _art(parent, 92, func(c: Control):
		var mid := c.size / 2.0
		var part: float = {"green": 0.86, "yellow": 0.42, "red": 0.17}[mood]
		Kit.draw(c, "p_dial", mid, 92)
		c.draw_arc(mid, 31.7, -PI / 2.0, -PI / 2.0 + TAU * part, 32, Kit.MOOD[mood], 8.2, true)
		Kit.draw(c, {"green": "happy", "yellow": "calm", "red": "sad"}[mood], mid, 52))


## Dải ngày như trong đồng hồ, có ghi giờ.
func _art_day(parent: Node) -> void:
	_art(parent, 118, func(c: Control):
		var b: Dictionary = host.content.balance
		var x0 := 40.0
		var long := c.size.x - 80.0
		var at := func(m: float) -> float: return x0 + long * (m - float(b.time.open_minute)) / float(b.time.close_minute - b.time.open_minute)
		Kit.bar(c, Vector2(x0, 34), long, 30, Kit.DARK)
		for s in b.shifts:
			Kit.bar(c, Vector2(at.call(float(s.from)), 34), at.call(float(s.to)) - at.call(float(s.from)), 30, Kit.LEAF.lerp(Kit.LIGHT, 0.35))
			for m in [s.from, s.to]:
				Kit.text(c, Vector2(at.call(float(m)), 78), "%dh" % (int(m) / 60) if int(m) % 60 == 0 else Guide.clock(m), 25, Kit.MUTED)
		for r in host.content.lines[host.game.state.line].get("rush", []):
			Kit.bar(c, Vector2(at.call(float(r.from)), 34), at.call(float(r.to)) - at.call(float(r.from)), 30, Kit.CHILI.lerp(Kit.LIGHT, 0.2))
		var x := x0
		for k in [[Kit.LEAF.lerp(Kit.LIGHT, 0.35), "giờ bán"], [Kit.CHILI.lerp(Kit.LIGHT, 0.2), "giờ đông khách"], [Kit.DARK, "giờ nghỉ"]]:
			Kit.disc(c, Vector2(x + 11, 103), 11, k[0])
			Kit.text(c, Vector2(x + 30, 112), k[1], 25, Kit.INK, HORIZONTAL_ALIGNMENT_LEFT)
			x += 74.0 + Kit.width(k[1], 25))


## Món nào học xong có thêm đồ nấu nào.
func _art_gear(parent: Node) -> void:
	var r := _row(parent, 12)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	var done := []
	for id in host.GEAR:
		var gear: String = host.GEAR[id]
		if done.has(gear):
			continue
		done.append(gear)
		var c := _col(r, -4)
		c.size_flags_horizontal = SIZE_EXPAND_FILL
		var pair := _row(c, 2)
		pair.alignment = BoxContainer.ALIGNMENT_CENTER
		Kit.picture(pair, "mon_" + id, 124)
		Kit.label(pair, "+", 44, Kit.LEAF, 700).size_flags_vertical = SIZE_SHRINK_CENTER
		Kit.picture(pair, GEAR_PIC[gear], 124)
		Kit.label(c, "%s: %s" % [tr(host.content.recipes[id].name).get_slice(" đường phố", 0), gear], 24, Kit.MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## Trời nào khách dễ chịu, trời nào mau nản.
func _art_weather(parent: Node) -> void:
	var groups := Guide.weather_groups(host.content)
	var r := _row(parent, 30)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	for k in [["good", "khách kiên nhẫn lâu hơn", Kit.LEAF], ["bad", "khách mau nản hơn", Kit.BRICK]]:
		var c := _col(r, -2)
		var icons := _row(c, 2)
		icons.alignment = BoxContainer.ALIGNMENT_CENTER
		for id in groups[k[0]]:
			Kit.picture(icons, Hud.WEATHER_ICON[id], 84)
		Kit.label(c, k[1], 26, k[2], 700).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


# ---------- hết ngày: sổ thu chi ----------

func _day() -> void:
	var g = host.game
	var st: Dictionary = g.state.restaurant.stats
	var served := int(st.get("served", 0))
	var lost := int(st.get("walkouts", 0))
	var rate := served / float(maxi(1, served + lost))
	var stars := 0 if served == 0 else (3 if rate >= 0.9 else (2 if rate >= 0.7 else (1 if rate >= 0.4 else 0)))
	var v := _sheet("Hết ngày %d" % g.state.day, Vector2(1240, 770), false)
	var book := _row(v, 36)
	book.size_flags_vertical = SIZE_EXPAND_FILL
	var left := _page_of(book, "Khách hôm nay")
	var tiles := _row(left, 12)
	for t in [["happy", served, "bàn vui vẻ"], ["sad", lost, "bàn bỏ về"], ["plate", int(st.get("dishes", 0)), "món đã bán"]]:
		var c := _col(tiles, -4)
		c.size_flags_horizontal = SIZE_EXPAND_FILL
		Kit.picture(c, t[0], 88).size_flags_horizontal = SIZE_SHRINK_CENTER
		Kit.label(c, str(t[1]), 48, Kit.INK, 700).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		Kit.label(c, t[2], 24, Kit.MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var line := _row(left, 4)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in 3:
		Kit.picture(line, "star" if i < stars else "star_off", 92)
	var words := "Hôm nay chưa có khách nào ghé." if served + lost == 0 else ("Khách nào cũng vui hết trơn!" if rate >= 0.9 else ("Khá ổn, mai nhanh tay hơn chút nhé." if rate >= 0.7 else "Nhiều khách bỏ về quá, mai coi lại nha."))
	var say := Kit.label(left, words, 26, Kit.MUTED, 600, true)
	say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var right := _page_of(book, "Sổ thu tiền")
	var revenue := int(st.get("revenue", 0))
	var tips := int(st.get("tips", 0))
	_ledger(right, "Bán món", revenue, Kit.INK)
	_ledger(right, "Khách cho thêm", tips, Kit.LEAF)
	_ledger(right, "Thu trong ngày", revenue + tips, Kit.INK, 38)
	Kit.gap(right).size_flags_vertical = SIZE_EXPAND_FILL
	_ledger(right, "Tiền trong ví", int(g.state.money), Kit.BRICK if g.state.money < 0 else Kit.INK, 38)
	var go := Kit.button(v, "Sang ngày mới", "main", host._next_day, "sun", 40)
	go.custom_minimum_size = Vector2(440, 112)
	go.size_flags_horizontal = SIZE_SHRINK_CENTER


func _page_of(book: Node, title: String) -> VBoxContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = SIZE_EXPAND_FILL
	p.custom_minimum_size.x = 540
	p.add_theme_stylebox_override("panel", Kit.patch("p_card", Vector4(20, 20, 20, 26), Vector4(30, 24, 30, 30)))
	book.add_child(p)
	var c := _col(p, 16)
	var t := Kit.tape(c, title, 31, -1.4)
	t.size_flags_horizontal = SIZE_SHRINK_CENTER
	return c


func _ledger(parent: Node, words: String, amount: int, color: Color, size_text := 32) -> void:
	var r := _row(parent, 8)
	Kit.label(r, words, size_text - 3, Kit.INK if size_text > 34 else Kit.MUTED, 700 if size_text > 34 else 600).size_flags_horizontal = SIZE_EXPAND_FILL
	Kit.label(r, Kit.number(amount), size_text + 2, color, 700)
	Kit.picture(r, "coin", size_text * 1.25)
	var rule := ColorRect.new()
	rule.color = Kit.DARK
	rule.custom_minimum_size.y = 3
	parent.add_child(rule)
