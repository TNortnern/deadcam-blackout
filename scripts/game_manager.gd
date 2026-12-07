extends Node3D
class_name GameManager

const MOON_BASE := 0.24
const MAX_ATTACKERS := 2
const QUALITY_NAMES := ["PERFORMANCE", "HIGH", "ULTRA"]
const UPSCALER_NAMES := ["AUTO", "METALFX TEMPORAL", "METALFX SPATIAL", "NATIVE 100%"]
const RES_SCALE_VALS := [-1.0, 0.70, 0.78, 0.85, 0.92, 1.00]
const RES_SCALE_NAMES := ["AUTO", "70%", "78%", "85%", "92%", "100%"]
const FeedbackManagerScript := preload("res://scripts/feedback_manager.gd")
const BOOT_MODES := ["horde", "campaign"]

## Which game the next GameManager builds: "campaign" (the shipped default) or "horde". Static so that it survives
## get_tree().reload_current_scene(), which is how the title menu changes mode.
static var boot_mode: String = "campaign"
## Set by scripts/web_title_boot.gd when handing off from the ultra-slim Web Title-Boot scene ("play", "settings", "controls", "feedback").
static var web_boot_action: String = ""
## Set by scripts/web_title_boot.gd to silently instantiate & pre-warm main.tscn BEHIND the live 3D Title Screen
## so clicking START RECORDING cuts instantaneously into playable Holding Cell 04 with ZERO second loading screen!
static var web_bg_staging: bool = false

## Non-null only in campaign mode. Everywhere Horde mode would run waves, GameManager hands over to it. The whole
## core -> campaign interface: setup, player_start, title_yaw, show_title, begin_chapter, reset_chapter, run_warmup,
## tick, objective, fill_hud_context, on_zombie_died, on_player_died, on_extraction_complete, on_prop_broken.
var campaign: CampaignDirector = null
var _switching_mode: bool = false

var render_vp: SubViewport
var world: WorldBuilder
var vfx: VFXManager
var player: PlayerBodycam
var hud: BodycamHUD
var ambient_audio: AudioStreamPlayer
var zombies_root: Node3D

var game_active: bool = false
var deterministic_mode: bool = false
var quality_preset: int = 1
var upscaler_mode_idx: int = 0
var res_scale_idx: int = 0
var bench_mode: bool = false
var _warmup_done: bool = false
## True while the web shader warmup owns render_vp (160x90 size, FOV, camera): viewport sizing and DRS must wait
var _warmup_active: bool = false
var _viewport_perf_pending: bool = false
var _last_applied_vp_win_size: Vector2i = Vector2i.ZERO
var _last_applied_quality: int = -1
var _perf_accum: float = 0.0
var wave: int = 1
var points: int = 600
var kills: int = 0
var headshots: int = 0
var zombies_to_spawn: int = 0
var spawn_timer: float = 0.0
var wave_pause_timer: float = 0.0
var wave_intermission_dur: float = 7.0
var thunder_timer: float = 18.0
var lightning_flash: float = 0.0
var power_restored: bool = false

var _active_attackers: Array[ZombieAI] = []
var _recent_spawns: Array[int] = []
var feedback: FeedbackManagerScript = null
var _fb_open_on_finish: bool = true
## Local id of the ticket just submitted from the form (its upload result gets the toast; batch syncs stay quiet)
var _fb_last_submit: String = ""
var _fb_submit_reported: bool = false
var _wave_intro_done: Dictionary = {}
## Set while the web shader warmup aims the camera itself, so the title-screen idle sway does not override it
var _warmup_view_lock: bool = false
var _objective_cache: Dictionary = {}
var _objective_cache_t: float = 0.0
var _gpu_tier_checked: bool = false
var _is_low_gpu: bool = false
var _drs_ms_ema: float = 16.6
var _drs_timer: float = 0.0
var _drs_scale: float = 0.80
var _drs_web_scale: float = 1.0
# WebGL2 DRS: discrete buckets, stepped down only under sustained overload (each step reallocates the MSAA FBOs)
const WEB_DRS_BUCKETS: Array[float] = [1.0, 0.85, 0.72]
var _drs_web_bucket: int = 0
var _drs_web_over_s: float = 0.0
var _drs_web_cooldown: float = 0.0
var _gpu_adapter_cache: String = ""
# Auto performance governor (see auto_graphics.gd). On by default for the story campaign only (Horde ships unchanged on
# desktop and web); once the player flips it in Settings the saved choice wins.
var auto_gfx := AutoGraphics.new()
var opt_auto_graphics: bool = false
var _auto_graphics_chosen: bool = false
var _auto_graphics_saved: bool = false # what the settings file holds (a test toggle does not change it)
var assume_web_for_tests: bool = false # lets a desktop harness exercise the web resize rules
# Wave intermission: special-zombie kits for the coming waves load here, one per tick, instead of on first spawn
var _kit_prewarm_queue: Array[String] = []
var _kit_prewarm_t: float = 0.0
var _bg_boot_active: bool = false
var _bg_boot_stage: int = 0
var _bg_boot_sub: int = 0
var _web_ch1_shaders_warmed: bool = false
var _web_starting_ch1: bool = false
var _is_web_bg_staged: bool = false
var web_bg_ready: bool = false
var _web_deep_runner_loaded: bool = false
var _web_bg_pace_toggle: bool = false
static var _spawn_cue_streams: Array[AudioStream] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_is_web_bg_staged = web_bg_staging
	web_bg_staging = false
	web_bg_ready = false
	if not BOOT_MODES.has(boot_mode):
		push_warning("Unknown boot mode '%s', using campaign" % boot_mode)
		boot_mode = "campaign"
	AutoGraphics.reset()
	render_vp = SubViewport.new()
	render_vp.name = "WorldViewport"
	render_vp.process_mode = Node.PROCESS_MODE_PAUSABLE
	render_vp.own_world_3d = true
	render_vp.world_3d = World3D.new()
	render_vp.handle_input_locally = false
	render_vp.audio_listener_enable_3d = true
	var is_web_or_compat := OS.has_feature("web") or RenderingServer.get_current_rendering_method() == "gl_compatibility"
	if is_web_or_compat:
		# WebGL2/GLES3 uses non-reverse-Z depth; 16-bit shadow atlas causes diagonal self-shadow striping past 4.5m!
		render_vp.positional_shadow_atlas_16_bits = false
	render_vp.positional_shadow_atlas_size = 2048 if (is_web_or_compat or quality_preset < 2) else 4096
	render_vp.set_positional_shadow_atlas_quadrant_subdiv(0, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1)
	render_vp.set_positional_shadow_atlas_quadrant_subdiv(1, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4)
	render_vp.set_positional_shadow_atlas_quadrant_subdiv(2, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16)
	render_vp.set_positional_shadow_atlas_quadrant_subdiv(3, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_64)
	render_vp.msaa_3d = Viewport.MSAA_DISABLED
	render_vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	render_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(render_vp)
	# All 3D renders inside render_vp; disabling 3D on the root window viewport avoids idle root 3D allocations!
	if get_viewport():
		get_viewport().disable_3d = true

	# Sub-5s Web Title-First Staged Boot: fresh visitors & Ch1 players boot straight to the live 3D Cell 04 / Solitary
	# Row Title Screen from the ultra-slim Title-Boot pack, then stream pack_ch1 & shaders silently at 60 FPS!
	# Only Horde Mode or returning Ch2-5 saves go through _run_web_async_boot().
	var want_web_title_fast := OS.has_feature("web") \
		and (not deterministic_mode) \
		and (not OS.get_cmdline_user_args().has("--bench")) \
		and (boot_mode == "campaign") \
		and (CampaignCheckpoint.boot_chapter() == ChapterDef.first_id())

	if OS.has_feature("web") and not want_web_title_fast and not deterministic_mode and not OS.get_cmdline_user_args().has("--bench"):
		render_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		hud = BodycamHUD.new()
		hud.name = "HUD"
		add_child(hud)
		hud.set_world_texture(render_vp.get_texture())
		_connect_hud()
		if hud.loading_overlay:
			hud.reset_loading_progress("INITIALIZING WEBGL2 OPTICS...", 0.03, 0, "PREPARING SECTOR FEED")
		call_deferred("_run_web_async_boot")
		return

	# 12-Core Pipelined Boot: decode VFX, Weapon 0, HUD, Audio & core Zombie assets on worker threads
	# concurrently while world geometry builds on the main thread!
	if not OS.has_feature("web"):
		VFXManager.prefetch_resources()
		PlayerBodycam.prefetch_boot_assets()
		BodycamHUD.prefetch_assets()
		var prefetch_z := [ZombieAI.Variant.ASYLUM_PATIENT, ZombieAI.Variant.RUNNER, ZombieAI.Variant.TACTICAL_SOLDIER] if boot_mode == "campaign" else [ZombieAI.Variant.ASYLUM_PATIENT, ZombieAI.Variant.TACTICAL_SOLDIER, ZombieAI.Variant.RUNNER, ZombieAI.Variant.EXPLODER, ZombieAI.Variant.SPITTER]
		ZombieAI.prefetch_baked_assets(prefetch_z)
		for ap in ["res://assets/audio/ambient_horror.wav", "res://assets/audio/zombie_growl_a.wav", "res://assets/audio/zombie_growl_b.wav"]:
			TextureDedup.prefetch(ap)

	var use_fast_title_boot := (not deterministic_mode) and (not OS.get_cmdline_user_args().has("--bench")) and (boot_mode == "campaign") and ((not OS.has_feature("web")) or want_web_title_fast)
	world = _create_world()
	render_vp.add_child(world)
	var did_staged_title := false
	if use_fast_title_boot and world is CampaignWorld:
		did_staged_title = (world as CampaignWorld).build_world_title_stage()
	else:
		world.build_world()
	_enable_web_material_canon() # no-op on desktop unless run with the --web-canon test flag

	if did_staged_title:
		# Instant Interactive Title Boot (< 450 ms Desktop, < 1.2 s WebGL2 after PCK mount!):
		# Render the live Cell 04 / Solitary Row Title Screen on Frame 1, then stream pack_ch1 (Web),
		# hidden rooms, VFX pools, G17/Melee rigs, bodies, navmesh & audio beds silently at 60 FPS!
		vfx = VFXManager.new()
		vfx.name = "VFXManager"
		vfx.defer_pool_init = true
		render_vp.add_child(vfx)
		if WebMaterialCanon.enabled:
			WebMaterialCanon.apply_tree(vfx)

		zombies_root = Node3D.new()
		zombies_root.name = "Zombies"
		render_vp.add_child(zombies_root)

		player = PlayerBodycam.new()
		player.name = "Player"
		player.game_manager = self
		player.defer_combat_init = true
		render_vp.add_child(player)
		if WebMaterialCanon.enabled:
			WebMaterialCanon.apply_tree(player)
		_place_at_start()
		player.input_enabled = false

		hud = BodycamHUD.new()
		hud.name = "HUD"
		hud.defer_secondary_panels = true
		add_child(hud)
		hud.set_world_texture(render_vp.get_texture())
		_connect_hud()

		if want_web_title_fast and not _is_web_bg_staged:
			hud.reset_loading_progress("INITIALIZING SUB-LEVEL ZERO...", 0.78, 3, "PREPARING LIVE TITLE FEED")
		elif _is_web_bg_staged:
			# Silently staged behind web_title_boot's live 3D Title Screen (layer 25): ZERO second loading screen!
			hud.visible = false
			if hud.loading_overlay:
				hud.loading_overlay.visible = false
			if hud.title_panel:
				hud.title_panel.visible = false
			render_vp.size = Vector2i(320, 180)
			render_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
			player.process_mode = Node.PROCESS_MODE_DISABLED
		_post_player_setup(true)
		if want_web_title_fast and _is_integrated_or_low_gpu() and quality_preset > 0:
			quality_preset = 0
		_start_auto_graphics()
		if not _is_web_bg_staged:
			_apply_viewport_perf()
		get_viewport().size_changed.connect(_apply_viewport_perf)
		campaign.show_title_staged()
		world.update_zone_culling(player.camera)
		_warmup_done = true
		if _is_web_bg_staged:
			player.align_web_title_spot_guard(true)
			_bg_boot_active = true
			_bg_boot_stage = 0
			_bg_boot_sub = 0
		elif want_web_title_fast:
			player.align_web_title_spot_guard(true)
			_web_canvas_resize_rechecks()
			_bg_boot_active = false
			_bg_boot_stage = -1
			_bg_boot_sub = 0
			call_deferred("_reveal_web_staged_title")
		else:
			_bg_boot_active = true
			_bg_boot_stage = -1
			_bg_boot_sub = 0
		return

	vfx = VFXManager.new()
	vfx.name = "VFXManager"
	render_vp.add_child(vfx)
	vfx.prewarm()

	zombies_root = Node3D.new()
	zombies_root.name = "Zombies"
	render_vp.add_child(zombies_root)
	ZombieAI.preload_baked_assets([ZombieAI.Variant.ASYLUM_PATIENT, ZombieAI.Variant.RUNNER] if campaign else [ZombieAI.Variant.ASYLUM_PATIENT, ZombieAI.Variant.TACTICAL_SOLDIER, ZombieAI.Variant.RUNNER])

	player = PlayerBodycam.new()
	player.name = "Player"
	player.game_manager = self
	render_vp.add_child(player)
	_place_at_start()
	player.input_enabled = false

	hud = BodycamHUD.new()
	hud.name = "HUD"
	add_child(hud)
	hud.set_world_texture(render_vp.get_texture())
	_connect_hud()

	_post_player_setup()

	_load_spawn_cues()
	_start_ambient_audio()

	_start_auto_graphics()
	_apply_viewport_perf()
	get_viewport().size_changed.connect(_apply_viewport_perf)
	world.update_zone_culling(player.camera)

	if OS.get_cmdline_user_args().has("--bench") and campaign == null:
		bench_mode = true
		call_deferred("_run_cli_bench")
	elif not deterministic_mode:
		if hud.loading_overlay:
			hud.reset_loading_progress("WARMING FORWARD+ OPTICS & GI...", 0.15, 4, "INITIALIZING RENDER PIPELINE")
		call_deferred("_run_startup_warmup")
	elif not OS.has_feature("web"):
		call_deferred("_refresh_probes_all_zones")


func _start_ambient_audio() -> void:
	if ambient_audio != null and is_instance_valid(ambient_audio):
		return
	ambient_audio = AudioStreamPlayer.new()
	var amb := TextureDedup.claim("res://assets/audio/ambient_horror.wav")
	if amb:
		if amb is AudioStreamWAV:
			amb.loop_mode = AudioStreamWAV.LOOP_FORWARD
			var full_len := int(round(amb.get_length() * float(amb.mix_rate)))
			amb.loop_end = full_len if full_len > 44100 else int(44100 * 4.0)
		ambient_audio.stream = amb
		ambient_audio.volume_db = -14.0
		add_child(ambient_audio)
		ambient_audio.play()


## Web Title-First reveal: renders 1 live 3D Cell 04 / Solitary Row frame, dismisses #boot immediately so the
## interactive Title Screen appears in under 5 s on basic internet, then streams pack_ch1 & Ch1 prep silently at 60 FPS!
func _reveal_web_staged_title() -> void:
	var tree := get_tree()
	if tree == null or not is_inside_tree():
		return
	if WebMaterialCanon.enabled:
		_flush_canon_pending()
	var handoff := web_boot_action
	web_boot_action = ""
	if handoff == "play":
		if hud and hud.title_panel:
			hud.title_panel.visible = false
		_bg_boot_active = true
		start_game()
		return
	if hud:
		await hud.finish_loading_overlay()
	if not is_inside_tree():
		return
	# Begin silent background staging of pack_ch1 (JS starts downloading pack_ch1 right after #boot dismisses!)
	WebPackManager.request_background_mount("ch1")
	_bg_boot_active = true
	if handoff == "settings":
		_open_overlay("settings")
	elif handoff == "controls":
		_open_overlay("settings")
		if hud and hud.has_method("_show_settings_tab"):
			hud._show_settings_tab("CONTROLS")
	elif handoff == "feedback":
		_open_overlay("feedback")
	_bg_boot_stage = -1
	_bg_boot_sub = 0


## Advances deferred Title-Screen background preloading by one micro-step per frame (<= 4-15 ms/frame)
## so the player reaches the live 60 FPS Title Screen instantaneously and Ch1 is 100% warm before Play is clicked.
func _tick_desktop_bg_boot() -> void:
	if not _bg_boot_active or not is_inside_tree():
		return
	var cw := world as CampaignWorld
	var is_web := OS.has_feature("web")
	var web_flow := is_web or _is_web_bg_staged
	match _bg_boot_stage:
		-1:
			# Split-pack gate: on Web wait non-blockingly for pack_ch1 to finish downloading & mount into res://.
			# On Desktop (--main-pack isolation tests too), ensure nav_ch1.res exists before touching Ch1 assets.
			if is_web:
				if not WebPackManager.poll_auto_mount("ch1"):
					return
			elif not ResourceLoader.exists("res://assets/baked/campaign/nav_ch1.res"):
				return
			_bg_boot_stage = 0
			_bg_boot_sub = 0
		0:
			# Frame 1 after Title reveal / pack_ch1 mount: load available Ch1 base zombies & visible Title-room bodies
			var ch1_vars: Array[int] = [ZombieAI.Variant.ASYLUM_PATIENT, ZombieAI.Variant.TACTICAL_SOLDIER]
			if ResourceLoader.exists("res://assets/baked/zombie_runner.scn"):
				ch1_vars.append(ZombieAI.Variant.RUNNER)
				_web_deep_runner_loaded = true
			if web_flow:
				if _bg_boot_sub < ch1_vars.size():
					ZombieAI.preload_baked_assets([ch1_vars[_bg_boot_sub]])
					_bg_boot_sub += 1
					return
				if campaign:
					campaign.spawn_title_room_bodies(["cell04", "row"])
				if not _is_web_bg_staged:
					_start_ambient_audio()
				_bg_boot_stage = 1
				_bg_boot_sub = 0
			else:
				ZombieAI.preload_baked_assets(ch1_vars)
				if campaign:
					campaign.spawn_title_room_bodies(["cell04", "row"])
				_start_ambient_audio()
				_bg_boot_stage = 1
		1:
			if hud:
				hud.ensure_secondary_panels()
				_apply_options()
			_bg_boot_stage = 2
		2:
			# Stream hidden rooms (plus deferred Title props & mud/steel/wood materials on Web) 1 step/frame.
			# On Web 5-pack split, once early Cell 04 + Solitary Row + nav_ch1.res are ready, advance straight
			# to VFX/weapons/canonical shaders without waiting on pack_ch1_deep!
			if cw == null or cw.advance_staged_build(2 if web_flow else 0) or (web_flow and cw.early_staged_complete):
				_bg_boot_stage = 3
		3:
			if vfx:
				vfx.ensure_combat_pools()
				vfx.prewarm()
				if WebMaterialCanon.enabled:
					WebMaterialCanon.apply_tree(vfx)
			_bg_boot_stage = 4
		4:
			if player:
				player.finish_deferred_combat_init(0)
			_bg_boot_stage = 5
		5:
			if player:
				player.finish_deferred_combat_init(1)
			_bg_boot_stage = 6
		6:
			if player:
				player.finish_deferred_combat_init(2)
				if WebMaterialCanon.enabled:
					WebMaterialCanon.apply_tree(player)
			_bg_boot_stage = 7
		7:
			_setup_world_audio()
			ZombieAI._ensure_extra_audio()
			_load_spawn_cues()
			_bg_boot_stage = 8
		8:
			# Spawn remaining hidden sleepers/corpses in small batches (2/frame on Web, 4/frame on Desktop)
			if campaign == null or campaign.spawn_chapter_chunk(2 if web_flow else 4):
				_bg_boot_stage = 9
		9:
			CampaignAudio.get_layer("dread")
			_bg_boot_stage = 10
		10:
			CampaignAudio.get_layer("mains")
			if web_flow:
				_bg_boot_stage = 11
				_bg_boot_sub = 0
			else:
				_bg_boot_stage = 99
		11:
			# Web only: register Ch1 audio samples 1 micro-step per frame so WebAudio never glitches on first play
			if (not is_web) or campaign == null or campaign.preregister_web_audio_step(_bg_boot_sub):
				if is_web and not WebPackManager.is_mounted("ch1_deep"):
					WebPackManager.request_background_mount("ch1_deep")
				_bg_boot_stage = 12
				_bg_boot_sub = 0
			else:
				_bg_boot_sub += 1
		12:
			# Finish pack_ch1_deep (Runner + Gallery..Vestibule rooms + remaining sleepers) cleanly BEFORE gameplay
			# starts so ZERO copyToFS, room building, or zombie spawning ever hitches active gameplay!
			if is_web and not WebPackManager.poll_auto_mount("ch1_deep"):
				return
			if not _web_deep_runner_loaded:
				_web_deep_runner_loaded = true
				if ResourceLoader.exists("res://assets/baked/zombie_runner.scn"):
					ZombieAI.preload_baked_assets([ZombieAI.Variant.RUNNER])
					return
			if cw != null and not cw.staged_complete:
				if not cw.advance_staged_build(2 if web_flow else 0):
					return
			if campaign != null and not campaign._all_bodies_spawned():
				if not campaign.spawn_chapter_chunk(2 if web_flow else 4):
					return
			_bg_boot_stage = 13
			_bg_boot_sub = 0
		13:
			# Complete 160x90 WebGL2 shader warmup behind the live Title Screen / sleek inline bar:
			# warms Cell 04, G17, dust motes, flashlight cone, bodycam_post, ALL Ch1 zombies & shrouds, Knife + Crowbar,
			# glass shards, muzzle flash, ALL combat VFX particle pools, gore, AND every Ch1 room in warmup_views().
			# web_bg_ready only flips true once 100% of Ch1 shaders are compiled -> ZERO mid-gameplay shader freezes!
			if campaign == null or _web_ch1_shaders_warmed:
				_web_ch1_shaders_warmed = true
				web_bg_ready = true
				_bg_boot_active = false
				return
			if _is_web_bg_staged and hud:
				hud.visible = (_bg_boot_sub == 0)
			var done_warm := campaign.step_web_ch1_canonical_warmup(_bg_boot_sub)
			if done_warm:
				if _is_web_bg_staged and hud:
					hud.visible = false
				_web_ch1_shaders_warmed = true
				web_bg_ready = true
				_bg_boot_active = false
				if is_web and ClassDB.class_exists("JavaScriptBridge"):
					JavaScriptBridge.eval("if(window.__dcStage && !window.__dcStage.bgReadyAt){window.__dcStage.bgReadyAt=performance.now();}", true)
				if is_web and not game_active:
					WebPackManager.start_background_prefetch("ch2_5")
			else:
				_bg_boot_sub += 1
		_:
			TextureDedup.drain_prefetches()
			_bg_boot_active = false


## Returns [frac_0_to_1, phase_label] for web_title_boot's sleek inline START RECORDING progress bar (ZERO 2nd screen!).
func get_web_bg_progress() -> Array:
	if web_bg_ready:
		return [1.0, "HOLDING CELL 04 READY"]
	if _bg_boot_stage < 0:
		return [0.02, "MOUNTING CHAPTER 1..."]
	if _bg_boot_stage < 12:
		return [clampf(float(_bg_boot_stage) / 12.0 * 0.42, 0.05, 0.42), "PREPARING HOLDING CELL 04..."]
	if _bg_boot_stage == 12:
		var deep_ready := (not OS.has_feature("web")) or WebPackManager.is_mounted("ch1_deep")
		return [0.52 if deep_ready else 0.46, "STAGING OUBLIETTE SECTORS..." if deep_ready else "STREAMING DEEP SECTOR..."]
	var total_w := campaign.get_web_ch1_warmup_total_steps() if campaign != null else 15
	var wf := clampf(float(_bg_boot_sub) / float(maxi(1, total_w)), 0.0, 1.0)
	return [0.55 + wf * 0.44, "WARMING WEBGL2 OPTICS..."]


## Seamless zero-loading-screen handoff from web_title_boot.gd once background Ch1 staging & shader warmup finished!
func activate_from_web_title_boot(action: String) -> void:
	if not is_inside_tree():
		return
	_is_web_bg_staged = false
	_bg_boot_active = false
	if campaign != null:
		campaign.finish_web_ch1_warmup_cleanup()
	if player:
		player.process_mode = Node.PROCESS_MODE_INHERIT
	if render_vp:
		render_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_apply_viewport_perf()
	_web_canvas_resize_rechecks()
	if hud:
		if hud.loading_overlay:
			hud.loading_overlay.visible = false
		hud.visible = true
	_start_ambient_audio()
	if action == "play":
		if hud and hud.title_panel:
			hud.title_panel.visible = false
		_start_game_immediate()
	else:
		if hud and hud.title_panel:
			hud.title_panel.visible = true
		if action == "settings":
			_open_overlay("settings")
		elif action == "controls":
			_open_overlay("settings")
			if hud and hud.has_method("_show_settings_tab"):
				hud._show_settings_tab("CONTROLS")
		elif action == "feedback":
			_open_overlay("feedback")


## Silently finishes building deep Ch1 rooms (past closed d_gallery) + Runner zombie ONLY when NOT in active gameplay!
func _tick_web_deep_ch1_stream() -> void:
	if game_active or campaign == null:
		return
	var cw := world as CampaignWorld
	if cw == null:
		return
	if cw.staged_complete and campaign._all_bodies_spawned():
		return
	if OS.has_feature("web"):
		if not WebPackManager.poll_auto_mount("ch1_deep"):
			return
	elif not cw.early_staged_complete or not ResourceLoader.exists("res://assets/models/prop_campaign_winch.glb"):
		return
	if not _web_deep_runner_loaded:
		_web_deep_runner_loaded = true
		if ResourceLoader.exists("res://assets/baked/zombie_runner.scn"):
			ZombieAI.preload_baked_assets([ZombieAI.Variant.RUNNER])
		return
	if not cw.staged_complete:
		cw.advance_staged_build(2)
		if cw.staged_complete:
			WebPackManager.start_background_prefetch("ch2_5")
		return
	if not campaign._all_bodies_spawned():
		campaign.spawn_chapter_chunk(2)


## Synchronous completion barrier: if the player clicks PLAY (or test harness calls start_game()) immediately
## on Frame 1 before idle background ticks finish, complete all remaining steps cleanly right now.
func _finish_desktop_bg_boot_now() -> void:
	if not _bg_boot_active:
		return
	var guard := 0
	while _bg_boot_active and guard < 240:
		var prev_stage := _bg_boot_stage
		var prev_sub := _bg_boot_sub
		_tick_desktop_bg_boot()
		guard += 1
		if (_bg_boot_stage == -1 or _bg_boot_stage == 12) and prev_stage == _bg_boot_stage and prev_sub == _bg_boot_sub:
			# Split pack not mounted yet (e.g. isolated pack check): do not spin
			break


## Silent offscreen 160x90 WebGL2 shader prewarmer while the player sits on the 60 FPS Title Screen.
## Compiles Ch1 zombies, shrouds, G17/Knife/Crowbar & VFX without blocking Title input or moving the live camera!
func _run_web_ch1_title_bg_warmup() -> void:
	if not OS.has_feature("web") or _web_ch1_shaders_warmed or not is_inside_tree() or world == null or render_vp == null or campaign == null:
		return
	var tree := get_tree()
	# Let the Title Screen breathe for 0.6s after Ch1 assembly before kicking off tiny offscreen compiles
	await tree.create_timer(0.6).timeout
	if not is_inside_tree() or game_active or _web_starting_ch1 or _web_ch1_shaders_warmed or world == null or render_vp == null or player == null:
		return
	var cw := world as CampaignWorld
	if cw == null or not cw.staged_complete:
		return
	var vp := SubViewport.new()
	vp.name = "BgCh1WarmVP"
	vp.size = Vector2i(160, 90)
	vp.own_world_3d = false
	vp.world_3d = render_vp.world_3d
	vp.msaa_3d = render_vp.msaa_3d
	vp.scaling_3d_scale = 1.0
	vp.positional_shadow_atlas_size = 256
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)

	var bg_cam := Camera3D.new()
	bg_cam.fov = 112.0
	bg_cam.near = 0.08
	bg_cam.far = 45.0
	bg_cam.current = true
	vp.add_child(bg_cam)

	# Warm Ch1 key rooms + bodies + shrouds via 1-frame offscreen peeks (only while still on Title Screen!)
	var peeks: Array = [
		["gallery", Vector3(0.0, 1.56, -13.2), Vector3(0.0, 1.1, -24.0)],
		["crypt", Vector3(-3.1, 1.56, -31.75), Vector3(-14.0, 1.1, -32.2)],
		["cistern", Vector3(-16.7, 1.56, -40.0), Vector3(-20.0, 1.0, -43.5)],
		["gatehouse", Vector3(0.0, 1.56, -35.2), Vector3(0.0, 1.2, -45.0)],
	]
	for pk: Array in peeks:
		if not is_inside_tree() or game_active or _web_starting_ch1 or not is_instance_valid(vp):
			break
		var rm: Node3D = cw.rooms.get(str(pk[0])) as Node3D
		var was_vis := rm.visible if rm else true
		if rm and not was_vis:
			rm.visible = true
		if WebMaterialCanon.enabled:
			_flush_canon_pending()
		bg_cam.global_position = pk[1] as Vector3
		bg_cam.look_at(pk[2] as Vector3, Vector3.UP)
		vp.msaa_3d = render_vp.msaa_3d
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await tree.process_frame
		if rm and is_instance_valid(rm) and not was_vis and not game_active:
			rm.visible = false
		if player and player.camera and cw:
			cw.update_zone_culling(player.camera)
		await tree.create_timer(0.20).timeout

	if is_instance_valid(vp):
		vp.queue_free()
	if not is_inside_tree() or game_active or _web_starting_ch1:
		return
	# Pre-build Knife & Crowbar rigs silently so first melee swing / pickup never stalls
	if player:
		player.ensure_melee_node("knife")
		await tree.process_frame
		if is_inside_tree() and player:
			player.ensure_melee_node("crowbar")
			if WebMaterialCanon.enabled:
				WebMaterialCanon.apply_tree(player)
	_web_ch1_shaders_warmed = true
	# Start streaming Chapters 2-5 quietly into OPFS disk cache!
	WebPackManager.start_background_prefetch("ch2_5")


## The ONE place the boot mode picks the world. Everything campaign-specific afterwards goes through `campaign`.
func _create_world() -> WorldBuilder:
	var w: WorldBuilder
	if boot_mode == "campaign":
		w = CampaignWorld.new()
		campaign = CampaignDirector.new()
		campaign.name = "CampaignDirector"
		campaign.setup(self)
		add_child(campaign)
	else:
		w = WorldBuilder.new()
	w.name = "World"
	return w


func _place_at_start() -> void:
	var start: Array = campaign.player_start() if campaign else [Vector3(-1.2, 0.05, 3.6), -0.35]
	player.global_position = start[0]
	player.yaw = start[1]


func _load_spawn_cues() -> void:
	_spawn_cue_streams.clear()
	for p in ["res://assets/audio/zombie_growl_a.wav", "res://assets/audio/zombie_growl_b.wav"]:
		if ResourceLoader.exists(p):
			_spawn_cue_streams.append(TextureDedup.claim(p))


## Rebuilds the scene in the other game mode (the title lands on that mode's feed). Shows the loading card first, as
## the desktop build blocks while the new world is built.
func switch_boot_mode(mode: String) -> bool:
	if _switching_mode or not BOOT_MODES.has(mode) or mode == boot_mode or not is_inside_tree():
		return false
	_switching_mode = true
	_bg_boot_active = false
	var previous := boot_mode
	boot_mode = mode
	game_active = false
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if player:
		player.input_enabled = false
	if feedback and feedback.is_recording():
		_fb_open_on_finish = false
		feedback.stop_live_recording(false)
	_reload_for_boot_mode.call_deferred(previous)
	return true


func _reload_for_boot_mode(previous: String) -> void:
	var tree := get_tree()
	if hud and hud.loading_overlay and DisplayServer.get_name() != "headless":
		hud.reset_loading_progress("LOADING SUB-LEVEL ZERO..." if boot_mode == "campaign" else "LOADING HORDE SECTOR...", 0.04, 0, "SWITCHING FEED")
		await tree.process_frame
		await tree.process_frame
	if not is_inside_tree():
		return
	if OS.has_feature("web") and boot_mode == "horde" and not WebPackManager.is_mounted("horde"):
		var ok_pack := await WebPackManager.ensure_pack(tree, "horde", func(f: float, det: String) -> void:
			if hud:
				hud.set_loading_status("STREAMING HORDE SECTOR ARCHIVE...", 0.05 + f * 0.85, 1, det))
		if not is_inside_tree():
			return
		if not ok_pack:
			boot_mode = previous
			_switching_mode = false
			if hud:
				if hud.loading_overlay:
					hud.loading_overlay.visible = false
				hud.show_toast("FAILED TO STREAM HORDE SECTOR — CHECK CONNECTION", 4.5)
			return
	var err := tree.reload_current_scene()
	if err != OK:
		push_error("Mode switch failed to reload the scene (%s)" % error_string(err))
		boot_mode = previous # this scene stays: it is still the old mode
		_switching_mode = false
		if hud and hud.loading_overlay:
			hud.loading_overlay.visible = false


## Campaign loading-screen warmup (the Horde warmups aim at Horde rooms), then hand the title screen over.
func _run_campaign_warmup() -> void:
	_warmup_done = true
	if hud == null:
		return
	_warmup_view_lock = true
	render_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if hud.is_loading_active():
		await campaign.run_warmup()
		_warmup_view_lock = false
		_apply_viewport_perf()
		campaign.show_title()
		await hud.finish_loading_overlay()
	else:
		_warmup_view_lock = false
		campaign.show_title()


## Static state outlives reload_current_scene(): drop everything that points into this scene or holds GPU resources.
func _exit_tree() -> void:
	if world and is_instance_valid(world):
		for gi in world.voxel_gis:
			if is_instance_valid(gi):
				gi.data = null
	DestructibleProp.release_scene_state(self)
	WebMaterialCanon.release_scene_state()
	PlayerBodycam.release_static_caches()
	ZombieAI.release_static_caches(false)
	WorldBuilder.release_static_caches()
	CampaignWorld.release_campaign_caches()
	CampaignShroud.release()
	CampaignAudio.release(true)
	InteractableObject.release_static_caches()
	VFXManager.release_static_caches()
	BodycamHUD.release_static_caches()
	FastMeshBatch.release_caches()
	TextureDedup.release()
	var tree := get_tree()
	if tree and tree.node_added.is_connected(_on_canon_node_added):
		tree.node_added.disconnect(_on_canon_node_added)


var _last_fps_cap: int = -1
var _vp_frozen_for_pause: bool = false


func _update_fps_governance() -> void:
	var tree := get_tree()
	if tree == null:
		return
	var in_menu := (not game_active) or tree.paused or _is_any_overlay_open() \
		or (hud != null and hud.title_panel != null and hud.title_panel.visible) \
		or (hud != null and hud.defeat_panel != null and hud.defeat_panel.visible) \
		or (hud != null and hud.victory_panel != null and hud.victory_panel.visible) \
		or (campaign != null and campaign.loading)
	if OS.has_feature("web"):
		# Pause background OPFS writes & pack_ch2_5 streaming whenever active 3D gameplay is running!
		WebPackManager.set_gameplay_active(not in_menu)
	# Smart FPS Governance: 60 FPS in menus/pause/title (cool, silent, responsive), 240 FPS ceiling in active gameplay!
	if not OS.has_feature("web") and not deterministic_mode and not bench_mode:
		var want_fps := 60 if in_menu else 240
		if want_fps != _last_fps_cap or Engine.max_fps != want_fps:
			_last_fps_cap = want_fps
			Engine.max_fps = want_fps
	# Pause 3D SubViewport Freeze: stop re-rendering the static 3D scene while paused (0 GPU waste, 1-frame refresh on setting change!)
	if render_vp != null and not deterministic_mode and not bench_mode and not _warmup_active:
		var want_freeze: bool = tree.paused and (feedback == null or not bool(feedback.is_recording()))
		if want_freeze != _vp_frozen_for_pause:
			_vp_frozen_for_pause = want_freeze
			render_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED if want_freeze else SubViewport.UPDATE_ALWAYS


func _pulse_paused_viewport() -> void:
	if render_vp != null and _vp_frozen_for_pause:
		render_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func get_renderer_label() -> String:
	var adapter := RenderingServer.get_video_adapter_name()
	if OS.has_feature("web") or RenderingServer.get_current_rendering_method() == "gl_compatibility":
		var compat_name := "WEBGL2" if OS.has_feature("web") else "COMPATIBILITY GL"
		return ("COMPATIBILITY  //  %s" % compat_name) if adapter.is_empty() else ("COMPATIBILITY  //  %s (%s)" % [compat_name, adapter])
	var os_name := OS.get_name()
	var backend := "METAL" if os_name == "macOS" else ("DIRECT3D 12" if os_name == "Windows" else "VULKAN")
	if adapter.is_empty():
		return "FORWARD+  //  NATIVE %s" % backend
	return "FORWARD+  //  NATIVE %s (%s)" % [backend, adapter]


func _sync_hud_graphics_state() -> void:
	if hud == null or world == null or render_vp == null:
		return
	var iw := int(round(render_vp.size.x * render_vp.scaling_3d_scale))
	var ih := int(round(render_vp.size.y * render_vp.scaling_3d_scale))
	var up_lbl: String = UPSCALER_NAMES[upscaler_mode_idx]
	var is_web_or_compat := OS.has_feature("web") or RenderingServer.get_current_rendering_method() == "gl_compatibility"
	if is_web_or_compat:
		var web_aa := ["AUTO (MSAA 2X + RCAS)", "MSAA 4X + RCAS", "MSAA 2X + RCAS", "FXAA + RCAS"]
		up_lbl = web_aa[upscaler_mode_idx]
		if upscaler_mode_idx == 0:
			# AUTO follows the preset: Performance = FXAA, High = MSAA 2X, Ultra = MSAA 4X
			var auto_aa := "FXAA + RCAS" if render_vp.msaa_3d == Viewport.MSAA_DISABLED else ("MSAA 4X + RCAS" if render_vp.msaa_3d == Viewport.MSAA_4X else "MSAA 2X + RCAS")
			up_lbl = "AUTO (%s)" % auto_aa
	elif OS.get_name() != "macOS":
		var win_upscalers := ["AUTO", "FSR 2.2", "FSR 1.0", "NATIVE 100%"]
		up_lbl = win_upscalers[upscaler_mode_idx]
	hud.update_settings_labels({
		"renderer": get_renderer_label(),
		"res_info": "3D %dx%d  ->  VP %dx%d  ->  OUT %dx%d" % [iw, ih, render_vp.size.x, render_vp.size.y, get_viewport().size.x, get_viewport().size.y],
		"preset": QUALITY_NAMES[quality_preset],
		"upscaler": up_lbl,
		"res_scale": RES_SCALE_NAMES[res_scale_idx],
		"vsync": (TouchControls.mode_label() if TouchControls.settings_row_enabled() else ("BROWSER LOCKED" if OS.has_feature("web") else opt_vsync)),
		"ssr": world.user_ssr_enabled,
		"ssao": world.user_ssao_enabled,
		"vol_fog": world.user_vol_fog_enabled,
		"voxel_gi": world.user_voxel_gi_enabled,
		"pom": "HIGH" if world.user_pom_level >= 0.8 else ("LOW" if world.user_pom_level >= 0.3 else "OFF"),
		"telemetry": hud.perf_label.visible if hud.perf_label else false,
		"auto_perf": ("ON  (%s)" % AutoGraphics.TIER_NAMES[AutoGraphics.tier]) if opt_auto_graphics else "OFF",
	})
	_pulse_paused_viewport()


func _on_hud_graphics_action(key: String) -> void:
	match key:
		"auto_perf":
			set_auto_graphics(not opt_auto_graphics)
		"preset":
			quality_preset = (quality_preset + 1) % QUALITY_NAMES.size()
			upscaler_mode_idx = 0
			res_scale_idx = 0
			_apply_viewport_perf()
		"upscaler":
			upscaler_mode_idx = (upscaler_mode_idx + 1) % UPSCALER_NAMES.size()
			_apply_viewport_perf()
		"res_scale":
			res_scale_idx = (res_scale_idx + 1) % RES_SCALE_VALS.size()
			_apply_viewport_perf()
		"vsync":
			if TouchControls.settings_row_enabled():
				# The web-only (browser-locked) V-SYNC row is the TOUCH CONTROLS switch: AUTO -> ON -> OFF
				TouchControls.save_mode((TouchControls.load_mode() + 1) % TouchControls.MODE_NAMES.size())
				if hud:
					hud.refresh_touch_controls()
					hud.show_toast("TOUCH CONTROLS: %s" % TouchControls.mode_label(), 2.4)
				if not TouchControls.active and game_active and player and not player.dead and not _is_any_overlay_open():
					capture_pointer()
			elif OS.has_feature("web"):
				if hud:
					hud.show_toast("V-SYNC IS CONTROLLED BY THE BROWSER ON WEB", 2.4)
			else:
				opt_vsync = not opt_vsync
				DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if opt_vsync else DisplayServer.VSYNC_DISABLED)
				_update_fps_governance()
				_save_settings()
		"ssr":
			world.user_ssr_enabled = not world.user_ssr_enabled
			world.apply_graphics_toggles()
		"ssao":
			world.user_ssao_enabled = not world.user_ssao_enabled
			world.apply_graphics_toggles()
		"vol_fog":
			world.user_vol_fog_enabled = not world.user_vol_fog_enabled
			world.apply_graphics_toggles()
		"voxel_gi":
			world.user_voxel_gi_enabled = not world.user_voxel_gi_enabled
			world.apply_graphics_toggles()
		"pom":
			if world.user_pom_level >= 0.8:
				world.user_pom_level = 0.5
			elif world.user_pom_level >= 0.3:
				world.user_pom_level = 0.0
			else:
				world.user_pom_level = 1.0
			world.apply_graphics_toggles()
		"telemetry":
			if hud and hud.perf_label and render_vp:
				hud.perf_label.visible = not hud.perf_label.visible
				RenderingServer.viewport_set_measure_render_time(render_vp.get_viewport_rid(), hud.perf_label.visible)
	_sync_hud_graphics_state()


func _is_any_overlay_open() -> bool:
	if hud == null:
		return false
	return (hud.settings_panel != null and hud.settings_panel.visible) or (hud.inventory_panel != null and hud.inventory_panel.visible) or (hud.dev_panel != null and hud.dev_panel.visible) or (hud.feedback_panel != null and hud.feedback_panel.visible)


func _open_overlay(which: String) -> void:
	if hud == null:
		return
	if which == "settings":
		hud.ensure_secondary_panels()
	if hud.settings_panel:
		hud.settings_panel.visible = (which == "settings")
	if hud.inventory_panel:
		hud.inventory_panel.visible = (which == "inventory")
	if hud.dev_panel:
		hud.dev_panel.visible = (which == "dev")
		_inject_dev_boss_buttons()
	if hud.feedback_panel:
		hud.feedback_panel.visible = (which == "feedback")
	if which == "feedback":
		_ensure_feedback_manager()
		_refresh_feedback_ui()
		# Opening Report Feedback flushes anything still queued locally (offline earlier, older builds)
		if feedback:
			feedback.sync_pending_tickets()
	if which == "settings":
		_sync_hud_graphics_state()
		_apply_options()
		hud.set_settings_context(game_active and player != null and not player.dead)
	elif which == "inventory" and player:
		hud.refresh_inventory(player)
	elif which == "dev" and player:
		hud.refresh_dev_menu(player)
	if game_active:
		get_tree().paused = true
	if player:
		player.input_enabled = false
		if player.has_method("cancel_bow_draw"):
			player.cancel_bow_draw(true)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _open_inventory() -> void:
	if not game_active or player == null or player.dead:
		return
	_open_overlay("inventory")


func _close_all_overlays() -> void:
	if hud:
		if hud.settings_panel:
			hud.settings_panel.visible = false
		if hud.inventory_panel:
			hud.inventory_panel.visible = false
		if hud.dev_panel:
			hud.dev_panel.visible = false
		if hud.feedback_panel:
			hud.feedback_panel.visible = false
		hud.feedback_release_focus()
	if feedback:
		# The held pre-pause frame is stale once play resumes; the next ESC grabs a fresh one
		feedback.invalidate_pre_pause()
	get_tree().paused = false
	if game_active and player and not player.dead and (hud == null or not hud.title_panel.visible):
		player.input_enabled = true
		capture_pointer()


func _on_settings_closed() -> void:
	_save_settings()
	_close_all_overlays()


func _on_inventory_action(action: String, arg: Variant) -> void:
	if player == null:
		return
	match action:
		"swap":
			var pair: Array = arg
			if pair.size() == 2:
				player.swap_firearm_slots(int(pair[0]), int(pair[1]))
		"equip_slot":
			player.equip_firearm_slot(int(arg))
		"equip_special":
			player.equip_special_slot()
		"drop_slot":
			player.drop_firearm_slot(int(arg))
		"select_melee":
			player.select_melee_weapon(str(arg))
		"select_grenade":
			player.select_grenade(str(arg))
	if hud:
		hud.refresh_inventory(player)


func _on_dev_action(action: String, arg: Variant) -> void:
	if player == null:
		return
	match action:
		"give_weapon":
			var wi := int(arg)
			var res := player.acquire_weapon(wi, true)
			if hud:
				hud.show_toast("DEV: SPAWNED [%s] %s" % [str(res.get("slot_key", "?")), PlayerBodycam.WEAPONS[wi]["name"]])
		"give_melee":
			var mid := str(arg)
			player.acquire_melee_weapon(mid)
			player.equip_melee_slot()
			if hud:
				hud.show_toast("DEV: EQUIPPED %s" % PlayerBodycam.MELEE_CATALOG[mid]["name"])
		"add_points":
			points += 5000
			if hud:
				hud.show_toast("DEV: +5000 PTS (TOTAL %d)" % points)
		"refill_all":
			player.dev_give_all_ammo_and_grenades()
			if hud:
				hud.show_toast("DEV: AMMO & GRENADES MAXED")
		"toggle_god":
			player.god_mode = not player.god_mode
			if player.god_mode:
				player.health = player.max_health
			if hud:
				hud.show_toast("DEV: GOD MODE %s" % ("ON" if player.god_mode else "OFF"))
		"upgrade_cur":
			if bool(PlayerBodycam.WEAPONS[player.current_weapon].get("is_melee", false)):
				if player.equipped_melee_id == "bat":
					player.acquire_melee_weapon("bat_spiked")
					if hud:
						hud.show_toast("DEV: UPGRADED TO SPIKED BASEBALL BAT")
			else:
				player.is_reloading = false
				player._burst_remaining = 0
				player._burst_timer = 0.0
				player.reload_pos_off = Vector3.ZERO
				player.reload_rot_off = Vector3.ZERO
				player.upgrade_weapon(player.current_weapon)
				player._reset_weapon_parts()
				if hud:
					hud.show_toast("DEV: UPGRADED %s TO MK-II" % PlayerBodycam.WEAPONS[player.current_weapon]["name"])
		"attach_optic":
			var cur_w := player.current_weapon
			var wd_o: Dictionary = PlayerBodycam.WEAPONS[cur_w]
			if not bool(wd_o.get("is_melee", false)) and not bool(wd_o.get("is_special", false)) and cur_w != 7 and not bool(wd_o.get("has_holo", false)):
				player.add_attachment(cur_w, "optic")
				if hud:
					hud.show_toast("DEV: INSTALLED RED-DOT OPTIC ON %s" % wd_o["name"])
			elif hud:
				hud.show_toast("DEV: %s DOES NOT ACCEPT AFTERMARKET RED-DOT" % wd_o["name"])
		"attach_suppressor":
			var cur_s := player.current_weapon
			var wd_s: Dictionary = PlayerBodycam.WEAPONS[cur_s]
			if not bool(wd_s.get("is_melee", false)) and not bool(wd_s.get("is_special", false)) and not bool(wd_s.get("is_crossbow", false)) and cur_s != 6:
				player.add_attachment(cur_s, "suppressor")
				if hud:
					hud.show_toast("DEV: INSTALLED SUPPRESSOR ON %s" % wd_s["name"])
			elif hud:
				hud.show_toast("DEV: %s CANNOT MOUNT SUPPRESSOR" % wd_s["name"])
		"kill_all":
			for z in zombies_root.get_children():
				if z is ZombieAI and not z.dead:
					(z as ZombieAI).apply_shot([{"zone": "HEAD", "pos": (z as Node3D).global_position + Vector3(0, 1.5, 0), "dir": Vector3.FORWARD, "dmg": 9999.0, "dist": 2.0}], 1)
			if hud:
				hud.show_toast("DEV: CLEARED ACTIVE ZOMBIES")
		"next_wave":
			zombies_to_spawn = 0
			wave_pause_timer = 0.0
			for z in zombies_root.get_children():
				z.queue_free()
			_active_attackers.clear()
			_start_wave(wave + 1)
			if hud:
				hud.show_toast("DEV: SKIPPED TO WAVE %02d" % wave)
		"spawn_zombie", "spawn_bruiser", "spawn_exploder", "spawn_crawler", "spawn_spitter", "spawn_screamer", "spawn_runner", "spawn_butcher", "spawn_siege_brute", "spawn_shield", "spawn_hellhound", "spawn_ravager", "spawn_warden", "spawn_surgeon", "spawn_incinerator":
			var fwd_s := -player.global_transform.basis.z
			var req_d := 6.5 if action == "spawn_crawler" else 8.0
			var spos_s := player.global_position + fwd_s * req_d
			var sp_state := player.get_world_3d().direct_space_state
			if sp_state:
				var wq := PhysicsRayQueryParameters3D.create(player.global_position + Vector3(0, 1.1, 0), spos_s + Vector3(0, 1.1, 0), 1)
				var wh := sp_state.intersect_ray(wq)
				if not wh.is_empty():
					spos_s = (wh["position"] as Vector3) - fwd_s * 1.1
				var fq := PhysicsRayQueryParameters3D.create(Vector3(spos_s.x, player.global_position.y + 1.8, spos_s.z), Vector3(spos_s.x, player.global_position.y - 6.0, spos_s.z), 1)
				var fh := sp_state.intersect_ray(fq)
				spos_s.y = float(fh["position"].y) + 0.05 if not fh.is_empty() else player.global_position.y
			var sv := ZombieAI.Variant.TACTICAL_SOLDIER
			if action == "spawn_bruiser": sv = ZombieAI.Variant.BRUISER
			elif action == "spawn_exploder": sv = ZombieAI.Variant.EXPLODER
			elif action == "spawn_crawler": sv = ZombieAI.Variant.ASYLUM_PATIENT
			elif action == "spawn_spitter": sv = ZombieAI.Variant.SPITTER
			elif action == "spawn_screamer": sv = ZombieAI.Variant.SCREAMER
			elif action == "spawn_runner": sv = ZombieAI.Variant.RUNNER
			elif action == "spawn_butcher": sv = ZombieAI.Variant.BUTCHER
			elif action == "spawn_siege_brute": sv = ZombieAI.Variant.SIEGE_BRUTE
			elif action == "spawn_shield": sv = ZombieAI.Variant.SHIELD_TROOPER
			elif action == "spawn_hellhound": sv = ZombieAI.Variant.HELLHOUND
			elif action == "spawn_ravager" or action == "spawn_warden": sv = ZombieAI.Variant.TACTICAL_SOLDIER if action == "spawn_ravager" else ZombieAI.Variant.BRUISER
			elif action == "spawn_surgeon": sv = ZombieAI.Variant.ASYLUM_PATIENT
			elif action == "spawn_incinerator": sv = ZombieAI.Variant.BRUISER
			var zs := spawn_zombie_at(spos_s, sv, player.yaw + PI, action != "spawn_crawler")
			if action == "spawn_ravager":
				zs.make_boss_ravager()
			elif action == "spawn_warden":
				zs.make_boss_warden()
			elif action == "spawn_surgeon":
				zs.make_boss_surgeon()
			elif action == "spawn_incinerator":
				zs.make_boss_incinerator()
			if zs.is_boss and not bosses.has(zs):
				bosses.append(zs) # dev bosses get the boss bar / phase callouts / pay-out too
			if action == "spawn_crawler":
				zs.crippled_side = -1
				zs._dismember_zone("LEG_L", spos_s + Vector3(0, 0.4, 0), -fwd_s)
				zs.enter_crawler()
			if hud:
				var lbl_map := {"spawn_zombie": "ZOMBIE", "spawn_bruiser": "RIOT BRUISER", "spawn_exploder": "BLOATER (HEADSHOT DEFUSES)", "spawn_crawler": "CRAWLER", "spawn_spitter": "SPITTER", "spawn_screamer": "SCREAMER", "spawn_runner": "RUNNER", "spawn_butcher": "BUTCHER", "spawn_siege_brute": "SIEGE BRUTE",
					"spawn_shield": "RIOT SHIELD TROOPER", "spawn_hellhound": "HELLHOUND", "spawn_ravager": "THE RAVAGER", "spawn_warden": "WARDEN JUGGERNAUT",
					"spawn_surgeon": "THE SURGEON", "spawn_incinerator": "INCINERATOR X-09"}
				hud.show_toast("DEV: SPAWNED %s AHEAD" % str(lbl_map.get(action, action.to_upper())))
		"toggle_daylight":
			if world:
				world.set_daylight_mode(not world.daylight_mode)
		"unlock_world":
			if not power_restored:
				on_generator_activated()
			for inter: InteractableObject in world.interactables:
				if inter.kind == InteractableObject.Kind.GENERATOR or inter.kind == InteractableObject.Kind.BREACH_GATE:
					inter.activated = true
					if inter.kind == InteractableObject.Kind.GENERATOR and inter.glow_light:
						inter.glow_light.light_color = Color(0.35, 1.0, 0.45)
						inter.glow_light.light_energy = 1.8
					if inter.kind == InteractableObject.Kind.BREACH_GATE:
						inter.collision_layer = 0
						if inter.gate_visual and is_instance_valid(inter.gate_visual):
							inter.gate_visual.rotation.y = inter.gate_open_yaw
						on_breach_gate_opened(inter.gate_id)
			if hud:
				hud.show_toast("DEV: POWER RESTORED & ALL WING GATES UNLOCKED")
	if hud:
		hud.refresh_dev_menu(player)


func _is_integrated_or_low_gpu() -> bool:
	if _gpu_tier_checked:
		return _is_low_gpu
	_gpu_tier_checked = true
	# Phones and tablets (coarse touch-primary browsers) count as low-GPU whatever they report, "Apple GPU" included
	if OS.has_feature("web") and TouchControls.is_mobile_web():
		_is_low_gpu = true
		return true
	var adapter := gpu_adapter_name().to_lower()
	if adapter.is_empty():
		_is_low_gpu = OS.has_feature("web")
		return _is_low_gpu
	# "angle" is NOT a tier hint: every Chrome / Edge renderer string on Windows is "ANGLE (<vendor>, <gpu>, D3D11)",
	# dedicated RTX / Radeon RX cards included.
	for kw in ["adreno", "uhd", "hd graphics", "iris", "vega", "radeon(tm) graphics", "radeon graphics", "mali",
			"powervr", "swiftshader", "llvmpipe", "softpipe", "microsoft basic", "basic render"]:
		if kw in adapter:
			_is_low_gpu = true
			return true
	# Other Intel parts are integrated, except the Arc discrete cards
	if "intel" in adapter and not (" arc" in adapter):
		_is_low_gpu = true
		return true
	_is_low_gpu = false
	return false


## Real GPU name. On the web RenderingServer reports the masked "WebKit WebGL"; the unmasked renderer string comes
## from WEBGL_debug_renderer_info (falls back to the masked name when the browser withholds it). Queried once.
func gpu_adapter_name() -> String:
	if not _gpu_adapter_cache.is_empty():
		return _gpu_adapter_cache
	var adapter := RenderingServer.get_video_adapter_name()
	if OS.has_feature("web") and ClassDB.class_exists("JavaScriptBridge"):
		var cached: Variant = JavaScriptBridge.eval("String(window.__dcGpuRenderer || '')", true)
		if typeof(cached) == TYPE_STRING and not (cached as String).is_empty():
			adapter = cached
		else:
			var js := ("(function(){try{var c=document.createElement('canvas');var g=c.getContext('webgl2');if(!g){return '';}"
					+ "var e=g.getExtension('WEBGL_debug_renderer_info');var r=e?g.getParameter(e.UNMASKED_RENDERER_WEBGL):'';"
					+ "var l=g.getExtension('WEBGL_lose_context');if(l){l.loseContext();}return String(r||'');}catch(x){return '';}})()")
			var r: Variant = JavaScriptBridge.eval(js, true)
			if typeof(r) == TYPE_STRING and not (r as String).is_empty():
				adapter = r
	_gpu_adapter_cache = adapter
	return adapter


## Picks the starting tier: the browser's real GPU string on the web, FULL (the shipped look) on desktop. Runs behind a
## loading screen, so the render-target knobs apply at once.
func _start_auto_graphics() -> void:
	AutoGraphics.reset()
	if not opt_auto_graphics or deterministic_mode or OS.get_cmdline_user_args().has("--bench"):
		return
	var start := AutoGraphics.start_tier_for(gpu_adapter_name()) if OS.has_feature("web") else AutoGraphics.FULL
	auto_gfx.begin(start)
	AutoGraphics.commit_transition()
	_apply_auto_knobs()


## The live (mid-fight safe) knobs that need pushing; the rest are read where they are used.
func _apply_auto_knobs() -> void:
	if player and player.flashlight:
		player.flashlight.spot_range = AutoGraphics.FLASHLIGHT_REACH * AutoGraphics.reach_scale
	if vfx:
		vfx.apply_auto_caps()


## For black-screen moments only (chapter and airlock transitions): render scale and shadow atlas follow the tier.
func apply_transition_graphics() -> void:
	if AutoGraphics.commit_transition():
		_apply_viewport_perf()


func _update_auto_graphics(delta: float) -> void:
	if not opt_auto_graphics or not game_active or not _warmup_done or bench_mode:
		return
	if auto_gfx.update(delta) != 0:
		_apply_auto_knobs()
		_sync_hud_graphics_state()


func _on_web() -> bool:
	return assume_web_for_tests or OS.has_feature("web")


## `persist` false toggles the governor for this session only (test harnesses), leaving the settings file alone.
func set_auto_graphics(on: bool, persist: bool = true) -> void:
	opt_auto_graphics = on
	if on:
		auto_gfx.begin(AutoGraphics.start_tier_for(gpu_adapter_name()) if _on_web() else AutoGraphics.FULL)
	else:
		AutoGraphics.set_tier(AutoGraphics.FULL) # live knobs only
	_apply_auto_knobs()
	# The render-target knobs (render scale, shadow atlas) wait for a black screen on the web: a WebGL2 framebuffer
	# resize mid-play hitches. Desktop buffers can follow at once.
	if not _on_web():
		apply_transition_graphics()
	if persist:
		_auto_graphics_chosen = true
		_auto_graphics_saved = on
		_save_settings()


func _apply_viewport_perf() -> void:
	var win_vp := get_viewport()
	if win_vp == null or render_vp == null:
		return
	if _warmup_active or _is_web_bg_staged:
		# The warmup renders at 320x180 on purpose; canvas resizes during it are applied once it hands back
		_viewport_perf_pending = true
		return
	_viewport_perf_pending = false
	var win_size := Vector2(win_vp.size)
	if OS.has_feature("web"):
		# The browser canvas can be resized after boot (CSS layout, HiDPI): trust the larger of the two reports so
		# render_vp is never left at the 1280x720 project default
		var ds := Vector2(DisplayServer.window_get_size())
		if ds.x * ds.y > win_size.x * win_size.y:
			win_size = ds
	var low_gpu := _is_integrated_or_low_gpu()
	# Distant meshes drop to coarser LODs sooner on Web or integrated GPUs (identical silhouette, huge vertex savings)
	render_vp.mesh_lod_threshold = 3.8 if OS.has_feature("web") else (2.2 if low_gpu else 1.5)
	render_vp.use_occlusion_culling = not OS.has_feature("web")
	var is_web_or_compat := OS.has_feature("web") or RenderingServer.get_current_rendering_method() == "gl_compatibility"
	if deterministic_mode:
		render_vp.positional_shadow_atlas_size = 2048 if is_web_or_compat else 4096
		render_vp.size = win_vp.size
		_set_post_web_fxaa()
		render_vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		render_vp.scaling_3d_scale = 1.0
		render_vp.use_taa = false
		render_vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		if world:
			world.set_quality_preset(2)
		_sync_hud_graphics_state()
		return

	var atlas := 768 if (OS.has_feature("web") and low_gpu) else (2048 if (is_web_or_compat or quality_preset < 2 or low_gpu) else 4096)
	var target_atlas := mini(atlas, AutoGraphics.atlas_cap)
	if render_vp.positional_shadow_atlas_size != target_atlas:
		render_vp.positional_shadow_atlas_size = target_atlas
	_last_applied_vp_win_size = Vector2i(int(win_size.x), int(win_size.y))
	if is_web_or_compat:
		# Cap internal height cleanly so HiDPI/4K & budget laptops (Asus VivoBook / Intel UHD) stay smooth & low-VRAM;
		# RCAS keeps the lens center razor-sharp!
		var base_cap := (720.0 if low_gpu else 960.0) if quality_preset == 0 else ((900.0 if low_gpu else 1152.0) if quality_preset == 1 else 1440.0)
		var manual_sc: float = _drs_web_scale if RES_SCALE_VALS[res_scale_idx] < 0.0 else float(RES_SCALE_VALS[res_scale_idx])
		var tier_sc := AutoGraphics.render_scale if RES_SCALE_VALS[res_scale_idx] < 0.0 else 1.0
		var web_ratio := clampf((base_cap * manual_sc * tier_sc) / maxf(win_size.y, 1.0), 0.1, 1.0)
		var target_vp_sz := Vector2i(maxi(320, int(round(win_size.x * web_ratio))), maxi(180, int(round(win_size.y * web_ratio))))
		if render_vp.size != target_vp_sz:
			render_vp.size = target_vp_sz
		render_vp.use_taa = false
		render_vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		render_vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		render_vp.scaling_3d_scale = 1.0 # Single-pass sampling via post_rect; avoids double-bilinear blur!
		var target_msaa := Viewport.MSAA_DISABLED
		if upscaler_mode_idx == 1 or (upscaler_mode_idx == 0 and quality_preset >= 2):
			target_msaa = Viewport.MSAA_4X
		elif upscaler_mode_idx == 2 or (upscaler_mode_idx == 0 and quality_preset == 1 and not low_gpu):
			target_msaa = Viewport.MSAA_2X
		if render_vp.msaa_3d != target_msaa:
			render_vp.msaa_3d = target_msaa
		_set_post_web_fxaa()
		if world and _last_applied_quality != quality_preset:
			_last_applied_quality = quality_preset
			world.set_quality_preset(quality_preset)
		_sync_hud_graphics_state()
		return

	var os_name := OS.get_name()
	var cap_h := (1080.0 if quality_preset == 0 else (1200.0 if quality_preset == 1 else 1600.0)) if os_name == "macOS" else (1080.0 if quality_preset == 0 else (1200.0 if quality_preset == 1 else 1440.0))
	var vp_ratio := clampf(cap_h / maxf(win_size.y, 1.0), 0.1, 1.0)
	render_vp.size = Vector2i(maxi(320, int(round(win_size.x * vp_ratio))), maxi(180, int(round(win_size.y * vp_ratio))))
	var h := float(render_vp.size.y)
	if os_name == "macOS":
		render_vp.use_taa = false
		var target_scale := 0.76 if quality_preset == 0 else (0.84 if quality_preset == 1 else 0.90)
		var target_mode := Viewport.SCALING_3D_MODE_METALFX_SPATIAL if quality_preset <= 1 else Viewport.SCALING_3D_MODE_METALFX_TEMPORAL
		if upscaler_mode_idx == 1:
			target_mode = Viewport.SCALING_3D_MODE_METALFX_TEMPORAL
		elif upscaler_mode_idx == 2:
			target_mode = Viewport.SCALING_3D_MODE_METALFX_SPATIAL
		elif upscaler_mode_idx == 3:
			target_mode = Viewport.SCALING_3D_MODE_BILINEAR
			target_scale = 1.0
		if RES_SCALE_VALS[res_scale_idx] > 0.0:
			target_scale = RES_SCALE_VALS[res_scale_idx]
		else:
			target_scale = maxf(DRS_MIN_SCALE, target_scale * AutoGraphics.render_scale)
			_drs_scale = clampf(_drs_scale, DRS_MIN_SCALE, target_scale) if _warmup_done else target_scale
			target_scale = _drs_scale
		render_vp.scaling_3d_mode = target_mode
		render_vp.scaling_3d_scale = target_scale
		render_vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if (target_mode == Viewport.SCALING_3D_MODE_METALFX_SPATIAL and quality_preset >= 1) else Viewport.SCREEN_SPACE_AA_DISABLED
	else:
		render_vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		if h >= 640.0 or upscaler_mode_idx > 0:
			if upscaler_mode_idx == 3:
				render_vp.use_taa = false
				render_vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
				render_vp.scaling_3d_scale = 1.0
			elif upscaler_mode_idx == 2 or (upscaler_mode_idx == 0 and quality_preset == 0):
				render_vp.use_taa = true
				render_vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
				render_vp.fsr_sharpness = 0.20
				var base_p := 0.72 if low_gpu else 0.78
				render_vp.scaling_3d_scale = base_p if RES_SCALE_VALS[res_scale_idx] < 0.0 else RES_SCALE_VALS[res_scale_idx]
			else:
				# AAA FSR 2.2 temporal reconstruction at all desktop resolutions >= 640p (crisp AA + huge GPU savings!)
				render_vp.use_taa = false
				render_vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
				render_vp.fsr_sharpness = 0.22
				var def_sc := (0.72 if low_gpu else 0.80) if quality_preset == 1 else (0.80 if low_gpu else 0.88)
				def_sc = maxf(DRS_MIN_SCALE, def_sc * AutoGraphics.render_scale)
				if RES_SCALE_VALS[res_scale_idx] < 0.0:
					if not _warmup_done:
						_drs_scale = def_sc
					render_vp.scaling_3d_scale = clampf(_drs_scale, DRS_MIN_SCALE, def_sc)
				else:
					render_vp.scaling_3d_scale = RES_SCALE_VALS[res_scale_idx]
		else:
			render_vp.use_taa = false
			render_vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			render_vp.scaling_3d_scale = 1.0 if RES_SCALE_VALS[res_scale_idx] < 0.0 else RES_SCALE_VALS[res_scale_idx]
	if world:
		world.set_quality_preset(quality_preset)
	_sync_post_sharpen()
	_sync_hud_graphics_state()


## Dynamic-resolution floor for the desktop temporal upscalers. 0.62 left FSR 2 reconstructing a 1600 px frame from
## under 1000 px: brick courses and floorboards broke into blocks that the lens sharpen then outlined.
const DRS_MIN_SCALE := 0.70


## The post pass micro-sharpens the lens centre. On an upscaled frame that amplifies the reconstruction blocks, so the
## sharpen eases off below 0.85 render scale (full at >= 0.85, 45 % at the 0.70 floor). Desktop Forward+ only.
func _sync_post_sharpen() -> void:
	if hud == null or hud.post_mat == null or render_vp == null:
		return
	if OS.has_feature("web") or RenderingServer.get_current_rendering_method() == "gl_compatibility":
		return
	var sc := render_vp.scaling_3d_scale
	hud.post_mat.set_shader_parameter("sharpen_strength", 0.36 * lerpf(0.45, 1.0, smoothstep(DRS_MIN_SCALE, 0.85, sc)))


func _update_dynamic_resolution(delta: float) -> void:
	if deterministic_mode or bench_mode or not _warmup_done or res_scale_idx != 0 or render_vp == null:
		return
	var frame_ms := clampf(delta * 1000.0, 4.0, 120.0)
	_drs_ms_ema = lerpf(_drs_ms_ema, frame_ms, 0.08)
	_drs_timer += delta
	if _drs_timer < 0.55:
		return
	_drs_timer = 0.0
	var is_web_or_compat := OS.has_feature("web") or RenderingServer.get_current_rendering_method() == "gl_compatibility"
	if is_web_or_compat:
		# Resizing render_vp reallocates its (MSAA) WebGL2 framebuffers, a 30-120 ms hitch each time, so the size is
		# locked during play. Only a sustained overload (average > 35 ms for 4 s) steps it down one bucket, at most
		# once every 10 s; it never climbs back mid-session.
		# The campaign's governor owns render size on the web (it only moves behind a black screen)
		if campaign and opt_auto_graphics and _on_web():
			return
		_drs_web_cooldown = maxf(0.0, _drs_web_cooldown - 0.55)
		_drs_web_over_s = _drs_web_over_s + 0.55 if _drs_ms_ema > 35.0 else 0.0
		if _drs_web_over_s >= 4.0 and _drs_web_cooldown <= 0.0 and _drs_web_bucket < WEB_DRS_BUCKETS.size() - 1:
			_drs_web_bucket += 1
			_drs_web_scale = WEB_DRS_BUCKETS[_drs_web_bucket]
			_drs_web_over_s = 0.0
			_drs_web_cooldown = 10.0
			_apply_viewport_perf()
		return
	var max_sc := maxf(DRS_MIN_SCALE, (0.82 if quality_preset <= 1 else 0.90) * AutoGraphics.render_scale)
	var min_sc := DRS_MIN_SCALE
	var want_sc := _drs_scale
	if _drs_ms_ema > 19.5 and want_sc > min_sc:
		want_sc = maxf(min_sc, want_sc - 0.04)
	elif _drs_ms_ema < 14.0 and want_sc < max_sc:
		want_sc = minf(max_sc, want_sc + 0.03)
	if absf(want_sc - _drs_scale) >= 0.025:
		_drs_scale = want_sc
		render_vp.scaling_3d_scale = _drs_scale
		_sync_post_sharpen()


## Compatibility / WebGL2 post pass: FXAA only when no hardware MSAA resolved the frame, otherwise RCAS sharpening
## alone (blurring MSAA'd pixels with 9 more taps would just soften them). Forward+ ignores the uniform.
func _set_post_web_fxaa() -> void:
	if hud == null or hud.post_mat == null or render_vp == null:
		return
	hud.post_mat.set_shader_parameter("web_fxaa_enabled", 1.0 if render_vp.msaa_3d == Viewport.MSAA_DISABLED else 0.0)


## Browsers often size the canvas after the first frames (CSS layout, devicePixelRatio, fullscreen), sometimes
## without a size_changed the engine sees in time. Re-run the viewport sizing ONLY if the window size actually changed!
func _web_canvas_resize_rechecks() -> void:
	if not OS.has_feature("web"):
		return
	var tree := get_tree()
	await tree.process_frame
	_apply_viewport_perf()
	for wait_s in [0.5, 1.5, 4.0]:
		await tree.create_timer(wait_s, true).timeout
		if render_vp == null or not is_instance_valid(render_vp) or get_viewport() == null:
			return
		var cur_sz := Vector2i(get_viewport().size)
		var ds_sz := DisplayServer.window_get_size()
		if ds_sz.x * ds_sz.y > cur_sz.x * cur_sz.y:
			cur_sz = ds_sz
		if cur_sz != _last_applied_vp_win_size:
			_apply_viewport_perf()


func request_attack_token(z: ZombieAI) -> bool:
	var i := _active_attackers.size() - 1
	while i >= 0:
		var a: ZombieAI = _active_attackers[i]
		if not is_instance_valid(a) or a.dead or (a.state != ZombieAI.State.WINDUP and a.state != ZombieAI.State.STRIKE and a.state != ZombieAI.State.RECOVER and a.state != ZombieAI.State.GRAB and a.state != ZombieAI.State.SPECIAL and a.state != ZombieAI.State.CHARGE and a.state != ZombieAI.State.LEAP):
			_active_attackers.remove_at(i)
		i -= 1
	if z in _active_attackers:
		return true
	if _active_attackers.size() < MAX_ATTACKERS:
		_active_attackers.append(z)
		return true
	return false


func release_attack_token(z: ZombieAI) -> void:
	_active_attackers.erase(z)


func start_game() -> void:
	if OS.has_feature("web") and campaign != null and (not WebPackManager.is_mounted("ch1") or _bg_boot_active or not _web_ch1_shaders_warmed):
		if _web_starting_ch1:
			return
		_web_starting_ch1 = true
		_web_prepare_and_start_ch1()
		return
	_start_game_immediate()


func _web_prepare_and_start_ch1() -> void:
	var tree := get_tree()
	if tree == null or not is_inside_tree():
		_web_starting_ch1 = false
		return
	if hud:
		hud.reset_loading_progress("LOADING CHAPTER 1...", 0.04, 1, "STREAMING SECTOR ARCHIVE")
	await tree.process_frame
	if not is_inside_tree():
		_web_starting_ch1 = false
		return
	if not WebPackManager.is_mounted("ch1"):
		var ok := await WebPackManager.ensure_pack(tree, "ch1", func(f: float, det: String) -> void:
			if hud:
				hud.set_loading_status("LOADING CHAPTER 1... %d%%" % int(round(f * 100.0)), 0.05 + f * 0.48, 1, det))
		if not is_inside_tree():
			_web_starting_ch1 = false
			return
		if not ok:
			_web_starting_ch1 = false
			if hud:
				if hud.loading_overlay:
					hud.loading_overlay.visible = false
				hud.show_toast("FAILED TO STREAM CHAPTER 1 — CHECK CONNECTION", 4.5)
			return
	# Advance all remaining Ch1 build / asset / audio / deep-sector steps asynchronously with live bar updates
	if _bg_boot_active:
		if _bg_boot_stage < 0:
			_bg_boot_stage = 0
			_bg_boot_sub = 0
		var guard := 0
		while _bg_boot_active and _bg_boot_stage < 13 and guard < 240:
			_tick_desktop_bg_boot()
			guard += 1
			if hud:
				var p_step := 0.54 + clampf(float(_bg_boot_stage) / 13.0, 0.0, 1.0) * 0.30
				hud.set_loading_status("PREPARING SUB-LEVEL ZERO...", p_step, 2, "SECTOR GEOMETRY, RIGS & AUDIO")
			await tree.process_frame
			if not is_inside_tree():
				_web_starting_ch1 = false
				return
		_bg_boot_active = false
	if not _web_ch1_shaders_warmed and campaign != null:
		await campaign.run_web_ch1_fast_warmup(func(f: float, det: String) -> void:
			if hud:
				hud.set_loading_status("WARMING WEBGL2 OPTICS...", 0.85 + f * 0.14, 4, det))
		_web_ch1_shaders_warmed = true
	if not is_inside_tree():
		_web_starting_ch1 = false
		return
	WebPackManager.start_background_prefetch("ch2_5")
	if hud:
		await hud.finish_loading_overlay()
	_web_starting_ch1 = false
	_start_game_immediate()


func _start_game_immediate() -> void:
	_finish_desktop_bg_boot_now()
	if player and player.has_method("align_web_title_spot_guard"):
		player.align_web_title_spot_guard(false)
	get_tree().paused = false
	game_active = true
	if world and world.daylight_mode:
		world.set_daylight_mode(false)
	if ambient_audio and not ambient_audio.playing:
		ambient_audio.play()
	hud.title_panel.visible = false
	if hud.defeat_panel:
		hud.defeat_panel.visible = false
	if player.weapon_rig_holder:
		player.weapon_rig_holder.visible = true
	player.head.rotation.x = 0.0
	if hud.settings_panel: hud.settings_panel.visible = false
	if hud.inventory_panel: hud.inventory_panel.visible = false
	if hud.dev_panel: hud.dev_panel.visible = false
	if hud.feedback_panel: hud.feedback_panel.visible = false
	player.input_enabled = true
	capture_pointer()
	run_time = 0.0
	points_earned = 0
	if hud.victory_panel: hud.victory_panel.visible = false
	if campaign:
		campaign.begin_chapter()
	else:
		_start_wave(1)
		if not TouchControls.active: # keyboard-only start hints
			hud.show_toast("[I] LOADOUT    [G] GRENADE    [V] MELEE    [ESC] PAUSE", 6.0)
	_maybe_play_boot()


func start_game_daylight() -> void:
	if campaign:
		start_game() # there is no daylight under Fort Blackwood
		return
	get_tree().paused = false
	game_active = true
	if world:
		world.set_daylight_mode(true)
	if player:
		player.global_position = Vector3(0.0, 0.05, -36.5)
		player.yaw = 0.0
		player.pitch = 0.0
		player.rotation.y = 0.0
		player.head.rotation = Vector3.ZERO
		if player.flashlight_on:
			player.toggle_flashlight()
		if world:
			world.update_zone_culling(player.camera)
	if ambient_audio and not ambient_audio.playing:
		ambient_audio.play()
	hud.title_panel.visible = false
	if hud.defeat_panel:
		hud.defeat_panel.visible = false
	if player.weapon_rig_holder:
		player.weapon_rig_holder.visible = true
	player.head.rotation.x = 0.0
	if hud.settings_panel: hud.settings_panel.visible = false
	if hud.inventory_panel: hud.inventory_panel.visible = false
	if hud.dev_panel: hud.dev_panel.visible = false
	if hud.feedback_panel: hud.feedback_panel.visible = false
	player.input_enabled = true
	capture_pointer()
	run_time = 0.0
	points_earned = 0
	if hud.victory_panel: hud.victory_panel.visible = false
	_start_wave(1)
	hud.show_toast("WINTER DAYLIGHT — [F9] TOGGLES NIGHT", 5.0)
	_maybe_play_boot()


func restart_game() -> void:
	if zombies_root == null or player == null or world == null:
		return
	_finish_desktop_bg_boot_now()
	var keep_daylight := world.daylight_mode
	get_tree().paused = false
	_reset_run_state()
	if keep_daylight:
		start_game_daylight()
	else:
		start_game()


## Pointer lock for mouse look. The touch layer looks by dragging and never captures (a captured pointer would hide
## the emulated cursor that drives the menus).
func capture_pointer() -> void:
	if TouchControls.active:
		return
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _unhandled_input(event: InputEvent) -> void:
	if deterministic_mode or _is_web_bg_staged:
		return
	# Touch-to-mouse emulation (device -1) only exists to drive the GUI; gameplay reads touch through TouchControls.
	# Menus take their input in the GUI pass before this point, so they are never blocked.
	if TouchControls.active and event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if world == null or player == null or (hud != null and hud.is_loading_active()):
		return
	if hud != null and hud.victory_panel != null and hud.victory_panel.visible:
		return
	var any_overlay := _is_any_overlay_open()
	var inv_open := (hud != null and hud.inventory_panel != null and hud.inventory_panel.visible)
	var dev_open := (hud != null and hud.dev_panel != null and hud.dev_panel.visible)
	# While a report is being written (or any text field has focus) the keyboard belongs to the text box: no
	# I / ` / F3 / F8 / F9 / movement / weapon hotkeys. ESC is the only key that acts, and it closes the panel.
	var fb_open := (hud != null and hud.feedback_panel != null and hud.feedback_panel.visible)
	var focus_owner := get_viewport().gui_get_focus_owner()
	var typing := focus_owner is TextEdit or focus_owner is LineEdit
	if (fb_open or typing) and event is InputEventKey:
		if event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
			if typing:
				focus_owner.release_focus()
			if any_overlay:
				_close_all_overlays()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if feedback and feedback.is_recording() and (event.physical_keycode == KEY_F9 or event.physical_keycode == KEY_ESCAPE):
			# F9 / ESC end a live feedback recording and reopen the report with the clip attached. On the web the
			# browser eats the first ESC to release pointer lock; the second ESC, F9 or the HUD STOP REC button work.
			_stop_feedback_recording()
			return
		if event.physical_keycode == KEY_F3 and hud and hud.perf_label and render_vp:
			hud.perf_label.visible = not hud.perf_label.visible
			RenderingServer.viewport_set_measure_render_time(render_vp.get_viewport_rid(), hud.perf_label.visible)
			_sync_hud_graphics_state()
		elif event.physical_keycode == KEY_F8:
			quality_preset = (quality_preset + 1) % QUALITY_NAMES.size()
			upscaler_mode_idx = 0
			res_scale_idx = 0
			_apply_viewport_perf()
			if hud:
				hud.show_toast("GRAPHICS PRESET: %s" % QUALITY_NAMES[quality_preset])
		elif event.physical_keycode == KEY_F9 and world and campaign == null:
			world.set_daylight_mode(not world.daylight_mode)
			if hud:
				hud.show_toast("LIGHTING: %s [F9]" % ("WINTER DAYLIGHT" if world.daylight_mode else "BLACKOUT NIGHT"))
		elif event.physical_keycode == KEY_I and game_active and player and not player.dead:
			if inv_open:
				_close_all_overlays()
			else:
				_open_overlay("inventory")
			return
		elif event.physical_keycode == KEY_QUOTELEFT and game_active and player and not player.dead:
			if dev_open:
				_close_all_overlays()
			else:
				_open_overlay("dev")
			return
		elif event.physical_keycode == KEY_ESCAPE:
			if any_overlay:
				_close_all_overlays()
				return
			elif hud:
				hud.ensure_secondary_panels()
				if hud.settings_panel:
					# Grab the clean gameplay frame before the pause overlay is drawn (Report Feedback screenshot)
					if feedback:
						if game_active and not OS.has_feature("web"):
							feedback.capture_pre_pause()
						elif game_active:
							# WebGL2: a full-window glReadPixels on every ESC stalls the GPU pipeline. The report screenshot
							# is taken from the world view only when REPORT FEEDBACK is actually opened.
							feedback.invalidate_pre_pause()
						else:
							# Title / defeat screen: no gameplay frame to keep, the screenshot falls back to the clean world view
							feedback.invalidate_pre_pause()
					_open_overlay("settings")
					return
	elif event is InputEventMouseButton and event.pressed and game_active and not player.dead:
		if any_overlay or (hud and hud.title_panel.visible):
			return
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			capture_pointer()
	if not any_overlay and not get_tree().paused and player and is_instance_valid(player):
		player._unhandled_input(event)


func _start_wave(w: int) -> void:
	wave = w
	if w == 1:
		zombies_to_spawn = 8
		spawn_timer = 2.4
	elif w == 2:
		zombies_to_spawn = 13
		spawn_timer = 1.4
	else:
		zombies_to_spawn = mini(8 + w * 3 + maxi(0, w - 6) * 2, 90)
		spawn_timer = 1.1
	wave_total = zombies_to_spawn
	_wave_kills = 0
	_wave_intro_done.clear()
	if feedback:
		feedback.log_event("WAVE %02d STARTED (%d HOSTILES)" % [w, zombies_to_spawn])
	if hud and game_active and not deterministic_mode:
		var sub := "CLEAR THE ASYLUM"
		if w == 2:
			sub = "SPITTERS, BLOATERS - AND A BUTCHER"
		elif w == 3:
			sub = "RUNNERS, HELLHOUNDS, SIEGE BRUTE"
		elif w == 4:
			sub = "RIOT SHIELDS AND A BRUISER ON THE FLOOR"
		elif w > 4:
			sub = "%d HOSTILES" % zombies_to_spawn
		var bp := _boss_plan_for_wave(w)
		if not bp.is_empty() and w % EXTRACTION_AUTO_WAVE != 0:
			sub = "%s  ·  %s INBOUND" % [sub, _boss_titles(bp)]
		hud.show_banner("WAVE %02d" % w, sub, Color(0.95, 0.30, 0.24), 3.4)
		hud.play_ui("wave_start")
	# Every 5th wave with the lights back on opens an extraction window: evac chopper + alternating / escalating bosses.
	# Surviving it offers EXTRACT (victory) or PUSH DEEPER (endless, next window 5 waves on).
	if w >= EXTRACTION_AUTO_WAVE and w % EXTRACTION_AUTO_WAVE == 0 and w >= _next_extraction_wave and extraction_done:
		extraction_done = false # the radio channel re-opens for the new window
	if w >= EXTRACTION_AUTO_WAVE and w % EXTRACTION_AUTO_WAVE == 0 and game_active and not deterministic_mode and power_restored and not extraction_active and not extraction_done:
		call_deferred("start_extraction")
	elif game_active and not deterministic_mode and w % EXTRACTION_AUTO_WAVE != 0:
		for arche in _boss_plan_for_wave(w):
			call_deferred("_spawn_boss", str(arche))
	_schedule_wave_events(w)


func _pick_fair_spawn_point() -> Dictionary:
	var pts := world.spawn_points
	if pts.is_empty():
		return {"ok": false}
	var ppos := player.global_position
	# Deadline Mall: once its gate has registered the mall spawns, a player inside the plaza is hunted from the mall's own
	# entrances and upper walkways instead of the asylum grounds
	var mall_pts := _active_mall_spawns()
	var in_mall := false
	if mall_pts.size() >= 3 and ppos.distance_to(_mall_centroid) < 44.0:
		in_mall = true
		pts = mall_pts
	var cam := player.camera
	# The world SubViewport uses its own copy of World3D, so physics must be queried through a node inside it
	var space := world.get_world_3d().direct_space_state if world.is_inside_tree() else null
	var in_morgue := (ppos.x < -18.4 and ppos.z > -56.6 and ppos.z < -40.4) or world.in_biolab_wing(ppos)
	# Deep north forest (behind the Sawmill gate): open ground, so spawns come from further out in the tree line
	var deep_forest := ppos.z < -112.0 or (ppos.z < -66.0 and absf(ppos.x) > 30.0)
	var in_building := world.has_method("is_inside_building") and world.is_inside_building(ppos)
	var min_d := 10.5 if (ppos.z > -27.0 or in_morgue) else (12.0 if in_building else (16.0 if deep_forest else 14.0))
	var max_d := 58.0 if deep_forest else 46.0
	var sweet_lo := 18.0 if deep_forest else 13.0
	var sweet_hi := 34.0 if deep_forest else 25.0
	if in_mall:
		min_d = 9.0
		max_d = 48.0
		sweet_lo = 12.0
		sweet_hi = 28.0
	var cands: Array[Dictionary] = []

	for idx in range(pts.size()):
		var sp: Vector3 = pts[idx]
		var d := ppos.distance_to(sp)
		if d < min_d or d > max_d:
			continue
		var occupied := false
		for z in zombies_root.get_children():
			if z is ZombieAI and not z.dead and z.global_position.distance_to(sp) < 2.2:
				occupied = true
				break
		if occupied:
			continue

		var visible_in_los := false
		if cam and cam.is_position_in_frustum(sp + Vector3(0, 1.25, 0)):
			if space:
				var q := PhysicsRayQueryParameters3D.create(cam.global_position, sp + Vector3(0, 1.25, 0), 1)
				if not space.intersect_ray(q):
					visible_in_los = true
			else:
				visible_in_los = true

		# Prefer out-of-FOV / occluded, 13-25m distance, and not recently used!
		var score := 100.0
		if visible_in_los:
			score -= 90.0
		if d >= sweet_lo and d <= sweet_hi:
			score += 25.0
		else:
			score -= absf(d - (sweet_lo + sweet_hi) * 0.5) * 1.4
		if idx in _recent_spawns:
			score -= 35.0
		score += randf_range(-6.0, 6.0)
		cands.append({"idx": idx, "pos": sp, "score": score, "visible": visible_in_los})

	if cands.is_empty():
		return {"ok": false}
	# Strictly prefer occluded/out-of-FOV spawns so zombies never pop in on screen!
	var hidden_cands: Array[Dictionary] = []
	for c: Dictionary in cands:
		if not bool(c["visible"]):
			hidden_cands.append(c)
	var use_cands: Array[Dictionary] = hidden_cands if not hidden_cands.is_empty() else cands
	use_cands.sort_custom(func(a, b): return a["score"] > b["score"])
	var pick_pool := mini(3, use_cands.size())
	var chosen: Dictionary = use_cands[randi() % pick_pool]
	_recent_spawns.append(int(chosen["idx"]))
	if _recent_spawns.size() > 3:
		_recent_spawns.pop_front()
	var sp_pos: Vector3 = chosen["pos"]
	var face_yaw := atan2(ppos.x - sp_pos.x, ppos.z - sp_pos.z)
	return {"ok": true, "pos": sp_pos, "yaw": face_yaw}


func relocate_stuck_zombie(z: ZombieAI) -> void:
	if z == null or not is_instance_valid(z) or z.dead or player == null:
		return
	var pick := _pick_fair_spawn_point()
	if pick.get("ok", false):
		z.global_position = pick["pos"]
		z.rotation.y = float(pick.get("yaw", 0.0))
		z.velocity = Vector3.ZERO


func spawn_zombie_at(pos: Vector3, variant: ZombieAI.Variant, yaw_rad := 0.0, with_cue := false) -> ZombieAI:
	var z := ZombieAI.new()
	z.variant = variant
	z.target = player
	zombies_root.add_child(z)
	if game_active and z.has_method("apply_wave_scaling"):
		z.apply_wave_scaling(wave) # wave 3+: +10%/wave to wave 8, +14%/wave after, capped; slightly faster aggression
	if game_active and with_cue and hud and not _hint_shown.has(variant) and THREAT_HINTS.has(variant):
		_hint_shown[variant] = true
		hud.show_toast(str(THREAT_HINTS[variant]), 6.5)
	z.global_position = pos
	z.rotation.y = yaw_rad
	z.died.connect(_on_zombie_died)
	if with_cue:
		z.enter_spawn_cue(0.95)
	return z


func clear_zombies() -> void:
	_active_attackers.clear()
	if combat:
		combat.clear_all()
	for c in zombies_root.get_children():
		c.queue_free()


func get_living_zombies() -> int:
	var n := 0
	for z in ZombieAI._all_zombies:
		if is_instance_valid(z) and not z.dead:
			n += 1
	return n


func add_points(delta_pts: int) -> void:
	if campaign and delta_pts > 0:
		return # the story campaign keeps no score: no hit, weak-spot, salvage or boss pay-outs
	points = max(0, points + delta_pts)
	if delta_pts > 0:
		points_earned += delta_pts
	elif delta_pts < 0 and hud and game_active:
		hud.push_points(delta_pts, "")
		hud.play_ui("ui_buy")


func on_generator_activated() -> void:
	var first_restore := not power_restored
	if hud and game_active and first_restore:
		hud.show_banner("AUXILIARY POWER RESTORED", "BOILER & MORGUE ONLINE  ·  EXTRACTION RADIO ARMED", Color(0.56, 0.90, 0.62), 3.6)
		hud.push_points(200, "GENERATOR")
	power_restored = true
	if feedback and first_restore:
		feedback.log_event("POWER RESTORED")
	world.set_asylum_power(true)
	if first_restore and game_active and not deterministic_mode:
		_play_power_surge()
	for inter: InteractableObject in world.interactables:
		if is_instance_valid(inter) and inter.kind == InteractableObject.Kind.UPGRADE_BENCH:
			inter.activated = true
		elif is_instance_valid(inter) and inter.kind == InteractableObject.Kind.PERK:
			inter.set_powered(true)
	add_points(200)


## Bodycam sector call-outs for the West Bio-Containment wing: a banner the first time each sector is entered
## (then at most once a minute), driven by WorldBuilder.zone_name_at()
const SECTOR_BANNERS := {
	"Bio-Containment Airlock": ["BIO-CONTAINMENT WING", "DECONTAMINATION AIRLOCK  B-2"],
	"Bio-Containment Wing": ["BIO-CONTAINMENT WING", "CENTRAL SPECIMEN VAULT"],
	"Surgical Observation Deck": ["SURGICAL OBSERVATION", "OBSERVATION CATWALK  ·  LEVEL 2"],
	"Bio-Lab Transfer Corridor": ["BIO-LAB TRANSFER CORRIDOR", "QUARANTINE MORGUE AHEAD"],
}
var _sector_t: float = 0.0
var _sector_last: String = ""
var _sector_shown: Dictionary = {}


func _update_sector_banner(delta: float) -> void:
	_sector_t -= delta
	if _sector_t > 0.0 or world == null or player == null or hud == null:
		return
	_sector_t = 0.25
	var zn: String = world.zone_name_at(player.global_position)
	if zn == _sector_last:
		return
	_sector_last = zn
	if not SECTOR_BANNERS.has(zn):
		return
	if _sector_shown.has(zn) and run_time - float(_sector_shown[zn]) < 60.0:
		return
	_sector_shown[zn] = run_time
	var lines: Array = SECTOR_BANNERS[zn]
	hud.show_banner(str(lines[0]), str(lines[1]), Color(0.45, 0.95, 0.88), 2.6)


func on_sawmill_gate_opened() -> void:
	on_breach_gate_opened("sawmill")


func on_breach_gate_opened(gate_id: String) -> void:
	if world == null:
		return
	if feedback:
		feedback.log_event("GATE OPENED: %s" % gate_id.to_upper())
	if gate_id == "boiler":
		if world.boiler_gate_open:
			return
		world.boiler_gate_open = true
		for sp: Vector3 in world.boiler_spawn_points:
			if not (sp in world.spawn_points):
				world.spawn_points.append(sp)
	elif gate_id == "morgue":
		if world.morgue_gate_open:
			return
		world.morgue_gate_open = true
		for sp: Vector3 in world.morgue_spawn_points:
			if not (sp in world.spawn_points):
				world.spawn_points.append(sp)
	elif gate_id == "biolab":
		if world.biolab_gate_open:
			return
		world.biolab_gate_open = true
		for sp: Vector3 in world.biolab_spawn_points:
			if not (sp in world.spawn_points):
				world.spawn_points.append(sp)
		if hud and game_active:
			hud.show_banner("BIO-CONTAINMENT WING BREACHED", "DECON AIRLOCK B-2  ·  SPECIMEN VAULT  ·  OBSERVATION DECK", Color(0.45, 0.95, 0.88), 3.8)
	elif gate_id == "biolab_morgue":
		if world.biolab_morgue_gate_open:
			return
		world.biolab_morgue_gate_open = true
		if hud and game_active:
			hud.show_banner("MORGUE TRANSFER GATE OPEN", "LOBBY  ·  BIO-LAB  ·  MORGUE  ·  COURTYARD LOOP", Color(0.45, 0.95, 0.88), 3.4)
	else:
		if world.sawmill_gate_open:
			return
		world.sawmill_gate_open = true
		for sp: Vector3 in world.sawmill_spawn_points:
			if not (sp in world.spawn_points):
				world.spawn_points.append(sp)


func _on_hit_confirmed(is_headshot: bool, killed: bool) -> void:
	hud.show_hit(is_headshot, killed)
	if not killed:
		add_points(10)


func _on_zombie_died(z: ZombieAI, was_headshot: bool) -> void:
	release_attack_token(z)
	if campaign:
		# No Horde pay-outs, kill chains, contracts, mastery or drops: the chapter decides what a death means
		campaign.on_zombie_died(z, was_headshot, z.death_cause)
		if z.is_boss and extraction_active and game_active:
			_update_extraction(0.0)
		return
	if z.is_boss and z != warden and not _boss_paid.has(z.get_instance_id()):
		_boss_paid[z.get_instance_id()] = true
		var bonus := _boss_bonus(z.boss_archetype)
		add_points(bonus)
		if hud:
			hud.push_points(bonus, "%s DOWN" % z.variant_label())
			hud.show_banner("%s DOWN" % z.variant_label(), "+%d PTS" % bonus, Color(0.96, 0.76, 0.34), 3.0)
	if z.is_boss and extraction_active and game_active:
		# A boss kill settles the extraction on the spot (lead pay-out, and victory once the countdown is out) instead
		# of waiting for the next _process tick, which a pause / deterministic frame could skip
		_update_extraction(0.0)
	kills += 1
	_wave_kills += 1
	if was_headshot:
		headshots += 1
	# Kill pay-out by enemy type, a precision bonus, and a short chain bonus for kills in quick succession
	var pts := z.kill_points + (50 if was_headshot else 0)
	add_points(pts)
	if feedback:
		feedback.log_event("KILLED %s%s" % [z.variant_label(), " (HEADSHOT)" if was_headshot else ""])
	_kill_chain = (_kill_chain + 1) if _kill_chain_timer > 0.0 else 1
	_kill_chain_timer = 2.6
	if hud and game_active:
		var lbl := z.variant_label() if z.kill_points > 100 else ""
		if was_headshot:
			lbl = ("HEADSHOT  " + lbl).strip_edges()
		hud.push_points(pts, lbl)
		if _kill_chain >= 3:
			var bonus := 25 * (_kill_chain - 2)
			add_points(bonus)
			hud.push_points(bonus, "%d× CHAIN" % _kill_chain)
		if blackout_t > 0.0:
			var bo := int(round(float(pts) * 0.5))
			add_points(bo)
			hud.push_points(bo, "BLACKOUT +50%")
	_on_kill_systems(z, was_headshot)
	if game_active and player and not player.dead:
		_maybe_spawn_drop(z)


func _on_player_died() -> void:
	game_active = false
	if feedback:
		feedback.log_event("PLAYER DOWN - %s" % (player.last_hit_by if player.last_hit_by != "" else "THE INFECTED"))
		if feedback.is_recording():
			# Keep the death on tape but do not throw the report modal over the defeat screen
			_fb_open_on_finish = false
			feedback.stop_live_recording(false)
	if extraction_active:
		extraction_active = false
		_stop_evac_fx()
	if campaign:
		if player.sfx_heart and player.sfx_heart.playing:
			player.sfx_heart.stop()
		campaign.on_player_died() # its own debrief or checkpoint reload; Horde wave records are not touched
		return
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	var new_best := wave > best_wave or (wave == best_wave and kills > best_kills)
	if new_best and not deterministic_mode:
		best_wave = wave
		best_kills = kills
		_save_settings()
	hud.show_defeat({
		"wave": wave, "kills": kills, "headshots": headshots,
		"hs_pct": int(round(100.0 * float(headshots) / float(maxi(kills, 1)))),
		"accuracy": int(round(100.0 * float(player.shots_hit) / float(maxi(player.shots_fired, 1)))),
		"earned": points_earned, "time": _format_time(run_time),
		"damage_taken": int(player.damage_taken_total), "killer": player.last_hit_by if player.last_hit_by != "" else "THE INFECTED",
		"new_best": new_best,
	})
	if player.sfx_heart and player.sfx_heart.playing:
		player.sfx_heart.stop()


func _process(delta: float) -> void:
	if world == null or player == null or hud == null:
		return
	if _is_web_bg_staged:
		if _bg_boot_active:
			_tick_desktop_bg_boot()
		elif web_bg_ready:
			_tick_web_deep_ch1_stream()
		return
	if _bg_boot_active:
		_tick_desktop_bg_boot()
	elif OS.has_feature("web"):
		_tick_web_deep_ch1_stream()
	_update_fps_governance()
	if not get_tree().paused and world and player and player.camera:
		world.update_zone_culling(player.camera)
	var living_z := get_living_zombies()
	var hud_ctx := {"wave_total": wave_total, "fisheye": 0.212 if deterministic_mode else get_fisheye_strength()}
	if game_active and not deterministic_mode:
		if wave_pause_timer > 0.0:
			hud_ctx["intermission"] = maxf(0.0, wave_intermission_dur - wave_pause_timer)
		var obj: Dictionary
		# Refresh objective text/marker at 10 Hz on both Desktop and Web (saves per-frame interactable scans!)
		_objective_cache_t -= delta
		if _objective_cache_t <= 0.0 or _objective_cache.is_empty():
			_objective_cache_t = 0.1
			_objective_cache = campaign.objective() if campaign else get_objective()
		obj = _objective_cache
		_update_sector_banner(delta)
		hud_ctx["sector"] = _sector_last # raw zone name; the HUD camera stamp maps it to a display name
		if not obj.is_empty():
			hud_ctx["objective"] = obj["text"]
			if obj.has("pos"):
				hud_ctx["objective_pos"] = obj["pos"]
		var lead_boss := _lead_boss()
		if extraction_active:
			hud_ctx["evac_t"] = maxf(0.0, extraction_t)
			var w_alive := lead_boss != null
			if w_alive:
				_fill_boss_ctx(hud_ctx, lead_boss)
			else:
				hud_ctx["boss_name"] = WARDEN_NAME if warden == null else warden.variant_label()
				if _warden_spawned:
					hud_ctx["boss_frac"] = 0.0
			if extraction_t <= 0.0 and w_alive:
				hud_ctx["evac_msg"] = "EVAC ON STATION — ELIMINATE %s" % lead_boss.variant_label()
			elif _warden_spawned and not w_alive:
				hud_ctx["evac_msg"] = "BOSS DOWN — HOLD THE LZ FOR EVAC"
		elif lead_boss != null:
			_fill_boss_ctx(hud_ctx, lead_boss)
		_fill_systems_ctx(hud_ctx)
	if campaign:
		campaign.fill_hud_context(hud_ctx) # camera stamp, unit stamp and anything else the chapter overrides
	hud.update_hud(delta, player, wave, points, living_z + zombies_to_spawn, living_z, hud_ctx)
	if feedback:
		hud.set_feedback_recording(feedback.is_recording(), feedback.live_elapsed(), feedback.is_finishing_recording())
	if hud.perf_label and hud.perf_label.visible and render_vp:
		_perf_accum += delta
		if _perf_accum >= 0.25:
			_perf_accum = 0.0
			var r_rid := render_vp.get_viewport_rid()
			var gpu_ms := RenderingServer.viewport_get_measured_render_time_gpu(r_rid)
			var cpu_ms := RenderingServer.viewport_get_measured_render_time_cpu(r_rid)
			var iw := int(round(render_vp.size.x * render_vp.scaling_3d_scale))
			var ih := int(round(render_vp.size.y * render_vp.scaling_3d_scale))
			hud.perf_label.text = "%d FPS | GPU %.1fms | CPU %.1fms\n3D %dx%d -> VP %dx%d | %s [F8]" % [
				Engine.get_frames_per_second(), gpu_ms, cpu_ms, iw, ih, render_vp.size.x, render_vp.size.y, QUALITY_NAMES[quality_preset]
			]
	if deterministic_mode or get_tree().paused:
		return
	_update_dynamic_resolution(delta)
	_update_auto_graphics(delta)

	# Outdoor-gated moon & distant lightning (STRICTLY skipped during live daylight_mode so sun_energy=2.45 is never overwritten!)
	if campaign:
		pass # underground: the chapter keeps both sky lights off
	elif not world.daylight_mode:
		if lightning_flash > 0.0:
			lightning_flash = maxf(0.0, lightning_flash - delta * 4.5)
		else:
			thunder_timer -= delta
			if thunder_timer <= 0.0:
				thunder_timer = randf_range(16.0, 32.0)
				lightning_flash = 1.0
		var outdoor_weight := smoothstep(-25.0, -30.5, player.global_position.z)
		var moon_vis := outdoor_weight > 0.001
		if RenderingServer.get_current_rendering_method() == "gl_compatibility":
			# On gl_compatibility (WebGL2), NEVER toggle DirectionalLight3D visibility! Keep moon_light always visible
			# (energy=0 indoors) and fold storm lightning flashes into moon_light energy/color so DirectionalLight count
			# stays permanently 1 across the entire map (zero 2.6s outdoor doorway / lightning shader recompiles!).
			if not world.moon_light.visible:
				world.moon_light.visible = true
			if world.lightning_light and world.lightning_light.visible:
				world.lightning_light.visible = false
				world.lightning_light.light_energy = 0.0
			var l_add := (lightning_flash * 2.8 * outdoor_weight) if (moon_vis and lightning_flash > 0.01) else 0.0
			var want_e := (MOON_BASE * outdoor_weight + l_add) if moon_vis else 0.0
			if absf(world.moon_light.light_energy - want_e) > 0.001 or (not moon_vis and world.moon_light.light_energy != 0.0):
				world.moon_light.light_energy = want_e
			var want_col := Color(0.46, 0.58, 0.82).lerp(Color(0.76, 0.86, 1.0), clampf(lightning_flash, 0.0, 1.0))
			if not world.moon_light.light_color.is_equal_approx(want_col):
				world.moon_light.light_color = want_col
		else:
			if world.moon_light.visible != moon_vis:
				world.moon_light.visible = moon_vis
			var want_moon_e := MOON_BASE * outdoor_weight
			if moon_vis and absf(world.moon_light.light_energy - want_moon_e) > 0.001:
				world.moon_light.light_energy = want_moon_e
			if world.lightning_light:
				var l_vis := moon_vis and lightning_flash > 0.01
				if world.lightning_light.visible != l_vis:
					world.lightning_light.visible = l_vis
				if l_vis:
					world.lightning_light.light_energy = lightning_flash * 2.8 * outdoor_weight
	elif world.lightning_light and world.lightning_light.visible:
		world.lightning_light.visible = false
		world.lightning_light.light_energy = 0.0

	_update_low_health_audio()
	if hud.title_panel.visible and not deterministic_mode and not bench_mode and not _warmup_view_lock:
		_title_t += delta
		var title_yaw := campaign.title_yaw() if campaign else -0.55
		player.rotation.y = title_yaw + sin(_title_t * 0.09) * (0.16 if campaign else 0.42)
		player.head.rotation.x = 0.04 + sin(_title_t * 0.13) * 0.03
		if player.weapon_rig_holder and player.weapon_rig_holder.visible:
			player.weapon_rig_holder.visible = false
	if not game_active or player.dead:
		return
	run_time += delta
	if _kill_chain_timer > 0.0:
		_kill_chain_timer -= delta
	if campaign:
		campaign.tick(delta)
		if extraction_active and game_active:
			_update_extraction(delta) # the chapter's evac countdown and boss telemetry
		return
	_update_drops(delta)
	_tick_wave_systems(delta)
	if extraction_active:
		_update_extraction(delta)
		if not game_active:
			return

	var alive_cap := max_alive_for_wave(wave)
	if zombies_to_spawn > 0:
		spawn_timer -= delta
		if spawn_timer <= 0.0 and get_living_zombies() < alive_cap:
			var pick := _pick_fair_spawn_point()
			if pick["ok"]:
				zombies_to_spawn -= 1
				spawn_timer = 2.6 if wave == 1 else (1.8 if wave == 2 else maxf(0.42, 2.2 - wave * 0.17))
				var v := _pick_wave_variant()
				if wave == 4 and zombies_to_spawn == wave_total - 3 and _alive_of(ZombieAI.Variant.BRUISER) == 0:
					v = ZombieAI.Variant.BRUISER
				elif wave == 3 and zombies_to_spawn <= wave_total - 3 and not _wave_intro_done.has("hounds"):
					v = ZombieAI.Variant.HELLHOUND
					_wave_intro_done["hounds"] = true
				elif wave == 4 and zombies_to_spawn <= wave_total - 5 and not _wave_intro_done.has("shield") and _alive_of(ZombieAI.Variant.SHIELD_TROOPER) == 0:
					v = ZombieAI.Variant.SHIELD_TROOPER
					_wave_intro_done["shield"] = true
				elif wave >= 4 and not _wave_intro_done.has("rush") and zombies_to_spawn <= wave_total / 2 and randf() < 0.5:
					_wave_intro_done["rush"] = true
					_hellhound_rush(pick)
					return
				# Scripted introductions: the Butcher mid-way through wave 2, the Siege Brute mid-way through wave 3
				elif wave == 2 and zombies_to_spawn <= wave_total - 5 and not _wave_intro_done.has("butcher") and _alive_of(ZombieAI.Variant.BUTCHER) == 0:
					v = ZombieAI.Variant.BUTCHER
					_wave_intro_done["butcher"] = true
				elif wave == 3 and zombies_to_spawn <= wave_total - 6 and not _wave_intro_done.has("siege") and _alive_of(ZombieAI.Variant.SIEGE_BRUTE) == 0:
					v = ZombieAI.Variant.SIEGE_BRUTE
					_wave_intro_done["siege"] = true
				spawn_zombie_at(pick["pos"], v, float(pick.get("yaw", 0.0)), true)
				if v == ZombieAI.Variant.HELLHOUND and zombies_to_spawn > 0 and get_living_zombies() < alive_cap + 1:
					# Hellhounds hunt in pairs: the packmate comes in from a different direction to flank
					var pick2 := _pick_fair_spawn_point()
					if pick2.get("ok", false):
						zombies_to_spawn -= 1
						spawn_zombie_at(pick2["pos"], ZombieAI.Variant.HELLHOUND, float(pick2.get("yaw", 0.0)), true)
			else:
				spawn_timer = 0.45
	elif get_living_zombies() == 0:
		if wave_pause_timer == 0.0:
			var g_pick: String = PlayerBodycam.GRENADE_ORDER[wave % PlayerBodycam.GRENADE_ORDER.size()]
			if player and player.has_method("add_grenade"):
				player.add_grenade(g_pick, 1)
			var clear_bonus := 100 + 50 * wave
			add_points(clear_bonus)
			hud.show_banner("WAVE %02d CLEARED" % wave, "+%d PTS   ·   +1 %s GRENADE   ·   RELOAD AND RESUPPLY" % [clear_bonus, PlayerBodycam.GRENADE_LABELS[g_pick]], Color(0.56, 0.90, 0.62), 4.0)
			hud.play_ui("wave_clear")
			wave_pause_timer = 0.0001
			_queue_kit_prewarm(wave + 1)
		wave_pause_timer += delta
		_tick_kit_prewarm(delta)
		if wave_pause_timer >= wave_intermission_dur:
			wave_pause_timer = 0.0
			_start_wave(wave + 1)


func _run_web_async_boot() -> void:
	var tree := get_tree()
	await tree.process_frame

	# Ensure required split pack is mounted before building the world (Ch1 runs 100% from core pack!)
	if boot_mode == "horde" and not WebPackManager.is_mounted("horde"):
		hud.set_loading_status("STREAMING HORDE SECTOR ARCHIVE...", 0.04, 1, "PREPARING HORDE DATA")
		await WebPackManager.ensure_pack(tree, "horde", func(f: float, det: String) -> void:
			hud.set_loading_status("STREAMING HORDE SECTOR ARCHIVE...", 0.04 + f * 0.10, 1, det))
	elif boot_mode == "campaign" and CampaignCheckpoint.boot_chapter() != ChapterDef.first_id() and not WebPackManager.is_mounted("ch2_5"):
		hud.set_loading_status("STREAMING CHAPTERS 2-5 ARCHIVE...", 0.04, 1, "RESUMING SAVED CHAPTER")
		await WebPackManager.ensure_pack(tree, "ch2_5", func(f: float, det: String) -> void:
			hud.set_loading_status("STREAMING CHAPTERS 2-5 ARCHIVE...", 0.04 + f * 0.10, 1, det))
	elif boot_mode == "campaign" and not WebPackManager.is_mounted("ch1"):
		hud.set_loading_status("STREAMING CHAPTER 1 ARCHIVE...", 0.04, 1, "PREPARING SUB-LEVEL ZERO")
		await WebPackManager.ensure_pack(tree, "ch1", func(f: float, det: String) -> void:
			hud.set_loading_status("STREAMING CHAPTER 1 ARCHIVE...", 0.04 + f * 0.10, 1, det))

	world = _create_world()
	render_vp.add_child(world)
	await world.build_world_web_async(hud)
	_enable_web_material_canon()

	hud.set_loading_status("ALLOCATING COMBAT VFX POOLS...", 0.45, 2, "MUZZLE FLASH, FIRE, BLOOD & SHOCK FX")
	vfx = VFXManager.new()
	vfx.name = "VFXManager"
	render_vp.add_child(vfx)
	vfx.prewarm()
	if WebMaterialCanon.enabled:
		WebMaterialCanon.apply_tree(vfx)
	await tree.process_frame

	zombies_root = Node3D.new()
	zombies_root.name = "Zombies"
	render_vp.add_child(zombies_root)
	ZombieAI._ensure_audio_loaded()
	# Deduplicate baked zombie paths (all 10 variants share 3 base .scn files — skips 7 redundant yields!)
	var unique_paths: Dictionary = {}
	for v in ZombieAI.BAKED_PATHS.keys():
		var bp: String = ZombieAI.BAKED_PATHS[v]
		if not unique_paths.has(bp):
			unique_paths[bp] = []
		(unique_paths[bp] as Array).append(v)
	var z_idx := 0
	var z_total := maxi(unique_paths.size(), 1)
	for bp: String in unique_paths.keys():
		z_idx += 1
		var z_pct := 0.46 + (float(z_idx) / float(z_total)) * 0.08
		hud.set_loading_status("LOADING INFECTED ARCHETYPES...", z_pct, 2, "%d / %d BASE RIGS" % [z_idx, z_total])
		if ResourceLoader.exists(bp):
			var scn: Resource = load(bp)
			for v in (unique_paths[bp] as Array):
				ZombieAI._baked_scene_cache[v] = scn
		await tree.process_frame

	player = PlayerBodycam.new()
	player.name = "Player"
	player.game_manager = self
	player.skip_initial_weapon_prebuild = true
	render_vp.add_child(player)
	await player.prebuild_weapon_rigs_web_async(hud)
	if WebMaterialCanon.enabled:
		WebMaterialCanon.apply_tree(player)
	_place_at_start()
	player.input_enabled = false

	_post_player_setup()

	_load_spawn_cues()

	ambient_audio = AudioStreamPlayer.new()
	var amb := load("res://assets/audio/ambient_horror.wav")
	if amb:
		if amb is AudioStreamWAV:
			amb.loop_mode = AudioStreamWAV.LOOP_FORWARD
			var full_len := int(round(amb.get_length() * float(amb.mix_rate)))
			amb.loop_end = full_len if full_len > 44100 else int(44100 * 4.0)
		ambient_audio.stream = amb
		ambient_audio.volume_db = -14.0
		add_child(ambient_audio)
		ambient_audio.play()

	if OS.has_feature("web") and _is_integrated_or_low_gpu() and quality_preset > 0:
		quality_preset = 0
	_start_auto_graphics() # behind the loading card, so the first viewport allocation is already the right size
	_apply_viewport_perf()
	get_viewport().size_changed.connect(_apply_viewport_perf)
	_web_canvas_resize_rechecks()
	world.update_zone_culling(player.camera)
	if campaign:
		await _run_campaign_warmup()
		# Silently prefetch Chapters 2-5 into browser OPFS disk cache while player explores Title / Ch1!
		WebPackManager.start_background_prefetch()
	else:
		await _run_web_shader_warmup()
	var handoff := web_boot_action
	web_boot_action = ""
	if is_inside_tree() and handoff != "":
		if handoff == "play":
			_start_game_immediate()
		elif handoff == "settings":
			_open_overlay("settings")
		elif handoff == "controls":
			_open_overlay("settings")
			if hud and hud.has_method("_show_settings_tab"):
				hud._show_settings_tab("CONTROLS")
		elif handoff == "feedback":
			_open_overlay("feedback")


# WebGL2: collapse inert StandardMaterial3D feature permutations into a few canonical shaders (see
# web_material_canon.gd). The world is processed once it is fully built and batched; everything added later
# (zombies, kits, weapons, FX) is processed at the end of the frame it enters the tree, before it is drawn.
var _canon_pending: Array[Node] = []

func _enable_web_material_canon() -> void:
	WebMaterialCanon.setup()
	if not WebMaterialCanon.enabled:
		return
	WebMaterialCanon.apply_tree(world)
	var tree := get_tree()
	if not tree.node_added.is_connected(_on_canon_node_added):
		tree.node_added.connect(_on_canon_node_added)


func _on_canon_node_added(n: Node) -> void:
	if n is GeometryInstance3D:
		if _canon_pending.is_empty():
			_flush_canon_pending.call_deferred()
		_canon_pending.append(n)


func _flush_canon_pending() -> void:
	var batch := _canon_pending
	_canon_pending = []
	for n in batch:
		if is_instance_valid(n) and n.is_inside_tree():
			WebMaterialCanon.apply_tree(n)


var _bg_warm_vp: SubViewport = null


func _run_web_shader_warmup() -> void:
	if _warmup_done or _warmup_active:
		return
	_warmup_active = true
	var tree := get_tree()
	var saved_lock := world.debug_lock_env
	world.debug_lock_env = true

	# AAA 2-stage zero-TDR warmup:
	# Stage 1 (Blocking, fast): Compile ONLY Lobby + Wave 1 combat essentials (3 base zombies, 4 core weapons,
	# combat VFX pools, grenades/acid/shock, burn fire, gore, flashlight OFF + glass, Lobby traps) at 160x90 with
	# exact gameplay MSAA so the player reaches the live interactive Title Screen 2.5-3.5x faster!
	# Stage 2 (Non-blocking offscreen 64x64 SubViewport): Silently warms distant outer zones (Boiler, Tunnel,
	# Courtyard + snow, Morgue, Bio-Containment wing, Cabin, Sawmill, Forest, Mall) while the player is on the Title Screen or wave breaks.
	var saved_vp_size := render_vp.size
	var saved_fov := player.camera.fov
	var is_compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	render_vp.size = Vector2i(160, 90)
	render_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	player.camera.fov = 115.0

	var warmup_weapons := [1, 2, 3, 0]
	# GDScript lambdas capture ints by value: the counter lives in a 1-element array so every step advances it
	var step := [0]
	var total_steps := 1 + warmup_weapons.size() + 5
	var _render_step := func(label: String) -> void:
		step[0] += 1
		if WebMaterialCanon.enabled:
			_flush_canon_pending()
		if hud:
			var frac := clampf(float(step[0]) / float(maxi(total_steps, 1)), 0.0, 1.0)
			var pct := 0.66 + pow(frac, 0.72) * 0.33
			var sub := "PIPELINE %d / %d  ·  %s" % [step[0], total_steps, label]
			if frac >= 0.85:
				sub = "FINALIZING COMBAT PIPELINES  ·  ALMOST READY (%d/%d)" % [step[0], total_steps]
			hud.set_loading_status("WARMING GPU SHADERS: %s" % label, pct, 4, sub)

	# Step 1: Compile core zombie skin & tactical-gear shaders using ONLY the 3 baked base bodies (zero heavy kit GLB load!)
	var warm_z: Array[ZombieAI] = []
	var rep_variants := [ZombieAI.Variant.TACTICAL_SOLDIER, ZombieAI.Variant.RUNNER, ZombieAI.Variant.ASYLUM_PATIENT]
	for ri in range(rep_variants.size()):
		var v: ZombieAI.Variant = rep_variants[ri]
		var z := spawn_zombie_at(Vector3(-1.4 + ri * 1.1, 0.05, 0.65), v, PI, false)
		z.move_speed = 0.0
		z.deterministic_pose = true
		warm_z.append(z)
	_render_step.call("INFECTED SHADERS")
	await tree.process_frame

	# Steps 2-5: Core starting/wall-buy weapons with muzzle lights + muzzle flash rig visible
	player.muzzle_light.visible = true
	player.muzzle_light.light_energy = 1.5
	player.muzzle_vm_light.visible = true
	player.muzzle_vm_light.light_energy = 0.8
	player.muzzle_flash_rig.visible = true
	for wi_pos in range(warmup_weapons.size()):
		var w_idx: int = warmup_weapons[wi_pos]
		player._equip_weapon(w_idx, true)
		_render_step.call("ARSENAL %d/%d" % [wi_pos + 1, warmup_weapons.size()])
		await tree.process_frame
	player.muzzle_light.visible = is_compat
	player.muzzle_light.light_energy = 0.0
	player.muzzle_vm_light.visible = is_compat
	player.muzzle_vm_light.light_energy = 0.0
	player.muzzle_flash_rig.visible = false

	# Step 6: Base VFX particle/blood/decal pipelines (ALL pool slots + all chip meshes!)
	if vfx:
		vfx.run_pipeline_warmup(player.camera.global_position, -player.camera.global_transform.basis.z)
	_render_step.call("COMBAT VFX POOLS")
	await tree.process_frame

	# Step 7: Acid + Grenades (Frag, Molotov Fire Pool, Shock EMP, Lightning, Grenade Viewmodel)
	if combat:
		combat.spawn_acid_pool(Vector3(-1.2, 0.05, 1.6), 1.2, 1.0)
		combat.spawn_acid_glob(Vector3(-1.2, 1.4, 1.2), Vector3(-1.2, 0.05, 2.4))
	_warm_grenade_and_shock_fx(warm_z)
	_render_step.call("GRENADE & SHOCK FX")
	await tree.process_frame

	# Step 8: Volumetric zombie burn shader (isolated frame!)
	if not warm_z.is_empty() and is_instance_valid(warm_z[0]) and not warm_z[0].dead:
		warm_z[0].apply_burn(1.0, 0.0)
		var gp: Variant = warm_z[0].get("growl_player")
		if gp is Node and is_instance_valid(gp) and bool((gp as Node).get("playing")):
			(gp as Node).call("stop")
	_render_step.call("VOLUMETRIC FIRE FX")
	await tree.process_frame

	# Step 9: Impact & head dismemberment / ragdoll stump shader (isolated frame!)
	if warm_z.size() > 2 and is_instance_valid(warm_z[2]):
		warm_z[2].apply_shot([{"zone": "HEAD", "pos": warm_z[2].face_focus_position(), "dir": Vector3.FORWARD, "dmg": 400.0, "dist": 3.0}], 2)
	_render_step.call("IMPACT & GORE FX")
	await tree.process_frame

	# Step 10: Flashlight OFF state (Compatibility keeps the spot at near-zero energy) + shattered-glass shards
	# + Lobby-adjacent trap FX (flame jets, arcs, saw sparks)
	var glass_warm: Node3D = DestructibleProp.warm_glass_fx(render_vp, player.camera.global_position - player.camera.global_transform.basis.z * 1.2)
	for inter: InteractableObject in world.interactables:
		if inter.kind == InteractableObject.Kind.TRAP and inter.trap_fx_node and is_instance_valid(inter.trap_fx_node):
			if inter.global_position.z > -15.0:
				inter.trap_fx_node.visible = true
				inter.warm_trap_visuals(true)
	if player.has_method("set_flashlight_silent"):
		player.set_flashlight_silent(false)
	_render_step.call("FLASHLIGHT OFF & GLASS")
	await tree.process_frame
	if player.has_method("set_flashlight_silent"):
		player.set_flashlight_silent(true)
	if glass_warm and is_instance_valid(glass_warm):
		glass_warm.queue_free()
	for inter: InteractableObject in world.interactables:
		if inter.kind == InteractableObject.Kind.TRAP and inter.trap_fx_node and is_instance_valid(inter.trap_fx_node):
			inter.trap_fx_node.visible = false
			inter.warm_trap_visuals(false)

	# Restore full gameplay viewport resolution & FOV before revealing the Lobby, then hand render_vp back
	player.camera.fov = saved_fov
	render_vp.size = saved_vp_size
	_warmup_active = false
	_warmup_done = true
	_apply_viewport_perf()

	# Restore clean initial lobby state
	clear_zombies()
	if player and player.has_method("clear_grenade_fx_warmup"):
		player.clear_grenade_fx_warmup()
	if vfx:
		vfx.clear_warmup_effects()
	if world.moon_light:
		world.moon_light.visible = is_compat
		world.moon_light.light_energy = 0.0
	if world.lightning_light:
		world.lightning_light.visible = false
		world.lightning_light.light_energy = 0.0
	points = 600
	kills = 0
	headshots = 0
	player.global_position = Vector3(-1.2, 0.05, 3.6)
	player.yaw = -0.35
	player.pitch = 0.0
	player.rotation.y = player.yaw
	if player.head:
		player.head.rotation = Vector3.ZERO
	player._equip_weapon(0)
	world.debug_lock_env = saved_lock
	world.update_zone_culling(player.camera)
	render_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await tree.process_frame
	await tree.process_frame
	if hud:
		await hud.finish_loading_overlay()
	# Launch Stage 2 silently in background (never blocks title reveal or active firefights)
	_run_web_stage2_bg_warmup()


## Stage 2 non-blocking outer-zone shader prewarmer: uses a hidden 64x64 SubViewport sharing render_vp.world_3d
## and identical MSAA so outer zones compile silently while on the Title Screen or during wave intermissions,
## with zero camera movement, zero Lobby flicker, and zero active-combat stalls.
func _run_web_stage2_bg_warmup() -> void:
	if not is_inside_tree() or world == null or render_vp == null:
		return
	var tree := get_tree()
	# Let the live Title Screen settle at smooth 60 FPS first before background streaming begins
	await tree.create_timer(4.0).timeout
	if not is_inside_tree() or world == null or render_vp == null:
		return

	var jobs: Array = [
		[[world.boiler_group], Vector3(11.5, 1.65, -2.0), Vector3(17.5, 1.4, -2.0), false, false],
		[[world.tunnel_group], Vector3(0.0, 1.65, -14.0), Vector3(0.0, 1.3, -28.0), false, false],
		[[world.courtyard_group], Vector3(0.0, 1.85, -42.0), Vector3(0.0, 1.8, -72.0), true, true],
		[[world.morgue_group], Vector3(-23.0, 2.15, -48.0), Vector3(-35.0, 1.6, -48.0), true, false],
		[[world.biolab_group, world.biolab_shell_group], Vector3(-16.4, 1.65, -3.2), Vector3(-28.0, 1.2, -6.5), false, false],
		[[world.biolab_group, world.biolab_shell_group], Vector3(-30.0, 4.6, -18.4), Vector3(-27.0, 0.6, -4.0), false, false],
		[[world.cabin_group], Vector3(-16.0, 2.0, -75.0), Vector3(-16.0, 1.8, -96.0), true, false],
		[[world.sawmill_group], Vector3(11.0, 2.1, -80.0), Vector3(11.0, 2.0, -104.0), true, false],
	]
	var forest_views := _web_forest_warm_views()
	for fi_idx in [0, 2]:
		if fi_idx < forest_views.size():
			var fs: Array = forest_views[fi_idx]
			var f_eye: Vector3 = (fs[1] as Vector3) + Vector3(0.0, 1.6, 0.0)
			jobs.append([[world.forest_group, world.farmhouse_group, world.ranger_group, world.barn_group], f_eye, fs[2] as Vector3, true, false])
	var mall_views := _web_mall_warm_views()
	var mg: Node3D = world.get("mall_group") as Node3D
	for mi_idx in [0, 1]:
		if mi_idx < mall_views.size() and mg != null:
			var ms: Array = mall_views[mi_idx]
			var m_eye: Vector3 = (ms[1] as Vector3) + Vector3(0.0, 1.6, 0.0)
			jobs.append([[mg], m_eye, ms[2] as Vector3, false, false])

	_bg_warm_vp = SubViewport.new()
	_bg_warm_vp.name = "BgWarmupVP"
	_bg_warm_vp.size = Vector2i(64, 64)
	_bg_warm_vp.own_world_3d = false
	_bg_warm_vp.world_3d = render_vp.world_3d
	_bg_warm_vp.msaa_3d = render_vp.msaa_3d
	_bg_warm_vp.scaling_3d_scale = 1.0
	_bg_warm_vp.positional_shadow_atlas_size = 256
	_bg_warm_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_bg_warm_vp)

	var bg_cam := Camera3D.new()
	bg_cam.fov = 122.0
	bg_cam.near = 0.08
	bg_cam.far = 140.0
	bg_cam.current = true
	_bg_warm_vp.add_child(bg_cam)

	for job in jobs:
		if not is_inside_tree() or world == null or _bg_warm_vp == null or not is_instance_valid(_bg_warm_vp):
			break
		# Only compile during idle moments (Title Screen, wave intermission, or empty arena) — never mid-firefight!
		while is_inside_tree():
			var on_title := hud != null and hud.title_panel != null and hud.title_panel.visible
			var in_break := wave_pause_timer > 0.35 or (zombies_root != null and zombies_root.get_child_count() == 0)
			if on_title or in_break:
				break
			await tree.create_timer(0.5).timeout
		if not is_inside_tree() or world == null or _bg_warm_vp == null or not is_instance_valid(_bg_warm_vp):
			break

		var groups: Array = job[0]
		var eye_pos: Vector3 = job[1]
		var look_at_pos: Vector3 = job[2]
		var want_moon: bool = job[3]
		var want_snow: bool = job[4]

		# Temporarily reveal only the distant target group(s) for 1 64x64 offscreen frame
		var toggled: Array[Node3D] = []
		for g_raw in groups:
			var g: Node3D = g_raw as Node3D
			if g != null and is_instance_valid(g) and not g.visible:
				g.visible = true
				toggled.append(g)

		var toggled_traps: Array[InteractableObject] = []
		for inter: InteractableObject in world.interactables:
			if inter.kind == InteractableObject.Kind.TRAP and inter.trap_fx_node and is_instance_valid(inter.trap_fx_node):
				if not inter.trap_fx_node.visible and inter.global_position.distance_squared_to(eye_pos) < 500.0:
					inter.trap_fx_node.visible = true
					inter.warm_trap_visuals(true)
					toggled_traps.append(inter)

		var prev_moon_vis := false
		var prev_moon_e := 0.0
		if want_moon and world.moon_light:
			prev_moon_vis = world.moon_light.visible
			prev_moon_e = world.moon_light.light_energy
			world.moon_light.visible = true
			world.moon_light.light_energy = MOON_BASE

		if want_snow and player and player.has_method("warm_snow_fx"):
			player.warm_snow_fx(Vector3(0.0, 0.25, -44.0))

		if WebMaterialCanon.enabled:
			_flush_canon_pending()

		bg_cam.global_position = eye_pos
		if eye_pos.distance_squared_to(look_at_pos) > 0.01:
			bg_cam.look_at(look_at_pos, Vector3.UP)
		_bg_warm_vp.msaa_3d = render_vp.msaa_3d
		_bg_warm_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await tree.process_frame

		if want_snow and player and player.has_method("end_snow_fx_warmup"):
			player.end_snow_fx_warmup()
		if want_moon and world.moon_light and player and player.global_position.z > -20.0:
			world.moon_light.visible = prev_moon_vis
			world.moon_light.light_energy = prev_moon_e
		for inter in toggled_traps:
			if is_instance_valid(inter) and inter.trap_fx_node and is_instance_valid(inter.trap_fx_node) and not inter.trap_active:
				inter.trap_fx_node.visible = false
				inter.warm_trap_visuals(false)
		for g in toggled:
			if is_instance_valid(g):
				g.visible = false
		if player and player.camera and world:
			world.update_zone_culling(player.camera)

		await tree.create_timer(0.35).timeout

	if _bg_warm_vp != null and is_instance_valid(_bg_warm_vp):
		_bg_warm_vp.queue_free()
	_bg_warm_vp = null


const WEB_WARM_FOREST_STEPS := 6
const WEB_WARM_BOSS_STEPS := 2


## [label, player feet position, look-at point] for the web warmup's Deadline Mall pass (mall-local coordinates)
func _web_mall_warm_views() -> Array:
	var out: Array = []
	var mg: Node3D = world.get("mall_group") as Node3D if world else null
	if mg == null or not is_instance_valid(mg):
		return out
	var xf := mg.global_transform
	for v in [["DEADLINE PLAZA & BOX BEACON", Vector3(0.0, 0.05, 29.0), Vector3(0.0, 12.0, -14.0)],
			["MALL ATRIUM", Vector3(0.0, 0.05, 20.0), Vector3(0.0, 2.0, -14.0)],
			["MALL STOREFRONTS WEST", Vector3(-8.0, 0.05, 12.8), Vector3(-27.0, 1.5, 12.8)],
			["MALL STOREFRONTS EAST", Vector3(8.0, 0.05, -12.8), Vector3(27.0, 1.5, -12.8)],
			["MALL UPPER GALLERY", Vector3(13.5, 4.45, 18.0), Vector3(-13.5, 3.0, -18.0)]]:
		out.append([v[0], xf * (v[1] as Vector3), xf * (v[2] as Vector3)])
	return out


## [label, player feet position, look-at point] for the web warmup's North Forest pass
func _web_forest_warm_views() -> Array:
	var out: Array = []
	var fc := WorldBuilder.FARMHOUSE_C
	var rc := WorldBuilder.RANGER_C
	var bc := WorldBuilder.BARN_C
	out.append(["NORTH FOREST & CARETAKER FARMHOUSE", _warm_ground(-16.0, -125.0), Vector3(fc.x, _warm_ground(fc.x, fc.z).y + 2.0, fc.z)])
	out.append(["RANGER OUTPOST & EAST ROAD", _warm_ground(16.0, -131.0), Vector3(rc.x, _warm_ground(rc.x, rc.z).y + 2.5, rc.z)])
	out.append(["LOGGING BARN & CREEK", _warm_ground(0.0, -140.0), Vector3(bc.x, _warm_ground(bc.x, bc.z).y + 2.0, bc.z)])
	for b in [[world.farmhouse_group, "FARMHOUSE INTERIOR", Vector3(0.0, 0.05, 0.0), Vector3(-2.9, 0.8, -1.3)],
			[world.ranger_group, "RANGER OUTPOST INTERIOR", Vector3(0.0, 0.05, 0.6), Vector3(-1.9, 0.9, -2.7)],
			[world.barn_group, "LOGGING BARN INTERIOR", Vector3(0.0, 0.05, 3.5), Vector3(0.0, 2.2, -2.0)]]:
		var g := b[0] as Node3D
		if g != null and is_instance_valid(g):
			out.append([b[1], g.global_transform * (b[2] as Vector3), g.global_transform * (b[3] as Vector3)])
	return out


func _warm_ground(x: float, z: float) -> Vector3:
	var y := 0.05
	if world and world.has_method("_snow_height_at"):
		y = float(world.call("_snow_height_at", x, z)) + 0.05
	return Vector3(x, y, z)


## Places the (input-disabled) player and points the camera straight at a target for a warmup render
func _warm_aim(pos: Vector3, look: Vector3) -> void:
	player.global_position = pos
	var d := look - (pos + Vector3(0.0, 1.6, 0.0))
	player.yaw = atan2(-d.x, -d.z)
	player.pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.5, 0.5)
	player.rotation.y = player.yaw
	if player.head:
		player.head.rotation = Vector3(player.pitch, 0.0, 0.0)
	player.force_update_transform()
	if player.camera:
		player.camera.force_update_transform()
	world.update_zone_culling(player.camera)


## Grenade / Shock Grenade pipelines (frag ring + fireball + crater, electric_field.gdshader corona, EMP dome,
## lightning ribbons, canister band) and the per-zombie electrocution body-arc material, compiled behind the
## loading screen so the first Shock Grenade never hitches.
func _warm_grenade_and_shock_fx(warm_z: Array[ZombieAI]) -> void:
	if player == null or player.camera == null:
		return
	var fwd := -player.camera.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length_squared() > 0.01 else Vector3.FORWARD
	if player.has_method("warm_grenade_fx"):
		player.warm_grenade_fx(player.global_position + fwd * 3.0)
	for z in warm_z:
		if is_instance_valid(z) and not z.dead:
			z.set_shock_preview(0.3, 1.0)


func _run_startup_warmup() -> void:
	if _warmup_done:
		return
	_warmup_done = true
	if campaign and not (deterministic_mode or bench_mode):
		await _run_campaign_warmup()
		return
	if deterministic_mode or bench_mode or hud == null or not hud.title_panel.visible:
		_warmup_active = false
		_apply_viewport_perf()
		if not deterministic_mode and not bench_mode:
			await _refresh_probes_all_zones()
		if hud and hud.loading_overlay:
			hud.loading_overlay.visible = false
		return

	if OS.has_feature("web"):
		await get_tree().process_frame
		await get_tree().process_frame
		if hud.loading_overlay:
			hud.loading_overlay.visible = false
		return

	var tree := get_tree()
	# Only check VoxelGIs that belong to the active preset (lazy tunnel/cabin GI stay unloaded on HIGH -> -134 MB VRAM!)
	var needs_gi_bake := false
	for gi in world.voxel_gis:
		var gkey := str(gi.get_meta("gi_key", ""))
		if (gkey == "lobby" or world.quality_preset >= 2) and gi.data == null:
			needs_gi_bake = true
			break
	if needs_gi_bake:
		if hud:
			hud.set_loading_status("BAKING VOXEL GLOBAL ILLUMINATION...", 0.35, 4, "LIGHT BOUNCE VOLUMES")
		world.bake_voxel_gis(false)
		await tree.process_frame

	# Single-pass 320x180 Desktop pipeline warmup: compiles 100% of Lobby, core zombie, VFX, blood, fire, acid & shock
	# shaders in ONE 320x180 frame without wasting a full-res 1280x720 pre-frame or re-baking probes twice!
	_warmup_active = true
	_warmup_view_lock = true
	if render_vp:
		render_vp.size = Vector2i(320, 180)
	var saved_lock := world.debug_lock_env
	world.debug_lock_env = true
	var warm_z: Array[ZombieAI] = []
	for ri in range(5):
		var v: ZombieAI.Variant = [ZombieAI.Variant.ASYLUM_PATIENT, ZombieAI.Variant.TACTICAL_SOLDIER, ZombieAI.Variant.RUNNER, ZombieAI.Variant.EXPLODER, ZombieAI.Variant.SPITTER][ri]
		var z := spawn_zombie_at(Vector3(-1.8 + ri * 0.75, 0.05, 0.55), v, PI, false)
		z.move_speed = 0.0
		z.deterministic_pose = true
		warm_z.append(z)
	if hud:
		hud.set_loading_status("WARMING COMBAT VFX & SHADERS...", 0.72, 4, "CHARACTERS, FIRE, SHOCK & ACID FX")
	if vfx:
		vfx.run_pipeline_warmup(player.camera.global_position, -player.camera.global_transform.basis.z)
	if player:
		player._ensure_fire_fx_assets()
		if player.muzzle_flash_rig:
			player.muzzle_flash_rig.visible = true
		if player.muzzle_light:
			player.muzzle_light.visible = true
			player.muzzle_light.light_energy = 1.2
	if combat:
		combat.spawn_acid_pool(Vector3(-1.2, 0.05, 1.6), 1.2, 1.0)
		combat.spawn_acid_glob(Vector3(-1.2, 1.4, 1.2), Vector3(-1.2, 0.05, 2.4))
	_warm_grenade_and_shock_fx(warm_z)
	if not warm_z.is_empty() and is_instance_valid(warm_z[0]):
		warm_z[0].apply_shot([{"zone": "HEAD", "pos": warm_z[0].face_focus_position(), "dir": Vector3.FORWARD, "dmg": 400.0, "dist": 3.0}], 0)
	await tree.process_frame
	if world._is_compat_renderer():
		await tree.process_frame
	if player:
		if player.muzzle_flash_rig:
			player.muzzle_flash_rig.visible = false
		if player.muzzle_light:
			player.muzzle_light.light_energy = 0.0
			player.muzzle_light.visible = world._is_compat_renderer()

	clear_zombies()
	if player and player.has_method("clear_grenade_fx_warmup"):
		player.clear_grenade_fx_warmup()
	if vfx:
		vfx.clear_warmup_effects()
	points = 600
	kills = 0
	headshots = 0
	player.global_position = Vector3(-1.2, 0.05, 3.6)
	player.yaw = -0.35
	player.pitch = 0.0
	player._equip_weapon(0)
	world.debug_lock_env = saved_lock
	_warmup_view_lock = false
	_warmup_active = false
	_apply_viewport_perf()
	world.update_zone_culling(player.camera)
	TextureDedup.drain_prefetches()
	await tree.process_frame
	if hud:
		await hud.finish_loading_overlay()


func _refresh_probes_all_zones() -> void:
	if world == null or OS.has_feature("web"):
		return
	var tree := get_tree()
	world.set_all_zones_visible_for_bake(true)
	world.refresh_reflection_probes()
	await tree.process_frame
	await tree.process_frame
	world.set_all_zones_visible_for_bake(false)
	if player and player.camera:
		world.update_zone_culling(player.camera)


func _run_cli_bench() -> void:
	await _refresh_probes_all_zones()
	var tree := get_tree()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	hud.set_capture_mode(true)
	if hud.loading_overlay:
		hud.loading_overlay.visible = false
	var r_rid := render_vp.get_viewport_rid()
	var w_rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(r_rid, true)
	RenderingServer.viewport_set_measure_render_time(w_rid, true)
	print("BENCH PRESET:", QUALITY_NAMES[quality_preset], " VP_SIZE:", render_vp.size, " SCALE_MODE:", render_vp.scaling_3d_mode, " SCALE:", render_vp.scaling_3d_scale, " TAA:", render_vp.use_taa)

	var views := [
		{"name": "lobby_0z", "pos": Vector3(-0.35, 0.05, 1.35), "yaw": -0.95, "pitch": -0.05, "zombies": 0},
		{"name": "lobby_6z", "pos": Vector3(-0.35, 0.05, 1.35), "yaw": -0.95, "pitch": -0.05, "zombies": 6},
		{"name": "tunnel", "pos": Vector3(0.0, 0.05, -13.0), "yaw": 0.0, "pitch": -0.04, "zombies": 0},
		{"name": "courtyard", "pos": Vector3(0.0, 0.05, -35.0), "yaw": 0.0, "pitch": -0.04, "zombies": 0},
	]
	for vw in views:
		clear_zombies()
		player.set_deterministic_view(vw["pos"], vw["yaw"], vw["pitch"], 1, false, true, 0.0)
		world.update_zone_culling(player.camera)
		for k in range(int(vw["zombies"])):
			var zv := ZombieAI.Variant.TACTICAL_SOLDIER if k % 2 == 0 else ZombieAI.Variant.RUNNER
			var z := spawn_zombie_at(Vector3(-2.5 + k * 1.1, 0.05, -2.5), zv, 0.0)
			z.move_speed = 0.0
		for _w in range(10):
			await tree.process_frame
		var t0 := Time.get_ticks_usec()
		var gpu3d := 0.0
		var gpuwin := 0.0
		for _f in range(30):
			await tree.process_frame
			gpu3d += RenderingServer.viewport_get_measured_render_time_gpu(r_rid)
			gpuwin += RenderingServer.viewport_get_measured_render_time_gpu(w_rid)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0 / 30.0
		print("BENCH %-12s | %6.2f ms (%5.1f FPS) | 3D_GPU %.2f ms | WIN_GPU %.2f ms" % [vw["name"], ms, 1000.0 / maxf(ms, 0.001), gpu3d / 30.0, gpuwin / 30.0])
	tree.quit(0)


# ---------------------------------------------------------------------------------------------------------------------
# Run flow, scoring, objectives, drops and saved options
# ---------------------------------------------------------------------------------------------------------------------

const SETTINGS_PATH := "user://deadcam_settings.cfg"
const GRAIN_NAMES := ["OFF", "LOW", "FULL"]
const GRAIN_VALS := [0.0, 0.008, 0.016]
const DROP_LIFETIME := 45.0
const MAX_DROPS := 3

var combat: CombatDirector
var opt_sens: float = 1.0
var opt_ads_sens: float = 0.62
var opt_fov: float = 94.0
var opt_volume: int = 100
var opt_crosshair: bool = true
var opt_ads_reticle: bool = false
var opt_hud_immersive: bool = false
var opt_invert_y: bool = false
var opt_bodycam: int = 100
var opt_grain: int = 2
var opt_vsync: bool = true
# BODYCAM MODE: REAL BODYCAM (default) = chest-mounted lens, wide free-aim deadzone, weapon-mounted light, crushed
# night lighting, cold CMOS grade and raw-footage HUD. CLASSIC TACTICAL = the previous eye-level tactical feel.
var opt_real_bodycam: bool = true
var opt_real_crosshair: bool = false # Real Bodycam keeps its own crosshair preference (OFF: aim by gun + light)
var opt_raw_hud: bool = true # Real Bodycam HUD STYLE: RAW FOOTAGE (true) or STANDARD
var best_wave: int = 0
var best_kills: int = 0
var run_time: float = 0.0
var points_earned: int = 0
var wave_total: int = 0
var _wave_kills: int = 0
var _drops: Array[Dictionary] = []
var _drop_scenes: Dictionary = {}
var _obj_cache: Dictionary = {}
var _heart_on: bool = false
var _kill_chain: int = 0
var _kill_chain_timer: float = 0.0
var _hint_shown: Dictionary = {}
var _title_t: float = 0.0

const THREAT_HINTS := {
	ZombieAI.Variant.RUNNER: "RUNNER — LEAPS FROM RANGE. SHOOT IT OUT OF THE AIR OR SIDESTEP.",
	ZombieAI.Variant.EXPLODER: "BLOATER — DETONATES ON CONTACT. A HEADSHOT DEFUSES IT; A BODY SHOT SETS IT OFF.",
	ZombieAI.Variant.SPITTER: "SPITTER — LOBS ACID FROM RANGE. KEEP MOVING AND CLOSE THE GAP.",
	ZombieAI.Variant.SCREAMER: "SCREAMER — ITS SHRIEK ENRAGES THE HORDE. KILL IT WHILE IT INHALES.",
	ZombieAI.Variant.BRUISER: "RIOT BRUISER — VISOR BLOCKS HEADSHOTS UNTIL IT BREAKS. DODGE THE CHARGE.",
	ZombieAI.Variant.TACTICAL_SOLDIER: "SOLDIER — BODY ARMOUR SOAKS CHEST HITS. AIM FOR THE HEAD OR LEGS.",
	ZombieAI.Variant.BUTCHER: "BUTCHER - HEAVY CLEAVER SWINGS. BAIT THE WIND-UP, THEN PUNISH THE RECOVERY.",
	ZombieAI.Variant.SIEGE_BRUTE: "SIEGE BRUTE - ARMOURED BULK THAT SHRUGS OFF BODY SHOTS. KEEP MOVING AND GO FOR THE HEAD.",
	ZombieAI.Variant.SHIELD_TROOPER: "RIOT SHIELD - FRONTAL ROUNDS RING OFF THE PLATE. SHOOT THE SHINS, FLANK IT, OR BLOW / SHOCK THE SHIELD AWAY.",
	ZombieAI.Variant.HELLHOUND: "HELLHOUNDS - FAST FLANKING PAIRS. HEADSHOT OR SHOVE THE POUNCE, THEN FINISH THEM ON THE GROUND.",
}


func _connect_hud() -> void:
	hud.start_requested.connect(start_game)
	hud.start_daylight_requested.connect(start_game_daylight)
	hud.restart_requested.connect(restart_game)
	hud.quit_to_title_requested.connect(quit_to_title)
	hud.graphics_action.connect(_on_hud_graphics_action)
	hud.option_action.connect(_on_option_action)
	hud.open_settings_requested.connect(func(): _open_overlay("settings"))
	hud.settings_closed.connect(_on_settings_closed)
	hud.open_inventory_requested.connect(_open_inventory)
	hud.inventory_action.connect(_on_inventory_action)
	hud.inventory_closed.connect(_close_all_overlays)
	hud.dev_action.connect(_on_dev_action)
	hud.dev_closed.connect(_close_all_overlays)
	call_deferred("_inject_dev_boss_buttons")
	hud.continue_endless_requested.connect(continue_endless)
	hud.new_run_requested.connect(restart_game)
	hud.open_feedback_requested.connect(func(): _open_overlay("feedback"))
	hud.feedback_action.connect(_on_feedback_action)
	hud.feedback_closed.connect(_close_all_overlays)
	hud.boot_mode_requested.connect(switch_boot_mode)


func _post_player_setup(defer_extra_audio := false) -> void:
	player.player_died.connect(_on_player_died)
	player.hit_confirmed.connect(_on_hit_confirmed)
	player.status_message.connect(func(msg):
		hud.show_toast(msg)
		if feedback:
			feedback.log_event(str(msg)))
	player.score_event.connect(_on_score_event)
	player.feed_message.connect(func(msg): hud.show_toast(msg))
	combat = CombatDirector.new()
	combat.name = "CombatDirector"
	render_vp.add_child(combat)
	combat.player = player
	DestructibleProp.game_manager = self
	if not (defer_extra_audio and OS.has_feature("web")):
		_ensure_feedback_manager()
	elif not deterministic_mode and not bench_mode and DisplayServer.get_name() != "headless":
		# Web staged Title boot: defer FeedbackManager compile & sync by 12s so it never slows Title boot or pack_ch1!
		get_tree().create_timer(12.0, true).timeout.connect(_startup_feedback_sync)
	if not defer_extra_audio:
		_setup_world_audio()
		# AAA on-demand streaming: only load tiny extra enemy audio at boot; special zombie kit GLBs stream lazily on spawn!
		ZombieAI._ensure_extra_audio()
	_load_settings()
	_apply_options()
	hud.set_best_record(best_wave, best_kills)


static func _get_feedback_script() -> GDScript:
	return FeedbackManagerScript


func _ensure_feedback_manager() -> void:
	if feedback != null:
		return
	feedback = FeedbackManagerScript.new()
	feedback.name = "FeedbackManager"
	feedback.game_manager = self
	add_child(feedback)
	feedback.setup(render_vp.get_texture(), hud.post_mat if hud else null)
	feedback.live_recording_finished.connect(_on_live_recording_finished)
	feedback.upload_finished.connect(_on_feedback_upload_finished)
	feedback.server_tickets_loaded.connect(_on_feedback_server_tickets_loaded)
	feedback.sync_finished.connect(_on_feedback_sync_finished)
	feedback.server_status_changed.connect(_on_feedback_server_status)
	if not deterministic_mode and not bench_mode and DisplayServer.get_name() != "headless" and not OS.has_feature("web"):
		# Shortly after startup: send tickets that never reached the server (offline, or filed on an older
		# desktop build that only saved locally). Automated / headless runs never touch the network.
		get_tree().create_timer(4.0, true).timeout.connect(_startup_feedback_sync)


func _startup_feedback_sync() -> void:
	if OS.has_feature("web") and feedback == null:
		_ensure_feedback_manager()
	if feedback:
		feedback.sync_pending_tickets()
		feedback.fetch_server_tickets()


func _load_settings() -> void:
	_auto_graphics_chosen = false
	opt_auto_graphics = boot_mode == "campaign"
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) != OK:
		return
	if cf.has_section_key("game", "auto_graphics"):
		_auto_graphics_chosen = true
		opt_auto_graphics = bool(cf.get_value("game", "auto_graphics"))
		_auto_graphics_saved = opt_auto_graphics
	opt_sens = clampf(float(cf.get_value("game", "sens", opt_sens)), 0.3, 3.0)
	opt_ads_sens = clampf(float(cf.get_value("game", "ads_sens", opt_ads_sens)), 0.3, 1.0)
	opt_fov = clampf(float(cf.get_value("game", "fov", opt_fov)), 80.0, 110.0)
	opt_volume = clampi(int(cf.get_value("game", "volume", opt_volume)), 0, 100)
	opt_crosshair = bool(cf.get_value("game", "crosshair", opt_crosshair))
	opt_ads_reticle = bool(cf.get_value("game", "ads_reticle", opt_ads_reticle))
	opt_hud_immersive = bool(cf.get_value("game", "hud_immersive", opt_hud_immersive))
	opt_invert_y = bool(cf.get_value("game", "invert_y", opt_invert_y))
	opt_bodycam = clampi(int(cf.get_value("game", "bodycam", opt_bodycam)), 0, 100)
	opt_grain = clampi(int(cf.get_value("game", "grain", opt_grain)), 0, 2)
	opt_vsync = bool(cf.get_value("game", "vsync", opt_vsync))
	opt_real_bodycam = bool(cf.get_value("game", "real_bodycam", opt_real_bodycam))
	opt_real_crosshair = bool(cf.get_value("game", "real_crosshair", opt_real_crosshair))
	opt_raw_hud = bool(cf.get_value("game", "raw_hud", opt_raw_hud))
	best_wave = int(cf.get_value("record", "wave", 0))
	best_kills = int(cf.get_value("record", "kills", 0))


func _save_settings() -> void:
	if deterministic_mode or bench_mode:
		return
	var cf := ConfigFile.new()
	cf.load(SETTINGS_PATH)  # keep sections owned elsewhere (e.g. [feedback] server_url)
	cf.set_value("game", "sens", opt_sens)
	cf.set_value("game", "ads_sens", opt_ads_sens)
	cf.set_value("game", "fov", opt_fov)
	cf.set_value("game", "volume", opt_volume)
	cf.set_value("game", "crosshair", opt_crosshair)
	cf.set_value("game", "ads_reticle", opt_ads_reticle)
	cf.set_value("game", "hud_immersive", opt_hud_immersive)
	cf.set_value("game", "invert_y", opt_invert_y)
	cf.set_value("game", "bodycam", opt_bodycam)
	cf.set_value("game", "grain", opt_grain)
	cf.set_value("game", "vsync", opt_vsync)
	cf.set_value("game", "real_bodycam", opt_real_bodycam)
	cf.set_value("game", "real_crosshair", opt_real_crosshair)
	cf.set_value("game", "raw_hud", opt_raw_hud)
	if _auto_graphics_chosen:
		cf.set_value("game", "auto_graphics", _auto_graphics_saved)
	cf.set_value("record", "wave", best_wave)
	cf.set_value("record", "kills", best_kills)
	cf.save(SETTINGS_PATH)


## Pushes BODYCAM MODE to every system that changes with it. Lighting, grade and HUD only switch outside the automated
## deterministic / benchmark runs (their captures and numbers stay comparable); the player camera itself is gated by
## PlayerBodycam.deterministic_camera, so verification views and hit rays never move.
func _real_look_on() -> bool:
	return opt_real_bodycam and not deterministic_mode and not bench_mode


func _apply_real_bodycam_mode() -> void:
	var look_on := _real_look_on()
	if player:
		player.real_bodycam_mode = opt_real_bodycam
	if world and world.has_method("set_real_bodycam_lighting"):
		world.set_real_bodycam_lighting(look_on)
	ZombieAI.eyeshine_enabled = look_on
	if hud:
		hud.set_real_bodycam_mode(look_on, opt_raw_hud)
		if hud.post_mat:
			hud.post_mat.set_shader_parameter("raw_bodycam_mix", 1.0 if look_on else 0.0)


func get_fisheye_strength() -> float:
	return 0.212 * float(opt_bodycam) / 100.0


func _apply_options() -> void:
	if not OS.has_feature("web") and not bench_mode:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if opt_vsync else DisplayServer.VSYNC_DISABLED)
		_update_fps_governance()
	if player:
		player.mouse_sens = 0.0022 * opt_sens
		player.ads_sens_mult = opt_ads_sens
		player.base_fov = opt_fov
		player.invert_y = opt_invert_y
	_apply_real_bodycam_mode()
	var master := AudioServer.get_bus_index("Master")
	if master >= 0:
		AudioServer.set_bus_mute(master, opt_volume <= 0)
		AudioServer.set_bus_volume_db(master, linear_to_db(maxf(float(opt_volume) / 100.0, 0.001)))
	if hud:
		hud.show_crosshair = opt_real_crosshair if _real_look_on() else opt_crosshair
		hud.show_ads_reticle = opt_ads_reticle
		hud.immersive_hud = opt_hud_immersive
		if hud.post_mat and not deterministic_mode:
			hud.post_mat.set_shader_parameter("grain_strength", float(GRAIN_VALS[opt_grain]))
			hud.post_mat.set_shader_parameter("ca_strength", 0.0068 * float(opt_bodycam) / 100.0)
		hud.update_option_labels({
			"sens": "%.1f×" % opt_sens,
			"ads_sens": "%d%%" % int(round(opt_ads_sens * 100.0)),
			"fov": "%d°" % int(opt_fov),
			"volume": ("%d%%" % opt_volume) if opt_volume > 0 else "MUTED",
			"real_bodycam": "REAL BODYCAM" if opt_real_bodycam else "CLASSIC TACTICAL",
			"crosshair": "ON" if (opt_real_crosshair if opt_real_bodycam else opt_crosshair) else "OFF",
			"ads_reticle": "ON" if opt_ads_reticle else "OFF",
			"hud_mode": "IMMERSIVE" if opt_hud_immersive else ("RAW FOOTAGE" if (opt_real_bodycam and opt_raw_hud) else "STANDARD"),
			"invert_y": "ON" if opt_invert_y else "OFF",
			"bodycam": ("%d%%" % opt_bodycam) if opt_bodycam > 0 else "OFF",
			"grain": GRAIN_NAMES[opt_grain],
		})


func _on_option_action(key: String, dir: int) -> void:
	match key:
		"sens": opt_sens = clampf(snappedf(opt_sens + 0.1 * dir, 0.1), 0.3, 3.0)
		"ads_sens": opt_ads_sens = clampf(snappedf(opt_ads_sens + 0.05 * dir, 0.01), 0.3, 1.0)
		"fov": opt_fov = clampf(opt_fov + 2.0 * dir, 80.0, 110.0)
		"volume": opt_volume = clampi(opt_volume + 10 * dir, 0, 100)
		"real_bodycam": opt_real_bodycam = not opt_real_bodycam
		"crosshair":
			if opt_real_bodycam:
				opt_real_crosshair = not opt_real_crosshair
			else:
				opt_crosshair = not opt_crosshair
		"ads_reticle": opt_ads_reticle = not opt_ads_reticle
		"hud_mode":
			if opt_real_bodycam:
				# RAW FOOTAGE -> STANDARD -> IMMERSIVE -> RAW FOOTAGE (reversed with the left arrow)
				var cur := 2 if opt_hud_immersive else (0 if opt_raw_hud else 1)
				var nxt := posmod(cur + dir, 3)
				opt_hud_immersive = nxt == 2
				if nxt != 2:
					opt_raw_hud = nxt == 0
			else:
				opt_hud_immersive = not opt_hud_immersive
		"invert_y": opt_invert_y = not opt_invert_y
		"bodycam": opt_bodycam = clampi(opt_bodycam + 20 * dir, 0, 100)
		"grain": opt_grain = posmod(opt_grain + dir, GRAIN_NAMES.size())
	_apply_options()
	_save_settings()


func quit_to_title() -> void:
	if zombies_root == null or player == null or world == null:
		return
	get_tree().paused = false
	game_active = false
	_reset_run_state()
	if hud.defeat_panel:
		hud.defeat_panel.visible = false
	if hud.victory_panel: hud.victory_panel.visible = false
	if hud.settings_panel: hud.settings_panel.visible = false
	if hud.inventory_panel: hud.inventory_panel.visible = false
	if hud.dev_panel: hud.dev_panel.visible = false
	if hud.feedback_panel: hud.feedback_panel.visible = false
	hud.title_panel.visible = true
	if campaign:
		campaign.show_title()
	hud.set_best_record(best_wave, best_kills)
	player.input_enabled = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _reset_run_state() -> void:
	_hint_shown.clear()
	if feedback:
		if feedback.is_recording():
			_fb_open_on_finish = false
			feedback.stop_live_recording(false)
		feedback.clear_buffer()
		feedback.invalidate_pre_pause()
	for c in zombies_root.get_children():
		c.queue_free()
	_active_attackers.clear()
	_recent_spawns.clear()
	_clear_drops()
	if combat:
		combat.clear_all()
	wave_pause_timer = 0.0
	zombies_to_spawn = 0
	player.heal_full(true)
	_place_at_start()
	player.pitch = 0.0
	apply_transition_graphics() # a reset is a safe moment for any pending render-target change
	if campaign:
		campaign.reset_chapter()
	points = 600
	kills = 0
	headshots = 0
	run_time = 0.0
	points_earned = 0
	_kill_chain = 0
	_obj_cache.clear()
	power_restored = false
	world.set_asylum_power(false)
	if world.sawmill_gate_open:
		world.sawmill_gate_open = false
		for sp: Vector3 in world.sawmill_spawn_points:
			world.spawn_points.erase(sp)
	if world.boiler_gate_open:
		world.boiler_gate_open = false
		for sp: Vector3 in world.boiler_spawn_points:
			world.spawn_points.erase(sp)
	if world.morgue_gate_open:
		world.morgue_gate_open = false
		for sp: Vector3 in world.morgue_spawn_points:
			world.spawn_points.erase(sp)
	if world.biolab_gate_open:
		world.biolab_gate_open = false
		for sp: Vector3 in world.biolab_spawn_points:
			world.spawn_points.erase(sp)
	world.biolab_morgue_gate_open = false
	_sector_last = ""
	_sector_shown.clear()
	_reset_wave_systems()
	for inter: InteractableObject in world.interactables:
		if is_instance_valid(inter) and inter.has_method("reset_state"):
			inter.reset_state()
	_reset_extraction()
	if is_inside_tree():
		get_tree().call_group("destructible_props", "reset_prop")
		get_tree().call_group("swinging_lights", "reset_swing")


func _on_score_event(kind: String, amount: int) -> void:
	add_points(amount)
	if hud:
		hud.push_points(amount, kind)


func _alive_of(v: ZombieAI.Variant) -> int:
	var n := 0
	for c in zombies_root.get_children():
		if c is ZombieAI and not c.dead and c.variant == v:
			n += 1
	return n


## Next wave's scripted specials first (Butcher w2, Siege Brute + Hellhounds w3, Riot Bruiser + Shield w4),
## then every other kit that wave's roster can roll.
func _queue_kit_prewarm(next_wave: int) -> void:
	var order: Array = []
	match next_wave:
		2: order = [ZombieAI.Variant.BUTCHER, ZombieAI.Variant.EXPLODER, ZombieAI.Variant.SPITTER]
		3: order = [ZombieAI.Variant.SIEGE_BRUTE, ZombieAI.Variant.HELLHOUND, ZombieAI.Variant.RUNNER, ZombieAI.Variant.SCREAMER]
		_: order = [ZombieAI.Variant.BRUISER, ZombieAI.Variant.SHIELD_TROOPER, ZombieAI.Variant.HELLHOUND, ZombieAI.Variant.RUNNER, ZombieAI.Variant.SCREAMER]
	for v in order + ZombieAI.KIT_PATHS.keys():
		for pth in ZombieAI.variant_asset_paths(int(v)):
			if not _kit_prewarm_queue.has(pth):
				_kit_prewarm_queue.append(pth)
	_kit_prewarm_t = 0.6


func _tick_kit_prewarm(delta: float) -> void:
	if _kit_prewarm_queue.is_empty():
		return
	_kit_prewarm_t -= delta
	if _kit_prewarm_t > 0.0:
		return
	_kit_prewarm_t = 0.35
	while not _kit_prewarm_queue.is_empty():
		if ZombieAI.prewarm_asset(_kit_prewarm_queue.pop_front()):
			break


func _pick_wave_variant() -> ZombieAI.Variant:
	# Weighted roster per wave, with caps on the specials so a wave never becomes three screamers and two bruisers
	var w := wave
	var table: Array = []
	if w <= 1:
		table = [[ZombieAI.Variant.ASYLUM_PATIENT, 100]]
	elif w == 2:
		table = [[ZombieAI.Variant.ASYLUM_PATIENT, 52], [ZombieAI.Variant.TACTICAL_SOLDIER, 24], [ZombieAI.Variant.EXPLODER, 9], [ZombieAI.Variant.SPITTER, 9], [ZombieAI.Variant.BUTCHER, 6]]
	elif w == 3:
		table = [[ZombieAI.Variant.ASYLUM_PATIENT, 30], [ZombieAI.Variant.TACTICAL_SOLDIER, 20], [ZombieAI.Variant.RUNNER, 17], [ZombieAI.Variant.EXPLODER, 9], [ZombieAI.Variant.SPITTER, 9], [ZombieAI.Variant.SCREAMER, 7], [ZombieAI.Variant.BUTCHER, 5], [ZombieAI.Variant.SIEGE_BRUTE, 3], [ZombieAI.Variant.HELLHOUND, 6]]
	else:
		table = [[ZombieAI.Variant.ASYLUM_PATIENT, 22], [ZombieAI.Variant.TACTICAL_SOLDIER, 18], [ZombieAI.Variant.RUNNER, 19], [ZombieAI.Variant.EXPLODER, 9], [ZombieAI.Variant.SPITTER, 10], [ZombieAI.Variant.SCREAMER, 6], [ZombieAI.Variant.BRUISER, 7], [ZombieAI.Variant.BUTCHER, 6], [ZombieAI.Variant.SIEGE_BRUTE, 4], [ZombieAI.Variant.SHIELD_TROOPER, 7], [ZombieAI.Variant.HELLHOUND, 8]]
	var caps := {
		ZombieAI.Variant.BRUISER: 1 + (1 if w >= 7 else 0),
		ZombieAI.Variant.SCREAMER: 1,
		ZombieAI.Variant.SPITTER: 2 + (1 if w >= 6 else 0),
		ZombieAI.Variant.EXPLODER: 2,
		ZombieAI.Variant.BUTCHER: 1 + (1 if w >= 6 else 0),
		ZombieAI.Variant.SIEGE_BRUTE: 1 + (1 if w >= 9 else 0),
		ZombieAI.Variant.SHIELD_TROOPER: 1 + (1 if w >= 6 else 0) + (1 if w >= 10 else 0),
		ZombieAI.Variant.HELLHOUND: 2 + (2 if w >= 7 else 0) + (2 if w >= 11 else 0),
	}
	# The three heavies share one budget so a wave never stacks a Bruiser, a Butcher and a Siege Brute on the player
	var heavy_alive := _alive_of(ZombieAI.Variant.BRUISER) + _alive_of(ZombieAI.Variant.BUTCHER) + _alive_of(ZombieAI.Variant.SIEGE_BRUTE)
	var heavy_cap := (1 if w <= 3 else 2) + (1 if w >= 8 else 0)
	var total := 0
	var usable: Array = []
	for row in table:
		var v: ZombieAI.Variant = row[0]
		if caps.has(v) and _alive_of(v) >= int(caps[v]):
			continue
		if heavy_alive >= heavy_cap and (v == ZombieAI.Variant.BRUISER or v == ZombieAI.Variant.BUTCHER or v == ZombieAI.Variant.SIEGE_BRUTE):
			continue
		usable.append(row)
		total += int(row[1])
	if usable.is_empty() or total <= 0:
		return ZombieAI.Variant.ASYLUM_PATIENT
	var roll := randi() % total
	for row in usable:
		roll -= int(row[1])
		if roll < 0:
			return row[0]
	return ZombieAI.Variant.ASYLUM_PATIENT


## Name used by the design brief for the roster roll
func _pick_variant_for_wave() -> ZombieAI.Variant:
	return _pick_wave_variant()


func _wave_hp_scale() -> float:
	# Mirror of ZombieAI.apply_wave_scaling (kept for callers that only want the multiplier)
	if wave < 3:
		return 1.0
	return minf(1.0 + 0.10 * float(clampi(wave - 2, 0, 6)) + 0.14 * float(maxi(0, wave - 8)), 2.8)


## Simultaneous live-zombie cap. Desktop: 10 (w1) -> 18 (w3) -> 26 (w6) -> 36 (w10+); WebGL2: 8 -> 14 -> 20 -> 24.
## The far-LOD throttling in ZombieAI (animation / nav / springs past 24 m) is what keeps 24-36 bodies affordable.
func max_alive_for_wave(w: int) -> int:
	var keys: Array = [[1, 8.0], [3, 14.0], [6, 20.0], [10, 24.0]] if OS.has_feature("web") else [[1, 10.0], [3, 18.0], [6, 26.0], [10, 36.0]]
	if w <= int(keys[0][0]):
		return int(keys[0][1])
	for i in range(keys.size() - 1):
		var a: Array = keys[i]
		var b: Array = keys[i + 1]
		if w <= int(b[0]):
			var t := float(w - int(a[0])) / float(int(b[0]) - int(a[0]))
			return int(round(lerpf(float(a[1]), float(b[1]), t)))
	return int(keys[keys.size() - 1][1])


## HELLHOUND RUSH: a howling burst of hounds with runners in their wake, off the regular spawn clock.
func _hellhound_rush(first_pick: Dictionary) -> void:
	var cap := max_alive_for_wave(wave) + 4
	var n_h := 3 + (1 if wave >= 7 else 0) + (1 if wave >= 11 else 0)
	var spawned := 0
	for i in range(n_h + 2):
		if get_living_zombies() >= cap:
			break
		var pk := first_pick if i == 0 else _pick_fair_spawn_point()
		if not pk.get("ok", false):
			continue
		var v := ZombieAI.Variant.HELLHOUND if i < n_h else ZombieAI.Variant.RUNNER
		var z := spawn_zombie_at(pk["pos"], v, float(pk.get("yaw", 0.0)), true)
		z.enrage(6.0)
		spawned += 1
	if hud and spawned > 0:
		hud.show_banner("HELLHOUND RUSH", "THE PACK IS LOOSE — WATCH YOUR FLANKS", Color(0.95, 0.42, 0.18), 2.6)


func spawn_reinforcements(_caller: ZombieAI, count: int) -> void:
	# A scream calls a few extra bodies out of the dark. They do not count against the wave total.
	if not game_active or player == null or player.dead:
		return
	var cap := max_alive_for_wave(wave) + 2
	for _i in range(count):
		if get_living_zombies() >= cap:
			return
		var pick := _pick_fair_spawn_point()
		if not pick.get("ok", false):
			return
		var v := ZombieAI.Variant.RUNNER if randf() < 0.4 else ZombieAI.Variant.ASYLUM_PATIENT
		var z := spawn_zombie_at(pick["pos"], v, float(pick.get("yaw", 0.0)), true)
		z.enrage(8.0)
	if hud:
		hud.show_toast("THE SCREAM IS DRAWING MORE OF THEM")


func _find_interactable(kind: int, gate_id := "") -> InteractableObject:
	var key := "%d:%s" % [kind, gate_id]
	if _obj_cache.has(key) and is_instance_valid(_obj_cache[key]):
		return _obj_cache[key]
	for inter: InteractableObject in world.interactables:
		if is_instance_valid(inter) and inter.kind == kind and (gate_id == "" or inter.gate_id == gate_id):
			_obj_cache[key] = inter
			return inter
	return null


func get_objective() -> Dictionary:
	# The next sensible thing to do, with a world position for the compass marker
	if not game_active or world == null or player == null:
		return {}
	if extraction_active:
		var lz := _find_interactable(InteractableObject.Kind.EXFIL_RADIO)
		var hold_txt := "HOLD THE EXTRACTION ZONE  ·  EVAC T-%02d" % ceili(maxf(extraction_t, 0.0))
		return {"text": hold_txt, "pos": lz.global_position} if lz else {"text": hold_txt}
	if not power_restored:
		var gen := _find_interactable(InteractableObject.Kind.GENERATOR)
		if gen:
			return {"text": "RESTORE POWER — START THE GENERATOR", "pos": gen.global_position}
	var any_gate := world.boiler_gate_open or world.morgue_gate_open or world.sawmill_gate_open
	var any_up := false
	for u in player.upgraded_weapons:
		if u:
			any_up = true
			break
	if not world.sawmill_gate_open and (any_gate or points >= 750):
		var sg := _find_interactable(InteractableObject.Kind.BREACH_GATE, "sawmill")
		if sg:
			return {"text": "BREACH THE SAWMILL GATE — ARMORY BENCH BEYOND  (%d PTS)" % sg.cost, "pos": sg.global_position}
	if not any_gate:
		var bg := _find_interactable(InteractableObject.Kind.BREACH_GATE, "boiler")
		if bg:
			return {"text": "EARN %d PTS AND BREACH A WING GATE" % bg.cost, "pos": bg.global_position}
	if world.sawmill_gate_open and not any_up:
		var bench := _find_interactable(InteractableObject.Kind.UPGRADE_BENCH)
		if bench:
			return {"text": "UPGRADE A WEAPON AT THE ARMORY BENCH  (%d PTS)" % bench.cost, "pos": bench.global_position}
	if wave >= InteractableObject.EXFIL_MIN_WAVE and not extraction_done:
		var radio := _find_interactable(InteractableObject.Kind.EXFIL_RADIO)
		if radio:
			return {"text": "CALL EXTRACTION ON THE FIELD RADIO — COURTYARD LZ", "pos": radio.global_position}
	return {"text": "HOLD OUT — SURVIVE THE WAVE"}


func _clear_drops() -> void:
	for d in _drops:
		if is_instance_valid(d.get("node")):
			(d["node"] as Node).queue_free()
	_drops.clear()


func _maybe_spawn_drop(z: ZombieAI) -> void:
	if _drops.size() >= MAX_DROPS or world == null or not game_active:
		return
	var roll := randf()
	var kind := ""
	# Low on health or ammo makes the matching drop more likely, so a bad stretch can turn around
	var hp_need := 1.0 - player.health / maxf(player.max_health, 1.0)
	var cw := player.current_weapon
	var ammo_need := 0.0
	if not bool(PlayerBodycam.WEAPONS[cw].get("is_melee", false)):
		ammo_need = 1.0 - clampf(float(player.ammo_reserve[cw]) / maxf(float(PlayerBodycam.WEAPONS[cw]["reserve_max"]), 1.0), 0.0, 1.0)
	var p_med := 0.03 + 0.07 * hp_need
	var p_ammo := 0.05 + 0.09 * ammo_need
	if z.variant == ZombieAI.Variant.BRUISER or z.variant == ZombieAI.Variant.BUTCHER or z.variant == ZombieAI.Variant.SIEGE_BRUTE:
		p_ammo = 1.0
	if roll < p_med:
		kind = "medkit"
	elif roll < p_med + p_ammo:
		kind = "ammo"
	if kind == "":
		return
	_spawn_drop_at(kind, z.global_position)


func _spawn_drop_at(kind: String, at_pos: Vector3) -> bool:
	if _drops.size() >= MAX_DROPS or world == null:
		return false
	var glb_key := "medical_box" if kind == "medkit" else "ammo_box"
	if not world.glbs.has(glb_key) or world.glbs[glb_key] == null:
		return false
	var pos := at_pos
	var space := world.get_world_3d().direct_space_state if world.is_inside_tree() else null
	if space:
		var q := PhysicsRayQueryParameters3D.create(pos + Vector3(0, 1.2, 0), pos + Vector3(0, -4.0, 0), 1)
		var res := space.intersect_ray(q)
		if res.is_empty():
			return false
		pos = res["position"]
	var node := Node3D.new()
	var inst: Node3D = world.glbs[glb_key].instantiate()
	inst.scale = Vector3.ONE * (0.75 if kind == "medkit" else 0.9)
	inst.rotation.y = randf() * TAU
	for sb in inst.find_children("*", "CollisionObject3D", true, false):
		(sb as CollisionObject3D).collision_layer = 0
		(sb as CollisionObject3D).collision_mask = 0
	node.add_child(inst)
	var light: OmniLight3D = null
	if not OS.has_feature("web"):
		light = OmniLight3D.new()
		light.light_color = Color(0.45, 1.0, 0.55) if kind == "medkit" else Color(1.0, 0.82, 0.42)
		light.light_energy = 0.9
		light.omni_range = 2.4
		light.shadow_enabled = false
		light.light_volumetric_fog_energy = 0.0
		light.light_bake_mode = Light3D.BAKE_DISABLED
		light.position = Vector3(0.0, 0.55, 0.0)
		node.add_child(light)
	zombies_root.get_parent().add_child(node)
	node.global_position = pos
	_drops.append({"node": node, "kind": kind, "age": 0.0, "light": light})
	return true


func _update_drops(delta: float) -> void:
	var i := _drops.size() - 1
	while i >= 0:
		var d: Dictionary = _drops[i]
		var node := d["node"] as Node3D
		d["age"] = float(d["age"]) + delta
		var gone := not is_instance_valid(node) or float(d["age"]) > DROP_LIFETIME
		if not gone:
			var l := d.get("light") as OmniLight3D
			if l and is_instance_valid(l):
				var left := DROP_LIFETIME - float(d["age"])
				var blink := 1.0 if left > 8.0 else (0.35 + 0.65 * absf(sin(float(d["age"]) * 6.0)))
				l.light_energy = (0.8 + 0.25 * sin(float(d["age"]) * 3.0)) * blink
			var to := node.global_position - player.global_position
			if Vector2(to.x, to.z).length() < 1.25 and absf(to.y) < 1.6 and not player.dead:
				if _collect_drop(str(d["kind"])):
					gone = true
		if gone:
			if is_instance_valid(node):
				node.queue_free()
			_drops.remove_at(i)
		i -= 1


func _collect_drop(kind: String) -> bool:
	if kind == "medkit":
		if player.health >= player.max_health - 1.0:
			return false
		player.health = minf(player.max_health, player.health + 50.0)
		hud.show_toast("FIELD DRESSING APPLIED  +50 HP")
		hud.play_ui("ui_buy", 1.1)
		return true
	var gave := false
	var slots: Array[int] = []
	for idx: int in player.firearm_slots:
		slots.append(idx)
	if player.special_slot >= 0 and not player.is_no_refill_weapon(player.special_slot):
		slots.append(player.special_slot)
	for idx: int in slots:
		var cap := int(PlayerBodycam.WEAPONS[idx]["reserve_max"])
		if player.ammo_reserve[idx] < cap:
			player.ammo_reserve[idx] = mini(cap, player.ammo_reserve[idx] + maxi(2, player.get_weapon_mag_size(idx) * 2))
			gave = true
	if not gave:
		return false
	hud.show_toast("AMMUNITION RECOVERED")
	hud.play_ui("ui_buy", 0.92)
	return true


func _update_low_health_audio() -> void:
	if player == null or player.sfx_heart == null or player.sfx_heart.stream == null:
		return
	var frac := player.health / maxf(player.max_health, 1.0)
	var want := game_active and not player.dead and frac < 0.42
	if want:
		if not player.sfx_heart.playing:
			player.sfx_heart.play()
		player.sfx_heart.volume_db = lerpf(-4.0, -16.0, clampf(frac / 0.42, 0.0, 1.0))
		player.sfx_heart.pitch_scale = lerpf(1.22, 0.92, clampf(frac / 0.42, 0.0, 1.0))
	elif player.sfx_heart.playing:
		player.sfx_heart.stop()


func _format_time(t: float) -> String:
	var s := int(t)
	return "%d:%02d" % [int(s / 60.0), s % 60]


# ---------------------------------------------------------------------------------------------------------------------
# World events: bodycam boot cold-open, generator power surge, breakable-prop salvage
# ---------------------------------------------------------------------------------------------------------------------

const EXTRACTION_DURATION := 60.0
const EXTRACTION_AUTO_WAVE := 5
const CHOPPER_APPROACH_T := 25.0
const WARDEN_NAME := "WARDEN JUGGERNAUT"
const RAVAGER_NAME := "THE RAVAGER"
const WARDEN_BONUS := 1000
const RAVAGER_BONUS := 1200
const EXTRACTION_BONUS := 1500
var bosses: Array[ZombieAI] = []
var _boss_paid: Dictionary = {}
var _next_extraction_wave: int = EXTRACTION_AUTO_WAVE
var _mall_centroid: Vector3 = Vector3.INF


const BOSS_PAIRS := [["warden", "ravager"], ["surgeon", "incinerator"], ["incinerator", "ravager"], ["warden", "surgeon"]]
const BOSS_ROTATION := ["surgeon", "incinerator", "ravager", "warden"]
const SURGEON_BONUS := 1100
const INCINERATOR_BONUS := 1300


## Bosses per wave: 3 THE SURGEON, 5 (extraction) WARDEN, 7 INCINERATOR X-09, 9 THE RAVAGER. From wave 10 every extraction
## window is a boss pair (cycling), waves ending in 2 / 7 bring one rotating boss and waves ending in 4 / 9 a pair.
func _boss_plan_for_wave(w: int) -> Array:
	if w >= EXTRACTION_AUTO_WAVE and w % EXTRACTION_AUTO_WAVE == 0:
		if w == EXTRACTION_AUTO_WAVE:
			return ["warden"]
		return (BOSS_PAIRS[(w / EXTRACTION_AUTO_WAVE - 2) % BOSS_PAIRS.size()] as Array).duplicate()
	match w:
		3:
			return ["surgeon"]
		7:
			return ["incinerator"]
		9:
			return ["ravager"]
	if w > 10:
		var r := (w / EXTRACTION_AUTO_WAVE) % BOSS_ROTATION.size()
		if w % EXTRACTION_AUTO_WAVE == 2:
			return [BOSS_ROTATION[r]]
		if w % EXTRACTION_AUTO_WAVE == 4:
			return [BOSS_ROTATION[r], BOSS_ROTATION[(r + 1) % BOSS_ROTATION.size()]]
	return []


func _boss_title(arche: String) -> String:
	return str(ZombieAI.BOSS_NAMES.get(arche, WARDEN_NAME))


func _boss_bonus(arche: String) -> int:
	match arche:
		"ravager":
			return RAVAGER_BONUS
		"surgeon":
			return SURGEON_BONUS
		"incinerator":
			return INCINERATOR_BONUS
	return WARDEN_BONUS


func _boss_intro_line(arche: String) -> String:
	match arche:
		"ravager":
			return "LEAPING BONE-SCYTHE PREDATOR — KEEP MOVING"
		"surgeon":
			return "PATIENT ZERO BIO-ARCHITECT — SHOOT THE SERUM TANKS ON ITS BACK"
		"incinerator":
			return "HAZMAT SCORCHER — DETONATE THE FUEL PACK, STAY OUT OF THE JET"
	return "ARMOURED JUGGERNAUT — KNOCK THE HELMET OFF"


## Spawns the body for a boss archetype and turns it into that boss.
func _spawn_boss_body(arche: String, pos: Vector3, yaw: float) -> ZombieAI:
	var z: ZombieAI = null
	match arche:
		"ravager":
			z = spawn_zombie_at(pos, ZombieAI.Variant.TACTICAL_SOLDIER, yaw, true)
			z.make_boss_ravager()
		"surgeon":
			z = spawn_zombie_at(pos, ZombieAI.Variant.ASYLUM_PATIENT, yaw, true)
			z.make_boss_surgeon()
		"incinerator":
			z = spawn_zombie_at(pos, ZombieAI.Variant.BRUISER, yaw, true)
			z.make_boss_incinerator()
		_:
			z = spawn_zombie_at(pos, ZombieAI.Variant.BRUISER, yaw, true)
			z.make_boss_warden()
	return z


func _boss_titles(plan: Array) -> String:
	var parts := PackedStringArray()
	for a in plan:
		parts.append(_boss_title(str(a)))
	return " + ".join(parts)


func _alive_bosses() -> int:
	var n := 0
	for b in bosses:
		if b != null and is_instance_valid(b) and not b.dead:
			n += 1
	return n


func _lead_boss() -> ZombieAI:
	if warden != null and is_instance_valid(warden) and not warden.dead:
		return warden
	for b in bosses:
		if b != null and is_instance_valid(b) and not b.dead:
			return b
	return null


func _spawn_boss(arche: String) -> ZombieAI:
	if not game_active or player == null or player.dead:
		return null
	var pos := Vector3.ZERO
	var yaw := 0.0
	var pick := _pick_fair_spawn_point()
	if pick.get("ok", false):
		pos = pick["pos"]
		yaw = float(pick.get("yaw", 0.0))
	elif world and not world.spawn_points.is_empty():
		pos = world.spawn_points[0]
	else:
		return null
	var z := _spawn_boss_body(arche, pos, yaw)
	bosses.append(z)
	if hud:
		hud.show_banner("%s INBOUND" % _boss_title(arche), _boss_intro_line(arche), Color(0.95, 0.30, 0.24), 3.6)
	if _sfx_sting and _stream_horn:
		_sfx_sting.stream = _stream_horn
		_sfx_sting.play()
	return z


func _active_mall_spawns() -> Array[Vector3]:
	var out: Array[Vector3] = []
	if world == null:
		return out
	var raw: Variant = world.get("mall_spawns")
	if not (raw is Array) or (raw as Array).is_empty():
		return out
	if not _mall_centroid.is_finite():
		var c := Vector3.ZERO
		for p in raw:
			c += p as Vector3
		_mall_centroid = c / float((raw as Array).size())
	for p in raw:
		if world.spawn_points.has(p):
			out.append(p as Vector3)
	return out

var extraction_active: bool = false
var extraction_done: bool = false
var extraction_t: float = 0.0
var warden: ZombieAI = null
var _warden_spawned: bool = false
var _warden_paid: bool = false
var _chopper_close: bool = false
var _sfx_world: AudioStreamPlayer = null
var _sfx_sting: AudioStreamPlayer = null
var _chopper_audio: AudioStreamPlayer = null
var _stream_surge: AudioStream = null
var _stream_horn: AudioStream = null


func _setup_world_audio() -> void:
	if _sfx_world != null:
		return
	_sfx_world = AudioStreamPlayer.new()
	_sfx_world.name = "WorldEventSfx"
	_sfx_world.volume_db = -3.0
	add_child(_sfx_world)
	_sfx_sting = AudioStreamPlayer.new()
	_sfx_sting.name = "BossSting"
	_sfx_sting.volume_db = -4.0
	add_child(_sfx_sting)
	_chopper_audio = AudioStreamPlayer.new()
	_chopper_audio.name = "EvacChopper"
	_chopper_audio.volume_db = -40.0
	add_child(_chopper_audio)
	if ResourceLoader.exists("res://assets/audio/power_surge.wav"):
		_stream_surge = load("res://assets/audio/power_surge.wav")
	if ResourceLoader.exists("res://assets/audio/boss_horn.wav"):
		_stream_horn = load("res://assets/audio/boss_horn.wav")
	if ResourceLoader.exists("res://assets/audio/evac_chopper.wav"):
		var ch := load("res://assets/audio/evac_chopper.wav")
		if ch is AudioStreamWAV:
			ch.loop_mode = AudioStreamWAV.LOOP_FORWARD
			ch.loop_begin = 0
			ch.loop_end = int(round(ch.get_length() * float(ch.mix_rate)))
		_chopper_audio.stream = ch


func _maybe_play_boot() -> void:
	# Diegetic bodycam boot. Never in automated runs: headless, deterministic captures, benchmarks, clean capture mode.
	if hud == null or deterministic_mode or bench_mode:
		return
	if DisplayServer.get_name() == "headless":
		return
	if player and player.deterministic_camera:
		return
	hud.play_boot_sequence()


func _play_power_surge() -> void:
	if _sfx_world and _stream_surge:
		_sfx_world.stream = _stream_surge
		_sfx_world.play()
	if hud:
		hud.play_power_surge(1.2)
	if world:
		world.play_power_surge(1.2)
	if player and is_instance_valid(player):
		player.trauma = minf(1.0, player.trauma + 0.55)


func on_prop_broken(prop: DestructibleProp, at_pos: Vector3) -> void:
	if game_active and prop and player and not player.dead:
		var glassy := prop.prop_type in ["glass", "bottle", "lamp", "frame"]
		player.emit_player_noise(at_pos, 14.0 if glassy else 9.0, "glass" if glassy else "prop_break")
		if campaign:
			campaign.on_prop_broken(prop, at_pos) # no Horde salvage drops in the story campaign
			return
	# Smashed supply crates sometimes hold something worth having
	if not game_active or prop == null or prop.prop_type != "crate" or player == null or player.dead:
		return
	if randf() >= prop.loot_chance:
		return
	var roll := randf()
	var gave := false
	if roll >= 0.5:
		var kind := "medkit" if (roll >= 0.78 and player.health < player.max_health - 1.0) else "ammo"
		gave = _spawn_drop_at(kind, at_pos)
		if gave and hud:
			hud.show_toast("SALVAGED %s FROM THE WRECKAGE" % ("A FIELD DRESSING" if kind == "medkit" else "AMMUNITION"))
	if not gave:
		add_points(50)
		if hud:
			hud.push_points(50, "SALVAGE")


# ---------------------------------------------------------------------------------------------------------------------
# Warden Juggernaut boss + 60s extraction finale
# ---------------------------------------------------------------------------------------------------------------------

func start_extraction() -> bool:
	if extraction_active or extraction_done or not game_active or player == null or player.dead:
		return false
	var plan := _boss_plan_for_wave(maxi(wave, EXTRACTION_AUTO_WAVE) if wave % EXTRACTION_AUTO_WAVE == 0 else EXTRACTION_AUTO_WAVE)
	if plan.is_empty():
		plan = ["warden"]
	extraction_active = true
	extraction_t = EXTRACTION_DURATION
	if feedback:
		feedback.log_event("EXTRACTION CALLED - WARDEN INBOUND")
	_chopper_close = false
	_warden_paid = false
	if _sfx_sting and _stream_horn:
		_sfx_sting.stream = _stream_horn
		_sfx_sting.play()
	if hud:
		hud.show_banner("%s INBOUND" % _boss_titles(plan), "HOLD EXTRACTION ZONE (60s) — THEN EXTRACT OR PUSH DEEPER", Color(0.95, 0.30, 0.24), 4.2)
	if _chopper_audio and _chopper_audio.stream:
		_chopper_audio.volume_db = -34.0
		_chopper_audio.play()
	if world:
		world.set_evac_flares(true)
		for inter: InteractableObject in world.interactables:
			if is_instance_valid(inter) and inter.kind == InteractableObject.Kind.EXFIL_RADIO:
				inter.activated = true
	warden = null
	_warden_spawned = false
	for i in range(plan.size()):
		var arche := str(plan[i])
		if arche == "warden" and warden == null:
			_spawn_warden()
		else:
			var zb := _spawn_boss_raw(arche)
			if warden == null and zb != null:
				warden = zb
				_warden_spawned = true
	return true


func _spawn_warden() -> void:
	var pos := Vector3.ZERO
	var yaw := 0.0
	var pick := _pick_fair_spawn_point()
	if pick.get("ok", false):
		pos = pick["pos"]
		yaw = float(pick.get("yaw", 0.0))
	elif world and not world.spawn_points.is_empty():
		pos = world.spawn_points[0]
	else:
		return
	var z := spawn_zombie_at(pos, ZombieAI.Variant.BRUISER, yaw, true)
	if z == null:
		return
	if z.has_method("make_boss_warden"):
		z.make_boss_warden()
	else:
		# Fallback until the dedicated boss body ships: a heavily armoured riot bruiser
		z.max_health *= 5.0
		z.health = z.max_health
		z.kill_points = 600
	warden = z
	_warden_spawned = true
	if not bosses.has(z):
		bosses.append(z)


## Extraction-window boss without the stand-alone banner (start_extraction shows its own).
func _spawn_boss_raw(arche: String) -> ZombieAI:
	var pick := _pick_fair_spawn_point()
	if not pick.get("ok", false):
		return null
	var z := _spawn_boss_body(arche, pick["pos"], float(pick.get("yaw", 0.0)))
	bosses.append(z)
	return z


func _update_extraction(delta: float) -> void:
	extraction_t = maxf(0.0, extraction_t - delta)
	var lead_alive := warden != null and is_instance_valid(warden) and not warden.dead
	if _warden_spawned and not lead_alive and not _warden_paid:
		_warden_paid = true
		var lead_bonus := _boss_bonus(warden.boss_archetype) if (warden != null and is_instance_valid(warden)) else WARDEN_BONUS
		var lead_name := warden.variant_label() if (warden != null and is_instance_valid(warden)) else WARDEN_NAME
		if warden != null and is_instance_valid(warden):
			_boss_paid[warden.get_instance_id()] = true
		add_points(lead_bonus)
		if hud:
			hud.push_points(lead_bonus, "%s DOWN" % lead_name)
			hud.show_banner("%s DOWN" % lead_name, "HOLD THE LZ — EVAC T-%02d" % ceili(extraction_t), Color(0.96, 0.76, 0.34), 3.0)
	var w_alive := _alive_bosses() > 0 or lead_alive
	if extraction_t <= CHOPPER_APPROACH_T and not _chopper_close:
		_chopper_close = true
		if world:
			world.set_evac_searchlight(true)
		if hud:
			hud.show_toast("EVAC CHOPPER ON APPROACH — SEARCHLIGHT ON THE LZ", 4.0)
	if _chopper_audio and _chopper_audio.playing:
		var want := -30.0
		if extraction_t <= CHOPPER_APPROACH_T:
			want = lerpf(-4.0, -22.0, clampf(extraction_t / CHOPPER_APPROACH_T, 0.0, 1.0))
		_chopper_audio.volume_db = move_toward(_chopper_audio.volume_db, want, delta * 12.0)
	if extraction_t <= 0.0 and not w_alive:
		_complete_extraction()


func _complete_extraction() -> void:
	extraction_active = false
	extraction_done = true
	_next_extraction_wave = (wave / EXTRACTION_AUTO_WAVE + 1) * EXTRACTION_AUTO_WAVE
	if feedback:
		feedback.log_event("EXTRACTION COMPLETE")
	if campaign:
		campaign.on_extraction_complete() # its own ending; Horde records and victory panel stay untouched
		return
	add_points(EXTRACTION_BONUS)
	if hud:
		hud.push_points(EXTRACTION_BONUS, "EXTRACTION")
	var new_best := wave > best_wave or (wave == best_wave and kills > best_kills)
	if new_best and not deterministic_mode:
		best_wave = wave
		best_kills = kills
		_save_settings()
	if player:
		player.input_enabled = false
		if player.has_method("cancel_bow_draw"):
			player.cancel_bow_draw(true)
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if hud:
		hud.show_victory({
			"wave": wave, "kills": kills, "headshots": headshots,
			"hs_pct": int(round(100.0 * float(headshots) / float(maxi(kills, 1)))),
			"accuracy": int(round(100.0 * float(player.shots_hit) / float(maxi(player.shots_fired, 1)))),
			"earned": points_earned, "time": _format_time(run_time),
			"damage_taken": int(player.damage_taken_total), "new_best": new_best,
		})


func continue_endless() -> void:
	if hud and hud.victory_panel:
		hud.victory_panel.visible = false
	_stop_evac_fx()
	get_tree().paused = false
	if game_active and player and not player.dead:
		player.input_enabled = true
		capture_pointer()
	if hud:
		hud.show_banner("PUSHING DEEPER", "NEXT EXTRACTION WINDOW: WAVE %d  ·  THE BOSSES GROW BOLDER" % _next_extraction_wave, Color(0.95, 0.30, 0.24), 3.6)


func _stop_evac_fx() -> void:
	if _chopper_audio and _chopper_audio.playing:
		_chopper_audio.stop()
	if world:
		world.set_evac_searchlight(false)
		world.set_evac_flares(false)


func _reset_extraction() -> void:
	extraction_active = false
	extraction_done = false
	extraction_t = 0.0
	warden = null
	bosses.clear()
	_boss_paid.clear()
	_next_extraction_wave = EXTRACTION_AUTO_WAVE
	_warden_spawned = false
	_warden_paid = false
	_chopper_close = false
	_stop_evac_fx()
	if hud and hud.victory_panel:
		hud.victory_panel.visible = false


# ---------------------------------------------------------------------------------------------------------------------
# Wave 3 systems: boss telemetry / phase call-outs, Field Contracts, Classified Intel, Grid Blackout Surges, Weapon Mastery.
# Everything the Wave 4 HUD needs is published through hud_ctx (see _fill_boss_ctx / _fill_systems_ctx).
# ---------------------------------------------------------------------------------------------------------------------

const BOSS_PHASE2_CALLOUT := {
	"surgeon": ["SURGEON OVERDRIVE", "PHASE 2 — FASTER DASH-SLASHES  ·  ERRATIC BIO-MIST"],
	"incinerator": ["MELTDOWN", "PHASE 2 — VENTING EMBERS  ·  HEAVIER SLAMS  ·  RAPID SLAG"],
	"warden": ["WARDEN ENRAGED", "PHASE 2 — AMPLIFIED SHOCKWAVE SLAMS"],
	"ravager": ["FERAL FRENZY", "PHASE 2 — CHAINED DOUBLE-LUNGE LEAPS"],
}
var _boss_phase_seen: Dictionary = {} # instance id -> last phase announced
var _boss_wp_seen: Dictionary = {}


func _fill_boss_ctx(ctx: Dictionary, lead: ZombieAI) -> void:
	var extra := maxi(0, _alive_bosses() - 1)
	ctx["boss_frac"] = clampf(lead.health / maxf(lead.max_health, 1.0), 0.0, 1.0)
	ctx["boss_name"] = lead.variant_label() + ("  +%d" % extra if extra > 0 else "")
	ctx["boss_subtitle"] = lead.boss_subtitle()
	ctx["boss_phase"] = lead.boss_phase
	ctx["boss_weakpoint_frac"] = lead.boss_weakpoint_frac()
	ctx["boss_weakpoint_label"] = lead.boss_weakpoint_label()
	ctx["boss_extra_count"] = extra


func _fill_systems_ctx(ctx: Dictionary) -> void:
	if not contract.is_empty():
		var tgt := maxf(float(contract["target"]), 0.001)
		ctx["contract"] = {"id": contract["id"], "title": contract["title"], "desc": contract["desc"], "progress": contract["progress"],
			"target": contract["target"], "frac": clampf(float(contract["progress"]) / tgt, 0.0, 1.0), "time_left": maxf(0.0, float(contract["time_left"]))}
	ctx["intel_found"] = intel_collected
	ctx["intel_total"] = WorldBuilder.INTEL_DOSSIERS.size()
	ctx["intel_logs"] = intel_logs
	ctx["blackout_t"] = maxf(0.0, blackout_t)
	if player:
		var wi := player.current_weapon
		var k := int(weapon_kills.get(wi, 0))
		var tier := 2 if k >= MASTERY_T2 else (1 if k >= MASTERY_T1 else 0)
		ctx["weapon_mastery"] = {"tier": tier, "kills": k, "next": (MASTERY_T1 if tier == 0 else (MASTERY_T2 if tier == 1 else -1)),
			"weapon": str(PlayerBodycam.WEAPONS[wi]["name"]) if wi >= 0 and wi < PlayerBodycam.WEAPONS.size() else ""}


func _schedule_wave_events(w: int) -> void:
	if deterministic_mode or not game_active:
		return
	# Field Contracts from wave 2, every 2 waves
	if w >= 2 and (w - 2) % 2 == 0:
		_contract_pending_t = 4.6
	# Grid Blackout Surge from wave 4, every 3 waves, landing mid-wave
	if w >= 4 and (w - 4) % 3 == 0 and blackout_t <= 0.0:
		_blackout_pending_t = randf_range(14.0, 22.0)


func _tick_wave_systems(delta: float) -> void:
	# Boss phase / weak-point call-outs
	for b in bosses:
		if b == null or not is_instance_valid(b) or b.dead:
			continue
		var id := b.get_instance_id()
		if b.boss_wp_broken and not _boss_wp_seen.has(id):
			_boss_wp_seen[id] = true
			if hud:
				if b.boss_archetype == "surgeon":
					hud.show_toast("SERUM TANKS RUPTURED — CRYO BURST: +45% DAMAGE WINDOW", 3.4, true)
				elif b.boss_archetype == "incinerator":
					hud.show_toast("FUEL PACK DETONATED — CHAIN BLAST: +45% DAMAGE WINDOW", 3.4, true)
		if b.boss_phase >= 2 and int(_boss_phase_seen.get(id, 1)) < 2:
			_boss_phase_seen[id] = 2
			var co: Array = BOSS_PHASE2_CALLOUT.get(b.boss_archetype, ["ENRAGED", "PHASE 2"])
			if hud:
				hud.show_banner("%s — %s" % [b.variant_label(), str(co[0])], str(co[1]), Color(1.0, 0.36, 0.20), 3.2)
			if _sfx_sting and _stream_horn and not _sfx_sting.playing:
				_sfx_sting.stream = _stream_horn
				_sfx_sting.pitch_scale = 1.12
				_sfx_sting.play()
			if feedback:
				feedback.log_event("%s PHASE 2" % b.variant_label())
	_tick_contract(delta)
	_tick_blackout(delta)
	if _stamina_surge_t > 0.0 and player:
		_stamina_surge_t -= delta
		player.stamina = player.max_stamina


func _reset_wave_systems() -> void:
	contract = {}
	_contract_pending_t = -1.0
	_contract_rot = 0
	if _contract_hvt != null and is_instance_valid(_contract_hvt):
		_contract_hvt = null
	_contract_hvt = null
	intel_collected = 0
	intel_logs = []
	if blackout_t > 0.0 and world:
		world.set_blackout(0.0, 0.0)
	blackout_t = 0.0
	_blackout_pending_t = -1.0
	weapon_kills.clear()
	_stamina_surge_t = 0.0
	_boss_phase_seen.clear()
	_boss_wp_seen.clear()
	if player:
		player.weapon_mastery_reload.clear()
		player.weapon_mastery_hs.clear()


func _on_kill_systems(z: ZombieAI, was_headshot: bool) -> void:
	_mastery_on_kill()
	if contract.is_empty():
		return
	match str(contract["id"]):
		"headhunter":
			if was_headshot:
				_contract_progress(1.0)
		"untouched":
			if player and player.damage_taken_total > _contract_dmg_base + 0.01:
				_contract_dmg_base = player.damage_taken_total
				contract["progress"] = 0
			_contract_progress(1.0)
		"hvt":
			if z == _contract_hvt:
				_contract_progress(1.0)


# ---- Field Contracts ------------------------------------------------------------------------------------------------

const CONTRACT_IDS := ["headhunter", "lockdown", "hvt", "untouched"]
const LOCKDOWN_SECTORS := {
	"LOBBY": ["Lobby", "Grand Staircase"],
	"BOILER": ["Boiler Wing"],
	"BIO-VAULT": ["Bio-Containment Wing", "Surgical Observation Deck"],
	"COURTYARD": ["Courtyard", "Timber Cabin"],
	"MORGUE": ["Quarantine Morgue"],
}
var contract: Dictionary = {}
var _contract_rot: int = 0
var _contract_pending_t: float = -1.0
var _contract_dmg_base: float = 0.0
var _contract_hvt: ZombieAI = null
var _stamina_surge_t: float = 0.0


func _assign_contract() -> void:
	if not game_active or player == null or player.dead or not contract.is_empty():
		return
	var cid := str(CONTRACT_IDS[_contract_rot % CONTRACT_IDS.size()])
	_contract_rot += 1
	match cid:
		"headhunter":
			contract = {"id": cid, "title": "HEADHUNTER", "desc": "SCORE 6 PRECISION HEADSHOT KILLS", "progress": 0, "target": 6, "time_left": 120.0,
				"reward": 600, "perk": "AMMO RESUPPLY"}
		"lockdown":
			var opts: Array[String] = ["LOBBY", "COURTYARD"]
			if world.boiler_gate_open:
				opts.append("BOILER")
			if world.biolab_gate_open:
				opts.append("BIO-VAULT")
			if world.morgue_gate_open:
				opts.append("MORGUE")
			var here := world.zone_name_at(player.global_position)
			var pickable: Array[String] = []
			for o in opts:
				if not (here in (LOCKDOWN_SECTORS[o] as Array)):
					pickable.append(o)
			var sec: String = pickable[randi() % pickable.size()] if not pickable.is_empty() else opts[0]
			contract = {"id": cid, "title": "SECTOR LOCKDOWN", "desc": "HOLD THE %s FOR 20s" % sec, "progress": 0.0, "target": 20.0, "time_left": 100.0,
				"reward": 750, "perk": "FULL HEAL", "sector": sec}
		"hvt":
			var pick := _pick_fair_spawn_point()
			if not pick.get("ok", false):
				_contract_rot -= 1
				_contract_pending_t = 3.0 # try again shortly
				return
			var v := ZombieAI.Variant.RUNNER if (wave >= 3 and randf() < 0.5) else ZombieAI.Variant.TACTICAL_SOLDIER
			_contract_hvt = spawn_zombie_at(pick["pos"], v, float(pick.get("yaw", 0.0)), true)
			if _contract_hvt:
				_contract_hvt.mark_high_value(2.2)
			contract = {"id": cid, "title": "HIGH-VALUE TARGET", "desc": "ELIMINATE THE MARKED ALPHA INFECTED (AMBER BEACON)", "progress": 0, "target": 1,
				"time_left": 120.0, "reward": 700, "perk": "GRENADE RESUPPLY"}
		"untouched":
			_contract_dmg_base = player.damage_taken_total
			contract = {"id": cid, "title": "UNTOUCHED", "desc": "8 KILLS WITHOUT TAKING DAMAGE", "progress": 0, "target": 8, "time_left": 120.0,
				"reward": 650, "perk": "STAMINA SURGE"}
	if hud and not contract.is_empty():
		hud.show_banner("FIELD CONTRACT: %s" % contract["title"], "%s  ·  +%d PTS  ·  %s" % [contract["desc"], contract["reward"], contract["perk"]],
			Color(0.45, 0.85, 1.0), 3.4)
		hud.play_ui("wave_start")
	if feedback and not contract.is_empty():
		feedback.log_event("CONTRACT ASSIGNED: %s" % contract["title"])


func _contract_progress(amount: float) -> void:
	if contract.is_empty():
		return
	contract["progress"] = minf(float(contract["target"]), float(contract["progress"]) + amount)
	if contract["progress"] is float and str(contract["id"]) != "lockdown":
		contract["progress"] = int(contract["progress"])
	if float(contract["progress"]) >= float(contract["target"]):
		_complete_contract()


func _tick_contract(delta: float) -> void:
	if _contract_pending_t > 0.0:
		_contract_pending_t -= delta
		if _contract_pending_t <= 0.0:
			_contract_pending_t = -1.0
			_assign_contract()
	if contract.is_empty():
		return
	contract["time_left"] = float(contract["time_left"]) - delta
	match str(contract["id"]):
		"lockdown":
			var zn := world.zone_name_at(player.global_position)
			if zn in (LOCKDOWN_SECTORS.get(str(contract.get("sector", "")), []) as Array):
				_contract_progress(delta)
		"untouched":
			if player.damage_taken_total > _contract_dmg_base + 0.01:
				_contract_dmg_base = player.damage_taken_total
				if int(contract["progress"]) > 0 and hud:
					hud.show_toast("UNTOUCHED — STREAK RESET")
				contract["progress"] = 0
		"hvt":
			if _contract_hvt == null or not is_instance_valid(_contract_hvt):
				contract["time_left"] = 0.0
	if contract.is_empty():
		return
	if float(contract["time_left"]) <= 0.0:
		if hud:
			hud.show_toast("CONTRACT FAILED — %s" % contract["title"], 3.2)
		if feedback:
			feedback.log_event("CONTRACT FAILED: %s" % contract["title"])
		contract = {}
		_contract_hvt = null


func _complete_contract() -> void:
	var c := contract
	contract = {}
	var reward := int(c.get("reward", 500))
	add_points(reward)
	match str(c["id"]):
		"headhunter":
			for idx: int in player.firearm_slots:
				var cap := int(PlayerBodycam.WEAPONS[idx]["reserve_max"])
				player.ammo_reserve[idx] = mini(cap, player.ammo_reserve[idx] + maxi(2, player.get_weapon_mag_size(idx) * 2))
		"lockdown":
			player.health = player.max_health
		"hvt":
			_contract_hvt = null
			for g in [["frag", 2], ["molotov", 1], ["shock", 1]]:
				var have := int(player.grenade_counts.get(str(g[0]), 0))
				if have < int(g[1]):
					player.add_grenade(str(g[0]), int(g[1]) - have)
		"untouched":
			_stamina_surge_t = 12.0
			player.stamina = player.max_stamina
	if hud:
		hud.push_points(reward, "CONTRACT")
		hud.show_banner("CONTRACT COMPLETE", "%s  ·  +%d PTS  ·  %s" % [c["title"], reward, c.get("perk", "")], Color(0.96, 0.80, 0.36), 3.2)
		hud.play_ui("wave_clear")
	if feedback:
		feedback.log_event("CONTRACT COMPLETE: %s" % c["title"])


# ---- Classified Intel Dossiers --------------------------------------------------------------------------------------

const INTEL_BONUS := 300
const INTEL_ARCHIVE_BONUS := 1500
const INTEL_BODIES := {
	1: "0300 HRS: GRID ISOLATION ORDERED. ALL WINGS SEALED. STAFF ARE NOT TO OPEN THE DOORS FOR ANYONE — INCLUDING US.",
	2: "FURNACE 2 IS BURNING WHAT WE CANNOT CONTAIN. X-09 WAS SUITED UP TO FEED IT. HIS SUIT HELD. HE DID NOT.",
	3: "SUBJECT ZERO STILL OPERATES. HE WIRED THE SERUM TANKS INTO HIS OWN SPINE. SHOOT THE CANISTERS — IT IS ALL THAT HOLDS HIM UP.",
	4: "COLD STORAGE DRAWERS 4 THROUGH 11 ARE EMPTY FROM THE INSIDE. THE LOCKS WERE NEVER FORCED.",
	5: "PERIMETER FENCE DOWN AT THE SAWMILL. THE TREE LINE IS MOVING. FALL BACK TO THE CABIN AND BURN THE BRIDGE.",
	6: "EXTRACTION ORDER 9-DELTA: EVAC ONLY AFTER CONTAINMENT TARGETS ARE CONFIRMED DOWN. NO WITNESSES ON THE MANIFEST.",
}
var intel_collected: int = 0
var intel_logs: Array = []


## Called by InteractableObject (Kind.INTEL_DOSSIER) when the player picks a dossier up.
func collect_intel(it: InteractableObject) -> String:
	for e in intel_logs:
		if int((e as Dictionary).get("id", -1)) == it.intel_id:
			return ""
	intel_collected += 1
	var body := str(INTEL_BODIES.get(it.intel_id, ""))
	intel_logs.append({"id": it.intel_id, "title": it.intel_title, "sector": it.intel_sector, "body": body, "wave": wave})
	add_points(INTEL_BONUS)
	var total := WorldBuilder.INTEL_DOSSIERS.size()
	if hud:
		hud.push_points(INTEL_BONUS, "INTEL %d/%d" % [intel_collected, total])
		hud.show_banner("CLASSIFIED INTEL %d/%d" % [intel_collected, total], it.intel_title, Color(1.0, 0.70, 0.28), 3.6)
		hud.show_toast(body, 6.5)
		hud.play_ui("ui_buy", 1.25)
	if feedback:
		feedback.log_event("INTEL COLLECTED: %s" % it.intel_title)
	if intel_collected >= total:
		add_points(INTEL_ARCHIVE_BONUS)
		if hud:
			hud.push_points(INTEL_ARCHIVE_BONUS, "ARCHIVE COMPLETE")
			hud.show_banner("BLACKOUT ARCHIVE COMPLETE", "ALL %d CLASSIFIED LOGS RECOVERED  ·  +%d PTS" % [total, INTEL_ARCHIVE_BONUS], Color(0.96, 0.80, 0.36), 4.2)
	return "INTEL RECOVERED: %s" % it.intel_title


# ---- Grid Blackout Surge --------------------------------------------------------------------------------------------

const BLACKOUT_DURATION := 18.0
var blackout_t: float = 0.0
var _blackout_pending_t: float = -1.0
var _blackout_clock: float = 0.0


func start_blackout_surge() -> void:
	if blackout_t > 0.0 or world == null:
		return
	blackout_t = BLACKOUT_DURATION
	_blackout_clock = 0.0
	if hud:
		hud.show_banner("GRID BLACKOUT SURGE — +50% KILL BONUS", "FACILITY POWER FAILING  ·  %ds" % int(BLACKOUT_DURATION), Color(1.0, 0.24, 0.16), 3.4)
	if _sfx_world and _stream_surge:
		_sfx_world.stream = _stream_surge
		_sfx_world.pitch_scale = 0.72
		_sfx_world.play()
	if player and is_instance_valid(player):
		player.trauma = minf(1.0, player.trauma + 0.35)
	if feedback:
		feedback.log_event("GRID BLACKOUT SURGE")


func _tick_blackout(delta: float) -> void:
	if _blackout_pending_t > 0.0:
		_blackout_pending_t -= delta
		if _blackout_pending_t <= 0.0:
			_blackout_pending_t = -1.0
			start_blackout_surge()
	if blackout_t <= 0.0:
		return
	blackout_t -= delta
	_blackout_clock += delta
	var k := clampf(_blackout_clock / 1.2, 0.0, 1.0) * clampf((blackout_t + 0.0) / 1.0, 0.0, 1.0)
	world.set_blackout(maxf(k, 0.001) if blackout_t > 0.0 else 0.0, _blackout_clock)
	if blackout_t <= 0.0:
		blackout_t = 0.0
		world.set_blackout(0.0, _blackout_clock)
		if power_restored:
			world.set_asylum_power(true)
		if _sfx_world:
			_sfx_world.pitch_scale = 1.0
		_play_power_surge()
		if hud:
			hud.show_banner("GRID RESTORED", "FACILITY POWER BACK ONLINE", Color(0.56, 0.90, 0.62), 2.6)


# ---- Weapon Mastery -------------------------------------------------------------------------------------------------

const MASTERY_T1 := 15
const MASTERY_T2 := 35
var weapon_kills: Dictionary = {} # weapon index -> kills this run


func _mastery_on_kill() -> void:
	if player == null:
		return
	var wi := player.current_weapon
	if wi < 0 or wi >= PlayerBodycam.WEAPONS.size():
		return
	var k := int(weapon_kills.get(wi, 0)) + 1
	weapon_kills[wi] = k
	var wname := str(PlayerBodycam.WEAPONS[wi]["name"])
	if k == MASTERY_T1:
		player.weapon_mastery_reload[wi] = 1.10
		if hud:
			hud.show_toast("%s MASTERY — TIER I: FIELD VETERAN  ·  +10%% RELOAD SPEED" % wname, 4.0, true)
			hud.play_ui("ui_buy", 1.35)
	elif k == MASTERY_T2:
		player.weapon_mastery_hs[wi] = 1.12
		if hud:
			hud.show_toast("%s MASTERY — TIER II: ELITE OPERATOR  ·  +12%% HEADSHOT DAMAGE" % wname, 4.0, true)
			hud.play_ui("ui_buy", 1.5)


# ---- Dev menu: boss spawn buttons added beside the existing ones (the HUD script stays untouched) -------------------

var _dev_boss_buttons_done: bool = false


func _inject_dev_boss_buttons() -> void:
	if _dev_boss_buttons_done or hud == null or hud.dev_panel == null:
		return
	var warden_btn: Button = null
	for n in hud.dev_panel.find_children("*", "Button", true, false):
		if (n as Button).text == "SPAWN WARDEN BOSS":
			warden_btn = n as Button
			break
	if warden_btn == null:
		return
	_dev_boss_buttons_done = true
	var grid := warden_btn.get_parent()
	var at := warden_btn.get_index()
	for spec in [["SPAWN THE SURGEON", "spawn_surgeon"], ["SPAWN INCINERATOR X-09", "spawn_incinerator"]]:
		var b := warden_btn.duplicate(Node.DUPLICATE_GROUPS | Node.DUPLICATE_SCRIPTS) as Button
		b.text = str(spec[0])
		var act := str(spec[1])
		b.pressed.connect(func(): _on_dev_action(act, null))
		at += 1
		grid.add_child(b)
		grid.move_child(b, at)


# ---------------------------------------------------------------------------------------------------------------------
# Report Feedback (ESC menu): screenshots, replay clips, live recording and the ticket database
# ---------------------------------------------------------------------------------------------------------------------

func _refresh_feedback_ui() -> void:
	if hud == null or feedback == null:
		return
	var md: Dictionary = feedback.collect_metadata(self, player)
	hud.feedback_set_metadata(feedback.metadata_strip(md))
	hud.feedback_set_tickets(feedback.ticket_view(), feedback.get_db_path())
	hud.feedback_set_server_status(feedback.server_status())
	feedback.fetch_server_tickets()
	var pm: Dictionary = feedback.pending_media
	if pm.is_empty():
		hud.feedback_set_media({}, "NO MEDIA ATTACHED", null)
	else:
		hud.feedback_set_media(pm, feedback.media_badge(pm), feedback.load_thumbnail(str(pm.get("thumbnail_path", ""))))
	if not feedback.replay_buffer_enabled():
		if pm.is_empty():
			var rec_kind := "BROWSER VIDEO" if feedback.web_native_recording_available() else "3 FPS CLIP"
			hud.feedback_set_status("WEB: ATTACH A SCREENSHOT OR START A LIVE RECORDING (%s). REPORTS ARE SENT TO THE FEEDBACK SERVER." % rec_kind, true)
	elif feedback.buffered_seconds() < 1.0 and pm.is_empty():
		hud.feedback_set_status("REPLAY BUFFER: %.0fs OF GAMEPLAY READY" % feedback.buffered_seconds(), true)


func _fb_apply_media(res: Dictionary) -> void:
	if not bool(res.get("ok", false)):
		hud.feedback_set_status(str(res.get("error", "CAPTURE FAILED")), false)
		hud.play_ui("ui_deny")
		return
	feedback.pending_media = res
	hud.feedback_set_media(res, feedback.media_badge(res), feedback.load_thumbnail(str(res.get("thumbnail_path", ""))))
	var extra := ""
	if res.has("encode_ms"):
		extra = "  (ENCODED IN %.0f MS)" % float(res["encode_ms"])
	hud.feedback_set_status("ATTACHED %s%s" % [str(res.get("media_path", "")).get_file(), extra], true)


func _on_feedback_action(action: String, arg: Variant) -> void:
	if feedback == null or hud == null:
		return
	match action:
		"screenshot":
			_fb_apply_media(feedback.capture_screenshot())
		"clip":
			_fb_apply_media(feedback.clip_last_seconds(int(arg)))
		"live_record":
			if not game_active or player == null or player.dead:
				hud.feedback_set_status("START OR RESUME A RUN TO RECORD LIVE GAMEPLAY", false)
				return
			if feedback.is_finishing_recording():
				hud.feedback_set_status("STILL SAVING THE LAST RECORDING - TRY AGAIN IN A MOMENT", false)
				return
			_close_all_overlays()
			if feedback.start_live_recording():
				if OS.has_feature("web"):
					hud.show_toast("RECORDING - PRESS F9 TO STOP (OR ESC TWICE / CLICK STOP REC)", 4.0)
				else:
					hud.show_toast("RECORDING - PRESS F9 OR ESC TO STOP", 3.5)
			else:
				hud.show_toast("LIVE RECORDING IS UNAVAILABLE ON THIS DISPLAY")
		"stop_record":
			if feedback.is_recording():
				_stop_feedback_recording()
		"remove_media":
			feedback.pending_media = {}
			hud.feedback_set_media({}, "NO MEDIA ATTACHED", null)
			hud.feedback_set_status("MEDIA REMOVED", true)
		"submit":
			var form: Dictionary = arg if arg is Dictionary else {}
			var desc := str(form.get("description", "")).strip_edges()
			if desc == "" and feedback.pending_media.is_empty():
				hud.feedback_set_status("ADD A DESCRIPTION OR ATTACH MEDIA BEFORE SUBMITTING", false)
				hud.play_ui("ui_deny")
				return
			var md: Dictionary = feedback.collect_metadata(self, player)
			var t: Dictionary = feedback.submit_ticket(str(form.get("category", "BUG")), desc, feedback.pending_media, md)
			var ok := bool(t.get("saved", false))
			var msg := "TICKET %s SAVED LOCALLY -> %s" % [str(t["id"]), feedback.get_db_path()]
			if bool(t.get("uploading", false)):
				_fb_last_submit = str(t["id"])
				msg = "TICKET %s SAVED - SENDING TO SERVER..." % str(t["id"])
			if not ok:
				msg = "COULD NOT WRITE %s" % feedback.get_db_path()
				# Keep the form and attachment so nothing the player typed is lost
				hud.feedback_set_status(msg, false)
				hud.show_toast(msg, 4.5)
				hud.play_ui("ui_deny")
				return
			feedback.pending_media = {}
			hud.feedback_reset_form()
			hud.feedback_set_status(msg, true)
			hud.feedback_flash(msg, true)
			hud.show_toast(msg, 4.5, true)
			hud.play_ui("ui_buy")
			hud.feedback_set_tickets(feedback.ticket_view(), feedback.get_db_path())
			hud.feedback_set_server_status(feedback.server_status())
		"cycle_status":
			var cid := str(arg.get("id", "")) if arg is Dictionary else str(arg)
			var cst := str(arg.get("status", "")) if arg is Dictionary else ""
			var ns: String = feedback.cycle_ticket_status(cid, cst)
			if ns != "":
				hud.feedback_set_status("%s -> %s" % [cid, ns.replace("_", " ").to_upper()], true)
			hud.feedback_set_tickets(feedback.ticket_view(), feedback.get_db_path())
		"open_media":
			if not feedback.open_media(str(arg)):
				hud.feedback_set_status("MEDIA FILE NOT FOUND: %s" % str(arg), false)
		"open_server_media":
			if not feedback.open_server_media(str(arg)):
				hud.feedback_set_status("COULD NOT OPEN %s" % str(arg), false)
		"set_server_url", "sync_now":
			var fb_scr := _get_feedback_script()
			var typed: String = fb_scr.call("normalize_server_url", str(arg)) if (arg != null and fb_scr != null) else ""
			if action == "set_server_url" or (typed != "" and typed != str(feedback.server_url())):
				var u: String = feedback.set_server_url(str(arg) if arg != null else "")
				hud.feedback_set_status("FEEDBACK SERVER -> %s" % u, true)
			var n: int = feedback.sync_pending_tickets()
			feedback.fetch_server_tickets()
			hud.feedback_set_tickets(feedback.ticket_view(), feedback.get_db_path())
			hud.feedback_set_server_status(feedback.server_status())
			if n > 0:
				hud.feedback_set_status("SYNCING %d LOCAL TICKET%s TO %s..." % [n, "" if n == 1 else "S", feedback.server_url()], true)
			elif action == "sync_now":
				hud.feedback_set_status("NOTHING QUEUED LOCALLY - REFRESHING THE SERVER QUEUE", true)
		"refresh":
			_refresh_feedback_ui()
		"back":
			_open_overlay("settings")


func _stop_feedback_recording() -> void:
	if feedback == null or not feedback.is_recording():
		return
	_fb_open_on_finish = true
	var res: Dictionary = feedback.stop_live_recording(false)
	if bool(res.get("pending", false)) and hud:
		hud.show_toast("SAVING RECORDING...", 1.5)


## The server answered (or failed to) for one uploaded ticket. The ticket just submitted from the form gets the
## flash + toast; tickets sent by a background sync only refresh the list (sync_finished summarises them).
func _on_feedback_upload_finished(ticket_id: String, ok: bool, message: String) -> void:
	if hud == null or feedback == null:
		return
	var fb_visible := hud.feedback_panel != null and hud.feedback_panel.visible
	if fb_visible:
		hud.feedback_set_tickets(feedback.ticket_view(), feedback.get_db_path())
	if ticket_id != _fb_last_submit:
		return
	_fb_last_submit = ""
	_fb_submit_reported = true
	var msg := ("TICKET %s SENT TO SERVER (%s)" % [ticket_id, message]) if ok else 		("TICKET %s SAVED LOCALLY - SERVER UNREACHABLE (%s). QUEUED: AUTO-SYNCS LATER, OR TICKETS > SYNC NOW" % [ticket_id, message.to_upper().substr(0, 60)])
	if fb_visible:
		hud.feedback_set_status(msg, ok)
		hud.feedback_flash(msg, ok)
	hud.show_toast(msg, 4.5, ok)


## A sync batch finished. A batch that was only the ticket just submitted already reported itself above.
func _on_feedback_sync_finished(sent: int, failed: int) -> void:
	var just_reported := _fb_submit_reported
	_fb_submit_reported = false
	if hud == null or feedback == null or hud.feedback_panel == null or not hud.feedback_panel.visible:
		return
	hud.feedback_set_tickets(feedback.ticket_view(), feedback.get_db_path())
	if sent + failed == 0 or (just_reported and sent + failed == 1):
		return
	if failed > 0:
		var err := str(feedback.server_status().get("error", ""))
		hud.feedback_set_status("SYNC: %d SENT, %d STILL QUEUED LOCALLY%s" % [sent, failed, (" (%s)" % err.to_upper().substr(0, 60)) if err != "" else ""], false)
	else:
		var msg := "SYNC COMPLETE - %d TICKET%s SENT TO SERVER" % [sent, "" if sent == 1 else "S"]
		hud.feedback_set_status(msg, true)
		hud.feedback_flash(msg, true)


func _on_feedback_server_status(info: Dictionary) -> void:
	if hud != null:
		hud.feedback_set_server_status(info)


func _on_feedback_server_tickets_loaded(tickets: Array) -> void:
	if hud != null and feedback != null and hud.feedback_panel != null and hud.feedback_panel.visible:
		hud.feedback_set_tickets(tickets, feedback.get_db_path())


func _on_live_recording_finished(res: Dictionary) -> void:
	if hud == null:
		return
	var reopen := _fb_open_on_finish
	_fb_open_on_finish = true
	if not bool(res.get("ok", false)):
		hud.show_toast(str(res.get("error", "RECORDING FAILED")))
		return
	if not reopen:
		hud.show_toast("RECORDING SAVED - ATTACH IT FROM ESC > REPORT FEEDBACK", 4.0)
		return
	if bool(res.get("hit_cap", false)):
		hud.show_toast("RECORDING STOPPED AT THE 60s LIMIT", 3.0)
	_open_overlay("feedback")
	hud.show_feedback_tab("NEW REPORT")
	_fb_apply_media(res)
