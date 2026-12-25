extends RefCounted
## Lời người bán ở chợ sớm. Mỗi loại có vài câu, chọn theo ngày cho đỡ lặp. %s = tên món.
## Xưng hô theo người: cô Bủm vui tính, cậu Ba hiền lành chân chất, bà Hai móm mém thương người.

const LINES := {
	"bum": {
		"hello": ["Thịt mới về hồi khuya, tươi rói nghe con!", "Mở hàng cho cô đi, lấy hên!", "Lại coi thịt nè, dòm thôi không tính tiền đâu."],
		"friend": ["Mối ruột của cô tới rồi! Cô để dành miếng ngon cho con đó.", "Quán con dạo này đông ghê, cô mừng dữ lắm."],
		"peak": "%s hôm nay cô ôm nhiều quá, bán rẻ cho lẹ nè!",
		"thanks": ["Cảm ơn con! Bán đắt hàng nghe!", "Đủ cân đủ lạng, cô không ăn gian đâu à."],
		"gift": "Cô cho thêm %s nè, đừng nói ai nghe.",
		"won": "Thôi được rồi, bớt cho con đó. Miệng ngọt quá trời!",
		"lost": "Trời ơi, bớt nữa là cô bán lỗ vốn đó con!",
		"tip": "Mai %s về nhiều lắm, con nhớ ra sớm.",
		"broke": "Ví xẹp rồi hả con? Lấy ít thôi, mai ghé tiếp.",
	},
	"ba": {
		"hello": ["Rau mới cắt ngoài vườn, còn đọng sương nè.", "Lựa thoải mái đi con, rau nhà trồng đó.", "Sáng nay cậu dậy từ ba giờ hái đó."],
		"friend": ["Con tới rồi hả? Cậu lựa sẵn rổ ngon cho con nè.", "Khách quen cậu mới bán giá này đó nghe."],
		"peak": "%s đang rộ, lấy nhiều đi con!",
		"thanks": ["Cảm ơn con. Ăn ngon thì mai ghé nữa.", "Rau này để được bốn bữa đó con."],
		"gift": "Cậu cho thêm %s, về ăn lấy thảo.",
		"won": "Ừ thì bớt chút đỉnh, bán có tình có nghĩa mà.",
		"lost": "Thôi con ơi, cậu gánh cả đêm mới tới đây đó.",
		"tip": "Mai %s chín rộ, cậu chở ra cả gánh luôn.",
		"broke": "Hết tiền hả con? Lấy vừa đủ xài thôi cũng được.",
	},
	"hai": {
		"hello": ["Bánh mì mới ra lò, còn nóng hổi nè con.", "Con cần chi? Bà già rồi, nói lớn lớn chút nghe.", "Đồ khô nhà bà để lâu không sao hết."],
		"friend": ["Cháu ngoan của bà tới rồi! Ăn sáng chưa đó?", "Bà nhắc con hoài, mới nhắc đó mà con ra tới."],
		"peak": "%s bà nhập nhiều, bán rẻ cho con nè.",
		"thanks": ["Đi đường cẩn thận nghe con.", "Thiếu gì cứ ra Tạp hóa, bà bán tới tối lận."],
		"gift": "Bà dúi thêm %s cho con nè, cầm đi.",
		"won": "Ừ, bà bớt cho. Con giống thằng cháu bà ghê.",
		"lost": "Hả? Con nói gì bà nghe không rõ?",
		"tip": "Mai %s về nhiều, bà nói nhỏ cho con biết thôi đó.",
		"broke": "Thiếu tiền hả con? Mua ít thôi, đừng có ráng.",
	},
}
const SHOP := ["Chợ tan rồi thì mua ở đây, thứ gì bà cũng có.", "Mua lẻ nên mắc hơn chút nghe con."]
const ERRAND := "Thằng Tí chạy đi mua giùm rồi, đủ hết theo giấy đó!"


static func pick(list: Array, day: int) -> String:
	return list[day % list.size()]


## Câu chào khi tới sạp. peak = tên hàng rộ của sạp này hôm nay, tip = tên hàng rộ ngày mai nếu họ chịu mách ("" = không có).
static func hello(who: String, hearts: int, peak: String, tip: String, day: int) -> String:
	var l: Dictionary = LINES[who]
	if tip != "" and day % 2 == 0:
		return l.tip % tip
	if peak != "":
		return l.peak % peak
	return pick(l.friend if hearts >= 2 else l.hello, day)


## Lên tim thứ n thì được thêm gì (đọc từ data/market.json, đổi số thì câu tự đổi).
static func perk(hearts: Array, n: int) -> String:
	var now: Dictionary = hearts[n - 1]
	var was: Dictionary = hearts[n - 2] if n > 1 else {"gift": 0, "off": 0.0, "tip": false}
	if now.tip and not was.tip:
		return "từ nay sẽ mách trước hàng rộ ngày mai"
	if float(now.off) > float(was.off):
		return "bớt sẵn %d%% cho bạn" % roundi(float(now.off) * 100.0)
	return "mỗi sáng cho thêm %d phần khi mua" % int(now.gift)


## Chữ đầu viết hoa (tên món đứng đầu câu).
static func cap(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)
