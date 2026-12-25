extends Control
## Cần joystick cho điện thoại. Chạm đâu trong vùng này thì đế cần nhảy tới đó, khỏi phải nhìn xuống tìm; thả tay thì về chỗ cũ.
## Đọc `value`: hướng và độ mạnh (0..1), x sang phải, y xuống dưới. Chỉ nghe đúng ngón đã chạm vào nó: tay kia vẫn xoay camera, bấm nút được.

const Kit := preload("res://scripts/ui/kit.gd")

const BASE := 132.0           ## bán kính đế
const KNOB := 58.0
const TRAVEL := 92.0          ## kéo núm xa đế chừng này là chạy hết tốc độ
const DEAD := 14.0            ## nhích nhẹ hơn chừng này thì coi như chưa đẩy
const SLOW := 0.42            ## đẩy hờ thì đi chậm bằng chừng này
const ZONE := Vector2(BASE * 2.0 + 150.0, BASE * 2.0 + 62.0)

var value := Vector2.ZERO
var held := false
var finger := -1              ## số thứ tự ngón đang giữ; -1 = chuột
var _base := Vector2.ZERO
var _knob := Vector2.ZERO     ## núm so với đế


func _init() -> void:
	custom_minimum_size = ZONE
	size = ZONE
	_base = _rest()
	set_process(false)


func _rest() -> Vector2:
	return Vector2(BASE + 18.0, ZONE.y - BASE - 20.0)


func _notification(what: int) -> void:   # có cuộc gọi, kéo thanh thông báo...: buông cần
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_VISIBILITY_CHANGED:
		release()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse and e.device == InputEvent.DEVICE_ID_EMULATION:   # chuột giả từ ngón tay
		return
	if e is InputEventScreenTouch:
		if e.pressed and not held:
			_grab(e.position, e.index)
		elif not e.pressed and held and e.index == finger:
			release()
	elif e is InputEventScreenDrag and held and e.index == finger:
		_pull(e.position)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed and not held:
			_grab(e.position, -1)
		elif not e.pressed and held and finger == -1:
			release()
	elif e is InputEventMouseMotion and held and finger == -1:
		_pull(e.position)


func _grab(at: Vector2, index: int) -> void:
	held = true
	finger = index
	if at.distance_to(_rest()) > BASE * 0.62:   # chạm ngoài rìa thì dời đế tới dưới ngón tay
		_base = at.clamp(Vector2(BASE * 0.8, BASE * 0.8), ZONE - Vector2(BASE * 0.6, BASE * 0.8))
	else:
		_base = _rest()
	_pull(at)
	set_process(true)


func _pull(at: Vector2) -> void:
	var way := at - _base
	_knob = way.limit_length(TRAVEL)
	var far := way.length()
	value = Vector2.ZERO if far < DEAD else way.normalized() * lerpf(SLOW, 1.0, clampf((far - DEAD) / (TRAVEL * 0.8 - DEAD), 0.0, 1.0))
	queue_redraw()


func release() -> void:
	held = false
	finger = -1
	value = Vector2.ZERO


func _process(delta: float) -> void:   # thả tay: núm và đế trượt về chỗ cũ
	if held:
		return
	var k := 1.0 - exp(-delta * 18.0)
	_knob = _knob.lerp(Vector2.ZERO, k)
	_base = _base.lerp(_rest(), k)
	if _knob.length() < 0.5 and _base.distance_to(_rest()) < 0.5:
		_knob = Vector2.ZERO
		_base = _rest()
		set_process(false)
	queue_redraw()


func _draw() -> void:
	var a := 1.0 if held else 0.82
	draw_circle(_base, BASE, Color(Kit.LIGHT, 0.42 * a), true, -1.0, true)
	draw_circle(_base, BASE - 3.0, Color(Kit.LINE, 0.62 * a), false, 6.0, true)
	for i in 4:   # bốn mũi tên nhỏ, hướng đang đẩy thì đậm lên
		var d := Vector2.RIGHT.rotated(i * PI / 2.0)
		var side := d.orthogonal() * 13.0
		var tip := _base + d * (BASE - 20.0)
		draw_polyline(PackedVector2Array([tip - d * 13.0 + side, tip, tip - d * 13.0 - side]), Color(Kit.LINE, (0.35 + 0.6 * clampf(value.dot(d), 0.0, 1.0)) * a), 6.0, true)
	var at := _base + _knob
	draw_circle(at + Vector2(0, 6), KNOB, Color(Kit.WOOD_DARK, a), true, -1.0, true)
	draw_circle(at, KNOB, Color(Kit.LINE, a), true, -1.0, true)
	draw_circle(at, KNOB - 5.0, Color(Kit.CHILI.lightened(0.1) if held else Kit.CHILI, a), true, -1.0, true)
	draw_circle(at, 17.0, Color(Kit.LIGHT, a), true, -1.0, true)
