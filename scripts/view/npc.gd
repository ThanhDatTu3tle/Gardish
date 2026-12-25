extends Node3D
## NPC chibi có khung xương thật (Skeleton3D) và MỘT lưới bám xương: đầu to, thân ngắn, chân ngắn. Dáng: đứng, đi, ngồi, ăn.
## Tên xương: Pelvis, Spine, Neck, Head, Mouth, HipL/R, KneeL/R, ShoulderL/R, ElbowL/R. Khi có model GLB thật (Tripo rig),
## ánh xạ tên xương vào `bone` và giữ nguyên hàm pose() / step(). Một lưới + một vật liệu = 2 lần vẽ mỗi người (thân + viền).
## Quay mặt +z; gốc ở bàn chân. Cao ~1,15 m khi đứng, ngồi vừa ghế (mặt ngồi cao 0,36) và bàn (mặt bàn cao 0,6).

const Furniture := preload("res://scripts/view/furniture.gd")
const Kit := preload("res://scripts/view/mesh_kit.gd")
const People := preload("res://scripts/view/people.gd")

const LEG := 0.28            ## cao hông khi đứng (đùi 0,15 + cẳng 0,13)
const THIGH := 0.15
const SHIN := 0.13
const SEAT_PELVIS := 0.36 / SIZE + 0.05   ## cao hông khi ngồi (mặt ghế 0,36 m thật + nửa hông)
const SIT_BACK := 0.05       ## ngồi lùi về phía lưng ghế
const HEIGHT := 1.0
const SIZE := 1.15          ## phóng cả người so với số đo gốc ở trên (chốt 22/12): đứng cạnh bàn ghế cho cân

const SKIN := Color(0.98, 0.85, 0.72)
const SHOE := Color(0.35, 0.22, 0.18)
const PANTS := Color(0.32, 0.36, 0.5)

## [tên, xương cha, vị trí so với cha]
const BONES := [
	["Pelvis", "", Vector3(0, LEG, 0)],
	["Spine", "Pelvis", Vector3(0, 0.02, 0)],
	["Neck", "Spine", Vector3(0, 0.31, 0)],
	["Head", "Neck", Vector3(0, 0.1, 0)],
	["Mouth", "Head", Vector3(0, -0.07, 0.212)],
	["HipL", "Pelvis", Vector3(0.09, 0, 0)],
	["HipR", "Pelvis", Vector3(-0.09, 0, 0)],
	["KneeL", "HipL", Vector3(0, -THIGH, 0)],
	["KneeR", "HipR", Vector3(0, -THIGH, 0)],
	["ShoulderL", "Spine", Vector3(0.19, 0.25, 0)],
	["ShoulderR", "Spine", Vector3(-0.19, 0.25, 0)],
	["ElbowL", "ShoulderL", Vector3(0, -0.14, 0)],
	["ElbowR", "ShoulderR", Vector3(0, -0.14, 0)],
]

static var _meshes := {}     ## lưới dùng chung cho các NPC cùng màu áo, tóc, kiểu

var skel: Skeleton3D
var bone := {}               ## tên xương -> chỉ số

var phase := 0.0
var walk_blend := 0.0
var sit_blend := 0.0
var eat_time := 0.0
var wobble := 0.0
var reaching := false         ## hai tay với lên cao (căng mái, bung dù)
var carrying := false         ## đang bưng món: hai tay đưa ra trước
var talking := false          ## đang nói: đầu gật gù

## Nhân vật có model riêng (People.LIST); rỗng = người khối cơ bản dựng bằng _build_mesh.
var who := ""
var hip_y := LEG
var seat_y := SEAT_PELVIS
var arm_turn := {}           ## xương vai / khuỷu -> [xoay từ dáng chữ A về buông thẳng, độ dang tay]


## Người có model riêng. Trả về false nếu chưa có file đã phủ màu (khi đó gọi setup() dựng người khối cơ bản).
func setup_person(id: String) -> bool:
	var path := People.DIR + id
	if not People.LIST.has(id) or not ResourceLoader.exists(path + ".res") or not ResourceLoader.exists(path + ".png"):
		return false
	who = id
	var d: Dictionary = People.LIST[id]
	hip_y = d.hip
	seat_y = 0.36 / People.UNIT + float(d.r) * 0.85
	skel = Skeleton3D.new()
	skel.name = "Skeleton"
	skel.scale = Vector3.ONE * People.UNIT
	var at := {}
	for j in People.joints(id):
		var i := skel.add_bone(j[0])
		bone[j[0]] = i
		at[j[0]] = j[2]
		if j[1] != "":
			skel.set_bone_parent(i, bone[j[1]])
		skel.set_bone_rest(i, Transform3D(Basis.IDENTITY, j[2] - at.get(j[1], Vector3.ZERO)))
	skel.reset_bone_poses()
	add_child(skel)
	for s in [1.0, -1.0]:
		var q := Quaternion((People.ARM_DIR * Vector3(s, 1, 1)).normalized(), Vector3.DOWN)
		arm_turn["L" if s > 0.0 else "R"] = [q, float(d.spread) * s]
	var mi := MeshInstance3D.new()
	mi.name = "Body"
	mi.mesh = load(path + ".res")
	mi.skin = skel.create_skin_from_rest_transforms()
	skel.add_child(mi)
	mi.skeleton = NodePath("..")
	Furniture.dress_person(mi, id, load(path + ".png"))
	pose(0.0, false, false, false)
	return true


## kind: 0 tóc ngắn, 1 búi tóc, 2 nón lá, 3 mũ lưỡi trai.
func setup(shirt: Color, hair: Color, kind := 0) -> void:
	skel = Skeleton3D.new()
	skel.name = "Skeleton"
	skel.scale = Vector3.ONE * SIZE
	for b in BONES:
		var i := skel.add_bone(b[0])
		bone[b[0]] = i
		if b[1] != "":
			skel.set_bone_parent(i, bone[b[1]])
		skel.set_bone_rest(i, Transform3D(Basis.IDENTITY, b[2]))
	skel.reset_bone_poses()
	add_child(skel)
	var key := "%s|%s|%d" % [shirt.to_html(), hair.to_html(), kind]
	if not _meshes.has(key):
		_meshes[key] = _build_mesh(shirt, hair, kind)
	var mi := MeshInstance3D.new()
	mi.name = "Body"
	mi.mesh = _meshes[key]
	mi.skin = skel.create_skin_from_rest_transforms()
	skel.add_child(mi)
	mi.skeleton = NodePath("..")
	Furniture.dress(mi, Color.WHITE, HEIGHT * SIZE)
	pose(0.0, false, false, false)


## Gọi mỗi khung hình: dt (giây, đã nhân tốc độ game), đang đi, đang ngồi, đang ăn.
func step(dt: float, moving: bool, sitting: bool, eating: bool) -> void:
	if moving:
		phase += dt * 9.0
	walk_blend = move_toward(walk_blend, 1.0 if moving else 0.0, dt * 8.0)
	sit_blend = move_toward(sit_blend, 1.0 if sitting else 0.0, dt * 4.0)
	if eating:
		eat_time += dt
	wobble += dt
	pose(phase, moving, sitting, eating)


func pose(ph: float, _moving: bool, _sitting: bool, eating: bool) -> void:
	if skel == null:
		return
	var w := walk_blend
	var sb := sit_blend
	var bob := absf(sin(ph)) * 0.03 * w
	skel.set_bone_pose_position(bone["Pelvis"], Vector3(0, lerpf(hip_y + bob, seat_y, sb), -SIT_BACK * sb))
	_turn("Spine", Vector3(lerpf(0.1 * w, -0.05, sb), 0, 0))
	var nod := 1.0 if talking else 0.0
	_turn("Head", Vector3(sin(wobble * 1.3) * 0.03 + nod * (0.05 + 0.09 * sin(wobble * 11.0)), 0, sin(wobble * 0.9) * 0.05 + sin(ph) * 0.05 * w + nod * 0.07 * sin(wobble * 4.3)))
	var bite := 0.5 + 0.5 * sin(eat_time * 5.0)
	var biting := eating and sb > 0.9
	for s in 2:
		var side := "L" if s == 0 else "R"
		var dir := 1.0 if s == 0 else -1.0
		var swing := sin(ph) * dir
		_turn("Hip" + side, Vector3(lerpf(swing * 0.6 * w, -PI / 2.0, sb), 0, 0))
		_turn("Knee" + side, Vector3(lerpf(maxf(0.0, -swing) * 0.6 * w, PI / 2.0, sb), 0, 0))
		if biting and s == 1:
			_arm(side, Vector3(-1.3 - bite * 0.3, 0, -0.05), -1.7)
		elif reaching and sb < 0.1:
			_arm(side, Vector3(-2.5 + 0.15 * sin(wobble * 4.0), 0, 0.12 * dir), -0.35)
		elif carrying and sb < 0.1:
			_arm(side, Vector3(-0.55, 0, 0.10 * dir), -0.95)
		else:
			_arm(side, Vector3(lerpf(-swing * 0.7 * w, -0.9, sb), 0, 0.12 * dir), lerpf(-0.2 * w, -0.9, sb))
	if bone.has("Mouth"):
		skel.set_bone_pose_scale(bone["Mouth"], Vector3(1.0, 0.6 + bite * 1.2 if biting else 0.6, 1.0))


## Xoay tay theo góc tính từ tư thế buông thẳng. Model thật nghỉ ở dáng chữ A nên phải xoay bù trước.
func _arm(side: String, euler: Vector3, elbow: float) -> void:
	if not arm_turn.has(side):
		_turn("Shoulder" + side, euler)
		_turn("Elbow" + side, Vector3(elbow, 0, 0))
		return
	var q: Quaternion = arm_turn[side][0]
	var out := Quaternion(Vector3.BACK, float(arm_turn[side][1]) * (1.0 - 0.75 * clampf(-euler.x, 0.0, 1.0)))   # giơ ra trước thì khép tay lại
	skel.set_bone_pose_rotation(bone["Shoulder" + side], Quaternion.from_euler(Vector3(euler.x, 0, 0)) * out * q)
	skel.set_bone_pose_rotation(bone["Elbow" + side], q.inverse() * Quaternion.from_euler(Vector3(elbow, 0, 0)) * q)


func _turn(bone_name: String, euler: Vector3) -> void:
	skel.set_bone_pose_rotation(bone[bone_name], Quaternion.from_euler(euler))


# ---------- dựng lưới ----------

func _build_mesh(shirt: Color, hair: Color, kind: int) -> ArrayMesh:
	var k := Kit.new()
	for side in ["L", "R"]:
		_part(k, "Hip" + side, Kit.capsule(0.065, THIGH), Vector3(0, -THIGH / 2.0, 0), PANTS)
		_part(k, "Knee" + side, Kit.capsule(0.058, SHIN), Vector3(0, -SHIN / 2.0, 0), PANTS)
		_part(k, "Knee" + side, Kit.sphere(0.07, 10, 5), Vector3(0, -SHIN + 0.03, 0.035), SHOE, Vector3(0.95, 0.6, 1.4))
		_part(k, "Shoulder" + side, Kit.capsule(0.05, 0.14), Vector3(0, -0.07, 0), shirt)
		_part(k, "Elbow" + side, Kit.capsule(0.045, 0.12), Vector3(0, -0.06, 0), SKIN)
		_part(k, "Elbow" + side, Kit.sphere(0.055, 10, 5), Vector3(0, -0.13, 0), SKIN)
	_part(k, "Spine", Kit.capsule(0.17, 0.34, 16, 4), Vector3(0, 0.15, 0), shirt)
	_part(k, "Head", Kit.sphere(0.23, 24, 12), Vector3.ZERO, SKIN, Vector3(1.0, 0.94, 0.98))
	# --- mặt: không viền ---
	for s in [1.0, -1.0]:
		_part(k, "Head", Kit.sphere(0.032, 10, 5), Vector3(0.085 * s, 0.02, 0.2), Color(0.1, 0.08, 0.08), Vector3(0.9, 1.3, 0.6), 0.0)
		_part(k, "Head", Kit.sphere(0.01, 6, 3), Vector3(0.085 * s + 0.008, 0.04, 0.222), Color.WHITE, Vector3.ONE, 0.0)
		_part(k, "Head", Kit.sphere(0.04, 10, 5), Vector3(0.14 * s, -0.04, 0.17), Color(0.95, 0.55, 0.5), Vector3(1.0, 0.6, 0.4), 0.0)
	_part(k, "Mouth", Kit.sphere(0.022, 10, 5), Vector3.ZERO, Color(0.55, 0.2, 0.18), Vector3(1.0, 1.0, 0.5), 0.0)
	# --- tóc / nón ---
	match kind:
		1:  # búi tóc
			_part(k, "Head", Kit.sphere(0.245, 20, 10), Vector3(0, 0.05, -0.035), hair, Vector3(1.0, 0.9, 1.0))
			_part(k, "Head", Kit.sphere(0.09, 10, 5), Vector3(0, 0.27, -0.05), hair)
		2:  # nón lá
			_part(k, "Head", Kit.cone(0.0, 0.33, 0.19, 24), Vector3(0, 0.24, 0), Color(0.88, 0.78, 0.5))
		3:  # mũ lưỡi trai
			_part(k, "Head", Kit.sphere(0.245, 20, 10), Vector3(0, 0.07, -0.01), hair, Vector3(1.0, 0.61, 1.0))
			_part(k, "Head", Kit.cone(0.13, 0.14, 0.03), Vector3(0, 0.13, 0.2), hair, Vector3(1.0, 1.0, 0.9))
		_:  # tóc ngắn
			_part(k, "Head", Kit.sphere(0.245, 20, 10), Vector3(0, 0.05, -0.03), hair, Vector3(1.0, 0.85, 1.0))
	return k.build(true)


func _part(k: RefCounted, bone_name: String, mesh: PrimitiveMesh, pos: Vector3, color: Color, scale_by := Vector3.ONE, outline := 1.0) -> void:
	var i: int = bone[bone_name]
	k.add(mesh, skel.get_bone_global_rest(i) * Kit.at(pos, scale_by), color, outline, i)
