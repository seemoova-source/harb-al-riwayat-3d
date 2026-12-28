extends RefCounted
# Shared builder for the Wadi al-Siraj (وادي السراج) terrain.
# Static so both the still-shot scene and the battle scene use the same place.

const STRATA := [
	Color(0.52, 0.36, 0.25),
	Color(0.61, 0.44, 0.31),
	Color(0.45, 0.30, 0.21),
	Color(0.57, 0.40, 0.27),
	Color(0.38, 0.25, 0.18),
	Color(0.66, 0.50, 0.36),
]


static func build(root: Node3D) -> void:
	_environment(root)
	_floor(root)
	_walls(root)
	_rocks(root)
	_trees(root)
	_gate(root)


static func _environment(root: Node3D) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.24, 0.33, 0.55)
	sm.sky_horizon_color = Color(0.72, 0.60, 0.46)
	sm.ground_bottom_color = Color(0.20, 0.15, 0.11)
	sm.ground_horizon_color = Color(0.62, 0.50, 0.38)
	sm.sun_angle_max = 18.0
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.32
	e.fog_enabled = true
	e.fog_light_color = Color(0.62, 0.51, 0.40)
	e.fog_density = 0.0075
	e.fog_sky_affect = 0.25
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.72
	env.environment = e
	root.add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32, 152, 0)
	sun.light_energy = 1.0
	sun.light_color = Color(1.0, 0.88, 0.72)
	sun.shadow_enabled = true
	# two cascades are plenty for one arena and cost the phone a lot less than
	# the default four; the blend pass is not worth its fill rate here either
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_blend_splits = false
	sun.directional_shadow_max_distance = 48.0
	# the shadow atlas is halved in project.godot: at 48 m the shadows read the
	# same on a phone screen and the pass costs a quarter of the fill rate
	root.add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-18, -40, 0)
	fill.light_energy = 0.25
	fill.light_color = Color(0.65, 0.72, 0.95)
	root.add_child(fill)


static func _rock_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(1, 1, 1)
	m.roughness = 0.94
	m.metallic = 0.0
	return m


static func _floor(root: Node3D) -> void:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.035
	noise.fractal_octaves = 4
	var noise2 := FastNoiseLite.new()
	noise2.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise2.frequency = 0.09
	noise2.fractal_octaves = 3

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 62
	var nz := 96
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
				v.y = _floor_h(v.x, v.z, noise, noise2)
				p[k] = v
			var c := _floor_color(p[0], noise2)
			_tri(st, p[0], p[1], p[2], c)
			_tri(st, p[0], p[2], p[3], c)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _rock_material()
	root.add_child(mi)


static func _floor_h(x: float, z: float, noise: FastNoiseLite, noise2: FastNoiseLite) -> float:
	var h := noise.get_noise_2d(x, z) * 0.5
	h += noise2.get_noise_2d(x * 1.6, z * 1.6) * 0.1
	var t := clampf((absf(x) - 7.0) / 12.0, 0.0, 1.0)
	h += t * t * 3.4
	return h


static func _floor_color(p: Vector3, noise2: FastNoiseLite) -> Color:
	var n := noise2.get_noise_2d(p.x * 3.0, p.z * 3.0)
	var base := Color(0.56, 0.41, 0.29).lerp(Color(0.44, 0.31, 0.22), clampf(n * 0.5 + 0.5, 0.0, 1.0))
	# darker grit in the middle of the path
	var path := 1.0 - clampf(absf(p.x) / 6.0, 0.0, 1.0)
	return base.darkened(path * 0.12)


static func _walls(root: Node3D) -> void:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.05
	noise.fractal_octaves = 4
	var noise2 := FastNoiseLite.new()
	noise2.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise2.frequency = 0.16
	noise2.fractal_octaves = 3
	for side in [-1, 1]:
		_wall(root, side, noise, noise2)


static func _wall(root: Node3D, side: int, noise: FastNoiseLite, noise2: FastNoiseLite) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 20
	var cols := 48
	var z_start := -84.0
	var z_len := 120.0
	var grid := []
	for r in rows + 1:
		var t := float(r) / rows
		var row := []
		for c in cols + 1:
			var z := z_start + z_len * (float(c) / cols)
			var base_x := side * (11.5 + noise.get_noise_2d(z * 0.55, 100.0) * 2.0)
			# terraces: the wall steps back in bands instead of sloping smoothly
			var band: float = floorf(t * 7.0)
			var band_f: float = t * 7.0 - band
			var step_out: float = band_f * 0.35 + band * 1.15
			var x: float = base_x + side * step_out
			x += side * noise2.get_noise_2d(z * 0.8, band * 13.0) * 0.55
			var y := t * (12.0 + noise.get_noise_2d(z * 0.45, 7.0) * 4.5)
			y += noise2.get_noise_2d(z * 2.2, y * 1.1) * 0.55
			row.append(Vector3(x, y, z))
		grid.append(row)
	for r in rows:
		for c in cols:
			var a: Vector3 = grid[r][c]
			var b: Vector3 = grid[r][c + 1]
			var d: Vector3 = grid[r + 1][c]
			var e2: Vector3 = grid[r + 1][c + 1]
			var col := _strata_color(a.y, noise2, a.z)
			if side > 0:
				_tri(st, a, d, e2, col)
				_tri(st, a, e2, b, col)
			else:
				_tri(st, a, e2, d, col)
				_tri(st, a, b, e2, col)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _rock_material()
	root.add_child(mi)


static func _strata_color(y: float, noise2: FastNoiseLite, z: float) -> Color:
	var idx := int(floor(y / 1.9 + noise2.get_noise_1d(z * 2.0) * 0.6))
	idx = ((idx % STRATA.size()) + STRATA.size()) % STRATA.size()
	var c: Color = STRATA[idx]
	var shade := 0.85 + noise2.get_noise_1d(z * 7.0) * 0.12
	return Color(c.r * shade, c.g * shade, c.b * shade)


static func _rocks(root: Node3D) -> void:
	# one MultiMesh for every rock: 46 draw calls became 1
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261222
	var placements: Array = []
	for i in 46:
		var x := rng.randf_range(-13.0, 13.0)
		var z := rng.randf_range(-74.0, 16.0)
		if absf(x) < 5.5 and z < 12.0 and z > -26.0:
			continue
		var s := rng.randf_range(0.3, 1.7)
		var h := s * rng.randf_range(1.2, 2.1)
		var c: Color = STRATA[rng.randi_range(0, STRATA.size() - 1)]
		var rot := Vector3(rng.randf_range(-10, 10), rng.randf_range(0, 360), rng.randf_range(-10, 10))
		var sc := Vector3(rng.randf_range(0.8, 1.7), rng.randf_range(0.55, 1.15), rng.randf_range(0.8, 1.7))
		placements.append({
			"pos": Vector3(x, s * 0.3, z),
			"rot": rot,
			"scale": Vector3(s * sc.x, h * 0.5 * sc.y, s * sc.z),
			"color": c.darkened(rng.randf_range(0.0, 0.18)),
		})
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 1.0
	sm.radial_segments = 6
	sm.rings = 3
	mm.mesh = sm
	mm.instance_count = placements.size()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	for i in placements.size():
		var p: Dictionary = placements[i]
		var b := Basis.from_euler(Vector3(deg_to_rad(p["rot"].x), deg_to_rad(p["rot"].y), deg_to_rad(p["rot"].z)))
		b = b.scaled(p["scale"])
		mm.set_instance_transform(i, Transform3D(b, p["pos"]))
		mm.set_instance_color(i, p["color"])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	root.add_child(mmi)


static func _trees(root: Node3D) -> void:
	# trunks and branches as two MultiMeshes instead of 32 separate meshes
	var rng := RandomNumberGenerator.new()
	rng.seed = 771122
	var trunks: Array = []
	var branches: Array = []
	for i in 8:
		var tx := rng.randf_range(-10.0, 10.0)
		if absf(tx) < 3.0:
			tx += 4.5 * signf(tx if tx != 0.0 else 1.0)
		var tz := rng.randf_range(-58.0, 10.0)
		var pos := Vector3(tx, 0, tz)
		var th := rng.randf_range(2.6, 4.4)
		trunks.append({
			"pos": pos + Vector3(0, th * 0.5, 0),
			"rot": Vector3(rng.randf_range(-5, 5), 0, rng.randf_range(-7, 7)),
			"scale": Vector3(1, th, 1),
		})
		for b in 3:
			var bl := rng.randf_range(0.9, 1.6)
			var ang := rng.randf_range(0, TAU)
			branches.append({
				"pos": Vector3(pos.x + cos(ang) * 0.28, th * rng.randf_range(0.55, 0.92), pos.z + sin(ang) * 0.28),
				"rot": Vector3(rad_to_deg(rng.randf_range(0.7, 1.2)), rad_to_deg(ang), 0),
				"scale": Vector3(1, bl, 1),
			})
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.24, 0.17, 0.12)
	wood.roughness = 0.95
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.05
	trunk_mesh.bottom_radius = 0.16
	trunk_mesh.height = 1.0
	trunk_mesh.radial_segments = 6
	var branch_mesh := CylinderMesh.new()
	branch_mesh.top_radius = 0.015
	branch_mesh.bottom_radius = 0.05
	branch_mesh.height = 1.0
	branch_mesh.radial_segments = 5
	for pair in [[trunks, trunk_mesh], [branches, branch_mesh]]:
		var list: Array = pair[0]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = pair[1]
		mm.instance_count = list.size()
		for i in list.size():
			var p: Dictionary = list[i]
			var b := Basis.from_euler(Vector3(deg_to_rad(p["rot"].x), deg_to_rad(p["rot"].y), deg_to_rad(p["rot"].z)))
			b = b.scaled(p["scale"])
			mm.set_instance_transform(i, Transform3D(b, p["pos"]))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = wood
		root.add_child(mmi)


static func _gate(root: Node3D) -> void:
	var pos := Vector3(0, 0, -34)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.46, 0.32, 0.23)
	stone.roughness = 0.92
	var stone2 := StandardMaterial3D.new()
	stone2.albedo_color = Color(0.36, 0.24, 0.17)
	stone2.roughness = 0.93
	for side in [-1, 1]:
		var pillar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.6, 7.2, 1.6)
		pillar.mesh = bm
		pillar.material_override = stone
		pillar.position = pos + Vector3(side * 3.2, 3.6, 0)
		pillar.rotation_degrees = Vector3(0, 0, side * -1.5)
		root.add_child(pillar)
		var cap := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(2.2, 0.55, 2.2)
		cap.mesh = cm
		cap.material_override = stone2
		cap.position = pos + Vector3(side * 3.2, 7.4, 0)
		root.add_child(cap)
	var lintel := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(8.4, 0.95, 1.8)
	lintel.mesh = lm
	lintel.material_override = stone2
	lintel.position = pos + Vector3(0, 7.9, 0)
	lintel.rotation_degrees = Vector3(0, 0, 1.2)
	root.add_child(lintel)
	var fallen := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(2.4, 0.7, 1.2)
	fallen.mesh = fm
	fallen.material_override = stone2
	fallen.position = pos + Vector3(-1.9, 0.35, 2.6)
	fallen.rotation_degrees = Vector3(4, 24, -3)
	root.add_child(fallen)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	st.set_color(col)
	st.set_normal(Vector3.UP)
	st.add_vertex(a)
	st.set_color(col)
	st.add_vertex(b)
	st.set_color(col)
	st.add_vertex(c)
