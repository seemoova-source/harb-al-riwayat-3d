extends Node3D
# «الرجل الذي سرق صوته» — the man who stole his voice, the boss of
# «إثار والكتاب الذي غنّى». His body is a column of stacked sheets of music and
# his head is a gramophone horn turned on the player: a black mouth with a lit
# rim, no face at all. Everything is built in code; play() drives the clips.

const BODY_H := 2.75
const SHEET := Color(0.86, 0.84, 0.90)
const SHEET2 := Color(0.70, 0.68, 0.78)
const INK := Color(0.055, 0.045, 0.070)
const BRASS := Color(0.86, 0.66, 0.36)
const VOICE := Color(1.0, 0.72, 0.92)

var body: Node3D
var head: Node3D
var horn: Node3D
var sheets: Array[Node3D] = []
var arm_r: Node3D
var arm_l: Node3D
var t := 0.0
var hit_flash := 0.0
var attacking := false
var dead := false


func _ready() -> void:
	_build()


func _mat(col: Color, rough := 0.88) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m


func _glow(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	m.disable_fog = true
	return m


func _slab(size: Vector3, mat: Material, at := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = at
	mi.rotation_degrees = rot
	return mi


func _build() -> void:
	body = Node3D.new()
	add_child(body)

	# --- the body: a column of sheets of music, each one a little out of line ---
	var rng := RandomNumberGenerator.new()
	rng.seed = 8123
	var n := 16
	for i in n:
		var u := float(i) / float(n - 1)
		var w := 0.95 + sin(u * PI) * 0.55
		var sheet := _slab(Vector3(w, 0.16, w * 0.72), _mat(SHEET if i % 3 else SHEET2, 0.92),
			Vector3(rng.randf_range(-0.06, 0.06), 0.16 + i * 0.155, rng.randf_range(-0.06, 0.06)),
			Vector3(rng.randf_range(-4, 4), rng.randf_range(-9, 9), rng.randf_range(-5, 5)))
		body.add_child(sheet)
		sheets.append(sheet)
		# five staff lines on the front face of each sheet
		for li in 3:
			var ln := _slab(Vector3(w * 0.78, 0.014, 0.02), _mat(INK),
				Vector3(0, 0.04 - li * 0.026, -w * 0.365))
			sheet.add_child(ln)

	# --- the arms: thin ink lines with a pale hand at the end ---
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.72, BODY_H - 0.35, 0.0)
		arm.rotation_degrees = Vector3(0, 0, side * 14.0)
		body.add_child(arm)
		var upper := _slab(Vector3(0.12, 0.95, 0.12), _mat(INK), Vector3(0, -0.48, 0))
		arm.add_child(upper)
		var fore := _slab(Vector3(0.10, 0.80, 0.10), _mat(INK), Vector3(side * 0.05, -1.28, 0.03),
			Vector3(0, 0, side * -10.0))
		arm.add_child(fore)
		var hand := _slab(Vector3(0.26, 0.30, 0.06), _mat(SHEET), Vector3(side * 0.09, -1.76, 0.03),
			Vector3(0, 0, side * -10.0))
		arm.add_child(hand)
		if side > 0.0:
			arm_r = arm
		else:
			arm_l = arm

	# --- shoulders: a dark plate the horn mounts on ---
	var shoulder := MeshInstance3D.new()
	var shm := SphereMesh.new()
	shm.radius = 0.62
	shm.height = 0.42
	shm.radial_segments = 18
	shm.rings = 8
	shoulder.mesh = shm
	shoulder.material_override = _mat(INK)
	shoulder.position = Vector3(0, BODY_H - 0.08, 0)
	shoulder.scale = Vector3(1.15, 0.85, 0.95)
	body.add_child(shoulder)

	# --- the head: a gramophone horn, mouth open at the player ---
	head = Node3D.new()
	head.position = Vector3(0, BODY_H + 0.30, 0)
	head.rotation_degrees = Vector3(-42.0, 0.0, 16.0)
	body.add_child(head)
	horn = Node3D.new()
	head.add_child(horn)
	# the horn itself: wide at the front (-Z, toward the player), narrow at the neck
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.62
	cm.bottom_radius = 0.17
	cm.height = 0.85
	cm.radial_segments = 26
	cone.mesh = cm
	var brass := _mat(BRASS, 0.35)
	brass.metallic = 0.75
	brass.cull_mode = BaseMaterial3D.CULL_DISABLED
	cone.material_override = brass
	cone.rotation_degrees = Vector3(-90, 0, 0)
	horn.add_child(cone)
	# the mouth of the horn: black, with a lit rim, so the head reads as a hole
	var throat := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.56
	tm.bottom_radius = 0.56
	tm.height = 0.06
	tm.radial_segments = 26
	throat.mesh = tm
	throat.material_override = _mat(Color(0.01, 0.01, 0.015), 0.95)
	throat.rotation_degrees = Vector3(90, 0, 0)
	throat.position = Vector3(0, 0, -0.40)
	horn.add_child(throat)
	var rim := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.56
	rm.outer_radius = 0.68
	rm.rings = 30
	rm.ring_segments = 10
	rim.mesh = rm
	rim.material_override = _glow(VOICE, 1.6)
	rim.rotation_degrees = Vector3(90, 0, 0)
	rim.position = Vector3(0, 0, -0.42)
	horn.add_child(rim)
	# the crank on the side of the horn, and the neck back to the body
	var crank := _slab(Vector3(0.07, 0.34, 0.07), _mat(BRASS, 0.4), Vector3(0.46, -0.16, 0.26),
		Vector3(0, 0, 28.0))
	horn.add_child(crank)
	var neck := MeshInstance3D.new()
	var nm := CylinderMesh.new()
	nm.top_radius = 0.20
	nm.bottom_radius = 0.26
	nm.height = 0.60
	nm.radial_segments = 12
	neck.mesh = nm
	neck.material_override = brass
	neck.position = Vector3(0, 0.10, 0.52)
	neck.rotation_degrees = Vector3(28, 0, 0)
	head.add_child(neck)

	# --- the voice he stole: a thread of light running down into his chest ---
	var thread := _slab(Vector3(0.03, 1.10, 0.03), _glow(VOICE, 1.2), Vector3(0, BODY_H - 0.10, -0.42))
	body.add_child(thread)


func play(clip: String) -> void:
	var n := clip.to_lower()
	if dead:
		return
	if n.find("death") >= 0:
		_die()
		return
	if n.find("attack") >= 0 or n.find("punch") >= 0:
		_attack()
		return
	if n.find("hit") >= 0 or n.find("damage") >= 0:
		hit_flash = 0.35
		var tw := create_tween()
		tw.tween_property(body, "position", Vector3(0.20, 0, 0), 0.06)
		tw.tween_property(body, "position", Vector3(-0.14, 0, 0), 0.07)
		tw.tween_property(body, "position", Vector3.ZERO, 0.09)


func _attack() -> void:
	if attacking:
		return
	attacking = true
	# he sings at the player: the horn drops and throws the note
	var tw := create_tween()
	tw.tween_property(horn, "rotation_degrees:x", 26.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(body, "rotation_degrees:x", -5.0, 0.22)
	tw.tween_property(horn, "rotation_degrees:x", -12.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(body, "rotation_degrees:x", 3.0, 0.18)
	tw.tween_property(horn, "rotation_degrees:x", 0.0, 0.26)
	tw.parallel().tween_property(body, "rotation_degrees:x", 0.0, 0.26)
	tw.tween_callback(func() -> void: attacking = false)


func _die() -> void:
	dead = true
	var tw := create_tween()
	for i in sheets.size():
		var s: Node3D = sheets[i]
		var d := Vector3(randf_range(-1.8, 1.8), randf_range(0.4, 2.4), randf_range(-1.4, 1.4))
		tw.parallel().tween_property(s, "position", s.position + d, 1.1 + float(i) * 0.03)
		tw.parallel().tween_property(s, "rotation_degrees", Vector3(randf_range(-90, 90), randf_range(-90, 90), randf_range(-90, 90)), 1.1)
	tw.parallel().tween_property(head, "position:y", head.position.y + 1.4, 1.2)
	tw.parallel().tween_property(head, "rotation_degrees:x", 88.0, 1.2)
	tw.parallel().tween_property(body, "position:y", -2.4, 1.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)


func _process(delta: float) -> void:
	t += delta
	if dead:
		return
	# the stack breathes like a held note, and the horn sways with it
	body.position.y = sin(t * 1.1) * 0.05
	horn.rotation_degrees.y = sin(t * 0.7) * 3.0
	horn.rotation_degrees.z = sin(t * 0.9 + 1.0) * 1.6
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta)
		var k := hit_flash / 0.35
		for c in sheets:
			var mi := c as MeshInstance3D
			if mi != null and mi.material_override is StandardMaterial3D:
				var m: StandardMaterial3D = mi.material_override
				m.emission_enabled = k > 0.02
				m.emission = Color(1, 0.30, 0.45)
				m.emission_energy_multiplier = k * 1.5
