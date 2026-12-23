shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://nan.gdshaderinc"
// Ổ bánh mì Việt Nam: vỏ giòn, hai đầu thuôn, ba đường rạch chéo, xẻ dọc bên hông và hé mở, ruột trống. Dài theo x, miệng quay +z.
const float HINGE = -0.30;   // bản lề phía lưng bánh
const float OPEN = 0.40;     // nửa trên mở lên chừng này (radian)
float loaf(vec3 p) {
	float x = abs(p.x);
	float r = 0.375 * pow(max(1.0 - pow(x / 1.05, 2.9), 0.0), 0.50);
	float d = length(vec2(p.y * (p.y > 0.0 ? 1.06 : 1.32), p.z)) - r;
	return max(d * 0.6, x - 1.035);
}
// ba đường rạch chéo trên lưng, lệch ra phía trước cho dễ thấy
float score(vec3 q) {
	float s = 9.0;
	for (int i = -1; i <= 1; i++) {
		vec2 a = q.xz - vec2(float(i) * 0.52, 0.09);
		float c = cos(0.62), n = sin(0.62);
		vec2 b = vec2(c * a.x + n * a.y, -n * a.x + c * a.y);
		s = min(s, length(vec2(b.x / 0.31, b.y / 0.075)));
	}
	return s;
}
vec3 lift(vec3 p, float a) { vec3 q = p - vec3(0.0, 0.0, HINGE); return rx(q, a) + vec3(0.0, 0.0, HINGE); }
vec2 map(vec3 p) {
	vec3 q = lift(p, OPEN), b = lift(p, OPEN * 0.5);
	float lo = smax(loaf(p), p.y - 0.0, 0.035);
	lo = smax(lo, -(p.y + 0.24), 0.05);                                              // đáy phẳng
	lo = smax(lo, -ell(p - vec3(0.0, 0.06, 0.06), vec3(0.84, 0.17, 0.24)), 0.04);     // moi bớt ruột
	float hi = smax(loaf(q), -q.y, 0.035);
	hi = smax(hi, -ell(q - vec3(0.0, -0.05, 0.06), vec3(0.82, 0.16, 0.23)), 0.04);
	float k = smoothstep(0.16, 0.24, q.y), sc = score(q);
	hi += 0.034 * smoothstep(1.0, 0.35, sc) * k;
	hi -= 0.020 * smoothstep(1.9, 1.25, sc) * smoothstep(0.80, 1.20, sc) * k;         // mép rạch nứt vểnh lên
	float back = smax(loaf(b), b.z + 0.17, 0.05);                                    // lưng bánh còn dính liền
	float d = smin(min(lo, hi), back, 0.035);
	return vec2(d, hi < lo ? 2.0 : 1.0);
}
vec3 paint(vec3 p, float m) {
	vec3 q = m > 1.5 ? lift(p, OPEN) : p, b = lift(p, OPEN * 0.5);
	float up = m > 1.5 ? q.y : -q.y, sc = score(q);
	vec3 crust = mix(vec3(0.90, 0.63, 0.30), vec3(0.72, 0.39, 0.15), smoothstep(0.06, 0.34, up));
	crust = mix(crust, vec3(0.60, 0.30, 0.11), 0.6 * smoothstep(0.74, 1.02, abs(p.x)));
	crust = mix(crust, vec3(0.96, 0.74, 0.40), 0.40 * noise(p * vec3(3.0, 7.0, 7.0)));
	if (m > 1.5) {
		float k = smoothstep(0.14, 0.22, q.y);
		crust = mix(crust, vec3(0.97, 0.84, 0.58), smoothstep(1.02, 0.75, sc) * k);
		crust = mix(crust, vec3(0.52, 0.25, 0.09), 0.55 * smoothstep(0.22, 0.0, abs(sc - 1.22)) * k);
	}
	vec3 crumb = mix(vec3(0.95, 0.86, 0.66), vec3(0.90, 0.78, 0.55), 0.5 * smoothstep(0.45, 0.85, noise(p * vec3(30.0, 44.0, 44.0))) + 0.35 * noise(p * 9.0));   // ruột xốp nhẹ
	float deep = min(-loaf(q), -loaf(b) + 0.004);
	return mix(crust, crumb, smoothstep(0.016, 0.026, deep) * (m > 1.5 ? smoothstep(0.24, 0.20, q.y) : 1.0));
}
#include "res://mon_an.gdshaderinc"
