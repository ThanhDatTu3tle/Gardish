extends RefCounted
## Sạp hàng của chợ cóc: bàn thịt cô Bủm, tấm bạt rau cậu Ba, chiếu đồ khô bà Hai, kệ hàng trước Tạp hóa, giỏ nhựa đi chợ, quang gánh.
## Nặn hết bằng code, nướng sẵn ra assets/models/cho_<tên>_0.res (thân, có viền), _1.res (chi tiết nhỏ, không viền), _2.res (khối đơn giản chỉ để đổ bóng):
## sửa hình xong chạy lại scripts/dev/bake_market.gd. Mét; gốc ở sàn giữa sạp, mặt trước nhìn +z (ra đường).
## SPOTS = chỗ của từng loại hàng trong sạp, giao diện treo nhãn giá theo đó. Soi: model_view `--view=cho_bum|cho_ba|cho_hai|cho_tap_hoa|cho_gio`.

const Kit := preload("res://scripts/view/mesh_kit.gd")
const Furniture := preload("res://scripts/view/furniture.gd")
const UiKit := preload("res://scripts/ui/kit.gd")

const BAKED := "res://assets/models/cho_%s_%d.res"
const FAR := 11.0              ## camera xa hơn chừng này mét thì bỏ viền, xa hơn FAR_BITS thì bỏ luôn chi tiết nhỏ (nhìn từ quán không thấy khác, nhẹ một nửa)
const FAR_BITS := 17.0
const LIST := ["bum", "ba", "hai", "tap_hoa", "gio", "gio_bum", "gio_ba", "gio_hai", "ganh"]

## Loại hàng -> [chỗ (đáy đống hàng), bán kính đống]
const SPOTS := {
	"bum": {"pork": [Vector3(-0.47, 0.475, 0.10), 0.30], "cha_lua": [Vector3(0.44, 0.475, 0.14), 0.20], "lap_xuong": [Vector3(0.56, 1.44, -0.34), 0.24]},
	"ba": {"herbs": [Vector3(-0.87, 0.02, 0.33), 0.27], "cucumber": [Vector3(-0.29, 0.02, 0.37), 0.27], "carrot": [Vector3(0.30, 0.02, 0.37), 0.27], "wood_ear": [Vector3(0.88, 0.02, 0.33), 0.27]},
	"hai": {"bread": [Vector3(-0.64, 0.02, 0.20), 0.38], "quail_egg": [Vector3(0.02, 0.02, 0.38), 0.24], "pate": [Vector3(0.62, 0.02, 0.40), 0.24], "flour": [Vector3(0.50, 0.02, -0.17), 0.30]},
	"tap_hoa": {"herbs": [Vector3(-1.10, 0.27, 0.36), 0.19], "cucumber": [Vector3(-0.66, 0.27, 0.36), 0.19], "carrot": [Vector3(-0.22, 0.27, 0.36), 0.19],
		"wood_ear": [Vector3(0.22, 0.27, 0.36), 0.19], "quail_egg": [Vector3(0.66, 0.27, 0.36), 0.19], "pate": [Vector3(1.10, 0.27, 0.36), 0.19],
		"pork": [Vector3(-1.00, 0.52, -0.08), 0.21], "cha_lua": [Vector3(-0.50, 0.52, -0.08), 0.21], "lap_xuong": [Vector3(0.0, 0.52, -0.08), 0.21], "flour": [Vector3(0.50, 0.52, -0.08), 0.21], "bread": [Vector3(1.00, 0.52, -0.08), 0.21]},
}
## Nhãn giá treo ở đâu so với chỗ đặt hàng; không ghi thì nằm ngay trước rổ.
const TAGS := {"bum/lap_xuong": Vector3(0, -0.55, 0.02), "bum/pork": Vector3(0, 0.02, 0.24), "bum/cha_lua": Vector3(0, 0.02, 0.24), "hai/flour": Vector3(0.02, 0.16, 0.20), "hai/quail_egg": Vector3(0, 0.0, 0.26)}
## Bảng tên: [chữ, tâm, cao chữ, màu, góc nghiêng, ngả ra sau]
const SIGNS := {
	"bum": ["THỊT CÔ BỦM", Vector3(-0.30, 0.245, 0.468), 0.105, Color(0.96, 0.92, 0.80), 0.0, 0.0],
	"ba": ["RAU CẬU BA", Vector3(-1.02, 0.60, -0.383), 0.082, Color(0.20, 0.38, 0.17), 0.05, 0.0],
	"hai": ["BÀ HAI", Vector3(-0.92, 0.60, -0.383), 0.105, Color(0.55, 0.17, 0.13), -0.04, 0.0],
}

const WOOD := Color(0.60, 0.43, 0.28)
const BAMBOO := Color(0.80, 0.62, 0.37)
const STEEL := Color(0.72, 0.75, 0.75)
const GREEN := Color(0.40, 0.60, 0.27)

static var _rng := RandomNumberGenerator.new()


## Một sạp: node gồm thân có viền, chi tiết nhỏ, bảng tên.
static func build(id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Sap_" + id
	for i in 3:
		var mesh: Mesh = load(BAKED % [id, i]) if ResourceLoader.exists(BAKED % [id, i]) else make(id)[i]
		if mesh.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.name = ["Than", "ChiTiet", "Bong"][i]
		root.add_child(mi)
		match i:
			0:
				Furniture.dress(mi, Color.WHITE, 0.9)
				(mi.get_node("Vien") as MeshInstance3D).visibility_range_end = FAR
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			1:
				mi.material_override = Furniture.toon(Color.WHITE, 0.9)
				mi.visibility_range_end = FAR_BITS
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			2:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	if SIGNS.has(id):
		var s: Array = SIGNS[id]
		var l := Label3D.new()
		l.name = "BangTen"
		l.text = s[0]
		l.font = UiKit.bold()
		l.font_size = 48
		l.pixel_size = s[2] / 48.0 * 1.25
		l.outline_size = 0
		l.modulate = s[3]
		l.shaded = true
		l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		l.position = s[1]
		l.rotation = Vector3(s[5], 0, s[4])
		root.add_child(l)
	return root


## Nặn lại từ đầu: [thân có viền, chi tiết, khối đổ bóng].
static func make(id: String) -> Array:
	_rng.seed = 11
	var k := Kit.new()
	var q := Kit.new()
	match id:
		"bum": _bum(k, q)
		"ba": _ba(k, q)
		"hai": _hai(k, q)
		"tap_hoa": _grocery(k, q)
		"gio": _bag(k, q)
		"ganh": _yoke(k, q)
		"gio_bum":   # phần đồ đã mua nằm trong giỏ, khoe lên khỏi miệng giỏ
			_cha_lua(k, q, Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.BACK, 1.15), Vector3(0.02, 0.17, 0.075)), false)
			_belly(k, q, Transform3D(Basis(Vector3.UP, 1.2) * Basis(Vector3.BACK, 0.9), Vector3(-0.035, 0.12, 0.08)), 0.20, 0.09)
		"gio_ba":
			for i in 2:
				_herb_bunch(k, q, Transform3D(Basis(Vector3.UP, 1.9 + 1.3 * i) * Basis(Vector3.BACK, 0.95), Vector3(0.03 - 0.06 * i, 0.19, -0.005 - 0.03 * i)), i)
			for i in 2:
				_spindle(k, Transform3D(Basis(Vector3.UP, 0.8 * i) * Basis(Vector3.BACK, 1.2), Vector3(-0.05 + 0.09 * i, 0.17, 0.0)), 0.20, [0.006, 0.019, 0.030, 0.012], [Color(0.90, 0.47, 0.15), Color(0.90, 0.47, 0.15), Color(0.93, 0.52, 0.20), Color(0.50, 0.58, 0.24)], 6, 0.0, 0.4)
		"gio_hai":
			for i in 3:
				_loaf(k, q, Transform3D(Basis(Vector3.UP, 1.4 + 0.5 * i) * Basis(Vector3.BACK, 1.12), Vector3(-0.05 + 0.05 * i, 0.20, -0.095 + 0.015 * i)), 0.29, i)
	return [k.build(false, true) if not k.verts.is_empty() else ArrayMesh.new(), q.build() if not q.verts.is_empty() else ArrayMesh.new(), _shade(id)]


## Bóng đổ: vài khối hộp, khối trụ thô thay cho cả nghìn mặt của hàng hoá.
static func _shade(id: String) -> ArrayMesh:
	var k := Kit.new()
	var tub := func(at: Vector3, r: float, h: float) -> void: k.add(Kit.cone(r, r * 0.72, h, 9), Kit.at(at + Vector3(0, h / 2.0, 0)), Color.WHITE)
	var box := func(at: Vector3, size: Vector3) -> void: _box(k, at, size, Color.WHITE)
	match id:
		"bum":
			box.call(Vector3(0, 0.45, 0), Vector3(1.84, 0.05, 0.84))
			for sx in [-0.84, 0.84]:
				for sz in [-0.33, 0.33]:
					box.call(Vector3(sx, 0.21, sz), Vector3(0.075, 0.42, 0.075))
				box.call(Vector3(sx * 1.045, 0.76, -0.39), Vector3(0.04, 1.52, 0.04))
			box.call(Vector3(0, 1.475, -0.35), Vector3(1.96, 0.04, 0.04))
			box.call(Vector3(-0.30, 0.245, 0.445), Vector3(1.02, 0.225, 0.03))
			box.call(Vector3(-0.45, 0.53, 0.08), Vector3(0.52, 0.12, 0.30))
			box.call(Vector3(0.44, 0.55, 0.12), Vector3(0.34, 0.16, 0.30))
			box.call(Vector3(0.76, 0.60, -0.12), Vector3(0.22, 0.25, 0.16))
			for i in 5:
				box.call(Vector3(0.56 + (i - 2) * 0.125, 1.21, -0.34), Vector3(0.04, 0.44, 0.04))
		"ba":
			for item in SPOTS.ba:
				tub.call(SPOTS.ba[item][0], 0.28, 0.17)
			for x in [-0.56, 0.03, 0.62]:
				tub.call(Vector3(x, 0.05, -0.25), 0.26, 0.24)
			box.call(SIGNS.ba[1], Vector3(0.80, 0.24, 0.03))
			box.call(Vector3(SIGNS.ba[1].x, 0.3, SIGNS.ba[1].z), Vector3(0.05, 0.6, 0.04))
		"hai":
			tub.call(SPOTS.hai.bread[0], 0.39, 0.27)
			tub.call(SPOTS.hai.flour[0] + Vector3(-0.20, 0, 0.02), 0.21, 0.36)
			tub.call(SPOTS.hai.flour[0] + Vector3(0.31, 0, 0.05), 0.18, 0.31)
			box.call(SPOTS.hai.pate[0] + Vector3(0, 0.09, 0), Vector3(0.40, 0.18, 0.26))
			box.call(Vector3(-0.02, 0.14, -0.28), Vector3(0.40, 0.24, 0.07))
			box.call(SIGNS.hai[1], Vector3(0.62, 0.24, 0.03))
			box.call(Vector3(SIGNS.hai[1].x, 0.3, SIGNS.hai[1].z), Vector3(0.05, 0.6, 0.04))
		"tap_hoa":
			box.call(Vector3(0, 0.23, 0.36), Vector3(2.72, 0.05, 0.46))
			box.call(Vector3(0, 0.48, -0.08), Vector3(2.62, 0.05, 0.48))
			for sx in [-1.26, 0.0, 1.26]:
				box.call(Vector3(sx, 0.115, 0.54), Vector3(0.07, 0.23, 0.06))
				box.call(Vector3(sx, 0.24, -0.27), Vector3(0.07, 0.48, 0.06))
			for item in SPOTS.tap_hoa:
				tub.call(SPOTS.tap_hoa[item][0], 0.19, 0.15)
		"gio":
			tub.call(Vector3.ZERO, 0.15, 0.20)
		"ganh":
			for s in [-1.0, 1.0]:
				tub.call(Vector3(s * 0.62, 0.16, 0), 0.22, 0.20)
			box.call(Vector3(0, 0.78, 0), Vector3(1.36, 0.04, 0.04))
	return k.build() if not k.verts.is_empty() else ArrayMesh.new()


# ---------- ba sạp ----------

static func _bum(k: RefCounted, q: RefCounted) -> void:
	# bàn gỗ thấp: bốn tấm ván, chân, giằng
	for i in 4:
		_box(k, Vector3(0, 0.448, -0.315 + 0.21 * i), Vector3(1.84 + 0.03 * (i % 2), 0.045, 0.20), WOOD.lightened(0.10 + 0.05 * ((i * 3) % 4)), 0.5)
	for sx in [-0.84, 0.84]:
		for sz in [-0.33, 0.33]:
			_box(k, Vector3(sx, 0.212, sz), Vector3(0.075, 0.424, 0.075), WOOD, 0.5)
		_box(q, Vector3(sx, 0.14, 0), Vector3(0.045, 0.06, 0.6), WOOD.darkened(0.12))
	_box(k, Vector3(0, 0.39, 0.36), Vector3(1.66, 0.07, 0.03), WOOD.darkened(0.08), 0.0)
	# bảng tên treo trước bàn, dây kẽm
	_box(k, Vector3(-0.30, 0.245, 0.445), Vector3(1.02, 0.225, 0.028), Color(0.62, 0.20, 0.16), 0.6)
	for sx in [-0.70, 0.10]:
		_rod(q, Vector3(sx, 0.355, 0.45), Vector3(sx, 0.445, 0.425), 0.006, STEEL.darkened(0.3))
	# lá chuối lót
	for l in [[Vector3(-0.62, 0.474, 0.06), 0.30, 0.70, 0.12], [Vector3(-0.30, 0.476, 0.13), 0.28, 0.66, -0.35], [Vector3(0.44, 0.474, 0.13), 0.26, 0.56, 1.45]]:
		_banana_leaf(q, l[0], l[1], l[2], l[3])
	for item in ["pork", "cha_lua", "lap_xuong"]:
		pile(k, q, item, SPOTS.bum[item][0], SPOTS.bum[item][1], item == "lap_xuong")
	# sào treo lạp xưởng
	for sx in [-0.88, 0.88]:
		_rod(k, Vector3(sx, 0, -0.42), Vector3(sx, 1.52, -0.36), 0.022, BAMBOO.darkened(0.15), 0.5)
	_rod(k, Vector3(-0.98, 1.475, -0.35), Vector3(0.98, 1.475, -0.35), 0.020, BAMBOO.darkened(0.05), 0.5)
	# thớt tròn + dao phay
	k.lathe([Vector2(0.155, 0), Vector2(0.158, 0.065), Vector2(0.142, 0.072), Vector2(0, 0.070)], [Color(0.62, 0.44, 0.27), Color(0.72, 0.54, 0.35), Color(0.80, 0.64, 0.45)], 12, Kit.at(Vector3(0.07, 0.471, 0.18)), 0.6)
	q.lathe([Vector2(0.10, 0.0735), Vector2(0.07, 0.0735)], [Color(0.70, 0.53, 0.35)], 12, Kit.at(Vector3(0.07, 0.471, 0.18)), 0.0)
	var knife := Transform3D(Basis(Vector3.UP, 0.55) * Basis(Vector3.BACK, 0.06), Vector3(0.10, 0.556, 0.15))
	_box_at(k, knife, Vector3(0.19, 0.010, 0.095), STEEL.lightened(0.12), 0.35)
	_box_at(q, knife * Kit.at(Vector3(0, 0.0055, 0.040)), Vector3(0.19, 0.002, 0.014), Color(0.93, 0.95, 0.95))
	_rod(k, knife * Vector3(0.09, 0.004, -0.025), knife * Vector3(0.21, 0.010, -0.025), 0.014, Color(0.36, 0.24, 0.17), 0.35)
	_scale(k, q, Transform3D(Basis(Vector3.UP, -0.12), Vector3(0.76, 0.471, -0.12)))


static func _ba(k: RefCounted, q: RefCounted) -> void:
	_sheet(q, Vector2(2.55, 1.36), func(u: float, _v: float) -> Color:
		return Color(0.25, 0.44, 0.65) if absf(fposmod(u * 8.0, 1.0) - 0.5) > 0.13 else Color(0.42, 0.60, 0.78))
	for c in [[-1.20, 0.60, 0.3], [1.20, 0.60, -0.4], [-1.22, -0.60, 0.9], [1.22, -0.60, 0.2]]:   # gạch chặn góc bạt
		_box(k, Vector3(c[0], 0.045, c[1]), Vector3(0.17, 0.065, 0.085), Color(0.66, 0.36, 0.27), 0.5, Basis(Vector3.UP, c[2]))
	# hàng sau kê trên ván cho cao hơn
	_box(k, Vector3(0.02, 0.085, -0.25), Vector3(1.72, 0.035, 0.44), WOOD.lightened(0.14), 0.4)
	for sx in [-0.62, 0.66]:
		_box(q, Vector3(sx, 0.04, -0.25), Vector3(0.10, 0.06, 0.40), WOOD.darkened(0.1))
	var bowls := {"herbs": Color(0.80, 0.29, 0.25), "cucumber": BAMBOO, "carrot": Color(0.28, 0.52, 0.72), "wood_ear": BAMBOO}
	for item in SPOTS.ba:
		_bowl(k, SPOTS.ba[item][0], SPOTS.ba[item][1], bowls[item])
		pile(k, q, item, SPOTS.ba[item][0] + Vector3(0, 0.065, 0), 0.205)
	for extra in [["tomato", Vector3(-0.56, 0.10, -0.25), BAMBOO], ["lettuce", Vector3(0.03, 0.10, -0.26), Color(0.35, 0.60, 0.42)], ["chili", Vector3(0.62, 0.10, -0.25), BAMBOO.darkened(0.08)]]:
		_bowl(k, extra[1], 0.25, extra[2])
		pile(k, q, extra[0], extra[1] + Vector3(0, 0.06, 0), 0.19)
	_stake(k, q, SIGNS.ba[1], Vector2(0.80, 0.24), SIGNS.ba[4], Color(0.84, 0.72, 0.50))


static func _hai(k: RefCounted, q: RefCounted) -> void:
	_sheet(q, Vector2(2.24, 1.32), func(u: float, v: float) -> Color:   # chiếu cói viền đỏ
		var edge := minf(minf(u, 1.0 - u) * 2.24, minf(v, 1.0 - v) * 1.32)
		return Color(0.70, 0.27, 0.22) if edge > 0.11 and edge < 0.20 else (Color(0.84, 0.74, 0.52) if int(u * 22.0) % 2 == 0 else Color(0.79, 0.68, 0.46)), Vector2i(22, 12))
	var at: Vector3 = SPOTS.hai.bread[0]
	_bowl(k, at, 0.38, BAMBOO, 0.21)
	pile(k, q, "bread", at + Vector3(0, 0.10, 0), 0.30)
	pile(k, q, "quail_egg", SPOTS.hai.quail_egg[0], SPOTS.hai.quail_egg[1])
	pile(k, q, "pate", SPOTS.hai.pate[0], SPOTS.hai.pate[1])
	pile(k, q, "flour", SPOTS.hai.flour[0], 0.30, true)
	# chai nước mắm, nước tương đứng phía sau
	for i in 4:
		var c: Color = [Color(0.45, 0.20, 0.12), Color(0.24, 0.15, 0.12)][i % 2]
		k.lathe([Vector2(0.040, 0), Vector2(0.041, 0.155), Vector2(0.016, 0.205), Vector2(0.016, 0.235), Vector2(0.020, 0.237), Vector2(0.019, 0.262), Vector2(0, 0.262)],
			[c, c, c, c.lightened(0.2), Color(0.80, 0.25, 0.20), Color(0.86, 0.33, 0.27)], 8, Kit.at(Vector3(-0.17 + 0.105 * i, 0.02, -0.30 + 0.05 * (i % 2))), 0.5)
		q.lathe([Vector2(0.0425, 0.045), Vector2(0.0425, 0.115)], [Color(0.93, 0.87, 0.70)], 8, Kit.at(Vector3(-0.17 + 0.105 * i, 0.02, -0.30 + 0.05 * (i % 2))), 0.0)
	_stake(k, q, SIGNS.hai[1], Vector2(0.62, 0.24), SIGNS.hai[4], Color(0.84, 0.72, 0.50))


## Kệ gỗ hai bậc bày trước cửa Tạp hóa: đủ mọi thứ, mỗi thứ một khay.
static func _grocery(k: RefCounted, q: RefCounted) -> void:
	for tier in [[0.23, 0.36, 2.72, 0.46], [0.48, -0.08, 2.62, 0.48]]:
		_box(k, Vector3(0, tier[0], tier[1]), Vector3(tier[2], 0.05, tier[3]), WOOD.lightened(0.10), 0.6)
		_box(k, Vector3(0, tier[0] + 0.045, tier[1] + tier[3] / 2.0 - 0.012), Vector3(tier[2], 0.075, 0.025), WOOD.lightened(0.02), 0.4)
	for sx in [-1.26, 0.0, 1.26]:
		_box(k, Vector3(sx, 0.115, 0.54), Vector3(0.07, 0.23, 0.06), WOOD, 0.4)
		_box(k, Vector3(sx, 0.24, -0.27), Vector3(0.07, 0.48, 0.06), WOOD, 0.4)
	_box(k, Vector3(0, 0.12, 0.12), Vector3(2.6, 0.20, 0.02), WOOD.darkened(0.30), 0.0)
	for item in SPOTS.tap_hoa:
		var s: Array = SPOTS.tap_hoa[item]
		if ["pork", "cha_lua", "lap_xuong"].has(item):   # mâm nhôm lót lá chuối
			q.lathe([Vector2(0.19, 0.0), Vector2(0.215, 0.018), Vector2(0.20, 0.018), Vector2(0, 0.010)], [STEEL, STEEL.lightened(0.15), Color(0.42, 0.58, 0.32)], 12, Kit.at(s[0]), 0.0)
		elif not ["pate", "quail_egg", "flour"].has(item):
			_bowl(k, s[0], 0.205, [BAMBOO, Color(0.80, 0.29, 0.25), Color(0.28, 0.52, 0.72), Color(0.35, 0.60, 0.42)][hash(item) % 4], 0.10)
		pile(k, q, item, s[0] + Vector3(0, 0.045 if not ["pate", "quail_egg", "flour"].has(item) else 0.0, 0), 0.155)


# ---------- từng loại hàng ----------

## Một đống hàng, đáy ở `at`, trải trong bán kính r. big: bày kiểu lớn (lạp xưởng treo sào, bao bột).
static func pile(k: RefCounted, q: RefCounted, item: String, at: Vector3, r: float, big := false) -> void:
	match item:
		"pork":
			var slabs := [[-0.62, -0.32, 0.0, 0.10], [0.08, -0.40, 0.0, -0.06], [-0.30, 0.42, 0.0, -0.12], [0.55, 0.32, 0.0, 0.20], [-0.28, 0.02, 1.0, 0.30]] if r > 0.25 else [[-0.35, -0.30, 0.0, 0.15], [0.35, 0.05, 0.0, -0.2], [-0.05, -0.05, 1.0, 0.5]]
			for i in slabs.size():
				var s: Array = slabs[i]
				var xf := Transform3D(Basis(Vector3.UP, s[3]), at + Vector3(s[0] * r, s[2] * 0.078, s[1] * r))
				if i == 3:
					_lean(k, xf)
				else:
					_belly(k, q, xf, 0.25 + 0.03 * (i % 2), 0.125)
		"cha_lua":
			var spots := [[-0.55, 0.0], [0.05, 0.0], [0.65, 0.0], [-0.25, 1.0], [0.35, 1.0]]
			for i in spots.size():
				var xf := Transform3D(Basis(Vector3.UP, PI / 2.0 + _rng.randf_range(-0.05, 0.05)), at + Vector3(spots[i][0] * r, 0.060 + spots[i][1] * 0.098, -0.02 + 0.03 * (i % 2)))
				_cha_lua(k, q, xf, i == 4)
		"lap_xuong":
			if big:   # treo từng dây trên sào
				for i in 5:
					for j in 3:
						_link(k, Transform3D(Basis(Vector3.BACK, PI / 2.0 + 0.05 * (i % 3 - 1)), at + Vector3((i - 2) * r * 0.52, -0.085 - j * 0.150, 0.010 * (i % 2))), 0.142, i + j)
					_rod(q, at + Vector3((i - 2) * r * 0.52, 0.055, 0), at + Vector3((i - 2) * r * 0.52, -0.015, 0), 0.005, Color(0.86, 0.78, 0.60))
			else:
				for i in 9:
					_link(k, Transform3D(Basis(Vector3.UP, 0.35 + 0.12 * (i % 3)), at + Vector3((i % 3 - 1) * 0.02, 0.020 + 0.030 * (i / 5), ((i % 5) - 2 + 0.5 * (i / 5)) * r * 0.32)), 0.19, i)
		"cucumber":
			_scatter(at, r, 14, 0.048, func(xf: Transform3D, i: int): _spindle(k, xf, 0.225, [0.012, 0.029, 0.028, 0.010], [Color(0.62, 0.70, 0.36), Color(0.31, 0.50, 0.21).lightened(0.05 * (i % 3)), Color(0.39, 0.59, 0.26).lightened(0.04 * (i % 2)), Color(0.66, 0.75, 0.40)], 6, 0.018, 0.45))
		"carrot":
			_scatter(at, r, 13, 0.048, func(xf: Transform3D, i: int):
				var c := Color(0.90, 0.47, 0.15).lightened(0.05 * (i % 3))
				_spindle(k, xf, 0.205, [0.006, 0.019, 0.032, 0.013], [c.darkened(0.1), c, c.lightened(0.05), Color(0.50, 0.58, 0.24)], 6, 0.0, 0.45)
				for s in [-0.6, 0.2, 0.9]:
					_leaf(q, xf * Transform3D(Basis(Vector3.RIGHT, s) * Basis(Vector3.BACK, 0.25), Vector3(0.095, 0.0, 0)), 0.085, 0.020, Color(0.38, 0.58, 0.24)))
		"herbs":
			for i in 7:
				var a := i * TAU / 6.0
				var out := r * 0.62 if i < 6 else 0.0
				var xf := Transform3D(Basis(Vector3.UP, -a + 0.4) * Basis(Vector3.BACK, 0.42 if i < 6 else 1.2), at + Vector3(cos(a) * out * 0.55, 0.045 + (0.05 if i == 6 else 0.0), sin(a) * out * 0.55))
				_herb_bunch(k, q, xf, i)
		"wood_ear":
			for i in 16:   # tai nấm: miếng mỏng quăn mép, dựng xiên đủ hướng
				var a := i * 2.39996
				var f := sqrt((i + 0.35) / 16.0)
				var lean := Basis(Vector3.UP, a) * Basis(Vector3.BACK, -0.25 - 0.55 * f) * Basis(Vector3.RIGHT, 0.35 * sin(i * 1.9))
				_ear(k, Transform3D(lean, at + Vector3(cos(a) * f * r * 0.80, 0.030 + 0.085 * (1.0 - f * f), sin(a) * f * r * 0.80)), 0.070 + 0.012 * (i % 3), i)
		"bread":
			var n := 11 if r > 0.25 else 6
			for i in n:
				var row := i / 4
				var xf := Transform3D(Basis(Vector3.UP, PI / 2.0 + 0.10 * (i % 3 - 1) + 0.25 * row) * Basis(Vector3.BACK, 0.10), at + Vector3(((i % 4) - 1.5 + 0.35 * row) * r * 0.46, 0.05 + 0.085 * row, _rng.randf_range(-0.03, 0.03)))
				_loaf(k, q, xf, minf(0.36, r * 1.7), i)
		"quail_egg":
			var cols := 5 if r > 0.2 else 4
			var step := r * 2.0 / cols
			_box(k, at + Vector3(0, 0.024, 0), Vector3(step * cols + 0.03, 0.048, step * (cols - 1) + 0.03), Color(0.66, 0.60, 0.52), 0.5)
			for i in cols * (cols - 1):
				_egg(q, Kit.at(at + Vector3((i % cols - (cols - 1) / 2.0) * step, 0.034, (i / cols - (cols - 2) / 2.0) * step)), step * 0.43, i)
		"pate":
			var tins := [[-1, -1, 0], [0, -1, 0], [1, -1, 0], [-1, 0, 0], [0, 0, 0], [1, 0, 0], [-0.5, -0.6, 1], [0.5, -0.5, 1]] if r > 0.2 else [[-0.55, -0.4, 0], [0.55, -0.4, 0], [0, 0.5, 0], [0, -0.1, 1]]
			for t in tins:
				_tin(k, q, Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.3, 0.3)), at + Vector3(t[0] * 0.150, t[2] * 0.112, t[1] * 0.150)))
		"flour":
			if big:
				_sack(k, q, Kit.at(at + Vector3(-0.20, 0, 0.02)), 1.0)
				_sack(k, q, Kit.at(at + Vector3(0.31, 0, 0.05)), 0.88)
			else:
				_sack(k, q, Kit.at(at, Vector3(0.72, 0.62, 0.72)), 1.0)
		"tomato":
			_scatter(at, r, 11, 0.052, func(xf: Transform3D, i: int):
				var c := Color(0.82, 0.25, 0.17).lightened(0.05 * (i % 3))
				k.lathe([Vector2(0.038, -0.034), Vector2(0.063, 0.002), Vector2(0.046, 0.036), Vector2(0.0, 0.030)], [c, c, c.lightened(0.06)], 8, xf * Transform3D(Basis(Vector3.RIGHT, 0.4 * sin(i)), Vector3(0, 0.02, 0)), 0.5)
				_leaf(q, xf * Transform3D(Basis(Vector3.RIGHT, 0.4 * sin(i)), Vector3(-0.022, 0.053, 0)), 0.045, 0.016, Color(0.36, 0.52, 0.22)))
		"lettuce":
			for i in 3:
				_cabbage(k, q, at + Vector3([-0.52, 0.52, 0.02][i] * r, 0.020, [-0.30, -0.26, 0.45][i] * r), 0.105, i)
		"chili":
			_scatter(at, r, 24, 0.040, func(xf: Transform3D, i: int):
				var c := Color(0.79, 0.15, 0.11) if i % 5 != 0 else Color(0.52, 0.60, 0.20)
				_spindle(q, xf, 0.135, [0.003, 0.014, 0.007], [c, c.lightened(0.04), Color(0.38, 0.55, 0.22)], 5, 0.012, 0.0))


## Rải n món thành đống tròn: thấp ở rìa, cao ở giữa. make(khung, số thứ tự).
static func _scatter(at: Vector3, r: float, n: int, thick: float, make_one: Callable) -> void:
	for i in n:
		var a := i * 2.39996
		var f := sqrt((i + 0.35) / n)
		var tall := (1.0 - f * f) * thick * sqrt(float(n)) * 0.72 + f * f * 0.022
		var lean := Basis(Vector3.UP, a * 1.7 + 0.5) * Basis(Vector3.BACK, _rng.randf_range(-0.16, 0.16))
		make_one.call(Transform3D(lean, at + Vector3(cos(a) * f * r * 0.96, thick * 0.55 + tall, sin(a) * f * r * 0.96)), i)


## Miếng ba chỉ: da, mỡ, nạc xen lớp, thấy rõ ở mặt cắt.
static func _belly(k: RefCounted, q: RefCounted, xf: Transform3D, long: float, deep: float) -> void:
	var layers := [[0.0, 0.018, Color(0.80, 0.42, 0.37)], [0.018, 0.012, Color(0.95, 0.85, 0.76)], [0.030, 0.018, Color(0.74, 0.33, 0.30)], [0.048, 0.018, Color(0.97, 0.89, 0.81)], [0.066, 0.008, Color(0.87, 0.66, 0.50)]]
	_box_at(k, xf * Kit.at(Vector3(0, 0.037, 0)), Vector3(long, 0.074, deep), Color(0.90, 0.74, 0.62), 0.5)
	for l in layers:
		var i: int = layers.find(l)
		_box_at(q, xf * Kit.at(Vector3(0, l[0] + l[1] / 2.0 + 0.0005, 0)), Vector3(long + 0.003, l[1], deep + 0.003 + 0.001 * (i % 2)), l[2])


static func _lean(k: RefCounted, xf: Transform3D) -> void:
	_spindle(k, xf * Transform3D(Basis.from_scale(Vector3(1, 0.62, 1)), Vector3(0, 0.040, 0)), 0.25, [0.040, 0.064, 0.066, 0.038], [Color(0.68, 0.30, 0.28), Color(0.73, 0.35, 0.32), Color(0.70, 0.31, 0.29), Color(0.64, 0.27, 0.26)], 8, 0.0, 0.5)


## Cây chả lụa gói lá chuối, cột lạt. cut: cắt dở, thấy ruột trắng hồng.
static func _cha_lua(k: RefCounted, q: RefCounted, xf: Transform3D, cut: bool) -> void:
	var g := Color(0.33, 0.47, 0.23).lightened(_rng.randf_range(0.0, 0.08))
	var up := xf * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO)   # trục lathe (y) nằm ngang
	var half := 0.15
	if cut:
		k.lathe([Vector2(0.030, -half - 0.012), Vector2(0.052, -half), Vector2(0.054, 0.03), Vector2(0.050, 0.032), Vector2(0.050, 0.06), Vector2(0, 0.06)], [g.darkened(0.1), g, g.lightened(0.15), Color(0.94, 0.84, 0.76), Color(0.97, 0.90, 0.83)], 10, up, 0.5)
	else:
		k.lathe([Vector2(0, -half - 0.018), Vector2(0.034, -half - 0.014), Vector2(0.052, -half), Vector2(0.055, 0), Vector2(0.052, half), Vector2(0.034, half + 0.014), Vector2(0, half + 0.018)], [g.darkened(0.12), g.darkened(0.05), g, g.lightened(0.05), g, g.darkened(0.1)], 10, up, 0.5)
	for y in ([-0.10, -0.03] if cut else [-0.10, 0.0, 0.10]):
		q.lathe([Vector2(0.0565, y - 0.006), Vector2(0.0575, y), Vector2(0.0565, y + 0.006)], [Color(0.85, 0.76, 0.52)], 10, up, 0.0)


static func _link(k: RefCounted, xf: Transform3D, long: float, i: int) -> void:
	var c := Color(0.56, 0.16, 0.13).lightened(0.05 * (i % 3))
	_spindle(k, xf, long, [0.006, 0.021, 0.024, 0.021, 0.006], [c.lightened(0.15), c, c.lightened(0.06), c, c.lightened(0.15)], 6, 0.008, 0.4)


## Bó rau thơm: cuống cột lạt, lá xoè một đầu.
static func _herb_bunch(k: RefCounted, q: RefCounted, xf: Transform3D, i: int) -> void:
	var g: Color = [Color(0.35, 0.56, 0.22), Color(0.29, 0.47, 0.22), Color(0.46, 0.63, 0.27)][i % 3]
	_spindle(k, xf * Kit.at(Vector3(-0.055, 0, 0)), 0.13, [0.016, 0.018, 0.024], [Color(0.66, 0.75, 0.45), Color(0.58, 0.70, 0.38), g], 5, 0.0, 0.3)
	q.lathe([Vector2(0.020, -0.008), Vector2(0.021, 0.008)], [Color(0.80, 0.28, 0.22)], 5, xf * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(-0.055, 0, 0)), 0.0)
	k.add(Kit.sphere(0.052, 6, 2), xf * Transform3D(Basis.from_scale(Vector3(1.45, 0.72, 1.15)), Vector3(0.065, 0.004, 0)), g.darkened(0.10), 0.5)
	for j in 13:
		var a := j * 2.4
		var e := 0.25 + 0.95 * float(j) / 13.0
		var d := Vector3(sin(e) * cos(a) * 0.9 + 0.35, cos(e) * 0.9, sin(e) * sin(a))
		var turn := Basis(Quaternion(Vector3.UP, d.normalized())) * Basis(Vector3.UP, a)
		_leaf(q, xf * Transform3D(turn, Vector3(0.065, 0.004, 0) + d * Vector3(0.062, 0.036, 0.056)), 0.060, 0.030, g.lightened(0.04 + 0.05 * (j % 4)))


static func _loaf(k: RefCounted, q: RefCounted, xf: Transform3D, long: float, i: int) -> void:
	var c := Color(0.83, 0.55, 0.25).lightened(0.06 * (i % 3))
	var f := long / 0.36
	_spindle(k, xf * Transform3D(Basis.from_scale(Vector3(1, 0.86, 1)), Vector3.ZERO), long, [0.010 * f, 0.046 * f, 0.060 * f, 0.060 * f, 0.046 * f, 0.010 * f], [c.darkened(0.22), c.darkened(0.04), c.lightened(0.04), c.lightened(0.05), c.darkened(0.03), c.darkened(0.22)], 8, 0.0, 0.6)
	for s in 3:   # vết rạch nở bung
		_leaf(q, xf * Transform3D(Basis(Vector3.UP, 0.45), Vector3((s - 1.35) * 0.085 * f, 0.0475 * f, 0.012 * f)), 0.10 * f, 0.026 * f, Color(0.96, 0.84, 0.58))


## Trứng cút: nửa trên quả trứng, vỏ kem lốm đốm nâu.
static func _egg(q: RefCounted, xf: Transform3D, r: float, i: int) -> void:
	var c := Color(0.92, 0.87, 0.74).lerp(Color(0.80, 0.71, 0.56), 0.5 * float(i * 7 % 3))
	var base: int = q.verts.size()
	const SEG := 8
	var rings := [Vector2(1.0, 0.0), Vector2(0.88, 0.62), Vector2(0.50, 1.10)]
	for j in 3:
		for s in SEG:
			var a := TAU * (s + 0.5 * (j % 2)) / SEG
			var d := Vector3(sin(a) * rings[j].x, rings[j].y, cos(a) * rings[j].x)
			var tone := c if (s * 5 + j * 3 + i) % 7 > 1 else Color(0.50, 0.39, 0.29)
			q._vertex(xf, d * r, Vector3(d.x, d.y * 0.8, d.z).normalized(), tone.srgb_to_linear() * Color(1, 1, 1, 0))
	q._vertex(xf, Vector3(0, r * 1.28, 0), Vector3.UP, c.lightened(0.1).srgb_to_linear() * Color(1, 1, 1, 0))
	for s in SEG:
		var e := (s + 1) % SEG
		for j in 2:
			q._corner(base + j * SEG + s, base + (j + 1) * SEG + s, base + (j + 1) * SEG + e)
			q._corner(base + j * SEG + s, base + (j + 1) * SEG + e, base + j * SEG + e)
		q._corner(base + 2 * SEG + s, base + 2 * SEG + e, base + 3 * SEG)


## Tai nấm mèo: miếng mỏng hai mặt, mép quăn; mặt trong sáng hơn.
static func _ear(k: RefCounted, xf: Transform3D, r: float, i: int) -> void:
	const SEG := 7
	var dark := Color(0.27, 0.18, 0.15).lightened(0.05 * (i % 3))
	for side in 2:
		var base: int = k.verts.size()
		var tone := (dark if side == 0 else dark.lightened(0.17)).srgb_to_linear() * Color(1, 1, 1, 0.45)
		var up := -1.0 if side == 0 else 1.0
		k._vertex(xf, Vector3(0, 0.006 * side, 0), Vector3(0, up, 0), tone)
		for s in SEG:
			var a := TAU * s / SEG
			var wave := 0.42 + 0.30 * sin(s * 2.7 + i)
			var p := Vector3(cos(a) * r, wave * r * 0.75, sin(a) * r * (0.80 + 0.15 * sin(s * 1.9 + i)))
			k._vertex(xf, p + Vector3(0, 0.005 * side, 0), Vector3(-cos(a) * up * 0.6, up, -sin(a) * up * 0.6).normalized(), tone)
		for s in SEG:
			k._corner(base, base + 1 + s, base + 1 + (s + 1) % SEG)


static func _tin(k: RefCounted, _q: RefCounted, xf: Transform3D) -> void:
	var red := Color(0.74, 0.21, 0.16)
	var cream := Color(0.94, 0.87, 0.70)
	k.lathe([Vector2(0.066, 0), Vector2(0.066, 0.034), Vector2(0.066, 0.076), Vector2(0.066, 0.100), Vector2(0.058, 0.108), Vector2(0, 0.102)], [red, cream, red, Color(0.88, 0.78, 0.52), Color(0.82, 0.72, 0.46)], 10, xf, 0.5)


## Bao bột mở miệng, mép bao cuộn, bột trắng vun lên, có gáo.
static func _sack(k: RefCounted, q: RefCounted, xf: Transform3D, s: float) -> void:
	var c := Color(0.88, 0.82, 0.70)
	k.lathe([Vector2(0.175 * s, 0), Vector2(0.205 * s, 0.05), Vector2(0.200 * s, 0.20 * s), Vector2(0.178 * s, 0.30 * s), Vector2(0.200 * s, 0.325 * s), Vector2(0.196 * s, 0.355 * s), Vector2(0.160 * s, 0.350 * s), Vector2(0.155 * s, 0.31 * s)],
		[c.darkened(0.16), c, c.darkened(0.03), c.lightened(0.05), c.lightened(0.12), c.lightened(0.08), c.darkened(0.25)], 12, xf, 0.6)
	q.lathe([Vector2(0.158 * s, 0.315 * s), Vector2(0.09 * s, 0.350 * s), Vector2(0, 0.372 * s)], [Color(0.96, 0.94, 0.90), Color(0.99, 0.98, 0.95)], 10, xf, 0.0)
	for a in [-0.25, 0.25]:   # sọc xanh in trên bao
		_box_at(q, xf * Transform3D(Basis(Vector3.UP, a), Vector3(0, 0.125 * s, 0.200 * s)), Vector3(0.022, 0.14 * s, 0.012), Color(0.30, 0.45, 0.66))
	var scoop := xf * Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.BACK, 0.5), Vector3(0.05, 0.365, 0.02) * s)
	_rod(k, scoop * Vector3.ZERO, scoop * Vector3(0.17, 0, 0), 0.010, WOOD.lightened(0.2), 0.3)


static func _cabbage(k: RefCounted, q: RefCounted, at: Vector3, r: float, i: int) -> void:
	var g := Color(0.62, 0.74, 0.40).lightened(0.05 * i)
	k.add(Kit.sphere(r, 8, 4), Transform3D(Basis(Vector3.UP, i * 1.1) * Basis.from_scale(Vector3(1, 0.85, 1)), at + Vector3(0, r * 0.62, 0)), g, 0.6)
	for j in 6:
		var a := j * TAU / 6.0 + i
		_leaf(q, Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 2.05), at + Vector3(cos(a) * r * 1.04, r * 0.42, sin(a) * r * 1.04)), r * 1.25, r * 1.0, g.darkened(0.20) if j % 2 == 0 else g.darkened(0.08))


# ---------- đồ dùng ----------

## Rổ tre hoặc rổ nhựa.
static func _bowl(k: RefCounted, at: Vector3, r: float, c: Color, h := 0.125) -> void:
	k.lathe([Vector2(r * 0.70, 0), Vector2(r * 0.90, h * 0.55), Vector2(r * 0.98, h * 0.94), Vector2(r * 1.04, h * 0.95), Vector2(r * 1.04, h * 1.12), Vector2(r * 0.94, h * 1.12), Vector2(r * 0.80, h * 0.45), Vector2(0, h * 0.42)],
		[c.darkened(0.10), c, c.darkened(0.15), c.lightened(0.12), c.lightened(0.18), c.darkened(0.28), c.darkened(0.34)], 13, Kit.at(at), 0.6)


## Cân đồng hồ Nhơn Hòa: thân xanh hình thang, mặt số trắng, kim đỏ, đĩa nhôm.
static func _scale(k: RefCounted, q: RefCounted, xf: Transform3D) -> void:
	var c := Color(0.20, 0.46, 0.40)
	k.extrude([Vector2(-0.075, 0), Vector2(0.085, 0), Vector2(0.075, 0.03), Vector2(0.055, 0.215), Vector2(-0.050, 0.215)], 0.20, c, xf, 0.6, 0.008)
	k.lathe([Vector2(0.03, 0.213), Vector2(0.03, 0.245), Vector2(0.10, 0.247), Vector2(0.165, 0.272), Vector2(0.158, 0.274), Vector2(0.0, 0.254)], [c.darkened(0.2), STEEL.darkened(0.15), STEEL, STEEL.lightened(0.2), STEEL.lightened(0.08)], 14, xf, 0.5)
	var dial := xf * Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.11), Vector3(0, 0.122, 0.0665))
	q.lathe([Vector2(0.082, -0.004), Vector2(0.082, 0.008), Vector2(0.074, 0.009), Vector2(0, 0.0095)], [STEEL, STEEL.lightened(0.1), Color(0.97, 0.96, 0.91)], 16, dial, 0.0)
	for i in 12:
		var a := i * TAU / 12.0
		_box_at(q, dial * Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * 0.062 + Vector3(0, 0.0102, 0)), Vector3(0.003, 0.001, 0.014 if i % 3 == 0 else 0.007), Color(0.20, 0.20, 0.22))
	_box_at(q, dial * Transform3D(Basis(Vector3.UP, 0.7), Vector3(0.015, 0.0112, 0.018)), Vector3(0.005, 0.001, 0.055), Color(0.80, 0.18, 0.14))


## Bảng gỗ cắm cọc.
static func _stake(k: RefCounted, q: RefCounted, mid: Vector3, size: Vector2, tilt: float, c: Color) -> void:
	var back := mid - Vector3(0, 0, 0.022)
	_box(k, back, Vector3(size.x, size.y, 0.026), c, 0.6, Basis(Vector3.BACK, tilt))
	_box(k, Vector3(mid.x, mid.y / 2.0 - 0.02, back.z - 0.022), Vector3(0.045, mid.y + 0.04, 0.03), WOOD, 0.4)
	for sx in [-0.42, 0.42]:
		_box(q, back + Basis(Vector3.BACK, tilt) * Vector3(sx * size.x, 0, 0.0145), Vector3(0.014, 0.014, 0.004), Color(0.35, 0.30, 0.28))


static func _banana_leaf(q: RefCounted, at: Vector3, w: float, l: float, turn: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, turn), at)
	var c := Color(0.36, 0.53, 0.26)
	for side in [-1.0, 1.0]:
		for i in 4:
			var z0 := (i / 4.0 - 0.5) * l
			var z1 := ((i + 1) / 4.0 - 0.5) * l
			var w0 := w * 0.5 * sqrt(maxf(0.0, 1.0 - pow(absf(z0) / l * 2.0, 3.0))) + 0.01
			var w1 := w * 0.5 * sqrt(maxf(0.0, 1.0 - pow(absf(z1) / l * 2.0, 3.0))) + 0.01
			q._quad(xf, [Vector3(0, 0.004, z0), Vector3(side * w0, 0, z0), Vector3(side * w1, 0, z1), Vector3(0, 0.004, z1)], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], (c.lightened(0.07) if (i + int(side > 0.0)) % 2 == 0 else c).srgb_to_linear() * Color(1, 1, 1, 0))
	_box_at(q, xf * Kit.at(Vector3(0, 0.005, 0)), Vector3(0.012, 0.004, l), Color(0.66, 0.74, 0.44))


## Tấm trải trên đất, mặt hơi nhăn. paint(u, v) -> màu.
static func _sheet(q: RefCounted, size: Vector2, paint: Callable, cells := Vector2i(24, 7)) -> void:
	var up := [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]
	var p := func(i: int, j: int) -> Vector3:
		var u := i / float(cells.x)
		var v := j / float(cells.y)
		var edge := 0.012 * sin(i * 2.3) * float(j == 0 or j == cells.y) 
		return Vector3((u - 0.5) * size.x + 0.010 * sin(j * 1.9) * float(i == 0 or i == cells.x), 0.014 + 0.004 * sin(i * 1.7 + j * 2.9), (v - 0.5) * size.y + edge)
	for i in cells.x:
		for j in cells.y:
			var c: Color = paint.call((i + 0.5) / cells.x, (j + 0.5) / cells.y)
			q._quad(Transform3D.IDENTITY, [p.call(i, j), p.call(i + 1, j), p.call(i + 1, j + 1), p.call(i, j + 1)], up, c.srgb_to_linear() * Color(1, 1, 1, 0))


## Giỏ nhựa đỏ đi chợ, quai cứng. Gốc ở đáy giỏ, miệng giỏ dài theo z.
static func _bag(k: RefCounted, q: RefCounted) -> void:
	var red := Color(0.80, 0.20, 0.17)
	var oval := Transform3D(Basis.from_scale(Vector3(0.78, 1, 1.12)), Vector3.ZERO)
	k.lathe([Vector2(0.105, 0), Vector2(0.140, 0.17), Vector2(0.152, 0.172), Vector2(0.152, 0.190), Vector2(0.136, 0.190), Vector2(0.105, 0.03), Vector2(0, 0.03)], [red, red.darkened(0.12), red.lightened(0.12), red.lightened(0.18), red.darkened(0.25), red.darkened(0.35)], 14, oval, 0.6)
	for y in [0.055, 0.105]:   # sọc trắng quanh giỏ
		q.lathe([Vector2(0.1065 + (y - 0.01) * 0.206, y - 0.010), Vector2(0.1065 + (y + 0.01) * 0.206, y + 0.010)], [Color(0.94, 0.90, 0.84)], 14, oval, 0.0)
	var last := Vector3(0, 0.18, 0.155)
	for i in range(1, 9):
		var a := PI * i / 8.0
		var p := Vector3(0, 0.18 + sin(a) * 0.19, cos(a) * 0.155)
		_rod(k, last, p, 0.011, red.lightened(0.05), 0.4)
		last = p


## Quang gánh: đòn tre trên vai, hai thúng có dây. Dùng khi người bán dọn hàng về.
static func _yoke(k: RefCounted, q: RefCounted) -> void:
	_spindle(k, Kit.at(Vector3(0, 0.80, 0)), 1.36, [0.010, 0.020, 0.022, 0.020, 0.010], [BAMBOO, BAMBOO.darkened(0.1), BAMBOO, BAMBOO.darkened(0.1), BAMBOO], 6, 0.05, 0.4)
	for s in [-1.0, 1.0]:
		var at := Vector3(s * 0.62, 0.16, 0)
		_bowl(k, at, 0.21, BAMBOO, 0.13)
		k.add(Kit.sphere(0.17, 8, 3), Kit.at(at + Vector3(0, 0.12, 0), Vector3(1, 0.55, 1)), Color(0.40, 0.56, 0.72) if s > 0.0 else Color(0.80, 0.72, 0.55), 0.5)
		for i in 4:
			var a := i * TAU / 4.0 + 0.78
			_rod(q, at + Vector3(cos(a) * 0.205, 0.14, sin(a) * 0.205), Vector3(s * 0.63, 0.74, 0), 0.006, Color(0.78, 0.66, 0.44))


## Bóng đèn tròn dưới chụp tôn, dây treo lên mái hiên. Màu thật, không ăn đèn.
static func lamp_mesh() -> ArrayMesh:
	var k := Kit.new()
	k.lathe([Vector2(0.030, -0.005), Vector2(0.046, -0.045), Vector2(0.030, -0.085), Vector2(0, -0.096)], [Color(1.0, 0.92, 0.66)], 8)
	k.lathe([Vector2(0.115, 0.0), Vector2(0.045, 0.055), Vector2(0.018, 0.075), Vector2(0.0, 0.080)], [Color(0.24, 0.42, 0.38), Color(0.20, 0.35, 0.32)], 10)
	_rod(k, Vector3(0, 0.08, 0), Vector3(0, 0.62, -0.05), 0.006, Color(0.20, 0.19, 0.20))
	return k.build()


## Ghế đẩu nhựa thấp cho người bán ngồi.
static func stool_mesh() -> ArrayMesh:
	var k := Kit.new()
	var c := Color(0.78, 0.27, 0.23)
	k.lathe([Vector2(0.165, 0), Vector2(0.135, 0.30), Vector2(0.155, 0.31), Vector2(0.155, 0.345), Vector2(0.0, 0.350)], [c.darkened(0.06), c.darkened(0.15), c.lightened(0.05), c.lightened(0.12)], 10, Transform3D.IDENTITY, 0.6)
	return k.build(false, true)


# ---------- khối ----------

static func _box(k: RefCounted, at: Vector3, size: Vector3, c: Color, outline := 0.0, turn := Basis()) -> void:
	_box_at(k, Transform3D(turn, at), size, c, outline)


static func _box_at(k: RefCounted, xf: Transform3D, size: Vector3, c: Color, outline := 0.0) -> void:
	var m := BoxMesh.new()
	m.size = size
	k.add(m, xf, c, outline)


static func _rod(k: RefCounted, a: Vector3, b: Vector3, r: float, c: Color, outline := 0.0) -> void:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = a.distance_to(b)
	m.radial_segments = 6 if r > 0.008 else 4
	m.rings = 0
	m.cap_top = r > 0.012
	m.cap_bottom = false
	k.add(m, Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) / 2.0), c, outline)


## Ống thuôn nằm dọc trục x: mỗi vòng một bán kính + màu, cong xuống hai đầu `bend` mét. Dưa leo, cà rốt, bánh mì, xúc xích.
static func _spindle(k: RefCounted, xf: Transform3D, long: float, radii: Array, tones: Array, seg: int, bend := 0.0, outline := 0.5) -> void:
	var n := radii.size()
	var base: int = k.verts.size()
	for j in n:
		var t := j / float(n - 1) * 2.0 - 1.0
		var x := signf(t) * (1.0 - pow(1.0 - absf(t), 1.5)) * long / 2.0   # vòng dày ở hai đầu cho tròn đầu
		var slope: float = (float(radii[maxi(0, j - 1)]) - float(radii[mini(n - 1, j + 1)])) / (long / (n - 1) * (1.0 if j > 0 and j < n - 1 else 0.35))
		var c := (tones[j] as Color).srgb_to_linear()
		c.a = outline
		for i in seg:
			var a := TAU * (i + 0.5) / seg
			var d := Vector3(0, cos(a), sin(a))
			k._vertex(xf, Vector3(x, -bend * t * t, 0) + d * float(radii[j]), (d + Vector3(slope, 0, 0)).normalized(), c)
	for j in n - 1:
		for i in seg:
			var e := (i + 1) % seg
			k._corner(base + j * seg + i, base + (j + 1) * seg + i, base + (j + 1) * seg + e)
			k._corner(base + j * seg + i, base + (j + 1) * seg + e, base + j * seg + e)
	for end in [0, n - 1]:   # bịt đầu
		var mid: int = k.verts.size()
		var t := -1.0 if end == 0 else 1.0
		var c := (tones[end] as Color).srgb_to_linear()
		c.a = outline
		k._vertex(xf, Vector3(t * (long / 2.0 + float(radii[end]) * 0.4), -bend, 0), Vector3(t, 0, 0), c)
		for i in seg:
			k._corner(base + end * seg + i, base + end * seg + (i + 1) % seg, mid)


## Lá thoi có gân gồ, dài theo +x từ gốc.
static func _leaf(k: RefCounted, xf: Transform3D, l: float, w: float, c: Color) -> void:
	var pts := [Vector3.ZERO, Vector3(l * 0.45, 0, w / 2.0), Vector3(l, 0, 0), Vector3(l * 0.45, 0, -w / 2.0)]
	var top := Vector3(l * 0.45, w * 0.28, 0)
	for i in 4:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % 4]
		var nrm := (b - a).cross(top - a).normalized()
		if nrm.y < 0.0:
			nrm = -nrm
		var base: int = k.verts.size()
		var tone := (c if i < 2 else c.darkened(0.08)).srgb_to_linear() * Color(1, 1, 1, 0)
		for p in [a, b, top]:
			k._vertex(xf, p, nrm, tone)
		k._corner(base, base + 1, base + 2)
