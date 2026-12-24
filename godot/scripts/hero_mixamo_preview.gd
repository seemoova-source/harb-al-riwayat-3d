extends Node3D

# Mixamo hero preview: Vanguard (Adobe Mixamo), retargeted onto the project's
# Universal Animation Library so it animates like the rest of the game.

const MODEL := "res://assets/models/vanguard.glb"
const UAL := "res://assets/models/ual/AnimationLibrary_Godot_Standard.gltf"

var cam: Camera3D
var t := 0.0
var shot := 0
var hero: Node3D
var skel: Skeleton3D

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

func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.10, 0.11, 0.14)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.66, 0.68, 0.76)
	e.ambient_light_energy = 0.75
	env.environment = e
	add_child(env)
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.96, 0.90)
	key.light_energy = 1.3
	key.rotation_degrees = Vector3(-22, 34, 0)
	add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.60, 0.74, 1.0)
	rim.light_energy = 1.6
	rim.rotation_degrees = Vector3(-8, 200, 0)
	add_child(rim)
	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 12)
	floor_mesh.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.14, 0.14, 0.17)
	floor_mesh.material_override = fm
	add_child(floor_mesh)

	# animation source: the project's shared UAL library
	var src_scene: PackedScene = load(UAL)
	var src := src_scene.instantiate()
	add_child(src)
	src.position = Vector3(30, -30, 0)
	for m in _meshes(src):
		m.visible = false
	var src_skel := _find(src, "Skeleton3D") as Skeleton3D
	var src_ap := _find(src, "AnimationPlayer") as AnimationPlayer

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
	skel = _find(hero, "Skeleton3D") as Skeleton3D

	var rt = load("res://scripts/retarget3d.gd").new()
	add_child(rt)
	rt.setup(src_skel, skel)
	if src_ap != null:
		var lib: AnimationLibrary = src_ap.get_animation_library("")
		if lib and lib.has_animation("Idle"):
			src_ap.play("Idle")
	var clip_n := 0
	if src_ap != null:
		clip_n = src_ap.get_animation_list().size()
	print("MIXAMO hero ready skel=", skel != null, " h=", aabb.size.y, " clips=", clip_n)

	cam = Camera3D.new()
	cam.fov = 32.0
	add_child(cam)

func _process(dt: float) -> void:
	t += dt
	if shot == 0:
		cam.position = Vector3(0.55, 1.15, 3.45)
		cam.look_at(Vector3(0, 0.95, 0))
	else:
		var h := Vector3(0, 1.66, 0)
		if skel != null:
			var i := skel.find_bone("mixamorig:Head")
			if i < 0:
				i = skel.find_bone("Head")
			if i >= 0:
				h = skel.global_transform * skel.get_bone_global_pose(i).origin
		cam.position = h + Vector3(0.06, 0.02, -0.95)
		cam.look_at(h + Vector3(0, -0.02, 0))
	if t > 1.4 and shot == 0:
		shot = 1
