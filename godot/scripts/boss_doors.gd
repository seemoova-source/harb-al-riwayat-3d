extends Node3D
# «باب الصمت» — the silence he chose, boss of «وصف الصمت (كتاب ياسين)».
# In that book every silence is a door he walks through, so the guardian is made
# of doors: a body of door panels leaning against each other, a small door for a
# face with a keyhole where the mouth would be, and a cold light behind it that
# only shows through the keyhole and the gaps between the panels.

const BODY_H := 2.70
const WOOD := Color(0.115, 0.090, 0.078)
const WOOD_LIT := Color(0.200, 0.165, 0.140)
const EDGE := Color(0.72, 0.80, 0.95)
const COLD := Color(0.62, 0.76, 1.0)

var body: Node3D
var head: Node3D
var face_door: Node3D
var arm_r: Node3D
var arm_l: Node3D
var panels: Array[Node3D] = []
var key_glow: MeshInstance3D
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

	# --- the light behind the doors: the only thing that leaks out of them ---
	var inner := OmniLight3D.new()
	inner.light_color = COLD
	inner.light_energy = 2.2
	inner.omni_range = 6.0
	inner.position = Vector3(0, BODY_H * 0.55, -0.35)
	body.add_child(inner)

	# --- the body: door panels standing against each other, not a robe ---
	var specs := [
		[Vector3(1.30, 2.55, 0.12), Vector3(-0.42, 0.0, 0.06), Vector3(0, -26.0, 4.0)],
		[Vector3(1.20, 2.30, 0.12), Vector3(0.46, 0.0, -0.04), Vector3(0, 24.0, -5.0)],
		[Vector3(0.95, 2.70, 0.12), Vector3(0.02, 0.0, -0.30), Vector3(0, 4.0, 2.0)],
		[Vector3(1.05, 1.90, 0.12), Vector3(-0.30, 0.0, 0.42), Vector3(0, -48.0, 6.0)],
		[Vector3(0.90, 2.10, 0.12), Vector3(0.34, 0.0, 0.40), Vector3(0, 46.0, -6.0)],
	]
	for i in specs.size():
		var s: Array = specs[i]
		var panel := _slab(s[0], _mat(WOOD if i % 2 else WOOD_LIT, 0.9), (s[1] as Vector3) + Vector3(0, BODY_H * 0.5 - 0.10, 0), s[2])
		body.add_child(panel)
		panels.append(panel)
		# a lit edge on the top of every panel, so the stack has a readable outline
		var w: Vector3 = s[0]
		var edge := _slab(Vector3(w.x, 0.045, w.z + 0.02), _glow(EDGE, 0.55),
			(s[1] as Vector3) + Vector3(0, BODY_H - 0.10, 0), s[2])
		body.add_child(edge)

	# the light behind them leaks out through the seams: the body glows in lines
	for i in 4:
		var sx := -0.34 + float(i) * 0.24
		var seam := _slab(Vector3(0.035, 2.10 + float(i % 2) * 0.35, 0.03), _glow(COLD, 0.85),
			Vector3(sx, BODY_H * 0.48, 0.34), Vector3(0, 6.0 * float(i) - 9.0, 0))
		body.add_child(seam)

	# --- the head: a small door, ajar, with the keyhole where the mouth is ---
	head = Node3D.new()
	head.position = Vector3(0, BODY_H + 0.42, 0)
	body.add_child(head)
	var hood := _slab(Vector3(1.02, 1.26, 0.16), _mat(WOOD, 0.9), Vector3(0, 0, -0.10))
	head.add_child(hood)
	face_door = Node3D.new()
	face_door.position = Vector3(-0.49, 0, 0.0)
	head.add_child(face_door)
	face_door.add_child(_slab(Vector3(0.94, 1.16, 0.09), _mat(WOOD_LIT, 0.85), Vector3(0.47, 0, 0.06)))
	# the keyhole: a lit cold spot, the only eye or mouth it has
	key_glow = _slab(Vector3(0.21, 0.30, 0.04), _glow(COLD, 2.6), Vector3(0.47, -0.04, 0.12))
	face_door.add_child(key_glow)
	face_door.add_child(_slab(Vector3(0.055, 0.20, 0.05), _mat(Color(0.02, 0.02, 0.03)), Vector3(0.47, -0.20, 0.12)))
	# the lit frame of the head door
	head.add_child(_slab(Vector3(1.10, 0.05, 0.18), _glow(EDGE, 0.35), Vector3(0, 0.66, -0.08)))

	# --- arms: two narrow panels, swung out, so the silhouette is wide ---
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.52, BODY_H - 0.30, 0.0)
		arm.rotation_degrees = Vector3(0, 0, side * 44.0)
		body.add_child(arm)
		arm.add_child(_slab(Vector3(0.34, 1.55 if side > 0.0 else 1.32, 0.10), _mat(WOOD_LIT, 0.88), Vector3(0, -0.78, 0)))
		arm.add_child(_slab(Vector3(0.36, 0.04, 0.12), _glow(EDGE, 0.30), Vector3(0, -1.56 if side > 0.0 else -1.33, 0)))
		if side > 0.0:
			arm_r = arm
		else:
			arm_l = arm

	# a dark pool under it, in the water
	var shade := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(3.4, 3.4)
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
		tw.tween_property(body, "position", Vector3(0.15, 0, 0), 0.05)
		tw.tween_property(body, "position", Vector3(-0.11, 0, 0), 0.06)
		tw.tween_property(body, "position", Vector3.ZERO, 0.08)


func _attack() -> void:
	if attacking:
		return
	attacking = true
	# it does not swing an arm: the face door opens, and the cold comes out
	var tw := create_tween()
	tw.tween_property(face_door, "rotation_degrees:y", 68.0, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(arm_r, "rotation_degrees:z", -78.0, 0.20)
	tw.tween_property(face_door, "rotation_degrees:y", 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(arm_r, "rotation_degrees:z", 44.0, 0.14)
	tw.tween_property(arm_r, "rotation_degrees:z", 44.0, 0.22)
	tw.tween_callback(func() -> void: attacking = false)


func _die() -> void:
	dead = true
	var tw := create_tween()
	# the doors fall open, one after another
	for i in panels.size():
		var p: Node3D = panels[i]
		tw.parallel().tween_property(p, "rotation_degrees:x", 84.0 + float(i) * 3.0, 1.0 + float(i) * 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(p, "position:y", 0.35, 1.0 + float(i) * 0.12)
	tw.parallel().tween_property(head, "rotation_degrees:x", 76.0, 1.2)
	tw.parallel().tween_property(head, "position:y", 0.55, 1.2)
	tw.parallel().tween_property(arm_r, "rotation_degrees:z", 96.0, 1.2)
	tw.parallel().tween_property(arm_l, "rotation_degrees:z", -96.0, 1.2)


func _process(delta: float) -> void:
	t += delta
	if dead:
		return
	body.position.y = sin(t * 0.7) * 0.045
	head.rotation_degrees.y = sin(t * 0.37) * 7.0
	head.rotation_degrees.z = sin(t * 0.53) * 2.0
	face_door.rotation_degrees.y += sin(t * 1.6) * 0.08
	for i in panels.size():
		var p: Node3D = panels[i]
		p.rotation_degrees.z = p.rotation_degrees.z + sin(t * 0.9 + float(i)) * 0.04
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta)
		var k := hit_flash / 0.30
		var m: StandardMaterial3D = (key_glow.material_override as StandardMaterial3D)
		m.emission_energy_multiplier = 1.6 + k * 4.0
