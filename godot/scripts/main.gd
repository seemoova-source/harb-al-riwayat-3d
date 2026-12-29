extends Control
## «حرب الروايات» — شاشة البداية (رف الروايات) + فصول الرواية + تشغيل المرحلة

const NovelData = preload("res://scripts/novels.gd")

var NovelDataRef = NovelData
const BattleScript = preload("res://scripts/battle.gd")

const LINKS := [
	{"name": "نوفل فليكس", "url": "https://novelflex.online/platform/stories/7f30d012-0ce7-4168-8cff-345032a5bcd1"},
	{"name": "تليجرام", "url": "https://t.me/seemoova_novels"},
	{"name": "يوتيوب", "url": "https://www.youtube.com/@seemoova-m2n"},
	{"name": "تيك توك", "url": "https://www.tiktok.com/@seemoova2"},
	{"name": "إنستجرام", "url": "https://www.instagram.com/seemoova/"},
	{"name": "إنستجرام (حقيقة)", "url": "https://www.instagram.com/haqiqa2026/"},
	{"name": "فيسبوك", "url": "https://www.facebook.com/seemoova"},
	{"name": "بينتريست", "url": "https://www.pinterest.com/seemoova/"},
	{"name": "ديلي موشن", "url": "https://www.dailymotion.com/user/seemoova"},
	{"name": "مكتبة السراج (ويب)", "url": "https://seemoova-source.github.io/siraj-web/reading/"},
	{"name": "سبع فصول", "url": "https://seemoova-source.github.io/seven-chapters/"},
	{"name": "ميديافاير (كل الملفات)", "url": "https://www.mediafire.com/folder/16blvi5iysxqm"},
]

const GAME_VERSION := "0.9.12"

# novels whose world already exists in the 3D arena; their first chapter opens
# there instead of in the 2D battle. The rest keep the 2D battle until the 3D
# side covers them, so nothing is taken away from the player.
const STAGE3D := {"wadi": 1, "mamlaka": 2, "qatil": 3, "man": 4, "qalam": 5, "athir": 6, "ughniya": 7, "samt": 8, "samtk": 9, "ahd": 10, "noah": 11}

const GOLD := Color("d9b978")
const CREAM := Color("f4ead6")
const MUTED := Color("a196b0")
const DARK := Color("0b0910")

var gold: int = 0
var cleared: Dictionary = {}
var levels: Dictionary = {}
var last_play: Dictionary = {}
var xps: Dictionary = {}

var screens: Control
var toast_label: Label
var toast_t: float = 0.0
var font_reg: Font
var font_bold: Font
var battle_node: Node = null
var screen := "shelf"
var cur_nid := "wadi"
var smoke_nid := "wadi"


func _ready() -> void:
	font_reg = load("res://assets/fonts/Amiri-Regular.ttf")
	font_bold = load("res://assets/fonts/Amiri-Bold.ttf")
	var th := Theme.new()
	th.default_font = font_reg
	th.default_font_size = 22
	theme = th
	load_save()

	screens = Control.new()
	screens.set_anchors_preset(Control.PRESET_FULL_RECT)
	screens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screens)

	toast_label = _label("", 34, GOLD, Rect2(0, 96, _vw(), 60), HORIZONTAL_ALIGNMENT_CENTER, true)
	toast_label.modulate.a = 0.0
	add_child(toast_label)

	show_shelf()
	_run_auto()
	if "--savetest" in OS.get_cmdline_user_args():
		gold = 123
		cleared = {"wadi": 3}
		levels = {"fire": 4}
		save_game()
		print("SAVETEST wrote, main_exists=", FileAccess.file_exists(SAVE_PATH), " bak_exists=", FileAccess.file_exists(SAVE_BAK))
		get_tree().quit()


func _notification(what: int) -> void:
	# زر الرجوع في أندرويد: يرجع خطوة واحدة مش يقفل اللعبة
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if screen == "battle":
			show_chapters(cur_nid)
		elif screen == "chapters" or screen == "about":
			show_shelf()


func _process(delta: float) -> void:
	if toast_t > 0.0:
		toast_t -= delta
		toast_label.modulate.a = clampf(toast_t, 0.0, 1.0)


func toast(txt: String, secs: float = 1.8) -> void:
	toast_label.text = txt
	toast_label.modulate.a = 1.0
	toast_t = secs


# ---------------------------------------------------------------- helpers
func _rule(y: float) -> ColorRect:
	var line := ColorRect.new()
	line.color = Color(0.85, 0.72, 0.45, 0.35)
	line.position = Vector2(240, y)
	line.size = Vector2(_vw() - 480, 2)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


func _vw() -> float:
	var v := get_viewport()
	return v.get_visible_rect().size.x if v != null else 1280.0


func _vh() -> float:
	var v := get_viewport()
	return v.get_visible_rect().size.y if v != null else 720.0


func _label(txt: String, size: int, color: Color, rect: Rect2, align: int = HORIZONTAL_ALIGNMENT_CENTER, bold: bool = false, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", font_bold if bold else font_reg)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _button(txt: String, rect: Rect2, size: int = 22) -> Button:
	var b := Button.new()
	b.text = txt
	b.position = rect.position
	b.size = rect.size
	b.add_theme_font_override("font", font_bold)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("1b1726")
	sb.border_color = Color(0.85, 0.72, 0.45, 0.55)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	b.add_theme_stylebox_override("normal", sb)
	var sh := sb.duplicate() as StyleBoxFlat
	sh.bg_color = Color("2a2338")
	b.add_theme_stylebox_override("hover", sh)
	var sp := sb.duplicate() as StyleBoxFlat
	sp.bg_color = Color("3a2f4a")
	b.add_theme_stylebox_override("pressed", sp)
	var sd := sb.duplicate() as StyleBoxFlat
	sd.bg_color = Color("131020")
	sd.border_color = Color(0.5, 0.45, 0.55, 0.25)
	b.add_theme_stylebox_override("disabled", sd)
	return b


func _clear_screens() -> void:
	battle_node = null
	for c in screens.get_children():
		screens.remove_child(c)
		c.queue_free()


func _backdrop() -> void:
	var bg := ColorRect.new()
	bg.color = DARK
	bg.position = Vector2.ZERO
	bg.size = Vector2(_vw(), _vh())
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screens.add_child(bg)
	var warm := ColorRect.new()
	warm.color = Color(0.16, 0.10, 0.06, 0.55)
	warm.position = Vector2(0, 470)
	warm.size = Vector2(_vw(), 250)
	warm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screens.add_child(warm)


# ---------------------------------------------------------------- shelf
func show_shelf() -> void:
	screen = "shelf"
	_clear_screens()
	_backdrop()
	screens.add_child(_label("حرب الروايات", 60, GOLD, Rect2(0, 22, _vw(), 74), HORIZONTAL_ALIGNMENT_CENTER, true))
	screens.add_child(_label("عالم روايات حمدي خالد — اختر رواية وادخل فصولها", 24, MUTED, Rect2(0, 92, _vw(), 34)))
	screens.add_child(_rule(132))

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(40, 150)
	scroll.size = Vector2(_vw() - 80, 412)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	screens.add_child(scroll)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	scroll.add_child(row)

	for nv in NovelData.LIST:
		row.add_child(_novel_card(nv))

	var done := 0
	for k in cleared.keys():
		done += cleared[k].size()
	# the shelf is 576 px tall: this line used to sit at y=566 and was never
	# seen. It now sits under the top-left button, clear of the title
	screens.add_child(_label("أُنهي %d فصل  ·  ذهب %d" % [done, gold], 18, MUTED, Rect2(26, 92, 310, 30)))
	if last_play.has("nid") and last_play.has("ch"):
		var lnid: String = str(last_play["nid"])
		var lch: int = int(last_play["ch"])
		var lnv := NovelData.get_novel(lnid)
		# «كمّل» means the next chapter he has not cleared, not the one he just
		# beat — after a win the button used to offer the same chapter again
		if lnv.size() > 0:
			var total := int(lnv["count"])
			while lch <= total and is_cleared(lnid, lch):
				lch += 1
			if lch > total:
				lch = total
		if lnv.size() > 0 and (lch == 1 or is_cleared(lnid, lch - 1) or is_cleared(lnid, lch)):
			var lb := _button("كمّل: %s — الفصل %d" % [lnv["title"], lch], Rect2(30, 20, 330, 52), 19)
			lb.pressed.connect(func(): start_battle(lnid, lch))
			screens.add_child(lb)

	var about := _button("عن اللعبة", Rect2(_vw() - 170, 20, 140, 52), 20)
	about.pressed.connect(show_about)
	screens.add_child(about)

	# the app opens on the 3D arena, but from the shelf there was no way back
	# to it except restarting, so it gets its own door here
	var arena := _button("معركة 3D", Rect2(_vw() - 330, 20, 140, 52), 20)
	arena.pressed.connect(func():
		# the arena opened on its own is not a chapter fight
		var gs := get_node_or_null("/root/GameState")
		if gs != null:
			gs.chapter_nid = ""
			gs.chapter_num = 0
			gs.chapter_total = 0
		get_tree().change_scene_to_file("res://Battle3D.tscn"))
	screens.add_child(arena)


func _novel_card(nv: Dictionary) -> Control:
	var nid: String = nv["id"]
	var card := Button.new()
	card.custom_minimum_size = Vector2(220, 398)
	card.size = Vector2(220, 398)
	card.focus_mode = Control.FOCUS_NONE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("16121f")
	sb.border_color = Color(0.85, 0.72, 0.45, 0.35)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	card.add_theme_stylebox_override("normal", sb)
	var sh := sb.duplicate() as StyleBoxFlat
	sh.border_color = Color(0.95, 0.82, 0.55, 0.85)
	sh.bg_color = Color("1f1a2b")
	card.add_theme_stylebox_override("hover", sh)
	card.add_theme_stylebox_override("pressed", sh)

	card.clip_contents = true
	var cover := TextureRect.new()
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var path := "res://assets/covers/%s.jpg" % nid
	if ResourceLoader.exists(path):
		cover.texture = load(path)
	cover.position = Vector2(8, 8)
	cover.size = Vector2(204, 296)
	card.add_child(cover)

	var t := _label(nv["title"], 20, CREAM, Rect2(8, 300, 204, 46), HORIZONTAL_ALIGNMENT_CENTER, true, true)
	card.add_child(t)
	var done_n := 0
	for k in cleared.get(nid, {}).keys():
		if cleared[nid][k]:
			done_n += 1
	var count_txt := "%d فصل" % int(nv["count"])
	if done_n > 0:
		count_txt = "%d فصل · %d ✓" % [int(nv["count"]), done_n]
	var count_col := GOLD if done_n >= int(nv["count"]) else MUTED
	var c := _label(count_txt, 16, count_col, Rect2(8, 344, 204, 22))
	card.add_child(c)
	var built: bool = nv.get("built", false)
	var st := _label("افتح" if built else "قريبًا", 18, GOLD if built else Color(0.55, 0.5, 0.6), Rect2(8, 364, 204, 26), HORIZONTAL_ALIGNMENT_CENTER, true)
	card.add_child(st)

	card.pressed.connect(func():
		if built:
			show_chapters(nid)
		else:
			toast("«%s» قريبًا" % nv["title"])
	)
	return card


func show_about() -> void:
	screen = "about"
	_clear_screens()
	_backdrop()
	screens.add_child(_label("عن اللعبة", 38, GOLD, Rect2(0, -6, _vw(), 54), HORIZONTAL_ALIGNMENT_CENTER, true))
	screens.add_child(_label("«حرب الروايات» — لعبة من عالم روايات حمدي خالد", 21, CREAM, Rect2(0, 56, _vw(), 28), HORIZONTAL_ALIGNMENT_CENTER))
	screens.add_child(_label("كل رواية عالم، وكل فصل مرحلة: موجات من أعدائها ثم وحشها. اجمع الذهب، افتح الفصول، وكمّل الحكاية.", 18, MUTED, Rect2(180, 90, _vw() - 360, 30), HORIZONTAL_ALIGNMENT_CENTER, false, true))
	screens.add_child(_label("بقلم حمدي خالد — ومنصاته كلها:", 18, GOLD, Rect2(0, 134, _vw(), 26), HORIZONTAL_ALIGNMENT_CENTER, true))

	var grid := GridContainer.new()
	grid.columns = 3
	grid.position = Vector2(120, 178)
	grid.size = Vector2(_vw() - 240, 420)
	grid.layout_direction = Control.LAYOUT_DIRECTION_RTL
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 14)
	screens.add_child(grid)
	for l in LINKS:
		var b := _button(str(l["name"]), Rect2(0, 0, 330, 62), 20)
		b.custom_minimum_size = Vector2(330, 62)
		var url: String = str(l["url"])
		b.pressed.connect(func(): OS.shell_open(url))
		grid.add_child(b)

	screens.add_child(_label("الإصدار %s · مبني بمحرك Godot" % GAME_VERSION, 18, Color(0.55, 0.5, 0.6), Rect2(0, 510, _vw(), 26), HORIZONTAL_ALIGNMENT_CENTER))
	screens.add_child(_label("كل الحقوق لرواياتها محفوظة لحمدي خالد", 18, Color(0.55, 0.5, 0.6), Rect2(0, 664, _vw(), 26)))

	var back := _button("رجوع", Rect2(30, 30, 130, 52), 22)
	back.pressed.connect(show_shelf)
	screens.add_child(back)


# ---------------------------------------------------------------- chapters
func show_chapters(nid: String) -> void:
	screen = "chapters"
	cur_nid = nid
	_clear_screens()
	_backdrop()
	var nv := NovelData.get_novel(nid)
	var total: int = int(nv["count"])
	var titles: Array = nv.get("chapters", [])

	screens.add_child(_label(nv["title"], 34, GOLD, Rect2(0, -4, _vw(), 54), HORIZONTAL_ALIGNMENT_CENTER, true))
	screens.add_child(_label("%s · %d فصل" % [nv["sub"], total], 19, MUTED, Rect2(0, 58, _vw(), 26)))
	if nv["cast"].size() > 0:
		screens.add_child(_label("شخصيات الرواية: " + " · ".join(nv["cast"]), 16, Color(0.68, 0.62, 0.72), Rect2(0, 90, _vw(), 24)))
	var nlvl := int(levels.get(nid, 1))
	var nxp := int(xps.get(nid, 0))
	var need := 40 + (nlvl - 1) * 40
	screens.add_child(_label("مستوى البطل %d  ·  خبرة %d/%d" % [nlvl, nxp, need], 16, Color("e8c98a"), Rect2(0, 118, _vw(), 24)))

	screens.add_child(_rule(150))
	var back := _button("رجوع", Rect2(30, 30, 130, 52), 22)
	back.pressed.connect(show_shelf)
	screens.add_child(back)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(40, 162)
	scroll.size = Vector2(_vw() - 80, 478)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	screens.add_child(scroll)

	var cols := int(clamp((_vw() - 96.0) / 230.0, 3.0, 8.0))
	var card_w := ((_vw() - 96.0) - 16.0 * float(cols - 1)) / float(cols)
	var grid := GridContainer.new()
	grid.columns = cols
	grid.layout_direction = Control.LAYOUT_DIRECTION_RTL
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	scroll.add_child(grid)

	for i in total:
		var n := i + 1
		var name := ""
		if i < titles.size():
			name = titles[i]
		var done := is_cleared(nid, n)
		var prev_done := (n == 1) or is_cleared(nid, n - 1)
		var locked := (not prev_done) and (not done)
		var txt := "الفصل %d" % n
		if name != "":
			txt += "\n" + name
		if done:
			txt += "  ✓"
		if locked:
			txt = "الفصل %d\nمقفول" % n
		var b := _button(txt, Rect2(0, 0, card_w, 96), 19)
		b.custom_minimum_size = Vector2(card_w, 96)
		b.disabled = locked
		b.clip_text = false
		if not locked:
			b.pressed.connect(func(): start_battle(nid, n))
		grid.add_child(b)


func is_cleared(nid: String, n: int) -> bool:
	if not cleared.has(nid):
		return false
	return cleared[nid].has(str(n))


# ---------------------------------------------------------------- battle
func start_battle(nid: String, ch: int) -> void:
	screen = "battle"
	cur_nid = nid
	last_play = {"nid": nid, "ch": ch}
	# first chapter of a novel that has a 3D world: fight it in the arena
	if ch >= 1 and STAGE3D.has(nid):
		var gs := get_node_or_null("/root/GameState")
		if gs != null:
			gs.stage = int(STAGE3D[nid])
			gs.chapter_nid = nid
			gs.chapter_num = ch
			var cnov := NovelData.get_novel(nid)
			gs.chapter_total = int(cnov["count"]) if cnov.size() > 0 else 0
		save_game()
		get_tree().change_scene_to_file("res://Battle3D.tscn")
		return
	save_game()
	_clear_screens()
	var nv := NovelData.get_novel(nid)
	if nv.is_empty():
		screen = "shelf"
		show_shelf()
		return
	var titles: Array = nv.get("chapters", [])
	var title := ""
	if ch - 1 < titles.size():
		title = titles[ch - 1]
	var b = BattleScript.new()
	b.main = self
	b.nid = nid
	b.ch_num = ch
	b.ch_title = title
	b.novel_title = nv["title"]
	screens.add_child(b)
	battle_node = b


func chapter_won(nid: String, ch: int, gained: int) -> void:
	gold += gained
	if not cleared.has(nid):
		cleared[nid] = {}
	cleared[nid][str(ch)] = true
	save_game()


func next_chapter(nid: String, ch: int) -> void:
	var nv := NovelData.get_novel(nid)
	if ch < int(nv["count"]):
		start_battle(nid, ch + 1)
	else:
		show_chapters(nid)


# ---------------------------------------------------------------- save
const SAVE_PATH := "user://save.json"
const SAVE_TMP := "user://save.json.tmp"
const SAVE_BAK := "user://save.json.bak"
const SAVE_VERSION := 2

func _read_save(path: String):
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var txt := f.get_as_text()
	f.close()
	var d = JSON.parse_string(txt)
	if typeof(d) != TYPE_DICTIONARY:
		return null
	if not d.has("gold") and not d.has("cleared"):
		return null
	return d

func _apply_save(d: Dictionary) -> void:
	gold = int(d.get("gold", 0))
	cleared = d.get("cleared", {})
	levels = d.get("levels", {})
	xps = d.get("xps", {})
	last_play = d.get("last", {})

func load_save() -> void:
	var d = _read_save(SAVE_PATH)
	var src := "main"
	if d == null:
		d = _read_save(SAVE_BAK)
		src = "backup"
	if d == null:
		print("SAVE none")
		return
	_apply_save(d)
	print("SAVE loaded from ", src, " v", int(d.get("v", 1)), " gold=", gold, " cleared=", cleared.size())

func save_game() -> void:
	var payload := {"v": SAVE_VERSION, "gold": gold, "cleared": cleared, "levels": levels, "xps": xps, "last": last_play}
	# carry over keys written by other screens into the same file (the battle's
	# stage progress among them) instead of wiping them on every shelf save
	var old_d = _read_save(SAVE_PATH)
	if typeof(old_d) == TYPE_DICTIONARY:
		for k in old_d.keys():
			if not payload.has(k):
				payload[k] = old_d[k]
	var txt := JSON.stringify(payload)
	var f := FileAccess.open(SAVE_TMP, FileAccess.WRITE)
	if f == null:
		push_warning("save: cannot open temp file")
		return
	f.store_string(txt)
	f.close()
	if _read_save(SAVE_TMP) == null:
		push_warning("save: temp file did not verify, keeping the old save")
		return
	if FileAccess.file_exists(SAVE_PATH):
		var prev := FileAccess.get_file_as_string(SAVE_PATH)
		if prev != "":
			var b := FileAccess.open(SAVE_BAK, FileAccess.WRITE)
			if b != null:
				b.store_string(prev)
				b.close()
	var dir := DirAccess.open("user://")
	if dir == null:
		return
	if dir.file_exists("save.json"):
		dir.remove("save.json")
	var err := dir.rename("save.json.tmp", "save.json")
	if err != OK:
		push_warning("save: rename failed %d" % err)


# ---------------------------------------------------------------- automated screenshots / smoke test
func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	img.save_png("/tmp/shots/%s.png" % name)
	print("SHOT ", name, " ", img.get_width(), "x", img.get_height())


func _run_auto() -> void:
	var args := OS.get_cmdline_user_args()
	var mode := ""
	for a in args:
		if a.begins_with("--shot="):
			mode = a.substr(7)
		elif a.begins_with("--smoke="):
			mode = "smoke"
			smoke_nid = a.substr(8)
		elif a == "--smoke":
			mode = "smoke"
		elif a.begins_with("--boss="):
			mode = "boss"
			smoke_nid = a.substr(7)
		elif a == "--smokeall":
			mode = "smokeall"
		elif a.begins_with("--campaign="):
			mode = "campaign"
			smoke_nid = a.substr(11)
		elif a == "--campaign":
			mode = "campaign"
		elif a.begins_with("--leak="):
			mode = "leak"
			smoke_nid = a.substr(7)
		elif a == "--leak":
			mode = "leak"
		elif a == "--selftest":
			mode = "selftest"
	if mode == "":
		return
	await get_tree().create_timer(0.8).timeout
	match mode:
		"shelf":
			await _shot("shelf")
		"about":
			show_about()
			await get_tree().create_timer(0.4).timeout
			await _shot("about")
		"chapters":
			show_chapters(smoke_nid)
			await get_tree().create_timer(0.4).timeout
			await _shot("chapters")
		"boss":
			start_battle(smoke_nid, 1)
			await get_tree().create_timer(0.4).timeout
			if battle_node:
				battle_node.autoplay = true
				battle_node.smoke = true
				battle_node.time_scale = 5.0
			var wb := 0.0
			while wb < 30.0:
				await get_tree().create_timer(0.3).timeout
				wb += 0.3
				if is_instance_valid(battle_node) and battle_node.phase == "boss":
					break
			if is_instance_valid(battle_node):
				battle_node.time_scale = 1.0
			await get_tree().create_timer(1.2).timeout
			await _shot("boss_fight")
		"smokeall":
			var fails: Array = []
			for nv2 in NovelData.LIST:
				var sid: String = nv2["id"]
				start_battle(sid, 1)
				await get_tree().create_timer(0.4).timeout
				if battle_node:
					battle_node.autoplay = true
					battle_node.smoke = true
					battle_node.time_scale = 6.0
				var w2 := 0.0
				while w2 < 26.0:
					await get_tree().create_timer(0.4).timeout
					w2 += 0.4
					if not is_instance_valid(battle_node) or battle_node.phase == "over":
						break
				var ph2 := "gone"
				var k2 := 0
				if is_instance_valid(battle_node):
					ph2 = battle_node.phase
					k2 = battle_node.kills
				if ph2 != "over":
					fails.append(sid)
				print("SMOKEALL ", sid, " phase=", ph2, " kills=", k2, " t=", snappedf(w2, 0.1))
				_clear_screens()
				await get_tree().create_timer(0.1).timeout
			print("SMOKEALL RESULT fails=", fails.size(), " ", fails)
		"campaign":
			var cnid := smoke_nid
			var ok_all := true
			for ch in [1, 2]:
				start_battle(cnid, ch)
				await get_tree().create_timer(0.5).timeout
				if battle_node:
					battle_node.autoplay = true
					battle_node.smoke = true
					battle_node.time_scale = 3.0
				var waited := 0.0
				while waited < 45.0:
					await get_tree().create_timer(0.5).timeout
					waited += 0.5
					if not is_instance_valid(battle_node):
						break
					if battle_node.phase == "over":
						break
				var ph := "gone"
				var lv := 0
				var g := 0
				if is_instance_valid(battle_node):
					ph = battle_node.phase
					lv = battle_node.lvl
					g = battle_node.gold_gained
				print("CAMPAIGN ch=", ch, " phase=", ph, " lvl=", lv, " gold=", g, " cleared=", is_cleared(cnid, ch), " saved_gold=", gold)
				if ph != "over" or not is_cleared(cnid, ch):
					ok_all = false
					break
				_clear_screens()
				await get_tree().create_timer(0.2).timeout
			print("CAMPAIGN RESULT ", ("OK" if ok_all else "FAIL"), " gold=", gold, " lvl=", int(levels.get(cnid, 1)), " ch4_unlocked=", is_cleared(cnid, 3))
		"leak":
			for i in 8:
				start_battle("wadi", 1)
				await get_tree().create_timer(0.6).timeout
				if battle_node:
					battle_node.autoplay = true
					battle_node.smoke = true
					battle_node.time_scale = 3.0
				await get_tree().create_timer(2.5).timeout
				var ch := -1
				if battle_node:
					ch = battle_node.get_child_count()
				print("LEAK round=", i, " battle_children=", ch, " nodes=", Performance.get_monitor(Performance.OBJECT_NODE_COUNT), " mem_mb=", int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0), " phase=", (battle_node.phase if battle_node else "gone"))
			print("LEAK DONE")
		"shadow":
			start_battle(smoke_nid, 1)
			if battle_node:
				battle_node.autoplay = true
				battle_node.smoke = true
			await get_tree().create_timer(7.0).timeout
			await _shot("shadow_a")
			await get_tree().create_timer(1.5).timeout
			await _shot("shadow_b")
		"battle":
			start_battle("wadi", 1)
			if battle_node:
				battle_node.autoplay = true
			await get_tree().create_timer(2.0).timeout
			await _shot("battle_a")
			await get_tree().create_timer(2.0).timeout
			await _shot("battle_b")
		"selftest":
			for nv in NovelData.LIST:
				var nid2: String = nv["id"]
				show_chapters(nid2)
				await get_tree().create_timer(0.15).timeout
				start_battle(nid2, 1)
				await get_tree().create_timer(0.4).timeout
				if battle_node == null or not is_instance_valid(battle_node):
					print("SELFTEST FAIL ", nid2)
				else:
					print("SELFTEST OK ", nid2, " plate=", battle_node.plate_tex.resource_path.get_file(), " hero=", battle_node.hero_name, " ch=", int(nv["count"]))
				_clear_screens()
				await get_tree().create_timer(0.1).timeout
			print("SELFTEST DONE")
		"smoke":
			start_battle(smoke_nid, 1)
			if battle_node:
				battle_node.autoplay = true
				battle_node.smoke = true
				battle_node.time_scale = 3.0
			await get_tree().create_timer(1.0).timeout
			await _shot("battle_start")
			var t := 0.0
			while t < 60.0:
				await get_tree().create_timer(1.0).timeout
				t += 1.0
				if not is_instance_valid(battle_node):
					break
				var bn = battle_node
				var info := ""
				for f in bn.foes:
					info += "[%s d=%.0f hp=%.0f dead=%s] " % [f["variant"], Vector2(f["x"] - bn.hero["x"], f["y"] - bn.hero["y"]).length(), f["hp"], str(f["dead"])]
				print("TICK t=", t, " phase=", bn.phase, " wave=", bn.wave, " kills=", bn.kills, " state=", bn.hero_state, " face=", bn.hero["face"], " hx=", bn.hero["x"], " hy=", bn.hero["y"], " ", info)
				if bn.phase == "over":
					break
			if is_instance_valid(battle_node):
				print("SMOKE phase=", battle_node.phase, " kills=", battle_node.kills, " hero_hp=", battle_node.hero["hp"], " wave=", battle_node.wave, " lvl=", battle_node.lvl, " xp=", battle_node.xp, " shadow=", battle_node.shadow, " allies=", battle_node.allies.size())
			await get_tree().create_timer(0.6).timeout
			await _shot("battle_end")
	get_tree().quit()
