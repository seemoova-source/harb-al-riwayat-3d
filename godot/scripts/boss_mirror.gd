extends Node3D
# «ظل المرآة» — the shadow in the mirror, the boss of «أغنية الأثير».
# Every world in that novel is a reflection of another, so the guardian is made
# of broken mirrors: a body of angled glass shards around a dark core, and a
# face that is one flat mirror with a crack across it. Nothing else on the field
# looks like it: the silhouette is a jagged crystal column, not a robe.

const BODY_H := 2.90
const GLASS := Color(0.88, 0.91, 1.0)
const GLASS_DARK := Color(0.52, 0.55, 0.70)
const CORE := Color(0.045, 0.040, 0.070)
const EDGE := Color(0.86, 0.92, 1.0)

var body: Node3D
var head: Node3D
var shards: Array[Node3D] = []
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


func _glass(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.18
	m.metallic = 0.35
	# a mirror in a dark world needs its own light or it reads as a black slab
	m.emission_enabled = true
	m.emission = Color(0.42, 0.50, 0.72)
	m.emission_energy_multiplier = 0.35
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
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

	# --- the core: a dark column the mirrors are hung on ---
	var core := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.30
	cm.bottom_radius = 0.52
	cm.height = BODY_H
	cm.radial_segments = 12
	core.mesh = cm
	core.material_override = _mat(CORE, 0.95)
	core.position = Vector3(0, BODY_H * 0.5, 0)
	body.add_child(core)

	# --- the shards: broken mirrors standing out of the core at angles ---
	var rng := RandomNumberGenerator.new()
	rng.seed = 6161
	var rows := 9
	for i in rows:
		var u := float(i) / float(rows - 1)
		var y := 0.30 + u * (BODY_H - 0.35)
		var n := 5 - int(u * 2.0)
		for k in n:
			var a := TAU * float(k) / float(n) + u * 0.7
			var size := rng.randf_range(0.45, 1.15) * (1.0 - u * 0.35)
			var shard := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(size * 0.55, size, size * 0.10)
			pm.left_to_right = rng.randf_range(0.2, 0.8)
			shard.mesh = pm
			shard.material_override = _glass(GLASS if i % 2 else GLASS_DARK)
			shard.position = Vector3(cos(a) * 0.34, y, sin(a) * 0.34)
			shard.rotation_degrees = Vector3(rng.randf_range(-24, 24), rad_to_deg(a) + 90.0, rng.randf_range(-34, 34))
			body.add_child(shard)
			shards.append(shard)

	# --- the face: one flat mirror, cracked ---
	head = Node3D.new()
	head.position = Vector3(0, BODY_H + 0.58, 0)
	body.add_child(head)
	var plate := _slab(Vector3(1.34, 1.56, 0.10), _glass(Color(0.95, 0.96, 1.0)), Vector3.ZERO, Vector3(-4.0, 0, 3.0))
	head.add_child(plate)
	# the crack: two dark lines crossing the mirror
	var crack := _slab(Vector3(1.10, 0.055, 0.02), _mat(Color(0.02, 0.02, 0.03)), Vector3(0.02, 0.10, -0.06), Vector3(0, 0, 34.0))
	head.add_child(crack)
	var crack2 := _slab(Vector3(0.62, 0.045, 0.02), _mat(Color(0.02, 0.02, 0.03)), Vector3(-0.22, -0.30, -0.06), Vector3(0, 0, -52.0))
	head.add_child(crack2)
	# a lit edge around the plate, so the mirror separates from the ether
	for e in [[Vector3(1.40, 0.05, 0.06), Vector3(0, 0.78, -0.02)], [Vector3(1.40, 0.05, 0.06), Vector3(0, -0.78, -0.02)]]:
		var edge := _slab(e[0], _glow(EDGE, 0.9), e[1])
		head.add_child(edge)

	# --- arms: two long shards, the right one longer, so the pose is not symmetric ---
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.55, BODY_H - 0.42, 0.0)
		arm.rotation_degrees = Vector3(0, 0, side * 16.0)
		body.add_child(arm)
		var blade := MeshInstance3D.new()
		var pm2 := PrismMesh.new()
		pm2.size = Vector3(0.34, 1.85 if side > 0.0 else 1.55, 0.14)
		pm2.left_to_right = 0.5
		blade.mesh = pm2
		blade.material_override = _glass(GLASS)
		blade.position = Vector3(side * 0.10, -0.86, 0)
		blade.rotation_degrees = Vector3(0, 0, 180.0)
		arm.add_child(blade)
		if side > 0.0:
			arm_r = arm
		else:
			arm_l = arm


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
		hit_flash = 0.32
		var tw := create_tween()
		tw.tween_property(body, "position", Vector3(0.16, 0, 0), 0.05)
		tw.tween_property(body, "position", Vector3(-0.12, 0, 0), 0.06)
		tw.tween_property(body, "position", Vector3.ZERO, 0.08)


func _attack() -> void:
	if attacking:
		return
	attacking = true
	var tw := create_tween()
	tw.tween_property(arm_r, "rotation_degrees:z", -96.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(head, "rotation_degrees:y", 24.0, 0.18)
	tw.tween_property(arm_r, "rotation_degrees:z", 40.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(head, "rotation_degrees:y", 0.0, 0.14)
	tw.tween_property(arm_r, "rotation_degrees:z", 16.0, 0.24)
	tw.tween_callback(func() -> void: attacking = false)


func _die() -> void:
	dead = true
	var tw := create_tween()
	for i in shards.size():
		var s: Node3D = shards[i]
		var d := Vector3(randf_range(-2.0, 2.0), randf_range(0.2, 2.6), randf_range(-2.0, 2.0))
		tw.parallel().tween_property(s, "position", s.position + d, 1.0 + float(i) * 0.02)
		tw.parallel().tween_property(s, "rotation_degrees", Vector3(randf_range(-180, 180), randf_range(-180, 180), randf_range(-180, 180)), 1.0)
	tw.parallel().tween_property(head, "position:y", head.position.y + 1.2, 1.1)
	tw.parallel().tween_property(head, "rotation_degrees:x", 82.0, 1.1)
	tw.parallel().tween_property(body, "position:y", -2.2, 1.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)


func _process(delta: float) -> void:
	t += delta
	if dead:
		return
	body.position.y = sin(t * 0.8) * 0.05
	head.rotation_degrees.z = 3.0 + sin(t * 0.6) * 2.0
	for i in shards.size():
		var s := shards[i]
		s.rotation_degrees.y += delta * (6.0 + float(i % 5) * 2.0)
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta)
		var k := hit_flash / 0.32
		for s in shards:
			var mi := s as MeshInstance3D
			if mi != null and mi.material_override is StandardMaterial3D:
				var m: StandardMaterial3D = mi.material_override
				m.emission_enabled = k > 0.02
				m.emission = Color(0.6, 0.85, 1.0)
				m.emission_energy_multiplier = k * 1.8
