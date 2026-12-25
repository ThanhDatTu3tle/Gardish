extends Control
## Dây phơi phiếu gọi món: mỗi nhóm khách đang ở quán là một phiếu kẹp gỗ. Nhìn một lượt biết bàn nào cần gì, ai sắp bực,
## kể cả khi camera đang nhìn chỗ khác. Chạm phiếu = chạm khách đó (bồi bàn đi làm ngay).

const Kit := preload("res://scripts/ui/kit.gd")
const Customers := preload("res://scripts/sim/customers.gd")

const W := 112.0
const STEP := 122.0
const TOP := 30.0                       ## mép trên của phiếu lúc treo
const ASK := {"queue": "chair", "wait_menu": "menu", "reading": "eyes", "wait_order": "note", "eating": "yum"}
const QUEUE := -1                       ## phiếu chung cho mọi nhóm đang chờ bàn
const TODO := ["wait_menu", "wait_order"]

var host
var tickets := {}                       ## id nhóm khách -> Button
var _time := 0.0
var _sig := ""


func setup(p_host) -> void:
	host = p_host
	mouse_filter = MOUSE_FILTER_IGNORE


func sync(delta: float) -> void:
	_time += delta
	var g = host.game
	var shown: Array = g.state.restaurant.parties.filter(func(p): return p.phase != "walking")
	# khách chờ bàn chưa có việc gì để làm: gộp một phiếu ở cuối dây, ghi số nhóm và người sắp bực nhất
	var line := shown.filter(func(p): return p.phase == "queue")
	shown = shown.filter(func(p): return p.phase != "queue").slice(0, maxi(1, int(size.x / STEP) - mini(1, line.size())))
	if not line.is_empty():
		line.sort_custom(func(a, b): return float(a.patience) / maxf(1.0, float(a.patience_max)) < float(b.patience) / maxf(1.0, float(b.patience_max)))
		var first: Dictionary = line[0].duplicate()
		first.id = QUEUE
		first.groups = line.size()
		shown.append(first)
	var alive := {}
	var x0 := (size.x - shown.size() * STEP + (STEP - W)) / 2.0
	for i in shown.size():
		var p: Dictionary = shown[i]
		alive[p.id] = true
		var b: Button = tickets.get(p.id)
		var goal := Vector2(x0 + i * STEP, TOP + _sag((x0 + i * STEP + W / 2.0) / maxf(1.0, size.x)))
		if b == null:
			b = _pin(p.id)
			b.position = Vector2(goal.x, -170.0)
		b.position = b.position.lerp(goal, 1.0 - exp(-delta * 9.0))
		var info := look(g, p)
		# việc đang chờ thì phiếu đung đưa, khách sắp bực thì rung
		var sway := 0.0
		if info.todo:
			sway = sin(_time * (15.0 if info.mood == "red" else 3.4) + p.id) * (2.4 if info.mood == "red" else 1.8)
		b.rotation_degrees = lerpf(b.rotation_degrees, sway + ((int(p.id) * 37) % 5 - 2) * 0.5, minf(1.0, delta * 10.0))
		var sig := str(info)
		if b.get_meta("sig", "") != sig:
			b.set_meta("sig", sig)
			b.set_meta("info", info)
			b.queue_redraw()
	for id in tickets.keys():
		if not alive.has(id):
			var old: Button = tickets[id]
			tickets.erase(id)
			old.disabled = true
			var t := create_tween().set_parallel()
			t.tween_property(old, "position:y", -190.0, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			t.chain().tween_callback(old.queue_free)
	var sig := "%d|%d" % [shown.size(), int(size.x)]
	if sig != _sig:
		_sig = sig
		queue_redraw()


## Phiếu ghi gì: { icons: [[hình, xong chưa]], more, ratio (phần kiên nhẫn còn), mood, todo (đang cần bồi bàn), quiet, bag }.
static func look(g, p: Dictionary) -> Dictionary:
	var out := {"icons": [], "more": 0, "ratio": snappedf(clampf(float(p.patience) / maxf(1.0, float(p.patience_max)), 0.0, 1.0), 0.02),
		"mood": Customers.mood(g, p), "todo": TODO.has(p.phase), "quiet": ["reading", "eating"].has(p.phase), "bag": bool(p.takeaway), "ready": false}
	if p.phase != "wait_food":
		out.icons.append([ASK.get(p.phase, "yum"), true])
		out.groups = int(p.get("groups", 1))
		return out
	var wait: Array = []
	for o in g.state.restaurant.orders:
		if int(o.party) == int(p.id) and o.state != "served":
			wait.append(["mon_" + str(o.recipe) if Kit.has("mon_" + str(o.recipe)) else "plate", o.state == "ready" or o.state == "carried"])
			out.ready = out.ready or o.state == "ready"
	wait.sort_custom(func(a, b): return a[1] and not b[1])
	out.icons = wait.slice(0, 2)
	out.more = maxi(0, wait.size() - 2)
	out.todo = out.ready
	return out


func _sag(k: float) -> float:
	return 14.0 * (1.0 - pow(2.0 * k - 1.0, 2.0))


func _draw() -> void:
	if tickets.is_empty():
		return
	var pts := PackedVector2Array()
	for i in 25:
		var k := i / 24.0
		pts.append(Vector2(size.x * k, 24.0 + _sag(k)))
	draw_polyline(pts, Kit.LINE, 7.0, true)
	draw_polyline(pts, Kit.WOOD_LIGHT, 3.0, true)
	for x in [2.0, size.x - 2.0]:
		Kit.disc(self, Vector2(x, 24), 8, Kit.LINE)
		Kit.disc(self, Vector2(x, 24), 5, Color("#D9CDB8"))


func _pin(id: int) -> Button:
	var b := Button.new()
	b.focus_mode = FOCUS_NONE
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.size = Vector2(W, 152)
	b.pivot_offset = Vector2(W / 2.0, 0)
	b.pressed.connect(func(): host.ticket_pressed(id))
	b.draw.connect(_draw_ticket.bind(b))
	add_child(b)
	tickets[id] = b
	return b


func _draw_ticket(b: Button) -> void:
	var info: Dictionary = b.get_meta("info")
	Kit.draw(b, "p_ticket", Vector2(W / 2.0, 76))
	var faint := Color(1, 1, 1, 0.55) if info.quiet else Color.WHITE
	var n: int = info.icons.size()
	for i in range(n - 1, -1, -1):
		var one: Array = info.icons[i]
		var dish: bool = one[0].begins_with("mon_")
		var at := Vector2(W / 2.0, 66)
		var tall := 104.0 if dish else 78.0
		if n > 1:
			at = Vector2(W / 2.0 + (i - 0.5) * 22.0, 52 + i * 32)
			tall = 84.0
		Kit.draw(b, one[0], at, tall, faint if one[1] else Color(1, 1, 1, 0.5))
	if info.get("groups", 1) > 1:
		Kit.count(b, Vector2(W - 22, 34), str(info.groups))
	if info.more > 0:
		Kit.text(b, Vector2(W - 24, 44), "+%d" % info.more, 24, Kit.CHILI)
	if info.ready:
		Kit.draw(b, "bell", Vector2(W - 16, 26), 52)
	elif info.bag:
		Kit.draw(b, "bag", Vector2(W - 18, 28), 46)
	if not info.quiet:
		Kit.bar(b, Vector2(14, 118), W - 28, 12, Kit.DARK)
		if info.ratio > 0.0:
			Kit.bar(b, Vector2(14, 118), (W - 28) * info.ratio, 12, Kit.MOOD[info.mood])
	Kit.draw(b, "p_pin", Vector2(W / 2.0, 6))
