shader_type spatial;
// Màu trơn + sáng tối vẽ sẵn cho đồ vật (art bible 3.6): tối dần về chân, mặt úp tối, mặt ngửa sáng, viền sáng nhẹ ở rìa.
// Không dùng texture; chạy tốt trên mobile.

uniform vec4 base_color : source_color = vec4(0.85, 0.3, 0.25, 1.0);
uniform float height = 1.0;          // chiều cao vật (mét, tính từ sàn) để tính độ tối về chân
uniform float foot_dark : hint_range(0.3, 1.0) = 0.7;   // hệ số sáng ở sát sàn
uniform float under_dark : hint_range(0.3, 1.0) = 0.68; // hệ số sáng ở mặt úp xuống
uniform float top_light : hint_range(1.0, 1.4) = 1.08;  // hệ số sáng ở mặt ngửa lên
uniform float rim_amount : hint_range(0.0, 1.0) = 0.22;
uniform vec4 rim_color : source_color = vec4(1.0, 0.92, 0.8, 1.0);

uniform float stretch_x = 0.0;       // kéo giãn bề ngang (đơn vị model): chân bàn dời ra nguyên khối, mặt bàn dài ra
uniform float slim = 0.0;            // làm ốm: thu bề mặt vào theo pháp tuyến (đơn vị model), chân và nan mảnh đi, chiều cao giữ nguyên
uniform float facet : hint_range(0.0, 1.0) = 0.0;  // 0 = bo mềm, 1 = từng mặt phẳng rõ cạnh

varying float v_height;

void vertex() {
	vec3 thin = NORMAL * slim;
	thin.y = min(thin.y, 0.0) * smoothstep(0.08, 0.3, VERTEX.y);  // giữ nguyên mặt trên và chân chạm sàn
	VERTEX -= thin;
	VERTEX.x += sign(VERTEX.x) * stretch_x * 0.5 * smoothstep(0.12, 0.28, abs(VERTEX.x));
	v_height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	vec3 flat_n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	flat_n *= sign(dot(flat_n, NORMAL) + 0.0001);
	NORMAL = normalize(mix(NORMAL, flat_n, facet));
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float h = clamp(v_height / max(height, 0.001), 0.0, 1.0);
	float foot = mix(foot_dark, 1.0, smoothstep(0.0, 0.6, h));
	float up = wn.y;
	float facing = up >= 0.0 ? mix(1.0, top_light, up) : mix(1.0, under_dark, -up);
	vec3 tint = base_color.rgb * COLOR.rgb;  // màu đỉnh (model gộp nhiều màu); model GLB không có thì là trắng
	vec3 col = tint * foot * facing;
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	col = mix(col, rim_color.rgb * tint * 1.2, fres * rim_amount);
	ALBEDO = col;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
