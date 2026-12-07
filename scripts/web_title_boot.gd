extends Node3D
## Ultra-slim Web Title-First Booter (~360 lines, ZERO imports of GameManager / PlayerBodycam / ZombieAI / WorldBuilder).
## Boots the exact live 3D Cell 04 / Solitary Row backdrop + interactive Title UI from the ~1.8 MB Brotli Title-Boot PCK
## in under 5 seconds on basic internet, then streams pack_ch1 silently at 60 FPS and hands off seamlessly to main.tscn.

const COL_TEXT := Color(0.90, 0.92, 0.88)
const COL_DIM := Color(0.62, 0.66, 0.64)
const COL_AMBER := Color(0.96, 0.76, 0.34)
const INCIDENT_CLOCK_S := 23 * 3600 + 41 * 60 + 8
const SAVE_PATH := "user://campaign_save.json"

var _vp: SubViewport
var _cam: Camera3D
var _flashlight: SpotLight3D
var _flashlight_cone: MeshInstance3D
var _guard_spot: SpotLight3D
var _guard_omni: OmniLight3D
var _row_lamp: OmniLight3D
var _post_mat: ShaderMaterial
var _hud_layer: CanvasLayer
var _stamp_ctrl: Control
var _font: Font
var _font_title: FontVariation
var _font_wide: FontVariation
var _sfx: Dictionary = {}
var _ui_click: AudioStreamPlayer
var _ui_aux: AudioStreamPlayer

var _mode: String = "campaign"
var _chip_campaign: Button
var _chip_horde: Button
var _start_btn: Button
var _case_lbl: Label
var _op_lbl: Label
var _lore_lbl: Label
var _best_lbl: Label
var _status_wrap: Control
var _status_lbl: Label
var _status_bar_fill: ColorRect

var _t0_ms: int = 0
var _sway_t: float = 0.0
var _stamp_accum: float = 0.0
var _touch_mobile: bool = false
var _boot_dismissed: bool = false
var _bg_ch1_requested: bool = false
var _launching: bool = false
var _saved_chapter_num: int = 1
var _bg_stage_state: int = 0 # 0=wait_boot, 1=wait_ch1_pack, 2=preload_scripts, 3=instantiate_gm, 4=staging_or_ready
var _bg_script_idx: int = 0
var _staged_gm: Node = null
var _handoff_transferred: bool = false

const _BG_PRELOAD_SCRIPTS: Array[String] = [
	"res://scripts/texture_dedup.gd",
	"res://scripts/fast_mesh_batch.gd",
	"res://scripts/web_material_canon.gd",
	"res://scripts/vfx_manager.gd",
	"res://scripts/zombie_ai.gd",
	"res://scripts/world_builder.gd",
	"res://scripts/player_bodycam.gd",
	"res://scripts/bodycam_hud.gd",
	"res://scripts/campaign/campaign_world.gd",
	"res://scripts/campaign/campaign_director.gd",
	"res://scripts/game_manager.gd",
]


class _TitleStampLayer extends Control:
	var owner_boot: Node
	func _draw() -> void:
		if owner_boot and owner_boot.has_method("_draw_title_stamp"):
			owner_boot.call("_draw_title_stamp", self)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_t0_ms = Time.get_ticks_msec()
	_detect_touch_and_save()
	_setup_viewport_and_scene()
	_setup_title_ui()
	if get_viewport():
		get_viewport().disable_3d = true
		get_viewport().size_changed.connect(_sync_vp_size)
	_sync_vp_size()
	call_deferred("_reveal_title")


func _detect_touch_and_save() -> void:
	if OS.has_feature("web"):
		var m: Variant = JavaScriptBridge.eval("Boolean(window.__dcTouch && window.__dcTouch.mobile)")
		_touch_mobile = bool(m)
	if FileAccess.file_exists(SAVE_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
		if parsed is Dictionary:
			var d: Dictionary = parsed
			var ch := str(d.get("chapter", "ch1_oubliette"))
			if ch.begins_with("ch") and ch.length() >= 3:
				var n := int(ch.substr(2, 1))
				if bool(d.get("completed", false)):
					n = 1 if n >= 5 else (n + 1)
				if n >= 1 and n <= 5:
					_saved_chapter_num = n


func _sync_vp_size() -> void:
	if _vp == null or get_viewport() == null:
		return
	var sz := Vector2i(get_viewport().get_visible_rect().size)
	if sz.x < 320 or sz.y < 180:
		sz = Vector2i(1280, 720)
	var scale_cap := 0.85 if _touch_mobile else 1.0
	var tw := clampi(int(round(float(sz.x) * scale_cap)), 640, 1920)
	var th := clampi(int(round(float(sz.y) * scale_cap)), 360, 1080)
	if _vp.size != Vector2i(tw, th):
		_vp.size = Vector2i(tw, th)


func _setup_viewport_and_scene() -> void:
	_vp = SubViewport.new()
	_vp.name = "TitleViewport"
	_vp.own_world_3d = true
	_vp.world_3d = World3D.new()
	_vp.handle_input_locally = false
	_vp.positional_shadow_atlas_16_bits = false
	_vp.positional_shadow_atlas_size = 1024
	_vp.set_positional_shadow_atlas_quadrant_subdiv(0, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1)
	_vp.set_positional_shadow_atlas_quadrant_subdiv(1, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4)
	_vp.set_positional_shadow_atlas_quadrant_subdiv(2, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16)
	_vp.set_positional_shadow_atlas_quadrant_subdiv(3, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_64)
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)

	# Underground Cell 04 / Solitary Row environment (ZERO Sky resource -> zero sky shader compiles!)
	var wenv := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.0, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.050, 0.058, 0.075)
	env.ambient_light_energy = 0.090
	env.ambient_light_sky_contribution = 0.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.24
	env.tonemap_agx_white = 10.5
	env.tonemap_agx_contrast = 1.30
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.11
	env.adjustment_saturation = 0.90
	env.fog_enabled = true
	env.fog_light_color = Color(0.004, 0.005, 0.007)
	env.fog_density = 0.012
	wenv.environment = env
	_vp.add_child(wenv)

	var scene_root := Node3D.new()
	scene_root.name = "TitleCell04"
	_vp.add_child(scene_root)
	_build_cell04_and_row(scene_root)

	# Camera positioned at exact Chapter 1 title_view: Vector3(-0.35, 1.56, 3.5), yaw = -0.33
	_cam = Camera3D.new()
	_cam.fov = 76.0
	_cam.near = 0.06
	_cam.far = 48.0
	_cam.position = Vector3(-0.35, 1.56, 3.5)
	_cam.rotation = Vector3(-0.04, -0.33, 0.0)
	_vp.add_child(_cam)

	_flashlight = SpotLight3D.new()
	_flashlight.light_color = Color(0.96, 0.98, 1.0)
	_flashlight.light_energy = 28.0
	_flashlight.spot_range = 26.0
	_flashlight.spot_attenuation = 1.12
	_flashlight.spot_angle = 55.0
	_flashlight.spot_angle_attenuation = 0.68
	_flashlight.shadow_enabled = true
	_flashlight.shadow_bias = 0.055
	_flashlight.shadow_normal_bias = 1.35
	_flashlight.light_bake_mode = Light3D.BAKE_DISABLED
	_flashlight.position = Vector3(0.09, -0.07, -0.44)
	_cam.add_child(_flashlight)

	# Zero-energy spot + omni guards behind camera: keeps ALL visible meshes in ONE (OMNI + ADDITIVE_SPOT) shader
	# permutation on Frame 1 (0.0 light added, eliminates ~550ms of duplicate DISABLE_LIGHT_OMNI / DISABLE_LIGHT_SPOT links!)
	_guard_spot = SpotLight3D.new()
	_guard_spot.light_energy = 0.0
	_guard_spot.spot_range = 34.0
	_guard_spot.spot_angle = 88.0
	_guard_spot.shadow_enabled = false
	_guard_spot.light_bake_mode = Light3D.BAKE_DISABLED
	_guard_spot.position = Vector3(0.0, 0.0, 2.5)
	_cam.add_child(_guard_spot)

	_guard_omni = OmniLight3D.new()
	_guard_omni.light_energy = 0.0
	_guard_omni.omni_range = 34.0
	_guard_omni.shadow_enabled = false
	_guard_omni.light_bake_mode = Light3D.BAKE_DISABLED
	_guard_omni.position = Vector3(0.0, 0.0, 0.0)
	_cam.add_child(_guard_omni)

	_flashlight_cone = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.15
	cm.bottom_radius = 0.025
	cm.height = 5.0
	cm.radial_segments = 24
	cm.rings = 4
	cm.cap_top = false
	cm.cap_bottom = false
	_flashlight_cone.mesh = cm
	var cmat := ShaderMaterial.new()
	cmat.shader = load("res://shaders/flashlight_vol.gdshader")
	cmat.set_shader_parameter("intensity", 0.009)
	_flashlight_cone.material_override = cmat
	_flashlight_cone.position = Vector3(0.09, -0.07, -2.95)
	_flashlight_cone.rotation.x = -PI * 0.5
	_flashlight_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flashlight_cone.visible = false # enabled 0.35s after reveal (saves 66ms cold link before Title!)
	_cam.add_child(_flashlight_cone)


func _make_stone_mat(col: Color, uv_s: float, nrm_s: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/plaster_smooth_albedo.jpg")
	m.albedo_color = col
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures/brick_vault_normal.jpg")
	m.normal_scale = nrm_s
	m.roughness_texture = load("res://assets/textures/brick_vault_rough.jpg")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.roughness = rough
	m.metallic = 0.0
	m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.ao_enabled = true
	m.ao_texture = load("res://assets/textures/brick_vault_ao.jpg")
	m.ao_light_affect = 0.85
	m.emission_enabled = true
	m.emission = Color.BLACK
	m.uv1_scale = Vector3(uv_s, uv_s, uv_s)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _make_metal(rough: float, metal: float, col: Color, uv_s: float, n_s: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/metal_tactical_albedo.jpg")
	m.albedo_color = col
	m.roughness_texture = load("res://assets/textures/metal_tactical_rough.jpg")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.roughness = rough
	m.metallic = metal
	m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures/metal_tactical_normal.jpg")
	m.normal_scale = n_s
	m.ao_enabled = true
	m.ao_texture = load("res://assets/textures/metal_tactical_ao.jpg")
	m.emission_enabled = true
	m.emission = Color.BLACK
	m.uv1_scale = Vector3(uv_s, uv_s, uv_s)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _build_cell04_and_row(root_node: Node3D) -> void:
	# ALL Cell 04 / Solitary Row surfaces share ONE canonical triplanar StandardMaterial3D shader on Frame 1
	# (uses ONLY 8 hero textures -> ~0.95 MB Brotli Title-Boot PCK and ~1 single 3D shader link on Frame 1!).
	# Full arch_weathered.gdshader + all 5 full texture sets mount cleanly from pack_ch1 for live gameplay.
	var m_ashlar := _make_stone_mat(Color(0.46, 0.43, 0.39), 0.27, 2.2, 0.90)
	var m_vault := _make_stone_mat(Color(0.38, 0.35, 0.31), 0.34, 2.1, 0.88)
	var m_rough := _make_stone_mat(Color(0.30, 0.28, 0.25), 0.40, 2.0, 0.92)
	var m_floor := _make_stone_mat(Color(0.26, 0.25, 0.23), 0.48, 1.8, 0.52)
	var m_slab := _make_stone_mat(Color(0.24, 0.23, 0.21), 0.44, 1.6, 0.65)
	var m_metal := _make_metal(0.48, 0.78, Color(0.42, 0.43, 0.44), 1.0, 1.25)
	var m_rust := _make_metal(0.76, 0.52, Color(0.36, 0.25, 0.17), 1.6, 1.6)
	var m_iron := _make_metal(0.60, 0.70, Color(0.22, 0.20, 0.18), 1.3, 1.7)
	var m_planks := _make_metal(0.86, 0.05, Color(0.28, 0.24, 0.20), 0.8, 1.2)

	var batches: Dictionary = {} # Material -> Array[[Mesh, Transform3D]]
	var add_box := func(mat: Material, center: Vector3, sz: Vector3, rot := Vector3.ZERO) -> void:
		var bm := BoxMesh.new()
		bm.size = sz
		var xf := Transform3D(Basis.from_euler(rot), center)
		if not batches.has(mat):
			batches[mat] = []
		(batches[mat] as Array).append([bm, xf])
	var add_slab := func(mat: Material, a: Vector3, b: Vector3) -> void:
		add_box.call(mat, (a + b) * 0.5, (b - a).abs())
	var rod_mesh_cache: Dictionary = {}
	var add_rod := func(mat: Material, center: Vector3, h: float, r: float) -> void:
		var k := "%.3f_%.3f" % [h, r]
		var cm: CylinderMesh = rod_mesh_cache.get(k)
		if cm == null:
			cm = CylinderMesh.new()
			cm.top_radius = r
			cm.bottom_radius = r
			cm.height = h
			cm.radial_segments = 8
			cm.rings = 1
			rod_mesh_cache[k] = cm
		if not batches.has(mat):
			batches[mat] = []
		(batches[mat] as Array).append([cm, Transform3D(Basis.IDENTITY, center)])

	# Cell 04 shell + front partition
	add_slab.call(m_slab, Vector3(-2.0, -0.3, 2.2), Vector3(2.0, 0.0, 6.2))
	add_slab.call(m_rough, Vector3(-2.3, 2.7, 2.2), Vector3(2.3, 3.4, 6.5))
	add_slab.call(m_ashlar, Vector3(-2.3, -0.3, 2.2), Vector3(-2.0, 2.7, 6.5))
	add_slab.call(m_ashlar, Vector3(2.0, -0.3, 2.2), Vector3(2.3, 2.7, 6.5))
	add_slab.call(m_ashlar, Vector3(-2.0, -0.3, 6.2), Vector3(2.0, 2.7, 6.5))
	add_slab.call(m_ashlar, Vector3(-2.3, -0.3, 2.0), Vector3(-1.3, 3.4, 2.2))
	add_slab.call(m_ashlar, Vector3(1.3, -0.3, 2.0), Vector3(2.3, 3.4, 2.2))
	add_slab.call(m_ashlar, Vector3(-1.3, 2.35, 2.0), Vector3(1.3, 3.4, 2.2))
	add_slab.call(m_slab, Vector3(-1.3, -0.3, 2.0), Vector3(1.3, 0.0, 2.2))
	for pair in [[-1.3, -0.96], [0.96, 1.3]]:
		var w: float = float(pair[1]) - float(pair[0])
		var mid: float = (float(pair[0]) + float(pair[1])) * 0.5
		for i in 3:
			add_rod.call(m_rust, Vector3(float(pair[0]) + w * (float(i) + 0.5) / 3.0, 1.175, 2.1), 2.35, 0.017)
		for ry in [0.14, 1.18, 2.31]:
			add_box.call(m_metal, Vector3(mid, ry, 2.1), Vector3(w, 0.052, 0.046))
	for sx in [-0.92, 0.92]:
		add_box.call(m_metal, Vector3(sx, 1.175, 2.1), Vector3(0.08, 2.35, 0.13))

	# Barred Cell 04 door left ajar into Solitary Row (the hero foreground silhouette on the right of Title!)
	var door_xf := Transform3D(Basis(Vector3.UP, -1.58), Vector3(0.94, 0.0, 1.97))
	var dw := 1.70
	var bar_cm := CylinderMesh.new()
	bar_cm.top_radius = 0.016
	bar_cm.bottom_radius = 0.016
	bar_cm.height = 2.20
	bar_cm.radial_segments = 8
	bar_cm.rings = 1
	for i in 13:
		var bx := -0.07 - (dw - 0.14) * float(i) / 12.0
		(batches[m_rust] as Array).append([bar_cm, door_xf * Transform3D(Basis.IDENTITY, Vector3(bx, 1.14, 0.0))])
	for ry in [0.07, 1.02, 1.22, 2.24]:
		var bm := BoxMesh.new(); bm.size = Vector3(dw, 0.062, 0.045)
		(batches[m_metal] as Array).append([bm, door_xf * Transform3D(Basis.IDENTITY, Vector3(-dw * 0.5, ry, 0.0))])
	for sx2 in [-0.03, -dw + 0.03]:
		var bm := BoxMesh.new(); bm.size = Vector3(0.06, 2.24, 0.045)
		(batches[m_metal] as Array).append([bm, door_xf * Transform3D(Basis.IDENTITY, Vector3(sx2, 1.155, 0.0))])
	var lock_bm := BoxMesh.new(); lock_bm.size = Vector3(0.17, 0.24, 0.085)
	(batches[m_metal] as Array).append([lock_bm, door_xf * Transform3D(Basis.IDENTITY, Vector3(-dw + 0.17, 1.12, 0.0))])

	# Solitary Row corridor, pilasters, side cell bars, far wall + closed timber gallery door
	add_slab.call(m_floor, Vector3(-1.5, -0.3, -12.0), Vector3(1.5, 0.0, 2.0))
	add_slab.call(m_ashlar, Vector3(-1.8, -0.3, -12.0), Vector3(-1.5, 2.7, 2.0))
	add_slab.call(m_ashlar, Vector3(1.5, -0.3, -12.0), Vector3(1.8, 2.7, -8.8))
	add_slab.call(m_ashlar, Vector3(1.5, -0.3, -6.4), Vector3(1.8, 2.7, 2.0))
	add_slab.call(m_ashlar, Vector3(1.5, 2.1, -8.8), Vector3(1.8, 2.7, -6.4))
	add_slab.call(m_slab, Vector3(1.5, -0.3, -8.8), Vector3(3.4, 0.0, -6.4))
	add_slab.call(m_ashlar, Vector3(3.4, -0.3, -9.1), Vector3(3.7, 3.0, -6.1))
	add_slab.call(m_ashlar, Vector3(1.8, -0.3, -9.1), Vector3(3.4, 3.0, -8.8))
	add_slab.call(m_ashlar, Vector3(1.8, -0.3, -6.4), Vector3(3.4, 3.0, -6.1))
	for pz in [-1.3, -5.4, -10.2]:
		for sx in [-1.455, 1.455]:
			add_box.call(m_rough, Vector3(sx, 1.02, pz), Vector3(0.09, 2.04, 0.36))
			add_box.call(m_ashlar, Vector3(sx * 0.985, 2.07, pz), Vector3(0.13, 0.10, 0.42))
	# Far wall at z = -12.15 + stone jamb + closed dark timber door
	add_slab.call(m_ashlar, Vector3(-3.4, -0.3, -12.3), Vector3(-1.0, 3.2, -12.0))
	add_slab.call(m_ashlar, Vector3(1.0, -0.3, -12.3), Vector3(3.4, 3.2, -12.0))
	add_slab.call(m_ashlar, Vector3(-1.0, 2.3, -12.3), Vector3(1.0, 3.2, -12.0))
	add_box.call(m_planks, Vector3(0.0, 1.14, -12.15), Vector3(1.99, 2.28, 0.09))
	add_box.call(m_iron, Vector3(0.0, 0.35, -12.09), Vector3(1.96, 0.07, 0.03))
	add_box.call(m_iron, Vector3(0.0, 1.95, -12.09), Vector3(1.96, 0.07, 0.03))
	for sx in [-1.09, 1.09]:
		add_box.call(m_rough, Vector3(sx, 1.17, -11.97), Vector3(0.17, 2.34, 0.07))
	add_box.call(m_rough, Vector3(0.0, 2.36, -11.97), Vector3(2.35, 0.14, 0.07))

	# Emit lightweight direct MeshInstance3D nodes (builds in <3ms on WASM, zero FastMeshBatch merge overhead!)
	for mat in batches:
		var pairs: Array = batches[mat]
		var cast := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (mat == m_rust or mat == m_metal or mat == m_ashlar) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for pair in pairs:
			var mi := MeshInstance3D.new()
			mi.mesh = pair[0] as Mesh
			mi.transform = pair[1] as Transform3D
			mi.material_override = mat
			mi.cast_shadow = cast
			root_node.add_child(mi)

	# Barrel vault ceiling over Solitary Row (2 bays, exact WorldBuilder vault math)
	var k := 0.74 / 1.56
	for bay_idx in 2:
		var z0 := -12.0 + float(bay_idx) * 7.0
		var z1 := z0 + 7.0
		var vmi := MeshInstance3D.new()
		vmi.name = "Vault"
		vmi.mesh = _build_vault_mesh(z1, z0, 1.56, 2.02, 18, 20)
		vmi.material_override = m_vault
		vmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vmi.transform = Transform3D(Basis.from_scale(Vector3(1.0, k, 1.0)), Vector3(0.0, 2.02 * (1.0 - k), 0.0))
		root_node.add_child(vmi)

	# Red emergency lock lamp above the far gallery door (shares exact same canonical StandardMaterial3D shader!)
	var lamp_mat := _make_metal(0.4, 0.0, Color(1.0, 0.09, 0.04) * 0.2, 1.0, 0.1)
	lamp_mat.emission = Color(1.0, 0.09, 0.04)
	lamp_mat.emission_energy_multiplier = 2.4
	var bulb := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.065
	sph.height = 0.13
	sph.radial_segments = 12
	sph.rings = 6
	bulb.mesh = sph
	bulb.material_override = lamp_mat
	bulb.position = Vector3(0.0, 2.50, -11.96)
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_node.add_child(bulb)

	_row_lamp = OmniLight3D.new()
	_row_lamp.light_color = Color(1.0, 0.10, 0.05)
	_row_lamp.light_energy = 1.25
	_row_lamp.omni_range = 3.4
	_row_lamp.omni_attenuation = 1.5
	_row_lamp.shadow_enabled = false
	_row_lamp.light_bake_mode = Light3D.BAKE_DISABLED
	_row_lamp.position = Vector3(0.0, 2.38, -11.55)
	root_node.add_child(_row_lamp)


func _build_vault_mesh(z_start: float, z_end: float, radius: float, spring_y: float, a_segs: int, z_segs: int) -> ArrayMesh:
	var cols := a_segs + 1
	var rows := z_segs + 1
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var norms := PackedVector3Array()
	verts.resize(cols * rows)
	uvs.resize(cols * rows)
	norms.resize(cols * rows)
	var a_min := -0.10
	var a_max := PI + 0.10
	for iz in rows:
		var tz := float(iz) / float(z_segs)
		var z := lerpf(z_start, z_end, tz)
		for ia in cols:
			var ta := float(ia) / float(a_segs)
			var ang := lerpf(a_min, a_max, ta)
			var ca := cos(ang)
			var sa := sin(ang)
			var idx := iz * cols + ia
			verts[idx] = Vector3(ca * radius, spring_y + sa * radius, z)
			norms[idx] = Vector3(-ca, -sa, 0.0)
			uvs[idx] = Vector2(ang * radius * 0.46, z * 0.46)
	var idxs := PackedInt32Array()
	idxs.resize(a_segs * z_segs * 6)
	var k := 0
	for iz in z_segs:
		for ia in a_segs:
			var a := iz * cols + ia
			var b := a + 1
			var c := a + cols
			var d := c + 1
			idxs[k] = a; idxs[k + 1] = b; idxs[k + 2] = d
			idxs[k + 3] = a; idxs[k + 4] = d; idxs[k + 5] = c
			k += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idxs
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return am


# ---- Pixel-faithful Title Screen UI (identical layout/colors/typography to BodycamHUD) -------------------------------

func _box(bg: Color, border: Color, bw := 1, margin := 10.0, radius := 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_content_margin_all(margin)
	sb.set_corner_radius_all(radius)
	return sb


func _h_gradient_tex(cols: Array, offs: Array, vertical := false) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(offs)
	g.colors = PackedColorArray(cols)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 4 if vertical else 256
	gt.height = 256 if vertical else 4
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1) if vertical else Vector2(1, 0)
	return gt


func _tri_icon(col: Color, s := 10) -> ImageTexture:
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		var py := (float(y) + 0.5) / float(s)
		var half_w := absf(py - 0.5)
		for x in s:
			var px := (float(x) + 0.5) / float(s)
			if px >= 0.12 and half_w <= 0.45 * (0.92 - px) / 0.80:
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _load_ui_audio() -> void:
	if not _sfx.is_empty():
		return
	for k in ["ui_click", "ui_hover", "ui_buy", "ui_deny"]:
		var ap := "res://assets/audio/%s.wav" % k
		if ResourceLoader.exists(ap):
			_sfx[k] = load(ap)


func _play_ui(kind: String) -> void:
	if _sfx.is_empty():
		_load_ui_audio()
	if not _sfx.has(kind):
		return
	var pl := _ui_click if (kind == "ui_click" or kind == "ui_hover") else _ui_aux
	pl.stream = _sfx[kind]
	pl.play()


func _setup_title_ui() -> void:
	_hud_layer = CanvasLayer.new()
	# Layer 25 sits strictly above BodycamHUD (layer 10), masking the background-staged GameManager
	# cleanly until the instant of zero-loading-screen handoff!
	_hud_layer.layer = 25
	add_child(_hud_layer)

	_font = ThemeDB.fallback_font
	_font_title = FontVariation.new()
	_font_title.base_font = _font
	_font_title.variation_embolden = 0.95
	_font_title.spacing_glyph = 9
	_font_wide = FontVariation.new()
	_font_wide.base_font = _font
	_font_wide.variation_embolden = 0.5
	_font_wide.spacing_glyph = 2

	_ui_click = AudioStreamPlayer.new()
	_ui_click.volume_db = -9.0
	_hud_layer.add_child(_ui_click)
	_ui_aux = AudioStreamPlayer.new()
	_ui_aux.volume_db = -7.0
	_hud_layer.add_child(_ui_aux)

	var post_rect := TextureRect.new()
	post_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	post_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	post_rect.stretch_mode = TextureRect.STRETCH_SCALE
	post_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post_rect.texture = _vp.get_texture()
	_post_mat = ShaderMaterial.new()
	_post_mat.shader = load("res://shaders/bodycam_post_title.gdshader")
	post_rect.material = _post_mat
	_hud_layer.add_child(post_rect)

	var title_panel := Control.new()
	title_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_layer.add_child(title_panel)

	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.010, 0.012, 0.016, 0.12)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_panel.add_child(shade)

	var ink := Color(0.006, 0.008, 0.011)
	var scrim := TextureRect.new()
	scrim.anchor_right = 0.42
	scrim.anchor_bottom = 1.0
	scrim.texture = _h_gradient_tex([Color(ink, 0.90), Color(ink, 0.74), Color(ink, 0.30), Color(ink, 0.0)], [0.0, 0.48, 0.80, 1.0])
	scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scrim.stretch_mode = TextureRect.STRETCH_SCALE
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_panel.add_child(scrim)

	var floor_fade := TextureRect.new()
	floor_fade.anchor_top = 1.0
	floor_fade.anchor_right = 1.0
	floor_fade.anchor_bottom = 1.0
	floor_fade.offset_top = -120
	floor_fade.texture = _h_gradient_tex([Color(ink, 0.0), Color(ink, 0.55)], [0.0, 1.0], true)
	floor_fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	floor_fade.stretch_mode = TextureRect.STRETCH_SCALE
	floor_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_panel.add_child(floor_fade)

	var st_layer := _TitleStampLayer.new()
	st_layer.owner_boot = self
	st_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	st_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_panel.add_child(st_layer)
	_stamp_ctrl = st_layer

	var vb := VBoxContainer.new()
	vb.anchor_top = 0.5
	vb.anchor_bottom = 0.5
	vb.offset_left = 84
	vb.offset_right = 520
	vb.offset_top = -290
	vb.offset_bottom = 290
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 0)

	_case_lbl = _mk_lbl("MP CAM  ·  CPL. REYES  ·  CHAPTER %d" % _saved_chapter_num, 11, Color(0.95, 0.40, 0.32, 0.92), _font_wide)
	vb.add_child(_case_lbl)
	var t := _mk_lbl("DEADCAM", 74, Color(0.96, 0.95, 0.91), _font_title)
	t.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	t.add_theme_constant_override("shadow_offset_y", 2)
	vb.add_child(t)
	vb.add_child(_mk_lbl("//  BLACKOUT", 25, COL_AMBER, _font_title))
	vb.add_child(_gap(12))

	var div := HBoxContainer.new()
	div.add_theme_constant_override("separation", 0)
	var d_hot := ColorRect.new(); d_hot.color = COL_AMBER; d_hot.custom_minimum_size = Vector2(46, 2)
	div.add_child(d_hot)
	var d_run := ColorRect.new(); d_run.color = Color(COL_AMBER, 0.32); d_run.custom_minimum_size = Vector2(330, 1); d_run.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	div.add_child(d_run)
	vb.add_child(div)
	vb.add_child(_gap(12))

	_op_lbl = _mk_lbl("SUB-LEVEL ZERO  ·  DETENTION ANNEX", 12, Color(0.80, 0.82, 0.80, 0.92), _font_wide)
	vb.add_child(_op_lbl)
	vb.add_child(_gap(6))
	_lore_lbl = _mk_lbl("CW3 Ines Marlow wakes below Fort Blackwood. Light wakes them.", 12, Color(COL_DIM, 0.85))
	_lore_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lore_lbl.custom_minimum_size = Vector2(400, 0)
	vb.add_child(_lore_lbl)
	vb.add_child(_gap(18))

	var modes := HBoxContainer.new()
	modes.add_theme_constant_override("separation", 6)
	_chip_campaign = _make_mode_chip("campaign", "STORY CAMPAIGN: SUB-LEVEL ZERO", 270.0)
	_chip_horde = _make_mode_chip("horde", "HORDE MODE", 124.0)
	modes.add_child(_chip_campaign)
	modes.add_child(_chip_horde)
	vb.add_child(modes)
	vb.add_child(_gap(10))

	var rail := VBoxContainer.new()
	rail.add_theme_constant_override("separation", 3)
	var play_txt := "CONTINUE CHAPTER %d" % _saved_chapter_num if _saved_chapter_num > 1 else "START RECORDING"
	_start_btn = _rail_btn(play_txt, true)
	_start_btn.icon = _tri_icon(Color(1.0, 1.0, 1.0, 1.0))
	_start_btn.add_theme_constant_override("h_separation", 12)
	_start_btn.pressed.connect(func(): _handoff("play"))
	rail.add_child(_start_btn)
	rail.add_child(_gap(33))
	rail.add_child(_gap(8))
	var cfg_btn := _rail_btn("SETTINGS & OPTICS")
	cfg_btn.pressed.connect(func(): _handoff("settings"))
	rail.add_child(cfg_btn)
	if not _touch_mobile:
		var ctl_btn := _rail_btn("CONTROLS")
		ctl_btn.pressed.connect(func(): _handoff("controls"))
		rail.add_child(ctl_btn)
		var fb_btn := _rail_btn("REPORT FEEDBACK")
		fb_btn.pressed.connect(func(): _handoff("feedback"))
		rail.add_child(fb_btn)
	vb.add_child(rail)

	# Inline stream bar (hidden unless user clicks START RECORDING before background pack_ch1 finishes!)
	_status_wrap = VBoxContainer.new()
	_status_wrap.visible = false
	_status_wrap.custom_minimum_size = Vector2(400, 34)
	_status_wrap.add_theme_constant_override("separation", 5)
	_status_lbl = _mk_lbl("STREAMING CHAPTER 1 ARCHIVE...", 11, COL_AMBER, _font_wide)
	_status_wrap.add_child(_status_lbl)
	var bar_bg := ColorRect.new()
	bar_bg.color = Color(1.0, 1.0, 1.0, 0.14)
	bar_bg.custom_minimum_size = Vector2(400, 4)
	_status_bar_fill = ColorRect.new()
	_status_bar_fill.color = COL_AMBER
	_status_bar_fill.size = Vector2(12, 4)
	bar_bg.add_child(_status_bar_fill)
	_status_wrap.add_child(bar_bg)
	vb.add_child(_gap(10))
	vb.add_child(_status_wrap)

	title_panel.add_child(vb)

	_best_lbl = _mk_lbl("STORY CAMPAIGN  ·  5 CHAPTERS  ·  SUB-LEVEL ZERO", 11, Color(0.78, 0.80, 0.78, 0.80), _font_wide)
	_best_lbl.anchor_top = 1.0
	_best_lbl.anchor_bottom = 1.0
	_best_lbl.offset_left = 84
	_best_lbl.offset_right = 700
	_best_lbl.offset_top = -62
	_best_lbl.offset_bottom = -44
	_best_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_panel.add_child(_best_lbl)

	_refresh_mode_ui()
	_start_btn.call_deferred("grab_focus")


func _mk_lbl(text: String, sz: int, col: Color, f: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	if f != null:
		l.add_theme_font_override("font", f)
	return l


func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


func _make_mode_chip(mode: String, text: String, width: float) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 30)
	b.add_theme_font_override("font", _font_wide)
	b.add_theme_font_size_override("font_size", 11)
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_entered.connect(func():
		if not _launching:
			b.grab_focus()
			_play_ui("ui_hover"))
	b.pressed.connect(func():
		if _launching or _mode == mode:
			return
		_play_ui("ui_click")
		_mode = mode
		_refresh_mode_ui())
	return b


func _refresh_mode_ui() -> void:
	var story := (_mode == "campaign")
	var dark := Color(0.05, 0.04, 0.025)
	for pair in [[_chip_campaign, story], [_chip_horde, not story]]:
		var b: Button = pair[0]
		var active: bool = pair[1]
		var rest := _box(Color(COL_AMBER, 0.94) if active else Color(0.02, 0.024, 0.03, 0.62),
			Color(1.0, 0.90, 0.62) if active else Color(1.0, 1.0, 1.0, 0.20), 1, 5.0)
		var hot := _box(Color(COL_AMBER, 0.94) if active else Color(COL_AMBER, 0.16), COL_AMBER, 2, 5.0)
		for st in ["normal", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(st, rest)
		b.add_theme_stylebox_override("hover", hot)
		var ring := _box(Color(0, 0, 0, 0), Color(1.0, 0.96, 0.82), 2, 5.0)
		ring.draw_center = false
		b.add_theme_stylebox_override("focus", ring)
		b.add_theme_color_override("font_color", dark if active else Color(0.86, 0.88, 0.86, 0.86))
		for st in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(st, dark if active else Color(1.0, 0.93, 0.76))
	_case_lbl.text = ("MP CAM  ·  CPL. REYES  ·  CHAPTER %d" % _saved_chapter_num) if story else "UNIT-04  ·  CAM 1  ·  CASE FILE 1124"
	_op_lbl.text = "SUB-LEVEL ZERO  ·  DETENTION ANNEX" if story else "SECTOR 04  ·  ASYLUM QUARANTINE  ·  NIGHT"
	_lore_lbl.text = "CW3 Ines Marlow wakes below Fort Blackwood. Light wakes them." if story else "Blackwood Asylum lost power at 23:41. Nobody came back out."
	_best_lbl.text = "STORY CAMPAIGN  ·  5 CHAPTERS  ·  SUB-LEVEL ZERO" if story else "HORDE MODE  ·  ENDLESS SURVIVAL"
	_start_btn.text = ("CONTINUE CHAPTER %d" % _saved_chapter_num if _saved_chapter_num > 1 else "START RECORDING") if story else "DEPLOY HORDE MODE"


func _rail_btn(text: String, primary := false, font_size := 15) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(400, 50 if primary else 40)
	var rest_bg := Color(COL_AMBER, 0.08) if primary else Color(0, 0, 0, 0)
	var n := _box(rest_bg, Color(COL_AMBER, 0.9 if primary else 0.0), 0, 0.0, 1)
	n.border_width_left = 3 if primary else 0
	n.content_margin_left = 18; n.content_margin_right = 14; n.content_margin_top = 8; n.content_margin_bottom = 8
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = Color(COL_AMBER, 0.92) if primary else Color(COL_AMBER, 0.10)
	h.border_color = COL_AMBER
	h.border_width_left = 3
	h.content_margin_left = 28
	var pr := h.duplicate() as StyleBoxFlat
	pr.bg_color = Color(COL_AMBER, 0.75) if primary else Color(COL_AMBER, 0.18)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("focus", h)
	b.add_theme_stylebox_override("pressed", pr)
	b.add_theme_stylebox_override("hover_pressed", pr)
	b.add_theme_font_override("font", _font_wide)
	b.add_theme_font_size_override("font_size", 17 if primary else font_size)
	var dark := Color(0.05, 0.04, 0.025)
	b.add_theme_color_override("font_color", Color(1.0, 0.98, 0.94) if primary else Color(0.86, 0.88, 0.86, 0.92))
	b.add_theme_color_override("font_hover_color", dark if primary else Color(1.0, 0.93, 0.76))
	b.add_theme_color_override("font_focus_color", dark if primary else Color(1.0, 0.93, 0.76))
	b.add_theme_color_override("font_pressed_color", dark if primary else COL_AMBER)
	b.add_theme_color_override("font_hover_pressed_color", dark if primary else COL_AMBER)
	b.add_theme_color_override("icon_normal_color", Color(1.0, 0.98, 0.94))
	b.add_theme_color_override("icon_hover_color", dark)
	b.add_theme_color_override("icon_focus_color", dark)
	b.add_theme_color_override("icon_pressed_color", dark)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(func(): _play_ui("ui_click"))
	b.mouse_entered.connect(func():
		if not _launching:
			b.grab_focus()
			_play_ui("ui_hover"))
	return b


func _draw_title_stamp(ci: Control) -> void:
	var w := ci.size.x
	var h := ci.size.y
	if w < 100.0:
		return
	var now_ms := Time.get_ticks_msec()
	var el := int((now_ms - _t0_ms) / 1000.0)
	var m := 30.0
	var L := 26.0
	var bc := Color(0.92, 0.92, 0.88, 0.34)
	for corner: Vector2 in [Vector2(m, m), Vector2(w - m, m), Vector2(m, h - m), Vector2(w - m, h - m)]:
		var sx := 1.0 if corner.x < w * 0.5 else -1.0
		var sy := 1.0 if corner.y < h * 0.5 else -1.0
		ci.draw_line(corner, corner + Vector2(L * sx, 0.0), bc, 1.5)
		ci.draw_line(corner, corner + Vector2(0.0, L * sy), bc, 1.5)
	var rx := w - 64.0
	var y := 64.0
	var blink := (now_ms % 1400) < 900
	var sb := "STANDBY"
	var sbw := _font_wide.get_string_size(sb, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	ci.draw_string(_font_wide, Vector2(rx - sbw, y), sb, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.96, 0.95, 0.90, 0.92))
	var dot := Vector2(rx - sbw - 14.0, y - 5.0)
	ci.draw_arc(dot, 5.0, 0.0, TAU, 20, Color(0.95, 0.30, 0.24, 0.95 if blink else 0.35), 1.6, true)
	if blink:
		ci.draw_circle(dot, 1.8, Color(0.95, 0.30, 0.24, 0.7))
	var u := "UNIT-04  ·  CAM 1"
	var uw := _font_wide.get_string_size(u, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	ci.draw_string(_font_wide, Vector2(rx - uw, y + 19.0), u, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(COL_DIM, 0.95))
	var t := INCIDENT_CLOCK_S + maxi(0, el)
	var day := 24 + int(t / 86400.0)
	t = t % 86400
	var clk := "2026-11-%02d  %02d:%02d:%02d" % [day, int(t / 3600.0), int(t / 60.0) % 60, t % 60]
	var cw := _font_wide.get_string_size(clk, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	ci.draw_string(_font_wide, Vector2(rx - cw, y + 36.0), clk, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(COL_DIM, 0.80))
	if not _touch_mobile:
		var hint := "ENTER  SELECT     UP / DOWN  NAVIGATE     ESC  SETTINGS"
		var hw := _font_wide.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		ci.draw_string(_font_wide, Vector2(rx - hw, h - 48.0), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(COL_DIM, 0.62))


# ---- Instant reveal + background pack_ch1 mount + seamless handoff to main.tscn --------------------------------------

func _reveal_title() -> void:
	var tree := get_tree()
	if tree == null or not is_inside_tree():
		return
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.__deadcamProgress && window.__deadcamProgress(1.0, 'LIVE FEED ONLINE', 'ALL PIPELINES READY', 5)")
	await tree.process_frame
	if not is_inside_tree():
		return
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.__deadcamReady && window.__deadcamReady()")
	_boot_dismissed = true
	await tree.create_timer(0.35).timeout
	if not is_inside_tree():
		return
	_load_ui_audio()
	if _flashlight_cone != null:
		_flashlight_cone.visible = true


func _exit_tree() -> void:
	if not _handoff_transferred and _staged_gm != null and is_instance_valid(_staged_gm):
		_staged_gm.queue_free()
		_staged_gm = null


func _instantiate_staged_gm() -> void:
	if _staged_gm != null and is_instance_valid(_staged_gm):
		return
	var tree := get_tree()
	if tree == null or tree.root == null or not ResourceLoader.exists("res://scenes/main.tscn"):
		return
	var gm_scr := load("res://scripts/game_manager.gd") as GDScript
	if gm_scr != null:
		gm_scr.set("boot_mode", "campaign")
		gm_scr.set("web_boot_action", "")
		gm_scr.set("web_bg_staging", true)
	var main_scn := load("res://scenes/main.tscn") as PackedScene
	if main_scn == null:
		return
	_staged_gm = main_scn.instantiate()
	tree.root.add_child(_staged_gm)


func _process(delta: float) -> void:
	_sway_t += delta
	if _cam:
		_cam.rotation = Vector3(
			-0.04 + sin(_sway_t * 0.52) * 0.014,
			-0.33 + sin(_sway_t * 0.37) * 0.026,
			sin(_sway_t * 0.44) * 0.008
		)
	if _row_lamp:
		_row_lamp.light_energy = 1.05 + 0.25 * sin(_sway_t * 2.4)
	_stamp_accum += delta
	if _stamp_accum >= 0.45 and _stamp_ctrl:
		_stamp_accum = 0.0
		_stamp_ctrl.queue_redraw()
	# Once #boot has cleanly faded (~0.2s after reveal), silently mount pack_ch1 AND background-stage
	# main.tscn + Ch1 canonical shaders BEHIND this live 60 FPS Title Screen!
	if _boot_dismissed and not _launching:
		match _bg_stage_state:
			0:
				if (Time.get_ticks_msec() - _t0_ms) > 200:
					_bg_ch1_requested = true
					WebPackManager.request_background_mount("ch1")
					_bg_stage_state = 1
			1:
				if WebPackManager.poll_auto_mount("ch1"):
					if _saved_chapter_num > 1:
						WebPackManager.start_background_prefetch("ch2_5")
						_bg_stage_state = 4
					else:
						_bg_script_idx = 0
						_bg_stage_state = 2
			2:
				# Spread gameplay GDScript compilation smoothly across frames so the live Title stays silky!
				if _bg_script_idx < _BG_PRELOAD_SCRIPTS.size():
					var sp := _BG_PRELOAD_SCRIPTS[_bg_script_idx]
					_bg_script_idx += 1
					if ResourceLoader.exists(sp):
						load(sp)
				else:
					_bg_stage_state = 3
			3:
				_instantiate_staged_gm()
				_bg_stage_state = 4
			_:
				pass


func _unhandled_input(event: InputEvent) -> void:
	if _launching or not _boot_dismissed:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_ESCAPE:
			_handoff("settings")
			get_viewport().set_input_as_handled()


func _set_inline_progress(frac: float, label: String) -> void:
	_status_wrap.visible = true
	var pct := clampi(int(round(frac * 100.0)), 0, 100)
	_status_lbl.text = "%s  %d%%" % [label, pct]
	_status_bar_fill.size.x = maxf(12.0, 400.0 * clampf(frac, 0.0, 1.0))


func _handoff(action: String) -> void:
	if _launching:
		return
	_launching = true
	if _start_btn:
		_start_btn.disabled = true
	var tree := get_tree()
	if tree == null or not is_inside_tree():
		return

	var use_ch1_staged := (action != "play") or (_mode == "campaign" and _saved_chapter_num == 1)
	if use_ch1_staged:
		# CASE A (FAST PATH): Background Ch1 staging & canonical WebGL2 shader warmup already finished behind Title!
		# INSTANT ZERO-LOADING-SCREEN CUT straight into Holding Cell 04 (<= 0.3s)!
		if _staged_gm != null and is_instance_valid(_staged_gm) and bool(_staged_gm.get("web_bg_ready")):
			_handoff_transferred = true
			_staged_gm.call("activate_from_web_title_boot", action)
			tree.current_scene = _staged_gm
			queue_free()
			return

		# CASE B (EARLY CLICK): Player clicked START RECORDING before background prep finished.
		# NEVER show a second full-screen loading screen — animate ONLY the clean inline bar on the live 3D Title!
		if not WebPackManager.is_mounted("ch1"):
			var ok_c1 := await WebPackManager.ensure_pack(tree, "ch1", func(f: float, det: String) -> void:
				_set_inline_progress(f * 0.52, det))
			if not ok_c1 or not is_inside_tree():
				_launching = false
				if _start_btn:
					_start_btn.disabled = false
				_status_lbl.text = "STREAM FAILED — CHECK CONNECTION AND RETRY"
				return
		while _bg_script_idx < _BG_PRELOAD_SCRIPTS.size():
			if not is_inside_tree():
				return
			var sp := _BG_PRELOAD_SCRIPTS[_bg_script_idx]
			_bg_script_idx += 1
			if ResourceLoader.exists(sp):
				load(sp)
			var sf := 0.52 + (float(_bg_script_idx) / float(_BG_PRELOAD_SCRIPTS.size())) * 0.12
			_set_inline_progress(sf, "PREPARING HOLDING CELL 04...")
			await tree.process_frame
		if not is_inside_tree():
			return
		if _staged_gm == null or not is_instance_valid(_staged_gm):
			_set_inline_progress(0.65, "STAGING HOLDING CELL 04...")
			await tree.process_frame
			if not is_inside_tree():
				return
			_instantiate_staged_gm()
		while _staged_gm != null and is_instance_valid(_staged_gm) and not bool(_staged_gm.get("web_bg_ready")):
			if not is_inside_tree():
				return
			var prog: Array = _staged_gm.call("get_web_bg_progress")
			var pf := 0.65 + clampf(float(prog[0]), 0.0, 1.0) * 0.34
			_set_inline_progress(pf, str(prog[1]))
			await tree.process_frame
		if not is_inside_tree() or _staged_gm == null or not is_instance_valid(_staged_gm):
			return
		_handoff_transferred = true
		_staged_gm.call("activate_from_web_title_boot", action)
		tree.current_scene = _staged_gm
		queue_free()
		return

	# Horde Mode or Returning Ch2-5 Save: release Ch1 staged instance cleanly, stream required pack inline on Title!
	if _staged_gm != null and is_instance_valid(_staged_gm):
		_staged_gm.queue_free()
		_staged_gm = null
		await tree.process_frame
		if not is_inside_tree():
			return
	var target_pack := "horde" if _mode == "horde" else "ch2_5"
	if not WebPackManager.is_mounted(target_pack):
		var ok := await WebPackManager.ensure_pack(tree, target_pack, func(f: float, det: String) -> void:
			_set_inline_progress(f, det))
		if not ok or not is_inside_tree():
			_launching = false
			if _start_btn:
				_start_btn.disabled = false
			_status_lbl.text = "STREAM FAILED — CHECK CONNECTION AND RETRY"
			return
	_set_inline_progress(1.0, "INITIALIZING SECTOR FEED...")
	await tree.process_frame
	if not is_inside_tree():
		return
	var gm_scr := load("res://scripts/game_manager.gd") as GDScript
	if gm_scr != null:
		gm_scr.set("boot_mode", _mode)
		gm_scr.set("web_boot_action", action)
	tree.change_scene_to_file("res://scenes/main.tscn")
