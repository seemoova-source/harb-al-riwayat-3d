extends Node3D
# «الرجل خلف الباب» — the man behind the door, the writer of endings.
# One tapered robe of moving cloth, a torn-paper collar, a blank white page for
# a face with a single stroke of ink, and a quill that drips. Built in code so
# the black-paper world gets its own creature instead of the valley's guardian
# under a different light.

const CLOTH := "res://shaders/robe_cloth.gdshader"
const PAPER := Color(0.72, 0.75, 0.84)
const PAPER_BRIGHT := Color(0.94, 0.95, 1.0)
const GOLD := Color(0.95, 0.78, 0.42)
const ROBE_H := 2.05

var body: Node3D
var head: MeshInstance3D
var quill: Node3D
var panels: Array = []
var pages: Array = []
var rim: OmniLight3D
var t := 0.0
var hit_t := 0.0
var swing_t := 0.0
var dead := false


func _ready() -> void:
	_build()
	set_process(true)


func _paper(col: Color, rough := 0.95) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m


func _glow(col: Color, energy := 1.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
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

	# --- the robe: one cone of cloth, waving at the hem ---
	var robe := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.42
	cm.bottom_radius = 1.08
	cm.height = ROBE_H
	cm.radial_segments = 30
	cm.rings = 8
	robe.mesh = cm
	var cloth := ShaderMaterial.new()
	cloth.shader = load(CLOTH)
	cloth.set_shader_parameter("height", ROBE_H)
	robe.material_override = cloth
	robe.position = Vector3(0, ROBE_H * 0.5 + 0.02, 0)
	body.add_child(robe)

	# hanging strips of cloth over the robe: they read as fabric because they
	# move on their own, each with its own phase
	var strip_mat := _paper(Color(0.075, 0.075, 0.10))
	for i in 10:
		var a := TAU * float(i) / 10.0
		var pivot := Node3D.new()
		pivot.position = Vector3(cos(a) * 0.62, 1.55, sin(a) * 0.62)
		pivot.rotation_degrees = Vector3(0, rad_to_deg(-a), 0)
		body.add_child(pivot)
		var strip := _slab(Vector3(0.34, 1.34, 0.02), strip_mat, Vector3(0, -0.67, 0))
		pivot.add_child(strip)
		panels.append({"node": pivot, "phase": float(i) * 0.7})

	# --- shoulders: a dark mantle so the silhouette has a body under the head ---
	var mantle := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.54
	sph.height = 0.50
	sph.radial_segments = 20
	sph.rings = 8
	mantle.mesh = sph
	mantle.material_override = _paper(Color(0.055, 0.055, 0.075))
	mantle.position = Vector3(0, 1.92, 0)
	mantle.scale = Vector3(1.02, 0.92, 0.92)
	body.add_child(mantle)

	# --- torn paper collar ---
	var collar := Node3D.new()
	collar.position = Vector3(0, 2.06, 0)
	body.add_child(collar)
	for i in 11:
		var a := TAU * float(i) / 11.0
		var c := _slab(Vector3(0.10, 0.40, 0.035), _paper(Color(0.26, 0.27, 0.34)),
			Vector3(cos(a) * 0.33, 0.10, sin(a) * 0.33),
			Vector3(20.0, rad_to_deg(-a), 0))
		collar.add_child(c)

	# --- the face: a blank page with one stroke of ink ---
	var head_holder := Node3D.new()
	head_holder.position = Vector3(0, 2.74, 0.02)
	body.add_child(head_holder)
	head = _slab(Vector3(0.54, 0.68, 0.025), _glow(PAPER_BRIGHT, 0.28), Vector3.ZERO)
	head_holder.add_child(head)
	for side in [-1.0, 1.0]:
		var cheek := _slab(Vector3(0.24, 0.76, 0.02), _paper(Color(0.30, 0.32, 0.40)),
			Vector3(side * 0.25, 0.00, -0.05), Vector3(0, side * 26.0, side * 5.0))
		head_holder.add_child(cheek)
	var stroke := _slab(Vector3(0.38, 0.04, 0.01), _paper(Color(0.02, 0.02, 0.03), 1.0), Vector3(0, 0.07, 0.03), Vector3(0, 0, -12.0))
	head.add_child(stroke)
	var stroke2 := _slab(Vector3(0.22, 0.03, 0.01), _paper(Color(0.02, 0.02, 0.03), 1.0), Vector3(-0.04, -0.12, 0.03), Vector3(0, 0, 8.0))
	head.add_child(stroke2)
	# a small light on the page so the face is the brightest thing in the arena
	var face_light := OmniLight3D.new()
	face_light.light_color = Color(0.80, 0.86, 1.0)
	face_light.light_energy = 0.55
	face_light.omni_range = 2.4
	head_holder.add_child(face_light)

	# --- arms outside the robe, each ending in a page for a hand ---
	for side in [-1.0, 1.0]:
		var arm := MeshInstance3D.new()
		var acm := CylinderMesh.new()
		acm.top_radius = 0.10
		acm.bottom_radius = 0.16
		acm.height = 1.20
		acm.radial_segments = 10
		arm.mesh = acm
		arm.material_override = _paper(Color(0.06, 0.06, 0.08))
		arm.position = Vector3(side * 0.86, 1.36, 0.02)
		arm.rotation_degrees = Vector3(0, 0, side * 16.0)
		body.add_child(arm)
		var hand := _slab(Vector3(0.20, 0.26, 0.03), _paper(Color(0.80, 0.82, 0.90)),
			Vector3(side * 1.04, 0.74, 0.04), Vector3(0, 0, side * 16.0))
		body.add_child(hand)
		var sleeve := Node3D.new()
		sleeve.position = Vector3(side * 0.84, 1.22, 0.02)
		sleeve.rotation_degrees = Vector3(0, 0, side * 10.0)
		body.add_child(sleeve)
		var cloth_sleeve := _slab(Vector3(0.30, 0.86, 0.02), strip_mat, Vector3(0, -0.43, 0))
		sleeve.add_child(cloth_sleeve)
		panels.append({"node": sleeve, "phase": 1.3 + side})

	# --- the quill: a long pen with a fan of pale feathers ---
	quill = Node3D.new()
	quill.position = Vector3(0.92, 1.16, 0.20)
	body.add_child(quill)
	var shaft := MeshInstance3D.new()
	var scm := CylinderMesh.new()
	scm.top_radius = 0.012
	scm.bottom_radius = 0.052
	scm.height = 2.20
	scm.radial_segments = 8
	shaft.mesh = scm
	shaft.material_override = _paper(Color(0.93, 0.91, 0.85), 0.55)
	shaft.rotation_degrees = Vector3(26.0, 0, -14.0)
	shaft.position = Vector3(0.05, -0.60, 0.24)
	quill.add_child(shaft)
	for k in 3:
		var f := _slab(Vector3(0.05, 1.10, 0.34), _paper(Color(0.60, 0.62, 0.70), 0.9),
			Vector3(0.05 + 0.10 * float(k), 0.55, 0.08 - 0.15 * float(k)),
			Vector3(22.0, 16.0 * float(k), -15.0 + 8.0 * float(k)))
		quill.add_child(f)

	# --- pages orbiting the figure ---
	var orbit := Node3D.new()
	orbit.position = Vector3(0, 1.5, 0)
	body.add_child(orbit)
	for i in 9:
		var a := TAU * float(i) / 9.0
		var r := 1.20 + 0.22 * float(i % 3)
		var p := _slab(Vector3(0.30, 0.42, 0.02), _paper(PAPER),
			Vector3(cos(a) * r, -0.60 + 0.30 * float(i % 4), sin(a) * r),
			Vector3(12.0, rad_to_deg(-a), 20.0))
		orbit.add_child(p)
		pages.append(p)

	# --- a cold rim light behind the figure, so it separates from the ground ---
	rim = OmniLight3D.new()
	rim.light_color = Color(0.62, 0.72, 1.0)
	rim.light_energy = 2.4
	rim.omni_range = 6.5
	rim.position = Vector3(0, 2.4, -1.9)
	body.add_child(rim)

	# a gold seam down the front keeps the game's own colour in the silhouette
	var seam := _slab(Vector3(0.045, 1.85, 0.03), _glow(GOLD, 0.9), Vector3(0.0, 1.05, 0.60), Vector3(-6.0, 0, 0))
	body.add_child(seam)


func _process(delta: float) -> void:
	t += delta
	if dead:
		return
	if body != null:
		body.position.y = sin(t * 1.05) * 0.05
	# cloth: every strip breathes on its own phase
	for p in panels:
		var n: Node3D = p["node"]
		var ph: float = p["phase"]
		n.rotation_degrees.x = sin(t * 1.6 + ph) * 6.0
		n.rotation_degrees.z = cos(t * 1.25 + ph * 1.4) * 3.5
	if head != null:
		head.rotation_degrees.z = sin(t * 0.6) * 2.5
		head.rotation_degrees.x = sin(t * 0.9 + 1.0) * 1.5
	for i in pages.size():
		var pg: Node3D = pages[i]
		pg.rotation_degrees.y += delta * (16.0 + 5.0 * float(i % 3))
	if hit_t > 0.0:
		hit_t = maxf(0.0, hit_t - delta)
		if body != null:
			body.rotation_degrees.x = -11.0 * (hit_t / 0.18)
	if swing_t > 0.0:
		swing_t = maxf(0.0, swing_t - delta)
		var s := 1.0 - swing_t / 0.55
		if quill != null:
			quill.rotation_degrees.z = -74.0 * sin(s * PI)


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
	for p in pages:
		var d := Vector3(randf_range(-1.7, 1.7), randf_range(0.4, 1.9), randf_range(-1.7, 1.7))
		tw.parallel().tween_property(p, "position", p.position + d, 1.2)
		tw.parallel().tween_property(p, "scale", Vector3(0.05, 0.05, 0.05), 1.2)
	if head != null:
		tw.parallel().tween_property(head, "position:y", head.position.y + 0.9, 1.2)
		tw.parallel().tween_property(head, "rotation_degrees:z", 26.0, 1.2)
	if body != null:
		tw.parallel().tween_property(body, "position:y", -2.6, 1.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(body, "rotation_degrees:z", 12.0, 1.5)
	if rim != null:
		tw.parallel().tween_property(rim, "light_energy", 0.0, 1.4)
