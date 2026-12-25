extends RefCounted
## Cài đặt của người chơi trên máy này (không nằm trong ván chơi): user://settings.cfg.

const FILE := "user://settings.cfg"
const HUD_STEP := 0.05

static var _file: ConfigFile


static func _open() -> ConfigFile:
	if _file == null:
		_file = ConfigFile.new()
		_file.load(FILE)   # chưa có file thì dùng số mặc định
	return _file


## Cỡ HUD: 1 = cỡ vẽ gốc. Điện thoại không cho nhỏ quá để ngón tay còn bấm trúng.
static func hud_range() -> Vector2:
	return Vector2(0.65 if phone() else 0.5, 1.2)


static func hud_default() -> float:
	return 0.8 if phone() else 0.7


static func hud_scale() -> float:
	return clean_hud(float(_open().get_value("hud", "scale", hud_default())))


static func clean_hud(v: float) -> float:
	var r := hud_range()
	return clampf(snappedf(v, HUD_STEP), r.x, r.y)


static func save_hud_scale(v: float) -> void:
	_open().set_value("hud", "scale", clean_hud(v))
	_open().save(FILE)


## Điện thoại, máy tính bảng (hoặc giả làm điện thoại khi thử: --taitho).
static func phone() -> bool:
	return OS.has_feature("mobile") or OS.get_cmdline_user_args().has("--taitho")
