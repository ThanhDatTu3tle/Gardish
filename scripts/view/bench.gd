extends RefCounted
## Ghế đá chờ (món `bench` trong Floor.PROPS): hai cái ghế đá mài kê cạnh nhau, mỗi cái hai người ngồi. Nặn hết bằng code theo
## ảnh mẫu ngày 25/12: lưng tựa cuộn mép ra sau, mặt ngồi bẻ cong phía trước, chân lượn chữ S. Mặt ngồi cao 0,36 m như ghế nhựa.
## Mét; gốc ở sàn, giữa hai ghế, mặt trước nhìn +z. Hạt đá: assets/textures/pho/da-mai.png. Soi: model_view `--view=ghe_da`.

const Furniture := preload("res://scripts/view/furniture.gd")
const Kit := preload("res://scripts/view/mesh_kit.gd")
const Floor := preload("res://scripts/sim/floor.gd")

const LONG := 1.16            ## một ghế dài
const APART := 1.27           ## tâm hai ghế cách nhau
const STONE := Color(0.97, 0.95, 0.91)
const TEX := "res://assets/textures/pho/da-mai.png"

## Hình cắt ngang (z, y)
const SEAT := [Vector2(-0.205, 0.350), Vector2(-0.200, 0.318), Vector2(-0.185, 0.305), Vector2(0.165, 0.300), Vector2(0.185, 0.285), Vector2(0.200, 0.262),
	Vector2(0.222, 0.256), Vector2(0.243, 0.268), Vector2(0.250, 0.295), Vector2(0.243, 0.325), Vector2(0.222, 0.350), Vector2(0.190, 0.362), Vector2(-0.185, 0.362)]
const BACK := [Vector2(-0.118, 0.468), Vector2(-0.124, 0.452), Vector2(-0.145, 0.446), Vector2(-0.176, 0.452), Vector2(-0.184, 0.472), Vector2(-0.243, 0.735),
	Vector2(-0.262, 0.752), Vector2(-0.292, 0.752), Vector2(-0.308, 0.772), Vector2(-0.302, 0.800), Vector2(-0.270, 0.822), Vector2(-0.225, 0.826), Vector2(-0.200, 0.812), Vector2(-0.186, 0.785)]
const LEGS := [Vector2(0.178, 0.315), Vector2(0.200, 0.245), Vector2(0.192, 0.180), Vector2(0.172, 0.110), Vector2(0.178, 0.062), Vector2(0.212, 0.034), Vector2(0.216, 0.0),
	Vector2(0.112, 0.0), Vector2(0.098, 0.060), Vector2(0.104, 0.130), Vector2(0.112, 0.190), Vector2(0.090, 0.232), Vector2(0.045, 0.252), Vector2(-0.040, 0.252), Vector2(-0.085, 0.232), Vector2(-0.112, 0.180),
	Vector2(-0.136, 0.090), Vector2(-0.160, 0.0), Vector2(-0.268, 0.0), Vector2(-0.256, 0.034), Vector2(-0.222, 0.075), Vector2(-0.196, 0.170), Vector2(-0.180, 0.315)]
const POST := [Vector2(-0.098, 0.345), Vector2(-0.172, 0.640), Vector2(-0.238, 0.640), Vector2(-0.190, 0.345)]

static var _mesh: ArrayMesh
static var _mat: ShaderMaterial


## Một cái ghế.
static func mesh() -> ArrayMesh:
	if _mesh == null:
		var k := Kit.new()
		for s in [-1.0, 1.0]:
			var side := Kit.at(Vector3(s * (LONG / 2.0 - 0.20), 0, 0))
			k.extrude(LEGS, 0.115, STONE, side, 0.55, 0.012)
			k.extrude(POST, 0.115, STONE.darkened(0.03), side, 0.55, 0.010)
		k.extrude(SEAT, LONG, STONE, Transform3D.IDENTITY, 0.6, 0.014)
		k.extrude(BACK, LONG - 0.04, STONE, Transform3D.IDENTITY, 0.6, 0.014)
		_mesh = k.build(false, true, func(p: Vector3, _c: Color) -> Vector2: return Vector2(p.x + 0.6 * (p.y - p.z), p.y + p.z) / 0.6, false)
	return _mesh


## Cả bộ hai ghế, kê hơi lệch nhau cho tự nhiên.
static func build() -> Node3D:
	if _mat == null:
		_mat = Furniture.toon(Color.WHITE, 0.8).duplicate()
		_mat.set_shader_parameter("paint_tex", load(TEX))
		_mat.set_shader_parameter("foot_dark", 0.80)
	var root := Node3D.new()
	root.name = "GheDa"
	for i in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh()
		mi.transform = Transform3D(Basis(Vector3.UP, [0.015, -0.025][i]), Vector3((i - 0.5) * APART, 0, [0.0, 0.015][i]))
		Furniture.dress(mi, Color(1.0, 0.86, 0.76), 0.8)   # viền nâu ấm; mặt đá dùng vật liệu riêng ở dưới
		mi.material_override = _mat
		root.add_child(mi)
	return root
