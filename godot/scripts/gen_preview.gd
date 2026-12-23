extends Node3D

var shots := [Vector3(0, 1.0, 3.2), Vector3(3.2, 1.0, 0), Vector3(0, 1.0, -3.2)]
var t := 0.0
var cam: Camera3D
var idx := 0

func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.10, 0.11, 0.14)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.62, 0.7)
	e.ambient_light_energy = 2.0
	env.environment = e
	add_child(env)
	var key := DirectionalLight3D.new()
	key.light_energy = 3.0
	key.rotation_degrees = Vector3(-28, 40, 0)
	add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.55, 0.7, 1.0)
	rim.light_energy = 2.4
	rim.rotation_degrees = Vector3(-10, 200, 0)
	add_child(rim)
	var m := load("res://assets/models/hero_gen.glb")
	if m == null:
		print("NO MODEL")
		return
	var n: Node3D = m.instantiate()
	add_child(n)
	# normalise height to 1.8m and sit on the floor
	var aabb := AABB()
	var first := true
	for mi in _meshes(n):
		var b: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).mesh.get_aabb()
		aabb = b if first else aabb.merge(b)
		first = false
	print("AABB ", aabb)
	var h := maxf(aabb.size.y, 0.001)
	n.scale = Vector3.ONE * (1.8 / h)
	var center := aabb.get_center() * (1.8 / h)
	n.position = Vector3(-center.x, -aabb.position.y * (1.8 / h), -center.z)
	for mi in _meshes(n):
		(mi as MeshInstance3D).material_override = _toon()
	cam = Camera3D.new()
	cam.fov = 33.0
	cam.position = shots[0]
	add_child(cam)
	cam.look_at(Vector3(0, 0.9, 0))

func _toon() -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/toon_tex.gdshader")
	sm.set_shader_parameter("tint", Color(0.85, 0.85, 0.9))
	sm.set_shader_parameter("rim_amount", 0.45)
	var ol := ShaderMaterial.new()
	ol.shader = load("res://shaders/outline.gdshader")
	ol.set_shader_parameter("width", 0.008)
	ol.set_shader_parameter("line_color", Color(0.03, 0.02, 0.03))
	sm.next_pass = ol
	return sm

func _meshes(n) -> Array:
	var out := []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out += _meshes(c)
	return out

func _process(dt: float) -> void:
	t += dt
	if t > 1.0:
		t = 0.0
		idx = (idx + 1) % 3
		cam.position = shots[idx]
		cam.look_at(Vector3(0, 0.9, 0))
