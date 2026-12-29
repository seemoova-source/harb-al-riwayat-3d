extends RefCounted
# Builder for «عهد الأبدية»: the eternal covenant, after the chain is broken.
# The novel ends in a green dawn over a world of iron and branch, so the arena is
# an iron vault that has cracked open: ribs of iron arching over the fight, dead
# iron trees growing out of the floor, and green light coming through everything.

const IRON := Color(0.085, 0.095, 0.090)
const IRON_LIT := Color(0.155, 0.170, 0.160)
const GREEN := Color(0.35, 1.00, 0.62)

static func build(root: Node3D) -> void:
	_environment(root)
	_floor(root)
	_ribs(root)
	_trees(root)
	_rubble(root)
	_motes(root)


static func _environment(root: Node3D) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.020, 0.055, 0.048)
	sm.sky_horizon_color = Color(0.105, 0.250, 0.185)
	sm.ground_bottom_color = Color(0.020, 0.040, 0.036)
	sm.ground_horizon_color = Color(0.070, 0.170, 0.130)
	sm.sun_angle_max = 8.0
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.28
	e.fog_enabled = true
	e.fog_light_color = Color(0.040, 0.115, 0.090)
	e.fog_density = 0.009
	e.fog_sky_affect = 0.50
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.72
	env.environment = e
	root.add_child(env)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-48, 14, 0)
	key.light_energy = 0.80
	key.light_color = Color(0.72, 1.0, 0.84)
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	key.directional_shadow_blend_splits = false
	key.directional_shadow_max_distance = 46.0
	root.add_child(key)
	# the green dawn itself: a low light from the far end of the vault
	var dawn := DirectionalLight3D.new()
	dawn.rotation_degrees = Vector3(-8, 186, 0)
	dawn.light_energy = 0.55
	dawn.light_color = Color(0.45, 1.0, 0.70)
	root.add_child(dawn)


static func _mat(tint: Color, rough := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = rough
	return m


static func _glow(tint: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.emission_enabled = true
	m.emission = tint
	m.emission_energy_multiplier = energy
	m.disable_fog = true
	return m


static func _floor(root: Node3D) -> void:
	# a floor of iron plates, cracked open, with the green coming up through it
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 32
	var nz := 40
	var w := 52.0
	var d := 66.0
	var stepx := w / nx
	var stepz := d / nz
	var z0 := -d * 0.60
	for iz in nz:
		for ix in nx:
			var x := -w * 0.5 + ix * stepx
			var z := z0 + iz * stepz
			var a := Vector3(x, 0, z)
			var b := Vector3(x + stepx, 0, z)
			var c := Vector3(x + stepx, 0, z + stepz)
			var dd := Vector3(x, 0, z + stepz)
			var col := _floor_color(a)
			_tri(st, a, b, c, col)
			_tri(st, a, c, dd, col)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var fm := StandardMaterial3D.new()
	fm.vertex_color_use_as_albedo = true
	fm.roughness = 0.55
	fm.metallic = 0.45
	mi.material_override = fm
	root.add_child(mi)


static func _floor_color(p: Vector3) -> Color:
	var base := Color(0.070, 0.082, 0.078)
	# the plates: a faint grid, so the floor is built and not poured
	var gx := absf(fmod(p.x + 0.25, 2.4) - 1.2)
	var gz := absf(fmod(p.z + 0.25, 2.4) - 1.2)
	if gx > 1.08 or gz > 1.08:
		base = base.lerp(Color(0.016, 0.022, 0.020), 0.95)
	# the crack: a green seam running out from the middle
	var crack := absf(p.x - sin(p.z * 0.18) * 2.4)
	if crack < 0.16:
		base = base.lerp(Color(0.18, 0.62, 0.38), 0.85 * (1.0 - crack / 0.16))
	# and the light pooling at the far end, where the dawn comes in
	var far := clampf((-p.z - 4.0) / 18.0, 0.0, 1.0)
	base = base.lerp(Color(0.075, 0.210, 0.150), far * far * 0.50)
	return base


static func _ribs(root: Node3D) -> void:
	# iron ribs arching over the arena: the vault that cracked open
	var iron := _mat(IRON, 0.6)
	var lit := _mat(IRON_LIT, 0.45)
	for r in 4:
		var z := -20.0 + float(r) * 7.0
		var radius := 11.0 - float(r) * 0.6
		var segs := 13
		for i in segs:
			var u0 := PI * float(i) / float(segs)
			var u1 := PI * float(i + 1) / float(segs)
			var a := Vector3(-cos(u0) * radius, sin(u0) * radius * 0.95, z)
			var b := Vector3(-cos(u1) * radius, sin(u1) * radius * 0.95, z)
			var mid := (a + b) * 0.5
			var seg_len := a.distance_to(b)
			var rib := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(seg_len * 1.02, 0.46, 0.62)
			rib.mesh = bm
			rib.material_override = lit if i % 2 == 0 else iron
			rib.position = mid
			rib.rotation_degrees = Vector3(0, 0, rad_to_deg(atan2(b.y - a.y, b.x - a.x)))
			root.add_child(rib)
		# the top of every arch carries a green lamp: the covenant still burns
		var lamp := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.26
		sm.height = 0.52
		lamp.mesh = sm
		lamp.material_override = _glow(GREEN, 1.4)
		lamp.position = Vector3(0, radius * 0.95 + 0.30, z)
		root.add_child(lamp)


static func _trees(root: Node3D) -> void:
	# dead iron trees: the branch of the novel's last song, grown out of metal
	var iron := _mat(IRON, 0.55)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var spots := [Vector3(-9.6, 0, -3.0), Vector3(9.8, 0, -6.0), Vector3(-11.5, 0, -13.0), Vector3(7.4, 0, -15.5), Vector3(-4.0, 0, -17.5)]
	for at in spots:
		var trunk_h := rng.randf_range(2.6, 4.4)
		var trunk := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.09
		cm.bottom_radius = 0.34
		cm.height = trunk_h
		cm.radial_segments = 8
		trunk.mesh = cm
		trunk.material_override = iron
		trunk.position = at + Vector3(0, trunk_h * 0.5, 0)
		root.add_child(trunk)
		# branches: straight iron, no leaves, and a green bud at every tip
		for i in 4:
			var ang := TAU * float(i) / 4.0 + rng.randf_range(-0.3, 0.3)
			var up := rng.randf_range(0.35, 0.75)
			var len_b := rng.randf_range(1.1, 2.0)
			var dir := Vector3(cos(ang), up, sin(ang)).normalized()
			var br := MeshInstance3D.new()
			var bb := BoxMesh.new()
			bb.size = Vector3(0.10, len_b, 0.10)
			br.mesh = bb
			br.material_override = iron
			br.position = at + Vector3(0, trunk_h * 0.82, 0) + dir * (len_b * 0.5)
			br.rotation_degrees = Vector3(rad_to_deg(atan2(dir.z, dir.y)), rad_to_deg(ang), 0)
			root.add_child(br)
			var bud := MeshInstance3D.new()
			var bsm := SphereMesh.new()
			bsm.radius = 0.075
			bsm.height = 0.15
			bud.mesh = bsm
			bud.material_override = _glow(GREEN, 1.2)
			bud.position = at + Vector3(0, trunk_h * 0.82, 0) + dir * len_b
			root.add_child(bud)


static func _rubble(root: Node3D) -> void:
	# broken plates of the vault floor, lying where they fell
	var iron := _mat(IRON_LIT, 0.6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 606
	for i in 14:
		var slab := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var w := rng.randf_range(0.5, 1.7)
		bm.size = Vector3(w, rng.randf_range(0.06, 0.16), w * rng.randf_range(0.5, 1.2))
		slab.mesh = bm
		slab.material_override = iron
		slab.position = Vector3(rng.randf_range(-11.0, 11.0), rng.randf_range(0.04, 0.12), rng.randf_range(-17.0, 4.0))
		slab.rotation_degrees = Vector3(rng.randf_range(-8, 8), rng.randf_range(0, 360), rng.randf_range(-8, 8))
		root.add_child(slab)


static func _motes(root: Node3D) -> void:
	# green motes rising: the covenant breathing
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 1.0, 0.72, 0.75)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.disable_fog = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 818
	for i in 48:
		var mote := MeshInstance3D.new()
		var qm := QuadMesh.new()
		var s := rng.randf_range(0.035, 0.085)
		qm.size = Vector2(s, s)
		mote.mesh = qm
		mote.material_override = mat
		var x := rng.randf_range(-12.0, 12.0)
		var y := rng.randf_range(0.4, 7.0)
		var z := rng.randf_range(-18.0, 5.0)
		mote.position = Vector3(x, y, z)
		root.add_child(mote)
		mote.set_meta("anim", true)
		var tw := root.create_tween()
		tw.set_loops()
		var dur := rng.randf_range(6.0, 12.0)
		tw.tween_property(mote, "position:y", y + rng.randf_range(1.5, 3.5), dur)
		tw.parallel().tween_property(mote, "position:x", x + rng.randf_range(-0.8, 0.8), dur)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	st.set_color(col)
	st.add_vertex(a)
	st.set_color(col)
	st.add_vertex(b)
	st.set_color(col)
	st.add_vertex(c)
