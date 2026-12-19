## Trạng thái ván chơi: Dictionary JSON thuần (không object, không Callable) - lưu game = JSON.stringify.
## Thêm trường mới: thêm ở create(), tăng balance.save_version và viết bước chuyển đổi trong save.gd.
extends RefCounted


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
		# tiền, cấp, sao
		"money": int(b.money.start),
		"xp": 0,
		"level": 1,
		"star": 0,
		"star_points": 0,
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
	}
	# Bếp mặc định: 1 bếp trưởng + 1 đầu bếp, có sẵn (không tính tiền thuê).
	for i in int(content.staff.default_chefs):
		state.staff.append({"id": state.next_staff_id, "role": "chef", "gift": true, "unpaid": 0, "head": i == 0})
		state.next_staff_id += 1
	return state
