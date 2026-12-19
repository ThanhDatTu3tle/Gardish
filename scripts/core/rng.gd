## Bộ sinh số ngẫu nhiên tất định của sim. Mọi ngẫu nhiên trong sim chỉ lấy từ đây (không dùng randf() toàn cục).
## Trạng thái (seed + state) được lưu trong save để tải lại vẫn ra đúng chuỗi số.
extends RefCounted

var _rng := RandomNumberGenerator.new()


func _init(seed_value: int = 1) -> void:
	_rng.seed = seed_value


func get_state() -> int:
	return _rng.state


func set_state(value: int) -> void:
	_rng.state = value


func randf() -> float:
	return _rng.randf()


## Số nguyên trong [from, to] (gồm cả hai đầu).
func range_int(from: int, to: int) -> int:
	return _rng.randi_range(from, to)


func chance(p: float) -> bool:
	return _rng.randf() < p


## Một phần tử ngẫu nhiên (null nếu mảng rỗng).
func pick(items: Array) -> Variant:
	if items.is_empty():
		return null
	return items[_rng.randi_range(0, items.size() - 1)]
