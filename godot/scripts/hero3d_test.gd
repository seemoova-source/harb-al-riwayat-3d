extends Node3D

var hero: Node3D
var ap: AnimationPlayer
var cam: Camera3D
var clip := "Walk"
var shots: Array = [0, 10, 20]
var outdir := "/tmp/shots3d"
var model := "res://assets/models/hero_none.glb"
var rt: Node

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--hero3d="):
			clip = a.substr(9)
		elif a.begins_with("--frames="):
			shots = []
			for p in a.substr(9).split(","):
				shots.append(int(p))
		elif a.begins_with("--model="):
			model = a.substr(8)
		elif a.begins_with("--out="):
			outdir = a.substr(6)
	_build()
	_run()

func _build() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.16, 0.17, 0.2)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.78, 0.85)
	e.ambient_light_energy = 1.1
	env.environment = e
	add_child(env)

	var dl := DirectionalLight3D.new()
	dl.rotation_degrees = Vector3(-45, 35, 0)
	dl.light_energy = 1.6
	add_child(dl)

	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 12)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.42, 0.38, 0.33)
	ground.material_override = gm
	add_child(ground)

	# source skeleton (animation library), hidden
	var src_scene: PackedScene = load("res://assets/models/ual/AnimationLibrary_Godot_Standard.gltf")
	var src_node: Node = src_scene.instantiate()
	add_child(src_node)
	src_node.position = Vector3(40, 0, 0)
	for m in _all_meshes(src_node):
		m.visible = false
	var src_skel := _find_skel(src_node)
	var src_ap := _find_ap(src_node)

	# character
	var ps: PackedScene = load(model)
	hero = ps.instantiate()
	add_child(hero)
	var tgt_skel := _find_skel(hero)
	ap = src_ap

	rt = load("res://scripts/retarget3d.gd").new()
	add_child(rt)
	rt.setup(src_skel, tgt_skel)

	cam = Camera3D.new()
	cam.position = Vector3(1.9, 1.6, 3.1)
	add_child(cam)
	cam.look_at(Vector3(0, 0.95, 0))

	if ap:
		var lib: AnimationLibrary = ap.get_animation_library("")
		var names: Array = lib.get_animation_list() if lib else []
		print("CLIPS ", names)
		var want := clip
		if not names.has(want) and names.has(want + "_Loop"):
			want = want + "_Loop"
		if names.has(want):
			var anim: Animation = lib.get_animation(want)
			anim.loop_mode = Animation.LOOP_LINEAR
			ap.play(want)
			print("PLAYING ", want, " len=", anim.length)
		else:
			print("MISSING CLIP ", clip)

func _all_meshes(n: Node) -> Array:
	var out: Array = []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out.append_array(_all_meshes(c))
	return out

func _find_skel(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var r := _find_skel(c)
		if r:
			return r
	return null

func _find_ap(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var r := _find_ap(c)
		if r:
			return r
	return null

func _shot(i: int) -> void:
	if rt and rt.src and rt.tgt:
		var si: int = rt.src.find_bone("DEF-hand.L")
		var ti: int = rt.tgt.find_bone("LeftHand")
		var si2: int = rt.src.find_bone("DEF-upper_arm.L")
		var ti2: int = rt.tgt.find_bone("LeftArm")
		print("DBG srcHand=", rt.src.get_bone_global_pose(si).origin, " tgtHand=", rt.tgt.get_bone_global_pose(ti).origin,
			" srcArmBasis=", rt.src.get_bone_global_pose(si2).basis.get_euler(), " tgtArmBasis=", rt.tgt.get_bone_global_pose(ti2).basis.get_euler())
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(outdir)
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s_%02d.png" % [outdir, clip, i])
	print("SHOT3D ", clip, " ", i)

func _run() -> void:
	await get_tree().create_timer(0.8).timeout
	var i := 0
	for f in shots:
		if ap:
			ap.seek(float(f) / 30.0, true)
			ap.pause()
		await get_tree().create_timer(0.2).timeout
		await _shot(i)
		i += 1
	get_tree().quit()
