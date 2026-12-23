extends Node3D

# Anime hero on a real humanoid base mesh: flat toon materials, inverted-hull
# outline and a rim light. Three angles: front, side, back.

var cam: Camera3D
var t := 0.0
var shots := [
	Vector3(0.0, 1.05, 3.4),
	Vector3(3.4, 1.05, 0.0),
	Vector3(0.0, 1.05, -3.4),
]

func _toon(col: Color, rim: float = 0.45) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/toon.gdshader")
	m.set_shader_parameter("albedo", col)
	m.set_shader_parameter("rim_amount", rim * 0.5)
	m.set_shader_parameter("rim_color", Color(0.9, 0.18, 0.12))
	var ol := ShaderMaterial.new()
	ol.shader = load("res://shaders/outline.gdshader")
	ol.set_shader_parameter("width", 0.010)
	ol.set_shader_parameter("line_color", Color(0.02, 0.02, 0.03))
	m.next_pass = ol
	return m

func _colour_for(name: String) -> Color:
	var n := name.to_lower()
	if n.contains("skin") or n.contains("face"):
		return Color(0.94, 0.78, 0.68)
	if n.contains("hair"):
		return Color(0.11, 0.09, 0.13)
	if n.contains("eye"):
		return Color(0.86, 0.22, 0.20)
	if n.contains("cape") or n.contains("scarf") or n.contains("cloth"):
		return Color(0.40, 0.045, 0.075)
	if n.contains("steel") or n.contains("metal"):
		return Color(0.52, 0.55, 0.60)
	if n.contains("grip"):
		return Color(0.10, 0.08, 0.06)
	if n.contains("ranger") or n.contains("male") or n.contains("superhero"):
		return Color(0.13, 0.13, 0.16)
	return Color(0.30, 0.30, 0.34)


func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.10, 0.11, 0.14)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.58, 0.68)
	e.ambient_light_energy = 2.2
	e.glow_enabled = true
	env.environment = e
	add_child(env)

	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.96, 0.90)
	key.light_energy = 3.2
	key.rotation_degrees = Vector3(-30, 40, 0)
	add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.55, 0.70, 1.0)
	rim.light_energy = 2.6
	rim.rotation_degrees = Vector3(-14, 200, 0)
	add_child(rim)

	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 12)
	floor_mesh.mesh = pm
	floor_mesh.material_override = _toon(Color(0.13, 0.13, 0.16), 0.0)
	floor_mesh.position = Vector3(0, 0, 0)
	add_child(floor_mesh)

	var scene: PackedScene = load("res://assets/models/hero_quat.glb")
	var hero := scene.instantiate()
	add_child(hero)
	var ap := _find_ap(hero)
	if ap != null:
		var clips := ap.get_animation_list()
		print("CLIPS: ", clips)
		var pick := ""
		for n in clips:
			if String(n).to_lower().contains("idle"):
				pick = String(n)
				break
		if pick == "" and clips.size() > 0:
			pick = String(clips[0])
		if pick != "":
			ap.play(pick)
			print("PLAYING: ", pick)
	for mi in _meshes(hero):
		var m := mi as MeshInstance3D
		var mat_name := ""
		if m.mesh != null and m.mesh.get_surface_count() > 0:
			var sm = m.mesh.surface_get_material(0)
			if sm != null:
				mat_name = sm.resource_name
		if mat_name == "":
			mat_name = m.name
		m.material_override = _toon(_colour_for(mat_name))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	cam = Camera3D.new()
	cam.fov = 36.0
	cam.position = shots[0]
	add_child(cam)
	cam.look_at(Vector3(0, 0.95, 0))

func _find_ap(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var r := _find_ap(c)
		if r != null:
			return r
	return null

func _meshes(n: Node) -> Array:
	var out: Array = []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out.append_array(_meshes(c))
	return out

func _process(dt: float) -> void:
	t += dt
	var idx := 0
	if t >= 2.0:
		idx = 2
	elif t >= 1.0:
		idx = 1
	cam.position = cam.position.lerp(shots[idx], minf(1.0, dt * 9.0))
	cam.look_at(Vector3(0, 0.95, 0))
	if t >= 3.0:
		get_tree().quit()
