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


func test_every_weather_has_a_look() -> void:
	var View := load("res://scripts/view/weather_view.gd")
	for id in content().weathers:
		check(View.LOOKS.has(id), "thiếu hình cho thời tiết %s" % id)
		check(View.LOOKS[id].size() == 9, id)
		eq(View.LOOKS[id][5] > 0.0, content().weathers[id].get("rain", false) or id == "snow", "%s: mưa rơi khớp với luật" % id)


func test_umbrella_covers_guests_and_stays_light() -> void:
	var U := load("res://scripts/view/umbrella.gd")
	var Floor := load("res://scripts/sim/floor.gd")
	for seats in [2, 4]:
		for i in seats:
			check(Floor.seat_offset(i, seats).length() + 0.28 <= U.RADIUS + 0.01, "đầu khách bàn %d lọt ra ngoài dù" % seats)
	check(U.SLOTS.size() >= 3, "đủ chỗ cất cho 3 bàn của Quán lề đường")
	var tris := 0
	for mesh in [U.stand_mesh(), U.fold_mesh(), U.top_mesh()]:
		tris += mesh.surface_get_array_index_len(0) / 3
	check(tris <= 1400, "dù quá nặng: %d" % tris)


func test_every_cart_skin_builds() -> void:
	var Shop := load("res://scripts/sim/shop.gd")
	var kits := {"inox": load("res://scripts/view/cart_inox.gd"), "go": load("res://scripts/view/cart.gd")}
	for id in Shop.SKINS:
		var cart: Node3D = kits[id].build("Bánh mì Tu3tle")
		var tris: int = load("res://scripts/view/cart.gd").triangles(cart)
		check(tris > 3000 and tris <= 11000, "%s: %d tam giác" % [id, tris])
		for t in [0.0, 0.5, 1.0]:
			eq(kits[id].awning_mesh(t).size(), 2, id)
		cart.free()
	var inox: Node3D = kits.inox.build("Bánh mì Tên Dài Mười Sáu C")
	var fresh: Array = kits.inox.make()
	for i in 4:
		eq(load(kits.inox.BAKED % i).surface_get_array_len(0), fresh[i].surface_get_array_len(0), "đã sửa cart_inox.gd thì chạy lại scripts/dev/bake_cart.gd")
	var label: Label3D = inox.get_node("TenQuan")
	var wide: float = label.font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x * label.pixel_size
	check(wide <= kits.inox.NAME_WIDTH + 0.01, "tên dài vẫn nằm gọn trong bảng")
	inox.free()
