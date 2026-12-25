extends SceneTree
## Nướng bộ hình giao diện: mọi icon + mảnh giấy / gỗ (tools/ui/svg) và ảnh chụp món ăn, đồ nấu, chủ quán vào MỘT tấm atlas
## (assets/ui/atlas.png + atlas.json) để HUD vẽ gộp. Chạy lại khi thêm icon, sửa mảnh (tools/ui/ve.mjs) hoặc sửa hình món:
## godot --path . --script res://scripts/dev/bake_ui.gd     (cần cửa sổ, không --headless)

const Dishes := preload("res://scripts/view/dishes.gd")
const Furniture := preload("res://scripts/view/furniture.gd")
const Npc := preload("res://scripts/view/npc.gd")
const Steam := preload("res://scripts/view/steam.gd")
const Cart := preload("res://scripts/view/cart.gd")
const Umbrella := preload("res://scripts/view/umbrella.gd")
const Bench := preload("res://scripts/view/bench.gd")

const SVG := "res://tools/ui/svg/"
const WIDTH := 2048
const GAP := 4
const PIECE := 1.5                      ## mảnh p_*: số điểm ảnh cho 1 đơn vị giao diện
const ICON := 128                       ## cỡ hình của icon (khung 64), chưa kể viền nhãn dán
const STICKER := 9                      ## viền kem quanh icon, như nhãn dán
const CREAM := Color("#FFFAF1")

var view: SubViewport
var eye: Camera3D
var stage: Node3D
var made: Array = []                    ## [tên, Image, cỡ hiển thị (đơn vị giao diện)]


func _initialize() -> void:
	await process_frame
	_studio()
	for f in DirAccess.get_files_at(ProjectSettings.globalize_path(SVG)):
		if not f.ends_with(".svg"):
			continue
		var text := FileAccess.get_file_as_string(SVG + f)
		var img := Image.new()
		if f.begins_with("p_"):
			img.load_svg_from_string(text, PIECE)
			made.append([f.get_basename(), img, Vector2(img.get_size()) / PIECE])
		elif f.begins_with("it_"):   # nguyên liệu: hình nhỏ, không viền dán
			img.load_svg_from_string(text, 1.0)
			made.append([f.get_basename(), img, Vector2(img.get_size()) / PIECE])
		else:
			img.load_svg_from_string(text, ICON / 64.0)
			img = _sticker(img)
			made.append([f.get_basename(), img, Vector2(img.get_size()) / PIECE])
	for id in Dishes.LIST:
		var plate := _toon(Dishes.plate_mesh(), 0.1)
		plate.add_child(_toon(Dishes.food_mesh(id), 0.1))
		await _shoot("mon_" + id, plate, 200, Vector3(0, 0.03, 0), 0.37, 38.0, 20.0)
	await _shoot("do_nuong", Cart.grill(), 200, Vector3(0, 0.45, 0), 1.35, 28.0, 30.0)
	await _shoot("do_noi", _toon(Steam.pot_mesh(), 0.6), 200, Vector3(0, 0.24, 0), 0.72, 24.0, 20.0)
	await _shoot("do_xung", _toon(Steam.baskets_mesh(), 0.6), 200, Vector3.INF, 0.98, 26.0, 20.0)
	var shade := _toon(Umbrella.top_mesh(), 2.4)
	shade.add_child(_toon(Umbrella.stand_mesh(), 2.4))
	await _shoot("do_du", shade, 220, Vector3(0, 1.22, 0), 2.75, 12.0, 20.0)
	var seat: Node3D = Bench.build()
	seat.get_child(1).free()   # chụp một cái ghế thôi
	seat.get_child(0).transform = Transform3D.IDENTITY
	await _shoot("bench", seat, 220, Vector3(0, 0.40, 0), 1.25, 22.0, 28.0)
	for id in ["main_nam", "main_nu"]:
		var who := Npc.new()
		who.setup_person(id)
		await _shoot(id, who, 300, Vector3(0, 0.72, 0), 1.02, 6.0, -14.0, false)
	_pack()
	quit()


func _studio() -> void:
	view = SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_8X
	view.size = Vector2i(900, 900)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	stage = Node3D.new()
	view.add_child(stage)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.95, 0.92, 0.90)
	we.environment.ambient_light_energy = 0.72
	stage.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_energy = 1.05
	stage.add_child(sun)
	eye = Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	stage.add_child(eye)


func _toon(mesh: Mesh, height: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	Furniture.dress(mi, Color.WHITE, height)
	return mi


func _shoot(name: String, what: Node3D, px: int, at: Vector3, tall: float, elev: float, yaw: float, sticker := true) -> void:
	stage.add_child(what)
	if at == Vector3.INF:
		at = ((what as MeshInstance3D).mesh as Mesh).get_aabb().get_center()
	var e := deg_to_rad(elev)
	var y := deg_to_rad(yaw)
	eye.size = tall
	eye.position = at + Vector3(sin(y) * cos(e), sin(e), cos(y) * cos(e)) * 5.0
	eye.look_at(at)
	if what.has_method("step"):
		what.call("step", 0.4, false, false, false)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := view.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.resize(px, px, Image.INTERPOLATE_LANCZOS)
	if sticker:
		img = _sticker(img)
	made.append([name, img, Vector2(img.get_size()) / PIECE])
	what.queue_free()
	await process_frame


## Viền kem quanh hình: đóng dấu bóng của hình theo vòng tròn rồi đặt hình lên trên.
func _sticker(img: Image) -> Image:
	img.convert(Image.FORMAT_RGBA8)
	var pad := STICKER + 3
	var size := img.get_size() + Vector2i.ONE * pad * 2
	var shape := Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			shape.set_pixel(x, y, Color(CREAM, smoothstep(0.15, 0.7, img.get_pixel(x, y).a)))
	var out := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var box := Rect2i(Vector2i.ZERO, img.get_size())
	for ring in [0.5, 1.0]:
		for i in 28:
			var a := i * TAU / 28.0
			out.blend_rect(shape, box, Vector2i(Vector2(pad, pad) + Vector2(cos(a), sin(a)) * STICKER * ring))
	out.blend_rect(img, box, Vector2i(pad, pad))
	return out


func _pack() -> void:
	made.sort_custom(func(a, b): return a[1].get_height() > b[1].get_height())
	var spots := {}
	var x := GAP
	var y := GAP
	var row := 0
	for m in made:
		var s: Vector2i = m[1].get_size()
		if x + s.x + GAP > WIDTH:
			x = GAP
			y += row + GAP
			row = 0
		spots[m[0]] = Vector2i(x, y)
		x += s.x + GAP
		row = maxi(row, s.y)
	var sheet := Image.create(WIDTH, ceili((y + row + GAP) / 4.0) * 4, false, Image.FORMAT_RGBA8)
	var index := {}
	for m in made:
		var img: Image = m[1]
		img.convert(Image.FORMAT_RGBA8)
		var at: Vector2i = spots[m[0]]
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), at)
		index[m[0]] = [at.x, at.y, img.get_width(), img.get_height()]
	sheet.fix_alpha_edges()
	sheet.save_png("res://assets/ui/atlas.png")
	index["_px"] = PIECE
	var f := FileAccess.open("res://assets/ui/atlas.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(index, "", true))
	f.close()
	print("atlas %s, %d hình" % [sheet.get_size(), made.size()])
