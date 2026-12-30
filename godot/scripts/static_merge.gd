extends RefCounted
# Merge static decoration into one mesh per material, once a world is built.
# A mid-range phone starts to struggle past a few hundred draw calls, and the
# worlds are made of hundreds of small boxes and cylinders. Everything that
# never moves is baked into a single mesh per material here; anything that is
# animated (shards, ash, pages, motes) is marked with meta "anim" and left alone.
#
# The vertices are transformed by hand into one array instead of using
# SurfaceTool.append_from: the props come from different primitive types, and
# mixing their formats that way produced stretched sheets across the screen.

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
		# billboards need their own instance to keep facing the camera,
		# transparent sheets have to sort, and vertex-coloured meshes carry
		# their shading in the vertices, which this path does not rebuild
		if sm.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED:
			continue
		if sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		if sm.vertex_color_use_as_albedo:
			continue
		if not _has_normals(mi.mesh):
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
		var verts := PackedVector3Array()
		var norms := PackedVector3Array()
		var idx := PackedInt32Array()
		for item in list:
			var mi: MeshInstance3D = item
			var xf: Transform3D = inv * mi.global_transform
			var nb: Basis = xf.basis.inverse().transposed()
			for s in mi.mesh.get_surface_count():
				var arrays: Array = mi.mesh.surface_get_arrays(s)
				if arrays.size() <= Mesh.ARRAY_NORMAL:
					continue
				var v = arrays[Mesh.ARRAY_VERTEX]
				var nn = arrays[Mesh.ARRAY_NORMAL]
				if v == null or nn == null:
					continue
				var base := verts.size()
				for k in v.size():
					verts.append(xf * (v[k] as Vector3))
					norms.append((nb * (nn[k] as Vector3)).normalized())
				var ii = arrays[Mesh.ARRAY_INDEX]
				if ii == null or (ii as PackedInt32Array).is_empty():
					for k in v.size():
						idx.append(base + k)
				else:
					for k in (ii as PackedInt32Array):
						idx.append(base + k)
		if verts.is_empty():
			continue
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = norms
		arr[Mesh.ARRAY_INDEX] = idx
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var out := MeshInstance3D.new()
		out.name = "merged_%d" % merged
		out.mesh = am
		out.material_override = (list[0] as MeshInstance3D).material_override
		root.add_child(out)
		for item in list:
			var mi: MeshInstance3D = item
			if mi.get_parent() != null:
				mi.get_parent().remove_child(mi)
			mi.queue_free()
		merged += 1
	return merged


static func _has_normals(mesh: Mesh) -> bool:
	for s in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(s)
		if arrays.size() <= Mesh.ARRAY_NORMAL or arrays[Mesh.ARRAY_NORMAL] == null:
			return false
	return true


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
	return "%s|%s|%s|%s|%s|%s" % [
		m.albedo_color.to_html(false), str(m.roughness), str(m.metallic),
		str(m.shading_mode), str(m.cull_mode), e,
	]
