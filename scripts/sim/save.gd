## Lưu / tải ván chơi. 3 ô lưu (luật 1): user://save_1.json .. save_3.json.
## Đổi cấu trúc state: tăng balance.save_version, thêm một nhánh trong _migrate() đưa bản cũ lên bản mới.
extends RefCounted

const Content := preload("res://scripts/core/content.gd")
const Game := preload("res://scripts/sim/game.gd")
const Market := preload("res://scripts/sim/market.gd")

const SLOTS := 3


static func slot_path(slot: int) -> String:
	return "user://save_%d.json" % slot


static func to_text(game) -> String:
	game.sync_rng()
	# Chuẩn hoá (số thực tròn → số nguyên) để lưu ra rồi tải lại vẫn ra đúng chuỗi y hệt.
	return JSON.stringify(Content._normalize(game.state), "\t")


## Trả { ok: true, game } hoặc { ok: false, reason }.
static func from_text(content, text: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK:
		return {"ok": false, "reason": "save.corrupt"}
	var data: Variant = Content._normalize(json.data)
	if typeof(data) != TYPE_DICTIONARY or not data.has("version"):
		return {"ok": false, "reason": "save.corrupt"}
	var target := int(content.balance.save_version)
	if int(data.version) > target:
		return {"ok": false, "reason": "save.too_new"}
	data = _migrate(data, target)
	# Phải giữ đúng chuỗi: số nguyên dài có thể bị đổi thành số khác khi qua JSON.
	data.rng_state = str(data.rng_state)
	if not content.lines.has(data.get("line", "")):
		return {"ok": false, "reason": "save.unknown_line"}
	return {"ok": true, "game": Game.new(content, data)}


static func write(game, slot: int) -> int:
	assert(slot >= 1 and slot <= SLOTS)
	var f := FileAccess.open(slot_path(slot), FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(to_text(game))
	return OK


static func read(content, slot: int) -> Dictionary:
	if not FileAccess.file_exists(slot_path(slot)):
		return {"ok": false, "reason": "save.empty"}
	return from_text(content, FileAccess.get_file_as_string(slot_path(slot)))


static func _migrate(data: Dictionary, target: int) -> Dictionary:
	while int(data.version) < target:
		match int(data.version):
			1:   # v2: chỗ đồ đạc người chơi đã dời
				data["layout"] = {}
				data.version = 2
			2:   # v3: góc xoay đồ đạc tính bằng độ (trước là số lần xoay 90°)
				for id in data.layout:
					data.layout[id].rot = int(data.layout[id].rot) * 90
				data.version = 3
			3:   # v4: chợ sớm (hàng rộ, mối quen)
				data["market"] = Market.blank()
				data.version = 4
			_:
				push_error("Không có bước chuyển save từ v%d" % data.version)
				return data
	return data
