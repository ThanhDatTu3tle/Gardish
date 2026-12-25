extends SceneTree
## Nướng sẵn lưới sạp chợ (stalls.gd) để mở game nhanh. Chạy lại mỗi khi sửa hình trong stalls.gd (có test nhắc):
## godot --headless --path . --script res://scripts/dev/bake_market.gd

const Stalls := preload("res://scripts/view/stalls.gd")


func _initialize() -> void:
	for id in Stalls.LIST:
		var made: Array = Stalls.make(id)
		var n := []
		for i in 3:
			ResourceSaver.save(made[i], Stalls.BAKED % [id, i], ResourceSaver.FLAG_COMPRESS)
			n.append(made[i].surface_get_array_index_len(0) / 3 if made[i].get_surface_count() > 0 else 0)
		print("%s: %d tam giác có viền, %d không viền, bóng %d" % [id, n[0], n[1], n[2]])
	quit()
