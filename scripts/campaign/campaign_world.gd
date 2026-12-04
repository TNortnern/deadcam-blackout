extends WorldBuilder
class_name CampaignWorld
## Story-campaign world. Builds ONE chapter at a time from its ChapterDef, with WorldBuilder's PBR
## material / prop / mesh helpers and without changing the Horde builder. It holds no chapter coordinates: rooms,
## portals, doors, items, navigation window and geometry all come from the chapter.
##
## Layout rules the chapters follow: floor at y = 0, source pieces <= BATCH_CELL metres (merged batches stay within
## BATCH_SPAN for the per-mesh light caps on WebGL2), one Node3D group per room for portal culling.

const BATCH_CELL := 4.0
## Largest horizontal extent of one merged batch (the mesh budget is 8 m)
const BATCH_SPAN := 7.8
## Loose unlit props up to this size are not drawn past SMALL_PROP_RANGE: in this darkness they are unreadable there,
## and views looking back down the whole chapter stay inside the draw budget
const SMALL_PROP_SIZE := 1.6
const SMALL_PROP_RANGE := 20.0
## Openings smaller than this on screen (the whole screen is 4) and farther than this are not looked through
const SLIVER_AREA := 0.03
const SLIVER_DISTANCE := 14.0

## Chapter id -> script, in play order. Both lists are read on demand: loading the chapter scripts while this one is
## still compiling would be a cycle.
static var CHAPTERS: Dictionary:
	get:
		return ChapterDef.registry()
## Prop GLBs the chapters load by formatted path. tools/list_unused_assets.gd reads this, so the web export keeps them.
static var CAMPAIGN_GLB_LIST: Array:
	get:
		return ChapterDef.all_glbs()

## Which chapter this world builds. The boot default follows the save, so only that chapter is ever built and warmed.
var chapter_id: String = CampaignCheckpoint.boot_chapter()
var chapter: ChapterDef = null
var rooms: Dictionary = {} # room id -> Node3D
var doors: Dictionary = {} # door id -> CampaignDoor
var items: Dictionary = {} # item id -> CampaignInteractable
## Data-driven devices (see ChapterDef): light fixtures, glass cabinet doors, holdout strobes, emergency beacons
var fixtures: Dictionary = {} # fixture id -> CampaignFixture
var light_groups: Dictionary = {} # group id -> spec
var cases: Dictionary = {} # glass_case item id -> CampaignGlassCase
var strobes: Dictionary = {} # holdout id -> [{light, mat}]
var beacons: CampaignBeacons = null
var cullables: Array[Dictionary] = [] # {node, room}: room "" follows the node's own position
var visible_set: Dictionary = {}
## Static meshes that can be skipped when no doorway lets the eye reach them: {mi, c, e, rooms, seen}
var _portal_items: Array[Dictionary] = []
var doorway_culling := true # off only for the harness that checks the culled picture against the whole one
# Web and Compatibility only: the shadow map's draws land in the same budget as the picture's, and Forward+ needs none of it
var trim_far_shadows := OS.has_feature("web") or RenderingServer.get_current_rendering_method() == "gl_compatibility"
var shadow_reach := 12.0 # past this, a shadow off a lamp worn beside the eye is a sliver behind its own caster
var _door_meshes: Array[Dictionary] = []
var _sheets: Array[Dictionary] = [] # {n, room, seen}: burial sheets, which change shape when their body gets up
var _portal_key := ""
var _portal_redo := 0 # calls for which the test is repeated after a group is shown or hidden
var _eye := Vector3.INF # the camera the culling last ran for, and the doorway pyramids from there
var _eye_paths: Dictionary = {}
var nav_loaded_from_disk: bool = false
var _room_specs: Array = []
var _portals: Array = []
## {node, rooms}: what two rooms share (their dividing walls, doors, anything reaching across) is culled apart from
## either one and drawn while any of its rooms is visible
var _shared: Array[Dictionary] = []


# ---- build -----------------------------------------------------------------------------------------------------------

func build_world() -> void:
	_begin_build()
	_load_campaign_assets()
	_setup_environment()
	for step: Array in chapter.build_steps(self):
		(step[1] as Callable).call()
	_finish_build()
	build_navigation()


func build_world_web_async(hud: BodycamHUD = null) -> void:
	var tree := get_tree()
	_begin_build()
	if hud: hud.set_loading_status(chapter.text("load_assets"), 0.08, 0, chapter.text("load_assets_detail"))
	await tree.process_frame
	_load_campaign_assets()
	_setup_environment()
	await tree.process_frame
	var steps := chapter.build_steps(self)
	for i in steps.size():
		var step: Array = steps[i]
		if hud: hud.set_loading_status(chapter.text("load_build"), 0.2 + 0.2 * float(i) / float(maxi(1, steps.size())), 1, str(step[0]))
		await tree.process_frame
		(step[1] as Callable).call()
	_finish_build()
	if hud: hud.set_loading_status(chapter.text("load_nav"), 0.44, 1, chapter.text("load_nav_detail"))
	await tree.process_frame
	build_navigation()
	await tree.process_frame


func _begin_build() -> void:
	_is_compat_cached = (RenderingServer.get_current_rendering_method() == "gl_compatibility")
	if _is_compat_cached:
		user_pom_level = 0.0
	chapter = ChapterDef.create(chapter_id)
	_room_specs = chapter.rooms()
	_portals = chapter.portals()
	for r: Dictionary in _room_specs:
		var g := Node3D.new()
		g.name = "Room_" + str(r["id"])
		add_child(g)
		rooms[str(r["id"])] = g
	# GameManager reads these on every world
	spawn_points = [(chapter.player_start()["pos"] as Vector3)]
	interactables = []
	evac_point = Vector3.ZERO


func _load_campaign_assets() -> void:
	for gname: String in chapter.glb_list():
		var gp := "res://assets/models/%s.glb" % gname
		if ResourceLoader.exists(gp):
			glbs[gname] = load(gp)
	_build_campaign_materials()


## The shared campaign set (the snow, foliage and parquet sets stay unloaded, which keeps video memory low).
func _build_campaign_materials() -> void:
	# Hewn limestone ashlar: the coursed relief of the vault brick under a smooth stone skin
	var ashlar := _make_weathered("brick_vault", Color(0.86, 0.82, 0.74), 0.27, 1.0, 2.5, 0.92, 0.50, 1.05, 0.46, 0.020, true)
	ashlar.set_shader_parameter("albedo_tex", load("res://assets/textures/plaster_smooth_albedo.jpg"))
	mats["ashlar"] = ashlar
	var vault := ashlar.duplicate() as ShaderMaterial
	vault.set_shader_parameter("use_mesh_uv", true)
	vault.set_shader_parameter("uv_scale", 0.40)
	vault.set_shader_parameter("detail_scale", 1.10)
	vault.set_shader_parameter("tint_color", Color(0.70, 0.66, 0.58))
	mats["ashlar_vault"] = vault
	_pom_materials.append(vault)
	mats["rough"] = _make_weathered("concrete_rubble", Color(0.50, 0.45, 0.37), 0.42, 1.0, 2.6, 0.92, 0.62, 0.9, 0.46, 0.0, false)
	mats["brick"] = _make_weathered("brick_vault", Color(0.66, 0.58, 0.52), 0.44, 1.02, 2.45, 0.80, 0.55, 1.15, 0.52, 0.022, true)
	mats["floor"] = _make_weathered("tunnel_rubble", Color(0.52, 0.50, 0.46), 0.52, 1.25, 2.50, 0.60, 0.34, 0.35, 0.72, 0.0, false)
	mats["slabfloor"] = _make_weathered("plaster_smooth", Color(0.42, 0.40, 0.36), 0.46, 1.1, 2.2, 0.80, 0.60, 0.20, 0.70, 0.0, false)
	mats["mud"] = _make_weathered("mud_rocks", Color(0.55, 0.52, 0.46), 0.46, 1.1, 2.2, 0.70, 0.40, 0.30, 0.80, 0.0, false)
	mats["metal"] = _make_pbr("metal_tactical", 0.48, 0.78, Color(0.42, 0.43, 0.44), Vector3(1.0, 1.0, 1.0), 1.25, false)
	mats["rust"] = _make_pbr("metal_tactical", 0.76, 0.52, Color(0.36, 0.25, 0.17), Vector3(1.6, 1.6, 1.6), 1.6, true)
	mats["iron"] = _make_pbr("metal_tactical", 0.60, 0.70, Color(0.22, 0.20, 0.18), Vector3(1.3, 1.3, 1.3), 1.7, true)
	mats["steel"] = _make_painted_steel()
	mats["wood"] = _make_pbr("timber_weathered", 0.86, 0.0, Color(0.56, 0.48, 0.38), Vector3(1.4, 1.4, 1.4), 1.5, true)
	# Door boards run upright; the beam timber set above has its grain lying flat
	var planks := StandardMaterial3D.new()
	planks.albedo_texture = load("res://assets/textures/cabin_plank_albedo.jpg")
	planks.albedo_color = Color(0.92, 0.84, 0.72)
	planks.roughness = 0.86
	planks.uv1_scale = Vector3(0.8, 0.8, 0.8)
	planks.uv1_triplanar = true
	planks.uv1_world_triplanar = true
	planks.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mats["planks"] = planks
	var brass := _make_pbr("metal_tactical", 0.34, 0.92, Color(0.78, 0.58, 0.24), Vector3(3.0, 3.0, 3.0), 0.8, false)
	mats["brass"] = brass
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.016, 0.021, 0.017, 0.80)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.roughness = 0.05
	water.metallic = 0.0
	water.metallic_specular = 0.55
	water.normal_enabled = true
	water.normal_texture = load("res://assets/textures/plaster_smooth_normal.jpg")
	water.normal_scale = 0.22
	water.uv1_scale = Vector3(0.7, 0.7, 0.7)
	water.uv1_triplanar = true
	water.uv1_world_triplanar = true
	mats["water"] = water
	for pair in [["ashlar", "stone"], ["ashlar_vault", "stone"], ["rough", "stone"], ["brick", "brick"], ["floor", "stone"],
			["slabfloor", "stone"], ["mud", "stone"], ["metal", "metal"], ["rust", "metal"], ["iron", "metal"], ["wood", "wood"], ["planks", "wood"], ["steel", "metal"],
			["brass", "metal"], ["water", "water"]]:
		(mats[pair[0]] as Material).set_meta(&"surface", pair[1])


## Chipped olive-drab paint over steel (tools/build_campaign_steel.py). Projected in object space, so a sliding door
## carries its paint with it.
func _make_painted_steel() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = "PaintedSteel"
	m.albedo_texture = load("res://assets/textures/campaign_steel_albedo.jpg")
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures/campaign_steel_normal.jpg")
	var orm := load("res://assets/textures/campaign_steel_orm.jpg") as Texture2D
	m.roughness_texture = orm
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic = 1.0
	m.metallic_texture = orm
	m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.uv1_triplanar = true
	m.uv1_triplanar_sharpness = 4.0
	m.uv1_scale = Vector3(0.72, 0.72, 0.72)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


## One draw per material: a prop's parts that share a surface material are welded into one mesh (scanned props come in
## up to ten pieces, each its own draw call). Anything under the parts, colliders included, stays where it was.
func compact(inst: Node3D) -> void:
	var meshes: Array = inst.find_children("*", "MeshInstance3D", true, false)
	if inst is MeshInstance3D:
		meshes.append(inst)
	var surfaces := 0
	var tools := {} # material -> {st, source}
	for n in meshes:
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.skin != null or mi.mesh.get_blend_shape_count() > 0:
			return
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s)
			if mat == null:
				return
			surfaces += 1
			tools[mat] = null
	if surfaces <= tools.size():
		return
	for mat: Material in tools:
		tools[mat] = {"st": SurfaceTool.new(), "source": null}
	for n2 in meshes:
		var part := n2 as MeshInstance3D
		var xf := Transform3D.IDENTITY
		var q: Node3D = part
		while q != inst:
			xf = q.transform * xf
			q = q.get_parent() as Node3D
		for s2 in part.mesh.get_surface_count():
			var entry: Dictionary = tools[part.get_active_material(s2)]
			(entry["st"] as SurfaceTool).append_from(part.mesh, s2, xf)
			if entry["source"] == null:
				entry["source"] = part
	for mat2: Material in tools:
		var src := tools[mat2]["source"] as MeshInstance3D
		var out := MeshInstance3D.new()
		out.name = "Welded"
		out.mesh = (tools[mat2]["st"] as SurfaceTool).commit()
		out.material_override = mat2
		out.cast_shadow = src.cast_shadow
		out.visibility_range_end = src.visibility_range_end
		out.visibility_range_end_margin = src.visibility_range_end_margin
		out.visibility_range_fade_mode = src.visibility_range_fade_mode
		inst.add_child(out)
	for n3 in meshes:
		var old := n3 as MeshInstance3D
		if old == inst:
			old.mesh = null
			continue
		for child in old.get_children():
			if child is Node3D:
				var local := old.transform * (child as Node3D).transform
				old.remove_child(child)
				child.owner = null
				old.get_parent().add_child(child)
				(child as Node3D).transform = local
		old.get_parent().remove_child(old)
		old.free()


## Pitch black underground, or moonlit snow sky when spec.outdoor is true.
func _setup_environment() -> void:
	super._setup_environment()
	var spec: Dictionary = chapter.environment()
	var env := world_env.environment
	var outdoor := bool(spec.get("outdoor", false))
	if outdoor:
		env.background_mode = Environment.BG_SKY
		env.ambient_light_sky_contribution = float(spec.get("sky_ambient", 0.35))
		env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY if not _is_compat_renderer() else Environment.REFLECTION_SOURCE_DISABLED
	else:
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.0, 0.0, 0.0)
		# The Sky resource stays assigned but unused (flat background, no reflections, no ambient share): dropping it leaks
		# its radiance textures at exit on the Compatibility renderer
		env.ambient_light_sky_contribution = 0.0
		env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.ambient_light_color = spec.get("ambient", Color(0.05, 0.055, 0.07))
	env.ambient_light_energy = _night_ambient_energy()
	if _is_compat_renderer():
		env.fog_light_color = spec.get("fog_color", Color(0.004, 0.005, 0.007))
		env.fog_density = float(spec.get("fog_density", 0.012))
	else:
		env.volumetric_fog_density = float(spec.get("volumetric_density", 0.016))
		env.volumetric_fog_length = float(spec.get("volumetric_length", 58.0 if outdoor else 22.0))
		if spec.has("volumetric_albedo"):
			env.volumetric_fog_albedo = spec["volumetric_albedo"]
	if outdoor:
		moon_light.visible = true
		moon_light.light_color = spec.get("moon_color", Color(0.58, 0.72, 0.96))
		moon_light.light_energy = float(spec.get("moon_energy_compat", 0.55)) if _is_compat_renderer() else float(spec.get("moon_energy_forward", 0.80))
		if spec.has("moon_rot"):
			moon_light.rotation_degrees = spec["moon_rot"]
	else:
		moon_light.visible = false
		moon_light.light_energy = 0.0
	lightning_light.visible = false


## Lazy snow PBR materials for surface chapters (kept unloaded in underground chapters).
func ensure_snow_materials() -> void:
	if not mats.has("snow"):
		var s := _make_weathered("snow_pure", Color(0.76, 0.82, 0.90), 0.24, 1.0, 2.4, 0.88, 0.50, 0.25, 0.65, 0.0, false)
		s.set_meta(&"surface", "snow")
		mats["snow"] = s
	if not mats.has("snow_mud"):
		var sm := _make_weathered("snow_mud", Color(0.62, 0.65, 0.70), 0.28, 1.0, 2.4, 0.84, 0.45, 0.35, 0.72, 0.0, false)
		sm.set_meta(&"surface", "snow")
		mats["snow_mud"] = sm


func _night_ambient_energy() -> float:
	var spec: Dictionary = chapter.environment() if chapter != null else {}
	return float(spec.get("ambient_compat", 0.09)) if _is_compat_renderer() else float(spec.get("ambient_forward", 0.03))


func _finish_build() -> void:
	var batched: Array = rooms.values()
	batched.append_array(_split_shared())
	for g: Node3D in batched:
		_merge_clustered(g)
		_limit_small_props(g)
	_build_light_groups()
	_build_beacons()
	_build_strobes()
	_apply_case_locks()
	_optimize_lights_recursive(self)
	apply_graphics_toggles()
	_collect_portal_items()


## Moves every piece that reaches into a second room into a group for that set of rooms (before batching, so no batch
## mixes shared and private stonework). Without this a boundary wall vanishes whenever its owner room is culled.
func _split_shared() -> Array:
	var groups := {} # "a_b" -> Node3D
	for key: String in rooms:
		for child in (rooms[key] as Node3D).get_children():
			if not child is Node3D or child is Light3D or child is CampaignInteractable:
				continue
			var box := _visual_bounds(child as Node3D)
			if not box.has_surface():
				continue
			var touched: Array[String] = [key]
			for spec: Dictionary in _room_specs:
				var other := str(spec["id"])
				for b: AABB in spec["boxes"]:
					if other != key and not touched.has(other) and b.intersects(box):
						touched.append(other)
			if touched.size() == 1:
				continue
			touched.sort()
			var tag := "_".join(PackedStringArray(touched))
			if not groups.has(tag):
				var face := Node3D.new()
				face.name = "Face_" + tag
				add_child(face)
				groups[tag] = face
				_shared.append({"node": face, "rooms": touched})
			child.reparent(groups[tag])
	return groups.values()


## World bounds of everything drawn under `node` (itself included).
func _visual_bounds(node: Node3D) -> AABB:
	var found: Array = node.find_children("*", "GeometryInstance3D", true, false)
	if node is GeometryInstance3D:
		found.append(node)
	var out := AABB()
	var any := false
	for n in found:
		var g := n as GeometryInstance3D
		var box := g.global_transform * g.get_aabb()
		out = out.merge(box) if any else box
		any = true
	return out


## The same bake as WorldBuilder._merge_static_boxes, but neighbours of one material are gathered by their real bounds
## (up to BATCH_SPAN) instead of by fixed grid cells: narrow stone passages cut by a grid otherwise cost one draw call
## per sliver.
func _merge_clustered(root: Node3D) -> void:
	if root == null:
		return
	var inv := root.global_transform.affine_inverse()
	var found: Array[Dictionary] = []
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or not mi.visible:
			continue
		var primitive := mi.mesh is BoxMesh or mi.mesh is CylinderMesh or mi.mesh is PrismMesh or mi.mesh is PlaneMesh or mi.mesh is QuadMesh
		if not primitive and not (mi.mesh.get_surface_count() == 1 and _is_static_prop_part(mi, root)):
			continue
		var mat: Material = mi.material_override
		if mat == null and mi.mesh.get_surface_count() == 1:
			mat = mi.get_surface_override_material(0)
			if mat == null:
				mat = mi.mesh.surface_get_material(0)
		if mat == null:
			continue
		var bm := mat as BaseMaterial3D
		if bm != null and bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		if _is_node_dynamic_or_special(mi, root):
			continue
		var xf := inv * mi.global_transform
		var shadow := mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# shadow casting is not part of the key: a second draw for the same stone just to leave its trim out of the
		# shadow pass costs more than the trim's few triangles in it
		var key := "%d_%d" % [mat.get_instance_id(), int(round(mi.visibility_range_end))]
		found.append({"mi": mi, "key": key, "mat": mat, "shadow": shadow, "xf": xf, "box": xf * mi.mesh.get_aabb()})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa: Vector3 = (a["box"] as AABB).get_center()
		var pb: Vector3 = (b["box"] as AABB).get_center()
		return pa.z < pb.z if not is_equal_approx(pa.z, pb.z) else pa.x < pb.x)
	var clusters := {} # key -> Array of {box, items}
	for e: Dictionary in found:
		var box: AABB = e["box"]
		var list: Array = clusters.get_or_add(e["key"], [])
		var best: Dictionary = {}
		var best_growth := INF
		for c: Dictionary in list:
			var merged: AABB = (c["box"] as AABB).merge(box)
			if merged.size.x > BATCH_SPAN or merged.size.z > BATCH_SPAN:
				continue
			var growth := merged.size.x * merged.size.z - (c["box"] as AABB).size.x * (c["box"] as AABB).size.z
			if growth < best_growth:
				best_growth = growth
				best = c
		if best.is_empty():
			list.append({"box": box, "items": [e]})
		else:
			best["box"] = (best["box"] as AABB).merge(box)
			(best["items"] as Array).append(e)
	for key: String in clusters:
		for c2: Dictionary in clusters[key]:
			var items: Array = c2["items"]
			var st := SurfaceTool.new()
			for item: Dictionary in items:
				st.append_from((item["mi"] as MeshInstance3D).mesh, 0, item["xf"])
			var first: Dictionary = items[0]
			var src := first["mi"] as MeshInstance3D
			var casts := items.any(func(item: Dictionary) -> bool: return bool(item["shadow"]))
			var out := MeshInstance3D.new()
			out.name = "MergedKit"
			out.set_meta("batched", true)
			out.mesh = st.commit()
			out.material_override = first["mat"]
			out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if src.visibility_range_end > 0.0:
				out.visibility_range_end = src.visibility_range_end
				out.visibility_range_end_margin = src.visibility_range_end_margin
				out.visibility_range_fade_mode = src.visibility_range_fade_mode
			root.add_child(out)
	for e2: Dictionary in found:
		var done := e2["mi"] as MeshInstance3D
		for ch in done.get_children():
			ch.reparent(root)
		done.get_parent().remove_child(done)
		done.queue_free()


func _is_static_prop_part(mi: MeshInstance3D, root: Node3D) -> bool:
	var q: Node = mi
	while q != null and q != root:
		if q.has_meta(&"static_prop"):
			return true
		q = q.get_parent()
	return false


## Batched stonework, doors and anything that glows (the beacons that lead the player) are always drawn.
func _limit_small_props(root: Node3D) -> void:
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.has_meta("batched") or mi.visibility_range_end > 0.0:
			continue
		var size := (mi.global_transform * mi.mesh.get_aabb()).size
		if maxf(size.x, maxf(size.y, size.z)) > SMALL_PROP_SIZE:
			continue
		var mat := mi.get_active_material(0) as BaseMaterial3D
		if mat != null and mat.emission_enabled:
			continue
		var q := mi.get_parent()
		while q != root and not q is CampaignDoor:
			q = q.get_parent()
		if q == root:
			mi.visibility_range_end = SMALL_PROP_RANGE


# ---- geometry helpers (chapters build through these) -----------------------------------------------------------------

func room(id: String) -> Node3D:
	return rooms[id]


## Axis-aligned masonry from its two corners, split so no piece is longer than BATCH_CELL in x or z.
func slab(g: Node3D, mn: Vector3, mx: Vector3, mat: Material, collide := true) -> void:
	var size := mx - mn
	var nx := maxi(1, ceili(size.x / BATCH_CELL - 0.001))
	var nz := maxi(1, ceili(size.z / BATCH_CELL - 0.001))
	var piece := Vector3(size.x / float(nx), size.y, size.z / float(nz))
	for ix in nx:
		for iz in nz:
			var c := mn + Vector3(piece.x * (ix + 0.5), size.y * 0.5, piece.z * (iz + 0.5))
			_add_box(g, c, piece, mat, Vector3.ZERO, collide)


func box(g: Node3D, pos: Vector3, size: Vector3, mat: Material, rot := Vector3.ZERO, collide := false) -> MeshInstance3D:
	return _add_box(g, pos, size, mat, rot, collide)


## Collision without a visible mesh. `see_through` colliders (bars) block bodies but not sight or sound.
func collider(g: Node3D, pos: Vector3, size: Vector3, surf: String, see_through := false) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.set_meta(&"surface", surf)
	sb.set_meta(&"surface_type", "concrete" if surf in ["brick", "stone", "plaster"] else surf)
	if see_through:
		sb.set_meta(&"see_through", true)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	sb.add_child(cs)
	sb.position = pos
	g.add_child(sb)
	return sb


## A round bar along y (or along `axis`).
func rod(parent: Node3D, pos: Vector3, length: float, radius: float, mat: Material, axis := Vector3.UP) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = length
	cm.radial_segments = 8
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	var a := axis.normalized()
	if absf(a.dot(Vector3.UP)) < 0.999:
		mi.basis = Basis(Quaternion(Vector3.UP, a))
	parent.add_child(mi)
	return mi


## A run of cell bars along x from x0 to x1 in the plane z (or along z in the plane x when `along_z`).
func bar_section(g: Node3D, from: float, to: float, at: float, height: float, along_z := false) -> void:
	var w := to - from
	var n := maxi(2, int(round(w / 0.115)))
	var mid := (from + to) * 0.5
	for i in n:
		var u := from + w * (i + 0.5) / float(n)
		rod(g, Vector3(at, height * 0.5, u) if along_z else Vector3(u, height * 0.5, at), height, 0.017, mats["rust"])
	for ry in [0.14, 1.18, height - 0.04]:
		box(g, Vector3(at, ry, mid) if along_z else Vector3(mid, ry, at),
				Vector3(0.046, 0.052, w) if along_z else Vector3(w, 0.052, 0.046), mats["metal"])
	collider(g, Vector3(at, height * 0.5, mid) if along_z else Vector3(mid, height * 0.5, at),
			Vector3(0.07, height, w) if along_z else Vector3(w, height, 0.07), "metal", true)


## A segmental stone vault over a passage, in bays of at most BATCH_SPAN (one draw each). `rise` squashes the half circle; along x when
## `along_x` (then `center` is the passage's z centre and a0 / a1 are x positions).
func vault(g: Node3D, center: float, a0: float, a1: float, half_width: float, spring_y: float, rise: float, along_x := false) -> void:
	var lo := minf(a0, a1)
	var hi := maxf(a0, a1)
	var bays := maxi(1, ceili((hi - lo) / BATCH_SPAN - 0.001))
	var step := (hi - lo) / float(bays)
	var length_segs := maxi(16, ceili(16.0 * step / BATCH_CELL))
	var k := rise / half_width
	for i in bays:
		var s := lo + step * i
		var mi := MeshInstance3D.new()
		mi.name = "Vault"
		mi.mesh = _build_tunnel_vault_mesh(s + step, s, half_width, spring_y, 18, length_segs)
		mi.material_override = mats["ashlar_vault"]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(mi)
		# The mesh's local z is the passage coordinate itself; squash it about the springing line
		var basis := Basis()
		if along_x:
			basis = Basis(Vector3.UP, PI * 0.5)
		mi.transform = Transform3D(basis * Basis.from_scale(Vector3(1.0, k, 1.0)), Vector3(0.0, spring_y * (1.0 - k), center) if along_x else Vector3(center, spring_y * (1.0 - k), 0.0))
		mi.set_meta("no_batch", true)


## A flat stain / hole / inscription quad on a surface; `normal` points out of the surface.
func decal(g: Node3D, pos: Vector3, normal: Vector3, size: Vector2, tex_path: String, tint := Color.WHITE, roll := 0.0,
		rough := 0.9) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size
	mi.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(tex_path)
	m.albedo_color = tint
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = rough
	m.metallic_specular = 0.3
	var nrm := tex_path.replace(".png", "_normal.png")
	if nrm != tex_path and ResourceLoader.exists(nrm):
		m.normal_enabled = true
		m.normal_texture = load(nrm)
	mi.material_override = m
	var n := normal.normalized()
	var up := Vector3.UP if absf(n.y) < 0.9 else Vector3.FORWARD
	var right := up.cross(n).normalized()
	var basis := Basis(right, n.cross(right).normalized(), n)
	mi.transform = Transform3D(basis * Basis(Vector3.BACK, roll), pos + n * 0.004)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_batch", true)
	g.add_child(mi)
	return mi


## A prop GLB with an optional upright collision box (its base at the prop's origin).
func prop(g: Node3D, key: String, pos: Vector3, yaw := 0.0, scl := Vector3.ONE, col := Vector3.ZERO, tilt := Vector3.ZERO) -> Node3D:
	var inst := _add_glb(g, key, pos, Vector3(tilt.x, yaw, tilt.z), scl, col)
	if inst != null:
		compact(inst)
		inst.set_meta(&"static_prop", true) # never moves: its parts may join the stone batches
	return inst


func omni(g: Node3D, pos: Vector3, color: Color, energy_forward: float, energy_compat: float, light_range: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy_compat if _is_compat_renderer() else energy_forward
	l.omni_range = light_range
	l.omni_attenuation = 1.4
	l.light_volumetric_fog_energy = 0.5
	l.shadow_enabled = false
	l.position = pos
	l.set_meta(&"authored", true)
	g.add_child(l)
	return l


func emissive(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color * 0.2
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


## A door spec's CampaignDoor, placed in `room_id`; the chapter hangs its leaves and blockers.
func make_door(room_id: String, spec: Dictionary) -> CampaignDoor:
	var d := CampaignDoor.new()
	d.door_id = str(spec["id"])
	d.door_type = str(spec["type"])
	d.name = "Door_" + d.door_id
	d.set_meta("no_batch", true)
	d.position = spec["pos"]
	d.rotation.y = float(spec.get("yaw", 0.0))
	add_child(d)
	doors[d.door_id] = d
	var seen_from: Array[String] = [room_id]
	for p: Dictionary in _portals:
		if str(p.get("door", "")) == d.door_id:
			for side: String in [str(p["a"]), str(p["b"])]:
				if not seen_from.has(side):
					seen_from.append(side)
	# Shut, it must still be drawn from the side whose far room is culled
	_shared.append({"node": d, "rooms": seen_from})
	return d


## An [E] item; a "glass_case" item also gets its glazed cabinet door (the chapter builds the cabinet around it).
func make_item(room_id: String, spec: Dictionary) -> CampaignInteractable:
	var it := CampaignInteractable.new()
	var own := spec
	if str(spec["kind"]) == "glass_case" and not spec.has("size"):
		var pane: Vector2 = spec.get("pane", Vector2(0.7, 0.9))
		own = spec.duplicate()
		own["size"] = Vector3(pane.x, pane.y, 0.05)
		own["offset"] = Vector3(0.0, 0.0, 0.045) # proud of the glass, so the look ray finds the item before the pane
	it.setup_item(own)
	room(room_id).add_child(it)
	items[it.item_id] = it
	if it.item_kind == "glass_case":
		_make_glass_case(room_id, spec)
	return it


## Two painted-steel lift doors that part along x (a "slide_pair" door of `width` x `height`).
func add_lift_leaves(d: CampaignDoor, width: float, height: float) -> void:
	var half := width * 0.5
	for side: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.set_meta("no_batch", true)
		d.add_child(leaf)
		var cx := side * half * 0.5
		box(leaf, Vector3(cx, height * 0.5, 0.0), Vector3(half, height, 0.06), mats["steel"])
		for face: float in [1.0, -1.0]:
			box(leaf, Vector3(cx, height * 0.28, face * 0.036), Vector3(half - 0.2, height * 0.34, 0.016), mats["steel"])
			box(leaf, Vector3(cx, height * 0.71, face * 0.036), Vector3(half - 0.2, height * 0.4, 0.016), mats["steel"])
			for y: float in [0.12, height * 0.495, height - 0.1]:
				for i in 5:
					rod(leaf, Vector3(cx - half * 0.4 + half * 0.2 * i, y, face * 0.034), 0.012, 0.014, mats["iron"], Vector3.BACK)
		box(leaf, Vector3(side * 0.022, height * 0.5, 0.0), Vector3(0.042, height, 0.09), mats["iron"])
		box(leaf, Vector3(cx, 0.032, 0.0), Vector3(half, 0.064, 0.09), mats["iron"])
		d.add_leaf(leaf, Transform3D(Basis(), Vector3(side * half * 1.03, 0.0, 0.0)))
		var sb := d.add_blocker(Vector3(cx, height * 0.5, 0.0), Vector3(half - 0.01, height, 0.12), "metal")
		sb.set_meta(&"leaf_blocker", true)
	d.pass_at = 0.9


# ---- shared devices ----------------------------------------------------------------------------------------------------

func _make_glass_case(room_id: String, spec: Dictionary) -> void:
	var c := CampaignGlassCase.new()
	c.case_id = str(spec["id"])
	c.name = "Case_" + c.case_id
	c.position = spec["pos"]
	c.rotation.y = float(spec.get("yaw", 0.0))
	room(room_id).add_child(c)
	c.build_door(spec.get("pane", Vector2(0.7, 0.9)), float(spec.get("hinge", -1.0)), mats["iron"])
	cases[c.case_id] = c


## Items behind glass stay out of reach until their cabinet is broken or unlocked.
func _apply_case_locks() -> void:
	for spec: Dictionary in chapter.items():
		if str(spec["kind"]) != "glass_case" or not cases.has(str(spec["id"])):
			continue
		var c := cases[str(spec["id"])] as CampaignGlassCase
		var shut := not c.is_broken and not c.opened
		for inner: String in spec.get("reveals", []):
			if items.has(inner):
				(items[inner] as CampaignInteractable).set_locked(shut)


func _build_light_groups() -> void:
	for g: Dictionary in chapter.light_groups():
		var gid := str(g["id"])
		light_groups[gid] = g
		var list: Array = g.get("fixtures", [])
		for i in list.size():
			var spec: Dictionary = list[i]
			var f := CampaignFixture.new()
			f.fixture_id = str(spec.get("id", "%s_%d" % [gid, i]))
			f.group_id = gid
			f.zone_id = str(g.get("zone", gid))
			f.room_id = str(spec.get("room", room_at(spec["pos"])))
			f.name = "Fixture_" + f.fixture_id
			f.position = spec["pos"]
			f.rotation.y = float(spec.get("yaw", 0.0))
			room(f.room_id).add_child(f)
			if not chapter.build_fixture(self, f, spec, g):
				_build_tube(f, g)
			f.seal()
			fixtures[f.fixture_id] = f


## A two-tube fluorescent batten hung just under the ceiling: steel tray, end blocks, bare tubes, wire guard.
func _build_tube(f: CampaignFixture, g: Dictionary) -> void:
	var color: Color = g.get("color", Color(0.80, 0.90, 1.0))
	var tube_mat := emissive(color, 2.2)
	box(f, Vector3(0.0, 0.035, 0.0), Vector3(1.30, 0.045, 0.22), mats["steel"])
	for tilt: float in [-1.0, 1.0]:
		box(f, Vector3(0.0, 0.0, tilt * 0.095), Vector3(1.26, 0.006, 0.06), mats["metal"], Vector3(tilt * 0.55, 0.0, 0.0))
		var tube := rod(f, Vector3(0.0, -0.012, tilt * 0.042), 1.18, 0.017, tube_mat, Vector3.RIGHT)
		tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.hide_on_break.append(tube) # the glass is gone once shot
	for end: float in [-1.0, 1.0]:
		box(f, Vector3(end * 0.625, -0.008, 0.0), Vector3(0.055, 0.055, 0.17), mats["iron"])
		rod(f, Vector3(end * 0.45, 0.12, 0.0), 0.14, 0.006, mats["iron"])
	for k in 4:
		rod(f, Vector3(-0.42 + 0.28 * k, -0.045, 0.0), 0.2, 0.004, mats["rust"], Vector3.BACK)
	rod(f, Vector3(0.0, -0.047, 0.0), 1.22, 0.004, mats["rust"], Vector3.RIGHT)
	for part in f.get_children():
		var mi := part as MeshInstance3D
		if mi != null:
			mi.visibility_range_end = 34.0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.32, 0.11, 0.23)
	cs.shape = sh
	f.add_child(cs)
	var lamp := omni(f, Vector3(0.0, -0.16, 0.0), color, float(g.get("energy_forward", 0.9)), float(g.get("energy_compat", 1.1)),
			float(g.get("range", 4.4)))
	f.linked_lights = [lamp]
	f.glow_mats = [tube_mat]
	f.fx_center = Vector3(0.0, -0.02, 0.0)


## Emergency beacons: a cast base, a red dome in a wire guard and (turning ones) a reflector inside.
func _build_beacons() -> void:
	var specs := chapter.beacons()
	if specs.is_empty():
		return
	beacons = CampaignBeacons.new()
	add_child(beacons)
	for i in specs.size():
		var s: Dictionary = specs[i]
		var g: Node3D = room(str(s.get("room", room_at(s["pos"]))))
		var color: Color = s.get("color", Color(1.0, 0.07, 0.03))
		var holder := Node3D.new()
		holder.name = "Beacon_" + str(s.get("id", i))
		holder.set_meta("no_batch", true)
		holder.position = s["pos"]
		g.add_child(holder)
		var rotor := _build_lamp_head(holder, color)
		var l := omni(holder, Vector3(0.0, -0.16, 0.0), color, float(s.get("energy_forward", 0.8)), float(s.get("energy_compat", 1.0)),
				float(s.get("range", 5.0)))
		beacons.lamps.append({"light": l, "mat": rotor["mat"], "rotor": rotor["rotor"], "mode": str(s.get("mode", "pulse")),
				"period": maxf(0.4, float(s.get("period", 2.6))), "energy": l.light_energy, "glow": 1.8, "phase": float(i) * 1.9})


## The shared head of beacons and strobes, hanging from its base. Returns {mat (its own glowing dome), rotor}.
func _build_lamp_head(holder: Node3D, color: Color) -> Dictionary:
	var mat := emissive(color, 1.8)
	rod(holder, Vector3(0.0, -0.02, 0.0), 0.04, 0.085, mats["iron"])
	var dome := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.062
	sm.height = 0.062
	sm.is_hemisphere = true
	sm.radial_segments = 16
	sm.rings = 6
	dome.mesh = sm
	dome.material_override = mat
	dome.position = Vector3(0.0, -0.04, 0.0)
	dome.rotation.x = PI
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(dome)
	for k in 4:
		var a := TAU * float(k) / 4.0 + PI * 0.25
		rod(holder, Vector3(cos(a) * 0.074, -0.08, sin(a) * 0.074), 0.085, 0.0045, mats["rust"])
	for ring: float in [-0.12]:
		for k2 in 8:
			var a2 := TAU * float(k2) / 8.0
			var tangent := Vector3(-sin(a2), 0.0, cos(a2))
			rod(holder, Vector3(cos(a2) * 0.07, ring, sin(a2) * 0.07), 0.058, 0.0042, mats["rust"], tangent)
	var rotor := Node3D.new()
	rotor.position = Vector3(0.0, -0.07, 0.0)
	holder.add_child(rotor)
	box(rotor, Vector3(0.0, 0.0, -0.022), Vector3(0.05, 0.04, 0.004), mats["metal"])
	return {"mat": mat, "rotor": rotor}


## Holdout strobes hang dark until their holdout runs.
func _build_strobes() -> void:
	for h: Dictionary in chapter.holdouts():
		var list: Array = []
		for s: Dictionary in h.get("strobes", []):
			var g: Node3D = room(str(s.get("room", room_at(s["pos"]))))
			var color: Color = s.get("color", Color(1.0, 0.12, 0.02))
			var holder := Node3D.new()
			holder.name = "Strobe"
			holder.set_meta("no_batch", true)
			holder.position = s["pos"]
			g.add_child(holder)
			var head := _build_lamp_head(holder, color)
			var l := omni(holder, Vector3(0.0, -0.16, 0.0), color, 1.4, 1.7, float(s.get("range", 5.5)))
			var entry := {"light": l, "mat": head["mat"], "energy": l.light_energy}
			set_strobe(entry, 0.0)
			list.append(entry)
		strobes[str(h["id"])] = list


static func set_strobe(entry: Dictionary, k: float) -> void:
	(entry["light"] as Light3D).light_energy = float(entry["energy"]) * k
	(entry["mat"] as StandardMaterial3D).emission_energy_multiplier = 0.08 + 2.4 * k


# ---- dynamic state ---------------------------------------------------------------------------------------------------

## Doors back to their starting state, items back, power off, cabinets whole; the director then applies a checkpoint.
func reset_dynamic() -> void:
	for id in doors:
		var d := doors[id] as CampaignDoor
		d.set_fraction(float(d.get_meta(&"initial", 0.0)))
	for id in items:
		(items[id] as CampaignInteractable).set_spent(false)
	for fid in fixtures:
		(fixtures[fid] as CampaignFixture).reset_prop()
	for cid in cases:
		(cases[cid] as CampaignGlassCase).reset_prop()
	_apply_case_locks()
	for hid in strobes:
		for entry: Dictionary in strobes[hid]:
			set_strobe(entry, 0.0)


## Culls `node` with room `room_id`; "" follows the node's own position.
func track(node: Node3D, room_id := "") -> void:
	cullables.append({"node": node, "room": room_id})


func clear_tracked() -> void:
	cullables.clear()


# ---- navigation ------------------------------------------------------------------------------------------------------

## Static collision only: doors, interactables and anything else tagged nav_skip never count.
func _nav_signature() -> int:
	var count := 0
	var acc := 0.0
	for n in find_children("*", "CollisionShape3D", true, false):
		var cs := n as CollisionShape3D
		var owner_b := cs.get_parent()
		if not (owner_b is StaticBody3D) or owner_b.has_meta(&"nav_skip") or ((owner_b as StaticBody3D).collision_layer & 1) == 0:
			continue
		count += 1
		var gp := cs.global_position
		acc += gp.x * 1.3 + gp.y * 2.1 + gp.z * 0.7
		if cs.shape is BoxShape3D:
			var bs := (cs.shape as BoxShape3D).size
			acc += bs.x + bs.y * 3.0 + bs.z * 5.0
	return count * 100003 + int(round(acc * 10.0))


func bake_navigation_mesh() -> NavigationMesh:
	var nm := NavigationMesh.new()
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	nm.agent_radius = 0.5
	# Low enough for the crawlspaces (a body that follows into one drops to all fours: CampaignDirector)
	nm.agent_height = 1.0
	nm.agent_max_climb = 0.5
	nm.agent_max_slope = 48.0
	nm.region_min_size = 6.0
	nm.edge_max_error = 1.2
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	nm.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	nm.filter_baking_aabb = chapter.bounds()
	var hidden: Array = []
	for n in find_children("*", "StaticBody3D", true, false):
		var sb := n as StaticBody3D
		if sb.has_meta(&"nav_skip") and (sb.collision_layer & 1) != 0:
			hidden.append([sb, sb.collision_layer])
			sb.collision_layer = 16
	var src := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, src, self)
	NavigationServer3D.bake_from_source_geometry_data(nm, src)
	for e: Array in hidden:
		(e[0] as StaticBody3D).collision_layer = int(e[1])
	nm.set_meta("geo_sig", _nav_signature())
	return nm


## The chapter's baked mesh, or null when it is missing or stale for this geometry.
func load_chapter_nav() -> NavigationMesh:
	var path: String = chapter.nav_path()
	if path == "" or not ResourceLoader.exists(path):
		return null
	var nm := load(path) as NavigationMesh
	if nm != null and int(nm.get_meta("geo_sig", 0)) != _nav_signature():
		push_warning("Baked campaign navigation is stale for %s; run tools/bake_campaign_nav.gd" % chapter_id)
		return null
	return nm


func build_navigation() -> void:
	var nm := load_chapter_nav()
	nav_loaded_from_disk = nm != null
	if nm == null and not OS.has_feature("web"):
		nm = bake_navigation_mesh()
	swap_navigation(nm)


## Puts a chapter's mesh on the one NavigationRegion3D. The server applies it on the next physics frame(s); until then
## path queries come back empty and zombies steer directly.
func swap_navigation(nm: NavigationMesh) -> bool:
	ZombieAI.nav_enabled = false
	if nav_region == null:
		nav_region = NavigationRegion3D.new()
		nav_region.name = "NavRegion"
		add_child(nav_region)
	var map := get_world_3d().navigation_map
	NavigationServer3D.map_set_cell_size(map, 0.25)
	NavigationServer3D.map_set_cell_height(map, 0.25)
	nav_region.navigation_mesh = nm
	if nm == null or nm.get_polygon_count() == 0:
		return false
	ZombieAI.nav_map = map
	ZombieAI.nav_enabled = true
	return true


## Largest horizontal extent of any visible mesh (the static-batching budget is 8 m).
func largest_mesh_span() -> float:
	var worst := 0.0
	for n in find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var b: AABB = mi.global_transform * mi.mesh.get_aabb()
		worst = maxf(worst, maxf(b.size.x, b.size.z))
	return worst


# ---- rooms, portals and visibility -----------------------------------------------------------------------------------

func room_at(p: Vector3) -> String:
	var best := ""
	var best_d := INF
	for r: Dictionary in _room_specs:
		for b: AABB in r["boxes"]:
			var c := p.clamp(b.position, b.end)
			var d := Vector2(c.x - p.x, c.z - p.z).length_squared()
			if d <= 0.0001:
				return str(r["id"])
			if d < best_d:
				best_d = d
				best = str(r["id"])
	return best


## Can light, sight and sound pass this portal right now? A shut solid door stops all three.
func portal_open(p: Dictionary) -> bool:
	var door_id := str(p.get("door", ""))
	if door_id == "" or bool(p.get("see_through", false)) or not doors.has(door_id):
		return true
	return (doors[door_id] as CampaignDoor).is_ajar()


func portals() -> Array:
	return _portals


## Rooms the camera can see: its own, plus those reached through open doorways whose openings are on screen. Each
## step only keeps the part of the screen the previous openings left, so a doorway seen past a wall adds nothing.
func visible_rooms(cam: Camera3D, cam_pos: Vector3) -> Dictionary:
	var here := room_at(cam_pos)
	var windows := {here: Rect2(-1.0, -1.0, 2.0, 2.0)} # room -> screen window in -1..1
	var queue: Array[String] = [here]
	var steps := 0
	while not queue.is_empty() and steps < 64:
		steps += 1
		var r: String = queue.pop_front()
		var window: Rect2 = windows[r]
		for p: Dictionary in _portals:
			var other := ""
			if str(p["a"]) == r:
				other = str(p["b"])
			elif str(p["b"]) == r:
				other = str(p["a"])
			if other == "" or not portal_open(p):
				continue
			var box_p: AABB = p["box"]
			var seen_through := window
			if cam != null and not box_p.grow(0.45).has_point(cam_pos):
				seen_through = _screen_rect(cam, box_p).intersection(window)
				# A sliver of an opening far down a passage shows only darkness: not worth the room behind it
				if seen_through.size.x <= 0.0 or seen_through.size.y <= 0.0 or seen_through.get_area() < SLIVER_AREA 						and cam_pos.distance_to(box_p.get_center()) > SLIVER_DISTANCE:
					continue
			if not windows.has(other):
				windows[other] = seen_through
				queue.append(other)
			elif not (windows[other] as Rect2).encloses(seen_through):
				windows[other] = (windows[other] as Rect2).merge(seen_through)
				queue.append(other)
	var out := {}
	for key in windows:
		out[key] = true
	return out


## Bounds of a box on screen in -1..1 (a little padded), clipped at the near plane; empty when it is all behind.
func _screen_rect(cam: Camera3D, box_w: AABB) -> Rect2:
	var inv := cam.global_transform.affine_inverse()
	var corners: Array[Vector3] = []
	for i in 8:
		corners.append(inv * box_w.get_endpoint(i))
	const NEAR := 0.05
	var pts: Array[Vector3] = []
	for i in 8:
		var a := corners[i]
		if a.z <= -NEAR:
			pts.append(a)
		for bit: int in [1, 2, 4]:
			var j := i ^ bit
			if j < i:
				continue
			var b := corners[j]
			if (a.z <= -NEAR) != (b.z <= -NEAR):
				pts.append(a.lerp(b, (-NEAR - a.z) / (b.z - a.z)))
	if pts.is_empty():
		return Rect2()
	var vp := cam.get_viewport()
	var size := vp.get_visible_rect().size if vp != null else Vector2(16.0, 9.0)
	var tan_v := tan(deg_to_rad(cam.fov) * 0.5)
	var tan_h := tan_v * size.x / maxf(size.y, 1.0)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in pts:
		var s := Vector2(q.x / (-q.z * tan_h), q.y / (-q.z * tan_v))
		lo = lo.min(s)
		hi = hi.max(s)
	return Rect2(lo, hi - lo).grow(0.02)


func update_zone_culling(cam_or_pos) -> void:
	if rooms.is_empty():
		return
	var cam: Camera3D = cam_or_pos if cam_or_pos is Camera3D else null
	var cam_pos: Vector3 = cam.global_position if cam != null else (cam_or_pos as Vector3)
	visible_set = visible_rooms(cam, cam_pos)
	for key in rooms:
		var g: Node3D = rooms[key]
		var want: bool = visible_set.has(key)
		if g.visible != want:
			g.visible = want
			_portal_redo = 3 # the engine redraws everything under a group that is shown again, a step later
	_cull_shared()
	if cam != null and doorway_culling:
		_cull_through_doorways(cam_pos)
	else:
		if _eye != Vector3.INF:
			_show_all_through_doorways()
		_eye = Vector3.INF
	_cull_sheets()
	_cull_tracked()


# ---- through-doorway culling -----------------------------------------------------------------------------------------
# A room seen through a doorway is mostly hidden by the wall around it. What can be seen of it lies inside the pyramid
# from the eye through that opening, which depends only on where the eye is, not where it looks: static meshes outside
# every such pyramid are hidden from the renderer only (the node's `visible` stays with whoever owns it).

const DOORWAY_CELL := 0.1 # the eye moves this far before the test is redone
const BODY_RANGE := 24.0 # still bodies are not drawn past this
const DOORWAY_SLACK := 0.15 # openings are widened by this, and the test forgives this much eye movement
const SHADOW_MIN := 0.3 # fittings smaller than this cast no shadow worth a draw


func _collect_portal_items() -> void:
	_portal_items.clear()
	_portal_key = ""
	for key: String in rooms:
		_add_portal_items(rooms[key], [key])
	for e: Dictionary in _shared:
		_add_portal_items(e["node"], e["rooms"])
	_door_meshes.clear()
	for door: Node in doors.values():
		for n in door.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if mi.mesh != null:
				_door_meshes.append(_shadow_record(mi))


func _shadow_record(mi: MeshInstance3D) -> Dictionary:
	var size := mi.get_aabb().size
	return {"mi": mi, "cast": mi.cast_shadow, "small": maxf(size.x, maxf(size.y, size.z)) < SHADOW_MIN}


## Give a mesh back its own shadow setting, or take it away where a shadow could not be seen. `away` is from the eye.
func _trim_shadow(item: Dictionary, away: float) -> void:
	var trim := trim_far_shadows and (bool(item["small"]) or away > shadow_reach)
	var want: int = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if trim else int(item["cast"])
	var mi := item["mi"] as MeshInstance3D
	if int(mi.cast_shadow) != want:
		mi.cast_shadow = want as GeometryInstance3D.ShadowCastingSetting


func _add_portal_items(group: Node3D, in_rooms: Array) -> void:
	for n in group.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		# doors and shrouds move, or are replaced, during play
		var q: Node = mi
		var moves := false
		while q != group and q != null:
			moves = moves or q is CampaignDoor or q is CampaignShroud or q is CampaignGlassCase
			q = q.get_parent()
		if moves:
			continue
		var box: AABB = mi.global_transform * mi.get_aabb()
		var item := _shadow_record(mi)
		item.merge({"c": box.get_center(), "e": box.size * 0.5, "rooms": in_rooms})
		_portal_items.append(item)


## Planes (outward normals through the eye) of the pyramid through one face of a doorway.
func _face_pyramid(eye: Vector3, box: AABB, thin_x: bool, at: float, out: Array[Vector3]) -> void:
	var lo := box.position - Vector3.ONE * DOORWAY_SLACK
	var hi := box.end + Vector3.ONE * DOORWAY_SLACK
	var c: Array[Vector3] = []
	if thin_x:
		c = [Vector3(at, lo.y, lo.z), Vector3(at, hi.y, lo.z), Vector3(at, hi.y, hi.z), Vector3(at, lo.y, hi.z)]
	else:
		c = [Vector3(lo.x, lo.y, at), Vector3(lo.x, hi.y, at), Vector3(hi.x, hi.y, at), Vector3(hi.x, lo.y, at)]
	var mid := (c[0] + c[2]) * 0.5
	for i in 4:
		var n := (c[i] - eye).cross(c[(i + 1) % 4] - eye).normalized()
		out.append(-n if n.dot(mid - eye) > 0.0 else n)


func _inside(center: Vector3, half: Vector3, eye: Vector3, planes: Array[Vector3]) -> bool:
	var rel := center - eye
	for n in planes:
		if n.dot(rel) - n.abs().dot(half) > DOORWAY_SLACK:
			return false
	return true


## room -> the plane sets (one per chain of open doorways from the eye) a thing there must be inside one of.
func _doorway_paths(eye: Vector3) -> Dictionary:
	var here := room_at(eye)
	var out := {}
	var start: Array[Vector3] = []
	_walk_doorways(eye, here, start, [here], out)
	return out


func _walk_doorways(eye: Vector3, room: String, planes: Array[Vector3], trail: Array, out: Dictionary) -> void:
	var list: Array = out.get_or_add(room, [])
	list.append(planes)
	if trail.size() > 7:
		return
	for p: Dictionary in _portals:
		var other := ""
		if str(p["a"]) == room:
			other = str(p["b"])
		elif str(p["b"]) == room:
			other = str(p["a"])
		if other == "" or trail.has(other) or not portal_open(p):
			continue
		var box: AABB = p["box"]
		var next := planes.duplicate()
		var thin_x := box.size.x < box.size.z
		var a := box.position.x if thin_x else box.position.z
		var b := box.end.x if thin_x else box.end.z
		var along := eye.x if thin_x else eye.z
		# standing in the opening, or in line with its thickness: it limits nothing
		if not box.grow(0.45).has_point(eye) and (along < a - 0.2 or along > b + 0.2):
			if not _inside(box.get_center(), box.size * 0.5, eye, planes):
				continue
			_face_pyramid(eye, box, thin_x, a, next)
			_face_pyramid(eye, box, thin_x, b, next)
		_walk_doorways(eye, other, next, trail + [other], out)


func _cull_through_doorways(eye: Vector3) -> void:
	var key := str(Vector3i((eye / DOORWAY_CELL).round()))
	for p: Dictionary in _portals:
		key += "1" if portal_open(p) else "0"
	_eye = eye
	if key == _portal_key and _portal_redo <= 0:
		return
	_portal_key = key
	_portal_redo -= 1
	_eye_paths = _doorway_paths(eye)
	var paths := _eye_paths
	for item: Dictionary in _portal_items:
		var seen := false
		for r: String in item["rooms"]:
			for planes: Array[Vector3] in paths.get(r, []):
				if _inside(item["c"], item["e"], eye, planes):
					seen = true
					break
			if seen:
				break
		item["seen"] = seen
		var mi := item["mi"] as MeshInstance3D
		RenderingServer.instance_set_visible(mi.get_instance(), seen and mi.is_visible_in_tree())
		var c: Vector3 = item["c"]
		var half: Vector3 = item["e"]
		_trim_shadow(item, eye.distance_to(eye.clamp(c - half, c + half)))
	for door_item: Dictionary in _door_meshes:
		var dm := door_item["mi"] as MeshInstance3D
		_trim_shadow(door_item, eye.distance_to((dm.global_transform * dm.get_aabb()).get_center()))


func track_shroud(sheet: MeshInstance3D, room_id: String) -> void:
	_sheets.append({"n": sheet, "room": room_id, "seen": true})


## Sheets go through the same doorway test as the stone, read afresh because a thrown one is somewhere else.
func _cull_sheets() -> void:
	for i in range(_sheets.size() - 1, -1, -1):
		var e: Dictionary = _sheets[i]
		var nv: Variant = e["n"]
		if not is_instance_valid(nv):
			_sheets.remove_at(i)
			continue
		var sheet := nv as MeshInstance3D
		var seen := _eye == Vector3.INF or sheet.is_processing() # mid-slide: leave it be
		if not seen:
			var box: AABB = sheet.global_transform * sheet.get_aabb()
			var shroud := sheet as CampaignShroud
			if shroud != null and not shroud.covered:
				# a thrown sheet's mesh bounds still describe the drape: take in where it landed
				var at: Vector2 = CampaignShroud.HEAP_AT[shroud.pose]
				box = box.merge(AABB(box.position + sheet.global_basis * Vector3(at.x, 0.0, at.y), box.size))
			for planes: Array[Vector3] in _eye_paths.get(str(e["room"]), []):
				if _inside(box.get_center(), box.size * 0.5, _eye, planes):
					seen = true
					break
		e["seen"] = seen
		RenderingServer.instance_set_visible(sheet.get_instance(), seen and sheet.is_visible_in_tree())


func _show_all_through_doorways() -> void:
	_portal_key = ""
	_eye = Vector3.INF
	for item: Dictionary in _portal_items:
		var mi := item["mi"] as MeshInstance3D
		RenderingServer.instance_set_visible(mi.get_instance(), mi.is_visible_in_tree())
	for record: Dictionary in _portal_items + _door_meshes:
		(record["mi"] as MeshInstance3D).cast_shadow = int(record["cast"]) as GeometryInstance3D.ShadowCastingSetting


func _cull_shared() -> void:
	for e: Dictionary in _shared:
		var want := false
		for r: String in e["rooms"]:
			want = want or visible_set.has(r)
		var n := e["node"] as Node3D
		if n.visible != want:
			n.visible = want
			_portal_redo = 3


func _cull_tracked() -> void:
	for i in range(cullables.size() - 1, -1, -1):
		var e: Dictionary = cullables[i]
		var nv: Variant = e["node"]
		if not is_instance_valid(nv):
			cullables.remove_at(i)
			continue
		var n := nv as Node3D
		var r := str(e["room"])
		if r == "":
			r = room_at(n.global_position)
		var want: bool = visible_set.has(r) and not bool(n.get_meta(&"under_shroud", false)) and _body_in_sight(n, r)
		if n.visible != want:
			n.visible = want
		if n is CampaignZombie:
			_trim_body_shadow(n, trim_far_shadows and _eye != Vector3.INF and n.global_position.distance_to(_eye) > shadow_reach)


func _trim_body_shadow(n: Node3D, far: bool) -> void:
	if far == bool(n.get_meta(&"shadow_far", false)):
		return
	n.set_meta(&"shadow_far", far)
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if far:
			mi.set_meta(&"cast_was", int(mi.cast_shadow))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif mi.has_meta(&"cast_was"):
			mi.cast_shadow = int(mi.get_meta(&"cast_was")) as GeometryInstance3D.ShadowCastingSetting
			mi.remove_meta(&"cast_was")


## A body is worth drawing if a doorway lets the eye reach it; one that is not up and about is also dropped past the
## flashlight's reach, where it is black on black.
func _body_in_sight(n: Node3D, room_id: String) -> bool:
	if _eye == Vector3.INF:
		return true
	var zed := n as CampaignZombie
	var at := n.global_position
	if zed != null and (zed.dead or (zed.is_dormant() and not zed.is_waking())) and at.distance_to(_eye) > BODY_RANGE:
		return false
	for planes: Array[Vector3] in _eye_paths.get(room_id, []):
		if _inside(at + Vector3(0.0, 0.9, 0.0), Vector3(1.4, 1.0, 1.4), _eye, planes):
			return true
	return false


func set_all_zones_visible_for_bake(all_vis: bool) -> void:
	if all_vis:
		visible_set = {}
		for key in rooms:
			(rooms[key] as Node3D).visible = true
			visible_set[key] = true
		_cull_shared()
		_show_all_through_doorways() # first: forgetting the eye also lets every body back in
		_cull_sheets()
		_cull_tracked()


func zone_name_at(p: Vector3) -> String:
	var id := room_at(p)
	for r: Dictionary in _room_specs:
		if str(r["id"]) == id:
			return str(r["zone"])
	return ""


func is_inside_building(_p: Vector3) -> bool:
	return true


func in_biolab_wing(_p: Vector3) -> bool:
	return false


# ---- Horde-only world events do nothing here -------------------------------------------------------------------------

func set_daylight_mode(_enabled: bool) -> void:
	daylight_mode = false


func set_asylum_power(_on: bool) -> void:
	pass


func set_blackout(_k: float, _t: float) -> void:
	pass


func set_evac_searchlight(_on: bool) -> void:
	pass


func set_evac_flares(_on: bool) -> void:
	pass


func play_power_surge(_dur := 1.2) -> void:
	pass
