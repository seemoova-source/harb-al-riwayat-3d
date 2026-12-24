extends Node3D

# Hero v3: VRoid anime base, masculine face pass (thick dark brows, no eye
# sparkle, wider jaw), a dark bodysuit on the body mesh, a real hair shell with
# front bangs, and four armour pieces (pauldrons, bracers, belt, back cape).

var cam: Camera3D
var t := 0.0
var shot := 0
var hero: Node3D
var skel: Skeleton3D

const MODEL := "res://assets/models/hero_vroid.glb"
const BROW := "res://assets/textures/brow_masc.png"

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
	ol.set_shader_parameter("line_color", Color(0.05, 0.04, 0.05))
	return ol

func _plain(col: Color, rim := 0.18) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/toon.gdshader")
	m.set_shader_parameter("albedo", col)
	m.set_shader_parameter("rim_amount", rim)
	m.set_shader_parameter("rim_color", Color(0.92, 0.24, 0.15))
	m.next_pass = _outline(0.005)
	return m

func _tex_mat(tex: Texture2D, tint: Color, rim := 0.15) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/toon_tex.gdshader")
	if tex != null:
		m.set_shader_parameter("tex", tex)
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("rim_amount", rim)
	m.set_shader_parameter("rim_color", Color(0.95, 0.24, 0.16))
	m.set_shader_parameter("glow", 0.0)
	m.next_pass = _outline(0.003)
	return m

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

func _attach(mesh: Mesh, bone: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var ba := BoneAttachment3D.new()
	ba.bone_name = bone
	var host := skel.get_parent() as Node3D
	if host == null:
		host = skel
	host.add_child(ba)
	ba.add_child(mi)
	return mi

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
	key.light_energy = 1.25
	key.rotation_degrees = Vector3(-24, 32, 0)
	add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.62, 0.76, 1.0)
	rim.light_energy = 1.7
	rim.rotation_degrees = Vector3(-8, 198, 0)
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

	var brow_tex: Texture2D = load(BROW)
	var suit := Color(0.10, 0.10, 0.135)
	var steel := Color(0.30, 0.31, 0.37)
	var crimson := Color(0.40, 0.05, 0.09)
	var leather := Color(0.20, 0.14, 0.10)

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
			var mat: ShaderMaterial
			if low.contains("highlight"):
				var ghost := StandardMaterial3D.new()
				ghost.albedo_color = Color(1, 1, 1, 0.0)
				ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				ghost.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.set_surface_override_material(si, ghost)
				continue
			elif low.contains("brow"):
				mat = _tex_mat(brow_tex, Color(1, 1, 1), 0.0)
			elif low.contains("eye") or low.contains("mouth") or low.contains("eyeline"):
				mat = _tex_mat(tex, Color(1, 1, 1), 0.0)
			elif low.contains("hair"):
				mat = _tex_mat(tex, Color(0.42, 0.40, 0.45), 0.0)
			elif low.contains("body"):
				# the whole body mesh becomes the dark suit; the face stays skin
				mat = _tex_mat(tex, suit, 0.22)
			else:
				mat = _tex_mat(tex, Color(0.97, 0.85, 0.78), 0.16)
			m.set_surface_override_material(si, mat)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	if skel != null:
		# pose: arms down, slightly out
		for pair in [["J_Bip_L_UpperArm", 1.0], ["J_Bip_R_UpperArm", -1.0]]:
			var ai := skel.find_bone(pair[0])
			if ai >= 0:
				skel.set_bone_pose_rotation(ai, Quaternion(Vector3(0, 0, 1), deg_to_rad(60.0) * float(pair[1])))
		for pair in [["J_Bip_L_LowerArm", 1.0], ["J_Bip_R_LowerArm", -1.0]]:
			var bi := skel.find_bone(pair[0])
			if bi >= 0:
				skel.set_bone_pose_rotation(bi, Quaternion(Vector3(0, 0, 1), deg_to_rad(12.0) * float(pair[1])))
		# broader shoulders, thicker neck, slightly wider head
		for bn in ["J_Bip_L_Shoulder", "J_Bip_R_Shoulder"]:
			var si2 := skel.find_bone(bn)
			if si2 >= 0:
				skel.set_bone_pose_scale(si2, Vector3(1.22, 1.05, 1.22))
		var nk := skel.find_bone("J_Bip_C_Neck")
		if nk >= 0:
			skel.set_bone_pose_scale(nk, Vector3(1.28, 0.92, 1.28))
		var hd := skel.find_bone("J_Bip_C_Head")
		if hd >= 0:
			skel.set_bone_pose_scale(hd, Vector3(1.13, 0.94, 1.09))
			skel.set_bone_pose_position(hd, skel.get_bone_pose_position(hd) + Vector3(0, -0.015, 0))

		var host := skel.get_parent() as Node3D
		if host == null:
			host = skel
		# hair shell over the skull, open at the face
		var head := BoneAttachment3D.new()
		head.bone_name = "J_Bip_C_Head"
		host.add_child(head)
		var hair_mat := _plain(Color(0.10, 0.09, 0.11), 0.0)
		var shell := _loft([
			{"y": 0.155, "rx": 0.070, "rz": 0.080, "fold": 0.0},
			{"y": 0.120, "rx": 0.088, "rz": 0.098, "fold": 0.01},
			{"y": 0.070, "rx": 0.096, "rz": 0.106, "fold": 0.01},
			{"y": 0.020, "rx": 0.094, "rz": 0.104, "fold": 0.01},
			{"y": -0.010, "rx": 0.086, "rz": 0.096, "fold": 0.0},
		], 22, 116.0, hair_mat)
		var shell_mi := MeshInstance3D.new()
		shell_mi.mesh = shell
		shell_mi.position = Vector3(0, 0.0, 0.012)
		shell_mi.rotation_degrees = Vector3(0, 90, 0)
		head.add_child(shell_mi)
		# front bangs over the forehead
		for i in 5:
			var f := (float(i) / 4.0) - 0.5
			var bang := _loft([
				{"y": 0.135, "rx": 0.020, "rz": 0.012, "fold": 0.0},
				{"y": 0.100, "rx": 0.026, "rz": 0.014, "fold": 0.0},
				{"y": 0.062, "rx": 0.022, "rz": 0.012, "fold": 0.0},
			], 8, 0.0, hair_mat)
			var bm := MeshInstance3D.new()
			bm.mesh = bang
			bm.position = Vector3(f * 0.100, 0.010, -0.086)
			bm.rotation_degrees = Vector3(12.0, 0, -f * 26.0)
			head.add_child(bm)

		# pauldrons
		for pair in [["J_Bip_L_UpperArm", 1.0], ["J_Bip_R_UpperArm", -1.0]]:
			var pd := _loft([
				{"y": 0.135, "rx": 0.078, "rz": 0.088, "fold": 0.0},
				{"y": 0.035, "rx": 0.120, "rz": 0.130, "fold": 0.03},
				{"y": -0.030, "rx": 0.130, "rz": 0.140, "fold": 0.04},
				{"y": -0.075, "rx": 0.112, "rz": 0.122, "fold": 0.03},
			], 18, 0.0, _plain(steel, 0.30))
			_attach(pd, pair[0])
		# bracers
		for bn in ["J_Bip_L_LowerArm", "J_Bip_R_LowerArm"]:
			_attach(_loft([
				{"y": -0.05, "rx": 0.060, "rz": 0.060, "fold": 0.0},
				{"y": -0.19, "rx": 0.052, "rz": 0.052, "fold": 0.0},
			], 14, 0.0, _plain(steel, 0.26)), bn)
		# belt
		_attach(_loft([
			{"y": 1.03, "rx": 0.180, "rz": 0.140, "fold": 0.0},
			{"y": 0.96, "rx": 0.180, "rz": 0.140, "fold": 0.0},
		], 22, 0.0, _plain(leather, 0.10)), "J_Bip_C_Hips")
		# cape hanging from the shoulders down the back
		var cape := _attach(_loft([
			{"y": 1.50, "rx": 0.230, "rz": 0.140, "fold": 0.01},
			{"y": 1.20, "rx": 0.260, "rz": 0.150, "fold": 0.03},
			{"y": 0.80, "rx": 0.300, "rz": 0.160, "fold": 0.05},
			{"y": 0.40, "rx": 0.330, "rz": 0.170, "fold": 0.06},
		], 24, 250.0, _plain(crimson, 0.22)), "J_Bip_C_Chest")
		cape.rotation_degrees = Vector3(0, 90, 0)

	cam = Camera3D.new()
	cam.fov = 30.0
	add_child(cam)

func _process(dt: float) -> void:
	t += dt
	if shot == 0:
		cam.position = Vector3(0.26, 1.02, -3.2)
		cam.look_at(Vector3(0, 1.00, 0))
	else:
		var h := Vector3(0, 1.66, 0)
		if skel != null:
			var i := skel.find_bone("J_Bip_C_Head")
			if i >= 0:
				h = skel.global_transform * skel.get_bone_global_pose(i).origin
		cam.position = h + Vector3(0.03, 0.02, -0.50)
		cam.look_at(h + Vector3(0, -0.01, 0))
	if t > 1.0 and shot == 0:
		shot = 1
