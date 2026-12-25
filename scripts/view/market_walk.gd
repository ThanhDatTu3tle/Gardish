extends RefCounted
## Đi lại trong chợ: vỉa hè trước rào đất trống + mép lòng đường, từ quán tới hết Tạp hóa. Tìm đường vòng qua sạp, gốc cây, cột điện.
## Toạ độ (x, z) mét. open = chợ đang họp (sạp chắn lối), tan rồi thì đi xuyên chỗ cũ được. Dùng ở market.gd.

const Street := preload("res://scripts/view/street.gd")

const AREA := Rect2(6.3, 2.0, 18.9, 4.55)   ## x, z, rộng, sâu: tới sát làn xe chạy
const CELL := 0.15
const BODY := 0.16            ## người chibi thân nhỏ, đầu to: nới vật cản chừng này là vừa
const EXIT := 7.3             ## bước qua bên trái mốc này là về quán
const CURB := 5.97            ## ngoài mốc này là lòng đường, thấp hơn vỉa hè

## Chỗ không bước vào được (sạp tính luôn chỗ người bán phía sau).
const STALLS := {"bum": Rect2(8.83, 3.5, 1.86, 1.72), "ba": Rect2(12.10, 3.5, 2.50, 1.88), "hai": Rect2(16.30, 3.5, 2.20, 1.86)}
const BEHIND := Rect2(8.83, 3.5, 9.67, 1.25)   ## khoảng sau lưng các sạp: chỗ của người bán, khách không chui vào
const SHOP_STAND := Rect2(20.50, 2.40, 3.45, 1.10)
## Đứng trong vùng này là đang ghé sạp đó.
const ZONES := {"bum": Rect2(7.95, 4.0, 3.0, 2.6), "ba": Rect2(11.35, 4.0, 3.5, 2.6), "hai": Rect2(15.2, 4.0, 3.8, 2.6), "tap_hoa": Rect2(19.6, 2.0, 4.9, 3.0)}

static var _grids := {}


static func blocks(open: bool) -> Array:
	var out: Array = [Rect2(7.0, -3.0, Street.WASTE_RIGHT - 6.9, 3.0 + Street.WASTE_FRONT + 0.10), SHOP_STAND]
	if open:
		out.append_array(STALLS.values() + [BEHIND])
	for x in Street.POLES:
		out.append(Rect2(x - 0.20, Street.POLE_Z - 0.17, 0.70 if x < 10.0 else 0.40, 0.34))   # cột trước quán có thêm ống sắt bên phải
	for t in Street.STREET_TREES:
		out.append(Rect2(t[0] - 0.34, t[1] - 0.34, 0.68, 0.68))
	return out


static func grid(open: bool) -> AStarGrid2D:
	if not _grids.has(open):
		var a := AStarGrid2D.new()
		a.region = Rect2i(Vector2i.ZERO, Vector2i((AREA.size / CELL).floor()))
		a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		a.update()
		for r in blocks(open):
			var wide: Rect2 = r.grow(BODY)
			for x in a.region.size.x:
				for y in a.region.size.y:
					if wide.has_point(_world(Vector2i(x, y))):
						a.set_point_solid(Vector2i(x, y), true)
		_grids[open] = a
	return _grids[open]


static func _world(c: Vector2i) -> Vector2:
	return AREA.position + (Vector2(c) + Vector2(0.5, 0.5)) * CELL


static func _cell(v: Vector2) -> Vector2i:
	return Vector2i(((v - AREA.position) / CELL).floor())


static func standable(v: Vector2, open: bool) -> bool:
	var a := grid(open)
	var c := _cell(v)
	return a.is_in_boundsv(c) and not a.is_point_solid(c)


## Chỗ đứng được gần `v` nhất.
static func nearest(v: Vector2, open: bool) -> Vector2:
	v = v.clamp(AREA.position + Vector2.ONE * CELL * 0.5, AREA.end - Vector2.ONE * CELL)
	if standable(v, open):
		return v
	var a := grid(open)
	var best := v
	var far := INF
	for x in a.region.size.x:
		for y in a.region.size.y:
			var w := _world(Vector2i(x, y))
			var d := w.distance_squared_to(v)
			if d < far and not a.is_point_solid(Vector2i(x, y)):
				far = d
				best = w
	return best


## Đường đi: các mốc sau điểm đầu, gồm cả điểm cuối. Rỗng nếu không tới được.
static func path(from: Vector2, to: Vector2, open: bool) -> Array:
	if _clear(from, to, open):
		return [to]
	var a := grid(open)
	var cells: Array[Vector2i] = a.get_id_path(_cell(nearest(from, open)), _cell(nearest(to, open)))
	if cells.is_empty():
		return []
	var out: Array = []
	var anchor := from
	for i in range(1, cells.size()):   # chỉ giữ mốc ở chỗ phải quẹo
		if not _clear(anchor, _world(cells[i]), open):
			anchor = _world(cells[i - 1])
			out.append(anchor)
	if not _clear(anchor, to, open):
		out.append(_world(cells[-1]))
	out.append(to)
	return out


static func _clear(p: Vector2, q: Vector2, open: bool) -> bool:
	var n := int(ceil(p.distance_to(q) / (CELL * 0.5)))
	for i in range(1, n):
		if not standable(p.lerp(q, float(i) / n), open):
			return false
	return true


## Đang ở trước sạp nào; "" = giữa chừng. Chợ họp thì Tạp hóa đóng cửa, chợ tan thì chỉ còn Tạp hóa.
static func zone(v: Vector2, open: bool) -> String:
	for id in (STALLS.keys() if open else ["tap_hoa"]):
		if ZONES[id].has_point(v):
			return id
	return ""
