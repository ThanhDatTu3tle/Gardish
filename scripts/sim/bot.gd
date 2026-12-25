## Bot chơi thử: chỉ dùng lệnh như người chơi thật (game.dispatch), để đo nhịp XP, tiền, sao, thăng hạng.
## play() gọi mỗi bước khi đồng hồ chạy (bồi bàn rảnh thì nhận việc), manage() gọi đầu mỗi ngày (đi chợ, nâng cấp, xử lý sự kiện).
## Không phải luật chơi: đổi cách bot chơi không ảnh hưởng game.
extends RefCounted

const Service := preload("res://scripts/sim/service.gd")
const Inventory := preload("res://scripts/sim/inventory.gd")
const Market := preload("res://scripts/sim/market.gd")
const Staff := preload("res://scripts/sim/staff.gd")
const Events := preload("res://scripts/sim/events.gd")
const Req := preload("res://scripts/sim/requirements.gd")
const Menu := preload("res://scripts/sim/menu.gd")


static func play(g) -> void:
	Service.sync_workers(g)
	var Crew := preload("res://scripts/sim/crew.gd")
	if Crew.is_meal_open(g):
		g.dispatch({"type": "crew/confirm"})
	for m in Crew.members(g):
		if Crew.energy(g, m) <= 0.0 and g.state.money >= Crew.revive_cost(g) + 100:
			g.dispatch({"type": "crew/revive", "who": m.key})
	var w := Service.player(g)
	if not w.task.is_empty() or not w.queue.is_empty():
		return
	var t := Service.auto_task(g, w)
	if t.is_empty():
		return
	var cmd := {"type": "service/" + t.kind}
	for k in t:
		if k != "kind":
			cmd[k] = t[k]
	g.dispatch(cmd)


## memo: { dishes: số món hôm qua } - bot tự nhớ giữa các ngày.
static func manage(g, memo: Dictionary) -> void:
	_handle_event(g)
	if not g.state.site_offer.is_empty():
		g.dispatch({"type": "site/choose", "slot": 0})
	_restock(g, memo)
	var reserve := int(Staff.payroll_sheet(g).total) + 200
	_try(g, {"type": "rank/up"}, reserve)
	if not g.state.site_offer.is_empty():
		g.dispatch({"type": "site/choose", "slot": 0})
	_try(g, {"type": "tier/up"}, reserve)
	_try(g, {"type": "kitchen/up"}, reserve)
	for i in 3:
		_try(g, {"type": "staff/hire", "role": "helper"}, reserve + 300)
	_try(g, {"type": "staff/hire", "role": "chef"}, reserve + 400)
	if Events.eligible(g, g.content.events.gangster):
		_try(g, {"type": "staff/hire", "role": "guard"}, reserve + 800)
	if g.state.rank == 1:
		for i in 3:
			_try(g, {"type": "umbrella/buy"}, reserve + 100)
	if g.state.rank >= 2 and g.state.lots < 3:
		_try(g, {"type": "lot/clear"}, reserve)
	for kind in ["four", "pair", "six", "single"]:
		for i in 3:
			_try(g, {"type": "table/buy", "kind": kind}, reserve)
	for id in g.content.recipes_for(g.state.line):
		if not g.state.menu.unlocked.has(id):
			_try(g, {"type": "menu/learn", "recipe": id}, reserve)
	for id in g.content.fest_dishes:
		if g.content.festival_by_id[g.content.fest_dishes[id].festival].country == g.state.country and not g.state.menu.festival.has(id):
			_try(g, {"type": "menu/learn", "recipe": id}, reserve + 500)
	for stat in g.content.stat_defs:
		_try(g, {"type": "stat/upgrade", "stat": stat}, reserve + 1500)


## Chỉ chạy lệnh khi còn tiền trên mức dự trữ (đủ trả lương) sau khi chi.
static func _try(g, cmd: Dictionary, reserve: int) -> void:
	var before: int = g.state.money
	var snap: Dictionary = g.state.duplicate(true)
	var r: Dictionary = g.dispatch(cmd)
	if r.ok and g.state.money < reserve and g.state.money < before:
		# Lỡ chi quá tay: hoàn lại (bot cẩn thận, người chơi thật thì không có nút này).
		g.state.clear()
		g.state.merge(snap)


static func _handle_event(g) -> void:
	var e: Dictionary = g.state.event
	if e.is_empty() or e.resolved:
		return
	var def: Dictionary = g.content.events[e.id]
	match e.id:
		"gangster":
			var cost := Events.pay_cost(g, def)
			if g.state.money >= cost * 3:
				g.dispatch({"type": "event/resolve", "choice": "pay"})
			elif Staff.count(g, "guard") > 0:
				g.dispatch({"type": "event/resolve", "choice": "guard"})
			else:
				g.dispatch({"type": "event/resolve", "choice": "refuse"})
		"beggar":
			if g.state.money >= 200:
				g.dispatch({"type": "event/resolve", "choice": "pay", "amount": int(def.pay_min)})
			else:
				g.dispatch({"type": "event/resolve", "choice": "refuse"})
		"outage":
			g.dispatch({"type": "event/resolve", "choice": "pay" if g.state.money >= 300 else "refuse"})


## Đi chợ: đủ nguyên liệu cho khoảng 1,3 lần số món hôm qua (tối thiểu 8 phần mỗi món đang bán).
static func _restock(g, memo: Dictionary) -> void:
	var active: Array = g.state.menu.active + Menu.festival_on_sale(g)
	if active.is_empty():
		return
	var per_dish := maxi(8, int(ceil(float(memo.get("dishes", 30)) * 1.3 / active.size())))
	var need := {}
	for id in active:
		var ing: Dictionary = Menu.def(g, id).ingredients
		for item in ing:
			need[item] = int(need.get(item, 0)) + int(ing[item]) * per_dish
	var items: Array = need.keys()
	items.sort()
	for item in items:
		if not Market.on_sale(g, item):
			continue
		var short := int(need[item]) - Inventory.count(g, item)
		if short <= 0:
			continue
		var afford := int(g.state.money / maxf(0.1, Market.unit(g, item)))
		var qty := mini(short, afford)
		if qty > 0:
			g.dispatch({"type": "market/buy", "item": item, "qty": qty})
