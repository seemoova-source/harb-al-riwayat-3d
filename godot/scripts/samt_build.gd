extends RefCounted
# Builder for «وصف الصمت»: the world where sound is gone.
# Every other arena in the game is dark; this one is white, because silence here
# is not night, it is a room with the air taken out. The landscape is a pale ash
# plain with the sound itself frozen in it: organ pipes standing in a wall, rings
# of a wave stopped mid-air, and ash falling that nobody hears land.

const IVORY := Color(0.93, 0.92, 0.88)
const ASH := Color(0.80, 0.81, 0.83)
const RING := Color(0.72, 0.80, 0.90)

static func build(root: Node3D) -> void:
	_environment(root)
	_floor(root)
	_pipes(root)
	_rings(root)
	_bell(root)
	_ash(root)


static func _environment(root: Node3D) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.58, 0.62, 0.70)
	sm.sky_horizon_color = Color(0.76, 0.78, 0.83)
	sm.ground_bottom_color = Color(0.52, 0.53, 0.58)
	sm.ground_horizon_color = Color(0.74, 0.76, 0.81)
	sm.sun_angle_max = 10.0
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.42
	# thick pale fog: the far end of the plain simply stops existing
	e.fog_enabled = true
	e.fog_light_color = Color(0.68, 0.70, 0.76)
	e.fog_density = 0.014
	e.fog_sky_affect = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.88
	env.environment = e
	root.add_child(env)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-52, 24, 0)
	key.light_energy = 1.0
	key.light_color = Color(0.99, 0.99, 1.0)
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	key.directional_shadow_blend_splits = false
	key.directional_shadow_max_distance = 48.0
	root.add_child(key)
	# a cool bounce from the other side, so nothing on the plain reads as a cutout
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-16, 200, 0)
	fill.light_energy = 0.42
	fill.light_color = Color(0.78, 0.85, 1.0)
	root.add_child(fill)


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
			var col := _floor_color(a, ix, iz)
			_tri(st, a, b, c, col)
			_tri(st, a, c, dd, col)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var fm := StandardMaterial3D.new()
	fm.vertex_color_use_as_albedo = true
	fm.roughness = 0.95
	mi.material_override = fm
	root.add_child(mi)


static func _floor_color(p: Vector3, ix: int, iz: int) -> Color:
	var base := Color(0.575, 0.585, 0.615)
	# the plain darkens a little toward the camera so the hero has ground to stand on
	var near := clampf((p.z + 16.0) / 26.0, 0.0, 1.0)
	base = base.lerp(Color(0.480, 0.490, 0.520), near * 0.55)
	# frozen sound: rings in the ash around the middle of the arena
	var d := Vector2(p.x, p.z + 5.0).length()
	for r in [3.4, 4.9, 6.6, 8.5]:
		var dr: float = absf(d - float(r))
		if dr < 0.16:
			base = base.lerp(Color(0.80, 0.83, 0.88), 0.65 * (1.0 - dr / 0.16))
	# speckle: ash that has settled, deterministic so the plain is the same every run
	var h := int(absf(sin(float(ix) * 12.9898 + float(iz) * 78.233) * 43758.5453)) % 1000
	if h < 40:
		base = base.lerp(Color(0.40, 0.41, 0.45), 0.45)
	return base


static func _pipes(root: Node3D) -> void:
	# a silent organ: tall pipes standing in a wall across the back of the arena
	var ivory := _mat(IVORY, 0.55)
	var dark := _mat(Color(0.50, 0.51, 0.55), 0.7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8080
	for row in 2:
		var z := -13.0 - float(row) * 2.2
		var n := 11 - row * 2
		for i in n:
			var x := -11.0 + (22.0 / float(n - 1)) * float(i)
			var h := rng.randf_range(4.2, 11.5) * (1.0 - 0.12 * float(row))
			var r := rng.randf_range(0.34, 0.78)
			var pipe := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = r
			cm.bottom_radius = r * 1.04
			cm.height = h
			cm.radial_segments = 16
			pipe.mesh = cm
			pipe.material_override = ivory if i % 3 else dark
			pipe.position = Vector3(x, h * 0.5, z)
			root.add_child(pipe)
			# the open mouth of the pipe: a dark slot, so the wall has depth
			var slot := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(r * 1.7, h * 0.16, 0.10)
			slot.mesh = sm
			slot.material_override = _mat(Color(0.10, 0.10, 0.13), 0.95)
			slot.position = Vector3(x, h * 0.78, z + r * 0.92)
			root.add_child(slot)
	# two lone pipes close to the fight, so the wall is not just a backdrop
	for at in [Vector3(-6.4, 0, -6.2), Vector3(7.1, 0, -8.6)]:
		var p2 := MeshInstance3D.new()
		var c2 := CylinderMesh.new()
		c2.top_radius = 0.62
		c2.bottom_radius = 0.66
		c2.height = 7.6
		c2.radial_segments = 16
		p2.mesh = c2
		p2.material_override = ivory
		p2.position = at + Vector3(0, 3.8, 0)
		root.add_child(p2)


static func _rings(root: Node3D) -> void:
	# the sound wave, stopped in the air and left standing there
	var mat := _glow(RING, 0.38)
	var specs := [
		[Vector3(0, 0.9, -5.0), 2.2], [Vector3(0, 1.9, -5.0), 3.4], [Vector3(0, 3.0, -5.0), 4.7],
		[Vector3(-5.6, 0.6, -1.4), 1.6], [Vector3(-5.6, 1.3, -1.4), 2.6],
		[Vector3(6.0, 0.8, -3.2), 1.9], [Vector3(6.0, 1.7, -3.2), 3.0],
	]
	for s in specs:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = float(s[1]) - 0.11
		tm.outer_radius = float(s[1])
		tm.rings = 48
		tm.ring_segments = 6
		ring.mesh = tm
		ring.material_override = mat
		ring.position = s[0]
		root.add_child(ring)


static func _bell(root: Node3D) -> void:
	# one great bell, wrapped in cloth: the sound that was taken away
	var base := Vector3(-9.2, 0, -9.5)
	var frame := _mat(Color(0.34, 0.33, 0.35), 0.8)
	for s in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var pb := BoxMesh.new()
		pb.size = Vector3(0.36, 6.6, 0.36)
		post.mesh = pb
		post.material_override = frame
		post.position = base + Vector3(s * 1.5, 3.3, 0)
		root.add_child(post)
	var beam := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(3.6, 0.34, 0.42)
	beam.mesh = bb
	beam.material_override = frame
	beam.position = base + Vector3(0, 6.6, 0)
	root.add_child(beam)
	var bell := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.55
	cm.bottom_radius = 1.45
	cm.height = 2.5
	cm.radial_segments = 24
	bell.mesh = cm
	bell.material_override = _mat(Color(0.62, 0.60, 0.56), 0.45)
	bell.position = base + Vector3(0, 5.1, 0)
	root.add_child(bell)
	# the cloth over the bell, tied at the waist
	var cloth := MeshInstance3D.new()
	var c2 := CylinderMesh.new()
	c2.top_radius = 0.70
	c2.bottom_radius = 1.55
	c2.height = 1.9
	c2.radial_segments = 24
	cloth.mesh = c2
	cloth.material_override = _mat(Color(0.86, 0.85, 0.82), 0.95)
	cloth.position = base + Vector3(0, 4.9, 0)
	root.add_child(cloth)
	var tie := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.62
	tm.outer_radius = 0.74
	tm.rings = 24
	tm.ring_segments = 6
	tie.mesh = tm
	tie.material_override = _mat(Color(0.70, 0.69, 0.66), 0.9)
	tie.position = base + Vector3(0, 5.5, 0)
	root.add_child(tie)


static func _ash(root: Node3D) -> void:
	# ash falling through a world with no sound to fall through
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.96, 0.97, 0.98, 0.60)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.disable_fog = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i in 70:
		var flake := MeshInstance3D.new()
		var qm := QuadMesh.new()
		var s := rng.randf_range(0.03, 0.08)
		qm.size = Vector2(s, s)
		flake.mesh = qm
		flake.material_override = mat
		var x := rng.randf_range(-15.0, 15.0)
		var y := rng.randf_range(0.5, 9.0)
		var z := rng.randf_range(-18.0, 6.0)
		flake.position = Vector3(x, y, z)
		root.add_child(flake)
		flake.set_meta("anim", true)
		# a slow fall, looping: the only motion in the arena that is not a fight
		var tw := root.create_tween()
		tw.set_loops()
		var fall := rng.randf_range(7.0, 14.0)
		tw.tween_property(flake, "position:y", y - 8.0, fall).from(y)
		tw.parallel().tween_property(flake, "position:x", x + rng.randf_range(-0.9, 0.9), fall).from(x)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	st.set_color(col)
	st.add_vertex(a)
	st.set_color(col)
	st.add_vertex(b)
	st.set_color(col)
	st.add_vertex(c)
