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
var _is_compat_cached: bool = false
var _opaque_mat_cache: Dictionary = {}
var _opaque_mesh_cache: Dictionary = {}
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
var _last_tunnel: int = -1
var _last_outdoor: int = -1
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

const TUNNEL_DOOR := AABB(Vector3(-2.45, -0.30, -8.60), Vector3(4.90, 4.05, 0.95))
const TUNNEL_EXIT := AABB(Vector3(-2.60, -0.40, -28.75), Vector3(5.20, 4.35, 1.05))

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


func build_world() -> void:
	_is_compat_cached = (RenderingServer.get_current_rendering_method() == "gl_compatibility")
	if _is_compat_cached:
		user_pom_level = 0.0
	_opaque_mat_cache.clear()
	_opaque_mesh_cache.clear()
	_load_assets()
	_setup_environment()
	_build_asylum_lobby()
	_build_boiler_wing()
	_build_grand_staircase()
	_build_storage_alcove()
	_build_catacomb_tunnel()
	_build_snow_courtyard()
	_build_quarantine_morgue()
	_build_cabin()
	_build_sawmill_perimeter()
	_build_extended_logging_yard()
	_build_occluders()
	_build_interactables()
	_build_polish_dressing()
	_build_world_life()
	_build_snow_particles()
	_build_voxel_gi()
	_optimize_lights_recursive(self)
	apply_graphics_toggles()
	build_navigation()


func build_world_web_async(hud: BodycamHUD = null) -> void:
	_is_compat_cached = (RenderingServer.get_current_rendering_method() == "gl_compatibility")
	if _is_compat_cached:
		user_pom_level = 0.0
	_opaque_mat_cache.clear()
	_opaque_mesh_cache.clear()
	var tree := get_tree()
	await _load_assets_web_async(hud)
	if hud: hud.set_loading_status("BODYCAM-04 // BUILDING ASYLUM LOBBY & BOILER WING...")
	_setup_environment()
	_build_asylum_lobby()
	_build_boiler_wing()
	await tree.process_frame
	if hud: hud.set_loading_status("BODYCAM-04 // BUILDING GRAND STAIRCASE...")
	_build_grand_staircase()
	_build_storage_alcove()
	await tree.process_frame
	if hud: hud.set_loading_status("BODYCAM-04 // BUILDING CATACOMB TUNNEL...")
	_build_catacomb_tunnel()
	await tree.process_frame
	if hud: hud.set_loading_status("BODYCAM-04 // BUILDING WINTER COURTYARD & QUARANTINE MORGUE...")
	_build_snow_courtyard()
	_build_quarantine_morgue()
	await tree.process_frame
	if hud: hud.set_loading_status("BODYCAM-04 // BUILDING CABIN, SAWMILL & LOGGING MILL...")
	_build_cabin()
	_build_sawmill_perimeter()
	_build_extended_logging_yard()
	await tree.process_frame
	_build_occluders()
	_build_interactables()
	_build_polish_dressing()
	_build_world_life()
	_build_snow_particles()
	_build_voxel_gi()
	_optimize_lights_recursive(self)
	apply_graphics_toggles()
	if hud: hud.set_loading_status("BODYCAM-04 // LOADING NAVIGATION...")
	await tree.process_frame
	build_navigation()
	await tree.process_frame


func _optimize_lights_recursive(n: Node) -> void:
	if n is OmniLight3D or n is SpotLight3D:
		var l := n as Light3D
		var r := (l as OmniLight3D).omni_range if l is OmniLight3D else (l as SpotLight3D).spot_range
		l.distance_fade_enabled = true
		if r >= 7.0:
			# Hero room/courtyard lights stay lit across full courtyard<->lobby sightlines; shadows still cull early!
			l.distance_fade_shadow = 16.0
			l.distance_fade_begin = 64.0
			l.distance_fade_length = 16.0
		else:
			l.distance_fade_shadow = 12.0
			l.distance_fade_begin = 30.0
			l.distance_fade_length = 12.0
		if l is OmniLight3D and l.shadow_enabled:
			# Animated zombies in omni range invalidate dual-paraboloid omni caches (+425 shadow draws/frame); keep SpotLights + flashlight shadowing!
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


func _make_opaque_if_fake_alpha(mat: Material) -> Material:
	if mat == null or not (mat is BaseMaterial3D):
		return mat
	var bm := mat as BaseMaterial3D
	if bm.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
		return mat
	var mname := str(bm.resource_name).to_lower()
	if "fir_tree_01_twig" in mname or "fir_sapling_medium_twigs" in mname or "grass_medium_01" in mname or "fern_02" in mname:
		var key := bm.get_instance_id()
		if _opaque_mat_cache.has(key):
			return _opaque_mat_cache[key]
		var dup := bm.duplicate() as BaseMaterial3D
		dup.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		_opaque_mat_cache[key] = dup
		return dup
	return mat


func set_quality_preset(p: int) -> void:
	quality_preset = p
	_last_indoor = -1
	_last_tunnel = -1
	_last_outdoor = -1
	_last_side_trees = -1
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
			var allow_preset := (quality_preset >= 2) if gi_key == "tunnel" else true
			gi.visible = user_voxel_gi_enabled and not is_compat and allow_preset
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
	var ty := tan(deg_to_rad(clampf(cam.fov, 40.0, 120.0) * 0.5)) * 1.18
	var tx := ty * aspect * 1.15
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
	else:
		show_outdoor = 1 if (cam == null or _can_see_through_tunnel(cam, cam_pos, TUNNEL_DOOR, TUNNEL_EXIT)) else 0

	var show_side_trees := show_outdoor
	if world_env and world_env.environment and not debug_lock_env and not is_compat:
		var env := world_env.environment
		var ssao_on := user_ssao_enabled and ((z > -28.0) if quality_preset >= 2 else (z > -10.5))
		var ssr_on := user_ssr_enabled and (z > -27.5) and (quality_preset >= 2 or z > -9.0)
		if env.ssao_enabled != ssao_on:
			env.ssao_enabled = ssao_on
		if env.ssr_enabled != ssr_on:
			env.ssr_enabled = ssr_on
		var want_ssr_steps := 12 if quality_preset <= 1 else 24
		if env.ssr_max_steps != want_ssr_steps:
			env.ssr_max_steps = want_ssr_steps
		if env.volumetric_fog_enabled != user_vol_fog_enabled:
			env.volumetric_fog_enabled = user_vol_fog_enabled
		if quality_preset >= 2:
			var ssao_t := smoothstep(-24.0, -28.0, z)
			if ssao_on and absf(ssao_t - _last_ssao_t) > 0.01:
				_last_ssao_t = ssao_t
				env.ssao_intensity = lerpf(2.05, 1.05, ssao_t)
		else:
			var ssao_t := smoothstep(-8.0, -10.5, z)
			if ssao_on and absf(ssao_t - _last_ssao_t) > 0.01:
				_last_ssao_t = ssao_t
				env.ssao_intensity = lerpf(2.05, 0.0, ssao_t)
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
					gi.visible = base_gi_on and (quality_preset >= 2) and (show_outdoor == 1)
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
		if boiler_group: boiler_group.visible = b_in
		if staircase_group: staircase_group.visible = b_in
		if alcove_group: alcove_group.visible = b_in
	if show_tunnel != _last_tunnel:
		_last_tunnel = show_tunnel
		if tunnel_group: tunnel_group.visible = (show_tunnel == 1)
	if show_outdoor != _last_outdoor:
		_last_outdoor = show_outdoor
		var b_out := show_outdoor == 1
		if courtyard_group: courtyard_group.visible = b_out
		if morgue_group: morgue_group.visible = b_out
		if cabin_group: cabin_group.visible = b_out
		if sawmill_group: sawmill_group.visible = b_out
		if snow_particles: snow_particles.visible = b_out
		if bg_horde_group: bg_horde_group.visible = b_out and z > -61.0
	if show_outdoor == 1:
		if bg_horde_group:
			var want_horde := z > -61.0
			if bg_horde_group.visible != want_horde:
				bg_horde_group.visible = want_horde
		if snow_particles:
			var in_morgue := cam_pos.x < -18.3 and cam_pos.x > -40.7 and z > -56.6 and z < -40.4
			var in_shed := cam_pos.x > 11.9 and cam_pos.x < 23.1 and z > -88.1 and z < -75.9
			snow_particles.visible = not in_morgue and not in_shed
			snow_particles.position.x = clampf(cam_pos.x, -18.0, 18.0)
			snow_particles.position.z = clampf(cam_pos.z - 4.0, -106.0, -44.0)
	if show_side_trees != _last_side_trees:
		_last_side_trees = show_side_trees
		var b_side := show_side_trees == 1
		for mmi in _tree_bucket_left:
			if is_instance_valid(mmi): mmi.visible = b_side
		for mmi in _tree_bucket_right:
			if is_instance_valid(mmi): mmi.visible = b_side


func set_all_zones_visible_for_bake(all_vis: bool) -> void:
	if lobby_group: lobby_group.visible = all_vis
	if boiler_group: boiler_group.visible = all_vis
	if staircase_group: staircase_group.visible = all_vis
	if alcove_group: alcove_group.visible = all_vis
	if tunnel_group: tunnel_group.visible = all_vis
	if courtyard_group: courtyard_group.visible = all_vis
	if morgue_group: morgue_group.visible = all_vis
	if cabin_group: cabin_group.visible = all_vis
	if sawmill_group: sawmill_group.visible = all_vis
	if bg_horde_group: bg_horde_group.visible = all_vis
	for mmi in _tree_bucket_left:
		if is_instance_valid(mmi): mmi.visible = all_vis
	for mmi in _tree_bucket_right:
		if is_instance_valid(mmi): mmi.visible = all_vis
	if not all_vis:
		_last_indoor = -1
		_last_tunnel = -1
		_last_outdoor = -1
		_last_side_trees = -1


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
	"prop_boiler", "prop_morgue_table", "prop_morgue_drawers", "prop_breach_gate", "prop_perk_cabinet", "prop_stair_collapse", "prop_gurney"
]


func _load_assets() -> void:
	for m in ["tunnel_vault_bay", "rubble_mound", "lamp_base", "lamp_shade", "pine_trunk", "pine_foliage"]:
		var p := "res://assets/meshes/%s.obj" % m
		if ResourceLoader.exists(p):
			meshes[m] = load(p)

	var is_web := OS.has_feature("web")
	for gname in WORLD_GLB_LIST:
		if is_web and (gname == "zombie_tactical" or gname == "zombie_runner") and ResourceLoader.exists("res://assets/baked/%s.scn" % gname):
			continue
		var gp := "res://assets/models/%s.glb" % gname
		if ResourceLoader.exists(gp):
			glbs[gname] = load(gp)

	_build_materials()


func _load_assets_web_async(hud: BodycamHUD = null) -> void:
	var tree := get_tree()
	for m in ["tunnel_vault_bay", "rubble_mound", "lamp_base", "lamp_shade", "pine_trunk", "pine_foliage"]:
		var p := "res://assets/meshes/%s.obj" % m
		if ResourceLoader.exists(p):
			meshes[m] = load(p)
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
		if Time.get_ticks_msec() - t0 >= 20:
			if hud:
				hud.set_loading_status("BODYCAM-04 // LOADING WORLD ASSETS (%d/%d)..." % [i + 1, total])
			await tree.process_frame
			t0 = Time.get_ticks_msec()

	if hud:
		hud.set_loading_status("BODYCAM-04 // LOADING MATERIALS & TEXTURES...")
	await tree.process_frame
	_build_materials()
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
	mats["tile"] = _make_pbr("tile_asylum", 0.66, 0.0, Color(0.55, 0.55, 0.52), Vector3(0.55, 0.55, 0.55), 1.5, true)
	mats["metal"] = _make_pbr("metal_tactical", 0.48, 0.78, Color(0.56, 0.58, 0.60), Vector3(1.0, 1.0, 1.0), 1.25, false)
	mats["bark"] = _make_pbr("bark_pine", 0.95, 0.0, Color(0.68, 0.65, 0.60), Vector3(1.0, 2.5, 1.0), 1.8, false)
	mats["barrel"] = _make_pbr("barrel_oak", 0.84, 0.12, Color(0.90, 0.86, 0.82), Vector3(1.0, 1.0, 1.0), 1.5, false)

	var smat := ShaderMaterial.new()
	smat.shader = load("res://shaders/wet_snow_ground.gdshader")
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
	lshade.shader = preload("res://shaders/linen_shade.gdshader")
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
	mat.shader = load("res://shaders/arch_weathered.gdshader")
	mat.set_shader_parameter("albedo_tex", load("res://assets/textures/%s_albedo.jpg" % prefix))
	mat.set_shader_parameter("normal_tex", load("res://assets/textures/%s_normal.jpg" % prefix))
	mat.set_shader_parameter("rough_tex", load("res://assets/textures/%s_rough.jpg" % prefix))
	mat.set_shader_parameter("ao_tex", load("res://assets/textures/%s_ao.jpg" % prefix))
	var disp_p := "res://assets/textures/%s_disp.jpg" % prefix
	if ResourceLoader.exists(disp_p):
		mat.set_shader_parameter("disp_tex", load(disp_p))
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
	mat.albedo_texture = load("res://assets/textures/%s_albedo.jpg" % prefix)
	mat.normal_enabled = true
	mat.normal_texture = load("res://assets/textures/%s_normal.jpg" % prefix)
	mat.normal_scale = n_scale
	mat.roughness_texture = load("res://assets/textures/%s_rough.jpg" % prefix)
	mat.roughness = rough
	mat.ao_enabled = true
	mat.ao_texture = load("res://assets/textures/%s_ao.jpg" % prefix)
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
	for c in n.get_children():
		_tag_static_bodies(c, surf)


func _add_glb(parent: Node3D, key: String, pos: Vector3, rot := Vector3.ZERO,
		scl := Vector3.ONE, with_box_col := Vector3.ZERO, mat_override: Material = null) -> Node3D:
	if not glbs.has(key) or glbs[key] == null:
		return null
	var inst: Node3D = glbs[key].instantiate()
	inst.position = pos
	inst.rotation = rot
	inst.scale = scl
	if mat_override:
		_apply_mat_recursive(inst, mat_override)
	_optimize_glb_meshes(inst, key)
	var surf := _infer_surface_from_key(key)
	if mat_override and mat_override.has_meta(&"surface"):
		surf = str(mat_override.get_meta(&"surface"))
	_tag_static_bodies(inst, surf)
	parent.add_child(inst)
	if with_box_col != Vector3.ZERO:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		sb.set_meta(&"surface", surf)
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
			var fixed_ov := _make_opaque_if_fake_alpha(mi.material_override)
			if fixed_ov != mi.material_override:
				mi.material_override = fixed_ov
		elif mi.mesh:
			for si in range(mi.mesh.get_surface_count()):
				var cur_m := mi.get_active_material(si)
				var fixed_m := _make_opaque_if_fake_alpha(cur_m)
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

	var is_compat := _is_compat_renderer()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.background_energy_multiplier = 0.14 if is_compat else 0.10
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.018, 0.022, 0.030) if is_compat else Color(0.008, 0.010, 0.014)
	env.ambient_light_energy = 0.055 if is_compat else 0.002
	env.ambient_light_sky_contribution = 0.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.24 if is_compat else 1.06
	env.tonemap_agx_white = 10.5
	env.tonemap_agx_contrast = 1.28
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 0.94
	env.adjustment_brightness = 1.0
	env.sdfgi_enabled = false

	if is_compat:
		env.fog_enabled = true
		env.fog_light_color = Color(0.08, 0.10, 0.14)
		env.fog_density = 0.015
	else:
		env.ssao_enabled = true
		env.ssao_radius = 0.65
		env.ssao_intensity = 2.05
		env.ssao_power = 1.65
		env.ssao_horizon = 0.06
		env.ssao_light_affect = 0.42
		env.ssil_enabled = false
		env.ssil_radius = 2.5
		env.ssil_intensity = 0.88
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

	moon_light = DirectionalLight3D.new()
	moon_light.light_color = Color(0.46, 0.58, 0.82)
	moon_light.light_energy = 0.24
	moon_light.light_volumetric_fog_energy = 0.06
	moon_light.light_bake_mode = Light3D.BAKE_DISABLED
	moon_light.shadow_enabled = false
	moon_light.visible = false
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
	if world_env == null or world_env.environment == null:
		return
	var env := world_env.environment
	var sky_mat := env.sky.sky_material as ProceduralSkyMaterial if (env.sky != null) else null
	var is_compat := _is_compat_renderer()
	if daylight_mode:
		if sky_mat:
			sky_mat.sky_top_color = Color(0.18, 0.34, 0.58)
			sky_mat.sky_horizon_color = Color(0.68, 0.76, 0.86)
			sky_mat.ground_bottom_color = Color(0.28, 0.32, 0.38)
			sky_mat.ground_horizon_color = Color(0.56, 0.62, 0.70)
			sky_mat.sky_curve = 0.16
			sky_mat.energy_multiplier = 1.15
			sky_mat.sun_angle_max = 18.0
		env.background_energy_multiplier = 1.05
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_sky_contribution = 0.78
		env.ambient_light_energy = 0.78
		env.tonemap_exposure = 0.80 if not is_compat else 0.94
		if is_compat:
			env.fog_enabled = true
			env.fog_light_color = Color(0.68, 0.75, 0.84)
			env.fog_density = 0.005
		else:
			env.volumetric_fog_density = 0.0032
			env.volumetric_fog_albedo = Color(0.76, 0.82, 0.90)
			env.volumetric_fog_length = 68.0
		if moon_light:
			moon_light.visible = true
			moon_light.light_color = Color(1.0, 0.94, 0.84)
			moon_light.light_energy = 2.45
			moon_light.light_volumetric_fog_energy = 0.35
			moon_light.shadow_enabled = not is_compat
			moon_light.shadow_blur = 1.4
			moon_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			moon_light.directional_shadow_max_distance = 75.0
			moon_light.rotation_degrees = Vector3(-34.0, 128.0, 0.0)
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
		env.ambient_light_energy = 0.055 if is_compat else 0.002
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
			moon_light.visible = false
			moon_light.shadow_enabled = false
			moon_light.light_color = Color(0.46, 0.58, 0.82)
			moon_light.light_energy = 0.24
			moon_light.light_volumetric_fog_energy = 0.06
			moon_light.rotation_degrees = Vector3(-38.0, 28.0, 0.0)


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
	var world_pos := pos
	var cur: Node3D = parent
	while cur != null and cur != self:
		world_pos = cur.transform * world_pos
		cur = cur.get_parent() as Node3D
	rp.position = world_pos
	rp.size = size
	rp.update_mode = ReflectionProbe.UPDATE_ONCE
	rp.box_projection = true
	rp.enable_shadows = false
	rp.interior = interior
	rp.intensity = intensity
	rp.cull_mask = 1
	rp.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	rp.ambient_color = Color(0.14, 0.11, 0.08) if interior else Color(0.05, 0.07, 0.11)
	rp.ambient_color_energy = 0.07 if interior else 0.10
	add_child(rp)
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


func _get_fixed_opaque_mesh(msh: Mesh) -> Mesh:
	if msh == null:
		return null
	var iid := msh.get_instance_id()
	if _opaque_mesh_cache.has(iid):
		return _opaque_mesh_cache[iid]
	var needs_fix := false
	for si in range(msh.get_surface_count()):
		var sm := msh.surface_get_material(si)
		if sm != null and _make_opaque_if_fake_alpha(sm) != sm:
			needs_fix = true
			break
	if not needs_fix:
		_opaque_mesh_cache[iid] = msh
		return msh
	var d_msh := msh.duplicate() as Mesh
	for si in range(d_msh.get_surface_count()):
		var sm := d_msh.surface_get_material(si)
		if sm != null:
			var fixed := _make_opaque_if_fake_alpha(sm)
			if fixed != sm:
				d_msh.surface_set_material(si, fixed)
	_opaque_mesh_cache[iid] = d_msh
	return d_msh


func _add_glb_multimesh(parent: Node3D, key: String, transforms: Array[Transform3D],
		mat_override: Material = null, lod_bias := 0.90, out_mmis: Array[MultiMeshInstance3D] = []) -> void:
	if transforms.is_empty() or not glbs.has(key) or glbs[key] == null:
		return
	var tmpl: Node3D = glbs[key].instantiate()
	var parts: Array[Dictionary] = []
	_collect_glb_part_meshes(tmpl, Transform3D.IDENTITY, parts)
	tmpl.free()
	for p in parts:
		var msh: Mesh = _get_fixed_opaque_mesh(p["mesh"])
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
			mmi.material_override = _make_opaque_if_fake_alpha(mat_override)
		elif p["mat"] != null:
			mmi.material_override = _make_opaque_if_fake_alpha(p["mat"])
		parent.add_child(mmi)
		out_mmis.append(mmi)


func _add_glb_spatial_chunks(parent: Node3D, key: String, transforms: Array[Transform3D],
		mat_override: Material = null, lod_bias := 1.35) -> void:
	if transforms.is_empty():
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
		_add_glb_multimesh(parent, key, cell_xfs, mat_override, lod_bias, chunk_mmis)
		if max_x < -6.0:
			_tree_bucket_left.append_array(chunk_mmis)
		elif min_x > 6.0:
			_tree_bucket_right.append_array(chunk_mmis)
		if avg_z < -56.0 or absf(avg_x) > 18.0:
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
	parquet.shader = preload("res://shaders/salvaged_parquet.gdshader")
	parquet.set_shader_parameter("oak", preload("res://assets/models/herringbone_blocks_SalvagedOakalbedo.jpg"))
	parquet.set_shader_parameter("grain", preload("res://assets/models/herringbone_blocks_SalvagedOaknormal.jpg"))
	parquet.set_shader_parameter("silt", preload("res://assets/textures/mud_rocks_albedo.jpg"))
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
	_add_box(g, Vector3(-10.15, 3.5, 0), Vector3(0.35, 7.2, 16.4), mats["plaster"])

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

	_add_box(g, Vector3(9.88, 0.72, -3.05), Vector3(0.14, 1.44, 9.7), mats["wood_carved"], Vector3.ZERO, false)
	_add_box(g, Vector3(9.82, 1.46, -3.05), Vector3(0.22, 0.11, 9.7), mats["wood_carved"], Vector3.ZERO, false)
	_add_box(g, Vector3(9.88, 0.72, 6.28), Vector3(0.14, 1.44, 3.24), mats["wood_carved"], Vector3.ZERO, false)
	_add_box(g, Vector3(9.82, 1.46, 6.28), Vector3(0.22, 0.11, 3.24), mats["wood_carved"], Vector3.ZERO, false)
	_add_box(g, Vector3(0.0, 0.72, 7.88), Vector3(19.8, 1.44, 0.14), mats["wood_carved"], Vector3.ZERO, false)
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
	_add_glb(g, "hanging_industrial_lamp", Vector3(-2.4, 5.45, -3.5), Vector3.ZERO, Vector3(1.25, 1.25, 1.25))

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
	paper_mat.albedo_texture = preload("res://assets/textures/admissions_ledger.jpg")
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
	# The landing returns above the service passage, exposing the plaster soffit below its rail.
	var upper_flight := Node3D.new()
	upper_flight.position = Vector3(-4.81,3.50,-1.50)
	upper_flight.rotation.y = PI
	upper_flight.scale = Vector3(0.78,0.95,1.03)
	g.add_child(upper_flight)
	_add_glb(upper_flight, "worn_oak_flight", Vector3.ZERO)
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
	if not OS.has_feature("web"):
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
		damp.shader = preload("res://shaders/quarry_stone.gdshader")
		damp.set_shader_parameter("stone",preload("res://assets/models/quarry_fall_SootedMasonry.jpg"))
		damp.set_shader_parameter("relief",preload("res://assets/models/quarry_fall_QuarryRelief.jpg"))
		damp.set_shader_parameter("aggregate",preload("res://assets/textures/concrete_rubble_albedo.jpg"))
		_apply_mat_recursive(collapse_pile,damp)
	# Rubble accumulates at the springing of the vault, leaving a worn strip down the middle.
	var bank := ShaderMaterial.new()
	bank.shader = preload("res://shaders/collapsed_masonry.gdshader")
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


func _snow_height_at(wx: float, wz: float) -> float:
	# Exact 1:1 mirror of snow_height_fast() in wet_snow_ground.gdshader
	var edge := smoothstep(1.5, 5.2, absf(wx + 1.4 * sin(wz * 0.14)))
	var drift := _snow_vnoise(Vector2(wx * 0.36, wz * 0.36)) * (0.18 + 0.50 * edge)
	var track_x := wx + sin(wz * 0.29) * 0.67
	var rut := exp(-6.5 * pow(absf(absf(track_x) - 0.72), 2.0))
	var in_yard := smoothstep(-27.8, -28.8, wz)
	var wall_bank := in_yard * smoothstep(2.1, 3.8, absf(wx)) * exp(-absf(-28.4 - wz) * 0.75) * 0.34
	var fence_bank := in_yard * exp(-pow((absf(wx) - 8.4) / 1.45, 2.0)) * 0.22
	var cabin_bank := smoothstep(-51.5, -53.4, wz) * smoothstep(1.6, 3.4, absf(wx)) * 0.28
	return drift - 0.11 * rut + 0.06 * sin(wx * 1.4 + wz * 0.9) + wall_bank + fence_bank + cabin_bank


func _build_snow_courtyard() -> void:
	var g := Node3D.new()
	g.name = "SnowCourtyard"
	courtyard_group = g
	add_child(g)
	_add_reflection_probe(g, Vector3(0.0, 4.5, -48.0), Vector3(48.0, 14.0, 46.0), false, 1.05)

	var hmap_body := StaticBody3D.new()
	hmap_body.name = "SnowTerrainCollider"
	hmap_body.collision_layer = 1
	hmap_body.set_meta(&"surface", "snow")
	var hmap_cs := CollisionShape3D.new()
	var hmap := HeightMapShape3D.new()
	hmap.map_width = 89
	hmap.map_depth = 92
	var hdata := PackedFloat32Array()
	hdata.resize(89 * 92)
	for iz in 92:
		var wz := -118.5 + float(iz)
		var row_off := iz * 89
		for ix in 89:
			var wx := -44.0 + float(ix)
			hdata[row_off + ix] = _snow_height_at(wx, wz)
	hmap.map_data = hdata
	hmap_cs.shape = hmap
	hmap_cs.position = Vector3(0.0, 0.0, -73.0)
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
	_add_glb(g, "wooden_lantern", lp1 + Vector3(-0.62, 2.52, 0), Vector3.ZERO, Vector3(1.25, 1.25, 1.25))
	_spawn_crate(g, lp1 + Vector3(-0.45, 0.0, 0.55), 0.4, 0.92)
	var b1 := _add_box(g, lp1 + Vector3(-0.62, 2.74, 0), Vector3(0.14, 0.18, 0.14), mats["bulb_warm"], Vector3.ZERO, false)
	if b1:
		b1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
		fir_xforms.append(Transform3D(Basis.from_euler(Vector3(0, h_rng.randf_range(0, TAU), 0)).scaled(Vector3.ONE * nsc), Vector3(nx, _snow_height_at(nx, nz) - 0.15, nz)))
	for si in range(8):
		var sz := -74.0 - float(si) * 5.6
		for sx_base: float in [-26.5, 26.5]:
			var sx := sx_base + h_rng.randf_range(-1.5, 1.5)
			var ssc := h_rng.randf_range(1.05, 1.55)
			fir_xforms.append(Transform3D(Basis.from_euler(Vector3(0, h_rng.randf_range(0, TAU), 0)).scaled(Vector3.ONE * ssc), Vector3(sx, _snow_height_at(sx, sz) - 0.15, sz)))

	for trunk in [
		[Vector3(-14.66, -0.1, -39.18), 1.72],
		[Vector3(-9.98, -0.1, -39.66), 1.64],
		[Vector3(-12.98, -0.1, -41.56), 1.80],
	]:
		dead_xforms.append(Transform3D(Basis.from_euler(Vector3(0.03, 0.41, 0.07)).scaled(Vector3.ONE * trunk[1]), trunk[0]))
	_add_glb_spatial_chunks(g, "fir_tree", fir_xforms, null, 1.35)
	_add_glb_spatial_chunks(g, "dead_winter_tree", dead_xforms, null, 1.35)
	_add_glb_spatial_chunks(g, "young_fir", yfir_xforms, null, 1.35)
	_add_glb_spatial_chunks(g, "winter_pine", pine_xforms, null, 1.35)
	for trunk in [
		[Vector3(-14.43, -0.19, -38.92), 1.25, 0.83],
		[Vector3(-10.35, -0.19, -38.83), 1.34, -1.12],
		[Vector3(-12.77, -0.16, -40.72), 1.43, -0.43],
	]:
		_add_glb(g, "spruce_snag", trunk[0], Vector3(0.06, trunk[2], 0.08), Vector3(trunk[1], trunk[1] * 1.31, trunk[1]))
	bg_horde_group = Node3D.new()
	bg_horde_group.name = "CourtyardHorde"
	g.add_child(bg_horde_group)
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

	# Expanded perimeter boundaries enclosing West Quarantine Morgue (X=-42.5) and Extended North Logging Yard (Z=-114.5)!
	_add_box(g, Vector3(-42.5, 3, -72), Vector3(1, 6, 92), mats["timber"]).visible = false
	_add_box(g, Vector3(28, 3, -72), Vector3(1, 6, 92), mats["timber"]).visible = false
	_add_box(g, Vector3(-7, 3, -114.5), Vector3(72, 6, 1), mats["timber"]).visible = false
	# Close the southern snow terrain edge outside the tunnel facade (|X| > 11.4, Z = -27.5) so nobody can walk off the snow void!
	_add_box(g, Vector3(-27.0, 3.0, -27.8), Vector3(31.5, 6.0, 1.0), mats["timber"]).visible = false
	_add_box(g, Vector3( 19.8, 3.0, -27.8), Vector3(17.0, 6.0, 1.0), mats["timber"]).visible = false

	# Collidable courtyard cover island (crates + timber barrier) creating a readable figure-8 kiting circuit!
	var h_isl := _snow_height_at(-1.8, -45.5)
	_add_glb(g, "military_crate", Vector3(-1.8, h_isl, -45.5), Vector3(0.0, 0.32, 0.0), Vector3(1.18, 1.18, 1.18), Vector3(1.3, 0.95, 0.9))
	_add_glb(g, "wooden_crate", Vector3(-0.7, h_isl, -46.0), Vector3(0.0, -0.25, 0.0), Vector3(1.05, 1.05, 1.05), Vector3(1.0, 0.95, 1.0))

	spawn_points.append(Vector3(-5.0, 0.1, -34.0))
	spawn_points.append(Vector3(5.5, 0.1, -36.5))
	spawn_points.append(Vector3(-10.5, 0.1, -45.0))
	spawn_points.append(Vector3(10.5, 0.1, -46.5))


func _find_type(root: Node, cls: String) -> Node:
	if root.get_class() == cls:
		return root
	for c in root.get_children():
		var f := _find_type(c, cls)
		if f:
			return f
	return null


func _build_cabin() -> void:
	var g := Node3D.new()
	g.name = "TimberCabin"
	g.position = Vector3(0.0, 0.0, -56.0)
	cabin_group = g
	add_child(g)

	_add_glb(g, "cabin_facade", Vector3(0, -0.03, 2.36), Vector3.ZERO, Vector3(1.20, 1.13, 1.29))

	_add_box(g, Vector3(0, 0.06, 0), Vector3(7.4, 0.16, 6.2), mats["timber"]).visible = false
	# Rear cabin wall split to create a real 2.2m rear pass-through doorway into the north snow yard!
	_add_box(g, Vector3(-2.4, 2.2, -3.05), Vector3(2.6, 4.4, 0.26), mats["timber"]).visible = false
	_add_box(g, Vector3( 2.4, 2.2, -3.05), Vector3(2.6, 4.4, 0.26), mats["timber"]).visible = false
	_add_box(g, Vector3(-3.65, 2.2, 0.0), Vector3(0.26, 4.4, 6.2), mats["timber"]).visible = false
	_add_box(g, Vector3(3.65, 2.2, 0.0), Vector3(0.26, 4.4, 6.2), mats["timber"]).visible = false
	_add_box(g, Vector3(-2.35, 2.2, 3.1), Vector3(2.7, 4.4, 0.28), mats["timber"]).visible = false
	_add_box(g, Vector3(2.35, 2.2, 3.1), Vector3(2.7, 4.4, 0.28), mats["timber"]).visible = false

	_add_glb(g, "wine_barrel", Vector3(-1.72, 0.14, 4.25), Vector3(0, 0.4, 0.06), Vector3(0.86, 0.86, 0.86))
	_add_glb(g, "wooden_crate", Vector3(-2.55, 0.0, 4.85), Vector3(0, 0.35, -0.05), Vector3(0.88, 0.88, 0.88))
	_add_glb(g, "ammo_box", Vector3(1.62, 0.14, 4.15), Vector3(0, -0.52, 0), Vector3(1.25, 1.25, 1.25))
	_add_glb(g, "trashbag", Vector3(2.32, 0.0, 4.95), Vector3(0, 1.2, 0), Vector3(1.15, 1.15, 1.15))
	_add_glb(g, "fallen_log", Vector3(3.15, 0.0, 5.55), Vector3(0, 0.38, 0), Vector3(0.85, 0.85, 0.85))
	_add_glb(g, "winter_grass", Vector3(-2.15, 0.0, 6.15), Vector3(0, 0.7, 0), Vector3(1.35, 1.35, 1.35))
	_add_glb(g, "winter_grass", Vector3(2.45, 0.0, 6.45), Vector3(0, 2.1, 0), Vector3(1.40, 1.40, 1.40))
	_add_glb(g, "dead_quiver_branch_01", Vector3(-1.45, 0.02, 7.20), Vector3(0, 0.5, 0), Vector3(1.15, 1.15, 1.15))

	_add_glb(g, "hanging_industrial_lamp", Vector3(-1.85, 3.35, -1.2), Vector3.ZERO, Vector3(0.95, 0.95, 0.95))
	# Pitch-dark charred interior backing behind doorway so zombies emerge from an eerie dark cabin void (Ref #15!)
	var dark_void := StandardMaterial3D.new()
	dark_void.metallic_specular = 0.0
	dark_void.albedo_color = Color(0.009, 0.007, 0.005)
	dark_void.roughness = 0.98
	_add_box(g, Vector3(-2.6, 2.0, 0.5), Vector3(0.18, 3.8, 4.6), dark_void, Vector3.ZERO, false)
	_add_box(g, Vector3(2.6, 2.0, 0.5), Vector3(0.18, 3.8, 4.6), dark_void, Vector3.ZERO, false)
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
	porch_pool.light_bake_mode = Light3D.BAKE_STATIC
	g.add_child(porch_pool)
	porch_pool.look_at_from_position(g.to_global(Vector3(0.55, 4.67, 4.12)), g.to_global(Vector3(0.42, 0.0, 9.7)))
	_add_glb(g, "split_siding", Vector3(0.0, 2.85, 3.24), Vector3(-0.026, -0.014, 0.021), Vector3(1.40, 0.76, 1.08))
	_add_glb(g, "hanging_industrial_lamp", Vector3(0.55, 4.94, 3.70), Vector3(0.10, -0.30, -0.09), Vector3.ONE * 0.86)
	_add_glb(g, "threshold_lining", Vector3(0.02, 0.06, 3.48), Vector3(0, 0.012, -0.009), Vector3(0.96, 0.91, 1))
	_add_glb(g, "ward_door", Vector3(0.97, 0.10, 3.45), Vector3(0, 1.70, -0.045), Vector3(1.04, 1.21, 1))
	_add_glb(g, "splinter_heap", Vector3(-1.65, 0.00, 6.02), Vector3(-0.04, -0.73, 0), Vector3(0.82, 0.64, 0.68))
	_add_glb(g, "split_siding", Vector3(-3.47, -0.08, 4.02), Vector3(0.02, 0.10, 0.028), Vector3(0.84, 0.99, 1.01))
	_add_glb(g, "split_siding", Vector3(3.33, -0.12, 4.14), Vector3(-0.03, -0.14, -0.034), Vector3(0.77, 1.05, 0.96))
	_add_glb(g, "porch_steps", Vector3(0.10, -0.19, 5.75), Vector3(0.06, -PI * 0.5, -0.04), Vector3(1.50, 1, 1.74))
	_add_glb(g, "plaster_fall", Vector3(-2.08, -0.17, 6.16), Vector3(-0.10, 0.91, 0.04), Vector3(0.54, 0.46, 0.76))
	_add_glb(g, "caged_sconce", Vector3(1.78, 2.63, 6.12), Vector3.ZERO, Vector3.ONE * 0.86)
	_add_glb(g, "wooden_chair", Vector3(-2.02, 0.04, 5.86), Vector3(0.38, 0.67, -1.13), Vector3.ONE * 0.94)
	_add_glb(g, "dry_windfall", Vector3(1.78, 0.02, 6.73), Vector3(0, -0.89, 0), Vector3.ONE * 0.85)
	spawn_points.append(Vector3(0.0, 0.1, -51.5))


func _spawn_evidence_chest(parent: Node3D, node_name: String, pos: Vector3, rot_y: float) -> InteractableObject:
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
	interactables.append(mbox)
	return mbox


func _build_sawmill_perimeter() -> void:
	var g := Node3D.new()
	g.name = "FrozenSawmill"
	sawmill_group = g
	add_child(g)

	# 1. Perimeter fence at z = -66.0 extended west to x = -43.0 (ZERO bypass gap!) with Breach Gate opening at x = 5.5..10.5 (750 PTS)
	_add_box(g, Vector3(-18.75, 1.35, -66.0), Vector3(48.5, 2.7, 0.28), mats["timber"])
	_add_box(g, Vector3(19.25, 1.35, -66.0), Vector3(17.5, 2.7, 0.28), mats["timber"])
	for px: float in [-38.0, -30.0, -22.0, -14.0, -6.0, 2.0, 5.4, 10.6, 16.0, 22.0]:
		_add_box(g, Vector3(px, 1.55, -66.0), Vector3(0.28, 3.1, 0.28), mats["timber"], Vector3.ZERO, false)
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
	_add_glb(g, "watchtower_aaa", Vector3(-13.0, 0.0, -84.0), Vector3.ZERO, Vector3.ONE)
	_add_box(g, Vector3(-13.0, 6.86, -84.0), Vector3(6.2, 0.30, 6.2), mats["timber"]).visible = false
	# Waist-high parapet colliders matching watchtower_aaa.glb (leaving south-west stair opening clear!)
	_add_box(g, Vector3(-13.0, 7.62, -86.85), Vector3(6.0, 1.25, 0.24), mats["timber"]).visible = false
	_add_box(g, Vector3(-11.75, 7.62, -81.15), Vector3(3.5, 1.25, 0.24), mats["timber"]).visible = false
	_add_box(g, Vector3(-10.15, 7.62, -84.0), Vector3(0.24, 1.25, 5.8), mats["timber"]).visible = false
	_add_box(g, Vector3(-15.85, 7.62, -85.25), Vector3(0.24, 1.25, 3.3), mats["timber"]).visible = false
	# Two-flight climbable ramp stairs aligned cleanly into the open south-west corner (x=-15.2, z=-81.2)!
	_add_box(g, Vector3(-18.2, 1.85, -77.5), Vector3(2.2, 0.24, 9.8), mats["timber"], Vector3(-0.39, 0.0, 0.0))
	_add_box(g, Vector3(-16.8, 3.65, -72.5), Vector3(5.0, 0.26, 2.6), mats["timber"])
	_add_box(g, Vector3(-19.0, 1.80, -72.5), Vector3(0.26, 3.65, 0.26), mats["timber"])
	_add_box(g, Vector3(-14.6, 1.80, -72.5), Vector3(0.26, 3.65, 0.26), mats["timber"])
	_add_box(g, Vector3(-15.4, 5.30, -77.0), Vector3(2.2, 0.24, 9.2), mats["timber"], Vector3(0.37, 0.0, 0.0))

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
	_add_box(g, Vector3(16.0, h_shed - 0.12, -75.4), Vector3(3.2, 0.24, 1.6), mats["timber"], Vector3(0.18, 0.0, 0.0))
	_add_box(g, Vector3(11.4, h_shed - 0.12, -82.0), Vector3(1.6, 0.24, 3.2), mats["timber"], Vector3(0.0, 0.0, -0.18))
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
	_add_box(g, Vector3(-29.5, h_m - 0.12, -48.5), Vector3(22.4, 0.30, 16.4), floor_mat)
	var h_foot := _snow_height_at(-13.1, -48.5)
	var ramp_len := 5.4
	var y_west := h_m + 0.03
	var y_east := h_foot - 0.10
	var ramp_ang := -atan2(y_west - y_east, ramp_len)
	_add_box(g, Vector3(-15.8, (y_west + y_east) * 0.5 - 0.14, -48.5), Vector3(ramp_len, 0.28, 4.2), mats["concrete"], Vector3(0.0, 0.0, ramp_ang))
	_add_box(g, Vector3(-29.5, h_m + 4.35, -48.5), Vector3(22.4, 0.34, 16.4), mats["plaster_brick"])
	# Perimeter walls + dead-end west alley blocker behind x = -40.6
	_add_box(g, Vector3(-29.5, h_m + 2.15, -56.6), Vector3(22.4, 4.4, 0.4), mats["concrete"])
	_add_box(g, Vector3(-29.5, h_m + 2.15, -40.4), Vector3(22.4, 4.4, 0.4), mats["concrete"])
	_add_box(g, Vector3(-40.6, h_m + 2.15, -48.5), Vector3(0.4, 4.4, 16.4), mats["concrete"])
	_add_box(g, Vector3(-41.6, h_m + 2.5, -48.5), Vector3(1.8, 6.0, 16.6), mats["concrete"]).visible = false
	_add_box(g, Vector3(-18.4, h_m + 2.15, -53.45), Vector3(0.4, 4.4, 6.5), mats["concrete"])
	_add_box(g, Vector3(-18.4, h_m + 2.15, -43.55), Vector3(0.4, 4.4, 6.5), mats["concrete"])
	_add_box(g, Vector3(-18.4, h_m + 3.75, -48.5), Vector3(0.4, 1.25, 3.6), mats["concrete"])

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

	# Wall-Buy KAR98K MAUSER (1200 PTS) on South Morgue Wall!
	_spawn_wall_buy(g, "WallBuy_Kar98k", 14, 1200, 250, Vector3(-29.5, h_m + 1.45, -40.75), PI)

	morgue_spawn_points = [
		Vector3(-38.5, h_m + 0.1, -54.0),
		Vector3(-38.5, h_m + 0.1, -42.5),
		Vector3(-26.0, h_m + 0.1, -54.2),
		Vector3(-23.0, h_m + 0.1, -42.2),
	]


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

	# Activatable Spinning Sawmill Blade Trap (1000 PTS) right in the timber chute (exact ground height for switch & tightened kill-box!)
	var sw_y := _snow_height_at(3.8, -95.8)
	_spawn_trap(g, "SawmillBladeTrap", "sawblade", "SPINNING SAWMILL BLADE TRAP", 1000,
		Vector3(3.8, sw_y + 1.25, -95.8), Vector3(0.0, hy + 1.45, -98.0), Vector3(1.85, 2.0, 0.95), 18.0, 35.0)

	# Timber foreman booth wall holding Wall-Buy M1 GARAND .30-06 (1400 PTS)!
	var by := _snow_height_at(9.0, -95.5)
	_add_box(g, Vector3(9.0, by + 1.5, -95.5), Vector3(0.32, 3.0, 3.6), mats["timber"])
	_spawn_wall_buy(g, "WallBuy_Garand", 13, 1400, 250, Vector3(8.72, by + 1.45, -95.5), -PI * 0.5)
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
	var chalk_m := StandardMaterial3D.new()
	chalk_m.albedo_color = Color(0.86, 0.92, 1.0); chalk_m.emission_enabled = true
	chalk_m.emission = Color(0.55, 0.80, 1.0); chalk_m.emission_energy_multiplier = 0.75
	_add_box(wb, Vector3(0.0, 0.27, 0.01), Vector3(1.26, 0.025, 0.02), chalk_m, Vector3.ZERO, false)
	_add_box(wb, Vector3(0.0, -0.27, 0.01), Vector3(1.26, 0.025, 0.02), chalk_m, Vector3.ZERO, false)

	# Mount the ACTUAL photoreal 3D weapon GLB cleanly on the wall plaque (AGENTS.md Rule #1!)
	var glb_p := str(PlayerBodycam.WEAPONS[w_idx].get("glb", ""))
	if glb_p != "" and ResourceLoader.exists(glb_p):
		var pk := load(glb_p) as PackedScene
		if pk:
			var inst := pk.instantiate() as Node3D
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

	# Solid grounded wall/pedestal control switch box (flush on floor!)
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new(); sh.size = Vector3(0.46, 1.35, 0.46)
	col.shape = sh; col.position = Vector3(0.0, -0.58, 0.0)
	tr.add_child(col)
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
	ind_l.position = Vector3(0.0, 0.36, 0.22)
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
		# Industrial twin floor gas-jet manifold pipes seated FLUSH on y=0.0 floor (zone_center.y = 1.0 -> local y = -0.93 with height 0.14 -> world 0.00..0.14m!)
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
		var fire_tex: Texture2D = load("res://assets/textures/fire_plume_sheet.png") as Texture2D if ResourceLoader.exists("res://assets/textures/fire_plume_sheet.png") else null
		var f_idx := 0
		var heights := [1.65, 2.18, 1.92, 2.30, 1.80, 2.20, 1.72, 2.05]
		var widths := [1.05, 1.25, 1.12, 1.28, 1.06, 1.22, 1.08, 1.24]
		for fz_o: float in [-1.25, 1.25]:
			for fx_o: float in [-1.45, -0.50, 0.50, 1.45]:
				var sm := ShaderMaterial.new()
				sm.shader = fire_sh
				if fire_tex:
					sm.set_shader_parameter("fire_tex", fire_tex)
					sm.set_shader_parameter("has_fire_tex", 1.0)
				sm.set_shader_parameter("atlas_fps", 16.0 + float(f_idx % 3) * 3.0)
				sm.set_shader_parameter("flip_x", -1.0 if (f_idx % 2 == 1) else 1.0)
				sm.set_shader_parameter("flame_speed", 3.1 + float(f_idx % 3) * 0.55)
				sm.set_shader_parameter("phase_seed", float(f_idx) * 2.91 + 1.3)
				sm.set_shader_parameter("intensity", 1.32 + float(f_idx % 3) * 0.12)
				sm.set_shader_parameter("smoke_mix", 0.58)
				sm.set_shader_parameter("billboard_y", 1.0)
				sm.set_shader_parameter("jet_mode", 0.0)
				sm.set_shader_parameter("blue_core", 0.35)
				var qm := QuadMesh.new()
				var fh: float = heights[f_idx % heights.size()]
				var fw: float = widths[f_idx % widths.size()]
				qm.size = Vector2(fw, fh)
				qm.material = sm
				var flame_q := MeshInstance3D.new()
				flame_q.mesh = qm
				flame_q.position = Vector3(fx_o + (0.06 if (f_idx % 2 == 0) else -0.06), -0.86 + fh * 0.46, fz_o)
				flame_q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				fx_root.add_child(flame_q)
				f_idx += 1
			# Overlapping low roaring manifold base flames anchored directly into the floor burner pipe (no floating cutoff!)
			for bx_o: float in [-0.95, 0.0, 0.95]:
				var bsm := ShaderMaterial.new()
				bsm.shader = fire_sh
				if fire_tex:
					bsm.set_shader_parameter("fire_tex", fire_tex)
					bsm.set_shader_parameter("has_fire_tex", 1.0)
				bsm.set_shader_parameter("atlas_fps", 18.0 + absf(bx_o) * 2.5)
				bsm.set_shader_parameter("flip_x", -1.0 if bx_o < 0.0 else 1.0)
				bsm.set_shader_parameter("flame_speed", 2.8 + absf(bx_o) * 0.4)
				bsm.set_shader_parameter("phase_seed", float(f_idx) * 4.13)
				bsm.set_shader_parameter("intensity", 1.28)
				bsm.set_shader_parameter("smoke_mix", 0.45)
				bsm.set_shader_parameter("billboard_y", 1.0)
				bsm.set_shader_parameter("jet_mode", 0.0)
				bsm.set_shader_parameter("blue_core", 0.45)
				var bqm := QuadMesh.new()
				bqm.size = Vector2(1.38, 1.15)
				bqm.material = bsm
				var bq := MeshInstance3D.new()
				bq.mesh = bqm
				bq.position = Vector3(bx_o, -0.44, fz_o)
				bq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				fx_root.add_child(bq)
				f_idx += 1
	elif t_type == "electric":
		# Twin high-voltage Tesla coil pylons + animated glowing plasma arcs!
		for ez_s: float in [-zone_he.z * 0.82, zone_he.z * 0.82]:
			_add_box(frame_root, Vector3(0.0, 0.05, ez_s), Vector3(0.22, 2.25, 0.22), mats["metal"], Vector3.ZERO, false)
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
			var acm := CylinderMesh.new(); acm.top_radius = 0.018; acm.bottom_radius = 0.018; acm.height = zone_he.z * 1.64; acm.radial_segments = 8
			acm.material = e_mat; arc.mesh = acm
			arc.position = Vector3(0.0, ey, 0.0); arc.rotation.x = PI * 0.5
			arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fx_root.add_child(arc)
			var halo := MeshInstance3D.new()
			var hcm := CylinderMesh.new(); hcm.top_radius = 0.055; hcm.bottom_radius = 0.055; hcm.height = zone_he.z * 1.64; hcm.radial_segments = 8
			hcm.material = e_halo; halo.mesh = hcm
			halo.position = Vector3(0.0, ey, 0.0); halo.rotation.x = PI * 0.5
			halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fx_root.add_child(halo)
	else:
		# Overhead steel rotor mount + ALWAYS-VISIBLE PBR steel circular sawblade seated cleanly ABOVE snow (spins violently when active!)
		_add_box(frame_root, Vector3(0.0, 1.85, 0.0), Vector3(0.32, 2.2, 0.32), mats["metal"], Vector3.ZERO, false)
		var blade_piv := Node3D.new()
		blade_piv.position = Vector3(0.0, 0.18, 0.0)
		frame_root.add_child(blade_piv)
		tr.trap_blade_node = blade_piv
		var disc := MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = 1.48; cm.bottom_radius = 1.48; cm.height = 0.045; cm.radial_segments = 28
		cm.material = mats["metal"]; disc.mesh = cm; disc.rotation.x = PI * 0.5
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		blade_piv.add_child(disc)
		var hub_mat := StandardMaterial3D.new()
		hub_mat.albedo_color = Color(0.45, 0.12, 0.08); hub_mat.metallic = 0.72; hub_mat.roughness = 0.38
		var hub := MeshInstance3D.new()
		var hm := CylinderMesh.new(); hm.top_radius = 0.34; hm.bottom_radius = 0.34; hm.height = 0.12; hm.radial_segments = 16
		hm.material = hub_mat; hub.mesh = hm; hub.rotation.x = PI * 0.5
		hub.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		blade_piv.add_child(hub)
		for ti in range(12):
			var ang := float(ti) * TAU / 12.0
			_add_box(blade_piv, Vector3(cos(ang) * 1.49, sin(ang) * 1.49, 0.0), Vector3(0.20, 0.12, 0.055), mats["metal"], Vector3(0.0, 0.0, ang + 0.35), false)
		# Active spinning spark glow ring under fx_root
		var sp_mat := StandardMaterial3D.new()
		sp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sp_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		sp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sp_mat.albedo_color = Color(1.0, 0.76, 0.28, 0.65)
		var sp_ring := MeshInstance3D.new()
		var sr := CylinderMesh.new(); sr.top_radius = 1.56; sr.bottom_radius = 1.56; sr.height = 0.08; sr.radial_segments = 24
		sr.material = sp_mat; sp_ring.mesh = sr; sp_ring.rotation.x = PI * 0.5; sp_ring.position.y = 0.18
		sp_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fx_root.add_child(sp_ring)

	if not OS.has_feature("web"):
		var tl := OmniLight3D.new()
		tl.light_color = Color(1.0, 0.42, 0.08) if t_type == "flame" else (Color(0.24, 0.82, 1.0) if t_type == "electric" else Color(1.0, 0.82, 0.42))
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
		var m_pk: PackedScene = load(m_glb)
		if m_pk:
			var m_inst := m_pk.instantiate() as Node3D
			m_inst.scale = Vector3.ONE * (1.25 if m_id == "fire_axe" else 1.30)
			for mn in m_inst.find_children("*", "MeshInstance3D", true, false):
				var mi := mn as MeshInstance3D
				mi.layers = 1
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			vis.add_child(m_inst)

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


func _build_snow_particles() -> void:
	snow_particles = GPUParticles3D.new()
	snow_particles.name = "NightSnowfall"
	var is_web := OS.has_feature("web")
	snow_particles.amount = 180 if is_web else 450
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
	_add_box_occluder(occ_root, Vector3(-10.15, 3.5, 0.0), Vector3(0.16, 6.8, 16.0))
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
	# Timber cabin solid back & side walls (world z = -56)
	_add_box_occluder(occ_root, Vector3(0.0, 2.2, -59.05), Vector3(7.0, 4.1, 0.14))
	_add_box_occluder(occ_root, Vector3(-3.65, 2.2, -56.0), Vector3(0.14, 4.1, 5.8))
	_add_box_occluder(occ_root, Vector3(3.65, 2.2, -56.0), Vector3(0.14, 4.1, 5.8))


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
		gi.name = "VoxelGI_" + sp["key"]
		gi.position = sp["pos"]
		gi.size = sp["size"]
		gi.subdiv = sp["subdiv"]
		gi.set_meta("gi_key", sp["key"])
		add_child(gi)
		var res_p := "res://assets/baked/gi_%s.res" % sp["key"]
		var usr_p := "user://gi_%s.res" % sp["key"]
		if ResourceLoader.exists(res_p):
			gi.data = load(res_p) as VoxelGIData
		elif ResourceLoader.exists(usr_p):
			gi.data = load(usr_p) as VoxelGIData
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
	return glbs.has(key) and glbs[key] != null


func _add_blocker(parent: Node3D, pos: Vector3, size: Vector3, rot := Vector3.ZERO, surf := "wood") -> StaticBody3D:
	# Invisible static collider (no mesh): used where a prop's silhouette should stop players, zombies and navigation
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.set_meta(&"surface", surf)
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
	nm.filter_baking_aabb = AABB(Vector3(-46.0, -3.0, -120.0), Vector3(92.0, 12.0, 132.0))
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
		_trim(g, Vector3(-9.962, 0.08, 0.0), Vector3(0.026, 0.16, 15.9), wood)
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
			[Vector3(-29.5, 0.0, -40.61), Vector3(21.8, 0.0, 0.02)],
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


func _sag_cable(parent: Node3D, a: Vector3, b: Vector3, sag: float, r := 0.009) -> void:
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
		# Furnace mouths breathe: light flicker + a warm glow pooled on the floor in front of each firebox
		if not _furnace_lights.is_empty():
			var fl := DestructibleProp.Flicker.new()
			fl.amount = 0.32
			fl.speed = 7.0
			for l in _furnace_lights:
				fl.lights.append(l)
			boiler_group.add_child(fl)
		var puff: Texture2D = load("res://assets/textures/smoke_puff.png") if ResourceLoader.exists("res://assets/textures/smoke_puff.png") else null
		if puff:
			var glow := StandardMaterial3D.new()
			glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glow.albedo_texture = puff
			glow.albedo_color = Color(1.0, 0.40, 0.12, 0.42)
			for bz: float in [-2.8, 5.8]:
				_floor_quad(boiler_group, Vector3(21.25, 0.009, bz), Vector2(1.5, 1.15), 0.0, glow, 32.0)
			for spot in [Vector3(23.6, 3.2, -2.45), Vector3(23.6, 3.2, 6.15), Vector3(22.6, 0.05, 1.5)]:
				_spawn_steam(boiler_group, spot, puff)


func _spawn_steam(parent: Node3D, pos: Vector3, puff: Texture2D) -> void:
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
