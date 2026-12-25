## Mặt bằng trong lõi mô phỏng: danh sách bàn (từ số bàn đang có), vị trí (mét), ca làm việc.
## Đồ trong quán dời được (arrange.gd): chỗ thật = state.layout, chưa dời thì theo data/layouts.json.
extends RefCounted

const KIND_ORDER := ["six", "four", "pair", "single"]
const TAKEAWAY := "take"

## Món rời ngoài bàn ghế. from_pass: chỗ mặc định so với bàn ra món; foot: vùng chiếm chỗ khi sắp xếp (xe gồm cả chỗ đầu bếp đứng sau xe);
## solid: phần không đi xuyên được. Toạ độ theo món lúc chưa xoay, mặt trước nhìn +y (ra đường).
const PASS_LENGTH := 1.30   ## bàn ra món dài chừng này mét (hình: Cart.pass_table)
const STEAM_SIZE := Vector2(1.55, 0.80)   ## bàn hấp: dài, sâu (hình: view/steam.gd)
## dishes: chỉ có khi đã học một trong các món này (bếp nướng, bàn hấp). bought: chỉ có khi đã mua (khoá trong state).
const PROPS := {
	"cart": {"from_pass": Vector2(-0.2, -1.1), "foot": Rect2(-1.1, -1.1, 2.2, 1.55), "solid": Rect2(-1.2, -0.45, 2.4, 0.9)},
	"grill": {"from_pass": Vector2(-1.85, -1.0), "foot": Rect2(-0.5, -0.45, 1.0, 0.9), "solid": Rect2(-0.5, -0.45, 1.0, 0.9), "dishes": ["banh_mi_nuong", "banh_mi_thit_nuong"]},
	"steam": {"from_pass": Vector2(-3.2, -1.1), "foot": Rect2(-STEAM_SIZE / 2.0, STEAM_SIZE), "solid": Rect2(-STEAM_SIZE / 2.0, STEAM_SIZE), "dishes": ["banh_bao", "ha_cao"]},
	"basket": {"from_pass": Vector2(1.37, -0.98), "foot": Rect2(-0.46, -0.46, 0.92, 0.92), "solid": Rect2(-0.5, -0.45, 1.0, 0.9)},
	"pass": {"from_pass": Vector2.ZERO, "foot": Rect2(-PASS_LENGTH / 2.0, -0.25, PASS_LENGTH, 0.5), "solid": Rect2(-PASS_LENGTH / 2.0, -0.25, PASS_LENGTH, 0.5)},
	"stack": {"from_pass": Vector2(3.2, -2.3), "foot": Rect2(-1.16, -0.69, 2.56, 2.09), "solid": Rect2(-1.14, -0.67, 2.52, 2.05), "max_rank": 1},   # góc bừa bộn: chỉ có ở Quán lề đường
	"bench": {"from_pass": Vector2(-2.8, 3.5), "foot": Rect2(-1.24, -0.32, 2.48, 0.60), "solid": Rect2(-1.22, -0.30, 2.44, 0.52), "bought": "bench"},   # ghế đá chờ: mua mới có
}
const BENCH_SEATS := [-0.90, -0.37, 0.37, 0.90]   ## bốn chỗ ngồi trên hai ghế đá, lệch so với giữa (hình: view/bench.gd)


## Các món rời đang có: đúng hạng quán, và đã học món cần tới nó.
static func prop_ids(g) -> Array:
	var learned: Array = g.state.menu.unlocked
	return PROPS.keys().filter(func(id): return int(g.state.rank) <= int(PROPS[id].get("max_rank", 99)) and (not PROPS[id].has("dishes") or PROPS[id].dishes.any(func(d): return learned.has(d))) and (not PROPS[id].has("bought") or int(g.state.get(PROPS[id].bought, 0)) > 0))


static func layout(g) -> Dictionary:
	return g.content.layout_for(g.state.line, int(g.state.rank))


static func vec(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


## Bàn đang có: [{ id, kind, seats, pos: Vector2, rot }], xếp lưới theo thứ tự bàn 6, 4, đôi, đơn.
static func tables(g) -> Array:
	var lay := layout(g)
	var grid: Dictionary = lay.grid
	var origin := vec(grid.origin)
	var out: Array = []
	var fixed: Array = lay.get("table_spots", [])   # chỗ bày sẵn cho các bàn đầu tiên: [x, y, góc]
	var i := 0
	for kind in KIND_ORDER:
		for n in int(g.state.tables.get(kind, 0)):
			var pos := origin + Vector2(float(i % int(grid.cols)) * float(grid.dx), float(i / int(grid.cols)) * float(grid.dy))
			var rot := 0
			if i < fixed.size():
				pos = vec(fixed[i])
				rot = int(fixed[i][2])
			var id := "%s_%d" % [kind, n + 1]
			var moved := _moved(g, id)
			if not moved.is_empty():
				pos = Vector2(float(moved.x), float(moved.y))
				rot = int(moved.rot)
			out.append({"id": id, "kind": kind, "seats": int(g.content.table_kinds[kind].seats), "pos": pos, "rot": rot})
			i += 1
	return out


static func _moved(g, id: String) -> Dictionary:
	return g.state.get("layout", {}).get(id, {})


## Chỗ hiện tại của một món bất kỳ: { pos: Vector2, rot: góc xoay, độ }.
static func place_of(g, id: String) -> Dictionary:
	if not PROPS.has(id):
		var t := table_by_id(g, id)
		return {"pos": t.pos, "rot": t.rot} if not t.is_empty() else {"pos": Vector2.ZERO, "rot": 0}
	var moved := _moved(g, id)
	if not moved.is_empty():
		return {"pos": Vector2(float(moved.x), float(moved.y)), "rot": int(moved.rot)}
	return default_place(g, id)


## Chỗ mặc định của món rời: khoá "places" trong data/layouts.json ([x, y, góc]), không có thì tính từ bàn ra món.
static func default_place(g, id: String) -> Dictionary:
	var spot: Array = layout(g).get("places", {}).get(id, [])
	if not spot.is_empty():
		return {"pos": vec(spot), "rot": int(spot[2])}
	return {"pos": vec(layout(g).pass) + PROPS[id].from_pass, "rot": 0}


## Xoay một điểm `rot` độ (từ +x sang +y). Góc vuông thì tính chẵn, không lẻ số.
static func turn(v: Vector2, rot: int) -> Vector2:
	match posmod(rot, 360):
		0: return v
		90: return Vector2(-v.y, v.x)
		180: return -v
		270: return Vector2(v.y, -v.x)
	return v.rotated(deg_to_rad(rot))


## Bốn góc của hình chữ nhật r (toạ độ món) sau khi đặt ở `at`, xoay `rot` độ.
static func corners(r: Rect2, at: Vector2, rot: int) -> PackedVector2Array:
	return PackedVector2Array([at + turn(r.position, rot), at + turn(Vector2(r.end.x, r.position.y), rot), at + turn(r.end, rot), at + turn(Vector2(r.position.x, r.end.y), rot)])


## Hai tứ giác lồi có đè nhau không (tìm một cạnh tách được hai hình).
static func overlap(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	for poly in [a, b]:
		for i in 4:
			var edge: Vector2 = poly[(i + 1) % 4] - poly[i]
			var axis := Vector2(-edge.y, edge.x).normalized()
			var lo_a := INF
			var hi_a := -INF
			var lo_b := INF
			var hi_b := -INF
			for k in 4:
				lo_a = minf(lo_a, axis.dot(a[k]))
				hi_a = maxf(hi_a, axis.dot(a[k]))
				lo_b = minf(lo_b, axis.dot(b[k]))
				hi_b = maxf(hi_b, axis.dot(b[k]))
			if hi_a <= lo_b or hi_b <= lo_a:
				return false
	return true


static func _turn_rect(r: Rect2, at: Vector2, rot: int) -> Rect2:
	var c := corners(r, at, rot)
	return Rect2(c[0], Vector2.ZERO).expand(c[1]).expand(c[2]).expand(c[3])


## Vùng chiếm chỗ của một món, toạ độ theo món lúc chưa xoay.
static func foot(g, id: String) -> Rect2:
	return PROPS[id].foot if PROPS.has(id) else _table_rect(table_by_id(g, id).seats)


## Khung thẳng bao vùng chiếm chỗ nếu đặt ở `pos` (để hít lưới, giữ trong quán).
static func footprint(g, id: String, pos: Vector2, rot: int) -> Rect2:
	return _turn_rect(foot(g, id), pos, rot)


static func _table_rect(seats: int) -> Rect2:
	var half := Vector2(table_half_x(seats), SEAT_Z + 0.2)
	return Rect2(-half, half * 2.0)


## Chỗ ngồi thứ i trên ghế đá, toạ độ theo ghế.
static func bench_seat(i: int) -> Vector2:
	return Vector2(BENCH_SEATS[i], 0.11)


static func table_by_id(g, id: String) -> Dictionary:
	for t in tables(g):
		if t.id == id:
			return t
	return {}


## Vị trí của một bàn (hoặc chỗ đứng khách mua mang về).
static func table_pos(g, id: String) -> Vector2:
	if id == TAKEAWAY:
		return takeaway_pos(g)
	var t := table_by_id(g, id)
	return t.pos if not t.is_empty() else vec(layout(g).door)


static func pass_pos(g) -> Vector2:
	return place_of(g, "pass").pos


## Chỗ bồi bàn đứng chờ: cạnh chỗ lấy món, lùi ra một chút.
static func home_pos(g) -> Vector2:
	var p := place_of(g, "pass")
	var side := _pass_side(g)
	return _standable(g, p.pos + turn(side + side.normalized() * 0.15, p.rot))


## Chỗ khách mua mang về đứng: đi theo xe.
static func takeaway_pos(g) -> Vector2:
	var c := place_of(g, "cart")
	var base := default_place(g, "cart")
	return _standable(g, c.pos + turn(vec(layout(g).takeaway) - base.pos, c.rot - base.rot))


static func _standable(g, v: Vector2) -> Vector2:
	return v if walkable(g, v) else _world(_nearest_free(grid(g), v))


## Ca đang diễn ra tại phút `m` (Dictionary rỗng nếu đang giờ nghỉ). Ca có from, last_call, to, kick_out.
static func shift_at(g, m: float) -> Dictionary:
	for s in g.content.balance.shifts:
		if m >= float(s.from) and m < float(s.kick_out):
			return s
	return {}


## Đang nhận khách mới không (từ đầu ca tới giờ ngưng nhận khách).
static func accepting(g, m: float) -> bool:
	var s := shift_at(g, m)
	return not s.is_empty() and m < float(s.last_call)


# ---------- vật cản + tìm đường (không đi xuyên bàn ghế, xe, quầy) ----------

const CELL := 0.25
const BODY := 0.28 ## bán kính người: vật cản được nới thêm chừng này
const AREA := Rect2(-4.0, -2.8, 19.0, 14.0) ## vùng đi lại (x, y, rộng, sâu) theo mét

static var _grid_key := ""
static var _grid: AStarGrid2D = null
static var _open := {}     ## các ô đi tới được từ cửa


const SEAT_GAP := 0.84     ## bề ngang một bàn đôi = khoảng cách hai ghế cạnh nhau (đầu nhân vật rộng ~0,56-0,65 m)
const TABLE_DEPTH := 0.9   ## mặt bàn sâu (từ người này tới người đối diện)
const SEAT_Z := 0.72       ## tâm ghế cách tâm bàn


## Chỗ ngồi thứ i quanh bàn (lệch so với tâm bàn): ghế xếp hai bên mặt bàn, bàn đơn ghế phía trước.
static func seat_offset(i: int, seats: int) -> Vector2:
	if seats <= 1:
		return Vector2(0, SEAT_Z)
	var side := -1.0 if i % 2 == 0 else 1.0
	var cols := int(ceil(seats / 2.0))
	var x := (i / 2 - (cols - 1) / 2.0) * SEAT_GAP
	return Vector2(x, side * SEAT_Z)


## Chỗ ngồi thứ i của một bàn đang bày (toạ độ quán, đã tính bàn xoay).
static func seat_pos(t: Dictionary, i: int) -> Vector2:
	return t.pos + turn(seat_offset(i, int(t.seats)), int(t.rot))


## Số bàn đôi kê sát nhau: bàn 4 = 2 cái, bàn 6 = 3 cái (như quán vỉa hè).
static func table_modules(seats: int) -> int:
	return maxi(1, int(ceil(seats / 2.0)))


static func table_width(seats: int) -> float:
	return table_modules(seats) * SEAT_GAP


## Chỗ người phục vụ đứng khi làm việc ở một bàn: đầu bàn bên phải, vướng thì bên trái (không đứng chồng lên khách ngồi hai bên).
static func service_spot(g, table_id: String) -> Vector2:
	if table_id == TAKEAWAY:
		return table_pos(g, table_id) + Vector2(0.6, 0)
	var t := table_by_id(g, table_id)
	if t.is_empty():
		return home_pos(g)
	var side := turn(Vector2(table_half_x(t.seats) + 0.45, 0), t.rot)
	return t.pos - side if not _reachable(g, t.pos + side) and _reachable(g, t.pos - side) else t.pos + side


## Từ cửa có đi tới được chỗ này (hoặc ô trống sát bên) không.
static func _reachable(g, v: Vector2) -> bool:
	var a := grid(g)
	var c := _nearest_free(a, v)
	return _world(c).distance_to(v) <= 0.4 and _open.has(c)


## Nửa bề ngang của bàn kể cả ghế.
static func table_half_x(seats: int) -> float:
	var half_x := table_width(seats) / 2.0
	for i in seats:
		half_x = maxf(half_x, absf(seat_offset(i, seats).x) + 0.3)
	return half_x


## Chỗ đứng lấy món ở quầy line.
static func pass_spot(g) -> Vector2:
	var p := place_of(g, "pass")
	return p.pos + turn(_pass_side(g), p.rot)


## Đứng phía nào của bàn ra món cũng lấy được món: ưu tiên mặt trước, vướng thì mặt sau, rồi hai đầu bàn.
static func _pass_side(g) -> Vector2:
	var p := place_of(g, "pass")
	for side in [Vector2(0, 0.85), Vector2(0, -0.85), Vector2(PASS_LENGTH / 2.0 + 0.6, 0), Vector2(-PASS_LENGTH / 2.0 - 0.6, 0)]:
		if _reachable(g, p.pos + turn(side, p.rot)):
			return side
	return Vector2(0, 0.85)


## Chỗ đứng lấy / cất dù: cạnh góc bừa bộn, phía nào còn trống thì đứng (ưu tiên bên để dù).
static func umbrella_spot(g) -> Vector2:
	var p := place_of(g, "stack")
	var r: Rect2 = PROPS.stack.foot
	for side in [Vector2(r.end.x + 0.40, 0.1), Vector2(0.9, r.end.y + 0.40), Vector2(r.position.x - 0.40, 0.4), Vector2(0.9, r.position.y - 0.40)]:
		if _reachable(g, p.pos + turn(side, p.rot)):
			return p.pos + turn(side, p.rot)
	return _standable(g, p.pos + turn(Vector2(r.end.x + 0.40, 0.1), p.rot))


## Vật cản (đã nới thêm bán kính người): [{ rect: hình chữ nhật theo món, pos, rot }].
static func obstacles(g) -> Array:
	var out: Array = []
	for w in layout(g).get("walls", []):
		out.append({"rect": Rect2(w[0], w[1], w[2] - w[0], w[3] - w[1]).grow(BODY), "pos": Vector2.ZERO, "rot": 0})
	for t in tables(g):
		out.append({"rect": _table_rect(t.seats).grow(BODY), "pos": t.pos, "rot": t.rot})
	for id in prop_ids(g):
		var p := place_of(g, id)
		out.append({"rect": PROPS[id].solid.grow(BODY), "pos": p.pos, "rot": p.rot})
	return out


## Số chỗ cần tới (bàn, chỗ lấy món, chỗ mua mang về) mà từ cửa không có đường đi.
static func unreachable(g) -> int:
	var spots: Array = [pass_spot(g), takeaway_pos(g)]
	for t in tables(g):
		spots.append(service_spot(g, t.id))
	if prop_ids(g).has("stack"):
		spots.append(umbrella_spot(g))
	var bad := 0
	for v in spots:
		bad += 0 if _reachable(g, v) else 1
	return bad


static func _cell(v: Vector2) -> Vector2i:
	return Vector2i(int(floor((v.x - AREA.position.x) / CELL)), int(floor((v.y - AREA.position.y) / CELL)))


static func _world(c: Vector2i) -> Vector2:
	return AREA.position + (Vector2(c) + Vector2(0.5, 0.5)) * CELL


## Lưới A* dựng lại khi bố cục bàn đổi.
static func grid(g) -> AStarGrid2D:
	var key := "%s|%s|%s|%s" % [g.state.tables, g.state.get("layout", {}), prop_ids(g), g.state.line]
	if _grid != null and key == _grid_key:
		return _grid
	var a := AStarGrid2D.new()
	a.region = Rect2i(Vector2i.ZERO, Vector2i(int(AREA.size.x / CELL), int(AREA.size.y / CELL)))
	a.cell_size = Vector2.ONE
	a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	a.update()
	for o in obstacles(g):
		var r := _turn_rect(o.rect, o.pos, o.rot)
		var c0 := _cell(r.position)
		var c1 := _cell(r.end)
		for x in range(c0.x, c1.x + 1):
			for y in range(c0.y, c1.y + 1):
				if int(o.rot) % 90 != 0 and not o.rect.grow(CELL / 2.0).has_point(turn(_world(Vector2i(x, y)) - o.pos, -int(o.rot))):
					continue   # món xoay xéo: chỉ chặn những ô nó thật sự chạm tới
				if a.is_in_boundsv(Vector2i(x, y)):
					a.set_point_solid(Vector2i(x, y), true)
	_grid = a
	_grid_key = key
	_open = {}
	var todo: Array[Vector2i] = [_nearest_free(a, vec(layout(g).door))]   # loang từ cửa
	_open[todo[0]] = true
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + step
			if a.is_in_boundsv(n) and not a.is_point_solid(n) and not _open.has(n):
				_open[n] = true
				todo.append(n)
	return a


static func walkable(g, v: Vector2) -> bool:
	var a := grid(g)
	var c := _cell(v)
	return a.is_in_boundsv(c) and not a.is_point_solid(c)


## Ô đi được gần `v` nhất (để bắt đầu / kết thúc đường đi khi điểm nằm sát vật cản, ví dụ ghế).
static func _nearest_free(a: AStarGrid2D, v: Vector2) -> Vector2i:
	var c := _cell(v)
	if a.is_in_boundsv(c) and not a.is_point_solid(c):
		return c
	for r in range(1, 12):
		var best := Vector2i(-1, -1)
		var best_d := INF
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var n := c + Vector2i(dx, dy)
				if a.is_in_boundsv(n) and not a.is_point_solid(n):
					var d := _world(n).distance_squared_to(v)
					if d < best_d:
						best_d = d
						best = n
		if best.x >= 0:
			return best
	return c


## Đường đi từ `from` tới `to` vòng qua vật cản: các điểm mốc (không gồm điểm đầu, gồm điểm cuối).
static func path(g, from: Vector2, to: Vector2) -> Array:
	var a := grid(g)
	if _clear_line(a, from, to):
		return [to]
	var s := _nearest_free(a, from)
	var e := _nearest_free(a, to)
	var cells: Array[Vector2i] = a.get_id_path(s, e)
	if cells.is_empty():
		return [to]
	# Rút gọn: chỉ giữ mốc khi không còn nhìn thẳng được tới điểm kế tiếp
	var pts: Array = []
	var anchor := from
	for i in range(1, cells.size()):
		var next := _world(cells[i])
		if not _clear_line(a, anchor, next):
			var prev := _world(cells[i - 1])
			pts.append(prev)
			anchor = prev
	if not _clear_line(a, anchor, to):
		pts.append(_world(e))
	pts.append(to)
	return pts


static func _clear_line(a: AStarGrid2D, p: Vector2, q: Vector2) -> bool:
	var steps := int(ceil(p.distance_to(q) / (CELL * 0.5)))
	for i in range(1, steps):
		var c := _cell(p.lerp(q, float(i) / steps))
		if a.is_in_boundsv(c) and a.is_point_solid(c):
			# Cho phép điểm đầu / cuối nằm trong vật cản (ghế, quầy): chỉ cấm đoạn giữa
			if c != _cell(p) and c != _cell(q):
				return false
	return true


static func path_length(from: Vector2, pts: Array) -> float:
	var total := 0.0
	var at := from
	for v in pts:
		total += at.distance_to(v)
		at = v
	return total
