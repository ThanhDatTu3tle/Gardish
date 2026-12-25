## Trạng thái ván chơi: Dictionary JSON thuần (không object, không Callable) - lưu game = JSON.stringify.
## Thêm trường mới: thêm ở create(), tăng balance.save_version và viết bước chuyển đổi trong save.gd.
extends RefCounted

const Menu := preload("res://scripts/sim/menu.gd")
const Market := preload("res://scripts/sim/market.gd")


static func create(content, line_id: String, seed_value: int) -> Dictionary:
	assert(content.lines.has(line_id), "dòng quán lạ: %s" % line_id)
	var b: Dictionary = content.balance
	var tier0: Dictionary = content.tiers[0]
	var state := {
		"version": int(b.save_version),
		"seed": seed_value,
		"rng_state": "",
		"line": line_id,
		"country": content.lines[line_id].country,
		# đồng hồ
		"day": 1,
		"minute": int(b.time.open_minute),
		"phase": "open",
		"day_started": false,
		"festival_starts": {},
		"today_festival": "",
		"event": {},
		"story": {},
		"week_snapshot": {},
		# tiền, cấp, sao
		"money": int(b.money.start),
		"xp": 0,
		"level": 1,
		"star": 0,
		"star_points": 0,
		"star_peak": 0,
		"game_over": false,
		"rescues_used": 0,
		# tiến trình
		"rank": 1,
		"tier": 0,
		"kitchen": 1,
		"lots": 0,
		"tables": (tier0.tables as Dictionary).duplicate(),
		"stat_levels": {},
		"site": "",
		"site_offer": {},
		"bonus_rerolls": 0,
		# nhân sự
		"staff": [],
		"next_staff_id": 1,
		# đội, thời tiết
		"crew": {"player": float(content.crew.max_energy), "revives": 0, "dinner_ate": [], "first_day": true, "meal": {}},
		"weather": {"id": "sunny", "left": 0.0},
		"umbrellas": {"owned": 0, "open": [], "line": false},   # line = cây dù be của bàn ra món (có sẵn) đang bung
		"rain": {"today": false, "again": false},               # hôm nay có mưa chưa; hôm nay là ngày mưa thêm vì thiếu dù
		"bench": 0,
		"shop_name": "",        # tên người chơi đặt; bảng trên xe ghi "Bánh mì <tên>" (shop.gd)
		"cart_skin": "inox",    # kiểu xe: "inox" mặc định, "go" = xe gỗ mái bạt
		"layout": {},   # chỗ người chơi đã dời: { id món: { x, y, rot (độ) } } (arrange.gd)
		# kho, chợ, thực đơn
		"inventory": {},
		"prices": {},
		"market": Market.blank(),   # hàng rộ, mối quen, xin bớt (market.gd)
		"menu": {"unlocked": Menu.starting(content, line_id), "active": Menu.starting(content, line_id), "festival": []},
		# quán đang chạy (khách, món, người phục vụ)
		"restaurant": {"parties": [], "next_party": 1, "orders": [], "next_order": 1, "dirty": [], "workers": [],
			"traffic": 1.0, "spawn_in": -1.0, "since_spawn": 0.0, "stats": {}},
	}
	var start: Dictionary = content.start_inventory.get(line_id, {})
	for item in start:
		var def: Dictionary = content.items[item]
		var shelf := int(content.shelf_days.get(def.category, 0))
		state.inventory[item] = [{"qty": int(start[item]), "exp": 0 if shelf <= 0 else shelf}]
	# Bếp mặc định: 1 bếp trưởng + 1 đầu bếp, có sẵn (không tính tiền thuê).
	for i in int(content.staff.default_chefs):
		state.staff.append({"id": state.next_staff_id, "role": "chef", "gift": true, "unpaid": 0, "owed": 0, "head": i == 0, "energy": float(content.crew.max_energy_by_role.get("chef", content.crew.max_energy))})
		state.next_staff_id += 1
	return state
