extends RefCounted
## Bàn ghế dựng từ model GLB (Tripo). Model gốc có kích thước chuẩn hoá (cao / rộng ~1 đơn vị), ở đây co giãn
## về mét thật của cảnh; gốc toạ độ ở đáy, giữa mặt phẳng. Ngân sách tam giác: xem bộ nhớ "Model 3D Gardish".

const CHAIR_SCENE := "res://assets/models/ghe-nhua.glb"
const TABLE_SCENE := "res://assets/models/ban-nhua.glb"
const SHADER_PROP := "res://assets/shaders/toon_prop.gdshader"
const SHADER_OUTLINE := "res://assets/shaders/toon_outline.gdshader"
const OUTLINE_WIDTH := 0.010    ## độ dày viền theo đơn vị model (nhân với co giãn ra mét)

## Kích thước gốc của model (đo từ file GLB): rộng x, cao y, sâu z.
const CHAIR_SRC := Vector3(0.699, 1.0, 0.750)
const TABLE_SRC := Vector3(1.0, 0.7025, 0.6634)

const CHAIR_HEIGHT := 0.8       ## chiều cao cả ghế
const CHAIR_SEAT_Y := 0.36      ## mặt ngồi cao (mét)
const CHAIR_BACKSET := 0.07     ## dời model ghế ra xa bàn để chân ghế không đè chân bàn
const TABLE_HEIGHT := 0.6       ## mặt bàn cao (mét); mặt dưới mặt bàn ~0,48
const TABLE_DEPTH := 0.8
const TABLE_BASE_WIDTH := 0.9   ## bề rộng bàn khi chưa kéo giãn

## Ghế dời theo hướng hướng vào bàn so với vị trí ghế trong lõi sim (|z| = 0,65 so với tâm bàn):
const CHAIR_PULLED := -0.10     ## kéo ra (khách vừa tới): xa bàn hơn 0,10
const CHAIR_SEATED := 0.08      ## khách đã ngồi: xích vào gần bàn
const CHAIR_TUCKED := 0.35      ## chưa có khách: đẩy sát vào gầm bàn

const CHAIR_COLOR := Color(0.85, 0.3, 0.25)
const TABLE_COLOR := Color(0.3, 0.55, 0.75)

## Vật liệu dùng chung: cùng màu, cùng cỡ thì cùng một vật liệu, để Godot vẽ gộp các vật giống nhau.
static var _mats := {}
static var _outlines := {}
static var outline_on := true

## Dáng bàn ghế, không cần dựng lại GLB. Độ ốm riêng từng món (đơn vị model): model đã mỏng sẵn thì để 0,
## ép quá độ dày thật là mặt lộn trong ra ngoài. `facet`: 0 = bo mềm, 1 = rõ cạnh.
static var slim := 0.012         ## ghế
static var table_slim := 0.0     ## bàn
static var facet := 1.0
static var outline_width := OUTLINE_WIDTH
const NOT_PROP := -1.0           ## thin mặc định: vật bo mềm (NPC, món, cây), không ốm, không cạnh
const OUTLINE_GROUP := "toon_outline"


## Vị trí ghế khi dời `shift` mét về phía bàn (âm = ra xa) so với chỗ ngồi sp trong lõi sim.
static func chair_pos(sp: Vector2, shift: float) -> Vector3:
	return Vector3(sp.x, 0, sp.y - signf(sp.y) * shift)


static func available() -> bool:
	return ResourceLoader.exists(CHAIR_SCENE) and ResourceLoader.exists(TABLE_SCENE)


## Ghế quay mặt về +z (dùng rotation.y = PI để quay ngược lại).
static func chair(color: Color = CHAIR_COLOR) -> Node3D:
	var root := Node3D.new()
	root.name = "Ghe"
	var m: Node3D = _model(CHAIR_SCENE, color, CHAIR_HEIGHT, 0.0, slim)
	var s := CHAIR_HEIGHT / CHAIR_SRC.y
	m.scale = Vector3(s, s, s)
	m.position.z = -CHAIR_BACKSET
	root.add_child(m)
	return root


## Lô ghế vẽ gộp: `batch = Furniture.chair_batch()`, rồi `Furniture.chair_peg(batch)` cho từng cái ghế.
static func chair_batch(color: Color = CHAIR_COLOR) -> Node3D:
	var src: Node3D = load(CHAIR_SCENE).instantiate()
	var mi: MeshInstance3D = src.find_children("*", "MeshInstance3D", true, false)[0]
	var xf := Transform3D.IDENTITY
	var n: Node = mi
	while n != src:
		xf = (n as Node3D).transform * xf
		n = n.get_parent()
	var s := CHAIR_HEIGHT / CHAIR_SRC.y
	var b: Node3D = load("res://scripts/view/batch.gd").new()
	b.call("setup", mi.mesh, color, CHAIR_HEIGHT, Transform3D(Basis.from_scale(Vector3(s, s, s)), Vector3(0, 0, -CHAIR_BACKSET)) * xf, slim)
	src.free()
	return b


static func chair_peg(batch: Node3D) -> Node3D:
	var peg := Node3D.new()
	peg.name = "Ghe"
	batch.call("add", peg)
	return peg


## Bàn rộng `width` mét: giữ tỉ lệ chân bàn, phần dư kéo giãn ở giữa (shader dời chân bàn ra nguyên khối).
static func table(width: float, color: Color = TABLE_COLOR) -> Node3D:
	var root := Node3D.new()
	root.name = "Ban"
	var sx := TABLE_BASE_WIDTH / TABLE_SRC.x
	var extra := maxf(0.0, width - TABLE_BASE_WIDTH) / sx   # tính theo đơn vị model
	var m: Node3D = _model(TABLE_SCENE, color, TABLE_HEIGHT, extra, table_slim)
	m.scale = Vector3(sx, TABLE_HEIGHT / TABLE_SRC.y, TABLE_DEPTH / TABLE_SRC.z)
	root.add_child(m)
	return root


static func _model(path: String, color: Color, height: float, stretch_x: float, thin: float) -> Node3D:
	var scene: PackedScene = load(path)
	var node: Node3D = scene.instantiate()
	_paint(node, color, height, stretch_x, thin)
	return node


## Vật liệu màu trơn có sáng tối vẽ sẵn. Dùng chung cho mọi model đồ vật và nhân vật.
static func toon(color: Color, height: float, stretch_x := 0.0, thin := NOT_PROP) -> ShaderMaterial:
	var key := "%s|%.3f|%.3f|%.4f" % [color.to_html(), height, stretch_x, thin]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load(SHADER_PROP)
		m.set_shader_parameter("base_color", color)
		m.set_shader_parameter("height", height)
		m.set_shader_parameter("stretch_x", stretch_x)
		m.set_shader_parameter("slim", maxf(thin, 0.0))
		m.set_shader_parameter("facet", facet if thin >= 0.0 else 0.0)
		_mats[key] = m
	return _mats[key]


static func _outline_mat(color: Color, stretch_x: float, thin: float) -> ShaderMaterial:
	var key := "%s|%.3f|%.4f" % [color.to_html(), stretch_x, thin]
	if not _outlines.has(key):
		var o := ShaderMaterial.new()
		o.shader = load(SHADER_OUTLINE)
		o.set_shader_parameter("outline_color", Color(color.r * 0.45, color.g * 0.4, color.b * 0.4))
		o.set_shader_parameter("width", outline_width if thin >= 0.0 else 0.015)
		o.set_shader_parameter("foot_fade", 0.05 if thin >= 0.0 else 0.0)
		o.set_shader_parameter("stretch_x", stretch_x)
		o.set_shader_parameter("slim", maxf(thin, 0.0))
		_outlines[key] = o
	return _outlines[key]


## Tô một lưới + viền tối mỏng. Viền là lưới riêng KHÔNG đổ bóng: nếu để làm next_pass thì đèn phải vẽ bóng cả viền.
static func dress(mi: MeshInstance3D, color: Color, height: float, stretch_x := 0.0, thin := NOT_PROP) -> void:
	mi.material_override = toon(color, height, stretch_x, thin)
	var o := MeshInstance3D.new()
	o.name = "Vien"
	o.mesh = mi.mesh
	o.skin = mi.skin
	make_outline(o, color, stretch_x, thin)
	mi.add_child(o)
	if mi.skin != null:
		o.skeleton = NodePath("../..")


static func make_outline(o: GeometryInstance3D, color: Color, stretch_x: float, thin := NOT_PROP) -> void:
	o.material_override = _outline_mat(color, stretch_x, thin)
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.visible = outline_on
	o.add_to_group(OUTLINE_GROUP)


## Bật / tắt viền cho mọi vật (thử tải, hoặc máy yếu).
static func set_outline(tree: SceneTree, on: bool) -> void:
	outline_on = on
	tree.set_group(OUTLINE_GROUP, "visible", on)


## Bóng đổ gọn cho mobile: một lớp bóng thay vì bốn, chỉ trong tầm quán.
static func mobile_shadow(sun: DirectionalLight3D) -> void:
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 30.0


static func _paint(n: Node, color: Color, height: float, stretch_x: float, thin: float) -> void:
	for c in n.get_children():
		_paint(c, color, height, stretch_x, thin)
	if n is MeshInstance3D:
		dress(n, color, height, stretch_x, thin)
