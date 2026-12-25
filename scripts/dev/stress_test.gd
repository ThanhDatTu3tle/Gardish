extends Node3D
## Cảnh thử tải: 6 bàn, 24 ghế, 12+ NPC, 20 món, đồ trang trí; hiện số hình/giây, thời gian GPU, tam giác, số lần vẽ.
## Chỉ mở bằng dòng lệnh (nút trong game đã đổi thành Chụp hình, 26/12):
##   godot --path . res://scenes/stress_test.tscn -- --report [--near] [--no-outline] [--no-street] [--night] [--npc=24]   (in số đo rồi thoát)

const Furniture := preload("res://scripts/view/furniture.gd")
const Props := preload("res://scripts/view/props.gd")
const Cart := preload("res://scripts/view/cart.gd")
const Stack := preload("res://scripts/view/stack.gd")
const Street := preload("res://scripts/view/street.gd")
const Daylight := preload("res://scripts/view/daylight.gd")
const Floor := preload("res://scripts/sim/floor.gd")
const Npc := preload("res://scripts/view/npc.gd")
const Dishes := preload("res://scripts/view/dishes.gd")
const People := preload("res://scripts/view/people.gd")
const Batch := preload("res://scripts/view/batch.gd")
const Kit := preload("res://scripts/view/mesh_kit.gd")

const SHIRTS := [Color(0.55, 0.65, 0.9), Color(0.9, 0.6, 0.55), Color(0.65, 0.85, 0.6), Color(0.85, 0.7, 0.9), Color(0.95, 0.8, 0.5)]
const NPC_STEPS := [12, 24, 40]
const DECOR_STEPS := [25, 50, 100]
const MSAA_NAMES := ["tắt", "2x", "4x"]

var camera: Camera3D
var sun: DirectionalLight3D
var npc_root: Node3D
var decor_root: Node3D
var npcs: Array = []
var decor_batches: Array[Node3D] = []
var label: Label
var npc_i := 0
var decor_i := 0
var msaa := 2
var outline := true
var near := false
var worst := 0.0        ## khung hình chậm nhất trong 2 giây gần nhất (ms)
var worst_now := 0.0
var window := 0.0
var time := 0.0
var report := false


func _ready() -> void:
	var npc_count := 12
	for a in OS.get_cmdline_user_args():
		if a == "--report":
			report = true
		elif a == "--near":
			near = true
		elif a == "--no-outline":
			outline = false
		elif a.begins_with("--npc="):
			npc_count = int(a.substr(6))
	_world()
	_furniture()
	_make_decor_meshes()
	npc_root = Node3D.new()
	add_child(npc_root)
	decor_root = Node3D.new()
	add_child(decor_root)
	_fill_npcs(npc_count)
	_fill_decor(DECOR_STEPS[0])
	_hud()
	Furniture.set_outline(get_tree(), outline)
	get_viewport().msaa_3d = msaa as Viewport.MSAA
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


func _exit_tree() -> void:
	Furniture.set_outline(get_tree(), true)
	get_viewport().msaa_3d = Viewport.MSAA_4X


func _world() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.78, 0.88, 0.95)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1, 0.97, 0.9)
	e.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	Furniture.mobile_shadow(sun)
	add_child(sun)
	if not OS.get_cmdline_user_args().has("--no-street"):   # phố cũ sau lưng quán, đặt khớp với xe
		var street := Street.new()
		street.position = Vector3(-0.8, 0, -1.4)
		add_child(street)
		if OS.get_cmdline_user_args().has("--night"):
			street.set_lamp(Daylight.apply(1200.0, sun, e))
	else:
		var ground := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(40, 40)
		ground.mesh = pm
		var gm := StandardMaterial3D.new()
		gm.albedo_color = Color(0.93, 0.86, 0.74)
		ground.material_override = gm
		add_child(ground)
	camera = Camera3D.new()
	camera.fov = 42
	add_child(camera)


func _table_pos(k: int) -> Vector3:
	return Vector3((k % 3 - 1) * 3.1, 0, (k / 3) * 2.6 - 1.3)


func _furniture() -> void:
	var plates := Dishes.batch(Dishes.plate_mesh())   # món nặng nhất, đĩa thật
	add_child(plates)
	var foods: Array = []
	for id in ["banh_mi", "ha_cao", "banh_mi_nuong"]:
		foods.append(Dishes.batch(Dishes.food_mesh(id), false))
		add_child(foods.back())
	var chairs := Furniture.chair_batch()
	add_child(chairs)
	var tables := Furniture.table_batch()
	add_child(tables)
	if Cart.available():   # xe bánh mì, giỏ, bếp nướng, chồng bàn ghế
		var x := -1.6
		for part in [Cart.grill(), load("res://scripts/view/steam.gd").build(), load("res://scripts/view/cart_inox.gd").build(), Cart.basket(), Stack.build()]:
			part.position = Vector3(x, 0, -2.0)
			if OS.get_cmdline_user_args().has("--no-fire") and part.has_node("ThanHong"):
				part.get_node("ThanHong").visible = false
			x += 1.6
			add_child(part)
	var trays := Props.tray_batch()
	add_child(trays)
	for k in 6:
		var pos := _table_pos(k)
		var t := Furniture.table_pegs(tables, 4)
		t.position = pos
		add_child(t)
		t.add_child(Props.tray_peg(trays, 4))
		for i in 4:
			var sp := Floor.seat_offset(i, 4)
			var c := Furniture.chair_peg(chairs)
			var taken := k * 4 + i < 8 or k == 4
			c.position = pos + Furniture.chair_pos(sp, Furniture.CHAIR_SEATED if taken else Furniture.CHAIR_TUCKED)
			c.rotation.y = 0.0 if sp.y < 0.0 else PI
			add_child(c)
			if k * 4 + i < 20:
				_peg(self, plates, pos + Dishes.seat_spot(i, 4))
				_peg(self, foods[(k + i) % 3], pos + Dishes.seat_spot(i, 4))


func _batch(mesh: Mesh, height: float) -> Node3D:
	var b := Batch.new()
	b.setup(mesh, Color.WHITE, height)
	add_child(b)
	return b


func _peg(parent: Node3D, batch: Node3D, pos: Vector3) -> void:
	var p := Node3D.new()
	p.position = pos
	parent.add_child(p)
	batch.call("add", p)


func _fill_npcs(count: int) -> void:
	for n in npcs:
		n.queue_free()
	npcs.clear()
	var seats: Array = []
	for k in [0, 1, 4]:
		for i in 4:
			seats.append([k, i])
	for j in count:
		var n = Npc.new()
		var cast: Array = People.LIST.keys()
		if not n.setup_person(cast[j % cast.size()]):
			n.setup(SHIRTS[j % SHIRTS.size()], Color(0.22, 0.16, 0.13), j % 4)
		npc_root.add_child(n)
		if j < 8:   # 8 khách ngồi, còn lại đi lại quanh quán
			var sp := Floor.seat_offset(seats[j][1], 4)
			n.position = _table_pos(seats[j][0]) + Furniture.chair_pos(sp, Furniture.CHAIR_SEATED)
			n.rotation.y = 0.0 if sp.y < 0.0 else PI
			n.sit_blend = 1.0
			n.set_meta("sit", true)
		n.set_meta("j", j)
		npcs.append(n)


## 5 kiểu đồ trang trí, mỗi kiểu ~800 tam giác, giống mức dự tính cho model thật.
func _make_decor_meshes() -> void:
	for kind in 5:
		var k := Kit.new()
		var green := Color(0.35, 0.6, 0.32).lerp(Color(0.6, 0.7, 0.3), kind / 5.0)
		k.add(Kit.cone(0.2, 0.14, 0.28), Kit.at(Vector3(0, 0.14, 0)), Color(0.75, 0.42, 0.3))
		for b in 5:
			var ang := b * TAU / 5.0 + kind
			k.add(Kit.sphere(0.14 + 0.02 * kind, 12, 5), Kit.at(Vector3(cos(ang) * 0.14, 0.42 + 0.07 * b, sin(ang) * 0.14)), green)
		decor_batches.append(_batch(k.build(), 0.9))


func _fill_decor(count: int) -> void:
	for c in decor_root.get_children():
		c.queue_free()
	for i in count:
		var row := i / 25
		_peg(decor_root, decor_batches[i % 5], Vector3((i % 25 - 12) * 0.5, 0, -3.0 - row * 0.6))


# ---------- giao diện ----------

func _hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := VBoxContainer.new()
	root.position = Vector2(70, 16)
	var th := Theme.new()
	th.default_font_size = 24
	root.theme = th
	layer.add_child(root)
	label = Label.new()
	label.add_theme_color_override("font_color", Color(0.15, 0.1, 0.05))
	label.add_theme_color_override("font_outline_color", Color.WHITE)
	label.add_theme_constant_override("outline_size", 8)
	root.add_child(label)
	var row := HBoxContainer.new()
	root.add_child(row)
	_button(row, "Gần / xa", func(): near = not near)
	_button(row, "Viền", func():
		outline = not outline
		Furniture.set_outline(get_tree(), outline))
	_button(row, "Bóng đổ", func(): sun.shadow_enabled = not sun.shadow_enabled)
	_button(row, "Răng cưa", func():
		msaa = (msaa + 1) % 3
		get_viewport().msaa_3d = msaa as Viewport.MSAA)
	_button(row, "Thêm NPC", func():
		npc_i = (npc_i + 1) % NPC_STEPS.size()
		_fill_npcs(NPC_STEPS[npc_i]))
	_button(row, "Thêm đồ", func():
		decor_i = (decor_i + 1) % DECOR_STEPS.size()
		_fill_decor(DECOR_STEPS[decor_i]))
	_button(row, "Về quán", func(): get_tree().change_scene_to_file("res://scenes/greybox.tscn"))


func _button(parent: Node, text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(110, 56)
	b.pressed.connect(cb)
	parent.add_child(b)


func _stats() -> Dictionary:
	var rid := get_viewport().get_viewport_rid()
	return {
		"fps": Performance.get_monitor(Performance.TIME_FPS),
		"gpu": RenderingServer.viewport_get_measured_render_time_gpu(rid),
		"cpu": RenderingServer.viewport_get_measured_render_time_cpu(rid),
		"tris": RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
		"shadow_tris": RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
		"draws": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"vram": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
	}


func _process(delta: float) -> void:
	time += delta
	for n in npcs:
		var sit: bool = n.get_meta("sit", false)
		var j: int = n.get_meta("j")
		if not sit:
			var a := time * 0.25 + j * 0.7
			var r := 1.0 + (j % 4) * 0.08
			n.position = Vector3(cos(a) * 4.6 * r, 0, sin(a) * 2.9 * r + 0.2)
			n.rotation.y = atan2(-sin(a) * 4.6, cos(a) * 2.9)
		n.step(delta, not sit, sit, sit and j % 2 == 0)
	camera.position = Vector3(-2.4, 2.4, 2.6) if near else Vector3(0, 9.0, 8.4)
	camera.look_at(Vector3(-2.4, 0.4, -1.0) if near else Vector3(0, 0, -0.3))
	worst_now = maxf(worst_now, delta * 1000.0)
	window += delta
	if window >= 2.0:
		worst = worst_now
		worst_now = 0.0
		window = 0.0
	var s := _stats()
	label.text = "%d hình/giây   khung chậm nhất %.0f ms   GPU %.1f ms   CPU vẽ %.1f ms\n%d tam giác (+%d cho bóng)   %d lần vẽ   %.0f MB   NPC %d, đồ %d, viền %s, bóng %s, răng cưa %s" % [
		s.fps, worst, s.gpu, s.cpu, s.tris, s.shadow_tris, s.draws, s.vram, npcs.size(), decor_root.get_child_count(),
		"bật" if outline else "tắt", "bật" if sun.shadow_enabled else "tắt", MSAA_NAMES[msaa]]
	if report and time > 4.0:
		print("REPORT ", JSON.stringify(s))
		get_tree().quit()
