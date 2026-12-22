shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://nan.gdshaderinc"
// Anh Bảy phòng gym: vai rộng khổng lồ, chân nhỏ xíu, đầu trọc, mày rậm, băng trán.
const vec3 H = vec3(0.0, 1.56, 0.03);
const vec3 SK = vec3(0.80, 0.55, 0.38);
float skull(vec3 q) { return smin(ell(q, vec3(0.325, 0.355, 0.335)), rbox(q - vec3(0.0, -0.17, 0.03), vec3(0.285, 0.155, 0.27), 0.13), 0.10); }
float body(vec3 p) {
	vec3 s = mir(p);
	float d = smin(ell(p - vec3(0.0, 1.0, -0.01), vec3(0.42, 0.25, 0.25)), ell(p - vec3(0.0, 0.70, 0.0), vec3(0.255, 0.23, 0.20)), 0.14);
	d = smin(d, ell(s - vec3(0.17, 1.02, 0.165), vec3(0.175, 0.13, 0.115)), 0.04);
	return smin(d, cap(s, vec3(0.05, 1.20, -0.03), vec3(0.28, 1.13, -0.03), 0.11, 0.09), 0.08);
}
vec2 map(vec3 p) {
	vec3 s = mir(p), q = p - H, qs = mir(q); vec2 r = vec2(100.0, 0.0);
	float hd = skull(q);
	float head = smin(hd, ears(q, 0.325, -0.06, 0.95), 0.03);
	head = smin(head, ell(q - vec3(0.0, -0.085, 0.335), vec3(0.075, 0.062, 0.065)), 0.03);
	r = u(r, head, 1.0);
	r = u(r, smax(hd - 0.026, abs(q.y - 0.145 + 0.10 * q.z) - 0.048, 0.02), 14.0);
	r = eyes(r, q, vec3(0.115, -0.005, 0.318), 0.95);
	r = u(r, cap(qs, vec3(0.055, 0.052, 0.345), vec3(0.185, 0.082, 0.29), 0.034, 0.030), 8.0);
	r = u(r, smax(hd - 0.016, max(length((q - vec3(0.0, -0.305, 0.27)) * vec3(1.0, 1.1, 0.6)) - 0.075, -q.z), 0.012), 8.0);   // chòm râu cằm
	r = u(r, cap(p, vec3(0.0, 1.05, 0.0), vec3(0.0, 1.32, 0.02), 0.17, 0.15), 10.0);
	float b = body(p);
	r = u(r, b, 10.0);
	float tk = smax(b - 0.018, -(p.y - 0.56), 0.02);
	tk = smax(tk, s.x - 0.215 - 0.35 * smoothstep(1.0, 0.80, p.y), 0.02);
	tk = smax(tk, -(length((p.xy - vec2(0.0, 1.28)) * vec2(1.0, 0.72)) - 0.145), 0.02);
	r = u(r, tk, 2.0);
	vec3 sh = vec3(0.395, 1.075, 0.0);
	float a = ell(s - sh, vec3(0.165, 0.165, 0.16));
	a = smin(a, cap(s, sh + AD * 0.06, sh + AD * 0.24, 0.125, 0.115), 0.06);
	a = smin(a, arm(s, sh, 0.50, 0.105, 0.072, 1.15), 0.05);
	r = u(r, a, 10.0);
	float t = dot(s - sh, AD);
	r = u(r, smax(cap(s, sh + AD * 0.3, sh + AD * 0.55, 0.103, 0.092), abs(t - 0.465) - 0.034, 0.015), 5.0);   // băng cổ tay
	float pt = smin(ell(p - vec3(0.0, 0.53, 0.0), vec3(0.245, 0.13, 0.20)), smax(cap(s, vec3(0.13, 0.48, 0.0), vec3(0.148, 0.30, 0.0), 0.118, 0.128), -(p.y - 0.295), 0.02), 0.05);
	r = u(r, pt, 4.0);
	r = u(r, smin(cap(s, vec3(0.147, 0.34, 0.0), vec3(0.152, 0.12, 0.0), 0.066, 0.052), ell(s - vec3(0.150, 0.225, -0.025), vec3(0.068, 0.075, 0.062)), 0.03), 10.0);
	r = u(r, cyl(s - vec3(0.152, 0.145, 0.0), 0.03, 0.066, 0.018), 14.0);
	vec3 fc = vec3(0.157, 0.0, 0.05);
	r = u(r, smin(foot(s, fc, vec3(0.088, 0.075, 0.145)), ell(s - vec3(0.152, 0.095, -0.01), vec3(0.078, 0.055, 0.08)), 0.04), 6.0);
	r = u(r, sole(s, fc, 0.092, 0.023, 0.155), 14.0);
	return r;
}
vec3 paint(vec3 p, float m) {
	vec3 q = p - H;
	if (m < 1.5) {
		vec3 c = blush(q, SK, vec3(0.20, -0.13, 0.27), vec3(0.0, -0.085, 0.40), 0.35);
		c = mix(c, vec3(0.52, 0.40, 0.33), 0.35 * smoothstep(0.02, 0.12, q.y));   // đầu trọc còn chân tóc
		if (q.z > 0.0) { c = mix(c, vec3(0.42, 0.18, 0.14), arc(q.xy, vec2(0.0, -0.195), -3.0, 0.075, 0.012)); }
		return c;
	}
	if (m < 2.5) { return vec3(0.38, 0.72, 0.30); }
	if (m < 4.5) { return mix(vec3(0.20, 0.20, 0.24), vec3(0.93, 0.92, 0.89), smoothstep(0.018, 0.014, abs(abs(p.z) + (abs(p.x) < 0.2 ? 1.0 : 0.0)))); }
	if (m < 5.5) { return vec3(0.90, 0.32, 0.22); }
	if (m < 6.5) { return vec3(0.85, 0.24, 0.20); }
	if (m < 8.5) { return vec3(0.14, 0.11, 0.11); }
	if (m < 9.5) { return vec3(0.09, 0.07, 0.07); }
	if (m < 10.5) { return SK; }
	return vec3(0.96, 0.95, 0.93);
}
#include "res://chup.gdshaderinc"
