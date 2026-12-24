extends Node3D

# Showcase for the 2D anime hero sprite standing in the 3D desert arena:
# idle, a short walk, then a sword attack. Camera follows from behind, then
# cuts to a close-up.

const WadiBuild = preload("res://scripts/wadi_build.gd")
const HeroSprite = preload("res://scripts/hero_sprite.gd")

var hero: Node3D
var cam: Camera3D
var t := 0.0
var shot := 0

func _ready() -> void:
	WadiBuild.build(self)
	hero = HeroSprite.new()
	add_child(hero)
	hero.setup(1.80)
	hero.position = Vector3(0, 0, 0)

	cam = Camera3D.new()
	cam.fov = 40.0
	add_child(cam)

func _process(dt: float) -> void:
	t += dt
	var vel := Vector3.ZERO
	if t < 1.6:
		hero.play_state("idle")
	elif t < 4.6:
		hero.play_state("walk")
		vel = Vector3(0, 0, -1.15)
		hero.position += vel * dt
	elif t < 6.6:
		hero.play_state("attack")
	else:
		hero.play_state("idle")
	hero.face(vel)

	var p: Vector3 = hero.position
	if t < 4.6:
		# behind and slightly above, following the walk
		cam.position = cam.position.lerp(p + Vector3(0.9, 1.75, 3.1), 1.0 - pow(0.02, dt))
		cam.look_at(p + Vector3(0, 1.05, -0.6))
		shot = 0
	else:
		if shot == 0:
			shot = 1
		cam.position = cam.position.lerp(p + Vector3(0.55, 1.30, 2.30), 1.0 - pow(0.01, dt))
		cam.look_at(p + Vector3(0, 1.05, 0))
