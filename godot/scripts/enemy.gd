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
var sprite: AnimatedSprite3D
var sprite_mode := false
var sprite_h := 2.0
var voice: AudioStreamPlayer3D

func setup(config: Dictionary) -> void:
	cfg = config
	hp_max = float(cfg.get("hp", 40.0))
	hp = hp_max
	speed = float(cfg.get("speed", 1.2))
	reach = float(cfg.get("reach", 2.2))
	dmg = float(cfg.get("dmg", 6.0))
	if cfg.has("sprite_dir"):
		_setup_sprite()
		return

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
	if bool(cfg.get("gear", false)):
		_add_gear()
	play("Idle")

func _sprite_anim(name: String) -> String:
	var n := name.to_lower()
	if n.find("death") >= 0 or n.find("die") >= 0:
		return "die"
	if n.find("walk") >= 0 or n.find("run") >= 0:
		return "walk"
	if n.find("punch") >= 0 or n.find("attack") >= 0 or n.find("kick") >= 0 or n.find("sword") >= 0:
		return "attack"
	return "idle"

func _setup_sprite() -> void:
	# 2D anime enemy standing in the 3D world, same pipeline as the hero sprite
	sprite_mode = true
	sprite_h = float(cfg.get("sprite_h", 2.0))
	var dir := str(cfg["sprite_dir"])
	var prefix := str(cfg.get("sprite_prefix", "f"))
	var counts: Dictionary = cfg.get("sprite_counts", {"idle": 2, "walk": 4, "attack": 6})
	var fps: Dictionary = cfg.get("sprite_fps", {"idle": 3.0, "walk": 8.0, "attack": 12.0})
	# keep the walk cycle in step with how fast the enemy actually moves so the
	# feet do not slide: one cycle must cover speed * (frames / fps) metres, so
	# fps = frames * speed / stride_per_cycle
	var stride := float(cfg.get("sprite_stride", 1.8))
	var walk_frames := float(int(counts.get("walk", 4)))
	var walk_fps: float = clampf(walk_frames * speed / maxf(stride, 0.2), 3.0, 18.0)
	fps["walk"] = walk_fps
	sprite = AnimatedSprite3D.new()
	sprite.sprite_frames = SpriteFrames.new()
	sprite.sprite_frames.remove_animation("default")
	var start := 0
	for anim in ["idle", "walk", "attack"]:
		var n := int(counts.get(anim, 2))
		sprite.sprite_frames.add_animation(anim)
		sprite.sprite_frames.set_animation_speed(anim, float(fps.get(anim, 8.0)))
		sprite.sprite_frames.set_animation_loop(anim, anim != "attack")
		for i in n:
			var path := dir + prefix + str(start + i).pad_zeros(2) + ".png"
			sprite.sprite_frames.add_frame(anim, load(path))
		start += n
	sprite.pixel_size = sprite_h / float(cfg.get("sprite_px", 420.0))
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = false
	sprite.alpha_cut = AnimatedSprite3D.ALPHA_CUT_DISCARD
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.position = Vector3(0, sprite_h * 0.5, 0)
	add_child(sprite)
	sprite.play("idle")
	var ap3 := AudioStreamPlayer3D.new()
	ap3.max_distance = 30.0
	ap3.unit_size = 6.0
	add_child(ap3)
	voice = ap3
	# soft contact shadow so the sprite sits on the ground instead of floating
	var sh := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(sprite_h * 0.85, sprite_h * 0.55)
	sh.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = _soft_shadow_texture()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh.material_override = m
	sh.rotation_degrees = Vector3(-90, 0, 0)
	sh.position = Vector3(0, 0.03, 0)
	add_child(sh)

func _soft_shadow_texture() -> ImageTexture:
	var s := 128
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		for x in s:
			var dx := (float(x) / s - 0.5) * 2.0
			var dy := (float(y) / s - 0.5) * 2.0
			var d := sqrt(dx * dx + dy * dy)
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = pow(a, 1.6) * 0.55
			img.set_pixel(x, y, Color(0, 0, 0, a))
	return ImageTexture.create_from_image(img)

func _bone_with(part: String) -> String:
	for i in skel.get_bone_count():
		var n := skel.get_bone_name(i)
		if n.to_lower().find(part) >= 0:
			return n
	return ""

func _attach_to(bone: String, mesh: Mesh, mat: Material, offset: Vector3) -> void:
	if bone == "":
		return
	var ba := BoneAttachment3D.new()
	ba.bone_name = bone
	var host := skel.get_parent() as Node3D
	if host == null:
		host = skel
	host.add_child(ba)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = offset
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	ba.add_child(mi)

func _add_gear() -> void:
	# iron shoulder plates and a cloth kilt so a brute reads as a soldier,
	# not a bare body
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.24, 0.23, 0.24)
	iron.metallic = 0.45
	iron.roughness = 0.55
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.26, 0.11, 0.10)
	cloth.roughness = 0.9
	for side in ["upperarm_l", "upperarm_r"]:
		var plate := SphereMesh.new()
		plate.radius = 0.155
		plate.height = 0.24
		_attach_to(_bone_with(side), plate, iron, Vector3(0, 0.03, 0))
	var kilt := CylinderMesh.new()
	kilt.top_radius = 0.20
	kilt.bottom_radius = 0.32
	kilt.height = 0.62
	_attach_to(_bone_with("pelvis"), kilt, cloth, Vector3(0, -0.30, 0))
	var belt := CylinderMesh.new()
	belt.top_radius = 0.235
	belt.bottom_radius = 0.235
	belt.height = 0.09
	_attach_to(_bone_with("pelvis"), belt, iron, Vector3(0, -0.02, 0))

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
	if sprite_mode:
		return {"walk": "walk", "run": "walk", "attack": "attack", "idle": "idle"}.get(kind, "idle")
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
	if sprite_mode:
		if sprite == null:
			return
		var a := _sprite_anim(name)
		if sprite.sprite_frames.has_animation(a):
			sprite.play(a)
		return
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
	if sprite_mode and sprite != null:
		sprite.modulate = Color(1.9, 0.85, 0.85)
		var ft := create_tween()
		ft.tween_property(sprite, "modulate", Color(1, 1, 1), 0.18)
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
	if sprite_mode:
		_play_sprite_death()
		return
	play("Death01")
	var tw := create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(self, "position:y", position.y - 0.35, 0.6)
	await get_tree().create_timer(2.6).timeout
	if is_inside_tree():
		visible = false
		set_process(false)

func _play_sprite_death() -> void:
	# fall over and fade out, then stop drawing
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(sprite, "rotation:z", 1.35, 0.5)
	tw.tween_property(sprite, "modulate:a", 0.0, 1.6).set_delay(0.5)
	tw.tween_property(sprite, "position:y", sprite_h * 0.28, 0.5)
	await get_tree().create_timer(2.3).timeout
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
	if sprite_mode and voice != null:
		voice.stream = load("res://assets/audio/slash.wav")
		voice.play()
		var lunge := create_tween()
		var fwd := (target.position - position)
		fwd.y = 0.0
		fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.BACK
		lunge.tween_property(self, "position", position + fwd * 0.22, 0.14)
		lunge.tween_property(self, "position", position, 0.30)
	await get_tree().create_timer(0.55).timeout
	if not dead and target != null and position.distance_to(target.position) < reach + 0.9:
		var cb = cfg.get("on_hit", null)
		if cb is Callable and cb.is_valid():
			cb.call(dmg)
	await get_tree().create_timer(0.55).timeout
	busy = false
	if not dead:
		play("Idle")
