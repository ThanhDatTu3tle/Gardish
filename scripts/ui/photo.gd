extends CanvasLayer
## Chụp hình game (nút trong Cài đặt): cất hết giao diện, chụp đúng góc đang nhìn, lưu ra máy, rồi thả một tấm hình in viền trắng cho xem lại.
## Chỗ lưu: thư mục Hình ảnh của máy / Gardish. iPhone không cho ghi thẳng vào đó: lưu trong ứng dụng (muốn vào Ảnh phải có plugin, làm lúc xuất bản iOS).

const Kit := preload("res://scripts/ui/kit.gd")
const Shop := preload("res://scripts/sim/shop.gd")

const SHOW := 4.2             ## giây tấm hình nằm lại trên màn hình
const THUMB := 380.0          ## bề ngang hình nhỏ

static var to_dir := ""       ## ép chỗ lưu (dùng khi thử, khỏi rải file vào máy)

var host
var last := ""                ## đường dẫn tấm vừa lưu; "" = lưu hỏng
var _busy := false
var _flash: ColorRect
var _card: Control


func setup(p_host) -> void:
	host = p_host
	layer = 5
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)


func shoot() -> void:
	if _busy:
		return
	_busy = true
	if _card != null:
		_card.queue_free()
		_card = null
	var hidden: Array = []
	for l in host.find_children("*", "CanvasLayer", true, false):   # HUD, bong bóng, bảng, giao diện chợ: cất hết
		if l.visible:
			l.visible = false
			hidden.append(l)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	for l in hidden:
		l.visible = true
	_flash.color.a = 0.9
	create_tween().tween_property(_flash, "color:a", 0.0, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	var small: Image = img.duplicate()
	small.resize(int(THUMB * 1.5), int(THUMB * 1.5 * img.get_height() / img.get_width()), Image.INTERPOLATE_BILINEAR)
	var dir := folder()
	var file := _free_name(dir)
	var done := [ERR_BUSY]
	var job := WorkerThreadPool.add_task(func(): done[0] = img.save_png(file))   # nén PNG mất vài phần mười giây: làm ở luồng khác cho khỏi khựng
	while not WorkerThreadPool.is_task_completed(job):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(job)
	last = file if done[0] == OK else ""
	_drop(ImageTexture.create_from_image(small), dir)
	_busy = false


## Thư mục lưu hình (tạo nếu chưa có).
static func folder() -> String:
	var home := to_dir if to_dir != "" else (OS.get_system_dir(OS.SYSTEM_DIR_PICTURES) if not OS.has_feature("ios") else "")
	if home != "":
		var dir := home.path_join("Gardish")
		DirAccess.make_dir_recursive_absolute(dir)
		if DirAccess.dir_exists_absolute(dir):
			return dir
	var own := ProjectSettings.globalize_path("user://hinh-chup")
	DirAccess.make_dir_recursive_absolute(own)
	return own


static func _free_name(dir: String) -> String:
	var t := Time.get_datetime_dict_from_system()
	var stem := dir.path_join("Gardish %04d-%02d-%02d %02d.%02d.%02d" % [t.year, t.month, t.day, t.hour, t.minute, t.second])
	var out := stem + ".png"
	var n := 2
	while FileAccess.file_exists(out):
		out = "%s (%d).png" % [stem, n]
		n += 1
	return out


## Tấm hình in rơi xuống giữa đáy màn hình. Trên máy tính chạm vào là mở thư mục.
func _drop(pic: Texture2D, dir: String) -> void:
	var view := get_viewport().get_visible_rect().size
	var tall := THUMB * pic.get_height() / pic.get_width()
	var desktop := OS.has_feature("pc") and last != ""
	var card := Button.new()
	_card = card
	card.focus_mode = Control.FOCUS_NONE
	card.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		card.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	card.size = Vector2(THUMB + 36.0, tall + 122.0)
	var name_text: String = Shop.sign_text(host.game) if host.game != null else "Gardish"
	var where := "Không lưu được hình" if last == "" else ("Đã lưu vào %s/%s" % [dir.get_base_dir().get_file(), dir.get_file()] if not OS.has_feature("ios") else "Đã lưu trong ứng dụng")
	card.draw.connect(func():
		var all := Rect2(Vector2.ZERO, card.size)
		card.draw_rect(Rect2(Vector2(7, 9), card.size), Color(Kit.INK, 0.28))
		card.draw_rect(all, Color(0.99, 0.98, 0.95))
		card.draw_rect(all, Color(Kit.LINE, 0.35), false, 2.0)
		card.draw_texture_rect(pic, Rect2(18, 18, THUMB, tall), false)
		Kit.text(card, Vector2(card.size.x / 2.0, tall + 62.0), name_text, 33, Kit.LINE)
		Kit.text(card, Vector2(card.size.x / 2.0, tall + 98.0), where, 22, Kit.BRICK if last == "" else Kit.MUTED))
	if desktop:
		card.pressed.connect(func(): OS.shell_show_in_file_manager(last))
	add_child(card)
	card.pivot_offset = card.size / 2.0
	card.rotation_degrees = -2.5
	var rest := Vector2((view.x - card.size.x) / 2.0, view.y - card.size.y - 34.0)
	card.position = Vector2(rest.x, view.y + 40.0)
	var t := card.create_tween()
	t.tween_property(card, "position", rest, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(SHOW)
	t.tween_property(card, "position", Vector2(rest.x, view.y + 40.0), 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_callback(func():
		if _card == card:
			_card = null
		card.queue_free())
