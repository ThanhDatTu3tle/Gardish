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
	if state.game_over and type != "reward/grant":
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
		"day/next":
			r = _next_day()
		"reward/grant":
			r = _grant_reward(cmd.get("kind", ""))
		_:
			r = Result.fail("cmd.unknown")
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
		state.minute += dt
		# (các hệ thống khách, bếp, phục vụ... sẽ cập nhật ở đây)
		var close := float(content.balance.time.close_minute)
		if state.minute >= close:
			state.minute = close
			state.phase = "closed"
			emit_event("day/closed", {"day": state.day})
	sync_rng()


## Sang ngày mới (chỉ khi đã đóng cửa): cuối tuần trả lương, rồi mở ngày kế tiếp.
func _next_day() -> Dictionary:
	if state.phase != "closed":
		return Result.fail("day.not_closed")
	if Calendar.is_payday(content, state.day):
		Staff.payroll(self)
	state.day += 1
	state.minute = int(content.balance.time.open_minute)
	state.phase = "open"
	var date := Calendar.date_of(content, state.day)
	emit_event("day/started", {"day": state.day, "date": date})
	var fest := Calendar.festival_of(content, state.country, state.day)
	if not fest.is_empty():
		emit_event("festival/today", {"id": fest.id})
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
			if state.rescues_used >= int(m.rescue_max):
				return Result.fail("reward.used_up")
			state.rescues_used += 1
			state.money += int(m.rescue_amount)
			state.game_over = state.money < -int(m.debt_limit)
			emit_event("game/rescued", {"money": state.money})
			return Result.ok()
	return Result.fail("reward.unknown")
