## Tiền, XP (cấp người chơi) và điểm sao. Hàm tĩnh nhận `g` là đối tượng Game (scripts/sim/game.gd).
## Hai thanh riêng (luật 10.1): XP chỉ cộng, không tụt cấp; điểm sao cộng trừ, tụt được sao.
extends RefCounted

const MOODS := ["green", "yellow", "red"]


# ---------- tiền ----------

## Trả tiền cho một món mua (không được nợ): false nếu không đủ.
static func pay(g, amount: int, reason: String = "") -> bool:
	if amount <= 0:
		return true
	if g.state.money < amount:
		return false
	g.state.money -= amount
	g.emit_event("money/spent", {"amount": amount, "reason": reason})
	return true


static func earn(g, amount: int, reason: String = "") -> void:
	if amount <= 0:
		return
	g.state.money += amount
	g.emit_event("money/earned", {"amount": amount, "reason": reason})


## Hoá đơn bắt buộc (sự kiện, tiền ăn của đội...): được nợ, nợ quá debt_limit thì phá sản.
static func charge(g, amount: int, reason: String = "") -> void:
	if amount <= 0:
		return
	g.state.money -= amount
	g.emit_event("money/charged", {"amount": amount, "reason": reason})
	check_bankrupt(g)


static func check_bankrupt(g) -> void:
	if g.state.game_over:
		return
	if g.state.money < -int(g.content.balance.money.debt_limit):
		g.state.game_over = true
		g.emit_event("game/over", {"money": g.state.money})


# ---------- XP ----------

## XP cần để lên từ cấp `level` lên cấp kế tiếp: base × level^exponent (50 × n^1,5).
static func xp_for_level(content, level: int) -> int:
	var x: Dictionary = content.balance.xp
	return int(round(float(x.base) * pow(float(level), float(x.exponent))))


## Tổng XP từ cấp 1 tới khi vừa đạt `level`.
static func total_xp_to(content, level: int) -> int:
	var total := 0
	for n in range(1, level):
		total += xp_for_level(content, n)
	return total


static func add_xp(g, amount: int) -> void:
	if amount <= 0:
		return
	g.state.xp += amount
	while g.state.xp >= xp_for_level(g.content, g.state.level):
		g.state.xp -= xp_for_level(g.content, g.state.level)
		g.state.level += 1
		g.emit_event("level/up", {"level": g.state.level})


# ---------- sao ----------

## Số sao ứng với điểm sao (mỗi ngưỡng trong thresholds là điểm cần cho sao kế tiếp, cộng dồn).
static func star_of(content, points: int) -> int:
	var star := 0
	var need := 0
	for t in content.balance.stars.thresholds:
		need += int(t)
		if points >= need:
			star += 1
		else:
			break
	return mini(star, int(content.balance.stars.max))


static func add_star_points(g, delta: int) -> void:
	if delta == 0:
		return
	var before: int = g.state.star
	g.state.star_points = maxi(0, g.state.star_points + delta)
	g.state.star = star_of(g.content, g.state.star_points)
	g.state.star_peak = maxi(int(g.state.get("star_peak", 0)), g.state.star)
	if g.state.star > before:
		g.emit_event("star/up", {"star": g.state.star})
	elif g.state.star < before:
		g.emit_event("star/down", {"star": g.state.star})


## Bưng một món: `mood` là màu thanh kiên nhẫn lúc món tới bàn (green / yellow / red).
## XP chỉ cộng khi còn xanh, theo giá món (món đắt nhiều XP hơn).
static func on_dish_served(g, mood: String, price: int) -> void:
	assert(MOODS.has(mood), "mood lạ: %s" % mood)
	var b: Dictionary = g.content.balance
	if mood == "green":
		add_xp(g, int(round(price * float(b.xp.per_coin))))
	add_star_points(g, int(b.stars.points[mood]))


## Khách bỏ về (không được phục vụ, hoặc quán hết nguyên liệu): trừ nặng điểm sao, không XP.
static func on_walkout(g) -> void:
	add_star_points(g, int(g.content.balance.stars.points.walkout))


## Giao xong một đơn hàng (nông phẩm hoặc món).
static func on_order_delivered(g, value: int) -> void:
	var b: Dictionary = g.content.balance
	add_xp(g, int(round(value * float(b.xp.order_ratio))))
	add_star_points(g, int(b.stars.points.order))
