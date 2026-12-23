extends RefCounted
## Món ăn: đồ ăn và đĩa là hai lưới riêng (ăn vơi dần, ăn xong còn đĩa). Mét, gốc ở đáy giữa đĩa, mặt trước nhìn +z (về phía người ăn).
## Có GLB (docs/06-MON-AN-TRIPO.md) thì dùng, chưa có thì dựng tạm bằng khối. Vẽ gộp: batch.gd, mỗi món một lô.
## Soi: model_view `--view=mon`.

const Furniture := preload("res://scripts/view/furniture.gd")
const Kit := preload("res://scripts/view/mesh_kit.gd")
const Vehicles := preload("res://scripts/view/vehicles.gd")
const Batch := preload("res://scripts/view/batch.gd")
const Floor := preload("res://scripts/sim/floor.gd")
const Props := preload("res://scripts/view/props.gd")

const BREAD := "res://assets/models/banh-mi.glb"
const BUN := "res://assets/models/banh-bao.glb"
const DUMPLING := "res://assets/models/ha-cao.glb"
const SIZE := 1.25            ## phóng so với đời thật để đọc được từ góc nhìn mặc định
const PLATE_R := 0.125 * SIZE
const PLATE_TOP := 0.014      ## lòng đĩa cao chừng này

const CHINA := Color(0.84, 0.88, 0.88)
const RIM := Color(0.42, 0.58, 0.72)
const CRUST := Color(0.89, 0.60, 0.27)
const CRUMB := Color(0.98, 0.91, 0.72)
const PORK := Color(0.93, 0.62, 0.55)
const CHA := Color(0.96, 0.83, 0.72)
const CHA_SLICE := Color(0.93, 0.72, 0.58)   ## mặt khoanh chả lụa, đậm hơn bột cho dễ thấy
const CHA_RIM := Color(0.80, 0.54, 0.38)
const PATE := Color(0.60, 0.36, 0.25)
const SAUSAGE := Color(0.70, 0.18, 0.15)
const CHILI := Color(0.88, 0.26, 0.11)
const GREEN := Color(0.42, 0.68, 0.32)
const CARROT := Color(0.96, 0.52, 0.18)
const LEAF := Color(0.30, 0.52, 0.27)
const DOUGH := Color(0.95, 0.92, 0.85)
const RICE := Color(0.97, 0.94, 0.84)
const BAMBOO := Color(0.80, 0.62, 0.38)

const LIST := ["banh_mi", "banh_mi_thit_nuong", "banh_mi_nuong", "banh_bao", "xoi_man", "ha_cao", "banh_day_kep_cha"]
const SCRAPS := "vun"        ## vụn đồ ăn trên đĩa dơ

static var _food := {}
static var _plate: ArrayMesh


static func plate_mesh() -> ArrayMesh:
	if _plate == null:
		var k := Kit.new()
		k.lathe([Vector2(0.070, 0.0), Vector2(0.125, 0.018), Vector2(0.121, 0.021), Vector2(0.106, 0.017), Vector2(0.082, 0.010), Vector2(0.0, 0.010)],
			[CHINA.darkened(0.12), CHINA, RIM, CHINA, CHINA.darkened(0.07)], 16, Kit.at(Vector3.ZERO, Vector3.ONE * SIZE), 0.35)
		_plate = k.build(false, true)
	return _plate


## Đồ ăn của món (không kèm đĩa). Món chưa có hình riêng thì ra phần cơm chung.
static func food_mesh(id: String) -> ArrayMesh:
	var key := id if LIST.has(id) or id == SCRAPS else "khac"
	if not _food.has(key):
		var k := Kit.new()
		_cook(k, key, Transform3D(Basis.from_scale(Vector3.ONE * SIZE), Vector3(0, PLATE_TOP, 0)))
		_food[key] = k.build(false, true)
	return _food[key]


## Chỗ đặt đĩa trước mặt ghế thứ i (so với tâm bàn), né khay gia vị.
static func seat_spot(i: int, seats: int) -> Vector3:
	var sp := Floor.seat_offset(i, seats)
	var x := sp.x
	var tray := Props.tray_x(seats)
	if absf(x - tray) < 0.30:
		x = tray + (0.25 if x >= tray else -0.25)
	return Vector3(x, Furniture.TABLE_HEIGHT, signf(sp.y) * 0.235)


## Lô vẽ gộp. Món nhỏ nên không đổ bóng; đồ ăn bỏ cả viền (đĩa đã có viền), đỡ gần nửa số tam giác.
static func batch(mesh: Mesh, outline := true) -> Node3D:
	var b: Node3D = Batch.new()
	b.call("setup", mesh, Color.WHITE, 0.1)
	(b.get_child(0) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not outline:
		b.get_child(1).free()
	return b


static func _cook(k: RefCounted, id: String, m: Transform3D) -> void:
	match id:
		"banh_mi":
			_bread(k, m, false)
		"banh_mi_thit_nuong":
			_bread(k, m, true)
		"banh_mi_nuong":   # bánh ép dẹt cắt bốn miếng, mỗi miếng: chả lụa, lạp xưởng, trứng cút, chà bông, hành, tương ớt
			for i in 4:
				var x := -0.0825 + i * 0.055
				var side := 1.0 if i % 2 == 0 else -1.0
				_toastie(k, m * Kit.at(Vector3(x, 0, 0)), 0.0255, 0.060 if i in [1, 2] else 0.048, -1.0 if i == 0 else (1.0 if i == 3 else 0.0))
				var top := m * Kit.at(Vector3(x, 0.026, 0))
				var far := 0.034 if i in [1, 2] else 0.027
				_slice(k, top * Transform3D(Basis(Vector3.RIGHT, 0.12 * side), Vector3(-0.002, 0.004, -far * side)), 0.0185, 0.006, 8, CHA_SLICE, 0.0)
				for s in 2:
					_slice(k, top * Transform3D(Basis(Vector3.BACK, 0.30), Vector3(-0.010 + s * 0.018, 0.007 + s * 0.001, -0.006 * side + (s - 0.5) * 0.008)), 0.0105, 0.005, 6, SAUSAGE.lightened(0.08 * s), 0.0)
				_egg(k, top * Transform3D(Basis(Vector3.UP, 0.5 * side), Vector3(0.007, 0.001, far * side)), 0.95)
				_floss(k, top * Kit.at(Vector3(-0.011, 0.004, (far - 0.004) * side)), 3, i)
				for g in 2:
					_box(k, top, Vector3(0.014 - g * 0.024, 0.008, (0.016 + g * 0.004) * side), Vector3(0.007, 0.006, 0.007), GREEN.lightened(0.1 * g), 0.0, g * 0.8)
				for z in 3:   # tương ớt một đường mảnh
					_box(k, top, Vector3(-0.012 + z * 0.012, 0.0125, 0.012 * side), Vector3(0.015, 0.0035, 0.0045), CHILI, 0.0, 0.7 if z % 2 == 0 else -0.7)
		"banh_bao":   # hai cái nguyên, một nửa cắt đôi phía trước cho thấy nhân thịt và trứng cút
			for x in [-0.054, 0.054]:
				_box(k, m, Vector3(x, 0.002, -0.034), Vector3(0.092, 0.003, 0.092), Color(0.93, 0.89, 0.78), 0.2, x * 3.0)
				_bun(k, m * Transform3D(Basis(Vector3.UP, x * 20.0), Vector3(x, 0.003, -0.034)), false)
			_bun(k, m * Transform3D(Basis(Vector3.RIGHT, -0.62), Vector3(0.0, 0.016, 0.070)), true)
		"xoi_man":   # nắm xôi nhỏ, đồ mặn phủ kín
			for i in 3:   # lá chuối lót
				_box(k, m, Vector3(0, 0.003 + 0.001 * i, 0), Vector3(0.19, 0.003, 0.085), [LEAF, LEAF.lightened(0.08), LEAF.darkened(0.06)][i], 0.2, i * PI / 3.0)
			k.lathe([Vector2(0.066, 0.004), Vector2(0.070, 0.014), Vector2(0.056, 0.030), Vector2(0.030, 0.039), Vector2(0, 0.041)], [RICE.darkened(0.08), RICE, RICE.lightened(0.02)], 11, m, 0.4)
			for i in 4:   # chả lụa xoè phía trước
				_slice(k, m * _on_mound(-1.0 + i * 0.48, 0.66, 0.0092 + i * 0.0018), 0.0225, 0.007, 9, CHA_SLICE if i % 2 == 0 else PORK, 0.0)
			for i in 8:   # lạp xưởng vắt ngang lưng nắm xôi
				_slice(k, m * Transform3D(Basis(Vector3.BACK, 0.30 - 0.05 * i) * Basis(Vector3.RIGHT, 0.25), Vector3(-0.044 + (i % 4) * 0.021 + (i / 4) * 0.012, 0.0435 - 0.0016 * absf(i % 4 - 1.5) + (i / 4) * 0.002, -0.014 - (i / 4) * 0.018)), 0.0135, 0.006, 7, SAUSAGE.lightened(0.10 * (i % 2)), 0.0)
			for i in 4:   # trứng cút bổ đôi bên phải và trái
				_egg(k, m * _on_mound([0.98, 1.50, 2.05, -1.55][i], [0.72, 0.50, 0.62, 0.52][i], 0.003) * Transform3D(Basis(Vector3.UP, i * 1.1), Vector3.ZERO), 1.15)
			_floss(k, m * Kit.at(Vector3(0.004, 0.0415, 0.010), Vector3(1.35, 1.2, 1.35)), 12, 3)   # chà bông chất trên đỉnh
			for i in 8:   # hành lá, hành phi
				var a := 2.55 + i * 0.27
				_box(k, m * _on_mound(a, 0.75 + 0.12 * (i % 3), 0.012), Vector3.ZERO, Vector3(0.008, 0.005, 0.006), GREEN if i % 2 == 0 else Color(0.72, 0.42, 0.16), 0.0, a)
		"ha_cao":   # xửng tre sáu viên quanh chén tương
			k.lathe([Vector2(0.106, 0), Vector2(0.106, 0.036), Vector2(0.098, 0.036), Vector2(0.098, 0.014), Vector2(0, 0.014)], [BAMBOO, BAMBOO.lightened(0.18), BAMBOO.darkened(0.12), BAMBOO.lightened(0.10)], 15, m, 0.4)
			k.lathe([Vector2(0.108, 0.012), Vector2(0.108, 0.020)], [BAMBOO.darkened(0.28)], 15, m, 0.0)
			k.lathe([Vector2(0.018, 0.014), Vector2(0.029, 0.034), Vector2(0.025, 0.034), Vector2(0.020, 0.028), Vector2(0, 0.028)], [CHINA.darkened(0.05), CHINA.lightened(0.3), CHINA, Color(0.36, 0.15, 0.08)], 10, m, 0.4)
			for i in 2:   # ớt lát trong chén
				_box(k, m, Vector3(-0.006 + i * 0.011, 0.029, 0.004 - i * 0.009), Vector3(0.007, 0.003, 0.005), Color(0.88, 0.20, 0.12), 0.0, i * 1.1)
			for i in 6:
				var a := i * TAU / 6.0
				var spot := m * Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * 0.063 + Vector3(0, 0.014, 0))
				if ResourceLoader.exists(DUMPLING):
					_dough(k, DUMPLING, spot * Transform3D(Basis(Vector3.UP, -PI / 2.0) * Basis.from_scale(Vector3(0.054, 0.072, 0.062)), Vector3(0, 0.204 * 0.072, 0)), 0.8)
				else:
					k.add(Kit.sphere(0.5, 9, 4), spot * Kit.at(Vector3(0, 0.012, 0), Vector3(0.058, 0.034, 0.034)), DOUGH, 0.35)
		"banh_day_kep_cha":   # ba cái, khoanh chả to lòi hẳn ra ngoài
			for i in 3:
				var a := i * TAU / 3.0 + PI
				var at := m * Transform3D(Basis(Vector3(cos(a), 0, -sin(a)), 0.16), Vector3(sin(a) * 0.055, 0.005, cos(a) * 0.055))
				k.lathe([Vector2(0.028, 0), Vector2(0.034, 0.007), Vector2(0.030, 0.014)], [DOUGH.darkened(0.03), DOUGH], 11, at, 0.35)
				k.lathe([Vector2(0.046, 0.014), Vector2(0.046, 0.027), Vector2(0.0, 0.027)], [CHA_RIM, CHA_SLICE], 13, at, 0.3)
				k.lathe([Vector2(0.030, 0.027), Vector2(0.034, 0.034), Vector2(0.026, 0.043), Vector2(0, 0.046)], [DOUGH.darkened(0.03), DOUGH, DOUGH.lightened(0.02)], 11, at, 0.35)
		SCRAPS:
			for i in 7:
				var a := i * 2.4
				_box(k, m, Vector3(sin(a) * (0.012 + i * 0.008), 0.001, cos(a) * (0.012 + i * 0.008)), Vector3(0.014, 0.005, 0.009), [CRUST, PATE, GREEN][i % 3], 0.0, a)
			k.lathe([Vector2(0.026, 0.0), Vector2(0.0, 0.001)], [Color(0.72, 0.42, 0.22)], 7, m * Kit.at(Vector3(-0.03, 0, 0.02), Vector3(1.3, 1, 0.8)), 0.0)
		_:
			k.lathe([Vector2(0.066, 0), Vector2(0.060, 0.026), Vector2(0.030, 0.044), Vector2(0, 0.046)], [RICE, RICE.lightened(0.02)], 11, m, 0.4)
			for i in 3:
				_box(k, m, Vector3(-0.026 + i * 0.026, 0.044, 0.010), Vector3(0.022, 0.014, 0.046), Color(0.68, 0.38, 0.22), 0.25, 0.3)
			_box(k, m, Vector3(0.0, 0.040, -0.032), Vector3(0.050, 0.010, 0.022), GREEN, 0.2)


## Ổ bánh mì kẹp nhân. grilled: thịt nướng, đồ chua, rau; không thì chả lụa, thịt nguội, dưa leo, pa tê.
static func _bread(k: RefCounted, m: Transform3D, grilled: bool) -> void:
	# model dài 1 theo z, miệng bánh quay +x: xoay cho miệng quay về người ăn
	var b := m * Transform3D(Basis(Vector3.UP, -PI / 2.0).scaled(Vector3.ONE * 0.235), Vector3(0, 0.196 * 0.235, 0.012))
	if ResourceLoader.exists(BREAD):
		var from: int = k.verts.size()
		k.add_model(Vehicles.load_mesh(BREAD), b, _paint_bread)
		_toast(k, from, b.affine_inverse())
	else:
		k.add(Kit.sphere(0.5, 10, 5), b * Kit.at(Vector3(0, -0.02, 0), Vector3(0.36, 0.34, 1.0)), CRUST, 0.4)
	var lie := Basis(Vector3.BACK, 0.38)   # nằm nghiêng theo khe bánh
	for i in 7:   # rau thòi ra mép
		_box(k, b, Vector3(0.135, 0.012 + 0.012 * (i % 2), -0.36 + i * 0.12), Vector3(0.12, 0.030, 0.13), GREEN.lightened(0.10 * (i % 2)), 0.25, 0.35 * (i % 3 - 1))
	if grilled:
		for i in 6:
			_box_at(k, b * Transform3D(lie * Basis(Vector3.UP, 0.4 * (i % 3 - 1)), Vector3(0.10, 0.050, -0.32 + i * 0.128)), Vector3(0.16, 0.060, 0.115), Color(0.62, 0.32, 0.17).lightened(0.08 * (i % 2)), 0.3)
		for i in 8:
			_box_at(k, b * Transform3D(lie * Basis(Vector3.UP, 0.5 - 0.3 * (i % 4)), Vector3(0.150, 0.095, -0.35 + i * 0.10)), Vector3(0.11, 0.022, 0.024), CARROT if i % 2 == 0 else Color(0.98, 0.96, 0.88), 0.0)
	else:
		_box_at(k, b * Transform3D(lie, Vector3(0.045, 0.028, 0)), Vector3(0.18, 0.030, 0.78), PATE, 0.0)
		for i in 6:
			_slice(k, b * Transform3D(lie, Vector3(0.085, 0.050 + 0.012 * (i % 2), -0.33 + i * 0.132)), 0.092, 0.024, 7, CHA if i % 2 == 0 else PORK, 0.25)
		for i in 5:
			_slice(k, b * Transform3D(lie, Vector3(0.130, 0.098, -0.28 + i * 0.14)), 0.062, 0.018, 6, Color(0.74, 0.88, 0.56), 0.2)


## Bánh bao (gốc ở đáy). half = cắt đôi: giữ nửa sau, mặt cắt nhìn +z có vỏ bột, nhân thịt và trứng cút.
static func _bun(k: RefCounted, at: Transform3D, half: bool) -> void:
	var size := Vector3(0.108, 0.160, 0.108)   # model bè, kéo cao lên cho tròn
	var xf := at * Transform3D(Basis.from_scale(size), Vector3(0, 0.188 * size.y, 0))
	if ResourceLoader.exists(BUN):
		_dough(k, BUN, xf, 0.0, half)
	else:
		k.add(Kit.sphere(0.5, 10, 5), xf * Kit.at(Vector3.ZERO, Vector3(1, 0.376, 0.5 if half else 1.0)), DOUGH, 0.4)
	if not half:
		return
	var rim: Array = []
	for p in [[-0.49, -0.188], [-0.47, -0.10], [-0.36, 0.05], [-0.18, 0.145], [0, 0.172], [0.18, 0.145], [0.36, 0.05], [0.47, -0.10], [0.49, -0.188]]:
		rim.append(Vector2(p[0], p[1]))
	_flat(k, xf, rim, 0.0, DOUGH.lightened(0.01))
	_flat(k, xf, _oval(Vector2(0, -0.035), Vector2(0.33, 0.125), 11), 0.020, Color(0.70, 0.40, 0.28))
	for s in [[-0.20, -0.06, 0.05], [0.21, -0.02, 0.055], [0.10, -0.12, 0.04], [-0.12, 0.045, 0.035]]:   # thịt băm, hành, mộc nhĩ
		_flat(k, xf, _oval(Vector2(s[0], s[1]), Vector2(s[2], s[2] * 0.6), 6), 0.035, Color(0.86, 0.58, 0.42) if s[0] < 0.0 else Color(0.42, 0.26, 0.20))
	_flat(k, xf, _oval(Vector2(0.0, -0.030), Vector2(0.135, 0.088), 10), 0.050, Color(0.99, 0.98, 0.94))
	_flat(k, xf, _oval(Vector2(0.0, -0.030), Vector2(0.075, 0.050), 9), 0.065, Color(0.97, 0.70, 0.18))


static func _oval(mid: Vector2, r: Vector2, seg: int) -> Array:
	var out: Array = []
	for i in seg:
		var a := PI - TAU * i / seg
		out.append(mid + Vector2(cos(a) * r.x, sin(a) * r.y))
	return out


## Đa giác phẳng nhìn +z, các điểm đi theo chiều kim đồng hồ.
static func _flat(k: RefCounted, xf: Transform3D, pts: Array, z: float, color: Color) -> void:
	var c := color.srgb_to_linear()
	c.a = 0.0
	var n: Vector3 = (xf.basis.inverse().transposed() * Vector3.BACK).normalized()
	var base: int = k.verts.size()
	for p in pts:
		k.verts.append(xf * Vector3(p.x, p.y, z))
		k.normals.append(n)
		k.colors.append(c)
		k.bones.append_array([0, 0, 0, 0])
		k.weights.append_array([1.0, 0.0, 0.0, 0.0])
	for i in range(1, pts.size() - 1):
		k.indices.append_array([base, base + i, base + i + 1])


## Bánh bột trắng từ GLB: chân và kẽ nếp sậm hơn, bụng ửng hồng (pink: 0..1, nhân tôm há cảo).
static func _dough(k: RefCounted, path: String, xf: Transform3D, pink: float, half := false) -> void:
	var from: int = k.verts.size()
	k.add_model(Vehicles.load_mesh(path), xf, func(_p: AABB, _t: int, mid: Vector3, _n: Vector3) -> Color:
		return Color(0, 0, 0, -1.0) if half and mid.z > 0.0 else Color(DOUGH, 0.4), [Plane(Vector3.BACK, 0.0)] if half else [])
	var light := DOUGH.srgb_to_linear()
	var shade := Color(0.80, 0.69, 0.55).srgb_to_linear()
	var rosy := Color(0.96, 0.68, 0.58).srgb_to_linear()
	var back := xf.affine_inverse()
	for i in range(from, k.verts.size()):
		var p: Vector3 = back * k.verts[i]
		var out := Vector3(p.x, 0, p.z).normalized() * 0.7 + Vector3.UP * 0.7
		var n: Vector3 = (back.basis * k.normals[i]).normalized()
		var c := light.lerp(shade, clampf(0.62 - n.dot(out) * 0.75, 0.0, 0.55 if pink <= 0.0 else 0.28))
		if pink > 0.0:
			c = c.lerp(rosy, pink * smoothstep(0.12, -0.10, p.y) * smoothstep(0.42, 0.10, absf(p.z)))
		c.a = k.colors[i].a
		k.colors[i] = c


## Vỏ bánh đậm dần lên lưng và hai đầu (theo đỉnh cho mượt), thêm ba vết rạch nhạt.
static func _toast(k: RefCounted, from: int, back: Transform3D) -> void:
	var pale := CRUST.srgb_to_linear()
	var dark := Color(0.70, 0.38, 0.14).srgb_to_linear()
	for i in range(from, k.verts.size()):
		if k.colors[i].a > 0.0:
			var p: Vector3 = back * k.verts[i]
			var c := pale.lerp(dark, clampf((p.y + 0.02) * 2.6, 0.0, 0.62) + 0.35 * smoothstep(0.36, 0.5, absf(p.z)))
			c.a = k.colors[i].a
			k.colors[i] = c
	for i in 3:
		_box_at(k, back.affine_inverse() * Transform3D(Basis(Vector3.UP, 0.75), Vector3(-0.055, 0.176 - 0.014 * absi(i - 1), (i - 1) * 0.235)), Vector3(0.13, 0.016, 0.040), Color(0.98, 0.84, 0.56), 0.0)


## Vị trí trên mặt nắm xôi: a = hướng quanh nắm (0 = phía người ăn), e = độ cao góc; trục y chĩa ra ngoài.
static func _on_mound(a: float, e: float, lift: float) -> Transform3D:
	var at := Vector3(sin(a) * cos(e) * 0.066, sin(e) * 0.041, cos(a) * cos(e) * 0.066)
	var n := Vector3(at.x / (0.066 * 0.066), at.y / (0.041 * 0.041), at.z / (0.066 * 0.066)).normalized()
	return Transform3D(Basis(Quaternion(Vector3.UP, n)), at + n * lift)


## Nửa trứng cút, mặt cắt ngửa lên.
static func _egg(k: RefCounted, xf: Transform3D, s: float) -> void:
	var m := xf * Kit.at(Vector3.ZERO, Vector3(s, s, s * 1.25))
	k.lathe([Vector2(0.006, 0), Vector2(0.0125, 0.008), Vector2(0, 0.0085)], [Color(0.93, 0.90, 0.84), Color(0.99, 0.98, 0.95)], 9, m, 0.0)
	k.lathe([Vector2(0.0070, 0.0085), Vector2(0, 0.0115)], [Color(0.97, 0.68, 0.15)], 8, m, 0.0)


## Chà bông: nhúm sợi ngắn chồng lên nhau.
static func _floss(k: RefCounted, xf: Transform3D, count: int, seed_by: int) -> void:
	for i in count:
		var a := i * 2.4 + seed_by
		var r := 0.0035 * sqrt(float(i))
		_box_at(k, xf * Transform3D(Basis(Vector3.UP, a * 1.7) * Basis(Vector3.BACK, 0.35 * sin(a * 3.0)), Vector3(sin(a) * r, 0.004 + 0.010 * (1.0 - float(i) / count), cos(a) * r)),
			Vector3(0.021, 0.0055, 0.0065), [Color(0.86, 0.58, 0.28), Color(0.78, 0.48, 0.20), Color(0.92, 0.68, 0.38)][i % 3], 0.0)


## Miếng bánh mì nướng dẹt: nửa rộng w, nửa dài l; round = -1 / 1 thì bo tròn cạnh trái / phải (hai đầu ổ).
static func _toastie(k: RefCounted, m: Transform3D, w: float, l: float, round_side: float) -> void:
	var pts: Array = []
	for p in [[-1, -0.75], [-0.75, -1], [0.75, -1], [1, -0.75], [1, 0.75], [0.75, 1], [-0.75, 1], [-1, 0.75]]:
		var z: float = p[1]
		if p[0] * round_side > 0.9:   # góc ngoài của miếng đầu ổ thu lại
			z *= 0.60
		pts.append(Vector2(p[0] * w, z * l))
	var rings := [[0.90, 0.0, CRUST.darkened(0.32)], [1.0, 0.008, CRUST.darkened(0.22)], [1.0, 0.019, CRUST.darkened(0.08)], [0.90, 0.026, CRUST]]
	for r in 3:
		for i in 8:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[(i + 1) % 8]
			var q := [Vector3(a.x * rings[r][0], rings[r][1], a.y * rings[r][0]), Vector3(b.x * rings[r][0], rings[r][1], b.y * rings[r][0]),
				Vector3(b.x * rings[r + 1][0], rings[r + 1][1], b.y * rings[r + 1][0]), Vector3(a.x * rings[r + 1][0], rings[r + 1][1], a.y * rings[r + 1][0])]
			_quad(k, m, q, rings[r][2] if r < 2 else CRUST)
	var top: Array = []
	for p in pts:
		top.append(Vector3(p.x * 0.90, 0.026, p.y * 0.90))
	_quad(k, m, top, Color(0.95, 0.72, 0.36))


## Mặt phẳng lồi, tự lật quay ra ngoài (gốc của m nằm trong khối).
static func _quad(k: RefCounted, m: Transform3D, pts: Array, color: Color) -> void:
	var n: Vector3 = (pts[2] - pts[0]).cross(pts[1] - pts[0]).normalized()
	if n.dot((pts[0] + pts[2]) / 2.0 - Vector3(0, 0.013, 0)) < 0.0:
		pts = pts.duplicate()
		pts.reverse()
		n = -n
	var c := color.srgb_to_linear()
	c.a = 0.0
	var base: int = k.verts.size()
	for p in pts:
		k.verts.append(m * p)
		k.normals.append((m.basis * n).normalized())
		k.colors.append(c)
		k.bones.append_array([0, 0, 0, 0])
		k.weights.append_array([1.0, 0.0, 0.0, 0.0])
	for i in range(1, pts.size() - 1):
		k.indices.append_array([base, base + i, base + i + 1])


## Khoanh tròn mỏng (chả, dưa leo, lạp xưởng).
static func _slice(k: RefCounted, xf: Transform3D, r: float, h: float, seg: int, color: Color, outline: float) -> void:
	k.lathe([Vector2(r, -h / 2.0), Vector2(r, h / 2.0), Vector2(0, h / 2.0)], [color.darkened(0.08), color], seg, xf, outline)


static func _paint_bread(part: AABB, _tris: int, mid: Vector3, n: Vector3) -> Color:
	var top := part.get_center().y > 0.0
	if n.dot(Vector3(0.53, -0.85, 0) if top else Vector3(-0.24, 0.97, 0)) > 0.72:
		return Color(CRUMB, 0.0)
	return Color(CRUST, 0.4)


static func _box(k: RefCounted, m: Transform3D, at: Vector3, size: Vector3, color: Color, outline: float, turn := 0.0) -> void:
	_box_at(k, m * Transform3D(Basis(Vector3.UP, turn), at), size, color, outline)


static func _box_at(k: RefCounted, xf: Transform3D, size: Vector3, color: Color, outline: float) -> void:
	var b := BoxMesh.new()
	b.size = size
	k.add(b, xf, color, outline)
