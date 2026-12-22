extends "res://tests/test_case.gd"
## Đồ đặt trên bàn.

const Props := preload("res://scripts/view/props.gd")
const Floor := preload("res://scripts/sim/floor.gd")
const Furniture := preload("res://scripts/view/furniture.gd")


## Mâm gia vị nằm trọn trên mặt phẳng của một bàn đôi: không lòi ra mép, không bắc qua khe giữa hai bàn.
## Mặt bàn đo từ chính model, để đổi model bàn hay cỡ mâm mà lòi ra là biết liền.
func test_tray_sits_on_one_table() -> void:
	if not Furniture.available():
		return
	var batch: Node3D = Furniture.table_batch()
	var left := INF
	var right := -INF
	for v in (batch.mm.mesh as Mesh).get_faces():
		var p: Vector3 = batch.local * v
		if p.y > Furniture.TABLE_HEIGHT - 0.01:
			left = minf(left, p.x)
			right = maxf(right, p.x)
	batch.free()
	for seats in [2, 4, 6]:
		var n := Floor.table_modules(seats)
		var fits := false
		for i in n:
			var x: float = Props.tray_x(seats) - (i - (n - 1) / 2.0) * Floor.SEAT_GAP
			if x - Props.TRAY_RADIUS >= left + 0.02 and x + Props.TRAY_RADIUS <= right - 0.02:
				fits = true
		check(fits, "mâm lòi khỏi bàn %d" % seats)
