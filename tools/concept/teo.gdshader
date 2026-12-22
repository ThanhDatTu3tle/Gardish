shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://nan.gdshaderinc"
// Tèo sinh viên: cao, ốm nhom, tóc chỉa, kính tròn to, mắt ngái ngủ.
const vec3 H = vec3(0.0, 1.655, 0.0);
const vec3 SK = vec3(0.94, 0.72, 0.55);
float skull(vec3 q) { return smin(ell(q, vec3(0.36, 0.37, 0.35)), ell(q - vec3(0.0, -0.18, 0.02), vec3(0.29, 0.25, 0.30)), 0.12); }
vec2 map(vec3 p) {
	vec3 s = mir(p), q = p - H, qs = mir(q); vec2 r = vec2(100.0, 0.0);
	float hd = skull(q);
	float head = smin(hd, ears(q, 0.355, -0.06, 1.05), 0.03);
	head = smin(head, ell(q - vec3(0.0, -0.09, 0.345), vec3(0.052, 0.06, 0.07)), 0.03);
	r = u(r, head, 1.0);
	float ha = hair(hd, q, 0.04, vec3(0.0, -0.19, 0.33), vec3(0.36, 0.38, 0.40), -0.10);
	ha = smin(ha, cap(q, vec3(0.0, 0.26, 0.10), vec3(0.03, 0.55, 0.16), 0.14, 0.03), 0.05);
	ha = smin(ha, cap(q, vec3(-0.17, 0.24, 0.03), vec3(-0.32, 0.47, 0.06), 0.13, 0.03), 0.05);
	ha = smin(ha, cap(q, vec3(0.17, 0.24, 0.02), vec3(0.34, 0.43, 0.02), 0.13, 0.03), 0.05);
	ha = smin(ha, cap(q, vec3(0.0, 0.22, -0.15), vec3(-0.02, 0.45, -0.30), 0.14, 0.03), 0.05);
	r = u(r, ha, 8.0);
	r = eyes(r, q, vec3(0.135, -0.015, 0.315), 1.0);
	// mí mắt sụp
	r = u(r, smax(ell(qs - vec3(0.135, -0.012, 0.318), vec3(0.046, 0.055, 0.042)), -(q.y - 0.002), 0.008), 10.0);
	// kính
	vec3 g = qs - vec3(0.14, -0.015, 0.355);
	r = u(r, torz(rx(g, 0.0), 0.108, 0.017), 11.0);
	r = u(r, cap(qs, vec3(0.0, 0.0, 0.375), vec3(0.04, 0.0, 0.365), 0.014, 0.014), 11.0);
	r = u(r, cap(qs, vec3(0.245, 0.01, 0.345), vec3(0.355, 0.0, 0.03), 0.015, 0.015), 11.0);
	r = u(r, cap(p, vec3(0.0, 1.15, 0.0), vec3(0.0, 1.45, 0.0), 0.085, 0.085), 10.0);
	float b = smin(ell(p - vec3(0.0, 1.13, 0.0), vec3(0.22, 0.13, 0.155)), ell(p - vec3(0.0, 0.88, 0.0), vec3(0.235, 0.30, 0.185)), 0.12);
	b = smax(b, -(p.y - 0.70), 0.025);
	b = smax(b, -(length(p.xz * vec2(1.0, 1.1)) - 0.115 + (1.24 - p.y) * 1.2), 0.02);
	vec3 sh = vec3(0.185, 1.145, 0.0);
	r = u(r, smin(b, sleeve(s, sh, 0.23, 0.082, 0.112), 0.05), 2.0);
	r = u(r, arm(s, sh, 0.52, 0.05, 0.042, 0.92), 10.0);
	float pt = smin(ell(p - vec3(0.0, 0.69, 0.0), vec3(0.205, 0.12, 0.17)), smax(cap(s, vec3(0.11, 0.66, 0.0), vec3(0.132, 0.42, 0.0), 0.108, 0.122), -(p.y - 0.42), 0.02), 0.05);
	r = u(r, pt, 4.0);
	r = u(r, smin(cap(s, vec3(0.13, 0.46, 0.0), vec3(0.14, 0.12, 0.0), 0.056, 0.048), ell(s - vec3(0.131, 0.375, 0.025), vec3(0.06, 0.05, 0.055)), 0.03), 10.0);
	r = u(r, cyl(s - vec3(0.14, 0.15, 0.0), 0.05, 0.064, 0.02), 14.0);
	vec3 fc = vec3(0.145, 0.0, 0.055);
	r = u(r, smin(foot(s, fc, vec3(0.088, 0.075, 0.155)), ell(s - vec3(0.14, 0.10, -0.01), vec3(0.075, 0.06, 0.08)), 0.04), 6.0);
	r = u(r, sole(s, fc, 0.092, 0.024, 0.165), 5.0);
	return r;
}
vec3 paint(vec3 p, float m) {
	vec3 q = p - H;
	if (m < 1.5) {
		vec3 c = blush(q, SK, vec3(0.20, -0.16, 0.28), vec3(0.0, -0.09, 0.41), 0.4);
		if (q.z > 0.0) { c = mix(c, vec3(0.45, 0.20, 0.16), arc(q.xy, vec2(0.02, -0.235), -1.0, 0.065, 0.010)); }
		return c;
	}
	if (m < 2.5) {
		vec3 c = vec3(0.95, 0.53, 0.20);
		if (p.z > 0.0) {
			vec2 a = p.xy - vec2(0.0, 0.94);
			float k = abs(mod(atan(a.x, a.y) + 0.6283, 1.2566) - 0.6283);   // ngôi sao năm cánh
			float l = length(a), R = 0.105, i = 0.052;
			vec2 v = l * vec2(sin(k), cos(k)), tip = vec2(0.0, R), inn = i * vec2(sin(0.6283), cos(0.6283));
			vec2 e = inn - tip;
			c = mix(c, vec3(0.99, 0.95, 0.84), smoothstep(0.003, -0.003, (v.x * -e.y + (v.y - tip.y) * e.x) / length(e)));
		}
		return c;
	}
	if (m < 4.5) { return vec3(0.79, 0.68, 0.50); }
	if (m < 5.5) { return vec3(0.86, 0.30, 0.24); }
	if (m < 6.5) { return vec3(0.93, 0.92, 0.89); }
	if (m < 8.5) { return vec3(0.17, 0.14, 0.16); }
	if (m < 9.5) { return vec3(0.09, 0.07, 0.07); }
	if (m < 10.5) { return SK; }
	if (m < 11.5) { return vec3(0.16, 0.15, 0.18); }
	return vec3(0.97, 0.97, 0.95);
}
#include "res://chup.gdshaderinc"
