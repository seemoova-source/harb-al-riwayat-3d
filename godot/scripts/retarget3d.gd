extends Node3D

# Runtime retargeter: reads the source (library) skeleton pose each frame and
# applies the equivalent pose to the target (character) skeleton, bone by bone.

var src: Skeleton3D
var tgt: Skeleton3D
var items: Array = []      # [{s:int, t:int, srest:Transform3D, trest:Transform3D, parent:int, rest_local:Transform3D}]
var hip_index := -1
var hip_bone := -1
var use_mirror := true
var hip_scale := 1.0
var active := false
const MIRROR := Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1))

const MAP := {
	"DEF-hips": "Hips",
	"DEF-spine.001": "Spine",
	"DEF-spine.002": "Spine1",
	"DEF-spine.003": "Spine2",
	"DEF-neck": "Neck",
	"DEF-head": "Head",
	"DEF-shoulder.L": "LeftShoulder",
	"DEF-upper_arm.L": "LeftArm",
	"DEF-forearm.L": "LeftForeArm",
	"DEF-hand.L": "LeftHand",
	"DEF-shoulder.R": "RightShoulder",
	"DEF-upper_arm.R": "RightArm",
	"DEF-forearm.R": "RightForeArm",
	"DEF-hand.R": "RightHand",
	"DEF-thigh.L": "LeftUpLeg",
	"DEF-shin.L": "LeftLeg",
	"DEF-foot.L": "LeftFoot",
	"DEF-toe.L": "LeftToeBase",
	"DEF-thigh.R": "RightUpLeg",
	"DEF-shin.R": "RightLeg",
	"DEF-foot.R": "RightFoot",
	"DEF-toe.R": "RightToeBase",
	"DEF-f_index.01.L": "LeftHandIndex1",
	"DEF-f_index.02.L": "LeftHandIndex2",
	"DEF-f_index.03.L": "LeftHandIndex3",
	"DEF-f_middle.01.L": "LeftHandMiddle1",
	"DEF-f_middle.02.L": "LeftHandMiddle2",
	"DEF-f_middle.03.L": "LeftHandMiddle3",
	"DEF-f_ring.01.L": "LeftHandRing1",
	"DEF-f_ring.02.L": "LeftHandRing2",
	"DEF-f_ring.03.L": "LeftHandRing3",
	"DEF-f_pinky.01.L": "LeftHandPinky1",
	"DEF-f_pinky.02.L": "LeftHandPinky2",
	"DEF-f_pinky.03.L": "LeftHandPinky3",
	"DEF-thumb.01.L": "LeftHandThumb1",
	"DEF-thumb.02.L": "LeftHandThumb2",
	"DEF-thumb.03.L": "LeftHandThumb3",
	"DEF-f_index.01.R": "RightHandIndex1",
	"DEF-f_index.02.R": "RightHandIndex2",
	"DEF-f_index.03.R": "RightHandIndex3",
	"DEF-f_middle.01.R": "RightHandMiddle1",
	"DEF-f_middle.02.R": "RightHandMiddle2",
	"DEF-f_middle.03.R": "RightHandMiddle3",
	"DEF-f_ring.01.R": "RightHandRing1",
	"DEF-f_ring.02.R": "RightHandRing2",
	"DEF-f_ring.03.R": "RightHandRing3",
	"DEF-f_pinky.01.R": "RightHandPinky1",
	"DEF-f_pinky.02.R": "RightHandPinky2",
	"DEF-f_pinky.03.R": "RightHandPinky3",
	"DEF-thumb.01.R": "RightHandThumb1",
	"DEF-thumb.02.R": "RightHandThumb2",
	"DEF-thumb.03.R": "RightHandThumb3",
}


const MAP_UE := {
	"DEF-hips": "pelvis",
	"DEF-spine.001": "spine_01",
	"DEF-spine.002": "spine_02",
	"DEF-spine.003": "spine_03",
	"DEF-neck": "neck_01",
	"DEF-head": "Head",
	"DEF-shoulder.L": "clavicle_l",
	"DEF-upper_arm.L": "upperarm_l",
	"DEF-forearm.L": "lowerarm_l",
	"DEF-hand.L": "hand_l",
	"DEF-shoulder.R": "clavicle_r",
	"DEF-upper_arm.R": "upperarm_r",
	"DEF-forearm.R": "lowerarm_r",
	"DEF-hand.R": "hand_r",
	"DEF-thigh.L": "thigh_l",
	"DEF-shin.L": "calf_l",
	"DEF-foot.L": "foot_l",
	"DEF-thigh.R": "thigh_r",
	"DEF-shin.R": "calf_r",
	"DEF-foot.R": "foot_r",
}

var map: Dictionary = MAP

func _tfind(name: String) -> int:
	# Mixamo skeletons prefix every bone with "mixamorig:"; accept both forms
	var i := tgt.find_bone(name)
	if i >= 0:
		return i
	for pre in ["mixamorig:", "mixamorig_", "mixamorig"]:
		i = tgt.find_bone(pre + name)
		if i >= 0:
			return i
	for b in tgt.get_bone_count():
		var bn := tgt.get_bone_name(b)
		var tail := bn.substr(bn.rfind(":") + 1)
		tail = tail.substr(tail.rfind("_") + 1)
		if tail == name:
			return b
	return -1

func setup(s: Skeleton3D, t: Skeleton3D) -> void:
	src = s
	tgt = t
	map = MAP_UE if t.find_bone("pelvis") >= 0 else MAP
	use_mirror = (map == MAP)
	items.clear()
	hip_index = -1
	for k in map.keys():
		var si := src.find_bone(String(k))
		var ti := _tfind(String(map[k]))
		if si < 0 or ti < 0:
			continue
		var srest := src.get_bone_global_rest(si)
		var trest := tgt.get_bone_global_rest(ti)
		var parent_t := tgt.get_bone_parent(ti)
		var rest_local := tgt.get_bone_rest(ti)
		items.append({"s": si, "t": ti, "srest": srest, "trest": trest, "parent": parent_t, "rest_local": rest_local})
	# sort so parents come before children (by depth)
	items.sort_custom(func(a, b): return _depth(a["t"]) < _depth(b["t"]))
	var hip_si := src.find_bone("DEF-hips")
	var hip_ti := _tfind(String(map.get("DEF-hips", "Hips")))
	if hip_si >= 0 and hip_ti >= 0:
		var sh: float = src.get_bone_global_rest(hip_si).origin.y
		var th: float = tgt.get_bone_global_rest(hip_ti).origin.y
		if absf(sh) > 0.001:
			hip_scale = th / sh
	hip_bone = hip_ti
	active = true
	print("RETARGET pairs=", items.size(), " hip_scale=", hip_scale, " rig=", "ue" if map == MAP_UE else "mixamo")

func _depth(b: int) -> int:
	var d := 0
	var p := tgt.get_bone_parent(b)
	while p >= 0:
		d += 1
		p = tgt.get_bone_parent(p)
	return d

func _process(_dt: float) -> void:
	if not active or src == null or tgt == null:
		return
	var computed := {}
	for it in items:
		var si: int = it["s"]
		var ti: int = it["t"]
		var parent: int = it["parent"]
		var pglobal: Transform3D
		if computed.has(parent):
			pglobal = computed[parent]
		else:
			pglobal = tgt.get_bone_global_rest(parent) if parent >= 0 else Transform3D.IDENTITY
		var base: Transform3D = pglobal * (it["rest_local"] as Transform3D)
		var spose := src.get_bone_global_pose(si)
		var srest: Transform3D = it["srest"]
		var delta := spose.basis * srest.basis.inverse()
		if use_mirror:
			delta = MIRROR * delta * MIRROR
		var want_basis: Basis = delta * (it["trest"] as Transform3D).basis
		var want_origin: Vector3 = base.origin
		if ti == hip_bone:
			var d := spose.origin - srest.origin
			want_origin += Vector3(-d.x if use_mirror else d.x, d.y, d.z) * hip_scale
		var want := Transform3D(want_basis.orthonormalized(), want_origin)
		computed[ti] = want
		var local: Transform3D = pglobal.affine_inverse() * want
		tgt.set_bone_pose_position(ti, local.origin)
		tgt.set_bone_pose_rotation(ti, local.basis.orthonormalized().get_rotation_quaternion())
