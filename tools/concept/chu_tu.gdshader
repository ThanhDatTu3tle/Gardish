shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform vec2 res = vec2(1200.0, 1500.0);
uniform float yaw = 0.0;
uniform bool cut = false;
uniform float cy = 1.0;
uniform float fs = 2.36;

const vec3 H = vec3(0.0, 1.42, 0.0);

float ell(vec3 p, vec3 r) { float k0 = length(p / r); float k1 = length(p / (r * r)); return k0 * (k0 - 1.0) / max(k1, 0.0001); }
float cap(vec3 p, vec3 a, vec3 b, float r1, float r2) { vec3 pa = p - a, ba = b - a; float t = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * t) - mix(r1, r2, t); }
float rbox(vec3 p, vec3 b, float r) { vec3 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - r; }
float cyl(vec3 p, float h, float r, float k) { vec2 d = abs(vec2(length(p.xz), p.y)) - vec2(r, h) + k; return min(max(d.x, d.y), 0.0) + length(max(d, 0.0)) - k; }
float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }
float smax(float a, float b, float k) { return -smin(-a, -b, k); }
vec3 rz(vec3 p, float a) { float c = cos(a), s = sin(a); return vec3(c * p.x - s * p.y, s * p.x + c * p.y, p.z); }
vec3 rx(vec3 p, float a) { float c = cos(a), s = sin(a); return vec3(p.x, c * p.y - s * p.z, s * p.y + c * p.z); }

vec2 u(vec2 a, float d, float m) { return d < a.x ? vec2(d, m) : a; }

// toạ độ mũ: đội lệch sang một bên, hơi ngửa ra sau
vec3 hat(vec3 p) { return rx(rz(p - H - vec3(0.02, 0.15, -0.02), 0.15), 0.10); }

float body(vec3 p) {
	float d = ell(p - vec3(0.0, 0.70, 0.05), vec3(0.385, 0.33, 0.36));
	return smin(d, ell(p - vec3(0.0, 0.93, -0.01), vec3(0.31, 0.19, 0.24)), 0.16);
}
float skull(vec3 q) {
	float d = ell(q, vec3(0.46, 0.43, 0.42));
	d = smin(d, ell(q - vec3(0.0, -0.17, 0.03), vec3(0.45, 0.28, 0.39)), 0.12);
	return d;
}

vec2 map(vec3 p) {
	vec3 s = vec3(abs(p.x), p.y, p.z);
	vec3 q = p - H, qs = vec3(abs(q.x), q.y, q.z);
	vec2 r = vec2(100.0, 0.0);
	// --- đầu ---
	float hd = skull(q);
	float head = smin(hd, ell(qs - vec3(0.455, -0.07, -0.02), vec3(0.075, 0.115, 0.06)), 0.03);
	head = smin(head, ell(q - vec3(0.0, -0.085, 0.45), vec3(0.105, 0.085, 0.085)), 0.03);
	r = u(r, head, 1.0);
	// tóc mai + gáy
	float hair = smax(hd - 0.022, -(q.y + 0.10 + 0.05 * smoothstep(0.0, -0.3, q.z)), 0.02);
	hair = smax(hair, q.z - 0.02 - 0.10 * smoothstep(-0.05, 0.12, q.y), 0.02);
	hair = smax(hair, -(ell(qs - vec3(0.455, -0.07, -0.02), vec3(0.10, 0.135, 0.085))), 0.015);
	r = u(r, hair, 8.0);
	// ria mép
	float mo = cap(qs, vec3(0.035, -0.178, 0.445), vec3(0.15, -0.205, 0.42), 0.052, 0.05);
	mo = smin(mo, cap(qs, vec3(0.15, -0.205, 0.42), vec3(0.235, -0.27, 0.355), 0.048, 0.026), 0.03);
	r = u(r, mo, 8.0);
	// lông mày: một bên nhướng
	r = u(r, cap(q, vec3(-0.10, 0.095, 0.413), vec3(-0.225, 0.062, 0.37), 0.032, 0.026), 8.0);
	r = u(r, cap(q, vec3(0.095, 0.135, 0.405), vec3(0.225, 0.115, 0.36), 0.032, 0.026), 8.0);
	// mắt
	r = u(r, ell(qs - vec3(0.155, 0.0, 0.392), vec3(0.036, 0.047, 0.03)), 9.0);
	// --- mũ bảo hiểm nửa đầu ---
	vec3 h = hat(p);
	float he = ell(h, vec3(0.50, 0.42, 0.49));
	he = smax(he, -h.y, 0.03);
	r = u(r, he, 7.0);
	float rim = smax(abs(ell(h, vec3(0.512, 0.44, 0.502))) - 0.018, abs(h.y - 0.02) - 0.03, 0.02);
	r = u(r, rim, 11.0);
	float vis = smax(abs(ell(h - vec3(0.0, 0.015, 0.12), vec3(0.42, 0.10, 0.52))) - 0.017, -(h.y - 0.012), 0.015);
	vis = smax(vis, -(h.z - 0.36), 0.02);
	r = u(r, vis, 11.0);
	// --- thân ---
	float b = body(p);
	r = u(r, b, 3.0);
	float neck = cap(p, vec3(0.0, 0.95, 0.0), vec3(0.0, 1.1, 0.0), 0.15, 0.15);
	r = u(r, neck, 10.0);
	// áo sơ mi mở cúc, phủ ngoài
	float open = max(s.x - (0.095 + 0.16 * smoothstep(1.0, 0.45, p.y)), -p.z);
	float shirt = smax(b - 0.034, -(b - 0.004), 0.01);
	shirt = smax(shirt, -open, 0.03);
	shirt = smax(shirt, -(p.y - 0.485 - 0.03 * p.z), 0.025);
	shirt = smax(shirt, p.y - 1.045, 0.02);
	// tay
	vec3 sh = vec3(0.285, 0.945, -0.01), dir = normalize(vec3(0.70, -0.714, 0.02));
	vec3 a = s - sh; float t = dot(a, dir); float rad = length(a - dir * t);
	float sl = cap(s, sh, sh + dir * 0.225, 0.108, 0.112);
	sl = smax(sl, t - 0.205, 0.025);
	shirt = smin(shirt, sl, 0.06);
	vec3 pk = p - vec3(0.235, 0.80, 0.0);
	float pocket = smax(b - 0.046, max(abs(pk.x) - 0.062, abs(pk.y) - 0.06), 0.015);
	pocket = max(pocket, -p.z);
	r = u(r, pocket, 12.0);
	// cổ áo: hai vạt
	float col = smax(b - 0.058, abs(dot(s.xy - vec2(0.17, 0.965), normalize(vec2(0.75, 0.66)))) - 0.055, 0.015);
	col = smax(col, abs(dot(s.xy - vec2(0.17, 0.965), normalize(vec2(-0.66, 0.75)))) - 0.10, 0.015);
	col = smax(col, -p.z, 0.01);
	r = u(r, col, 12.0);
	r = u(r, shirt, 2.0);
	float arm = cap(s, sh + dir * 0.12, sh + dir * 0.42, 0.082, 0.064);
	vec3 hc = sh + dir * 0.475;
	arm = smin(arm, ell(rz(s - hc, 0.775), vec3(0.075, 0.095, 0.062)), 0.04);
	arm = smin(arm, cap(s, hc + vec3(-0.03, 0.02, 0.05), hc + vec3(-0.035, -0.045, 0.085), 0.03, 0.026), 0.03);
	r = u(r, arm, 10.0);
	// đồng hồ bên tay trái
	if (p.x > 0.0) { r = u(r, max(abs(t - 0.375) - 0.024, rad - 0.082), 6.0); }
	// --- quần ---
	float pt = ell(p - vec3(0.0, 0.475, 0.0), vec3(0.335, 0.16, 0.30));
	float lg = cap(s, vec3(0.165, 0.42, 0.0), vec3(0.195, 0.17, 0.0), 0.138, 0.118);
	lg = smax(lg, -(p.y - 0.135), 0.02);
	r = u(r, smin(pt, lg, 0.06), 4.0);
	r = u(r, cyl(s - vec3(0.195, 0.155, 0.0), 0.034, 0.133, 0.018), 5.0);
	// --- chân + dép ---
	float ft = cap(s, vec3(0.197, 0.18, -0.01), vec3(0.2, 0.09, -0.005), 0.062, 0.062);
	ft = smin(ft, ell(s - vec3(0.205, 0.075, 0.07), vec3(0.088, 0.055, 0.15)), 0.05);
	float foot = ell(s - vec3(0.205, 0.075, 0.07), vec3(0.088, 0.055, 0.15));
	r = u(r, ft, 10.0);
	r = u(r, rbox(s - vec3(0.207, 0.026, 0.065), vec3(0.106, 0.026, 0.175), 0.024), 6.0);
	float st = smax(foot - 0.022, abs(p.z - 0.10) - 0.05, 0.015);
	r = u(r, st, 6.0);
	return r;
}

float hash(vec3 p) { ivec3 i = ivec3(p) + 1000; uint n = uint(i.x) * 73856093u ^ uint(i.y) * 19349663u ^ uint(i.z) * 83492791u; n = (n ^ (n >> 13u)) * 1274126177u; n ^= n >> 16u; return float(n & 65535u) / 65535.0; }
float noise(vec3 p) {
	vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

vec3 paint(vec3 p, float m) {
	vec3 q = p - H, qs = vec3(abs(q.x), q.y, q.z);
	vec3 skin = vec3(0.86, 0.60, 0.42);
	if (m < 1.5) {
		vec3 c = skin;
		c = mix(c, vec3(0.88, 0.42, 0.32), 0.55 * smoothstep(0.12, 0.04, length((qs - vec3(0.29, -0.13, 0.32)) * vec3(1.0, 1.3, 0.8))));
		c = mix(c, vec3(0.88, 0.45, 0.33), 0.5 * smoothstep(0.12, 0.05, length(q - vec3(0.0, -0.085, 0.49))));
		c = mix(c, vec3(0.60, 0.47, 0.40), 0.45 * smoothstep(-0.20, -0.30, q.y) * smoothstep(-0.05, 0.15, q.z)); // râu lún phún
		float strap = smoothstep(0.034, 0.028, abs(q.z - 0.10 - 0.05 * q.y));
		c = mix(c, vec3(0.24, 0.20, 0.20), strap * step(0.05, abs(q.x) + step(q.y, -0.3)));
		float mouth = smoothstep(0.013, 0.007, abs(q.y + 0.305 - 3.2 * q.x * q.x - 0.10 * q.x)) * smoothstep(0.115, 0.10, abs(q.x)) * step(0.0, q.z);
		return mix(c, vec3(0.42, 0.18, 0.14), mouth);
	}
	if (m < 2.5) { return vec3(0.47, 0.70, 0.84); }
	if (m < 3.5) {
		float hem = smoothstep(0.545, 0.55, p.y - 0.02 * p.x);
		vec3 belly = mix(skin, vec3(0.45, 0.24, 0.18), smoothstep(0.024, 0.014, length(p.xy - vec2(0.0, 0.505))));
		return mix(belly, vec3(0.95, 0.92, 0.85), hem);
	}
	if (m < 4.5) { return vec3(0.30, 0.31, 0.37); }
	if (m < 5.5) { return vec3(0.42, 0.43, 0.49); }
	if (m < 6.5) { return vec3(0.42, 0.25, 0.16); }
	if (m < 7.5) {
		vec3 h = hat(p);
		vec3 y = vec3(0.95, 0.70, 0.18);
		return mix(y, vec3(0.80, 0.26, 0.19), smoothstep(0.075, 0.07, abs(h.x)));
	}
	if (m < 8.5) { return vec3(0.60, 0.58, 0.57); }
	if (m < 9.5) { return vec3(0.09, 0.07, 0.07); }
	if (m < 10.5) { return skin; }
	if (m > 11.5) { return vec3(0.40, 0.62, 0.77); }
	return vec3(0.27, 0.23, 0.23);
}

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
	for (int i = 0; i < 110; i++) {
		h = map(ro + rd * t);
		if (h.x < 0.0006) { hit = true; break; }
		t += h.x * 0.75;
		if (t > 10.3) { break; }
	}
	if (hit) {
		vec3 p = ro + rd * t, n = normal(p), v = -rd;
		vec3 base = paint(p, h.y);
		vec3 vr = vec3(c, 0.0, -s), vf = vec3(s, 0.0, c);
		vec3 l = normalize(vr * -0.45 + vec3(0.0, 0.75, 0.0) + vf * 0.75);
		float ao = 0.0, w = 1.0;
		for (int i = 1; i <= 5; i++) { float d = 0.03 * float(i); ao += (d - map(p + n * d).x) * w; w *= 0.7; }
		ao = clamp(1.0 - 2.6 * ao, 0.0, 1.0);
		float br = noise(p * vec3(14.0, 5.0, 14.0)) * 0.6 + noise(p * vec3(34.0, 11.0, 34.0)) * 0.4;
		float dif = smoothstep(-0.35, 0.85, dot(n, l) + (br - 0.5) * 0.22);
		vec3 shade = mix(base * vec3(0.66, 0.60, 0.66), base * 1.06, dif);
		shade *= mix(vec3(0.60, 0.48, 0.50), vec3(1.0), ao);
		shade *= mix(0.9, 1.0, smoothstep(0.0, 0.7, p.y));
		shade *= 0.965 + 0.07 * br;
		float fr = pow(1.0 - max(dot(n, v), 0.0), 3.0);
		shade += base * vec3(1.0, 0.92, 0.8) * fr * 0.22;
		if (h.y > 8.5 && h.y < 9.5) { shade = base + vec3(0.9) * smoothstep(0.013, 0.009, length(p - H - vec3(sign(p.x) * 0.155 - 0.011, 0.018, 0.42)) - 0.004); }
		col = shade;
	}
	COLOR = vec4(col, (hit || !cut) ? 1.0 : 0.0);
}
