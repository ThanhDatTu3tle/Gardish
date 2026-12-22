extends RefCounted
## Dàn nhân vật có model riêng. Số đo theo đơn vị nặn (1 đơn vị = UNIT mét), lấy từ tools/concept/<id>.gdshader.
## tools/concept/nuong.gd đọc bảng này để phủ màu + gắn xương, ghi ra assets/characters/<id>.res và .png; npc.gd đọc để tạo dáng.
## neck: chân cổ (cao); sh: vai trái (x, y); arm: vai tới giữa bàn tay; hip: khớp hông (cao); leg: hông lệch tâm;
## r: bán kính đùi (ngồi cao bao nhiêu); ra: bán kính tay áo; spread: tay buông xa thân (radian).

const UNIT := 0.53 * 1.15
const DIR := "res://assets/characters/"
const ARM_DIR := Vector3(0.7, -0.7139, 0.02)

const LIST := {
	"chu_tu": {"glb": "npc-chu-tu", "neck": 1.03, "sh": Vector2(0.285, 0.945), "arm": 0.475, "hip": 0.43, "leg": 0.18, "r": 0.135, "ra": 0.11, "spread": 0.50},
	"ba_sau": {"glb": "npc-ba-sau", "neck": 0.79, "sh": Vector2(0.215, 0.71), "arm": 0.38, "hip": 0.33, "leg": 0.145, "r": 0.115, "ra": 0.105, "spread": 0.55},
	"teo": {"glb": "npc-teo", "neck": 1.25, "sh": Vector2(0.185, 1.145), "arm": 0.57, "hip": 0.66, "leg": 0.12, "r": 0.11, "ra": 0.10, "spread": 0.30},
	"chi_hanh": {"glb": "npc-chi-hanh", "neck": 1.14, "sh": Vector2(0.19, 1.005), "arm": 0.46, "hip": 0.60, "leg": 0.14, "r": 0.125, "ra": 0.09, "spread": 0.42},
	"be_na": {"glb": "npc-be-na", "neck": 0.67, "sh": Vector2(0.15, 0.60), "arm": 0.28, "hip": 0.31, "leg": 0.115, "r": 0.10, "ra": 0.09, "spread": 0.55},
	"anh_bay": {"glb": "npc-anh-bay", "neck": 1.24, "sh": Vector2(0.395, 1.075), "arm": 0.56, "hip": 0.49, "leg": 0.14, "r": 0.12, "ra": 0.14, "spread": 0.42},
	"thim_ba": {"glb": "npc-thim-ba", "neck": 0.99, "sh": Vector2(0.265, 0.885), "arm": 0.46, "hip": 0.40, "leg": 0.165, "r": 0.13, "ra": 0.105, "spread": 0.55},
	"main_nam": {"glb": "main-Nam", "neck": 1.11, "sh": Vector2(0.205, 0.96), "arm": 0.465, "hip": 0.46, "leg": 0.14, "r": 0.115, "ra": 0.10, "spread": 0.42},
	"main_nu": {"glb": "main-Nu", "neck": 1.11, "sh": Vector2(0.185, 0.96), "arm": 0.465, "hip": 0.46, "leg": 0.14, "r": 0.115, "ra": 0.10, "spread": 0.45, "loose_hair": true},
}

const GUESTS := ["chu_tu", "ba_sau", "teo", "chi_hanh", "be_na", "anh_bay", "thim_ba"]


## Khớp (vị trí tuyệt đối lúc nghỉ), thứ tự này cũng là chỉ số xương trong lưới đã gắn xương: [tên, cha, vị trí].
static func joints(id: String) -> Array:
	var d: Dictionary = LIST[id]
	var out := [
		["Pelvis", "", Vector3(0, d.hip, 0)],
		["Spine", "Pelvis", Vector3(0, d.hip + 0.03, 0)],
		["Neck", "Spine", Vector3(0, d.neck, 0)],
		["Head", "Neck", Vector3(0, d.neck, 0)],
	]
	for side in ["L", "R"]:
		var s := 1.0 if side == "L" else -1.0
		var sh := Vector3(d.sh.x, d.sh.y, 0)
		var el: Vector3 = sh + ARM_DIR * float(d.arm) * 0.5
		out.append(["Hip" + side, "Pelvis", Vector3(d.leg * s, d.hip, 0)])
		out.append(["Knee" + side, "Hip" + side, Vector3(d.leg * s, d.hip * 0.52, 0)])
		out.append(["Shoulder" + side, "Spine", sh * Vector3(s, 1, 1)])
		out.append(["Elbow" + side, "Shoulder" + side, el * Vector3(s, 1, 1)])
	return out
