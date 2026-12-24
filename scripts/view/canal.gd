extends Node3D
## Con kênh ở đầu phố bên trái (hạng 1): nước trong xanh, cầu sắt giàn thép cũ cho xe chạy qua, bờ bên kia có dừa, nhà sàn; xuồng ba lá, lục bình, vịt bơi.
## Chỉ là hình. Khối riêng với phố nên góc nhìn mặc định (không thấy tới) thì máy khỏi vẽ. Toạ độ trong file lấy bờ phía phố = EAST; street.gd dời cả khối cho khớp mép phố (LEFT).
## Soi: greybox `-- --auto --cam=62,24,20,-6,4`.

const Furniture := preload("res://scripts/view/furniture.gd")
const Kit := preload("res://scripts/view/mesh_kit.gd")
const Vehicles := preload("res://scripts/view/vehicles.gd")

const EAST := -26.0           ## bờ phía phố
const WEST := -39.0           ## bờ bên kia
const WATER := -0.95
const BACK := -62.0
const FRONT := 34.0
const ROAD_Y := -0.24
const ROAD := Vector2(5.8, 13.0)     ## lòng đường: z từ, tới
const TRUSS := [5.45, 13.35]         ## hai giàn thép ở hai mép đường
const DECK := Vector2(-39.6, -25.4)  ## cầu dài từ x tới x
const PANELS := 10
const ARCH := Vector2(1.15, 3.35)    ## vòm: cao ở hai đầu, cao thêm ở giữa (mét)
const CLEAR := 2.95                  ## giằng ngang trên đầu chỉ đặt chỗ vòm cao hơn mức này, cho xích lô, taxi chui qua

const PAINT := Color(0.86, 0.87, 0.84)      ## sơn trắng bạc ngả vàng
const RUST := Color(0.58, 0.35, 0.24)
const STONE := Color(0.80, 0.77, 0.68)
const GRASS := Color(0.53, 0.64, 0.38)
const WOOD := Color(0.50, 0.36, 0.25)
const LEAF := [Color(0.33, 0.53, 0.27), Color(0.42, 0.61, 0.31), Color(0.27, 0.45, 0.25)]

var _boat: Node3D
var _ducks: Array[Node3D] = []
var _time := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 11
	_ground()
	var bold := Kit.new()
	var flat := Kit.new()
	_banks(bold, flat)
	_bridge(bold, flat)
	_mesh("CauSat", self, bold, true)
	var green := Kit.new()
	_far_bank(green, flat)
	_mesh("BoBenKia", self, green, true)
	_mesh("ChiTietKenh", self, flat, false)
	_boat = Node3D.new()
	_boat.position = Vector3(-29.4, WATER, 1.2)
	_boat.rotation.y = 0.22
	add_child(_boat)
	var b := Kit.new()
	_sampan(b)
	_mesh("Xuong", _boat, b, true)
	for i in 4:
		var d := Node3D.new()
		var k := Kit.new()
		_duck(k, 1.0 if i == 0 else 0.72)
		_mesh("Vit", d, k, false)
		add_child(d)
		_ducks.append(d)
	_process(0.0)


## Camera có nhìn tới kênh không (thử vài điểm trên bờ, mặt nước). Lưới của kênh quá rộng nên máy không tự bỏ qua được.
func _in_sight() -> bool:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return true
	for x in [EAST + 1.0, -30.0, -36.0, -45.0, -62.0, -85.0]:
		for z in range(-60, 35, 6):
			for y in [0.0, 5.0]:
				if cam.is_position_in_frustum(to_global(Vector3(x, y, z))):
					return true
	var size := get_viewport().get_visible_rect().size
	var from := cam.global_position - global_position
	for u in 13:   # kênh chỉ ló ở góc màn hình: dò từ mép khung hình xuống đất
		for v in [0.0, 0.5, 1.0]:
			var spot := Vector2(u / 12.0, v)
			var ray := cam.project_ray_normal(spot * size)
			var hit := from + ray * (minf(-from.y / ray.y, 90.0) if ray.y < -0.01 else 90.0)
			if hit.x < EAST + 1.0 and hit.z > BACK and hit.z < FRONT:
				return true
	return false


## Xuồng nhấp nhô, bầy vịt bơi vòng (con mẹ dẫn đầu).
func _process(delta: float) -> void:
	visible = _in_sight()
	if not visible:
		return
	_time += delta
	_boat.position.y = WATER + 0.02 * sin(_time * 1.1)
	_boat.rotation.z = 0.025 * sin(_time * 0.8)
	for i in _ducks.size():
		var t := _time * 0.10 - i * 0.16
		var at := Vector3(-33.4 + 2.2 * sin(t * 2.0), WATER + 0.012 * sin(_time * 2.3 + i), -1.0 + 5.0 * cos(t))
		var ahead := Vector3(3.8 * cos(t * 2.0), 0, -5.0 * sin(t))
		_ducks[i].position = at
		_ducks[i].rotation.y = atan2(ahead.x, ahead.z)


# ---------- mặt nước, đất, bờ kè ----------

func _ground() -> void:
	var water := _plane("Nuoc", Rect2(WEST, BACK, EAST - WEST, FRONT - BACK), WATER, GRASS)
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/canal_water.gdshader")
	water.material_override = m
	_plane("CoSau", Rect2(-100, BACK, WEST + 100, ROAD.x - BACK), -0.02, GRASS)
	_plane("CoTruoc", Rect2(-100, ROAD.y, WEST + 100, FRONT - ROAD.y), -0.02, GRASS)
	var road := _plane("DuongXa", Rect2(-100, ROAD.x, WEST + 100, ROAD.y - ROAD.x), ROAD_Y, Color.WHITE)
	(road.material_override as StandardMaterial3D).albedo_texture = load("res://assets/textures/pho/duong.png")
	(road.material_override as StandardMaterial3D).uv1_scale = Vector3((WEST + 100) / 8.0, 0.9, 1)


func _plane(label: String, r: Rect2, y: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = label
	var pm := PlaneMesh.new()
	pm.size = r.size
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	m.metallic_specular = 0.1
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(r.get_center().x, y, r.get_center().y)
	add_child(mi)
	return mi


## Kè đá hai bờ (chỗ cầu thì thấp xuống dưới mặt đường), lan can bờ phía phố.
func _banks(k: RefCounted, flat: RefCounted) -> void:
	for x in [EAST - 0.18, WEST + 0.18]:
		var face: float = -0.2 if x > -30.0 else 0.2
		for r in [[BACK, ROAD.x - 0.35, 0.07], [ROAD.x - 0.35, ROAD.y + 0.35, ROAD_Y - 0.03], [ROAD.y + 0.35, FRONT, 0.07]]:
			_box(flat, Vector3(x, (r[2] - 2.0) / 2.0, (r[0] + r[1]) / 2.0), Vector3(0.40, r[2] + 2.0, r[1] - r[0]), STONE, 0.0)
		for i in 26:   # đá hộc lồi lõm
			_box(flat, Vector3(x + face, _rng.randf_range(-1.2, -0.2), -16.0 + i * 1.55), Vector3(0.05, _rng.randf_range(0.22, 0.40), _rng.randf_range(0.6, 1.1)), STONE.lightened(0.12) if i % 3 == 0 else STONE.darkened(0.10 + 0.08 * (i % 2)), 0.0)
	for i in 9:
		_box(k, Vector3(EAST - 0.05, 0.45, -11.2 + i * 1.86), Vector3(0.09, 0.80, 0.09), _worn(i), 0.4)
	for y in [0.42, 0.82]:
		_box(k, Vector3(EAST - 0.05, y, -3.76), Vector3(0.06, 0.06, 15.0), PAINT, 0.3)


# ---------- cầu sắt ----------

func _worn(i: int) -> Color:
	return PAINT.lerp(RUST, [0.0, 0.10, 0.03, 0.0, 0.16, 0.05, 0.0, 0.08][i % 8])


## Cầu vòm giàn thép kiểu cầu Trường Tiền: thanh trên cong, thanh đứng đôi, thanh xiên bản rộng chụm về giữa, đinh tán, lan can ống tròn.
func _bridge(k: RefCounted, flat: RefCounted) -> void:
	var mid := (DECK.x + DECK.y) / 2.0
	var length := DECK.y - DECK.x
	_box(k, Vector3(mid, ROAD_Y - 0.13, (TRUSS[0] + TRUSS[1]) / 2.0), Vector3(length, 0.25, TRUSS[1] - TRUSS[0]), Color(0.45, 0.44, 0.45), 0.6)
	for i in 4:   # vạch giữa cầu, nối tiếp mặt đường
		_box(flat, Vector3(DECK.x + 1.6 + i * 3.6, ROAD_Y + 0.004, (ROAD.x + ROAD.y) / 2.0), Vector3(1.6, 0.012, 0.12), Color(0.80, 0.77, 0.68), 0.0)
	var step := (length - 0.8) / PANELS
	var low := ROAD_Y + 0.05
	var top: Array = []
	for i in PANELS + 1:
		var t := float(i) / PANELS
		top.append(low + ARCH.x + ARCH.y * 4.0 * t * (1.0 - t))
	for t in 2:
		var z: float = TRUSS[t]
		var x0 := DECK.x + 0.4
		_plate(k, Vector3(x0 - 0.2, low, z), Vector3(x0 + PANELS * step + 0.2, low, z), 0.34, 0.24, PAINT.darkened(0.10))
		for i in PANELS + 1:
			var foot := Vector3(x0 + i * step, low, z)
			var head := Vector3(foot.x, top[i], z)
			if i < PANELS:
				_plate(k, head, Vector3(foot.x + step, top[i + 1], z), 0.36, 0.30, _worn(i + t))   # vòm
			if i == 0 or i == PANELS:
				_plate(k, foot, head + Vector3(0, 0.12, 0), 0.34, 0.26, PAINT)
			else:
				for s in [-0.13, 0.13]:   # thanh đứng đôi, nẹp ngang ở giữa
					_plate(k, foot + Vector3(s, 0, 0), head + Vector3(s, 0, 0), 0.10, 0.20, _worn(i * 3 + t))
				for y in int(top[i] / 0.95):
					_box(flat, Vector3(foot.x, 0.55 + y * 0.95, z), Vector3(0.20, 0.14, 0.16), PAINT.darkened(0.12), 0.0)
			if i > 0 and i < PANELS:   # thanh xiên: từ đầu thanh đứng chụm xuống phía giữa cầu
				var into := 1 if i < PANELS / 2 else -1
				if i != PANELS / 2:
					_plate(k, head, Vector3(foot.x + into * step, low, z), 0.27, 0.14, _worn(i + t * 5).darkened(0.05))
			for side in [-1.0, 1.0]:   # đinh tán hai mặt: cụm ở mắt giàn
				for r in 6:
					var at := Vector3(foot.x - 0.15 + 0.15 * (r % 3), (top[i] - 0.09) + 0.18 * (r / 3), z + side * 0.158)
					_rivet(flat, at, side)
				for r in 3:
					_rivet(flat, Vector3(foot.x - 0.15 + 0.15 * r, low + 0.02, z + side * 0.128), side)
	for i in range(1, PANELS):   # giằng ngang trên đầu, chỉ ở phần vòm cao
		if top[i] - ROAD_Y < CLEAR:
			continue
		var x: float = DECK.x + 0.4 + i * step
		_bar(k, Vector3(x, top[i], TRUSS[0]), Vector3(x, top[i], TRUSS[1]), 0.15, _worn(i))
		if i + 1 < PANELS and top[i + 1] - ROAD_Y >= CLEAR and i % 2 == 0:
			for s in 2:
				_bar(k, Vector3(x, top[i], TRUSS[s]), Vector3(x + step, top[i + 1], TRUSS[1 - s]), 0.07, PAINT.darkened(0.06))
	# lối đi bộ phía quán: mặt bê tông, lan can ống tròn sát lòng cầu, lan can chấn song phía nước
	_box(k, Vector3(mid, -0.09, 4.52), Vector3(length, 0.16, 1.50), Color(0.70, 0.67, 0.62), 0.5)
	for y in [0.42, 0.74]:
		Vehicles.tube(k, Transform3D.IDENTITY, Vector3(DECK.x, y, 5.12), Vector3(DECK.y, y, 5.12), 0.050, PAINT.darkened(0.08), 0.4)
	for i in 8:
		_box(k, Vector3(DECK.x + 0.3 + i * (length - 0.6) / 7.0, 0.38, 5.14), Vector3(0.14, 0.82, 0.16), PAINT, 0.4)
	Vehicles.tube(k, Transform3D.IDENTITY, Vector3(DECK.x, 0.92, 3.82), Vector3(DECK.y, 0.92, 3.82), 0.060, PAINT.darkened(0.05), 0.5)
	_box(flat, Vector3(mid, 0.10, 3.82), Vector3(length, 0.06, 0.06), PAINT.darkened(0.12), 0.0)
	for i in 34:
		_box(flat, Vector3(DECK.x + 0.2 + i * (length - 0.4) / 33.0, 0.48, 3.82), Vector3(0.05 if i % 6 > 0 else 0.13, 0.86, 0.05), _worn(i * 5), 0.0)
	for x in [-30.2, -34.8]:   # trụ cầu
		_box(k, Vector3(x, -1.25, 8.6), Vector3(0.85, 1.75, 10.4), STONE.darkened(0.05), 0.6)
	# biển tên treo ở thanh giằng đầu tiên, nhìn từ phố
	var gate := PANELS - 1
	while top[gate] - ROAD_Y < CLEAR:
		gate -= 1
	var sign_at := Vector3(DECK.x + 0.4 + gate * step + 0.12, top[gate] + 0.32, 9.4)
	_box(k, sign_at, Vector3(0.08, 0.52, 2.5), Color(0.24, 0.40, 0.50), 0.6)
	var l := Label3D.new()
	l.text = "CẦU SẮT"
	l.font_size = 64
	l.pixel_size = 0.40 / 64.0
	l.outline_size = 6
	l.modulate = Color(0.95, 0.91, 0.78)
	l.outline_modulate = l.modulate
	l.shaded = true
	l.position = sign_at + Vector3(0.05, 0, 0)
	l.rotation.y = PI / 2.0
	add_child(l)


## Đầu đinh tán: một ô vuông nhỏ sẫm màu dán trên mặt thép (side = mặt nhìn +z hay -z).
func _rivet(k: RefCounted, at: Vector3, side: float) -> void:
	var c := PAINT.darkened(0.38).srgb_to_linear()
	c.a = 0.0
	var base: int = k.verts.size()
	for p in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
		k.verts.append(at + Vector3(p.x * side, p.y, 0) * 0.026)
		k.normals.append(Vector3(0, 0, side))
		k.colors.append(c)
		k.bones.append_array([0, 0, 0, 0])
		k.weights.append_array([1.0, 0.0, 0.0, 0.0])
	k.indices.append_array([base, base + 1, base + 2, base, base + 2, base + 3])


## Thanh thép dẹt từ a tới b trong mặt phẳng giàn: wide = bản rộng nhìn từ bên hông, deep = dày theo bề ngang cầu.
func _plate(k: RefCounted, a: Vector3, b: Vector3, wide: float, deep: float, color: Color) -> void:
	var d := b - a
	var box := BoxMesh.new()
	box.size = Vector3(deep, wide, d.length())
	var up := Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT
	k.add(box, Transform3D(Basis.looking_at(d.normalized(), up), (a + b) / 2.0), color, 0.6)


## Thanh thép vuông từ a tới b.
func _bar(k: RefCounted, a: Vector3, b: Vector3, thick: float, color: Color) -> void:
	var d := b - a
	var box := BoxMesh.new()
	box.size = Vector3(thick, thick, d.length())
	var up := Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT
	k.add(box, Transform3D(Basis.looking_at(d.normalized(), up), (a + b) / 2.0), color, 0.6)


# ---------- bờ bên kia ----------

func _far_bank(k: RefCounted, flat: RefCounted) -> void:
	for p in [[-41.0, 2.6, 6.4, 0.9], [-42.4, -4.2, 7.2, -0.6], [-40.8, 16.2, 6.0, 1.0], [-45.0, 3.0, 6.8, -0.8], [-24.7, 2.7, 6.2, -0.9], [-42.5, -12.0, 6.6, 0.7]]:
		_palm(k, flat, Vector3(p[0], 0, p[1]), p[2], p[3])
	_stilt_house(k, flat, Vector3(-39.6, 0, -8.4), Color(0.66, 0.53, 0.38), Color(0.60, 0.40, 0.29))
	_stilt_house(k, flat, Vector3(-39.8, 0, -15.0), Color(0.58, 0.66, 0.62), Color(0.52, 0.52, 0.50))
	for i in 9:   # rặng cây sau bờ
		var at := Vector3(-50.0 - 3.4 * (i % 3), 0.9, -26.0 + i * 5.2 + (9.0 if i > 5 else 0.0))
		for c in 2:
			k.add(Kit.sphere(2.3 - 0.5 * c, 7, 3), Kit.at(at + Vector3(1.6 * c, 0.9 * c, 1.7 * c), Vector3(1.0, 0.95, 1.1)), LEAF[(i + c) % 3].lerp(Color(0.70, 0.80, 0.76), 0.14), 1.0)
	for i in 8:   # đồi xa che đường chân trời
		flat.add(Kit.sphere(9.0, 7, 3), Kit.at(Vector3(-92.0, -1.0, -46.0 + i * 11.5), Vector3(0.8, 0.55 + 0.12 * (i % 3), 1.1)), LEAF[i % 3].lerp(Color(0.70, 0.81, 0.84), 0.55), 0.0)
	for z in [ROAD.x, ROAD.y]:   # lề đất hai bên đường xa
		_box(flat, Vector3(-69.0, -0.13, z), Vector3(63.0, 0.24, 0.30), Color(0.62, 0.52, 0.38), 0.0)
	for i in 14:   # lục bình trôi thành dề
		var at := Vector3(WEST + 0.9 + 0.55 * (i % 4) if i < 8 else EAST - 0.95 - 0.5 * (i % 3), WATER + 0.03, -7.5 + (i % 8) * 0.62 if i < 8 else -3.0 + i * 0.35)
		_hyacinth(flat, at, i)


## Cây dừa: thân cong, tám tàu lá rủ, chùm trái.
func _palm(k: RefCounted, flat: RefCounted, at: Vector3, h: float, lean: float) -> void:
	var prev := at
	var bark := Color(0.55, 0.45, 0.35)
	for i in 5:
		var t := (i + 1) / 5.0
		var next := at + Vector3(lean * t * t * 1.3, h * t, 0.25 * lean * t)
		Vehicles.tube(k, Transform3D.IDENTITY, prev, next, lerpf(0.17, 0.095, t), bark.lightened(0.05 * (i % 2)), 0.7)
		prev = next
	for i in 9:
		var a := i * TAU / 9.0 + at.x
		var out := Vector3(sin(a), 0, cos(a))
		var side := Vector3(cos(a), 0, -sin(a))
		var spine: Array = []
		for s in 4:
			var t := s / 3.0
			spine.append(prev + out * (2.25 * t) + Vector3.UP * (0.62 * sin(t * PI * 0.62) - 1.25 * t * t * (0.75 + 0.25 * (i % 2))))
		for s in 3:   # mỗi đoạn hai mặt lá xoè chữ V úp
			var w0: float = [0.10, 0.36, 0.30, 0.0][s]
			var w1: float = [0.10, 0.36, 0.30, 0.0][s + 1]
			for e in [-1.0, 1.0]:
				_leaf(flat, [spine[s], spine[s + 1], spine[s + 1] + side * e * w1 + Vector3.DOWN * w1 * 0.75, spine[s] + side * e * w0 + Vector3.DOWN * w0 * 0.75], LEAF[(i + int(e > 0.0)) % 3])
	for i in 4:
		k.add(Kit.sphere(0.15, 6, 3), Kit.at(prev + Vector3(sin(i * 1.6) * 0.20, -0.22, cos(i * 1.6) * 0.20)), Color(0.50, 0.60, 0.25), 0.5)


## Mặt lá nhìn được cả hai phía.
func _leaf(k: RefCounted, pts: Array, color: Color) -> void:
	var n: Vector3 = (pts[2] - pts[0]).cross(pts[1] - pts[0]).normalized()
	for flip in 2:
		var c := (color if flip == 0 else color.darkened(0.12)).srgb_to_linear()
		c.a = 0.0
		var base: int = k.verts.size()
		for p in pts:
			k.verts.append(p)
			k.normals.append(n if flip == 0 else -n)
			k.colors.append(c)
			k.bones.append_array([0, 0, 0, 0])
			k.weights.append_array([1.0, 0.0, 0.0, 0.0])
		k.indices.append_array([base, base + 1, base + 2, base, base + 2, base + 3] if flip == 0 else [base, base + 2, base + 1, base, base + 3, base + 2])


## Nhà sàn mái tôn chìa ra mặt nước.
func _stilt_house(k: RefCounted, flat: RefCounted, at: Vector3, wall: Color, roof: Color) -> void:
	for x in [-1.3, 1.9]:
		for z in [-1.5, 0.0, 1.5]:
			_box(flat, at + Vector3(x, -0.60, z), Vector3(0.13, 2.1, 0.13), WOOD.darkened(0.15), 0.0)
	_box(k, at + Vector3(0.45, 0.42, 0), Vector3(4.1, 0.14, 3.7), WOOD.lightened(0.08), 0.6)
	_box(k, at + Vector3(-0.1, 1.45, 0), Vector3(2.7, 1.95, 3.1), wall, 0.8)
	for side in [-1.0, 1.0]:
		_box(k, at + Vector3(-0.05, 2.80, side * 0.95), Vector3(3.5, 0.08, 2.25), roof.lightened(0.06 * side), 0.8, Basis(Vector3.RIGHT, side * 0.42))
	_box(flat, at + Vector3(1.27, 1.30, 0.55), Vector3(0.05, 1.55, 0.85), Color(0.27, 0.44, 0.42), 0.0)
	_box(flat, at + Vector3(1.27, 1.60, -0.75), Vector3(0.05, 0.75, 0.85), Color(0.36, 0.44, 0.48), 0.0)
	for z in [-1.75, 0.0, 1.75]:   # lan can hiên
		_box(flat, at + Vector3(2.42, 0.80, z), Vector3(0.07, 0.70, 0.07), WOOD, 0.0)
	_box(flat, at + Vector3(2.42, 1.12, 0), Vector3(0.06, 0.06, 3.6), WOOD, 0.0)


# ---------- trên mặt nước ----------

func _hyacinth(k: RefCounted, at: Vector3, i: int) -> void:
	for l in 5:
		var a := l * 1.26 + i
		_box(k, at + Vector3(sin(a) * 0.17, 0.05, cos(a) * 0.17), Vector3(0.19, 0.035, 0.24), LEAF[(i + l) % 3].lightened(0.08), 0.0, Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.5))
	if i % 2 == 0:
		_box(k, at + Vector3(0, 0.20, 0), Vector3(0.10, 0.24, 0.10), Color(0.68, 0.55, 0.86), 0.0, Basis(Vector3.UP, i))


## Xuồng ba lá, mũi hướng +z: thân khum hai đầu vểnh, ván ngồi, mái chèo, giỏ trái cây.
func _sampan(k: RefCounted) -> void:
	var ribs := [[-1.75, 0.10, 0.42, 0.24], [-1.15, 0.36, 0.27, -0.02], [0.0, 0.46, 0.22, -0.08], [1.15, 0.36, 0.29, -0.02], [1.85, 0.08, 0.50, 0.30]]   # z, nửa rộng, mép cao, đáy cao
	for i in 4:
		var a: Array = ribs[i]
		var b: Array = ribs[i + 1]
		for s in [-1.0, 1.0]:
			_leaf(k, [Vector3(s * a[1], a[2], a[0]), Vector3(s * b[1], b[2], b[0]), Vector3(s * b[1] * 0.55, b[3], b[0]), Vector3(s * a[1] * 0.55, a[3], a[0])], WOOD.lightened(0.06))
			_bar(k, Vector3(s * a[1], a[2], a[0]), Vector3(s * b[1], b[2], b[0]), 0.05, WOOD.lightened(0.22))
		_leaf(k, [Vector3(-a[1] * 0.55, a[3] + 0.01, a[0]), Vector3(-b[1] * 0.55, b[3] + 0.01, b[0]), Vector3(b[1] * 0.55, b[3] + 0.01, b[0]), Vector3(a[1] * 0.55, a[3] + 0.01, a[0])], WOOD.darkened(0.12))
	for z in [-0.75, 0.70]:
		_box(k, Vector3(0, 0.22, z), Vector3(0.78, 0.04, 0.22), WOOD.lightened(0.15), 0.4)
	_bar(k, Vector3(0.30, 0.34, -1.2), Vector3(-0.18, 0.30, 0.9), 0.045, WOOD.lightened(0.28))
	_box(k, Vector3(-0.20, 0.30, 1.05), Vector3(0.18, 0.03, 0.42), WOOD.lightened(0.28), 0.3, Basis(Vector3.UP, 0.22))
	k.lathe([Vector2(0.17, 0.0), Vector2(0.25, 0.20), Vector2(0.21, 0.20), Vector2(0.0, 0.14)], [Color(0.80, 0.64, 0.40), Color(0.88, 0.74, 0.50), Color(0.62, 0.46, 0.28)], 10, Kit.at(Vector3(0, 0.0, 0.05)), 0.5)
	for i in 6:   # dừa, cam trong giỏ
		k.add(Kit.sphere(0.075, 6, 3), Kit.at(Vector3(sin(i * 1.05) * 0.11, 0.21, 0.05 + cos(i * 1.05) * 0.11)), Color(0.95, 0.58, 0.18) if i % 3 > 0 else Color(0.48, 0.62, 0.26), 0.3)


func _duck(k: RefCounted, s: float) -> void:
	var white := Color(0.97, 0.95, 0.88) if s >= 1.0 else Color(0.98, 0.86, 0.45)   # vịt con lông vàng
	var m := Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3.ZERO)
	k.add(Kit.sphere(0.5, 8, 4), m * Kit.at(Vector3(0, 0.07, 0), Vector3(0.26, 0.22, 0.42)), white, 0.0)
	k.add(Kit.sphere(0.5, 6, 3), m * Kit.at(Vector3(0, 0.16, -0.20), Vector3(0.12, 0.10, 0.16)), white, 0.0)
	k.add(Kit.sphere(0.5, 7, 4), m * Kit.at(Vector3(0, 0.29, 0.17), Vector3(0.15, 0.16, 0.16)), white, 0.0)
	_box_at(k, m * Kit.at(Vector3(0, 0.20, 0.15)), Vector3(0.085, 0.16, 0.085), white, 0.0)
	_box_at(k, m * Kit.at(Vector3(0, 0.275, 0.275)), Vector3(0.075, 0.03, 0.10), Color(0.95, 0.60, 0.16), 0.0)
	for x in [-0.055, 0.055]:
		_box_at(k, m * Kit.at(Vector3(x, 0.315, 0.232)), Vector3(0.022, 0.026, 0.022), Color(0.15, 0.12, 0.12), 0.0)


# ---------- khối ----------

func _mesh(label: String, parent: Node3D, k: RefCounted, outline: bool) -> void:
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = k.build(false, outline)
	parent.add_child(mi)
	if outline:
		Furniture.dress(mi, Color.WHITE, 3.0)
	else:
		mi.material_override = Furniture.toon(Color.WHITE, 3.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _box(k: RefCounted, pos: Vector3, size: Vector3, color: Color, outline: float, turn := Basis()) -> void:
	_box_at(k, Transform3D(turn, pos), size, color, outline)


func _box_at(k: RefCounted, xf: Transform3D, size: Vector3, color: Color, outline: float) -> void:
	var b := BoxMesh.new()
	b.size = size
	k.add(b, xf, color, outline)
