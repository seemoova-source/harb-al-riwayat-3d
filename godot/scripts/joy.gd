extends Control
## عصا التحكم على الشاشة — الرسم فقط، والمدخلات في battle.gd

var battle


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if battle == null:
		return
	battle.paint_joystick(self)
