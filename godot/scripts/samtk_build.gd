extends RefCounted
# Builder for «وصف الصمت (كتاب ياسين)»: the same silence, seen from inside.
# Where the first silence was a white plain with the sound taken out of the air,
# this one is a room: long walls, a high window, and the silences standing in it
# as doors, in shallow water, each one a thing he has to walk through.

const WALL := Color(0.255, 0.265, 0.300)
const WALL_LIT := Color(0.330, 0.340, 0.375)
const DARKWOOD := Color(0.105, 0.085, 0.075)
const PALE := Color(0.780, 0.800, 0.840)

static func build(root: Node3D) -> void:
	_environment(root)
	_floor(root)
	_walls(root)
	_window(root)
	_doors(root)
	_pages(root)


static func _environment(root: Node3D) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.055, 0.060, 0.080)
	sm.sky_horizon_color = Color(0.180, 0.190, 0.225)
	sm.ground_bottom_color = Color(0.040, 0.045, 0.060)
	sm.ground_horizon_color = Color(0.120, 0.130, 0.160)
	sm.sun_angle_max = 8.0
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.34
	e.fog_enabled = true
	e.fog_light_color = Color(0.150, 0.165, 0.200)
	e.fog_density = 0.016
	e.fog_sky_affect = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.86
	env.environment = e
	root.add_child(env)

	# the window light: a hard cold key from the far end of the room
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38, 8, 0)
	key.light_energy = 0.95
	key.light_color = Color(0.86, 0.90, 1.0)
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	key.directional_shadow_blend_splits = false
	key.directional_shadow_max_distance = 46.0
	root.add_child(key)
	var bounce := DirectionalLight3D.new()
	bounce.rotation_degrees = Vector3(-14, 196, 0)
	bounce.light_energy = 0.30
	bounce.light_color = Color(0.70, 0.74, 0.86)
	root.add_child(bounce)


static func _mat(tint: Color, rough := 0.92) -> StandardMaterial3D:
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
	# shallow water over a stone floor: the room has no dry ground in it
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 30
	var nz := 40
	var w := 46.0
	var d := 60.0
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
	fm.roughness = 0.16
	fm.metallic = 0.25
	mi.material_override = fm
	root.add_child(mi)


static func _floor_color(p: Vector3) -> Color:
	var base := Color(0.055, 0.065, 0.090)
	# the window throws a pale band down the middle of the water
	var band := 1.0 - clampf(absf(p.x) / 5.2, 0.0, 1.0)
	var far := clampf((-p.z + 4.0) / 22.0, 0.0, 1.0)
	base = base.lerp(Color(0.115, 0.135, 0.175), band * far * 0.85)
	# rings where something was dropped in, a long time ago
	var d := Vector2(p.x, p.z + 6.0).length()
	for r in [2.6, 4.1, 5.9, 7.8, 10.2]:
		var dr: float = absf(d - float(r))
		if dr < 0.12:
			base = base.lerp(Color(0.180, 0.210, 0.265), 0.7 * (1.0 - dr / 0.12))
	return base


static func _walls(root: Node3D) -> void:
	# long walls with pilasters, so the room has depth and not just fog
	var wall := _mat(WALL, 0.95)
	var lit := _mat(WALL_LIT, 0.9)
	var base := _mat(Color(0.085, 0.090, 0.110), 0.9)
	for side in [-1.0, 1.0]:
		var x: float = side * 13.0
		var w := MeshInstance3D.new()
		var wb := BoxMesh.new()
		wb.size = Vector3(0.8, 13.0, 40.0)
		w.mesh = wb
		w.material_override = wall
		w.position = Vector3(x, 6.5, -9.0)
		root.add_child(w)
		# baseboard, dark, where the wall meets the water
		var bb := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.95, 0.55, 40.0)
		bb.mesh = bm
		bb.material_override = base
		bb.position = Vector3(x, 0.27, -9.0)
		root.add_child(bb)
		# pilasters
		for i in 6:
			var z := -25.0 + float(i) * 6.4
			var p := MeshInstance3D.new()
			var pb := BoxMesh.new()
			pb.size = Vector3(1.15, 12.4, 1.0)
			p.mesh = pb
			p.material_override = lit
			p.position = Vector3(x - side * 0.20, 6.2, z)
			root.add_child(p)
	# the back wall, behind the fight
	var back := MeshInstance3D.new()
	var bkb := BoxMesh.new()
	bkb.size = Vector3(27.0, 14.0, 0.8)
	back.mesh = bkb
	back.material_override = wall
	back.position = Vector3(0, 7.0, -19.6)
	root.add_child(back)


static func _window(root: Node3D) -> void:
	# one high window: the only light in the room, and the only way out
	var at := Vector3(0, 6.2, -19.1)
	var frame := _mat(Color(0.075, 0.075, 0.090), 0.85)
	var glass := _glow(Color(0.86, 0.90, 1.0), 0.55)
	var g := MeshInstance3D.new()
	var gb := BoxMesh.new()
	gb.size = Vector3(7.2, 6.0, 0.12)
	g.mesh = gb
	g.material_override = glass
	g.position = at
	root.add_child(g)
	# the mullions: a cross, so the window reads as a window
	for s in [[Vector3(7.6, 0.34, 0.30), Vector3(0, 0, 0)], [Vector3(0.34, 6.4, 0.30), Vector3(0, 0, 0)],
			[Vector3(8.0, 0.42, 0.34), Vector3(0, 3.15, 0)], [Vector3(8.0, 0.42, 0.34), Vector3(0, -3.15, 0)],
			[Vector3(0.42, 6.8, 0.34), Vector3(-3.75, 0, 0)], [Vector3(0.42, 6.8, 0.34), Vector3(3.75, 0, 0)]]:
		var m := MeshInstance3D.new()
		var mb := BoxMesh.new()
		mb.size = s[0]
		m.mesh = mb
		m.material_override = frame
		m.position = at + Vector3(0, 0, 0.14) + (s[1] as Vector3)
		root.add_child(m)
	# the light it throws into the room
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.80, 0.86, 1.0)
	lamp.light_energy = 1.6
	lamp.omni_range = 26.0
	lamp.position = at + Vector3(0, 0, 3.0)
	root.add_child(lamp)


static func _doors(root: Node3D) -> void:
	# every silence in the book is a door standing in the water
	var wood := _mat(DARKWOOD, 0.88)
	var pale := _glow(Color(0.80, 0.85, 0.95), 0.30)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1313
	var spots := [
		[Vector3(-8.4, 0, -4.2), 22.0], [Vector3(8.8, 0, -6.6), -18.0],
		[Vector3(-10.6, 0, -11.0), 8.0], [Vector3(6.2, 0, -13.4), 30.0],
		[Vector3(-5.2, 0, -16.2), -26.0], [Vector3(11.0, 0, -1.0), 12.0],
		[Vector3(-2.4, 0, -18.0), 4.0],
	]
	for s in spots:
		var at: Vector3 = s[0]
		var yaw: float = s[1]
		var door := Node3D.new()
		door.position = at
		door.rotation_degrees = Vector3(0, yaw, 0)
		root.add_child(door)
		# the frame
		for side in [-1.0, 1.0]:
			var jamb := MeshInstance3D.new()
			var jb := BoxMesh.new()
			jb.size = Vector3(0.22, 3.6, 0.22)
			jamb.mesh = jb
			jamb.material_override = wood
			jamb.position = Vector3(side * 0.72, 1.8, 0)
			door.add_child(jamb)
		var head := MeshInstance3D.new()
		var hb := BoxMesh.new()
		hb.size = Vector3(1.66, 0.24, 0.24)
		head.mesh = hb
		head.material_override = wood
		head.position = Vector3(0, 3.68, 0)
		door.add_child(head)
		# the panel, ajar: the light behind it is the thing he cannot say
		var panel := MeshInstance3D.new()
		var pb := BoxMesh.new()
		pb.size = Vector3(1.34, 3.4, 0.10)
		panel.mesh = pb
		panel.material_override = _mat(DARKWOOD, 0.8)
		panel.position = Vector3(-0.62, 1.8, 0)
		panel.rotation_degrees = Vector3(0, rng.randf_range(18.0, 42.0), 0)
		door.add_child(panel)
		var slit := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(1.30, 3.30, 0.06)
		slit.mesh = sb
		slit.material_override = pale
		slit.position = Vector3(0, 1.78, -0.12)
		door.add_child(slit)


static func _pages(root: Node3D) -> void:
	# the manuscript, loose in the air: the book is being written while he fights
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.86, 0.86, 0.84)
	paper.roughness = 0.95
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rng := RandomNumberGenerator.new()
	rng.seed = 9797
	for i in 26:
		var page := MeshInstance3D.new()
		var qm := QuadMesh.new()
		var s := rng.randf_range(0.30, 0.62)
		qm.size = Vector2(s, s * 1.36)
		page.mesh = qm
		page.material_override = paper
		page.position = Vector3(rng.randf_range(-11.0, 11.0), rng.randf_range(0.8, 7.5), rng.randf_range(-18.0, 3.0))
		page.rotation_degrees = Vector3(rng.randf_range(-40, 40), rng.randf_range(0, 360), rng.randf_range(-30, 30))
		root.add_child(page)
		page.set_meta("anim", true)
		var tw := root.create_tween()
		tw.set_loops()
		var dur := rng.randf_range(9.0, 17.0)
		tw.tween_property(page, "position:y", page.position.y + rng.randf_range(0.7, 1.8), dur)
		tw.parallel().tween_property(page, "rotation_degrees:z", page.rotation_degrees.z + rng.randf_range(-40.0, 40.0), dur)
		tw.tween_property(page, "position:y", page.position.y, dur)
		tw.parallel().tween_property(page, "rotation_degrees:z", page.rotation_degrees.z, dur)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	st.set_color(col)
	st.add_vertex(a)
	st.set_color(col)
	st.add_vertex(b)
	st.set_color(col)
	st.add_vertex(c)
