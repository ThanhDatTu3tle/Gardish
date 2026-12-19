## Nội dung tĩnh của game: nạp từ res://data/*.json, ép kiểu số, kiểm tra tham chiếu chéo.
## Dùng: var content := Content.new(); var errors := content.load_from("res://data/")
## errors rỗng = dữ liệu hợp lệ. Không bao giờ sửa nội dung sau khi nạp (chỉ đọc).
extends RefCounted

const DEFAULT_DIR := "res://data/"
const REQUIRE_KEYS := ["level", "pay", "lots", "helpers", "tables_full", "tier", "stars", "rank"]
const TABLE_KINDS := ["single", "pair", "four", "six"]

var balance: Dictionary = {}
var calendar: Dictionary = {}
var countries: Dictionary = {} ## id -> def
var lines: Dictionary = {} ## id -> def
var ranks: Dictionary = {} ## int id -> def
var tiers: Dictionary = {} ## int id -> def
var table_kinds: Dictionary = {} ## id -> def
var kitchens: Dictionary = {} ## int id -> def
var stats: Dictionary = {} ## bản gốc stats.json
var stat_defs: Dictionary = {} ## id -> def
var staff: Dictionary = {} ## bản gốc staff.json
var roles: Dictionary = {} ## id -> def
var lots: Dictionary = {} ## bản gốc lots.json
var sites: Dictionary = {} ## id -> def
var site_rules: Dictionary = {} ## offer_size, rerolls_per_card
var festivals: Array = []

var _errors: Array[String] = []


func load_from(dir: String = DEFAULT_DIR) -> Array[String]:
	_errors.clear()
	balance = _read(dir, "balance.json")
	calendar = _read(dir, "calendar.json")
	countries = _index(_read(dir, "countries.json"), "countries")
	lines = _index(_read(dir, "business_lines.json"), "business_lines")
	ranks = _index(_read(dir, "ranks.json"), "ranks")
	tiers = _index(_read(dir, "tiers.json"), "tiers")
	table_kinds = _index(_read(dir, "tables.json").get("kinds", []), "tables")
	kitchens = _index(_read(dir, "kitchens.json"), "kitchens")
	stats = _read(dir, "stats.json")
	stat_defs = _index(stats.get("upgradable", []), "stats")
	staff = _read(dir, "staff.json")
	roles = _index(staff.get("roles", []), "staff")
	lots = _read(dir, "lots.json")
	var site_file: Dictionary = _read(dir, "sites.json")
	sites = _index(site_file.get("sites", []), "sites")
	site_rules = {"offer_size": site_file.get("offer_size", 3), "rerolls_per_card": site_file.get("rerolls_per_card", 1)}
	festivals = _read(dir, "festivals.json").get("festivals", [])
	if _errors.is_empty():
		_validate()
	return _errors.duplicate()


## Số ngày một mùa / một năm (từ calendar.json).
func days_per_season() -> int:
	return int(calendar.days_per_week) * int(calendar.weeks_per_season)


func days_per_year() -> int:
	return days_per_season() * calendar.seasons.size()


# ---------- nạp ----------

func _read(dir: String, file: String) -> Variant:
	var path := dir.path_join(file)
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		_errors.append("Không đọc được %s" % path)
		return {}
	var json := JSON.new()
	if json.parse(text) != OK:
		_errors.append("%s dòng %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return {}
	return _normalize(json.data)


## JSON của Godot trả mọi số về float: số nguyên thì đổi lại thành int; bỏ các khoá ghi chú bắt đầu bằng "_".
static func _normalize(value: Variant) -> Variant:
	match typeof(value):
		TYPE_FLOAT:
			var f: float = value
			if f == floorf(f) and absf(f) < 9.0e15:
				return int(f)
			return f
		TYPE_ARRAY:
			var out: Array = []
			for v in value:
				out.append(_normalize(v))
			return out
		TYPE_DICTIONARY:
			var out := {}
			for k in value:
				if str(k).begins_with("_"):
					continue
				out[k] = _normalize(value[k])
			return out
	return value


func _index(list: Variant, what: String) -> Dictionary:
	var out := {}
	if typeof(list) != TYPE_ARRAY:
		_errors.append("%s: cần một mảng" % what)
		return out
	for def in list:
		if not def.has("id"):
			_errors.append("%s: có mục thiếu id" % what)
			continue
		if out.has(def.id):
			_errors.append("%s: trùng id %s" % [what, def.id])
		out[def.id] = def
	return out


# ---------- kiểm tra ----------

func _validate() -> void:
	for id in lines:
		if not countries.has(lines[id].country):
			_errors.append("business_lines %s: không có quốc gia %s" % [id, lines[id].country])
	_check_sequence(ranks, 1, "ranks")
	_check_sequence(tiers, 0, "tiers")
	_check_sequence(kitchens, 1, "kitchens")
	for id in ranks:
		var first: int = ranks[id].first_tier
		if not tiers.has(first) or int(tiers[first].rank) != id:
			_errors.append("ranks %s: first_tier %s không thuộc hạng này" % [id, first])
		_check_requires(ranks[id].get("requires", {}), "ranks %s" % id)
	for id in tiers:
		var t: Dictionary = tiers[id]
		if not ranks.has(t.rank):
			_errors.append("tiers %s: không có hạng %s" % [id, t.rank])
		for kind in t.tables:
			if not table_kinds.has(kind):
				_errors.append("tiers %s: loại bàn lạ %s" % [id, kind])
		for kind in t.get("gifts", {}).get("tables", {}):
			if not table_kinds.has(kind):
				_errors.append("tiers %s: tặng loại bàn lạ %s" % [id, kind])
		for role in t.get("gifts", {}).get("staff", {}):
			if not roles.has(role):
				_errors.append("tiers %s: tặng vị trí lạ %s" % [id, role])
		_check_requires(t.get("requires", {}), "tiers %s" % id)
	for kind in TABLE_KINDS:
		if not table_kinds.has(kind):
			_errors.append("tables: thiếu loại %s" % kind)
	for id in kitchens:
		_check_requires(kitchens[id].get("requires", {}), "kitchens %s" % id)
	var costs: Array = stats.get("costs", [])
	if costs.size() != int(stats.get("max_level", 0)):
		_errors.append("stats: số mức giá (%d) khác max_level" % costs.size())
	for id in sites:
		var s: Dictionary = sites[id]
		if not countries.has(s.country):
			_errors.append("sites %s: không có quốc gia %s" % [id, s.country])
		if not ranks.has(s.rank):
			_errors.append("sites %s: không có hạng %s" % [id, s.rank])
	for country in countries:
		for rank_id in ranks:
			if not ranks[rank_id].get("site_choice", false):
				continue
			var n := sites_for(country, rank_id).size()
			if n > 0 and n < int(site_rules.offer_size):
				_errors.append("sites: %s hạng %s chỉ có %d mặt bằng, cần ≥ %d" % [country, rank_id, n, site_rules.offer_size])
	var seen := {}
	for f in festivals:
		var where := "festivals %s" % f.get("id", "?")
		if not countries.has(f.get("country", "")):
			_errors.append("%s: không có quốc gia" % where)
		if int(f.season) < 0 or int(f.season) >= calendar.seasons.size():
			_errors.append("%s: mùa sai" % where)
		if int(f.day) < 1 or int(f.day) > days_per_season():
			_errors.append("%s: ngày %s ngoài 1..%d" % [where, f.day, days_per_season()])
		var key := "%s/%s/%s" % [f.country, f.season, f.day]
		if seen.has(key):
			_errors.append("%s: trùng ngày với %s" % [where, seen[key]])
		seen[key] = f.id


func _check_sequence(dict: Dictionary, start: int, what: String) -> void:
	for i in dict.size():
		if not dict.has(start + i):
			_errors.append("%s: id phải liền nhau từ %d, thiếu %d" % [what, start, start + i])


func _check_requires(req: Dictionary, where: String) -> void:
	for k in req:
		if not REQUIRE_KEYS.has(k):
			_errors.append("%s: điều kiện lạ '%s'" % [where, k])


## Mặt bằng của một nước ở một hạng (theo thứ tự id để kết quả tất định).
func sites_for(country: String, rank_id: int) -> Array:
	var out: Array = []
	var ids := sites.keys()
	ids.sort()
	for id in ids:
		if sites[id].country == country and int(sites[id].rank) == rank_id:
			out.append(id)
	return out
