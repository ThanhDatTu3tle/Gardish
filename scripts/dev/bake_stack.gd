extends SceneTree
## Dựng hai chồng ghế (cao, thấp) + một chồng bàn nhựa từ chính model bàn ghế trong quán, bỏ các mặt bị che kín bên trong, ghi ra assets/models/stack.res.
## Chạy lại khi đổi model bàn ghế hoặc các số bên dưới: godot --headless --path . --script res://scripts/dev/bake_stack.gd

const Furniture := preload("res://scripts/view/furniture.gd")
const Floor := preload("res://scripts/sim/floor.gd")
const Stack := preload("res://scripts/view/stack.gd")

const CHAIRS := [12, 7]        ## một chồng cao, một chồng thấp
const TABLES := 6
const CHAIR_STEP := Vector3(0, 0.062, 0.010)   ## cái trên cao hơn, nhích ra trước một chút (lưng ghế ngả)
const TABLE_STEP := Vector3(0, 0.060, 0)
const CHAIR_AT := [Vector3(-0.86, 0, -0.36), Vector3(-0.27, 0, -0.33)]   ## chỗ từng chồng ghế
const CHAIR_TURN := [-0.04, 0.09]
const TABLE_AT := Vector3(0.53, 0, -0.26)
const LOWER := 1000            ## số tam giác tối đa của một cái nằm dưới (cái trên cùng giữ nguyên)
const SHADE := 420             ## và của bản chỉ dùng để đổ bóng
const EYES := 72               ## số hướng nhìn thử, từ góc ngẩng thấp nhất của camera trở lên

var pos := PackedVector3Array()   ## chồng đang dựng: 3 đỉnh mỗi tam giác
var nor := PackedVector3Array()
var shade := PackedVector3Array()
var eyes: Array[Vector3] = []
var whole: TriangleMesh
var seen := PackedByteArray()
var out := SurfaceTool.new()
var out_shade := SurfaceTool.new()


func _initialize() -> void:
	for i in EYES:   # rải đều kiểu xoắn ốc tới thẳng đỉnh
		var y := lerpf(0.22, 0.98, (i + 0.5) / EYES)
		var a := i * 2.39996
		eyes.append(Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y)))
	out.begin(Mesh.PRIMITIVE_TRIANGLES)
	out_shade.begin(Mesh.PRIMITIVE_TRIANGLES)
	var s := Furniture.CHAIR_HEIGHT / Furniture.CHAIR_SRC.y
	for i in CHAIR_AT.size():
		_pile(Furniture.CHAIR_SCENE, Vector3.ONE * s, CHAIRS[i], CHAIR_STEP, 0.02, Furniture.slim)
		_stamp(Transform3D(Basis(Vector3.UP, CHAIR_TURN[i]), CHAIR_AT[i]), Furniture.CHAIR_COLOR)
	var size := Vector3(Floor.TABLE_DEPTH / Furniture.TABLE_SRC.x, Furniture.TABLE_HEIGHT / Furniture.TABLE_SRC.y, (Floor.SEAT_GAP - 0.01) / Furniture.TABLE_SRC.z)
	_pile(Furniture.TABLE_SCENE, size, TABLES, TABLE_STEP, 0.012, Furniture.table_slim)
	_stamp(Transform3D(Basis(), TABLE_AT), Furniture.TABLE_COLOR)
	out.index()
	var im := ImporterMesh.new()   # kèm bản nhẹ dần cho lúc nhìn xa, Godot tự đổi
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, out.commit_to_arrays())
	im.generate_lods(60.0, 25.0, [])
	var mesh := im.get_mesh()
	print("tổng %d tam giác, bản nhìn xa %s, hộp %s" % [mesh.surface_get_array_index_len(0) / 3, range(im.get_surface_lod_count(0)).map(func(i): return im.get_surface_lod_indices(0, i).size() / 3), mesh.get_aabb()])
	ResourceSaver.save(mesh, Stack.MESH, ResourceSaver.FLAG_COMPRESS)
	out_shade.index()
	ResourceSaver.save(out_shade.commit(), Stack.SHADE, ResourceSaver.FLAG_COMPRESS)
	whole = null
	quit()


## Xếp `count` cái lên nhau ở gốc toạ độ rồi dò mặt nào nhìn thấy được.
func _pile(path: String, size: Vector3, count: int, step: Vector3, wobble: float, slim: float) -> void:
	pos.clear()
	nor.clear()
	shade.clear()
	var src: Node = load(path).instantiate()
	var a: Array = (src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.surface_get_arrays(0)
	src.free()
	var lower := _fewer(a, LOWER)
	var rough := _fewer(a, SHADE)
	for i in count:
		var xf := Transform3D(Basis(Vector3.UP, wobble * sin(i * 2.3)) * Basis.from_scale(size), step * i)   # tay người xếp: lệch nhẹ
		var flip := xf.basis.inverse().transposed()
		for e in rough if i == 0 or i == count - 1 or i % 6 == 5 else PackedInt32Array():   # vài cái là đủ dáng bóng
			shade.append(xf * (a[Mesh.ARRAY_VERTEX][e] - a[Mesh.ARRAY_NORMAL][e] * slim))
		for e in a[Mesh.ARRAY_INDEX] if i == count - 1 else lower:
			var n: Vector3 = a[Mesh.ARRAY_NORMAL][e]
			var v: Vector3 = a[Mesh.ARRAY_VERTEX][e]
			var thin := n * slim   # làm ốm y như toon_prop.gdshader
			thin.y = minf(thin.y, 0.0) * smoothstep(0.08, 0.3, v.y)
			pos.append(xf * (v - thin))
			nor.append((flip * n).normalized())
	whole = TriangleMesh.new()
	whole.create_from_faces(pos)
	seen.resize(pos.size() / 3)
	seen.fill(0)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(_look, seen.size()))
	print("%s x%d: %d -> %d tam giác, bóng %d" % [path.get_file(), count, seen.size(), seen.count(1), shade.size() / 3])


## Tam giác thứ t có nhìn thấy được từ ít nhất một hướng không.
func _look(t: int) -> void:
	var a := pos[t * 3]
	var b := pos[t * 3 + 1]
	var c := pos[t * 3 + 2]
	var n := (c - a).cross(b - a).normalized()
	var mid := (a + b + c) / 3.0
	for p in [mid, mid.lerp(a, 0.8), mid.lerp(b, 0.8), mid.lerp(c, 0.8)]:
		for e in eyes:
			if n.dot(e) > 0.02 and whole.intersect_ray(p + n * 0.0008, e).is_empty():
				seen[t] = 1
				return


## Chép chồng vừa xếp ra chỗ `xf`.
func _stamp(xf: Transform3D, color: Color) -> void:
	out.set_color(color.srgb_to_linear())
	for t in seen.size():
		if seen[t] == 1:
			for k in 3:
				out.set_normal(xf.basis * nor[t * 3 + k])
				out.add_vertex(xf * pos[t * 3 + k])
	for p in shade:
		out_shade.add_vertex(xf * p)


## Bản giảm lưới có nhiều tam giác nhất mà không quá `most`.
func _fewer(a: Array, most: int) -> PackedInt32Array:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(60.0, 25.0, [])
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in im.get_surface_lod_count(0):
		idx = im.get_surface_lod_indices(0, i)
		if idx.size() / 3 <= most:
			break
	return idx
