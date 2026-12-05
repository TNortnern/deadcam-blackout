extends DestructibleProp
class_name CampaignGlassCase
## The glazed door of a locked cabinet (fire-hose, key, medical): shatter it (any damage; GameManager.on_prop_broken
## carries the 14 m glass noise) or swing it open quietly with the key. The pane faces local +Z; the cabinet body around
## it is the chapter's. Items behind it stay locked until it is broken or opened.
## Fracture comes in two stages. A first round (or a light blow) stars the pane: a spiderweb of cracks around a crushed
## impact, a few flakes dropping off it and the leaf shuddering on its hinges. The next blow, and any blast, charge, heavy
## swing or the elbow, bursts it: shards leave the whole face along the blow (most into the cabinet, some back off the
## struck face), the big panes slide out of the frame last and jagged teeth stay in the rebate.

const GLASS_THICK := 0.006
const FRAME := 0.032
const VIB_TIME := 0.45 # seconds the leaf shudders after the pane is starred

var case_id := ""
var opened := false
var _pivot: Node3D = null
var _hinge := -1.0
var _open_tween: Tween = null
var _leaf: Node3D = null
var _inner := Vector2.ZERO
var _cracked := false
var _crack_mi: MeshInstance3D = null
var _vib_t := 0.0
var _vib_amp := 0.0
var _vib_rest := 0.0
static var _crack_mat: StandardMaterial3D = null


func _init() -> void:
	prop_type = "glass"
	set_meta(&"nav_skip", true)
	set_meta(&"see_through", true) # the director's sight and noise rays pass the pane


## `size` is the whole door (frame included); `hinge` -1 hangs it on the left edge, +1 on the right.
func build_door(size: Vector2, hinge: float, frame_mat: Material) -> void:
	_hinge = -1.0 if hinge < 0.0 else 1.0
	_pivot = Node3D.new()
	_pivot.name = "Hinge"
	_pivot.position = Vector3(_hinge * size.x * 0.5, 0.0, 0.0)
	add_child(_pivot)
	var leaf := Node3D.new()
	leaf.name = "Leaf"
	leaf.position = Vector3(-_hinge * size.x * 0.5, 0.0, 0.0)
	_pivot.add_child(leaf)
	_leaf = leaf

	var glass := StandardMaterial3D.new()
	glass.resource_name = "CaseGlass"
	# Clear glass is all reflection and transmission: a pale albedo under the weapon light (energy ~29 at arm's length)
	# lit the pane into an opaque milky sheet that hid whatever was in the cabinet. A dark tint keeps a faint dusty veil.
	glass.albedo_color = Color(0.09, 0.10, 0.105, 0.18)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.04
	glass.metallic_specular = 0.85
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED

	var inner := Vector2(size.x - 2.0 * FRAME, size.y - 2.0 * FRAME)
	_inner = inner
	var pane := _box_mesh(leaf, Vector3.ZERO, Vector3(inner.x, inner.y, GLASS_THICK), glass)
	pane.name = "Pane"
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual = pane
	# painted steel frame with mitred corners, two knuckle hinges and a pull
	for side: float in [-1.0, 1.0]:
		_box_mesh(leaf, Vector3(side * (size.x - FRAME) * 0.5, 0.0, 0.0), Vector3(FRAME, size.y, 0.022), frame_mat)
		_box_mesh(leaf, Vector3(0.0, side * (size.y - FRAME) * 0.5, 0.0), Vector3(size.x - 2.0 * FRAME, FRAME, 0.022), frame_mat)
		_cylinder_mesh(leaf, Vector3(_hinge * (size.x * 0.5 - 0.006), side * size.y * 0.3, 0.012), 0.009, 0.07, frame_mat)
	_cylinder_mesh(leaf, Vector3(-_hinge * (size.x * 0.5 - FRAME * 0.5), 0.0, 0.026), 0.012, 0.05, frame_mat)

	# what is left in the frame once the glass is gone: thick broken teeth catch more light than the clear pane did
	var teeth := glass.duplicate() as StandardMaterial3D
	teeth.resource_name = "CaseGlassTeeth"
	teeth.albedo_color = Color(0.22, 0.25, 0.26, 0.42) # visible edges, not paper-white cut-outs
	var shards := MeshInstance3D.new()
	shards.name = "Shards"
	shards.mesh = _shard_ring(inner, hash(case_id))
	shards.material_override = teeth
	shards.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shards.visible = false
	leaf.add_child(shards)
	reveal_on_break = [shards]

	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(size.x, size.y, 0.024)
	cs.shape = sh
	add_child(cs)
	fx_center = Vector3(0.0, 0.0, 0.03)


## Unlocked: swings out on its hinge without a sound worth waking for.
func open_quietly(instant := false) -> void:
	if is_broken or opened:
		return
	opened = true
	collision_layer = 0
	_stop_vibration()
	var angle := _hinge * 1.85
	if instant:
		_pivot.rotation.y = angle
		return
	_open_tween = create_tween()
	_open_tween.tween_property(_pivot, "rotation:y", angle, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Restores a broken pane without sound or debris (checkpoint restore).
func set_broken_quietly() -> void:
	if is_broken:
		return
	_clear_cracks()
	_stop_vibration()
	is_broken = true
	hp = 0.0
	collision_layer = 0
	if visual != null:
		visual.visible = false
	for n in reveal_on_break:
		n.visible = true


## The first light blow stars the pane instead of bursting it; the next blow, or anything heavy, bursts it.
func take_prop_damage(dmg: float, hit_pos: Vector3, hit_dir: Vector3, kind: String = "bullet") -> void:
	if is_broken or dmg <= 0.0:
		return
	if not _cracked and _leaf != null and not opened and ((kind == "bullet" and dmg < 80.0) or (kind == "melee" and dmg < 45.0)):
		_crack(hit_pos, hit_dir)
		return
	super.take_prop_damage(maxf(dmg, hp + 1.0), hit_pos, hit_dir, kind)


func _crack(hit_pos: Vector3, hit_dir: Vector3) -> void:
	_cracked = true
	var half := _inner * 0.5
	var lp := _leaf.to_local(hit_pos)
	var c2 := Vector2(clampf(lp.x, -half.x * 0.85, half.x * 0.85), clampf(lp.y, -half.y * 0.85, half.y * 0.85))
	if _crack_mat == null:
		# the clear pane's feature set (alpha, no culling): cracks never link another shader
		_crack_mat = StandardMaterial3D.new()
		_crack_mat.resource_name = "CaseGlassCracks"
		_crack_mat.albedo_color = Color(0.78, 0.84, 0.86, 0.62)
		_crack_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_crack_mat.roughness = 0.2
		_crack_mat.metallic_specular = 0.95
		_crack_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_crack_mat.render_priority = 1
	_clear_cracks()
	_crack_mi = MeshInstance3D.new()
	_crack_mi.name = "Cracks"
	_crack_mi.mesh = _crack_mesh(c2, half, hash(case_id) + int(c2.x * 1000.0) * 31 + int(c2.y * 1000.0))
	_crack_mi.material_override = _crack_mat
	_crack_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_crack_mi.position = Vector3(0.0, 0.0, GLASS_THICK * 0.5 + 0.0007)
	_leaf.add_child(_crack_mi)
	var c := _leaf.to_global(Vector3(c2.x, c2.y, 0.0))
	_play_at(_sfx_glass, c, randf_range(1.9, 2.15), -13.0)
	var vfx := VFXManager.instance
	if vfx:
		vfx.spawn_tinted_mist(c, (-hit_dir + Vector3.UP * 0.3).normalized(), Color(0.85, 0.88, 0.9, 0.22), 0.25)
	# flakes off the crushed star
	var d := hit_dir.normalized() if hit_dir.length_squared() > 0.0001 else -global_basis.z
	var pieces: Array = []
	for i in range(3 if OS.has_feature("web") else 7):
		var v := d * randf_range(0.2, 0.9) + Vector3(randf_range(-0.4, 0.4), randf_range(-0.2, 0.5), randf_range(-0.4, 0.4))
		if i % 3 == 2:
			v = -d * randf_range(0.3, 0.8) + Vector3(0.0, randf_range(0.0, 0.4), 0.0)
		var s := randf_range(0.25, 0.55)
		pieces.append(_piece(v, Vector3(s, 1.0, s), randf_range(0.5, 1.0), Vector3.ZERO, 0.0024, 0.08, 800.0))
	_launch_burst(c, _shard_mesh, _pane_shard_mat, pieces, 1.1, true, d)
	# the leaf shudders on its knuckle hinges
	if _pivot != null and not opened:
		if _vib_t <= 0.0:
			_vib_rest = _pivot.rotation.y
		_vib_t = VIB_TIME
		var side := (_leaf.global_basis.inverse() * d).z
		_vib_amp = 0.011 * (1.0 if side <= 0.0 else -1.0)
		_pivot.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		set_process(true)


func _tick_extra(delta: float) -> bool:
	if _vib_t <= 0.0 or _pivot == null:
		return false
	_vib_t = maxf(0.0, _vib_t - delta)
	var f := _vib_t / VIB_TIME
	var el := VIB_TIME - _vib_t
	_pivot.rotation.y = _vib_rest + _vib_amp * f * f * (0.65 * sin(el * TAU * 9.0) + 0.35 * sin(el * TAU * 23.0 + 1.1))
	if _vib_t <= 0.0:
		_stop_vibration()
		return false
	return true


func _stop_vibration() -> void:
	if _vib_t > 0.0 and _pivot != null:
		_pivot.rotation.y = _vib_rest
	_vib_t = 0.0
	if _pivot != null:
		_pivot.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT


func _clear_cracks() -> void:
	if _crack_mi != null and is_instance_valid(_crack_mi):
		_crack_mi.queue_free()
	_crack_mi = null


func _break_bottle(dir: Vector3, kind: String) -> void:
	# (the case's own shatter: shards leave the whole pane face, not a point)
	_clear_cracks()
	if _vib_t > 0.0:
		_stop_vibration()
	var pane_c := visual.global_position if visual != null and is_instance_valid(visual) else center_global()
	if visual != null:
		visual.visible = false
	for n in reveal_on_break:
		if is_instance_valid(n):
			n.visible = true
	_play_at(_sfx_glass, pane_c, randf_range(0.98, 1.1), 0.0)
	_play_at(_sfx_glass, pane_c, randf_range(1.5, 1.7), -10.0) # the tinkle tail as the last pieces fall
	var web := OS.has_feature("web")
	var lb := _leaf.global_basis.orthonormalized() if _leaf != null else global_basis.orthonormalized()
	var area := _inner * 0.96
	var n := clampi(int(area.x * area.y * (14.0 if web else 46.0)), 8 if web else 22, 18 if web else 56)
	_glass_spray(pane_c, dir, kind, n, 3 if web else 7, area, lb)
	var vfx := VFXManager.instance
	if vfx:
		vfx.spawn_tinted_mist(pane_c, (dir + Vector3.UP * 0.4).normalized(), Color(0.85, 0.88, 0.9, 0.3), 0.45)
	# the cabinet's contents catch the light the moment the glass is gone
	_spark_flash(pane_c - lb.z * 0.12, 1.3, 0.22, Color(1.0, 0.94, 0.84))


func reset_prop() -> void:
	if _open_tween != null and _open_tween.is_valid():
		_open_tween.kill()
	_clear_cracks()
	_stop_vibration()
	_cracked = false
	opened = false
	if _pivot != null:
		_pivot.rotation.y = 0.0
	super.reset_prop()


static func _box_mesh(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _cylinder_mesh(parent: Node3D, pos: Vector3, radius: float, height: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 10
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


## Jagged teeth of glass still held in the rebate, around all four edges: mostly short nubs, now and then a long
## dagger, some with a second point, each a thick sliver sitting a hair off the pane plane.
static func _shard_ring(size: Vector2, seed_key: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_key
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := size.x * 0.5
	var hh := size.y * 0.5
	var th := GLASS_THICK * 0.5
	var edges := [[Vector2(-hw, -hh), Vector2(hw, -hh), Vector2(0, 1)], [Vector2(hw, -hh), Vector2(hw, hh), Vector2(-1, 0)],
			[Vector2(hw, hh), Vector2(-hw, hh), Vector2(0, -1)], [Vector2(-hw, hh), Vector2(-hw, -hh), Vector2(1, 0)]]
	for e: Array in edges:
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		var inward: Vector2 = e[2]
		var u := 0.0
		while u < 1.0:
			var w := rng.randf_range(0.06, 0.18)
			var p0 := a.lerp(b, u)
			var p1 := a.lerp(b, minf(1.0, u + w))
			var reach := rng.randf_range(0.012, 0.05) if rng.randf() < 0.75 else rng.randf_range(0.06, 0.12)
			var tip := a.lerp(b, clampf(u + w * rng.randf(), 0.0, 1.0)) + inward * reach
			var poly: Array[Vector2] = [p0, p1, tip]
			if rng.randf() < 0.4:
				var tip2 := a.lerp(b, clampf(u + w * rng.randf_range(0.6, 1.0), 0.0, 1.0)) + inward * reach * rng.randf_range(0.35, 0.7)
				poly = [p0, p1, tip2, tip]
			_tooth(st, poly, th, rng.randf_range(-0.6, 0.6) * th)
			u += w * rng.randf_range(0.9, 1.4)
	return st.commit()


static func _tooth(st: SurfaceTool, poly: Array[Vector2], th: float, off: float) -> void:
	var ctr := Vector2.ZERO
	for p in poly:
		ctr += p
	ctr /= float(poly.size())
	for i in range(poly.size()):
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var af := Vector3(a.x, a.y, th + off)
		var bf := Vector3(b.x, b.y, th + off)
		var ab := Vector3(a.x, a.y, -th + off)
		var bb := Vector3(b.x, b.y, -th + off)
		DestructibleProp._tri_out(st, af, bf, Vector3(ctr.x, ctr.y, th + off), Vector3.BACK)
		DestructibleProp._tri_out(st, ab, bb, Vector3(ctr.x, ctr.y, -th + off), Vector3.FORWARD)
		var side_out := Vector3((a.x + b.x) * 0.5 - ctr.x, (a.y + b.y) * 0.5 - ctr.y, 0.0)
		DestructibleProp._tri_out(st, af, ab, bb, side_out)
		DestructibleProp._tri_out(st, af, bb, bf, side_out)


## A starred pane: 7-10 wandering radial cracks from the impact (clipped by the frame), bowed spiderweb rings linking
## neighbouring rays, and a crushed star of tiny flakes at the centre. Flat in the leaf's XY plane.
static func _crack_mesh(c: Vector2, half: Vector2, seed_key: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_key
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var span := maxf(half.x, half.y) * 2.0
	var rays := rng.randi_range(7, 10)
	var paths: Array[PackedVector2Array] = []
	var a0 := rng.randf() * TAU
	for r in range(rays):
		var ang := a0 + TAU * float(r) / float(rays) + rng.randf_range(-0.22, 0.22)
		var length := span * rng.randf_range(0.28, 0.85)
		var pts := PackedVector2Array([c])
		var p := c
		var segs := rng.randi_range(4, 7)
		for s in range(segs):
			ang += rng.randf_range(-0.32, 0.32)
			var q := p + Vector2(cos(ang), sin(ang)) * length / float(segs) * rng.randf_range(0.7, 1.3)
			var out := absf(q.x) > half.x or absf(q.y) > half.y
			q = Vector2(clampf(q.x, -half.x, half.x), clampf(q.y, -half.y, half.y))
			pts.append(q)
			p = q
			if out:
				break
		paths.append(pts)
		_ribbon(st, pts, 0.0032, 0.0011)
	for ring: float in [0.03, 0.07, 0.13, 0.21]:
		var rr := ring * span / 0.7
		for r in range(rays):
			if rng.randf() > 0.78:
				continue
			var pa := _at_dist(paths[r], rr * rng.randf_range(0.85, 1.15))
			var pb := _at_dist(paths[(r + 1) % rays], rr * rng.randf_range(0.85, 1.15))
			if pa == Vector2.INF or pb == Vector2.INF:
				continue
			var mid := (pa + pb) * 0.5
			mid += (mid - c).normalized() * rr * rng.randf_range(-0.12, 0.05) # the rings bow a little toward the star
			_ribbon(st, PackedVector2Array([pa, mid, pb]), 0.0022, 0.0018)
	for k in range(12):
		var ang2 := rng.randf() * TAU
		var p0 := c + Vector2(cos(ang2), sin(ang2)) * rng.randf_range(0.002, 0.016)
		var p1 := p0 + Vector2(cos(ang2 + 1.9), sin(ang2 + 1.9)) * rng.randf_range(0.003, 0.008)
		var p2 := p0 + Vector2(cos(ang2 - 1.7), sin(ang2 - 1.7)) * rng.randf_range(0.003, 0.008)
		DestructibleProp._tri_out(st, Vector3(p0.x, p0.y, 0.0), Vector3(p1.x, p1.y, 0.0), Vector3(p2.x, p2.y, 0.0), Vector3.BACK)
	return st.commit()


## A tapered ribbon along a polyline (crack line), flat in XY.
static func _ribbon(st: SurfaceTool, pts: PackedVector2Array, w0: float, w1: float) -> void:
	var n := pts.size()
	if n < 2:
		return
	for i in range(n - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var d := b - a
		if d.length_squared() < 1e-10:
			continue
		var perp := Vector2(-d.y, d.x).normalized()
		var wa := lerpf(w0, w1, float(i) / float(n - 1)) * 0.5
		var wb := lerpf(w0, w1, float(i + 1) / float(n - 1)) * 0.5
		var a0 := a + perp * wa
		var a1 := a - perp * wa
		var b0 := b + perp * wb
		var b1 := b - perp * wb
		DestructibleProp._tri_out(st, Vector3(a0.x, a0.y, 0.0), Vector3(a1.x, a1.y, 0.0), Vector3(b1.x, b1.y, 0.0), Vector3.BACK)
		DestructibleProp._tri_out(st, Vector3(a0.x, a0.y, 0.0), Vector3(b1.x, b1.y, 0.0), Vector3(b0.x, b0.y, 0.0), Vector3.BACK)


## The point `d` metres along a polyline from its start, or Vector2.INF when it is shorter.
static func _at_dist(pts: PackedVector2Array, d: float) -> Vector2:
	var left := d
	for i in range(pts.size() - 1):
		var seg := pts[i].distance_to(pts[i + 1])
		if seg >= left and seg > 0.0:
			return pts[i].lerp(pts[i + 1], left / seg)
		left -= seg
	return Vector2.INF
