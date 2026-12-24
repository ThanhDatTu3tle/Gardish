extends "res://tests/test_case.gd"
## Bối cảnh phố cũ: giữ trong mức tải đã đặt (docs/03 mục 4.2), và mọi thứ của quán nằm trên vỉa hè.

const Street := preload("res://scripts/view/street.gd")
const Floor := preload("res://scripts/sim/floor.gd")


func test_street_stays_in_budget() -> void:
	var s: Node3D = Street.new()
	s._ready()
	s.get_node("Kenh")._ready()
	var tris := 0
	var draws := 0
	var heaviest := 0
	var canal := 0
	for c in s.get_children():
		var n := 0
		for mi in c.find_children("*", "MeshInstance3D", true, false) + [c]:
			if mi is MeshInstance3D:
				n += (mi as MeshInstance3D).mesh.get_faces().size() / 3
				draws += 0 if String(c.name).begins_with("XeQua") or c.name == "Kenh" else 1
			elif mi is Label3D and c.name != "Kenh":
				draws += 1
		if String(c.name).begins_with("XeQua"):
			heaviest = maxi(heaviest, n)
		elif c.name == "Kenh":
			canal = n
		else:
			tris += n
	s.free()
	check(tris <= 48000, "phố quá nặng: %d tam giác" % tris)
	check(canal <= 16000, "cảnh kênh quá nặng: %d tam giác" % canal)   # chỉ vẽ khi camera nhìn tới
	check(draws <= 30, "phố quá nhiều lần vẽ: %d" % draws)
	check(heaviest <= 12500, "xe chạy qua quá nặng: %d tam giác" % heaviest)
	print("phố: %d tam giác, %d vật; kênh %d; xe nặng nhất %d" % [tris, draws, canal, heaviest])


## Cửa và mọi bàn của hạng 1 (đủ số bàn tối đa) nằm giữa bãi cỏ và rào đất trống, không tràn xuống đường.
func test_shop_fits_on_the_sidewalk() -> void:
	var c := Content.new()
	c.load_from()
	var g := Game.new(c, State.create(c, "vn_banhmi", 1))
	for t in (c.tiers.values() if c.tiers is Dictionary else c.tiers):
		if int(t.rank) == 1:
			g.state.tables = t.tables.duplicate()
	var door := Floor.vec(Floor.layout(g).door)
	check(door.y + 0.7 < Street.CURB - 0.3, "lối đi của khách tràn xuống đường")
	for t in Floor.tables(g):
		var half: float = Floor.table_half_x(t.seats) + 0.45
		check(t.pos.x - half > Street.SHOP_LEFT and t.pos.x + half < Street.SHOP_RIGHT, "bàn %s lấn ra ngoài quán" % t.id)
		check(t.pos.y + 1.2 < Street.CURB, "bàn %s tràn xuống đường" % t.id)
