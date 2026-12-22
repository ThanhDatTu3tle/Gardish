// Bộ nặn dùng chung: khối cơ bản + bộ phận cơ thể. Mỗi nhân vật viết map() (hình) và paint() (màu), rồi include chup.gdshaderinc.
// Mã chất liệu: 1 mặt, 2 áo, 3 lớp trong / tạp dề, 4 quần, 5 điểm nhấn, 6 giày, 7 nón / dây, 8 tóc, 9 mắt, 10 da tay chân, 11 tối, 14 trắng.
uniform vec2 res = vec2(1200.0, 1500.0);
uniform float yaw = 0.0;
uniform bool cut = false;
uniform float cy = 1.0;     // tâm khung hình (cao)
uniform float fs = 2.36;    // khung hình cao bao nhiêu đơn vị

const vec3 AD = vec3(0.7000, -0.7139, 0.0200);  // hướng tay dạng chữ A

float ell(vec3 p, vec3 r) { float k0 = length(p / r); float k1 = length(p / (r * r)); return k0 * (k0 - 1.0) / max(k1, 0.0001); }
float cap(vec3 p, vec3 a, vec3 b, float r1, float r2) { vec3 pa = p - a, ba = b - a; float t = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * t) - mix(r1, r2, t); }
float rbox(vec3 p, vec3 b, float r) { vec3 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - r; }
float cyl(vec3 p, float h, float r, float k) { vec2 d = abs(vec2(length(p.xz), p.y)) - vec2(r, h) + k; return min(max(d.x, d.y), 0.0) + length(max(d, 0.0)) - k; }
float tor(vec3 p, float R, float r) { return length(vec2(length(p.xz) - R, p.y)) - r; }
float torz(vec3 p, float R, float r) { return length(vec2(length(p.xy) - R, p.z)) - r; }
float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }
float smax(float a, float b, float k) { return -smin(-a, -b, k); }
vec3 rz(vec3 p, float a) { float c = cos(a), s = sin(a); return vec3(c * p.x - s * p.y, s * p.x + c * p.y, p.z); }
vec3 rx(vec3 p, float a) { float c = cos(a), s = sin(a); return vec3(p.x, c * p.y - s * p.z, s * p.y + c * p.z); }
vec3 mir(vec3 p) { return vec3(abs(p.x), p.y, p.z); }
vec2 u(vec2 a, float d, float m) { return d < a.x ? vec2(d, m) : a; }

// Tay trần từ vai sh dài L, kèm bàn tay cỡ hs. s là toạ độ đã gập đôi (mir).
float arm(vec3 s, vec3 sh, float L, float r1, float r2, float hs) {
	float d = cap(s, sh, sh + AD * L, r1, r2);
	vec3 h = (s - sh - AD * (L + 0.055 * hs)) / hs;
	d = smin(d, ell(rz(h, 0.775), vec3(0.075, 0.095, 0.062)) * hs, 0.04);
	return smin(d, cap(h, vec3(-0.03, 0.02, 0.05), vec3(-0.035, -0.045, 0.085), 0.03, 0.026) * hs, 0.03);
}
float sleeve(vec3 s, vec3 sh, float L, float r1, float r2) {
	return smax(cap(s, sh, sh + AD * (L + 0.02), r1, r2), dot(s - sh, AD) - L, 0.025);
}
// Tóc ôm đầu, khoét ô mặt (tâm fc, cỡ fr), cắt ngang ở low.
float hair(float hd, vec3 q, float th, vec3 fc, vec3 fr, float low) {
	float d = smax(hd - th, -ell(q - fc, fr), 0.03);
	return smax(d, -(q.y - low), 0.03);
}
// Mắt chấm + đốm sáng. e = vị trí mắt trái so với tâm đầu.
vec2 eyes(vec2 r, vec3 q, vec3 e, float k) {
	vec3 qs = mir(q);
	r = u(r, ell(qs - e, vec3(0.036, 0.047, 0.03) * k), 9.0);
	float side = q.x < 0.0 ? -1.0 : 1.0;
	return u(r, ell(q - vec3(side * e.x - 0.011 * k, e.y + 0.018 * k, e.z + 0.026 * k), vec3(0.013, 0.013, 0.008) * k), 14.0);
}
float ears(vec3 q, float x, float y, float k) { return ell(mir(q) - vec3(x, y, -0.02), vec3(0.06, 0.10, 0.055) * k); }
// Bàn chân + đế: c = giữa bàn chân trên sàn.
float foot(vec3 s, vec3 c, vec3 r) { return ell(s - c - vec3(0.0, 0.07, 0.0), r); }
float sole(vec3 s, vec3 c, float w, float h, float l) { return rbox(s - c - vec3(0.0, h, 0.0), vec3(w, h, l), min(h, 0.03) * 0.95); }

float hash(vec3 p) { ivec3 i = ivec3(p) + 1000; uint n = uint(i.x) * 73856093u ^ uint(i.y) * 19349663u ^ uint(i.z) * 83492791u; n = (n ^ (n >> 13u)) * 1274126177u; n ^= n >> 16u; return float(n & 65535u) / 65535.0; }
float noise(vec3 p) {
	vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// Má hồng, mũi ửng. ck = vị trí má trái, nz = mũi.
vec3 blush(vec3 q, vec3 skin, vec3 ck, vec3 nz, float amt) {
	vec3 qs = mir(q), red = vec3(0.92, 0.42, 0.36);
	vec3 c = mix(skin, red, amt * smoothstep(0.115, 0.035, length((qs - ck) * vec3(1.0, 1.3, 0.8))));
	return mix(c, red, amt * 0.6 * smoothstep(0.10, 0.03, length(q - nz)));
}
// Nét cong (miệng, mắt cười): giữa tại c, cong k, nửa rộng w, nửa dày t.
float arc(vec2 p, vec2 c, float k, float w, float t) {
	p -= c;
	return smoothstep(t * 1.5, t * 0.8, abs(p.y - k * p.x * p.x)) * smoothstep(w, w * 0.88, abs(p.x));
}
