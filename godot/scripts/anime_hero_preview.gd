extends Node3D

# Anime hero on a real humanoid base mesh: flat toon materials, inverted-hull
# outline and a rim light. Three angles: front, side, back.

var cam: Camera3D
var t := 0.0
var shots := [
	Vector3(0.0, 0.95, -4.0),
	Vector3(4.0, 0.95, 0.0),
	Vector3(0.0, 0.95, 4.0),
]

func _toon(col: Color, rim: float = 0.45) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/toon.gdshader")
	m.set_shader_parameter("albedo", col)
	m.set_shader_parameter("rim_amount", rim * 0.5)
	m.set_shader_parameter("rim_color", Color(0.9, 0.18, 0.12))
	var ol := ShaderMaterial.new()
	ol.shader = load("res://shaders/outline.gdshader")
	ol.set_shader_parameter("width", 0.010)
	ol.set_shader_parameter("line_color", Color(0.02, 0.02, 0.03))
	m.next_pass = ol
	return m

func _toon_tex(tex: Texture2D, tint: Color, rim := 0.35, glow := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/toon_tex.gdshader")
	if tex != null:
		m.set_shader_parameter("tex", tex)
	else:
		m.set_shader_parameter("tex", _flat_tex())
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("rim_amount", rim)
	m.set_shader_parameter("rim_color", Color(0.95, 0.20, 0.12))
	m.set_shader_parameter("glow", glow)
	var ol := ShaderMaterial.new()
	ol.shader = load("res://shaders/outline.gdshader")
	ol.set_shader_parameter("width", 0.008)
	ol.set_shader_parameter("line_color", Color(0.03, 0.02, 0.03))
	m.next_pass = ol
	return m

func _flat_tex() -> ImageTexture:
	var img := Image.create(4, 4, false, Image.FORMAT_RGB8)
	img.fill(Color(1, 1, 1))
	return ImageTexture.create_from_image(img)

func _tint_for(name: String) -> Color:
	var n := name.to_lower()
	if n.contains("mtoon_2"):
		return Color(0.14, 0.14, 0.18)   # clothes read as matte black
	if n.contains("transparency"):
		return Color(0.9, 0.9, 0.95)
	return Color(0.96, 0.96, 0.96)

func _tint_old(name: String) -> Color:
	var n := name.to_lower()
	if n.contains("ranger") or n.contains("superhero"):
		return Color(0.12, 0.12, 0.16)      # matte black armour
	if n.contains("regular_male") or n.contains("skin"):
		return Color(1.0, 0.93, 0.88)       # skin stays skin
	if n.contains("hair"):
		return Color(0.18, 0.14, 0.20)
	if n.contains("eyes"):
		return Color(1.0, 0.85, 0.80)
	if n.contains("cape") or n.contains("scarf"):
		return Color(0.92, 0.10, 0.12)       # crimson cloth
	if n.contains("steel"):
		return Color(0.30, 0.31, 0.36)
	if n.contains("grip"):
		return Color(0.85, 0.75, 0.65)
	return Color(0.85, 0.85, 0.90)

func _colour_for(name: String) -> Color:
	var n := name.to_lower()
	if n.contains("skin") or n.contains("face"):
		return Color(0.94, 0.78, 0.68)
	if n.contains("hair"):
		return Color(0.11, 0.09, 0.13)
	if n.contains("eye"):
		return Color(0.86, 0.22, 0.20)
	if n.contains("cape") or n.contains("scarf") or n.contains("cloth"):
		return Color(0.40, 0.045, 0.075)
	if n.contains("steel") or n.contains("metal"):
		return Color(0.52, 0.55, 0.60)
	if n.contains("grip"):
		return Color(0.10, 0.08, 0.06)
	if n.contains("ranger") or n.contains("male") or n.contains("superhero"):
		return Color(0.135, 0.135, 0.175)
	return Color(0.30, 0.30, 0.34)


func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.10, 0.11, 0.14)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.58, 0.68)
	e.ambient_light_energy = 2.2
	e.glow_enabled = true
	env.environment = e
	add_child(env)

	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.96, 0.90)
	key.light_energy = 3.2
	key.rotation_degrees = Vector3(-30, 40, 0)
	add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.55, 0.70, 1.0)
	rim.light_energy = 2.6
	rim.rotation_degrees = Vector3(-14, 200, 0)
	add_child(rim)

	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 12)
	floor_mesh.mesh = pm
	floor_mesh.material_override = _toon(Color(0.13, 0.13, 0.16), 0.0)
	floor_mesh.position = Vector3(0, 0, 0)
	add_child(floor_mesh)

	var scene: PackedScene = load("res://assets/models/anime_hero.glb")
	var hero := scene.instantiate()
	add_child(hero)
	var aabb := AABB()
	var first := true
	for mi in _meshes(hero):
		var mm := mi as MeshInstance3D
		if mm.mesh == null:
			continue
		var b: AABB = mm.global_transform * mm.mesh.get_aabb()
		aabb = b if first else aabb.merge(b)
		first = false
	print("HERO AABB ", aabb)
	if aabb.size.y > 0.01:
		hero.scale = Vector3.ONE * (1.8 / aabb.size.y)
	var skel := _find_skel(hero)
	if skel != null:
		_setup_idle(hero, skel)
		_dress(skel)
	var ap := _find_ap(hero)
	if ap != null:
		var clips := ap.get_animation_list()
		print("CLIPS: ", clips)
		var pick := ""
		for n in clips:
			if String(n).to_lower().contains("idle"):
				pick = String(n)
				break
		if pick == "" and clips.size() > 0:
			pick = String(clips[0])
		if pick != "":
			print("PLAYING(skipped for pose): ", pick)
	for mi in _meshes(hero):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for si in m.mesh.get_surface_count():
			var sm = m.mesh.surface_get_material(si)
			var mat_name := ""
			var tex: Texture2D = null
			if sm is StandardMaterial3D:
				mat_name = sm.resource_name
				tex = sm.albedo_texture
			if mat_name == "":
				mat_name = m.name
			var g := 0.0
			if mat_name.to_lower().contains("steel"):
				g = 0.10
			if mat_name.to_lower().contains("transparency") and sm is StandardMaterial3D:
				var am: StandardMaterial3D = sm.duplicate()
				am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				am.albedo_color = Color(1, 1, 1, 1)
				am.cull_mode = BaseMaterial3D.CULL_DISABLED
				am.no_depth_test = false
				mi.set_surface_override_material(si, am)
			else:
				var tm := _toon_tex(tex, _tint_for(mat_name), 0.45, g)
				if mat_name.to_lower().contains("mtoon_2"):
					var sh := ShaderMaterial.new()
					sh.shader = load("res://shaders/shell.gdshader")
					sh.set_shader_parameter("thickness", 0.016)
					tm.next_pass.next_pass = sh
				mi.set_surface_override_material(si, tm)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	if skel != null:
		_armour(skel)

	cam = Camera3D.new()
	cam.fov = 33.0
	cam.position = shots[0]
	add_child(cam)
	cam.look_at(Vector3(0, 0.95, 0))


func _setup_idle(hero: Node3D, skel: Skeleton3D) -> void:
	# reuse the retarget pipeline from battle3d: the model ships no clips of its own
	var src_scene: PackedScene = load("res://assets/models/ual/AnimationLibrary_Godot_Standard.gltf")
	if src_scene == null:
		print("NO SRC LIB")
		return
	var src := src_scene.instantiate()
	add_child(src)
	src.position = Vector3(50, -40, 0)
	for m in _meshes(src):
		(m as MeshInstance3D).visible = false
	var src_skel := _find_skel(src)
	var rt = load("res://scripts/retarget3d.gd").new()
	add_child(rt)
	rt.setup(src_skel, skel)
	var ap := _find_ap(src)
	if ap != null:
		var clips := ap.get_animation_list()
		print("SRC CLIPS: ", clips.size())
		var pick := "Idle"
		if not ap.has_animation(pick) and clips.size() > 0:
			pick = String(clips[0])
		ap.play(pick)
		print("IDLE: ", pick)

func _bpos(skel: Skeleton3D, name: String) -> Vector3:
	var i := skel.find_bone(name)
	if i < 0:
		return Vector3.ZERO
	return skel.get_bone_global_pose(i).origin

func _attach_at(skel: Skeleton3D, bone: String, node: Node3D, world_pos: Vector3, rot_deg: Vector3) -> void:
	var bi := skel.find_bone(bone)
	if bi < 0:
		return
	var bg := skel.get_bone_global_pose(bi)
	var ba := BoneAttachment3D.new()
	ba.bone_name = bone
	skel.add_child(ba)
	var want := Transform3D(Basis.from_euler(Vector3(deg_to_rad(rot_deg.x), deg_to_rad(rot_deg.y), deg_to_rad(rot_deg.z))), world_pos)
	node.transform = bg.affine_inverse() * want
	ba.add_child(node)

func _plate(size: Vector3, col: Color, rim := 0.35) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _toon(col, rim)
	return mi

func _glowmat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 1.5
	return m

func _armour(skel: Skeleton3D) -> void:
	skel.force_update_all_bone_transforms()
	var dark := Color(0.105, 0.105, 0.135)
	var steel := Color(0.24, 0.25, 0.29)
	var red := Color(0.85, 0.07, 0.05)
	var glow := _glowmat(red)


func _mid(skel: Skeleton3D, a: String, b: String) -> Vector3:
	return (_bpos(skel, a) + _bpos(skel, b)) * 0.5

func _dress(skel: Skeleton3D) -> void:
	skel.force_update_all_bone_transforms()
	var black := Color(0.09, 0.09, 0.11)
	var steel := Color(0.19, 0.19, 0.23)
	var crimson := Color(0.34, 0.028, 0.05)
	var glow := _glowmat(Color(0.95, 0.10, 0.06))
	var hh := _bpos(skel, "Head").y

	# pauldrons and bracers
	for side in ["Left", "Right"]:
		var sgn := -1.0 if side == "Left" else 1.0
		var sh := _bpos(skel, side + "Arm")
		var pd := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.115
		cm.height = 0.14
		cm.radial_segments = 6
		pd.mesh = cm
		pd.material_override = _toon(steel, 0.55)
		_attach_at(skel, side + "Shoulder", pd, sh + Vector3(sgn * 0.06, 0.03, 0), Vector3(0, 0, sgn * 118.0))
		var fa := _mid(skel, side + "ForeArm", side + "Hand")
		_attach_at(skel, side + "ForeArm", _plate(Vector3(0.10, 0.15, 0.11), black, 0.45), fa, Vector3(0, 0, sgn * 5.0))
		var gl := _plate(Vector3(0.018, 0.10, 0.018), Color.RED, 0.0)
		gl.material_override = glow
		_attach_at(skel, side + "ForeArm", gl, fa + Vector3(0, 0, 0.065), Vector3.ZERO)

	# crimson scarf at the neck and a glow line down the chest
	_attach_at(skel, "Neck", _plate(Vector3(0.24, 0.09, 0.21), crimson, 0.3), Vector3(0, hh - 0.20, 0.0), Vector3.ZERO)
	# chest plate and crimson coat
	_attach_at(skel, "Spine2", _plate(Vector3(0.26, 0.24, 0.18), black, 0.55), Vector3(0, hh - 0.36, 0.01), Vector3.ZERO)
	var hips := _bpos(skel, "Hips")
	var coat := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.20
	cy.bottom_radius = 0.28
	cy.height = 0.46
	cy.radial_segments = 12
	cy.cap_top = false
	cy.cap_bottom = false
	coat.mesh = cy
	coat.material_override = _toon(Color(0.22, 0.02, 0.035), 0.35)
	_attach_at(skel, "Hips", coat, hips + Vector3(0, -0.28, -0.02), Vector3.ZERO)

	# wings
	var root := Vector3(0, hh - 0.40, -0.16)
	for side in [-1.0, 1.0]:
		for i in 8:
			var a := deg_to_rad(10.0 + float(i) * 8.0)
			var ln: float = 0.62 - float(i) * 0.045
			var dirv := Vector3(side * cos(a) * 0.75, sin(a) * 0.75, -0.95).normalized()
			var x := dirv.cross(Vector3(0, 0, 1)).normalized()
			var zz := x.cross(dirv).normalized()
			var bs := Basis(x, dirv, zz)
			var fe := MeshInstance3D.new()
			var bm2 := BoxMesh.new()
			bm2.size = Vector3(0.055, ln, 0.018)
			fe.mesh = bm2
			fe.material_override = _toon(Color(0.11, 0.11, 0.14), 0.35)
			_attach_at(skel, "Spine2", fe, root + dirv * (ln * 0.5) + Vector3(side * 0.04, 0, 0), Vector3.ZERO)
			fe.transform = fe.transform * Transform3D(bs, Vector3.ZERO)
			var tip := MeshInstance3D.new()
			var bm3 := BoxMesh.new()
			bm3.size = Vector3(0.05, 0.07, 0.02)
			tip.mesh = bm3
			tip.material_override = glow
			_attach_at(skel, "Spine2", tip, root + dirv * (ln + 0.02) + Vector3(side * 0.04, 0, 0), Vector3.ZERO)
			tip.transform = tip.transform * Transform3D(bs, Vector3.ZERO)

	var sig := _plate(Vector3(0.04, 0.12, 0.02), Color.RED, 0.0)
	sig.material_override = glow
	_attach_at(skel, "Spine2", sig, Vector3(0, hh - 0.40, 0.10), Vector3.ZERO)

func _find_skel(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var r := _find_skel(c)
		if r != null:
			return r
	return null

func _point(skel: Skeleton3D, bone: String, child: String, target: Vector3) -> void:
	var bi := skel.find_bone(bone)
	var ci := skel.find_bone(child)
	if bi < 0 or ci < 0:
		return
	var gb := skel.get_bone_global_rest(bi)
	var gc := skel.get_bone_global_rest(ci)
	var cur := (gc.origin - gb.origin).normalized()
	var q_skel := Quaternion(cur, target.normalized())
	var q_local := (gb.basis.inverse() * Basis(q_skel) * gb.basis).get_rotation_quaternion()
	skel.set_bone_pose_rotation(bi, q_local)
	print("POSE ", bone, " cur=", cur, " target=", target.normalized())

func _w2s(skel: Skeleton3D, v: Vector3) -> Vector3:
	return (skel.global_transform.basis.inverse() * v).normalized()

func _pose(skel: Skeleton3D) -> void:
	print("SKEL XFORM: ", skel.global_transform)
	# wide battle stance, arms down and slightly forward, knees soft
	var arms := [["upperarm_l", "lowerarm_l", Vector3(-0.45, -1.0, 0.10)],
		["upperarm_r", "lowerarm_r", Vector3(0.45, -1.0, 0.10)],
		["lowerarm_l", "hand_l", Vector3(-0.18, -1.0, 0.30)],
		["lowerarm_r", "hand_r", Vector3(0.18, -1.0, 0.30)],
		["thigh_l", "calf_l", Vector3(-0.12, -1.0, 0.06)],
		["thigh_r", "calf_r", Vector3(0.12, -1.0, 0.06)],
		["calf_l", "foot_l", Vector3(-0.06, -1.0, -0.20)],
		["calf_r", "foot_r", Vector3(0.06, -1.0, -0.20)]]
	for a in arms:
		_point(skel, a[0], a[1], _w2s(skel, a[2]))

func _find_ap(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var r := _find_ap(c)
		if r != null:
			return r
	return null

func _meshes(n: Node) -> Array:
	var out: Array = []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out.append_array(_meshes(c))
	return out

func _process(dt: float) -> void:
	t += dt
	var idx := 0
	if t >= 2.0:
		idx = 2
	elif t >= 1.0:
		idx = 1
	cam.position = cam.position.lerp(shots[idx], minf(1.0, dt * 9.0))
	cam.look_at(Vector3(0, 0.95, 0))
	if t >= 3.0:
		get_tree().quit()
