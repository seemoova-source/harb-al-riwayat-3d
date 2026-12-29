extends Node3D
# «الرجل الذي كتب الحذف» — the man who wrote the deletion, the boss of «قلم وألم».
# He is not a robed figure like the paper world's guardian: his body is one huge
# black quill feather standing on end, barbs fanning out so the silhouette is
# spiky and unmistakable, and his head is a worn eraser with a paper label.
# Everything is built in code; play() drives Idle/Hit/Attack/Death procedurally.

const ROBE_H := 3.05
const INK := Color(0.045, 0.046, 0.062)
const INK_SOFT := Color(0.105, 0.107, 0.140)
const ERASER := Color(0.55, 0.35, 0.37)
const LABEL := Color(0.86, 0.82, 0.72)
const STEEL := Color(0.58, 0.60, 0.66)
const GOLD := Color(0.95, 0.78, 0.42)

var body: Node3D
var head: Node3D
var arm_r: Node3D
var arm_l: Node3D
var barbs: Array[Node3D] = []
var t := 0.0
var hit_flash := 0.0
var attacking := false
var dead := false


func _ready() -> void:
	_build()


func _paper(col: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.88
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
		m.disable_fog = true
	return m


func _slab(size: Vector3, mat: Material, at := Vector3.ZERO, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = at
	mi.rotation_degrees = rot_deg
	return mi


func _build() -> void:
	body = Node3D.new()
	add_child(body)

	# --- the quill shaft: the spine of the figure ---
	var shaft_mat := _paper(INK)
	var shaft := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.05
	cm.bottom_radius = 0.13
	cm.height = ROBE_H
	cm.radial_segments = 10
	shaft.mesh = cm
	shaft.material_override = shaft_mat
	shaft.position = Vector3(0, ROBE_H * 0.5 + 0.10, 0)
	body.add_child(shaft)

	# --- the barbs: the feather is the body, so the silhouette is a plume ---
	var barb_mat := _paper(INK_SOFT)
	var barb_mat2 := _paper(INK)
	for i in 26:
		var u := float(i) / 25.0
		# a plume: widest a third of the way up, tapering to the tip
		var w := sin(pow(u, 0.75) * PI) * 1.95 + 0.20
		# a jagged edge is what makes it read as a feather and not a fan
		w += 0.10 if i % 2 == 0 else -0.07
		var pivot := Node3D.new()
		pivot.position = Vector3(0, 0.55 + u * (ROBE_H - 0.35), 0)
		body.add_child(pivot)
		for side in [-1.0, 1.0]:
			var barb := _slab(Vector3(w, 0.055, 0.16), barb_mat if i % 3 else barb_mat2,
				Vector3(side * w * 0.5, 0, 0), Vector3(0, 0, side * (38.0 + u * 16.0)))
			pivot.add_child(barb)
			# a second, shorter row so the plume has depth, not one flat fan
			var barb2 := _slab(Vector3(w * 0.72, 0.042, 0.10), barb_mat2,
				Vector3(side * w * 0.30, -0.13, side * 0.15), Vector3(0, 0, side * (46.0 + u * 14.0)))
			pivot.add_child(barb2)
		barbs.append(pivot)

	# --- the nib at the bottom: the feather is still a pen ---
	var nib := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.34, 0.52, 0.22)
	pm.left_to_right = 0.5
	nib.mesh = pm
	nib.material_override = _paper(STEEL)
	nib.position = Vector3(0, 0.02, 0)
	nib.rotation_degrees = Vector3(180, 0, 0)
	body.add_child(nib)

	# --- shoulders: one band of black cloth, so the arms have a joint ---
	var mantle := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.44
	sph.height = 0.34
	sph.radial_segments = 20
	sph.rings = 8
	mantle.mesh = sph
	mantle.material_override = _paper(INK)
	mantle.position = Vector3(0, ROBE_H - 0.06, 0)
	mantle.scale = Vector3(1.05, 0.85, 0.85)
	body.add_child(mantle)

	# --- a pale collar: the head must sit on the plume, not float over it ---
	var collar := MeshInstance3D.new()
	var ccm := CylinderMesh.new()
	ccm.top_radius = 0.34
	ccm.bottom_radius = 0.56
	ccm.height = 0.30
	ccm.radial_segments = 16
	collar.mesh = ccm
	# the collar is the neck of the plume, not a pale hat: it reads as ink
	collar.material_override = _paper(INK_SOFT)
	collar.position = Vector3(0, ROBE_H + 0.20, 0)
	body.add_child(collar)

	# --- the head: a worn eraser with a paper label ---
	head = Node3D.new()
	head.position = Vector3(0, ROBE_H + 0.58, 0)
	head.rotation_degrees = Vector3(0, -7.0, 4.0)
	body.add_child(head)
	# a real eraser is a block with its corners rubbed round and a bite out of
	# it, so the shape is cut rather than stacked: one box minus spheres
	var eraser := CSGCombiner3D.new()
	head.add_child(eraser)
	var block := CSGBox3D.new()
	block.size = Vector3(1.46, 0.86, 0.70)
	block.material = _paper(ERASER)
	eraser.add_child(block)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var rounder := CSGSphere3D.new()
				rounder.radius = 0.17 if sy > 0.0 else 0.14
				rounder.operation = CSGShape3D.OPERATION_SUBTRACTION
				rounder.position = Vector3(sx * 0.73, sy * 0.43, sz * 0.35)
				eraser.add_child(rounder)
	# and two corners have been bitten off, which is the whole point of him
	var chunk := CSGSphere3D.new()
	chunk.radius = 0.34
	chunk.operation = CSGShape3D.OPERATION_SUBTRACTION
	chunk.position = Vector3(0.74, -0.34, -0.28)
	eraser.add_child(chunk)
	var chunk2 := CSGSphere3D.new()
	chunk2.radius = 0.22
	chunk2.operation = CSGShape3D.OPERATION_SUBTRACTION
	chunk2.position = Vector3(-0.72, 0.40, -0.30)
	eraser.add_child(chunk2)
	# one thin stripe of paper down one side only: the head stays one block
	var stripe := _slab(Vector3(0.03, 0.66, 0.56), _paper(LABEL), Vector3(0.725, 0.02, 0.0))
	head.add_child(stripe)
	# a short mouth line, low on the face, so the block still reads as a head
	var mouth := _slab(Vector3(0.52, 0.075, 0.02), _paper(Color(0.02, 0.02, 0.03)),
		Vector3(-0.04, -0.22, -0.352))
	head.add_child(mouth)
	# two small pits for eyes: round holes pressed into the eraser, not squares
	for side in [-1.0, 1.0]:
		var pit := MeshInstance3D.new()
		var pcm := CylinderMesh.new()
		pcm.top_radius = 0.085
		pcm.bottom_radius = 0.085
		pcm.height = 0.03
		pcm.radial_segments = 14
		pit.mesh = pcm
		pit.material_override = _paper(Color(0.015, 0.015, 0.02))
		pit.position = Vector3(side * 0.34, 0.16, -0.348)
		pit.rotation_degrees = Vector3(90, 0, 0)
		head.add_child(pit)

	# --- arms, each a thin line of ink; the right one holds a pen nib ---
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.52, ROBE_H - 0.18, 0.02)
		arm.rotation_degrees = Vector3(0, 0, side * 12.0)
		body.add_child(arm)
		var upper := _slab(Vector3(0.13, 1.05, 0.13), _paper(INK_SOFT), Vector3(0, -0.52, 0))
		arm.add_child(upper)
		var fore := _slab(Vector3(0.11, 0.86, 0.11), _paper(INK), Vector3(side * 0.06, -1.42, 0.02),
			Vector3(0, 0, side * -8.0))
		arm.add_child(fore)
		if side > 0.0:
			arm_r = arm
			var nib2 := MeshInstance3D.new()
			var pm2 := PrismMesh.new()
			pm2.size = Vector3(0.20, 0.62, 0.14)
			pm2.left_to_right = 0.5
			nib2.mesh = pm2
			nib2.material_override = _paper(STEEL)
			nib2.position = Vector3(side * 0.10, -2.02, 0.02)
			nib2.rotation_degrees = Vector3(180, 0, 0)
			arm.add_child(nib2)
		else:
			arm_l = arm

	# --- the red line he writes with: a thin gold thread around the shaft ---
	var thread := _slab(Vector3(0.02, ROBE_H * 0.55, 0.02), _paper(GOLD, 1.1),
		Vector3(0.20, ROBE_H * 0.46, -0.20), Vector3(0, 0, 4.0))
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
		tw.tween_property(body, "position", Vector3(0.22, 0, 0), 0.06)
		tw.tween_property(body, "position", Vector3(-0.16, 0, 0), 0.07)
		tw.tween_property(body, "position", Vector3.ZERO, 0.09)


func _attack() -> void:
	if attacking:
		return
	attacking = true
	var tw := create_tween()
	tw.tween_property(arm_r, "rotation_degrees:x", -78.0, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(body, "rotation_degrees:x", -6.0, 0.20)
	tw.tween_property(arm_r, "rotation_degrees:x", 26.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(body, "rotation_degrees:x", 4.0, 0.16)
	tw.tween_property(arm_r, "rotation_degrees:x", 0.0, 0.22)
	tw.parallel().tween_property(body, "rotation_degrees:x", 0.0, 0.22)
	tw.tween_callback(func() -> void: attacking = false)


func _die() -> void:
	dead = true
	var tw := create_tween()
	for p in barbs:
		var d := Vector3(randf_range(-1.6, 1.6), randf_range(0.6, 2.2), randf_range(-1.6, 1.6))
		tw.parallel().tween_property(p, "position", p.position + d, 1.2)
		tw.parallel().tween_property(p, "scale", Vector3(0.05, 0.05, 0.05), 1.2)
	tw.parallel().tween_property(head, "position:y", head.position.y + 1.1, 1.2)
	tw.parallel().tween_property(head, "rotation_degrees:z", 78.0, 1.2)
	tw.parallel().tween_property(body, "position:y", -2.8, 1.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)


func _process(delta: float) -> void:
	t += delta
	if dead:
		return
	# the plume breathes and drifts: a feather is never still in the air
	body.position.y = sin(t * 0.9) * 0.06
	body.rotation_degrees.z = -7.0 + sin(t * 0.55) * 1.4
	for i in barbs.size():
		var p := barbs[i]
		p.rotation_degrees.y = sin(t * 1.1 + float(i) * 0.35) * 2.2
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta)
		var k := hit_flash / 0.35
		for c in body.get_children():
			var mi := c as MeshInstance3D
			if mi != null and mi.material_override is StandardMaterial3D:
				var m: StandardMaterial3D = mi.material_override
				m.emission_enabled = k > 0.02
				m.emission = Color(1, 0.35, 0.25)
				m.emission_energy_multiplier = k * 1.6
