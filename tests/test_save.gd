extends "res://tests/test_case.gd"

const Save := preload("res://scripts/sim/save.gd")


func _script(g) -> void:
	g.state.level = 12
	g.state.money = 5000
	g.dispatch({"type": "rank/up"})
	g.dispatch({"type": "site/reroll", "slot": 1})
	g.dispatch({"type": "site/choose", "slot": 1})
	g.dispatch({"type": "staff/hire", "role": "helper"})
	g.tick(2000)
	g.dispatch({"type": "day/next"})


func test_same_seed_same_result() -> void:
	var a = new_game("vn_banhmi", 42)
	var b = new_game("vn_banhmi", 42)
	_script(a)
	_script(b)
	eq(Save.to_text(a), Save.to_text(b), "cùng seed + cùng lệnh => cùng trạng thái")


func test_different_seed_differs() -> void:
	var seen := {}
	for s in 8:
		var g = new_game("vn_banhmi", s + 1)
		_script(g)
		seen[g.state.site] = true
	check(seen.size() > 1, "seed khác phải ra mặt bằng khác ít nhất một lần")


func test_round_trip_keeps_state_and_rng() -> void:
	var g = new_game("vn_banhmi", 9)
	_script(g)
	var text: String = Save.to_text(g)
	var r: Dictionary = Save.from_text(content(), text)
	ok(r, "tải lại")
	var h = r.game
	eq(Save.to_text(h), text, "tải lại rồi lưu ra y hệt")
	eq(typeof(h.state.money), TYPE_INT, "số nguyên vẫn là int sau khi tải")
	# RNG chạy tiếp đúng chuỗi
	var x: Array = []
	var y: Array = []
	for i in 5:
		x.append(g.rng.randf())
		y.append(h.rng.randf())
	eq(x, y, "RNG tiếp tục giống hệt")


func test_rejects_bad_saves() -> void:
	fails(Save.from_text(content(), "không phải json"), "save.corrupt")
	fails(Save.from_text(content(), "{\"version\": 99}"), "save.too_new")


func test_slots_on_disk() -> void:
	var g = new_game("vn_banhmi", 3)
	_script(g)
	eq(Save.write(g, 3), OK)
	var r: Dictionary = Save.read(content(), 3)
	ok(r)
	eq(r.game.state.site, g.state.site)
	DirAccess.remove_absolute(Save.slot_path(3))
	fails(Save.read(content(), 3), "save.empty")
