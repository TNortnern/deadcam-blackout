extends MeshInstance3D
class_name CampaignShroud
## A burial sheet over a posed body: a cloth-simulated linen drape (tools/build_campaign_props.py) with the bare feet
## (and for a seated body one slack hand) showing under the hem, all one surface, so a covered figure is one draw and
## looks the same whether it is a corpse or a sleeper. Its blend shape "slid" is the same sheet thrown aside in a heap,
## for when the body under it gets up; a body that has moved on leaves only the heap.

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

var covered := true
var pose := "SEATED"
var style := ""
var _zip: MeshInstance3D = null
var _slid := 0.0
## This sheet's own copy once a blade has stained it
var _own_arrays: Array = []

static var _sources: Dictionary = {} # path -> {arrays, blend, mode, material}
static var _meshes: Dictionary = {} # "covered_P" | "bare_P" | "heap_P" -> ArrayMesh
static var _materials: Array = []
static var _bag_material: StandardMaterial3D = null
static var _zip_material: StandardMaterial3D = null


static func release() -> void:
	_sources.clear()
	_meshes.clear()
	_materials.clear()
	_bag_material = null
	_zip_material = null


## The sheet for a body already holding its dormant pose. The caller adds it to the tree and places it with
## `fit_to`.
static func drape(z: ZombieAI, seed_key: int, sheet_style := "") -> CampaignShroud:
	return make(str(z.dormant_pose), seed_key, sheet_style)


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
		var src := _source(MODELS["FLOOR"])["material"] as StandardMaterial3D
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
	for i in verts.size():
		if uv[i].y <= LIMB_V:
			body = AABB(verts[i], Vector3.ZERO) if first else body.expand(verts[i])
			first = false
	var along := 0 if body.size.x >= body.size.z else 2
	var across := 2 - along
	const BINS := 28
	var ridge: Array[Vector3] = []
	for b in BINS:
		var lo := body.position[along] + body.size[along] * (0.09 + 0.82 * float(b) / float(BINS))
		var hi := lo + body.size[along] * 0.82 / float(BINS)
		var centre := 0.0
		var n := 0
		for i in verts.size():
			if uv[i].y <= LIMB_V and verts[i][along] >= lo and verts[i][along] < hi:
				centre += verts[i][across]
				n += 1
		if n == 0:
			continue
		centre /= float(n)
		var top := -INF
		for i in verts.size():
			if uv[i].y <= LIMB_V and verts[i][along] >= lo and verts[i][along] < hi and absf(verts[i][across] - centre) < 0.07:
				top = maxf(top, verts[i].y)
		if top == -INF:
			continue
		var p := Vector3.ZERO
		p[along] = (lo + hi) * 0.5
		p[across] = centre
		p.y = top + 0.006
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
	global_transform = z.global_transform * Transform3D(Basis.IDENTITY, off)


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
		var blend: Array = am.surface_get_blend_shape_arrays(0) if am.get_blend_shape_count() > 0 else []
		_sources[path] = {"mesh": am, "arrays": am.surface_get_arrays(0), "blend": blend, "mode": am.blend_shape_mode,
				"material": am.surface_get_material(0)}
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
	var kept := PackedInt32Array()
	for t in range(0, index.size(), 3):
		if (uv[index[t]].y + uv[index[t + 1]].y + uv[index[t + 2]].y) / 3.0 <= LIMB_V:
			kept.append_array(index.slice(t, t + 3))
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
	set_process(false)


## The body under it is getting up: the sheet slides off into a heap.
func slide_off() -> void:
	if not covered:
		return
	covered = false
	if _zip != null:
		_zip.visible = false
	_slid = 0.0
	var src := _source(MODELS[pose])
	if _own_arrays.is_empty():
		mesh = _bare_mesh(pose)
	else:
		mesh = _commit(_without_limbs(_own_arrays), src["blend"], src["mode"])
	set_blend_shape_value(0, 0.0)
	set_process(true)


## Jumps to a state (restore / reset).
func set_covered(v: bool) -> void:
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


func _process(delta: float) -> void:
	_slid = move_toward(_slid, 1.0, delta / SLIDE_TIME)
	set_blend_shape_value(0, smoothstep(0.0, 1.0, _slid))
	if _slid >= 1.0:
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
	for i in verts.size():
		if uv[i].y > LIMB_V:
			continue
		var d := Vector2(verts[i].x - local.x, verts[i].z - local.z).length() + rng.randf_range(-0.025, 0.025)
		var k := 1.0 - smoothstep(0.06, 0.17, d)
		if k > 0.0:
			cols[i] = cols[i].lerp(Color(0.30, 0.025, 0.015), k * 0.94)
	arrays[Mesh.ARRAY_COLOR] = cols
	_own_arrays = arrays
	# a bag never shows the limbs baked into the linen drape
	mesh = _commit(_without_limbs(arrays) if style == BAG else arrays, src["blend"], src["mode"])
