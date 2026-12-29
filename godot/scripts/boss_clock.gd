extends Node3D
# «ساعة السوق» — the stolen market clock, boss of «حكاية نوح والهدهد».
# In that novel a day is a thing you can buy, and the clock is what it costs, so
# the guardian is the clock itself: a brass case standing on two legs, a pale
# face with no eyes, hands that are its arms, and a pendulum swinging under it.

const BRASS := Color(0.520, 0.390, 0.160)
const BRASS_LIT := Color(0.760, 0.590, 0.260)
const CASE := Color(0.180, 0.120, 0.085)
const FACE := Color(0.930, 0.890, 0.760)
const INK := Color(0.070, 0.060, 0.055)

var body: Node3D
var head: Node3D
var minute_hand: Node3D
var hour_hand: Node3D
var pendulum: Node3D
var bob: MeshInstance3D
var t := 0.0
var hit_flash := 0.0
var attacking := false
var dead := false
var tick := 0.0


func _ready() -> void:
	_build()


func _mat(col: Color, rough := 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = 0.45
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


func _cyl(rt: float, rb: float, h: float, seg: int, mat: Material, at := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rt
	cm.bottom_radius = rb
	cm.height = h
	cm.radial_segments = seg
	mi.mesh = cm
	mi.material_override = mat
	mi.position = at
	mi.rotation_degrees = rot
	return mi


func _build() -> void:
	body = Node3D.new()
	add_child(body)

	# --- legs: two brass struts with gear feet, so it stands like furniture ---
	for side in [-1.0, 1.0]:
		body.add_child(_cyl(0.10, 0.13, 1.45, 10, _mat(BRASS, 0.45),
			Vector3(side * 0.62, 0.72, 0), Vector3(0, 0, side * -7.0)))
		var foot := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.20
		tm.outer_radius = 0.30
		tm.rings = 14
		tm.ring_segments = 6
		foot.mesh = tm
		foot.material_override = _mat(BRASS_LIT, 0.4)
		foot.position = Vector3(side * 0.72, 0.10, 0)
		foot.rotation_degrees = Vector3(90.0, 0, 0)
		body.add_child(foot)

	# --- the case: a tall brass box, standing upright ---
	var case_body := _slab(Vector3(1.90, 2.15, 0.85), _mat(CASE, 0.7), Vector3(0, 2.45, 0))
	body.add_child(case_body)
	# brass corner posts, so the case reads as brass and not as a box
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			body.add_child(_slab(Vector3(0.14, 2.20, 0.14), _mat(BRASS, 0.45), Vector3(sx * 0.92, 2.45, sz * 0.40)))
	# a brass crown on top
	body.add_child(_slab(Vector3(2.10, 0.16, 1.00), _mat(BRASS_LIT, 0.35), Vector3(0, 3.60, 0)))
	body.add_child(_slab(Vector3(0.30, 0.26, 0.30), _mat(BRASS_LIT, 0.35), Vector3(0, 3.80, 0)))

	# --- the face: pale, no eyes, and hands that are its arms ---
	head = Node3D.new()
	head.position = Vector3(0, 2.60, 0.44)
	body.add_child(head)
	var face := MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = 0.86
	fm.bottom_radius = 0.86
	fm.height = 0.10
	fm.radial_segments = 36
	face.mesh = fm
	face.material_override = _glow(FACE, 0.30)
	face.rotation_degrees = Vector3(90.0, 0, 0)
	head.add_child(face)
	var ring := MeshInstance3D.new()
	var tm2 := TorusMesh.new()
	tm2.inner_radius = 0.86
	tm2.outer_radius = 1.00
	tm2.rings = 32
	tm2.ring_segments = 8
	ring.mesh = tm2
	ring.material_override = _mat(BRASS_LIT, 0.35)
	ring.rotation_degrees = Vector3(90.0, 0, 0)
	head.add_child(ring)
	# twelve marks: the only thing on its face
	for i in 12:
		var a := TAU * float(i) / 12.0
		var mark := _slab(Vector3(0.05, 0.15, 0.03), _mat(INK, 0.9),
			Vector3(sin(a) * 0.70, cos(a) * 0.70, 0.07), Vector3(0, 0, -rad_to_deg(a)))
		head.add_child(mark)
	# hands: the long one is the arm it hits with
	minute_hand = Node3D.new()
	minute_hand.position = Vector3(0, 0, 0.09)
	head.add_child(minute_hand)
	minute_hand.add_child(_slab(Vector3(0.075, 1.34, 0.05), _mat(INK, 0.8), Vector3(0, 0.60, 0)))
	minute_hand.add_child(_slab(Vector3(0.20, 0.20, 0.05), _mat(INK, 0.8), Vector3(0, 0.03, 0)))
	hour_hand = Node3D.new()
	hour_hand.position = Vector3(0, 0, 0.07)
	hour_hand.rotation_degrees = Vector3(0, 0, 118.0)
	head.add_child(hour_hand)
	hour_hand.add_child(_slab(Vector3(0.11, 0.90, 0.05), _mat(INK, 0.8), Vector3(0, 0.40, 0)))

	# --- the pendulum: under the case, swinging, never quite still ---
	pendulum = Node3D.new()
	pendulum.position = Vector3(0, 1.35, 0.30)
	body.add_child(pendulum)
	pendulum.add_child(_cyl(0.035, 0.035, 1.15, 8, _mat(BRASS_LIT, 0.4), Vector3(0, -0.58, 0)))
	bob = MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.26
	bm.height = 0.52
	bob.mesh = bm
	bob.material_override = _mat(BRASS_LIT, 0.30)
	bob.position = Vector3(0, -1.18, 0)
	pendulum.add_child(bob)

	# the clock throws its own light, so it is the brightest thing in the market
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.86, 0.58)
	lamp.light_energy = 1.7
	lamp.omni_range = 8.5
	lamp.position = Vector3(0, 2.60, 1.30)
	body.add_child(lamp)

	# a dark pool under it
	var shade := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(3.2, 3.2)
	shade.mesh = pm
	var sh := StandardMaterial3D.new()
	sh.albedo_color = Color(0.0, 0.0, 0.0, 0.34)
	sh.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sh.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.material_override = sh
	shade.position = Vector3(0, 0.03, 0)
	add_child(shade)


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
		hit_flash = 0.30
		var tw := create_tween()
		tw.tween_property(body, "position", Vector3(0.16, 0, 0), 0.05)
		tw.tween_property(body, "position", Vector3(-0.12, 0, 0), 0.06)
		tw.tween_property(body, "position", Vector3.ZERO, 0.08)


func _attack() -> void:
	if attacking:
		return
	attacking = true
	# the minute hand spins a full turn and comes down: the hour is being taken
	var tw := create_tween()
	tw.tween_property(minute_hand, "rotation_degrees:z", -420.0, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(body, "rotation_degrees:x", -7.0, 0.30)
	tw.tween_property(body, "rotation_degrees:x", 3.0, 0.14)
	tw.tween_property(minute_hand, "rotation_degrees:z", -360.0, 0.20)
	tw.parallel().tween_property(body, "rotation_degrees:x", 0.0, 0.20)
	tw.tween_callback(func() -> void: attacking = false)


func _die() -> void:
	dead = true
	var tw := create_tween()
	# the case tips over, the hands stop, the pendulum lets go
	tw.tween_property(body, "rotation_degrees:x", 84.0, 1.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(body, "position:y", -0.15, 1.3)
	tw.parallel().tween_property(pendulum, "rotation_degrees:z", 0.0, 0.6)
	tw.parallel().tween_property(minute_hand, "rotation_degrees:z", -160.0, 1.3)
	tw.parallel().tween_property(hour_hand, "rotation_degrees:z", 96.0, 1.3)


func _process(delta: float) -> void:
	t += delta
	if dead:
		return
	pendulum.rotation_degrees.z = sin(t * 2.2) * 16.0
	body.position.y = sin(t * 0.7) * 0.03
	if not attacking:
		# the long hand steps forward once a second: it is still counting
		tick += delta
		var secs := int(tick) % 60
		minute_hand.rotation_degrees.z = -float(secs) * 6.0
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta)
		var k := hit_flash / 0.30
		var m: StandardMaterial3D = (bob.material_override as StandardMaterial3D)
		m.emission_enabled = k > 0.02
		m.emission = Color(1.0, 0.85, 0.55)
		m.emission_energy_multiplier = k * 2.4
