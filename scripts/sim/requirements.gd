## Bộ kiểm tra điều kiện dùng chung cho mọi mốc: lên hạng, tier, bếp...
## Điều kiện khai trong dữ liệu dạng { level, pay, lots, helpers, tables_full, tier, stars, rank }.
## missing() trả danh sách còn thiếu [{ key, need, have }] (rỗng = đủ) để giao diện liệt kê; "pay" chỉ KIỂM tiền, trừ tiền là việc của lệnh.
extends RefCounted

const Staff := preload("res://scripts/sim/staff.gd")


static func missing(g, req: Dictionary) -> Array:
	var out: Array = []
	for key in req:
		var need: Variant = req[key]
		var have: Variant = value_of(g, key)
		var ok: bool
		if key == "tables_full":
			ok = (not need) or have
		else:
			ok = int(have) >= int(need)
		if not ok:
			out.append({"key": key, "need": need, "have": have})
	return out


static func is_met(g, req: Dictionary) -> bool:
	return missing(g, req).is_empty()


static func value_of(g, key: String) -> Variant:
	var s: Dictionary = g.state
	match key:
		"level":
			return s.level
		"pay":
			return s.money
		"lots":
			return s.lots
		"helpers":
			return Staff.count(g, "helper")
		"tier":
			return s.tier
		"rank":
			return s.rank
		"stars":
			return s.star
		"tables_full":
			return tables_full(g)
	push_error("Điều kiện lạ: %s" % key)
	return 0


## Đã mua đủ số bàn tối đa của tier hiện tại chưa.
static func tables_full(g) -> bool:
	var caps: Dictionary = g.content.tiers[g.state.tier].tables
	for kind in caps:
		if int(g.state.tables.get(kind, 0)) < int(caps[kind]):
			return false
	return true
