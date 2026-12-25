extends RefCounted
## Bộ đồ nghề giao diện "cuốn sổ của chủ quán": bảng màu, chữ Mali, hình lấy từ atlas, khung giấy / gỗ / nút nổi, chủ đề chung.
## Luật màu + vật liệu: docs/02-ART-BIBLE.md mục 2 và 4; bố cục HUD: docs/07-GIAO-DIEN.md.
## Hình nằm trong MỘT tấm atlas (assets/ui/atlas.png) nên cả HUD vẽ gộp; thêm hình: tools/ui/svg + scripts/dev/bake_ui.gd.
## Đơn vị: màn hình cao 1080. Trên iPhone ngang 1 pt ≈ 2,45 đơn vị, nên nút bấm phải từ 108 đơn vị trở lên (44 pt).

const PAPER := Color("#F6EAD0")
const LIGHT := Color("#FFFAF1")
const DARK := Color("#ECDCB8")
const INK := Color("#3B2A1E")
const MUTED := Color("#8A735C")
const LINE := Color("#5E3416")
const WOOD_LIGHT := Color("#E0A86A")
const WOOD := Color("#C98B4F")
const WOOD_DARK := Color("#8A5A35")
const CHILI := Color("#E2703A")         ## hành động chính
const TURMERIC := Color("#F2B23E")      ## tiền, thưởng, đang chọn
const LEAF := Color("#5A9E4B")          ## tốt, xong, đang bán
const BRICK := Color("#C8483A")         ## xấu, thiếu, mất
const JADE := Color("#3F9A8C")          ## đi chỗ khác
const MOOD := {"green": LEAF, "yellow": TURMERIC, "red": BRICK}

const FONT_DIR := "res://assets/fonts/mali-%s-%d-normal.woff2"
const ATLAS := "res://assets/ui/atlas"
const BTN := 108.0                      ## cỡ nút bấm nhỏ nhất

static var _tex: Texture2D
static var _index := {}
static var _fonts := {}
static var _cuts := {}
static var _theme: Theme


# ---------- chữ ----------

static func font(weight := 600) -> Font:
	if not _fonts.has(weight):
		var f: FontFile = load(FONT_DIR % ["latin", weight])
		f.fallbacks = [load(FONT_DIR % ["vietnamese", weight])]
		_fonts[weight] = f
	return _fonts[weight]


static func bold() -> Font:
	return font(700)


# ---------- hình trong atlas ----------

static func _open() -> void:
	if _tex == null:
		_tex = load(ATLAS + ".png")
		_index = JSON.parse_string(FileAccess.get_file_as_string(ATLAS + ".json"))


static func has(name: String) -> bool:
	_open()
	return _index.has(name)


static func cut(name: String) -> Rect2:
	_open()
	var a: Array = _index[name]
	return Rect2(a[0], a[1], a[2], a[3])


## Cỡ hiển thị tự nhiên (đơn vị giao diện).
static func size_of(name: String) -> Vector2:
	return cut(name).size / float(_index["_px"])


static func tex(name: String) -> AtlasTexture:
	if not _cuts.has(name):
		var t := AtlasTexture.new()
		t.region = cut(name)
		t.atlas = _tex
		_cuts[name] = t
	return _cuts[name]


## Vẽ một hình vào khung vuông / chữ nhật, tâm ở `at`, bề cao `tall` (0 = cỡ tự nhiên).
static func draw(on: CanvasItem, name: String, at: Vector2, tall := 0.0, tint := Color.WHITE) -> void:
	var s := size_of(name)
	if tall > 0.0:
		s *= tall / s.y
	on.draw_texture_rect_region(_tex, Rect2(at - s / 2.0, s), cut(name), tint)


## Vẽ phần bên trái của hình (0..1), để tô ngôi sao đầy dần.
static func draw_part(on: CanvasItem, name: String, at: Vector2, tall: float, part: float) -> void:
	var c := cut(name)
	var s := c.size * tall / c.size.y
	on.draw_texture_rect_region(_tex, Rect2(at - s / 2.0, Vector2(s.x * part, s.y)), Rect2(c.position, Vector2(c.size.x * part, c.size.y)))


## Hình tròn đặc và thanh bo tròn, lấy từ atlas nên vẽ gộp với icon (draw_circle, draw_line tốn mỗi hình một lần vẽ).
static func disc(on: CanvasItem, at: Vector2, r: float, color: Color) -> void:
	var c := cut("p_disc").grow(-3.0)
	on.draw_texture_rect_region(_tex, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), c, color)


static func bar(on: CanvasItem, a: Vector2, long: float, thick: float, color: Color) -> void:
	var c := cut("p_disc").grow(-3.0)
	var r := thick / 2.0
	var half := Vector2(c.size.x / 2.0, c.size.y)
	long = maxf(long, thick)
	on.draw_texture_rect_region(_tex, Rect2(a.x, a.y - r, r, thick), Rect2(c.position, half), color)
	on.draw_texture_rect_region(_tex, Rect2(a.x + long - r, a.y - r, r, thick), Rect2(c.position + Vector2(half.x, 0), half), color)
	if long > thick:
		on.draw_texture_rect_region(_tex, Rect2(a.x + r, a.y - r, long - thick, thick), Rect2(c.get_center() - Vector2(4, c.size.y / 2.0), Vector2(8, c.size.y)), color)


## Con số trong chấm cam.
static func count(on: CanvasItem, at: Vector2, words: String, r := 17.0) -> void:
	disc(on, at, r + 3.0, LIGHT)
	disc(on, at, r, CHILI)
	text(on, at + Vector2(0, r * 0.48), words, int(r * 1.42), LIGHT)


static func text(on: CanvasItem, at: Vector2, words: String, size: int, color := INK, align := HORIZONTAL_ALIGNMENT_CENTER, weight := 700) -> void:
	var f := font(weight)
	var w := f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x := at.x - (w / 2.0 if align == HORIZONTAL_ALIGNMENT_CENTER else (w if align == HORIZONTAL_ALIGNMENT_RIGHT else 0.0))
	on.draw_string(f, Vector2(x, at.y), words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


static func width(words: String, size: int, weight := 700) -> float:
	return font(weight).get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


static func number(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.right(3) + out
		s = s.left(-3)
	return ("-" if n < 0 else "") + s + out


# ---------- khung ----------

## Khung chín mảnh cắt từ atlas: bốn góc giữ nguyên, cạnh giãn ra. `edge` = lề không giãn (trái, trên, phải, dưới).
class Patch extends StyleBox:
	var tex_rid: RID
	var src: Rect2
	var edge: Vector4
	var px := 1.5

	func _draw(ci: RID, rect: Rect2) -> void:
		var xs := [rect.position.x, rect.position.x + edge.x, rect.end.x - edge.z, rect.end.x]
		var ys := [rect.position.y, rect.position.y + edge.y, rect.end.y - edge.w, rect.end.y]
		var us := [src.position.x, src.position.x + edge.x * px, src.end.x - edge.z * px, src.end.x]
		var vs := [src.position.y, src.position.y + edge.y * px, src.end.y - edge.w * px, src.end.y]
		for j in 3:
			for i in 3:
				var to := Rect2(xs[i], ys[j], xs[i + 1] - xs[i], ys[j + 1] - ys[j])
				if to.size.x > 0.0 and to.size.y > 0.0:
					RenderingServer.canvas_item_add_texture_rect_region(ci, to, tex_rid, Rect2(us[i], vs[j], us[i + 1] - us[i], vs[j + 1] - vs[j]), Color.WHITE, false, false)


## Khối nổi: mặt màu + viền nâu, dưới là bóng đặc. Bấm thì mặt lún xuống.
class Lift extends StyleBox:
	var face := StyleBoxFlat.new()
	var base := StyleBoxFlat.new()
	var drop := 7.0
	var sunk := 0.0

	func _draw(ci: RID, rect: Rect2) -> void:
		base.draw(ci, Rect2(rect.position + Vector2(0, drop), rect.size - Vector2(0, drop)))
		face.draw(ci, Rect2(rect.position + Vector2(0, sunk), rect.size - Vector2(0, drop)))


static func patch(name: String, edge: Vector4, pad := Vector4.ZERO) -> Patch:
	_open()
	var p := Patch.new()
	p.tex_rid = _tex.get_rid()
	p.src = cut(name)
	p.edge = edge
	p.px = float(_index["_px"])
	_margins(p, pad)
	return p


static func _margins(s: StyleBox, pad: Vector4) -> void:
	s.content_margin_left = pad.x
	s.content_margin_top = pad.y
	s.content_margin_right = pad.z
	s.content_margin_bottom = pad.w


static func lift(fill: Color, line := LINE, radius := 24, drop := 7.0, pad := Vector4(28, 14, 28, 20), sunk := 0.0) -> Lift:
	var l := Lift.new()
	l.drop = drop
	l.sunk = sunk
	l.face.bg_color = fill
	l.face.border_color = line
	l.face.set_border_width_all(4)
	l.face.set_corner_radius_all(radius)
	l.face.corner_detail = 10
	l.base.bg_color = WOOD_DARK if line == LINE else line.darkened(0.15)
	l.base.set_corner_radius_all(radius)
	l.base.corner_detail = 10
	_margins(l, pad + Vector4(0, sunk, 0, -sunk))
	return l


static func paper(pad := Vector4(26, 20, 26, 26)) -> Patch:
	return patch("p_paper", Vector4(30, 30, 30, 34), pad)


# ---------- nút ----------

const KINDS := {
	"main": [CHILI, LIGHT], "good": [LEAF, LIGHT], "gold": [TURMERIC, INK], "plain": [LIGHT, INK], "wood": [WOOD_LIGHT, INK],
}


static func paint(b: Button, kind: String, size := 32, radius := 26) -> void:
	var fill: Color = KINDS[kind][0]
	var ink: Color = KINDS[kind][1]
	b.add_theme_stylebox_override("normal", lift(fill, LINE, radius))
	b.add_theme_stylebox_override("hover", lift(fill.lightened(0.08), LINE, radius))
	b.add_theme_stylebox_override("pressed", lift(fill.darkened(0.06), LINE, radius, 7.0, Vector4(28, 14, 28, 20), 5.0))
	b.add_theme_stylebox_override("disabled", lift(DARK, WOOD, radius))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, ink)
	b.add_theme_color_override("font_disabled_color", MUTED)
	b.add_theme_font_override("font", bold())
	b.add_theme_font_size_override("font_size", size)


static func button(parent: Node, words: String, kind: String, cb: Callable, icon := "", size := 32) -> Button:
	var b := Button.new()
	b.text = words
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(BTN, BTN - 12)
	paint(b, kind, size)
	if icon != "":
		b.icon = tex(icon)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 56)
		b.add_theme_constant_override("h_separation", 12)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


# ---------- mảnh ghép nhỏ ----------

static func label(parent: Node, words: String, size := 28, color := INK, weight := 600, wrap := false) -> Label:
	var l := Label.new()
	l.text = words
	l.add_theme_font_override("font", font(weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("line_spacing", -8)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l


static func picture(parent: Node, name: String, tall: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex(name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var s := size_of(name)
	t.custom_minimum_size = s * tall / s.y
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t


static func gap(parent: Node, size := Vector2.ZERO) -> Control:
	var c := Control.new()
	c.custom_minimum_size = size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


## Miếng băng keo có chữ, dán hơi nghiêng.
static func tape(parent: Node, words: String, size := 28, tilt := -1.6) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", patch("p_tape", Vector4(16, 10, 16, 12), Vector4(26, 1, 26, 5)))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := label(p, words, size, LINE, 700)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(p)
	p.resized.connect(func():
		p.pivot_offset = p.size / 2.0
		p.rotation_degrees = tilt)
	return p


## Mác giá có đồng xu.
static func price(parent: Node, amount: int, size := 34) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", patch("p_price", Vector4(36, 14, 12, 16), Vector4(42, 0, 12, 6)))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	p.add_child(row)
	label(row, number(amount), size, INK, 700)
	picture(row, "coin", size * 1.3)
	parent.add_child(p)
	return p


static func theme() -> Theme:
	if _theme == null:
		_theme = Theme.new()
		_theme.default_font = font(600)
		_theme.default_font_size = 28
		_theme.set_color("font_color", "Label", INK)
		var track := StyleBoxFlat.new()
		track.bg_color = DARK
		track.set_corner_radius_all(6)
		track.content_margin_left = 6
		track.content_margin_right = 6
		var thumb: StyleBoxFlat = track.duplicate()
		thumb.bg_color = WOOD
		_theme.set_stylebox("scroll", "VScrollBar", track)
		for s in ["grabber", "grabber_highlight", "grabber_pressed"]:
			_theme.set_stylebox(s, "VScrollBar", thumb)
	return _theme
