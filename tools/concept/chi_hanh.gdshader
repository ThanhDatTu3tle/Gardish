shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://nan.gdshaderinc"
// Chị Hạnh văn phòng: tóc bob đen như mũ, sơ mi trắng, quần đỏ đô, thẻ nhân viên.
const vec3 H = vec3(0.0, 1.53, 0.0);
const vec3 SK = vec3(0.97, 0.77, 0.62);
float skull(vec3 q) { return smin(ell(q, vec3(0.39, 0.39, 0.37)), ell(q - vec3(0.0, -0.17, 0.03), vec3(0.32, 0.24, 0.31)), 0.12); }
float body(vec3 p) {
	float d = smin(ell(p - vec3(0.0, 0.98, 0.0), vec3(0.215, 0.17, 0.17)), cap(p, vec3(0.0, 0.92, 0.0), vec3(0.0, 0.72, 0.0), 0.165, 0.165), 0.08);
	return smin(d, ell(p - vec3(0.0, 0.64, -0.01), vec3(0.275, 0.17, 0.225)), 0.10);
}
vec2 map(vec3 p) {
	vec3 s = mir(p), q = p - H, qs = mir(q); vec2 r = vec2(100.0, 0.0);
	float hd = skull(q);
	r = u(r, smin(hd, ell(q - vec3(0.0, -0.085, 0.365), vec3(0.042, 0.042, 0.05)), 0.03), 1.0);
	float ha = ell(q - vec3(0.0, 0.0, -0.03), vec3(0.475, 0.455, 0.44));
	ha = smin(ha, ell(q - vec3(0.0, -0.20, -0.04), vec3(0.49, 0.26, 0.40)), 0.10);
	ha = smax(ha, -(q.y + 0.305 + 0.06 * q.z), 0.03);
	float face = max(max(abs(q.x) - 0.285 + 0.10 * smoothstep(0.0, -0.3, q.y) * 0.5, q.y - 0.115 + 0.10 * q.x), -(q.z - 0.02));
	ha = smax(ha, -face, 0.05);
	r = u(r, ha, 8.0);
	r = eyes(r, q, vec3(0.145, -0.01, 0.348), 1.08);
	r = u(r, cap(qs, vec3(0.095, 0.085, 0.350), vec3(0.205, 0.088, 0.315), 0.017, 0.012), 8.0);
	// lông mi: một nét đuôi mắt
	r = u(r, cap(qs, vec3(0.172, 0.025, 0.345), vec3(0.212, 0.048, 0.325), 0.012, 0.007), 9.0);
	r = u(r, cap(p, vec3(0.0, 1.0, 0.0), vec3(0.0, 1.25, 0.0), 0.085, 0.085), 10.0);
	float b = body(p);
	float top = smax(b - 0.012, -(p.y - 0.745), 0.02);
	vec3 sh = vec3(0.19, 1.005, 0.0);
	top = smin(top, sleeve(s, sh, 0.30, 0.082, 0.088), 0.05);
	top = smax(top, -max(s.x - 0.055 + (1.12 - p.y) * 0.35, -p.z), 0.015);
	r = u(r, top, 2.0);
	float t = dot(s - sh, AD);
	r = u(r, smax(cap(s, sh, sh + AD * 0.36, 0.098, 0.102), abs(t - 0.285) - 0.028, 0.015), 3.0);   // tay áo xắn
	r = u(r, arm(s, sh, 0.41, 0.055, 0.045, 0.88), 10.0);
	// cổ áo
	float co = smax(b - 0.04, abs(dot(s.xy - vec2(0.098, 1.075), normalize(vec2(0.75, 0.66)))) - 0.04, 0.012);
	co = smax(smax(co, abs(dot(s.xy - vec2(0.098, 1.075), normalize(vec2(-0.66, 0.75)))) - 0.075, 0.012), -p.z, 0.01);
	r = u(r, co, 3.0);
	r = u(r, b, 10.0);
	// thẻ nhân viên
	r = u(r, rbox(p - vec3(0.0, 0.875, 0.185), vec3(0.055, 0.07, 0.016), 0.012), 5.0);
	float pt = smax(b - 0.014, p.y - 0.75, 0.015);
	pt = smin(pt, smax(cap(s, vec3(0.135, 0.58, 0.0), vec3(0.145, 0.10, 0.0), 0.128, 0.088), -(p.y - 0.10), 0.02), 0.05);
	r = u(r, pt, 4.0);
	r = u(r, smax(b - 0.028, abs(p.y - 0.755) - 0.022, 0.012), 11.0);
	vec3 fc = vec3(0.148, 0.0, 0.05);
	float f = smin(foot(s, fc, vec3(0.068, 0.045, 0.125)), cap(s, vec3(0.147, 0.15, 0.0), vec3(0.147, 0.08, 0.0), 0.05, 0.05), 0.03);
	r = u(r, f, 10.0);
	r = u(r, smax(foot(s, fc, vec3(0.082, 0.06, 0.142)), -ell(s - fc - vec3(0.0, 0.125, -0.015), vec3(0.062, 0.055, 0.09)), 0.015), 6.0);
	r = u(r, sole(s, fc, 0.075, 0.016, 0.138), 6.0);
	return r;
}
vec3 paint(vec3 p, float m) {
	vec3 q = p - H;
	if (m < 1.5) {
		vec3 c = blush(q, SK, vec3(0.225, -0.13, 0.28), vec3(0.0, -0.085, 0.42), 0.5);
		if (q.z > 0.0) {
			vec2 a = q.xy - vec2(0.0, -0.205);
			c = mix(c, vec3(0.82, 0.18, 0.20), smoothstep(1.05, 0.95, length((a - vec2(0.0, 0.25 * abs(a.x))) / vec2(0.055, 0.026))));
			c = mix(c, vec3(0.50, 0.08, 0.10), arc(a, vec2(0.0, 0.002), 1.2, 0.055, 0.005));
		}
		return c;
	}
	if (m < 2.5) {
		vec3 c = vec3(0.95, 0.94, 0.91);
		if (p.z > 0.0 && p.y > 0.93) { c = mix(c, vec3(0.20, 0.42, 0.70), smoothstep(0.014, 0.010, abs(abs(p.x) - (p.y - 0.93) * 0.62))); }
		return c;
	}
	if (m < 3.5) { return vec3(0.87, 0.88, 0.89); }
	if (m < 4.5) { return vec3(0.52, 0.14, 0.20); }
	if (m < 5.5) {
		vec2 a = p.xy - vec2(0.0, 0.875); vec3 c = vec3(0.98, 0.97, 0.94);
		c = mix(c, vec3(0.20, 0.42, 0.70), step(0.038, a.y));
		c = mix(c, vec3(0.90, 0.62, 0.45), step(length(a - vec2(0.0, 0.005)), 0.024));
		return mix(c, vec3(0.45, 0.45, 0.48), step(abs(a.y + 0.042), 0.006) * step(abs(a.x), 0.032));
	}
	if (m < 6.5) { return vec3(0.17, 0.15, 0.17); }
	if (m < 8.5) { return vec3(0.15, 0.13, 0.16); }
	if (m < 9.5) { return vec3(0.09, 0.07, 0.07); }
	if (m < 10.5) { return SK; }
	if (m < 11.5) { return vec3(0.25, 0.20, 0.20); }
	return vec3(1.0);
}
#include "res://chup.gdshaderinc"
