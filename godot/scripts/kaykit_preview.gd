extends Node3D

# Judge the KayKit Adventurers characters (CC0): Knight and Hooded Rogue.
# They ship their own 76 animations, so this plays Idle and shows a full body
# and a head close-up, with cel shading + outline on top.

var cam: Camera3D
var t := 0.0
var shot := 0
var heads: Array = []

const MODELS := ["res://assets/models/KayKit_RogueHooded.glb", "res://assets/models/KayKit_Knight.glb"]

func _meshes(n: Node) -> Array:
	var out: Array = []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out.append_array(_meshes(c))
	return out

func _find_skel(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var s := _find_skel(c)
		if s != null:
			return s
	return null

func _toon_tex(tex: Texture2D, rim := 0.25) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/toon_tex.gdshader")
	if tex != null:
		m.set_shader_parameter("tex", tex)
	m.set_shader_parameter("tint", Color(1, 1, 1))
	m.set_shader_parameter("rim_amount", rim)
	m.set_shader_parameter("rim_color", Color(0.95, 0.28, 0.18))
	m.set_shader_parameter("glow", 0.0)
	var ol := ShaderMaterial.new()
	ol.shader = load("res://shaders/outline.gdshader")
	ol.set_shader_parameter("width", 0.006)
	ol.set_shader_parameter("line_color", Color(0.05, 0.04, 0.06))
	m.next_pass = ol
	return m

func _spawn(path: String, x: float) -> void:
	var scene: PackedScene = load(path)
	var c: Node3D = scene.instantiate()
	add_child(c)
	c.position = Vector3(x, 0, 0)
	c.rotation_degrees = Vector3(0, 180, 0)
	var aabb := AABB()
	var first := true
	for mi in _meshes(c):
		var mm := mi as MeshInstance3D
		if mm.mesh == null:
			continue
		var b: AABB = mm.global_transform * mm.mesh.get_aabb()
		aabb = b if first else aabb.merge(b)
		first = false
	print("AABB ", path, " ", aabb)
	if aabb.size.y > 0.01:
		c.scale = Vector3.ONE * (1.80 / aabb.size.y)
	var skel := _find_skel(c)
	if skel != null:
		var hi := skel.find_bone("head")
		if hi >= 0:
			heads.append(skel.global_transform * skel.get_bone_global_pose(hi).origin)
	var ap := c.find_child("AnimationPlayer", true, false)
	if ap != null:
		var clips: PackedStringArray = ap.get_animation_list()
		print("CLIPS ", path, " ", clips.size())
		for want in ["Idle", "Unarmed_Idle", "2H_Melee_Idle"]:
			if ap.has_animation(want):
				ap.play(want)
				print("PLAY ", want)
				break
	for mi in _meshes(c):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for si in m.mesh.get_surface_count():
			var sm = m.mesh.surface_get_material(si)
			var tex: Texture2D = null
			if sm is BaseMaterial3D:
				tex = sm.albedo_texture
			m.set_surface_override_material(si, _toon_tex(tex))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.10, 0.11, 0.14)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.64, 0.74)
	e.ambient_light_energy = 0.7
	env.environment = e
	add_child(env)
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.96, 0.90)
	key.light_energy = 1.4
	key.rotation_degrees = Vector3(-26, 34, 0)
	add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.60, 0.74, 1.0)
	rim.light_energy = 1.6
	rim.rotation_degrees = Vector3(-10, 200, 0)
	add_child(rim)
	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(16, 16)
	floor_mesh.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.12, 0.12, 0.15)
	floor_mesh.material_override = fm
	add_child(floor_mesh)

	_spawn(MODELS[0], -0.75)
	_spawn(MODELS[1], 0.75)

	cam = Camera3D.new()
	cam.fov = 30.0
	add_child(cam)

func _process(dt: float) -> void:
	t += dt
	if shot == 0:
		cam.position = Vector3(0.0, 1.05, -4.2)
		cam.look_at(Vector3(0, 1.02, 0))
	else:
		var h := Vector3(-0.75, 1.60, 0)
		if heads.size() > 0:
			h = heads[0]
		cam.position = h + Vector3(0.02, 0.04, -1.15)
		cam.look_at(h + Vector3(0, -0.03, 0))
	if t > 1.2 and shot == 0:
		shot = 1
