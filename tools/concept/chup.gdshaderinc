// Dò tia, đánh sáng, tô nét cọ. Cần map() và paint() ở trên.
vec3 normal(vec3 p) {
	vec2 e = vec2(0.0015, -0.0015);
	return normalize(e.xyy * map(p + e.xyy).x + e.yyx * map(p + e.yyx).x + e.yxy * map(p + e.yxy).x + e.xxx * map(p + e.xxx).x);
}
void fragment() {
	vec2 uv = (FRAGCOORD.xy - 0.5 * res) / res.y; uv.y = -uv.y;
	float c = cos(yaw), s = sin(yaw);
	vec3 ro = vec3(0.0, cy, 9.0), rd = normalize(vec3(uv * fs, -9.0));
	ro = vec3(c * ro.x + s * ro.z, ro.y, -s * ro.x + c * ro.z);
	rd = vec3(c * rd.x + s * rd.z, rd.y, -s * rd.x + c * rd.z);
	vec3 col = vec3(0.86, 0.86, 0.85);
	float t = 7.7; vec2 h = vec2(0.0); bool hit = false;
	for (int i = 0; i < 130; i++) {
		h = map(ro + rd * t);
		if (h.x < 0.0006) { hit = true; break; }
		t += h.x * 0.72;
		if (t > 10.3) { break; }
	}
	if (hit) {
		vec3 p = ro + rd * t, n = normal(p);
		vec3 base = paint(p, h.y);
		vec3 l = normalize(vec3(c, 0.0, -s) * -0.45 + vec3(0.0, 0.75, 0.0) + vec3(s, 0.0, c) * 0.75);
		float ao = 0.0, w = 1.0;
		for (int i = 1; i <= 5; i++) { float d = 0.03 * float(i); ao += (d - map(p + n * d).x) * w; w *= 0.7; }
		ao = clamp(1.0 - 2.6 * ao, 0.0, 1.0);
		float br = noise(p * vec3(14.0, 5.0, 14.0)) * 0.6 + noise(p * vec3(34.0, 11.0, 34.0)) * 0.4;
		float dif = smoothstep(-0.35, 0.85, dot(n, l) + (br - 0.5) * 0.22);
		col = mix(base * vec3(0.66, 0.60, 0.66), base * 1.06, dif);
		col *= mix(vec3(0.60, 0.48, 0.50), vec3(1.0), ao);
		col *= mix(0.9, 1.0, smoothstep(0.0, 0.7, p.y));
		col *= 0.965 + 0.07 * br;
		col += base * vec3(1.0, 0.92, 0.8) * pow(1.0 - max(dot(n, -rd), 0.0), 3.0) * 0.22;
		if (h.y > 8.5 && h.y < 9.5 || h.y > 13.5) { col = base; }
	}
	COLOR = vec4(col, (hit || !cut) ? 1.0 : 0.0);
}
