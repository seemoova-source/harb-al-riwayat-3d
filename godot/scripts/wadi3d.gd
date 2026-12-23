extends Node3D
# Still-shot scene for the Wadi al-Siraj terrain.
# godot --path . Wadi3D.tscn -- --shot=/tmp/wadi.png [--angle=18] [--dist=7.5]

const WadiBuild = preload("res://scripts/wadi_build.gd")

var shot_path := ""
var cam_angle := 18.0
var cam_dist := 7.5

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot_path = a.substr(7)
		elif a.begins_with("--angle="):
			cam_angle = float(a.substr(8))
		elif a.begins_with("--dist="):
			cam_dist = float(a.substr(7))
	WadiBuild.build(self)
	var cam := Camera3D.new()
	cam.fov = 62.0
	add_child(cam)
	var a := deg_to_rad(cam_angle)
	cam.position = Vector3(sin(a) * cam_dist, 2.4, cos(a) * cam_dist)
	cam.look_at(Vector3(0, 1.4, -8))
	cam.current = true
	if shot_path != "":
		_snap()

func _snap() -> void:
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(shot_path.get_base_dir())
	img.save_png(shot_path)
	print("SHOT ", shot_path)
	get_tree().quit()
