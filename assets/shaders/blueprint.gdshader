shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Chế độ sắp xếp quán: phủ màn hình, vẽ lại cả cảnh thành bản vẽ xanh nét trắng + lưới ô trên sàn.
// Riêng hình trong hộp `keep` (món đang chọn) để nguyên màu thật. Suy vị trí thật của từng điểm từ độ sâu nên không phải sửa chất liệu nào.

uniform sampler2D screen : hint_screen_texture, source_color, repeat_disable, filter_linear;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;

uniform vec4 area;                 // vùng đặt đồ: trái, trên, phải, dưới (x, z)
uniform vec4 no_go = vec4(1.0, 1.0, -1.0, -1.0);  // lối vào nằm trong vùng đặt đồ: không vẽ lưới
uniform vec4 keep = vec4(1.0, 1.0, -1.0, -1.0);   // hộp món đang chọn, cùng cách ghi
uniform float keep_low = 0.0;        // hình nằm thấp hơn mức này vẫn là bản vẽ (món khác nằm dưới món đang nhấc lên)
uniform float keep_height = 1.0;
uniform vec4 pad = vec4(1.0, 1.0, -1.0, -1.0);    // nền dưới món đang chọn
uniform vec4 pad_color : source_color = vec4(1.0, 0.8, 0.3, 1.0);
uniform vec4 foots[32];            // vùng chiếm chỗ của các món khác
uniform int foot_count = 0;
uniform float cell = 0.5;
uniform float amount : hint_range(0.0, 1.0) = 1.0;

uniform vec4 paper : source_color = vec4(0.17, 0.33, 0.55, 1.0);
uniform vec4 light : source_color = vec4(0.70, 0.83, 0.96, 1.0);
uniform vec4 ink : source_color = vec4(0.94, 0.98, 1.0, 1.0);

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

vec3 view_at(vec2 uv, mat4 inv_proj) {
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, texture(depth_map, uv).r, 1.0);
	return v.xyz / v.w;
}

bool inside(vec2 p, vec4 r) {
	return p.x > r.x && p.y > r.y && p.x < r.z && p.y < r.w;
}

float grid(vec2 p, float step_size, float px) {   // nét lưới dày px điểm ảnh
	vec2 g = p / step_size;
	vec2 d = abs(fract(g - 0.5) - 0.5) / max(fwidth(g), vec2(0.0001));
	return clamp(px - min(d.x, d.y), 0.0, 1.0);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 v = view_at(uv, INV_PROJECTION_MATRIX);
	vec3 p = (INV_VIEW_MATRIX * vec4(v, 1.0)).xyz;
	bool floor_here = abs(p.y) < 0.03;
	vec2 on_floor = p.xz - area.xy;
	float lines = grid(on_floor, cell, 1.3);
	float half_lines = grid(on_floor, cell * 0.5, 1.0);
	if (!floor_here && p.y > keep_low && p.y < keep_height && inside(p.xz, keep)) {
		discard;   // món đang chọn: giữ nguyên
	}
	vec3 src = texture(screen, uv).rgb;
	float lum = dot(src, vec3(0.299, 0.587, 0.114));
	vec3 col = mix(paper.rgb, light.rgb, smoothstep(0.02, 0.95, lum) * 0.62);
	// nét viền: chỗ độ sâu gãy khúc
	vec2 px = 1.0 / VIEWPORT_SIZE * 1.2;
	float z = -v.z;
	float around = 0.0;
	around += -view_at(uv + vec2(px.x, 0.0), INV_PROJECTION_MATRIX).z;
	around += -view_at(uv - vec2(px.x, 0.0), INV_PROJECTION_MATRIX).z;
	around += -view_at(uv + vec2(0.0, px.y), INV_PROJECTION_MATRIX).z;
	around += -view_at(uv - vec2(0.0, px.y), INV_PROJECTION_MATRIX).z;
	float edge = z > 200.0 ? 0.0 : smoothstep(0.006, 0.03, abs(around - 4.0 * z) / z);
	if (floor_here && inside(p.xz, area) && !inside(p.xz, no_go)) {
		col = mix(col, light.rgb, 0.16);
		for (int i = 0; i < foot_count; i++) {
			if (inside(p.xz, foots[i])) {
				col = mix(col, ink.rgb, 0.22);
				break;
			}
		}
		if (inside(p.xz, pad)) {
			col = mix(col, pad_color.rgb, 0.80);
		}
		col = mix(col, ink.rgb, max(lines * 0.75, half_lines * 0.20));
	} else if (!inside(p.xz, area)) {
		col = mix(col, paper.rgb, 0.45);   // ngoài quán: chìm xuống
	}
	col = mix(col, ink.rgb, edge * 0.75);
	ALBEDO = col;
	ALPHA = amount;
}
