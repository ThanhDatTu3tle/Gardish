extends "res://tests/test_case.gd"
## Sắp xếp quán: dời, xoay, luật đặt, lưu lại (docs/03 mục 6.1).

const Floor := preload("res://scripts/sim/floor.gd")
const Arrange := preload("res://scripts/sim/arrange.gd")
const Customers := preload("res://scripts/sim/customers.gd")
const Save := preload("res://scripts/sim/save.gd")
const Bot := preload("res://scripts/sim/bot.gd")


## Ván dùng bố cục chung default@1 (xe ở giữa phía trong) để toạ độ trong các test bên dưới khỏi phụ thuộc bố cục riêng của xe bánh mì.
func _plain():
	var g = new_game()
	g.state.line = "vn_hutieu"
	g.state.menu.unlocked.append("banh_mi_thit_nuong")   # có bếp nướng để thử dời
	return g


func _move(g, id: String, x: float, y: float, rot := 0) -> Dictionary:
	return g.dispatch({"type": "layout/move", "item": id, "x": x, "y": y, "rot": rot})


func test_default_layout_is_legal() -> void:
	var g = new_game()
	for t in content().tiers.values() if content().tiers is Dictionary else content().tiers:
		if int(t.rank) == 1:
			g.state.tables = t.tables.duplicate()
	g.state.menu.unlocked.append_array(["banh_mi_thit_nuong", "banh_bao", "ha_cao"])   # đủ bếp nướng, bàn hấp
	eq(Floor.unreachable(g), 0, "từ cửa tới được mọi chỗ")
	for id in Arrange.ids(g):
		var p := Floor.place_of(g, id)
		eq(Arrange._bump(g, id, p.pos, p.rot), "", "chỗ mặc định của " + id)


func test_every_item_moves_and_snaps() -> void:
	var g = _plain()
	var spots := {"pass": [1.0, 3.2], "basket": [-2.0, 2.0], "grill": [-2.1, 0.6], "cart": [0.6, 0.3], "pair_1": [5.6, 3.4]}
	for id in spots:
		ok(_move(g, id, spots[id][0], spots[id][1]), id)
		var p := Floor.place_of(g, id)
		check(p.pos.distance_to(Vector2(spots[id][0], spots[id][1])) < 0.2, "%s tới gần chỗ thả" % id)
		var c: Vector2 = (Floor.footprint(g, id, p.pos, p.rot).position - Arrange.area(g).position) / Arrange.STEP
		check(c.distance_to(c.round()) < 0.02, "%s nằm đúng lưới" % id)
	eq(Floor.unreachable(g), 0)


func test_bad_places_are_refused() -> void:
	var g = _plain()
	var before: Vector2 = Floor.place_of(g, "grill").pos
	fails(_move(g, "grill", 0.8, -0.6), "arrange.overlap")
	fails(_move(g, "grill", -9.0, 0.0), "arrange.outside")
	fails(_move(g, "grill", 0.0, 4.6), "arrange.outside")
	fails(_move(g, "bo_xe", 0.0, 0.0), "arrange.unknown")
	eq(Floor.place_of(g, "grill").pos, before, "thả hỏng thì đứng yên")
	check(g.state.layout.is_empty(), "không lưu chỗ hỏng")


func test_table_with_guests_is_locked() -> void:
	var g = _plain()
	g.state.minute = 400
	var p: Dictionary = Customers.spawn(g, "table")
	fails(_move(g, p.table, 5.6, -1.2), "arrange.guests")
	fails(g.dispatch({"type": "layout/reset"}), "arrange.guests")
	ok(_move(g, "grill", -2.1, 0.6), "món khác vẫn dời được")


func test_rotation_turns_seats_and_footprint() -> void:
	var g = _plain()
	g.state.tables = {"four": 1}
	ok(_move(g, "four_1", 4.0, 1.5, 90))
	var t: Dictionary = Floor.tables(g)[0]
	var r := Floor.footprint(g, t.id, t.pos, t.rot)
	check(absf(r.size.x - 1.84) < 0.01 and absf(r.size.y - 1.68) < 0.01, "vùng chiếm chỗ xoay theo: %s" % r.size)
	for i in 4:
		check(absf(absf(Floor.seat_pos(t, i).x - t.pos.x) - Floor.SEAT_Z) < 0.01, "ghế %d sang hai bên" % i)
	ok(_move(g, "four_1", t.pos.x, t.pos.y, 360), "xoay đủ vòng")
	eq(Floor.tables(g)[0].rot, 0)


func test_cannot_wall_off_a_table() -> void:
	var g = _plain()
	g.state.layout["stack"] = {"x": -1.8, "y": -1.8, "rot": 0}   # góc bừa bộn dẹp sang trái, khỏi chắn góc đang thử
	g.state.tables = {"pair": 1}
	ok(_move(g, "pair_1", 6.5, -1.5))   # góc trong cùng, sát rào: chỉ còn lối bên trái
	eq(Floor.unreachable(g), 0, "đứng bên trái bàn được")
	check(Floor.service_spot(g, "pair_1").x < 6.0, "bồi bàn đứng bên trái, không đứng trong rào")
	g.state.layout["pass"] = {"x": 5.0, "y": 0.6, "rot": 0}   # hai món quây kín góc: xe ngang phía trái, bàn ra món phía trước
	g.state.layout["basket"] = {"x": 6.4, "y": 0.3, "rot": 0}
	eq(Arrange.blocker(g, "cart", Vector2(4.6, -1.4), 90), "arrange.no_path")
	eq(g.state.layout.size(), 4, "thử chỗ không làm đổi bố cục")


func test_layout_survives_save_and_old_saves_load() -> void:
	var g = _plain()
	ok(_move(g, "grill", -2.1, 0.6, 90))
	var r: Dictionary = Save.from_text(content(), Save.to_text(g))
	check(r.ok, "tải lại được")
	eq(Floor.place_of(r.game, "grill").pos, Floor.place_of(g, "grill").pos)
	eq(Floor.place_of(r.game, "grill").rot, 90)
	var old: Dictionary = JSON.parse_string(Save.to_text(new_game()))
	old.erase("layout")
	old.version = 1
	r = Save.from_text(content(), JSON.stringify(old))
	check(r.ok and r.game.state.layout == {}, "ván cũ được nâng lên bản mới")
	old.layout = {"grill": {"x": -2.1, "y": 0.6, "rot": 1}}
	old.version = 2
	r = Save.from_text(content(), JSON.stringify(old))
	eq(Floor.place_of(r.game, "grill").rot, 90, "bản 2 ghi số lần xoay, bản 3 ghi độ")


func test_new_table_finds_a_free_place() -> void:
	var g = _plain()
	g.state.tables = {"pair": 1}
	ok(_move(g, "pair_1", 5.8, 1.3))   # đúng chỗ mặc định của bàn thứ hai
	g.state.tables = {"pair": 2}
	Arrange.settle(g, false)
	var a: Array = Floor.tables(g)
	check(a[0].pos.distance_to(a[1].pos) > 0.8, "bàn mới không đè bàn cũ")
	Arrange.settle(g, true)
	check(g.state.layout.is_empty(), "mặt bằng mới thì xếp lại từ đầu")


func test_shop_still_runs_after_rearranging() -> void:
	var g = _plain()
	ok(_move(g, "pass", 1.0, 3.2))
	ok(_move(g, "grill", -2.1, 0.6))
	ok(_move(g, "cart", 0.6, 0.6))
	ok(_move(g, "pair_1", 4.4, 1.9, 45))
	while g.state.phase == "open":
		Bot.play(g)
		g.tick(1.0)
	check(int(g.state.restaurant.stats.served) > 5, "phục vụ được %d nhóm" % int(g.state.restaurant.stats.served))


## Lưới vẽ tới đâu là đặt được tới đó: ô trống trong lưới không bao giờ bị cấm vì lý do người chơi không thấy.
func test_every_visible_cell_is_usable() -> void:
	var g = _plain()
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
	var g = _plain()
	for id in Arrange.ids(g):
		for rot in [0, 30, 45, 90, 135]:
			for far in [Vector2(-50, -50), Vector2(50, 50), Vector2(50, -50), Vector2(-50, 50)]:
				var at := Arrange.fit(g, id, far, rot)
				var why := Arrange._bump(g, id, at, rot)
				check(why == "" or why == "arrange.overlap", "%s xoay %d kéo về %s: %s" % [id, rot, far, why])


## Xoay xéo: hình chiếm chỗ xoay thật chứ không phình ra thành khung vuông bao quanh.
func test_slanted_items_use_their_real_shape() -> void:
	var g = _plain()
	g.state.tables = {"pair": 1}
	ok(_move(g, "pair_1", 4.0, 1.5, 45), "xoay 45")
	eq(Floor.place_of(g, "pair_1").rot, 45)
	var at: Vector2 = Floor.place_of(g, "pair_1").pos
	var box := Floor.footprint(g, "pair_1", at, 45)
	var tip := box.position + Vector2(0.15, 0.15)   # góc trống của khung bao
	eq(Arrange._bump(g, "basket", tip, 0), "", "rổ nằm lọt vào góc trống cạnh bàn xéo")
	ok(_move(g, "pair_1", at.x, at.y, 75), "xoay thêm 30")
	check(Floor.place_of(g, "pair_1").pos.distance_to(at) < 0.01, "xoay tại chỗ thì đứng yên")


## Bàn ra món kê sát rổ bánh: mặt trước bị chắn thì bồi bàn đứng phía kia, không báo hết đường (lỗi fen gặp 24/12).
func test_pass_stands_next_to_basket_by_default() -> void:
	var g = new_game()
	var p := Floor.place_of(g, "pass")
	var b := Floor.place_of(g, "basket")
	eq(Arrange.blocker(g, "pass", p.pos, p.rot), "", "chỗ mặc định hợp lệ")
	var gap: float = Floor.footprint(g, "pass", p.pos, p.rot).position.x - Floor.footprint(g, "basket", b.pos, b.rot).end.x
	check(absf(gap) < 0.03, "bàn ra món kê sát rổ bánh: hở %.2f m" % gap)
	check(Floor.pass_spot(g).x > p.pos.x, "bồi bàn đứng phía bàn khách để lấy món")


func test_pass_works_from_any_free_side() -> void:
	var g = new_game()
	for rot in [0, 90, 180, 270]:
		var why := Arrange.blocker(g, "pass", Vector2(1.75, 3.3) if rot % 180 == 90 else Vector2(1.95, 2.0), rot)
		eq(why, "", "bàn ra món xoay %d độ" % rot)
	ok(_move(g, "pass", 1.75, 3.3, 90))
	check(Floor.pass_spot(g).x > 1.75, "đứng phía không có rổ bánh")
	check(Floor.walkable(g, Floor.home_pos(g)), "chỗ đứng chờ không nằm trong đồ đạc")


## Góc bừa bộn (chồng bàn ghế, bình gas, thau chén, thùng thức ăn thừa): một món trang trí dời được; hình phải nằm lọt trong vùng chiếm chỗ.
func test_stack_is_a_movable_item() -> void:
	var g = new_game()
	check(Arrange.ids(g).has("stack"), "có trong danh sách dời được")
	var p := Floor.place_of(g, "stack")
	eq(Arrange.blocker(g, "stack", p.pos, p.rot), "", "chỗ mặc định hợp lệ")
	ok(_move(g, "stack", -1.0, 0.3, 30), "dời và xoay")
	var plain = _plain()
	p = Floor.place_of(plain, "stack")
	eq(Arrange.blocker(plain, "stack", p.pos, p.rot), "", "bố cục chung cũng đủ chỗ")
	var Stack := load("res://scripts/view/stack.gd")
	var pile: Mesh = load(Stack.MESH)
	for mesh in [pile, Stack.junk_mesh()]:
		var box: AABB = mesh.get_aabb()
		check(Floor.PROPS.stack.foot.encloses(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)), "hình thò ra ngoài vùng chiếm chỗ: %s" % box)
	check(pile.surface_get_array_index_len(0) / 3 <= 17000, "chồng bàn ghế quá nặng")
	check(Stack.junk_mesh().surface_get_array_index_len(0) / 3 <= 9200, "đồ cũ quá nặng")


## Bếp nướng, nồi hấp, xửng hấp: đầu game chưa có, học món nào mới có đồ của món đó (fen chốt 25/12).
func test_cooking_gear_comes_with_the_dish() -> void:
	var g = new_game()
	eq(g.state.menu.unlocked, ["banh_mi", "xoi_man"], "món đầu game")
	check(not Arrange.ids(g).has("grill") and not Arrange.ids(g).has("steam"), "đầu game chưa có bếp nướng, bàn hấp")
	fails(g.dispatch({"type": "menu/learn", "recipe": "banh_bao"}), "req.missing")
	g.state.level = 3
	g.state.money = 5000
	ok(g.dispatch({"type": "menu/learn", "recipe": "banh_bao"}))
	check(Arrange.ids(g).has("steam") and not Arrange.ids(g).has("grill"), "học bánh bao thì có bàn hấp")
	ok(g.dispatch({"type": "menu/learn", "recipe": "ha_cao"}))
	ok(g.dispatch({"type": "menu/learn", "recipe": "banh_mi_thit_nuong"}))
	check(Arrange.ids(g).has("grill"), "học bánh mì thịt nướng thì có bếp nướng")
	eq(Floor.unreachable(g), 0)
	eq(g.state.layout.size(), 0, "chỗ mặc định trống thì đứng đúng chỗ đó")


## Bánh mì nướng đường phố (cấp 2) cũng mở bếp nướng; học thêm món nướng thứ hai thì bếp vẫn đứng yên chỗ người chơi đã dời.
func test_street_grilled_bread_opens_the_grill() -> void:
	var g = new_game()
	g.state.level = 3
	g.state.money = 5000
	ok(g.dispatch({"type": "menu/learn", "recipe": "banh_mi_nuong"}))
	check(Arrange.ids(g).has("grill") and not Arrange.ids(g).has("steam"), "có bếp nướng, chưa có bàn hấp")
	var p := Floor.place_of(g, "grill")
	ok(_move(g, "grill", p.pos.x, p.pos.y, 90))
	var moved: Dictionary = Floor.place_of(g, "grill").duplicate()
	ok(g.dispatch({"type": "menu/learn", "recipe": "banh_mi_thit_nuong"}))
	eq(Floor.place_of(g, "grill"), moved, "bếp đứng yên")


func test_new_gear_avoids_moved_items() -> void:
	var g = new_game()
	g.state.level = 3
	g.state.money = 5000
	var spot: Vector2 = Floor.default_place(g, "steam").pos
	ok(_move(g, "pair_1", spot.x, spot.y))   # người chơi đã kê bàn đúng chỗ sẽ đặt bàn hấp
	ok(g.dispatch({"type": "menu/learn", "recipe": "ha_cao"}))
	var p := Floor.place_of(g, "steam")
	eq(Arrange.blocker(g, "steam", p.pos, p.rot), "", "bàn hấp tự tìm chỗ trống")
	check(p.pos.distance_to(spot) > 0.3, "không đè lên bàn khách")
	eq(Floor.unreachable(g), 0)


func test_steam_table_fits_its_footprint() -> void:
	var Steam := load("res://scripts/view/steam.gd")
	var room := Rect2(-Floor.STEAM_SIZE / 2.0, Floor.STEAM_SIZE)
	var tris := 0
	for part in [[Steam.pot_mesh(), Steam.POT_AT], [Steam.baskets_mesh(), Vector3.ZERO]]:
		var box: AABB = part[0].get_aabb()
		box.position += part[1]
		check(room.encloses(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)), "thò ra ngoài mặt bàn: %s" % box)
		tris += part[0].surface_get_array_index_len(0) / 3
	check(tris <= 9000, "đồ hấp quá nặng: %d" % tris)


## Ghế đá: mua rồi mới có, chỗ mặc định hợp lệ, không chặn lối, dời được, đủ chỗ ngồi đúng số trong dữ liệu.
func test_bench_is_a_movable_prop() -> void:
	var g = new_game()
	check(not Arrange.ids(g).has("bench"), "chưa mua thì chưa có")
	g.state.money = 1000
	for t in content().tiers.values() if content().tiers is Dictionary else content().tiers:
		if int(t.rank) == 1:
			g.state.tables = t.tables.duplicate()
	ok(g.dispatch({"type": "bench/buy"}))
	var p := Floor.place_of(g, "bench")
	eq(Arrange._bump(g, "bench", p.pos, p.rot), "", "chỗ mặc định của ghế đá")
	check(g.state.layout.is_empty(), "không vướng ai thì để đúng chỗ mặc định")
	eq(Floor.unreachable(g), 0, "ghế đá không chặn lối")
	eq(Floor.BENCH_SEATS.size(), int(content().balance.bench.seats), "đủ chỗ ngồi")
	for i in Floor.BENCH_SEATS.size():
		check(Floor.PROPS.bench.foot.has_point(Floor.bench_seat(i)), "ngồi trong ghế")
	ok(_move(g, "bench", 2.3, -2.1, 0), "dời ra sau xe")


## Mua ghế đá lúc chỗ mặc định đang có đồ khác: tự tìm chỗ trống.
func test_bench_finds_room() -> void:
	var g = new_game()
	g.state.money = 1000
	var spot := Floor.default_place(g, "bench")
	ok(_move(g, "pass", spot.pos.x, spot.pos.y, 0), "kê bàn ra món vào chỗ của ghế đá")
	ok(g.dispatch({"type": "bench/buy"}))
	var p := Floor.place_of(g, "bench")
	check(p.pos.distance_to(spot.pos) > 0.2, "né sang chỗ khác")
	eq(Arrange._bump(g, "bench", p.pos, p.rot), "")
