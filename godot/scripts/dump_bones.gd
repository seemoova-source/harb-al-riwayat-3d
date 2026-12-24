extends SceneTree

func _initialize() -> void:
	var ps: PackedScene = load("res://assets/models/anime_hero.glb")
	var n: Node = ps.instantiate()
	get_root().add_child(n)
	var sk: Skeleton3D = null
	var stack := [n]
	while stack.size() > 0:
		var c = stack.pop_back()
		if c is Skeleton3D:
			sk = c
			break
		for ch in c.get_children():
			stack.append(ch)
	if sk == null:
		print("NO SKEL")
		quit()
		return
	sk.force_update_all_bone_transforms()
	var want := ["Hips","Spine","Spine1","Spine2","Neck","Head","LeftShoulder","LeftArm","LeftForeArm","LeftHand","RightArm","RightForeArm","RightHand","LeftUpLeg","LeftLeg","LeftFoot","LeftToeBase","RightUpLeg","RightLeg","RightFoot","RightToeBase"]
	for nm in want:
		var i := sk.find_bone(nm)
		if i < 0:
			print(nm, " MISSING")
			continue
		var p := sk.get_bone_global_pose(i).origin
		print("%s %.3f %.3f %.3f parent=%s" % [nm, p.x, p.y, p.z, sk.get_bone_name(sk.get_bone_parent(i))])
	quit()
