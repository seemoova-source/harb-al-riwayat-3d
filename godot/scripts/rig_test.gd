extends Node3D
## مشهد تجربة: البطل المجسّم (hero_rigged.glb) بأنيميشن Idle/Walk/Attack
## في بيئة 3D أولية (أرضية + بيت + شجرة من Blender). بياخد لقطات تلقائية.

var ap: AnimationPlayer
var hero: Node3D
var names: Array = []


func _ready() -> void:
	_build_env()
	_load_hero()
	_run()


func _build_env() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.16, 0.10, 0.22)
	sm.sky_horizon_color = Color(0.95, 0.58, 0.32)
	sm.ground_horizon_color = Color(0.55, 0.36, 0.22)
	sm.ground_bottom_color = Color(0.12, 0.08, 0.10)
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.30
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.85
	env.fog_enabled = true
	env.fog_light_color = Color(0.55, 0.35, 0.28)
	env.fog_density = 0.035
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_energy = 0.95
	sun.light_color = Color(1.0, 0.95, 0.88)
	sun.shadow_enabled = true
	add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-18, -120, 0)
	fill.light_energy = 0.35
	fill.light_color = Color(0.62, 0.72, 1.0)
	add_child(fill)

	var cam := Camera3D.new()
	cam.position = Vector3(2.05, 1.62, 4.05)
	cam.rotation_degrees = Vector3(-5, 27, 0)
	cam.fov = 40.0
	cam.current = true
	add_child(cam)

	var ground = load("res://assets/models/ground.glb").instantiate()
	ground.position = Vector3(0, -0.05, 0)
	add_child(ground)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.46, 0.36, 0.24)
	gm.roughness = 1.0
	_tint(ground, gm)
	var house = load("res://assets/models/house.glb").instantiate()
	house.position = Vector3(-3.4, 0, -2.2)
	house.rotation_degrees = Vector3(0, 24, 0)
	add_child(house)
	var tree = load("res://assets/models/tree.glb").instantiate()
	tree.position = Vector3(3.1, 0, -1.6)
	tree.scale = Vector3(1.15, 1.15, 1.15)
	add_child(tree)


func _tint(root: Node, m: Material) -> void:
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		for i in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, m)


func _load_hero() -> void:
	hero = load("res://assets/models/hero_rigged.glb").instantiate()
	hero.position = Vector3(0, 0, 0.4)
	add_child(hero)
	for n in hero.find_children("*", "AnimationPlayer", true, false):
		ap = n
		break
	if ap == null:
		push_error("NO ANIMATION PLAYER")
		return
	for a in ap.get_animation_list():
		var an: Animation = ap.get_animation(str(a))
		names.append(str(a))
		print("ANIM ", a, " len=", an.length, " tracks=", an.get_track_count())
	print("ANIMS ", names)


func _play(fragment: String) -> void:
	if ap == null:
		return
	for n in names:
		if n.to_lower().contains(fragment):
			ap.play(n)
			print("PLAYING ", n)
			return
	print("MISSING ANIM ", fragment)


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("/tmp/shots3d")
	img.save_png("/tmp/shots3d/%s.png" % name)
	print("SHOT3D ", name, " ", img.get_width(), "x", img.get_height())


func _seek(fragment: String, t: float) -> void:
	if ap == null:
		return
	for n in names:
		if n.to_lower().contains(fragment):
			ap.play(n)
			ap.seek(t, true)
			ap.pause()
			return


func _run() -> void:
	await get_tree().create_timer(0.5).timeout
	_seek("walk", 0.0)
	await _shot("w0")
	_seek("walk", 0.2)
	await _shot("w1")
	_seek("walk", 0.4)
	await _shot("w2")
	_seek("walk", 0.6)
	await _shot("w3")
	_seek("attack", 0.2)
	await _shot("a1")
	_seek("attack", 0.45)
	await _shot("a2")
	_seek("idle", 0.4)
	await _shot("i1")
	get_tree().quit()
