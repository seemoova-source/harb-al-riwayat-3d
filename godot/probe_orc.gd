extends SceneTree

func _init() -> void:
	var scene: PackedScene = load("res://assets/models/Orc_Male.glb")
	var inst := scene.instantiate()
	get_root().add_child(inst)
	var stack: Array = [inst]
	var skel: Skeleton3D = null
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		if n is Skeleton3D:
			skel = n
			break
		for c in n.get_children():
			stack.append(c)
	if skel == null:
		print("NO SKEL"); quit(); return
	print("skel parent=", skel.get_parent().name, " scale=", skel.get_parent().scale)
	for i in skel.get_bone_count():
		var nm := skel.get_bone_name(i)
		if nm.find("pelvis") >= 0 or nm.find("spine") >= 0 or nm.find("upperarm") >= 0 or nm == "root":
			print(nm, " rest=", skel.get_bone_global_rest(i).origin)
	quit()
