extends RefCounted
## Xe bánh mì mặc định: xe inox tủ kính kiểu Sài Gòn (mẫu fen gửi 25/12), nặn hết bằng code. Xe gỗ mái bạt (cart.gd) giữ làm skin "go".
## Mét; gốc ở sàn giữa xe, mặt trước nhìn +z. Cùng cách dùng với cart.gd: build(tên quán), awning_mesh(t), AWNING.

const Kit := preload("res://scripts/view/mesh_kit.gd")
const Cart := preload("res://scripts/view/cart.gd")
const Vehicles := preload("res://scripts/view/vehicles.gd")

const X := 1.0                 ## nửa bề ngang
const Z := 0.40                ## nửa bề sâu
const WHEEL := 0.13
const BASE := 0.19             ## đáy thùng
const FLOOR := 0.89            ## mặt sàn tủ kính
const SHELF := 1.225           ## kệ bánh mì
const CASE_TOP := 1.60
const TOP := 2.08              ## hết bảng tên
const AWNING := Rect2(-1.14, -1.75, 2.28, 2.20)   ## chỗ khô khi mái sau đã căng (toạ độ theo xe)
const NAME_WIDTH := 1.74
const BAKED := "res://assets/models/cart_inox_%d.res"   ## nướng sẵn bằng scripts/dev/bake_cart.gd

const INOX := Color(0.74, 0.76, 0.78)
const PANEL := Color(0.66, 0.68, 0.70)
const RED := Color(0.78, 0.24, 0.16)
const CREAM := Color(0.97, 0.92, 0.80)
const TIRE := Color(0.19, 0.18, 0.20)
const STRIPES := [Color(0.97, 0.87, 0.68), Color(0.74, 0.58, 0.31), Color(0.92, 0.74, 0.45)]
const PAINT_RED := Color(0.83, 0.23, 0.15)
const PAINT_BLUE := Color(0.20, 0.36, 0.68)
const PAINT_BROWN := Color(0.56, 0.17, 0.15)
const LEAF := [Color(0.36, 0.62, 0.24), Color(0.47, 0.72, 0.32), Color(0.28, 0.52, 0.22)]


static var _lit: ShaderMaterial
static var _meshes: Array = []    ## [thùng xe, viền thùng xe, đồ trong tủ, viền đồ]: dùng chung, đổi tên quán khỏi dựng lại


static func build(shop_name := "Bánh mì") -> Node3D:
	var root := Node3D.new()
	root.name = "XeBanhMi"
	if _meshes.is_empty():
		_meshes = range(4).map(func(i): return load(BAKED % i)) if ResourceLoader.exists(BAKED % 3) else make()
	Cart._mesh(root, "Xe", _meshes[0], 1.2).get_node("Vien").mesh = _meshes[1]
	var goods := Cart._mesh(root, "DoTrongTu", _meshes[2], 0.1)
	goods.get_node("Vien").mesh = _meshes[3]
	if _lit == null:   # trong tủ có đèn tuýp: không nhận bóng của bảng tên và nóc xe, nếu không bánh mì tối thui
		var shader := Shader.new()
		shader.code = (goods.material_override as ShaderMaterial).shader.code.replace("shader_type spatial;", "shader_type spatial;\nrender_mode shadows_disabled;")
		_lit = goods.material_override.duplicate()
		_lit.shader = shader
		_lit.set_shader_parameter("base_color", Color(1.03, 1.02, 0.98))
	goods.material_override = _lit
	goods.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glass(root)
	_name_board(root, shop_name)
	return root


## Nặn lại từ đầu bốn lưới (lưới viền chỉ gồm phần có viền).
static func make() -> Array:
	var out: Array = []
	for k in [_body(), _goods()]:
		out.append(k.build(false, true))
		k.indices = Cart._bold(k)
		out.append(k.build(false, true))
	return out


# ---------- khung xe ----------

static func _body() -> RefCounted:
	var k := Kit.new()
	var h := FLOOR - 0.05 - BASE
	Cart._box(k, Vector3(0, BASE + h / 2.0, 0), Vector3(X * 2 - 0.02, h, Z * 2 - 0.02), PANEL, 0.4)
	for y in [BASE + 0.025, FLOOR - 0.025, CASE_TOP + 0.022]:   # ba nẹp vòng quanh xe
		Cart._box(k, Vector3(0, y, 0), Vector3(X * 2 + 0.03, 0.05, Z * 2 + 0.03), INOX, 0.6)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			Cart._box(k, Vector3(x * (X - 0.015), (BASE + FLOOR) / 2.0, z * (Z - 0.015)), Vector3(0.05, FLOOR - BASE, 0.05), INOX, 0.5)
			Cart._box(k, Vector3(x * (X - 0.020), (FLOOR + CASE_TOP) / 2.0, z * (Z - 0.020)), Vector3(0.036, CASE_TOP - FLOOR, 0.036), INOX.darkened(0.05), 0.5)
	# bảng tên: khung đỏ, nền kem bốn mặt; nắp inox
	var mid := (CASE_TOP + 0.045 + TOP) / 2.0
	var tall := TOP - CASE_TOP - 0.045
	Cart._box(k, Vector3(0, mid, 0), Vector3(X * 2, tall, Z * 2), RED, 0.6)
	Cart._box(k, Vector3(0, mid, 0), Vector3(X * 2 - 0.10, tall - 0.10, Z * 2 + 0.012), CREAM, 0.0)
	Cart._box(k, Vector3(0, mid, 0), Vector3(X * 2 + 0.012, tall - 0.10, Z * 2 - 0.10), CREAM.darkened(0.04), 0.0)
	Cart._box(k, Vector3(0, TOP + 0.022, 0), Vector3(X * 2 + 0.07, 0.044, Z * 2 + 0.07), INOX.lightened(0.10), 0.7)
	# đinh tán
	for x in [-1.0, 1.0]:
		for y in [0.23, 0.42, 0.62, 0.865, 1.622]:
			_rivet(k, Vector3(x * (X - 0.012), y, Z + 0.016), Vector3.BACK)
			_rivet(k, Vector3(x * (X + 0.016), y, Z - 0.016), Vector3(x, 0, 0))
	# vết ố, vệt sáng trên thùng inox
	for b in [[-0.80, 0.30, 0.12, 0.045], [0.62, 0.29, 0.20, 0.035], [0.86, 0.40, 0.055, 0.10], [-0.88, 0.46, 0.04, 0.08], [0.70, 0.34, 0.07, 0.03]]:
		_blot(k, Vector3(b[0], b[1], Z - 0.0085), Vector3.RIGHT * b[2], Vector3.UP * b[3], PANEL.lerp(Color(0.62, 0.47, 0.36), 0.16))
	for b in [[-0.88, 0.70, 0.10], [-0.82, 0.68, 0.07], [0.90, 0.72, 0.08]]:
		_slash(k, Vector3(b[0], b[1], Z - 0.008), b[2])
	_lettering(k)
	# hai tay đẩy
	for x in [-1.0, 1.0]:
		var pts := [Vector3(x * X, 0.72, 0.27), Vector3(x * (X + 0.09), 0.78, 0.24), Vector3(x * (X + 0.10), 0.80, -0.20), Vector3(x * X, 0.80, -0.26)]
		for i in 3:
			Vehicles.tube(k, Transform3D.IDENTITY, pts[i], pts[i + 1], 0.014, INOX.lightened(0.05), 0.5)
	# bánh xe
	for x in [-0.76, 0.76]:
		for z in [-0.30, 0.30]:
			var side := signf(z)
			var at := Transform3D(Basis(Vector3.RIGHT, side * PI / 2.0), Vector3(x, WHEEL, z - side * 0.02))
			k.lathe([Vector2(0.10, 0.0), Vector2(WHEEL, 0.012), Vector2(WHEEL, 0.058), Vector2(0.098, 0.070), Vector2(0.082, 0.060), Vector2(0.030, 0.064), Vector2(0.026, 0.078), Vector2(0.0, 0.080)],
				[TIRE, TIRE, TIRE, TIRE.lightened(0.1), Color(0.50, 0.20, 0.15), Color(0.55, 0.24, 0.18), INOX], 14, at, 0.4)
			Cart._box(k, Vector3(x, 0.17, z - side * 0.045), Vector3(0.05, 0.10, 0.02), INOX.darkened(0.3), 0.2)
	_herbs(k)
	return k


static func _rivet(k: RefCounted, at: Vector3, out: Vector3) -> void:
	k.lathe([Vector2(0.010, 0.0), Vector2(0.007, 0.004), Vector2(0.0, 0.005)], [INOX.darkened(0.25), INOX.lightened(0.15)], 6, Transform3D(Basis(Quaternion(Vector3.UP, out)), at), 0.0)


## Vết ố bầu dục trên mặt phẳng (nhìn từ phía trước).
static func _blot(k: RefCounted, at: Vector3, right: Vector3, up: Vector3, color: Color) -> void:
	var pts: Array = []
	for i in 14:
		var a := TAU * i / 14.0
		var r := 0.92 + 0.08 * sin(a * 3.0 + at.x * 9.0)
		pts.append(at + right * cos(a) * r + up * sin(a) * r)
	_fan(k, pts, color)


static func _slash(k: RefCounted, at: Vector3, size: float) -> void:
	_fan(k, [at, at + Vector3(0.012, 0, 0), at + Vector3(0.012 + size, size, 0), at + Vector3(size, size, 0)], INOX.lightened(0.45))


## Đa giác lồi nằm trên mặt đứng nhìn +z, các điểm ngược chiều kim đồng hồ.
static func _fan(k: RefCounted, pts: Array, color: Color) -> void:
	var lin := color.srgb_to_linear()
	lin.a = 0.0
	var base: int = k.verts.size()
	for p in pts:
		k.verts.append(p)
		k.normals.append(Vector3.BACK)
		k.colors.append(lin)
		k.bones.append_array([0, 0, 0, 0])
		k.weights.append_array([1.0, 0.0, 0.0, 0.0])
	for i in range(1, pts.size() - 1):
		k.indices.append_array([base, base + i + 1, base + i])


# ---------- chữ sơn tay ----------

## Nét của từng chữ cái: [bề ngang, các nét]; mỗi nét là chuỗi điểm (ngang, cao), chân chữ = 0, đỉnh chữ = 1.
const GLYPHS := {
	"A": [0.66, [[[0.0, 0.0], [0.17, 0.52], [0.33, 1.0]], [[0.33, 1.0], [0.50, 0.48], [0.66, -0.02]], [[0.12, 0.33], [0.55, 0.35]]]],
	"B": [0.58, [[[0.02, 0.0], [0.0, 0.5], [0.02, 1.0]], [[0.02, 1.0], [0.34, 0.99], [0.50, 0.86], [0.47, 0.64], [0.30, 0.54], [0.04, 0.52]], [[0.30, 0.54], [0.53, 0.44], [0.58, 0.22], [0.42, 0.03], [0.02, 0.0]]]],
	"E": [0.46, [[[0.02, 0.0], [0.0, 1.0]], [[0.0, 1.0], [0.45, 1.02]], [[0.02, 0.53], [0.38, 0.54]], [[0.02, 0.0], [0.47, 0.02]]]],
	"G": [0.60, [[[0.56, 0.80], [0.42, 0.98], [0.20, 0.96], [0.04, 0.72], [0.0, 0.42], [0.10, 0.12], [0.32, 0.0], [0.54, 0.10], [0.60, 0.42]], [[0.60, 0.42], [0.34, 0.42]]]],
	"H": [0.52, [[[0.0, 0.0], [0.02, 1.0]], [[0.52, 0.0], [0.50, 1.0]], [[0.02, 0.50], [0.50, 0.53]]]],
	"I": [0.04, [[[0.02, 0.0], [0.02, 1.0]]]],
	"M": [0.76, [[[0.0, 0.0], [0.08, 1.0]], [[0.08, 1.0], [0.38, 0.28]], [[0.38, 0.28], [0.68, 1.0]], [[0.68, 1.0], [0.76, 0.0]]]],
	"N": [0.54, [[[0.0, 0.0], [0.02, 1.0]], [[0.02, 1.0], [0.52, 0.0]], [[0.52, 0.0], [0.54, 1.0]]]],
	"O": [0.62, [[[0.31, 1.0], [0.10, 0.88], [0.0, 0.52], [0.09, 0.14], [0.31, 0.0], [0.53, 0.14], [0.62, 0.52], [0.52, 0.88], [0.31, 1.0]]]],
	"P": [0.54, [[[0.02, 0.0], [0.0, 1.0]], [[0.0, 1.0], [0.36, 0.99], [0.54, 0.80], [0.48, 0.56], [0.28, 0.45], [0.02, 0.45]]]],
	"T": [0.62, [[[0.0, 0.98], [0.62, 1.0]], [[0.31, 1.0], [0.30, 0.0]]]],
	"U": [0.56, [[[0.0, 1.0], [0.01, 0.34], [0.12, 0.07], [0.29, 0.0], [0.45, 0.08], [0.55, 0.34], [0.56, 1.0]]]],
}
## Dấu, tính từ giữa chữ cái; "+" là râu của Ư, Ơ (tính từ mép phải).
const MARKS := {
	"/": [[[-0.05, 1.18], [0.17, 1.38]]], "`": [[[-0.17, 1.38], [0.05, 1.18]]], ".": [[[-0.01, -0.22], [0.02, -0.22]]],
	"^": [[[-0.20, 1.15], [0.0, 1.34]], [[0.0, 1.34], [0.21, 1.15]]], "+": [[[-0.05, 0.90], [0.10, 0.96], [0.13, 1.14]]],
}


## Như hình fen gửi: BÁNH MÌ đỏ, PATÊ xanh dương, THỊT NƯỚNG nâu đỏ nét mảnh hơn. Cách viết: chữ cái rồi tới các dấu của nó.
static func _lettering(k: RefCounted) -> void:
	_write(k, ["B", "A/", "N", "H", "", "M", "I`"], Vector2(-0.80, 0.545), 0.190, 0.040, PAINT_RED, 0.0)
	_write(k, ["P", "A", "T", "E^"], Vector2(0.235, 0.525), 0.175, 0.034, PAINT_BLUE, 0.02)
	_write(k, ["T", "H", "I.", "T", "", "N", "U+", "O+/", "N", "G"], Vector2(-0.52, 0.275), 0.140, 0.021, PAINT_BROWN, 0.012)


static func _write(k: RefCounted, letters: Array, at: Vector2, size: float, thick: float, color: Color, slope: float) -> void:
	var x := 0.0
	var n := 0
	for word in letters:
		if word == "":
			x += 0.36
			continue
		var g: Array = GLYPHS[word[0]]
		var hop := 0.035 * sin(n * 2.1 + 0.6)   # chữ viết tay: cao thấp hơi lệch
		var strokes: Array = g[1].duplicate()
		for m in word.substr(1):
			var from: float = g[0] if m == "+" else g[0] / 2.0
			if m == "/" and word.contains("+"):
				from -= 0.05
			for s in MARKS[m]:
				strokes.append(s.map(func(p): return [p[0] + from, p[1]]))
		for s in strokes:
			var line: Array = s.map(func(p): return Vector2(at.x + (x + p[0]) * size, at.y + (p[1] + hop + slope * n) * size))
			_stroke(k, line, thick, color, n)
			n += 1
		n += 1
		x += g[0] + (0.34 if word.contains("+") else 0.23)


## Một nét cọ: dải uốn theo các điểm, hai đầu tròn, bề ngang hơi run tay.
static func _stroke(k: RefCounted, line: Array, thick: float, color: Color, seed_by: int) -> void:
	var z := Z - 0.0065 + 0.0002 * (seed_by % 5)
	var left: Array = []
	var right: Array = []
	for i in line.size():
		var a: Vector2 = line[maxi(0, i - 1)]
		var b: Vector2 = line[mini(line.size() - 1, i + 1)]
		var side := (b - a).normalized().orthogonal() * thick * 0.5 * (1.0 + 0.13 * sin(i * 2.7 + seed_by * 1.9))
		left.append(line[i] + side)
		right.append(line[i] - side)
	for i in line.size() - 1:
		_flat(k, [right[i], right[i + 1], left[i + 1], left[i]], z, color)
	for e in [0, line.size() - 1]:
		var pts: Array = []
		for i in 8:
			pts.append(line[e] + Vector2(cos(TAU * i / 8.0), sin(TAU * i / 8.0)) * thick * 0.49)
		_flat(k, pts, z, color)


static func _flat(k: RefCounted, pts: Array, z: float, color: Color) -> void:
	var area := 0.0
	for i in pts.size():
		area += (pts[i] as Vector2).cross(pts[(i + 1) % pts.size()])
	if area < 0.0:
		pts = pts.duplicate()
		pts.reverse()
	_fan(k, pts.map(func(p): return Vector3(p.x, p.y, z)), color)


## Bảng tên trên nóc tủ. Tên dài thì chữ tự nhỏ lại cho vừa.
static func _name_board(root: Node3D, text: String) -> void:
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.9
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 128).x
	var size := minf(0.30 / 128.0, NAME_WIDTH / maxf(1.0, wide))
	for back in [false, true]:   # mặt trước và mặt sau đều có tên
		var l := Label3D.new()
		l.name = "TenQuanSau" if back else "TenQuan"
		l.text = text
		l.font = font
		l.font_size = 128
		l.outline_size = 0
		l.pixel_size = size
		l.modulate = PAINT_RED.darkened(0.08)
		l.shaded = true
		l.double_sided = false
		l.position = Vector3(0, (CASE_TOP + 0.045 + TOP) / 2.0, -(Z + 0.009) if back else Z + 0.009)
		l.rotation.y = PI if back else 0.0
		root.add_child(l)


# ---------- đồ trong tủ ----------

static func _goods() -> RefCounted:
	var k := Kit.new()
	Cart._box(k, Vector3(0, FLOOR + 0.004, 0), Vector3(X * 2 - 0.08, 0.008, Z * 2 - 0.08), INOX.darkened(0.12), 0.0)
	Cart._box(k, Vector3(0, SHELF - 0.008, -0.03), Vector3(X * 2 - 0.08, 0.014, Z * 2 - 0.16), Color(0.74, 0.86, 0.88), 0.2)
	Cart._box(k, Vector3(-0.05, SHELF - 0.034, 0.20), Vector3(1.10, 0.026, 0.030), Color(1.0, 1.0, 0.97), 0.0)   # đèn tuýp
	# kệ trên: bánh mì, bên trái ổ nhỏ xếp ngay ngắn, bên phải ổ to chất đống
	for col in 7:
		for row in 3:
			_loaf(k, Vector3(-0.90 + col * 0.105 + 0.02 * (row % 2), SHELF + 0.043 + row * 0.078, 0.05 + 0.02 * sin(col * 2.0 + row)), 0.36, 0.049, 0.04 * sin(col * 3.1 + row * 1.7), 0.0)
	for b in [[-0.06, 0, 0.12, 1.35], [0.16, 0, 0.16, 1.1], [0.38, 0, 0.12, 1.5], [0.60, 0, 0.17, 1.2], [0.83, 0, 0.12, 1.4], [0.04, 0, -0.08, 1.4], [0.48, 0, -0.10, 1.2], [0.76, 0, -0.08, 1.5],
			[0.05, 1, 0.09, 1.0], [0.27, 1, 0.10, 1.45], [0.50, 1, 0.09, 1.1], [0.74, 1, 0.09, 1.5], [0.18, 2, 0.06, 1.3], [0.42, 2, 0.05, 1.0], [0.63, 2, 0.06, 1.35]]:
		_loaf(k, Vector3(b[0], SHELF + 0.052 + b[1] * 0.088, b[2]), 0.27, 0.060, b[3], 0.12 * sin(b[0] * 20.0))
	_lower(k)
	return k


static func _loaf(k: RefCounted, p: Vector3, length: float, r: float, turn: float, tip: float) -> void:
	var b := Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, tip)
	var crust := Cart.CRUST.lightened(0.05 * sin(p.x * 31.0 + p.y * 17.0)).darkened(0.02)
	k.add(Kit.sphere(0.5, 8, 4), Transform3D(b * Basis.from_scale(Vector3(r * 2.1, r * 1.75, length)), p), crust, 0.4)
	var cut := QuadMesh.new()   # đường rạch
	cut.size = Vector2(r * 0.55, length * 0.52)
	k.add(cut, Transform3D(b * Basis(Vector3.UP, 0.22) * Basis(Vector3.RIGHT, -PI / 2.0), p + b * Vector3(0, r * 0.885, 0)), Color(0.98, 0.83, 0.55), 0.0)


static func _lower(k: RefCounted) -> void:
	var y := FLOOR + 0.008
	# thau bơ có muỗng, hũ ớt, hũ tương
	k.lathe([Vector2(0.066, 0), Vector2(0.082, 0.115), Vector2(0.088, 0.118), Vector2(0.076, 0.105), Vector2(0.0, 0.108)], [Color(0.80, 0.86, 0.84), Color(0.90, 0.94, 0.92), Color(0.90, 0.94, 0.92), Color(0.96, 0.84, 0.50)], 12, Kit.at(Vector3(-0.85, y, 0.0)), 0.35)
	for q in [Vector3(-0.87, 0.12, 0.02), Vector3(-0.83, 0.125, -0.02), Vector3(-0.85, 0.135, 0.0)]:
		k.add(Kit.sphere(0.034, 7, 3), Kit.at(q + Vector3(0, y, 0)), Color(0.98, 0.87, 0.55), 0.2)
	Vehicles.tube(k, Transform3D.IDENTITY, Vector3(-0.83, y + 0.12, 0), Vector3(-0.77, y + 0.235, 0.0), 0.007, Cart.WOOD, 0.25)
	Cart._jar(k, Vector3(-0.70, y, 0.06), 0.044, 0.165, Color(0.82, 0.22, 0.13), Color(0.88, 0.30, 0.22))
	Cart._jar(k, Vector3(-0.70, y, -0.10), 0.044, 0.165, Color(0.90, 0.45, 0.16), Color(0.88, 0.30, 0.22))
	# khối chả vuông có dấu mộc hồng
	for b in [[-0.545, 0, 0.0], [-0.365, 0, 0.01], [-0.555, 1, -0.01], [-0.360, 1, 0.0]]:
		var at := Vector3(b[0], y + 0.062 + b[1] * 0.124, b[2])
		Cart._box(k, at, Vector3(0.165, 0.118, 0.20), Color(0.96, 0.80, 0.66) if b[1] == 1 else Color(0.95, 0.74, 0.62), 0.4)
		_oval(k, at + Vector3(0, 0, 0.102), Vector2(0.052, 0.030), Color(0.88, 0.42, 0.42))
		_oval(k, at + Vector3(0, 0, 0.1035), Vector2(0.040, 0.020), Color(0.97, 0.80, 0.72))
	# giò, chả cuốn nằm quay mặt cắt ra ngoài
	for r in [[-0.205, 0.130, 0.056, 0], [-0.085, 0.130, 0.058, 1], [0.045, 0.138, 0.066, 2], [-0.145, 0.225, 0.050, 1]]:
		_roll(k, Vector3(r[0], y + r[1], 0.0), r[2], r[3])
	for x in [-0.205, -0.085]:   # chả lụa trắng xếp chồng bên dưới
		for i in 4:
			k.lathe([Vector2(0.046, 0.0), Vector2(0.050, 0.004), Vector2(0.050, 0.016), Vector2(0.0, 0.019)], [Color(0.90, 0.84, 0.72), Color(0.97, 0.92, 0.82), Color(0.98, 0.94, 0.86)], 9, Kit.at(Vector3(x, y + i * 0.019, 0.0)), 0.25)
	# giò gói lá chuối dựng đứng, buộc lạt đỏ
	for g in [[0.035, 0.06], [0.145, 0.07], [0.255, 0.06], [0.090, -0.07], [0.205, -0.07]]:
		var at := Kit.at(Vector3(g[0], y, g[1]))
		k.lathe([Vector2(0.044, 0.0), Vector2(0.049, 0.008), Vector2(0.049, 0.150), Vector2(0.040, 0.166), Vector2(0.0, 0.170)], [Color(0.22, 0.42, 0.20), Color(0.27, 0.50, 0.23), Color(0.34, 0.58, 0.28), Color(0.40, 0.64, 0.33)], 9, at, 0.4)
		for h in [0.045, 0.110]:
			k.lathe([Vector2(0.0505, h - 0.005), Vector2(0.0505, h + 0.005)], [Color(0.86, 0.40, 0.28)], 9, at, 0.0)
	# núi chà bông
	for i in 30:
		var a := i * 2.39996
		var r := 0.170 * sqrt((i + 0.5) / 30.0)
		var lump := 0.038 + 0.010 * sin(i * 3.7)
		k.add(Kit.sphere(lump, 5, 3), Transform3D(Basis(Vector3.UP, a), Vector3(0.52 + cos(a) * r * 1.05, y + 0.030 + 0.205 * (1.0 - r / 0.175), sin(a) * r * 1.1)), Color(0.90, 0.66, 0.34).lightened(0.05 + 0.05 * sin(i * 2.2)), 0.0)
	k.lathe([Vector2(0.20, 0.0), Vector2(0.10, 0.14), Vector2(0.0, 0.20)], [Color(0.84, 0.57, 0.26)], 9, Kit.at(Vector3(0.52, y, 0)), 0.0)
	# hũ sa tế, chai tương
	Cart._jar(k, Vector3(0.80, y, 0.05), 0.042, 0.13, Color(0.87, 0.42, 0.14), Color(0.92, 0.92, 0.90))
	for c in [[0.79, -0.09, Color(0.90, 0.48, 0.14)], [0.89, -0.03, Color(0.80, 0.19, 0.12)]]:
		k.lathe([Vector2(0.033, 0), Vector2(0.035, 0.12), Vector2(0.013, 0.155), Vector2(0.008, 0.195), Vector2(0, 0.197)], [c[2], c[2].lightened(0.1), Color(0.95, 0.82, 0.35)], 8, Kit.at(Vector3(c[0], y, c[1])), 0.35)
	# hàng hộp phô mai tròn dựng nghiêng phía trước (hoa văn chung, không theo hãng nào)
	for i in 10:
		var at := Transform3D(Basis(Vector3.BACK, 0.10 * sin(i * 2.3)) * Basis(Vector3.RIGHT, PI / 2.0 - 0.32), Vector3(-0.83 + i * 0.183, y + 0.068, 0.255))
		k.lathe([Vector2(0.070, -0.012), Vector2(0.070, 0.012), Vector2(0.060, 0.013), Vector2(0.0, 0.013)], [Color(0.30, 0.48, 0.78), Color(0.95, 0.96, 0.95), Color(0.60, 0.80, 0.92) if i % 2 == 0 else Color(0.62, 0.82, 0.46)], 14, at, 0.4)
		for spot in [[0.012, -0.006, 0.030, Color(0.82, 0.18, 0.13)], [-0.030, 0.020, 0.019, Color(0.36, 0.62, 0.28)], [0.030, 0.026, 0.013, Color(0.97, 0.95, 0.88)]]:
			k.lathe([Vector2(spot[2], 0.0), Vector2(0.0, 0.0012)], [spot[3]], 7, at * Kit.at(Vector3(spot[0], 0.0138, spot[1])), 0.0)


static func _oval(k: RefCounted, at: Vector3, r: Vector2, color: Color) -> void:
	var pts: Array = []
	for i in 10:
		pts.append(at + Vector3(cos(TAU * i / 10.0) * r.x, sin(TAU * i / 10.0) * r.y, 0))
	_fan(k, pts, color)


## Khoanh giò nằm dọc theo z, mặt cắt quay ra trước.
static func _roll(k: RefCounted, p: Vector3, r: float, kind: int) -> void:
	var skin: Color = [Color(0.94, 0.72, 0.56), Color(0.90, 0.60, 0.46), Color(0.78, 0.20, 0.17)][kind]
	var meat: Color = [Color(0.97, 0.84, 0.72), Color(0.96, 0.76, 0.68), Color(0.96, 0.72, 0.66)][kind]
	k.lathe([Vector2(r, 0.0), Vector2(r, 0.19), Vector2(r * 0.86, 0.194), Vector2(r * 0.52, 0.194), Vector2(r * 0.34, 0.194), Vector2(0.0, 0.194)],
		[skin, skin.darkened(0.08), meat, skin.lerp(meat, 0.35), meat], 12, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), p + Vector3(0, 0, -0.09)), 0.35)


## Rổ sắt treo hông phải đựng ngò, hành lá.
static func _herbs(k: RefCounted) -> void:
	var c := Vector3(X + 0.125, 1.20, 0.12)
	var h := Vector3(0.095, 0.0, 0.12)
	for y in [0.0, 0.075, 0.15]:
		var ring := [c + Vector3(-h.x, y, -h.z), c + Vector3(h.x, y, -h.z), c + Vector3(h.x, y, h.z), c + Vector3(-h.x, y, h.z)]
		for i in 4:
			Vehicles.tube(k, Transform3D.IDENTITY, ring[i], ring[(i + 1) % 4], 0.0045, INOX.darkened(0.35), 0.0)
	for i in 10:
		var t := i / 10.0 * 4.0
		var side := int(t)
		var corner := [Vector3(-h.x, 0, -h.z), Vector3(h.x, 0, -h.z), Vector3(h.x, 0, h.z), Vector3(-h.x, 0, h.z)]
		var at: Vector3 = c + (corner[side] as Vector3).lerp(corner[(side + 1) % 4], t - side)
		Vehicles.tube(k, Transform3D.IDENTITY, at, at + Vector3(0, 0.15, 0), 0.0035, INOX.darkened(0.35), 0.0)
	for i in 11:   # cọng trắng xanh bên dưới, chùm lá phía trên
		var a := i * 2.39996
		var r := 0.075 * sqrt((i + 0.5) / 11.0)
		var foot := c + Vector3(cos(a) * r, 0.01, sin(a) * r * 1.2)
		var head := foot + Vector3(cos(a) * r * 0.6, 0.20 + 0.03 * sin(i * 1.9), sin(a) * r * 0.7)
		Vehicles.tube(k, Transform3D.IDENTITY, foot, head, 0.006, Color(0.72, 0.84, 0.52), 0.0)
	for i in 26:   # lá ngò: chùm lá nhỏ dày, xoè tròn, vài chùm rủ ra ngoài
		var a := i * 2.39996
		var up := 1.0 - (i + 0.5) / 26.0 * 1.25
		var r := sqrt(maxf(0.0, 1.0 - up * up))
		var at := c + Vector3(cos(a) * r * 0.135, 0.225 + up * 0.115, sin(a) * r * 0.175)
		k.add(Kit.sphere(0.036 + 0.008 * sin(i * 2.3), 5, 2), Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, 0.5 * sin(i * 1.7)) * Basis.from_scale(Vector3(1.25, 0.65, 0.95)), at), LEAF[(i * 7) % 3], 0.22)


# ---------- kính ----------

static func _glass(root: Node3D) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pane := Color(0.78, 0.92, 0.96, 0.09)
	var shine := Color(1, 1, 1, 0.17)
	var x := X - 0.03
	var z := Z - 0.012
	Cart._quad(st, [Vector3(-x, FLOOR, z), Vector3(x, FLOOR, z), Vector3(x, CASE_TOP, z), Vector3(-x, CASE_TOP, z)], pane)
	for s in [-1.0, 1.0]:
		Cart._quad(st, [Vector3(s * (X - 0.012), FLOOR, -z), Vector3(s * (X - 0.012), FLOOR, z), Vector3(s * (X - 0.012), CASE_TOP, z), Vector3(s * (X - 0.012), CASE_TOP, -z)], pane)
	for q in [[-0.88, 0.13], [-0.70, 0.05], [0.30, 0.11], [0.47, 0.04]]:   # vệt sáng chéo
		Cart._quad(st, [Vector3(q[0], FLOOR, z + 0.002), Vector3(q[0] + q[1], FLOOR, z + 0.002), Vector3(q[0] + q[1] + 0.34, CASE_TOP, z + 0.002), Vector3(q[0] + 0.34, CASE_TOP, z + 0.002)], shine)
	var mi := MeshInstance3D.new()
	mi.name = "Kinh"
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


# ---------- mái sau xe ----------

## Bạt sọc cuộn gọn ở mép nóc phía sau; mưa thì đầu bếp căng ra che chỗ đứng nấu, có hai cọc chống.
## t: 0 = cuộn, 1 = căng hết. Trả [lưới, lưới viền].
static func awning_mesh(t: float) -> Array:
	var k := Kit.new()
	const N := 12
	var half := lerpf(X - 0.02, AWNING.end.x, t)
	var hinge := Vector2(-Z - 0.02, TOP + 0.05)   # z, cao
	var far := Vector2(lerpf(-Z - 0.085, AWNING.position.y, t), lerpf(TOP - 0.005, 1.70, t))
	var roll := lerpf(0.082, 0.026, t)
	for i in N:
		var tone: Color = STRIPES[[0, 1, 2, 1][i % 4]]
		var x0 := lerpf(-1.0, 1.0, float(i) / N)
		var x1 := lerpf(-1.0, 1.0, float(i + 1) / N)
		var rows := 4
		for j in rows:
			var a := _drape(hinge, far, float(j) / rows, t)
			var b := _drape(hinge, far, float(j + 1) / rows, t)
			var w0 := lerpf(X - 0.02, half, float(j) / rows)
			var w1 := lerpf(X - 0.02, half, float(j + 1) / rows)
			var p := [Vector3(x0 * w0, a.y, a.x), Vector3(x1 * w0, a.y, a.x), Vector3(x1 * w1, b.y, b.x), Vector3(x0 * w1, b.y, b.x)]
			Cart._sheet(k, p[0], p[1], p[2], p[3], tone, 0.6)
			var low := Vector3(0, -0.012, 0)
			Cart._sheet(k, p[3] + low, p[2] + low, p[1] + low, p[0] + low, tone.darkened(0.32), 0.0)
		k.lathe([Vector2(roll, 0.0), Vector2(roll, (x1 - x0) * half)], [tone.darkened(0.04)], 12, Transform3D(Basis(Vector3.BACK, -PI / 2.0), Vector3(x0 * half, far.y - roll * 0.4, far.x)), 0.5)
	for s in [-1.0, 1.0]:   # đầu cuộn bạt: vòng xoáy
		k.lathe([Vector2(roll, 0.0), Vector2(roll * 0.72, 0.003), Vector2(roll * 0.45, 0.003), Vector2(0.0, 0.004)], [STRIPES[1].darkened(0.1), STRIPES[0], STRIPES[1].darkened(0.1)], 12,
			Transform3D(Basis(Vector3.BACK, -s * PI / 2.0), Vector3(s * half, far.y - roll * 0.4, far.x)), 0.3)
		if t > 0.05:
			Vehicles.tube(k, Transform3D.IDENTITY, Vector3(s * (half - 0.07), 0.0, far.x + 0.05), Vector3(s * (half - 0.07), far.y, far.x + 0.05), 0.017, INOX.darkened(0.08), 0.5)
	var whole := k.build(false, true)
	k.indices = Cart._bold(k)
	return [whole, k.build(false, true)]


## Điểm thứ u (0..1) trên tấm bạt: hơi võng ở giữa.
static func _drape(a: Vector2, b: Vector2, u: float, t: float) -> Vector2:
	return a.lerp(b, u) + Vector2(0, -0.05 * t * sin(u * PI))
