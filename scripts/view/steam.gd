extends RefCounted
## Bàn hấp: bàn gỗ kê sau xe, trên có nồi hấp nhôm (học bánh bao thì có) và cụm ba chồng xửng tre cao thấp (học há cảo thì có).
## Nặn hết bằng code. Mét; gốc ở sàn giữa bàn, mặt trước nhìn +z. Luật mở: Floor.PROPS.steam. Soi: model_view `--view=hap|hap_gan`

const Kit := preload("res://scripts/view/mesh_kit.gd")
const Cart := preload("res://scripts/view/cart.gd")
const Floor := preload("res://scripts/sim/floor.gd")

const POT := "banh_bao"        ## món nào mở cái nào
const BASKETS := "ha_cao"
const POT_AT := Vector3(-0.46, 0, 0.0)
const STACKS := [[Vector3(0.12, 0, -0.18), 7, 0.45], [Vector3(0.53, 0, -0.18), 5, -0.40], [Vector3(0.325, 0, 0.175), 3, 0.10]]   ## [chỗ đứng, số tầng, hướng thanh tre]

const R := 0.21                ## nồi hấp: bán kính thân
const BR := 0.150              ## xửng: bán kính
const BH := 0.062              ## một tầng xửng cao
const ALU := Color(0.61, 0.605, 0.595)
const SEAM := Color(0.40, 0.33, 0.31)
const BAMBOO := Color(0.87, 0.63, 0.31)
const BAMBOO_LID := Color(0.76, 0.48, 0.24)
const LINE := Color(0.50, 0.29, 0.14)
const STEEL := Color(0.52, 0.53, 0.54)

static var _pot: ArrayMesh
static var _baskets: ArrayMesh


static func build() -> Node3D:
	var root := Node3D.new()
	root.name = "BanHap"
	root.add_child(Cart.wood_table("Ban", Floor.STEAM_SIZE.x, Floor.STEAM_SIZE.y, 5))
	for part in [["NoiHap", pot_mesh(), [[-0.17, 0.44, 0.10], [0.18, 0.45, 0.02], [0.02, 0.58, -0.05]], POT_AT], ["XungHap", baskets_mesh(), _puffs(), Vector3.ZERO]]:
		var n := Node3D.new()
		n.name = part[0]
		n.position = part[3] + Vector3.UP * Cart.PASS_HEIGHT
		root.add_child(n)
		Cart._mesh(n, "Hinh", part[1], 0.6)
		n.add_child(_steam(part[2]))
	return root


## Chỉ hiện đồ của món đã học.
static func show_for(root: Node3D, learned: Array) -> void:
	root.get_node("NoiHap").visible = learned.has(POT)
	root.get_node("XungHap").visible = learned.has(BASKETS)


# ---------- nồi hấp nhôm ----------

static func pot_mesh() -> ArrayMesh:
	if _pot != null:
		return _pot
	var k := Kit.new()
	var lit := ALU.lightened(0.35)
	k.lathe([Vector2(0.150, 0.0), Vector2(0.192, 0.018), Vector2(R, 0.055), Vector2(R, 0.122), Vector2(R + 0.012, 0.125), Vector2(R + 0.012, 0.138), Vector2(R - 0.002, 0.140)],
		[ALU.darkened(0.25), ALU.darkened(0.12), ALU, lit, lit, SEAM], 24, Transform3D.IDENTITY, 0.6)
	_handles(k, 0.045)
	for i in 3:
		var y := 0.140 + i * 0.105
		k.lathe([Vector2(R - 0.002, y), Vector2(R + 0.007, y + 0.004), Vector2(R + 0.007, y + 0.013), Vector2(R, y + 0.016), Vector2(R, y + 0.088), Vector2(R + 0.012, y + 0.091), Vector2(R + 0.012, y + 0.103), Vector2(R - 0.002, y + 0.105)],
			[SEAM, lit, ALU.lightened(0.1), ALU, lit, lit, SEAM], 24, Transform3D.IDENTITY, 0.6)
		_handles(k, y + 0.025)
	var y0 := 0.455
	k.lathe([Vector2(R + 0.014, y0), Vector2(R + 0.014, y0 + 0.012), Vector2(R - 0.004, y0 + 0.018), Vector2(R - 0.018, y0 + 0.050), Vector2(0.158, y0 + 0.068),
			Vector2(0.153, y0 + 0.074), Vector2(0.142, y0 + 0.100), Vector2(0.112, y0 + 0.117), Vector2(0.107, y0 + 0.122), Vector2(0.092, y0 + 0.140), Vector2(0.050, y0 + 0.153), Vector2(0.0, y0 + 0.157)],
		[lit, ALU.darkened(0.18), ALU, ALU.lightened(0.15), ALU.darkened(0.22), ALU, ALU.lightened(0.18), ALU.darkened(0.22), ALU.lightened(0.05), ALU.lightened(0.25), lit], 24, Transform3D.IDENTITY, 0.6)
	_sheen(k)
	var top := y0 + 0.153   # quai nắp
	for s in [-1.0, 1.0]:
		_strap(k, Vector3(s * 0.066, top - 0.002, 0), Vector3(s * 0.040, top + 0.002, 0), 0.030, 0.008)
		_strap(k, Vector3(s * 0.044, top, 0), Vector3(s * 0.036, top + 0.036, 0), 0.024, 0.009)
	_strap(k, Vector3(-0.041, top + 0.037, 0), Vector3(0.041, top + 0.037, 0), 0.024, 0.010)
	_pot = k.build(false, true)
	return _pot


## Hai quai nhôm dẹt hai bên một tầng: bắt đinh vào thân rồi uốn ra ngoài, vểnh lên.
static func _handles(k: RefCounted, y: float) -> void:
	for s in [-1.0, 1.0]:
		Cart._box(k, Vector3(s * (R + 0.004), y, 0), Vector3(0.010, 0.044, 0.050), ALU.darkened(0.06), 0.35)
		for r in [-0.011, 0.011]:
			Cart._box(k, Vector3(s * (R + 0.010), y + r, 0.017), Vector3(0.006, 0.009, 0.009), SEAM.lightened(0.15), 0.0)
		var bend := [Vector2(0.006, -0.006), Vector2(0.044, -0.002), Vector2(0.068, 0.022), Vector2(0.076, 0.064)]
		for i in 3:
			_strap(k, Vector3(s * (R + bend[i].x), y + bend[i].y, 0), Vector3(s * (R + bend[i + 1].x), y + bend[i + 1].y, 0), 0.044, 0.015)


static func _strap(k: RefCounted, a: Vector3, b: Vector3, width: float, thick: float) -> void:
	var m := BoxMesh.new()
	m.size = Vector3(thick, a.distance_to(b) + thick * 0.6, width)
	k.add(m, Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) / 2.0), ALU.lightened(0.10), 0.35)


## Vệt sáng tối dọc thân nhôm, vẽ thẳng vào màu đỉnh.
static func _sheen(k: RefCounted) -> void:
	for i in k.verts.size():
		var a := atan2(k.verts[i].x, k.verts[i].z)
		var v := 1.0 + 0.20 * sin(a * 4.0 + 0.7) + 0.10 * sin(a * 9.0)
		var c: Color = k.colors[i]
		k.colors[i] = Color(c.r * v, c.g * v, c.b * v * 0.97, c.a)


# ---------- xửng tre ----------

static func baskets_mesh() -> ArrayMesh:
	if _baskets != null:
		return _baskets
	var k := Kit.new()
	for s in STACKS:
		_stack(k, s[0], int(s[1]), float(s[2]))
	_baskets = k.build(false, true)
	return _baskets


static func _stack(k: RefCounted, at: Vector3, tiers: int, turn: float) -> void:
	# chậu nước sôi bên dưới
	k.lathe([Vector2(0.140, 0.0), Vector2(0.170, 0.074), Vector2(0.184, 0.077), Vector2(0.184, 0.086), Vector2(0.168, 0.084), Vector2(0.160, 0.056), Vector2(0.0, 0.056)],
		[STEEL, STEEL.lightened(0.3), STEEL.lightened(0.45), STEEL.lightened(0.2), STEEL.darkened(0.35), Color(0.40, 0.50, 0.52)], 20, Kit.at(at), 0.55)
	for i in tiers:
		var m := Transform3D(Basis(Vector3.UP, i * 1.3), at + Vector3.UP * (0.035 + i * BH))
		var tone: Color = BAMBOO.lightened(0.07 * ((i * 2) % 3)).darkened(0.05 * (i % 2))
		k.lathe([Vector2(BR - 0.005, 0.0), Vector2(BR, 0.004), Vector2(BR, 0.030), Vector2(BR - 0.004, 0.032), Vector2(BR, 0.035), Vector2(BR, 0.058), Vector2(BR - 0.005, BH)],
			[LINE, tone, LINE.lightened(0.12), LINE.lightened(0.12), tone.lightened(0.10), LINE], 18, m, 0.45)
		if i > 0:   # thanh tre kê giữa hai tầng, thò ra hai bên
			Cart._box(k, at + Vector3(0, 0.035 + i * BH + 0.004, 0), Vector3(0.392, 0.011, 0.038), BAMBOO.lightened(0.22), 0.4, turn + 0.10 * sin(i * 2.3))
		for j in 2:   # mối khâu nhìn từ phía trước
			_stitch(k, at + Vector3.UP * (0.035 + i * BH + 0.031), -0.75 + j * 1.35 + 0.18 * sin(i * 1.9 + j), 0.022)
	if tiers > 3:
		_joint(k, at + Vector3.UP * (0.035 + BH * 2.0), -0.45)
	_lid(k, at + Vector3.UP * (0.035 + tiers * BH))


static func _stitch(k: RefCounted, at: Vector3, a: float, tall: float) -> void:
	Cart._box(k, at + Vector3(sin(a), 0, cos(a)) * (BR + 0.001), Vector3(0.008, tall, 0.006), LINE, 0.0, a)


## Chỗ hai đầu nan gối lên nhau, buộc lạt chéo.
static func _joint(k: RefCounted, at: Vector3, a: float) -> void:
	var side := Basis(Vector3.UP, a)
	Cart._box(k, at + side * Vector3(0, 0.031, BR - 0.001), Vector3(0.052, 0.050, 0.009), BAMBOO.darkened(0.12), 0.25, a)
	for s in [-1.0, 1.0]:
		var m := BoxMesh.new()
		m.size = Vector3(0.007, 0.046, 0.005)
		k.add(m, Transform3D(side * Basis(Vector3.BACK, s * 0.6), at + side * Vector3(0, 0.031, BR + 0.005)), BAMBOO.lightened(0.35), 0.0)


## Nắp: vành tre hai nan, mặt đan xương cá hơi vồng, quai dây.
static func _lid(k: RefCounted, at: Vector3) -> void:
	var r := BR + 0.003
	k.lathe([Vector2(r - 0.006, 0.0), Vector2(r, 0.004), Vector2(r, 0.026), Vector2(r - 0.004, 0.028), Vector2(r, 0.031), Vector2(r, 0.058), Vector2(r - 0.012, 0.060), Vector2(r - 0.013, 0.040)],
		[LINE, BAMBOO_LID.darkened(0.12), LINE, LINE, BAMBOO_LID, BAMBOO.lightened(0.25), LINE], 20, Kit.at(at), 0.5)
	var inner := r - 0.013
	var dome := func(x: float, z: float) -> float: return 0.074 - 0.032 * (x * x + z * z) / (inner * inner)
	k.lathe([Vector2(inner, 0.040), Vector2(inner * 0.6, 0.060), Vector2(0.0, 0.071)], [LINE.darkened(0.1)], 14, Kit.at(at), 0.0)
	const W := 0.0235
	for i in range(-7, 7):
		for j in range(-7, 7):
			var mid := Vector2(i + 0.5, j + 0.5) * W
			if mid.length() > inner - W * 0.45:
				continue
			var across: bool = posmod(i - j, 4) < 2   # nan ngang / nan dọc so le = xương cá
			var half := Vector2(0.50, 0.41) * W if across else Vector2(0.41, 0.50) * W
			var p: Array = []
			for c in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
				var q: Vector2 = (mid + half * c).rotated(0.6)
				p.append(at + Vector3(q.x, dome.call(q.x, q.y) + 0.003, q.y))
			var tone := (BAMBOO.lightened(0.18) if across else BAMBOO.darkened(0.10)).lightened(0.05 * (posmod(i * 3 + j, 3)))
			Cart._sheet(k, p[0], p[1], p[2], p[3], tone, 0.0)
	var was := Vector3.ZERO
	for i in 6:
		var a := PI * i / 5.0
		var v := at + Vector3(-cos(a) * 0.036, 0.070 + sin(a) * 0.040, 0)
		if i > 0:
			_rope(k, was, v)
		was = v


static func _rope(k: RefCounted, a: Vector3, b: Vector3) -> void:
	k.add(Kit.cone(0.0065, 0.0065, a.distance_to(b) + 0.004, 6), Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) / 2.0), BAMBOO_LID.lightened(0.15), 0.3)


# ---------- hơi nước ----------

static func _puffs() -> Array:
	var out: Array = []
	for s in STACKS:
		var at: Vector3 = s[0]
		out.append([at.x - 0.02, 0.06 + int(s[1]) * BH, at.z + 0.05])
		out.append([at.x + 0.15 * signf(at.x - 0.3), 0.08, at.z + 0.09])
	return out


## Hơi nước dùng chung shader với khói bếp nướng (loại "khói"), trắng hơn và bay cao hơn. Một lưới, một lần vẽ.
static func _steam(spots: Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n in spots.size() * 3:   # mỗi chỗ ba cụm nối đuôi nhau cho hơi liền mạch
		var i := n / 3
		for c in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 0), Vector2(1, 1), Vector2(-1, 1)]:
			st.set_color(Color(1.0, fposmod(i * 0.23 + (n % 3) / 3.0, 1.0), 0))
			st.set_uv(c)
			st.set_uv2(Vector2(0.125 + 0.03 * (n % 2), 0.32))
			st.add_vertex(Vector3(spots[i][0], spots[i][1], spots[i][2]))
	var mi := MeshInstance3D.new()
	mi.name = "HoiNuoc"
	mi.mesh = st.commit()
	mi.custom_aabb = AABB(Vector3(-0.9, 0.0, -0.6), Vector3(1.8, 1.6, 1.2))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/embers.gdshader")
	m.set_shader_parameter("smoke_color", Vector3(0.96, 0.97, 0.98))
	m.set_shader_parameter("smoke_alpha", 0.36)
	m.set_shader_parameter("smoke_wisp", 1.0)
	mi.material_override = m
	return mi
