## Chạy toàn bộ test (không cần mở trình sửa):
##   godot --headless --path . --script res://tests/run_tests.gd
## Thoát với mã 0 nếu mọi test qua, 1 nếu có test hỏng. Lỗi script (SCRIPT ERROR) trong lúc chạy test cũng tính là hỏng.
extends SceneTree


## Đếm lỗi engine / script phát ra trong lúc chạy (GDScript không có try/catch).
class ErrorCounter extends Logger:
	var count := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String, _editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		count += 1

	func _log_message(_message: String, _error: bool) -> void:
		pass


func _initialize() -> void:
	var errors := ErrorCounter.new()
	OS.add_logger(errors)
	var files: Array = []
	for f in DirAccess.get_files_at("res://tests"):
		if f.begins_with("test_") and f.ends_with(".gd") and f != "test_case.gd":
			files.append(f)
	files.sort()
	var total := 0
	var broken := 0
	var messages: Array[String] = []
	for f in files:
		var script: GDScript = load("res://tests/" + f)
		if script == null or not script.can_instantiate():
			total += 1
			broken += 1
			messages.append("%s: không nạp được file test (lỗi cú pháp ở file này hoặc file nó dùng)" % f)
			continue
		var suite = script.new()
		for m in script.get_script_method_list():
			var name: String = m.name
			if not name.begins_with("test_"):
				continue
			total += 1
			suite.current = "%s · %s" % [f.get_basename(), name]
			var before: int = suite.failures.size()
			var errors_before := errors.count
			suite.call(name)
			if errors.count > errors_before:
				suite.failures.append("%s: lỗi script khi chạy (xem SCRIPT ERROR ở trên)" % suite.current)
			if suite.failures.size() > before:
				broken += 1
		messages.append_array(suite.failures)
	for msg in messages:
		printerr("✗ ", msg)
	print("%d test, %d hỏng" % [total, broken])
	quit(1 if broken > 0 else 0)
