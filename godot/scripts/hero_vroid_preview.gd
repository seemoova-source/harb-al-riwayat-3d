extends Node3D

# Hero v2 on the VRoid anime base: masculine head tweaks, short swept-back hair,
# layered armour (pauldrons, chest plate, bracers, greaves, belt) and a tapered
# coat instead of the plain sack. Renders a full body and a face close-up.

var cam: Camera3D
var t := 0.0
var shot := 0
var hero: Node3D
var skel: Skeleton3D

const MODEL := "res://assets/models/hero_vroid.glb"

func _meshes(n: Node) -> Array:
	var out: Array = []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out.append_array(_meshes(c))
	return out

func _find_skel(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var s := _find_skel(c)
		if s != null:
			return s
	return null

func _outline(w := 0.004) -> ShaderMaterial:
	var ol := ShaderMaterial.new()
	ol.shader = load("res://shaders/outline.gdshader")
	ol.set_shader_parameter("width", w)
	ol.set_shader_parameter("line_color", Color(0.06, 0.04, 0.05))
	return ol

func _mat(col: Color, rim := 0.20, metal := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/toon.gdshader")
	m.set_shader_parameter("albedo", col)
	m.set_shader_parameter("rim_amount", rim)
	m.set_shader_parameter("rim_color", Color(0.92, 0.24, 0.15))
	m.next_pass = _outline(0.005)
	return m

func _skin_tint(low: String) -> Color:
	if low.contains("hair"):
		return Color(0.07, 0.06, 0.08)
	if low.contains("eye") or low.contains("mouth") or low.contains("eyeline") or low.contains("brow"):
		return Color(1, 1, 1)
	return Color(0.96, 0.84, 0.76)

# ---- lofted surface: rings of {y, rx, rz, fold}, optional angular gap
func _loft(rings: Array, seg: int, gap_deg: float, mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gap := deg_to_rad(gap_deg)
	var start := gap * 0.5
	var span := TAU - gap
	var grid: Array = []
	for r in rings:
		var row: Array = []
		for s in seg + 1:
			var a: float = start + span * float(s) / float(seg)
			var fold: float = 1.0 + float(r.get("fold", 0.0)) * sin(a * 6.0)
			row.append(Vector3(cos(a) * float(r["rx"]) * fold, float(r["y"]), sin(a) * float(r["rz"]) * fold))
		grid.append(row)
	for i in rings.size() - 1:
		for s in seg:
			var a: Vector3 = grid[i][s]
			var b: Vector3 = grid[i][s + 1]
			var c: Vector3 = grid[i + 1][s + 1]
			var d: Vector3 = grid[i + 1][s]
			for v in [a, b, c, a, c, d]:
				st.set_uv(Vector2(v.x + 0.5, v.y))
				st.add_vertex(v)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh

func _attach(mesh: Mesh, bone: String, off := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var ba := BoneAttachment3D.new()
	ba.bone_name = bone
	var host := skel.get_parent() as Node3D
	if host == null:
		host = skel
	host.add_child(ba)
	ba.add_child(mi)
	mi.position = off
	return mi

# short wedge strand for the hair
func _strand(len: float, wid: float, thick: float, mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 4
	var prev: Array = []
	for i in seg + 1:
		var f := float(i) / float(seg)
		var w := wid * (1.0 - 0.75 * f)
		var y := -len * f
		var z := -0.02 * f * f
		var cur := [
			Vector3(-w, y, z + thick),
			Vector3(w, y, z + thick),
			Vector3(w * 0.85, y, z - thick),
			Vector3(-w * 0.85, y, z - thick),
		]
		if i > 0:
			for k in 4:
				var k2 := (k + 1) % 4
				for v in [prev[k], prev[k2], cur[k2], prev[k], cur[k2], cur[k]]:
					st.add_vertex(v)
		prev = cur
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh

func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.09, 0.10, 0.13)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.64, 0.74)
	e.ambient_light_energy = 0.6
	env.environment = e
	add_child(env)
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.96, 0.90)
	key.light_energy = 1.3
	key.rotation_degrees = Vector3(-26, 34, 0)
	add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.60, 0.74, 1.0)
	rim.light_energy = 1.7
	rim.rotation_degrees = Vector3(-10, 200, 0)
	add_child(rim)
	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(16, 16)
	floor_mesh.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.12, 0.12, 0.15)
	floor_mesh.material_override = fm
	add_child(floor_mesh)

	var scene: PackedScene = load(MODEL)
	hero = scene.instantiate()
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
	hero.scale = Vector3.ONE * (1.80 / aabb.size.y)
	skel = _find_skel(hero)

	var dark := Color(0.12, 0.12, 0.16)
	var steel := Color(0.34, 0.35, 0.40)
	var crimson := Color(0.44, 0.06, 0.10)
	var leather := Color(0.24, 0.17, 0.12)
	var hair_mat := _mat(Color(0.09, 0.08, 0.10), 0.0)

	# --- materials on the base body
	for mi in _meshes(hero):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for si in m.mesh.get_surface_count():
			var sm = m.mesh.surface_get_material(si)
			var tex: Texture2D = null
			var nm := ""
			if sm is BaseMaterial3D:
				tex = sm.albedo_texture
				nm = sm.resource_name
			var low := (nm + " " + m.name).to_lower()
			var mat := ShaderMaterial.new()
			mat.shader = load("res://shaders/toon_tex.gdshader")
			if tex != null:
				mat.set_shader_parameter("tex", tex)
			mat.set_shader_parameter("tint", _skin_tint(low))
			var ra := 0.16
			if low.contains("eye") or low.contains("mouth") or low.contains("brow") or low.contains("hair"):
				ra = 0.0
			mat.set_shader_parameter("rim_amount", ra)
			mat.set_shader_parameter("rim_color", Color(0.95, 0.24, 0.16))
			mat.set_shader_parameter("glow", 0.0)
			mat.next_pass = _outline(0.003)
			m.set_surface_override_material(si, mat)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	if skel != null:
		# A-pose so the arms are not stuck out
		for pair in [["J_Bip_L_UpperArm", 1.0], ["J_Bip_R_UpperArm", -1.0]]:
			var ai := skel.find_bone(pair[0])
			if ai >= 0:
				skel.set_bone_pose_rotation(ai, Quaternion(Vector3(0, 0, 1), deg_to_rad(58.0) * float(pair[1])))
		for pair in [["J_Bip_L_LowerArm", 1.0], ["J_Bip_R_LowerArm", -1.0]]:
			var bi := skel.find_bone(pair[0])
			if bi >= 0:
				skel.set_bone_pose_rotation(bi, Quaternion(Vector3(0, 0, 1), deg_to_rad(14.0) * float(pair[1])))
		# masculine head: a touch wider, a touch shorter
		var hi := skel.find_bone("J_Bip_C_Head")
		if hi >= 0:
			skel.set_bone_pose_scale(hi, Vector3(1.06, 0.97, 1.04))
		var neck := skel.find_bone("J_Bip_C_Neck")
		if neck >= 0:
			skel.set_bone_pose_scale(neck, Vector3(1.10, 1.0, 1.10))

		# short swept-back hair: strands over the crown, sides and nape
		var head := BoneAttachment3D.new()
		head.bone_name = "J_Bip_C_Head"
		var host := skel.get_parent() as Node3D
		if host == null:
			host = skel
		host.add_child(head)
		var rows := [
			{"y": 0.150, "z": 0.030, "n": 7, "len": 0.17, "w": 0.034, "tilt": 8.0},
			{"y": 0.115, "z": 0.055, "n": 7, "len": 0.15, "w": 0.030, "tilt": 16.0},
			{"y": 0.075, "z": 0.070, "n": 6, "len": 0.12, "w": 0.026, "tilt": 24.0},
		]
		for row in rows:
			var n: int = row["n"]
			for i in n:
				var f := (float(i) / float(n - 1)) - 0.5
				var mi := MeshInstance3D.new()
				mi.mesh = _strand(row["len"], row["w"], 0.012, hair_mat)
				mi.position = Vector3(f * 0.15, row["y"], row["z"])
				mi.rotation_degrees = Vector3(float(row["tilt"]), 180.0 - f * 30.0, f * 22.0)
				head.add_child(mi)

		# --- armour
		# pauldrons: two shells sitting on the shoulders
		for pair in [["J_Bip_L_UpperArm", 1.0], ["J_Bip_R_UpperArm", -1.0]]:
			var s := float(pair[1])
			var pd := _loft([
				{"y": 0.10, "rx": 0.085, "rz": 0.095, "fold": 0.0},
				{"y": 0.02, "rx": 0.125, "rz": 0.135, "fold": 0.03},
				{"y": -0.06, "rx": 0.135, "rz": 0.145, "fold": 0.04},
				{"y": -0.10, "rx": 0.120, "rz": 0.130, "fold": 0.03},
			], 18, 0.0, _mat(steel, 0.28))
			_attach(pd, pair[0])
		# chest plate over the coat
		var chest := _loft([
			{"y": 1.46, "rx": 0.20, "rz": 0.135, "fold": 0.01},
			{"y": 1.32, "rx": 0.235, "rz": 0.16, "fold": 0.02},
			{"y": 1.14, "rx": 0.215, "rz": 0.15, "fold": 0.02},
			{"y": 1.02, "rx": 0.19, "rz": 0.135, "fold": 0.01},
		], 24, 18.0, _mat(steel, 0.24))
		_attach(chest, "J_Bip_C_Spine")
		# coat: torso layer and a tapered skirt with a crimson lining
		var coat := _loft([
			{"y": 1.44, "rx": 0.215, "rz": 0.145, "fold": 0.02},
			{"y": 1.20, "rx": 0.235, "rz": 0.165, "fold": 0.03},
			{"y": 0.98, "rx": 0.215, "rz": 0.150, "fold": 0.03},
		], 26, 30.0, _mat(dark, 0.18))
		_attach(coat, "J_Bip_C_Spine")
		var skirt := _loft([
			{"y": 1.00, "rx": 0.205, "rz": 0.145, "fold": 0.02},
			{"y": 0.80, "rx": 0.245, "rz": 0.180, "fold": 0.04},
			{"y": 0.58, "rx": 0.290, "rz": 0.215, "fold": 0.05},
			{"y": 0.36, "rx": 0.320, "rz": 0.245, "fold": 0.06},
		], 26, 26.0, _mat(crimson, 0.20))
		_attach(skirt, "J_Bip_C_Hips")
		# belt
		var belt := _loft([
			{"y": 1.03, "rx": 0.215, "rz": 0.155, "fold": 0.0},
			{"y": 0.96, "rx": 0.215, "rz": 0.155, "fold": 0.0},
		], 22, 0.0, _mat(leather, 0.10))
		_attach(belt, "J_Bip_C_Hips")
		# bracers and greaves
		for pair in [["J_Bip_L_LowerArm", "J_Bip_R_LowerArm", "J_Bip_L_LowerLeg", "J_Bip_R_LowerLeg"]]:
			pass
		for bn in ["J_Bip_L_LowerArm", "J_Bip_R_LowerArm"]:
			var br := _loft([
				{"y": -0.06, "rx": 0.062, "rz": 0.062, "fold": 0.0},
				{"y": -0.20, "rx": 0.055, "rz": 0.055, "fold": 0.0},
			], 14, 0.0, _mat(steel, 0.22))
			_attach(br, bn)
		for bn in ["J_Bip_L_LowerLeg", "J_Bip_R_LowerLeg"]:
			var gv := _loft([
				{"y": -0.05, "rx": 0.072, "rz": 0.072, "fold": 0.0},
				{"y": -0.28, "rx": 0.078, "rz": 0.080, "fold": 0.0},
				{"y": -0.42, "rx": 0.082, "rz": 0.090, "fold": 0.0},
			], 14, 0.0, _mat(dark, 0.20))
			_attach(gv, bn)

	cam = Camera3D.new()
	cam.fov = 30.0
	add_child(cam)

func _process(dt: float) -> void:
	t += dt
	if shot == 0:
		cam.position = Vector3(0.28, 1.02, -3.3)
		cam.look_at(Vector3(0, 1.00, 0))
	else:
		var h := Vector3(0, 1.66, 0)
		if skel != null:
			var i := skel.find_bone("J_Bip_C_Head")
			if i >= 0:
				h = skel.global_transform * skel.get_bone_global_pose(i).origin
		cam.position = h + Vector3(0.04, 0.04, -0.52)
		cam.look_at(h + Vector3(0, -0.01, 0))
	if t > 1.0 and shot == 0:
		shot = 1
