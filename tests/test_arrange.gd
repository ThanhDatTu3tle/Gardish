extends "res://tests/test_case.gd"
## Sắp xếp quán: dời, xoay, luật đặt, lưu lại (docs/03 mục 6.1).

const Floor := preload("res://scripts/sim/floor.gd")
const Arrange := preload("res://scripts/sim/arrange.gd")
const Customers := preload("res://scripts/sim/customers.gd")
const Save := preload("res://scripts/sim/save.gd")
const Bot := preload("res://scripts/sim/bot.gd")


func _move(g, id: String, x: float, y: float, rot := 0) -> Dictionary:
	return g.dispatch({"type": "layout/move", "item": id, "x": x, "y": y, "rot": rot})


func test_default_layout_is_legal() -> void:
	var g = new_game()
	for t in content().tiers.values() if content().tiers is Dictionary else content().tiers:
		if int(t.rank) == 1:
			g.state.tables = t.tables.duplicate()
	eq(Floor.unreachable(g), 0, "từ cửa tới được mọi chỗ")
	for id in Arrange.ids(g):
		var p := Floor.place_of(g, id)
		eq(Arrange._bump(g, id, p.pos, p.rot), "", "chỗ mặc định của " + id)


func test_every_item_moves_and_snaps() -> void:
	var g = new_game()
	var spots := {"pass": [1.0, 3.2], "basket": [-2.0, 2.0], "grill": [-2.1, 0.6], "cart": [0.6, 0.3], "pair_1": [5.6, -1.2]}
	for id in spots:
		ok(_move(g, id, spots[id][0], spots[id][1]), id)
		var p := Floor.place_of(g, id)
		check(p.pos.distance_to(Vector2(spots[id][0], spots[id][1])) < 0.2, "%s tới gần chỗ thả" % id)
		var c: Vector2 = (Floor.footprint(g, id, p.pos, p.rot).position - Arrange.area(g).position) / Arrange.STEP
		check(c.distance_to(c.round()) < 0.02, "%s nằm đúng lưới" % id)
	eq(Floor.unreachable(g), 0)


func test_bad_places_are_refused() -> void:
	var g = new_game()
	var before: Vector2 = Floor.place_of(g, "grill").pos
	fails(_move(g, "grill", 0.8, -0.6), "arrange.overlap")
	fails(_move(g, "grill", -9.0, 0.0), "arrange.outside")
	fails(_move(g, "grill", 0.0, 4.6), "arrange.outside")
	fails(_move(g, "bo_xe", 0.0, 0.0), "arrange.unknown")
	eq(Floor.place_of(g, "grill").pos, before, "thả hỏng thì đứng yên")
	check(g.state.layout.is_empty(), "không lưu chỗ hỏng")


func test_table_with_guests_is_locked() -> void:
	var g = new_game()
	g.state.minute = 400
	var p: Dictionary = Customers.spawn(g, "table")
	fails(_move(g, p.table, 5.6, -1.2), "arrange.guests")
	fails(g.dispatch({"type": "layout/reset"}), "arrange.guests")
	ok(_move(g, "grill", -2.1, 0.6), "món khác vẫn dời được")


func test_rotation_turns_seats_and_footprint() -> void:
	var g = new_game()
	g.state.tables = {"four": 1}
	ok(_move(g, "four_1", 4.0, 1.5, 1))
	var t: Dictionary = Floor.tables(g)[0]
	var r := Floor.footprint(g, t.id, t.pos, t.rot)
	check(absf(r.size.x - 1.84) < 0.01 and absf(r.size.y - 1.68) < 0.01, "vùng chiếm chỗ xoay theo: %s" % r.size)
	for i in 4:
		check(absf(absf(Floor.seat_pos(t, i).x - t.pos.x) - Floor.SEAT_Z) < 0.01, "ghế %d sang hai bên" % i)
	ok(_move(g, "four_1", t.pos.x, t.pos.y, 4), "xoay đủ vòng")
	eq(Floor.tables(g)[0].rot, 0)


func test_cannot_wall_off_a_table() -> void:
	var g = new_game()
	g.state.tables = {"pair": 1}
	ok(_move(g, "pair_1", 6.5, -1.5))   # góc trong cùng, sát rào: chỉ còn lối bên trái
	eq(Floor.unreachable(g), 0, "đứng bên trái bàn được")
	check(Floor.service_spot(g, "pair_1").x < 6.0, "bồi bàn đứng bên trái, không đứng trong rào")
	g.state.layout["pass"] = {"x": 5.0, "y": 0.6, "rot": 0}   # hai món quây kín góc: xe ngang phía trái, bàn ra món phía trước
	g.state.layout["basket"] = {"x": 6.4, "y": 0.3, "rot": 0}
	eq(Arrange.blocker(g, "cart", Vector2(4.6, -1.4), 1), "arrange.no_path")
	eq(g.state.layout.size(), 3, "thử chỗ không làm đổi bố cục")


func test_layout_survives_save_and_old_saves_load() -> void:
	var g = new_game()
	ok(_move(g, "grill", -2.1, 0.6, 1))
	var r: Dictionary = Save.from_text(content(), Save.to_text(g))
	check(r.ok, "tải lại được")
	eq(Floor.place_of(r.game, "grill").pos, Floor.place_of(g, "grill").pos)
	eq(Floor.place_of(r.game, "grill").rot, 1)
	var old: Dictionary = JSON.parse_string(Save.to_text(new_game()))
	old.erase("layout")
	old.version = 1
	r = Save.from_text(content(), JSON.stringify(old))
	check(r.ok and r.game.state.layout == {}, "ván cũ được nâng lên bản mới")


func test_new_table_finds_a_free_place() -> void:
	var g = new_game()
	g.state.tables = {"pair": 1}
	ok(_move(g, "pair_1", 5.8, 1.3))   # đúng chỗ mặc định của bàn thứ hai
	g.state.tables = {"pair": 2}
	Arrange.settle(g, false)
	var a: Array = Floor.tables(g)
	check(a[0].pos.distance_to(a[1].pos) > 0.8, "bàn mới không đè bàn cũ")
	Arrange.settle(g, true)
	check(g.state.layout.is_empty(), "mặt bằng mới thì xếp lại từ đầu")


func test_shop_still_runs_after_rearranging() -> void:
	var g = new_game()
	ok(_move(g, "pass", 1.0, 3.2))
	ok(_move(g, "grill", -2.1, 0.6))
	ok(_move(g, "cart", 0.6, 0.6))
	ok(_move(g, "pair_1", 5.6, -1.2, 1))
	while g.state.phase == "open":
		Bot.play(g)
		g.tick(1.0)
	check(int(g.state.restaurant.stats.served) > 5, "phục vụ được %d nhóm" % int(g.state.restaurant.stats.served))


## Lưới vẽ tới đâu là đặt được tới đó: ô trống trong lưới không bao giờ bị cấm vì lý do người chơi không thấy.
func test_every_visible_cell_is_usable() -> void:
	var g = new_game()
	var a := Arrange.area(g)
	for id in ["basket", "cart"]:
		var foot := Floor.footprint(g, id, Vector2.ZERO, 0)
		var y := a.position.y
		while y + foot.size.y <= a.end.y + 0.01:
			var x := a.position.x
			while x + foot.size.x <= a.end.x + 0.01:
				var why := Arrange._bump(g, id, Vector2(x, y) - foot.position, 0)
				check(why == "" or why == "arrange.overlap", "%s ở (%.2f, %.2f): %s" % [id, x, y, why])
				x += Arrange.STEP
			y += Arrange.STEP


func test_dragging_stops_at_the_edge() -> void:
	var g = new_game()
	for id in Arrange.ids(g):
		for rot in 2:
			for far in [Vector2(-50, -50), Vector2(50, 50), Vector2(50, -50), Vector2(-50, 50)]:
				var at := Arrange.fit(g, id, far, rot)
				var why := Arrange._bump(g, id, at, rot)
				check(why == "" or why == "arrange.overlap", "%s xoay %d kéo về %s: %s" % [id, rot, far, why])
