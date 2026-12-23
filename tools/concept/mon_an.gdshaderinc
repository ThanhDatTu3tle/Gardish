// Chụp đồ vật, món ăn: nhìn 3/4 từ trên xuống, nền xám than. Cần nan.gdshaderinc, map() và paint() ở trên.
uniform float pitch = 0.42;
vec3 normal(vec3 p) {
	vec2 e = vec2(0.0015, -0.0015);
	return normalize(e.xyy * map(p + e.xyy).x + e.yyx * map(p + e.yyx).x + e.yxy * map(p + e.yxy).x + e.xxx * map(p + e.xxx).x);
}
vec3 turn(vec3 v) { v = rx(v, -pitch); float c = cos(yaw), s = sin(yaw); return vec3(c * v.x + s * v.z, v.y, -s * v.x + c * v.z); }
void fragment() {
	vec2 uv = (FRAGCOORD.xy - 0.5 * res) / res.y; uv.y = -uv.y;
	vec3 at = vec3(0.0, cy, 0.0);
	vec3 ro = at + turn(vec3(0.0, 0.0, 9.0)), rd = normalize(turn(vec3(uv * fs, -9.0)));
	vec3 col = vec3(0.169, 0.180, 0.200);
	float t = 6.5; vec2 h = vec2(0.0); bool hit = false;
	for (int i = 0; i < 220; i++) {
		h = map(ro + rd * t);
		if (h.x < 0.0006) { hit = true; break; }
		t += h.x * 0.6;
		if (t > 12.0) { break; }
	}
	if (hit) {
		vec3 p = ro + rd * t, n = normal(p);
		vec3 base = paint(p, h.y);
		vec3 l = normalize(turn(vec3(-0.50, 0.75, 0.55)));
		float ao = 0.0, w = 1.0;
		for (int i = 1; i <= 5; i++) { float d = 0.035 * float(i); ao += (d - map(p + n * d).x) * w; w *= 0.7; }
		ao = clamp(1.0 - 2.4 * ao, 0.0, 1.0);
		float br = noise(p * vec3(9.0, 16.0, 16.0)) * 0.6 + noise(p * vec3(22.0, 34.0, 34.0)) * 0.4;
		float dif = smoothstep(-0.35, 0.85, dot(n, l) + (br - 0.5) * 0.22);
		col = mix(base * vec3(0.62, 0.55, 0.58), base * 1.08, dif);
		col *= mix(vec3(0.58, 0.44, 0.40), vec3(1.0), ao);
		col *= 0.965 + 0.07 * br;
		col += base * vec3(1.0, 0.92, 0.8) * pow(1.0 - max(dot(n, -rd), 0.0), 3.0) * 0.20;
	}
	COLOR = vec4(col, (hit || !cut) ? 1.0 : 0.0);
}
