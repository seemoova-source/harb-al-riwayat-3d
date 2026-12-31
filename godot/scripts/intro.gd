extends Node3D

# Intro: a library door opens, the camera flies into the hall, flying pages gather
# into a vortex that swallows the camera and drops into the battle.
# Built entirely from boxes and the novel covers already in the project.

const TOTAL := 9.0
const BATTLE := "res://Battle3D.tscn"
const SHELF := "res://Main.tscn"
# where the intro drops the player. false = straight into the arena; true = onto
# the novel shelf. Eleven novels are built now, so the shelf is the front door:
# dropping straight into the valley hid every world behind a menu.
const OPEN_ON_SHELF := true
const SEEN_PATH := "user://intro_seen.cfg"

var t := 0.0
var cam: Camera3D
var door_l: Node3D
var door_r: Node3D
var inner_light: OmniLight3D
var seam_glow: MeshInstance3D
var vortex: Node3D
var vortex_light: OmniLight3D
var flash: ColorRect
var pages: Array = []
var orbiters: Array = []
var rings: Array = []
var intro_only := false
var done := false
var whoosh_done := false
var boom_done := false

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--intro-only":
			intro_only = true
	_build()
	if not intro_only and _already_seen():
		_go_battle()
		return
	_play("res://assets/audio/intro_door.wav", 0.6)

func _already_seen() -> bool:
	var cf := ConfigFile.new()
	if cf.load(SEEN_PATH) != OK:
		return false
	return bool(cf.get_value("intro", "seen", false))

func _mark_seen() -> void:
	var cf := ConfigFile.new()
	cf.set_value("intro", "seen", true)
	cf.save(SEEN_PATH)

func _go_battle() -> void:
	if done:
		return
	done = true
	if intro_only:
		get_tree().quit()
		return
	_mark_seen()
	# deferred: this also runs from _ready when the intro was already seen, and
	# the tree is still adding the intro node at that point
	get_tree().call_deferred("change_scene_to_file", SHELF if OPEN_ON_SHELF else BATTLE)

func _play(path: String, at: float) -> void:
	var st: AudioStream = load(path)
	if st == null:
		return
	var pl := AudioStreamPlayer.new()
	pl.stream = st
	add_child(pl)
	pl.play()
	pl.finished.connect(pl.queue_free)

func _mat(col: Color, emis := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.85
	if emis > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emis
	return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _build() -> void:
	var stone := _mat(Color(0.25, 0.22, 0.20))
	var dark := _mat(Color(0.10, 0.09, 0.09))
	var wood := _mat(Color(0.46, 0.31, 0.18))
	var wood2 := _mat(Color(0.26, 0.17, 0.10))
	var warm := _mat(Color(1.0, 0.72, 0.35), 2.2)

	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.035, 0.045, 0.085)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.24, 0.28, 0.42)
	env.ambient_light_energy = 0.68
	env.fog_enabled = true
	env.fog_light_color = Color(0.06, 0.07, 0.12)
	env.fog_density = 0.010
	we.environment = env
	add_child(we)

	# ---- outside: a night facade built around a real doorway ----
	var stone2 := _mat(Color(0.33, 0.30, 0.26))
	var iron := _mat(Color(0.12, 0.12, 0.13))
	_box(self, Vector3(70, 0.3, 44), Vector3(0, -0.15, 18.0), _mat(Color(0.055, 0.055, 0.065)))
	_box(self, Vector3(7.4, 0.10, 16.0), Vector3(0, 0.03, 16.0), _mat(Color(0.16, 0.15, 0.14)))
	# wall, with the opening at x -1.9..1.9, y 0..4.0
	_box(self, Vector3(7.1, 9.0, 0.6), Vector3(-5.45, 4.5, 6.6), stone)
	_box(self, Vector3(7.1, 9.0, 0.6), Vector3(5.45, 4.5, 6.6), stone)
	_box(self, Vector3(3.8, 5.0, 0.6), Vector3(0, 6.5, 6.6), stone)
	# stone joint lines on the outside face
	for jy in [2.6, 4.6, 6.6]:
		_box(self, Vector3(14.6, 0.07, 0.06), Vector3(0, jy, 6.93), _mat(Color(0.13, 0.12, 0.11)))
	# cut-stone frame
	_box(self, Vector3(0.5, 4.3, 1.0), Vector3(-2.15, 2.15, 6.6), stone2)
	_box(self, Vector3(0.5, 4.3, 1.0), Vector3(2.15, 2.15, 6.6), stone2)
	_box(self, Vector3(4.8, 0.5, 1.0), Vector3(0, 4.25, 6.6), stone2)
	# two towers give the facade a silhouette
	for sx in [-1.0, 1.0]:
		var tx: float = sx * 8.4
		_box(self, Vector3(2.8, 9.2, 2.8), Vector3(tx, 4.6, 6.6), stone2)
		var roof := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(3.6, 2.8, 3.6)
		roof.mesh = prism
		roof.material_override = iron
		roof.position = Vector3(tx, 10.5, 6.6)
		add_child(roof)
		_box(self, Vector3(0.30, 0.70, 0.06), Vector3(tx, 7.1, 8.04), warm)
		_box(self, Vector3(0.30, 0.70, 0.06), Vector3(tx, 7.1, 5.16), warm)
	# steps up to the threshold
	_box(self, Vector3(5.6, 0.60, 1.3), Vector3(0, 0.30, 7.45), stone2)
	_box(self, Vector3(6.4, 0.40, 1.3), Vector3(0, 0.20, 8.15), stone2)
	_box(self, Vector3(7.2, 0.20, 1.3), Vector3(0, 0.10, 8.85), stone2)

	# the two door leaves, hinged at the jambs, plank and iron
	door_l = Node3D.new()
	door_l.position = Vector3(-1.9, 0, 6.55)
	add_child(door_l)
	_box(door_l, Vector3(1.9, 3.9, 0.20), Vector3(0.95, 1.95, 0), wood)
	for k in 5:
		_box(door_l, Vector3(0.05, 3.80, 0.24), Vector3(0.30 + float(k) * 0.32, 1.95, 0), wood2)
	for k in 2:
		_box(door_l, Vector3(1.86, 0.16, 0.26), Vector3(0.95, 0.95 + float(k) * 2.0, 0), iron)
	var ring_l := MeshInstance3D.new()
	var tml := TorusMesh.new()
	tml.inner_radius = 0.11
	tml.outer_radius = 0.16
	ring_l.mesh = tml
	ring_l.material_override = iron
	ring_l.position = Vector3(1.62, 1.85, 0.16)
	ring_l.rotation_degrees = Vector3(90, 0, 0)
	door_l.add_child(ring_l)
	door_r = Node3D.new()
	door_r.position = Vector3(1.9, 0, 6.55)
	add_child(door_r)
	_box(door_r, Vector3(1.9, 3.9, 0.20), Vector3(-0.95, 1.95, 0), wood)
	for k in 5:
		_box(door_r, Vector3(0.05, 3.80, 0.24), Vector3(-0.30 - float(k) * 0.32, 1.95, 0), wood2)
	for k in 2:
		_box(door_r, Vector3(1.86, 0.16, 0.26), Vector3(-0.95, 0.95 + float(k) * 2.0, 0), iron)
	var ring_r := MeshInstance3D.new()
	var tmr := TorusMesh.new()
	tmr.inner_radius = 0.11
	tmr.outer_radius = 0.16
	ring_r.mesh = tmr
	ring_r.material_override = iron
	ring_r.position = Vector3(-1.62, 1.85, 0.16)
	ring_r.rotation_degrees = Vector3(90, 0, 0)
	door_r.add_child(ring_r)
	# warm light leaking through the closed seam
	seam_glow = _box(self, Vector3(0.07, 3.7, 0.26), Vector3(0, 1.9, 6.56), warm)

	# night light outside so the facade reads before the door opens
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.58, 0.66, 0.88)
	moon.light_energy = 1.45
	moon.rotation_degrees = Vector3(-34, 158, 0)
	add_child(moon)
	var porch := OmniLight3D.new()
	porch.light_color = Color(1.0, 0.76, 0.46)
	porch.light_energy = 3.4
	porch.omni_range = 13.0
	porch.position = Vector3(0, 3.9, 9.4)
	add_child(porch)
	for lx in [-3.1, 3.1]:
		var ll := OmniLight3D.new()
		ll.light_color = Color(1.0, 0.72, 0.40)
		ll.light_energy = 2.4
		ll.omni_range = 7.0
		ll.position = Vector3(lx, 3.3, 7.3)
		add_child(ll)
		var lan := MeshInstance3D.new()
		var lsm := SphereMesh.new()
		lsm.radius = 0.15
		lsm.height = 0.30
		lan.mesh = lsm
		lan.material_override = warm
		lan.position = ll.position
		add_child(lan)

	# the hall
	_box(self, Vector3(14, 0.2, 16), Vector3(0, 0, -3.0), _mat(Color(0.14, 0.11, 0.09)))
	_box(self, Vector3(14, 0.2, 16), Vector3(0, 7.0, -3.0), dark)
	_box(self, Vector3(0.3, 7.0, 16), Vector3(-6.8, 3.5, -3.0), stone)
	_box(self, Vector3(0.3, 7.0, 16), Vector3(6.8, 3.5, -3.0), stone)
	_box(self, Vector3(14, 7.0, 0.3), Vector3(0, 3.5, -10.2), stone)

	# shelves down both sides, filled with book spines
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261223
	# leather palette: oxblood, walnut, olive, ink, umber
	var leather := [Color(0.17, 0.06, 0.06), Color(0.19, 0.11, 0.05), Color(0.10, 0.11, 0.055), Color(0.055, 0.07, 0.09), Color(0.13, 0.08, 0.10), Color(0.09, 0.06, 0.04)]
	var gilt := _mat(Color(0.86, 0.67, 0.30), 0.55)
	for side in [-1.0, 1.0]:
		for bay in 4:
			var z := 2.6 - float(bay) * 3.2
			var x: float = side * 5.6
			_box(self, Vector3(2.2, 4.6, 0.2), Vector3(x + side * 0.95, 2.3, z), wood2)
			for shelf in 5:
				var y := 0.6 + float(shelf) * 0.85
				_box(self, Vector3(2.2, 0.08, 1.0), Vector3(x, y, z), wood)
				var bx := -0.95
				while bx < 0.95:
					var w := rng.randf_range(0.09, 0.17)
					var h := rng.randf_range(0.36, 0.62)
					var c: Color = leather[rng.randi() % leather.size()]
					var cm := _mat(c)
					cm.roughness = 0.55
					_box(self, Vector3(w, h, 0.7), Vector3(x + bx, y + 0.04 + h * 0.5, z), cm)
					# gilt bands on the spine
					_box(self, Vector3(w * 0.86, 0.035, 0.715), Vector3(x + bx, y + 0.04 + h - 0.09, z), gilt)
					_box(self, Vector3(w * 0.86, 0.025, 0.715), Vector3(x + bx, y + 0.04 + h - 0.19, z), gilt)
					bx += w + 0.02

	# deep red runner down the aisle with a gold border
	_box(self, Vector3(3.4, 0.03, 11.6), Vector3(0, 0.11, -3.0), _mat(Color(0.20, 0.045, 0.05)))
	_box(self, Vector3(3.6, 0.02, 0.10), Vector3(0, 0.13, 2.8), _mat(Color(0.62, 0.46, 0.18)))
	_box(self, Vector3(3.6, 0.02, 0.10), Vector3(0, 0.13, -8.8), _mat(Color(0.62, 0.46, 0.18)))

	# his novel covers, framed on the far wall
	var covers := ["wadi", "man", "ahd", "athir", "samt", "noah"]
	for i in 6:
		var tex: Texture2D = load("res://assets/covers/%s.jpg" % covers[i])
		if tex == null:
			continue
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(2.0, 2.85)
		q.mesh = qm
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex
		m.emission_enabled = true
		m.emission_texture = tex
		m.emission_energy_multiplier = 0.75
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		q.material_override = m
		var cx := -5.5 + float(i) * 2.2
		_box(self, Vector3(2.26, 3.12, 0.16), Vector3(cx, 3.6, -10.14), wood2)
		_box(self, Vector3(2.10, 2.96, 0.06), Vector3(cx, 3.6, -10.05), gilt)
		q.position = Vector3(cx, 3.6, -10.0)
		add_child(q)
	# warm wash over the covers
	for cl in [-2.6, 2.6]:
		var cll := OmniLight3D.new()
		cll.light_color = Color(1.0, 0.80, 0.52)
		cll.light_energy = 3.2
		cll.omni_range = 7.5
		cll.position = Vector3(cl, 5.3, -9.1)
		add_child(cll)

	# warm lamps
	for k in 4:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.78, 0.5)
		lamp.light_energy = 3.4
		lamp.omni_range = 10.0
		lamp.position = Vector3(0, 5.2, 2.0 - float(k) * 3.2)
		add_child(lamp)
		var bulb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.12
		sm.height = 0.24
		bulb.mesh = sm
		bulb.material_override = warm
		bulb.position = lamp.position
		add_child(bulb)

	# brass candelabras down the aisle
	var brass := _mat(Color(0.42, 0.30, 0.13))
	var flame := _mat(Color(1.0, 0.82, 0.45), 3.5)
	for side2 in [-1.0, 1.0]:
		for cz in [0.8, -2.4, -5.6]:
			var px: float = side2 * 4.35
			var pole := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.05
			cyl.bottom_radius = 0.07
			cyl.height = 1.35
			pole.mesh = cyl
			pole.material_override = brass
			pole.position = Vector3(px, 0.68, cz)
			add_child(pole)
			_box(self, Vector3(0.9, 0.06, 0.06), Vector3(px, 1.36, cz), brass)
			for fx in [-0.40, 0.0, 0.40]:
				var cnd := _box(self, Vector3(0.055, 0.22, 0.055), Vector3(px + fx, 1.50, cz), _mat(Color(0.92, 0.88, 0.78)))
				var fl := MeshInstance3D.new()
				var fsm := SphereMesh.new()
				fsm.radius = 0.035
				fsm.height = 0.10
				fl.mesh = fsm
				fl.material_override = flame
				fl.position = Vector3(px + fx, 1.64, cz)
				add_child(fl)
			var clight := OmniLight3D.new()
			clight.light_color = Color(1.0, 0.74, 0.42)
			clight.light_energy = 2.0
			clight.omni_range = 6.0
			clight.position = Vector3(px, 1.72, cz)
			add_child(clight)

	inner_light = OmniLight3D.new()
	inner_light.light_color = Color(1.0, 0.72, 0.38)
	inner_light.light_energy = 0.0
	inner_light.omni_range = 14.0
	inner_light.position = Vector3(0, 2.6, 3.0)
	add_child(inner_light)

	# flying pages
	var page_mat := StandardMaterial3D.new()
	page_mat.albedo_color = Color(0.90, 0.87, 0.78)
	page_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	page_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	page_mat.emission_enabled = true
	page_mat.emission = Color(0.9, 0.88, 0.8)
	page_mat.emission_energy_multiplier = 0.14
	for i in 70:
		var p := MeshInstance3D.new()
		var pm := QuadMesh.new()
		pm.size = Vector2(rng.randf_range(0.16, 0.24), rng.randf_range(0.22, 0.32))
		p.mesh = pm
		p.material_override = page_mat
		p.position = Vector3(rng.randf_range(-4.5, 4.5), rng.randf_range(0.6, 5.0), rng.randf_range(-9.0, 4.0))
		p.rotation_degrees = Vector3(rng.randf_range(0, 360), rng.randf_range(0, 360), rng.randf_range(0, 360))
		add_child(p)
		pages.append({"node": p, "spin": Vector3(rng.randf_range(-60, 60), rng.randf_range(-60, 60), rng.randf_range(-60, 60)), "seed": rng.randf() * 6.28})

	# the vortex: a ringed funnel of pages that grows until it fills the view
	vortex = Node3D.new()
	vortex.position = Vector3(0, 2.7, -9.0)
	add_child(vortex)
	for rr in [[1.08, 1.14], [1.40, 1.46], [1.72, 1.78]]:
		var rmesh := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = float(rr[0])
		tm.outer_radius = float(rr[1])
		tm.rings = 48
		rmesh.mesh = tm
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(1.0, 0.84, 0.52)
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.emission_enabled = true
		rmat.emission = Color(1.0, 0.76, 0.40)
		rmat.emission_energy_multiplier = 1.9
		rmesh.material_override = rmat
		rmesh.rotation_degrees = Vector3(90, 0, 0)
		rmesh.scale = Vector3.ONE * 0.4
		vortex.add_child(rmesh)
		rings.append(rmesh)
	# pages spiralling in a funnel
	for i in 300:
		var o := MeshInstance3D.new()
		var om := QuadMesh.new()
		om.size = Vector2(0.24, 0.33)
		o.mesh = om
		o.material_override = page_mat
		vortex.add_child(o)
		orbiters.append({"node": o, "r": rng.randf_range(1.0, 4.4), "a": rng.randf() * TAU, "y": rng.randf_range(-1.6, 1.6), "sp": rng.randf_range(2.4, 5.2), "k": rng.randf_range(0.7, 1.2)})
	vortex_light = OmniLight3D.new()
	vortex_light.light_color = Color(1.0, 0.84, 0.58)
	vortex_light.light_energy = 0.0
	vortex_light.omni_range = 14.0
	vortex_light.position = Vector3(0, 2.7, -8.6)
	add_child(vortex_light)

	# camera + flash
	cam = Camera3D.new()
	cam.fov = 52.0
	cam.position = Vector3(0, 3.2, 23.0)
	add_child(cam)
	cam.look_at(Vector3(0, 3.9, 6.6))

	var layer := CanvasLayer.new()
	add_child(layer)
	flash = ColorRect.new()
	flash.color = Color(0, 0, 0, 0)
	flash.size = Vector2(1280, 720)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(flash)

	var skip := Label.new()
	var fnt: Font = load("res://assets/fonts/Amiri-Bold.ttf")
	if fnt != null:
		skip.add_theme_font_override("font", fnt)
	skip.text = "تخطي ›"
	skip.add_theme_font_size_override("font_size", 34)
	skip.add_theme_color_override("font_color", Color(1.0, 0.93, 0.80, 0.85))
	skip.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.01, 0.9))
	skip.add_theme_constant_override("outline_size", 7)
	skip.position = Vector2(1030, 26)
	skip.size = Vector2(220, 50)
	skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	layer.add_child(skip)

func _process(dt: float) -> void:
	if done:
		return
	t += dt

	# door swings open
	var d := clampf((t - 0.7) / 1.3, 0.0, 1.0)
	d = d * d * (3.0 - 2.0 * d)
	door_l.rotation.y = -1.35 * d
	door_r.rotation.y = 1.35 * d
	inner_light.light_energy = 3.5 * d
	if seam_glow != null:
		seam_glow.visible = d < 0.22

	# camera: outside, then through the door, then drawn into the vortex
	if t < 2.4:
		var k0 := t / 2.4
		cam.position = Vector3(0, 3.2 - 1.1 * k0, 23.0 - 5.6 * k0)
		cam.look_at(Vector3(0, 4.0 - 1.3 * k0, 6.6))
	elif t < 4.6:
		var k := (t - 2.4) / 2.2
		var ke := k * k
		cam.position = Vector3(0, 2.1 - 0.35 * k, 17.4 - 15.4 * ke)
		cam.look_at(Vector3(0, 1.9, -6.5))
	elif t < 7.0:
		var k2 := (t - 4.6) / 2.4
		var k2e := k2 * k2 * (3.0 - 2.0 * k2)
		cam.position = Vector3(0, 1.75 + 0.65 * k2e, 2.0 - 7.2 * k2e)
		cam.look_at(Vector3(0, 2.9, -10.0))
	else:
		var k3 := clampf((t - 7.0) / 1.5, 0.0, 1.0)
		var e := k3 * k3
		cam.position = cam.position.lerp(vortex.position + Vector3(0, 0, 1.6), e)
		cam.look_at(vortex.position)
		cam.fov = 52.0 + 46.0 * e

	# pages drift, then get pulled into the vortex
	var pull := clampf((t - 4.6) / 2.6, 0.0, 1.0)
	for p in pages:
		var n: MeshInstance3D = p["node"]
		var spin: Vector3 = p["spin"]
		n.rotation_degrees += spin * dt * (0.4 + 0.6 * float(p["seed"]) / 6.28)
		if pull < 0.02:
			n.position += Vector3(sin(t * 0.8 + float(p["seed"])), 0.12 * sin(t * 1.3 + float(p["seed"])), 0.0) * dt
		else:
			var off := n.position - vortex.position
			var r := off.length()
			var ang := atan2(off.z, off.x) + dt * (2.2 + 3.0 * pull)
			r = maxf(0.18, r - dt * (1.4 + 4.0 * pull))
			n.position = vortex.position + Vector3(cos(ang) * r, off.y * (1.0 - dt * 0.7 * pull), sin(ang) * r)
			n.scale = Vector3.ONE * (1.0 - 0.7 * pull)
		# pages that would smear across the lens are hidden
		n.visible = n.position.distance_to(cam.position) > 1.5

	# the vortex opens, spins up and grows until it fills the view
	var vg := clampf((t - 5.0) / 2.2, 0.0, 1.0)
	vortex_light.light_energy = 10.0 * vg
	var rs := 0.45 + 2.9 * vg
	for rg in rings:
		var rn: MeshInstance3D = rg
		rn.scale = Vector3.ONE * rs
	for o in orbiters:
		var n2: MeshInstance3D = o["node"]
		var a: float = float(o["a"]) + t * float(o["sp"]) * (1.0 + 1.6 * vg)
		var r: float = float(o["r"]) * (0.5 + 0.85 * vg)
		var yy: float = float(o["y"]) * (1.0 - 0.35 * vg)
		n2.position = Vector3(cos(a) * r, yy + sin(a * 1.6) * 0.2, sin(a) * r - r * 0.32)
		n2.rotation_degrees = Vector3(a * 57.0, a * 91.0, a * 33.0)
		n2.scale = Vector3.ONE * float(o["k"]) * 0.9

	if t > 4.9 and not whoosh_done:
		whoosh_done = true
		_play("res://assets/audio/intro_whoosh.wav", 0.0)
	if t > 8.0 and not boom_done:
		boom_done = true
		_play("res://assets/audio/intro_boom.wav", 0.0)

	var fl := clampf((t - 7.9) / 0.5, 0.0, 1.0)
	flash.color = Color(1.0, 0.97, 0.9, fl)

	if t >= 8.9:
		_go_battle()

func _unhandled_input(event: InputEvent) -> void:
	if done:
		return
	if event is InputEventScreenTouch and event.pressed:
		_go_battle()
	elif event is InputEventMouseButton and event.pressed:
		_go_battle()
	elif event is InputEventKey and event.pressed:
		_go_battle()
