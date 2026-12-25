extends Node3D
## Công trường đào vỉa hè lắp cống, chắn cuối đoạn phố chợ (bên phải Tạp hóa): người chơi đi tới đây là hết đường.
## Tạm thời: sau này mở thêm phố thì dọn chỗ này đi. Nặn bằng code, toạ độ theo phố (mét). Lưới riêng nên camera không nhìn tới thì không vẽ.
## Hố đào là hố thật: street.gd khoét tấm vỉa hè theo HOLE. Soi: model_view `--view=cong_truong`; trong quán: `-- --cho --cam=...`

const Furniture := preload("res://scripts/view/furniture.gd")
const Kit := preload("res://scripts/view/mesh_kit.gd")

const HOLE := Rect2(27.5, 3.72, 2.75, 1.20)   ## x, z, rộng, sâu
const DEEP := 0.60
const LEFT := 25.4            ## mép rào phía người chơi; đường đi trong chợ (market_walk.gd) dừng trước chỗ này
const OUTLINE_FAR := 13.0     ## xa hơn chừng này mét thì khỏi vẽ viền

const RED := Color(0.76, 0.23, 0.17)
const WHITE := Color(0.93, 0.90, 0.84)
const ORANGE := Color(0.88, 0.44, 0.16)
const YELLOW := Color(0.94, 0.73, 0.25)
const INK := Color(0.20, 0.17, 0.16)
const WOOD := Color(0.62, 0.46, 0.30)
const BAMBOO := Color(0.74, 0.62, 0.35)
const STEEL := Color(0.52, 0.54, 0.54)
const CONCRETE := Color(0.66, 0.64, 0.60)
const SOIL := Color(0.47, 0.34, 0.24)
const SAND := Color(0.84, 0.70, 0.46)
const CEMENT := Color(0.76, 0.72, 0.64)
const TANK := Color(0.27, 0.47, 0.42)

var _k: RefCounted      ## có viền, có bóng
var _q: RefCounted      ## chi tiết nhỏ: không viền, không bóng
var _bulbs: StandardMaterial3D   ## đèn báo màu cam, tối thì chớp
var _dark := 0.0
var _time := 0.0


func _ready() -> void:
	_k = Kit.new()
	_q = Kit.new()
	_dig()
	_barrier(Transform3D(Basis(Vector3.UP, 0.05), Vector3(25.62, 0, 3.32)), 1.9)
	var gate := Transform3D(Basis(Vector3.UP, 0.87), Vector3(26.15, 0, 5.02))   # chéo góc, quay mặt về phía người chơi
	_barrier(gate, 1.5)
	_board(gate)
	_rope([Vector3(26.95, 0, 5.62), Vector3(28.15, 0, 5.66), Vector3(29.35, 0, 5.62), Vector3(30.55, 0, 5.66)])
	for c in [[25.80, 6.22, 0.2], [27.15, 6.36, 0.9], [28.60, 6.42, 0.4], [30.05, 6.36, 1.2]]:
		_cone(Vector3(c[0], -0.24, c[1]), c[2])
	_mixer(Transform3D(Basis(Vector3.UP, -0.55), Vector3(27.95, 0, 2.62)))
	_sand(Vector3(26.72, 0, 3.02))
	_barrow(Transform3D(Basis(Vector3.UP, 0.62), Vector3(26.95, 0, 4.42)))
	_bags(Vector3(29.02, 0, 2.62))
	_pipes(Vector3(31.35, 0, 3.55))
	_slabs(Vector3(30.75, 0, 4.72))
	_scaffold()
	var body := MeshInstance3D.new()
	body.name = "Than"
	body.mesh = _k.build(false, true)
	add_child(body)
	Furniture.dress(body, Color.WHITE, 2.4)
	(body.get_node("Vien") as MeshInstance3D).visibility_range_end = OUTLINE_FAR
	var bits := MeshInstance3D.new()
	bits.name = "ChiTiet"
	bits.mesh = _q.build()
	bits.material_override = Furniture.toon(Color.WHITE, 2.4)
	bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bits)
	set_process(false)


## 0 = ban ngày, 1 = tối hẳn (street.gd gọi theo giờ game).
func set_lamp(dark: float) -> void:
	_dark = dark
	set_process(dark > 0.05)
	_bulbs.albedo_color = Color(0.93, 0.50, 0.16)


func _process(delta: float) -> void:   # chớp chậm, đều
	_time += delta
	_bulbs.albedo_color = Color(0.93, 0.50, 0.16).lerp(Color(1.0, 0.72, 0.30) if fmod(_time, 1.6) < 0.8 else Color(0.42, 0.22, 0.12), _dark)


# ---------- hố đào ----------

func _dig() -> void:
	var c := HOLE.get_center()
	var deep := DEEP
	_box(Vector3(c.x, -deep - 0.03, c.y), Vector3(HOLE.size.x, 0.06, HOLE.size.y), SOIL.darkened(0.25), 0.0)
	# vách: lớp bê tông mỏng trên mặt, đất vàng, đất nâu
	for s in [[-0.056, 0.10, CONCRETE.darkened(0.10)], [-0.21, 0.22, SOIL.lightened(0.16)], [-(deep + 0.32) / 2.0, deep - 0.32, SOIL]]:
		_box(Vector3(c.x, s[0], HOLE.position.y - 0.04), Vector3(HOLE.size.x + 0.16, s[1], 0.08), s[2], 0.0)
		_box(Vector3(c.x, s[0], HOLE.end.y + 0.04), Vector3(HOLE.size.x + 0.16, s[1], 0.08), s[2], 0.0)
		_box(Vector3(HOLE.position.x - 0.04, s[0], c.y), Vector3(0.08, s[1], HOLE.size.y), (s[2] as Color).darkened(0.06), 0.0)
		_box(Vector3(HOLE.end.x + 0.04, s[0], c.y), Vector3(0.08, s[1], HOLE.size.y), (s[2] as Color).darkened(0.06), 0.0)
	for i in 9:   # mép gạch vỡ lởm chởm
		var x := HOLE.position.x + 0.15 + i * 0.31
		var z := HOLE.position.y - 0.06 if i % 2 == 0 else HOLE.end.y + 0.05
		_box(Vector3(x, 0.02, z), Vector3(0.26 + 0.05 * (i % 3), 0.05, 0.16), CONCRETE.lightened(0.04 * (i % 3)), 0.4, Basis(Vector3.UP, 0.35 * sin(i * 2.1)) * Basis(Vector3.RIGHT, 0.10 * cos(i * 1.7)))
	# cống đang lắp dở: hai đốt nối nhau, đầu còn hở
	var y := -deep + 0.23
	_pipe(Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(28.02, y, 4.32)), 0.21, 1.02)
	_pipe(Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(29.10, y, 4.32)), 0.21, 1.02)
	# đất vừa đào hất lên phía sau hố
	_heap(Vector3(29.75, 0, 3.30), Vector3(0.85, 0.40, 0.42), SOIL.lightened(0.08))
	_heap(Vector3(30.35, 0, 3.36), Vector3(0.50, 0.28, 0.36), SOIL)
	for i in 8:
		var a := i * 2.4
		_box(Vector3(29.9 + cos(a) * 0.80, 0.05, 3.34 + sin(a) * 0.34), Vector3(0.13, 0.10, 0.11), [SOIL, CONCRETE, SOIL.lightened(0.14)][i % 3], 0.4, Basis(Vector3(0.3, 1, 0.2).normalized(), a))
	# hai tấm ván bắc qua hố
	for i in 2:
		_box(Vector3(28.52 + i * 0.27, 0.055 + 0.012 * i, 4.32), Vector3(0.24, 0.05, 1.75), WOOD.lightened(0.08 + 0.08 * i), 0.5, Basis(Vector3.UP, 0.05 - 0.07 * i))
	# xẻng cắm trong đống đất
	_shovel(Vector3(29.62, 0.26, 3.36), Basis(Vector3.BACK, 0.22) * Basis(Vector3.RIGHT, -0.14))


## Ống cống bê tông: trục là trục y của xf, có gờ nối ở một đầu, lòng ống tối.
func _pipe(xf: Transform3D, r: float, length: float) -> void:
	var h := length / 2.0
	var c := CONCRETE.lightened(0.05)
	_k.lathe([Vector2(r * 0.74, -h), Vector2(r, -h), Vector2(r, h - 0.16), Vector2(r * 1.14, h - 0.14), Vector2(r * 1.14, h), Vector2(r * 0.76, h)], [c.darkened(0.10), c, c.darkened(0.12), c.lightened(0.06), c.darkened(0.06)], 14, xf, 0.6)
	_q.lathe([Vector2(r * 0.76, h), Vector2(r * 0.72, h * 0.3), Vector2(0, h * 0.3)], [c.darkened(0.55), INK], 14, xf, 0.0)
	_q.lathe([Vector2(0, -h * 0.3), Vector2(r * 0.72, -h * 0.3), Vector2(r * 0.74, -h)], [INK, c.darkened(0.55)], 14, xf, 0.0)


# ---------- rào chắn, biển, cọc tiêu ----------

## Rào chữ A hai thanh sọc đỏ trắng. Chạy dọc trục z của xf, mặt quay về phía -x.
func _barrier(xf: Transform3D, length: float) -> void:
	for y in [0.76, 0.42]:
		_at(xf * Transform3D(Basis(), Vector3(0, y, 0)), Vector3(0.035, 0.19, length), WHITE, 0.6)
		var n := int(round(length / 0.30))
		var step := length / n
		for i in n:   # sọc chéo
			var z := -length / 2.0 + i * step
			_q.extrude([Vector2(z + 0.01, y - 0.094), Vector2(z + step * 0.48, y - 0.094), Vector2(z + step * 0.48 + 0.10, y + 0.094), Vector2(z + 0.11, y + 0.094)], 0.041, RED, xf, 0.0)
	for side in [-1.0, 1.0]:
		for lean in [-1.0, 1.0]:
			_at(xf * Transform3D(Basis(Vector3.BACK, lean * 0.22), Vector3(lean * 0.10, 0.45, side * (length / 2.0 - 0.17))), Vector3(0.05, 0.94, 0.06), STEEL.darkened(0.12), 0.5)


## Biển vàng gắn trên rào + đèn báo.
func _board(gate: Transform3D) -> void:
	var at := gate * Transform3D(Basis(Vector3.RIGHT, -0.03), Vector3(-0.03, 1.22, 0))
	_at(at, Vector3(0.035, 0.62, 1.42), INK, 0.7)
	_at(at * Transform3D(Basis(), Vector3(-0.012, 0, 0)), Vector3(0.035, 0.55, 1.35), YELLOW, 0.0)
	for z in [-0.5, 0.5]:
		_at(gate * Transform3D(Basis(), Vector3(0.02, 0.82, z)), Vector3(0.05, 0.75, 0.05), WOOD, 0.5)
	for t in [["CÔNG TRƯỜNG", 0.105, 0.168], ["Đang lắp cống", -0.125, 0.138]]:
		var l := Label3D.new()
		l.text = t[0]
		l.font_size = 96
		l.pixel_size = t[2] / 96.0
		l.outline_size = 6
		l.modulate = INK
		l.outline_modulate = INK
		l.shaded = true
		l.visibility_range_end = 26.0
		l.transform = at * Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(-0.036, t[1], 0))
		add_child(l)
	var lamps := Kit.new()   # đèn báo màu cam trên nóc biển
	for z in [-0.62, 0.62]:
		var p := at * Vector3(0, 0.36, z)
		_box(p, Vector3(0.10, 0.10, 0.10), INK, 0.3)
		lamps.add(Kit.sphere(0.075, 8, 5), Kit.at(p + Vector3(0, 0.09, 0), Vector3(1, 1.15, 1)), Color.WHITE, 0.0)
	var mi := MeshInstance3D.new()
	mi.name = "DenBao"
	mi.mesh = lamps.build()
	_bulbs = StandardMaterial3D.new()
	_bulbs.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = _bulbs
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Cọc gỗ căng dây treo cờ tam giác.
func _rope(posts: Array) -> void:
	for p in posts:
		_limb(_k, p, p + Vector3(0.02, 0.78, 0), 0.026, WOOD.darkened(0.08), 0.4)
	for i in posts.size() - 1:
		var a: Vector3 = posts[i] + Vector3(0, 0.72, 0)
		var b: Vector3 = posts[i + 1] + Vector3(0, 0.72, 0)
		var prev := a
		for s in range(1, 7):
			var t := s / 6.0
			var next := a.lerp(b, t) - Vector3(0, 0.64 * t * (1.0 - t), 0)
			_limb(_q, prev, next, 0.008, INK.lightened(0.25), 0.0, 4)
			var mid := (prev + next) / 2.0
			_q.extrude([Vector2(-0.065, 0), Vector2(0.065, 0), Vector2(0, -0.155)], 0.008, [RED, WHITE, YELLOW][(s + i) % 3], Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.BACK, 0.16 * sin(s * 2.0 + i)), mid), 0.0)
			prev = next


func _cone(at: Vector3, turn: float) -> void:
	_box(at + Vector3(0, 0.018, 0), Vector3(0.32, 0.036, 0.32), ORANGE.darkened(0.22), 0.5, Basis(Vector3.UP, turn))
	_k.lathe([Vector2(0.125, 0.03), Vector2(0.092, 0.17), Vector2(0.068, 0.27), Vector2(0.030, 0.46), Vector2(0, 0.47)], [ORANGE, WHITE, ORANGE, ORANGE.darkened(0.2)], 9, Kit.at(at), 0.6)


# ---------- máy móc, vật liệu ----------

## Máy trộn bê tông: thùng quay nghiêng, khung sắt hai bánh, hộp máy nổ, vô lăng.
func _mixer(xf: Transform3D) -> void:
	for side in [-1.0, 1.0]:   # khung chữ A đỡ hai bên thùng
		for lean in [-1.0, 1.0]:
			_pole(xf, Vector3(side * 0.42, 0.04, lean * 0.34), Vector3(side * 0.42, 0.72, 0.0), 0.030, TANK, 0.5)
		_pole(xf, Vector3(side * 0.42, 0.10, -0.32), Vector3(side * 0.42, 0.10, 0.32), 0.025, TANK, 0.4)
		_k.lathe([Vector2(0, -0.04), Vector2(0.17, -0.04), Vector2(0.19, 0), Vector2(0.17, 0.04), Vector2(0, 0.04)], [STEEL, INK.lightened(0.08), INK.lightened(0.08), STEEL], 12, xf * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(side * 0.50, 0.19, -0.30)), 0.5)
	_pole(xf, Vector3(-0.42, 0.10, -0.32), Vector3(0.42, 0.10, -0.32), 0.025, TANK, 0.4)
	_pole(xf, Vector3(-0.48, 0.72, 0), Vector3(0.48, 0.72, 0), 0.030, STEEL, 0.4)
	var drum := xf * Transform3D(Basis(Vector3.RIGHT, 0.66), Vector3(0, 0.78, 0.02))
	var c := ORANGE.lerp(CEMENT, 0.12)
	_k.lathe([Vector2(0, -0.40), Vector2(0.20, -0.39), Vector2(0.37, -0.16), Vector2(0.385, -0.05), Vector2(0.385, 0.03), Vector2(0.37, 0.12), Vector2(0.235, 0.40), Vector2(0.255, 0.43), Vector2(0.215, 0.43)], [c.darkened(0.16), c, c, STEEL.darkened(0.25), c, c.lerp(CEMENT, 0.35), CEMENT, CEMENT.darkened(0.2)], 16, drum, 0.8)
	_q.lathe([Vector2(0.215, 0.43), Vector2(0.21, 0.18), Vector2(0, 0.16)], [CONCRETE.darkened(0.55), CONCRETE.darkened(0.30)], 12, drum, 0.0)
	_at(xf * Transform3D(Basis(), Vector3(0.66, 0.42, 0.02)), Vector3(0.30, 0.36, 0.36), TANK.lightened(0.06), 0.7)   # hộp máy nổ
	_at(xf * Transform3D(Basis(), Vector3(0.66, 0.63, 0.02)), Vector3(0.34, 0.05, 0.40), TANK.darkened(0.12), 0.5)
	for i in 3:
		_at(xf * Transform3D(Basis(), Vector3(0.66, 0.33 + i * 0.08, 0.205)), Vector3(0.20, 0.028, 0.012), INK, 0.0)
	_k.lathe([Vector2(0.165, -0.012), Vector2(0.195, -0.012), Vector2(0.195, 0.012), Vector2(0.165, 0.012), Vector2(0.165, -0.012)], [INK.lightened(0.12)], 14, xf * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(-0.56, 0.74, 0)), 0.4)   # vô lăng nghiêng thùng
	for a in 3:
		var d := Vector3(0, cos(a * TAU / 3.0), sin(a * TAU / 3.0)) * 0.17
		_pole(xf, Vector3(-0.56, 0.74, 0), Vector3(-0.56, 0.74, 0) + d, 0.011, INK.lightened(0.12), 0.0)


func _sand(at: Vector3) -> void:
	_heap(at, Vector3(0.68, 0.46, 0.56), SAND)
	_heap(at + Vector3(0.36, 0, 0.26), Vector3(0.40, 0.22, 0.34), SAND.darkened(0.06))
	_shovel(at + Vector3(-0.06, 0.34, 0.04), Basis(Vector3.BACK, -0.26) * Basis(Vector3.RIGHT, 0.16))


## Đống cát, đống đất: nón tù hơi lệch, chân loe ra.
func _heap(at: Vector3, size: Vector3, color: Color) -> void:
	_k.lathe([Vector2(1.0, 0.0), Vector2(0.80, 0.20), Vector2(0.50, 0.58), Vector2(0.22, 0.90), Vector2(0, 1.0)], [color.darkened(0.10), color, color.lightened(0.05), color.lightened(0.10)], 13, Transform3D(Basis.from_scale(size) * Basis(Vector3.UP, at.x * 3.0), at), 0.6)


## Xẻng cắm xuống: at = chỗ lưỡi ăn vào đất.
func _shovel(at: Vector3, turn: Basis) -> void:
	var xf := Transform3D(turn, at)
	_at(xf * Transform3D(Basis(), Vector3(0, 0.03, 0)), Vector3(0.20, 0.22, 0.025), STEEL, 0.5)
	_pole(xf, Vector3(0, 0.12, 0), Vector3(0, 0.88, 0), 0.018, WOOD.lightened(0.10), 0.4)
	_pole(xf, Vector3(-0.07, 0.89, 0), Vector3(0.07, 0.89, 0), 0.018, WOOD, 0.4)


## Xe rùa: thùng sắt vát, một bánh trước (hướng +z), hai càng phía sau, đang chở cát.
func _barrow(xf: Transform3D) -> void:
	_k.extrude([Vector2(-0.30, 0.28), Vector2(0.18, 0.28), Vector2(0.42, 0.52), Vector2(-0.40, 0.52)], 0.52, TANK.lightened(0.10), xf, 0.8, 0.03)
	_k.lathe([Vector2(1.0, 0.0), Vector2(0.60, 0.62), Vector2(0, 1.0)], [SAND.darkened(0.04), SAND.lightened(0.06)], 10, xf * Transform3D(Basis.from_scale(Vector3(0.23, 0.16, 0.36)), Vector3(0, 0.515, 0.0)), 0.3)
	_k.lathe([Vector2(0.05, -0.05), Vector2(0.15, -0.05), Vector2(0.175, 0), Vector2(0.15, 0.05), Vector2(0.05, 0.05)], [STEEL, INK.lightened(0.06), INK.lightened(0.06), STEEL], 12, xf * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0, 0.175, 0.50)), 0.5)
	for side in [-1.0, 1.0]:
		_pole(xf, Vector3(side * 0.09, 0.18, 0.52), Vector3(side * 0.20, 0.30, -0.25), 0.020, STEEL, 0.4)
		_pole(xf, Vector3(side * 0.20, 0.30, -0.25), Vector3(side * 0.23, 0.46, -0.82), 0.020, STEEL, 0.4)
		_pole(xf, Vector3(side * 0.23, 0.45, -0.72), Vector3(side * 0.235, 0.49, -0.90), 0.028, RED.darkened(0.1), 0.0)
		_pole(xf, Vector3(side * 0.20, 0.30, -0.22), Vector3(side * 0.21, 0.0, -0.30), 0.020, STEEL, 0.4)


## Bao xi măng xếp chồng, nón bảo hộ để quên trên cùng.
func _bags(at: Vector3) -> void:
	var shape := [Vector2(-0.20, 0.03), Vector2(-0.16, 0.0), Vector2(0.16, 0.0), Vector2(0.20, 0.03), Vector2(0.20, 0.10), Vector2(0.15, 0.135), Vector2(-0.15, 0.135), Vector2(-0.20, 0.10)]
	var i := 0
	for p in [[-0.30, 0, 0.03], [0.30, 0, -0.05], [-0.30, 1, -0.06], [0.28, 1, 0.07], [-0.02, 2, 0.12]]:
		var xf := Transform3D(Basis(Vector3.UP, p[2]), at + Vector3(p[0], p[1] * 0.135, 0.02 * (i % 2)))
		_k.extrude(shape, 0.54, CEMENT.lightened(0.05 * (i % 2)), xf, 0.6, 0.05)
		_at(xf * Transform3D(Basis(), Vector3(0, 0.137, 0)), Vector3(0.17, 0.006, 0.28), Color(0.30, 0.42, 0.58), 0.0)   # nhãn xanh
		i += 1
	var hat := at + Vector3(-0.02, 0.405, 0.02)
	_k.lathe([Vector2(0.17, 0.0), Vector2(0.125, 0.012), Vector2(0.12, 0.06), Vector2(0.075, 0.115), Vector2(0, 0.13)], [YELLOW.darkened(0.08), YELLOW, YELLOW, YELLOW.lightened(0.08)], 12, Kit.at(hat), 0.5)


## Chồng ống cống lớn chờ lắp: hai dưới, một trên, miệng quay ra đường.
func _pipes(at: Vector3) -> void:
	for p in [[-0.40, 0.375], [0.40, 0.375], [0.0, 1.055]]:
		_pipe(Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(p[0], p[1], 0)), 0.36, 1.05)
	for side in [-1.0, 1.0]:   # nêm gỗ chống lăn
		_box(at + Vector3(side * 0.80, 0.06, 0.30), Vector3(0.12, 0.12, 0.16), WOOD, 0.4)


## Gạch vỉa hè nạy lên, xếp lại chờ lát.
func _slabs(at: Vector3) -> void:
	for i in 5:
		_box(at + Vector3(0.02 * (i % 2), 0.035 + i * 0.066, 0.015 * (i % 3)), Vector3(0.50, 0.056, 0.50), CONCRETE.lightened(0.10 - 0.05 * (i % 3)), 0.5, Basis(Vector3.UP, 0.09 * sin(i * 2.3)))
	_box(at + Vector3(-0.38, 0.23, 0.05), Vector3(0.05, 0.48, 0.48), CONCRETE.lightened(0.05), 0.5, Basis(Vector3.BACK, -0.28))


## Giàn giáo tre dựng trước căn nhà cuối: hai nhịp, sàn ván, cây chống chéo, chỗ nào giao nhau thì buộc lạt.
func _scaffold() -> void:
	var z := 2.62
	var xs := [28.75, 30.05, 31.35, 32.55]
	for x in xs:
		_limb(_k, Vector3(x, 0, z), Vector3(x + 0.04, 5.35, z - 0.03), 0.040, BAMBOO, 0.5)
	for y in [1.62, 3.42, 4.75]:
		_limb(_k, Vector3(28.45, y, z + 0.06), Vector3(32.85, y + 0.05, z + 0.06), 0.034, BAMBOO.lightened(0.06), 0.5)
		for x in xs:
			_limb(_k, Vector3(x, y - 0.05, z + 0.16), Vector3(x, y - 0.05, 1.56), 0.028, BAMBOO.darkened(0.08), 0.0)
			_box(Vector3(x + 0.015, y, z + 0.03), Vector3(0.12, 0.11, 0.17), WOOD.darkened(0.25), 0.0)
	_limb(_k, Vector3(31.35, 0.15, z + 0.12), Vector3(28.75, 3.40, z + 0.12), 0.030, BAMBOO.darkened(0.05), 0.4)
	_limb(_k, Vector3(30.05, 1.70, z + 0.12), Vector3(32.55, 4.72, z + 0.12), 0.030, BAMBOO.darkened(0.05), 0.4)
	for i in 3:   # sàn ván
		_box(Vector3(30.65 + 0.06 * i, 1.68, z - 0.10 - i * 0.24), Vector3(4.0, 0.045, 0.22), WOOD.lightened(0.04 + 0.06 * i), 0.4)
	_k.lathe([Vector2(0, 0), Vector2(0.10, 0), Vector2(0.14, 0.22), Vector2(0.12, 0.22), Vector2(0, 0.19)], [INK, INK.lightened(0.15), INK.lightened(0.2), CEMENT], 10, Kit.at(Vector3(29.45, 1.70, z - 0.12)), 0.4)   # xô vữa


# ---------- khối ----------

func _box(pos: Vector3, size: Vector3, color: Color, outline := 0.4, turn := Basis()) -> void:
	_at(Transform3D(turn, pos), size, color, outline)


func _at(xf: Transform3D, size: Vector3, color: Color, outline: float) -> void:
	var m := BoxMesh.new()
	m.size = size
	(_q if outline <= 0.0 else _k).add(m, xf, color, outline)


func _pole(xf: Transform3D, a: Vector3, b: Vector3, r: float, color: Color, outline: float) -> void:
	_limb(_q if outline <= 0.0 else _k, xf * a, xf * b, r, color, outline)


## Thanh tròn nối hai điểm.
func _limb(k: RefCounted, a: Vector3, b: Vector3, r: float, color: Color, outline: float, seg := 6) -> void:
	var up := (b - a).normalized()
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.BACK).normalized()
	k.add(Kit.cone(r, r, a.distance_to(b), seg), Transform3D(Basis(side, up, side.cross(up)), (a + b) / 2.0), color, outline)
