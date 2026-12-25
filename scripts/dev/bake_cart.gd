extends SceneTree
## Nướng sẵn lưới xe inox (cart_inox.gd) để mở game nhanh. Chạy lại mỗi khi sửa hình trong cart_inox.gd (có test nhắc):
## godot --headless --path . --script res://scripts/dev/bake_cart.gd

const CartInox := preload("res://scripts/view/cart_inox.gd")


func _initialize() -> void:
	var made: Array = CartInox.make()
	for i in made.size():
		ResourceSaver.save(made[i], CartInox.BAKED % i, ResourceSaver.FLAG_COMPRESS)
		print("lưới %d: %d tam giác" % [i, made[i].surface_get_array_index_len(0) / 3])
	quit()
