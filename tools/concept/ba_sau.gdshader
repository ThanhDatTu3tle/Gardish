shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://nan.gdshaderinc"
// Bà Sáu: thấp nhỏ, hơi còng, búi tóc bạc, đồ bộ tím bông to, khăn rằn.
const vec3 H = vec3(0.0, 1.13, 0.06);
const vec3 SK = vec3(0.93, 0.71, 0.55);
float skull(vec3 q) { return smin(ell(q, vec3(0.41, 0.39, 0.38)), ell(q - vec3(0.0, -0.16, 0.02), vec3(0.37, 0.24, 0.34)), 0.12); }
vec2 map(vec3 p) {
	vec3 s = mir(p), q = p - H; vec2 r = vec2(100.0, 0.0);
	float hd = skull(q);
	float head = smin(hd, ears(q, 0.40, -0.05, 1.0), 0.03);
	head = smin(head, ell(q - vec3(0.0, -0.08, 0.385), vec3(0.062, 0.052, 0.06)), 0.03);
	r = u(r, head, 1.0);
	r = u(r, hair(hd, q, 0.035, vec3(0.0, -0.16, 0.36), vec3(0.40, 0.36, 0.42), -0.12), 8.0);
	r = u(r, ell(q - vec3(0.0, 0.48, -0.10), vec3(0.175, 0.145, 0.17)), 8.0);
	r = u(r, tor(q - vec3(0.0, 0.385, -0.09), 0.115, 0.03), 5.0);
	// khăn rằn quấn cổ
	r = u(r, tor((p - vec3(0.0, 0.775, 0.02)) * vec3(1.0, 1.0, 1.05), 0.20, 0.062), 7.0);
	float b = smin(ell(p - vec3(0.0, 0.54, 0.0), vec3(0.30, 0.27, 0.26)), ell(p - vec3(0.0, 0.70, 0.0), vec3(0.25, 0.14, 0.20)), 0.12);
	b = smax(b, -(p.y - 0.355), 0.03);
	vec3 sh = vec3(0.215, 0.71, 0.0);
	r = u(r, smin(b, sleeve(s, sh, 0.19, 0.095, 0.115), 0.05), 2.0);
	r = u(r, arm(s, sh, 0.33, 0.062, 0.05, 0.86), 10.0);
	float pt = smin(ell(p - vec3(0.0, 0.36, 0.0), vec3(0.25, 0.12, 0.22)), smax(cap(s, vec3(0.135, 0.33, 0.0), vec3(0.155, 0.08, 0.0), 0.115, 0.115), -(p.y - 0.085), 0.02), 0.05);
	r = u(r, pt, 4.0);
	vec3 fc = vec3(0.158, 0.0, 0.045);
	float f = foot(s, fc, vec3(0.072, 0.045, 0.125));
	r = u(r, f, 10.0);
	r = u(r, sole(s, fc, 0.088, 0.022, 0.145), 6.0);
	r = u(r, smax(f - 0.018, abs(p.z - 0.085) - 0.04, 0.015), 6.0);
	return r;
}
vec3 cloth(vec3 p) {
	vec3 base = vec3(0.56, 0.42, 0.72); vec2 a = vec2(p.x, p.y);
	vec2 cs[9] = { vec2(-0.13, 0.62), vec2(0.12, 0.53), vec2(-0.07, 0.43), vec2(0.20, 0.42), vec2(-0.24, 0.50), vec2(0.17, 0.24), vec2(-0.15, 0.17), vec2(0.30, 0.62), vec2(-0.31, 0.63) };
	for (int i = 0; i < 9; i++) {
		vec2 d = a - cs[i]; float ang = atan(d.y, d.x), l = length(d);
		base = mix(base, vec3(0.97, 0.86, 0.90), smoothstep(0.003, -0.003, l - 0.042 * (0.78 + 0.22 * cos(ang * 5.0))));
		base = mix(base, vec3(0.97, 0.72, 0.25), smoothstep(0.016, 0.012, l));
	}
	return base;
}
vec3 paint(vec3 p, float m) {
	vec3 q = p - H, qs = mir(q);
	if (m < 1.5) {
		vec3 c = blush(q, SK, vec3(0.24, -0.11, 0.31), vec3(0.0, -0.08, 0.44), 0.5);
		if (q.z > 0.0) {
			c = mix(c, vec3(0.16, 0.11, 0.11), arc(qs.xy, vec2(0.145, 0.03), -7.0, 0.062, 0.011));   // mắt cười
			c = mix(c, vec3(0.66, 0.44, 0.34), 0.8 * max(arc(qs.xy, vec2(0.255, 0.035), 2.0, 0.035, 0.005), arc(qs.xy, vec2(0.255, 0.0), -2.0, 0.035, 0.005)));
			c = mix(c, vec3(0.66, 0.44, 0.34), 0.6 * arc(q.xy, vec2(0.0, 0.145), -1.0, 0.11, 0.005));
			c = mix(c, vec3(0.72, 0.16, 0.16), arc(q.xy, vec2(0.0, -0.225), 3.4, 0.10, 0.016));   // môi ăn trầu
		}
		return c;
	}
	if (m < 2.5 || (m > 3.5 && m < 4.5)) { return cloth(p); }
	if (m < 5.5) { return vec3(0.80, 0.26, 0.24); }
	if (m < 6.5) { return vec3(0.25, 0.62, 0.42); }
	if (m < 7.5) { float a = atan(p.x, p.z - 0.02) * 6.4; vec2 g = step(0.5, fract(vec2(a, p.y * 17.0))); return mix(vec3(0.95, 0.93, 0.88), vec3(0.20, 0.18, 0.20), (g.x + g.y) * 0.5); }
	if (m < 8.5) { return vec3(0.80, 0.80, 0.81); }
	return SK;
}
#include "res://chup.gdshaderinc"
