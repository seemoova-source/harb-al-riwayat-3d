extends RefCounted
# Builder for «قلم وألم»: the writer's desk after midnight.
# The ground is a dark wooden desk lit by one lamp, and everything on it is
# oversized: an inkwell, a nib standing in the wood, stacks of letters that
# were never sent, and pages with their lines struck through. Warm lamp key,
# cold indigo sky, so the warm pool of light is what the fight happens in.

static func build(root: Node3D) -> void:
	_environment(root)
	_floor(root)
	_inkwell(root)
	_nib(root)
	_letters(root)
	_ruled_pages(root)
	_struck_pages(root)
	_lamp(root)
	_open_book(root)
	_desk_edge(root)
	_edge_papers(root)
	_scraps(root)
	_dust(root)


static func _environment(root: Node3D) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.05, 0.055, 0.10)
	sm.sky_horizon_color = Color(0.30, 0.22, 0.20)
	sm.ground_bottom_color = Color(0.07, 0.06, 0.055)
	sm.ground_horizon_color = Color(0.18, 0.14, 0.14)
	sm.sun_angle_max = 10.0
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.30
	e.fog_enabled = true
	e.fog_light_color = Color(0.20, 0.16, 0.16)
	e.fog_density = 0.010
	e.fog_sky_affect = 0.35
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.78
	env.environment = e
	root.add_child(env)

	# the desk lamp: warm, low, from the front left, and the key for the whole world
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = Vector3(-38, 34, 0)
	lamp.light_energy = 0.95
	lamp.light_color = Color(1.0, 0.91, 0.82)
	lamp.shadow_enabled = true
	lamp.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	lamp.directional_shadow_blend_splits = false
	lamp.directional_shadow_max_distance = 48.0
	root.add_child(lamp)

	# a cold counter light from the window behind: separates the silhouette
	var cold := DirectionalLight3D.new()
	cold.rotation_degrees = Vector3(-12, 196, 0)
	cold.light_energy = 0.62
	cold.light_color = Color(0.62, 0.70, 1.0)
	root.add_child(cold)


static func _mat(tint: Color, rough := 0.92) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = tint
	m.roughness = rough
	m.metallic = 0.0
	return m


static func _floor(root: Node3D) -> void:
	# dark wood grain, and a warm pool under the lamp
	var grain := FastNoiseLite.new()
	grain.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	grain.frequency = 0.028
	grain.fractal_octaves = 3
	var fine := FastNoiseLite.new()
	fine.noise_type = FastNoiseLite.TYPE_SIMPLEX
	fine.frequency = 0.22
	fine.fractal_octaves = 2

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
				v.y = _floor_h(v.x, v.z, grain)
				p[k] = v
			var c := _floor_color(p[0], grain, fine)
			_tri(st, p[0], p[1], p[2], c)
			_tri(st, p[0], p[2], p[3], c)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(Color(1, 1, 1))
	root.add_child(mi)


static func _floor_h(x: float, z: float, noise: FastNoiseLite) -> float:
	var h := noise.get_noise_2d(x, z) * 0.22
	# flat where the fight happens, lifting into the grain at the edges
	var t := clampf((absf(x) - 9.0) / 14.0, 0.0, 1.0)
	h += t * t * 2.2
	return h


static func _floor_color(p: Vector3, grain: FastNoiseLite, fine: FastNoiseLite) -> Color:
	# wood: long grain lines running away from the player, not a flat sheet
	var g := grain.get_noise_2d(p.x * 3.4, p.z * 0.35)
	var f := fine.get_noise_2d(p.x * 5.0, p.z * 1.6)
	var base := Color(0.062, 0.060, 0.070).lerp(Color(0.034, 0.033, 0.041), clampf(g * 0.5 + 0.5, 0.0, 1.0))
	base = base.lerp(Color(0.082, 0.074, 0.074), clampf(f * 0.5 + 0.5, 0.0, 1.0) * 0.30)
	# the lamp pool: the ground the fight happens on is the only lit part
	var d := Vector2(p.x * 0.9, (p.z + 5.0) * 0.95).length()
	var pool := 1.0 - clampf(d / 10.0, 0.0, 1.0)
	base = base.lerp(Color(0.125, 0.108, 0.096), pool * pool * 0.55)
	return base


static func _inkwell(root: Node3D) -> void:
	# a glass inkwell the size of a well, off to one side of the arena
	var at := Vector3(-13.2, 0, -10.2)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.055, 0.065, 0.095)
	glass.roughness = 0.18
	glass.metallic = 0.25
	var body := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 3.4
	cm.bottom_radius = 3.9
	cm.height = 4.6
	cm.radial_segments = 28
	body.mesh = cm
	body.material_override = glass
	body.position = at + Vector3(0, 2.3, 0)
	root.add_child(body)
	# the ink surface, catching the lamp
	var ink := StandardMaterial3D.new()
	ink.albedo_color = Color(0.012, 0.012, 0.02)
	ink.roughness = 0.05
	ink.metallic = 0.4
	var top := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 3.35
	tm.bottom_radius = 3.35
	tm.height = 0.06
	tm.radial_segments = 28
	top.mesh = tm
	top.material_override = ink
	top.position = at + Vector3(0, 4.55, 0)
	root.add_child(top)
	# a brass rim: the game's gold keeps the world on-model
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.92, 0.76, 0.42)
	brass.emission_enabled = true
	brass.emission = Color(0.95, 0.78, 0.42)
	brass.emission_energy_multiplier = 0.35
	brass.roughness = 0.35
	brass.metallic = 0.7
	var rim := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 3.30
	rm.outer_radius = 3.62
	rm.rings = 32
	rm.ring_segments = 12
	rim.mesh = rm
	rim.material_override = brass
	rim.position = at + Vector3(0, 4.6, 0)
	root.add_child(rim)


static func _nib(root: Node3D) -> void:
	# a steel pen nib standing in the desk like a monument, split down the middle
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.55, 0.57, 0.64)
	steel.roughness = 0.28
	steel.metallic = 0.85
	var at := Vector3(12.6, 0, -10.6)
	var nib := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(4.6, 11.0, 1.1)
	pm.left_to_right = 0.5
	nib.mesh = pm
	nib.material_override = steel
	nib.position = at + Vector3(0, 5.2, 0)
	nib.rotation_degrees = Vector3(0, -24, 6)
	root.add_child(nib)
	# the slit: a dark groove up the middle of the nib
	var slit := MeshInstance3D.new()
	var sb := BoxMesh.new()
	sb.size = Vector3(0.18, 6.0, 1.3)
	slit.mesh = sb
	slit.material_override = _mat(Color(0.03, 0.03, 0.04))
	slit.position = Vector3(0, 2.4, 0)
	nib.add_child(slit)
	# the gold band around its waist
	var band := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(3.5, 0.5, 1.25)
	band.mesh = bb
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.92, 0.76, 0.42)
	gold.emission_enabled = true
	gold.emission = Color(0.95, 0.78, 0.42)
	gold.emission_energy_multiplier = 0.5
	gold.roughness = 0.4
	gold.metallic = 0.8
	band.material_override = gold
	band.position = Vector3(0, -2.2, 0)
	nib.add_child(band)


static func _letters(root: Node3D) -> void:
	# stacks of letters that were written and never sent
	var paper := _mat(Color(0.82, 0.81, 0.78))
	var paper2 := _mat(Color(0.68, 0.67, 0.66))
	var wax := StandardMaterial3D.new()
	wax.albedo_color = Color(0.62, 0.16, 0.16)
	wax.roughness = 0.55
	var rng := RandomNumberGenerator.new()
	rng.seed = 1229
	var stacks := [
		Vector3(-10.5, 0, 5.0), Vector3(11.0, 0, 3.0), Vector3(-11.5, 0, -4.0),
		Vector3(9.5, 0, 9.0), Vector3(-9.5, 0, -11.8), Vector3(10.5, 0, -12.2),
	]
	for si in stacks.size():
		var centre: Vector3 = stacks[si]
		var n := 3 + (si % 3)
		for j in n:
			var env := MeshInstance3D.new()
			var bm := BoxMesh.new()
			var w := rng.randf_range(1.1, 1.7)
			var h := rng.randf_range(0.05, 0.09)
			bm.size = Vector3(w, h, w * 0.68)
			env.mesh = bm
			env.material_override = paper if (si + j) % 2 else paper2
			env.position = centre + Vector3(
				rng.randf_range(-0.45, 0.45),
				0.10 + j * 0.085,
				rng.randf_range(-0.45, 0.45))
			env.rotation_degrees = Vector3(0, rng.randf_range(-16, 16), 0)
			root.add_child(env)
			# the wax seal: what makes the pile read as letters and not boxes
			if j == 0:
				var seal := MeshInstance3D.new()
				var scm := CylinderMesh.new()
				scm.top_radius = 0.11
				scm.bottom_radius = 0.11
				scm.height = 0.05
				scm.radial_segments = 12
				seal.mesh = scm
				seal.material_override = wax
				seal.position = Vector3(0, h * 0.5 + 0.02, 0)
				env.add_child(seal)


static func _ruled_pages(root: Node3D) -> void:
	# pages standing on edge with their ruled lines, leaning together
	var page := _mat(Color(0.72, 0.73, 0.77))
	var rule := StandardMaterial3D.new()
	rule.albedo_color = Color(0.26, 0.29, 0.38)
	rule.roughness = 0.95
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	var spots := [
		Vector3(-10.0, 0, -11.5), Vector3(10.0, 0, -12.5), Vector3(-13.5, 0, 1.0),
		Vector3(12.5, 0, 4.5), Vector3(-8.0, 0, 4.2), Vector3(8.0, 0, 6.0),
	]
	for si in spots.size():
		var at: Vector3 = spots[si]
		var count := 2 + (si % 2)
		for j in count:
			var h := rng.randf_range(2.6, 4.8)
			var w := rng.randf_range(1.2, 1.9)
			var slab := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(w, h, 0.045)
			slab.mesh = bm
			slab.material_override = page
			var x := at.x + rng.randf_range(-1.2, 1.2)
			var z := at.z + rng.randf_range(-1.2, 1.2)
			slab.position = Vector3(x, h * 0.44, z)
			slab.rotation_degrees = Vector3(rng.randf_range(-8, 8), rng.randf_range(-40, 40), rng.randf_range(-14, 14))
			root.add_child(slab)
			# ruled lines on the page: what makes it a page and not a plank
			var lines := 6 + (j % 3)
			for li in lines:
				var ln := MeshInstance3D.new()
				var lb := BoxMesh.new()
				lb.size = Vector3(w * 0.78, 0.020, 0.02)
				ln.mesh = lb
				ln.material_override = rule
				ln.position = Vector3(0, h * 0.5 - 0.40 - li * (h * 0.13), 0.03)
				slab.add_child(ln)


static func _struck_pages(root: Node3D) -> void:
	# pages the man crossed out: pale sheets with one hard line through them
	var page := _mat(Color(0.62, 0.62, 0.67))
	var ink := StandardMaterial3D.new()
	ink.albedo_color = Color(0.02, 0.02, 0.03)
	ink.roughness = 0.9
	var rng := RandomNumberGenerator.new()
	rng.seed = 808
	for i in 9:
		var h := rng.randf_range(1.6, 2.9)
		var w := rng.randf_range(1.1, 1.8)
		var slab := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(w, h, 0.06)
		slab.mesh = bm
		slab.material_override = page
		var sx := rng.randf_range(-15.0, 15.0)
		if absf(sx) < 8.5:
			sx = signf(sx if absf(sx) > 0.01 else 1.0) * rng.randf_range(8.5, 15.0)
		slab.position = Vector3(sx, h * 0.42, rng.randf_range(-12.4, 8.0))
		slab.rotation_degrees = Vector3(rng.randf_range(-10, 10), rng.randf_range(-70, 70), rng.randf_range(-20, 20))
		root.add_child(slab)
		# the strike-through, on both faces so it reads from any side
		for zs in [0.05, -0.05]:
			var strike := MeshInstance3D.new()
			var sb := BoxMesh.new()
			sb.size = Vector3(w * 1.02, 0.13, 0.02)
			strike.mesh = sb
			strike.material_override = ink
			strike.position = Vector3(0, rng.randf_range(-0.15, 0.15), zs)
			strike.rotation_degrees = Vector3(0, 0, rng.randf_range(-22, 22))
			slab.add_child(strike)


static func _lamp(root: Node3D) -> void:
	# the desk lamp itself, high and behind the arena: the source of the warm pool
	var at := Vector3(-6.5, 6.8, -17.0)
	var shade := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.1
	cm.bottom_radius = 2.6
	cm.height = 2.0
	cm.radial_segments = 24
	shade.mesh = cm
	var shade_mat := StandardMaterial3D.new()
	shade_mat.albedo_color = Color(0.20, 0.16, 0.12)
	shade_mat.roughness = 0.6
	shade_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	shade.material_override = shade_mat
	shade.position = at
	root.add_child(shade)
	var bulb := OmniLight3D.new()
	bulb.light_color = Color(1.0, 0.80, 0.52)
	bulb.light_energy = 2.4
	bulb.omni_range = 22.0
	bulb.position = at + Vector3(0, -1.3, 0)
	root.add_child(bulb)
	var glow := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.42
	sm.height = 0.84
	glow.mesh = sm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(1.0, 0.86, 0.60)
	gm.emission_enabled = true
	gm.emission = Color(1.0, 0.84, 0.56)
	gm.emission_energy_multiplier = 3.4
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.material_override = gm
	glow.position = at + Vector3(0, -1.3, 0)
	root.add_child(glow)
	# the pole that carries it
	var pole := MeshInstance3D.new()
	var pb := CylinderMesh.new()
	pb.top_radius = 0.16
	pb.bottom_radius = 0.22
	pb.height = 9.6
	pb.radial_segments = 12
	pole.mesh = pb
	pole.material_override = _mat(Color(0.12, 0.10, 0.09), 0.5)
	pole.position = at + Vector3(2.2, -4.0, 0.4)
	root.add_child(pole)


static func _open_book(root: Node3D) -> void:
	# a book left open on the desk, the size of a table: the landmark of the world
	var at := Vector3(-11.6, 0, -9.4)
	var cover := StandardMaterial3D.new()
	cover.albedo_color = Color(0.22, 0.10, 0.10)
	cover.roughness = 0.80
	var leaf := _mat(Color(0.82, 0.81, 0.79))
	var rule := StandardMaterial3D.new()
	rule.albedo_color = Color(0.30, 0.32, 0.40)
	rule.roughness = 0.95
	for side in [-1.0, 1.0]:
		var board := MeshInstance3D.new()
		var bb := BoxMesh.new()
		bb.size = Vector3(4.4, 0.16, 6.0)
		board.mesh = bb
		board.material_override = cover
		board.position = at + Vector3(side * 2.30, 0.30, 0)
		board.rotation_degrees = Vector3(0, 12.0, side * -4.0)
		root.add_child(board)
		var pages := MeshInstance3D.new()
		var pb := BoxMesh.new()
		pb.size = Vector3(4.1, 0.22, 5.7)
		pages.mesh = pb
		pages.material_override = leaf
		pages.position = at + Vector3(side * 2.18, 0.44, 0)
		pages.rotation_degrees = Vector3(0, 12.0, side * -4.0)
		root.add_child(pages)
		for li in 11:
			var ln := MeshInstance3D.new()
			var lb := BoxMesh.new()
			lb.size = Vector3(3.5, 0.02, 0.07)
			ln.mesh = lb
			ln.material_override = rule
			ln.position = Vector3(0, 0.12, -2.4 + li * 0.46)
			pages.add_child(ln)
	var spine := MeshInstance3D.new()
	var sb := BoxMesh.new()
	sb.size = Vector3(0.5, 0.20, 6.0)
	spine.mesh = sb
	spine.material_override = cover
	spine.position = at + Vector3(0, 0.46, 0)
	spine.rotation_degrees = Vector3(0, 12.0, 0)
	root.add_child(spine)


static func _desk_edge(root: Node3D) -> void:
	# the desk has to end somewhere inside the frame: a lip across the back of the
	# arena with the dark room beyond it, so the fight happens ON a desk
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.115, 0.092, 0.078)
	wood.roughness = 0.72
	var lip := MeshInstance3D.new()
	var lb := BoxMesh.new()
	lb.size = Vector3(48.0, 0.55, 1.6)
	lip.mesh = lb
	lip.material_override = wood
	lip.position = Vector3(0, 0.20, -13.4)
	root.add_child(lip)
	# the top face catches the lamp, so the edge line reads from the play camera
	var top := MeshInstance3D.new()
	var tb := BoxMesh.new()
	tb.size = Vector3(48.0, 0.06, 1.62)
	top.mesh = tb
	var top_mat := StandardMaterial3D.new()
	top_mat.albedo_color = Color(0.20, 0.155, 0.115)
	top_mat.roughness = 0.60
	top.material_override = top_mat
	top.position = Vector3(0, 0.48, -13.4)
	root.add_child(top)
	# the side of the desk, dropping into the dark
	var side := MeshInstance3D.new()
	var sb := BoxMesh.new()
	sb.size = Vector3(48.0, 4.0, 0.5)
	side.mesh = sb
	var side_mat := StandardMaterial3D.new()
	side_mat.albedo_color = Color(0.045, 0.038, 0.036)
	side_mat.roughness = 0.9
	side.material_override = side_mat
	side.position = Vector3(0, -1.6, -14.2)
	root.add_child(side)
	# a gold inlay along the edge: the game's own line
	var inlay := MeshInstance3D.new()
	var ib := BoxMesh.new()
	ib.size = Vector3(48.0, 0.035, 0.05)
	inlay.mesh = ib
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.92, 0.76, 0.42)
	gold.emission_enabled = true
	gold.emission = Color(0.95, 0.78, 0.42)
	gold.emission_energy_multiplier = 0.7
	gold.roughness = 0.4
	inlay.material_override = gold
	inlay.position = Vector3(0, 0.51, -12.63)
	root.add_child(inlay)


static func _edge_papers(root: Node3D) -> void:
	# paper heaped along the edge of the desk and hanging over it
	var paper := _mat(Color(0.84, 0.83, 0.80))
	var paper2 := _mat(Color(0.70, 0.70, 0.72))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3131
	for i in 22:
		var sheet := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var w := rng.randf_range(0.7, 1.5)
		bm.size = Vector3(w, 0.035, w * rng.randf_range(0.7, 1.1))
		sheet.mesh = bm
		sheet.material_override = paper if i % 3 else paper2
		var z := rng.randf_range(-13.9, -11.4)
		var y := 0.55
		# some are still on the desk, some have slid over the lip
		if z < -13.1:
			y = rng.randf_range(0.30, 0.58)
		sheet.position = Vector3(rng.randf_range(-17.0, 17.0), y, z)
		sheet.rotation_degrees = Vector3(rng.randf_range(-6, 6), rng.randf_range(0, 360), rng.randf_range(-6, 6))
		root.add_child(sheet)


static func _scraps(root: Node3D) -> void:
	# torn pieces on the desk surface so the ground is never an empty grey field
	var paper := _mat(Color(0.78, 0.77, 0.76))
	var paper2 := _mat(Color(0.60, 0.60, 0.64))
	var rng := RandomNumberGenerator.new()
	rng.seed = 6161
	for i in 26:
		var bit := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var w := rng.randf_range(0.16, 0.46)
		bm.size = Vector3(w, 0.012, w * rng.randf_range(0.5, 1.4))
		bit.mesh = bm
		bit.material_override = paper if i % 4 else paper2
		bit.position = Vector3(rng.randf_range(-13.0, 13.0), 0.012, rng.randf_range(-12.0, 7.0))
		bit.rotation_degrees = Vector3(0, rng.randf_range(0, 360), 0)
		root.add_child(bit)


static func _dust(root: Node3D) -> void:
	# motes in the lamplight: the air of a room nobody has left in years
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.88, 0.74)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = 0.55
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var rng := RandomNumberGenerator.new()
	rng.seed = 9091
	for i in 34:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		var s := rng.randf_range(0.05, 0.14)
		qm.size = Vector2(s, s)
		q.mesh = qm
		q.material_override = mat
		q.position = Vector3(rng.randf_range(-16.0, 16.0), rng.randf_range(0.5, 7.0), rng.randf_range(-24.0, 10.0))
		root.add_child(q)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	st.set_color(col)
	st.add_vertex(a)
	st.set_color(col)
	st.add_vertex(b)
	st.set_color(col)
	st.add_vertex(c)
