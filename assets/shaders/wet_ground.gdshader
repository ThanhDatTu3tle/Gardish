shader_type spatial;
render_mode blend_mul, unshaded, shadows_disabled, fog_disabled, depth_draw_never;
// Lớp nước phủ lên nền gạch và mặt đường khi mưa (next_pass của các tấm nền trong street.gd): sẫm màu, có vũng đậm hơn.
// Dưới dù và dưới mái xe thì khô.
#include "cover.gdshaderinc"

uniform float wet : hint_range(0.0, 1.0) = 0.0;
varying vec3 at;

float rnd(vec2 p) {
	return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.55);
}

float noise(vec2 p) {
	vec2 i = floor(p), f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(rnd(i), rnd(i + vec2(1, 0)), f.x), mix(rnd(i + vec2(0, 1)), rnd(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = noise(at.xz * 0.9) * 0.65 + noise(at.xz * 3.1) * 0.35;
	float dry = smoothstep(-0.05, 0.12, under_cover(at.xz) + (n - 0.5) * 0.22);   // mép chỗ khô hơi lồi lõm
	float w = smoothstep(n * 0.7, n * 0.7 + 0.3, wet) * (1.0 - dry);               // mới mưa thì loang từng mảng
	vec3 dark = mix(vec3(0.77, 0.79, 0.83), vec3(0.63, 0.67, 0.74), smoothstep(0.52, 0.62, n));
	ALBEDO = mix(vec3(1.0), dark, w);
}
