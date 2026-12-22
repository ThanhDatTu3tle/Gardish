extends Node3D
## Công cụ dev: xếp cả dàn nhân vật model thật để soi. godot --path . res://scenes/people_view.tscn --resolution 1600x700 --write-movie out.png --fixed-fps 10 --quit-after 12 -- --pose=stand|walk|sit|eat --yaw=0 [--only=teo,ba_sau]

const Furniture := preload("res://scripts/view/furniture.gd")
const Npc := preload("res://scripts/view/npc.gd")
const People := preload("res://scripts/view/people.gd")

var npcs: Array = []
var pose := "stand"


func _ready() -> void:
	var yaw := 0.0
	var ids: Array = People.LIST.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pose="):
			pose = a.substr(7)
		elif a.begins_with("--yaw="):
			yaw = float(a.substr(6))
		elif a.begins_with("--only="):
			ids = Array(a.substr(7).split(","))
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.75, 0.75, 0.72)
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
	var sitting := pose in ["sit", "eat"]
	var chairs := Furniture.chair_batch()
	add_child(chairs)
	for i in ids.size():
		var holder := Node3D.new()
		holder.position.x = (i - (ids.size() - 1) / 2.0) * 1.05
		holder.rotation_degrees.y = yaw
		add_child(holder)
		var n := Npc.new()
		if not n.setup_person(ids[i]):
			push_error("Thiếu model: " + ids[i])
			continue
		holder.add_child(n)
		n.phase = 1.2
		if sitting:
			holder.add_child(Furniture.chair_peg(chairs))
			n.sit_blend = 1.0
		npcs.append(n)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = ids.size() * 1.05 + 0.2
	add_child(cam)
	cam.position = Vector3(0, 2.4, 5)
	cam.look_at(Vector3(0, 0.62, 0))
	get_viewport().msaa_3d = Viewport.MSAA_4X


func _process(delta: float) -> void:
	for n in npcs:
		n.step(delta, pose == "walk", pose in ["sit", "eat"], pose == "eat")
