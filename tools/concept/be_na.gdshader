shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://nan.gdshaderinc"
// Bé Na học sinh: nhỏ nhất, đầu to, hai búi tóc, khăn quàng đỏ, cười sún răng.
const vec3 H = vec3(0.0, 1.02, 0.0);
const vec3 SK = vec3(0.98, 0.78, 0.63);
float skull(vec3 q) { return smin(ell(q, vec3(0.41, 0.39, 0.38)), ell(q - vec3(0.0, -0.15, 0.03), vec3(0.40, 0.25, 0.36)), 0.12); }
vec2 map(vec3 p) {
	vec3 s = mir(p), q = p - H, qs = mir(q); vec2 r = vec2(100.0, 0.0);
	float hd = skull(q);
	float head = smin(hd, ears(q, 0.405, -0.08, 0.95), 0.03);
	head = smin(head, ell(q - vec3(0.0, -0.095, 0.39), vec3(0.036, 0.034, 0.04)), 0.03);
	r = u(r, head, 1.0);
	float ha = hair(hd, q, 0.04, vec3(0.0, -0.20, 0.36), vec3(0.385, 0.33, 0.42), -0.22);
	r = u(r, ha, 8.0);
	r = u(r, ell(qs - vec3(0.385, 0.30, -0.05), vec3(0.155, 0.15, 0.15)), 8.0);
	r = u(r, tor(rz(qs - vec3(0.30, 0.235, -0.04), 0.88), 0.085, 0.032), 5.0);
	r = eyes(r, q, vec3(0.155, -0.045, 0.362), 1.22);
	float b = smin(ell(p - vec3(0.0, 0.46, 0.0), vec3(0.215, 0.20, 0.19)), ell(p - vec3(0.0, 0.60, 0.0), vec3(0.175, 0.10, 0.145)), 0.10);
	b = smax(b, -(p.y - 0.335), 0.025);
	vec3 sh = vec3(0.15, 0.60, 0.0);
	r = u(r, smin(b, sleeve(s, sh, 0.13, 0.075, 0.098), 0.05), 2.0);
	r = u(r, arm(s, sh, 0.24, 0.050, 0.042, 0.72), 10.0);
	// khăn quàng
	r = u(r, tor(p - vec3(0.0, 0.655, 0.01), 0.145, 0.042), 5.0);
	r = u(r, ell(p - vec3(0.0, 0.60, 0.185), vec3(0.042, 0.038, 0.036)), 5.0);
	r = u(r, cap(s, vec3(0.012, 0.59, 0.185), vec3(0.062, 0.475, 0.205), 0.018, 0.036), 5.0);
	float pt = smin(ell(p - vec3(0.0, 0.335, 0.0), vec3(0.195, 0.10, 0.175)), smax(cap(s, vec3(0.105, 0.31, 0.0), vec3(0.122, 0.20, 0.0), 0.092, 0.105), -(p.y - 0.195), 0.02), 0.04);
	r = u(r, pt, 4.0);
	r = u(r, cap(s, vec3(0.12, 0.22, 0.0), vec3(0.126, 0.08, 0.0), 0.055, 0.050), 10.0);
	vec3 fc = vec3(0.13, 0.0, 0.04);
	float f = foot(s, fc, vec3(0.066, 0.045, 0.108));
	r = u(r, f, 10.0);
	r = u(r, sole(s, fc, 0.080, 0.020, 0.125), 6.0);
	r = u(r, smax(f - 0.018, abs(p.z - 0.075) - 0.036, 0.015), 6.0);
	return r;
}
vec3 paint(vec3 p, float m) {
	vec3 q = p - H;
	if (m < 1.5) {
		vec3 c = blush(q, SK, vec3(0.255, -0.165, 0.30), vec3(0.0, -0.095, 0.44), 0.6);
		if (q.z > 0.0) {
			vec2 a = q.xy - vec2(0.0, -0.185);
			float mo = max(length(a / vec2(0.092, 0.082)) - 1.0, (a.y - 0.004) * 12.0);   // miệng nửa vầng trăng
			vec3 mc = mix(vec3(0.62, 0.17, 0.18), vec3(0.93, 0.50, 0.48), smoothstep(0.0, -0.01, a.y + 0.052));
			float teeth = step(-0.028, a.y) * step(0.013, abs(a.x - 0.014));   // sún một răng
			mc = mix(mc, vec3(0.99, 0.98, 0.95), teeth);
			c = mix(c, mc, smoothstep(0.06, 0.0, mo));
			c = mix(c, vec3(0.70, 0.42, 0.30), 0.55 * smoothstep(0.012, 0.008, min(length(mir(q).xy - vec2(0.075, -0.115)), length(mir(q).xy - vec2(0.105, -0.095)))));
		}
		return c;
	}
	if (m < 2.5) {
		vec3 c = vec3(0.96, 0.95, 0.92);
		return mix(c, vec3(0.80, 0.81, 0.83), step(0.0, p.z) * step(abs(p.x), 0.004) * step(p.y, 0.56));
	}
	if (m < 4.5) { return vec3(0.18, 0.25, 0.46); }
	if (m < 5.5) { return vec3(0.87, 0.20, 0.18); }
	if (m < 6.5) { return vec3(0.96, 0.74, 0.22); }
	if (m < 8.5) { return vec3(0.22, 0.14, 0.12); }
	if (m < 9.5) { return vec3(0.09, 0.07, 0.07); }
	if (m < 10.5) { return SK; }
	return vec3(1.0);
}
#include "res://chup.gdshaderinc"
