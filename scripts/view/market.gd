extends Node3D
## Chợ sớm cạnh quán (luật: scripts/sim/market.gd, docs/03 mục 8). Cảnh nằm luôn trên vỉa hè trước rào đất trống, bên phải quán:
## 5 giờ sáng ba người bán bày sạp, quán mở cửa thì thu dù, dọn hàng, gánh về; bà Hai về Tạp hóa đứng bán tới tối.
## enter() = đi chợ: đồng hồ dừng, camera lướt sang, chủ quán xách giỏ ra; leave() = về quán. Hàng hoá: stalls.gd. Giao diện: scripts/ui/market_ui.gd.
## Đi chợ thì đi lại tự do (đường đi: market_walk.gd): chạm đất = tới đó, giữ ngón tay = đi hoài theo ngón, phím mũi tên / WASD, cần joystick trên điện thoại (ui/stick.gd); chạm sạp = ghé sạp.
## Mới qua chợ thì camera lùi ra thấy cả dãy chợ (WIDE); chạm sạp nào mới lại gần sạp đó. Vẫn xoay và phóng to như trong quán. Đi ngược về phía quán là về quán.
## Lối vào từ quán: biển "Chợ cóc" trên cột điện, hoặc khoảng vỉa hè + lòng đường ngay góc đó (is_corner).

const Market := preload("res://scripts/sim/market.gd")
const Stalls := preload("res://scripts/view/stalls.gd")
const Furniture := preload("res://scripts/view/furniture.gd")
const Umbrella := preload("res://scripts/view/umbrella.gd")
const Npc := preload("res://scripts/view/npc.gd")
const Street := preload("res://scripts/view/street.gd")
const Ui := preload("res://scripts/ui/market_ui.gd")
const Walk := preload("res://scripts/view/market_walk.gd")
const Kit := preload("res://scripts/view/mesh_kit.gd")
const Floor := preload("res://scripts/sim/floor.gd")
const Works := preload("res://scripts/view/works.gd")

const SHOP := "tap_hoa"
## Sạp: chỗ đặt trên phố, người bán đứng / ngồi ở đâu (so với sạp), dù (chỗ cắm, màu), chủ quán đứng mua ở đâu, khách khác đứng ở đâu.
const PLACES := {
	"bum": {"at": Vector3(9.75, 0, 4.74), "keeper": Vector3(-0.12, 0, -0.80), "sit": false, "pole": Vector3(0.40, 0, -0.80), "cloth": Color(0.72, 0.27, 0.22), "hero": Vector3(8.50, 0, 5.40), "guest": Vector3(10.62, 0, 5.58)},
	"ba": {"at": Vector3(13.35, 0, 4.72), "keeper": Vector3(0.02, 0, -0.86), "sit": true, "pole": Vector3(0.52, 0, -0.84), "cloth": Color(0.27, 0.47, 0.38), "hero": Vector3(11.66, 0, 5.68), "guest": Vector3(14.72, 0, 5.52)},
	"hai": {"at": Vector3(17.40, 0, 4.72), "keeper": Vector3(0.10, 0, -0.84), "sit": true, "pole": Vector3(-0.42, 0, -0.84), "cloth": Color(0.85, 0.64, 0.28), "hero": Vector3(15.72, 0, 5.62), "guest": Vector3(18.78, 0, 5.46)},
	"tap_hoa": {"at": Vector3(21.90, 0, 2.95), "keeper": Vector3(1.74, 0, -0.05), "sit": false, "hero": Vector3(20.20, 0, 3.75)},
}
## Tạm mượn nhân vật có sẵn cho tới khi có model riêng của ba người bán (prompt: docs/04-NHAN-VAT.md).
const KEEPERS := {"bum": "thim_ba", "ba": "anh_bay", "hai": "ba_sau"}
const SHOPPERS := ["chi_hanh", "chu_tu"]
const ASIDE := [Vector3(20.5, 0, 5.5), Vector3(21.4, 0, 5.5)]   ## khách né qua đây khi người chơi tới sạp họ đang đứng
const LINE_Z := 5.62          ## lối đi trước các sạp, sát bó vỉa
const WALK := 2.8             ## chủ quán đi nhanh hơn lúc phục vụ, khỏi chờ
const HOLD := 0.24            ## giữ ngón tay (hoặc chuột) lâu hơn chừng này giây mà không kéo thì người đi theo ngón
const VIEW := [0.0, 30.0, 5.0]   ## góc nhìn lúc ghé sạp: xoay, ngẩng, xa
const WIDE := Vector2(5.6, 27.3)  ## lúc nhìn bao quát thì thấy từ đây (cột điện có biển) tới đây (rào công trường)
const WIDE_ELEV := 32.0
const FAR := 8.0              ## camera xa hơn chừng này là đang nhìn bao quát: giấu nhãn giá, chạm sạp thì lại gần
const MAX_DIST := 19.0
const GATE := Vector3(11.15, 0, 5.74)   ## mới qua chợ thì đứng đây, giữa Cô Bủm và Cậu Ba
const CORNER := Rect2(6.9, 3.7, 20.0, 5.0)   ## ở trong quán mà chạm đất chỗ này là đi chợ
const SIGN_AT := Vector3(7.93, 1.74, Street.POLE_Z + 0.25)   ## biển "Chợ cóc"
const PACK := 3.0             ## phút trước giờ tan thì bắt đầu dọn
const OUT := Vector3(-10.5, 0, LINE_Z)   ## tan chợ thì gánh hàng đi ngang trước quán về hướng này (bên phải là công trường)
const WAY_OUT := [Vector3(8.8, 0, LINE_Z), Vector3(8.0, 0, 5.06), Vector3(7.2, 0, 5.06), Vector3(6.3, 0, LINE_Z), Vector3(-2.6, 0, LINE_Z), Vector3(-3.2, 0, 5.06), Vector3(-4.2, 0, 5.06), Vector3(-4.9, 0, LINE_Z)]   ## né hai cột điện
const DOOR := Vector3(6.6, 0, 4.75)   ## chủ quán đi ra từ quán, đi về cũng qua đây

var host: Node3D               ## greybox.gd
var on := false                ## đang đi chợ
var here := ""                 ## đang ghé sạp nào (khoá của PLACES); "" = đang đi giữa chừng
var ui: Control

var stalls := {}               ## id -> { root, top (vải dù), keeper, stool }
var guests: Array = []         ## [{ npc, spot, wait }]
var hero: Node3D
var basket: Node3D
var goods := {}                ## sạp -> phần đồ đã mua nằm trong giỏ
var packing := -1.0            ## giây từ lúc bắt đầu dọn; -1 = đang họp; >= DONE = tan hẳn
var _was_paused := false
var _was_cam: Array = []
var _day := -1
var _finger := Vector2.ZERO    ## ngón tay / chuột đang ở đâu trên màn hình
var _press := Vector2.ZERO
var _down := false             ## đang nhấn mà chưa kéo
var _by_touch := false         ## nhấn bằng ngón tay (không phải chuột)
var _held := 0.0               ## nhấn được bao lâu
var _steer := false            ## đang giữ để đi theo ngón
var _again := 0.0              ## bao lâu nữa thì nhắm lại chỗ dưới ngón tay
var _homing := false           ## đang đi về quán
var _coming := false           ## mới bấm đi chợ, còn đang đi trong quán ra: chưa nghe phím, cần
var _soft := 0.0               ## còn bao lâu nữa thì camera hết lướt chậm (lúc mới qua chợ)
var _told := false             ## đã nhắc Tạp hóa đóng cửa trong lần đi này
var _aim: Array = []           ## góc nhìn đang chuyển tới [xoay, ngẩng, xa]; người chơi tự xoay thì bỏ
var _cam_v := Vector3.ZERO
var _was_at := Vector3.ZERO    ## chỗ người ở khung hình trước
var _run := Vector3.ZERO       ## vận tốc lúc đang chạy bằng phím / cần / giữ tay (đã làm êm)
var _mark: MeshInstance3D      ## vòng tròn dưới đất ở chỗ vừa chạm
var _mark_t := 1.0
var _lamp: OmniLight3D         ## bóng đèn tròn treo trước Tạp hóa, tối mới bật
var _bulb: MeshInstance3D
var _hop := {}                 ## người bán đang nhún mừng: id -> giây còn lại

const DONE := 19.0


func setup(p_host: Node3D) -> void:
	host = p_host
	for id in PLACES:
		var p: Dictionary = PLACES[id]
		var root := Stalls.build(id)
		add_child(root)
		root.position = p.at
		host._pickable(root, Vector3(2.7, 1.5, 1.7), {"type": "market", "id": id}, Vector3(0, 0.75, -0.1))
		stalls[id] = {"root": root}
		if id == SHOP:
			continue
		var pole := MeshInstance3D.new()   # chân dù
		pole.mesh = Umbrella.stand_mesh()
		add_child(pole)
		pole.material_override = Furniture.toon(Color.WHITE, 2.5)   # cọc mảnh, khỏi viền
		pole.position = p.at + p.pole
		var top := MeshInstance3D.new()
		top.mesh = Umbrella.top_mesh(p.cloth)
		pole.add_child(top)
		Furniture.dress(top, Color.WHITE, 2.5)
		stalls[id].pole = pole
		stalls[id].top = top
		if p.sit:   # ghế đẩu nhựa
			var stool := MeshInstance3D.new()
			stool.mesh = Stalls.stool_mesh()
			add_child(stool)
			Furniture.dress(stool, Color.WHITE, 0.5)
			stool.position = p.at + p.keeper
			stalls[id].stool = stool
		var n = Npc.new()
		add_child(n)
		n.setup_person(KEEPERS[id])
		stalls[id].keeper = n
		if id != "hai":
			var yoke := Stalls.build("ganh")
			yoke.visible = false
			yoke.rotation.y = PI / 2.0   # một thúng trước, một thúng sau
			n.add_child(yoke)
			stalls[id].yoke = yoke
	_hang_lamp()
	_hang_sign()
	_make_mark()
	for i in SHOPPERS.size():
		var n = Npc.new()
		add_child(n)
		n.setup_person(SHOPPERS[i])
		guests.append({"npc": n, "spot": ["ba", "hai"][i], "wait": 4.0 + 5.0 * i})
	for n in find_children("Vien", "MeshInstance3D", true, false):   # nhìn từ quán thì viền của người và dù nhỏ hơn một điểm ảnh: khỏi vẽ
		if n.visibility_range_end == 0.0:
			n.visibility_range_end = Stalls.FAR + 2.0
	ui = Ui.new()
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	layer.add_child(ui)
	ui.setup(self)


func _hang_lamp() -> void:
	var at: Vector3 = PLACES[SHOP].at + Vector3(0.2, 1.86, -0.10)
	_bulb = MeshInstance3D.new()
	_bulb.mesh = Stalls.lamp_mesh()
	_bulb.position = at
	_bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	_bulb.material_override = m
	add_child(_bulb)
	_lamp = OmniLight3D.new()
	_lamp.position = at + Vector3(0, -0.12, 0.25)
	_lamp.light_color = Color(1.0, 0.80, 0.50)
	_lamp.omni_range = 4.2
	_lamp.omni_attenuation = 1.1
	_lamp.shadow_enabled = false
	add_child(_lamp)


## Biển gỗ mũi tên "Chợ cóc" cột vào cột điện cạnh quán, dưới treo miếng nhỏ ghi giờ họp. Chạm vào là đi chợ.
func _hang_sign() -> void:
	var k := Kit.new()
	var turn := Basis(Vector3.UP, PI / 2.0)   # hình vẽ theo trục z của khối đùn, xoay cho z thành x
	var red := Color(0.68, 0.21, 0.16)
	var cream := Color(0.97, 0.87, 0.62)
	k.extrude([Vector2(-0.80, -0.25), Vector2(0.60, -0.25), Vector2(0.90, 0.0), Vector2(0.60, 0.25), Vector2(-0.80, 0.25)], 0.05, red, Transform3D(turn, Vector3.ZERO), 0.9)
	k.extrude([Vector2(-0.755, -0.205), Vector2(0.58, -0.205), Vector2(0.825, 0.0), Vector2(0.58, 0.205), Vector2(-0.755, 0.205)], 0.05, cream, Transform3D(turn, Vector3(0, 0, 0.008)), 0.0)
	k.extrude([Vector2(-0.60, -0.115), Vector2(0.44, -0.115), Vector2(0.44, 0.115), Vector2(-0.60, 0.115)], 0.035, Color(0.57, 0.40, 0.26), Transform3D(turn * Basis(Vector3.RIGHT, 0.03), Vector3(0, -0.43, 0)), 0.7)
	var steel := Color(0.36, 0.33, 0.32)
	for x in [-0.45, 0.30]:   # dây kẽm treo miếng nhỏ, đinh tán
		var bar := BoxMesh.new()
		bar.size = Vector3(0.016, 0.12, 0.016)
		k.add(bar, Kit.at(Vector3(x, -0.285, 0)), steel, 0.0)
		k.add(Kit.sphere(0.018, 6, 3), Kit.at(Vector3(x, 0.165, 0.036)), steel, 0.0)
	for y in [-0.13, 0.13]:   # đai kẽm quấn quanh cột
		var band := BoxMesh.new()
		band.size = Vector3(0.42, 0.035, 0.36)
		k.add(band, Kit.at(Vector3(-0.12, y, -0.235)), steel, 0.3)
	var board := MeshInstance3D.new()
	board.name = "BienCho"
	board.mesh = k.build(false, true)
	add_child(board)
	Furniture.dress(board, Color.WHITE, 2.4)
	board.position = SIGN_AT
	board.rotation = Vector3(0, 0, -0.035)
	var r: Dictionary = host.content.market   # lúc dựng cảnh chưa có ván chơi
	for t in [["CHỢ CÓC", Vector3(-0.09, 0.0, 0.040), 0.285, red], ["họp %d - %d giờ sáng" % [int(r.open) / 60, int(r.close) / 60], Vector3(-0.08, -0.43, 0.026), 0.125, Color(0.98, 0.93, 0.80)]]:
		var l := Label3D.new()
		l.text = t[0]
		l.font_size = 96
		l.pixel_size = t[2] / 96.0
		l.outline_size = 8
		l.modulate = t[3]
		l.outline_modulate = t[3]
		l.shaded = true
		l.position = t[1]
		board.add_child(l)
	host._pickable(self, Vector3(1.8, 1.0, 0.3), {"type": "to_market"}, SIGN_AT + Vector3(0.05, -0.15, 0))
	host._pickable(self, Vector3(0.8, 1.2, 0.4), {"type": "to_market"}, Vector3(SIGN_AT.x, 0.6, Street.POLE_Z))   # chân cột cũng tính


## 0 = ban ngày (tắt), 1 = tối hẳn.
func set_lamp(dark: float) -> void:
	_lamp.visible = dark > 0.05
	_lamp.light_energy = 2.6 * dark
	(_bulb.material_override as StandardMaterial3D).albedo_color = Color(0.62, 0.62, 0.60).lerp(Color.WHITE, dark)


# ---------- họp chợ, tan chợ ----------

## Mỗi khung hình. dt = giây thật; clock = giây theo đồng hồ game (0 khi dừng).
func sync(dt: float, clock: float) -> void:
	var g = host.game
	var minute := float(g.state.minute)
	var opens := float(Market.rules(g).open)
	var closes := float(Market.rules(g).close)
	var due: bool = minute >= closes - PACK or minute < opens or g.state.phase != "open"
	if g.state.day != _day or (packing >= 0.0 and not due):   # ngày mới: chợ bày sẵn; vào giữa ngày thì đã tan
		_day = g.state.day
		packing = DONE if due else -1.0
		_set_out()
	elif due and packing < 0.0:
		packing = 0.0
	elif packing >= 0.0 and packing < DONE:
		packing = minf(DONE, packing + (dt if on else clock))   # đang ở Tạp hóa thì đồng hồ dừng, người bán vẫn dọn về
	var live := dt if on else clock
	for id in KEEPERS:
		_keeper(id, live, clock)
	_shoppers(live)
	_mark_t = minf(1.0, _mark_t + dt * 1.8)
	_mark.visible = on and _mark_t < 1.0
	if _mark.visible:
		_mark.scale = Vector3.ONE * lerpf(0.55, 1.05, sqrt(_mark_t))
		(_mark.material_override as StandardMaterial3D).albedo_color.a = 0.9 * (1.0 - _mark_t * _mark_t)
	if on:
		_walk_hero(dt)
	if on:   # đi tới cửa quán thì vừa thoát ra ở dòng trên
		_follow(dt)
		ui.sync(dt)


## Đặt mọi thứ về đúng chỗ của đầu buổi chợ (hoặc cất hết nếu đã tan).
func _set_out() -> void:
	var gone := packing >= DONE
	for id in KEEPERS:
		var s: Dictionary = stalls[id]
		var p: Dictionary = PLACES[id]
		var n: Node3D = s.keeper
		var home: String = SHOP if id == "hai" and gone else id
		n.position = PLACES[home].at + PLACES[home].keeper
		n.set_meta("goal", Vector3.INF)
		n.rotation.y = 0.0
		n.visible = not gone or id == "hai"
		n.set("sit_blend", 1.0 if p.sit and not gone else 0.0)
		if s.has("yoke"):
			s.yoke.visible = false
	for i in guests.size():
		guests[i].npc.visible = not gone
		guests[i].spot = ["ba", "hai"][i]
		guests[i].npc.position = PLACES[guests[i].spot].guest
		guests[i].npc.set_meta("goal", Vector3.INF)


func _keeper(id: String, live: float, clock: float) -> void:
	var s: Dictionary = stalls[id]
	var p: Dictionary = PLACES[id]
	var t := packing
	var fold := clampf((t - 0.1) / 0.6, 0.0, 1.0) if t >= 0.0 else 0.0
	var away := clampf((t - 0.6) / 0.6, 0.0, 1.0) if t >= 0.0 else 0.0
	s.top.visible = fold < 1.0
	s.pole.visible = away < 1.0
	if fold < 1.0:
		s.top.scale = Vector3(1.0 - 0.9 * fold * fold, 1.0, 1.0 - 0.9 * fold * fold)
	var root: Node3D = s.root
	if root.visible != (away < 1.0):
		root.visible = away < 1.0
		(root.find_children("*", "StaticBody3D", false, false)[0] as StaticBody3D).collision_layer = 1 if root.visible else 0
	if away < 1.0:   # hàng thu gọn lại
		var k := 1.0 - away * away * (3.0 - 2.0 * away)
		root.scale = Vector3(lerpf(0.35, 1.0, k), maxf(0.02, k), lerpf(0.35, 1.0, k))
	if s.has("stool"):
		s.stool.visible = away < 1.0
	var n: Node3D = s.keeper
	if not n.visible:
		return
	var moving := false
	if t > 1.1:
		if s.has("yoke"):
			s.yoke.visible = true
		moving = _step_to(n, PLACES[SHOP].at + PLACES[SHOP].keeper, live * (3.0 if on else 1.5)) if id == "hai" else _go_home(n, live * (3.0 if on else 1.7))   # bà Hai về Tạp hóa, hai người kia gánh hàng về
		if id != "hai" and (t >= DONE or not moving):
			n.visible = false
	if not moving and (t < 0.0 or id == "hai"):
		n.rotation.y = lerp_angle(n.rotation.y, 0.0, minf(1.0, live * 6.0))
	_hop[id] = maxf(0.0, float(_hop.get(id, 0.0)) - live)
	n.position.y = absf(sin(float(_hop[id]) * 11.0)) * 0.06 if float(_hop[id]) > 0.0 else 0.0
	n.set("carrying", float(_hop[id]) > 0.25 and not p.sit)
	n.set("talking", on and ui.talk.talking() and here != "" and id == ("hai" if here == SHOP else here))
	n.call("step", live, moving, p.sit and t < 1.0 and not moving, false)


## Đi tới goal qua các mốc `via` (không cho thì ra lối đi trước sạp, đi ngang, rồi vào). Trả true nếu còn đang đi.
static func _step_to(n: Node3D, goal: Vector3, step: float, via: Array = []) -> bool:
	var at := Vector3(n.position.x, 0, n.position.z)
	if n.get_meta("goal", Vector3.INF) != goal:
		n.set_meta("goal", goal)
		if via.is_empty() and absf(goal.x - at.x) > 0.6:
			via = [Vector3(at.x, 0, LINE_Z), Vector3(goal.x, 0, LINE_Z)]
		n.set_meta("route", via + [goal])
	return _advance(n, step)


## Tan chợ: đi ngang trước quán rồi khuất về đầu phố bên trái.
static func _go_home(n: Node3D, step: float) -> bool:
	var x := n.position.x
	return _step_to(n, OUT, step, [Vector3(x, 0, LINE_Z)] + WAY_OUT.filter(func(p): return p.x < x))


## Đi tiếp theo các mốc còn lại. Trả true nếu chưa tới.
static func _advance(n: Node3D, step: float) -> bool:
	var at := Vector3(n.position.x, 0, n.position.z)
	var route: Array = n.get_meta("route", [])
	while step > 0.0 and not route.is_empty():
		var way: Vector3 = route[0] - at
		if way.length() > 0.02:
			n.rotation.y = lerp_angle(n.rotation.y, atan2(way.x, way.z), minf(1.0, step * 5.0))
		if way.length() <= step:
			step -= way.length()
			at = route.pop_front()
		else:
			at = at.move_toward(route[0], step)
			step = 0.0
	n.position = Vector3(at.x, n.position.y, at.z)
	return not route.is_empty()


## Hai bà con đi chợ: đứng xem hàng, lâu lâu qua sạp khác; né sạp người chơi đang đứng mua.
func _shoppers(dt: float) -> void:
	for g in guests:
		var n: Node3D = g.npc
		if not n.visible:
			continue
		g.wait -= dt
		if packing >= 0.0:
			if not _go_home(n, dt * 1.7) or packing >= DONE:
				n.visible = false
			n.call("step", dt, true, false, false)
			continue
		if on and g.spot == here:   # nhường chỗ: né sang phải, không đi ngang trước mặt người chơi
			var list := KEEPERS.keys()
			g.spot = "xa"
			for id in list.slice(list.find(here) + 1):
				if g.spot == "xa" and not guests.any(func(o): return o.spot == id):
					g.spot = id
		elif not on and g.wait <= 0.0:
			g.wait = randf_range(7.0, 14.0)
			var free: Array = KEEPERS.keys().filter(func(id): return not guests.any(func(o): return o.spot == id))
			if not free.is_empty():
				g.spot = free.pick_random()
		var goal: Vector3 = PLACES[g.spot].guest if g.spot != "xa" else ASIDE[guests.find(g)]
		var moving := n.position.distance_to(goal) > 0.03 and _step_to(n, goal, dt * 1.3)
		if not moving:
			n.rotation.y = lerp_angle(n.rotation.y, _face(goal, PLACES[g.spot].at) if g.spot != "xa" else PI, minf(1.0, dt * 6.0))
		n.call("step", dt, moving, false, false)


static func _face(from: Vector3, to: Vector3) -> float:
	return atan2(to.x - from.x, to.z - from.z)


## Tán dù đang bung (x, z, bán kính) để mưa không rơi xuyên.
func covers() -> PackedVector3Array:
	var out := PackedVector3Array()
	if packing < 0.3:
		for id in KEEPERS:
			var at: Vector3 = PLACES[id].at + PLACES[id].pole
			out.append(Vector3(at.x, at.z, Umbrella.RADIUS))
	return out


# ---------- đi chợ, về quán ----------

## Chạm đất chỗ này (toạ độ phố) thì hiểu là muốn qua chợ.
func is_corner(p: Vector3) -> bool:
	return CORNER.has_point(Vector2(p.x, p.z))


## Đi chợ: chủ quán đi bộ từ chỗ đang đứng trong quán ra, camera lùi ra thấy cả chợ. Hết giờ chợ thì ra Tạp hóa.
## at = ghé luôn một sạp (chỉ dùng khi soi hình: --cho=ba).
func enter(at := "") -> void:
	if on or host.arrange.on:
		return
	on = true
	_was_paused = host.paused
	host.paused = true
	_was_cam = [host.cam_target, host.cam_yaw, host.cam_elev, host.cam_dist]
	var open := is_open()
	if open and packing >= 0.0:   # vừa định dọn mà khách tới: bày lại
		packing = -1.0
		_set_out()
	ui.begin()
	_down = false
	_steer = false
	_told = false
	_cam_v = Vector3.ZERO
	_run = Vector3.ZERO
	_make_hero()
	here = ""
	_coming = open
	if not open:
		hero.position = PLACES[SHOP].hero + Vector3(-2.2, 0, 1.0)
		go(SHOP)
	else:
		var me: Node3D = host.worker_nodes.get("player")
		hero.position = me.position if me != null else DOOR
		hero.rotation.y = me.rotation.y if me != null else PI / 2.0
		_soft = 1.6
		if KEEPERS.has(at):
			go(at)
		else:
			walk_to(GATE)
			_aim = overview()
	host.hud.shopping(true)
	_thin_shop(true)


func leave() -> void:
	if not on:
		return
	on = false
	here = ""
	_homing = false
	ui.end()
	host.hud.shopping(false)
	_thin_shop(false)
	host.paused = _was_paused
	hero.queue_free()
	hero = null
	_fly_back()


## Đang ở chợ thì đồ trong quán vừa xa vừa bị tờ giấy che: khỏi vẽ viền của nó (bớt chừng 40.000 tam giác lúc nhìn bao quát).
func _thin_shop(on_street: bool) -> void:
	for n in [host.chair_batch, host.table_batch, host.tray_batch] + host.item_nodes.values():
		if n == null:
			continue
		for o in n.find_children("Vien*", "GeometryInstance3D", true, false):
			o.visibility_range_end = 9.0 if on_street else 0.0


func is_open() -> bool:
	return Market.is_open(host.game)


## Góc nhìn bao quát: vừa đủ xa để thấy hết WIDE trong phần màn hình mà tờ giấy không che.
func overview() -> Array:
	var wide: float = (WIDE.y - WIDE.x) / (1.0 - ui.left_share())
	return [0.0, WIDE_ELEV, clampf(wide / _span(1.0), FAR + 2.0, MAX_DIST)]


## Đang nhìn bao quát (chưa lại gần sạp nào).
func is_far() -> bool:
	return host.cam_dist > FAR


## Bề ngang nhìn thấy (mét) ở chỗ camera nhắm tới, khi camera cách đó `dist` mét.
func _span(dist: float) -> float:
	return 2.0 * dist * tan(deg_to_rad(host.camera.fov / 2.0)) * get_viewport().get_visible_rect().size.aspect()


## Ghé một sạp: đi tới chỗ đứng mua, camera nhìn thẳng vào sạp.
func go(id: String) -> void:
	if not PLACES.has(id):   # Tuyết Nhung (hạng 2) chưa có sạp trong cảnh này
		return
	walk_to(PLACES[id].hero)
	_aim = VIEW.duplicate()


## Đi tới một chỗ bất kỳ (vướng thì tới chỗ đứng được gần nhất). Qua bên kia mốc EXIT là về quán.
func walk_to(p: Vector3) -> void:
	var open := is_open()
	var v := Vector2(p.x, p.z)
	_homing = v.x < Walk.EXIT
	v = Vector2(DOOR.x, DOOR.z) if _homing else Walk.nearest(v, open)
	var at := Vector2(hero.position.x, hero.position.z)
	var way: Array = []
	if at.x < Walk.AREA.position.x:   # còn trong quán: vòng qua bàn ghế ra cửa trước
		way = Floor.path(host.game, at, Vector2(DOOR.x, DOOR.z))
		at = Vector2(DOOR.x, DOOR.z)
	way += Walk.path(at, v, open)
	hero.set_meta("route", way.map(func(q): return Vector3(q.x, 0, q.y)))
	if not _steer:
		_arrive(Walk.zone(v, open))


func _arrive(id: String) -> void:
	if id != here:
		here = id
		ui.arrived(id)


## Mỗi khung hình: phím bấm đi trước, không có thì đi theo đường đã tính.
func _walk_hero(dt: float) -> void:
	if _down:
		_held += dt
		_steer = _steer or _held > HOLD
	if _steer:   # nhắm lại vài lần mỗi giây vì camera cũng đang đi theo
		_again -= dt
		if _again <= 0.0:
			_again = 0.10
			walk_to(_ground(_finger))
	var before := hero.position
	_coming = _coming and hero.position.x < Walk.EXIT
	var push := Vector2.ZERO if _coming else _keys()   # chưa ra khỏi quán thì cứ đi tiếp
	if push != Vector2.ZERO:
		_push(push, dt)
	else:
		_advance(hero, dt * WALK * (1.0 + clampf(_left() - 2.5, 0.0, 2.0) * 0.4))
	var moving := Vector2(hero.position.x - before.x, hero.position.z - before.z).length() > 0.0005
	if _homing and not moving and hero.position.x < Walk.EXIT:
		leave()
		return
	var open := is_open()
	var at := Vector2(hero.position.x, hero.position.z)
	if push != Vector2.ZERO or _steer:
		_arrive(Walk.zone(at, open))
	if open and not _told and Walk.ZONES[SHOP].has_point(at):
		_told = true
		host._toast("Bà Hai đang bán ngoài chợ, chợ tan bà mới về mở Tạp hóa", 3.5)
	if not moving and here != "":
		hero.rotation.y = lerp_angle(hero.rotation.y, _face(hero.position, PLACES[here].at + Vector3(-0.2, 0, -0.2)), minf(1.0, dt * 7.0))
	hero.position.y = move_toward(hero.position.y, Street.ROAD_Y if hero.position.z > Walk.CURB else 0.0, dt * 1.8)   # bước xuống lòng đường
	hero.call("step", dt * 1.25 * (push.length() if push != Vector2.ZERO else 1.0), moving, false, false)


## Quãng đường còn lại.
func _left() -> float:
	var sum := 0.0
	var at := Vector3(hero.position.x, 0, hero.position.z)
	for p in hero.get_meta("route", []):
		sum += at.distance_to(p)
		at = p
	return sum


## Mũi tên, WASD hoặc cần joystick: x sang phải, y về phía người xem; đẩy cần hờ thì vectơ ngắn, đi chậm.
func _keys() -> Vector2:
	var v := Vector2.ZERO
	for k in [[KEY_LEFT, KEY_A, Vector2.LEFT], [KEY_RIGHT, KEY_D, Vector2.RIGHT], [KEY_UP, KEY_W, Vector2.UP], [KEY_DOWN, KEY_S, Vector2.DOWN]]:
		if Input.is_physical_key_pressed(k[0]) or Input.is_physical_key_pressed(k[1]):
			v += k[2]
	return v.normalized() if v != Vector2.ZERO else ui.stick.value


## Đi theo hướng phím (tính theo góc camera). Vướng sạp hay gốc cây thì tự vòng qua, không đứng khựng lại.
func _push(dir: Vector2, dt: float) -> void:
	hero.set_meta("route", [])
	var open := is_open()
	var step := dir.rotated(-deg_to_rad(host.cam_yaw)) * WALK * 1.15 * dt
	var at := Vector2(hero.position.x, hero.position.z)
	var way := step
	if Walk.standable(at + step, open):
		at += step
	else:
		for far in [1.4, 3.0]:
			var goal := Walk.nearest(at + step.normalized() * far, open)
			if (goal - at).dot(step.normalized()) > 0.35:   # bên kia vật cản có chỗ đứng
				var route := Walk.path(at, goal, open)
				if not route.is_empty():
					way = route[0] - at
					at = at.move_toward(route[0], step.length())
				break
	hero.position = Vector3(at.x, hero.position.y, at.y)
	hero.rotation.y = lerp_angle(hero.rotation.y, atan2(way.x, way.y), minf(1.0, dt * 12.0))
	_homing = at.x < Walk.EXIT - 0.25   # đi ngược về quán
	if _homing:
		hero.set_meta("route", [])


# ---------- camera ----------

## Đi theo người; ghé sạp thì canh giữa sạp. Chừa chỗ cho tờ giấy bên trái.
func _follow(dt: float) -> void:
	_soft = maxf(0.0, _soft - dt)
	var slow := smoothstep(0.0, 1.0, _soft)   # mới qua chợ: lướt chậm cho dễ nhìn
	if not _aim.is_empty():
		var k := 1.0 - exp(-dt * lerpf(5.0, 2.6, slow))
		host.cam_yaw = lerpf(host.cam_yaw, _aim[0], k)
		host.cam_elev = lerpf(host.cam_elev, _aim[1], k)
		host.cam_dist = lerpf(host.cam_dist, _aim[2], k)
		if absf(host.cam_yaw - _aim[0]) + absf(host.cam_elev - _aim[1]) + absf(host.cam_dist - _aim[2]) < 0.02:
			_aim.clear()
	var look := Vector3(hero.position.x, 0.45, hero.position.z - 0.55)
	var running := _steer or _keys() != Vector2.ZERO   # đang giữ tay, giữ phím, đẩy cần
	var pace := Vector3(hero.position.x - _was_at.x, 0, hero.position.z - _was_at.z) / maxf(dt, 0.001)
	_was_at = hero.position
	_run = _run.lerp(pace.limit_length(6.0) if running and not _coming else Vector3.ZERO, 1.0 - exp(-dt * 6.0))
	if here != "" and not running:
		var s: Vector3 = PLACES[here].at
		look = Vector3(lerpf(s.x, hero.position.x, 0.22), 0.45, s.z + 0.10)
	look += _run * 0.5   # đón đầu: bù chỗ lò xo bám trễ, thấy trước chỗ sắp tới
	var yaw := deg_to_rad(host.cam_yaw)
	var span := _span(host.cam_dist)
	var wide := smoothstep(6.5, 11.0, host.cam_dist)   # càng lùi xa càng canh theo cả dãy chợ thay vì theo người
	if wide > 0.0:
		var half: float = span * (1.0 - ui.left_share()) / 2.0
		var x0: float = WIDE.x + half
		var x1: float = WIDE.y - half
		var mid := Vector3(clampf(look.x, x0, x1) if x0 < x1 else (x0 + x1) / 2.0, 0.45, 3.0)
		look = look.lerp(mid, wide)
	look -= Vector3(cos(yaw), 0, -sin(yaw)) * span * ui.left_share() / 2.0
	# lò xo tắt dần: đi êm, không giật lúc bắt đầu và lúc dừng
	var w := 2.0 / lerpf(0.34, 0.75, slow)
	var x := w * dt
	var fade := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var gap: Vector3 = host.cam_target - look
	var pull := (_cam_v + gap * w) * dt
	_cam_v = (_cam_v - pull * w) * fade
	host.cam_target = look + (gap + pull) * fade
	host._update_camera()


func _fly_back() -> void:
	var from := [host.cam_target, host.cam_yaw, host.cam_elev, host.cam_dist]
	var to := _was_cam
	create_tween().tween_method(func(k: float):
		host.cam_target = (from[0] as Vector3).lerp(to[0], k)
		host.cam_yaw = lerpf(from[1], to[1], k)
		host.cam_elev = lerpf(from[2], to[2], k)
		host.cam_dist = lerpf(from[3], to[3], k)
		host._update_camera(), 0.0, 1.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


# ---------- người mua, giỏ ----------

func _make_hero() -> void:
	hero = Npc.new()
	add_child(hero)
	hero.call("setup_person", host.hero)
	hero.set("carrying", true)
	basket = Node3D.new()
	basket.position = Vector3(0, 0.30, 0.34)
	basket.rotation.y = PI / 2.0
	hero.add_child(basket)
	basket.add_child(Stalls.build("gio"))
	goods.clear()
	for id in ["bum", "ba", "hai"]:
		goods[id] = Stalls.build("gio_" + id)
		goods[id].visible = false
		basket.add_child(goods[id])


## Vừa mua: đồ vào giỏ, người bán nhún mừng.
func bought(vendors: Array) -> void:
	for v in vendors:
		if goods.has(v):
			goods[v].visible = true
	cheer("hai" if here == SHOP else here)


func cheer(id: String) -> void:
	_hop[id] = 0.57


## Giữa mặt người bán (để treo bong bóng lời).
func face_of(id: String) -> Vector3:
	var n: Node3D = stalls[id].keeper
	var skel: Skeleton3D = n.get("skel")
	var bone: Dictionary = n.get("bone")
	return skel.global_transform * skel.get_bone_global_pose(bone["Head"]).origin + Vector3(0, 0.20, 0)


## Đã tới chỗ, hoặc còn vài bước nữa là tới.
func is_near() -> bool:
	if here == SHOP and stalls.hai.keeper.position.distance_to(PLACES[SHOP].at + PLACES[SHOP].keeper) > 0.5:   # bà Hai còn đang đi từ chợ về
		return false
	return _left() < 0.9


## Chỗ miệng giỏ (để hình món đồ bay vào).
func basket_at() -> Vector3:
	return basket.global_position + Vector3(0, 0.2, 0)


## Chỗ của một loại hàng ở sạp đang đứng.
func spot(item: String) -> Vector3:
	var s: Array = Stalls.SPOTS[here][item]
	return PLACES[here].at + s[0]


# ---------- chạm ----------

func _make_mark() -> void:
	var k := Kit.new()
	k.lathe([Vector2(0.27, 0.0), Vector2(0.20, 0.0)], [Color.WHITE], 24)
	k.lathe([Vector2(0.07, 0.0), Vector2(0.0, 0.0)], [Color.WHITE], 12)
	_mark = MeshInstance3D.new()
	_mark.mesh = k.build()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(1.0, 0.97, 0.86)
	_mark.material_override = m
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark.visible = false
	add_child(_mark)


func _unhandled_key_input(event: InputEvent) -> void:   # Esc, nút lùi trên Android
	if on and event.is_action_pressed("ui_cancel"):
		leave()


## greybox đưa mọi sự kiện chạm / chuột qua đây trước. Trả true = đã dùng để đi bộ, đừng xoay camera.
func input(event: InputEvent) -> bool:
	var press: bool = event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)
	if press and event.pressed:
		_down = not ui.stick.held and (event is InputEventMouseButton or host.touches.is_empty())   # ngón thứ hai là đang phóng to; tay kia giữ cần thì ngón này chỉ để xoay
		_steer = _steer and _down
		_by_touch = event is InputEventScreenTouch
		_held = 0.0
		_again = 0.0
		_press = event.position
		_finger = event.position
	elif press:
		_down = false
		if _steer:
			_steer = false
			_arrive(Walk.zone(Vector2(hero.position.x, hero.position.z), is_open()))
			hero.set_meta("route", [])
			host.mouse_left = false
			host.touches.clear()
			return true
	elif event is InputEventMouseMotion or event is InputEventScreenDrag:
		if _by_touch == (event is InputEventMouseMotion):   # máy có cả cảm ứng lẫn chuột: chỉ nghe thứ đang nhấn
			return false
		_finger = event.position
		if _steer:
			return true
		if _finger.distance_to(_press) > host.DRAG_PX and (_down or event is InputEventScreenDrag or host.mouse_left):   # kéo = xoay góc nhìn
			_down = false
			_aim.clear()
	elif event is InputEventMouseButton:   # lăn chuột = phóng to
		_aim.clear()
	return false


## Chạm một cái (không kéo): rổ hàng = mua, sạp = ghé, đất = đi tới đó.
func tap(pos: Vector2) -> void:
	var cam: Camera3D = host.camera
	if here != "" and not is_far():
		for item in Stalls.SPOTS[here]:
			if cam.unproject_position(spot(item) + Vector3(0, 0.06, 0)).distance_to(pos) < 46.0:
				ui.buy_item(item)
				return
	var from := cam.project_ray_origin(pos)
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + cam.project_ray_normal(pos) * 60.0, 1))
	if not hit.is_empty() and hit.collider.get_meta("pick", {}).get("type", "") == "market":
		var id: String = hit.collider.get_meta("pick").id
		if id == here and not is_far():
			ui.chat()
		else:
			go(id)
		return
	var p := _ground(pos)
	walk_to(p)
	if p.x > Works.LEFT:
		host._toast("Đoạn này đang đào đường lắp cống, chưa qua được", 3.0)
	var stop: Array = hero.get_meta("route")
	if not stop.is_empty():
		_mark.position = Vector3(stop[-1].x, (Street.ROAD_Y if stop[-1].z > Walk.CURB else 0.0) + 0.09, stop[-1].z)
		_mark_t = 0.0


## Chỗ dưới đất ngay dưới một điểm trên màn hình.
func _ground(pos: Vector2) -> Vector3:
	var cam: Camera3D = host.camera
	var from := cam.project_ray_origin(pos)
	var dir := cam.project_ray_normal(pos)
	if dir.y > -0.03:   # chạm lên trời: đi về hướng đó
		return from + Vector3(dir.x, 0, dir.z).normalized() * 40.0
	var p := from + dir * (from.y / -dir.y)
	if p.z > Walk.CURB:
		p = from + dir * ((from.y - Street.ROAD_Y) / -dir.y)
	return p
