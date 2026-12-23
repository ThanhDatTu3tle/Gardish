extends RefCounted
## Xe cộ thập niên 90: xe đạp, xích lô, Cub, Vespa. Lưới từ Tripo (assets/models/*.glb, trơn), tô màu theo từng mảnh rời.
## Chống xe: parked = false thì gạt chống lên.
## Mọi hàm: thêm xe vào Kit `k` tại `xf` (gốc ở mặt đất giữa xe, đầu xe hướng +z, mét). quiet: lưới nhận chi tiết không viền (null = cùng lưới).
## Soi: model_view `--view=xe` (cả bốn xe) hoặc `--view=xe_dap|xich_lo|cub|vespa`.

const Kit := preload("res://scripts/view/mesh_kit.gd")

const BICYCLE := "res://assets/models/bicycle.glb"
const PEDICAB := "res://assets/models/pedicab.glb"
const CUB := "res://assets/models/old-cub.glb"
const VESPA := "res://assets/models/old-vespa.glb"

const BICYCLE_S := 1.40      ## model dài 1 đơn vị -> mét
const PEDICAB_S := 2.30
const CUB_S := 1.50
const VESPA_S := 1.45

const TIRE := Color(0.22, 0.21, 0.22)
const STEEL := Color(0.72, 0.73, 0.72)
const DARK := Color(0.25, 0.23, 0.24)
const LEATHER := Color(0.42, 0.26, 0.18)
const CREAM := Color(0.92, 0.88, 0.77)
const LAMP := Color(0.98, 0.94, 0.78)
const RED := Color(0.72, 0.21, 0.17)
const AMBER := Color(0.93, 0.58, 0.20)
const DROP := Color(0, 0, 0, -1.0)

static var _meshes := {}


## Xe đạp: giữ bánh, chắn bùn, yên, ghi đông của model; khung và phuộc dựng bằng ống (model bị bít kín khung).
static func bicycle(k: RefCounted, xf: Transform3D, color: Color, quiet: RefCounted = null) -> void:
	var m := xf * _face_z(-PI / 2.0, BICYCLE_S)
	var parts := [
		[0.15, 0.53, 0.00, STEEL, 0.4], [0.30, 0.21, 0.00, TIRE, 0.5], [-0.30, 0.20, 0.00, TIRE, 0.5],
		[0.21, 0.30, 0.00, color, 0.4], [-0.36, 0.32, 0.00, color, 0.4], [-0.15, 0.53, 0.00, LEATHER, 0.5],
		[-0.31, 0.42, 0.00, STEEL, 0.3], [-0.10, 0.18, 0.04, color.lightened(0.25), 0.3], [-0.16, 0.50, 0.00, STEEL, 0.0],
		[-0.47, 0.31, 0.00, RED, 0.0], [0.15, 0.66, -0.16, STEEL, 0.0], [0.26, 0.41, 0.00, color, 0.3],
	]
	k.add_model(load_mesh(BICYCLE), m, _painter(parts, DROP), [], quiet)
	var crank := Vector3(-0.03, 0.18, 0)
	var seat := Vector3(-0.142, 0.47, 0)
	var head := Vector3(0.212, 0.475, 0)
	var neck := Vector3(0.232, 0.405, 0)
	var hub_r := Vector3(-0.30, 0.20, 0)
	var hub_f := Vector3(0.30, 0.21, 0)
	for t in [[crank, seat], [crank, neck], [seat + Vector3(0.008, -0.03, 0), head], [head + Vector3(-0.015, 0.05, 0), neck]]:
		tube(k, m, t[0], t[1], 0.0125, color)
	tube(k, m, seat, Vector3(-0.150, 0.515, 0), 0.009, STEEL)
	for side in [-0.032, 0.032]:
		var out := Vector3(0, 0, side)
		tube(k, m, seat + Vector3(0.006, -0.03, side * 0.3), hub_r + out, 0.007, color, 0.3)
		tube(k, m, crank + out * 0.5, hub_r + out, 0.008, color, 0.3)
		tube(k, m, neck + out * 0.8, hub_f + out, 0.009, color, 0.3)
		tube(k, m, Vector3(-0.37, 0.415, side * 1.6), hub_r + out, 0.005, STEEL, 0.0)
		var d := Vector3(0.055, -0.045, 0) * signf(side)   # giò đạp, bàn đạp
		tube(k, m, crank + out * 1.2, crank + out * 1.5 + d, 0.007, STEEL, 0.0)
		_box(k, m, crank + out * 2.4 + d, Vector3(0.06, 0.014, 0.055), DARK, 0.3)
	for hub in [hub_r, hub_f]:
		_spokes(quiet if quiet else k, m * Kit.at(hub), 0.185)
	k.add(Kit.cone(0.034, 0.014, 0.05, 8), m * Transform3D(Basis(Vector3.BACK, -PI / 2.0), Vector3(0.262, 0.475, 0)), STEEL, 0.3)
	k.add(Kit.cone(0.029, 0.029, 0.006, 8), m * Transform3D(Basis(Vector3.BACK, -PI / 2.0), Vector3(0.289, 0.475, 0)), LAMP, 0.0)


static func pedicab(k: RefCounted, xf: Transform3D, color := Color(0.22, 0.43, 0.47), quiet: RefCounted = null) -> void:
	var m := xf * _face_z(0.0, PEDICAB_S)
	var parts := [
		[0.0, 0.29, 0.16, RED, 0.6], [0.0, 0.30, 0.20, RED.lightened(0.12), 0.4], [0.0, 0.32, 0.25, color, 0.5],
		[0.0, 0.56, 0.15, Color(0.88, 0.81, 0.65), 0.7], [0.0, 0.43, -0.25, LEATHER, 0.5], [0.0, 0.26, -0.30, color, 0.4],
		[0.0, 0.13, -0.06, color, 0.4], [0.0, 0.28, 0.49, AMBER, 0.2], [0.0, 0.26, -0.47, RED, 0.0],
		[-0.16, 0.56, -0.06, DARK, 0.0], [0.16, 0.56, -0.06, DARK, 0.0], [0.12, 0.23, 0.38, color, 0.0], [-0.11, 0.23, 0.38, color, 0.0],
		[0.20, 0.15, 0.22, DROP, 0.0], [-0.19, 0.16, 0.22, DROP, 0.0], [0.0, 0.16, -0.36, DROP, 0.0],
		[-0.14, 0.09, -0.10, DARK, 0.0], [-0.17, 0.28, 0.04, DARK, 0.0],
	]
	var by_part := _painter(parts, Color(STEEL, 0.0))
	var from: int = k.verts.size()
	k.add_model(load_mesh(PEDICAB), m, func(part: AABB, tris: int, mid: Vector3, n: Vector3) -> Color:
		if tris > 285:   # bánh dính liền chắn bùn: tách theo khoảng cách tới trục
			var hub := Vector2(0.158, -0.36) if part.get_center().z < 0.0 else Vector2(0.153, 0.22)
			var r := Vector2(mid.y, mid.z).distance_to(hub)
			return Color(TIRE, 0.5) if r < 0.150 and r > 0.10 else Color(color, 0.5)
		return by_part.call(part, tris, mid, n), [], quiet)
	var back := m.affine_inverse()
	for i in range(from, k.verts.size()):   # nâng mui cho khách ngồi không đụng đầu
		var p: Vector3 = back * k.verts[i]
		if p.y > 0.44 and p.z > 0.012:
			k.verts[i] = m * Vector3(p.x, 0.44 + (p.y - 0.44) * 1.5, p.z)
	for hub in [Vector3(-0.195, 0.155, 0.22), Vector3(0.2, 0.155, 0.22), Vector3(0, 0.16, -0.36)]:
		_spokes(quiet if quiet else k, m * Transform3D(Basis(Vector3.UP, PI / 2.0), hub), 0.125, 0.0045)


## Xe Cub: thân màu, yếm kem.
static func cub(k: RefCounted, xf: Transform3D, color: Color, quiet: RefCounted = null, parked := true) -> void:
	var m := xf * _face_z(-PI / 2.0, CUB_S)
	var parts := [
		[0.35, 0.18, 0.0, TIRE, 0.5], [-0.29, 0.17, 0.0, TIRE, 0.5], [-0.19, 0.42, 0.0, LEATHER, 0.6], [0.30, 0.25, 0.0, color, 0.5],
		[-0.42, 0.37, 0.03, AMBER, 0.0], [-0.42, 0.37, -0.04, AMBER, 0.0], [0.20, 0.58, -0.10, AMBER, 0.0], [0.20, 0.58, 0.09, AMBER, 0.0],
		[-0.46, 0.28, 0.0, CREAM, 0.2], [0.28, 0.25, -0.06, color, 0.2], [0.29, 0.26, 0.04, color, 0.2],
		[-0.07, 0.07, -0.08, DARK if parked else DROP, 0.0], [0.02, 0.09, 0.11, DARK, 0.0], [0.17, 0.53, 0.11, DROP, 0.0], [0.31, 0.23, 0.05, DROP, 0.0],
		[-0.01, 0.15, 0.04, STEEL, 0.3], [-0.09, 0.38, 0.01, STEEL, 0.2],
	]
	var shield := Plane(Vector3(0.40, -0.11, 0).normalized(), Vector3(0.04, 0.10, 0))   # mép sau của yếm
	var by_part := _painter(parts, Color(STEEL, 0.0))
	k.add_model(load_mesh(CUB), m, func(part: AABB, tris: int, mid: Vector3, n: Vector3) -> Color:
		if tris > 600:
			if mid.y > 0.52:
				return Color(DARK, 0.3) if absf(mid.z) > 0.115 else Color(color, 0.5)
			return Color(CREAM, 0.5) if shield.is_point_over(mid) and absf(mid.z) > 0.045 else Color(color, 0.5)
		return by_part.call(part, tris, mid, n), [shield, Plane(Vector3.BACK, 0.045), Plane(Vector3.FORWARD, 0.045), Plane(Vector3.UP, 0.52)], quiet)
	for hub in [Vector3(-0.29, 0.165, 0), Vector3(0.345, 0.165, 0)]:
		_spokes(quiet if quiet else k, m * Kit.at(hub), 0.13, 0.004)
	k.add(Kit.cone(0.036, 0.036, 0.014, 10), m * Transform3D(Basis(Vector3.BACK, -PI / 2.0), Vector3(0.248, 0.585, 0)), LAMP, 0.3)


static func vespa(k: RefCounted, xf: Transform3D, color: Color, quiet: RefCounted = null, parked := true) -> void:
	var m := xf * _face_z(PI / 2.0, VESPA_S)
	var parts := [
		[-0.18, 0.66, 0.02, color, 0.5], [-0.34, 0.26, 0.0, color, 0.5], [0.39, 0.48, 0.0, STEEL, 0.2],
		[-0.37, 0.13, 0.0, TIRE, 0.5], [0.33, 0.10, 0.0, TIRE, 0.5], [0.01, 0.07, 0.0, DARK if parked else DROP, 0.2], [-0.12, 0.36, 0.0, color.darkened(0.12), 0.4],
		[-0.24, 0.67, 0.0, LAMP, 0.0], [0.41, 0.43, 0.0, RED, 0.0], [0.30, 0.15, 0.09, color.darkened(0.2), 0.0], [0.30, 0.15, -0.09, color.darkened(0.2), 0.0],
		[-0.24, 0.39, 0.15, AMBER, 0.0],
	]
	var by_part := _painter(parts, Color(STEEL, 0.0))
	k.add_model(load_mesh(VESPA), m, func(part: AABB, tris: int, mid: Vector3, n: Vector3) -> Color:
		if tris > 800:   # yên dính liền thân: phần nằm trên mặt cắt
			return Color(LEATHER, 0.5) if mid.y > 0.428 and mid.x > -0.10 else Color(color, 0.6)
		return by_part.call(part, tris, mid, n), [Plane(Vector3.UP, 0.428)], quiet)
	for w in [[Vector3(-0.375, 0.122, 0), 0.045], [Vector3(0.33, 0.105, 0), 0.042]]:   # mâm bánh
		for side in [-1.0, 1.0]:
			(quiet if quiet else k).lathe([Vector2(0.074, 0.0), Vector2(0.068, 0.012), Vector2(0.030, 0.006), Vector2(0.024, 0.016), Vector2(0, 0.018)],
				[STEEL, CREAM, STEEL, STEEL], 10, m * Transform3D(Basis(Vector3.RIGHT, side * PI / 2.0), w[0] + Vector3(0, 0, side * w[1])), 0.0)


# ---------- phụ ----------

static func load_mesh(path: String) -> Mesh:
	if not _meshes.has(path):
		var root: Node = (load(path) as PackedScene).instantiate()
		_meshes[path] = (root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		root.free()
	return _meshes[path]


static func _face_z(turn: float, s: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * s), Vector3.ZERO)


## parts: [tâm x, y, z của mảnh theo model gốc, màu, viền]; mảnh không có trong bảng lấy `other`.
static func _painter(parts: Array, other: Color) -> Callable:
	var known := {}   # mỗi mảnh chỉ tra bảng một lần
	return func(part: AABB, _tris: int, _mid: Vector3, _n: Vector3) -> Color:
		if known.has(part):
			return known[part]
		var c := part.get_center()
		var best := 0.014
		var out := other
		for p in parts:
			var d := c.distance_to(Vector3(p[0], p[1], p[2]))
			if d < best:
				best = d
				out = p[3] if (p[3] as Color).a < 0.0 else Color(p[3], p[4])
		known[part] = out
		return out


static func _spokes(k: RefCounted, xf: Transform3D, r: float, thick := 0.0035) -> void:
	for i in 5:
		_box(k, xf * Transform3D(Basis(Vector3.BACK, i * PI / 5.0), Vector3.ZERO), Vector3.ZERO, Vector3(r * 2.0, thick, thick), STEEL, 0.0)
	k.add(Kit.cone(0.016, 0.016, 0.05, 6), xf * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), STEEL, 0.0)


static func _box(k: RefCounted, xf: Transform3D, at: Vector3, size: Vector3, color: Color, outline: float) -> void:
	var b := BoxMesh.new()
	b.size = size
	k.add(b, xf * Kit.at(at), color, outline)


static func tube(k: RefCounted, xf: Transform3D, a: Vector3, b: Vector3, r: float, color: Color, outline := 0.4) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = a.distance_to(b)
	c.radial_segments = 6
	c.rings = 0
	c.cap_top = false
	c.cap_bottom = false
	k.add(c, xf * Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) / 2.0), color, outline)
