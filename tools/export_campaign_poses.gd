extends SceneTree
## CPU-skins the ASYLUM_PATIENT dormant SEATED / FLOOR poses into OBJ files (zombie-local space, rig_root x/z offset
## removed) so Blender can cloth-simulate sheets over the real body (tools/build_campaign_props.py <pose_dir> ...).
## Also records each surface's textures.
##
##   godot --headless --path . --script tools/export_campaign_poses.gd -- <pose_dir>

var out_dir := ""


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("usage: --script tools/export_campaign_poses.gd -- <pose_dir>")
		quit(1)
		return
	out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var holder := Node3D.new()
	root.add_child(holder)
	var dummy := Node3D.new()
	holder.add_child(dummy)
	var meta := {}
	for pose in ["SEATED", "FLOOR"]:
		var z := ZombieAI.new()
		z.variant = ZombieAI.Variant.ASYLUM_PATIENT
		holder.add_child(z)
		await process_frame
		z.anim_phase = 0.0
		var ok: bool = z.enter_dormant(pose)
		await process_frame
		await process_frame
		print("pose ", pose, " ok=", ok, " rig_pos=", z.rig_root.position, " rig_rot=", z.rig_root.rotation)
		meta[pose] = _dump(z, pose)
		var bones := {}
		var inv := z.global_transform.affine_inverse()
		for n in ["head_bone", "neck_bone", "hips_bone", "spine2_bone", "l_foot_bone", "r_foot_bone", "l_hand_bone",
				"r_hand_bone", "l_leg_bone", "r_leg_bone", "l_arm_bone", "r_arm_bone", "l_forearm_bone", "r_forearm_bone"]:
			var b: int = z.get(n)
			var p: Vector3 = inv * z._bone_w(b)
			bones[n] = [p.x, p.y, p.z]
		meta[pose]["bones"] = bones
		meta[pose]["rig_pos"] = [z.rig_root.position.x, z.rig_root.position.y, z.rig_root.position.z]
		z.queue_free()
		await process_frame
	var f := FileAccess.open(out_dir + "/meta.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(meta, "\t"))
	f.close()
	quit()


func _tex_of(mat: Material) -> Dictionary:
	var d := {}
	if mat == null:
		return d
	if mat is ShaderMaterial:
		var sm := mat as ShaderMaterial
		d["shader"] = sm.shader.resource_path if sm.shader else ""
		for u in sm.shader.get_shader_uniform_list():
			var v = sm.get_shader_parameter(u["name"])
			if v is Texture2D:
				d[u["name"]] = (v as Texture2D).resource_path
			elif v is Color:
				d[u["name"]] = [v.r, v.g, v.b]
	elif mat is BaseMaterial3D:
		var bm := mat as BaseMaterial3D
		if bm.albedo_texture:
			d["albedo"] = bm.albedo_texture.resource_path
		d["color"] = [bm.albedo_color.r, bm.albedo_color.g, bm.albedo_color.b]
	d["name"] = mat.resource_name
	return d


func _dump(z: ZombieAI, pose: String) -> Dictionary:
	var inv := Transform3D(Basis.IDENTITY, Vector3(z.rig_root.position.x, 0.0, z.rig_root.position.z)).affine_inverse() \
			* z.global_transform.affine_inverse()
	var skel: Skeleton3D = z.skeleton
	var lines := PackedStringArray()
	var surfaces: Array = []
	var dom := PackedStringArray()
	var v_off := 1
	var tris_total := 0
	for node in z.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var skin: Skin = mi.skin
		var mats: Array = []
		if skin != null:
			for i in skin.get_bind_count():
				var bi := skin.get_bind_bone(i)
				if bi < 0:
					bi = skel.find_bone(skin.get_bind_name(i))
				mats.append(skel.global_transform * skel.get_bone_global_pose(bi) * skin.get_bind_pose(i))
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			if verts.is_empty():
				continue
			var uvs: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
			var bones = a[Mesh.ARRAY_BONES]
			var weights = a[Mesh.ARRAY_WEIGHTS]
			var index: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			if index.is_empty():
				for i in verts.size():
					index.append(i)
			var per := 0
			if bones != null and skin != null:
				per = int(bones.size() / verts.size())
			var sname := "%s_%d" % [str(mi.name), s]
			lines.append("o " + sname)
			for i in verts.size():
				var p: Vector3
				if per > 0:
					p = Vector3.ZERO
					var tw := 0.0
					for k in per:
						var w: float = weights[i * per + k]
						if w <= 0.0:
							continue
						p += (mats[bones[i * per + k]] as Transform3D) * verts[i] * w
						tw += w
					p /= maxf(tw, 0.0001)
				else:
					p = mi.global_transform * verts[i]
				p = inv * p
				var bw := 0.0
				var bn := "-"
				for k in per:
					if float(weights[i * per + k]) > bw:
						bw = weights[i * per + k]
						var bi2 := skin.get_bind_bone(bones[i * per + k])
						bn = skel.get_bone_name(bi2) if bi2 >= 0 else str(skin.get_bind_name(bones[i * per + k]))
				dom.append(bn)
				lines.append("v %.5f %.5f %.5f" % [p.x, p.y, p.z])
			for i in verts.size():
				var uv := uvs[i] if uvs.size() == verts.size() else Vector2.ZERO
				lines.append("vt %.5f %.5f" % [uv.x, 1.0 - uv.y])
			for t in range(0, index.size(), 3):
				var i0 := index[t] + v_off
				var i1 := index[t + 1] + v_off
				var i2 := index[t + 2] + v_off
				# Godot front faces are clockwise; OBJ wants counter-clockwise
				lines.append("f %d/%d %d/%d %d/%d" % [i0, i0, i2, i2, i1, i1])
			v_off += verts.size()
			tris_total += index.size() / 3
			surfaces.append({"name": sname, "tris": index.size() / 3, "material": _tex_of(mi.get_active_material(s))})
	var f := FileAccess.open(out_dir + "/patient_%s.obj" % pose.to_lower(), FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	var g := FileAccess.open(out_dir + "/patient_%s_bones.txt" % pose.to_lower(), FileAccess.WRITE)
	g.store_string("
".join(dom))
	g.close()
	print("pose ", pose, " surfaces=", surfaces.size(), " tris=", tris_total)
	return {"surfaces": surfaces, "tris": tris_total}
