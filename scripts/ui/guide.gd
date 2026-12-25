extends RefCounted
## Nội dung mục Hướng dẫn: vài trang đọc lướt để nắm luật chơi. Chỉ viết những gì game ĐANG chạy thật.
## Con số (giờ bán, giá, số món bưng...) lấy từ data/*.json qua `g.content`, đổi luật thì chữ tự đổi theo.
## Mỗi trang: { id, icon, title, rows: [[icon, tiêu đề, câu]], art } ; art = hình minh hoạ vẽ riêng trong panels.gd ("" = không có).
## icon "@green / @yellow / @red" = vòng kiên nhẫn màu đó.

const Kit := preload("res://scripts/ui/kit.gd")
const Prefs := preload("res://scripts/ui/prefs.gd")


static func pages(g) -> Array:
	var c = g.content
	var b: Dictionary = c.balance
	var rules: Dictionary = c.umbrella_rules
	var m: Dictionary = c.market
	return [
		{"id": "serve", "icon": "plate", "title": "Phục vụ khách", "art": "", "rows": [
			["menu", "Mang menu", "Khách vừa ngồi xuống thì chạm vào khách để mang menu."],
			["note", "Ghi món", "Khách xem menu xong thì chạm lần nữa để ghi món."],
			["bell", "Bưng món", "Món xong có chuông ở bàn ra món. Chạm khách đang chờ để bưng ra, mỗi lượt tối đa %d món." % int(b.service.carry_max)],
			["sponge", "Dọn bàn", "Khách ăn xong thì chạm bàn để dọn cho khách mới."],
			["bag", "Mua mang về", "Khách có túi hồng đứng ở xe, không cần menu: ghi món rồi đưa món là xong."],
		]},
		{"id": "mood", "icon": "happy", "title": "Kiên nhẫn và sao", "art": "", "rows": [
			["@green", "Xanh: khách vui", "Được kinh nghiệm và điểm sao, khách cho thêm tiền nhiều nhất."],
			["@yellow", "Vàng: bắt đầu sốt ruột", "Không được kinh nghiệm lẫn điểm sao, tiền cho thêm ít lại."],
			["@red", "Đỏ: sắp bực", "Bị trừ điểm sao. Hết vòng là khách bỏ về, trừ nặng hơn nhiều."],
			["wait", "Vòng chạy liền một mạch", "Tính từ lúc ngồi tới lúc có món, bếp đang nấu thì chậm lại."],
			["star", "Sao và cấp", "Càng nhiều sao quán càng đông. Đủ kinh nghiệm thì lên cấp, học được món mới."],
		]},
		{"id": "hours", "icon": "sun", "title": "Giờ bán, giờ nghỉ", "art": "day", "rows": [
			["guests", "%d ca mỗi ngày" % b.shifts.size(), "%s. Gần hết ca quán ngưng nhận khách mới." % ", ".join(b.shifts.map(func(s): return span(s.from, s.to)))],
			["pot", "Sức của đội", "Ghi món, bưng món, nấu ăn đều tốn sức. Hết ca đầu và ca cuối, cả đội tự đi ăn cho lại sức, tiền ăn trừ vào ví."],
			["market", "Lúc nghỉ làm gì?", "Đi chợ, học món, xếp lại quán, hoặc tăng tốc độ cho mau."],
		]},
		{"id": "food", "icon": "menu", "title": "Món ăn", "art": "gear", "rows": [
			["menu", "Học món mới", "Vào Thực đơn, đủ cấp và đủ tiền là học được. Vài món học xong quán có thêm đồ nấu."],
			["market", "Đi chợ", "Dấu ! là sắp hết đồ. Khách gọi mà hết đồ nấu thì bỏ về."],
			["box", "Đồ tươi mau hư", "Bánh mì để được %d ngày, thịt %d ngày, rau %d ngày. Đừng mua dư." % [int(c.shelf_days.bakery), int(c.shelf_days.meat), int(c.shelf_days.produce)]],
		]},
		{"id": "market", "icon": "market", "title": "Đi chợ", "art": "", "rows": [
			["sun", "Chợ sớm cạnh quán", "Họp từ %s tới %s. Chạm tấm biển Chợ cóc trên cột điện là qua chợ, đồng hồ dừng lại chờ." % [clock(m.open), clock(m.close)]],
			["walk", "Đi lại tự do", "%s hoặc chạm xuống đất để đi. Chạm sạp nào thì lại gần sạp đó, thu nhỏ để thấy cả chợ." % ("Đẩy cần ở góc trái" if Prefs.phone() else "Bấm WASD")],
			["note", "Giấy đi chợ", "Ghi sẵn hôm nay cần mua gì. Mỗi sạp bấm Mua đủ là xong, hoặc chạm một rổ để mua %d phần." % int(m.tap_qty)],
			["market", "Hàng rộ", "Mỗi ngày có một loại rẻ hơn %s, mua nhiều hôm đó cho lời." % percent(1.0 - float(m.peak_mul))],
			["heart", "Mối quen", "Mua nhiều thì người bán quý: cho thêm hàng, mách hàng rộ ngày mai, bớt giá. Mỗi sạp một ngày xin bớt được một lần."],
			["shop", "Tạp hóa bà Hai", "Hết đồ giữa ngày thì ra đây, thứ gì cũng có nhưng đắt hơn %s. Lười đi chợ thì Nhờ mua giùm, thêm %s." % [percent(float(m.shop_mul) - 1.0), percent(float(m.errand_fee))]],
		]},
		{"id": "sky", "icon": "umbrella", "title": "Mưa nắng", "art": "weather", "rows": [
			["umbrella", "Mưa thì cần dù", "Bàn có dù mới có khách ngồi. Mua dù ở Mua sắm, %d xu một cây." % int(rules.price)],
			["rain", "Trời đổ mưa", "Chạm góc bừa bộn để lấy dù ra che, tạnh thì chạm lần nữa để cất. Khách mua mang về vẫn ghé."],
			["warn", "Thiếu dù", "Mưa mà chưa đủ dù cho mọi bàn thì hôm sau mưa thêm một ngày. %d ngày đầu chưa có mưa." % int(c.weather_rules.no_rain_days)],
		]},
		{"id": "touch", "icon": "arrange", "title": "Thao tác", "art": "", "rows": [
			["eyes", "Nhìn quanh", "Kéo một ngón để xoay, chụm hai ngón để phóng to, kéo hai ngón để dời. Dùng chuột: lăn để phóng to, kéo nút phải để dời."],
			["note", "Phiếu trên dây", "Mỗi phiếu là một nhóm khách, chạm phiếu như chạm khách."],
			["tip", "Giấy nhắc việc", "Ở góc trái dưới. Chạm vào thì góc nhìn tự đưa tới chỗ cần làm."],
			["arrange", "Sắp xếp quán", "Kéo để dời, chạm món rồi bấm Xoay. Giờ game dừng lại."],
			["gear", "Cài đặt", "Chỉnh cỡ nút trên màn hình và tốc độ game."],
		]},
	]


static func percent(k: float) -> String:
	return "%d%%" % roundi(k * 100.0)


## "6:00–12:00"
static func span(from: float, to: float) -> String:
	return "%s–%s" % [clock(from), clock(to)]


static func clock(m: float) -> String:
	return "%d:%02d" % [int(m) / 60, int(m) % 60]


## Thời tiết chia theo tâm trạng khách: { good: [id], bad: [id] }, trời thường thì không kể.
static func weather_groups(content) -> Dictionary:
	var out := {"good": [], "bad": []}
	for id in content.weathers:
		var p := float(content.weathers[id].effects.get("patience", 1.0))
		if p != 1.0:
			out["good" if p > 1.0 else "bad"].append(id)
	return out
