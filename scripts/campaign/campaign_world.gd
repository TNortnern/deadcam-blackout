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
		var out: Array = ChapterDef.all_glbs()
		for path: String in HERO_PROP_GLBS.values():
			var key := path.get_file().get_basename()
			if not out.has(key):
				out.append(key)
		return out

## Photoreal set-piece GLBs (Blender-built, PBR albedo / ORM / normal) the chapters dress their mechanisms with, by kind.
## The literal paths keep them in tools/list_unused_assets.gd and so in the web export. A GLB that is not imported yet
## makes hero_prop() return null, and the chapter keeps its primitive stand-in.
const HERO_PROP_GLBS := {
	"turbine": "res://assets/models/prop_campaign_turbine.glb",
	"furnace": "res://assets/models/prop_campaign_furnace.glb",
	"tape_deck": "res://assets/models/prop_campaign_tape_deck.glb",
	"valve": "res://assets/models/prop_campaign_valve_wheel.glb",
	"gun_rack": "res://assets/models/prop_campaign_gun_rack.glb",
	"flare_crate": "res://assets/models/prop_campaign_flare_crate.glb",
	"breaker": "res://assets/models/prop_campaign_breaker_box.glb",
	"medkit": "res://assets/models/prop_campaign_medkit.glb",
	"radio": "res://assets/models/prop_campaign_radio.glb",
	"generator": "res://assets/models/prop_campaign_generator.glb",
}
## The named moving parts of each kind: GLB node names, pivots at the node origins (only ever rotated about them).
const HERO_PROP_PARTS := {
	"turbine": ["Rotor"],
	"furnace": ["DoorL", "DoorR", "EmberCore"],
	"tape_deck": ["ReelL", "ReelR", "Glow", "Lid"],
	"valve": ["Wheel"],
	"gun_rack": ["LockBar", "Padlock"],
	"flare_crate": ["Lid", "StrobeLens", "SignalFlare"],
	"breaker": ["Lever", "PilotLamp", "Door"],
	"medkit": ["Lid"],
	"radio": ["DialGlow"],
	"generator": ["Pulley", "Beacon"],
}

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
var staged_complete: bool = true
var early_staged_complete: bool = false
var _deep_glbs_scanned: bool = false
var _staged_steps: Array = []
var _staged_step_idx: int = 0
var _staged_pending_glbs: Array[Array] = []
var _staged_batched_rooms: Dictionary = {}
var _staged_materials_partial: bool = false
var _staged_glbs_queued: bool = false
var _deferred_title_props: Array[Dictionary] = []
var _deferred_title_decals: Array[Dictionary] = []
var _room_specs: Array = []
var _portals: Array = []
## {node, rooms}: what two rooms share (their dividing walls, doors, anything reaching across) is culled apart from
## either one and drawn while any of its rooms is visible
var _shared: Array[Dictionary] = []
## The chapter's hero props by id (see hero_prop)
var heroes: Dictionary = {}
var _decal_mats: Dictionary = {}
var _compacted_props: Dictionary = {} # glb key -> Array of {mesh, mat, cast_shadow, vis_end, vis_margin, vis_fade}
static var _tube_housing_mesh: ArrayMesh = null
static var _tube_bulbs_mesh: ArrayMesh = null
static var _lamp_cage_mesh: ArrayMesh = null
static var _lamp_base_mesh: CylinderMesh = null
static var _lamp_dome_mesh: SphereMesh = null
static var _lamp_rotor_mesh: BoxMesh = null


static func release_campaign_caches() -> void:
	_tube_housing_mesh = null
	_tube_bulbs_mesh = null
	_lamp_cage_mesh = null
	_lamp_base_mesh = null
	_lamp_dome_mesh = null
	_lamp_rotor_mesh = null


# ---- build -----------------------------------------------------------------------------------------------------------

func build_world() -> void:
	staged_complete = true
	_begin_build()
	_load_campaign_assets()
	_setup_environment()
	for step: Array in chapter.build_steps(self):
		(step[1] as Callable).call()
	_finish_build()
	build_navigation()


## Fast Title-first staged build (Desktop non-deterministic boot): builds ONLY the rooms visible on the
## Title Screen so the live interactive Title Screen appears in < 400 ms, then finishes remaining rooms
## silently 1 step per frame while sitting on the 60 FPS Title Screen (or synchronously on Play click).
func build_world_title_stage() -> bool:
	_begin_build()
	if not chapter.has_method("supports_title_staged_build") or not bool(chapter.call("supports_title_staged_build")):
		_load_campaign_assets()
		_setup_environment()
		for step: Array in chapter.build_steps(self):
			(step[1] as Callable).call()
		_finish_build()
		build_navigation()
		staged_complete = true
		return false
	staged_complete = false
	early_staged_complete = false
	_deep_glbs_scanned = false
	_staged_batched_rooms.clear()
	_staged_pending_glbs.clear()
	_staged_materials_partial = false
	_staged_glbs_queued = false
	_deferred_title_props.clear()
	_deferred_title_decals.clear()
	_load_campaign_assets_staged()
	_setup_environment()
	chapter.call("build_title_stage", self)
	var title_rooms: Array[String] = ["cell04", "row"]
	var shared_title := _split_shared(["cell04", "row", "gallery"])
	for rk in title_rooms:
		var g: Node3D = rooms[rk]
		_merge_clustered(g)
		_limit_small_props(g)
		_staged_batched_rooms[rk] = true
	for sg: Node3D in shared_title:
		_merge_clustered(sg)
		_limit_small_props(sg)
	_optimize_lights_recursive(self)
	apply_graphics_toggles()
	_collect_portal_items()
	_staged_steps = chapter.call("remaining_build_steps", self)
	_staged_step_idx = 0
	return true


## Prepares Holding Cell 04 + Solitary Row + nav_ch1.res immediately from pack_ch1 alone so Web Chapter 1
## can start with zero delay while rooms past the closed Gallery door stream silently from pack_ch1_deep.
func ensure_early_ch1_ready() -> void:
	if early_staged_complete or staged_complete:
		return
	if _staged_materials_partial:
		_ensure_remaining_campaign_materials()
	if not _deferred_title_props.is_empty():
		var dprops := _deferred_title_props
		_deferred_title_props = []
		for dp: Dictionary in dprops:
			var rm := dp["room"] as Node3D
			if rm != null and is_instance_valid(rm):
				var placed := prop(rm, str(dp["key"]), dp["pos"] as Vector3, float(dp["yaw"]), dp["scl"] as Vector3, dp["col"] as Vector3, dp["tilt"] as Vector3)
				if placed != null:
					_limit_small_props(placed)
	if not _deferred_title_decals.is_empty():
		var ddecs := _deferred_title_decals
		_deferred_title_decals = []
		for dd: Dictionary in ddecs:
			var rm := dd["room"] as Node3D
			if rm != null and is_instance_valid(rm):
				decal(rm, dd["pos"] as Vector3, dd["normal"] as Vector3, dd["size"] as Vector2, str(dd["tex_path"]), dd["tint"] as Color, float(dd["roll"]), float(dd["rough"]))
	if chapter and chapter.has_method("build_early_fittings"):
		chapter.call("build_early_fittings", self)
	if nav_region == null:
		build_navigation()
	_collect_portal_items()
	early_staged_complete = true


## Advances the staged world build by one micro-step (one hidden room or finish pass). Returns true when complete.
## `max_glbs_per_step > 0` paces GLB decoding across frames (used on WebGL2 Title idle so the Title stays 60 FPS).
func advance_staged_build(max_glbs_per_step: int = 0) -> bool:
	if staged_complete:
		return true
	if _staged_materials_partial:
		_ensure_remaining_campaign_materials()
		return false
	if not _staged_glbs_queued:
		_staged_glbs_queued = true
		var seen: Dictionary = {}
		for gname: String in chapter.glb_list():
			var gp := "res://assets/models/%s.glb" % gname
			if seen.has(gp) or not ResourceLoader.exists(gp):
				continue
			seen[gp] = true
			if not glbs.has(gname):
				_staged_pending_glbs.append([gname, gp])
	if not _staged_pending_glbs.is_empty():
		if max_glbs_per_step > 0 and _staged_pending_glbs.size() > max_glbs_per_step:
			for _gi in range(max_glbs_per_step):
				var item: Array = _staged_pending_glbs.pop_front()
				glbs[str(item[0])] = TextureDedup.claim(str(item[1]))
			return false
		var pending := _staged_pending_glbs
		_staged_pending_glbs = []
		for item: Array in pending:
			glbs[str(item[0])] = TextureDedup.claim(str(item[1]))
		return false
	if not _deferred_title_props.is_empty():
		var dprops := _deferred_title_props
		_deferred_title_props = []
		for dp: Dictionary in dprops:
			var rm := dp["room"] as Node3D
			if rm != null and is_instance_valid(rm):
				var placed := prop(rm, str(dp["key"]), dp["pos"] as Vector3, float(dp["yaw"]), dp["scl"] as Vector3, dp["col"] as Vector3, dp["tilt"] as Vector3)
				if placed != null:
					_limit_small_props(placed)
		return false
	if not _deferred_title_decals.is_empty():
		var ddecs := _deferred_title_decals
		_deferred_title_decals = []
		for dd: Dictionary in ddecs:
			var rm := dd["room"] as Node3D
			if rm != null and is_instance_valid(rm):
				decal(rm, dd["pos"] as Vector3, dd["normal"] as Vector3, dd["size"] as Vector2, str(dd["tex_path"]), dd["tint"] as Color, float(dd["roll"]), float(dd["rough"]))
		return false
	# Web 5-pack split: rooms past closed d_gallery (Gallery..Vestibule) require pack_ch1_deep!
	# While ch1_deep is still streaming in the background (~1.5s), finalize early Cell 04 + Solitary Row + nav_ch1.res.
	var missing_deep := (OS.has_feature("web") and not WebPackManager.is_mounted("ch1_deep")) \
		or (chapter_id == "ch1_oubliette" and not ResourceLoader.exists("res://assets/models/prop_campaign_winch.glb"))
	if missing_deep:
		ensure_early_ch1_ready()
		return false
	# Once pack_ch1_deep mounts, queue any deep GLBs that were unavailable during the initial scan!
	if not _deep_glbs_scanned and (OS.has_feature("web") or early_staged_complete):
		_deep_glbs_scanned = true
		for gname2: String in chapter.glb_list():
			if glbs.has(gname2):
				continue
			var gp2 := "res://assets/models/%s.glb" % gname2
			if ResourceLoader.exists(gp2):
				_staged_pending_glbs.append([gname2, gp2])
		if not _staged_pending_glbs.is_empty():
			return false
	if _staged_step_idx < _staged_steps.size():
		var step: Array = _staged_steps[_staged_step_idx]
		_staged_step_idx += 1
		(step[1] as Callable).call()
		return false
	_finish_staged_build()
	return true


## Finishes all remaining staged world steps synchronously (called if the player clicks Play before idle preload finishes).
func finish_staged_build_now() -> void:
	var missing_deep := (OS.has_feature("web") and not WebPackManager.is_mounted("ch1_deep")) \
		or (chapter_id == "ch1_oubliette" and not ResourceLoader.exists("res://assets/models/prop_campaign_winch.glb"))
	if missing_deep:
		ensure_early_ch1_ready()
		return
	while not staged_complete:
		advance_staged_build()


func _load_campaign_assets_staged() -> void:
	var ch1_pack_present := ResourceLoader.exists("res://assets/models/prop_gurney.glb") \
		and ResourceLoader.exists("res://assets/textures/campaign_steel_albedo.jpg")
	if not ch1_pack_present:
		# Ultra-Slim Web Title-Boot pack (index.<hash>.pck alone): build ONLY Cell 04 / Solitary Row materials!
		# Remaining materials (mud/steel/wood) & Ch1 props load smoothly the moment pack_ch1.<hash>.pck mounts.
		_staged_materials_partial = true
		_staged_glbs_queued = false
		_build_campaign_materials(true)
		return
	_staged_glbs_queued = true
	var title_glbs: Array = chapter.call("title_glb_list")
	var title_set: Dictionary = {}
	for tg: String in title_glbs:
		title_set[tg] = true
	var seen_paths: Dictionary = {}
	# Prefetch all shared textures + all chapter GLBs + hero props across worker threads immediately!
	if not OS.has_feature("web"):
		for tp: String in _CAMPAIGN_TEX_PREFETCH:
			TextureDedup.prefetch(tp)
	var title_pending: Array[Array] = []
	for gname: String in chapter.glb_list():
		var gp := "res://assets/models/%s.glb" % gname
		if seen_paths.has(gp) or not ResourceLoader.exists(gp):
			continue
		seen_paths[gp] = true
		if not OS.has_feature("web"):
			TextureDedup.prefetch(gp, "PackedScene")
		if title_set.has(gname):
			title_pending.append([gname, gp])
		else:
			_staged_pending_glbs.append([gname, gp])
	if not OS.has_feature("web"):
		var hero_kinds: Array = CHAPTER_HERO_PREFETCH.get(chapter_id, [])
		for hk: String in hero_kinds:
			var hp_path := str(HERO_PROP_GLBS.get(hk, ""))
			if hp_path != "" and not seen_paths.has(hp_path):
				seen_paths[hp_path] = true
				TextureDedup.prefetch(hp_path, "PackedScene")
	# Build shared materials while title GLBs decode in parallel, then claim ONLY the 6 tiny Title GLBs!
	_build_campaign_materials(false)
	for item: Array in title_pending:
		glbs[str(item[0])] = TextureDedup.claim(str(item[1]))


func _finish_staged_build() -> void:
	if staged_complete:
		return
	var rem_keys: Array[String] = []
	var batched: Array = []
	for k: String in rooms:
		if not _staged_batched_rooms.has(k):
			rem_keys.append(k)
			batched.append(rooms[k])
	batched.append_array(_split_shared(rem_keys))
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
	glbs.clear()
	_glb_compact_cache.clear()
	_compacted_props.clear()
	_decal_mats.clear()
	_staged_steps.clear()
	_staged_batched_rooms.clear()
	early_staged_complete = true
	staged_complete = true
	if nav_region == null or not nav_loaded_from_disk:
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


const CHAPTER_HERO_PREFETCH := {
	"ch1_oubliette": ["valve", "medkit", "tape_deck", "breaker"],
	"ch2_cellblock": ["tape_deck", "medkit", "radio", "gun_rack"],
	"ch3_cold_storage": ["radio", "medkit", "tape_deck", "valve", "breaker"],
	"ch4_plant": ["generator", "furnace", "tape_deck", "valve", "breaker", "turbine"],
	"ch5_surface": ["radio", "gun_rack", "medkit", "tape_deck", "flare_crate"],
}

const _CAMPAIGN_TEX_PREFETCH := [
	"res://shaders/arch_weathered.gdshader",
	"res://assets/textures/brick_vault_albedo.jpg",
	"res://assets/textures/brick_vault_normal.jpg",
	"res://assets/textures/brick_vault_rough.jpg",
	"res://assets/textures/brick_vault_ao.jpg",
	"res://assets/textures/brick_vault_disp.jpg",
	"res://assets/textures/plaster_smooth_albedo.jpg",
	"res://assets/textures/plaster_smooth_normal.jpg",
	"res://assets/textures/plaster_smooth_rough.jpg",
	"res://assets/textures/plaster_smooth_ao.jpg",
	"res://assets/textures/concrete_rubble_albedo.jpg",
	"res://assets/textures/concrete_rubble_normal.jpg",
	"res://assets/textures/concrete_rubble_rough.jpg",
	"res://assets/textures/concrete_rubble_ao.jpg",
	"res://assets/textures/tunnel_rubble_albedo.jpg",
	"res://assets/textures/tunnel_rubble_normal.jpg",
	"res://assets/textures/tunnel_rubble_rough.jpg",
	"res://assets/textures/tunnel_rubble_ao.jpg",
	"res://assets/textures/mud_rocks_albedo.jpg",
	"res://assets/textures/mud_rocks_normal.jpg",
	"res://assets/textures/mud_rocks_rough.jpg",
	"res://assets/textures/mud_rocks_ao.jpg",
	"res://assets/textures/metal_tactical_albedo.jpg",
	"res://assets/textures/metal_tactical_normal.jpg",
	"res://assets/textures/metal_tactical_rough.jpg",
	"res://assets/textures/metal_tactical_ao.jpg",
	"res://assets/textures/timber_weathered_albedo.jpg",
	"res://assets/textures/timber_weathered_normal.jpg",
	"res://assets/textures/timber_weathered_rough.jpg",
	"res://assets/textures/timber_weathered_ao.jpg",
	"res://assets/textures/campaign_steel_albedo.jpg",
	"res://assets/textures/campaign_steel_normal.jpg",
	"res://assets/textures/campaign_steel_orm.jpg",
	"res://assets/textures/cabin_plank_albedo.jpg",
]


func _batch_span() -> float:
	# Clustered Forward+ has no 8-lights-per-mesh cap: merge whole room walls/floors/vaults per material (3x fewer draws!)
	return BATCH_SPAN if (OS.has_feature("web") or _is_compat_renderer()) else 48.0


func _load_campaign_assets() -> void:
	var list: Array = chapter.glb_list()
	if not OS.has_feature("web"):
		var pending: Array[Array] = []
		var seen_paths: Dictionary = {}
		# Kick off all campaign material textures in parallel on worker threads before blocking on GLBs
		for tp: String in _CAMPAIGN_TEX_PREFETCH:
			TextureDedup.prefetch(tp)
		for gname: String in list:
			var gp := "res://assets/models/%s.glb" % gname
			if seen_paths.has(gp) or not ResourceLoader.exists(gp):
				continue
			seen_paths[gp] = true
			TextureDedup.prefetch(gp, "PackedScene")
			pending.append([gname, gp])
		# Parallel-prefetch this chapter's hero props in the background so room builders never stall sequentially!
		var hero_kinds: Array = CHAPTER_HERO_PREFETCH.get(chapter_id, [])
		for hk: String in hero_kinds:
			var hp_path := str(HERO_PROP_GLBS.get(hk, ""))
			if hp_path != "" and not seen_paths.has(hp_path):
				seen_paths[hp_path] = true
				TextureDedup.prefetch(hp_path, "PackedScene")
		for item: Array in pending:
			glbs[str(item[0])] = TextureDedup.claim(str(item[1]))
	else:
		for gname: String in list:
			var gp := "res://assets/models/%s.glb" % gname
			if ResourceLoader.exists(gp):
				glbs[gname] = load(gp)
	_build_campaign_materials()


## The shared campaign set (the snow, foliage and parquet sets stay unloaded, which keeps video memory low).
## When `title_only` is true (Web Title-Boot pack before pack_ch1 mounts), skips mud/steel/wood (unused in Cell 04/Row).
func _build_campaign_materials(title_only := false) -> void:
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
	var web_tri := OS.has_feature("web")
	mats["metal"] = _make_pbr("metal_tactical", 0.48, 0.78, Color(0.42, 0.43, 0.44), Vector3(1.0, 1.0, 1.0), 1.25, web_tri)
	mats["rust"] = _make_pbr("metal_tactical", 0.76, 0.52, Color(0.36, 0.25, 0.17), Vector3(1.6, 1.6, 1.6), 1.6, true)
	mats["iron"] = _make_pbr("metal_tactical", 0.60, 0.70, Color(0.22, 0.20, 0.18), Vector3(1.3, 1.3, 1.3), 1.7, true)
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
	var brass := _make_pbr("metal_tactical", 0.34, 0.92, Color(0.78, 0.58, 0.24), Vector3(3.0, 3.0, 3.0), 0.8, web_tri)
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
			["slabfloor", "stone"], ["metal", "metal"], ["rust", "metal"], ["iron", "metal"], ["planks", "wood"],
			["brass", "metal"], ["water", "water"]]:
		(mats[pair[0]] as Material).set_meta(&"surface", pair[1])
	if not title_only:
		_ensure_remaining_campaign_materials()


func _ensure_remaining_campaign_materials() -> void:
	_staged_materials_partial = false
	if not mats.has("mud"):
		mats["mud"] = _make_weathered("mud_rocks", Color(0.55, 0.52, 0.46), 0.46, 1.1, 2.2, 0.70, 0.40, 0.30, 0.80, 0.0, false)
		(mats["mud"] as Material).set_meta(&"surface", "stone")
	if not mats.has("steel"):
		mats["steel"] = _make_painted_steel()
		(mats["steel"] as Material).set_meta(&"surface", "metal")
	if not mats.has("wood"):
		mats["wood"] = _make_pbr("timber_weathered", 0.86, 0.0, Color(0.56, 0.48, 0.38), Vector3(1.4, 1.4, 1.4), 1.5, true)
		(mats["wood"] as Material).set_meta(&"surface", "wood")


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
		if mi.mesh == null or mi.skin != null:
			return
		if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).get_blend_shape_count() > 0:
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
		tools[mat] = {"items": [], "source": null}
	for n2 in meshes:
		var part := n2 as MeshInstance3D
		var xf := Transform3D.IDENTITY
		var q: Node3D = part
		while q != inst:
			xf = q.transform * xf
			q = q.get_parent() as Node3D
		for s2 in part.mesh.get_surface_count():
			var entry: Dictionary = tools[part.get_active_material(s2)]
			(entry["items"] as Array).append({"mesh": part.mesh, "surface": s2, "xf": xf})
			if entry["source"] == null:
				entry["source"] = part
	for mat2: Material in tools:
		var src := tools[mat2]["source"] as MeshInstance3D
		var out := MeshInstance3D.new()
		out.name = "Welded"
		out.mesh = FastMeshBatch.merge_items(tools[mat2]["items"] as Array)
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
	var spec: Dictionary = chapter.environment()
	var outdoor := bool(spec.get("outdoor", false))
	_skip_sky_on_setup = not outdoor
	super._setup_environment()
	var env := world_env.environment
	if outdoor:
		env.background_mode = Environment.BG_SKY
		env.ambient_light_sky_contribution = float(spec.get("sky_ambient", 0.35))
		env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY if not _is_compat_renderer() else Environment.REFLECTION_SOURCE_DISABLED
	else:
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.0, 0.0, 0.0)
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
	# Release source PackedScenes & temporary prop compaction tables now that geometry is built (frees RAM/VRAM!)
	glbs.clear()
	_glb_compact_cache.clear()
	_compacted_props.clear()
	_decal_mats.clear()


## Moves every piece that reaches into a second room into a group for that set of rooms (before batching, so no batch
## mixes shared and private stonework). Without this a boundary wall vanishes whenever its owner room is culled.
func _split_shared(room_keys: Array = []) -> Array:
	var groups := {} # "a_b" -> Node3D
	var scan_keys: Array = rooms.keys() if room_keys.is_empty() else room_keys
	for key: String in scan_keys:
		if not rooms.has(key):
			continue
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
	if node is GeometryInstance3D and node.get_child_count() == 0:
		return node.global_transform * (node as GeometryInstance3D).get_aabb()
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
	var span := _batch_span()
	for e: Dictionary in found:
		var box: AABB = e["box"]
		var list: Array = clusters.get_or_add(e["key"], [])
		var best: Dictionary = {}
		var best_growth := INF
		for c: Dictionary in list:
			var merged: AABB = (c["box"] as AABB).merge(box)
			if merged.size.x > span or merged.size.z > span:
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
	var merged_originals: Array[MeshInstance3D] = []
	for key: String in clusters:
		for c2: Dictionary in clusters[key]:
			var items: Array = c2["items"]
			if items.size() == 1:
				var sole := (items[0]["mi"] as MeshInstance3D)
				sole.set_meta("batched", true)
				continue
			var batch_items: Array[Dictionary] = []
			batch_items.resize(items.size())
			for bi in items.size():
				var item: Dictionary = items[bi]
				var mi_i := item["mi"] as MeshInstance3D
				batch_items[bi] = {"mesh": mi_i.mesh, "surface": 0, "xf": item["xf"]}
				merged_originals.append(mi_i)
			var first: Dictionary = items[0]
			var src := first["mi"] as MeshInstance3D
			var casts := items.any(func(item: Dictionary) -> bool: return bool(item["shadow"]))
			var out := MeshInstance3D.new()
			out.name = "MergedKit"
			out.set_meta("batched", true)
			out.mesh = FastMeshBatch.merge_items(batch_items)
			out.material_override = first["mat"]
			out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if src.visibility_range_end > 0.0:
				out.visibility_range_end = src.visibility_range_end
				out.visibility_range_end_margin = src.visibility_range_end_margin
				out.visibility_range_fade_mode = src.visibility_range_fade_mode
			root.add_child(out)
	for done: MeshInstance3D in merged_originals:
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
		if mi.mesh == null:
			continue
		var size := (mi.global_transform * mi.mesh.get_aabb()).size
		var mx := maxf(size.x, maxf(size.y, size.z))
		# Tiny fittings (< 28 cm: diodes, lenses, bezels, switches, latches) cast no readable shadow at 2048px atlas
		if mx < 0.28 and mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.has_meta("batched") or mi.visibility_range_end > 0.0:
			continue
		if mx > SMALL_PROP_SIZE:
			continue
		var mat := mi.get_active_material(0) as BaseMaterial3D
		if mat != null and mat.emission_enabled:
			continue
		var q := mi.get_parent()
		# a hero prop fades all its parts together (hero_prop) or none of them
		while q != root and not q is CampaignDoor and not q is HeroProp:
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
	var bays := maxi(1, ceili((hi - lo) / _batch_span() - 0.001))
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
	var canon_path := TextureDedup.canonical_path(tex_path)
	if not staged_complete and not ResourceLoader.exists(canon_path):
		_deferred_title_decals.append({"room": g, "pos": pos, "normal": normal, "size": size, "tex_path": tex_path, "tint": tint, "roll": roll, "rough": rough})
		return null
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size
	mi.mesh = qm
	var dkey := "%s|%s|%.2f" % [canon_path, tint.to_html(), rough]
	var m: StandardMaterial3D = _decal_mats.get(dkey)
	if m == null:
		m = StandardMaterial3D.new()
		m.albedo_texture = load(canon_path)
		m.albedo_color = tint
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = rough
		m.metallic_specular = 0.3
		var nrm := canon_path.replace(".png", "_normal.png")
		if nrm != canon_path and ResourceLoader.exists(nrm):
			m.normal_enabled = true
			m.normal_texture = load(TextureDedup.canonical_path(nrm))
		_decal_mats[dkey] = m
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
	if not glbs.has(key) and not _compacted_props.has(key) and not staged_complete:
		if not ResourceLoader.exists("res://assets/models/%s.glb" % key):
			_deferred_title_props.append({"room": g, "key": key, "pos": pos, "yaw": yaw, "scl": scl, "col": col, "tilt": tilt})
			return null
	if _compacted_props.has(key):
		var cached: Array = _compacted_props[key]
		if not cached.is_empty():
			var holder := Node3D.new()
			holder.name = key
			holder.position = pos
			holder.rotation = Vector3(tilt.x, yaw, tilt.z)
			holder.scale = scl
			for part: Dictionary in cached:
				var mi := MeshInstance3D.new()
				mi.name = "Welded"
				mi.mesh = part["mesh"] as Mesh
				if part["mat"] != null:
					mi.material_override = part["mat"] as Material
				mi.transform = part["xf"] as Transform3D
				mi.cast_shadow = int(part["cast_shadow"]) as GeometryInstance3D.ShadowCastingSetting
				mi.visibility_range_end = float(part["vis_end"])
				mi.visibility_range_end_margin = float(part["vis_margin"])
				mi.visibility_range_fade_mode = int(part["vis_fade"]) as GeometryInstance3D.VisibilityRangeFadeMode
				holder.add_child(mi)
			holder.set_meta(&"static_prop", true)
			g.add_child(holder)
			if col != Vector3.ZERO:
				var surf := _infer_surface_from_key(key)
				var sb := StaticBody3D.new()
				sb.collision_layer = 1
				sb.set_meta(&"surface", surf)
				sb.set_meta(&"surface_type", "concrete" if surf in ["brick", "stone", "plaster"] else surf)
				var cs := CollisionShape3D.new()
				var sh := BoxShape3D.new()
				sh.size = col
				cs.shape = sh
				cs.position = Vector3(0, col.y * 0.5, 0)
				sb.add_child(cs)
				holder.add_child(sb)
			return holder
	var inst := _add_glb(g, key, pos, Vector3(tilt.x, yaw, tilt.z), scl, col)
	if inst != null:
		TextureDedup.dedup_subtree(inst)
		compact(inst)
		inst.set_meta(&"static_prop", true) # never moves: its parts may join the stone batches
		# Cache pure-visual compacted GLBs so repeat placements reuse the exact welded ArrayMeshes (0 SurfaceTool cost!)
		if not _compacted_props.has(key):
			var has_non_mesh := false
			for ch in inst.find_children("*", "", true, false):
				if ch is CollisionObject3D or ch is Light3D or ch is AnimationPlayer or ch is Skeleton3D:
					has_non_mesh = true
					break
			var entries: Array = []
			if not has_non_mesh:
				var meshes := inst.find_children("*", "MeshInstance3D", true, false)
				if inst is MeshInstance3D:
					meshes.append(inst)
				for mn in meshes:
					var mi := mn as MeshInstance3D
					if mi.mesh == null or mi.skin != null or mi.mesh.get_blend_shape_count() > 0:
						entries.clear()
						break
					var xf := Transform3D.IDENTITY
					var q: Node3D = mi
					while q != null and q != inst:
						xf = q.transform * xf
						q = q.get_parent() as Node3D
					var mat: Material = mi.material_override
					if mat == null and mi.mesh.get_surface_count() == 1:
						mat = mi.get_active_material(0)
					entries.append({
						"mesh": mi.mesh, "mat": mat, "xf": xf,
						"cast_shadow": int(mi.cast_shadow),
						"vis_end": mi.visibility_range_end,
						"vis_margin": mi.visibility_range_end_margin,
						"vis_fade": int(mi.visibility_range_fade_mode),
					})
			_compacted_props[key] = entries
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
	if OS.has_feature("web"):
		# Collapse emissive fixtures/beacons into the exact same triplanar StandardMaterial3D shader as iron/rust/metal!
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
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
	it.world = self
	room(room_id).add_child(it)
	items[it.item_id] = it
	if it.item_kind == "glass_case":
		_make_glass_case(room_id, spec)
	for hp: HeroProp in heroes.values():
		if hp.item_id == it.item_id:
			link_hero(it.item_id, hp)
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
		compact(leaf)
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


func _ensure_tube_meshes() -> void:
	if _tube_housing_mesh != null and _tube_bulbs_mesh != null:
		return
	var hm := ArrayMesh.new()
	# Surface 0: steel tray
	var bm_tray := BoxMesh.new(); bm_tray.size = Vector3(1.30, 0.045, 0.22)
	FastMeshBatch.merge_pairs_into(hm, [[bm_tray, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.035, 0.0))]])
	# Surface 1: 2 metal reflectors
	var bm_ref := BoxMesh.new(); bm_ref.size = Vector3(1.26, 0.006, 0.06)
	var p_metal: Array = []
	for tilt: float in [-1.0, 1.0]:
		p_metal.append([bm_ref, Transform3D(Basis.from_euler(Vector3(tilt * 0.55, 0.0, 0.0)), Vector3(0.0, 0.0, tilt * 0.095))])
	FastMeshBatch.merge_pairs_into(hm, p_metal)
	# Surface 2: 2 iron end blocks + 2 iron hanger rods
	var bm_end := BoxMesh.new(); bm_end.size = Vector3(0.055, 0.055, 0.17)
	var cm_hang := CylinderMesh.new(); cm_hang.top_radius = 0.006; cm_hang.bottom_radius = 0.006; cm_hang.height = 0.14; cm_hang.radial_segments = 8; cm_hang.rings = 1
	var p_iron: Array = []
	for end: float in [-1.0, 1.0]:
		p_iron.append([bm_end, Transform3D(Basis.IDENTITY, Vector3(end * 0.625, -0.008, 0.0))])
		p_iron.append([cm_hang, Transform3D(Basis.IDENTITY, Vector3(end * 0.45, 0.12, 0.0))])
	FastMeshBatch.merge_pairs_into(hm, p_iron)
	# Surface 3: 5 rust wire-guard rods
	var cm_cross := CylinderMesh.new(); cm_cross.top_radius = 0.004; cm_cross.bottom_radius = 0.004; cm_cross.height = 0.2; cm_cross.radial_segments = 8; cm_cross.rings = 1
	var b_back := Basis(Quaternion(Vector3.UP, Vector3.BACK))
	var p_rust: Array = []
	for k in 4:
		p_rust.append([cm_cross, Transform3D(b_back, Vector3(-0.42 + 0.28 * k, -0.045, 0.0))])
	var cm_long := CylinderMesh.new(); cm_long.top_radius = 0.004; cm_long.bottom_radius = 0.004; cm_long.height = 1.22; cm_long.radial_segments = 8; cm_long.rings = 1
	p_rust.append([cm_long, Transform3D(Basis(Quaternion(Vector3.UP, Vector3.RIGHT)), Vector3(0.0, -0.047, 0.0))])
	FastMeshBatch.merge_pairs_into(hm, p_rust)
	_tube_housing_mesh = hm
	# Merged 2-tube breakable mesh (preserves exact 1.18m x 0.118m x 0.034m AABB for CampaignFixture._lamp_kind!)
	var cm_tube := CylinderMesh.new(); cm_tube.top_radius = 0.017; cm_tube.bottom_radius = 0.017; cm_tube.height = 1.18; cm_tube.radial_segments = 8; cm_tube.rings = 1
	var b_right := Basis(Quaternion(Vector3.UP, Vector3.RIGHT))
	var p_tubes: Array = []
	for tilt2: float in [-1.0, 1.0]:
		p_tubes.append([cm_tube, Transform3D(b_right, Vector3(0.0, -0.012, tilt2 * 0.042))])
	_tube_bulbs_mesh = FastMeshBatch.merge_pairs(p_tubes)


## A two-tube fluorescent batten hung just under the ceiling: steel tray, end blocks, bare tubes, wire guard.
## Merged from 14 nodes (26 draws w/ shadows) into 2 shared meshes (5 draws, 0 shadows) with 100% identical geometry!
func _build_tube(f: CampaignFixture, g: Dictionary) -> void:
	_ensure_tube_meshes()
	var color: Color = g.get("color", Color(0.80, 0.90, 1.0))
	var tube_mat := emissive(color, 2.2)
	var housing := MeshInstance3D.new()
	housing.name = "BattenHousing"
	housing.mesh = _tube_housing_mesh
	housing.set_surface_override_material(0, mats["steel"])
	housing.set_surface_override_material(1, mats["metal"])
	housing.set_surface_override_material(2, mats["iron"])
	housing.set_surface_override_material(3, mats["rust"])
	housing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	housing.visibility_range_end = 34.0
	f.add_child(housing)
	var tubes := MeshInstance3D.new()
	tubes.name = "BattenTubes"
	tubes.mesh = _tube_bulbs_mesh
	tubes.material_override = tube_mat
	tubes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tubes.visibility_range_end = 34.0
	f.add_child(tubes)
	f.hide_on_break.append(tubes) # the glass is gone once shot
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


func _ensure_lamp_head_meshes() -> void:
	if _lamp_cage_mesh != null:
		return
	var cm_base := CylinderMesh.new()
	cm_base.top_radius = 0.085; cm_base.bottom_radius = 0.085; cm_base.height = 0.04; cm_base.radial_segments = 8; cm_base.rings = 1
	_lamp_base_mesh = cm_base
	var sm := SphereMesh.new()
	sm.radius = 0.062; sm.height = 0.062; sm.is_hemisphere = true; sm.radial_segments = 16; sm.rings = 6
	_lamp_dome_mesh = sm
	var bm_rot := BoxMesh.new()
	bm_rot.size = Vector3(0.05, 0.04, 0.004)
	_lamp_rotor_mesh = bm_rot
	var cage_parts: Array = []
	var cm_v := CylinderMesh.new(); cm_v.top_radius = 0.0045; cm_v.bottom_radius = 0.0045; cm_v.height = 0.085; cm_v.radial_segments = 8; cm_v.rings = 1
	for k in 4:
		var a := TAU * float(k) / 4.0 + PI * 0.25
		cage_parts.append([cm_v, Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.074, -0.08, sin(a) * 0.074))])
	var cm_r := CylinderMesh.new(); cm_r.top_radius = 0.0042; cm_r.bottom_radius = 0.0042; cm_r.height = 0.058; cm_r.radial_segments = 8; cm_r.rings = 1
	for k2 in 8:
		var a2 := TAU * float(k2) / 8.0
		var tangent := Vector3(-sin(a2), 0.0, cos(a2)).normalized()
		cage_parts.append([cm_r, Transform3D(Basis(Quaternion(Vector3.UP, tangent)), Vector3(cos(a2) * 0.07, -0.12, sin(a2) * 0.07))])
	_lamp_cage_mesh = FastMeshBatch.merge_pairs(cage_parts)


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
## Welded cage + shared meshes: 15 nodes (28 draws w/ shadows) -> 4 draws, 0 shadows!
func _build_lamp_head(holder: Node3D, color: Color) -> Dictionary:
	_ensure_lamp_head_meshes()
	var mat := emissive(color, 1.8)
	var base := MeshInstance3D.new()
	base.mesh = _lamp_base_mesh
	base.material_override = mats["iron"]
	base.position = Vector3(0.0, -0.02, 0.0)
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(base)
	var dome := MeshInstance3D.new()
	dome.mesh = _lamp_dome_mesh
	dome.material_override = mat
	dome.position = Vector3(0.0, -0.04, 0.0)
	dome.rotation.x = PI
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(dome)
	var cage := MeshInstance3D.new()
	cage.mesh = _lamp_cage_mesh
	cage.material_override = mats["rust"]
	cage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(cage)
	var rotor := Node3D.new()
	rotor.position = Vector3(0.0, -0.07, 0.0)
	holder.add_child(rotor)
	var refl := MeshInstance3D.new()
	refl.mesh = _lamp_rotor_mesh
	refl.material_override = mats["metal"]
	refl.position = Vector3(0.0, 0.0, -0.022)
	refl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rotor.add_child(refl)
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
	for hid in heroes:
		(heroes[hid] as HeroProp).reset_state()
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
	# During partial Web early-Ch1 staging (Cell 04 + Solitary Row before pack_ch1_deep mounts),
	# accept the full-chapter nav_ch1.res directly without tripping the full-geometry fingerprint check.
	# Once all rooms finish in _finish_staged_build(), build_navigation() re-validates the full fingerprint.
	if nm != null and staged_complete and int(nm.get_meta("geo_sig", 0)) != _nav_signature():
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
	const DOOR_TRIM_PARTS := {"Ribs": true, "Seals": true, "Straps": true, "Bolt": true, "Ironwork": true}
	for door: Node in doors.values():
		for n in door.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if mi.mesh != null:
				# Thin trim hardware bolted flush to a solid shadow-casting door leaf casts no extra shadow beyond the leaf
				if DOOR_TRIM_PARTS.has(mi.name):
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_door_meshes.append(_shadow_record(mi))


func _shadow_record(mi: MeshInstance3D) -> Dictionary:
	var size := mi.get_aabb().size
	var mx := maxf(size.x, maxf(size.y, size.z))
	return {"mi": mi, "cast": mi.cast_shadow, "small": mx < SHADOW_MIN, "tiny": mx < 0.22}


## Give a mesh back its own shadow setting, or take it away where a shadow could not be seen. `away` is from the eye.
func _trim_shadow(item: Dictionary, away: float) -> void:
	var trim := (trim_far_shadows and (bool(item["small"]) or away > shadow_reach)) or bool(item.get("tiny", false)) or (away > 22.0)
	var want: int = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if trim else int(item["cast"])
	var mi := item["mi"] as MeshInstance3D
	if int(mi.cast_shadow) != want:
		mi.cast_shadow = want as GeometryInstance3D.ShadowCastingSetting


func _add_portal_items(group: Node3D, in_rooms: Array) -> void:
	for n in group.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		# doors, shrouds and hero-prop mechanisms move, or are replaced, during play
		var q: Node = mi
		var moves := false
		while q != group and q != null:
			moves = moves or q is CampaignDoor or q is CampaignShroud or q is CampaignGlassCase or q.has_meta(&"moving_part")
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


# ---- hero props ------------------------------------------------------------------------------------------------------

## The GLB of a hero-prop kind, loaded once (null while it is not imported).
func _hero_scene(kind: String) -> PackedScene:
	var path := str(HERO_PROP_GLBS.get(kind, ""))
	if path == "":
		push_warning("CampaignWorld: no hero prop of kind %s" % kind)
		return null
	var key := path.get_file().get_basename()
	if not glbs.has(key) or glbs[key] == null:
		glbs[key] = TextureDedup.claim(path) if ResourceLoader.exists(path) else null
	return glbs[key] as PackedScene


## A hero prop of `kind` under `g`, its origin at `pos` on the floor or wall it stands on, turned `yaw` about y. Returns
## null (and builds nothing) while its GLB is not imported, so the caller keeps its primitive stand-in. opts:
##   id        String   key in `heroes` (kind_N by default)
##   scale     float    uniform scale of the model; the moving parts scale with it
##   tilt      Vector3  extra x / z rotation (radians)
##   collider  Array    [[center, size], ...] boxes in prop space. They are nav_skip, so the chapter's baked navigation
##                      stays valid: place them only inside an existing collider's footprint or inside the 0.5 m band
##                      the bake already keeps clear around walls and solids
##   surf      String   surface of those boxes (metal)
##   item      String   the item this prop answers: using it throws / opens / plays / unlocks / lights the prop
##   active    bool     starting state (a breaker already on, a turbine already running)
##   fade      bool     false keeps a small prop drawn at any distance (a lit flare out in the open)
##   door_deg  float    breaker: angle of its door about the hinge (-158 folded back as authored, 0 shut)
##   ajar      Vector2  furnace: angles of its left / right doors (negative opens the left one, positive the right)
##   lines     Array    tape deck: further voice lines that still count as its tape playing
##   leak      bool     valve: its packing weeps a wisp of steam now and then, with a faint hiss
##   lid_deg   float    medkit: lid angle about its hinge (-108 laid open as authored, -55 ajar, 0 latched shut)
func hero_prop(g: Node3D, kind: String, pos: Vector3, yaw := 0.0, opts := {}) -> HeroProp:
	var scene := _hero_scene(kind)
	if scene == null:
		return null
	var hp := HeroProp.new()
	hp.kind = kind
	hp.hero_id = str(opts.get("id", "%s_%d" % [kind, heroes.size()]))
	hp.name = "Hero_" + hp.hero_id
	hp.set_meta(&"no_batch", true) # its parts move: never welded into the stone batches
	var tilt: Vector3 = opts.get("tilt", Vector3.ZERO)
	hp.position = pos
	hp.rotation = Vector3(tilt.x, yaw, tilt.z)
	var model := scene.instantiate() as Node3D
	model.name = "Model"
	model.scale = Vector3.ONE * float(opts.get("scale", 1.0))
	TextureDedup.dedup_subtree(model)
	_optimize_glb_meshes(model, str(HERO_PROP_GLBS[kind]).get_file().get_basename())
	hp.add_child(model)
	hp.model = model
	for part_name: String in HERO_PROP_PARTS.get(kind, []):
		var n := model.find_child(part_name, true, false) as Node3D
		if n == null:
			push_warning("CampaignWorld: hero prop %s has no part %s" % [kind, part_name])
			continue
		n.set_meta(&"moving_part", true)
		hp.parts[part_name] = n
		hp.rest[part_name] = n.transform
	var surf := str(opts.get("surf", "metal"))
	for b: Array in opts.get("collider", []):
		hp.add_box(b[0], b[1], surf)
	g.add_child(hp)
	hp.setup(opts, _is_compat_renderer())
	if bool(opts.get("fade", true)):
		_limit_hero_range(hp)
	heroes[hp.hero_id] = hp
	if opts.has("item"):
		link_hero(str(opts["item"]), hp)
	return hp


## Ties a hero prop to the item that drives it (either may be built first).
func link_hero(item_id: String, hp: HeroProp) -> void:
	hp.item_id = item_id
	if not items.has(item_id):
		return
	var it := items[item_id] as CampaignInteractable
	it.hero = hp
	hp.item = it
	hp.set_active(it.spent, false)


## A small hero prop fades out with the other small props, every part together; a big one is always drawn.
func _limit_hero_range(hp: HeroProp) -> void:
	var box := _visual_bounds(hp)
	if maxf(box.size.x, maxf(box.size.y, box.size.z)) > SMALL_PROP_SIZE:
		return
	for n in hp.find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).visibility_range_end = SMALL_PROP_RANGE + 4.0


## One placed hero prop: the GLB, handles to its moving parts and what drives them. A change of state animates when it
## happens in play and snaps on a checkpoint restore or chapter reset. Parts only ever turn (or slide a hair) about
## their authored pivots; lamps, sounds and effects are the prop's own.
class HeroProp extends Node3D:
	const TURBINE_REV := 2.2 # rev/s at speed
	const BREAKER_ON := -70.0 # lever degrees about x with the blades in the jaws
	const PILOT_LENS := 0.8 # the lit pilot lens's emission: amber-red on both renderers; at 1.2+ it goes salmon, at 3 white
	const PILOT_AT := Vector3(-0.215, 0.5, 0.1) # just over the roof lens (the GLB's PilotLamp, 0.446..0.479 high)
	const PILOT_GLOW := 0.45 # the lit lamp's steady red wash up the wall, Forward+
	const PILOT_GLOW_GL := 0.3 # ... gl_compatibility, which renders the same light hotter and redder
	const RACK_OPEN := -165.0 # lock bar degrees about x, swung up clear
	const FLARE_LID := -102.0 # lid degrees about x, open on its stays
	const FLARE_DROP := 0.18 # how far down its socket the flare sits before it is drawn
	const MEDKIT_OPEN := -108.0 # lid degrees about x, laid back open as authored
	## The kit's white enamel and linen as years of grime would leave them: as authored they clip to a white block under
	## the torch at arm's length, and the cross, the bottles and the inventory card are lost
	const MEDKIT_GRIME := Color(0.50, 0.48, 0.455)
	const DIAL_GLOW := 1.5 # the radio's backlit dial: a warm standby amber, Forward+
	const DIAL_GLOW_GL := 1.1 # ... gl_compatibility
	## The dial card darkened and its backlight warmed: lit and under the torch at once, the authored card washes white
	const DIAL_CARD := Color(0.30, 0.25, 0.19)
	const DIAL_AMBER := Color(1.0, 0.76, 0.26)
	const TX_LAMP_AT := Vector3(0.0696, 0.045, 0.1299) # the base of the transmit lamp's dome on the front panel
	const TX_LAMP_RADIUS := 0.0048 # a hair over the authored dome, which this lens covers
	const PULLEY_REV := 5.0 # generator at speed, rev/s
	const BEACON_REV := 1.5
	const BEACON_GLOW := 3.2 # the amber beacon's lens, Forward+
	const BEACON_GLOW_GL := 2.4
	const BEACON_AT := Vector3(0.3, 0.7, -0.13)
	const EXHAUST_AT := Vector3(-0.275, 0.66, -0.19)
	const PULL_SECONDS := 0.32 # the recoil starter's yank before the engine catches

	var kind := ""
	var hero_id := ""
	var model: Node3D = null
	## part name -> Node3D, and its authored transform
	var parts: Dictionary = {}
	var rest: Dictionary = {}
	var item_id := ""
	var item: CampaignInteractable = null
	## On / open / unlocked / running / played, by kind
	var active := false
	var initial_active := false
	## Tape deck: voice lines that are its tape (its item's own line always counts)
	var lines: Array = []
	var light: OmniLight3D = null
	## A thrown breaker's lit pilot lamp, washing the wall over the cabinet red for as long as it stays on
	var pilot: SpotLight3D = null
	## The part that glows (pilot lamp, VU card, strobe lens, coal bed), on its own copy of the material
	var glow: StandardMaterial3D = null
	var glow_base := 1.0
	var light_base := 1.0
	var _compat := false
	var _t := 0.0 # since the last change of state
	var _clock := 0.0 # ambient time; holds still while verification captures frames
	var _anim := false # a change of state made in play is still playing out
	var _rng := RandomNumberGenerator.new()
	var _ang := 0.0
	var _ang0 := 0.0
	var _vel := 0.0
	var _spin := 0.0
	var _next := 0.0
	var _mark := -1.0
	var _creep := 0.0
	var _kick := 0.0
	var _kick_len := 0.0
	var _fx_done := false
	var _beat := 1.0
	var _level := 0.0
	var _heard := 0.0
	var _ajar := Vector2(-16.0, 18.0)
	var _flame: Node3D = null
	var _leak := false
	## Radio: its transmit lamp's lens and the glow around it when lit. Generator: the beacon's sweeping amber beam.
	var _tx: StandardMaterial3D = null
	var _tx_halo: MeshInstance3D = null
	var _beam: SpotLight3D = null
	var _beacon_ang := 0.0

	func part(part_name: String) -> Node3D:
		return parts.get(part_name) as Node3D

	## A nav_skip collision box in prop space (see CampaignWorld.hero_prop).
	func add_box(center: Vector3, size: Vector3, surf: String) -> StaticBody3D:
		var sb := StaticBody3D.new()
		sb.name = "Collider"
		sb.collision_layer = 1
		sb.collision_mask = 0
		sb.set_meta(&"nav_skip", true)
		sb.set_meta(&"surface", surf)
		sb.set_meta(&"surface_type", surf)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		sb.add_child(cs)
		sb.position = center
		add_child(sb)
		return sb

	func setup(opts: Dictionary, compat: bool) -> void:
		process_mode = Node.PROCESS_MODE_PAUSABLE
		_compat = compat
		_rng.seed = hash(hero_id)
		_clock = _rng.randf_range(0.0, 20.0)
		initial_active = bool(opts.get("active", false))
		lines = opts.get("lines", [])
		_leak = bool(opts.get("leak", false))
		match kind:
			"breaker":
				var door := part("Door")
				if door != null and opts.has("door_deg"):
					var o: Vector3 = (rest["Door"] as Transform3D).origin
					rest["Door"] = Transform3D(Basis(Vector3.UP, deg_to_rad(float(opts["door_deg"]))), o)
					door.transform = rest["Door"]
				glow = _glow_part("PilotLamp", Color(1.0, 0.2, 0.08))
				light = _add_light(Vector3(-0.08, 0.34, 0.32), Color(1.0, 0.4, 0.18), 1.8)
				pilot = _add_pilot()
				_shadow_off(["PilotLamp"])
			"tape_deck":
				glow = _glow_part("Glow", Color(1.0, 0.8, 0.55))
				_shadow_off(["ReelL", "ReelR", "Glow"])
			"flare_crate":
				glow = _glow_part("StrobeLens", Color(1.0, 0.24, 0.14))
				light = _add_light(_tip_local() + Vector3(0.0, 0.12, 0.0), Color(1.0, 0.2, 0.09), 7.5)
				light.set_meta(&"keep_vol_fog", true)
				light.light_volumetric_fog_energy = 0.6
				light_base = 1.5 if compat else 2.1
				_build_flame()
				_shadow_off(["StrobeLens", "SignalFlare"])
			"furnace":
				glow = _own_material("EmberCore")
				glow_base = 1.15 if compat else 1.5
				_ajar = opts.get("ajar", _ajar)
			"gun_rack":
				_shadow_off(["Padlock"])
			"medkit":
				var lid := part("Lid")
				if lid != null:
					var hinge: Vector3 = (rest["Lid"] as Transform3D).origin
					var open_deg := float(opts.get("lid_deg", MEDKIT_OPEN))
					rest["Lid"] = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(open_deg)), hinge)
					lid.transform = rest["Lid"]
				_grime_model(MEDKIT_GRIME, 0.28)
			"radio":
				glow = _own_material("DialGlow")
				if glow != null:
					glow.emission_enabled = true
					glow.albedo_color = glow.albedo_color * DIAL_CARD
					glow.emission = DIAL_AMBER
				glow_base = DIAL_GLOW_GL if compat else DIAL_GLOW
				_build_tx_lamp()
				_shadow_off(["DialGlow"])
			"generator":
				glow = _own_material("Beacon")
				if glow != null:
					glow.emission_enabled = true
				glow_base = BEACON_GLOW_GL if compat else BEACON_GLOW
				_beam = _add_beacon_beam()
				_shadow_off(["Beacon"])
				# spun every rendered frame: interpolating them between physics ticks would only make them stutter
				for part_name: String in ["Pulley", "Beacon"]:
					var spun := part(part_name)
					if spun != null:
						spun.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		set_active(initial_active, false)

	## Changes state: animated when it happens in play (`live`), snapped otherwise (restore, reset, build).
	func set_active(on: bool, live := false) -> void:
		var changed := on != active
		active = on
		_t = 0.0
		_mark = -1.0
		_fx_done = false
		_anim = live and changed
		if _anim:
			_begin()
		else:
			_snap()
		set_process(true)

	func reset_state() -> void:
		_kick = 0.0
		set_active(initial_active, false)

	## Its item was used up (`live`: in play) or given back.
	func on_item_spent(v: bool, live: bool) -> void:
		set_active(v, live)

	## Tried while it will not give (a locked rack, a refused hand): it jolts in place.
	func rattle(strength := 1.0) -> void:
		_kick_len = 0.32 + 0.16 * strength
		_kick = _kick_len
		match kind:
			"gun_rack":
				_sound("keys", _part_pos("Padlock"), -15.0, 0.85)
			"breaker", "valve":
				_sound("clank", global_position, -18.0, 1.15)
			"tape_deck":
				_sound("tape", global_position, -18.0)
		set_process(true)

	## World position of the struck flare's tip (smoke and sparks come off it).
	func flare_tip() -> Vector3:
		return _part_pos("SignalFlare")

	func _process(delta: float) -> void:
		_t += delta
		var frozen := DestructibleProp.is_capture_frozen()
		if not frozen:
			_clock += delta
		if _kick > 0.0:
			_kick = maxf(0.0, _kick - delta)
		_tick(delta, frozen)
		if not _anim and _kick <= 0.0 and not _ambient():
			set_process(false)

	## Kinds that keep moving on their own in their present state.
	func _ambient() -> bool:
		match kind:
			"turbine", "furnace":
				return true
			"tape_deck":
				return not active or _spin > 0.0 # the standby lamp breathes until the tape has played
			"flare_crate":
				return active
			"valve":
				return _leak
			"radio":
				return true
			"generator":
				return active or _spin > 0.0
		return false

	func _begin() -> void:
		match kind:
			"valve":
				_ang0 = _ang
				_beat = 1.0
			"breaker":
				_vel = 0.0
			"turbine":
				if active:
					_sound("hum", _at(Vector3(1.4, 1.0, 0.0)), -7.0, 0.75)
					_sound("vent", _at(Vector3(-1.4, 2.4, -0.58)), -11.0, 0.9)
					_next = _clock
			"tape_deck":
				_heard = 0.0
				_level = 0.0
			"flare_crate":
				if active:
					_sound("clank", global_position, -10.0, 0.8)
			"gun_rack":
				if active:
					_sound("keys", _part_pos("Padlock"), -8.0)
			"generator":
				if active:
					_sound("ratchet", _at(Vector3(-0.38, 0.3, 0.05)), -6.0, 1.5) # the recoil cord ripped out
					_next = _clock + PULL_SECONDS + 0.1
		_tick(0.0, true)

	func _snap() -> void:
		match kind:
			"breaker":
				_ang = BREAKER_ON if active else 0.0
				_vel = 0.0
				if light != null:
					light.visible = false
			"valve":
				_ang = 0.0
				_next = _clock + _rng.randf_range(1.0, 4.0)
			"turbine":
				_spin = TAU * TURBINE_REV if active else 0.0
				_next = _clock + _rng.randf_range(0.5, 3.0)
			"tape_deck":
				_spin = 0.0
			"generator":
				_spin = TAU * PULLEY_REV if active else 0.0
				_next = _clock + _rng.randf_range(0.2, 1.2)
		_tick(0.0, true)

	func _tick(dt: float, frozen: bool) -> void:
		match kind:
			"breaker":
				_tick_breaker(dt)
			"valve":
				_tick_valve(dt, frozen)
			"tape_deck":
				_tick_tape(dt, frozen)
			"turbine":
				_tick_turbine(dt, frozen)
			"furnace":
				_tick_furnace(frozen)
			"flare_crate":
				_tick_flare(frozen)
			"gun_rack":
				_tick_rack()
			"radio":
				_tick_radio(frozen)
			"generator":
				_tick_generator(dt, frozen)

	# -- breaker: the hand leans on the detent, the blades snap into the jaws with an arc, bounce off the stop and settle;
	# the roof pilot lamp catches and stays lit
	func _tick_breaker(dt: float) -> void:
		var goal := BREAKER_ON if active else 0.0
		if _anim:
			var aim := goal
			if active and _t < 0.16:
				aim = -16.0 * _t / 0.16
			var steps := maxi(1, ceili(dt / 0.008))
			var h := dt / float(steps)
			for i in steps:
				_vel += (520.0 * (aim - _ang) - 26.0 * _vel) * h
				_ang += _vel * h
			if active and not _fx_done and _ang <= BREAKER_ON + 14.0:
				_fx_done = true
				_mark = _t
				_arc()
			var lamp_done := not active or (_mark >= 0.0 and _t - _mark > 1.05)
			if _t > 0.25 and absf(_ang - goal) < 0.05 and absf(_vel) < 0.5 and lamp_done:
				_ang = goal
				_vel = 0.0
				_anim = false
		var lever := part("Lever")
		if lever != null:
			var jig := 2.6 * _kick_wave(9.0)
			lever.transform = (rest["Lever"] as Transform3D) * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(_ang + jig)), Vector3.ZERO)
		if glow != null:
			var e := 0.03
			if active:
				e = PILOT_LENS
				if _anim:
					var since := _t - _mark
					if _mark < 0.0:
						e = 0.03
					elif since < 0.32:
						e = PILOT_LENS * 1.4 if fmod(since, 0.1) < 0.05 else 0.35 # the filament catches
			glow.emission_energy_multiplier = e
		if pilot != null:
			# on once the blades are home: it comes up as the arc's flash dies away, then holds
			var lit := active and (not _anim or _mark >= 0.0)
			pilot.visible = lit
			if lit:
				var age := (_t - _mark) if _anim else 9.0
				pilot.light_energy = (PILOT_GLOW_GL if _compat else PILOT_GLOW) * smoothstep(0.1, 0.9, age)
		if light != null:
			var age := _t - _mark
			var on := _anim and active and _mark >= 0.0 and age < 1.0
			light.visible = on
			if on:
				if age < 0.1:
					light.light_color = Color(0.72, 0.84, 1.0)
					light.light_energy = (2.0 if _compat else 2.6) * (1.0 - age / 0.1)
				else:
					light.light_color = Color(1.0, 0.32, 0.12)
					light.light_energy = 0.55 * (1.0 - (age - 0.1) / 0.9)

	func _arc() -> void:
		var out := global_transform.basis.z.normalized()
		_sparks(_at(Vector3(-0.04, 0.31, 0.16)), (out + Vector3.UP * 0.25).normalized())
		_sparks(_at(Vector3(0.1, 0.29, 0.15)), (out - global_transform.basis.x * 0.4).normalized())

	# -- valve: seized on its seat, it shudders, gives, and comes round in heaves against the packing; steam hisses
	# through the gland once it is open
	func _tick_valve(dt: float, frozen: bool) -> void:
		var jig := 0.0
		if _leak and not _anim and not frozen and _clock >= _next:
			_next = _clock + _rng.randf_range(5.0, 11.0)
			_weep()
		if _anim and active:
			if _t < 0.4:
				jig = sin(_t * 80.0) * 0.02 * (1.0 - _t / 0.4)
			else:
				var surge := fposmod((_t - 0.4) * 1.3, 1.0)
				if surge < _beat:
					_sound("ratchet", _part_pos("Wheel"), -11.0, _rng.randf_range(0.88, 1.04))
				_beat = surge
				var push := smoothstep(0.0, 0.22, surge) * (1.0 - smoothstep(0.5, 0.92, surge))
				_ang += (0.7 + 5.4 * push) * dt
				if _ang - _ang0 >= TAU * 1.25:
					_anim = false
					_ang = fposmod(_ang, TAU)
					_vent()
		elif _anim:
			_anim = false
		jig += 0.07 * _kick_wave(7.0)
		var wheel := part("Wheel")
		if wheel != null:
			wheel.transform = (rest["Wheel"] as Transform3D) * Transform3D(Basis(Vector3.BACK, _ang + jig), Vector3.ZERO)

	## A weeping gland: a thin wisp off the stem packing and a faint hiss, only when someone is near enough to notice.
	func _weep() -> void:
		if not _near(14.0):
			return
		var gland := _at(Vector3(0.0, 1.25, 0.3))
		_sound("vent", gland, -25.0, _rng.randf_range(1.35, 1.6))
		var out := (Vector3.UP + global_transform.basis.z * 0.8).normalized()
		_mist(gland + Vector3.UP * 0.04, out, Color(0.86, 0.88, 0.92, 0.24), 0.18)

	func _vent() -> void:
		var gland := _at(Vector3(0.0, 1.25, 0.24))
		_sound("vent", gland, -7.0, 1.1)
		var out := (Vector3.UP + global_transform.basis.z * 0.6).normalized()
		_mist(gland + Vector3.UP * 0.12, out, Color(0.86, 0.88, 0.92, 0.42), 0.55)
		_mist(_at(Vector3(0.0, 1.6, 0.08)), Vector3.UP, Color(0.86, 0.88, 0.92, 0.36), 0.4)

	# -- tape deck: the record-ready lamp breathes while it waits; playing, the reels turn (the full supply reel slower
	# than the take-up) and the VU card follows the voice
	func _tick_tape(dt: float, frozen: bool) -> void:
		var playing := false
		if _anim:
			playing = _tape_playing()
			if not playing:
				_anim = false
				_sound("tape", global_position, -17.0, 0.9)
		_spin = move_toward(_spin, 1.0 if playing else 0.0, dt * (4.0 if playing else 2.2))
		if not frozen:
			_ang = fposmod(_ang + _spin * dt, 100.0)
		var l := part("ReelL")
		if l != null:
			l.transform = (rest["ReelL"] as Transform3D) * Transform3D(Basis(Vector3.UP, -_ang * TAU * 0.8), Vector3.ZERO)
		var r := part("ReelR")
		if r != null:
			r.transform = (rest["ReelR"] as Transform3D) * Transform3D(Basis(Vector3.UP, -_ang * TAU * 1.35 + 0.7), Vector3.ZERO)
		if glow != null:
			var e := 0.3
			if playing:
				_level = lerpf(_level, _voice_level(), 1.0 - exp(-dt * 14.0))
				e = 0.9 + 2.4 * _level
			elif not active:
				e = 0.2 + 1.0 * pow(0.5 + 0.5 * sin(_clock * 3.4), 2.0)
			glow.emission_energy_multiplier = e

	func _tape_playing() -> bool:
		if _t > 90.0:
			return false
		var v := _voice()
		if v == null:
			return _t < 4.0
		var cur := str(v.get("current_id"))
		var own := str(item.spec.get("line", "")) if item != null and is_instance_valid(item) else ""
		if cur != "" and (cur == own or lines.has(cur)):
			_heard = _t
			return true
		# a moment for the line to start, and for the gaps between its parts
		return _t < 1.6 or _t - _heard < 0.6

	func _voice() -> Object:
		if item == null or not is_instance_valid(item) or item.director == null or not is_instance_valid(item.director):
			return null
		var v: Variant = item.director.get("voice")
		return v as Object if v is Object else null

	func _voice_level() -> float:
		var v := _voice()
		if v == null or not v.has_method("level"):
			return 0.45 + 0.3 * sin(_clock * 9.0)
		return clampf(float(v.call("level")), 0.0, 1.0)

	# -- turbine: dead, the draught through the casing ticks the rotor round a notch now and then; powered, it winds up
	# to speed about its shaft, the skid trembles and the inlet weeps steam
	func _tick_turbine(dt: float, frozen: bool) -> void:
		var full := TAU * TURBINE_REV
		if active:
			_spin += (full - _spin) * (1.0 - exp(-dt / 2.4))
		else:
			_spin = move_toward(_spin, 0.0, dt * 2.0)
		var notch := 0.0
		if not active and _spin <= 0.0 and not frozen:
			if _mark < 0.0 and _clock >= _next:
				_next = _clock + _rng.randf_range(2.6, 5.2)
				_mark = _clock
			if _mark >= 0.0:
				var since := _clock - _mark
				if since >= 0.55:
					_creep = fposmod(_creep + deg_to_rad(4.0), TAU)
					_mark = -1.0
				else:
					notch = deg_to_rad(4.0) * smoothstep(0.0, 0.4, since) + deg_to_rad(0.6) * sin(since * 30.0) * (1.0 - since / 0.55)
		if not frozen:
			_ang = fposmod(_ang + _spin * dt, TAU)
		var rotor := part("Rotor")
		if rotor != null:
			rotor.transform = (rest["Rotor"] as Transform3D) * Transform3D(Basis(Vector3.RIGHT, _ang + _creep + notch), Vector3.ZERO)
		var k := clampf(_spin / full, 0.0, 1.0)
		if model != null:
			model.position = Vector3(sin(_clock * 97.0), 0.6 * sin(_clock * 131.0), sin(_clock * 89.0 + 1.0)) * (0.0012 * k * k)
		if active and not frozen and _clock >= _next:
			_next = _clock + (0.6 if _t < 3.5 else _rng.randf_range(4.5, 8.0))
			_mist(_at(Vector3(-1.4, 2.5, -0.58)), Vector3.UP, Color(0.84, 0.86, 0.9, 0.45), 0.5 + 0.4 * k)
		if _anim and _t > 6.0:
			_anim = false

	# -- furnace: the coal bed breathes, the firebox doors hang ajar and stir in the draught, and creak
	func _tick_furnace(frozen: bool) -> void:
		if glow != null and not frozen:
			var breath := 0.78 + 0.22 * sin(_clock * 0.85)
			var lick := 1.0 + 0.10 * sin(_clock * 7.3) * sin(_clock * 3.1 + 1.1) + 0.05 * sin(_clock * 17.0)
			glow.emission_energy_multiplier = glow_base * breath * lick
		var sway := 1.3 * sin(_clock * 0.37) + 0.5 * sin(_clock * 0.91 + 2.0)
		_door_to("DoorL", _ajar.x - sway)
		_door_to("DoorR", _ajar.y + 0.8 * sway)
		if not frozen and _clock >= _next:
			_next = _clock + _rng.randf_range(7.0, 14.0)
			if _near(10.0):
				_sound("creak", _part_pos("DoorL" if _rng.randf() < 0.5 else "DoorR"), -17.0, _rng.randf_range(0.8, 1.0))

	func _door_to(part_name: String, deg: float) -> void:
		var d := part(part_name)
		if d != null:
			d.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(deg)), (rest[part_name] as Transform3D).origin)

	# -- flare crate: the lid swings up on its stays, the beacon lens starts its double flash, the flare comes up out of
	# its socket and is struck
	func _tick_flare(frozen: bool) -> void:
		var lid_deg := 0.0
		var rise := -1.0 # below -0: still down in the shut crate, not drawn
		var lit := false
		var strobe := false
		if active:
			lid_deg = FLARE_LID
			rise = 1.0
			lit = true
			strobe = true
			if _anim:
				lid_deg = FLARE_LID * _ease_out_back(clampf(_t, 0.0, 1.0), 0.8)
				rise = clampf((_t - 0.55) / 0.45, 0.0, 1.0) if _t >= 0.55 else -1.0
				lit = _t >= 1.3
				strobe = _t >= 0.3
				if lit and not _fx_done:
					_fx_done = true
					_strike()
				if _t > 1.7:
					_anim = false
		var lid := part("Lid")
		if lid != null:
			lid.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(lid_deg)), (rest["Lid"] as Transform3D).origin)
		var flare := part("SignalFlare")
		if flare != null:
			flare.visible = rise >= 0.0
			var drop := FLARE_DROP * (1.0 - smoothstep(0.0, 1.0, maxf(rise, 0.0)))
			flare.transform = (rest["SignalFlare"] as Transform3D) * Transform3D(Basis(), Vector3(0.0, -drop, 0.0))
		if glow != null:
			var e := 0.0
			if strobe:
				var p := fposmod(_clock, 1.15)
				e = 7.0 if p < 0.06 or (p > 0.16 and p < 0.22) else 0.08
			glow.emission_energy_multiplier = e
		if _flame != null:
			_flame.visible = lit
			if lit and not frozen:
				var n := 0.5 + 0.5 * sin(_clock * 23.0) * sin(_clock * 37.0 + 1.3)
				_flame.scale = Vector3(1.0, 0.85 + 0.35 * n, 1.0) * (0.9 + 0.15 * sin(_clock * 31.0))
		if light != null:
			light.visible = lit
			if lit:
				var f := 0.82 + 0.18 * sin(_clock * 19.0) * sin(_clock * 7.0 + 0.4)
				var up := clampf((_t - 1.3) / 0.35, 0.0, 1.0) if _anim else 1.0
				light.light_energy = light_base * f * (0.3 + 0.7 * up)

	func _strike() -> void:
		var tip := flare_tip()
		_sparks(tip + Vector3.UP * 0.02, Vector3.UP)
		_sound("vent", tip, -6.0, 1.7)

	## The struck flare's flame: a white-hot core in a red bloom, two camera-facing glow cards on its tip.
	func _build_flame() -> void:
		var tip := part("SignalFlare")
		if tip == null:
			return
		_flame = Node3D.new()
		_flame.name = "Flame"
		_flame.set_meta(&"moving_part", true)
		tip.add_child(_flame)
		var grad := Gradient.new()
		grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
		grad.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		var tex := GradientTexture2D.new()
		tex.gradient = grad
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.width = 64
		tex.height = 64
		for spec: Array in [[Vector2(0.24, 0.32), Color(1.0, 0.16, 0.07), 0.09], [Vector2(0.07, 0.1), Color(1.0, 0.82, 0.62), 0.03]]:
			var q := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = spec[0]
			q.mesh = qm
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			m.albedo_texture = tex
			m.albedo_color = spec[1]
			m.disable_receive_shadows = true
			q.material_override = m
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			q.position = Vector3(0.0, spec[2], 0.0)
			_flame.add_child(q)
		_flame.visible = false

	func _tip_local() -> Vector3:
		if not rest.has("SignalFlare"):
			return Vector3.ZERO
		return (rest["SignalFlare"] as Transform3D).origin * (model.scale if model != null else Vector3.ONE)

	# -- gun rack: the padlock jumps and comes off, the locking bar swings up clear of the barrel notches
	func _tick_rack() -> void:
		var bar_deg := 0.0
		var lock_seen := true
		var lock_tilt := 0.0
		if active:
			bar_deg = RACK_OPEN
			lock_seen = false
			if _anim:
				lock_seen = _t < 0.14
				lock_tilt = sin(_t * 70.0) * 9.0
				var u := clampf((_t - 0.1) / 0.5, 0.0, 1.0)
				bar_deg = RACK_OPEN * (1.0 - pow(1.0 - u, 3.0))
				if u >= 1.0:
					_anim = false
					_kick_len = 0.3
					_kick = 0.3
					_sound("clank", _part_pos("LockBar"), -9.0, 0.9)
		if _kick > 0.0:
			lock_tilt += 10.0 * _kick_wave(8.0)
			bar_deg += 1.4 * _kick_wave(11.0)
		var bar := part("LockBar")
		if bar != null:
			bar.transform = (rest["LockBar"] as Transform3D) * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(bar_deg)), Vector3.ZERO)
		var lock := part("Padlock")
		if lock != null:
			lock.visible = lock_seen
			lock.transform = (rest["Padlock"] as Transform3D) * Transform3D(Basis(Vector3.BACK, deg_to_rad(lock_tilt)), Vector3.ZERO)

	# -- field radio: the dial's backlight breathes on standby; while a radio voice is on the air the transmit lamp
	# flickers with it and the dial lifts a little
	func _tick_radio(frozen: bool) -> void:
		var level := -1.0 if frozen else _radio_traffic()
		if glow != null:
			var breath := 0.9 + 0.1 * sin(_clock * 1.7) + 0.035 * sin(_clock * 13.0) * sin(_clock * 3.7 + 0.8)
			glow.emission_energy_multiplier = glow_base * (breath + 0.3 * maxf(level, 0.0))
		var lit := level > 0.12 and sin(_clock * 41.0) * sin(_clock * 17.0 + 0.6) > -0.45
		if _tx != null:
			_tx.emission_energy_multiplier = (1.3 + 1.2 * level) if lit else 0.0
		if _tx_halo != null:
			_tx_halo.visible = lit
			if lit:
				(_tx_halo.material_override as StandardMaterial3D).albedo_color.a = clampf(0.45 + 0.5 * level, 0.0, 1.0)

	## The loudness (0..1) of a radio voice now on the air (Command, the evac bird; never the facility's PA), else -1.
	func _radio_traffic() -> float:
		var gm: Node = DestructibleProp.game_manager
		if gm == null or not is_instance_valid(gm):
			return -1.0
		var director: Variant = gm.get("campaign")
		if not (director is Object) or not is_instance_valid(director):
			return -1.0
		var voice: Variant = (director as Object).get("voice")
		if not (voice is Object) or not is_instance_valid(voice):
			return -1.0
		var v := voice as Object
		if str(v.get("current_id")) == "" or not str(v.get("speaker")).ends_with("RADIO") or not v.has_method("level"):
			return -1.0
		return clampf(float(v.call("level")), 0.0, 1.0)

	## The transmit lamp: a dark red lens over the authored dome (which shares the dial's backlight and would sit pink
	## all the time), lit while there is traffic, with a small red glow around it then.
	func _build_tx_lamp() -> void:
		if model == null:
			return
		var lens := MeshInstance3D.new()
		lens.name = "TxLamp"
		lens.set_meta(&"moving_part", true)
		var dome := SphereMesh.new()
		dome.radius = TX_LAMP_RADIUS
		dome.height = TX_LAMP_RADIUS
		dome.is_hemisphere = true
		dome.radial_segments = 16
		dome.rings = 6
		lens.mesh = dome
		_tx = StandardMaterial3D.new()
		_tx.albedo_color = Color(0.2, 0.015, 0.01)
		_tx.roughness = 0.3
		_tx.emission_enabled = true
		_tx.emission = Color(1.0, 0.08, 0.03)
		_tx.emission_energy_multiplier = 0.0
		lens.material_override = _tx
		lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lens.position = TX_LAMP_AT
		lens.rotation.x = PI * 0.5 # the dome faces out of the panel
		model.add_child(lens)
		_tx_halo = MeshInstance3D.new()
		_tx_halo.name = "TxGlow"
		_tx_halo.set_meta(&"moving_part", true)
		var qm := QuadMesh.new()
		qm.size = Vector2(0.036, 0.036)
		_tx_halo.mesh = qm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = _soft_dot()
		m.albedo_color = Color(1.0, 0.06, 0.02, 0.6)
		m.disable_receive_shadows = true
		_tx_halo.material_override = m
		_tx_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_tx_halo.position = TX_LAMP_AT + Vector3(0.0, 0.0, TX_LAMP_RADIUS + 0.0012)
		_tx_halo.visible = false
		model.add_child(_tx_halo)

	func _soft_dot() -> GradientTexture2D:
		var grad := Gradient.new()
		grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
		grad.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		var tex := GradientTexture2D.new()
		tex.gradient = grad
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.width = 32
		tex.height = 32
		return tex

	# -- backup generator: cold, it stands dark; powered, the recoil cord yanks the pulley round, the engine coughs and
	# catches, the set shakes on its skids, puffs from the exhaust and the amber beacon turns and washes the walls
	func _tick_generator(dt: float, frozen: bool) -> void:
		var full := TAU * PULLEY_REV
		var pulling := _anim and active and _t < PULL_SECONDS
		if pulling:
			_spin = 0.0
		elif active:
			var catching := _anim and _t < 1.5
			var aim := full * (0.45 + 0.35 * sin(_t * 23.0)) if catching else full # coughs before it catches
			_spin += (aim - _spin) * (1.0 - exp(-dt / 0.35))
		else:
			_spin = move_toward(_spin, 0.0, dt * full / 1.6)
		if not frozen:
			_ang = fposmod(_ang + _spin * dt, TAU)
		if _anim and active and not _fx_done and _t >= PULL_SECONDS:
			_fx_done = true
			_sound("clank", global_position, -11.0, 0.7)
			_sound("hum", _at(Vector3(-0.17, 0.35, 0.0)), -5.0, 1.15)
			_mist(_at(EXHAUST_AT), Vector3.UP, Color(0.36, 0.36, 0.38, 0.5), 0.45)
		if _anim and (not active or _t > 3.0):
			_anim = false
		var yank := 0.0
		if pulling:
			yank = -sin(_t / PULL_SECONDS * PI) * 2.6 # the cord drags it back before the flywheel takes over
		var pulley := part("Pulley")
		if pulley != null:
			pulley.transform = (rest["Pulley"] as Transform3D) * Transform3D(Basis(Vector3.RIGHT, _ang + yank), Vector3.ZERO)
		var k := clampf(_spin / full, 0.0, 1.0)
		var running := active and not pulling
		if running and not frozen:
			_beacon_ang = fposmod(_beacon_ang + dt * TAU * BEACON_REV, TAU)
		var beacon := part("Beacon")
		if beacon != null:
			beacon.transform = (rest["Beacon"] as Transform3D) * Transform3D(Basis(Vector3.UP, _beacon_ang), Vector3.ZERO)
		var pulse := 0.82 + 0.18 * sin(_clock * TAU * BEACON_REV * 2.0)
		if glow != null:
			glow.emission_energy_multiplier = glow_base * pulse if running else 0.0
		if _beam != null:
			_beam.visible = running
			if running:
				_beam.rotation.y = PI + _beacon_ang # the lens's bright face is +z at rest; a spot looks down -z
				_beam.light_energy = (1.6 if _compat else 2.2) * pulse
		if model != null:
			model.position = Vector3(sin(_clock * 103.0), 0.5 * sin(_clock * 139.0), sin(_clock * 91.0 + 1.0)) * (0.0016 * k * k)
		if running and not frozen and _clock >= _next:
			_next = _clock + _rng.randf_range(0.9, 1.7)
			if _near(14.0):
				_mist(_at(EXHAUST_AT), Vector3.UP, Color(0.5, 0.5, 0.52, 0.22), 0.2)

	## The beacon's thrown light. A spot, not an omni (gl_compatibility's omni budget per mesh is already spent by the
	## room's lamps), swinging with the lens.
	func _add_beacon_beam() -> SpotLight3D:
		var l := SpotLight3D.new()
		l.name = "BeaconBeam"
		l.light_color = Color(1.0, 0.56, 0.12)
		l.spot_range = 5.5
		l.spot_angle = 34.0
		l.spot_attenuation = 1.1
		l.spot_angle_attenuation = 1.4
		l.light_specular = 0.4
		l.shadow_enabled = false
		l.light_volumetric_fog_energy = 0.0 if _compat else 0.35
		l.light_bake_mode = Light3D.BAKE_DISABLED
		l.distance_fade_enabled = true
		l.distance_fade_begin = 18.0
		l.distance_fade_length = 8.0
		l.set_meta(&"dynamic_light", true)
		l.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		l.position = BEACON_AT
		l.visible = false
		add_child(l)
		return l

	# -- shared ----------------------------------------------------------------------------------------------------------

	func _kick_wave(hz: float) -> float:
		if _kick <= 0.0 or _kick_len <= 0.0:
			return 0.0
		var k := _kick / _kick_len
		return sin((_kick_len - _kick) * TAU * hz) * k * k

	func _ease_out_back(x: float, s: float) -> float:
		var c1 := 1.70158 * s
		var c3 := c1 + 1.0
		return 1.0 + c3 * pow(x - 1.0, 3.0) + c1 * pow(x - 1.0, 2.0)

	## Model space (the GLB's own metres) to world.
	func _at(local: Vector3) -> Vector3:
		return (model.global_transform if model != null else global_transform) * local

	func _part_pos(part_name: String) -> Vector3:
		var p := part(part_name)
		return p.global_position if p != null else global_position

	func _near(reach: float) -> bool:
		if not is_inside_tree():
			return false
		var cam := get_viewport().get_camera_3d()
		return cam != null and cam.global_position.distance_to(global_position) < reach

	## The part's own copy of its material, so changing it touches no other part or prop.
	func _own_material(part_name: String) -> StandardMaterial3D:
		var mi := parts.get(part_name) as MeshInstance3D
		if mi == null or mi.mesh == null:
			return null
		var src := mi.get_active_material(0)
		var m: StandardMaterial3D = null
		if src is StandardMaterial3D:
			m = (src as StandardMaterial3D).duplicate() as StandardMaterial3D
		else:
			m = StandardMaterial3D.new()
		mi.material_override = m
		return m

	## Every surface of the model on its own copy of its material, its albedo multiplied by `tint` and its specular
	## brought down to `specular`.
	func _grime_model(tint: Color, specular: float) -> void:
		if model == null:
			return
		for n in model.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if mi.mesh == null:
				continue
			for s in mi.mesh.get_surface_count():
				var src := mi.get_active_material(s) as StandardMaterial3D
				if src == null:
					continue
				var m := src.duplicate() as StandardMaterial3D
				m.albedo_color = src.albedo_color * tint
				m.metallic_specular = specular
				mi.set_surface_override_material(s, m)

	## The part's own material lit by its own albedo map, as the GLB notes ask: the lens glows in its own colour.
	func _glow_part(part_name: String, tint: Color) -> StandardMaterial3D:
		var m := _own_material(part_name)
		if m == null:
			return null
		m.emission_enabled = true
		if m.emission_texture == null:
			m.emission_texture = m.albedo_texture
		m.emission = tint
		m.emission_energy_multiplier = 0.0
		return m

	func _shadow_off(names: Array) -> void:
		for part_name: String in names:
			var mi := parts.get(part_name) as MeshInstance3D
			if mi != null:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	## A lamp of the prop's own, dark until it is needed (it is never baked).
	func _add_light(at: Vector3, color: Color, reach: float) -> OmniLight3D:
		var l := OmniLight3D.new()
		l.name = "HeroLight"
		l.light_color = color
		l.omni_range = reach
		l.omni_attenuation = 1.6
		l.shadow_enabled = false
		l.light_volumetric_fog_energy = 0.0
		l.light_bake_mode = Light3D.BAKE_DISABLED
		l.set_meta(&"dynamic_light", true)
		l.position = at
		l.visible = false
		add_child(l)
		return l

	## A breaker's lit pilot lamp seen from the floor: its lens sits on the cabinet roof, above the eye, so what reads is
	## the red it throws up the wall. A spot, not an omni: gl_compatibility lights a mesh with at most 8 omnis, and the
	## walls round a breaker already carry the room's lamps and the pooled effect lights; spots have their own budget.
	func _add_pilot() -> SpotLight3D:
		var l := SpotLight3D.new()
		l.name = "PilotGlow"
		l.light_color = Color(1.0, 0.24, 0.08)
		l.spot_range = 1.3
		l.spot_angle = 70.0
		l.spot_attenuation = 1.2
		l.spot_angle_attenuation = 0.8
		l.light_specular = 0.3
		l.shadow_enabled = false
		l.light_volumetric_fog_energy = 0.0
		l.light_bake_mode = Light3D.BAKE_DISABLED
		l.distance_fade_enabled = true
		l.distance_fade_begin = 12.0
		l.distance_fade_length = 6.0
		l.set_meta(&"dynamic_light", true)
		l.position = PILOT_AT
		l.rotation = Vector3(deg_to_rad(75.0), 0.0, 0.0) # up from the lens, leaning back onto the wall
		l.visible = false
		add_child(l)
		return l

	func _sound(sound_kind: String, at: Vector3, db := 0.0, pitch := 1.0) -> void:
		if not is_inside_tree():
			return
		var s: AudioStream = CampaignAudio.get_stream(sound_kind)
		if s == null:
			return
		var a := AudioStreamPlayer3D.new()
		a.stream = s
		a.volume_db = db
		a.pitch_scale = pitch
		a.unit_size = 5.0
		a.max_distance = 40.0
		a.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(a)
		a.global_position = at
		a.finished.connect(a.queue_free)
		a.play()

	func _vfx() -> Object:
		var gm: Node = DestructibleProp.game_manager
		if gm == null or not is_instance_valid(gm) or DestructibleProp.is_capture_frozen():
			return null
		var v: Variant = gm.get("vfx")
		return v as Object if v is Object else null

	func _sparks(at: Vector3, dir: Vector3) -> void:
		var v := _vfx()
		if v != null and v.has_method("spawn_parry_sparks"):
			v.call("spawn_parry_sparks", at, dir)

	func _mist(at: Vector3, dir: Vector3, tint: Color, strength: float) -> void:
		var v := _vfx()
		if v != null and v.has_method("spawn_tinted_mist"):
			v.call("spawn_tinted_mist", at, dir, tint, strength)
