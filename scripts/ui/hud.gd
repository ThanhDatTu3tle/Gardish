extends Control
## HUD của quán: mọi khối là một món đồ thật của chủ quán. Luật + bố cục: docs/07-GIAO-DIEN.md.
##   trên trái   nhãn giá đeo dây: cấp (vòng kinh nghiệm), tiền, sao
##   trên giữa   dây phơi phiếu: mỗi nhóm khách một phiếu kẹp gỗ (ticket_rail.gd), chạm phiếu = chạm khách
##   trên phải   lịch bloc xé mỗi ngày + đồng hồ có dải ca bán, nút dừng / tốc độ / cài đặt
##   dưới phải   kệ gỗ đựng nút chính;  dưới trái: giấy nhắc việc
## `host` = greybox.gd. HUD chỉ đọc game.state, mọi hành động gọi lại host / panels.

const Kit := preload("res://scripts/ui/kit.gd")
const Prefs := preload("res://scripts/ui/prefs.gd")
const Rail := preload("res://scripts/ui/ticket_rail.gd")
const Economy := preload("res://scripts/sim/economy.gd")
const Calendar := preload("res://scripts/sim/calendar.gd")
const Floor := preload("res://scripts/sim/floor.gd")

const EDGE := 22.0                      ## cách mép màn hình
const WEATHER_ICON := {"sunny": "sun", "breeze": "breeze", "cloudy": "cloud", "windy": "windy", "rain": "rain", "drizzle": "drizzle", "snow": "snow", "storm": "storm", "heat": "heat"}

var host
var purse: Control
var clock: Control
var page: Control                       ## lịch bloc
var rail: Control
var shelf: Control
var note: Button                        ## giấy nhắc việc
var note_icon: TextureRect
var note_text: Label
var play_btn: Button
var speed_btn: Button
var slots := {}                         ## tên -> Button trên kệ
var bubble_box: PanelContainer          ## dải báo tin (nằm ngoài HUD để lúc sắp xếp vẫn hiện)
var toast_text: Label
var toast_left := 0.0
var toast_layer: Control                ## chứa dải báo tin, cùng cỡ với HUD
var zoom := 1.0                         ## cỡ HUD người chơi chọn (Cài đặt); mọi toạ độ trong file này tính trước khi phóng
var safe := Vector4.ZERO                ## lề tránh tai thỏ (trái, trên, phải, dưới)

var money_shown := 0.0
var _seen := {}                         ## chữ ký từng khối, đổi mới vẽ lại
var _gain := {"n": 0, "t": 0.0}
var _pop := 0.0                         ## đồng xu nảy
var _day := 0


func setup(p_host) -> void:
	host = p_host
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = Kit.theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	purse = _drawn(Vector2(420, 150), _draw_purse)
	clock = _drawn(Vector2(410, 140), _draw_clock)
	page = _drawn(Kit.size_of("p_cal"), _draw_page)
	rail = Rail.new()
	add_child(rail)
	rail.setup(host)
	play_btn = _round("pause", func(): host._toggle_play())
	speed_btn = _round("", func(): host._set_speed(1.0 if host.speed >= 3.0 else host.speed + 1.0))
	speed_btn.add_theme_font_size_override("font_size", 42)
	slots["gear"] = _round("gear", func(): host.panels.open("settings"))
	_build_shelf()
	_build_note()
	_build_toast()
	get_viewport().size_changed.connect(func(): set_zoom(zoom))
	set_zoom(Prefs.hud_scale())


func _drawn(s: Vector2, how: Callable) -> Control:
	var c := Control.new()
	c.size = s
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.draw.connect(how)
	add_child(c)
	return c


func _round(icon: String, cb: Callable) -> Button:
	var b := Kit.button(self, "", "plain", cb)
	for st in [["normal", 0.0], ["hover", 0.0], ["pressed", 5.0]]:   # bấm thì icon lún xuống
		b.add_theme_stylebox_override(st[0], Kit.patch("p_round", Vector4(58, 57, 58, 65), Vector4(10, 8 + st[1], 10, 16 - st[1])))
	b.size = Vector2(Kit.BTN, Kit.BTN + 8)
	if icon != "":
		_set_icon(b, icon)
	return b


func _set_icon(b: Button, icon: String) -> void:
	b.icon = Kit.tex(icon)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER


# ---------- xếp chỗ ----------

## Đổi cỡ cả HUD: thu phóng node gốc, trải lại cho vừa khít màn hình.
func set_zoom(k: float) -> void:
	zoom = k
	for c in [self, toast_layer]:
		c.scale = Vector2(k, k)
		c.size = get_viewport_rect().size / k
	_place()


func _place() -> void:
	safe = _safe_area()
	var l := EDGE + safe.x
	var r := size.x - EDGE - safe.z
	var t := EDGE * 0.6 + safe.y
	var b := size.y - EDGE * 0.7 - safe.w
	purse.position = Vector2(l, t)
	page.position = Vector2(r - page.size.x, t - 4)
	clock.position = Vector2(page.position.x - clock.size.x - 10, t + 6)
	var x := clock.position.x + clock.size.x - 4
	for btn in [slots.gear, speed_btn, play_btn]:
		x -= Kit.BTN
		btn.position = Vector2(x, clock.position.y + clock.size.y + 6)
		x -= 14
	rail.position = Vector2(purse.position.x + purse.size.x + 6, 0)
	rail.size = Vector2(clock.position.x - rail.position.x - 14, 190)
	shelf.position = Vector2(r - shelf.size.x, b - shelf.size.y)
	note.position = Vector2(l, b - note.size.y)
	_place_toast()


## Lề an toàn của điện thoại (tai thỏ, thanh vuốt về nhà), đổi ra đơn vị giao diện. Máy tính = 0.
## Thử trên máy tính: thêm cờ --taitho (giả lề iPhone ngang).
func _safe_area() -> Vector4:
	if OS.get_cmdline_user_args().has("--taitho"):
		return Vector4(145, 0, 145, 40) / zoom
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	var win := Vector2(DisplayServer.window_get_size())
	var a := DisplayServer.get_display_safe_area()
	var k := size.y / maxf(1.0, win.y)
	return Vector4(maxf(0, a.position.x), maxf(0, a.position.y), maxf(0, win.x - a.end.x), maxf(0, win.y - a.end.y)) * k


## Đang đi chợ: chỉ giữ nhãn tiền, cất mọi thứ khác.
func shopping(on: bool) -> void:
	for c in [clock, page, rail, shelf, note, play_btn, speed_btn, slots.gear]:
		c.visible = not on


# ---------- mỗi khung hình ----------

func sync(delta: float) -> void:
	if toast_left > 0.0:
		toast_left -= delta
		if toast_left <= 0.0:
			say("")
	if not visible:
		return
	var g = host.game
	var s: Dictionary = g.state
	if s.day != _day:
		_turn_page(s.day)
	if absf(money_shown - s.money) > 0.5:
		money_shown = lerpf(money_shown, s.money, 1.0 - exp(-delta * 9.0))
	else:
		money_shown = s.money
	_pop = maxf(0.0, _pop - delta * 3.2)
	_gain.t = maxf(0.0, _gain.t - delta)
	_redraw(purse, "%d|%d|%d|%d|%.2f|%.2f" % [roundi(money_shown), s.level, s.xp, s.star_points, _pop, _gain.t])
	_redraw(clock, "%d|%s|%s" % [int(s.minute), s.weather.id, status(g)[0]])
	_redraw(page, str(s.day))
	rail.sync(delta)
	_set_once(play_btn, "play" if host.paused else "pause")
	var sp := "x%d" % int(host.speed)
	if speed_btn.text != sp:
		speed_btn.text = sp
		speed_btn.add_theme_color_override("font_color", Kit.INK if sp == "x1" else Kit.CHILI)
	var learnable: int = host.learnable().size()
	_badge(slots.menu, str(learnable) if learnable > 0 else "")
	_badge(slots.market, "!" if host.low_stock() else "")
	if shelf.visible:
		_sync_note(delta)


func _redraw(c: Control, sig: String) -> void:
	if _seen.get(c) != sig:
		_seen[c] = sig
		c.queue_redraw()


func _set_once(b: Button, icon: String) -> void:
	if b.get_meta("icon", "") != icon:
		b.set_meta("icon", icon)
		_set_icon(b, icon)


# ---------- ví tiền: cấp, xu, sao ----------

func _draw_purse() -> void:
	var s: Dictionary = host.game.state
	var c := purse
	var money := Kit.number(roundi(money_shown))
	var wide := maxf(212.0, Kit.width(money, 46) + 74.0)
	Kit.patch("p_tag", Vector4(24, 24, 100, 34)).draw(c.get_canvas_item(), Rect2(66, 8, wide + 176, 126))
	var bounce := 1.0 + sin(_pop * PI) * 0.28
	Kit.draw(c, "coin", Vector2(174, 44), 62 * bounce)
	Kit.text(c, Vector2(210, 60), money, 46, Kit.BRICK if s.money < 0 else Kit.INK, HORIZONTAL_ALIGNMENT_LEFT)
	# sao: ngôi đang lên đầy dần theo điểm
	var marks: Array = host.content.balance.stars.thresholds
	var left := int(s.star_points)
	for i in marks.size():
		var at := Vector2(168 + i * 43, 101)
		var part := clampf(left / float(marks[i]), 0.0, 1.0)
		left -= int(marks[i])
		Kit.draw(c, "star_off", at, 50)
		if part > 0.0:
			Kit.draw_part(c, "star", at, 50, 1.0 if part >= 1.0 else 0.14 + part * 0.72)
	# huy hiệu cấp: vòng kinh nghiệm
	var mid := Vector2(70, 70)
	Kit.draw(c, "p_badge", mid + Vector2(0, 4))
	var frac := clampf(s.xp / float(Economy.xp_for_level(host.content, s.level)), 0.0, 1.0)
	if frac > 0.01:
		c.draw_arc(mid, 51, -PI / 2.0, -PI / 2.0 + TAU * frac, 48, Kit.CHILI, 13, true)
	Kit.text(c, mid + Vector2(0, -12), "CẤP", 21, Kit.MUTED)
	Kit.text(c, mid + Vector2(0, 29), str(s.level), 46)
	if _gain.t > 0.0:
		var k := clampf(_gain.t / 1.4, 0.0, 1.0)
		Kit.text(c, Vector2(216 + Kit.width(money, 46), 58 - (1.0 - k) * 16), ("+" if _gain.n > 0 else "") + str(_gain.n), 34, Color(Kit.LEAF if _gain.n > 0 else Kit.BRICK, minf(1.0, k * 3.0)), HORIZONTAL_ALIGNMENT_LEFT)


## Tiền vừa vào / ra: số bay lên cạnh ví, đồng xu nảy.
func money_moved(n: int) -> void:
	_gain.n = n + (int(_gain.n) if _gain.t > 0.0 and signi(int(_gain.n)) == signi(n) else 0)
	_gain.t = 1.4
	_pop = 1.0


## Chỗ đồng xu trong ví (để xu từ bàn khách bay về).
func purse_spot() -> Vector2:
	return (purse.position + Vector2(174, 44)) * zoom


# ---------- lịch bloc ----------

func _draw_page() -> void:
	Kit.draw(page, "p_cal", page.size / 2.0)
	_draw_date(page, int(host.game.state.day), true)


func _draw_date(c: Control, day: int, head: bool) -> void:
	var content = host.content
	var d := Calendar.date_of(content, day)
	var sunday: bool = d.weekday == 6
	if head:
		Kit.text(c, Vector2(80, 57), "%s · năm %d" % [tr(content.calendar.seasons[d.season].name).trim_prefix("Mùa "), d.year], 19, Kit.LIGHT)
	Kit.text(c, Vector2(80, 139), str(int(d.day_in_season)), 76, Kit.BRICK if sunday else Kit.INK)
	var fest: Dictionary = Calendar.festival_of(content, host.game.state.country, day, host.game.state.festival_starts)
	var words: String = tr(content.calendar.weekdays[d.weekday])
	Kit.text(c, Vector2(80, 167), words if fest.is_empty() else tr(fest.name), 25 if fest.is_empty() else 20, Kit.BRICK if sunday or not fest.is_empty() else Kit.MUTED)


## Sang ngày mới: tờ cũ bị xé, xoay rơi xuống rồi mờ đi.
func _turn_page(day: int) -> void:
	var old := _day
	_day = day
	if old == 0 or day != old + 1:
		return
	var torn := Control.new()
	torn.size = page.size
	torn.position = page.position
	torn.pivot_offset = Vector2(30, 40)
	torn.mouse_filter = MOUSE_FILTER_IGNORE
	torn.draw.connect(func():
		Kit.draw(torn, "p_page", torn.size / 2.0)
		_draw_date(torn, old, false))
	add_child(torn)
	var t := create_tween().set_parallel()
	t.tween_property(torn, "rotation_degrees", 38.0, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_property(torn, "position", torn.position + Vector2(-90, 420), 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(0.15)
	t.tween_property(torn, "modulate:a", 0.0, 0.35).set_delay(0.85)
	t.chain().tween_callback(torn.queue_free)


# ---------- đồng hồ ----------

## Trạng thái quán: [chữ trên con dấu, màu].
func status(g) -> Array:
	var m := float(g.state.minute)
	var shift := Floor.shift_at(g, m)
	if Floor.accepting(g, m):
		for r in g.content.lines[g.state.line].get("rush", []):
			if m >= float(r.from) and m < float(r.to):
				return ["Đông khách", Kit.CHILI]
		return ["Mở cửa", Kit.LEAF]
	if not shift.is_empty():
		return ["Sắp nghỉ", Kit.MUTED]
	for s in g.content.balance.shifts:
		if m < float(s.from):
			return ["Mở lúc %d:%02d" % [int(s.from) / 60, int(s.from) % 60], Kit.MUTED]
	return ["Đóng cửa", Kit.BRICK]


func _draw_clock() -> void:
	var g = host.game
	var m := float(g.state.minute)
	var c := clock
	Kit.paper().draw(c.get_canvas_item(), Rect2(Vector2.ZERO, c.size))
	Kit.draw(c, WEATHER_ICON.get(g.state.weather.id, "sun"), Vector2(50, 47), 72)
	Kit.text(c, Vector2(92, 64), "%02d:%02d" % [int(m) / 60, int(m) % 60], 46, Kit.INK, HORIZONTAL_ALIGNMENT_LEFT)
	var st := status(g)
	var size_text := 25 if Kit.width(st[0], 25) < 150.0 else 22
	var w := Kit.width(st[0], size_text) + 22.0
	c.draw_set_transform(Vector2(c.size.x - 20 - w / 2.0, 47), deg_to_rad(-3.5))
	c.draw_style_box(_stamp(st[1]), Rect2(-w / 2.0, -21, w, 42))
	Kit.text(c, Vector2(0, 9), st[0], size_text, st[1])
	c.draw_set_transform(Vector2.ZERO)
	# dải ngày 5 giờ sáng tới 11 giờ đêm: khúc màu là ca bán, khúc cam là giờ đông khách
	var time: Dictionary = g.content.balance.time
	var x0 := 26.0
	var span := c.size.x - 52.0
	var at := func(minute: float) -> float: return x0 + span * clampf((minute - float(time.open_minute)) / float(time.close_minute - time.open_minute), 0.0, 1.0)
	_bar(c, x0, x0 + span, Kit.DARK)
	for s in g.content.balance.shifts:
		_bar(c, at.call(float(s.from)), at.call(float(s.to)), Kit.LEAF.lerp(Kit.LIGHT, 0.35))
	for r in g.content.lines[g.state.line].get("rush", []):
		_bar(c, at.call(float(r.from)), at.call(float(r.to)), Kit.CHILI.lerp(Kit.LIGHT, 0.2))
	Kit.draw(c, "sun" if m >= 330.0 and m < 1090.0 else "moon", Vector2(at.call(m), 101), 50)


func _bar(c: Control, a: float, b: float, color: Color) -> void:
	Kit.bar(c, Vector2(a, 101), b - a, 14, color)


func _stamp(color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(color, 0.12)
	sb.border_color = color
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(9)
	return sb


# ---------- kệ gỗ ----------

const SHELF := [["menu", "menu", "Thực đơn"], ["market", "market", "Đi chợ"], ["shop", "shop", "Mua sắm"], ["arrange", "arrange", "Sắp xếp"]]
const SLOT := 152.0

func _build_shelf() -> void:
	shelf = Control.new()
	shelf.mouse_filter = MOUSE_FILTER_IGNORE
	shelf.size = Vector2(SHELF.size() * SLOT + 72, 190)
	add_child(shelf)
	shelf.draw.connect(func(): Kit.patch("p_shelf", Vector4(40, 34, 40, 16)).draw(shelf.get_canvas_item(), Rect2(0, 96, shelf.size.x, 92)))
	for i in SHELF.size():
		var id: String = SHELF[i][0]
		var b := Button.new()
		b.focus_mode = FOCUS_NONE
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		b.position = Vector2(36 + i * SLOT, 0)
		b.size = Vector2(SLOT, 184)
		b.pressed.connect(host.shelf_pressed.bind(id))
		b.button_down.connect(_squash.bind(b, 1.0))
		b.button_up.connect(_squash.bind(b, 0.0))
		shelf.add_child(b)
		b.set_meta("press", 0.0)
		b.set_meta("badge", "")
		b.draw.connect(_draw_slot.bind(b, SHELF[i][1], SHELF[i][2]))
		slots[id] = b


func _squash(b: Button, to: float) -> void:
	var t := create_tween()
	t.tween_method(func(v: float):
		b.set_meta("press", v)
		b.queue_redraw(), float(b.get_meta("press")), to, 0.08 if to > 0.0 else 0.26).set_trans(Tween.TRANS_BACK if to == 0.0 else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Món đồ đứng trên mặt kệ, tên khắc ở cạnh trước. Bấm thì món đồ nhún xuống.
func _draw_slot(b: Button, icon: String, words: String) -> void:
	var press: float = b.get_meta("press")
	var foot := Vector2(SLOT / 2.0, 124)
	b.draw_set_transform(foot + Vector2(0, -4), 0.0, Vector2(1.0, 0.24))
	Kit.disc(b, Vector2.ZERO, 46, Color(Kit.LINE, 0.28))
	b.draw_set_transform(foot, 0.0, Vector2(1.0 + press * 0.10, 1.0 - press * 0.14))
	Kit.draw(b, icon, Vector2(0, -56), 124)
	b.draw_set_transform(Vector2.ZERO)
	b.draw_string_outline(Kit.bold(), Vector2(SLOT / 2.0 - Kit.width(words, 28) / 2.0, 158), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, 9, Kit.LINE)
	Kit.text(b, Vector2(SLOT / 2.0, 158), words, 28, Kit.LIGHT)
	var tag: String = b.get_meta("badge")
	if tag != "":
		var at := Vector2(SLOT - 28, 30)
		Kit.count(b, at, tag, 19)


func _badge(b: Button, words: String) -> void:
	if b.get_meta("badge") != words:
		b.set_meta("badge", words)
		b.queue_redraw()


# ---------- giấy nhắc việc ----------

func _build_note() -> void:
	note = Button.new()
	note.focus_mode = FOCUS_NONE
	for st in ["normal", "hover", "pressed"]:
		note.add_theme_stylebox_override(st, Kit.paper())
	note.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	note.size = Vector2(560, 112)
	note.pressed.connect(func(): host.show_job())
	add_child(note)
	note_icon = Kit.picture(note, "tip", 70)
	note_icon.position = Vector2(20, 16)
	note_icon.size = Vector2(72, 72)
	note_text = Kit.label(note, "", 27, Kit.INK, 600, true)
	note_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note_text.position = Vector2(104, 12)
	note_text.size = Vector2(430, 80)
	note_text.mouse_filter = MOUSE_FILTER_IGNORE
	note.modulate.a = 0.0


func _sync_note(delta: float) -> void:
	var hint: Array = host.hint()          # [icon, chữ]; rỗng = không có gì phải nhắc
	var want := 0.0 if hint.is_empty() else 1.0
	note.modulate.a = move_toward(note.modulate.a, want, delta * 5.0)
	note.visible = note.modulate.a > 0.01
	if hint.is_empty() or note_text.text == hint[1]:
		return
	note_text.text = hint[1]
	note_icon.texture = Kit.tex(hint[0])
	var line := Kit.width(hint[1], 27, 600)
	var wide := clampf(line + 12.0 if line <= 430.0 else line * 0.56 + 40.0, 240.0, 560.0)
	note_text.size = Vector2(wide, 80)
	note.size = Vector2(wide + 134, 112)
	note.pivot_offset = Vector2(0, 112)
	note.scale = Vector2(0.94, 0.94)
	create_tween().tween_property(note, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ---------- dải báo tin ----------

func _build_toast() -> void:
	toast_layer = Control.new()
	toast_layer.mouse_filter = MOUSE_FILTER_IGNORE
	bubble_box = PanelContainer.new()
	bubble_box.theme = Kit.theme()
	bubble_box.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	bubble_box.mouse_filter = MOUSE_FILTER_IGNORE
	bubble_box.add_theme_stylebox_override("panel", Kit.lift(Kit.PAPER, Kit.LINE, 34, 6.0, Vector4(34, 8, 34, 16)))
	toast_text = Kit.label(bubble_box, "", 29, Kit.INK, 700)
	bubble_box.modulate.a = 0.0
	bubble_box.resized.connect(_place_toast)
	toast_layer.add_child(bubble_box)
	get_parent().add_child.call_deferred(toast_layer)


func _place_toast() -> void:
	if bubble_box != null:
		bubble_box.position = Vector2((size.x - bubble_box.size.x) / 2.0, 204 + safe.y)
		bubble_box.pivot_offset = bubble_box.size / 2.0


## Báo một câu ngắn, tự tắt sau `hold` giây. Chuỗi rỗng = cất ngay.
func say(words: String, hold := 2.6) -> void:
	if words == "":
		toast_left = 0.0
		create_tween().tween_property(bubble_box, "modulate:a", 0.0, 0.14)
		return
	toast_left = hold
	if toast_text.text != words or bubble_box.modulate.a < 0.5:
		toast_text.text = words
		bubble_box.reset_size()
		_place_toast()
		bubble_box.scale = Vector2(0.86, 0.86)
		var t := create_tween().set_parallel()
		t.tween_property(bubble_box, "modulate:a", 1.0, 0.1)
		t.tween_property(bubble_box, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
