shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
// Một lưới duy nhất cho mọi hạt mưa / tuyết: mỗi hạt là một tấm mỏng tự rơi quanh chỗ camera nhìn. Không dùng hệ hạt.
// COLOR.rgb = chỗ ngẫu nhiên của hạt trong hộp, COLOR.a = thứ tự (amount nhỏ thì ẩn bớt); UV = góc tấm.

uniform vec3 center;
uniform vec3 box = vec3(26.0, 8.0, 20.0);
uniform float phase = 0.0;             // mét đã rơi (script cộng dồn, dừng giờ thì đứng yên)
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float slant = 0.0;             // gió thổi xiên
uniform float snow : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(0.86, 0.93, 1.0, 0.46);
#include "cover.gdshaderinc"

void vertex() {
	vec3 home = COLOR.rgb * box;
	home.y -= phase * mix(0.85 + 0.3 * COLOR.a, 0.12, snow);
	home.x += snow * sin(phase * 0.4 + COLOR.a * 40.0) * 0.4;
	vec3 lo = vec3(center.x - box.x * 0.5, 0.0, center.z - box.z * 0.5);
	vec3 p = lo + mod(home - lo, box);
	p.x += slant * (box.y - p.y);
	bool hide = COLOR.a > amount || distance(p, CAMERA_POSITION_WORLD) < 7.0;   // sát ống kính thì vệt to quá
	if (p.y < 2.15 && under_cover(p.xz) > 0.0) hide = true;
	vec3 along = normalize(vec3(-slant, 1.0, 0.0));
	vec3 side = normalize(cross(along, CAMERA_POSITION_WORLD - p));
	vec2 size = mix(vec2(0.0075, 0.34), vec2(0.045, 0.045), snow);
	p += side * (UV.x - 0.5) * size.x + along * (UV.y - 0.5) * size.y;
	VERTEX = hide ? vec3(0.0, -50.0, 0.0) : p;
}

void fragment() {
	ALBEDO = tint.rgb;
	ALPHA = tint.a * mix(smoothstep(0.0, 0.5, UV.y), 2.0 * smoothstep(0.5, 0.3, length(UV - 0.5)), snow);
}
