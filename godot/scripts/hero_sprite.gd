extends Node3D

# Reusable 2D anime hero that stands in the 3D world: a camera-facing sprite
# with idle / walk / attack animations, a soft contact shadow, and a simple
# state API any scene can drive.
#
# Usage:
#   var h = preload("res://scripts/hero_sprite.gd").new()
#   add_child(h)
#   h.setup(1.80)          # height in metres
#   h.play_state("walk")   # idle | walk | attack

const DIR := "res://assets/sprites/hero/"
const DIR_WALK := "res://assets/sprites/hero_walk8/"
const DIR_BACK := "res://assets/sprites/hero_back/"
const FRAME_HEIGHT_PX := 620.0

var sprite: AnimatedSprite3D
var shadow: MeshInstance3D
var height_m := 1.80
var state := "idle"
var view := "front"   # "front" = facing the camera, "back" = facing the enemies
var _frames := {}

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

func _add_anim(frames: SpriteFrames, anim: String, names: Array, fps: float, loop: bool, dir := DIR) -> void:
	frames.add_animation(anim)
	frames.set_animation_speed(anim, fps)
	frames.set_animation_loop(anim, loop)
	for n in names:
		frames.add_frame(anim, load(dir + String(n)))

func _make_frames(back: bool) -> SpriteFrames:
	var f := SpriteFrames.new()
	f.remove_animation("default")
	var idle_dir := DIR_BACK if back else DIR
	var walk_dir := DIR_BACK if back else DIR_WALK
	_add_anim(f, "idle", ["f00.png", "f01.png"], 3.0, true, idle_dir)
	_add_anim(f, "walk", ["w00.png", "w01.png", "w02.png", "w03.png", "w04.png", "w05.png", "w06.png", "w07.png"], 6.5, true, walk_dir)
	_add_anim(f, "attack", ["atk0.png", "atk1.png", "atk2.png", "atk3.png"], 9.0, false, DIR_BACK if back else DIR)
	return f

func set_view(v: String) -> void:
	# swap between the camera-facing sheet and the back-view sheet, keeping
	# the current animation and its frame so the turn does not stutter
	if sprite == null or v == view or not _frames.has(v):
		return
	view = v
	var prev_state := state
	var prev_frame := sprite.frame
	sprite.sprite_frames = _frames[v]
	state = ""
	play_state(prev_state)
	sprite.frame = mini(prev_frame, sprite.sprite_frames.get_frame_count(prev_state) - 1)

func setup(h_m: float = 1.80) -> void:
	height_m = h_m
	sprite = AnimatedSprite3D.new()
	_frames["front"] = _make_frames(false)
	_frames["back"] = _make_frames(true)
	sprite.sprite_frames = _frames["front"]
	sprite.pixel_size = height_m / FRAME_HEIGHT_PX
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = false
	sprite.alpha_cut = AnimatedSprite3D.ALPHA_CUT_DISCARD
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.position = Vector3(0, height_m * 0.5, 0)
	add_child(sprite)

	shadow = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.45, 0.95)
	shadow.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = _soft_shadow_texture()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.material_override = m
	shadow.rotation_degrees = Vector3(-90, 0, 0)
	shadow.position = Vector3(0, 0.03, 0)
	add_child(shadow)
	play_state("idle")

const WALK_CYCLE_METRES := 1.4  # ground distance one full 8-frame cycle covers

func set_walk_speed(mps: float) -> void:
	# match the cycle to how fast the character actually moves, so the feet
	# plant on the ground instead of sliding
	if sprite == null:
		return
	var fps := clampf(8.0 * mps / WALK_CYCLE_METRES, 3.0, 20.0)
	sprite.sprite_frames.set_animation_speed("walk", fps)

func play_state(name: String) -> void:
	if sprite == null:
		return
	if state == name and sprite.is_playing():
		return
	state = name
	if sprite.sprite_frames.has_animation(name):
		sprite.play(name)

func face(velocity: Vector3) -> void:
	# the sprite always faces the camera; only its ground position and the
	# shadow squash carry the movement
	if velocity.length() < 0.01:
		shadow.scale = shadow.scale.lerp(Vector3.ONE, 0.2)
	else:
		shadow.scale = shadow.scale.lerp(Vector3(1.08, 1.0, 1.0), 0.2)
