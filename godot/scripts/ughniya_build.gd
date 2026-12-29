extends RefCounted
# Builder for «أغنية الأثير»: the crossroads of the worlds.
# The novel is one journey through many worlds, so the arena is a dark platform
# floating in the ether with a ring of gates standing around it, each one a
# different colour, each one a place she has already been. Glass shards drift
# between them and the light comes from the gates themselves.

const GATE_COLORS := [
	Color(1.00, 0.42, 0.66),  # rose
	Color(0.36, 0.86, 1.00),  # cyan
	Color(1.00, 0.72, 0.34),  # amber
	Color(0.72, 0.44, 1.00),  # violet
	Color(0.42, 1.00, 0.62),  # green
	Color(0.44, 0.58, 1.00),  # blue
]

static func build(root: Node3D) -> void:
	_environment(root)
	_floor(root)
	_gates(root)
	_shards(root)
	_mist(root)


static func _environment(root: Node3D) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.035, 0.030, 0.070)
	sm.sky_horizon_color = Color(0.20, 0.13, 0.30)
	sm.ground_bottom_color = Color(0.03, 0.025, 0.05)
	sm.ground_horizon_color = Color(0.12, 0.09, 0.18)
	sm.sun_angle_max = 8.0
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.30
	e.fog_enabled = true
	e.fog_light_color = Color(0.18, 0.14, 0.26)
	e.fog_density = 0.012
	e.fog_sky_affect = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.80
	env.environment = e
	root.add_child(env)

	# one cold key from above, and the gates do the rest of the lighting
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-46, 20, 0)
	key.light_energy = 0.85
	key.light_color = Color(0.86, 0.88, 1.0)
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	key.directional_shadow_blend_splits = false
	key.directional_shadow_max_distance = 48.0
	root.add_child(key)
	var warm := DirectionalLight3D.new()
	warm.rotation_degrees = Vector3(-12, 190, 0)
	warm.light_energy = 0.35
	warm.light_color = Color(1.0, 0.66, 0.52)
	root.add_child(warm)


static func _mat(tint: Color, rough := 0.9) -> StandardMaterial3D:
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
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = true
	return m


static func _floor(root: Node3D) -> void:
	# a stone platform with the edge visible: this place floats in the ether
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 36
	var nz := 44
	var w := 60.0
	var d := 74.0
	var stepx := w / nx
	var stepz := d / nz
	var z0 := -d * 0.62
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
	fm.roughness = 0.85
	mi.material_override = fm
	root.add_child(mi)


static func _floor_color(p: Vector3) -> Color:
	var base := Color(0.085, 0.078, 0.105)
	# the middle is lit by the gates; the rim of the platform falls into the dark
	var d := Vector2(p.x, p.z + 5.0).length()
	var pool := 1.0 - clampf(d / 16.0, 0.0, 1.0)
	base = base.lerp(Color(0.115, 0.102, 0.145), pool * pool * 0.70)
	# a ring inlaid in the stone, under the gates
	var ring := absf(Vector2(p.x, p.z + 5.0).length() - 10.5)
	if ring < 0.10:
		base = base.lerp(Color(0.42, 0.34, 0.52), 0.5)
	return base


static func _gates(root: Node3D) -> void:
	# a ring of gates: each one a world she has been through
	var stone := _mat(Color(0.13, 0.12, 0.16), 0.8)
	var centre := Vector3(0, 0, -5.0)
	for i in GATE_COLORS.size():
		# the ring is turned half a step so no gate sits dead behind the boss
		var ang := TAU * (float(i) + 0.5) / float(GATE_COLORS.size())
		# keep the two gates beside the camera out of the shot: the fight reads
		# better with the ring open toward the player
		if cos(ang) > 0.80:
			continue
		var at := centre + Vector3(sin(ang) * 11.0, 0, cos(ang) * 11.0)
		var gate := Node3D.new()
		gate.position = at
		gate.rotation_degrees = Vector3(0, rad_to_deg(-ang), 0)
		root.add_child(gate)
		var col: Color = GATE_COLORS[i]
		# the frame: two uprights and a lintel
		for s in [-1.0, 1.0]:
			var pil := MeshInstance3D.new()
			var pb := BoxMesh.new()
			pb.size = Vector3(0.55, 6.4, 0.55)
			pil.mesh = pb
			pil.material_override = stone
			pil.position = Vector3(s * 1.9, 3.2, 0)
			gate.add_child(pil)
		var lintel := MeshInstance3D.new()
		var lb := BoxMesh.new()
		lb.size = Vector3(4.6, 0.7, 0.7)
		lintel.mesh = lb
		lintel.material_override = stone
		lintel.position = Vector3(0, 6.6, 0)
		gate.add_child(lintel)
		# the portal itself: a lit sheet of ether, and the light it throws
		var portal := MeshInstance3D.new()
		var qb := BoxMesh.new()
		qb.size = Vector3(3.5, 6.0, 0.10)
		portal.mesh = qb
		portal.material_override = _glow(col, 0.30)
		portal.position = Vector3(0, 3.2, 0)
		gate.add_child(portal)
		var lamp := OmniLight3D.new()
		lamp.light_color = col
		lamp.light_energy = 1.1
		lamp.omni_range = 13.0
		lamp.position = Vector3(0, 3.4, 1.1)
		gate.add_child(lamp)


static func _shards(root: Node3D) -> void:
	# glass drifting between the gates: the world is broken and still beautiful
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.62, 0.66, 0.82)
	glass.roughness = 0.12
	glass.metallic = 0.55
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	for i in 26:
		var shard := MeshInstance3D.new()
		var pm := PrismMesh.new()
		var s := rng.randf_range(0.35, 1.30)
		pm.size = Vector3(s * 0.5, s, s * 0.12)
		pm.left_to_right = rng.randf_range(0.25, 0.75)
		shard.mesh = pm
		shard.material_override = glass
		shard.position = Vector3(rng.randf_range(-13.0, 13.0), rng.randf_range(0.6, 7.0), rng.randf_range(-15.0, 4.0))
		shard.rotation_degrees = Vector3(rng.randf_range(-70, 70), rng.randf_range(0, 360), rng.randf_range(-40, 40))
		root.add_child(shard)
		shard.set_meta("anim", true)
		# they turn slowly, so the light keeps moving across the arena
		var tw := root.create_tween()
		tw.set_loops()
		tw.tween_property(shard, "rotation_degrees:y", shard.rotation_degrees.y + 360.0, rng.randf_range(26.0, 48.0)).from(shard.rotation_degrees.y)


static func _mist(root: Node3D) -> void:
	# low mist, so the platform edge disappears into the ether
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.50, 0.75, 0.10)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	for i in 14:
		var puff := MeshInstance3D.new()
		var qm := QuadMesh.new()
		var s := rng.randf_range(4.0, 9.0)
		qm.size = Vector2(s, s * 0.55)
		puff.mesh = qm
		puff.material_override = mat
		puff.position = Vector3(rng.randf_range(-16.0, 16.0), rng.randf_range(0.3, 1.4), rng.randf_range(-18.0, 6.0))
		root.add_child(puff)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	st.set_color(col)
	st.add_vertex(a)
	st.set_color(col)
	st.add_vertex(b)
	st.set_color(col)
	st.add_vertex(c)
