extends Node3D

# 2D anime hero sprite standing in the 3D desert arena: idle, walk and sword
# attack, drawn from a generated sprite sheet, always facing the camera, with a
# soft contact shadow under the feet.

const WadiBuild = preload("res://scripts/wadi_build.gd")
const DIR := "res://assets/sprites/hero/"
const FRAMES_H := 620.0
const HERO_M := 1.80

var hero: AnimatedSprite3D
var cam: Camera3D
var t := 0.0
var shot := 0
var shadow: MeshInstance3D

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

func _load(anim: String, names: Array, fps: float) -> void:
	var frames: SpriteFrames = hero.sprite_frames
	frames.add_animation(anim)
	frames.set_animation_speed(anim, fps)
	frames.set_animation_loop(anim, anim != "attack")
	for n in names:
		var tex: Texture2D = load(DIR + String(n))
		frames.add_frame(anim, tex)

func _ready() -> void:
	WadiBuild.build(self)

	hero = AnimatedSprite3D.new()
	hero.sprite_frames = SpriteFrames.new()
	hero.sprite_frames.remove_animation("default")
	_load("idle", ["f00.png", "f01.png"], 3.0)
	_load("walk", ["f02.png", "f03.png", "f04.png", "f05.png"], 8.0)
	_load("attack", ["atk0.png", "atk1.png", "atk2.png", "atk3.png"], 9.0)
	hero.pixel_size = HERO_M / FRAMES_H
	hero.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hero.shaded = false
	hero.alpha_cut = AnimatedSprite3D.ALPHA_CUT_DISCARD
	hero.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hero.position = Vector3(0, HERO_M * 0.5, 0)
	add_child(hero)
	hero.play("idle")

	# contact shadow
	shadow = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 1.0)
	shadow.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = _soft_shadow_texture()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	shadow.material_override = m
	shadow.rotation_degrees = Vector3(-90, 0, 0)
	shadow.position = Vector3(0, 0.03, 0)
	add_child(shadow)

	cam = Camera3D.new()
	cam.fov = 42.0
	add_child(cam)

func _process(dt: float) -> void:
	t += dt
	# animation beats: idle, walk in place, attack, idle
	if t < 2.0:
		if hero.animation != "idle":
			hero.play("idle")
		hero.position = Vector3(0, HERO_M * 0.5, 0)
	elif t < 5.0:
		if hero.animation != "walk":
			hero.play("walk")
		var z := -0.9 * (t - 2.0)
		hero.position = Vector3(0.25, HERO_M * 0.5, z)
		shadow.position = Vector3(0.25, 0.03, z)
	elif t < 7.2:
		if hero.animation != "attack":
			hero.play("attack")
	else:
		if hero.animation != "idle":
			hero.play("idle")

	if shot == 0:
		# wide: the hero standing in the arena
		cam.position = Vector3(3.4, 2.5, 4.6)
		cam.look_at(Vector3(0.1, 1.0, -0.5))
	else:
		# close on the hero
		var p := hero.position
		cam.position = p + Vector3(0.55, 0.35, 2.35)
		cam.look_at(p + Vector3(0, 0.08, 0))
	if t > 3.6 and shot == 0:
		shot = 1
