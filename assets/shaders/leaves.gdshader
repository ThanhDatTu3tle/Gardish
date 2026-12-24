shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Lá bay theo gió: gió hiu hiu thì vài lá lững lờ, gió mạnh thì nhiều lá bay nhanh sát đất.

uniform vec3 center;
uniform vec3 box = vec3(28.0, 3.2, 18.0);
uniform float phase = 0.0;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
global uniform float outline_light;
varying vec3 leaf;

void vertex() {
	float r = COLOR.a;
	vec3 home = COLOR.rgb * box;
	home.x += phase * (0.8 + 0.5 * r);
	home.y += sin(phase * 0.9 + r * 30.0) * 0.45;
	home.z += sin(phase * 0.5 + r * 17.0) * 0.8;
	vec3 lo = vec3(center.x - box.x * 0.5, 0.1, center.z - box.z * 0.5);
	vec3 p = lo + mod(home - lo, box);
	float a = phase * (1.6 + r) + r * 20.0;
	vec3 u = vec3(cos(a), sin(a) * 0.6, sin(a * 0.7));
	vec3 v = normalize(cross(u, vec3(sin(a * 0.6), 0.4, cos(a))));
	VERTEX = r > amount ? vec3(0.0, -50.0, 0.0) : p + (u * (UV.x - 0.5) * 0.17 + v * (UV.y - 0.5) * 0.09);
	leaf = mix(vec3(0.24, 0.36, 0.10), vec3(0.62, 0.40, 0.12), fract(r * 7.3));
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	if (abs(q.y) > 1.0 - q.x * q.x) discard;   // hình lá
	ALBEDO = leaf * (abs(q.y) < 0.12 ? 0.75 : 1.0) * mix(0.35, 1.0, outline_light);
}
