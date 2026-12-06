extends Node3D
class_name WorldBuilder

var mats: Dictionary = {}
var meshes: Dictionary = {}
var glbs: Dictionary = {}
var asylum_power_lights: Array[Light3D] = []
var spawn_points: Array[Vector3] = []
var interactables: Array[InteractableObject] = []
var world_env: WorldEnvironment
var moon_light: DirectionalLight3D
var lightning_light: DirectionalLight3D
var _skip_sky_on_setup: bool = false
var _is_compat_cached: bool = false
# WebGL2 / Compatibility: lobby parquet material lift (salvaged_parquet.gdshader compat_lift), fitted on frame-mean luma
# against Forward+ at 1.0 / 1.5 / 2.5 m with the weapon light (wave E; replaces the old per-ray beam gain on floors)
var PARQUET_COMPAT_LIFT: float = 2.1
var _foliage_mat_cache: Dictionary = {}
var _foliage_mesh_cache: Dictionary = {}
var snow_particles: GPUParticles3D
var lobby_group: Node3D
var staircase_group: Node3D
var alcove_group: Node3D
var tunnel_group: Node3D
var courtyard_group: Node3D
var cabin_group: Node3D
var sawmill_group: Node3D
var boiler_group: Node3D
var morgue_group: Node3D
var sawmill_gate_open: bool = false
var boiler_gate_open: bool = false
var morgue_gate_open: bool = false
var sawmill_spawn_points: Array[Vector3] = []
var boiler_spawn_points: Array[Vector3] = []
var morgue_spawn_points: Array[Vector3] = []
var reflection_probes: Array[ReflectionProbe] = []
var outdoor_fill_lights: Array[Light3D] = []
var bg_horde_group: Node3D
var _fog_noise_3d: NoiseTexture3D
var _last_indoor: int = -1
var _last_boiler: int = -1
var _last_tunnel: int = -1
var _last_outdoor: int = -1
var _last_courtyard: int = -1
var _last_cabin: int = -1
var _last_sawmill: int = -1
var _last_morgue: int = -1
var _last_forest: int = -1
var _last_mall: int = -1
var _last_ssao_t: float = -1.0
var _last_out_fill_w: float = -1.0
var debug_lock_env: bool = false
var voxel_gis: Array[VoxelGI] = []
var quality_preset: int = 1
var _last_side_trees: int = -1
var _tree_bucket_left: Array[MultiMeshInstance3D] = []
var _tree_bucket_right: Array[MultiMeshInstance3D] = []

var user_ssr_enabled: bool = true
var user_ssao_enabled: bool = true
var user_vol_fog_enabled: bool = true
var user_voxel_gi_enabled: bool = true
var user_pom_level: float = 1.0
var daylight_mode: bool = false
var _pom_materials: Array[ShaderMaterial] = []
# World-life pass: breakables, swinging fixtures, surge-reactive lights and the evac LZ
var surge_lights: Array[Light3D] = []
var _morgue_tube_lights: Array[OmniLight3D] = []
var _furnace_lights: Array[Light3D] = []
var evac_point: Vector3 = Vector3.ZERO
var evac_searchlight: SpotLight3D = null
var _evac_flare_lights: Array[Light3D] = []
var _evac_flare_nodes: Array[Node3D] = []
var _surge_base: Dictionary = {}
# Living asylum (horde build only): ambient animation of purely visual nodes, see AsylumLife at the end of this file
var _life: AsylumLife = null
var _firebox_mat: StandardMaterial3D = null
var _furnace_glow_mat: StandardMaterial3D = null
var _sag_cables: Array[Dictionary] = []
var _court_lantern_parts: Array[Node3D] = []
var _court_lantern_hook: Vector3 = Vector3.ZERO
var _biolab_pod_lights: Array[Light3D] = []
var _life_consoles: Array[Node3D] = []
var _life_pods: Array[Node3D] = []
var _lobby_work_lamp: Node3D = null

const TUNNEL_DOOR := AABB(Vector3(-2.45, -0.30, -8.60), Vector3(4.90, 4.05, 0.95))
const TUNNEL_EXIT := AABB(Vector3(-2.60, -0.40, -28.75), Vector3(5.20, 4.35, 1.05))
const BOILER_DOOR := AABB(Vector3(9.80, -0.20, 1.80), Vector3(0.75, 3.70, 2.95))

# Structural/furniture/rubble props never cast expensive dynamic shadows, but NEVER pop-disappear!
const NO_SHADOW_GLBS := {
	"plaster_fall": 0.90, "splinter_heap": 0.90, "pine_roots": 0.85,
	"rubble_boulder": 0.90, "fallen_spruce": 0.85, "books_set": 0.95,
	"binder_notebook": 0.95, "clipboard": 0.95, "picture_frame": 1.0,
	"trashbag": 0.95, "fallen_stone_bank": 0.92, "fractured_bricks": 0.92,
	"vault_brickfall": 0.92, "quarry_fall": 0.95, "spruce_snag": 0.88,
	"coast_rocks": 0.90, "upper_spindle": 0.95, "herringbone_blocks": 1.0,
	"broken_lime_plaster": 0.95, "broken_spandrel": 0.95, "stripped_plaster": 0.95,
	"oak_dado": 1.0, "admissions_gallery": 1.0, "arched_window": 1.0,
	"ornate_door": 1.0, "ward_door": 1.0, "folding_wooden_stool": 0.95,
	"drawer_cabinet": 0.98, "gothic_cabinet": 0.98, "vintage_cabinet": 0.98,
	"wooden_chair": 0.95, "wooden_table": 0.98, "wooden_bookshelf": 0.98,
	"wheelchair": 0.98, "vintage_lamp": 0.95, "hanging_industrial_lamp": 0.95,
	"chandelier": 1.0, "caged_sconce": 0.95, "wooden_lantern": 0.95,
	"lantern": 0.95, "wine_barrel": 0.98, "wooden_crate": 0.98,
	"military_crate": 0.98, "cardboard_box": 0.95, "ammo_box": 0.95,
	"medical_box": 0.95, "registration_machine": 0.98, "trash_can": 0.95,
	"vintage_crutches": 0.95, "modular_pipes": 0.95,
	"fallen_log": 0.88, "dead_quiver_branch_01": 0.85, "winter_grass": 0.85,
	"undergrowth_fern": 0.85, "threshold_lining": 0.95, "landing_portal": 0.95,
	"porch_steps": 0.95, "sawmill_log_stack": 0.95, "diesel_generator_aaa": 0.98,
	"evidence_chest_aaa": 0.98, "upgrade_bench_aaa": 0.98,
}

# Small interior floor/desk clutter smoothly dither-fades past 28m (never hero rooms/furniture!)
const SMALL_CLUTTER_GLBS := {
	"books_set": 0.95, "binder_notebook": 0.95, "clipboard": 0.95,
	"vintage_crutches": 0.95, "trash_can": 0.95, "trashbag": 0.95,
	"medical_box": 0.95, "ammo_box": 0.95, "cardboard_box": 0.95,
	"plaster_fall": 0.90, "splinter_heap": 0.90, "fractured_bricks": 0.92,
}

# Only tiny ankle-height outdoor ground scatter smoothly dither-fades well past 50m into night fog
const MICRO_DEBRIS_GLBS := {
	"winter_grass": 0.85, "undergrowth_fern": 0.85, "bark_debris": 0.85,
	"dry_windfall": 0.85, "dead_quiver_branch_01": 0.85,
}

const TREE_GLBS := {
	"fir_tree": 0.90, "dead_winter_tree": 0.90, "young_fir": 0.90, "winter_pine": 0.90,
}

const HERO_LOD_GLBS := {
	"split_siding": 1.0, "porch_steps": 1.0, "hewn_archway": 1.0, "cabin_facade": 1.0,
	"grand_staircase_aaa": 1.0, "zombie_tactical": 1.0,
	"winter_infected": 1.0, "zombie_runner": 1.0, "worn_oak_flight": 1.0,
}

# Outdoor/far-zone pure-visual GLBs deferred on Desktop until player nears tunnel/biolab/courtyard (0 collider changes!)
const _DEFERRED_OUTDOOR_GLBS := {
	"fir_tree": true, "young_fir": true, "fallen_spruce": true, "spruce_snag": true,
	"winter_pine": true, "fallen_log": true, "dead_quiver_branch_01": true,
	"sawmill_log_stack": true, "sawmill_shed_aaa": true, "winter_infected": true,
	"cabin_facade": true, "wooden_lantern": true, "prop_morgue_drawers": true,
	"prop_morgue_table": true, "upgrade_bench_aaa": true, "undergrowth_fern": true,
	"dead_winter_tree": true, "winter_grass": true, "threshold_lining": true,
	"split_siding": true, "porch_steps": true,
}

# GLBs whose named child nodes are queried at runtime (never merged by _add_glb compaction)
const _NO_COMPACT_GLBS := {
	"evidence_chest_aaa": true, "watchtower_aaa": true, "prop_boiler": true,
	"prop_morgue_drawers": true, "prop_bio_pod": true, "prop_control_console": true,
	"prop_trap_switch": true, "prop_perk_cabinet": true, "lantern": true,
	"prop_trap_ripsaw": true, "cabin_facade": true,
}

var _glb_compact_cache: Dictionary = {}
var _deferred_outdoor_queue: Array[Dictionary] = []
var _outdoor_prefetch_started: bool = false
var _outdoor_hydrated: bool = false
var _sky_beacons: Array[Node3D] = []


func build_world() -> void:
	_is_compat_cached = (RenderingServer.get_current_rendering_method() == "gl_compatibility")
	if _is_compat_cached:
		user_pom_level = 0.0
	_foliage_mat_cache.clear()
	_foliage_mesh_cache.clear()
	_glb_compact_cache.clear()
	_deferred_outdoor_queue.clear()
	_outdoor_prefetch_started = false
	_outdoor_hydrated = OS.has_feature("web")
	_load_assets()
	_setup_environment()
	_build_asylum_lobby()
	_build_boiler_wing()
	_build_grand_staircase()
	_build_storage_alcove()
	_build_catacomb_tunnel()
	_build_snow_courtyard()
	_build_quarantine_morgue()
	_build_biolab_wing()
	_build_cabin()
	_build_sawmill_perimeter()
	_build_extended_logging_yard()
	_build_expanded_forest()
	_build_forest_buildings()
	_web_cull_forest_clutter()
	_build_occluders()
	_build_interactables()
	_build_biolab_interactables()
	_build_polish_dressing()
	_build_world_life()
	_build_deadline_mall()
	_batch_static_world()
	_build_intel_dossiers()
	_build_snow_particles()
	_build_voxel_gi()
	_optimize_lights_recursive(self)
	apply_graphics_toggles()
	build_navigation()
	_release_build_glbs()
	if _life:
		_life.start()


func _release_build_glbs() -> void:
	# Keep only drop-crate PackedScenes referenced by GameManager.spawn_drop(); release ~88 built GLBs from RAM/VRAM!
	var keep_ammo: Variant = glbs.get("ammo_box", null)
	var keep_med: Variant = glbs.get("medical_box", null)
	glbs.clear()
	if keep_ammo != null:
		glbs["ammo_box"] = keep_ammo
	if keep_med != null:
		glbs["medical_box"] = keep_med
	_glb_compact_cache.clear()


func build_world_web_async(hud: BodycamHUD = null) -> void:
	_is_compat_cached = (RenderingServer.get_current_rendering_method() == "gl_compatibility")
	if _is_compat_cached:
		user_pom_level = 0.0
	_foliage_mat_cache.clear()
	_foliage_mesh_cache.clear()
	_glb_compact_cache.clear()
	_deferred_outdoor_queue.clear()
	_outdoor_hydrated = true
	var tree := get_tree()
	await _load_assets_web_async(hud)
	if hud: hud.set_loading_status("BUILDING ASYLUM LOBBY & BOILER WING...", 0.26, 1, "SECTOR 1/7  ·  ASYLUM INTERIOR")
	_setup_environment()
	_build_asylum_lobby()
	_build_boiler_wing()
	await tree.process_frame
	if hud: hud.set_loading_status("BUILDING GRAND STAIRCASE & STORAGE...", 0.28, 1, "SECTOR 2/7  ·  UPPER GALLERY")
	_build_grand_staircase()
	_build_storage_alcove()
	await tree.process_frame
	if hud: hud.set_loading_status("BUILDING CATACOMB TUNNEL...", 0.30, 1, "SECTOR 3/7  ·  UNDERGROUND PASSAGE")
	_build_catacomb_tunnel()
	await tree.process_frame
	if hud: hud.set_loading_status("BUILDING WINTER COURTYARD & MORGUE...", 0.32, 1, "SECTOR 4/7  ·  COURTYARD PERIMETER")
	_build_snow_courtyard()
	_build_quarantine_morgue()
	await tree.process_frame
	if hud: hud.set_loading_status("BUILDING BIO-CONTAINMENT WING...", 0.335, 1, "SECTOR 4/7  ·  DECON AIRLOCK, SPECIMEN VAULT & TRANSFER CORRIDOR")
	_build_biolab_wing()
	await tree.process_frame
	if hud: hud.set_loading_status("BUILDING CABIN, SAWMILL & LOGGING YARD...", 0.35, 1, "SECTOR 5/7  ·  FROZEN SAWMILL")
	_build_cabin()
	_build_sawmill_perimeter()
	_build_extended_logging_yard()
	await tree.process_frame
	if hud: hud.set_loading_status("BUILDING NORTH FOREST & OUTPOSTS...", 0.38, 1, "SECTOR 6/7  ·  FARMHOUSE, RANGER OUTPOST & BARN")
	_build_expanded_forest()
	await tree.process_frame
	_build_forest_buildings()
	_web_cull_forest_clutter()
	await tree.process_frame
	if hud: hud.set_loading_status("BUILDING DEADLINE MALL & STOREFRONTS...", 0.41, 1, "SECTOR 7/7  ·  ATRIUM, ARMORY & SAW TRAP")
	_build_occluders()
	_build_interactables()
	_build_biolab_interactables()
	_build_polish_dressing()
	_build_world_life()
	await tree.process_frame
	_build_deadline_mall()
	await tree.process_frame
	await _batch_static_world_web_async(hud)
	_build_intel_dossiers()
	_build_snow_particles()
	_build_voxel_gi()
	_optimize_lights_recursive(self)
	apply_graphics_toggles()
	if hud: hud.set_loading_status("LOADING NAVIGATION MESH...", 0.44, 1, "SECTOR PATHFINDING & COLLISION")
	await tree.process_frame
	build_navigation()
	_release_build_glbs()
	if _life:
		_life.start()
	await tree.process_frame


func _optimize_lights_recursive(n: Node) -> void:
	if n is OmniLight3D or n is SpotLight3D:
		var l := n as Light3D
		var r := (l as OmniLight3D).omni_range if l is OmniLight3D else (l as SpotLight3D).spot_range
		l.distance_fade_enabled = true
		if r >= 7.0:
			# Hero room/courtyard lights stay lit across full sightlines while culling far rooms behind walls
			l.distance_fade_shadow = 14.0 if OS.has_feature("web") else 16.0
			l.distance_fade_begin = 28.0 if OS.has_feature("web") else (34.0 if _is_compat_renderer() else 38.0)
			l.distance_fade_length = 10.0 if OS.has_feature("web") else 10.0
		else:
			l.distance_fade_shadow = 10.0 if OS.has_feature("web") else 12.0
			l.distance_fade_begin = 16.0 if OS.has_feature("web") else (18.0 if _is_compat_renderer() else 20.0)
			l.distance_fade_length = 6.0 if OS.has_feature("web") else 6.0
		if l is OmniLight3D and l.shadow_enabled:
			# Animated zombies in omni range invalidate dual-paraboloid omni caches (+425 shadow draws/frame); keep SpotLights + flashlight shadowing!
			l.shadow_enabled = false
		if l is SpotLight3D and l.shadow_enabled and OS.has_feature("web"):
			# WebGL2: keep ONLY the player's hero tactical flashlight shadow-casting (eliminates the 2nd 512x512
			# shadow depth pass + 103k shadow tris/frame in Lobby & every zone while Desktop Forward+ keeps all 7!).
			l.shadow_enabled = false
		if l.shadow_enabled:
			# Static hero SpotLights only shadow Layer 1 architecture
			l.shadow_caster_mask = 1
			if _is_compat_renderer():
				l.shadow_bias = maxf(l.shadow_bias, 0.05)
				l.shadow_normal_bias = maxf(l.shadow_normal_bias, 1.25)
		elif not l.has_meta("keep_vol_fog"):
			l.light_volumetric_fog_energy = 0.0
		if l in outdoor_fill_lights or l.has_meta("dynamic_light"):
			l.light_bake_mode = Light3D.BAKE_DISABLED
		elif l.light_bake_mode == Light3D.BAKE_DYNAMIC:
			l.light_bake_mode = Light3D.BAKE_STATIC
	for c in n.get_children():
		_optimize_lights_recursive(c)


func _aabb_in_view(cam: Camera3D, box: AABB) -> bool:
	for pl: Plane in cam.get_frustum():
		var all_out := true
		for i in range(8):
			if not pl.is_point_over(box.get_endpoint(i)):
				all_out = false
				break
		if all_out:
			return false
	return true


func _is_compat_renderer() -> bool:
	return _is_compat_cached


var _needle_shader: Shader

func _foliage_material(mat: Material) -> Material:
	if not mat is BaseMaterial3D:
		return mat
	var bm := mat as BaseMaterial3D
	var key := bm.get_instance_id()
	if _foliage_mat_cache.has(key):
		return _foliage_mat_cache[key]
	var name_lc := bm.resource_name.to_lower()
	if name_lc in ["fir_tree_01_twig", "fir_sapling_medium_twigs", "pine_sapling_medium_twig"]:
		# Both fir meshes share UVs. The sapling retains the original black-backed needle atlas;
		# the mature colour atlas has bleed-filled padding and neither file carries an alpha channel.
		if _needle_shader == null:
			_needle_shader = Shader.new()
			_needle_shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D colour_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D coverage_map : filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap;
uniform sampler2D rough_map : filter_linear_mipmap;
uniform vec4 tint : source_color;
void fragment() {
	vec3 coverage = texture(coverage_map, UV).rgb;
	ALPHA = max(max(coverage.r, coverage.g), coverage.b);
	ALPHA_SCISSOR_THRESHOLD = 0.045;
	ALBEDO = texture(colour_map, UV).rgb * tint.rgb;
	NORMAL_MAP = texture(normal_map, UV).rgb;
	ROUGHNESS = texture(rough_map, UV).g;
	SPECULAR = 0.15;
}
"""
		var needles := ShaderMaterial.new()
		needles.shader = _needle_shader
		var mask := bm.albedo_texture
		if name_lc == "fir_tree_01_twig":
			mask = load("res://assets/models/young_fir_fir_sapling_medium_twigs_diff_1k.jpg")
		needles.set_shader_parameter("coverage_map", mask)
		needles.set_shader_parameter("colour_map", bm.albedo_texture)
		needles.set_shader_parameter("normal_map", bm.normal_texture)
		needles.set_shader_parameter("rough_map", (bm as StandardMaterial3D).roughness_texture)
		needles.set_shader_parameter("tint", bm.albedo_color)
		_foliage_mat_cache[key] = needles
		return needles
	if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and ("grass_medium_01" in name_lc or "fern_02" in name_lc):
		var dup := bm.duplicate() as BaseMaterial3D
		dup.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		_foliage_mat_cache[key] = dup
		return dup
	return mat


func set_quality_preset(p: int) -> void:
	quality_preset = p
	_last_indoor = -1
	_last_boiler = -1
	_last_tunnel = -1
	_last_outdoor = -1
	_last_courtyard = -1
	_last_cabin = -1
	_last_sawmill = -1
	_last_morgue = -1
	_last_forest = -1
	_last_mall = -1
	_last_side_trees = -1
	_last_biolab = -1
	_last_biolab_shell = -1
	apply_graphics_toggles()


func apply_graphics_toggles() -> void:
	var is_compat := _is_compat_renderer()
	if world_env and world_env.environment:
		var env := world_env.environment
		if not is_compat:
			env.volumetric_fog_enabled = user_vol_fog_enabled
			env.ssr_max_steps = 12 if quality_preset <= 1 else 24
			if not user_ssr_enabled:
				env.ssr_enabled = false
			if not user_ssao_enabled:
				env.ssao_enabled = false
	for gi in voxel_gis:
		if is_instance_valid(gi):
			var gi_key := str(gi.get_meta("gi_key", ""))
			var allow_preset := (quality_preset >= 2) if (gi_key == "tunnel" or gi_key == "cabin") else true
			var want_vis := user_voxel_gi_enabled and not is_compat and allow_preset
			if want_vis and gi.data == null:
				_load_voxel_gi_data(gi, gi_key)
			gi.visible = want_vis
	for pm in _pom_materials:
		if is_instance_valid(pm):
			pm.set_shader_parameter("pom_quality", user_pom_level)


func _is_portal_possibly_visible(cam: Camera3D, cam_pos: Vector3, portal: AABB) -> bool:
	if cam == null or portal.grow(1.5).has_point(cam_pos):
		return true
	var inv := cam.global_transform.affine_inverse()
	var vp := cam.get_viewport()
	var aspect := 1.85
	if vp:
		var sz := Vector2(vp.get_visible_rect().size)
		if sz.y > 0.0:
			aspect = maxf(sz.x / sz.y, 1.33)
	var ty := tan(deg_to_rad(clampf(cam.fov, 40.0, 120.0) * 0.5)) * 1.07
	var tx := ty * aspect * 1.07
	var any_in_front := false
	var any_behind := false
	var all_left := true
	var all_right := true
	var all_above := true
	var all_below := true
	for i in range(8):
		var c := portal.get_endpoint(i)
		var lp := inv * c
		var f := -lp.z
		if f > -0.25:
			any_in_front = true
		if f <= 0.25:
			any_behind = true
		else:
			if lp.x >= -tx * f:
				all_left = false
			if lp.x <= tx * f:
				all_right = false
			if lp.y >= -ty * f:
				all_below = false
			if lp.y <= ty * f:
				all_above = false
	if not any_in_front:
		return false
	if not any_behind and (all_left or all_right or all_above or all_below):
		return false
	return true


func _can_see_through_tunnel(cam: Camera3D, cam_pos: Vector3, near_portal: AABB, far_portal: AABB) -> bool:
	if cam == null:
		return true
	if not _is_portal_possibly_visible(cam, cam_pos, near_portal):
		return false
	if not _is_portal_possibly_visible(cam, cam_pos, far_portal):
		return false
	var nx0 := INF
	var nx1 := -INF
	var ny0 := INF
	var ny1 := -INF
	for i in range(8):
		var pt := near_portal.get_endpoint(i)
		var dz := maxf(absf(pt.z - cam_pos.z), 0.15)
		var qx := (pt.x - cam_pos.x) / dz
		var qy := (pt.y - cam_pos.y) / dz
		nx0 = minf(nx0, qx)
		nx1 = maxf(nx1, qx)
		ny0 = minf(ny0, qy)
		ny1 = maxf(ny1, qy)
	var fx0 := INF
	var fx1 := -INF
	var fy0 := INF
	var fy1 := -INF
	for i in range(8):
		var pt := far_portal.get_endpoint(i)
		var dz := maxf(absf(pt.z - cam_pos.z), 0.15)
		var qx := (pt.x - cam_pos.x) / dz
		var qy := (pt.y - cam_pos.y) / dz
		fx0 = minf(fx0, qx)
		fx1 = maxf(fx1, qx)
		fy0 = minf(fy0, qy)
		fy1 = maxf(fy1, qy)
	return not (nx1 < fx0 or nx0 > fx1 or ny1 < fy0 or ny0 > fy1)


func update_zone_culling(cam_or_pos) -> void:
	var cam: Camera3D = cam_or_pos if cam_or_pos is Camera3D else null
	var cam_pos: Vector3 = cam.global_position if cam != null else (cam_or_pos as Vector3)
	var z := cam_pos.z
	var is_compat := _is_compat_renderer()
	# Exact coaxial dual-portal sightline culling — ZERO distance cutoffs, ZERO room pop-in!
	var show_indoor := 1
	if z >= -8.60:
		show_indoor = 1
	elif z > -28.75:
		show_indoor = 1 if (cam == null or _is_portal_possibly_visible(cam, cam_pos, TUNNEL_DOOR)) else 0
	else:
		show_indoor = 1 if (cam == null or _can_see_through_tunnel(cam, cam_pos, TUNNEL_EXIT, TUNNEL_DOOR)) else 0

	if z <= -196.0:
		show_indoor = 0

	var show_tunnel := 1
	if z >= -28.75 and z <= -7.65:
		show_tunnel = 1
	elif z > -7.65:
		show_tunnel = 1 if (cam == null or _is_portal_possibly_visible(cam, cam_pos, TUNNEL_DOOR)) else 0
	else:
		show_tunnel = 1 if (cam == null or _is_portal_possibly_visible(cam, cam_pos, TUNNEL_EXIT)) else 0

	var show_outdoor := 1
	if z <= -27.70:
		show_outdoor = 1
	elif z < -8.60:
		show_outdoor = 1 if (cam == null or _is_portal_possibly_visible(cam, cam_pos, TUNNEL_EXIT)) else 0
	elif z < -4.50 and absf(cam_pos.x) < 4.8:
		# Only check tunnel-to-courtyard sightline when standing right near the tunnel mouth; from the main Lobby
		# (25-36m back behind a 20m dark foggy tunnel), keeping SnowCourtyard hidden saves 353 draw calls & 1.55M tris!
		show_outdoor = 1 if (cam == null or _can_see_through_tunnel(cam, cam_pos, TUNNEL_DOOR, TUNNEL_EXIT)) else 0
	else:
		show_outdoor = 0

	# West Bio-Containment wing: whole-wing portal culling through the lobby doorway, the vault's corridor mouth and the
	# morgue transfer door. Inside the wing the lobby, tunnel and outdoor zones only draw through those openings.
	var bl_edge := -10.0 if _in_biolab_last else -10.45
	var in_biolab := (cam_pos.x < bl_edge and cam_pos.x > -39.0 and z < 6.0 and z > -20.45) or (cam_pos.x > -32.95 and cam_pos.x < -27.05 and z <= -20.45 and z > -40.5)
	_in_biolab_last = in_biolab
	if in_biolab:
		var in_corridor := z < -20.3
		show_indoor = 0 if in_corridor else (1 if (cam == null or _is_portal_possibly_visible(cam, cam_pos, BIOLAB_DOOR)) else 0)
		show_tunnel = 1 if (show_indoor == 1 and (cam == null or _is_portal_possibly_visible(cam, cam_pos, TUNNEL_DOOR))) else 0
		if in_corridor:
			show_outdoor = 1 if (cam == null or _is_portal_possibly_visible(cam, cam_pos, biolab_morgue_door)) else 0
		else:
			show_outdoor = 1 if (cam == null or _can_see_through_tunnel(cam, cam_pos, BIOLAB_VAULT_N, biolab_morgue_door)) else 0

	var in_mall := z < -196.0 and absf(cam_pos.x) < 28.0
	if not debug_lock_env and world_env and world_env.environment:
		_update_plaza_ambient(cam_pos)
	# Sub-zone portal & sightline culling with 3m doorway hysteresis so strafing across thresholds never thrashes visibility!
	var show_boiler := 0
	if show_indoor == 1:
		if cam_pos.x > (6.5 if _last_boiler == 1 else 8.2):
			show_boiler = 1
		elif z > -10.5 and (cam == null or _is_portal_possibly_visible(cam, cam_pos, BOILER_DOOR)):
			show_boiler = 1
	var show_courtyard := 1 if (show_outdoor == 1 and not (in_mall and z < (-205.0 if _last_courtyard == 0 else -210.0))) else 0
	var show_cabin := 1 if (show_outdoor == 1 and z < (-15.0 if _last_cabin == 1 else -18.0) and z > (-151.0 if _last_cabin == 1 else -148.0)) else 0
	var show_sawmill := 1 if (show_outdoor == 1 and z < (-23.0 if _last_sawmill == 1 else -26.0) and z > (-171.0 if _last_sawmill == 1 else -168.0)) else 0
	var show_morgue := 1 if (show_outdoor == 1 and z < (-21.0 if _last_morgue == 1 else -24.0) and z > (-133.0 if _last_morgue == 1 else -130.0) and cam_pos.x < (27.0 if _last_morgue == 1 else 24.0)) else 0
	if in_biolab and show_outdoor == 1:
		show_morgue = 1
	var show_biolab := 0
	if in_biolab:
		show_biolab = 1
	elif show_indoor == 1 and z > -8.6 and cam_pos.x > -10.45 and cam_pos.x < 10.4:
		show_biolab = 1 if (cam == null or _is_portal_possibly_visible(cam, cam_pos, BIOLAB_DOOR)) else 0
	elif cam_pos.x < -18.2 and z < -40.2 and z > -56.8:
		show_biolab = 1 if (cam == null or _is_portal_possibly_visible(cam, cam_pos, biolab_morgue_door)) else 0
	# The wing's outer shell (walls / roofs) also stands in the courtyard skyline
	var show_biolab_shell := 1 if (show_biolab == 1 or show_courtyard == 1) else 0
	var show_forest := 1 if (show_outdoor == 1 and z < (-31.0 if _last_forest == 1 else -34.0)) else 0
	var show_side_trees := 1 if (show_outdoor == 1 and z < (-19.0 if _last_side_trees == 1 else -22.0) and not (in_mall and z < -208.0)) else 0
	if world_env and world_env.environment and not debug_lock_env and not is_compat:
		var env := world_env.environment
		# Keep photoreal SSAO contact shadows active across the ENTIRE playable world (Lobby, Courtyard, Forest & Deadline Mall!)
		var ssao_on := user_ssao_enabled
		var ssr_on := user_ssr_enabled and (in_mall or ((z > -27.5) and (quality_preset >= 2 or z > -9.0)))
		var ssil_on := user_ssao_enabled and quality_preset >= 1
		if env.ssao_enabled != ssao_on:
			env.ssao_enabled = ssao_on
		if env.ssil_enabled != ssil_on:
			env.ssil_enabled = ssil_on
		if env.ssr_enabled != ssr_on:
			env.ssr_enabled = ssr_on
		var want_ssr_steps := 12 if quality_preset <= 1 else 24
		if env.ssr_max_steps != want_ssr_steps:
			env.ssr_max_steps = want_ssr_steps
		if env.volumetric_fog_enabled != user_vol_fog_enabled:
			env.volumetric_fog_enabled = user_vol_fog_enabled
		# Rich indoor contact shadows (2.05 Lobby, 1.85 Mall) blending smoothly to grounded outdoor contact AO (1.42)
		var target_ssao := 2.05 if z > -14.0 else (1.85 if in_mall else 1.42)
		if ssao_on and absf(target_ssao - _last_ssao_t) > 0.02:
			_last_ssao_t = target_ssao
			env.ssao_intensity = target_ssao
	if not is_compat:
		var base_gi_on := user_voxel_gi_enabled
		for gi in voxel_gis:
			if is_instance_valid(gi):
				var gi_key := str(gi.get_meta("gi_key", ""))
				if gi_key == "lobby":
					gi.visible = base_gi_on and (show_indoor == 1)
				elif gi_key == "tunnel":
					gi.visible = base_gi_on and (quality_preset >= 2) and (show_tunnel == 1)
				elif gi_key == "cabin":
					gi.visible = base_gi_on and (quality_preset >= 2) and (show_cabin == 1)
	var out_fill_w := smoothstep(-16.0, -24.0, z)
	if absf(out_fill_w - _last_out_fill_w) > 0.01:
		_last_out_fill_w = out_fill_w
		for l in outdoor_fill_lights:
			if is_instance_valid(l) and l.has_meta("base_energy"):
				l.light_energy = float(l.get_meta("base_energy")) * out_fill_w
	if show_indoor != _last_indoor:
		_last_indoor = show_indoor
		var b_in := show_indoor == 1
		if lobby_group: lobby_group.visible = b_in
		if staircase_group: staircase_group.visible = b_in
		if alcove_group: alcove_group.visible = b_in
	if show_boiler != _last_boiler:
		_last_boiler = show_boiler
		if boiler_group: boiler_group.visible = (show_boiler == 1)
	if show_tunnel != _last_tunnel:
		_last_tunnel = show_tunnel
		if tunnel_group: tunnel_group.visible = (show_tunnel == 1)
	if show_courtyard != _last_courtyard:
		_last_courtyard = show_courtyard
		if courtyard_group: courtyard_group.visible = (show_courtyard == 1)
	if show_morgue != _last_morgue:
		_last_morgue = show_morgue
		if morgue_group: morgue_group.visible = (show_morgue == 1)
	if show_biolab != _last_biolab:
		_last_biolab = show_biolab
		if biolab_group: biolab_group.visible = (show_biolab == 1)
	if show_biolab_shell != _last_biolab_shell:
		_last_biolab_shell = show_biolab_shell
		if biolab_shell_group: biolab_shell_group.visible = (show_biolab_shell == 1)
	if show_cabin != _last_cabin:
		_last_cabin = show_cabin
		if cabin_group: cabin_group.visible = (show_cabin == 1)
	if show_sawmill != _last_sawmill:
		_last_sawmill = show_sawmill
		if sawmill_group: sawmill_group.visible = (show_sawmill == 1)
	if in_biolab or z < -8.2:
		_prefetch_deferred_outdoor()
	if show_outdoor == 1 or show_morgue == 1:
		_hydrate_deferred_outdoor()
	if show_outdoor != _last_outdoor:
		_last_outdoor = show_outdoor
		var b_out := show_outdoor == 1
		if snow_particles: snow_particles.visible = b_out
		if bg_horde_group: bg_horde_group.visible = b_out and z > -61.0
		for sb in _sky_beacons:
			if is_instance_valid(sb):
				sb.visible = b_out
	_update_forest_culling(cam_pos, show_forest == 1)
	if show_outdoor == 1:
		if bg_horde_group:
			var want_horde := z > -61.0
			if bg_horde_group.visible != want_horde:
				bg_horde_group.visible = want_horde
		if snow_particles:
			var in_morgue := cam_pos.x < -18.3 and cam_pos.x > -40.7 and z > -56.6 and z < -40.4
			var in_shed := cam_pos.x > 11.9 and cam_pos.x < 23.1 and z > -88.1 and z < -75.9
			snow_particles.visible = not in_morgue and not in_shed and not in_biolab and not is_inside_building(cam_pos)
			snow_particles.position.x = clampf(cam_pos.x, -70.0, 70.0)
			snow_particles.position.z = clampf(cam_pos.z - 4.0, -186.0, -44.0)
	if show_side_trees != _last_side_trees:
		_last_side_trees = show_side_trees
		var b_side := show_side_trees == 1
		for mmi in _tree_bucket_left:
			if is_instance_valid(mmi): mmi.visible = b_side
		for mmi in _tree_bucket_right:
			if is_instance_valid(mmi): mmi.visible = b_side


func set_all_zones_visible_for_bake(all_vis: bool) -> void:
	if all_vis:
		_hydrate_deferred_outdoor()
	if lobby_group: lobby_group.visible = all_vis
	if boiler_group: boiler_group.visible = all_vis
	if staircase_group: staircase_group.visible = all_vis
	if alcove_group: alcove_group.visible = all_vis
	if tunnel_group: tunnel_group.visible = all_vis
	if courtyard_group: courtyard_group.visible = all_vis
	if morgue_group: morgue_group.visible = all_vis
	if biolab_group: biolab_group.visible = all_vis
	if biolab_shell_group: biolab_shell_group.visible = all_vis
	if cabin_group: cabin_group.visible = all_vis
	if sawmill_group: sawmill_group.visible = all_vis
	if bg_horde_group: bg_horde_group.visible = all_vis
	if forest_group: forest_group.visible = all_vis
	for bz: Dictionary in building_zones:
		var bg: Node3D = bz["group"]
		if bg and is_instance_valid(bg):
			bg.visible = all_vis
	for mmi in _tree_bucket_left:
		if is_instance_valid(mmi): mmi.visible = all_vis
	for mmi in _tree_bucket_right:
		if is_instance_valid(mmi): mmi.visible = all_vis
	for sb in _sky_beacons:
		if is_instance_valid(sb): sb.visible = all_vis
	if not all_vis:
		_last_indoor = -1
		_last_boiler = -1
		_last_tunnel = -1
		_last_outdoor = -1
		_last_courtyard = -1
		_last_cabin = -1
		_last_sawmill = -1
		_last_morgue = -1
		_last_forest = -1
		_last_mall = -1
		_last_side_trees = -1
		_last_biolab = -1
		_last_biolab_shell = -1


func refresh_reflection_probes() -> void:
	for rp in reflection_probes:
		if is_instance_valid(rp):
			rp.visible = false
			rp.visible = true


const WORLD_GLB_LIST := [
	"grand_staircase_aaa", "reception_desk_aaa", "oak_dado", "fallen_stone_bank", "hewn_archway", "quarry_fall", "vault_brickfall", "splinter_heap", "admissions_gallery", "ward_door", "stripped_plaster", "cabin_facade", "arched_window",
	"folding_wooden_stool", "drawer_cabinet", "gothic_cabinet", "vintage_cabinet",
	"wooden_chair", "wooden_table", "wooden_bookshelf", "wheelchair",
	"hanging_industrial_lamp", "chandelier", "caged_sconce",
	"wooden_lantern", "lantern", "wine_barrel", "wooden_crate", "military_crate",
	"cardboard_box", "ammo_box", "medical_box", "books_set", "binder_notebook",
	"clipboard", "picture_frame", "trash_can", "trashbag", "vintage_crutches",
	"ornate_door", "rubble_boulder", "bark_debris",
	"tunnel_rubble_hero", "young_fir", "registration_machine", "winter_infected", "herringbone_blocks",
	"fir_tree", "dead_winter_tree", "fallen_spruce", "dry_windfall", "undergrowth_fern", "upper_spindle", "spruce_snag", "winter_pine", "fractured_bricks", "plaster_fall", "split_siding", "threshold_lining", "landing_portal", "porch_steps", "broken_spandrel", "broken_lime_plaster", "worn_oak_flight",
	"fallen_log", "dead_quiver_branch_01", "winter_grass",
	"zombie_tactical", "zombie_runner",
	"watchtower_aaa", "sawmill_log_stack", "diesel_generator_aaa", "sawmill_shed_aaa",
	"evidence_chest_aaa", "upgrade_bench_aaa", "modular_pipes",
	"prop_boiler", "prop_morgue_table", "prop_morgue_drawers", "prop_breach_gate", "prop_perk_cabinet", "prop_stair_collapse", "prop_gurney",
	"prop_trap_switch", "prop_trap_flame", "prop_trap_tesla", "prop_trap_ripsaw",
	"prop_bio_pod", "prop_decon_arch", "prop_control_console"
]


func _load_assets() -> void:
	for m in ["tunnel_vault_bay", "rubble_mound", "lamp_base", "lamp_shade", "pine_trunk", "pine_foliage"]:
		var p := "res://assets/meshes/%s.obj" % m
		if ResourceLoader.exists(p):
			meshes[m] = load(p)

	var is_web := OS.has_feature("web")
	if not is_web:
		# Parallel multi-threaded GLB + PBR texture loading across all CPU cores (skipping deferred outdoor GLBs!)
		for pref: String in ["plaster_peeling", "plaster_brick", "parquet_worn", "brick_vault", "tunnel_rubble", "concrete_rubble", "timber_weathered", "wood_carved", "tile_asylum", "metal_tactical", "bark_pine", "barrel_oak", "snow_pure", "snow_mud"]:
			for suf: String in ["albedo", "normal", "rough", "ao", "disp"]:
				TextureDedup.prefetch("res://assets/textures/%s_%s.jpg" % [pref, suf])
		var pending: Array[Array] = []
		for gname in WORLD_GLB_LIST:
			if (gname == "zombie_tactical" or gname == "zombie_runner") and ResourceLoader.exists("res://assets/baked/%s.scn" % gname):
				continue
			if _DEFERRED_OUTDOOR_GLBS.has(gname):
				continue
			var gp := "res://assets/models/%s.glb" % gname
			if ResourceLoader.exists(gp):
				TextureDedup.prefetch(gp, "PackedScene")
				pending.append([gname, gp])
		for item: Array in pending:
			glbs[str(item[0])] = TextureDedup.claim(str(item[1]))
	else:
		for gname in WORLD_GLB_LIST:
			if (gname == "zombie_tactical" or gname == "zombie_runner") and ResourceLoader.exists("res://assets/baked/%s.scn" % gname):
				continue
			var gp := "res://assets/models/%s.glb" % gname
			if ResourceLoader.exists(gp):
				glbs[gname] = load(gp)

	_build_materials()


func _prefetch_deferred_outdoor() -> void:
	if _outdoor_hydrated or _outdoor_prefetch_started or OS.has_feature("web"):
		return
	_outdoor_prefetch_started = true
	for gname: String in _DEFERRED_OUTDOOR_GLBS.keys():
		if glbs.has(gname) and glbs[gname] != null:
			continue
		TextureDedup.prefetch("res://assets/models/%s.glb" % gname, "PackedScene")


func _hydrate_deferred_outdoor() -> void:
	if _outdoor_hydrated:
		return
	_outdoor_hydrated = true
	if _deferred_outdoor_queue.is_empty():
		return
	_prefetch_deferred_outdoor()
	var loaded_keys: Array[String] = []
	for gname: String in _DEFERRED_OUTDOOR_GLBS.keys():
		var gp := "res://assets/models/%s.glb" % gname
		if not ResourceLoader.exists(gp):
			continue
		glbs[gname] = TextureDedup.claim(gp)
		loaded_keys.append(gname)
	var queue := _deferred_outdoor_queue.duplicate()
	_deferred_outdoor_queue.clear()
	for req: Dictionary in queue:
		var rtype := str(req["type"])
		if rtype == "courtyard_horde":
			_populate_courtyard_horde()
			continue
		var key := str(req["key"])
		if not glbs.has(key) or glbs[key] == null:
			continue
		if rtype == "glb":
			var holder := req["holder"] as Node3D
			if not is_instance_valid(holder):
				continue
			var mat_ov: Material = req["mat"]
			_populate_glb_into_holder(holder, key, mat_ov)
			if key == "cabin_facade" and is_instance_valid(cabin_group):
				_fit_cabin_doorway(cabin_group, holder)
			elif key == "prop_morgue_drawers" and bool(holder.get_meta("close_morgue_drawer", false)):
				var open_d := _find_named(holder, "DrawerDoorOpen")
				if open_d:
					open_d.rotation = Vector3.ZERO
		elif rtype == "spatial":
			var parent := req["parent"] as Node3D
			if not is_instance_valid(parent):
				continue
			_add_glb_spatial_chunks(parent, key, req["xfs"] as Array[Transform3D], req["mat"] as Material, float(req["lod_bias"]))
		elif rtype == "forest":
			var parent := req["parent"] as Node3D
			if not is_instance_valid(parent):
				continue
			_add_glb_forest_chunks(parent, key, req["xfs"] as Array[Transform3D], float(req["cell"]), float(req["vis_end"]), float(req["lod_bias"]))
	for k: String in loaded_keys:
		glbs.erase(k)
	_glb_compact_cache.clear()
	if _last_side_trees >= 0:
		var b_side := _last_side_trees == 1
		for mmi in _tree_bucket_left:
			if is_instance_valid(mmi): mmi.visible = b_side
		for mmi in _tree_bucket_right:
			if is_instance_valid(mmi): mmi.visible = b_side


func _load_assets_web_async(hud: BodycamHUD = null) -> void:
	var tree := get_tree()
	for m in ["tunnel_vault_bay", "rubble_mound", "lamp_base", "lamp_shade", "pine_trunk", "pine_foliage"]:
		var p := "res://assets/meshes/%s.obj" % m
		if ResourceLoader.exists(p):
			meshes[m] = load(p)
	if hud:
		hud.set_loading_status("LOADING WORLD ASSETS...", 0.05, 0, "PRELOADING ARCHITECTURE MESHES")
	await tree.process_frame

	var total := WORLD_GLB_LIST.size()
	var t0 := Time.get_ticks_msec()
	for i in range(total):
		var gname: String = WORLD_GLB_LIST[i]
		if (gname == "zombie_tactical" or gname == "zombie_runner") and ResourceLoader.exists("res://assets/baked/%s.scn" % gname):
			continue
		var gp := "res://assets/models/%s.glb" % gname
		if ResourceLoader.exists(gp):
			glbs[gname] = load(gp)
		if Time.get_ticks_msec() - t0 >= 10 or i == total - 1:
			if hud:
				var frac := float(i + 1) / float(maxi(total, 1))
				hud.set_loading_status("LOADING WORLD ASSETS...", 0.05 + frac * 0.15, 0, "%d / %d ENVIRONMENT MODELS" % [i + 1, total])
			await tree.process_frame
			t0 = Time.get_ticks_msec()

	if hud:
		hud.set_loading_status("COMPILING SURFACE MATERIALS...", 0.22, 0, "PBR TEXTURES & WEATHERED SHADERS")
	await tree.process_frame
	_build_materials()
	if hud:
		hud.set_loading_status("SURFACE MATERIALS READY", 0.24, 0, "ENVIRONMENT ASSETS LOADED")
	await tree.process_frame


func _build_materials() -> void:

	# PALE weathered plaster for Panel 6 stairwell so dark carved balusters & bold graffiti POP!
	mats["plaster"] = _make_weathered("plaster_peeling", Color(0.98, 0.96, 0.90), 0.30, 0.78, 2.05, 0.88, 0.36, 1.35, 0.30)
	mats["plaster_brick"] = _make_weathered("plaster_brick", Color(0.92, 0.90, 0.85), 0.34, 0.86, 2.35, 0.86, 0.44, 1.45, 0.36, 0.020, true)
	mats["parquet"] = _make_weathered("parquet_worn", Color(0.76, 0.70, 0.62), 0.27, 0.85, 1.55, 0.84, 0.36, 0.12, 0.14)
	mats["brick"] = _make_weathered("brick_vault", Color(0.84, 0.78, 0.72), 0.44, 1.02, 2.45, 0.78, 0.34, 1.15, 0.56, 0.026, true)
	var b_vault := (mats["brick"] as ShaderMaterial).duplicate() as ShaderMaterial
	b_vault.set_shader_parameter("use_mesh_uv", true)
	b_vault.set_shader_parameter("uv_scale", 0.46)
	b_vault.set_shader_parameter("detail_scale", 1.10)
	b_vault.set_shader_parameter("pom_depth", 0.028)
	b_vault.set_shader_parameter("is_brick", true)
	b_vault.set_meta(&"surface", "brick")
	mats["brick_vault"] = b_vault
	_pom_materials.append(b_vault)
	mats["tunnel_floor"] = _make_weathered("tunnel_rubble", Color(0.66, 0.63, 0.59), 0.52, 1.25, 2.50, 0.52, 0.28, 0.35, 0.75, 0.0, false)
	mats["concrete"] = _make_weathered("concrete_rubble", Color(0.94, 0.93, 0.90), 0.40, 0.98, 2.25, 0.68, 0.36, 0.65, 0.52, 0.014, false)
	mats["timber"] = _make_weathered("timber_weathered", Color(0.80, 0.77, 0.72), 0.40, 0.95, 2.05, 0.88, 0.42, 1.10, 0.32)
	mats["wood_carved"] = _make_pbr("wood_carved", 0.58, 0.0, Color(0.78, 0.75, 0.70), Vector3(1.0, 1.0, 1.0), 1.55, false)
	# Long lobby dado runs (up to 19.8 m x 1.44 m): box UVs stretched the panel texture 14:1 along the wall; world
	# triplanar keeps the carved oak at its real ~1.1 m repeat on every face
	mats["wood_dado"] = _make_pbr("wood_carved", 0.58, 0.0, Color(0.78, 0.75, 0.70), Vector3(0.9, 0.9, 0.9), 1.55, true)
	mats["tile"] = _make_pbr("tile_asylum", 0.66, 0.0, Color(0.55, 0.55, 0.52), Vector3(0.55, 0.55, 0.55), 1.5, true)
	mats["metal"] = _make_pbr("metal_tactical", 0.48, 0.78, Color(0.56, 0.58, 0.60), Vector3(1.0, 1.0, 1.0), 1.25, false)
	mats["bark"] = _make_pbr("bark_pine", 0.95, 0.0, Color(0.68, 0.65, 0.60), Vector3(1.0, 2.5, 1.0), 1.8, false)
	mats["barrel"] = _make_pbr("barrel_oak", 0.84, 0.12, Color(0.90, 0.86, 0.82), Vector3(1.0, 1.0, 1.0), 1.5, false)

	var smat := ShaderMaterial.new()
	var snow_shader := load("res://shaders/wet_snow_ground.gdshader") as Shader
	# Route the ground shader's height and normal samples through the same foundation pads as the heightfield.
	var graded := Shader.new()
	const HEIGHT_INCLUDE := '#include "res://shaders/snow_height.gdshaderinc"'
	graded.code = snow_shader.code.replace(HEIGHT_INCLUDE, HEIGHT_INCLUDE + """
uniform vec4 cabin_pad;
uniform vec4 shed_pad;
float pad_distance(vec2 p, vec4 pad) {
	return max(abs(p.x - pad.x) - pad.z, abs(p.y - pad.y) - pad.w);
}
float graded_snow(vec2 p) {
	float d = min(pad_distance(p, cabin_pad), pad_distance(p, shed_pad));
	return mix(0.035, snow_height_fast(p), smoothstep(0.0, 2.5, d));
}
#define snow_height_fast graded_snow
""")
	smat.shader = graded
	smat.set_shader_parameter("cabin_pad", CABIN_SNOW_PAD)
	smat.set_shader_parameter("shed_pad", SHED_SNOW_PAD)
	smat.set_shader_parameter("snow_albedo", load("res://assets/textures/snow_clean_albedo.jpg"))
	smat.set_shader_parameter("snow_normal", load("res://assets/textures/snow_pure_normal.jpg"))
	smat.set_shader_parameter("snow_disp", load("res://assets/textures/snow_pure_disp.jpg"))
	smat.set_shader_parameter("tracks_albedo", load("res://assets/textures/powder_tracks.jpg"))
	smat.set_shader_parameter("tracks_normal", load("res://assets/textures/powder_microrelief.jpg"))
	smat.set_shader_parameter("tracks_height", load("res://assets/textures/powder_imprints.jpg"))
	smat.set_shader_parameter("mud_albedo", load("res://assets/textures/snow_mud_albedo.jpg"))
	smat.set_shader_parameter("mud_normal", load("res://assets/textures/snow_mud_normal.jpg"))
	smat.set_shader_parameter("mud_disp", load("res://assets/textures/snow_mud_disp.jpg"))
	smat.set_shader_parameter("mud_ao", load("res://assets/textures/snow_mud_ao.jpg"))
	smat.set_shader_parameter("mud_rough", load("res://assets/textures/snow_mud_rough.jpg"))
	smat.set_shader_parameter("churned_albedo", load("res://assets/textures/churned_snow.jpg"))
	smat.set_shader_parameter("churned_normal", load("res://assets/textures/churned_normal.jpg"))
	smat.set_shader_parameter("churned_height", load("res://assets/textures/churned_height.jpg"))
	mats["snow_ground"] = smat
	_pom_materials.append(smat)

	var lshade := ShaderMaterial.new()
	lshade.shader = load("res://shaders/linen_shade.gdshader")
	mats["lamp_shade"] = lshade

	var bulb := StandardMaterial3D.new()
	bulb.albedo_color = Color(1.0, 0.94, 0.82)
	bulb.emission_enabled = true
	bulb.emission = Color(1.0, 0.88, 0.66)
	bulb.emission_energy_multiplier = 7.8
	mats["bulb_warm"] = bulb

	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.42, 0.40, 0.34)
	paper.roughness = 0.94
	mats["old_paper"] = paper

	mats["plaster"].set_meta(&"surface", "plaster")
	mats["plaster_brick"].set_meta(&"surface", "plaster")
	mats["parquet"].set_meta(&"surface", "wood")
	mats["brick"].set_meta(&"surface", "brick")
	mats["tunnel_floor"].set_meta(&"surface", "stone")
	mats["concrete"].set_meta(&"surface", "stone")
	mats["timber"].set_meta(&"surface", "wood")
	mats["wood_carved"].set_meta(&"surface", "wood")
	mats["wood_dado"].set_meta(&"surface", "wood")
	mats["tile"].set_meta(&"surface", "tile")
	mats["metal"].set_meta(&"surface", "metal")
	mats["bark"].set_meta(&"surface", "wood")
	mats["barrel"].set_meta(&"surface", "wood")
	mats["snow_ground"].set_meta(&"surface", "snow")
	mats["old_paper"].set_meta(&"surface", "wood")


func _make_weathered(prefix: String, tint := Color.WHITE, uv_sc := 0.32, det_sc := 0.85,
		n_depth := 1.95, r_mult := 0.86, grime := 0.46, damp_h := 1.25, wet := 0.38,
		pom_d := 0.0, brick_flag := false, mesh_uv := false) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = TextureDedup.claim("res://shaders/arch_weathered.gdshader")
	mat.set_shader_parameter("albedo_tex", TextureDedup.claim("res://assets/textures/%s_albedo.jpg" % prefix))
	mat.set_shader_parameter("normal_tex", TextureDedup.claim("res://assets/textures/%s_normal.jpg" % prefix))
	mat.set_shader_parameter("rough_tex", TextureDedup.claim("res://assets/textures/%s_rough.jpg" % prefix))
	mat.set_shader_parameter("ao_tex", TextureDedup.claim("res://assets/textures/%s_ao.jpg" % prefix))
	var disp_p := "res://assets/textures/%s_disp.jpg" % prefix
	if ResourceLoader.exists(disp_p):
		mat.set_shader_parameter("disp_tex", TextureDedup.claim(disp_p))
	mat.set_shader_parameter("tint_color", tint)
	mat.set_shader_parameter("uv_scale", uv_sc)
	mat.set_shader_parameter("detail_scale", det_sc)
	mat.set_shader_parameter("normal_depth", n_depth)
	mat.set_shader_parameter("roughness_mult", r_mult)
	mat.set_shader_parameter("grime_strength", grime)
	mat.set_shader_parameter("floor_damp_height", damp_h)
	mat.set_shader_parameter("wet_strength", wet)
	mat.set_shader_parameter("pom_depth", pom_d)
	mat.set_shader_parameter("is_brick", brick_flag)
	mat.set_shader_parameter("use_mesh_uv", mesh_uv)
	_pom_materials.append(mat)
	return mat


func _make_pbr(prefix: String, rough := 1.0, metal := 0.0, tint := Color.WHITE,
		uv := Vector3.ONE, n_scale := 1.3, triplanar := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = TextureDedup.claim("res://assets/textures/%s_albedo.jpg" % prefix)
	mat.normal_enabled = true
	mat.normal_texture = TextureDedup.claim("res://assets/textures/%s_normal.jpg" % prefix)
	mat.normal_scale = n_scale
	mat.roughness_texture = TextureDedup.claim("res://assets/textures/%s_rough.jpg" % prefix)
	mat.roughness = rough
	mat.ao_enabled = true
	mat.ao_texture = TextureDedup.claim("res://assets/textures/%s_ao.jpg" % prefix)
	mat.ao_light_affect = 0.72
	mat.metallic = metal
	mat.albedo_color = tint
	mat.uv1_scale = uv
	mat.uv1_triplanar = triplanar
	mat.uv1_world_triplanar = triplanar
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat


func _add_graffiti_mural(parent: Node3D, pos: Vector3, size_xy: Vector2, rot_deg: Vector3,
		tex_name := "ward_inscriptions_0.png", alpha := 0.98) -> void:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size_xy
	mi.mesh = qm
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = load("res://assets/textures/%s" % tex_name)
	sm.albedo_color = Color(0.94, 0.92, 0.88, alpha)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.roughness = 0.94
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = sm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _infer_surface_from_key(key: String) -> String:
	var k := key.to_lower()
	if "metal" in k or "pipe" in k or "sconce" in k or "lamp" in k or "wheelchair" in k or "medical" in k or "ammo" in k or "machine" in k or "chandelier" in k or "lantern" in k or "can" in k:
		return "metal"
	if "brick" in k:
		return "brick"
	if "stone" in k or "rubble" in k or "rock" in k or "quarry" in k or "archway" in k:
		return "stone"
	if "wood" in k or "oak" in k or "desk" in k or "cabinet" in k or "chair" in k or "table" in k or "shelf" in k or "crate" in k or "door" in k or "stool" in k or "barrel" in k or "cabin" in k or "siding" in k or "porch" in k or "stair" in k or "spindle" in k or "log" in k or "tree" in k or "fir" in k or "spruce" in k or "bark" in k or "crutches" in k:
		return "wood"
	return "plaster"


func _tag_static_bodies(n: Node, surf: String) -> void:
	if n is CollisionObject3D:
		(n as CollisionObject3D).set_meta(&"surface", surf)
		n.set_meta(&"surface_type", "concrete" if surf in ["brick", "stone", "plaster"] else surf)
	for c in n.get_children():
		_tag_static_bodies(c, surf)


func _get_compacted_glb_parts(key: String) -> Array:
	if _glb_compact_cache.has(key):
		return _glb_compact_cache[key]
	if _NO_COMPACT_GLBS.has(key) or not glbs.has(key) or glbs[key] == null:
		_glb_compact_cache[key] = []
		return []
	var inst: Node3D = glbs[key].instantiate()
	TextureDedup.dedup_subtree(inst)
	_optimize_glb_meshes(inst, key)
	var has_non_mesh := false
	for ch in inst.find_children("*", "", true, false):
		if ch is CollisionObject3D or ch is Light3D or ch is AnimationPlayer or ch is Skeleton3D:
			has_non_mesh = true
			break
	if has_non_mesh:
		inst.free()
		_glb_compact_cache[key] = []
		return []
	var meshes_found: Array = inst.find_children("*", "MeshInstance3D", true, false)
	if inst is MeshInstance3D:
		meshes_found.append(inst)
	if meshes_found.is_empty():
		inst.free()
		_glb_compact_cache[key] = []
		return []
	var total_surfs := 0
	var total_verts := 0
	var mat_groups: Dictionary = {} # mat_id -> {mat, items: [{mi, si, xf}]}
	var can_weld := true
	for mn in meshes_found:
		var mi := mn as MeshInstance3D
		if mi.mesh == null or mi.skin != null or mi.mesh.get_blend_shape_count() > 0:
			can_weld = false
			break
		var xf := Transform3D.IDENTITY
		var q: Node3D = mi
		while q != null and q != inst:
			xf = q.transform * xf
			q = q.get_parent() as Node3D
		for si in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(si)
			if mat == null or mi.mesh.surface_get_primitive_type(si) != Mesh.PRIMITIVE_TRIANGLES:
				can_weld = false
				break
			total_surfs += 1
			total_verts += mi.mesh.surface_get_array_len(si)
			var mid := mat.get_instance_id()
			if not mat_groups.has(mid):
				mat_groups[mid] = {"mat": mat, "src": mi, "items": []}
			(mat_groups[mid]["items"] as Array).append({"mesh": mi.mesh, "si": si, "xf": xf})
		if not can_weld:
			break
	var out_parts: Array = []
	# Only SurfaceTool-weld low/medium-poly multi-part props (<= 8.5k verts): heavy hero architecture keeps its
	# native imported Mesh LOD pyramid intact (saving 150k+ GPU tris/frame while welding crates/lamps/windows)!
	if can_weld and total_surfs > mat_groups.size() and total_verts <= 8500:
		# Weld multi-part scanned GLBs by shared material (e.g. arched_window 24->2, caged_sconce 11->2, military_crate 10->1)!
		for mid in mat_groups.keys():
			var grp: Dictionary = mat_groups[mid]
			var src := grp["src"] as MeshInstance3D
			var items: Array = grp["items"]
			var m_out: Mesh
			var xf_out := Transform3D.IDENTITY
			if items.size() == 1 and (items[0]["mesh"] as Mesh).get_surface_count() == 1:
				m_out = items[0]["mesh"] as Mesh
				xf_out = items[0]["xf"] as Transform3D
			else:
				var batch_items: Array[Dictionary] = []
				batch_items.resize(items.size())
				for bi in items.size():
					var item: Dictionary = items[bi]
					batch_items[bi] = {"mesh": item["mesh"] as Mesh, "surface": int(item["si"]), "xf": item["xf"] as Transform3D}
				m_out = FastMeshBatch.merge_items(batch_items)
			out_parts.append({
				"mesh": m_out, "mat": grp["mat"] as Material, "xf": xf_out,
				"cast_shadow": int(src.cast_shadow), "lod_bias": src.lod_bias,
				"vis_end": src.visibility_range_end, "vis_margin": src.visibility_range_end_margin,
				"vis_mode": int(src.visibility_range_fade_mode),
			})
	elif can_weld:
		# Already compact (<=1 surface per material): still cache its MeshInstance parts to skip repeat instantiate()!
		for mn2 in meshes_found:
			var mi2 := mn2 as MeshInstance3D
			var xf2 := Transform3D.IDENTITY
			var q2: Node3D = mi2
			while q2 != null and q2 != inst:
				xf2 = q2.transform * xf2
				q2 = q2.get_parent() as Node3D
			var ov_mat: Material = mi2.material_override
			if ov_mat == null and mi2.mesh.get_surface_count() == 1:
				ov_mat = mi2.get_active_material(0)
			var surf_ovs: Array = []
			if ov_mat == null:
				for si2 in mi2.mesh.get_surface_count():
					surf_ovs.append(mi2.get_surface_override_material(si2))
			out_parts.append({
				"mesh": mi2.mesh, "mat": ov_mat, "surf_ovs": surf_ovs, "xf": xf2,
				"cast_shadow": int(mi2.cast_shadow), "lod_bias": mi2.lod_bias,
				"vis_end": mi2.visibility_range_end, "vis_margin": mi2.visibility_range_end_margin,
				"vis_mode": int(mi2.visibility_range_fade_mode),
			})
	inst.free()
	_glb_compact_cache[key] = out_parts
	return out_parts


func _populate_glb_into_holder(holder: Node3D, key: String, mat_override: Material) -> void:
	if mat_override == null:
		var parts := _get_compacted_glb_parts(key)
		if not parts.is_empty():
			for p: Dictionary in parts:
				var mi := MeshInstance3D.new()
				mi.name = "Part"
				mi.mesh = p["mesh"] as Mesh
				mi.transform = p["xf"] as Transform3D
				if p["mat"] != null:
					mi.material_override = p["mat"] as Material
				elif p.has("surf_ovs"):
					var sovs: Array = p["surf_ovs"]
					for si in range(sovs.size()):
						if sovs[si] != null:
							mi.set_surface_override_material(si, sovs[si] as Material)
				mi.cast_shadow = int(p["cast_shadow"]) as GeometryInstance3D.ShadowCastingSetting
				mi.lod_bias = float(p["lod_bias"])
				var ve := float(p["vis_end"])
				if ve > 0.0:
					mi.visibility_range_end = ve
					mi.visibility_range_end_margin = float(p["vis_margin"])
					mi.visibility_range_fade_mode = int(p["vis_mode"]) as GeometryInstance3D.VisibilityRangeFadeMode
				holder.add_child(mi)
			return
	var inst: Node3D = glbs[key].instantiate()
	TextureDedup.dedup_subtree(inst)
	if mat_override:
		_apply_mat_recursive(inst, mat_override)
	_optimize_glb_meshes(inst, key)
	var surf := _infer_surface_from_key(key)
	if mat_override and mat_override.has_meta(&"surface"):
		surf = str(mat_override.get_meta(&"surface"))
	_tag_static_bodies(inst, surf)
	holder.add_child(inst)


func _add_glb(parent: Node3D, key: String, pos: Vector3, rot := Vector3.ZERO,
		scl := Vector3.ONE, with_box_col := Vector3.ZERO, mat_override: Material = null) -> Node3D:
	if not glbs.has(key) or glbs[key] == null:
		if not _outdoor_hydrated and _DEFERRED_OUTDOOR_GLBS.has(key) and ResourceLoader.exists("res://assets/models/%s.glb" % key):
			var holder := Node3D.new()
			holder.name = key
			holder.position = pos
			holder.rotation = rot
			holder.scale = scl
			parent.add_child(holder)
			if with_box_col != Vector3.ZERO:
				var surf_d := _infer_surface_from_key(key)
				if mat_override and mat_override.has_meta(&"surface"):
					surf_d = str(mat_override.get_meta(&"surface"))
				var sb_d := StaticBody3D.new()
				sb_d.collision_layer = 1
				sb_d.set_meta(&"surface", surf_d)
				sb_d.set_meta(&"surface_type", "concrete" if surf_d in ["brick", "stone", "plaster"] else surf_d)
				var cs_d := CollisionShape3D.new()
				var sh_d := BoxShape3D.new()
				sh_d.size = with_box_col
				cs_d.shape = sh_d
				cs_d.position = Vector3(0, with_box_col.y * 0.5, 0)
				sb_d.add_child(cs_d)
				holder.add_child(sb_d)
			_deferred_outdoor_queue.append({"type": "glb", "holder": holder, "key": key, "mat": mat_override})
			return holder
		return null
	var surf := _infer_surface_from_key(key)
	if mat_override and mat_override.has_meta(&"surface"):
		surf = str(mat_override.get_meta(&"surface"))
	var inst: Node3D
	if mat_override == null and not _NO_COMPACT_GLBS.has(key):
		var parts := _get_compacted_glb_parts(key)
		if not parts.is_empty():
			inst = Node3D.new()
			inst.name = key
			inst.position = pos
			inst.rotation = rot
			inst.scale = scl
			for p: Dictionary in parts:
				var mi := MeshInstance3D.new()
				mi.name = "Part"
				mi.mesh = p["mesh"] as Mesh
				mi.transform = p["xf"] as Transform3D
				if p["mat"] != null:
					mi.material_override = p["mat"] as Material
				elif p.has("surf_ovs"):
					var sovs: Array = p["surf_ovs"]
					for si in range(sovs.size()):
						if sovs[si] != null:
							mi.set_surface_override_material(si, sovs[si] as Material)
				mi.cast_shadow = int(p["cast_shadow"]) as GeometryInstance3D.ShadowCastingSetting
				mi.lod_bias = float(p["lod_bias"])
				var ve := float(p["vis_end"])
				if ve > 0.0:
					mi.visibility_range_end = ve
					mi.visibility_range_end_margin = float(p["vis_margin"])
					mi.visibility_range_fade_mode = int(p["vis_mode"]) as GeometryInstance3D.VisibilityRangeFadeMode
				inst.add_child(mi)
			parent.add_child(inst)
			if with_box_col != Vector3.ZERO:
				var sb_c := StaticBody3D.new()
				sb_c.collision_layer = 1
				sb_c.set_meta(&"surface", surf)
				sb_c.set_meta(&"surface_type", "concrete" if surf in ["brick", "stone", "plaster"] else surf)
				var cs_c := CollisionShape3D.new()
				var sh_c := BoxShape3D.new()
				sh_c.size = with_box_col
				cs_c.shape = sh_c
				cs_c.position = Vector3(0, with_box_col.y * 0.5, 0)
				sb_c.add_child(cs_c)
				inst.add_child(sb_c)
			return inst
	inst = glbs[key].instantiate()
	inst.position = pos
	inst.rotation = rot
	inst.scale = scl
	TextureDedup.dedup_subtree(inst)
	if mat_override:
		_apply_mat_recursive(inst, mat_override)
	_optimize_glb_meshes(inst, key)
	_tag_static_bodies(inst, surf)
	parent.add_child(inst)
	if with_box_col != Vector3.ZERO:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		sb.set_meta(&"surface", surf)
		sb.set_meta(&"surface_type", "concrete" if surf in ["brick", "stone", "plaster"] else surf)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = with_box_col
		cs.shape = sh
		cs.position = Vector3(0, with_box_col.y * 0.5, 0)
		sb.add_child(cs)
		inst.add_child(sb)
	return inst


func _optimize_glb_meshes(root: Node, key: String) -> void:
	var no_shadow := NO_SHADOW_GLBS.has(key) or MICRO_DEBRIS_GLBS.has(key) or TREE_GLBS.has(key)
	var bias := 1.0
	var vis_end := 0.0
	var vis_margin := 0.0
	if MICRO_DEBRIS_GLBS.has(key):
		bias = MICRO_DEBRIS_GLBS[key]
		vis_end = 52.0
		vis_margin = 10.0
	elif SMALL_CLUTTER_GLBS.has(key):
		bias = SMALL_CLUTTER_GLBS[key]
		vis_end = 28.0
		vis_margin = 6.0
	elif NO_SHADOW_GLBS.has(key):
		bias = NO_SHADOW_GLBS[key]
	elif TREE_GLBS.has(key):
		bias = TREE_GLBS[key]
	elif HERO_LOD_GLBS.has(key):
		bias = HERO_LOD_GLBS[key]
	_apply_mesh_perf_recursive(root, no_shadow, bias, vis_end, vis_margin)


func _apply_mesh_perf_recursive(n: Node, no_shadow: bool, bias: float, vis_end: float, vis_margin := 0.0) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if no_shadow:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.lod_bias = bias
		if mi.material_override != null:
			var fixed_ov := _foliage_material(mi.material_override)
			if fixed_ov != mi.material_override:
				mi.material_override = fixed_ov
		elif mi.mesh:
			for si in range(mi.mesh.get_surface_count()):
				var cur_m := mi.get_active_material(si)
				var fixed_m := _foliage_material(cur_m)
				if fixed_m != cur_m:
					mi.set_surface_override_material(si, fixed_m)
		if vis_end > 0.0:
			mi.visibility_range_end = vis_end
			mi.visibility_range_end_margin = vis_margin
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		else:
			mi.visibility_range_end = 0.0
	for c in n.get_children():
		_apply_mesh_perf_recursive(c, no_shadow, bias, vis_end, vis_margin)


func _apply_mat_recursive(n: Node, mat: Material) -> void:
	if n is MeshInstance3D:
		n.material_override = mat
	for c in n.get_children():
		_apply_mat_recursive(c, mat)


func _setup_environment() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	var is_compat := _is_compat_renderer()
	if _skip_sky_on_setup:
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.0, 0.0, 0.0)
		env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	else:
		var sky := Sky.new()
		var sky_mat := ProceduralSkyMaterial.new()
		sky_mat.sky_top_color = Color(0.002, 0.004, 0.008)
		sky_mat.sky_horizon_color = Color(0.018, 0.024, 0.036)
		sky_mat.ground_bottom_color = Color(0.001, 0.001, 0.002)
		sky_mat.ground_horizon_color = Color(0.004, 0.006, 0.009)
		sky_mat.sky_curve = 0.22
		sky_mat.energy_multiplier = 0.28
		sky_mat.sun_angle_max = 0.0
		sky.sky_material = sky_mat
		env.background_mode = Environment.BG_SKY
		env.sky = sky
		env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.background_energy_multiplier = 0.14 if is_compat else 0.10
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.018, 0.022, 0.030) if is_compat else Color(0.008, 0.010, 0.014)
	env.ambient_light_energy = 0.055 if is_compat else 0.002
	env.ambient_light_sky_contribution = 0.0

	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.24 if is_compat else 1.08
	env.tonemap_agx_white = 10.5
	env.tonemap_agx_contrast = 1.30
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.11
	env.adjustment_saturation = 0.90
	env.adjustment_brightness = 1.0
	env.sdfgi_enabled = false

	if is_compat:
		env.fog_enabled = true
		env.fog_light_color = Color(0.08, 0.10, 0.14)
		env.fog_density = 0.015
	else:
		env.ssao_enabled = true
		env.ssao_radius = 0.72
		env.ssao_intensity = 2.05
		env.ssao_power = 1.65
		env.ssao_horizon = 0.06
		env.ssao_light_affect = 0.48
		# Real-time Screen-Space Indirect Lighting on Desktop Forward+ High/Ultra: fire, flashlight & neon signs bounce!
		env.ssil_enabled = quality_preset >= 1
		env.ssil_radius = 2.4
		env.ssil_intensity = 0.72
		env.ssil_sharpness = 0.88
		env.ssil_normal_rejection = 0.90
		env.ssr_enabled = true
		env.ssr_max_steps = 12 if quality_preset <= 1 else 24
		env.ssr_fade_in = 0.18
		env.ssr_fade_out = 1.65
		env.ssr_depth_tolerance = 0.35

		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.012
		env.volumetric_fog_albedo = Color(0.26, 0.28, 0.32)
		env.volumetric_fog_emission = Color(0.0, 0.0, 0.0)
		env.volumetric_fog_emission_energy = 0.0
		env.volumetric_fog_anisotropy = 0.65
		env.volumetric_fog_length = 38.0
		env.volumetric_fog_detail_spread = 2.0

	env.glow_enabled = true
	env.glow_normalized = true
	env.glow_intensity = 0.48
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.75
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN

	world_env.environment = env
	add_child(world_env)

	var is_compat_init := _is_compat_renderer()
	moon_light = DirectionalLight3D.new()
	moon_light.light_color = Color(0.46, 0.58, 0.82)
	moon_light.light_energy = 0.0 if is_compat_init else 0.24
	moon_light.light_volumetric_fog_energy = 0.06
	moon_light.light_bake_mode = Light3D.BAKE_DISABLED
	moon_light.shadow_enabled = false
	# On gl_compatibility (WebGL2), keep moon_light permanently visible (at energy=0 indoors) so stepping outdoors
	# or toggling daylight NEVER changes the active DirectionalLight3D count (eliminates 2.6s outdoor shader compiles!)
	moon_light.visible = is_compat_init
	moon_light.rotation_degrees = Vector3(-38.0, 28.0, 0.0)
	add_child(moon_light)

	lightning_light = DirectionalLight3D.new()
	lightning_light.light_color = Color(0.72, 0.82, 1.0)
	lightning_light.light_energy = 0.0
	lightning_light.light_volumetric_fog_energy = 0.0
	lightning_light.light_bake_mode = Light3D.BAKE_DISABLED
	lightning_light.shadow_enabled = false
	lightning_light.visible = false
	lightning_light.rotation_degrees = Vector3(-42.0, 22.0, 0.0)
	add_child(lightning_light)


func set_daylight_mode(enabled: bool) -> void:
	daylight_mode = enabled
	_mall_ambient_weight = -1.0
	# Web forest clutter range follows the fog: clear daylight shows much further than the night fog
	for gi in _web_forest_clutter:
		if is_instance_valid(gi):
			gi.visibility_range_end = WEB_FOREST_CLUTTER_RANGE_DAY if daylight_mode else WEB_FOREST_CLUTTER_RANGE
	if world_env == null or world_env.environment == null:
		return
	var env := world_env.environment
	var sky_mat := env.sky.sky_material as ProceduralSkyMaterial if (env.sky != null) else null
	var is_compat := _is_compat_renderer()
	if daylight_mode:
		# Raw overcast winter bodycam daylight (cool desaturated slate sky + crisp low-angle winter sun, zero toy CG blue)
		if sky_mat:
			sky_mat.sky_top_color = Color(0.24, 0.30, 0.38)
			sky_mat.sky_horizon_color = Color(0.62, 0.66, 0.72)
			sky_mat.ground_bottom_color = Color(0.24, 0.27, 0.31)
			sky_mat.ground_horizon_color = Color(0.50, 0.54, 0.60)
			sky_mat.sky_curve = 0.18
			sky_mat.energy_multiplier = 1.02
			sky_mat.sun_angle_max = 14.0
		env.background_energy_multiplier = 0.95
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_sky_contribution = 0.72
		env.ambient_light_energy = 0.68
		env.tonemap_exposure = 0.78 if not is_compat else 0.92
		if is_compat:
			env.fog_enabled = true
			env.fog_light_color = Color(0.60, 0.64, 0.70)
			env.fog_density = 0.0062
		else:
			env.volumetric_fog_density = 0.0044
			env.volumetric_fog_albedo = Color(0.68, 0.72, 0.78)
			env.volumetric_fog_length = 68.0
		if moon_light:
			moon_light.visible = true
			moon_light.light_color = Color(1.0, 0.95, 0.88)
			moon_light.light_energy = 2.60
			moon_light.light_volumetric_fog_energy = 0.42
			moon_light.shadow_enabled = not is_compat
			moon_light.shadow_blur = 1.35
			moon_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			moon_light.directional_shadow_max_distance = 75.0
			moon_light.rotation_degrees = Vector3(-28.0, 128.0, 0.0)
	else:
		if sky_mat:
			sky_mat.sky_top_color = Color(0.002, 0.004, 0.008)
			sky_mat.sky_horizon_color = Color(0.018, 0.024, 0.036)
			sky_mat.ground_bottom_color = Color(0.001, 0.001, 0.002)
			sky_mat.ground_horizon_color = Color(0.004, 0.006, 0.009)
			sky_mat.sky_curve = 0.22
			sky_mat.energy_multiplier = 0.28
			sky_mat.sun_angle_max = 0.0
		env.background_energy_multiplier = 0.14 if is_compat else 0.10
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.018, 0.022, 0.030) if is_compat else Color(0.008, 0.010, 0.014)
		env.ambient_light_energy = _night_ambient_energy()
		env.ambient_light_sky_contribution = 0.0
		env.tonemap_exposure = 1.24 if is_compat else 1.06
		if is_compat:
			env.fog_enabled = true
			env.fog_light_color = Color(0.08, 0.10, 0.14)
			env.fog_density = 0.015
		else:
			env.volumetric_fog_density = 0.012
			env.volumetric_fog_albedo = Color(0.26, 0.28, 0.32)
			env.volumetric_fog_length = 38.0
		if moon_light:
			moon_light.visible = is_compat
			moon_light.shadow_enabled = false
			moon_light.light_color = Color(0.46, 0.58, 0.82)
			moon_light.light_energy = 0.0 if is_compat else 0.24
			moon_light.light_volumetric_fog_energy = 0.06
			moon_light.rotation_degrees = Vector3(-38.0, 28.0, 0.0)
	_apply_real_bodycam_lighting()


# ---------------------------------------------------------------------------------------------------------------------
# BODYCAM MODE = REAL BODYCAM night lighting: warm fixtures brown out to ~15-22 % and the night ambient / VoxelGI bounce
# drop, so most corridors sit in true black and the weapon-mounted light carries the frame. Fixtures are dimmed through
# light_color (energy * colour), so every system that drives light_energy (flicker, shootable lamps, blackout surges,
# generator power) keeps working untouched. Saturated red / amber / green / electric-blue cue lights stay full strength.
# Shadows and the Web zero-shadow rules are not touched. Daylight mode and CLASSIC TACTICAL restore the exact originals.
# ---------------------------------------------------------------------------------------------------------------------
const RB_AMBIENT_K := 0.4
const RB_GI_K := 0.45
var real_bodycam_lighting: bool = false
var _rb_applied: bool = false
var _rb_lights: Array = [] # [Light3D, original light_color]
var _rb_gi: Array = [] # [VoxelGIData, original energy]


func set_real_bodycam_lighting(enabled: bool) -> void:
	real_bodycam_lighting = enabled
	_apply_real_bodycam_lighting()


func _rb_ambient_k() -> float:
	return RB_AMBIENT_K if (real_bodycam_lighting and not daylight_mode) else 1.0


## Night ambient energy. CLASSIC keeps 0.002 / 0.055 (Forward+ / Compatibility). REAL BODYCAM used to scale that by
## RB_AMBIENT_K (0.0008 on Forward+): every surface a stop outside the beam was exactly black. Its floor is now a faint
## cold fill, enough for stair treads and a body at arm's length to keep midtone separation, still far below any lamp.
const RB_NIGHT_AMBIENT := 0.014
const RB_NIGHT_AMBIENT_COMPAT := 0.030
func _night_ambient_energy() -> float:
	var compat := _is_compat_renderer()
	if real_bodycam_lighting and not daylight_mode:
		return RB_NIGHT_AMBIENT_COMPAT if compat else RB_NIGHT_AMBIENT
	return 0.055 if compat else 0.002


func _rb_dimmable(c: Color) -> bool:
	var mx := maxf(c.r, maxf(c.g, c.b))
	if mx <= 0.001:
		return false
	var sat := (mx - minf(c.r, minf(c.g, c.b))) / mx
	if c.r >= c.g and c.r >= c.b and sat > 0.70:
		return false # emergency red, alarm amber, fire
	if c.g > c.r * 1.25 and c.g >= c.b * 0.9:
		return false # green / teal indicators
	if c.b > c.r and sat > 0.60:
		return false # electric traps
	return true


func _apply_real_bodycam_lighting() -> void:
	var want := real_bodycam_lighting and not daylight_mode
	if want != _rb_applied:
		_rb_applied = want
		if want:
			_rb_lights.clear()
			for n in find_children("*", "Light3D", true, false):
				var l := n as Light3D
				if l == null or l is DirectionalLight3D or l == evac_searchlight or not _rb_dimmable(l.light_color):
					continue
				# Each fixture browns out to its own level so the dim pools never read as one uniform dimmer
				var k := 0.15 + 0.07 * fposmod(float(l.get_instance_id() % 7919) * 0.618034, 1.0)
				var c0 := l.light_color
				_rb_lights.append([l, c0])
				l.light_color = Color(c0.r * k, c0.g * k, c0.b * k, c0.a)
			_rb_gi.clear()
			for gi in voxel_gis:
				if is_instance_valid(gi) and gi.data:
					_rb_gi.append([gi.data, gi.data.energy])
					gi.data.energy = gi.data.energy * RB_GI_K
		else:
			for pair in _rb_lights:
				var l := pair[0] as Light3D
				if is_instance_valid(l):
					l.light_color = pair[1]
			_rb_lights.clear()
			for pair in _rb_gi:
				var d := pair[0] as VoxelGIData
				if d:
					d.energy = float(pair[1])
			_rb_gi.clear()
	if world_env and world_env.environment and not daylight_mode and blackout_k <= 0.0:
		world_env.environment.ambient_light_energy = _night_ambient_energy()
		_mall_ambient_weight = -1.0


func _ensure_fog_noise() -> NoiseTexture3D:
	if _fog_noise_3d == null:
		var fn := FastNoiseLite.new()
		fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		fn.frequency = 0.055
		fn.fractal_octaves = 3
		var nt := NoiseTexture3D.new()
		nt.width = 48
		nt.height = 32
		nt.depth = 48
		nt.seamless = true
		nt.noise = fn
		_fog_noise_3d = nt
	return _fog_noise_3d


func _add_fog_volume(parent: Node3D, pos: Vector3, size: Vector3, albedo: Color, density: float) -> void:
	if _is_compat_renderer():
		return
	var fv := FogVolume.new()
	fv.size = size
	fv.position = pos
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/drifting_fog.gdshader")
	sm.set_shader_parameter("noise_tex", _ensure_fog_noise())
	sm.set_shader_parameter("fog_albedo", Vector3(albedo.r, albedo.g, albedo.b))
	sm.set_shader_parameter("base_density", density)
	sm.set_shader_parameter("floor_hug", 0.85)
	fv.material = sm
	parent.add_child(fv)


func _add_reflection_probe(parent: Node3D, pos: Vector3, size: Vector3, interior: bool, intensity := 1.15) -> ReflectionProbe:
	var rp := ReflectionProbe.new()
	rp.position = pos
	if parent != null and parent != self and parent.rotation != Vector3.ZERO:
		rp.rotation = -parent.rotation
	rp.size = size
	rp.update_mode = ReflectionProbe.UPDATE_ONCE
	rp.box_projection = true
	rp.enable_shadows = false
	rp.interior = interior
	rp.intensity = intensity
	rp.cull_mask = 1
	if interior:
		rp.max_distance = maxf(size.x, size.z) * 0.85
	rp.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	rp.ambient_color = Color(0.14, 0.11, 0.08) if interior else Color(0.05, 0.07, 0.11)
	rp.ambient_color_energy = 0.07 if interior else 0.10
	# Parent to the zone group so culled zones' ReflectionProbes don't evaluate in Lobby (12 -> 1-2 active probes!)
	(parent if parent != null else self).add_child(rp)
	reflection_probes.append(rp)
	return rp


func _add_box_multimesh(parent: Node3D, transforms: Array[Transform3D], size: Vector3, mat: Material, cast_shadow := false) -> MultiMeshInstance3D:
	if transforms.is_empty():
		return null
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = bm
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.lod_bias = 0.95
	parent.add_child(mmi)
	return mmi


func _collect_glb_part_meshes(n: Node, rel_xf: Transform3D, out: Array[Dictionary]) -> void:
	var cur_xf := rel_xf * (n as Node3D).transform if (n is Node3D and n != null) else rel_xf
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh:
			out.append({"mesh": mi.mesh, "xf": cur_xf, "mat": mi.material_override})
	for c in n.get_children():
		_collect_glb_part_meshes(c, cur_xf, out)


func _get_foliage_mesh(msh: Mesh) -> Mesh:
	if msh == null:
		return null
	var iid := msh.get_instance_id()
	if _foliage_mesh_cache.has(iid):
		return _foliage_mesh_cache[iid]
	var needs_fix := false
	for si in range(msh.get_surface_count()):
		var sm := msh.surface_get_material(si)
		if sm != null and _foliage_material(sm) != sm:
			needs_fix = true
			break
	if not needs_fix:
		_foliage_mesh_cache[iid] = msh
		return msh
	var d_msh := msh.duplicate() as Mesh
	for si in range(d_msh.get_surface_count()):
		var sm := d_msh.surface_get_material(si)
		if sm != null:
			var fixed := _foliage_material(sm)
			if fixed != sm:
				d_msh.surface_set_material(si, fixed)
	_foliage_mesh_cache[iid] = d_msh
	return d_msh


func _add_glb_multimesh(parent: Node3D, key: String, transforms: Array[Transform3D],
		mat_override: Material = null, lod_bias := 0.90, out_mmis: Array[MultiMeshInstance3D] = []) -> void:
	if transforms.is_empty() or not glbs.has(key) or glbs[key] == null:
		return
	var tmpl: Node3D = glbs[key].instantiate()
	TextureDedup.dedup_subtree(tmpl)
	var parts: Array[Dictionary] = []
	_collect_glb_part_meshes(tmpl, Transform3D.IDENTITY, parts)
	tmpl.free()
	for p in parts:
		var msh: Mesh = _get_foliage_mesh(p["mesh"])
		var local_xf: Transform3D = p["xf"]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = msh
		mm.instance_count = transforms.size()
		for i in transforms.size():
			mm.set_instance_transform(i, transforms[i] * local_xf)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.lod_bias = lod_bias
		if mat_override:
			mmi.material_override = _foliage_material(mat_override)
		elif p["mat"] != null:
			mmi.material_override = _foliage_material(p["mat"])
		parent.add_child(mmi)
		out_mmis.append(mmi)


func _add_glb_spatial_chunks(parent: Node3D, key: String, transforms: Array[Transform3D],
		mat_override: Material = null, lod_bias := 1.35) -> void:
	if transforms.is_empty():
		return
	if (not glbs.has(key) or glbs[key] == null) and not _outdoor_hydrated and _DEFERRED_OUTDOOR_GLBS.has(key):
		_deferred_outdoor_queue.append({"type": "spatial", "parent": parent, "key": key, "xfs": transforms.duplicate(), "mat": mat_override, "lod_bias": lod_bias})
		return
	var cell_sz := 14.0 if _is_compat_renderer() else 8.0
	var cells := {}
	for xf in transforms:
		var c := Vector2i(int(floor(xf.origin.x / cell_sz)), int(floor(xf.origin.z / cell_sz)))
		if not cells.has(c):
			var arr: Array[Transform3D] = []
			cells[c] = arr
		(cells[c] as Array[Transform3D]).append(xf)
	for c in cells.keys():
		var cell_xfs: Array[Transform3D] = cells[c]
		var min_x := INF
		var max_x := -INF
		var sum_x := 0.0
		var sum_z := 0.0
		for xf in cell_xfs:
			min_x = minf(min_x, xf.origin.x)
			max_x = maxf(max_x, xf.origin.x)
			sum_x += xf.origin.x
			sum_z += xf.origin.z
		var avg_x := sum_x / float(cell_xfs.size())
		var avg_z := sum_z / float(cell_xfs.size())
		var chunk_mmis: Array[MultiMeshInstance3D] = []
		var is_far_chunk := avg_z < -56.0 or absf(avg_x) > 18.0
		var eff_bias := minf(lod_bias, 0.60) if is_far_chunk else lod_bias
		_add_glb_multimesh(parent, key, cell_xfs, mat_override, eff_bias, chunk_mmis)
		if max_x < -6.0:
			_tree_bucket_left.append_array(chunk_mmis)
		elif min_x > 6.0:
			_tree_bucket_right.append_array(chunk_mmis)
		if is_far_chunk:
			for mmi in chunk_mmis:
				mmi.visibility_range_end = 58.0
				mmi.visibility_range_end_margin = 10.0
				mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


func _add_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material,
		rot := Vector3.ZERO, with_collision := true, col_layer := 1) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if with_collision else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	if with_collision:
		var sb := StaticBody3D.new()
		sb.collision_layer = col_layer
		var surf := "plaster"
		if mat != null and mat.has_meta(&"surface"):
			surf = str(mat.get_meta(&"surface"))
		sb.set_meta(&"surface", surf)
		sb.set_meta(&"surface_type", "concrete" if surf in ["brick", "stone", "plaster"] else surf)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		sb.add_child(cs)
		mi.add_child(sb)
	return mi


func _add_mesh(parent: Node3D, mesh_key: String, pos: Vector3, mat: Material,
		rot := Vector3.ZERO, scl := Vector3.ONE, with_box_col := Vector3.ZERO) -> MeshInstance3D:
	if not meshes.has(mesh_key):
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = meshes[mesh_key]
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	if with_box_col != Vector3.ZERO:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		var surf := "plaster"
		if mat != null and mat.has_meta(&"surface"):
			surf = str(mat.get_meta(&"surface"))
		sb.set_meta(&"surface", surf)
		sb.set_meta(&"surface_type", "concrete" if surf in ["brick", "stone", "plaster"] else surf)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = with_box_col
		cs.shape = sh
		cs.position = Vector3(0, with_box_col.y * 0.5, 0)
		sb.add_child(cs)
		mi.add_child(sb)
	return mi


func _build_asylum_lobby() -> void:
	var g := Node3D.new()
	g.name = "AsylumLobby"
	lobby_group = g
	add_child(g)

	var parquet := ShaderMaterial.new()
	parquet.shader = load("res://shaders/salvaged_parquet.gdshader")
	parquet.set_shader_parameter("oak", load("res://assets/models/herringbone_blocks_SalvagedOakalbedo.jpg"))
	parquet.set_shader_parameter("grain", load("res://assets/models/herringbone_blocks_SalvagedOaknormal.jpg"))
	parquet.set_shader_parameter("silt", load("res://assets/textures/mud_rocks_albedo.jpg"))
	if _is_compat_renderer():
		parquet.set_shader_parameter("compat_lift", PARQUET_COMPAT_LIFT)
	_add_glb(g, "herringbone_blocks", Vector3.ZERO, Vector3.ZERO, Vector3.ONE, Vector3.ZERO, parquet)
	var lobby_fl := _add_box(g, Vector3(0, -0.15, 0), Vector3(20.4, 0.3, 16.4), mats["parquet"])
	if lobby_fl:
		lobby_fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_add_box(g, Vector3(3.2, 7.15, 0.0), Vector3(14.0, 0.3, 16.4), mats["plaster"])
	_add_box(g, Vector3(-6.9, 7.15, 5.4), Vector3(6.6, 0.3, 5.6), mats["plaster"])
	# Pale dusty peeling plaster across the 3-story stairwell shaft so dark carved balusters & bold graffiti POP!
	_add_box(g, Vector3(-6.9, 11.15, -2.5), Vector3(7.4, 0.3, 11.4), mats["plaster"])
	_add_box(g, Vector3(-10.15, 9.1, -2.5), Vector3(0.35, 4.4, 11.4), mats["plaster"])
	_add_box(g, Vector3(-6.9, 9.1, -8.15), Vector3(7.4, 4.4, 0.35), mats["plaster"])
	_add_box(g, Vector3(-3.65, 9.1, -2.5), Vector3(0.35, 4.4, 11.4), mats["plaster"])
	_add_box(g, Vector3(-6.9, 9.1, 2.85), Vector3(7.4, 4.4, 0.35), mats["plaster"])

	_add_box(g, Vector3(0, 3.5, 8.15), Vector3(20.4, 7.2, 0.35), mats["plaster"])
	# West stairwell wall uses PALE peeling plaster so bold layered graffiti & water leaks stand out crisply (Ref #3!)
	# Bio-Containment doorway under the gallery landing: z in [-6.0, -3.2], y in [0, 3.0] (BioLabBreachGate, 1250 PTS)
	_add_box(g, Vector3(-10.15, 3.5, 2.5), Vector3(0.35, 7.2, 11.4), mats["plaster"])
	_add_box(g, Vector3(-10.15, 3.5, -7.1), Vector3(0.35, 7.2, 2.2), mats["plaster"])
	_add_box(g, Vector3(-10.15, 5.05, -4.6), Vector3(0.35, 4.1, 2.8), mats["plaster"])

	_add_box(g, Vector3(10.15, 3.5, -6.2), Vector3(0.4, 7.2, 3.8), mats["plaster_brick"])
	_add_box(g, Vector3(10.15, 3.5, -1.6), Vector3(0.4, 7.2, 1.3), mats["plaster_brick"])
	# Open East Boiler Wing doorway at z in [1.95, 4.55] (guarded by BoilerBreachGate, 750 PTS)!
	_add_box(g, Vector3(10.15, 3.5, 1.72), Vector3(0.4, 7.2, 0.46), mats["plaster"])
	_add_box(g, Vector3(10.15, 3.5, 6.38), Vector3(0.4, 7.2, 3.65), mats["plaster"])
	_add_box(g, Vector3(10.15, 5.25, 3.25), Vector3(0.4, 3.7, 2.65), mats["plaster"])
	for wz: float in [-3.4, 0.25]:
		_add_box(g, Vector3(10.15, 0.9, wz), Vector3(0.4, 1.8, 2.5), mats["plaster"])
		_add_box(g, Vector3(10.15, 5.9, wz), Vector3(0.4, 2.4, 2.5), mats["plaster_brick"])
		_add_glb(g, "arched_window", Vector3(9.95, 1.80, wz), Vector3(0, -PI * 0.5, 0), Vector3(1.15, 1.15, 1.15))

	_add_box(g, Vector3(9.92, 1.70, 1.96), Vector3(0.24, 3.4, 0.22), mats["wood_carved"], Vector3.ZERO, false)
	_add_box(g, Vector3(9.92, 1.70, 4.54), Vector3(0.24, 3.4, 0.22), mats["wood_carved"], Vector3.ZERO, false)
	_add_box(g, Vector3(9.92, 3.42, 3.25), Vector3(0.26, 0.26, 2.82), mats["wood_carved"], Vector3.ZERO, false)

	_add_box(g, Vector3(-6.1, 3.5, -8.15), Vector3(8.0, 7.2, 0.4), mats["plaster"])
	_add_box(g, Vector3(6.1, 3.5, -8.15), Vector3(8.0, 7.2, 0.4), mats["plaster_brick"])
	_add_box(g, Vector3(0.0, 5.35, -8.15), Vector3(4.4, 3.5, 0.4), mats["plaster"])
	_add_box(g, Vector3(-2.15, 1.8, -7.95), Vector3(0.26, 3.6, 0.28), mats["wood_carved"])
	_add_box(g, Vector3(2.15, 1.8, -7.95), Vector3(0.26, 3.6, 0.28), mats["wood_carved"])
	_add_box(g, Vector3(0.0, 3.62, -7.95), Vector3(4.6, 0.28, 0.30), mats["wood_carved"])

	_add_box(g, Vector3(9.88, 0.72, -3.05), Vector3(0.14, 1.44, 9.7), mats["wood_dado"], Vector3.ZERO, false)
	_add_box(g, Vector3(9.82, 1.46, -3.05), Vector3(0.22, 0.11, 9.7), mats["wood_dado"], Vector3.ZERO, false)
	_add_box(g, Vector3(9.88, 0.72, 6.28), Vector3(0.14, 1.44, 3.24), mats["wood_dado"], Vector3.ZERO, false)
	_add_box(g, Vector3(9.82, 1.46, 6.28), Vector3(0.22, 0.11, 3.24), mats["wood_dado"], Vector3.ZERO, false)
	_add_box(g, Vector3(0.0, 0.72, 7.88), Vector3(19.8, 1.44, 0.14), mats["wood_dado"], Vector3.ZERO, false)
	for pz in [-7.2, -5.2, -1.6, 1.9, 5.5, 7.5]:
		_add_box(g, Vector3(9.82, 3.5, pz), Vector3(0.26, 7.0, 0.34), mats["wood_carved"], Vector3.ZERO, false)
	for cz in [-4.5, 0.0, 4.5]:
		_add_box(g, Vector3(3.1, 6.85, cz), Vector3(13.8, 0.34, 0.34), mats["wood_carved"], Vector3.ZERO, false)

	_add_graffiti_mural(g, Vector3(9.92, 4.65, -3.2), Vector2(4.2, 3.2), Vector3(0, -90, 0), "ward_inscriptions_0.png", 0.58)
	_add_graffiti_mural(g, Vector3(4.5, 4.2, -7.90), Vector2(6.4, 4.0), Vector3(0, 0, 0), "ward_inscriptions_1.png", 0.48)

	# Salvaged sash windows, raised dado and cracked plaster share one continuous wall.
	_add_glb(g, "admissions_gallery", Vector3(6.79,0,-2.20), Vector3.ZERO, Vector3(1.25,1.66,1.06))
	_add_box(g, Vector3(6.88,0.79,-2.20), Vector3(0.14,1.58,9.68), mats["wood_carved"]).visible = false
	_add_glb(g, "stripped_plaster", Vector3(2.50,0.1,-7.78), Vector3(0,PI/2,0), Vector3(0.64,0.87,0.76))
	# Missing plaster from the window bays exposes the brick and joists behind them.
	_add_box(g, Vector3(6.94,2.93,-1.36), Vector3(0.28,2.64,2.19), mats["plaster_brick"])
	_add_box(g, Vector3(6.94,5.65,-2.20), Vector3(0.28,2.90,9.68), mats["plaster"])
	_add_glb(g, "broken_lime_plaster", Vector3(6.77,2.91,-1.38), Vector3(0,-PI/2.0,-0.04), Vector3(0.51,0.79,1.25))
	_add_box(g, Vector3(6.91,4.20,-2.2), Vector3(0.32,0.22,9.68), mats["wood_carved"])
	_add_graffiti_mural(g, Vector3(6.69,2.97,-1.46), Vector2(1.87,2.34),Vector3(0,-90,0),"seeping_plaster.png",0.67)
	# A paneled return encloses the records passage full-height to the ceiling (zero movie-set cutout seam).
	for bay in range(4):
		_add_glb(g, "oak_dado", Vector3(3.39 + bay * 1.19,0,1.57), Vector3(0,PI/2,0))
	_add_box(g, Vector3(4.95,1.73,1.76), Vector3(4.45,3.46,0.20), mats["plaster"])
	_add_box(g, Vector3(4.95,5.25,1.76), Vector3(4.45,3.65,0.24), mats["plaster"])
	_add_box(g, Vector3(2.72,3.55,1.64), Vector3(0.28,7.10,0.30), mats["wood_carved"])
	_add_glb(g, "ward_door", Vector3(2.69,0,1.54), Vector3(0,-0.93,0), Vector3(0.92,1.39,1.0))
	for bay in range(6):
		_add_glb(g, "oak_dado", Vector3(2.84 + bay * 1.19, 0, -7.81), Vector3(0, -PI / 2.0, 0))
	var desk := _add_glb(g, "reception_desk_aaa", Vector3(4.25, 0.0, -2.53), Vector3(0, -2.52, 0), Vector3.ONE, Vector3(3.6, 1.12, 2.2))
	if desk:
		var lamp_idx := 0
		for ang_f: float in [-0.36 * PI, 0.24 * PI]:
			var lp := Vector3(cos(ang_f) * 1.80, 1.105, -sin(ang_f) * 1.80)
			# Shootable desk lamp: the prop owns the shade, bulb and the room's real key light
			var lamp_prop := DestructibleProp.new()
			lamp_prop.name = "DeskLamp%d" % lamp_idx
			lamp_prop.prop_type = "lamp"
			lamp_prop.position = lp
			lamp_prop.fx_center = Vector3(0.0, 0.42, 0.0)
			_add_prop_collider(lamp_prop, Vector3(0.34, 0.56, 0.34), Vector3(0.0, 0.29, 0.0))
			desk.add_child(lamp_prop)
			var lb := _add_mesh(lamp_prop, "lamp_base", Vector3.ZERO, mats["wood_carved"], Vector3.ZERO, Vector3(1.05, 1.05, 1.05))
			if lb:
				lb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var ls := _add_mesh(lamp_prop, "lamp_shade", Vector3.ZERO, mats["lamp_shade"], Vector3.ZERO, Vector3(1.05, 1.05, 1.05))
			if ls:
				ls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				lamp_prop.hide_on_break.append(ls)
			_dress_lamp_bulb(lamp_prop, Vector3(0.0, 0.40, 0.0))
			var lgt := OmniLight3D.new()
			lgt.light_color = Color(1.0, 0.823, 0.61)
			lgt.light_energy = 10.7
			lgt.light_specular = 0.18
			lgt.light_indirect_energy = 1.45
			lgt.light_volumetric_fog_energy = 0.45
			lgt.set_meta("keep_vol_fog", true)
			lgt.omni_range = 12.8
			lgt.omni_attenuation = 1.92
			lgt.shadow_enabled = (lamp_idx == 0)
			lgt.light_bake_mode = Light3D.BAKE_STATIC
			lgt.shadow_bias = 0.025
			lgt.position = Vector3(0, 0.44, 0)
			lamp_prop.add_child(lgt)
			lamp_prop.linked_lights.append(lgt)
			lamp_idx += 1

		_add_glb(desk, "registration_machine", Vector3(1.34, 1.14, 1.15), Vector3(0, 1.74, 0), Vector3.ONE)
		_add_glb(desk, "books_set", Vector3(cos(-0.08 * PI) * 1.82, 1.11, -sin(-0.08 * PI) * 1.82), Vector3(0, 0.4, 0), Vector3(1.0, 1.0, 1.0))
		_add_glb(desk, "binder_notebook", Vector3(cos(0.06 * PI) * 1.82, 1.11, -sin(0.06 * PI) * 1.82), Vector3(0, -0.35, 0), Vector3(1.1, 1.1, 1.1))
		_add_glb(desk, "clipboard", Vector3(cos(-0.20 * PI) * 1.86, 1.11, -sin(-0.20 * PI) * 1.86), Vector3(0, 0.85, 0), Vector3(1.1, 1.1, 1.1))
		_spawn_glass_bottle(desk, "medicine", Vector3(cos(0.15 * PI) * 1.84, 1.108, -sin(0.15 * PI) * 1.84))

	_add_reflection_probe(g, Vector3(1.5, 3.2, -1.0), Vector3(22.0, 8.0, 18.0), true, 1.15)
	_add_glb(g, "folding_wooden_stool", Vector3(2.63,0.32,-0.65), Vector3(1.27,0.64,0.60), Vector3.ONE * 1.55)
	_add_glb(g, "drawer_cabinet", Vector3(6.13,0.0,-2.08), Vector3(0,-1.31,0), Vector3.ONE * 1.17)
	_add_glb(g, "splinter_heap", Vector3(3.97,-0.067,0.24), Vector3(0,-0.68,0), Vector3(0.48,0.36,0.6))
	# Dense foreground debris around overturned stool & parquet floor (breaks up clean floor look!)
	_add_glb(g, "books_set", Vector3(1.45, 0.0, -0.45), Vector3(0.08, 0.82, -0.05), Vector3(1.1, 1.1, 1.1))
	_add_glb(g, "binder_notebook", Vector3(2.95, 0.0, 0.25), Vector3(0, -0.65, 0), Vector3(1.2, 1.2, 1.2))
	_add_glb(g, "bark_debris", Vector3(1.75, 0.01, -1.65), Vector3(0, 1.2, 0), Vector3(1.4, 1.1, 1.4))
	_add_glb(g, "bark_debris", Vector3(3.45, 0.01, 0.55), Vector3(0, 2.4, 0), Vector3(1.3, 1.1, 1.3))

	_add_glb(g, "folding_wooden_stool", Vector3(2.05, 0.24, -0.82), Vector3(1.48, 0.62, 0.18), Vector3(1.18, 1.18, 1.18))
	_spawn_destructible(g, "crate", "wooden_chair", Vector3(4.95, 0.0, -3.55), Vector3(0, -2.4, 0), Vector3(1.05, 1.05, 1.05), Vector3(0.32, 0.97, 0.30), Vector3(0.0, 0.48, 0.0))
	_add_glb(g, "wooden_chair", Vector3(-1.45, 0.28, -4.25), Vector3(1.52, 0.75, 0.12), Vector3(1.04, 1.04, 1.04))

	_add_glb(g, "gothic_cabinet", Vector3(8.95, 0.0, -4.95), Vector3(0, -PI * 0.5, 0), Vector3(1.12, 1.12, 1.12), Vector3(1.4, 2.2, 0.7))
	_add_glb(g, "drawer_cabinet", Vector3(9.10, 0.0, -2.35), Vector3(0, -PI * 0.5, 0), Vector3(1.22, 1.22, 1.22), Vector3(1.2, 1.5, 0.6))
	_add_glb(g, "vintage_cabinet", Vector3(9.05, 0.0, 0.45), Vector3(0, -PI * 0.5, 0), Vector3(1.15, 1.15, 1.15), Vector3(1.2, 1.6, 0.6))
	_add_glb(g, "wooden_bookshelf", Vector3(7.10, 0.0, -7.45), Vector3(0, 0, 0), Vector3(1.12, 1.12, 1.12), Vector3(1.4, 2.1, 0.5))

	_add_glb(g, "wheelchair", Vector3(6.65, 0.0, -0.55), Vector3(0, -2.15, 0), Vector3(1.05, 1.05, 1.05))
	_add_glb(g, "medical_box", Vector3(5.65, 0.0, 0.85), Vector3(0, 0.42, 0), Vector3(1.25, 1.25, 1.25))
	_add_glb(g, "cardboard_box", Vector3(4.95, 0.0, 1.35), Vector3(0, -0.35, 0), Vector3(1.18, 1.18, 1.18))
	_add_glb(g, "cardboard_box", Vector3(7.45, 0.0, -2.15), Vector3(0, 0.25, 0), Vector3(1.15, 1.15, 1.15))
	_spawn_crate(g, Vector3(7.65, 0.0, 1.25), 0.18, 1.05)
	_add_glb(g, "trashbag", Vector3(-2.85, 0.0, -5.85), Vector3(0, 0.8, 0), Vector3(1.15, 1.15, 1.15))
	_add_glb(g, "trash_can", Vector3(5.85, 0.0, -4.45), Vector3(0, 0, 0), Vector3(1.1, 1.1, 1.1))
	_add_glb(g, "vintage_crutches", Vector3(8.55, 0.0, 2.15), Vector3(0.22, -1.2, 0.08), Vector3(1.1, 1.1, 1.1))
	_spawn_frame(g, Vector3(9.88, 3.25, -5.55), -PI * 0.5, 0.09, 1.45)
	_spawn_frame(g, Vector3(6.25, 3.35, -7.88), 0.0, -0.06, 1.35)
	_add_glb(g, "wooden_table", Vector3(6.8, 0.0, 4.9), Vector3(0, 0.08, 0), Vector3(1.25, 1.15, 1.25), Vector3(1.4, 0.8, 1.0))
	_lobby_work_lamp = _add_glb(g, "hanging_industrial_lamp", Vector3(-2.4, 5.45, -3.5), Vector3.ZERO, Vector3(1.25, 1.25, 1.25))

	var rng := RandomNumberGenerator.new()
	rng.seed = 1609
	var wood_xforms: Array[Transform3D] = []
	var paper_xforms: Array[Transform3D] = []
	for _i in range(30):
		var px := rng.randf_range(-3.4, 8.2)
		var pz := rng.randf_range(-6.4, 5.2)
		if px > 2.2 and px < 5.6 and pz > -3.8 and pz < -0.5:
			continue
		if rng.randf() < 0.65:
			var sc := Vector3(rng.randf_range(0.09, 0.16), 0.022, rng.randf_range(0.36, 0.90))
			var b := Basis.from_euler(Vector3(rng.randf_range(-0.05, 0.05), rng.randf_range(0, TAU), rng.randf_range(-0.05, 0.05))) * Basis.from_scale(sc)
			wood_xforms.append(Transform3D(b, Vector3(px, 0.016, pz)))
		else:
			var sc := Vector3(rng.randf_range(0.18, 0.28), 0.005, rng.randf_range(0.24, 0.34))
			var b := Basis.from_euler(Vector3(0, rng.randf_range(0, TAU), 0)) * Basis.from_scale(sc)
			paper_xforms.append(Transform3D(b, Vector3(px, 0.008, pz)))
	var mm_wood := _add_box_multimesh(g, wood_xforms, Vector3.ONE, mats["wood_carved"], false)
	var mm_paper := _add_box_multimesh(g, paper_xforms, Vector3.ONE, mats["old_paper"], false)
	for mm_clutter in [mm_wood, mm_paper]:
		if mm_clutter:
			mm_clutter.visibility_range_end = 24.0
			mm_clutter.visibility_range_end_margin = 5.0
			mm_clutter.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF

	# Curled ledger leaves collect against the overturned stool and the foot of the counter.
	var leaf := PlaneMesh.new()
	leaf.size = Vector2(0.22, 0.31)
	leaf.subdivide_width = 6
	leaf.subdivide_depth = 8
	var paper_mesh := ArrayMesh.new()
	var arrays := leaf.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for j in points.size():
		var v := points[j]
		v.y = pow(maxf(0, v.x * 6.0 + v.z * 2.6), 2.8) * 0.045
		points[j] = v
	arrays[Mesh.ARRAY_VERTEX] = points
	paper_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var paper_mat := StandardMaterial3D.new()
	paper_mat.albedo_texture = load("res://assets/textures/admissions_ledger.jpg")
	paper_mat.roughness = 0.96
	paper_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper_mesh.surface_set_material(0, paper_mat)
	for center: Vector3 in [Vector3(1.9,0.055,-0.84), Vector3(3.45,0.061,0.41), Vector3(1.86,0.057,-3.38)]:
		for sheet in range(5):
			var page := MeshInstance3D.new()
			page.mesh = paper_mesh
			page.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			page.position = center + Vector3(rng.randfn(0, 0.42), sheet * 0.002, rng.randfn(0, 0.48))
			page.rotation.y = rng.randf_range(-PI, PI)
			page.scale = Vector3.ONE * rng.randf_range(0.9, 1.21)
			page.visibility_range_end = 24.0
			page.visibility_range_end_margin = 5.0
			page.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			g.add_child(page)
		_add_glb(g, "plaster_fall", center + Vector3(0.37,-0.065,0.32), Vector3(0, rng.randf_range(0,TAU),0), Vector3(0.32,0.16,0.37))
	var power_l := OmniLight3D.new()
	power_l.light_color = Color(1.0, 0.88, 0.72)
	power_l.light_energy = 0.0
	power_l.visible = false
	power_l.omni_range = 18.0
	power_l.shadow_enabled = false
	power_l.position = Vector3(1.6, 4.9, -1.5)
	g.add_child(power_l)
	asylum_power_lights.append(power_l)

	spawn_points.append(Vector3(8.2, 0.1, 5.2))
	spawn_points.append(Vector3(-7.4, 0.1, 5.8))
	spawn_points.append(Vector3(5.6, 0.1, -6.8))


## ---- Exact visible staircase treads -----------------------------------------------------------------------------
## The flights COLLIDE as smooth 0.77-slope ramps (walking and the navmesh stay smooth), but the visible worn_oak_flight
## steps are 0.219 m rise x 0.284 m run. Anything seated at a physics-ray hit therefore floats 3-21 cm above the tread it
## appears to lie on. These numbers are measured from the GLB's own triangles (flight space): tread k's top is
## STAIR_TREAD0_Y + k * STAIR_RISE at the centre line and dishes up ~1 cm toward the stringers; its nose is at
## z = STAIR_NOSE0_Z - k * STAIR_RUN and the tread runs STAIR_RUN back (-z) to the riser of step k + 1.
const STAIR_STEPS := 16
const STAIR_RISE := 0.219
const STAIR_RUN := 0.284
const STAIR_TREAD0_Y := 0.207
const STAIR_NOSE0_Z := 0.027
const STAIR_HALF_W := 1.37
const STAIR_DISH := 0.0105
static var _stair_flights: Array[Node3D] = []


static func register_stair_flight(flight: Node3D) -> void:
	for i in range(_stair_flights.size() - 1, -1, -1):
		if not is_instance_valid(_stair_flights[i]):
			_stair_flights.remove_at(i)
	if not _stair_flights.has(flight):
		_stair_flights.append(flight)


## Tread top height in flight space for step `k` at lateral `x_local`.
static func stair_tread_top_local(k: int, x_local: float) -> float:
	return STAIR_TREAD0_Y + STAIR_RISE * float(k) + STAIR_DISH * clampf((absf(x_local) - 0.25) / 1.05, 0.0, 1.0)


## Which visible step of which flight lies under `world_pos` ({} when none). `world_pos` may sit anywhere from 12 cm below
## to `max_above` above the visible tread (a hit on the ramp collider qualifies). Returned (world space):
## step, top_y (tread top under the point), point (world_pos dropped onto the tread), center (tread centre at that
## lateral position), up_dir (horizontal unit vector up the flight), across (unit vector along the tread), run_world /
## width_world (tread depth / usable half-width in metres), nose_dist (metres from the point to the nose, along
## -up_dir), riser_dist (metres from the point to the riser face of the next step), riser_normal (faces down the
## flight), riser_point (foot of that riser below the point), riser_height (visible riser height in metres), flight.
## `any_height` skips the height window (the tread under a point's x / z, wherever the point is vertically).
static func stair_tread_at(world_pos: Vector3, max_above: float = 0.45, any_height: bool = false) -> Dictionary:
	for f in _stair_flights:
		if not is_instance_valid(f) or not f.is_inside_tree():
			continue
		var xf := f.global_transform
		var lp := xf.affine_inverse() * world_pos
		if absf(lp.x) > STAIR_HALF_W + 0.02:
			continue
		var kf := (STAIR_NOSE0_Z - lp.z) / STAIR_RUN
		if kf < 0.0 or kf >= float(STAIR_STEPS):
			continue
		var k := int(floor(kf))
		var top_l := stair_tread_top_local(k, lp.x)
		if not any_height and (lp.y < top_l - 0.12 or lp.y > top_l + max_above):
			continue
		var bx := xf.basis
		var sy := bx.y.length()
		var up_dir := -bx.z
		up_dir.y = 0.0
		up_dir = up_dir.normalized()
		var across := bx.x
		across.y = 0.0
		across = across.normalized()
		var run_w := STAIR_RUN * bx.z.length()
		var nose_l := STAIR_NOSE0_Z - float(k) * STAIR_RUN
		var riser_l := -float(k + 1) * STAIR_RUN
		var pt := xf * Vector3(lp.x, top_l, lp.z)
		var ctr := xf * Vector3(lp.x, top_l, nose_l - STAIR_RUN * 0.5)
		return {
			"step": k, "flight": f, "top_y": pt.y, "point": pt, "center": ctr, "up_dir": up_dir, "across": across,
			"run_world": run_w, "width_world": (STAIR_HALF_W - 0.07) * bx.x.length(),
			"lateral": lp.x * bx.x.length(), "nose_dist": (nose_l - lp.z) * bx.z.length(),
			"riser_dist": (lp.z - riser_l) * bx.z.length(), "riser_normal": -up_dir,
			"riser_point": xf * Vector3(lp.x, top_l, riser_l), "riser_height": (STAIR_RISE - 0.03) * sy,
			"last": k == STAIR_STEPS - 1,
		}
	return {}


## In front of a flight the ramp collider still slopes down over the floor for ~10 cm (a hit there floats over the
## floor at the ramp's tilt). Returns {point (dropped onto the floor), away (horizontal unit vector away from the steps),
## room (metres from the point to the first riser)} when `world_pos` lies on that apron, else {}.
static func stair_apron_at(world_pos: Vector3) -> Dictionary:
	for f in _stair_flights:
		if not is_instance_valid(f) or not f.is_inside_tree():
			continue
		var xf := f.global_transform
		var lp := xf.affine_inverse() * world_pos
		if absf(lp.x) > STAIR_HALF_W + 0.02 or lp.z < STAIR_NOSE0_Z or lp.z > STAIR_NOSE0_Z + 0.45 or lp.y < -0.05 or lp.y > 0.40:
			continue
		var away := xf.basis.z
		away.y = 0.0
		away = away.normalized()
		return {"point": xf * Vector3(lp.x, 0.0, lp.z), "away": away, "room": (lp.z - STAIR_NOSE0_Z) * xf.basis.z.length()}
	return {}


## First point where the segment from `from` along `dir` (length `max_len`) strikes the VISIBLE steps of a flight:
## {pos, normal, step, riser (bool)} in world space, or {} when it misses every flight.
static func stair_ray_hit(from: Vector3, dir: Vector3, max_len: float) -> Dictionary:
	var best := {}
	var best_t := max_len
	for f in _stair_flights:
		if not is_instance_valid(f) or not f.is_inside_tree():
			continue
		var xf := f.global_transform
		var inv := xf.affine_inverse()
		var a := inv * from
		var b := inv * (from + dir * max_len)
		var d := b - a
		var prev := a
		var n_steps := int(ceil(max_len / 0.012))
		var prev_solid := false
		for i in range(1, n_steps + 1):
			var t := float(i) / float(n_steps)
			var q := a + d * t
			var solid := false
			var kq := -1
			if absf(q.x) <= STAIR_HALF_W:
				var kf := (STAIR_NOSE0_Z - q.z) / STAIR_RUN
				if kf >= 0.0 and kf < float(STAIR_STEPS):
					kq = int(floor(kf))
					solid = q.y < stair_tread_top_local(kq, q.x) and q.y > stair_tread_top_local(kq, q.x) - STAIR_RISE * 1.6
			if solid and not prev_solid:
				var tw := t * max_len
				if tw < best_t:
					# entered through the tread top unless the previous sample was in front of this step's riser
					var kp := int(floor((STAIR_NOSE0_Z - prev.z) / STAIR_RUN))
					var through_riser := kp < kq and prev.y < stair_tread_top_local(kq, prev.x) and prev.y > stair_tread_top_local(kq, prev.x) - STAIR_RISE - 0.05
					var lp: Vector3
					var ln: Vector3
					if through_riser:
						lp = Vector3(q.x, q.y, -float(kq) * STAIR_RUN)
						ln = Vector3(0, 0, 1)
						kq -= 1
					else:
						lp = Vector3(q.x, stair_tread_top_local(kq, q.x), q.z)
						ln = Vector3.UP
					best_t = tw
					best = {"pos": xf * lp, "normal": (xf.basis * ln).normalized(), "step": kq, "riser": through_riser, "flight": f}
				break
			prev_solid = solid
			prev = q
	return best


func _build_grand_staircase() -> void:
	"""Sculpted 3-story weathered-oak Victorian staircase + PALE peeling plaster + BOLD layered graffiti (Ref #3!)."""
	var g := Node3D.new()
	g.name = "GrandStaircase"
	g.position.x = -0.46
	staircase_group = g
	add_child(g)
	_add_reflection_probe(g, Vector3(-6.5, 4.5, -2.0), Vector3(10.0, 11.0, 14.0), true, 1.15)

	_add_glb(g, "grand_staircase_aaa", Vector3.ZERO, Vector3.ZERO, Vector3.ONE)

	# Enclose the back of the return. Its stained plaster follows the incline overhead.
	for bay in range(7):
		var height := 3.26 + bay * 0.37
		_add_box(g, Vector3(-7.16 + bay * 0.57, height * 0.5, -2.85), Vector3(0.579, height, 0.19), mats["plaster"])
	_add_graffiti_mural(g, Vector3(-5.39, 2.04, -2.742), Vector2(3.71, 3.51), Vector3.ZERO, "ward_inscriptions_1.png", 0.73)
	_add_graffiti_mural(g, Vector3(-4.8, 2.05, -2.739), Vector2(2.46, 3.79), Vector3.ZERO, "spalled_brick.png", 0.41)
	# Plastered soffit and a walkable ramp under the transverse return flight.
	var return_slope := atan2(3.38, 4.52)
	_add_box(g, Vector3(-5.59, 5.01, -2.66), Vector3(5.69, 0.24, 2.13), mats["plaster"], Vector3(0, 0, return_slope))
	_add_box(g, Vector3(-3.12, 6.86, -2.66), Vector3(0.68, 0.28, 2.18), mats["wood_carved"])
	_add_glb(g, "ornate_door", Vector3(-7.60, 3.58, -7.91), Vector3.ZERO, Vector3(1.10, 1.18, 1.10))
	# A closed flight of sagging oak treads turns into the original return landing.
	var flight := Node3D.new()
	flight.position = Vector3(-7.52, 0.0, 3.62)
	flight.rotation.y = 0.014
	flight.scale.x = 1.04
	g.add_child(flight)
	_add_glb(flight, "worn_oak_flight", Vector3.ZERO)
	register_stair_flight(flight)
	# The landing returns above the service passage, exposing the plaster soffit below its rail.
	var upper_flight := Node3D.new()
	upper_flight.position = Vector3(-4.81,3.50,-1.50)
	upper_flight.rotation.y = PI
	upper_flight.scale = Vector3(0.78,0.95,1.03)
	g.add_child(upper_flight)
	_add_glb(upper_flight, "worn_oak_flight", Vector3.ZERO)
	register_stair_flight(upper_flight)
	_add_box(upper_flight, Vector3(0,1.06,-2.12), Vector3(2.82,1.15,5.66), mats["plaster"], Vector3(atan2(0.219,0.284),0,0)).visible = false
	_build_stair_barricades(g, upper_flight)
	_add_box(g, Vector3(-5.92,3.37,-1.95), Vector3(4.91,0.25,1.32), mats["wood_carved"])
	_add_box(g, Vector3(-4.79,6.71,3.53), Vector3(2.40,0.28,1.23), mats["plaster"])
	var landing_key := SpotLight3D.new()
	landing_key.light_color = Color(1.0,0.79,0.56)
	landing_key.light_energy = 12.3
	landing_key.spot_angle = 51
	landing_key.spot_range = 7.5
	landing_key.shadow_enabled = true
	landing_key.set_meta("hero_shadow", true) # the staircase zone's one shadowed spot on WebGL2
	landing_key.light_bake_mode = Light3D.BAKE_STATIC
	g.add_child(landing_key)
	landing_key.look_at_from_position(g.to_global(Vector3(-6.94,6.67,-0.83)),g.to_global(Vector3(-4.7,5.26,0.73)))
	var stair_rng := RandomNumberGenerator.new()
	stair_rng.seed = 1967
	for step in range(0, 16, 2):
		var front := -step * 0.284
		var top := (step + 1) * 0.219
		for chip in range(stair_rng.randi_range(1, 2)):
			var side := -1.0 if stair_rng.randf() < 0.75 else 1.0
			var chip_pos := Vector3(side * stair_rng.randf_range(0.78, 1.31), top - 0.004, front - stair_rng.randf_range(0.034, 0.24))
			var size := stair_rng.randf_range(0.042, 0.132)
			_add_glb(flight, "rubble_boulder", chip_pos, Vector3(0.1, stair_rng.randf_range(0, TAU), 0.07), Vector3(size, size * 0.24, size * 0.65))
	_add_glb(g, "broken_lime_plaster", Vector3(-9.502, 4.17, -0.63), Vector3(-0.07, PI / 2.0, 0.015), Vector3(1.10, 1.05, 1.0))
	_add_graffiti_mural(g, Vector3(-7.03, 7.19, -7.90), Vector2(3.70, 3.05), Vector3.ZERO, "spalled_brick.png", 0.95)
	_add_glb(g, "landing_portal", Vector3(-7.86, 3.49, -3.16), Vector3(0, PI, 0), Vector3(1.12, 1.06, 0.96))
	_add_box(g, Vector3(-8.25, 5.53, -3.58), Vector3(3.28, 4.10, 0.38), mats["plaster_brick"])
	# Oak paneling and a continuous cornice along the return landing.
	# A strip of delaminating wall leaves a rough edge under the return balcony.
	_add_glb(g, "broken_spandrel", Vector3(-5.69, 0.23, -2.71), Vector3(0.04, 0.02, -0.07), Vector3(1.13, 1.58, 0.48))
	for panel in range(5):
		var z := -4.6 - panel * 0.65
		_add_box(g, Vector3(-9.38, 4.17, z), Vector3(0.14, 1.2, 0.58), mats["wood_carved"], Vector3.ZERO, false)
	_add_box(g, Vector3(-9.32, 4.8, -5.91), Vector3(0.24, 0.12, 3.37), mats["wood_carved"], Vector3.ZERO, false)
	_add_glb(g, "picture_frame", Vector3(-9.35, 4.11, -0.31), Vector3(0.12, PI * 0.5, -0.08), Vector3.ONE * 1.42)
	# A narrow upper landing wraps the stairwell and reveals a second row of spindles.
	# Service passage beside the return flight, framed by a plaster pier and a lintel.
	_add_box(g, Vector3(-3.54, 2.38, -2.31), Vector3(0.34, 4.76, 2.41), mats["plaster"])
	_add_box(g, Vector3(-3.54, 3.79, -0.06), Vector3(0.34, 2.01, 2.11), mats["plaster"])
	_add_box(g, Vector3(-3.54, 2.36, 1.54), Vector3(0.34, 4.72, 1.11), mats["plaster"])
	_add_glb(g, "broken_lime_plaster", Vector3(-3.721, 2.74, -2.34), Vector3(0.02, -PI / 2.0, -0.07), Vector3(0.60, 0.89, 1.0))
	_add_graffiti_mural(g, Vector3(-3.746, 1.91, -2.18), Vector2(2.08, 2.22), Vector3(0, -90, 0), "ward_inscriptions_1.png", 0.57)
	_add_graffiti_mural(g, Vector3(-3.732,2.05,1.52), Vector2(1.48,2.85), Vector3(0,-90,0), "ward_inscriptions_1.png", 0.95)
	_add_glb(g, "stripped_plaster", Vector3(-3.84,0.03,-1.95), Vector3(0,-0.035,0), Vector3(0.42,0.94,0.79))
	_add_glb(g, "splinter_heap", Vector3(-8.04,3.49,-2.07), Vector3(0,0.76,0), Vector3(0.60,0.58,0.61))
	# Two old cloth-covered wires sag below the landing fascia.
	for wire in range(2):
		var last := Vector3(-9.12, 7.52 + wire * 0.12, -2.86)
		for section in range(1, 15):
			var u := section / 14.0
			var pt := Vector3(-9.12 + 4.90 * u, 7.52 + wire * 0.12 + 0.16 * u - sin(PI * u) * (1.36 + wire * 0.19), -2.86 + 0.38 * u)
			var cable := _add_box(g, (last + pt) * 0.5, Vector3(0.023, 0.023, last.distance_to(pt)), mats["metal"], Vector3.ZERO, false)
			cable.look_at(g.to_global(pt))
			last = pt
	var upper_floor := 8.49
	_add_box(g, Vector3(-6.23, upper_floor, -4.22), Vector3(5.88, 0.29, 2.60), mats["plaster"])
	_add_box(g, Vector3(-6.23, upper_floor + 0.17, -2.95), Vector3(5.96, 0.10, 0.16), mats["wood_carved"])
	_add_box(g, Vector3(-6.23, upper_floor + 1.14, -2.95), Vector3(5.96, 0.13, 0.16), mats["wood_carved"])
	var spindle_xforms: Array[Transform3D] = []
	for spindle in range(22):
		if spindle != 7:
			spindle_xforms.append(Transform3D(Basis().scaled(Vector3.ONE * 0.92), Vector3(-9.05 + spindle * 0.263, upper_floor + 0.2, -2.95)))
	_add_glb_multimesh(g, "upper_spindle", spindle_xforms, null, 0.95)
	_add_glb(g, "arched_window", Vector3(-7.62, upper_floor + 0.23, -7.83), Vector3.ZERO, Vector3(1.06, 0.73, 1))
	var gallery_lamp := OmniLight3D.new()
	gallery_lamp.position = Vector3(-7.4, 9.55, -4.28)
	gallery_lamp.light_color = Color(1, 0.70, 0.39)
	gallery_lamp.light_energy = 3.2
	gallery_lamp.omni_range = 5.2
	gallery_lamp.shadow_enabled = false
	g.add_child(gallery_lamp)
	_add_glb(flight, "plaster_fall", Vector3(-1.03, 0.43, -0.51), Vector3(0.61, -0.47, 0.08), Vector3(0.34, 0.18, 0.47))
	_add_box(g, Vector3(-7.78, 3.427, -1.18), Vector3(2.76, 0.16, 0.77), mats["wood_carved"])
	var slope1 := atan2(0.219, 0.284)
	_add_box(flight, Vector3(0, 1.36, -2.41), Vector3(3.14, 1.18, 5.75), mats["wood_carved"], Vector3(slope1, 0, 0)).visible = false
	_add_box(flight, Vector3(-1.48, 2.35, -2.10), Vector3(0.26, 1.45, 5.75), mats["wood_carved"], Vector3(slope1, 0, 0)).visible = false
	_add_box(flight, Vector3(1.44, 2.35, -2.10), Vector3(0.26, 1.45, 5.75), mats["wood_carved"], Vector3(slope1, 0, 0)).visible = false
	_add_box(g, Vector3(-7.35, 3.45, -4.60), Vector3(5.10, 0.26, 6.80), mats["wood_carved"]).visible = false
	_add_box(g, Vector3(-1.20, 3.45, -6.35), Vector3(7.20, 0.26, 3.30), mats["wood_carved"]).visible = false
	# Invisible balustrade colliders prevent zombies or ragdolls from walking/hanging off the arch balcony lip!
	_add_box(g, Vector3(-1.20, 4.35, -4.68), Vector3(7.20, 1.80, 0.20), mats["wood_carved"]).visible = false
	_add_box(g, Vector3(2.40, 4.35, -6.35), Vector3(0.20, 1.80, 3.30), mats["wood_carved"]).visible = false

	# Bold high-contrast urban wildstyle graffiti + AmbientCG water leaks POPPING on pale dusty stairwell plaster!
	_add_graffiti_mural(g, Vector3(-9.48, 3.05, 0.35), Vector2(5.4, 4.4), Vector3(0, 90, 0), "ward_inscriptions_0.png", 0.98)
	_add_graffiti_mural(g, Vector3(-9.48, 6.35, -3.70), Vector2(5.6, 4.4), Vector3(0, 90, 0), "ward_inscriptions_1.png", 0.96)
	_add_graffiti_mural(g, Vector3(-6.20, 5.65, -7.94), Vector2(6.0, 4.6), Vector3(0, 0, 0), "ward_inscriptions_1.png", 0.95)
	_add_graffiti_mural(g, Vector3(-6.40, 9.05, -7.94), Vector2(5.4, 3.8), Vector3(0, 0, 0), "ward_inscriptions_0.png", 0.90)

	_add_graffiti_mural(g, Vector3(-9.46, 3.1, 0.14), Vector2(4.8, 5.8), Vector3(0,90,0), "seeping_plaster.png", 0.71)
	_add_graffiti_mural(g, Vector3(-3.75, 2.55, -2.15), Vector2(3.4, 4.4), Vector3(0,-90,0), "ward_inscriptions_0.png", 0.88)
	for step in [2, 7, 12]:
		var side := -1.0 if step % 3 != 0 else 1.0
		var pos := Vector3(side * stair_rng.randf_range(0.30,0.98), (step+1)*0.219, -step*0.284-0.08)
		_add_glb(flight, "plaster_fall", pos, Vector3(0.3,stair_rng.randf_range(-PI,PI),0.03), Vector3(0.48,0.24,0.34))
		_add_box(flight, pos + Vector3(-side*0.30,0.05,0), Vector3(0.77,0.046,0.081), mats["timber"], Vector3(0.12,stair_rng.randf_range(-0.35,0.35),0.06), false)
	var srng := RandomNumberGenerator.new()
	srng.seed = 3303
	var stair_wood: Array[Transform3D] = []
	var stair_conc: Array[Transform3D] = []
	for _k in range(22):
		var sx := srng.randf_range(-9.2, -4.4)
		var sz := srng.randf_range(2.2, 4.4)
		var sc := Vector3(srng.randf_range(0.08, 0.16), 0.025, srng.randf_range(0.32, 0.88))
		var b := Basis.from_euler(Vector3(srng.randf_range(-0.08, 0.08), srng.randf_range(0, TAU), srng.randf_range(-0.06, 0.06))) * Basis.from_scale(sc)
		var xf := Transform3D(b, Vector3(sx, 0.02, sz))
		if srng.randf() < 0.7:
			stair_wood.append(xf)
		else:
			stair_conc.append(xf)
	_add_box_multimesh(g, stair_wood, Vector3.ONE, mats["wood_carved"], false)
	_add_box_multimesh(g, stair_conc, Vector3.ONE, mats["concrete"], false)
	_add_glb(g, "cardboard_box", Vector3(-8.75, 0.0, 2.85), Vector3(0, 0.52, 0), Vector3(1.1, 1.1, 1.1))
	_add_glb(g, "wooden_chair", Vector3(-8.45, 3.58, -2.55), Vector3(0, 0.65, 0), Vector3(1.0, 1.0, 1.0))

	_add_glb(g, "caged_sconce", Vector3(-9.4, 4.75, -2.8), Vector3(0, PI * 0.5, 0), Vector3(1.25, 1.25, 1.25))
	var sl_mid := OmniLight3D.new()
	sl_mid.light_color = Color(1.0, 0.88, 0.72)
	sl_mid.light_energy = 3.8
	sl_mid.light_indirect_energy = 1.15
	sl_mid.light_volumetric_fog_energy = 0.45
	sl_mid.omni_range = 8.5
	sl_mid.omni_attenuation = 2.0
	sl_mid.shadow_enabled = true
	sl_mid.light_bake_mode = Light3D.BAKE_STATIC
	sl_mid.shadow_bias = 0.04
	sl_mid.position = Vector3(-9.05, 4.75, -2.2)
	g.add_child(sl_mid)

	# Upstairs spawn sits on the open landing: the arch balcony behind the sealed portal door is not reachable on foot
	spawn_points.append(Vector3(-9.0, 3.65, -2.3))


func _build_storage_alcove() -> void:
	var g := Node3D.new()
	g.name = "StorageAlcove"
	alcove_group = g
	add_child(g)

	_add_box(g, Vector3(-7.0, 0.008, 6.4), Vector3(5.6, 0.02, 2.9), mats["tile"], Vector3.ZERO, false)
	_add_box(g, Vector3(-4.2, 3.5, 6.2), Vector3(0.28, 7.0, 3.5), mats["plaster"])
	_add_glb(g, "ornate_door", Vector3(-7.6, 0.0, 7.88), Vector3(0, PI, 0), Vector3(0.95, 1.02, 0.95))

	for bp: Vector3 in [Vector3(-5.9, 0, 7.25), Vector3(-5.1, 0, 7.35), Vector3(-5.5, 0, 6.55)]:
		_add_glb(g, "wine_barrel", bp, Vector3(0, randf() * TAU, 0), Vector3(0.98, 0.98, 0.98), Vector3(0.65, 0.88, 0.65))
	for hp: Vector3 in [Vector3(-5.85, 1.15, 7.15), Vector3(-5.15, 1.15, 7.20), Vector3(-5.50, 1.78, 7.18)]:
		_add_glb(g, "wine_barrel", hp, Vector3(PI * 0.5, 0.14, 0.0), Vector3(0.92, 0.92, 0.92))
	_add_glb(g, "wooden_crate", Vector3(-8.8, 0, 6.9), Vector3(0, 0.25, 0), Vector3(1.1, 1.1, 1.1))
	_add_glb(g, "military_crate", Vector3(-8.4, 0, 5.8), Vector3(0, -0.3, 0), Vector3(1.15, 1.15, 1.15))


func _sample_disp_height(img: Image, u: float, v: float) -> float:
	if img == null:
		return 0.5
	var w := img.get_width()
	var h := img.get_height()
	if w <= 0 or h <= 0:
		return 0.5
	var fx := u - floorf(u)
	var fy := v - floorf(v)
	return img.get_pixel(clampi(int(fx * float(w)), 0, w - 1), clampi(int(fy * float(h)), 0, h - 1)).r


func _build_tunnel_vault_mesh(z_start := -7.7, z_end := -28.3, radius := 2.28, spring_y := 1.15, a_segs := 36, z_segs := 56) -> ArrayMesh:
	var d_img: Image = null
	if not OS.has_feature("web") and ResourceLoader.exists("res://assets/textures/brick_vault_disp.jpg"):
		var disp_tex := load("res://assets/textures/brick_vault_disp.jpg") as Texture2D
		d_img = disp_tex.get_image() if disp_tex else null
		if d_img and d_img.is_compressed():
			if d_img.decompress() != OK:
				d_img = null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a_min := -0.10
	var a_max := PI + 0.10
	var uv_density := 0.46
	var cols := a_segs + 1
	var rows := z_segs + 1
	var verts: PackedVector3Array = []
	var uvs: PackedVector2Array = []
	var norms: PackedVector3Array = []
	verts.resize(cols * rows)
	uvs.resize(cols * rows)
	norms.resize(cols * rows)

	for iz in range(rows):
		var tz := float(iz) / float(z_segs)
		var z := lerpf(z_start, z_end, tz)
		var end_fade := smoothstep(0.0, 0.04, tz) * (1.0 - smoothstep(0.96, 1.0, tz))
		for ia in range(cols):
			var ta := float(ia) / float(a_segs)
			var a := lerpf(a_min, a_max, ta)
			var u_m := -z
			var v_m := -a * radius
			var sag := (sin(z * 0.65 + 0.4) * 0.014 + sin(a * 3.0 + z * 0.35) * 0.010) * end_fade
			var h_disp := _sample_disp_height(d_img, u_m * uv_density, v_m * uv_density)
			# Recessed mortar / protruding bricks physically silhouette along the arch under flashlight!
			var relief := (h_disp - 0.5) * 0.026 * end_fade
			var r_eff := radius + sag - relief
			var ca := cos(a)
			var sa := sin(a)
			var idx := iz * cols + ia
			verts[idx] = Vector3(ca * r_eff, spring_y + sa * r_eff, z)
			uvs[idx] = Vector2(u_m, v_m)
			norms[idx] = Vector3(-ca, -sa, 0.0)

	for iz in range(rows):
		for ia in range(cols):
			var idx := iz * cols + ia
			var i_a0 := maxi(ia - 1, 0)
			var i_a1 := mini(ia + 1, a_segs)
			var i_z0 := maxi(iz - 1, 0)
			var i_z1 := mini(iz + 1, z_segs)
			var da := verts[iz * cols + i_a1] - verts[iz * cols + i_a0]
			var dz := verts[i_z1 * cols + ia] - verts[i_z0 * cols + ia]
			var n := dz.cross(da).normalized()
			if n.dot(norms[idx]) < 0.0:
				n = -n
			st.set_normal(n)
			st.set_uv(uvs[idx])
			st.add_vertex(verts[idx])

	for iz in range(z_segs):
		for ia in range(a_segs):
			var i00 := iz * cols + ia
			var i10 := iz * cols + (ia + 1)
			var i01 := (iz + 1) * cols + ia
			var i11 := (iz + 1) * cols + (ia + 1)
			# Clockwise front-face winding (cross opposite inward normal) facing INWARD into the tunnel!
			st.add_index(i00)
			st.add_index(i01)
			st.add_index(i11)
			st.add_index(i00)
			st.add_index(i11)
			st.add_index(i10)

	st.generate_tangents()
	return st.commit()


func _add_oriented_tri(st: SurfaceTool, p0: Vector3, uv0: Vector2, n0: Vector3,
		p1: Vector3, uv1: Vector2, n1: Vector3, p2: Vector3, uv2: Vector2, n2: Vector3, face_dir: Vector3) -> void:
	if (p1 - p0).cross(p2 - p0).dot(face_dir) <= 0.0:
		st.set_normal(n0); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n1); st.set_uv(uv1); st.add_vertex(p1)
		st.set_normal(n2); st.set_uv(uv2); st.add_vertex(p2)
	else:
		st.set_normal(n0); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n2); st.set_uv(uv2); st.add_vertex(p2)
		st.set_normal(n1); st.set_uv(uv1); st.add_vertex(p1)


func _build_tunnel_rib_mesh(radius := 2.26, depth := 0.22, width := 0.42, spring_y := 1.15, a_segs := 28) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a_min := -0.05
	var a_max := PI + 0.05
	var r_in := radius - depth
	var r_out := radius + 0.08
	var hz := width * 0.5
	for ia in range(a_segs):
		var a0 := lerpf(a_min, a_max, float(ia) / float(a_segs))
		var a1 := lerpf(a_min, a_max, float(ia + 1) / float(a_segs))
		var c0 := cos(a0); var s0 := sin(a0)
		var c1 := cos(a1); var s1 := sin(a1)
		var v0 := -a0 * r_in; var v1 := -a1 * r_in

		var p_in_0n := Vector3(c0 * r_in, spring_y + s0 * r_in, -hz)
		var p_in_0p := Vector3(c0 * r_in, spring_y + s0 * r_in, hz)
		var p_in_1n := Vector3(c1 * r_in, spring_y + s1 * r_in, -hz)
		var p_in_1p := Vector3(c1 * r_in, spring_y + s1 * r_in, hz)
		var n0 := Vector3(-c0, -s0, 0.0)
		var n1 := Vector3(-c1, -s1, 0.0)
		var n_mid := (n0 + n1).normalized()
		_add_oriented_tri(st, p_in_0p, Vector2(-hz, v0), n0, p_in_1p, Vector2(-hz, v1), n1, p_in_1n, Vector2(hz, v1), n1, n_mid)
		_add_oriented_tri(st, p_in_0p, Vector2(-hz, v0), n0, p_in_1n, Vector2(hz, v1), n1, p_in_0n, Vector2(hz, v0), n0, n_mid)

		var p_out_0p := Vector3(c0 * r_out, spring_y + s0 * r_out, hz)
		var p_out_1p := Vector3(c1 * r_out, spring_y + s1 * r_out, hz)
		var p_out_0n := Vector3(c0 * r_out, spring_y + s0 * r_out, -hz)
		var p_out_1n := Vector3(c1 * r_out, spring_y + s1 * r_out, -hz)
		var nf := Vector3(0, 0, 1)
		var nb := Vector3(0, 0, -1)
		_add_oriented_tri(st, p_in_0p, Vector2(r_in, v0), nf, p_out_1p, Vector2(r_out, v1), nf, p_in_1p, Vector2(r_in, v1), nf, nf)
		_add_oriented_tri(st, p_in_0p, Vector2(r_in, v0), nf, p_out_0p, Vector2(r_out, v0), nf, p_out_1p, Vector2(r_out, v1), nf, nf)
		_add_oriented_tri(st, p_in_0n, Vector2(r_in, v0), nb, p_in_1n, Vector2(r_in, v1), nb, p_out_1n, Vector2(r_out, v1), nb, nb)
		_add_oriented_tri(st, p_in_0n, Vector2(r_in, v0), nb, p_out_1n, Vector2(r_out, v1), nb, p_out_0n, Vector2(r_out, v0), nb, nb)

	st.generate_tangents()
	return st.commit()


func _build_catacomb_tunnel() -> void:
	"""SOLID SMOOTH CURVED BRICK BARREL-VAULT TUNNEL + CLOSE-RANGE RUBBLE lit ONLY by focused SureFire flashlight (Ref #13!)."""
	var g := Node3D.new()
	g.name = "CatacombTunnel"
	tunnel_group = g
	add_child(g)
	_add_reflection_probe(g, Vector3(0.0, 1.8, -18.0), Vector3(6.5, 5.0, 22.0), true, 1.15)
	_add_fog_volume(g, Vector3(0.0, 1.5, -17.5), Vector3(4.6, 3.6, 17.5), Color(0.32, 0.35, 0.40), 0.018)

	var tun_fl := _add_box(g, Vector3(0, -0.15, -18.0), Vector3(5.0, 0.3, 21.0), mats["tunnel_floor"])
	if tun_fl:
		tun_fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Continuous smooth horseshoe brick barrel vault mesh with meter-scaled continuous UVs + physical brick relief!
	var vault_mi := MeshInstance3D.new()
	vault_mi.name = "SmoothBrickBarrelVault"
	vault_mi.mesh = _build_tunnel_vault_mesh(-7.7, -28.3, 2.28, 1.15, 36, 56)
	vault_mi.material_override = mats["brick_vault"]
	vault_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(vault_mi)

	# Invisible arch collision hull matching the smooth barrel vault
	var arch_sb := StaticBody3D.new()
	arch_sb.collision_layer = 1
	arch_sb.set_meta(&"surface", "brick")
	for s in range(6):
		var a0 := (float(s) / 6.0) * PI
		var a1 := (float(s + 1) / 6.0) * PI
		var am := 0.5 * (a0 + a1)
		var seg_w := 2.0 * 2.28 * sin(0.5 * (a1 - a0)) + 0.14
		var cs := CollisionShape3D.new()
		var bsh := BoxShape3D.new()
		bsh.size = Vector3(0.36, seg_w, 20.6)
		cs.shape = bsh
		cs.position = Vector3(cos(am) * (2.28 + 0.16), 1.15 + sin(am) * (2.28 + 0.16), -18.0)
		cs.rotation = Vector3(0.0, 0.0, am)
		arch_sb.add_child(cs)
	g.add_child(arch_sb)

	# Lower vertical brick tunnel plinth walls below the springline
	_add_box(g, Vector3(-2.34, 0.62, -18.0), Vector3(0.38, 1.35, 20.6), mats["brick"])
	_add_box(g, Vector3(2.34, 0.62, -18.0), Vector3(0.38, 1.35, 20.6), mats["brick"])

	# Protruding curved radial brick arch ribs stepping cleanly along the enclosed vault
	var rib_mesh := _build_tunnel_rib_mesh(2.26, 0.22, 0.42, 1.15, 28)
	for i in range(5):
		var tz := -10.0 - i * 4.0
		var rmi := MeshInstance3D.new()
		rmi.mesh = rib_mesh
		rmi.material_override = mats["brick_vault"]
		rmi.position = Vector3(0.0, 0.0, tz)
		rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		g.add_child(rmi)
	var mid_rib := MeshInstance3D.new()
	mid_rib.mesh = rib_mesh
	mid_rib.material_override = mats["brick_vault"]
	mid_rib.position = Vector3(0.0, 0.0, -14.8)
	mid_rib.scale = Vector3(0.96, 0.97, 0.72)
	mid_rib.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	g.add_child(mid_rib)

	_add_glb(g, "wooden_crate", Vector3(1.28, 0.0, -21.4), Vector3(0, -0.45, 0.06), Vector3(0.95, 0.95, 0.95))
	_add_glb(g, "wine_barrel", Vector3(-1.32, 0.0, -22.6), Vector3(0.12, 0.4, 1.48), Vector3(0.88, 0.88, 0.88))

	# Hero fractured brick rubble + jagged splintered wooden beam right in the blazing flashlight hotspot (Ref #13 — ZERO boxy planks!)
	_add_glb(g, "vault_brickfall", Vector3(1.17,-0.14,-17.51), Vector3(0.12,-0.62,-0.11), Vector3(0.86,0.87,0.85))
	_add_glb(g, "vault_brickfall", Vector3(-1.42,-0.17,-17.87), Vector3(-0.04,1.70,0.16), Vector3(1.06,1.1,1.28))
	_add_glb(g, "splinter_heap", Vector3(-1.10,0.09,-14.43), Vector3(0.05,0.76,0.15), Vector3(0.83,0.91,0.73))
	_add_glb(g, "tunnel_rubble_hero", Vector3(-0.15, 0.0, -21.20), Vector3(0, PI - 0.18, 0), Vector3(0.92, 0.92, 0.92))

	# A recessed dressed-stone doorway interrupts the brick vault near the collapse.
	_add_glb(g, "hewn_archway", Vector3(-0.12, -0.35, -18.83), Vector3(-0.03, 0.27, 0.024), Vector3(1.17, 0.89, 1.05))
	var collapse_pile := _add_glb(g, "quarry_fall", Vector3(0.35,0.17,-15.56), Vector3(-0.23,1.72,-0.13), Vector3(1.19,1.21,1.06))
	if collapse_pile:
		var damp := ShaderMaterial.new()
		damp.shader = load("res://shaders/quarry_stone.gdshader")
		damp.set_shader_parameter("stone", load("res://assets/models/quarry_fall_SootedMasonry.jpg"))
		damp.set_shader_parameter("relief", load("res://assets/models/quarry_fall_QuarryRelief.jpg"))
		damp.set_shader_parameter("aggregate", load("res://assets/textures/concrete_rubble_albedo.jpg"))
		_apply_mat_recursive(collapse_pile,damp)
	# Rubble accumulates at the springing of the vault, leaving a worn strip down the middle.
	var bank := ShaderMaterial.new()
	bank.shader = load("res://shaders/collapsed_masonry.gdshader")
	for map_name in ["albedo", "normal", "disp", "rough"]:
		bank.set_shader_parameter(map_name + "_tex", load("res://assets/textures/tunnel_rubble_" + map_name + ".jpg"))
	var rubble_floor := PlaneMesh.new()
	rubble_floor.size = Vector2(4.48, 18.0)
	rubble_floor.subdivide_width = 24
	rubble_floor.subdivide_depth = 60
	var mound := MeshInstance3D.new()
	mound.mesh = rubble_floor
	mound.material_override = bank
	mound.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mound.position = Vector3(0, 0.006, -18.7)
	g.add_child(mound)
	# Rain-blackened fieldstones spill out of the mortar in uneven fans.
	for collapse in [
		[Vector3(-1.34,-0.02,-17.12),1.38,1.40],
		[Vector3(1.30,0.03,-18.67),0.83,0.77],
		[Vector3(-1.56,0.04,-21.6),0.36,0.82],
	]:
		_add_glb(g, "fallen_stone_bank", collapse[0], Vector3(0.11,collapse[1],-0.05), Vector3.ONE * collapse[2])
	_add_glb(g, "fractured_bricks", Vector3(1.34,-0.27,-16.1), Vector3(0.34,1.12,0.46), Vector3(0.77,1.18,1.07))
	_add_glb(g, "dry_windfall", Vector3(-0.93,0.04,-16.40), Vector3(0.06,1.03,0.14), Vector3.ONE*0.54)

	var bulb := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.042
	sp.height = 0.084
	bulb.mesh = sp
	bulb.material_override = mats["bulb_warm"]
	bulb.position = Vector3(0.0, 2.95, -26.2)
	g.add_child(bulb)
	var tl := OmniLight3D.new()
	tl.light_color = Color(1.0, 0.72, 0.36)
	tl.light_energy = 1.8
	tl.light_volumetric_fog_energy = 1.1
	tl.set_meta("keep_vol_fog", true)
	tl.omni_range = 8.0
	tl.omni_attenuation = 1.80
	tl.shadow_enabled = false
	tl.light_bake_mode = Light3D.BAKE_STATIC
	tl.position = Vector3(0.0, 2.75, -26.2)
	g.add_child(tl)

	spawn_points.append(Vector3(0.0, 0.1, -15.5))
	spawn_points.append(Vector3(0.0, 0.1, -24.5))


func _snow_hash21_exact(p: Vector2) -> float:
	var qx := p.x * 127.1
	var qy := p.y * 311.7
	var fx := qx - floorf(qx)
	var fy := qy - floorf(qy)
	var dd := fx * (fx + 34.53) + fy * (fy + 34.53)
	fx += dd
	fy += dd
	var v := fx * fy
	return v - floorf(v)


func _snow_vnoise(p: Vector2) -> float:
	var ix := floorf(p.x)
	var iy := floorf(p.y)
	var fx := p.x - ix
	var fy := p.y - iy
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	var a := _snow_hash21_exact(Vector2(ix, iy))
	var b := _snow_hash21_exact(Vector2(ix + 1.0, iy))
	var c := _snow_hash21_exact(Vector2(ix, iy + 1.0))
	var d := _snow_hash21_exact(Vector2(ix + 1.0, iy + 1.0))
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fy)


# Centre X/Z and half-extents of the cleared foundations, including both door approaches.
const CABIN_SNOW_PAD := Vector4(0.0, -55.0, 5.1, 7.0)
const SHED_SNOW_PAD := Vector4(17.0, -81.5, 7.8, 8.0)

func _pad_distance(x: float, z: float, pad: Vector4) -> float:
	return maxf(absf(x - pad.x) - pad.z, absf(z - pad.y) - pad.w)


func _snow_height_at(wx: float, wz: float) -> float:
	# CPU mirror of snow_height_fast() (shaders/snow_height.gdshaderinc). The drift hash runs on values in the
	# thousands, so float64 here and float32 on the GPU disagree by ~0.1 m (up to ~0.5 m) on the drifts.
	var edge := smoothstep(1.5, 5.2, absf(wx + 1.4 * sin(wz * 0.14)))
	var drift := _snow_vnoise(Vector2(wx * 0.36, wz * 0.36)) * (0.18 + 0.50 * edge)
	var track_x := wx + sin(wz * 0.29) * 0.67
	var rut := exp(-6.5 * pow(absf(absf(track_x) - 0.72), 2.0))
	var in_yard := smoothstep(-27.8, -28.8, wz)
	var wall_bank := in_yard * smoothstep(2.1, 3.8, absf(wx)) * exp(-absf(-28.4 - wz) * 0.75) * 0.34
	var fence_bank := in_yard * exp(-pow((absf(wx) - 8.4) / 1.45, 2.0)) * 0.22
	var cabin_bank := smoothstep(-51.5, -53.4, wz) * smoothstep(1.6, 3.4, absf(wx)) * 0.28
	var natural := drift - 0.11 * rut + 0.06 * sin(wx * 1.4 + wz * 0.9) + wall_bank + fence_bank + cabin_bank
	var distance := minf(_pad_distance(wx, wz, CABIN_SNOW_PAD), _pad_distance(wx, wz, SHED_SNOW_PAD))
	return lerpf(0.035, natural, smoothstep(0.0, 2.5, distance))


func _build_snow_courtyard() -> void:
	var g := Node3D.new()
	g.name = "SnowCourtyard"
	courtyard_group = g
	add_child(g)
	_add_reflection_probe(g, Vector3(0.0, 4.5, -48.0), Vector3(48.0, 14.0, 46.0), false, 1.05)
	_plan_forest_layout()

	# One 1 m heightfield for the courtyard, sawmill and the whole north forest (x -75..75, z -27.5..-190.5). The
	# lattice keeps the original half-metre Z phase, so every legacy sample is bit-identical.
	var hmap_body := StaticBody3D.new()
	hmap_body.name = "SnowTerrainCollider"
	hmap_body.collision_layer = 1
	hmap_body.set_meta(&"surface", "snow")
	hmap_body.set_meta(&"surface_type", "snow")
	var hmap_cs := CollisionShape3D.new()
	var hmap := HeightMapShape3D.new()
	var hm_w := 151
	var hm_d := 164
	hmap.map_width = hm_w
	hmap.map_depth = hm_d
	var hdata := PackedFloat32Array()
	hdata.resize(hm_w * hm_d)
	for iz in hm_d:
		var wz := -190.5 + float(iz)
		var row_off := iz * hm_w
		for ix in hm_w:
			var wx := -75.0 + float(ix)
			hdata[row_off + ix] = _snow_height_at(wx, wz)
	hmap.map_data = hdata
	hmap_cs.shape = hmap
	hmap_cs.position = Vector3(0.0, 0.0, -109.0)
	hmap_body.add_child(hmap_cs)
	g.add_child(hmap_body)

	# Tile snowfield into a seamless 2x4 grid (44x22.75m chunks) so WebGL2's 8-OmniLight-per-object limit NEVER drops Courtyard/Sawmill/Muzzle lights!
	var low_geo := OS.has_feature("web") or _is_compat_renderer()
	var chunk_mesh := PlaneMesh.new()
	chunk_mesh.size = Vector2(44.0, 22.75)
	chunk_mesh.subdivide_width = 56 if low_geo else 112
	chunk_mesh.subdivide_depth = 28 if low_geo else 56
	for cz_i in range(4):
		for cx_i in range(2):
			var snowfield := MeshInstance3D.new()
			snowfield.mesh = chunk_mesh
			snowfield.material_override = mats["snow_ground"]
			snowfield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			snowfield.position = Vector3(-22.0 + float(cx_i) * 44.0, 0.0, -107.125 + float(cz_i) * 22.75)
			snowfield.custom_aabb = AABB(Vector3(-22.0, -0.4, -11.375), Vector3(44.0, 2.4, 22.75))
			g.add_child(snowfield)
	# North forest + flank chunks on the same lattice (x -88..88, z down to -209.5); the far ring fades with distance
	for cz_n in range(-4, 4):
		for cx_n in range(-2, 2):
			if cz_n >= 0 and (cx_n == -1 or cx_n == 0):
				continue
			var sf := MeshInstance3D.new()
			sf.mesh = chunk_mesh
			sf.material_override = mats["snow_ground"]
			sf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sf.position = Vector3(-66.0 + float(cx_n + 2) * 44.0, 0.0, -107.125 + float(cz_n) * 22.75)
			sf.custom_aabb = AABB(Vector3(-22.0, -0.4, -11.375), Vector3(44.0, 2.4, 22.75))
			if cx_n == -2 or cx_n == 1 or cz_n <= -3:
				sf.visibility_range_end = 125.0
				sf.visibility_range_end_margin = 15.0
				sf.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			g.add_child(sf)

	_add_box(g, Vector3(-6.8, 3.0, -28.2), Vector3(9.2, 6.2, 0.7), mats["brick"])
	_add_box(g, Vector3(6.8, 3.0, -28.2), Vector3(9.2, 6.2, 0.7), mats["brick"])
	_add_box(g, Vector3(0.0, 4.9, -28.2), Vector3(4.8, 2.4, 0.7), mats["brick"])

	for side: float in [-1.0, 1.0]:
		var fx: float = side * 8.4
		for i in range(6):
			var fz: float = -31.0 - float(i) * 3.8
			_add_box(g, Vector3(fx, 0.62, fz), Vector3(0.14, 1.32, 0.14), mats["timber"], Vector3(0.04, 0, side * 0.05))
			if i < 5:
				_add_box(g, Vector3(fx, 0.96, fz - 1.9), Vector3(0.09, 0.11, 3.85), mats["timber"], Vector3.ZERO, false)
				_add_box(g, Vector3(fx, 0.48, fz - 1.9), Vector3(0.09, 0.11, 3.85), mats["timber"], Vector3.ZERO, false)

	var grng := RandomNumberGenerator.new()
	grng.seed = 3112
	for _r in range(14):
		var side_s := -1.0 if grng.randf() < 0.5 else 1.0
		var rx := side_s * grng.randf_range(5.8, 11.5)
		var rz := grng.randf_range(-52.5, -32.0)
		var k := grng.randi() % 4
		if k == 0:
			_add_glb(g, "rubble_boulder", Vector3(rx, -0.06, rz), Vector3(0, grng.randf_range(0, TAU), 0), Vector3.ONE * grng.randf_range(0.45, 0.85))
		elif k == 1:
			_add_glb(g, "winter_grass", Vector3(rx, 0.0, rz), Vector3(0, grng.randf_range(0, TAU), 0), Vector3.ONE * grng.randf_range(1.0, 1.45))
		elif k == 2:
			_add_glb(g, "dead_quiver_branch_01", Vector3(rx, 0.02, rz), Vector3(0, grng.randf_range(0, TAU), 0), Vector3.ONE * grng.randf_range(0.75, 1.25))
		else:
			_add_glb(g, "bark_debris", Vector3(rx, 0.01, rz), Vector3(0, grng.randf_range(0, TAU), 0), Vector3.ONE * grng.randf_range(0.85, 1.35))

	_add_glb(g, "fallen_log", Vector3(6.6, 0.0, -39.5), Vector3(0, 0.65, 0), Vector3(1.15, 1.15, 1.15))
	_add_glb(g, "fallen_log", Vector3(-6.4, 0.0, -44.2), Vector3(0, -0.82, 0), Vector3(1.10, 1.10, 1.10))

	var lp1 := Vector3(7.0, 0.0, -44.2)
	_add_box(g, lp1 + Vector3(0, 1.65, 0), Vector3(0.20, 3.3, 0.20), mats["timber"])
	_add_box(g, lp1 + Vector3(-0.38, 3.02, 0), Vector3(0.95, 0.12, 0.14), mats["timber"], Vector3.ZERO, false)
	_add_box(g, lp1 + Vector3(-0.38, 3.40, 0), Vector3(1.18, 0.10, 0.96), mats["timber"], Vector3(0.28, 0, 0), false)
	_add_box(g, lp1 + Vector3(-0.38, 3.40, 0), Vector3(1.18, 0.10, 0.96), mats["timber"], Vector3(-0.28, 0, 0), false)
	var lantern1 := _add_glb(g, "wooden_lantern", lp1 + Vector3(-0.62, 2.52, 0), Vector3.ZERO, Vector3(1.25, 1.25, 1.25))
	_spawn_crate(g, lp1 + Vector3(-0.45, 0.0, 0.55), 0.4, 0.92)
	var b1 := _add_box(g, lp1 + Vector3(-0.62, 2.74, 0), Vector3(0.14, 0.18, 0.14), mats["bulb_warm"], Vector3.ZERO, false)
	if b1:
		b1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The lantern hangs by its bail from the bracket arm (top face y = 3.08): AsylumLife lets it ride the wind
	_court_lantern_hook = lp1 + Vector3(-0.62, 3.06, 0)
	_court_lantern_parts.clear()
	if lantern1:
		_court_lantern_parts.append(lantern1)
	if b1:
		_court_lantern_parts.append(b1)
	var lgt1 := OmniLight3D.new()
	lgt1.light_color = Color(1.0, 0.72, 0.34)
	lgt1.light_energy = 8.7
	lgt1.light_volumetric_fog_energy = 0.89
	lgt1.set_meta("keep_vol_fog", true)
	lgt1.omni_range = 17.0
	lgt1.omni_attenuation = 1.48
	lgt1.shadow_enabled = true
	lgt1.position = lp1 + Vector3(-0.79, 2.55, 0.42)
	g.add_child(lgt1)
	_court_lantern_parts.append(lgt1)
	_add_fog_volume(g, lp1 + Vector3(-0.5, 1.8, 0.0), Vector3(8.5, 4.8, 8.5), Color(0.84, 0.62, 0.36), 0.020)

	var rng := RandomNumberGenerator.new()
	rng.seed = 2029
	var fir_xforms: Array[Transform3D] = []
	var dead_xforms: Array[Transform3D] = []
	var yfir_xforms: Array[Transform3D] = []
	var pine_xforms: Array[Transform3D] = []
	for i in range(20):
		var angle := -PI * 0.06 - (float(i) / 20.0) * PI * 0.88
		var radius := rng.randf_range(14.5, 29.5)
		var tx := cos(angle) * radius * 1.12
		var tz := -34.0 + sin(angle) * radius * 1.32
		if abs(tx) < 6.4 and tz > -62.0:
			tx += (7.6 if tx >= 0 else -7.6)
		# Keep West Quarantine Morgue footprint (x < -16.5, z in [-58.5, -38.5]) completely clear of trees!
		if tx < -16.5 and tz > -58.5 and tz < -38.5:
			continue
		var scl := rng.randf_range(0.95, 1.45)
		var ry := rng.randf_range(0.0, TAU)
		var xf := Transform3D(Basis.from_euler(Vector3(0, ry, 0)).scaled(Vector3.ONE * scl), Vector3(tx, -0.1, tz))
		if i % 3 != 2:
			fir_xforms.append(xf)
		else:
			dead_xforms.append(xf)

	var framing := [
		["fir_tree", Vector3(-9.2, -0.1, -34.5), 1.15],
		["fir_tree", Vector3(9.6, -0.1, -35.8), 1.20],
		["fir_tree", Vector3(-7.6, -0.05, -40.5), 0.78],
		["fir_tree", Vector3(7.8, -0.05, -48.5), 0.82],
		["fir_tree", Vector3(-4.5, -0.1, -51.6), 1.20],
		["fir_tree", Vector3(4.6, -0.1, -52.0), 1.22],
		["dead_winter_tree", Vector3(-4.0, -0.1, -50.0), 0.98],
		["dead_winter_tree", Vector3(4.1, -0.1, -50.4), 1.04],
		["fir_tree", Vector3(-6.8, -0.1, -59.5), 1.32],
		["fir_tree", Vector3(6.8, -0.1, -59.0), 1.28],
	]
	for fr in framing:
		var xf := Transform3D(Basis.from_euler(Vector3(0, rng.randf_range(0, TAU), 0)).scaled(Vector3.ONE * fr[2]), fr[1])
		if fr[0] == "fir_tree":
			fir_xforms.append(xf)
		else:
			dead_xforms.append(xf)

	# Younger firs fill the gaps in the understory along the fence.
	for i in range(12):
		var side := -1.0 if i % 2 == 0 else 1.0
		var pos := Vector3(side * rng.randf_range(6.2, 12.7), -0.04, rng.randf_range(-58.0, -31.5))
		yfir_xforms.append(Transform3D(Basis.from_euler(Vector3(0, rng.randf_range(0, TAU), 0)).scaled(Vector3.ONE * rng.randf_range(0.66, 1.65)), pos))

	# Younger Scots pines grow in the wind shadow of logs and the sagging fence.
	for pine in [
		[Vector3(-3.36, -0.15, -38.11), 0.89, 0.53],
		[Vector3(-3.66, -0.10, -43.45), 0.66, -0.83],
		[Vector3(-4.83, -0.11, -46.72), 0.85, 2.41],
		[Vector3(5.04, -0.12, -38.72), 1.13, -1.11],
		[Vector3(5.62, -0.09, -46.57), 1.05, 2.17],
	]:
		pine_xforms.append(Transform3D(Basis.from_euler(Vector3(0.04, pine[2], -0.09)).scaled(Vector3.ONE * pine[1]), pine[0]))
	# Small clustered plants track the thawed soil along the inside of the fence.
	var forest_rng := RandomNumberGenerator.new()
	forest_rng.seed = 29214
	for bank: float in [-1.0, 1.0]:
		for group in range(9):
			var z := -32.7 - group * 2.35 + forest_rng.randf_range(-0.56, 0.56)
			var x := -sin(z * 0.14) * 1.4 + bank * forest_rng.randf_range(4.35, 6.05)
			var clump := Vector3(x, -0.045, z)
			var species := "winter_grass" if (group % 2 == 0) else "undergrowth_fern"
			_add_glb(g, species, clump, Vector3(0, forest_rng.randf_range(0, TAU), 0), Vector3.ONE * forest_rng.randf_range(0.45, 0.82))
			if group % 3 == 1:
				yfir_xforms.append(Transform3D(Basis.from_euler(Vector3(0.07, forest_rng.randf_range(0, TAU), 0)).scaled(Vector3.ONE * forest_rng.randf_range(0.55, 0.98)), clump + Vector3(bank, 0, 0)))
			elif group % 3 == 2:
				_add_glb(g, "dry_windfall", clump, Vector3(0, forest_rng.randf_range(0, TAU), 0), Vector3.ONE * 0.82)
			else:
				_add_glb(g, "rubble_boulder", clump, Vector3(0, forest_rng.randf_range(0, TAU), 0), Vector3.ONE * forest_rng.randf_range(0.24, 0.51))
	_add_glb(g, "fallen_spruce", Vector3(5.83, -0.24, -42.6), Vector3(0.72, 1.44, 0.02), Vector3.ONE * 0.46)
	_add_glb(g, "fallen_spruce", Vector3(-3.75, -0.14, -50.35), Vector3(0, -0.61, -0.02), Vector3.ONE * 0.42)
	for thicket in [Vector3(4.85,-0.11,-35.32), Vector3(-2.87,-0.10,-39.7), Vector3(5.74,-0.08,-44.42), Vector3(-4.63,-0.13,-46.5)]:
		_add_glb(g, "spruce_snag", thicket, Vector3(0.12,forest_rng.randf_range(-PI,PI),0.08), Vector3.ONE*forest_rng.randf_range(0.52,0.81))
		pine_xforms.append(Transform3D(Basis.from_euler(Vector3(0.12,forest_rng.randf_range(-PI,PI),-0.09)).scaled(Vector3.ONE*forest_rng.randf_range(0.65,1.08)), thicket + Vector3(forest_rng.randfn(0,0.6),0,forest_rng.randfn(0,0.5))))
	# Stadium moon_bounce & canopy_light removed so lantern + flashlight carry contrast
	_add_fog_volume(g, Vector3(0.8, 0.83, -48.7), Vector3(20.4, 2.13, 8.6), Color(0.48, 0.46, 0.43), 0.021)
	var h_rng := RandomNumberGenerator.new()
	h_rng.seed = 4049
	for _ht in range(10):
		var htx := h_rng.randf_range(-17.8, -8.2)
		var htz := h_rng.randf_range(-47.5, -40.0)
		# Keep Quarantine Morgue East entry ramp approach completely clear!
		if htx < -12.0 and htz < -45.5:
			continue
		var hscl := h_rng.randf_range(0.90, 1.45)
		var xf := Transform3D(Basis.from_euler(Vector3(0, h_rng.randf_range(0, TAU), 0)).scaled(Vector3.ONE * hscl), Vector3(htx, -0.1, htz))
		if h_rng.randf() < 0.65:
			dead_xforms.append(xf)
		else:
			fir_xforms.append(xf)

	# Frame the Extended North Logging Yard horizon (z < -115 & flanks |x| > 26) with winter conifers!
	for ni in range(18):
		var nx := lerpf(-28.0, 26.0, float(ni) / 17.0) + h_rng.randf_range(-1.2, 1.2)
		var nz := -116.5 - h_rng.randf_range(0.0, 4.5)
		var nsc := h_rng.randf_range(1.1, 1.65)
		var nyaw := h_rng.randf_range(0, TAU)
		if _forest_road_or_creek(Vector2(nx, nz)):
			continue
		fir_xforms.append(Transform3D(Basis.from_euler(Vector3(0, nyaw, 0)).scaled(Vector3.ONE * nsc), Vector3(nx, _snow_height_at(nx, nz) - 0.15, nz)))
	for si in range(8):
		var sz := -74.0 - float(si) * 5.6
		for sx_base: float in [-26.5, 26.5]:
			var sx := sx_base + h_rng.randf_range(-1.5, 1.5)
			var ssc := h_rng.randf_range(1.05, 1.55)
			var syaw := h_rng.randf_range(0, TAU)
			if _forest_road_or_creek(Vector2(sx, sz)):
				continue
			fir_xforms.append(Transform3D(Basis.from_euler(Vector3(0, syaw, 0)).scaled(Vector3.ONE * ssc), Vector3(sx, _snow_height_at(sx, sz) - 0.15, sz)))

	for trunk in [
		[Vector3(-14.66, -0.1, -39.18), 1.72],
		[Vector3(-9.98, -0.1, -39.66), 1.64],
		[Vector3(-12.98, -0.1, -41.56), 1.80],
	]:
		dead_xforms.append(Transform3D(Basis.from_euler(Vector3(0.03, 0.41, 0.07)).scaled(Vector3.ONE * trunk[1]), trunk[0]))
	fir_xforms.append_array(dead_xforms)
	_add_glb_spatial_chunks(g, "fir_tree", fir_xforms, null, 0.85)
	_add_glb_spatial_chunks(g, "young_fir", yfir_xforms, null, 0.85)
	_add_glb_spatial_chunks(g, "winter_pine", pine_xforms, null, 0.85)
	for trunk in [
		[Vector3(-14.43, -0.19, -38.92), 1.25, 0.83],
		[Vector3(-10.35, -0.19, -38.83), 1.34, -1.12],
		[Vector3(-12.77, -0.16, -40.72), 1.43, -0.43],
	]:
		_add_glb(g, "spruce_snag", trunk[0], Vector3(0.06, trunk[2], 0.08), Vector3(trunk[1], trunk[1] * 1.31, trunk[1]))
	bg_horde_group = Node3D.new()
	bg_horde_group.name = "CourtyardHorde"
	g.add_child(bg_horde_group)
	if not _outdoor_hydrated and not OS.has_feature("web"):
		_deferred_outdoor_queue.append({"type": "courtyard_horde"})
	else:
		_populate_courtyard_horde()

	for entry in [
		[Vector3(-13.66, -0.14, -38.35), 0.27, 0.95],
		[Vector3(-10.29, -0.11, -38.61), -0.43, 1.01],
		[Vector3(-11.75, 0.0, -38.41), -0.15, 0.98],
	]:
		_add_glb(g, "winter_infected", entry[0], Vector3(0.025, entry[1], 0.035), Vector3.ONE * entry[2])

	var forest_rim := OmniLight3D.new()
	forest_rim.light_color = Color(0.56, 0.66, 0.82)
	forest_rim.light_energy = 1.35
	forest_rim.light_volumetric_fog_energy = 0.0
	forest_rim.omni_range = 10.5
	forest_rim.omni_attenuation = 1.55
	forest_rim.shadow_enabled = false
	forest_rim.position = Vector3(-9.59, 2.75, -38.55)
	forest_rim.set_meta("base_energy", 1.35)
	outdoor_fill_lights.append(forest_rim)
	g.add_child(forest_rim)
	_add_fog_volume(g, Vector3(-12.31, 1.86, -40.57), Vector3(7.3, 4.5, 4.0), Color(0.43, 0.47, 0.59), 0.025)

	var horde_rim_l := OmniLight3D.new()
	horde_rim_l.light_color = Color(0.72, 0.75, 0.90)
	horde_rim_l.light_energy = 0.96
	horde_rim_l.omni_range = 4.1
	horde_rim_l.omni_attenuation = 1.45
	horde_rim_l.light_size = 0.46
	horde_rim_l.shadow_enabled = false
	horde_rim_l.light_volumetric_fog_energy = 0.13
	horde_rim_l.position = Vector3(-12.68, 2.47, -35.34)
	horde_rim_l.set_meta("base_energy", 0.96)
	outdoor_fill_lights.append(horde_rim_l)
	g.add_child(horde_rim_l)
	var sky_bounce := OmniLight3D.new()
	sky_bounce.position = Vector3(-11.24, 2.36, -34.91)
	sky_bounce.light_color = Color(0.51, 0.57, 0.73)
	sky_bounce.light_energy = 0.36
	sky_bounce.omni_range = 9.8
	sky_bounce.light_specular = 0.10
	sky_bounce.set_meta("base_energy", 0.36)
	outdoor_fill_lights.append(sky_bounce)
	g.add_child(sky_bounce)
	var woodland_bounce := OmniLight3D.new()
	woodland_bounce.position = Vector3(-13.86, 2.13, -36.13)
	woodland_bounce.light_color = Color(0.60, 0.63, 0.85)
	woodland_bounce.light_energy = 0.58
	woodland_bounce.omni_range = 5.0
	woodland_bounce.light_specular = 0.16
	woodland_bounce.shadow_enabled = false
	woodland_bounce.set_meta("base_energy", 0.58)
	outdoor_fill_lights.append(woodland_bounce)
	g.add_child(woodland_bounce)
	var moon_break := SpotLight3D.new()
	moon_break.light_color = Color(0.82, 0.84, 0.91)
	moon_break.light_energy = 12.7
	moon_break.spot_range = 8.5
	moon_break.shadow_enabled = false
	moon_break.spot_angle = 37
	moon_break.light_specular = 0.10
	moon_break.light_cull_mask = 8
	moon_break.set_meta("base_energy", 12.7)
	outdoor_fill_lights.append(moon_break)
	g.add_child(moon_break)
	moon_break.look_at_from_position(Vector3(-13.39, 2.54, -34.82), Vector3(-12.21, 1.74, -37.15))

	# Courtyard side boundaries stop at the sawmill palisade (z = -66); north of it the forest walls take over
	# (_build_expanded_forest: x = +-75, z = -189, palisade carried out to both edges)
	_add_box(g, Vector3(-42.5, 3, -46.5), Vector3(1, 6, 41), mats["timber"]).visible = false
	_add_box(g, Vector3(28, 3, -46.5), Vector3(1, 6, 41), mats["timber"]).visible = false
	# Close the southern snow terrain edge outside the tunnel facade (|X| > 11.4, Z = -27.5) so nobody can walk off the snow void!
	# (split around the Bio-Lab transfer corridor, x in [-32.8, -27.2], whose own walls close that gap)
	_add_box(g, Vector3(-37.8, 3.0, -27.8), Vector3(9.9, 6.0, 1.0), mats["timber"]).visible = false
	_add_box(g, Vector3(-19.2, 3.0, -27.8), Vector3(15.9, 6.0, 1.0), mats["timber"]).visible = false
	_add_box(g, Vector3( 19.8, 3.0, -27.8), Vector3(17.0, 6.0, 1.0), mats["timber"]).visible = false

	# Collidable courtyard cover island (crates + timber barrier) creating a readable figure-8 kiting circuit!
	var h_isl := _snow_height_at(-1.8, -45.5)
	_add_glb(g, "military_crate", Vector3(-1.8, h_isl, -45.5), Vector3(0.0, 0.32, 0.0), Vector3(1.18, 1.18, 1.18), Vector3(1.3, 0.95, 0.9))
	_add_glb(g, "wooden_crate", Vector3(-0.7, h_isl, -46.0), Vector3(0.0, -0.25, 0.0), Vector3(1.05, 1.05, 1.05), Vector3(1.0, 0.95, 1.0))

	spawn_points.append(Vector3(-5.0, 0.1, -34.0))
	spawn_points.append(Vector3(5.5, 0.1, -36.5))
	spawn_points.append(Vector3(-10.5, 0.1, -45.0))
	spawn_points.append(Vector3(10.5, 0.1, -46.5))


func _populate_courtyard_horde() -> void:
	if bg_horde_group == null or not is_instance_valid(bg_horde_group):
		return
	var bg_horde := [
		["zombie_tactical", Vector3(-12.68, -0.06, -36.94), -0.14, 0.60],
		["zombie_tactical", Vector3(-11.02, -0.21, -37.23), -0.49, 0.36],
		["zombie_tactical", Vector3(-13.54, 0.02, -37.81), 0.62, 4.75],
		["zombie_tactical", Vector3(-13.74, -0.08, -36.97), 0.31, 0.35],
		["zombie_tactical", Vector3(-10.66, -0.19, -36.96), -0.62, 1.41],
		["winter_infected", Vector3(-12.55, 0.02, -39.05), 0.22, 0.85],
		["winter_infected", Vector3(-13.45, 0.02, -39.55), 0.32, 0.65],
		["zombie_runner", Vector3(-10.65, 0.02, -39.15), -0.18, 1.15],
	]
	if OS.has_feature("web"):
		bg_horde = bg_horde.slice(0, 4)
	for idx in bg_horde.size():
		var bh: Array = bg_horde[idx]
		var zb: Node3D = null
		var baked_p := "res://assets/baked/%s.scn" % bh[0]
		if (bh[0] == "zombie_tactical" or bh[0] == "zombie_runner") and ResourceLoader.exists(baked_p):
			var bp := load(baked_p) as PackedScene
			if bp:
				zb = bp.instantiate() as Node3D
				zb.position = bh[1]
				zb.rotation = Vector3(0.05, bh[2], 0.0)
				zb.scale = Vector3.ONE
				TextureDedup.dedup_subtree(zb)
				bg_horde_group.add_child(zb)
		else:
			zb = _add_glb(bg_horde_group, bh[0], bh[1], Vector3(0.05, bh[2], 0.0), Vector3.ONE * 1.13)
		if zb:
			var ap := _find_type(zb, "AnimationPlayer") as AnimationPlayer
			var sk := _find_type(zb, "Skeleton3D") as Skeleton3D
			if ap:
				var al := ap.get_animation_list()
				if not al.is_empty():
					var chosen := al[0]
					for an in al:
						if "spot" in an.to_lower():
							chosen = an
							break
					ap.play(chosen)
					ap.seek(float(bh[3]), true)
					ap.advance(0.0)
					ap.stop()
				ap.queue_free()
			if sk:
				sk.force_update_all_bone_transforms()
				sk.set_process(false)
			var z_var: int = ZombieAI.Variant.TACTICAL_SOLDIER if bh[0] == "zombie_tactical" else ZombieAI.Variant.RUNNER
			for surface: Node in zb.find_children("*", "MeshInstance3D", true, false):
				var actor_mesh := surface as MeshInstance3D
				var part := str(actor_mesh.name)
				if "eyelash" in part.to_lower() or (idx in [1, 3] and part.begins_with("SkiGoggle")):
					actor_mesh.hide()
					continue
				actor_mesh.layers = 8
				actor_mesh.lod_bias = 1.0
				actor_mesh.visibility_range_end = 0.0
				actor_mesh.extra_cull_margin = 1.0
				actor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if actor_mesh.mesh:
					for surface_id in actor_mesh.mesh.get_surface_count():
						var cur_m := actor_mesh.get_active_material(surface_id)
						if not (cur_m is ShaderMaterial):
							var mat_s := ZombieAI._upgrade_zombie_material(cur_m, z_var)
							actor_mesh.set_surface_override_material(surface_id, mat_s)


func _find_type(root: Node, cls: String) -> Node:
	if root.get_class() == cls:
		return root
	for c in root.get_children():
		var f := _find_type(c, cls)
		if f:
			return f
	return null


# Reuse the scanned frame, logs and pallet while clearing the rear threshold.
# Positions are evaluated in cabin space because the imported mesh children may carry transforms.
func _fit_cabin_doorway(cabin: Node3D, facade: Node3D) -> void:
	if facade == null:
		return
	for part: MeshInstance3D in facade.find_children("*", "MeshInstance3D", true, false):
		var furnishings := "_wood_funashing_" in str(part.name)
		if not (furnishings or "_Log_" in str(part.name) or "_wood_0_" in str(part.name)):
			continue
		var xf := cabin.global_transform.affine_inverse() * part.global_transform
		var inverse := xf.affine_inverse()
		var up := inverse.basis * Vector3.UP
		var source := part.mesh
		var result := ArrayMesh.new()
		for surface in source.get_surface_count():
			var arrays := source.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i in vertices.size():
				var v := xf * vertices[i]
				if furnishings:
					# The west pallet and east bunk are disconnected islands in one mesh.
					if v.x < 0.0:
						v.x = -4.05 + (v.x + 4.05) * 0.42
						vertices[i] = inverse * v
					continue
				var along_wall := 1.0 - smoothstep(-2.25, -1.8, v.z)
				var lift := smoothstep(0.4, 2.0, v.y) * (1.0 - smoothstep(2.8, 4.4, v.y))
				vertices[i] += up * (0.62 * along_wall * lift)
			arrays[Mesh.ARRAY_VERTEX] = vertices
			result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			result.surface_set_material(surface, source.surface_get_material(surface))
		part.mesh = result


# The endpoints describe the walking surface. Offset along its normal to keep both seams flush.
func _walkway(parent: Node3D, start: Vector3, end: Vector3, width: float, mat: Material) -> void:
	var basis := Basis.looking_at((end - start).normalized(), Vector3.UP)
	var offset := basis.y * 0.09
	_beam(parent, start - offset, end - offset, width, 0.18, mat, true)


func _build_cabin() -> void:
	var g := Node3D.new()
	g.name = "TimberCabin"
	g.position = Vector3(0.0, 0.0, -56.0)
	cabin_group = g
	add_child(g)

	var facade := _add_glb(g, "cabin_facade", Vector3(0, -0.03, 2.36), Vector3.ZERO, Vector3(1.20, 1.13, 1.29))

	_fit_cabin_doorway(g, facade)
	# The rear frame is centred at x=-1.69. Keep the shell, sill and outside landing aligned to it.
	var timber: Material = mats["timber"]
	_add_box(g, Vector3(0.0, 0.12, 0.35), Vector3(8.4, 0.18, 5.6), timber)
	_add_box(g, Vector3(-3.58, 2.2, -2.49), Vector3(2.04, 4.4, 0.40), timber).visible = false
	_add_box(g, Vector3(1.95, 2.2, -2.49), Vector3(5.58, 4.4, 0.40), timber).visible = false
	_add_box(g, Vector3(-1.70, 3.55, -2.49), Vector3(1.72, 1.62, 0.40), timber).visible = false
	_walkway(g, Vector3(-1.70, 0.21, -0.88), Vector3(-1.70, 0.43, -1.90), 1.68, timber)
	_add_box(g, Vector3(-1.70, 0.33, -2.32), Vector3(1.68, 0.20, 0.84), timber)
	_walkway(g, Vector3(-1.70, 0.43, -2.74), Vector3(-1.70, 0.03, -4.90), 1.68, timber)
	_add_box(g, Vector3(0.25, 0.115, 4.47), Vector3(1.86, 0.19, 2.70), timber)
	_walkway(g, Vector3(0.25, 0.21, 5.82), Vector3(0.25, 0.03, 7.12), 1.86, timber)
	_add_box(g, Vector3(-4.32, 2.2, 0.35), Vector3(0.44, 4.4, 5.4), mats["timber"]).visible = false
	_add_box(g, Vector3(4.52, 2.2, 0.35), Vector3(0.44, 4.4, 5.4), mats["timber"]).visible = false
	# Front wall either side of the real 1.9 m door opening (x -0.70 .. +1.20), plus the hearth corner
	_add_box(g, Vector3(-2.62, 2.2, 3.14), Vector3(3.84, 4.4, 0.24), mats["timber"]).visible = false
	_add_box(g, Vector3(2.97, 2.2, 3.14), Vector3(3.54, 4.4, 0.24), mats["timber"]).visible = false
	_add_box(g, Vector3(-2.09, 2.6, 2.72), Vector3(2.62, 5.2, 0.62), mats["concrete"]).visible = false
	# Built-in bunk / table platform on the east side (top ~1.1 m) and the rear shelving
	_add_box(g, Vector3(2.88, 0.56, 0.27), Vector3(2.80, 1.12, 1.90), mats["timber"]).visible = false
	_add_box(g, Vector3(2.25, 1.1, -2.17), Vector3(1.6, 2.2, 0.32), mats["timber"]).visible = false

	_add_glb(g, "wine_barrel", Vector3(-1.72, 0.14, 4.25), Vector3(0, 0.4, 0.06), Vector3(0.86, 0.86, 0.86))
	_add_glb(g, "wooden_crate", Vector3(-2.55, 0.0, 4.85), Vector3(0, 0.35, -0.05), Vector3(0.88, 0.88, 0.88))
	_add_glb(g, "ammo_box", Vector3(1.62, 0.14, 4.15), Vector3(0, -0.52, 0), Vector3(1.25, 1.25, 1.25))
	_add_glb(g, "trashbag", Vector3(2.32, 0.0, 4.95), Vector3(0, 1.2, 0), Vector3(1.15, 1.15, 1.15))
	_add_glb(g, "fallen_log", Vector3(3.15, 0.0, 5.55), Vector3(0, 0.38, 0), Vector3(0.85, 0.85, 0.85))
	_add_glb(g, "winter_grass", Vector3(-2.15, 0.0, 6.15), Vector3(0, 0.7, 0), Vector3(1.35, 1.35, 1.35))
	_add_glb(g, "winter_grass", Vector3(2.45, 0.0, 6.45), Vector3(0, 2.1, 0), Vector3(1.40, 1.40, 1.40))
	_add_glb(g, "dead_quiver_branch_01", Vector3(-1.45, 0.02, 7.20), Vector3(0, 0.5, 0), Vector3(1.15, 1.15, 1.15))

	# Exposed rafters + ridge purlin under the sagging shingle roof (and across its collapsed west bay). The roof
	# underside was ray-cast: rafter tops stay >= 0.10 m below it and both ends bed into the wall logs.
	var raft := _trim_mat("wood_dark")
	_add_box(g, Vector3(0.35, 5.80, 0.30), Vector3(0.16, 0.24, 5.62), raft, Vector3.ZERO, false)
	for rz: float in [-1.75, -0.85, 0.05, 0.95, 1.85, 2.65]:
		_beam(g, Vector3(-4.25, 3.50, rz), Vector3(0.27, 5.75, rz), 0.11, 0.17, raft)
		_beam(g, Vector3(0.43, 5.75, rz), Vector3(4.40, 3.62, rz), 0.11, 0.17, raft)
	# Work lamp now hangs from the -0.85 rafter instead of floating under the roof hole
	_add_glb(g, "hanging_industrial_lamp", Vector3(-1.85, 4.66, -0.85), Vector3.ZERO, Vector3(0.95, 0.95, 0.95))
	# Fallen roof debris under the collapsed bay
	_add_glb(g, "splinter_heap", Vector3(-3.22, 0.21, 0.63), Vector3(0.0, 0.6, 0.0), Vector3(0.75, 0.55, 0.7))
	_add_glb(g, "plaster_fall", Vector3(-3.30, 0.40, -1.28), Vector3(0.0, -0.4, 0.0), Vector3(0.55, 0.40, 0.55))
	# Banked coals in the stone hearth (front-left), the cabin's flickering key light
	_hearth_fire(g, Vector3(-2.08, 0.42, 2.62), 1.6, 6.0, Vector3(0.0, 0.0, -1.0), false)
	var cl := OmniLight3D.new()
	cl.light_color = Color(0.86, 0.88, 0.92)
	cl.light_energy = 0.12
	cl.light_volumetric_fog_energy = 0.0
	cl.omni_range = 2.65
	cl.shadow_enabled = false
	cl.position = Vector3(-1.27, 1.87, 4.98)
	g.add_child(cl)

	# Extra cluttered derelict shack debris around cabin porch (crates, tangled branches, dark rusted barrel!)
	_add_glb(g, "military_crate", Vector3(2.15, 0.0, 4.45), Vector3(0, -0.35, 0.06), Vector3(0.95, 0.95, 0.95))
	_add_glb(g, "dead_quiver_branch_01", Vector3(1.55, 0.02, 6.20), Vector3(0.08, -1.2, 0), Vector3(1.35, 1.35, 1.35))
	_add_glb(g, "bark_debris", Vector3(0.25, 0.01, 6.45), Vector3(0, 0.7, 0), Vector3(1.5, 1.2, 1.5))

	# Subtle distant warm amber streetlight halo high above cabin roof
	var top_bulb := MeshInstance3D.new()
	var tbsp := SphereMesh.new()
	tbsp.radius = 0.065
	tbsp.height = 0.13
	top_bulb.mesh = tbsp
	top_bulb.material_override = mats["bulb_warm"]
	top_bulb.position = Vector3(0.55, 4.82, 3.74)
	g.add_child(top_bulb)
	var top_l := OmniLight3D.new()
	top_l.light_color = Color(1.0, 0.68, 0.28)
	top_l.light_energy = 1.34
	top_l.light_volumetric_fog_energy = 2.2
	top_l.set_meta("keep_vol_fog", true)
	top_l.omni_range = 7.5
	top_l.omni_attenuation = 1.85
	top_l.position = Vector3(0.55, 4.76, 3.90)
	g.add_child(top_l)

	var cabin_bounce := OmniLight3D.new()
	cabin_bounce.light_color = Color(1.0, 0.72, 0.42)
	cabin_bounce.light_energy = 0.85
	cabin_bounce.light_specular = 0.0
	cabin_bounce.light_volumetric_fog_energy = 0.0
	cabin_bounce.light_bake_mode = Light3D.BAKE_DISABLED
	cabin_bounce.omni_range = 6.0
	cabin_bounce.omni_attenuation = 1.8
	cabin_bounce.shadow_enabled = false
	cabin_bounce.position = Vector3(0.0, 2.4, 0.5)
	g.add_child(cabin_bounce)

	# Cabin porch spot & dressing parented properly to cabin_group (NOT sawmill_group!)
	var porch_pool := SpotLight3D.new()
	porch_pool.light_color = Color(1.0, 0.76, 0.48)
	porch_pool.light_energy = 11.6
	porch_pool.light_cull_mask = 0xFFFFD
	porch_pool.spot_angle = 48.0
	porch_pool.spot_range = 12.0
	porch_pool.light_volumetric_fog_energy = 0.72
	porch_pool.shadow_enabled = true
	porch_pool.set_meta("hero_shadow", true) # the cabin zone's one shadowed spot on WebGL2
	porch_pool.light_bake_mode = Light3D.BAKE_STATIC
	g.add_child(porch_pool)
	porch_pool.look_at_from_position(g.to_global(Vector3(0.55, 4.67, 4.12)), g.to_global(Vector3(0.42, 0.0, 9.7)))
	_add_glb(g, "split_siding", Vector3(0.0, 2.85, 3.24), Vector3(-0.026, -0.014, 0.021), Vector3(1.40, 0.76, 1.08))
	_add_glb(g, "hanging_industrial_lamp", Vector3(0.55, 4.94, 3.70), Vector3(0.10, -0.30, -0.09), Vector3.ONE * 0.86)
	# Door lining centred on the real log opening (x -0.75..1.25); the torn-off door leans on the logs beside it
	_add_glb(g, "threshold_lining", Vector3(0.27, 0.06, 3.48), Vector3(0, 0.012, -0.009), Vector3(0.96, 0.91, 1))
	_add_glb(g, "ward_door", Vector3(1.62, 0.02, 3.52), Vector3(-0.08, 0.0, 0.186), Vector3(1.04, 1.21, 1))
	_add_glb(g, "splinter_heap", Vector3(-1.65, 0.00, 6.02), Vector3(-0.04, -0.73, 0), Vector3(0.82, 0.64, 0.68))
	_add_glb(g, "split_siding", Vector3(-3.47, -0.08, 4.02), Vector3(0.02, 0.10, 0.028), Vector3(0.84, 0.99, 1.01))
	_add_glb(g, "split_siding", Vector3(3.33, -0.12, 4.14), Vector3(-0.03, -0.14, -0.034), Vector3(0.77, 1.05, 0.96))
	_add_glb(g, "plaster_fall", Vector3(-2.08, -0.17, 6.16), Vector3(-0.10, 0.91, 0.04), Vector3(0.54, 0.46, 0.76))
	_add_glb(g, "caged_sconce", Vector3(1.78, 2.63, 6.12), Vector3.ZERO, Vector3.ONE * 0.86)
	_add_glb(g, "wooden_chair", Vector3(-2.02, 0.04, 5.86), Vector3(0.38, 0.67, -1.13), Vector3.ONE * 0.94)
	_add_glb(g, "dry_windfall", Vector3(1.78, 0.02, 6.73), Vector3(0, -0.89, 0), Vector3.ONE * 0.85)
	spawn_points.append(Vector3(0.0, 0.1, -51.5))


func _spawn_evidence_chest(parent: Node3D, node_name: String, pos: Vector3, rot_y: float, beacon_h := 24.0) -> InteractableObject:
	# Raised snow-cleared heavy timber plinth so chest NEVER sinks into snow drifts!
	_add_box(parent, pos + Vector3(0.0, -0.14, 0.0), Vector3(2.15, 0.34, 1.35), mats["timber"], Vector3(0.0, rot_y, 0.0))
	var mbox := InteractableObject.new()
	mbox.name = node_name
	mbox.kind = InteractableObject.Kind.MYSTERY_BOX
	mbox.cost = 500
	mbox.collision_layer = 16 | 1
	mbox.position = pos + Vector3(0.0, 0.03, 0.0)
	mbox.rotation.y = rot_y
	parent.add_child(mbox)
	# Generous interaction focus collider so 3.2m eye ray never scans past the chest!
	var mcol := CollisionShape3D.new()
	var msh := BoxShape3D.new()
	msh.size = Vector3(1.75, 1.15, 1.05)
	mcol.shape = msh
	mcol.position = Vector3(0.0, 0.58, 0.0)
	mbox.add_child(mcol)

	var chest_inst := _add_glb(mbox, "evidence_chest_aaa", Vector3.ZERO, Vector3.ZERO, Vector3.ONE)
	if chest_inst:
		var found_lid := chest_inst.find_child("Lid", true, false) as Node3D
		if found_lid:
			mbox.lid_node = found_lid
	if mbox.lid_node == null:
		_add_box(mbox, Vector3(0, 0.30, 0), Vector3(1.48, 0.60, 0.68), mats["wood_carved"], Vector3.ZERO, false)
		var lid := Node3D.new()
		lid.position = Vector3(0, 0.60, -0.34)
		mbox.add_child(lid)
		_add_box(lid, Vector3(0, 0.06, 0.34), Vector3(1.52, 0.12, 0.72), mats["timber"], Vector3.ZERO, false)
		mbox.lid_node = lid

	var ml := OmniLight3D.new()
	ml.light_color = Color(1.0, 0.74, 0.28)
	ml.light_energy = 1.65
	ml.light_volumetric_fog_energy = 1.65
	ml.set_meta("keep_vol_fog", true)
	ml.omni_range = 7.5
	ml.omni_attenuation = 1.45
	ml.shadow_enabled = false
	ml.position = Vector3(0.0, 0.85, 0.0)
	mbox.add_child(ml)
	mbox.glow_light = ml
	_dress_box_beacon(mbox, beacon_h)
	interactables.append(mbox)
	return mbox


# Centreline of the two flights, turning landing and deck entrance. The fallback router follows
# the same centreline through the switchback when a navigation map is unavailable.
const TOWER_FOOT := Vector3(-18.2, 0.0, -83.6)
const TOWER_LOWER_LANDING := Vector3(-18.2, 3.78, -72.58)
const TOWER_UPPER_LANDING := Vector3(-14.54, 3.78, -72.58)
const TOWER_ENTRY := Vector3(-14.54, 7.01, -81.90)

func _build_sawmill_perimeter() -> void:
	var g := Node3D.new()
	g.name = "FrozenSawmill"
	sawmill_group = g
	add_child(g)

	# 1. Perimeter fence at z = -66.0 extended west to x = -43.0 (ZERO bypass gap!) with Breach Gate opening at x = 5.5..10.5 (750 PTS)
	_add_box(g, Vector3(-18.75, 1.15, -66.0), Vector3(48.5, 3.1, 0.28), mats["timber"])
	_add_box(g, Vector3(19.25, 1.15, -66.0), Vector3(17.5, 3.1, 0.28), mats["timber"])
	for px: float in [-38.0, -30.0, -22.0, -14.0, -6.0, 2.0, 5.4, 10.6, 16.0, 22.0]:
		_add_box(g, Vector3(px, 1.35, -66.0), Vector3(0.34, 3.5, 0.34), mats["timber"], Vector3.ZERO, false)
	# Warm gate guide lantern so player immediately spots the Sawmill Breach Gate in blackout night!
	var gate_l := OmniLight3D.new()
	gate_l.light_color = Color(1.0, 0.68, 0.26)
	gate_l.light_energy = 2.8
	gate_l.light_volumetric_fog_energy = 1.2
	gate_l.set_meta("keep_vol_fog", true)
	gate_l.omni_range = 9.5
	gate_l.shadow_enabled = false
	gate_l.position = Vector3(8.0, 3.1, -65.4)
	g.add_child(gate_l)

	var gate := InteractableObject.new()
	gate.name = "SawmillBreachGate"
	gate.kind = InteractableObject.Kind.BREACH_GATE
	gate.cost = 750
	gate.collision_layer = 1 | 16
	gate.position = Vector3(8.0, 0.0, -66.0)
	g.add_child(gate)
	var gcol := CollisionShape3D.new()
	var gsh := BoxShape3D.new(); gsh.size = Vector3(5.0, 2.8, 0.55)
	gcol.shape = gsh; gcol.position = Vector3(0.0, 1.4, 0.0)
	gate.add_child(gcol)
	var gvis := Node3D.new(); gvis.position = Vector3(-2.5, 0.0, 0.0)
	gate.add_child(gvis)
	gate.gate_visual = gvis
	_add_box(gvis, Vector3(2.5, 1.35, 0.0), Vector3(4.9, 2.5, 0.08), mats["metal"], Vector3.ZERO, false)
	_dress_gate(gvis, 5.0, 2.7)
	interactables.append(gate)

	# 2. Staggered Stacked Pine Logs breaking up long lanes (merged GLBs, 1 draw call each!)
	for log_spec in [
		[Vector3(-4.0, 0.0, -73.5), 0.12],
		[Vector3(-5.8, 0.0, -84.2), -0.18],
		[Vector3(3.4, 0.0, -79.8), 0.24],
	]:
		var lp: Vector3 = log_spec[0]
		var ly := _snow_height_at(lp.x, lp.z)
		_add_glb(g, "sawmill_log_stack", Vector3(lp.x, ly, lp.z), Vector3(0.0, float(log_spec[1]), 0.0), Vector3.ONE)
		_add_box(g, Vector3(lp.x, ly + 0.9, lp.z), Vector3(6.6, 1.8, 2.5), mats["timber"], Vector3(0.0, float(log_spec[1]), 0.0)).visible = false

	# 3. Climbable Wooden Watchtower at (-13.0, 0.0, -84.0) with aligned ramps & full parapet colliders!
	var tower := _add_glb(g, "watchtower_aaa", Vector3(-13.0, 0.0, -84.0))
	# The roof scan was installed valley-up, leaving the corner posts short of the eaves.
	var roof := tower.find_child("WatchtowerRoof", true, false) as MeshInstance3D if tower else null
	if roof:
		roof.rotation.z = PI
		roof.position.y = 20.72
		roof.create_trimesh_collision()
	for post_x: float in [-15.75, -10.25]:
		_add_box(g, Vector3(post_x, 10.18, -84.0), Vector3(0.34, 0.22, 6.0), mats["timber"])
	_add_box(g, Vector3(-13.0, 6.86, -84.0), Vector3(6.2, 0.30, 6.2), mats["timber"]).visible = false
	# Waist-high parapet colliders matching watchtower_aaa.glb (leaving south-west stair opening clear!)
	_add_box(g, Vector3(-13.0, 7.62, -86.85), Vector3(6.0, 1.25, 0.24), mats["timber"]).visible = false
	_add_box(g, Vector3(-11.75, 7.62, -81.15), Vector3(3.5, 1.25, 0.24), mats["timber"]).visible = false
	_add_box(g, Vector3(-10.15, 7.62, -84.0), Vector3(0.24, 1.25, 5.8), mats["timber"]).visible = false
	_add_box(g, Vector3(-15.85, 7.62, -85.25), Vector3(0.24, 1.25, 3.3), mats["timber"]).visible = false
	# The opening between the southwest post and the south rail is x=-15.59..-13.50.
	# Each flight ends on the edge of its landing; the free turning area spans both flight widths.
	var timber: Material = mats["timber"]
	_add_box(g, Vector3(-15.75, 8.30, -81.25), Vector3(0.32, 2.60, 0.32), timber).visible = false
	var toe := TOWER_FOOT + Vector3.UP * (_snow_height_at(TOWER_FOOT.x, TOWER_FOOT.z) - 0.12)
	_walkway(g, toe, TOWER_LOWER_LANDING + Vector3.FORWARD * 1.42, 2.40, timber)
	_add_box(g, Vector3(-16.46, 3.65, -72.58), Vector3(5.96, 0.26, 2.84), timber)
	for x: float in [-19.15, -13.80]:
		_add_box(g, Vector3(x, 1.80, -72.50), Vector3(0.26, 3.65, 0.26), timber)
	_walkway(g, TOWER_UPPER_LANDING + Vector3.FORWARD * 1.42, TOWER_ENTRY + Vector3.BACK, 2.02, timber)

	# Nighttime deck & stair task lamps so Watchtower silhouette & climb route read clearly at night!
	var deck_l := OmniLight3D.new()
	deck_l.light_color = Color(1.0, 0.74, 0.38)
	deck_l.light_energy = 3.2
	deck_l.omni_range = 10.0
	deck_l.shadow_enabled = false
	deck_l.position = Vector3(-13.0, 9.2, -84.0)
	g.add_child(deck_l)
	var stair_l := OmniLight3D.new()
	stair_l.light_color = Color(0.86, 0.76, 0.58)
	stair_l.light_energy = 1.8
	stair_l.omni_range = 8.0
	stair_l.shadow_enabled = false
	stair_l.position = Vector3(-16.8, 5.4, -72.5)
	g.add_child(stair_l)

	var t_bulb := _add_box(g, Vector3(-10.4, 9.25, -81.4), Vector3(0.28, 0.24, 0.28), mats["bulb_warm"], Vector3.ZERO, false)
	if t_bulb: t_bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var t_spot := SpotLight3D.new()
	t_spot.name = "WatchtowerSearchlight"
	t_spot.light_color = Color(1.0, 0.72, 0.32)
	t_spot.light_energy = 26.0
	t_spot.light_volumetric_fog_energy = 1.6
	t_spot.set_meta("keep_vol_fog", true)
	t_spot.spot_range = 32.0
	t_spot.spot_angle = 36.0
	t_spot.shadow_enabled = not _is_compat_renderer()
	t_spot.light_bake_mode = Light3D.BAKE_STATIC
	g.add_child(t_spot)
	t_spot.look_at_from_position(Vector3(-10.4, 9.1, -81.4), Vector3(4.5, 0.5, -74.0))

	# 4. Iced Diesel Generator & Sunken Bunker Hatch Collar
	var h_gen := _snow_height_at(8.5, -74.5)
	_add_glb(g, "diesel_generator_aaa", Vector3(8.5, h_gen, -74.5), Vector3(0, 0.25, 0), Vector3.ONE)
	_add_box(g, Vector3(8.5, h_gen + 0.85, -74.5), Vector3(1.7, 1.6, 2.8), mats["metal"]).visible = false
	var h_hat := _snow_height_at(10.5, -70.5)
	_add_box(g, Vector3(10.5, h_hat + 0.14, -70.5), Vector3(2.2, 0.28, 2.6), mats["concrete"])
	_add_box(g, Vector3(12.2, h_hat + 0.12, -70.5), Vector3(1.8, 0.12, 2.2), mats["metal"], Vector3(0.0, 0.0, 0.12))

	# 5. Corrugated Sawmill Shed at (17.5, h_shed, -82.0) — raised ABOVE local snow with solid floor collider!
	var h_shed := maxf(_snow_height_at(17.5, -82.0), maxf(_snow_height_at(14.0, -78.0), _snow_height_at(21.0, -86.0))) + 0.12
	_add_glb(g, "sawmill_shed_aaa", Vector3(17.5, h_shed, -82.0), Vector3.ZERO, Vector3.ONE)
	# Solid Shed wooden floor collider + ramp thresholds at South & West doors!
	_add_box(g, Vector3(17.5, h_shed + 0.04, -82.0), Vector3(11.2, 0.20, 12.2), mats["timber"]).visible = false
	_walkway(g, Vector3(16.0, h_shed + 0.14, -75.90), Vector3(16.0, 0.03, -74.20), 2.8, mats["timber"])
	_walkway(g, Vector3(11.90, h_shed + 0.14, -82.0), Vector3(10.10, 0.03, -82.0), 2.9, mats["timber"])
	_add_box(g, Vector3(17.5, h_shed + 2.6, -88.0), Vector3(11.2, 5.2, 0.3), mats["metal"]).visible = false
	_add_box(g, Vector3(23.0, h_shed + 2.6, -82.0), Vector3(0.3, 5.2, 12.2), mats["metal"]).visible = false
	_add_box(g, Vector3(13.25, h_shed + 2.6, -76.0), Vector3(2.7, 5.2, 0.3), mats["metal"]).visible = false
	_add_box(g, Vector3(20.25, h_shed + 2.6, -76.0), Vector3(5.7, 5.2, 0.3), mats["metal"]).visible = false
	_add_box(g, Vector3(12.0, h_shed + 2.6, -85.75), Vector3(0.3, 5.2, 4.5), mats["metal"]).visible = false
	_add_box(g, Vector3(12.0, h_shed + 2.6, -78.25), Vector3(0.3, 5.2, 4.5), mats["metal"]).visible = false

	var shed_l := OmniLight3D.new()
	shed_l.light_color = Color(1.0, 0.72, 0.36)
	shed_l.light_energy = 4.6
	shed_l.omni_range = 11.5
	shed_l.shadow_enabled = false
	shed_l.position = Vector3(17.5, h_shed + 3.8, -82.0)
	g.add_child(shed_l)
	# Exterior doorway key lamp framing the Shed entrance at night
	var shed_door_l := OmniLight3D.new()
	shed_door_l.light_color = Color(1.0, 0.70, 0.30)
	shed_door_l.light_energy = 2.4
	shed_door_l.omni_range = 8.5
	shed_door_l.shadow_enabled = false
	shed_door_l.position = Vector3(11.3, h_shed + 3.2, -82.0)
	g.add_child(shed_door_l)

	# Second Hollow Evidence Chest inside Sawmill Shed (raised cleanly on wooden floor!)
	_spawn_evidence_chest(g, "MysteryBoxSawmill", Vector3(19.8, h_shed + 0.18, -79.2), -PI * 0.5)

	# Powered Sawmill Armory Upgrade Bench (MK-II Weapon Upgrades + Ammo Refill — gives Shed & Power real strategic payoff!)
	var bench := InteractableObject.new()
	bench.name = "SawmillUpgradeBench"
	bench.kind = InteractableObject.Kind.UPGRADE_BENCH
	bench.cost = 1500
	bench.collision_layer = 16 | 1
	bench.position = Vector3(19.6, h_shed + 0.14, -84.8)
	bench.rotation.y = -PI * 0.5
	g.add_child(bench)
	var bcol := CollisionShape3D.new()
	var bsh := BoxShape3D.new()
	bsh.size = Vector3(2.1, 1.85, 1.1)
	bcol.shape = bsh
	bcol.position = Vector3(0.0, 0.92, 0.0)
	bench.add_child(bcol)
	_add_glb(bench, "upgrade_bench_aaa", Vector3.ZERO, Vector3.ZERO, Vector3.ONE)
	var bl := OmniLight3D.new()
	bl.light_color = Color(0.24, 0.88, 1.0)
	bl.light_energy = 0.25
	bl.light_volumetric_fog_energy = 0.9
	bl.set_meta("keep_vol_fog", true)
	bl.omni_range = 6.5
	bl.shadow_enabled = false
	bl.position = Vector3(0.0, 1.65, 0.25)
	bench.add_child(bl)
	bench.glow_light = bl
	interactables.append(bench)

	sawmill_spawn_points = [
		Vector3(-21.0, _snow_height_at(-21.0, -70.0) + 0.1, -70.0),
		Vector3(-21.0, _snow_height_at(-21.0, -86.0) + 0.1, -86.0),
		Vector3(3.0, _snow_height_at(3.0, -89.5) + 0.1, -89.5),
		Vector3(22.0, _snow_height_at(22.0, -89.0) + 0.1, -89.0),
		Vector3(22.0, _snow_height_at(22.0, -72.0) + 0.1, -72.0),
	]


func _build_boiler_wing() -> void:
	# Wing 1: East Boiler & Generator Wing (x in [10.05, 30.45], z in [-6.5, +9.5] -> +320 m² indoor industrial hall!)
	var g := Node3D.new()
	g.name = "EastBoilerWing"
	boiler_group = g
	add_child(g)
	_add_reflection_probe(g, Vector3(20.2, 2.6, 1.5), Vector3(22.0, 6.2, 18.0), true, 1.15)

	# Solid concrete floor (overlapped into Lobby threshold at x=10.05 for zero seam!) & plaster-brick ceiling
	_add_box(g, Vector3(20.25, -0.15, 1.5), Vector3(20.4, 0.30, 16.4), mats["concrete"])
	_add_box(g, Vector3(20.25, 5.25, 1.5), Vector3(20.4, 0.30, 16.4), mats["plaster_brick"])
	# Perimeter walls (North z=-6.55, South z=9.55, East x=30.35, SW West-return sealing z in [8.15, 9.65] + brick backing behind Lobby arched windows!)
	_add_box(g, Vector3(20.35, 2.6, -6.55), Vector3(20.2, 5.4, 0.4), mats["brick"])
	_add_box(g, Vector3(20.35, 2.6, 9.55), Vector3(20.2, 5.4, 0.4), mats["brick"])
	_add_box(g, Vector3(30.35, 2.6, 1.5), Vector3(0.4, 5.4, 16.4), mats["brick"])
	_add_box(g, Vector3(10.15, 2.6, 8.90), Vector3(0.4, 5.4, 1.52), mats["brick"])
	for wz_back: float in [-3.4, 0.25]:
		_add_box(g, Vector3(10.32, 3.25, wz_back), Vector3(0.24, 3.2, 2.55), mats["brick"])
	# Steel ceiling girders
	for gx: float in [14.0, 19.0, 24.0, 28.0]:
		_add_box(g, Vector3(gx, 4.95, 1.5), Vector3(0.28, 0.36, 15.8), mats["metal"], Vector3.ZERO, false)

	# Boiler Wing Breach Gate in East Lobby doorway (x = 10.25, z = 3.25, 750 PTS, swings cleanly into Boiler Wing!)
	var gate := InteractableObject.new()
	gate.name = "BoilerBreachGate"
	gate.kind = InteractableObject.Kind.BREACH_GATE
	gate.gate_id = "boiler"
	gate.gate_label = "BOILER WING GATE"
	gate.gate_open_yaw = -1.65
	gate.cost = 750
	gate.collision_layer = 1 | 16
	gate.position = Vector3(10.25, 0.0, 3.25)
	gate.rotation.y = PI * 0.5
	g.add_child(gate)
	var gcol := CollisionShape3D.new()
	var gsh := BoxShape3D.new(); gsh.size = Vector3(2.65, 3.2, 0.45)
	gcol.shape = gsh; gcol.position = Vector3(0.0, 1.6, 0.0)
	gate.add_child(gcol)
	var gvis := Node3D.new(); gvis.position = Vector3(-1.3, 0.0, 0.0)
	gate.add_child(gvis)
	gate.gate_visual = gvis
	_add_box(gvis, Vector3(1.3, 1.55, 0.0), Vector3(2.55, 3.1, 0.10), mats["metal"], Vector3.ZERO, false)
	_dress_gate(gvis, 2.6, 3.1)
	interactables.append(gate)

	# Twin Industrial Cast-Iron Furnaces seated firmly on concrete cradles + Smokestacks + Overhead Piping + Cover Crates
	var firebox_m := StandardMaterial3D.new()
	firebox_m.albedo_color = Color(1.0, 0.38, 0.08); firebox_m.emission_enabled = true
	firebox_m.emission = Color(1.0, 0.34, 0.06); firebox_m.emission_energy_multiplier = 3.2
	_firebox_mat = firebox_m
	for bz: float in [-2.8, 5.8]:
		if _has_prop("prop_boiler"):
			# Modelled fire-tube boiler on its masonry saddles, firebox door ajar toward the entrance
			var b_inst := _add_glb(g, "prop_boiler", Vector3(24.5, 0.0, bz))
			var glow := _find_named(b_inst, "FireGlow") if b_inst else null
			if glow is MeshInstance3D:
				(glow as MeshInstance3D).material_override = firebox_m
			var fire_l := OmniLight3D.new()
			fire_l.light_color = Color(1.0, 0.42, 0.10)
			fire_l.light_energy = 2.6
			fire_l.omni_range = 5.0
			fire_l.shadow_enabled = false
			fire_l.position = Vector3(21.1, 1.3, bz)
			g.add_child(fire_l)
			_furnace_lights.append(fire_l)
			_add_box(g, Vector3(24.5, 1.4, bz), Vector3(5.8, 2.8, 2.7), mats["metal"]).visible = false
			_add_blocker(g, Vector3(26.9, 3.9, bz), Vector3(0.7, 2.6, 0.7), Vector3.ZERO, "metal")
			continue
		var cyl := MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = 1.35; cm.bottom_radius = 1.35; cm.height = 5.6; cm.radial_segments = 18
		cm.material = mats["metal"]
		cyl.mesh = cm
		cyl.position = Vector3(24.5, 1.75, bz)
		cyl.rotation.z = PI * 0.5
		g.add_child(cyl)
		# Solid steel saddle cradles grounding each boiler to the floor (ZERO floating!)
		for cx_cr: float in [22.4, 26.6]:
			_add_box(g, Vector3(cx_cr, 0.50, bz), Vector3(0.48, 1.0, 2.35), mats["concrete"], Vector3.ZERO, false)
		_add_box(g, Vector3(24.5, 1.4, bz), Vector3(5.8, 2.8, 2.7), mats["metal"]).visible = false
		_add_box(g, Vector3(21.55, 1.35, bz), Vector3(0.16, 0.72, 0.95), firebox_m, Vector3.ZERO, false)
		_add_box(g, Vector3(26.5, 3.9, bz), Vector3(0.65, 2.6, 0.65), mats["metal"])
	_add_glb(g, "modular_pipes", Vector3(16.0, 4.2, 3.25), Vector3(0.0, PI * 0.5, 0.0), Vector3(1.4, 1.4, 1.4))
	_add_glb(g, "modular_pipes", Vector3(21.0, 4.2, 1.2), Vector3(0.0, 0.0, 0.0), Vector3(1.4, 1.4, 1.4))
	_add_glb(g, "diesel_generator_aaa", Vector3(17.5, 0.0, -3.6), Vector3(0.0, 0.4, 0.0), Vector3.ONE, Vector3(1.7, 1.5, 2.8))
	_add_glb(g, "military_crate", Vector3(16.8, 0.0, 6.8), Vector3(0.0, -0.3, 0.0), Vector3(1.2, 1.2, 1.2), Vector3(1.3, 0.95, 0.9))
	_add_glb(g, "wine_barrel", Vector3(18.5, 0.0, 7.2), Vector3.ZERO, Vector3(1.1, 1.1, 1.1), Vector3(0.8, 1.1, 0.8))

	# Warm amber industrial lighting
	for lp: Vector3 in [Vector3(14.5, 4.4, 3.25), Vector3(21.5, 4.2, -1.8), Vector3(21.5, 4.2, 5.2)]:
		var bl := OmniLight3D.new()
		bl.light_color = Color(1.0, 0.62, 0.28)
		bl.light_energy = 4.2
		bl.omni_range = 13.5
		bl.shadow_enabled = false
		bl.position = lp
		g.add_child(bl)
		surge_lights.append(bl)

	# Activatable Choke-Point Flame Jet Trap (750 PTS, right inside Boiler Wing entrance!)
	_spawn_trap(g, "BoilerFlameTrap", "flame", "BOILER FLAME JET TRAP", 750,
		Vector3(12.2, 1.25, 0.85), Vector3(14.0, 1.0, 3.25), Vector3(2.3, 2.2, 2.3), 16.0, 32.0)

	# Wall-Buy MP5A3 9MM (1000 PTS) on North Boiler Wall!
	_spawn_wall_buy(g, "WallBuy_MP5", 5, 1000, 250, Vector3(17.5, 1.45, -6.22), 0.0)

	boiler_spawn_points = [
		Vector3(28.0, 0.1, -4.5),
		Vector3(28.0, 0.1, 7.5),
		Vector3(15.5, 0.1, -4.8),
		Vector3(21.0, 0.1, 8.0),
	]


func _build_quarantine_morgue() -> void:
	# Wing 2: West Quarantine Morgue & Triage Annex (x in [-40.5, -18.5], z in [-56.5, -40.5] -> +352 m² clinical horror wing!)
	var g := Node3D.new()
	g.name = "WestQuarantineMorgue"
	morgue_group = g
	add_child(g)

	var h_m := maxf(_snow_height_at(-19.0, -48.5), maxf(_snow_height_at(-29.5, -48.5), maxf(_snow_height_at(-38.0, -54.0), _snow_height_at(-38.0, -42.0)))) + 0.34
	_add_reflection_probe(g, Vector3(-29.5, h_m + 2.2, -48.5), Vector3(23.5, 5.2, 17.5), true, 1.10)
	# Clinical tiled slab floor, plaster ceiling, and long gently-sloped East entry ramp sunk cleanly into snow (walkable by players & crawlers!)
	var floor_mat: Material = mats["tile"] if mats.has("tile") else mats["concrete"]
	var morgue_floor := _add_box(g, Vector3(-29.5, h_m - 0.12, -48.5), Vector3(22.4, 0.30, 16.4), floor_mat)
	morgue_floor.get_child(0).set_meta(&"surface_type", "concrete")
	var h_foot := _snow_height_at(-13.1, -48.5)
	var ramp_len := 5.4
	var y_west := h_m + 0.03
	var y_east := h_foot - 0.10
	var ramp_ang := -atan2(y_west - y_east, ramp_len)
	_add_box(g, Vector3(-15.8, (y_west + y_east) * 0.5 - 0.14, -48.5), Vector3(ramp_len, 0.28, 4.2), mats["concrete"], Vector3(0.0, 0.0, ramp_ang))
	_add_box(g, Vector3(-29.5, h_m + 4.35, -48.5), Vector3(22.4, 0.34, 16.4), mats["plaster_brick"])
	# Perimeter walls + dead-end west alley blocker behind x = -40.6
	_add_box(g, Vector3(-29.5, h_m + 2.15, -56.6), Vector3(22.4, 4.4, 0.4), mats["concrete"])
	# South wall carries the Bio-Lab transfer doorway x in [-31.5, -28.5], y in [floor, floor + 3.0] (BioMorgueBreachGate)
	_add_box(g, Vector3(-36.1, h_m + 2.15, -40.4), Vector3(9.2, 4.4, 0.4), mats["concrete"])
	_add_box(g, Vector3(-23.4, h_m + 2.15, -40.4), Vector3(10.2, 4.4, 0.4), mats["concrete"])
	_add_box(g, Vector3(-30.0, h_m + 3.69, -40.4), Vector3(3.0, 1.32, 0.4), mats["concrete"])
	_add_box(g, Vector3(-40.6, h_m + 2.15, -48.5), Vector3(0.4, 4.4, 16.4), mats["concrete"])
	_add_box(g, Vector3(-41.6, h_m + 2.5, -48.5), Vector3(1.8, 6.0, 16.6), mats["concrete"]).visible = false
	_add_box(g, Vector3(-18.4, h_m + 2.15, -53.45), Vector3(0.4, 4.4, 6.5), mats["concrete"])
	_add_box(g, Vector3(-18.4, h_m + 2.15, -43.55), Vector3(0.4, 4.4, 6.5), mats["concrete"])
	_add_box(g, Vector3(-18.4, h_m + 3.75, -48.5), Vector3(0.44, 1.25, 3.6), mats["concrete"])

	# Quarantine Breach Gate (1000 PTS, swings outward East cleanly away from Electric Trap switch!)
	var gate := InteractableObject.new()
	gate.name = "MorgueBreachGate"
	gate.kind = InteractableObject.Kind.BREACH_GATE
	gate.gate_id = "morgue"
	gate.gate_label = "QUARANTINE MORGUE GATE"
	gate.gate_open_yaw = -1.65
	gate.cost = 1000
	gate.collision_layer = 1 | 16
	gate.position = Vector3(-18.4, h_m, -48.5)
	gate.rotation.y = PI * 0.5
	g.add_child(gate)
	var gcol := CollisionShape3D.new()
	var gsh := BoxShape3D.new(); gsh.size = Vector3(3.4, 3.1, 0.45)
	gcol.shape = gsh; gcol.position = Vector3(0.0, 1.55, 0.0)
	gate.add_child(gcol)
	var gvis := Node3D.new(); gvis.position = Vector3(-1.7, 0.0, 0.0)
	gate.add_child(gvis)
	gate.gate_visual = gvis
	_add_box(gvis, Vector3(1.7, 1.55, 0.0), Vector3(3.3, 3.0, 0.10), mats["metal"], Vector3.ZERO, false)
	_dress_gate(gvis, 3.4, 3.0)
	interactables.append(gate)

	# PBR metal morgue exam tables, refrigerated body locker bank, medical crates & wheelchairs
	var has_table := _has_prop("prop_morgue_table")
	for tx: float in [-26.5, -31.5, -36.0]:
		var t_top := _add_box(g, Vector3(tx, h_m + 0.88, -51.5), Vector3(1.05, 0.12, 2.25), mats["metal"])
		var t_leg := _add_box(g, Vector3(tx, h_m + 0.42, -51.5), Vector3(0.42, 0.84, 0.42), mats["metal"])
		if has_table:
			t_top.visible = false
			t_leg.visible = false
			_add_glb(g, "prop_morgue_table", Vector3(tx, h_m + 0.03, -51.5), Vector3(0.0, PI * 0.5 + (tx + 31.0) * 0.012, 0.0))
	# Mortuary cold-storage drawer wall along North Wall
	var drawer_wall := _add_box(g, Vector3(-31.5, h_m + 1.4, -55.85), Vector3(12.0, 2.8, 1.0), mats["metal"])
	if _has_prop("prop_morgue_drawers"):
		drawer_wall.visible = false
		for di in range(4):
			var d_inst := _add_glb(g, "prop_morgue_drawers", Vector3(-36.0 + di * 3.0, h_m + 0.03, -55.85), Vector3.ZERO, Vector3(3.0 / 2.9, 1.18, 1.0))
			if d_inst and di != 1:
				d_inst.set_meta("close_morgue_drawer", true)
				var open_d := _find_named(d_inst, "DrawerDoorOpen")
				if open_d:
					open_d.rotation = Vector3.ZERO
	_add_glb(g, "wheelchair", Vector3(-24.2, h_m, -44.2), Vector3(0.0, 1.1, 0.0), Vector3(1.05, 1.05, 1.05))
	_add_glb(g, "medical_box", Vector3(-27.5, h_m, -43.0), Vector3(0.0, 0.3, 0.0), Vector3(1.3, 1.3, 1.3))
	_add_glb(g, "military_crate", Vector3(-34.0, h_m, -43.2), Vector3(0.0, -0.4, 0.0), Vector3(1.2, 1.2, 1.2), Vector3(1.3, 0.95, 0.9))

	# Cold clinical cyan-white fluorescent lighting (tightened indoor range <= 9.5m so lights never leak onto outdoor snow chunks!)
	for mspec in [[Vector3(-17.4, h_m + 3.2, -48.5), 11.0], [Vector3(-25.5, h_m + 3.8, -48.5), 9.5], [Vector3(-35.0, h_m + 3.8, -48.5), 9.5]]:
		var ml := OmniLight3D.new()
		ml.light_color = Color(0.62, 0.90, 1.0)
		ml.light_energy = 3.8
		ml.omni_range = float(mspec[1])
		ml.shadow_enabled = false
		ml.position = mspec[0]
		g.add_child(ml)
		_morgue_tube_lights.append(ml)

	# 3rd Mystery Box inside Quarantine Ward!
	_spawn_evidence_chest(g, "MysteryBoxMorgue", Vector3(-37.8, h_m + 0.18, -44.2), PI * 0.5)

	# Activatable Electric Fence Trap (750 PTS) spanning Quarantine entrance choke!
	_spawn_trap(g, "MorgueElectricTrap", "electric", "QUARANTINE ELECTRIC FENCE", 750,
		Vector3(-20.4, h_m + 1.25, -45.4), Vector3(-21.6, h_m + 1.0, -48.5), Vector3(2.2, 2.2, 2.6), 18.0, 34.0)

	# Wall-Buy KAR98K MAUSER (1200 PTS) on South Morgue Wall, east of the Bio-Lab transfer doorway
	_spawn_wall_buy(g, "WallBuy_Kar98k", 14, 1200, 250, Vector3(-26.9, h_m + 1.45, -40.75), PI)

	morgue_spawn_points = [
		Vector3(-38.5, h_m + 0.1, -54.0),
		Vector3(-38.5, h_m + 0.1, -42.5),
		Vector3(-26.0, h_m + 0.1, -54.2),
		Vector3(-23.0, h_m + 0.1, -42.2),
	]


# ---------------------------------------------------------------------------------------------------------------------
# Wing 4: West Bio-Containment & Surgical Research Wing (x in [-38.8, -10.32], z in [-40.6, +5.8])
#   Zone A  decontamination airlock off the Lobby west wall (x -17.5..-10.32, z -6.15..0.75, ceiling 3.8)
#   Zone B  7.4 m containment vault: four cryo vessels round a drainage island, an observation catwalk at y = 3.0 along
#           the west and north walls, reached by a ramp from the south lane and left by a ramp to the east lane
#   Zone C  sloped transfer corridor (x -32.5..-27.5) from the vault's north wall up to the Morgue's south doorway
# The interior (biolab_group) only draws through the three portals; the outer shell also draws with the courtyard.
# ---------------------------------------------------------------------------------------------------------------------

const BIOLAB_DOOR := AABB(Vector3(-10.50, -0.10, -6.05), Vector3(0.70, 3.15, 2.90))
const BIOLAB_VAULT_N := AABB(Vector3(-32.55, -0.10, -20.45), Vector3(5.10, 3.00, 0.30))
const BIOLAB_DECK_Y := 3.0
const BIOLAB_CORRIDOR_Y := 1.40
var biolab_group: Node3D
var biolab_shell_group: Node3D
var biolab_gate_open: bool = false
var biolab_morgue_gate_open: bool = false
var biolab_spawn_points: Array[Vector3] = []
var biolab_morgue_door: AABB = AABB(Vector3(-31.55, 1.0, -40.75), Vector3(3.10, 3.15, 0.70))
var _last_biolab: int = -1
var _last_biolab_shell: int = -1
var _in_biolab_last: bool = false
var _biolab_glass_mat: StandardMaterial3D = null
var _biolab_fluid_mat: StandardMaterial3D = null
var _biolab_screen_mat: StandardMaterial3D = null
var _biolab_lamp_mat: StandardMaterial3D = null


func in_biolab_wing(p: Vector3) -> bool:
	# Airlock + vault rectangle, then the transfer corridor running north to the morgue
	if p.x < -10.32 and p.x > -38.9 and p.z < 5.9 and p.z > -20.4:
		return true
	return p.x > -32.8 and p.x < -27.2 and p.z <= -20.4 and p.z > -40.45


func _build_biolab_wing() -> void:
	var g := Node3D.new()
	g.name = "BioContainmentWing"
	biolab_group = g
	add_child(g)
	var shell := Node3D.new()
	shell.name = "BioContainmentShell"
	biolab_shell_group = shell
	add_child(shell)
	var hm_top := _morgue_floor_h() + 0.03
	biolab_morgue_door = AABB(Vector3(-31.55, hm_top - 0.10, -40.75), Vector3(3.10, 3.15, 0.70))
	if not mats.has("biolab_wall"):
		# Smooth painted plaster (clinical walls) and a darker trowelled slab (floors / soffits / ramp infill)
		var bw := _make_pbr("plaster_smooth", 0.82, 0.0, Color(0.78, 0.82, 0.80), Vector3.ONE * 0.42, 0.6, true)
		bw.set_meta(&"surface", "plaster")
		mats["biolab_wall"] = bw
		var bs := _make_pbr("plaster_smooth", 0.92, 0.0, Color(0.46, 0.47, 0.46), Vector3.ONE * 0.55, 0.9, true)
		bs.set_meta(&"surface", "stone")
		mats["biolab_slab"] = bs
	var wall: Material = mats["biolab_wall"]
	var slab: Material = mats["biolab_slab"]
	var brickw: Material = mats["plaster_brick"]
	var tile: Material = mats["tile"]
	var metal: Material = mats["metal"]
	var steel := _trim_mat("steel")
	var galv := _trim_mat("galvanized")
	var iron := _trim_mat("iron_dark")
	var tile_green := _trim_mat("tile_green")
	var rail_mat := (mats["metal"] as StandardMaterial3D).duplicate() as StandardMaterial3D
	rail_mat.albedo_color = Color(0.80, 0.62, 0.14)
	rail_mat.metallic = 0.35
	rail_mat.roughness = 0.52
	rail_mat.set_meta(&"surface", "metal")
	var accent := _light_spill_ok()
	var puff: Texture2D = (load("res://assets/textures/smoke_puff.png") as Texture2D) if ResourceLoader.exists("res://assets/textures/smoke_puff.png") else null
	var hz_mat := StandardMaterial3D.new()
	hz_mat.albedo_texture = _tex_hazard()
	hz_mat.roughness = 0.82
	hz_mat.uv1_scale = Vector3(3.0, 1.0, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4410

	# ================= Zone A: decontamination airlock =================
	_add_box(g, Vector3(-13.85, -0.15, -2.7), Vector3(7.3, 0.3, 7.5), tile)
	_add_box(shell, Vector3(-14.06, 2.0, -6.3), Vector3(7.48, 4.2, 0.3), wall)
	_add_box(shell, Vector3(-14.06, 2.0, 0.9), Vector3(7.48, 4.2, 0.3), wall)
	_add_box(shell, Vector3(-14.06, 3.95, -2.7), Vector3(7.48, 0.3, 7.5), wall)
	for wz: float in [-6.135, 0.735]:
		_trim(g, Vector3(-13.91, 0.65, wz), Vector3(7.18, 1.3, 0.03), tile_green)
		_trim(g, Vector3(-13.91, 1.33, wz + (0.012 if wz < 0.0 else -0.012)), Vector3(7.18, 0.06, 0.035), steel)
	# Steel casings on both faces of the Lobby doorway (the lobby face draws with the lobby), threshold plate, hazard band
	for face_x: float in [-9.94, -10.36]:
		var fg: Node3D = lobby_group if (face_x > -10.15 and lobby_group != null) else g
		for jz: float in [-6.05, -3.15]:
			_trim(fg, Vector3(face_x, 1.5, jz), Vector3(0.07, 3.0, 0.12), iron)
		_trim(fg, Vector3(face_x, 3.05, -4.6), Vector3(0.07, 0.12, 3.02), iron)
	_add_box(g, Vector3(-10.15, 0.012, -4.6), Vector3(0.42, 0.024, 2.8), steel, Vector3.ZERO, false)
	_floor_quad(g, Vector3(-10.62, 0.006, -4.6), Vector2(2.8, 0.22), PI * 0.5, hz_mat)
	# Decontamination gantry set in a bulkhead: the arch is the only way through (passage along X, clear 2.93 m)
	var arch := _add_glb(g, "prop_decon_arch", Vector3(-13.6, 0.0, -4.3), Vector3(0.0, PI * 0.5, 0.0))
	var beacon_mat: StandardMaterial3D = null
	if arch:
		beacon_mat = _biolab_glow_node(arch, "Beacon", Color(1.0, 0.55, 0.12), 3.4)
	for cz: float in [-5.98, -2.62]:
		_add_blocker(g, Vector3(-13.6, 1.43, cz), Vector3(0.46, 2.86, 0.36), Vector3.ZERO, "metal")
	_add_box(g, Vector3(-13.6, 1.9, -0.845), Vector3(0.3, 3.8, 3.19), wall)
	_trim(g, Vector3(-13.6, 0.65, -0.845), Vector3(0.33, 1.3, 3.19), tile_green)
	_floor_quad(g, Vector3(-12.95, 0.006, -4.3), Vector2(2.9, 0.22), PI * 0.5, hz_mat)
	_floor_quad(g, Vector3(-14.25, 0.006, -4.3), Vector2(2.9, 0.22), PI * 0.5, hz_mat)
	# Amber hazard key light (never shadowed) + a cool decon-side fluorescent tube (breakable)
	var a_key := OmniLight3D.new()
	a_key.name = "AirlockHazardLight"
	a_key.light_color = Color(1.0, 0.58, 0.20)
	a_key.light_energy = 2.4
	a_key.omni_range = 7.5
	a_key.omni_attenuation = 1.4
	a_key.shadow_enabled = false
	a_key.position = Vector3(-11.9, 3.35, -3.6)
	g.add_child(a_key)
	surge_lights.append(a_key)
	_biolab_bulkhead(g, Vector3(-11.9, 3.8, -3.6), Color(1.0, 0.55, 0.12))
	var a_cool := OmniLight3D.new()
	a_cool.light_color = Color(0.68, 0.90, 1.0)
	a_cool.light_energy = 1.9
	a_cool.omni_range = 7.0
	a_cool.shadow_enabled = false
	a_cool.position = Vector3(-15.6, 3.45, -2.7)
	g.add_child(a_cool)
	surge_lights.append(a_cool)
	_spawn_fluoro_fixture(g, Vector3(-15.6, 3.66, -2.7), a_cool, 3.8)
	if accent:
		var bl := OmniLight3D.new()
		bl.light_color = Color(1.0, 0.52, 0.10)
		bl.light_energy = 1.1
		bl.omni_range = 4.0
		bl.shadow_enabled = false
		bl.position = Vector3(-13.6, 3.55, -4.3)
		_tag_dynamic(bl)
		g.add_child(bl)
		var fl := DestructibleProp.Flicker.new()
		fl.amount = 0.55
		fl.speed = 3.2
		fl.lights.append(bl)
		if beacon_mat:
			fl.mats.append(beacon_mat)
		g.add_child(fl)
	# Security checkpoint: monitoring console, operator chair, supply crates
	var cons := _add_glb(g, "prop_control_console", Vector3(-11.95, 0.0, -1.2), Vector3.ZERO)
	_biolab_console_dress(cons)
	if cons:
		_life_consoles.append(cons)
	_add_blocker(g, Vector3(-11.95, 0.56, -1.2), Vector3(1.72, 1.12, 0.82), Vector3.ZERO, "metal")
	_add_glb(g, "wooden_chair", Vector3(-11.75, 0.0, -0.15), Vector3(0.0, PI + 0.25, 0.0))
	_spawn_crate(g, Vector3(-10.92, 0.0, 0.32), 0.25, 1.0)
	_add_glb(g, "medical_box", Vector3(-12.6, 0.0, 0.42), Vector3(0.0, 0.4, 0.0), Vector3(1.2, 1.2, 1.2))
	_add_glb(g, "cardboard_box", Vector3(-17.0, 0.0, -5.7), Vector3(0.0, 0.3, 0.0), Vector3(1.1, 1.1, 1.1))
	_biolab_lightbox(lobby_group, Vector3(-9.915, 2.15, -7.0), PI * 0.5, "BIO-CONTAINMENT", "WEST WING  -  AIRLOCK B-2")

	# ================= Zone B: central bio-containment vault =================
	# Floor and roof in 3 x 3 slabs: with cell batching no single mesh spans every vault light (WebGL2 caps 8 per object)
	for ix in range(3):
		for iz in range(3):
			var tc := Vector3(-38.8 + 7.1 * (float(ix) + 0.5), 0.0, -20.3 + 8.7 * (float(iz) + 0.5))
			_add_box(g, tc + Vector3(0.0, -0.15, 0.0), Vector3(7.1, 0.3, 8.7), tile)
			_add_box(shell, tc + Vector3(0.0, 7.55, 0.0), Vector3(7.1, 0.3, 8.7), slab)
	_add_box(shell, Vector3(-38.65, 3.725, -7.25), Vector3(0.3, 7.65, 26.1), brickw)
	_add_box(shell, Vector3(-28.15, 3.725, 5.65), Vector3(21.3, 7.65, 0.3), brickw)
	_add_box(shell, Vector3(-35.65, 3.725, -20.15), Vector3(6.3, 7.65, 0.3), brickw)
	_add_box(shell, Vector3(-22.5, 3.725, -20.15), Vector3(10.0, 7.65, 0.3), brickw)
	_add_box(shell, Vector3(-30.0, 5.2, -20.15), Vector3(5.0, 4.7, 0.3), brickw)
	_add_box(shell, Vector3(-17.65, 3.725, -13.1), Vector3(0.3, 7.65, 14.4), brickw)
	_add_box(shell, Vector3(-17.65, 3.725, 3.15), Vector3(0.3, 7.65, 5.3), brickw)
	_add_box(shell, Vector3(-17.65, 5.375, -2.7), Vector3(0.3, 4.35, 6.4), brickw)
	_add_reflection_probe(g, Vector3(-28.15, 3.6, -7.25), Vector3(20.6, 7.3, 25.4), true, 1.0)
	# Clinical tiled wainscot with a stainless rail on every inner face (openings left clear)
	var wains: Array[Array] = [
		[Vector3(-38.485, 0.0, -7.25), Vector3(0.03, 0.0, 25.5)],
		[Vector3(-28.15, 0.0, 5.485), Vector3(20.7, 0.0, 0.03)],
		[Vector3(-35.5, 0.0, -19.985), Vector3(6.0, 0.0, 0.03)],
		[Vector3(-22.65, 0.0, -19.985), Vector3(9.7, 0.0, 0.03)],
		[Vector3(-17.815, 0.0, -12.95), Vector3(0.03, 0.0, 14.1)],
		[Vector3(-17.815, 0.0, 3.0), Vector3(0.03, 0.0, 5.0)],
	]
	for wr: Array in wains:
		var wc: Vector3 = wr[0]
		var ws: Vector3 = wr[1]
		_trim(g, Vector3(wc.x, 0.65, wc.z), Vector3(ws.x, 1.3, ws.z), tile_green)
		var off := Vector3(0.012 * signf(-28.15 - wc.x), 0.0, 0.0) if ws.x < 0.1 else Vector3(0.0, 0.0, 0.012 * signf(-7.25 - wc.z))
		_trim(g, Vector3(wc.x, 1.33, wc.z) + off, Vector3(maxf(ws.x, 0.035), 0.06, maxf(ws.z, 0.035)), steel)
	# Steel pilasters and ceiling girders
	for pz: float in [-15.0, -9.0, -3.0, 3.0]:
		_add_box(g, Vector3(-38.35, 3.7, pz), Vector3(0.30, 7.4, 0.30), metal)
		_add_box(g, Vector3(-28.15, 7.2, pz), Vector3(20.7, 0.40, 0.25), metal, Vector3.ZERO, false)
	for pz2: float in [-7.5, 3.0]:
		_add_box(g, Vector3(-17.95, 3.7, pz2), Vector3(0.30, 7.4, 0.30), metal)
	for px: float in [-35.0, -26.0, -19.0]:
		_add_box(g, Vector3(px, 3.7, -19.85), Vector3(0.30, 7.4, 0.30), metal)
	for px2: float in [-24.0, -19.0]:
		_add_box(g, Vector3(px2, 3.7, 5.35), Vector3(0.30, 7.4, 0.30), metal)
	# --- Observation catwalk (deck top y = 3.0): west deck x -38.5..-35.7, north deck z -20.0..-17.2
	var dy := BIOLAB_DECK_Y
	_add_box(g, Vector3(-37.1, dy - 0.075, -7.25), Vector3(2.8, 0.15, 25.5), galv)
	_add_box(g, Vector3(-26.75, dy - 0.075, -18.6), Vector3(17.9, 0.15, 2.8), galv)
	_add_box(g, Vector3(-35.78, dy - 0.17, -5.85), Vector3(0.16, 0.30, 22.7), iron, Vector3.ZERO, false)
	_add_box(g, Vector3(-26.75, dy - 0.17, -17.28), Vector3(17.9, 0.30, 0.16), iron, Vector3.ZERO, false)
	for k in range(1, 17):
		_trim(g, Vector3(-37.1, dy + 0.004, -20.0 + float(k) * 1.5), Vector3(2.78, 0.008, 0.03), iron)
	for k2 in range(1, 12):
		_trim(g, Vector3(-35.7 + float(k2) * 1.5, dy + 0.004, -18.6), Vector3(0.03, 0.008, 2.78), iron)
	for cp: Vector2 in [Vector2(-35.81, -17.31), Vector2(-35.81, -11.6), Vector2(-35.81, -5.9), Vector2(-35.81, -0.2),
			Vector2(-35.81, 2.75), Vector2(-25.6, -17.31), Vector2(-20.6, -17.31)]:
		_add_box(g, Vector3(cp.x, (dy - 0.15) * 0.5, cp.y), Vector3(0.22, dy - 0.15, 0.22), iron)
	for bz: float in [-15.0, -9.0, -3.0, 3.0]:
		_add_box(g, Vector3(-37.85, 2.475, bz), Vector3(1.03, 0.10, 0.10), iron, Vector3(0.0, 0.0, 0.82), false)
	# Safety railings (yellow top / mid rails, toe board, colliders) with a drop-down overlook gap on the west deck
	_biolab_rail(g, Vector3(-35.72, dy, -17.2), Vector3(-35.72, dy, -7.0), rail_mat, iron)
	_biolab_rail(g, Vector3(-35.72, dy, -5.8), Vector3(-35.72, dy, 2.9), rail_mat, iron)
	_biolab_rail(g, Vector3(-35.7, dy, -17.22), Vector3(-20.3, dy, -17.22), rail_mat, iron)
	# --- Ramps (20.6 deg, walkable by players and the navmesh): south lane -> west deck, north deck -> east lane
	var th := atan2(dy, 8.0)
	var slope_len := sqrt(64.0 + dy * dy)
	var n_sw := Vector3(sin(th), cos(th), 0.0)
	_add_box(g, Vector3(-31.7, dy * 0.5, 4.2) - n_sw * 0.075, Vector3(slope_len, 0.15, 2.6), galv, Vector3(0.0, 0.0, -th))
	_add_box(g, Vector3(-31.7, dy * 0.5, 2.94) - n_sw * 0.12, Vector3(slope_len, 0.30, 0.10), iron, Vector3(0.0, 0.0, -th), false)
	var n_ne := Vector3(0.0, cos(th), sin(th))
	_add_box(g, Vector3(-19.05, dy * 0.5, -13.2) - n_ne * 0.075, Vector3(2.5, 0.15, slope_len), galv, Vector3(th, 0.0, 0.0))
	_add_box(g, Vector3(-20.26, dy * 0.5, -13.2) - n_ne * 0.12, Vector3(0.10, 0.30, slope_len), iron, Vector3(th, 0.0, 0.0), false)
	for k3 in range(1, 18):
		var t := float(k3) / 18.0
		_trim(g, Vector3(-27.7 - 8.0 * t, dy * t + 0.010, 4.2), Vector3(0.04, 0.022, 2.5), steel, Vector3(0.0, 0.0, -th))
		_trim(g, Vector3(-19.05, dy * t + 0.010, -9.2 - 8.0 * t), Vector3(2.4, 0.022, 0.04), steel, Vector3(th, 0.0, 0.0))
	# Stepped concrete infill under both ramps (nothing can wedge itself beneath them)
	for seg: Vector3 in [Vector3(-35.7, -34.1, 2.2), Vector3(-34.1, -32.5, 1.6), Vector3(-32.5, -30.9, 1.0), Vector3(-30.9, -29.3, 0.4)]:
		_add_box(g, Vector3((seg.x + seg.y) * 0.5, seg.z * 0.5, 3.0), Vector3(absf(seg.y - seg.x), seg.z, 0.2), slab)
	for seg2: Vector3 in [Vector3(-17.2, -15.6, 2.2), Vector3(-15.6, -14.0, 1.6), Vector3(-14.0, -12.4, 1.0), Vector3(-12.4, -10.8, 0.4)]:
		_add_box(g, Vector3(-20.2, seg2.z * 0.5, (seg2.x + seg2.y) * 0.5), Vector3(0.2, seg2.z, absf(seg2.y - seg2.x)), slab)
	_add_box(g, Vector3(-35.6, 1.42, 4.2), Vector3(0.2, 2.84, 2.6), slab)
	_add_box(g, Vector3(-19.05, 1.42, -17.1), Vector3(2.5, 2.84, 0.2), slab)
	_biolab_rail(g, Vector3(-27.7, 0.0, 2.95), Vector3(-35.7, dy, 2.95), rail_mat, iron)
	_biolab_rail(g, Vector3(-20.25, 0.0, -9.2), Vector3(-20.25, dy, -17.2), rail_mat, iron)
	# --- Observation deck monitoring banks
	for cx: float in [-23.9, -22.15]:
		var oc := _add_glb(g, "prop_control_console", Vector3(cx, dy, -19.57), Vector3.ZERO)
		_biolab_console_dress(oc)
		if oc:
			_life_consoles.append(oc)
		_add_blocker(g, Vector3(cx, dy + 0.56, -19.57), Vector3(1.72, 1.12, 0.82), Vector3.ZERO, "metal")
	var wc2 := _add_glb(g, "prop_control_console", Vector3(-37.93, dy, -12.2), Vector3(0.0, PI * 0.5, 0.0))
	_biolab_console_dress(wc2)
	if wc2:
		_life_consoles.append(wc2)
	_add_blocker(g, Vector3(-37.93, dy + 0.56, -12.2), Vector3(0.82, 1.12, 1.72), Vector3.ZERO, "metal")
	_add_glb(g, "wooden_chair", Vector3(-23.0, dy, -18.45), Vector3(0.0, 2.7, 0.0))
	_add_glb(g, "binder_notebook", Vector3(-36.9, dy, -9.6), Vector3(0.0, 0.7, 0.0), Vector3(1.1, 1.1, 1.1))
	# --- Four cryo vessels round a raised drainage island; guard rails close the cluster into a kiting obstacle
	var pod_c := Vector3(-27.0, 0.0, -6.0)
	var pods: Array[Vector3] = []
	var offs: Array[Vector2] = [Vector2(-2.4, -2.4), Vector2(2.4, -2.4), Vector2(-2.4, 2.4), Vector2(2.4, 2.4)]
	for i in range(offs.size()):
		var off: Vector2 = offs[i]
		var pp := pod_c + Vector3(off.x, 0.0, off.y)
		pods.append(pp)
		var pod := _add_glb(g, "prop_bio_pod", pp, Vector3(0.0, atan2(off.x, off.y), 0.0))
		_biolab_pod_dress(pod, i == 2)
		if pod and i != 2:
			_life_pods.append(pod)
		_add_cyl_blocker(g, pp + Vector3(0.0, 1.375, 0.0), 0.66, 2.75)
		if accent and i != 2:
			var pl := OmniLight3D.new()
			pl.light_color = Color(0.30, 1.0, 0.92)
			pl.light_energy = 0.9
			pl.omni_range = 3.4
			pl.shadow_enabled = false
			pl.position = pp + Vector3(off.x, 0.0, off.y).normalized() * 0.75 + Vector3(0.0, 1.35, 0.0)
			_tag_dynamic(pl)
			g.add_child(pl)
			_biolab_pod_lights.append(pl)
	for pair: Vector2i in [Vector2i(0, 1), Vector2i(2, 3), Vector2i(0, 2), Vector2i(1, 3)]:
		var pa: Vector3 = pods[pair.x]
		var pb: Vector3 = pods[pair.y]
		var dir := (pb - pa).normalized()
		var a0 := pa + dir * 0.53
		var b0 := pb - dir * 0.53
		var along_x := absf(dir.x) > 0.5
		var rb := Basis(Vector3.FORWARD, PI * 0.5) if along_x else Basis(Vector3.RIGHT, PI * 0.5)
		for ry: float in [0.55, 1.0]:
			_cyl(g, (a0 + b0) * 0.5 + Vector3(0.0, ry, 0.0), 0.024, a0.distance_to(b0), rail_mat, rb, 10)
		_cyl(g, (a0 + b0) * 0.5 + Vector3(0.0, 0.5, 0.0), 0.022, 1.0, galv, Basis.IDENTITY, 10)
		var span := pa.distance_to(pb) - 1.32
		var bsz := Vector3(span, 1.1, 0.12) if along_x else Vector3(0.12, 1.1, span)
		_add_blocker(g, (pa + pb) * 0.5 + Vector3(0.0, 0.55, 0.0), bsz, Vector3.ZERO, "metal")
	_add_box(g, pod_c + Vector3(0.0, 0.10, 0.0), Vector3(3.0, 0.20, 3.0), tile_green)
	_add_box(g, pod_c + Vector3(0.0, 0.205, 0.0), Vector3(2.4, 0.02, 2.4), iron, Vector3.ZERO, false)
	for k4 in range(15):
		_trim(g, pod_c + Vector3(-1.05 + float(k4) * 0.15, 0.222, 0.0), Vector3(0.035, 0.018, 2.36), galv)
	_cyl(g, pod_c + Vector3(0.0, 0.62, 0.0), 0.10, 0.82, galv, Basis.IDENTITY, 16)
	_cyl(g, pod_c + Vector3(0.0, 1.05, 0.0), 0.16, 0.05, rail_mat, Basis.IDENTITY, 18)
	for jp: Vector3 in [Vector3(0.85, 0.231, 0.75), Vector3(-0.8, 0.231, 0.9), Vector3(0.7, 0.231, -0.85)]:
		_spawn_glass_bottle(g, "jar", pod_c + jp)
	for side: Vector4 in [Vector4(0.0, -3.35, 7.2, 0.0), Vector4(0.0, 3.35, 7.2, 0.0), Vector4(-3.35, 0.0, 7.2, 1.0), Vector4(3.35, 0.0, 7.2, 1.0)]:
		_floor_quad(g, pod_c + Vector3(side.x, 0.006, side.y), Vector2(side.z, 0.16), PI * 0.5 * side.w, hz_mat)
	if puff:
		_spawn_steam(g, pod_c + Vector3(0.35, 0.26, -0.3), puff)
		_spawn_steam(g, pod_c + Vector3(-0.45, 0.26, 0.4), puff)
	_add_fog_volume(g, pod_c + Vector3(0.0, 0.9, 0.0), Vector3(6.5, 1.8, 6.5), Color(0.46, 0.86, 0.82), 0.035)
	# Vessel 3's seal failed: shattered glass round its base and a drag trail toward the transfer corridor
	_scatter_glass(g, pods[2] + Vector3(-0.2, 0.0, 0.6), 1.5, 26, rng)
	_blood_trail(g, [pods[2] + Vector3(-0.9, 0.004, 0.4), Vector3(-31.6, 0.004, -6.5), Vector3(-31.2, 0.004, -12.5),
		Vector3(-30.4, 0.004, -17.0), Vector3(-30.0, 0.004, -19.6)], rng)
	# Gurneys, crates and a wheelchair along the lanes under the catwalk
	_add_glb(g, "prop_gurney", Vector3(-37.2, 0.0, -15.5), Vector3(0.0, 0.08, 0.0))
	_add_blocker(g, Vector3(-37.2, 0.45, -15.5), Vector3(1.96, 0.9, 0.75), Vector3(0.0, 0.08, 0.0), "metal")
	_add_glb(g, "prop_gurney", Vector3(-19.0, 0.0, 2.2), Vector3(0.0, PI * 0.5 + 0.12, 0.0))
	_add_blocker(g, Vector3(-19.0, 0.45, 2.2), Vector3(1.96, 0.9, 0.75), Vector3(0.0, PI * 0.5 + 0.12, 0.0), "metal")
	_add_glb(g, "military_crate", Vector3(-37.4, 0.0, -1.5), Vector3(0.0, 0.3, 0.0), Vector3(1.2, 1.2, 1.2), Vector3(1.3, 0.95, 0.9))
	_spawn_crate(g, Vector3(-37.5, 0.0, 1.0), 1.4, 1.05)
	_add_glb(g, "medical_box", Vector3(-36.9, 0.0, -8.4), Vector3(0.0, -0.5, 0.0), Vector3(1.25, 1.25, 1.25))
	_add_glb(g, "wheelchair", Vector3(-21.2, 0.0, -2.6), Vector3(0.0, 2.2, 0.0), Vector3(1.05, 1.05, 1.05))
	_add_glb(g, "trash_can", Vector3(-18.4, 0.0, -8.2), Vector3.ZERO, Vector3(1.1, 1.1, 1.1))
	# Conduit along the north wall feeding the deck consoles
	_conduit(g, Vector3(-38.3, 6.2, -19.97), Vector3(-18.0, 6.2, -19.97))
	_conduit(g, Vector3(-23.0, 6.2, -19.97), Vector3(-23.0, 4.25, -19.97))
	_jbox(g, Vector3(-23.0, 4.15, -19.95), 0.0)
	_sag_cable(g, Vector3(-23.0, 4.05, -19.9), Vector3(-22.4, 4.08, -19.7), 0.12)
	# Corridor mouth casing + signage
	for xj: float in [-32.56, -27.44]:
		_trim(g, Vector3(xj, 1.425, -19.97), Vector3(0.12, 2.85, 0.07), iron)
	_floor_quad(g, Vector3(-30.0, 0.006, -19.85), Vector2(5.0, 0.22), 0.0, hz_mat)
	_biolab_lightbox(g, Vector3(-33.9, 2.15, -19.95), 0.0, "TRANSFER CORRIDOR", "QUARANTINE MORGUE  -  LEVEL 1")
	# Lighting: cool clinical fluorescent fill, cyan containment glow, amber emergency beacons, one desktop hero spot
	for lx: float in [-22.5, -32.5]:
		var vf := OmniLight3D.new()
		vf.light_color = Color(0.64, 0.88, 1.0)
		vf.light_energy = 4.6
		vf.omni_range = 16.0
		vf.omni_attenuation = 1.0
		vf.shadow_enabled = false
		vf.position = Vector3(lx, 6.4, -7.0)
		g.add_child(vf)
		surge_lights.append(vf)
		_spawn_fluoro_fixture(g, Vector3(lx, 6.55, -7.0), vf, 7.4)
	if accent:
		# Desktop: soft teal bounce under the roof and a cool fill along each catwalk
		for fs: Array in [[Vector3(-28.0, 5.6, -7.0), Color(0.42, 0.78, 0.82), 0.9, 18.0], [Vector3(-37.0, 5.4, -4.0), Color(0.66, 0.86, 1.0), 1.4, 9.0],
				[Vector3(-27.0, 5.4, -18.6), Color(0.66, 0.86, 1.0), 1.4, 9.0]]:
			var df := OmniLight3D.new()
			df.light_color = fs[1]
			df.light_energy = float(fs[2])
			df.omni_range = float(fs[3])
			df.shadow_enabled = false
			df.position = fs[0]
			_tag_dynamic(df)
			g.add_child(df)
	var cyan := OmniLight3D.new()
	cyan.name = "ContainmentGlow"
	cyan.light_color = Color(0.28, 0.95, 0.90)
	cyan.light_energy = 2.2
	cyan.omni_range = 8.0
	cyan.shadow_enabled = false
	cyan.position = pod_c + Vector3(0.0, 2.5, 0.0)
	g.add_child(cyan)
	for am: Array in [[Vector3(-38.4, 4.6, -16.0), PI * 0.5], [Vector3(-19.0, 4.6, -19.9), 0.0]]:
		var ap: Vector3 = am[0]
		_add_glb(g, "caged_sconce", ap, Vector3(0.0, float(am[1]), 0.0), Vector3(1.25, 1.25, 1.25))
		var al := OmniLight3D.new()
		al.light_color = Color(1.0, 0.56, 0.18)
		al.light_energy = 1.8
		al.omni_range = 7.0
		al.shadow_enabled = false
		al.position = ap + (Vector3(0.45, 0.0, 0.0) if float(am[1]) > 0.1 else Vector3(0.0, 0.0, 0.45))
		g.add_child(al)
		surge_lights.append(al)
	_add_glb(g, "caged_sconce", Vector3(-31.7, 4.55, 5.4), Vector3(0.0, PI, 0.0), Vector3(1.25, 1.25, 1.25))
	if accent:
		var sw_l := OmniLight3D.new()
		sw_l.light_color = Color(1.0, 0.58, 0.20)
		sw_l.light_energy = 1.8
		sw_l.omni_range = 7.5
		sw_l.shadow_enabled = false
		sw_l.position = Vector3(-31.7, 4.55, 4.95)
		_tag_dynamic(sw_l)
		g.add_child(sw_l)
	if not OS.has_feature("web"):
		var hero := SpotLight3D.new()
		hero.name = "VaultHeroSpot"
		hero.light_color = Color(0.80, 0.92, 1.0)
		hero.light_energy = 7.5
		hero.spot_range = 24.0
		hero.spot_angle = 38.0
		hero.shadow_enabled = not _is_compat_renderer()
		hero.light_bake_mode = Light3D.BAKE_STATIC
		g.add_child(hero)
		hero.look_at_from_position(Vector3(-19.2, 6.6, -18.8), pod_c + Vector3(0.0, 0.4, 0.0))

	# ================= Zone C: north transfer corridor (vault floor y 0 -> y 1.40 -> morgue floor) =================
	_add_box(shell, Vector3(-32.65, 2.35, -30.25), Vector3(0.3, 5.7, 19.9), wall)
	_add_box(shell, Vector3(-27.35, 2.35, -30.25), Vector3(0.3, 5.7, 19.9), wall)
	_add_box(shell, Vector3(-30.0, 5.05, -30.25), Vector3(5.6, 0.3, 19.9), slab)
	# Exterior copings along the corridor and vault roof edges (courtyard skyline)
	for cop: Array in [[Vector3(-32.65, 5.26, -30.25), Vector3(0.46, 0.12, 19.9)], [Vector3(-27.35, 5.26, -30.25), Vector3(0.46, 0.12, 19.9)],
			[Vector3(-28.15, 7.76, -20.15), Vector3(21.3, 0.12, 0.46)], [Vector3(-38.65, 7.76, -7.25), Vector3(0.46, 0.12, 26.1)]]:
		_add_box(shell, cop[0], cop[1], iron, Vector3.ZERO, false)
	var cy := BIOLAB_CORRIDOR_Y
	var t1 := atan2(cy, 7.0)
	var n1 := Vector3(0.0, cos(t1), sin(t1))
	_add_box(g, Vector3(-30.0, cy * 0.5, -23.8) - n1 * 0.15, Vector3(5.0, 0.3, sqrt(49.0 + cy * cy)), slab, Vector3(t1, 0.0, 0.0))
	_add_box(g, Vector3(-30.0, cy - 0.15, -33.05), Vector3(5.0, 0.3, 11.5), slab)
	var drop := cy - hm_top
	var t2 := atan2(drop, 1.8)
	var n2 := Vector3(0.0, cos(t2), -sin(t2))
	_add_box(g, Vector3(-30.0, (cy + hm_top) * 0.5, -39.7) - n2 * 0.15, Vector3(5.0, 0.3, sqrt(3.24 + drop * drop)), slab, Vector3(-t2, 0.0, 0.0))
	_trim(g, Vector3(-30.0, cy + 0.006, -33.05), Vector3(0.32, 0.012, 11.3), iron)
	for wx: float in [-32.485, -27.515]:
		_trim(g, Vector3(wx, cy + 0.12, -33.05), Vector3(0.03, 0.24, 11.5), tile_green)
	# Overhead service pipes, hangers, caged sconces, a steam leak and the puddle it feeds
	for pr: Vector3 in [Vector3(-32.18, 4.45, 0.12), Vector3(-31.92, 4.62, 0.075), Vector3(-27.78, 4.5, 0.09)]:
		_cyl(g, Vector3(pr.x, pr.y, -30.25), pr.z, 19.8, galv, Basis(Vector3.RIGHT, PI * 0.5), 14)
		for hz: float in [-22.5, -27.5, -32.5, -37.5]:
			_cyl(g, Vector3(pr.x, (pr.y + 4.9) * 0.5, hz), 0.008, 4.9 - pr.y, iron, Basis.IDENTITY, 6)
			_cyl(g, Vector3(pr.x, pr.y, hz), pr.z + 0.018, 0.06, iron, Basis(Vector3.RIGHT, PI * 0.5), 14)
	# Modular pipe sections laid end to end under the ceiling (instanced into one batch per corridor)
	for k5 in range(20):
		_add_glb(g, "modular_pipes", Vector3(-28.35, 4.74, -40.2 + float(k5) * 0.995), Vector3(PI * 0.5, 0.0, 0.0))
		_add_glb(g, "modular_pipes", Vector3(-31.45, 4.30, -40.2 + float(k5) * 0.995), Vector3(PI * 0.5, 0.0, 0.0))
	for sc: Array in [[Vector3(-32.4, 3.45, -25.5), PI * 0.5], [Vector3(-27.6, 3.85, -34.5), -PI * 0.5]]:
		var sp: Vector3 = sc[0]
		_add_glb(g, "caged_sconce", sp, Vector3(0.0, float(sc[1]), 0.0), Vector3(1.25, 1.25, 1.25))
		var cl := OmniLight3D.new()
		cl.light_color = Color(1.0, 0.62, 0.26)
		cl.light_energy = 2.4
		cl.omni_range = 7.5
		cl.shadow_enabled = false
		cl.position = sp + Vector3(0.45 if float(sc[1]) > 0.0 else -0.45, 0.0, 0.0)
		g.add_child(cl)
		surge_lights.append(cl)
	var c_cool := OmniLight3D.new()
	c_cool.light_color = Color(0.64, 0.88, 1.0)
	c_cool.light_energy = 2.6
	c_cool.omni_range = 8.5
	c_cool.shadow_enabled = false
	c_cool.position = Vector3(-30.0, 4.45, -30.5)
	g.add_child(c_cool)
	surge_lights.append(c_cool)
	_spawn_fluoro_fixture(g, Vector3(-30.0, 4.66, -30.5), c_cool, 4.9)
	if puff:
		_spawn_steam(g, Vector3(-32.0, 4.2, -36.6), puff)
	var bmats := _get_blood_mats()
	if not bmats.is_empty():
		var pud := bmats[0].duplicate() as StandardMaterial3D
		pud.albedo_color = Color(0.07, 0.08, 0.08, 0.78)
		pud.roughness = 0.04
		pud.metallic_specular = 0.9
		_floor_quad(g, Vector3(-31.2, cy + 0.008, -36.4), Vector2(1.5, 1.1), 0.4, pud)
	# Steel casings on both faces of the morgue transfer doorway + hazard band
	for face_z: float in [-40.17, -40.63]:
		var mg: Node3D = g if face_z > -40.4 else (morgue_group if morgue_group != null else g)
		for jx: float in [-31.55, -28.45]:
			_trim(mg, Vector3(jx, hm_top + 1.5, face_z), Vector3(0.12, 3.0, 0.07), iron)
		_trim(mg, Vector3(-30.0, hm_top + 3.05, face_z), Vector3(3.22, 0.12, 0.07), iron)
	if morgue_group:
		_floor_quad(morgue_group, Vector3(-30.0, hm_top + 0.006, -40.78), Vector2(3.0, 0.22), 0.0, hz_mat)
		_biolab_lightbox(morgue_group, Vector3(-36.9, hm_top + 2.6, -40.65), PI, "BIO-LAB TRANSFER", "CONTAINMENT WING  -  WEST")

	biolab_spawn_points = [
		Vector3(-16.3, 0.1, -3.0),
		Vector3(-36.8, 0.1, -12.0),
		Vector3(-19.4, 0.1, 4.2),
		Vector3(-33.4, 0.1, 0.8),
		Vector3(-22.4, 0.1, -15.2),
		Vector3(-37.1, dy + 0.1, -16.0),
		Vector3(-30.0, dy + 0.1, -18.6),
		Vector3(-30.0, cy + 0.1, -33.5),
	]


func _build_biolab_interactables() -> void:
	if biolab_group == null:
		return
	var hm_top := _morgue_floor_h() + 0.03
	_spawn_biolab_gate(lobby_group, "BioLabBreachGate", "biolab", "BIO-CONTAINMENT GATE", 1250,
		Vector3(-10.25, 0.0, -4.6), PI * 0.5, 2.8, 2.95, true, -1.57)
	_spawn_biolab_gate(morgue_group, "BioMorgueBreachGate", "biolab_morgue", "MORGUE TRANSFER GATE", 1000,
		Vector3(-30.0, hm_top, -40.4), 0.0, 3.0, 2.95, false, 1.57)
	# Bio-Vault shock grid across the south lane (pylons on Z, so anything crossing the lane along X is caught)
	_spawn_trap(biolab_group, "BioVaultShockTrap", "electric", "BIO-VAULT SHOCK GRID", 1000,
		Vector3(-23.4, 1.25, 1.7), Vector3(-27.0, 1.0, 0.1), Vector3(2.2, 2.2, 2.6), 18.0, 34.0)
	# Wall-Buy FAMAS F1 5.56 (1600 PTS) on the vault's south wall
	_spawn_wall_buy(biolab_group, "WallBuy_FAMAS", 12, 1600, 300, Vector3(-21.6, 1.45, 5.36), PI)
	# Decon-side field supply crate (250 PTS)
	_spawn_ammo_crate(biolab_group, "BioLabSupplyCrate", Vector3(-16.75, 0.0, 0.12), 0.35)


func _spawn_biolab_gate(parent: Node3D, node_name: String, gid: String, label: String, price: int, pos: Vector3, yaw: float,
		width: float, height: float, hinge_on_plus_x: bool, open_yaw: float) -> InteractableObject:
	# Same breach-gate contract as the boiler / morgue gates; the leaf hangs on the jamb it folds back against
	var gate := InteractableObject.new()
	gate.name = node_name
	gate.kind = InteractableObject.Kind.BREACH_GATE
	gate.gate_id = gid
	gate.gate_label = label
	gate.gate_open_yaw = open_yaw
	gate.cost = price
	gate.collision_layer = 1 | 16
	gate.position = pos
	gate.rotation.y = yaw
	(parent if parent != null else self).add_child(gate)
	var gcol := CollisionShape3D.new()
	var gsh := BoxShape3D.new()
	gsh.size = Vector3(width + 0.05, height + 0.05, 0.45)
	gcol.shape = gsh
	gcol.position = Vector3(0.0, (height + 0.05) * 0.5, 0.0)
	gate.add_child(gcol)
	var gvis := Node3D.new()
	gvis.position = Vector3(width * 0.5 if hinge_on_plus_x else -width * 0.5, 0.0, 0.0)
	gate.add_child(gvis)
	gate.gate_visual = gvis
	var leaf := Node3D.new()
	if hinge_on_plus_x:
		leaf.rotation.y = PI
	gvis.add_child(leaf)
	_add_box(leaf, Vector3(width * 0.5, height * 0.5, 0.0), Vector3(width - 0.05, height, 0.10), mats["metal"], Vector3.ZERO, false)
	_dress_gate(leaf, width, height)
	interactables.append(gate)
	return gate


func _spawn_ammo_crate(parent_grp: Node3D, node_name: String, pos: Vector3, yaw: float) -> InteractableObject:
	var ac := InteractableObject.new()
	ac.name = node_name
	ac.kind = InteractableObject.Kind.AMMO_CRATE
	ac.cost = 250
	ac.collision_layer = 16 | 1
	ac.position = pos
	ac.rotation.y = yaw
	(parent_grp if parent_grp != null else self).add_child(ac)
	var acol := CollisionShape3D.new()
	var ash := BoxShape3D.new()
	ash.size = Vector3(0.95, 0.72, 0.58)
	acol.shape = ash
	acol.position = Vector3(0.0, 0.36, 0.0)
	ac.add_child(acol)
	if _has_prop("military_crate") and _has_prop("ammo_box"):
		_add_glb(ac, "military_crate", Vector3.ZERO, Vector3.ZERO, Vector3(0.95, 0.95, 0.95))
		_add_glb(ac, "ammo_box", Vector3(-0.16, 0.74, 0.02), Vector3(0.0, 0.5, 0.0), Vector3(1.15, 1.15, 1.15))
		_add_glb(ac, "ammo_box", Vector3(0.24, 0.74, -0.04), Vector3(0.0, -0.3, 0.0), Vector3(1.15, 1.15, 1.15))
	var ac_light := OmniLight3D.new()
	ac_light.light_color = Color(0.88, 0.94, 0.52)
	ac_light.light_energy = 0.65
	ac_light.omni_range = 2.8
	ac_light.shadow_enabled = false
	ac_light.light_cull_mask = 0xFFFFD
	ac_light.light_volumetric_fog_energy = 0.0
	ac_light.position = Vector3(0.0, 0.82, 0.0)
	ac.add_child(ac_light)
	interactables.append(ac)
	return ac


func _add_cyl_blocker(parent: Node3D, pos: Vector3, r: float, h: float) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.set_meta(&"surface", "metal")
	sb.set_meta(&"surface_type", "metal")
	sb.position = pos
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = r
	cyl.height = h
	cs.shape = cyl
	sb.add_child(cs)
	parent.add_child(sb)
	return sb


func _biolab_rail(parent: Node3D, a: Vector3, b: Vector3, rail_mat: Material, post_mat: Material) -> void:
	# Safety railing from a to b (deck or ramp surface points): yellow top and mid rails, toe board, posts <= 1.5 m
	# apart and a 1.1 m invisible collider wall so nobody walks or is shoved off the edge
	var d := b - a
	var L := d.length()
	if L < 0.2:
		return
	var bas := Basis.looking_at(d / L, Vector3.UP)
	var mid := (a + b) * 0.5
	for spec: Vector2 in [Vector2(1.05, 0.05), Vector2(0.55, 0.04)]:
		var r := _trim(parent, mid + Vector3(0.0, spec.x, 0.0), Vector3(spec.y, spec.y, L), rail_mat)
		r.basis = bas
	var toe := _trim(parent, mid + Vector3(0.0, 0.07, 0.0), Vector3(0.015, 0.12, L), post_mat)
	toe.basis = bas
	var n := maxi(1, int(ceil(L / 1.5)))
	for i in range(n + 1):
		var p := a.lerp(b, float(i) / float(n))
		_trim(parent, p + Vector3(0.0, 0.54, 0.0), Vector3(0.05, 1.08, 0.05), post_mat)
	_add_blocker(parent, mid + Vector3(0.0, 0.55, 0.0), Vector3(0.10, 1.10, L), bas.get_euler(), "metal")


func _biolab_glow_node(root_n: Node3D, node_name: String, col: Color, energy: float) -> StandardMaterial3D:
	# Emissive copy of a GLB part's PBR material, emission = tint x its own albedo atlas texels (lamp domes, CRT faces)
	var n := _find_named(root_n, node_name)
	if not (n is MeshInstance3D) or (n as MeshInstance3D).mesh == null:
		return null
	var mi := n as MeshInstance3D
	var src := mi.get_active_material(0) as StandardMaterial3D
	if src == null:
		return null
	var m := src.duplicate() as StandardMaterial3D
	m.emission_enabled = true
	m.emission = col
	m.emission_texture = src.albedo_texture
	m.emission_energy_multiplier = energy
	# Multiply, not Add: Add sums colour + texture and would blow every texel out to white
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mi.material_override = m
	return m


func _biolab_pod_dress(pod: Node3D, breached: bool) -> void:
	# Cryo vessel: the glass wall goes clear and the fluid column glows cyan through it (shared materials for batching)
	if pod == null:
		return
	var glass := _find_named(pod, "Glass")
	var fluid := _find_named(pod, "Fluid")
	if breached:
		if glass:
			glass.visible = false
		if fluid:
			fluid.visible = false
		return
	if glass is MeshInstance3D and (glass as MeshInstance3D).mesh != null:
		var gmi := glass as MeshInstance3D
		if _biolab_glass_mat == null:
			var src := gmi.get_active_material(0) as StandardMaterial3D
			_biolab_glass_mat = (src.duplicate() as StandardMaterial3D) if src != null else StandardMaterial3D.new()
			_biolab_glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_biolab_glass_mat.albedo_color = Color(0.86, 1.0, 0.98, 0.24)
			_biolab_glass_mat.metallic = 0.0
			_biolab_glass_mat.metallic_specular = 0.9
			_biolab_glass_mat.roughness = 0.06
			_biolab_glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			_biolab_glass_mat.render_priority = 1
			_biolab_glass_mat.set_meta(&"surface", "glass")
		gmi.material_override = _biolab_glass_mat
		gmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if fluid is MeshInstance3D and (fluid as MeshInstance3D).mesh != null:
		var fmi := fluid as MeshInstance3D
		if _biolab_fluid_mat == null:
			var fsrc := fmi.get_active_material(0) as StandardMaterial3D
			_biolab_fluid_mat = (fsrc.duplicate() as StandardMaterial3D) if fsrc != null else StandardMaterial3D.new()
			_biolab_fluid_mat.emission_enabled = true
			_biolab_fluid_mat.emission = Color(0.55, 1.0, 0.95)
			_biolab_fluid_mat.emission_texture = _biolab_fluid_mat.albedo_texture
			_biolab_fluid_mat.emission_energy_multiplier = 1.9
			_biolab_fluid_mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			_biolab_fluid_mat.roughness = 0.08
		fmi.material_override = _biolab_fluid_mat
		fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _biolab_console_dress(cons: Node3D) -> void:
	# Phosphor CRT faces and pilot lamps glow from their own atlas texels (shared materials across all consoles)
	if cons == null:
		return
	var scr := _find_named(cons, "Screen")
	if scr is MeshInstance3D and (scr as MeshInstance3D).mesh != null:
		if _biolab_screen_mat == null:
			_biolab_screen_mat = _biolab_glow_node(cons, "Screen", Color(0.75, 1.0, 0.80), 2.2)
		else:
			(scr as MeshInstance3D).material_override = _biolab_screen_mat
	var lamps := _find_named(cons, "Lamps")
	if lamps is MeshInstance3D and (lamps as MeshInstance3D).mesh != null:
		if _biolab_lamp_mat == null:
			_biolab_lamp_mat = _biolab_glow_node(cons, "Lamps", Color(1.0, 1.0, 1.0), 2.6)
		else:
			(lamps as MeshInstance3D).material_override = _biolab_lamp_mat


func _biolab_bulkhead(parent: Node3D, pos: Vector3, col: Color) -> void:
	# Ceiling bulkhead lamp: cast base, glowing hemispherical dome, wire guard
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	_cyl(root, Vector3(0.0, -0.02, 0.0), 0.15, 0.04, _trim_mat("iron_dark"), Basis.IDENTITY, 18)
	var dome := MeshInstance3D.new()
	var dm := SphereMesh.new()
	dm.radius = 0.11
	dm.height = 0.11
	dm.is_hemisphere = true
	dm.radial_segments = 18
	dm.rings = 6
	dome.mesh = dm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, 0.9)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 3.0
	m.roughness = 0.25
	dome.material_override = m
	dome.transform = Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0.0, -0.04, 0.0))
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(dome)
	_trim(root, Vector3(0.0, -0.155, 0.0), Vector3(0.24, 0.012, 0.012), _trim_mat("iron_dark"))
	_trim(root, Vector3(0.0, -0.155, 0.0), Vector3(0.012, 0.012, 0.24), _trim_mat("iron_dark"))


func _biolab_lightbox(parent: Node3D, pos: Vector3, yaw: float, title: String, sub: String) -> void:
	# Cold biohazard lightbox in the Quarantine Morgue's style
	if parent == null:
		return
	var bx := Node3D.new()
	bx.name = "BioLightbox_%s" % title.replace(" ", "_")
	bx.position = pos
	bx.rotation.y = yaw
	parent.add_child(bx)
	_trim(bx, Vector3.ZERO, Vector3(1.36, 0.46, 0.10), _trim_mat("powder_black"))
	var face := MeshInstance3D.new()
	var fq := QuadMesh.new()
	fq.size = Vector2(1.28, 0.40)
	face.mesh = fq
	var tex := _tex_biohazard()
	var fm := StandardMaterial3D.new()
	fm.albedo_texture = tex
	fm.emission_enabled = true
	fm.emission_texture = tex
	fm.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	fm.emission = Color(1.0, 1.0, 1.0)
	fm.emission_energy_multiplier = 1.1
	fm.roughness = 0.35
	face.material_override = fm
	face.position = Vector3(0.0, 0.0, 0.0505)
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bx.add_child(face)
	var ink := Color(0.02, 0.05, 0.04)
	_sign_label(bx, title, Vector3(0.16, 0.05, 0.052), 0.74, 0.0026, ink, 64)
	_sign_label(bx, sub, Vector3(0.16, -0.10, 0.052), 0.70, 0.0012, ink, 32)
	if _light_spill_ok():
		var cl := OmniLight3D.new()
		cl.light_color = Color(0.36, 1.0, 0.80)
		cl.light_energy = 0.8
		cl.omni_range = 3.0
		cl.shadow_enabled = false
		cl.position = Vector3(0.0, -0.1, 0.4)
		_tag_dynamic(cl)
		bx.add_child(cl)
		surge_lights.append(cl)


func _build_extended_logging_yard() -> void:
	# Wing 3: Extended North Logging Mill & Lumber Yard (z in [-112.0, -88.0], x in [-24.0, +24.0] -> +1,150 m²!)
	var g := sawmill_group if sawmill_group != null else self
	# Towering timber A-frame gantry over the central Sawmill Blade Chute (x = 0.0, z = -98.0)
	var hy := _snow_height_at(0.0, -98.0)
	_add_box(g, Vector3(-3.4, hy + 2.4, -98.0), Vector3(0.45, 4.8, 0.45), mats["timber"])
	_add_box(g, Vector3( 3.4, hy + 2.4, -98.0), Vector3(0.45, 4.8, 0.45), mats["timber"])
	_add_box(g, Vector3( 0.0, hy + 4.7, -98.0), Vector3(7.4, 0.50, 0.65), mats["timber"])
	# Timber conveyor rails framing the Sawmill Blade Chute
	_add_box(g, Vector3(-2.6, hy + 0.45, -98.0), Vector3(0.32, 0.90, 6.2), mats["timber"])
	_add_box(g, Vector3( 2.6, hy + 0.45, -98.0), Vector3(0.32, 0.90, 6.2), mats["timber"])

	# Stacked pine timber cover lanes across North Logging Yard
	for lspec in [
		[Vector3(-12.5, 0.0, -98.5), 0.16],
		[Vector3(12.2, 0.0, -101.0), -0.22],
		[Vector3(-4.5, 0.0, -108.5), 0.08],
		[Vector3(8.5, 0.0, -108.0), -0.14],
	]:
		var lp: Vector3 = lspec[0]
		var ly := _snow_height_at(lp.x, lp.z)
		_add_glb(g, "sawmill_log_stack", Vector3(lp.x, ly, lp.z), Vector3(0.0, float(lspec[1]), 0.0), Vector3.ONE)
		_add_box(g, Vector3(lp.x, ly + 0.9, lp.z), Vector3(6.6, 1.8, 2.5), mats["timber"], Vector3(0.0, float(lspec[1]), 0.0)).visible = false

	# North Logging Yard warm overhead work floodlights (illuminates Gantry, Sawblade & Garand Booth!)
	var mill_l := OmniLight3D.new()
	mill_l.light_color = Color(1.0, 0.78, 0.46)
	mill_l.light_energy = 9.5
	mill_l.omni_range = 28.0
	mill_l.shadow_enabled = false
	mill_l.position = Vector3(0.0, hy + 4.4, -96.5)
	g.add_child(mill_l)

	# Activatable Spinning Sawmill Blade Trap (500 PTS) right in the timber chute (exact ground height for switch & tightened kill-box!)
	var sw_y := _snow_height_at(3.8, -95.8)
	_spawn_trap(g, "SawmillBladeTrap", "sawblade", "RIP-SAW TRAP", 500,
		Vector3(3.8, sw_y + 1.25, -95.8), Vector3(0.0, hy + 1.45, -98.0), Vector3(2.65, 1.6, 0.85), 18.0, 35.0)

	# Timber foreman booth wall holding Wall-Buy M1 GARAND .30-06 (1400 PTS)!
	var by := _snow_height_at(9.0, -95.5)
	_add_box(g, Vector3(9.0, by + 1.5, -95.5), Vector3(0.32, 3.0, 3.6), mats["timber"])
	_spawn_wall_buy(g, "WallBuy_Garand", 13, 1400, 250, Vector3(8.795, by + 1.45, -95.5), -PI * 0.5)
	var booth_l := OmniLight3D.new()
	booth_l.light_color = Color(1.0, 0.80, 0.48)
	booth_l.light_energy = 4.0
	booth_l.omni_range = 12.0
	booth_l.shadow_enabled = false
	booth_l.position = Vector3(7.5, by + 2.7, -95.5)
	g.add_child(booth_l)

	# Append Extended North Logging Yard spawns to sawmill_spawn_points!
	for extra_sp: Vector3 in [
		Vector3(-18.0, _snow_height_at(-18.0, -104.0) + 0.1, -104.0),
		Vector3(18.0, _snow_height_at(18.0, -104.0) + 0.1, -104.0),
		Vector3(0.0, _snow_height_at(0.0, -111.5) + 0.1, -111.5),
		Vector3(-12.0, _snow_height_at(-12.0, -111.0) + 0.1, -111.0),
		Vector3(12.0, _snow_height_at(12.0, -111.0) + 0.1, -111.0),
	]:
		sawmill_spawn_points.append(extra_sp)


func _spawn_wall_buy(parent_grp: Node3D, node_name: String, w_idx: int, price: int, a_cost: int, pos: Vector3, rot_y: float) -> InteractableObject:
	var wb := InteractableObject.new()
	wb.name = node_name
	wb.kind = InteractableObject.Kind.WALL_BUY
	wb.weapon_index = w_idx
	wb.cost = price
	wb.ammo_cost = a_cost
	wb.weapon_label = str(PlayerBodycam.WEAPONS[w_idx]["name"])
	wb.collision_layer = 16
	wb.position = pos
	wb.rotation.y = rot_y
	(parent_grp if parent_grp != null else self).add_child(wb)

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new(); sh.size = Vector3(1.25, 0.72, 0.45)
	col.shape = sh
	wb.add_child(col)

	# Dark PBR steel mounting plaque + chalk border frame (never blows out flat white under flashlight!)
	_add_box(wb, Vector3(0.0, 0.0, -0.02), Vector3(1.24, 0.56, 0.05), mats["metal"], Vector3.ZERO, false)
	# Timber backing board seats the plaque on the wall (bridges up to 0.12 m of standoff, buried into the wall)
	var backer := _add_box(wb, Vector3(0.0, 0.0, -0.1095), Vector3(1.34, 0.66, 0.125), _trim_mat("wood_dark"), Vector3.ZERO, false)
	backer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var chalk_m := StandardMaterial3D.new()
	chalk_m.albedo_color = Color(0.86, 0.92, 1.0); chalk_m.emission_enabled = true
	chalk_m.emission = Color(0.55, 0.80, 1.0); chalk_m.emission_energy_multiplier = 0.75
	_add_box(wb, Vector3(0.0, 0.27, 0.01), Vector3(1.26, 0.025, 0.02), chalk_m, Vector3.ZERO, false)
	_add_box(wb, Vector3(0.0, -0.27, 0.01), Vector3(1.26, 0.025, 0.02), chalk_m, Vector3.ZERO, false)

	# Mount the ACTUAL photoreal 3D weapon GLB cleanly on the wall plaque (AGENTS.md Rule #1!)
	# Lobby wall-buys mount immediately; far-zone plaques mount on first visibility so locked zones don't waste VRAM!
	var glb_p := str(PlayerBodycam.WEAPONS[w_idx].get("glb", ""))
	if glb_p != "" and ResourceLoader.exists(glb_p):
		if parent_grp == null or parent_grp == lobby_group or OS.has_feature("web"):
			_mount_wall_buy_mesh(wb, glb_p, w_idx)
		else:
			wb.set_meta(&"deferred_wb_glb", glb_p)
			wb.set_meta(&"deferred_wb_widx", w_idx)
			wb.visibility_changed.connect(_on_deferred_wb_vis.bind(wb))

	var wl := OmniLight3D.new()
	wl.light_color = Color(0.68, 0.88, 1.0)
	wl.light_energy = 0.34
	wl.omni_range = 2.4
	wl.shadow_enabled = false
	wl.light_cull_mask = 0xFFFFD
	wl.light_volumetric_fog_energy = 0.0
	wl.position = Vector3(0.0, 0.0, 0.42)
	wb.add_child(wl)
	interactables.append(wb)
	return wb


func _on_deferred_wb_vis(wb: InteractableObject) -> void:
	if is_instance_valid(wb) and wb.is_visible_in_tree() and wb.has_meta(&"deferred_wb_glb"):
		var pth := str(wb.get_meta(&"deferred_wb_glb"))
		var wi := int(wb.get_meta(&"deferred_wb_widx"))
		wb.remove_meta(&"deferred_wb_glb")
		_mount_wall_buy_mesh(wb, pth, wi)


func _mount_wall_buy_mesh(wb: InteractableObject, glb_p: String, w_idx: int) -> void:
	var pk := load(glb_p) as PackedScene
	if pk == null:
		return
	var inst := pk.instantiate() as Node3D
	TextureDedup.dedup_subtree(inst)
	wb._strip_preview_arms(inst)
	if w_idx == 13:
		var gm := inst.find_child("Mag", true, false)
		if gm:
			if gm is Node3D: (gm as Node3D).visible = false
			if gm.get_parent(): gm.get_parent().remove_child(gm)
			gm.queue_free()
	var aabb := wb._compute_local_aabb(inst)
	var max_d := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
	var n_sc := clampf(0.96 / maxf(max_d, 0.15), 0.55, 1.45)
	inst.scale = Vector3.ONE * n_sc
	inst.position = -aabb.get_center() * n_sc
	var piv := Node3D.new()
	piv.position = Vector3(0.0, 0.0, 0.08)
	piv.rotation.y = PI * 0.5
	piv.add_child(inst)
	wb.add_child(piv)


func _spawn_trap(parent_grp: Node3D, node_name: String, t_type: String, t_label: String, price: int,
		switch_pos: Vector3, zone_center: Vector3, zone_he: Vector3, dur: float, cd: float) -> InteractableObject:
	var tr := InteractableObject.new()
	tr.name = node_name
	tr.kind = InteractableObject.Kind.TRAP
	tr.trap_type = t_type
	tr.trap_label = t_label
	tr.cost = price
	tr.trap_duration = dur
	tr.trap_cooldown = cd
	tr.trap_zone_center = zone_center
	tr.trap_zone_half_extents = zone_he
	tr.collision_layer = 1 | 16
	tr.position = switch_pos
	(parent_grp if parent_grp != null else self).add_child(tr)

	# Solid grounded pedestal control switch (collider unchanged: the baked navmesh fingerprints it)
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new(); sh.size = Vector3(0.46, 1.35, 0.46)
	col.shape = sh; col.position = Vector3(0.0, -0.58, 0.0)
	tr.add_child(col)
	var has_switch_glb := _has_prop("prop_trap_switch")
	if has_switch_glb:
		# Photoreal activator (tools/build_env_props.py trap_switch): cast base on the floor, NEMA disconnect facing
		# away from the kill zone toward the operator, throw lever + READY / ACTIVE pilot lamps driven by the trap
		var to_op := Vector2(switch_pos.x - zone_center.x, switch_pos.z - zone_center.z)
		var sw_yaw := atan2(to_op.x, to_op.y) if to_op.length_squared() > 0.01 else 0.0
		var sw := _add_glb(tr, "prop_trap_switch", Vector3(0.0, -1.25, 0.0), Vector3(0.0, sw_yaw, 0.0))
		if sw:
			_wire_trap_switch(tr, sw)
	else:
		_add_box(tr, Vector3(0.0, -0.625, 0.0), Vector3(0.24, 1.25, 0.24), mats["metal"], Vector3.ZERO, false)
		var sw_m := StandardMaterial3D.new()
		sw_m.albedo_color = Color(0.58, 0.14, 0.10); sw_m.metallic = 0.45; sw_m.roughness = 0.42
		_add_box(tr, Vector3(0.0, 0.08, 0.0), Vector3(0.36, 0.46, 0.26), sw_m, Vector3.ZERO, false)
	var ind_l := OmniLight3D.new()
	ind_l.light_color = Color(0.28, 0.96, 0.42)
	ind_l.light_energy = 1.2
	ind_l.omni_range = 3.2
	ind_l.shadow_enabled = false
	ind_l.light_cull_mask = 0xFFFFD
	ind_l.light_volumetric_fog_energy = 0.0
	ind_l.position = Vector3(0.0, 0.36, 0.22) if not has_switch_glb else Vector3(0.0, 0.24, 0.0)
	tr.add_child(ind_l)
	tr.glow_light = ind_l

	# Static hardware frame at zone_center (always visible so player spots traps before activating!)
	var frame_root := Node3D.new()
	frame_root.position = zone_center - switch_pos
	tr.add_child(frame_root)

	# Active trap hazard visual rig placed at zone_center (relative to switch_pos)
	var fx_root := Node3D.new()
	fx_root.position = zone_center - switch_pos
	fx_root.visible = false
	tr.add_child(fx_root)
	tr.trap_fx_node = fx_root

	if t_type == "flame":
		# Twin black-iron gas headers with 8 brass venturi nozzles seated on the boiler-room floor (frame-local y -1.0).
		# Nozzle mouths sit 0.34 m above the floor; the flame sheets start just inside them.
		var flame_base := -0.86
		if _has_prop("prop_trap_flame"):
			_add_glb(frame_root, "prop_trap_flame", Vector3(0.0, -1.0, 0.0))
			flame_base = -0.66
		else:
			for fz_o: float in [-1.25, 1.25]:
				_add_box(frame_root, Vector3(0.0, -0.93, fz_o), Vector3(zone_he.x * 1.55, 0.14, 0.16), mats["metal"], Vector3.ZERO, false)
				for fx_n: float in [-1.45, -0.50, 0.50, 1.45]:
					var noz := MeshInstance3D.new()
					var ncm := CylinderMesh.new(); ncm.top_radius = 0.055; ncm.bottom_radius = 0.075; ncm.height = 0.14; ncm.radial_segments = 10
					ncm.material = mats["metal"]; noz.mesh = ncm
					noz.position = Vector3(fx_n, -0.82, fz_o)
					noz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					frame_root.add_child(noz)
		var fire_sh := load("res://shaders/realistic_fire.gdshader") as Shader
		if fire_sh and ResourceLoader.exists("res://assets/textures/fire_noise_256.png"):
			fire_sh.set_default_texture_parameter(&"noise_tex", load("res://assets/textures/fire_noise_256.png") as Texture2D)
		if fire_sh and ResourceLoader.exists("res://assets/textures/fire_plume_sheet_64.png"):
			fire_sh.set_default_texture_parameter(&"plume_tex", load("res://assets/textures/fire_plume_sheet_64.png") as Texture2D)
		var fire_tex: Texture2D = load("res://assets/textures/fire_plume_sheet.png") as Texture2D if ResourceLoader.exists("res://assets/textures/fire_plume_sheet.png") else null
		# One jet per brass venturi, rooted in its nozzle mouth: every burner has its own height, width, depth offset,
		# plate framing, flow rhythm and ignition delay (meta "burner", animated by InteractableObject._update_trap), so
		# the two headers never read as a picket fence of identical plates with a ruled base line. A low ragged flame
		# bed along each header ties the jets together where real plumes would merge.
		var f_idx := 0
		var frng := RandomNumberGenerator.new()
		frng.seed = hash(Vector3i(roundi(zone_center.x * 10.0), roundi(zone_center.y * 10.0), roundi(zone_center.z * 10.0)))
		var heights := [1.30, 2.30, 1.72, 2.48, 1.52, 2.12, 1.38, 1.96]
		var widths := [0.74, 1.04, 0.88, 1.12, 0.80, 0.98, 0.76, 0.94]
		for fz_o: float in [-1.25, 1.25]:
			for fx_o: float in [-1.45, -0.50, 0.50, 1.45]:
				var sm := ShaderMaterial.new()
				sm.shader = fire_sh
				if fire_tex:
					sm.set_shader_parameter("fire_tex", fire_tex)
					sm.set_shader_parameter("has_fire_tex", 0.0)
				sm.set_shader_parameter("use_plume", 1.0)
				sm.set_shader_parameter("atlas_fps", 16.0 + float(f_idx % 3) * 3.0)
				sm.set_shader_parameter("plume_fps", frng.randf_range(21.0, 29.0))
				sm.set_shader_parameter("flip_x", -1.0 if frng.randf() < 0.5 else 1.0)
				sm.set_shader_parameter("flame_speed", frng.randf_range(2.9, 4.4))
				sm.set_shader_parameter("phase_seed", frng.randf_range(0.0, 40.0))
				sm.set_shader_parameter("intensity", frng.randf_range(1.22, 1.52))
				sm.set_shader_parameter("smoke_mix", frng.randf_range(0.46, 0.66))
				sm.set_shader_parameter("billboard_y", 1.0)
				sm.set_shader_parameter("root_pivot", 1.0)
				sm.set_shader_parameter("jet_mode", 0.0)
				sm.set_shader_parameter("blue_core", frng.randf_range(0.28, 0.46))
				# no card ever leans back into a flat tilted sheet, and its four edges are torn (no ruled base line)
				sm.set_shader_parameter("cam_tilt", 0.22)
				sm.set_shader_parameter("edge_erode", 1.0)
				var qm := QuadMesh.new()
				var fh: float = heights[f_idx % heights.size()] * frng.randf_range(0.80, 1.18)
				var fw: float = widths[f_idx % widths.size()] * frng.randf_range(0.78, 1.22)
				qm.size = Vector2(fw, fh)
				qm.center_offset = Vector3(0.0, fh * 0.5, 0.0) # pivot on the nozzle mouth: the flow animation scales it up from there
				qm.material = sm
				var flame_q := MeshInstance3D.new()
				flame_q.mesh = qm
				# The card's clear lower 9 % sits inside the venturi, so the ragged flame root starts at the mouth
				# staggered burners: x / depth jitter and an uneven seat height per jet, so the headers never read as a picket
				# row with a straight base
				flame_q.position = Vector3(fx_o + frng.randf_range(-0.20, 0.20), flame_base - 0.02 - fh * 0.085 + frng.randf_range(-0.07, 0.11), fz_o + frng.randf_range(-0.32, 0.32))
				flame_q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				# (phase, flow rate rad/s, ignition delay s, flow depth)
				flame_q.set_meta(&"burner", Vector4(frng.randf_range(0.0, TAU), frng.randf_range(2.4, 5.2), frng.randf_range(0.0, 0.55), frng.randf_range(0.10, 0.22)))
				fx_root.add_child(flame_q)
				f_idx += 1
			# Low roaring flame bed along the header (staggered depth, width and height: no straight row)
			for bx_o: float in [-0.98, 0.04, 0.94]:
				var bsm := ShaderMaterial.new()
				bsm.shader = fire_sh
				if fire_tex:
					bsm.set_shader_parameter("fire_tex", fire_tex)
					bsm.set_shader_parameter("has_fire_tex", 0.0)
				bsm.set_shader_parameter("use_plume", 1.0)
				bsm.set_shader_parameter("low_lick", 1.0)
				bsm.set_shader_parameter("atlas_fps", 18.0 + absf(bx_o) * 2.5)
				bsm.set_shader_parameter("plume_fps", frng.randf_range(22.0, 30.0))
				bsm.set_shader_parameter("flip_x", -1.0 if frng.randf() < 0.5 else 1.0)
				bsm.set_shader_parameter("flame_speed", frng.randf_range(2.6, 3.6))
				bsm.set_shader_parameter("phase_seed", frng.randf_range(0.0, 40.0))
				bsm.set_shader_parameter("intensity", frng.randf_range(1.14, 1.34))
				bsm.set_shader_parameter("smoke_mix", 0.45)
				bsm.set_shader_parameter("billboard_y", 1.0)
				bsm.set_shader_parameter("root_pivot", 1.0)
				bsm.set_shader_parameter("jet_mode", 0.0)
				bsm.set_shader_parameter("blue_core", 0.45)
				bsm.set_shader_parameter("cam_tilt", 0.22)
				bsm.set_shader_parameter("edge_erode", 1.0)
				var bh := frng.randf_range(0.64, 1.22)
				var bqm := QuadMesh.new()
				bqm.size = Vector2(frng.randf_range(1.02, 1.42), bh)
				bqm.center_offset = Vector3(0.0, bh * 0.5, 0.0)
				bqm.material = bsm
				var bq := MeshInstance3D.new()
				bq.mesh = bqm
				bq.position = Vector3(bx_o + frng.randf_range(-0.24, 0.24), flame_base - 0.10 - bh * 0.085 + frng.randf_range(-0.05, 0.08), fz_o + frng.randf_range(-0.26, 0.26))
				bq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				bq.set_meta(&"burner", Vector4(frng.randf_range(0.0, TAU), frng.randf_range(1.8, 3.4), frng.randf_range(0.0, 0.30), frng.randf_range(0.08, 0.16)))
				fx_root.add_child(bq)
				f_idx += 1
		# Hot air over the burner bed makes the boiler-room brickwork waver (desktop Forward+ only)
		if not _is_compat_renderer() and not OS.has_feature("web") and ResourceLoader.exists("res://shaders/heat_shimmer.gdshader"):
			var hsm := ShaderMaterial.new()
			hsm.shader = load("res://shaders/heat_shimmer.gdshader") as Shader
			hsm.render_priority = -3
			if ResourceLoader.exists("res://assets/textures/fire_noise_256.png"):
				hsm.set_shader_parameter("noise_tex", load("res://assets/textures/fire_noise_256.png") as Texture2D)
			hsm.set_shader_parameter("fade_alpha", 1.0)
			var hq := QuadMesh.new()
			hq.size = Vector2(4.6, 3.4)
			var hmi := MeshInstance3D.new()
			hmi.name = "HeatShimmer"
			hmi.mesh = hq
			hmi.material_override = hsm
			hmi.position = Vector3(0.0, flame_base + 2.6, 0.0)
			hmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			hmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			fx_root.add_child(hmi)
		# Roaring burner bed for as long as the trap is lit (looped napalm roar pitched down into a furnace rumble).
		# InteractableObject starts / stops trap_motor with the trap and no longer plays a reload click on its ticks.
		for bpath: String in ["res://assets/audio/flamethrower_napalm_roar.wav", "res://assets/audio/flamethrower_jet.wav"]:
			if ResourceLoader.exists(bpath):
				var burner := AudioStreamPlayer3D.new()
				burner.name = "BurnerBed"
				burner.stream = PlayerBodycam._make_loop_stream(load(bpath) as AudioStream)
				burner.pitch_scale = 0.74
				burner.volume_db = -3.0
				burner.max_distance = 32.0
				burner.unit_size = 6.5
				burner.position = Vector3(0.0, flame_base + 0.5, 0.0)
				frame_root.add_child(burner)
				tr.trap_motor = burner
				break
	elif t_type == "electric":
		# Twin high-voltage stand-off pylons (electrodes facing each other) + animated plasma arcs between the balls
		var arc_len := zone_he.z * 1.64
		var has_tesla := _has_prop("prop_trap_tesla")
		for ez_s: float in [-zone_he.z * 0.82, zone_he.z * 0.82]:
			if has_tesla:
				_add_glb(frame_root, "prop_trap_tesla", Vector3(0.0, -1.0, ez_s), Vector3(0.0, 0.0 if ez_s < 0.0 else PI, 0.0))
			else:
				_add_box(frame_root, Vector3(0.0, 0.05, ez_s), Vector3(0.22, 2.25, 0.22), mats["metal"], Vector3.ZERO, false)
		if has_tesla:
			arc_len = zone_he.z * 1.64 - 2.0 * TESLA_ELECTRODE_REACH
		var e_mat := StandardMaterial3D.new()
		e_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		e_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		e_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		e_mat.albedo_color = Color(0.42, 0.92, 1.0, 0.94)
		var e_halo := StandardMaterial3D.new()
		e_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		e_halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		e_halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		e_halo.albedo_color = Color(0.16, 0.62, 1.0, 0.36)
		for ey: float in [-0.42, 0.14, 0.68]:
			var arc := MeshInstance3D.new()
			var acm := CylinderMesh.new(); acm.top_radius = 0.018; acm.bottom_radius = 0.018; acm.height = arc_len; acm.radial_segments = 8
			acm.material = e_mat; arc.mesh = acm
			arc.position = Vector3(0.0, ey, 0.0); arc.rotation.x = PI * 0.5
			arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fx_root.add_child(arc)
			var halo := MeshInstance3D.new()
			var hcm := CylinderMesh.new(); hcm.top_radius = 0.055; hcm.bottom_radius = 0.055; hcm.height = arc_len; hcm.radial_segments = 8
			hcm.material = e_halo; halo.mesh = hcm
			halo.position = Vector3(0.0, ey, 0.0); halo.rotation.x = PI * 0.5
			halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fx_root.add_child(halo)
	else:
		_build_rip_saw(tr, frame_root, fx_root)

	if not OS.has_feature("web"):
		var tl := OmniLight3D.new()
		tl.light_color = Color(1.0, 0.42, 0.08) if t_type == "flame" else (Color(0.24, 0.82, 1.0) if t_type == "electric" else Color(1.0, 0.055, 0.028))
		tl.light_energy = 0.0
		tl.omni_range = 9.0
		tl.shadow_enabled = false
		tl.light_cull_mask = 0xFFFFD
		tl.light_volumetric_fog_energy = 0.0
		tl.visible = false
		fx_root.add_child(tl)
		tr.trap_light = tl

	interactables.append(tr)
	return tr


## Electrode ball centre distance from the pylon mast axis (prop_trap_tesla: Electrode_n nodes)
const TESLA_ELECTRODE_REACH := 0.428


## Hooks the activator GLB's animated parts to the trap: ThrowLever (pivot axis X) and the READY / ACTIVE
## pilot lamp domes, which get their own emissive copy of the atlas material so they can light independently.
func _wire_trap_switch(tr: InteractableObject, sw: Node3D) -> void:
	tr.trap_lever = _find_named(sw, "ThrowLever")
	tr.trap_lamp_ready_mat = _emissive_part_material(_find_named(sw, "LampReady"), Color(0.30, 1.0, 0.42))
	tr.trap_lamp_active_mat = _emissive_part_material(_find_named(sw, "LampActive"), Color(1.0, 0.10, 0.05))


## Duplicates a GLB part's PBR material with emission enabled (energy 0 = unlit) and assigns it as the part's
## override. Emission stays enabled in every state, so lighting the lamp never changes the shader.
func _emissive_part_material(n: Node3D, col: Color) -> StandardMaterial3D:
	if not (n is MeshInstance3D) or (n as MeshInstance3D).mesh == null:
		return null
	var mi := n as MeshInstance3D
	var src := mi.get_active_material(0) as BaseMaterial3D
	var m: StandardMaterial3D = null
	if src is StandardMaterial3D:
		m = (src as StandardMaterial3D).duplicate() as StandardMaterial3D
	else:
		m = StandardMaterial3D.new()
		m.albedo_color = col * 0.6
		m.roughness = 0.25
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 0.0
	m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
	mi.material_override = m
	return m


func _build_interactables() -> void:
	var gen := InteractableObject.new()
	gen.name = "AsylumGenerator"
	gen.kind = InteractableObject.Kind.GENERATOR
	gen.collision_layer = 16 | 1
	gen.position = Vector3(-3.2, 0.0, -6.2)
	add_child(gen)
	var gcol := CollisionShape3D.new()
	var gsh := BoxShape3D.new()
	gsh.size = Vector3(1.1, 0.9, 0.7)
	gcol.shape = gsh
	gcol.position = Vector3(0, 0.45, 0)
	gen.add_child(gcol)
	_add_glb(gen, "military_crate", Vector3.ZERO, Vector3.ZERO, Vector3(1.25, 1.25, 1.25))
	var gl := OmniLight3D.new()
	gl.light_color = Color(1.0, 0.25, 0.15)
	gl.light_energy = 1.3
	gl.omni_range = 4.2
	gl.position = Vector3(0, 0.92, 0.32)
	gen.add_child(gl)
	gen.glow_light = gl
	interactables.append(gen)

	var mbox_y := _snow_height_at(-6.8, -42.0) + 0.18
	_spawn_evidence_chest(courtyard_group if courtyard_group else self, "MysteryBox", Vector3(-6.8, mbox_y, -42.0), 0.45)

	var bar := InteractableObject.new()
	bar.name = "WindowBarricade"
	bar.kind = InteractableObject.Kind.BARRICADE
	bar.collision_layer = 16 | 1
	bar.position = Vector3(9.68, 0.0, 0.25)
	bar.plank_count = 2
	add_child(bar)
	var bcol := CollisionShape3D.new()
	var bsh := BoxShape3D.new()
	bsh.size = Vector3(0.4, 2.6, 2.4)
	bcol.shape = bsh
	bcol.position = Vector3(0, 1.8, 0)
	bar.add_child(bcol)
	for i in range(4):
		var pl := _add_box(bar, Vector3(-0.08, 1.95 + i * 0.42, 0.0), Vector3(0.08, 0.18, 2.45),
			mats["timber"], Vector3(0.06 * (i % 2 * 2 - 1), 0, 0), false)
		pl.visible = i < bar.plank_count
		bar.plank_nodes.append(pl)
	interactables.append(bar)

	# Journey Melee Weapon Pickups: Fire Axe (Lobby), Crowbar (Catacomb Tunnel), Machete (Courtyard Cabin), Baseball Bat (Sawmill Yard)
	_spawn_melee_pickup("FireAxePickup", "fire_axe", "FIRE AXE", Vector3(-1.95, 0.0, -3.25), Vector3(0.0, 0.55, 0.0), lobby_group)
	_spawn_melee_pickup("CrowbarPickup", "crowbar", "STEEL CROWBAR", Vector3(-1.45, 0.0, -16.5), Vector3(0.0, 0.35, 0.0), tunnel_group)
	_spawn_melee_pickup("MachetePickup", "machete", "TACTICAL MACHETE", Vector3(-2.45, 0.0, -49.6), Vector3(0.0, -0.40, 0.0), courtyard_group)
	var bat_y := _snow_height_at(4.2, -74.0)
	_spawn_melee_pickup("BatPickup", "bat", "BASEBALL BAT", Vector3(4.2, bat_y, -74.0), Vector3(0.0, 0.72, 0.0), sawmill_group)

	# Dedicated Lobby Ammo Resupply Crate (250 PTS) — reachable even under 3-firearm cap!
	var ac := InteractableObject.new()
	ac.name = "AmmoCrate"
	ac.kind = InteractableObject.Kind.AMMO_CRATE
	ac.cost = 250
	ac.collision_layer = 16 | 1
	ac.position = Vector3(3.15, 0.0, 2.55)
	ac.rotation.y = -0.35
	(lobby_group if lobby_group != null else self).add_child(ac)
	var acol := CollisionShape3D.new()
	var ash := BoxShape3D.new(); ash.size = Vector3(0.95, 0.72, 0.58)
	acol.shape = ash; acol.position = Vector3(0.0, 0.36, 0.0)
	ac.add_child(acol)
	if _has_prop("military_crate") and _has_prop("ammo_box"):
		_add_glb(ac, "military_crate", Vector3.ZERO, Vector3.ZERO, Vector3(0.95, 0.95, 0.95))
		_add_glb(ac, "ammo_box", Vector3(-0.16, 0.74, 0.02), Vector3(0.0, 0.5, 0.0), Vector3(1.15, 1.15, 1.15))
		_add_glb(ac, "ammo_box", Vector3(0.24, 0.74, -0.04), Vector3(0.0, -0.3, 0.0), Vector3(1.15, 1.15, 1.15))
	else:
		var ac_mat := StandardMaterial3D.new()
		ac_mat.albedo_color = Color(0.20, 0.24, 0.17)
		ac_mat.roughness = 0.72; ac_mat.metallic = 0.35
		_add_box(ac, Vector3(0.0, 0.28, 0.0), Vector3(0.86, 0.44, 0.46), ac_mat)
		_add_box(ac, Vector3(0.0, 0.52, 0.0), Vector3(0.90, 0.08, 0.50), mats["metal"])
	var ac_light := OmniLight3D.new()
	ac_light.light_color = Color(0.88, 0.94, 0.52)
	ac_light.light_energy = 0.65
	ac_light.omni_range = 2.8
	ac_light.shadow_enabled = false
	ac_light.light_cull_mask = 0xFFFFD
	ac_light.light_volumetric_fog_energy = 0.0
	ac_light.position = Vector3(0.0, 0.82, 0.0)
	ac.add_child(ac_light)
	interactables.append(ac)

	# Lobby & Tunnel Wall-Buy Weapons (Sawed-Off centered cleanly between -10.0 and -14.0 tunnel arch ribs!)
	_spawn_wall_buy(lobby_group, "WallBuy_M870", 2, 750, 250, Vector3(-4.2, 1.55, -7.82), 0.0)
	_spawn_wall_buy(tunnel_group, "WallBuy_SawedOff", 11, 850, 250, Vector3(2.12, 1.38, -12.0), -PI * 0.5)


func _spawn_melee_pickup(node_name: String, m_id: String, label: String, pos: Vector3, rot: Vector3, parent_grp: Node3D) -> void:
	var pk := InteractableObject.new()
	pk.name = node_name
	pk.kind = InteractableObject.Kind.MELEE_PICKUP
	pk.melee_id = m_id
	pk.weapon_label = label
	pk.collision_layer = 16
	pk.position = pos
	pk.rotation = rot
	(parent_grp if parent_grp != null else self).add_child(pk)

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.65, 1.1, 0.65)
	col.shape = sh
	col.position = Vector3(0.0, 0.55, 0.0)
	pk.add_child(col)

	var vis := Node3D.new()
	vis.position = Vector3(0.0, 0.42, 0.0)
	vis.rotation = Vector3(0.22, 0.0, 0.18)
	pk.add_child(vis)
	var m_glb_map := {
		"fire_axe": "res://assets/models/weapon_melee_axe.glb",
		"machete": "res://assets/models/weapon_melee_machete.glb",
		"bat": "res://assets/models/weapon_melee_bat.glb",
		"bat_spiked": "res://assets/models/weapon_melee_bat_spiked.glb",
		"crowbar": "res://assets/models/weapon_melee_crowbar.glb",
	}
	var m_glb: String = str(m_glb_map.get(m_id, "res://assets/models/weapon_melee_axe.glb"))
	if ResourceLoader.exists(m_glb):
		if parent_grp == null or parent_grp == lobby_group or OS.has_feature("web"):
			_mount_melee_pickup_mesh(vis, m_glb, m_id)
		else:
			pk.set_meta(&"deferred_mp_glb", m_glb)
			pk.visibility_changed.connect(_on_deferred_mp_vis.bind(pk, vis, m_id))

	var glint := OmniLight3D.new()
	glint.light_color = Color(0.95, 0.82, 0.58)
	glint.light_energy = 0.55
	glint.omni_range = 2.6
	glint.shadow_enabled = false
	glint.light_cull_mask = 0xFFFFD
	glint.light_volumetric_fog_energy = 0.0
	glint.position = Vector3(0.0, 0.65, 0.15)
	pk.add_child(glint)
	interactables.append(pk)


func _on_deferred_mp_vis(pk: InteractableObject, vis: Node3D, m_id: String) -> void:
	if is_instance_valid(pk) and is_instance_valid(vis) and pk.is_visible_in_tree() and pk.has_meta(&"deferred_mp_glb"):
		var pth := str(pk.get_meta(&"deferred_mp_glb"))
		pk.remove_meta(&"deferred_mp_glb")
		_mount_melee_pickup_mesh(vis, pth, m_id)


func _mount_melee_pickup_mesh(vis: Node3D, m_glb: String, m_id: String) -> void:
	var m_pk := load(m_glb) as PackedScene
	if m_pk == null:
		return
	var m_inst := m_pk.instantiate() as Node3D
	TextureDedup.dedup_subtree(m_inst)
	m_inst.scale = Vector3.ONE * (1.25 if m_id == "fire_axe" else 1.30)
	for mn in m_inst.find_children("*", "MeshInstance3D", true, false):
		var mi := mn as MeshInstance3D
		mi.layers = 1
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vis.add_child(m_inst)


func _build_snow_particles() -> void:
	snow_particles = GPUParticles3D.new()
	snow_particles.name = "NightSnowfall"
	var is_web := OS.has_feature("web")
	# Desktop keeps headroom for courtyard squalls: 600 flakes at a 0.75 ratio is the old 450 at rest, and AsylumLife opens
	# the ratio to 1.0 while a squall blows through. WebGL2 keeps its 180-flake budget (squalls only change the wind there).
	snow_particles.amount = 180 if is_web else 600
	if not is_web:
		snow_particles.amount_ratio = 0.75
	snow_particles.lifetime = 6.5
	snow_particles.preprocess = 0.0 if is_web else 3.0
	snow_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	snow_particles.visibility_aabb = AABB(Vector3(-32, -2, -32), Vector3(64, 18, 64))
	snow_particles.position = Vector3(0.0, 8.5, -48.0)

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(24.0, 1.5, 22.0)
	pm.direction = Vector3(0.22, -1.0, 0.12).normalized()
	pm.spread = 16.0
	pm.initial_velocity_min = 1.1
	pm.initial_velocity_max = 2.4
	pm.gravity = Vector3(0.25, -0.6, 0.0)
	pm.scale_min = 0.036
	pm.scale_max = 0.092
	pm.color = Color(0.62, 0.68, 0.78, 0.24)
	snow_particles.process_material = pm

	var qm := QuadMesh.new()
	qm.size = Vector2(0.085, 0.15)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_texture = load("res://assets/textures/snow_flake.png")
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.material = sm
	snow_particles.draw_pass_1 = qm
	add_child(snow_particles)


## GRID BLACKOUT SURGE: k = 0 (normal) .. 1 (grid down). Facility lights brown out and stutter, the ambient fill
## sinks toward an emergency red / amber pulse. No new lights; works identically on Forward+ and WebGL2.
var _blackout_base: Dictionary = {}
var _blackout_amb: Array = []
var blackout_k: float = 0.0


func set_blackout(k: float, t: float) -> void:
	k = clampf(k, 0.0, 1.0)
	if k > 0.0 and blackout_k <= 0.0:
		_blackout_base.clear()
		for l in surge_lights:
			# generator-switched lights keep following set_asylum_power (power can come back mid-surge)
			if is_instance_valid(l) and not (l in asylum_power_lights):
				_blackout_base[l.get_instance_id()] = [l, l.light_energy]
		_blackout_amb = []
		if world_env and world_env.environment:
			var env := world_env.environment
			_blackout_amb = [env.ambient_light_color, env.ambient_light_energy]
	blackout_k = k
	for id in _blackout_base.keys():
		var pair: Array = _blackout_base[id]
		var l := pair[0] as Light3D
		if not is_instance_valid(l):
			continue
		# Each fixture stutters on its own rhythm: mostly dark, with brief brown-out flares
		var ph := float(id % 97) * 0.37
		var stutter := 0.5 + 0.5 * sin(t * (7.0 + float(id % 5)) + ph)
		var flare := 1.0 if fmod(t * 1.3 + ph, 3.1) < 0.08 else 0.0
		var dim := lerpf(1.0, 0.06 + 0.10 * stutter + 0.55 * flare, k)
		l.light_energy = float(pair[1]) * dim
	if not _blackout_amb.is_empty() and world_env and world_env.environment:
		var env2 := world_env.environment
		var pulse := 0.5 + 0.5 * sin(t * 2.6)
		var alarm := Color(0.55, 0.10, 0.05).lerp(Color(0.60, 0.32, 0.06), 0.5 + 0.5 * sin(t * 0.9))
		env2.ambient_light_color = (_blackout_amb[0] as Color).lerp(alarm, k * (0.45 + 0.35 * pulse))
		env2.ambient_light_energy = float(_blackout_amb[1]) * lerpf(1.0, 0.55 + 0.35 * pulse, k)
	if k <= 0.0:
		_blackout_base.clear()
		_blackout_amb = []


func set_asylum_power(on: bool) -> void:
	for l in asylum_power_lights:
		l.light_energy = 5.5 if on else 0.0
		l.visible = on


func _add_box_occluder(parent: Node3D, pos: Vector3, size: Vector3) -> OccluderInstance3D:
	var oi := OccluderInstance3D.new()
	var bo := BoxOccluder3D.new()
	bo.size = size
	oi.occluder = bo
	oi.position = pos
	oi.bake_mask = 1
	parent.add_child(oi)
	return oi


func _build_occluders() -> void:
	if OS.has_feature("web") or _is_compat_renderer():
		return
	var occ_root := Node3D.new()
	occ_root.name = "WorldOccluders"
	add_child(occ_root)
	# Strictly inset opaque wall/shell occluders so camera-angle visibility needs ZERO room-popping!
	# Lobby west & south walls + ceiling + records return wall
	_add_box_occluder(occ_root, Vector3(-10.15, 3.5, 2.45), Vector3(0.16, 6.8, 11.1))
	_add_box_occluder(occ_root, Vector3(-10.15, 3.5, -7.05), Vector3(0.16, 6.8, 1.9))
	_add_box_occluder(occ_root, Vector3(-10.15, 5.0, -4.6), Vector3(0.16, 3.8, 2.8))
	_add_box_occluder(occ_root, Vector3(0.0, 3.5, 8.15), Vector3(20.0, 6.8, 0.16))
	_add_box_occluder(occ_root, Vector3(4.95, 3.5, 1.76), Vector3(4.1, 6.7, 0.10))
	_add_box_occluder(occ_root, Vector3(3.2, 7.15, 0.0), Vector3(13.6, 0.14, 16.0))
	# Lobby north wall flanking the tunnel archway (tightened around x in [-2.02..2.02], y in [0..3.48])
	_add_box_occluder(occ_root, Vector3(-6.12, 3.5, -8.15), Vector3(7.90, 7.0, 0.18))
	_add_box_occluder(occ_root, Vector3(6.12, 3.5, -8.15), Vector3(7.90, 7.0, 0.18))
	_add_box_occluder(occ_root, Vector3(0.0, 5.38, -8.15), Vector3(4.36, 3.44, 0.18))
	# Upper 3-story stairwell north wall, roof, and east shaft wall (prevents upper stairwell leak from courtyard)
	_add_box_occluder(occ_root, Vector3(-6.9, 9.1, -8.15), Vector3(7.2, 4.2, 0.18))
	_add_box_occluder(occ_root, Vector3(-6.9, 11.15, -2.5), Vector3(7.2, 0.16, 11.2))
	_add_box_occluder(occ_root, Vector3(-3.65, 9.1, -2.5), Vector3(0.16, 4.2, 11.2))
	# Lobby east wall flanking the tall arched windows & OPEN East Boiler Wing doorway (z in [1.95, 4.55], y in [0..3.40])!
	_add_box_occluder(occ_root, Vector3(10.15, 3.5, -6.2), Vector3(0.18, 7.0, 3.6))
	_add_box_occluder(occ_root, Vector3(10.15, 3.5, 6.38), Vector3(0.18, 7.0, 3.50))
	_add_box_occluder(occ_root, Vector3(10.15, 5.25, 3.25), Vector3(0.18, 3.50, 2.55))
	_add_box_occluder(occ_root, Vector3(10.15, 0.85, -1.6), Vector3(0.18, 1.70, 6.4))
	_add_box_occluder(occ_root, Vector3(6.94, 5.65, -2.20), Vector3(0.14, 2.70, 9.4))
	_add_box_occluder(occ_root, Vector3(6.94, 2.93, -1.36), Vector3(0.14, 2.45, 2.0))
	# Solid tunnel outer masonry shell + vault upper haunches
	_add_box_occluder(occ_root, Vector3(-2.52, 1.8, -18.0), Vector3(0.16, 3.5, 19.6))
	_add_box_occluder(occ_root, Vector3(2.52, 1.8, -18.0), Vector3(0.16, 3.5, 19.6))
	_add_box_occluder(occ_root, Vector3(0.0, 3.65, -18.0), Vector3(4.8, 0.16, 19.6))
	_add_box_occluder(occ_root, Vector3(-1.95, 3.15, -18.0), Vector3(1.1, 1.0, 19.6))
	_add_box_occluder(occ_root, Vector3(1.95, 3.15, -18.0), Vector3(1.1, 1.0, 19.6))
	# Courtyard brick retaining walls flanking the tunnel exit (leaves exit archway 100% open!)
	_add_box_occluder(occ_root, Vector3(-6.80, 3.0, -28.2), Vector3(9.0, 5.9, 0.34))
	_add_box_occluder(occ_root, Vector3(6.80, 3.0, -28.2), Vector3(9.0, 5.9, 0.34))
	_add_box_occluder(occ_root, Vector3(0.0, 4.92, -28.2), Vector3(4.6, 2.25, 0.34))
	# Cabin occluders stop at the rear doorway and raised lintel.
	_add_box_occluder(occ_root, Vector3(-3.60, 2.0, -58.45), Vector3(1.8, 3.4, 0.12))
	_add_box_occluder(occ_root, Vector3(1.96, 2.0, -58.45), Vector3(5.4, 3.4, 0.12))
	_add_box_occluder(occ_root, Vector3(-1.70, 3.42, -58.45), Vector3(1.5, 1.3, 0.12))
	_add_box_occluder(occ_root, Vector3(-4.35, 2.0, -55.65), Vector3(0.12, 3.4, 5.2))
	_add_box_occluder(occ_root, Vector3(4.60, 2.0, -55.65), Vector3(0.12, 3.4, 5.2))
	# West Quarantine Morgue solid outer walls & roof (occludes interior/back forest from courtyard!)
	var h_m_occ := _snow_height_at(-29.5, -48.5) + 0.34
	_add_box_occluder(occ_root, Vector3(-29.5, h_m_occ + 2.15, -56.6), Vector3(21.8, 4.1, 0.18))
	_add_box_occluder(occ_root, Vector3(-36.0, h_m_occ + 2.15, -40.4), Vector3(8.8, 4.1, 0.18))
	_add_box_occluder(occ_root, Vector3(-23.5, h_m_occ + 2.15, -40.4), Vector3(9.8, 4.1, 0.18))
	_add_box_occluder(occ_root, Vector3(-30.0, h_m_occ + 3.75, -40.4), Vector3(2.8, 0.9, 0.18))
	_add_box_occluder(occ_root, Vector3(-40.6, h_m_occ + 2.15, -48.5), Vector3(0.18, 4.1, 15.8))
	_add_box_occluder(occ_root, Vector3(-18.4, h_m_occ + 2.15, -53.45), Vector3(0.18, 4.1, 6.1))
	_add_box_occluder(occ_root, Vector3(-18.4, h_m_occ + 2.15, -43.55), Vector3(0.18, 4.1, 6.1))
	# Deadline Mall outer concrete shell occluders (west, east, north walls)
	if mall_group and is_instance_valid(mall_group):
		var mo := mall_group.position
		_add_box_occluder(occ_root, mo + Vector3(-27.8, 4.8, 0.0), Vector3(0.24, 9.2, 50.0))
		_add_box_occluder(occ_root, mo + Vector3(27.8, 4.8, 0.0), Vector3(0.24, 9.2, 50.0))
		_add_box_occluder(occ_root, mo + Vector3(0.0, 4.8, -25.8), Vector3(54.0, 9.2, 0.24))


func _load_voxel_gi_data(gi: VoxelGI, gi_key: String) -> void:
	var res_p := "res://assets/baked/gi_%s.res" % gi_key
	var usr_p := "user://gi_%s.res" % gi_key
	if ResourceLoader.exists(res_p):
		gi.data = load(res_p) as VoxelGIData
	elif ResourceLoader.exists(usr_p):
		gi.data = load(usr_p) as VoxelGIData


func _build_voxel_gi() -> void:
	voxel_gis.clear()
	if _is_compat_renderer():
		return
	var specs := [
		{"key": "lobby", "pos": Vector3(-1.5, 4.8, -0.5), "size": Vector3(24.0, 13.5, 20.0), "subdiv": VoxelGI.SUBDIV_128},
		{"key": "tunnel", "pos": Vector3(0.0, 2.2, -18.0), "size": Vector3(11.0, 6.5, 22.0), "subdiv": VoxelGI.SUBDIV_64},
		{"key": "cabin", "pos": Vector3(0.0, 2.6, -56.0), "size": Vector3(13.0, 7.0, 13.0), "subdiv": VoxelGI.SUBDIV_64},
	]
	for sp in specs:
		var gi := VoxelGI.new()
		var gkey := str(sp["key"])
		gi.name = "VoxelGI_" + gkey
		gi.position = sp["pos"]
		gi.size = sp["size"]
		gi.subdiv = sp["subdiv"]
		gi.set_meta("gi_key", gkey)
		add_child(gi)
		# Lazy-load tunnel & cabin VoxelGI data only on ULTRA (preset >= 2): saves ~134 MB VRAM on HIGH with 0 visual diff!
		if gkey == "lobby" or quality_preset >= 2:
			_load_voxel_gi_data(gi, gkey)
		voxel_gis.append(gi)


func bake_voxel_gis(save_to_res: bool = false) -> void:
	if lobby_group: lobby_group.visible = true
	if staircase_group: staircase_group.visible = true
	if alcove_group: alcove_group.visible = true
	if tunnel_group: tunnel_group.visible = true
	if cabin_group: cabin_group.visible = true
	for gi in voxel_gis:
		var key := str(gi.get_meta("gi_key", "lobby"))
		var target_path := ("res://assets/baked/gi_%s.res" % key) if save_to_res else ("user://gi_%s.res" % key)
		gi.bake(null, false)
		if gi.data:
			gi.data.dynamic_range = 2.0
			gi.data.energy = 1.15
			gi.data.propagation = 0.55
			gi.data.bias = 1.5
			gi.data.normal_bias = 0.8
			gi.data.interior = true
			ResourceSaver.save(gi.data, target_path, ResourceSaver.FLAG_COMPRESS)
			print("BAKED GI:", target_path, " bytes=", FileAccess.get_file_as_bytes(target_path).size() if FileAccess.file_exists(target_path) else -1)


# ---------------------------------------------------------------------------------------------------------------------
# Polish pass: authored props with graceful fallbacks, blocked dead-end stairs, perk cabinets and baked navigation
# ---------------------------------------------------------------------------------------------------------------------

const NAV_PATH := "res://assets/baked/navmesh.res"
var nav_region: NavigationRegion3D = null


func _has_prop(key: String) -> bool:
	if glbs.has(key) and glbs[key] != null:
		return true
	return not _outdoor_hydrated and _DEFERRED_OUTDOOR_GLBS.has(key) and ResourceLoader.exists("res://assets/models/%s.glb" % key)


func _add_blocker(parent: Node3D, pos: Vector3, size: Vector3, rot := Vector3.ZERO, surf := "wood") -> StaticBody3D:
	# Invisible static collider (no mesh): used where a prop's silhouette should stop players, zombies and navigation
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.set_meta(&"surface", surf)
	sb.set_meta(&"surface_type", "concrete" if surf in ["brick", "stone", "plaster"] else surf)
	sb.position = pos
	sb.rotation = rot
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	sb.add_child(cs)
	parent.add_child(sb)
	return sb


func _find_named(root_n: Node, node_name: String) -> Node3D:
	if str(root_n.name) == node_name and root_n is Node3D:
		return root_n as Node3D
	for c in root_n.get_children():
		var f := _find_named(c, node_name)
		if f:
			return f
	return null


func _build_stair_barricades(g: Node3D, flight2: Node3D) -> void:
	# Both upper flights of the stairwell run into the building shell. Seal them where they leave the first landing so
	# the playable upper level is the landing and the arch balcony, with no dead ends to get cornered in.
	var specs := [
		# [position, rotation, scale, blocker centre, blocker size]
		[Vector3(-4.81, 3.50, -1.05), Vector3(0.0, PI, 0.0), Vector3(1.0, 1.0, 1.0), Vector3(-4.81, 4.75, -0.95), Vector3(2.5, 2.5, 1.3)],
		# The return flight's pile lies a few treads up, tilted with the stair, so the top of the first flight stays clear
		[Vector3(-6.80, 4.55, -2.66), Vector3(0.60, -PI * 0.5, 0.0), Vector3(0.92, 1.05, 0.95), Vector3(-6.70, 5.40, -2.66), Vector3(1.3, 3.2, 2.3)],
	]
	for sp in specs:
		var pos: Vector3 = sp[0]
		if _has_prop("prop_stair_collapse"):
			_add_glb(g, "prop_stair_collapse", pos, sp[1], sp[2])
		else:
			# Fallback dressing from the existing scanned debris set
			var piv := Node3D.new()
			piv.position = pos
			piv.rotation = sp[1]
			g.add_child(piv)
			_add_glb(piv, "splinter_heap", Vector3(0.0, 0.0, 0.1), Vector3(0.0, 0.4, 0.0), Vector3(1.35, 1.9, 1.2))
			_add_glb(piv, "drawer_cabinet", Vector3(-0.25, 0.55, 0.0), Vector3(1.32, 0.3, 0.18), Vector3.ONE * 1.2)
			_add_glb(piv, "wooden_chair", Vector3(0.7, 0.35, 0.25), Vector3(1.9, 1.1, 0.4), Vector3.ONE * 1.05)
			_add_glb(piv, "plaster_fall", Vector3(0.1, 0.02, 0.55), Vector3(0.0, 1.3, 0.0), Vector3(0.9, 0.5, 0.8))
			_add_glb(piv, "plaster_fall", Vector3(-0.6, 0.9, -0.1), Vector3(0.7, 0.2, 0.3), Vector3(0.7, 0.4, 0.7))
			for k in range(4):
				_add_box(piv, Vector3(-0.9 + k * 0.6, 0.95 + (k % 2) * 0.5, -0.05 + (k % 3) * 0.12), Vector3(0.14, 0.05, 2.3), mats["timber"],
					Vector3(0.9 + k * 0.23, 0.35 * (k - 1.5), 1.2 + k * 0.17), false)
		_add_blocker(g, sp[3], sp[4])
	if flight2 != null:
		# The sealed flight keeps its visuals but nothing can stand on it any more
		for sb in flight2.find_children("*", "StaticBody3D", true, false):
			(sb as StaticBody3D).collision_layer = 0


func _spawn_perk(parent_grp: Node3D, node_name: String, perk: String, label: String, price: int, pos: Vector3, rot_y: float) -> InteractableObject:
	var pk := InteractableObject.new()
	pk.name = node_name
	pk.kind = InteractableObject.Kind.PERK
	pk.perk_id = perk
	pk.perk_label = label
	pk.cost = price
	pk.collision_layer = 1 | 16
	pk.position = pos
	pk.rotation.y = rot_y
	(parent_grp if parent_grp != null else self).add_child(pk)
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.0, 1.95, 0.5)
	col.shape = sh
	col.position = Vector3(0.0, 0.975, 0.0)
	pk.add_child(col)
	var lamp_parent: Node3D = pk
	if _has_prop("prop_perk_cabinet"):
		var inst := _add_glb(pk, "prop_perk_cabinet", Vector3.ZERO)
		if inst:
			_tame_perk_cabinet_enamel(inst)
		var lamp := _find_named(inst, "StatusLamp") if inst else null
		if lamp is MeshInstance3D:
			var lm := StandardMaterial3D.new()
			lm.albedo_color = Color(0.9, 0.2, 0.15)
			lm.emission_enabled = true
			lm.emission = Color(1.0, 0.22, 0.12)
			lm.emission_energy_multiplier = 1.4
			(lamp as MeshInstance3D).material_override = lm
			pk.lamp_mat = lm
			lamp_parent = lamp
		pk.drawer_node = _find_named(inst, "DispenseDrawer") if inst else null
	else:
		_add_glb(pk, "vintage_cabinet", Vector3(0.0, 0.0, -0.02), Vector3.ZERO, Vector3(0.95, 1.18, 0.9))
		_add_glb(pk, "medical_box", Vector3(0.0, 1.02, 0.02), Vector3(0.0, 0.2, 0.0), Vector3(0.8, 0.8, 0.8))
	var gl := OmniLight3D.new()
	gl.light_color = Color(1.0, 0.25, 0.15)
	gl.light_energy = 0.5 * InteractableObject.PERK_GLOW_SCALE
	gl.omni_range = 2.8
	gl.shadow_enabled = false
	gl.light_cull_mask = 0xFFFFD
	gl.light_volumetric_fog_energy = 0.0
	gl.set_meta("dynamic_light", true)
	gl.position = Vector3(0.0, 1.75, 0.55) if lamp_parent == pk else Vector3(0.0, 0.12, 0.3)
	lamp_parent.add_child(gl)
	pk.glow_light = gl
	interactables.append(pk)
	return pk


static var _perk_enamel_mats: Dictionary = {}


static func release_static_caches() -> void:
	_perk_enamel_mats.clear()
	_stair_flights.clear()

func _tame_perk_cabinet_enamel(inst: Node3D) -> void:
	# The cabinet's off-white enamel (albedo ~0.80) clips to solid white in the hot spot of the 28-energy
	# player flashlight at arm's length. Pull the paint atlas down to an aged ~0.6 enamel and give the
	# glazing atlas a touch more diffusion so the paint wear, glass door and bottles stay readable.
	for c in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.name == "StatusLamp":
			continue
		for s in range(mi.mesh.get_surface_count()):
			var src := mi.mesh.surface_get_material(s) as StandardMaterial3D
			if src == null:
				continue
			var key := src.get_instance_id()
			if not _perk_enamel_mats.has(key):
				var m := src.duplicate() as StandardMaterial3D
				if src.resource_name.ends_with("_inner"):
					# Interior shelves + wired glazing: softer dielectric glint so the beam never flares the door
					m.albedo_color = src.albedo_color * Color(0.86, 0.86, 0.86, 1.0)
					m.metallic_specular = 0.24
				else:
					m.albedo_color = src.albedo_color * Color(0.74, 0.73, 0.71, 1.0)
					m.metallic_specular = 0.30
				_perk_enamel_mats[key] = m
			mi.set_surface_override_material(s, _perk_enamel_mats[key])


func _dress_gate(gvis: Node3D, width: float, height: float) -> bool:
	# Swap a breach gate's flat panel for the modelled steel security leaf (hinge on the visual's origin)
	if not _has_prop("prop_breach_gate") or gvis == null:
		return false
	for c in gvis.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).visible = false
	_add_glb(gvis, "prop_breach_gate", Vector3.ZERO, Vector3.ZERO, Vector3(width / 2.6, height / 3.1, 1.0))
	return true


func _build_polish_dressing() -> void:
	# ---- Boiler wing: real fire-tube boilers, a medical station, cover ----
	if boiler_group:
		_spawn_perk(boiler_group, "PerkVitality", "vitality", "VITALITY SERUM", 1500, Vector3(29.9, 0.0, 1.5), -PI * 0.5)
		_spawn_crate(boiler_group, Vector3(13.4, 0.0, -4.9), 0.5, 1.2)
		_add_glb(boiler_group, "military_crate", Vector3(28.6, 0.0, 1.9), Vector3(0.0, 1.2, 0.0), Vector3(1.15, 1.15, 1.15), Vector3(1.3, 0.95, 0.9))
		_add_glb(boiler_group, "trash_can", Vector3(11.2, 0.0, 6.9), Vector3.ZERO, Vector3(1.1, 1.1, 1.1), Vector3(0.6, 0.9, 0.6))
		_add_glb(boiler_group, "caged_sconce", Vector3(20.3, 3.3, 9.3), Vector3(0.0, PI, 0.0), Vector3(1.3, 1.3, 1.3))
		_add_glb(boiler_group, "caged_sconce", Vector3(20.3, 3.3, -6.3), Vector3.ZERO, Vector3(1.3, 1.3, 1.3))
	# ---- Morgue: gurneys, a field-surgery station, cold fluorescent pools ----
	if morgue_group:
		var h_m := maxf(_snow_height_at(-19.0, -48.5), maxf(_snow_height_at(-29.5, -48.5), maxf(_snow_height_at(-38.0, -54.0), _snow_height_at(-38.0, -42.0)))) + 0.34
		_spawn_perk(morgue_group, "PerkQuickHands", "quickhands", "STIMULANT — QUICK HANDS", 1250, Vector3(-33.5, h_m + 0.03, -40.85), PI)
		if _has_prop("prop_gurney"):
			_add_glb(morgue_group, "prop_gurney", Vector3(-22.6, h_m + 0.03, -52.4), Vector3(0.0, 0.35, 0.0), Vector3.ONE, Vector3(1.9, 0.9, 0.7))
			_add_glb(morgue_group, "prop_gurney", Vector3(-34.2, h_m + 0.03, -46.3), Vector3(0.0, 1.45, 0.0), Vector3.ONE, Vector3(1.9, 0.9, 0.7))
		_add_glb(morgue_group, "medical_box", Vector3(-31.2, h_m + 0.03, -52.9), Vector3(0.0, 1.1, 0.0), Vector3(1.2, 1.2, 1.2))
		_add_glb(morgue_group, "trash_can", Vector3(-39.6, h_m + 0.03, -48.0), Vector3.ZERO, Vector3(1.1, 1.1, 1.1), Vector3(0.6, 0.9, 0.6))
		_add_glb(morgue_group, "drawer_cabinet", Vector3(-24.0, h_m + 0.03, -41.1), Vector3(0.0, PI, 0.0), Vector3(1.2, 1.2, 1.2), Vector3(1.2, 1.5, 0.6))
	# ---- Stair landing: a reason to climb, with one way up and one way down ----
	if lobby_group:
		_spawn_perk(lobby_group, "PerkAdrenal", "adrenal", "ADRENAL SHOT", 1500, Vector3(-9.72, 3.58, -2.25), PI * 0.5)


## Classified Intel Dossiers: six collectible field logs resting on real surfaces across the map. Each is an
## InteractableObject on the interaction layer ONLY (16): no layer-1 collider, so the navmesh fingerprint is untouched.
const INTEL_DOSSIERS := [
	# [id, title, sector, prop, world position (surface top), yaw]
	[1, "LOG 01 — BLACKOUT PROTOCOL", "LOBBY RECEPTION DESK", "clipboard", Vector3(2.40, 1.11, -1.52), 0.35],
	[2, "LOG 02 — FURNACE CONTAINMENT BREACH", "EAST BOILER WING", "binder_notebook", Vector3(17.85, 0.0, 7.65), 0.6],
	[3, "LOG 03 — SUBJECT ZERO: THE SURGEON", "BIO-CONTAINMENT OBSERVATION DECK", "clipboard", Vector3(-36.6, 3.0, -5.2), 1.9],
	[4, "LOG 04 — COLD STORAGE ANOMALY", "QUARANTINE MORGUE", "clipboard", Vector3(-26.3, 2.03, -51.35), -0.4],
	[5, "LOG 05 — PERIMETER COLLAPSE", "WINTER COURTYARD · TIMBER CABIN", "binder_notebook", Vector3(2.0, 1.12, -55.8), 2.6],
	[6, "LOG 06 — EXTRACTION ORDER 9-DELTA", "DEADLINE MALL ARMORY COUNTER", "clipboard", Vector3(22.4, 2.895, -206.2), -1.2],
]
var intel_dossiers: Array[InteractableObject] = []


func _build_intel_dossiers() -> void:
	intel_dossiers.clear()
	var web := OS.has_feature("web")
	var dossier_zones: Array[Node3D] = [lobby_group, boiler_group, biolab_group, morgue_group, cabin_group, mall_group]
	for spec in INTEL_DOSSIERS:
		var did := int(spec[0])
		var pos: Vector3 = spec[4]
		var key := str(spec[3])
		var it := InteractableObject.new()
		it.name = "IntelDossier%02d" % did
		it.kind = InteractableObject.Kind.INTEL_DOSSIER
		it.intel_id = did
		it.intel_title = str(spec[1])
		it.intel_sector = str(spec[2])
		it.collision_layer = 16
		it.collision_mask = 0
		var zparent: Node3D = dossier_zones[did - 1] if (did >= 1 and did <= dossier_zones.size() and is_instance_valid(dossier_zones[did - 1])) else self
		zparent.add_child(it)
		it.global_position = pos
		it.global_rotation = Vector3(0.0, float(spec[5]), 0.0)
		var vis: Node3D = null
		if glbs.has(key) and glbs[key] != null:
			vis = glbs[key].instantiate() as Node3D
			vis.scale = Vector3.ONE * 1.1
			it.add_child(vis)
			for cobj in vis.find_children("*", "CollisionObject3D", true, false):
				cobj.queue_free() # visual only: never a world collider
			for mn in vis.find_children("*", "MeshInstance3D", true, false):
				(mn as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		it.intel_visual = vis
		var ab := AABB(Vector3(-0.12, 0.0, -0.16), Vector3(0.24, 0.02, 0.32))
		if vis:
			var first := true
			for mn in vis.find_children("*", "MeshInstance3D", true, false):
				var mi := mn as MeshInstance3D
				if mi.mesh == null:
					continue
				var xf := Transform3D.IDENTITY
				var cur: Node = mi
				while cur != null and cur != it:
					if cur is Node3D:
						xf = (cur as Node3D).transform * xf
					cur = cur.get_parent()
				var mab := xf * mi.mesh.get_aabb()
				ab = mab if first else ab.merge(mab)
				first = false
		# Amber tracking LED clipped on the top corner of the file
		it.intel_led_mat = StandardMaterial3D.new()
		it.intel_led_mat.albedo_color = Color(1.0, 0.55, 0.10)
		it.intel_led_mat.emission_enabled = true
		it.intel_led_mat.emission = Color(1.0, 0.55, 0.10)
		it.intel_led_mat.emission_energy_multiplier = 3.0
		it.intel_led_mat.roughness = 0.2
		var led := MeshInstance3D.new()
		var lm := CylinderMesh.new()
		lm.top_radius = 0.0075
		lm.bottom_radius = 0.0085
		lm.height = 0.006
		lm.radial_segments = 12
		lm.rings = 1
		lm.material = it.intel_led_mat
		led.mesh = lm
		led.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		led.position = Vector3(ab.end.x - 0.03, ab.end.y + 0.003, ab.position.z + 0.035)
		it.add_child(led)
		if not web:
			var gl := OmniLight3D.new()
			gl.light_color = Color(1.0, 0.58, 0.16)
			gl.light_energy = 0.3
			gl.omni_range = 1.3
			gl.shadow_enabled = false
			gl.light_specular = 0.2
			gl.light_volumetric_fog_energy = 0.0
			gl.light_bake_mode = Light3D.BAKE_DISABLED
			gl.position = led.position + Vector3(0.0, 0.05, 0.0)
			it.add_child(gl)
			it.intel_led_light = gl
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(maxf(ab.size.x, 0.30), maxf(ab.size.y, 0.10) + 0.10, maxf(ab.size.z, 0.34))
		col.shape = sh
		col.position = ab.get_center() + Vector3(0.0, 0.05, 0.0)
		it.add_child(col)
		interactables.append(it)
		intel_dossiers.append(it)


func _nav_signature() -> int:
	# Cheap fingerprint of the static collision set, so a stale baked mesh is detected after map edits
	var count := 0
	var acc := 0.0
	for n in find_children("*", "CollisionShape3D", true, false):
		var cs := n as CollisionShape3D
		var owner_b := cs.get_parent()
		if not (owner_b is StaticBody3D) or ((owner_b as StaticBody3D).collision_layer & 1) == 0:
			continue
		if owner_b is InteractableObject and (owner_b as InteractableObject).kind == InteractableObject.Kind.BREACH_GATE:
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
	nm.agent_height = 1.75
	nm.agent_max_climb = 0.5
	nm.agent_max_slope = 48.0
	nm.region_min_size = 6.0
	nm.edge_max_error = 1.2
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	nm.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	nm.filter_baking_aabb = AABB(Vector3(-77.0, -3.0, -250.0), Vector3(154.0, 15.0, 262.0))
	# Breach gates are baked open: zombies only ever spawn in, and chase the player through, wings that are unlocked
	var gates: Array[Dictionary] = []
	for inter: InteractableObject in interactables:
		if is_instance_valid(inter) and inter.kind == InteractableObject.Kind.BREACH_GATE:
			gates.append({"n": inter, "layer": inter.collision_layer})
			inter.collision_layer = 16
	var src := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, src, self)
	NavigationServer3D.bake_from_source_geometry_data(nm, src)
	for gd in gates:
		(gd["n"] as InteractableObject).collision_layer = int(gd["layer"])
	nm.set_meta("geo_sig", _nav_signature())
	return nm


func build_navigation() -> void:
	ZombieAI.nav_enabled = false
	var nm: NavigationMesh = null
	if ResourceLoader.exists(NAV_PATH):
		nm = load(NAV_PATH) as NavigationMesh
		if nm != null and int(nm.get_meta("geo_sig", 0)) != _nav_signature():
			push_warning("Baked navigation mesh is stale for this map build; run tools/bake_nav.gd")
			nm = null
	if nm == null and not OS.has_feature("web"):
		nm = bake_navigation_mesh()
	if nm == null or nm.get_polygon_count() == 0:
		return
	nav_region = NavigationRegion3D.new()
	nav_region.name = "NavRegion"
	nav_region.navigation_mesh = nm
	add_child(nav_region)
	ZombieAI.nav_map = get_world_3d().navigation_map
	NavigationServer3D.map_set_cell_size(ZombieAI.nav_map, 0.25)
	NavigationServer3D.map_set_cell_height(ZombieAI.nav_map, 0.25)
	ZombieAI.nav_enabled = true


# ---------------------------------------------------------------------------------------------------------------------
# World-life pass: breakable clutter, swinging fixtures, seam trim, conduits, storytelling decals, wing atmosphere,
# diegetic wayfinding and the courtyard evac LZ. Nothing here collides except breakables and the radio, and every
# breakable sits against a wall or on furniture, away from doorways, stairs and spawn-to-zone routes.
# ---------------------------------------------------------------------------------------------------------------------

var _lathe_cache: Dictionary = {}
var _glass_cache: Dictionary = {}
var _trim_cache: Dictionary = {}
var _blood_mats: Array[StandardMaterial3D] = []


func _build_world_life() -> void:
	DestructibleProp._ensure_shared()
	_build_extra_breakables()
	_build_swinging_lights()
	_build_seam_trim()
	_build_conduits_and_cables()
	_build_story_decals()
	_build_wing_atmosphere()
	_build_wayfinding()
	_build_evac_lz()
	_build_asylum_life()


func _light_spill_ok() -> bool:
	# Accent spill lights stay off WebGL2 / compatibility so the 8-lights-per-object budget never drops a key room light
	return not OS.has_feature("web") and not _is_compat_renderer()


func _morgue_floor_h() -> float:
	return maxf(_snow_height_at(-19.0, -48.5), maxf(_snow_height_at(-29.5, -48.5), maxf(_snow_height_at(-38.0, -54.0), _snow_height_at(-38.0, -42.0)))) + 0.34


func _tag_dynamic(l: Light3D) -> Light3D:
	# New accent lights never enter the baked VoxelGI data
	l.set_meta("dynamic_light", true)
	l.light_bake_mode = Light3D.BAKE_DISABLED
	return l


# ---- Shared materials ------------------------------------------------------------------------------------------------

func _trim_mat(key: String) -> Material:
	if _trim_cache.has(key):
		return _trim_cache[key]
	var m: Material = null
	match key:
		"wood_dark":
			var w := (mats["wood_carved"] as StandardMaterial3D).duplicate() as StandardMaterial3D
			w.albedo_color = Color(0.40, 0.34, 0.29)
			w.uv1_triplanar = true
			w.uv1_world_triplanar = true
			w.uv1_scale = Vector3(1.4, 1.4, 1.4)
			w.set_meta(&"surface", "wood")
			m = w
		"concrete_dark":
			var c := (mats["concrete"] as ShaderMaterial).duplicate() as ShaderMaterial
			c.set_shader_parameter("tint_color", Color(0.70, 0.69, 0.66))
			c.set_meta(&"surface", "stone")
			m = c
		"steel":
			var s := (mats["metal"] as StandardMaterial3D).duplicate() as StandardMaterial3D
			s.albedo_color = Color(0.80, 0.82, 0.84)
			s.metallic = 0.92
			s.roughness = 0.30
			s.uv1_triplanar = true
			s.uv1_world_triplanar = true
			s.uv1_scale = Vector3(2.0, 2.0, 2.0)
			s.set_meta(&"surface", "metal")
			m = s
		"galvanized":
			var gz := (mats["metal"] as StandardMaterial3D).duplicate() as StandardMaterial3D
			gz.albedo_color = Color(0.66, 0.67, 0.66)
			gz.metallic = 0.85
			gz.roughness = 0.46
			gz.set_meta(&"surface", "metal")
			m = gz
		"iron_dark":
			var ir := (mats["metal"] as StandardMaterial3D).duplicate() as StandardMaterial3D
			ir.albedo_color = Color(0.20, 0.19, 0.18)
			ir.metallic = 0.8
			ir.roughness = 0.55
			ir.set_meta(&"surface", "metal")
			m = ir
		"enamel":
			var en := (mats["metal"] as StandardMaterial3D).duplicate() as StandardMaterial3D
			en.albedo_color = Color(0.86, 0.88, 0.85)
			en.metallic = 0.25
			en.roughness = 0.42
			en.set_meta(&"surface", "metal")
			m = en
		"tile_green":
			var t := (mats["tile"] as StandardMaterial3D).duplicate() as StandardMaterial3D
			t.albedo_color = Color(0.58, 0.66, 0.62)
			t.set_meta(&"surface", "tile")
			m = t
		"rubber":
			var r := StandardMaterial3D.new()
			r.albedo_color = Color(0.035, 0.034, 0.033)
			r.roughness = 0.58
			r.cull_mode = BaseMaterial3D.CULL_DISABLED
			m = r
		"charred":
			var ch := StandardMaterial3D.new()
			ch.albedo_color = Color(0.05, 0.045, 0.04)
			ch.roughness = 0.92
			ch.metallic = 0.35
			m = ch
		"powder_black":
			var pb := (mats["metal"] as StandardMaterial3D).duplicate() as StandardMaterial3D
			pb.albedo_color = Color(0.15, 0.15, 0.16)
			pb.metallic = 0.45
			pb.roughness = 0.5
			m = pb
	_trim_cache[key] = m
	return m


func _glass_material(kind: String) -> StandardMaterial3D:
	if _glass_cache.has(kind):
		return _glass_cache[kind]
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.metallic_specular = 0.9
	m.roughness = 0.05
	m.render_priority = 1
	match kind:
		"clear":
			m.albedo_color = Color(0.86, 0.93, 0.92, 0.20)
		"amber":
			m.albedo_color = Color(0.52, 0.28, 0.07, 0.62)
		"formalin":
			m.albedo_color = Color(0.74, 0.64, 0.30, 0.55)
			m.roughness = 0.12
			m.render_priority = 0
		"spirit":
			m.albedo_color = Color(0.40, 0.19, 0.05, 0.78)
			m.roughness = 0.1
			m.render_priority = 0
		"cork":
			m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			m.albedo_color = Color(0.42, 0.30, 0.19)
			m.roughness = 0.9
			m.metallic_specular = 0.3
			m.render_priority = 0
		"lid":
			m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			m.albedo_color = Color(0.32, 0.32, 0.33)
			m.metallic = 0.85
			m.roughness = 0.45
			m.render_priority = 0
	_glass_cache[kind] = m
	return m


# ---- Geometry helpers --------------------------------------------------------------------------------------------------

func _lathe_mesh(profile: PackedVector2Array, segs := 20) -> ArrayMesh:
	# Surface of revolution from an (radius, height) profile, outward normals, clockwise front faces
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var np := profile.size()
	for i in range(np - 1):
		var a := profile[i]
		var b := profile[i + 1]
		var d := b - a
		if d.length_squared() < 0.0000001:
			continue
		var n2 := Vector2(d.y, -d.x).normalized()
		for s in range(segs):
			var t0 := TAU * float(s) / float(segs)
			var t1 := TAU * float(s + 1) / float(segs)
			var c0 := Vector2(cos(t0), sin(t0))
			var c1 := Vector2(cos(t1), sin(t1))
			var p00 := Vector3(c0.x * a.x, a.y, c0.y * a.x)
			var p01 := Vector3(c1.x * a.x, a.y, c1.y * a.x)
			var p10 := Vector3(c0.x * b.x, b.y, c0.y * b.x)
			var p11 := Vector3(c1.x * b.x, b.y, c1.y * b.x)
			var n0 := Vector3(c0.x * n2.x, n2.y, c0.y * n2.x)
			var n1 := Vector3(c1.x * n2.x, n2.y, c1.y * n2.x)
			var u0 := float(s) / float(segs)
			var u1 := float(s + 1) / float(segs)
			var v0 := float(i) / float(np - 1)
			var v1 := float(i + 1) / float(np - 1)
			for vtx in [[p00, n0, Vector2(u0, v0)], [p01, n1, Vector2(u1, v0)], [p11, n1, Vector2(u1, v1)],
					[p00, n0, Vector2(u0, v0)], [p11, n1, Vector2(u1, v1)], [p10, n0, Vector2(u0, v1)]]:
				st.set_normal(vtx[1])
				st.set_uv(vtx[2])
				st.add_vertex(vtx[0])
	return st.commit()


func _tube_mesh(points: PackedVector3Array, r: float, sides := 6) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for i in range(points.size()):
		var tng: Vector3
		if i == 0:
			tng = points[1] - points[0]
		elif i == points.size() - 1:
			tng = points[i] - points[i - 1]
		else:
			tng = points[i + 1] - points[i - 1]
		tng = tng.normalized()
		var side := tng.cross(Vector3.UP)
		if side.length_squared() < 0.0001:
			side = tng.cross(Vector3.RIGHT)
		side = side.normalized()
		var up := side.cross(tng).normalized()
		var ring: Array = []
		for k in range(sides):
			var a := TAU * float(k) / float(sides)
			var nrm := (side * cos(a) + up * sin(a))
			ring.append([points[i] + nrm * r, nrm])
		rings.append(ring)
	for i in range(rings.size() - 1):
		for k in range(sides):
			var k2 := (k + 1) % sides
			var q00: Array = rings[i][k]
			var q01: Array = rings[i][k2]
			var q10: Array = rings[i + 1][k]
			var q11: Array = rings[i + 1][k2]
			for vtx in [q00, q10, q11, q00, q11, q01]:
				st.set_normal(vtx[1])
				st.add_vertex(vtx[0])
	return st.commit()


func _orient_y_to(dir: Vector3) -> Basis:
	var d := dir.normalized()
	if d.is_equal_approx(Vector3.UP):
		return Basis.IDENTITY
	if d.is_equal_approx(Vector3.DOWN):
		return Basis(Vector3.RIGHT, PI)
	return Basis(Quaternion(Vector3.UP, d))


func _cyl(parent: Node3D, pos: Vector3, r: float, h: float, mat: Material, bas := Basis.IDENTITY, segs := 10) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.transform = Transform3D(bas, pos)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _trim(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := _add_box(parent, pos, size, mat, rot, false)
	if mi:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 42.0
		mi.visibility_range_end_margin = 6.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	return mi


# ---- Breakables ---------------------------------------------------------------------------------------------------------

func _add_prop_collider(prop: CollisionObject3D, size: Vector3, offset: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = offset
	prop.add_child(cs)


func _strip_glb_collision(n: Node) -> void:
	if n == null:
		return
	for c in n.find_children("*", "CollisionObject3D", true, false):
		(c as CollisionObject3D).collision_layer = 0
		(c as CollisionObject3D).collision_mask = 0


func _spawn_destructible(parent: Node3D, type: String, glb_key: String, pos: Vector3, rot: Vector3, scl: Vector3,
		col_size: Vector3, col_offset: Vector3) -> DestructibleProp:
	if parent == null or not _has_prop(glb_key):
		return null
	var p := DestructibleProp.new()
	p.name = "Breakable_%s_%d" % [glb_key, get_tree().get_nodes_in_group("destructible_props").size() if is_inside_tree() else 0]
	p.prop_type = type
	p.position = pos
	p.rotation = rot
	p.fx_center = col_offset
	_add_prop_collider(p, col_size, col_offset)
	var vis := _add_glb(p, glb_key, Vector3.ZERO, Vector3.ZERO, scl)
	_strip_glb_collision(vis)
	p.visual = vis
	parent.add_child(p)
	return p


func _spawn_crate(parent: Node3D, pos: Vector3, yaw: float, scl: float) -> DestructibleProp:
	return _spawn_destructible(parent, "crate", "wooden_crate", pos, Vector3(0.0, yaw, 0.0), Vector3.ONE * scl,
		Vector3(0.83, 0.35, 0.41) * scl, Vector3(0.0, 0.17 * scl, 0.008 * scl))


func _spawn_frame(parent: Node3D, pos: Vector3, yaw: float, tilt: float, scl: float) -> DestructibleProp:
	if parent == null or not _has_prop("picture_frame"):
		return null
	var p := DestructibleProp.new()
	p.prop_type = "frame"
	p.position = pos
	p.rotation.y = yaw
	p.fx_center = Vector3.ZERO
	p.frame_size = Vector3(1.104 * scl, 0.85 * scl, 0.05)
	p.wall_normal = Vector3.BACK
	_add_prop_collider(p, Vector3(1.104 * scl, 0.85 * scl, 0.07), Vector3.ZERO)
	var vis := _add_glb(p, "picture_frame", Vector3.ZERO, Vector3(0.0, 0.0, tilt), Vector3.ONE * scl)
	_strip_glb_collision(vis)
	p.visual = vis
	parent.add_child(p)
	return p


func _dress_lamp_bulb(prop: DestructibleProp, pos: Vector3) -> void:
	var bulb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.026
	sm.height = 0.052
	sm.radial_segments = 12
	sm.rings = 6
	bulb.mesh = sm
	var bm := (mats["bulb_warm"] as StandardMaterial3D).duplicate() as StandardMaterial3D
	bulb.material_override = bm
	bulb.position = pos
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	prop.add_child(bulb)
	prop.hide_on_break.append(bulb)
	prop.glow_mats.append(bm)
	var sock := _cyl(prop, pos + Vector3(0.0, -0.006, 0.0), 0.017, 0.032, _trim_mat("charred"))
	sock.visible = false
	prop.reveal_on_break.append(sock)


func _glass_profiles(style: String) -> Dictionary:
	if _lathe_cache.has(style):
		return _lathe_cache[style]
	var out := {}
	match style:
		"jar":
			out["glass"] = _lathe_mesh(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.056, 0.0), Vector2(0.061, 0.008), Vector2(0.062, 0.16),
				Vector2(0.058, 0.185), Vector2(0.047, 0.198), Vector2(0.046, 0.215), Vector2(0.050, 0.222), Vector2(0.050, 0.229), Vector2(0.044, 0.231)]), 22)
			out["liquid"] = _lathe_mesh(PackedVector2Array([Vector2(0.0, 0.006), Vector2(0.054, 0.006), Vector2(0.057, 0.012), Vector2(0.057, 0.135), Vector2(0.0, 0.135)]), 18)
			out["cap"] = _lathe_mesh(PackedVector2Array([Vector2(0.0, 0.226), Vector2(0.052, 0.226), Vector2(0.053, 0.246), Vector2(0.0, 0.248)]), 22)
			out["cap_mat"] = "lid"
			out["glass_mat"] = "clear"
			out["liquid_mat"] = "formalin"
			out["h"] = 0.248
			out["r"] = 0.062
		_:
			out["glass"] = _lathe_mesh(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.032, 0.0), Vector2(0.035, 0.006), Vector2(0.035, 0.13),
				Vector2(0.031, 0.152), Vector2(0.016, 0.172), Vector2(0.0125, 0.178), Vector2(0.0125, 0.205), Vector2(0.0145, 0.207), Vector2(0.0145, 0.215), Vector2(0.011, 0.217)]), 18)
			out["liquid"] = _lathe_mesh(PackedVector2Array([Vector2(0.0, 0.005), Vector2(0.031, 0.005), Vector2(0.032, 0.01), Vector2(0.032, 0.085), Vector2(0.0, 0.085)]), 14)
			out["cap"] = _lathe_mesh(PackedVector2Array([Vector2(0.0, 0.212), Vector2(0.0128, 0.212), Vector2(0.0128, 0.229), Vector2(0.0, 0.230)]), 12)
			out["cap_mat"] = "cork"
			out["glass_mat"] = "amber"
			out["liquid_mat"] = "spirit"
			out["h"] = 0.23
			out["r"] = 0.035
	_lathe_cache[style] = out
	return out


func _spawn_glass_bottle(parent: Node3D, style: String, pos: Vector3) -> DestructibleProp:
	if parent == null:
		return null
	var key := "jar" if style == "jar" else "bottle"
	var prof := _glass_profiles(key)
	var scl := 1.38 if style == "whiskey" else 1.0
	var h := float(prof["h"]) * scl
	var r := float(prof["r"]) * scl
	var p := DestructibleProp.new()
	p.prop_type = "bottle"
	p.position = pos
	p.rotation.y = randf() * TAU
	p.fx_center = Vector3(0.0, h * 0.5, 0.0)
	p.liquid_tint = Color(0.70, 0.62, 0.30, 0.55) if key == "jar" else Color(0.45, 0.22, 0.06, 0.5)
	_add_prop_collider(p, Vector3(r * 2.2, h, r * 2.2), Vector3(0.0, h * 0.5, 0.0))
	var vis := Node3D.new()
	vis.scale = Vector3.ONE * scl
	p.add_child(vis)
	for part in [["liquid", str(prof["liquid_mat"])], ["glass", str(prof["glass_mat"])], ["cap", str(prof["cap_mat"])]]:
		var mi := MeshInstance3D.new()
		mi.mesh = prof[part[0]]
		mi.material_override = _glass_material(part[1])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 26.0
		vis.add_child(mi)
	p.visual = vis
	parent.add_child(p)
	return p


func _spawn_oil_lamp(parent: Node3D, pos: Vector3) -> DestructibleProp:
	# Brass hurricane lantern (already-loaded "lantern" GLB): glass chimney + wick flame, feeds a small warm light
	if parent == null or not _has_prop("lantern"):
		return null
	var p := DestructibleProp.new()
	p.prop_type = "lamp"
	p.position = pos
	p.rotation.y = 0.6
	p.fx_center = Vector3(0.0, 0.16, 0.0)
	_add_prop_collider(p, Vector3(0.20, 0.46, 0.17), Vector3(0.0, 0.23, 0.0))
	var vis := _add_glb(p, "lantern", Vector3.ZERO)
	_strip_glb_collision(vis)
	p.visual = vis
	if vis:
		var glass := _find_named(vis, "Lantern_01_glass")
		if glass:
			p.hide_on_break.append(glass)
	var flame_mat := StandardMaterial3D.new()
	flame_mat.albedo_color = Color(1.0, 0.72, 0.32)
	flame_mat.emission_enabled = true
	flame_mat.emission = Color(1.0, 0.60, 0.22)
	flame_mat.emission_energy_multiplier = 4.0
	var flame := MeshInstance3D.new()
	var fsm := SphereMesh.new()
	fsm.radius = 0.5
	fsm.height = 1.0
	fsm.radial_segments = 10
	fsm.rings = 5
	flame.mesh = fsm
	flame.material_override = flame_mat
	# Wick flame inside the chimney (glass spans y 0.094..0.198)
	flame.transform = Transform3D(Basis.from_scale(Vector3(0.011, 0.026, 0.011)), Vector3(0.0, 0.135, 0.0))
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(flame)
	p.hide_on_break.append(flame)
	p.glow_mats.append(flame_mat)
	var fl := DestructibleProp.Flicker.new()
	fl.amount = 0.22
	fl.speed = 11.0
	fl.mats.append(flame_mat)
	if _light_spill_ok():
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.70, 0.38)
		l.light_energy = 0.9
		l.omni_range = 4.2
		l.shadow_enabled = false
		l.position = Vector3(0.0, 0.18, 0.0)
		_tag_dynamic(l)
		p.add_child(l)
		p.linked_lights.append(l)
		fl.lights.append(l)
	p.add_child(fl)
	parent.add_child(p)
	return p


func _build_extra_breakables() -> void:
	if lobby_group:
		_spawn_crate(lobby_group, Vector3(9.15, 0.0, 7.35), 0.12, 1.05)
	if courtyard_group:
		_spawn_crate(courtyard_group, Vector3(5.6, _snow_height_at(5.6, -28.95), -28.95), -0.18, 1.0)
		_spawn_crate(courtyard_group, Vector3(-5.9, _snow_height_at(-5.9, -28.95), -28.95), 0.22, 0.95)
	if boiler_group:
		_spawn_crate(boiler_group, Vector3(11.05, 0.0, -5.72), 1.35, 1.1)
		# Wine barrel lid top sits at 0.845 * 1.1 = 0.93 m
		_spawn_glass_bottle(boiler_group, "whiskey", Vector3(18.34, 0.93, 7.06))
		_spawn_oil_lamp(boiler_group, Vector3(18.62, 0.93, 7.34))
	if sawmill_group:
		_spawn_crate(sawmill_group, Vector3(9.75, _snow_height_at(9.75, -98.1), -98.1), 0.6, 1.1)
		_spawn_crate(sawmill_group, Vector3(11.25, _snow_height_at(11.25, -87.3), -87.3), PI * 0.5, 1.05)
	if morgue_group:
		var h_m := _morgue_floor_h()
		# Morgue table top: placed at h_m + 0.03, modelled top at 1.011 m
		var top := h_m + 0.03 + 1.0
		_spawn_glass_bottle(morgue_group, "jar", Vector3(-36.08, top, -52.36))
		_spawn_glass_bottle(morgue_group, "jar", Vector3(-35.88, top, -52.08))
		_spawn_glass_bottle(morgue_group, "jar", Vector3(-26.52, top, -52.30))
		_spawn_frame(morgue_group, Vector3(-25.5, h_m + 1.95, -40.625), PI, 0.03, 1.1)


# ---- Swinging fixtures ------------------------------------------------------------------------------------------------

func _build_swinging_lights() -> void:
	# Lobby chandelier on a chain from the ceiling rose (y = 7.0); the asylum power light swings with it
	if lobby_group and _has_prop("chandelier"):
		var anchor := Vector3(1.6, 7.0, -1.5)
		_cyl(lobby_group, anchor + Vector3(0.0, -0.03, 0.0), 0.11, 0.06, _trim_mat("iron_dark"), Basis.IDENTITY, 16)
		var piv := DestructibleProp.SwingingLight.new()
		piv.name = "ChandelierPendulum"
		piv.position = anchor
		piv.length = 2.45
		piv.hit_radius = 0.8
		lobby_group.add_child(piv)
		_cyl(piv, Vector3(0.0, -0.925, 0.0), 0.011, 1.85, _trim_mat("iron_dark"), Basis.IDENTITY, 8)
		_add_glb(piv, "chandelier", Vector3(0.0, -1.85, 0.0), Vector3.ZERO, Vector3(1.35, 1.35, 1.35))
		# Chandelier spans ~1.45 m wide and 1.55 m tall below its hook; bottom stays ~3.6 m above the floor
		piv.add_hit_body(Vector3(1.3, 1.25, 1.3), Vector3(0.0, -2.55, 0.0))
		for l in asylum_power_lights:
			if is_instance_valid(l) and l.global_position.distance_to(Vector3(1.6, 4.9, -1.5)) < 0.4:
				l.reparent(piv, true)
	# Morgue surgical lamp over the centre exam table
	if morgue_group and _has_prop("hanging_industrial_lamp"):
		var h_m := _morgue_floor_h()
		var piv2 := DestructibleProp.SwingingLight.new()
		piv2.name = "SurgicalLampPendulum"
		piv2.position = Vector3(-31.5, h_m + 4.18, -51.5)
		piv2.length = 1.15
		piv2.hit_radius = 0.45
		morgue_group.add_child(piv2)
		var lamp := _add_glb(piv2, "hanging_industrial_lamp", Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.9)
		piv2.add_hit_body(Vector3(0.48, 0.34, 0.48), Vector3(0.0, -1.06, 0.0))
		if lamp:
			var lens := StandardMaterial3D.new()
			lens.albedo_color = Color(0.88, 0.95, 1.0, 0.85)
			lens.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			lens.roughness = 0.2
			lens.emission_enabled = true
			lens.emission = Color(0.84, 0.94, 1.0)
			lens.emission_energy_multiplier = 2.4
			for mn in lamp.find_children("*", "MeshInstance3D", true, false):
				var mi := mn as MeshInstance3D
				if mi.mesh == null:
					continue
				for si in range(mi.mesh.get_surface_count()):
					var sm := mi.mesh.surface_get_material(si)
					if sm and "glass" in str(sm.resource_name).to_lower():
						mi.set_surface_override_material(si, lens)
		if _light_spill_ok():
			var sp := SpotLight3D.new()
			sp.name = "SurgicalBeam"
			sp.light_color = Color(0.86, 0.95, 1.0)
			sp.light_energy = 7.5
			sp.spot_range = 5.6
			sp.spot_angle = 34.0
			sp.spot_attenuation = 0.9
			sp.light_volumetric_fog_energy = 0.8
			sp.set_meta("keep_vol_fog", true)
			sp.shadow_enabled = true
			sp.position = Vector3(0.0, -1.08, 0.0)
			sp.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
			_tag_dynamic(sp)
			piv2.add_child(sp)


# ---- Architectural trim -----------------------------------------------------------------------------------------------

func _build_seam_trim() -> void:
	var wood := _trim_mat("wood_dark")
	if lobby_group:
		var g := lobby_group
		# Baseboards (0.16 m) where no oak dado already meets the floor
		_trim(g, Vector3(-9.962, 0.08, 2.375), Vector3(0.026, 0.16, 11.15), wood)
		_trim(g, Vector3(-9.962, 0.08, -6.975), Vector3(0.026, 0.16, 1.95), wood)
		_trim(g, Vector3(-6.13, 0.08, -7.937), Vector3(7.68, 0.16, 0.026), wood)
		_trim(g, Vector3(-0.05, 0.08, 7.797), Vector3(19.8, 0.16, 0.026), wood)
		_trim(g, Vector3(9.797, 0.08, -3.04), Vector3(0.026, 0.16, 9.72), wood)
		_trim(g, Vector3(9.797, 0.08, 6.29), Vector3(0.026, 0.16, 3.22), wood)
		# Crown: a 45-degree cove block buried in the wall/ceiling corner plus a flat fascia under it
		var cove := 0.17
		_trim(g, Vector3(0.0, 7.0, 7.975), Vector3(19.95, cove, cove), wood, Vector3(PI * 0.25, 0.0, 0.0))
		_trim(g, Vector3(0.0, 6.86, 7.962), Vector3(19.95, 0.09, 0.026), wood)
		_trim(g, Vector3(9.95, 7.0, 0.0), Vector3(cove, cove, 15.95), wood, Vector3(0.0, 0.0, PI * 0.25))
		_trim(g, Vector3(9.937, 6.86, 0.0), Vector3(0.026, 0.09, 15.95), wood)
		_trim(g, Vector3(3.15, 7.0, -7.95), Vector3(13.6, cove, cove), wood, Vector3(PI * 0.25, 0.0, 0.0))
		_trim(g, Vector3(3.15, 6.86, -7.937), Vector3(13.6, 0.09, 0.026), wood)
		_trim(g, Vector3(-9.975, 7.0, 5.29), Vector3(cove, cove, 5.37), wood, Vector3(0.0, 0.0, PI * 0.25))
	if boiler_group:
		var cm := _trim_mat("concrete_dark")
		_trim(boiler_group, Vector3(20.25, 0.10, -6.30), Vector3(19.8, 0.20, 0.10), cm)
		_trim(boiler_group, Vector3(20.25, 0.10, 9.30), Vector3(19.8, 0.20, 0.10), cm)
		_trim(boiler_group, Vector3(30.10, 0.10, 1.5), Vector3(0.10, 0.20, 15.7), cm)
		_trim(boiler_group, Vector3(10.40, 0.10, -2.25), Vector3(0.10, 0.20, 8.2), cm)
		_trim(boiler_group, Vector3(10.40, 0.10, 7.0), Vector3(0.10, 0.20, 4.7), cm)
	if tunnel_group:
		var cm2 := _trim_mat("concrete_dark")
		for sx: float in [-2.10, 2.10]:
			_trim(tunnel_group, Vector3(sx, 0.09, -18.0), Vector3(0.10, 0.18, 20.0), cm2)
	if morgue_group:
		var h_m := _morgue_floor_h()
		var tile := _trim_mat("tile_green")
		var steel := _trim_mat("steel")
		var fy := h_m + 0.03
		# Tiled wainscot to dado height with a brushed stainless rail on top
		var runs := [
			[Vector3(-35.95, 0.0, -40.61), Vector3(8.9, 0.0, 0.02)],
			[Vector3(-23.55, 0.0, -40.61), Vector3(9.9, 0.0, 0.02)],
			[Vector3(-29.5, 0.0, -56.39), Vector3(21.8, 0.0, 0.02)],
			[Vector3(-40.39, 0.0, -48.5), Vector3(0.02, 0.0, 15.8)],
			[Vector3(-18.61, 0.0, -53.3), Vector3(0.02, 0.0, 6.2)],
			[Vector3(-18.61, 0.0, -43.7), Vector3(0.02, 0.0, 6.2)],
		]
		for run in runs:
			var c: Vector3 = run[0]
			var sz: Vector3 = run[1]
			_trim(morgue_group, Vector3(c.x, fy + 0.5, c.z), Vector3(sz.x, 1.0, sz.z), tile)
			var rail := Vector3(maxf(sz.x, 0.035), 0.06, maxf(sz.z, 0.035))
			var off := Vector3(0.0, 0.0, 0.0)
			if sz.x < 0.1:
				off.x = 0.012 * signf(-29.5 - c.x)
			else:
				off.z = 0.012 * signf(-48.5 - c.z)
			_trim(morgue_group, Vector3(c.x, fy + 1.03, c.z) + off, rail, steel)


# ---- Conduits and cables ----------------------------------------------------------------------------------------------

func _conduit(parent: Node3D, a: Vector3, b: Vector3, r := 0.028) -> void:
	var d := b - a
	var L := d.length()
	if L < 0.01:
		return
	var gm := _trim_mat("galvanized")
	var mi := _cyl(parent, (a + b) * 0.5, r, L, gm, _orient_y_to(d), 10)
	mi.visibility_range_end = 40.0
	# Compression couplings every ~3 m
	var n := int(L / 3.0)
	for k in range(1, n + 1):
		var p := a + d * (float(k) / float(n + 1))
		_cyl(parent, p, r * 1.3, 0.05, gm, _orient_y_to(d), 10)


func _jbox(parent: Node3D, pos: Vector3, yaw: float, size := Vector3(0.22, 0.22, 0.10)) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	parent.add_child(root)
	_trim(root, Vector3.ZERO, size, _trim_mat("galvanized"))
	_trim(root, Vector3(0.0, 0.0, size.z * 0.5 + 0.004), Vector3(size.x * 0.9, size.y * 0.9, 0.008), _trim_mat("iron_dark"))


func _sag_cable(parent: Node3D, a: Vector3, b: Vector3, sag: float, r := 0.009) -> MeshInstance3D:
	var pts := PackedVector3Array()
	var segs := 16
	for i in range(segs + 1):
		var t := float(i) / float(segs)
		pts.append(a.lerp(b, t) - Vector3(0.0, sag * 4.0 * t * (1.0 - t), 0.0))
	var mi := MeshInstance3D.new()
	mi.mesh = _tube_mesh(pts, r, 6)
	mi.material_override = _trim_mat("rubber")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 36.0
	parent.add_child(mi)
	# Slack cables sway in the building's draughts about their own chord (both anchors stay put)
	_sag_cables.append({"mi": mi, "a": a, "b": b, "sag": sag})
	return mi


func _build_conduits_and_cables() -> void:
	if lobby_group:
		var g := lobby_group
		# East run rides the pilaster faces (x = 9.69) just under the beam ends; north run lies on the wall face (z = -7.95)
		_conduit(g, Vector3(9.661, 6.62, 7.95), Vector3(9.661, 6.62, -7.92))
		_conduit(g, Vector3(9.661, 6.62, -7.92), Vector3(-2.60, 6.62, -7.92))
		_conduit(g, Vector3(-2.60, 6.62, -7.92), Vector3(-2.60, 4.12, -7.92))
		_jbox(g, Vector3(-2.60, 4.00, -7.90), 0.0)
		_conduit(g, Vector3(-2.48, 4.00, -7.92), Vector3(-1.12, 4.00, -7.92))
		# Elbow back into the masonry above the arch
		_conduit(g, Vector3(-1.12, 4.00, -7.92), Vector3(-1.12, 4.00, -8.04))
		_jbox(g, Vector3(9.645, 6.62, 5.5), -PI * 0.5, Vector3(0.18, 0.18, 0.09))
		_sag_cable(g, Vector3(8.0, 6.66, -4.5), Vector3(3.5, 6.66, 0.0), 0.42)
		_sag_cable(g, Vector3(9.64, 6.60, 2.2), Vector3(6.2, 6.66, 4.5), 0.30)
		_sag_cable(g, Vector3(-2.58, 5.6, -7.92), Vector3(-1.2, 6.66, -4.5), 0.55)
	if tunnel_group:
		var t := tunnel_group
		# Run hugs the east haunch inside the rib radius (r < 2.04 m) so it never clips the brick ribs
		var c_in := Vector3(0.95, 2.85, 0.0)
		var axis := Vector2(0.0, 1.15)
		var radial := (Vector2(c_in.x, c_in.y) - axis).normalized()
		var vault_pt := axis + radial * 2.30
		var vault := Vector3(vault_pt.x, vault_pt.y, 0.0)
		for seg in [[-8.62, -17.70], [-19.90, -27.90]]:
			var z0: float = seg[0]
			var z1: float = seg[1]
			_conduit(t, Vector3(c_in.x, c_in.y, z0), Vector3(c_in.x, c_in.y, z1))
			# Both ends elbow up and disappear into the brick
			for ze: float in [z0, z1]:
				_conduit(t, Vector3(c_in.x, c_in.y, ze), Vector3(vault.x, vault.y, ze))
		_jbox(t, Vector3(c_in.x, c_in.y, -17.80), 0.0, Vector3(0.20, 0.20, 0.12))
		for bz: float in [-12.0, -16.4, -21.0, -24.6]:
			# Threaded-rod hangers from the conduit up to the vault
			_cyl(t, (Vector3(c_in.x, c_in.y, bz) + Vector3(vault.x, vault.y, bz)) * 0.5, 0.006,
				Vector3(c_in.x, c_in.y, 0.0).distance_to(vault), _trim_mat("iron_dark"), _orient_y_to(Vector3(radial.x, radial.y, 0.0)), 6)
		_sag_cable(t, Vector3(0.95, 2.85, -26.2), Vector3(0.04, 3.0, -26.2), 0.12, 0.007)
	if boiler_group:
		var b := boiler_group
		_conduit(b, Vector3(10.36, 4.55, -6.32), Vector3(30.14, 4.55, -6.32))
		_jbox(b, Vector3(14.0, 4.55, -6.30), 0.0)
		_jbox(b, Vector3(29.6, 4.55, -6.30), 0.0)
		_conduit(b, Vector3(24.0, 4.55, -6.32), Vector3(24.0, 1.95, -6.32))
		# Breaker panel the conduit feeds
		_trim(b, Vector3(24.0, 1.55, -6.28), Vector3(0.55, 0.75, 0.14), _trim_mat("galvanized"))
		_trim(b, Vector3(24.0, 1.55, -6.205), Vector3(0.50, 0.70, 0.012), _trim_mat("powder_black"))
		_trim(b, Vector3(24.18, 1.55, -6.19), Vector3(0.03, 0.12, 0.03), _trim_mat("iron_dark"))
		_sag_cable(b, Vector3(14.0, 4.76, -4.0), Vector3(19.0, 4.76, -1.0), 0.45)
		_sag_cable(b, Vector3(19.0, 4.76, 3.0), Vector3(24.0, 4.76, 6.5), 0.35)
	if morgue_group:
		var h_m := _morgue_floor_h()
		var m := morgue_group
		_conduit(m, Vector3(-40.38, h_m + 3.9, -40.63), Vector3(-18.62, h_m + 3.9, -40.63))
		_jbox(m, Vector3(-29.5, h_m + 3.9, -40.65), PI)
		_jbox(m, Vector3(-35.0, h_m + 3.9, -40.65), PI)
		_sag_cable(m, Vector3(-35.0, h_m + 3.95, -40.72), Vector3(-35.0, h_m + 4.12, -48.3), 0.35)
		_sag_cable(m, Vector3(-29.5, h_m + 3.95, -40.72), Vector3(-30.25, h_m + 4.12, -48.3), 0.30)


# ---- Storytelling decals ----------------------------------------------------------------------------------------------

func _get_blood_mats() -> Array[StandardMaterial3D]:
	if not _blood_mats.is_empty():
		return _blood_mats
	var tex: Texture2D = load("res://assets/textures/blood_decal.png") if ResourceLoader.exists("res://assets/textures/blood_decal.png") else null
	var nrm: Texture2D = load("res://assets/textures/blood_decal_normal.png") if ResourceLoader.exists("res://assets/textures/blood_decal_normal.png") else null
	for a: float in [0.62, 0.74, 0.86]:
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex
		m.albedo_color = Color(0.30, 0.035, 0.03, a)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.62
		if nrm:
			m.normal_enabled = true
			m.normal_texture = nrm
			m.normal_scale = 0.5
		_blood_mats.append(m)
	return _blood_mats


func _floor_quad(parent: Node3D, pos: Vector3, size: Vector2, yaw: float, mat: Material, vis_end := 30.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = vis_end
	mi.visibility_range_end_margin = 5.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	parent.add_child(mi)
	return mi


func _blood_trail(parent: Node3D, pts: Array, rng: RandomNumberGenerator) -> void:
	# Smeared drag marks: overlapping stretched blood quads, batched into one MultiMesh per alpha variant (3 draws)
	var bm := _get_blood_mats()
	var buckets: Array = [[], [], []]
	for i in range(pts.size() - 1):
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d := b - a
		d.y = 0.0
		var L := d.length()
		if L < 0.05:
			continue
		var yaw := atan2(d.x, d.z)
		var n := maxi(1, int(ceil(L / 0.65)))
		for k in range(n):
			var t := (float(k) + rng.randf_range(0.2, 0.8)) / float(n)
			var c := a.lerp(b, t)
			var side := Vector3(cos(yaw), 0.0, -sin(yaw)) * rng.randf_range(-0.08, 0.08)
			var sz := Vector2(rng.randf_range(0.30, 0.52), rng.randf_range(0.85, 1.25))
			var bas := Basis(Vector3.UP, yaw + rng.randf_range(-0.14, 0.14)).scaled(Vector3(sz.x, 1.0, sz.y))
			(buckets[rng.randi() % 3] as Array).append(Transform3D(bas, c + side + Vector3(0.0, 0.0005 * float(k % 3), 0.0)))
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE
	for bi in range(3):
		var xs: Array = buckets[bi]
		if xs.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = quad
		mm.instance_count = xs.size()
		for j in range(xs.size()):
			mm.set_instance_transform(j, xs[j])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = bm[bi]
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 30.0
		mmi.visibility_range_end_margin = 5.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		parent.add_child(mmi)


func _wall_quad(parent: Node3D, pos: Vector3, size: Vector2, yaw: float, tex_name: String, tint: Color) -> void:
	var p := "res://assets/textures/%s" % tex_name
	if not ResourceLoader.exists(p):
		return
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size
	mi.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(p)
	m.albedo_color = tint
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.9
	mi.material_override = m
	mi.position = pos
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 34.0
	parent.add_child(mi)


func _scatter_glass(parent: Node3D, center: Vector3, radius: float, count: int, rng: RandomNumberGenerator) -> void:
	if DestructibleProp._shard_mesh == null:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = DestructibleProp._shard_mesh
	mm.instance_count = count
	for i in range(count):
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * radius
		var s := rng.randf_range(0.7, 2.2)
		var bb := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, 1.0, s * rng.randf_range(0.6, 1.5)))
		mm.set_instance_transform(i, Transform3D(bb, Vector3(cos(a) * r, 0.0, sin(a) * r)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.position = center
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 20.0
	parent.add_child(mmi)


func _build_story_decals() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6131
	if lobby_group:
		var g := lobby_group
		# The salvaged herringbone blocks stand up to 0.019 m proud of the slab: decals sit just above their tops
		var y := 0.021
		# Drag trail out of the lobby into the boiler wing, and a second one toward the tunnel and the morgue beyond
		_blood_trail(g, [Vector3(0.4, y, 0.2), Vector3(2.6, y, 3.6), Vector3(6.0, y, 3.8), Vector3(9.6, y, 3.3), Vector3(12.6, y, 3.1)], rng)
		_blood_trail(g, [Vector3(0.4, y, 0.2), Vector3(0.6, y, -3.0), Vector3(0.2, y, -6.0), Vector3(0.05, y, -7.9)], rng)
		var bm := _get_blood_mats()
		_floor_quad(g, Vector3(0.3, y + 0.001, 0.25), Vector2(1.15, 1.0), 0.6, bm[2])
		_floor_quad(g, Vector3(0.75, y + 0.002, -0.1), Vector2(0.6, 0.5), 2.1, bm[1])
		_wall_quad(g, Vector3(-5.6, 4.4, -7.935), Vector2(1.5, 3.8), 0.0, "seeping_plaster.png", Color(0.70, 0.66, 0.58, 0.62))
		_scatter_glass(g, Vector3(9.45, y, -3.4), 0.5, 18, rng)
		_scatter_glass(g, Vector3(9.40, y, 0.25), 0.45, 14, rng)
		_add_glb(g, "plaster_fall", Vector3(9.35, -0.03, -7.35), Vector3(0.0, 0.7, 0.0), Vector3(0.45, 0.25, 0.5))
	if tunnel_group:
		_blood_trail(tunnel_group, [Vector3(0.05, 0.035, -8.6), Vector3(0.25, 0.035, -11.5), Vector3(-0.1, 0.035, -13.2)], rng)
	if boiler_group:
		var b := boiler_group
		_wall_quad(b, Vector3(21.0, 2.9, -6.335), Vector2(1.3, 3.0), 0.0, "seeping_plaster.png", Color(0.62, 0.58, 0.50, 0.55))
		_wall_quad(b, Vector3(14.5, 2.9, 9.335), Vector2(1.2, 3.0), PI, "seeping_plaster.png", Color(0.62, 0.58, 0.50, 0.5))
		if ResourceLoader.exists("res://assets/textures/smoke_puff.png"):
			var scorch := StandardMaterial3D.new()
			scorch.albedo_texture = load("res://assets/textures/smoke_puff.png")
			scorch.albedo_color = Color(0.03, 0.025, 0.02, 0.72)
			scorch.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			scorch.roughness = 0.95
			for bz: float in [-2.8, 5.8]:
				_floor_quad(b, Vector3(20.9, 0.006, bz), Vector2(1.7, 1.4), 0.3, scorch)
		_add_glb(b, "plaster_fall", Vector3(29.6, -0.02, -5.85), Vector3(0.0, 1.9, 0.0), Vector3(0.42, 0.22, 0.45))
		_add_glb(b, "plaster_fall", Vector3(29.6, -0.02, 8.85), Vector3(0.0, 0.4, 0.0), Vector3(0.38, 0.2, 0.42))
	if morgue_group:
		var h_m := _morgue_floor_h()
		var m := morgue_group
		var fy := h_m + 0.035
		_blood_trail(m, [Vector3(-18.9, fy, -48.3), Vector3(-21.5, fy, -48.9), Vector3(-24.5, fy, -50.1), Vector3(-26.0, fy, -50.9)], rng)
		_wall_quad(m, Vector3(-18.625, h_m + 2.3, -54.5), Vector2(1.4, 3.6), -PI * 0.5, "seeping_plaster.png", Color(0.62, 0.66, 0.60, 0.55))
		_wall_quad(m, Vector3(-39.0, h_m + 2.4, -56.375), Vector2(1.0, 3.4), 0.0, "seeping_plaster.png", Color(0.62, 0.66, 0.60, 0.5))
		_add_glb(m, "plaster_fall", Vector3(-40.0, h_m + 0.0, -55.95), Vector3(0.0, 2.6, 0.0), Vector3(0.4, 0.2, 0.4))
		_add_glb(m, "plaster_fall", Vector3(-19.2, h_m + 0.0, -41.05), Vector3(0.0, 0.9, 0.0), Vector3(0.36, 0.18, 0.36))
		_scatter_glass(m, Vector3(-30.25, h_m + 0.034, -48.5), 0.55, 16, rng)


# ---- Wing atmosphere ---------------------------------------------------------------------------------------------------

func _spawn_fluoro_fixture(parent: Node3D, pos: Vector3, light: Light3D, ceil_y: float, lit := true) -> DestructibleProp:
	var p := DestructibleProp.new()
	p.prop_type = "lamp"
	p.flicker = true
	p.position = pos
	p.fx_center = Vector3(0.0, -0.04, 0.0)
	_add_prop_collider(p, Vector3(1.32, 0.12, 0.30), Vector3(0.0, -0.01, 0.0))
	var housing := _trim_mat("enamel")
	_trim(p, Vector3.ZERO, Vector3(1.28, 0.06, 0.20), housing)
	for ex: float in [-0.655, 0.655]:
		_trim(p, Vector3(ex, -0.012, 0.0), Vector3(0.03, 0.085, 0.21), _trim_mat("iron_dark"))
	var tube := StandardMaterial3D.new()
	tube.albedo_color = Color(0.86, 1.0, 0.95)
	tube.emission_enabled = true
	tube.emission = Color(0.60, 1.0, 0.86)
	tube.emission_energy_multiplier = 2.6 if lit else 0.9
	tube.roughness = 0.3
	p.glow_mats.append(tube)
	var dead := _glass_material("clear")
	for zt: float in [-0.05, 0.05]:
		var tmi := _cyl(p, Vector3(0.0, -0.046, zt), 0.0155, 1.24, tube, Basis(Vector3.FORWARD, PI * 0.5), 10)
		p.hide_on_break.append(tmi)
		for sx: float in [-0.585, 0.585]:
			var stub := _cyl(p, Vector3(sx, -0.046, zt), 0.0155, 0.07, dead, Basis(Vector3.FORWARD, PI * 0.5), 8)
			stub.visible = false
			p.reveal_on_break.append(stub)
	var rod_h := maxf(0.05, ceil_y - pos.y - 0.03)
	for rx: float in [-0.5, 0.5]:
		_cyl(p, Vector3(rx, 0.03 + rod_h * 0.5, 0.0), 0.005, rod_h, _trim_mat("iron_dark"), Basis.IDENTITY, 6)
	if light:
		p.linked_lights.append(light)
	parent.add_child(p)
	return p


func _build_wing_atmosphere() -> void:
	if morgue_group:
		var h_m := _morgue_floor_h()
		var ceil_y := h_m + 4.18
		var l_a: Light3D = _morgue_tube_lights[1] if _morgue_tube_lights.size() > 1 else null
		var l_b: Light3D = _morgue_tube_lights[2] if _morgue_tube_lights.size() > 2 else null
		_spawn_fluoro_fixture(morgue_group, Vector3(-25.5, h_m + 3.86, -48.5), l_a, ceil_y)
		_spawn_fluoro_fixture(morgue_group, Vector3(-30.25, h_m + 3.86, -48.5), null, ceil_y, false)
		_spawn_fluoro_fixture(morgue_group, Vector3(-35.0, h_m + 3.86, -48.5), l_b, ceil_y)
		# PVC quarantine strip curtain just inside the threshold (no collision: bodies push the strips aside)
		var cur := DestructibleProp.StripCurtain.new()
		cur.name = "QuarantineStripCurtain"
		cur.position = Vector3(-18.78, h_m + 3.06, -48.5)
		cur.rotation.y = PI * 0.5
		cur.strip_height = 2.92
		morgue_group.add_child(cur)
		_trim(cur, Vector3(0.0, 0.03, 0.0), Vector3(3.5, 0.05, 0.06), _trim_mat("steel"))
		var pvc := StandardMaterial3D.new()
		pvc.albedo_color = Color(0.80, 0.90, 0.86, 0.30)
		pvc.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pvc.cull_mode = BaseMaterial3D.CULL_DISABLED
		pvc.roughness = 0.2
		pvc.metallic_specular = 0.7
		var strip_mesh := QuadMesh.new()
		strip_mesh.size = Vector2(0.36, cur.strip_height)
		strip_mesh.center_offset = Vector3(0.0, -cur.strip_height * 0.5, 0.0)
		for k in range(10):
			var sp := Node3D.new()
			sp.position = Vector3(-1.53 + float(k) * 0.34, 0.0, 0.012 * (1.0 if k % 2 == 0 else -1.0))
			sp.rotation.y = randf_range(-0.05, 0.05)
			cur.add_child(sp)
			var smi := MeshInstance3D.new()
			smi.mesh = strip_mesh
			smi.material_override = pvc
			smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sp.add_child(smi)
			cur.strips.append(sp)
		cur.finalize()
	if boiler_group:
		# Furnace mouths breathe: AsylumLife drives the firelight, the firebox face and a warm glow pooled on the floor in
		# front of each firebox together, so the light, the coals and the floor pool all flare and sink as one fire
		var puff: Texture2D = load("res://assets/textures/smoke_puff.png") if ResourceLoader.exists("res://assets/textures/smoke_puff.png") else null
		if puff:
			var glow := StandardMaterial3D.new()
			glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glow.albedo_texture = puff
			glow.albedo_color = Color(1.0, 0.40, 0.12, 0.42)
			_furnace_glow_mat = glow
			for bz: float in [-2.8, 5.8]:
				_floor_quad(boiler_group, Vector3(21.25, 0.009, bz), Vector2(1.5, 1.15), 0.0, glow, 32.0)
			for spot in [Vector3(23.6, 3.2, -2.45), Vector3(23.6, 3.2, 6.15), Vector3(22.6, 0.05, 1.5)]:
				_spawn_steam(boiler_group, spot, puff)


func _spawn_steam(parent: Node3D, pos: Vector3, puff: Texture2D) -> GPUParticles3D:
	var web := OS.has_feature("web")
	var p := GPUParticles3D.new()
	p.amount = 5 if web else 12
	p.lifetime = 3.4
	p.preprocess = 0.0 if web else 2.0
	p.visibility_aabb = AABB(Vector3(-2.0, -0.5, -2.0), Vector3(4.0, 5.0, 4.0))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = pos
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 14.0
	pm.initial_velocity_min = 0.25
	pm.initial_velocity_max = 0.55
	pm.gravity = Vector3(0.05, 0.12, 0.0)
	pm.damping_min = 0.05
	pm.damping_max = 0.15
	pm.scale_min = 0.6
	pm.scale_max = 1.1
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 0.35))
	sc.add_point(Vector2(1.0, 1.6))
	var sct := CurveTexture.new()
	sct.curve = sc
	pm.scale_curve = sct
	var gr := Gradient.new()
	gr.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	gr.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	gr.add_point(0.25, Color(1.0, 1.0, 1.0, 0.22))
	gr.add_point(0.6, Color(1.0, 1.0, 1.0, 0.12))
	var grt := GradientTexture1D.new()
	grt.gradient = gr
	pm.color_ramp = grt
	p.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.7, 0.7)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = puff
	m.albedo_color = Color(0.84, 0.84, 0.82, 1.0)
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	if not web and not _is_compat_renderer():
		m.proximity_fade_enabled = true
		m.proximity_fade_distance = 0.4
	qm.material = m
	p.draw_pass_1 = qm
	parent.add_child(p)
	return p


# ---- Diegetic wayfinding -----------------------------------------------------------------------------------------------

func _img_tex(img: Image) -> ImageTexture:
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _tex_hazard() -> ImageTexture:
	var w := 256
	var h := 32
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var yellow := Color(0.80, 0.60, 0.10)
	var black := Color(0.06, 0.06, 0.055)
	for y in range(h):
		for x in range(w):
			var stripe := int(floor(float(x + y) / 16.0)) % 2 == 0
			var c := yellow if stripe else black
			var grime := 0.80 + 0.12 * sin(float(x) * 0.11 + float(y) * 0.4) * sin(float(x) * 0.031) + rng.randf() * 0.08
			if rng.randf() < 0.015:
				grime *= 0.55
			img.set_pixel(x, y, Color(c.r * grime, c.g * grime, c.b * grime, 1.0))
	return _img_tex(img)


func _tex_biohazard() -> ImageTexture:
	var w := 256
	var h := 80
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var C := Vector2(42.0, 40.0)
	var R := 30.0
	var ink := Color(0.03, 0.08, 0.06)
	for y in range(h):
		for x in range(w):
			var uv := Vector2(float(x) / float(w), float(y) / float(h))
			var vig := 1.0 - 0.35 * Vector2(uv.x - 0.5, (uv.y - 0.5) * 0.6).length()
			var c := Color(0.36, 0.96, 0.80) * vig
			var p := Vector2(float(x), float(y))
			var on := false
			for k in range(3):
				var a := -PI * 0.5 + float(k) * TAU / 3.0
				var dir := Vector2(cos(a), sin(a))
				var outer := p.distance_to(C + dir * R * 0.42) < R * 0.50
				var inner := p.distance_to(C + dir * R * 0.60) < R * 0.33
				if outer and not inner:
					on = true
			var dc := p.distance_to(C)
			if dc > R * 0.20 and dc < R * 0.30:
				on = true
			if dc < R * 0.12:
				on = false
			if x < 3 or y < 3 or x > w - 4 or y > h - 4:
				on = true
			img.set_pixel(x, y, ink if on else Color(c.r, c.g, c.b, 1.0))
	return _img_tex(img)


func _tex_exit_panel(arrow: String) -> ImageTexture:
	var w := 256
	var h := 80
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var bg := Color(0.035, 0.022, 0.02)
	var red := Color(1.0, 0.10, 0.06)
	img.fill(bg)
	for y in range(h):
		for x in range(w):
			var border := (x >= 4 and x <= 6) or (x >= w - 7 and x <= w - 5) or (y >= 4 and y <= 6) or (y >= h - 7 and y <= h - 5)
			var inside := x >= 4 and x <= w - 5 and y >= 4 and y <= h - 5
			var on := border and inside
			var fx := float(x)
			var fy := float(y)
			match arrow:
				"right":
					if fx >= 198.0 and fx <= 228.0 and absf(fy - 40.0) <= 6.0:
						on = true
					if fx >= 222.0 and fx <= 246.0 and absf(fy - 40.0) <= (246.0 - fx) * 0.95:
						on = true
				"left":
					if fx >= 28.0 and fx <= 58.0 and absf(fy - 40.0) <= 6.0:
						on = true
					if fx >= 10.0 and fx <= 34.0 and absf(fy - 40.0) <= (fx - 10.0) * 0.95:
						on = true
				"up":
					if absf(fx - 222.0) <= 6.0 and fy >= 34.0 and fy <= 68.0:
						on = true
					if fy >= 12.0 and fy <= 38.0 and absf(fx - 222.0) <= (fy - 12.0) * 0.95:
						on = true
				"down":
					if absf(fx - 222.0) <= 6.0 and fy >= 12.0 and fy <= 46.0:
						on = true
					if fy >= 42.0 and fy <= 68.0 and absf(fx - 222.0) <= (68.0 - fy) * 0.95:
						on = true
			if on:
				img.set_pixel(x, y, red)
	return _img_tex(img)


func _sign_label(parent: Node3D, text: String, pos: Vector3, width_m: float, max_px: float, col: Color, font_px := 48) -> Label3D:
	var lb := Label3D.new()
	lb.text = text
	lb.font_size = font_px
	lb.pixel_size = minf(max_px, width_m / maxf(float(text.length()) * float(font_px) * 0.58, 1.0))
	lb.modulate = col
	lb.outline_size = 0
	lb.position = pos
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lb.shaded = false
	lb.double_sided = false
	lb.render_priority = 2
	parent.add_child(lb)
	return lb


func _spawn_exit_sign(parent: Node3D, pos: Vector3, yaw: float, title: String, sub: String, arrow: String) -> void:
	if parent == null:
		return
	var root := Node3D.new()
	root.name = "ExitSign_%s" % title.replace(" ", "_")
	root.position = pos
	root.rotation.y = yaw
	parent.add_child(root)
	_trim(root, Vector3.ZERO, Vector3(0.66, 0.24, 0.07), _trim_mat("powder_black"))
	var face := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.62, 0.20)
	face.mesh = qm
	var tex := _tex_exit_panel(arrow)
	var fm := StandardMaterial3D.new()
	fm.albedo_texture = tex
	fm.emission_enabled = true
	fm.emission_texture = tex
	# Multiply, not the default Add: (white + tex) would blow the whole panel out to a white box
	fm.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	fm.emission = Color(1.0, 1.0, 1.0)
	fm.emission_energy_multiplier = 2.4
	fm.roughness = 0.3
	face.material_override = fm
	face.position = Vector3(0.0, 0.0, 0.0355)
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(face)
	var tx := -0.065 if arrow != "left" else 0.065
	var glow_red := Color(2.4, 0.30, 0.22)
	_sign_label(root, title, Vector3(tx, 0.022 if sub != "" else 0.0, 0.037), 0.44, 0.0022, glow_red)
	if sub != "":
		_sign_label(root, sub, Vector3(tx, -0.058, 0.037), 0.44, 0.0009, Color(1.6, 0.24, 0.18), 32)
	if _light_spill_ok():
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.12, 0.08)
		l.light_energy = 0.35
		l.light_specular = 0.0 # a wash on the wall, never a hot dot on the sign's own glossy face
		l.omni_range = 1.8
		l.shadow_enabled = false
		l.position = Vector3(0.0, 0.0, 0.25)
		_tag_dynamic(l)
		root.add_child(l)
		surge_lights.append(l)


func _build_wayfinding() -> void:
	# Amber hazard bulkhead over the Boiler Wing doorway (lobby face)
	if lobby_group:
		var bk := Node3D.new()
		bk.name = "BoilerBulkheadLight"
		bk.position = Vector3(9.95, 3.98, 3.25)
		bk.rotation.y = -PI * 0.5
		lobby_group.add_child(bk)
		_cyl(bk, Vector3(0.0, 0.0, 0.02), 0.12, 0.04, _trim_mat("iron_dark"), Basis(Vector3.RIGHT, PI * 0.5), 18)
		var dome := MeshInstance3D.new()
		var dm := SphereMesh.new()
		dm.radius = 0.085
		dm.height = 0.085
		dm.is_hemisphere = true
		dm.radial_segments = 18
		dm.rings = 6
		dome.mesh = dm
		var amber := StandardMaterial3D.new()
		amber.albedo_color = Color(1.0, 0.62, 0.16, 0.9)
		amber.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		amber.emission_enabled = true
		amber.emission = Color(1.0, 0.52, 0.08)
		amber.emission_energy_multiplier = 3.0
		amber.roughness = 0.25
		dome.material_override = amber
		dome.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3(1.0, 1.0, 1.0)), Vector3(0.0, 0.0, 0.04))
		dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bk.add_child(dome)
		_trim(bk, Vector3(0.0, 0.0, 0.10), Vector3(0.20, 0.012, 0.012), _trim_mat("iron_dark"))
		_trim(bk, Vector3(0.0, 0.0, 0.10), Vector3(0.012, 0.20, 0.012), _trim_mat("iron_dark"))
		if _light_spill_ok():
			var al := OmniLight3D.new()
			al.light_color = Color(1.0, 0.58, 0.16)
			al.light_energy = 1.1
			al.omni_range = 3.6
			al.shadow_enabled = false
			al.position = Vector3(0.0, -0.05, 0.3)
			_tag_dynamic(al)
			bk.add_child(al)
			surge_lights.append(al)
		# Worn hazard chevrons on the door header beam
		var hz := MeshInstance3D.new()
		var hq := QuadMesh.new()
		hq.size = Vector2(2.62, 0.20)
		hz.mesh = hq
		var hm := StandardMaterial3D.new()
		hm.albedo_texture = _tex_hazard()
		hm.roughness = 0.8
		hz.material_override = hm
		hz.position = Vector3(9.783, 3.42, 3.25)
		hz.rotation.y = -PI * 0.5
		hz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lobby_group.add_child(hz)
		# Red exit signage: lobby -> tunnel -> courtyard / evac LZ, plus the generator
		_spawn_exit_sign(lobby_group, Vector3(-0.6, 4.2, -7.915), 0.0, "EMERGENCY EXIT", "TUNNEL - COURTYARD - EVAC LZ", "up")
		_spawn_exit_sign(lobby_group, Vector3(-3.2, 2.55, -7.915), 0.0, "AUX GENERATOR", "RESTORE POWER", "down")
	if tunnel_group:
		_spawn_exit_sign(tunnel_group, Vector3(-2.115, 1.02, -23.8), PI * 0.5, "EXIT", "COURTYARD", "right")
	if courtyard_group:
		_spawn_exit_sign(courtyard_group, Vector3(7.0, 1.95, -44.065), 0.0, "EVAC LZ", "SAWMILL FENCE", "up")
	# Cold biohazard lightbox over the Quarantine Morgue entrance (courtyard face)
	if morgue_group:
		var h_m := _morgue_floor_h()
		var bx := Node3D.new()
		bx.name = "BiohazardLightbox"
		bx.position = Vector3(-18.15, h_m + 3.62, -48.5)
		bx.rotation.y = PI * 0.5
		morgue_group.add_child(bx)
		_trim(bx, Vector3.ZERO, Vector3(1.36, 0.46, 0.10), _trim_mat("powder_black"))
		var face := MeshInstance3D.new()
		var fq := QuadMesh.new()
		fq.size = Vector2(1.28, 0.40)
		face.mesh = fq
		var tex := _tex_biohazard()
		var fm := StandardMaterial3D.new()
		fm.albedo_texture = tex
		fm.emission_enabled = true
		fm.emission_texture = tex
		fm.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		fm.emission = Color(1.0, 1.0, 1.0)
		fm.emission_energy_multiplier = 1.1
		fm.roughness = 0.35
		face.material_override = fm
		face.position = Vector3(0.0, 0.0, 0.0505)
		face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bx.add_child(face)
		var ink := Color(0.02, 0.05, 0.04)
		_sign_label(bx, "QUARANTINE", Vector3(0.16, 0.05, 0.052), 0.74, 0.0026, ink, 64)
		_sign_label(bx, "MORGUE  -  BIOHAZARD", Vector3(0.16, -0.10, 0.052), 0.70, 0.0012, ink, 32)
		if _light_spill_ok():
			var cl := OmniLight3D.new()
			cl.light_color = Color(0.36, 1.0, 0.80)
			cl.light_energy = 1.0
			cl.omni_range = 3.2
			cl.shadow_enabled = false
			cl.position = Vector3(0.0, -0.1, 0.4)
			_tag_dynamic(cl)
			bx.add_child(cl)
			surge_lights.append(cl)


# ---- Evac LZ: field radio, flares and the chopper searchlight -------------------------------------------------------------

func _build_evac_lz() -> void:
	var g := courtyard_group if courtyard_group != null else self
	var c := Vector3(14.5, 0.0, -61.5)
	c.y = _snow_height_at(c.x, c.z)
	evac_point = c
	# Field radio on a military case (0 PTS interactable)
	var rp := Vector3(15.6, 0.0, -62.4)
	rp.y = _snow_height_at(rp.x, rp.z)
	var radio := InteractableObject.new()
	radio.name = "ExfilRadio"
	radio.kind = InteractableObject.Kind.EXFIL_RADIO
	radio.cost = 0
	radio.collision_layer = 16 | 1
	radio.position = rp
	radio.rotation.y = -0.55
	g.add_child(radio)
	var rcol := CollisionShape3D.new()
	var rsh := BoxShape3D.new()
	rsh.size = Vector3(1.0, 0.7, 0.55)
	rcol.shape = rsh
	rcol.position = Vector3(0.0, 0.35, 0.0)
	radio.add_child(rcol)
	var base := _add_glb(radio, "military_crate", Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 1.3)
	_strip_glb_collision(base)
	var case_top := 0.19 * 1.3
	var set_box := _add_glb(radio, "ammo_box", Vector3(-0.32, case_top, 0.12), Vector3(0.0, PI * 0.5, 0.0), Vector3(1.25, 1.25, 1.25))
	_strip_glb_collision(set_box)
	var set_top := case_top + 0.22 * 1.25
	_cyl(radio, Vector3(-0.42, set_top + 0.78, 0.12), 0.0045, 1.56, _trim_mat("iron_dark"), Basis(Vector3.FORWARD, 0.08), 6)
	var lamp := MeshInstance3D.new()
	var lsm := SphereMesh.new()
	lsm.radius = 0.016
	lsm.height = 0.032
	lamp.mesh = lsm
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(1.0, 0.3, 0.2)
	lmat.emission_enabled = true
	lmat.emission = Color(1.0, 0.18, 0.1)
	lmat.emission_energy_multiplier = 0.5
	lamp.material_override = lmat
	lamp.position = Vector3(-0.22, set_top + 0.01, 0.12)
	radio.add_child(lamp)
	radio.lamp_mat = lmat
	var gl := OmniLight3D.new()
	gl.light_color = Color(1.0, 0.18, 0.10)
	gl.light_energy = 0.18
	gl.omni_range = 2.4 if _light_spill_ok() else 1.6
	gl.shadow_enabled = false
	gl.light_volumetric_fog_energy = 0.0
	gl.position = Vector3(-0.22, set_top + 0.18, 0.12)
	_tag_dynamic(gl)
	radio.add_child(gl)
	radio.glow_light = gl
	interactables.append(radio)
	# Road flares ringing the LZ, lit when extraction is called
	var flare_mat := StandardMaterial3D.new()
	flare_mat.albedo_color = Color(0.62, 0.08, 0.06)
	flare_mat.roughness = 0.75
	var tip_mat := StandardMaterial3D.new()
	tip_mat.albedo_color = Color(1.0, 0.35, 0.25)
	tip_mat.emission_enabled = true
	tip_mat.emission = Color(1.0, 0.16, 0.08)
	tip_mat.emission_energy_multiplier = 6.0
	var flick := DestructibleProp.Flicker.new()
	flick.amount = 0.45
	flick.speed = 17.0
	flick.mats.append(tip_mat)
	for k in range(4):
		var a := PI * 0.25 + float(k) * PI * 0.5
		var fp := c + Vector3(cos(a) * 3.2, 0.0, sin(a) * 3.2)
		fp.y = _snow_height_at(fp.x, fp.z) + 0.02
		var fr := Node3D.new()
		fr.position = fp
		fr.rotation.y = a + 0.6
		fr.visible = false
		g.add_child(fr)
		_cyl(fr, Vector3(0.0, 0.0, 0.0), 0.018, 0.22, flare_mat, Basis(Vector3.FORWARD, PI * 0.5), 8)
		var tip := MeshInstance3D.new()
		var tsm := SphereMesh.new()
		tsm.radius = 0.024
		tsm.height = 0.048
		tip.mesh = tsm
		tip.material_override = tip_mat
		tip.position = Vector3(0.12, 0.0, 0.0)
		fr.add_child(tip)
		_evac_flare_nodes.append(fr)
	var fl := OmniLight3D.new()
	fl.light_color = Color(1.0, 0.16, 0.08)
	fl.light_energy = 2.2
	fl.omni_range = 7.5
	fl.shadow_enabled = false
	fl.position = c + Vector3(0.0, 0.7, 0.0)
	fl.visible = false
	_tag_dynamic(fl)
	g.add_child(fl)
	_evac_flare_lights.append(fl)
	flick.lights.append(fl)
	g.add_child(flick)
	# Chopper searchlight: hovers ~16 m up and wanders over the LZ
	var sweep := DestructibleProp.LazySweep.new()
	sweep.name = "EvacSearchlight"
	sweep.position = c + Vector3(0.0, 16.0, 0.0)
	sweep.visible = false
	g.add_child(sweep)
	var sl := SpotLight3D.new()
	sl.light_color = Color(0.92, 0.96, 1.0)
	sl.light_energy = 30.0
	sl.spot_range = 26.0
	sl.spot_angle = 14.0
	sl.spot_attenuation = 0.6
	sl.light_volumetric_fog_energy = 2.0
	sl.set_meta("keep_vol_fog", true)
	sl.shadow_enabled = false
	sl.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	_tag_dynamic(sl)
	sweep.add_child(sl)
	evac_searchlight = sl
	# Faint additive beam cone so the shaft reads even without volumetric fog (web / compatibility)
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.25
	cm.bottom_radius = 3.6
	cm.height = 15.5
	cm.radial_segments = 20
	cm.cap_top = false
	cm.cap_bottom = false
	cone.mesh = cm
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.albedo_color = Color(0.70, 0.78, 0.90, 0.06 if (OS.has_feature("web") or _is_compat_renderer()) else 0.025)
	cone.material_override = bm
	cone.position = Vector3(0.0, -7.8, 0.0)
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sweep.add_child(cone)


func set_evac_searchlight(on: bool) -> void:
	if evac_searchlight and is_instance_valid(evac_searchlight):
		var root := evac_searchlight.get_parent() as Node3D
		if root:
			root.visible = on


func set_evac_flares(on: bool) -> void:
	for n in _evac_flare_nodes:
		if is_instance_valid(n):
			n.visible = on
	for l in _evac_flare_lights:
		if is_instance_valid(l):
			l.visible = on


# ---- Generator power surge ---------------------------------------------------------------------------------------------

func play_power_surge(dur := 1.2) -> void:
	var lights: Array[Light3D] = []
	for l in surge_lights:
		if is_instance_valid(l):
			lights.append(l)
	for l in asylum_power_lights:
		if is_instance_valid(l) and not (l in lights):
			lights.append(l)
	_surge_base.clear()
	for l in lights:
		_surge_base[l.get_instance_id()] = l.light_energy
	if is_inside_tree():
		get_tree().call_group("destructible_props", "surge_flicker", dur * 0.85)
		for n in get_tree().get_nodes_in_group("swinging_lights"):
			if n.has_method("fixture_global") and n.has_method("apply_blast"):
				n.apply_blast(n.fixture_global() + Vector3(0.7, 0.0, 0.4), 2.0)
	var tw := create_tween()
	tw.tween_method(_surge_step.bind(lights), 0.0, 1.0, dur)
	tw.tween_callback(_surge_restore.bind(lights))
	if _life and is_instance_valid(_life):
		_life.on_power_surge(dur)


func _surge_restore(lights: Array[Light3D]) -> void:
	for l in lights:
		if is_instance_valid(l) and _surge_base.has(l.get_instance_id()):
			l.light_energy = float(_surge_base[l.get_instance_id()])


func _surge_step(u: float, lights: Array[Light3D]) -> void:
	for i in range(lights.size()):
		var l := lights[i]
		if not is_instance_valid(l):
			continue
		var base := float(_surge_base.get(l.get_instance_id(), l.light_energy))
		var k := 1.0
		if u < 0.08:
			k = 0.0
		elif u < 0.72:
			var ph := fmod(u * 23.0 + float(i) * 0.37, 1.0)
			k = (1.35 if ph < 0.55 else 0.08) * lerpf(0.7, 1.0, u)
		else:
			k = lerpf(1.25, 1.0, (u - 0.72) / 0.28)
		l.light_energy = base * k


# =====================================================================================================================
# Expanded northern snow forest (x -74..+74, z -66..-188) behind the Sawmill gate: winding logging roads, a frozen
# creek with a footbridge, lantern-lit signpost trails, groves, boulders, split-rail fences and three walk-in
# buildings. Every building has two exits so a horde can be looped straight through it.
# =====================================================================================================================

const FOREST_HALF_X := 74.5
const FOREST_NORTH_Z := -188.5
const FARMHOUSE_C := Vector3(-38.0, 0.0, -118.0)
const RANGER_C := Vector3(38.0, 0.0, -126.0)
const BARN_C := Vector3(0.0, 0.0, -160.0)

var forest_group: Node3D
var farmhouse_group: Node3D
var ranger_group: Node3D
var barn_group: Node3D
var _mall_ambient_weight := 0.0
var mall_group: Node3D
var mall_spawns: Array[Vector3] = []
const MALL_ORIGIN := Vector3(0, 1.6, -222)
var forest_spawn_points: Array[Vector3] = []
## {"name": String, "group": Node3D, "box": AABB (world, walls + porch), "inside": AABB (world, interior)}
var building_zones: Array[Dictionary] = []
var _forest_roads: Array[PackedVector2Array] = []
var _forest_creek: PackedVector2Array = PackedVector2Array()
var _forest_keepout: Array[Rect2] = []
var _forest_keepout_pts: Array[Vector3] = [] # (x, z, radius)
var _road_mat: StandardMaterial3D = null
var _ice_mat: StandardMaterial3D = null
var _canvas_mat: StandardMaterial3D = null
var _roof_mat: StandardMaterial3D = null
var _bld_vis_state: Dictionary = {}


## Human-readable area name for a world position (feedback tickets, debug overlays)
func zone_name_at(p: Vector3) -> String:
	for bz: Dictionary in building_zones:
		var b: AABB = bz["box"]
		if b.grow(0.4).has_point(Vector3(p.x, b.position.y + 0.5, p.z)):
			return str(bz["name"])
	if in_biolab_wing(p):
		if p.x > -17.6:
			return "Bio-Containment Airlock"
		if p.z < -20.2:
			return "Bio-Lab Transfer Corridor"
		if p.y > 2.4:
			return "Surgical Observation Deck"
		return "Bio-Containment Wing"
	if p.z > -8.6:
		if p.x > 10.05:
			return "Boiler Wing"
		if p.y > 2.4:
			return "Grand Staircase"
		return "Lobby"
	if p.z > -28.75 and absf(p.x) < 3.0:
		return "Catacomb"
	if p.x < -18.3 and p.x > -40.8 and p.z < -40.4 and p.z > -56.6:
		return "Quarantine Morgue"
	if p.z > -66.0:
		if absf(p.x) < 3.8 and p.z < -52.9 and p.z > -59.2:
			return "Timber Cabin"
		return "Courtyard"
	if p.z > -114.0 and absf(p.x) < 30.0:
		if p.x > 11.9 and p.x < 23.1 and p.z < -75.9 and p.z > -88.1:
			return "Sawmill Shed"
		if p.x < -9.5 and p.x > -16.5 and p.z < -80.5 and p.z > -87.5:
			return "Watchtower"
		return "Sawmill Yard"
	return "Deep Forest"


func is_inside_building(p: Vector3) -> bool:
	for bz: Dictionary in building_zones:
		var ib: AABB = bz["inside"]
		if ib.has_point(p):
			return true
	return false


# ---- Rendered-ground helpers ------------------------------------------------------------------------------------------

func _snow_grid_step() -> Vector2:
	# Vertex spacing of the snowfield PlaneMesh chunks (see _build_snow_courtyard)
	var low_geo := OS.has_feature("web") or _is_compat_renderer()
	return Vector2(44.0 / (57.0 if low_geo else 113.0), 22.75 / (29.0 if low_geo else 57.0))


func _vis_ground_h(wx: float, wz: float) -> float:
	# Height of the RENDERED snow: the shader displaces lattice vertices by snow_height_fast() and the GPU interpolates
	# linearly between them, so ground-hugging ribbons follow the lattice, not the analytic field
	var st := _snow_grid_step()
	var gx := (wx + 88.0) / st.x
	var gz := (wz + 209.5) / st.y
	var ix := floorf(gx)
	var iz := floorf(gz)
	var fx := gx - ix
	var fz := gz - iz
	var x0 := -88.0 + ix * st.x
	var z0 := -209.5 + iz * st.y
	var h00 := _snow_height_at(x0, z0)
	var h10 := _snow_height_at(x0 + st.x, z0)
	var h01 := _snow_height_at(x0, z0 + st.y)
	var h11 := _snow_height_at(x0 + st.x, z0 + st.y)
	return lerpf(lerpf(h00, h10, fx), lerpf(h01, h11, fx), fz)


func _snow_normal_at(wx: float, wz: float) -> Vector3:
	var h0 := _snow_height_at(wx, wz)
	var hx := _snow_height_at(wx + 0.25, wz) - h0
	var hz := _snow_height_at(wx, wz + 0.25) - h0
	return Vector3(-hx, 0.25, -hz).normalized()


func _footprint_ground(cx: float, cz: float, hx: float, hz: float) -> Vector2:
	# (lowest, highest) snow height under a world-aligned rectangle, sampled every 0.5 m
	var lo := INF
	var hi := -INF
	var x := cx - hx
	while x <= cx + hx + 0.001:
		var z := cz - hz
		while z <= cz + hz + 0.001:
			var h := _snow_height_at(x, z)
			lo = minf(lo, h)
			hi = maxf(hi, h)
			z += 0.5
		x += 0.5
	return Vector2(lo, hi)


func _catmull(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((p1 * 2.0) + (p2 - p0) * t + (p0 * 2.0 - p1 * 5.0 + p2 * 4.0 - p3) * t2 + (p1 * 3.0 - p0 - p2 * 3.0 + p3) * t3)


func _smooth_path(ctrl: PackedVector2Array, step := 0.55) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := ctrl.size()
	if n < 2:
		return ctrl
	for i in range(n - 1):
		var p0 := ctrl[maxi(i - 1, 0)]
		var p1 := ctrl[i]
		var p2 := ctrl[i + 1]
		var p3 := ctrl[mini(i + 2, n - 1)]
		var steps := maxi(2, int(ceil(p1.distance_to(p2) / step)))
		for s in range(steps):
			out.append(_catmull(p0, p1, p2, p3, float(s) / float(steps)))
	out.append(ctrl[n - 1])
	return out


func _dist_to_path(p: Vector2, path: PackedVector2Array) -> float:
	var best_sq := INF
	var px := p.x
	var py := p.y
	for i in range(path.size() - 1):
		var a := path[i]
		var b := path[i + 1]
		var abx := b.x - a.x
		var aby := b.y - a.y
		var len_sq := abx * abx + aby * aby
		var t := clampf(((px - a.x) * abx + (py - a.y) * aby) / (len_sq if len_sq > 0.0001 else 0.0001), 0.0, 1.0)
		var dx := px - (a.x + abx * t)
		var dy := py - (a.y + aby * t)
		var dsq := dx * dx + dy * dy
		if dsq < best_sq:
			best_sq = dsq
	return sqrt(best_sq)


func _within_path_dist(p: Vector2, path: PackedVector2Array, thresh_sq: float) -> bool:
	var px := p.x
	var py := p.y
	for i in range(path.size() - 1):
		var a := path[i]
		var b := path[i + 1]
		var abx := b.x - a.x
		var aby := b.y - a.y
		var len_sq := abx * abx + aby * aby
		var t := clampf(((px - a.x) * abx + (py - a.y) * aby) / (len_sq if len_sq > 0.0001 else 0.0001), 0.0, 1.0)
		var dx := px - (a.x + abx * t)
		var dy := py - (a.y + aby * t)
		if dx * dx + dy * dy < thresh_sq:
			return true
	return false


func _forest_blocked(p: Vector2, road_clear := 5.5, creek_clear := 3.2) -> bool:
	for r: Rect2 in _forest_keepout:
		if r.has_point(p):
			return true
	var px := p.x
	var py := p.y
	for kp: Vector3 in _forest_keepout_pts:
		var dx := px - kp.x
		var dy := py - kp.y
		if dx * dx + dy * dy < kp.z * kp.z:
			return true
	var r_sq := road_clear * road_clear
	for road: PackedVector2Array in _forest_roads:
		if _within_path_dist(p, road, r_sq):
			return true
	if _forest_creek.size() > 1 and _within_path_dist(p, _forest_creek, creek_clear * creek_clear):
		return true
	return false


func _st_vert(st: SurfaceTool, v: Array) -> void:
	# v = [position, normal, uv, color]
	st.set_color(v[3])
	st.set_normal(v[1])
	st.set_uv(v[2])
	st.add_vertex(v[0])


func _st_tri_up(st: SurfaceTool, a: Array, b: Array, c: Array) -> void:
	# Emits the triangle with its front face toward +Y (Godot front faces wind clockwise)
	var pa: Vector3 = a[0]
	var pb: Vector3 = b[0]
	var pc: Vector3 = c[0]
	if (pb - pa).cross(pc - pa).y <= 0.0:
		_st_vert(st, a)
		_st_vert(st, b)
		_st_vert(st, c)
	else:
		_st_vert(st, a)
		_st_vert(st, c)
		_st_vert(st, b)


func _ground_ribbon(parent: Node3D, ctrl: PackedVector2Array, width: float, mat: Material, lift: float, end_fade := 4.0) -> MeshInstance3D:
	# Terrain-hugging decal strip (roads, frozen creek): 9 vertices across, alpha feathered at both edges and ends
	var pts := _smooth_path(ctrl, 0.55)
	var n := pts.size()
	if n < 2:
		return null
	var across := 9
	var total := 0.0
	var dist_at := PackedFloat32Array()
	dist_at.resize(n)
	for i in range(n):
		if i > 0:
			total += pts[i].distance_to(pts[i - 1])
		dist_at[i] = total
	var rows: Array = []
	for i in range(n):
		var tg: Vector2
		if i == 0:
			tg = pts[1] - pts[0]
		elif i == n - 1:
			tg = pts[i] - pts[i - 1]
		else:
			tg = pts[i + 1] - pts[i - 1]
		tg = tg.normalized()
		var side := Vector2(-tg.y, tg.x)
		var end_a := minf(smoothstep(0.0, end_fade, dist_at[i]), smoothstep(0.0, end_fade, total - dist_at[i])) if end_fade > 0.0 else 1.0
		var row: Array = []
		for k in range(across):
			var u := float(k) / float(across - 1)
			var q := pts[i] + side * ((u - 0.5) * width)
			var e := absf(u - 0.5) * 2.0
			var a := (1.0 - smoothstep(0.42, 1.0, e)) * end_a
			row.append([Vector3(q.x, _vis_ground_h(q.x, q.y) + lift, q.y), _snow_normal_at(q.x, q.y), q * 0.22, Color(1.0, 1.0, 1.0, a)])
		rows.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(n - 1):
		var r0: Array = rows[i]
		var r1: Array = rows[i + 1]
		for k in range(across - 1):
			_st_tri_up(st, r0[k], r1[k], r1[k + 1])
			_st_tri_up(st, r0[k], r1[k + 1], r0[k + 1])
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 95.0
	mi.visibility_range_end_margin = 12.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	parent.add_child(mi)
	return mi


func _get_road_mat() -> StandardMaterial3D:
	if _road_mat:
		return _road_mat
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/snow_mud_albedo.jpg")
	m.albedo_color = Color(0.82, 0.80, 0.78, 1.0)
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures/snow_mud_normal.jpg")
	m.normal_scale = 1.15
	m.roughness_texture = load("res://assets/textures/snow_mud_rough.jpg")
	m.roughness = 0.92
	m.ao_enabled = true
	m.ao_texture = load("res://assets/textures/snow_mud_ao.jpg")
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.render_priority = -1
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.set_meta(&"surface", "snow")
	_road_mat = m
	return m


func _get_ice_mat() -> StandardMaterial3D:
	if _ice_mat:
		return _ice_mat
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/snow_pure_albedo.jpg")
	m.albedo_color = Color(0.50, 0.60, 0.68, 1.0)
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures/snow_pure_normal.jpg")
	m.normal_scale = 0.35
	m.roughness = 0.12
	m.metallic_specular = 0.85
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.render_priority = -1
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_ice_mat = m
	return m


func _get_canvas_mat() -> StandardMaterial3D:
	if _canvas_mat == null:
		_canvas_mat = _make_pbr("tactical_cloth", 0.92, 0.0, Color(0.52, 0.50, 0.44), Vector3(1.6, 1.6, 1.6), 1.0, true)
		_canvas_mat.set_meta(&"surface", "plaster")
	return _canvas_mat


func _get_roof_mat() -> StandardMaterial3D:
	# Rusted corrugated iron, world-projected from above so the ribs always run down-slope on ridge-along-X roofs
	if _roof_mat == null:
		_roof_mat = _make_pbr("corrugated_roof", 0.62, 0.55, Color(1.0, 0.97, 0.94), Vector3(0.45, 0.45, 0.45), 1.35, true)
		_roof_mat.set_meta(&"surface", "metal")
	return _roof_mat


# ---- Building kit -----------------------------------------------------------------------------------------------------

func _beam(parent: Node3D, a: Vector3, b: Vector3, w: float, h: float, mat: Material, col := false) -> MeshInstance3D:
	# Box whose long axis runs from a to b (local space of parent)
	var d := b - a
	var ln := d.length()
	if ln < 0.001:
		return null
	var up := Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT
	var mi := _add_box(parent, Vector3.ZERO, Vector3(w, h, ln), mat, Vector3.ZERO, col)
	mi.transform = Transform3D(Basis.looking_at(d / ln, up), (a + b) * 0.5)
	return mi


func _kit_wall(p: Node3D, a: Vector2, b: Vector2, h: float, t: float, mat: Material, openings: Array) -> void:
	# Straight axis-aligned wall from a to b (local XZ) standing on y = -0.05, built from solid segments around
	# openings [[center_from_a, width, sill_y, top_y], ...]. Segments tile the wall plane with no overlap.
	var ln := a.distance_to(b)
	var d := (b - a) / ln
	var along_x := absf(d.x) > 0.5
	var ops := openings.duplicate()
	ops.sort_custom(func(o1, o2): return float(o1[0]) < float(o2[0]))
	var segs: Array = []
	var cur := 0.0
	var y_lo := -0.05
	for o in ops:
		var s0 := float(o[0]) - float(o[1]) * 0.5
		var s1 := float(o[0]) + float(o[1]) * 0.5
		if s0 > cur + 0.001:
			segs.append([cur, s0, y_lo, h])
		if float(o[2]) > 0.001:
			segs.append([s0, s1, y_lo, float(o[2])])
		if float(o[3]) < h - 0.001:
			segs.append([s0, s1, float(o[3]), h])
		cur = s1
	if cur < ln - 0.001:
		segs.append([cur, ln, y_lo, h])
	for s in segs:
		var mid := a + d * ((float(s[0]) + float(s[1])) * 0.5)
		var sl := float(s[1]) - float(s[0])
		var sh := float(s[3]) - float(s[2])
		var sz := Vector3(sl, sh, t) if along_x else Vector3(t, sh, sl)
		_add_box(p, Vector3(mid.x, (float(s[2]) + float(s[3])) * 0.5, mid.y), sz, mat, Vector3.ZERO, true)


func _kit_openings_trim(p: Node3D, a: Vector2, b: Vector2, t: float, openings: Array, trim: Material, glass_skip: Array = []) -> void:
	# Jambs + head lining each opening's reveal (proud of both wall faces by 0.025 m), a projecting sill and a
	# mullioned pane for windows. Jambs stop under the head so no two trim faces share a plane.
	var ln := a.distance_to(b)
	var d := (b - a) / ln
	var along_x := absf(d.x) > 0.5
	var fw := 0.09
	var td := t + 0.05
	var oi := -1
	for o in openings:
		oi += 1
		var c := a + d * float(o[0])
		var w := float(o[1])
		var sill := float(o[2])
		var top := float(o[3])
		var is_door := sill <= 0.001
		var j_lo := (sill + 0.06) if not is_door else -0.05
		var j_hi := top - fw
		for side: float in [-1.0, 1.0]:
			var jc := c + d * (side * (w * 0.5 - fw * 0.5))
			var jh := j_hi - j_lo
			_add_box(p, Vector3(jc.x, (j_lo + j_hi) * 0.5, jc.y), Vector3(fw, jh, td) if along_x else Vector3(td, jh, fw), trim, Vector3.ZERO, true)
		_add_box(p, Vector3(c.x, top - fw * 0.5, c.y), Vector3(w, fw, td) if along_x else Vector3(td, fw, w), trim, Vector3.ZERO, true)
		if is_door:
			# Oak threshold board 1.5 cm proud of the floor so the doorway never shows the plinth or a shared plane
			_add_box(p, Vector3(c.x, -0.0175, c.y), Vector3(w - 2.0 * fw, 0.065, t + 0.06) if along_x else Vector3(t + 0.06, 0.065, w - 2.0 * fw), trim, Vector3.ZERO, true)
			continue
		_add_box(p, Vector3(c.x, sill + 0.03, c.y), Vector3(w + 0.16, 0.06, t + 0.14) if along_x else Vector3(t + 0.14, 0.06, w + 0.16), trim, Vector3.ZERO, true)
		var pw := w - 2.0 * fw
		var ph := (top - fw) - (sill + 0.06)
		var pc := Vector3(c.x, sill + 0.06 + ph * 0.5, c.y)
		if not (oi in glass_skip):
			var pane := _add_box(p, pc, Vector3(pw, ph, 0.012) if along_x else Vector3(0.012, ph, pw), _glass_material("clear"), Vector3.ZERO, false)
			pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mull := _trim_mat("wood_dark")
		_add_box(p, pc, Vector3(0.045, ph, 0.05) if along_x else Vector3(0.05, ph, 0.045), mull, Vector3.ZERO, false)
		_add_box(p, pc, Vector3(pw, 0.045, 0.05) if along_x else Vector3(0.05, 0.045, pw), mull, Vector3.ZERO, false)


func _kit_shell(g: Node3D, W: float, D: float, h: float, t: float, wall_mat: Material, trim: Material, walls: Dictionary, glass_skip: Dictionary = {}) -> void:
	# Rectangular shell centred on the group origin, ridge along local X: gable walls at x = +-W/2 run the full depth,
	# eave walls at z = +-D/2 sit between them. walls = {"n"/"s"/"e"/"w": openings}; offsets run -X -> +X or -Z -> +Z.
	var hx := W * 0.5
	var hz := D * 0.5
	var ez := hz - t * 0.5
	var gx := hx - t * 0.5
	var e_a := -(hx - t)
	var e_b := hx - t
	var specs := [
		["n", Vector2(e_a, -ez), Vector2(e_b, -ez)],
		["s", Vector2(e_a, ez), Vector2(e_b, ez)],
		["w", Vector2(-gx, -hz), Vector2(-gx, hz)],
		["e", Vector2(gx, -hz), Vector2(gx, hz)],
	]
	for sp in specs:
		# Openings are authored at absolute local X (n/s walls) or Z (e/w walls); convert to offsets along the wall
		var ops: Array = []
		var a2: Vector2 = sp[1]
		for o in walls.get(sp[0], []):
			var start := a2.x if (sp[0] == "n" or sp[0] == "s") else a2.y
			ops.append([float(o[0]) - start, o[1], o[2], o[3]])
		_kit_wall(g, sp[1], sp[2], h, t, wall_mat, ops)
		_kit_openings_trim(g, sp[1], sp[2], t, ops, trim, glass_skip.get(sp[0], []))
	# Corner posts, proud of both faces by 0.03 m
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_add_box(g, Vector3(sx * gx, (h - 0.05) * 0.5, sz * ez), Vector3(t + 0.06, h + 0.05, t + 0.06), trim, Vector3.ZERO, true)
	# Top plates: gable plates run the full depth (+0.03), eave plates sit between them
	for sx: float in [-1.0, 1.0]:
		_add_box(g, Vector3(sx * gx, h + 0.08, 0.0), Vector3(t + 0.10, 0.16, D + 0.06), trim, Vector3.ZERO, true)
	var ep_len := (hx - t * 0.5 - (t + 0.10) * 0.5) * 2.0
	for sz: float in [-1.0, 1.0]:
		_add_box(g, Vector3(0.0, h + 0.08, sz * ez), Vector3(ep_len, 0.16, t + 0.10), trim, Vector3.ZERO, true)


func _kit_gable(g: Node3D, x_c: float, D: float, t: float, y_base: float, rise: float, mat: Material) -> void:
	# Solid triangular gable (prism) whose sloped top faces lie exactly on the roof underside planes
	var hz := D * 0.5
	var x0 := x_c - t * 0.5
	var x1 := x_c + t * 0.5
	var pa := [Vector3(0, y_base, -hz), Vector3(0, y_base, hz), Vector3(0, y_base + rise, 0)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad := func(q0: Vector3, q1: Vector3, q2: Vector3, q3: Vector3, nrm: Vector3) -> void:
		_add_oriented_tri(st, q0, Vector2(q0.z + q0.x, -q0.y), nrm, q1, Vector2(q1.z + q1.x, -q1.y), nrm, q2, Vector2(q2.z + q2.x, -q2.y), nrm, nrm)
		_add_oriented_tri(st, q0, Vector2(q0.z + q0.x, -q0.y), nrm, q2, Vector2(q2.z + q2.x, -q2.y), nrm, q3, Vector2(q3.z + q3.x, -q3.y), nrm, nrm)
	for xs: float in [x0, x1]:
		var nrm := Vector3(1, 0, 0) if xs == x1 else Vector3(-1, 0, 0)
		var v0: Vector3 = pa[0] + Vector3(xs, 0, 0)
		var v1: Vector3 = pa[1] + Vector3(xs, 0, 0)
		var v2: Vector3 = pa[2] + Vector3(xs, 0, 0)
		_add_oriented_tri(st, v0, Vector2(v0.z, -v0.y), nrm, v1, Vector2(v1.z, -v1.y), nrm, v2, Vector2(v2.z, -v2.y), nrm, nrm)
	var n_s := Vector3(0.0, hz, rise).normalized()
	var n_n := Vector3(0.0, hz, -rise).normalized()
	quad.call(Vector3(x0, y_base, hz), Vector3(x1, y_base, hz), Vector3(x1, y_base + rise, 0), Vector3(x0, y_base + rise, 0), n_s)
	quad.call(Vector3(x0, y_base, -hz), Vector3(x1, y_base, -hz), Vector3(x1, y_base + rise, 0), Vector3(x0, y_base + rise, 0), n_n)
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	g.add_child(mi)
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.set_meta(&"surface", str(mat.get_meta(&"surface", "wood")) if mat else "wood")
	var cs := CollisionShape3D.new()
	var cps := ConvexPolygonShape3D.new()
	cps.points = PackedVector3Array([
		Vector3(x0, y_base, -hz), Vector3(x0, y_base, hz), Vector3(x0, y_base + rise, 0),
		Vector3(x1, y_base, -hz), Vector3(x1, y_base, hz), Vector3(x1, y_base + rise, 0)])
	cs.shape = cps
	sb.add_child(cs)
	g.add_child(sb)


func _kit_roof(g: Node3D, W: float, D: float, t: float, y_tp: float, tan_th: float, roof_mat: Material, frame_mat: Material,
		gable_mat: Material, ov_e := 0.5, ov_g := 0.45, rafter_step := 0.95, trusses: Array = []) -> float:
	# Gabled roof, ridge along local X: two slope sheets resting on the eave plates, a ridge cap, gable prisms,
	# ridge beam and exposed rafters (optionally full A-frame trusses at the given X stations). Returns ridge underside y.
	var hz := D * 0.5
	var th := atan(tan_th)
	var c := cos(th)
	var s := sin(th)
	var rise := hz * tan_th
	var ridge_y := y_tp + rise
	var rt := 0.09
	var s_len := (hz + ov_e) / c
	var sheet_len := W + ov_g * 2.0
	for side: float in [-1.0, 1.0]:
		var u := Vector3(0.0, -s, side * c)
		var n := Vector3(0.0, c, side * s)
		var ctr := Vector3(0.0, ridge_y, 0.0) + u * (s_len * 0.5) + n * (rt * 0.5)
		var sheet := _add_box(g, ctr, Vector3(sheet_len, rt, s_len), roof_mat, Vector3(side * th, 0.0, 0.0), true)
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		# Fascia board along the eave edge
		var eave_pt := Vector3(0.0, ridge_y, 0.0) + u * s_len
		_add_box(g, eave_pt + n * (rt * 0.5) + u * 0.02, Vector3(sheet_len, 0.20, 0.04), frame_mat, Vector3(side * th, 0.0, 0.0), false)
	var cap_w := minf(0.26, (rt / maxf(s, 0.2)) * 1.6)
	_add_box(g, Vector3(0.0, ridge_y + 0.10, 0.0), Vector3(sheet_len + 0.04, 0.20, cap_w), _trim_mat("galvanized"), Vector3.ZERO, false)
	for sx: float in [-1.0, 1.0]:
		_kit_gable(g, sx * (W * 0.5 - t * 0.5), D, t, y_tp, rise, gable_mat)
	# Ridge beam, embedded 0.03 m into both gables
	_add_box(g, Vector3(0.0, ridge_y - 0.005 - 0.11, 0.0), Vector3(W - 2.0 * t + 0.06, 0.22, 0.14), frame_mat, Vector3.ZERO, false)
	var off := (0.005 + 0.08) / c
	var x := -(W * 0.5 - t) + 0.35
	while x <= (W * 0.5 - t) - 0.35 + 0.001:
		var near_truss := false
		for tx0: float in trusses:
			if absf(x - tx0) < 0.32:
				near_truss = true
		for side: float in ([] if near_truss else [-1.0, 1.0]):
			var za := side * 0.07
			var zb := side * (hz - t + 0.04)
			var ya := y_tp + (hz - absf(za)) * tan_th - off
			var yb := y_tp + (hz - absf(zb)) * tan_th - off
			_beam(g, Vector3(x, ya, za), Vector3(x, yb, zb), 0.08, 0.16, frame_mat)
		x += rafter_step
	for tx: float in trusses:
		# Tie beam bedded into both eave walls just under the plates, king post, and two raking struts
		_add_box(g, Vector3(tx, y_tp - 0.28, 0.0), Vector3(0.20, 0.24, D - 2.0 * t + 0.16), frame_mat, Vector3.ZERO, false)
		var kp_top := ridge_y - 0.005 - 0.22
		var kp_bot := y_tp - 0.16
		_add_box(g, Vector3(tx, (kp_top + kp_bot) * 0.5, 0.0), Vector3(0.18, kp_top - kp_bot, 0.18), frame_mat, Vector3.ZERO, false)
		for side: float in [-1.0, 1.0]:
			var zm := side * (hz - t) * 0.55
			var ym := y_tp + (hz - absf(zm)) * tan_th - (0.005 + 0.2) / c
			_beam(g, Vector3(tx, kp_bot + 0.45, side * 0.08), Vector3(tx, ym, zm), 0.14, 0.14, frame_mat)
			var zr := side * (hz - t + 0.04)
			var zr0 := side * 0.09
			var yr0 := y_tp + (hz - absf(zr0)) * tan_th - (0.005 + 0.11) / c
			var yr1 := y_tp + (hz - absf(zr)) * tan_th - (0.005 + 0.11) / c
			_beam(g, Vector3(tx, yr0, zr0), Vector3(tx, yr1, zr), 0.16, 0.22, frame_mat)
	return ridge_y


func _kit_door_leaves(g: Node3D, c2: Vector2, along: Vector2, inward: Vector2, clear_w: float, clear_h: float, t: float, double := true) -> void:
	# Ward-door leaves swung fully open and parked flat against the inner wall face beside the opening
	if not _has_prop("ward_door"):
		return
	var leaves: Array = [[-1.0, clear_w * 0.5], [1.0, clear_w * 0.5]] if double else [[1.0, clear_w]]
	for lf in leaves:
		var sgn: float = lf[0]
		var lw: float = lf[1]
		var hinge := c2 + along * (sgn * clear_w * 0.5) + inward * (t * 0.5 + 0.115)
		var x_axis := Vector3(along.x * sgn, 0.0, along.y * sgn)
		var bas := Basis(x_axis, Vector3.UP, x_axis.cross(Vector3.UP))
		var piv := Node3D.new()
		piv.transform = Transform3D(bas, Vector3(hinge.x, 0.0, hinge.y))
		g.add_child(piv)
		var leaf := _add_glb(piv, "ward_door", Vector3.ZERO, Vector3.ZERO, Vector3(lw / 1.21, clear_h / 2.23, 1.0))
		_strip_glb_collision(leaf)
		_add_blocker(piv, Vector3(lw * 0.5, clear_h * 0.5, 0.0), Vector3(lw, clear_h, 0.12))


func _kit_stairs(g: Node3D, top: Vector3, dir: Vector2, width: float, ground_local: float, mat: Material, stringer: Material) -> float:
	# Solid timber steps from a landing edge `top` (local, y = tread height) down `dir` to the ground, plus an
	# invisible ramp collider through the nosings so feet and navigation glide over them. Returns the run length.
	var rise := top.y - ground_local
	if rise <= 0.06:
		return 0.0
	var n := maxi(1, int(ceil(rise / 0.19)))
	var r := rise / float(n)
	var run := 0.29
	var side := Vector2(-dir.y, dir.x)
	var along_x := absf(dir.x) > 0.5
	for i in range(n - 1):
		var tread_y := top.y - float(i + 1) * r
		var mid2 := Vector2(top.x, top.z) + dir * (run * (float(i) + 0.5))
		var block_h := tread_y - (ground_local - 0.35)
		_add_box(g, Vector3(mid2.x, tread_y - block_h * 0.5, mid2.y), Vector3(run, block_h, width) if along_x else Vector3(width, block_h, run), mat, Vector3.ZERO, false)
	var total_run := run * float(n)
	for sd: float in [-1.0, 1.0]:
		var s0 := Vector2(top.x, top.z) + side * (sd * (width * 0.5 + 0.035))
		_beam(g, Vector3(s0.x, top.y - 0.08, s0.y), Vector3(s0.x + dir.x * total_run, ground_local - 0.12, s0.y + dir.y * total_run), 0.07, 0.26, stringer)
	var a := Vector3(top.x, top.y - 0.02, top.z)
	var b := Vector3(top.x + dir.x * total_run, ground_local - 0.02, top.z + dir.y * total_run)
	var ramp := _beam(g, a + Vector3(0, -0.06, 0), b + Vector3(0, -0.06, 0), width, 0.12, mat, true)
	ramp.visible = false
	return total_run


func _kit_railing(g: Node3D, a: Vector3, b: Vector3, h: float, mat: Material, post_mat: Material) -> void:
	# Porch/deck railing: top + bottom rail, square balusters every 0.16 m, one collider for the run
	var d := b - a
	var ln := d.length()
	if ln < 0.2:
		return
	_beam(g, a + Vector3(0, h - 0.045, 0), b + Vector3(0, h - 0.045, 0), 0.07, 0.09, post_mat)
	_beam(g, a + Vector3(0, 0.12, 0), b + Vector3(0, 0.12, 0), 0.06, 0.06, post_mat)
	var xfs: Array[Transform3D] = []
	var k := 0.16
	while k < ln - 0.08:
		var p := a + d * (k / ln) + Vector3(0, (h - 0.09 + 0.15) * 0.5, 0)
		xfs.append(Transform3D(Basis.IDENTITY, p))
		k += 0.16
	_add_box_multimesh(g, xfs, Vector3(0.045, h - 0.09 - 0.15, 0.045), mat, false)
	var blk := _beam(g, a + Vector3(0, h * 0.5, 0), b + Vector3(0, h * 0.5, 0), 0.10, h, mat, true)
	blk.visible = false


func _hearth_fire(parent: Node3D, pos: Vector3, key_energy := 2.4, rng := 7.5, out_dir := Vector3(0.0, 0.0, 1.0), with_logs := true) -> void:
	# Glowing coal bed + two charred logs; the flickering hearth light is the room's key light on every renderer
	var coal := StandardMaterial3D.new()
	coal.albedo_color = Color(0.09, 0.05, 0.03)
	coal.roughness = 0.9
	coal.emission_enabled = true
	coal.emission = Color(1.0, 0.36, 0.08)
	coal.emission_texture = load("res://assets/textures/mud_rocks_albedo.jpg")
	coal.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	coal.emission_energy_multiplier = 3.2
	coal.uv1_triplanar = true
	coal.uv1_scale = Vector3(2.2, 2.2, 2.2)
	var bed := _add_box(parent, pos + Vector3(0.0, 0.03, 0.0), Vector3(0.78, 0.06, 0.42), coal, Vector3.ZERO, false)
	bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if with_logs and _has_prop("fallen_log"):
		_add_glb(parent, "fallen_log", pos + Vector3(0.0, 0.055, -0.06), Vector3(0.0, 0.18, 0.0), Vector3(0.30, 0.55, 0.55), Vector3.ZERO, _trim_mat("charred"))
		_add_glb(parent, "fallen_log", pos + Vector3(0.02, 0.10, 0.07), Vector3(0.0, -0.32, 0.12), Vector3(0.27, 0.5, 0.5), Vector3.ZERO, _trim_mat("charred"))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.52, 0.20)
	l.light_energy = key_energy
	l.omni_range = rng
	l.omni_attenuation = 1.6
	l.shadow_enabled = false
	l.light_volumetric_fog_energy = 0.35
	l.set_meta("keep_vol_fog", true)
	l.position = pos + Vector3(0.0, 0.45, 0.0) + out_dir * 0.35
	_tag_dynamic(l)
	parent.add_child(l)
	var fl := DestructibleProp.Flicker.new()
	fl.amount = 0.32
	fl.speed = 7.5
	fl.lights.append(l)
	fl.mats.append(coal)
	parent.add_child(fl)


func _lantern_post(parent: Node3D, p2: Vector2, arm_yaw: float, lit := true) -> void:
	# Trail lantern: timber post + arm with a hanging oil lantern. Real light on desktop, emissive glow everywhere.
	var gy := _snow_height_at(p2.x, p2.y)
	var root := Node3D.new()
	root.position = Vector3(p2.x, gy, p2.y)
	root.rotation.y = arm_yaw
	parent.add_child(root)
	_add_box(root, Vector3(0.0, 1.30, 0.0), Vector3(0.16, 3.2, 0.16), mats["timber"], Vector3.ZERO, true)
	_add_box(root, Vector3(0.34, 2.62, 0.0), Vector3(0.78, 0.10, 0.10), mats["timber"], Vector3.ZERO, false)
	_beam(root, Vector3(0.07, 2.20, 0.0), Vector3(0.42, 2.57, 0.0), 0.06, 0.06, mats["timber"])
	_cyl(root, Vector3(0.62, 2.47, 0.0), 0.006, 0.20, _trim_mat("iron_dark"), Basis.IDENTITY, 6)
	if _has_prop("wooden_lantern"):
		_add_glb(root, "wooden_lantern", Vector3(0.62, 1.79, 0.0), Vector3.ZERO, Vector3.ONE * 1.1)
	var bulb := MeshInstance3D.new()
	var bsm := SphereMesh.new()
	bsm.radius = 0.045
	bsm.height = 0.09
	bulb.mesh = bsm
	bulb.material_override = mats["bulb_warm"]
	bulb.position = Vector3(0.62, 2.02, 0.0)
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(bulb)
	if lit and _light_spill_ok():
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.70, 0.36)
		l.light_energy = 2.1
		l.omni_range = 7.5
		l.omni_attenuation = 1.5
		l.shadow_enabled = false
		l.light_volumetric_fog_energy = 0.6
		l.set_meta("keep_vol_fog", true)
		l.position = Vector3(0.62, 1.95, 0.25)
		_tag_dynamic(l)
		root.add_child(l)
		var fl := DestructibleProp.Flicker.new()
		fl.amount = 0.12
		fl.speed = 5.0
		fl.lights.append(l)
		root.add_child(fl)
	_forest_keepout_pts.append(Vector3(p2.x, p2.y, 2.2))


func _signpost(parent: Node3D, p2: Vector2, entries: Array) -> void:
	# Fingerpost: one painted plank per destination [label, world target xz], each pointing at its target
	var gy := _snow_height_at(p2.x, p2.y)
	var root := Node3D.new()
	root.position = Vector3(p2.x, gy, p2.y)
	parent.add_child(root)
	_add_box(root, Vector3(0.0, 1.25, 0.0), Vector3(0.14, 3.1, 0.14), mats["timber"], Vector3.ZERO, true)
	_add_box(root, Vector3(0.0, 2.84, 0.0), Vector3(0.20, 0.06, 0.20), _trim_mat("wood_dark"), Vector3.ZERO, false)
	var paint := Color(0.86, 0.83, 0.74)
	var y := 2.55
	for e in entries:
		var tgt: Vector2 = e[1]
		var dv := (tgt - p2).normalized()
		var arm := Node3D.new()
		arm.position = Vector3(0.0, y, 0.0)
		arm.rotation.y = atan2(-dv.y, dv.x)
		root.add_child(arm)
		_add_box(arm, Vector3(0.66, 0.0, 0.0), Vector3(1.16, 0.20, 0.035), _trim_mat("wood_dark"), Vector3.ZERO, false)
		var txt := str(e[0])
		var lf := _sign_label(arm, txt + "  >", Vector3(0.66, 0.0, 0.024), 1.02, 0.0024, paint, 44)
		lf.shaded = true
		var lb := _sign_label(arm, "<  " + txt, Vector3(0.66, 0.0, -0.024), 1.02, 0.0024, paint, 44)
		lb.rotation.y = PI
		lb.shaded = true
		y -= 0.30
	_forest_keepout_pts.append(Vector3(p2.x, p2.y, 2.0))


func _split_rail_fence(parent: Node3D, pts: PackedVector2Array) -> void:
	# Post-and-rail fence following the snow: posts every <= 2.5 m, two rails per bay, one collider per bay
	var path := _smooth_path(pts, 2.4)
	var rail_mat: Material = mats["bark"]
	for i in range(path.size()):
		var p := path[i]
		var gy := _snow_height_at(p.x, p.y)
		_add_box(parent, Vector3(p.x, gy + 0.40, p.y), Vector3(0.15, 1.45, 0.15), mats["timber"], Vector3(0.0, float(i) * 0.7, 0.0), false)
		if i == 0:
			continue
		var q := path[i - 1]
		var gq := _snow_height_at(q.x, q.y)
		for ry: float in [0.42, 0.92]:
			_beam(parent, Vector3(q.x, gq + ry, q.y), Vector3(p.x, gy + ry + 0.02, p.y), 0.09, 0.11, rail_mat)
		var blk := _beam(parent, Vector3(q.x, gq + 0.6, q.y), Vector3(p.x, gy + 0.6, p.y), 0.12, 1.2, rail_mat, true)
		blk.visible = false


func _add_glb_forest_chunks(parent: Node3D, key: String, xfs: Array[Transform3D], cell: float, vis_end: float, lod_bias := 1.0) -> void:
	# Large-cell MultiMesh chunks for the open forest (few draw calls, per-chunk LOD and distance fade)
	if xfs.is_empty() or not _has_prop(key):
		return
	if (not glbs.has(key) or glbs[key] == null) and not _outdoor_hydrated and _DEFERRED_OUTDOOR_GLBS.has(key):
		_deferred_outdoor_queue.append({"type": "forest", "parent": parent, "key": key, "xfs": xfs.duplicate(), "cell": cell, "vis_end": vis_end, "lod_bias": lod_bias})
		return
	var cells := {}
	for xf in xfs:
		var ck := Vector2i(int(floor(xf.origin.x / cell)), int(floor(xf.origin.z / cell)))
		if not cells.has(ck):
			var arr: Array[Transform3D] = []
			cells[ck] = arr
		(cells[ck] as Array[Transform3D]).append(xf)
	for ck in cells.keys():
		var chunk: Array[Transform3D] = cells[ck]
		var mmis: Array[MultiMeshInstance3D] = []
		_add_glb_multimesh(parent, key, chunk, null, lod_bias, mmis)
		for mmi in mmis:
			mmi.visibility_range_end = vis_end
			mmi.visibility_range_end_margin = 12.0
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


func _path_point(path: PackedVector2Array, d: float) -> Array:
	# [point, unit tangent] at arc length d along a polyline
	var acc := 0.0
	for i in range(path.size() - 1):
		var seg := path[i].distance_to(path[i + 1])
		if acc + seg >= d or i == path.size() - 2:
			var t := clampf((d - acc) / maxf(seg, 0.0001), 0.0, 1.0)
			return [path[i].lerp(path[i + 1], t), (path[i + 1] - path[i]).normalized()]
		acc += seg
	return [path[0], Vector2(1, 0)]


func _forest_road_or_creek(p: Vector2) -> bool:
	for road: PackedVector2Array in _forest_roads:
		if _dist_to_path(p, road) < 4.5:
			return true
	return _forest_creek.size() > 1 and _dist_to_path(p, _forest_creek) < 3.0


func _plan_forest_layout() -> void:
	# Roads, creek and clearings are planned before any trees are placed (the courtyard's legacy horizon rows are
	# filtered against them too, so no trunk ever stands in a road, the creek or a building)
	if not _forest_roads.is_empty():
		return
	var main := PackedVector2Array()
	var zz := -106.0
	while zz >= -152.0:
		main.append(Vector2(-1.4 * sin(zz * 0.14), zz))
		zz -= 3.0
	_forest_roads.append(main)
	# West logging road to the Caretaker's farmhouse porch, east road to the Ranger outpost ramp
	_forest_roads.append(_smooth_path(PackedVector2Array([Vector2(-1.2, -127.0), Vector2(-7.0, -128.6), Vector2(-14.0, -126.4),
		Vector2(-20.0, -121.8), Vector2(-24.5, -118.6), Vector2(-28.6, -117.4)]), 1.5))
	_forest_roads.append(_smooth_path(PackedVector2Array([Vector2(1.2, -131.0), Vector2(7.5, -133.0), Vector2(15.0, -131.2),
		Vector2(21.0, -127.6), Vector2(27.6, -126.0)]), 1.5))
	# Branch before the barn's south doors, skirt the east gable, then rejoin the north axis.
	_forest_roads.append(_smooth_path(PackedVector2Array([Vector2(0, -143), Vector2(9, -148),
		Vector2(17, -156), Vector2(16, -169), Vector2(7, -178), Vector2(0, -185), Vector2(0, -189)]), 1.0))
	_forest_creek = _smooth_path(PackedVector2Array([Vector2(-31.0, -67.0), Vector2(-33.5, -82.0), Vector2(-32.0, -96.0),
		Vector2(-27.0, -109.0), Vector2(-21.5, -120.5), Vector2(-23.5, -134.0), Vector2(-29.0, -148.0),
		Vector2(-34.0, -162.0), Vector2(-37.5, -176.0), Vector2(-40.0, -195.0)]), 1.5)
	_forest_keepout.append(Rect2(-52.0, -129.0, 28.0, 22.0))   # farmhouse, porch, stoop, yard
	_forest_keepout.append(Rect2(23.0, -136.0, 30.0, 20.0))    # ranger outpost, deck, ramp, landing
	_forest_keepout.append(Rect2(-17.0, -174.0, 34.0, 28.0))   # logging barn clearing
	_forest_keepout.append(Rect2(-48.0, -138.0, 20.0, 12.0))   # farmhouse paddock
	_forest_keepout.append(Rect2(-30.0, -114.0, 60.0, 48.0))   # authored sawmill / logging yard


func _build_expanded_forest() -> void:
	_plan_forest_layout()
	var g := Node3D.new()
	g.name = "NorthForest"
	forest_group = g
	add_child(g)
	var low := OS.has_feature("web") or _is_compat_renderer()
	if not low:
		_add_reflection_probe(g, Vector3(0.0, 6.0, -140.0), Vector3(150.0, 16.0, 104.0), false, 0.95)

	# ---- Boundary: invisible walls behind a dense rim of trees, and the sawmill palisade carried out to both edges
	_add_box(g, Vector3(-75.0, 3.0, -127.25), Vector3(1.0, 8.0, 123.5), mats["timber"]).visible = false
	_add_box(g, Vector3(75.0, 3.0, -127.25), Vector3(1.0, 8.0, 123.5), mats["timber"]).visible = false
	for side: float in [-1.0, 1.0]:
		_add_blocker(g, Vector3(side * 40.75, 3.0, -189.0), Vector3(69.5, 8.0, 1.0))
	for seg in [[-75.5, -43.0], [28.0, 75.5]]:
		var x0: float = seg[0]
		var x1: float = seg[1]
		_add_box(g, Vector3((x0 + x1) * 0.5, 1.15, -66.0), Vector3(x1 - x0, 3.1, 0.28), mats["timber"])
		var px := x0 + 4.0
		while px < x1 - 1.0:
			_add_box(g, Vector3(px, 1.35, -66.0), Vector3(0.34, 3.5, 0.34), mats["timber"], Vector3.ZERO, false)
			px += 8.0

	# ---- Spawn ring in the deep woods (joins the sawmill spawns, so it unlocks with the Sawmill gate)
	forest_spawn_points.clear()
	for sp2: Vector2 in [Vector2(-20.0, -146.5), Vector2(16.5, -149.0), Vector2(-21.0, -173.0), Vector2(22.0, -175.0),
			Vector2(0.0, -181.0), Vector2(-56.0, -98.0), Vector2(56.0, -100.0), Vector2(-61.0, -148.0), Vector2(61.0, -158.0),
			Vector2(-28.0, -184.0), Vector2(37.0, -183.0), Vector2(-54.0, -131.0), Vector2(53.0, -140.0)]:
		forest_spawn_points.append(Vector3(sp2.x, _snow_height_at(sp2.x, sp2.y) + 0.1, sp2.y))
		_forest_keepout_pts.append(Vector3(sp2.x, sp2.y, 3.6))
	for fsp: Vector3 in forest_spawn_points:
		sawmill_spawn_points.append(fsp)

	# ---- Roads and the frozen creek (terrain-hugging feathered strips; the main road is the shader's own track)
	_ground_ribbon(g, _forest_roads[1], 5.0, _get_road_mat(), 0.07 if low else 0.045, 5.0)
	_ground_ribbon(g, _forest_roads[2], 5.0, _get_road_mat(), 0.07 if low else 0.045, 5.0)
	_ground_ribbon(g, _forest_roads[3], 6.0, _get_road_mat(), 0.07 if low else 0.045, 2.0)
	for sign_pos: Vector2 in [Vector2(3, -141), Vector2(19, -161), Vector2(7, -182)]:
		_signpost(g, sign_pos, [["DEADLINE PLAZA", Vector2(16, -157) if sign_pos.y > -150 else Vector2(0, -193)]])
	_ground_ribbon(g, _forest_creek, 3.2, _get_ice_mat(), 0.06 if low else 0.035, 6.0)
	# Footbridge where the farm road crosses the creek
	var best_d := INF
	var cross := Vector2.ZERO
	var cross_dir := Vector2(1, 0)
	var wroad: PackedVector2Array = _forest_roads[1]
	for i in range(wroad.size() - 1):
		var dd := _dist_to_path(wroad[i], _forest_creek)
		if dd < best_d:
			best_d = dd
			cross = wroad[i]
			cross_dir = (wroad[i + 1] - wroad[i]).normalized()
	if best_d < 2.0:
		_footbridge(g, cross, cross_dir)
		_forest_keepout_pts.append(Vector3(cross.x, cross.y, 6.0))

	# ---- Signposts and lantern trails
	_signpost(g, Vector2(3.6, -121.5), [["CARETAKER'S FARM", Vector2(FARMHOUSE_C.x, FARMHOUSE_C.z)], ["RANGER STATION", Vector2(RANGER_C.x, RANGER_C.z)],
		["LOGGING BARN", Vector2(BARN_C.x, BARN_C.z)], ["SAWMILL - ASYLUM", Vector2(0.0, -90.0)]])
	_signpost(g, Vector2(-17.0, -129.4), [["CARETAKER'S FARM", Vector2(FARMHOUSE_C.x, FARMHOUSE_C.z)], ["LOGGING ROAD", Vector2(0.0, -126.0)]])
	var lamp_spots: Array = []
	for rd in [[1, [7.0, 17.0, 27.0]], [2, [6.0, 15.0, 24.0]]]:
		var path: PackedVector2Array = _forest_roads[int(rd[0])]
		var k := 0
		for dist: float in rd[1]:
			var pp: Array = _path_point(path, dist)
			var tg: Vector2 = pp[1]
			var side := Vector2(-tg.y, tg.x) * (3.4 if k % 2 == 0 else -3.4)
			lamp_spots.append([pp[0] + side, atan2(side.y, -side.x)])
			k += 1
	for zl: float in [-133.0, -143.0]:
		var mx := -1.4 * sin(zl * 0.14)
		lamp_spots.append([Vector2(mx + 3.6, zl), PI])
	lamp_spots.append([Vector2(-3.9, -150.6), 0.0])
	lamp_spots.append([Vector2(3.9, -150.6), PI])
	for ls in lamp_spots:
		_lantern_post(g, ls[0], float(ls[1]), true)

	# ---- Split-rail fences: farm paddock, the ranger road verge and the barn yard
	_split_rail_fence(g, PackedVector2Array([Vector2(-46.5, -124.6), Vector2(-47.0, -130.5), Vector2(-46.0, -136.6), Vector2(-38.0, -137.2), Vector2(-30.2, -136.0), Vector2(-29.6, -130.0)]))
	var eroad: PackedVector2Array = _forest_roads[2]
	var verge := PackedVector2Array()
	var dv := 9.0
	while dv <= 21.0:
		var vp: Array = _path_point(eroad, dv)
		var vt: Vector2 = vp[1]
		verge.append(vp[0] + Vector2(-vt.y, vt.x) * 3.6)
		dv += 3.0
	_split_rail_fence(g, verge)
	_split_rail_fence(g, PackedVector2Array([Vector2(-15.0, -150.5), Vector2(-15.5, -158.0), Vector2(-14.5, -166.0)]))

	# ---- Granite boulder clusters, fallen timber, undergrowth (keep static colliders identical across renderers so WebGL2 uses baked navmesh!)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77031
	for cc: Vector2 in [Vector2(-58.0, -90.0), Vector2(50.0, -86.0), Vector2(-62.0, -141.0), Vector2(60.0, -151.0),
			Vector2(-14.0, -182.0), Vector2(28.0, -181.0), Vector2(-50.0, -168.0), Vector2(46.0, -108.0), Vector2(14.0, -141.0)]:
		for _b in range(4):
			var bp := cc + Vector2(rng.randf_range(-3.2, 3.2), rng.randf_range(-3.2, 3.2))
			var bs := rng.randf_range(0.9, 2.1)
			var yaw := rng.randf_range(0.0, TAU)
			if _forest_blocked(bp, 4.5, 3.0):
				continue
			var bn := _add_glb(g, "rubble_boulder", Vector3(bp.x, _snow_height_at(bp.x, bp.y) - 0.12 * bs, bp.y), Vector3(0.0, yaw, 0.0), Vector3.ONE * bs, Vector3(0.92, 0.80, 1.36))
			_set_vis_range(bn, 62.0 if low else 90.0)
			_forest_keepout_pts.append(Vector3(bp.x, bp.y, 1.2 * bs))
	var log_n := 0
	var tries := 0
	while log_n < 12 and tries < 200:
		tries += 1
		var lp := Vector2(rng.randf_range(-70.0, 70.0), rng.randf_range(-184.0, -70.0))
		if _forest_blocked(lp, 5.0, 3.0):
			continue
		var lyaw := rng.randf_range(0.0, TAU)
		var ls2 := rng.randf_range(1.0, 1.45)
		var ln := _add_glb(g, "fallen_log", Vector3(lp.x, _snow_height_at(lp.x, lp.y) - 0.04, lp.y), Vector3(0.0, lyaw, rng.randf_range(-0.03, 0.03)), Vector3.ONE * ls2, Vector3(2.7, 0.25, 0.24))
		_set_vis_range(ln, 58.0 if low else 80.0)
		_forest_keepout_pts.append(Vector3(lp.x, lp.y, 1.6 * ls2))
		log_n += 1

	# ---- Groves: jittered grid over the new valley plus a dense rim outside the walls
	var spacing := 6.4
	var fir: Array[Transform3D] = []
	var young: Array[Transform3D] = []
	var pines: Array[Transform3D] = []
	var trunks := StaticBody3D.new()
	trunks.name = "ForestTrunks"
	trunks.collision_layer = 1
	trunks.set_meta(&"surface", "wood")
	g.add_child(trunks)
	var nx := int(176.0 / spacing)
	var nz := int(180.0 / spacing)
	for zi in range(nz):
		for xi in range(nx):
			var px := -88.0 + (float(xi) + 0.5) * spacing + rng.randf_range(-0.4, 0.4) * spacing
			var pz := -27.5 - (float(zi) + 0.5) * spacing + rng.randf_range(-0.4, 0.4) * spacing
			var keep_roll := rng.randf()
			var sp_roll := rng.randf()
			var s_roll := rng.randf()
			var yaw := rng.randf_range(0.0, TAU)
			if pz < -186.0 and absf(px) < 32.0:
				continue # Plaza apron and skylights replace this section of the backdrop forest.
			if pz < -207.0 or absf(px) > 87.0:
				continue
			if pz > -66.0 and px > -46.0 and px < 31.0:
				continue # the walled courtyard keeps its authored planting
			var playable := absf(px) < FOREST_HALF_X - 0.6 and pz > FOREST_NORTH_Z + 0.6 and pz < -66.8
			var p2 := Vector2(px, pz)
			if playable and _forest_blocked(p2):
				continue
			if not playable and absf(px) < FOREST_HALF_X + 0.8 and pz > FOREST_NORTH_Z - 0.8 and pz < -65.0:
				continue # never straddle the boundary wall
			if keep_roll > (0.80 if playable else (0.55 if low else 0.93)):
				continue
			var ground := _snow_height_at(px, pz)
			var y := minf(_vis_ground_h(px, pz), ground) - 0.24
			var scl: float
			var target: Array[Transform3D]
			var trunk_r := 0.0
			var fir_w := 0.58 if playable else 0.76
			if sp_roll < fir_w:
				scl = lerpf(0.95, 1.5, s_roll) if playable else lerpf(1.2, 1.75, s_roll)
				target = fir
				trunk_r = 0.24 * scl
			elif sp_roll < fir_w + 0.22:
				# Replace the detached branch stack with an intact, lower-crowned Scots pine.
				var growth := lerpf(1.0, 1.6, s_roll)
				trunk_r = 0.20 * growth
				scl = 3.0 * growth
				# The lowest bark vertex is 8.4 cm above the model origin before scaling.
				y -= 0.105 * scl
				target = pines
			else:
				scl = lerpf(0.8, 1.5, s_roll)
				target = young
			target.append(Transform3D(Basis.from_euler(Vector3(0.0, yaw, 0.0)).scaled(Vector3.ONE * scl), Vector3(px, y, pz)))
			if playable and trunk_r > 0.0:
				var cs := CollisionShape3D.new()
				var cyl := CylinderShape3D.new()
				cyl.radius = trunk_r
				cyl.height = 6.0
				cs.shape = cyl
				# Collision and the saved navigation fingerprint use the renderer-independent heightfield.
				cs.position = Vector3(px, ground + 2.82, pz)
				trunks.add_child(cs)
	var cell := 26.0 if low else 22.0
	var vis_end := 60.0 if low else 72.0
	var bias := 0.55 if low else 0.55
	_add_glb_forest_chunks(g, "fir_tree", fir, cell, vis_end, bias)
	_add_glb_forest_chunks(g, "winter_pine", pines, cell, vis_end, bias)
	_add_glb_forest_chunks(g, "young_fir", young, cell, vis_end * 0.8, bias)

	# Undergrowth clumps and creek-bank stones (visual only, faded early)
	var grass: Array[Transform3D] = []
	var ferns: Array[Transform3D] = []
	var stones: Array[Transform3D] = []
	for _u in range(150 if not low else 60):
		var up := Vector2(rng.randf_range(-72.0, 72.0), rng.randf_range(-186.0, -68.0))
		var u_s := rng.randf_range(0.55, 1.15)
		var u_y := rng.randf_range(0.0, TAU)
		var pick := rng.randf()
		if _forest_blocked(up, 3.2, 2.2):
			continue
		var uxf := Transform3D(Basis.from_euler(Vector3(0.0, u_y, 0.0)).scaled(Vector3.ONE * u_s), Vector3(up.x, _snow_height_at(up.x, up.y) - 0.04, up.y))
		if pick < 0.55:
			grass.append(uxf)
		else:
			ferns.append(uxf)
	var cdist := 4.0
	var clen := 0.0
	for i in range(_forest_creek.size() - 1):
		clen += _forest_creek[i].distance_to(_forest_creek[i + 1])
	while cdist < clen - 4.0:
		var cp: Array = _path_point(_forest_creek, cdist)
		var ct: Vector2 = cp[1]
		var sd := 1.0 if rng.randf() < 0.5 else -1.0
		var sp := (cp[0] as Vector2) + Vector2(-ct.y, ct.x) * sd * rng.randf_range(1.8, 2.5)
		var ss := rng.randf_range(0.22, 0.46)
		if sp.distance_to(cross) > 5.0:
			stones.append(Transform3D(Basis.from_euler(Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)).scaled(Vector3.ONE * ss), Vector3(sp.x, _snow_height_at(sp.x, sp.y) - 0.10 * ss, sp.y)))
		cdist += rng.randf_range(2.6, 4.4) * (1.6 if low else 1.0)
	_add_glb_forest_chunks(g, "winter_grass", grass, cell, 42.0, 0.85)
	_add_glb_forest_chunks(g, "undergrowth_fern", ferns, cell, 42.0, 0.85)
	_add_glb_forest_chunks(g, "rubble_boulder", stones, cell, 60.0, 0.85)

	# Cold moon-fill over the new clearings so the valley reads at night without a flashlight
	for fill in [[Vector3(-30.0, 9.0, -120.0), 24.0], [Vector3(30.0, 9.0, -128.0), 24.0], [Vector3(0.0, 10.0, -160.0), 26.0]]:
		var fl := OmniLight3D.new()
		fl.light_color = Color(0.52, 0.62, 0.82)
		fl.light_energy = 0.55
		fl.omni_range = float(fill[1])
		fl.omni_attenuation = 1.3
		fl.light_specular = 0.08
		fl.shadow_enabled = false
		fl.light_volumetric_fog_energy = 0.0
		fl.position = fill[0]
		fl.set_meta("base_energy", 0.55)
		outdoor_fill_lights.append(fl)
		g.add_child(fl)


const WEB_FOREST_CLUTTER_RANGE := 72.0
const WEB_FOREST_CLUTTER_RANGE_DAY := 110.0
const WEB_FOREST_CLUTTER_MAX_EXTENT := 6.0
var _web_forest_clutter: Array[GeometryInstance3D] = []


## WebGL2 only: every small, non-emissive North Forest mesh without its own range (fence posts and rails, lantern
## posts, signposts, footbridge parts, boulders, fallen logs) stops drawing past 72 m. Night fog has swallowed them
## well before that, and the forest otherwise submits a few hundred individual draws from anywhere in the valley.
## Buildings, the boundary palisade, roads and the creek are larger than the size cap and never touched; tree,
## grass and stone MultiMesh chunks keep their own (already shorter) web ranges. Desktop is unchanged.
func _web_cull_forest_clutter() -> void:
	if not OS.has_feature("web") or forest_group == null or not is_instance_valid(forest_group):
		return
	_web_forest_clutter.clear()
	for c in forest_group.find_children("*", "GeometryInstance3D", true, false):
		var gi := c as GeometryInstance3D
		if gi == null or gi is MultiMeshInstance3D or not gi.visible:
			continue
		if gi.visibility_range_end > 0.0 and gi.visibility_range_end <= WEB_FOREST_CLUTTER_RANGE:
			continue
		var bm := gi.material_override as BaseMaterial3D
		if bm != null and WebMaterialCanon.emits(bm):
			continue # lantern bulbs stay visible as distant wayfinding glints
		var ext := gi.get_aabb().size * gi.global_transform.basis.get_scale()
		if maxf(ext.x, maxf(ext.y, ext.z)) > WEB_FOREST_CLUTTER_MAX_EXTENT:
			continue
		gi.visibility_range_end = WEB_FOREST_CLUTTER_RANGE_DAY if daylight_mode else WEB_FOREST_CLUTTER_RANGE
		gi.visibility_range_end_margin = 8.0
		gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		_web_forest_clutter.append(gi)


func _set_vis_range(n: Node, vis_end: float) -> void:
	if n == null:
		return
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		mi.visibility_range_end = vis_end
		mi.visibility_range_end_margin = 10.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	if n is MeshInstance3D:
		(n as MeshInstance3D).visibility_range_end = vis_end


func _footbridge(parent: Node3D, c2: Vector2, dir: Vector2, length := 7.6, width := 2.3) -> void:
	# Timber footbridge: two log stringers on the banks, a plank deck with sloped approaches, post-and-rail sides
	var root := Node3D.new()
	root.name = "CreekFootbridge"
	root.position = Vector3(c2.x, 0.0, c2.y)
	root.rotation.y = atan2(-dir.y, dir.x)
	parent.add_child(root)
	var hl := length * 0.5
	var flat := hl - 1.5
	var gmax := -INF
	var k := -hl
	while k <= hl + 0.01:
		var q := c2 + dir * k
		for sd: float in [-1.0, 0.0, 1.0]:
			var qq := q + Vector2(-dir.y, dir.x) * (sd * width * 0.5)
			gmax = maxf(gmax, _snow_height_at(qq.x, qq.y))
		k += 0.5
	var deck_y := gmax + 0.42
	var g_a := _snow_height_at(c2.x - dir.x * hl, c2.y - dir.y * hl)
	var g_b := _snow_height_at(c2.x + dir.x * hl, c2.y + dir.y * hl)
	var deck_mat: Material = mats["timber"]
	var trim := _trim_mat("wood_dark")
	# Deck: flat span + two approach ramps, all walkable colliders (plank texture runs across the deck)
	_beam(root, Vector3(-flat, deck_y - 0.06, 0.0), Vector3(flat, deck_y - 0.06, 0.0), width, 0.12, deck_mat, true)
	_beam(root, Vector3(-hl - 0.25, g_a - 0.08, 0.0), Vector3(-flat + 0.02, deck_y - 0.06, 0.0), width, 0.12, deck_mat, true)
	_beam(root, Vector3(flat - 0.02, deck_y - 0.06, 0.0), Vector3(hl + 0.25, g_b - 0.08, 0.0), width, 0.12, deck_mat, true)
	for sz: float in [-0.8, 0.8]:
		_beam(root, Vector3(-hl + 0.4, g_a + 0.02, sz), Vector3(0.0, deck_y - 0.23, sz), 0.24, 0.22, mats["bark"])
		_beam(root, Vector3(0.0, deck_y - 0.23, sz), Vector3(hl - 0.4, g_b + 0.02, sz), 0.24, 0.22, mats["bark"])
	for sz: float in [-1.0, 1.0]:
		var zr := sz * (width * 0.5 + 0.06)
		var posts := [Vector3(-flat, deck_y, zr), Vector3(0.0, deck_y, zr), Vector3(flat, deck_y, zr)]
		for pp: Vector3 in posts:
			_add_box(root, pp + Vector3(0.0, 0.42, 0.0), Vector3(0.12, 1.08, 0.12), trim, Vector3.ZERO, true)
		var ea := Vector3(-hl + 0.3, g_a + 0.55, zr)
		var eb := Vector3(hl - 0.3, g_b + 0.55, zr)
		_add_box(root, ea + Vector3(0.0, -0.2, 0.0), Vector3(0.12, 0.9, 0.12), trim, Vector3.ZERO, false)
		_add_box(root, eb + Vector3(0.0, -0.2, 0.0), Vector3(0.12, 0.9, 0.12), trim, Vector3.ZERO, false)
		_beam(root, ea, posts[0] + Vector3(0.0, 0.92, 0.0), 0.08, 0.08, deck_mat)
		_beam(root, posts[0] + Vector3(0.0, 0.92, 0.0), posts[2] + Vector3(0.0, 0.92, 0.0), 0.08, 0.08, deck_mat)
		_beam(root, posts[2] + Vector3(0.0, 0.92, 0.0), eb, 0.08, 0.08, deck_mat)
		_beam(root, posts[0] + Vector3(0.0, 0.45, 0.0), posts[2] + Vector3(0.0, 0.45, 0.0), 0.06, 0.07, deck_mat)
		var blk := _beam(root, posts[0] + Vector3(0.0, 0.5, 0.0), posts[2] + Vector3(0.0, 0.5, 0.0), 0.1, 1.0, deck_mat, true)
		blk.visible = false


# ---- The three forest buildings ---------------------------------------------------------------------------------------

func _register_building(name_s: String, g: Node3D, box_local: AABB, inside_local: AABB) -> void:
	var o := g.position
	building_zones.append({"name": name_s, "group": g,
		"box": AABB(box_local.position + o, box_local.size), "inside": AABB(inside_local.position + o, inside_local.size)})


func _build_forest_buildings() -> void:
	_build_farmhouse()
	_build_ranger_outpost()
	_build_logging_barn()
	# Hundreds of static kit boxes per building collapse into one mesh per material (colliders are kept as-is)
	for grp: Node3D in [farmhouse_group, ranger_group, barn_group]:
		_merge_static_boxes(grp, 0.0)
	_merge_static_boxes(forest_group, 40.0)


func _batch_static_world() -> void:
	# AAA static geometry consolidation: merges static architectural BoxMeshes per material/cell
	# and hardware-instances repeated static prop meshes into MultiMeshInstance3D batches per zone.
	# Colliders, destructibles, interactables, lights, particles, and navmesh fingerprint stay 100% intact.
	var biolab_cell := 9.0 if (OS.has_feature("web") or _is_compat_renderer()) else 0.0
	var box_targets := [
		[lobby_group, 0.0],
		[boiler_group, 0.0],
		[staircase_group, 0.0],
		[alcove_group, 0.0],
		[tunnel_group, 0.0],
		[morgue_group, 0.0],
		[biolab_group, biolab_cell],
		[biolab_shell_group, biolab_cell],
		[cabin_group, 0.0],
		[sawmill_group, 18.0],
		[courtyard_group, 22.0],
	]
	for bt in box_targets:
		var grp: Node3D = bt[0]
		if grp != null and is_instance_valid(grp):
			_merge_static_boxes(grp, float(bt[1]))
	var mm_targets := [
		[lobby_group, 0.0],
		[boiler_group, 0.0],
		[staircase_group, 0.0],
		[alcove_group, 0.0],
		[tunnel_group, 0.0],
		[morgue_group, 0.0],
		[biolab_group, biolab_cell],
		[cabin_group, 0.0],
		[sawmill_group, 20.0],
		[courtyard_group, 22.0],
		[forest_group, 28.0],
		[mall_group, 22.0],
	]
	for mt in mm_targets:
		var grp2: Node3D = mt[0]
		if grp2 != null and is_instance_valid(grp2):
			_batch_static_meshes_to_multimesh(grp2, float(mt[1]))


func _batch_static_world_web_async(hud: BodycamHUD = null) -> void:
	# Frame-budgeted static batching for single-threaded WebAssembly: yields after each sector so budget laptops
	# never block the browser main thread or trigger Chrome's "Page Unresponsive" freeze during loading!
	var tree := get_tree()
	var zones := [
		[lobby_group, 0.0, 0.0, "LOBBY"],
		[boiler_group, 0.0, 0.0, "BOILER WING"],
		[staircase_group, 0.0, 0.0, "STAIRCASE"],
		[alcove_group, 0.0, 0.0, "STORAGE"],
		[tunnel_group, 0.0, 0.0, "TUNNEL"],
		[morgue_group, 0.0, 0.0, "MORGUE"],
		[biolab_group, 9.0, 9.0, "BIO-CONTAINMENT WING"],
		[biolab_shell_group, 9.0, -1.0, "BIO-LAB SHELL"],
		[cabin_group, 0.0, 0.0, "CABIN"],
		[sawmill_group, 18.0, 20.0, "SAWMILL"],
		[courtyard_group, 22.0, 22.0, "COURTYARD"],
		[forest_group, -1.0, 28.0, "NORTH FOREST"],
		[mall_group, -1.0, 22.0, "DEADLINE MALL"],
	]
	for zi in range(zones.size()):
		var z: Array = zones[zi]
		var grp: Node3D = z[0]
		if grp != null and is_instance_valid(grp):
			var bc: float = float(z[1])
			var mc: float = float(z[2])
			if bc >= 0.0:
				_merge_static_boxes(grp, bc)
			if mc >= 0.0:
				_batch_static_meshes_to_multimesh(grp, mc)
		if hud:
			var pct := 0.415 + (float(zi + 1) / float(zones.size())) * 0.025
			hud.set_loading_status("OPTIMIZING SECTOR GEOMETRY...", pct, 1, "BATCHING %s (%d/%d)" % [str(z[3]), zi + 1, zones.size()])
		await tree.process_frame


func _is_node_dynamic_or_special(mi: MeshInstance3D, root: Node3D) -> bool:
	if not mi.visible or mi.has_meta("no_batch") or mi.has_meta("is_dynamic"):
		return true
	if mi.skin != null or mi.skeleton != NodePath(""):
		return true
	for ch in mi.get_children():
		if ch is Light3D or ch is GPUParticles3D or ch is CPUParticles3D or ch is AudioStreamPlayer3D or ch is AnimationPlayer or ch is ReflectionProbe or ch is InteractableObject or ch is DestructibleProp:
			return true
	var par := mi.get_parent()
	while par != null and par != root:
		if par is DestructibleProp or par is DestructibleProp.SwingingLight or par is InteractableObject or par is RigidBody3D or par is CharacterBody3D or par is AnimationPlayer or (par is Node3D and not (par as Node3D).visible):
			return true
		if par.has_meta("no_batch") or par.has_meta("is_dynamic"):
			return true
		par = par.get_parent()
	return false


func _merge_static_boxes(root: Node3D, cell: float) -> void:
	# Bakes every visible, opaque, static single-surface primitive / trim mesh (BoxMesh, CylinderMesh, PrismMesh,
	# PlaneMesh, QuadMesh, and small static ArrayMesh moldings) under root into one ArrayMesh per material (and per
	# cell when cell > 0). Anything dynamic, destructible, skinned or interactive is left untouched.
	if root == null:
		return
	var inv := root.global_transform.affine_inverse()
	var buckets := {}
	var merged: Array[MeshInstance3D] = []
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or not mi.visible:
			continue
		var is_prim := (mi.mesh is BoxMesh) or (mi.mesh is CylinderMesh) or (mi.mesh is PrismMesh) or (mi.mesh is PlaneMesh) or (mi.mesh is QuadMesh)
		if not is_prim:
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
		var key := "%d_%d_%d" % [mat.get_instance_id(), int(mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF), int(round(mi.visibility_range_end))]
		if cell > 0.0:
			key += "_%d_%d" % [floori(xf.origin.x / cell), floori(xf.origin.z / cell)]
		if not buckets.has(key):
			buckets[key] = {"items": [], "mat": mat, "shadow": mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "vis_end": mi.visibility_range_end, "vis_margin": mi.visibility_range_end_margin, "vis_mode": mi.visibility_range_fade_mode}
		(buckets[key]["items"] as Array).append({"mi": mi, "xf": xf})
	for key in buckets.keys():
		var b: Dictionary = buckets[key]
		var items: Array = b["items"]
		if items.size() < 2:
			continue
		var batch_items: Array[Dictionary] = []
		batch_items.resize(items.size())
		for bi in items.size():
			var item: Dictionary = items[bi]
			var mi_i := item["mi"] as MeshInstance3D
			batch_items[bi] = {"mesh": mi_i.mesh, "surface": 0, "xf": item["xf"] as Transform3D}
			merged.append(mi_i)
		var out := MeshInstance3D.new()
		out.name = "MergedKit"
		out.mesh = FastMeshBatch.merge_items(batch_items)
		out.material_override = b["mat"]
		out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(b["shadow"]) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ve := float(b["vis_end"])
		if ve > 0.0:
			out.visibility_range_end = ve
			out.visibility_range_end_margin = float(b["vis_margin"])
			out.visibility_range_fade_mode = int(b["vis_mode"]) as GeometryInstance3D.VisibilityRangeFadeMode
		root.add_child(out)
	for mi in merged:
		for ch in mi.get_children():
			ch.reparent(root)
		mi.get_parent().remove_child(mi)
		mi.queue_free()


func _batch_static_meshes_to_multimesh(root: Node3D, cell: float) -> void:
	# Hardware-instances repeated static GLB / procedural meshes (>= 2 identical instances per cell) into
	# single MultiMeshInstance3D draw calls while preserving exact transforms, materials, LODs, shadows & colliders.
	if root == null:
		return
	var inv := root.global_transform.affine_inverse()
	var buckets := {}
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.mesh is BoxMesh:
			continue
		if _is_node_dynamic_or_special(mi, root):
			continue
		# Skip meshes with multi-surface per-instance overrides (keep single-material overrides & native mesh mats)
		var has_surf_ov := false
		for si in range(mi.get_surface_override_material_count()):
			if mi.get_surface_override_material(si) != null:
				has_surf_ov = true
				break
		if has_surf_ov:
			continue
		var xf := inv * mi.global_transform
		var m_id := mi.mesh.get_rid().get_id()
		var ov_id := mi.material_override.get_instance_id() if mi.material_override != null else 0
		var key := "%d_%d_%d_%d_%d" % [m_id, ov_id, int(mi.cast_shadow), int(round(mi.visibility_range_end)), int(round(mi.lod_bias * 10.0))]
		if cell > 0.0:
			key += "_%d_%d" % [floori(xf.origin.x / cell), floori(xf.origin.z / cell)]
		if not buckets.has(key):
			buckets[key] = {
				"mesh": mi.mesh, "mat": mi.material_override, "shadow": mi.cast_shadow,
				"vis_end": mi.visibility_range_end, "vis_margin": mi.visibility_range_end_margin,
				"vis_mode": mi.visibility_range_fade_mode, "lod_bias": mi.lod_bias,
				"xfs": [] as Array[Transform3D], "nodes": [] as Array[MeshInstance3D],
			}
		var b: Dictionary = buckets[key]
		(b["xfs"] as Array[Transform3D]).append(xf)
		(b["nodes"] as Array[MeshInstance3D]).append(mi)
	for key in buckets.keys():
		var b: Dictionary = buckets[key]
		var nodes: Array[MeshInstance3D] = b["nodes"]
		if nodes.size() < 2:
			continue
		var xfs: Array[Transform3D] = b["xfs"]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _get_foliage_mesh(b["mesh"] as Mesh)
		mm.instance_count = xfs.size()
		for i in range(xfs.size()):
			mm.set_instance_transform(i, xfs[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "InstBatch"
		mmi.multimesh = mm
		mmi.material_override = b["mat"]
		mmi.cast_shadow = int(b["shadow"]) as GeometryInstance3D.ShadowCastingSetting
		mmi.lod_bias = float(b["lod_bias"])
		var ve := float(b["vis_end"])
		if ve > 0.0:
			mmi.visibility_range_end = ve
			mmi.visibility_range_end_margin = float(b["vis_margin"])
			mmi.visibility_range_fade_mode = int(b["vis_mode"]) as GeometryInstance3D.VisibilityRangeFadeMode
		root.add_child(mmi)
		for mi in nodes:
			for ch in mi.get_children():
				ch.reparent(root)
			mi.get_parent().remove_child(mi)
			mi.queue_free()


func _build_farmhouse() -> void:
	# Caretaker's timber farmhouse: gable-front to the east road, covered porch with railing and steps, living room
	# with a brick fireplace, kitchen and a rear mudroom door to the west. Ridge runs along X.
	var W := 11.0
	var D := 8.0
	var h := 2.9
	var t := 0.22
	var c := FARMHOUSE_C
	var gr := _footprint_ground(c.x + 0.6, c.z, W * 0.5 + 3.6, D * 0.5 + 0.9)
	var floor_y := gr.y + 0.32
	var g := Node3D.new()
	g.name = "CaretakerFarmhouse"
	g.position = Vector3(c.x, floor_y, c.z)
	farmhouse_group = g
	add_child(g)
	var lo := gr.x - floor_y
	var wall_mat: Material = mats["timber"]
	var trim := _trim_mat("wood_dark")
	var pl_bot := lo - 0.45
	_add_box(g, Vector3(0.0, (pl_bot - 0.05) * 0.5, 0.0), Vector3(W + 0.30, -0.05 - pl_bot, D + 0.30), mats["brick"])
	_add_box(g, Vector3(0.0, -0.025, 0.0), Vector3(W - 2.0 * t + 0.10, 0.05, D - 2.0 * t + 0.10), mats["parquet"])
	var walls := {
		"e": [[0.6, 2.15, 0.0, 2.72], [-2.75, 1.1, 0.95, 2.25], [3.15, 1.0, 0.95, 2.25]],
		"w": [[1.6, 2.15, 0.0, 2.72], [-1.6, 1.0, 0.95, 2.25]],
		"n": [[-3.2, 1.1, 0.95, 2.25]],
		"s": [[-2.8, 1.1, 0.95, 2.25], [2.4, 1.1, 0.95, 2.25]],
	}
	_kit_shell(g, W, D, h, t, wall_mat, trim, walls, {"n": [0]})
	var y_tp := h + 0.16
	_kit_roof(g, W, D, t, y_tp, 0.70, _get_roof_mat(), trim, wall_mat, 0.5, 0.45, 0.95, [])
	_kit_door_leaves(g, Vector2(W * 0.5 - t * 0.5, 0.6), Vector2(0, 1), Vector2(-1, 0), 1.97, 2.63, t)
	_kit_door_leaves(g, Vector2(-(W * 0.5 - t * 0.5), 1.6), Vector2(0, 1), Vector2(1, 0), 1.97, 2.63, t)
	# Kitchen / living partition with a finished end post (open to the south so the house loops)
	var inner_n := -(D * 0.5 - t)
	_add_box(g, Vector3(-0.6, (h - 0.05) * 0.5, (inner_n - 0.6) * 0.5), Vector3(0.14, h + 0.05, -0.6 - inner_n), wall_mat)
	_add_box(g, Vector3(-0.6, (h - 0.05) * 0.5, -0.6), Vector3(0.20, h + 0.05, 0.20), trim)
	_add_box(g, Vector3(-0.6, h + 0.05, (inner_n + 0.06 - 0.7) * 0.5), Vector3(0.20, 0.10, -0.7 - inner_n - 0.06), trim, Vector3.ZERO, false)
	_spawn_wall_buy(g, "WallBuy_BenelliM4", 9, 1650, 300, Vector3(-0.53 + 0.048, 1.45, -2.2), PI * 0.5)

	# Brick fireplace on the north wall (living room) with an exterior chimney stack
	var fz := inner_n
	var fx := 2.6
	_add_box(g, Vector3(fx, 0.05, fz + 0.52), Vector3(2.36, 0.10, 1.04), mats["brick"])
	for cx: float in [fx - 0.79, fx + 0.79]:
		_add_box(g, Vector3(cx, 0.625, fz + 0.31), Vector3(0.42, 1.05, 0.62), mats["brick"])
	_add_box(g, Vector3(fx, 0.625, fz + 0.03), Vector3(1.16, 1.05, 0.04), _trim_mat("charred"), Vector3.ZERO, false)
	_add_box(g, Vector3(fx, 1.23, fz + 0.37), Vector3(2.36, 0.16, 0.74), trim)
	_add_box(g, Vector3(fx, (1.31 + h) * 0.5, fz + 0.25), Vector3(2.0, h - 1.31, 0.50), mats["brick"])
	_hearth_fire(g, Vector3(fx, 0.10, fz + 0.30), 2.8, 9.0)
	_spawn_glass_bottle(g, "whiskey", Vector3(fx - 0.75, 1.31, fz + 0.60))
	_spawn_glass_bottle(g, "medicine", Vector3(fx + 0.70, 1.31, fz + 0.62))
	_spawn_frame(g, Vector3(fx, 2.1, fz + 0.50 + 0.036), 0.0, 0.015, 0.8)
	var ctop := y_tp + 2.75
	_add_box(g, Vector3(fx, (pl_bot + ctop) * 0.5, -D * 0.5 - 0.425), Vector3(1.5, ctop - pl_bot, 0.85), mats["brick"])
	_add_box(g, Vector3(fx, ctop + 0.05, -D * 0.5 - 0.425), Vector3(1.66, 0.10, 1.01), _trim_mat("concrete_dark"), Vector3.ZERO, false)
	_cyl(g, Vector3(fx, ctop + 0.32, -D * 0.5 - 0.425), 0.13, 0.45, _trim_mat("concrete_dark"), Basis.IDENTITY, 14)

	# East porch: deck, skirt, posts, header, lean-to roof, railing and steps aligned to the front door
	var px0 := W * 0.5 - 0.08
	var px1 := W * 0.5 + 2.5
	var pz := D * 0.5 + 0.3
	_add_box(g, Vector3((px0 + px1) * 0.5, -0.11, 0.0), Vector3(px1 - px0, 0.14, pz * 2.0), mats["timber"])
	var sk_top := -0.18
	var sk_bot := lo - 0.35
	_add_box(g, Vector3(px1 - 0.04, (sk_top + sk_bot) * 0.5, 0.0), Vector3(0.08, sk_top - sk_bot, pz * 2.0), trim)
	for sz: float in [-1.0, 1.0]:
		_add_box(g, Vector3((px0 + px1) * 0.5, (sk_top + sk_bot) * 0.5, sz * (pz - 0.04)), Vector3(px1 - px0 - 0.16, sk_top - sk_bot, 0.08), trim)
	var post_x := px1 - 0.15
	var post_zs := [-4.15, -0.62, 1.82, 4.15]
	for pzz: float in post_zs:
		_add_box(g, Vector3(post_x, (-0.04 + 2.39) * 0.5, pzz), Vector3(0.16, 2.43, 0.16), trim)
	_add_box(g, Vector3(post_x, 2.47, 0.0), Vector3(0.18, 0.16, pz * 2.0), trim, Vector3.ZERO, false)
	var r_x0 := W * 0.5
	var r_y0 := 2.72
	var hdr_top := 2.55
	var slope := (r_y0 - hdr_top) / (post_x - r_x0)
	var r_x1 := px1 + 0.3
	var alpha := atan(slope)
	var r_len := (r_x1 - r_x0) / cos(alpha)
	var r_mid := Vector3((r_x0 + r_x1) * 0.5, r_y0 - slope * (r_x1 - r_x0) * 0.5, 0.0) + Vector3(sin(alpha), cos(alpha), 0.0) * 0.035
	_add_box(g, r_mid, Vector3(r_len, 0.07, pz * 2.0 + 0.1), mats["timber"], Vector3(0.0, 0.0, -alpha), true)
	for rz: float in [-3.4, -1.2, 1.2, 3.4]:
		_beam(g, Vector3(r_x0 + 0.02, r_y0 - 0.075, rz), Vector3(post_x, hdr_top - 0.075, rz), 0.07, 0.13, trim)
	_kit_railing(g, Vector3(post_x, -0.04, -4.15), Vector3(post_x, -0.04, -0.62), 0.95, trim, trim)
	_kit_railing(g, Vector3(post_x, -0.04, 1.82), Vector3(post_x, -0.04, 4.15), 0.95, trim, trim)
	_kit_railing(g, Vector3(W * 0.5 + 0.1, -0.04, -4.15), Vector3(post_x, -0.04, -4.15), 0.95, trim, trim)
	_kit_railing(g, Vector3(W * 0.5 + 0.1, -0.04, 4.15), Vector3(post_x, -0.04, 4.15), 0.95, trim, trim)
	var g_front := _snow_height_at(c.x + px1 + 0.8, c.z + 0.6) - floor_y
	_kit_stairs(g, Vector3(px1, -0.04, 0.6), Vector2(1, 0), 2.2, g_front, mats["timber"], trim)
	# Porch lantern hung from the lean-to on a short chain
	if _has_prop("wooden_lantern"):
		var lx := W * 0.5 + 0.3
		var under := r_y0 - slope * (lx - r_x0)
		_cyl(g, Vector3(lx, under - 0.05, -1.2), 0.006, 0.12, _trim_mat("iron_dark"), Basis.IDENTITY, 6)
		_add_glb(g, "wooden_lantern", Vector3(lx, under - 0.1 - 0.64, -1.2), Vector3.ZERO, Vector3.ONE * 1.1)
		var pb := _add_box(g, Vector3(lx, under - 0.1 - 0.42, -1.2), Vector3(0.07, 0.10, 0.07), mats["bulb_warm"], Vector3.ZERO, false)
		pb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if _light_spill_ok():
			var pl := OmniLight3D.new()
			pl.light_color = Color(1.0, 0.70, 0.36)
			pl.light_energy = 1.8
			pl.omni_range = 7.0
			pl.shadow_enabled = false
			pl.light_volumetric_fog_energy = 0.5
			pl.set_meta("keep_vol_fog", true)
			pl.position = Vector3(lx + 0.3, under - 0.55, -1.2)
			_tag_dynamic(pl)
			g.add_child(pl)

	# West mudroom stoop + steps
	var sx0 := -W * 0.5 - 1.4
	var sx1 := -W * 0.5 + 0.08
	_add_box(g, Vector3((sx0 + sx1) * 0.5, -0.11, 1.6), Vector3(sx1 - sx0, 0.14, 2.6), mats["timber"])
	_add_box(g, Vector3(sx0 + 0.04, (sk_top + sk_bot) * 0.5, 1.6), Vector3(0.08, sk_top - sk_bot, 2.6), trim)
	for sz2: float in [0.3, 2.9]:
		_add_box(g, Vector3((sx0 + sx1) * 0.5, (sk_top + sk_bot) * 0.5, sz2 + (0.04 if sz2 < 1.0 else -0.04)), Vector3(sx1 - sx0 - 0.16, sk_top - sk_bot, 0.08), trim)
	var g_back := _snow_height_at(c.x + sx0 - 0.8, c.z + 1.6) - floor_y
	_kit_stairs(g, Vector3(sx0, -0.04, 1.6), Vector2(-1, 0), 2.2, g_back, mats["timber"], trim)

	# Kitchen
	_add_glb(g, "wooden_table", Vector3(-2.9, 0.0, -1.3), Vector3.ZERO, Vector3.ONE * 1.15, Vector3(1.8, 0.55, 0.66))
	for ch in [[Vector3(-3.5, 0.0, -0.72), PI], [Vector3(-2.3, 0.0, -0.72), PI + 0.15], [Vector3(-3.5, 0.0, -1.88), 0.0], [Vector3(-2.25, 0.0, -1.95), -0.35]]:
		_add_glb(g, "wooden_chair", ch[0], Vector3(0.0, float(ch[1]), 0.0), Vector3.ONE, Vector3(0.26, 0.9, 0.25))
	var tab_top := 0.549 * 1.15 + 0.001
	_spawn_oil_lamp(g, Vector3(-2.55, tab_top, -1.22))
	_spawn_glass_bottle(g, "whiskey", Vector3(-3.35, tab_top, -1.42))
	_spawn_glass_bottle(g, "jar", Vector3(-3.05, tab_top, -1.12))
	_add_glb(g, "gothic_cabinet", Vector3(-1.65, 0.0, inner_n + 0.572), Vector3.ZERO, Vector3.ONE, Vector3(1.7, 2.3, 1.1))
	_add_glb(g, "wooden_bookshelf", Vector3(-(W * 0.5 - t) + 0.301, 0.0, -3.05), Vector3(0.0, PI * 0.5, 0.0), Vector3.ONE, Vector3(1.37, 2.06, 0.58))
	_add_glb(g, "wine_barrel", Vector3(-4.5, 0.0, 3.35), Vector3(0.0, 0.6, 0.0), Vector3.ONE, Vector3(0.75, 0.88, 0.76))
	_spawn_crate(g, Vector3(-3.6, 0.0, 3.40), 0.10, 1.1)
	_spawn_crate(g, Vector3(-3.55, 0.378, 3.42), -0.22, 0.95)
	_spawn_crate(g, Vector3(-1.9, 0.0, 3.35), 1.45, 1.05)
	# Living room
	for ch2 in [[Vector3(1.9, 0.0, -1.85), PI + 0.35], [Vector3(3.35, 0.0, -1.95), PI - 0.3]]:
		_add_glb(g, "wooden_chair", ch2[0], Vector3(0.0, float(ch2[1]), 0.0), Vector3.ONE, Vector3(0.26, 0.9, 0.25))
	_add_glb(g, "folding_wooden_stool", Vector3(4.2, 0.0, -2.5), Vector3(0.0, 0.4, 0.0), Vector3.ONE)
	_add_glb(g, "vintage_cabinet", Vector3(0.75, 0.0, (D * 0.5 - t) - 0.288), Vector3(0.0, PI, 0.0), Vector3.ONE, Vector3(2.0, 2.2, 0.66))
	_spawn_frame(g, Vector3(0.45, 1.75, inner_n + 0.036), 0.0, -0.02, 0.8)
	if not OS.has_feature("web") and not _is_compat_renderer():
		_add_reflection_probe(g, Vector3(0.0, 1.6, 0.0), Vector3(W - 0.4, 3.4, D - 0.4), true, 1.0)
	_register_building("Caretaker Farmhouse", g,
		AABB(Vector3(-W * 0.5 - 1.5, -1.0, -D * 0.5 - 0.9), Vector3(W + 4.1, 7.5, D + 1.8)),
		AABB(Vector3(-W * 0.5 + t, -0.3, -D * 0.5 + t), Vector3(W - 2.0 * t, 3.4, D - 2.0 * t)))


func _build_ranger_outpost() -> void:
	# Ranger's radio outpost on a stilted platform: wide west ramp onto a railed deck, straight-through front/rear
	# doors (kite lane), comms desk + flickering lamp, sector map board, bunks and supplies. Ridge along X.
	var W := 8.4
	var D := 6.4
	var h := 2.75
	var t := 0.2
	var c := RANGER_C
	var gr := _footprint_ground(c.x - 0.5, c.z, W * 0.5 + 2.3, D * 0.5 + 0.4)
	var floor_y := gr.y + 1.05
	var g := Node3D.new()
	g.name = "RangerOutpost"
	g.position = Vector3(c.x, floor_y, c.z)
	ranger_group = g
	add_child(g)
	var lo := gr.x - floor_y
	var wall_mat: Material = mats["timber"]
	var trim := _trim_mat("wood_dark")
	var pl_bot := lo - 0.4
	# Boarded crawlspace on log stilts
	_add_box(g, Vector3(0.0, (pl_bot - 0.05) * 0.5, 0.0), Vector3(W + 0.10, -0.05 - pl_bot, D + 0.10), wall_mat)
	for sx: float in [-1.0, -0.33, 0.33, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var sp := Vector3(sx * (W * 0.5 + 0.03), 0.0, sz * (D * 0.5 + 0.03))
			_cyl(g, Vector3(sp.x, (pl_bot - 0.06) * 0.5, sp.z), 0.15, -0.06 - pl_bot, mats["bark"], Basis.IDENTITY, 12)
	_add_box(g, Vector3(0.0, -0.025, 0.0), Vector3(W - 2.0 * t + 0.10, 0.05, D - 2.0 * t + 0.10), mats["timber"])
	var walls := {
		"w": [[0.0, 2.15, 0.0, 2.62]],
		"e": [[0.0, 2.15, 0.0, 2.62]],
		"n": [[-2.0, 1.1, 1.0, 2.1], [2.7, 0.9, 1.0, 2.1]],
		"s": [[0.6, 1.0, 1.0, 2.1]],
	}
	_kit_shell(g, W, D, h, t, wall_mat, trim, walls, {"s": [0]})
	var y_tp := h + 0.16
	var ridge := _kit_roof(g, W, D, t, y_tp, 0.72, _get_roof_mat(), trim, wall_mat, 0.45, 0.45, 0.9, [])
	_kit_door_leaves(g, Vector2(-(W * 0.5 - t * 0.5), 0.0), Vector2(0, 1), Vector2(1, 0), 1.97, 2.53, t)
	_kit_door_leaves(g, Vector2(W * 0.5 - t * 0.5, 0.0), Vector2(0, 1), Vector2(-1, 0), 1.97, 2.53, t)

	# West deck, railing and wide ramp
	var dx0 := -W * 0.5 - 2.6
	var dx1 := -W * 0.5 + 0.08
	var dz := D * 0.5 + 0.3
	_add_box(g, Vector3((dx0 + dx1) * 0.5, -0.11, 0.0), Vector3(dx1 - dx0, 0.14, dz * 2.0), mats["timber"])
	_add_box(g, Vector3((dx0 + dx1) * 0.5, (pl_bot - 0.18) * 0.5, 0.0), Vector3(dx1 - dx0 - 0.2, -0.18 - pl_bot, dz * 2.0 - 0.2), wall_mat)
	for cz: float in [-1.0, 1.0]:
		_cyl(g, Vector3(dx0 + 0.05, (pl_bot - 0.18) * 0.5, cz * (dz - 0.05)), 0.14, -0.18 - pl_bot, mats["bark"], Basis.IDENTITY, 12)
	_kit_railing(g, Vector3(dx0 + 0.06, -0.04, -dz + 0.06), Vector3(dx0 + 0.06, -0.04, -1.55), 1.0, trim, trim)
	_kit_railing(g, Vector3(dx0 + 0.06, -0.04, 1.55), Vector3(dx0 + 0.06, -0.04, dz - 0.06), 1.0, trim, trim)
	_kit_railing(g, Vector3(dx0 + 0.06, -0.04, -dz + 0.06), Vector3(dx1 - 0.1, -0.04, -dz + 0.06), 1.0, trim, trim)
	_kit_railing(g, Vector3(dx0 + 0.06, -0.04, dz - 0.06), Vector3(dx1 - 0.1, -0.04, dz - 0.06), 1.0, trim, trim)
	var g_ramp := _snow_height_at(c.x + dx0 - 3.0, c.z) - floor_y
	var r_rise := -0.04 - g_ramp
	var r_run := maxf(1.2, r_rise / tan(deg_to_rad(18.0)))
	var r_a := Vector3(dx0 + 0.02, -0.04 - 0.07, 0.0)
	var r_b := Vector3(dx0 - r_run - 0.35, g_ramp - 0.07 - 0.35 * tan(deg_to_rad(18.0)), 0.0)
	_beam(g, r_a, r_b, 3.0, 0.14, mats["timber"], true)
	var cl := 0.45
	while cl < r_run:
		var cp := r_a.lerp(r_b, cl / (r_run + 0.35)) + Vector3(0.0, 0.085, 0.0)
		_beam(g, cp - Vector3(0.025, 0.0, 1.42), cp + Vector3(0.025, 0.0, 1.42), 0.05, 0.03, trim)
		cl += 0.45
	for rz: float in [-1.55, 1.55]:
		_kit_railing(g, Vector3(dx0 + 0.06, -0.04, rz), Vector3(dx0 - r_run + 0.2, g_ramp, rz), 1.0, trim, trim)

	# East landing + stairs out of the rear door
	var lx0 := W * 0.5 - 0.08
	var lx1 := W * 0.5 + 1.6
	_add_box(g, Vector3((lx0 + lx1) * 0.5, -0.11, 0.0), Vector3(lx1 - lx0, 0.14, 2.6), mats["timber"])
	_add_box(g, Vector3((lx0 + lx1) * 0.5 + 0.06, (pl_bot - 0.18) * 0.5, 0.0), Vector3(lx1 - lx0 - 0.3, -0.18 - pl_bot, 2.3), wall_mat)
	for lz: float in [-1.0, 1.0]:
		_kit_railing(g, Vector3(lx0 + 0.15, -0.04, lz * 1.24), Vector3(lx1 - 0.04, -0.04, lz * 1.24), 1.0, trim, trim)
	var g_rear := _snow_height_at(c.x + lx1 + 1.5, c.z) - floor_y
	_kit_stairs(g, Vector3(lx1, -0.04, 0.0), Vector2(1, 0), 2.2, g_rear, mats["timber"], trim)

	# Radio mast on the east gable
	var mx := W * 0.5 + 0.75
	var mz := -2.2
	var m_top := ridge + 2.6
	_cyl(g, Vector3(mx, (pl_bot + m_top) * 0.5, mz), 0.05, m_top - pl_bot, _trim_mat("galvanized"), Basis.IDENTITY, 10)
	for by: float in [1.4, 2.6]:
		_beam(g, Vector3(W * 0.5 - 0.01, by, mz), Vector3(mx, by, mz), 0.05, 0.05, _trim_mat("iron_dark"))
	var beacon := MeshInstance3D.new()
	var bsm := SphereMesh.new()
	bsm.radius = 0.07
	bsm.height = 0.14
	beacon.mesh = bsm
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.9, 0.15, 0.1)
	bm.emission_enabled = true
	bm.emission = Color(1.0, 0.12, 0.08)
	bm.emission_energy_multiplier = 3.0
	beacon.material_override = bm
	beacon.position = Vector3(mx, m_top + 0.06, mz)
	g.add_child(beacon)

	# Interior: comms desk, radio, flickering desk lamp, chair
	var inner_n := -(D * 0.5 - t)
	var inner_s := D * 0.5 - t
	_add_glb(g, "wooden_table", Vector3(-1.9, 0.0, inner_n + 0.45), Vector3.ZERO, Vector3.ONE * 1.3, Vector3(1.8, 0.55, 0.66))
	var desk_top := 0.549 * 1.3 + 0.001
	var radio := _add_glb(g, "ammo_box", Vector3(-2.45, desk_top, inner_n + 0.32), Vector3(0.0, PI * 0.5, 0.0), Vector3.ONE * 1.2)
	_strip_glb_collision(radio)
	_cyl(g, Vector3(-2.62, desk_top + 0.27 + 0.45, inner_n + 0.32), 0.0045, 0.9, _trim_mat("iron_dark"), Basis(Vector3.FORWARD, 0.06), 6)
	_add_glb(g, "clipboard", Vector3(-1.75, desk_top, inner_n + 0.58), Vector3(0.0, 0.3, 0.0), Vector3.ONE)
	_spawn_desk_lamp(g, Vector3(-0.95, desk_top, inner_n + 0.36), true)
	_add_glb(g, "wooden_chair", Vector3(-1.9, 0.0, inner_n + 1.25), Vector3(0.0, PI, 0.0), Vector3.ONE, Vector3(0.26, 0.9, 0.25))
	_spawn_wall_buy(g, "WallBuy_AK74M", 8, 1800, 300, Vector3(0.75, 1.45, inner_n + 0.048), 0.0)
	# Sector map board on the south wall
	var mb := Node3D.new()
	mb.name = "SectorMapBoard"
	mb.position = Vector3(-1.8, 1.55, inner_s)
	mb.rotation.y = PI
	g.add_child(mb)
	_add_box(mb, Vector3(0.0, 0.0, 0.025), Vector3(1.9, 1.15, 0.05), trim, Vector3.ZERO, false)
	_add_box(mb, Vector3(0.0, 0.0, 0.056), Vector3(1.76, 1.01, 0.012), mats["old_paper"], Vector3.ZERO, false)
	var ink := Color(0.10, 0.09, 0.07)
	_sign_label(mb, "BLACKWOOD STATE FOREST - RANGER DISTRICT 4", Vector3(0.0, 0.43, 0.086), 1.6, 0.0016, ink, 40).shaded = true
	var pins := [[Vector2(-0.55, 0.12), "FARM"], [Vector2(0.62, 0.05), "STATION"], [Vector2(0.05, 0.33), "BARN"], [Vector2(0.0, -0.36), "ASYLUM"]]
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.55, 0.06, 0.05)
	red.roughness = 0.7
	for pi in range(pins.size()):
		var pv: Vector2 = pins[pi][0]
		_add_box(mb, Vector3(pv.x, pv.y - 0.05, 0.08), Vector3(0.24, 0.17, 0.004), mats["old_paper"], Vector3(0.0, 0.0, 0.05 * float(pi % 3 - 1)), false)
		_sign_label(mb, str(pins[pi][1]), Vector3(pv.x, pv.y - 0.05, 0.098), 0.2, 0.0011, ink, 32).shaded = true
		_cyl(mb, Vector3(pv.x, pv.y + 0.02, 0.092), 0.012, 0.02, red, Basis(Vector3.RIGHT, PI * 0.5), 8)
		if pi > 0:
			var pa: Vector2 = pins[0][0]
			_beam(mb, Vector3(pa.x, pa.y + 0.02, 0.1), Vector3(pv.x, pv.y + 0.02, 0.1), 0.004, 0.004, red)
	# Bunk bed against the south wall
	var bx := 2.3
	var bz := inner_s - 0.47
	for px: float in [bx - 0.98, bx + 0.98]:
		for pz2: float in [bz - 0.41, bz + 0.41]:
			_add_box(g, Vector3(px, 0.925, pz2), Vector3(0.08, 1.85, 0.08), trim, Vector3.ZERO, false)
	for ly: float in [0.34, 1.32]:
		for pz3: float in [bz - 0.41, bz + 0.41]:
			_add_box(g, Vector3(bx, ly, pz3), Vector3(1.88, 0.12, 0.05), trim, Vector3.ZERO, false)
		_add_box(g, Vector3(bx, ly + 0.03, bz), Vector3(1.88, 0.03, 0.77), mats["timber"], Vector3.ZERO, false)
		_add_box(g, Vector3(bx, ly + 0.11, bz), Vector3(1.84, 0.13, 0.74), _get_canvas_mat(), Vector3.ZERO, false)
	_add_blocker(g, Vector3(bx, 0.925, bz), Vector3(2.04, 1.85, 0.9))
	# Supplies in the north-east corner
	_add_glb(g, "military_crate", Vector3(3.0, 0.0, inner_n + 0.42), Vector3.ZERO, Vector3.ONE * 1.2, Vector3(1.15, 0.19, 0.62))
	_add_glb(g, "military_crate", Vector3(3.02, 0.229, inner_n + 0.44), Vector3(0.0, 0.08, 0.0), Vector3.ONE * 1.15, Vector3(1.15, 0.19, 0.62))
	_spawn_crate(g, Vector3(1.75, 0.0, inner_n + 0.36), 0.15, 1.1)
	_spawn_crate(g, Vector3(1.78, 0.378, inner_n + 0.38), -0.2, 0.95)
	_add_glb(g, "ammo_box", Vector3(3.1, 0.448, inner_n + 0.45), Vector3(0.0, 0.4, 0.0), Vector3.ONE)
	_spawn_glass_bottle(g, "medicine", Vector3(-2.9, desk_top, inner_n + 0.66))
	# Lantern trail lamp at the ramp foot
	_lantern_post(forest_group if forest_group else self, Vector2(c.x + dx0 - r_run - 1.4, c.z - 2.6), PI * 0.5, true)
	if not OS.has_feature("web") and not _is_compat_renderer():
		_add_reflection_probe(g, Vector3(0.0, 1.4, 0.0), Vector3(W - 0.4, 3.0, D - 0.4), true, 1.0)
	_register_building("Ranger Outpost", g,
		AABB(Vector3(dx0 - r_run, -2.0, -dz), Vector3(lx1 - dx0 + r_run + 1.5, 7.0, dz * 2.0)),
		AABB(Vector3(-W * 0.5 + t, -0.3, -D * 0.5 + t), Vector3(W - 2.0 * t, 3.2, D - 2.0 * t)))


func _spawn_desk_lamp(parent: Node3D, pos: Vector3, flicker := true) -> DestructibleProp:
	# Shootable linen-shade desk lamp (same parts as the lobby lamps) that stutters like failing wiring
	var lamp_prop := DestructibleProp.new()
	lamp_prop.name = "FlickerDeskLamp"
	lamp_prop.prop_type = "lamp"
	lamp_prop.flicker = flicker
	lamp_prop.position = pos
	lamp_prop.fx_center = Vector3(0.0, 0.30, 0.0)
	_add_prop_collider(lamp_prop, Vector3(0.26, 0.42, 0.26), Vector3(0.0, 0.21, 0.0))
	var lb := _add_mesh(lamp_prop, "lamp_base", Vector3.ZERO, mats["wood_carved"], Vector3.ZERO, Vector3(0.78, 0.78, 0.78))
	if lb:
		lb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ls := _add_mesh(lamp_prop, "lamp_shade", Vector3.ZERO, mats["lamp_shade"], Vector3.ZERO, Vector3(0.78, 0.78, 0.78))
	if ls:
		ls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp_prop.hide_on_break.append(ls)
	_dress_lamp_bulb(lamp_prop, Vector3(0.0, 0.30, 0.0))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.80, 0.56)
	l.light_energy = 3.2
	l.light_specular = 0.2
	l.omni_range = 7.5
	l.omni_attenuation = 1.7
	l.light_volumetric_fog_energy = 0.3
	l.set_meta("keep_vol_fog", true)
	l.shadow_enabled = false
	l.position = Vector3(0.0, 0.34, 0.0)
	_tag_dynamic(l)
	lamp_prop.add_child(l)
	lamp_prop.linked_lights.append(l)
	parent.add_child(lamp_prop)
	return lamp_prop


func _build_logging_barn() -> void:
	# Old logging barn / timber workshop: huge sliding double doors on the south eave, a rear side door in the east
	# gable, five exposed A-frame trusses, workbenches, lumber, crates and a swinging work lamp. Ridge along X.
	var W := 18.0
	var D := 12.0
	var h := 4.2
	var t := 0.24
	var c := BARN_C
	var gr := _footprint_ground(c.x + 0.8, c.z + 0.6, W * 0.5 + 2.4, D * 0.5 + 2.8)
	var floor_y := gr.y + 0.15
	var g := Node3D.new()
	g.name = "LoggingBarn"
	g.position = Vector3(c.x, floor_y, c.z)
	barn_group = g
	add_child(g)
	var lo := gr.x - floor_y
	var wall_mat: Material = mats["timber"]
	var trim := _trim_mat("wood_dark")
	var pl_bot := lo - 0.45
	_add_box(g, Vector3(0.0, (pl_bot - 0.05) * 0.5, 0.0), Vector3(W + 0.30, -0.05 - pl_bot, D + 0.30), mats["concrete"])
	_add_box(g, Vector3(0.0, -0.025, 0.0), Vector3(W - 2.0 * t + 0.10, 0.05, D - 2.0 * t + 0.10), _trim_mat("concrete_dark"))
	var walls := {
		"s": [[0.0, 4.8, 0.0, 3.9], [-6.6, 1.4, 1.2, 2.5], [6.6, 1.4, 1.2, 2.5]],
		"n": [[-4.5, 1.4, 2.3, 3.4], [4.5, 1.4, 2.3, 3.4]],
		"e": [[-3.2, 2.15, 0.0, 2.72], [2.6, 1.2, 1.2, 2.4]],
		"w": [[0.0, 1.4, 2.6, 3.6]],
	}
	_kit_shell(g, W, D, h, t, wall_mat, trim, walls, {"n": [1], "s": [2]})
	var y_tp := h + 0.16
	var trusses := [-6.0, -3.0, 0.0, 3.0, 6.0]
	_kit_roof(g, W, D, t, y_tp, 0.75, _get_roof_mat(), trim, wall_mat, 0.55, 0.5, 1.0, trusses)
	_kit_door_leaves(g, Vector2(W * 0.5 - t * 0.5, -3.2), Vector2(0, 1), Vector2(-1, 0), 1.97, 2.63, t)

	# Sliding barn doors parked open on an iron track across the south face
	var oz := D * 0.5
	_add_box(g, Vector3(0.0, 4.02, oz + 0.05), Vector3(10.2, 0.10, 0.10), _trim_mat("iron_dark"), Vector3.ZERO, false)
	for sd: float in [-1.0, 1.0]:
		var lxc := sd * (2.4 + 1.24)
		_add_box(g, Vector3(lxc, 1.96, oz + 0.045), Vector3(2.46, 4.04, 0.07), wall_mat, Vector3.ZERO, true)
		for ry: float in [0.55, 3.35]:
			_add_box(g, Vector3(lxc, ry, oz + 0.105), Vector3(2.40, 0.16, 0.05), trim, Vector3.ZERO, false)
		var ang := atan2(3.35 - 0.55, 2.2) * (1.0 if sd > 0.0 else -1.0)
		_add_box(g, Vector3(lxc, 1.95, oz + 0.095), Vector3(sqrt(2.2 * 2.2 + 2.8 * 2.8), 0.15, 0.03), trim, Vector3(0.0, 0.0, ang), false)
		for rx: float in [-0.85, 0.85]:
			_cyl(g, Vector3(lxc + rx, 4.02, oz + 0.12), 0.055, 0.05, _trim_mat("iron_dark"), Basis(Vector3.RIGHT, PI * 0.5), 12)
	# Front ramp and east stoop/stairs
	var g_front := _snow_height_at(c.x, c.z + oz + 2.5) - floor_y
	var f_run := maxf(0.8, (-0.04 - g_front) / tan(deg_to_rad(14.0)))
	_beam(g, Vector3(0.0, -0.04 - 0.08, oz + 0.05), Vector3(0.0, g_front - 0.08 - 0.06, oz + 0.15 + f_run + 0.3), 4.6, 0.16, mats["concrete"], true)
	var ex0 := W * 0.5 - 0.08
	var ex1 := W * 0.5 + 1.3
	_add_box(g, Vector3((ex0 + ex1) * 0.5, -0.11, -3.2), Vector3(ex1 - ex0, 0.14, 2.5), mats["timber"])
	_add_box(g, Vector3((ex0 + ex1) * 0.5 + 0.06, (pl_bot - 0.18) * 0.5, -3.2), Vector3(ex1 - ex0 - 0.3, -0.18 - pl_bot, 2.2), mats["concrete"])
	var g_east := _snow_height_at(c.x + ex1 + 1.2, c.z - 3.2) - floor_y
	_kit_stairs(g, Vector3(ex1, -0.04, -3.2), Vector2(1, 0), 2.2, g_east, mats["timber"], trim)

	# Workbenches with clutter along the north wall
	var inner_n := -(D * 0.5 - t)
	var bench_top := 0.549 * 1.45 + 0.001
	for bxp: float in [-4.0, 2.2]:
		_add_glb(g, "wooden_table", Vector3(bxp, 0.0, inner_n + 0.497), Vector3.ZERO, Vector3.ONE * 1.45, Vector3(1.8, 0.55, 0.66))
	_spawn_oil_lamp(g, Vector3(-3.2, bench_top, inner_n + 0.42))
	_spawn_glass_bottle(g, "whiskey", Vector3(-4.45, bench_top, inner_n + 0.62))
	_spawn_glass_bottle(g, "medicine", Vector3(1.5, bench_top, inner_n + 0.46))
	_add_glb(g, "ammo_box", Vector3(2.9, bench_top, inner_n + 0.46), Vector3(0.0, 0.2, 0.0), Vector3.ONE)
	_add_glb(g, "clipboard", Vector3(2.3, bench_top, inner_n + 0.70), Vector3(0.0, -0.4, 0.0), Vector3.ONE)
	_add_glb(g, "cardboard_box", Vector3(-4.95, bench_top, inner_n + 0.40), Vector3(0.0, 0.25, 0.0), Vector3.ONE * 0.9)
	# Lumber: a log deck along the west gable and a stickered plank stack
	_add_glb(g, "sawmill_log_stack", Vector3(-(W * 0.5 - t) + 1.64, 0.0, 1.2), Vector3(0.0, PI * 0.5, 0.0), Vector3.ONE, Vector3(6.5, 1.8, 3.1))
	var sx := 5.0
	var sz := -1.0
	for bx2: float in [-1.15, 0.0, 1.15]:
		_add_box(g, Vector3(sx + bx2, 0.05, sz), Vector3(0.12, 0.10, 1.2), trim, Vector3.ZERO, false)
	for layer in range(6):
		var ly := 0.10 + float(layer) * 0.095
		_add_box(g, Vector3(sx, ly + 0.025, sz), Vector3(2.6, 0.05, 1.1), mats["timber"], Vector3.ZERO, false)
		if layer < 5:
			for bx3: float in [-1.1, 0.0, 1.1]:
				_add_box(g, Vector3(sx + bx3, ly + 0.0725, sz), Vector3(0.05, 0.045, 1.16), trim, Vector3.ZERO, false)
	_add_blocker(g, Vector3(sx, 0.33, sz), Vector3(2.7, 0.66, 1.2))
	# Crates, barrels and cases
	_spawn_crate(g, Vector3(6.8, 0.0, 4.6), 0.2, 1.15)
	_spawn_crate(g, Vector3(7.75, 0.0, 4.45), -0.4, 1.0)
	_spawn_crate(g, Vector3(6.85, 0.393, 4.62), 0.55, 0.95)
	_spawn_crate(g, Vector3(-6.2, 0.0, 5.0), 1.2, 1.05)
	_add_glb(g, "wine_barrel", Vector3(7.95, 0.0, 3.05), Vector3.ZERO, Vector3.ONE, Vector3(0.75, 0.88, 0.76))
	_add_glb(g, "wine_barrel", Vector3(7.85, 0.0, 1.95), Vector3(0.0, 1.1, 0.0), Vector3.ONE, Vector3(0.75, 0.88, 0.76))
	_add_glb(g, "military_crate", Vector3(-3.0, 0.0, 4.95), Vector3(0.0, 0.1, 0.0), Vector3.ONE * 1.2, Vector3(1.15, 0.19, 0.62))
	_add_glb(g, "ammo_box", Vector3(-3.1, 0.229, 4.95), Vector3(0.0, -0.3, 0.0), Vector3.ONE)

	# Swinging work lamp under the centre truss tie beam
	if _has_prop("hanging_industrial_lamp"):
		var piv := DestructibleProp.SwingingLight.new()
		piv.name = "BarnWorkLampPendulum"
		piv.position = Vector3(0.0, y_tp - 0.40, 0.0)
		piv.length = 1.9
		piv.hit_radius = 0.5
		g.add_child(piv)
		_cyl(piv, Vector3(0.0, -0.35, 0.0), 0.008, 0.70, _trim_mat("iron_dark"), Basis.IDENTITY, 6)
		_add_glb(piv, "hanging_industrial_lamp", Vector3(0.0, -0.70, 0.0), Vector3.ZERO, Vector3.ONE * 0.95)
		piv.add_hit_body(Vector3(0.52, 0.36, 0.52), Vector3(0.0, -1.72, 0.0))
		var wl := OmniLight3D.new()
		wl.light_color = Color(1.0, 0.76, 0.46)
		wl.light_energy = 3.4
		wl.omni_range = 15.0
		wl.omni_attenuation = 1.4
		wl.shadow_enabled = false
		wl.light_volumetric_fog_energy = 0.5
		wl.set_meta("keep_vol_fog", true)
		wl.position = Vector3(0.0, -1.85, 0.0)
		_tag_dynamic(wl)
		piv.add_child(wl)
		if _light_spill_ok():
			var sp := SpotLight3D.new()
			sp.name = "BarnWorkBeam"
			sp.light_color = Color(1.0, 0.80, 0.52)
			sp.light_energy = 7.0
			sp.spot_range = 8.5
			sp.spot_angle = 48.0
			sp.spot_attenuation = 0.9
			sp.light_volumetric_fog_energy = 0.7
			sp.set_meta("keep_vol_fog", true)
			sp.shadow_enabled = true
			sp.position = Vector3(0.0, -1.80, 0.0)
			sp.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
			_tag_dynamic(sp)
			piv.add_child(sp)
	# Outdoor log deck west of the barn
	var olp := Vector2(c.x - 12.5, c.z + 1.5)
	_add_glb(forest_group if forest_group else g, "sawmill_log_stack", Vector3(olp.x, _snow_height_at(olp.x, olp.y), olp.y), Vector3(0.0, PI * 0.5 + 0.08, 0.0), Vector3.ONE, Vector3(6.5, 1.8, 3.1))
	if not OS.has_feature("web") and not _is_compat_renderer():
		_add_reflection_probe(g, Vector3(0.0, 2.6, 0.0), Vector3(W - 0.5, 5.4, D - 0.5), true, 1.0)
	_register_building("Logging Barn", g,
		AABB(Vector3(-W * 0.5 - 0.6, -1.0, -D * 0.5 - 0.6), Vector3(W + 3.6, 10.5, D + 1.2 + f_run)),
		AABB(Vector3(-W * 0.5 + t, -0.3, -D * 0.5 + t), Vector3(W - 2.0 * t, 5.0, D - 2.0 * t)))


func _update_forest_culling(cam_pos: Vector3, outdoor_on: bool) -> void:
	if forest_group and forest_group.visible != outdoor_on:
		forest_group.visible = outdoor_on
	var web := OS.has_feature("web")
	var cull_d := (85.0 if daylight_mode else 58.0) if web else (115.0 if daylight_mode else 72.0)
	for bz: Dictionary in building_zones:
		var grp: Node3D = bz["group"]
		if grp == null or not is_instance_valid(grp):
			continue
		var b: AABB = bz["box"]
		var dx := cam_pos.x - clampf(cam_pos.x, b.position.x, b.end.x)
		var dz := cam_pos.z - clampf(cam_pos.z, b.position.z, b.end.z)
		var want := outdoor_on and (dx * dx + dz * dz) < cull_d * cull_d
		if grp.visible != want:
			grp.visible = want


func _emissive_finish(tint: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.emission_enabled = true
	mat.emission = tint
	mat.emission_energy_multiplier = energy
	return mat


func _mall_particles(parent: Node3D, pos: Vector3, count: int, life: float, size: Vector3,
		tint: Color, dir: Vector3, speed: Vector2, gravity: Vector3, spread: float) -> GPUParticles3D:
	var process_mat := ParticleProcessMaterial.new()
	process_mat.direction = dir
	process_mat.spread = spread
	process_mat.initial_velocity_min = speed.x
	process_mat.initial_velocity_max = speed.y
	process_mat.gravity = gravity
	process_mat.scale_min = 0.4
	process_mat.scale_max = 1.0
	var fleck := BoxMesh.new()
	fleck.size = size
	fleck.material = _emissive_finish(tint, 2.6)
	var particles := GPUParticles3D.new()
	particles.position = pos
	particles.amount = maxi(4, count / 3) if OS.has_feature("web") else count
	particles.lifetime = life
	particles.process_material = process_mat
	particles.draw_pass_1 = fleck
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.visibility_aabb = AABB(Vector3(-5, -3, -5), Vector3(10, 10, 10))
	parent.add_child(particles)
	return particles


## Sky beacon over a mystery box. A tall beacon (> 24 m, e.g. inside the mall) is parented to the world root instead of
## the box, so building distance-culling never hides it and it clears the host building's roof from the approach.
func _dress_box_beacon(box: InteractableObject, beam_h := 24.0) -> void:
	if not mats.has("evidence_beam"):
		var shader := Shader.new()
		shader.code = """
			shader_type spatial;
			render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
			void fragment() {
				float x = abs(UV.x * 2.0 - 1.0);
				float core = exp(-x*x*36.0);
				float haze = pow(max(0.0, 1.0-x), 2.5);
				float height = 1.0-UV.y;
				float alpha = (0.28*core+0.18*haze)*(1.0-smoothstep(0.6,1.0,height));
				ALBEDO = mix(vec3(0.15,0.83,0.93),vec3(1.0,0.66,0.19),core)*2.3;
				ALPHA = alpha*(0.94+0.06*sin(TIME*2.0-height*8.0));
			}"""
		var beam_mat := ShaderMaterial.new()
		beam_mat.shader = shader
		mats["evidence_beam"] = beam_mat
	var quad := QuadMesh.new()
	quad.size = Vector2(2.4 if beam_h <= 24.0 else 3.2, beam_h)
	quad.material = mats["evidence_beam"]
	var detach := beam_h > 24.0 and box.is_inside_tree() and is_inside_tree()
	for angle: float in [0.0, PI * 0.5]:
		var shaft := MeshInstance3D.new()
		shaft.mesh = quad
		shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if detach:
			shaft.name = "%sBeacon%d" % [box.name, int(angle > 0.0)]
			add_child(shaft)
			shaft.global_position = box.global_position + Vector3(0.0, beam_h * 0.5 + 0.72, 0.0)
			shaft.global_rotation = Vector3(0.0, box.global_rotation.y + angle, 0.0)
			_sky_beacons.append(shaft)
		else:
			shaft.position.y = beam_h * 0.5 + 0.72
			shaft.rotation.y = angle
			box.add_child(shaft)
	var gold := _emissive_finish(Color(1.0, 0.60, 0.19), 1.6)
	for side: float in [-1.0, 1.0]:
		_trim(box, Vector3(0, 0.57, side * 0.35), Vector3(1.46, 0.024, 0.022), gold)
		_trim(box, Vector3(side * 0.73, 0.57, 0), Vector3(0.022, 0.024, 0.70), gold)
	var title := _sign_label(box, "MYSTERY BOX", Vector3(0, 2.10, 0), 2.4, 0.009, Color(1.0, 0.84, 0.42))
	title.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	title.outline_size = 4
	_mall_particles(box, Vector3(0, 0.68, 0), 23, 2.0, Vector3.ONE * 0.025,
		Color(1, 0.74, 0.2), Vector3.UP, Vector2(0.45, 1.4), Vector3.UP * 0.2, 23.0)


func _saw_teeth(side: float) -> ArrayMesh:
	# One two-sided silhouette per wheel, with occasional stained teeth.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var teeth := 34
	for i in teeth:
		var a := TAU * float(i) / teeth
		var step := side * TAU / teeth
		var points := [Vector2.from_angle(a) * 1.19, Vector2.from_angle(a + step * 0.89) * 1.39,
			Vector2.from_angle(a + step) * 1.19]
		for face: float in [-1.0, 1.0]:
			for j in 3:
				var p: Vector2 = points[2-j if face == side else j]
				st.set_normal(Vector3(0, 0, face))
				# Ground tool steel; a few teeth carry dried blood
				st.set_color(Color(0.13, 0.035, 0.025) if i % 11 == 4 else Color(0.40, 0.42, 0.44))
				st.add_vertex(Vector3(p.x, p.y, face * 0.028))
	return st.commit()


## Photoreal rip-saw gantry (tools/build_env_props.py trap_ripsaw): I-beam columns + header, belt-driven arbors,
## two toothed 2.4 m blades spinning on their authored pivots, flashing beacons and the cantilevered work light.
## The column colliders are identical to the primitive build's (same frame-local boxes), so the navmesh stays valid.
func _build_rip_saw_glb(tr: InteractableObject, frame: Node3D, fx: Node3D) -> void:
	var inst := _add_glb(frame, "prop_trap_ripsaw", Vector3(0.0, -1.45, 0.0))
	for side: float in [-1.0, 1.0]:
		_add_blocker(frame, Vector3(side * 3.0, 0.28, 0.0), Vector3(0.34, 3.5, 0.55), Vector3.ZERO, "metal")
	if inst:
		tr.trap_blade_node = _find_named(inst, "Blade_L")
		tr.trap_second_blade = _find_named(inst, "Blade_R")
		for bn in ["Beacon_L", "Beacon_R"]:
			var bm := _emissive_part_material(_find_named(inst, bn), Color(1.0, 0.06, 0.03))
			if bm:
				tr.trap_warning_mats.append(bm)
		var wl := _emissive_part_material(_find_named(inst, "WorkLamp"), Color(1.0, 0.86, 0.66))
		if wl:
			wl.emission_energy_multiplier = 2.6
	var work_light := SpotLight3D.new()
	frame.add_child(work_light)
	work_light.position = Vector3(0, 2.31, 1.34)
	work_light.look_at(frame.to_global(Vector3(0, 0.08, 0)))
	work_light.spot_angle = 69
	work_light.spot_range = 8.0
	work_light.spot_attenuation = 0.5
	work_light.light_color = Color(0.79, 0.91, 1.0)
	work_light.light_energy = 7.0
	work_light.shadow_enabled = false
	for side: float in [-1.0, 1.0]:
		var cx := side * 1.37
		var sparks := _mall_particles(fx, Vector3(cx + side * 1.18, -0.38, 0), 48 if OS.has_feature("web") else 96, 0.68,
			Vector3(0.022, 0.085, 0.018), Color(1, 0.52, 0.10), Vector3(-side, 0.72, 0.34),
			Vector2(2.6, 5.4), Vector3.DOWN * 7.0, 21.0)
		sparks.emitting = false
		tr.trap_sparks.append(sparks)
	for path: String in ["res://assets/audio/saw_trap_rev.wav", "res://assets/audio/reload_mech.wav"]:
		if ResourceLoader.exists(path):
			var motor := AudioStreamPlayer3D.new()
			motor.stream = load(path)
			motor.max_distance = 36.0
			motor.unit_size = 7.0
			frame.add_child(motor)
			motor.finished.connect(func():
				if tr.trap_state == InteractableObject.TrapState.ACTIVE: motor.play())
			tr.trap_motor = motor
			break


func _build_rip_saw(tr: InteractableObject, frame: Node3D, fx: Node3D) -> void:
	var steel := _trim_mat("steel")
	var dark := _trim_mat("iron_dark")
	# Brushed tool-steel plate. Object-space triplanar so the PBR maps turn WITH the spinning blade
	# (the shared steel trim is world-triplanar, which would leave a static texture sliding over the disc).
	var blade_finish := (steel as StandardMaterial3D).duplicate() as StandardMaterial3D
	# The shared metal set is black-coated gunmetal: keep its normal / roughness / AO maps for surface detail and give
	# the bare blade a bright tool-steel base colour instead of the coating albedo.
	blade_finish.albedo_texture = null
	blade_finish.uv1_world_triplanar = false
	blade_finish.uv1_scale = Vector3.ONE * 1.6
	blade_finish.albedo_color = Color(0.50, 0.52, 0.54)
	blade_finish.metallic = 0.74
	blade_finish.roughness = 0.44
	blade_finish.normal_scale = 0.6
	var edge := StandardMaterial3D.new()
	edge.vertex_color_use_as_albedo = true
	edge.metallic = 0.62
	edge.roughness = 0.40
	edge.cull_mode = BaseMaterial3D.CULL_DISABLED
	var warning := _emissive_finish(Color(1.0, 0.035, 0.018), 3.2)
	var axis := Basis(Vector3.RIGHT, PI * 0.5)
	if _has_prop("prop_trap_ripsaw"):
		_build_rip_saw_glb(tr, frame, fx)
		return
	_trim(frame, Vector3(0, 2.16, 0), Vector3(6.38, 0.34, 0.52), dark)
	_beam(frame, Vector3(0,2.22,0),Vector3(0,2.46,1.35),0.12,0.14,steel)
	_trim(frame,Vector3(0,2.44,1.35),Vector3(1.16,0.16,0.32),dark)
	_trim(frame,Vector3(0,2.34,1.35),Vector3(1.02,0.035,0.25),mats["bulb_warm"])
	var work_light := SpotLight3D.new()
	frame.add_child(work_light)
	work_light.position = Vector3(0,2.31,1.34)
	work_light.look_at(frame.to_global(Vector3(0,0.08,0)))
	work_light.spot_angle = 69
	work_light.spot_range = 8.0
	work_light.spot_attenuation = 0.5
	work_light.light_color = Color(0.79,0.91,1.0)
	work_light.light_energy = 7.0
	work_light.shadow_enabled = false
	for side: float in [-1.0, 1.0]:
		var x := side * 3.0
		_add_box(frame, Vector3(x, 0.28, 0), Vector3(0.34, 3.5, 0.55), dark)
		_trim(frame, Vector3(x, -1.32, 0), Vector3(0.72, 0.14, 0.92), steel)
		_beam(frame, Vector3(x, 1.1, -0.1), Vector3(x-side, 2.06, -0.1), 0.18, 0.19, steel)
		var lamp := _cyl(frame, Vector3(x, 2.45, 0), 0.16, 0.28, warning)
		lamp.visible = false
		tr.trap_warning_lamps.append(lamp)
		_cyl(frame, Vector3(x, 2.31, 0), 0.21, 0.08, dark)
		var cx := side * 1.37
		_trim(frame, Vector3(cx, 1.15, -0.37), Vector3(0.33, 1.85, 0.32), dark)
		_cyl(frame, Vector3(cx, 0.14, -0.41), 0.43, 0.68, dark, axis, 24)
		for rib in 5:
			_cyl(frame, Vector3(cx, 0.14, -0.72 + 0.11 * rib), 0.46, 0.035, steel, axis, 24)
		var pivot := Node3D.new()
		pivot.position = Vector3(cx, 0.14, 0)
		frame.add_child(pivot)
		if side < 0: tr.trap_blade_node = pivot
		else: tr.trap_second_blade = pivot
		_cyl(pivot, Vector3.ZERO, 1.21, 0.055, blade_finish, axis, 64)
		_cyl(pivot, Vector3(0, 0, 0.034), 0.61, 0.035, dark, axis, 48)
		for j in 5:
			var angle := j * TAU / 5.0
			_cyl(pivot,Vector3(0.41*cos(angle),0.41*sin(angle),0.064),0.062,0.030,blade_finish,axis,6)
		_cyl(pivot, Vector3(0, 0, 0.075), 0.23, 0.12, steel, axis, 16)
		var cutting_edge := MeshInstance3D.new()
		cutting_edge.mesh = _saw_teeth(side)
		cutting_edge.material_override = edge
		pivot.add_child(cutting_edge)
		_trim(frame, Vector3(cx + side * 1.18, -0.48, -0.09), Vector3(0.26, 0.25, 0.42), steel)
		var sparks := _mall_particles(fx, Vector3(cx + side * 1.18, -0.38, 0), 48 if OS.has_feature("web") else 96, 0.68,
			Vector3(0.022, 0.085, 0.018), Color(1, 0.52, 0.10), Vector3(-side, 0.72, 0.34),
			Vector2(2.6, 5.4), Vector3.DOWN * 7.0, 21.0)
		sparks.emitting = false
		tr.trap_sparks.append(sparks)
	_trim(tr, Vector3(0, 0.20, 0.20), Vector3(0.09, 0.35, 0.07), steel, Vector3(0.55, 0, 0))
	_trim(tr, Vector3(0, 0.35, 0.29), Vector3(0.27, 0.07, 0.09), warning)
	_trim(tr, Vector3(0, 0.63, 0), Vector3(1.65, 0.34, 0.075), dark)
	_sign_label(tr, "[E] ACTIVATE RIP-SAW TRAP — 500 PTS", Vector3(0, 0.63, 0.042), 1.55, 0.0024, Color(1, 0.83, 0.45))
	# Keep motor audio separate from hit/switch audio. A short mechanical fallback can loop on its own.
	for path: String in ["res://assets/audio/saw_trap_rev.wav", "res://assets/audio/reload_mech.wav"]:
		if ResourceLoader.exists(path):
			var motor := AudioStreamPlayer3D.new()
			motor.stream = load(path)
			motor.max_distance = 36.0
			motor.unit_size = 7.0
			frame.add_child(motor)
			motor.finished.connect(func():
				if tr.trap_state == InteractableObject.TrapState.ACTIVE: motor.play())
			tr.trap_motor = motor
			break



# The shopping centre uses a local floor datum so both gallery landings and all shop thresholds are coplanar.
func _build_deadline_mall() -> void:
	var g := Node3D.new()
	g.name = "DeadlineMall"
	g.position = MALL_ORIGIN
	mall_group = g
	add_child(g)
	var envelope := AABB(Vector3(-28, -0.5, -26), Vector3(56, 11.5, 52))
	_register_building("Deadline Mall", g, envelope, envelope)
	mats["plaza_plaster"] = _make_pbr("plaster_smooth", 0.78, 0.0, Color(0.92,0.95,1.0), Vector3.ONE*0.42, 0.55, true)
	_build_plaza_entry(g)
	_build_atrium_shell(g)
	_build_mall_gallery(g)
	_build_mall_shops(g)
	_build_atrium_garden(g)
	# 60 m beacon: has to clear the 10.5 m atrium ridge from the plaza approach and the forest road
	_spawn_evidence_chest(g, "MysteryBoxMall", Vector3(0, 0, -14), 0.0, 60.0)
	_build_mall_lighting(g)
	for sp: Vector3 in [Vector3(-11, 0.1, 30), Vector3(11, 0.1, 30),
			Vector3(-3.5, 0.1, 10), Vector3(6, 0.1, 8), Vector3(-21, 0.1, 7), Vector3(22, 0.1, 19),
			Vector3(-23, 0.1, -7), Vector3(22, 0.1, -6), Vector3(-9, 0.1, -18),
			Vector3(8, 0.1, -20), Vector3(-14, 4.5, -18), Vector3(14, 4.5, -10),
			Vector3(0, 4.5, -23), Vector3(0, 4.5, 23)]:
		mall_spawns.append(MALL_ORIGIN + sp)
	_merge_static_boxes(g, 14.0)


func _mall_spawn_gate(open: bool) -> void:
	for point in mall_spawns:
		if open and not spawn_points.has(point):
			spawn_points.append(point)
		elif not open:
			spawn_points.erase(point)


func _mall_slab(g: Node3D, center: Vector3, size: Vector3, material: Material) -> void:
	var slab := _add_box(g, center, size, material)
	var body := slab.get_child(0) as StaticBody3D
	body.set_meta(&"surface_type", "tile")
	body.add_to_group("surface_tile")


func _mall_sign(g: Node3D, pos: Vector3, yaw: float, title: String, width: float, height: float, color: Color) -> void:
	var panel := Node3D.new()
	panel.position = pos
	panel.rotation.y = yaw
	g.add_child(panel)
	_trim(panel, Vector3.ZERO, Vector3(width, height, 0.14), _trim_mat("powder_black"))
	_trim(panel, Vector3(0, -height * 0.42, 0.08), Vector3(width * 0.97, 0.03, 0.028), _emissive_finish(color, 1.5))
	var caption := _sign_label(panel, title, Vector3(0, 0.035, 0.08), width * 0.94, height / 60.0, color)
	caption.outline_size = 2


func _build_plaza_entry(g: Node3D) -> void:
	var stone := _trim_mat("concrete_dark")
	var metal := _trim_mat("steel")
	var snow := StandardMaterial3D.new()
	snow.albedo_texture = load("res://assets/textures/snow_clean_albedo.jpg")
	snow.uv1_triplanar = true
	snow.uv1_world_triplanar = true
	snow.uv1_scale = Vector3.ONE * 0.3
	snow.set_meta(&"surface", "snow")
	# The existing heightfield ends at z=-190.5. Sink the ramp toe into the snow before that edge.
	_beam(g, Vector3(0, -0.08, 32), Vector3(0, -1.83, 40), 12.0, 0.22, snow, true)
	_add_box(g, Vector3(0, -0.24, 29), Vector3(56, 0.48, 6), snow)
	for side: float in [-1.0, 1.0]:
		_add_box(g, Vector3(side * 17, 0.68, 32.0), Vector3(22, 1.36, 0.38), stone)
		_add_box(g, Vector3(side * 27.8, 0.68, 29), Vector3(0.40, 1.36, 6.4), stone)
		for i in 4:
			_trim(g, Vector3(side * (9.0 + 4.6*i), 0.012, 29.1), Vector3(0.10, 0.018, 4.3), mats["old_paper"])
		# Solid front wings leave an eight-metre, full-height opening below the marquee.
		_add_box(g, Vector3(side * 16.0, 3.6, 25.8), Vector3(24, 7.2, 0.4), mats["plaza_plaster"])
		_trim(g, Vector3(side * 15.8, 1.95, 26.04), Vector3(21.6, 2.70, 0.08), metal)
		for j in 6:
			_trim(g, Vector3(side * (6.8 + 3.55*j), 1.97, 26.10), Vector3(3.40, 2.48, 0.04), _glass_material("clear"))
		# Hinged door remnants parked against the jamb. The centre stays clear for large enemies.
		var leaf := Node3D.new()
		leaf.position = Vector3(side * 3.92, 0, 25.55)
		leaf.rotation.y = side * 1.37
		g.add_child(leaf)
		var off := -side * 0.84
		for h: float in [0.09, 1.08, 3.10]:
			_trim(leaf, Vector3(off, h, 0), Vector3(1.68, 0.075, 0.10), metal)
		for ex: float in [0.0, 2.0*off]:
			_trim(leaf, Vector3(ex, 1.55, 0), Vector3(0.06, 3.1, 0.10), metal)
		_trim(leaf, Vector3(off, 0.52, 0), Vector3(1.58, 0.86, 0.045), _glass_material("clear"))
		_broken_transom(leaf, off)
	_add_box(g, Vector3(0, 5.60, 25.8), Vector3(8, 3.2, 0.42), stone)
	_mall_sign(g, Vector3(0, 5.72, 26.15), 0, "DEADLINE PLAZA // MALL", 16, 1.90, Color(0.50, 0.96, 1.0))
	_trim(g, Vector3(0, 4.2, 27.1), Vector3(15, 0.20, 3), metal)
	_trim(g, Vector3(0, 4.08, 28.54), Vector3(14.9, 0.04, 0.06), mats["bulb_warm"])
	var gate := InteractableObject.new()
	gate.name = "MallSecurityGate"
	gate.kind = InteractableObject.Kind.BREACH_GATE
	gate.gate_id = "mall"
	gate.gate_label = "MALL SECURITY GATE"
	gate.cost = 1500
	gate.position = Vector3(0, 0, 25.2)
	gate.collision_layer = 1 | 16
	gate.gate_open_yaw = PI * 0.5
	g.add_child(gate)
	_add_prop_collider(gate, Vector3(8, 3.9, 0.18), Vector3(0, 1.95, 0))
	var leaf := Node3D.new()
	leaf.position.x = -4.0
	gate.add_child(leaf)
	gate.gate_visual = leaf
	for i in 26:
		_trim(leaf, Vector3(0.14 + 0.31*i, 1.97, 0), Vector3(0.045, 3.9, 0.07), metal)
	for i in 7:
		_trim(leaf, Vector3(4, 0.15 + i * 0.60, 0), Vector3(8, 0.065, 0.09), metal)
	_mall_sign(leaf, Vector3(4, 1.67, 0.10), 0, "SECURITY  //  1500 PTS", 3.7, 0.48, Color(1, 0.72, 0.28))
	gate.gate_state_changed.connect(_mall_spawn_gate)
	interactables.append(gate)


func _broken_transom(leaf: Node3D, center_x: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var heights := [2.65, 2.89, 2.47, 3.04, 2.94, 2.30]
	for i in 5:
		var x := center_x - 0.79 + i * 0.316
		var a := Vector3(x, 3.06, 0)
		var b := Vector3(x + 0.316, 3.06, 0)
		var c := Vector3(x, heights[i], 0)
		var d := Vector3(x + 0.316, heights[i+1], 0)
		for v: Vector3 in [a,c,b,b,c,d]:
			st.set_normal(Vector3.BACK)
			st.add_vertex(v)
	var remnant := MeshInstance3D.new()
	remnant.mesh = st.commit()
	remnant.material_override = _glass_material("clear")
	leaf.add_child(remnant)


func _build_atrium_shell(g: Node3D) -> void:
	var tile := (mats["tile"] as StandardMaterial3D).duplicate() as StandardMaterial3D
	tile.albedo_color = Color(0.92, 0.89, 0.83)
	tile.roughness = 0.42
	tile.albedo_texture = load("res://assets/textures/plaster_smooth_albedo.jpg")
	var dark_tile := tile.duplicate() as StandardMaterial3D
	dark_tile.albedo_color = Color(0.27, 0.37, 0.39)
	var inlays: Array[Transform3D] = []
	for col in 28:
		for row in 26:
			if (col + row) % 2 == 0:
				inlays.append(Transform3D(Basis.IDENTITY, Vector3(-27 + col*2, 0.007, -25 + row*2)))
	_mall_slab(g, Vector3(0, -0.24, 0), Vector3(56, 0.48, 52), tile)
	_add_box_multimesh(g, inlays, Vector3(1.995, 0.01, 1.995), dark_tile)
	var carpet := _get_canvas_mat().duplicate() as StandardMaterial3D
	carpet.albedo_texture = load("res://assets/textures/plaster_smooth_albedo.jpg")
	carpet.uv1_scale = Vector3.ONE * 1.8
	carpet.albedo_color = Color(0.90, 0.20, 0.25)
	carpet.metallic_specular = 0.15
	_trim(g, Vector3(0, 0.025, 0), Vector3(4.4, 0.018, 51.5), carpet)
	for side: float in [-1.0, 1.0]:
		_trim(g, Vector3(side*2.11, 0.040, 0), Vector3(0.042, 0.008, 51.5), _trim_mat("galvanized"))
		_add_box(g, Vector3(side*27.8, 3.65, 0), Vector3(0.4, 7.3, 52), mats["plaza_plaster"])
		_add_box(g, Vector3(side*21.75, 7.30, 0), Vector3(12.5, 0.30, 52), _trim_mat("enamel"))
		_add_box(g, Vector3(side*21.75, 2.17, 0), Vector3(12.5, 4.34, 0.30), mats["plaza_plaster"])
	_add_box(g, Vector3(0, 3.65, -25.8), Vector3(56, 7.3, 0.4), mats["plaza_plaster"])
	# Two translucent pitched runs meet along the ridge. White frit and steel ribs repeat at each bay.
	var frost_shader := Shader.new()
	frost_shader.code = """
		shader_type spatial;
		render_mode cull_disabled;
		uniform sampler2D powder : source_color, repeat_enable, filter_linear_mipmap;
		varying vec2 panel;
		void vertex() { panel = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz; }
		void fragment() {
			float grain = texture(powder, panel*0.38).r;
			float joint = abs(fract((panel.y+222.0)/8.6+0.5)-0.5)*8.6;
			float drift = 1.0-smoothstep(0.12,1.05, joint-(grain-0.45)*1.9);
			float frost = clamp(0.15 + grain*0.32 + drift*0.70,0.0,1.0);
			ALBEDO = mix(vec3(0.12,0.31,0.38),vec3(0.82,0.89,0.94),frost);
			EMISSION = mix(vec3(0.10,0.24,0.33),vec3(0.46,0.58,0.66),frost);
			ALPHA = mix(0.30,0.91,frost);
			ROUGHNESS = mix(0.16,0.84,frost);
		}"""
	var frost := ShaderMaterial.new()
	frost.shader = frost_shader
	frost.set_shader_parameter("powder", load("res://assets/textures/snow_clean_albedo.jpg"))
	var mullion := _trim_mat("galvanized")
	for side: float in [-1.0, 1.0]:
		_beam(g, Vector3(side*15.5, 7.32, 0), Vector3(0, 10.5, 0), 52.0, 0.09, frost)
		for i in range(1,7):
			var t := i / 7.0
			_trim(g, Vector3(side*15.5*t, 10.55 - t*3.18, 0), Vector3(0.072, 0.095, 52), mullion)
		for z: float in [-25.8, -17.2, -8.6, 0.0, 8.6, 17.2, 25.8]:
			_beam(g, Vector3(side*15.5, 7.32, z), Vector3(0, 10.5, z), 0.23, 0.24, mullion)
			_beam(g, Vector3(side*15.5, 7.48, z+0.19), Vector3(0, 10.66, z+0.19), 0.25, 0.035, frost)
		for end_z: float in [-25.8, 25.8]:
			for i in 8:
				var x := (i + 0.5) * 1.94
				var h := 3.2 * (1.0 - x/15.5)
				_trim(g, Vector3(side*x, 7.28+h/2, end_z), Vector3(1.95, h, 0.14), frost)
	_trim(g, Vector3(0, 10.56, 0), Vector3(0.24, 0.22, 52), mullion)


func _build_mall_gallery(g: Node3D) -> void:
	var tile := _trim_mat("tile_green")
	var steel := _trim_mat("steel")
	for side: float in [-1.0, 1.0]:
		_mall_slab(g, Vector3(side*13.5, 4.22, 0), Vector3(5, 0.36, 42), tile)
		_kit_railing(g, Vector3(side*11.05, 4.4, -21), Vector3(side*11.05, 4.4, 21), 1.1, steel, steel)
		_kit_railing(g, Vector3(side*15.94, 4.4, -21), Vector3(side*15.94, 4.4, 21), 1.1, steel, steel)
		var x := side*7.6
		var run := _kit_stairs(g, Vector3(x, 4.4, 21), Vector2(0,-1), 4.2, 0.0, tile, steel)
		for sx: float in [-2.13, 2.13]:
			_kit_railing(g, Vector3(x+sx, 4.4, 21), Vector3(x+sx, 0, 21-run), 0.92, steel, steel)
		for z: float in [-18, -8, 2, 12, 20]:
			_add_box(g, Vector3(side*15.65, 2.2, z), Vector3(0.55, 4.4, 0.55), steel)
	for z: float in [-23.4, 23.4]:
		_mall_slab(g, Vector3(0, 4.22, z), Vector3(32, 0.36, 4.8), tile)
		for side: float in [-1.0, 1.0]:
			_kit_railing(g, Vector3(side*15.94, 4.4, z-2.4), Vector3(side*15.94, 4.4, z+2.4), 1.1, steel, steel)
	for side: float in [-1.0,1.0]:
		for z: float in [-15,-5,5,15]:
			_trim(g, Vector3(side*11.01,4.22,z),Vector3(0.08,0.34,9.96),_trim_mat("wood_dark"))
			_trim(g, Vector3(side*10.96,4.12,z),Vector3(0.03,0.038,9.8),mats["bulb_warm"])
	_kit_railing(g, Vector3(-11, 4.4, -21), Vector3(11, 4.4, -21), 1.1, steel, steel)
	for span in [[-11.0,-9.73],[-5.47,5.47],[9.73,11.0]]:
		_kit_railing(g, Vector3(span[0], 4.4, 21), Vector3(span[1], 4.4, 21), 1.1, steel, steel)



func _mall_breakable(g: Node3D, kind: String, pos: Vector3, size: Vector3) -> DestructibleProp:
	var prop := DestructibleProp.new()
	prop.prop_type = kind
	prop.position = pos
	prop.fx_center = Vector3.UP * size.y * 0.5
	_add_prop_collider(prop, size, prop.fx_center)
	prop.visual = Node3D.new()
	prop.add_child(prop.visual)
	g.add_child(prop)
	return prop


func _shop_glass(g: Node3D, pos: Vector3, size: Vector3) -> void:
	var glass := _mall_breakable(g, "glass", pos, size)
	_trim(glass.visual, glass.fx_center, size, _glass_material("clear"))
	var rail := _trim_mat("galvanized")
	for ex: float in [-0.5, 0.5]:
		for ez: float in [-0.5, 0.5]:
			_trim(glass.visual, Vector3(ex*size.x, size.y*0.5, ez*size.z), Vector3(0.028, size.y, 0.028), rail)
	for y: float in [0.03, size.y]:
		_trim(glass.visual, Vector3(0, y, 0), Vector3(size.x+0.04, 0.032, size.z+0.04), rail)


func _mall_planter(g: Node3D, pos: Vector3) -> void:
	var pot := _mall_breakable(g, "planter", pos, Vector3(0.82, 0.85, 0.82))
	var bowl := MeshInstance3D.new()
	bowl.mesh = _lathe_mesh(PackedVector2Array([Vector2(0.25,0),Vector2(0.32,0.08),
		Vector2(0.45,0.73),Vector2(0.47,0.78),Vector2(0.45,0.82),Vector2(0.40,0.82),Vector2(0.38,0.71)]))
	bowl.material_override = _trim_mat("tile_green")
	pot.visual.add_child(bowl)
	_cyl(pot.visual, Vector3(0,0.72,0), 0.395, 0.05, _trim_mat("wood_dark"))
	_add_glb(pot.visual, "undergrowth_fern", Vector3(0,0.75,0), Vector3.ZERO, Vector3.ONE * 0.85)


func _mall_kiosk(g: Node3D, pos: Vector3, yaw: float, id: String, title: String, price: int, tint: Color) -> void:
	var kiosk := _spawn_perk(g, "MallPerk_" + id, id, title, price, pos, yaw)
	_mall_sign(kiosk, Vector3(0, 2.20, 0.05), 0, "%s  //  %d PTS" % [title, price], 2.65, 0.47, tint)
	var enamel := _emissive_finish(tint, 0.85)
	for x: float in [-0.46, 0.46]:
		_trim(kiosk, Vector3(x, 1.08, 0.27), Vector3(0.045, 1.56, 0.025), enamel)


func _build_mall_shops(g: Node3D) -> void:
	# Each bay opens onto the concourse through two broad gaps in the storefront glass.
	var names := ["OUTDOOR & TACTICAL SURPLUS", "APEX PHARMACY & CLINIC",
		"NORTHSTAR ELECTRONICS & ARCADE", "PLAZA CAFÉ & FOOD COURT"]
	var colors := [Color(0.95,0.72,0.37), Color(0.42,1,0.74), Color(0.48,0.77,1), Color(1,0.48,0.45)]
	for i in 4:
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := 12.8 if i < 2 else -12.8
		var yaw := -side*PI/2
		var store_light: Color = colors[i]
		_mall_sign(g, Vector3(side*15.3, 3.56, z), yaw, names[i], 12.3, 1.03, store_light)
		for off: float in [-8.3, 0, 8.3]:
			_shop_glass(g, Vector3(side*15.65, 0.03, z+off), Vector3(0.08, 2.76, 3.42))
		for off: float in [-5.8, 5.8]:
			_mall_planter(g, Vector3(side*14.1, 0, z+off))
		var ceiling := _spawn_fluoro_fixture(g, Vector3(side*20.5,3.65,z), null, 7.12)
		ceiling.flicker = false
		ceiling.set_process(false)
		for off: float in [-6.4,6.4]:
			_trim(g, Vector3(side*20.5, 6.93, z+off), Vector3(7.8, 0.10, 0.38), _trim_mat("enamel"))
			_trim(g, Vector3(side*20.5, 6.86, z+off), Vector3(7.5, 0.045, 0.22), mats["bulb_warm"])
		var case_mat := _trim_mat("wood_dark") if i % 2 == 0 else _trim_mat("enamel")
		_add_box(g, Vector3(side*22.4, 0.39, z+2.7), Vector3(1.20, 0.78, 4.2), case_mat)
		_shop_glass(g, Vector3(side*22.4, 0.78, z+2.7), Vector3(1.13, 0.49, 4.08))
		match i:
			0:
				var mount := _spawn_wall_buy(g, "MallArmoryCrossbow", 15, 3500, 300, Vector3(-27.41, 1.48, z), yaw)
				mount.wall_buy_id = "explosive_crossbow"
				mount.weapon_label = "EXPLOSIVE CROSSBOW"
				_mall_sign(g, Vector3(-27.48, 2.43, z), yaw, "EXPLOSIVE CROSSBOW  //  3500 PTS", 4.35, 0.62, store_light)
				for row in 2:
					for col in 3:
						_spawn_crate(g, Vector3(-25.5 + row, 0, z-7+col*1.4), 0.1*col, 1.4)
				# Steel slat racks with empty hooks flank the mounted armory display.
				for off: float in [-4.6,4.6]:
					for h: float in [0.70,1.22,1.74]:
						_trim(g, Vector3(-27.36,h,z+off), Vector3(0.20,0.09,3.2), _trim_mat("steel"))
						for j in 4:
							_trim(g, Vector3(-27.15,h+0.05,z+off-1.1+j*0.7), Vector3(0.36,0.09,0.07), _trim_mat("iron_dark"))
				_beam(g, Vector3(-27.45,3.45,z-6.5), Vector3(-25.8,2.92,z-6.5), 4.7, 0.06, _get_canvas_mat())
				_add_glb(g, "ammo_box", Vector3(-22.4,0.79,z+2.5), Vector3.ZERO, Vector3.ONE*0.7)
			1:
				_mall_kiosk(g, Vector3(27.16,0,z-3.7), yaw, "staminup", "STAMIN-UP", 1750, Color(1,0.66,0.18))
				for h: float in [0.58,1.25,1.92]:
					_trim(g, Vector3(27.22,h,z+4.6), Vector3(0.64,0.065,6.2), _trim_mat("enamel"))
					for j in 6:
						_add_glb(g, "medical_box", Vector3(27.16,h+0.034,z+2.1+j), Vector3(0,yaw,0), Vector3.ONE*0.66)
				_add_glb(g, "medical_box", Vector3(22.4,0.79,z+3.1), Vector3.ZERO, Vector3.ONE*0.7)
			2:
				_mall_kiosk(g, Vector3(-27.16,0,z-4.7), yaw, "deadshot", "DEADSHOT DAIQUIRI", 1500, Color(0.49,0.88,1))
				var crt_colors := [Color(0.10,0.55,0.50),Color(0.52,0.21,0.43),Color(0.17,0.40,0.65)]
				for j in 3:
					var cz := z+2.0+j*2.45
					_add_box(g, Vector3(-26.75,0.52,cz), Vector3(1.35,1.04,2.35), _trim_mat("powder_black"))
					_trim(g, Vector3(-26.84,1.65,cz), Vector3(0.68,1.22,1.8), _trim_mat("iron_dark"))
					_trim(g, Vector3(-26.48,1.67,cz), Vector3(0.055,0.92,1.54), _emissive_finish(crt_colors[j],1.2))
					_mall_sign(g, Vector3(-26.43,1.68,cz), yaw, ["INSERT COIN","CONTINUE?","NO SIGNAL"][j], 1.1, 0.21, Color(0.72,0.96,1))
			3:
				_mall_kiosk(g, Vector3(27.16,0,z-5.5), yaw, "blastshield", "BLAST SHIELD", 2000, Color(0.92,0.42,1))
				_mall_sign(g, Vector3(27.46,2.95,z+4.0), yaw, "ESPRESSO   •   PASTRIES", 5.5, 0.8, store_light)
				for off: float in [-8,-3,6]:
					var tp := Vector3(19.5,0,z+off)
					_spawn_destructible(g, "furniture", "wooden_table", tp, Vector3.ZERO, Vector3.ONE,
						Vector3(1.60,0.76,0.84),Vector3(0,0.38,0))
					for chair_side: float in [-1.0,1.0]:
						_spawn_destructible(g,"furniture","wooden_chair",tp+Vector3(0,0,chair_side*0.85),
							Vector3(0,PI if chair_side<0 else 0.0,0),Vector3.ONE,Vector3(0.42,0.92,0.41),Vector3(0,0.46,0))
				for j in 3:
					var stack_height := 1.08 if j == 1 else 0.54
					var cartons := _mall_breakable(g, "furniture", Vector3(25.4+j*0.72,0,z+8.5), Vector3(0.68,stack_height,0.56))
					_add_glb(cartons.visual, "cardboard_box", Vector3.ZERO)
					if j == 1:
						_add_glb(cartons.visual, "cardboard_box", Vector3(0,0.54,0))


func _build_atrium_garden(g: Node3D) -> void:
	var stone := _trim_mat("tile_green")
	# Retain the leafless winter mesh and its bark relief. Pale paper bark shows through
	# the charcoal cracks in the original scan.
	var bark_shader := Shader.new()
	bark_shader.code = """
		shader_type spatial;
		uniform sampler2D bark : source_color, repeat_enable, filter_linear_mipmap;
		uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
		void fragment() {
			vec3 sample_bark = texture(bark,UV).rgb;
			float grain = dot(sample_bark,vec3(0.3,0.59,0.11));
			ALBEDO = mix(vec3(0.09,0.085,0.07), vec3(0.79,0.75,0.66), smoothstep(0.035,0.19,grain));
			NORMAL_MAP = texture(relief,UV).rgb;
			ROUGHNESS = 0.88;
		}"""
	var paper_bark := ShaderMaterial.new()
	paper_bark.shader = bark_shader
	paper_bark.set_shader_parameter("bark", load("res://assets/models/dead_winter_tree_dark_bark_albedo.jpg"))
	paper_bark.set_shader_parameter("relief", load("res://assets/models/dead_winter_tree_bark_pine_normal.jpg"))
	_add_box(g, Vector3(0, 0.33, -1), Vector3(4.9, 0.66, 8.2), stone)
	_trim(g, Vector3(0,0.69,-1), Vector3(4.6,0.07,7.9), _trim_mat("wood_dark"))
	for side: float in [-1.0,1.0]:
		_trim(g, Vector3(side*2.42,0.74,-1), Vector3(0.28,0.19,8.4), stone)
		_trim(g, Vector3(0,0.74,-1+side*4.05), Vector3(4.9,0.19,0.28), stone)
		_add_glb(g, "dead_winter_tree", Vector3(side*0.55,0.72,-1+side*2.1), Vector3(0,side,0), Vector3.ONE*0.61, Vector3.ZERO, paper_bark)
		for z: float in [-2.8,1.3]:
			var x := side*3.6
			_add_box(g, Vector3(x,0.42,z), Vector3(0.64,0.16,2.60), mats["wood_carved"])
			for end_z: float in [-0.86,0.86]:
				_trim(g, Vector3(x,0.18,z+end_z), Vector3(0.40,0.36,0.14), _trim_mat("iron_dark"))
			_trim(g, Vector3(x-side*0.27,0.80,z), Vector3(0.085,0.46,2.6), mats["wood_carved"])
	# A backlit station clock gives both floors an orientation point beyond the winter garden.
	var clock_face := _emissive_finish(Color(0.92,0.88,0.72),0.6)
	var axis := Basis(Vector3.RIGHT,PI*0.5)
	_cyl(g, Vector3(0,7.24,-25.45),1.55,0.14,_trim_mat("steel"),axis,64)
	_cyl(g, Vector3(0,7.24,-25.35),1.45,0.07,clock_face,axis,64)
	for tick in 12:
		var angle := tick*TAU/12
		_trim(g,Vector3(1.24*sin(angle),7.24+1.24*cos(angle),-25.28),Vector3(0.055,0.18,0.035),_trim_mat("iron_dark"),Vector3(0,0,-angle))
	_beam(g,Vector3(0,7.24,-25.25),Vector3(-0.54,7.64,-25.25),0.092,0.05,_trim_mat("iron_dark"))
	_beam(g,Vector3(0,7.24,-25.23),Vector3(0.19,8.34,-25.23),0.055,0.04,_trim_mat("iron_dark"))
	for side: float in [-1.0,1.0]:
		_mall_sign(g,Vector3(side*7.6,5.95,-25.45),0,"WEST  •  ARCADE" if side<0 else "EAST  •  FOOD COURT",7.8,0.64,Color(0.58,0.91,0.89))
		for j in 3:
			var x := side*(4.5+j*3.2)
			_trim(g,Vector3(x,2.12,-25.51),Vector3(2.9,3.32,0.12),_trim_mat("galvanized"))
			_trim(g,Vector3(x,2.12,-25.43),Vector3(2.75,3.15,0.06),_trim_mat("tile_green"))
	# Plaza relay shares the extraction timer and power/wave requirements with the field radio.
	var relay := InteractableObject.new()
	relay.name = "PlazaExtractionRelay"
	relay.kind = InteractableObject.Kind.EXFIL_RADIO
	relay.collision_layer = 1 | 16
	relay.position = Vector3(0,4.4,-24.7)
	g.add_child(relay)
	_add_prop_collider(relay, Vector3(1.1,1.55,0.64), Vector3(0,0.775,0))
	_add_glb(relay,"military_crate",Vector3.ZERO,Vector3.ZERO,Vector3.ONE*1.3)
	_trim(relay,Vector3(0,1.02,0),Vector3(0.98,0.52,0.58),_trim_mat("iron_dark"))
	_cyl(relay,Vector3(-0.38,1.74,0),0.024,1.3,_trim_mat("steel"))
	relay.lamp_mat = _emissive_finish(Color(0.24,0.95,0.85),2.0)
	_cyl(relay,Vector3(0.30,1.4,0),0.10,0.20,relay.lamp_mat)
	var status_lamp := OmniLight3D.new()
	status_lamp.position = Vector3(0.3,1.5,0.15)
	status_lamp.omni_range = 2.2
	status_lamp.shadow_enabled = false
	relay.add_child(status_lamp)
	relay.glow_light = status_lamp
	var antenna := Vector3(0,10.54,-24.7)
	_cyl(g,antenna+Vector3.UP*0.45,0.09,0.9,_trim_mat("steel"))
	_cyl(g,antenna+Vector3.UP,0.22,0.26,_emissive_finish(Color(0.22,0.80,0.72),1.5))
	var flare := _cyl(g,antenna+Vector3.UP*1.32,0.19,0.30,_emissive_finish(Color(1.0,0.21,0.07),5.5))
	flare.visible = false
	_evac_flare_nodes.append(flare)
	_mall_sign(relay, Vector3(0,2.35,0),0,"PLAZA EVAC  //  RADIO RELAY",4.9,0.64, Color(0.52,1.0,0.81))
	_mall_sign(g, Vector3(0,4.02,20.81),PI,"UPPER GALLERY  •  EVAC RADIO",7.1,0.52,Color(0.58,1,0.85))
	interactables.append(relay)


func _mall_fill(g: Node3D, pos: Vector3, tint: Color, radius: float, energy: float) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = radius
	light.omni_attenuation = 0.38
	light.shadow_enabled = false
	light.light_volumetric_fog_energy = 0.0
	g.add_child(light)


func _build_mall_lighting(g: Node3D) -> void:
	var hero := SpotLight3D.new()
	hero.position = Vector3(0,10.25,-0.5)
	hero.rotation.x = -PI/2
	hero.light_color = Color(0.81,0.91,1.0)
	hero.light_energy = 7.0
	hero.spot_range = 26
	hero.spot_angle = 67
	hero.spot_attenuation = 0.62
	hero.shadow_enabled = true
	hero.set_meta("hero_shadow",true)
	g.add_child(hero)
	_mall_fill(g,Vector3(0,3.5,29),Color(0.70,0.91,1),22.0,4.2)
	for z: float in [-14.0,14.0]:
		_mall_fill(g,Vector3(0,5.7,z),Color(0.76,0.88,1),24.0,4.0)
		for side: float in [-1.0,1.0]:
			_mall_fill(g,Vector3(side*21.5,3.9,z), Color(1,0.88,0.74),17.5,3.4)
			if not OS.has_feature("web"):
				_mall_fill(g,Vector3(side*11.4,5.9,z),Color(0.73,0.87,1),14.0,1.5)
	for x: float in [-11.2,11.2]:
		for z: float in [-19.5,-6.5,6.5,19.5]:
			for off: float in [-3.3,3.3]:
				_cyl(g,Vector3(x,7.96,z+off),0.025,0.50,_trim_mat("steel"))
			_trim(g,Vector3(x,7.70,z),Vector3(0.42,0.14,8.4),_trim_mat("steel"))
			_trim(g,Vector3(x,7.61,z),Vector3(0.30,0.04,8.24),mats["bulb_warm"])
	if not OS.has_feature("web"):
		var probe := _add_reflection_probe(g,Vector3(0,4.7,0),Vector3(55,10,51),true,1.25)
		probe.ambient_mode = ReflectionProbe.AMBIENT_ENVIRONMENT



func _update_plaza_ambient(cam_pos: Vector3) -> void:
	# Fade the camera's indirect skylight across the parking apron. Direct lights still model
	# each fixture; the ambient term makes people, signs and shelves readable between fixtures.
	var weight := smoothstep(0.0, 15.0, -181.0 - cam_pos.z) * (1.0 - smoothstep(28.0, 33.0, absf(cam_pos.x)))
	if is_equal_approx(weight, _mall_ambient_weight):
		return
	_mall_ambient_weight = weight
	var env := world_env.environment
	var night := Color(0.018, 0.022, 0.030) if _is_compat_renderer() else Color(0.008, 0.010, 0.014)
	var base_energy := 0.78 if daylight_mode else _night_ambient_energy()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY if daylight_mode and weight == 0.0 else Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_sky_contribution = (1.0-weight)*0.78 if daylight_mode else 0.0
	env.ambient_light_color = night.lerp(Color(0.88,0.91,1.0), weight)
	env.ambient_light_energy = lerpf(base_energy, 1.65, weight)


# =====================================================================================================================
# LIVING ASYLUM (Overnight Wave 3C). Horde build only: CampaignWorld builds its own chapters and never reaches here.
# Every node below is visual: meshes without colliders, materials, particles and accent lights. Nothing adds, moves or
# resizes a StaticBody3D / CollisionShape3D, so _nav_signature() and the baked navmesh stay exactly as they were.
# Extra lights exist only where _light_spill_ok() (Forward+ desktop). Compatibility / WebGL2 keeps the emissive half of
# every effect plus cheap additive floor pools, and the denser desktop particles (firebox embers, cryo bubbles) never
# reach the web build. Materials reuse feature sets already in the level, so no new shader variants are compiled there.
# =====================================================================================================================

func _build_asylum_life() -> void:
	if _life != null and is_instance_valid(_life):
		return
	var life := AsylumLife.new()
	life.name = "AsylumLife"
	life.setup(self)
	add_child(life)
	_life = life
	var rich := _light_spill_ok()
	var puff: Texture2D = (load("res://assets/textures/smoke_puff.png") as Texture2D) if ResourceLoader.exists("res://assets/textures/smoke_puff.png") else null
	var hiss: AudioStream = (load("res://assets/audio/siege_vent.wav") as AudioStream) if ResourceLoader.exists("res://assets/audio/siege_vent.wav") else null
	var gates := {}
	for inter: InteractableObject in interactables:
		if is_instance_valid(inter) and inter.kind == InteractableObject.Kind.BREACH_GATE:
			gates[inter.gate_id] = inter

	# --- Draughts: every slack cable sways about its own chord; the lobby work lamp and the courtyard lantern swing
	for c: Dictionary in _sag_cables:
		life.add_cable(c["mi"] as MeshInstance3D, c["a"], c["b"], float(c["sag"]))
	if lobby_group and _lobby_work_lamp and is_instance_valid(_lobby_work_lamp):
		# The work lamp hung 1.5 m short of the 7.0 m ceiling: a ceiling rose and a drop rod now carry it from the plaster
		var top := _lobby_work_lamp.global_position
		var rose_y := 7.0
		_cyl(lobby_group, Vector3(top.x, rose_y - 0.03, top.z), 0.075, 0.06, _trim_mat("iron_dark"), Basis.IDENTITY, 16)
		var lp := Node3D.new()
		lp.name = "WorkLampPendulum"
		lobby_group.add_child(lp)
		lp.global_position = Vector3(top.x, rose_y - 0.06, top.z)
		var rod_len := (rose_y - 0.06) - (top.y - 0.01)
		_cyl(lp, Vector3(0.0, -rod_len * 0.5, 0.0), 0.009, rod_len, _trim_mat("iron_dark"), Basis.IDENTITY, 8)
		_lobby_work_lamp.reparent(lp, true)
		life.add_pendulum(lp, 0.011, 3.4, 0.0)
	if courtyard_group and not _court_lantern_parts.is_empty():
		var lan := Node3D.new()
		lan.name = "LanternPendulum"
		courtyard_group.add_child(lan)
		lan.global_position = _court_lantern_hook
		for n: Node3D in _court_lantern_parts:
			if is_instance_valid(n):
				n.reparent(lan, true)
		life.add_pendulum(lan, 0.032, 1.45, 1.0)

	# --- Failing fluorescent ballasts down the Bio-Lab transfer corridor (the original fixture keeps the middle bay)
	if biolab_group:
		var t1 := atan2(BIOLAB_CORRIDOR_Y, 7.0)
		for spec: Vector2 in [Vector2(-24.4, 0.85), Vector2(-36.4, 0.42)]:
			var bz := spec.x
			var on_ramp := bz > -27.3
			var fy := BIOLAB_CORRIDOR_Y * clampf((-20.3 - bz) / 7.0, 0.0, 1.0) if on_ramp else BIOLAB_CORRIDOR_Y
			_life_ballast(life, biolab_group, Vector3(-30.0, 4.66, bz), 4.9, fy, t1 if on_ramp else 0.0, spec.y, puff)

	# --- Rotating lockdown beacons over every breach gate: amber while the gate is sealed, wound down once it is bought,
	#     red and racing during a grid blackout, flaring when the director stages an arrival nearby
	var hm_top := _morgue_floor_h() + 0.03
	if lobby_group:
		_life_beacon(life, lobby_group, Vector3(9.95, 4.62, 3.25), -PI * 0.5, 0.20, gates.get("boiler"))
		_life_beacon(life, lobby_group, Vector3(-9.975, 3.62, -4.6), PI * 0.5, 0.20, gates.get("biolab"))
	if morgue_group:
		var h_m := _morgue_floor_h()
		_life_beacon(life, morgue_group, Vector3(-18.62, h_m + 4.52, -48.5), PI * 0.5, 0.0, gates.get("morgue"))
		_life_beacon(life, morgue_group, Vector3(-30.35, hm_top + 3.30, -40.6), PI, 0.20, gates.get("biolab_morgue"))

	# --- Furnace firelight (light + firebox face + floor pool as one fire), embers out of the ajar firebox doors
	life.setup_fire(_furnace_lights, _firebox_mat, _furnace_glow_mat, boiler_group)
	if boiler_group and puff:
		for bz2: float in [-2.8, 5.8]:
			# Safety valves on the drum crowns lift with a hiss now and then (twice in quick succession at times)
			_life_burst_vent(life, boiler_group, Vector3(23.6, 3.25, bz2 + 0.35), puff, Vector3(0.12, 1.0, 0.05), Vector2(13.0, 27.0), hiss)
			if rich and not _furnace_lights.is_empty():
				_life_embers(boiler_group, Vector3(21.72, 1.36, bz2), puff)

	# --- Morgue cold storage: vapour spilling from the open drawer and curling out under the PVC strip curtain
	if morgue_group and puff:
		var h_m2 := _morgue_floor_h()
		# The open cell (unit x = -33, door hinged on its left and swung 30 deg) pours out through the gap at the door's
		# free edge and sinks as it thins
		_life_cold_vapor(morgue_group, Vector3(-32.70, h_m2 + 0.62, -55.30), puff, Vector3(0.35, -0.15, 1.0), Vector2(0.10, 0.20), Vector3(0.0, -0.035, 0.0), 2.0, 0.42, 18.0)
		# Under the strip curtain the draught is broader and better lit: two thin seeps with a smaller albedo lift
		for cz: float in [-49.3, -47.7]:
			_life_cold_vapor(morgue_group, Vector3(-18.95, h_m2 + 0.24, cz), puff, Vector3(1.0, 0.02, 0.0), Vector2(0.16, 0.30), Vector3(0.0, -0.012, 0.0), 2.6, 0.42, 30.0, 1.1, 8)

	# --- Bio-containment: breathing cryo vessels, CRT phosphor flicker with rolling scan bars, status lamps, pipe leak
	if biolab_group:
		var cg := biolab_group.get_node_or_null("ContainmentGlow") as Light3D
		life.setup_pods(_biolab_fluid_mat, cg, _biolab_pod_lights, biolab_group, Vector3(-27.0, 0.0, -6.0))
		life.setup_crt(_biolab_screen_mat, _biolab_lamp_mat, biolab_group)
		if rich and puff:
			for pod: Node3D in _life_pods:
				if is_instance_valid(pod):
					_life_pod_bubbles(biolab_group, pod, puff)
		if _biolab_screen_mat != null and not _life_consoles.is_empty():
			var grad := Gradient.new()
			grad.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
			grad.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
			grad.add_point(0.5, Color(1.0, 1.0, 1.0, 1.0))
			var band := GradientTexture2D.new()
			band.gradient = grad
			band.width = 4
			band.height = 64
			band.fill_from = Vector2(0.0, 0.0)
			band.fill_to = Vector2(0.0, 1.0)
			var bar_m := StandardMaterial3D.new()
			bar_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			bar_m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			bar_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			bar_m.albedo_texture = band
			bar_m.albedo_color = Color(0.62, 1.0, 0.70, 0.16)
			for cons: Node3D in _life_consoles:
				if not is_instance_valid(cons):
					continue
				# One roll bar per CRT face, inside that face's rounded bezel: the faces are read from the console's own
				# "Screen" part now, before the static batcher folds the GLB parts into MultiMeshes
				var ph0 := life.rng.randf()
				var spd0 := life.rng.randf_range(0.28, 0.40)
				var fi := 0
				for face: AABB in _console_crt_faces(cons):
					if face.size.x < 0.1 or face.size.y < 0.08:
						continue
					var inset := 0.012
					var bh := clampf(face.size.y * 0.1, 0.02, 0.036)
					var bar_q := QuadMesh.new()
					bar_q.size = Vector2(face.size.x - inset * 2.0, bh)
					var bar := MeshInstance3D.new()
					bar.name = "CRTScanBar"
					bar.mesh = bar_q
					bar.material_override = bar_m
					bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					bar.set_meta(&"no_batch", true)
					var fc := face.get_center()
					bar.position = Vector3(fc.x, fc.y, face.end.z + 0.0015)
					cons.add_child(bar)
					# Both tubes of a console share the video timing (one roll rate, slightly drifted), not one phase
					life.add_scan_bar(bar, face.end.y - inset - bh * 0.5, face.position.y + inset + bh * 0.5,
						fmod(ph0 + 0.37 * fi, 1.0), spd0 * (1.0 + 0.035 * fi))
					fi += 1
		if puff:
			_life_burst_vent(life, biolab_group, Vector3(-32.0, 4.2, -36.6), puff, Vector3(0.55, -0.25, 0.0), Vector2(16.0, 34.0), hiss)


func _console_crt_faces(cons: Node3D) -> Array[AABB]:
	# The tube faces of a console's "Screen" part, in console space: its triangles grouped by touching extent, first
	# across x and then up y inside each column, so side-by-side and stacked monitors each come out as one box
	var out: Array[AABB] = []
	var scr := _find_named(cons, "Screen") as MeshInstance3D
	if scr == null or scr.mesh == null or not scr.is_inside_tree() or not cons.is_inside_tree():
		return out
	var xf := cons.global_transform.affine_inverse() * scr.global_transform
	var boxes: Array[AABB] = []
	for s in range(scr.mesh.get_surface_count()):
		var arr := scr.mesh.surface_get_arrays(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx := PackedInt32Array()
		if arr[Mesh.ARRAY_INDEX] is PackedInt32Array:
			idx = arr[Mesh.ARRAY_INDEX]
		var n := idx.size() if not idx.is_empty() else vs.size()
		for i in range(0, n - 2, 3):
			var a := xf * vs[idx[i] if not idx.is_empty() else i]
			var b := xf * vs[idx[i + 1] if not idx.is_empty() else i + 1]
			var c := xf * vs[idx[i + 2] if not idx.is_empty() else i + 2]
			boxes.append(AABB(a, Vector3.ZERO).expand(b).expand(c))
	boxes.sort_custom(func(p: AABB, q: AABB) -> bool: return p.position.x < q.position.x)
	var cols: Array[Array] = []
	var col_end := -INF
	for bx: AABB in boxes:
		if cols.is_empty() or bx.position.x > col_end + 0.004:
			cols.append([bx])
			col_end = bx.end.x
		else:
			cols[cols.size() - 1].append(bx)
			col_end = maxf(col_end, bx.end.x)
	for col: Array in cols:
		col.sort_custom(func(p: AABB, q: AABB) -> bool: return p.position.y < q.position.y)
		var cur := AABB()
		var have := false
		for bx: AABB in col:
			if have and bx.position.y <= cur.end.y + 0.004:
				cur = cur.merge(bx)
			else:
				if have:
					out.append(cur)
				cur = bx
				have = true
		if have:
			out.append(cur)
	return out


func _life_floor_pool(parent: Node3D, pos: Vector3, size: Vector2, tilt: float, col: Color, puff: Texture2D) -> StandardMaterial3D:
	# Compatibility / WebGL2 stand-in for an accent light: an additive glow pooled on the floor (same material features as
	# the furnace floor glow, so no new shader variant; no light, so the 8-lights-per-object budget is untouched)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = puff
	m.albedo_color = col
	var q := _floor_quad(parent, pos, size, 0.0, m, 28.0)
	q.rotation.x = tilt
	return m


func _life_ballast(life: AsylumLife, parent: Node3D, pos: Vector3, ceil_y: float, floor_y: float, floor_tilt: float, severity: float,
		puff: Texture2D) -> void:
	# Twin-tube service fluorescent on drop rods with a wire guard. Its own tube material (so it fails on its own rhythm),
	# separate cathode-end caps that glow orange while the ballast fights to strike the tube, no collider (ceiling height)
	var root := Node3D.new()
	root.name = "FailingBallastFixture"
	root.position = pos
	parent.add_child(root)
	var iron := _trim_mat("iron_dark")
	_trim(root, Vector3.ZERO, Vector3(1.28, 0.06, 0.20), _trim_mat("enamel"))
	for ex: float in [-0.655, 0.655]:
		_trim(root, Vector3(ex, -0.012, 0.0), Vector3(0.03, 0.085, 0.21), iron)
	var tube := StandardMaterial3D.new()
	tube.albedo_color = Color(0.86, 1.0, 0.95)
	tube.emission_enabled = true
	tube.emission = Color(0.60, 1.0, 0.86)
	tube.emission_energy_multiplier = 2.6
	tube.roughness = 0.3
	var cath := StandardMaterial3D.new()
	cath.albedo_color = Color(0.80, 0.84, 0.82)
	cath.emission_enabled = true
	cath.emission = Color(1.0, 0.46, 0.16)
	cath.emission_energy_multiplier = 0.0
	cath.roughness = 0.3
	for zt: float in [-0.05, 0.05]:
		_cyl(root, Vector3(0.0, -0.046, zt), 0.0155, 1.12, tube, Basis(Vector3.FORWARD, PI * 0.5), 10)
		for sx: float in [-0.59, 0.59]:
			_cyl(root, Vector3(sx, -0.046, zt), 0.0157, 0.06, cath, Basis(Vector3.FORWARD, PI * 0.5), 10)
	for gz: float in [-0.085, 0.085]:
		_cyl(root, Vector3(0.0, -0.074, gz), 0.0035, 1.24, iron, Basis(Vector3.FORWARD, PI * 0.5), 6)
	for gx: float in [-0.42, 0.0, 0.42]:
		_cyl(root, Vector3(gx, -0.074, 0.0), 0.0035, 0.174, iron, Basis(Vector3.RIGHT, PI * 0.5), 6)
	var rod_h := maxf(0.05, ceil_y - pos.y - 0.03)
	for rx: float in [-0.5, 0.5]:
		_cyl(root, Vector3(rx, 0.03 + rod_h * 0.5, 0.0), 0.005, rod_h, iron, Basis.IDENTITY, 6)
	var light: OmniLight3D = null
	var pool: StandardMaterial3D = null
	if _light_spill_ok():
		light = OmniLight3D.new()
		light.name = "BallastLight"
		light.light_color = Color(0.64, 0.88, 1.0)
		light.light_energy = 2.3
		light.omni_range = 7.5
		light.shadow_enabled = false
		light.position = Vector3(0.0, -0.22, 0.0)
		_tag_dynamic(light)
		root.add_child(light)
	elif puff:
		pool = _life_floor_pool(parent, Vector3(pos.x, floor_y + 0.012, pos.z), Vector2(3.0, 2.4), floor_tilt, Color(0.55, 0.86, 1.0, 0.27), puff)
	life.add_ballast(tube, cath, light, pool, pos, severity, parent)


func _life_beacon(life: AsylumLife, parent: Node3D, mount: Vector3, yaw: float, standoff: float, gate: InteractableObject) -> void:
	# Rotating warning beacon: cast base, amber lens with a domed cap inside a cylindrical wire guard, a mirror and bulb
	# turning inside. Wall units sit on a steel L-bracket (local +Z points away from the wall); roof units on a base plate.
	var root := Node3D.new()
	root.name = "LockdownBeacon"
	root.position = mount
	root.rotation.y = yaw
	parent.add_child(root)
	var iron := _trim_mat("iron_dark")
	var steel := _trim_mat("steel")
	if standoff > 0.01:
		_trim(root, Vector3(0.0, -0.05, 0.006), Vector3(0.12, 0.15, 0.012), iron)
		_trim(root, Vector3(0.0, -0.006, standoff * 0.5 + 0.012), Vector3(0.07, 0.012, standoff + 0.06), iron)
		_trim(root, Vector3(0.0, -0.052, 0.058), Vector3(0.012, 0.012, 0.13), iron, Vector3(-PI * 0.25, 0.0, 0.0))
	else:
		_trim(root, Vector3(0.0, 0.006, 0.0), Vector3(0.20, 0.012, 0.20), iron)
	var base := Node3D.new()
	base.position = Vector3(0.0, 0.012 if standoff <= 0.01 else 0.0, standoff)
	root.add_child(base)
	_cyl(base, Vector3(0.0, 0.03, 0.0), 0.072, 0.06, _trim_mat("powder_black"), Basis.IDENTITY, 20)
	_cyl(base, Vector3(0.0, 0.066, 0.0), 0.066, 0.012, steel, Basis.IDENTITY, 20)
	var dome := StandardMaterial3D.new()
	dome.albedo_color = Color(1.0, 0.56, 0.14, 0.62)
	dome.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dome.emission_enabled = true
	dome.emission = Color(1.0, 0.50, 0.10)
	dome.emission_energy_multiplier = 1.2
	dome.roughness = 0.22
	var lens := MeshInstance3D.new()
	var lc := CylinderMesh.new()
	lc.top_radius = 0.062
	lc.bottom_radius = 0.064
	lc.height = 0.075
	lc.radial_segments = 24
	lc.rings = 1
	lens.mesh = lc
	lens.material_override = dome
	lens.position = Vector3(0.0, 0.1095, 0.0)
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base.add_child(lens)
	var cap := MeshInstance3D.new()
	var cs := SphereMesh.new()
	cs.radius = 0.062
	cs.height = 0.062
	cs.is_hemisphere = true
	cs.radial_segments = 24
	cs.rings = 6
	cap.mesh = cs
	cap.material_override = dome
	cap.position = Vector3(0.0, 0.147, 0.0)
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base.add_child(cap)
	for k in range(4):
		var a := PI * 0.25 + float(k) * PI * 0.5
		_cyl(base, Vector3(cos(a) * 0.074, 0.142, sin(a) * 0.074), 0.0035, 0.14, iron, Basis.IDENTITY, 6)
	_trim(base, Vector3(0.0, 0.213, 0.0), Vector3(0.152, 0.006, 0.008), iron, Vector3(0.0, PI * 0.25, 0.0))
	_trim(base, Vector3(0.0, 0.213, 0.0), Vector3(0.152, 0.006, 0.008), iron, Vector3(0.0, -PI * 0.25, 0.0))
	var rotor := Node3D.new()
	rotor.name = "BeaconRotor"
	rotor.position = Vector3(0.0, 0.112, 0.0)
	rotor.set_meta(&"no_batch", true)
	base.add_child(rotor)
	# Parabolic mirror behind the bulb: the beam throws along the rotor's +X
	_trim(rotor, Vector3(-0.024, 0.0, 0.0), Vector3(0.005, 0.064, 0.05), steel)
	_trim(rotor, Vector3(-0.016, 0.0, 0.03), Vector3(0.005, 0.064, 0.02), steel, Vector3(0.0, -0.75, 0.0))
	_trim(rotor, Vector3(-0.016, 0.0, -0.03), Vector3(0.005, 0.064, 0.02), steel, Vector3(0.0, 0.75, 0.0))
	var bulb := StandardMaterial3D.new()
	bulb.albedo_color = Color(1.0, 0.9, 0.7)
	bulb.emission_enabled = true
	bulb.emission = Color(1.0, 0.82, 0.55)
	bulb.emission_energy_multiplier = 3.0
	bulb.roughness = 0.3
	var bmi := MeshInstance3D.new()
	var bs := SphereMesh.new()
	bs.radius = 0.012
	bs.height = 0.024
	bs.radial_segments = 10
	bs.rings = 5
	bmi.mesh = bs
	bmi.material_override = bulb
	bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rotor.add_child(bmi)
	var spot: SpotLight3D = null
	if _light_spill_ok():
		spot = SpotLight3D.new()
		spot.name = "BeaconBeam"
		spot.light_color = Color(1.0, 0.52, 0.12)
		spot.light_energy = 3.2
		spot.spot_range = 10.0
		spot.spot_angle = 24.0
		spot.spot_attenuation = 1.0
		spot.shadow_enabled = false
		spot.light_volumetric_fog_energy = 0.45
		spot.set_meta("keep_vol_fog", true)
		spot.position = Vector3(0.012, 0.0, 0.0)
		spot.rotation = Vector3(-0.16, -PI * 0.5, 0.0)
		_tag_dynamic(spot)
		rotor.add_child(spot)
	life.add_beacon(rotor, dome, bulb, spot, gate, base.global_position, parent)


func _life_burst_vent(life: AsylumLife, parent: Node3D, pos: Vector3, puff: Texture2D, dir: Vector3, gap: Vector2, hiss: AudioStream) -> void:
	# One-shot steam burst built on the shared steam emitter (identical material features: no new particle shader)
	var p := _spawn_steam(parent, pos, puff)
	p.name = "SteamBurst"
	p.emitting = false
	p.one_shot = true
	p.preprocess = 0.0
	p.explosiveness = 0.55
	p.amount = 6 if OS.has_feature("web") else 16
	p.lifetime = 2.8
	var pm := p.process_material as ParticleProcessMaterial
	if pm:
		pm.direction = dir.normalized()
		pm.spread = 11.0
		pm.initial_velocity_min = 1.5
		pm.initial_velocity_max = 2.6
		pm.damping_min = 0.9
		pm.damping_max = 1.5
		pm.scale_min = 0.9
		pm.scale_max = 1.7
		var grt := pm.color_ramp as GradientTexture1D
		if grt and grt.gradient and grt.gradient.get_point_count() >= 4:
			grt.gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.34))
			grt.gradient.set_color(2, Color(1.0, 1.0, 1.0, 0.17))
	var a: AudioStreamPlayer3D = null
	if hiss:
		a = AudioStreamPlayer3D.new()
		a.name = "VentHiss"
		a.stream = hiss
		a.volume_db = -9.0
		a.unit_size = 4.0
		a.max_distance = 24.0
		a.position = pos
		parent.add_child(a)
	life.add_vent(p, parent, gap.x, gap.y, a)


func _life_cold_vapor(parent: Node3D, pos: Vector3, puff: Texture2D, dir: Vector3, spd: Vector2, grav: Vector3, extent: float,
		wisp := 0.44, spread := 18.0, bright := 1.25, count := 16) -> void:
	# Continuous cold vapour: a dense run of small, faint, turning puffs that pours out and sinks as it thins. Still the
	# shared steam emitter: only sizes, curves, ramps and uniforms differ, so no particle or material shader variant is
	# added on any renderer. Damping stays below the sink rate, or every puff parks at the nozzle as one bright orb.
	var p := _spawn_steam(parent, pos, puff)
	p.name = "ColdVapor"
	p.amount = maxi(3, roundi(float(count) * 0.375)) if OS.has_feature("web") else count
	p.lifetime = 4.2
	p.visibility_aabb = AABB(Vector3(-extent, -1.6, -extent), Vector3(extent * 2.0, 3.2, extent * 2.0))
	var pm := p.process_material as ParticleProcessMaterial
	if pm:
		pm.direction = dir.normalized()
		pm.spread = spread
		pm.initial_velocity_min = spd.x
		pm.initial_velocity_max = spd.y
		pm.gravity = grav
		pm.damping_min = 0.0
		pm.damping_max = 0.015
		pm.angle_min = 0.0
		pm.angle_max = 360.0
		pm.angular_velocity_min = -10.0
		pm.angular_velocity_max = 10.0
		pm.scale_min = 0.8
		pm.scale_max = 1.3
		# Wisps grow less than boiler steam, so a sinking puff never reaches through the floor while it is still visible
		var sct := pm.scale_curve as CurveTexture
		if sct and sct.curve and sct.curve.point_count >= 2:
			sct.curve.set_point_value(0, 0.45)
			sct.curve.set_point_value(1, 1.5)
		var grt := pm.color_ramp as GradientTexture1D
		if grt and grt.gradient and grt.gradient.get_point_count() >= 4:
			grt.gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.22))
			grt.gradient.set_color(2, Color(1.0, 1.0, 1.0, 0.13))
	var qm := p.draw_pass_1 as QuadMesh
	if qm:
		qm.size = Vector2(wisp, wisp)
		var m := qm.material as StandardMaterial3D
		if m:
			# Fine cold droplets scatter more of the room light toward the eye than a lit billboard returns, so vapour in a
			# dim corner carries a mildly over-unit albedo. It stays lit: it dies with the morgue tubes in a blackout and
			# wakes in a flashlight beam. It rolls along the drawer face and the floor, so the soft-contact fade is short.
			m.albedo_color = Color(bright, bright * 1.07, bright * 1.13, 1.0)
			if m.proximity_fade_enabled:
				m.proximity_fade_distance = 0.12


func _life_embers(parent: Node3D, pos: Vector3, puff: Texture2D) -> void:
	# Forward+ desktop only: a few hot embers lifting out of the ajar firebox door on the fire's own draught
	var p := GPUParticles3D.new()
	p.name = "FireboxEmbers"
	p.amount = 10
	p.lifetime = 1.9
	p.preprocess = 1.0
	p.visibility_aabb = AABB(Vector3(-2.0, -0.5, -1.5), Vector3(3.0, 4.0, 3.0))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = pos
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.04, 0.16, 0.30)
	pm.direction = Vector3(-1.0, 0.9, 0.0).normalized()
	pm.spread = 32.0
	pm.initial_velocity_min = 0.35
	pm.initial_velocity_max = 1.0
	pm.gravity = Vector3(0.0, 0.5, 0.0)
	pm.damping_min = 0.3
	pm.damping_max = 0.7
	pm.scale_min = 0.5
	pm.scale_max = 1.1
	var gr := Gradient.new()
	gr.set_color(0, Color(1.0, 0.78, 0.40, 1.0))
	gr.set_color(1, Color(0.55, 0.08, 0.02, 0.0))
	gr.add_point(0.45, Color(1.0, 0.42, 0.10, 0.9))
	var grt := GradientTexture1D.new()
	grt.gradient = gr
	pm.color_ramp = grt
	p.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.035, 0.035)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = puff
	qm.material = m
	p.draw_pass_1 = qm
	parent.add_child(p)


func _life_pod_bubbles(parent: Node3D, pod: Node3D, puff: Texture2D) -> void:
	# Forward+ desktop only: bubble trails rising up the face of the glowing cryo column (inside the clear glass wall)
	var p := GPUParticles3D.new()
	p.name = "CryoBubbles"
	p.amount = 14
	p.lifetime = 3.2
	p.preprocess = 3.0
	p.visibility_aabb = AABB(Vector3(-0.6, -0.2, -0.6), Vector3(1.2, 1.8, 1.2))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = pod.global_position + Vector3(0.0, 0.72, 0.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_height = 0.06
	pm.emission_ring_radius = 0.386
	pm.emission_ring_inner_radius = 0.374
	pm.direction = Vector3.UP
	pm.spread = 3.0
	pm.initial_velocity_min = 0.16
	pm.initial_velocity_max = 0.27
	pm.gravity = Vector3(0.0, 0.06, 0.0)
	pm.scale_min = 0.45
	pm.scale_max = 1.0
	var gr := Gradient.new()
	gr.set_color(0, Color(0.75, 1.0, 0.95, 0.0))
	gr.set_color(1, Color(0.75, 1.0, 0.95, 0.0))
	gr.add_point(0.15, Color(0.80, 1.0, 0.96, 0.85))
	gr.add_point(0.85, Color(0.80, 1.0, 0.96, 0.55))
	var grt := GradientTexture1D.new()
	grt.gradient = gr
	pm.color_ramp = grt
	p.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.026, 0.026)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = puff
	qm.material = m
	p.draw_pass_1 = qm


## Director hook: an enemy (or a pack) is about to come out of the dark at `pos`. Fixtures near it stutter or drop out,
## the nearest lockdown beacon flares, steam vents lift and the cryo vessels twitch. Returns how many things reacted
## (0 when the living-asylum layer is absent, e.g. in a campaign chapter).
func stage_arrival_cue(pos: Vector3, strength := 1.0) -> int:
	if _life == null or not is_instance_valid(_life):
		return 0
	return _life.arrival_cue(pos, strength)


## Census of the living-asylum systems (verification and benchmarks).
func asylum_life_report() -> Dictionary:
	if _life == null or not is_instance_valid(_life):
		return {}
	return _life.report()


# ---------------------------------------------------------------------------------------------------------------------
# AsylumLife: drives everything _build_asylum_life() laid out. Runs from the end of the world build (after the navmesh
# has been loaded), skips zones the portal culler has hidden, holds still while verification captures deterministic
# frames, and never writes a light another system owns: DestructibleProp fixtures are only asked to surge_flicker(),
# grid blackouts are read from blackout_k, lightning goes through GameManager.lightning_flash so its renderer-specific
# path (Forward+ flash light vs the Compatibility moon fold) stays the only writer of the sky lights.
# ---------------------------------------------------------------------------------------------------------------------

class AsylumLife extends Node:
	var w: WorldBuilder = null
	var web := false
	var rich := false
	var started := false
	var t := 0.0
	var rng := RandomNumberGenerator.new()
	var cables: Array[Dictionary] = []
	var pendulums: Array[Dictionary] = []
	var ballasts: Array[Dictionary] = []
	var beacons: Array[Dictionary] = []
	var scan_bars: Array[Dictionary] = []
	var vents: Array[Dictionary] = []
	var fire: Dictionary = {}
	var pods: Dictionary = {}
	var crt: Dictionary = {}
	var snow: Dictionary = {}
	var storm: Dictionary = {}
	var stats := {"arrival_cues": 0, "power_surges": 0, "ballast_failures": 0, "vent_bursts": 0, "squalls": 0, "bolts": 0,
		"return_strokes": 0, "sheet_flashes": 0, "pod_twitches": 0, "crt_dropouts": 0}

	func setup(world: WorldBuilder) -> void:
		w = world
		web = OS.has_feature("web")
		rich = world._light_spill_ok()
		rng.seed = 33031
		process_mode = Node.PROCESS_MODE_PAUSABLE
		set_process(false)

	func start() -> void:
		started = true
		set_process(true)

	func _process(delta: float) -> void:
		if not started or DestructibleProp.is_capture_frozen():
			return
		tick(minf(delta, 0.1))

	## One animation step. Verification harnesses call this directly to pose a frame deterministically.
	func tick(dt: float) -> void:
		t += dt
		var bk := w.blackout_k if is_instance_valid(w) else 0.0
		_tick_cables()
		_tick_pendulums()
		_tick_ballasts(dt, bk)
		_tick_beacons(dt, bk)
		_tick_fire(dt)
		_tick_pods(dt, bk)
		_tick_crt(dt, bk)
		_tick_vents()
		_tick_snow(dt)
		_tick_storm()

	# ---- registration ----------------------------------------------------------------------------------------------

	func add_cable(mi: MeshInstance3D, a: Vector3, b: Vector3, sag: float) -> void:
		if mi == null or a.distance_to(b) < 0.1:
			return
		mi.set_meta(&"no_batch", true)
		cables.append({"mi": mi, "a": a, "axis": (b - a).normalized(), "amp": clampf(0.045 + sag * 0.14, 0.05, 0.13),
			"ph": rng.randf() * TAU, "f": rng.randf_range(0.17, 0.29)})

	func add_pendulum(n: Node3D, amp: float, period: float, wind_k: float) -> void:
		if n == null:
			return
		n.set_meta(&"no_batch", true)
		pendulums.append({"n": n, "rest": n.transform.basis, "amp": amp, "w": TAU / maxf(period, 0.2), "ph": rng.randf() * TAU, "wind": wind_k})

	func add_ballast(tube: StandardMaterial3D, cath: StandardMaterial3D, light: Light3D, pool: StandardMaterial3D, pos: Vector3,
			severity: float, grp: Node3D) -> void:
		ballasts.append({"tube": tube, "cath": cath, "light": light, "pool": pool, "pos": pos, "sev": severity, "grp": grp,
			"tube_e": tube.emission_energy_multiplier, "light_e": light.light_energy if light else 0.0,
			"pool_c": pool.albedo_color if pool else Color(0, 0, 0, 0), "state": 0, "timer": rng.randf_range(1.5, 5.0),
			"on": true, "toggle": 0.0})

	func add_beacon(rotor: Node3D, dome: StandardMaterial3D, bulb: StandardMaterial3D, spot: SpotLight3D, gate: Node, pos: Vector3,
			grp: Node3D) -> void:
		beacons.append({"rotor": rotor, "dome": dome, "bulb": bulb, "spot": spot, "gate": gate, "pos": pos, "grp": grp,
			"ang": rng.randf() * TAU, "spd": 0.5, "on": 1.0, "red": 0.0, "flare": 0.0, "spot_e": spot.light_energy if spot else 0.0})

	func add_scan_bar(bar: MeshInstance3D, y_top: float, y_bot: float, ph := -1.0, spd := -1.0) -> void:
		scan_bars.append({"n": bar, "top": y_top, "bot": y_bot, "ph": ph if ph >= 0.0 else rng.randf(),
			"spd": spd if spd > 0.0 else rng.randf_range(0.28, 0.40)})
		crt["bar_mat"] = bar.material_override

	func add_vent(p: GPUParticles3D, grp: Node3D, gap_min: float, gap_max: float, audio: AudioStreamPlayer3D) -> void:
		vents.append({"p": p, "grp": grp, "min": gap_min, "max": gap_max, "next": rng.randf_range(gap_min * 0.25, gap_max * 0.8),
			"audio": audio, "chain": 0})

	func setup_fire(lights: Array[Light3D], firebox: StandardMaterial3D, glow: StandardMaterial3D, grp: Node3D) -> void:
		var base := PackedFloat32Array()
		var ph := PackedFloat32Array()
		var pops := PackedFloat32Array()
		for l in lights:
			base.append(l.light_energy if is_instance_valid(l) else 0.0)
			ph.append(rng.randf() * 60.0)
			pops.append(0.0)
		fire = {"lights": lights.duplicate(), "base": base, "ph": ph, "pop": pops, "fb": firebox,
			"fb_e": firebox.emission_energy_multiplier if firebox else 0.0, "glow": glow,
			"glow_c": glow.albedo_color if glow else Color(0, 0, 0, 0), "grp": grp}

	func setup_pods(fluid: StandardMaterial3D, glow: Light3D, lights: Array[Light3D], grp: Node3D, center: Vector3) -> void:
		if fluid == null and glow == null:
			return
		var le := PackedFloat32Array()
		for l in lights:
			le.append(l.light_energy if is_instance_valid(l) else 0.0)
		pods = {"fluid": fluid, "fluid_e": fluid.emission_energy_multiplier if fluid else 0.0, "glow": glow,
			"glow_e": glow.light_energy if glow else 0.0, "lights": lights.duplicate(), "light_e": le, "grp": grp, "c": center,
			"tw": -1.0, "next_tw": rng.randf_range(18.0, 40.0)}

	func setup_crt(screen: StandardMaterial3D, lamps: StandardMaterial3D, grp: Node3D) -> void:
		if screen == null and lamps == null:
			return
		crt["scr"] = screen
		crt["scr_e"] = screen.emission_energy_multiplier if screen else 0.0
		crt["lamp"] = lamps
		crt["lamp_e"] = lamps.emission_energy_multiplier if lamps else 0.0
		crt["grp"] = grp
		crt["roll"] = -1.0
		crt["next_roll"] = rng.randf_range(5.0, 12.0)
		crt["loss"] = -1.0
		crt["loss_dur"] = 0.2
		crt["next_loss"] = rng.randf_range(24.0, 55.0)
		crt["alarm"] = 0.0

	# ---- external beats --------------------------------------------------------------------------------------------

	func arrival_cue(pos: Vector3, strength: float) -> int:
		var n := 0
		var s := clampf(strength, 0.3, 1.6)
		for b: Dictionary in ballasts:
			if (b["pos"] as Vector3).distance_to(pos) < 20.0:
				_ballast_set(b, 2, rng.randf_range(0.5, 1.0) * s)
				n += 1
		var best: Dictionary = {}
		var bd := 28.0
		for bc: Dictionary in beacons:
			var d := (bc["pos"] as Vector3).distance_to(pos)
			if d < bd:
				bd = d
				best = bc
		if not best.is_empty():
			best["flare"] = maxf(float(best["flare"]), 2.4 * s)
			n += 1
		for v: Dictionary in vents:
			var vp := v["p"] as GPUParticles3D
			if vp and is_instance_valid(vp) and vp.global_position.distance_to(pos) < 16.0:
				_burst(v)
				v["next"] = t + rng.randf_range(float(v["min"]) * 0.5, float(v["max"]))
				n += 1
		if not pods.is_empty() and (pods["c"] as Vector3).distance_to(pos) < 20.0:
			_pod_twitch()
			n += 1
		if not crt.is_empty() and (pods.is_empty() or (pods["c"] as Vector3).distance_to(pos) < 26.0):
			crt["alarm"] = maxf(float(crt["alarm"]), 2.5 * s)
		# Shootable fixtures near the arrival stutter through DestructibleProp's own surge (tube and linked light in sync)
		if is_inside_tree():
			var near: Array = []
			for node in get_tree().get_nodes_in_group("destructible_props"):
				var dp := node as DestructibleProp
				if dp == null or dp.is_broken or not dp.flicker or dp.linked_lights.is_empty():
					continue
				var dd := dp.global_position.distance_to(pos)
				if dd < 15.0:
					near.append([dd, dp])
			near.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
			for i in range(mini(3, near.size())):
				(near[i][1] as DestructibleProp).surge_flicker(0.45 + 0.35 * s)
				n += 1
		stats["arrival_cues"] = int(stats["arrival_cues"]) + 1
		return n

	func on_power_surge(dur: float) -> void:
		for b: Dictionary in ballasts:
			_ballast_set(b, 1, dur * rng.randf_range(0.8, 1.1))
		for bc: Dictionary in beacons:
			bc["flare"] = maxf(float(bc["flare"]), dur + 1.2)
		if not crt.is_empty():
			crt["loss"] = 0.0
			crt["loss_dur"] = minf(dur * 0.5, 0.6)
		_pod_twitch()
		stats["power_surges"] = int(stats["power_surges"]) + 1

	# ---- draughts ----------------------------------------------------------------------------------------------------

	func _draft() -> float:
		# Building-wide draught 0..1: long calm stretches with a breath through the halls every few seconds
		return clampf(0.5 + 0.35 * sin(t * 0.21) * sin(t * 0.113 + 1.7) + 0.25 * sin(t * 0.057 + 0.4), 0.0, 1.0)

	func _tick_cables() -> void:
		var d := _draft()
		for c: Dictionary in cables:
			var mi := c["mi"] as MeshInstance3D
			if mi == null or not is_instance_valid(mi) or not mi.is_visible_in_tree():
				continue
			var ph := float(c["ph"])
			var f := float(c["f"])
			var th := float(c["amp"]) * (0.6 + 0.6 * d) * (0.62 * sin(t * TAU * f + ph) + 0.26 * sin(t * TAU * f * 2.31 + ph * 1.7) + 0.12 * sin(t * 0.37 + ph * 0.5))
			var a: Vector3 = c["a"]
			var bs := Basis(c["axis"] as Vector3, th)
			mi.transform = Transform3D(bs, a - bs * a)

	func _tick_pendulums() -> void:
		var squall := float(snow.get("k", 0.0))
		var d := _draft()
		for p: Dictionary in pendulums:
			var n := p["n"] as Node3D
			if n == null or not is_instance_valid(n) or not n.is_visible_in_tree():
				continue
			var wind := float(p["wind"])
			var k := (0.7 + 0.6 * d) * (1.0 - wind) + wind * (0.8 + 0.5 * d + 3.4 * squall)
			var amp := float(p["amp"]) * k
			var w0 := float(p["w"])
			var ph := float(p["ph"])
			var ax := amp * sin(t * w0 + ph) + float(p["amp"]) * 1.8 * squall * wind
			var az := amp * 0.6 * sin(t * w0 * 0.93 + ph * 2.3 + 0.8)
			n.transform.basis = (p["rest"] as Basis) * Basis.from_euler(Vector3(ax, 0.0, az))

	# ---- failing fluorescent ballasts ----------------------------------------------------------------------------------
	# 0 lit (faint hum shimmer), 1 striking (the ballast fights the tube: rapid on / off), 2 out (tube dark, the cathode
	# ends glowing orange). A failing tube cycles lit -> striking -> (out -> striking ->) lit on its own severity.

	func _ballast_set(b: Dictionary, state: int, dur: float) -> void:
		b["state"] = state
		b["timer"] = maxf(dur, 0.05)
		b["toggle"] = 0.0
		if state != 0:
			stats["ballast_failures"] = int(stats["ballast_failures"]) + 1

	func _tick_ballasts(dt: float, bk: float) -> void:
		for b: Dictionary in ballasts:
			var grp := b["grp"] as Node3D
			if grp != null and is_instance_valid(grp) and not grp.is_visible_in_tree():
				continue
			var sev := float(b["sev"])
			var st := int(b["state"])
			var timer := float(b["timer"]) - dt
			b["timer"] = timer
			var k := 1.0
			var cath := 0.0
			match st:
				0:
					k = 0.965 + 0.035 * sin(t * 47.0 + sev * 9.0) * sin(t * 3.1 + sev)
					if timer <= 0.0:
						if rng.randf() < 0.3:
							_ballast_set(b, 2, rng.randf_range(0.15, 0.6) * (0.6 + sev))
						else:
							_ballast_set(b, 1, rng.randf_range(0.35, 1.1) * (0.6 + sev))
				1:
					var tg := float(b["toggle"]) - dt
					if tg <= 0.0:
						b["on"] = not bool(b["on"])
						tg = rng.randf_range(0.03, 0.11) if bool(b["on"]) else rng.randf_range(0.02, 0.09)
					b["toggle"] = tg
					k = rng.randf_range(0.85, 1.15) if bool(b["on"]) else rng.randf_range(0.0, 0.08)
					cath = 0.55
					if timer <= 0.0:
						if rng.randf() < 0.25 * (0.5 + sev):
							_ballast_set(b, 2, rng.randf_range(0.2, 0.7))
						else:
							b["state"] = 0
							b["timer"] = lerpf(16.0, 3.5, sev) * rng.randf_range(0.6, 1.4)
				2:
					k = 0.0
					cath = 0.85 + 0.15 * sin(t * 31.0)
					if timer <= 0.0:
						_ballast_set(b, 1, rng.randf_range(0.25, 0.8))
			if bk > 0.0:
				var flare := 1.0 if fmod(t * 1.7 + sev * 3.0, 2.3) < 0.07 else 0.0
				k *= lerpf(1.0, 0.04 + 0.5 * flare, bk)
				cath = maxf(cath, 0.35 * bk)
			(b["tube"] as StandardMaterial3D).emission_energy_multiplier = float(b["tube_e"]) * k
			(b["cath"] as StandardMaterial3D).emission_energy_multiplier = 2.2 * cath
			var l := b["light"] as Light3D
			if l and is_instance_valid(l):
				l.light_energy = float(b["light_e"]) * k
			var pool := b["pool"] as StandardMaterial3D
			if pool:
				var pc: Color = b["pool_c"]
				pool.albedo_color = Color(pc.r, pc.g, pc.b, pc.a * clampf(k, 0.0, 1.2))

	# ---- lockdown beacons ----------------------------------------------------------------------------------------------

	func _tick_beacons(dt: float, bk: float) -> void:
		var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
		for b: Dictionary in beacons:
			var gate := b["gate"] as Node
			var locked := gate != null and is_instance_valid(gate) and not bool(gate.get("activated"))
			var flare := maxf(0.0, float(b["flare"]) - dt)
			b["flare"] = flare
			var want_on := 1.0 if (locked or bk > 0.02 or flare > 0.0) else 0.0
			var on := move_toward(float(b["on"]), want_on, dt * (1.6 if want_on > 0.5 else 0.6))
			b["on"] = on
			var red := move_toward(float(b["red"]), clampf(maxf(bk * 1.4, minf(flare, 1.0) * 0.3), 0.0, 1.0), dt * 1.5)
			b["red"] = red
			var spd := move_toward(float(b["spd"]), (0.5 + 0.55 * red + 0.4 * minf(flare, 1.0)) * on, dt * 0.55)
			b["spd"] = spd
			var grp := b["grp"] as Node3D
			if grp != null and is_instance_valid(grp) and not grp.is_visible_in_tree():
				continue
			var ang := wrapf(float(b["ang"]) + spd * TAU * dt, 0.0, TAU)
			b["ang"] = ang
			var rotor := b["rotor"] as Node3D
			if rotor == null or not is_instance_valid(rotor):
				continue
			rotor.rotation.y = ang
			# The lens flashes as the mirror sweeps past the lens: the same read with or without the real beam light
			var flash := 0.0
			if cam:
				var to_cam := cam.global_position - rotor.global_position
				to_cam.y *= 0.35
				if to_cam.length_squared() > 0.0001:
					flash = pow(maxf(0.0, rotor.global_transform.basis.x.normalized().dot(to_cam.normalized())), 10.0)
			var col := Color(1.0, 0.50, 0.10).lerp(Color(1.0, 0.10, 0.05), red)
			var dome := b["dome"] as StandardMaterial3D
			dome.emission = col
			dome.emission_energy_multiplier = on * (0.9 + 5.5 * flash) * (1.0 + 0.6 * minf(flare, 1.0))
			dome.albedo_color = Color(1.0, lerpf(0.56, 0.16, red), lerpf(0.14, 0.08, red), 0.62)
			(b["bulb"] as StandardMaterial3D).emission_energy_multiplier = 3.2 * on
			var spot := b["spot"] as SpotLight3D
			if spot and is_instance_valid(spot):
				var lit := on > 0.02
				if spot.visible != lit:
					spot.visible = lit
				if lit:
					spot.light_energy = float(b["spot_e"]) * on * (1.0 + 0.5 * minf(flare, 1.0))
					spot.light_color = col

	# ---- furnace firelight -------------------------------------------------------------------------------------------

	func _tick_fire(dt: float) -> void:
		if fire.is_empty():
			return
		var grp := fire["grp"] as Node3D
		if grp != null and is_instance_valid(grp) and not grp.is_visible_in_tree():
			return
		var lights: Array = fire["lights"]
		var base: PackedFloat32Array = fire["base"]
		var ph: PackedFloat32Array = fire["ph"]
		var pops: PackedFloat32Array = fire["pop"]
		var acc := 0.0
		for i in range(lights.size()):
			# A log settles now and then: a brief flare on top of the coal-bed roll, the flame lick and the crackle
			var pv := maxf(0.0, pops[i] - dt * 2.6)
			if rng.randf() < dt * 0.3:
				pv = rng.randf_range(0.16, 0.38)
			pops[i] = pv
			var s := t + ph[i]
			var nz := 0.55 * sin(s * 1.3) * sin(s * 0.71 + 1.2) + 0.30 * sin(s * 7.3 + sin(s * 2.1) * 1.7) + 0.15 * sin(s * 17.0 + ph[i])
			var k := 0.86 + 0.16 * nz + pv
			var l := lights[i] as Light3D
			if l and is_instance_valid(l) and l.visible:
				l.light_energy = base[i] * k
			acc += k
		fire["pop"] = pops
		var avg := acc / maxf(1.0, float(lights.size()))
		var fb := fire["fb"] as StandardMaterial3D
		if fb:
			fb.emission_energy_multiplier = float(fire["fb_e"]) * (0.7 + 0.35 * avg)
		var glow := fire["glow"] as StandardMaterial3D
		if glow:
			var gc: Color = fire["glow_c"]
			glow.albedo_color = Color(gc.r, gc.g, gc.b, gc.a * clampf(avg, 0.4, 1.4))

	# ---- cryo vessels ------------------------------------------------------------------------------------------------

	func _pod_twitch() -> void:
		if pods.is_empty():
			return
		pods["tw"] = 0.0
		stats["pod_twitches"] = int(stats["pod_twitches"]) + 1

	func _tick_pods(dt: float, bk: float) -> void:
		if pods.is_empty():
			return
		if t >= float(pods["next_tw"]):
			pods["next_tw"] = t + rng.randf_range(25.0, 60.0)
			_pod_twitch()
		var tw := float(pods["tw"])
		if tw >= 0.0:
			tw += dt
			pods["tw"] = tw if tw < 0.85 else -1.0
		var grp := pods["grp"] as Node3D
		if grp != null and is_instance_valid(grp) and not grp.is_visible_in_tree():
			return
		# Slow breathing, a double heartbeat pulse every 4.6 s, and the specimen's occasional spasm
		var breath := 0.5 + 0.5 * sin(t * 0.85)
		var hb_t := fmod(t, 4.6)
		var hb := 0.20 * exp(-pow((hb_t - 0.10) / 0.06, 2.0)) + 0.12 * exp(-pow((hb_t - 0.36) / 0.07, 2.0))
		var twk := 0.0
		if tw >= 0.0:
			if tw < 0.12:
				twk = -0.5
			elif tw < 0.55:
				twk = 0.35 + 0.25 * sin(tw * 70.0)
			else:
				twk = 0.35 * clampf(1.0 - (tw - 0.55) / 0.3, 0.0, 1.0)
		var k := 0.84 + 0.10 * breath + hb + twk
		if bk > 0.0:
			k *= lerpf(1.0, 0.55 + 0.08 * sin(t * 9.0), bk)
		var fluid := pods["fluid"] as StandardMaterial3D
		if fluid:
			fluid.emission_energy_multiplier = float(pods["fluid_e"]) * k
		var glow := pods["glow"] as Light3D
		if glow and is_instance_valid(glow):
			glow.light_energy = float(pods["glow_e"]) * (0.8 + 0.25 * k)
		var lights: Array = pods["lights"]
		var le: PackedFloat32Array = pods["light_e"]
		for i in range(lights.size()):
			var l := lights[i] as Light3D
			if l and is_instance_valid(l):
				l.light_energy = le[i] * k

	# ---- CRT consoles ------------------------------------------------------------------------------------------------

	func _tick_crt(dt: float, bk: float) -> void:
		if crt.is_empty() or not crt.has("grp"):
			return
		var roll := float(crt["roll"])
		if roll >= 0.0:
			roll += dt
			crt["roll"] = roll if roll < 0.6 else -1.0
		elif t >= float(crt["next_roll"]):
			crt["roll"] = 0.0
			crt["next_roll"] = t + rng.randf_range(6.0, 15.0)
		var loss := float(crt["loss"])
		if loss >= 0.0:
			loss += dt
			crt["loss"] = loss if loss < float(crt["loss_dur"]) + 0.35 else -1.0
		elif t >= float(crt["next_loss"]):
			crt["loss"] = 0.0
			crt["loss_dur"] = rng.randf_range(0.12, 0.35)
			crt["next_loss"] = t + rng.randf_range(30.0, 70.0)
			stats["crt_dropouts"] = int(stats["crt_dropouts"]) + 1
		crt["alarm"] = maxf(0.0, float(crt["alarm"]) - dt)
		var grp := crt["grp"] as Node3D
		if grp != null and is_instance_valid(grp) and not grp.is_visible_in_tree():
			return
		# Phosphor shimmer, a vertical-hold roll now and then, rare signal loss with an overbright recovery
		var k := 0.95 + 0.03 * sin(t * 37.0) + 0.02 * sin(t * 113.0)
		if roll >= 0.0:
			k *= 1.0 - 0.4 * sin(PI * clampf(roll / 0.6, 0.0, 1.0))
		if loss >= 0.0:
			var ld := float(crt["loss_dur"])
			k = 0.12 if loss < ld else lerpf(1.3, 1.0, clampf((loss - ld) / 0.35, 0.0, 1.0))
		if bk > 0.0:
			k *= lerpf(1.0, 0.25 + 0.35 * (0.5 + 0.5 * sin(t * 13.0)), bk)
		var scr := crt["scr"] as StandardMaterial3D
		if scr:
			scr.emission_energy_multiplier = float(crt["scr_e"]) * k
		var lamp := crt["lamp"] as StandardMaterial3D
		if lamp:
			var alarm := float(crt["alarm"]) > 0.0 or bk > 0.2
			var lit := fmod(t * 6.0, 1.0) < 0.5 if alarm else fmod(t * 1.25, 1.0) < 0.62
			lamp.emission_energy_multiplier = float(crt["lamp_e"]) * (1.0 if lit else 0.42)
		var bm := crt.get("bar_mat") as StandardMaterial3D
		if bm:
			bm.albedo_color = Color(0.62, 1.0, 0.70, 0.16 * clampf(k, 0.0, 1.2))
		for sb: Dictionary in scan_bars:
			var bar := sb["n"] as MeshInstance3D
			if bar and is_instance_valid(bar):
				var top := float(sb["top"])
				bar.position.y = top - fmod(t * float(sb["spd"]) + float(sb["ph"]), 1.0) * (top - float(sb["bot"]))

	# ---- steam vents ---------------------------------------------------------------------------------------------------

	func _burst(v: Dictionary) -> void:
		var p := v["p"] as GPUParticles3D
		if p and is_instance_valid(p):
			p.restart()
		var a := v["audio"] as AudioStreamPlayer3D
		if a and is_instance_valid(a) and a.stream and a.is_inside_tree():
			a.pitch_scale = rng.randf_range(0.88, 1.08)
			a.play()
		stats["vent_bursts"] = int(stats["vent_bursts"]) + 1

	func _tick_vents() -> void:
		for v: Dictionary in vents:
			if t < float(v["next"]):
				continue
			var grp := v["grp"] as Node3D
			if grp != null and is_instance_valid(grp) and not grp.is_visible_in_tree():
				v["next"] = t + 2.0
				continue
			_burst(v)
			if int(v["chain"]) == 0 and rng.randf() < 0.4:
				v["chain"] = 1
				v["next"] = t + rng.randf_range(0.7, 1.2)
			else:
				v["chain"] = 0
				v["next"] = t + rng.randf_range(float(v["min"]), float(v["max"]))

	# ---- courtyard snow squalls ----------------------------------------------------------------------------------------

	func _tick_snow(dt: float) -> void:
		var sp := w.snow_particles if is_instance_valid(w) else null
		if sp == null or not is_instance_valid(sp):
			return
		if snow.is_empty():
			var pm0 := sp.process_material as ParticleProcessMaterial
			if pm0 == null:
				return
			snow = {"pm": pm0, "g": pm0.gravity, "vmin": pm0.initial_velocity_min, "vmax": pm0.initial_velocity_max,
				"ratio": sp.amount_ratio, "k": 0.0, "target": 0.0, "state": 0, "timer": rng.randf_range(22.0, 45.0),
				"dir": rng.randf() * TAU, "acc": 0.0, "written": 0.0, "bolt_at": -1.0}
		var st := int(snow["state"])
		var k := float(snow["k"])
		var timer := float(snow["timer"]) - dt
		match st:
			0:
				if timer <= 0.0:
					st = 1
					snow["target"] = rng.randf_range(0.7, 1.0)
					timer = rng.randf_range(5.0, 9.0)
					snow["dir"] = float(snow["dir"]) + rng.randf_range(-1.2, 1.2)
					stats["squalls"] = int(stats["squalls"]) + 1
					if rng.randf() < 0.5:
						snow["bolt_at"] = t + rng.randf_range(2.0, 5.0)
			1:
				k = move_toward(k, float(snow["target"]), dt * 0.35)
				if k < float(snow["target"]) - 0.02:
					timer += dt
				if timer <= 0.0:
					st = 2
			2:
				k = move_toward(k, 0.0, dt * 0.22)
				if k <= 0.0:
					st = 0
					timer = rng.randf_range(35.0, 75.0)
		snow["state"] = st
		snow["k"] = k
		snow["timer"] = timer
		var acc := float(snow["acc"]) + dt
		if acc < 0.05:
			snow["acc"] = acc
			return
		snow["acc"] = 0.0
		if k <= 0.0 and float(snow["written"]) <= 0.0:
			return
		var pm := snow["pm"] as ParticleProcessMaterial
		var dir := float(snow["dir"]) + 0.25 * sin(t * 0.3)
		var gust := 0.5 + 0.5 * sin(t * 1.9) * sin(t * 0.77 + 0.6)
		var wind := Vector3(cos(dir), 0.0, sin(dir)) * (k * (1.9 + 1.1 * gust))
		pm.gravity = (snow["g"] as Vector3) + wind + Vector3(0.0, -0.35 * k, 0.0)
		pm.initial_velocity_min = float(snow["vmin"]) * (1.0 + 0.5 * k)
		pm.initial_velocity_max = float(snow["vmax"]) * (1.0 + 0.5 * k)
		if not web:
			sp.amount_ratio = lerpf(float(snow["ratio"]), 1.0, k)
		snow["written"] = k

	# ---- storm: multi-stroke bolts, distant sheet lightning, the sky lifting with each flash ----------------------------

	func _outdoor_w() -> float:
		var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
		if cam == null:
			return 0.0
		return smoothstep(-25.0, -30.5, cam.global_position.z)

	func _tick_storm() -> void:
		var gm := DestructibleProp.game_manager
		if gm == null or not is_instance_valid(gm) or not is_instance_valid(w):
			return
		if storm.is_empty():
			storm = {"last": 0.0, "seq": [], "next_far": t + rng.randf_range(8.0, 16.0), "bg_base": 0.0, "bg_mod": false}
		var night := not w.daylight_mode and gm.get("campaign") == null
		var f := float(gm.get("lightning_flash"))
		var outdoor := _outdoor_w()
		if night:
			var seq: Array = storm["seq"]
			# The GameManager's bolt: two or three return strokes follow it down the same channel
			if f >= 0.95 and float(storm["last"]) < 0.6 and seq.is_empty():
				var tt := t + rng.randf_range(0.10, 0.17)
				seq.append([tt, rng.randf_range(0.55, 0.85)])
				if rng.randf() < 0.7:
					seq.append([tt + rng.randf_range(0.16, 0.30), rng.randf_range(0.35, 0.65)])
				if rng.randf() < 0.35:
					seq.append([tt + rng.randf_range(0.45, 0.70), rng.randf_range(0.20, 0.40)])
				stats["bolts"] = int(stats["bolts"]) + 1
			while not seq.is_empty() and float((seq[0] as Array)[0]) <= t:
				var s: Array = seq.pop_front()
				f = maxf(f, float(s[1]))
				gm.set("lightning_flash", f)
				stats["return_strokes"] = int(stats["return_strokes"]) + 1
			storm["seq"] = seq
			# A squall drags a bolt in behind it; between bolts the horizon flickers with distant sheet lightning
			var bolt_at := float(snow.get("bolt_at", -1.0))
			if bolt_at > 0.0 and t >= bolt_at:
				snow["bolt_at"] = -1.0
				if f <= 0.0:
					f = 1.0
					gm.set("lightning_flash", f)
			if t >= float(storm["next_far"]):
				var sq := float(snow.get("k", 0.0))
				storm["next_far"] = t + rng.randf_range(7.0, 16.0) * (1.0 - 0.5 * sq)
				if f <= 0.0 and outdoor > 0.05:
					f = rng.randf_range(0.12, 0.26) * (1.0 + 0.6 * sq)
					gm.set("lightning_flash", f)
					stats["sheet_flashes"] = int(stats["sheet_flashes"]) + 1
			storm["last"] = f
		var env := w.world_env.environment if w.world_env else null
		if env == null:
			return
		if night and f > 0.005 and outdoor > 0.01:
			if not bool(storm["bg_mod"]):
				storm["bg_base"] = env.background_energy_multiplier
				storm["bg_mod"] = true
			env.background_energy_multiplier = float(storm["bg_base"]) * (1.0 + 3.2 * f * outdoor)
		elif bool(storm["bg_mod"]):
			# Restore only at night: a daylight switch mid-flash has already written its own sky energy
			if night:
				env.background_energy_multiplier = float(storm["bg_base"])
			storm["bg_mod"] = false

	# ---- census --------------------------------------------------------------------------------------------------------

	func report() -> Dictionary:
		var lights := 0
		for b: Dictionary in ballasts:
			if b["light"] != null:
				lights += 1
		for bc: Dictionary in beacons:
			if bc["spot"] != null:
				lights += 1
		var lit_beacons := 0
		for bc2: Dictionary in beacons:
			if float(bc2["on"]) > 0.5:
				lit_beacons += 1
		return {"started": started, "t": snappedf(t, 0.01), "rich": rich, "web": web, "cables": cables.size(),
			"pendulums": pendulums.size(), "ballasts": ballasts.size(), "beacons": beacons.size(), "beacons_lit": lit_beacons,
			"scan_bars": scan_bars.size(), "vents": vents.size(), "fire_lights": (fire.get("lights", []) as Array).size(),
			"pods": not pods.is_empty(), "crt": crt.has("grp"), "snow_k": snappedf(float(snow.get("k", 0.0)), 0.01),
			"new_lights": lights, "stats": stats.duplicate()}
