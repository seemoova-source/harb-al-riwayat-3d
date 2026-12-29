extends Node3D
# «الصمت المطبق» — the silence itself, boss of «وصف الصمت».
# Not a monster with a face: a tall shroud standing on nothing, a blank oval
# where the face should be with the mouth stitched shut, and two long thin arms
# that end in tuning forks. Nothing else in the game has a smooth empty head, so
# the silhouette reads instantly even in a white world.

const BODY_H := 2.55
const CLOTH := Color(0.085, 0.088, 0.105)
const CLOTH_LIT := Color(0.150, 0.155, 0.180)
const BONE := Color(0.885, 0.880, 0.865)
const STITCH := Color(0.120, 0.115, 0.130)
const COLD := Color(0.60, 0.72, 0.88)

var body: Node3D
var head: Node3D
var arm_r: Node3D
var arm_l: Node3D
var folds: Array[Node3D] = []
var aura: MeshInstance3D
var t := 0.0
var hit_flash := 0.0
var attacking := false
var dead := false


func _ready() -> void:
	_build()


func _mat(col: Color, rough := 0.94) -> StandardMaterial3D:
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

	# --- the shroud: a long body that ends in nothing, no legs, no feet ---
	var robe := _cyl(0.26, 1.02, BODY_H, 20, _mat(CLOTH, 0.96), Vector3(0, BODY_H * 0.5, 0))
	body.add_child(robe)
	# the hem: torn strips, so the bottom edge is not a machined circle
	for i in 9:
		var a := TAU * float(i) / 9.0
		var strip := _slab(Vector3(0.20, 0.42, 0.06), _mat(CLOTH, 0.96),
			Vector3(cos(a) * 0.94, 0.12, sin(a) * 0.94), Vector3(0, rad_to_deg(-a), 0))
		body.add_child(strip)
	# folds down the shroud: the cloth is heavy and hangs, it is not a cone
	for i in 6:
		var a := TAU * float(i) / 6.0 + 0.35
		var f := _slab(Vector3(0.14, BODY_H * 0.92, 0.10), _mat(CLOTH_LIT, 0.9),
			Vector3(cos(a) * 0.66, BODY_H * 0.48, sin(a) * 0.66), Vector3(0, rad_to_deg(-a) + 90.0, 0))
		body.add_child(f)
		folds.append(f)

	# --- the shoulders and the cowl ---
	var cowl := _cyl(0.62, 0.44, 0.36, 20, _mat(CLOTH_LIT, 0.92), Vector3(0, BODY_H + 0.06, 0))
	body.add_child(cowl)

	# --- the head: a blank oval, and a mouth stitched shut ---
	head = Node3D.new()
	head.position = Vector3(0, BODY_H + 0.52, 0)
	body.add_child(head)
	var face := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.62
	sph.height = 1.34
	sph.radial_segments = 24
	sph.rings = 12
	face.mesh = sph
	face.material_override = _mat(BONE, 0.85)
	face.scale = Vector3(1.0, 1.0, 0.80)
	head.add_child(face)
	# no eyes at all: the only mark is the mouth, stitched
	head.add_child(_slab(Vector3(0.40, 0.035, 0.02), _mat(STITCH, 0.9), Vector3(0, -0.13, -0.355)))
	for i in 5:
		var x := -0.15 + float(i) * 0.075
		head.add_child(_slab(Vector3(0.028, 0.115, 0.02), _mat(STITCH, 0.9), Vector3(x, -0.13, -0.352), Vector3(0, 0, 18.0 if i % 2 else -18.0)))
	# the dark halo behind the head: the hole where the sound was
	aura = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.62
	tm.outer_radius = 0.92
	tm.rings = 32
	tm.ring_segments = 8
	aura.mesh = tm
	aura.material_override = _mat(Color(0.030, 0.030, 0.040), 0.98)
	aura.position = Vector3(0, 0.02, 0.16)
	aura.rotation_degrees = Vector3(0, 0, 0)
	head.add_child(aura)

	# --- arms: long and thin, ending in tuning forks ---
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.46, BODY_H - 0.16, 0.0)
		arm.rotation_degrees = Vector3(0, 0, side * 46.0)
		body.add_child(arm)
		arm.add_child(_cyl(0.080, 0.062, 1.95 if side > 0.0 else 1.68, 10, _mat(CLOTH, 0.94), Vector3(0, -0.98, 0)))
		# the fork: a stem and two prongs, cold metal
		var fork := Node3D.new()
		fork.position = Vector3(0, -1.98 if side > 0.0 else -1.70, 0)
		arm.add_child(fork)
		fork.add_child(_slab(Vector3(0.10, 0.34, 0.10), _mat(Color(0.66, 0.70, 0.78), 0.35), Vector3(0, -0.17, 0)))
		for p in [-1.0, 1.0]:
			fork.add_child(_slab(Vector3(0.055, 0.52, 0.055), _mat(Color(0.70, 0.74, 0.82), 0.30), Vector3(p * 0.075, -0.55, 0)))
		var tip := _slab(Vector3(0.34, 0.03, 0.03), _glow(COLD, 0.8), Vector3(0, -0.33, 0))
		fork.add_child(tip)
		if side > 0.0:
			arm_r = arm
		else:
			arm_l = arm

	# the train: cloth dragged behind it, sweeping out to the right
	for i in 4:
		var w := 0.90 - float(i) * 0.16
		var tr := _slab(Vector3(w, 0.06, 1.30), _mat(CLOTH, 0.97),
			Vector3(0.42 + float(i) * 0.30, BODY_H * 0.55 - float(i) * 0.42, 0.55 + float(i) * 0.16),
			Vector3(-16.0 - float(i) * 4.0, 12.0 + float(i) * 7.0, 6.0))
		body.add_child(tr)

	# a soft dark pool under it, so a floating thing still has weight
	var shade := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(3.0, 3.0)
	shade.mesh = pm
	var sh := StandardMaterial3D.new()
	sh.albedo_color = Color(0.0, 0.0, 0.0, 0.30)
	sh.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sh.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.material_override = sh
	shade.position = Vector3(0, 0.02, 0)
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
		tw.tween_property(body, "position", Vector3(0.14, 0, 0), 0.05)
		tw.tween_property(body, "position", Vector3(-0.10, 0, 0), 0.06)
		tw.tween_property(body, "position", Vector3.ZERO, 0.08)


func _attack() -> void:
	if attacking:
		return
	attacking = true
	var tw := create_tween()
	# it does not swing: it lifts a fork and lets the silence drop
	tw.tween_property(arm_r, "rotation_degrees:z", -120.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(head, "rotation_degrees:x", -12.0, 0.22)
	tw.tween_property(arm_r, "rotation_degrees:z", 24.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(head, "rotation_degrees:x", 6.0, 0.16)
	tw.tween_property(arm_r, "rotation_degrees:z", 9.0, 0.26)
	tw.parallel().tween_property(head, "rotation_degrees:x", 0.0, 0.26)
	tw.tween_callback(func() -> void: attacking = false)


func _die() -> void:
	dead = true
	var tw := create_tween()
	# the shroud loses what was holding it up
	tw.tween_property(body, "position:y", -1.1, 1.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(body, "scale", Vector3(1.45, 0.45, 1.45), 1.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(head, "position:y", head.position.y - 1.35, 1.5)
	tw.parallel().tween_property(head, "rotation_degrees:x", 74.0, 1.5)
	tw.parallel().tween_property(arm_r, "rotation_degrees:z", 78.0, 1.5)
	tw.parallel().tween_property(arm_l, "rotation_degrees:z", -72.0, 1.5)
	tw.parallel().tween_property(aura, "scale", Vector3(1.9, 1.9, 1.9), 1.5)


func _process(delta: float) -> void:
	t += delta
	if dead:
		return
	# it floats a finger above the ground and breathes very slowly
	body.position.y = 0.16 + sin(t * 0.55) * 0.07
	head.rotation_degrees.z = sin(t * 0.42) * 2.4
	head.rotation_degrees.y = sin(t * 0.31) * 6.0
	for i in folds.size():
		var f: Node3D = folds[i]
		f.rotation_degrees.x = sin(t * 0.9 + float(i)) * 2.0
	aura.scale = Vector3.ONE * (1.0 + sin(t * 0.7) * 0.05)
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta)
		var k := hit_flash / 0.30
		var m: StandardMaterial3D = (aura.material_override as StandardMaterial3D)
		m.emission_enabled = k > 0.02
		m.emission = Color(0.70, 0.82, 1.0)
		m.emission_energy_multiplier = k * 2.0
