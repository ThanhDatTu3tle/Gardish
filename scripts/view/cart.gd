extends RefCounted
## Xe bánh mì gỗ mái bạt = skin "go" (xe mặc định là cart_inox.gd). Giỏ, bếp nướng, bàn ra món trong file này dùng chung cho mọi xe.
## Xe trống, giỏ bánh, bếp nướng là model GLB (lưới trơn, tô màu theo từng mảnh ở đây);
## đồ trong tủ kính, đồ trên bàn, kính, chữ dựng bằng code. Mét; gốc ở sàn giữa xe, mặt trước nhìn +z.

const Furniture := preload("res://scripts/view/furniture.gd")
const Kit := preload("res://scripts/view/mesh_kit.gd")
const Floor := preload("res://scripts/sim/floor.gd")

const CART := "res://assets/models/bread-cart.glb"
const BASKET := "res://assets/models/bread-basket.glb"
const GRILL := "res://assets/models/grill-1.glb"

const S := 2.4                       ## model cao 1 đơn vị -> xe cao 2,4 m, mặt bàn 0,86 m
const COUNTER := 0.360 * S
const PASS_HEIGHT := 0.62
const GRILL_SIZE := 0.9
const STEAMER_SIZE := 1.4            ## nồi hấp: 1 = rộng 0,4 m; 1,4 vừa khít giữa tủ kính và cột phải
const SHELVES := [0.374 * S, 0.459 * S, 0.551 * S]   ## mặt sàn tủ và hai kệ
const CASE := Rect2(-0.352 * S, 0.012 * S, 0.362 * S, 0.165 * S)   ## lòng tủ: x, z (từ trong ra), rộng, sâu

const WOOD := Color(0.58, 0.35, 0.21)
const WOOD_DARK := Color(0.46, 0.27, 0.17)
const WOOD_LIGHT := Color(0.68, 0.44, 0.27)
const CREAM := Color(0.95, 0.91, 0.80)
const CANVAS := Color(0.93, 0.88, 0.76)
const IRON := Color(0.30, 0.31, 0.34)
const STEEL := Color(0.66, 0.69, 0.73)
const BULB := Color(1.0, 0.95, 0.72)
const RED := Color(0.62, 0.15, 0.11)
const GOLD := Color(0.98, 0.80, 0.38)
const STRAW := Color(0.93, 0.77, 0.50)
const BASKET_SIZE := 1.08             ## rổ to gần bằng hông xe
const STOOL_HEIGHT := 0.17           ## ghế gỗ kê rổ
const CLOTH := Color(0.80, 0.17, 0.13)
const BASKET_POS := Vector3(1.57, 0, 0.12)   ## so với xe: vành rổ chạm tay đẩy bên hông
const CRUST := Color(0.89, 0.62, 0.27)
const PLATE := Color(0.95, 0.95, 0.93)

## Món bày trong tủ: [tên, kệ (0 = dưới cùng), vị trí ngang 0..1, sâu 0 (trong)..1 (ngoài)].
## Bỏ bớt dòng là món đó biến khỏi tủ (để dành nối với kho / món đã học).
const GOODS := [
	["banh_mi", 2, 0.16, 0.55], ["cha_hong", 2, 0.42, 0.55], ["cha_lua", 2, 0.64, 0.55], ["gio_la", 2, 0.87, 0.5],
	["xa_xiu", 1, 0.17, 0.55], ["bo", 1, 0.37, 0.6], ["thit_nguoi", 1, 0.58, 0.55], ["dua_leo", 1, 0.84, 0.55],
	["trung", 0, 0.18, 0.6], ["rau_thom", 0, 0.45, 0.6], ["pate", 0, 0.66, 0.6], ["tuong", 0, 0.87, 0.6],
]


static var _weave: ImageTexture


static func available() -> bool:
	return ResourceLoader.exists(CART) and ResourceLoader.exists(BASKET) and ResourceLoader.exists(GRILL)


static func build(_shop_name := "", goods: Array = GOODS) -> Node3D:
	var root := Node3D.new()
	root.name = "XeBanhMi"
	_mesh(root, "Xe", _cart(), 2.4)
	var inside := _mesh(root, "DoTrongTu", goods_mesh(goods), 0.1)
	var lit: ShaderMaterial = inside.material_override.duplicate()
	lit.set_shader_parameter("base_color", Color(1.32, 1.28, 1.2))   # như có đèn trong tủ: mái bạt che nên bên trong rất tối
	inside.material_override = lit
	_mesh(root, "DoTrenBan", _counter(), 0.1)
	_glass(root)
	_sign(root, "BÁNH MÌ", Vector3(0.0, 0.262 * S, 0.2135 * S), 0.150, RED)
	_sign(root, "PATÊ / THỊT NƯỚNG", Vector3(0.0, 0.186 * S, 0.2135 * S), 0.066, RED)
	_sign(root, "BÁNH MÌ", Vector3(-0.172 * S, 0.6925 * S, 0.187 * S), 0.085, GOLD)
	return root


const AWNING := Rect2(-1.58, -1.75, 3.16, 2.55)   ## mái bạt lúc trời mưa (toạ độ theo xe): vươn nhiều ra sau cho đầu bếp, ra trước chỉ chút xíu để không che tủ bánh


## Mái bạt kéo ra khi mưa, trả [lưới, lưới viền (chỉ mặt trên + cọc)]. t: 0 = còn nằm trên nóc xe, 1 = vươn hết cỡ, có hai cọc tre chống phía sau.
static func awning_mesh(t: float) -> Array:
	var k := Kit.new()
	var half := lerpf(1.12, AWNING.end.x, t)
	var back := lerpf(-0.62, AWNING.position.y, t)
	var front := lerpf(0.62, AWNING.end.y, t)
	var rows := [Vector2(back, lerpf(1.92, 1.66, t)), Vector2(back * 0.5, 2.17), Vector2(0.0, 2.44), Vector2(front * 0.5, 2.19), Vector2(front, lerpf(1.92, 2.00, t))]   # z, cao
	const N := 8
	var point := func(j: int, i: int) -> Vector3:
		var u := float(i) / N
		var sag := 0.05 * t * absf(sin(u * PI * 4.0)) * (1.0 if j != 2 else 0.35)   # vải võng giữa các chỗ buộc
		return Vector3(lerpf(-half, half, u), rows[j].y - sag, rows[j].x)
	for i in N:
		var tone := CANVAS if i % 2 == 0 else CANVAS.darkened(0.035)
		for j in 4:
			var a: Vector3 = point.call(j, i)
			var b: Vector3 = point.call(j, i + 1)
			var c: Vector3 = point.call(j + 1, i + 1)
			var d: Vector3 = point.call(j + 1, i)
			var lit := tone.darkened(0.05) if j < 2 else tone
			_sheet(k, d, c, b, a, lit, 0.7)
			var low := Vector3(0, -0.015, 0)
			_sheet(k, a + low, b + low, c + low, d + low, CANVAS.darkened(0.30), 0.0)
		for edge in [0, 4]:   # diềm rủ trước và sau
			var e: Vector3 = point.call(edge, i)
			var f: Vector3 = point.call(edge, i + 1)
			var drop := Vector3(0, -0.10, 0)
			var belly := (e + f) / 2.0 + drop * 1.35
			for side in 2:
				var p := e if side == 0 else f
				var q := f if side == 0 else e
				_sheet(k, p + drop, belly, (e + f) / 2.0, p, tone.darkened(0.08), 0.0)
				_sheet(k, belly, p + drop, p, (e + f) / 2.0, tone.darkened(0.08), 0.0)
	if t > 0.05:
		for x in [-1.0, 1.0]:
			var top := Vector3(x * (half - 0.08), rows[0].y + 0.02, back + 0.06)
			var pole := CylinderMesh.new()
			pole.top_radius = 0.022
			pole.bottom_radius = 0.028
			pole.height = top.y
			pole.radial_segments = 7
			pole.rings = 0
			k.add(pole, Transform3D(Basis(), Vector3(top.x, top.y / 2.0, top.z)), WOOD_LIGHT, 0.6)
	var whole := k.build(false, true)
	k.indices = _bold(k)
	return [whole, k.build(false, true)]


## Chỉ số các tam giác có viền (để lưới viền khỏi vẽ phần không viền).
static func _bold(k: RefCounted) -> PackedInt32Array:
	var kept := PackedInt32Array()
	for i in range(0, k.indices.size(), 3):
		if k.colors[k.indices[i]].a > 0.0:
			kept.append_array(k.indices.slice(i, i + 3))
	return kept


static func _sheet(k: RefCounted, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, outline: float) -> void:
	var st := [a, b, c, d]
	var n := (c - a).cross(b - a).normalized() * -1.0
	var lin := color.srgb_to_linear()
	lin.a = outline
	var base: int = k.verts.size()
	for p in st:
		k.verts.append(p)
		k.normals.append(n)
		k.colors.append(lin)
		k.bones.append_array([0, 0, 0, 0])
		k.weights.append_array([1.0, 0.0, 0.0, 0.0])
	k.indices.append_array([base, base + 2, base + 1, base, base + 3, base + 2])


static func basket() -> Node3D:
	var root := Node3D.new()
	root.name = "GioBanhMi"
	var mi := _mesh(root, "Gio", _basket(), 0.7)
	var m: ShaderMaterial = mi.material_override.duplicate()
	m.set_shader_parameter("paint_tex", weave())
	mi.material_override = m
	mi.position.y = STOOL_HEIGHT
	_mesh(root, "GheGo", _stool(), 0.4)
	var cloth := _mesh(root, "Khan", _cloth(), 0.7)
	cloth.position.y = STOOL_HEIGHT
	var wind: ShaderMaterial = cloth.material_override.duplicate()
	wind.set_shader_parameter("sway", 0.11)
	cloth.material_override = wind
	cloth.get_node("Vien").free()   # vải mỏng: mép sẫm vẽ sẵn thay cho viền
	return root


static func grill() -> Node3D:
	var root := Node3D.new()
	root.name = "BepNuong"
	_mesh(root, "Bep", _grill(), 0.6)
	root.add_child(_embers())
	return root


## Bàn gỗ thấp đặt món vừa nấu xong ("quầy ra món"), dài Floor.PASS_LENGTH, sâu 0,5 m, khớp vật cản trong lõi sim.
static func pass_table() -> Node3D:
	var root := Node3D.new()
	root.name = "BanRaMon"
	var k := Kit.new()
	for i in 3:
		_box(k, Vector3(0, PASS_HEIGHT - 0.02, (i - 1) * 0.166), Vector3(Floor.PASS_LENGTH, 0.04, 0.16), [WOOD_LIGHT, WOOD_LIGHT.lightened(0.08), WOOD_LIGHT.darkened(0.06)][i], 0.6)
	var leg := Floor.PASS_LENGTH / 2.0 - 0.09
	for x in [-leg, leg]:
		for z in [-0.18, 0.18]:
			_box(k, Vector3(x, (PASS_HEIGHT - 0.04) / 2.0, z), Vector3(0.06, PASS_HEIGHT - 0.04, 0.06), WOOD, 0.6)
		_box(k, Vector3(x, 0.16, 0), Vector3(0.04, 0.05, 0.34), WOOD_DARK, 0.5)
	_box(k, Vector3(0, 0.16, 0), Vector3(leg * 2.0 - 0.02, 0.05, 0.04), WOOD_DARK, 0.5)
	_mesh(root, "Ban", k.build(false, true), 0.6)
	return root


static func triangles(root: Node3D) -> int:
	var n := 0
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		if mi.name != "Vien":
			n += (mi as MeshInstance3D).mesh.get_faces().size() / 3
	return n


# ---------- model GLB ----------

static func _cart() -> ArrayMesh:
	var k := Kit.new()
	k.add_model(_load(CART), Transform3D(Basis.from_scale(Vector3.ONE * S), Vector3.ZERO), _paint_cart)
	# vách kem hai bên bảng hiệu, hai hông và phía sau
	for x in [-0.295, 0.295]:
		_box(k, Vector3(x, 0.229, 0.188) * S, Vector3(0.088, 0.196, 0.008) * S, CREAM, 0.5)
	for x in [-0.352, 0.352]:
		_box(k, Vector3(x, 0.229, 0.01) * S, Vector3(0.008, 0.196, 0.32) * S, CREAM, 0.5)
	_box(k, Vector3(0, 0.229, -0.168) * S, Vector3(0.68, 0.196, 0.008) * S, CREAM, 0.5)
	_box(k, Vector3(0.0, 0.229, 0.208) * S, Vector3(0.468, 0.164, 0.006) * S, CREAM, 0.4)   # mặt bảng hiệu
	for bar in [Vector3(0, 0.960, 0), Vector3(0, 0.834, 0.222)]:
		k.lathe([Vector2(0, 0), Vector2(0.0185, 0.003), Vector2(0.0185, 0.917), Vector2(0, 0.92)], [WOOD_LIGHT, WOOD, WOOD_LIGHT], 12,
			Transform3D((Basis(Vector3.BACK, -PI / 2.0) as Basis).scaled(Vector3.ONE * S), (bar - Vector3(0.46, 0, 0)) * S), 0.8)
	# bảng tên trên nóc tủ
	_box(k, Vector3(-0.172, 0.690, 0.178) * S, Vector3(0.30, 0.056, 0.012) * S, WOOD_DARK, 0.8)
	return k.build(false, true)


static func _paint_cart(part: AABB, tris: int, mid: Vector3, n: Vector3) -> Color:
	var s := part.size
	var top := part.end.y
	if tris == 84 and part.position.z > -0.1:
		return Color(0, 0, 0, -1)   # đòn nóc và đòn trước lòi qua bạt: bỏ, _cart dựng lại thấp hơn chút
	if tris > 500:
		return Color(CANVAS if n.y > -0.2 else CANVAS.darkened(0.12), 0.8)
	if top < 0.1:   # bánh xe
		if part.position.y < 0.01:
			return Color(IRON, 0.5)
		return Color(STEEL, 0.3) if tris < 30 else Color(STEEL.darkened(0.2), 0.4)
	if part.position.y > 0.7 and s.x < 0.04 and s.y < 0.04 and s.z < 0.04:
		return Color(BULB, 0.35)
	if part.position.z > 0.22 and s.z < 0.015:
		return Color(Color(0.20, 0.19, 0.19), 0.2)   # dây điện
	if s.y < 0.01 and s.x > 0.3:
		return Color(Color(0.72, 0.85, 0.87), 0.25)   # kệ kính
	if tris == 78 and n.z > 0.9 and mid.z > 0.1 and mid.y > 0.46 and mid.y < 0.56 and mid.x > -0.3 and mid.x < -0.05:
		return Color(0, 0, 0, -1)   # tấm bịt mặt tủ: bỏ, thay bằng kính trong
	if tris == 78 and mid.z < 0.03 and n.z > 0.8 and mid.y > 0.37:
		return Color(Color(0.80, 0.82, 0.80), 0.0)   # lưng tủ
	if top < 0.37 and s.x > 0.7:
		return Color(WOOD_LIGHT if n.y > 0.8 else WOOD, 0.8)
	if s.x > 0.8 or s.y > 0.4:
		return Color(WOOD, 0.8)
	return Color(WOOD_DARK if s.z > 0.2 and part.position.y > 0.25 and top < 0.34 else WOOD, 0.6)


## Giỏ: tô màu theo bộ phận, riêng phần mây tre có thêm vân đan (texture nhỏ sinh bằng code).
static func _basket() -> ArrayMesh:
	var k := Kit.new()
	k.add_model(_load(BASKET), Transform3D(Basis.from_scale(Vector3.ONE * BASKET_SIZE), Vector3(0, -0.055 * BASKET_SIZE, 0)), _paint_basket)
	return k.build(false, true, _weave_uv)


## Màu mây tre -> toạ độ quanh giỏ; phần khác -> ô trắng của texture.
static func _weave_uv(p: Vector3, c: Color) -> Vector2:
	if not c.is_equal_approx(Color(STRAW.srgb_to_linear(), c.a)):
		return Vector2(0.5, 0.985)
	var a := atan2(p.x / BASKET_SIZE + 0.005, p.z / BASKET_SIZE + 0.045) / TAU + 0.5
	return Vector2(a, clampf(p.y / BASKET_SIZE, 0.0, 0.92))


static func weave() -> ImageTexture:
	if _weave != null:
		return _weave
	var w := 512
	var img := Image.create(w, 256, false, Image.FORMAT_RGB8)
	for y in 256:
		for x in w:
			var v := 1.0
			if y < 240:
				var row := y / 13
				var u := fposmod(x / 16.0 + (0.5 if row % 2 == 0 else 0.0), 1.0)   # 32 nan quanh giỏ, hàng so le
				var r := (y % 13) / 13.0
				v = 0.70 + 0.36 * sin(u * PI) * sin(r * PI)
				if r < 0.1 or u < 0.08:
					v = 0.60
			img.set_pixel(x, y, Color(v, v * (0.97 if y < 240 else 1.0), v * (0.90 if y < 240 else 1.0)).clamp())
	img.generate_mipmaps()
	_weave = ImageTexture.create_from_image(img)
	return _weave


static func _paint_basket(part: AABB, tris: int, mid: Vector3, n: Vector3) -> Color:
	if part.end.y < 0.06:
		return Color(0, 0, 0, -1)   # tấm đế thừa
	if tris < 200:
		return Color(CRUST, 0.6)
	var d := Vector2(mid.x + 0.005, mid.z + 0.045)
	# khăn: phần trùm lên miệng giỏ, và phần rủ nằm ngoài thân giỏ một chút
	var hang := d.length() > (0.388 if mid.y > 0.42 else 0.376) and mid.y > 0.32
	if absf(mid.x) < 0.285 and mid.z > 0.23 and (mid.y > 0.535 or hang):
		if hang and mid.y < 0.585:
			return Color(0, 0, 0, -1)   # phần rủ: bỏ, thay bằng tấm khăn bay được (_cloth)
		return Color(CLOTH, 0.0) if d.length() > 0.35 else Color(CRUST, 0.0)
	if d.length() < 0.37 and mid.y > 0.5:
		return Color(CRUST, 0.6)
	return Color(STRAW, 0.7)


## Ghế gỗ vuông thấp kê rổ.
static func _stool() -> ArrayMesh:
	var k := Kit.new()
	var w := 0.68
	for i in 4:
		_box(k, Vector3((i - 1.5) * w / 4.0, STOOL_HEIGHT - 0.02, 0), Vector3(w / 4.0 - 0.006, 0.04, w), [WOOD_LIGHT, WOOD_LIGHT.lightened(0.08), WOOD_LIGHT.darkened(0.05), WOOD_LIGHT.lightened(0.04)][i], 0.6)
	for x in [-0.28, 0.28]:
		for z in [-0.28, 0.28]:
			_box(k, Vector3(x, (STOOL_HEIGHT - 0.04) / 2.0, z), Vector3(0.065, STOOL_HEIGHT - 0.04, 0.065), WOOD, 0.6)
		_box(k, Vector3(x, 0.075, 0), Vector3(0.035, 0.04, 0.50), WOOD_DARK, 0.5)
	return k.build(false, true)


## Khăn đỏ vắt miệng rổ: lưới riêng, UV.x = độ bay (0 ở miệng rổ, 1 ở mép dưới), shader toon_prop `sway` làm phần còn lại.
static func _cloth() -> ArrayMesh:
	var cols := 20
	# mặt cắt: [bán kính, cao, độ bay] theo đơn vị model rổ, từ trong miệng rổ vòng ra ngoài rồi rủ xuống
	var top := [[0.325, 0.592], [0.360, 0.612], [0.402, 0.610], [0.425, 0.585]]
	var rows := 12
	var pts: Array = []
	for i in cols + 1:
		var u := i * 2.0 / cols - 1.0
		var line: Array = []
		var ang := u * 0.78
		var low := 0.27 + 0.15 * absf(u) + 0.012 * sin(u * 11.0)   # góc khăn chúc xuống ở giữa
		for j in rows + 1:
			var r: float
			var y: float
			var w := 0.0
			if j < top.size():
				r = top[j][0]
				y = top[j][1]
			else:
				w = float(j - top.size() + 1) / (rows - top.size() + 1)
				y = lerpf(0.585, low, w)
				r = 0.425 - 0.018 * w + 0.014 * w * sin(u * 10.0 + 0.6)   # nếp gấp
			line.append([Vector3(sin(ang) * r - 0.005, y - 0.055, cos(ang) * r - 0.045) * BASKET_SIZE, w])
		pts.append(line)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(i: int, j: int) -> Vector3: return pts[clampi(i, 0, cols)][clampi(j, 0, rows)][0]
	for face in [1.0, -1.0]:   # hai mặt vải
		for i in cols:
			for j in rows:
				var hem: bool = i == 0 or i == cols - 1 or j == rows - 1
				var c := (CLOTH.darkened(0.22) if hem else CLOTH) if face > 0.0 else CLOTH.darkened(0.35)
				var order := [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]] if face > 0.0 else [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]
				for o in order:
					var a: int = i + o[0]
					var b: int = j + o[1]
					var n: Vector3 = (at.call(a, b + 1) - at.call(a, b - 1)).cross(at.call(a + 1, b) - at.call(a - 1, b)).normalized()
					st.set_normal(n * face)
					st.set_color(c.srgb_to_linear())
					st.set_uv(Vector2(pts[a][b][1], 0.5))
					st.add_vertex(pts[a][b][0])
	return st.commit()


static func _grill() -> ArrayMesh:
	var k := Kit.new()
	k.add_model(_load(GRILL), Transform3D(Basis.from_scale(Vector3.ONE * GRILL_SIZE), Vector3.ZERO), _paint_grill)
	return k.build(false, true)


## Than hồng, vài ngọn lửa, tàn và khói mỏng: một lưới nhỏ, một lần vẽ, chuyển động trong embers.gdshader.
## Đổi mức lửa: material `power` (0 = tắt, 1 = đang nướng).
static func _embers() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bed := func(x: float, z: float) -> Vector3: return Vector3(x, 0.505 + (x + 0.07) * 0.03, z) * GRILL_SIZE
	var a := [Vector2(-0.375, -0.245), Vector2(0.240, -0.245), Vector2(0.240, 0.245), Vector2(-0.375, 0.245)]
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_color(Color(0, 0, 0))
		st.set_uv(Vector2(0.5, 0.5) + a[i])
		st.set_uv2(Vector2.ZERO)
		st.add_vertex(bed.call(a[i].x, a[i].y))
	var bit := func(kind: float, x: float, z: float, size: Vector2, phase: float) -> void:
		for c in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 0), Vector2(1, 1), Vector2(-1, 1)]:
			st.set_color(Color(kind, phase, 0))
			st.set_uv(c)
			st.set_uv2(size)
			st.add_vertex(bed.call(x, z))
	for f in [[-0.33, 0.10, 0.10], [-0.215, -0.12, 0.12], [-0.215, 0.20, 0.085], [-0.095, 0.03, 0.13], [-0.095, -0.21, 0.09], [0.020, 0.17, 0.11], [0.020, -0.08, 0.12], [0.130, 0.02, 0.10], [0.130, -0.20, 0.09]]:
		bit.call(0.33, f[0], f[1], Vector2(0.034, f[2] * 1.5), fposmod(f[0] * 7.3 + f[1] * 3.1, 1.0))
	for i in 5:
		bit.call(0.66, -0.30 + i * 0.12, 0.18 * sin(i * 2.6), Vector2(0.006, 0.012), fposmod(i * 0.37, 1.0))
	for i in 3:
		bit.call(1.0, -0.22 + i * 0.15, -0.05, Vector2(0.10, 0.20), i / 3.0)
	var mi := MeshInstance3D.new()
	mi.name = "ThanHong"
	mi.mesh = st.commit()
	mi.custom_aabb = AABB(Vector3(-0.6, 0.3, -0.5), Vector3(1.2, 1.2, 1.0))   # shader đẩy lửa, khói ra ngoài khung lưới
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/embers.gdshader")
	mi.material_override = m
	return mi


static func _paint_grill(part: AABB, tris: int, mid: Vector3, n: Vector3) -> Color:
	var c := part.get_center()
	if tris == 188:
		var inside := absf(mid.x + 0.07) < 0.31 and absf(mid.z) < 0.25
		return Color(Color(0.80, 0.33, 0.14) if n.y > 0.7 and inside and mid.y > 0.4 else IRON, 0.7)
	if part.end.y < 0.33:
		return Color(IRON.lightened(0.12), 0.6)
	if part.size.z > 0.7:
		return Color(Color(0.86, 0.70, 0.45), 0.2)
	if tris <= 64 and part.size.x < 0.13 and part.size.z < 0.23:
		return Color(Color(0.50, 0.22, 0.13) if absf(c.z) < 0.08 else Color(0.60, 0.29, 0.16), 0.4)
	if tris == 100:
		return Color(WOOD_LIGHT, 0.4)
	if tris == 142:
		return Color(Color(0.86, 0.62, 0.22) if c.z > -0.1 else Color(0.72, 0.18, 0.12), 0.4)
	return Color(STEEL.darkened(0.15), 0.4)


# ---------- đồ trong tủ ----------

static func goods_mesh(goods: Array) -> ArrayMesh:
	var k := Kit.new()
	_box(k, Vector3(-0.170, 0.510, 0.000) * S, Vector3(0.366, 0.276, 0.004) * S, Color(0.80, 0.84, 0.83), 0.0)   # vách sau sáng cho nổi đồ
	for g in goods:
		var at := Vector3(CASE.position.x + CASE.size.x * float(g[2]), SHELVES[g[1]], CASE.position.y + CASE.size.y * float(g[3]))
		_good(k, g[0], at)
	return k.build(false, true)


static func _good(k: RefCounted, id: String, p: Vector3) -> void:
	match id:
		"banh_mi":
			_plate(k, p, Vector2(0.24, 0.22))
			for q in [Vector3(0, 0.050, 0.050), Vector3(0, 0.050, -0.045), Vector3(0, 0.112, 0.004)]:
				_loaf(k, p + q, 0.23, 0.041, PI / 2.0)
		"cha_hong":
			_plate(k, p, Vector2(0.19, 0.18))
			_stack(k, p + Vector3(-0.045, 0.014, 0.02), 0.040, 4, Color(0.94, 0.68, 0.64), Color(0.98, 0.85, 0.80))
			_stack(k, p + Vector3(0.045, 0.014, 0.02), 0.040, 3, Color(0.82, 0.32, 0.24), Color(0.93, 0.55, 0.42))
		"cha_lua":
			_plate(k, p, Vector2(0.17, 0.18))
			for x in [-0.040, 0.040]:
				_box(k, p + Vector3(x, 0.034, 0.02), Vector3(0.066, 0.040, 0.10), Color(0.96, 0.87, 0.76), 0.3)
				_box(k, p + Vector3(x, 0.060, 0.02), Vector3(0.068, 0.012, 0.102), Color(0.55, 0.74, 0.42), 0.0)
				_box(k, p + Vector3(x, 0.080, 0.02), Vector3(0.066, 0.028, 0.10), Color(0.95, 0.76, 0.64), 0.3)
		"gio_la":   # giò gói lá chuối, buộc lạt
			for q in [Vector3(0, 0.042, 0.050), Vector3(0, 0.042, -0.040), Vector3(0, 0.114, 0.005)]:
				var lie := Transform3D(Basis(Vector3.BACK, -PI / 2.0), p + q + Vector3(-0.09, 0, 0))
				k.lathe([Vector2(0.0, 0.0), Vector2(0.042, 0.004), Vector2(0.042, 0.176), Vector2(0.0, 0.18)], [Color(0.30, 0.50, 0.24), Color(0.36, 0.58, 0.28), Color(0.45, 0.66, 0.35)], 8, lie, 0.35)
				for z in [0.05, 0.13]:
					k.lathe([Vector2(0.044, z - 0.005), Vector2(0.044, z + 0.005)], [Color(0.92, 0.85, 0.60)], 8, lie, 0.0)
		"xa_xiu":
			_plate(k, p, Vector2(0.25, 0.20))
			for i in 3:
				_box(k, p + Vector3(-0.072 + i * 0.072, 0.040, 0), Vector3(0.056, 0.050, 0.16), Color(0.72, 0.20, 0.15).lightened(0.05 * i), 0.4)
			_box(k, p + Vector3(-0.03, 0.088, -0.01), Vector3(0.056, 0.044, 0.15), Color(0.80, 0.27, 0.18), 0.4)
		"bo":       # hũ bơ trứng
			_jar(k, p, 0.036, 0.095, Color(0.97, 0.84, 0.42), Color(0.86, 0.30, 0.22))
		"thit_nguoi":
			_plate(k, p, Vector2(0.21, 0.20))
			for i in 5:
				k.add(Kit.cone(0.044, 0.044, 0.010, 10), Transform3D(Basis(Vector3.BACK, -0.5), p + Vector3(-0.066 + i * 0.032, 0.040, 0.03)), Color(0.93, 0.55, 0.50) if i % 2 == 0 else Color(0.97, 0.76, 0.70), 0.25)
			for i in 4:
				k.add(Kit.cone(0.038, 0.038, 0.010, 10), Transform3D(Basis(Vector3.BACK, -0.5), p + Vector3(-0.05 + i * 0.032, 0.040, -0.05)), Color(0.76, 0.28, 0.24), 0.25)
		"dua_leo":  # dưa leo + đồ chua
			_plate(k, p, Vector2(0.21, 0.20))
			for i in 5:
				k.add(Kit.cone(0.030, 0.030, 0.010, 8), Transform3D(Basis(Vector3.BACK, -0.6), p + Vector3(-0.07 + i * 0.024, 0.034, 0.045)), Color(0.45, 0.70, 0.36) if i % 2 == 0 else Color(0.78, 0.90, 0.62), 0.2)
			for i in 7:
				_box(k, p + Vector3(-0.055 + (i % 4) * 0.030, 0.026 + 0.013 * (i / 4), -0.045), Vector3(0.016, 0.014, 0.09), Color(0.95, 0.52, 0.18) if i % 2 == 0 else Color(0.97, 0.95, 0.88), 0.15, 0.25 * (i % 3 - 1))
		"trung":
			_box(k, p + Vector3(0, 0.016, 0), Vector3(0.24, 0.032, 0.16), Color(0.45, 0.62, 0.82), 0.4)
			for i in 6:
				k.add(Kit.sphere(0.034, 8, 4), Kit.at(p + Vector3(-0.076 + (i % 3) * 0.076, 0.052, -0.036 + (i / 3) * 0.072), Vector3(1, 1.25, 1)), Color(0.97, 0.90, 0.80), 0.3)
		"rau_thom":
			_box(k, p + Vector3(0, 0.022, 0), Vector3(0.16, 0.044, 0.15), Color(0.88, 0.80, 0.62), 0.4)
			for i in 9:
				k.add(Kit.sphere(0.034, 6, 3), Kit.at(p + Vector3(-0.05 + (i % 3) * 0.05, 0.062 + 0.012 * ((i * 7) % 3), -0.045 + (i / 3) * 0.045), Vector3(1, 0.8, 1)), [Color(0.33, 0.60, 0.28), Color(0.45, 0.70, 0.34), Color(0.27, 0.52, 0.26)][(i * 5) % 3], 0.2)
		"pate":
			for x in [-0.042, 0.042]:
				_jar(k, p + Vector3(x, 0, 0), 0.036, 0.11, Color(0.62, 0.38, 0.26), Color(0.93, 0.75, 0.32))
		"tuong":
			var c := [Color(0.80, 0.19, 0.12), Color(0.33, 0.18, 0.12)]
			for i in 2:
				k.lathe([Vector2(0.026, 0), Vector2(0.028, 0.10), Vector2(0.010, 0.13), Vector2(0.008, 0.16), Vector2(0, 0.162)], [c[i], c[i].lightened(0.1), c[i].lightened(0.25)], 8, Kit.at(p + Vector3(-0.035 + i * 0.07, 0, 0)), 0.35)


# ---------- đồ trên bàn ----------

## Nồi hấp hai tầng, đĩa bánh bao, nồi nước sốt, chồng giấy gói.
static func _counter() -> ArrayMesh:
	var k := Kit.new()
	var alu := Color(0.77, 0.79, 0.82)
	var pot := Transform3D(Basis.from_scale(Vector3.ONE * STEAMER_SIZE), Vector3(0.49, COUNTER, -0.04))
	k.lathe([Vector2(0.20, 0), Vector2(0.20, 0.07), Vector2(0.185, 0.075)], [IRON, IRON.lightened(0.15)], 16, pot, 0.7)
	for i in 2:
		var y := 0.075 + i * 0.13
		k.lathe([Vector2(0.186, y), Vector2(0.186, y + 0.112), Vector2(0.196, y + 0.114), Vector2(0.196, y + 0.130), Vector2(0.17, y + 0.130)], [alu, alu.darkened(0.12), alu.lightened(0.2)], 16, pot, 0.6)
		for x in [-1.0, 1.0]:
			_box(k, pot * Vector3(x * 0.212, y + 0.070, 0), Vector3(0.045, 0.022, 0.085) * STEAMER_SIZE, IRON, 0.4)
	k.lathe([Vector2(0.196, 0.335), Vector2(0.180, 0.372), Vector2(0.115, 0.408), Vector2(0.0, 0.420)], [alu, alu.lightened(0.12), alu.lightened(0.25)], 16, pot, 0.6)
	_box(k, pot * Vector3(0, 0.436, 0), Vector3(0.075, 0.030, 0.030) * STEAMER_SIZE, IRON, 0.4)
	# bánh bao
	var dish := Vector3(0.085 * S, COUNTER, 0.150 * S)
	_plate(k, dish, Vector2(0.21, 0.15))
	for q in [Vector3(-0.05, 0.012, 0.01), Vector3(0.05, 0.012, 0.01)]:
		k.lathe([Vector2(0.040, 0), Vector2(0.050, 0.022), Vector2(0.040, 0.050), Vector2(0.014, 0.066), Vector2(0.008, 0.076), Vector2(0, 0.078)], [Color(0.95, 0.92, 0.86), Color(0.98, 0.96, 0.91), Color(1, 0.98, 0.94), Color(0.92, 0.86, 0.76)], 10, Kit.at(dish + q), 0.35)
	# nồi sốt tráng men vàng
	var sauce := Vector3(0.185, COUNTER, -0.30)
	k.lathe([Vector2(0.070, 0), Vector2(0.078, 0.10), Vector2(0.084, 0.104), Vector2(0.050, 0.126), Vector2(0.0, 0.132)], [Color(0.93, 0.76, 0.32), Color(0.98, 0.90, 0.62)], 12, Kit.at(sauce), 0.5)
	k.add(Kit.sphere(0.016, 8, 4), Kit.at(sauce + Vector3(0, 0.142, 0)), IRON, 0.3)
	return k.build(false, true)


# ---------- khối nhỏ ----------

static func _box(k: RefCounted, pos: Vector3, size: Vector3, color: Color, outline := 0.4, turn := 0.0) -> void:
	var m := BoxMesh.new()
	m.size = size
	k.add(m, Transform3D(Basis(Vector3.UP, turn), pos), color, outline)


static func _plate(k: RefCounted, p: Vector3, size: Vector2) -> void:
	_box(k, p + Vector3(0, 0.006, 0), Vector3(size.x, 0.012, size.y), PLATE, 0.3)


static func _stack(k: RefCounted, p: Vector3, r: float, count: int, a: Color, b: Color) -> void:
	for i in count:
		k.lathe([Vector2(r, i * 0.026), Vector2(r, i * 0.026 + 0.022), Vector2(0, i * 0.026 + 0.022)], [a, b], 10, Kit.at(p), 0.25)


static func _jar(k: RefCounted, p: Vector3, r: float, h: float, body: Color, lid: Color) -> void:
	k.lathe([Vector2(r, 0), Vector2(r, h * 0.72), Vector2(r * 0.86, h * 0.78), Vector2(r * 0.95, h * 0.78), Vector2(r * 0.95, h), Vector2(0, h)], [body, body.lightened(0.2), lid.darkened(0.2), lid, lid.lightened(0.15)], 10, Kit.at(p), 0.35)


## Ổ bánh mì nằm dọc theo z, có hai đường rạch.
static func _loaf(k: RefCounted, p: Vector3, length: float, r: float, turn: float) -> void:
	var b := Basis(Vector3.UP, turn)
	k.add(Kit.sphere(0.5, 8, 6), Transform3D(b * Basis.from_scale(Vector3(r * 2.1, r * 1.8, length)), p), CRUST, 0.35)
	for z in [-0.18, 0.18]:
		_box(k, p + b * Vector3(0, r * 0.84, z * length), Vector3(r * 0.9, 0.006, r * 0.30), Color(0.98, 0.84, 0.55), 0.0, turn + 0.5)


# ---------- kính, chữ ----------

static func _glass(root: Node3D) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x0 := -0.356 * S
	var x1 := 0.012 * S
	var y0 := 0.376 * S
	var y1 := 0.644 * S
	var z := 0.191 * S    # mặt tủ của model hơi xéo: bên phải lùi vào
	var zr := 0.166 * S
	var pane := Color(0.80, 0.93, 0.97, 0.10)
	var shine := Color(1, 1, 1, 0.20)
	_quad(st, [Vector3(x0, y0, z), Vector3(x1, y0, zr), Vector3(x1, y1, zr), Vector3(x0, y1, z)], pane)
	_quad(st, [Vector3(x0, y0, 0.0), Vector3(x0, y0, z), Vector3(x0, y1, z), Vector3(x0, y1, 0.0)], pane)
	for q in [[0.10, 0.09], [0.24, 0.035]]:   # hai vệt sáng chéo
		var a := x0 + (x1 - x0) * float(q[0])
		var w: float = (x1 - x0) * float(q[1])
		var on := func(x: float, y: float) -> Vector3: return Vector3(x, y, lerpf(z, zr, (x - x0) / (x1 - x0)) + 0.002)
		_quad(st, [on.call(a, y0), on.call(a + w, y0), on.call(a + w + 0.25, y1), on.call(a + 0.25, y1)], shine)
	var mi := MeshInstance3D.new()
	mi.name = "Kinh"
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


static func _quad(st: SurfaceTool, p: Array, c: Color) -> void:
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_color(c)
		st.add_vertex(p[i])


## Chữ thật nằm trên bảng (không phải nhãn nổi). height = cỡ chữ theo mét.
static func _sign(root: Node3D, text: String, pos: Vector3, height: float, color: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 96
	l.pixel_size = height / 96.0
	l.outline_size = 10            # viền cùng màu cho nét đậm như sơn tay
	l.modulate = color
	l.outline_modulate = color
	l.position = pos
	l.shaded = false
	root.add_child(l)


static func _mesh(root: Node3D, label: String, mesh: ArrayMesh, height: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = mesh
	root.add_child(mi)
	Furniture.dress(mi, Color.WHITE, height)
	return mi


static func _load(path: String) -> Mesh:
	var src: Node3D = load(path).instantiate()
	var mesh: Mesh = (src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	src.free()
	return mesh
