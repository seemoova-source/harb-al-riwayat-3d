extends Node3D

const WadiBuild = preload("res://scripts/wadi_build.gd")
const ManBuild = preload("res://scripts/man_build.gd")
const QalamBuild = preload("res://scripts/qalam_build.gd")
const AthirBuild = preload("res://scripts/athir_build.gd")
const UghniyaBuild = preload("res://scripts/ughniya_build.gd")
const SamtBuild = preload("res://scripts/samt_build.gd")
const SamtkBuild = preload("res://scripts/samtk_build.gd")
const AhdBuild = preload("res://scripts/ahd_build.gd")
const NoahBuild = preload("res://scripts/noah_build.gd")
const StaticMerge = preload("res://scripts/static_merge.gd")
const SpellLook = preload("res://scripts/spell_look.gd")
const NovelData = preload("res://scripts/novels.gd")

# Two playable stages share the arena geometry but change light, palette, the
# enemy mix and the boss. Stage 2 is the world of «مملكة ما وراء الزمن».
const STAGES := {
	1: {
		"title": "وادي السراج",
		"novel": "wadi",
		"boss": "حارس وادي السراج",
		"boss_hp": 220.0,
		"boss_dmg": 9.0,
		"sky_top": Color(0.24, 0.33, 0.55),
		"sky_horizon": Color(0.72, 0.60, 0.46),
		"ground": Color(0.20, 0.15, 0.11),
		"fog": Color(0.62, 0.51, 0.40),
		"sun": Color(1.0, 0.88, 0.72),
		"sun_energy": 1.0,
		"ambient": 0.32,
		"exposure": 0.72,
	},
	2: {
		"title": "مملكة ما وراء الزمن",
		"novel": "mamlaka",
		"amb": "res://assets/audio/amb_clock_loop.wav",
		"music": "res://assets/audio/music_mamlaka_loop.wav",
		"boss_sprite": true,
		"boss_dir": "res://assets/sprites/boss_mamlaka/",
		"boss_prefix": "bm",
		"boss_h": 3.4,
		"boss": "حارس العقارب",
		"boss_hp": 300.0,
		"boss_dmg": 11.0,
		"sky_top": Color(0.10, 0.22, 0.26),
		"sky_horizon": Color(0.36, 0.62, 0.58),
		"ground": Color(0.08, 0.14, 0.14),
		"fog": Color(0.34, 0.55, 0.52),
		"sun": Color(0.78, 1.0, 0.94),
		"sun_energy": 0.85,
		"ambient": 0.40,
		"exposure": 0.62,
		"mix": ["wraith", "crawler", "wraith", "crawler", "guard"],
	},
	3: {
		# the world of «قاتل الخلود», the novel's own title
		"title": "قاتل الخلود",
		"novel": "qatil",
		"amb": "res://assets/audio/amb_ember_loop.wav",
		"music": "res://assets/audio/music_qatil_loop.wav",
		# the ash world sits lower so the drum rumble never covers a hit
		"amb_db": -22.0,
		"music_db": -15.0,
		"boss": "ملك الرماد",
		"sky_top": Color(0.15, 0.05, 0.09),
		"sky_horizon": Color(0.60, 0.20, 0.14),
		"ground": Color(0.10, 0.06, 0.06),
		"fog": Color(0.44, 0.15, 0.12),
		"sun": Color(1.0, 0.56, 0.40),
		"sun_energy": 1.05,
		"ambient": 0.30,
		"exposure": 0.66,
		"mix": ["ashbeast", "guard", "wraith", "crawler", "ashbeast"],
		"boss_sprite": true,
		"boss_dir": "res://assets/sprites/boss_ash/",
		"boss_prefix": "bk",
		"boss_h": 3.6,
		"boss_hp": 400.0,
		"boss_dmg": 13.0,
	},
	4: {
		# the world of «الورقة السوداء»: night, ink and stacked pages
		"title": "الورقة السوداء",
		"novel": "man",
		"amb": "res://assets/audio/amb_wind_loop.wav",
		"amb_db": -24.0,
		"boss": "حارس الورقة السوداء",
		"sky_top": Color(0.03, 0.03, 0.07),
		"sky_horizon": Color(0.15, 0.13, 0.23),
		"ground": Color(0.04, 0.04, 0.06),
		"fog": Color(0.15, 0.14, 0.22),
		"sun": Color(0.76, 0.82, 1.0),
		"sun_energy": 0.95,
		"ambient": 0.34,
		"exposure": 0.80,
		"mix": ["wraith", "crawler", "guard", "wraith", "crawler"],
		"boss_paper": true,
		"boss_hp": 340.0,
		"boss_dmg": 12.0,
	},
	5: {
		# the world of «قلم وألم»: a writer's desk after midnight, one lamp on
		"title": "قلم وألم",
		"novel": "qalam",
		"amb": "res://assets/audio/amb_wind_loop.wav",
		"amb_db": -25.0,
		"boss": "الرجل الذي كتب الحذف",
		"sky_top": Color(0.05, 0.055, 0.10),
		"sky_horizon": Color(0.30, 0.22, 0.20),
		"ground": Color(0.07, 0.06, 0.055),
		"fog": Color(0.20, 0.16, 0.16),
		"sun": Color(1.0, 0.85, 0.66),
		"sun_energy": 1.05,
		"ambient": 0.30,
		"exposure": 0.78,
		"mix": ["crawler", "wraith", "guard", "crawler", "ogre"],
		"boss_erase": true,
		"boss_hp": 380.0,
		"boss_dmg": 13.0,
	},
	6: {
		# the world of «إثار والكتاب الذي غنّى»: sound made into landscape
		"title": "إثار والكتاب الذي غنّى",
		"novel": "athir",
		# the world sings: a slow choir pad under everything
		"amb": "res://assets/audio/amb_song_loop.wav",
		"amb_db": -17.0,
		"music_db": -20.0,
		"boss": "الرجل الذي سرق صوته",
		"sky_top": Color(0.055, 0.035, 0.10),
		"sky_horizon": Color(0.34, 0.16, 0.34),
		"ground": Color(0.05, 0.035, 0.07),
		"fog": Color(0.24, 0.14, 0.28),
		"sun": Color(1.0, 0.86, 0.90),
		"sun_energy": 1.0,
		"ambient": 0.22,
		"exposure": 0.72,
		"mix": ["wraith", "guard", "crawler", "wraith", "ogre"],
		"boss_horn": true,
		"boss_hp": 420.0,
		"boss_dmg": 14.0,
	},
	7: {
		# the world of «أغنية الأثير»: a crossroads of gates floating in the ether
		"title": "أغنية الأثير",
		"novel": "ughniya",
		"amb": "res://assets/audio/amb_song_loop.wav",
		"amb_db": -22.0,
		"music_db": -18.0,
		"boss": "ظل المرآة",
		"sky_top": Color(0.035, 0.030, 0.070),
		"sky_horizon": Color(0.20, 0.13, 0.30),
		"ground": Color(0.03, 0.025, 0.05),
		"fog": Color(0.18, 0.14, 0.26),
		"sun": Color(0.86, 0.88, 1.0),
		"sun_energy": 0.85,
		"ambient": 0.30,
		"exposure": 0.80,
		"mix": ["wraith", "wraith", "guard", "crawler", "ogre"],
		"boss_mirror": true,
		"boss_hp": 460.0,
		"boss_dmg": 15.0,
	},
	8: {
		# the world of «وصف الصمت»: sound taken out of the air, and what is left
		"title": "وصف الصمت",
		"novel": "samt",
		# the quietest world in the game: the wind is almost not there
		"amb": "res://assets/audio/amb_wind_loop.wav",
		"amb_db": -31.0,
		"music_db": -24.0,
		"boss": "الصمت المطبق",
		"sky_top": Color(0.58, 0.62, 0.70),
		"sky_horizon": Color(0.76, 0.78, 0.83),
		"ground": Color(0.52, 0.53, 0.58),
		"fog": Color(0.68, 0.70, 0.76),
		"sun": Color(0.99, 0.99, 1.0),
		"sun_energy": 1.0,
		"ambient": 0.42,
		"exposure": 0.88,
		"mix": ["wraith", "crawler", "guard", "wraith", "ogre"],
		"boss_silence": true,
		"boss_hp": 480.0,
		"boss_dmg": 16.0,
	},
	9: {
		# the world of «وصف الصمت (كتاب ياسين)»: the same silence from the inside
		"title": "وصف الصمت (كتاب ياسين)",
		"novel": "samtk",
		"amb": "res://assets/audio/amb_wind_loop.wav",
		"amb_db": -28.0,
		"music_db": -22.0,
		"boss": "باب الصمت",
		"sky_top": Color(0.055, 0.060, 0.080),
		"sky_horizon": Color(0.180, 0.190, 0.225),
		"ground": Color(0.040, 0.045, 0.060),
		"fog": Color(0.150, 0.165, 0.200),
		"sun": Color(0.86, 0.90, 1.0),
		"sun_energy": 0.95,
		"ambient": 0.34,
		"exposure": 0.86,
		"mix": ["wraith", "guard", "wraith", "crawler", "ogre"],
		"boss_doors": true,
		"boss_hp": 500.0,
		"boss_dmg": 16.0,
	},
	10: {
		# the world of «عهد الأبدية»: the vault of iron and branch, at the green dawn
		"title": "عهد الأبدية",
		"novel": "ahd",
		"amb": "res://assets/audio/amb_wind_loop.wav",
		"amb_db": -24.0,
		"music_db": -19.0,
		"boss": "التاج الفارغ",
		"sky_top": Color(0.020, 0.055, 0.048),
		"sky_horizon": Color(0.105, 0.250, 0.185),
		"ground": Color(0.020, 0.040, 0.036),
		"fog": Color(0.075, 0.200, 0.155),
		"sun": Color(0.72, 1.0, 0.84),
		"sun_energy": 0.80,
		"ambient": 0.28,
		"exposure": 0.82,
		"mix": ["guard", "wraith", "ogre", "guard", "crawler"],
		"boss_crown": true,
		"boss_hp": 520.0,
		"boss_dmg": 17.0,
	},
	11: {
		# the world of «حكاية نوح والهدهد»: the night market where days are sold
		"title": "حكاية نوح والهدهد",
		"novel": "noah",
		"amb": "res://assets/audio/amb_wind_loop.wav",
		"amb_db": -26.0,
		"music_db": -19.0,
		"boss": "ساعة السوق",
		"sky_top": Color(0.030, 0.035, 0.075),
		"sky_horizon": Color(0.180, 0.130, 0.150),
		"ground": Color(0.030, 0.028, 0.035),
		"fog": Color(0.150, 0.110, 0.115),
		"sun": Color(0.62, 0.68, 0.95),
		"sun_energy": 0.55,
		"ambient": 0.26,
		"exposure": 0.84,
		"mix": ["crawler", "wraith", "guard", "crawler", "ogre"],
		"boss_clock": true,
		"boss_hp": 540.0,
		"boss_dmg": 17.0,
	},
}

var stage := 1
var stage_arg := false
# 0 = a plain arena stage; 1..N = a chapter fight on the same world
var chapter_num := 0
var chapter_total := 0
var chapter_nid := ""
var next_stage_on_press := false
var wrap_to_first := false
var stage_cfg: Dictionary = {}
var story_open := false
var story_test := false

# 3D battle scene: retargeted anime hero, shadow boss, hand-cast spells.
# Demo: --demo=<seconds>   Interactive: normal run.

const SPELLS := [
	{"id": "fire", "name": "نار السراج", "novel": "وادي السراج", "dmg": 26.0,
	 "desc": "كرة نار من قلب الوادي تنفجر في العدو وتحرقه.", "color": Color(1.0, 0.45, 0.12)},
	{"id": "frost", "name": "صقيع الوادي", "novel": "الورقة السوداء", "dmg": 18.0,
	 "desc": "موجة صقيع تبطّئ العدو وتجمّد حركته لحظات.", "color": Color(0.45, 0.8, 1.0)},
	{"id": "bolt", "name": "برق عهد الأبدية", "novel": "عهد الأبدية", "dmg": 38.0,
	 "desc": "صاعقة تنزل من السماء على العدو مباشرة.", "color": Color(1.0, 0.95, 0.55)},
	{"id": "shadow", "name": "زحّاف الظل", "novel": "قاتل الخلود", "dmg": 22.0,
	 "desc": "أذرع ظل تنشقّ من الأرض وتمسك العدو وتمتصّه.", "color": Color(0.55, 0.30, 0.95)},
	{"id": "silence", "name": "همسة الصمت", "novel": "وصف الصمت", "dmg": 16.0,
	 "desc": "قبّة صمت تنطبق على العدو فيفقد صوته وحركته.", "color": Color(0.60, 0.66, 0.74)},
	{"id": "song", "name": "غناء الكتاب", "novel": "إثار والكتاب الذي غنّى", "dmg": 20.0,
	 "desc": "نغمات من الكتاب الغنّاء تلتف حوالين العدو وتنفجر.", "color": Color(1.0, 0.55, 0.78)},
	{"id": "clock", "name": "توقّف الساعة", "novel": "حكاية نوح والهدهد", "dmg": 24.0,
	 "desc": "ساعة السوق المسروق تلفّ العدو وتوقف وقته.", "color": Color(0.95, 0.80, 0.35)},
	{"id": "gate", "name": "بوابة الأثير", "novel": "أغنية الأثير", "dmg": 32.0,
	 "desc": "بوابتان تنفتحان ويعدّي الشعاع بينهم على العدو.", "color": Color(0.35, 0.95, 0.85)},
]

const DEMO_ORDER := ["fire", "shadow", "frost", "song", "bolt", "silence", "gate", "clock"]

# three enemy types on the shared UAL rig: fast crawler, heavy ogre, armoured guard
const ENEMY_TYPES := [
	{"id": "crawler", "name": "زاحف الرمل", "model": "res://assets/models/Orc_Male.glb",
	 "scale": 0.80, "tint": Color(0.62, 0.52, 0.92), "hp": 34.0, "speed": 3.1, "reach": 1.9, "dmg": 5.0},
	{"id": "ogre", "name": "غول الوادي", "model": "res://assets/models/Orc_Male.glb",
	 "scale": 1.50, "tint": Color(0.95, 0.72, 0.42), "hp": 85.0, "speed": 1.15, "reach": 2.7, "dmg": 12.0},
	{"id": "guard", "name": "حارس الرماد", "model": "res://assets/models/boss_guardian.glb",
	 "scale": 0.98, "tint": Color(0.72, 0.78, 0.95), "hp": 60.0, "speed": 1.55, "reach": 2.3, "dmg": 8.0},
	{"id": "wraith", "name": "شبح الرمل", "model": "res://assets/models/Orc_Male.glb",
	 "scale": 0.92, "tint": Color(0.92, 0.80, 0.58), "hp": 45.0, "speed": 2.2, "reach": 2.1, "dmg": 7.0},
	{"id": "ashbeast", "name": "وحش الرماد", "model": "res://assets/models/Orc_Male.glb",
	 "scale": 1.10, "tint": Color(0.78, 0.52, 0.44), "hp": 72.0, "speed": 1.45, "reach": 2.5, "dmg": 9.0},
]

const WALK_SPEED := 1.8  # metres per second, the same on keys and on touch
# the spell caption reads in one colour: pale spells (frost, silence) were
# washing out over bright sand, and this is the only place a spell is named
const CAPTION_COLOR := Color(1.0, 0.88, 0.52)

const ENEMY_SPRITES := {
	"crawler": {"sprite_dir": "res://assets/sprites/enemies/crawler/", "sprite_prefix": "cr",
		"sprite_h": 1.05, "sprite_px": 256.0, "sprite_stride": 1.5},
	"ogre": {"sprite_dir": "res://assets/sprites/enemies/ogre/", "sprite_prefix": "og",
		"sprite_h": 2.35, "sprite_px": 320.0, "sprite_stride": 2.2},
	"guard": {"sprite_dir": "res://assets/sprites/enemies/guard/", "sprite_prefix": "gd",
		"sprite_h": 2.05, "sprite_px": 320.0, "sprite_stride": 1.9},
	"wraith": {"sprite_dir": "res://assets/sprites/enemies/wraith/", "sprite_prefix": "wr",
		"sprite_h": 1.95, "sprite_px": 420.0, "sprite_stride": 1.9,
		"sprite_counts": {"idle": 2, "walk": 8, "attack": 4}},
	"ashbeast": {"sprite_dir": "res://assets/sprites/enemies/ashbeast/", "sprite_prefix": "ab",
		"sprite_h": 2.30, "sprite_px": 420.0, "sprite_stride": 2.1,
		"sprite_counts": {"idle": 2, "walk": 8, "attack": 4}},
}

const ENEMY_SPOTS := [Vector3(-3.6, 0, -6.6), Vector3(3.4, 0, -7.6), Vector3(0.4, 0, -5.4), Vector3(-1.9, 0, -8.6), Vector3(2.0, 0, -9.8)]

const CAST := {
	"fire": {"clip": "Spell_Simple_Shoot", "pitch": 1.00},
	"frost": {"clip": "Spell_Simple_Enter", "pitch": 0.88},
	"bolt": {"clip": "Spell_Simple_Exit", "pitch": 1.18},
	"shadow": {"clip": "Push_Loop", "pitch": 0.62},
	"silence": {"clip": "Spell_Simple_Idle_Loop", "pitch": 0.50},
	"song": {"clip": "Dance_Loop", "pitch": 1.55},
	"clock": {"clip": "Interact", "pitch": 0.80},
	"gate": {"clip": "Spell_Simple_Shoot", "pitch": 1.38},
}

var step_t := 0.0
var step_side := 0

var perf := false
var perf_t := 0.0
var perf_frames := 0

var hero: Node3D
var hero_skel: Skeleton3D
var src_skel: Skeleton3D
var src_ap: AnimationPlayer
var rt: Node
var boss: Node3D
var minions: Array = []
var cam: Camera3D
var hud: CanvasLayer
var hero_hp_bar: ProgressBar
var boss_hp_bar: ProgressBar
var boss_hp := 220.0
var boss_hp_max := 220.0
var boss_dmg := 9.0
var hero_hp := 120.0
var hero_hp_max := 120.0
var boss_slow := 0.0
var boss_burn := 0.0
var spellbook_open := false
var book_panel: Control
var book_btn: Button
var hud_top: ColorRect
var hud_l1: Label
var hud_l2: Label
var hud_ch: Label
var hud_ct: Label
var hud_back: Button
var hud_snd: Button
# the HUD is laid out from the live viewport size, scaled by this factor
var ui := 1.0
var ui_override := 0.0
# test hook: save a screenshot of the live window at its real size, then quit
var shot_path := ""
var shot_delay := 4.0
var shot_taken := false
var cd := {}
var demo := false
var demo_t := 0.0
var demo_len := 18.0
var shake := 0.0
var boss_base_y := 0.0
var state := "idle"
var cast_t := 0.0
var pending_spell := ""
var cam_offset := Vector3(0, 1.9, 4.2)
var boss_mats: Array = []
var boss_ap: AnimationPlayer
var boss_sprite: AnimatedSprite3D
var boss_src: Node
var rt_boss: Node
var look_target := Vector3(0, 1.15, -1.6)
var flash: ColorRect
var wide := 0.0
var closeup := false
var photo_mode := false
var showcase := false
var closecam := false
var sprite_hero := true  # the anime sprite hero is the real hero now
var perf_mode := false
var win_test := false
var lose_test := false
var dmg_labels: Array = []      # {l, at, t} screen-space damage numbers
var dmg_layer: CanvasLayer
const DMG_LIFE := 0.95
const DMG_RISE := 0.6
var battle_over := false
var wheel: Control
var last_hero_pos := Vector3.ZERO
var amb: AudioStreamPlayer
var mus: AudioStreamPlayer
var hero_sprite: Node
var hero_view := "front"
var showcase_from := 0
var backtest := false
var backtest_fired := false
const SHOWCASE_STEP := 1.7
const SHOWCASE_COUNT := 4
var photo_t := 0.0
var timing := false
var t_start_ms := 0
var t_first_frame := -1
var pending_save: Dictionary = {}
var save_ok := true
var book_now := false
var touch_test := false
var book_shown := false
var caption: Label
var pad: Control
var pad_origin := Vector2.ZERO
var pad_vec := Vector2.ZERO
var pad_touch := -1

class JoyPad extends Control:
	var origin := Vector2.ZERO
	var vec := Vector2.ZERO
	var active := false

	func _draw() -> void:
		if not active:
			return
		draw_circle(origin, 96.0, Color(0.10, 0.10, 0.14, 0.35))
		draw_arc(origin, 96.0, 0.0, TAU, 48, Color(0.85, 0.85, 0.95, 0.55), 4.0, true)
		draw_circle(origin + vec * 96.0, 44.0, Color(0.95, 0.95, 1.0, 0.55))

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--demo"):
			demo = true
		elif a == "--backtest":
			# test hook: fire the phone's back button after a couple of seconds
			backtest = true
			demo = true
		elif a.begins_with("--showcase="):
			showcase = true
			demo = true
			showcase_from = int(a.substr(11))
		elif a == "--closecam":
			closecam = true
		elif a == "--spritehero":
			sprite_hero = true
		elif a == "--meshhero":
			sprite_hero = false
		elif a == "--perf":
			perf_mode = true
		elif a == "--win":
			win_test = true
		elif a == "--lose":
			lose_test = true
		elif a == "--closeup":
			closeup = true
		elif a.begins_with("--len="):
			demo_len = float(a.substr(6))
		elif a == "--book":
			book_now = true
		elif a == "--touchtest":
			touch_test = true
		elif a == "--photo":
			photo_mode = true
		elif a.begins_with("--shot="):
			shot_path = a.substr(7)
		elif a.begins_with("--shotdelay="):
			shot_delay = float(a.substr(12))
		elif a.begins_with("--uiscale="):
			ui_override = float(a.substr(10))
		elif a == "--perf":
			perf = true
		elif a == "--timing":
			timing = true
		elif a == "--story":
			story_test = true
		elif a.begins_with("--chapter="):
			# test hook: pretend the shelf sent us in for this chapter
			var parts := a.substr(10).split(":")
			if parts.size() >= 2:
				var gs0 := get_node_or_null("/root/GameState")
				if gs0 != null:
					gs0.chapter_nid = parts[0]
					gs0.chapter_num = int(parts[1])
					var nv0: Dictionary = NovelData.get_novel(parts[0])
					gs0.chapter_total = int(nv0["count"]) if nv0.size() > 0 else 0
		elif a.begins_with("--stage="):
			stage = int(a.substr(8))
			stage_arg = true
	if not stage_arg:
		var gs := get_node_or_null("/root/GameState")
		if gs != null:
			stage = int(gs.stage)
	stage_cfg = STAGES.get(stage, STAGES[1])
	var gsc := get_node_or_null("/root/GameState")
	if gsc != null:
		chapter_num = int(gsc.chapter_num)
		chapter_total = int(gsc.chapter_total)
		chapter_nid = str(gsc.chapter_nid)
	var chf := _chapter_fight()
	# each stage's boss is tougher than the one before it, and a later chapter
	# of the same world tougher still
	boss_hp_max = float(stage_cfg.get("boss_hp", 220.0)) * float(chf.get("boss_hp", 1.0))
	boss_hp = boss_hp_max
	boss_dmg = float(stage_cfg.get("boss_dmg", 9.0)) * float(chf.get("boss_dmg", 1.0))
	if chapter_num > 0:
		print("CHAPTER fight ", chapter_nid, " ", chapter_num, "/", chapter_total,
			" mix=", chf.get("mix", []), " hp=", boss_hp_max, " dmg=", boss_dmg)
	if timing:
		print("STAGE ", stage, " boss_hp=", boss_hp_max, " boss_dmg=", float(stage_cfg.get("boss_dmg", 9.0)))
	t_start_ms = Time.get_ticks_msec()
	_build_world()
	_start_beds()
	_big_floor()
	if sprite_hero:
		_build_hero_sprite()
	else:
		_build_hero()
	_build_boss()
	_build_minions()
	_build_camera()
	_build_hud()
	if (story_test or not _story_seen()) and not demo and not win_test and not lose_test and not photo_mode:
		_show_story()
	elif not demo and not win_test and not lose_test and not photo_mode and not showcase:
		# no card this time, but the boss still opens the fight
		await get_tree().create_timer(0.6).timeout
		_boss_roar()
	if timing:
		print("TIMING scene_ready=", Time.get_ticks_msec() - t_start_ms, "ms")
	if showcase:
		# keep both fighters standing for the whole showcase clip
		boss_hp_max = 99999.0
		boss_hp = boss_hp_max
		boss_hp_bar.max_value = boss_hp_max
		boss_hp_bar.value = boss_hp
		hero_hp_max = 99999.0
		hero_hp = hero_hp_max
		hero_hp_bar.max_value = hero_hp_max
		hero_hp_bar.value = hero_hp
	_build_book()
	if book_now:
		toggle_book()
	if touch_test:
		_run_touch_test()
	if demo:
		set_process(true)
	if "--uidump" in OS.get_cmdline_user_args():
		_uidump.call_deferred()

func _uidump() -> void:
	var vs := get_viewport().get_visible_rect().size
	print("UIDUMP canvas=", vs, " window=", DisplayServer.window_get_size())
	print("UIDUMP boss_bar=", boss_hp_bar.get_global_rect())
	for c in hud.get_children():
		if c is Button:
			print("UIDUMP btn ", (c as Button).text, " ", (c as Button).get_global_rect())
	get_tree().quit()

func _big_floor() -> void:
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(70, 70)
	g.mesh = pm
	var gm := StandardMaterial3D.new()
	# the safety floor under the arena takes the stage's own colour, so a dark
	# world does not show a plate of desert sand through its ground
	# every world after the valley takes its own ground colour: a plate of
	# desert sand showing through a night room is what made stage 5 look like sand
	var gc := Color(0.34, 0.25, 0.17)
	if stage == 4:
		gc = Color(0.10, 0.10, 0.13)
	elif stage >= 5 and not stage_cfg.is_empty():
		# stages 1-4 keep exactly the plate they had; only new worlds opt in
		gc = Color(stage_cfg["ground"])
	gm.albedo_color = gc
	gm.roughness = 1.0
	g.material_override = gm
	g.position = Vector3(0, -0.08, 0)
	# the floor cannot cast onto anything, so keep it out of the shadow pass
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)

func _start_beds() -> void:
	# looping wind ambience under a low battle drum bed; both are synthesised
	# in the repo (build3d/make_music.py) so nothing here is a paid asset
	# every stage brings its own air and its own tempo; the defaults are the valley
	amb = _loop_player(str(stage_cfg.get("amb", "res://assets/audio/amb_wind_loop.wav")), float(stage_cfg.get("amb_db", -19.0)))
	mus = _loop_player(str(stage_cfg.get("music", "res://assets/audio/battle_music_loop.wav")), float(stage_cfg.get("music_db", -13.0)))
	print("BEDS amb=", amb.playing, " music=", mus.playing)

func _loop_player(path: String, db: float) -> AudioStreamPlayer:
	var st: AudioStream = load(path)
	if st is AudioStreamWAV:
		var w := st as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
	var pl := AudioStreamPlayer.new()
	pl.stream = st
	pl.volume_db = db
	add_child(pl)
	pl.play()
	return pl

func _build_world() -> void:
	# each novel fights on its own ground, not on the valley in another colour
	if stage == 4:
		ManBuild.build(self)
	elif stage == 5:
		QalamBuild.build(self)
	elif stage == 6:
		AthirBuild.build(self)
	elif stage == 7:
		UghniyaBuild.build(self)
	elif stage == 8:
		SamtBuild.build(self)
	elif stage == 9:
		SamtkBuild.build(self)
	elif stage == 10:
		AhdBuild.build(self)
	elif stage == 11:
		NoahBuild.build(self)
	else:
		WadiBuild.build(self)
	_apply_stage_palette()
	# hundreds of small static props become one mesh per material: this is what
	# keeps the draw calls low enough for a mid-range phone
	var baked := StaticMerge.merge(self)
	print("STATIC merged groups=", baked)

func _apply_stage_palette() -> void:
	if stage_cfg.is_empty():
		return
	for c in get_children():
		if c is WorldEnvironment and c.environment != null:
			var e: Environment = c.environment
			if e.sky != null and e.sky.sky_material is ProceduralSkyMaterial:
				var sm: ProceduralSkyMaterial = e.sky.sky_material
				sm.sky_top_color = stage_cfg["sky_top"]
				sm.sky_horizon_color = stage_cfg["sky_horizon"]
				sm.ground_bottom_color = stage_cfg["ground"]
			e.fog_light_color = stage_cfg["fog"]
			e.ambient_light_energy = float(stage_cfg["ambient"])
			e.tonemap_exposure = float(stage_cfg["exposure"])
		elif c is DirectionalLight3D and c.shadow_enabled:
			c.light_color = stage_cfg["sun"]
			c.light_energy = float(stage_cfg["sun_energy"])

func _build_hero() -> void:
	var src_scene: PackedScene = load("res://assets/models/ual/AnimationLibrary_Godot_Standard.gltf")
	var sn: Node = src_scene.instantiate()
	add_child(sn)
	sn.position = Vector3(50, -20, 0)
	for m in _meshes(sn):
		m.visible = false
	src_skel = _find_skel(sn)
	src_ap = _find_ap(sn)

	var hs: PackedScene = load("res://assets/models/anime_hero.glb")
	hero = hs.instantiate()
	add_child(hero)
	# the anime mesh already faces -Z, the same way the guardian stands
	hero.rotation.y = 0.0
	hero_skel = _find_skel(hero)
	# normalise to 1.8 m so it matches the arena and the boss
	var haabb := AABB()
	var hfirst := true
	for m in _meshes(hero):
		var mm := m as MeshInstance3D
		if mm.mesh == null:
			continue
		var b: AABB = mm.global_transform * mm.mesh.get_aabb()
		haabb = b if hfirst else haabb.merge(b)
		hfirst = false
	if haabb.size.y > 0.01:
		hero.scale = Vector3.ONE * (1.8 / haabb.size.y)
	for m in _meshes(hero):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	rt = load("res://scripts/retarget3d.gd").new()
	rt.process_priority = 10
	add_child(rt)
	rt.setup(src_skel, hero_skel)
	_play("Idle")
	for m in _meshes(hero):
		m.visible = false
	var _vis := 0
	for m in _meshes(hero):
		if (m as MeshInstance3D).visible:
			_vis += 1
			print("MESHES after hide still visible: ", (m as MeshInstance3D).name)
	print("MESHES after hide visible count=", _vis)
	var look = load("res://scripts/hero_build.gd").new()
	add_child(look)
	look.build(hero, hero_skel)
	print("ANIME HERO built, height=", haabb.size.y)

func _perf_tick() -> void:
	var fps := Performance.get_monitor(Performance.TIME_FPS)
	var dc := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var objs := Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
	var vmem := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	var proc := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	print("PERF fps=%.1f drawcalls=%d objects=%d vram=%.1fMB cpu=%.2fms" % [fps, int(dc), int(objs), vmem, proc])

func _build_hero_sprite() -> void:
	# 2D anime sprite hero standing in the 3D arena
	hero = Node3D.new()
	add_child(hero)
	hero.position = Vector3(0, 0, 0)
	hero.rotation.y = PI   # start with his back to the camera, facing the enemies
	hero_sprite = load("res://scripts/hero_sprite.gd").new()
	hero.add_child(hero_sprite)
	hero_sprite.call("setup", 1.80)
	print("SPRITE HERO built")

func _build_boss_sprite() -> void:
	# 2D anime boss standing in the 3D arena, same pipeline as the hero and enemies
	boss = Node3D.new()
	add_child(boss)
	boss.position = Vector3(1.5, 0, -7.2)
	boss_base_y = boss.position.y
	var h := float(stage_cfg.get("boss_h", 3.1))
	boss_sprite = AnimatedSprite3D.new()
	boss_sprite.sprite_frames = SpriteFrames.new()
	boss_sprite.sprite_frames.remove_animation("default")
	var dir := str(stage_cfg.get("boss_dir", "res://assets/sprites/boss/"))
	var prefix := str(stage_cfg.get("boss_prefix", "bs"))
	var start := 0
	for anim in ["idle", "walk", "attack"]:
		var n := 2 if anim == "idle" else (4 if anim == "walk" else 6)
		boss_sprite.sprite_frames.add_animation(anim)
		boss_sprite.sprite_frames.set_animation_speed(anim, 3.0 if anim == "idle" else (7.0 if anim == "walk" else 10.0))
		boss_sprite.sprite_frames.set_animation_loop(anim, anim != "attack")
		for i in n:
			boss_sprite.sprite_frames.add_frame(anim, load(dir + prefix + str(start + i).pad_zeros(2) + ".png"))
		start += n
	# bosses whose sheet carries the four stagger frames also get a death beat
	if ResourceLoader.exists(dir + prefix + str(start).pad_zeros(2) + ".png"):
		boss_sprite.sprite_frames.add_animation("die")
		boss_sprite.sprite_frames.set_animation_speed("die", 7.0)
		boss_sprite.sprite_frames.set_animation_loop("die", false)
		for i in 4:
			var dp := dir + prefix + str(start + i).pad_zeros(2) + ".png"
			if ResourceLoader.exists(dp):
				boss_sprite.sprite_frames.add_frame("die", load(dp))
	boss_sprite.pixel_size = h / float(stage_cfg.get("boss_px", 620.0))
	boss_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	boss_sprite.shaded = false
	boss_sprite.alpha_cut = AnimatedSprite3D.ALPHA_CUT_DISCARD
	boss_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	boss_sprite.position = Vector3(0, h * 0.5, 0)
	boss.add_child(boss_sprite)
	boss_sprite.play("idle")
	var sh := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.3, 1.5)
	sh.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = _soft_shadow()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh.material_override = m
	sh.rotation_degrees = Vector3(-90, 0, 0)
	sh.position = Vector3(0, 0.03, 0)
	boss.add_child(sh)
	_boss_play("Idle")
	print("BOSS sprite ready")

func _soft_shadow() -> ImageTexture:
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

func _build_boss() -> void:
	# a stage can bring its own boss; the ash world fights as a painted sprite
	if bool(stage_cfg.get("boss_paper", false)):
		_build_boss_paper()
		return
	if bool(stage_cfg.get("boss_erase", false)):
		_build_boss_erase()
		return
	if bool(stage_cfg.get("boss_horn", false)):
		_build_boss_horn()
		return
	if bool(stage_cfg.get("boss_mirror", false)):
		_build_boss_mirror()
		return
	if bool(stage_cfg.get("boss_silence", false)):
		_build_boss_silence()
		return
	if bool(stage_cfg.get("boss_doors", false)):
		_build_boss_doors()
		return
	if bool(stage_cfg.get("boss_crown", false)):
		_build_boss_crown()
		return
	if bool(stage_cfg.get("boss_clock", false)):
		_build_boss_clock()
		return
	if bool(stage_cfg.get("boss_sprite", false)) and DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(str(stage_cfg.get("boss_dir", "")))):
		_build_boss_sprite()
		return
	if sprite_hero and DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("res://assets/sprites/boss")):
		_build_boss_sprite()
		return
	# the boss runs on its own copy of the animation library so the hero and the
	# enemy can play different clips at the same time
	var bs_scene: PackedScene = load("res://assets/models/ual/AnimationLibrary_Godot_Standard.gltf")
	boss_src = bs_scene.instantiate()
	add_child(boss_src)
	boss_src.position = Vector3(50, -40, 0)
	for m in _meshes(boss_src):
		m.visible = false
	boss_ap = _find_ap(boss_src)

	var bs: PackedScene = load("res://assets/models/boss_guardian.glb")
	boss = bs.instantiate()
	add_child(boss)
	boss.position = Vector3(1.5, 0, -9.0)
	boss.rotation.y = PI
	boss.scale = Vector3(1.18, 1.18, 1.18)
	boss_base_y = boss.position.y
	var bskel := _find_skel(boss)
	rt_boss = load("res://scripts/retarget3d.gd").new()
	add_child(rt_boss)
	rt_boss.setup(_find_skel(boss_src), bskel)
	# cooler, darker armour so the guardian reads as stone and iron
	for m in _meshes(boss):
		var mi := m as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for i in mi.get_surface_override_material_count():
			var sm := mi.get_active_material(i)
			if sm is StandardMaterial3D:
				var nm: StandardMaterial3D = sm.duplicate()
				nm.albedo_color = Color(0.46, 0.20, 0.20)
				mi.set_surface_override_material(i, nm)
	_boss_play("Idle")
	print("BOSS guardian ready skel=", bskel != null)

func _build_boss_paper() -> void:
	# «الرجل خلف الباب»: the paper world's own creature, built in code
	var BP: Script = load("res://scripts/boss_paper.gd")
	boss = BP.new()
	add_child(boss)
	boss.position = Vector3(1.45, 0, -7.75)
	boss.rotation.y = PI
	boss.scale = Vector3(1.15, 1.15, 1.15)
	boss_base_y = boss.position.y
	print("BOSS paper ready")

func _build_boss_erase() -> void:
	# «الرجل الذي كتب الحذف»: a plume of black ink with an eraser for a head
	var BE: Script = load("res://scripts/boss_erase.gd")
	boss = BE.new()
	add_child(boss)
	boss.position = Vector3(2.45, 0, -7.20)
	boss.rotation.y = PI
	boss.scale = Vector3(0.85, 0.85, 0.85)
	boss_base_y = boss.position.y
	print("BOSS erase ready")


func _build_boss_horn() -> void:
	# «الرجل الذي سرق صوته»: a stack of sheet music with a gramophone horn for a head
	var BH: Script = load("res://scripts/boss_horn.gd")
	boss = BH.new()
	add_child(boss)
	boss.position = Vector3(2.35, 0, -7.30)
	boss.rotation.y = PI
	boss.scale = Vector3(1.0, 1.0, 1.0)
	boss_base_y = boss.position.y
	print("BOSS horn ready")


func _build_boss_mirror() -> void:
	# «ظل المرآة»: a column of broken mirrors with a cracked mirror for a face
	var BM: Script = load("res://scripts/boss_mirror.gd")
	boss = BM.new()
	add_child(boss)
	boss.position = Vector3(2.30, 0, -7.30)
	boss.rotation.y = PI
	boss.scale = Vector3(1.0, 1.0, 1.0)
	boss_base_y = boss.position.y
	print("BOSS mirror ready")


func _build_boss_silence() -> void:
	# «الصمت المطبق»: a shroud standing on nothing, its mouth stitched shut
	var BS: Script = load("res://scripts/boss_silence.gd")
	boss = BS.new()
	add_child(boss)
	boss.position = Vector3(-3.25, 0, -10.60)
	boss.rotation.y = PI
	boss.scale = Vector3(1.22, 1.22, 1.22)
	boss_base_y = boss.position.y
	print("BOSS silence ready")


func _build_boss_doors() -> void:
	# «باب الصمت»: doors standing against each other, a keyhole for a face
	var BD: Script = load("res://scripts/boss_doors.gd")
	boss = BD.new()
	add_child(boss)
	boss.position = Vector3(-3.05, 0, -10.80)
	# its face and keyhole are on local +Z, so it faces the hero without a turn
	boss.rotation.y = 0.0
	boss.scale = Vector3(1.02, 1.02, 1.02)
	boss_base_y = boss.position.y
	print("BOSS doors ready")


func _build_boss_crown() -> void:
	# «التاج الفارغ»: an iron crown with green fire in it, on a body of chains
	var BC: Script = load("res://scripts/boss_crown.gd")
	boss = BC.new()
	add_child(boss)
	boss.position = Vector3(-3.05, 0, -10.50)
	boss.rotation.y = PI
	boss.scale = Vector3(1.10, 1.10, 1.10)
	boss_base_y = boss.position.y
	print("BOSS crown ready")


func _build_boss_clock() -> void:
	# «ساعة السوق»: the stolen clock, standing on brass legs
	var BK: Script = load("res://scripts/boss_clock.gd")
	boss = BK.new()
	add_child(boss)
	boss.position = Vector3(-3.00, 0, -10.20)
	# its face and hands are on local +Z, so it faces the hero without a turn
	boss.rotation.y = 0.0
	boss.scale = Vector3(1.05, 1.05, 1.05)
	boss_base_y = boss.position.y
	print("BOSS clock ready")

func _boss_play(clip: String) -> void:
	if boss != null and (bool(stage_cfg.get("boss_paper", false)) or bool(stage_cfg.get("boss_erase", false)) or bool(stage_cfg.get("boss_horn", false)) or bool(stage_cfg.get("boss_mirror", false)) or bool(stage_cfg.get("boss_silence", false)) or bool(stage_cfg.get("boss_doors", false)) or bool(stage_cfg.get("boss_crown", false)) or bool(stage_cfg.get("boss_clock", false))) and boss.has_method("play"):
		boss.play(clip)
		return
	if boss_sprite != null:
		var n := clip.to_lower()
		var a := "idle"
		if n.find("walk") >= 0 or n.find("run") >= 0:
			a = "walk"
		elif n.find("attack") >= 0 or n.find("punch") >= 0 or n.find("sword") >= 0 or n.find("death") >= 0:
			a = "attack"
		if boss_sprite.sprite_frames.has_animation(a):
			boss_sprite.play(a)
		return
	if boss_ap == null:
		return
	var lib: AnimationLibrary = boss_ap.get_animation_library("")
	if lib and lib.has_animation(clip):
		boss_ap.play(clip)
		boss_ap.seek(0.0, true)

const CHAPTER_POOL := ["crawler", "wraith", "guard", "ogre", "ashbeast"]

# phone gesture bars and rounded corners eat the edges of the screen, so every
# HUD element that used to sit on an edge is pulled in by this much
const SAFE := 34.0

func _chapter_title() -> String:
	if chapter_nid == "" or chapter_num <= 0:
		return ""
	var nv: Dictionary = NovelData.get_novel(chapter_nid)
	if nv.is_empty():
		return ""
	var titles: Array = nv.get("chapters", [])
	if chapter_num - 1 >= titles.size():
		return ""
	return str(titles[chapter_num - 1])

func _chapter_fight() -> Dictionary:
	# one fight per chapter on the novel's own world. The pool of enemies opens
	# up every four chapters, the crowd grows every three, and everything hits
	# harder as he goes. Built from the chapter number alone, so the same
	# chapter always plays the same way.
	if chapter_num <= 0:
		return {}
	var ch := chapter_num
	var unlocked := clampi(1 + int((ch - 1) / 4), 1, CHAPTER_POOL.size())
	var count := clampi(4 + int((ch - 1) / 3), 4, 7)
	var mix: Array = []
	for i in count:
		mix.append(CHAPTER_POOL[(i * 7 + ch * 3) % unlocked])
	return {
		"mix": mix,
		"hp": 1.0 + 0.07 * float(ch - 1),
		"dmg": 1.0 + 0.05 * float(ch - 1),
		"boss_hp": 1.0 + 0.10 * float(ch - 1),
		"boss_dmg": 1.0 + 0.06 * float(ch - 1),
	}

func _build_minions() -> void:
	var script: GDScript = load("res://scripts/enemy.gd")
	# stage 2 sends a different mix at the player: a pack of the fast ones and a
	# single armoured guard, no ogre
	var types: Array = ENEMY_TYPES
	var mix: Array = stage_cfg.get("mix", [])
	if not mix.is_empty():
		var by_id := {}
		for t in ENEMY_TYPES:
			by_id[str(t["id"])] = t
		var picked: Array = []
		for mid in mix:
			if by_id.has(str(mid)):
				picked.append(by_id[str(mid)])
		if not picked.is_empty():
			types = picked
	var chf := _chapter_fight()
	if not chf.is_empty():
		var by_id2 := {}
		for t in ENEMY_TYPES:
			by_id2[str(t["id"])] = t
		var picked2: Array = []
		for mid in chf["mix"]:
			if by_id2.has(str(mid)):
				picked2.append(by_id2[str(mid)])
		if not picked2.is_empty():
			types = picked2
	for i in types.size():
		var cfg: Dictionary = (types[i] as Dictionary).duplicate()
		if not chf.is_empty():
			cfg["hp"] = float(cfg.get("hp", 40.0)) * float(chf["hp"])
			cfg["dmg"] = float(cfg.get("dmg", 6.0)) * float(chf["dmg"])
		cfg["on_hit"] = func(d: float): _hurt_hero(d)
		if sprite_hero and ENEMY_SPRITES.has(str(cfg.get("id", ""))):
			cfg.merge(ENEMY_SPRITES[str(cfg["id"])], true)
		var e: Node3D = Node3D.new()
		e.set_script(script)
		add_child(e)
		var spot: Vector3 = ENEMY_SPOTS[i % ENEMY_SPOTS.size()]
		if i >= ENEMY_SPOTS.size():
			# a sixth and seventh enemy stand a step out from the first two
			spot += Vector3(1.1 * float(i - ENEMY_SPOTS.size() + 1), 0.0, 0.9)
		e.position = spot
		e.setup(cfg)
		minions.append(e)
	print("MINIONS ready n=", minions.size())
	if timing:
		print("TIMING battle_ready=", Time.get_ticks_msec() - t_start_ms, "ms")
	if lose_test:
		await get_tree().create_timer(1.0).timeout
		_hero_down()
	if win_test:
		await get_tree().create_timer(1.0).timeout
		boss_hp = 0.0
		if boss_hp_bar != null:
			boss_hp_bar.value = 0.0
		_boss_down()
	if perf_mode:
		var t := Timer.new()
		t.wait_time = 2.0
		t.autostart = true
		t.timeout.connect(_perf_tick)
		add_child(t)

func _target() -> Node3D:
	# nearest living enemy: minions first, then the boss
	var best: Node3D = null
	var best_d := 1e9
	for m in minions:
		if m == null or not m.alive():
			continue
		var d: float = hero.global_position.distance_to(m.global_position)
		if d < best_d:
			best_d = d
			best = m
	if best != null:
		return best
	return boss

func _hit_minions(at: Vector3, radius: float, amount: float, col: Color) -> void:
	for m in minions:
		if m == null or not m.alive():
			continue
		if m.global_position.distance_to(at) <= radius:
			var was_alive: bool = m.alive()
			m.take_hit(amount, at)
			_dmg_number(amount, m.global_position + Vector3(0.0, 2.0, 0.0), col)
			if was_alive and not m.alive():
				# it went down: dust and a lower thud, so a kill does not sound
				# like one more hit in a row of them
				_burst(m.global_position + Vector3(0.0, 0.9, 0.0), col)
				_sfx("res://assets/audio/hit.wav", m.global_position + Vector3(0, 1.0, 0), -1.0, 0.72)
			else:
				# every hit the same pitch reads as a machine gun; nudge it
				_sfx("res://assets/audio/hit.wav", m.global_position + Vector3(0, 1.0, 0), -2.0, randf_range(0.94, 1.06))

func _build_camera() -> void:
	cam = Camera3D.new()
	cam.fov = 55.0
	add_child(cam)
	cam.position = Vector3(0, 1.50, 2.30)
	cam.look_at(Vector3(0, 1.05, -1.6))

func _design_scale(vs: Vector2) -> float:
	# a phone hands Godot a much smaller logical viewport than a desktop window
	# (Android divides the screen by its display scale), so nothing in the HUD
	# may be a fixed pixel count: every measurement is a multiple of this factor
	return clampf(minf(vs.x / 1280.0, vs.y / 576.0), 0.34, 1.30)

func _wheel_center(vs: Vector2) -> Vector2:
	# keep the whole wheel on screen with a thumb's margin, in design space
	var r := 168.0 + 100.0 * 0.5 + 22.0 + SAFE
	return Vector2(vs.x - r, vs.y - r)

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	hud_top = ColorRect.new()
	hud_top.color = Color(0.08, 0.07, 0.1, 0.55)
	hud_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(hud_top)

	hero_hp_bar = ProgressBar.new()
	hero_hp_bar.max_value = hero_hp_max
	hero_hp_bar.value = hero_hp
	hud.add_child(hero_hp_bar)

	boss_hp_bar = ProgressBar.new()
	boss_hp_bar.max_value = boss_hp_max
	boss_hp_bar.value = boss_hp
	hud.add_child(boss_hp_bar)

	hud_l1 = Label.new()
	hud_l1.text = "البطل"
	hud.add_child(hud_l1)

	if chapter_num > 0:
		# a chapter fight chains from one chapter to the next, so the HUD has to
		# say which one he is in
		hud_ch = Label.new()
		hud_ch.text = "الفصل %d من %d" % [chapter_num, chapter_total]
		hud_ch.add_theme_color_override("font_color", Color(1.0, 0.88, 0.52))
		hud_ch.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		hud_ch.add_theme_constant_override("outline_size", 6)
		hud_ch.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hud_ch.text_direction = Control.TEXT_DIRECTION_RTL
		hud_ch.anchor_left = 0.5
		hud_ch.anchor_right = 0.5
		hud.add_child(hud_ch)
		# the chapter's own name from the novel data, so the fight has a place
		# in the story instead of being a nameless arena round
		var ctitle := _chapter_title()
		if ctitle != "":
			hud_ct = Label.new()
			hud_ct.text = ctitle
			hud_ct.add_theme_color_override("font_color", Color(0.95, 0.90, 0.76))
			hud_ct.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
			hud_ct.add_theme_constant_override("outline_size", 6)
			hud_ct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			hud_ct.text_direction = Control.TEXT_DIRECTION_RTL
			hud_ct.anchor_left = 0.5
			hud_ct.anchor_right = 0.5
			hud.add_child(hud_ct)

	flash = ColorRect.new()
	flash.color = Color(1, 1, 1, 0.0)
	flash.anchor_right = 1.0
	flash.anchor_bottom = 1.0
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(flash)

	# top-left controls: back to the menu and a sound toggle, both thumb-sized
	hud_back = Button.new()
	hud_back.text = "رجوع"
	hud_back.pressed.connect(func(): get_tree().change_scene_to_file("res://Main.tscn"))
	hud.add_child(hud_back)
	hud_snd = Button.new()
	hud_snd.text = "الصوت"
	hud_snd.pressed.connect(func():
		var bus := AudioServer.get_bus_index("Master")
		AudioServer.set_bus_mute(bus, not AudioServer.is_bus_mute(bus))
		hud_snd.text = "صامت" if AudioServer.is_bus_mute(bus) else "الصوت"
	)
	hud.add_child(hud_snd)

	hud_l2 = Label.new()
	hud_l2.text = str(stage_cfg.get("boss", "حارس وادي السراج"))
	hud_l2.anchor_left = 1.0
	hud_l2.anchor_right = 1.0
	hud_l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud.add_child(hud_l2)

	# radial spell wheel: attack in the middle, spells orbiting on the right.
	# It is built once in design space (1280x576) and then scaled into the
	# bottom-right corner, so the same wheel works on any screen.
	wheel = load("res://scripts/spell_wheel.gd").new()
	hud.add_child(wheel)
	wheel.build(SPELLS, _wheel_center(Vector2(1280.0, 576.0)))
	wheel.spell_chosen.connect(func(id: String): cast_spell(id))
	wheel.attack_pressed.connect(func(): _attack())

	book_btn = Button.new()
	var book := book_btn
	book.text = "كتاب التعاويذ"
	book.anchor_top = 1.0
	book.anchor_bottom = 1.0
	book.pressed.connect(toggle_book)
	hud.add_child(book)

	# virtual joystick for touch play (left half of the screen)
	pad = JoyPad.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.anchor_right = 1.0
	pad.anchor_bottom = 1.0
	hud.add_child(pad)

	# caption that names the spell being cast
	caption = Label.new()
	caption.text = ""
	caption.anchor_right = 1.0
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	caption.add_theme_constant_override("outline_size", 8)
	caption.modulate = Color(1, 1, 1, 0)
	hud.add_child(caption)

	_layout_hud()
	get_viewport().size_changed.connect(_layout_hud)

func _layout_hud() -> void:
	# every element is placed from the live viewport size and the design scale,
	# so a 2340x1080 phone, a tablet and a desktop window all get the same HUD
	if hud == null:
		return
	var vs: Vector2 = get_viewport().get_visible_rect().size
	ui = _design_scale(vs)
	if ui_override > 0.0:
		ui = ui_override
	var s := SAFE * ui
	if hud_top != null:
		hud_top.anchor_left = 0.0
		hud_top.anchor_right = 1.0
		hud_top.offset_left = 0.0
		hud_top.offset_right = 0.0
		hud_top.offset_top = 0.0
		hud_top.offset_bottom = 74.0 * ui
	if hero_hp_bar != null:
		hero_hp_bar.position = Vector2(40.0 * ui + s, 26.0 * ui)
		hero_hp_bar.size = Vector2(300.0 * ui, 22.0 * ui)
		hero_hp_bar.add_theme_font_size_override("font_size", int(maxf(10.0, 12.0 * ui)))
	if hud_l1 != null:
		hud_l1.position = Vector2(40.0 * ui + s, 2.0 * ui)
		hud_l1.add_theme_font_size_override("font_size", int(maxf(11.0, 16.0 * ui)))
	if boss_hp_bar != null:
		boss_hp_bar.anchor_left = 1.0
		boss_hp_bar.anchor_right = 1.0
		boss_hp_bar.offset_left = -400.0 * ui - s
		boss_hp_bar.offset_right = -40.0 * ui - s
		boss_hp_bar.offset_top = 26.0 * ui
		boss_hp_bar.offset_bottom = 48.0 * ui
		boss_hp_bar.add_theme_font_size_override("font_size", int(maxf(10.0, 12.0 * ui)))
	if hud_l2 != null:
		hud_l2.offset_left = -400.0 * ui - s
		hud_l2.offset_right = -40.0 * ui - s
		hud_l2.offset_top = 2.0 * ui
		hud_l2.offset_bottom = 24.0 * ui
		hud_l2.add_theme_font_size_override("font_size", int(maxf(11.0, 16.0 * ui)))
	if hud_ch != null:
		hud_ch.offset_left = -140.0 * ui
		hud_ch.offset_right = 140.0 * ui
		hud_ch.offset_top = 4.0 * ui
		hud_ch.offset_bottom = 34.0 * ui
		hud_ch.add_theme_font_size_override("font_size", int(maxf(12.0, 20.0 * ui)))
	if hud_ct != null:
		hud_ct.offset_left = -260.0 * ui
		hud_ct.offset_right = 260.0 * ui
		hud_ct.offset_top = 34.0 * ui
		hud_ct.offset_bottom = 62.0 * ui
		hud_ct.add_theme_font_size_override("font_size", int(maxf(11.0, 17.0 * ui)))
	if hud_back != null:
		hud_back.position = Vector2(24.0 * ui + s, 58.0 * ui)
		hud_back.size = Vector2(104.0 * ui, 52.0 * ui)
		hud_back.add_theme_font_size_override("font_size", int(maxf(12.0, 20.0 * ui)))
	if hud_snd != null:
		hud_snd.position = Vector2(136.0 * ui + s, 58.0 * ui)
		hud_snd.size = Vector2(104.0 * ui, 52.0 * ui)
		hud_snd.add_theme_font_size_override("font_size", int(maxf(12.0, 20.0 * ui)))
	if book_btn != null:
		book_btn.offset_left = 28.0 * ui + s
		book_btn.offset_right = 248.0 * ui + s
		book_btn.offset_top = -92.0 * ui - s
		book_btn.offset_bottom = -36.0 * ui - s
		book_btn.add_theme_font_size_override("font_size", int(maxf(11.0, 18.0 * ui)))
	if caption != null:
		caption.position = Vector2(0.0, 86.0 * ui)
		caption.offset_bottom = 46.0 * ui
		caption.add_theme_font_size_override("font_size", int(maxf(14.0, 30.0 * ui)))
	if cam != null and vs.y > 1.0:
		# a tall screen would crop the fight to the hero's back: open the lens
		# as the screen gets taller instead of losing the arena
		var aspect := vs.x / vs.y
		var f := 55.0
		if aspect < 1.6:
			f = clampf(55.0 * pow(1.6 / aspect, 0.45), 55.0, 96.0)
		cam.fov = f
	if wheel != null:
		wheel.scale = Vector2(ui, ui)
		wheel.position = Vector2(vs.x - 1280.0 * ui, vs.y - 576.0 * ui)
	if book_panel != null:
		book_panel.scale = Vector2(ui, ui)
		book_panel.position = Vector2(maxf(0.0, (vs.x - 900.0 * ui) * 0.5), maxf(0.0, (vs.y - 604.0 * ui) * 0.5))

func _build_book() -> void:
	book_panel = ColorRect.new()
	book_panel.color = Color(0.06, 0.05, 0.09, 0.92)
	book_panel.size = Vector2(900, 604)
	book_panel.visible = false
	hud.add_child(book_panel)
	_layout_hud()
	var title := Label.new()
	title.text = "كتاب التعاويذ"
	title.position = Vector2(20, 12)
	title.add_theme_font_size_override("font_size", 30)
	book_panel.add_child(title)
	var idx := 0
	for s in SPELLS:
		var col := idx / 4
		var row := idx % 4
		var card := ColorRect.new()
		card.color = Color(0.12, 0.1, 0.16, 0.95)
		card.size = Vector2(424, 118)
		card.position = Vector2(18 + col * 444, 62 + row * 128)
		book_panel.add_child(card)
		var n := Label.new()
		n.add_theme_font_size_override("font_size", 20)
		n.text = str(s["name"]) + "  —  " + str(s["novel"])
		n.modulate = s["color"]
		card.add_child(n)
		n.position = Vector2(12, 8)
		n.size = Vector2(398, 30)
		var d := Label.new()
		d.add_theme_font_size_override("font_size", 15)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.text = str(s["desc"]) + "   (ضرر %d)" % int(s["dmg"])
		card.add_child(d)
		d.position = Vector2(12, 44)
		d.size = Vector2(398, 64)
		idx += 1

func toggle_book() -> void:
	spellbook_open = not spellbook_open
	book_panel.visible = spellbook_open

func _play(clip: String, blend := 0.16) -> void:
	if src_ap == null:
		return
	var lib: AnimationLibrary = src_ap.get_animation_library("")
	if lib == null or not lib.has_animation(clip):
		return
	if blend > 0.0:
		src_ap.play(clip, blend)
	else:
		src_ap.play(clip)
		src_ap.seek(0.0, true)

func _run_touch_test() -> void:
	await get_tree().create_timer(0.4).timeout
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.position = Vector2(300, 520)
	t.pressed = true
	Input.parse_input_event(t)
	for i in 14:
		await get_tree().create_timer(0.1).timeout
		var d := InputEventScreenDrag.new()
		d.index = 0
		d.position = Vector2(300, 520 - 7.0 * float(i + 1))
		Input.parse_input_event(d)
	await get_tree().create_timer(1.4).timeout
	var u := InputEventScreenTouch.new()
	u.index = 0
	u.position = Vector2(300, 422)
	u.pressed = false
	Input.parse_input_event(u)
	await get_tree().create_timer(0.6).timeout

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and event.position.x < 640.0:
			pad_touch = event.index
			pad_origin = event.position
			pad_vec = Vector2.ZERO
			if pad:
				pad.origin = pad_origin
				pad.vec = Vector2.ZERO
				pad.active = true
				pad.queue_redraw()
		elif not event.pressed and event.index == pad_touch:
			pad_touch = -1
			pad_vec = Vector2.ZERO
			if pad:
				pad.active = false
				pad.queue_redraw()
	elif event is InputEventScreenDrag and event.index == pad_touch:
		pad_vec = ((event.position - pad_origin) / 96.0).limit_length(1.0)
		if pad:
			pad.vec = pad_vec
			pad.queue_redraw()

func _show_caption(spell_name: String, novel: String, _col: Color) -> void:
	if caption == null:
		return
	caption.text = spell_name + "   —   " + novel
	caption.modulate = Color(CAPTION_COLOR.r, CAPTION_COLOR.g, CAPTION_COLOR.b, 1.0)
	var tw := create_tween()
	tw.tween_interval(1.7)
	tw.tween_property(caption, "modulate:a", 0.0, 0.5)

func _face_boss() -> void:
	if hero == null or boss == null:
		return
	var d := boss.position - hero.position
	d.y = 0.0
	if d.length() < 0.01:
		return
	hero.rotation.y = atan2(d.x, d.z)

func _hit_stop(seconds := 0.06, slow := 0.08) -> void:
	# a few frames of almost-stopped time on impact; ignore_time_scale keeps the
	# timer honest while the world is slowed
	if Engine.time_scale < 1.0:
		return
	Engine.time_scale = slow
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = 1.0

func _attack() -> void:
	if battle_over:
		return
	if state != "idle":
		return
	_face_boss()
	state = "attack"
	_sfx("res://assets/audio/sword_swing.wav", hero.position + Vector3(0, 1.2, 0), -4.0)
	_play("Sword_Attack")
	await get_tree().create_timer(0.45).timeout
	_damage_boss(14.0, Color(1, 1, 1))
	# the blade lands: a few frames of near-freeze and a spark, so the hit has
	# weight instead of reading as a number going down
	_hit_stop()
	if boss != null and boss_hp > 0.0:
		_burst(boss.position + Vector3(0.0, 1.5, 0.0), Color(1.0, 0.92, 0.66))
	await get_tree().create_timer(0.9).timeout
	if state == "attack":
		state = "idle"
		_play("Idle")

func cast_spell(id: String) -> void:
	if battle_over:
		return
	if state != "idle" or cd.get(id, 0.0) > 0.0:
		return
	_face_boss()
	state = "cast"
	wide = 1.0
	pending_spell = id
	var cs: Dictionary = CAST.get(id, {})
	_play(str(cs.get("clip", "Spell_Simple_Shoot")))
	await get_tree().create_timer(0.35).timeout
	for s in SPELLS:
		if str(s["id"]) == id:
			_show_caption(str(s["name"]), str(s["novel"]), s["color"])
			_spawn_spell(s)
			cd[id] = 4.0
	await get_tree().create_timer(0.75).timeout
	if state == "cast":
		state = "idle"
		_play("Idle")

func _spawn_spell(s: Dictionary) -> void:
	var id := str(s["id"])
	var col: Color = s["color"]
	var from := hero.position + Vector3(0, 1.35, 0)
	var tgt := _target()
	var aim: Vector3 = tgt.global_position if tgt != null else boss.position
	var to := aim + Vector3(0, 1.1, 0)
	match id:
		"fire":
			_sfx("res://assets/audio/spell_fire2.wav", from, 0.0, 1.00)
			_projectile(from, to, col, 1.9, str(s["name"]))
		"frost":
			_sfx("res://assets/audio/spell_frost2.wav", from, 0.0, 0.88)
			_cone(from, col)
			_ice_shards(to, col)
			_frost_cracks(to, col)
			boss_slow = 3.0
			_damage_boss(float(s["dmg"]), col)
		"bolt":
			_sfx("res://assets/audio/spell_bolt2.wav", to, 0.0, 1.18)
			_bolt(to, col)
			_damage_boss(float(s["dmg"]), col)
		"shadow":
			_sfx("res://assets/audio/spell_shadow.wav", to, -3.0, 0.95)
			_shadow_tendrils(to, col)
			boss_slow = 3.2
			_damage_boss(float(s["dmg"]), col)
		"silence":
			_sfx("res://assets/audio/spell_silence.wav", to, -1.0, 1.00)
			_silence_dome(to, col)
			boss_slow = 2.6
			_damage_boss(float(s["dmg"]), col)
		"song":
			_sfx("res://assets/audio/spell_song.wav", from, -4.0, 1.00)
			_song_notes(from, to, col)
			_damage_boss(float(s["dmg"]), col)
		"clock":
			_sfx("res://assets/audio/spell_clock.wav", to, -3.0, 1.00)
			_clock_freeze(to, col)
			boss_slow = 3.6
			_damage_boss(float(s["dmg"]), col)
		"gate":
			_sfx("res://assets/audio/spell_gate.wav", from, -2.0, 1.00)
			_aether_gate(from, to, col)
			_damage_boss(float(s["dmg"]), col)
	_hit_minions(to, 3.4, float(s["dmg"]) * 0.85, col)

func _projectile(from: Vector3, to: Vector3, col: Color, dmg_scale: float, label: String) -> void:
	var orb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.30
	sm.height = 0.60
	orb.mesh = sm
	var mat := SpellLook.smoke(Color(0.10, 0.03, 0.02), Color(1.0, 0.72, 0.28), 0.92, 0.5)
	orb.material_override = mat
	add_child(orb)
	# the coal itself, burning inside the smoke
	var core := MeshInstance3D.new()
	var cs := SphereMesh.new()
	cs.radius = 0.17
	cs.height = 0.34
	core.mesh = cs
	core.material_override = SpellLook.glow(Color(1.0, 0.66, 0.24, 0.95), 4.0)
	orb.add_child(core)
	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = 1.4
	light.omni_range = 2.8
	orb.add_child(light)
	orb.position = from
	# trail: small orbs dropped behind the fireball
	var trail := Timer.new()
	trail.wait_time = 0.035
	trail.autostart = true
	add_child(trail)
	trail.timeout.connect(func():
		var t := MeshInstance3D.new()
		var ts := SphereMesh.new()
		ts.radius = 0.15
		ts.height = 0.30
		t.mesh = ts
		var puff := SpellLook.smoke(Color(0.09, 0.05, 0.04), Color(1.0, 0.66, 0.26), 0.65, 0.6)
		t.material_override = puff
		t.position = orb.position + Vector3(randf_range(-0.08, 0.08), randf_range(-0.08, 0.08), 0)
		add_child(t)
		var tw2 := create_tween()
		tw2.tween_property(t, "scale", Vector3(1.7, 1.7, 1.7), 0.30)
		tw2.parallel().tween_method(func(v): puff.set_shader_parameter("fade", v), 0.0, 1.0, 0.34)
		tw2.tween_callback(t.queue_free)
		# an ember every other puff
		if randi() % 2 == 0:
			var em := MeshInstance3D.new()
			var es := SphereMesh.new()
			es.radius = 0.045
			es.height = 0.09
			em.mesh = es
			em.material_override = SpellLook.glow(Color(1.0, 0.80, 0.40, 0.95), 3.0)
			em.position = t.position + Vector3(randf_range(-0.1, 0.1), randf_range(-0.05, 0.2), 0)
			add_child(em)
			var etw := create_tween()
			etw.tween_property(em, "position", em.position + Vector3(randf_range(-0.3, 0.3), randf_range(0.3, 0.7), 0), 0.45)
			etw.parallel().tween_property(em, "scale", Vector3(0.1, 0.1, 0.1), 0.45)
			etw.tween_callback(em.queue_free))
	var tw := create_tween()
	tw.tween_property(orb, "position", to, 0.45)
	await tw.finished
	trail.queue_free()
	_fire_column(to, col)
	_damage_boss(26.0, col)
	orb.queue_free()

func _frost_cracks(at: Vector3, col: Color) -> void:
	# cracks of ice spreading in the sand around the enemy so the frost holds
	# the ground it landed on instead of only hanging in the air
	var ground := Vector3(at.x, 0.03, at.z)
	var ice := SpellLook.smoke(Color(0.05, 0.10, 0.16), Color(0.62, 0.88, 1.0), 0.85, 0.35)
	var seam := SpellLook.glow(Color(0.72, 0.92, 1.0, 0.55), 1.6)
	for i in 7:
		var ang := TAU * float(i) / 7.0 + randf_range(-0.25, 0.25)
		var holder := Node3D.new()
		add_child(holder)
		var pts: Array = [ground]
		var rad := 0.35
		for k in 3:
			rad += randf_range(0.55, 0.85)
			var p := ground + Vector3(cos(ang) * rad, 0.0, sin(ang) * rad)
			p += Vector3(randf_range(-0.18, 0.18), 0.0, randf_range(-0.18, 0.18))
			pts.append(p)
		SpellLook.tube(holder, pts, 0.075, 0.02, ice)
		SpellLook.tube(holder, pts, 0.030, 0.008, seam)
		var tw := create_tween()
		tw.tween_property(holder, "scale", Vector3(1.10, 1.0, 1.10), 0.25)
		tw.tween_interval(0.55)
		tw.tween_property(holder, "scale", Vector3(1.0, 0.02, 1.0), 0.45)
		tw.tween_callback(holder.queue_free)

func _fire_column(at: Vector3, col: Color) -> void:
	# the flame belongs to the enemy: a hot core on the body, plumes climbing
	# around it, embers, and only a faint warm patch on the sand underneath
	var ground := Vector3(at.x, 0.02, at.z)
	var smoke := SpellLook.smoke(Color(0.09, 0.035, 0.02), Color(1.0, 0.60, 0.20), 0.62, 0.72)
	var ball := MeshInstance3D.new()
	var bs := SphereMesh.new()
	bs.radius = 0.55
	bs.height = 1.10
	ball.mesh = bs
	ball.material_override = SpellLook.glow(Color(1.0, 0.62, 0.20, 0.85), 3.2)
	ball.position = at
	add_child(ball)
	var btw := create_tween()
	btw.tween_property(ball, "scale", Vector3(1.30, 1.30, 1.30), 0.10)
	btw.tween_property(ball, "scale", Vector3(0.04, 0.04, 0.04), 0.45)
	btw.tween_callback(ball.queue_free)
	for i in 6:
		var ang := TAU * float(i) / 6.0 + randf_range(-0.22, 0.22)
		var rad := randf_range(0.22, 0.62)
		var base := ground + Vector3(cos(ang) * rad, 0.0, sin(ang) * rad)
		var top := at + Vector3(cos(ang) * rad * 0.35, randf_range(0.65, 1.45), sin(ang) * rad * 0.35)
		var mid := base.lerp(top, 0.55) + Vector3(randf_range(-0.1, 0.1), 0.1, randf_range(-0.1, 0.1))
		var holder := Node3D.new()
		add_child(holder)
		SpellLook.tube(holder, [base, mid, top], 0.34, 0.10, smoke)
		var htw := create_tween()
		htw.tween_property(holder, "position:y", randf_range(0.5, 1.1), 0.55).set_delay(0.02 * float(i))
		htw.parallel().tween_property(holder, "scale", Vector3(0.25, 0.25, 0.25), 0.55)
		htw.tween_callback(holder.queue_free)
	var ember := SpellLook.glow(Color(1.0, 0.78, 0.36, 0.95), 3.0)
	for i in 16:
		var em := MeshInstance3D.new()
		var es := SphereMesh.new()
		es.radius = 0.045
		es.height = 0.09
		em.mesh = es
		em.material_override = ember
		var ea := randf_range(0.0, TAU)
		var er := randf_range(0.1, 0.6)
		em.position = ground + Vector3(cos(ea) * er, randf_range(0.1, 1.4), sin(ea) * er)
		add_child(em)
		var etw := create_tween()
		etw.tween_property(em, "position", em.position + Vector3(randf_range(-0.2, 0.2), randf_range(0.6, 1.6), randf_range(-0.2, 0.2)), randf_range(0.5, 0.9))
		etw.parallel().tween_property(em, "scale", Vector3(0.1, 0.1, 0.1), 0.8)
		etw.tween_callback(em.queue_free)
	var patch_mat := SpellLook.smoke(Color(0.10, 0.04, 0.02), Color(1.0, 0.58, 0.20), 0.26, 0.30)
	var patch := SpellLook.ground_ring(self, ground, 0.45, 0.85, patch_mat)
	var ptw := create_tween()
	ptw.tween_property(patch, "scale", Vector3(1.6, 1.0, 1.6), 0.35)
	ptw.tween_method(func(v): patch_mat.set_shader_parameter("fade", v), 0.0, 1.0, 0.55)
	ptw.tween_callback(patch.queue_free)

func _flame_tongues(at: Vector3, col: Color) -> void:
	# a short plume of dark smoke with embers climbing out of it: reads as fire
	# without the flat additive slabs a cone gives at this camera angle
	var smoke := SpellLook.smoke(Color(0.10, 0.04, 0.03), Color(1.0, 0.62, 0.22), 0.55, 0.65)
	for i in 3:
		var ang := TAU * float(i) / 3.0 + randf_range(-0.3, 0.3)
		var base := at + Vector3(cos(ang) * 0.25, 0.0, sin(ang) * 0.25)
		var h := randf_range(1.1, 1.7)
		var pts: Array = []
		for k in 4:
			var t := float(k) / 3.0
			pts.append(base + Vector3(sin(t * 2.0 + float(i)) * 0.30, h * t, cos(t * 1.7 + float(i)) * 0.30))
		var root := Node3D.new()
		add_child(root)
		SpellLook.tube(root, pts, 0.26, 0.10, smoke)
		root.scale = Vector3(1.0, 0.05, 1.0)
		var tw := create_tween()
		tw.tween_property(root, "scale:y", 1.0, 0.20).set_delay(0.03 * float(i)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.45)
		tw.tween_property(root, "scale:y", 0.10, 0.35)
		tw.tween_callback(root.queue_free)
	# embers: small, bright, rising and fading
	var ember := SpellLook.glow(Color(1.0, 0.62, 0.22, 0.9), 1.6)
	for i in 16:
		var em := MeshInstance3D.new()
		var es := SphereMesh.new()
		es.radius = randf_range(0.035, 0.075)
		es.height = es.radius * 2.0
		em.mesh = es
		em.material_override = ember
		var a2 := randf_range(0.0, TAU)
		var r2 := randf_range(0.05, 0.85)
		em.position = at + Vector3(cos(a2) * r2, randf_range(0.05, 0.35), sin(a2) * r2)
		add_child(em)
		var etw := create_tween()
		etw.tween_property(em, "position", em.position + Vector3(randf_range(-0.35, 0.35), randf_range(0.9, 2.0), randf_range(-0.35, 0.35)), randf_range(0.45, 0.9)).set_delay(randf_range(0.0, 0.25))
		etw.parallel().tween_property(em, "scale", Vector3(0.15, 0.15, 0.15), 0.9)
		etw.tween_callback(em.queue_free)

func _burst(at: Vector3, col: Color) -> void:
	var p := CPUParticles3D.new()
	p.amount = 48
	p.lifetime = 0.8
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector3(0, 1, 0)
	p.spread = 180.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 7.0
	p.gravity = Vector3(0, -3.0, 0)
	p.scale_amount_min = 0.08
	p.scale_amount_max = 0.22
	var mesh := SphereMesh.new()
	mesh.radius = 0.12
	mesh.height = 0.24
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 5.0
	mesh.material = mat
	p.mesh = mesh
	p.position = at
	add_child(p)
	p.emitting = true
	await get_tree().create_timer(1.1).timeout
	p.queue_free()

func _cone(from: Vector3, col: Color) -> void:
	# cold mist out of the hand, then shards of ice bursting up around the feet
	var target: Vector3 = boss.position if boss else from + Vector3(0, 0, -3.2)
	var ground := Vector3(target.x, 0.02, target.z)
	var p := CPUParticles3D.new()
	p.amount = 40
	p.lifetime = 0.7
	p.one_shot = true
	p.explosiveness = 0.9
	p.direction = Vector3(0, 0, -1)
	p.spread = 22.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 11.0
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 0.1
	p.scale_amount_max = 0.2
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.1, 0.1, 0.5)
	mesh.material = SpellLook.smoke(Color(0.42, 0.60, 0.78), Color(0.95, 0.99, 1.0), 0.85, 0.3)
	p.mesh = mesh
	p.position = from + Vector3(0, 0, -0.3)
	add_child(p)
	p.emitting = true
	_frost_patch(target, col)
	var ice := SpellLook.smoke(Color(0.40, 0.58, 0.76), Color(0.95, 0.99, 1.0), 0.92, 0.15)
	for i in 8:
		var ang := TAU * float(i) / 8.0 + randf_range(-0.22, 0.22)
		var rad := randf_range(0.35, 1.35)
		var base := ground + Vector3(cos(ang) * rad, 0.0, sin(ang) * rad)
		var h := randf_range(0.7, 1.8)
		var tip := base + Vector3(cos(ang) * 0.28, h, sin(ang) * 0.28)
		var root := Node3D.new()
		add_child(root)
		SpellLook.tube(root, [base, tip], 0.13, 0.005, ice)
		root.scale = Vector3(1.0, 0.02, 1.0)
		var tw := create_tween()
		tw.tween_property(root, "scale:y", 1.0, 0.16).set_delay(0.022 * float(i)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.6)
		tw.tween_property(root, "scale:y", 0.02, 0.30)
		tw.tween_callback(root.queue_free)
	await get_tree().create_timer(1.0).timeout
	p.queue_free()

func _frost_patch(at: Vector3, col: Color) -> void:
	# ice sheet: one faceted disc instead of paper rectangles, plus a few raised shards
	var sheet := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 1.60
	dm.bottom_radius = 1.90
	dm.height = 0.10
	dm.radial_segments = 11
	sheet.mesh = dm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.74, 0.90, 1.0, 0.50)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.roughness = 0.05
	smat.metallic = 0.25
	smat.metallic_specular = 0.95
	smat.rim_enabled = true
	smat.rim = 0.6
	smat.rim_tint = 0.5
	smat.emission_enabled = true
	smat.emission = col
	smat.emission_energy_multiplier = 0.30
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED
	sheet.material_override = smat
	sheet.position = at + Vector3(0, 0.05, 0)
	sheet.rotation_degrees = Vector3(0, randf_range(0, 360), 0)
	add_child(sheet)
	# flat facet plates over the sheet so it reads as cracked ice, not a smooth disc
	for i in 6:
		var pl := MeshInstance3D.new()
		var pm2 := PrismMesh.new()
		pm2.size = Vector3(randf_range(0.5, 0.95), 0.04, randf_range(0.45, 0.85))
		pl.mesh = pm2
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color(0.88, 0.96, 1.0, 0.85)
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pmat.roughness = 0.08
		pmat.metallic = 0.2
		pmat.emission_enabled = true
		pmat.emission = col
		pmat.emission_energy_multiplier = 0.45
		pl.material_override = pmat
		var ang := randf() * TAU
		var rad := randf_range(0.2, 1.5)
		pl.position = at + Vector3(cos(ang) * rad, 0.10 + randf() * 0.02, sin(ang) * rad)
		pl.rotation_degrees = Vector3(randf_range(-6, 6), randf() * 360.0, randf_range(-6, 6))
		add_child(pl)
		var tpl := create_tween()
		tpl.tween_interval(2.4)
		tpl.tween_property(pmat, "albedo_color:a", 0.0, 1.1)
		tpl.tween_callback(pl.queue_free)
	var tws := create_tween()
	tws.tween_interval(2.4)
	tws.tween_property(smat, "albedo_color:a", 0.0, 1.2)
	tws.tween_callback(sheet.queue_free)
	# chunky faceted crystals: hexagonal body with a pointed tip, bright core inside
	for i in 11:
		var root := Node3D.new()
		add_child(root)
		root.position = at + Vector3(randf_range(-1.25, 1.25), 0.0, randf_range(-1.05, 1.05))
		root.rotation_degrees = Vector3(randf_range(-26, 26), randf_range(0, 360), randf_range(-26, 26))
		var h := randf_range(0.26, 0.62)
		var br := randf_range(0.09, 0.19)
		var body := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = br * 0.78
		bm.bottom_radius = br
		bm.height = h * 0.72
		bm.radial_segments = 6
		body.mesh = bm
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(0.70, 0.89, 1.0, 0.62)
		bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bmat.roughness = 0.05
		bmat.metallic = 0.2
		bmat.metallic_specular = 0.95
		bmat.rim_enabled = true
		bmat.rim = 0.9
		bmat.rim_tint = 0.45
		bmat.emission_enabled = true
		bmat.emission = col
		bmat.emission_energy_multiplier = 0.28
		bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		body.material_override = bmat
		body.position = Vector3(0, h * 0.36, 0)
		root.add_child(body)
		var tip := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 0.0
		tm.bottom_radius = br * 0.78
		tm.height = h * 0.30
		tm.radial_segments = 6
		tip.mesh = tm
		tip.material_override = bmat
		tip.position = Vector3(0, h * 0.87, 0)
		root.add_child(tip)
		var core := MeshInstance3D.new()
		var cm2 := CylinderMesh.new()
		cm2.top_radius = 0.0
		cm2.bottom_radius = br * 0.34
		cm2.height = h * 0.82
		cm2.radial_segments = 6
		core.mesh = cm2
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = Color(0.93, 0.99, 1.0, 0.85)
		cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cmat.emission_enabled = true
		cmat.emission = Color(0.62, 0.86, 1.0)
		cmat.emission_energy_multiplier = 1.4
		cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		core.material_override = cmat
		core.position = Vector3(0, h * 0.44, 0)
		root.add_child(core)
		var tw2 := create_tween()
		tw2.tween_interval(2.4)
		tw2.tween_property(bmat, "albedo_color:a", 0.0, 1.1)
		tw2.parallel().tween_property(cmat, "albedo_color:a", 0.0, 1.1)
		tw2.tween_callback(root.queue_free)

func _ice_shards(at: Vector3, col: Color) -> void:
	for i in 5:
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.16, 0.9, 0.16)
		m.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = col
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 2.5
		m.material_override = mat
		m.position = at + Vector3(randf_range(-0.6, 0.6), -0.6, randf_range(-0.6, 0.6))
		add_child(m)
		var tw := create_tween()
		tw.tween_property(m, "position:y", at.y + 0.7, 0.18)
		tw.tween_interval(0.5)
		tw.tween_property(m, "scale", Vector3(0.01, 0.01, 0.01), 0.4)
		tw.tween_callback(m.queue_free)

func _shadow_tendrils(at: Vector3, col: Color) -> void:
	# arms of smoke crawl out of the sand and hold the enemy: dark through the
	# middle so they read on pale sand, with the game's gold catching the edge
	var smoke := SpellLook.smoke(Color(0.03, 0.015, 0.07), Color(0.86, 0.66, 0.30), 0.90, 0.80)
	smoke.set_shader_parameter("rim_power", 1.05)
	var pool_mat := SpellLook.smoke(Color(0.015, 0.005, 0.04), Color(0.95, 0.76, 0.32), 0.88, 0.30)
	# `at` is the enemy's chest; the arms have to come out of the sand under it
	var ground := Vector3(at.x, 0.02, at.z)
	var pool := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 1.42
	pm.bottom_radius = 1.60
	pm.height = 0.02
	pm.radial_segments = 32
	pool.mesh = pm
	pool.material_override = pool_mat
	pool.position = ground
	add_child(pool)
	var ptw := create_tween()
	ptw.tween_property(pool, "scale", Vector3(1.3, 1.0, 1.3), 0.45)
	ptw.tween_interval(0.85)
	ptw.tween_method(func(v): pool_mat.set_shader_parameter("fade", v), 0.0, 1.0, 0.4)
	ptw.tween_callback(pool.queue_free)
	for i in 9:
		var ang := TAU * float(i) / 9.0 + randf_range(-0.14, 0.14)
		var rad := randf_range(0.55, 1.35)
		var base := ground + Vector3(cos(ang) * rad, 0.0, sin(ang) * rad)
		var h := at.y + randf_range(0.55, 1.25)
		var lean := base.direction_to(ground) * randf_range(0.55, 1.00)
		var pts: Array = []
		var segs := 5
		for k in segs + 1:
			var t := float(k) / float(segs)
			var pt := base.lerp(ground, t * 0.42)
			pt.y = h * t
			pt += lean * t * t * 1.6
			pt.x += sin(t * 3.2 + float(i)) * 0.09
			pt.z += cos(t * 3.2 + float(i)) * 0.09
			pts.append(pt)
		var root := Node3D.new()
		add_child(root)
		SpellLook.tube(root, pts, 0.34, 0.05, smoke)
		root.scale = Vector3(1.0, 0.05, 1.0)
		var tw := create_tween()
		tw.tween_property(root, "scale:y", 1.0, 0.22).set_delay(0.035 * float(i)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(1.05)
		tw.tween_property(root, "scale:y", 0.04, 0.35)
		tw.tween_callback(root.queue_free)
	# a few gold sparks drift up out of the dark
	var spark := SpellLook.glow(Color(1.0, 0.86, 0.45), 2.6)
	for i in 7:
		var sm := MeshInstance3D.new()
		var ss := SphereMesh.new()
		ss.radius = 0.05
		ss.height = 0.10
		sm.mesh = ss
		sm.material_override = spark
		var sa := randf_range(0.0, TAU)
		var sr := randf_range(0.4, 1.2)
		sm.position = at + Vector3(cos(sa) * sr, randf_range(0.1, 0.5), sin(sa) * sr)
		add_child(sm)
		var stw := create_tween()
		stw.tween_property(sm, "position:y", sm.position.y + randf_range(1.0, 1.8), randf_range(0.7, 1.2))
		stw.parallel().tween_property(sm, "scale", Vector3(0.2, 0.2, 0.2), 1.0)
		stw.tween_callback(sm.queue_free)
	_screen_flash(Color(0.10, 0.05, 0.14))

func _silence_dome(at: Vector3, col: Color) -> void:
	# a grey dome drops over the enemy and squeezes shut
	var dome := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.85
	sm.height = 3.7
	sm.is_hemisphere = true
	sm.radial_segments = 20
	sm.rings = 8
	dome.mesh = sm
	var mat := SpellLook.smoke(Color(0.02, 0.03, 0.06), Color(0.70, 0.78, 0.92), 0.88, 0.55)
	mat.set_shader_parameter("rim_power", 3.2)
	dome.material_override = mat
	dome.position = at
	dome.scale = Vector3(1.02, 1.02, 1.02)
	add_child(dome)
	var tw := create_tween()
	tw.tween_property(dome, "scale", Vector3(0.10, 0.10, 0.10), 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.parallel().tween_method(func(v): mat.set_shader_parameter("fade", v), 0.0, 1.0, 0.55)
	tw.tween_callback(dome.queue_free)
	# three quiet rings collapsing inward
	for k in 3:
		var rr := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 1.5
		tm.outer_radius = 1.58
		tm.rings = 28
		rr.mesh = tm
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(col.r, col.g, col.b, 0.5)
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.emission_enabled = true
		rmat.emission = col
		rmat.emission_energy_multiplier = 1.2
		rr.material_override = rmat
		rr.position = at + Vector3(0, 0.4 + float(k) * 0.75, 0)
		add_child(rr)
		var rtw := create_tween()
		rtw.tween_interval(0.08 * float(k))
		rtw.tween_property(rr, "scale", Vector3(0.06, 0.06, 0.06), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		rtw.parallel().tween_property(rmat, "albedo_color:a", 0.0, 0.5)
		rtw.tween_callback(rr.queue_free)
	_screen_flash(Color(0.7, 0.75, 0.8))

func _song_notes(from: Vector3, at: Vector3, col: Color) -> void:
	# note glyphs spiral from the caster into the enemy, then burst into rings
	# small bright notes: light in the air, not pink tiles
	var mat := SpellLook.glow(Color(1.0, 0.70, 0.88), 2.6)
	for i in 12:
		var n := MeshInstance3D.new()
		var qm := SphereMesh.new()
		qm.radius = 0.055
		qm.height = 0.13
		qm.radial_segments = 8
		qm.rings = 3
		n.mesh = qm
		n.material_override = mat
		add_child(n)
		n.position = from + Vector3(randf_range(-0.3, 0.3), randf_range(-0.2, 0.4), 0)
		var mid := from.lerp(at, 0.5) + Vector3(randf_range(-0.9, 0.9), randf_range(0.4, 1.5), randf_range(-0.6, 0.6))
		var tw := create_tween()
		tw.tween_interval(0.035 * float(i))
		tw.tween_property(n, "position", mid, 0.26)
		tw.tween_property(n, "position", at + Vector3(randf_range(-0.3, 0.3), randf_range(0.3, 1.4), randf_range(-0.3, 0.3)), 0.30)
		tw.tween_callback(n.queue_free)
		var st := create_tween()
		st.tween_interval(0.035 * float(i) + 0.5)
		st.tween_property(n, "scale", Vector3(1.25, 1.25, 1.25), 0.18)
	for k in 3:
		var rr := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.35
		tm.outer_radius = 0.46
		tm.rings = 24
		rr.mesh = tm
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(col.r, col.g, col.b, 0.75)
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.emission_enabled = true
		rmat.emission = col
		rmat.emission_energy_multiplier = 2.5
		rr.material_override = rmat
		rr.position = at + Vector3(0, 1.0, 0)
		add_child(rr)
		var rtw := create_tween()
		rtw.tween_interval(0.55 + 0.12 * float(k))
		rtw.tween_property(rr, "scale", Vector3(5.0, 5.0, 5.0), 0.45)
		rtw.parallel().tween_property(rmat, "albedo_color:a", 0.0, 0.45)
		rtw.tween_callback(rr.queue_free)
	# a ribbon of smoke winds from the singing book to the enemy, so the spell
	# has a body in the air and not just notes
	var ribbon := SpellLook.smoke(Color(0.05, 0.01, 0.04), Color(1.0, 0.58, 0.80), 0.88, 0.42)
	var rpts: Array = []
	var steps := 22
	var start := from.lerp(at, 0.07) + Vector3(0, 0.30, 0)
	for k in steps + 1:
		var t := float(k) / float(steps)
		var c := start.lerp(at, t)
		var ang := t * TAU * 2.2
		var rad := 0.55 * sin(t * PI) + 0.16
		c += Vector3(cos(ang) * rad, 0.50 + sin(t * PI) * 0.70 + sin(ang) * rad * 0.5, sin(ang) * rad)
		rpts.append(c)
	var rib := Node3D.new()
	add_child(rib)
	SpellLook.tube(rib, rpts, 0.11, 0.03, ribbon)
	var rtw2 := create_tween()
	rtw2.tween_property(rib, "scale", Vector3(1.10, 1.10, 1.10), 0.55)
	rtw2.tween_property(rib, "scale", Vector3(0.04, 0.04, 0.04), 0.30)
	rtw2.tween_callback(rib.queue_free)

func _clock_freeze(at: Vector3, col: Color) -> void:
	# a clock face hangs over the enemy; the hands spin and its time stops
	var root := Node3D.new()
	add_child(root)
	root.position = at + Vector3(0, 1.15, 0)
	var face := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.55
	cm.bottom_radius = 0.55
	cm.height = 0.05
	cm.radial_segments = 32
	face.mesh = cm
	var fmat := SpellLook.smoke(Color(0.07, 0.045, 0.015), Color(0.95, 0.80, 0.34), 0.94, 0.18)
	face.material_override = fmat
	face.rotation_degrees = Vector3(90, 0, 0)
	root.add_child(face)
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.52
	tm.outer_radius = 0.59
	tm.rings = 32
	rim.mesh = tm
	var rimat := StandardMaterial3D.new()
	rimat.albedo_color = col
	rimat.emission_enabled = true
	rimat.emission = col
	rimat.emission_energy_multiplier = 3.0
	rimat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rim.material_override = rimat
	# a low haze of smoke around the face so it sits in the same world as the rest
	var aura := MeshInstance3D.new()
	var am := CylinderMesh.new()
	am.top_radius = 1.05
	am.bottom_radius = 1.05
	am.height = 0.02
	am.radial_segments = 28
	aura.mesh = am
	aura.material_override = SpellLook.smoke(Color(0.05, 0.03, 0.01), Color(0.95, 0.80, 0.35), 0.55, 0.40)
	aura.rotation_degrees = Vector3(90, 0, 0)
	aura.position = Vector3(0, 0, -0.08)
	root.add_child(aura)
	rim.rotation_degrees = Vector3(90, 0, 0)
	root.add_child(rim)
	for k in 12:
		var tick := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.035, 0.16, 0.02)
		tick.mesh = bm
		tick.material_override = rimat
		var a := TAU * float(k) / 12.0
		tick.position = Vector3(cos(a) * 0.45, sin(a) * 0.45, 0.0)
		tick.rotation_degrees = Vector3(0, 0, rad_to_deg(a) - 90.0)
		root.add_child(tick)
	var hands: Array = []
	for k in 2:
		var h := MeshInstance3D.new()
		var bm2 := BoxMesh.new()
		bm2.size = Vector3(0.04, 0.34 if k == 0 else 0.24, 0.02)
		h.mesh = bm2
		h.material_override = rimat
		h.position = Vector3(0, 0.17 if k == 0 else 0.12, 0.04)
		root.add_child(h)
		hands.append(h)
	var pivot := Node3D.new()
	root.add_child(pivot)
	for h in hands:
		root.remove_child(h)
		pivot.add_child(h)
	var spin := create_tween()
	spin.tween_property(pivot, "rotation_degrees:z", -1080.0, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var fade := create_tween()
	fade.tween_interval(1.1)
	fade.tween_method(func(v): fmat.set_shader_parameter("fade", v), 0.0, 1.0, 0.5)
	fade.parallel().tween_property(rimat, "albedo_color:a", 0.0, 0.5)
	fade.parallel().tween_property(root, "scale", Vector3(0.2, 0.2, 0.2), 0.5)
	fade.tween_callback(root.queue_free)
	# the enemy is held: frozen bands drop over it
	for k in 3:
		var band := MeshInstance3D.new()
		var bt := TorusMesh.new()
		bt.inner_radius = 0.72
		bt.outer_radius = 0.80
		bt.rings = 26
		band.mesh = bt
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(col.r, col.g, col.b, 0.55)
		bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bmat.emission_enabled = true
		bmat.emission = col
		bmat.emission_energy_multiplier = 2.0
		band.material_override = bmat
		band.position = at + Vector3(0, 0.55 + 0.55 * float(k), 0)
		band.rotation_degrees = Vector3(90, 0, 0)
		add_child(band)
		var btw := create_tween()
		btw.tween_interval(0.12 * float(k))
		btw.tween_property(band, "position:y", at.y + 2.2, 0.7)
		btw.parallel().tween_property(bmat, "albedo_color:a", 0.0, 0.7)
		btw.tween_callback(band.queue_free)
	_screen_flash(Color(1.0, 0.9, 0.6))

func _aether_gate(from: Vector3, at: Vector3, col: Color) -> void:
	# a small gate at the casting hand and a second one at the guardian, with the
	# beam running between them and on through the guardian's body
	var mat := SpellLook.smoke(Color(0.005, 0.05, 0.055), Color(0.42, 1.0, 0.92), 0.92, 0.40)
	var core := SpellLook.glow(Color(0.55, 1.0, 0.95), 3.0)
	var p0 := from + Vector3(0.50, -0.05, -0.60)
	var p1 := at + Vector3(0.0, 0.55, 0.85)
	var dir := (p1 - p0).normalized()
	var gates: Array = []
	for k in 2:
		var g := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.55
		tm.outer_radius = 0.78
		tm.rings = 28
		g.mesh = tm
		g.material_override = mat
		g.position = p0 if k == 0 else p1
		add_child(g)
		g.look_at(g.position + dir, Vector3.UP)
		g.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		var s0 := 0.42 if k == 0 else 0.70
		g.scale = Vector3(s0, s0, s0)
		gates.append(g)
		var tw := create_tween()
		tw.tween_property(g, "scale", Vector3(s0 * 1.15, s0 * 1.15, s0 * 1.15), 0.16)
		tw.tween_interval(0.55)
		tw.tween_property(g, "scale", Vector3(0.05, 0.05, 0.05), 0.25)
		tw.tween_callback(g.queue_free)
	var sheath := Node3D.new()
	add_child(sheath)
	SpellLook.tube(sheath, [p0, p0.lerp(p1, 0.5) + Vector3(0, 0.06, 0), p1], 0.12, 0.07, mat)
	var stw := create_tween()
	stw.tween_interval(0.55)
	stw.tween_property(sheath, "scale", Vector3(0.02, 0.02, 0.02), 0.25)
	stw.tween_callback(sheath.queue_free)
	var pieces: Array = []
	for i in 8:
		var q0 := p0.lerp(p1, float(i) / 8.0)
		var q1 := p0.lerp(p1, float(i + 1) / 8.0)
		q1 += Vector3(randf_range(-0.12, 0.12), randf_range(-0.12, 0.12), randf_range(-0.12, 0.12))
		var m := _seg(q0, q1, 0.085, core)
		m.visible = false
		pieces.append(m)
	var seq := create_tween()
	seq.tween_interval(0.10)
	for m in pieces:
		seq.tween_callback(func(): m.visible = true)
	seq.tween_interval(0.28)
	seq.tween_callback(func():
		for m in pieces:
			m.queue_free())
	# the beam carries on past the second gate into the guardian
	var through := _seg(p1, at + Vector3(0, 0.95, -0.30), 0.10, core)
	through.visible = false
	var ttw := create_tween()
	ttw.tween_interval(0.40)
	ttw.tween_callback(func(): through.visible = true)
	ttw.tween_interval(0.45)
	ttw.tween_callback(func(): through.queue_free())
	_burst(at + Vector3(0, 1.0, 0), col)
	_screen_flash(col)

func _seg(a: Vector3, b: Vector3, r: float, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r * 0.85
	cm.height = maxf(0.05, a.distance_to(b))
	cm.radial_segments = 5
	m.mesh = cm
	m.material_override = mat
	add_child(m)
	m.position = (a + b) * 0.5
	var dir := (b - a)
	if dir.length() > 0.001:
		m.look_at(b, Vector3.UP)
		m.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	return m

func _bolt(at: Vector3, col: Color) -> void:
	# a white-gold core inside a dark halo: the strike reads against a pale sky
	# and against the sand, and it belongs to the same gold language as the UI
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.96, 0.82, 0.95)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 9.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var halo := SpellLook.smoke(Color(0.07, 0.05, 0.12), col, 0.85, 0.45)

	var pieces: Array = []
	var top := at + Vector3(0, 12.5, 0)
	var pts: Array = [top]
	var n := 16
	var side := 1.0
	for i in range(1, n + 1):
		var t := float(i) / n
		var p := top.lerp(at, t)
		if i < n:
			# alternate the offset so the bolt reads as a zigzag, not a wobble
			side = -side
			var amp := 0.85 * (1.0 - 0.35 * t)
			p += Vector3(side * randf_range(0.55, 1.0) * amp, randf_range(-0.15, 0.15), randf_range(-0.55, 0.55) * amp)
		pts.append(p)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.70, 0.86, 1.0, 0.055)
	glow.emission_enabled = true
	glow.emission = Color(0.60, 0.80, 1.0)
	glow.emission_energy_multiplier = 0.8
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in range(pts.size() - 1):
		var r0 := 0.085 * (1.0 - 0.35 * float(i) / n)
		pieces.append(_seg(pts[i], pts[i + 1], r0, mat))
		pieces.append(_seg(pts[i], pts[i + 1], r0 * 2.1, halo))
		pieces.append(_seg(pts[i], pts[i + 1], r0 * 1.35, glow))
	# two forks peeling off the main bolt
	for k in range(2):
		var start_idx := 2 + k * 3
		var base: Vector3 = pts[start_idx]
		var bp: Array = [base]
		var dir := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
		for j in range(4):
			var p2: Vector3 = bp[j] + dir * randf_range(1.1, 2.0) + Vector3(randf_range(-0.4, 0.4), -randf_range(0.9, 1.6), randf_range(-0.4, 0.4))
			bp.append(p2)
		for j in range(bp.size() - 1):
			pieces.append(_seg(bp[j], bp[j + 1], 0.045 * (1.0 - 0.50 * float(j) / 4.0), mat))
			pieces.append(_seg(bp[j], bp[j + 1], 0.045 * 2.4 * (1.0 - 0.50 * float(j) / 4.0), halo))
	# impact light + spark burst
	var light := OmniLight3D.new()
	light.light_color = Color(0.75, 0.85, 1.0)
	light.light_energy = 9.0
	light.omni_range = 12.0
	light.position = at + Vector3(0, 1.0, 0)
	add_child(light)
	# a rounded hot tip where it lands
	var tip := MeshInstance3D.new()
	var ts := SphereMesh.new()
	ts.radius = 0.26
	ts.height = 0.52
	tip.mesh = ts
	tip.material_override = SpellLook.glow(Color(0.92, 0.96, 1.0, 0.95), 4.0)
	tip.position = at + Vector3(0, 0.9, 0)
	add_child(tip)
	var ttw2 := create_tween()
	ttw2.tween_property(tip, "scale", Vector3(1.6, 1.6, 1.6), 0.06)
	ttw2.tween_property(tip, "scale", Vector3(0.05, 0.05, 0.05), 0.18)
	ttw2.tween_callback(tip.queue_free)
	_burst(at, col)
	var ring_mat := SpellLook.smoke(Color(0.06, 0.04, 0.10), col, 0.9, 0.2)
	var ring := SpellLook.ground_ring(self, Vector3(at.x, 0.02, at.z), 0.9, 1.05, ring_mat)
	var rtw2 := create_tween()
	rtw2.tween_property(ring, "scale", Vector3(2.6, 1.0, 2.6), 0.40)
	rtw2.tween_method(func(v): ring_mat.set_shader_parameter("fade", v), 0.0, 1.0, 0.25)
	rtw2.tween_callback(ring.queue_free)
	_screen_flash(Color(0.85, 0.72, 0.35, 0.35))
	shake = 0.3
	var tw := create_tween()
	# one instant flash, then it is gone
	tw.tween_property(light, "light_energy", 0.0, 0.16)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.18)
	tw.parallel().tween_property(glow, "albedo_color:a", 0.0, 0.18)
	tw.tween_callback(func():
		for p3 in pieces:
			p3.queue_free()
		light.queue_free())

func _screen_flash(col: Color) -> void:
	if flash == null:
		return
	flash.color = Color(col.r, col.g, col.b, 0.18)
	var tw := create_tween()
	tw.tween_property(flash, "color:a", 0.0, 0.28)

func _sfx(path: String, at: Vector3, db: float = 0.0, pitch: float = 1.0) -> void:
	var st: AudioStream = load(path)
	if st == null:
		print("MISSING SFX ", path)
		return
	var pl := AudioStreamPlayer3D.new()
	pl.stream = st
	pl.pitch_scale = pitch
	pl.unit_size = 9.0
	pl.max_distance = 45.0
	pl.volume_db = db
	add_child(pl)
	pl.position = at
	pl.play()
	pl.finished.connect(pl.queue_free)
	print("SFX ", path)

func _ensure_dmg_layer() -> void:
	if dmg_layer != null:
		return
	dmg_layer = CanvasLayer.new()
	dmg_layer.layer = 15
	add_child(dmg_layer)

func _dmg_number(amount: float, at: Vector3, col: Color) -> void:
	# Screen-space, not a Label3D: a 3D label floats past the top edge and gets
	# cut in half. Here the number is projected from its world anchor and
	# clamped inside the viewport, so it can never be clipped.
	if battle_over:
		return
	_ensure_dmg_layer()
	var l := Label.new()
	l.text = "-%d" % int(round(amount))
	l.add_theme_font_size_override("font_size", 40)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.02, 0.95))
	l.add_theme_constant_override("outline_size", 10)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = Vector2(220, 62)
	l.pivot_offset = l.size * 0.5
	dmg_layer.add_child(l)
	dmg_labels.append({"l": l, "at": at, "t": 0.0})

func _update_dmg(dt: float) -> void:
	if dmg_labels.is_empty():
		return
	var vs := get_viewport().get_visible_rect().size
	var keep: Array = []
	for it in dmg_labels:
		var l: Label = it["l"]
		if not is_instance_valid(l):
			continue
		it["t"] = float(it["t"]) + dt
		var t: float = it["t"]
		if t >= DMG_LIFE:
			l.queue_free()
			continue
		var world: Vector3 = it["at"] + Vector3(0.0, DMG_RISE * t, 0.0)
		var p: Vector2 = cam.unproject_position(world)
		var half := l.size * 0.5
		var margin := 4.0
		p.x = clampf(p.x, half.x + margin, maxf(half.x + margin, vs.x - half.x - margin))
		p.y = clampf(p.y, half.y + margin, maxf(half.y + margin, vs.y - half.y - margin))
		l.position = p - half
		var fade := clampf((t - 0.5) / (DMG_LIFE - 0.5), 0.0, 1.0)
		l.modulate = Color(1.0, 1.0, 1.0, 1.0 - fade)
		keep.append(it)
	dmg_labels = keep

func _clear_dmg_numbers() -> void:
	# the victory banner must read clean: drop any damage numbers still on screen
	for it in dmg_labels:
		var l = it["l"]
		if is_instance_valid(l):
			l.queue_free()
	dmg_labels.clear()

func _hurt_hero(amount: float) -> void:
	hero_hp = maxf(0.0, hero_hp - amount)
	if hero_hp_bar != null:
		hero_hp_bar.value = hero_hp
	shake = 0.3
	_sfx("res://assets/audio/hurt.wav", hero.position + Vector3(0, 1.2, 0))
	_dmg_number(amount, hero.position + Vector3(0.0, 1.62, 0.0), Color(1.0, 0.42, 0.34))
	if flash != null:
		flash.color = Color(0.7, 0.0, 0.0, 0.30)
		var tw := create_tween()
		tw.tween_property(flash, "color", Color(0.7, 0.0, 0.0, 0.0), 0.4)
	if hero_hp <= 0.0 and not battle_over:
		_hero_down()

func _damage_boss(amount: float, col: Color) -> void:
	boss_hp = maxf(0.0, boss_hp - amount)
	boss_hp_bar.value = boss_hp
	_dmg_number(amount, boss.position + Vector3(0.0, 2.35, 0.0), col)
	if boss and boss_hp > 0.0:
		_sfx("res://assets/audio/hit.wav", boss.position + Vector3(0, 1.2, 0), 0.0, randf_range(0.96, 1.04))
		_boss_play("Hit_Chest")
		var tw := create_tween()
		tw.tween_property(boss, "position", boss.position + Vector3(0, 0.0, 0.35), 0.06)
		tw.tween_property(boss, "position", boss.position, 0.14)
		await get_tree().create_timer(0.45).timeout
		if boss_hp > 0.0:
			_boss_play("Idle")
	if boss_hp <= 0.0:
		_boss_down()

func _boss_roar() -> void:
	# the boss announces the fight, a little deeper in every stage
	if boss == null:
		return
	_sfx("res://assets/audio/roar.wav", boss.global_position + Vector3(0, 1.6, 0), -5.0, 0.96 - 0.08 * float(stage - 1))

func _boss_down() -> void:
	# the crack and the rumble of the body coming down run under the stagger
	if boss != null:
		_sfx("res://assets/audio/boss_fall.wav", boss.global_position + Vector3(0, 1.0, 0), -3.0)
	_boss_play("Death01")
	if boss_ap != null:
		await boss_ap.animation_finished
		if boss_ap:
			boss_ap.pause()
	elif boss_sprite != null and boss_sprite.sprite_frames.has_animation("die"):
		# the sprite boss staggers, then sinks and fades where it stood
		boss_sprite.play("die")
		await get_tree().create_timer(0.9).timeout
		if is_instance_valid(boss_sprite):
			var tw := create_tween()
			tw.tween_property(boss_sprite, "modulate:a", 0.0, 0.7)
			tw.parallel().tween_property(boss_sprite, "position:y", boss_sprite.position.y - 0.5, 0.7)
			await tw.finished
	elif boss_sprite != null:
		# no stagger frames in this sheet: it holds its last pose and sinks away
		var tw := create_tween()
		tw.tween_property(boss_sprite, "modulate:a", 0.0, 1.2)
		tw.parallel().tween_property(boss_sprite, "position:y", boss_sprite.position.y - 0.5, 1.2)
		await tw.finished
	else:
		# mesh boss has no AnimationPlayer; give the fall-and-fade time to play
		await get_tree().create_timer(1.5).timeout
	_award_victory()

func _hide_play_ui() -> void:
	if wheel != null:
		wheel.visible = false
	if book_btn != null:
		book_btn.visible = false

func _hero_down() -> void:
	battle_over = true
	_hide_play_ui()
	_clear_dmg_numbers()
	var sting := AudioStreamPlayer.new()
	sting.stream = load("res://assets/audio/defeat.wav")
	sting.volume_db = -4.0
	add_child(sting)
	sting.play()
	if mus != null:
		var fade := create_tween()
		fade.tween_property(mus, "volume_db", -34.0, 1.2)
	_show_end_banner("هزيمة", "", Color(1.0, 0.42, 0.36), "حاول تاني")

func _show_story() -> void:
	# the story card that stands between the title and the first fight. Every
	# word on it comes from the novel data itself, nothing is invented here.
	var nid := str(stage_cfg.get("novel", "wadi"))
	var nv: Dictionary = NovelData.get_novel(nid)
	if nv.is_empty():
		return
	story_open = true
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.018, 0.015, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	var vs := get_viewport().get_visible_rect().size
	var cover_path := "res://assets/covers/%s.jpg" % nid
	if ResourceLoader.exists(cover_path):
		var tex := TextureRect.new()
		tex.texture = load(cover_path)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.anchor_left = 0.42
		tex.anchor_right = 1.0
		tex.anchor_top = 0.0
		tex.anchor_bottom = 1.0
		tex.modulate = Color(1, 1, 1, 0.55)
		layer.add_child(tex)
		var fade := create_tween()
		tex.modulate.a = 0.0
		fade.tween_property(tex, "modulate:a", 0.55, 1.2)
	var gold := Color(0.85, 0.71, 0.36)
	var title := Label.new()
	title.text = str(nv.get("title", ""))
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", gold)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	title.add_theme_constant_override("outline_size", 14)
	title.text_direction = Control.TEXT_DIRECTION_RTL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title.position = Vector2(vs.x * 0.06, vs.y * 0.20)
	title.size = Vector2(vs.x * 0.36, 90)
	layer.add_child(title)
	var sub := Label.new()
	sub.text = str(nv.get("sub", ""))
	sub.add_theme_font_size_override("font_size", 28)
	sub.add_theme_color_override("font_color", Color(0.92, 0.87, 0.76))
	sub.text_direction = Control.TEXT_DIRECTION_RTL
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sub.position = Vector2(vs.x * 0.06, vs.y * 0.20 + 86)
	sub.size = Vector2(vs.x * 0.36, 50)
	layer.add_child(sub)
	var start := Button.new()
	start.text = "ابدأ القتال"
	start.add_theme_font_size_override("font_size", 30)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.12, 0.09, 0.95)
	sb.border_color = Color(0.85, 0.70, 0.34, 1.0)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	start.add_theme_stylebox_override("normal", sb)
	start.add_theme_stylebox_override("hover", sb)
	start.add_theme_stylebox_override("pressed", sb)
	start.add_theme_color_override("font_color", Color(1.0, 0.88, 0.52))
	start.custom_minimum_size = Vector2(260, 60)
	start.position = Vector2(vs.x * 0.06, vs.y * 0.72)
	start.size = Vector2(260, 60)
	# tapping anywhere on the card starts the fight, not just the button
	var begin := func():
		if not story_open:
			return
		story_open = false
		var d: Dictionary = pending_save if not pending_save.is_empty() else _read_save()
		d["seen_story_" + str(stage)] = true
		pending_save = d
		_save_now()
		var tw := create_tween()
		tw.tween_property(bg, "color:a", 0.0, 0.35)
		tw.parallel().tween_property(title, "modulate:a", 0.0, 0.35)
		tw.parallel().tween_property(sub, "modulate:a", 0.0, 0.35)
		tw.parallel().tween_property(start, "modulate:a", 0.0, 0.35)
		await get_tree().create_timer(0.36).timeout
		_boss_roar()
		layer.queue_free()
	start.pressed.connect(begin)
	bg.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			begin.call())
	layer.add_child(start)

func _read_save() -> Dictionary:
	# the shared save the rest of the game writes; gold or cleared proves it is ours
	for p in ["user://save.json", "user://save.json.bak"]:
		var f := FileAccess.open(p, FileAccess.READ)
		if f == null:
			continue
		var parsed = JSON.parse_string(f.get_as_text())
		f.close()
		if typeof(parsed) == TYPE_DICTIONARY and (parsed.has("gold") or parsed.has("cleared")):
			return parsed
	return {}

func _story_seen() -> bool:
	var d := pending_save if not pending_save.is_empty() else _read_save()
	if bool(d.get("seen_story_" + str(stage), false)):
		return true
	# saves from before the card was per stage carry one plain flag for stage 1
	return stage == 1 and bool(d.get("seen_story", false))
func _show_end_banner(title: String, sub: String, col: Color, action: String) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	# dark plate under the words: gold on sand is unreadable otherwise.
	# The row spans the width so the plate is centred on its own content
	# instead of growing off the right edge.
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	row.offset_top = 78.0
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(row)
	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.05, 0.07, 0.86)
	sb.border_color = Color(0.85, 0.70, 0.34, 0.95)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 46.0
	sb.content_margin_right = 46.0
	sb.content_margin_top = 16.0
	sb.content_margin_bottom = 16.0
	plate.add_theme_stylebox_override("panel", sb)
	row.add_child(plate)
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 4)
	plate.add_child(stack)
	var l := Label.new()
	l.text = title
	l.add_theme_font_size_override("font_size", 60)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 18)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.text_direction = Control.TEXT_DIRECTION_RTL
	stack.add_child(l)
	if sub != "":
		var l2 := Label.new()
		l2.text = sub
		l2.add_theme_font_size_override("font_size", 30)
		l2.add_theme_color_override("font_color", Color(0.95, 0.90, 0.76))
		l2.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		l2.add_theme_constant_override("outline_size", 10)
		l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l2.text_direction = Control.TEXT_DIRECTION_RTL
		stack.add_child(l2)
	if action == "":
		return
	# the action sits inside the plate, under the words, so it can never end up
	# on top of the hero
	var b := Button.new()
	b.text = action
	b.add_theme_font_size_override("font_size", 30)
	b.custom_minimum_size = Vector2(260.0, 58.0)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.16, 0.12, 0.09, 0.95)
	bsb.border_color = Color(0.85, 0.70, 0.34, 1.0)
	bsb.set_border_width_all(2)
	bsb.set_corner_radius_all(12)
	bsb.content_margin_top = 8.0
	bsb.content_margin_bottom = 8.0
	b.add_theme_stylebox_override("normal", bsb)
	var bsb2 := bsb.duplicate()
	bsb2.bg_color = Color(0.30, 0.22, 0.12, 0.98)
	b.add_theme_stylebox_override("hover", bsb2)
	b.add_theme_stylebox_override("pressed", bsb2)
	b.add_theme_color_override("font_color", Color(1.0, 0.88, 0.52))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.75))
	b.pressed.connect(func(): _retry_or_next())
	stack.add_child(b)

func _fell_minions() -> void:
	# the fight is over: whoever is still standing falls where they are
	var k := 0
	for m in minions:
		if m == null or not m.alive():
			continue
		k += 1
		var mm: Node = m
		var wait := 0.12 * float(k)
		if wait <= 0.01:
			mm.die()
		else:
			get_tree().create_timer(wait).timeout.connect(func():
				if is_instance_valid(mm) and mm.alive():
					mm.die())

func _award_victory() -> void:
	battle_over = true
	_hide_play_ui()
	_fell_minions()
	# battle win pays into the same save the rest of the game uses
	var gold := 120
	var xp := 260
	var path := "user://save.json"
	var d: Dictionary = {}
	for p in [path, "user://save.json.bak"]:
		var f := FileAccess.open(p, FileAccess.READ)
		if f == null:
			continue
		var parsed = JSON.parse_string(f.get_as_text())
		f.close()
		if typeof(parsed) == TYPE_DICTIONARY and (parsed.has("gold") or parsed.has("cleared")):
			d = parsed
			break
	d["v"] = 2
	d["gold"] = int(d.get("gold", 0)) + gold
	# the save keys are per novel ("wadi" is this valley); cleared chapters stay
	# untouched because a battle is not a chapter
	var xps: Dictionary = d.get("xps", {})
	xps["wadi"] = int(xps.get("wadi", 0)) + xp
	d["xps"] = xps
	# the save remembers how far he got, so a relaunch carries on from the next
	# stage instead of the first one
	if chapter_num <= 0:
		d["battle_stage"] = mini(stage + 1, STAGES.size())
	# the shelf can send the player in for a chapter: winning it clears that
	# chapter the same way the 2D battle does, or the next one stays locked
	var gs := get_node_or_null("/root/GameState")
	if gs != null and str(gs.chapter_nid) != "":
		var nid := str(gs.chapter_nid)
		var cl: Dictionary = d.get("cleared", {})
		if not cl.has(nid):
			cl[nid] = {}
		cl[nid][str(gs.chapter_num)] = true
		d["cleared"] = cl
		print("CHAPTER cleared ", nid, " ", gs.chapter_num)
		gs.chapter_nid = ""
	pending_save = d
	_save_now()
	_clear_dmg_numbers()
	if mus != null:
		var fade := create_tween()
		fade.tween_property(mus, "volume_db", -34.0, 1.6)
	if amb != null:
		var fade2 := create_tween()
		fade2.tween_property(amb, "volume_db", -26.0, 1.6)
	var sting := AudioStreamPlayer.new()
	sting.stream = load("res://assets/audio/victory_sting.wav")
	sting.volume_db = -5.0
	add_child(sting)
	sting.play()
	print("VICTORY gold+=", gold, " xp+=", xp, " total_gold=", int(d["gold"]), " wadi_xp=", int(xps["wadi"]))
	_show_victory(gold, xp)

func _save_now() -> void:
	# atomic write: temp file, verify, keep the previous save as .bak. A failed
	# write leaves pending_save set so the pause/close handler can try again.
	if pending_save.is_empty():
		return
	var t0 := Time.get_ticks_msec()
	var tmp := "user://save.json.tmp"
	var w := FileAccess.open(tmp, FileAccess.WRITE)
	if w == null:
		push_warning("victory: cannot open temp save")
		save_ok = false
		return
	w.store_string(JSON.stringify(pending_save))
	w.close()
	var check := FileAccess.open(tmp, FileAccess.READ)
	var ok := check != null and JSON.parse_string(check.get_as_text()) != null
	if check != null:
		check.close()
	if not ok:
		push_warning("victory: temp save did not verify, leaving the old save")
		save_ok = false
		return
	var dir := DirAccess.open("user://")
	if dir != null:
		if dir.file_exists("save.json.bak"):
			dir.remove("save.json.bak")
		if dir.file_exists("save.json"):
			dir.rename("save.json", "save.json.bak")
		dir.rename("save.json.tmp", "save.json")
	save_ok = true
	if timing:
		print("TIMING save_write=", Time.get_ticks_msec() - t0, "ms")

func _notification(what: int) -> void:
	# last chance to land the save if the write failed at victory and the
	# player leaves the app before anything else retries it
	if what == NOTIFICATION_PREDELETE or what == NOTIFICATION_EXIT_TREE:
		# a hit stop must never outlive the scene it belongs to
		Engine.time_scale = 1.0
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# the phone's back button does what the on-screen «رجوع» does, so a thumb
		# slip mid-fight never kills the app
		print("GOBACK to shelf")
		get_tree().change_scene_to_file("res://Main.tscn")
		return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if not save_ok and not pending_save.is_empty():
			_save_now()

func _retry_or_next() -> void:
	# winning the last stage loops back to the first one, so the banner always
	# has somewhere to go instead of leaving the player stuck on it
	var gs := get_node_or_null("/root/GameState")
	if chapter_num > 0:
		if chapter_num < chapter_total and gs != null:
			# carry on with the next chapter of the same novel
			gs.chapter_nid = chapter_nid
			gs.chapter_num = chapter_num + 1
			gs.chapter_total = chapter_total
			get_tree().reload_current_scene()
		else:
			get_tree().change_scene_to_file("res://Main.tscn")
		return
	if wrap_to_first:
		if gs != null:
			gs.stage = 1
	elif next_stage_on_press:
		if gs != null:
			gs.stage = mini(stage + 1, STAGES.size())
	get_tree().reload_current_scene()

func _show_victory(gold: int, xp: int) -> void:
	# after the last stage the banner just stands there; otherwise it offers the
	# next one
	var sub := "+%d ذهب     +%d خبرة" % [gold, xp]
	if chapter_num > 0:
		# a chapter fight leads to the next chapter, and the last one leads out
		var more := chapter_num < chapter_total
		next_stage_on_press = false
		wrap_to_first = not more
		var action := "الفصل التالي" if more else "رجوع للرف"
		if more:
			sub += "\nالفصل %d خلص" % chapter_num
		else:
			sub += "\nخلصت فصول الرواية"
		_show_end_banner("انتصار!", sub, Color(1.0, 0.86, 0.45), action)
		return
	next_stage_on_press = stage < STAGES.size()
	wrap_to_first = not next_stage_on_press
	var action := "المرحلة التالية" if next_stage_on_press else "من الأول"
	if wrap_to_first:
		sub += "\nخلصت المراحل التلاتة"
	_show_end_banner("انتصار!", sub, Color(1.0, 0.86, 0.45), action)

func _photo(dt: float) -> void:
	photo_t += dt
	var hp := hero.position if hero != null else Vector3.ZERO
	var idx := int(photo_t / 1.4) % 3
	if idx == 0:
		cam.position = hp + Vector3(0.0, 1.05, -2.55)
		cam.look_at(hp + Vector3(0.0, 1.00, 0.0))
	elif idx == 1:
		cam.position = hp + Vector3(2.9, 1.05, 0.25)
		cam.look_at(hp + Vector3(0.0, 1.00, 0.0))
	else:
		cam.position = hp + Vector3(0.05, 1.58, -0.86)
		cam.look_at(hp + Vector3(0.0, 1.54, 0.0))

func _process(dt: float) -> void:
	if t_first_frame < 0:
		t_first_frame = Time.get_ticks_msec()
		if timing:
			print("TIMING first_frame=", t_first_frame - t_start_ms, "ms")
	_update_dmg(dt)
	if story_open:
		return
	if shot_path != "" and not shot_taken:
		shot_taken = true
		await get_tree().create_timer(shot_delay).timeout
		var img := get_viewport().get_texture().get_image()
		img.save_png(shot_path)
		print("SHOT saved ", shot_path, " ", img.get_width(), "x", img.get_height())
		get_tree().quit()
		return
	if perf:
		perf_t += dt
		perf_frames += 1
		if perf_t >= 4.0:
			print("PERF fps=", Engine.get_frames_per_second(),
				" draw_calls=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				" objects=", Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
				" prims=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
				" nodes=", Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
				" mem_mb=", Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0)
			get_tree().quit()
			return
	if photo_mode:
		_photo(dt)
		return
	for k in cd.keys():
		cd[k] = maxf(0.0, float(cd[k]) - dt)
	if boss and boss_hp > 0.0:
		pass
	if showcase:
		# side-on showcase camera so the hero and the target share the frame
		var mid := hero.position + (boss.position - hero.position) * 0.45
		var cpos := hero.position + Vector3(1.95, 2.05, 2.45)
		if closecam:
			# tight framing on the space between caster and target so the
			# spell's own effect fills the frame
			var t2 := _target()
			var tp: Vector3 = t2.global_position if t2 != null else boss.position
			var impact := hero.position + (tp - hero.position) * 0.62
			cpos = impact + Vector3(2.9, 1.95, 3.6)
			mid = impact
		cam.position = cam.position.lerp(cpos, 1.0 - pow(0.002, dt))
		cam.look_at(mid + Vector3(0.0, 1.20, 0.0))
		if demo:
			_demo_step(dt)
		return
	if closeup and demo_t > 8.85:
		# close inspection camera on the frost patch
		var tgt := boss.position + Vector3(0, 0.22, 0) if boss else hero.position + Vector3(0, 0.2, -3.0)
		cam.position = cam.position.lerp(tgt + Vector3(1.55, 0.95, 1.65), 1.0 - pow(0.0004, dt))
		cam.look_at(tgt)
		if demo:
			_demo_step(dt)
		return
	wide = maxf(0.0, wide - dt / 1.6)
	# camera: behind the hero at shoulder height, with a lag so the walk reads
	var desired := hero.position + Vector3(0.0, 1.58 + 0.30 * wide, 2.55 + 1.75 * wide)
	var k1 := 1.0 - pow(0.0015, dt)
	cam.position = cam.position.lerp(desired, k1)
	if shake > 0.0:
		shake = maxf(0.0, shake - dt)
		cam.position += Vector3(randf_range(-0.05, 0.05), randf_range(-0.04, 0.04), 0.0)
	var look := hero.position + Vector3(0.25, 1.18, -1.5)
	look_target = look_target.lerp(look, 1.0 - pow(0.004, dt))
	cam.look_at(look_target)
	if hero_sprite != null:
		# the walk cycle follows the speed the hero is actually meant to move
		# at, not a per-frame position delta: a single hitched frame used to
		# double the measured speed and make the legs skip
		last_hero_pos = hero.position
		hero_sprite.call("set_walk_speed", WALK_SPEED if walking else 0.0)
		if state == "attack" or state == "cast":
			hero_sprite.call("play_state", "attack")
		elif walking:
			hero_sprite.call("play_state", "walk")
		else:
			hero_sprite.call("play_state", "idle")
		hero_sprite.call("face", Vector3.ZERO)
		# the camera looks along -z, so a hero facing the enemies has his back
		# to the camera: show the back-view sheet, with a little hysteresis so
		# the sheet does not flicker while he strafes
		var away := -cos(hero.rotation.y)
		if away > 0.25:
			hero_view = "back"
		elif away < -0.25:
			hero_view = "front"
		hero_sprite.call("set_view", hero_view)
	if not showcase and not battle_over:
		for m in minions:
			if m != null:
				m.step_ai(dt, hero)
	if not demo:
		_boss_ai(dt)
	if not demo and hero and state == "idle":
		if pad_vec.length() > 0.2:
			var dir := Vector3(pad_vec.x, 0.0, pad_vec.y).normalized()
			hero.position += dir * WALK_SPEED * dt
			hero.position.x = clampf(hero.position.x, -19.0, 19.0)
			hero.position.z = clampf(hero.position.z, -16.0, 17.0)
			hero.rotation.y = atan2(dir.x, dir.z)
			if not walking:
				walking = true
				_play("Walk")
		elif walking:
			walking = false
			_play("Idle")
	if not demo and hero and state == "idle" and not walking:
		# standing still, keep him squared up to the nearest enemy
		var t := _target()
		if t != null:
			var td := t.position - hero.position
			td.y = 0.0
			if td.length() > 0.01:
				hero.rotation.y = lerp_angle(hero.rotation.y, atan2(td.x, td.z), 1.0 - pow(0.05, dt))
	if demo:
		_demo_step(dt)

func _demo_step(dt: float) -> void:
	demo_t += dt
	if backtest and demo_t > 2.5 and not backtest_fired:
		backtest_fired = true
		print("BACKTEST firing go_back")
		_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	if showcase:
		_demo_showcase(dt)
		return
	if demo_t < 2.0:
		_play_walk(1.0)
	elif demo_t < 2.9:
		_play_walk(0.0)
		if not cd.has("atk"):
			cd["atk"] = 1.0
			_attack()
	elif demo_t < 3.0:
		_play_walk(0.0)
	else:
		var slot := int((demo_t - 3.0) / 2.9)
		if slot < DEMO_ORDER.size():
			_play_walk(0.0)
			var sid := str(DEMO_ORDER[slot])
			if not cd.has(sid):
				cast_spell(sid)
		elif demo_t < demo_len - 2.0:
			_play_walk(0.0)
		elif demo_t < demo_len - 0.7:
			if not book_shown:
				book_shown = true
				toggle_book()
		else:
			if book_shown:
				book_shown = false
				toggle_book()
	if demo_t > demo_len:
		get_tree().quit()

func _demo_showcase(dt: float) -> void:
	# tight showcase: four spells back to back, each named in the caption
	demo_len = 0.8 + SHOWCASE_STEP * SHOWCASE_COUNT
	if demo_t > 0.6:
		var idx := showcase_from + int((demo_t - 0.6) / SHOWCASE_STEP)
		if idx < showcase_from + SHOWCASE_COUNT and idx < DEMO_ORDER.size():
			var sid := str(DEMO_ORDER[idx])
			if not cd.has(sid):
				_play_walk(0.0)
				cast_spell(sid)
	if demo_t > demo_len:
		get_tree().quit()

var walking := false
var boss_cd := 1.2
var boss_speed := 1.55
var boss_walking := false
var boss_busy := false

func _boss_clip(kind: String) -> String:
	if boss_ap == null:
		return "Idle"
	for n in boss_ap.get_animation_list():
		var ln := String(n).to_lower()
		if kind == "walk" and (ln.contains("walk") or ln.contains("run")):
			return String(n)
		if kind == "attack" and (ln.contains("attack") or ln.contains("punch") or ln.contains("slash")):
			return String(n)
		if kind == "idle" and ln.contains("idle"):
			return String(n)
	return "Idle"

func _boss_ai(dt: float) -> void:
	if boss == null or hero == null or boss_hp <= 0.0 or boss_busy or battle_over:
		return
	boss_cd = maxf(0.0, boss_cd - dt)
	var to := hero.position - boss.position
	to.y = 0.0
	var dist := to.length()
	if dist > 2.4:
		var dir := to.normalized()
		boss.position += dir * boss_speed * dt
		boss.position.x = clampf(boss.position.x, -19.0, 19.0)
		boss.position.z = clampf(boss.position.z, -16.0, 17.0)
		boss.rotation.y = atan2(dir.x, dir.z)
		if not boss_walking:
			boss_walking = true
			_boss_play(_boss_clip("walk"))
	elif boss_cd <= 0.0:
		boss_cd = 2.6
		_boss_attack()

func _boss_attack() -> void:
	boss_busy = true
	boss_walking = false
	_boss_play(_boss_clip("attack"))
	await get_tree().create_timer(0.55).timeout
	if boss_hp > 0.0 and hero != null and hero.position.distance_to(boss.position) < 3.4:
		_hurt_hero(boss_dmg)
	await get_tree().create_timer(0.75).timeout
	boss_busy = false
	if boss_hp > 0.0:
		_boss_play(_boss_clip("idle"))

func _play_walk(dir: float) -> void:
	if dir > 0.0 and not walking:
		walking = true
		if state == "idle":
			_play("Walk")
	elif dir <= 0.0 and walking:
		walking = false
		if state == "idle":
			_play("Idle")
	if walking and hero and hero.position.z > -2.3:
		hero.position += Vector3(0, 0, -WALK_SPEED) * get_process_delta_time()
		step_t -= get_process_delta_time()
		if step_t <= 0.0:
			step_t = 0.61
			step_side = 1 - step_side
			var wav := "res://assets/audio/step_sand_1.wav" if step_side == 0 else "res://assets/audio/step_sand_2.wav"
			_sfx(wav, hero.position + Vector3(0, 0.05, 0), -9.0, 0.94 + float(step_side) * 0.10)

func _meshes(n: Node) -> Array:
	var out: Array = []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out.append_array(_meshes(c))
	return out

func _find_skel(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var r := _find_skel(c)
		if r:
			return r
	return null

func _find_ap(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var r := _find_ap(c)
		if r:
			return r
	return null
