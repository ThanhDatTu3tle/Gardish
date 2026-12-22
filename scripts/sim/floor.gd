## Mặt bằng trong lõi mô phỏng: danh sách bàn (từ số bàn đang có), vị trí (mét), ca làm việc.
## Vị trí chỉ để tính quãng đường đi thẳng; né vật cản, bố cục thật làm cùng cảnh 3D.
extends RefCounted

const KIND_ORDER := ["six", "four", "pair", "single"]
const TAKEAWAY := "take"


static func layout(g) -> Dictionary:
	return g.content.layout_for(g.state.line)


static func vec(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


## Bàn đang có: [{ id, kind, seats, pos: Vector2 }], xếp lưới theo thứ tự bàn 6, 4, đôi, đơn.
static func tables(g) -> Array:
	var lay := layout(g)
	var grid: Dictionary = lay.grid
	var origin := vec(grid.origin)
	var out: Array = []
	var i := 0
	for kind in KIND_ORDER:
		for n in int(g.state.tables.get(kind, 0)):
			var pos := origin + Vector2(float(i % int(grid.cols)) * float(grid.dx), float(i / int(grid.cols)) * float(grid.dy))
			out.append({"id": "%s_%d" % [kind, n + 1], "kind": kind, "seats": int(g.content.table_kinds[kind].seats), "pos": pos})
			i += 1
	return out


static func table_by_id(g, id: String) -> Dictionary:
	for t in tables(g):
		if t.id == id:
			return t
	return {}


## Vị trí của một bàn (hoặc chỗ đứng khách mua mang về).
static func table_pos(g, id: String) -> Vector2:
	if id == TAKEAWAY:
		return vec(layout(g).takeaway)
	var t := table_by_id(g, id)
	return t.pos if not t.is_empty() else vec(layout(g).door)


static func pass_pos(g) -> Vector2:
	return vec(layout(g).pass)


static func home_pos(g) -> Vector2:
	return vec(layout(g).waiter_home)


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
const AREA := Rect2(-4.0, -1.8, 19.0, 13.0) ## vùng đi lại (x, y, rộng, sâu) theo mét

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


## Số bàn đôi kê sát nhau: bàn 4 = 2 cái, bàn 6 = 3 cái (như quán vỉa hè).
static func table_modules(seats: int) -> int:
	return maxi(1, int(ceil(seats / 2.0)))


static func table_width(seats: int) -> float:
	return table_modules(seats) * SEAT_GAP


## Chỗ người phục vụ đứng khi làm việc ở một bàn: đầu bàn bên phải (không đứng chồng lên khách ngồi hai bên).
static func service_spot(g, table_id: String) -> Vector2:
	if table_id == TAKEAWAY:
		return table_pos(g, table_id) + Vector2(0.6, 0)
	var t := table_by_id(g, table_id)
	if t.is_empty():
		return home_pos(g)
	return t.pos + Vector2(table_half_x(t.seats) + 0.45, 0)


## Nửa bề ngang của bàn kể cả ghế.
static func table_half_x(seats: int) -> float:
	var half_x := table_width(seats) / 2.0
	for i in seats:
		half_x = maxf(half_x, absf(seat_offset(i, seats).x) + 0.3)
	return half_x


## Chỗ đứng lấy món ở quầy line.
static func pass_spot(g) -> Vector2:
	return pass_pos(g) + Vector2(0, 0.85)


## Vật cản (đã nới thêm bán kính người): [Rect2].
static func obstacles(g) -> Array:
	var out: Array = []
	for t in tables(g):
		var half := Vector2(table_half_x(t.seats), SEAT_Z + 0.2) + Vector2(BODY, BODY)
		out.append(Rect2(t.pos - half, half * 2.0))
	var p := pass_pos(g)
	var cart_half := Vector2(1.2, 0.45) + Vector2(BODY, BODY)
	out.append(Rect2(p + Vector2(-0.2, -1.1) - cart_half, cart_half * 2.0))
	for side in [Vector2(1.37, -0.98), Vector2(-1.85, -1.0)]:   # rổ bánh mì bên phải xe, bếp nướng bên trái
		var prop_half := Vector2(0.5, 0.45) + Vector2(BODY, BODY)
		out.append(Rect2(p + side - prop_half, prop_half * 2.0))
	var pass_half := Vector2(0.8, 0.25) + Vector2(BODY, BODY)
	out.append(Rect2(p - pass_half, pass_half * 2.0))
	return out


static func _cell(v: Vector2) -> Vector2i:
	return Vector2i(int(floor((v.x - AREA.position.x) / CELL)), int(floor((v.y - AREA.position.y) / CELL)))


static func _world(c: Vector2i) -> Vector2:
	return AREA.position + (Vector2(c) + Vector2(0.5, 0.5)) * CELL


## Lưới A* dựng lại khi bố cục bàn đổi.
static func grid(g) -> AStarGrid2D:
	var key := str(g.state.tables) + str(layout(g))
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
