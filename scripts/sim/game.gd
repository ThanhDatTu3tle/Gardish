## Lõi mô phỏng của một ván: giữ nội dung (chỉ đọc), trạng thái (JSON thuần) và RNG tất định.
## Cảnh / giao diện chỉ đọc `state` và gửi lệnh qua dispatch(); nghe tín hiệu `event` để chạy hiệu ứng.
## Không dùng Node, cảnh, Time hay randf() toàn cục ở đây: cùng seed + cùng chuỗi lệnh => cùng kết quả.
##
## Dùng:
##   var game := Game.new(content, State.create(content, "vn_banhmi", 7))
##   game.dispatch({"type": "rank/up"})
extends RefCounted

signal event(name: String, data: Dictionary)

const Rng := preload("res://scripts/core/rng.gd")
const Result := preload("res://scripts/sim/result.gd")
const Calendar := preload("res://scripts/sim/calendar.gd")
const Economy := preload("res://scripts/sim/economy.gd")
const Progression := preload("res://scripts/sim/progression.gd")
const Staff := preload("res://scripts/sim/staff.gd")
const Sites := preload("res://scripts/sim/sites.gd")
const Events := preload("res://scripts/sim/events.gd")
const Inventory := preload("res://scripts/sim/inventory.gd")
const Market := preload("res://scripts/sim/market.gd")
const Menu := preload("res://scripts/sim/menu.gd")
const Customers := preload("res://scripts/sim/customers.gd")
const Kitchen := preload("res://scripts/sim/kitchen.gd")
const Service := preload("res://scripts/sim/service.gd")
const Crew := preload("res://scripts/sim/crew.gd")
const Weather := preload("res://scripts/sim/weather.gd")
const Shop := preload("res://scripts/sim/shop.gd")
const Arrange := preload("res://scripts/sim/arrange.gd")

var content
var state: Dictionary
var rng
## Các sự kiện đã phát kể từ lần clear_log() gần nhất (test và giao diện đọc).
var events_log: Array = []


func _init(p_content, p_state: Dictionary) -> void:
	content = p_content
	state = p_state
	rng = Rng.new(int(state.seed))
	if str(state.rng_state) != "":
		rng.set_state(int(state.rng_state))
	if not state.day_started:
		_start_day()
		sync_rng()


func emit_event(name: String, data: Dictionary = {}) -> void:
	events_log.append({"name": name, "data": data})
	event.emit(name, data)


func clear_log() -> void:
	events_log.clear()


## Đã phát sự kiện `name` chưa (kể từ clear_log()).
func has_event(name: String) -> bool:
	for e in events_log:
		if e.name == name:
			return true
	return false


func is_unlocked(feature: String) -> bool:
	return Progression.is_unlocked(self, feature)


## Đồng bộ trạng thái RNG vào state (gọi trước khi lưu). Lưu dạng chuỗi vì số 64 bit không vừa số thực của JSON.
func sync_rng() -> void:
	state.rng_state = str(rng.get_state())


## Cách duy nhất để thay đổi trạng thái từ bên ngoài. Trả { ok, reason?, missing? } (xem result.gd).
func dispatch(cmd: Dictionary) -> Dictionary:
	var type: String = cmd.get("type", "")
	if state.game_over and type != "reward/grant" and type != "game/restart_week":
		return Result.fail("game.over")
	var r: Dictionary
	match type:
		"rank/up":
			r = Progression.rank_up(self)
		"tier/up":
			r = Progression.tier_up(self)
		"kitchen/up":
			r = Progression.kitchen_up(self)
		"table/buy":
			r = Progression.table_buy(self, cmd.get("kind", ""))
		"lot/clear":
			r = Progression.lot_clear(self)
		"stat/upgrade":
			r = Progression.stat_upgrade(self, cmd.get("stat", ""))
		"staff/hire":
			r = Staff.hire(self, cmd.get("role", ""))
		"staff/fire":
			r = Staff.fire(self, cmd.get("role", ""))
		"site/reroll":
			r = Sites.reroll(self, int(cmd.get("slot", -1)))
		"site/choose":
			r = Sites.choose(self, int(cmd.get("slot", -1)))
		"site/change":
			r = Sites.change(self)
		"event/resolve":
			r = Events.resolve(self, cmd.get("choice", ""), int(cmd.get("amount", 0)))
		"staff/pay_back":
			r = Staff.pay_back(self)
		"market/buy":
			r = Market.buy(self, cmd.get("item", ""), int(cmd.get("qty", 0)))
		"market/list":
			r = Market.buy_list(self, str(cmd.get("vendor", "")), int(cmd.get("portions", 0)))
		"market/haggle":
			r = Market.haggle(self, str(cmd.get("vendor", "")))
		"market/errand":
			r = Market.errand(self, int(cmd.get("portions", 0)))
		"menu/learn":
			r = Menu.learn(self, cmd.get("recipe", ""))
		"menu/toggle":
			r = Menu.toggle(self, cmd.get("recipe", ""), bool(cmd.get("on", true)))
		"service/menu", "service/order", "service/pickup", "service/serve", "service/clean":
			r = Service.command(self, type.get_slice("/", 1), cmd)
		"service/umbrella":
			r = Service.command(self, "umbrella", cmd)
		"shop/rename":
			r = Shop.rename(self, str(cmd.get("name", "")))
		"shop/skin":
			r = Shop.set_skin(self, str(cmd.get("skin", "")))
		"bench/buy":
			r = Customers.buy_bench(self)
		"umbrella/buy":
			r = Weather.buy_umbrella(self)
		"crew/order":
			r = Crew.order(self, str(cmd.get("who", "")), cmd.get("meal", ""))
		"crew/unorder":
			r = Crew.unorder(self, str(cmd.get("who", "")), cmd.get("meal", ""))
		"crew/confirm":
			r = Result.ok({"total": Crew.close_meal(self)}) if Crew.is_meal_open(self) else Result.fail("crew.no_meal")
		"crew/revive":
			r = Crew.revive(self, str(cmd.get("who", "")))
		"layout/move":
			r = Arrange.move(self, str(cmd.get("item", "")), Vector2(float(cmd.get("x", 0.0)), float(cmd.get("y", 0.0))), int(cmd.get("rot", 0)))
		"layout/reset":
			r = Arrange.reset(self)
		"service/cancel":
			r = Service.cancel(self)
		"day/next":
			r = _next_day()
		"game/restart_week":
			r = _restart_week()
		"reward/grant":
			r = _grant_reward(cmd.get("kind", ""))
		_:
			r = Result.fail("cmd.unknown")
	if r.ok and ["table/buy", "tier/up", "rank/up", "site/choose"].has(type):
		Arrange.settle(self, type == "rank/up" or type == "site/choose")
		if type == "rank/up":
			Weather.put_away(self)
	if r.ok and type == "bench/buy":
		Arrange.welcome_bench(self)
	if r.ok and type == "menu/learn":
		Arrange.welcome(self, cmd.get("recipe", ""))
	sync_rng()
	return r


## Chạy đồng hồ `minutes` phút game (chia bước ≤ 1 phút). Tới giờ đóng cửa thì dừng ở pha "closed".
func tick(minutes: float) -> void:
	if state.game_over:
		return
	var left := minutes
	while left > 0.0 and state.phase == "open":
		var dt := minf(1.0, left)
		left -= dt
		var before := float(state.minute)
		state.minute += dt
		_meal_breaks(before, float(state.minute))
		Weather.update(self, dt)
		Customers.update(self, dt)
		Kitchen.update(self, dt)
		Service.update(self, dt)
		var close := float(content.balance.time.close_minute)
		if state.minute >= close:
			state.minute = close
			state.phase = "closed"
			Crew.close_meal(self)
			emit_event("day/closed", {"day": state.day, "stats": state.restaurant.stats.duplicate()})
	sync_rng()


## Hết ca sáng (nghỉ trưa) và hết ca tối: cả đội ra chợ ăn.
func _meal_breaks(before: float, now: float) -> void:
	var shifts: Array = content.balance.shifts
	var lunch := float(shifts[0].kick_out)
	var dinner := float(shifts[shifts.size() - 1].kick_out)
	if before < lunch and now >= lunch:
		Crew.open_meal(self, false)
	if before < dinner and now >= dinner:
		Crew.open_meal(self, true)
	Crew.update(self)


## Sang ngày mới (chỉ khi đã đóng cửa): cuối tuần trả lương, rồi mở ngày kế tiếp.
func _next_day() -> Dictionary:
	if state.phase != "closed":
		return Result.fail("day.not_closed")
	if Calendar.is_payday(content, state.day):
		Staff.payroll(self)
		# Điện nước hằng tuần từ hạng Quán ăn (được nợ)
		Economy.charge(self, int(content.balance.get("utilities", {}).get(str(state.rank), 0)), "utilities")
	state.day += 1
	state.minute = int(content.balance.time.open_minute)
	state.phase = "open"
	state.day_started = false
	_start_day()
	return Result.ok()


## Mở đầu một ngày: chụp lại đầu tuần (để chơi lại khi phá sản), tung lễ trôi của năm, lễ hôm nay + tiền mừng, sự kiện ngẫu nhiên.
func _start_day() -> void:
	var date := Calendar.date_of(content, state.day)
	if date.weekday == 0:
		sync_rng()
		state.week_snapshot = {}
		state.week_snapshot = state.duplicate(true)
	if state.story.is_empty():
		Events.roll_story(self)
	var year := str(date.year)
	if not state.festival_starts.has(year):
		state.festival_starts[year] = Calendar.roll_floating(content, state.country, rng)
	var fest := Calendar.festival_of(content, state.country, state.day, state.festival_starts)
	state.today_festival = fest.get("id", "")
	Inventory.expire(self)
	Market.day_start(self)
	Crew.day_start(self)
	Weather.day_start(self)
	Weather.put_away(self)
	Customers.day_start(self)
	Service.sync_workers(self)
	state.day_started = true
	emit_event("day/started", {"day": state.day, "date": date})
	if not fest.is_empty():
		emit_event("festival/today", {"id": fest.id})
		# Tiền mừng chỉ nhận ở ngày đầu của lễ (Tết kéo dài 3 ngày vẫn mừng 1 lần).
		if state.day == 1 or Calendar.festival_of(content, state.country, state.day - 1, state.festival_starts).get("id", "") != fest.id:
			Economy.earn(self, int(Calendar.festival_effects(content, fest).get("gift", 0)), "festival")
	Events.roll_day(self)


## Phá sản: chơi lại từ sáng thứ Hai đầu tuần (luật 14).
func _restart_week() -> Dictionary:
	if not state.game_over:
		return Result.fail("game.not_over")
	if state.week_snapshot.is_empty():
		return Result.fail("game.no_snapshot")
	var snap: Dictionary = state.week_snapshot.duplicate(true)
	state.clear()
	state.merge(snap)
	rng.set_state(int(state.rng_state))
	state.day_started = false
	_start_day()
	emit_event("game/restarted", {"day": state.day})
	return Result.ok()


## Phần thưởng (ví dụ sau khi xem quảng cáo). Chưa nối dịch vụ quảng cáo nào: giao diện tự gọi lệnh này.
func _grant_reward(kind: String) -> Dictionary:
	match kind:
		"site_reroll":
			state.bonus_rerolls += 1
			return Result.ok()
		"rescue":
			var m: Dictionary = content.balance.money
			if not state.game_over:
				return Result.fail("reward.not_needed")
			if int(m.rescue_max) > 0 and state.rescues_used >= int(m.rescue_max):
				return Result.fail("reward.used_up")
			state.rescues_used += 1
			state.money += int(m.rescue_amount)
			state.game_over = state.money < -int(m.debt_limit)
			emit_event("game/rescued", {"money": state.money})
			return Result.ok()
	return Result.fail("reward.unknown")
