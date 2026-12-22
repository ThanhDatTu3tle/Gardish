extends Node3D
## Công cụ dev: dựng bàn + ghế + NPC từ model để chụp kiểm tra tỉ lệ.
## godot --path . res://scenes/model_view.tscn --resolution 1200x700 --write-movie out.png --fixed-fps 10 --quit-after 12 -- --view=top|side|front|three|close --seats=4 --sit=0,1 --eat
## --slim=0.012 --facet=1.0 --outline=0.01 : thử độ ốm của ghế, độ góc cạnh và độ dày viền của bàn ghế
## --sit=i,j : ghế có khách ngồi (ghế còn lại đẩy vào gầm bàn); --eat: khách ăn; --stand: thêm một NPC đứng; --walk: một NPC đi bộ

const Furniture = preload("res://scripts/view/furniture.gd")
const Floor = preload("res://scripts/sim/floor.gd")
const Npc = preload("res://scripts/view/npc.gd")

var npcs: Array = []


func _ready() -> void:
	var view := "three"
	var seats := 4
	var sit: Array = []
	var eat := false
	var stand := false
	var walk := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--view="):
			view = a.substr(7)
		elif a.begins_with("--seats="):
			seats = int(a.substr(8))
		elif a.begins_with("--sit="):
			for s in a.substr(6).split(","):
				sit.append(int(s))
		elif a.begins_with("--slim="):
			Furniture.slim = float(a.substr(7))
		elif a.begins_with("--outline="):
			Furniture.outline_width = float(a.substr(10))
		elif a.begins_with("--facet="):
			Furniture.facet = float(a.substr(8))
		elif a == "--eat":
			eat = true
		elif a == "--stand":
			stand = true
		elif a == "--walk":
			walk = true
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.7, 0.85)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.9, 0.95)
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	Furniture.mobile_shadow(sun)
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(10, 10)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.75, 0.7, 0.6)
	ground.material_override = gm
	add_child(ground)

	var w := Floor.table_width(seats)
	add_child(Furniture.table(w))
	for i in seats:
		var sp := Floor.seat_offset(i, seats)
		var c := Furniture.chair()
		var face := 0.0 if sp.y < 0.0 else PI
		var shift := Furniture.CHAIR_SEATED if sit.has(i) else Furniture.CHAIR_TUCKED
		c.position = Furniture.chair_pos(sp, shift)
		c.rotation.y = face
		add_child(c)
		if sit.has(i):
			var n = Npc.new()
			n.setup(Color(0.9, 0.5, 0.3) if i % 2 == 0 else Color(0.5, 0.75, 0.55), Color(0.25, 0.18, 0.15), i % 4)
			n.position = c.position
			n.rotation.y = face
			add_child(n)
			n.sit_blend = 1.0
			n.walk_blend = 0.0
			n.pose(0.0, false, true, eat and i == sit[0])
			n.set_meta("eat", eat and i == sit[0])
			npcs.append(n)
	if stand:
		var n2 = Npc.new()
		n2.setup(Color(0.85, 0.35, 0.4), Color(0.3, 0.2, 0.1), 2)
		n2.position = Vector3(w / 2.0 + 0.8, 0, 0)
		n2.rotation.y = -PI / 2.0
		add_child(n2)
		npcs.append(n2)
	if walk:
		var n3 = Npc.new()
		n3.setup(Color(0.4, 0.6, 0.85), Color(0.2, 0.15, 0.1), 3)
		n3.position = Vector3(-w / 2.0 - 0.9, 0, 0.2)
		n3.rotation.y = PI / 2.0
		add_child(n3)
		n3.set_meta("walk", true)
		n3.phase = 1.2
		n3.walk_blend = 1.0
		npcs.append(n3)

	var cam := Camera3D.new()
	add_child(cam)
	match view:
		"top":
			cam.position = Vector3(0, 4, 0.01)
			cam.rotation_degrees = Vector3(-90, 0, 0)
		"side":
			cam.position = Vector3(5, 0.5, 0)
			cam.rotation_degrees = Vector3(0, 90, 0)
			cam.fov = 25
		"front":
			cam.position = Vector3(0, 0.5, 5)
			cam.fov = 25
		"close":
			cam.position = Vector3(2.4, 1.7, 2.8)
			cam.look_at(Vector3(0, 0.42, 0.05))
			cam.fov = 27
		_:
			cam.position = Vector3(2.4, 1.7, 2.8)
			cam.look_at(Vector3(0, 0.3, 0))


func _process(delta: float) -> void:
	for n in npcs:
		var walking: bool = n.get_meta("walk", false)
		n.step(delta, walking, n.sit_blend > 0.5, n.get_meta("eat", false))
