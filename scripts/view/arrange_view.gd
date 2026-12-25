extends Node3D
## Chế độ sắp xếp quán (greybox.gd mở bằng nút "Sắp xếp"): game dừng giờ, cảnh thành bản vẽ xanh có lưới, chạm / kéo một món để dời.
## Món dời được giữ màu thật, còn lại (cảnh, bàn đang có khách) là bản vẽ (assets/shaders/blueprint.gdshader). Luật đặt và lưu chỗ: scripts/sim/arrange.gd, qua lệnh layout/*.

const Arrange := preload("res://scripts/sim/arrange.gd")
const Floor := preload("res://scripts/sim/floor.gd")
const Daylight := preload("res://scripts/view/daylight.gd")
const Kit := preload("res://scripts/ui/kit.gd")

const PICK_LAYER := 2          ## lớp va chạm riêng, không đụng việc chạm khách lúc chơi
const LIFT := 0.06             ## nhấc món lên khi đang kéo
const LIFT_OVER := 0.85        ## đang vướng món khác: nhấc hẳn qua đầu bàn ghế
const MOST := 32               ## nhiều nhất chừng này món một lúc (cỡ mảng trong shader)
const TURNS := [30, 45, 90]    ## các nút xoay, độ
const NAMES := {"cart": "Xe bánh mì", "grill": "Bếp nướng", "steam": "Bàn hấp", "basket": "Giỏ bánh mì", "pass": "Bàn ra món", "stack": "Góc bừa bộn", "bench": "Ghế đá"}
const TABLE_NAMES := {"single": "Bàn đơn", "pair": "Bàn đôi", "four": "Bàn 4 người", "six": "Bàn 6 người"}
## Hộp bao phần nhìn thấy của món (to hơn vùng chiếm chỗ), và cao bao nhiêu mét. Bàn thì lấy vùng chiếm chỗ.
const LOOK := {
	"cart": [Rect2(-1.22, -0.62, 2.44, 1.27), 2.7],
	"grill": [Rect2(-0.62, -0.52, 1.24, 1.04), 1.5],
	"steam": [Rect2(-Floor.STEAM_SIZE / 2.0 - Vector2(0.06, 0.06), Floor.STEAM_SIZE + Vector2(0.12, 0.12)), 1.4],
	"basket": [Rect2(-0.58, -0.58, 1.16, 1.16), 1.3],
	"pass": [Rect2(-Floor.PASS_LENGTH / 2.0 - 0.04, -0.30, Floor.PASS_LENGTH + 0.08, 0.60), 2.65],
	"stack": [Rect2(-1.19, -0.72, 2.64, 2.15), 2.65],
	"bench": [Rect2(-1.28, -0.36, 2.56, 0.66), 0.95],
}
const BLUE := Color(0.10, 0.22, 0.40, 0.94)
const INK := Color(0.90, 0.96, 1.0)
const OK_COLOR := Color(0.36, 0.80, 0.42)
const BAD_COLOR := Color(0.88, 0.32, 0.28)
const PICKED_COLOR := Color(1.0, 0.80, 0.32)

var host: Node3D               ## greybox.gd
var on := false
var preview := false           ## xem thử: ẩn lưới, trả lại màu thật
var selected := ""

var _mat: ShaderMaterial
var _screen: MeshInstance3D
var _ui: CanvasLayer
var _title: Label
var _note: Label
var _turn_btns: Array[Button] = []
var _drop_btn: Button
var _reset_btn: Button
var _preview_btn: Button
var _was_paused := false
var _was_cam: Array = []
var _drag := false             ## ngón tay / chuột đang giữ món
var _moved := false
var _press := Vector2.ZERO
var _finger := -1              ## -1 = chuột
var _grab := Vector2.ZERO
var _at := Vector2.ZERO        ## chỗ đang thử
var _why := ""
var _lift := 0.0


func setup(p_host: Node3D) -> void:
	host = p_host
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://assets/shaders/blueprint.gdshader")
	_mat.render_priority = 127   # vẽ sau cùng, phủ cả chữ và kính
	_screen = MeshInstance3D.new()
	_screen.mesh = QuadMesh.new()
	_screen.material_override = _mat
	_screen.extra_cull_margin = 16384.0
	_screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_screen.visible = false
	add_child(_screen)
	_build_ui()


## Vùng chạm của một món, gắn vào node của món đó.
static func add_handle(node: Node3D, id: String, size: Vector3, offset: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = PICK_LAYER
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = offset
	body.set_meta("item", id)
	node.add_child(body)


static func look(id: String, seats := 0) -> Array:
	if LOOK.has(id):
		return LOOK[id]
	return [Floor._table_rect(seats).grow(0.06), 1.15]


# ---------- vào / ra ----------

func enter() -> void:
	if on:
		return
	on = true
	_was_paused = host.paused
	host.paused = true
	_was_cam = [host.cam_target, host.cam_yaw, host.cam_elev, host.cam_dist]
	_fly([Vector3(2.0, 0, 1.2), 0.0, 62.0, 13.5])
	host.hud.visible = false
	_ui.visible = true
	host.lit_minute = -99.0
	set_preview(false)
	select("")


func leave() -> void:
	if not on:
		return
	_cancel_drag()
	on = false
	selected = ""
	host.paused = _was_paused
	host.lit_minute = -99.0      # trả ánh sáng về giờ trong game
	host.hud.visible = true
	_ui.visible = false
	_screen.visible = false
	_show_crew(true)
	_fly(_was_cam)


func set_preview(yes: bool) -> void:
	preview = yes
	_screen.visible = not yes
	if yes:
		select("")
	_refresh_ui()


func select(id: String) -> void:
	if selected != id and selected != "":
		_lift = 0.0
		host.place_items()
	selected = id
	_why = ""
	if id != "":
		_at = Floor.place_of(host.game, id).pos
	_refresh_ui()


func _fly(to: Array) -> void:
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for i in 4:
		tw.tween_property(host, ["cam_target", "cam_yaw", "cam_elev", "cam_dist"][i], to[i], 0.45)
	tw.tween_method(func(_t: float): host._update_camera(), 0.0, 1.0, 0.45)


## Đội quán và dây điện: ẩn khi đang xếp cho khỏi che.
func _show_crew(yes: bool) -> void:
	for n in host.worker_nodes.values() + host.chef_nodes:
		n.visible = yes
	host.street.get_node("DayDien").visible = yes   # dây điện cắt ngang mặt lưới


## Gọi mỗi khung hình khi đang bật.
func update() -> void:
	_show_crew(preview)   # đội đứng chỗ cũ sẽ che đồ đang xếp
	if preview:
		return
	var g = host.game
	var a := Arrange.area(g)
	_mat.set_shader_parameter("area", _vec4(a))
	var door := Arrange.door_zone(g)
	_mat.set_shader_parameter("no_go", _vec4(door) if door.has_area() else Vector4(1, 1, -1, -1))
	_mat.set_shader_parameter("cell", Arrange.CELL)
	var foot_at := PackedVector4Array()
	var foot_size := PackedVector4Array()
	var keep_at := PackedVector4Array()
	var keep_size := PackedVector4Array()
	var keep_tall := PackedVector2Array()
	var picked := -1
	for id in Arrange.ids(g).slice(0, MOST):
		var p := Floor.place_of(g, id)
		var at: Vector2 = _at if _drag and id == selected else p.pos
		var lift := 0.0
		if id == selected:
			picked = foot_at.size()
			var want := 0.0 if not (_drag and _moved) else (LIFT_OVER if _why == "arrange.overlap" else LIFT)
			_lift = move_toward(_lift, want, host.get_process_delta_time() * 6.0)
			host.item_nodes[id].position = Vector3(at.x, _lift, at.y)
			lift = _lift
		var turn := deg_to_rad(p.rot)
		var spot := Vector4(at.x, at.y, cos(turn), sin(turn))
		foot_at.append(spot)
		foot_size.append(_vec4(Floor.foot(g, id)))
		if not Arrange.locked(g, id):
			var l := look(id, int(Floor.table_by_id(g, id).get("seats", 0)))
			keep_at.append(spot)
			if g.state.umbrellas.open.has(id):
				l = [l[0], 2.65]   # có cây dù (đang gấp lại) đứng giữa bàn
			keep_size.append(_vec4(l[0]))
			keep_tall.append(Vector2(maxf(0.0, lift - LIFT), l[1] + lift))
	_mat.set_shader_parameter("foot_count", foot_at.size())
	_mat.set_shader_parameter("keep_count", keep_at.size())
	_mat.set_shader_parameter("picked", picked)
	for list in [foot_at, foot_size, keep_at, keep_size]:
		list.resize(MOST)
	keep_tall.resize(MOST)
	_mat.set_shader_parameter("foot_at", foot_at)
	_mat.set_shader_parameter("foot_size", foot_size)
	_mat.set_shader_parameter("keep_at", keep_at)
	_mat.set_shader_parameter("keep_size", keep_size)
	_mat.set_shader_parameter("keep_tall", keep_tall)
	_mat.set_shader_parameter("pad_color", PICKED_COLOR if not (_drag and _moved) else (OK_COLOR if _why == "" else BAD_COLOR))


static func _vec4(r: Rect2) -> Vector4:
	return Vector4(r.position.x, r.position.y, r.end.x, r.end.y)


# ---------- chạm, kéo ----------

## Trả true khi ngón tay / chuột đang giữ một món (camera không được xoay theo).
func input(event: InputEvent) -> bool:
	if preview:
		return false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		return _press_at(event.position, -1) if event.pressed else _release()
	if event is InputEventScreenTouch:
		if not event.pressed:
			return _release() if event.index == _finger else false
		if _drag:   # thêm ngón thứ hai: thôi kéo, để camera thu phóng
			_cancel_drag()
			return false
		return _press_at(event.position, event.index) if host.touches.is_empty() else false
	if _drag and (event is InputEventMouseMotion or (event is InputEventScreenDrag and event.index == _finger)):
		_drag_to(event.position)
		return true
	return _drag


func _press_at(pos: Vector2, finger: int) -> bool:
	var id := _item_at(pos)
	if id == "":
		return false
	host.hud.say("")
	select(id)
	_drag = true
	_moved = false
	_press = pos
	_finger = finger
	_grab = _at - _floor_at(pos)
	return true


func _drag_to(pos: Vector2) -> void:
	if not _moved:
		if pos.distance_to(_press) <= host.DRAG_PX:
			return
		if Arrange.locked(host.game, selected):
			host._toast(tr("arrange.guests"))
			_cancel_drag()
			return
		_moved = true
	var g = host.game
	var rot: int = Floor.place_of(g, selected).rot
	var to := Arrange.fit(g, selected, _floor_at(pos) + _grab, rot)
	if to != _at:
		_at = to
		_why = Arrange.blocker(g, selected, to, rot)
		host.hud.say(tr(_why) if _why != "" else "", 60.0)   # đang đỏ thì nói ngay vì sao
		_refresh_ui()


func _release() -> bool:
	if not _drag:
		return false
	var dropped := _moved
	_drag = false
	_moved = false
	if dropped:
		var p := Floor.place_of(host.game, selected)
		_send({"type": "layout/move", "item": selected, "x": _at.x, "y": _at.y, "rot": p.rot})
	host.place_items()
	select(selected)
	return true


func _cancel_drag() -> void:
	if _drag:
		_drag = false
		_moved = false
		host.place_items()
		select(selected)


func _send(cmd: Dictionary) -> void:
	var r: Dictionary = host.game.dispatch(cmd)
	if not r.ok:
		host._toast(tr(r.reason))
	else:
		host.hud.say("")


func _turn(deg: int) -> void:
	var p := Floor.place_of(host.game, selected)
	_send({"type": "layout/move", "item": selected, "x": p.pos.x, "y": p.pos.y, "rot": p.rot + deg})
	select(selected)


func _reset() -> void:
	_send({"type": "layout/reset"})
	select("")


func _item_at(pos: Vector2) -> String:
	var from: Vector3 = host.camera.project_ray_origin(pos)
	var q := PhysicsRayQueryParameters3D.create(from, from + host.camera.project_ray_normal(pos) * 100.0, PICK_LAYER)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.collider.get_meta("item") if not hit.is_empty() and hit.collider.has_meta("item") else ""


func _floor_at(pos: Vector2) -> Vector2:
	var v = Plane(Vector3.UP, 0.0).intersects_ray(host.camera.project_ray_origin(pos), host.camera.project_ray_normal(pos))
	return Vector2(v.x, v.z) if v != null else _at


# ---------- thanh nút kiểu bản vẽ ----------

func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.visible = false
	add_child(_ui)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _theme()
	_ui.add_child(root)
	var bar := PanelContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	root.add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	bar.add_child(row)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	_title = Label.new()
	words.add_child(_title)
	_note = Label.new()
	_note.add_theme_font_size_override("font_size", 24)
	_note.modulate = Color(1, 1, 1, 0.8)
	_note.clip_text = true
	words.add_child(_note)
	for deg in TURNS:
		_turn_btns.append(_button(row, "Xoay %d°" % deg, _turn.bind(deg)))
	_drop_btn = _button(row, "Bỏ chọn", select.bind(""))
	_reset_btn = _button(row, "Về mặc định", _reset)
	_preview_btn = _button(row, "Xem thử", func(): set_preview(not preview))
	_button(row, "Xong", leave)


func _button(parent: Node, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(110, 84)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _refresh_ui() -> void:
	var picked := selected != ""
	for b in _turn_btns:
		b.visible = picked
		b.disabled = picked and Arrange.locked(host.game, selected)
	_drop_btn.visible = picked
	_reset_btn.visible = not picked and not preview
	_preview_btn.visible = not picked
	_preview_btn.text = "Sắp xếp tiếp" if preview else "Xem thử"
	if preview:
		_title.text = "Đang xem thử"
		_note.text = "Quán sẽ trông như vầy khi bán hàng."
	elif not picked:
		_title.text = "Sắp xếp quán"
		_note.text = "Giờ trong game đang dừng. Kéo món còn màu để dời, bấm vào món để xoay."
	else:
		_title.text = NAMES.get(selected, TABLE_NAMES.get(selected.get_slice("_", 0), ""))
		_note.text = tr(_why) if _why != "" else ("Bàn đang có khách nên chưa dời được" if Arrange.locked(host.game, selected) else "Kéo để dời. Nền xanh là đặt được, đỏ là vướng.")


static func _theme() -> Theme:
	var th := Theme.new()
	th.default_font = Kit.font(600)
	th.default_font_size = 28
	th.set_color("font_color", "Label", INK)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		th.set_color(c, "Button", INK)
	th.set_color("font_disabled_color", "Button", Color(INK, 0.4))
	th.set_stylebox("panel", "PanelContainer", _frame(BLUE, 0, 14))
	th.set_stylebox("normal", "Button", _frame(Color(1, 1, 1, 0.06), 2, 12))
	th.set_stylebox("hover", "Button", _frame(Color(1, 1, 1, 0.14), 2, 12))
	th.set_stylebox("pressed", "Button", _frame(Color(1, 1, 1, 0.26), 2, 12))
	th.set_stylebox("disabled", "Button", _frame(Color(1, 1, 1, 0.02), 1, 12))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	return th


static func _frame(fill: Color, line: int, margin: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = Color(INK, 0.85)
	sb.set_border_width_all(line)
	sb.set_corner_radius_all(6 if line > 0 else 0)
	sb.set_content_margin_all(margin)
	return sb
