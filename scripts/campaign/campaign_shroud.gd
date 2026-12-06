extends MeshInstance3D
class_name CampaignShroud
## A burial sheet over a posed body: a cloth-simulated linen drape (tools/build_campaign_props.py) with the bare feet
## (and for a seated body one slack hand) showing under the hem, all one surface, so a covered figure is one draw and
## looks the same whether it is a corpse or a sleeper. Its blend shape "slid" is the same sheet thrown aside in a heap,
## for when the body under it gets up; a body that has moved on leaves only the heap.
##
## A sheet laid over a body with `drape` is never quite still. Over a live sleeper, near enough to hear it, the drape
## breathes; when the weapon light lands on it or boots come close, the body under it flinches (a quick slip of the
## linen toward where it will be thrown, and a shiver), sooner and more often the longer it is roused: the tell before
## the director wakes it. Over the dead, the linen now and then settles a few millimetres on its own, or after a shot
## close by, so a still sheet is never quite trusted. A blade through it ends in a last convulsion. When the body gets
## up the sheet is shoved up from behind, flung off and lands in its heap with a soft flop. All of it is this node's
## transform and the drape's own "slid" shape (no extra mesh data, no new material), so an upgraded GLB keeps working.

const SLIDE_TIME := 0.85
const MODELS := {
	"SEATED": "res://assets/models/prop_campaign_shroud_seated.glb",
	"FLOOR": "res://assets/models/prop_campaign_shroud_floor.glb",
}
const HEAP_MODEL := "res://assets/models/prop_campaign_shroud_heap.glb"
## Where the thrown sheet lands (x, z from the body), as the build script posed the "slid" shape
const HEAP_AT := {"SEATED": Vector2(0.05, 0.62), "FLOOR": Vector2(0.62, 1.15)}
## UV.y beyond this is the part of the atlas that holds the feet and hands baked into a covered sheet
const LIMB_V := 0.8125
## Old grave linen, dark enough that the weapon light's hot spot at arm's length still shows the folds. The three
## washes differ in hue, not in brightness, so no covered figure stands out from the next.
const TINTS := [Color(0.46, 0.43, 0.37), Color(0.43, 0.43, 0.41), Color(0.49, 0.415, 0.33)]

## "body_bag": a zipped mortuary bag over a lying body (FLOOR drape without the limbs, dark clinical polymer)
const BAG := "body_bag"

## ---- life under the sheet (CampaignDirector's wake rules: 2.2 m, a 22 degree beam held 1.2 s, sprinting boots) ----
const BREATH_RANGE := 7.5 # a sleeper's sheet breathes inside this distance from the player
const STIR_NEAR := 2.2 # fully roused here (where the director wakes it)
const STIR_FAR := 4.8 # walking boots start to rouse it from here; a creep barely does
const TWITCH_RANGE := 6.5
const BEAM_RANGE := 14.0
const BEAM_HALF_ANGLE_DEG := 22.0
const BEAM_DWELL := 1.2
const SETTLE_RANGE := 8.5
const SETTLE_CAP := 0.016 # the most a dead body's sheet ever slips (share of its throw: about a centimetre)
const SETTLE_GAP_MS := 9000 # never two unprompted settles closer together than this, anywhere
## Breath: the drape's height swells this share at the top of an in-breath (floor drapes are low, so more)
const BREATH_Y := {"SEATED": 0.0075, "FLOOR": 0.018}
const BREATH_XZ := 0.0028
## A flinch slips the linen this share of the way to its heap at full strength (the floor sheet travels further)
const FLINCH_SLIP := {"SEATED": 0.017, "FLOOR": 0.011}
## The fling: pushed up from behind about the edge it is thrown over, peak tilt in radians
const FLING_TILT := {"SEATED": 0.105, "FLOOR": 0.085}
const FLING_END := 1.2 # in units of SLIDE_TIME: the landing flop runs past the slide itself

var covered := true
var pose := "SEATED"
var style := ""
var _zip: MeshInstance3D = null
var _slid := 0.0
## This sheet's own copy once a blade has stained it
var _own_arrays: Array = []

# life
var _body: WeakRef = null
var _life: Life = null
var _rest_xf := Transform3D.IDENTITY
var _posed := false
var _sense_t := 0.0
var _armed := false
var _corpse := false
var _dist := 99.0
var _seen := false
var _crouched := false
var _beam := false
var _beam_dwell := 0.0
var _agit := 0.0
var _spike := 0.0
var _breath_ph := 0.0
var _breath_amp := 0.0
var _breath_kick := 0.0
var _twitch_t := 8.0
var _settle_t := 30.0
var _settle_due := -1.0
var _settled := 0.0
var _settle_from := 0.0
var _settle_to := 0.0
var _settle_u := -1.0
var _settle_dur := 0.8
var _sag := 0.0
var _micro := 0.0
var _micro_peak := 0.0
var _micro_u := -1.0
var _shake := 0.0
var _shake_t := 0.0
var _shake_hz := 9.0
var _shake_decay := 9.0
var _jolt := 0.0
var _spasms: Array = [] # [seconds from now, strength]
var _blend_set := -1.0
var _hooked := false
var _rng := RandomNumberGenerator.new()
# the fling (the sheet's own _process: CampaignWorld leaves a processing sheet visible)
var _fling_from := 0.0
var _fling_pivot := Vector3.ZERO
var _fling_axis := Vector3.RIGHT
var _fling_landed := false

static var _sources: Dictionary = {} # path -> {arrays, blend, mode, material}
static var _meshes: Dictionary = {} # "covered_P" | "bare_P" | "heap_P" -> ArrayMesh
static var _materials: Array = []
static var _bag_material: StandardMaterial3D = null
static var _zip_material: StandardMaterial3D = null
static var _last_settle_ms := -100000
static var _sfx_rustle: AudioStream = null


## Runs the sheet's life from its own node, so the sheet itself only processes while it is thrown (the world's
## doorway culling reads a processing sheet as mid-slide).
class Life extends Node:
	var sheet: CampaignShroud = null

	func _process(delta: float) -> void:
		if sheet != null:
			sheet._life_process(delta)


static func release() -> void:
	_sources.clear()
	_meshes.clear()
	_materials.clear()
	_bag_material = null
	_zip_material = null
	_sfx_rustle = null


## The sheet for a body already holding its dormant pose. The caller adds it to the tree and places it with
## `fit_to`.
static func drape(z: ZombieAI, seed_key: int, sheet_style := "") -> CampaignShroud:
	var s := make(str(z.dormant_pose), seed_key, sheet_style)
	s._body = weakref(z)
	s._rng.seed = seed_key
	s._twitch_t = s._rng.randf_range(4.0, 12.0)
	s._settle_t = s._rng.randf_range(14.0, 40.0)
	s._breath_ph = s._rng.randf()
	s._sense_t = s._rng.randf_range(0.0, 0.2)
	var life := Life.new()
	life.name = "Life"
	life.sheet = s
	s.add_child(life)
	s._life = life
	return s


static func make(body_pose: String, seed_key: int, sheet_style := "") -> CampaignShroud:
	var s := CampaignShroud.new()
	s.name = "Shroud"
	s.pose = body_pose if MODELS.has(body_pose) else "SEATED"
	if sheet_style == BAG and s.pose != "FLOOR":
		push_warning("A body bag only fits a body lying on the floor (pose %s); using linen" % body_pose)
		sheet_style = ""
	s.style = sheet_style
	if s.style == BAG:
		s.mesh = _bare_mesh(s.pose)
		s.material_override = bag_material()
		s._add_zip()
	else:
		s.mesh = _covered_mesh(s.pose)
		s.material_override = material(posmod(seed_key, TINTS.size()))
	s.set_meta("no_batch", true)
	return s


## Black-green mortuary polymer: the drape's folds (and its normal map) under a slick, thin coat.
static func bag_material() -> StandardMaterial3D:
	if _bag_material == null:
		var src := _source(MODELS["SEATED"])["material"] as StandardMaterial3D
		var m := src.duplicate() as StandardMaterial3D
		m.resource_name = "MortuaryPolymer"
		m.albedo_texture = null
		m.albedo_color = Color(0.052, 0.062, 0.064)
		m.vertex_color_use_as_albedo = true
		m.roughness_texture = null
		m.roughness = 0.34
		m.metallic_texture = null
		m.metallic = 0.0
		m.metallic_specular = 0.46
		m.normal_scale = 0.55
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.set_meta(&"surface", "flesh")
		_bag_material = m
	return _bag_material


## The zip down the top of the bag: a toothed tape laid on the drape's own ridge, with its pull at the head end.
func _add_zip() -> void:
	if _zip_material == null:
		_zip_material = StandardMaterial3D.new()
		_zip_material.resource_name = "BagZip"
		_zip_material.albedo_color = Color(0.16, 0.16, 0.155)
		_zip_material.metallic = 0.75
		_zip_material.roughness = 0.42
		_zip_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh_key := "zip_" + pose
	if not _meshes.has(mesh_key):
		_meshes[mesh_key] = _zip_mesh(pose)
	if _meshes[mesh_key] == null:
		return
	_zip = MeshInstance3D.new()
	_zip.name = "Zip"
	_zip.mesh = _meshes[mesh_key]
	_zip.material_override = _zip_material
	_zip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_zip)


static func _zip_mesh(p_pose: String) -> ArrayMesh:
	var arrays: Array = _source(MODELS[p_pose])["arrays"]
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var body := AABB()
	var first := true
	var cloth_idx := PackedInt32Array()
	cloth_idx.resize(verts.size())
	var cn := 0
	for i in verts.size():
		if uv[i].y <= LIMB_V:
			cloth_idx[cn] = i
			cn += 1
			body = AABB(verts[i], Vector3.ZERO) if first else body.expand(verts[i])
			first = false
	cloth_idx.resize(cn)
	var along := 0 if body.size.x >= body.size.z else 2
	var across := 2 - along
	const BINS := 28
	var span_start := body.position[along] + body.size[along] * 0.09
	var span_len := maxf(body.size[along] * 0.82, 0.0001)
	var inv_step := float(BINS) / span_len
	var bin_sum := PackedFloat32Array()
	bin_sum.resize(BINS)
	bin_sum.fill(0.0)
	var bin_cnt := PackedInt32Array()
	bin_cnt.resize(BINS)
	bin_cnt.fill(0)
	var vert_bin := PackedInt32Array()
	vert_bin.resize(cn)
	for k in cn:
		var v := verts[cloth_idx[k]]
		var bi := int(floor((v[along] - span_start) * inv_step))
		vert_bin[k] = bi
		if bi >= 0 and bi < BINS:
			bin_sum[bi] += v[across]
			bin_cnt[bi] += 1
	var bin_centre := PackedFloat32Array()
	bin_centre.resize(BINS)
	var bin_top := PackedFloat32Array()
	bin_top.resize(BINS)
	bin_top.fill(-INF)
	for b in BINS:
		bin_centre[b] = bin_sum[b] / float(bin_cnt[b]) if bin_cnt[b] > 0 else 0.0
	for k in cn:
		var bi := vert_bin[k]
		if bi >= 0 and bi < BINS and bin_cnt[bi] > 0:
			var v := verts[cloth_idx[k]]
			if absf(v[across] - bin_centre[bi]) < 0.07 and v.y > bin_top[bi]:
				bin_top[bi] = v.y
	var ridge: Array[Vector3] = []
	var step_len := span_len / float(BINS)
	for b in BINS:
		if bin_cnt[b] == 0 or bin_top[b] == -INF:
			continue
		var p := Vector3.ZERO
		p[along] = span_start + (float(b) + 0.5) * step_len
		p[across] = bin_centre[b]
		p.y = bin_top[b] + 0.006
		ridge.append(p)
	if ridge.size() < 3:
		return null
	# Smooth, never below the cloth: each point takes the highest of its neighbourhood, then the mean of those
	var lifted: Array[Vector3] = ridge.duplicate()
	for k in ridge.size():
		var y := ridge[k].y
		for j in range(maxi(0, k - 1), mini(ridge.size(), k + 2)):
			y = maxf(y, ridge[j].y)
		lifted[k].y = y
	var path: Array[Vector3] = lifted.duplicate()
	for k in range(1, lifted.size() - 1):
		path[k] = (lifted[k - 1] + lifted[k] * 2.0 + lifted[k + 1]) / 4.0
		path[k].y = maxf(path[k].y, ridge[k].y)
	var side := Vector3.ZERO
	side[across] = 1.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for k in path.size() - 1:
		var a := path[k]
		var b := path[k + 1]
		# the tape, then a row of teeth across it
		for strip: Array in [[0.011, 0.0], [0.0035, 0.0025]]:
			var w: float = strip[0]
			var lift := Vector3(0.0, float(strip[1]), 0.0)
			for v: Vector3 in [a - side * w, b - side * w, b + side * w, a - side * w, b + side * w, a + side * w]:
				st.add_vertex(v + lift)
		for t in 3:
			var c := a.lerp(b, (float(t) + 0.5) / 3.0) + Vector3(0.0, 0.0045, 0.0)
			var d := (b - a).normalized() * 0.004
			for v: Vector3 in [c - side * 0.007 - d, c - side * 0.007 + d, c + side * 0.007 + d, c - side * 0.007 - d,
					c + side * 0.007 + d, c + side * 0.007 - d]:
				st.add_vertex(v)
	var head := path[path.size() - 1]
	var tip := (head - path[path.size() - 2]).normalized()
	for v: Vector3 in [head - side * 0.009, head + side * 0.009, head + tip * 0.045 + side * 0.006, head - side * 0.009,
			head + tip * 0.045 + side * 0.006, head + tip * 0.045 - side * 0.006]:
		st.add_vertex(v + Vector3(0.0, 0.004, 0.0))
	return st.commit()


## Lays the sheet over `z`: the drape was simulated on the posed body before it slid back against its wall.
func fit_to(z: ZombieAI) -> void:
	var off := Vector3(z.rig_root.position.x, 0.0, z.rig_root.position.z)
	_posed = false
	global_transform = z.global_transform * Transform3D(Basis.IDENTITY, off)
	_rest_xf = transform


static func material(variant: int) -> StandardMaterial3D:
	if _materials.is_empty():
		var src := _source(MODELS["SEATED"])["material"] as StandardMaterial3D
		for tint: Color in TINTS:
			var m := src.duplicate() as StandardMaterial3D
			m.resource_name = "BurialLinen"
			m.albedo_color = tint
			m.vertex_color_use_as_albedo = true
			m.metallic = 0.0
			m.metallic_specular = 0.08
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			m.set_meta(&"surface", "flesh")
			_materials.append(m)
	return _materials[variant] as StandardMaterial3D


static func _source(path: String) -> Dictionary:
	if not _sources.has(path):
		var scene := (load(path) as PackedScene).instantiate()
		var mi := scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var am := mi.mesh as ArrayMesh
		var src_mat := am.surface_get_material(0)
		TextureDedup.dedup_material(src_mat)
		var blend: Array = am.surface_get_blend_shape_arrays(0) if am.get_blend_shape_count() > 0 else []
		# Share the single canonical linen material across FLOOR / HEAP / SEATED (drops 2x duplicate 1024px maps!)
		var keep_mat: Material = src_mat if path == MODELS["SEATED"] else null
		if path != MODELS["SEATED"] and src_mat != null:
			am.surface_set_material(0, null)
		_sources[path] = {"mesh": am if path != HEAP_MODEL else null, "arrays": am.surface_get_arrays(0), "blend": blend, "mode": am.blend_shape_mode,
				"material": keep_mat}
		scene.free()
	return _sources[path]


static func _covered_mesh(p: String) -> ArrayMesh:
	var key := "covered_" + p
	if not _meshes.has(key):
		_meshes[key] = _source(MODELS[p])["mesh"]
	return _meshes[key]


## The same sheet without the limbs: the moment it starts to slide, the real body underneath shows its own.
static func _bare_mesh(p: String) -> ArrayMesh:
	var key := "bare_" + p
	if not _meshes.has(key):
		var src := _source(MODELS[p])
		_meshes[key] = _commit(_without_limbs(src["arrays"]), src["blend"], src["mode"])
	return _meshes[key]


## The thrown sheet on its own, already moved to where this pose throws it.
static func _heap_mesh(p: String) -> ArrayMesh:
	var key := "heap_" + p
	if not _meshes.has(key):
		var arrays: Array = (_source(HEAP_MODEL)["arrays"] as Array).duplicate()
		var at: Vector2 = HEAP_AT[p]
		var verts: PackedVector3Array = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
		for i in verts.size():
			verts[i] += Vector3(at.x, 0.0, at.y)
		arrays[Mesh.ARRAY_VERTEX] = verts
		_meshes[key] = _commit(arrays, [], Mesh.BLEND_SHAPE_MODE_NORMALIZED)
	return _meshes[key]


static func _without_limbs(arrays: Array) -> Array:
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var n := index.size()
	var kept := PackedInt32Array()
	kept.resize(n)
	var w := 0
	var lim3 := LIMB_V * 3.0
	for t in range(0, n, 3):
		var i0 := index[t]
		var i1 := index[t + 1]
		var i2 := index[t + 2]
		if uv[i0].y + uv[i1].y + uv[i2].y <= lim3:
			kept[w] = i0
			kept[w + 1] = i1
			kept[w + 2] = i2
			w += 3
	kept.resize(w)
	var out := arrays.duplicate()
	out[Mesh.ARRAY_INDEX] = kept
	return out


static func _commit(arrays: Array, blend: Array, mode: int) -> ArrayMesh:
	var am := ArrayMesh.new()
	if not blend.is_empty():
		am.add_blend_shape("slid")
		am.blend_shape_mode = mode as Mesh.BlendShapeMode
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, blend)
	return am


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	# breath, flinches and the fling move this node from _process
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	set_process(false)


func _has_slid() -> bool:
	return mesh != null and mesh.get_blend_shape_count() > 0


## The body under it is getting up: the sheet is shoved up from behind and flung off into a heap.
func slide_off() -> void:
	if not covered:
		return
	covered = false
	_stop_life()
	if _zip != null:
		_zip.visible = false
	_slid = 0.0
	_fling_from = clampf(_settled, 0.0, 0.1) if style != BAG else 0.0
	_settled = 0.0
	var src := _source(MODELS[pose])
	if _own_arrays.is_empty():
		mesh = _bare_mesh(pose)
	else:
		mesh = _commit(_without_limbs(_own_arrays), src["blend"], src["mode"])
	_blend_set = -1.0
	if _has_slid():
		set_blend_shape_value(0, _fling_from)
	# thrown over the edge nearest its heap: that edge is the hinge, everything behind it lifts
	var at: Vector2 = HEAP_AT[pose]
	var d := Vector3(at.x, 0.0, at.y).normalized()
	var box := get_aabb()
	var ext := absf(box.size.x * d.x) + absf(box.size.z * d.z)
	var c := box.get_center()
	_fling_pivot = Vector3(c.x, 0.0, c.z) + d * ext * 0.5
	_fling_axis = Vector3.UP.cross(d).normalized()
	_fling_landed = false
	_pose_begin()
	if is_inside_tree():
		_rustle(global_transform * c, randf_range(0.66, 0.74), -7.0, 0.55)
	set_process(true)


## Jumps to a state (restore / reset).
func set_covered(v: bool) -> void:
	_stop_life()
	_pose_end()
	_settled = 0.0
	covered = v
	_slid = 0.0 if v else 1.0
	set_process(false)
	if _zip != null:
		_zip.visible = v
	if v:
		mesh = _bare_mesh(pose) if style == BAG else _covered_mesh(pose)
	else:
		mesh = _heap_mesh(pose)
	_own_arrays = []
	_blend_set = -1.0
	if v and _has_slid():
		# a mesh swap keeps the old weight: the covered drape starts flat
		set_blend_shape_value(0, 0.0)
		_blend_set = 0.0


func _process(delta: float) -> void:
	_slid = move_toward(_slid, FLING_END, delta / SLIDE_TIME)
	var u := _slid
	# the push: a short shove up from behind, then the throw itself eases out into the heap
	var b := 0.0
	if u < 0.2:
		b = 0.15 * smoothstep(0.0, 0.2, u)
	else:
		b = 0.15 + 0.85 * (1.0 - pow(1.0 - clampf((u - 0.2) / 0.8, 0.0, 1.0), 3.0))
	if _has_slid():
		set_blend_shape_value(0, lerpf(_fling_from, 1.0, b))
	var tilt: float = float(FLING_TILT[pose]) * sin(PI * pow(clampf(u / 0.62, 0.0, 1.0), 0.7))
	var xf := Transform3D.IDENTITY
	if tilt > 0.0:
		var r := Basis(_fling_axis, tilt)
		xf = Transform3D(r, _fling_pivot - r * _fling_pivot)
	# the heap lands: a soft flop as the air goes out of the cloth
	if u > 0.86:
		if not _fling_landed:
			_fling_landed = true
			var at: Vector2 = HEAP_AT[pose]
			_rustle(global_transform * Vector3(at.x, 0.05, at.y), randf_range(0.5, 0.56), -15.0, 0.4)
		var at2: Vector2 = HEAP_AT[pose]
		var hp := Vector3(at2.x, 0.0, at2.y)
		var k := sin(PI * clampf((u - 0.86) / (FLING_END - 0.86), 0.0, 1.0))
		var s := Basis.from_scale(Vector3(1.0 + 0.03 * k, 1.0 - 0.09 * k, 1.0 + 0.03 * k))
		xf = xf * Transform3D(s, hp - s * hp)
	transform = _rest_xf * xf
	if _slid >= FLING_END:
		if _has_slid():
			set_blend_shape_value(0, 1.0)
		_pose_end()
		set_process(false)


## A dark bloom soaking through the linen above `world_point` (a blade went in there).
func stain(world_point: Vector3) -> void:
	if not covered:
		return
	var src := _source(MODELS[pose])
	var local := global_transform.affine_inverse() * world_point
	var arrays: Array = (src["arrays"] if _own_arrays.is_empty() else _own_arrays).duplicate()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var cols: PackedColorArray = (arrays[Mesh.ARRAY_COLOR] as PackedColorArray).duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(world_point)
	var lx := local.x
	var lz := local.z
	for i in verts.size():
		if uv[i].y > LIMB_V:
			continue
		var vx := verts[i].x - lx
		if vx > 0.21 or vx < -0.21:
			continue
		var vz := verts[i].z - lz
		if vz > 0.21 or vz < -0.21:
			continue
		var d := sqrt(vx * vx + vz * vz) + rng.randf_range(-0.025, 0.025)
		var k := 1.0 - smoothstep(0.06, 0.17, d)
		if k > 0.0:
			cols[i] = cols[i].lerp(Color(0.30, 0.025, 0.015), k * 0.94)
	arrays[Mesh.ARRAY_COLOR] = cols
	_own_arrays = arrays
	# a bag never shows the limbs baked into the linen drape
	mesh = _commit(_without_limbs(arrays) if style == BAG else arrays, src["blend"], src["mode"])
	_blend_set = -1.0
	_apply_blend()
	# a live body taken down under the sheet (not a checkpoint restore of one): the blade, then the last spasms
	var z: CampaignZombie = null
	if _body != null:
		z = _body.get_ref() as CampaignZombie
	if z != null and z.taken_down and not z.is_corpse and not DestructibleProp.is_capture_frozen():
		_armed = false
		_breath_amp = 0.0
		_spasms = [[0.0, 1.0], [0.42, 0.55], [0.95, 0.32], [1.6, -1.0]]


# ---------------------------------------------------------------------------------------------------------------------
# Life under the sheet
# ---------------------------------------------------------------------------------------------------------------------

func _pose_begin() -> void:
	if not _posed:
		_rest_xf = transform
		_posed = true


func _pose_end() -> void:
	if _posed:
		transform = _rest_xf
		_posed = false


func _stop_life() -> void:
	_micro = 0.0
	_micro_u = -1.0
	_settle_u = -1.0
	_settle_due = -1.0
	_shake = 0.0
	_jolt = 0.0
	_sag = 0.0
	_breath_amp = 0.0
	_breath_kick = 0.0
	_agit = 0.0
	_spike = 0.0
	_beam = false
	_beam_dwell = 0.0
	_spasms.clear()
	_armed = false
	_corpse = false


func _apply_blend() -> void:
	if style == BAG or not covered or not _has_slid():
		return
	var v := clampf(_settled + _micro, 0.0, 0.08)
	if absf(v - _blend_set) > 0.00015:
		_blend_set = v
		set_blend_shape_value(0, v)


## 5 Hz: who is under the sheet, where the player is, and whether the weapon light is on it.
func _sense() -> void:
	var z: ZombieAI = null
	if _body != null:
		z = _body.get_ref() as ZombieAI
	_armed = covered and z != null and not z.dead and z.is_dormant() and not z.is_waking()
	_corpse = covered and not _armed and (z == null or z.dead)
	var p := DestructibleProp._player_node()
	if p == null or not is_visible_in_tree() or not covered:
		_dist = 99.0
		_beam = false
		_seen = false
		return
	if not _hooked and p.has_signal(&"noise_emitted"):
		_hooked = true
		if not p.is_connected(&"noise_emitted", _on_noise):
			p.connect(&"noise_emitted", _on_noise)
	var c := global_transform * get_aabb().get_center()
	_dist = Vector2(p.global_position.x - c.x, p.global_position.z - c.z).length()
	_sense_t = 0.2 if _dist < 14.0 else 0.6
	_crouched = bool(p.get(&"is_crouching"))
	var cam := p.get(&"camera") as Node3D
	_seen = false
	if cam != null:
		var to := c - cam.global_position
		_seen = to.length() > 0.1 and (-cam.global_transform.basis.z).dot(to.normalized()) > 0.68
	var was := _beam
	_beam = _armed and _dist < BEAM_RANGE and _in_beam(p, cam, c + Vector3(0.0, 0.08, 0.0))
	if _beam and not was:
		# it flinches from the light a beat after it lands
		_twitch_t = minf(_twitch_t, _rng.randf_range(0.22, 0.42))


func _in_beam(p: Node3D, cam: Node3D, point: Vector3) -> bool:
	if not bool(p.get(&"flashlight_on")):
		return false
	var lamp := p.get(&"flashlight") as Node3D
	if lamp == null:
		lamp = cam
	if lamp == null:
		return false
	var to := point - lamp.global_position
	var d := to.length()
	if d > BEAM_RANGE or d < 0.05:
		return false
	if (-lamp.global_transform.basis.z).normalized().dot(to / d) < cos(deg_to_rad(BEAM_HALF_ANGLE_DEG)):
		return false
	var world := get_world_3d()
	if world == null or world.direct_space_state == null:
		return false
	var space := world.direct_space_state
	var from := cam.global_position if cam != null else lamp.global_position
	var q := PhysicsRayQueryParameters3D.create(from, point, 1)
	var skip: Array[RID] = []
	if p is CollisionObject3D:
		skip.append((p as CollisionObject3D).get_rid())
	for attempt in 4:
		q.exclude = skip
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return true
		var col: Object = hit.get("collider")
		if col == null or not col.has_meta(&"see_through"):
			return false
		skip.append(hit["rid"])
	return false


func _on_noise(pos: Vector3, _radius: float, kind: String) -> void:
	if not covered or is_processing() or not is_inside_tree():
		return
	var d := (global_transform * get_aabb().get_center()).distance_to(pos)
	if kind == "sprint":
		if _armed and d < 8.0:
			_spike = maxf(_spike, 0.3 + 0.6 * (1.0 - d / 8.0))
			_twitch_t = minf(_twitch_t, _rng.randf_range(0.12, 0.3))
		return
	var reach := 0.0
	match kind:
		"explosion":
			reach = 10.0
		"gunshot", "shock", "melee_metal", "prop_break", "glass", "door", "slam":
			reach = 6.0
		"gunshot_suppressed", "melee_wall", "takedown":
			reach = 3.0
	if reach <= 0.0 or d > reach:
		return
	if _armed:
		_spike = maxf(_spike, 0.55)
		_twitch_t = minf(_twitch_t, _rng.randf_range(0.1, 0.25))
	elif _corpse and _settle_u < 0.0 and _settle_due < 0.0:
		# the air the shot moved, or the floor it shook: the linen gives a little
		_settle_due = _rng.randf_range(0.15, 0.55)


func _life_process(delta: float) -> void:
	if is_processing():
		return # mid-fling: the fling owns the sheet
	if not is_visible_in_tree() and not _posed and _spasms.is_empty() and _micro_u < 0.0 and _settle_u < 0.0:
		_sense_t -= delta
		if _sense_t > 0.0:
			return
		_sense_t = 0.6
		_sense()
		return
	_sense_t -= delta
	if _sense_t <= 0.0:
		_sense_t = 0.2
		_sense()
	var dt := minf(delta, 0.05)
	var frozen := DestructibleProp.is_capture_frozen()
	if frozen or not covered:
		if _posed or _micro != 0.0:
			_micro = 0.0
			_micro_u = -1.0
			_shake = 0.0
			_jolt = 0.0
			_breath_amp = 0.0
			_pose_end()
			_apply_blend()
		return
	# how roused the sleeper is: boots closing in (a creep barely counts), the beam held on it, a sprint heard
	if _armed:
		var target := 0.0
		if _dist < STIR_FAR:
			target = (1.0 - smoothstep(STIR_NEAR, STIR_FAR, _dist)) * (0.3 if _crouched else 1.0)
		if _beam:
			_beam_dwell += dt
			target = maxf(target, 0.5 + 0.5 * clampf(_beam_dwell / BEAM_DWELL, 0.0, 1.0))
		else:
			_beam_dwell = maxf(0.0, _beam_dwell - dt * 2.0)
		target = maxf(target, _spike)
		_agit = move_toward(_agit, target, dt * (2.2 if target > _agit else 0.35))
		_twitch_t -= dt
		if _twitch_t <= 0.0:
			if _dist < TWITCH_RANGE:
				_twitch(lerpf(0.35, 1.0, _agit))
			_twitch_t = lerpf(_rng.randf_range(10.0, 24.0), _rng.randf_range(0.8, 2.0), _agit)
	else:
		_agit = move_toward(_agit, 0.0, dt)
		_beam_dwell = 0.0
	_spike = maxf(0.0, _spike - dt * 0.5)
	# the dead: a rare settle somewhere the player can just catch it, or one a shot close by shook loose
	if _corpse and _settle_u < 0.0:
		if _settle_due >= 0.0:
			_settle_due -= dt
			if _settle_due < 0.0 and Time.get_ticks_msec() - _last_settle_ms > 1500:
				_settle_start(0.8)
				_last_settle_ms = Time.get_ticks_msec()
		elif _dist < SETTLE_RANGE and _dist > 1.5 and _seen:
			_settle_t -= dt
			if _settle_t <= 0.0:
				_settle_t = _rng.randf_range(22.0, 50.0)
				if Time.get_ticks_msec() - _last_settle_ms >= SETTLE_GAP_MS:
					_settle_start(1.0)
					_last_settle_ms = Time.get_ticks_msec()
	# a stabbed body's last spasms
	if not _spasms.is_empty():
		for e: Array in _spasms:
			e[0] = float(e[0]) - dt
		while not _spasms.is_empty() and float(_spasms[0][0]) <= 0.0:
			var s := float(_spasms[0][1])
			_spasms.pop_front()
			if s > 0.0:
				_twitch(s, true)
			elif style != BAG and _settled < SETTLE_CAP * 1.6:
				_settle_from = _settled
				_settle_to = _settled + 0.008
				_settle_dur = 1.1
				_settle_u = 0.0
	_animate(dt)


## One involuntary flinch of the body under the sheet, `s` 0..1.
func _twitch(s: float, spasm := false) -> void:
	_micro_peak = float(FLINCH_SLIP[pose]) * s * _rng.randf_range(0.8, 1.15) * (1.4 if spasm else 1.0)
	if style == BAG:
		_micro_peak = 0.0 # the zip lies on the bag's ridge: a bag only shivers, it never deforms out from under it
	_micro_u = 0.0
	_shake = deg_to_rad(_rng.randf_range(0.35, 0.6) * s * (1.6 if spasm else 1.0)) * (1.0 if _rng.randf() < 0.5 else -1.0)
	_shake_t = 0.0
	_shake_hz = _rng.randf_range(8.0, 11.5)
	_shake_decay = _rng.randf_range(7.5, 10.0)
	_jolt = 0.003 * s * (1.5 if spasm else 1.0)
	if not spasm and _rng.randf() < 0.45:
		_breath_kick = 0.6 * s # the breath catches
		_breath_ph = 0.08
	if s > 0.55 and _dist < 5.0:
		_rustle(global_transform * get_aabb().get_center(), _rng.randf_range(0.82, 0.98), -27.0 + 7.0 * s, 0.32)


func _settle_start(strength: float) -> void:
	if style == BAG:
		# the polymer creases a little and springs back
		_sag = 1.0
		_shake = deg_to_rad(0.16 * strength) * (1.0 if _rng.randf() < 0.5 else -1.0)
		_shake_t = 0.0
		_shake_hz = 5.5
		_shake_decay = 5.0
		_settle_from = 0.0
		_settle_to = 0.0
		_settle_dur = 1.3
		_settle_u = 0.0
		return
	if _settled >= SETTLE_CAP:
		return
	_settle_from = _settled
	_settle_to = minf(SETTLE_CAP, _settled + _rng.randf_range(0.004, 0.008) * strength)
	_settle_dur = _rng.randf_range(0.55, 1.0)
	_settle_u = 0.0
	_shake = deg_to_rad(0.12 * strength) * (1.0 if _rng.randf() < 0.5 else -1.0)
	_shake_t = 0.0
	_shake_hz = 6.0
	_shake_decay = 6.0
	if _dist < 4.5:
		_rustle(global_transform * get_aabb().get_center(), _rng.randf_range(0.7, 0.8), -30.0, 0.4)


func _animate(dt: float) -> void:
	# breath: in over two fifths of the cycle, out over the next half, then a held pause (as the bodies breathe)
	var want := 1.0 if (_armed and _dist < BREATH_RANGE) else 0.0
	_breath_amp = move_toward(_breath_amp, want, dt * 0.6)
	var br := 0.0
	if _breath_amp > 0.0:
		_breath_ph = fposmod(_breath_ph + dt * lerpf(0.2, 0.42, _agit), 1.0)
		br = smoothstep(0.0, 0.40, _breath_ph) * (1.0 - smoothstep(0.42, 0.92, _breath_ph))
		br *= _breath_amp * (1.0 + 0.7 * _agit + _breath_kick)
	_breath_kick = maxf(0.0, _breath_kick - dt * 0.7)
	# a flinch slips the linen in 60 ms and lets it creep back
	if _micro_u >= 0.0:
		_micro_u += dt
		_micro = _micro_peak * smoothstep(0.0, 0.06, _micro_u) * exp(-maxf(0.0, _micro_u - 0.06) * 6.0)
		if _micro_u > 0.95:
			_micro = 0.0
			_micro_u = -1.0
	if _settle_u >= 0.0:
		_settle_u += dt / _settle_dur
		var k := smoothstep(0.0, 1.0, minf(_settle_u, 1.0))
		_settled = lerpf(_settle_from, _settle_to, k)
		if style == BAG:
			_sag = sin(PI * minf(_settle_u, 1.0))
		if _settle_u >= 1.0:
			_settle_u = -1.0
			_sag = 0.0
	var rot := 0.0
	var jolt := 0.0
	if _shake != 0.0:
		_shake_t += dt
		var env := exp(-_shake_t * _shake_decay)
		rot = _shake * env * sin(_shake_t * TAU * _shake_hz)
		jolt = _jolt * exp(-_shake_t * 22.0)
		if _shake_t * _shake_decay > 6.0:
			_shake = 0.0
			_jolt = 0.0
	if br > 0.0002 or absf(rot) > 0.00001 or jolt > 0.00005 or _sag > 0.0:
		_pose_begin()
		var c := get_aabb().get_center()
		var piv := Vector3(c.x, 0.0, c.z)
		# a shiver twists about the body's own upright, so nothing at floor level lifts off the floor
		var b := Basis(Vector3.UP, rot) if rot != 0.0 else Basis.IDENTITY
		var sy: float = 1.0 + float(BREATH_Y[pose]) * br - 0.004 * _sag
		var sxz := 1.0 + BREATH_XZ * br
		b = b * Basis.from_scale(Vector3(sxz, sy, sxz))
		transform = _rest_xf * Transform3D(b, piv - b * piv + Vector3(0.0, jolt, 0.0))
	else:
		_pose_end()
	_apply_blend()


func _rustle(at: Vector3, pitch: float, vol_db: float, dur: float) -> void:
	if not is_inside_tree():
		return
	if _sfx_rustle == null and ResourceLoader.exists("res://assets/audio/reload_cloth.wav"):
		_sfx_rustle = load("res://assets/audio/reload_cloth.wav") as AudioStream
	if _sfx_rustle == null:
		return
	var ap := AudioStreamPlayer3D.new()
	ap.stream = _sfx_rustle
	ap.unit_size = 3.5
	ap.max_distance = 14.0
	ap.volume_db = vol_db
	ap.pitch_scale = pitch
	ap.attenuation_filter_cutoff_hz = 6000.0
	add_child(ap)
	ap.global_position = at
	ap.play()
	var tw := ap.create_tween()
	tw.tween_interval(maxf(dur - 0.08, 0.0))
	tw.tween_property(ap, "volume_db", vol_db - 30.0, 0.08)
	tw.tween_callback(ap.queue_free)
