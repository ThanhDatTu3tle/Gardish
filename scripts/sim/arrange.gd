## Sắp xếp quán: dời / xoay xe bánh mì, bếp nướng, rổ bánh, bàn ra món, bàn ghế. Luật: docs/03-LUAT-CHOI.md mục 6.1.
## Vị trí lưu ở state.layout = { id món: { x, y, rot } } (mét, rot = góc xoay, độ); món chưa dời thì theo data/layouts.json.
## Hình học (chỗ mặc định, vùng chiếm chỗ, vật cản) nằm ở floor.gd.
extends RefCounted

const Floor := preload("res://scripts/sim/floor.gd")
const Result := preload("res://scripts/sim/result.gd")

const CELL := 0.5     ## một ô lưới vẽ trên sàn
const STEP := 0.25    ## vật hít theo nửa ô


## Mọi món dời được: xe, bếp, rổ, bàn ra món rồi tới các bàn.
static func ids(g) -> Array:
	return Floor.prop_ids(g) + Floor.tables(g).map(func(t): return t.id)


## Vùng được đặt đồ.
static func area(g) -> Rect2:
	var a: Array = Floor.layout(g).area
	return Rect2(a[0], a[1], a[2] - a[0], a[3] - a[1])


## Chỗ trống bắt buộc trước cửa (lối vào + khách đứng chờ). Cửa nằm ngoài vùng đặt đồ (quán lề đường) thì không cần: rỗng.
## Vùng này phải được bỏ khỏi lưới khi vẽ, để người chơi thấy ô nào là đặt được ô đó.
static func door_zone(g) -> Rect2:
	var door := Floor.vec(Floor.layout(g).door)
	return Rect2(door.x - 2.6, door.y - 0.35, 4.4, 0.9) if area(g).has_point(door) else Rect2()


## Hít góc trên-trái của món vào lưới nửa ô.
static func snap(g, id: String, pos: Vector2, rot: int) -> Vector2:
	var corner: Vector2 = Floor.footprint(g, id, pos, rot).position
	var base := area(g).position
	return pos + base + ((corner - base) / STEP).round() * STEP - corner


## Như snap() nhưng giữ món nằm trọn trong lưới (dùng khi đang kéo: tới mép thì dừng).
static func fit(g, id: String, pos: Vector2, rot: int) -> Vector2:
	var at := snap(g, id, pos, rot)
	var a := area(g)
	var r: Rect2 = Floor.footprint(g, id, at, rot)
	var room := ((a.size - r.size) / STEP + Vector2.ONE * 0.001).floor() * STEP   # góc trên-trái xa nhất còn nằm trên lưới
	return at + (r.position - a.position).clamp(Vector2.ZERO, room.max(Vector2.ZERO)) - (r.position - a.position)


## Bàn đang có khách (hoặc khách đang đi tới) thì không dời được.
static func locked(g, id: String) -> bool:
	return g.state.restaurant.parties.any(func(p): return p.table == id)


## Đặt món ở đây được không. Trả khoá lý do, rỗng = được.
static func blocker(g, id: String, pos: Vector2, rot: int) -> String:
	var why := _bump(g, id, pos, rot)
	return why if why != "" else _path_blocker(g, id, pos, rot)


static func _bump(g, id: String, pos: Vector2, rot: int) -> String:
	if not ids(g).has(id):
		return "arrange.unknown"
	if locked(g, id):
		return "arrange.guests"
	if not area(g).grow(0.01).encloses(Floor.footprint(g, id, pos, rot)):
		return "arrange.outside"
	var door := door_zone(g)
	var mine := Floor.corners(Floor.foot(g, id).grow(-0.01), pos, rot)
	if door.has_area() and Floor.overlap(mine, Floor.corners(door, Vector2.ZERO, 0)):
		return "arrange.door"
	for other in ids(g):
		if other != id:
			var o := Floor.place_of(g, other)
			if Floor.overlap(mine, Floor.corners(Floor.foot(g, other).grow(-0.01), o.pos, o.rot)):
				return "arrange.overlap"
	return ""


## Đặt vào mà làm bàn nào đó (hoặc chỗ lấy món) hết đường tới thì không cho.
static func _path_blocker(g, id: String, pos: Vector2, rot: int) -> String:
	var before := Floor.unreachable(g)
	var saved := _layout(g)
	var trial := saved.duplicate()
	trial[id] = _entry(pos, rot)
	g.state.layout = trial
	var after := Floor.unreachable(g)
	g.state.layout = saved
	return "arrange.no_path" if after > before else ""


## Chỗ đặt được gần `pos` nhất trong bán kính (mét); Vector2.INF nếu không có.
static func nearest(g, id: String, pos: Vector2, rot: int, radius: float) -> Vector2:
	var n := int(radius / STEP)
	var spots: Array = []
	var from := snap(g, id, pos, rot)
	for dx in range(-n, n + 1):
		for dy in range(-n, n + 1):
			var v := from + Vector2(dx, dy) * STEP
			if v.distance_to(pos) <= radius:
				spots.append(v)
	spots.sort_custom(func(a, b): return a.distance_squared_to(pos) < b.distance_squared_to(pos))
	for v in spots:
		if blocker(g, id, v, rot) == "":
			return v
	return Vector2.INF


## Lệnh layout/move { item, x, y, rot }. Xoay tại chỗ bị vướng thì nhích sang chỗ trống gần nhất.
static func move(g, id: String, pos: Vector2, rot: int) -> Dictionary:
	rot = posmod(rot, 360)
	if not ids(g).has(id):
		return Result.fail("arrange.unknown")
	var turned: bool = rot != Floor.place_of(g, id).rot
	var at := pos if turned and rot % 90 != 0 else snap(g, id, pos, rot)   # xoay xéo thì xoay quanh tâm, không hít lưới lại kẻo món nhích dần
	var why := blocker(g, id, at, rot)
	if why != "" and why != "arrange.guests" and turned:
		var fit := nearest(g, id, pos, rot, CELL * 2.0)
		if fit != Vector2.INF:
			at = fit
			why = ""
	if why != "":
		return Result.fail(why)
	_layout(g)[id] = _entry(at, rot)
	return Result.ok({"x": at.x, "y": at.y, "rot": rot})


## Lệnh layout/reset: mọi món về chỗ mặc định (không bàn nào được có khách).
static func reset(g) -> Dictionary:
	for t in Floor.tables(g):
		if locked(g, t.id):
			return Result.fail("arrange.guests")
	g.state.layout = {}
	return Result.ok()


## Sau khi có thêm bàn hoặc đổi mặt bằng: mặt bằng mới thì bỏ chỗ cũ; bàn mới đè lên món đã dời thì tự tìm chỗ trống.
static func settle(g, new_floor: bool) -> void:
	if new_floor:
		g.state.layout = {}
	if _layout(g).is_empty():
		return
	var tables := Floor.tables(g)
	for id in _layout(g).keys():
		if not Floor.prop_ids(g).has(id) and not tables.any(func(t): return t.id == id):
			g.state.layout.erase(id)
	for t in tables:
		if _bump(g, t.id, t.pos, t.rot) == "arrange.overlap":
			var fit := nearest(g, t.id, t.pos, t.rot, 8.0)
			if fit != Vector2.INF:
				g.state.layout[t.id] = _entry(fit, t.rot)


## Vừa học món mở bếp nướng / bàn hấp: chỗ mặc định đang bị món khác chiếm thì đặt vào chỗ trống gần nhất.
static func welcome(g, recipe: String) -> void:
	_find_room(g, Floor.prop_ids(g).filter(func(id): return Floor.PROPS[id].get("dishes", []).has(recipe)))


## Vừa mua ghế đá: chỗ mặc định vướng đồ đã dời tới thì tìm chỗ trống.
static func welcome_bench(g) -> void:
	_find_room(g, ["bench"])


## Món nào vướng ở chỗ mặc định thì đặt vào chỗ trống gần nhất.
static func _find_room(g, list: Array) -> void:
	for id in list:
		var p := Floor.place_of(g, id)
		if _bump(g, id, p.pos, p.rot) != "":
			var fit := nearest(g, id, p.pos, p.rot, 8.0)
			if fit != Vector2.INF:
				_layout(g)[id] = _entry(fit, p.rot)


static func _layout(g) -> Dictionary:
	if not g.state.has("layout"):
		g.state.layout = {}
	return g.state.layout


static func _entry(pos: Vector2, rot: int) -> Dictionary:
	return {"x": snappedf(pos.x, 0.001), "y": snappedf(pos.y, 0.001), "rot": rot}
