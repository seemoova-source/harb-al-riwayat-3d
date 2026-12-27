extends CanvasLayer

## Small on-device frame-rate readout. Hidden until someone taps the game name
## three times on the title screen, then it stays up across scene changes so a
## tester can read the real numbers on the phone.

const TAP_WINDOW := 1.1   # seconds between taps to count as one gesture

var on := false
var label: Label
var taps: Array = []

func _ready() -> void:
	layer = 128
	label = Label.new()
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.72))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	label.add_theme_constant_override("outline_size", 6)
	label.position = Vector2(14, 10)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.visible = false
	add_child(label)

func tap() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	taps = taps.filter(func(t): return now - t <= TAP_WINDOW)
	taps.append(now)
	if taps.size() >= 3:
		taps.clear()
		toggle()

func toggle() -> void:
	on = not on
	label.visible = on

func _process(_dt: float) -> void:
	if not on:
		return
	var fps := Engine.get_frames_per_second()
	var dc := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var vram := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	label.text = "%d fps   %.1f ms cpu   %d dc   %.0f MB" % [fps, ms, dc, vram]
