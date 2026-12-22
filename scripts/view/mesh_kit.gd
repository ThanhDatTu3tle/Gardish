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


func triangles() -> int:
	return indices.size() / 3


func build(skinned := false) -> ArrayMesh:
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = verts
	a[Mesh.ARRAY_NORMAL] = normals
	a[Mesh.ARRAY_COLOR] = colors
	a[Mesh.ARRAY_INDEX] = indices
	if skinned:
		a[Mesh.ARRAY_BONES] = bones
		a[Mesh.ARRAY_WEIGHTS] = weights
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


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
