extends Node3D
## Hình ảnh thời tiết: đổi ánh sáng + trời, mưa rơi + vòng nước, lá bay theo gió, tuyết. Chỉ đọc state.weather.
## Mỗi thứ là một lưới + một shader (assets/shaders/rain, splash, leaves), không dùng hệ hạt; không mưa thì tắt hẳn.

const Street := preload("res://scripts/view/street.gd")

## [nắng, màu nắng, sáng nền, màu trời, trời đổi bao nhiêu, mưa, gió, lá, tuyết]
const LOOKS := {
	"sunny": [1.05, Color(1.0, 0.97, 0.90), 1.0, Color(0.72, 0.86, 0.95), 0.0, 0.0, 0.0, 0.0, 0.0],
	"breeze": [1.0, Color(1, 1, 1), 1.0, Color(0.70, 0.88, 0.98), 0.3, 0.0, 0.35, 0.35, 0.0],
	"cloudy": [0.55, Color(0.94, 0.97, 1.0), 1.12, Color(0.76, 0.81, 0.85), 0.75, 0.0, 0.1, 0.0, 0.0],
	"windy": [0.75, Color(0.98, 0.98, 1.0), 1.05, Color(0.75, 0.82, 0.87), 0.6, 0.0, 1.0, 1.0, 0.0],
	"heat": [1.38, Color(1.0, 0.90, 0.68), 1.10, Color(0.98, 0.93, 0.78), 0.65, 0.0, 0.0, 0.0, 0.0],
	"drizzle": [0.40, Color(0.88, 0.94, 1.0), 1.05, Color(0.68, 0.74, 0.79), 0.9, 0.35, 0.1, 0.0, 0.0],
	"rain": [0.22, Color(0.82, 0.90, 1.0), 0.95, Color(0.56, 0.63, 0.70), 0.95, 0.75, 0.3, 0.0, 0.0],
	"storm": [0.10, Color(0.75, 0.85, 1.0), 0.78, Color(0.38, 0.44, 0.52), 1.0, 1.0, 1.0, 0.7, 0.0],
	"snow": [0.55, Color(0.92, 0.96, 1.0), 1.12, Color(0.80, 0.85, 0.91), 0.85, 0.6, 0.15, 0.0, 1.0],
}
const BLEND := 2.5            ## giây để trời đổi hẳn
const DROPS := 2200
const RINGS := 260
const LEAVES := 70

var now: Array = []           ## trạng thái đang hiện (đang chuyển dần tới LOOKS của thời tiết mới)
var _rain: MeshInstance3D
var _rings: MeshInstance3D
var _leaves: MeshInstance3D
var _water: ShaderMaterial     ## lớp nước trên nền
var wet := 0.0                 ## nền ướt tới đâu: mưa thì thấm nhanh, tạnh thì khô chậm


func _ready() -> void:
	_rain = _swarm("rain", DROPS)
	_rings = _swarm("splash", RINGS)
	_leaves = _swarm("leaves", LEAVES)
	_water = ShaderMaterial.new()
	_water.shader = load("res://assets/shaders/wet_ground.gdshader")
	_mat(_rings).set_shader_parameter("curb", Street.CURB)
	_mat(_rings).set_shader_parameter("road_y", Street.ROAD_Y)


static func _mat(mi: MeshInstance3D) -> ShaderMaterial:
	return mi.material_override


func _swarm(shader: String, count: int) -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		st.set_color(Color(rng.randf(), rng.randf(), rng.randf(), (i + 0.5) / count))
		for uv in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			st.set_uv(uv)
			st.add_vertex(Vector3(uv.x, uv.y, 0))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/%s.gdshader" % shader)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-60, -60, -60), Vector3(120, 120, 120))
	mi.visible = false
	add_child(mi)
	return mi


## Trả true khi ánh sáng cần tính lại. `flow` = giây trôi qua trong game (0 khi dừng giờ).
## covers = [(x, z, bán kính)] các tán dù; roof_at, roof = mái bạt xe bánh mì (xem cover.gdshaderinc).
func step(id: String, delta: float, flow: float, center: Vector3, covers: PackedVector3Array, roof_at: Vector4, roof: Vector4, street: Node3D) -> bool:
	var goal: Array = LOOKS.get(id, LOOKS.sunny)
	var changed := now != goal
	if now.is_empty():
		now = goal.duplicate()
	elif changed:
		var left := 0.0
		for i in goal.size():
			now[i] = lerp(now[i], goal[i], minf(1.0, delta * 3.0 / BLEND))
			left = maxf(left, absf(now[i] - goal[i]) if goal[i] is float else 0.0)
		if left < 0.004:
			now = goal.duplicate()
	var fall: float = now[5]
	var was := wet
	wet = move_toward(wet, 1.0 if fall > 0.2 and now[8] < 0.5 else 0.0, flow / (6.0 if fall > 0.2 else 30.0))
	if (wet > 0.0) != (was > 0.0):
		street.set_wet(_water if wet > 0.0 else null)
	_water.set_shader_parameter("wet", wet)
	var cold: float = now[8]
	_rain.visible = fall > 0.01
	_rings.visible = fall > 0.01 and cold < 0.5
	_leaves.visible = now[7] > 0.01
	var many := covers.duplicate()
	many.resize(8)
	for part in [[_rain, 9.0, fall], [_rings, 9.0, fall], [_leaves, 0.7 + 6.5 * now[6], now[7]]]:
		if not part[0].visible:
			continue
		var m := _mat(part[0])
		part[0].set_meta("phase", fmod(float(part[0].get_meta("phase", 0.0)) + flow * float(part[1]), 8000.0))
		m.set_shader_parameter("phase", part[0].get_meta("phase"))
		m.set_shader_parameter("amount", part[2])
		m.set_shader_parameter("center", center)
	for m in [_mat(_rain), _mat(_rings), _water]:
		m.set_shader_parameter("covers", many)
		m.set_shader_parameter("cover_count", mini(covers.size(), 8))
		m.set_shader_parameter("roof_at", roof_at)
		m.set_shader_parameter("roof", roof)
	_mat(_rain).set_shader_parameter("slant", 0.28 * now[6])
	_mat(_rain).set_shader_parameter("snow", cold)
	return changed


## Chồng thời tiết lên ánh sáng theo giờ (gọi ngay sau Daylight.apply).
func tint(sun: DirectionalLight3D, env: Environment) -> void:
	if now.is_empty():
		return
	sun.light_energy *= now[0]
	sun.light_color *= now[1]
	env.ambient_light_energy *= now[2]
	var lum := env.background_color.get_luminance()
	var sky: Color = now[3] * clampf(lum / 0.84, 0.0, 1.1)   # ban đêm trời vẫn tối
	env.background_color = env.background_color.lerp(Color(sky, 1.0), now[4])
