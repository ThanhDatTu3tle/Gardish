## Lớp cha của mọi file test. Mỗi hàm bắt đầu bằng test_ là một test; run_tests.gd tự tìm và chạy.
## Không dùng GUT để khỏi phụ thuộc addon; khi cần tính năng của GUT thì chuyển sau.
extends RefCounted

const Content := preload("res://scripts/core/content.gd")
const State := preload("res://scripts/sim/state.gd")
const Game := preload("res://scripts/sim/game.gd")

static var _content = null

var failures: Array[String] = []
var current := ""


## Nội dung nạp một lần cho cả bộ test (chỉ đọc nên dùng chung được).
static func content():
	if _content == null:
		_content = Content.new()
		var errors: Array[String] = _content.load_from()
		assert(errors.is_empty(), "Dữ liệu lỗi: %s" % [errors])
	return _content


## Ván mới cho test. Thời tiết đặt "nhiều mây" (không có hiệu ứng) và không đổi, để hệ số khách / kiên nhẫn dễ đoán; test thời tiết tự đặt lại.
func new_game(line: String = "vn_banhmi", seed_value: int = 7):
	var g = Game.new(content(), State.create(content(), line, seed_value))
	g.state.weather = {"id": "cloudy", "left": 1.0e9}
	return g


func check(cond: bool, msg: String = "") -> void:
	if not cond:
		failures.append("%s: %s" % [current, msg])


func eq(actual: Variant, expected: Variant, msg: String = "") -> void:
	if typeof(actual) != typeof(expected) and not (_is_num(actual) and _is_num(expected)):
		failures.append("%s: %s — kiểu khác: %s (%s) ≠ %s (%s)" % [current, msg, actual, type_string(typeof(actual)), expected, type_string(typeof(expected))])
	elif actual != expected:
		failures.append("%s: %s — được %s, mong %s" % [current, msg, actual, expected])


## Lệnh phải thành công.
func ok(result: Dictionary, msg: String = "") -> void:
	if not result.get("ok", false):
		failures.append("%s: %s — lệnh thất bại: %s %s" % [current, msg, result.get("reason"), result.get("missing", [])])


## Lệnh phải thất bại với đúng lý do.
func fails(result: Dictionary, reason: String, msg: String = "") -> void:
	if result.get("ok", false):
		failures.append("%s: %s — lệnh lẽ ra thất bại (%s) nhưng thành công" % [current, msg, reason])
	elif result.get("reason") != reason:
		failures.append("%s: %s — lý do %s, mong %s" % [current, msg, result.get("reason"), reason])


static func _is_num(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT
