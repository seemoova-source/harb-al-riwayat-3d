extends Control

# Radial spell wheel: the attack button sits fixed in the middle and the eight
# spells orbit it on round buttons. The ring keeps turning, and holding any
# button stops it so a tap never lands on the wrong spell. Labels stay upright
# because the buttons move along the circle instead of being rotated.

signal spell_chosen(id: String)
signal attack_pressed

const RING_RADIUS := 168.0
const SPELL_SIZE := 100.0
const ATTACK_SIZE := 122.0
const SPIN_SPEED := 0.22  # radians per second

var spells: Array = []
var _angle := 0.0
var _held := false
var _buttons: Array = []
var _center: Vector2 = Vector2.ZERO
var _attack: Button
var _font: Font
var _label_size := 11

func _round_box(fill: Color, edge: Color, edge_w: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = edge
	sb.set_border_width_all(edge_w)
	var r := int(SPELL_SIZE * 0.5)
	sb.set_corner_radius_all(r)
	sb.anti_aliasing = true
	return sb

func build(spell_list: Array, center: Vector2) -> void:
	spells = spell_list
	_center = center
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_font = ThemeDB.fallback_font

	# the attack button never moves: it is the most used control in the fight
	_attack = Button.new()
	_attack.text = "أضرب"
	_attack.size = Vector2(ATTACK_SIZE, ATTACK_SIZE)
	_attack.position = _center - Vector2(ATTACK_SIZE, ATTACK_SIZE) * 0.5
	var asb := _round_box(Color(0.16, 0.12, 0.07, 0.95), Color(0.95, 0.78, 0.38), 3)
	asb.set_corner_radius_all(int(ATTACK_SIZE * 0.5))
	_attack.add_theme_stylebox_override("normal", asb)
	var ahover := asb.duplicate() as StyleBoxFlat
	ahover.bg_color = Color(0.24, 0.18, 0.09, 0.98)
	_attack.add_theme_stylebox_override("hover", ahover)
	_attack.add_theme_stylebox_override("pressed", ahover)
	_attack.add_theme_font_size_override("font_size", 26)
	_attack.add_theme_color_override("font_color", Color(1.0, 0.90, 0.62))
	_attack.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_attack.add_theme_constant_override("outline_size", 6)
	_attack.button_down.connect(func(): _held = true)
	_attack.button_up.connect(func(): _held = false)
	_attack.pressed.connect(func(): attack_pressed.emit())
	add_child(_attack)

	for i in spells.size():
		var s: Dictionary = spells[i]
		var col: Color = s.get("color", Color(0.9, 0.8, 0.5))
		var b := Button.new()
		b.text = str(s["name"])
		b.size = Vector2(SPELL_SIZE, SPELL_SIZE)
		b.custom_minimum_size = Vector2(SPELL_SIZE, SPELL_SIZE)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.clip_text = false
		var sb := _round_box(Color(0.07, 0.07, 0.09, 0.88), Color(col.r, col.g, col.b, 0.9), 2)
		sb.set_corner_radius_all(int(SPELL_SIZE * 0.5))
		b.add_theme_stylebox_override("normal", sb)
		var hover := sb.duplicate() as StyleBoxFlat
		hover.bg_color = Color(0.16, 0.14, 0.10, 0.95)
		b.add_theme_stylebox_override("hover", hover)
		b.add_theme_stylebox_override("pressed", hover)
		b.add_theme_font_size_override("font_size", _label_size)
		b.add_theme_color_override("font_color", Color(0.98, 0.93, 0.80))
		b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		b.add_theme_constant_override("outline_size", 4)
		var sid := str(s["id"])
		b.pressed.connect(func(): spell_chosen.emit(sid))
		b.button_down.connect(func(): _held = true)
		b.button_up.connect(func(): _held = false)
		add_child(b)
		_buttons.append(b)

	_place()

func _place() -> void:
	var n := _buttons.size()
	for i in n:
		var a := _angle + TAU * float(i) / float(max(n, 1))
		var b: Button = _buttons[i]
		var p := _center + Vector2(cos(a), sin(a)) * RING_RADIUS - Vector2(SPELL_SIZE, SPELL_SIZE) * 0.5
		b.position = p

func _process(delta: float) -> void:
	if _buttons.is_empty():
		return
	if not _held:
		_angle = fmod(_angle + SPIN_SPEED * delta, TAU)
		_place()

func set_center(c: Vector2) -> void:
	_center = c
	if _attack != null:
		_attack.position = _center - Vector2(ATTACK_SIZE, ATTACK_SIZE) * 0.5
	_place()
