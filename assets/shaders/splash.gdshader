shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
// Vòng nước bắn trên mặt đất: mỗi tấm hiện một vòng tròn nở ra rồi mờ, xong nhảy sang chỗ khác.

uniform vec3 center;
uniform vec2 box = vec2(22.0, 16.0);
uniform float phase = 0.0;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float curb = 6.0;              // qua mép này là lòng đường, thấp hơn vỉa hè
uniform float road_y = -0.2;
#include "cover.gdshaderinc"
varying float age;

float rnd(float x) {
	return fract(sin(x * 91.17) * 4375.85);
}

void vertex() {
	float beat = phase * 0.11 + COLOR.a * 7.0;
	float turn = floor(beat);
	age = fract(beat);
	vec2 home = vec2(rnd(COLOR.r * 37.0 + turn), rnd(COLOR.g * 53.0 + turn * 1.7)) * box;
	vec2 lo = center.xz - box * 0.5;
	vec2 p = lo + mod(home - lo, box);
	bool hide = COLOR.a > amount;
	if (under_cover(p) > -0.05) hide = true;
	float r = mix(0.012, 0.065, age);
	VERTEX = hide ? vec3(0.0, -50.0, 0.0) : vec3(p.x + (UV.x - 0.5) * 2.0 * r, (p.y > curb ? road_y : 0.0) + 0.022, p.y + (UV.y - 0.5) * 2.0 * r);
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.88, 0.94, 1.0);
	ALPHA = smoothstep(0.62, 0.80, d) * smoothstep(1.0, 0.88, d) * (1.0 - age) * 0.55;
}
