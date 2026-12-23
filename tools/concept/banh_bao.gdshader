shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://nan.gdshaderinc"
// Bánh bao thịt: đáy phẳng, 11 nếp gấp xoắn chụm lên một núm nhỏ.
float fold(vec3 p) {   // -1 rãnh .. 1 sống nếp
	float a = atan(p.x, p.z), h = p.y;
	float w = cos(11.0 * (a + 0.95 * smoothstep(0.0, 0.62, h)));
	return w > 0.0 ? w : -pow(-w, 0.6);
}
vec2 map(vec3 p) {
	float rad = length(p.xz);
	float k = smoothstep(0.10, 0.46, p.y) * smoothstep(0.05, 0.22, rad);
	vec3 q = p - vec3(0.0, 0.04, 0.0);
	float d = ell(q, vec3(0.86, p.y > 0.04 ? 0.60 : 0.46, 0.86));
	d -= 0.034 * k * fold(p);
	d = smax(d, -(p.y + 0.26), 0.12);                                          // đáy phẳng
	d = smax(d, -(length(p - vec3(0.0, 0.80, 0.0)) - 0.24), 0.10);              // lõm quanh núm
	float knob = ell(p - vec3(0.0, 0.585, 0.0), vec3(0.115, 0.085, 0.115)) - 0.012 * cos(5.0 * (atan(p.x, p.z) + p.y * 9.0));
	return vec2(smin(d, knob, 0.06) * 0.75, 1.0);
}
vec3 paint(vec3 p, float m) {
	float k = smoothstep(0.10, 0.46, p.y) * smoothstep(0.05, 0.22, length(p.xz));
	vec3 c = mix(vec3(0.95, 0.91, 0.82), vec3(0.99, 0.97, 0.91), smoothstep(-0.2, 0.5, p.y));
	c = mix(c, vec3(0.80, 0.70, 0.56), 0.75 * k * smoothstep(-0.35, -0.95, fold(p)));
	return mix(c, vec3(0.86, 0.77, 0.62), 0.5 * smoothstep(-0.16, -0.26, p.y));
}
#include "res://mon_an.gdshaderinc"
