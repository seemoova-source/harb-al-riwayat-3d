extends RefCounted
# Builder for «إثار والكتاب الذي غنّى»: the world where the book sang.
# Sound is the landscape here. Five-line staves hang in the air, notes rise off
# the ground, and the light comes from one enormous open book standing at the
# back of the arena, singing. Violet sky, magenta horizon.

static func build(root: Node3D) -> void:
	_environment(root)
	_floor(root)
	_big_book(root)
	_staves(root)
	_notes(root)
	_rings(root)
	_stands(root)
	_sheets(root)


static func _environment(root: Node3D) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.055, 0.035, 0.10)
	sm.sky_horizon_color = Color(0.34, 0.16, 0.34)
	sm.ground_bottom_color = Color(0.05, 0.035, 0.07)
	sm.ground_horizon_color = Color(0.16, 0.10, 0.20)
	sm.sun_angle_max = 9.0
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.34
	e.fog_enabled = true
	e.fog_light_color = Color(0.24, 0.14, 0.28)
	e.fog_density = 0.010
	e.fog_sky_affect = 0.40
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.82
	env.environment = e
	root.add_child(env)

	# the book is the lamp: a warm rose key from the back, and a cold violet fill
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-34, 8, 0)
	key.light_energy = 1.0
	key.light_color = Color(1.0, 0.86, 0.90)
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	key.directional_shadow_blend_splits = false
	key.directional_shadow_max_distance = 48.0
	root.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-10, 200, 0)
	fill.light_energy = 0.55
	fill.light_color = Color(0.66, 0.58, 1.0)
	root.add_child(fill)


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
	# dark stone with the stave engraved into it and lit from below
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 40
	var nz := 60
	var w := 90.0
	var d := 150.0
	var stepx := w / nx
	var stepz := d / nz
	var z0 := -d * 0.65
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
	fm.roughness = 0.88
	mi.material_override = fm
	root.add_child(mi)


static func _floor_color(p: Vector3) -> Color:
	var base := Color(0.070, 0.060, 0.085)
	# the pool of light the book throws on the ground
	var d := Vector2(p.x * 0.75, (p.z + 6.0) * 0.7).length()
	var pool := 1.0 - clampf(d / 14.0, 0.0, 1.0)
	base = base.lerp(Color(0.095, 0.068, 0.115), pool * pool * 0.45)
	# the stave engraved in the stone, catching the light
	var band := absf(fposmod(p.z + 40.0, 3.0) - 1.5)
	if band < 0.09:
		base = base.lerp(Color(0.30, 0.21, 0.38), 0.45)
	return base


static func _big_book(root: Node3D) -> void:
	# the book that sang: open, standing, taller than a house, pouring light
	var at := Vector3(0, 0, -18.5)
	var cover := _mat(Color(0.20, 0.10, 0.26), 0.7)
	var page := StandardMaterial3D.new()
	page.albedo_color = Color(0.50, 0.46, 0.58)
	page.emission_enabled = true
	page.emission = Color(0.86, 0.66, 0.90)
	page.emission_energy_multiplier = 0.10
	page.roughness = 0.85
	page.disable_fog = true
	for side in [-1.0, 1.0]:
		var board := MeshInstance3D.new()
		var bb := BoxMesh.new()
		bb.size = Vector3(4.6, 8.4, 0.45)
		board.mesh = bb
		board.material_override = cover
		board.position = at + Vector3(side * 2.15, 4.0, 0)
		board.rotation_degrees = Vector3(0, side * -18.0, side * 6.0)
		root.add_child(board)
		var leaf := MeshInstance3D.new()
		var lb := BoxMesh.new()
		lb.size = Vector3(4.2, 7.9, 0.26)
		leaf.mesh = lb
		leaf.material_override = page
		leaf.position = at + Vector3(side * 2.06, 4.1, 0.15)
		leaf.rotation_degrees = Vector3(0, side * -18.0, side * 6.0)
		root.add_child(leaf)
		# the lines of the song, drawn on the page
		for li in 7:
			var ln := MeshInstance3D.new()
			var lbb := BoxMesh.new()
			lbb.size = Vector3(3.4, 0.05, 0.03)
			ln.mesh = lbb
			ln.material_override = _glow(Color(0.42, 0.20, 0.46), 0.8)
			ln.position = Vector3(0, 2.8 - li * 0.8, 0.17)
			leaf.add_child(ln)
	# the light the book throws into the arena
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.80, 0.94)
	lamp.light_energy = 1.5
	lamp.omni_range = 20.0
	lamp.position = at + Vector3(0, 4.6, 1.6)
	root.add_child(lamp)


static func _staves(root: Node3D) -> void:
	# five-line staves hanging in the air at angles: sound made visible
	var line_mat := _glow(Color(0.78, 0.60, 0.96), 0.95)
	var sets := [
		[Vector3(-7.0, 2.6, -9.0), -18.0, 11.0],
		[Vector3(7.5, 3.4, -8.0), 14.0, 10.0],
		[Vector3(-4.5, 4.2, -13.0), -6.0, 13.0],
		[Vector3(9.0, 2.2, -3.0), 26.0, 8.0],
		[Vector3(-10.0, 2.4, -2.0), -30.0, 9.0],
		[Vector3(0.0, 5.4, -11.0), 4.0, 15.0],
	]
	for s in sets:
		var at: Vector3 = s[0]
		var yaw: float = s[1]
		var length: float = s[2]
		var holder := Node3D.new()
		holder.position = at
		holder.rotation_degrees = Vector3(0, yaw, -6.0)
		root.add_child(holder)
		for li in 5:
			var ln := MeshInstance3D.new()
			var lb := BoxMesh.new()
			lb.size = Vector3(length, 0.045, 0.045)
			ln.mesh = lb
			ln.material_override = line_mat
			ln.position = Vector3(0, li * 0.34, 0)
			holder.add_child(ln)


static func _notes(root: Node3D) -> void:
	# notes rising off the ground: a head, a stem, sometimes a beam
	var head_mat := _glow(Color(1.0, 0.92, 1.0), 1.3)
	var stem_mat := _glow(Color(0.86, 0.72, 1.0), 1.1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2323
	for i in 26:
		var note := Node3D.new()
		var s := rng.randf_range(0.34, 0.62)
		note.position = Vector3(rng.randf_range(-14.0, 14.0), rng.randf_range(0.7, 8.5), rng.randf_range(-13.0, 6.0))
		note.rotation_degrees = Vector3(0, rng.randf_range(0, 360), rng.randf_range(-18, 18))
		root.add_child(note)
		var head := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = s * 0.5
		sph.height = s * 0.72
		head.mesh = sph
		head.material_override = head_mat
		head.scale = Vector3(1.3, 0.9, 1.0)
		note.add_child(head)
		var stem := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(s * 0.11, s * 2.4, s * 0.11)
		stem.mesh = sb
		stem.material_override = stem_mat
		stem.position = Vector3(s * 0.6, s * 1.2, 0)
		note.add_child(stem)
		if i % 3 == 0:
			var flag := MeshInstance3D.new()
			var fb := BoxMesh.new()
			fb.size = Vector3(s * 1.1, s * 0.12, s * 0.08)
			flag.mesh = fb
			flag.material_override = stem_mat
			flag.position = Vector3(s * 1.1, s * 2.3, 0)
			note.add_child(flag)


static func _rings(root: Node3D) -> void:
	# the note he is singing, spreading out across the floor
	var mat := _glow(Color(0.80, 0.52, 1.0), 0.45)
	var rng := RandomNumberGenerator.new()
	rng.seed = 991
	for i in 3:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		var r := 3.2 + float(i) * 2.6
		tm.inner_radius = r
		tm.outer_radius = r + 0.07
		tm.rings = 48
		tm.ring_segments = 6
		ring.mesh = tm
		ring.material_override = mat
		ring.position = Vector3(rng.randf_range(-1.5, 1.5), 0.03, -6.5 + rng.randf_range(-1.0, 1.0))
		ring.scale = Vector3(1.0, 0.02, 0.75)
		root.add_child(ring)


static func _stands(root: Node3D) -> void:
	# music stands on the ground, so the world has furniture as well as light
	var metal := _mat(Color(0.16, 0.14, 0.19), 0.5)
	var sheet := _mat(Color(0.86, 0.84, 0.90))
	var spots := [Vector3(-8.5, 0, -5.0), Vector3(9.0, 0, -6.0), Vector3(-11.5, 0, -11.0), Vector3(11.0, 0, -11.5)]
	for at in spots:
		var pole := MeshInstance3D.new()
		var pb := CylinderMesh.new()
		pb.top_radius = 0.06
		pb.bottom_radius = 0.10
		pb.height = 1.5
		pb.radial_segments = 8
		pole.mesh = pb
		pole.material_override = metal
		pole.position = at + Vector3(0, 0.75, 0)
		root.add_child(pole)
		var desk := MeshInstance3D.new()
		var db := BoxMesh.new()
		db.size = Vector3(1.0, 0.05, 0.7)
		desk.mesh = db
		desk.material_override = metal
		desk.position = at + Vector3(0, 1.52, 0)
		desk.rotation_degrees = Vector3(-28, 0, 0)
		root.add_child(desk)
		var music := MeshInstance3D.new()
		var mb := BoxMesh.new()
		mb.size = Vector3(0.9, 0.02, 0.62)
		music.mesh = mb
		music.material_override = sheet
		music.position = at + Vector3(0, 1.56, -0.02)
		music.rotation_degrees = Vector3(-28, 0, 0)
		root.add_child(music)


static func _sheets(root: Node3D) -> void:
	# torn sheet music on the ground
	var a := _mat(Color(0.88, 0.86, 0.92))
	var b := _mat(Color(0.70, 0.68, 0.78))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4747
	for i in 24:
		var sh := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var w := rng.randf_range(0.3, 0.8)
		bm.size = Vector3(w, 0.012, w * rng.randf_range(0.7, 1.2))
		sh.mesh = bm
		sh.material_override = a if i % 4 else b
		sh.position = Vector3(rng.randf_range(-13.0, 13.0), 0.014, rng.randf_range(-13.0, 6.0))
		sh.rotation_degrees = Vector3(0, rng.randf_range(0, 360), 0)
		root.add_child(sh)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	st.set_color(col)
	st.add_vertex(a)
	st.set_color(col)
	st.add_vertex(b)
	st.set_color(col)
	st.add_vertex(c)
