extends Node3D

# Build the anime hero on the VRoid base mesh: keep the real anatomy and the
# anime face, tint the materials, add an outline, and dress him with a lofted
# coat / skirt / sleeves that follow the bones (no boxes, no plates).

var cam: Camera3D
var t := 0.0
var shot := 0
var hero: Node3D
var skel: Skeleton3D

const MODEL := "res://assets/models/hero_vroid.glb"

# ---------------------------------------------------------------- helpers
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

func _outline(width := 0.004) -> ShaderMaterial:
	var ol := ShaderMaterial.new()
	ol.shader = load("res://shaders/outline.gdshader")
	ol.set_shader_parameter("width", width)
	ol.set_shader_parameter("line_color", Color(0.06, 0.04, 0.05))
	return ol

func _cloth_mat(col: Color, rim := 0.22) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/toon.gdshader")
	m.set_shader_parameter("albedo", col)
	m.set_shader_parameter("rim_amount", rim)
	m.set_shader_parameter("rim_color", Color(0.9, 0.22, 0.14))
	m.next_pass = _outline(0.005)
	return m

func _skin_tint(name: String) -> Color:
	var n := name.to_lower()
	if n.contains("hair"):
		return Color(0.10, 0.09, 0.11)
	if n.contains("skin") or n.contains("body") or n.contains("face_00") or n.contains("facebrow"):
		return Color(0.98, 0.86, 0.78)
	if n.contains("eye") or n.contains("mouth") or n.contains("eyeline"):
		return Color(1, 1, 1)
	return Color(1, 1, 1)

# ---------------------------------------------------------------- lofted cloth
# rings: Array of {y: float, rx: float, rz: float, fold: float}
# open_front: leaves an angular gap at the front (the coat opens)
func _loft(rings: Array, seg: int, gap_deg: float, col: Color) -> ArrayMesh:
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
			var fold: float = 1.0 + float(r.get("fold", 0.0)) * sin(a * 7.0)
			var x: float = cos(a) * float(r["rx"]) * fold
			var z: float = sin(a) * float(r["rz"]) * fold
			row.append(Vector3(x, float(r["y"]), z))
		grid.append(row)
	for i in rings.size() - 1:
		for s in seg:
			var a: Vector3 = grid[i][s]
			var b: Vector3 = grid[i][s + 1]
			var c: Vector3 = grid[i + 1][s + 1]
			var d: Vector3 = grid[i + 1][s]
			for v in [a, b, c, a, c, d]:
				st.set_uv(Vector2(v.x * 0.5 + 0.5, v.y))
				st.add_vertex(v)
	st.generate_normals()
	var mesh := st.commit()
	var mat := _cloth_mat(col)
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

# ---------------------------------------------------------------- build
func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.09, 0.10, 0.13)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.64, 0.74)
	e.ambient_light_energy = 0.55
	env.environment = e
	add_child(env)
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.96, 0.90)
	key.light_energy = 1.15
	key.rotation_degrees = Vector3(-26, 34, 0)
	add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.60, 0.74, 1.0)
	rim.light_energy = 1.5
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
	var sc := 1.80 / aabb.size.y if aabb.size.y > 0.01 else 1.0
	hero.scale = Vector3.ONE * sc
	skel = _find_skel(hero)

	# A-pose: arms down and slightly out
	if skel != null:
		for pair in [["J_Bip_L_UpperArm", 1.0], ["J_Bip_R_UpperArm", -1.0]]:
			var i := skel.find_bone(pair[0])
			if i >= 0:
				skel.set_bone_pose_rotation(i, Quaternion(Vector3(0, 0, 1), deg_to_rad(55.0) * float(pair[1])))
		for pair in [["J_Bip_L_LowerArm", 1.0], ["J_Bip_R_LowerArm", -1.0]]:
			var i := skel.find_bone(pair[0])
			if i >= 0:
				skel.set_bone_pose_rotation(i, Quaternion(Vector3(0, 0, 1), deg_to_rad(12.0) * float(pair[1])))

	# materials: keep the anime face texture, tint skin and hair, add outline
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
			if nm == "":
				low = ("skin body " if m.name.to_lower().contains("body") else "face ") + m.name.to_lower()
			var mat := ShaderMaterial.new()
			mat.shader = load("res://shaders/toon_tex.gdshader")
			if tex != null:
				mat.set_shader_parameter("tex", tex)
			mat.set_shader_parameter("tint", _skin_tint(low))
			var rim_amt := 0.18
			if low.contains("eye") or low.contains("mouth") or low.contains("brow") or low.contains("hair"):
				rim_amt = 0.0
			mat.set_shader_parameter("rim_amount", rim_amt)
			mat.set_shader_parameter("rim_color", Color(0.95, 0.24, 0.16))
			mat.set_shader_parameter("glow", 0.0)
			mat.next_pass = _outline(0.003)
			m.set_surface_override_material(si, mat)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	if skel != null:
		# torso coat: chest down to the hips, open at the front
		var torso := [
			{"y": 1.42, "rx": 0.20, "rz": 0.13, "fold": 0.02},
			{"y": 1.24, "rx": 0.22, "rz": 0.15, "fold": 0.03},
			{"y": 1.02, "rx": 0.19, "rz": 0.14, "fold": 0.03},
			{"y": 0.92, "rx": 0.18, "rz": 0.13, "fold": 0.02},
		]
		_attach(_loft(torso, 26, 26.0, Color(0.13, 0.13, 0.17)), "J_Bip_C_Spine")
		# long skirt of the coat, hips down past the knee, wider at the hem
		var skirt := [
			{"y": 0.98, "rx": 0.20, "rz": 0.15, "fold": 0.02},
			{"y": 0.76, "rx": 0.26, "rz": 0.20, "fold": 0.05},
			{"y": 0.54, "rx": 0.31, "rz": 0.24, "fold": 0.06},
			{"y": 0.30, "rx": 0.35, "rz": 0.28, "fold": 0.07},
		]
		_attach(_loft(skirt, 28, 40.0, Color(0.16, 0.10, 0.12)), "J_Bip_C_Hips")
		# shoulder mantle over the coat
		var mantle := [
			{"y": 1.50, "rx": 0.24, "rz": 0.17, "fold": 0.02},
			{"y": 1.36, "rx": 0.30, "rz": 0.22, "fold": 0.04},
			{"y": 1.18, "rx": 0.33, "rz": 0.24, "fold": 0.05},
		]
		_attach(_loft(mantle, 28, 20.0, Color(0.10, 0.10, 0.13)), "J_Bip_C_Chest")
		var belt := [
			{"y": 0.97, "rx": 0.205, "rz": 0.155, "fold": 0.0},
			{"y": 0.90, "rx": 0.205, "rz": 0.155, "fold": 0.0},
		]
		_attach(_loft(belt, 24, 0.0, Color(0.30, 0.22, 0.12)), "J_Bip_C_Hips")
		for bn in ["J_Bip_L_LowerLeg", "J_Bip_R_LowerLeg"]:
			var boot := _loft([
				{"y": -0.02, "rx": 0.075, "rz": 0.075, "fold": 0.0},
				{"y": -0.30, "rx": 0.082, "rz": 0.082, "fold": 0.0},
				{"y": -0.44, "rx": 0.075, "rz": 0.080, "fold": 0.0},
			], 16, 0.0, Color(0.09, 0.09, 0.11))
			_attach(boot, bn)
		# sleeves: upper arm and forearm, tapered
		for side in [["J_Bip_L_UpperArm", "J_Bip_L_LowerArm", 1.0], ["J_Bip_R_UpperArm", "J_Bip_R_LowerArm", -1.0]]:
			var up := _loft([
				{"y": 0.0, "rx": 0.075, "rz": 0.075, "fold": 0.0},
				{"y": -0.26, "rx": 0.065, "rz": 0.065, "fold": 0.02},
			], 16, 0.0, Color(0.13, 0.13, 0.17))
			var low := _loft([
				{"y": 0.0, "rx": 0.062, "rz": 0.062, "fold": 0.02},
				{"y": -0.24, "rx": 0.052, "rz": 0.052, "fold": 0.0},
			], 16, 0.0, Color(0.13, 0.13, 0.17))
			_attach(up, side[0])
			_attach(low, side[1])

	cam = Camera3D.new()
	cam.fov = 30.0
	add_child(cam)

func _process(dt: float) -> void:
	t += dt
	if shot == 0:
		cam.position = Vector3(0.30, 1.05, -3.5)
		cam.look_at(Vector3(0, 1.02, 0))
	else:
		var h := Vector3(0, 1.66, 0)
		if skel != null:
			var i := skel.find_bone("J_Bip_C_Head")
			if i >= 0:
				h = skel.global_transform * skel.get_bone_global_pose(i).origin
		cam.position = h + Vector3(0.05, 0.06, -0.60)
		cam.look_at(h + Vector3(0, -0.02, 0))
	if t > 1.0 and shot == 0:
		shot = 1
