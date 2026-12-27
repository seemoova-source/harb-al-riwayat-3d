extends Control

# Short title card: black and gold, the game name, and a loading bar while the
# heavy assets are pulled into memory once. Then the intro (or the battle if the
# intro was already seen).

const NEXT := "res://Intro.tscn"
const MIN_TIME := 2.0

var t := 0.0
var bar_fill: ColorRect
var bar_w := 560.0
var paths := [
	"res://Battle3D.tscn",
	"res://assets/models/Orc_Male.glb",
	"res://assets/models/boss_guardian.glb",
	"res://assets/audio/intro_door.wav",
	"res://assets/audio/intro_whoosh.wav",
	"res://assets/audio/intro_boom.wav",
	"res://assets/covers/wadi.jpg",
	"res://assets/covers/man.jpg",
	"res://assets/covers/ahd.jpg",
	"res://assets/covers/athir.jpg",
	"res://assets/covers/samt.jpg",
	"res://assets/covers/noah.jpg",
]
var queue: Array = []
var current := -1
var done := 0
var finished := false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.018, 0.015, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var gold := Color(0.87, 0.71, 0.36)
	var font: Font = load("res://assets/fonts/Amiri-Bold.ttf")

	var title := Label.new()
	if font != null:
		title.add_theme_font_override("font", font)
	title.text = "حرب الروايات"
	title.add_theme_font_size_override("font_size", 108)
	title.add_theme_color_override("font_color", gold)
	title.add_theme_color_override("font_outline_color", Color(0.25, 0.16, 0.05, 1.0))
	title.add_theme_constant_override("outline_size", 3)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_FULL_RECT)
	title.offset_top = -60
	add_child(title)

	# three taps on the title switch the frame-rate readout on or off, so a
	# tester can read the real numbers on the phone
	var tap_zone := Button.new()
	tap_zone.flat = true
	tap_zone.focus_mode = Control.FOCUS_NONE
	tap_zone.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	tap_zone.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	tap_zone.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	tap_zone.anchor_left = 0.0
	tap_zone.anchor_right = 1.0
	tap_zone.offset_top = 120.0
	tap_zone.offset_bottom = 380.0
	tap_zone.pressed.connect(func():
		if PerfOverlay != null:
			PerfOverlay.tap())
	add_child(tap_zone)

	var rule := ColorRect.new()
	rule.color = Color(0.55, 0.43, 0.20, 1.0)
	rule.position = Vector2(640 - 150, 470)
	rule.size = Vector2(300, 2)
	add_child(rule)

	var bar_bg := ColorRect.new()
	bar_bg.color = Color(0.14, 0.11, 0.07, 1.0)
	bar_bg.position = Vector2(640 - bar_w * 0.5, 520)
	bar_bg.size = Vector2(bar_w, 5)
	add_child(bar_bg)

	bar_fill = ColorRect.new()
	bar_fill.color = gold
	bar_fill.position = bar_bg.position
	bar_fill.size = Vector2(4, 5)
	add_child(bar_fill)

	var hint := Label.new()
	if font != null:
		hint.add_theme_font_override("font", font)
	hint.text = "بتحمّل عالم الروايات…"
	hint.add_theme_font_size_override("font_size", 26)
	hint.add_theme_color_override("font_color", Color(0.72, 0.62, 0.42, 0.9))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.position = Vector2(0, 548)
	hint.size = Vector2(1280, 40)
	add_child(hint)

	queue = paths.duplicate()
	_next()
	if "--taps" in OS.get_cmdline_user_args():
		# dev check: three taps on the title must bring the readout up
		await get_tree().create_timer(0.4).timeout
		for i in 3:
			PerfOverlay.tap()
			await get_tree().create_timer(0.2).timeout

func _next() -> void:
	current += 1
	if current >= queue.size():
		return
	var err := ResourceLoader.load_threaded_request(queue[current], "", true)
	if err != OK:
		_next()

func _process(dt: float) -> void:
	t += dt
	if current < queue.size():
		var st := ResourceLoader.load_threaded_get_status(queue[current])
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_get(queue[current])
			done += 1
			_next()
		elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			done += 1
			_next()
	var load_frac := 1.0
	if queue.size() > 0:
		load_frac = float(done) / float(queue.size())
	var time_frac := clampf(t / MIN_TIME, 0.0, 1.0)
	var frac: float = maxf(load_frac, time_frac)
	bar_fill.size.x = lerpf(bar_fill.size.x, 4.0 + bar_w * frac, minf(1.0, dt * 10.0))
	var ready_to_go := t >= MIN_TIME and done >= queue.size()
	if not finished and (ready_to_go or t >= 4.0):
		finished = true
		get_tree().change_scene_to_file(NEXT)
