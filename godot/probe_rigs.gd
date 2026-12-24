extends SceneTree

func _find(n: Node, cls: String) -> Node:
	if n.is_class(cls):
		return n
	for c in n.get_children():
		var f := _find(c, cls)
		if f != null:
			return f
	return null

func _init() -> void:
	for p in ["res://assets/models/vanguard.glb", "res://assets/models/ual/AnimationLibrary_Godot_Standard.gltf"]:
		var sc: PackedScene = load(p)
		if sc == null:
			print(p, " LOAD FAIL")
			continue
		var inst := sc.instantiate()
		get_root().add_child(inst)
		var s := _find(inst, "Skeleton3D") as Skeleton3D
		if s == null:
			print(p, " NO SKEL")
			continue
		var names: Array = []
		for i in min(10, s.get_bone_count()):
			names.append(s.get_bone_name(i))
		print(p, " bones=", s.get_bone_count(), " ", names)
		inst.queue_free()
	quit()
