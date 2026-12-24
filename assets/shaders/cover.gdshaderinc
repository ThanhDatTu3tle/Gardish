// Chỗ có mái che khi mưa (weather_view.gd gửi vào): tán dù tròn + mái bạt chữ nhật của xe bánh mì.
uniform vec3 covers[8];                // x, z, bán kính
uniform int cover_count = 0;
uniform vec4 roof_at = vec4(0.0, 0.0, 1.0, 0.0);   // x, z của xe, cos và sin góc xoay
uniform vec4 roof = vec4(0.0);         // mái, toạ độ theo xe: trái, sau, phải, trước (rỗng = không có)

// > 0 = nằm dưới mái, càng lớn càng sâu bên trong (mét)
float under_cover(vec2 p) {
	float best = -100.0;
	for (int i = 0; i < cover_count; i++) {
		best = max(best, covers[i].z - distance(p, covers[i].xy));
	}
	if (roof.z > roof.x) {
		vec2 d = p - roof_at.xy;
		vec2 q = vec2(roof_at.z * d.x + roof_at.w * d.y, roof_at.z * d.y - roof_at.w * d.x);
		best = max(best, min(min(q.x - roof.x, roof.z - q.x), min(q.y - roof.y, roof.w - q.y)));
	}
	return best;
}
