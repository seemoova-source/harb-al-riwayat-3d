extends Node

# Procedural anime hero built on the existing Mixamo skeleton.
# Every part is rigid-attached to a bone (no skinning), so the retargeted
# animations drive it exactly like the old mesh did.

const SKIN := Color(0.62, 0.37, 0.22)
const HAIR := Color(0.07, 0.06, 0.10)
const CLOTH := Color(0.09, 0.09, 0.12)
const ARMOR := Color(0.17, 0.17, 0.21)
const CRIMSON := Color(0.36, 0.04, 0.06)

var _t := 0.0
var _tail: Node3D = null
var _tail_base := Transform3D.IDENTITY

func build(hero: Node3D, skel: Skeleton3D) -> void:
	if skel == null:
		return
	skel.force_update_all_bone_transforms()
	_body(skel)
	_face(skel)
	_gear(skel)

func _process(dt: float) -> void:
	_t += dt
	if _tail != null:
		_tail.transform = _tail_base * Transform3D(Basis(Vector3.RIGHT, sin(_t * 1.7) * 0.07), Vector3.ZERO)

# ---------- helpers ----------

func _bpos(skel: Skeleton3D, bone: String) -> Vector3:
	var i := skel.find_bone(bone)
	if i < 0:
		return Vector3.ZERO
	return skel.get_bone_global_pose(i).origin

func _attach_xf(skel: Skeleton3D, bone: String, node: Node3D, xf: Transform3D) -> void:
	var bi := skel.find_bone(bone)
	if bi < 0:
		return
	var bg := skel.get_bone_global_pose(bi)
	var ba := BoneAttachment3D.new()
	ba.bone_name = bone
	skel.add_child(ba)
	node.transform = bg.affine_inverse() * xf
	ba.add_child(node)

func _toon(col: Color, rim := 0.35) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/toon.gdshader")
	m.set_shader_parameter("albedo", col)
	m.set_shader_parameter("rim_amount", rim * 0.5)
	m.set_shader_parameter("rim_color", Color(0.92, 0.20, 0.13))
	var ol := ShaderMaterial.new()
	ol.shader = load("res://shaders/outline.gdshader")
	ol.set_shader_parameter("width", 0.009)
	ol.set_shader_parameter("line_color", Color(0.02, 0.02, 0.03))
	m.next_pass = ol
	return m

func _glow(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 2.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func _seg(skel: Skeleton3D, bone: String, a: Vector3, b: Vector3, ra: float, rb: float, mat: Material, radial := 10) -> MeshInstance3D:
	var dir := b - a
	var ln := dir.length()
	if ln < 0.001:
		return null
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = ra
	cm.top_radius = rb
	cm.height = ln
	cm.radial_segments = radial
	cm.cap_top = true
	cm.cap_bottom = true
	mi.mesh = cm
	mi.material_override = mat
	var y := dir.normalized()
	var ref := Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var x := ref.cross(y).normalized()
	var z := x.cross(y).normalized()
	_attach_xf(skel, bone, mi, Transform3D(Basis(x, y, z), (a + b) * 0.5))
	return mi

func _ell(skel: Skeleton3D, bone: String, c: Vector3, r: Vector3, mat: Material, seg := 20) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = seg
	sm.rings = int(seg * 0.6)
	mi.mesh = sm
	mi.material_override = mat
	_attach_xf(skel, bone, mi, Transform3D(Basis.IDENTITY, c))
	mi.scale = r
	return mi

func _box(skel: Skeleton3D, bone: String, c: Vector3, size: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	var bs := Basis.from_euler(Vector3(deg_to_rad(rot.x), deg_to_rad(rot.y), deg_to_rad(rot.z)))
	_attach_xf(skel, bone, mi, Transform3D(bs, c))
	return mi

func _cone(skel: Skeleton3D, bone: String, c: Vector3, r: float, h: float, mat: Material, rot := Vector3.ZERO, seg := 8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = seg
	mi.mesh = cm
	mi.material_override = mat
	var bs := Basis.from_euler(Vector3(deg_to_rad(rot.x), deg_to_rad(rot.y), deg_to_rad(rot.z)))
	_attach_xf(skel, bone, mi, Transform3D(bs, c))
	return mi

func _feather(len: float, w: float) -> ArrayMesh:
	var v := PackedVector3Array([
		Vector3(-w * 0.5, 0.0, 0.0), Vector3(w * 0.5, 0.0, 0.0),
		Vector3(-w * 0.42, len * 0.55, 0.0), Vector3(w * 0.42, len * 0.55, 0.0),
		Vector3(-w * 0.16, len * 0.92, 0.0), Vector3(w * 0.16, len * 0.92, 0.0),
		Vector3(0.0, len, 0.0)])
	var n := PackedVector3Array()
	for i in v.size():
		n.append(Vector3(0, 0, 1))
	var idx := PackedInt32Array([0, 1, 3, 0, 3, 2, 2, 3, 5, 2, 5, 4, 4, 5, 6])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, _toon(HAIR, 0.5))
	return m

# ---------- body ----------

func _flat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func _body(skel: Skeleton3D) -> void:
	var skin := _flat(SKIN)
	var cloth := _toon(CLOTH, 0.3)
	var armor := _toon(ARMOR, 0.5)
	var hips := _bpos(skel, "Hips")
	var sp1 := _bpos(skel, "Spine1")
	var sp2 := _bpos(skel, "Spine2")
	var neck := _bpos(skel, "Neck")
	var head := _bpos(skel, "Head")

	_seg(skel, "Neck", neck - Vector3(0, 0.04, 0), head + Vector3(0, 0.02, 0), 0.040, 0.036, skin)
	var hc := head + Vector3(0, 0.105, 0.010)
	_ell(skel, "Head", hc, Vector3(0.084, 0.122, 0.093), skin, 24)
	_ell(skel, "Head", hc + Vector3(0, -0.052, -0.006), Vector3(0.060, 0.058, 0.070), skin, 18)
	for s in [-1.0, 1.0]:
		_ell(skel, "Head", hc + Vector3(s * 0.082, -0.006, 0.012), Vector3(0.014, 0.026, 0.020), skin, 10)

	_seg(skel, "Spine", hips + Vector3(0, 0.02, 0), sp1, 0.118, 0.135, cloth, 12)
	_seg(skel, "Spine2", sp1, sp2 + Vector3(0, 0.03, 0), 0.135, 0.150, cloth, 12)
	_seg(skel, "Spine2", sp2, neck, 0.150, 0.105, cloth, 12)
	_box(skel, "Spine2", sp2 + Vector3(0, 0.040, -0.048), Vector3(0.205, 0.175, 0.085), armor, Vector3(-6, 0, 0))

	for side in ["Left", "Right"]:
		var sgn := -1.0 if side == "Left" else 1.0
		var sh := _bpos(skel, side + "Arm")
		var el := _bpos(skel, side + "ForeArm")
		var wr := _bpos(skel, side + "Hand")
		_ell(skel, side + "Arm", sh, Vector3(0.055, 0.055, 0.055), cloth, 12)
		_seg(skel, side + "Arm", sh, el, 0.056, 0.046, cloth)
		_ell(skel, side + "ForeArm", el, Vector3(0.042, 0.042, 0.042), cloth, 10)
		_seg(skel, side + "ForeArm", el, wr, 0.048, 0.036, cloth)
		var hdir := (wr - el).normalized()
		_ell(skel, side + "Hand", wr + hdir * 0.045, Vector3(0.030, 0.050, 0.024), skin, 10)
		var hip := _bpos(skel, side + "UpLeg")
		var kn := _bpos(skel, side + "Leg")
		var an := _bpos(skel, side + "Foot")
		_ell(skel, side + "UpLeg", hip, Vector3(0.072, 0.072, 0.072), cloth, 12)
		_seg(skel, side + "UpLeg", hip, kn, 0.086, 0.066, cloth)
		_ell(skel, side + "Leg", kn, Vector3(0.058, 0.058, 0.058), cloth, 10)
		_seg(skel, side + "Leg", kn, an, 0.066, 0.048, cloth)
		_box(skel, side + "Foot", an + Vector3(0, -0.045, -0.035), Vector3(0.095, 0.10, 0.235), armor, Vector3(4, 0, 0))
		_cone(skel, side + "Shoulder", sh + Vector3(sgn * 0.015, 0.030, 0.0), 0.082, 0.105, armor, Vector3(0, 0, sgn * 14.0), 7)
		_box(skel, side + "ForeArm", (el + wr) * 0.5, Vector3(0.085, 0.16, 0.085), armor)
		_box(skel, side + "ForeArm", (el + wr) * 0.5 + Vector3(0, 0, -0.048), Vector3(0.014, 0.11, 0.012), _glow(Color(0.95, 0.12, 0.07)))

# ---------- face ----------

func _face(skel: Skeleton3D) -> void:
	var head := _bpos(skel, "Head")
	var hc := head + Vector3(0, 0.105, 0.010)
	var hair := _toon(HAIR, 0.55)
	_ell(skel, "Head", hc + Vector3(0, 0.020, 0.030), Vector3(0.090, 0.118, 0.090), hair, 20)
	var spikes := [
		Vector3(-0.055, 0.115, 0.010), Vector3(0.0, 0.128, 0.012), Vector3(0.055, 0.115, 0.010),
		Vector3(-0.080, 0.085, 0.030), Vector3(0.080, 0.085, 0.030),
		Vector3(-0.040, 0.100, 0.075), Vector3(0.040, 0.100, 0.075), Vector3(0.0, 0.105, 0.090),
		Vector3(-0.070, 0.055, 0.080), Vector3(0.070, 0.055, 0.080),
		Vector3(-0.030, 0.070, 0.100), Vector3(0.030, 0.070, 0.100)]
	var k := 0
	for sp in spikes:
		var tilt := -18.0 - float(k % 3) * 8.0
		var yaw := float(k - 6) * 6.0
		_cone(skel, "Head", hc + sp + Vector3(0, 0.045, 0), 0.030, 0.16 + float(k % 2) * 0.05, hair, Vector3(tilt, yaw, 0), 6)
		k += 1
	var fm := StandardMaterial3D.new()
	fm.albedo_texture = load("res://assets/textures/face_anime.png")
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	fm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var mi := MeshInstance3D.new()
	mi.mesh = _face_patch(0.150, 0.148, 0.030)
	mi.material_override = fm
	_attach_xf(skel, "Head", mi, Transform3D(Basis.IDENTITY, hc + Vector3(0, -0.004, -0.100)))

func _face_patch(w: float, h: float, bulge: float) -> ArrayMesh:
	var nx := 12
	var ny := 12
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	for j in ny + 1:
		for i in nx + 1:
			var u := float(i) / float(nx) * 2.0 - 1.0
			var v := float(j) / float(ny) * 2.0 - 1.0
			var z := bulge * (u * u + v * v) * 0.5
			verts.append(Vector3(u * w * 0.5, -v * h * 0.5, z))
			uvs.append(Vector2((u + 1.0) * 0.5, (v + 1.0) * 0.5))
			norms.append(Vector3(0, 0, -1))
	for j in ny:
		for i in nx:
			var a := j * (nx + 1) + i
			idx.append(a)
			idx.append(a + 1)
			idx.append(a + nx + 1)
			idx.append(a + 1)
			idx.append(a + nx + 2)
			idx.append(a + nx + 1)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

# ---------- gear ----------

func _gear(skel: Skeleton3D) -> void:
	var hips := _bpos(skel, "Hips")
	var sp2 := _bpos(skel, "Spine2")
	var coat := _toon(CRIMSON, 0.45)
	var armor := _toon(ARMOR, 0.5)

	_box(skel, "Hips", hips + Vector3(0, 0.02, 0), Vector3(0.30, 0.07, 0.26), armor)
	for s in [-1.0, 1.0]:
		_box(skel, "Hips", hips + Vector3(s * 0.115, -0.19, -0.055), Vector3(0.14, 0.44, 0.03), coat, Vector3(3, s * 10.0, s * 4.0))
	var tail := _box(skel, "Hips", hips + Vector3(0, -0.24, 0.085), Vector3(0.30, 0.56, 0.03), coat, Vector3(-5, 0, 0))
	_tail = tail
	_tail_base = tail.transform
	_box(skel, "Spine2", sp2 + Vector3(0, 0.075, 0.03), Vector3(0.30, 0.10, 0.24), coat, Vector3(-4, 0, 0))
	_box(skel, "Spine2", sp2 + Vector3(0, 0.035, -0.108), Vector3(0.030, 0.13, 0.012), _glow(Color(0.95, 0.10, 0.06)))

	var root := sp2 + Vector3(0, 0.03, 0.09)
	for s in [-1.0, 1.0]:
		for i in 11:
			var f := float(i) / 10.0
			var ang := deg_to_rad(20.0 + f * 55.0)
			var dirv := Vector3(s * sin(ang) * 0.75, cos(ang) * 0.95, 0.55).normalized()
			var ln := 0.60 - f * 0.28
			var mi := MeshInstance3D.new()
			mi.mesh = _feather(ln, 0.105 - f * 0.045)
			var x := dirv.cross(Vector3(0, 0, 1)).normalized()
			var zz := x.cross(dirv).normalized()
			var bs := Basis(x, dirv, zz)
			var pos := root + dirv * (ln * 0.35) + Vector3(s * 0.05, 0, 0)
			_attach_xf(skel, "Spine2", mi, Transform3D(bs, pos))
			if i > 7:
				_box(skel, "Spine2", root + dirv * (ln * 1.22) + Vector3(s * 0.05, 0, 0), Vector3(0.016, 0.035, 0.008), _glow(Color(0.95, 0.12, 0.07)))
