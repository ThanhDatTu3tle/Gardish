## Tiến trình: lên hạng, nâng tier, nâng bếp, mua bàn, mở ô đất hoang, nâng chỉ số.
## Mọi điều kiện đọc từ dữ liệu (ranks / tiers / kitchens.json) qua requirements.gd; "pay" = trả tiền (luật 4).
extends RefCounted

const Result := preload("res://scripts/sim/result.gd")
const Economy := preload("res://scripts/sim/economy.gd")
const Req := preload("res://scripts/sim/requirements.gd")
const Staff := preload("res://scripts/sim/staff.gd")
const Sites := preload("res://scripts/sim/sites.gd")
const Menu := preload("res://scripts/sim/menu.gd")


## Kiểm tra điều kiện rồi trả tiền. Trả về {} nếu xong, ngược lại là kết quả thất bại.
static func _meet_and_pay(g, req: Dictionary, reason: String) -> Dictionary:
	var miss := Req.missing(g, req)
	if not miss.is_empty():
		return Result.fail("req.missing", miss)
	if not Economy.pay(g, int(req.get("pay", 0)), reason):
		return Result.fail("money.not_enough")
	return {}


static func rank_up(g) -> Dictionary:
	if Sites.pending(g):
		return Result.fail("site.choose_first")
	var next: Dictionary = g.content.ranks.get(g.state.rank + 1, {})
	if next.is_empty():
		return Result.fail("rank.max")
	var err := _meet_and_pay(g, next.get("requires", {}), "rank/up")
	if not err.is_empty():
		return err
	g.state.rank = next.id
	_set_tier(g, int(next.first_tier))
	Menu.auto_unlock(g)
	g.emit_event("rank/up", {"rank": next.id})
	if next.get("site_choice", false):
		Sites.offer(g, next.id)
	return Result.ok()


static func tier_up(g) -> Dictionary:
	if Sites.pending(g):
		return Result.fail("site.choose_first")
	var next: Dictionary = g.content.tiers.get(g.state.tier + 1, {})
	if next.is_empty():
		return Result.fail("tier.max")
	if int(next.rank) != g.state.rank:
		return Result.fail("tier.need_rank_up")
	var err := _meet_and_pay(g, next.get("requires", {}), "tier/up")
	if not err.is_empty():
		return err
	_set_tier(g, next.id)
	return Result.ok()


## Lên tier: nhận quà (bàn, người), báo mở khoá.
static func _set_tier(g, tier_id: int) -> void:
	g.state.tier = tier_id
	var def: Dictionary = g.content.tiers[tier_id]
	var gifts: Dictionary = def.get("gifts", {})
	for kind in gifts.get("tables", {}):
		g.state.tables[kind] = int(g.state.tables.get(kind, 0)) + int(gifts.tables[kind])
	for role in gifts.get("staff", {}):
		for i in int(gifts.staff[role]):
			Staff.add(g, role, true)
	g.emit_event("tier/up", {"tier": tier_id, "unlocks": def.get("unlocks", []).duplicate()})


static func kitchen_up(g) -> Dictionary:
	var next: Dictionary = g.content.kitchens.get(g.state.kitchen + 1, {})
	if next.is_empty():
		return Result.fail("kitchen.max")
	var err := _meet_and_pay(g, next.get("requires", {}), "kitchen/up")
	if not err.is_empty():
		return err
	g.state.kitchen = next.id
	g.emit_event("kitchen/up", {"kitchen": next.id})
	return Result.ok()


static func table_buy(g, kind: String) -> Dictionary:
	var def: Dictionary = g.content.table_kinds.get(kind, {})
	if def.is_empty():
		return Result.fail("table.unknown")
	var cap: int = int(g.content.tiers[g.state.tier].tables.get(kind, 0))
	if int(g.state.tables.get(kind, 0)) >= cap:
		return Result.fail("table.full")
	if not Economy.pay(g, int(def.cost), "table/" + kind):
		return Result.fail("money.not_enough")
	g.state.tables[kind] = int(g.state.tables.get(kind, 0)) + 1
	return Result.ok()


static func lot_clear(g) -> Dictionary:
	if g.state.rank < int(g.content.lots.min_rank):
		return Result.fail("lot.need_rank")
	var list: Array = g.content.lots.lots
	if g.state.lots >= list.size():
		return Result.fail("lot.max")
	if not Economy.pay(g, int(list[g.state.lots].cost), "lot"):
		return Result.fail("money.not_enough")
	g.state.lots += 1
	g.emit_event("lot/cleared", {"lots": g.state.lots})
	return Result.ok()


## Nâng 1 bậc một chỉ số: số bậc đã mua không vượt số sao hiện có (luật 9). Tụt sao thì giữ bậc cũ.
static func stat_upgrade(g, stat: String) -> Dictionary:
	if not g.content.stat_defs.has(stat):
		return Result.fail("stat.unknown")
	var lvl: int = int(g.state.stat_levels.get(stat, 0))
	if lvl >= int(g.content.stats.max_level):
		return Result.fail("stat.max")
	if lvl >= g.state.star:
		return Result.fail("stat.need_star", [{"key": "stars", "need": lvl + 1, "have": g.state.star}])
	if not Economy.pay(g, int(g.content.stats.costs[lvl]), "stat/" + stat):
		return Result.fail("money.not_enough")
	g.state.stat_levels[stat] = lvl + 1
	return Result.ok()


## Tính năng đã mở theo tier (orders, farm, online_orders...).
static func is_unlocked(g, feature: String) -> bool:
	for id in range(0, g.state.tier + 1):
		if g.content.tiers[id].get("unlocks", []).has(feature):
			return true
	return false
