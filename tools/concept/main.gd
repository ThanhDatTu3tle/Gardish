extends Node
## Chụp nhân vật nặn bằng shader. Vẽ từng dải để GPU không bị treo.
## godot --path tools/concept -- --chars=ba_sau,teo --out=D:/duong/dan [--views=1-truoc:0,...] [--w=1200 --h=1500] [--cut] [--same]
## --cut: nền trong suốt; --same: mọi người cùng một tỉ lệ (để xếp hàng so cao thấp), mặc định phóng vừa khung.
## Cao thật của từng người trong đơn vị nặn (1 đơn vị = 0,61 m trong game): dùng để tính khung hình.
const TALL := {"chu_tu": 2.0, "ba_sau": 1.80, "teo": 2.23, "chi_hanh": 2.02, "be_na": 1.50, "anh_bay": 1.94, "thim_ba": 2.0, "main_nam": 2.04, "main_nu": 2.04}

func _ready() -> void:
	var o := {"chars": "chu_tu", "out": "out", "w": "1200", "h": "1500", "views": "1-truoc:0", "ss": "2"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var ss := int(o.ss)
	var size := Vector2i(int(o.w), int(o.h)) * ss
	var vp := SubViewport.new()
	vp.size = size
	vp.transparent_bg = o.has("cut")
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var r := ColorRect.new()
	vp.add_child(r)
	var rows := 25
	for who in o.chars.split(","):
		var m := ShaderMaterial.new()
		m.shader = load("res://%s.gdshader" % who)
		m.set_shader_parameter("res", Vector2(size))
		m.set_shader_parameter("cut", o.has("cut"))
		var tall: float = TALL.get(who, float(o.get("tall", "1.6")))   # đồ vật, món ăn: --tall= khung hình, --cy=, --pitch= (độ)
		m.set_shader_parameter("cy", 1.25 if o.has("same") else tall / 2.0)
		m.set_shader_parameter("fs", 2.7 if o.has("same") else tall * 1.17)
		if not TALL.has(who):
			m.set_shader_parameter("cy", float(o.get("cy", "0")))
			m.set_shader_parameter("pitch", deg_to_rad(float(o.get("pitch", "24"))))
		r.material = m
		for v in o.views.split(","):
			var p: PackedStringArray = v.split(":")
			m.set_shader_parameter("yaw", deg_to_rad(float(p[1])))
			for i in rows:
				var y0 := size.y * i / rows
				r.position = Vector2(0, y0)
				r.size = Vector2(size.x, size.y * (i + 1) / rows - y0)
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8 if o.has("cut") else Image.FORMAT_RGB8)
			img.resize(int(o.w), int(o.h), Image.INTERPOLATE_LANCZOS)
			img.save_png("%s/%s-%s.png" % [o.out, who.replace("_", "-"), p[0]])
	get_tree().quit()
