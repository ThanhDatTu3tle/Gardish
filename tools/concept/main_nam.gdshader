shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://nan.gdshaderinc"
// Chủ quán nam (người chơi): tóc nâu rối, khăn đỏ buộc đầu, tạp dề nâu.
const vec3 H = vec3(0.0, 1.50, 0.0);
const vec3 SK = vec3(0.96, 0.75, 0.59);
float skull(vec3 q) { return smin(ell(q, vec3(0.40, 0.39, 0.38)), ell(q - vec3(0.0, -0.16, 0.03), vec3(0.355, 0.25, 0.34)), 0.12); }
float body(vec3 p) {
	float d = smin(ell(p - vec3(0.0, 0.93, 0.0), vec3(0.245, 0.17, 0.18)), ell(p - vec3(0.0, 0.70, 0.0), vec3(0.25, 0.24, 0.20)), 0.12);
	return d;
}
vec2 map(vec3 p) {
	vec3 s = mir(p), q = p - H, qs = mir(q); vec2 r = vec2(100.0, 0.0);
	float hd = skull(q);
	float head = smin(hd, ears(q, 0.395, -0.06, 1.0), 0.03);
	head = smin(head, ell(q - vec3(0.0, -0.09, 0.382), vec3(0.05, 0.045, 0.052)), 0.03);
	r = u(r, head, 1.0);
	float ha = hair(hd, q, 0.05, vec3(0.02, -0.20, 0.36), vec3(0.385, 0.35, 0.42), -0.17);
	ha = smax(ha, -ell(qs - vec3(0.42, -0.07, 0.0), vec3(0.11, 0.135, 0.085)), 0.02);
	// ba lọn tóc rối, cùng hất về một bên
	ha = smin(ha, cap(q, vec3(-0.16, 0.31, 0.02), vec3(-0.10, 0.455, 0.03), 0.10, 0.028), 0.05);
	ha = smin(ha, cap(q, vec3(-0.01, 0.34, 0.03), vec3(0.08, 0.505, 0.04), 0.11, 0.028), 0.05);
	ha = smin(ha, cap(q, vec3(0.15, 0.30, 0.0), vec3(0.265, 0.425, 0.01), 0.10, 0.028), 0.05);
	ha = smin(ha, cap(q, vec3(0.03, 0.30, -0.16), vec3(0.13, 0.43, -0.21), 0.11, 0.03), 0.05);
	// mái lệch: ba lọn to
	ha = smin(ha, cap(q, vec3(0.04, 0.185, 0.335), vec3(-0.12, 0.115, 0.365), 0.06, 0.035), 0.04);
	ha = smin(ha, cap(q, vec3(0.09, 0.185, 0.33), vec3(0.03, 0.105, 0.385), 0.058, 0.032), 0.04);
	ha = smin(ha, cap(q, vec3(0.13, 0.185, 0.315), vec3(0.235, 0.11, 0.32), 0.06, 0.034), 0.04);
	r = u(r, ha, 8.0);
	// khăn buộc
	r = u(r, smax(hd - 0.082, abs(q.y - 0.235 - 0.12 * q.z) - 0.045, 0.02), 5.0);
	vec3 kn = q - vec3(0.425, 0.235, 0.05);
	r = u(r, ell(kn, vec3(0.055, 0.055, 0.055)), 5.0);
	r = u(r, cap(kn, vec3(0.02, 0.01, 0.0), vec3(0.115, 0.095, 0.01), 0.026, 0.048), 5.0);
	r = u(r, cap(kn, vec3(0.02, -0.01, 0.0), vec3(0.125, -0.055, 0.01), 0.026, 0.046), 5.0);
	r = eyes(r, q, vec3(0.15, -0.02, 0.352), 1.10);
	r = u(r, cap(qs, vec3(0.105, 0.075, 0.362), vec3(0.20, 0.080, 0.325), 0.018, 0.012), 8.0);
	r = u(r, cap(p, vec3(0.0, 0.95, 0.0), vec3(0.0, 1.2, 0.0), 0.10, 0.10), 10.0);
	float b = body(p);
	float top = smax(b, -(p.y - 0.555), 0.025);
	vec3 sh = vec3(0.205, 0.96, 0.0);
	r = u(r, smin(top, sleeve(s, sh, 0.19, 0.092, 0.110), 0.05), 2.0);
	r = u(r, arm(s, sh, 0.41, 0.060, 0.050, 0.98), 10.0);
	// tạp dề
	float w = 0.135 + 0.11 * smoothstep(0.92, 0.78, p.y);
	float hip = smin(b, ell(p - vec3(0.0, 0.56, 0.0), vec3(0.262, 0.20, 0.225)), 0.05);
	float ap = smax(hip - 0.028, max(max(s.x - w, -(p.z - 0.03)), max(p.y - 1.0, -(p.y - 0.43))), 0.02);
	r = u(r, ap, 3.0);
	r = u(r, smax(hip - 0.044, max(max(s.x - 0.105, -p.z), abs(p.y - 0.60) - 0.06), 0.015), 7.0);
	r = u(r, smax(hip - 0.018, abs(p.y - 0.735) - 0.020, 0.012), 3.0);
	r = u(r, max(ell(s - vec3(0.055, 0.735, -0.235), vec3(0.06, 0.036, 0.024)), p.z), 3.0);   // nơ sau lưng
	float pt = smin(ell(p - vec3(0.0, 0.52, 0.0), vec3(0.245, 0.145, 0.205)), smax(cap(s, vec3(0.13, 0.46, 0.0), vec3(0.148, 0.12, 0.0), 0.118, 0.108), -(p.y - 0.115), 0.02), 0.05);
	r = u(r, pt, 4.0);
	r = u(r, cyl(s - vec3(0.148, 0.135, 0.0), 0.028, 0.118, 0.016), 14.0);
	vec3 fc = vec3(0.153, 0.0, 0.045);
	r = u(r, smin(foot(s, fc, vec3(0.092, 0.078, 0.148)), ell(s - vec3(0.15, 0.10, -0.01), vec3(0.08, 0.06, 0.08)), 0.04), 6.0);
	r = u(r, sole(s, fc, 0.096, 0.022, 0.158), 11.0);
	return r;
}
vec3 paint(vec3 p, float m) {
	vec3 q = p - H;
	if (m < 1.5) {
		vec3 c = blush(q, SK, vec3(0.235, -0.14, 0.30), vec3(0.0, -0.09, 0.435), 0.5);
		if (q.z > 0.0) { c = mix(c, vec3(0.50, 0.17, 0.15), arc(q.xy, vec2(0.0, -0.215), 3.4, 0.095, 0.011)); }
		return c;
	}
	if (m < 2.5) { return vec3(0.96, 0.91, 0.80); }
	if (m < 3.5) { return vec3(0.52, 0.33, 0.21); }
	if (m < 4.5) { return vec3(0.23, 0.31, 0.48); }
	if (m < 5.5) { return vec3(0.86, 0.24, 0.20); }
	if (m < 6.5) { return vec3(0.46, 0.28, 0.18); }
	if (m < 7.5) { return vec3(0.62, 0.41, 0.27); }
	if (m < 8.5) { return vec3(0.33, 0.20, 0.14); }
	if (m < 9.5) { return vec3(0.09, 0.07, 0.07); }
	if (m < 10.5) { return SK; }
	if (m < 11.5) { return vec3(0.90, 0.86, 0.78); }
	return mix(vec3(0.42, 0.50, 0.65), vec3(1.0), step(0.6, p.y));
}
#include "res://chup.gdshaderinc"
