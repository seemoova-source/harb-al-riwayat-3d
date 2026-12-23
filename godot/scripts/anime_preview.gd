extends Node3D

# Anime hero design preview: slim silhouette, matte black armour, crimson coat,
# thin red glow lines, swept hair, feather wings. Three angles: front, side, back.

var cam: Camera3D
var t := 0.0
var shots := [
	Vector3(0.0, 1.00, 3.55),     # front
	Vector3(3.55, 1.00, 0.0),     # side
	Vector3(0.0, 1.00, -3.55),    # back
]

func _m(col: Color, rough := 0.55, metal := 0.25) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m

func _g(col: Color, e := 2.2) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = e
	m.roughness = 0.6
	return m

func _cap(parent: Node3D, r: float, h: float, pos: Vector3, mat: Material, rot := Vector3.ZERO, scale := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = r
	cm.height = h
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scale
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

func _ready() -> void:
	var black := _m(Color(0.045, 0.045, 0.055), 0.62, 0.15)
	var plate := _m(Color(0.075, 0.075, 0.09), 0.45, 0.35)
	var crimson := _m(Color(0.30, 0.03, 0.05), 0.75, 0.0)
	var skin := _m(Color(0.82, 0.66, 0.54), 0.75, 0.0)
	var hair := _m(Color(0.07, 0.05, 0.09), 0.6, 0.1)
	var red := _g(Color(1.0, 0.10, 0.07), 2.6)
	var red_dim := _g(Color(0.75, 0.06, 0.04), 1.2)
	var gold := _m(Color(0.72, 0.55, 0.24), 0.35, 0.8)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.055, 0.07)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.42, 0.45, 0.55)
	e.ambient_light_energy = 1.1
	e.glow_enabled = true
	env.environment = e
	add_child(env)

	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.95, 0.88)
	key.light_energy = 2.6
	key.rotation_degrees = Vector3(-32, 38, 0)
	add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.5, 0.62, 1.0)
	rim.light_energy = 2.4
	rim.rotation_degrees = Vector3(-16, 205, 0)
	add_child(rim)
	var fill := OmniLight3D.new()
	fill.light_color = Color(1.0, 0.6, 0.45)
	fill.light_energy = 1.8
	fill.omni_range = 5.0
	fill.position = Vector3(-1.3, 1.3, 1.5)
	add_child(fill)

	_box(self, Vector3(9, 0.05, 9), Vector3(0, -0.03, 0), _m(Color(0.07, 0.07, 0.085), 0.9, 0.1))

	var k := Node3D.new()
	add_child(k)

	# legs: long, tapered, armoured at the shin
	for side in [-1.0, 1.0]:
		var x: float = side * 0.115
		_cap(k, 0.085, 0.62, Vector3(x, 0.86, 0.0), black, Vector3.ZERO, Vector3(1.0, 1.0, 0.95))   # thigh
		_cap(k, 0.072, 0.60, Vector3(x, 0.34, 0.0), black, Vector3.ZERO, Vector3(0.95, 1.0, 0.95))  # shin
		_cap(k, 0.086, 0.34, Vector3(x, 0.36, 0.03), plate)                                          # greave
		_box(k, Vector3(0.03, 0.26, 0.02), Vector3(x, 0.38, 0.10), red_dim)                            # shin glow
		_sph(k, 0.075, Vector3(x, 0.63, 0.01), plate)                                                 # knee
		_box(k, Vector3(0.13, 0.10, 0.06), Vector3(x, 0.64, 0.07), plate, Vector3(-12, 0, 0))          # knee cap
		_box(k, Vector3(0.155, 0.11, 0.31), Vector3(x, 0.06, 0.06), black)                             # boot
	# hips
	_cap(k, 0.145, 0.30, Vector3(0, 1.06, 0.0), black, Vector3(0, 0, 90))
	_box(k, Vector3(0.34, 0.045, 0.24), Vector3(0, 1.13, 0.0), gold)

	# torso: narrow waist, broad chest
	_cap(k, 0.135, 0.34, Vector3(0, 1.27, 0.0), black, Vector3.ZERO, Vector3(1.05, 1.0, 0.78))
	_cap(k, 0.175, 0.40, Vector3(0, 1.50, 0.0), plate, Vector3.ZERO, Vector3(1.15, 1.0, 0.72))
	_box(k, Vector3(0.05, 0.20, 0.02), Vector3(0, 1.48, 0.145), red)
	_box(k, Vector3(0.24, 0.02, 0.02), Vector3(0, 1.60, 0.14), red_dim)

	# shoulders: layered plates, not spheres
	for side in [-1.0, 1.0]:
		var sx: float = side * 0.235
		_cap(k, 0.105, 0.22, Vector3(sx, 1.60, 0.0), plate, Vector3(0, 0, side * 74.0), Vector3(1.0, 1.0, 0.9))
		_box(k, Vector3(0.15, 0.045, 0.20), Vector3(side * 0.30, 1.53, 0.0), plate, Vector3(0, 0, side * -22.0))
		_box(k, Vector3(0.02, 0.03, 0.17), Vector3(side * 0.335, 1.50, 0.0), red_dim, Vector3(0, 0, side * -22.0))

	# arms
	for side in [-1.0, 1.0]:
		var ax: float = side * 0.255
		_cap(k, 0.062, 0.44, Vector3(ax, 1.34, 0.0), black, Vector3(0, 0, side * -7.0))
		_cap(k, 0.058, 0.42, Vector3(ax + side * 0.03, 0.96, 0.01), black, Vector3(0, 0, side * -5.0))
		_cap(k, 0.070, 0.26, Vector3(ax + side * 0.035, 0.98, 0.02), plate)
		_box(k, Vector3(0.02, 0.16, 0.02), Vector3(ax + side * 0.035, 0.99, 0.075), red_dim)
		_sph(k, 0.068, Vector3(ax + side * 0.04, 0.71, 0.02), black, Vector3(1.0, 1.15, 0.95))

	# neck and head (anime: slightly larger head, pointed chin)
	_cap(k, 0.045, 0.10, Vector3(0, 1.73, 0.0), skin)
	var head := Node3D.new()
	head.position = Vector3(0, 1.86, 0.0)
	k.add_child(head)
	_sph(head, 0.115, Vector3.ZERO, skin, Vector3(0.92, 1.10, 0.95))
	# anime eyes: dark almond shapes with a hot red iris
	for side in [-1.0, 1.0]:
		_box(head, Vector3(0.048, 0.028, 0.012), Vector3(side * 0.042, 0.012, 0.106), _m(Color(0.06, 0.05, 0.08), 0.4, 0.0), Vector3(0, 0, side * 6.0))
		_box(head, Vector3(0.022, 0.020, 0.010), Vector3(side * 0.042, 0.010, 0.112), red)
	_box(head, Vector3(0.05, 0.008, 0.010), Vector3(0, -0.045, 0.108), _m(Color(0.35, 0.20, 0.20), 0.8, 0.0))
	# hair: swept back spikes
	_sph(head, 0.128, Vector3(0, 0.045, -0.020), hair, Vector3(1.02, 1.02, 1.05))
	_box(head, Vector3(0.20, 0.055, 0.10), Vector3(0, 0.085, 0.055), hair, Vector3(14, 0, 0))
	for i in 5:
		var ang := -26.0 + float(i) * 13.0
		_cap(head, 0.030, 0.24, Vector3(float(i - 2) * 0.048, 0.10, -0.10), hair, Vector3(42, ang, 0), Vector3(1.0, 1.0, 0.65))
	# high collar
	_cap(k, 0.105, 0.16, Vector3(0, 1.74, -0.03), crimson, Vector3(0, 0, 0), Vector3(1.15, 1.0, 0.55))

	# long crimson coat tails
	_box(k, Vector3(0.30, 0.72, 0.035), Vector3(0, 1.10, -0.13), crimson, Vector3(4, 0, 0))
	for i in 3:
		var cx := -0.11 + float(i) * 0.11
		_box(k, Vector3(0.09, 0.42, 0.03), Vector3(cx, 0.66, -0.19), crimson, Vector3(9, 0, float(i) * 5.0 - 5.0))
	# front coat panels
	for side in [-1.0, 1.0]:
		_box(k, Vector3(0.11, 0.55, 0.03), Vector3(side * 0.10, 1.02, 0.10), crimson, Vector3(-3, 0, side * 4.0))

	# katana across the back
	_box(k, Vector3(0.03, 0.98, 0.02), Vector3(0.14, 1.30, -0.16), _m(Color(0.12, 0.12, 0.14), 0.3, 0.9), Vector3(0, 0, 26))
	_box(k, Vector3(0.045, 0.16, 0.045), Vector3(0.24, 0.88, -0.13), gold, Vector3(0, 0, 26))

	# wings: layered feather blades, swept back and up
	for side in [-1.0, 1.0]:
		var root := Node3D.new()
		root.position = Vector3(side * 0.10, 1.55, -0.12)
		root.rotation_degrees = Vector3(-6, side * 34.0, 0)
		k.add_child(root)
		for i in 8:
			var ln: float = 1.15 - float(i) * 0.075
			var wd: float = 0.16 - float(i) * 0.008
			var wing := Node3D.new()
			wing.rotation_degrees = Vector3(0, 0, side * (-34.0 + float(i) * 13.0))
			root.add_child(wing)
			var feather := _box(wing, Vector3(wd, ln, 0.028), Vector3(side * ln * 0.44, ln * 0.42, -0.035 * float(i)), plate, Vector3(0, 0, side * -16.0))
			feather.scale = Vector3(1.0, 1.0, 1.0)
			_box(wing, Vector3(wd * 0.30, ln * 0.62, 0.032), Vector3(side * ln * 0.44 + side * 0.045, ln * 0.42, -0.035 * float(i)), red_dim, Vector3(0, 0, side * -16.0))

	cam = Camera3D.new()
	cam.fov = 36.0
	cam.position = shots[0]
	add_child(cam)
	cam.look_at(Vector3(0, 0.98, 0))

func _process(dt: float) -> void:
	t += dt
	var idx := 0
	if t >= 2.0:
		idx = 2
	elif t >= 1.0:
		idx = 1
	cam.position = cam.position.lerp(shots[idx], minf(1.0, dt * 9.0))
	cam.look_at(Vector3(0, 0.98, 0))
	if t >= 3.0:
		get_tree().quit()
