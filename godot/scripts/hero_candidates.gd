extends Node3D

# Three Mixamo fantasy candidates side by side. For each: one full-body shot and
# one face close-up. Arms are posed down from the T-pose by rotating the upper
# arm bones, so the characters do not read as mannequins.

const MODELS := [
	{"name": "Paladin", "path": "res://assets/models/paladin.glb"},
	{"name": "Erika Archer", "path": "res://assets/models/archer.glb"},
	{"name": "Medea", "path": "res://assets/models/medea.glb"},
]

var cam: Camera3D
var t := 0.0
var heros: Array = []
var heads: Array = []
var idx := 0
var phase := 0
const SHOT_LEN := 1.35

func _meshes(n: Node) -> Array:
	var out: Array = []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out.append_array(_meshes(c))
	return out

func _find(n: Node, cls: String) -> Node:
	if n.is_class(cls):
		return n
	for c in n.get_children():
		var f := _find(c, cls)
		if f != null:
			return f
	return null

func _bone(s: Skeleton3D, base: String) -> int:
	var i := s.find_bone(base)
	if i >= 0:
		return i
	for b in s.get_bone_count():
		var bn := s.get_bone_name(b)
		var tail := bn.substr(bn.rfind(":") + 1)
		tail = tail.substr(tail.rfind("_") + 1)
		if tail == base:
			return b
	return -1

func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.11, 0.12, 0.15)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.70, 0.72, 0.80)
	e.ambient_light_energy = 0.85
	env.environment = e
	add_child(env)
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.96, 0.90)
	key.light_energy = 1.35
	key.rotation_degrees = Vector3(-20, 30, 0)
	add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.62, 0.76, 1.0)
	rim.light_energy = 1.5
	rim.rotation_degrees = Vector3(-8, 200, 0)
	add_child(rim)
	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(14, 14)
	floor_mesh.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.15, 0.15, 0.18)
	floor_mesh.material_override = fm
	add_child(floor_mesh)

	var x := -1.35
	for m in MODELS:
		var sc: PackedScene = load(String(m["path"]))
		var hero: Node3D = sc.instantiate()
		add_child(hero)
		hero.position = Vector3(x, 0, 0)
		var aabb := AABB()
		var first := true
		for mi in _meshes(hero):
			var mm := mi as MeshInstance3D
			if mm.mesh == null:
				continue
			var b: AABB = mm.global_transform * mm.mesh.get_aabb()
			aabb = b if first else aabb.merge(b)
			first = false
		hero.scale = Vector3.ONE * (1.80 / maxf(0.01, aabb.size.y))
		var ap := _find(hero, "AnimationPlayer") as AnimationPlayer
		if ap != null:
			ap.stop()
			ap.autoplay = ""
		var skel := _find(hero, "Skeleton3D") as Skeleton3D
		if skel != null:
			# bring the arms down out of the T-pose
			for pair in [["LeftArm", 1.0], ["RightArm", -1.0]]:
				var bi := _bone(skel, String(pair[0]))
				if bi >= 0:
					skel.set_bone_pose_rotation(bi, Quaternion(Vector3(0, 0, 1), deg_to_rad(58.0) * float(pair[1])))
			for pair in [["LeftForeArm", 1.0], ["RightForeArm", -1.0]]:
				var fi := _bone(skel, String(pair[0]))
				if fi >= 0:
					skel.set_bone_pose_rotation(fi, Quaternion(Vector3(0, 0, 1), deg_to_rad(14.0) * float(pair[1])))
		heros.append(hero)
		heads.append(_bone(skel, "Head") if skel != null else -1)
		print("CAND ", m["name"], " skel=", skel != null, " h=", aabb.size.y)
		x += 1.35

	cam = Camera3D.new()
	cam.fov = 34.0
	add_child(cam)

func _process(dt: float) -> void:
	t += dt
	var slot := int(t / SHOT_LEN)
	idx = (slot / 2) % heros.size()
	phase = slot % 2
	if idx >= heros.size():
		return
	var hero: Node3D = heros[idx]
	var base := hero.global_position
	if phase == 0:
		cam.position = base + Vector3(0.35, 1.15, 3.05)
		cam.look_at(base + Vector3(0, 0.95, 0))
	else:
		var h := base + Vector3(0, 1.60, 0)
		var skel := _find(hero, "Skeleton3D") as Skeleton3D
		var bi := -1
		if skel != null:
			bi = _bone(skel, "Head")
		if bi >= 0:
			h = skel.global_transform * skel.get_bone_global_pose(bi).origin
		cam.position = h + Vector3(0.05, 0.02, -0.78)
		cam.look_at(h + Vector3(0, -0.02, 0))
