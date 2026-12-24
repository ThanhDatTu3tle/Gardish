## Khách (luật 14b, theo vòng phục vụ của bản cũ): tới → (xếp hàng) → ngồi → chờ menu → xem menu → chờ ghi món
## → chờ món → ăn → trả tiền → về, bàn dơ chờ dọn. Kiên nhẫn là MỘT thanh liền từ lúc ngồi tới lúc có món:
## chỉ tụt khi chờ nhân viên; đang đọc menu thì đứng yên; bếp đang nấu thì tụt chậm (kitchen_drain).
## Hết kiên nhẫn = bỏ về (trừ nặng điểm sao). Bưng món khi thanh xanh / vàng / đỏ quyết định XP và điểm sao.
## state.restaurant.parties = [{ id, size, table, phase, patience, patience_max, timer, orders: [id], takeaway }]
extends RefCounted

const Economy := preload("res://scripts/sim/economy.gd")
const Result := preload("res://scripts/sim/result.gd")
const Inventory := preload("res://scripts/sim/inventory.gd")
const Menu := preload("res://scripts/sim/menu.gd")
const Modifiers := preload("res://scripts/sim/modifiers.gd")
const Floor := preload("res://scripts/sim/floor.gd")
const Kitchen := preload("res://scripts/sim/kitchen.gd")
const Weather := preload("res://scripts/sim/weather.gd")

const WAITING := ["wait_menu", "wait_order", "wait_food"]


static func svc(g) -> Dictionary:
	return g.content.balance.service


static func r(g) -> Dictionary:
	return g.state.restaurant


static func find(g, id: int) -> Dictionary:
	for p in r(g).parties:
		if int(p.id) == id:
			return p
	return {}


## Màu thanh kiên nhẫn: green / yellow / red.
static func mood(g, p: Dictionary) -> String:
	var ratio := float(p.patience) / maxf(1.0, float(p.patience_max))
	var cut: Array = svc(g).mood_cut
	if ratio > float(cut[0]):
		return "green"
	if ratio > float(cut[1]):
		return "yellow"
	return "red"


static func patience_pool(g, size: int, takeaway: bool) -> float:
	var s := svc(g)
	if takeaway:
		return float(s.order_patience) + float(s.serve_patience)
	return float(s.menu_patience) + float(s.order_patience) + float(s.serve_patience) + float(s.patience_per_guest) * (size - 1)


# ---------- đầu ngày / mỗi bước ----------

static func day_start(g) -> void:
	var roll: Array = svc(g).traffic_roll
	r(g).traffic = lerpf(float(roll[0]), float(roll[1]), g.rng.randf())
	r(g).spawn_in = -1.0
	r(g).since_spawn = 0.0
	r(g).stats = {"guests": 0, "served": 0, "walkouts": 0, "dishes": 0, "revenue": 0, "tips": 0}


static func update(g, dt: float) -> void:
	var m := float(g.state.minute)
	var shift := Floor.shift_at(g, m)
	_spawning(g, dt, m)
	var patience_mod := Modifiers.factor(g, "patience")
	for p in r(g).parties.duplicate():
		match p.phase:
			"queue":
				p.patience -= dt / (bench_factor(g, p) * maxf(0.1, patience_mod))
				if not _try_seat(g, p) and p.patience <= 0.0:
					_walkout(g, p)
			"walking":
				# Đang đi vào chỗ ngồi / chỗ đứng: chưa cần phục vụ, chưa mất kiên nhẫn
				p.timer -= dt
				if p.timer <= 0.0:
					p.phase = p.get("next_phase", "wait_menu")
			"reading":
				p.timer -= dt
				if p.timer <= 0.0:
					p.phase = "wait_order"
			"eating":
				p.timer -= dt
				if p.timer <= 0.0:
					_pay_and_leave(g, p)
			_:
				if WAITING.has(p.phase):
					var drain := dt / maxf(0.1, patience_mod)
					if p.phase == "wait_food" and _kitchen_busy_for(g, p):
						drain *= float(svc(g).kitchen_drain)
					p.patience -= drain
					if p.patience <= 0.0:
						_walkout(g, p)
	# Hết ca: khách chưa gọi món được mời về (không phạt); tới giờ dọn quán, người đang ăn trả tiền luôn, người chờ món về.
	if not shift.is_empty() and m >= float(shift.to):
		for p in r(g).parties.duplicate():
			if ["queue", "walking", "wait_menu", "reading", "wait_order"].has(p.phase):
				_leave(g, p, false)
	if shift.is_empty() and not r(g).parties.is_empty():
		for p in r(g).parties.duplicate():
			if p.phase == "eating":
				_pay_and_leave(g, p)
			else:
				_leave(g, p, false)


static func _spawning(g, dt: float, m: float) -> void:
	var rs := r(g)
	if not Floor.accepting(g, m):
		rs.spawn_in = -1.0
		return
	if float(rs.spawn_in) < 0.0:
		rs.spawn_in = float(svc(g).first_guest)
		rs.since_spawn = 0.0
	rs.spawn_in = float(rs.spawn_in) - dt
	rs.since_spawn = float(rs.since_spawn) + dt
	if float(rs.spawn_in) <= 0.0 or float(rs.since_spawn) >= float(svc(g).spawn_max_gap):
		spawn(g)
		var traffic := Modifiers.factor(g, "traffic") * Modifiers.rush(g, m) * float(rs.traffic)
		rs.spawn_in = float(svc(g).spawn_interval) / maxf(0.05, traffic) * lerpf(0.6, 1.4, g.rng.randf())
		rs.since_spawn = 0.0


## Một nhóm khách tới. force = "table" / "takeaway" để test ép kiểu khách (rỗng = ngẫu nhiên theo luật).
static func spawn(g, force: String = "") -> Dictionary:
	var s := svc(g)
	var rs := r(g)
	var ta: Dictionary = s.takeaway
	var takeaway := force == "takeaway"
	if force == "" and g.state.rank <= int(ta.max_rank) and g.rng.chance(float(ta.chance)) and not _stand_taken(g):
		takeaway = true
	# Mưa mà không bàn nào có dù: khách ngồi lại quán không ghé, chỉ còn khách mua mang về
	if force == "" and not takeaway and Weather.needs_umbrella(g) and g.state.umbrellas.open.is_empty():
		return {}
	var p := {"id": rs.next_party, "size": 1, "table": "", "phase": "queue", "patience": float(s.queue_patience),
		"patience_max": float(s.queue_patience), "timer": 0.0, "orders": [], "takeaway": takeaway}
	rs.next_party = int(rs.next_party) + 1
	if takeaway:
		p.table = Floor.TAKEAWAY
		p.phase = "walking"
		p.next_phase = "wait_order"
		p.timer = _walk_time(g, [Floor.table_pos(g, Floor.TAKEAWAY)])
		p.patience_max = patience_pool(g, 1, true)
		p.patience = p.patience_max
	else:
		p.size = _roll_size(g)
		var queued := 0
		for q in rs.parties:
			if q.phase == "queue":
				queued += 1
		if queued >= int(s.max_queue):
			return {}
	rs.parties.append(p)
	rs.stats.guests = int(rs.stats.guests) + int(p.size)
	if not takeaway:
		_try_seat(g, p)
	g.emit_event("party/arrived", {"id": p.id, "size": p.size, "takeaway": takeaway})
	return p


static func _roll_size(g) -> int:
	var weights: Array = svc(g).party_size_weights
	var biggest := 0
	for t in Floor.tables(g):
		if Weather.table_ok(g, t.id):   # đang mưa: nhóm khách không đông hơn bàn có dù
			biggest = maxi(biggest, int(t.seats))
	var total := 0.0
	for i in range(1, mini(weights.size(), biggest + 1)):
		total += float(weights[i])
	var x: float = g.rng.randf() * total
	for i in range(1, mini(weights.size(), biggest + 1)):
		x -= float(weights[i])
		if x < 0.0:
			return i
	return maxi(1, mini(biggest, 2))


static func _stand_taken(g) -> bool:
	for p in r(g).parties:
		if p.table == Floor.TAKEAWAY:
			return true
	return false


## Xếp bàn sạch nhỏ nhất vừa đủ chỗ.
static func _try_seat(g, p: Dictionary) -> bool:
	if p.phase != "queue":
		return false
	var used := {}
	for q in r(g).parties:
		if q.table != "":
			used[q.table] = true
	var best := {}
	for t in Floor.tables(g):
		if used.has(t.id) or r(g).dirty.has(t.id) or int(t.seats) < int(p.size) or not Weather.table_ok(g, t.id):
			continue
		if best.is_empty() or int(t.seats) < int(best.seats):
			best = t
	if best.is_empty():
		return false
	p.table = best.id
	p.phase = "walking"
	p.next_phase = "wait_menu"
	var seats: Array = []
	for i in int(p.size):
		seats.append(Floor.seat_pos(best, i))
	p.timer = _walk_time(g, seats)
	p.patience_max = patience_pool(g, int(p.size), false)
	p.patience = p.patience_max
	return true


## Thời gian để cả nhóm đi từ cửa vào chỗ (người đi xa nhất), theo đường vòng qua bàn ghế.
static func _walk_time(g, spots: Array) -> float:
	var door := Floor.vec(Floor.layout(g).door)
	var longest := 0.0
	for v in spots:
		longest = maxf(longest, Floor.path_length(door, Floor.path(g, door, v)))
	return longest / float(svc(g).get("guest_speed", 1.4))


## Khách chờ bàn: ngồi ghế đá (nếu quán đã mua, còn chỗ) thì kiên nhẫn tụt chậm hơn.
static func bench_factor(g, p: Dictionary) -> float:
	var b: Dictionary = g.content.balance.get("bench", {})
	if int(g.state.get("bench", 0)) <= 0 or b.is_empty():
		return 1.0
	var seated := 0
	for q in r(g).parties:
		if q.phase == "queue":
			if q == p:
				return float(b.patience_mul) if seated + int(p.size) <= int(b.seats) else 1.0
			seated += int(q.size)
	return 1.0


static func buy_bench(g) -> Dictionary:
	var b: Dictionary = g.content.balance.bench
	if int(g.state.get("bench", 0)) >= 1:
		return Result.fail("bench.owned")
	if not Economy.pay(g, int(b.price), "bench"):
		return Result.fail("money.not_enough")
	g.state.bench = 1
	return Result.ok()


static func _kitchen_busy_for(g, p: Dictionary) -> bool:
	var cooking := false
	for o in r(g).orders:
		if int(o.party) == int(p.id):
			if o.state == "ready":
				return false
			if o.state == "cooking" or o.state == "queued":
				cooking = true
	return cooking


# ---------- hành động của nhân viên ----------

static func give_menu(g, p: Dictionary) -> bool:
	if p.phase != "wait_menu":
		return false
	var b: Array = svc(g).browse
	p.phase = "reading"
	p.timer = lerpf(float(b[0]), float(b[1]), g.rng.randf())
	return true


## Ghi món: mỗi khách chọn một món đang bán còn đủ nguyên liệu. Không đủ cho cả bàn = khách bỏ về (hết nguyên liệu).
static func take_order(g, p: Dictionary) -> bool:
	if p.phase != "wait_order":
		return false
	var picks: Array = []
	for i in int(p.size):
		var avail := Menu.available(g)
		if avail.is_empty():
			for rid in picks:
				var ing: Dictionary = Menu.def(g, rid).ingredients
				for item in ing:
					Inventory.add(g, item, int(ing[item]))
			_walkout(g, p, "no_stock")
			return false
		var rid: String = g.rng.pick(avail)
		Inventory.take_all(g, Menu.def(g, rid).ingredients)
		picks.append(rid)
	for rid in picks:
		p.orders.append(Kitchen.add_order(g, int(p.id), rid))
	p.phase = "wait_food"
	return true


## Nhận các món đã bưng tới. Đủ món thì bắt đầu ăn (mang về: gói túi).
static func receive(g, p: Dictionary, order_ids: Array) -> void:
	var colour := mood(g, p)
	for oid in order_ids:
		for o in r(g).orders:
			if int(o.id) == int(oid) and o.state == "carried":
				o.state = "served"
				o.mood = colour
				Economy.on_dish_served(g, colour, Menu.price(g, o.recipe))
				r(g).stats.dishes = int(r(g).stats.dishes) + 1
	for oid in p.orders:
		for o in r(g).orders:
			if int(o.id) == int(oid) and o.state != "served":
				return
	p.phase = "eating"
	if p.takeaway:
		p.timer = float(svc(g).takeaway.pack)
	else:
		var span: Array = svc(g).eat[mini(int(p.size), 6) - 1]
		p.timer = lerpf(float(span[0]), float(span[1]), g.rng.randf())


# ---------- rời quán ----------

static func _pay_and_leave(g, p: Dictionary) -> void:
	var total := 0
	var tip := 0.0
	var s := svc(g)
	for oid in p.orders:
		for o in r(g).orders:
			if int(o.id) == int(oid) and o.state == "served":
				var price := Menu.price(g, o.recipe)
				total += price
				var idx := ["green", "yellow", "red"].find(o.get("mood", "red"))
				tip += price * float(s.tip_rate) * float(s.mood_tip[maxi(0, idx)]) * Modifiers.factor(g, "tip")
	Economy.earn(g, total + int(round(tip)), "sales")
	r(g).stats.revenue = int(r(g).stats.revenue) + total
	r(g).stats.tips = int(r(g).stats.tips) + int(round(tip))
	r(g).stats.served = int(r(g).stats.served) + 1
	_leave(g, p, true)


static func _walkout(g, p: Dictionary, reason: String = "timeout") -> void:
	Economy.on_walkout(g)
	r(g).stats.walkouts = int(r(g).stats.walkouts) + 1
	g.emit_event("party/walkout", {"id": p.id, "reason": reason})
	_leave(g, p, false)


static func _leave(g, p: Dictionary, ate: bool) -> void:
	var rs := r(g)
	rs.orders = rs.orders.filter(func(o): return int(o.party) != int(p.id))
	for w in rs.workers:
		w.carrying = w.carrying.filter(func(oid): return rs.orders.any(func(o): return int(o.id) == int(oid)))
	if ate and p.table != "" and p.table != Floor.TAKEAWAY:
		if not rs.dirty.has(p.table):
			rs.dirty.append(p.table)
	rs.parties.erase(p)
	g.emit_event("party/left", {"id": p.id, "ate": ate})
