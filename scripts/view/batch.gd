extends Node3D
## Vẽ gộp nhiều vật giống nhau (ghế, món ăn, chậu cây...) bằng MultiMesh: cả lô chỉ tốn 3 lần vẽ (thân, viền, bóng).
## Bộ vẽ Mobile của Godot không tự gộp MeshInstance3D, nên vật lặp lại nhiều phải đi qua đây.
## Mỗi vật là một Node3D rỗng ("cọc"): dời / xoay / ẩn / xoá cọc thì hình đi theo.

const Furniture := preload("res://scripts/view/furniture.gd")

var mm := MultiMesh.new()
var local := Transform3D.IDENTITY     ## vị trí lưới so với cọc
var pegs: Array[Node3D] = []
var last: Array[Transform3D] = []


func setup(mesh: Mesh, color: Color, height: float, local_xf := Transform3D.IDENTITY, thin := Furniture.NOT_PROP) -> void:
	local = local_xf
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	var body := MultiMeshInstance3D.new()
	body.multimesh = mm
	body.material_override = Furniture.toon(color, height, 0.0, thin)
	add_child(body)
	var o := MultiMeshInstance3D.new()
	o.multimesh = mm
	Furniture.make_outline(o, color, 0.0, thin)
	add_child(o)


func add(peg: Node3D) -> void:
	pegs.append(peg)


func _process(_delta: float) -> void:
	sync()


func sync() -> void:
	var alive: Array[Node3D] = []
	for p in pegs:
		if is_instance_valid(p) and not p.is_queued_for_deletion():
			alive.append(p)
	pegs = alive
	if mm.instance_count != pegs.size():
		mm.instance_count = pegs.size()   # đổi số lượng là mất dữ liệu cũ: ghi lại hết
		last.clear()
		last.resize(pegs.size())
		last.fill(Transform3D(Basis(), Vector3.INF))
	for i in pegs.size():
		var xf := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
		if pegs[i].is_visible_in_tree():
			xf = pegs[i].global_transform * local
		if xf != last[i]:
			last[i] = xf
			mm.set_instance_transform(i, xf)
