extends Node3D
# Screenshot harness for self-animated GLB characters (KayKit etc.)
# args: --kk=<res:// path> --clip=<Name> --out=<dir> --frames=0,15,30 --yaw=<deg> --zoom=<f>

var model := "res://assets/models/kaykit/Mage.glb"
var clip := "Idle"
var outdir := "/tmp/kk"
var shots: Array = [0]
var yaw := 25.0
var zoom := 2.1
var hide_meshes: Array = []
var show_meshes: Array = []
var hero: Node3D
var ap: AnimationPlayer
var cam: Camera3D
var tag := "kk"

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kk="):
			model = a.substr(5)
		elif a.begins_with("--clip="):
			clip = a.substr(7)
		elif a.begins_with("--out="):
			outdir = a.substr(6)
		elif a.begins_with("--frames="):
			shots = []
			for p in a.substr(9).split(","):
				shots.append(int(p))
		elif a.begins_with("--yaw="):
			yaw = float(a.substr(6))
		elif a.begins_with("--zoom="):
			zoom = float(a.substr(7))
		elif a.begins_with("--hide="):
			hide_meshes = a.substr(7).split(",")
		elif a.begins_with("--show="):
			show_meshes = a.substr(7).split(",")
		elif a.begins_with("--tag="):
			tag = a.substr(6)
	_build()
	_run()

func _build() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.20, 0.22, 0.26)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.85, 0.88, 0.95)
	e.ambient_light_energy = 1.0
	env.environment = e
	add_child(env)

	var dl := DirectionalLight3D.new()
	dl.rotation_degrees = Vector3(-40, 30, 0)
	dl.light_energy = 1.5
	add_child(dl)
	var dl2 := DirectionalLight3D.new()
	dl2.rotation_degrees = Vector3(-15, -140, 0)
	dl2.light_energy = 0.5
	add_child(dl2)

	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(20, 20)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.38, 0.34, 0.30)
	ground.material_override = gm
	add_child(ground)

	var ps: PackedScene = load(model)
	hero = ps.instantiate()
	add_child(hero)
	ap = _find_ap(hero)
	if ap == null:
		# GLTF import may nest the player; try scene root of the instantiated tree again
		ap = _find_ap(self)

	_apply_mesh_filters(hero)

	var aabb := _aabb(hero)
	var c: Vector3 = aabb.position + aabb.size * 0.5
	var h: float = max(aabb.size.y, 0.5)
	cam = Camera3D.new()
	cam.fov = 45.0
	var d: float = h * zoom
	cam.position = c + Vector3(sin(deg_to_rad(yaw)) * d, h * 0.10, cos(deg_to_rad(yaw)) * d)
	add_child(cam)
	cam.look_at(c)
	print("AABB ", aabb.position, " size ", aabb.size, " cam ", cam.position)

	if ap:
		var lib: AnimationLibrary = ap.get_animation_library("")
		var names: Array = lib.get_animation_list() if lib else []
		print("CLIPS(", names.size(), ") ", names)
		if names.has(clip):
			var anim: Animation = lib.get_animation(clip)
			ap.play(clip)
			print("PLAYING ", clip, " len=", anim.length)
		else:
			print("MISSING CLIP ", clip)

func _apply_mesh_filters(n: Node) -> void:
	var nm := ""
	if n is MeshInstance3D:
		nm = String(n.name)
		for h in hide_meshes:
			if h != "" and nm.to_lower().begins_with(h.to_lower()):
				n.visible = false
		if show_meshes.size() > 0 and not nm.begins_with("_"):
			var keep := false
			for s in show_meshes:
				if s != "" and nm.to_lower().begins_with(s.to_lower()):
					keep = true
			# only hide body meshes when explicitly asked via --hide
	for ch in n.get_children():
		_apply_mesh_filters(ch)

func _aabb(n: Node) -> AABB:
	var out := AABB()
	var first := true
	for m in _all_meshes(n):
		if not m.visible:
			continue
		var a: AABB = m.global_transform * m.get_aabb()
		if first:
			out = a
			first = false
		else:
			out = out.merge(a)
	return out

func _all_meshes(n: Node) -> Array:
	var out: Array = []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out.append_array(_all_meshes(c))
	return out

func _find_ap(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var r := _find_ap(c)
		if r:
			return r
	return null

func _shot(i: int) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(outdir)
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s_%s_%02d.png" % [outdir, tag, clip, i])
	print("SHOT ", tag, " ", clip, " ", i)

func _run() -> void:
	await get_tree().create_timer(0.8).timeout
	var i := 0
	for f in shots:
		if ap:
			ap.seek(float(f) / 30.0, true)
			ap.pause()
		await get_tree().create_timer(0.15).timeout
		await _shot(i)
		i += 1
	get_tree().quit()
