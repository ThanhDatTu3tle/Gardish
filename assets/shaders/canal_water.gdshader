shader_type spatial;
render_mode specular_schlick_ggx;
// Nước kênh trong xanh: gần bờ nhạt (thấy đáy cát), giữa kênh đậm; gợn sóng trôi chậm và đốm nắng. Không trong suốt, không phản chiếu thật: nhẹ cho điện thoại.
uniform vec4 shallow : source_color = vec4(0.52, 0.80, 0.74, 1.0);
uniform vec4 deep : source_color = vec4(0.13, 0.48, 0.55, 1.0);
uniform vec4 glint : source_color = vec4(0.90, 0.99, 0.97, 1.0);
varying vec3 at;

float ripple(vec2 p) {
	float a = sin(p.y * 2.1 + TIME * 0.7 + sin(p.x * 1.3 + TIME * 0.31) * 1.4);
	float b = sin(p.y * 3.7 - p.x * 1.9 + TIME * 0.9 + sin(p.y * 0.9) * 1.7);
	float c = sin(p.x * 2.6 + p.y * 1.1 - TIME * 0.5);
	return (a + b + c) / 3.0;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float bank = min(UV.x, 1.0 - UV.x) * 2.0;     // 0 sát bờ, 1 giữa kênh
	float r = ripple(at.xz);
	vec3 col = mix(shallow.rgb, deep.rgb, smoothstep(0.04, 0.62, bank + r * 0.05));
	col *= 1.0 + 0.10 * r;
	// vệt nắng mảnh trôi dọc kênh, đứt quãng
	vec2 p = at.xz;
	float line = sin(p.x * 3.1 + sin(p.y * 0.9 + TIME * 0.35) * 1.3 + sin(p.y * 2.3) * 0.35 + TIME * 0.25);
	float dash = sin(p.y * 2.4 + p.x * 1.7 - TIME * 0.6) + 0.6 * sin(p.y * 1.1 - p.x * 2.9 + TIME * 0.3);
	col = mix(col, glint.rgb, 0.50 * smoothstep(0.955, 0.995, line) * smoothstep(0.35, 0.95, dash));
	col = mix(col, glint.rgb, 0.45 * smoothstep(0.045, 0.02, bank + 0.008 * r)); // bọt sát bờ
	ALBEDO = col;
	ROUGHNESS = 0.35;
	SPECULAR = 0.35;
}
