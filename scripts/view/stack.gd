extends RefCounted
## Góc bừa bộn của quán, một món dời được: hai chồng ghế (cao, thấp) + chồng bàn nhựa, bình gas cũ, ba cái thau (xanh lá, đỏ, xanh dương), thùng thức ăn thừa.
## Bàn ghế: lưới nướng sẵn từ model trong quán (scripts/dev/bake_stack.gd). Các món kia nặn bằng code ở dưới, gộp một lưới.

const Furniture := preload("res://scripts/view/furniture.gd")
const Kit := preload("res://scripts/view/mesh_kit.gd")
const Vehicles := preload("res://scripts/view/vehicles.gd")
const MESH := "res://assets/models/stack.res"
const SHADE := "res://assets/models/stack_shade.res"   ## lưới thô chỉ để đổ bóng
const LOD := 0.08  ## nhỏ hơn 1: đổi sang bản lưới nhẹ sớm hơn khi camera lùi xa

const GAS_AT := Vector3(-0.27, 0, 0.42)
const GREEN_AT := Vector3(0.43, 0, 0.69)
const RED_AT := Vector3(-0.80, 0, 0.52)
const BLUE_AT := Vector3(-0.41, 0, 1.06)
const BIN_AT := Vector3(-0.98, 0, 1.06)

const BLUE := Color(0.24, 0.42, 0.62)
const RUST := Color(0.50, 0.30, 0.20)
const BRASS := Color(0.78, 0.58, 0.28)
const GREEN := Color(0.36, 0.60, 0.30)
const RED := Color(0.80, 0.20, 0.15)
const SKY := Color(0.25, 0.49, 0.72)
const CHINA := Color(0.93, 0.92, 0.88)
const SAND := Color(0.88, 0.72, 0.42)
const WATER := Color(0.42, 0.62, 0.58)
const FOAM := Color(0.93, 0.97, 0.96)
const CREAM := Color(0.88, 0.82, 0.68)
const STEEL := Color(0.70, 0.72, 0.74)
const BAG := Color(0.20, 0.20, 0.24)

static var _junk: ArrayMesh
static var _junk_bold: ArrayMesh   ## chỉ những mặt có viền


static func build() -> Node3D:
	var root := Node3D.new()
	root.name = "ChongBanGhe"
	if ResourceLoader.exists(MESH):
		var mi := MeshInstance3D.new()
		mi.mesh = load(MESH)
		root.add_child(mi)
		Furniture.dress(mi, Color.WHITE, Furniture.CHAIR_HEIGHT, 0.0)   # màu nằm ở đỉnh, độ ốm đã nướng sẵn
		for part in [mi, mi.get_node("Vien")]:
			part.lod_bias = LOD
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var shade := MeshInstance3D.new()
		shade.mesh = load(SHADE)
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		root.add_child(shade)
	var junk := MeshInstance3D.new()
	junk.name = "DoCu"
	junk.mesh = junk_mesh()
	root.add_child(junk)
	Furniture.dress(junk, Color.WHITE, 0.6)
	junk.get_node("Vien").mesh = _junk_bold
	junk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dark := MeshInstance3D.new()   # bóng đổ chỉ cần dáng chung
	var k := Kit.new()
	for b in [[GAS_AT, 0.146, 0.151, 0.43], [GREEN_AT, 0.35, 0.49, 0.36], [RED_AT, 0.23, 0.325, 0.24], [BLUE_AT, 0.22, 0.31, 0.23], [BIN_AT, 0.12, 0.155, 0.37]]:
		k.lathe([Vector2(b[1], 0.0), Vector2(b[2], b[3]), Vector2(0.0, b[3])], [Color.WHITE], 12, Kit.at(b[0]))
	k.lathe([Vector2(0.115, 0.43), Vector2(0.115, 0.58), Vector2(0.0, 0.58)], [Color.WHITE], 10, Kit.at(GAS_AT))
	dark.mesh = k.build()
	dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	root.add_child(dark)
	return root


static func junk_mesh() -> ArrayMesh:
	if _junk == null:
		var k := Kit.new()
		_gas(k, Transform3D(Basis(Vector3.UP, -0.35), GAS_AT))
		_green_tub(k, Transform3D(Basis(Vector3.UP, 0.3), GREEN_AT))
		_red_tub(k, Transform3D(Basis(Vector3.UP, 0.1), RED_AT))
		_blue_tub(k, Transform3D(Basis(Vector3.UP, -0.25), BLUE_AT))
		_bin(k, Transform3D(Basis(Vector3.UP, 0.25), BIN_AT))
		for i in k.verts.size():   # sát đất thì bỏ viền, không thì hở một vạch dưới chân
			if k.verts[i].y < 0.012:
				k.colors[i].a = 0.0
		_junk = k.build(false, true)
		var kept := PackedInt32Array()
		for t in range(0, k.indices.size(), 3):
			if k.colors[k.indices[t]].a + k.colors[k.indices[t + 1]].a + k.colors[k.indices[t + 2]].a > 0.0:
				kept.append_array([k.indices[t], k.indices[t + 1], k.indices[t + 2]])
		k.indices = kept
		_junk_bold = k.build(false, true)
	return _junk


## Bình gas 12 kg cũ: sơn xanh tróc, tay xách hở phía trước, van đồng.
static func _gas(k: RefCounted, m: Transform3D) -> void:
	k.lathe([Vector2(0.132, 0.0), Vector2(0.143, 0.0), Vector2(0.143, 0.058), Vector2(0.128, 0.060)], [BLUE.darkened(0.12)], 20, m, 0.5)
	k.lathe([Vector2(0.125, 0.045), Vector2(0.147, 0.085), Vector2(0.151, 0.115), Vector2(0.151, 0.236), Vector2(0.157, 0.242), Vector2(0.157, 0.256), Vector2(0.151, 0.262),
		Vector2(0.151, 0.360), Vector2(0.141, 0.402), Vector2(0.112, 0.436), Vector2(0.065, 0.452), Vector2(0.0, 0.455)],
		[BLUE, BLUE, BLUE, BLUE.darkened(0.12), BLUE.lightened(0.12), BLUE.darkened(0.12), BLUE, BLUE, BLUE.lightened(0.06), BLUE.lightened(0.06)], 20, m, 0.6)
	for a in 6:   # lỗ thoát nước ở vành chân
		_patch(k, m, 0.1445, 0.1445, 0.020, 0.046, a * 60.0 - 14.0, a * 60.0 + 14.0, BLUE.darkened(0.6))
	for s in [[0.1525, 0.10, 0.125, 12, 26], [0.1525, 0.215, 0.234, -40, -22], [0.1525, 0.264, 0.275, 28, 52], [0.1525, 0.335, 0.350, -14, -4], [0.1525, 0.12, 0.128, -70, -52],
			[0.1585, 0.244, 0.254, -30, -6], [0.1585, 0.244, 0.254, 60, 80], [0.1445, 0.0, 0.012, 20, 50], [0.1525, 0.16, 0.18, 150, 168]]:   # chỗ tróc sơn
		_stain(k, m, s[0], s[0], s[1], s[2], s[3], s[4], RUST)
	_arc(k, m, 0.108, 0.116, 0.415, 0.478, 34.0, 326.0, 14, BLUE.darkened(0.05))
	_arc(k, m, 0.108, 0.116, 0.545, 0.580, 34.0, 326.0, 14, BLUE.darkened(0.05))
	_arc(k, m, 0.104, 0.122, 0.576, 0.590, 34.0, 326.0, 14, BLUE.lightened(0.10))
	for p in [[34.0, 62.0], [118.0, 148.0], [212.0, 242.0], [298.0, 326.0]]:
		_arc(k, m, 0.108, 0.116, 0.476, 0.547, p[0], p[1], 2, BLUE.darkened(0.05))
	k.lathe([Vector2(0.036, 0.450), Vector2(0.034, 0.462), Vector2(0.018, 0.464), Vector2(0.018, 0.482), Vector2(0.014, 0.484), Vector2(0.014, 0.515), Vector2(0.010, 0.517), Vector2(0.010, 0.532),
		Vector2(0.034, 0.532), Vector2(0.036, 0.540), Vector2(0.030, 0.546), Vector2(0.0, 0.543)], [BLUE, BLUE, BRASS, BRASS, BRASS.darkened(0.1), BRASS, BRASS.darkened(0.15), BRASS.darkened(0.1), BRASS, BRASS.lightened(0.15)], 8, m, 0.3)
	k.lathe([Vector2(0.011, 0.0), Vector2(0.011, 0.030), Vector2(0.016, 0.030), Vector2(0.016, 0.050), Vector2(0.009, 0.050), Vector2(0.0, 0.040)], [BRASS, BRASS, BRASS, BRASS.lightened(0.1), BRASS.darkened(0.55)], 8,
		m * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0.498, 0)), 0.3)


## Vỏ thau nhựa tròn có nước. s: phóng to so với thau thường (miệng 66 cm, cao 24 cm); water: mặt nước (mét, trước khi phóng).
static func _basin(k: RefCounted, m: Transform3D, s: float, water: float, color: Color, wet: Color) -> void:
	k.lathe([Vector2(0.225, 0.0), Vector2(0.240, 0.010), Vector2(0.292, 0.205), Vector2(0.322, 0.210), Vector2(0.328, 0.226), Vector2(0.318, 0.240), Vector2(0.298, 0.236), Vector2(0.235 + 0.25 * water, water), Vector2(0.0, water)],
		[color.darkened(0.2), color, color.darkened(0.15), color.lightened(0.05), color.lightened(0.18), color.lightened(0.12), color.darkened(0.22), wet], 24, m * Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3.ZERO), 0.6)


## Chén: đứng ở `at` (đáy chén), nghiêng quanh x rồi quanh z.
static func _bowl(k: RefCounted, m: Transform3D, at: Vector3, tilt: Vector2, s: float, body: Color, rim: Color, inside: Color) -> void:
	k.lathe([Vector2(0.034, 0.0), Vector2(0.060, 0.020), Vector2(0.078, 0.052), Vector2(0.073, 0.053), Vector2(0.054, 0.024), Vector2(0.0, 0.020)], [body, body, rim, inside, inside.darkened(0.08)], 12,
		m * Transform3D(Basis(Vector3.RIGHT, tilt.x) * Basis(Vector3.BACK, tilt.y) * Basis.from_scale(Vector3.ONE * s), at), 0.35)


static func _plate(k: RefCounted, m: Transform3D, at: Vector3, tilt: Vector2, color: Color) -> void:
	k.lathe([Vector2(0.05, 0.0), Vector2(0.092, 0.014), Vector2(0.088, 0.017), Vector2(0.060, 0.007), Vector2(0.0, 0.007)], [color.darkened(0.1), color, color, color.darkened(0.07)], 14,
		m * Transform3D(Basis(Vector3.RIGHT, tilt.x) * Basis(Vector3.BACK, tilt.y), at), 0.35)


static func _cup(k: RefCounted, m: Transform3D, at: Vector3, tilt: Vector2, color: Color) -> void:
	k.lathe([Vector2(0.026, 0.0), Vector2(0.036, 0.095), Vector2(0.032, 0.095), Vector2(0.024, 0.020), Vector2(0.0, 0.020)], [color, color.lightened(0.4), color.darkened(0.18), color.darkened(0.25)], 10,
		m * Transform3D(Basis(Vector3.RIGHT, tilt.x) * Basis(Vector3.BACK, tilt.y), at), 0.35)


static func _spoon(k: RefCounted, m: Transform3D, tail: Vector3, head: Vector3) -> void:
	Vehicles.tube(k, m, tail, head, 0.005, STEEL, 0.25)
	k.add(Kit.sphere(0.024, 8, 4), m * Transform3D(Basis(Vector3.UP, 0.4) * Basis.from_scale(Vector3(1.35, 0.35, 0.9)), head), STEEL.lightened(0.12), 0.25)


## Váng bọt xà phòng dồn theo mép nước, từng cụm bong bóng to nhỏ.
static func _foam(k: RefCounted, m: Transform3D, r: float, y: float, count: int, wet: Color) -> void:
	for i in count:
		var a := i * 360.0 / count + 14.0 * sin(i * 5.0)
		var wide := (13.0 + 6.0 * sin(i * 3.1)) * 0.262 / r
		_stain(k, m, r, r, y + 0.0015, y + 0.0015, a - wide, a + wide, FOAM.lerp(wet, 0.25), 0.030)
		for b in 2:
			var d := _dir(a + (b - 1) * 7.0) * (r - 0.012 * (b % 2))
			var size: float = [0.010, 0.017, 0.008][(b + i) % 3]
			k.add(Kit.sphere(size, 6, 3), m * Kit.at(d + Vector3.UP * (y + 0.003), Vector3(1, 0.75, 1)), FOAM.lerp(wet, 0.12), 0.0)


## Thau xanh lá cỡ lớn, đầy nước xà phòng, ngâm chén dĩa ly muỗng chưa rửa.
static func _green_tub(k: RefCounted, m: Transform3D) -> void:
	const BIG := 1.5
	_basin(k, m, BIG, 0.180, GREEN, WATER)
	for i in 8:   # gân đứng quanh thành
		var d := _dir(i * 45.0 + 11.0)
		Vehicles.tube(k, m, d * 0.241 * BIG + Vector3(0, 0.018, 0), d * 0.292 * BIG + Vector3(0, 0.306, 0), 0.007, GREEN.lightened(0.06), 0.0)
	var ice := Color(0.78, 0.84, 0.92)
	var glass := Color(0.74, 0.82, 0.80)
	_bowl(k, m, Vector3(-0.09, 0.255, -0.06), Vector2.ZERO, 1.20, SAND, SAND.lightened(0.2), WATER)
	_bowl(k, m, Vector3(-0.08, 0.295, -0.07), Vector2(0.45, -0.35), 1.12, CHINA, RED, CHINA.darkened(0.08))
	_bowl(k, m, Vector3(-0.04, 0.258, 0.13), Vector2(0.12, 0.1), 1.05, RED, RED.lightened(0.15), RED.darkened(0.25))
	_bowl(k, m, Vector3(0.15, 0.262, 0.20), Vector2(0.12, -0.1), 1.25, CHINA, CHINA.lightened(0.3), WATER.lightened(0.25))
	_bowl(k, m, Vector3(0.25, 0.260, -0.17), Vector2.ZERO, 1.10, ice, CHINA, CHINA.darkened(0.1))
	_bowl(k, m, Vector3(0.25, 0.294, -0.17), Vector2(0.05, 0.08), 1.00, SAND, SAND.lightened(0.2), SAND.darkened(0.15))
	_bowl(k, m, Vector3(-0.17, 0.272, 0.23), Vector2(0.35, 0.3), 1.00, ice, CHINA, CHINA.darkened(0.12))
	_bowl(k, m, Vector3(-0.28, 0.262, -0.08), Vector2(0.1, -0.25), 1.10, CHINA, SKY, CHINA.darkened(0.08))
	_plate(k, m, Vector3(0.27, 0.266, 0.05), Vector2(0.10, -0.12), CHINA)
	_plate(k, m, Vector3(0.27, 0.282, 0.04), Vector2(0.04, 0.10), CHINA.darkened(0.04))
	_plate(k, m, Vector3(0.05, 0.285, -0.27), Vector2(0.85, 0.15), Color(0.80, 0.86, 0.90))
	_plate(k, m, Vector3(-0.12, 0.280, -0.27), Vector2(0.95, -0.2), CHINA)
	_patch_flat(k, m * Transform3D(Basis(Vector3.RIGHT, 0.04) * Basis(Vector3.BACK, 0.10), Vector3(0.27, 0.2905, 0.04)), 0.030, Color(0.62, 0.34, 0.18))   # vệt nước sốt
	_cup(k, m, Vector3(0.10, 0.255, -0.12), Vector2(0.0, 0.05), glass)
	_cup(k, m, Vector3(-0.29, 0.260, 0.08), Vector2(0.15, 0.75), glass)
	_cup(k, m, Vector3(0.05, 0.262, 0.30), Vector2(0.9, 0.3), glass)
	_spoon(k, m, Vector3(0.02, 0.310, 0.05), Vector3(0.22, 0.350, -0.05))
	_spoon(k, m, Vector3(0.11, 0.312, 0.16), Vector3(0.30, 0.325, 0.12))
	_spoon(k, m, Vector3(-0.20, 0.300, 0.02), Vector3(-0.10, 0.355, 0.14))
	_foam(k, m, 0.392, 0.270, 11, WATER)


## Thau đỏ: chén kiểu, ly và cái chảo inox ngâm chung.
static func _red_tub(k: RefCounted, m: Transform3D) -> void:
	var wet := Color(0.56, 0.62, 0.60)
	_basin(k, m, 1.0, 0.180, RED, wet)
	for a in [-62.0, 118.0]:   # hai chỗ nắm trên vành
		_arc(k, m, 0.300, 0.335, 0.232, 0.250, a - 15.0, a + 15.0, 3, RED.lightened(0.10))
	# chảo dựa nghiêng vào thành trong, cán chĩa lên
	var pan := m * Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, 1.05), Vector3(-0.10, 0.215, -0.14))
	k.lathe([Vector2(0.0, 0.0), Vector2(0.092, 0.0), Vector2(0.116, 0.044), Vector2(0.121, 0.046), Vector2(0.112, 0.046), Vector2(0.088, 0.006), Vector2(0.0, 0.006)],
		[STEEL.darkened(0.45), STEEL.darkened(0.35), STEEL, STEEL.lightened(0.1), STEEL.darkened(0.25), STEEL.darkened(0.12)], 16, pan, 0.4)
	_patch_flat(k, pan * Kit.at(Vector3(-0.03, 0.0065, 0.01), Vector3(1.4, 1, 0.8)), 0.022, RUST.lightened(0.25))
	_patch_flat(k, pan * Kit.at(Vector3(0.035, 0.0065, -0.035)), 0.012, RUST.lightened(0.15))
	var out := Vector3(0.62, 0.0, -0.78)
	Vehicles.tube(k, pan, out * 0.112 + Vector3(0, 0.036, 0), out * 0.170 + Vector3(0, 0.050, 0), 0.007, STEEL.darkened(0.1), 0.3)
	Vehicles.tube(k, pan, out * 0.165 + Vector3(0, 0.049, 0), out * 0.300 + Vector3(0, 0.064, 0), 0.012, STEEL, 0.4)
	k.add(Kit.sphere(0.0125, 6, 3), pan * Kit.at(out * 0.300 + Vector3(0, 0.064, 0)), STEEL, 0.3)
	var pink := Color(0.80, 0.42, 0.36)
	var mint := Color(0.55, 0.76, 0.66)
	_bowl(k, m, Vector3(0.05, 0.190, -0.09), Vector2(1.05, 0.0), 1.12, CHINA, pink, CHINA.darkened(0.06))
	_bowl(k, m, Vector3(-0.09, 0.182, 0.06), Vector2(0.55, -0.55), 0.95, CHINA, pink, CHINA.darkened(0.08))
	_bowl(k, m, Vector3(0.08, 0.180, 0.05), Vector2(0.40, -0.75), 0.95, CHINA, pink, CHINA.darkened(0.08))
	_bowl(k, m, Vector3(0.18, 0.190, -0.02), Vector2(-0.3, 0.55), 0.95, CHINA, mint, CHINA.darkened(0.08))
	_bowl(k, m, Vector3(0.13, 0.172, 0.13), Vector2(0.15, 0.1), 0.90, CHINA, mint, CHINA.darkened(0.08))
	_bowl(k, m, Vector3(-0.05, 0.172, 0.17), Vector2(0.10, 0.0), 0.72, Color(0.52, 0.33, 0.18), Color(0.64, 0.44, 0.26), Color(0.40, 0.25, 0.14))
	_cup(k, m, Vector3(-0.02, 0.195, 0.07), Vector2(0.2, -1.2), mint.lightened(0.35))
	_cup(k, m, Vector3(0.21, 0.225, 0.09), Vector2(2.2, 0.3), CHINA.lerp(pink, 0.2))
	_foam(k, m, 0.262, 0.180, 7, wet)


## Thau xanh dương hai quai: ca nhựa có khía và gáo múc nước xanh lá.
static func _blue_tub(k: RefCounted, m: Transform3D) -> void:
	const WATER_Y := 0.110
	var wet := Color(0.40, 0.58, 0.68)
	_basin(k, m, 0.95, WATER_Y, SKY, wet)
	for side in [-1.0, 1.0]:
		var pts := [Vector3(0.295, 0.212, -0.055), Vector3(0.352, 0.205, -0.042), Vector3(0.352, 0.205, 0.042), Vector3(0.295, 0.212, 0.055)]
		for i in 3:
			Vehicles.tube(k, m, pts[i] * Vector3(side, 1, 1), pts[i + 1] * Vector3(side, 1, 1), 0.010, SKY.lightened(0.05), 0.5)
	# ca nhựa nằm nghiêng
	var blue := SKY.lightened(0.10)
	var jug := m * Transform3D(Basis(Vector3.RIGHT, 0.18) * Basis(Vector3.BACK, -0.50), Vector3(0.03, 0.085, 0.01))
	k.lathe([Vector2(0.0, 0.0), Vector2(0.060, 0.0), Vector2(0.066, 0.010), Vector2(0.082, 0.235), Vector2(0.086, 0.240), Vector2(0.080, 0.244), Vector2(0.062, 0.030), Vector2(0.0, 0.030)],
		[blue.darkened(0.3), blue.darkened(0.1), blue, blue.lightened(0.15), blue.lightened(0.2), blue.darkened(0.25), blue.darkened(0.35)], 16, jug, 0.5)
	for i in 9:   # khía dọc thân, chừa chỗ quai
		var a := 130.0 + i * 31.0
		_patch(k, jug, 0.0695, 0.0800, 0.030, 0.185, a - 9.0, a + 9.0, blue.lightened(0.16))
	var tip := Vector3(-0.112, 0.250, 0.0)   # mỏ rót
	var low := Vector3(-0.080, 0.200, 0.0)
	for side in [-1.0, 1.0]:
		var lip := Vector3(-0.072, 0.242, 0.040 * side)
		for flip in 2:
			_tri(k, jug, lip if flip == 0 else tip, tip if flip == 0 else lip, low, blue.lightened(0.08), 0.4 if (flip == 0) == (side > 0.0) else 0.0)
	var grip := [Vector3(0.078, 0.205, 0), Vector3(0.128, 0.200, 0), Vector3(0.136, 0.175, 0), Vector3(0.120, 0.070, 0), Vector3(0.068, 0.050, 0)]
	for i in 4:
		Vehicles.tube(k, jug, grip[i], grip[i + 1], 0.009, blue, 0.4)
	# gáo múc nước
	var leaf := Color(0.30, 0.56, 0.27)
	var dip := m * Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.BACK, 0.10), Vector3(-0.125, 0.085, 0.06))
	k.lathe([Vector2(0.0, 0.0), Vector2(0.050, 0.0), Vector2(0.067, 0.100), Vector2(0.070, 0.106), Vector2(0.063, 0.108), Vector2(0.047, 0.012), Vector2(0.0, 0.012)],
		[leaf.darkened(0.3), leaf, leaf.lightened(0.1), leaf.lightened(0.15), leaf.darkened(0.2), leaf.darkened(0.3)], 14, dip, 0.5)
	var bar := BoxMesh.new()
	bar.size = Vector3(0.150, 0.012, 0.026)
	k.add(bar, dip * Transform3D(Basis(Vector3.BACK, -0.12), Vector3(-0.138, 0.105, 0)), leaf.lightened(0.05), 0.4)
	_patch_flat(k, dip * Transform3D(Basis(Vector3.BACK, -0.12), Vector3(-0.196, 0.1195, 0)), 0.006, leaf.darkened(0.6))
	for r in [[Vector3(-0.125, 0, 0.06), 0.075], [Vector3(0.05, 0, 0.02), 0.095]]:   # gợn nước quanh ca và gáo
		k.lathe([Vector2(r[1], 0.0), Vector2(r[1] - 0.007, 0.0)], [wet.lightened(0.35)], 14, m * Kit.at(r[0] + Vector3.UP * (WATER_Y + 0.002)), 0.0)


## Thùng sơn cũ lót bao đen đựng thức ăn thừa.
static func _bin(k: RefCounted, m: Transform3D) -> void:
	k.lathe([Vector2(0.112, 0.0), Vector2(0.120, 0.006), Vector2(0.123, 0.050), Vector2(0.137, 0.255), Vector2(0.148, 0.257), Vector2(0.148, 0.282), Vector2(0.140, 0.284), Vector2(0.140, 0.300), Vector2(0.148, 0.302), Vector2(0.148, 0.316),
		Vector2(0.141, 0.318), Vector2(0.142, 0.345), Vector2(0.150, 0.348), Vector2(0.150, 0.360), Vector2(0.138, 0.362), Vector2(0.134, 0.300)],
		[CREAM.darkened(0.35), CREAM.darkened(0.14), CREAM, CREAM.darkened(0.2), CREAM.lightened(0.1), CREAM.darkened(0.05), CREAM.darkened(0.15), CREAM.darkened(0.1), CREAM.lightened(0.1), CREAM.darkened(0.05), CREAM.darkened(0.06), CREAM, CREAM.lightened(0.15), CREAM.lightened(0.15), CREAM.darkened(0.2)], 20, m, 0.6)
	for s in [[0.1375, 0.1395, 0.215, 0.250, 24, 34], [0.1265, 0.1285, 0.07, 0.10, -36, -14], [0.1305, 0.1310, 0.135, 0.145, 50, 74], [0.1495, 0.1495, 0.262, 0.272, -26, 4], [0.1335, 0.1360, 0.19, 0.225, -58, -50], [0.1265, 0.1275, 0.065, 0.085, 150, 185]]:   # vết ố
		_stain(k, m, s[0], s[1], s[2], s[3], s[4], s[5], CREAM.lerp(RUST, 0.45))
	# bao đen: nhúm quanh miệng thùng, mép ngoài so le
	var n := 20
	var rows: Array = []
	for j in 5:
		var row: Array = []
		for i in n:
			var w := sin(i * 2.7) * 0.6 + sin(i * 1.3 + 1.0) * 0.4
			var p: Vector2 = [Vector2(0.158 + 0.006 * w, 0.312 + 0.022 * w), Vector2(0.161 + 0.004 * w, 0.358), Vector2(0.144, 0.378 + 0.013 * w), Vector2(0.112 + 0.008 * w, 0.345), Vector2(0.050, 0.318 + 0.006 * w)][j]
			var a := TAU * i / n
			row.append(Vector3(sin(a) * p.x, p.y, cos(a) * p.x))
		rows.append(row)
	for j in 4:
		for i in n:
			var i2 := (i + 1) % n
			var c := BAG.lightened([0.10, 0.18, 0.04, 0.0][j] + (0.10 if i % 3 == 0 else 0.0))
			_tri(k, m, rows[j][i], rows[j + 1][i], rows[j][i2], c, 0.35 if j < 2 else 0.0)
			_tri(k, m, rows[j][i2], rows[j + 1][i], rows[j + 1][i2], c, 0.35 if j < 2 else 0.0)
	k.add(Kit.sphere(0.095, 10, 4), m * Kit.at(Vector3(0, 0.315, 0), Vector3(1, 0.32, 1)), Color(0.48, 0.38, 0.24), 0.0)   # đống thức ăn thừa
	for f in [[0.03, 0.02, 0.040, Color(0.80, 0.56, 0.28), Vector3(1.5, 0.6, 0.8)], [-0.045, 0.03, 0.030, Color(0.90, 0.86, 0.74), Vector3(1.2, 0.6, 1.0)], [-0.01, -0.045, 0.032, Color(0.40, 0.56, 0.26), Vector3(1.4, 0.4, 0.9)],
			[0.055, -0.035, 0.024, Color(0.80, 0.36, 0.22), Vector3(1, 0.7, 1)], [-0.055, -0.02, 0.022, Color(0.84, 0.62, 0.30), Vector3(1.3, 0.6, 0.8)], [0.01, 0.065, 0.022, Color(0.44, 0.60, 0.30), Vector3(1.6, 0.4, 0.8)]]:   # vỏ bánh, cơm, rau, cà chua
		k.add(Kit.sphere(f[2], 7, 3), m * Transform3D(Basis(Vector3.UP, f[0] * 40.0) * Basis.from_scale(f[4]), Vector3(f[0], 0.345, f[1])), f[3], 0.25)
	# quai sắt thả xuống phía trước
	var last := Vector3.ZERO
	for i in 11:
		var t := PI * i / 10.0
		var p := Vector3(cos(t) * 0.156, 0.272 - sin(t) * 0.115, sin(t) * 0.150)
		if i > 0:
			Vehicles.tube(k, m, last, p, 0.0045, STEEL.darkened(0.1), 0.3)
		last = p
	for x in [-0.150, 0.150]:
		var ear := BoxMesh.new()
		ear.size = Vector3(0.018, 0.034, 0.036)
		k.add(ear, m * Kit.at(Vector3(x, 0.272, 0)), CREAM.lightened(0.1), 0.4)


# ---------- khối phụ ----------

static func _dir(deg: float) -> Vector3:
	return Vector3(sin(deg_to_rad(deg)), 0, cos(deg_to_rad(deg)))


## Mảng màu ôm theo mặt cong (r0 ở dưới, r1 ở trên), không viền.
static func _patch(k: RefCounted, m: Transform3D, r0: float, r1: float, y0: float, y1: float, a0: float, a1: float, color: Color) -> void:
	var n := maxi(1, ceili((a1 - a0) / 18.0))
	for i in n:
		var d0 := _dir(lerpf(a0, a1, float(i) / n))
		var d1 := _dir(lerpf(a0, a1, float(i + 1) / n))
		_quad(k, m, d0 * r0 + Vector3.UP * y0, d1 * r0 + Vector3.UP * y0, d1 * r1 + Vector3.UP * y1, d0 * r1 + Vector3.UP * y1, color, 0.0)


## Vết loang mép lởm chởm nằm gọn trong khung đó. flat > 0: nằm ngang trên mặt nước, rộng chừng ấy.
static func _stain(k: RefCounted, m: Transform3D, r0: float, r1: float, y0: float, y1: float, a0: float, a1: float, color: Color, flat := 0.0) -> void:
	var pts: Array[Vector3] = []
	for i in 9:
		var t := TAU * i / 9.0
		var size := 0.78 + 0.22 * sin(i * 2.6 + a0)
		var up := 0.5 + 0.5 * sin(t) * size
		pts.append(_dir(lerpf(a0, a1, 0.5 + 0.5 * cos(t) * size)) * (lerpf(r0, r1, up) + flat * (0.5 - up)) + Vector3.UP * lerpf(y0, y1, up))
	var mid := _dir((a0 + a1) / 2.0) * (r0 + r1) / 2.0 + Vector3.UP * (y0 + y1) / 2.0
	for i in 9:
		_tri(k, m, mid, pts[(i + 1) % 9], pts[i], color, 0.0)


static func _patch_flat(k: RefCounted, m: Transform3D, r: float, color: Color) -> void:
	k.lathe([Vector2(r, 0.0), Vector2(0.0, 0.001)], [color], 8, m, 0.0)


## Một đoạn vành có bề dày, từ góc a0 tới a1 (độ).
static func _arc(k: RefCounted, m: Transform3D, r0: float, r1: float, y0: float, y1: float, a0: float, a1: float, n: int, color: Color) -> void:
	var lo := Vector3.UP * y0
	var hi := Vector3.UP * y1
	for i in n:
		var d := _dir(lerpf(a0, a1, float(i) / n))
		var e := _dir(lerpf(a0, a1, float(i + 1) / n))
		_quad(k, m, d * r1 + lo, e * r1 + lo, e * r1 + hi, d * r1 + hi, color, 0.4)
		_quad(k, m, e * r0 + lo, d * r0 + lo, d * r0 + hi, e * r0 + hi, color.darkened(0.2), 0.4)
		_quad(k, m, d * r1 + hi, e * r1 + hi, e * r0 + hi, d * r0 + hi, color.lightened(0.08), 0.4)
	for a in [a0, a1]:
		var d := _dir(a)
		if a == a0:
			_quad(k, m, d * r0 + lo, d * r1 + lo, d * r1 + hi, d * r0 + hi, color, 0.4)
		else:
			_quad(k, m, d * r1 + lo, d * r0 + lo, d * r0 + hi, d * r1 + hi, color, 0.4)


## Tứ giác, các góc đi ngược chiều kim đồng hồ khi nhìn từ ngoài.
static func _quad(k: RefCounted, m: Transform3D, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, outline: float) -> void:
	_tri(k, m, a, d, b, color, outline)
	_tri(k, m, b, d, c, color, outline)


static func _tri(k: RefCounted, m: Transform3D, a: Vector3, b: Vector3, c: Vector3, color: Color, outline: float) -> void:
	var n := (m.basis * (c - a).cross(b - a)).normalized()
	var lin := color.srgb_to_linear()
	lin.a = outline
	var base: int = k.verts.size()
	for p in [a, b, c]:
		k.verts.append(m * p)
		k.normals.append(n)
		k.colors.append(lin)
		k.bones.append_array([0, 0, 0, 0])
		k.weights.append_array([1.0, 0.0, 0.0, 0.0])
	k.indices.append_array([base, base + 1, base + 2])
