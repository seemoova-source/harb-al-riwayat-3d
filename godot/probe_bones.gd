extends SceneTree

func _init() -> void:
	var scene: PackedScene = load("res://assets/models/hero_vroid.glb")
	var hero := scene.instantiate()
	get_root().add_child(hero)
	var skel: Skeleton3D = null
	var stack: Array = [hero]
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		if n is Skeleton3D:
			skel = n
			break
		for c in n.get_children():
			stack.append(c)
	if skel == null:
		print("NO SKEL")
		quit()
		return
	for bn in ["J_Bip_C_Hips","J_Bip_C_Spine","J_Bip_C_Chest","J_Bip_C_Neck","J_Bip_C_Head","J_Bip_L_Shoulder","J_Bip_L_UpperArm","J_Bip_L_LowerArm","J_Bip_L_Hand"]:
		var i := skel.find_bone(bn)
		if i >= 0:
			print("BONE ", bn, " rest=", skel.get_bone_global_rest(i).origin)
	var stack2: Array = [hero]
	while stack2.size() > 0:
		var n2: Node = stack2.pop_back()
		if n2 is MeshInstance3D and n2.mesh != null:
			var mi := n2 as MeshInstance3D
			for si in mi.mesh.get_surface_count():
				var mat = mi.mesh.surface_get_material(si)
				var nm := ""
				if mat != null:
					nm = mat.resource_name
				var ab: AABB = mi.mesh.get_aabb()
				print("SURF node=", mi.name, " si=", si, " mat=", nm, " aabb=", ab)
		for c2 in n2.get_children():
			stack2.append(c2)
	quit()
