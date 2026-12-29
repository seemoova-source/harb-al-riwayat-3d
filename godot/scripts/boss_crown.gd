extends Node3D
# «التاج الفارغ» — the empty crown, boss of «عهد الأبدية».
# The sect in that novel worships a crown with nobody in it, so the guardian is
# exactly that: an iron crown with a green fire burning in the space where a head
# would be, and a body made of the chains it used to hold. Nothing else in the
# game has a hollow head, and the chains read as a curtain from a distance.

const IRON := Color(0.095, 0.105, 0.100)
const IRON_LIT := Color(0.190, 0.205, 0.195)
const GREEN := Color(0.38, 1.00, 0.64)

var body: Node3D
var crown: Node3D
var arms: Array[Node3D] = []
var chains: Array[Node3D] = []
var fire: MeshInstance3D
var t := 0.0
var hit_flash := 0.0
var attacking := false
var dead := false
var spin := 0.0


func _ready() -> void:
	_build()


func _mat(col: Color, rough := 0.55) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = 0.55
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


func _link(at: Vector3, rot := Vector3.ZERO, r := 0.10) -> MeshInstance3D:
	# one chain link: a small torus, so the chain has holes in it and reads as chain
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = r
	tm.outer_radius = r + 0.045
	tm.rings = 12
	tm.ring_segments = 5
	mi.mesh = tm
	mi.material_override = _mat(IRON_LIT, 0.5)
	mi.position = at
	mi.rotation_degrees = rot
	return mi


func _build() -> void:
	body = Node3D.new()
	add_child(body)

	# --- the body: chains, hanging from the crown to the floor ---
	for i in 5:
		var x := -0.52 + float(i) * 0.26
		var col := Node3D.new()
		col.position = Vector3(x, 0, 0)
		body.add_child(col)
		var n := 9 + int(absf(x) * 8.0)
		for k in n:
			var link := _link(Vector3(0, 2.35 - float(k) * 0.24, sin(float(k) * 1.4 + x * 6.0) * 0.05),
				Vector3(0, 0, 90.0 if k % 2 == 0 else 0.0), 0.085)
			col.add_child(link)
		chains.append(col)

	# --- the arms: two chains that swing out and end in a claw of spikes ---
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.55, 2.45, 0.0)
		arm.rotation_degrees = Vector3(0, 0, side * 38.0)
		body.add_child(arm)
		var n := 7 if side > 0.0 else 6
		for k in n:
			arm.add_child(_link(Vector3(0, -0.14 - float(k) * 0.22, 0), Vector3(0, 0, 90.0 if k % 2 == 0 else 0.0), 0.085))
		# the claw: three short spikes, so the arm ends in something
		for c in 3:
			var a := -0.6 + float(c) * 0.6
			var spike := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.0
			cm.bottom_radius = 0.075
			cm.height = 0.42
			cm.radial_segments = 6
			spike.mesh = cm
			spike.material_override = _mat(IRON_LIT, 0.45)
			spike.position = Vector3(sin(a) * 0.10, -0.10 - float(n) * 0.22, cos(a) * 0.10)
			spike.rotation_degrees = Vector3(180.0, 0, rad_to_deg(a) * 0.4)
			arm.add_child(spike)
		arms.append(arm)

	# --- the crown: an iron ring with eight spikes, tilted, and green fire inside ---
	crown = Node3D.new()
	crown.position = Vector3(0, 3.05, 0)
	crown.rotation_degrees = Vector3(-16.0, 0, 4.0)
	crown.scale = Vector3(1.22, 1.22, 1.22)
	body.add_child(crown)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.52
	tm.outer_radius = 0.66
	tm.rings = 28
	tm.ring_segments = 8
	ring.mesh = tm
	ring.material_override = _mat(IRON_LIT, 0.40)
	ring.rotation_degrees = Vector3(90.0, 0, 0)
	crown.add_child(ring)
	# the band under the ring, so the crown is not a wire hoop
	for i in 10:
		var a := TAU * float(i) / 10.0
		crown.add_child(_slab(Vector3(0.16, 0.22, 0.10), _mat(IRON, 0.5),
			Vector3(cos(a) * 0.59, -0.13, sin(a) * 0.59), Vector3(0, rad_to_deg(-a) + 90.0, 0)))
	# eight spikes
	for i in 8:
		var a := TAU * float(i) / 8.0
		var spike := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.105
		cm.height = 0.86 if i % 2 == 0 else 0.62
		cm.radial_segments = 6
		spike.mesh = cm
		spike.material_override = _mat(IRON_LIT, 0.45)
		spike.position = Vector3(cos(a) * 0.59, 0.34, sin(a) * 0.59)
		spike.rotation_degrees = Vector3(-10.0, rad_to_deg(-a), 0)
		crown.add_child(spike)
	# the fire in the empty space: what is worshipped, and what is not there
	fire = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.30
	sm.height = 0.60
	fire.mesh = sm
	fire.material_override = _glow(GREEN, 0.70)
	fire.position = Vector3(0, 0.06, 0)
	crown.add_child(fire)
	var lamp := OmniLight3D.new()
	lamp.light_color = GREEN
	lamp.light_energy = 2.0
	lamp.omni_range = 8.0
	lamp.position = Vector3(0, 3.05, 0.4)
	body.add_child(lamp)

	# a dark pool under it
	var shade := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(3.2, 3.2)
	shade.mesh = pm
	var sh := StandardMaterial3D.new()
	sh.albedo_color = Color(0.0, 0.0, 0.0, 0.32)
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
		tw.tween_property(body, "position", Vector3(0.15, 0, 0), 0.05)
		tw.tween_property(body, "position", Vector3(-0.11, 0, 0), 0.06)
		tw.tween_property(body, "position", Vector3.ZERO, 0.08)


func _attack() -> void:
	if attacking:
		return
	attacking = true
	# the crown spins up and both chains whip out at once
	var tw := create_tween()
	tw.tween_property(arms[0], "rotation_degrees:z", 96.0, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(arms[1], "rotation_degrees:z", -96.0, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(crown, "rotation_degrees:y", 220.0, 0.34)
	tw.tween_property(arms[0], "rotation_degrees:z", 38.0, 0.22)
	tw.parallel().tween_property(arms[1], "rotation_degrees:z", -38.0, 0.22)
	tw.parallel().tween_property(crown, "rotation_degrees:y", 360.0, 0.30)
	tw.tween_callback(func() -> void: attacking = false)


func _die() -> void:
	dead = true
	var tw := create_tween()
	# the crown falls, and the chains that held it let go
	tw.tween_property(crown, "position:y", 0.35, 1.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(crown, "rotation_degrees:x", 96.0, 1.2)
	tw.parallel().tween_property(fire, "scale", Vector3(0.1, 0.1, 0.1), 1.2)
	for i in chains.size():
		tw.parallel().tween_property(chains[i], "rotation_degrees:x", 86.0, 1.0 + float(i) * 0.10)
	for i in arms.size():
		tw.parallel().tween_property(arms[i], "rotation_degrees:z", 110.0 if i == 0 else -110.0, 1.2)


func _process(delta: float) -> void:
	t += delta
	if dead:
		return
	body.position.y = sin(t * 0.6) * 0.06
	crown.position.y = 3.05 + sin(t * 0.9) * 0.09
	spin += delta * 12.0
	if not attacking:
		crown.rotation_degrees.y = spin
	fire.scale = Vector3.ONE * (1.0 + sin(t * 2.1) * 0.08)
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta)
		var k := hit_flash / 0.30
		var m: StandardMaterial3D = (fire.material_override as StandardMaterial3D)
		m.emission_energy_multiplier = 0.7 + k * 3.0
