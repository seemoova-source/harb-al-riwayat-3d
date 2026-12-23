extends Node2D
## أثر الضربة بالسيف: قوس ذهبي بيتلاشى بسرعة

var life := 0.0
var ttl := 0.22
var face := 1
var radius := 78.0
var tint := Color(1.0, 0.92, 0.72)


func _ready() -> void:
	z_index = 6
	set_process(true)


func _process(delta: float) -> void:
	life += delta
	queue_redraw()
	if life >= ttl:
		queue_free()


func _draw() -> void:
	var k: float = clampf(life / ttl, 0.0, 1.0)
	var a: float = (1.0 - k) * 0.95
	var spread: float = lerpf(0.35, 1.25, k)
	var start: float = -spread
	var end: float = spread
	var col := Color(tint.r, tint.g, tint.b, a)
	for i in 3:
		var r: float = radius * (1.0 - i * 0.12)
		var w: float = (7.0 - i * 1.6) * (1.0 - k * 0.4)
		if face >= 0:
			draw_arc(Vector2.ZERO, r, start, end, 18, col, w, true)
		else:
			draw_arc(Vector2.ZERO, r, PI - end, PI - start, 18, col, w, true)
