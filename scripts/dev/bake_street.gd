extends SceneTree
## Vẽ chất liệu cho bối cảnh phố (assets/textures/pho/*.png): tường vôi cũ, bê tông vỉa hè, nhựa đường, cỏ, đất.
## Chạy lại khi muốn đổi màu / độ cũ: godot --headless --path . --script res://scripts/dev/bake_street.gd  rồi --import
## Chỉ vẽ một ảnh: thêm `-- da-mai` (hiện chỉ có đá mài của ghế đá).
## Mỗi ảnh lặp được theo cả hai chiều (trừ bai-xe.png: vẽ trọn một bãi).

const OUT := "res://assets/textures/pho/"

var _seed := 0


func _initialize() -> void:
	if OS.get_cmdline_user_args().has("da-mai"):
		_terrazzo()
		quit()
		return
	_wall()
	_pavement()
	_road()
	_dirt()
	_lot()
	_house()
	_terrazzo()
	quit()


func _noise(w: int, h: int, freq: float, octaves := 3) -> Image:
	var n := FastNoiseLite.new()
	_seed += 1
	n.seed = _seed
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = octaves
	return n.get_seamless_image(w, h, false, false, 0.15)


func _v(img: Image, x: int, y: int) -> float:
	return img.get_pixel(posmod(x, img.get_width()), posmod(y, img.get_height())).r


## Mảng màu kiểu tranh bột màu: nhiễu gom thành vài nấc, mép mềm.
func _patch(v: float, steps := 4.0) -> float:
	var s := v * steps
	return (floorf(s) + smoothstep(0.35, 0.65, s - floorf(s))) / steps


## Tường vôi vàng Hội An, 12 x 2,7 m: vôi loang, vệt nước mưa từ trên xuống, chân tường rêu, vài mảng tróc lòi gạch.
func _wall() -> void:
	var w := 1024
	var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var broad := _noise(w, h, 0.007)
	var fine := _noise(w, h, 0.03)
	var streak := _noise(w, 64, 0.03, 2)
	var base := Color(0.88, 0.73, 0.45)
	var pale := Color(0.91, 0.79, 0.54)
	var deep := Color(0.83, 0.66, 0.38)
	var soot := Color(0.47, 0.41, 0.33)
	var moss := Color(0.44, 0.45, 0.31)
	var holes := [[150.0, 176.0, 62.0, 26.0], [470.0, 92.0, 40.0, 17.0], [655.0, 190.0, 50.0, 22.0], [905.0, 128.0, 56.0, 20.0]]
	for y in h:
		var up := 1.0 - float(y) / h     # 1 = đỉnh tường
		for x in w:
			var b := _patch(_v(broad, x, y))
			var f := _v(fine, x, y)
			var c := base.lerp(pale, smoothstep(0.55, 0.85, b)).lerp(deep, smoothstep(0.42, 0.18, b) * 0.7)
			var s := _v(streak, x, int(y * 0.08))
			c = c.lerp(soot, smoothstep(0.52, 0.80, s) * smoothstep(0.25, 1.0, up) * 0.55)
			c = c.lerp(soot, smoothstep(0.93, 1.0, up + (f - 0.5) * 0.08) * 0.45)
			for q in holes:
				var dx: float = (x - q[0]) / q[2]
				var dy: float = (y - q[1]) / q[3]
				var d := sqrt(dx * dx + dy * dy) + (f - 0.5) * 0.9
				if d < 1.12:
					var brick := _brick(x, y, f)
					c = c.lerp(pale.darkened(0.12), smoothstep(1.12, 1.04, d)).lerp(brick, smoothstep(0.98, 0.92, d))
			c = c.lerp(moss, smoothstep(0.20, 0.05, up + (f - 0.5) * 0.16) * 0.75)
			img.set_pixel(x, y, c)
	img.save_png(OUT + "tuong.png")


func _brick(x: int, y: int, f: float) -> Color:
	var row := y / 9
	var bx := x + (row % 2) * 11
	if y % 9 < 1 or bx % 22 < 1:
		return Color(0.72, 0.62, 0.50)
	return Color(0.69, 0.40, 0.29).lerp(Color(0.60, 0.33, 0.25), fposmod(sin(row * 12.9 + (bx / 22) * 78.2) * 43758.5, 1.0)).lightened((f - 0.5) * 0.2)


## Bê tông vỉa hè cũ, 6 x 6 m: tấm lớn 1,5 m, khe sẫm, vết nứt, vệt loang. Nền dịu để bàn ghế và khách nổi lên.
func _pavement() -> void:
	var n := 512
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var broad := _noise(n, n, 0.012)
	var fine := _noise(n, n, 0.05)
	var crack := _noise(n, n, 0.011, 4)
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var tone: Array = []
	for i in 16:
		tone.append(r.randf_range(-0.035, 0.035))
	var cracked := [1, 6, 11, 12]
	var base := Color(0.655, 0.625, 0.58)
	for y in n:
		for x in n:
			var wob := int((_v(fine, x, y) - 0.5) * 5.0)
			var gx := posmod(x + wob, n)
			var gy := posmod(y + wob, n)
			var cell := (gy / 128) * 4 + gx / 128
			var v: float = tone[cell] + (_patch(_v(broad, x, y)) - 0.5) * 0.10 + (_v(fine, x, y) - 0.5) * 0.04
			var c := Color(base.r + v, base.g + v, base.b + v * 0.9)
			var edge := mini(mini(gx % 128, 127 - gx % 128), mini(gy % 128, 127 - gy % 128))
			c = c.darkened(0.19 * smoothstep(2.4, 0.8, edge) + 0.05 * smoothstep(9.0, 2.0, edge))
			if cell in cracked:
				c = c.darkened(0.24 * smoothstep(0.012, 0.004, absf(_v(crack, x, y) - 0.5)))
			img.set_pixel(x, y, c)
	img.save_png(OUT + "via-he.png")


## Nhựa đường 8 x 8 m: vá loang, sạn mờ.
func _road() -> void:
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var broad := _noise(n, n, 0.016)
	var fine := _noise(n, n, 0.12)
	for y in n:
		for x in n:
			var v := (_patch(_v(broad, x, y), 3.0) - 0.5) * 0.04 + (_v(fine, x, y) - 0.5) * 0.035
			img.set_pixel(x, y, Color(0.42 + v, 0.41 + v, 0.415 + v))
	img.save_png(OUT + "duong.png")


## Đất hoang 6 x 6 m: đất nâu, chỗ mọc cỏ dại.
func _dirt() -> void:
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var broad := _noise(n, n, 0.02)
	var fine := _noise(n, n, 0.08)
	for y in n:
		for x in n:
			var b := _patch(_v(broad, x, y))
			var f := _v(fine, x, y)
			var c := Color(0.60, 0.48, 0.35).lightened((f - 0.5) * 0.22)
			c = c.lerp(Color(0.52, 0.54, 0.33), smoothstep(0.52, 0.62, b + (f - 0.5) * 0.25))
			img.set_pixel(x, y, c)
	img.save_png(OUT + "dat-hoang.png")


## Bãi cỏ đậu xe, trọn bãi 6,6 x 4,5 m (mép dưới ảnh = phía đường): cỏ, chỗ xe hay dựng thì trơ đất, lối dắt xe ra vỉa hè.
func _lot() -> void:
	var w := 320
	var h := 218
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var broad := _noise(w, h, 0.02)
	var fine := _noise(w, h, 0.07)
	var m := w / 6.6
	for y in h:
		for x in w:
			var b := _patch(_v(broad, x, y))
			var f := _v(fine, x, y)
			var c := Color(0.53, 0.60, 0.39).lerp(Color(0.47, 0.55, 0.35), smoothstep(0.4, 0.7, b)).lightened((f - 0.5) * 0.18)
			# vùng dựng xe: dải ngang giữa bãi; lối ra: dải dọc lệch phải
			var stand := maxf(absf(x - 3.5 * m) / (2.1 * m), absf(y - 1.95 * m) / (0.8 * m))
			var path := maxf(absf(x - 3.9 * m - (y - 2.0 * m) * 0.18) / (0.7 * m), (2.0 * m - y) / (0.5 * m))
			var bare := minf(stand, path) + (f - 0.5) * 0.7 + (b - 0.5) * 0.3
			c = c.lerp(Color(0.66, 0.56, 0.41).lightened((f - 0.5) * 0.12), smoothstep(1.10, 0.90, bare))
			img.set_pixel(x, y, c)
	img.save_png(OUT + "bai-xe.png")


## Lớp vôi cũ phủ lên mọi căn nhà, 6 x 6 m, nhân với màu tường: loang phai, vệt mưa dọc, đốm mốc.
func _house() -> void:
	var n := 512
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var broad := _noise(n, n, 0.012)
	var fine := _noise(n, n, 0.045)
	var streak := _noise(n, 32, 0.045, 2)
	for y in n:
		for x in n:
			var b := _patch(_v(broad, x, y))
			var f := _v(fine, x, y)
			var c := Color(0.95, 0.94, 0.92).lerp(Color(1, 1, 1), smoothstep(0.55, 0.8, b)).lerp(Color(0.84, 0.81, 0.76), smoothstep(0.42, 0.2, b) * 0.8)
			var s := _v(streak, x, int(y * 0.05))
			c = c.lerp(Color(0.60, 0.57, 0.51), smoothstep(0.58, 0.88, s) * 0.26)
			c = c.lerp(Color(0.66, 0.68, 0.58), smoothstep(0.70, 0.82, f + (0.5 - b) * 0.25) * 0.28)
			img.set_pixel(x, y, c)
	img.save_png(OUT + "nha.png")


## Đá mài của ghế đá, 0,6 x 0,6 m: nền kem, hạt đá góc cạnh trắng, nâu, xám lẫn nhau, to nhỏ không đều.
func _terrazzo() -> void:
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var broad := _noise(n, n, 0.012)
	for y in n:
		for x in n:
			img.set_pixel(x, y, Color(0.93, 0.90, 0.83).lerp(Color(0.87, 0.83, 0.75), smoothstep(0.35, 0.65, _v(broad, x, y))))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var tones := [Color(0.99, 0.98, 0.94), Color(0.72, 0.62, 0.50), Color(0.70, 0.66, 0.61), Color(0.80, 0.72, 0.60), Color(0.98, 0.96, 0.91), Color(0.62, 0.54, 0.47)]
	for i in 240:
		var at := Vector2(rng.randf_range(0, n), rng.randf_range(0, n))
		var r := rng.randf_range(1.0, 2.6) if i % 9 != 0 else rng.randf_range(3.0, 5.2)
		var turn := rng.randf_range(0, TAU)
		var sides := rng.randi_range(4, 6)
		var chip := PackedVector2Array()
		for k in sides:
			chip.append(at + Vector2.from_angle(turn + TAU * k / sides) * r * rng.randf_range(0.65, 1.25))
		for y in range(int(at.y - r * 1.4) - 1, int(at.y + r * 1.4) + 2):
			for x in range(int(at.x - r * 1.4) - 1, int(at.x + r * 1.4) + 2):
				if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), chip):
					img.set_pixel(posmod(x, n), posmod(y, n), tones[i % tones.size()])
	img.save_png(OUT + "da-mai.png")
