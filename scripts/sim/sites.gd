## Chọn mặt bằng khi lên hạng (luật 4.1): hiện 3 thẻ, mỗi thẻ đổi được 1 lần (kiểu ARAM),
## lượt đổi thêm lấy từ phần thưởng (quảng cáo) - state.bonus_rerolls. Chọn xong mới làm tiếp được việc lên hạng.
extends RefCounted

const Result := preload("res://scripts/sim/result.gd")
const Economy := preload("res://scripts/sim/economy.gd")


static func pending(g) -> bool:
	return not g.state.site_offer.is_empty()


## Tạo bộ thẻ cho hạng `rank_id`. Nước chưa có mặt bằng nào ở hạng này thì bỏ qua (không bắt chọn).
static func offer(g, rank_id: int, exclude: Array = []) -> void:
	var pool: Array = g.content.sites_for(g.state.country, rank_id).filter(func(id): return not exclude.has(id))
	if pool.is_empty():
		return
	var size: int = mini(int(g.content.site_rules.offer_size), pool.size())
	var cards: Array = []
	var left := pool.duplicate()
	for i in size:
		var id: String = g.rng.pick(left)
		cards.append(id)
		left.erase(id)
	var rerolls: Array = []
	for i in size:
		rerolls.append(int(g.content.site_rules.rerolls_per_card))
	g.state.site_offer = {"rank": rank_id, "cards": cards, "rerolls": rerolls}
	g.emit_event("site/offered", {"rank": rank_id, "cards": cards.duplicate()})


static func reroll(g, slot: int) -> Dictionary:
	if not pending(g):
		return Result.fail("site.no_offer")
	var o: Dictionary = g.state.site_offer
	if slot < 0 or slot >= o.cards.size():
		return Result.fail("site.bad_slot")
	var use_bonus: bool = int(o.rerolls[slot]) <= 0
	if use_bonus and g.state.bonus_rerolls <= 0:
		return Result.fail("site.no_reroll")
	var candidates: Array = []
	for id in g.content.sites_for(g.state.country, int(o.rank)):
		if not o.cards.has(id) and id != g.state.site:
			candidates.append(id)
	if candidates.is_empty():
		return Result.fail("site.pool_empty")
	if use_bonus:
		g.state.bonus_rerolls -= 1
	else:
		o.rerolls[slot] = int(o.rerolls[slot]) - 1
	o.cards[slot] = g.rng.pick(candidates)
	g.emit_event("site/rerolled", {"slot": slot, "site": o.cards[slot]})
	return Result.ok({"site": o.cards[slot]})


static func choose(g, slot: int) -> Dictionary:
	if not pending(g):
		return Result.fail("site.no_offer")
	var o: Dictionary = g.state.site_offer
	if slot < 0 or slot >= o.cards.size():
		return Result.fail("site.bad_slot")
	g.state.site = o.cards[slot]
	g.state.site_offer = {}
	g.emit_event("site/chosen", {"site": g.state.site})
	return Result.ok({"site": g.state.site})


## Đổi sang mặt bằng khác sau khi đã chọn (luật 4.1): trả site_change_cost, rút bộ thẻ mới (không có mặt bằng đang dùng).
## Bàn ghế, đồ trang trí, nhân viên đi theo.
static func change(g) -> Dictionary:
	if pending(g):
		return Result.fail("site.choose_first")
	if g.state.site == "" or g.content.sites_for(g.state.country, g.state.rank).size() < 2:
		return Result.fail("site.cannot_change")
	if not Economy.pay(g, int(g.content.balance.site_change_cost), "site/change"):
		return Result.fail("money.not_enough")
	offer(g, g.state.rank, [g.state.site])
	return Result.ok()
