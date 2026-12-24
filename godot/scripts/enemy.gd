extends Node3D

# A single enemy that runs on the shared UAL animation library through the
# retargeter, so every enemy type can walk, attack, react to a hit and die.

const UAL := "res://assets/models/ual/AnimationLibrary_Godot_Standard.gltf"

var cfg: Dictionary = {}
var model: Node3D
var skel: Skeleton3D
var ap: AnimationPlayer
var src: Node3D
var rt: Node

var hp := 40.0
var hp_max := 40.0
var speed := 1.2
var reach := 2.2
var dmg := 6.0
var dead := false
var busy := false
var walking := false
var slow := 0.0
var cd := 1.6
var home := Vector3.ZERO

var _flinch: Tween

func setup(config: Dictionary) -> void:
	cfg = config
	hp_max = float(cfg.get("hp", 40.0))
	hp = hp_max
	speed = float(cfg.get("speed", 1.2))
	reach = float(cfg.get("reach", 2.2))
	dmg = float(cfg.get("dmg", 6.0))

	var src_scene: PackedScene = load(UAL)
	src = src_scene.instantiate()
	add_child(src)
	src.position = Vector3(400, -60, 0)
	for m in _meshes(src):
		m.visible = false
	ap = _find_ap(src)

	var scene: PackedScene = load(str(cfg["model"]))
	model = scene.instantiate()
	add_child(model)
	model.scale = Vector3.ONE * float(cfg.get("scale", 1.0))
	skel = _find_skel(model)
	rt = load("res://scripts/retarget3d.gd").new()
	add_child(rt)
	rt.setup(_find_skel(src), skel)

	var tint: Color = cfg.get("tint", Color(1, 1, 1))
	for m in _meshes(model):
		var mi := m as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for i in mi.get_surface_override_material_count():
			var sm := mi.get_active_material(i)
			if sm is StandardMaterial3D:
				var nm: StandardMaterial3D = sm.duplicate()
				nm.albedo_color = nm.albedo_color * tint
				mi.set_surface_override_material(i, nm)
	play("Idle")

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

func _find_ap(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var a := _find_ap(c)
		if a != null:
			return a
	return null

func clip_for(kind: String) -> String:
	if ap == null:
		return "Idle"
	var names := ap.get_animation_list()
	var want: Array = {
		"walk": ["Walk", "walk"],
		"run": ["Run", "run"],
		"attack": ["Punch", "Sword_Attack", "Attack", "Kick"],
		"idle": ["Idle"],
	}.get(kind, ["Idle"])
	for w in want:
		for n in names:
			if str(n).find(w) >= 0:
				return str(n)
	return "Idle"

func play(name: String) -> void:
	if ap == null:
		return
	var lib: AnimationLibrary = ap.get_animation_library("")
	if lib and lib.has_animation(name):
		ap.play(name)
		ap.seek(0.0, true)

func take_hit(amount: float, from: Vector3) -> void:
	if dead:
		return
	hp = maxf(0.0, hp - amount)
	if _flinch and _flinch.is_valid():
		_flinch.kill()
	var dir := (global_position - from)
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.BACK
	_flinch = create_tween()
	_flinch.tween_property(self, "position", position + dir * 0.28, 0.07)
	_flinch.tween_property(self, "position", position - dir * 0.10, 0.13)
	if hp <= 0.0:
		die()
		return
	play("Hit_Chest")
	await get_tree().create_timer(0.42).timeout
	if not dead:
		play("Idle")

func die() -> void:
	if dead:
		return
	dead = true
	play("Death01")
	var tw := create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(self, "position:y", position.y - 0.35, 0.6)
	await get_tree().create_timer(2.6).timeout
	if is_inside_tree():
		visible = false
		set_process(false)

func alive() -> bool:
	return not dead

func step_ai(dt: float, target: Node3D) -> void:
	if dead or target == null:
		return
	if slow > 0.0:
		slow = maxf(0.0, slow - dt)
	cd = maxf(0.0, cd - dt)
	if busy:
		return
	var to := target.position - position
	to.y = 0.0
	var dist := to.length()
	if dist > reach:
		var dir := to.normalized()
		position += dir * speed * (0.45 if slow > 0.0 else 1.0) * dt
		rotation.y = atan2(dir.x, dir.z)
		if not walking:
			walking = true
			play(clip_for("walk"))
	elif cd <= 0.0:
		walking = false
		_attack(target)
	elif walking:
		walking = false
		play("Idle")

func _attack(target: Node3D) -> void:
	busy = true
	cd = 2.4
	play(clip_for("attack"))
	await get_tree().create_timer(0.55).timeout
	if not dead and target != null and position.distance_to(target.position) < reach + 0.9:
		var cb = cfg.get("on_hit", null)
		if cb is Callable and cb.is_valid():
			cb.call(dmg)
	await get_tree().create_timer(0.55).timeout
	busy = false
	if not dead:
		play("Idle")
