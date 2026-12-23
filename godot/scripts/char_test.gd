extends Node3D
## مقارنة: موديل CC0 من KayKit (Knight / Rogue_Hooded) بأنيميشن حقيقي جوه Godot.
## التشغيل: godot --path . res://CharTest.tscn -- --model=Knight

var ap: AnimationPlayer
var names: Array = []
var model := "Knight"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--model="):
			model = a.substr(8)
	_env()
	_load()
	_run()


func _env() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.14, 0.10, 0.20)
	sm.sky_horizon_color = Color(0.90, 0.55, 0.32)
	sm.ground_horizon_color = Color(0.45, 0.30, 0.20)
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.95
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 40, 0)
	sun.light_energy = 1.1
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.shadow_enabled = true
	add_child(sun)

	var cam := Camera3D.new()
	cam.position = Vector3(2.0, 1.55, 3.9)
	cam.rotation_degrees = Vector3(-5, 27, 0)
	cam.fov = 40.0
	cam.current = true
	add_child(cam)

	var ground = load("res://assets/models/ground.glb").instantiate()
	ground.position = Vector3(0, -0.05, 0)
	add_child(ground)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.42, 0.33, 0.22)
	gm.roughness = 1.0
	for n in ground.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		for i in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, gm)
	var house = load("res://assets/models/house.glb").instantiate()
	house.position = Vector3(-3.4, 0, -2.2)
	house.rotation_degrees = Vector3(0, 24, 0)
	add_child(house)


func _load() -> void:
	var path := "res://assets/models/%s.glb" % model
	if not ResourceLoader.exists(path):
		push_error("missing " + path)
		return
	var m = load(path).instantiate()
	add_child(m)
	for n in m.find_children("*", "AnimationPlayer", true, false):
		ap = n
		break
	if ap:
		for a in ap.get_animation_list():
			names.append(str(a))
		print("ANIM_COUNT ", model, " ", names.size())
		var interesting: Array = []
		for n in names:
			var low: String = str(n).to_lower()
			if low.begins_with("idle") or low.begins_with("walk") or low.contains("slice_diagonal") or low.begins_with("death"):
				interesting.append(n)
		print("ANIM_SAMPLE ", interesting)


func _seek(fragment: String, t: float) -> void:
	for n in names:
		if n.to_lower().contains(fragment.to_lower()):
			ap.play(n)
			ap.seek(t, true)
			ap.pause()
			print("PLAYING ", n)
			return
	print("MISSING ", fragment)


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("/tmp/shotscc0")
	img.save_png("/tmp/shotscc0/%s.png" % name)
	print("SHOT ", name)


func _run() -> void:
	await get_tree().create_timer(0.4).timeout
	_seek("Idle", 0.5)
	await _shot(model + "_idle")
	_seek("Walking", 0.3)
	await _shot(model + "_walk")
	_seek("Slice_Diagonal", 0.35)
	await _shot(model + "_attack")
	get_tree().quit()
