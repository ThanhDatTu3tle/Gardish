## Phục vụ: người chơi là bồi bàn (nhận việc qua lệnh, làm lần lượt), nhân viên phục vụ thuê tự nhận việc.
## Ai cũng phải đi tới nơi (đi thẳng, mét / phút game) rồi mới làm: mang menu, ghi món, lấy món ở quầy line (tối đa 2 món),
## bưng món, dọn bàn. state.restaurant.workers = [{ id: "player" | id nhân viên, pos: [x, y], task: {}, queue: [], carrying: [id món], work, umbrella: đang kéo dù }]
extends RefCounted

const Result := preload("res://scripts/sim/result.gd")
const Customers := preload("res://scripts/sim/customers.gd")
const Floor := preload("res://scripts/sim/floor.gd")
const Modifiers := preload("res://scripts/sim/modifiers.gd")
const Staff := preload("res://scripts/sim/staff.gd")
const Crew := preload("res://scripts/sim/crew.gd")
const Weather := preload("res://scripts/sim/weather.gd")

const KINDS := ["menu", "order", "pickup", "serve", "clean", "umbrella"]


static func player(g) -> Dictionary:
	return g.state.restaurant.workers[0]


## Đồng bộ danh sách người phục vụ với nhân sự hiện có (người chơi luôn đứng đầu).
static func sync_workers(g) -> void:
	var rs: Dictionary = g.state.restaurant
	var home := Floor.home_pos(g)
	if rs.workers.is_empty() or str(rs.workers[0].id) != "player":
		rs.workers.insert(0, _new_worker("player", home))
	var want := {}
	for p in g.state.staff:
		if p.role == "helper" and Staff.work_factor(g, p) > 0.0:
			want[int(p.id)] = true
	var keep: Array = [rs.workers[0]]
	for w in rs.workers.slice(1):
		if want.has(int(w.id)):
			keep.append(w)
			want.erase(int(w.id))
	for id in want:
		keep.append(_new_worker(id, home))
	rs.workers = keep


static func _new_worker(id: Variant, pos: Vector2) -> Dictionary:
	return {"id": id, "pos": [pos.x, pos.y], "task": {}, "queue": [], "carrying": [], "work": 0.0, "path": [], "path_to": []}


# ---------- lệnh của người chơi ----------

static func command(g, kind: String, cmd: Dictionary) -> Dictionary:
	if not KINDS.has(kind):
		return Result.fail("cmd.unknown")
	var task := {"kind": kind}
	if kind == "clean":
		var table: String = cmd.get("table", "")
		if not g.state.restaurant.dirty.has(table):
			return Result.fail("service.table_clean")
		task.table = table
	elif kind == "umbrella":
		# Không nói bàn nào = chạm vào góc bừa bộn: mưa thì che bàn cần nhất, tạnh thì cất một cây.
		var mine: Array = ([player(g).task] + player(g).queue).filter(func(t): return t.get("kind", "") == "umbrella" and t.table != Weather.LINE)
		var busy := {}
		for t in mine:
			busy[t.table] = true
		task.open = bool(cmd.get("open", Weather.needs_umbrella(g)))
		task.table = cmd.get("table", "")
		if task.table == "":
			var left: Array = g.state.umbrellas.open.filter(func(id): return not busy.has(id))
			task.table = Weather.next_table(g, busy) if task.open else (left[0] if not left.is_empty() else "")
			if task.table == "":
				return Result.fail("umbrella.all_done")
		if Floor.table_by_id(g, task.table).is_empty():
			return Result.fail("service.no_table")
		if busy.has(task.table):
			return Result.fail("umbrella.queued")
		if task.open:
			if not Weather.needs_umbrella(g):
				return Result.fail("umbrella.no_rain")
			if g.state.umbrellas.open.has(task.table):
				return Result.fail("umbrella.all_done")
			var waiting: int = mine.filter(func(t): return t.open).size() - (1 if player(g).get("umbrella", false) and not player(g).get("line_umbrella", false) else 0)
			if Weather.stored(g) - waiting <= 0:
				return Result.fail("umbrella.none_left")
		elif not g.state.umbrellas.open.has(task.table):
			return Result.fail("umbrella.all_done")
	elif kind != "pickup" or cmd.has("party"):
		var pid := int(cmd.get("party", -1))
		if Customers.find(g, pid).is_empty():
			return Result.fail("service.no_party")
		task.party = pid
	sync_workers(g)
	player(g).queue.append(task)
	return Result.ok()


static func cancel(g) -> Dictionary:
	player(g).queue.clear()
	return Result.ok()


# ---------- mỗi bước ----------

static func update(g, dt: float) -> void:
	sync_workers(g)
	var s: Dictionary = g.content.balance.service
	for w in g.state.restaurant.workers:
		if str(w.id) == "player" and not Crew.player_ok(g):
			continue
		if w.task.is_empty() and w.get("umbrella", false) and not (not w.get("line_umbrella", false) and not w.queue.is_empty() and w.queue[0].kind == "umbrella" and w.queue[0].open):
			w.task = {"kind": "umbrella", "table": "", "open": false}   # đang cầm dù mà hết việc với nó (vd vừa tạnh): đem về cất
		if w.task.is_empty() and str(w.id) == "player" and not w.get("umbrella", false) and _line_umbrella_due(g):
			w.task = {"kind": "umbrella", "table": Weather.LINE, "open": Weather.needs_umbrella(g)}   # người chơi tự lo cây dù của bàn ra món, trước mọi việc khác
		if w.task.is_empty():
			if str(w.id) == "player":
				if not w.queue.is_empty():
					w.task = w.queue.pop_front()
			else:
				w.task = auto_task(g, w)
		if w.task.is_empty():
			continue
		if not _still_valid(g, w):
			w.task = {}
			continue
		var target := _target(g, w)
		var pos := Floor.vec(w.pos)
		# Đi theo đường vòng qua bàn ghế, xe, quầy (Floor.path); tính lại khi đích đổi
		if w.get("path_to", []) != [target.x, target.y]:
			w.path = Floor.path(g, pos, target).map(func(v): return [v.x, v.y])
			w.path_to = [target.x, target.y]
		var step := _speed(g, w) * dt
		while step > 0.0 and not w.path.is_empty():
			var wp := Floor.vec(w.path[0])
			var d := pos.distance_to(wp)
			if d <= step:
				pos = wp
				step -= d
				w.path.pop_front()
			else:
				pos = pos.move_toward(wp, step)
				step = 0.0
		w.pos = [pos.x, pos.y]
		if not w.path.is_empty():
			continue
		if w.task.kind == "clean":
			w.work = float(w.work) + dt
			if float(w.work) < float(s.clean_time):
				continue
			w.work = 0.0
		elif w.task.kind == "umbrella":
			w.work = float(w.work) + dt
			if float(w.work) < float(s.umbrella_time):
				continue
			w.work = 0.0
			if not _handle_umbrella(g, w):
				continue   # mới xong nửa việc: còn kéo dù đi tiếp
		_perform(g, w)
		w.task = {}


static func _speed(g, w: Dictionary) -> float:
	var s: Dictionary = g.content.balance.service
	var v := float(s.player_speed) * Modifiers.factor(g, "waiter_speed")
	if str(w.id) != "player":
		var p := _staff(g, int(w.id))
		v *= float(s.helper_speed_mul) * (Staff.work_factor(g, p) if not p.is_empty() else 1.0)
	return v


static func _staff(g, id: int) -> Dictionary:
	for p in g.state.staff:
		if int(p.id) == id:
			return p
	return {}


static func _target(g, w: Dictionary) -> Vector2:
	var task: Dictionary = w.task
	match task.kind:
		"pickup":
			return Floor.pass_spot(g)
		"umbrella":   # bung: ra góc bừa bộn lấy dù rồi mới tới bàn; cất: tới bàn trước rồi đem về góc
			if bool(task.open) != bool(w.get("umbrella", false)):
				return Floor.umbrella_spot(g)
			return Floor.pass_spot(g) if task.table == Weather.LINE else Floor.service_spot(g, task.table)
		"clean":
			return Floor.service_spot(g, task.table)
	var p := Customers.find(g, int(task.party))
	return Floor.service_spot(g, p.table) if not p.is_empty() else Floor.home_pos(g)


static func _still_valid(g, w: Dictionary) -> bool:
	var t: Dictionary = w.task
	if t.kind == "clean":
		return g.state.restaurant.dirty.has(t.table)
	if t.kind == "umbrella":
		var held: bool = w.get("umbrella", false)
		if t.table == Weather.LINE:
			return held and bool(t.open) == Weather.needs_umbrella(g) or not held and _line_umbrella_due(g) and bool(t.open) == Weather.needs_umbrella(g)
		if t.open:
			return Weather.needs_umbrella(g) and not g.state.umbrellas.open.has(t.table) and (held or Weather.stored(g) > 0)
		return held or g.state.umbrellas.open.has(t.table)
	if t.has("party") and Customers.find(g, int(t.party)).is_empty():
		return false
	return true


## Bàn ra món luôn có sẵn một cây dù (cất ở góc bừa bộn): mưa thì phải ra lấy về bung, tạnh thì đem cất.
static func _line_umbrella_due(g) -> bool:
	return bool(g.state.umbrellas.get("line", false)) != Weather.needs_umbrella(g)


## Một chặng của việc lấy / cất dù. Trả true khi xong cả việc.
static func _handle_umbrella(g, w: Dictionary) -> bool:
	var held: bool = w.get("umbrella", false)
	w.umbrella = not held
	w.line_umbrella = not held and w.task.table == Weather.LINE
	if w.task.open:
		if held:
			Weather.set_open(g, w.task.table, true)
		return held
	if not held:
		Weather.set_open(g, w.task.table, false)
	return held


static func _perform(g, w: Dictionary) -> void:
	var t: Dictionary = w.task
	var rs: Dictionary = g.state.restaurant
	match t.kind:
		"menu":
			Customers.give_menu(g, Customers.find(g, int(t.party)))
		"order":
			if Customers.take_order(g, Customers.find(g, int(t.party))):
				_tire(g, w, "take_order")
		"pickup":
			var room: int = int(g.content.balance.service.carry_max) - int(w.carrying.size())
			var ready: Array = rs.orders.filter(func(o): return o.state == "ready" and (not t.has("party") or int(o.party) == int(t.party)))
			ready.sort_custom(func(a, b): return float(a.get("ready_at", 0.0)) < float(b.get("ready_at", 0.0)))
			for o in ready.slice(0, maxi(0, room)):
				o.state = "carried"
				w.carrying.append(o.id)
		"serve":
			var p := Customers.find(g, int(t.party))
			var mine: Array = w.carrying.filter(func(oid): return rs.orders.any(func(o): return int(o.id) == int(oid) and int(o.party) == int(p.id)))
			if mine.is_empty():
				return
			for oid in mine:
				w.carrying.erase(oid)
			Customers.receive(g, p, mine)
			_tire(g, w, "serve")
		"clean":
			rs.dirty.erase(t.table)


static func _tire(g, w: Dictionary, kind: String) -> void:
	if str(w.id) == "player":
		Crew.tire(g, "player", kind)
	else:
		var p := _staff(g, int(w.id))
		if not p.is_empty():
			Crew.tire(g, p, kind)


# ---------- tự nhận việc (nhân viên thuê, bot) ----------

## Việc nên làm tiếp theo cho người phục vụ `w`: bưng món đang cầm → lấy món ra quầy → ghi món → mang menu → dọn bàn.
## Bỏ qua bàn / khách người khác đang lo.
static func auto_task(g, w: Dictionary) -> Dictionary:
	var rs: Dictionary = g.state.restaurant
	if not w.carrying.is_empty():
		for o in rs.orders:
			if int(o.id) == int(w.carrying[0]):
				return {"kind": "serve", "party": int(o.party)}
	var taken := _claims(g, w)
	# Trời mưa ở hạng lề đường: dựng dù trước (không có dù thì không có khách)
	if Weather.needs_umbrella(g):
		var busy := {}
		var fetching := 0
		for other in rs.workers:
			for t in [other.task] + other.queue:
				if other != w and t.get("kind", "") == "umbrella" and t.open and t.table != Weather.LINE:
					busy[t.table] = true
					fetching += 1
			if other != w and other.get("umbrella", false) and not other.get("line_umbrella", false):
				fetching -= 1
		var bare := Weather.next_table(g, busy)
		if bare != "" and Weather.stored(g) > fetching:
			return {"kind": "umbrella", "table": bare, "open": true}
	var room: int = int(g.content.balance.service.carry_max) - int(w.carrying.size())
	if room > 0:
		var ready: Array = rs.orders.filter(func(o): return o.state == "ready" and not taken.has("p%d" % int(o.party)))
		if not ready.is_empty():
			ready.sort_custom(func(a, b): return float(a.get("ready_at", 0.0)) < float(b.get("ready_at", 0.0)))
			return {"kind": "pickup", "party": int(ready[0].party)}
	for phase in ["wait_order", "wait_menu"]:
		var best: Dictionary = {}
		for p in rs.parties:
			if p.phase == phase and not taken.has("p%d" % int(p.id)):
				if best.is_empty() or float(p.patience) < float(best.patience):
					best = p
		if not best.is_empty():
			return {"kind": "order" if phase == "wait_order" else "menu", "party": int(best.id)}
	for table in rs.dirty:
		if not taken.has("t" + table):
			return {"kind": "clean", "table": table}
	if not Weather.needs_umbrella(g):   # tạnh rồi, hết việc khác thì cất dù
		for table in g.state.umbrellas.open:
			if not taken.has("t" + table):
				return {"kind": "umbrella", "table": table, "open": false}
	return {}


static func _claims(g, me: Dictionary) -> Dictionary:
	var out := {}
	for w in g.state.restaurant.workers:
		if w == me:
			continue
		for t in [w.task] + w.queue:
			if t.is_empty():
				continue
			if t.has("party"):
				out["p%d" % int(t.party)] = true
			if t.has("table"):
				out["t" + t.table] = true
	return out
