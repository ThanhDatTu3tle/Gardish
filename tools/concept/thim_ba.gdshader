shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://nan.gdshaderinc"
// Thím Ba bán vé số: tròn trịa, nón lá, áo bà ba hồng, túi tiền đeo hông.
const vec3 H = vec3(0.0, 1.36, 0.0);
const vec3 SK = vec3(0.90, 0.66, 0.49);
float skull(vec3 q) { return smin(ell(q, vec3(0.42, 0.39, 0.38)), ell(q - vec3(0.0, -0.15, 0.03), vec3(0.42, 0.27, 0.37)), 0.12); }
vec3 hat(vec3 q) { return rx(q - vec3(0.0, 0.155, 0.0), -0.07); }
vec2 map(vec3 p) {
	vec3 s = mir(p), q = p - H, qs = mir(q); vec2 r = vec2(100.0, 0.0);
	float hd = skull(q);
	float head = smin(hd, ell(q - vec3(0.0, -0.085, 0.395), vec3(0.062, 0.052, 0.055)), 0.03);
	r = u(r, head, 1.0);
	r = u(r, hair(hd, q, 0.034, vec3(0.0, -0.18, 0.36), vec3(0.41, 0.36, 0.42), -0.27), 8.0);
	r = u(r, ell(q - vec3(0.0, -0.13, -0.42), vec3(0.155, 0.135, 0.12)), 8.0);
	// nón lá
	vec3 h = hat(q);
	float co = dot(vec2(length(h.xz), h.y - 0.45), normalize(vec2(0.45, 0.62)));
	r = u(r, smax(co, -h.y, 0.02), 7.0);
	r = u(r, tor(h - vec3(0.0, 0.004, 0.0), 0.605, 0.017), 11.0);
	r = eyes(r, q, vec3(0.15, -0.01, 0.363), 1.0);
	r = u(r, cap(qs, vec3(0.10, 0.082, 0.365), vec3(0.205, 0.078, 0.325), 0.015, 0.010), 8.0);
	r = u(r, ell(qs - vec3(0.43, -0.21, 0.12), vec3(0.026, 0.026, 0.026)), 3.0);   // bông tai
	float b = smin(ell(p - vec3(0.0, 0.66, 0.02), vec3(0.355, 0.30, 0.31)), ell(p - vec3(0.0, 0.87, 0.0), vec3(0.30, 0.18, 0.23)), 0.14);
	float top = smax(b, -(p.y - 0.44), 0.025);
	vec3 sh = vec3(0.265, 0.885, 0.0);
	top = smin(top, sleeve(s, sh, 0.33, 0.10, 0.105), 0.06);
	r = u(r, top, 2.0);
	r = u(r, arm(s, sh, 0.41, 0.062, 0.05, 0.95), 10.0);
	// túi đeo hông
	r = u(r, smax(b - 0.022, abs(p.y - 0.625 - 0.10 * p.x) - 0.026, 0.012), 11.0);
	r = u(r, rbox(rz(p - vec3(-0.10, 0.60, 0.345), -0.10), vec3(0.125, 0.085, 0.055), 0.04), 5.0);
	float pt = smin(ell(p - vec3(0.0, 0.45, 0.0), vec3(0.315, 0.15, 0.27)), smax(cap(s, vec3(0.155, 0.40, 0.0), vec3(0.175, 0.10, 0.0), 0.132, 0.125), -(p.y - 0.10), 0.02), 0.06);
	r = u(r, pt, 4.0);
	vec3 fc = vec3(0.18, 0.0, 0.05);
	float f = foot(s, fc, vec3(0.078, 0.048, 0.132));
	r = u(r, f, 10.0);
	r = u(r, sole(s, fc, 0.094, 0.026, 0.152), 6.0);
	r = u(r, smax(f - 0.02, abs(p.z - 0.09) - 0.042, 0.015), 6.0);
	return r;
}
vec3 paint(vec3 p, float m) {
	vec3 q = p - H;
	if (m < 1.5) {
		vec3 c = blush(q, SK, vec3(0.265, -0.135, 0.31), vec3(0.0, -0.085, 0.45), 0.55);
		c = mix(c, vec3(0.93, 0.52, 0.58), smoothstep(0.034, 0.028, abs(q.z - 0.13 - 0.10 * q.y)));   // quai nón vải
		if (q.z > 0.0) {
			vec2 a = q.xy - vec2(0.0, -0.195);
			float mo = max(length(a / vec2(0.092, 0.062)) - 1.0, (a.y - 0.002) * 12.0);
			c = mix(c, mix(vec3(0.58, 0.15, 0.17), vec3(0.98, 0.97, 0.94), step(-0.020, a.y)), smoothstep(0.06, 0.0, mo));
			c = mix(c, vec3(0.30, 0.17, 0.13), smoothstep(0.013, 0.009, length(q.xy - vec2(0.135, -0.165))));   // nốt ruồi
		}
		return c;
	}
	if (m < 2.5) {
		vec3 c = vec3(0.93, 0.52, 0.58);
		if (p.z > 0.0) {
			c = mix(c, vec3(0.78, 0.38, 0.45), step(abs(p.x), 0.005));
			float by = mod(p.y - 0.02, 0.095) - 0.0475;
			c = mix(c, vec3(0.99, 0.95, 0.88), smoothstep(0.017, 0.013, length(vec2(p.x - 0.022, by))));
		}
		return c;
	}
	if (m < 3.5) { return vec3(0.95, 0.74, 0.25); }
	if (m < 4.5) { return vec3(0.19, 0.17, 0.21); }
	if (m < 5.5) {
		vec3 a = rz(p - vec3(-0.10, 0.60, 0.345), -0.10);
		return mix(vec3(0.24, 0.58, 0.48), vec3(0.95, 0.80, 0.35), smoothstep(0.009, 0.006, abs(a.y - 0.035)) * step(abs(a.x), 0.09));
	}
	if (m < 6.5) { return vec3(0.52, 0.33, 0.20); }
	if (m < 7.5) {
		vec3 h = hat(q); vec3 c = vec3(0.93, 0.83, 0.56);
		return mix(c, vec3(0.78, 0.65, 0.38), smoothstep(0.010, 0.006, abs(mod(h.y + 0.02, 0.082) - 0.041)) * 0.8);
	}
	if (m < 8.5) { return vec3(0.16, 0.12, 0.12); }
	if (m < 9.5) { return vec3(0.09, 0.07, 0.07); }
	if (m < 10.5) { return SK; }
	if (m < 11.5) { return vec3(0.45, 0.32, 0.20); }
	return vec3(1.0);
}
#include "res://chup.gdshaderinc"
