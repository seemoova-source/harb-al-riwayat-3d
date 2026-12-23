extends Node2D
## مرحلة واحدة من «وادي السراج»: موجات أعداء ثم الوحش، بطل يتحرك ويضرب، وصحة للطرفين.

signal finished(won: bool, gold_gained: int)

const VIEW_W := 1280.0
const VIEW_H := 720.0
const ABILITIES := [
	{"name": "زعزعة", "kind": "slow"},
	{"name": "هبّة", "kind": "dash"},
	{"name": "صرخة", "kind": "drain"},
	{"name": "غبار", "kind": "fog"},
]

var main: Node
var nid := "wadi"
var ch_num := 1
var ch_title := ""
var novel_title := ""

var st: Dictionary = {}
var hero: Dictionary = {}
var hero_spr: Sprite2D
var hero_shadow: Sprite2D
var foes: Array = []
var boss: Dictionary = {}
var has_boss := false
var wave := 0
var phase := "wave"
var gap_t := 0.0
var kills := 0
var gold_gained := 0
var autoplay := false
var smoke := false
var dmg_mul := 1.0
var time_scale := 1.0
var shake := 0.0
var slow_t := 0.0
var fog_t := 0.0
var hero_state := "idle"
var hero_anim := 0.0
var atk_cd := 0.0
var sk_cd := 0.0
var hit_pending := false
var hero_inv := 0.0
var boss_abil_t := 7.0
var hitstop := 0.0
var levelup_flash := 0.0
var elapsed := 0.0
var hero_name := "الراوي"

var hero_tex: Dictionary = {}
var _shadow_tex: Texture2D = null
var foe_tex: Dictionary = {}
var plate_tex: Texture2D
var bg_base_scale := 1.0
var bg_sprite: Sprite2D

var hud: CanvasLayer
var hp_bar: ProgressBar
var hp_text: Label
var wave_label: Label
var score_label: Label
var boss_box: Control
var boss_bar: ProgressBar
var boss_text: Label
var toast_label: Label
var toast_t := 0.0
var win_box: Control
var lose_box: Control
var joy_node: Control
var joy_vec := Vector2.ZERO
var joy_id := -1
var joy_center := Vector2(170, 560)
var joy_radius := 92.0
var joy_mouse := false
var sfx: Array = []
var sfx_i := 0
var sfx_streams: Dictionary = {}
var lvl := 1
var xp := 0
var shadow := 0.0
var allies: Array = []
var shots: Array = []
var ranged_allowed := false
var summon_btn: Button
var summon_bar: ProgressBar
var lvl_label: Label


func _ready() -> void:
	_setup_audio()
	hero_name = _hero_name()
	_stage()
	_load_assets()
	_build_world()
	_build_hud()
	_spawn_wave()


func _novel() -> Dictionary:
	if main and main.NovelData:
		return main.NovelDataRef.get_novel(nid)
	return {}


func _setup_audio() -> void:
	for k in ["slash", "hit", "hurt", "win", "roar"]:
		var path := "res://assets/audio/%s.wav" % k
		if ResourceLoader.exists(path):
			sfx_streams[k] = load(path)
	for i in 3:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		sfx.append(p)


func _play_sfx(name: String, pitch: float = 1.0) -> void:
	if not sfx_streams.has(name) or sfx.size() == 0:
		return
	var p: AudioStreamPlayer = sfx[sfx_i % sfx.size()]
	sfx_i += 1
	p.stream = sfx_streams[name]
	p.pitch_scale = pitch
	p.play()


func _hero_name() -> String:
	var nv := _novel()
	if nv.has("hero"):
		return nv["hero"]
	match nid:
		"wadi": return "عبد الرحمن السرايا"
		"man", "qatil", "ahd": return "حمدي"
		"qalam": return "آدم"
		"athir": return "إثار"
		"mamlaka": return "إيليان"
		"ughniya": return "ليلى"
		"samt", "samtk": return "ياسين"
		"noah": return "نوح"
	return "الراوي"


func _stage() -> void:
	var idx := ch_num - 1
	st = {
		"waves": [3 + mini(4, idx / 2), 4 + mini(5, idx / 2), 5 + mini(6, idx / 2)],
		"tier": mini(3, 1 + int(idx / 4.0)),
		"hp_mul": 1.0 + idx * 0.16,
		"ability": ABILITIES[(idx + abs(nid.hash())) % 4],
		"boss": "حارس " + (ch_title if ch_title != "" else "المقدمة"),
	}
	if main:
		lvl = int(main.levels.get(nid, 1))
		xp = int(main.xps.get(nid, 0))
	var hp_max := 100.0 + 8.0 * (lvl - 1)
	hero = {
		"x": 620.0, "y": 640.0, "face": 1,
		"hp": hp_max, "hp_max": hp_max, "dmg": 12.0 + 2.0 * (lvl - 1), "speed": 240.0,
	}


func _load_assets() -> void:
	for f in ["idle", "idle_b", "idle_c", "run1", "run2", "run3", "run4", "atk1", "atk2", "atk3", "sk1", "sk2", "sk3", "h1", "h2"]:
		hero_tex[f] = load("res://assets/hero/%s.png" % f)
	for v in ["a", "b", "c"]:
		foe_tex[v] = load("res://assets/foes/%s.png" % v)
	plate_tex = _pick_plate()


func _try_plate(file: String) -> Texture2D:
	var path := "res://assets/plates/%s" % file
	if not ResourceLoader.exists(path):
		return null
	var t = load(path)
	if t == null:
		return null
	return t as Texture2D


func _pick_plate() -> Texture2D:
	# أول خلفية موجودة فعلاً: الخاصة بالفصل، ثم الثانية، ثم الأولى، ثم الافتراضية
	var candidates := [
		"%s_%d.jpg" % [nid, ch_num],
		"%s_2.jpg" % nid,
		"%s_1.jpg" % nid,
		"default.jpg",
	]
	for c in candidates:
		var t := _try_plate(c)
		if t != null:
			return t
	return null


func _plate_name() -> String:
	var t := _pick_plate()
	return "default.jpg" if t == null else t.resource_path.get_file()


func _build_world() -> void:
	if plate_tex == null:
		plate_tex = _pick_plate()
	var bg := Sprite2D.new()
	bg_sprite = bg
	bg.texture = plate_tex
	bg.centered = true
	var tw: float = 1.0
	var th: float = 1.0
	if plate_tex != null:
		tw = float(plate_tex.get_width())
		th = float(plate_tex.get_height())
	var s: float = maxf(VIEW_W / tw, VIEW_H / th)
	bg.scale = Vector2(s, s)
	bg.position = Vector2(VIEW_W * 0.5, VIEW_H * 0.5)
	bg.z_index = -20
	bg_base_scale = s
	add_child(bg)

	var tint := ColorRect.new()
	tint.color = Color(0.14, 0.08, 0.18, 0.32)
	tint.position = Vector2.ZERO
	tint.size = Vector2(VIEW_W, VIEW_H)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tint.z_index = -19
	add_child(tint)

	var grad := Gradient.new()
	grad.set_color(0, Color(0.04, 0.03, 0.07, 0.0))
	grad.set_color(1, Color(0.04, 0.03, 0.07, 0.55))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 8
	gt.height = 256
	var shade := TextureRect.new()
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.position = Vector2(0, 430)
	shade.size = Vector2(VIEW_W, 290)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.z_index = -18
	add_child(shade)
	_shadow_tex = _make_shadow()

	hero_shadow = _add_shadow(self, 0, 0, 150.0)
	hero_shadow.z_index = 2
	hero_spr = Sprite2D.new()
	hero_spr.texture = hero_tex["idle"]
	hero_spr.centered = false
	hero_spr.z_index = 5
	add_child(hero_spr)
	_place_hero()


func _make_shadow() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.55))
	g.set_color(1, Color(0, 0, 0, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.05)
	t.width = 128
	t.height = 128
	return t


func _add_shadow(parent: Node, x: float, y: float, w: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _shadow_tex
	s.centered = true
	s.position = Vector2(x, y)
	var sc: float = w / 128.0
	s.scale = Vector2(sc, sc * 0.38)
	s.z_index = -1
	parent.add_child(s)
	return s


func _place_hero() -> void:
	var h := 360.0
	var tex := hero_spr.texture
	var w: float = h * float(tex.get_width()) / float(tex.get_height())
	var s := h / float(tex.get_height())
	hero_spr.scale = Vector2(hero["face"] * s, s)
	if hero["face"] >= 0:
		hero_spr.position = Vector2(hero["x"] - w * 0.5, hero["y"] - h)
	else:
		hero_spr.position = Vector2(hero["x"] + w * 0.5, hero["y"] - h)
	if hero_shadow:
		hero_shadow.position = Vector2(hero["x"], hero["y"] + 4.0)


# ---------------------------------------------------------------- HUD
func _font_bold() -> Font:
	return main.font_bold if main else null


func _font_reg() -> Font:
	return main.font_reg if main else null


func _mk_label(txt: String, size: int, color: Color, rect: Rect2, align: int = HORIZONTAL_ALIGNMENT_LEFT, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = txt
	if _font_bold() != null:
		l.add_theme_font_override("font", _font_bold() if bold else _font_reg())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.04, 0.85))
	l.add_theme_constant_override("outline_size", 5)
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _mk_button(txt: String, rect: Rect2, size: int) -> Button:
	var b := Button.new()
	b.text = txt
	b.position = rect.position
	b.size = rect.size
	if _font_bold() != null:
		b.add_theme_font_override("font", _font_bold())
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", Color("f4ead6"))
	b.focus_mode = Control.FOCUS_NONE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.08, 0.15, 0.82)
	sb.border_color = Color(0.85, 0.72, 0.45, 0.7)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(46)
	b.add_theme_stylebox_override("normal", sb)
	var sp := sb.duplicate() as StyleBoxFlat
	sp.bg_color = Color(0.24, 0.19, 0.31, 0.95)
	b.add_theme_stylebox_override("pressed", sp)
	var sh := sb.duplicate() as StyleBoxFlat
	sh.bg_color = Color(0.17, 0.13, 0.23, 0.9)
	b.add_theme_stylebox_override("hover", sh)
	return b


func _mk_bar(rect: Rect2, fill: Color) -> ProgressBar:
	var p := ProgressBar.new()
	p.position = rect.position
	p.size = rect.size
	p.show_percentage = false
	p.max_value = 100.0
	p.value = 100.0
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.06, 0.05, 0.09, 0.85)
	bg.border_color = Color(0.85, 0.72, 0.45, 0.45)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(6)
	p.add_theme_stylebox_override("background", bg)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill
	fg.set_corner_radius_all(6)
	p.add_theme_stylebox_override("fill", fg)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 10
	add_child(hud)

	var top := Control.new()
	top.set_anchors_preset(Control.PRESET_FULL_RECT)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(top)

	# اسم البطل + صحته
	var alias: String = str(_novel().get("alias", ""))
	if alias == "":
		alias = nid
	var portrait_path := "res://assets/heroes/%s_idle.png" % alias
	if ResourceLoader.exists(portrait_path):
		var portrait := TextureRect.new()
		portrait.texture = load(portrait_path)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.position = Vector2(24, 14)
		portrait.size = Vector2(58, 84)
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_child(portrait)
	top.add_child(_mk_label(hero_name, 24, Color("f4ead6"), Rect2(92, 18, 280, 30), HORIZONTAL_ALIGNMENT_LEFT, true))
	hp_bar = _mk_bar(Rect2(92, 52, 268, 20), Color("c8443c"))
	top.add_child(hp_bar)
	hp_text = _mk_label("100 / 100", 18, Color("f0e2c8"), Rect2(366, 48, 140, 26), HORIZONTAL_ALIGNMENT_LEFT)
	top.add_child(hp_text)

	lvl_label = _mk_label("مستوى %d" % lvl, 19, Color("e8c98a"), Rect2(92, 74, 268, 24), HORIZONTAL_ALIGNMENT_LEFT)
	top.add_child(lvl_label)
	wave_label = _mk_label("", 22, Color("d9b978"), Rect2(480, 18, 320, 30), HORIZONTAL_ALIGNMENT_CENTER, true)
	top.add_child(wave_label)

	score_label = _mk_label("", 20, Color("a196b0"), Rect2(950, 20, 300, 30), HORIZONTAL_ALIGNMENT_RIGHT)
	top.add_child(score_label)

	# شريط الوحش
	boss_box = Control.new()
	boss_box.position = Vector2(340, 74)
	boss_box.size = Vector2(600, 60)
	boss_box.visible = false
	boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(boss_box)
	boss_text = _mk_label("", 20, Color("e8c98a"), Rect2(0, 0, 600, 24), HORIZONTAL_ALIGNMENT_CENTER, true)
	boss_box.add_child(boss_text)
	boss_bar = _mk_bar(Rect2(0, 28, 600, 16), Color("8b2f6a"))
	boss_box.add_child(boss_bar)

	toast_label = _mk_label("", 30, Color("f0d9a0"), Rect2(0, 150, 1280, 44), HORIZONTAL_ALIGNMENT_CENTER, true)
	toast_label.modulate.a = 0.0
	top.add_child(toast_label)

	# أزرار
	var atk := _mk_button("اضرب", Rect2(1110, 560, 140, 140), 30)
	atk.pressed.connect(do_attack)
	top.add_child(atk)
	var sk := _mk_button("مهارة", Rect2(975, 610, 118, 90), 22)
	sk.pressed.connect(do_skill)
	top.add_child(sk)
	summon_btn = _mk_button("استدعاء", Rect2(1108, 448, 142, 66), 21)
	summon_btn.disabled = true
	summon_btn.pressed.connect(do_summon)
	top.add_child(summon_btn)
	summon_bar = _mk_bar(Rect2(1108, 520, 142, 9), Color("6a4fb0"))
	summon_bar.value = 0.0
	top.add_child(summon_bar)
	var quit := _mk_button("خروج", Rect2(30, 655, 110, 46), 20)
	quit.pressed.connect(func(): main.show_chapters(nid))
	top.add_child(quit)

	# عصا التحكم
	var joy := Control.new()
	joy.set_script(load("res://scripts/joy.gd"))
	joy.set("battle", self)
	top.add_child(joy)
	joy_node = joy

	_build_overlays(top)


func _build_overlays(parent: Control) -> void:
	win_box = Control.new()
	win_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	win_box.visible = false
	win_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(win_box)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.04, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	win_box.add_child(dim)
	var panel := Panel.new()
	panel.position = Vector2(390, 180)
	panel.size = Vector2(500, 356)
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.09, 0.07, 0.13, 0.97)
	psb.border_color = Color(0.85, 0.72, 0.45, 0.8)
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(14)
	panel.add_theme_stylebox_override("panel", psb)
	win_box.add_child(panel)
	panel.add_child(_mk_label("انتهت المرحلة", 40, Color("d9b978"), Rect2(20, 26, 460, 56), HORIZONTAL_ALIGNMENT_CENTER, true))
	panel.add_child(_mk_label("الفصل %d · %s" % [ch_num, ch_title], 22, Color("f4ead6"), Rect2(20, 92, 460, 60), HORIZONTAL_ALIGNMENT_CENTER))
	var gold_lbl := _mk_label("", 24, Color("e8c98a"), Rect2(20, 150, 460, 34), HORIZONTAL_ALIGNMENT_CENTER)
	gold_lbl.name = "GoldLabel"
	panel.add_child(gold_lbl)
	panel.add_child(_mk_label("الوحش: " + str(st.get("boss", "")) + " — " + str(st["ability"]["name"]), 19, Color("a196b0"), Rect2(20, 182, 460, 26), HORIZONTAL_ALIGNMENT_CENTER))
	var stats_lbl := _mk_label("", 18, Color("a196b0"), Rect2(20, 208, 460, 24), HORIZONTAL_ALIGNMENT_CENTER)
	stats_lbl.name = "StatsLabel"
	panel.add_child(stats_lbl)
	var nxt := _mk_button("التالي", Rect2(60, 250, 180, 62), 24)
	nxt.pressed.connect(func(): main.next_chapter(nid, ch_num))
	panel.add_child(nxt)
	var out := _mk_button("الفصول", Rect2(260, 250, 180, 62), 24)
	out.pressed.connect(func(): main.show_chapters(nid))
	panel.add_child(out)

	lose_box = Control.new()
	lose_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	lose_box.visible = false
	lose_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(lose_box)
	var dim2 := ColorRect.new()
	dim2.color = Color(0.02, 0.01, 0.04, 0.78)
	dim2.set_anchors_preset(Control.PRESET_FULL_RECT)
	lose_box.add_child(dim2)
	var panel2 := Panel.new()
	panel2.position = Vector2(390, 220)
	panel2.size = Vector2(500, 280)
	panel2.add_theme_stylebox_override("panel", psb)
	lose_box.add_child(panel2)
	panel2.add_child(_mk_label("سقطت", 42, Color("c8443c"), Rect2(20, 24, 460, 60), HORIZONTAL_ALIGNMENT_CENTER, true))
	panel2.add_child(_mk_label("الظلال كانت أقوى هذه المرة", 22, Color("f4ead6"), Rect2(20, 92, 460, 40), HORIZONTAL_ALIGNMENT_CENTER))
	var retry := _mk_button("حاول تاني", Rect2(60, 170, 180, 62), 24)
	retry.pressed.connect(func(): main.start_battle(nid, ch_num))
	panel2.add_child(retry)
	var out2 := _mk_button("الفصول", Rect2(260, 170, 180, 62), 24)
	out2.pressed.connect(func(): main.show_chapters(nid))
	panel2.add_child(out2)


func _toast(txt: String, secs: float = 1.8) -> void:
	toast_label.text = txt
	toast_label.modulate.a = 1.0
	toast_t = secs


# ---------------------------------------------------------------- foes
func _spawn_wave() -> void:
	var counts: Array = st["waves"]
	var n: int = counts[mini(wave, counts.size() - 1)]
	var tier: int = st["tier"]
	var hp_mul: float = st["hp_mul"]
	var nv := _novel()
	var tint := Color(1, 1, 1)
	if nv.has("tint"):
		var t: Array = nv["tint"]
		tint = Color(t[0], t[1], t[2])
	var foe_scale: float = float(nv.get("foe_scale", 1.0))
	var noun: String = str(nv.get("noun", ""))
	ranged_allowed = (noun == "ظلّ" or noun == "نسخة")
	for i in n:
		var variant: String = ["a", "b", "c"][(wave + i) % 3]
		var is_ranged: bool = ranged_allowed and ((wave + i) % 3 == 2)
		var is_elite: bool = (wave == int(st["waves"].size()) - 1) and i == 0
		var hp: float = (14.0 + tier * 12.0) * hp_mul
		if is_elite:
			hp *= 2.2
		var f := {
			"kind": ("ranged" if is_ranged else "minion"),
			"x": randf_range(220.0, 1060.0),
			"y": randf_range(440.0, 520.0),
			"hp": hp, "hp_max": hp,
			"spd": 34.0 + tier * 12.0 + randf() * 10.0,
			"dmg": (6.0 + tier * 3.0) * (1.3 if is_elite else 1.0),
			"atk_t": 0.0, "phase": randf() * TAU, "size": 0.9 + randf() * 0.25,
			"variant": variant, "dead": false, "fade": 1.0,
		}
		var sh := _add_shadow(self, f["x"], f["y"] + 2.0, 110.0 * float(f["size"]))
		var s := Sprite2D.new()
		s.texture = foe_tex[variant]
		s.centered = false
		s.modulate = tint.darkened(0.35) if is_ranged else (tint.lightened(0.18) if is_elite else tint)
		s.z_index = 3
		add_child(s)
		f["node"] = s
		f["shadow"] = sh
		foes.append(f)
		_place_foe(f)
	wave += 1
	_toast("موجة %d من %d" % [wave, counts.size()], 1.8)
	_update_hud()


func _boss_variant() -> String:
	var v := ["a", "b", "c"]
	return v[abs(nid.hash()) % 3]


func _spawn_boss() -> void:
	var hp: float = 240.0 * float(st["hp_mul"])
	boss = {
		"kind": "boss",
		"x": VIEW_W * 0.755, "y": 548.0,
		"hp": hp, "hp_max": hp,
		"spd": 26.0, "dmg": 12.0 + float(st["tier"]) * 5.0,
		"atk_t": 0.0, "phase": 0.0, "size": 2.1,
		"variant": _boss_variant(), "dead": false, "fade": 1.0,
	}
	var nv2 := _novel()
	if nv2.has("tint"):
		var t2: Array = nv2["tint"]
		boss["tint"] = Color(t2[0], t2[1], t2[2])
	boss["size"] = 1.45 * float(nv2.get("foe_scale", 1.0))
	boss["shadow"] = _add_shadow(self, boss["x"], float(boss["y"]) + 2.0, 170.0)
	var aura := Sprite2D.new()
	aura.texture = _shadow_tex
	aura.centered = true
	aura.position = Vector2(boss["x"], float(boss["y"]) - 150.0)
	aura.scale = Vector2(2.3, 1.9)
	var bc: Color = boss.get("tint", Color(1, 1, 1))
	aura.modulate = Color(bc.r, bc.g, bc.b, 0.28)
	aura.z_index = 2
	add_child(aura)
	boss["aura"] = aura
	var s := Sprite2D.new()
	s.texture = foe_tex[boss["variant"]]
	s.centered = false
	s.modulate = boss["tint"] if boss.has("tint") else Color(1, 1, 1)
	s.z_index = 4
	add_child(s)
	boss["node"] = s
	_place_foe(boss)
	has_boss = true
	phase = "boss"
	boss_box.visible = true
	boss_text.text = str(st["boss"]) + " — " + str(st["ability"]["name"])
	_play_sfx("roar", 0.85)
	_update_hud()


func _place_foe(f: Dictionary) -> void:
	var s: Sprite2D = f["node"]
	var h: float = 240.0 * float(f["size"])
	var tex: Texture2D = s.texture
	var w: float = h * float(tex.get_width()) / float(tex.get_height())
	var sc := h / float(tex.get_height())
	if f.has("lunge") and float(f["lunge"]) > 0.0:
		sc *= 1.0 + 0.10 * (float(f["lunge"]) / 0.2)
	s.scale = Vector2(sc, sc)
	s.position = Vector2(f["x"] - w * 0.5, f["y"] - h)
	s.modulate.a = f["fade"]
	if f.has("shadow") and f["shadow"]:
		f["shadow"].position = Vector2(f["x"], float(f["y"]) + 2.0)
		f["shadow"].modulate.a = f["fade"]
	if f.has("aura") and f["aura"]:
		var t2 := Time.get_ticks_msec() / 1000.0
		f["aura"].position = Vector2(f["x"], float(f["y"]) - 150.0)
		var kk: float = 1.0 + sin(t2 * 2.2) * 0.07
		f["aura"].scale = Vector2(2.3 * kk, 1.9 * kk)


func _nearest_foe():
	var best = null
	var bd := 1e9
	for f in foes:
		if f["dead"]:
			continue
		var d: float = Vector2(f["x"] - hero["x"], f["y"] - hero["y"]).length()
		if d < bd:
			bd = d
			best = f
	if has_boss and not boss["dead"]:
		var d2: float = Vector2(boss["x"] - hero["x"], boss["y"] - hero["y"]).length()
		if d2 < bd:
			best = boss
	return best


# ---------------------------------------------------------------- input
func _unhandled_input(event: InputEvent) -> void:
	if phase == "over":
		return
	if event is InputEventScreenTouch:
		if event.pressed and event.position.x < 640.0 and joy_id == -1:
			joy_id = event.index
			joy_center = event.position
		elif not event.pressed and event.index == joy_id:
			joy_id = -1
			joy_vec = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == joy_id:
		joy_vec = ((event.position - joy_center) / joy_radius).limit_length(1.0)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and event.position.x < 640.0:
			joy_mouse = true
			joy_center = event.position
		elif not event.pressed:
			joy_mouse = false
			joy_vec = Vector2.ZERO
	elif event is InputEventMouseMotion and joy_mouse:
		joy_vec = ((event.position - joy_center) / joy_radius).limit_length(1.0)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
			do_attack()
		elif event.keycode == KEY_E:
			do_skill()
		elif event.keycode == KEY_ESCAPE:
			main.show_chapters(nid)


func paint_joystick(c: CanvasItem) -> void:
	var base := joy_center
	c.draw_circle(base, joy_radius, Color(1, 1, 1, 0.07))
	c.draw_arc(base, joy_radius, 0.0, TAU, 48, Color(0.85, 0.72, 0.45, 0.4), 2.0, true)
	var knob := base + joy_vec * joy_radius * 0.72
	c.draw_circle(knob, 34.0, Color(0.85, 0.72, 0.45, 0.55))


func _read_move() -> Vector2:
	var mv := Vector2.ZERO
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		mv.x -= 1.0
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		mv.x += 1.0
	if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
		mv.y -= 1.0
	if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
		mv.y += 1.0
	if joy_vec.length() > 0.18:
		mv = joy_vec
	return mv.limit_length(1.0)


# ---------------------------------------------------------------- combat
func do_attack() -> void:
	if phase == "over" or atk_cd > 0.0:
		return
	# مساعدة التصويب: البطل يلفّ ناحية أقرب عدو قريب قبل الضربة
	var target = null
	var bd := 170.0
	for f in _all_foes():
		if f["dead"]:
			continue
		var dd: float = Vector2(f["x"] - hero["x"], f["y"] - hero["y"]).length()
		if dd < bd:
			bd = dd
			target = f
	if target != null:
		hero["face"] = 1 if float(target["x"]) >= float(hero["x"]) else -1
	atk_cd = 0.42
	hero_state = "attack"
	hero_anim = 0.0
	hit_pending = true


func do_skill() -> void:
	if phase == "over" or sk_cd > 0.0:
		return
	sk_cd = 7.5
	hero_state = "skill"
	hero_anim = 0.0
	shake = 12.0
	_toast("مهارة: هبّة العصا", 1.2)
	var r := 215.0
	for f in _all_foes():
		if f["dead"]:
			continue
		if Vector2(f["x"] - hero["x"], f["y"] - hero["y"]).length() < r:
			_hit_foe(f, (hero["dmg"] * 2.4 + 8.0) * dmg_mul)


func _all_foes() -> Array:
	var out := foes.duplicate()
	if has_boss:
		out.append(boss)
	return out


func _spawn_slash() -> void:
	_play_sfx("slash", 1.0 + randf_range(-0.08, 0.08))
	var fx = load("res://scripts/slash_fx.gd").new()
	fx.face = int(hero["face"])
	fx.position = Vector2(float(hero["x"]) + fx.face * 34.0, float(hero["y"]) - 150.0)
	add_child(fx)


func _apply_melee() -> void:
	_spawn_slash()
	var reach := 132.0
	for f in _all_foes():
		if f["dead"]:
			continue
		var dx: float = f["x"] - hero["x"]
		var dy: float = f["y"] - hero["y"]
		var in_front: bool = (dx > -24.0) if hero["face"] > 0 else (dx < 24.0)
		if in_front and absf(dy) < 96.0 and absf(dx) < reach:
			_hit_foe(f, (hero["dmg"] + 3.0 * float(st["tier"])) * dmg_mul)


func _hit_foe(f: Dictionary, dmg: float) -> void:
	f["hp"] = float(f["hp"]) - dmg
	_play_sfx("hit", 1.0 + randf_range(-0.1, 0.1))
	hitstop = 0.05
	var base: Color = f.get("tint", Color(1, 1, 1))
	f["node"].modulate = Color(base.r * 1.5, base.g * 1.5, base.b * 1.5)
	if float(f["hp"]) <= 0.0 and not f["dead"]:
		f["dead"] = true
		kills += 1
		gold_gained += 4
		shadow = minf(100.0, shadow + (34.0 if f["kind"] == "boss" else 17.0))
		_gain_xp(20 if f["kind"] == "boss" else 4)
		_refresh_summon()
		if f["kind"] == "boss":
			shake = 18.0
	_update_hud()


func _xp_need(l: int) -> int:
	return 40 + (l - 1) * 40


func _gain_xp(amt: int) -> void:
	xp += amt
	var ups := 0
	while xp >= _xp_need(lvl) and lvl < 99:
		xp -= _xp_need(lvl)
		lvl += 1
		ups += 1
	if ups > 0:
		hero["dmg"] = 12.0 + 2.0 * (lvl - 1)
		hero["hp_max"] = 100.0 + 8.0 * (lvl - 1)
		hero["hp"] = float(hero["hp_max"])
		if lvl_label:
			lvl_label.text = "مستوى %d" % lvl
		levelup_flash = 0.8
		shake = 10.0
		_toast("مستوى %d — قوتك زادت" % lvl, 2.0)
		_play_sfx("win", 1.25)
	if main:
		main.levels[nid] = lvl
		main.xps[nid] = xp
		main.save_game()


func _refresh_summon() -> void:
	if summon_btn == null:
		return
	summon_btn.disabled = shadow < 100.0 or phase == "over"
	if summon_bar:
		summon_bar.value = shadow


func do_summon() -> void:
	if shadow < 100.0 or phase == "over":
		return
	shadow = 0.0
	_refresh_summon()
	for i in 2:
		var a := {
			"x": float(hero["x"]) + (110.0 if i == 0 else -110.0),
			"y": float(hero["y"]) - 20.0,
			"life": 15.0, "atk_t": 0.4, "face": int(hero["face"]),
		}
		var sp := Sprite2D.new()
		sp.texture = foe_tex["b"]
		sp.centered = false
		sp.modulate = Color(0.30, 0.24, 0.55, 0.85)
		sp.z_index = 4
		add_child(sp)
		a["node"] = sp
		_place_ally(a)
		allies.append(a)
	shake = 8.0
	_toast("جيش الظلال — ظلّان يقاتلان معك", 2.0)
	_play_sfx("roar", 1.3)


func _place_ally(a: Dictionary) -> void:
	var sp: Sprite2D = a["node"]
	var h := 300.0
	var tex: Texture2D = sp.texture
	var w: float = h * float(tex.get_width()) / float(tex.get_height())
	var sc := h / float(tex.get_height())
	sp.scale = Vector2(sc, sc)
	sp.position = Vector2(float(a["x"]) - w * 0.5, float(a["y"]) - h)


func _update_allies(dt: float) -> void:
	var pool: Array = []
	for f in foes:
		if not f["dead"]:
			pool.append(f)
	if has_boss and not boss["dead"]:
		pool.append(boss)
	var keep: Array = []
	for a in allies:
		a["life"] = float(a["life"]) - dt
		a["atk_t"] = float(a["atk_t"]) - dt
		if float(a["life"]) <= 0.0:
			a["node"].queue_free()
			continue
		if pool.size() > 0:
			var t = pool[0]
			var bd := 1e9
			for f in pool:
				var d: float = Vector2(float(f["x"]) - float(a["x"]), float(f["y"]) - float(a["y"])).length()
				if d < bd:
					bd = d
					t = f
			var dx: float = float(t["x"]) - float(a["x"])
			var dy: float = float(t["y"]) - float(a["y"])
			var dd: float = Vector2(dx, dy).length()
			if dd > 70.0:
				a["x"] = float(a["x"]) + (dx / maxf(dd, 0.001)) * 170.0 * dt
				a["y"] = float(a["y"]) + (dy / maxf(dd, 0.001)) * 80.0 * dt
				a["face"] = 1 if dx > 0.0 else -1
			elif float(a["atk_t"]) <= 0.0:
				a["atk_t"] = 0.85
				_hit_foe(t, float(hero["dmg"]) * 0.7)
		a["node"].modulate.a = clampf(float(a["life"]) / 3.0, 0.0, 0.85)
		_place_ally(a)
		keep.append(a)
	allies = keep


func _fire_shot(f: Dictionary) -> void:
	var from := Vector2(float(f["x"]), float(f["y"]) - 120.0)
	var to := Vector2(float(hero["x"]), float(hero["y"]) - 120.0)
	var dir := (to - from).normalized()
	var sp := Sprite2D.new()
	sp.texture = _shadow_tex
	sp.centered = true
	sp.position = from
	sp.scale = Vector2(0.42, 0.42)
	sp.modulate = Color(0.95, 0.55, 0.35, 0.95)
	sp.z_index = 5
	add_child(sp)
	shots.append({"node": sp, "vx": dir.x * 260.0, "vy": dir.y * 260.0, "life": 3.0, "dmg": float(f["dmg"]) * 0.8})
	_play_sfx("slash", 0.7)


func _update_shots(dt: float) -> void:
	var keep: Array = []
	for sh in shots:
		sh["life"] = float(sh["life"]) - dt
		var n: Sprite2D = sh["node"]
		n.position += Vector2(float(sh["vx"]), float(sh["vy"])) * dt
		var hp := Vector2(float(hero["x"]), float(hero["y"]) - 120.0)
		var hit: bool = n.position.distance_to(hp) < 46.0
		if hit:
			_hurt_hero(float(sh["dmg"]))
			n.queue_free()
			continue
		if float(sh["life"]) <= 0.0 or n.position.x < -60.0 or n.position.x > VIEW_W + 60.0:
			n.queue_free()
			continue
		keep.append(sh)
	shots = keep


func _hurt_hero(dmg: float) -> void:
	if smoke or hero_inv > 0.0 or phase == "over":
		return
	hero["hp"] = maxf(0.0, float(hero["hp"]) - dmg)
	_play_sfx("hurt", 1.0)
	hero_inv = 0.6
	hero_state = "hurt"
	hero_anim = 0.0
	shake = 9.0
	_update_hud()
	if float(hero["hp"]) <= 0.0:
		_lose()


func _update_hud() -> void:
	if hp_bar == null:
		return
	hp_bar.value = clampf(float(hero["hp"]) / float(hero["hp_max"]) * 100.0, 0.0, 100.0)
	hp_text.text = "%d / %d" % [int(hero["hp"]), int(hero["hp_max"])]
	wave_label.text = "موجة %d من %d" % [mini(wave, 3), st["waves"].size()] if phase != "boss" else "الوحش"
	score_label.text = "قتلات %d  ·  ذهب %d" % [kills, gold_gained]
	if has_boss:
		boss_bar.value = clampf(float(boss["hp"]) / float(boss["hp_max"]) * 100.0, 0.0, 100.0)


# ---------------------------------------------------------------- loop
func _process(delta: float) -> void:
	if phase == "over":
		_animate(delta)
		return
	var dt := delta * time_scale
	elapsed += dt
	if hitstop > 0.0:
		hitstop -= delta
		dt *= 0.22

	if toast_t > 0.0:
		toast_t -= dt
		toast_label.modulate.a = clampf(toast_t, 0.0, 1.0)
	if shake > 0.0:
		shake = maxf(0.0, shake - dt * 40.0)
		position = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	else:
		position = Vector2.ZERO
	if slow_t > 0.0:
		slow_t -= dt
	if fog_t > 0.0:
		fog_t -= dt

	# حركة البطل
	var mv := Vector2.ZERO
	if autoplay:
		var t = _nearest_foe()
		if t != null:
			var d := Vector2(t["x"] - hero["x"], t["y"] - hero["y"])
			if d.length() > 96.0:
				mv = d.normalized()
			elif atk_cd <= 0.0:
				do_attack()
		if shadow >= 100.0:
			do_summon()
	else:
		mv = _read_move()

	if mv.length() > 0.05:
		var spd: float = float(hero["speed"]) * (0.55 if slow_t > 0.0 else 1.0)
		hero["x"] = clampf(float(hero["x"]) + mv.x * spd * dt, 110.0, 1170.0)
		hero["y"] = clampf(float(hero["y"]) + mv.y * spd * 0.55 * dt, 500.0, 662.0)
		if absf(mv.x) > 0.05:
			hero["face"] = 1 if mv.x > 0.0 else -1
		if hero_state == "idle":
			hero_state = "run"
	elif hero_state == "run":
		hero_state = "idle"

	atk_cd = maxf(0.0, atk_cd - dt)
	sk_cd = maxf(0.0, sk_cd - dt)
	hero_inv = maxf(0.0, hero_inv - dt)
	hero_anim += dt

	if hero_state == "attack" and hit_pending and hero_anim > 0.16:
		hit_pending = false
		_apply_melee()
	if hero_state == "attack" and hero_anim > 0.42:
		hero_state = "idle"
	if hero_state == "skill" and hero_anim > 0.9:
		hero_state = "idle"
	if hero_state == "hurt" and hero_anim > 0.35:
		hero_state = "idle"

	_animate(delta)

	# الأعداء
	for f in _all_foes():
		if f["dead"]:
			f["fade"] = maxf(0.0, float(f["fade"]) - dt * 2.0)
			if f["node"]:
				f["node"].modulate.a = f["fade"]
			continue
		var dx: float = float(hero["x"]) - float(f["x"])
		var dy: float = float(hero["y"]) - float(f["y"])
		var d := Vector2(dx, dy).length()
		if d < 0.001:
			d = 0.001
		var stop := 92.0 if f["kind"] == "boss" else 58.0
		if f["kind"] == "ranged":
			# العدو البعيد يقف على مسافة ويرمي
			if d > 330.0:
				var sp2: float = float(f["spd"]) * (0.5 if slow_t > 0.0 else 1.0)
				f["x"] = float(f["x"]) + (dx / d) * sp2 * dt
				f["y"] = float(f["y"]) + (dy / d) * sp2 * 0.45 * dt
			elif d < 210.0:
				var sp3: float = float(f["spd"]) * 0.8
				f["x"] = float(f["x"]) - (dx / d) * sp3 * dt
				f["y"] = float(f["y"]) - (dy / d) * sp3 * 0.45 * dt
			f["x"] = clampf(float(f["x"]), 90.0, 1190.0)
			f["y"] = clampf(float(f["y"]), 445.0, 545.0)
			f["atk_t"] = float(f["atk_t"]) - dt
			if float(f["atk_t"]) <= 0.0 and d < 620.0:
				f["atk_t"] = 2.4
				_fire_shot(f)
			f["phase"] = float(f["phase"]) + dt * 2.0
			if f["node"]:
				_place_foe(f)
			continue
		if d > stop:
			var sp: float = float(f["spd"]) * (0.5 if slow_t > 0.0 else 1.0)
			f["x"] = float(f["x"]) + (dx / d) * sp * dt
			f["y"] = float(f["y"]) + (dy / d) * sp * 0.45 * dt
		f["x"] = clampf(float(f["x"]), 90.0, 1190.0)
		f["y"] = clampf(float(f["y"]), 445.0, 545.0)
		f["phase"] = float(f["phase"]) + dt * 2.0
		if f.has("lunge") and float(f["lunge"]) > 0.0:
			f["lunge"] = maxf(0.0, float(f["lunge"]) - dt)
		if d < stop + 14.0:
			f["atk_t"] = float(f["atk_t"]) - dt
			if float(f["atk_t"]) <= 0.0:
				f["atk_t"] = 1.1 if f["kind"] == "boss" else 1.4
				f["lunge"] = 0.2
				_hurt_hero(float(f["dmg"]))
		# ارتداد الضربة
		if f["node"]:
			var base2: Color = f.get("tint", Color(1, 1, 1))
			f["node"].modulate = f["node"].modulate.lerp(Color(base2.r, base2.g, base2.b, float(f["fade"])), 0.25)
		_place_foe(f)

	_update_allies(dt)
	_update_shots(dt)

	# مهارة الوحش
	if has_boss and not boss["dead"]:
		boss_abil_t -= dt
		if boss_abil_t <= 0.0:
			boss_abil_t = 7.0
			_cast_boss_ability()

	# انتقال الموجات
	var alive := 0
	for f in foes:
		if not f["dead"]:
			alive += 1
	if phase == "wave" and alive == 0:
		phase = "gap"
		gap_t = 0.9
	elif phase == "gap":
		gap_t -= dt
		if gap_t <= 0.0:
			if wave < int(st["waves"].size()):
				phase = "wave"
				_spawn_wave()
			else:
				_spawn_boss()
	elif phase == "boss" and boss["dead"] and float(boss["fade"]) <= 0.0:
		_win()

	# تنظيف
	var keep: Array = []
	for f in foes:
		if f["dead"] and float(f["fade"]) <= 0.0:
			f["node"].queue_free()
		else:
			keep.append(f)
	foes = keep


func _cast_boss_ability() -> void:
	var kind: String = st["ability"]["kind"]
	match kind:
		"slow":
			slow_t = 3.2
			shake = 14.0
			_play_sfx("roar", 1.15)
			_toast("زعزعة — الأرض بتتهزّ", 1.6)
		"drain":
			hero["hp"] = maxf(1.0, float(hero["hp"]) - 14.0)
			_update_hud()
			_toast("صرخة — سحب منك", 1.6)
		"fog":
			fog_t = 2.6
			_toast("غبار — الغبار غطّى", 1.6)
		"dash":
			_toast("هبّة — اندفع", 1.4)
			boss["x"] = float(hero["x"])
			boss["y"] = float(hero["y"]) - 60.0


func _animate(_delta: float) -> void:
	# حركة خفيفة في الخلفية: انزلاق بطيء + تنفّس في المقاس
	if bg_sprite:
		var t := Time.get_ticks_msec() / 1000.0
		bg_sprite.position = Vector2(VIEW_W * 0.5 + sin(t * 0.18) * 9.0, VIEW_H * 0.5 + cos(t * 0.13) * 5.0)
		var k: float = 1.0 + sin(t * 0.09) * 0.012
		bg_sprite.scale = Vector2(bg_base_scale * k, bg_base_scale * k)
	hero_spr.texture = _hero_frame()
	_place_hero()
	if fog_t > 0.0:
		hero_spr.modulate = Color(0.7, 0.7, 0.75)
	elif hero_inv > 0.0:
		hero_spr.modulate = Color(1, 1, 1, 0.65 if int(Time.get_ticks_msec() / 80) % 2 == 0 else 1.0)
	elif levelup_flash > 0.0:
		levelup_flash -= _delta
		var k: float = clampf(levelup_flash / 0.8, 0.0, 1.0)
		hero_spr.modulate = Color(1.0 + k * 0.8, 1.0 + k * 0.6, 1.0 + k * 0.2, 1.0)
	else:
		hero_spr.modulate = Color(1, 1, 1)


func _hero_frame() -> Texture2D:
	if hero_state == "attack":
		if hero_anim < 0.14:
			return hero_tex["atk1"]
		elif hero_anim < 0.28:
			return hero_tex["atk2"]
		return hero_tex["atk3"]
	if hero_state == "skill":
		if hero_anim < 0.3:
			return hero_tex["sk1"]
		elif hero_anim < 0.6:
			return hero_tex["sk2"]
		return hero_tex["sk3"]
	if hero_state == "hurt":
		return hero_tex["h1"] if hero_anim < 0.15 else hero_tex["h2"]
	if hero_state == "run":
		var i := int(Time.get_ticks_msec() / 90) % 4 + 1
		return hero_tex["run%d" % i]
	var k := int(Time.get_ticks_msec() / 220) % 3
	return [hero_tex["idle"], hero_tex["idle_b"], hero_tex["idle_c"]][k]


# ---------------------------------------------------------------- end states
func _win() -> void:
	phase = "over"
	gold_gained = 40 + ch_num * 12 + kills * 2
	if main:
		main.chapter_won(nid, ch_num, gold_gained)
	var lbl := win_box.find_child("GoldLabel", true, false)
	if lbl:
		lbl.text = "+%d ذهب  ·  خبرة %d  ·  مستوى %d" % [gold_gained, xp, lvl]
	var st_lbl := win_box.find_child("StatsLabel", true, false)
	if st_lbl:
		st_lbl.text = "قتلات %d  ·  الوقت %d:%02d" % [kills, int(elapsed) / 60, int(elapsed) % 60]
	win_box.visible = true
	win_box.mouse_filter = Control.MOUSE_FILTER_STOP
	_play_sfx("win", 1.0)
	finished.emit(true, gold_gained)


func _lose() -> void:
	phase = "over"
	lose_box.visible = true
	lose_box.mouse_filter = Control.MOUSE_FILTER_STOP
	finished.emit(false, 0)
