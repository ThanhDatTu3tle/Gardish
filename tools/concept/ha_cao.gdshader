shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://nan.gdshaderinc"
// Một viên há cảo: hình bán nguyệt đáy phẳng, bụng ửng hồng nhân tôm, mép gấp bảy nếp cong về phía trước.
vec3 bend(vec3 p) { return vec3(p.x, p.y, p.z + 0.34 * p.x * p.x); }   // hai đầu cong ra sau
float pleat(float x) { float f = fract(x * 3.6 + 0.5); return smoothstep(0.0, 0.72, f) * smoothstep(1.0, 0.86, f); }
vec2 map(vec3 p) {
	vec3 q = bend(p);
	float d = ell(q - vec3(0.0, 0.0, 0.0), vec3(0.98, 0.50, 0.46));
	float top = 0.50 * sqrt(max(1.0 - q.x * q.x / 0.98, 0.0));
	// mép vỏ dựng trên sống lưng, từng nếp xếp chồng
	float in_x = smoothstep(0.92, 0.70, abs(q.x));
	float pl = pleat(q.x) * in_x;
	vec3 e = q - vec3(0.0, top - 0.02, 0.02);
	float rim = rbox(vec3(max(abs(e.x) - 0.80, 0.0), e.y - 0.03 - 0.05 * pl, e.z - 0.05 * pl), vec3(0.03, 0.10 + 0.03 * pl, 0.055), 0.03);
	d = smin(d, rim, 0.13);
	d -= 0.030 * pl * smoothstep(-0.05, 0.32, q.y) * smoothstep(-0.05, 0.25, q.z);   // nếp chạy xuống bụng
	d = smax(d, -(p.y + 0.20), 0.07);
	return vec2(d * 0.6, 1.0);
}
vec3 paint(vec3 p, float m) {
	vec3 q = bend(p);
	float pl = pleat(q.x) * smoothstep(0.92, 0.70, abs(q.x));
	vec3 c = vec3(0.97, 0.94, 0.88);
	float belly = smoothstep(0.62, 0.10, length(vec2(q.x * 0.72, (q.y - 0.02) * 1.6))) * smoothstep(0.0, 0.3, q.z);
	c = mix(c, vec3(0.97, 0.76, 0.66), 0.75 * belly);
	c = mix(c, vec3(0.83, 0.72, 0.60), 0.55 * smoothstep(0.35, 0.0, pl) * smoothstep(0.12, 0.35, q.y) * smoothstep(0.86, 0.70, abs(q.x)));
	return c;
}
#include "res://mon_an.gdshaderinc"
