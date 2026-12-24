extends Node

# Anime hero look for the battle scene: cel-shaded materials with an outline,
# a dark armour shell over the clothes, and bone-attached armour pieces.

func build(hero: Node3D, skel: Skeleton3D) -> void:
	_apply_materials(hero)
	if skel != null:
		_dress(skel)

func _toon_tex(tex: Texture2D, tint: Color, rim := 0.35, glow := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/toon_tex.gdshader")
	if tex != null:
		m.set_shader_parameter("tex", tex)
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

func _tint_for(name: String) -> Color:
	var n := name.to_lower()
	if n.contains("mtoon_2"):
		return Color(0.10, 0.10, 0.13)
	if n.contains("transparency"):
		return Color(0.9, 0.9, 0.95)
	return Color(0.96, 0.96, 0.96)

func _apply_materials(hero: Node3D) -> void:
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
			if mat_name.to_lower().contains("transparency") and sm is StandardMaterial3D:
				var am: StandardMaterial3D = sm.duplicate()
				am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				am.cull_mode = BaseMaterial3D.CULL_DISABLED
				m.set_surface_override_material(si, am)
			else:
				var tm := _toon_tex(tex, _tint_for(mat_name), 0.45, 0.0)
				if mat_name.to_lower().contains("mtoon_2"):
					var sh := ShaderMaterial.new()
					sh.shader = load("res://shaders/shell.gdshader")
					sh.set_shader_parameter("thickness", 0.016)
					tm.next_pass.next_pass = sh
				m.set_surface_override_material(si, tm)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func _bpos(skel: Skeleton3D, name: String) -> Vector3:
	var i := skel.find_bone(name)
	if i < 0:
		return Vector3.ZERO
	return skel.get_bone_global_pose(i).origin

func _mid(skel: Skeleton3D, a: String, b: String) -> Vector3:
	return (_bpos(skel, a) + _bpos(skel, b)) * 0.5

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

func _toon(col: Color, rim := 0.35) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/toon.gdshader")
	m.set_shader_parameter("albedo", col)
	m.set_shader_parameter("rim_amount", rim * 0.5)
	m.set_shader_parameter("rim_color", Color(0.9, 0.18, 0.12))
	var ol := ShaderMaterial.new()
	ol.shader = load("res://shaders/outline.gdshader")
	ol.set_shader_parameter("width", 0.008)
	ol.set_shader_parameter("line_color", Color(0.02, 0.02, 0.03))
	m.next_pass = ol
	return m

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

func _dress(skel: Skeleton3D) -> void:
	skel.force_update_all_bone_transforms()
	var black := Color(0.09, 0.09, 0.11)
	var steel := Color(0.19, 0.19, 0.23)
	var crimson := Color(0.22, 0.02, 0.035)
	var glow := _glowmat(Color(0.95, 0.10, 0.06))
	var hh := _bpos(skel, "Head").y

	for side in ["Left", "Right"]:
		var sgn := -1.0 if side == "Left" else 1.0
		var sh := _bpos(skel, side + "Arm")
		var pd := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.135
		cm.height = 0.17
		cm.radial_segments = 6
		pd.mesh = cm
		pd.material_override = _toon(steel, 0.55)
		_attach_at(skel, side + "Shoulder", pd, sh + Vector3(sgn * 0.06, 0.03, 0), Vector3(0, 0, sgn * 118.0))
		var fa := _mid(skel, side + "ForeArm", side + "Hand")
		_attach_at(skel, side + "ForeArm", _plate(Vector3(0.10, 0.15, 0.11), black, 0.45), fa, Vector3(0, 0, sgn * 5.0))
		var gl := _plate(Vector3(0.018, 0.10, 0.018), Color.RED, 0.0)
		gl.material_override = glow
		_attach_at(skel, side + "ForeArm", gl, fa + Vector3(0, 0, 0.065), Vector3.ZERO)

	# crimson coat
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
	coat.material_override = _toon(crimson, 0.35)
	_attach_at(skel, "Hips", coat, hips + Vector3(0, -0.24, -0.02), Vector3.ZERO)

	# scarf and chest glow
	_attach_at(skel, "Neck", _plate(Vector3(0.24, 0.09, 0.21), crimson, 0.3), Vector3(0, hh - 0.20, 0.0), Vector3.ZERO)
	var sig := _plate(Vector3(0.04, 0.12, 0.02), Color.RED, 0.0)
	sig.material_override = glow
	_attach_at(skel, "Spine2", sig, Vector3(0, hh - 0.40, 0.10), Vector3.ZERO)

	# hood behind the head
	var hd := _bpos(skel, "Head")
	var hood := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.155
	hm.height = 0.32
	hm.radial_segments = 14
	hm.rings = 9
	hood.mesh = hm
	hood.material_override = _toon(Color(0.11, 0.03, 0.045), 0.55)
	_attach_at(skel, "Head", hood, hd + Vector3(0, 0.105, 0.078), Vector3(0, 0, 0))
	var peak := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.0
	pm.bottom_radius = 0.12
	pm.height = 0.20
	pm.radial_segments = 8
	peak.mesh = pm
	peak.material_override = _toon(Color(0.11, 0.03, 0.045), 0.55)
	_attach_at(skel, "Head", peak, hd + Vector3(0, 0.245, 0.075), Vector3(22, 0, 0))

	# feathered wings
	var root := Vector3(0, hh - 0.34, -0.20)
	for side in [-1.0, 1.0]:
		for i in 5:
			var a := deg_to_rad(26.0 + float(i) * 10.0)
			var ln: float = 0.70 - float(i) * 0.055
			var dirv := Vector3(side * cos(a) * 0.62, sin(a) * 1.55, 0.62).normalized()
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

func _meshes(n: Node) -> Array:
	var out := []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out += _meshes(c)
	return out
