extends RefCounted
# Builder for «حكاية نوح والهدهد»: the market where days are bought and sold.
# The novel is a night market with a clock in the middle of it and a hoopoe that
# keeps landing on things, so the arena is that square: stalls and lanterns down
# both sides, a clock tower at the far end, and brass gears left in the mud.

const WOOD := Color(0.115, 0.085, 0.070)
const CLOTH_A := Color(0.400, 0.140, 0.130)
const CLOTH_B := Color(0.180, 0.230, 0.330)
const BRASS := Color(0.520, 0.390, 0.160)
const WARM := Color(1.00, 0.72, 0.36)

static func build(root: Node3D) -> void:
	_environment(root)
	_floor(root)
	_stalls(root)
	_lanterns(root)
	_tower(root)
	_gears(root)
	_birds(root)


static func _environment(root: Node3D) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.030, 0.035, 0.075)
	sm.sky_horizon_color = Color(0.180, 0.130, 0.150)
	sm.ground_bottom_color = Color(0.030, 0.028, 0.035)
	sm.ground_horizon_color = Color(0.120, 0.095, 0.100)
	sm.sun_angle_max = 8.0
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.26
	e.fog_enabled = true
	e.fog_light_color = Color(0.150, 0.110, 0.115)
	e.fog_density = 0.013
	e.fog_sky_affect = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.84
	env.environment = e
	root.add_child(env)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-50, 18, 0)
	key.light_energy = 0.55
	key.light_color = Color(0.62, 0.68, 0.95)
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	key.directional_shadow_blend_splits = false
	key.directional_shadow_max_distance = 46.0
	root.add_child(key)
	# the market is lit by its own lanterns, not by the sky
	var warm := DirectionalLight3D.new()
	warm.rotation_degrees = Vector3(-18, 168, 0)
	warm.light_energy = 0.42
	warm.light_color = Color(1.0, 0.72, 0.45)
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
	m.disable_fog = true
	return m


static func _floor(root: Node3D) -> void:
	# cobbles, wet from the night, with the lantern light pooled on them
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 34
	var nz := 40
	var w := 50.0
	var d := 62.0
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
			var col := _floor_color(a, ix, iz)
			_tri(st, a, b, c, col)
			_tri(st, a, c, dd, col)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var fm := StandardMaterial3D.new()
	fm.vertex_color_use_as_albedo = true
	fm.roughness = 0.30
	fm.metallic = 0.15
	mi.material_override = fm
	root.add_child(mi)


static func _floor_color(p: Vector3, ix: int, iz: int) -> Color:
	var base := Color(0.085, 0.075, 0.078)
	# cobbles: an offset grid, so the stones are not a checkerboard
	var ox := 0.55 if iz % 2 == 0 else 0.0
	var gx := absf(fmod(p.x + ox, 1.1) - 0.55)
	var gz := absf(fmod(p.z, 1.1) - 0.55)
	if gx > 0.50 or gz > 0.50:
		base = base.lerp(Color(0.040, 0.036, 0.040), 0.85)
	else:
		var h := int(absf(sin(float(ix) * 7.13 + float(iz) * 3.71) * 9137.0)) % 100
		base = base.lerp(Color(0.120, 0.105, 0.100), float(h) / 100.0 * 0.5)
	# the middle of the square is where the lanterns meet
	var d := Vector2(p.x * 0.8, (p.z + 4.0) * 0.5).length()
	var pool := 1.0 - clampf(d / 13.0, 0.0, 1.0)
	base = base.lerp(Color(0.230, 0.160, 0.110), pool * pool * 0.55)
	return base


static func _stalls(root: Node3D) -> void:
	# stalls down both sides of the square: four posts, a cloth roof, a counter
	var wood := _mat(WOOD, 0.9)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2929
	for side in [-1.0, 1.0]:
		for i in 4:
			var at := Vector3(side * 8.6, 0, -3.0 - float(i) * 4.2)
			var stall := Node3D.new()
			stall.position = at
			stall.rotation_degrees = Vector3(0, -side * 14.0, 0)
			root.add_child(stall)
			for px in [-1.0, 1.0]:
				for pz in [-1.0, 1.0]:
					var post := MeshInstance3D.new()
					var pb := BoxMesh.new()
					pb.size = Vector3(0.14, 2.4, 0.14)
					post.mesh = pb
					post.material_override = wood
					post.position = Vector3(px * 1.15, 1.2, pz * 0.85)
					stall.add_child(post)
			# the awning: a cloth sheet, tilted, in two colours
			var roof := MeshInstance3D.new()
			var rb := BoxMesh.new()
			rb.size = Vector3(2.7, 0.06, 2.1)
			roof.mesh = rb
			roof.material_override = _mat(CLOTH_A if i % 2 == 0 else CLOTH_B, 0.95)
			roof.position = Vector3(0, 2.42, 0)
			roof.rotation_degrees = Vector3(-8.0, 0, side * 5.0)
			stall.add_child(roof)
			# the counter, with goods on it: small boxes, warm colours
			var counter := MeshInstance3D.new()
			var cb := BoxMesh.new()
			cb.size = Vector3(2.3, 0.12, 1.0)
			counter.mesh = cb
			counter.material_override = wood
			counter.position = Vector3(0, 1.02, 0.2)
			stall.add_child(counter)
			for k in 4:
				var good := MeshInstance3D.new()
				var gb := BoxMesh.new()
				gb.size = Vector3(rng.randf_range(0.14, 0.30), rng.randf_range(0.10, 0.26), rng.randf_range(0.14, 0.30))
				good.mesh = gb
				good.material_override = _mat(Color(rng.randf_range(0.35, 0.75), rng.randf_range(0.22, 0.50), rng.randf_range(0.15, 0.35)), 0.85)
				good.position = Vector3(-0.9 + float(k) * 0.6, 1.16, 0.2 + rng.randf_range(-0.15, 0.15))
				stall.add_child(good)
			# a lantern on the corner of every awning
			var lamp := MeshInstance3D.new()
			var lm := BoxMesh.new()
			lm.size = Vector3(0.24, 0.34, 0.24)
			lamp.mesh = lm
			lamp.material_override = _glow(WARM, 1.5)
			lamp.position = Vector3(1.15, 2.05, 0.85)
			stall.add_child(lamp)
			var li := OmniLight3D.new()
			li.light_color = WARM
			li.light_energy = 1.3
			li.omni_range = 7.5
			li.position = Vector3(1.15, 2.0, 0.85)
			stall.add_child(li)


static func _lanterns(root: Node3D) -> void:
	# strings of lanterns across the square, on wires
	var wire := _mat(Color(0.06, 0.06, 0.07), 0.9)
	for row in 3:
		var z := -6.0 - float(row) * 4.6
		var w := MeshInstance3D.new()
		var wb := BoxMesh.new()
		wb.size = Vector3(19.0, 0.035, 0.035)
		w.mesh = wb
		w.material_override = wire
		w.position = Vector3(0, 5.0 - float(row) * 0.3, z)
		root.add_child(w)
		for i in 7:
			var x := -8.4 + float(i) * 2.8
			var lamp := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.16
			sm.height = 0.42
			lamp.mesh = sm
			lamp.material_override = _glow(WARM if i % 3 else Color(1.0, 0.55, 0.30), 1.6)
			lamp.position = Vector3(x, 4.62 - float(row) * 0.3, z)
			root.add_child(lamp)


static func _tower(root: Node3D) -> void:
	# the clock tower: the thing the whole novel is counting down to
	var at := Vector3(0, 0, -18.0)
	var stone := _mat(Color(0.170, 0.155, 0.150), 0.9)
	var brass := _mat(BRASS, 0.45)
	var body := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(5.4, 15.0, 3.6)
	body.mesh = bb
	body.material_override = stone
	body.position = at + Vector3(0, 7.5, 0)
	root.add_child(body)
	# the roof
	var roof := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.0
	rm.bottom_radius = 3.6
	rm.height = 3.0
	rm.radial_segments = 4
	roof.mesh = rm
	roof.material_override = _mat(Color(0.140, 0.100, 0.095), 0.9)
	roof.position = at + Vector3(0, 16.5, 0)
	roof.rotation_degrees = Vector3(0, 45.0, 0)
	root.add_child(roof)
	# the face: a pale disc with a brass ring, and the hands
	var face := MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = 2.15
	fm.bottom_radius = 2.15
	fm.height = 0.22
	fm.radial_segments = 40
	face.mesh = fm
	face.material_override = _glow(Color(0.92, 0.88, 0.74), 0.55)
	face.position = at + Vector3(0, 10.4, 1.9)
	face.rotation_degrees = Vector3(90.0, 0, 0)
	root.add_child(face)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.15
	tm.outer_radius = 2.45
	tm.rings = 36
	tm.ring_segments = 8
	ring.mesh = tm
	ring.material_override = brass
	ring.position = at + Vector3(0, 10.4, 1.9)
	ring.rotation_degrees = Vector3(90.0, 0, 0)
	root.add_child(ring)
	# hour marks
	for i in 12:
		var a := TAU * float(i) / 12.0
		var mark := MeshInstance3D.new()
		var mb := BoxMesh.new()
		mb.size = Vector3(0.10, 0.34, 0.05)
		mark.mesh = mb
		mark.material_override = _mat(Color(0.10, 0.09, 0.08), 0.9)
		mark.position = at + Vector3(sin(a) * 1.80, 10.4 + cos(a) * 1.80, 2.02)
		mark.rotation_degrees = Vector3(0, 0, -rad_to_deg(a))
		root.add_child(mark)
	# the hands, frozen a little before the hour
	for h in [[1.35, 0.14, 40.0], [1.85, 0.09, -70.0]]:
		var hand := MeshInstance3D.new()
		var hb := BoxMesh.new()
		hb.size = Vector3(float(h[1]), float(h[0]), 0.06)
		hand.mesh = hb
		hand.material_override = _mat(Color(0.07, 0.06, 0.06), 0.85)
		var ang := deg_to_rad(float(h[2]))
		hand.position = at + Vector3(sin(ang) * float(h[0]) * 0.5, 10.4 + cos(ang) * float(h[0]) * 0.5, 2.06)
		hand.rotation_degrees = Vector3(0, 0, -float(h[2]))
		root.add_child(hand)


static func _gears(root: Node3D) -> void:
	# brass gears out of the workshop, leaning where they were dropped
	var brass := _mat(BRASS, 0.42)
	var spots := [[Vector3(-6.0, 0, -1.6), 0.9, 22.0], [Vector3(6.6, 0, -9.4), 1.2, -18.0], [Vector3(-9.0, 0, -12.0), 1.4, 12.0]]
	for s in spots:
		var at: Vector3 = s[0]
		var r: float = s[1]
		var g := Node3D.new()
		g.position = at + Vector3(0, r * 0.9, 0)
		g.rotation_degrees = Vector3(90.0 - 14.0, float(s[2]), 0)
		root.add_child(g)
		var rim := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r * 0.80
		tm.outer_radius = r
		tm.rings = 24
		tm.ring_segments = 6
		rim.mesh = tm
		rim.material_override = brass
		g.add_child(rim)
		# teeth
		for i in 12:
			var a := TAU * float(i) / 12.0
			var tooth := MeshInstance3D.new()
			var tb := BoxMesh.new()
			tb.size = Vector3(r * 0.22, r * 0.20, r * 0.24)
			tooth.mesh = tb
			tooth.material_override = brass
			tooth.position = Vector3(cos(a) * r, sin(a) * r, 0)
			tooth.rotation_degrees = Vector3(0, 0, rad_to_deg(a))
			g.add_child(tooth)
		# spokes and a hub
		for i in 4:
			var a2 := TAU * float(i) / 4.0
			var spoke := MeshInstance3D.new()
			var sb := BoxMesh.new()
			sb.size = Vector3(r * 0.16, r * 1.6, r * 0.12)
			spoke.mesh = sb
			spoke.material_override = brass
			spoke.rotation_degrees = Vector3(0, 0, rad_to_deg(a2))
			g.add_child(spoke)
		var hub := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = r * 0.22
		cm.bottom_radius = r * 0.22
		cm.height = r * 0.30
		cm.radial_segments = 12
		hub.mesh = cm
		hub.material_override = brass
		hub.rotation_degrees = Vector3(90.0, 0, 0)
		g.add_child(hub)


static func _birds(root: Node3D) -> void:
	# hoopoes: small, on the awning edges and the wires, with their crest up
	var body := _mat(Color(0.560, 0.380, 0.220), 0.85)
	var crest := _mat(Color(0.150, 0.130, 0.140), 0.85)
	var spots := [[Vector3(-7.4, 2.62, -5.0), 40.0], [Vector3(7.6, 2.62, -9.2), -140.0], [Vector3(2.2, 4.78, -10.6), 170.0]]
	for s in spots:
		var at: Vector3 = s[0]
		var bird := Node3D.new()
		bird.position = at
		bird.rotation_degrees = Vector3(0, float(s[1]), 0)
		root.add_child(bird)
		var b := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.13
		sm.height = 0.30
		b.mesh = sm
		b.material_override = body
		b.scale = Vector3(1.0, 0.85, 1.5)
		bird.add_child(b)
		var head := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 0.085
		hm.height = 0.17
		head.mesh = hm
		head.material_override = body
		head.position = Vector3(0, 0.10, -0.17)
		bird.add_child(head)
		# the beak, long and thin, and the crest fanned open
		var beak := MeshInstance3D.new()
		var km := CylinderMesh.new()
		km.top_radius = 0.0
		km.bottom_radius = 0.022
		km.height = 0.16
		km.radial_segments = 5
		beak.mesh = km
		beak.material_override = crest
		beak.position = Vector3(0, 0.09, -0.30)
		beak.rotation_degrees = Vector3(-90.0, 0, 0)
		bird.add_child(beak)
		for i in 4:
			var f := MeshInstance3D.new()
			var fb := BoxMesh.new()
			fb.size = Vector3(0.02, 0.15, 0.03)
			f.mesh = fb
			f.material_override = crest
			f.position = Vector3(0, 0.20, -0.12 + float(i) * 0.035)
			f.rotation_degrees = Vector3(-22.0 + float(i) * 16.0, 0, 0)
			bird.add_child(f)
		# the tail
		var tail := MeshInstance3D.new()
		var tb := BoxMesh.new()
		tb.size = Vector3(0.16, 0.03, 0.22)
		tail.mesh = tb
		tail.material_override = crest
		tail.position = Vector3(0, 0.02, 0.24)
		tail.rotation_degrees = Vector3(-14.0, 0, 0)
		bird.add_child(tail)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	st.set_color(col)
	st.add_vertex(a)
	st.set_color(col)
	st.add_vertex(b)
	st.set_color(col)
	st.add_vertex(c)
