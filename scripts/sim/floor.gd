## Mặt bằng trong lõi mô phỏng: danh sách bàn (từ số bàn đang có), vị trí (mét), ca làm việc.
## Đồ trong quán dời được (arrange.gd): chỗ thật = state.layout, chưa dời thì theo data/layouts.json.
extends RefCounted

const KIND_ORDER := ["six", "four", "pair", "single"]
const TAKEAWAY := "take"

## Món rời ngoài bàn ghế. from_pass: chỗ mặc định so với bàn ra món; foot: vùng chiếm chỗ khi sắp xếp (xe gồm cả chỗ đầu bếp đứng sau xe);
## solid: phần không đi xuyên được. Toạ độ theo món lúc chưa xoay, mặt trước nhìn +y (ra đường).
const PROPS := {
	"cart": {"from_pass": Vector2(-0.2, -1.1), "foot": Rect2(-1.1, -1.1, 2.2, 1.55), "solid": Rect2(-1.2, -0.45, 2.4, 0.9)},
	"grill": {"from_pass": Vector2(-1.85, -1.0), "foot": Rect2(-0.5, -0.45, 1.0, 0.9), "solid": Rect2(-0.5, -0.45, 1.0, 0.9)},
	"basket": {"from_pass": Vector2(1.37, -0.98), "foot": Rect2(-0.46, -0.46, 0.92, 0.92), "solid": Rect2(-0.5, -0.45, 1.0, 0.9)},
	"pass": {"from_pass": Vector2.ZERO, "foot": Rect2(-0.8, -0.25, 1.6, 0.5), "solid": Rect2(-0.8, -0.25, 1.6, 0.5)},
}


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
	var i := 0
	for kind in KIND_ORDER:
		for n in int(g.state.tables.get(kind, 0)):
			var pos := origin + Vector2(float(i % int(grid.cols)) * float(grid.dx), float(i / int(grid.cols)) * float(grid.dy))
			var id := "%s_%d" % [kind, n + 1]
			var moved := _moved(g, id)
			if not moved.is_empty():
				pos = Vector2(float(moved.x), float(moved.y))
			out.append({"id": id, "kind": kind, "seats": int(g.content.table_kinds[kind].seats), "pos": pos, "rot": int(moved.get("rot", 0))})
			i += 1
	return out


static func _moved(g, id: String) -> Dictionary:
	return g.state.get("layout", {}).get(id, {})


## Chỗ hiện tại của một món bất kỳ: { pos: Vector2, rot: số lần xoay 90° }.
static func place_of(g, id: String) -> Dictionary:
	if not PROPS.has(id):
		var t := table_by_id(g, id)
		return {"pos": t.pos, "rot": t.rot} if not t.is_empty() else {"pos": Vector2.ZERO, "rot": 0}
	var moved := _moved(g, id)
	if not moved.is_empty():
		return {"pos": Vector2(float(moved.x), float(moved.y)), "rot": int(moved.rot)}
	return {"pos": vec(layout(g).pass) + PROPS[id].from_pass, "rot": 0}


## Xoay một điểm `rot` lần 90° (từ +x sang +y).
static func turn(v: Vector2, rot: int) -> Vector2:
	match posmod(rot, 4):
		1: return Vector2(-v.y, v.x)
		2: return -v
		3: return Vector2(v.y, -v.x)
	return v


static func _turn_rect(r: Rect2, at: Vector2, rot: int) -> Rect2:
	var a := turn(r.position, rot)
	return Rect2(at + a, Vector2.ZERO).expand(at + turn(r.end, rot))


## Vùng chiếm chỗ của một món nếu đặt ở `pos` (dùng khi sắp xếp).
static func footprint(g, id: String, pos: Vector2, rot: int) -> Rect2:
	if PROPS.has(id):
		return _turn_rect(PROPS[id].foot, pos, rot)
	return _turn_rect(_table_rect(table_by_id(g, id).seats), pos, rot)


static func _table_rect(seats: int) -> Rect2:
	var half := Vector2(table_half_x(seats), SEAT_Z + 0.2)
	return Rect2(-half, half * 2.0)


static func bench_rect(g) -> Rect2:
	var door := vec(layout(g).door)
	return Rect2(door.x - 3.0, door.y - 0.85, 2.4, 0.5)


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


## Chỗ bồi bàn đứng chờ: trước bàn ra món.
static func home_pos(g) -> Vector2:
	var p := place_of(g, "pass")
	return _standable(g, p.pos + turn(vec(layout(g).waiter_home) - vec(layout(g).pass), p.rot))


## Chỗ khách mua mang về đứng: đi theo xe.
static func takeaway_pos(g) -> Vector2:
	var c := place_of(g, "cart")
	return _standable(g, c.pos + turn(vec(layout(g).takeaway) - vec(layout(g).pass) - PROPS.cart.from_pass, c.rot))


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
	return t.pos - side if _gap(g, t.pos + side) > 0.4 and _gap(g, t.pos - side) < 0.4 else t.pos + side


## Khoảng cách từ một điểm tới chỗ đứng được gần nhất.
static func _gap(g, v: Vector2) -> float:
	return 0.0 if walkable(g, v) else _world(_nearest_free(grid(g), v)).distance_to(v)


## Nửa bề ngang của bàn kể cả ghế.
static func table_half_x(seats: int) -> float:
	var half_x := table_width(seats) / 2.0
	for i in seats:
		half_x = maxf(half_x, absf(seat_offset(i, seats).x) + 0.3)
	return half_x


## Chỗ đứng lấy món ở quầy line.
static func pass_spot(g) -> Vector2:
	var p := place_of(g, "pass")
	return p.pos + turn(Vector2(0, 0.85), p.rot)


## Vật cản (đã nới thêm bán kính người): [Rect2].
static func obstacles(g) -> Array:
	var out: Array = []
	for w in layout(g).get("walls", []):
		out.append(Rect2(w[0], w[1], w[2] - w[0], w[3] - w[1]).grow(BODY))
	for t in tables(g):
		out.append(_turn_rect(_table_rect(t.seats), t.pos, t.rot).grow(BODY))
	for id in PROPS:
		var p := place_of(g, id)
		out.append(_turn_rect(PROPS[id].solid, p.pos, p.rot).grow(BODY))
	return out


## Số chỗ cần tới (bàn, chỗ lấy món, chỗ mua mang về) mà từ cửa không có đường đi.
static func unreachable(g) -> int:
	var a := grid(g)
	var door := _nearest_free(a, vec(layout(g).door))
	var spots: Array = [pass_spot(g), takeaway_pos(g)]
	for t in tables(g):
		spots.append(service_spot(g, t.id))
	var bad := 0
	for v in spots:
		var c := _nearest_free(a, v)
		if _world(c).distance_to(v) > 0.6 or a.get_id_path(door, c).is_empty():
			bad += 1
	return bad


static func _cell(v: Vector2) -> Vector2i:
	return Vector2i(int(floor((v.x - AREA.position.x) / CELL)), int(floor((v.y - AREA.position.y) / CELL)))


static func _world(c: Vector2i) -> Vector2:
	return AREA.position + (Vector2(c) + Vector2(0.5, 0.5)) * CELL


## Lưới A* dựng lại khi bố cục bàn đổi.
static func grid(g) -> AStarGrid2D:
	var key := "%s|%s|%d|%s" % [g.state.tables, g.state.get("layout", {}), int(g.state.rank), g.state.line]
	if _grid != null and key == _grid_key:
		return _grid
	var a := AStarGrid2D.new()
	a.region = Rect2i(Vector2i.ZERO, Vector2i(int(AREA.size.x / CELL), int(AREA.size.y / CELL)))
	a.cell_size = Vector2.ONE
	a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	a.update()
	for r in obstacles(g):
		var c0 := _cell(r.position)
		var c1 := _cell(r.end)
		for x in range(c0.x, c1.x + 1):
			for y in range(c0.y, c1.y + 1):
				if a.is_in_boundsv(Vector2i(x, y)):
					a.set_point_solid(Vector2i(x, y), true)
	_grid = a
	_grid_key = key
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
