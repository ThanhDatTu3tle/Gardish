extends Node
## Phủ màu + gắn xương cho lưới Tripo từ chính bản nặn, khỏi tốn credit Texture / Rig.
## Chạy từ gốc repo: godot --path tools/concept res://nuong.tscn -- --chars=chu_tu,teo   (bỏ --chars = làm hết)
## Vào: assets/models/<glb>.glb + tools/concept/<id>.gdshader + scripts/view/people.gd. Ra: assets/characters/<id>.res, <id>.png
const SIZE := 1024
const BANDS := 8
const FEET := 0.10   # phần thấp nhất dùng để canh chiều sâu (bàn chân), vì tóc Tripo dựng có thể sâu hơn bản nặn

var root := ProjectSettings.globalize_path("res://").path_join("../../").simplify_path() + "/"
var people


func _ready() -> void:
	people = load(root + "scripts/view/people.gd")
	var ids: Array = people.LIST.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--chars="):
			ids = Array(a.substr(8).split(","))
	DirAccess.make_dir_recursive_absolute(root + "assets/characters")
	for id in ids:
		await _one(id)
	get_tree().quit()


## Phần map() + paint() của nhân vật, dùng lại được trong shader khác.
func _core(id: String) -> String:
	var t := FileAccess.get_file_as_string("res://%s.gdshader" % id)
	if t.contains("nan.gdshaderinc"):
		return t.substr(t.find("#include")).replace("#include \"res://chup.gdshaderinc\"", "")
	var a := t.find("const vec3 H")
	return t.substr(a, t.find("vec3 normal(") - a)


func _shader(code: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = code
	return m


func _viewport(size: int) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(size, size)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	return vp


func _grab(vp: SubViewport) -> Image:
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img


## Khung của bản nặn (ngang, cao) và tâm bàn chân theo chiều sâu, đo bằng bóng nhìn thẳng (không phối cảnh) từ trước và từ bên.
func _bounds(core: String) -> Vector3:
	var vp := _viewport(600)
	var r := ColorRect.new()
	r.size = Vector2(600, 600)
	vp.add_child(r)
	r.material = _shader("shader_type canvas_item; render_mode unshaded, blend_disabled;\nuniform bool b_side = false;\n" + core + """
void fragment() {
	vec2 a = UV * 2.4 - 1.2; float y = 1.2 - a.y - 0.05;
	float t = -1.3; bool hit = false;
	for (int i = 0; i < 90; i++) {
		float d = map(b_side ? vec3(t, y, a.x) : vec3(a.x, y, t)).x;
		if (d < 0.001) { hit = true; break; }
		t += d * 0.8; if (t > 1.3) { break; }
	}
	COLOR = vec4(1.0, 1.0, 1.0, hit ? 1.0 : 0.0);
}""")
	var f := Rect2i((await _grab(vp)).get_used_rect())
	(r.material as ShaderMaterial).set_shader_parameter("b_side", true)
	var img := await _grab(vp)
	var k := 2.4 / 600.0
	var tall := 2.4 - 0.05 - f.position.y * k
	var cut := int(600 - (0.05 + tall * FEET) / k)
	var s := img.get_region(Rect2i(0, cut, 600, 600 - cut)).get_used_rect()
	vp.queue_free()
	return Vector3(f.size.x * k, tall, (s.position.x + s.size.x / 2.0) * k - 1.2)


func _one(id: String) -> void:
	var core := _core(id)
	var box := await _bounds(core)
	var st := GLTFState.new()
	var doc := GLTFDocument.new()
	doc.append_from_file(root + "assets/models/%s.glb" % people.LIST[id].glb, st)
	var scn := doc.generate_scene(st)
	var src: Mesh = (scn.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	# Đưa lưới về đúng toạ độ bản nặn, hàn pháp tuyến mềm.
	var arr := src.surface_get_arrays(0)
	var ab := src.get_aabb()
	var pos: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var near := INF
	var far := -INF
	for p in pos:
		if p.y - ab.position.y < ab.size.y * FEET:
			near = minf(near, p.z)
			far = maxf(far, p.z)
	var k := box.y / ab.size.y   # một tỉ lệ cho cả ba chiều, không bóp méo dáng Tripo dựng
	for i in pos.size():
		pos[i] = Vector3((pos[i].x - ab.get_center().x) * k, (pos[i].y - ab.position.y) * k, (pos[i].z - (near + far) / 2.0) * k + box.z)
	if people.LIST[id].get("loose_hair", false):
		pos = _close_gaps(id, pos, idx)
	var sums := {}
	for i in range(0, idx.size(), 3):
		var n := (pos[idx[i + 2]] - pos[idx[i]]).cross(pos[idx[i + 1]] - pos[idx[i]])
		for j in 3:
			var key: Vector3 = pos[idx[i + j]].snapped(Vector3.ONE * 0.0005)
			sums[key] = sums.get(key, Vector3.ZERO) + n
	var nor := PackedVector3Array()
	for p in pos:
		nor.append((sums.get(p.snapped(Vector3.ONE * 0.0005), Vector3.UP) as Vector3).normalized())
	var clean := []
	clean.resize(Mesh.ARRAY_MAX)
	clean[Mesh.ARRAY_VERTEX] = pos
	clean[Mesh.ARRAY_NORMAL] = nor
	clean[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, clean)
	am.lightmap_unwrap(Transform3D.IDENTITY, 0.0045)
	arr = am.surface_get_arrays(0)
	arr[Mesh.ARRAY_TEX_UV] = arr[Mesh.ARRAY_TEX_UV2]
	arr[Mesh.ARRAY_TEX_UV2] = null
	_skin(id, arr)
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var err := ResourceSaver.save(out, root + "assets/characters/%s.res" % id, ResourceSaver.FLAG_COMPRESS)
	(await _bake(core, out, id)).save_png(root + "assets/characters/%s.png" % id)
	print("%s: ngang %.2f (nặn %.2f), cao %.2f, %d đỉnh, %d tam giác, lưu %s" % [id, ab.size.x * k, box.x, box.y, (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3, error_string(err)])
	scn.free()


## Đồ thị lưới sau khi hàn đỉnh trùng: id = đỉnh -> nút, pts = vị trí nút, near = nút kề.
func _graph(pos: PackedVector3Array, idx: PackedInt32Array) -> Dictionary:
	var ids := {}
	var id := PackedInt32Array()
	var pts: Array[Vector3] = []
	var near: Array = []
	for p in pos:
		var key := Vector3i((p / 0.0005).round())
		if not ids.has(key):
			ids[key] = pts.size()
			pts.append(p)
			near.append({})
		id.append(ids[key])
	for i in range(0, idx.size(), 3):
		for j in 3:
			var a := id[idx[i + j]]
			var b := id[idx[i + (j + 1) % 3]]
			near[a][b] = true
			near[b][a] = true
	return {"id": id, "pts": pts, "near": near}


## Các nút nối liền với `from`, chỉ đi qua nút mà ok(nút) đúng.
func _flood(g: Dictionary, from: int, ok: Callable) -> Dictionary:
	var seen := {from: true}
	var todo := [from]
	while not todo.is_empty():
		for b in g.near[todo.pop_back()]:
			if not seen.has(b) and ok.call(b):
				seen[b] = true
				todo.append(b)
	return seen


## Đuôi tóc mà Tripo dựng hở khỏi đầu thì kéo vào cho dính (chỉ người có loose_hair; kính, đế giày cũng là mảnh rời nhưng nằm đúng chỗ).
func _parts(g: Dictionary) -> Array:
	var left := {}
	for i in g.pts.size():
		left[i] = true
	var out := []
	while not left.is_empty():
		var part := _flood(g, left.keys()[0], func(_b): return true)
		for i in part:
			left.erase(i)
		out.append(part)
	out.sort_custom(func(a, b): return a.size() > b.size())
	return out


func _close_gaps(id: String, pos: PackedVector3Array, idx: PackedInt32Array) -> PackedVector3Array:
	var g := _graph(pos, idx)
	var parts := _parts(g)
	for k in range(1, parts.size()):
		var best := INF
		var move := Vector3.ZERO
		for a in parts[k]:
			for b in parts[0]:
				var v: Vector3 = g.pts[b] - g.pts[a]
				if v.length_squared() < best:
					best = v.length_squared()
					move = v
		if parts[k].size() > 100 and move.length() > 0.2:
			print("  %s: mảnh rời %d đỉnh hở %.2f, kéo vào" % [id, parts[k].size(), move.length()])
			move += move.normalized() * 0.05
			for i in pos.size():
				if parts[k].has(g.id[i]):
					pos[i] += move
	return pos


## Trọng số xương: tay = phần lưới nối liền với bàn tay khi cắt ngang cánh tay (không dính bụng), đầu trên cổ, chân dưới hông,
## còn lại là thân; sau đó làm mịn theo lưới để chỗ khớp gập không gãy.
func _skin(id: String, arr: Array) -> void:
	var d: Dictionary = people.LIST[id]
	var ad: Vector3 = (people.ARM_DIR as Vector3).normalized()
	var names: Array = people.joints(id).map(func(j): return j[0])
	var g := _graph(arr[Mesh.ARRAY_VERTEX], arr[Mesh.ARRAY_INDEX])
	var pts: Array[Vector3] = g.pts
	var along := func(i: int, sg: float) -> Vector2:   # (dọc tay, cách trục tay)
		var s: Vector3 = pts[i] * Vector3(sg, 1, 1) - Vector3(d.sh.x, d.sh.y, 0)
		var t := s.dot(ad)
		return Vector2(t, (s - ad * t).length())
	var limb := {}
	for sg in [1.0, -1.0]:
		var tip := -1
		for i in pts.size():
			var a: Vector2 = along.call(i, sg)
			if a.y < 0.15 and (tip < 0 or a.x > (along.call(tip, sg) as Vector2).x):
				tip = i
		var found := {}
		for step in 40:
			var cut: float = float(d.arm) - 0.05 - step * 0.01
			if cut < 0.0:
				break
			var part := _flood(g, tip, func(b): return (along.call(b, sg) as Vector2).x > cut)
			if part.keys().any(func(b): return pts[b].x * sg < 0.03 or (along.call(b, sg) as Vector2).y > float(d.ra) + 0.14):
				break
			found = part
		for b in found:
			limb[b] = sg
	var head_part := {}
	var parts := _parts(g)
	for k in range(1, parts.size()):
		var mid := Vector3.ZERO
		for i in parts[k]:
			mid += pts[i] / parts[k].size()
		if mid.y > float(d.neck):
			head_part.merge(parts[k])
	var w: Array = []
	for i in pts.size():
		var p := pts[i]
		var sg := 1.0 if p.x >= 0.0 else -1.0
		var side := "L" if sg > 0.0 else "R"
		var a: Vector2 = along.call(i, sg)
		var arm := smoothstep(-0.03, 0.10, a.x)
		if not limb.has(i):
			var off := p * Vector3(sg, 1, 1) - Vector3(d.sh.x, d.sh.y, 0) - ad * a.x
			arm *= (1.0 - smoothstep(d.ra + 0.03, d.ra + 0.07, a.y)) if off.dot(Vector3(-0.7139, -0.7, 0.0)) < 0.0 else 0.0
		var head := smoothstep(d.neck - 0.04, d.neck + 0.05, p.y + 0.15 * p.z)
		if head_part.has(i):
			head = 1.0
			arm = 0.0
		elif p.y > float(d.sh.y) + 0.19:
			arm = 0.0
		head *= 1.0 - arm
		var elbow := smoothstep(d.arm * 0.5 - 0.06, d.arm * 0.5 + 0.06, a.x)
		var rest := 1.0 - arm - head
		var leg := rest * (1.0 - smoothstep(d.hip - 0.09, d.hip + 0.05, p.y))
		var left := smoothstep(-0.03, 0.03, p.x)
		var knee := 1.0 - smoothstep(d.hip * 0.52 - 0.05, d.hip * 0.52 + 0.05, p.y)
		var row := PackedFloat32Array()
		row.resize(names.size())
		row[names.find("Head")] = head
		row[names.find("Spine")] = rest - leg
		row[names.find("Shoulder" + side)] = arm * (1.0 - elbow)
		row[names.find("Elbow" + side)] = arm * elbow
		row[names.find("HipL")] = leg * left * (1.0 - knee)
		row[names.find("HipR")] = leg * (1.0 - left) * (1.0 - knee)
		row[names.find("KneeL")] = leg * left * knee
		row[names.find("KneeR")] = leg * (1.0 - left) * knee
		w.append(row)
	for pass_i in 3:
		var next: Array = []
		for i in w.size():
			var row: PackedFloat32Array = w[i].duplicate()
			var n: Array = g.near[i].keys()
			if not n.is_empty():
				for j in row.size():
					var sum := 0.0
					for b in n:
						sum += w[b][j]
					row[j] = lerpf(row[j], sum / n.size(), 0.5)
			next.append(row)
		w = next
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	for i in g.id:
		var row: PackedFloat32Array = w[i]
		var ks := range(row.size())
		ks.sort_custom(func(a, b): return row[a] > row[b])
		var sum := row[ks[0]] + row[ks[1]] + row[ks[2]] + row[ks[3]]
		for j in 4:
			bones.append(ks[j])
			weights.append(row[ks[j]] / sum)
	arr[Mesh.ARRAY_BONES] = bones
	arr[Mesh.ARRAY_WEIGHTS] = weights


## Trải lưới ra mặt phẳng UV rồi, tại từng điểm, dò từ ngoài vào bản nặn để lấy màu + bóng góc kẹt + vân cọ.
func _bake(core: String, mesh: Mesh, id: String) -> Image:
	var vp := _viewport(SIZE)
	var cam := Camera3D.new()
	cam.position.z = 5.0
	vp.add_child(cam)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.extra_cull_margin = 100.0
	vp.add_child(mi)
	var eye := "if (m > 8.5 && m < 9.5) { base += vec3(0.9) * smoothstep(0.018, 0.012, length(q - H - vec3(sign(q.x) * 0.155 - 0.011, 0.018, 0.42))); }" if id == "chu_tu" else ""
	var mat := _shader("shader_type spatial; render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;\nuniform float lo; uniform float hi; uniform vec3 hand; varying vec3 op; varying vec3 on;\n" + core + """
void vertex() { op = VERTEX; on = NORMAL; POSITION = vec4(UV.x * 2.0 - 1.0, UV.y * 2.0 - 1.0, 0.5, 1.0); }
vec3 lin(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
void fragment() {
	float v = FRAGCOORD.y / VIEWPORT_SIZE.y;
	if (v < lo || v >= hi) { discard; }
	vec3 n = normalize(on);
	float o = 0.0;
	for (int i = 0; i < 14; i++) { if (map(op + n * o).x > 0.002) { break; } o += 0.012; }   // lưới lún trong bản nặn thì lùi ra ngoài trước
	vec3 q = op + n * o; float m = map(op).y; vec2 h;
	for (int i = 0; i < 40; i++) {
		h = map(q);
		if (h.x < 0.001) { m = h.y; break; }
		o -= h.x * 0.75; if (o < -0.25) { q = op; break; }
		q = op + n * o;
	}
	if (length(vec3(abs(op.x), op.yz) - hand) < 0.115 || length(op.xy - H.xy - vec2(0.0, -0.09)) < 0.05) {   // bàn tay, mũi: lấy mặt gần nhất cho khỏi dính màu bộ phận bên cạnh
		q = op; vec2 e = vec2(0.002, 0.0);
		for (int i = 0; i < 5; i++) {
			h = map(q);
			vec3 gr = vec3(map(q + e.xyy).x - h.x, map(q + e.yxy).x - h.x, map(q + e.yyx).x - h.x);
			q -= gr / max(length(gr), 0.00001) * h.x * 0.9;
		}
		m = map(q).y;
	}
	vec3 base = paint(q, m);
	EYE
	float ao = 0.0, w = 1.0;
	for (int i = 1; i <= 5; i++) { float d = 0.03 * float(i); ao += (d - map(q + n * d).x) * w; w *= 0.7; }
	ao = clamp(1.0 - 1.4 * ao, 0.0, 1.0);
	float br = noise(q * vec3(14.0, 5.0, 14.0)) * 0.6 + noise(q * vec3(34.0, 11.0, 34.0)) * 0.4;
	if (!(m > 8.5 && m < 9.5 || m > 13.5)) { base *= mix(vec3(0.70, 0.58, 0.60), vec3(1.0), ao) * (0.94 + 0.12 * br); }
	ALBEDO = lin(clamp(base, 0.0, 1.0));
}""".replace("EYE", eye))
	var d: Dictionary = people.LIST[id]
	mat.set_shader_parameter("hand", Vector3(d.sh.x, d.sh.y, 0) + (people.ARM_DIR as Vector3).normalized() * float(d.arm))
	mi.material_override = mat
	var sheet := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for b in BANDS:
		mat.set_shader_parameter("lo", float(b) / BANDS)
		mat.set_shader_parameter("hi", float(b + 1) / BANDS)
		var img := await _grab(vp)
		var y := SIZE * b / BANDS
		sheet.blit_rect(img, Rect2i(0, y, SIZE, SIZE / BANDS), Vector2i(0, y))
	vp.queue_free()
	# Loang màu ra mép mảnh UV để không lộ đường nối.
	var v2 := _viewport(SIZE)
	var r := ColorRect.new()
	r.size = Vector2(SIZE, SIZE)
	v2.add_child(r)
	r.material = _shader("""shader_type canvas_item; render_mode unshaded, blend_disabled;
uniform sampler2D t : filter_nearest;
void fragment() {
	ivec2 p = ivec2(FRAGCOORD.xy); vec4 c = texelFetch(t, p, 0); float best = 999.0;
	if (c.a < 0.5) { for (int y = -7; y <= 7; y++) { for (int x = -7; x <= 7; x++) {
		ivec2 q = p + ivec2(x, y); if (q.x < 0 || q.y < 0 || q.x >= SIZE || q.y >= SIZE) { continue; }
		vec4 s = texelFetch(t, q, 0); float d = float(x * x + y * y);
		if (s.a > 0.5 && d < best) { best = d; c = s; } } } }
	COLOR = vec4(c.a > 0.5 ? c.rgb : vec3(0.7, 0.55, 0.45), 1.0);
}""".replace("SIZE", str(SIZE)))
	(r.material as ShaderMaterial).set_shader_parameter("t", ImageTexture.create_from_image(sheet))
	var done := await _grab(v2)
	v2.queue_free()
	done.convert(Image.FORMAT_RGB8)
	return done
