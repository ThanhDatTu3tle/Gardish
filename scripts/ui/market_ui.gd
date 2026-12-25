extends Control
## Giao diện đi chợ: tờ "Giấy đi chợ" bên trái (cần mua gì, thiếu bao nhiêu, bán mấy phần), nhãn giá treo trên từng rổ hàng,
## bong bóng lời người bán (speech.gd), thẻ người bán ở dưới (mối quen, Mua đủ theo giấy, Xin bớt), nút Về quán. Bố cục: docs/07-GIAO-DIEN.md mục 2.
## `scene` = scripts/view/market.gd. Mua bán đều qua lệnh market/* của lõi, ở đây chỉ hiện.

const Kit := preload("res://scripts/ui/kit.gd")
const Talk := preload("res://scripts/ui/market_talk.gd")
const Market := preload("res://scripts/sim/market.gd")
const Stalls := preload("res://scripts/view/stalls.gd")
const Speech := preload("res://scripts/ui/speech.gd")
const Stick := preload("res://scripts/ui/stick.gd")
const Prefs := preload("res://scripts/ui/prefs.gd")

const PAPER_W := 452.0
const EDGE := 22.0

var scene: Node3D
var host
var portions := 30             ## số phần món dự kiến bán hôm nay
var zoom := 1.0
var paper: PanelContainer
var card: PanelContainer
var home: Button
var tags := {}                 ## hàng -> Button
var talk: Control              ## bong bóng lời người bán
var stick: Control             ## cần joystick, chỉ hiện trên điện thoại
var _line := ""                ## câu sắp nói: chờ người chơi tới gần mới mở miệng
var _visits := 0               ## ghé sạp mấy lượt rồi, để câu chào đỡ lặp
var flying: Array = []         ## món đang bay vào giỏ: [hình, từ, t, trễ]
var fx: Control
var _sig := ""
var _time := 0.0


func setup(p_scene: Node3D) -> void:
	scene = p_scene
	host = scene.host
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = Kit.theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = false
	fx = Control.new()
	fx.mouse_filter = MOUSE_FILTER_IGNORE
	fx.draw.connect(_draw_fx)
	talk = Speech.new()
	add_child(talk)
	stick = Stick.new()
	add_child(stick)
	stick.visible = Prefs.phone()
	get_viewport().size_changed.connect(func():
		if visible:
			_fit())


func begin() -> void:
	var g = host.game
	portions = Market.affordable(g, Market.suggested(g))
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.3).set_delay(0.35)
	_sig = ""
	flying.clear()
	_line = ""
	talk.hush()
	_fit()


func end() -> void:
	visible = false
	stick.release()
	talk.hush()
	for c in get_children():
		if not _stays(c):
			c.queue_free()
	tags.clear()
	paper = null
	card = null


func _fit() -> void:
	zoom = clampf(host.hud.zoom * 1.2, 0.8, 1.0)
	scale = Vector2(zoom, zoom)
	size = get_viewport_rect().size / zoom
	stick.position = Vector2(EDGE * 0.5 + _safe().x, size.y - Stick.ZONE.y - _safe().w)
	_sig = ""


## Lề tránh tai thỏ (trái, trên, phải, dưới), theo đơn vị của giao diện này.
func _safe() -> Vector4:
	return host.hud.safe * host.hud.zoom / zoom


## Tờ giấy chiếm bao nhiêu phần bề ngang màn hình (camera dời sang để sạp nằm giữa phần còn lại).
func left_share() -> float:
	return (_safe().x + EDGE + PAPER_W) / maxf(1.0, size.x)


# ---------- dữ liệu ----------

func _shop() -> bool:
	return scene.here == scene.SHOP


## Sạp kế tiếp còn thiếu đồ theo giấy, tính từ sau `from`; "" = đủ hết rồi.
func next_vendor(from: String) -> String:
	var g = host.game
	var list: Array = Market.vendors(g).filter(func(v): return scene.KEEPERS.has(v))
	var start := list.find(from) + 1
	for i in list.size():
		var v: String = list[(start + i) % list.size()]
		if v != from and not Market.missing(g, portions, v).is_empty():
			return v
	return ""


func _keeper() -> String:
	return "hai" if _shop() else scene.here


func _name(item: String) -> String:
	return tr(host.content.items[item].name)


func _low(item: String) -> String:
	var s := _name(item)
	return s.left(1).to_lower() + s.substr(1)


# ---------- tới sạp, mua ----------

func arrived(id: String) -> void:
	var g = host.game
	talk.hush()
	_visits += 1
	var turn: int = g.state.day + _visits
	if id == "":
		_line = ""
	elif id == scene.SHOP:
		_line = Talk.pick(Talk.SHOP, turn)
	else:
		var peak: String = g.state.market.peak
		var tip := Market.tip(g, id)
		_line = Talk.hello(id, Market.hearts(g, id), Talk.cap(_low(peak)) if peak != "" and Market.vendor_of(g, peak) == id else "", _low(tip) if tip != "" else "", turn)
	_sig = ""


## Chạm vào sạp mà không trúng món nào: người bán nói một câu.
func chat() -> void:
	var g = host.game
	scene.cheer(_keeper())
	_line = Talk.pick(Talk.SHOP if _shop() else Talk.LINES[scene.here].hello + Talk.LINES[scene.here].friend.slice(0, 1 if Market.hearts(g, scene.here) >= 2 else 0), g.state.day + randi() % 7)


## Chạm một rổ: mua thêm vài phần (tiền không đủ thì mua được bao nhiêu lấy bấy nhiêu).
func buy_item(item: String) -> void:
	var g = host.game
	var qty := int(Market.rules(g).tap_qty)
	while qty > 1 and Market.total(g, {item: qty}) > int(g.state.money):
		qty -= 1
	_done(g.dispatch({"type": "market/buy", "item": item, "qty": qty}), false)


func buy_list() -> void:
	_done(host.game.dispatch({"type": "market/list", "vendor": scene.here, "portions": portions}), true)


func _done(r: Dictionary, whole: bool) -> void:
	var g = host.game
	var l: Dictionary = Talk.LINES[_keeper()]
	if not r.ok:
		if r.reason == "money.not_enough":
			_line = l.broke
		else:
			host._toast(Talk.cap(tr(r.reason)))
		_sig = ""
		return
	var vendors := {}
	var n := 0
	for item in r.items:
		vendors[Market.vendor_of(g, item)] = true
		if tags.has(item):
			for i in (3 if whole else 2):
				flying.append(["it_" + item, tags[item].position + tags[item].size / 2.0, 0.0, 0.07 * n])
				n += 1
	scene.bought(vendors.keys())
	_line = Talk.pick(l.thanks, g.state.day + g.state.market.today.get(_keeper(), 0))
	if not r.gift.is_empty():
		var item: String = r.gift.keys()[0]
		_line = l.gift % ("%d phần %s" % [int(r.gift[item]), _low(item)])
	_sig = ""


func haggle() -> void:
	var r: Dictionary = host.game.dispatch({"type": "market/haggle", "vendor": scene.here})
	if r.ok:
		scene.cheer(scene.here)
		_line = Talk.LINES[scene.here]["won" if r.won else "lost"]
	_sig = ""


func errand() -> void:
	var r: Dictionary = host.game.dispatch({"type": "market/errand", "portions": portions})
	if not r.ok:
		host._toast(Talk.cap(tr(r.reason)))
		return
	host._toast(Talk.ERRAND, 3.2)
	scene.leave()


func _set_portions(by: int) -> void:
	var step := int(Market.rules(host.game).portion_step)
	portions = clampi(portions + by * step, step, 600)
	_sig = ""


# ---------- mỗi khung hình ----------

func sync(delta: float) -> void:
	_time += delta
	var g = host.game
	var sig := "%s|%d|%d|%s|%s|%s" % [scene.here, portions, g.state.money, g.state.market.haggle, g.state.market.bought, g.state.inventory]
	if sig != _sig:
		_sig = sig
		_build()
	_place_tags()
	_speak(delta)
	for f in flying:
		f[2] += delta
	flying = flying.filter(func(f): return f[2] < f[3] + 0.6)
	fx.queue_redraw()


## Người bán nói: chờ người chơi tới gần mới mở miệng, bong bóng bám theo cái đầu.
func _speak(delta: float) -> void:
	if _line != "" and scene.here != "" and scene.is_near():
		talk.say(_line)
		_line = ""
	if talk.time < 0.0 or scene.here == "":
		return
	var cam: Camera3D = host.camera
	var head: Vector3 = scene.face_of(_keeper())
	var at: Vector2 = cam.unproject_position(head) / zoom
	var r: float = (cam.unproject_position(head + cam.global_transform.basis.x * 0.27) / zoom).distance_to(at)
	var s := _safe()
	var room := Rect2(EDGE * 2.0 + s.x + PAPER_W, EDGE + s.y, 0, 0)
	room.end = Vector2(size.x - EDGE - s.z, (card.position.y if card != null else size.y) - 10.0)
	if at.y - r * 0.5 - 130.0 < home.position.y + home.size.y:   # ngang nút Về quán thì chừa nút ra
		room.end.x = home.position.x - 12.0
	talk.sync(delta, at, r, clampf(7.5 / cam.global_position.distance_to(head), 0.82, 1.0), room)


func _build() -> void:
	for c in get_children():
		if not _stays(c):
			c.queue_free()
	_build_tags()
	_build_paper()
	if scene.here != "":
		_build_card()
	else:
		_build_tip()
	var s := _safe()
	home = Kit.button(self, "Về quán", "plain", scene.leave, "undo", 32)
	home.size = Vector2(250, 100)
	home.position = Vector2(size.x - EDGE - s.z - home.size.x, EDGE + s.y)
	if fx.get_parent() == null:
		add_child(fx)
	move_child(stick, -1)
	move_child(talk, -1)
	move_child(fx, -1)


## Những thứ giữ nguyên khi dựng lại giao diện.
func _stays(c: Node) -> bool:
	return c == fx or c == talk or c == stick


# ---------- Giấy đi chợ ----------

## short = bản gọn: chỉ mở phần của sạp đang ghé (hoặc sạp kế tiếp còn thiếu đồ), hai sạp kia một dòng. Dùng khi giấy dài quá chỗ trống.
func _build_paper(short := false) -> void:
	var g = host.game
	var s := _safe()
	paper = PanelContainer.new()
	paper.add_theme_stylebox_override("panel", Kit.paper(Vector4(28, 18, 28, 30)))
	add_child(paper)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	paper.add_child(col)
	Kit.label(col, "Giấy đi chợ", 37, Kit.LINE, 700)
	var row := HBoxContainer.new()   # bán mấy phần: bấm trừ, cộng
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	_step(row, "−", _set_portions.bind(-1))
	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", -8)
	mid.size_flags_horizontal = SIZE_EXPAND_FILL
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(mid)
	Kit.label(mid, "Bán %d phần" % portions, 32, Kit.INK, 700).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sold := int(g.state.market.sold)
	Kit.label(mid, "Hôm qua bán %d" % sold if sold > 0 else "Ngày đầu, bán thử", 21, Kit.MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_step(row, "+", _set_portions.bind(1))
	Kit.gap(col, Vector2(0, 6))
	var rows := {}
	for r in Market.plan(g, portions):
		rows.get_or_add(r.vendor if Market.is_open(g) else "", []).append(r)
	if Market.is_open(g):   # sạp nào cũng ghi, không cần gì vẫn ghé được
		var open: String = scene.here if scene.KEEPERS.has(scene.here) else next_vendor("")
		for v in Market.vendors(g):
			if short and v != open:
				var left: int = rows.get(v, []).filter(func(r): return r.short > 0).size()
				_group(col, v, "thiếu %d món" % left if left > 0 else "đủ rồi")
				continue
			_group(col, v)
			if rows.has(v):
				_rows(col, rows[v])
			else:
				Kit.label(col, "hôm nay không cần gì", 23, Kit.MUTED)
	else:
		_rows(col, rows.get("", []))
	if Market.is_open(g):
		Kit.gap(col, Vector2(0, 8))
		var need := Market.missing(g, portions)
		var cost := Market.total(g, need, true)
		var b := Kit.button(col, "Nhờ mua giùm  %s" % Kit.number(cost) if cost > 0 else "Đủ đồ rồi", "wood", errand, "coin" if cost > 0 else "check", 27)
		b.disabled = cost == 0 or cost > int(g.state.money)
		b.custom_minimum_size.y = 92
	paper.custom_minimum_size.x = PAPER_W
	paper.reset_size()
	var top: float = (host.hud.purse.position.y + host.hud.purse.size.y) * host.hud.zoom / zoom + 4.0
	paper.position = Vector2(EDGE + s.x, top)
	var room: float = size.y - top - EDGE * 0.6 - s.w
	if stick.visible:   # chừa góc dưới bên trái cho cần joystick
		room = stick.position.y - top - 4.0
	if paper.size.y > room and not short and Market.is_open(g):
		paper.free()
		_build_paper(true)
		return
	if paper.size.y > room:   # vẫn dài (học hết món): thu nhỏ vừa đủ
		paper.scale = Vector2.ONE * (room / paper.size.y)


func _rows(col: Node, list: Array) -> void:
	var g = host.game
	for r in list:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		col.add_child(line)
		var done: bool = r.short == 0
		Kit.picture(line, "it_" + r.item, 36).custom_minimum_size.x = 42
		var l := Kit.label(line, _name(r.item), 26, Kit.MUTED if done else Kit.INK)
		l.size_flags_horizontal = SIZE_EXPAND_FILL
		l.clip_text = true
		if r.item == g.state.market.peak and Market.is_open(g):
			Kit.label(line, "rộ", 22, Kit.LEAF, 700)
		Kit.label(line, "%d/%d" % [mini(r.have, r.need), r.need], 26, Kit.LEAF if done else Kit.INK, 700)
		if done:
			Kit.picture(line, "check", 32).custom_minimum_size.x = 34
		else:
			Kit.gap(line, Vector2(34, 32))


func _step(row: Node, sign_text: String, cb: Callable) -> void:
	var b := Kit.button(row, "", "gold", cb)
	b.custom_minimum_size = Vector2(92, 88)
	b.draw.connect(func():   # dấu cộng trừ vẽ tay cho đều nét
		var c := b.size / 2.0 + Vector2(0, -3.0 + (5.0 if b.button_pressed else 0.0))
		Kit.bar(b, c - Vector2(17, 0), 34, 9, Kit.INK)
		if sign_text == "+":
			Kit.disc(b, c, 4.5, Kit.INK)
			b.draw_rect(Rect2(c.x - 4.5, c.y - 15, 9, 30), Kit.INK))


## Tên người bán trong giấy: chạm để qua sạp đó.
func _group(col: Node, vendor: String, note := "") -> void:
	var b := Button.new()
	b.focus_mode = FOCUS_NONE
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var now: bool = vendor == scene.here
	b.text = tr(host.content.market.vendors.filter(func(v): return v.id == vendor)[0].name)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", Kit.bold())
	b.add_theme_font_size_override("font_size", 26)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Kit.CHILI if now else Kit.JADE)
	b.custom_minimum_size.y = 40
	b.pressed.connect(func(): scene.go(vendor))
	b.draw.connect(func():
		var w := Kit.width(b.text, 26)
		if note != "":
			Kit.text(b, Vector2(b.size.x, 28), note, 23, Kit.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
		if now:
			Kit.bar(b, Vector2(0, b.size.y - 3), w, 5, Color(Kit.CHILI, 0.55))
		else:
			b.draw_polyline([Vector2(w + 12, b.size.y / 2.0 - 7), Vector2(w + 20, b.size.y / 2.0), Vector2(w + 12, b.size.y / 2.0 + 7)], Kit.JADE, 4.0, true))
	col.add_child(b)


# ---------- nhãn giá ----------

func _build_tags() -> void:
	var g = host.game
	tags.clear()
	if scene.here == "":
		return
	var need := {}
	for r in Market.plan(g, portions):
		need[r.item] = r.short
	var qty := int(Market.rules(g).tap_qty)
	for item in Stalls.SPOTS[scene.here]:
		if not Market.on_sale(g, item):
			continue
		var b := Button.new()
		b.focus_mode = FOCUS_NONE
		b.custom_minimum_size = Vector2(128, 76)
		b.add_theme_stylebox_override("normal", Kit.lift(Kit.LIGHT, Kit.LINE, 18, 6.0, Vector4.ZERO))
		b.add_theme_stylebox_override("hover", Kit.lift(Kit.LIGHT, Kit.LINE, 18, 6.0, Vector4.ZERO))
		b.add_theme_stylebox_override("pressed", Kit.lift(Kit.DARK, Kit.LINE, 18, 6.0, Vector4.ZERO, 5.0))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.pressed.connect(buy_item.bind(item))
		var price := Market.total(g, {item: qty})
		var trend := Market.trend(g, item)
		var peak: bool = item == g.state.market.peak and Market.is_open(g)
		b.draw.connect(func():
			var y := 5.0 if b.button_pressed else 0.0
			Kit.draw(b, "it_" + item, Vector2(32, 35 + y), 48)
			Kit.text(b, Vector2(88, 37 + y), Kit.number(price), 31, Kit.LEAF if trend < 0 else (Kit.BRICK if trend > 0 else Kit.INK))
			Kit.text(b, Vector2(88, 59 + y), "%d phần" % qty, 18, Kit.MUTED)
			if peak:   # con dấu "RỘ" ở góc
				Kit.disc(b, Vector2(127, -3), 25, Kit.LIGHT)
				Kit.disc(b, Vector2(127, -3), 22, Kit.LEAF)
				Kit.text(b, Vector2(127, 4), "RỘ", 20, Kit.LIGHT))
		add_child(b)
		b.size = b.custom_minimum_size
		if int(need.get(item, 0)) == 0:   # đủ rồi, hoặc quán chưa dùng tới
			b.modulate = Color(1, 1, 1, 0.80)
		tags[item] = b


## Nhãn nằm ngay trước rổ hàng, hoặc chỗ ghi riêng trong Stalls.TAGS.
func _place_tags() -> void:
	var cam: Camera3D = host.camera
	for item in tags:
		var s: Array = Stalls.SPOTS[scene.here][item]
		var drop: Vector3 = Stalls.TAGS.get(scene.here + "/" + item, Vector3(0, 0.08, float(s[1]) + 0.02))
		var at: Vector2 = cam.unproject_position(scene.spot(item) + drop) / zoom
		var b: Button = tags[item]
		var k := clampf(5.6 / cam.global_position.distance_to(scene.spot(item)), 0.5, 1.08)   # nhìn xa thì nhãn nhỏ lại, khỏi đè nhau
		b.scale = Vector2(k, k)
		b.position = at - Vector2(b.size.x / 2.0, 22.0) * k
		b.visible = not scene.is_far()   # nhìn bao quát thì nhãn chỉ rối, lại gần mới hiện


# ---------- thẻ người bán ----------

## Đang đi giữa chừng, chưa ghé sạp nào: miếng giấy nhỏ chỉ cách đi, kèm nút tới sạp đầu tiên còn thiếu đồ.
func _build_tip() -> void:
	var s := _safe()
	card = PanelContainer.new()
	card.add_theme_stylebox_override("panel", Kit.paper(Vector4(30, 14, 30, 22)))
	card.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)
	Kit.picture(row, "walk", 54)
	var first := "Chạm sạp nào để lại gần sạp đó." if scene.is_open() else "Chạm kệ hàng để ghé Tạp hóa."
	Kit.label(row, first + ("\nĐẩy cần bên trái hoặc chạm xuống đất để đi." if stick.visible else "\nChạm, giữ chuột hoặc bấm WASD để đi."), 25).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var next := next_vendor("") if scene.is_open() else ""
	if next != "":
		var b := Kit.button(row, "Qua sạp\n%s" % tr(host.content.market.vendors.filter(func(d): return d.id == next)[0].name), "main", func(): scene.go(next), "walk", 31)
		b.add_theme_constant_override("line_spacing", -8)
		b.custom_minimum_size = Vector2(300, 112)
	card.reset_size()
	var left := EDGE + s.x + PAPER_W
	card.position = Vector2(left + (size.x - s.z - left - card.size.x) / 2.0, size.y - card.size.y - EDGE * 0.6 - s.w)


func _build_card() -> void:
	var g = host.game
	var s := _safe()
	card = PanelContainer.new()
	card.add_theme_stylebox_override("panel", Kit.paper(Vector4(30, 18, 26, 26)))
	add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	card.add_child(row)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 0)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(info)
	var v := _keeper()
	Kit.label(info, tr("market.shop") if _shop() else tr(host.content.market.vendors.filter(func(d): return d.id == v)[0].name), 33, Kit.LINE, 700)
	var hearts := HBoxContainer.new()
	hearts.add_theme_constant_override("separation", 2)
	info.add_child(hearts)
	for i in Market.rules(g).hearts.size():
		var h := Kit.picture(hearts, "heart", 34)
		h.modulate = Color.WHITE if i < Market.hearts(g, v) else Color(0.50, 0.40, 0.33, 0.28)
	# nút chính: mua đủ, qua sạp kế, hoặc về quán
	var need := Market.missing(g, portions, "" if _shop() else scene.here)
	var cost := Market.total(g, need)
	var b: Button
	if not need.is_empty():
		var poor: bool = cost > int(g.state.money)
		b = Kit.button(row, "Thiếu tiền\ncần %s" % Kit.number(cost) if poor else "Mua đủ theo giấy\n%s xu" % Kit.number(cost), "main", buy_list, "", 31)
		b.disabled = poor
	else:
		var next := "" if _shop() else next_vendor(scene.here)
		if next != "":
			b = Kit.button(row, "Qua sạp\n%s" % tr(host.content.market.vendors.filter(func(d): return d.id == next)[0].name), "main", func(): scene.go(next), "walk", 31)
		else:
			b = Kit.button(row, "Đủ đồ rồi\nvề quán", "good", scene.leave, "check", 31)
	b.add_theme_constant_override("line_spacing", -8)
	b.custom_minimum_size = Vector2(344, 118)
	if not _shop():
		var asked: String = g.state.market.haggle.get(v, "")
		var h := Kit.button(row, "Xin bớt" if asked == "" else ("Đã bớt\n%d%%" % roundi(float(Market.rules(g).haggle.off) * 100.0) if asked == "won" else "Mai xin\nlại"), "plain", haggle, "", 29)
		h.add_theme_constant_override("line_spacing", -8)
		h.custom_minimum_size = Vector2(150, 118)
		h.disabled = asked != ""
	card.reset_size()
	var left := EDGE + s.x + PAPER_W
	card.position = Vector2(left + (size.x - s.z - left - card.size.x) / 2.0, size.y - card.size.y - EDGE * 0.6 - s.w)


# ---------- món bay vào giỏ ----------

func _draw_fx() -> void:
	if scene.hero == null:
		return
	var to: Vector2 = host.camera.unproject_position(scene.basket_at()) / zoom
	for f in flying:
		var k := clampf((f[2] - f[3]) / 0.6, 0.0, 1.0)
		if k <= 0.0:
			continue
		var e := k * k * (3.0 - 2.0 * k)
		var mid: Vector2 = (f[1] + to) / 2.0 + Vector2(0, -190)
		var at: Vector2 = (f[1] as Vector2).lerp(mid, e).lerp(mid.lerp(to, e), e)
		Kit.draw(fx, f[0], at, lerpf(62.0, 40.0, e))
