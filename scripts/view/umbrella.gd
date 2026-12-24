extends Node3D
## Dù che bàn ở Quán lề đường. Cây chưa dùng gấp gọn ở góc bừa bộn, cây đang kéo đi theo người, cây đã bung đứng giữa bàn.
## Bàn ra món có sẵn một cây màu be, cũng cất ở góc bừa bộn (state.umbrellas.line, worker.line_umbrella).
## Chỉ đọc state.umbrellas + worker.umbrella (luật: scripts/sim/weather.gd, service.gd). Ba lô vẽ gộp: chân + cọc, vải gấp, vải bung.

const Furniture := preload("res://scripts/view/furniture.gd")
const Batch := preload("res://scripts/view/batch.gd")
const Kit := preload("res://scripts/view/mesh_kit.gd")
const Stack := preload("res://scripts/view/stack.gd")
const Vehicles := preload("res://scripts/view/vehicles.gd")
const Weather := preload("res://scripts/sim/weather.gd")

const RADIUS := 1.15          ## vải bung rộng 2,3 m: vừa trùm đầu khách của bàn đôi lẫn bàn 4
const RIM_Y := 2.12           ## mép vải cao hơn đầu người
const TOP_Y := 2.50
const BASE_R := 0.18          ## chân đế nhỏ, lọt gầm bàn
const OPEN_TIME := 0.6        ## giây để bung hết
const SLOTS := [Vector3(1.19, 0, -0.46), Vector3(1.17, 0, -0.06), Vector3(1.20, 0, 0.35), Vector3(1.18, 0, 0.76)]   ## chỗ đứng ở góc bừa bộn (toạ độ của góc)

const CLOTH := Color(0.27, 0.37, 0.53)
const BEIGE := Color(0.93, 0.88, 0.76)   ## dù của bàn ra món: cùng màu bạt xe bánh mì (Cart.CANVAS)
const IRON := Color(0.43, 0.36, 0.33)
const YELLOW := Color(0.86, 0.62, 0.18)

var host: Node3D
var stands: Node3D
var folds: Node3D
var tops: Node3D
var units: Array = []         ## mỗi cây dù: [chân, vải gấp, vải bung]
var line: Array = []          ## dù bàn ra món: [chân, vải gấp, vải bung] (vẽ riêng vì khác màu vải)
var spread := {}              ## id bàn -> đã bung tới đâu (0..1)


func setup(p_host: Node3D) -> void:
	host = p_host
	stands = _lot(stand_mesh())
	folds = _lot(fold_mesh())
	tops = _lot(top_mesh())
	var stand := Node3D.new()
	add_child(stand)
	stands.call("add", stand)
	line = [stand]
	for mesh in [fold_mesh(BEIGE), top_mesh(BEIGE)]:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		add_child(mi)
		Furniture.dress(mi, Color.WHITE, 1.0)
		line.append(mi)


func _lot(mesh: Mesh) -> Node3D:
	var b: Node3D = Batch.new()
	b.call("setup", mesh, Color.WHITE, 1.0)
	add_child(b)
	return b


func sync(delta: float) -> void:
	var g = host.game
	var um: Dictionary = g.state.umbrellas
	var want: int = int(um.owned) if g.state.rank <= int(g.content.umbrella_rules.get("max_rank", 1)) else 0
	while units.size() > want:
		for n in units.pop_back():
			n.queue_free()
	while units.size() < want:
		var u: Array = []
		for lot in [stands, folds, tops]:
			var peg := Node3D.new()
			add_child(peg)
			lot.call("add", peg)
			u.append(peg)
		units.append(u)
	var plan: bool = host.arrange.on and not host.arrange.preview
	var small: bool = g.state.rank <= int(g.content.umbrella_rules.get("max_rank", 1))
	spread["line"] = minf(1.0, float(spread.get("line", 0.0)) + delta / OPEN_TIME) if um.get("line", false) else 0.0
	if um.get("line", false):
		_put(line, host.item_nodes.pass.global_transform, 0.0 if plan else spread["line"], 0.10)
	else:
		_put(line, host.item_nodes.stack.global_transform * Transform3D(Basis(), SLOTS[0]), 0.0)
	line[0].visible = small
	if not small:
		line[1].visible = false
		line[2].visible = false
	var i := 0
	for id in um.open:
		if i < units.size() and host.item_nodes.has(id):
			spread[id] = minf(1.0, float(spread.get(id, 0.0)) + delta / OPEN_TIME)
			var lift: float = 0.12 * (um.open.find(id) % 3)   # hai bàn sát nhau thì mép dù chồng lên nhau, không cắt nhau
			_put(units[i], host.item_nodes[id].global_transform, 0.0 if plan else spread[id], lift)
			i += 1
	for id in spread.keys():
		if id != "line" and not um.open.has(id):
			spread.erase(id)
	for w in g.state.restaurant.workers:
		if w.get("umbrella", false) and (i < units.size() or w.get("line_umbrella", false)) and host.worker_nodes.has(str(w.id)):
			var lean := Transform3D(Basis(Vector3.RIGHT, -0.42), Vector3(0.24, 0.06, 0.16))   # kéo lê: ngả ra sau lưng
			var mine: bool = not w.get("line_umbrella", false)
			_put(units[i] if mine else line, host.worker_nodes[str(w.id)].global_transform * lean, 0.0)
			i += 1 if mine else 0
	var slot := 1   # chỗ đầu là của cây dù bàn ra món
	while i < units.size():
		_put(units[i], host.item_nodes.stack.global_transform * Transform3D(Basis(Vector3.UP, slot * 1.1), SLOTS[slot % SLOTS.size()]), 0.0)
		slot += 1
		i += 1


func _put(u: Array, at: Transform3D, wide: float, lift := 0.0) -> void:
	for n in u:
		n.global_transform = at
	u[1].visible = wide < 0.12
	u[2].visible = wide >= 0.12
	if u[2].visible:
		var s := 1.0 - pow(1.0 - wide, 3.0)   # bung nhanh rồi chậm lại
		u[2].global_transform = at * Transform3D(Basis.from_scale(Vector3(s, lerpf(1.12, 1.0, s), s)), Vector3(0, lift, 0))


## Các tán đang che (x, z, bán kính): mưa không rơi xuyên qua, nền bên dưới khô.
func covers() -> PackedVector3Array:
	var out := PackedVector3Array()
	for id in spread:
		var at: Node3D = host.item_nodes.get("pass" if id == "line" else id)
		if at != null and spread[id] > 0.12:
			out.append(Vector3(at.global_position.x, at.global_position.z, RADIUS * (1.0 - pow(1.0 - spread[id], 3.0))))
	return out


# ---------- hình ----------

## Chân đế gang có lỗ, bốn thanh chống, ống vàng có chốt vặn, cọc sắt.
static func stand_mesh() -> ArrayMesh:
	var k := Kit.new()
	var m := Transform3D.IDENTITY
	k.lathe([Vector2(BASE_R, 0.0), Vector2(BASE_R, 0.010), Vector2(0.140, 0.058), Vector2(0.075, 0.062), Vector2(0.072, 0.0)], [IRON.darkened(0.2), IRON, IRON.lightened(0.08), IRON.darkened(0.45)], 18, m, 0.4)
	for i in 6:
		Stack._stain(k, m, 0.1745, 0.1495, 0.018, 0.050, i * 60.0 - 13.0, i * 60.0 + 13.0, IRON.darkened(0.65))
	for a in [22.0, 145.0, 262.0]:
		Stack._stain(k, m, 0.1790, 0.1480, 0.012, 0.052, a, a + 14.0, Stack.RUST)
	for i in 4:
		var d := Stack._dir(i * 90.0 + 45.0)
		Vehicles.tube(k, m, d * 0.108 + Vector3(0, 0.058, 0), d * 0.018 + Vector3(0, 0.205, 0), 0.009, IRON, 0.25)
	k.lathe([Vector2(0.021, 0.07), Vector2(0.021, 0.255), Vector2(0.025, 0.257), Vector2(0.025, 0.275), Vector2(0.0, 0.275)], [YELLOW, YELLOW.lightened(0.1), YELLOW.lightened(0.15), YELLOW.darkened(0.2)], 9, m, 0.35)
	Vehicles.tube(k, m, Vector3(0.018, 0.232, 0), Vector3(0.050, 0.242, 0), 0.005, IRON.lightened(0.2), 0.2)
	Vehicles.tube(k, m, Vector3(0, 0.27, 0), Vector3(0, TOP_Y - 0.03, 0), 0.0135, IRON.lightened(0.05), 0.35)
	return k.build(false, true)


static func _cap(k: RefCounted, y: float) -> void:
	k.lathe([Vector2(0.034, y - 0.012), Vector2(0.036, y), Vector2(0.021, y + 0.004), Vector2(0.016, y + 0.052), Vector2(0.0, y + 0.054)], [IRON.darkened(0.1), IRON.lightened(0.15), IRON.lightened(0.1), IRON.lightened(0.2)], 9, Transform3D.IDENTITY, 0.3)


## Vải gấp: nếp dọc, buộc dây ngang thân, đuôi xoè.
static func fold_mesh(cloth := CLOTH) -> ArrayMesh:
	var k := Kit.new()
	var m := Transform3D.IDENTITY
	const N := 16
	var rows: Array = []
	var up := TOP_Y - 2.10
	for r in [[0.024, 2.06, 0.0], [0.066, 1.82, 0.16], [0.098, 1.50, 0.20], [0.092, 1.22, 0.20], [0.050, 1.06, 0.10], [0.082, 0.96, 0.18], [0.112, 0.80, 0.24]]:
		var row: Array = []
		for i in N:
			var fold: float = 1.0 + float(r[2]) * (1.0 if i % 2 == 0 else -1.0) + 0.06 * sin(i * 2.1)
			var hem := 0.022 * sin(i * 1.7) if float(r[1]) < 0.9 else 0.0
			row.append(Stack._dir(i * 360.0 / N) * (float(r[0]) * fold) + Vector3(0, float(r[1]) + hem + up, 0))
		rows.append(row)
	for j in rows.size() - 1:
		for i in N:
			var e := (i + 1) % N
			var c := cloth.darkened(0.16) if i % 2 == 0 else cloth.lightened(0.05)
			Stack._quad(k, m, rows[j + 1][i], rows[j + 1][e], rows[j][e], rows[j][i], c, 0.4)
	k.lathe([Vector2(0.060, 1.045 + up), Vector2(0.062, 1.075 + up), Vector2(0.050, 1.080 + up)], [cloth.lightened(0.18)], 10, m, 0.4)
	k.lathe([Vector2(0.0, 0.83), Vector2(0.105, 0.83)], [cloth.darkened(0.55)], 10, Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 1.66 + up, 0)), 0.0)
	_cap(k, 2.06 + up)
	return k.build(false, true)


## Vải bung: 8 múi, diềm rủ có khe giữa các múi, gọng chống bên dưới.
static func top_mesh(cloth := CLOTH) -> ArrayMesh:
	var k := Kit.new()
	var m := Transform3D.IDENTITY
	const PANELS := 8
	const CUT := 3   # mỗi múi chia ba cho mép võng xuống
	var rings := [Vector2(0.03, TOP_Y), Vector2(0.42, TOP_Y - 0.055), Vector2(0.80, TOP_Y - 0.170), Vector2(RADIUS, RIM_Y + 0.02)]
	var point := func(j: int, p: int, c: int) -> Vector3:
		var t := float(c) / CUT
		var sag: float = 4.0 * t * (1.0 - t) * float(j) / 3.0   # giữa hai gọng vải võng nhẹ
		return Stack._dir((p + t) * 360.0 / PANELS) * (rings[j].x * (1.0 - 0.035 * sag)) + Vector3(0, rings[j].y - 0.022 * sag, 0)
	var down := Vector3(0, -0.012, 0)
	for p in PANELS:
		var tone := cloth.lightened(0.07) if p % 2 == 0 else cloth
		for c in CUT:
			for j in 3:
				var a: Vector3 = point.call(j + 1, p, c)
				var b: Vector3 = point.call(j + 1, p, c + 1)
				var d: Vector3 = point.call(j, p, c)
				var e: Vector3 = point.call(j, p, c + 1)
				Stack._quad(k, m, a, b, e, d, tone.lightened(0.05 * (2 - j)), 0.45)
				if j > 0:
					Stack._quad(k, m, b + down, a + down, d + down, e + down, cloth.darkened(0.42), 0.0)
			# diềm: hẹp dần xuống dưới để hở khe chữ V giữa hai múi
			var up0: Vector3 = point.call(3, p, c)
			var up1: Vector3 = point.call(3, p, c + 1)
			var center := Stack._dir((p + 0.5) * 360.0 / PANELS) * RADIUS
			var lo0 := up0.lerp(Vector3(center.x, up0.y, center.z), 0.10) * Vector3(1.012, 1, 1.012) + Vector3(0, -0.125, 0)
			var lo1 := up1.lerp(Vector3(center.x, up1.y, center.z), 0.10) * Vector3(1.012, 1, 1.012) + Vector3(0, -0.125, 0)
			Stack._quad(k, m, lo0, lo1, up1, up0, tone.darkened(0.06), 0.45)
			Stack._quad(k, m, lo1 * 0.996, lo0 * 0.996, up0 * 0.996, up1 * 0.996, cloth.darkened(0.40), 0.0)
		var rib := Stack._dir(p * 360.0 / PANELS)
		Vehicles.tube(k, m, rib * 0.022 + Vector3(0, TOP_Y - 0.50, 0), rib * 0.74 + Vector3(0, TOP_Y - 0.165, 0), 0.0065, IRON.lightened(0.05), 0.0)
	k.lathe([Vector2(0.026, TOP_Y - 0.535), Vector2(0.028, TOP_Y - 0.485), Vector2(0.014, TOP_Y - 0.480)], [IRON], 9, m, 0.3)
	_cap(k, TOP_Y)
	return k.build(false, true)
