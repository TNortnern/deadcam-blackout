extends RefCounted
class_name TextureDedup
## Exact-MD5 canonical texture deduplication (ZERO visual change).
## Keys/values are relative to assets/ so tools/list_unused_assets.gd never pins unused files.

const ASSETS_PREFIX := "res://" + "assets/"
const REMAP := {
	"models/arched_window_dark_walnut_albedo.jpg": "textures/dark_walnut_albedo.jpg",
	"models/cabin_facade_corrugated_roof_albedo.jpg": "textures/corrugated_roof_albedo.jpg",
	"models/cabin_facade_corrugated_roof_normal.jpg": "textures/corrugated_roof_normal.jpg",
	"models/cabin_facade_snow_pure_normal.jpg": "textures/snow_pure_normal.jpg",
	"models/cabin_facade_timber_weathered_normal.jpg": "textures/timber_weathered_normal.jpg",
	"models/diesel_generator_aaa_metal_tactical_albedo.jpg": "textures/metal_tactical_albedo.jpg",
	"models/diesel_generator_aaa_metal_tactical_normal.jpg": "textures/metal_tactical_normal.jpg",
	"models/evidence_chest_aaa_metal_tactical_albedo.jpg": "textures/metal_tactical_albedo.jpg",
	"models/evidence_chest_aaa_metal_tactical_normal.jpg": "textures/metal_tactical_normal.jpg",
	"models/evidence_chest_aaa_wood_carved_albedo.jpg": "textures/wood_carved_albedo.jpg",
	"models/evidence_chest_aaa_wood_carved_normal.jpg": "textures/wood_carved_normal.jpg",
	"models/grand_staircase_aaa_concrete_rubble_albedo.jpg": "textures/concrete_rubble_albedo.jpg",
	"models/grand_staircase_aaa_concrete_rubble_normal.jpg": "textures/concrete_rubble_normal.jpg",
	"models/grand_staircase_aaa_timber_weathered_albedo.jpg": "textures/timber_weathered_albedo.jpg",
	"models/grand_staircase_aaa_timber_weathered_normal.jpg": "textures/timber_weathered_normal.jpg",
	"models/grand_staircase_aaa_wood_carved_albedo.jpg": "textures/wood_carved_albedo.jpg",
	"models/grand_staircase_aaa_wood_carved_normal.jpg": "textures/wood_carved_normal.jpg",
	"models/prop_campaign_shroud_floor_campaign_shroud_w2_linen_albedo.jpg": "models/prop_campaign_shroud_seated_campaign_shroud_w2_linen_albedo.jpg",
	"models/prop_campaign_shroud_floor_campaign_shroud_w2_linen_normal.jpg": "models/prop_campaign_shroud_seated_campaign_shroud_w2_linen_normal.jpg",
	"models/prop_campaign_shroud_floor_campaign_shroud_w2_linen_orm.jpg": "models/prop_campaign_shroud_seated_campaign_shroud_w2_linen_orm.jpg",
	"models/prop_campaign_shroud_heap_campaign_shroud_w2_linen_albedo.jpg": "models/prop_campaign_shroud_seated_campaign_shroud_w2_linen_albedo.jpg",
	"models/prop_campaign_shroud_heap_campaign_shroud_w2_linen_normal.jpg": "models/prop_campaign_shroud_seated_campaign_shroud_w2_linen_normal.jpg",
	"models/prop_campaign_shroud_heap_campaign_shroud_w2_linen_orm.jpg": "models/prop_campaign_shroud_seated_campaign_shroud_w2_linen_orm.jpg",
	"models/reception_desk_aaa_quarter_oak.jpg": "models/oak_dado_quarter_oak.jpg",
	"models/reception_desk_aaa_smoked_oak.jpg": "models/oak_dado_smoked_oak.jpg",
	"models/reception_desk_aaa_timber_weathered_albedo.jpg": "textures/timber_weathered_albedo.jpg",
	"models/reception_desk_aaa_timber_weathered_normal.jpg": "textures/timber_weathered_normal.jpg",
	"models/reception_desk_aaa_waxed_lip.jpg": "models/oak_dado_waxed_lip.jpg",
	"models/reception_desk_aaa_wood_carved_albedo.jpg": "textures/wood_carved_albedo.jpg",
	"models/reception_desk_aaa_wood_carved_normal.jpg": "textures/wood_carved_normal.jpg",
	"models/sawmill_log_stack_bark_pine_albedo.jpg": "textures/bark_pine_albedo.jpg",
	"models/sawmill_log_stack_bark_pine_normal.jpg": "textures/bark_pine_normal.jpg",
	"models/sawmill_shed_aaa_metal_tactical_albedo.jpg": "textures/metal_tactical_albedo.jpg",
	"models/sawmill_shed_aaa_metal_tactical_normal.jpg": "textures/metal_tactical_normal.jpg",
	"models/sawmill_shed_aaa_timber_weathered_albedo.jpg": "textures/timber_weathered_albedo.jpg",
	"models/sawmill_shed_aaa_timber_weathered_normal.jpg": "textures/timber_weathered_normal.jpg",
	"models/stair_baluster_aaa_dark_walnut_albedo.jpg": "textures/dark_walnut_albedo.jpg",
	"models/stair_baluster_aaa_wood_carved_normal.jpg": "models/arched_window_wood_carved_normal.jpg",
	"models/tunnel_rubble_hero_brick_vault_albedo.jpg": "textures/brick_vault_albedo.jpg",
	"models/tunnel_rubble_hero_brick_vault_normal.jpg": "textures/brick_vault_normal.jpg",
	"models/tunnel_rubble_hero_timber_weathered_albedo.jpg": "textures/timber_weathered_albedo.jpg",
	"models/tunnel_rubble_hero_timber_weathered_normal.jpg": "textures/timber_weathered_normal.jpg",
	"models/upgrade_bench_aaa_metal_tactical_albedo.jpg": "textures/metal_tactical_albedo.jpg",
	"models/upgrade_bench_aaa_metal_tactical_normal.jpg": "textures/metal_tactical_normal.jpg",
	"models/upgrade_bench_aaa_timber_weathered_albedo.jpg": "textures/timber_weathered_albedo.jpg",
	"models/upgrade_bench_aaa_timber_weathered_normal.jpg": "textures/timber_weathered_normal.jpg",
	"models/upper_spindle_dark_walnut_albedo.jpg": "textures/dark_walnut_albedo.jpg",
	"models/upper_spindle_wood_carved_normal.jpg": "models/arched_window_wood_carved_normal.jpg",
	"models/victorian_newel_wood_carved_normal.jpg": "models/arched_window_wood_carved_normal.jpg",
	"models/watchtower_aaa_metal_tactical_albedo.jpg": "textures/metal_tactical_albedo.jpg",
	"models/watchtower_aaa_metal_tactical_normal.jpg": "textures/metal_tactical_normal.jpg",
	"models/watchtower_aaa_timber_weathered_albedo.jpg": "textures/timber_weathered_albedo.jpg",
	"models/watchtower_aaa_timber_weathered_normal.jpg": "textures/timber_weathered_normal.jpg",
	"models/weapon_ak74_metal_tactical_albedo.jpg": "textures/metal_tactical_albedo.jpg",
	"models/weapon_ak74_metal_tactical_normal.jpg": "textures/metal_tactical_normal.jpg",
	"models/weapon_ak74_wood_carved_albedo.jpg": "textures/wood_carved_albedo.jpg",
	"models/weapon_ak74_wood_carved_normal.jpg": "textures/wood_carved_normal.jpg",
	"models/weapon_benelli_metal_tactical_albedo.jpg": "textures/metal_tactical_albedo.jpg",
	"models/weapon_benelli_metal_tactical_normal.jpg": "textures/metal_tactical_normal.jpg",
	"models/weapon_bow_metal_tactical_albedo.jpg": "textures/metal_tactical_albedo.jpg",
	"models/weapon_bow_metal_tactical_normal.jpg": "textures/metal_tactical_normal.jpg",
	"models/weapon_bow_wood_carved_albedo.jpg": "textures/wood_carved_albedo.jpg",
	"models/weapon_bow_wood_carved_normal.jpg": "textures/wood_carved_normal.jpg",
	"models/weapon_m249_metal_tactical_albedo.jpg": "textures/metal_tactical_albedo.jpg",
	"models/weapon_m249_metal_tactical_normal.jpg": "textures/metal_tactical_normal.jpg",
	"models/weapon_magnum_metal_tactical_albedo.jpg": "textures/metal_tactical_albedo.jpg",
	"models/weapon_magnum_metal_tactical_normal.jpg": "textures/metal_tactical_normal.jpg",
	"models/weapon_magnum_wood_carved_albedo.jpg": "textures/wood_carved_albedo.jpg",
	"models/weapon_magnum_wood_carved_normal.jpg": "textures/wood_carved_normal.jpg",
	"models/weapon_shotgun_dark_0.jpg": "models/weapon_rifle_dark_0.jpg",
	"models/weapon_shotgun_dark_1.jpg": "models/weapon_rifle_dark_1.jpg",
	"models/weapon_shotgun_dark_2.jpg": "models/weapon_rifle_dark_2.jpg",
	"models/weapon_springfield_metal_tactical_albedo.jpg": "textures/metal_tactical_albedo.jpg",
	"models/weapon_springfield_metal_tactical_normal.jpg": "textures/metal_tactical_normal.jpg",
	"models/weapon_springfield_wood_carved_albedo.jpg": "textures/wood_carved_albedo.jpg",
	"models/weapon_springfield_wood_carved_normal.jpg": "textures/wood_carved_normal.jpg",
	"models/zombie_head_gasmask_zombie_camo_normal.jpg": "textures/zombie_camo_normal.jpg",
	"models/zombie_head_gasmask_zombie_goggles_albedo.jpg": "textures/zombie_goggles_albedo.jpg",
	"models/zombie_head_gasmask_zombie_helmet_albedo.jpg": "textures/zombie_helmet_albedo.jpg",
	"models/zombie_head_gasmask_zombie_lps_normal.jpg": "textures/zombie_lps_normal.jpg",
	"models/zombie_runner_zh_tactical_suit.jpg": "textures/zh_tactical_suit.jpg",
	"models/zombie_runner_zh_tactical_suit_normal.jpg": "textures/zh_tactical_suit_normal.jpg",
	"models/zombie_soldier_zombie_camo_albedo.jpg": "textures/zombie_camo_albedo.jpg",
	"models/zombie_soldier_zombie_camo_normal.jpg": "textures/zombie_camo_normal.jpg",
	"models/zombie_tactical_zh_rotting_head_v9.jpg": "textures/zh_rotting_head_v9.jpg",
	"models/zombie_tactical_zh_rotting_head_v9_normal.jpg": "textures/zh_rotting_head_v9_normal.jpg",
	"models/zombie_tactical_zh_tactical_suit.jpg": "textures/zh_tactical_suit.jpg",
	"models/zombie_tactical_zh_tactical_suit_normal.jpg": "textures/zh_tactical_suit_normal.jpg",
	"models/zombie_tactical_zh_tactical_suit_v10_normal.jpg": "textures/tactical_cloth_normal.jpg",
	"models/zombie_tactical_zh_tactical_suit_v9.jpg": "textures/zh_tactical_suit_v9.jpg",
	"models/zombie_vest_gear_zombie_camo_normal.jpg": "textures/zombie_camo_normal.jpg",
	"models/zombie_vest_gear_zombie_goggles_albedo.jpg": "textures/zombie_goggles_albedo.jpg",
	"models/zombie_vest_gear_zombie_helmet_albedo.jpg": "textures/zombie_helmet_albedo.jpg",
	"textures/plaster_peeling_ao.jpg": "textures/plaster_smooth_ao.jpg",
	"textures/plaster_peeling_disp.jpg": "textures/plaster_smooth_disp.jpg",
	"textures/plaster_peeling_normal.jpg": "textures/plaster_smooth_normal.jpg",
	"textures/plaster_peeling_rough.jpg": "textures/plaster_smooth_rough.jpg",
}

static var _canon_cache: Dictionary = {}
static var _visited_mats: Dictionary = {}
static var _pending_loads: Dictionary = {}


static func prefetch(path: String, type_hint := "") -> void:
	if OS.has_feature("web") or path == "" or _pending_loads.has(path):
		return
	if ResourceLoader.has_cached(path):
		return
	if ResourceLoader.exists(path):
		if ResourceLoader.load_threaded_request(path, type_hint) == OK:
			_pending_loads[path] = true


static func claim(path: String) -> Resource:
	if path == "":
		return null
	if _pending_loads.has(path):
		_pending_loads.erase(path)
		return ResourceLoader.load_threaded_get(path)
	return load(path)


static func drain_prefetches() -> void:
	if _pending_loads.is_empty():
		return
	var keys := _pending_loads.keys()
	_pending_loads.clear()
	for p: String in keys:
		var st := ResourceLoader.load_threaded_get_status(p)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS or st == ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_get(p)


static func release() -> void:
	drain_prefetches()
	_canon_cache.clear()
	_visited_mats.clear()


static func canonical_path(path: String) -> String:
	if not path.begins_with(ASSETS_PREFIX):
		return path
	var rel := path.substr(ASSETS_PREFIX.length())
	if not REMAP.has(rel):
		return path
	return ASSETS_PREFIX + str(REMAP[rel])


static func canonical(tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	var rp := tex.resource_path
	if not rp.begins_with(ASSETS_PREFIX):
		return tex
	var rel := rp.substr(ASSETS_PREFIX.length())
	if not REMAP.has(rel):
		return tex
	var target: String = ASSETS_PREFIX + str(REMAP[rel])
	if not _canon_cache.has(target):
		if ResourceLoader.exists(target):
			_canon_cache[target] = load(target) as Texture2D
		else:
			return tex
	return _canon_cache[target] as Texture2D


static func dedup_material(mat: Material) -> void:
	if mat == null:
		return
	var mid := mat.get_instance_id()
	if _visited_mats.has(mid):
		return
	_visited_mats[mid] = true
	if mat is BaseMaterial3D:
		var bm := mat as BaseMaterial3D
		if bm.albedo_texture != null:
			var c := canonical(bm.albedo_texture)
			if c != bm.albedo_texture:
				bm.albedo_texture = c
		if bm.normal_texture != null:
			var cn := canonical(bm.normal_texture)
			if cn != bm.normal_texture:
				bm.normal_texture = cn
		if bm.roughness_texture != null:
			var cr := canonical(bm.roughness_texture)
			if cr != bm.roughness_texture:
				bm.roughness_texture = cr
		if bm.metallic_texture != null:
			var cm := canonical(bm.metallic_texture)
			if cm != bm.metallic_texture:
				bm.metallic_texture = cm
		if bm.ao_texture != null:
			var ca := canonical(bm.ao_texture)
			if ca != bm.ao_texture:
				bm.ao_texture = ca
		if bm.emission_texture != null:
			var ce := canonical(bm.emission_texture)
			if ce != bm.emission_texture:
				bm.emission_texture = ce
		if bm.heightmap_texture != null:
			var ch := canonical(bm.heightmap_texture)
			if ch != bm.heightmap_texture:
				bm.heightmap_texture = ch
	elif mat is ShaderMaterial:
		var sm := mat as ShaderMaterial
		for pname: String in ["albedo_tex", "normal_tex", "rough_tex", "ao_tex", "disp_tex", "detail_albedo", "detail_normal"]:
			var v: Variant = sm.get_shader_parameter(pname)
			if v is Texture2D:
				var ct := canonical(v as Texture2D)
				if ct != v:
					sm.set_shader_parameter(pname, ct)


static func dedup_subtree(root: Node) -> void:
	if root == null:
		return
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.material_override != null:
				dedup_material(mi.material_override)
			if mi.mesh != null:
				for s in mi.mesh.get_surface_count():
					dedup_material(mi.mesh.surface_get_material(s))
					var ov := mi.get_surface_override_material(s)
					if ov != null:
						dedup_material(ov)
		for ch in n.get_children():
			stack.append(ch)
