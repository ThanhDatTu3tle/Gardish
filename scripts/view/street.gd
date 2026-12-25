extends Node3D
## Bối cảnh xe bánh mì (hạng 1): vỉa hè phố cũ. Luật: docs/03-LUAT-CHOI.md mục 4.2.
## Chỉ là hình: lõi mô phỏng không biết gì về phố. Dựng bằng code, chất liệu ở assets/textures/pho (vẽ bằng scripts/dev/bake_street.gd).
## Trục: z tăng ra phía đường. Từ trong ra: tường vôi cũ (WALL), vỉa hè bê tông, bó vỉa (CURB), lòng đường thấp hơn vỉa hè.
## Từ trái sang: bãi cỏ đậu xe máy | quán (SHOP_LEFT..SHOP_RIGHT) | khu đất trống có rào tôn.

const Furniture := preload("res://scripts/view/furniture.gd")
const Kit := preload("res://scripts/view/mesh_kit.gd")
const Npc := preload("res://scripts/view/npc.gd")
const Vehicles := preload("res://scripts/view/vehicles.gd")
const Canal := preload("res://scripts/view/canal.gd")
const Works := preload("res://scripts/view/works.gd")
const TEX := "res://assets/textures/pho/"
const TREE := "res://assets/models/street-tree.glb"

const WALL := -2.9            ## mặt tường phía quán
const WALL_H := 2.7
const CURB := 5.9             ## mép vỉa hè
const ROAD_Y := -0.24         ## mặt đường thấp hơn vỉa hè chừng này
const ROAD_END := 12.9
const SHOP_LEFT := -3.4
const SHOP_RIGHT := 7.4       ## quán hạng 1 dài 10,8 m; bàn xếp 2 cột (data/layouts.json, default@1)
const LOT_LEFT := -10.0       ## bãi xe: rộng 6,6 m, sâu 4,5 m
const LOT_FRONT := 1.6
const WASTE_RIGHT := 19.4
const WASTE_FRONT := 3.6      ## mặt trước rào tôn; vỉa hè trước rào là chỗ họp chợ sớm (market.gd)
const LEFT := -21.0           ## hết phố bên trái: mép con kênh (canal.gd)
const RIGHT := 34.0           ## hết phần có chi tiết bên phải; mặt đất và tường kéo dài thêm FAR
const FAR := 22.0
const RIDE_LEFT := -60.0      ## xe ra vào từ bờ kênh bên kia, chạy qua cầu sắt
const POLES := [-15.4, -3.7, 7.8, 19.4, 31.0]   ## cột điện sát lề đường
const POLE_Z := CURB - 0.30
const DRAINS := [-12.0, 3.4, 15.4]          ## miệng cống ở bó vỉa
const DRAIN_W := 1.5
const LAMP_POLE := 1                       ## đèn gắn trên cột điện thứ mấy (cột ngay trước quán)
const LAMP_AIM := Vector3(0.9, 0.3, 0.3)   ## điểm đèn chiếu tới: trước xe bánh mì
## Dây điện: [cao, lệch z so với cột, độ võng]. Treo cao, võng ít: ở góc nhìn mặc định dây nằm trên nóc tường, không cắt ngang quán
const WIRES := [[8.05, -0.42, 0.24], [7.75, 0.40, 0.30], [7.45, -0.42, 0.34], [7.15, 0.40, 0.22], [6.85, -0.30, 0.40]]
## Cây ven đường: [x, z, hướng nghiêng]. Đứng ngoài hai mép quán
const STREET_TREES := [[-7.0, 4.75, 1.0], [11.45, 5.0, -1.0]]
## Nhà cũ quanh quán. Dãy trước hai bên quay ra đường; "back" = ló tầng trên sau tường. sign + board = tiệm nhỏ
const HOUSES := [
	{"x": -12.3, "z": 1.5, "w": 4.4, "wall": Color(0.70, 0.78, 0.72), "door": Color(0.45, 0.33, 0.25), "floors": 2, "roof": "tile", "side": 1.0, "sign": "HỚT TÓC", "barber": true, "board": Color(0.24, 0.40, 0.50)},
	{"x": -16.7, "z": 1.5, "w": 4.2, "wall": Color(0.85, 0.77, 0.60), "door": TEAL, "floors": 1, "roof": "tile"},
	{"x": 21.9, "z": 1.5, "w": 4.6, "wall": Color(0.85, 0.80, 0.69), "door": TEAL, "floors": 2, "roof": "tile", "side": -1.0, "sign": "TẠP HÓA", "board": Color(0.62, 0.26, 0.20)},
	{"x": 26.3, "z": 1.5, "w": 4.0, "wall": Color(0.71, 0.78, 0.80), "door": Color(0.45, 0.33, 0.25), "floors": 1, "roof": "tile"},
	{"x": 30.5, "z": 1.5, "w": 4.2, "wall": Color(0.84, 0.74, 0.58), "door": TEAL, "floors": 2, "roof": "flat"},
	{"x": -7.6, "z": -11.5, "w": 4.6, "wall": Color(0.84, 0.75, 0.58), "door": TEAL, "floors": 2, "roof": "tile", "back": true},
	{"x": -1.6, "z": -10.6, "w": 5.0, "wall": Color(0.84, 0.81, 0.72), "door": TEAL, "floors": 2, "roof": "flat", "back": true},
	{"x": 3.9, "z": -11.0, "w": 5.2, "wall": Color(0.73, 0.79, 0.74), "door": Color(0.45, 0.33, 0.25), "floors": 2, "roof": "tile", "back": true},
	{"x": 9.4, "z": -10.6, "w": 4.4, "wall": Color(0.83, 0.71, 0.63), "door": TEAL, "floors": 3, "roof": "flat", "back": true},
	{"x": 14.8, "z": -11.4, "w": 5.0, "wall": Color(0.85, 0.79, 0.64), "door": TEAL, "floors": 2, "roof": "tile", "back": true},
]

const BRICK := Color(0.66, 0.34, 0.26)
const TEAL := Color(0.27, 0.48, 0.45)
const WOOD := Color(0.47, 0.33, 0.23)
const TILE_ROOF := Color(0.66, 0.39, 0.29)
const CONCRETE := Color(0.62, 0.60, 0.55)
const TRIM := Color(0.91, 0.88, 0.80)
const GLASS := Color(0.40, 0.48, 0.52)
const DARK := Color(0.24, 0.22, 0.23)
const LIME := Color(0.86, 0.70, 0.42)
const RUST := [Color(0.60, 0.37, 0.26), Color(0.52, 0.54, 0.54), Color(0.66, 0.45, 0.31), Color(0.42, 0.52, 0.56), Color(0.55, 0.34, 0.26)]
const LEAF := [Color(0.36, 0.53, 0.28), Color(0.44, 0.60, 0.32), Color(0.29, 0.45, 0.26)]
const FLOWER := [Color(0.83, 0.27, 0.50), Color(0.90, 0.42, 0.60), Color(0.74, 0.20, 0.45)]

const MAX_ON_ROAD := 3         ## xe có người lái khá nặng: tối đa chừng này chiếc trên cả đoạn đường (gồm phần qua cầu)

var moving := true
var _main: RefCounted          ## khối chính: có viền, có bóng
var _flat: RefCounted          ## chi tiết nhỏ (outline = 0): không viền, không bóng, đỡ một nửa tam giác
var _lot: RefCounted           ## xe đậu trong bãi: có bóng, không viền (ở xa, viền chỉ tốn tam giác)
var _panes: RefCounted         ## kính cửa sổ sáng đèn ban đêm
var _pane_mat: StandardMaterial3D
var _riders: Array = []        ## [{ node, dir, speed, wait, z }]
var _grounds: Array = []       ## các tấm nền trời mưa thì ướt
var _rng := RandomNumberGenerator.new()
var _lamp: SpotLight3D
var works: Node3D              ## công trường cuối phố (works.gd)
var _bulb: StandardMaterial3D


func _ready() -> void:
	_rng.seed = 7
	_ground()
	_main = Kit.new()
	_flat = Kit.new()
	_panes = Kit.new()
	_lot = Kit.new()
	_wall_top(_main)
	_greenery(_main)
	_curb(_main)
	_parking(_main)
	_wasteland(_main)
	_houses()
	for i in POLES.size():
		_pole(_main, Vector3(POLES[i], 0, POLE_Z), i == 1 or i == 2)
	_street_lamp(_main)
	var mi := MeshInstance3D.new()
	mi.name = "Pho"
	mi.mesh = _main.build(false, true)
	add_child(mi)
	Furniture.dress(mi, Color.WHITE, 3.0)
	_quiet("ChiTiet", _flat)
	_quiet("XeDau", _lot).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_pane_mat = StandardMaterial3D.new()
	_pane_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_quiet("KinhSang", _panes).material_override = _pane_mat
	var cord := Kit.new()   # dây điện: lưới riêng, không đổ bóng
	_wires(cord)
	_quiet("DayDien", cord)
	var canal := Canal.new()
	canal.name = "Kenh"
	canal.position.x = LEFT - Canal.EAST
	add_child(canal)
	works = Works.new()   # công trường tạm chắn cuối đoạn phố chợ
	works.name = "CongTruong"
	add_child(works)
	for i in 6:
		_add_rider(i)
	set_lamp(0.0)


## Đèn đường: 0 = tắt, 1 = sáng hẳn. Chỉ sáng quanh xe bánh mì; phần còn lại của quán để dành cho đèn người chơi mua.
func set_lamp(on: float) -> void:
	_lamp.visible = on > 0.01
	_lamp.light_energy = 9.0 * on
	_bulb.albedo_color = Color(0.80, 0.77, 0.68).lerp(Color(1.0, 0.90, 0.62), on)
	_pane_mat.albedo_color = GLASS.lerp(Color(0.98, 0.78, 0.44), on)
	if works.is_node_ready():
		works.set_lamp(on)


## Lớp nước phủ lên nền (weather_view.gd); null = khô.
func set_wet(layer: Material) -> void:
	for mi in _grounds:
		mi.material_override.next_pass = layer


## Lưới không viền, không đổ bóng.
func _quiet(label: String, k: RefCounted) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = k.build()
	mi.material_override = Furniture.toon(Color.WHITE, 3.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _process(delta: float) -> void:
	if not moving:
		return
	for r in _riders:
		if r.wait > 0.0:
			r.wait -= delta
			continue
		if not r.node.visible and (_on_road() >= MAX_ON_ROAD or _lane_busy(r)):
			continue
		var n: Node3D = r.node
		n.visible = true
		n.position.x += r.dir * r.speed * delta
		_pedal(r, delta)
		if n.position.x * r.dir > (RIGHT if r.dir > 0.0 else -RIDE_LEFT) + 1.0:
			_park(r, _rng.randf_range(4.0, 11.0))


## Xuất phát bây giờ thì có đuổi kịp xe cùng làn phía trước không (xe chạy xuyên nhau).
func _lane_busy(me: Dictionary) -> bool:
	var trip := RIGHT - RIDE_LEFT
	for r in _riders:
		if r == me or not r.node.visible or r.dir != me.dir or absf(r.z - me.z) >= 1.3:
			continue
		var gone: float = r.node.position.x - RIDE_LEFT if r.dir > 0.0 else RIGHT - r.node.position.x
		if gone < 7.0 or gone - 5.0 < (me.speed - r.speed) * (trip - gone) / r.speed:
			return true
	return false


func _on_road() -> int:
	var n := 0
	for r in _riders:
		n += int(r.node.visible)
	return n


# ---------- mặt đất, tường ----------

func _ground() -> void:
	_plane("ViaHe", Rect2(LEFT, WALL, RIGHT - LEFT + FAR, CURB - 0.2 - WALL), 0.0, "via-he", 5.0, Color.WHITE, Works.HOLE)
	_plane("BaiXe", Rect2(LOT_LEFT, WALL, SHOP_LEFT - LOT_LEFT, LOT_FRONT - WALL), 0.012, "bai-xe", 0.0)
	_plane("DatTrong", Rect2(SHOP_RIGHT, WALL, WASTE_RIGHT - SHOP_RIGHT, WASTE_FRONT - WALL), 0.012, "dat-hoang", 6.0)
	_plane("Duong", Rect2(LEFT, CURB - 0.1, RIGHT - LEFT + FAR, ROAD_END - CURB + 0.2), ROAD_Y, "duong", 8.0)
	_plane("ViaHeBenKia", Rect2(LEFT, ROAD_END + 0.1, RIGHT - LEFT + FAR, 14.0), 0.0, "via-he", 5.0)
	_plane("SauTuong", Rect2(LEFT, WALL - 60.0, RIGHT - LEFT + FAR, 60.0), -0.02, "", 1.0, Color(0.56, 0.64, 0.42))
	# mặt tường vôi
	var q := QuadMesh.new()
	q.size = Vector2(RIGHT - LEFT + FAR, WALL_H)
	var mi := _textured("Tuong", q, "tuong", Vector3(q.size.x / 12.0, 1.0, 1.0), Color.WHITE)
	mi.position = Vector3((LEFT + RIGHT + FAR) / 2.0, WALL_H / 2.0, WALL)


## hole = khoét một lỗ chữ nhật (toạ độ phố).
func _plane(label: String, r: Rect2, y: float, tex: String, tile: float, color := Color.WHITE, hole := Rect2()) -> void:
	var pm: Mesh = _holed(r, hole)
	if not hole.has_area():
		pm = PlaneMesh.new()
		pm.size = r.size
	var uv := Vector3.ONE if tile <= 0.0 else Vector3(r.size.x / tile, r.size.y / tile, 1.0)
	var mi := _textured(label, pm, tex, uv, color)
	mi.position = Vector3(r.get_center().x, y, r.get_center().y)
	_grounds.append(mi)


## Tấm phẳng có lỗ: lưới 3 x 3 ô bỏ ô giữa; gốc ở tâm và UV 0..1 y như PlaneMesh.
func _holed(r: Rect2, hole: Rect2) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var xs := [r.position.x, hole.position.x, hole.end.x, r.end.x]
	var zs := [r.position.y, hole.position.y, hole.end.y, r.end.y]
	for i in 3:
		for j in 3:
			if i == 1 and j == 1:
				continue
			for c in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var v := Vector2(xs[i + c[0]], zs[j + c[1]])
				st.set_uv((v - r.position) / r.size)
				st.add_vertex(Vector3(v.x - r.get_center().x, 0, v.y - r.get_center().y))
	return st.commit()


func _textured(label: String, mesh: Mesh, tex: String, uv: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	m.metallic_specular = 0.1
	if tex != "":
		m.albedo_texture = load(TEX + tex + ".png")
		m.uv1_scale = uv
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## Nóc tường lợp ngói, trụ tường, cỏ mọc ở chân tường.
func _wall_top(k: RefCounted) -> void:
	var mid := (LEFT + RIGHT + FAR) / 2.0
	var length := RIGHT - LEFT + FAR
	_box(k, Vector3(mid, WALL_H / 2.0, WALL - 0.17), Vector3(length, WALL_H, 0.3), LIME.darkened(0.1), 0.0)
	_box(k, Vector3(mid, WALL_H + 0.03, WALL - 0.15), Vector3(length, 0.12, 0.52), LIME.lightened(0.15), 0.6)
	for side in [-1.0, 1.0]:
		_box(k, Vector3(mid, WALL_H + 0.17, WALL - 0.15 + side * 0.15), Vector3(length, 0.07, 0.36), TILE_ROOF, 0.5, Basis(Vector3.RIGHT, side * 0.45))
	_box(k, Vector3(mid, WALL_H + 0.27, WALL - 0.15), Vector3(length, 0.09, 0.13), TILE_ROOF.darkened(0.15), 0.5)
	var x := -10.0
	while x < 19.4:   # sống ngói
		_box(k, Vector3(x, WALL_H + 0.20, WALL + 0.02), Vector3(0.12, 0.07, 0.36), TILE_ROOF.darkened(0.12), 0.0, Basis(Vector3.RIGHT, 0.45))
		x += 0.6
	for px in [-9.8, SHOP_LEFT, 2.0, SHOP_RIGHT, 13.4, 19.2]:
		_box(k, Vector3(px, WALL_H / 2.0 + 0.05, WALL + 0.02), Vector3(0.42, WALL_H + 0.1, 0.16), LIME.darkened(0.03), 0.6)
		_box(k, Vector3(px, 0.18, WALL + 0.05), Vector3(0.52, 0.36, 0.2), CONCRETE, 0.4)
	for i in 34:
		_tuft(k, Vector3(_rng.randf_range(-3.0, 19.0), 0, WALL + _rng.randf_range(0.08, 0.22)), _rng.randf_range(0.6, 1.1))


# ---------- cây, hoa ----------

func _greenery(k: RefCounted) -> void:
	for t in [[-5.0, 0.95], [1.2, 0.95], [6.6, 1.0], [12.0, 1.1], [18.0, 1.0]]:
		_crown(k, Vector3(t[0], 0, WALL - 2.6), t[1])
	# hàng cây xa: khối tròn nhạt dần
	for i in 10:
		var far := Vector3(LEFT + 2.0 + i * 6.2, 1.2, WALL - 17.0 - 2.0 * (i % 2))
		_flat.add(Kit.sphere(3.4, 7, 3), Kit.at(far, Vector3(1.1, 0.95 + 0.2 * (i % 3), 0.8)), LEAF[i % 3].lerp(Color(0.72, 0.82, 0.80), 0.42), 0.0)
	# giàn hoa giấy vắt qua nóc tường
	for b in [[1.9, 1.4], [6.0, 1.1], [-6.6, 1.1], [12.6, 1.2]]:
		_bougainvillea(k, b[0], b[1])
	for t in STREET_TREES:
		_street_tree(k, Vector3(t[0], 0, t[1]), t[2])


## Cây cổ thụ ven đường (street-tree.glb): kéo thân cao lên cho tán bắt đầu từ khoảng 6 m, không che quán. Gốc quét vôi trắng, có số cây.
func _street_tree(k: RefCounted, at: Vector3, lean: float) -> void:
	var bark := Color(0.52, 0.42, 0.33)
	var lime := Color(0.90, 0.89, 0.84)
	_box(k, at + Vector3(0, 0.02, 0), Vector3(1.45, 0.06, 1.25), Color(0.50, 0.40, 0.31), 0.5)   # ô đất
	var mesh: Mesh = Vehicles.load_mesh(TREE)
	var turn := Basis(Vector3.UP, 0.4 if lean > 0.0 else 2.6)
	var trunk := Transform3D(turn.scaled(Vector3(5.8, 11.6, 5.8)), at)
	var base: int = k.indices.size()
	k.add_model(mesh, trunk, func(part: AABB, _t: int, mid: Vector3, _n: Vector3) -> Color:
		if part.position.y > 0.3 or part.size.y < 0.05:
			return Color(0, 0, 0, -1)
		return Color(lime, 0.8) if mid.y < 0.105 else Color(bark, 0.8), [Plane(Vector3.UP, 0.105)])
	var number := _bark_at(k, base, at, 1.75)
	var from: int = k.verts.size()
	k.add_model(mesh, Transform3D(turn.scaled(Vector3(7.6, 7.4, 7.6)), at + Vector3(0, 5.9 - 0.495 * 7.4, 0)), func(part: AABB, _t: int, _m: Vector3, _n: Vector3) -> Color:
		return Color(LEAF[1], 1.4) if part.position.y > 0.3 else Color(0, 0, 0, -1))
	_leafy(k, from, at.y + 5.9, 3.8)
	_sign(str(230 + int(absf(at.x))), number + Vector3(0, 0, 0.012), 0.20, Color(0.93, 0.76, 0.25))


## Điểm giữa mặt thân cây phía đường, ở độ cao `h` (thân cong nên phải dò): chỗ sơn số.
func _bark_at(k: RefCounted, from: int, at: Vector3, h: float) -> Vector3:
	var hits: Array = []
	for s in 31:
		var eye := at + Vector3(-0.9 + s * 0.06, h, 3.0)
		var best := -INF
		for i in range(from, k.indices.size(), 3):
			var p = Geometry3D.ray_intersects_triangle(eye, Vector3.FORWARD, k.verts[k.indices[i]], k.verts[k.indices[i + 1]], k.verts[k.indices[i + 2]])
			if p != null:
				best = maxf(best, (p as Vector3).z)
		if best > -INF:
			hits.append(Vector3(eye.x, eye.y, best))
	return hits[hits.size() / 2] if not hits.is_empty() else at + Vector3(0, h, 0.35)


## Tô tán lá: đậm ở dưới và kẽ, sáng dần lên ngọn; rải lá nhọn sáng màu trên mặt tán.
func _leafy(k: RefCounted, from: int, bottom: float, height: float, leaves := true) -> void:
	var low := Color(0.27, 0.43, 0.25).srgb_to_linear()
	var high := Color(0.55, 0.68, 0.34).srgb_to_linear()
	for i in range(from, k.verts.size()):
		var up: float = k.normals[i].y * 0.5 + 0.5
		var t := clampf(0.55 * (k.verts[i].y - bottom) / height + 0.5 * up - 0.05, 0.0, 1.0)
		var c := low.lerp(high, t)
		c.a = k.colors[i].a
		k.colors[i] = c
	if not leaves:
		return
	for i in range(from, k.verts.size(), 8):
		var n: Vector3 = k.normals[i]
		if n.y < -0.2:
			continue
		var s := _rng.randf_range(0.16, 0.26)
		var lie := Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, _rng.randf_range(0.0, TAU))
		var c := Color(0.62, 0.74, 0.38) if i % 2 == 0 else Color(0.33, 0.50, 0.28)
		_face(_flat, Transform3D(lie, k.verts[i] + n * 0.03), [Vector3(-s, 0, 0), Vector3(0, 0.05, s * 0.42), Vector3(s, 0, 0), Vector3(0, 0.05, -s * 0.42)], Vector3(0, -1, 0), c, 0.0)


## Cành thuôn từ a tới b.
func _limb(k: RefCounted, a: Vector3, b: Vector3, r0: float, r1: float, color: Color, outline := 0.8) -> void:
	var d := b - a
	var m := CylinderMesh.new()   # ống hở hai đầu, ít mặt nhất có thể
	m.top_radius = r1
	m.bottom_radius = r0
	m.height = d.length()
	m.radial_segments = 6 if r0 > 0.013 else 4
	m.rings = 0
	m.cap_top = false
	m.cap_bottom = false
	k.add(m, Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), (a + b) / 2.0), color, outline)


## Cây mọc trong vườn sau tường: chỉ thấy thân trên và tán.
func _crown(k: RefCounted, at: Vector3, s: float) -> void:
	k.lathe([Vector2(0.17, 0.0), Vector2(0.12, 3.2)], [WOOD], 6, Kit.at(at, Vector3.ONE * s), 0.4)
	var tufts := [[0, 3.9, 0, 1.25], [1.05, 3.5, 0.3, 0.9], [-1.0, 3.6, 0.3, 0.95], [0.1, 3.35, 0.95, 0.85], [0.25, 4.7, 0.0, 0.85]]
	var from: int = k.verts.size()
	for i in tufts.size():
		var t: Array = tufts[i]
		k.add(Kit.sphere(t[3], 7, 3), Transform3D(Basis(Vector3.UP, i * 0.7 + at.x) * Basis.from_scale(Vector3(s, s * 0.8, s)), at + Vector3(t[0], t[1], t[2]) * s), LEAF[(i + int(absf(at.x))) % 3], 1.4)
	_leafy(k, from, 2.6 * s, 3.2 * s, false)


## Hoa giấy: chùm lá trên nóc, vài nhánh rủ xuống mặt tường, chấm hoa hồng tím.
func _bougainvillea(k: RefCounted, x: float, s: float) -> void:
	var clumps := [[0, 0.35, 0, 0.55], [0.6, 0.28, 0.05, 0.42], [-0.62, 0.30, 0.02, 0.45], [0.15, -0.05, 0.22, 0.34], [-0.45, -0.20, 0.20, 0.28], [0.62, -0.18, 0.20, 0.26], [-0.40, -0.55, 0.16, 0.19], [0.18, -0.42, 0.18, 0.21]]
	for i in clumps.size():
		var c: Array = clumps[i]
		var at := Vector3(x + c[0] * s, WALL_H + c[1] * s, WALL + c[2])
		var r: float = c[3] * s
		k.add(Kit.sphere(r, 7, 3), Transform3D(Basis(Vector3.UP, i * 1.3) * Basis.from_scale(Vector3(1.0, 0.85, 0.7)), at), LEAF[i % 3], 0.9)
		for f in int(4 + r * 12.0):
			var a := _rng.randf_range(-1.3, 1.3)
			var e := _rng.randf_range(-0.5, 1.2)
			var d := Vector3(sin(a) * cos(e), sin(e) * 0.85, cos(a) * cos(e) * 0.7)
			var size := _rng.randf_range(0.07, 0.11)
			var out := Basis(Quaternion(Vector3.UP, d.normalized())) * Basis(Vector3.UP, a * 3.0)
			var petal := [Vector3(size, 0, 0), Vector3(0, 0, size), Vector3(-size, 0, 0), Vector3(0, 0, -size)]
			var tone: Color = FLOWER[_rng.randi() % 3]
			for q in 4:   # bông hoa = chóp bốn mặt chĩa ra ngoài
				_face(_flat, Transform3D(out, at + d * r * 0.97), [petal[q], petal[(q + 1) % 4], Vector3(0, size * 0.9, 0)], Vector3(0, -0.01, 0), tone.lightened(0.10 * (q % 2)), 0.0)


## Bụi cỏ dại: vài lá nhọn.
func _tuft(_k: RefCounted, at: Vector3, s: float) -> void:
	for i in 3:
		var turn := Basis(Vector3.UP, _rng.randf_range(0, TAU)) * Basis(Vector3.RIGHT, 0.35)
		var xf := Transform3D(turn * Basis.from_scale(Vector3.ONE * s), at)
		var foot := [Vector3(-0.045, 0, -0.026), Vector3(0.045, 0, -0.026), Vector3(0, 0, 0.052)]
		for e in 3:   # lá nhọn ba mặt
			_face(_flat, xf, [foot[e], foot[(e + 1) % 3], Vector3(0, 0.26, 0)], Vector3(0, 0.05, 0), LEAF[i], 0.0)


# ---------- bó vỉa, cống, đường ----------

func _curb(k: RefCounted) -> void:
	var from := LEFT
	for d in DRAINS + [RIGHT + DRAIN_W / 2.0]:   # đá bó vỉa từng khúc, chừa đúng chỗ miệng cống
		var to: float = d - DRAIN_W / 2.0 - 0.08
		var n := int(round((to - from) / 1.18))
		for i in n:
			var w := (to - from) / n
			_box(k, Vector3(from + (i + 0.5) * w, -0.10, CURB - 0.08), Vector3(w - 0.03, 0.27, 0.30), CONCRETE.lightened(0.10 + 0.05 * (i % 3)), 0.5)
		from = d + DRAIN_W / 2.0 + 0.08
	for d in DRAINS:
		_drain(k, d)
	_box(k, Vector3((LEFT + RIGHT) / 2.0, -0.13, CURB - 0.215), Vector3(RIGHT - LEFT, 0.22, 0.03), CONCRETE.darkened(0.35), 0.0)   # lót sau khe bó vỉa
	_box(k, Vector3((LEFT + RIGHT) / 2.0, ROAD_Y + 0.006, CURB + 0.24), Vector3(RIGHT - LEFT, 0.012, 0.34), Color(0.38, 0.38, 0.385), 0.0)   # rãnh nước sát lề
	_box(k, Vector3((LEFT + RIGHT) / 2.0, -0.10, ROAD_END + 0.05), Vector3(RIGHT - LEFT, 0.27, 0.30), CONCRETE, 0.4)
	for z in [CURB - 0.08, ROAD_END + 0.05]:   # bó vỉa phần xa bên phải
		_box(k, Vector3(RIGHT + FAR / 2.0, -0.10, z), Vector3(FAR, 0.27, 0.36), CONCRETE.lightened(0.10), 0.0)
	var x := LEFT
	while x < RIGHT:   # vạch giữa đường
		_box(k, Vector3(x, ROAD_Y + 0.006, (CURB + ROAD_END) / 2.0), Vector3(1.6, 0.012, 0.12), Color(0.80, 0.77, 0.68), 0.0)
		x += 3.6


## Miệng cống ở bó vỉa: hốc tối, hai má xi măng, tấm đan bê tông đậy phía trên, song sắt.
func _drain(k: RefCounted, x: float) -> void:
	_box(k, Vector3(x, -0.13, CURB - 0.24), Vector3(DRAIN_W, 0.24, 0.10), Color(0.12, 0.11, 0.12), 0.0)
	_box(k, Vector3(x, ROAD_Y + 0.008, CURB - 0.06), Vector3(DRAIN_W, 0.014, 0.36), Color(0.16, 0.15, 0.16), 0.0)
	for side in [-1.0, 1.0]:
		_box(k, Vector3(x + side * (DRAIN_W / 2.0 + 0.02), -0.10, CURB - 0.08), Vector3(0.16, 0.28, 0.32), CONCRETE.darkened(0.1), 0.5)
	_box(k, Vector3(x - 0.37, 0.025, CURB - 0.42), Vector3(0.80, 0.09, 1.0), CONCRETE.lightened(0.12), 0.7)
	_box(k, Vector3(x + 0.45, 0.035, CURB - 0.44), Vector3(0.78, 0.09, 1.0), CONCRETE.lightened(0.04), 0.7, Basis(Vector3.UP, 0.035) * Basis(Vector3.BACK, 0.025))
	for i in 7:
		_box(k, Vector3(x - 0.6 + i * 0.2, -0.13, CURB - 0.03), Vector3(0.035, 0.2, 0.035), Color(0.36, 0.28, 0.24), 0.0)


# ---------- bãi xe bên trái ----------

func _parking(k: RefCounted) -> void:
	for b in [[-4.7, Color(0.22, 0.24, 0.25), 0.10], [-5.5, Color(0.24, 0.42, 0.35), -0.05]]:
		Vehicles.bicycle(_lot, Transform3D(Basis(Vector3.UP, b[2]) * Basis(Vector3.BACK, 0.10), Vector3(b[0], 0, -1.0)), b[1], _flat)
	Vehicles.cub(_lot, Transform3D(Basis(Vector3.UP, 0.06), Vector3(-6.6, 0, -1.0)), Color(0.55, 0.22, 0.18), _flat)
	Vehicles.vespa(_lot, Transform3D(Basis(Vector3.UP, -0.05), Vector3(-7.9, 0, -1.0)), Color(0.55, 0.72, 0.66), _flat)
	var spot := Transform3D(Basis(Vector3.UP, PI / 2.0 + 0.03), Vector3(-12.6, 0, 4.2))
	Vehicles.car(_lot, spot, Color(0.17, 0.30, 0.52), _flat)
	_taxi_sign(self, spot)
	# bảng gỗ
	var at := Vector3(-4.15, 0, LOT_FRONT - 0.3)
	for side in [-0.38, 0.38]:
		_box(k, at + Vector3(side, 0.55, 0), Vector3(0.08, 1.1, 0.08), WOOD, 0.5)
	_box(k, at + Vector3(0, 0.95, 0.05), Vector3(1.05, 0.44, 0.06), WOOD.lightened(0.25), 0.7)
	_sign("GIỮ XE", at + Vector3(0, 0.95, 0.09), 0.25, Color(0.97, 0.94, 0.86))
	# gờ đá thấp ngăn cỏ với vỉa hè, chừa lối dắt xe
	for r in [[LOT_LEFT, -6.6], [-4.9, SHOP_LEFT]]:
		_box(k, Vector3((r[0] + r[1]) / 2.0, 0.05, LOT_FRONT), Vector3(r[1] - r[0], 0.12, 0.14), CONCRETE.lightened(0.08), 0.4)
	_box(k, Vector3(SHOP_LEFT, 0.05, (WALL + LOT_FRONT) / 2.0), Vector3(0.14, 0.12, LOT_FRONT - WALL), CONCRETE.lightened(0.08), 0.4)
	for i in 26:
		var p := Vector3(_rng.randf_range(LOT_LEFT + 0.3, SHOP_LEFT - 0.3), 0, _rng.randf_range(WALL + 0.3, LOT_FRONT - 0.2))
		if absf(p.x + 6.5) > 2.2 or absf(p.z + 1.0) > 1.0:
			_tuft(k, p, _rng.randf_range(0.5, 0.95))


# ---------- đất trống bên phải ----------

func _wasteland(k: RefCounted) -> void:
	_fence(k, Vector3(SHOP_RIGHT, 0, WASTE_FRONT), Vector3(WASTE_RIGHT, 0, WASTE_FRONT), 3)
	_fence(k, Vector3(SHOP_RIGHT, 0, WALL + 0.15), Vector3(SHOP_RIGHT, 0, WASTE_FRONT), -1)
	var at := Vector3(15.4, 1.05, WASTE_FRONT + 0.10)
	_box(k, at, Vector3(1.75, 0.62, 0.06), WOOD.lightened(0.32), 0.7, Basis(Vector3.BACK, -0.05))
	_sign("ĐẤT TRỐNG", at + Vector3(0, 0, 0.05), 0.27, Color(0.36, 0.22, 0.16), -0.05)
	# xà bần, thùng phi, lốp xe, ván gỗ
	for heap in [Vector3(10.0, 0, -0.8), Vector3(16.6, 0, 1.2)]:
		k.add(Kit.sphere(0.9, 8, 4), Kit.at(heap, Vector3(1.2, 0.42, 0.9)), Color(0.60, 0.52, 0.43), 0.8)
		for i in 9:
			var a := _rng.randf_range(0, TAU)
			var r := _rng.randf_range(0.2, 1.3)
			var h := maxf(0.05, 0.36 * (1.0 - r / 1.1))
			_box(k, heap + Vector3(cos(a) * r, h, sin(a) * r * 0.8), Vector3(0.24, 0.10, 0.13), [BRICK, CONCRETE, BRICK.lightened(0.1)][i % 3], 0.5, Basis(Vector3(0.3, 1, 0.2).normalized(), a * 2.0))
	for d in [[Vector3(12.6, 0, -1.7), RUST[3]], [Vector3(13.3, 0, -1.9), RUST[0]]]:
		k.lathe([Vector2(0.28, 0), Vector2(0.28, 0.28), Vector2(0.30, 0.30), Vector2(0.28, 0.32), Vector2(0.28, 0.58), Vector2(0.30, 0.60), Vector2(0.28, 0.62), Vector2(0.28, 0.86), Vector2(0, 0.84)], [d[1], d[1].darkened(0.15), d[1].darkened(0.15), d[1], d[1].darkened(0.15), d[1].darkened(0.15), d[1], d[1].darkened(0.3)], 10, Kit.at(d[0]), 0.7)
	for i in 2:
		_tire(k, Vector3(8.8, 0.10 + 0.19 * i, 1.9), 0.0)
	_tire(k, Vector3(14.6, 0.10, 0.2), 0.0)
	for i in 4:
		_box(k, Vector3(12.4, 0.06 + 0.07 * i, 2.3 + 0.05 * i), Vector3(2.2, 0.05, 0.22), WOOD.lightened(0.12 + 0.05 * (i % 2)), 0.5, Basis(Vector3.UP, 0.25 * i - 0.3))
	for i in 46:
		_tuft(k, Vector3(_rng.randf_range(SHOP_RIGHT + 0.4, WASTE_RIGHT - 0.5), 0, _rng.randf_range(WALL + 0.4, WASTE_FRONT - 0.3)), _rng.randf_range(0.8, 1.7))


func _tire(k: RefCounted, at: Vector3, tilt: float) -> void:
	var c := Color(0.23, 0.22, 0.23)
	k.lathe([Vector2(0.17, -0.09), Vector2(0.30, -0.09), Vector2(0.33, 0.0), Vector2(0.30, 0.09), Vector2(0.17, 0.09), Vector2(0.17, -0.09)], [c.darkened(0.3), c, c, c.lightened(0.08), c.darkened(0.4)], 12, Transform3D(Basis(Vector3.RIGHT, tilt), at), 0.6)


## Rào tôn cũ: từng tấm cao thấp, nghiêng nhẹ, cột gỗ. gap = tấm bị mất (nhìn lọt vào trong).
func _fence(k: RefCounted, from: Vector3, to: Vector3, gap: int) -> void:
	var length := from.distance_to(to)
	var n := int(round(length / 0.92))
	var w := length / n
	var turn := Basis(Vector3.UP, -atan2(to.z - from.z, to.x - from.x))
	for i in n:
		var c := from.lerp(to, (i + 0.5) / n)
		if i % 2 == 0:
			_box(k, from.lerp(to, float(i) / n) + turn * Vector3(0, 0.90, -0.07), Vector3(0.10, 1.8, 0.10), WOOD, 0.6, turn)
		if i == gap:
			_box(k, c + Vector3(0, 0.5, 0), Vector3(w, 0.14, 0.05), WOOD.lightened(0.15), 0.5, turn * Basis(Vector3.BACK, 0.12))
			continue
		var h := _rng.randf_range(1.45, 1.72)
		var tilt := turn * Basis(Vector3.BACK, _rng.randf_range(-0.03, 0.03))
		var color: Color = RUST[_rng.randi() % RUST.size()]
		_box(k, c + Vector3(0, h / 2.0, 0), Vector3(w + 0.03, h, 0.035), color, 0.7, tilt)
		for r in 4:   # sóng tôn, chỉ mặt quay ra ngoài
			_box(k, c + tilt * Vector3((r - 1.5) * w / 4.2, 0, 0.022) + Vector3(0, h / 2.0, 0), Vector3(w * 0.075, h - 0.04, 0.02), color.lightened(0.16), 0.0, tilt)
	_box(k, to + turn * Vector3(0, 0.90, -0.07), Vector3(0.10, 1.8, 0.10), WOOD, 0.6, turn)


# ---------- nhà cũ quanh quán ----------

func _houses() -> void:
	var k := Kit.new()   # thân nhà: lưới riêng để phủ lớp vôi cũ
	for i in HOUSES.size():
		_house(k, HOUSES[i], i)
	var mi := MeshInstance3D.new()
	mi.name = "Nha"
	mi.mesh = k.build(false, true, func(p: Vector3, _c: Color) -> Vector2: return Vector2((p.x + p.z) / 6.0, -p.y / 6.0), false)
	add_child(mi)
	Furniture.dress(mi, Color.WHITE, 3.0)
	var m: ShaderMaterial = mi.material_override.duplicate()
	m.set_shader_parameter("paint_tex", load(TEX + "nha.png"))
	mi.material_override = m


## Nhà ống thập niên 90: tường vôi phai, cửa chớp gỗ, mái ngói hoặc sân thượng, mái hiên tôn, cột ăng-ten.
## "back" = nhà sau tường, chỉ làm phần trên vì phần dưới bị tường che.
func _house(k: RefCounted, h: Dictionary, index: int) -> void:
	var w: float = h.w
	var z: float = h.z
	var x: float = h.x
	var wall: Color = h.wall
	var door: Color = h.door
	var floors: int = h.floors
	var top := 3.2 + 2.8 * (floors - 1)
	var back: bool = h.get("back", false)
	var depth := 6.5
	_box(k, Vector3(x, top / 2.0, z - depth / 2.0), Vector3(w, top, depth), wall, 0.9)
	if not back:
		for side in [-1.0, 1.0]:
			_box(k, Vector3(x + side * (w / 2.0 - 0.13), top / 2.0, z + 0.03), Vector3(0.26, top, 0.10), wall.lightened(0.2), 0.3)
		_box(k, Vector3(x, 0.25, z + 0.04), Vector3(w, 0.5, 0.08), wall.darkened(0.28), 0.0)
		if h.has("sign"):
			_shop_front(x, z, w, h)
		else:
			_shutter(_main, Vector3(x - w * 0.12, 0, z), w * 0.42, 2.4, door)
			_window(_main, Vector3(x + w * 0.30, 1.0, z), 0.70, 1.10, door, true)
			_tin_awning(Vector3(x - w * 0.12, 2.72, z), w * 0.55)
	for f in range(1, floors):
		var y := 3.2 + 2.8 * (f - 1)
		_box(k, Vector3(x, y, z + 0.06), Vector3(w, 0.16, 0.22), TRIM, 0.5)
		if f == 1 and not back:   # ban công
			_shutter(_main, Vector3(x, y + 0.08, z), 1.25, 2.05, door)
			_box(k, Vector3(x, y + 0.02, z + 0.42), Vector3(w - 0.7, 0.14, 0.84), wall.lightened(0.1), 0.6)
			_box(_main, Vector3(x, y + 0.86, z + 0.80), Vector3(w - 0.7, 0.08, 0.09), TRIM, 0.3)
			for i in 8:   # lan can con tiện xi măng
				_box(_main, Vector3(x + (i - 3.5) * (w - 0.86) / 7.0, y + 0.46, z + 0.80), Vector3(0.10, 0.74, 0.07), TRIM.darkened(0.06), 0.0)
			var pot := Vector3(x + (0.5 if index % 2 == 0 else -0.5) * (w - 1.3), y, z + 0.52)
			_box(_main, pot + Vector3(0, 0.20, 0), Vector3(0.24, 0.22, 0.24), BRICK, 0.4)
			_main.add(Kit.sphere(0.24, 6, 3), Kit.at(pot + Vector3(0, 0.50, 0)), LEAF[index % 3], 0.7)
		else:
			for side in [-1.0, 1.0]:
				_window(_main, Vector3(x + side * w * 0.23, y + 0.8, z), 0.80, 1.20, door, (f + index + int(side)) % 3 == 0)
	if h.has("side"):   # vách hông nhìn thấy từ quán
		_house_side(x + h.side * w / 2.0, h.side, z, top, door, depth)
	if h.roof == "tile":
		var body := Transform3D(Basis(), Vector3(x, 0, z - depth / 2.0))
		_prism(k, body, [Vector2(-depth / 2.0 - 0.3, top - 0.05), Vector2(0, top + 1.6), Vector2(depth / 2.0 + 0.45, top - 0.05)], w + 0.3, TILE_ROOF.darkened(0.05 * (index % 3)), 1.0)
		var n := int(w / 0.55)
		var slope := Vector3(0, -1.65, depth / 2.0 + 0.45)
		for i in n:   # hàng ngói dọc mái
			_box(_main, body * (Vector3((i - (n - 1) / 2.0) * 0.55, top + 1.62, 0) + slope * 0.5), Vector3(0.11, 0.05, slope.length() - 0.05), TILE_ROOF.darkened(0.16), 0.0, Basis(Vector3.RIGHT, atan2(1.65, slope.z)))
	else:
		_box(k, Vector3(x, top + 0.28, z - 0.06), Vector3(w, 0.56, 0.16), wall.lightened(0.1), 0.6)
		_box(k, Vector3(x, top + 0.60, z), Vector3(w + 0.06, 0.09, 0.30), TRIM, 0.4)
	if index % 2 == 0:
		_antenna(Vector3(x + w * 0.25, top + (0.9 if h.roof == "tile" else 0.0), z - 1.8))


func _house_side(sx: float, side: float, z: float, top: float, door: Color, depth: float) -> void:
	for c in [[-1.6, 4.2], [-4.2, 4.2], [-1.6, 1.2]]:
		if c[1] + 1.2 > top:
			continue
		_box(_main, Vector3(sx, c[1] + 0.5, z + c[0]), Vector3(0.10, 1.14, 0.94), TRIM, 0.4)
		_box(_main, Vector3(sx + side * 0.05, c[1] + 0.5, z + c[0]), Vector3(0.04, 1.0, 0.80), door, 0.0)
		for i in 4:
			_box(_main, Vector3(sx + side * 0.075, c[1] + 0.16 + i * 0.23, z + c[0]), Vector3(0.02, 0.07, 0.68), door.darkened(0.22), 0.0)
	_box(_main, Vector3(sx, 3.2, z - depth / 2.0), Vector3(0.10, 0.14, depth), TRIM, 0.3)
	_box(_main, Vector3(sx + side * 0.06, top / 2.0, z - 0.3), Vector3(0.09, top, 0.09), CONCRETE.lightened(0.1), 0.4)


## Tiệm nhỏ: cửa ván gỗ mở, lòng tiệm tối, kệ hàng, bảng hiệu sơn tay, mái hiên tôn.
func _shop_front(x: float, z: float, w: float, h: Dictionary) -> void:
	var inner := w - 1.3
	_box(_main, Vector3(x, 1.2, z + 0.03), Vector3(inner, 2.4, 0.06), Color(0.33, 0.27, 0.24), 0.3)
	for side in [-1.0, 1.0]:   # tấm ván cửa dựng hai bên
		for i in 2:
			_box(_main, Vector3(x + side * (inner / 2.0 + 0.02 + i * 0.17), 1.15, z + 0.10), Vector3(0.15, 2.3, 0.07), WOOD.lightened(0.10 + 0.07 * i), 0.3)
	if h.get("barber", false):   # tiệm hớt tóc: gương dài, kệ, ghế đỏ
		_box(_main, Vector3(x, 1.55, z + 0.08), Vector3(inner - 0.5, 0.80, 0.04), TRIM, 0.3)
		_box(_main, Vector3(x, 1.55, z + 0.105), Vector3(inner - 0.62, 0.68, 0.02), Color(0.66, 0.76, 0.78), 0.0)
		_box(_main, Vector3(x, 1.02, z + 0.16), Vector3(inner - 0.4, 0.05, 0.24), WOOD, 0.3)
		for c in [-0.6, 0.6]:
			_box(_main, Vector3(x + c, 0.25, z + 0.62), Vector3(0.10, 0.5, 0.10), Color(0.62, 0.64, 0.64), 0.4)
			_box(_main, Vector3(x + c, 0.55, z + 0.62), Vector3(0.52, 0.12, 0.50), Color(0.66, 0.24, 0.19), 0.5)
			_box(_main, Vector3(x + c, 0.90, z + 0.86), Vector3(0.50, 0.62, 0.10), Color(0.66, 0.24, 0.19), 0.5)
	else:
		for s in 2:
			_box(_main, Vector3(x, 0.75 + s * 0.65, z + 0.13), Vector3(inner - 0.4, 0.05, 0.18), WOOD, 0.0)
			for i in 6:
				_box(_main, Vector3(x + (i - 2.5) * (inner - 0.6) / 6.0, 0.93 + s * 0.65, z + 0.13), Vector3(0.24, 0.26 + 0.05 * ((i + s) % 2), 0.14), [BRICK, LIME, TEAL, TRIM, RUST[3]][(i * 2 + s) % 5], 0.0)
	_tin_awning(Vector3(x, 2.55, z), w - 0.5)
	# bảng hiệu sơn tay treo ở mặt trước ban công
	_box(_main, Vector3(x, 3.42, z + 0.93), Vector3(w - 1.3, 0.56, 0.07), h.board, 0.6)
	_sign(h.sign, Vector3(x, 3.42, z + 0.975), 0.38, Color(0.95, 0.91, 0.78))


## Mái hiên tôn gỉ chống hai thanh.
func _tin_awning(at: Vector3, w: float) -> void:
	var tilt := Basis(Vector3.RIGHT, 0.30)
	var color: Color = RUST[int(absf(at.x)) % RUST.size()]
	_box(_main, at + Vector3(0, -0.14, 0.50), Vector3(w, 0.04, 1.05), color, 0.6, tilt)
	for i in int(w / 0.3):
		_box(_main, at + Vector3((i + 0.5) * 0.3 - w / 2.0, -0.115, 0.50), Vector3(0.09, 0.03, 1.05), color.lightened(0.14), 0.0, tilt)


## Ăng-ten xương cá trên nóc, đặc trưng thập niên 90.
func _antenna(at: Vector3) -> void:
	var c := Color(0.50, 0.50, 0.50)
	_box(_main, at + Vector3(0, 1.0, 0), Vector3(0.05, 2.0, 0.05), c, 0.4)
	_box(_main, at + Vector3(0, 1.95, 0), Vector3(1.1, 0.04, 0.04), c, 0.0)
	for i in 5:
		_box(_main, at + Vector3((i - 2) * 0.24, 1.95, 0), Vector3(0.03, 0.03, 0.75 - 0.10 * i), c, 0.0)


## Cửa hai cánh chớp.
func _shutter(k: RefCounted, at: Vector3, w: float, h: float, color: Color) -> void:
	_box(k, at + Vector3(0, h / 2.0, 0.03), Vector3(w + 0.2, h + 0.14, 0.1), TRIM, 0.4)
	for side in [-1.0, 1.0]:
		var c := at + Vector3(side * w / 4.0, h / 2.0, 0.09)
		_box(k, c, Vector3(w / 2.0 - 0.04, h - 0.04, 0.05), color, 0.0)
		for i in 4:
			_box(k, c + Vector3(0, (i - 1.5) * h * 0.21, 0.03), Vector3(w / 2.0 - 0.2, h * 0.06, 0.02), color.darkened(0.22), 0.0)


## Cửa sổ mở hai cánh. lit = tối lên đèn.
func _window(k: RefCounted, at: Vector3, w: float, h: float, color: Color, lit: bool) -> void:
	_box(k, at + Vector3(0, h / 2.0, 0.03), Vector3(w + 0.14, h + 0.14, 0.08), TRIM, 0.3)
	var pane := BoxMesh.new()
	pane.size = Vector3(w, h, 0.03)
	(_panes if lit else _flat).add(pane, Kit.at(at + Vector3(0, h / 2.0, 0.08)), Color.WHITE if lit else GLASS, 0.0)
	_box(k, at + Vector3(0, h / 2.0, 0.105), Vector3(0.05, h, 0.02), TRIM, 0.0)
	for side in [-1.0, 1.0]:
		_box(k, at + Vector3(side * (w / 2.0 + 0.24), h / 2.0, 0.11), Vector3(0.42, h, 0.05), color, 0.3)


# ---------- cột điện ----------

## Cột bê tông vuông có lỗ kiểu Việt Nam: hai sườn, các đốt ngang chừa lỗ, giá sứ, cuộn dây thừa, hộp công tơ xộc xệch,
## ống sắt sơn khoanh đỏ trắng đứng kèm. detail = false: cột ở xa, chỉ giữ dáng.
func _pole(k: RefCounted, at: Vector3, detail: bool) -> void:
	var body := CONCRETE.lightened(0.02)
	var h := 8.5
	if not detail:
		k.add(Kit.cone(0.14, 0.22, h, 4), Transform3D(Basis(Vector3.UP, PI / 4.0), at + Vector3(0, h / 2.0, 0)), body, 0.8)
	else:
		for side in [-1.0, 1.0]:
			_box(k, at + Vector3(side * 0.125, h / 2.0, 0), Vector3(0.10, h, 0.27), body, 0.7, Basis(Vector3.BACK, side * 0.007))
		for i in 11:   # đốt ngang, giữa hai đốt là lỗ
			_box(k, at + Vector3(0, 0.30 + i * 0.76, 0), Vector3(0.22, 0.42 if i > 0 else 0.6, 0.17), body.darkened(0.13), 0.0)
		for r in [[0.13, 6.3, 0.9], [-0.12, 5.1, 0.6], [0.12, 3.3, 0.7], [-0.13, 7.4, 0.5]]:   # vệt gỉ chảy
			_box(k, at + Vector3(r[0], r[1], 0.137), Vector3(0.045, r[2], 0.01), Color(0.68, 0.42, 0.25), 0.0)
	# giá sứ: ba tầng, so le hai bên
	for w in WIRES:
		var arm: float = w[1]
		_box(k, at + Vector3(0, w[0] - 0.12, arm * 0.55), Vector3(0.10, 0.09, absf(arm) * 0.95), Color(0.60, 0.61, 0.60), 0.4 if detail else 0.0)
		if detail:
			k.lathe([Vector2(0.05, -0.08), Vector2(0.085, -0.05), Vector2(0.05, -0.02), Vector2(0.085, 0.02), Vector2(0.04, 0.05), Vector2(0, 0.05)], [Color(0.33, 0.24, 0.22)], 7, Kit.at(at + Vector3(0, w[0], arm)), 0.3)
	if not detail:
		return
	# cuộn dây thừa treo lòng thòng
	for i in 3:
		var ring := Transform3D(Basis(Vector3.BACK, 0.12 * i - 0.2) * Basis(Vector3.RIGHT, PI / 2.0 + 0.05 * i) * Basis.from_scale(Vector3(0.72 + 0.05 * i, 1.0, 1.15 + 0.07 * i)), at + Vector3(-0.10 + 0.03 * i, 6.05 - 0.04 * i, 0.20 + 0.025 * i))
		_flat.lathe([Vector2(0.30, -0.018), Vector2(0.335, 0.0), Vector2(0.30, 0.018), Vector2(0.27, 0.0), Vector2(0.30, -0.018)], [[DARK, Color(0.50, 0.50, 0.52), DARK.lightened(0.1), Color(0.42, 0.42, 0.44)][i]], 10, ring, 0.0)
	# vài sợi dây nhỏ rối, sợi xanh
	for s in [[Vector3(0.12, 7.9, 0.15), Vector3(0.30, 7.2, 0.22), Color(0.36, 0.52, 0.72)], [Vector3(0.30, 7.2, 0.22), Vector3(0.12, 6.7, 0.17), Color(0.36, 0.52, 0.72)], [Vector3(-0.14, 7.6, 0.15), Vector3(-0.26, 6.6, 0.20), DARK], [Vector3(-0.17, 5.6, 0.16), Vector3(-0.15, 0.1, 0.17), DARK]]:
		_limb(_flat, at + s[0], at + s[1], 0.016, 0.016, s[2], 0.0)
	# hộp công tơ nghiêng
	var tilt := Basis(Vector3.BACK, -0.16)
	var box := at + Vector3(-0.08, 4.35, 0.27)
	_box(k, box, Vector3(0.52, 0.60, 0.24), Color(0.82, 0.80, 0.72), 0.7, tilt)
	_box(k, box + tilt * Vector3(0, 0.33, 0.03), Vector3(0.60, 0.07, 0.34), Color(0.86, 0.84, 0.77), 0.6, tilt)
	_box(k, box + tilt * Vector3(-0.03, 0.14, 0.122), Vector3(0.32, 0.14, 0.01), Color(0.30, 0.33, 0.35), 0.0, tilt)
	for i in 4:
		_box(k, box + tilt * Vector3(0, -0.03 - i * 0.06, 0.122), Vector3(0.34, 0.022, 0.012), Color(0.62, 0.60, 0.54), 0.0, tilt)
	for y in [3.35, 5.35]:   # đai sắt
		_box(k, at + Vector3(0.10, y, 0.02), Vector3(0.62, 0.09, 0.33), Color(0.52, 0.53, 0.53), 0.4)
	# ống sắt khoanh đỏ trắng
	var pipe := at + Vector3(0.40, 0, 0.02)
	var red := Color(0.72, 0.24, 0.18)
	var white := Color(0.90, 0.88, 0.83)
	var steel := Color(0.62, 0.65, 0.64)
	k.lathe([Vector2(0.075, 0), Vector2(0.075, 0.55), Vector2(0.075, 0.95), Vector2(0.075, 1.25), Vector2(0.075, 1.55), Vector2(0.075, 2.2), Vector2(0.07, 6.6), Vector2(0, 6.6)], [white, red, white, red, white, steel, steel], 7, Kit.at(pipe), 0.6)
	if at.x > 0.0:   # loa phường
		for side in [-1.0, 1.0]:
			var horn := Transform3D(Basis(Vector3.UP, side * 1.1) * Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(side * 0.22, 5.55, 0.18))
			k.lathe([Vector2(0.05, -0.22), Vector2(0.09, 0.0), Vector2(0.25, 0.26), Vector2(0.05, 0.02)], [Color(0.62, 0.64, 0.62), Color(0.72, 0.73, 0.70), Color(0.40, 0.41, 0.41)], 10, horn, 0.6)
	# ống nhựa cam luồn dây ở chân cột, cỏ dại
	for c in [[-0.30, 0.95], [-0.42, 0.55]]:
		k.add(Kit.cone(0.05, 0.05, c[1], 6), Kit.at(at + Vector3(c[0], c[1] / 2.0, 0.08)), Color(0.90, 0.55, 0.18), 0.4)
	for i in 5:
		_tuft(k, at + Vector3(_rng.randf_range(-0.6, 0.6), 0, _rng.randf_range(-0.3, 0.12)), 0.9)


## Dây văng ngang giữa các cột, mỗi sợi võng một kiểu.
func _wires(k: RefCounted) -> void:
	for l in WIRES:
		for p in POLES.size() - 1:
			var prev := Vector3(POLES[p], l[0], POLE_Z + l[1])
			var n := 6
			for s in range(1, n + 1):
				var t := float(s) / n
				var next := Vector3(lerpf(POLES[p], POLES[p + 1], t), l[0] - 4.0 * t * (1.0 - t) * l[2], POLE_Z + l[1])
				_limb(k, prev, next, 0.013, 0.013, DARK, 0.0)
				prev = next


## Đèn cao áp gắn trên cột điện trước quán: tay cong, đầu đèn bầu dục, chiếu về phía xe bánh mì.
func _street_lamp(k: RefCounted) -> void:
	var from := Vector3(POLES[LAMP_POLE], 5.0, POLE_Z)
	var dir := Vector3(0.62, 0, -0.78)
	var steel := Color(0.58, 0.60, 0.60)
	var prev := from + dir * 0.12
	for i in range(1, 5):
		var t := i / 4.0
		var next := from + dir * (0.12 + 1.1 * t) + Vector3(0, 0.95 * sin(t * PI / 2.0), 0)
		_limb(k, prev, next, 0.04, 0.04, steel, 0.5)
		prev = next
	var aim := (LAMP_AIM - prev).normalized()
	var turn := Basis.looking_at(dir + Vector3(0, -0.22, 0))   # đầu đèn chúi nhẹ
	var head := prev + dir * 0.30
	k.add(Kit.sphere(0.5, 9, 5), Transform3D(turn * Basis.from_scale(Vector3(0.40, 0.24, 0.80)), head), Color(0.80, 0.79, 0.73), 0.8)
	var bulb := MeshInstance3D.new()
	bulb.name = "BongDen"
	bulb.mesh = Kit.sphere(0.5, 8, 4)
	bulb.transform = Transform3D(turn * Basis.from_scale(Vector3(0.30, 0.16, 0.50)), head + Vector3(0, -0.075, 0) + dir * 0.06)
	_bulb = StandardMaterial3D.new()
	_bulb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bulb.material_override = _bulb
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bulb)
	_lamp = SpotLight3D.new()
	_lamp.name = "DenDuong"
	_lamp.position = head + Vector3(0, -0.2, 0)
	_lamp.basis = Basis.looking_at(aim)
	_lamp.light_color = Color(1.0, 0.83, 0.52)
	_lamp.spot_range = 12.5
	_lamp.spot_angle = 43.0
	_lamp.spot_attenuation = 0.8
	_lamp.spot_angle_attenuation = 1.7
	_lamp.shadow_enabled = false   # đèn có bóng rất tốn trên điện thoại
	add_child(_lamp)


# ---------- xe cộ thập niên 90 ----------
# Model và cách tô ở vehicles.gd.

## Chữ TAXI trên hộp đèn nóc xe (mặt trước).
func _taxi_sign(parent: Node3D, xf: Transform3D) -> void:
	var l := Label3D.new()
	l.text = "TAXI"
	l.font_size = 64
	l.pixel_size = 0.135 / 64.0
	l.outline_size = 6
	l.modulate = Color(0.72, 0.20, 0.13)
	l.outline_modulate = l.modulate
	l.transform = xf * Transform3D(Basis(Vector3.RIGHT, -0.42), Vehicles.CAR_SIGN * Vehicles.CAR_S)
	parent.add_child(l)


## Xe chạy qua: người lái là nhân vật thật của game, ngồi trên xe.
func _add_rider(i: int) -> void:
	var node := Node3D.new()
	node.name = "XeQua%d" % (i + 1)
	add_child(node)
	var k := Kit.new()
	var thin := Kit.new()   # căm, ống nhỏ: không cần viền
	var people: Array = []   # [nhân vật, mặt yên, z, có đạp không]
	var speed := 2.6
	match i:
		0:
			Vehicles.bicycle(k, Transform3D.IDENTITY, Color(0.24, 0.40, 0.34), thin)
			people = [["chi_hanh", 0.75, -0.21, true]]
		1:
			Vehicles.pedicab(k, Transform3D.IDENTITY, Color(0.22, 0.43, 0.47), thin)
			people = [["teo", 1.02, -0.57, true], ["ba_sau", 0.74, 0.44, false]]
			speed = 1.9
		2:
			Vehicles.cub(k, Transform3D.IDENTITY, Color(0.26, 0.42, 0.58), thin, false)
			people = [["anh_bay", 0.70, -0.13, false]]
			speed = 5.0
		3:
			Vehicles.vespa(k, Transform3D.IDENTITY, Color(0.86, 0.80, 0.62), thin, false)
			people = [["thim_ba", 0.78, 0.0, false]]
			speed = 4.2
		4:   # taxi kính tối, khỏi cần người lái
			Vehicles.car(k, Transform3D.IDENTITY, Color(0.17, 0.30, 0.52), thin)
			_taxi_sign(node, Transform3D.IDENTITY)
			speed = 4.6
		_:   # xe lam chở khách
			Vehicles.lam(k, Transform3D.IDENTITY, thin)
			people = [["be_na", 0.94, -0.62, false]]
			speed = 3.6
	var mi := MeshInstance3D.new()
	mi.name = "Xe"
	var bold: Mesh = k.build(false, true)
	k.append(thin)
	mi.mesh = k.build(false, true)
	node.add_child(mi)
	Furniture.dress(mi, Color.WHITE, 1.4)
	mi.get_node("Vien").mesh = bold
	var pedal: Array = []
	for p in people:
		var n = Npc.new()
		node.add_child(n)
		if not n.setup_person(p[0]):
			n.setup(TEAL, DARK, 0)
		n.position = Vector3(0, p[1] - Furniture.CHAIR_SEAT_Y, p[2] + 0.05)
		n.sit_blend = 1.0
		n.pose(0.0, false, true, false)
		if p[3]:
			pedal.append(n)
	var dir := -1.0 if i % 2 == 1 else 1.0   # đi bên phải: làn sát vỉa hè quán chạy sang phải màn hình
	node.rotation.y = PI / 2.0 * dir
	var r := {"node": node, "dir": dir, "speed": speed, "wait": 0.0, "z": CURB + [1.2, 5.0, 2.4, 4.6, 2.6, 4.9][i], "pedal": pedal, "turn": 0.0}
	_riders.append(r)
	_park(r, [1.0, 5.0, 14.0, 20.0, 8.0, 11.0][i])


## Chân đạp: hai đùi lên xuống ngược nhịp.
func _pedal(r: Dictionary, delta: float) -> void:
	r.turn += delta * r.speed * 2.2
	for n in r.pedal:
		for s in 2:
			var a: float = r.turn + PI * s
			n._turn("HipL" if s == 0 else "HipR", Vector3(-1.15 + 0.35 * sin(a), 0, 0))
			n._turn("KneeL" if s == 0 else "KneeR", Vector3(0.95 - 0.35 * sin(a), 0, 0))


## Cất xe ra ngoài tầm nhìn, chờ lượt sau.
func _park(r: Dictionary, wait: float) -> void:
	r.wait = wait
	r.node.visible = false
	r.node.position = Vector3(RIDE_LEFT if r.dir > 0.0 else RIGHT, ROAD_Y, r.z)


# ---------- khối ----------

## Chữ thật trên bảng gỗ (mỗi bảng một lần vẽ).
func _sign(text: String, at: Vector3, height: float, color: Color, tilt := 0.0) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 96
	l.pixel_size = height / 96.0
	l.outline_size = 8
	l.modulate = color
	l.outline_modulate = color
	l.shaded = true
	l.position = at
	l.rotation.z = tilt
	add_child(l)


func _box(k: RefCounted, pos: Vector3, size: Vector3, color: Color, outline := 0.4, turn := Basis()) -> void:
	_box_at(k, Transform3D(turn, pos), size, color, outline)


func _box_at(k: RefCounted, xf: Transform3D, size: Vector3, color: Color, outline: float) -> void:
	if outline <= 0.0 and k == _main:
		k = _flat
	var m := BoxMesh.new()
	m.size = size
	k.add(m, xf, color, outline)


## Khối đùn từ hình nhìn ngang lồi (các điểm z, y), dày `width` theo x. Dùng cho thân xe.
func _prism(k: RefCounted, xf: Transform3D, side: Array, width: float, color: Color, outline: float) -> void:
	if outline <= 0.0 and k == _main:
		k = _flat
	var mid := Vector3.ZERO
	for p in side:
		mid += Vector3(0, p.y, p.x) / side.size()
	var n := side.size()
	var left: Array = []
	var right: Array = []
	for p in side:
		left.append(Vector3(-width / 2.0, p.y, p.x))
		right.append(Vector3(width / 2.0, p.y, p.x))
	_face(k, xf, left, mid, color, outline)
	_face(k, xf, right, mid, color, outline)
	for i in n:
		var j := (i + 1) % n
		_face(k, xf, [left[i], left[j], right[j], right[i]], mid, color, outline)


## Một mặt phẳng lồi, tự lật cho quay ra ngoài (so với tâm khối).
func _face(k: RefCounted, xf: Transform3D, pts: Array, mid: Vector3, color: Color, outline: float) -> void:
	var nrm: Vector3 = (pts[2] - pts[0]).cross(pts[1] - pts[0]).normalized()
	if nrm.dot(pts[0] - mid) < 0.0:
		pts = pts.duplicate()
		pts.reverse()
		nrm = -nrm
	var c := color.srgb_to_linear()
	c.a = outline
	var base: int = k.verts.size()
	for p in pts:
		k.verts.append(xf * p)
		k.normals.append((xf.basis * nrm).normalized())
		k.colors.append(c)
		k.bones.append_array([0, 0, 0, 0])
		k.weights.append_array([1.0, 0.0, 0.0, 0.0])
	for i in range(1, pts.size() - 1):
		k.indices.append_array([base, base + i, base + i + 1])
