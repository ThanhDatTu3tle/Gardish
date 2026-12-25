## Lát cắt greybox (bước 4): xe bánh mì dựng bằng khối đơn giản, chạm để phục vụ.
## Chỉ đọc game.state để vẽ, chạm thì gửi lệnh qua game.dispatch() - lõi mô phỏng không đổi.
## Toạ độ sim (mét, x / y trên mặt bằng) = (x, 0, y) trong cảnh 3D.
## Phần 1: cảnh + khách + bồi bàn + đầu bếp + chạm để phục vụ + thanh trên cùng + tổng kết ngày.
extends Node3D

const Content := preload("res://scripts/core/content.gd")
const State := preload("res://scripts/sim/state.gd")
const Game := preload("res://scripts/sim/game.gd")
const Calendar := preload("res://scripts/sim/calendar.gd")
const Customers := preload("res://scripts/sim/customers.gd")
const Kitchen := preload("res://scripts/sim/kitchen.gd")
const Floor := preload("res://scripts/sim/floor.gd")
const Service := preload("res://scripts/sim/service.gd")
const Crew := preload("res://scripts/sim/crew.gd")
const Weather := preload("res://scripts/sim/weather.gd")
const Street := preload("res://scripts/view/street.gd")
const Daylight := preload("res://scripts/view/daylight.gd")
const Bot := preload("res://scripts/sim/bot.gd")
const Furniture := preload("res://scripts/view/furniture.gd")
const Props := preload("res://scripts/view/props.gd")
const Cart := preload("res://scripts/view/cart.gd")
const CartInox := preload("res://scripts/view/cart_inox.gd")
const Shop := preload("res://scripts/sim/shop.gd")
const Stack := preload("res://scripts/view/stack.gd")
const Steam := preload("res://scripts/view/steam.gd")
const Umbrella := preload("res://scripts/view/umbrella.gd")
const Bench := preload("res://scripts/view/bench.gd")
const WeatherView := preload("res://scripts/view/weather_view.gd")
const MarketView := preload("res://scripts/view/market.gd")
const Market := preload("res://scripts/sim/market.gd")
const MarketTalk := preload("res://scripts/ui/market_talk.gd")
const Npc := preload("res://scripts/view/npc.gd")
const Dishes := preload("res://scripts/view/dishes.gd")
const ArrangeView := preload("res://scripts/view/arrange_view.gd")
const People := preload("res://scripts/view/people.gd")
const Menu := preload("res://scripts/sim/menu.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const Panels := preload("res://scripts/ui/panels.gd")
const Bubbles := preload("res://scripts/ui/bubbles.gd")
const Photo := preload("res://scripts/ui/photo.gd")
const HAIR_COLORS := [Color(0.22, 0.16, 0.13), Color(0.35, 0.22, 0.12), Color(0.12, 0.1, 0.1), Color(0.55, 0.4, 0.2), Color(0.62, 0.62, 0.62)]

const CARRY_AT := Vector3(0, 0.50, 0.33)   ## đĩa trên tay so với người bưng
const WALK_LINE := 0.7   ## khách đi dọc vỉa hè, cách cửa quán chừng này về phía đường
const LINE := "vn_banhmi"
const BUBBLE_Y := 1.75      ## mũi bong bóng cao cách đất chừng này
const LOW_STOCK := 5        ## món nào không đủ nấu chừng này phần thì nhắc đi chợ
const GEAR := {"banh_mi_nuong": "bếp nướng", "banh_mi_thit_nuong": "bếp nướng", "banh_bao": "nồi hấp", "ha_cao": "xửng hấp"}   ## học món nào thì có đồ nấu nào (luật: Floor.PROPS "dishes")
const GUEST_COLORS := [Color(0.55, 0.65, 0.9), Color(0.9, 0.6, 0.55), Color(0.65, 0.85, 0.6), Color(0.85, 0.7, 0.9), Color(0.95, 0.8, 0.5)]

var content
var game
var speed := 1.0
var paused := true
var auto_serve := false

var camera: Camera3D
var static_root: Node3D
var table_sig := ""
var party_nodes := {} ## id party -> Node3D
var hero := "main_nam"        ## chủ quán người chơi chọn ở bảng Mở hàng (chưa lưu vào ván)
var worker_nodes := {} ## id worker -> Node3D
var chef_nodes: Array[Node3D] = []
var plate_batch: Node3D
var food_batches := {}       ## món -> lô vẽ gộp
var dish_nodes := {}         ## "o<id món>" hoặc "d<id bàn>#i" (đĩa dơ) -> { plate, food, full: thời gian ăn lúc bắt đầu }
var chair_nodes := {} ## id bàn -> Array[{node, sp: Vector2, face: float, shift: float, origin: Vector3}]

# HUD
var hud: Control              ## HUD (scripts/ui/hud.gd): ví, lịch, đồng hồ, dây phiếu, kệ nút
var photo: CanvasLayer        ## chụp hình game (scripts/ui/photo.gd)
var panels: Control           ## các bảng giữa màn hình (scripts/ui/panels.gd)
var bubbles: Control          ## bong bóng khách, thẻ tên, xu bay (scripts/ui/bubbles.gd)
var takings := 0              ## tiền vừa thu, chờ sự kiện khách rời bàn để cho xu bay từ bàn đó
var street: Node3D
var sun: DirectionalLight3D
var sky: Environment
var lit_minute := -99.0
var chair_batch: Node3D       ## mọi ghế vẽ gộp một lượt
var table_batch: Node3D
var tray_batch: Node3D
var arrange: Node3D           ## chế độ sắp xếp quán
var item_nodes := {}          ## id món dời được (cart, grill, steam, basket, pass, id bàn) -> Node3D
var place_sig := ""
var umbrellas: Node3D         ## dù gấp / đang kéo / bung
var weather_view: Node3D      ## mưa, gió, nắng
var market: Node3D             ## chợ sớm cạnh quán + Tạp hóa bà Hai
var seen_weather := ""
var cart_model: Node3D        ## xe đang hiện (theo state.cart_skin)
var cart_kit: GDScript = CartInox
var cart_sig := ""
var awning: MeshInstance3D    ## mái bạt xe bánh mì, mưa thì vươn ra
var awning_out := 0.0         ## 0 = xếp trên nóc, 1 = vươn hết


func _ready() -> void:
	TranslationServer.set_locale("vi")
	content = Content.new()
	var errors: Array[String] = content.load_from()
	if not errors.is_empty():
		push_error("Dữ liệu lỗi: %s" % [errors])
		return
	_build_world()
	if Furniture.available():
		chair_batch = Furniture.chair_batch()
		add_child(chair_batch)
		table_batch = Furniture.table_batch()
		add_child(table_batch)
		tray_batch = Props.tray_batch()
		add_child(tray_batch)
		item_nodes.pass.add_child(Props.pass_tray_peg(tray_batch, Cart.PASS_HEIGHT))
	plate_batch = Dishes.batch(Dishes.plate_mesh())
	add_child(plate_batch)
	umbrellas = Umbrella.new()
	add_child(umbrellas)
	umbrellas.setup(self)
	weather_view = WeatherView.new()
	add_child(weather_view)
	_build_hud()
	arrange = ArrangeView.new()
	add_child(arrange)
	arrange.setup(self)
	market = MarketView.new()
	add_child(market)
	market.setup(self)
	_new_game()
	if OS.get_cmdline_user_args().has("--gan"):   # chụp gần xe
		cam_target = Vector3(1.6, 0.5, 0.4)
		cam_dist = 6.5
		cam_elev = 36.0
		_update_camera()
	for a in OS.get_cmdline_user_args():   # nhảy tới giờ cần soi: --gio=1200 (phút)
		if a.begins_with("--gio="):
			game.state.minute = float(a.trim_prefix("--gio="))
	for a in OS.get_cmdline_user_args():   # thử thời tiết: --troi=rain (giữ nguyên), --xu=2000, --du=3 (có sẵn 3 cây dù)
		if a.begins_with("--troi="):
			game.state.weather = {"id": a.trim_prefix("--troi="), "left": 1.0e9}
		elif a.begins_with("--xu="):
			game.state.money = int(a.trim_prefix("--xu="))
		elif a.begins_with("--ten="):
			game.dispatch({"type": "shop/rename", "name": a.trim_prefix("--ten=")})
		elif a.begins_with("--xe="):   # thử kiểu xe: inox | go
			game.dispatch({"type": "shop/skin", "skin": a.trim_prefix("--xe=")})
		elif a.begins_with("--du="):
			game.state.umbrellas.owned = int(a.trim_prefix("--du="))
		elif a.begins_with("--mon="):   # coi như đã học: --mon=banh_bao,ha_cao,banh_mi_thit_nuong
			for id in a.trim_prefix("--mon=").split(","):
				game.state.menu.unlocked.append(id)
				game.state.menu.active.append(id)
	for a in OS.get_cmdline_user_args():   # soi bối cảnh: --cam=xoay,ngẩng,xa[,x,z]
		if a.begins_with("--cam="):
			var c := a.trim_prefix("--cam=").split_floats(",")
			cam_yaw = c[0]
			cam_elev = c[1]
			cam_dist = c[2]
			if c.size() > 4:
				cam_target = Vector3(c[3], 0, c[4])
			_update_camera()
	if OS.get_cmdline_user_args().has("--auto"):
		_start()
		auto_serve = true
		speed = 3.0
	for a in OS.get_cmdline_user_args():   # đi chợ luôn: --cho (sạp đầu), --cho=ba, --cho=hai; kèm --gio=600 thì ra Tạp hóa
		if a.begins_with("--cho"):
			_start()
			market.enter.call_deferred(a.trim_prefix("--cho").trim_prefix("="))


func _new_game() -> void:
	arrange.leave()
	market.leave()
	game = Game.new(content, State.create(content, LINE, int(Time.get_unix_time_from_system()) % 100000))
	game.event.connect(_on_event)
	for id in party_nodes:
		party_nodes[id].queue_free()
	party_nodes.clear()
	table_sig = ""
	place_sig = ""
	seen_weather = ""
	paused = true
	panels.open("start")


# ---------- dựng cảnh ----------

func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m


func _box(parent: Node, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(color)
	mi.position = pos
	parent.add_child(mi)
	return mi


## Vùng chạm được: gắn vào node, kèm thông tin { type, id }.
func _pickable(parent: Node3D, size: Vector3, pick: Dictionary, offset := Vector3.ZERO) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = offset
	body.set_meta("pick", pick)
	parent.add_child(body)


func _person(color: Color, height := 1.3) -> Node3D:
	var n := Node3D.new()
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.26
	cap.height = height
	body.mesh = cap
	body.material_override = _mat(color)
	body.position.y = height / 2.0
	n.add_child(body)
	var head := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.2
	sph.height = 0.4
	head.mesh = sph
	head.material_override = _mat(Color(0.98, 0.85, 0.72))
	head.position.y = height + 0.12
	n.add_child(head)
	return n


func _build_world() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.78, 0.88, 0.95)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1, 0.97, 0.9)
	e.ambient_light_energy = 0.55
	env.environment = e
	sky = e
	add_child(env)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_energy = 1.1
	Furniture.mobile_shadow(sun)
	add_child(sun)

	camera = Camera3D.new()
	camera.fov = 42
	add_child(camera)
	_update_camera()

	street = Street.new()   # nhà phố, vỉa hè, đường
	add_child(street)

	# Xe bánh mì + quầy ra món
	for id in Floor.PROPS:   # chỗ đứng: place_items()
		item_nodes[id] = Node3D.new()
		add_child(item_nodes[id])
		var l: Array = ArrangeView.look(id)
		var r: Rect2 = l[0]
		ArrangeView.add_handle(item_nodes[id], id, Vector3(r.size.x, l[1], r.size.y), Vector3(r.get_center().x, l[1] / 2.0, r.get_center().y))
	var cart: Node3D = item_nodes.cart
	if Cart.available():
		awning = MeshInstance3D.new()   # xe dựng ở _sync_cart (theo kiểu xe + tên quán)
		awning.name = "MaiMua"
		cart.add_child(awning)
		awning.mesh = Cart.awning_mesh(0.0)[0]
		Furniture.dress(awning, Color.WHITE, 2.4)
		item_nodes.basket.add_child(Cart.basket())
		item_nodes.grill.add_child(Cart.grill())
	else:
		_box(cart, Vector3(2.4, 1.0, 0.9), Vector3(0, 0.6, 0), Color(0.75, 0.25, 0.2))  # thân xe
		_box(cart, Vector3(2.8, 0.1, 1.4), Vector3(0, 2.5, 0), Color(0.95, 0.55, 0.2))  # mái bạt
	item_nodes.steam.add_child(Steam.build())   # nồi hấp, xửng hấp: hiện theo món đã học, xem place_items()
	item_nodes.bench.add_child(Bench.build())   # hiện khi đã mua
	item_nodes.stack.add_child(Stack.build())   # góc bừa bộn; dù chưa dùng cũng cất ở đây
	_pickable(item_nodes.stack, Vector3(2.5, 1.3, 2.05), {"type": "corner"}, Vector3(0.12, 0.65, 0.35))
	var pass_node: Node3D = item_nodes.pass
	pass_node.add_child(Cart.pass_table())   # bàn gỗ thấp, để không che bảng hiệu trên xe
	_pickable(pass_node, Vector3(Floor.PASS_LENGTH + 0.2, 1.4, 0.9), {"type": "pass"}, Vector3(0, 0.7, 0))

	static_root = Node3D.new()
	add_child(static_root)


## Đặt mọi món vào chỗ đang lưu trong ván (state.layout).
func place_items() -> void:
	Steam.show_for(item_nodes.steam.get_node("BanHap"), game.state.menu.unlocked)
	for id in item_nodes:
		var p := Floor.place_of(game, id)
		item_nodes[id].position = Vector3(p.pos.x, 0, p.pos.y)
		item_nodes[id].rotation.y = -deg_to_rad(p.rot)
		var here: bool = not Floor.PROPS.has(id) or Floor.prop_ids(game).has(id)   # bếp nướng, bàn hấp phải học món mới có; góc bừa bộn chỉ có ở Quán lề đường
		item_nodes[id].visible = here
		if not here:
			item_nodes[id].position.y = -100.0


## Đồ vừa dời: đặt lại món, cho khách đang đi tính lại đường.
func _sync_places() -> void:
	var sig := str(game.state.layout) + table_sig + str(game.state.menu.unlocked) + str(game.state.get("bench", 0))
	if sig == place_sig:
		return
	place_sig = sig
	place_items()
	for node in party_nodes.values():
		for person in node.get_meta("people"):
			person.set_meta("dest", Vector2(INF, INF))


## Dựng lại bàn khi số bàn đổi (mua thêm, lên hạng).
func _sync_tables() -> void:
	var tables := Floor.tables(game)
	var sig := str(game.state.tables)
	if sig == table_sig:
		return
	table_sig = sig
	for c in static_root.get_children():
		c.queue_free()
	chair_nodes.clear()
	for id in item_nodes.keys():
		if not Floor.PROPS.has(id):
			item_nodes.erase(id)
	for t in tables:
		var n := Node3D.new()
		static_root.add_child(n)
		item_nodes[t.id] = n
		var w := Floor.table_width(t.seats)
		if Furniture.available():
			n.add_child(Furniture.table_pegs(table_batch, t.seats))  # bàn nhựa xanh, bàn 4 = 2 bàn đôi ghép
			n.add_child(Props.tray_peg(tray_batch, t.seats))  # khay đũa, muỗng, nước chấm
			var chairs: Array = []
			for i in t.seats:
				var sp := Floor.seat_offset(i, t.seats)
				var chair := Furniture.chair_peg(chair_batch)  # ghế nhựa đỏ, quay mặt vào bàn; chưa có khách thì đẩy vào gầm bàn
				var face := 0.0 if sp.y < 0.0 else PI
				chair.position = Furniture.chair_pos(sp, Furniture.CHAIR_TUCKED)
				chair.rotation.y = face
				n.add_child(chair)
				chairs.append({"node": chair, "sp": sp, "face": face, "shift": Furniture.CHAIR_TUCKED, "table": n})
			chair_nodes[t.id] = chairs
		else:
			_box(n, Vector3(w, 0.08, Floor.TABLE_DEPTH), Vector3(0, 0.75, 0), Color(0.3, 0.55, 0.75))  # mặt bàn nhựa xanh
			_box(n, Vector3(0.1, 0.75, 0.1), Vector3(0, 0.37, 0), Color(0.3, 0.55, 0.75))
			for i in t.seats:
				var sp := Floor.seat_offset(i, t.seats)
				_box(n, Vector3(0.4, 0.4, 0.4), Vector3(sp.x, 0, sp.y) + Vector3(0, 0.2, 0), Color(0.85, 0.3, 0.25))  # ghế nhựa đỏ
		_pickable(n, Vector3(w + 0.8, 1.2, 2.0), {"type": "table", "id": t.id}, Vector3(0, 0.6, 0))
		var room: Rect2 = Floor._table_rect(t.seats)
		ArrangeView.add_handle(n, t.id, Vector3(room.size.x, 1.0, room.size.y), Vector3(0, 0.5, 0))


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	bubbles = Bubbles.new()
	layer.add_child(bubbles)
	bubbles.setup(self)
	hud = Hud.new()
	layer.add_child(hud)
	hud.setup(self)
	panels = Panels.new()
	var over := CanvasLayer.new()   # bảng nằm trên dải báo tin và thanh sắp xếp
	over.layer = 3
	add_child(over)
	over.add_child(panels)
	panels.setup(self)
	photo = Photo.new()
	add_child(photo)
	photo.setup(self)
	if OS.get_cmdline_user_args().has("--nu"):
		pick_hero("main_nu")


## Đổi chủ quán nam / nữ (tạm chọn ở bảng Mở hàng tới khi có màn hình chọn nhân vật).
func pick_hero(id: String) -> void:
	hero = id
	for key in worker_nodes.keys():   # dựng lại người ở khung hình sau
		worker_nodes[key].queue_free()
	worker_nodes.clear()
	for c in chef_nodes:
		c.queue_free()
	chef_nodes.clear()


func _other_hero() -> String:
	return "main_nu" if hero == "main_nam" else "main_nam"


func _start() -> void:
	panels.close()
	paused = false


func _set_speed(s: float) -> void:
	speed = s


func _toggle_play() -> void:
	paused = not paused


func _next_day() -> void:
	game.dispatch({"type": "day/next"})
	panels.close()
	paused = false


## Báo trời vừa đổi và khách thấy sao.
func _weather_news(id: String) -> String:
	var patience := float(content.weathers[id].effects.get("patience", 1.0))
	var mood := "Khách thấy dễ chịu, kiên nhẫn lâu hơn" if patience > 1.0 else ("Khách mau nản hơn, phục vụ nhanh nhé" if patience < 1.0 else "")
	return tr(content.weathers[id].name) + (". " + mood if mood != "" else "")


## Món của hạng này chưa học, xếp theo cấp rồi giá.
func to_learn() -> Array:
	var s: Dictionary = game.state
	var ids: Array = content.recipes_for(LINE).filter(func(id): return int(content.recipes[id].rank) <= int(s.rank) and not s.menu.unlocked.has(id))
	ids.sort_custom(func(a, b): return int(content.recipes[a].unlock.level) * 100000 + int(content.recipes[a].unlock.cost) < int(content.recipes[b].unlock.level) * 100000 + int(content.recipes[b].unlock.cost))
	return ids


## Món học được ngay (đủ cấp, đủ tiền): số trên nút Thực đơn.
func learnable() -> Array:
	return to_learn().filter(func(id): return int(game.state.level) >= int(content.recipes[id].unlock.level) and int(game.state.money) >= int(content.recipes[id].unlock.cost))


## Có món đang bán mà kho không còn đủ nấu vài phần: dấu "!" trên nút Đi chợ.
func low_stock() -> bool:
	return Menu.available(game, LOW_STOCK).size() < game.state.menu.active.size()


## Bấm một món đồ trên kệ gỗ.
func shelf_pressed(id: String) -> void:
	match id:
		"market":
			market.enter()
		"arrange":
			arrange.enter()
		_:
			panels.open(id)


## Đồ nấu sẽ có thêm khi học món này; rỗng nếu không có, hoặc quán đã có đồ đó nhờ món khác.
func new_gear(id: String) -> String:
	var gear: String = GEAR.get(id, "")
	for other in game.state.menu.unlocked:
		if GEAR.get(other, "") == gear:
			return ""
	return gear


func _learn(id: String) -> void:
	var gear := new_gear(id)
	_cmd({"type": "menu/learn", "recipe": id}, "Đã học %s%s" % [tr(content.recipes[id].name), ", quán có thêm " + gear if gear != "" else ""])


func _toast(text: String, hold := 2.6) -> void:
	hud.say(text, hold)


# ---------- vòng lặp ----------

func _process(delta: float) -> void:
	if game == null:
		return
	var s: Dictionary = game.state
	if not paused and s.phase == "open" and not s.game_over:
		if auto_serve:
			Bot.play(game)
		# Đội nghỉ ăn: tạm để game tự chọn món ngay (bảng gọi món làm ở phần sau)
		if Crew.is_meal_open(game):
			game.dispatch({"type": "crew/confirm"})
		game.tick(delta * speed)
		if s.phase == "closed":
			_show_day_end()
	if s.weather.id != seen_weather:
		if s.get("rain", {}).get("again", false) and Weather.raining(game) and s.minute < 400.0:
			_toast(tr("umbrella.again"))
		elif seen_weather != "" and s.phase == "open":
			_toast(_weather_news(s.weather.id))
		seen_weather = s.weather.id
	street.moving = not paused or market.on
	var minute := 600.0 if arrange.on and not arrange.preview else float(s.minute)   # bản vẽ luôn sáng như ban ngày
	var plan: bool = arrange.on and not arrange.preview
	var flow := delta if market.on else (0.0 if paused else delta * minf(speed, 1.5))
	weather_view.visible = not plan
	_sync_awning(flow, plan)
	var cart_node: Node3D = item_nodes.cart
	var a := -cart_node.rotation.y
	var over := Rect2(cart_kit.AWNING.position * awning_out, cart_kit.AWNING.size * awning_out)
	var turning: bool = weather_view.step(s.weather.id, delta, flow, cam_target, umbrellas.covers() + market.covers(),
			Vector4(cart_node.global_position.x, cart_node.global_position.z, cos(a), sin(a)), Vector4(over.position.x, over.position.y, over.end.x, over.end.y), street)
	if absf(minute - lit_minute) >= 1.0 or turning:   # một phút game cập nhật một lần là đủ mượt
		lit_minute = minute
		var dark := Daylight.apply(lit_minute, sun, sky)
		street.set_lamp(dark)
		market.set_lamp(dark)
		if not plan:
			weather_view.tint(sun, sky)
	_sync_cart()
	_sync_tables()
	_sync_places()
	_sync_parties(delta)
	_sync_chairs(delta)
	_sync_workers(delta)
	umbrellas.sync(delta * (0.0 if paused else 1.0))
	market.sync(delta, 0.0 if paused else delta * speed)
	_sync_kitchen()
	_sync_dishes()
	if arrange.on:
		arrange.update()
	bubbles.visible = not arrange.on and not market.on
	if bubbles.visible:
		bubbles.sync(delta)
	hud.sync(delta)


## Dựng xe khi đổi kiểu xe hoặc đổi tên quán.
func _sync_cart() -> void:
	var skin: String = game.state.get("cart_skin", "inox")
	var text := Shop.sign_text(game)
	if awning == null or cart_sig == skin + "|" + text:
		return
	cart_sig = skin + "|" + text
	if cart_model != null:
		cart_model.queue_free()
	cart_kit = Cart if skin == "go" else CartInox
	cart_model = cart_kit.build(text)
	item_nodes.cart.add_child(cart_model)
	_draw_awning()


func _draw_awning() -> void:
	var made: Array = cart_kit.awning_mesh(smoothstep(0.0, 1.0, awning_out))
	awning.mesh = made[0]
	awning.get_node("Vien").mesh = made[1]


## Mưa thì đầu bếp căng mái bạt xe ra, tạnh thì thu lại.
func _sync_awning(flow: float, plan: bool) -> void:
	if awning == null:
		return
	var goal := 1.0 if Weather.needs_umbrella(game) else 0.0
	var before := awning_out
	awning_out = move_toward(awning_out, goal, flow / 1.6)
	if awning_out != before:
		_draw_awning()
	awning.visible = (awning_out > 0.0 or cart_kit == CartInox) and not plan   # xe inox: lúc nắng bạt cuộn gọn ở mép nóc, vẫn thấy
	for c in chef_nodes:
		c.set("reaching", awning_out != goal)


func _show_day_end() -> void:
	panels.open("day")


## Sự kiện từ lõi: tiền vào thì xu bay từ bàn khách về ví, lên cấp / lên sao thì báo.
func _on_event(name: String, data: Dictionary) -> void:
	match name:
		"money/earned":
			hud.money_moved(int(data.amount))
			takings = int(data.amount) if data.reason == "sales" else 0
		"money/spent", "money/charged":
			hud.money_moved(-int(data.amount))
		"party/left":
			if data.ate and takings > 0 and party_nodes.has(data.id):
				bubbles.fly_coins(party_nodes[data.id].get_meta("bubble"), takings, hud.purse_spot())
			takings = 0
		"market/heart":
			var who: String = tr(content.market.vendors.filter(func(v): return v.id == data.vendor)[0].name)
			_toast("%s quý bạn hơn rồi, %s" % [who, MarketTalk.perk(content.market.hearts, int(data.hearts))], 4.0)
		"level/up":
			_toast("Lên cấp %d!" % int(data.level), 3.5)
		"star/up":
			_toast("Quán được %d sao rồi!" % int(data.star), 3.5)


## Việc nên làm lúc này, cho tờ giấy nhắc: [icon, câu]. Rỗng = không có gì phải nhắc.
func hint() -> Array:
	var s: Dictionary = game.state
	if not Crew.player_ok(game):
		return ["warn", "Bạn kiệt sức rồi, chờ tới giờ ăn cho lại sức nhé."]
	if Weather.needs_umbrella(game) and int(s.umbrellas.owned) == 0:
		return ["umbrella", "Mưa rồi mà chưa có dù, chỉ còn khách mua mang về. Mua dù ở Mua sắm."]
	if Market.is_open(game) and not Market.missing(game, Market.suggested(game)).is_empty():
		return ["market", "Chợ sớm đang họp cạnh quán, %d giờ là tan. Đi chợ thôi!" % (int(Market.rules(game).close) / 60)]
	if not Floor.accepting(game, float(s.minute)) and s.restaurant.parties.is_empty():
		return ["wait", "Quán đang nghỉ. Tranh thủ đi chợ, xếp lại quán, hoặc tua nhanh."]
	var job := next_job()
	match job.get("kind", ""):
		"menu":
			return ["menu", "Có khách chờ menu."]
		"order":
			return ["note", "Khách xem menu xong, tới ghi món thôi."]
		"pickup", "serve":
			return ["bell", "Món xong rồi, bưng ra cho khách."]
		"clean":
			return ["sponge", "Có bàn dơ, chạm vào bàn để dọn."]
		"umbrella":
			return ["umbrella", "Trời mưa! Chạm góc bừa bộn để lấy dù." if job.open else "Tạnh mưa rồi, chạm góc bừa bộn để cất dù."]
	return []


func next_job() -> Dictionary:
	var me := Service.player(game)
	return Service.auto_task(game, me) if me.task.is_empty() else {}


## Bấm giấy nhắc việc: đưa camera tới chỗ cần làm, bong bóng khách đó nhảy lên cho dễ thấy.
func show_job() -> void:
	if hint().front() == "market":
		market.enter()
		return
	var job := next_job()
	if job.has("party") and party_nodes.has(job.party):
		_look_at_party(int(job.party))
	elif job.has("table") and item_nodes.has(job.table):
		_glide(item_nodes[job.table].position)
	elif job.get("kind", "") == "pickup":
		_glide(item_nodes.pass.position)


func _look_at_party(id: int) -> void:
	bubbles.focus_id = id
	bubbles.focus_left = 1.4
	_glide(party_nodes[id].get_meta("bubble"))


## Lướt camera vừa đủ để một chỗ lọt vào khoảng trống giữa HUD; đang thấy rõ rồi thì camera đứng yên.
func _glide(at: Vector3) -> void:
	var k: float = hud.zoom
	var box := Rect2(Vector2.ZERO, hud.size * k).grow_individual(-130, -200 * k, -130, -200 * k)
	var from := cam_target
	var goal := Vector3(clampf(at.x, -6.0, 10.0), 0, clampf(at.z, -1.0, 5.5))
	var to := goal
	for i in 21:
		cam_target = from.lerp(goal, i / 20.0)
		_update_camera()
		if not camera.is_position_behind(at) and box.has_point(camera.unproject_position(at)):
			to = cam_target
			break
	cam_target = from
	_update_camera()
	if to.is_equal_approx(from):
		return
	create_tween().tween_method(func(v: Vector3):
		cam_target = v
		_update_camera(), from, to, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Chạm một phiếu trên dây: như chạm vào khách đó.
func ticket_pressed(id: int) -> void:
	if id < 0:
		_toast("Khách đang chờ bàn trống, dọn bàn nhanh nhé")
		return
	var p := Customers.find(game, id)
	if not p.is_empty():
		_look_at_party(id)
		_act_on_party(p)


# ---------- khách ----------

## Chỗ chờ bàn của người thứ index: có ghế đá thì ngồi ghế đá, hết chỗ (hoặc chưa mua) thì đứng thành hàng trên vỉa hè.
func _queue_spot(index: int) -> Vector3:
	var door := Floor.vec(content.layout_for(LINE).door)
	if _on_bench(index):
		var p := Floor.place_of(game, "bench")
		var v: Vector2 = p.pos + Floor.turn(Floor.bench_seat(index), p.rot)
		return Vector3(v.x, 0, v.y)
	var bought: bool = int(game.state.get("bench", 0)) > 0
	var i := index - (Floor.BENCH_SEATS.size() if bought else 0)
	return Vector3(door.x + (2.0 if bought else 1.4) - 0.6 * i, 0, door.y + 0.3)   # có ghế đá thì hàng đứng lùi sang phải, không che người ngồi


func _on_bench(index: int) -> bool:
	return int(game.state.get("bench", 0)) > 0 and index < Floor.BENCH_SEATS.size()


## Điểm đích của từng người trong nhóm (ghế, chỗ đứng mang về, chỗ chờ).
func _person_targets(p: Dictionary, queue_index: int) -> Array:
	var out: Array = []
	if p.table == "":
		for i in int(p.size):
			out.append(_queue_spot(queue_index + i))
		return out
	if p.table == Floor.TAKEAWAY:
		var tp := Floor.table_pos(game, Floor.TAKEAWAY)
		out.append(Vector3(tp.x, 0, tp.y))
		return out
	var t := Floor.table_by_id(game, p.table)
	for i in int(p.size):
		var v := Floor.seat_pos(t, i)
		out.append(Vector3(v.x, 0, v.y))
	return out


## Cho một người đi theo đường vòng (Floor.path) tới `target` (tính lại khi đích đổi).
func _walk(person: Node3D, target: Vector3, step: float) -> bool:
	var dest := Vector2(target.x, target.z)
	if person.get_meta("dest", Vector2(INF, INF)) != dest:
		person.set_meta("dest", dest)
		person.set_meta("route", Floor.path(game, Vector2(person.position.x, person.position.z), dest))
	var route: Array = person.get_meta("route")
	while step > 0.0 and not route.is_empty():
		var wp: Vector2 = route[0]
		var at := Vector2(person.position.x, person.position.z)
		var d := at.distance_to(wp)
		var dir := wp - at
		if dir.length() > 0.01:
			person.rotation.y = atan2(dir.x, dir.y)
		if d <= step:
			person.position = Vector3(wp.x, 0, wp.y)
			step -= d
			route.pop_front()
		else:
			var v := at.move_toward(wp, step)
			person.position = Vector3(v.x, 0, v.y)
			step = 0.0
	return route.is_empty()


func _sync_parties(delta: float) -> void:
	var rs: Dictionary = game.state.restaurant
	var step := float(content.balance.service.guest_speed) * delta * (0.0 if paused else speed)
	var vis_dt := delta * (0.0 if paused else speed)  # thời gian cho hoạt hình nhân vật
	var alive := {}
	var queue_i := 0
	for p in rs.parties:
		alive[p.id] = true
		var node: Node3D = party_nodes.get(p.id)
		if node == null:
			node = _make_party(p)
			party_nodes[p.id] = node
		var targets := _person_targets(p, queue_i)
		var first := queue_i
		if p.table == "":
			queue_i += int(p.size)
		node.set_meta("table", p.table)
		var people: Array = node.get_meta("people")
		var center := Vector3.ZERO
		for i in people.size():
			var person = people[i]
			var before: Vector3 = person.position
			var arrived := _walk(person, targets[i], step)
			var at_table: bool = p.table != "" and p.table != Floor.TAKEAWAY
			var seated: bool = arrived and at_table
			person.set_meta("seated", seated)
			if seated and chair_nodes.has(p.table) and i < chair_nodes[p.table].size():
				# Ngồi theo ghế (ghế xích vào gần bàn khi khách đã ngồi)
				var ch: Dictionary = chair_nodes[p.table][i]
				var seat_at: Vector3 = (ch.node as Node3D).global_position
				person.position = person.position.lerp(seat_at, minf(1.0, delta * 10.0))
				person.rotation.y = ch.face + (ch.table as Node3D).rotation.y
			elif arrived and p.table == "" and _on_bench(first + i):   # chờ bàn: ngồi ghế đá, quay mặt theo ghế
				seated = true
				person.rotation.y = -deg_to_rad(Floor.place_of(game, "bench").rot)
			var moving: bool = (person.position - before).length() > 0.001 and not seated
			person.step(vis_dt, moving, seated, seated and p.phase == "eating")
			center += person.position
		center /= maxf(1.0, people.size())
		var over: Vector3 = (center if p.table == "" else targets[0] - Vector3(0, 0, Floor.seat_offset(0, 2).y)) + Vector3(0, BUBBLE_Y if p.table != "" else BUBBLE_Y - 0.35, 0)
		if p.table != "" and p.table != Floor.TAKEAWAY:
			var tp := Floor.table_pos(game, p.table)
			over = Vector3(tp.x, BUBBLE_Y, tp.y)
		node.set_meta("bubble", over)
		var pick: StaticBody3D = node.get_meta("pick")
		pick.position = Vector3(over.x, 0.8, over.z)
	# Khách đã đi: cho đi bộ ra đường rồi mới biến mất
	for id in party_nodes.keys():
		if alive.has(id):
			continue
		var node: Node3D = party_nodes[id]
		if not node.has_meta("leaving"):
			node.set_meta("leaving", true)
			(node.get_meta("pick") as StaticBody3D).queue_free()
		var gone := true
		var door := Floor.vec(content.layout_for(LINE).door)
		for person in node.get_meta("people"):
			person.set_meta("seated", false)
			var before: Vector3 = person.position
			if not _walk(person, Vector3(door.x - 6.0, 0, door.y + WALK_LINE), step if step > 0.0 else delta * 2.0):
				gone = false
			person.step(vis_dt if vis_dt > 0.0 else delta, (person.position - before).length() > 0.001, false, false)
		if gone:
			node.queue_free()
			party_nodes.erase(id)


## Ghế: không có khách thì đẩy sát vào gầm bàn; khách tới gần thì kéo ra; ngồi xuống thì xích vào gần bàn.
func _sync_chairs(delta: float) -> void:
	var dtv := delta * (0.0 if paused else maxf(1.0, speed))
	var occupant := {}
	for node in party_nodes.values():
		var tid: String = node.get_meta("table", "")
		if tid == "" or tid == Floor.TAKEAWAY:
			continue
		var people: Array = node.get_meta("people")
		for i in people.size():
			occupant["%s#%d" % [tid, i]] = people[i]
	for tid in chair_nodes.keys():
		var chairs: Array = chair_nodes[tid]
		for i in chairs.size():
			var ch: Dictionary = chairs[i]
			var want := Furniture.CHAIR_TUCKED
			var person = occupant.get("%s#%d" % [tid, i])
			if person != null:
				var base: Vector3 = (ch.table as Node3D).to_global(Furniture.chair_pos(ch.sp, 0.0))
				var d := Vector2(person.position.x - base.x, person.position.z - base.z).length()
				if person.get_meta("seated", false):
					want = Furniture.CHAIR_SEATED
				elif d < 1.4:
					want = Furniture.CHAIR_PULLED
			ch.shift = move_toward(float(ch.shift), want, 1.0 * dtv)
			(ch.node as Node3D).position = Furniture.chair_pos(ch.sp, float(ch.shift))


func _make_party(p: Dictionary) -> Node3D:
	var node := Node3D.new()
	add_child(node)
	var people: Array = []
	var door := Floor.vec(content.layout_for(LINE).door)
	for i in int(p.size):
		var k := int(p.id) * 3 + i
		var person = Npc.new()
		if not person.setup_person(People.GUESTS[k % People.GUESTS.size()]):
			person.setup(GUEST_COLORS[k % GUEST_COLORS.size()], HAIR_COLORS[(k * 7) % HAIR_COLORS.size()], k % 4)
		person.position = Vector3(door.x + 5.0 + 0.5 * i, 0, door.y + WALK_LINE)
		node.add_child(person)
		people.append(person)
	node.set_meta("people", people)
	node.set_meta("bubble", Vector3.ZERO)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.6, 2.4, 1.8)
	shape.shape = box
	body.add_child(shape)
	body.set_meta("pick", {"type": "party", "id": p.id})
	node.add_child(body)
	node.set_meta("pick", body)
	return node


# ---------- bồi bàn, đầu bếp, món ----------

func _sync_workers(delta: float) -> void:
	var rs: Dictionary = game.state.restaurant
	var alive := {}
	for w in rs.workers:
		var key := str(w.id)
		alive[key] = true
		var node: Node3D = worker_nodes.get(key)
		if node == null:
			node = Npc.new()
			if not node.call("setup_person", hero if key == "player" else _other_hero()):   # phục vụ tạm mượn model chủ quán giới còn lại
				node.call("setup", Color(0.95, 0.95, 0.95) if key == "player" else Color(0.6, 0.8, 0.95), Color(0.2, 0.15, 0.12), 3 if key == "player" else 1)
			add_child(node)
			worker_nodes[key] = node
		var target := Vector3(float(w.pos[0]), 0, float(w.pos[1]))
		var move := target - node.position
		if move.length() > 0.02:
			node.rotation.y = atan2(move.x, move.z)
		var before_w := node.position
		node.position = node.position.lerp(target, minf(1.0, delta * 12.0))
		node.visible = not (key == "player" and market.on)   # chủ quán đang ở ngoài chợ
		node.set("carrying", not w.carrying.is_empty() or w.get("umbrella", false))
		node.set("reaching", w.task.get("kind", "") == "umbrella" and float(w.work) > 0.0)
		node.call("step", delta * (0.0 if paused else speed), (node.position - before_w).length() > 0.004, false, false)
	for key in worker_nodes.keys():
		if not alive.has(key):
			worker_nodes[key].queue_free()
			worker_nodes.erase(key)


func _sync_kitchen() -> void:
	var chefs: Array = game.state.staff.filter(func(p): return p.role == "chef")
	while chef_nodes.size() < chefs.size():
		var c: Node3D = Npc.new()
		if not c.call("setup_person", _other_hero()):
			c.call("setup", Color(1, 1, 1), Color(0.2, 0.15, 0.12), 3)
		c.position = Vector3(-0.78 + chef_nodes.size() * 1.35, 0, -0.85)   # đứng sau xe, đi theo xe
		item_nodes.cart.add_child(c)
		chef_nodes.append(c)
	for i in chef_nodes.size():
		chef_nodes[i].call("step", get_process_delta_time() * (0.0 if paused else speed), false, false, false)
		chef_nodes[i].visible = i < chefs.size()
		chef_nodes[i].set_meta("chef", int(chefs[i].id) if i < chefs.size() else -1)


## Món ăn theo từng chặng: quầy ra món -> tay bồi bàn -> trước mặt khách (vơi dần) -> đĩa dơ chờ dọn.
func _sync_dishes() -> void:
	var rs: Dictionary = game.state.restaurant
	var alive := {}
	var ready := 0
	for o in rs.orders:
		var key := "o%d" % int(o.id)
		match o.state:
			"ready":
				if ready < 12:
					alive[key] = _put_dish(key, o.recipe, item_nodes.pass, Vector3(-0.475 + (ready % 3) * 0.31, Cart.PASS_HEIGHT + 0.12 * (ready / 3), 0.05 if ready % 2 == 0 else -0.05), 0.0, 1.0)
				ready += 1
			"carried":
				for w in rs.workers:
					var at: int = w.carrying.map(func(x): return int(x)).find(int(o.id))
					if at >= 0 and worker_nodes.has(str(w.id)):
						var side := 0.0 if w.carrying.size() == 1 else (at % 2 - 0.5) * 0.34
						alive[key] = _put_dish(key, o.recipe, worker_nodes[str(w.id)], Vector3(side, CARRY_AT.y, CARRY_AT.z), 0.0, 1.0)
			"served":
				var p := Customers.find(game, int(o.party))
				if p.is_empty() or not item_nodes.has(p.table):
					continue
				var seats := int(Floor.table_by_id(game, p.table).seats)
				var i: int = p.orders.map(func(x): return int(x)).find(int(o.id))
				var spot := Dishes.seat_spot(i, seats)
				var left := 1.0
				if p.phase == "eating" and dish_nodes.has(key):
					var d: Dictionary = dish_nodes[key]
					d.full = maxf(d.full, float(p.timer))
					left = float(p.timer) / maxf(0.01, d.full)
				alive[key] = _put_dish(key, o.recipe, item_nodes[p.table], spot, 0.0 if spot.z > 0.0 else PI, left)
	for table in rs.dirty:
		if item_nodes.has(table):
			var seats := int(Floor.table_by_id(game, table).seats)
			for i in mini(seats, 2):
				var key := "d%s#%d" % [table, i]
				alive[key] = _put_dish(key, Dishes.SCRAPS, item_nodes[table], Dishes.seat_spot(i, seats), i * 1.7, 1.0)
	for key in dish_nodes.keys():
		if not alive.has(key):
			if is_instance_valid(dish_nodes[key].plate):
				dish_nodes[key].plate.queue_free()
			dish_nodes.erase(key)


## Đặt một đĩa vào `parent`. left: còn bao nhiêu phần đồ ăn (1 = đầy, 0 = hết).
func _put_dish(key: String, recipe: String, parent: Node3D, pos: Vector3, turn: float, left: float) -> bool:
	if not dish_nodes.has(key) or not is_instance_valid(dish_nodes[key].plate):
		var plate := Node3D.new()
		plate.name = "Mon"
		parent.add_child(plate)
		plate_batch.call("add", plate)
		var kind: String = recipe if Dishes.LIST.has(recipe) or recipe == Dishes.SCRAPS else ""
		if not food_batches.has(kind):
			food_batches[kind] = Dishes.batch(Dishes.food_mesh(recipe), false)
			add_child(food_batches[kind])
		var food := Node3D.new()
		plate.add_child(food)
		food_batches[kind].call("add", food)
		dish_nodes[key] = {"plate": plate, "food": food, "full": 0.0}
	var d: Dictionary = dish_nodes[key]
	if d.plate.get_parent() != parent:
		d.plate.reparent(parent, false)
	d.plate.position = pos
	d.plate.rotation.y = turn
	d.food.visible = left > 0.04
	d.food.scale = Vector3.ONE * lerpf(0.35, 1.0, clampf(left, 0.0, 1.0))
	return true


# ---------- chạm ----------

# ---------- camera + chạm ----------
# Chuột: kéo trái = xoay, lăn = zoom, kéo phải / giữa = dời. Cảm ứng: 1 ngón kéo = xoay, 2 ngón chụm = zoom, 2 ngón kéo = dời.
# Chạm / bấm mà không kéo quá DRAG_PX thì tính là chọn vật.

const DRAG_PX := 14.0
var cam_target := Vector3(2.0, 0, 1.9)
var cam_yaw := 0.0
var cam_elev := 43.0
var cam_dist := 14.0
var press_pos := Vector2.ZERO
var press_moved := false
var mouse_left := false
var touches := {}


func _update_camera() -> void:
	var y := deg_to_rad(cam_yaw)
	var e := deg_to_rad(cam_elev)
	camera.position = cam_target + Vector3(sin(y) * cos(e), sin(e), cos(y) * cos(e)) * cam_dist
	camera.look_at(cam_target)


func _rotate_cam(rel: Vector2) -> void:
	cam_yaw = clampf(cam_yaw - rel.x * 0.3, -65.0, 65.0)   # không vòng ra sau dãy nhà
	cam_elev = clampf(cam_elev + rel.y * 0.2, 22.0, 85.0)
	_update_camera()


func _pan_cam(rel: Vector2) -> void:
	if market.on:   # trong chợ camera đi theo người
		return
	var right := camera.global_transform.basis.x
	var fwd := Vector3(-right.z, 0, right.x)
	var k := cam_dist * 0.0016
	cam_target += (-right * rel.x + fwd * -rel.y) * k
	cam_target.x = clampf(cam_target.x, -6.0, 10.0)
	cam_target.z = clampf(cam_target.z, -1.0, 5.5)
	_update_camera()


func _zoom_cam(factor: float) -> void:
	cam_dist = clampf(cam_dist * factor, 3.4 if market.on else 5.0, MarketView.MAX_DIST if market.on else 24.0)
	_update_camera()


func _unhandled_input(event: InputEvent) -> void:
	if game == null or panels.current != "":
		return
	# Điện thoại phát cả sự kiện chuột giả từ ngón tay: bỏ qua, chỉ dùng sự kiện chạm
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if market.on and market.input(event):   # đang giữ ngón tay để đi trong chợ
		return
	var held: bool = arrange.on and arrange.input(event)   # đang giữ một món: camera đứng yên
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				_zoom_cam(0.9)
			MOUSE_BUTTON_WHEEL_DOWN:
				_zoom_cam(1.1)
			MOUSE_BUTTON_LEFT:
				mouse_left = event.pressed
				if event.pressed:
					press_pos = event.position
					press_moved = false
				elif not press_moved and not held:
					_pick_at(event.position)
	elif event is InputEventMouseMotion:
		if mouse_left and not held:
			if not press_moved and event.position.distance_to(press_pos) > DRAG_PX:
				press_moved = true
			if press_moved:
				_rotate_cam(event.relative)
		elif event.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
			_pan_cam(event.relative)
	elif event is InputEventScreenTouch:
		if event.pressed:
			touches[event.index] = event.position
			if touches.size() == 1:
				press_pos = event.position
				press_moved = false
			else:
				press_moved = true
		else:
			touches.erase(event.index)
			if touches.is_empty() and not press_moved and not held:
				_pick_at(event.position)
	elif event is InputEventScreenDrag:
		var before: Dictionary = touches.duplicate()
		touches[event.index] = event.position
		if held:
			return
		if touches.size() == 1:
			if not press_moved and event.position.distance_to(press_pos) > DRAG_PX:
				press_moved = true
			if press_moved:
				_rotate_cam(event.relative)
		elif touches.size() >= 2:
			var keys := touches.keys()
			var a0: Vector2 = before.get(keys[0], touches[keys[0]])
			var b0: Vector2 = before.get(keys[1], touches[keys[1]])
			var a1: Vector2 = touches[keys[0]]
			var b1: Vector2 = touches[keys[1]]
			var d0 := a0.distance_to(b0)
			if d0 > 1.0:
				_zoom_cam(d0 / maxf(1.0, a1.distance_to(b1)))
			_pan_cam(((a1 + b1) - (a0 + b0)) / 2.0)


func _pick_at(pos: Vector2) -> void:
	if arrange.on:   # chạm ra ngoài: bỏ chọn
		arrange.select("")
		return
	if market.on:
		market.tap(pos)
		return
	var party: int = bubbles.hit(pos)   # bong bóng nằm trên cùng nên xét trước
	if party >= 0:
		_on_pick({"type": "party", "id": party})
		return
	var from := camera.project_ray_origin(pos)
	var to := from + camera.project_ray_normal(pos) * 100.0
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or not hit.collider.has_meta("pick"):
		if market.is_corner(market._ground(pos)):   # góc đường bên phải: qua chợ
			if Market.is_open(game):
				market.enter()
			elif game.state.phase == "open":
				_toast("Chợ cóc tan rồi, mai họp tiếp. Chạm tấm biển để ra Tạp hóa bà Hai")
		return
	_on_pick(hit.collider.get_meta("pick"))


func _on_pick(pick: Dictionary) -> void:
	var s: Dictionary = game.state
	match pick.type:
		"party":
			var p := Customers.find(game, int(pick.id))
			if p.is_empty():
				return
			_act_on_party(p)
		"table":
			for p in s.restaurant.parties:
				if p.table == pick.id:
					_act_on_party(p)
					return
			if s.restaurant.dirty.has(pick.id):
				_cmd({"type": "service/clean", "table": pick.id}, "Đi dọn bàn")
			elif Weather.needs_umbrella(game) and not s.umbrellas.open.has(pick.id):
				_cmd({"type": "service/umbrella", "table": pick.id, "open": true}, "Đi lấy dù ra che bàn này")
			elif s.umbrellas.open.has(pick.id) and not Weather.raining(game):
				_cmd({"type": "service/umbrella", "table": pick.id, "open": false}, "Đi cất dù")
		"corner":
			if Weather.needs_umbrella(game) or not s.umbrellas.open.is_empty():
				_cmd({"type": "service/umbrella"}, "Đi lấy dù ra che bàn" if Weather.needs_umbrella(game) else "Đi cất dù")
			elif int(s.umbrellas.owned) > 0:
				_toast("Có %d cây dù cất ở đây, để dành khi trời mưa" % int(s.umbrellas.owned))
			else:
				_toast("Góc bừa bộn: chỗ cất dù che mưa. Hiện chưa có cây nào")
		"pass":
			_cmd({"type": "service/pickup"}, "Ra quầy lấy món")
		"market":   # chạm sạp chợ, hoặc kệ hàng Tạp hóa
			if pick.id != MarketView.SHOP and not Market.is_open(game):
				return
			if pick.id == MarketView.SHOP and Market.is_open(game):
				_toast("Bà Hai đang bán ngoài chợ, chợ tan bà mới về mở Tạp hóa")
				return
			market.enter()
		"to_market":   # biển Chợ cóc trên cột điện
			if not Market.is_open(game):
				_toast("Chợ cóc tan rồi, mình ra Tạp hóa bà Hai")
			market.enter()


func _act_on_party(p: Dictionary) -> void:
	match p.phase:
		"wait_menu":
			_cmd({"type": "service/menu", "party": p.id}, "Đi mang menu")
		"wait_order":
			_cmd({"type": "service/order", "party": p.id}, "Đi ghi món")
		"wait_food":
			var rs: Dictionary = game.state.restaurant
			var me := Service.player(game)
			var holding: bool = rs.orders.any(func(o): return int(o.party) == int(p.id) and me.carrying.has(o.id))
			var ready: bool = rs.orders.any(func(o): return int(o.party) == int(p.id) and o.state == "ready")
			if not holding and not ready:
				_toast("Bếp đang nấu, chờ chút nhé")
				return
			if not holding:
				game.dispatch({"type": "service/pickup", "party": p.id})
			_cmd({"type": "service/serve", "party": p.id}, "Đi bưng món")
		"walking":
			_toast("Khách đang đi vào chỗ ngồi")
		"reading":
			_toast("Khách đang xem menu")
		"queue":
			_toast("Khách đang chờ bàn trống")
		"eating":
			_toast("Khách đang ăn")


func _cmd(cmd: Dictionary, ok_text: String) -> void:
	var r: Dictionary = game.dispatch(cmd)
	_toast(ok_text if r.ok else "Chưa làm được (%s)" % tr(r.reason))
