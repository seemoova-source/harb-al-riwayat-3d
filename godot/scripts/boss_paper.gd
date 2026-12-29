extends Node3D
# «الرجل خلف الباب» — the man behind the door, the writer of endings: a tall
# figure robed in black pages, a blank white page for a face with one ink
# stroke across it, a torn-paper collar and a quill that drips. Built in code
# so the black-paper world gets its own creature instead of the valley's
# guardian in a different light.

var body: Node3D
var head: MeshInstance3D
var quill: Node3D
var pages: Array = []
var t := 0.0
var hit_t := 0.0
var swing_t := 0.0
var dead := false

const BLACK := Color(0.045, 0.045, 0.06)
const PAPER := Color(0.66, 0.68, 0.76)
const GOLD := Color(0.95, 0.78, 0.42)


func _ready() -> void:
	_build()
	set_process(true)


func _paper(col: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m


func _gold() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = GOLD
	m.emission_enabled = true
	m.emission = GOLD
	m.emission_energy_multiplier = 0.8
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _slab(size: Vector3, mat: Material, at: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = at
	m.rotation_degrees = rot
	return m


func _build() -> void:
	body = Node3D.new()
	add_child(body)
	var black := _paper(BLACK)
	var dark := _paper(Color(0.10, 0.10, 0.13))
	# the robe: pages stacked into a narrowing column, each one turned a little
	var heights := [0.10, 0.62, 1.14, 1.62, 2.02]
	# wide hem, narrow shoulders: the silhouette of a robed man, not a column
	var widths := [2.00, 1.66, 1.32, 0.98, 0.72]
	for i in heights.size():
		var s := _slab(Vector3(widths[i], 0.60, widths[i] * 0.62), black if i % 2 == 0 else dark,
			Vector3(0, heights[i], 0), Vector3(0, -12.0 + 6.0 * float(i), 0))
		body.add_child(s)
	# sheets of pale paper jutting out of the black robe: this is what makes the
	# figure read as a stack of pages instead of a dark column
	for i in 7:
		var yy := 0.25 + 0.28 * float(i)
		var side := -1.0 if i % 2 == 0 else 1.0
		var sheet := _slab(Vector3(0.86, 0.05, 0.52), _paper(PAPER, 0.95),
			Vector3(side * 0.30, yy, 0.05), Vector3(0, side * 18.0, side * 6.0))
		body.add_child(sheet)
	# torn pages at the hem, catching the moonlight
	for i in 10:
		var a := TAU * float(i) / 10.0
		var hem := _slab(Vector3(0.34, 0.30, 0.03), _paper(PAPER, 0.95),
			Vector3(cos(a) * 0.92, 0.10, sin(a) * 0.62), Vector3(0, rad_to_deg(-a), 64.0))
		body.add_child(hem)
	# gold seam down the front of the robe: the game's gold, kept thin
	var seam := _slab(Vector3(0.05, 2.30, 0.05), _gold(), Vector3(0.0, 1.15, 0.40))
	body.add_child(seam)
	# torn collar of paper around the shoulders
	var collar := Node3D.new()
	collar.position = Vector3(0, 2.16, 0)
	body.add_child(collar)
	for i in 9:
		var a := TAU * float(i) / 9.0
		var c := _slab(Vector3(0.16, 0.62, 0.05), _paper(PAPER, 0.95),
			Vector3(cos(a) * 0.52, 0.16, sin(a) * 0.52), Vector3(38.0, rad_to_deg(-a), 0))
		collar.add_child(c)
	# the face: a blank page, with one stroke of ink across it
	head = _slab(Vector3(0.74, 0.94, 0.035), _paper(Color(0.88, 0.89, 0.94), 0.95), Vector3(0, 2.92, 0.02))
	body.add_child(head)
	var stroke := _slab(Vector3(0.44, 0.045, 0.01), _paper(Color(0.03, 0.03, 0.04), 1.0), Vector3(0, 0.06, 0.04), Vector3(0, 0, -14.0))
	head.add_child(stroke)
	# sleeves: long dark slabs that hang past the hands
	for side in [-1.0, 1.0]:
		var arm := _slab(Vector3(0.24, 1.20, 0.24), black, Vector3(side * 0.92, 1.46, 0.04), Vector3(0, 0, side * 17.0))
		body.add_child(arm)
		var sleeve := _slab(Vector3(0.44, 0.74, 0.36), dark, Vector3(side * 1.06, 0.98, 0.04), Vector3(0, 0, side * 13.0))
		body.add_child(sleeve)
	# the quill: a long pen with a fan of pale feathers, held in the right hand
	quill = Node3D.new()
	quill.position = Vector3(0.92, 1.00, 0.18)
	body.add_child(quill)
	var shaft := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.012
	cm.bottom_radius = 0.055
	cm.height = 2.10
	cm.radial_segments = 8
	shaft.mesh = cm
	shaft.material_override = _paper(Color(0.92, 0.90, 0.84), 0.6)
	shaft.rotation_degrees = Vector3(28.0, 0, -16.0)
	shaft.position = Vector3(0.05, -0.55, 0.22)
	quill.add_child(shaft)
	for k in 3:
		var f := _slab(Vector3(0.07, 1.15, 0.40), _paper(Color(0.84, 0.86, 0.92), 0.95),
			Vector3(0.05 + 0.10 * float(k), 0.52, 0.10 - 0.14 * float(k)),
			Vector3(24.0, 18.0 * float(k), -16.0 + 9.0 * float(k)))
		quill.add_child(f)
	# pages orbiting the figure, the way the world's scraps drift
	var orbit := Node3D.new()
	orbit.position = Vector3(0, 1.4, 0)
	body.add_child(orbit)
	for i in 9:
		var a := TAU * float(i) / 9.0
		var r := 1.15 + 0.22 * float(i % 3)
		var p := _slab(Vector3(0.30, 0.42, 0.02), _paper(PAPER, 0.95),
			Vector3(cos(a) * r, -0.55 + 0.30 * float(i % 4), sin(a) * r),
			Vector3(12.0, rad_to_deg(-a), 20.0))
		orbit.add_child(p)
		pages.append(p)


func _process(delta: float) -> void:
	t += delta
	if dead:
		return
	# a slow breath so the figure is never a statue
	if body != null:
		body.position.y = sin(t * 1.1) * 0.045
	if head != null:
		head.rotation_degrees.z = sin(t * 0.7) * 3.0
	for i in pages.size():
		var p: Node3D = pages[i]
		p.rotation_degrees.y += delta * (18.0 + 6.0 * float(i % 3))
	if hit_t > 0.0:
		hit_t = maxf(0.0, hit_t - delta)
		var k := hit_t / 0.18
		if body != null:
			body.rotation_degrees.x = -10.0 * k
	if swing_t > 0.0:
		swing_t = maxf(0.0, swing_t - delta)
		var s := 1.0 - swing_t / 0.55
		if quill != null:
			quill.rotation_degrees.z = -70.0 * sin(s * PI)


func play(clip: String) -> void:
	var n := clip.to_lower()
	if dead:
		return
	if n.find("death") >= 0:
		_die()
		return
	if n.find("hit") >= 0:
		hit_t = 0.18
		return
	if n.find("attack") >= 0 or n.find("punch") >= 0 or n.find("sword") >= 0 or n.find("slash") >= 0:
		swing_t = 0.55
		return


func _die() -> void:
	dead = true
	set_process(false)
	var tw := create_tween()
	# the pages come apart and the robe sinks into the ground
	for p in pages:
		var d := Vector3(randf_range(-1.6, 1.6), randf_range(0.4, 1.8), randf_range(-1.6, 1.6))
		tw.parallel().tween_property(p, "position", p.position + d, 1.1)
		tw.parallel().tween_property(p, "scale", Vector3(0.05, 0.05, 0.05), 1.1)
	if body != null:
		tw.parallel().tween_property(body, "position:y", -2.4, 1.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(body, "rotation_degrees:z", 14.0, 1.4)
