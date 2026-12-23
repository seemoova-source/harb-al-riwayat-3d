extends Node3D

# Design preview of the new anime knight: black armour, glowing red marks, wings.
# Built from primitives so the silhouette and palette can be judged before any
# rigging work. Renders three camera angles over three seconds.

var cam: Camera3D
var t := 0.0
var shots := [
	Vector3(0.0, 1.15, 3.35),
	Vector3(2.35, 1.15, 2.35),
	Vector3(3.35, 1.15, 0.0),
]

func _mat(col: Color, rough := 0.4, metal := 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m

func _glow(col: Color, energy := 3.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	m.roughness = 0.5
	return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi

func _cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi

func _sph(parent: Node3D, r: float, pos: Vector3, mat: Material, scale := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	mi.scale = scale
	parent.add_child(mi)
	return mi

func _ready() -> void:
	var black := _mat(Color(0.045, 0.045, 0.055), 0.32, 0.75)
	var plate := _mat(Color(0.09, 0.09, 0.11), 0.28, 0.85)
	var edge := _mat(Color(0.42, 0.44, 0.50), 0.22, 1.0)
	var cloth := _mat(Color(0.10, 0.02, 0.035), 0.85, 0.0)
	var red := _glow(Color(0.95, 0.09, 0.05), 2.6)
	var red_soft := _glow(Color(0.62, 0.05, 0.04), 0.85)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.035, 0.04, 0.055)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.30, 0.32, 0.42)
	e.ambient_light_energy = 1.05
	e.glow_enabled = true
	env.environment = e
	add_child(env)

	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.92, 0.82)
	key.light_energy = 3.4
	key.rotation_degrees = Vector3(-38, 42, 0)
	add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.45, 0.55, 1.0)
	rim.light_energy = 2.8
	rim.rotation_degrees = Vector3(-18, -145, 0)
	add_child(rim)
	var warm := OmniLight3D.new()
	warm.light_color = Color(1.0, 0.62, 0.42)
	warm.light_energy = 2.4
	warm.omni_range = 6.0
	warm.position = Vector3(-1.5, 1.2, 1.8)
	add_child(warm)
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.75, 0.85, 1.0)
	fill.light_energy = 1.4
	fill.omni_range = 6.0
	fill.position = Vector3(1.4, 1.5, -1.2)
	add_child(fill)

	_box(self, Vector3(8, 0.06, 8), Vector3(0, -0.03, 0), _mat(Color(0.055, 0.055, 0.07), 0.8, 0.15))

	var k := Node3D.new()
	add_child(k)

	for side in [-1.0, 1.0]:
		var x: float = side * 0.17
		_box(k, Vector3(0.19, 0.12, 0.34), Vector3(x, 0.07, 0.03), black)
		_box(k, Vector3(0.17, 0.06, 0.20), Vector3(x, 0.15, 0.10), plate)
		_cyl(k, 0.115, 0.085, 0.42, Vector3(x, 0.38, 0.0), plate)
		_box(k, Vector3(0.10, 0.20, 0.05), Vector3(x, 0.40, 0.11), edge)
		_sph(k, 0.105, Vector3(x, 0.60, 0.01), black)
		_box(k, Vector3(0.06, 0.05, 0.02), Vector3(x, 0.60, 0.10), red)
		_cyl(k, 0.125, 0.105, 0.34, Vector3(x, 0.78, 0.0), plate)
	_box(k, Vector3(0.42, 0.20, 0.26), Vector3(0, 1.00, 0.0), black)
	_box(k, Vector3(0.44, 0.05, 0.28), Vector3(0, 1.09, 0.0), edge)
	for side in [-1.0, 1.0]:
		_box(k, Vector3(0.16, 0.30, 0.05), Vector3(side * 0.17, 0.90, 0.13), plate, Vector3(0, 0, side * 6.0))

	_cyl(k, 0.21, 0.18, 0.20, Vector3(0, 1.16, 0.0), black)
	_box(k, Vector3(0.44, 0.36, 0.26), Vector3(0, 1.40, 0.0), plate)
	_box(k, Vector3(0.40, 0.05, 0.27), Vector3(0, 1.30, 0.0), edge)
	_box(k, Vector3(0.055, 0.16, 0.03), Vector3(0, 1.42, 0.135), red)
	_box(k, Vector3(0.26, 0.02, 0.02), Vector3(0, 1.56, 0.13), red_soft)
	_cyl(k, 0.10, 0.13, 0.12, Vector3(0, 1.60, 0.0), black)

	var head := Node3D.new()
	head.position = Vector3(0, 1.74, 0)
	k.add_child(head)
	_sph(head, 0.115, Vector3.ZERO, black, Vector3(0.95, 1.05, 1.0))
	_box(head, Vector3(0.17, 0.032, 0.03), Vector3(0, 0.015, 0.105), red)
	_box(head, Vector3(0.13, 0.16, 0.13), Vector3(0, -0.10, 0.02), plate)
	for side in [-1.0, 1.0]:
		_box(head, Vector3(0.035, 0.30, 0.045), Vector3(side * 0.10, 0.16, -0.02), plate, Vector3(-16, 0, side * 14.0))
		_box(head, Vector3(0.02, 0.10, 0.02), Vector3(side * 0.115, 0.10, 0.04), red_soft)

	for side in [-1.0, 1.0]:
		var sx: float = side * 0.30
		_sph(k, 0.14, Vector3(sx, 1.50, 0.0), plate, Vector3(1.15, 0.85, 1.0))
		_box(k, Vector3(0.06, 0.20, 0.22), Vector3(side * 0.40, 1.42, 0.0), black, Vector3(0, 0, side * -18.0))
		_box(k, Vector3(0.02, 0.16, 0.18), Vector3(side * 0.43, 1.42, 0.0), red_soft, Vector3(0, 0, side * -18.0))
		_cyl(k, 0.075, 0.065, 0.30, Vector3(side * 0.36, 1.24, 0.0), black, Vector3(0, 0, side * -8.0))
		_cyl(k, 0.085, 0.070, 0.28, Vector3(side * 0.40, 0.96, 0.02), plate, Vector3(0, 0, side * -6.0))
		_box(k, Vector3(0.03, 0.18, 0.03), Vector3(side * 0.44, 0.96, 0.06), red_soft)
		_sph(k, 0.065, Vector3(side * 0.42, 0.80, 0.02), black)

	_box(k, Vector3(0.52, 1.05, 0.04), Vector3(0, 1.10, -0.20), cloth, Vector3(6, 0, 0))
	for i in 4:
		var cx := -0.19 + float(i) * 0.13
		_box(k, Vector3(0.09, 0.34, 0.03), Vector3(cx, 0.50, -0.30), cloth, Vector3(10, 0, float(i) * 4.0 - 6.0))

	for side in [-1.0, 1.0]:
		var root := Node3D.new()
		root.position = Vector3(side * 0.12, 1.48, -0.14)
		root.rotation_degrees = Vector3(-14, side * 34.0, 0)
		k.add_child(root)
		for i in 6:
			var ang: float = -26.0 + float(i) * 21.0
			var ln: float = 1.05 - float(i) * 0.08
			var wing := Node3D.new()
			wing.position = Vector3(0, 0.02 * float(i), -0.02 * float(i))
			wing.rotation_degrees = Vector3(0, 0, side * ang)
			root.add_child(wing)
			_box(wing, Vector3(0.15, ln, 0.024), Vector3(side * ln * 0.45, ln * 0.42, 0), plate, Vector3(0, 0, side * -12.0))
			_box(wing, Vector3(0.018, ln * 0.7, 0.03), Vector3(side * ln * 0.45 + side * 0.07, ln * 0.42, 0), red_soft, Vector3(0, 0, side * -12.0))

	cam = Camera3D.new()
	cam.fov = 40.0
	cam.position = shots[0]
	add_child(cam)
	cam.look_at(Vector3(0, 1.05, 0))

func _process(dt: float) -> void:
	t += dt
	var idx := 0
	if t >= 2.0:
		idx = 2
	elif t >= 1.0:
		idx = 1
	cam.position = cam.position.lerp(shots[idx], minf(1.0, dt * 8.0))
	cam.look_at(Vector3(0, 1.05, 0))
	if t >= 3.0:
		get_tree().quit()
