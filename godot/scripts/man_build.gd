extends RefCounted
# Builder for «الورقة السوداء»: a night field of ink and stacked pages.
# Pale paper slabs carry the silhouette against a near-black sky, and the floor
# stays a readable dark slate so the dark-cloaked hero never disappears into it.

static func build(root: Node3D) -> void:
	_environment(root)
	_floor(root)
	_pages(root)
	_ink(root)
	_arch(root)
	_scraps(root)
	_lanterns(root)


static func _environment(root: Node3D) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.03, 0.03, 0.07)
	sm.sky_horizon_color = Color(0.15, 0.13, 0.23)
	sm.ground_bottom_color = Color(0.04, 0.04, 0.06)
	sm.ground_horizon_color = Color(0.11, 0.10, 0.17)
	sm.sun_angle_max = 8.0
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.34
	e.fog_enabled = true
	e.fog_light_color = Color(0.15, 0.14, 0.22)
	e.fog_density = 0.011
	e.fog_sky_affect = 0.30
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.80
	env.environment = e
	root.add_child(env)

	# a cold moon overhead, hard enough to throw the paper edges
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-42, 28, 0)
	moon.light_energy = 0.95
	moon.light_color = Color(0.76, 0.82, 1.0)
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.directional_shadow_blend_splits = false
	moon.directional_shadow_max_distance = 48.0
	root.add_child(moon)

	# one warm light from behind so the hero keeps a gold edge in the dark
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-14, 168, 0)
	rim.light_energy = 0.40
	rim.light_color = Color(1.0, 0.72, 0.44)
	root.add_child(rim)


static func _paper_material(tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = tint
	m.roughness = 0.94
	m.metallic = 0.0
	return m


static func _floor(root: Node3D) -> void:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.045
	noise.fractal_octaves = 4
	var veins := FastNoiseLite.new()
	veins.noise_type = FastNoiseLite.TYPE_SIMPLEX
	veins.frequency = 0.12
	veins.fractal_octaves = 2

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 56
	var nz := 84
	var w := 130.0
	var d := 200.0
	var stepx := w / nx
	var stepz := d / nz
	var z0 := -d * 0.72
	for iz in nz:
		for ix in nx:
			var x := -w * 0.5 + ix * stepx
			var z := z0 + iz * stepz
			var p := [
				Vector3(x, 0, z),
				Vector3(x + stepx, 0, z),
				Vector3(x + stepx, 0, z + stepz),
				Vector3(x, 0, z + stepz),
			]
			for k in 4:
				var v: Vector3 = p[k]
				v.y = _floor_h(v.x, v.z, noise)
				p[k] = v
			var c := _floor_color(p[0], veins)
			_tri(st, p[0], p[1], p[2], c)
			_tri(st, p[0], p[2], p[3], c)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _paper_material(Color(1, 1, 1))
	root.add_child(mi)


static func _floor_h(x: float, z: float, noise: FastNoiseLite) -> float:
	var h := noise.get_noise_2d(x, z) * 0.32
	# the fighting ground stays flat, the edges lift into drifts of paper
	var t := clampf((absf(x) - 8.0) / 13.0, 0.0, 1.0)
	h += t * t * 2.6
	return h


static func _floor_color(p: Vector3, veins: FastNoiseLite) -> Color:
	var n := veins.get_noise_2d(p.x * 2.2, p.z * 2.2)
	var base := Color(0.135, 0.132, 0.165).lerp(Color(0.095, 0.095, 0.125), clampf(n * 0.5 + 0.5, 0.0, 1.0))
	# thin pale veins of ink catching the moon, so the ground is never a flat sheet
	if absf(n) < 0.055:
		var k := 1.0 - absf(n) / 0.055
		base = base.lerp(Color(0.46, 0.45, 0.52), k * 0.55)
	var path := 1.0 - clampf(absf(p.x) / 6.0, 0.0, 1.0)
	return base.darkened(path * 0.10)


static func _pages(root: Node3D) -> void:
	# giant pages leaning out of the ground: pale slabs are what makes this a
	# paper world instead of a dark room
	# paper in moonlight is grey-blue, not white card: keep it well under the
	# sky's brightness so the slabs read as pages stuck in the ground
	var page_mat := _paper_material(Color(0.60, 0.62, 0.70))
	var page_dark := _paper_material(Color(0.44, 0.45, 0.53))
	var edge := StandardMaterial3D.new()
	edge.albedo_color = Color(0.92, 0.76, 0.42)
	edge.emission_enabled = true
	edge.emission = Color(0.95, 0.78, 0.42)
	edge.emission_energy_multiplier = 0.6
	edge.roughness = 0.6
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261229
	# a few clusters of pages leaning together, not a row of cards
	var clusters := [
		Vector3(-12.5, 0, -6.0), Vector3(-15.5, 0, 2.5), Vector3(-10.5, 0, 9.0),
		Vector3(12.0, 0, -10.0), Vector3(15.0, 0, -1.0), Vector3(11.5, 0, 7.0),
		Vector3(-9.0, 0, -19.0), Vector3(9.5, 0, -22.0),
	]
	for ci in clusters.size():
		var centre: Vector3 = clusters[ci]
		var count := 2 + (ci % 2)
		for j in count:
			var w := rng.randf_range(2.2, 4.2)
			var h := rng.randf_range(3.0, 6.8)
			var t := rng.randf_range(0.16, 0.30)
			var slab := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(w, h, t)
			slab.mesh = bm
			slab.material_override = page_mat if (ci + j) % 3 else page_dark
			var x := centre.x + rng.randf_range(-1.9, 1.9)
			var z := centre.z + rng.randf_range(-1.9, 1.9)
			# sunk a little, so the bottom edge disappears into the ground
			slab.position = Vector3(x, h * 0.40 - 0.25, z)
			slab.rotation_degrees = Vector3(rng.randf_range(-11, 11), rng.randf_range(-50, 50), (1.0 if x > 0 else -1.0) * rng.randf_range(6, 24))
			root.add_child(slab)
				# a gold edge on some pages: the world keeps the game's gold
			if (ci + j) % 3 == 0:
				var strip := MeshInstance3D.new()
				var sm2 := BoxMesh.new()
				sm2.size = Vector3(w * 0.98, 0.06, t * 1.06)
				strip.mesh = sm2
				strip.material_override = edge
				strip.position = Vector3(0, h * 0.5 - 0.05, 0)
				slab.add_child(strip)


static func _ink(root: Node3D) -> void:
	# pools of wet ink that mirror the moon
	var ink := StandardMaterial3D.new()
	ink.albedo_color = Color(0.015, 0.015, 0.025)
	ink.roughness = 0.07
	ink.metallic = 0.35
	var rng := RandomNumberGenerator.new()
	rng.seed = 771
	for i in 7:
		var pool := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		var r := rng.randf_range(1.3, 3.1)
		cm.top_radius = r
		cm.bottom_radius = r * 1.05
		cm.height = 0.02
		cm.radial_segments = 24
		pool.mesh = cm
		pool.material_override = ink
		pool.position = Vector3(rng.randf_range(-14.0, 14.0), 0.03, rng.randf_range(-22.0, 10.0))
		root.add_child(pool)


static func _arch(root: Node3D) -> void:
	var stone := _paper_material(Color(0.20, 0.19, 0.24))
	var sheet := StandardMaterial3D.new()
	sheet.albedo_color = Color(0.02, 0.02, 0.03)
	sheet.roughness = 0.95
	var at := Vector3(0, 0, -27.0)
	for s in [-1.0, 1.0]:
		var pil := MeshInstance3D.new()
		var pb := BoxMesh.new()
		pb.size = Vector3(1.5, 7.4, 1.5)
		pil.mesh = pb
		pil.material_override = stone
		pil.position = at + Vector3(s * 3.4, 3.7, 0)
		root.add_child(pil)
	var lintel := MeshInstance3D.new()
	var lb := BoxMesh.new()
	lb.size = Vector3(8.6, 1.1, 1.7)
	lintel.mesh = lb
	lintel.material_override = stone
	lintel.position = at + Vector3(0, 7.7, 0)
	root.add_child(lintel)
	# the black sheet hanging in the gate: the novel's own page
	var cloth := MeshInstance3D.new()
	var cb := BoxMesh.new()
	cb.size = Vector3(5.2, 6.4, 0.06)
	cloth.mesh = cb
	cloth.material_override = sheet
	cloth.position = at + Vector3(0, 4.0, 0.1)
	root.add_child(cloth)


static func _scraps(root: Node3D) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.82, 0.80, 0.76)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i in 26:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		var s := rng.randf_range(0.12, 0.34)
		qm.size = Vector2(s, s * rng.randf_range(1.0, 1.6))
		q.mesh = qm
		q.material_override = mat
		q.position = Vector3(rng.randf_range(-18.0, 18.0), rng.randf_range(0.4, 6.5), rng.randf_range(-26.0, 12.0))
		q.rotation_degrees = Vector3(0, rng.randf_range(0, 360), rng.randf_range(-40, 40))
		root.add_child(q)


static func _lanterns(root: Node3D) -> void:
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.80, 0.42)
	gold.emission_enabled = true
	gold.emission = Color(1.0, 0.78, 0.40)
	gold.emission_energy_multiplier = 3.2
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for p in [Vector3(-7.5, 2.4, -3.0), Vector3(8.0, 2.2, 2.5)]:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.76, 0.44)
		lamp.light_energy = 0.95
		lamp.omni_range = 9.0
		lamp.position = p
		root.add_child(lamp)
		var orb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.16
		sm.height = 0.32
		orb.mesh = sm
		orb.material_override = gold
		orb.position = p
		root.add_child(orb)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	st.set_color(col)
	st.add_vertex(a)
	st.set_color(col)
	st.add_vertex(b)
	st.set_color(col)
	st.add_vertex(c)
