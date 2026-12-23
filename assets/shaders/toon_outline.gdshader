shader_type spatial;
render_mode cull_front, unshaded;
// Viền mỏng quanh vật: vẽ lại mô hình phình ra theo pháp tuyến, chỉ thấy mặt sau. Màu viền = màu vật tối đi, không đen.

uniform vec4 outline_color : source_color = vec4(0.4, 0.12, 0.1, 1.0);
uniform sampler2D paint_tex : source_color, hint_default_white, filter_linear_mipmap;
global uniform float outline_light;   // tối dần về đêm (daylight.gd); viền không ăn đèn nên phải tự giảm
uniform float width = 0.03;   // độ dày viền, theo đơn vị của model (đã nhân với co giãn)

uniform float slim = 0.0;            // làm ốm: thu bề mặt vào theo pháp tuyến (đơn vị model), chân và nan mảnh đi, chiều cao giữ nguyên
uniform float foot_fade = 0.0;         // viền mảnh dần về 0 ở sát sàn (cao bao nhiêu, đơn vị model) để chân ghế không tòe gai

void vertex() {
	vec3 thin = NORMAL * slim;
	thin.y = min(thin.y, 0.0) * smoothstep(0.08, 0.3, VERTEX.y);  // giữ nguyên mặt trên và chân chạm sàn
	float w = width * (foot_fade > 0.0 ? smoothstep(0.0, foot_fade, VERTEX.y) : 1.0);
	VERTEX -= thin;
	vec3 dir = dot(CUSTOM0.xyz, CUSTOM0.xyz) > 0.25 ? CUSTOM0.xyz : NORMAL;  // khối cạnh sắc có pháp tuyến trung bình riêng (mesh_kit crisp)
	VERTEX += dir * w * COLOR.a;  // alpha màu đỉnh = độ dày viền (0: không viền, vd mắt)
}

void fragment() {
	ALBEDO = outline_color.rgb * COLOR.rgb * texture(paint_tex, UV).rgb * outline_light;
}
