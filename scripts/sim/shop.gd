## Tên quán + kiểu xe. Chữ trên bảng = tên loại hàng ("Bánh mì") + tên người chơi đặt.
extends RefCounted

const Result := preload("res://scripts/sim/result.gd")

const NAME_MAX := 16
const SKINS := ["inox", "go"]


## Bỏ khoảng trắng thừa, ký tự điều khiển, chữ "Bánh mì" gõ trùng ở đầu; cắt cho vừa bảng.
static func clean(text: String) -> String:
	var out := ""
	for c in text:
		out += c if c.unicode_at(0) >= 32 else " "
	while out.contains("  "):
		out = out.replace("  ", " ")
	out = out.strip_edges()
	if out.to_lower() == "bánh mì" or out.to_lower().begins_with("bánh mì "):
		out = out.substr(7).strip_edges()
	return out.left(NAME_MAX).strip_edges()


static func rename(g, text: String) -> Dictionary:
	g.state.shop_name = clean(text)
	return Result.ok({"name": g.state.shop_name})


static func set_skin(g, id: String) -> Dictionary:
	if not SKINS.has(id):
		return Result.fail("cmd.unknown")
	g.state.cart_skin = id
	return Result.ok()


static func sign_text(g) -> String:
	var mine: String = g.state.get("shop_name", "")
	return "Bánh mì" + (" " + mine if mine != "" else "")
