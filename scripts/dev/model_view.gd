extends Node3D
## Công cụ dev: dựng bàn + ghế + NPC từ model để chụp kiểm tra tỉ lệ.
## godot --path . res://scenes/model_view.tscn --resolution 1200x700 --write-movie out.png --fixed-fps 10 --quit-after 12 -- --view=top|side|front|three|close|tray --seats=4 --sit=0,1 --eat
## --slim=0.012 --facet=1.0 --outline=0.01 : thử độ ốm của ghế, độ góc cạnh và độ dày viền của bàn ghế
## --sit=i,j : ghế có khách ngồi (ghế còn lại đẩy vào gầm bàn); --eat: khách ăn; --stand: thêm một NPC đứng; --walk: một NPC đi bộ

const Furniture = preload("res://scripts/view/furniture.gd")
const Props = preload("res://scripts/view/props.gd")
const Cart = preload("res://scripts/view/cart.gd")
const Floor = preload("res://scripts/sim/floor.gd")
const Npc = preload("res://scripts/view/npc.gd")
const People = preload("res://scripts/view/people.gd")
const Vehicles = preload("res://scripts/view/vehicles.gd")
const Dishes = preload("res://scripts/view/dishes.gd")
const Stack = preload("res://scripts/view/stack.gd")
const Kit = preload("res://scripts/view/mesh_kit.gd")

const VEHICLES := ["xe", "xe_dap", "xich_lo", "cub", "vespa", "xe_hoi", "xe_lam"]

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
	if view.begins_with("hap"):   # bàn hấp: nồi hấp + ba chồng xửng, kèm một người đứng để so cỡ
		var Steam := load("res://scripts/view/steam.gd")
		var bench: Node3D = Steam.build()
		add_child(bench)
		print("Bàn hấp: %d tam giác (nồi %d, xửng %d)" % [Cart.triangles(bench), Steam.pot_mesh().get_faces().size() / 3, Steam.baskets_mesh().get_faces().size() / 3])
		if view == "hap":
			var n = Npc.new()
			n.setup_person("main_nam")
			n.position = Vector3(1.3, 0, -0.1)
			add_child(n)
		var eye := Camera3D.new()
		add_child(eye)
		eye.position = Vector3(0.5, 2.0, 3.0) if view == "hap" else Vector3(-0.2, 1.75, 2.1)
		eye.look_at(Vector3(0.15, 0.75, 0) if view == "hap" else Vector3(0.0, 0.90, 0))
		eye.fov = 38.0
		eye.current = true
		return
	if view.begins_with("cart"):
		_cart_view(view)
		return
	if view.begins_with("cho_"):   # sạp chợ: cho_bum | cho_ba | cho_hai | cho_tap_hoa | cho_gio | cho_ganh
		var Stalls := load("res://scripts/view/stalls.gd")
		add_child(Stalls.build(view.trim_prefix("cho_")))
		var eye := Camera3D.new()
		add_child(eye)
		var far := 0.45 if view == "cho_gio" else 1.0
		eye.position = Vector3(0.25, 1.95, 2.9) * far
		eye.look_at(Vector3(0, 0.30, 0) if far < 1.0 else Vector3(0, 0.34, 0.06))
		eye.fov = 42.0
		return
	if view.begins_with("cong_truong"):   # công trường cuối phố (cong_truong_gan: nhìn từ chỗ người chơi đứng)
		ground.queue_free()
		var s := load("res://scripts/view/street.gd").new() as Node3D
		add_child(s)
		var w: Node3D = s.get_node("CongTruong")
		for mi in w.get_children():
			if mi is MeshInstance3D:
				print("công trường %s: %d tam giác" % [mi.name, mi.mesh.get_faces().size() / 3])
		var eye := Camera3D.new()
		add_child(eye)
		eye.position = Vector3(27.6, 5.6, 12.6) if view == "cong_truong" else Vector3(25.6, 3.4, 9.3)
		eye.look_at(Vector3(28.4, 0.5, 3.9) if view == "cong_truong" else Vector3(27.2, 0.5, 4.0))
		eye.fov = 42.0
		return
	if view == "ghe_da":   # ghế đá chờ, hai người ngồi thử
		var Bench := load("res://scripts/view/bench.gd")
		add_child(Bench.build())
		print("ghế đá: %d tam giác một cái" % (Bench.mesh().get_faces().size() / 3))
		for i in 2:
			var n = Npc.new()
			add_child(n)
			n.setup_person(["ba_sau", "teo"][i])
			var sp: Vector2 = Floor.bench_seat(i)
			n.position = Vector3(sp.x, 0, sp.y)
			n.sit_blend = 1.0
			n.pose(0.0, false, true, false)
		var eye := Camera3D.new()
		add_child(eye)
		eye.position = Vector3(1.9, 1.55, 2.9)
		eye.look_at(Vector3(0.1, 0.42, 0))
		eye.fov = 34.0
		return
	if view == "du":   # dù gấp, dù bung + bàn 4 có khách để so cỡ
		var U := load("res://scripts/view/umbrella.gd")
		for part in [[U.stand_mesh(), -2.0], [U.fold_mesh(), -2.0], [U.stand_mesh(), 0.6], [U.top_mesh(), 0.6]]:
			var mi := MeshInstance3D.new()
			mi.mesh = part[0]
			mi.position.x = part[1]
			add_child(mi)
			Furniture.dress(mi, Color.WHITE, 1.0)
			print("dù: %d tam giác" % (mi.mesh.surface_get_array_index_len(0) / 3))
		var tb := Furniture.table_batch()
		add_child(tb)
		var tp := Furniture.table_pegs(tb, 4)
		tp.position.x = 0.6
		add_child(tp)
		for i in 2:
			var n = Npc.new()
			add_child(n)
			n.setup_person(["teo", "chi_hanh"][i])
			n.position = Vector3(0.6 + (i - 0.5) * 0.84, 0, 0.72)
			n.rotation.y = PI
		var eye := Camera3D.new()
		add_child(eye)
		eye.position = Vector3(-0.4, 1.9, 5.2)
		eye.look_at(Vector3(-0.4, 1.0, 0))
		eye.fov = 42.0
		return
	if view.begins_with("chong"):   # chồng bàn ghế: nhìn trước, nhìn sau
		for i in 1 if view == "chong_gan" else 2:
			var s := Stack.build()
			if i == 0:
				print("chồng bàn ghế: %d tam giác, đồ cũ: %d tam giác, hộp %s" % [load(Stack.MESH).surface_get_array_index_len(0) / 3, Stack.junk_mesh().surface_get_array_index_len(0) / 3, Stack.junk_mesh().get_aabb()])
			s.position.x = -1.25 + 2.5 * i
			s.rotation.y = 0.35 + PI * i
			add_child(s)
		var eye := Camera3D.new()
		add_child(eye)
		eye.position = Vector3(0, 2.1, 4.4)
		eye.look_at(Vector3(0, 0.45, 0))
		eye.fov = 46.0
		if view == "chong_gan":
			eye.position = Vector3(-0.75, 1.55, 2.5)
			eye.look_at(Vector3(-1.0, 0.25, 0.65))
		return
	if view == "mon":
		_dish_view()
		return
	if VEHICLES.has(view):
		_vehicle_view(view)
		return

	var w := Floor.table_width(seats)
	var tables := Furniture.table_batch()
	add_child(tables)
	add_child(Furniture.table_pegs(tables, seats))
	var trays := Props.tray_batch()
	add_child(trays)
	add_child(Props.tray_peg(trays, seats))
	print("Khay gia vị: %d tam giác" % (Props.tray_mesh().get_faces().size() / 3))
	var chairs := Furniture.chair_batch()
	add_child(chairs)
	for i in seats:
		var sp := Floor.seat_offset(i, seats)
		var c := Furniture.chair_peg(chairs)
		var face := 0.0 if sp.y < 0.0 else PI
		var shift := Furniture.CHAIR_SEATED if sit.has(i) else Furniture.CHAIR_TUCKED
		c.position = Furniture.chair_pos(sp, shift)
		c.rotation.y = face
		add_child(c)
		if sit.has(i):
			var n = Npc.new()
			if not n.setup_person(People.GUESTS[i % People.GUESTS.size()]):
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
			cam.fov = 40
			cam.rotation_degrees = Vector3(-90, 0, 0)
		"side":
			cam.position = Vector3(5, 0.5, 0)
			cam.rotation_degrees = Vector3(0, 90, 0)
			cam.fov = 25
		"front":
			cam.position = Vector3(0, 0.5, 5)
			cam.fov = 25
		"tray":
			cam.position = Vector3(Props.tray_x(seats) + 0.45, 1.25, 1.1)
			cam.look_at(Vector3(Props.tray_x(seats), 0.68, 0))
			cam.fov = 20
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


## Soi xe bánh mì: --view=cart (cả cụm) | cart_case (tủ kính) | cart_top (bàn, thớt) | cart_back | cart_basket | cart_grill
func _cart_view(what: String) -> void:
	var t0 := Time.get_ticks_msec()
	var skin: GDScript = Cart if OS.get_cmdline_user_args().has("--xe=go") else load("res://scripts/view/cart_inox.gd")
	var parts := [skin.build("Bánh mì Tu3tle"), Cart.basket(), Cart.grill()]
	parts[1].position = Cart.BASKET_POS
	parts[2].position = Vector3(-1.65, 0, 0.1)
	for p in parts:
		add_child(p)
	if skin != Cart:
		for t in ([1.0] if what == "cart_rain" else [0.0]):
			var made: Array = skin.awning_mesh(t)
			var roof := MeshInstance3D.new()
			roof.mesh = made[0]
			add_child(roof)
			Furniture.dress(roof, Color.WHITE, 2.4)
			roof.get_node("Vien").mesh = made[1]
	print("Xe / giỏ / bếp: %d / %d / %d tam giác, dựng %d ms" % [Cart.triangles(parts[0]), Cart.triangles(parts[1]), Cart.triangles(parts[2]), Time.get_ticks_msec() - t0])
	var cams := {
		"cart": [Vector3(1.6, 2.6, 5.6), Vector3(0, 1.05, 0), 38.0],
		"cart_rain": [Vector3(-3.4, 3.0, -4.4), Vector3(0, 1.1, -0.4), 40.0],
		"cart_front": [Vector3(0.15, 1.35, 4.2), Vector3(0, 1.15, 0), 36.0],
		"cart_case": [Vector3(-0.2, 1.75, 2.6), Vector3(-0.42, 1.2, 0.2), 26.0],
		"cart_top": [Vector3(1.1, 1.9, 2.4), Vector3(0.45, 1.0, 0), 30.0],
		"cart_back": [Vector3(-2.4, 2.6, -4.6), Vector3(0, 1.0, 0), 38.0],
		"cart_basket": [Vector3(2.9, 1.7, 3.0), Vector3(1.55, 0.5, 0.1), 30.0],
		"cart_grill": [Vector3(-1.35, 1.5, 1.7), Vector3(-1.68, 0.55, 0.1), 30.0],
	}
	var c: Array = cams.get(what, cams["cart"])
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = c[0]
	cam.look_at(c[1])
	cam.fov = c[2]
	cam.current = true


## Soi xe cộ: --view=xe (cả bốn) | xe_dap | xich_lo | cub | vespa
func _vehicle_view(what: String) -> void:
	for i in 6:
		if what != "xe" and what != VEHICLES[i + 1]:
			continue
		for back in ([false] if what == "xe" else [false, true]):   # soi riêng: một chiếc quay đầu, một chiếc quay đuôi
			var k = Kit.new()
			var t0 := Time.get_ticks_msec()
			match i:
				0: Vehicles.bicycle(k, Transform3D.IDENTITY, Color(0.24, 0.42, 0.35))
				1: Vehicles.pedicab(k, Transform3D.IDENTITY)
				2: Vehicles.cub(k, Transform3D.IDENTITY, Color(0.26, 0.42, 0.58))
				3: Vehicles.vespa(k, Transform3D.IDENTITY, Color(0.52, 0.72, 0.66))
				4: Vehicles.car(k, Transform3D.IDENTITY, Color(0.17, 0.30, 0.52))
				5: Vehicles.lam(k, Transform3D.IDENTITY)
			var mi := MeshInstance3D.new()
			mi.mesh = k.build(false, true)
			add_child(mi)
			Furniture.dress(mi, Color.WHITE, 1.4)
			mi.rotation.y = 0.95 + (PI if back else 0.0)
			mi.position.x = (i - 1.5) * 1.75 + (0.9 if i == 4 else (2.6 if i == 5 else 0.0)) if what == "xe" else (1.05 if back else -1.05) * (1.75 if i >= 4 else 1.0)
			print("%s: %d tam giác, dựng %d ms" % [VEHICLES[i + 1], k.triangles(), Time.get_ticks_msec() - t0])
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 2.0, 5.5) if what != "xe" else Vector3(0, 3.0, 8.0)
	cam.look_at(Vector3(0, 0.6, 0))
	cam.fov = 26.0 if what in ["xe_dap", "xich_lo", "cub", "vespa"] else 44.0
	cam.current = true


## Soi món ăn: mọi món xếp hai hàng trên đĩa.
func _dish_view() -> void:
	var plates := Dishes.batch(Dishes.plate_mesh())
	add_child(plates)
	for i in Dishes.LIST.size() + 1:
		var id: String = Dishes.LIST[i] if i < Dishes.LIST.size() else "khac"
		var food := Dishes.batch(Dishes.food_mesh(id), false)
		add_child(food)
		var peg := Node3D.new()
		peg.position = Vector3((i % 4 - 1.5) * 0.36, 0.02, (i / 4) * 0.36 - 0.18)
		add_child(peg)
		food.add(peg)
		plates.add(peg)
		print("%s: %d tam giác" % [id, Dishes.food_mesh(id).get_faces().size() / 3])
	print("đĩa: %d tam giác" % (Dishes.plate_mesh().get_faces().size() / 3))
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1.0, 1.0)
	cam.look_at(Vector3(0, 0.02, 0.0))
	cam.fov = 38.0
	cam.near = 0.01
	cam.current = true
