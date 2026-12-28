extends RefCounted
## Shared look for the hand-cast spells: dark smoke with a bright rim, gold
## sparks, and small helpers so every spell is built from the same language
## instead of flat unshaded cones.

const SMOKE := "res://shaders/spell_smoke.gdshader"

static func smoke(core: Color, rim: Color, alpha := 0.9, turbulence := 0.35) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SMOKE)
	m.set_shader_parameter("core_color", core)
	m.set_shader_parameter("rim_color", rim)
	m.set_shader_parameter("alpha", alpha)
	m.set_shader_parameter("turbulence", turbulence)
	return m

static func glow(col: Color, energy := 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(col.r, col.g, col.b, col.a)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	return m

## A tapered tube through a list of points; used for tendrils, roots and beams.
static func tube(parent: Node3D, pts: Array, r0: float, r1: float, mat: Material) -> Array:
	var out: Array = []
	var n := pts.size()
	for i in n - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var t := float(i) / float(max(1, n - 2))
		var r := lerpf(r0, r1, t)
		var m := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = r
		cm.bottom_radius = r * 1.12
		cm.height = maxf(0.04, a.distance_to(b))
		cm.radial_segments = 8
		cm.rings = 1
		m.mesh = cm
		m.material_override = mat
		parent.add_child(m)
		# aim the cylinder's own Y axis along the segment; look_at degenerates on
		# a near-vertical segment, which is exactly what a tendril is
		var dir := (b - a)
		if dir.length() > 0.001:
			var q := Quaternion(Vector3.UP, dir.normalized())
			m.transform = Transform3D(Basis(q), (a + b) * 0.5)
		else:
			m.position = (a + b) * 0.5
		out.append(m)
	return out

## A ring lying on the ground at `at`, for impact marks.
static func ground_ring(parent: Node3D, at: Vector3, inner: float, outer: float, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = inner
	tm.outer_radius = outer
	tm.rings = 32
	tm.ring_segments = 8
	m.mesh = tm
	m.material_override = mat
	m.position = at + Vector3(0, 0.05, 0)
	parent.add_child(m)
	return m
