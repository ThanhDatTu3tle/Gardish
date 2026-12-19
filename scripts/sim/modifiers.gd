## Gộp hệ số nhân của một chỉ số từ mọi nguồn: tier, mặt bằng, sao, nâng cấp chỉ số.
## Thời tiết, mùa, đồ trang trí, khách quen sẽ cộng vào đây khi có các hệ thống đó.
extends RefCounted


## Tích hệ số của `key` (1.0 nếu không nguồn nào nói tới).
static func factor(g, key: String) -> float:
	var value := 1.0
	value *= float(g.content.tiers[g.state.tier].get("modifiers", {}).get(key, 1.0))
	if g.state.site != "":
		value *= float(g.content.sites[g.state.site].get("modifiers", {}).get(key, 1.0))
	if key == "traffic":
		value *= pow(float(g.content.balance.stars.traffic_per_star), g.state.star)
	if g.content.stat_defs.has(key):
		value *= stat_factor(g, key)
	return value


## Hệ số của một chỉ số nâng bằng tiền: 1 + per_level × số bậc đã mua.
static func stat_factor(g, stat: String) -> float:
	return 1.0 + float(g.content.stats.per_level) * int(g.state.stat_levels.get(stat, 0))


## Giá món theo tier (từ T3 tăng nhẹ).
static func dish_price(g) -> float:
	return float(g.content.balance.dish_price_by_tier.get(str(g.state.tier), 1.0))
