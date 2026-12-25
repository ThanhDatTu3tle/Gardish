extends Control
## Bong bóng trên đầu khách, thẻ tên, vòng nấu của bếp, chuông ở bàn ra món, xu bay về ví: vẽ 2D đè lên cảnh, nằm dưới HUD.
## Vị trí lấy từ các node 3D của greybox.gd mỗi khung hình. Không nhận chạm trực tiếp: greybox hỏi hit() trước khi dò vật 3D.

const Kit := preload("res://scripts/ui/kit.gd")
const Rail := preload("res://scripts/ui/ticket_rail.gd")
const Service := preload("res://scripts/sim/service.gd")
const Crew := preload("res://scripts/sim/crew.gd")

var host
var spots := {}                         ## id nhóm khách -> [tâm bong bóng, bán kính] trên màn hình
var focus_id := -1                      ## nhóm đang được chỉ (bấm giấy nhắc việc): bong bóng nhảy mạnh
var focus_left := 0.0
var coins: Array = []                   ## xu đang bay: [từ, tới, t, trễ]
var _time := 0.0


func setup(p_host) -> void:
	host = p_host
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func sync(delta: float) -> void:
	_time += delta
	focus_left = maxf(0.0, focus_left - delta)
	for c in coins:
		c[2] += delta
	coins = coins.filter(func(c): return c[2] < c[3] + 0.62)
	queue_redraw()


func hit(at: Vector2) -> int:
	for id in spots:
		if at.distance_to(spots[id][0]) < spots[id][1]:
			return id
	return -1


func fly_coins(world: Vector3, amount: int, to: Vector2) -> void:
	if host.camera.is_position_behind(world):
		return
	var from: Vector2 = host.camera.unproject_position(world)
	for i in clampi(amount / 25 + 2, 3, 7):
		coins.append([from + Vector2(randf_range(-26, 26), randf_range(-20, 20)), to, 0.0, i * 0.06])


## Điểm 3D ra màn hình: [vị trí, tỉ lệ]; rỗng nếu ở sau lưng camera.
func _spot(world: Vector3) -> Array:
	var cam: Camera3D = host.camera
	if cam.is_position_behind(world):
		return []
	return [cam.unproject_position(world), clampf(11.5 / cam.global_position.distance_to(world), 0.5, 1.15)]


func _draw() -> void:
	spots.clear()
	if host.game == null:
		return
	_draw_crew()
	_draw_pass()
	var g = host.game
	var jobs: Array = []
	for p in g.state.restaurant.parties:
		if p.phase == "walking" or not host.party_nodes.has(p.id):
			continue
		var s := _spot(host.party_nodes[p.id].get_meta("bubble"))
		if not s.is_empty():
			jobs.append([s[0].y, p, s])
	jobs.sort_custom(func(a, b): return a[0] < b[0])
	for j in jobs:
		_bubble(g, j[1], j[2][0], j[2][1])
	draw_set_transform(Vector2.ZERO)
	for c in coins:
		var k := clampf((c[2] - c[3]) / 0.62, 0.0, 1.0)
		if k <= 0.0:
			continue
		var e := k * k * (3.0 - 2.0 * k)
		var mid: Vector2 = (c[0] + c[1]) / 2.0 + Vector2(-60, -170)
		var at: Vector2 = c[0].lerp(mid, e).lerp(mid.lerp(c[1], e), e)
		Kit.draw(self, "coin", at, lerpf(58.0, 46.0, e))


func _bubble(g, p: Dictionary, at: Vector2, k: float) -> void:
	var info := Rail.look(g, p)
	var small: bool = info.quiet or p.phase == "queue"
	var hop := 0.0
	if focus_left > 0.0 and p.id == focus_id:
		hop = absf(sin(_time * 9.0)) * 26.0
	elif info.todo:
		hop = absf(sin(_time * 3.2 + p.id)) * 7.0
	at.y -= hop
	draw_set_transform(at, 0.0, Vector2(k, k))
	if small:   # đang xem menu, đang ăn, đang chờ bàn: không cần làm gì, bong bóng nhỏ
		Kit.draw(self, "p_bubble_s", Vector2(0, -45), 90, Color(1, 1, 1, 0.92))
		Kit.draw(self, info.icons[0][0], Vector2(0, -54), 50)
		if p.phase == "queue" and info.mood != "green":   # chờ bàn lâu quá thì hiện vòng kiên nhẫn
			draw_arc(Vector2(0, -55), 26, -PI / 2.0, -PI / 2.0 + TAU * info.ratio, 28, Kit.MOOD[info.mood], 6, true)
		return
	var mid := Vector2(0, -80)
	Kit.draw(self, "p_bubble", Vector2(0, -67), 134)
	Kit.draw(self, "p_ring", mid)
	if info.ratio > 0.0:
		draw_arc(mid, 39.5, -PI / 2.0, -PI / 2.0 + TAU * info.ratio, 40, Kit.MOOD[info.mood], 9, true)
	var first: Array = info.icons[0] if not info.icons.is_empty() else ["wait", false]
	var dish: bool = first[0].begins_with("mon_")
	Kit.draw(self, first[0], mid, 84.0 if dish else 58.0, Color.WHITE if first[1] else Color(1, 1, 1, 0.5))
	var more: int = info.more + maxi(0, info.icons.size() - 1)
	if more > 0:
		Kit.disc(self, mid + Vector2(36, 32), 18, Kit.LINE)
		Kit.disc(self, mid + Vector2(36, 32), 15, Kit.LIGHT)
		Kit.text(self, mid + Vector2(36, 40), "+%d" % more, 21)
	if info.ready:
		Kit.draw(self, "bell", mid + Vector2(36, -34), 46)
	elif info.bag:
		Kit.draw(self, "bag", mid + Vector2(36, -34), 42)
	spots[p.id] = [at + mid * k, 56.0 * k]


## Tên bồi bàn; đầu bếp đang nấu thì hiện món với vòng tiến độ.
func _draw_crew() -> void:
	var g = host.game
	for w in g.state.restaurant.workers:
		var node: Node3D = host.worker_nodes.get(str(w.id))
		if node == null:
			continue
		var s := _spot(node.global_position + Vector3(0, 1.52, 0))
		if s.is_empty():
			continue
		var me: bool = str(w.id) == "player"
		var tired: bool = me and not Crew.player_ok(g)
		var words := "Kiệt sức" if tired else ("Bạn" if me else "Phục vụ")
		draw_set_transform(s[0], 0.0, Vector2(s[1], s[1]))
		var wide := Kit.width(words, 25) + 26.0
		var fill := Kit.BRICK if tired else (Kit.TURMERIC if me else Kit.PAPER)
		Kit.disc(self, Vector2(0, -5), 7, Kit.LINE)
		Kit.bar(self, Vector2(-wide / 2.0 - 3, -27), wide + 6, 42, Kit.LINE)
		Kit.bar(self, Vector2(-wide / 2.0, -27), wide, 36, fill)
		Kit.text(self, Vector2(0, -18), words, 25, Kit.LIGHT if tired else Kit.INK)
	for i in host.chef_nodes.size():
		var chef: Node3D = host.chef_nodes[i]
		var id: int = chef.get_meta("chef", -1)
		for o in g.state.restaurant.orders:
			if o.state == "cooking" and int(o.chef) == id:
				var s := _spot(chef.global_position + Vector3(0, 1.95, 0))
				if s.is_empty():
					break
				draw_set_transform(s[0], 0.0, Vector2(s[1], s[1]))
				Kit.draw(self, "p_dial", Vector2.ZERO)
				draw_arc(Vector2.ZERO, 31, -PI / 2.0, -PI / 2.0 + TAU * clampf(float(o.progress), 0.02, 1.0), 32, Kit.CHILI, 8, true)
				var dish := "mon_" + str(o.recipe)
				Kit.draw(self, dish if Kit.has(dish) else "plate", Vector2.ZERO, 64)
				break


## Có món xong nằm chờ: chuông lắc trên bàn ra món kèm số món.
func _draw_pass() -> void:
	var ready: int = host.game.state.restaurant.orders.filter(func(o): return o.state == "ready").size()
	if ready == 0:
		return
	var s := _spot(host.item_nodes.pass.global_position + Vector3(0, 1.05, 0))
	if s.is_empty():
		return
	draw_set_transform(s[0] + Vector2(0, -20), sin(_time * 7.0) * 0.16, Vector2(s[1], s[1]))
	Kit.draw(self, "bell", Vector2.ZERO, 78)
	draw_set_transform(s[0] + Vector2(28, 6) * s[1], 0.0, Vector2(s[1], s[1]))
	Kit.count(self, Vector2.ZERO, str(ready))
