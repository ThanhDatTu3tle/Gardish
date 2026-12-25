## Đi chợ (docs/03-LUAT-CHOI.md mục 8, số liệu data/market.json). Giờ chợ sớm: mua ở từng sạp; ngoài giờ: mua ở Tạp hóa bà Hai, đắt hơn.
## state.prices = giá gốc hôm nay (đã tính mùa + dao động). Giá thật một phần = unit(): nhân thêm hàng rộ, mưa, mặt bằng, mối quen, xin bớt.
## state.market = { peak, next_peak: hàng rộ hôm nay / ngày mai, sold: số món bán hôm qua, bought: { sạp: tổng số phần đã mua },
##                  today: { sạp: số phần mua hôm nay }, gifted: { sạp: true }, haggle: { sạp: "won" | "lost" } }
## Lệnh: market/buy { item, qty }, market/list { vendor, portions }, market/haggle { vendor }, market/errand { portions }.
extends RefCounted

const Result := preload("res://scripts/sim/result.gd")
const Economy := preload("res://scripts/sim/economy.gd")
const Calendar := preload("res://scripts/sim/calendar.gd")
const Inventory := preload("res://scripts/sim/inventory.gd")
const Modifiers := preload("res://scripts/sim/modifiers.gd")
const Weather := preload("res://scripts/sim/weather.gd")

const SHOP := "shop"       ## Tạp hóa bà Hai (ngoài giờ chợ)
const SHOP_OWNER := "hai"


static func rules(g) -> Dictionary:
	return g.content.market


static func blank() -> Dictionary:
	return {"peak": "", "next_peak": "", "sold": 0, "bought": {}, "today": {}, "gifted": {}, "haggle": {}}


# ---------- đầu ngày ----------

## Tung giá hôm nay, hàng rộ hôm nay (đã biết từ hôm qua) và ngày mai. Gọi trước khi xoá số liệu bán của hôm qua.
static func day_start(g) -> void:
	_roll_prices(g)
	var m: Dictionary = g.state.market
	m.sold = int(g.state.restaurant.stats.get("dishes", 0))
	m.peak = m.next_peak if on_sale(g, m.next_peak) else _pick_peak(g, "")
	m.next_peak = _pick_peak(g, m.peak)
	m.today = {}
	m.gifted = {}
	m.haggle = {}


static func _roll_prices(g) -> void:
	var swing: Array = g.content.balance.get("market_swing", [0.8, 1.25])
	var prices := {}
	var ids: Array = g.content.items.keys()
	ids.sort()
	for id in ids:
		var def: Dictionary = g.content.items[id]
		if def.get("infinite", false):
			continue
		var f: float = lerpf(float(swing[0]), float(swing[1]), g.rng.randf())
		prices[id] = maxi(1, int(round(float(def.base_price) * season_factor(g, def) * f)))
	g.state.prices = prices


## Một loại trong nguyên liệu của các món đã học, khác `skip`.
static func _pick_peak(g, skip: String) -> String:
	var pool := {}
	for id in g.state.menu.unlocked:
		for item in g.content.recipes[id].ingredients:
			if item != skip and on_sale(g, item) and not g.content.items[item].has("festival"):
				pool[item] = true
	var ids: Array = pool.keys()
	ids.sort()
	return "" if ids.is_empty() else str(ids[g.rng.range_int(0, ids.size() - 1)])


## Rau củ đúng mùa rẻ hơn, trái mùa đắt hơn; mùa Đông vườn nghỉ nên luôn đắt. Hàng không có mùa giữ giá.
static func season_factor(g, def: Dictionary) -> float:
	if not def.has("seasons"):
		return 1.0
	var season: int = Calendar.date_of(g.content, g.state.day).season
	var sp: Dictionary = g.content.season_price
	return float(sp.in) if def.seasons.has(season) and season != 3 else float(sp.off)


# ---------- ai bán gì, giá bao nhiêu ----------

## Chợ sớm đang họp không (ngoài giờ thì mua ở Tạp hóa).
static func is_open(g) -> bool:
	var m := float(g.state.minute)
	return g.state.phase == "open" and m >= float(rules(g).open) and m < float(rules(g).close)


## Những sạp có mặt ở hạng quán này.
static func vendors(g) -> Array:
	return rules(g).vendors.filter(func(v): return int(v.rank) <= int(g.state.rank)).map(func(v): return v.id)


static func vendor_of(g, item: String) -> String:
	var stall: String = g.content.items.get(item, {}).get("stall", "")
	for v in rules(g).vendors:
		if v.stall == stall:
			return v.id
	return ""


## Hàng có bày bán hôm nay không. Chợ cóc (hạng 1) chỉ bày hàng mô hình đang chơi cần; hàng mùa lễ chỉ bày trong mùa lễ.
static func on_sale(g, item: String) -> bool:
	var def: Dictionary = g.content.items.get(item, {})
	if def.is_empty() or def.get("infinite", false) or def.get("display_only", false):
		return false
	if int(def.get("rank", 1)) > g.state.rank:
		return false
	if def.has("festival"):
		return Calendar.in_window(g, def.festival)
	if g.state.rank == 1:
		for id in g.content.recipes_for(g.state.line):
			var r: Dictionary = g.content.recipes[id]
			if int(r.rank) == 1 and r.ingredients.has(item):
				return true
		return false
	return true


## Giá gốc hôm nay của một phần, chưa tính hàng rộ, mưa, bớt.
static func base_price(g, item: String) -> int:
	return int(g.state.prices.get(item, g.content.items.get(item, {}).get("base_price", 0)))


## Giá thật một phần ngay lúc này (số lẻ, làm tròn ở tổng tiền). errand = nhờ mua giùm: không được bớt.
static func unit(g, item: String, errand := false) -> float:
	var r := rules(g)
	var p := float(base_price(g, item)) * Modifiers.factor(g, "market_price")
	if Weather.raining(g) and g.content.items[item].get("category", "") == "produce":
		p *= float(r.rain_produce_mul)
	if not is_open(g):
		return p * float(r.shop_mul)
	if item == g.state.market.peak:
		p *= float(r.peak_mul)
	if errand:
		return p * (1.0 + float(r.errand_fee))
	return p * (1.0 - discount(g, vendor_of(g, item)))


## Tiền phải trả cho { hàng: số phần }, làm tròn một lần cho cả giỏ.
static func total(g, basket: Dictionary, errand := false) -> int:
	var sum := 0.0
	for item in basket:
		sum += unit(g, item, errand) * int(basket[item])
	return 0 if basket.is_empty() else maxi(1, int(round(sum)))


## Hôm nay món này rẻ hay đắt so với ngày thường: -1 rẻ, 0 bình thường, 1 đắt.
static func trend(g, item: String) -> int:
	var k := unit(g, item) / maxf(1.0, float(g.content.items[item].base_price))
	return -1 if k <= 0.9 else (1 if k >= 1.12 else 0)


# ---------- mối quen ----------

static func hearts(g, vendor: String) -> int:
	var have := int(g.state.market.bought.get(vendor, 0))
	var n := 0
	for h in rules(g).hearts:
		n += int(have >= int(h.bought))
	return n


static func perk(g, vendor: String) -> Dictionary:
	var n := hearts(g, vendor)
	return rules(g).hearts[n - 1] if n > 0 else {"gift": 0, "off": 0.0, "tip": false}


## Đang được bớt bao nhiêu ở sạp này: thân sẵn + xin bớt được.
static func discount(g, vendor: String) -> float:
	var won: bool = g.state.market.haggle.get(vendor, "") == "won"
	return float(perk(g, vendor).off) + (float(rules(g).haggle.off) if won else 0.0)


## Hàng rộ ngày mai mà người bán này mách được; rỗng = chưa đủ thân, hoặc không phải hàng của họ.
static func tip(g, vendor: String) -> String:
	var next: String = g.state.market.next_peak
	return next if perk(g, vendor).tip and next != "" and vendor_of(g, next) == vendor else ""


static func haggle(g, vendor: String) -> Dictionary:
	if not is_open(g):
		return Result.fail("market.closed")
	if not vendors(g).has(vendor):
		return Result.fail("market.no_vendor")
	if g.state.market.haggle.has(vendor):
		return Result.fail("market.haggled")
	var won: bool = g.rng.randf() < float(rules(g).haggle.chance[hearts(g, vendor)])
	g.state.market.haggle[vendor] = "won" if won else "lost"
	return Result.ok({"won": won})


# ---------- Giấy đi chợ ----------

## Số phần nên chuẩn bị hôm nay: theo hôm qua, ngày lễ thì thêm.
static func suggested(g) -> int:
	var r := rules(g)
	var step := int(r.portion_step)
	var n := float(r.first_portions)
	if int(g.state.market.sold) > 0:
		n = float(g.state.market.sold) * float(r.portions_mul)
	if g.state.today_festival != "":
		n *= float(Calendar.festival_effects(g.content, g.content.festival_by_id[g.state.today_festival]).get("traffic", 1.0))
	return maxi(step, int(ceil(n / step - 0.001)) * step)


## Cần gì để bán `portions` phần chia đều các món đang bán: [{ vendor, item, need, have, short }], xếp theo sạp.
static func plan(g, portions: int) -> Array:
	var dishes: Array = g.state.menu.active + g.state.menu.festival.filter(func(id): return Calendar.in_window(g, g.content.fest_dishes[id].festival))
	if dishes.is_empty():
		return []
	var each := int(ceil(portions / float(dishes.size())))
	var need := {}
	for id in dishes:
		var def: Dictionary = g.content.recipes.get(id, g.content.fest_dishes.get(id, {}))
		for item in def.ingredients:
			if on_sale(g, item):
				need[item] = int(need.get(item, 0)) + int(def.ingredients[item]) * each
	var out: Array = []
	for v in vendors(g):
		for item in g.content.items:   # theo thứ tự trong items.json cho dễ quen mắt
			if need.has(item) and vendor_of(g, item) == v:
				var have := Inventory.count(g, item)
				out.append({"vendor": v, "item": item, "need": int(need[item]), "have": have, "short": maxi(0, int(need[item]) - have)})
	return out


## Phần còn thiếu theo giấy của một sạp ("" = mọi sạp): { hàng: số phần }.
static func missing(g, portions: int, vendor := "") -> Dictionary:
	var out := {}
	for row in plan(g, portions):
		if row.short > 0 and (vendor == "" or row.vendor == vendor):
			out[row.item] = row.short
	return out


## Số phần nhiều nhất (tới `want`) mà tiền trong ví đủ mua hết giấy.
static func affordable(g, want: int) -> int:
	var step := int(rules(g).portion_step)
	var n := want
	while n > step and total(g, missing(g, n)) > int(g.state.money):
		n -= step
	return n


# ---------- mua ----------

## market/buy: mua lẻ một món.
static func buy(g, item: String, qty: int) -> Dictionary:
	if not g.content.items.has(item):
		return Result.fail("market.unknown_item")
	if qty <= 0:
		return Result.fail("market.bad_qty")
	if not on_sale(g, item):
		return Result.fail("market.not_for_sale")
	return _checkout(g, {item: qty}, false)


## market/list: mua đủ phần còn thiếu theo giấy ở một sạp (ngoài giờ chợ: mua hết ở Tạp hóa).
static func buy_list(g, vendor: String, portions: int) -> Dictionary:
	if is_open(g) and not vendors(g).has(vendor):
		return Result.fail("market.no_vendor")
	return _checkout(g, missing(g, portions, vendor if is_open(g) else ""), false)


## market/errand: nhờ người mua giùm hết giấy, trả thêm phí.
static func errand(g, portions: int) -> Dictionary:
	if not is_open(g):
		return Result.fail("market.closed")
	return _checkout(g, missing(g, portions), true)


static func _checkout(g, basket: Dictionary, by_errand: bool) -> Dictionary:
	if basket.is_empty():
		return Result.fail("market.enough")
	var cost := total(g, basket, by_errand)
	if not Economy.pay(g, cost, "market"):
		return Result.fail("money.not_enough")
	for item in basket:
		Inventory.add(g, item, int(basket[item]))
	var gift := {}
	if not by_errand:
		for item in basket:
			var v := vendor_of(g, item) if is_open(g) else SHOP_OWNER
			var m: Dictionary = g.state.market
			var before := hearts(g, v)
			m.bought[v] = int(m.bought.get(v, 0)) + int(basket[item])
			m.today[v] = int(m.today.get(v, 0)) + int(basket[item])
			if hearts(g, v) > before:
				g.emit_event("market/heart", {"vendor": v, "hearts": hearts(g, v)})
		gift = _gift(g, basket)
	g.emit_event("market/bought", {"items": basket, "cost": cost, "gift": gift, "errand": by_errand})
	return Result.ok({"items": basket, "cost": cost, "gift": gift})


## Mối quen cho thêm: mỗi sạp một lần mỗi ngày, tặng đúng món vừa mua nhiều nhất.
static func _gift(g, basket: Dictionary) -> Dictionary:
	if not is_open(g):
		return {}
	var out := {}
	var m: Dictionary = g.state.market
	for v in vendors(g):
		var most := ""
		for item in basket:
			if vendor_of(g, item) == v and (most == "" or int(basket[item]) > int(basket[most])):
				most = item
		var n := int(perk(g, v).gift)
		if most == "" or n <= 0 or m.gifted.has(v) or int(m.today.get(v, 0)) < int(rules(g).gift_min):
			continue
		m.gifted[v] = true
		Inventory.add(g, most, n)
		out[most] = n
	return out
