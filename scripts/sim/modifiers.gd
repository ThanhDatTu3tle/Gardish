## Gộp hệ số nhân của một chỉ số từ mọi nguồn: tier, mặt bằng, sao, nâng cấp chỉ số.
## Thời tiết, mùa, đồ trang trí, khách quen sẽ cộng vào đây khi có các hệ thống đó.
extends RefCounted

const Calendar := preload("res://scripts/sim/calendar.gd")
const Events := preload("res://scripts/sim/events.gd")


## Tích hệ số của `key` (1.0 nếu không nguồn nào nói tới).
static func factor(g, key: String) -> float:
	var value := 1.0
	value *= float(g.content.tiers[g.state.tier].get("modifiers", {}).get(key, 1.0))
	if g.state.site != "":
		value *= float(g.content.sites[g.state.site].get("modifiers", {}).get(key, 1.0))
	if key == "traffic":
		var stars: Dictionary = g.content.balance.stars
		value *= pow(float(stars.traffic_per_star), g.state.star)
		# Tụt về 0 sao sau khi đã từng có sao: không còn mức chuẩn của lúc mới mở quán.
		if g.state.star == 0 and int(g.state.get("star_peak", 0)) > 0:
			value *= float(stars.fallen_zero_traffic)
	if g.state.today_festival != "" and key != "gift":
		var fest: Dictionary = g.content.festival_by_id[g.state.today_festival]
		value *= float(Calendar.festival_effects(g.content, fest).get(key, 1.0))
	value *= float(Events.active_effects(g).get(key, 1.0))
	value *= float(g.content.weathers.get(g.state.weather.id, {}).get("effects", {}).get(key, 1.0))
	if g.content.stat_defs.has(key):
		value *= stat_factor(g, key)
	return value


## Hệ số của một chỉ số nâng bằng tiền: 1 + per_level × số bậc đã mua.
static func stat_factor(g, stat: String) -> float:
	return 1.0 + float(g.content.stats.per_level) * int(g.state.stat_levels.get(stat, 0))


## Giá món theo tier (từ T3 tăng nhẹ).
static func dish_price(g) -> float:
	return float(g.content.balance.dish_price_by_tier.get(str(g.state.tier), 1.0))


## Hệ số giờ đông khách của mô hình đang chơi tại phút `minute` (business_lines.json rush).
static func rush(g, minute: float) -> float:
	for r in g.content.lines[g.state.line].get("rush", []):
		if minute >= float(r.from) and minute < float(r.to):
			return float(r.factor)
	return 1.0
