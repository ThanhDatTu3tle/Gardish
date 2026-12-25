shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_premul_alpha, depth_draw_never;
// Than hồng + lửa nhỏ + tàn lửa + khói mỏng cho bếp nướng. Tất cả trong MỘT lưới, một lần vẽ, chuyển động tính trong shader
// (không hạt, không đèn, không texture) nên gần như không tốn máy.
// COLOR.r = loại (0 than, 0.33 lửa, 0.66 tàn, 1 khói), COLOR.g = lệch pha, UV = góc của tấm (x: -1..1, y: 0..1), UV2 = nửa rộng, cao (mét)

uniform float power : hint_range(0.0, 1.0) = 1.0;   // 0 = bếp tắt, 1 = đang nướng
uniform vec3 smoke_color = vec3(0.62, 0.60, 0.58);
uniform float smoke_alpha = 0.30;   // bàn hấp dùng lại phần khói làm hơi nước: trắng, dày hơn
uniform float smoke_wisp = 0.0;    // 1 = xé thành sợi như hơi nước, 0 = cụm tròn mờ

varying flat float kind;
varying flat float phase;
varying float life;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	kind = COLOR.r;
	phase = COLOR.g;
	life = 0.0;
	if (kind > 0.1) {
		// tấm luôn quay mặt về camera
		mat3 to_model = transpose(mat3(MODEL_MATRIX));
		vec3 right = to_model * INV_VIEW_MATRIX[0].xyz;
		vec3 up = to_model * INV_VIEW_MATRIX[1].xyz;
		vec2 size = UV2;
		if (kind < 0.5) {            // lửa: liếm cao thấp, ngọn lắc nhẹ
			float t = TIME * (1.3 + phase) + phase * 40.0;
			float lick = 0.55 + 0.30 * sin(t * 2.3) + 0.15 * sin(t * 5.7);
			size.y *= max(lick, 0.0) * power;
			up = normalize(mix(vec3(0.0, 1.0, 0.0), up, 0.4));
			VERTEX += right * sin(t * 3.1) * 0.012 * UV.y;
		} else {                     // tàn lửa và khói: bay lên rồi tan
			bool smoke = kind > 0.8;
			life = fract(TIME * (smoke ? 0.16 : 0.42) + phase);
			VERTEX.y += life * (smoke ? 0.55 : 0.34);
			VERTEX.x += (smoke ? 0.10 : 0.05) * life * sin(TIME * 0.9 + phase * 20.0);
			size *= smoke ? 0.5 + life * 1.3 : 1.0 - life * 0.6;
		}
		VERTEX += right * UV.x * size.x + up * UV.y * size.y;
	}
}

void fragment() {
	vec3 col;
	float a;       // độ che nền
	if (kind < 0.1) {                       // mặt than: cục than đen, khe rực đỏ, sáng lên tối xuống như có gió thổi
		vec2 p = UV * vec2(26.0, 24.0);
		float lump = noise(p);
		float breath = noise(UV * 3.0 + vec2(TIME * 0.35, TIME * 0.22));
		float hot = smoothstep(0.62, 0.20, lump) * (0.45 + 0.75 * breath) * power;
		col = mix(vec3(0.030, 0.022, 0.022), vec3(0.95, 0.13, 0.015), smoothstep(0.05, 0.55, hot));
		col = mix(col, vec3(1.0, 0.55, 0.12), smoothstep(0.62, 1.15, hot));
		a = 1.0;
	} else if (kind < 0.5) {                // ngọn lửa: gốc vàng, ngọn cam đỏ, hơi trong
		float w = max((1.0 - UV.y) * (0.55 + 1.1 * UV.y), 0.001);
		float body = smoothstep(w, w * 0.35, abs(UV.x)) * smoothstep(0.0, 0.12, UV.y) * smoothstep(1.0, 0.9, UV.y);
		col = mix(vec3(1.0, 0.66, 0.16), vec3(0.95, 0.16, 0.02), smoothstep(0.1, 0.85, UV.y + abs(UV.x) * 0.4)) * body * 0.85;
		a = body * 0.62;                    // ít che nền: cộng sáng là chính
	} else if (kind < 0.8) {                // tàn lửa
		float d = length(vec2(UV.x, UV.y * 2.0 - 1.0));
		float on = smoothstep(1.0, 0.2, d) * (1.0 - life) * power;
		col = vec3(1.0, 0.45, 0.10) * on;
		a = on * 0.6;
	} else {                                // khói mỏng
		float d = length(vec2(UV.x, UV.y * 2.0 - 1.0));
		a = smoothstep(1.0, 0.0, d) * smoke_alpha * smoothstep(0.0, 0.2, life) * (1.0 - life) * power;
		a *= mix(1.0, smoothstep(0.30, 0.75, noise(UV * vec2(1.6, 2.2) + vec2(phase * 31.0, phase * 17.0 - TIME * 0.45))) * 1.5, smoke_wisp);
		col = smoke_color * a;
	}
	ALBEDO = col;
	ALPHA = a;
}
