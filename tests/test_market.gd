extends "res://tests/test_case.gd"
## Đi chợ (docs/03-LUAT-CHOI.md mục 8): giờ họp, giá, hàng rộ, mối quen, xin bớt, Giấy đi chợ, nhờ mua giùm.

const Market := preload("res://scripts/sim/market.gd")
const Inventory := preload("res://scripts/sim/inventory.gd")
const Save := preload("res://scripts/sim/save.gd")


func _rich():
	var g = new_game()
	g.state.money = 100000
	return g


func test_open_hours_and_grocery() -> void:
	var g = _rich()
	var m: Dictionary = g.content.market
	check(int(m.close) <= int(g.content.balance.shifts[0].from), "chợ tan trước khi quán mở cửa")
	check(Market.is_open(g), "5 giờ sáng chợ đang họp")
	g.state.market.peak = ""
	var early := Market.unit(g, "pork")
	g.state.minute = 360
	check(not Market.is_open(g), "quán mở là chợ tan")
	check(is_equal_approx(Market.unit(g, "pork"), early * 1.2), "Tạp hóa đắt hơn 20%")
	for item in ["pork", "cucumber", "bread"]:
		ok(g.dispatch({"type": "market/buy", "item": item, "qty": 1}), "Tạp hóa có đủ thịt, rau, đồ khô")
	eq(int(g.state.market.bought.get("hai", 0)), 3, "mua ở Tạp hóa tính cho bà Hai")
	fails(g.dispatch({"type": "market/haggle", "vendor": "hai"}), "market.closed")
	fails(g.dispatch({"type": "market/errand", "portions": 90}), "market.closed")


func test_vendors_by_rank() -> void:
	var g = new_game()
	eq(Market.vendors(g), ["bum", "ba", "hai"], "chợ cóc chưa có hải sản")
	for id in g.content.items:
		if Market.on_sale(g, id):
			check(Market.vendors(g).has(Market.vendor_of(g, id)), "%s không ai bán ở hạng 1" % id)
	g.state.rank = 2
	check(Market.vendors(g).has("nhung"), "Quán ăn có Tuyết Nhung")


func test_peak_goods() -> void:
	var g = _rich()
	var used := {}
	for id in g.state.menu.unlocked:
		used.merge(g.content.recipes[id].ingredients)
	for i in 12:
		var today: String = g.state.market.peak
		var next: String = g.state.market.next_peak
		check(used.has(today) and Market.on_sale(g, today), "hàng rộ phải là thứ quán dùng được: " + today)
		check(next != today, "mai rộ thứ khác")
		check(is_equal_approx(Market.unit(g, today), Market.base_price(g, today) * 0.65), "rẻ 35%")
		g.state.phase = "closed"
		ok(g.dispatch({"type": "day/next"}))
		g.state.weather = {"id": "cloudy", "left": 1.0e9}
		eq(g.state.market.peak, next, "đúng như người bán mách hôm trước")


func test_rain_raises_produce_only() -> void:
	var g = _rich()
	g.state.market.peak = ""
	var veg := Market.unit(g, "cucumber")
	var meat := Market.unit(g, "pork")
	g.state.weather = {"id": "rain", "left": 1.0e9}
	check(is_equal_approx(Market.unit(g, "cucumber"), veg * 1.1), "mưa thì rau đắt hơn")
	check(is_equal_approx(Market.unit(g, "pork"), meat), "thịt giữ giá")


func test_list_covers_what_is_missing() -> void:
	var g = _rich()
	g.state.inventory = {}
	Inventory.add(g, "bread", 4)
	var plan := Market.plan(g, 20)   # bánh mì + xôi mặn: mỗi món 10 phần
	var by := {}
	for row in plan:
		by[row.item] = row
	eq(by.bread.need, 10)
	eq(by.bread.short, 6, "trừ phần còn trong kho")
	eq(by.cha_lua.need, 20, "chả lụa có trong cả hai món")
	check(not by.has("glutinous_rice"), "gạo nếp luôn có, khỏi ghi")
	eq(plan.map(func(r): return r.vendor), ["bum", "bum", "bum", "ba", "hai", "hai", "hai"], "xếp theo từng sạp")
	for v in ["bum", "ba", "hai"]:
		var cost := Market.total(g, Market.missing(g, 20, v))
		var before: int = g.state.money
		ok(g.dispatch({"type": "market/list", "vendor": v, "portions": 20}), v)
		eq(before - g.state.money, cost, "trả đúng số tiền ghi trên nút")
		fails(g.dispatch({"type": "market/list", "vendor": v, "portions": 20}), "market.enough")
	for row in Market.plan(g, 20):
		eq(row.short, 0, row.item)
	fails(g.dispatch({"type": "market/list", "vendor": "nhung", "portions": 20}), "market.no_vendor")


func test_list_needs_money_and_suggests_what_fits() -> void:
	var g = new_game()
	g.state.inventory = {}
	g.state.money = 400
	var n := Market.affordable(g, 60)
	check(n < 60 and n >= 5, "tiền ít thì giấy gợi ý ít lại: %d" % n)
	check(Market.total(g, Market.missing(g, n)) <= 400, "vừa túi tiền")
	fails(g.dispatch({"type": "market/errand", "portions": 60}), "money.not_enough")
	eq(g.state.money, 400, "mua hụt thì không mất tiền")
	check(g.state.inventory.is_empty(), "cũng không có hàng")


func test_suggestion_follows_yesterday() -> void:
	var g = _rich()
	eq(Market.suggested(g), 30, "ngày đầu")
	g.state.restaurant.stats.dishes = 41
	g.state.phase = "closed"
	ok(g.dispatch({"type": "day/next"}))
	eq(Market.suggested(g), 50, "41 × 1,2 làm tròn lên theo nấc 5")


func test_hearts_grow_and_give() -> void:
	var g = _rich()
	eq(Market.hearts(g, "ba"), 0)
	ok(g.dispatch({"type": "market/buy", "item": "cucumber", "qty": 59}))
	eq(Market.hearts(g, "ba"), 0)
	g.clear_log()
	var r: Dictionary = g.dispatch({"type": "market/buy", "item": "cucumber", "qty": 1})
	eq(Market.hearts(g, "ba"), 1)
	check(g.has_event("market/heart"), "lên tim thì báo")
	eq(r.gift, {"cucumber": 2}, "thân rồi thì được cho thêm")
	eq(g.dispatch({"type": "market/buy", "item": "cucumber", "qty": 20}).gift, {}, "mỗi ngày tặng một lần")
	eq(Market.hearts(g, "bum"), 0, "sạp nào tính sạp đó")
	g.state.market.bought.ba = 700
	g.state.market.peak = ""
	check(is_equal_approx(Market.unit(g, "cucumber"), Market.base_price(g, "cucumber") * 0.97), "3 tim bớt sẵn 3%")
	g.state.market.next_peak = "cucumber"
	eq(Market.tip(g, "ba"), "cucumber", "mách hàng rộ ngày mai")
	eq(Market.tip(g, "hai"), "", "không phải hàng của mình thì không biết")


func test_haggle_once_a_day() -> void:
	var won := 0
	for i in 60:
		var g = new_game("vn_banhmi", 100 + i)
		g.state.market.peak = ""
		var before := Market.unit(g, "pork")
		var r: Dictionary = g.dispatch({"type": "market/haggle", "vendor": "bum"})
		ok(r)
		won += int(r.won)
		check(is_equal_approx(Market.unit(g, "pork"), before * (0.9 if r.won else 1.0)), "bớt 10% khi được")
		check(is_equal_approx(Market.unit(g, "bread"), float(Market.base_price(g, "bread"))), "sạp khác giữ giá")
		fails(g.dispatch({"type": "market/haggle", "vendor": "bum"}), "market.haggled")
	check(won > 12 and won < 36, "chưa thân thì khoảng 40%%: %d/60" % won)
	var g2 = new_game()
	g2.state.phase = "closed"
	g2.state.market.haggle = {"bum": "lost"}
	ok(g2.dispatch({"type": "day/next"}))
	ok(g2.dispatch({"type": "market/haggle", "vendor": "bum"}), "sáng hôm sau xin lại được")


func test_errand_costs_ten_percent_more() -> void:
	var g = _rich()
	g.state.inventory = {}
	g.state.market.bought = {"bum": 5000}
	var list := Market.missing(g, 30)
	var fee := 0.0
	for item in list:
		fee += Market.base_price(g, item) * (0.65 if item == g.state.market.peak else 1.0) * 1.1 * list[item]
	var before: int = g.state.money
	ok(g.dispatch({"type": "market/errand", "portions": 30}))
	eq(before - g.state.money, roundi(fee), "thêm 10%, không được bớt")
	check(Market.missing(g, 30).is_empty(), "mua đủ giấy")
	eq(int(g.state.market.bought.bum), 5000, "không thêm thân")


func test_old_save_gets_a_market() -> void:
	var g = new_game()
	var old: Dictionary = g.state.duplicate(true)
	old.erase("market")
	old.version = 3
	var r := Save.from_text(content(), JSON.stringify(old))
	check(r.ok, "tải được")
	eq(r.game.state.version, 4)
	eq(r.game.state.market.bought, {})
	r.game.state.phase = "closed"
	ok(r.game.dispatch({"type": "day/next"}))
	check(r.game.state.market.peak != "", "sang ngày thì có hàng rộ")


# ---------- hình + giao diện ----------

const Stalls := preload("res://scripts/view/stalls.gd")
const View := preload("res://scripts/view/market.gd")
const Talk := preload("res://scripts/ui/market_talk.gd")
const Street := preload("res://scripts/view/street.gd")
const UiKit := preload("res://scripts/ui/kit.gd")


## Món nào chợ cóc bán thì phải có rổ hàng ở đúng sạp, có chỗ trên kệ Tạp hóa, có icon cho nhãn giá.
func test_every_item_has_a_spot() -> void:
	var g = new_game()
	for id in g.content.items:
		if Market.on_sale(g, id):
			check(Stalls.SPOTS[Market.vendor_of(g, id)].has(id), "%s chưa có rổ ở sạp" % id)
			check(Stalls.SPOTS.tap_hoa.has(id), "%s chưa có ở Tạp hóa" % id)
			check(UiKit.has("it_" + id), "thiếu icon " + id)
	for id in Market.vendors(g):
		check(View.PLACES.has(id) and View.KEEPERS.has(id), "sạp %s chưa có chỗ" % id)


func test_stalls_are_baked_and_light() -> void:
	for id in Stalls.LIST:
		var fresh: Array = Stalls.make(id)
		var tris := 0
		for i in 3:
			var saved: Mesh = load(Stalls.BAKED % [id, i])
			eq(saved.get_surface_count(), fresh[i].get_surface_count(), id)
			if fresh[i].get_surface_count() > 0:
				eq(saved.surface_get_array_len(0), fresh[i].surface_get_array_len(0), "%s: sửa stalls.gd thì chạy lại scripts/dev/bake_market.gd" % id)
				tris += fresh[i].surface_get_array_index_len(0) / 3
		check(tris <= 8200, "%s quá nặng: %d" % [id, tris])


## Người và sạp đứng trên vỉa hè trước rào, không đè cột điện hay gốc cây, không lấn vào quán.
func test_market_fits_on_the_sidewalk() -> void:
	var spots: Array = []
	for id in View.KEEPERS:
		var p: Dictionary = View.PLACES[id]
		check(p.at.x - 1.3 > Street.SHOP_RIGHT and p.at.x + 1.3 < Street.WASTE_RIGHT, "sạp %s ra khỏi đoạn rào" % id)
		spots.append_array([p.at + p.keeper, p.at + p.pole, p.hero, p.guest])
	for v in spots:
		check(v.z > Street.WASTE_FRONT + 0.25 and v.z < Street.CURB - 0.15, "đứng ngoài vỉa hè: %s" % v)
		for x in Street.POLES:
			check(Vector2(v.x - x, v.z - Street.POLE_Z).length() > 0.45, "đụng cột điện: %s" % v)
		for t in Street.STREET_TREES:
			check(Vector2(v.x - t[0], v.z - t[1]).length() > 0.6, "đụng gốc cây: %s" % v)


func test_sellers_have_their_lines() -> void:
	var c = content()
	for id in View.KEEPERS:
		var l: Dictionary = Talk.LINES[id]
		for key in ["peak", "gift", "tip"]:
			check(l[key].count("%s") == 1, "%s.%s cần đúng một chỗ điền tên món" % [id, key])
		check(Talk.hello(id, 0, "", "", 3) != "" and Talk.hello(id, 5, "Thịt heo", "", 3).contains("Thịt heo"), id)
	for n in c.market.hearts.size():
		check(Talk.perk(c.market.hearts, n + 1).length() > 8, "tim %d" % (n + 1))


# ---------- đi lại trong chợ ----------

const Walk := preload("res://scripts/view/market_walk.gd")
const Works := preload("res://scripts/view/works.gd")


## Từ quán, từ sạp này tới mọi sạp khác đều có đường, đường không đi xuyên sạp, cây, cột.
func test_free_walk_reaches_every_stall() -> void:
	var stops := {"cua": Vector2(View.DOOR.x, View.DOOR.z), "duong": Vector2(14.0, 6.4)}
	for id in View.PLACES:
		stops[id] = Vector2(View.PLACES[id].hero.x, View.PLACES[id].hero.z)
	for a in stops:
		check(Walk.standable(stops[a], true), "chỗ đứng %s bị vướng" % a)
		for b in stops:
			var way := Walk.path(stops[a], stops[b], true)
			check(not way.is_empty() and way[-1] == stops[b], "không có đường từ %s tới %s" % [a, b])
			var at: Vector2 = stops[a]
			for p in way:
				for i in 20:
					var v: Vector2 = at.lerp(p, (i + 0.5) / 20.0)
					for r in Walk.blocks(true):
						check(not r.has_point(v), "đường %s -> %s đi xuyên vật cản ở %s" % [a, b, v])
				at = p


func test_stopping_in_front_opens_that_stall() -> void:
	for id in View.KEEPERS:
		var h: Vector3 = View.PLACES[id].hero
		eq(Walk.zone(Vector2(h.x, h.z), true), id)
		eq(Walk.zone(Vector2(View.PLACES[id].at.x, 6.3), true), id, "đứng dưới lòng đường trước sạp cũng mua được")
		check(not Walk.standable(Vector2(View.PLACES[id].at.x, View.PLACES[id].at.z), true), "không bước lên sạp " + id)
		check(Walk.standable(Vector2(View.PLACES[id].at.x, View.PLACES[id].at.z), false), "chợ tan thì chỗ đó trống")
	var shop: Vector3 = View.PLACES.tap_hoa.hero
	eq(Walk.zone(Vector2(shop.x, shop.z), true), "", "chợ đang họp thì Tạp hóa chưa bán")
	eq(Walk.zone(Vector2(shop.x, shop.z), false), "tap_hoa")
	eq(Walk.zone(Vector2(11.15, 6.3), true), "", "giữa hai sạp thì chưa ghé ai")
	check(View.DOOR.x < Walk.EXIT, "cửa quán nằm bên kia mốc về quán")


## Hết phố là công trường: rào nằm sát mép đường đi, không ai lọt qua, đồ công trường không lấn ra làn xe chạy.
func test_works_close_the_end_of_the_street() -> void:
	for open in [true, false]:
		check(Walk.AREA.end.x < Works.LEFT, "người chơi đi lọt vào công trường")
		for z in [2.3, 4.0, 5.7, 6.4]:
			check(Walk.nearest(Vector2(30.0, z), open).x < Works.LEFT, "chạm qua rào thì chỉ đi tới trước rào")
	check(Works.HOLE.position.y > 1.5 + 0.2 and Works.HOLE.end.y < Street.CURB - 0.5, "hố nằm gọn trong vỉa hè")
	var w: Node3D = Works.new()
	w._ready()
	var tris := 0
	var box := AABB()
	for mi in w.find_children("*", "MeshInstance3D", true, false):
		tris += (mi as MeshInstance3D).mesh.get_faces().size() / 3
		box = (mi as MeshInstance3D).mesh.get_aabb() if box.size == Vector3.ZERO else box.merge((mi as MeshInstance3D).mesh.get_aabb())
	w.free()
	print("công trường: %d tam giác kể cả viền" % tris)
	check(tris <= 16000, "công trường quá nặng: %d" % tris)
	check(box.position.x > Walk.AREA.end.x and box.end.z < Street.CURB + 0.75, "công trường lấn ra ngoài: %s" % box)


## Lối qua chợ: chỗ đứng đầu tiên trống, góc đường chạm được không đè lên bàn của quán, tan chợ ai cũng có đường về.
func test_way_into_the_market() -> void:
	var gate := Vector2(View.GATE.x, View.GATE.z)
	check(Walk.standable(gate, true), "chỗ đứng lúc mới qua chợ bị vướng")
	eq(Walk.zone(gate, true), "", "mới qua chợ thì chưa ghé sạp nào, để nhìn bao quát")
	check(not Walk.path(Vector2(View.DOOR.x, View.DOOR.z), gate, true).is_empty(), "không có đường từ quán ra chợ")
	check(View.CORNER.position.x > Street.SHOP_RIGHT - 0.6 and View.CORNER.position.y > Street.WASTE_FRONT, "góc qua chợ đè lên quán")
	for id in View.KEEPERS:
		check(View.CORNER.has_point(Vector2(View.PLACES[id].at.x, View.PLACES[id].at.z)), "sạp %s nằm ngoài vùng chạm" % id)
	check(View.WIDE.x < Street.POLES[2] and View.WIDE.y > Works.LEFT, "nhìn bao quát phải thấy từ biển Chợ cóc tới công trường")
	var at := Vector3(18.8, 0, View.LINE_Z)
	for p in View.WAY_OUT + [View.OUT]:
		for i in 40:
			var v: Vector3 = at.lerp(p, i / 40.0)
			for x in Street.POLES:
				check(absf(v.x - x) > 0.36 or absf(v.z - Street.POLE_Z) > 0.33, "đường về đâm vào cột điện ở %s" % v)
			for t in Street.STREET_TREES:
				check(absf(v.x - t[0]) > 0.34 or absf(v.z - t[1]) > 0.40, "đường về đâm vào gốc cây ở %s" % v)
		at = p


## Tạp hóa mở ngay khi chợ tan cho tới hết ngày, bày đủ mọi thứ chợ cóc bán, không có chuyện xin bớt.
func test_grocery_sells_all_the_market_goods() -> void:
	var g = _rich()
	for id in View.KEEPERS:
		for item in Stalls.SPOTS[id]:
			check(Stalls.SPOTS[View.SHOP].has(item), "Tạp hóa thiếu %s của sạp %s" % [item, id])
	g.state.minute = int(g.content.market.close) - 1
	check(Market.is_open(g), "chợ còn họp thì Tạp hóa chưa mở")
	for minute in [int(g.content.market.close), 720, int(g.content.balance.time.close_minute) - 1]:
		g.state.minute = minute
		check(not Market.is_open(g), "phút %d là giờ của Tạp hóa" % minute)
		for item in Stalls.SPOTS[View.SHOP]:
			if Market.on_sale(g, item):
				ok(g.dispatch({"type": "market/buy", "item": item, "qty": 1}), "Tạp hóa bán " + item)
		for v in View.KEEPERS:
			fails(g.dispatch({"type": "market/haggle", "vendor": v}), "market.closed")
	g.state.market.bought = {"hai": 100000}
	g.state.market.haggle = {"hai": "won"}
	check(is_equal_approx(Market.unit(g, "bread"), Market.base_price(g, "bread") * 1.2), "quen bà Hai cỡ nào thì ở Tạp hóa vẫn đúng giá")
