extends RefCounted
## Ánh sáng theo giờ trong game: sáng kem, trưa sáng rõ, chiều mật ong, tối xanh tím (art bible 3.3).
## Chỉ đổi màu và độ mạnh của đèn sẵn có, không thêm lần vẽ. Viền vật vẽ không ăn đèn nên giảm theo biến toàn cục `outline_light`.

## [phút trong ngày, nắng, màu nắng, sáng nền, màu sáng nền, trời, viền, đèn đường]
const KEYS := [
	[300, 0.40, Color(1.0, 0.76, 0.62), 0.42, Color(0.80, 0.80, 0.95), Color(0.74, 0.74, 0.82), 0.75, 0.6],
	[375, 0.95, Color(1.0, 0.90, 0.76), 0.52, Color(1.0, 0.96, 0.92), Color(0.80, 0.88, 0.93), 1.0, 0.0],
	[540, 1.10, Color(1.0, 1.0, 1.0), 0.55, Color(1.0, 0.97, 0.90), Color(0.72, 0.86, 0.95), 1.0, 0.0],
	[960, 1.10, Color(1.0, 0.98, 0.93), 0.55, Color(1.0, 0.97, 0.90), Color(0.74, 0.86, 0.94), 1.0, 0.0],
	[1050, 1.05, Color(1.0, 0.80, 0.56), 0.50, Color(1.0, 0.90, 0.82), Color(0.95, 0.83, 0.70), 0.95, 0.0],
	[1110, 0.45, Color(1.0, 0.62, 0.45), 0.42, Color(0.80, 0.74, 0.92), Color(0.74, 0.60, 0.68), 0.65, 0.7],
	[1170, 0.14, Color(0.58, 0.68, 1.0), 0.34, Color(0.52, 0.58, 0.88), Color(0.15, 0.19, 0.34), 0.32, 1.0],
	[1440, 0.14, Color(0.58, 0.68, 1.0), 0.34, Color(0.52, 0.58, 0.88), Color(0.15, 0.19, 0.34), 0.32, 1.0],
]


## Trả về độ sáng đèn đường (0..1) để phố tự bật.
static func apply(minute: float, sun: DirectionalLight3D, env: Environment) -> float:
	var i := 0
	while i < KEYS.size() - 2 and minute > KEYS[i + 1][0]:
		i += 1
	var a: Array = KEYS[i]
	var b: Array = KEYS[i + 1]
	var t := clampf((minute - a[0]) / float(b[0] - a[0]), 0.0, 1.0)
	sun.light_energy = lerpf(a[1], b[1], t)
	sun.light_color = (a[2] as Color).lerp(b[2], t)
	env.ambient_light_energy = lerpf(a[3], b[3], t)
	env.ambient_light_color = (a[4] as Color).lerp(b[4], t)
	env.background_color = (a[5] as Color).lerp(b[5], t)
	RenderingServer.global_shader_parameter_set("outline_light", lerpf(a[6], b[6], t))
	return lerpf(a[7], b[7], t)
