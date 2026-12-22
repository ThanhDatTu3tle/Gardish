extends RefCounted
## Bàn ghế dựng từ model GLB (Tripo). Model gốc có kích thước chuẩn hoá (cao / rộng ~1 đơn vị), ở đây co giãn
## về mét thật của cảnh; gốc toạ độ ở đáy, giữa mặt phẳng. Ngân sách tam giác: xem bộ nhớ "Model 3D Gardish".

const Floor := preload("res://scripts/sim/floor.gd")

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
const TABLE_TOP_HALF := 0.334  ## nửa bề ngang mặt phẳng trên của một bàn đôi, đo từ model (chân choãi nên hẹp hơn SEAT_GAP / 2)

## Ghế dời theo hướng hướng vào bàn so với vị trí ghế trong lõi sim (Floor.SEAT_Z so với tâm bàn):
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


## Lô ghế vẽ gộp: `batch = Furniture.chair_batch()`, rồi `Furniture.chair_peg(batch)` cho từng cái ghế.
static func chair_batch(color: Color = CHAIR_COLOR) -> Node3D:
	var s := CHAIR_HEIGHT / CHAIR_SRC.y
	return _batch(CHAIR_SCENE, color, CHAIR_HEIGHT, Transform3D(Basis.from_scale(Vector3(s, s, s)), Vector3(0, 0, -CHAIR_BACKSET)), slim)


static func chair_peg(batch: Node3D) -> Node3D:
	var peg := Node3D.new()
	peg.name = "Ghe"
	batch.call("add", peg)
	return peg


## Lô bàn đôi vẽ gộp. Bàn 4, bàn 6 là 2, 3 bàn đôi kê sát nhau (table_pegs), không kéo giãn model.
static func table_batch(color: Color = TABLE_COLOR) -> Node3D:
	return _batch(TABLE_SCENE, color, TABLE_HEIGHT, _table_xf(), table_slim)


static func table_pegs(batch: Node3D, seats: int) -> Node3D:
	var root := Node3D.new()
	root.name = "Ban"
	var n := Floor.table_modules(seats)
	for i in n:
		var peg := Node3D.new()
		peg.position.x = (i - (n - 1) / 2.0) * Floor.SEAT_GAP
		root.add_child(peg)
		batch.call("add", peg)
	return root


## Model nằm ngang, trong quán xoay 90 độ: cạnh dài hướng về hai người ngồi đối diện.
static func _table_xf() -> Transform3D:
	var size := Vector3(Floor.TABLE_DEPTH / TABLE_SRC.x, TABLE_HEIGHT / TABLE_SRC.y, (Floor.SEAT_GAP - 0.01) / TABLE_SRC.z)
	return Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis.from_scale(size), Vector3.ZERO)


static func _batch(path: String, color: Color, height: float, local: Transform3D, thin: float) -> Node3D:
	var src: Node3D = load(path).instantiate()
	var mi: MeshInstance3D = src.find_children("*", "MeshInstance3D", true, false)[0]
	var xf := Transform3D.IDENTITY
	var n: Node = mi
	while n != src:
		xf = (n as Node3D).transform * xf
		n = n.get_parent()
	var b: Node3D = load("res://scripts/view/batch.gd").new()
	b.call("setup", mi.mesh, color, height, local * xf, thin)
	src.free()
	return b


## Vật liệu màu trơn có sáng tối vẽ sẵn. Dùng chung cho mọi model đồ vật và nhân vật.
static func toon(color: Color, height: float, thin := NOT_PROP) -> ShaderMaterial:
	var key := "%s|%.3f|%.4f" % [color.to_html(), height, thin]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load(SHADER_PROP)
		m.set_shader_parameter("base_color", color)
		m.set_shader_parameter("height", height)
		m.set_shader_parameter("slim", maxf(thin, 0.0))
		m.set_shader_parameter("facet", facet if thin >= 0.0 else 0.0)
		_mats[key] = m
	return _mats[key]


static func _outline_mat(color: Color, thin: float) -> ShaderMaterial:
	var key := "%s|%.4f" % [color.to_html(), thin]
	if not _outlines.has(key):
		var o := ShaderMaterial.new()
		o.shader = load(SHADER_OUTLINE)
		o.set_shader_parameter("outline_color", Color(color.r * 0.45, color.g * 0.4, color.b * 0.4))
		o.set_shader_parameter("width", outline_width if thin >= 0.0 else 0.015)
		o.set_shader_parameter("foot_fade", 0.05 if thin >= 0.0 else 0.0)
		o.set_shader_parameter("slim", maxf(thin, 0.0))
		_outlines[key] = o
	return _outlines[key]


## Tô một lưới + viền tối mỏng. Viền là lưới riêng KHÔNG đổ bóng: nếu để làm next_pass thì đèn phải vẽ bóng cả viền.
static func dress(mi: MeshInstance3D, color: Color, height: float, thin := NOT_PROP) -> void:
	mi.material_override = toon(color, height, thin)
	var o := MeshInstance3D.new()
	o.name = "Vien"
	o.mesh = mi.mesh
	o.skin = mi.skin
	make_outline(o, color, thin)
	mi.add_child(o)
	if mi.skin != null:
		o.skeleton = NodePath("../..")


static func make_outline(o: GeometryInstance3D, color: Color, thin := NOT_PROP) -> void:
	o.material_override = _outline_mat(color, thin)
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



## Nhân vật có texture vẽ tay: mỗi người một vật liệu dùng chung cho mọi bản sao, viền lấy màu từ chính texture.
static func dress_person(mi: MeshInstance3D, id: String, tex: Texture2D) -> void:
	if not _mats.has(id):
		var m := ShaderMaterial.new()
		m.shader = load(SHADER_PROP)
		m.set_shader_parameter("base_color", Color.WHITE)
		m.set_shader_parameter("paint_tex", tex)
		m.set_shader_parameter("height", 1.2)
		m.set_shader_parameter("foot_dark", 0.85)
		m.set_shader_parameter("under_dark", 0.78)
		_mats[id] = m
		var o := ShaderMaterial.new()
		o.shader = load(SHADER_OUTLINE)
		o.set_shader_parameter("outline_color", Color(0.62, 0.55, 0.55))
		o.set_shader_parameter("paint_tex", tex)
		o.set_shader_parameter("width", 0.014)
		_outlines[id] = o
	mi.material_override = _mats[id]
	var o2 := MeshInstance3D.new()
	o2.name = "Vien"
	o2.mesh = mi.mesh
	o2.skin = mi.skin
	o2.material_override = _outlines[id]
	o2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o2.visible = outline_on
	o2.add_to_group(OUTLINE_GROUP)
	mi.add_child(o2)
	o2.skeleton = NodePath("../..")
