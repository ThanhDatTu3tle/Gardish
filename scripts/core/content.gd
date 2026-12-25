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
var events: Dictionary = {} ## id -> def
var festival_by_id: Dictionary = {} ## id -> def
var festival_dishes: Dictionary = {} ## bản gốc festival_dishes.json
var items: Dictionary = {} ## id -> def
var shelf_days: Dictionary = {} ## nhóm hàng -> số ngày dùng được (0 = không hư)
var season_price: Dictionary = {} ## { in, off }
var season_bonus: float = 1.0 ## món hợp mùa bán đắt hơn
var fest_dishes: Dictionary = {} ## id -> món ngày lễ (ingredients đã đổi sang { id: số })
var recipes: Dictionary = {} ## id -> def
var start_inventory: Dictionary = {} ## dòng quán -> { nguyên liệu: số lượng }
var layouts: Dictionary = {}
var crew: Dictionary = {}
var weathers: Dictionary = {} ## id -> def
var weather_rules: Dictionary = {}
var umbrella_rules: Dictionary = {}
var market: Dictionary = {} ## market.json: giờ chợ, sạp, mối quen, xin bớt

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
	events = _index(_read(dir, "events.json").get("events", []), "events")
	festival_by_id = _index(festivals, "festivals")
	festival_dishes = _read(dir, "festival_dishes.json")
	var item_file: Dictionary = _read(dir, "items.json")
	items = _index(item_file.get("items", []), "items")
	shelf_days = item_file.get("shelf_days", {})
	season_price = item_file.get("season_price", {"in": 1.0, "off": 1.0})
	var recipe_file: Dictionary = _read(dir, "recipes.json")
	recipes = _index(recipe_file.get("recipes", []), "recipes")
	start_inventory = recipe_file.get("start_inventory", {})
	season_bonus = float(recipe_file.get("season_bonus", 1.0))
	for d in festival_dishes.get("dishes", []):
		var fd: Dictionary = d.duplicate(true)
		var ing := {}
		for s in d.get("ingredients", []):
			var parts: PackedStringArray = str(s).split(":")
			ing[parts[0]] = int(parts[1]) if parts.size() > 1 else 1
		fd.ingredients = ing
		fest_dishes[d.id] = fd
	layouts = _read(dir, "layouts.json")
	crew = _read(dir, "crew.json")
	var wf: Dictionary = _read(dir, "weathers.json")
	weathers = _index(wf.get("weathers", []), "weathers")
	weather_rules = {"no_rain_days": wf.get("no_rain_days", 0)}
	umbrella_rules = wf.get("umbrella", {})
	market = _read(dir, "market.json")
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
	var time_cfg: Dictionary = balance.time
	for id in lines:
		if not countries.has(lines[id].country):
			_errors.append("business_lines %s: không có quốc gia %s" % [id, lines[id].country])
		for r in lines[id].get("rush", []):
			if int(r.from) >= int(r.to) or int(r.from) < int(time_cfg.open_minute) or int(r.to) > int(time_cfg.close_minute):
				_errors.append("business_lines %s: giờ đông khách %s–%s sai" % [id, r.from, r.to])
	for id in fest_dishes:
		var d: Dictionary = fest_dishes[id]
		if not festival_by_id.has(d.get("festival", "")):
			_errors.append("festival_dishes %s: không có lễ %s" % [id, d.get("festival")])
		# Chỉ kiểm nguyên liệu cho nước đã có dữ liệu chợ (Việt Nam ở Early Access)
		elif festival_by_id[d.festival].country == "vn":
			for ing in d.ingredients:
				if not items.has(ing):
					_errors.append("festival_dishes %s: không có nguyên liệu %s" % [id, ing])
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
	# Mỗi ngày (cả các ngày lễ trôi có thể rơi vào) chỉ được có một lễ.
	var seen := {}
	var week_len := int(calendar.days_per_week)
	for f in festivals:
		var where := "festivals %s" % f.get("id", "?")
		if not countries.has(f.get("country", "")):
			_errors.append("%s: không có quốc gia" % where)
		if int(f.season) < 0 or int(f.season) >= calendar.seasons.size():
			_errors.append("%s: mùa sai" % where)
		var days: Array = []
		if f.has("week"):
			var length := int(f.get("length", 1))
			if int(f.week) < 1 or int(f.week) > int(calendar.weeks_per_season) or length < 1 or length > week_len:
				_errors.append("%s: tuần %s / số ngày %s sai" % [where, f.week, length])
			else:
				days = range((int(f.week) - 1) * week_len + 1, int(f.week) * week_len + 1)
		elif int(f.get("day", 0)) < 1 or int(f.day) > days_per_season():
			_errors.append("%s: ngày %s ngoài 1..%d" % [where, f.get("day"), days_per_season()])
		else:
			days = [int(f.day)]
		for d in days:
			var key := "%s/%s/%s" % [f.country, f.season, d]
			if seen.has(key):
				_errors.append("%s: trùng ngày với %s" % [where, seen[key]])
			seen[key] = f.id
	for id in items:
		var it: Dictionary = items[id]
		if not it.get("infinite", false) and not shelf_days.has(it.get("category", "")):
			_errors.append("items %s: nhóm hàng lạ %s" % [id, it.get("category")])
	var stalls: Array = market.get("vendors", []).map(func(v): return v.stall)
	for id in items:
		if not items[id].get("infinite", false) and not stalls.has(items[id].get("stall", "")):
			_errors.append("items %s: không có người bán cho sạp %s" % [id, items[id].get("stall")])
	if market.get("haggle", {}).get("chance", []).size() != market.get("hearts", []).size() + 1:
		_errors.append("market: haggle.chance phải có đủ cho 0..%d tim" % market.get("hearts", []).size())
	for id in recipes:
		var r: Dictionary = recipes[id]
		if not lines.has(r.get("line", "")):
			_errors.append("recipes %s: không có dòng quán %s" % [id, r.get("line")])
		for ing in r.get("ingredients", {}):
			if not items.has(ing):
				_errors.append("recipes %s: không có nguyên liệu %s" % [id, ing])
		if not ranks.has(int(r.get("rank", 0))):
			_errors.append("recipes %s: hạng %s sai" % [id, r.get("rank")])
		if int(r.get("difficulty", 0)) < 8 or int(r.difficulty) > 40:
			_errors.append("recipes %s: độ khó phải 8..40" % id)
	for line_id in start_inventory:
		if not lines.has(line_id):
			_errors.append("start_inventory: dòng quán lạ %s" % line_id)
		for ing in start_inventory[line_id]:
			if not items.has(ing):
				_errors.append("start_inventory %s: nguyên liệu lạ %s" % [line_id, ing])
	for id in weathers:
		if weathers[id].get("season_weights", []).size() != calendar.seasons.size():
			_errors.append("weathers %s: cần trọng số cho đủ %d mùa" % [id, calendar.seasons.size()])
	if not layouts.has("default"):
		_errors.append("layouts: thiếu bố cục default")
	for id in events:
		var e: Dictionary = events[id]
		if e.has("guard_role") and not roles.has(e.guard_role):
			_errors.append("events %s: vị trí lạ %s" % [id, e.guard_role])
		if e.has("story_days") and (e.story_days.size() != 2 or int(e.story_days[0]) > int(e.story_days[1])):
			_errors.append("events %s: story_days phải là [từ, tới]" % id)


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


## Món của một dòng quán, theo thứ tự trong recipes.json.
func recipes_for(line_id: String) -> Array:
	var out: Array = []
	for id in recipes:
		if recipes[id].line == line_id:
			out.append(id)
	return out


## Bố cục cho dòng quán / mặt bằng (chưa có riêng thì dùng default).
func layout_for(key: String, rank := 1) -> Dictionary:
	for k in ["%s@%d" % [key, rank], key, "default@%d" % rank]:
		if layouts.has(k):
			return layouts[k]
	return layouts.default
