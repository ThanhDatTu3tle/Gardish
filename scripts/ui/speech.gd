extends Control
## Bong bóng lời nói của một người trong cảnh: bật lên cạnh đầu, chữ hiện dần như đang nói, nói xong đứng đó một lúc cho kịp đọc rồi tự biến mất.
## Dùng: say("...") rồi mỗi khung hình gọi sync() với chỗ cái đầu trên màn hình. Không nhận chạm.

const Kit := preload("res://scripts/ui/kit.gd")

const WIDE := 470.0           ## chữ dài hơn chừng này thì xuống dòng
const SIZE := 30
const PAD := Vector2(28, 17)
const SPEED := 36.0           ## chữ mỗi giây
const DROP := 6.0             ## bóng đổ dưới bong bóng

var time := -1.0              ## giây từ lúc mở miệng; -1 = đang im
var words := ""
var _label: Label
var _box := Vector2.ZERO      ## cỡ bong bóng
var _tip := Vector2.ZERO      ## mũi nhọn chỉ vào miệng, so với góc trên trái của bong bóng
var _face: StyleBoxFlat
var _base: StyleBoxFlat


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	_label = Kit.label(self, "", SIZE, Kit.INK, 600, true)
	_label.mouse_filter = MOUSE_FILTER_IGNORE
	_label.clip_text = true   # không thì chữ tự đòi cao cả nghìn đơn vị
	_label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_face = StyleBoxFlat.new()
	_face.bg_color = Kit.LIGHT
	_face.border_color = Kit.LINE
	_face.set_border_width_all(4)
	_face.set_corner_radius_all(30)
	_face.corner_detail = 10
	_base = StyleBoxFlat.new()
	_base.bg_color = Kit.WOOD_DARK
	_base.set_corner_radius_all(30)
	_base.corner_detail = 10


func say(text: String) -> void:
	words = text
	time = 0.0
	var f := Kit.font(600)
	var one := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
	var lines := int(ceil(one / WIDE))
	var wide := one + 4.0
	if lines > 1:   # chia dòng cho đều, khỏi rớt một chữ lẻ xuống dòng cuối
		wide = minf(WIDE, one / lines * 1.12 + 24.0)
	_label.text = text
	_label.size = Vector2(wide, 400)
	var tall := _label.get_line_count() * (_label.get_line_height() - 8.0) + 8.0
	_label.size = Vector2(wide, tall)
	_label.position = PAD
	_box = _label.size + PAD * 2.0
	visible = true


func hush() -> void:
	time = -1.0
	visible = false


## Đang phát ra tiếng (chữ còn đang hiện): để người trong cảnh gật gù theo.
func talking() -> bool:
	return time >= 0.0 and time * SPEED < words.length()


## at = giữa mặt, r = bán kính cái đầu trên màn hình, k = cỡ, room = vùng được phép nằm.
func sync(delta: float, at: Vector2, r: float, k: float, room: Rect2) -> void:
	if time < 0.0:
		return
	time += delta
	var spoken := words.length() / SPEED
	var ends := spoken + 2.6 + words.length() * 0.05
	if time > ends:
		hush()
		return
	_label.visible_characters = int(time * SPEED)
	var s := _box * k
	var right := at.x + r + 20.0 * k + s.x <= room.end.x   # bên phải hết chỗ thì qua bên trái
	var p := Vector2(at.x + r + 20.0 * k if right else at.x - r - 20.0 * k - s.x, at.y - r * 0.5 - s.y)
	p = p.clamp(room.position, (room.end - s).max(room.position))
	position = p
	var pop := clampf(time / 0.20, 0.0, 1.0)
	pop = 1.0 + 2.2 * pow(pop - 1.0, 3.0) + 1.2 * pow(pop - 1.0, 2.0)   # bật ra hơi quá rồi về
	scale = Vector2.ONE * k * maxf(0.05, pop)
	modulate.a = clampf((ends - time) / 0.18, 0.0, 1.0)
	_tip = (at + Vector2(r * (0.86 if right else -0.86), r * 0.12) - p) / k
	pivot_offset = _tip
	queue_redraw()


func _draw() -> void:
	draw_style_box(_base, Rect2(Vector2(0, DROP), _box))
	draw_style_box(_face, Rect2(Vector2.ZERO, _box))
	# mũi nhọn: mọc ở cạnh gần cái miệng nhất
	var root := _tip.clamp(Vector2(44, 0), _box - Vector2(44, 0))
	var a: Vector2
	var b: Vector2
	if _tip.y > _box.y - 6.0:   # miệng nằm dưới bong bóng
		root.y = _box.y - 3.0
		a = root - Vector2(15, 0)
		b = root + Vector2(15, 0)
	else:   # bong bóng bị đẩy xuống ngang mặt: mọc ở hông
		root = Vector2(3.0 if _tip.x < _box.x / 2.0 else _box.x - 3.0, clampf(_tip.y, 40.0, _box.y - 40.0))
		a = root - Vector2(0, 13)
		b = root + Vector2(0, 13)
	draw_colored_polygon(PackedVector2Array([a, b, _tip]), Kit.LIGHT)
	draw_polyline(PackedVector2Array([a, _tip, b]), Kit.LINE, 4.0, true)
