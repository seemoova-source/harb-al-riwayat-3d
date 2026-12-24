extends SceneTree

func _walk(n: Node, out: Array) -> void:
	out.append(n)
	for c in n.get_children():
		_walk(c, out)

func _init() -> void:
	for p in ["res://assets/models/Orc_Male.glb", "res://assets/models/KayKit_RogueHooded.glb", "res://assets/models/KayKit_Knight.glb", "res://assets/models/boss_guardian.glb"]:
		print("=== ", p)
		var scene: PackedScene = load(p)
		if scene == null:
			print("  LOAD FAIL")
			continue
		var inst := scene.instantiate()
		get_root().add_child(inst)
		var nodes: Array = []
		_walk(inst, nodes)
		for n in nodes:
			if n is Skeleton3D:
				var s := n as Skeleton3D
				var names: Array = []
				for i in min(6, s.get_bone_count()):
					names.append(s.get_bone_name(i))
				print("  SKEL bones=", s.get_bone_count(), " first=", names)
			if n is AnimationPlayer:
				var ap := n as AnimationPlayer
				var lib: AnimationLibrary = ap.get_animation_library("")
				var clips: Array = []
				if lib:
					clips = lib.get_animation_list()
				print("  AP clips=", clips.size(), " sample=", clips.slice(0, 8), " hasDeath=", clips.has("Death01"), " hasHit=", clips.has("Hit_Chest"))
			if n is MeshInstance3D and n.mesh != null:
				var mi := n as MeshInstance3D
				print("  MESH ", mi.name, " surfs=", mi.mesh.get_surface_count(), " aabb_h=", mi.mesh.get_aabb().size.y)
		inst.queue_free()
	quit()
