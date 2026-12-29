extends RefCounted
# Merge static decoration into one mesh per material, once a world is built.
# A mid-range phone starts to struggle past a few hundred draw calls, and the
# worlds are made of hundreds of small boxes and cylinders. Everything that
# never moves is baked into a single mesh per material here; anything that is
# animated (shards, ash, pages, motes) is marked with meta "anim" and left alone.

static func merge(root: Node3D) -> int:
	var groups := {}
	for n in _collect(root):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var mat := mi.material_override
		if not (mat is StandardMaterial3D):
			continue
		var sm := mat as StandardMaterial3D
		# billboards need their own instance to keep facing the camera, and
		# transparent sheets have to stay separate so they still sort
		if sm.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED:
			continue
		if sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		var sig := _sig(sm)
		if not groups.has(sig):
			groups[sig] = []
		(groups[sig] as Array).append(mi)

	var merged := 0
	var inv: Transform3D = root.global_transform.affine_inverse()
	for sig in groups.keys():
		var list: Array = groups[sig]
		if list.size() < 2:
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rep: MeshInstance3D = list[0]
		for item in list:
			var mi: MeshInstance3D = item
			var xf: Transform3D = inv * mi.global_transform
			for s in mi.mesh.get_surface_count():
				st.append_from(mi.mesh, s, xf)
		var out := MeshInstance3D.new()
		out.name = "merged_%d" % merged
		out.mesh = st.commit()
		out.material_override = rep.material_override
		root.add_child(out)
		for item in list:
			var mi: MeshInstance3D = item
			if mi.get_parent() != null:
				mi.get_parent().remove_child(mi)
			mi.queue_free()
		merged += 1
	return merged


static func _collect(root: Node3D) -> Array:
	var out: Array = []
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			if c.has_meta("anim"):
				continue
			if c is MeshInstance3D:
				var mi := c as MeshInstance3D
				# skinned meshes belong to a skeleton and cannot be baked
				if mi.skeleton == NodePath():
					out.append(mi)
			stack.append(c)
	return out


static func _sig(m: StandardMaterial3D) -> String:
	var e := ""
	if m.emission_enabled:
		e = "%s|%s" % [m.emission.to_html(false), str(m.emission_energy_multiplier)]
	return "%s|%s|%s|%s|%s|%s|%s" % [
		m.albedo_color.to_html(false), str(m.roughness), str(m.metallic),
		str(m.shading_mode), str(m.cull_mode), str(m.vertex_color_use_as_albedo), e,
	]
