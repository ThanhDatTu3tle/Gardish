extends "res://tests/test_case.gd"
## Hình món ăn: đủ món hạng 1, không quá nặng, đĩa nằm gọn trên bàn và không đè khay gia vị.

const Dishes := preload("res://scripts/view/dishes.gd")
const Floor := preload("res://scripts/sim/floor.gd")
const Props := preload("res://scripts/view/props.gd")
const Furniture := preload("res://scripts/view/furniture.gd")


func test_every_rank_one_dish_has_a_look() -> void:
	for id in content().recipes:
		var r: Dictionary = content().recipes[id]
		if r.line == "vn_banhmi" and int(r.rank) == 1:
			check(Dishes.LIST.has(id), "món %s chưa có hình" % id)


func test_dishes_stay_light() -> void:
	for id in Dishes.LIST:
		var n: int = Dishes.food_mesh(id).get_faces().size() / 3
		check(n <= 1000, "%s nặng %d tam giác" % [id, n])


func test_plates_fit_on_the_table() -> void:
	for seats in [1, 2, 4, 6]:
		var spots: Array = []
		for i in seats:
			var s := Dishes.seat_spot(i, seats)
			var half := Floor.table_width(seats) / 2.0
			check(absf(s.x) + Dishes.PLATE_R * 0.8 < half + 0.02 and absf(s.z) + Dishes.PLATE_R < Floor.TABLE_DEPTH / 2.0 + 0.02, "bàn %d, ghế %d: đĩa lòi mép bàn %s" % [seats, i, s])
			check(Vector2(s.x - Props.tray_x(seats), s.z).length() > Dishes.PLATE_R + Props.TRAY_RADIUS - 0.03, "bàn %d, ghế %d: đĩa đè khay" % [seats, i])
			for o in spots:
				check(s.distance_to(o) > Dishes.PLATE_R * 2.0 - 0.01, "bàn %d: hai đĩa đè nhau" % seats)
			spots.append(s)
