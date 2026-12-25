extends Control
## Thanh kéo: rãnh giấy, phần đã kéo màu nghệ, núm tròn. Kéo hoặc chạm chỗ nào núm chạy tới đó.

const Kit := preload("res://scripts/ui/kit.gd")

signal moved(value: float)
signal dropped(value: float)
const PAD := 40.0
var low := 0.0
var high := 1.0
var step := 0.05
var value := 0.5
var held := false


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		held = e.pressed
		if held:
			_to(e.position.x)
		else:
			dropped.emit(value)
		queue_redraw()
		accept_event()
	elif e is InputEventMouseMotion and held:
		_to(e.position.x)
		accept_event()


func _to(x: float) -> void:
	var v := clampf(snappedf(lerpf(low, high, clampf((x - PAD) / (size.x - PAD * 2.0), 0.0, 1.0)), step), low, high)
	if not is_equal_approx(v, value):
		value = v
		queue_redraw()
		moved.emit(v)


func set_to(v: float) -> void:
	value = v
	queue_redraw()


func _draw() -> void:
	var y := size.y / 2.0
	var long := size.x - PAD * 2.0
	var x := PAD + long * inverse_lerp(low, high, value)
	Kit.bar(self, Vector2(PAD - 14, y), long + 28, 28, Kit.LINE)
	Kit.bar(self, Vector2(PAD - 10, y), long + 20, 20, Kit.DARK)
	Kit.bar(self, Vector2(PAD - 10, y), x - PAD + 20, 20, Kit.TURMERIC)
	Kit.disc(self, Vector2(x, y + 5), 38, Kit.WOOD_DARK)
	Kit.disc(self, Vector2(x, y), 38, Kit.LINE)
	Kit.disc(self, Vector2(x, y), 34, Kit.CHILI.lightened(0.1) if held else Kit.CHILI)
	Kit.disc(self, Vector2(x, y), 12, Kit.LIGHT)
