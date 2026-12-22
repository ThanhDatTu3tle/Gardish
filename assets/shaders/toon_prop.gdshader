shader_type spatial;
// Màu trơn + sáng tối vẽ sẵn cho đồ vật (art bible 3.6): tối dần về chân, mặt úp tối, mặt ngửa sáng, viền sáng nhẹ ở rìa.
// Không dùng texture; chạy tốt trên mobile.

uniform vec4 base_color : source_color = vec4(0.85, 0.3, 0.25, 1.0);
uniform sampler2D paint_tex : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;  // màu vẽ tay của nhân vật; vật khác để trắng
uniform float height = 1.0;          // chiều cao vật (mét, tính từ sàn) để tính độ tối về chân
uniform float foot_dark : hint_range(0.3, 1.0) = 0.7;   // hệ số sáng ở sát sàn
uniform float under_dark : hint_range(0.3, 1.0) = 0.68; // hệ số sáng ở mặt úp xuống
uniform float top_light : hint_range(1.0, 1.4) = 1.08;  // hệ số sáng ở mặt ngửa lên
uniform float rim_amount : hint_range(0.0, 1.0) = 0.22;
uniform vec4 rim_color : source_color = vec4(1.0, 0.92, 0.8, 1.0);

uniform float slim = 0.0;            // làm ốm: thu bề mặt vào theo pháp tuyến (đơn vị model), chân và nan mảnh đi, chiều cao giữ nguyên
uniform float facet : hint_range(0.0, 1.0) = 0.0;  // 0 = bo mềm, 1 = từng mặt phẳng rõ cạnh

uniform float sway = 0.0;              // vải bay trong gió: biên độ (mét); UV.x = độ bay của đỉnh (0 = dính chặt)

varying float v_height;

void vertex() {
	vec3 thin = NORMAL * slim;
	thin.y = min(thin.y, 0.0) * smoothstep(0.08, 0.3, VERTEX.y);  // giữ nguyên mặt trên và chân chạm sàn
	VERTEX -= thin;
	if (sway > 0.0) {
		float k = UV.x * UV.x;
		float gust = 0.55 + 0.45 * sin(TIME * 0.55);   // lúc gió mạnh, lúc lặng
		float wave = 0.55 + 0.30 * sin(TIME * 2.1 - VERTEX.y * 7.0 + VERTEX.x * 3.0) + 0.15 * sin(TIME * 4.3 + VERTEX.x * 11.0);
		VERTEX.z += sway * k * gust * wave;            // chỉ bay ra ngoài, không lún vào rổ
		VERTEX.x += sway * 0.35 * k * gust * sin(TIME * 1.6 - VERTEX.y * 5.0);
		VERTEX.y += sway * 0.25 * k * gust * wave;
		NORMAL = normalize(NORMAL + vec3(0.6 * cos(TIME * 2.1 + VERTEX.x * 9.0), 0.8 * cos(TIME * 2.1 - VERTEX.y * 7.0 + VERTEX.x * 3.0), 0.0) * UV.x * gust * 0.5);
	}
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
	vec3 tint = base_color.rgb * COLOR.rgb * texture(paint_tex, UV).rgb;  // màu đỉnh (model gộp nhiều màu); model GLB không có thì là trắng
	vec3 col = tint * foot * facing;
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	col = mix(col, rim_color.rgb * tint * 1.2, fres * rim_amount);
	ALBEDO = col;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
