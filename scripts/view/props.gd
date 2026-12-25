extends RefCounted
## Đồ vật nhỏ dựng bằng code (khối tròn xoay, thanh, hộp): nhẹ, sạch cạnh, không cần model GLB. Kích thước theo mét, gốc ở đáy giữa.

const Furniture := preload("res://scripts/view/furniture.gd")
const Floor := preload("res://scripts/sim/floor.gd")
const Kit := preload("res://scripts/view/mesh_kit.gd")

const TRAY_SIZE := 1.15   ## phóng nhẹ so với đời thật để tầm camera quán còn đọc được
const TRAY_RADIUS := 0.14 * TRAY_SIZE   ## vành mâm (mét)
const TRAY_MARGIN := 0.03   ## chừa từ mép mặt phẳng của bàn tới vành mâm

const STEEL := Color(0.60, 0.65, 0.70)
const STEEL_IN := Color(0.68, 0.72, 0.76)
const TUBE := Color(0.50, 0.60, 0.72)
const WOOD := Color(0.76, 0.52, 0.29)
const CUP := Color(0.88, 0.87, 0.84)
const SPOON := Color(0.90, 0.92, 0.95)

static var _tray: ArrayMesh


## Lô khay gia vị vẽ gộp; mỗi bàn một khay: tray_peg(batch, số ghế).
static func tray_batch() -> Node3D:
	var b: Node3D = load("res://scripts/view/batch.gd").new()
	b.call("setup", tray_mesh(), Color.WHITE, 0.6)
	return b


## Mâm luôn nằm trọn trên MỘT bàn đôi, sát một mép để chừa chỗ cho món ăn; không bắc qua khe giữa hai bàn.
## Bàn đôi: mép trái. Bàn 4: bàn trái, mép phía trong cho bốn người cùng với tới. Bàn 6: bàn giữa.
static func tray_x(seats: int) -> float:
	var side := Furniture.TABLE_TOP_HALF - TRAY_MARGIN - TRAY_RADIUS
	return -Floor.SEAT_GAP / 2.0 + side if Floor.table_modules(seats) == 2 else -side


## Khay ở góc bàn ra món: đầu bàn phía trong, chừa phần còn lại để món.
static func pass_tray_peg(batch: Node3D, top: float) -> Node3D:
	var peg := Node3D.new()
	peg.name = "KhayGiaVi"
	peg.position = Vector3(Floor.PASS_LENGTH / 2.0 - 0.17, top, -0.07)
	peg.scale = Vector3.ONE * TRAY_SIZE
	batch.call("add", peg)
	return peg


static func tray_peg(batch: Node3D, seats: int) -> Node3D:
	var peg := Node3D.new()
	peg.name = "KhayGiaVi"
	peg.position = Vector3(tray_x(seats), Furniture.TABLE_HEIGHT, 0)
	peg.scale = Vector3.ONE * TRAY_SIZE
	batch.call("add", peg)
	return peg


## Khay inox: ống đũa, ly muỗng, nước mắm, nước tương, tương ớt.
static func tray_mesh() -> ArrayMesh:
	if _tray != null:
		return _tray
	var k := Kit.new()
	k.lathe([Vector2(0.118, 0.0), Vector2(0.140, 0.020), Vector2(0.132, 0.022), Vector2(0.116, 0.007), Vector2(0.0, 0.007)],
		[STEEL, STEEL_IN, STEEL, STEEL_IN], 18, Transform3D.IDENTITY, 0.45)
	# ống đũa
	var tube := Vector3(0.0, 0.007, -0.052)
	k.lathe([Vector2(0.041, 0.0), Vector2(0.038, 0.010), Vector2(0.038, 0.098), Vector2(0.043, 0.100), Vector2(0.043, 0.112), Vector2(0.034, 0.112), Vector2(0.034, 0.090), Vector2(0.0, 0.090)],
		[TUBE, TUBE, TUBE, TUBE.lightened(0.15), TUBE.lightened(0.25), TUBE.darkened(0.3), TUBE.darkened(0.45)], 12, Kit.at(tube), 0.4)
	for i in 8:
		var a := TAU * i / 8.0 + 0.3
		var r := 0.012 if i % 3 == 0 else 0.023
		var foot := tube + Vector3(sin(a) * r, 0.088, cos(a) * r)
		var top := foot + Vector3(sin(a) * r * 1.1, 0.125 + 0.012 * sin(i * 2.4), cos(a) * r * 1.1)
		_stick(k, foot, top, 0.0075, WOOD.lightened(0.10 * (i % 3)), 0.18)
	# ly muỗng
	var cup := Vector3(-0.078, 0.007, 0.010)
	k.lathe([Vector2(0.023, 0.0), Vector2(0.029, 0.058), Vector2(0.032, 0.066), Vector2(0.026, 0.066), Vector2(0.024, 0.045), Vector2(0.0, 0.045)],
		[CUP, CUP.lightened(0.3), CUP.lightened(0.3), CUP.darkened(0.25), CUP.darkened(0.4)], 10, Kit.at(cup), 0.35)
	for i in 4:
		var a := TAU * i / 4.0 + 0.6
		var out := Vector3(sin(a), 0, cos(a))
		var foot := cup + out * 0.010 + Vector3.UP * 0.045
		var top := cup + out * 0.026 + Vector3.UP * (0.108 + 0.007 * (i % 2))
		_stick(k, foot, top, 0.006, SPOON.darkened(0.08), 0.16)
		var tilt := Basis(Quaternion(Vector3.UP, (top - foot).normalized())) * Basis(Vector3.UP, a)
		k.add(Kit.sphere(0.5, 8, 4), Transform3D(tilt * Basis.from_scale(Vector3(0.027, 0.040, 0.012)), top + Vector3.UP * 0.014), SPOON, 0.25)
	# ba chai: nước mắm, nước tương, tương ớt
	_bottle(k, Vector3(-0.012, 0.007, 0.082), 1.0, Color(0.84, 0.47, 0.14), Color(0.95, 0.93, 0.86))
	_bottle(k, Vector3(0.082, 0.007, -0.022), 1.12, Color(0.27, 0.14, 0.10), Color(0.24, 0.66, 0.30))
	_bottle(k, Vector3(0.064, 0.007, 0.050), 1.05, Color(0.78, 0.17, 0.11), Color(0.90, 0.25, 0.18))
	_tray = k.build(false, true)
	return _tray


static func _stick(k: RefCounted, from: Vector3, to: Vector3, width: float, color: Color, outline: float) -> void:
	var m := BoxMesh.new()
	m.size = Vector3(width, from.distance_to(to), width)
	k.add(m, Transform3D(Basis(Quaternion(Vector3.UP, (to - from).normalized())), (from + to) / 2.0), color, outline)


## Chai vai xuôi: ruột màu nước chấm, phần cổ nhạt hơn như thuỷ tinh, nắp màu, một vệt sáng vẽ sẵn.
static func _bottle(k: RefCounted, pos: Vector3, size: float, sauce: Color, cap: Color) -> void:
	var glass := sauce.lerp(Color(0.93, 0.90, 0.82), 0.45)
	k.lathe([Vector2(0.022, 0.0), Vector2(0.026, 0.006), Vector2(0.026, 0.062), Vector2(0.014, 0.084), Vector2(0.017, 0.084), Vector2(0.017, 0.106), Vector2(0.0, 0.109)],
		[sauce.darkened(0.2), sauce, glass, cap.darkened(0.2), cap, cap.lightened(0.2)], 8, Kit.at(pos, Vector3.ONE * size), 0.38)
	var shine := BoxMesh.new()
	shine.size = Vector3(0.004, 0.036, 0.002)
	var a := 0.55
	k.add(shine, Transform3D(Basis(Vector3.UP, a), pos + Vector3(sin(a) * 0.0262, 0.038, cos(a) * 0.0262) * size), sauce.lerp(Color.WHITE, 0.55), 0.0)
