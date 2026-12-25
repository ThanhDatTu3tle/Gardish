## Màn hình thử (bước 3): chữ + nút để chơi thử luật trên PC và điện thoại trước khi có đồ hoạ.
## Bản 2 (sau góp ý "khó hiểu"): mở ra là đang DỪNG, có dòng gợi ý việc tiếp theo, chia tab, mỗi bàn một thẻ
## với đúng một nút việc cần làm, có nút "Tự phục vụ" (bot làm bồi bàn) để ngồi xem quán chạy.
## Chỉ đọc game.state để vẽ; mọi thao tác đi qua game.dispatch() như giao diện thật sau này.
extends Control

const Content := preload("res://scripts/core/content.gd")
const State := preload("res://scripts/sim/state.gd")
const Game := preload("res://scripts/sim/game.gd")
const Save := preload("res://scripts/sim/save.gd")
const Calendar := preload("res://scripts/sim/calendar.gd")
const Customers := preload("res://scripts/sim/customers.gd")
const Kitchen := preload("res://scripts/sim/kitchen.gd")
const Inventory := preload("res://scripts/sim/inventory.gd")
const Market := preload("res://scripts/sim/market.gd")
const Menu := preload("res://scripts/sim/menu.gd")
const Staff := preload("res://scripts/sim/staff.gd")
const Crew := preload("res://scripts/sim/crew.gd")
const Req := preload("res://scripts/sim/requirements.gd")
const Floor := preload("res://scripts/sim/floor.gd")
const Events := preload("res://scripts/sim/events.gd")
const Economy := preload("res://scripts/sim/economy.gd")
const Service := preload("res://scripts/sim/service.gd")
const Weather := preload("res://scripts/sim/weather.gd")
const Bot := preload("res://scripts/sim/bot.gd")

const LINE := "vn_banhmi"
const FONT_SIZE := 18
const INK := Color(0.16, 0.12, 0.09)
const SOFT := Color(0.45, 0.4, 0.35)
const ACCENT := Color(0.78, 0.31, 0.12)
const KEY_VI := {"level": "cấp", "pay": "xu", "lots": "lô đất", "helpers": "nhân viên phục vụ", "tier": "tier", "tables_full": "mua đủ bàn", "stars": "sao", "rank": "hạng"}
const PHASE_VI := {"queue": "đang xếp hàng", "wait_menu": "đang chờ menu", "reading": "đang xem menu", "wait_order": "đang chờ ghi món", "wait_food": "đang chờ món", "eating": "đang ăn"}
const KIND_VI := {"single": "Bàn đơn", "pair": "Bàn đôi", "four": "Bàn bốn", "six": "Bàn sáu"}
const MOOD_COLOR := {"green": Color(0.2, 0.6, 0.25), "yellow": Color(0.85, 0.65, 0.1), "red": Color(0.8, 0.15, 0.1)}

var content
var game
var speed := 1.0
var paused := true
var auto_serve := false
var refresh_left := 0.0
var status: Label
var hint: Label
var message: Label
var play_btn: Button
var auto_btn: Button
var next_day_btn: Button
var speed_btns: Array[Button] = []
var tabs: TabContainer
var pages := {}


func _ready() -> void:
	TranslationServer.set_locale("vi")
	content = Content.new()
	var errors: Array[String] = content.load_from()
	_build()
	if not errors.is_empty():
		message.text = "Dữ liệu lỗi: %s" % [errors]
		set_process(false)
		return
	_new_game()


func _new_game() -> void:
	var seed_value := int(Time.get_unix_time_from_system()) % 100000
	game = Game.new(content, State.create(content, LINE, seed_value))
	paused = true
	message.text = ""
	# Chạy thử tự động (chụp ảnh kiểm tra): godot --path . -- --auto
	if OS.get_cmdline_user_args().has("--auto"):
		paused = false
		auto_serve = true
		speed = 3.0
	_refresh()


# ---------- khung ----------

func _build() -> void:
	var th := Theme.new()
	th.default_font_size = FONT_SIZE
	theme = th
	var bg := ColorRect.new()
	bg.color = Color(0.97, 0.94, 0.88)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)

	var top := HBoxContainer.new()
	root.add_child(top)
	status = _label(top, "")
	status.add_theme_font_size_override("font_size", FONT_SIZE + 2)
	play_btn = _btn(top, "", _toggle_play)
	play_btn.custom_minimum_size = Vector2(150, 48)
	for s in [1.0, 2.0, 3.0]:
		speed_btns.append(_btn(top, "x%d" % int(s), _set_speed.bind(s)))
	auto_btn = _btn(top, "", _toggle_auto)
	next_day_btn = _btn(top, "Sang ngày mới", func(): _do({"type": "day/next"}))
	var small := HBoxContainer.new()
	root.add_child(small)
	for pair in [["Lưu", _save], ["Tải", _load], ["Ván mới", _new_game], ["Tiếng Việt / English", _toggle_lang]]:
		var b := _btn(small, pair[0], pair[1])
		b.custom_minimum_size = Vector2(0, 34)
		b.add_theme_font_size_override("font_size", FONT_SIZE - 3)

	var hint_box := PanelContainer.new()
	hint_box.add_theme_stylebox_override("panel", _box(Color(1.0, 0.92, 0.75), Color(0.85, 0.55, 0.2)))
	root.add_child(hint_box)
	hint = _label(hint_box, "")
	hint.add_theme_font_size_override("font_size", FONT_SIZE + 1)
	message = _label(root, "", ACCENT)

	tabs = TabContainer.new()
	tabs.size_flags_vertical = SIZE_EXPAND_FILL
	var tab_panel := StyleBoxFlat.new()
	tab_panel.bg_color = Color(0.94, 0.9, 0.83)
	tab_panel.set_corner_radius_all(8)
	tab_panel.set_content_margin_all(10)
	tabs.add_theme_stylebox_override("panel", tab_panel)
	root.add_child(tabs)
	for title in ["Phục vụ", "Đội", "Chợ & kho", "Thực đơn", "Quản lý"]:
		var scroll := ScrollContainer.new()
		scroll.name = title
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		tabs.add_child(scroll)
		var page := VBoxContainer.new()
		page.size_flags_horizontal = SIZE_EXPAND_FILL
		page.add_theme_constant_override("separation", 10)
		scroll.add_child(page)
		pages[title] = page


func _box(fill: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(12)
	return sb


func _btn(parent: Node, text: String, cb: Callable, enabled: bool = true) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 48)
	b.disabled = not enabled
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _label(parent: Node, text: String, color := INK) -> Label:
	var l := Label.new()
	l.text = text
	# Trong hàng nút (HFlowContainer) nhãn không tự xuống dòng, nếu không sẽ bị bóp còn một chữ mỗi dòng
	if not parent is HFlowContainer:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = SIZE_EXPAND_FILL
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


func _head(parent: Node, text: String) -> void:
	var l := _label(parent, text, ACCENT)
	l.add_theme_font_size_override("font_size", FONT_SIZE + 4)


func _flow(parent: Node) -> HFlowContainer:
	var f := HFlowContainer.new()
	parent.add_child(f)
	return f


func _card(parent: Node, highlight: bool = false) -> VBoxContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", _box(Color(1.0, 0.98, 0.94) if not highlight else Color(1.0, 0.94, 0.86), Color(0.85, 0.78, 0.66) if not highlight else ACCENT))
	parent.add_child(p)
	var v := VBoxContainer.new()
	p.add_child(v)
	return v


func _bar(parent: Node, ratio: float, color: Color) -> void:
	var pb := ProgressBar.new()
	pb.max_value = 100.0
	pb.value = clampf(ratio, 0.0, 1.0) * 100.0
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, 14)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(6)
	pb.add_theme_stylebox_override("fill", fill)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.88, 0.84, 0.77)
	back.set_corner_radius_all(6)
	pb.add_theme_stylebox_override("background", back)
	parent.add_child(pb)


# ---------- vòng lặp ----------

func _process(delta: float) -> void:
	if game == null:
		return
	if not paused and game.state.phase == "open" and not game.state.game_over:
		if auto_serve:
			Bot.play(game)
		game.tick(delta * speed)  # 1 phút game = 1 giây thực ở x1
		if game.state.phase == "closed":
			paused = true
	refresh_left -= delta
	# Không vẽ lại khi đang nhấn giữ (chuột / ngón tay), nếu không nút bị thay giữa chừng và cú bấm bị mất
	if refresh_left <= 0.0 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		refresh_left = 0.4
		_refresh()


func _toggle_play() -> void:
	paused = not paused
	_refresh()


func _set_speed(s: float) -> void:
	speed = s
	_refresh()


func _toggle_auto() -> void:
	auto_serve = not auto_serve
	_refresh()


func _do(cmd: Dictionary) -> void:
	var r: Dictionary = game.dispatch(cmd)
	if r.ok:
		message.text = ""
	else:
		message.text = "Chưa làm được: %s %s" % [_reason_vi(r.reason), _missing_text(r.get("missing", []))]
	_refresh()


func _reason_vi(reason: String) -> String:
	return {
		"money.not_enough": "không đủ tiền.", "req.missing": "còn thiếu điều kiện:", "staff.full": "đã đủ người (hoặc hạng này chưa thuê được).",
		"site.choose_first": "hãy chọn mặt bằng trước.", "day.not_closed": "chưa hết ngày.", "tier.need_rank_up": "phải lên hạng trước.",
		"market.not_for_sale": "chợ hôm nay không bán món này.", "stat.need_star": "cần thêm sao.", "crew.no_meal": "đội chưa tới giờ ăn.",
		"service.no_party": "khách này đã đi.", "table.full": "đã đủ số bàn của tier này.",
	}.get(reason, reason)


func _missing_text(miss: Array) -> String:
	var parts: Array = []
	for m in miss:
		parts.append("%s cần %s (đang có %s)" % [KEY_VI.get(m.key, m.key), m.need, m.have])
	return ", ".join(parts)


func _save() -> void:
	message.text = "Đã lưu." if Save.write(game, 1) == OK else "Lưu bị lỗi."


func _load() -> void:
	var r: Dictionary = Save.read(content, 1)
	if r.ok:
		game = r.game
		paused = true
		message.text = "Đã tải ván đã lưu."
	else:
		message.text = "Chưa có ván nào được lưu."


func _toggle_lang() -> void:
	TranslationServer.set_locale("en" if TranslationServer.get_locale().begins_with("vi") else "vi")


# ---------- vẽ lại ----------

func _refresh() -> void:
	var s: Dictionary = game.state
	status.text = _status_text()
	play_btn.text = "Chạy tiếp" if paused else "Tạm dừng"
	for i in speed_btns.size():
		speed_btns[i].button_pressed = false
		speed_btns[i].modulate = Color(1, 1, 1) if is_equal_approx(speed, float(i + 1)) else Color(1, 1, 1, 0.5)
	auto_btn.text = "Tự phục vụ: BẬT" if auto_serve else "Tự phục vụ: tắt"
	next_day_btn.visible = s.phase == "closed"
	play_btn.visible = s.phase != "closed"
	hint.text = _hint_text()
	for title in pages:
		var page: VBoxContainer = pages[title]
		for c in page.get_children():
			page.remove_child(c)
			c.queue_free()
	_page_service(pages["Phục vụ"])
	_page_crew(pages["Đội"])
	_page_market(pages["Chợ & kho"])
	_page_menu(pages["Thực đơn"])
	_page_manage(pages["Quản lý"])


func _clock(m: float) -> String:
	return "%02d:%02d" % [int(m) / 60, int(m) % 60]


func _status_text() -> String:
	var s: Dictionary = game.state
	var d := Calendar.date_of(content, s.day)
	var fest := ""
	if s.today_festival != "":
		fest = " · Hôm nay: " + tr(content.festival_by_id[s.today_festival].name)
	return "Ngày %d · %s · %s, tuần %d · %s · %s%s\nTiền %d xu · Cấp %d · %d sao · %s" % [
		s.day, tr(content.calendar.weekdays[d.weekday]), tr(content.calendar.seasons[d.season].name), d.week,
		_clock(s.minute), tr(content.weathers[s.weather.id].name), fest,
		s.money, s.level, s.star, tr(content.tiers[s.tier].name)]


## Một câu bảo người chơi nên làm gì bây giờ.
func _hint_text() -> String:
	var s: Dictionary = game.state
	if s.game_over:
		return "Quán phá sản (nợ quá 1.000 xu). Vào tab Quản lý: chơi lại từ đầu tuần, hoặc xem quảng cáo nhận 100 xu."
	if s.phase == "closed":
		var st: Dictionary = s.restaurant.stats
		return "Hết ngày %d. Phục vụ %d bàn, %d bàn bỏ về, bán %d món, thu %d xu. Bấm \"Sang ngày mới\"." % [s.day, st.get("served", 0), st.get("walkouts", 0), st.get("dishes", 0), int(st.get("revenue", 0)) + int(st.get("tips", 0))]
	if s.day == 1 and float(s.minute) < 330.0 and paused:
		return "Chào fen! Đồng hồ đang dừng. Quán mở lúc 06:00. Bấm \"Chạy tiếp\" để bắt đầu; khách tới thì vào tab Phục vụ bấm nút trên thẻ bàn. Muốn chỉ ngồi xem thì bật \"Tự phục vụ\"."
	if Crew.is_meal_open(game):
		return "Cả đội đang nghỉ ăn. Vào tab Đội chọn món cho mọi người, hoặc đợi tới %s game tự chọn." % _clock(s.crew.meal.until)
	if not Crew.player_ok(game):
		return "Bạn kiệt sức rồi! Vào tab Đội bấm \"Bồi dưỡng\"."
	if not Floor.accepting(game, float(s.minute)) and s.restaurant.parties.is_empty():
		return "Đang giờ nghỉ, chưa có khách. Bấm x3 cho nhanh, hoặc đi chợ / học món trong lúc chờ."
	if auto_serve:
		return "Tự phục vụ đang bật: bồi bàn tự làm việc. Fen lo đi chợ, học món, thuê người, nâng cấp."
	var t := Service.auto_task(game, Service.player(game))
	if t.is_empty():
		var me := Service.player(game)
		if not me.task.is_empty() or not me.queue.is_empty():
			return "Bồi bàn đang đi làm việc fen vừa giao. Chờ chút nhé."
		return "Chưa có việc gì. Khách tới sẽ hiện ở tab Phục vụ."
	match t.kind:
		"menu":
			return "Gợi ý: có khách đang chờ menu ở %s. Bấm \"Mang menu\"." % _table_name(Customers.find(game, t.party).table)
		"order":
			return "Gợi ý: khách ở %s xem menu xong rồi. Bấm \"Ghi món\"." % _table_name(Customers.find(game, t.party).table)
		"pickup":
			return "Gợi ý: món đã nấu xong, đang nằm ở quầy. Bấm \"Lấy món ở quầy\"."
		"serve":
			return "Gợi ý: fen đang cầm món. Bấm \"Bưng món\" ở bàn của khách."
		"clean":
			return "Gợi ý: %s dơ, khách mới không ngồi được. Bấm \"Dọn bàn\"." % _table_name(t.table)
		"umbrella":
			return "Trời mưa! Xe lề đường phải dựng dù thì khách mới ghé. Bấm \"Dựng dù\" ở thẻ bàn."
	return ""


func _table_name(id: String) -> String:
	if id == Floor.TAKEAWAY:
		return "chỗ mua mang về"
	var t := Floor.table_by_id(game, id)
	if t.is_empty():
		return id
	return "%s số %s" % [KIND_VI[t.kind], id.get_slice("_", 1)]


func _dish(id: String) -> String:
	return tr(Menu.def(game, id).get("name", id))


# ---------- tab Phục vụ ----------

func _page_service(page: VBoxContainer) -> void:
	var s: Dictionary = game.state
	var rs: Dictionary = s.restaurant
	var me := Service.player(game)
	# Quầy ra món + tay bồi bàn
	var pass_card := _card(page, Kitchen.count(game, "ready") > 0)
	_head(pass_card, "Quầy ra món")
	var ready: Array = []
	for o in rs.orders:
		if o.state == "ready":
			ready.append("%s (cho %s)" % [_dish(o.recipe), _table_name(Customers.find(game, int(o.party)).get("table", ""))])
	_label(pass_card, "Món đã xong: " + (", ".join(ready) if not ready.is_empty() else "chưa có") + " · bếp đang nấu %d, chờ nấu %d" % [Kitchen.count(game, "cooking"), Kitchen.count(game, "queued")])
	var carry: Array = []
	for oid in me.carrying:
		for o in rs.orders:
			if int(o.id) == int(oid):
				carry.append(_dish(o.recipe))
	_label(pass_card, "Trên tay bạn: " + (", ".join(carry) if not carry.is_empty() else "trống (tối đa 2 món)"), SOFT)
	var pf := _flow(pass_card)
	_btn(pf, "Lấy món ở quầy", func(): _do({"type": "service/pickup"}), not ready.is_empty())
	if not me.queue.is_empty():
		_btn(pf, "Huỷ các việc đã giao (%d)" % me.queue.size(), func(): _do({"type": "service/cancel"}))
	# Các bàn
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	page.add_child(grid)
	var by_table := {}
	for p in rs.parties:
		if p.table != "":
			by_table[p.table] = p
	for t in Floor.tables(game):
		_table_card(grid, t, by_table.get(t.id, {}), me)
	# Mang về + xếp hàng
	var extra: Array = rs.parties.filter(func(p): return p.table == "" or p.table == Floor.TAKEAWAY)
	if not extra.is_empty():
		var c := _card(page)
		_head(c, "Khách mua mang về / đang xếp hàng")
		for p in extra:
			_party_block(c, p, me)


func _table_card(parent: Node, t: Dictionary, p: Dictionary, me: Dictionary) -> void:
	var s: Dictionary = game.state
	var dirty: bool = s.restaurant.dirty.has(t.id)
	var card := _card(parent, not p.is_empty() or dirty)
	card.custom_minimum_size = Vector2(380, 0)
	_label(card, "%s số %s (%d ghế)%s" % [KIND_VI[t.kind], t.id.get_slice("_", 1), t.seats, " · có dù" if s.umbrellas.open.has(t.id) else ""], ACCENT)
	if p.is_empty():
		if dirty:
			_label(card, "Bàn dơ - khách mới không ngồi được.")
			_btn(card, "Dọn bàn", func(): _do({"type": "service/clean", "table": t.id}))
		else:
			_label(card, "Trống", SOFT)
	else:
		_party_block(card, p, me)
	if s.rank == 1 and int(s.umbrellas.owned) > 0 and Weather.raining(game):
		var umb: bool = s.umbrellas.open.has(t.id)
		_btn(card, "Thu dù" if umb else "Dựng dù", func(): _do({"type": "service/umbrella", "table": t.id, "open": not umb}))


func _party_block(card: VBoxContainer, p: Dictionary, me: Dictionary) -> void:
	var rs: Dictionary = game.state.restaurant
	var mood := Customers.mood(game, p)
	_label(card, "%d khách %s" % [p.size, PHASE_VI.get(p.phase, p.phase)] + (" (mua mang về)" if p.takeaway else ""))
	if p.phase != "eating" and p.phase != "reading":
		_bar(card, float(p.patience) / maxf(1.0, float(p.patience_max)), MOOD_COLOR[mood])
	var dishes: Array = []
	for o in rs.orders:
		if int(o.party) == int(p.id):
			dishes.append("%s (%s)" % [_dish(o.recipe), {"queued": "chờ nấu", "cooking": "đang nấu", "ready": "ở quầy", "carried": "trên tay", "served": "đã bưng"}.get(o.state, o.state)])
	if not dishes.is_empty():
		_label(card, "Món: " + ", ".join(dishes), SOFT)
	match p.phase:
		"wait_menu":
			_btn(card, "Mang menu", func(): _do({"type": "service/menu", "party": p.id}))
		"wait_order":
			_btn(card, "Ghi món", func(): _do({"type": "service/order", "party": p.id}))
		"wait_food":
			var mine: bool = rs.orders.any(func(o): return int(o.party) == int(p.id) and me.carrying.has(o.id))
			_btn(card, "Bưng món" if mine else "Chờ món (lấy ở quầy trước)", func(): _do({"type": "service/serve", "party": p.id}), mine)


# ---------- tab Đội ----------

func _page_crew(page: VBoxContainer) -> void:
	var s: Dictionary = game.state
	if Crew.is_meal_open(game):
		var meal: Dictionary = s.crew.meal
		var mc := _card(page, true)
		_head(mc, "Gọi món cho đội (bữa %s) · hoá đơn %d xu · game tự chọn lúc %s" % ["tối" if meal.dinner else "trưa", Crew.meal_bill(game), _clock(meal.until)])
		for who in meal.who:
			var names: Array = []
			for id in meal.orders.get(who, []):
				names.append(tr(Crew.meal_def(game, id).name))
			_label(mc, "%s: %s" % [_member_name(who), ", ".join(names) if not names.is_empty() else "chưa gọi"])
			var f := _flow(mc)
			for d in content.crew.meals:
				_btn(f, "%s (%d xu, +%d sức)" % [tr(d.name), d.price, d.energy], func(): _do({"type": "crew/order", "who": who, "meal": d.id}))
		_btn(mc, "Xong, chốt bữa ăn", func(): _do({"type": "crew/confirm"}))
	var c := _card(page)
	_head(c, "Sức của đội")
	for m in Crew.members(game):
		var e := Crew.energy(game, m)
		var top := Crew.max_of(game, m.role)
		var extra := " · đang bị nợ lương nên làm chậm" if m.ref != null and int(m.ref.get("unpaid", 0)) > 0 else ""
		_label(c, "%s: %d/%d sức%s" % [_member_name(m.key), int(e), top, extra], MOOD_COLOR.red if e <= 0.0 else INK)
		_bar(c, e / float(top), Color(0.3, 0.55, 0.8))
		if e <= 0.0:
			_btn(c, "Bồi dưỡng (%d xu)" % Crew.revive_cost(game), func(): _do({"type": "crew/revive", "who": m.key}))


func _member_name(key: String) -> String:
	if key == Crew.PLAYER:
		return "Bạn (bồi bàn)"
	for p in game.state.staff:
		if str(p.id) == key:
			return "%s%s #%s" % [tr(content.roles[p.role].name), " trưởng" if p.get("head", false) else "", key]
	return key


# ---------- tab Chợ & kho ----------

func _page_market(page: VBoxContainer) -> void:
	var s: Dictionary = game.state
	var c := _card(page)
	_head(c, "Kho")
	var soon := Inventory.expiring_soon(game)
	var items: Array = s.inventory.keys()
	items.sort()
	var lines: Array = []
	for item in items:
		lines.append("%s %d%s" % [tr(content.items[item].name), Inventory.count(game, item), " (mai hư %d)" % soon[item] if soon.has(item) else ""])
	_label(c, " · ".join(lines) if not lines.is_empty() else "Kho trống!")
	var mc := _card(page)
	_head(mc, "%s hôm nay - giá đổi mỗi ngày" % tr(content.ranks[s.rank].market))
	var ids: Array = content.items.keys()
	ids.sort()
	for item in ids:
		if not Market.on_sale(game, item):
			continue
		var f := _flow(mc)
		_label(f, "%s - %d xu  " % [tr(content.items[item].name), roundi(Market.unit(game, item))])
		for q in [1, 5, 10]:
			_btn(f, "Mua %d" % q, func(): _do({"type": "market/buy", "item": item, "qty": q}))


# ---------- tab Thực đơn ----------

func _page_menu(page: VBoxContainer) -> void:
	var s: Dictionary = game.state
	var on := _card(page)
	_head(on, "Món đang có")
	for id in s.menu.unlocked:
		var f := _flow(on)
		var active: bool = s.menu.active.has(id)
		_label(f, "%s - %d xu  " % [_dish(id), Menu.price(game, id)])
		_btn(f, "Đang bán (bấm để tắt)" if active else "Đang tắt (bấm để bán)", func(): _do({"type": "menu/toggle", "recipe": id, "on": not active}))
	var learn := _card(page)
	_head(learn, "Món học được")
	for id in content.recipes_for(s.line):
		var r: Dictionary = content.recipes[id]
		if s.menu.unlocked.has(id) or int(r.rank) > s.rank:
			continue
		var f := _flow(learn)
		_label(f, "%s - bán %d xu, cần cấp %d  " % [_dish(id), r.price, r.unlock.level], INK if s.level >= int(r.unlock.level) else SOFT)
		_btn(f, "Học (%d xu)" % r.unlock.cost, func(): _do({"type": "menu/learn", "recipe": id}))
	var fest := _card(page)
	_head(fest, "Món ngày lễ (chỉ bán quanh ngày lễ)")
	for id in content.fest_dishes:
		var d: Dictionary = content.fest_dishes[id]
		if content.festival_by_id[d.festival].country != s.country:
			continue
		var f := _flow(fest)
		var learned: bool = s.menu.festival.has(id)
		_label(f, "%s - dịp %s%s  " % [tr(d.name), tr(content.festival_by_id[d.festival].name), " (đã học)" if learned else ""])
		if not learned:
			_btn(f, "Học (%d xu)" % content.festival_dishes.learn_cost, func(): _do({"type": "menu/learn", "recipe": id}))


# ---------- tab Quản lý ----------

func _page_manage(page: VBoxContainer) -> void:
	var s: Dictionary = game.state
	if s.game_over:
		var go := _card(page, true)
		_head(go, "Phá sản")
		_btn(go, "Chơi lại từ sáng thứ Hai đầu tuần", func(): _do({"type": "game/restart_week"}))
		_btn(go, "Xem quảng cáo (+100 xu)", func(): _do({"type": "reward/grant", "kind": "rescue"}))
	if not s.event.is_empty() and not s.event.resolved:
		var def: Dictionary = content.events[s.event.id]
		var ec := _card(page, true)
		_head(ec, "Sự kiện hôm nay: " + tr(def.name))
		var f := _flow(ec)
		if def.has("pay"):
			_btn(f, "Trả %d xu" % Events.pay_cost(game, def), func(): _do({"type": "event/resolve", "choice": "pay"}))
		if def.has("pay_min"):
			_btn(f, "Giúp %d xu" % def.pay_min, func(): _do({"type": "event/resolve", "choice": "pay", "amount": def.pay_min}))
		if def.has("refuse"):
			_btn(f, "Từ chối", func(): _do({"type": "event/resolve", "choice": "refuse"}))
		if def.has("guard_role") and Staff.count(game, "guard") > 0:
			_btn(f, "Để bảo vệ ra mặt", func(): _do({"type": "event/resolve", "choice": "guard"}))
	if not s.site_offer.is_empty():
		var sc := _card(page, true)
		_head(sc, "Chọn mặt bằng mới (mỗi thẻ đổi được 1 lần)")
		for i in s.site_offer.cards.size():
			var id: String = s.site_offer.cards[i]
			var f := _flow(sc)
			_label(f, "%s %s  " % [tr(content.sites[id].name), content.sites[id].modifiers])
			_btn(f, "Đổi thẻ", func(): _do({"type": "site/reroll", "slot": i}), int(s.site_offer.rerolls[i]) > 0)
			_btn(f, "Chọn", func(): _do({"type": "site/choose", "slot": i}))
	var pc := _card(page)
	_head(pc, "Lên hạng, nâng quán")
	_progress(pc, "Lên hạng", {"type": "rank/up"}, content.ranks.get(s.rank + 1, {}))
	_progress(pc, "Nâng tier", {"type": "tier/up"}, content.tiers.get(s.tier + 1, {}))
	_progress(pc, "Nâng bếp", {"type": "kitchen/up"}, content.kitchens.get(s.kitchen + 1, {}))
	var f2 := _flow(pc)
	if s.rank >= 2:
		_btn(f2, "Mở lô đất (%d/3)" % s.lots, func(): _do({"type": "lot/clear"}))
		_btn(f2, "Đổi mặt bằng (2.000 xu)", func(): _do({"type": "site/change"}))
	if s.rank == 1:
		_btn(f2, "Mua dù che mưa (đang có %d)" % s.umbrellas.owned, func(): _do({"type": "umbrella/buy"}))
	var tc := _card(page)
	_head(tc, "Bàn ghế")
	var tf := _flow(tc)
	for kind in ["single", "pair", "four", "six"]:
		var cap := int(content.tiers[s.tier].tables[kind])
		if cap > 0:
			_btn(tf, "%s %d/%d - mua %d xu" % [KIND_VI[kind], s.tables.get(kind, 0), cap, content.table_kinds[kind].cost], func(): _do({"type": "table/buy", "kind": kind}))
	var nc := _card(page)
	_head(nc, "Nhân sự (lương trả tối Chủ nhật)")
	for role in content.roles:
		var cap := Staff.cap(game, role)
		var n := Staff.count(game, role)
		if cap == 0 and n == 0:
			continue
		var rf := _flow(nc)
		_label(rf, "%s %d/%d - lương %d xu/tuần  " % [tr(content.roles[role].name), n, cap, content.roles[role].wage])
		if content.roles[role].get("hireable", true):
			_btn(rf, "Thuê (%d xu)" % content.roles[role].hire_cost, func(): _do({"type": "staff/hire", "role": role}), n < cap)
	if Staff.owed(game) > 0:
		_btn(nc, "Trả bù lương đang nợ (%d xu)" % Staff.owed(game), func(): _do({"type": "staff/pay_back"}))
	var uc := _card(page)
	_head(uc, "Nâng cấp (mỗi sao mở thêm 1 bậc)")
	for stat in content.stat_defs:
		var lvl := int(s.stat_levels.get(stat, 0))
		var cost := int(content.stats.costs[lvl]) if lvl < int(content.stats.max_level) else 0
		_btn(uc, "%s - bậc %d/5 - %d xu" % [tr(content.stat_defs[stat].name), lvl, cost], func(): _do({"type": "stat/upgrade", "stat": stat}))


func _progress(card: VBoxContainer, label: String, cmd: Dictionary, next: Dictionary) -> void:
	if next.is_empty():
		_label(card, "%s: đã cao nhất" % label, SOFT)
		return
	var miss := Req.missing(game, next.get("requires", {}))
	var f := _flow(card)
	_btn(f, "%s → %s" % [label, tr(next.name)], func(): _do(cmd), miss.is_empty())
	if not miss.is_empty():
		_label(f, "  còn thiếu: " + _missing_text(miss), SOFT)
