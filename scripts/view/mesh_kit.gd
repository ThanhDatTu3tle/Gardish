extends RefCounted
## Gộp nhiều khối cơ bản thành MỘT lưới (ít lần vẽ). Màu nằm ở màu đỉnh; alpha của màu = độ dày viền (0 = không viền).
## Dùng với vật liệu Furniture.toon(Color.WHITE, ...). Có xương thì mỗi khối bám cứng vào một xương.

var verts := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var bones := PackedInt32Array()
var weights := PackedFloat32Array()
var indices := PackedInt32Array()


func add(mesh: PrimitiveMesh, xf: Transform3D, color: Color, outline := 1.0, bone := 0) -> void:
	var a := mesh.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var base := verts.size()
	var nb := xf.basis.inverse().transposed()
	var c := color.srgb_to_linear()
	c.a = outline
	for i in v.size():
		verts.append(xf * v[i])
		normals.append((nb * n[i]).normalized())
		colors.append(c)
		bones.append_array([bone, 0, 0, 0])
		weights.append_array([1.0, 0.0, 0.0, 0.0])
	for i in idx:
		indices.append(base + i)


## Thêm lưới từ GLB và tô theo bộ phận. paint(khung của mảnh rời, số tam giác của mảnh, tâm tam giác, pháp tuyến) -> Color,
## toạ độ theo model gốc; alpha = độ dày viền, alpha âm = bỏ tam giác đó.
## cuts: các mặt phẳng (toạ độ model) cắt đôi tam giác để ranh giới màu thẳng; quiet: lưới nhận các tam giác không viền (alpha = 0).
func add_model(mesh: Mesh, xf: Transform3D, paint: Callable, cuts: Array = [], quiet: RefCounted = null) -> void:
	var a := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	# hàn đỉnh trùng chỗ rồi gom thành các mảnh rời
	var ids := {}
	var up := PackedInt32Array()
	var at_v := PackedInt32Array()
	for p in v:
		var key := Vector3i((p * 5000.0).round())
		if not ids.has(key):
			ids[key] = up.size()
			up.append(up.size())
		at_v.append(ids[key])
	for t in range(0, idx.size(), 3):
		for e in [1, 2]:
			up[_root(up, at_v[idx[t]])] = _root(up, at_v[idx[t + e]])
	var boxes := {}
	var counts := {}
	for t in range(0, idx.size(), 3):
		var r := _root(up, at_v[idx[t]])
		if not boxes.has(r):
			boxes[r] = AABB(v[idx[t]], Vector3.ZERO)
			counts[r] = 0
		counts[r] += 1
		for e in 3:
			boxes[r] = (boxes[r] as AABB).expand(v[idx[t + e]])
	for p in cuts:   # chỉ cắt mảnh lớn: mảnh nhỏ luôn một màu
		idx = _cut(v, n, idx, p, func(t: int) -> bool: return counts[_root(up, at_v[t])] > 200, at_v)
	var nb := xf.basis.inverse().transposed()
	var made := {}
	for t in range(0, idx.size(), 3):
		var r := _root(up, at_v[idx[t]])
		var mid := (v[idx[t]] + v[idx[t + 1]] + v[idx[t + 2]]) / 3.0
		var flat := (v[idx[t + 2]] - v[idx[t]]).cross(v[idx[t + 1]] - v[idx[t]]).normalized()
		var c: Color = paint.call(boxes[r], counts[r], mid, flat)
		if c.a < 0.0:
			continue
		var lin := c.srgb_to_linear()
		var to: RefCounted = quiet if quiet and c.a <= 0.0 else self
		for e in 3:
			var i := idx[t + e]
			var key := [i, c]
			if not made.has(key):
				made[key] = to.verts.size()
				to.verts.append(xf * v[i])
				to.normals.append((nb * n[i]).normalized())
				to.colors.append(lin)
				to.bones.append_array([0, 0, 0, 0])
				to.weights.append_array([1.0, 0.0, 0.0, 0.0])
			to.indices.append(made[key])


## Cắt các tam giác nằm vắt qua mặt phẳng; thêm đỉnh vào v, n và trả về chỉ số mới.
static func _cut(v: PackedVector3Array, n: PackedVector3Array, idx: PackedInt32Array, plane: Plane, wanted: Callable, piece: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		if not wanted.call(idx[t]):
			out.append_array([idx[t], idx[t + 1], idx[t + 2]])
			continue
		var above: Array = []
		var below: Array = []
		for e in 3:
			var i := idx[t + e]
			var j := idx[t + (e + 1) % 3]
			var di := plane.distance_to(v[i])
			var dj := plane.distance_to(v[j])
			(above if di >= 0.0 else below).append(i)
			if (di >= 0.0) != (dj >= 0.0):
				var w := di / (di - dj)
				v.append(v[i].lerp(v[j], w))
				n.append(n[i].lerp(n[j], w).normalized())
				piece.append(piece[i])
				above.append(v.size() - 1)
				below.append(v.size() - 1)
		for side in [above, below]:
			for e in range(1, side.size() - 1):
				out.append_array([side[0], side[e], side[e + 1]])
	return out


static func _root(up: PackedInt32Array, i: int) -> int:
	while up[i] != i:
		up[i] = up[up[i]]   # rút ngắn đường đi, không thì chuỗi dài làm chậm hẳn
		i = up[i]
	return i


## Nhập thêm mọi khối của một Kit khác.
func append(other: RefCounted) -> void:
	var base := verts.size()
	verts.append_array(other.verts)
	normals.append_array(other.normals)
	colors.append_array(other.colors)
	bones.append_array(other.bones)
	weights.append_array(other.weights)
	for i in other.indices:
		indices.append(base + i)


## Khối tròn xoay quanh trục y. profile: các điểm (bán kính, cao) đi từ đáy ngoài lên miệng rồi vòng vào trong;
## colors: màu từng đoạn (thiếu thì lấy màu cuối). Mỗi đoạn rõ cạnh, quanh thân bo mềm.
func lathe(profile: Array, colors_by_part: Array, seg: int, xf := Transform3D.IDENTITY, outline := 1.0) -> void:
	for k in profile.size() - 1:
		var p: Vector2 = profile[k]
		var q: Vector2 = profile[k + 1]
		var flat := Vector2(q.y - p.y, p.x - q.x).normalized()
		var c: Color = (colors_by_part[mini(k, colors_by_part.size() - 1)] as Color).srgb_to_linear()
		c.a = outline
		var base := verts.size()
		for i in seg + 1:
			var a := TAU * i / seg
			var dir := Vector3(sin(a), 0, cos(a))
			for e in [p, q]:
				verts.append(xf * (dir * e.x + Vector3.UP * e.y))
				normals.append((xf.basis * (dir * flat.x + Vector3.UP * flat.y)).normalized())
				colors.append(c)
				bones.append_array([0, 0, 0, 0])
				weights.append_array([1.0, 0.0, 0.0, 0.0])
		for i in seg:
			var b := base + i * 2
			if p.x > 0.0:
				indices.append_array([b, b + 1, b + 2])
			if q.x > 0.0:
				indices.append_array([b + 2, b + 1, b + 3])


## Khối đùn theo x từ hình cắt ngang (các điểm Vector2(z, y) đi vòng quanh, lõm cũng được), dày `width`, vát mép hai đầu `bevel` mét.
## Đoạn cong (gãy dưới 40°) thì bo mềm, góc gắt thì rõ cạnh.
func extrude(profile: Array, width: float, color: Color, xf := Transform3D.IDENTITY, outline := 1.0, bevel := 0.0) -> void:
	var pts := PackedVector2Array(profile)
	if not Geometry2D.is_polygon_clockwise(pts):
		pts.reverse()
	var n := pts.size()
	var out: Array[Vector2] = []   # pháp tuyến ngoài của từng cạnh i -> i + 1
	for i in n:
		var d := pts[(i + 1) % n] - pts[i]
		out.append(Vector2(-d.y, d.x).normalized())
	if Geometry2D.is_point_in_polygon((pts[0] + pts[1]) / 2.0 + out[0] * 0.0005, pts):
		for i in n:
			out[i] = -out[i]
	var c := color.srgb_to_linear()
	c.a = outline
	var half := width / 2.0
	var inner := PackedVector2Array()
	for i in n:
		var a := out[(i + n - 1) % n]
		var m := (a + out[i]).normalized()
		inner.append(pts[i] - m * bevel / maxf(0.5, m.dot(out[i])))
	for i in n:
		var j := (i + 1) % n
		var na := (out[(i + n - 1) % n] + out[i]).normalized() if out[(i + n - 1) % n].dot(out[i]) > 0.76 else out[i]
		var nb := (out[j] + out[i]).normalized() if out[j].dot(out[i]) > 0.76 else out[i]
		_quad(xf, [_at(-half + bevel, pts[i]), _at(half - bevel, pts[i]), _at(half - bevel, pts[j]), _at(-half + bevel, pts[j])], [_at(0, na), _at(0, na), _at(0, nb), _at(0, nb)], c)
		if bevel > 0.0:
			for s in [-1.0, 1.0]:
				_quad(xf, [_at(s * (half - bevel), pts[i]), _at(s * half, inner[i]), _at(s * half, inner[j]), _at(s * (half - bevel), pts[j])],
					[_at(s, na), _at(s, na), _at(s, nb), _at(s, nb)], c)
	var tri := Geometry2D.triangulate_polygon(inner)
	for s in [-1.0, 1.0]:
		var base := verts.size()
		for p in inner:
			_vertex(xf, _at(s * half, p), Vector3(s, 0, 0), c)
		for t in range(0, tri.size(), 3):
			_corner(base + tri[t], base + tri[t + 1], base + tri[t + 2])


static func _at(x: float, p: Vector2) -> Vector3:
	return Vector3(x, p.y, p.x)


func _vertex(xf: Transform3D, p: Vector3, nrm: Vector3, linear: Color) -> void:
	verts.append(xf * p)
	normals.append((xf.basis * nrm).normalized())
	colors.append(linear)
	bones.append_array([0, 0, 0, 0])
	weights.append_array([1.0, 0.0, 0.0, 0.0])


func _quad(xf: Transform3D, p: Array, nrm: Array, linear: Color) -> void:
	var base := verts.size()
	for i in 4:
		_vertex(xf, p[i], nrm[i], linear)
	_corner(base, base + 1, base + 2)
	_corner(base, base + 2, base + 3)


## Thêm một tam giác, tự xếp thứ tự đỉnh cho mặt quay theo pháp tuyến.
func _corner(a: int, b: int, c: int) -> void:
	var face := (verts[c] - verts[a]).cross(verts[b] - verts[a])
	indices.append_array([a, b, c] if face.dot(normals[a] + normals[b] + normals[c]) >= 0.0 else [a, c, b])


func triangles() -> int:
	return indices.size() / 3


## crisp: khối có cạnh sắc (pháp tuyến tách ở mép). Ghi thêm pháp tuyến trung bình vào CUSTOM0 để viền không bị hở ở mép.
## uv: hàm (vị trí, màu tuyến tính) -> Vector2; tam giác nằm vắt qua đường nối u = 0|1 được tách đỉnh (seam = false: u chạy liên tục, không tách).
func build(skinned := false, crisp := false, uv := Callable(), seam := true) -> ArrayMesh:
	var uvs := PackedVector2Array()
	if uv.is_valid():
		for i in verts.size():
			uvs.append(uv.call(verts[i], colors[i]))
		for t in range(0, indices.size() if seam else 0, 3):
			var hi := maxf(uvs[indices[t]].x, maxf(uvs[indices[t + 1]].x, uvs[indices[t + 2]].x))
			for e in 3:
				var i := indices[t + e]
				if hi - uvs[i].x > 0.5:
					indices[t + e] = verts.size()
					verts.append(verts[i])
					normals.append(normals[i])
					colors.append(colors[i])
					uvs.append(uvs[i] + Vector2(1, 0))
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = verts
	a[Mesh.ARRAY_NORMAL] = normals
	a[Mesh.ARRAY_COLOR] = colors
	a[Mesh.ARRAY_INDEX] = indices
	if uv.is_valid():
		a[Mesh.ARRAY_TEX_UV] = uvs
	if skinned:
		a[Mesh.ARRAY_BONES] = bones
		a[Mesh.ARRAY_WEIGHTS] = weights
	var m := ArrayMesh.new()
	var flags := 0
	if crisp:
		a[Mesh.ARRAY_CUSTOM0] = _smooth_normals()
		flags = Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, flags)
	return m


func _smooth_normals() -> PackedFloat32Array:
	var sums := {}
	for i in verts.size():
		var key := Vector3i((verts[i] * 10000.0).round())
		sums[key] = sums.get(key, Vector3.ZERO) + normals[i]
	var out := PackedFloat32Array()
	for v in verts:
		var n: Vector3 = (sums[Vector3i((v * 10000.0).round())] as Vector3).normalized()
		out.append_array([n.x, n.y, n.z])
	return out


# ---------- khối cơ bản, số mặt thấp ----------

static func sphere(radius: float, seg := 12, rings := 6) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = seg
	m.rings = rings
	return m


static func capsule(radius: float, height: float, seg := 10, rings := 2) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = maxf(height, radius * 2.0)
	m.radial_segments = seg
	m.rings = rings
	return m


static func cone(top: float, bottom: float, height: float, seg := 16) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = seg
	m.rings = 1
	return m


static func at(pos: Vector3, scale := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_scale(scale), pos)
