extends CanvasLayer
class_name BodycamHUD
## Bodycam post-process pass plus every piece of interface: in-run HUD (custom drawn, redrawn only when its data changes),
## reticle layer, banners, and the title / pause / loadout / debrief screens.

const COL_TEXT := Color(0.90, 0.92, 0.88)
const COL_DIM := Color(0.62, 0.66, 0.64)
const COL_AMBER := Color(0.96, 0.76, 0.34)
const COL_RED := Color(0.95, 0.27, 0.21)
const COL_GREEN := Color(0.56, 0.90, 0.62)
const COL_PANEL := Color(0.035, 0.042, 0.050, 0.94)
const COL_LINE := Color(0.30, 0.35, 0.37, 0.90)
const MARGIN := 30.0

const TIPS := [
	"Headshots stagger. Leg shots cripple and turn walkers into crawlers.",
	"Hold LMB with a melee weapon to charge its heavy attack. Release to swing.",
	"Raise your guard with RMB just as a blow lands to PERFECT PARRY, then hit LMB to counter.",
	"[V] with a melee weapon kicks; airborne it is a dropkick, over a downed zombie a head stomp.",
	"[R] throws your melee weapon. Walk over it or press [E] to yank it back out.",
	"Melee swings cost stamina. Parries, counters and stomps refill it.",
	"A Screamer rallies every infected in earshot. Drop it before it finishes inhaling.",
	"Spitters keep their distance. Their acid slows you, so break line of sight or close in.",
	"The Riot Bruiser's visor stops bullets until it shatters. Sidestep its charge and it stuns itself on the wall.",
	"Health regenerates after five seconds without taking a hit.",
	"Restore power at the generator to bring the armory bench online.",
	"Rifle rounds pass through the first body and hit the one behind it.",
	"Grabbed? Mash [V] or [LMB] to tear free before the next bite.",
]


class TacticalHitmarker extends Control:
	var progress: float = 0.0
	var is_headshot: bool = false
	var killed: bool = false

	func trigger(headshot: bool, was_kill: bool) -> void:
		is_headshot = headshot
		killed = was_kill
		progress = 1.0
		visible = true
		queue_redraw()

	func _process(delta: float) -> void:
		if not visible:
			return
		progress -= delta / (0.26 if killed else 0.18)
		if progress <= 0.0:
			progress = 0.0
			visible = false
			return
		queue_redraw()

	func _draw() -> void:
		if progress <= 0.0:
			return
		var alpha := clampf(progress * 1.4, 0.0, 1.0)
		var crit := is_headshot or killed
		# Snap: ticks punch out past their rest length in the first ~40 ms, then settle while fading
		var u := 1.0 - progress
		var snap := 1.0 + (0.62 if killed else 0.40) * exp(-u * 9.0)
		var gap := (6.0 if killed else 5.0) * snap
		var tick_len := (12.5 if crit else 9.5) * (0.82 + 0.18 * snap)
		var main_col := Color(1.0, 0.20, 0.15, alpha) if crit else Color(0.97, 0.97, 0.95, alpha * 0.94)
		var shadow_col := Color(0.0, 0.0, 0.0, alpha * 0.70)
		var w := 2.1 if crit else 1.6
		for dir in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var dn := (dir as Vector2).normalized()
			var p0 := dn * gap
			var p1 := dn * (gap + tick_len)
			draw_line(p0, p1, shadow_col, w + 1.8, true)
			draw_line(p0, p1, main_col, w, true)
			if killed:
				# Kill confirm: a second, outer crimson tick that pops a beat later
				var o_gap := gap + tick_len + 3.0 + 4.0 * exp(-u * 6.0)
				var o0 := dn * o_gap
				var o1 := dn * (o_gap + (5.5 if is_headshot else 4.0))
				draw_line(o0, o1, shadow_col, w + 1.4, true)
				draw_line(o0, o1, Color(1.0, 0.16, 0.12, alpha), w * 0.9, true)
		if killed and is_headshot:
			# Headshot kill: a tiny hot diamond in the middle for one beat
			var d := 2.6 * snap
			draw_colored_polygon(PackedVector2Array([Vector2(0, -d), Vector2(d, 0), Vector2(0, d), Vector2(-d, 0)]), Color(1.0, 0.86, 0.80, alpha * 0.9))


class SniperScopeOverlay extends Control:
	var scope_alpha: float = 0.0
	var iris_scale: float = 1.0
	var sway_px: Vector2 = Vector2.ZERO

	func update_scope(alpha: float, iris: float, sway: Vector2) -> void:
		var clamped := clampf(alpha, 0.0, 1.0)
		var want_vis := clamped > 0.01
		if visible != want_vis:
			visible = want_vis
		if not want_vis:
			return
		scope_alpha = clamped
		iris_scale = clampf(iris, 0.65, 1.0)
		sway_px = sway
		queue_redraw()

	func _draw() -> void:
		if scope_alpha <= 0.01:
			return
		var sz := get_rect().size
		if sz.x < 10.0 or sz.y < 10.0:
			return
		var center := sz * 0.5 + sway_px
		var radius := minf(sz.x, sz.y) * 0.435 * iris_scale
		var a := scope_alpha
		var black := Color(0.008, 0.010, 0.012, a)
		draw_rect(Rect2(0.0, 0.0, sz.x, maxf(0.0, center.y - radius)), black, true)
		draw_rect(Rect2(0.0, center.y + radius, sz.x, maxf(0.0, sz.y - (center.y + radius))), black, true)
		draw_rect(Rect2(0.0, center.y - radius, maxf(0.0, center.x - radius), radius * 2.0), black, true)
		draw_rect(Rect2(center.x + radius, center.y - radius, maxf(0.0, sz.x - (center.x + radius)), radius * 2.0), black, true)
		var corner_r := radius * 1.48
		var ring_w := (corner_r - radius) * 2.0
		draw_arc(center, radius + ring_w * 0.5, 0.0, TAU, 96, black, ring_w, true)
		draw_arc(center, radius * 0.985, 0.0, TAU, 96, Color(0.0, 0.0, 0.0, 0.58 * a), radius * 0.055, true)
		draw_arc(center, radius * 1.002, 0.0, TAU, 96, Color(0.22, 0.25, 0.28, 0.45 * a), 2.2, true)
		var hair := Color(0.04, 0.05, 0.05, 0.92 * a)
		var post := Color(0.02, 0.02, 0.02, 0.98 * a)
		var post_start := radius * 0.48
		draw_line(center + Vector2(-radius, 0.0), center + Vector2(radius, 0.0), hair, 1.3, true)
		draw_line(center + Vector2(0.0, -radius), center + Vector2(0.0, radius), hair, 1.3, true)
		draw_line(center + Vector2(-radius, 0.0), center + Vector2(-post_start, 0.0), post, 4.2, true)
		draw_line(center + Vector2(post_start, 0.0), center + Vector2(radius, 0.0), post, 4.2, true)
		draw_line(center + Vector2(0.0, post_start), center + Vector2(0.0, radius), post, 4.2, true)
		draw_line(center + Vector2(0.0, -radius), center + Vector2(0.0, -post_start * 1.15), post, 3.6, true)
		var step := radius * 0.085
		for k in range(1, 5):
			var off := step * float(k)
			var tick := 6.0 if (k % 2 == 0) else 3.8
			draw_line(center + Vector2(-off, -tick), center + Vector2(-off, tick), hair, 1.4, true)
			draw_line(center + Vector2(off, -tick), center + Vector2(off, tick), hair, 1.4, true)
			draw_line(center + Vector2(-tick, off), center + Vector2(tick, off), hair, 1.4, true)
			draw_line(center + Vector2(-tick, -off), center + Vector2(tick, -off), hair, 1.4, true)
		draw_circle(center, 3.6, Color(1.0, 0.16, 0.08, 0.35 * a))
		draw_circle(center, 1.9, Color(1.0, 0.24, 0.12, 0.96 * a))


class DrawLayer extends Control:
	## Thin canvas that forwards its draw to the HUD so all layout code lives in one place.
	var hud: BodycamHUD
	var kind: int = 0

	func _draw() -> void:
		if hud == null:
			return
		match kind:
			0: hud._draw_panels(self)
			1: hud._draw_reticle(self)
			2: hud._draw_banners(self)
			3: hud._draw_loading_screen(self)
			4: hud._draw_title_stamp(self)
			5: hud._draw_cam_stamp(self)


var post_rect: TextureRect
var post_mat: ShaderMaterial
var rec_label: Label
var stats_label: Label # kept as an accessible plain-text mirror of the drawn HUD
var prompt_label: Label
var toast_label: Label
var perf_label: Label
var loading_overlay: ColorRect
var _loading_canvas: DrawLayer
var _loading_label: Label
var _loading_tip: Label
var _loading_bar: ColorRect
var _loading_bar_bg: ColorRect
var _loading_target_pct: float = 0.0
var _loading_vis_pct: float = 0.0
var _loading_stage: int = 0
var _loading_msg: String = "INITIALIZING OPTICS..."
var _loading_detail: String = ""
var _loading_start_ms: int = 0
var _loading_tip_idx: int = 0
var _loading_tip_t: float = 0.0
var _loading_finishing: bool = false
const LOADING_STAGES := ["01 ASSETS", "02 SECTOR MAP", "03 INFECTED", "04 ARSENAL", "05 SHADERS"]
var hit_marker: TacticalHitmarker
var scope_overlay: SniperScopeOverlay
var title_panel: Control
var defeat_panel: Control
var defeat_info: Label
var _defeat_grid: GridContainer
var _defeat_tag: Label
var _defeat_title: Label
var _defeat_unit: Label
var settings_panel: Control
var _settings_hdr: Label
var _settings_inv_btn: Button
var _settings_rst_btn: Button
var _settings_title_btn: Button
var _settings_renderer_lbl: Label
var _settings_res_lbl: Label
var _settings_btns: Dictionary = {}
var _settings_tabs: Dictionary = {} # name -> Control
var _settings_tab_btns: Dictionary = {}
var _option_value_lbls: Dictionary = {}
var inventory_panel: Control
var _inv_body: VBoxContainer
var dev_panel: Control
var _dev_god_btn: Button
var _title_best_lbl: Label

var _panels: DrawLayer
var _reticle: DrawLayer
var _banners: DrawLayer
var _font: Font
var _font_b: FontVariation
var _font_c: FontVariation
var _ui_click: AudioStreamPlayer
var _ui_aux: AudioStreamPlayer
var _sfx: Dictionary = {}

var toast_timer: float = 0.0
var hud_visible_minimal: bool = true
var show_crosshair: bool = true
var show_ads_reticle: bool = false
var immersive_hud: bool = false
# BODYCAM MODE = REAL BODYCAM: the in-run HUD drops to raw leaked-footage presentation (camera stamp, PTS, MAG / RSV,
# hitmarker, damage crush, boss bar, compact contract pill, [E] prompt). Classic Tactical / STANDARD restores the rest.
var real_bodycam_hud: bool = false
var raw_footage_hud: bool = false
var _clean_capture: bool = false
# --- Sensor & lens state fed to bodycam_post: threat micro-glitches, emulated iris, wet glass, blood aerosol, heat ---
var _stress: float = 0.0
var _stress_raw: float = 0.0
var _stress_poll: float = 0.0
var _iris: float = 1.0
var _lens_wet: float = 0.0
var _blood_mist: float = 0.0
var _blood_seed: float = 0.0
var _mist_dmg_time: float = 0.0
var _mist_init: bool = false
var _heat: float = 0.0
var _heat_shots: Array[float] = []
var _heat_last_shots: int = -1
var _sensor_zeroed: bool = false
var _compat_post: int = -1 # 1 = Compatibility / WebGL2 (no auto-exposure), resolved on first use
# --- REC indicator: heartbeat flicker under threat, tiny live audio meter; [H] INSPECT hint state ---
var _heart_phase: float = 0.0
var _rec_level: float = 0.0
var _inspecting: bool = false

# --- Snapshot of game state the canvases draw from ---
var _sig: int = -1
var _panel_redraw_cd: float = 0.0
var _reticle_sig: int = -1
var _reticle_safety: float = 0.0
var _hp: float = 100.0
var _hp_max: float = 100.0
var _hp_ghost: float = 100.0
var _regen: bool = false
var _slowed: bool = false
var _wave: int = 1
var _points: int = 0
var _points_shown: float = 0.0
var _hostiles: int = 0
var _wave_total: int = 0
var _intermission: float = -1.0
var _objective: String = ""
var _obj_bearing: float = INF
var _obj_dist: float = 0.0
var _heading: float = 0.0
var _w_name: String = ""
var _w_mode: String = ""
var _w_tags: String = ""
var _mag: int = 0
var _mag_size: int = 1
var _reserve: int = 0
var _is_melee: bool = false
var _melee_trait: String = ""
var _reloading: bool = false
var _reload_frac: float = 0.0
var _slots: Array = [] # [key, label, active, empty]
var _gren_label: String = ""
var _gren_count: int = 0
var _melee_label: String = ""
var _god: bool = false
var _perk_tags: Array[String] = []
var _prompt: String = ""
var _prompt_detail: String = ""
var _spread_px: float = 6.0
var _ads: float = 0.0
var _sprint: float = 0.0
var _shotgun: bool = false
var _melee_focus: bool = false
var _melee_charge: float = 0.0
var _melee_zone: String = ""
var _can_stomp: bool = false
var _can_counter: bool = false
var _stamina_frac: float = 1.0
var _stamina_winded: bool = false
var _blocking: bool = false
var _parry_flash: float = 0.0
var _blood_splash: float = 0.0
var _splash_seed: int = 0
var _grab: float = -1.0
var _scope: float = 0.0
var _dmg_arcs: Array[Dictionary] = [] # {"pos": Vector3, "t": float}
var _last_dmg_time: float = -99.0
var _cam_xf: Transform3D = Transform3D.IDENTITY
# Reticle-layer pixel the rounds actually go to: the aimed barrel (PlayerBodycam._aim_basis) projected through the
# camera and the post shader's barrel distortion. Vector2.INF = use the layer centre.
var _aim_px: Vector2 = Vector2.INF
var _popups: Array[Dictionary] = [] # {"text", "col", "age"}
var _banner_title: String = ""
var _banner_sub: String = ""
var _banner_age: float = 99.0
var _banner_dur: float = 3.0
var _banner_col: Color = COL_TEXT
var _toasts: Array[Dictionary] = [] # {"text", "age", "dur"}
var _rec_accum: float = 1.0
var _rec_clock0: float = 0.0
var _focus_tick: int = 0

signal start_requested
signal start_daylight_requested
signal restart_requested
signal quit_to_title_requested
signal graphics_action(key: String)
signal option_action(key: String, dir: int)
signal open_settings_requested
signal settings_closed
signal open_inventory_requested
signal inventory_action(action: String, arg: Variant)
signal inventory_closed
signal dev_action(action: String, arg: Variant)
signal dev_closed
signal continue_endless_requested
signal new_run_requested
signal open_feedback_requested
signal feedback_action(action: String, arg: Variant)
signal feedback_closed
## The title's mode selector: GameManager reloads the scene into "horde" or "campaign"
signal boot_mode_requested(mode: String)

# Victory / extraction finale
var victory_panel: Control
var _victory_grid: GridContainer
var _victory_tag: Label
var _boss_frac: float = -1.0
var _boss_ghost: float = 1.0
var _boss_name: String = ""
var _evac_t: float = -1.0
var _evac_msg: String = ""
# Bodycam boot cold-open and generator surge flash
const BOOT_DUR := 2.2
const BOOT_LINE := "DEADCAM MK-IV // UNIT-04 · CAM 1 // SIGNAL LOCKED // BLACKWOOD ASYLUM"
const CAMPAIGN_BOOT_LINE := "DEADCAM MK-IV // MP CAM · CPL. REYES // SIGNAL RECOVERED // SUB-LEVEL ZERO"
var _boot_t: float = -1.0
var _surge_t: float = -1.0

# Report Feedback modal
var feedback_panel: Control
var _settings_fb_btn: Button
var _fb_tabs: Dictionary = {}
var _fb_tab_btns: Dictionary = {}
var _fb_cat_btns: Dictionary = {}
var _fb_category: String = "BUG"
var _fb_desc: TextEdit
var _fb_thumb: TextureRect
var _fb_badge: Label
var _fb_remove_btn: Button
var _fb_meta: Label
var _fb_status: Label
var _fb_db_lbl: Label
var _fb_list: VBoxContainer
## TICKETS tab server bar: live state + editable endpoint (desktop playtesters can paste a new tunnel URL)
var _fb_srv_state: Label
var _fb_srv_edit: LineEdit
var _fb_live_btn: Button
var _fb_rec_badge: PanelContainer
var _fb_rec_lbl: Label
var _fb_rec_sec: int = -1
var _fb_rec_blink: bool = false
var _fb_rec_stop_btn: Button
var _fb_rec_unlocked: bool = false
var _fb_rec_finishing: bool = false
var _fb_thumb_lbl: Label
var _fb_flash: PanelContainer
var _fb_flash_lbl: Label
var _fb_flash_tw: Tween
var _surge_dur: float = 1.2
var _fx_was_active: bool = false

# --- Wave 4 bodycam telemetry: title, camera stamp, boss phases, contracts, mastery, intel ---
## Mirrors GameManager.MASTERY_T1 / MASTERY_T2 (kills with one weapon for tier I / II) for the loadout readout.
const MASTERY_T1 := 15
const MASTERY_T2 := 35
const MASTERY_NAMES := ["", "VET I", "ELITE II"]
## Raw WorldBuilder.zone_name_at() names -> camera-stamp sector names
const SECTOR_NAMES := {
	"Lobby": "ASYLUM LOBBY", "Grand Staircase": "GRAND STAIRCASE", "Boiler Wing": "EAST BOILER WING",
	"Catacomb": "CATACOMB TUNNEL", "Quarantine Morgue": "QUARANTINE MORGUE", "Courtyard": "WINTER COURTYARD",
	"Timber Cabin": "TIMBER CABIN", "Bio-Containment Airlock": "BIO-CONTAINMENT AIRLOCK",
	"Bio-Containment Wing": "BIO-CONTAINMENT WING", "Surgical Observation Deck": "SURGICAL OBSERVATION",
	"Bio-Lab Transfer Corridor": "BIO-LAB TRANSFER", "Sawmill Shed": "SAWMILL YARD", "Sawmill Yard": "SAWMILL YARD",
	"Watchtower": "RANGER WATCHTOWER", "Deep Forest": "DEEP FOREST", "Deadline Mall": "DEADLINE MALL",
	"Caretaker Farmhouse": "CARETAKER FARMHOUSE", "Ranger Outpost": "RANGER OUTPOST", "Logging Barn": "LOGGING BARN",
}
const SELF_TESTS := [["OPTICS SENSOR", -1], ["STORAGE CACHE", 0], ["SECTOR GEOMETRY", 1], ["BIO-SIGNATURES", 2], ["ARMORY LINK", 3], ["GPU PIPELINES", 4]]
const INCIDENT_CLOCK_S := 23 * 3600 + 41 * 60 + 8 # the asylum lost power at 23:41:08
var _font_title: FontVariation
var _font_wide: FontVariation
var _stamp: DrawLayer
var _title_stamp: DrawLayer
var _title_start_btn: Button
## Story campaign camera stamp; non-empty replaces the wave / hostile line
var _campaign_stamp: String = ""
## Campaign HUD mode: hides the Horde-only widgets (wave line, points, intel, contract, mastery, blackout pay-out)
var _campaign_hud: bool = false
## Replaces "UNIT-04 · CAM 1" on the camera stamp when non-empty
var _unit_stamp: String = ""
## Empty full-screen layer for the story campaign's own UI (subtitles, comms, objective cards, fades): above the
## gameplay HUD, below every menu. It pauses with the game and never takes input itself.
var campaign_overlay_mount: Control
## Mobile-web touch layer (TouchControls), mounted right after campaign_overlay_mount so every menu draws above it.
## Null on desktop browsers and native builds.
var touch_controls: TouchControls
## Logical px the bottom-corner HUD blocks (and campaign subtitles) keep clear of the touch thumb arc. 0 = desktop.
var touch_side_inset: float = 0.0
## Logical px per CSS point while the touch layer is active (touch targets are sized in points)
var touch_u: float = 1.0
var _touch_btns: Array[Control] = [] # menu buttons boosted to a comfortable tap height in touch mode
var _touch_hide: Array[Control] = [] # keyboard / desktop-only menu items hidden in touch mode
var _touch_relabel: Array = [] # [Button, desktop text, touch text]
var _touch_rows: Array = [] # [option row, option key]: left half steps down, right half steps up in touch mode
var _settings_body: Control
var _title_tick_t: float = 0.0
var _title_t0_ms: int = 0
var _sb_pill: StyleBoxFlat
var _sb_pill_locked: StyleBoxFlat
var _sb_glass: StyleBoxFlat
var _stamp_sig: int = -1
var _sector: String = ""
var _blackout_t: float = 0.0
var _contract: Dictionary = {}
var _mastery: Dictionary = {}
var _intel_found: int = 0
var _intel_total: int = 6
var _intel_logs: Array = []
var _boss_subtitle: String = ""
var _boss_phase: int = 1
var _boss_extra: int = 0
var _boss_wp_frac: float = -1.0
var _boss_wp_label: String = ""
var _boss_ghost_hold: float = 0.0
var _wp_rupture_t: float = 0.0
var _hp_ghost_hold: float = 0.0
var _lean: float = 0.0
var _flash_on: bool = true
var _armor_frac: float = -1.0
var _last_cw: int = -1
var _strip_t: float = 0.0
var _inv_tabs: Dictionary = {}
var _inv_tab_btns: Dictionary = {}
var _intel_body: VBoxContainer
static var _web_initial_boot_done: bool = false
var _web_html_boot_active: bool = false
var defer_secondary_panels: bool = false
var _secondary_panels_built: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	_font = ThemeDB.fallback_font
	_font_b = FontVariation.new()
	_font_b.base_font = _font
	_font_b.variation_embolden = 0.55
	_font_b.spacing_glyph = 1
	_font_c = FontVariation.new()
	_font_c.base_font = _font
	_font_c.variation_embolden = 0.4
	_font_c.variation_transform = Transform2D(Vector2(0.86, 0.0), Vector2(0.0, 1.0), Vector2.ZERO)
	# Wide-tracked display cut for the title lockup, and a lightly tracked telemetry cut for stamps / labels
	_font_title = FontVariation.new()
	_font_title.base_font = _font
	_font_title.variation_embolden = 0.95
	_font_title.spacing_glyph = 9
	_font_wide = FontVariation.new()
	_font_wide.base_font = _font
	_font_wide.variation_embolden = 0.5
	_font_wide.spacing_glyph = 2
	# Cached dark-glass boxes for the drawn HUD (one draw_style_box call each, nothing allocated per frame)
	_sb_glass = _box(Color(0.012, 0.016, 0.020, 0.56), Color(1.0, 1.0, 1.0, 0.07), 1, 0.0, 3)
	_sb_pill = _box(Color(0.014, 0.018, 0.022, 0.70), Color(1.0, 1.0, 1.0, 0.13), 1, 0.0, 15)
	_sb_pill_locked = _box(Color(0.045, 0.012, 0.012, 0.70), Color(0.85, 0.24, 0.20, 0.55), 1, 0.0, 15)

	for k in ["ui_click", "ui_hover", "ui_buy", "ui_deny", "points_tick", "wave_start", "wave_clear"]:
		var ap := "res://assets/audio/%s.wav" % k
		if ResourceLoader.exists(ap):
			_sfx[k] = TextureDedup.claim(ap)
	_ui_click = AudioStreamPlayer.new()
	_ui_click.volume_db = -9.0
	add_child(_ui_click)
	_ui_aux = AudioStreamPlayer.new()
	_ui_aux.volume_db = -7.0
	add_child(_ui_aux)

	# Full-screen bodycam fisheye / CMOS post-processing TextureRect (zero-copy from SubViewport!)
	post_rect = TextureRect.new()
	post_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	post_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	post_rect.stretch_mode = TextureRect.STRETCH_SCALE
	post_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post_mat = ShaderMaterial.new()
	post_mat.shader = TextureDedup.claim("res://shaders/bodycam_post.gdshader")
	post_rect.material = post_mat
	add_child(post_rect)

	scope_overlay = SniperScopeOverlay.new()
	scope_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	scope_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scope_overlay.visible = false
	add_child(scope_overlay)

	_panels = _make_layer(0)
	_reticle = _make_layer(1)
	_banners = _make_layer(2)
	# Top-right camera stamp: its own layer so it stays on in Immersive HUD mode (it is part of the footage)
	_stamp = _make_layer(5)

	# Plain-text mirror of the drawn camera stamp (kept for tools; transparent, the stamp layer draws the real one)
	rec_label = Label.new()
	rec_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	rec_label.offset_left = -330
	rec_label.offset_top = 20
	rec_label.offset_right = -MARGIN
	rec_label.offset_bottom = 66
	rec_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rec_label.add_theme_font_size_override("font_size", 12)
	rec_label.add_theme_color_override("font_color", Color(0.92, 0.94, 0.92, 0.62))
	rec_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	rec_label.add_theme_constant_override("shadow_offset_x", 1)
	rec_label.add_theme_constant_override("shadow_offset_y", 1)
	rec_label.text = "REC  2026-11-24 23:41:08\nUNIT-04 · CAM 1"
	rec_label.modulate = Color(1.0, 1.0, 1.0, 0.0)
	rec_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rec_label)

	# Plain-text mirrors of the drawn HUD. Hidden; kept so tools and tests can read the current values as strings.
	stats_label = Label.new()
	stats_label.visible = false
	add_child(stats_label)
	prompt_label = Label.new()
	prompt_label.visible = false
	add_child(prompt_label)
	toast_label = Label.new()
	toast_label.visible = false
	add_child(toast_label)

	hit_marker = TacticalHitmarker.new()
	hit_marker.set_anchors_preset(Control.PRESET_CENTER)
	hit_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hit_marker.visible = false
	add_child(hit_marker)
	scope_overlay.update_scope(0.0, 1.0, Vector2.ZERO)

	perf_label = Label.new()
	perf_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	perf_label.offset_left = MARGIN
	perf_label.offset_top = -168
	perf_label.offset_right = 600
	perf_label.offset_bottom = -124
	perf_label.add_theme_font_size_override("font_size", 12)
	perf_label.add_theme_color_override("font_color", Color(0.72, 0.96, 0.72, 0.90))
	perf_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.92))
	perf_label.add_theme_constant_override("shadow_offset_x", 1)
	perf_label.add_theme_constant_override("shadow_offset_y", 1)
	perf_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	perf_label.visible = false
	add_child(perf_label)

	campaign_overlay_mount = Control.new()
	campaign_overlay_mount.name = "CampaignOverlayMount"
	campaign_overlay_mount.set_anchors_preset(Control.PRESET_FULL_RECT)
	campaign_overlay_mount.mouse_filter = Control.MOUSE_FILTER_IGNORE
	campaign_overlay_mount.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(campaign_overlay_mount)
	if TouchControls.detect():
		_mount_touch_controls()

	_build_title_overlay()
	_build_loading_overlay()
	if not defer_secondary_panels:
		ensure_secondary_panels()
	_set_gameplay_layers_visible(false)
	if touch_controls:
		apply_touch_layout(true)


func _mount_touch_controls() -> void:
	if touch_controls:
		return
	touch_controls = TouchControls.new()
	touch_controls.hud = self
	add_child(touch_controls)
	move_child(touch_controls, campaign_overlay_mount.get_index() + 1)


## Re-evaluates the TOUCH CONTROLS setting at runtime: mounts or removes the touch layer and re-lays out the menus
func refresh_touch_controls() -> void:
	var want := TouchControls.detect()
	if want and touch_controls == null:
		_mount_touch_controls()
		apply_touch_layout(true)
	elif not want and touch_controls != null:
		var tc := touch_controls
		touch_controls = null
		tc.shutdown()
		remove_child(tc)
		tc.queue_free()
		apply_touch_layout(false)


## Called by TouchControls on every layout: inset of the bottom-corner HUD blocks, and the point scale for menus
func set_touch_side_inset(inset: float, u: float = -1.0) -> void:
	touch_side_inset = inset
	if u > 0.0 and absf(u - touch_u) > 0.01:
		touch_u = u
		if touch_controls:
			apply_touch_layout(true)
	for c in campaign_overlay_mount.get_children():
		if c.has_method("set_touch_side_inset"):
			c.set_touch_side_inset(inset)
	_sig = -1
	if _panels:
		_panels.queue_redraw()


## Touch mode menus: critical buttons at least 40 pt tall, keyboard-only hints and Report Feedback hidden, option rows
## tappable by halves. `on` false restores the desktop layout exactly (only ever reached after touch mode was on).
func apply_touch_layout(on: bool) -> void:
	if on:
		touch_u = TouchControls.css_size().x
		touch_u = get_viewport().get_visible_rect().size.x / maxf(touch_u, 1.0)
	var tap_h := 40.0 * touch_u
	for b in _touch_btns:
		if b == null or not is_instance_valid(b):
			continue
		if not b.has_meta("_touch_base"):
			b.set_meta("_touch_base", b.custom_minimum_size)
		var base: Vector2 = b.get_meta("_touch_base")
		b.custom_minimum_size = Vector2(base.x, maxf(base.y, tap_h)) if on else base
	for c in _touch_hide:
		if c == null or not is_instance_valid(c):
			continue
		if on:
			if not c.has_meta("_touch_vis"):
				c.set_meta("_touch_vis", c.visible)
			c.visible = false
		elif c.has_meta("_touch_vis"):
			c.visible = bool(c.get_meta("_touch_vis"))
			c.remove_meta("_touch_vis")
	for e in _touch_relabel:
		var c: Control = e[0]
		if c and is_instance_valid(c):
			c.set("text", str(e[2]) if on else str(e[1]))
	for e in _touch_rows:
		var row: Control = e[0]
		if row == null or not is_instance_valid(row):
			continue
		if on and not row.has_meta("_touch_wired"):
			row.set_meta("_touch_wired", true)
			var key := str(e[1])
			row.gui_input.connect(func(ev: InputEvent): _touch_row_input(ev, row, key))
		if on:
			row.mouse_filter = Control.MOUSE_FILTER_STOP
	if _settings_body:
		# The taller RESUME bar comes out of the tab body (the card itself keeps its 1280x720-safe size)
		if not _settings_body.has_meta("_touch_base"):
			_settings_body.set_meta("_touch_base", _settings_body.custom_minimum_size)
		var bb: Vector2 = _settings_body.get_meta("_touch_base")
		_settings_body.custom_minimum_size = Vector2(bb.x, bb.y - maxf(0.0, tap_h - 40.0)) if on else bb
	for c in campaign_overlay_mount.get_children():
		if c.has_method("apply_touch_layout"):
			c.apply_touch_layout(on)
	if title_panel:
		title_panel.queue_redraw()


func _touch_row_input(ev: InputEvent, row: Control, key: String) -> void:
	if not TouchControls.active:
		return
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		emit_signal("option_action", key, -1 if (ev as InputEventMouseButton).position.x < row.size.x * 0.5 else 1)
		play_ui("ui_click")
		row.accept_event()


func ensure_secondary_panels() -> void:
	if _secondary_panels_built:
		return
	_secondary_panels_built = true
	_build_defeat_overlay()
	_build_victory_overlay()
	_build_settings_overlay()
	if loading_overlay and loading_overlay.get_parent() == self:
		move_child(loading_overlay, get_child_count() - 1)
	if touch_controls:
		apply_touch_layout(true)


func _make_layer(kind: int) -> DrawLayer:
	var l := DrawLayer.new()
	l.hud = self
	l.kind = kind
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _set_gameplay_layers_visible(v: bool) -> void:
	if _panels: _panels.visible = v
	if _reticle: _reticle.visible = v
	if _banners: _banners.visible = v
	if _stamp: _stamp.visible = v


func play_ui(kind: String, pitch := 1.0) -> void:
	if not _sfx.has(kind):
		return
	var pl := _ui_click if (kind == "ui_click" or kind == "ui_hover") else _ui_aux
	pl.stream = _sfx[kind]
	pl.pitch_scale = pitch
	pl.play()


# ---------------------------------------------------------------------------------------------------------------------
# Shared widget styling
# ---------------------------------------------------------------------------------------------------------------------

func _box(bg: Color, border: Color, bw := 1, margin := 10.0, radius := 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_content_margin_all(margin)
	sb.set_corner_radius_all(radius)
	return sb


func _style_button(b: Button, primary := false, font_size := 14) -> void:
	# Tactical dark glass: hairline border at rest; hover lights an amber edge with a 3 px leading bar.
	# Content margins are explicit, so the thicker bar never shifts the label.
	var base := Color(0.055, 0.063, 0.074, 0.90)
	var edge := Color(1.0, 1.0, 1.0, 0.11)
	if primary:
		base = Color(0.20, 0.15, 0.065, 0.92)
		edge = Color(0.96, 0.76, 0.34, 0.80)
	var n := _box(base, edge, 1, 9.0)
	if primary:
		n.border_width_left = 3
	var h := _box(base.lightened(0.07), Color(COL_AMBER, 0.95), 1, 9.0)
	h.border_width_left = 3
	var pr := _box(base.darkened(0.30), COL_AMBER, 1, 9.0)
	pr.border_width_left = 3
	var d := _box(Color(0.045, 0.05, 0.056, 0.62), Color(1.0, 1.0, 1.0, 0.05), 1, 9.0)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", pr)
	b.add_theme_stylebox_override("focus", h)
	b.add_theme_stylebox_override("disabled", d)
	b.add_theme_font_override("font", _font_b)
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", COL_TEXT if not primary else Color(1.0, 0.90, 0.66))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.94, 0.78))
	b.add_theme_color_override("font_pressed_color", COL_AMBER)
	b.add_theme_color_override("font_disabled_color", Color(0.42, 0.45, 0.46))
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func(): play_ui("ui_click"))
	b.mouse_entered.connect(func():
		if not b.disabled:
			play_ui("ui_hover"))


func _label(text: String, size: int, col: Color, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if bold:
		l.add_theme_font_override("font", _font_b)
	return l


func _make_card_style(border_col := Color(0.28, 0.34, 0.36, 0.92)) -> StyleBoxFlat:
	# Every overlay card: near-black glass, an accent-tinted 1 px hairline (2 px on top) and a soft drop shadow.
	# The strong accent cap lives in _card_header().
	var sb := _box(Color(0.020, 0.025, 0.031, 0.95), Color(border_col, 0.34), 1, 20.0, 3)
	sb.border_width_top = 2
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	sb.shadow_size = 16
	return sb


## Card header used by every overlay: small telemetry tag over a bold title, with a thin accent cap above.
func _card_header(title: String, tag: String, accent: Color) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	var cap := ColorRect.new()
	cap.color = Color(accent, 0.95)
	cap.custom_minimum_size = Vector2(44, 2)
	cap.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(cap)
	var tg := _label(tag, 10, Color(accent, 0.85))
	tg.add_theme_font_override("font", _font_wide)
	v.add_child(tg)
	var tl := _label(title, 22, Color(0.96, 0.94, 0.88), true)
	v.add_child(tl)
	return v


func _rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(1.0, 1.0, 1.0, 0.08)
	r.custom_minimum_size = Vector2(0, 1)
	return r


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


static var _tri_icon_cache: Dictionary = {}

static func release_static_caches() -> void:
	_tri_icon_cache.clear()

static func prefetch_assets() -> void:
	if OS.has_feature("web"):
		return
	for k in ["ui_click", "ui_hover", "ui_buy", "ui_deny", "points_tick", "wave_start", "wave_clear"]:
		TextureDedup.prefetch("res://assets/audio/%s.wav" % k)
	TextureDedup.prefetch("res://shaders/bodycam_post.gdshader")


## Small anti-aliased play triangle for the title CTA (the default font has no reliable U+25B6 on Web)
func _tri_icon(col: Color, s := 12) -> ImageTexture:
	var ck := "%d_%d_%d_%d_%d" % [int(col.r8), int(col.g8), int(col.b8), int(col.a8), s]
	if _tri_icon_cache.has(ck):
		return _tri_icon_cache[ck] as ImageTexture
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in range(s):
		for x in range(s):
			var cov := 0.0
			for sy in range(3):
				for sx in range(3):
					var px := (float(x) + (float(sx) + 0.5) / 3.0) / float(s)
					var py := (float(y) + (float(sy) + 0.5) / 3.0) / float(s)
					# Triangle (0.12,0.05) (0.12,0.95) (0.92,0.5)
					if px >= 0.12 and absf(py - 0.5) <= 0.45 * (0.92 - px) / 0.80:
						cov += 1.0
			img.set_pixel(x, y, Color(col, col.a * cov / 9.0))
	var tex := ImageTexture.create_from_image(img)
	_tri_icon_cache[ck] = tex
	return tex


# ---------------------------------------------------------------------------------------------------------------------
# Title
# ---------------------------------------------------------------------------------------------------------------------

func _build_title_overlay() -> void:
	## Live lobby stays the hero: a whisper-light grade over everything, a left-edge scrim (0..42 % width) behind the
	## lockup and command rail, and raw camera telemetry in the corners. Nothing opaque covers the centre/right.
	title_panel = Control.new()
	title_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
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

	# Corner telemetry (STANDBY stamp, live incident clock, viewfinder ticks, key hints): drawn, redrawn twice a second
	_title_stamp = DrawLayer.new()
	_title_stamp.hud = self
	_title_stamp.kind = 4
	_title_stamp.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_panel.add_child(_title_stamp)

	# The title shows the feed of whichever mode this scene booted
	var story := GameManager.boot_mode == "campaign"
	var vb := VBoxContainer.new()
	vb.anchor_top = 0.5
	vb.anchor_bottom = 0.5
	vb.offset_left = 84
	vb.offset_right = 520
	vb.offset_top = -290
	vb.offset_bottom = 290
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 0)

	var case_l := _label("MP CAM  ·  CPL. REYES  ·  CHAPTER 0" if story else "UNIT-04  ·  CAM 1  ·  CASE FILE 1124", 11, Color(0.95, 0.40, 0.32, 0.92))
	case_l.add_theme_font_override("font", _font_wide)
	vb.add_child(case_l)
	var t := _label("DEADCAM", 74, Color(0.96, 0.95, 0.91))
	t.add_theme_font_override("font", _font_title)
	t.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	t.add_theme_constant_override("shadow_offset_y", 2)
	vb.add_child(t)
	var t2 := _label("//  BLACKOUT", 25, COL_AMBER)
	t2.add_theme_font_override("font", _font_title)
	vb.add_child(t2)
	var gap1 := Control.new()
	gap1.custom_minimum_size = Vector2(0, 12)
	vb.add_child(gap1)
	# Hairline amber divider: a short bright lead-in, then a long faint run
	var div := HBoxContainer.new()
	div.add_theme_constant_override("separation", 0)
	var d_hot := ColorRect.new()
	d_hot.color = COL_AMBER
	d_hot.custom_minimum_size = Vector2(46, 2)
	div.add_child(d_hot)
	var d_run := ColorRect.new()
	d_run.color = Color(COL_AMBER, 0.32)
	d_run.custom_minimum_size = Vector2(330, 1)
	d_run.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	div.add_child(d_run)
	vb.add_child(div)
	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0, 12)
	vb.add_child(gap2)
	var op := _label("SUB-LEVEL ZERO  ·  DETENTION ANNEX" if story else "SECTOR 04  ·  ASYLUM QUARANTINE  ·  NIGHT", 12, Color(0.80, 0.82, 0.80, 0.92))
	op.add_theme_font_override("font", _font_wide)
	vb.add_child(op)
	var gap_l := Control.new()
	gap_l.custom_minimum_size = Vector2(0, 6)
	vb.add_child(gap_l)
	# Both lines must fit on one row: a wrapped one pushes the mode chips down, and they jump on every mode switch
	var lore := _label("CW3 Ines Marlow wakes below Fort Blackwood. Light wakes them." if story
			else "Blackwood Asylum lost power at 23:41. Nobody came back out.", 12, Color(COL_DIM, 0.85))
	lore.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lore.custom_minimum_size = Vector2(400, 0)
	vb.add_child(lore)
	var gap3 := Control.new()
	gap3.custom_minimum_size = Vector2(0, 18)
	vb.add_child(gap3)

	# Mode selector: the lit chip is the mode this feed is on, the other one switches
	var modes := HBoxContainer.new()
	modes.add_theme_constant_override("separation", 6)
	modes.add_child(_mode_chip("campaign", "STORY CAMPAIGN: SUB-LEVEL ZERO", 270.0))
	modes.add_child(_mode_chip("horde", "HORDE MODE", 124.0))
	vb.add_child(modes)
	var gap4 := Control.new()
	gap4.custom_minimum_size = Vector2(0, 10)
	vb.add_child(gap4)

	# Command rail: transparent rows; hover / keyboard focus slides the label right behind an amber leading bar
	var rail := VBoxContainer.new()
	rail.add_theme_constant_override("separation", 3)
	_title_start_btn = _rail_button("START RECORDING", true)
	_title_start_btn.icon = _tri_icon(Color(1.0, 1.0, 1.0, 1.0))
	_title_start_btn.add_theme_constant_override("h_separation", 12)
	_title_start_btn.pressed.connect(func():
		if not _title_input_blocked():
			emit_signal("start_requested"))
	rail.add_child(_title_start_btn)
	_touch_btns.append(_title_start_btn)
	var day_btn := _rail_button("ALT DEPLOY  ·  WINTER DAYLIGHT", false, 11)
	day_btn.custom_minimum_size = Vector2(400, 30)
	day_btn.pressed.connect(func():
		if not _title_input_blocked():
			emit_signal("start_daylight_requested"))
	day_btn.visible = not story # there is no daylight underground
	rail.add_child(day_btn)
	_touch_btns.append(day_btn)
	if story:
		# The column is centred: hold the missing row's height, so the mode chips stay under the pointer on a switch
		var day_gap := Control.new()
		day_gap.custom_minimum_size = Vector2(0, 33)
		rail.add_child(day_gap)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 8)
	rail.add_child(sp)
	var cfg_btn := _rail_button("SETTINGS & OPTICS")
	cfg_btn.pressed.connect(func():
		if not _title_input_blocked():
			emit_signal("open_settings_requested")
			_show_settings_tab("GAME"))
	rail.add_child(cfg_btn)
	_touch_btns.append(cfg_btn)
	var ctl_btn := _rail_button("CONTROLS")
	ctl_btn.pressed.connect(func():
		if not _title_input_blocked():
			emit_signal("open_settings_requested")
			_show_settings_tab("CONTROLS"))
	rail.add_child(ctl_btn)
	_touch_hide.append(ctl_btn) # keyboard bindings page
	var fb_btn := _rail_button("REPORT FEEDBACK")
	fb_btn.pressed.connect(func():
		if not _title_input_blocked():
			emit_signal("open_feedback_requested"))
	rail.add_child(fb_btn)
	_touch_hide.append(fb_btn)
	if not OS.has_feature("web"):
		var quit_btn := _rail_button("QUIT TO DESKTOP", false, 12)
		quit_btn.custom_minimum_size = Vector2(400, 34)
		quit_btn.pressed.connect(func():
			if not _title_input_blocked():
				get_tree().quit())
		rail.add_child(quit_btn)
	vb.add_child(rail)
	title_panel.add_child(vb)

	# Personal best stamp, bottom-left
	_title_best_lbl = _label("", 11, Color(0.78, 0.80, 0.78, 0.80))
	_title_best_lbl.add_theme_font_override("font", _font_wide)
	_title_best_lbl.anchor_top = 1.0
	_title_best_lbl.anchor_bottom = 1.0
	_title_best_lbl.offset_left = 84
	_title_best_lbl.offset_right = 700
	_title_best_lbl.offset_top = -62
	_title_best_lbl.offset_bottom = -44
	_title_best_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_best_lbl.text = "BEST RECORD  ·  NO FOOTAGE ON FILE"
	title_panel.add_child(_title_best_lbl)

	# Keyboard friendly: START takes focus whenever the title comes up, arrows walk the rail
	title_panel.visibility_changed.connect(func():
		if title_panel.visible:
			_title_t0_ms = Time.get_ticks_msec()
			if _title_start_btn and _title_start_btn.is_inside_tree():
				_title_start_btn.call_deferred("grab_focus"))
	_title_t0_ms = Time.get_ticks_msec()
	add_child(title_panel)
	if _title_start_btn:
		_title_start_btn.call_deferred("grab_focus")


func _mode_chip(mode: String, text: String, width: float) -> Button:
	var active := GameManager.boot_mode == mode
	var b := Button.new()
	b.name = "Mode_%s" % mode
	b.text = text
	b.custom_minimum_size = Vector2(width, 30)
	_touch_btns.append(b)
	var rest := _box(Color(COL_AMBER, 0.94) if active else Color(0.02, 0.024, 0.03, 0.62),
			Color(1.0, 0.90, 0.62) if active else Color(1.0, 1.0, 1.0, 0.20), 1, 5.0)
	var hot := _box(Color(COL_AMBER, 0.94) if active else Color(COL_AMBER, 0.16), COL_AMBER, 2, 5.0)
	for state in ["normal", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, rest)
	b.add_theme_stylebox_override("hover", hot)
	# The focus box is drawn over the state box: outline only, so the lit chip stays lit
	var ring := _box(Color(0, 0, 0, 0), Color(1.0, 0.96, 0.82), 2, 5.0)
	ring.draw_center = false
	b.add_theme_stylebox_override("focus", ring)
	b.add_theme_font_override("font", _font_wide)
	b.add_theme_font_size_override("font_size", 11)
	var dark := Color(0.05, 0.04, 0.025)
	b.add_theme_color_override("font_color", dark if active else Color(0.86, 0.88, 0.86, 0.86))
	for state in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, dark if active else Color(1.0, 0.93, 0.76))
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_entered.connect(func():
		if not _title_input_blocked():
			b.grab_focus()
		play_ui("ui_hover"))
	b.pressed.connect(func():
		if active or _title_input_blocked():
			return
		play_ui("ui_click")
		emit_signal("boot_mode_requested", mode))
	return b


## A title button only acts while the title is the top-most screen (a focused rail row must not fire under Settings)
func _title_input_blocked() -> bool:
	if not title_panel.visible:
		return true
	if _web_html_boot_active:
		return true
	if (settings_panel and settings_panel.visible) or (feedback_panel and feedback_panel.visible):
		return true
	return loading_overlay != null and loading_overlay.visible


func _rail_button(text: String, primary := false, font_size := 15) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(400, 50 if primary else 40)
	var rest_bg := Color(COL_AMBER, 0.08) if primary else Color(0, 0, 0, 0)
	var n := _box(rest_bg, Color(COL_AMBER, 0.9 if primary else 0.0), 0, 0.0, 1)
	n.border_width_left = 3 if primary else 0
	n.content_margin_left = 18
	n.content_margin_right = 14
	n.content_margin_top = 8
	n.content_margin_bottom = 8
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
	b.add_theme_color_override("font_color", Color(1.0, 0.98, 0.94) if primary else Color(0.86, 0.88, 0.86, 0.92 if font_size >= 14 else 0.62))
	b.add_theme_color_override("font_hover_color", dark if primary else Color(1.0, 0.93, 0.76))
	b.add_theme_color_override("font_focus_color", dark if primary else Color(1.0, 0.93, 0.76))
	b.add_theme_color_override("font_pressed_color", dark if primary else COL_AMBER)
	b.add_theme_color_override("font_hover_pressed_color", dark if primary else COL_AMBER)
	b.add_theme_color_override("icon_normal_color", Color(1.0, 0.98, 0.94))
	b.add_theme_color_override("icon_hover_color", dark)
	b.add_theme_color_override("icon_focus_color", dark)
	b.add_theme_color_override("icon_pressed_color", dark)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(func(): play_ui("ui_click"))
	b.mouse_entered.connect(func():
		# Mouse and keyboard share one highlight: hovering moves focus
		if not _title_input_blocked():
			b.grab_focus()
		play_ui("ui_hover"))
	return b


func _incident_clock(elapsed_s: int) -> String:
	var t := INCIDENT_CLOCK_S + maxi(0, elapsed_s)
	var day := 24 + int(t / 86400.0)
	t = t % 86400
	return "2026-11-%02d  %02d:%02d:%02d" % [day, int(t / 3600.0), int(t / 60.0) % 60, t % 60]


func _draw_title_stamp(ci: Control) -> void:
	var w := ci.size.x
	var h := ci.size.y
	if w < 100.0:
		return
	var now_ms := Time.get_ticks_msec()
	var el := int((now_ms - _title_t0_ms) / 1000.0)
	# Viewfinder ticks: thin, quiet, framing the live feed
	var m := 30.0
	var L := 26.0
	var bc := Color(0.92, 0.92, 0.88, 0.34)
	for corner: Vector2 in [Vector2(m, m), Vector2(w - m, m), Vector2(m, h - m), Vector2(w - m, h - m)]:
		var sx := 1.0 if corner.x < w * 0.5 else -1.0
		var sy := 1.0 if corner.y < h * 0.5 else -1.0
		ci.draw_line(corner, corner + Vector2(L * sx, 0.0), bc, 1.5)
		ci.draw_line(corner, corner + Vector2(0.0, L * sy), bc, 1.5)
	# Top-right: STANDBY  o  /  UNIT-04 · CAM 1  /  incident clock
	var rx := w - 64.0
	var y := 64.0
	var blink := (now_ms % 1400) < 900
	var sb := "STANDBY"
	var sbw := _tw(_font_wide, sb, 13)
	_txt(ci, _font_wide, Vector2(rx - sbw, y), sb, 13, Color(0.96, 0.95, 0.90, 0.92))
	var dot := Vector2(rx - sbw - 14.0, y - 5.0)
	ci.draw_arc(dot, 5.0, 0.0, TAU, 20, Color(0.95, 0.30, 0.24, 0.95 if blink else 0.35), 1.6, true)
	if blink:
		ci.draw_circle(dot, 1.8, Color(0.95, 0.30, 0.24, 0.7))
	var u := "UNIT-04  ·  CAM 1"
	_txt(ci, _font_wide, Vector2(rx - _tw(_font_wide, u, 11), y + 19.0), u, 11, Color(COL_DIM, 0.95))
	var clk := _incident_clock(el)
	_txt(ci, _font_wide, Vector2(rx - _tw(_font_wide, clk, 11), y + 36.0), clk, 11, Color(COL_DIM, 0.80))
	# Bottom-right: key hints
	if not TouchControls.active: # keyboard-only hints
		var hint := "ENTER  SELECT     UP / DOWN  NAVIGATE     ESC  SETTINGS"
		_txt(ci, _font_wide, Vector2(rx - _tw(_font_wide, hint, 10), h - 48.0), hint, 10, Color(COL_DIM, 0.62))


func _controls_grid() -> GridContainer:
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 5)
	var rows := [
		["WASD", "Move", "SHIFT", "Sprint"],
		["LMB", "Fire / combo (hold: heavy)", "RMB", "Aim / block · parry"],
		["R", "Reload / throw melee", "E", "Interact / retrieve"],
		["Z / X", "Tactical lean (tap or hold)", "H", "Inspect weapon / mag check"],
		["V", "Quick melee / kick · stomp", "G", "Throw grenade"],
		["Q", "Cycle grenade", "F", "Flashlight"],
		["1-3", "Firearms", "4 · 5", "Special · melee"],
		["C / CTRL", "Crouch", "SPACE", "Jump"],
		["I", "Loadout & intel archive", "ESC", "Pause / settings"],
	]
	for r in rows:
		for i in range(4):
			var is_key := (i % 2 == 0)
			var l := _label(str(r[i]), 12, COL_AMBER if is_key else COL_TEXT, is_key)
			if is_key:
				l.custom_minimum_size = Vector2(70, 0)
				l.add_theme_font_override("font", _font_wide)
			else:
				l.custom_minimum_size = Vector2(196, 0)
			g.add_child(l)
	return g


func set_best_record(best_wave: int, best_kills: int) -> void:
	if _title_best_lbl and GameManager.boot_mode == "campaign":
		_title_best_lbl.text = "STORY CAMPAIGN  ·  5 CHAPTERS  ·  SUB-LEVEL ZERO"
	elif _title_best_lbl:
		_title_best_lbl.text = ("BEST RECORD  ·  WAVE %02d  ·  %d KILLS" % [best_wave, best_kills]) if best_wave > 0 else "BEST RECORD  ·  NO FOOTAGE ON FILE"


# ---------------------------------------------------------------------------------------------------------------------
# Loading
# ---------------------------------------------------------------------------------------------------------------------

func _build_loading_overlay() -> void:
	loading_overlay = ColorRect.new()
	loading_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	loading_overlay.color = Color(0.027, 0.035, 0.047, 1.0) # Exact #07090C match to web_shell.html & boot_splash.png
	loading_overlay.visible = false
	loading_overlay.mouse_filter = Control.MOUSE_FILTER_STOP

	_loading_canvas = DrawLayer.new()
	_loading_canvas.hud = self
	_loading_canvas.kind = 3
	_loading_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	loading_overlay.add_child(_loading_canvas)

	# Hidden plain-text mirrors kept so tools/tests querying _loading_label/_loading_tip continue to work cleanly
	_loading_label = Label.new()
	_loading_label.visible = false
	_loading_label.text = _loading_msg
	loading_overlay.add_child(_loading_label)
	_loading_tip = Label.new()
	_loading_tip.visible = false
	_loading_tip_idx = int(Time.get_ticks_msec() / 7.0) % TIPS.size()
	_loading_tip.text = "TIP   " + str(TIPS[_loading_tip_idx])
	loading_overlay.add_child(_loading_tip)
	_loading_bar_bg = ColorRect.new()
	_loading_bar_bg.visible = false
	_loading_bar = ColorRect.new()
	_loading_bar.visible = false
	_loading_bar_bg.add_child(_loading_bar)
	loading_overlay.add_child(_loading_bar_bg)

	_loading_start_ms = Time.get_ticks_msec()
	add_child(loading_overlay)


func _push_web_loader_progress(pct: float, msg: String, detail: String, stage: int) -> void:
	if not OS.has_feature("web") or not ClassDB.class_exists("JavaScriptBridge"):
		return
	var js := "window.__deadcamProgress && window.__deadcamProgress(%s, %s, %s, %d)" % [
		str(clampf(pct, 0.0, 1.0)), JSON.stringify(msg), JSON.stringify(detail), stage
	]
	JavaScriptBridge.eval(js, true)


func is_loading_active() -> bool:
	return _web_html_boot_active or (loading_overlay != null and loading_overlay.visible)


func _signal_web_loader_ready() -> void:
	if not OS.has_feature("web") or not ClassDB.class_exists("JavaScriptBridge"):
		return
	JavaScriptBridge.eval("window.__deadcamReady && window.__deadcamReady()", true)


func reset_loading_progress(initial_msg := "INITIALIZING OPTICS...", initial_pct := 0.03, stage := 0, detail := "") -> void:
	_loading_finishing = false
	_loading_target_pct = clampf(initial_pct, 0.0, 1.0)
	_loading_vis_pct = _loading_target_pct
	_loading_stage = clampi(stage, 0, LOADING_STAGES.size())
	_loading_msg = initial_msg
	_loading_detail = detail
	_loading_start_ms = Time.get_ticks_msec()
	_loading_tip_t = 0.0
	_loading_tip_idx = int(Time.get_ticks_msec() / 7.0) % TIPS.size()
	if _loading_label:
		_loading_label.text = _loading_msg
	if _loading_tip:
		_loading_tip.text = "TIP   " + str(TIPS[_loading_tip_idx])
	# On initial Web boot, keep the SINGLE unified HTML loader (#boot) covering the screen and drive it via JS
	# so the player NEVER sees a second loading screen pop up after the first!
	if OS.has_feature("web") and not _web_initial_boot_done:
		var html_alive := true
		if ClassDB.class_exists("JavaScriptBridge"):
			html_alive = bool(JavaScriptBridge.eval("Boolean(!window.__deadcamBootActive || window.__deadcamBootActive())", true))
		if html_alive:
			_web_html_boot_active = true
			if loading_overlay:
				loading_overlay.visible = false
			_push_web_loader_progress(_loading_target_pct, _loading_msg, _loading_detail, _loading_stage)
			return
		_web_initial_boot_done = true
	if loading_overlay:
		loading_overlay.modulate.a = 1.0
		loading_overlay.visible = true
		if OS.has_feature("web") and ClassDB.class_exists("JavaScriptBridge"):
			JavaScriptBridge.eval("window.__dcSecondLoaderCount = (window.__dcSecondLoaderCount || 0) + 1;", true)
	if _loading_canvas:
		_loading_canvas.queue_redraw()


func set_loading_status(msg: String, progress: float = -1.0, stage: int = -1, detail: String = "") -> void:
	var clean_msg := msg
	if clean_msg.begins_with("BODYCAM-04 // "):
		clean_msg = clean_msg.substr(14)
	_loading_msg = clean_msg
	if _loading_label:
		_loading_label.text = msg
	if stage >= 0:
		_loading_stage = maxi(_loading_stage, clampi(stage, 0, LOADING_STAGES.size()))
	if detail != "":
		_loading_detail = detail
	# Strictly monotonic: progress can NEVER jump backwards during multi-stage boot!
	if progress >= 0.0:
		_loading_target_pct = maxf(_loading_target_pct, clampf(progress, 0.0, 1.0))
	elif _loading_target_pct < 0.03:
		_loading_target_pct = 0.03
	if _web_html_boot_active:
		_push_web_loader_progress(_loading_target_pct, _loading_msg, _loading_detail, _loading_stage)
		return
	# Snap visual progress forward gently when a major jump happens so every yielded frame reflects progress immediately
	if _loading_vis_pct < _loading_target_pct:
		_loading_vis_pct = lerpf(_loading_vis_pct, _loading_target_pct, 0.45)
	if _loading_bar:
		_loading_bar.size = Vector2(660.0 * _loading_vis_pct, 6.0)
	if _loading_canvas:
		_loading_canvas.queue_redraw()


func finish_loading_overlay() -> void:
	if _web_html_boot_active:
		_loading_finishing = true
		_loading_target_pct = 1.0
		_loading_vis_pct = 1.0
		_push_web_loader_progress(1.0, "LIVE FEED ONLINE", "ALL PIPELINES READY", LOADING_STAGES.size())
		var wtree := get_tree()
		if wtree:
			await wtree.process_frame
		_signal_web_loader_ready()
		_web_html_boot_active = false
		_web_initial_boot_done = true
		_loading_finishing = false
		if is_instance_valid(loading_overlay):
			loading_overlay.visible = false
		return
	if loading_overlay == null or not loading_overlay.visible:
		return
	_loading_finishing = true
	_loading_target_pct = 1.0
	_loading_vis_pct = 1.0
	_loading_stage = LOADING_STAGES.size()
	_loading_msg = "SECTOR READY  //  ENTERING LIVE FEED"
	_loading_detail = "ALL PIPELINES ONLINE"
	if _loading_label:
		_loading_label.text = _loading_msg
	if _loading_canvas:
		_loading_canvas.queue_redraw()
	var tree := get_tree()
	if tree == null:
		loading_overlay.visible = false
		_loading_finishing = false
		return
	# Hold one frame so the player cleanly sees 100% before fading crisply into the game
	await tree.process_frame
	if not is_instance_valid(loading_overlay) or not loading_overlay.visible:
		_loading_finishing = false
		return
	var tw := create_tween()
	var fade_dur := 0.10 if OS.has_feature("web") else 0.03
	tw.tween_property(loading_overlay, "modulate:a", 0.0, fade_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tw.finished
	if is_instance_valid(loading_overlay):
		loading_overlay.visible = false
		loading_overlay.modulate.a = 1.0
	_loading_finishing = false


func _process(delta: float) -> void:
	# Title corner telemetry: the clock and STANDBY blink repaint twice a second, nothing else on the title redraws
	if title_panel and title_panel.visible and _title_stamp:
		_title_tick_t -= delta
		if _title_tick_t <= 0.0:
			_title_tick_t = 0.5
			_title_stamp.queue_redraw()
	if loading_overlay == null or not loading_overlay.visible:
		return
	if not _loading_finishing:
		# Smooth responsive interpolation + subtle creep capped just ahead of current milestone so heavy frames never look frozen
		var cap_creep := minf(_loading_target_pct + 0.022, 0.985)
		if _loading_vis_pct < _loading_target_pct:
			var step_speed := maxf(0.42, (_loading_target_pct - _loading_vis_pct) * 6.5)
			_loading_vis_pct = move_toward(_loading_vis_pct, _loading_target_pct, delta * step_speed)
		elif _loading_vis_pct < cap_creep:
			_loading_vis_pct = move_toward(_loading_vis_pct, cap_creep, delta * 0.014)
		_loading_tip_t += delta
		if _loading_tip_t >= 4.2:
			_loading_tip_t = 0.0
			_loading_tip_idx = (_loading_tip_idx + 1) % TIPS.size()
			if _loading_tip:
				_loading_tip.text = "TIP   " + str(TIPS[_loading_tip_idx])
	if _loading_canvas:
		_loading_canvas.queue_redraw()


func _draw_loading_screen(ci: Control) -> void:
	var sz: Vector2 = ci.size
	var w: float = sz.x
	var h: float = sz.y
	if w < 100.0 or h < 100.0:
		return
	var now_s := float(Time.get_ticks_msec() - _loading_start_ms) * 0.001
	var ink := Color(0.910, 0.894, 0.855, 1.0)     # #E8E4DA
	var dim := Color(0.541, 0.557, 0.580, 1.0)     # #8A8E94
	var amber := Color(1.0, 0.710, 0.278, 1.0)     # #FFB547
	var red := Color(1.0, 0.204, 0.204, 1.0)       # #FF3434
	var good := Color(0.56, 0.90, 0.62, 1.0)

	# Silky multi-step radial sensor lift (zero hard circle seam; matches web_shell.html .lift)
	var center := Vector2(w * 0.5, h * 0.5)
	var max_r := maxf(w, h) * 0.56
	for ri in range(8):
		var frac_r := 1.0 - float(ri) / 8.0
		ci.draw_circle(center, max_r * frac_r, Color(0.11, 0.14, 0.18, 0.022))
	# Faint rolling CMOS scan band
	var band_y := fmod(now_s * (h * 0.16), h + 180.0) - 90.0
	ci.draw_rect(Rect2(0.0, band_y, w, 84.0), Color(0.91, 0.89, 0.85, 0.018), true)
	# Subtle edge darkening strips
	ci.draw_rect(Rect2(0.0, 0.0, w, 26.0), Color(0.0, 0.0, 0.0, 0.30), true)
	ci.draw_rect(Rect2(0.0, h - 26.0, w, 26.0), Color(0.0, 0.0, 0.0, 0.30), true)

	# ---- 4 Viewfinder Corner Brackets (matching e2e_loader.png 1:1) ----
	var edge := clampf(w * 0.042, 20.0, 54.0)
	var arm := clampf(w * 0.052, 34.0, 68.0)
	var bw := 3.0
	# Top-left
	ci.draw_rect(Rect2(edge, edge, arm, bw), ink, true)
	ci.draw_rect(Rect2(edge, edge, bw, arm), ink, true)
	ci.draw_rect(Rect2(edge + 11.0, edge + 11.0, 14.0, 2.0), amber, true)
	# Top-right
	ci.draw_rect(Rect2(w - edge - arm, edge, arm, bw), ink, true)
	ci.draw_rect(Rect2(w - edge - bw, edge, bw, arm), ink, true)
	ci.draw_rect(Rect2(w - edge - 25.0, edge + 11.0, 14.0, 2.0), amber, true)
	# Bottom-left
	ci.draw_rect(Rect2(edge, h - edge - bw, arm, bw), ink, true)
	ci.draw_rect(Rect2(edge, h - edge - arm, bw, arm), ink, true)
	ci.draw_rect(Rect2(edge + 11.0, h - edge - 13.0, 14.0, 2.0), amber, true)
	# Bottom-right
	ci.draw_rect(Rect2(w - edge - arm, h - edge - bw, arm, bw), ink, true)
	ci.draw_rect(Rect2(w - edge - bw, h - edge - arm, bw, arm), ink, true)
	ci.draw_rect(Rect2(w - edge - 25.0, h - edge - 13.0, 14.0, 2.0), amber, true)

	# ---- Corner HUD Stamps ----
	var hud_pad := 28.0
	var rec_on := fmod(now_s, 1.1) < 0.58
	var rec_x := edge + hud_pad
	var rec_y := edge + hud_pad + 14.0
	if rec_on:
		ci.draw_circle(Vector2(rec_x + 6.0, rec_y - 5.0), 9.0, Color(red, 0.24))
		ci.draw_circle(Vector2(rec_x + 6.0, rec_y - 5.0), 5.2, red)
	else:
		ci.draw_circle(Vector2(rec_x + 6.0, rec_y - 5.0), 5.2, Color(red, 0.16))
	_txt(ci, _font_b, Vector2(rec_x + 20.0, rec_y), "REC", 17, ink)
	var mins := int(now_s / 60.0)
	var secs := int(now_s) % 60
	var frames := int(fmod(now_s, 1.0) * 30.0)
	_txt(ci, _font, Vector2(rec_x, rec_y + 20.0), "T+00:%02d:%02d:%02d" % [mins, secs, frames], 12, dim)

	var tr_x := w - edge - hud_pad
	var tr_title := "UNIT-04 · CAM 1  //  FIRMWARE 4.7.2"
	var tr_sub := "SELF-TEST  ·  WEBGL2 OPTICS" if OS.has_feature("web") else "SELF-TEST  ·  FORWARD+ OPTICS"
	_txt(ci, _font_wide, Vector2(tr_x - _tw(_font_wide, tr_title, 15), rec_y), tr_title, 15, ink)
	_txt(ci, _font, Vector2(tr_x - _tw(_font, tr_sub, 12), rec_y + 20.0), tr_sub, 12, dim)

	var bot_y := h - edge - hud_pad
	_txt(ci, _font, Vector2(rec_x, bot_y), "ISO 6400    F/2.0    1/30", 12, dim)
	var sig_txt := "FEED READY" if _loading_finishing else "SYNCING SECTOR"
	var sig_col := good if _loading_finishing else dim
	var batt_w := 28.0
	var batt_x := tr_x - batt_w
	var batt_y := bot_y - 10.0
	ci.draw_rect(Rect2(batt_x, batt_y, batt_w, 12.0), dim, false, 1.6)
	ci.draw_rect(Rect2(batt_x + batt_w + 1.0, batt_y + 3.0, 3.0, 6.0), dim, true)
	var fill_w := clampf(0.20 + _loading_vis_pct * 0.72, 0.20, 0.92) * (batt_w - 4.0)
	ci.draw_rect(Rect2(batt_x + 2.0, batt_y + 2.0, fill_w, 8.0), good if _loading_finishing else amber, true)
	_txt(ci, _font, Vector2(batt_x - _tw(_font, sig_txt, 12) - 12.0, bot_y), sig_txt, 12, sig_col)

	# ---- Center Hero Title + Progress Cluster ----
	var cx := w * 0.5
	var cy := h * 0.47
	var title_sz := clampi(int(round(w * 0.048)), 34, 68)
	var part_a := "DEADCAM "
	var part_c := ":"
	var part_b := " BLACKOUT"
	var wa := _tw(_font_b, part_a, title_sz)
	var wc := _tw(_font_b, part_c, title_sz)
	var wb := _tw(_font_b, part_b, title_sz)
	var tot_w := wa + wc + wb
	var tx := cx - tot_w * 0.5
	var ty := cy - 58.0
	_txt(ci, _font_b, Vector2(tx, ty), part_a, title_sz, ink)
	_txt(ci, _font_b, Vector2(tx + wa, ty), part_c, title_sz, amber)
	_txt(ci, _font_b, Vector2(tx + wa + wc, ty), part_b, title_sz, ink)

	# Glowing amber divider rule
	var div_w := clampf(tot_w * 0.42, 160.0, 320.0)
	var div_y := ty + 20.0
	ci.draw_rect(Rect2(cx - div_w * 0.5, div_y - 1.0, div_w, 4.0), Color(amber, 0.16), true)
	ci.draw_rect(Rect2(cx - div_w * 0.5, div_y, div_w, 2.0), amber, true)

	# Subtitle
	var sub_txt := "FIRMWARE SELF-TEST   //   PREPARING LIVE FEED"
	_txt(ci, _font, Vector2(cx - _tw(_font, sub_txt, 13) * 0.5, div_y + 28.0), sub_txt, 13, dim)

	# ---- Progress Bar Block ----
	var bar_w := clampf(w - edge * 2.0 - 160.0, 320.0, 680.0)
	var bar_x := cx - bar_w * 0.5
	var bar_y := div_y + 74.0
	var bar_h := 6.0
	var pct_int := clampi(int(round(_loading_vis_pct * 100.0)), 0, 100)
	var stage_num := mini(_loading_stage + 1, LOADING_STAGES.size())
	var cursor := "_" if (not _loading_finishing and fmod(now_s, 0.72) < 0.38) else " "
	var status_left := ("STAGE %d/%d   ·   %s%s" % [stage_num, LOADING_STAGES.size(), _loading_msg, cursor]) if not _loading_finishing else _loading_msg
	var pct_str := "%d%%" % pct_int
	_txt(ci, _font_b, Vector2(bar_x, bar_y - 12.0), status_left, 13, ink)
	var pct_w := _tw(_font_b, pct_str, 18)
	_txt(ci, _font_b, Vector2(bar_x + bar_w - pct_w, bar_y - 11.0), pct_str, 18, good if pct_int >= 100 else amber)

	# Track rail + border
	ci.draw_rect(Rect2(bar_x, bar_y, bar_w, bar_h), Color(0.11, 0.13, 0.15, 0.96), true)
	ci.draw_rect(Rect2(bar_x, bar_y, bar_w, bar_h), Color(0.91, 0.89, 0.85, 0.12), false, 1.0)
	# Animated subtle scanner highlight across the unfilled rail (proves engine is actively working!)
	if not _loading_finishing:
		var scan_u := fmod(now_s * 0.55, 1.3) - 0.15
		var scan_x := bar_x + clampf(scan_u, 0.0, 1.0) * bar_w
		var scan_w := minf(90.0, bar_x + bar_w - scan_x)
		if scan_w > 4.0:
			ci.draw_rect(Rect2(scan_x, bar_y, scan_w, bar_h), Color(1.0, 0.84, 0.52, 0.16), true)
	# Active progress fill + soft glow + hot leading edge
	var fw := bar_w * clampf(_loading_vis_pct, 0.0, 1.0)
	if fw > 1.0:
		var fill_col := good if pct_int >= 100 else amber
		ci.draw_rect(Rect2(bar_x, bar_y - 2.0, fw, bar_h + 4.0), Color(fill_col, 0.22), true)
		ci.draw_rect(Rect2(bar_x, bar_y, fw, bar_h), fill_col, true)
		ci.draw_rect(Rect2(bar_x + maxf(0.0, fw - 10.0), bar_y, minf(10.0, fw), bar_h), Color(1.0, 0.96, 0.85, 0.85), true)

	# ---- Firmware self-test checklist: two columns of "NAME ........ STATUS" rows driven by the boot stage ----
	var col_gap := 36.0
	var col_w := (bar_w - col_gap) * 0.5
	var row_h := 19.0
	var rows_y := bar_y + 34.0
	var dots := ".".repeat(1 + int(fmod(now_s * 3.0, 3.0)))
	for ti in range(SELF_TESTS.size()):
		var spec: Array = SELF_TESTS[ti]
		var need := int(spec[1])
		var col_i := ti % 2
		var rx0 := bar_x + float(col_i) * (col_w + col_gap)
		var ry := rows_y + float(ti >> 1) * row_h
		var done := _loading_finishing or (need < 0 and now_s > 0.25) or (need >= 0 and _loading_stage > need)
		var active := not done and (need < 0 or _loading_stage == need)
		var st := "OK" if done else (dots if active else "--")
		var name_c := Color(ink, 0.92) if (done or active) else Color(dim, 0.62)
		var st_c := good if done else (amber if active else Color(dim, 0.55))
		var nm := str(spec[0])
		var nw := _tw(_font_wide, nm, 11)
		_txt(ci, _font_wide, Vector2(rx0, ry), nm, 11, name_c)
		var sw := _tw(_font_wide, "OK", 11) + 12.0
		var lead_x0 := rx0 + nw + 8.0
		var lead_x1 := rx0 + col_w - sw - 6.0
		if lead_x1 > lead_x0 + 6.0:
			ci.draw_dashed_line(Vector2(lead_x0, ry - 3.0), Vector2(lead_x1, ry - 3.0), Color(dim, 0.38), 1.0, 2.0)
		_txt(ci, _font_wide, Vector2(rx0 + col_w - sw, ry), st, 11, st_c, HORIZONTAL_ALIGNMENT_RIGHT, sw)

	# Sub-detail & elapsed time row
	var det_y := rows_y + row_h * 3.0 + 12.0
	if _loading_detail != "":
		_txt(ci, _font, Vector2(bar_x, det_y), _loading_detail, 12, dim)
	var elap_txt := "ELAPSED  %.1fs" % now_s
	_txt(ci, _font, Vector2(bar_x + bar_w - _tw(_font, elap_txt, 12), det_y), elap_txt, 12, dim)

	# Rotating field tip at bottom center
	var tip_str := "FIELD TIP   ·   " + str(TIPS[_loading_tip_idx % TIPS.size()])
	var tip_w := _tw(_font, tip_str, 12)
	var tip_y := minf(h - edge - 44.0, det_y + 46.0)
	_txt(ci, _font, Vector2(cx - tip_w * 0.5, tip_y), tip_str, 12, Color(dim, 0.88))


# ---------------------------------------------------------------------------------------------------------------------
# Pause / settings
# ---------------------------------------------------------------------------------------------------------------------

func _build_settings_overlay() -> void:
	settings_panel = ColorRect.new()
	settings_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	(settings_panel as ColorRect).color = Color(0.010, 0.012, 0.016, 0.80)
	settings_panel.visible = false

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -330
	card.offset_top = -332
	card.offset_right = 330
	card.offset_bottom = 332
	card.add_theme_stylebox_override("panel", _make_card_style(Color(0.86, 0.66, 0.28, 0.9)))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 9)

	var hdr := _card_header("PAUSED", "UNIT-04 · CAM 1  //  SYSTEM MENU", COL_AMBER)
	_settings_hdr = hdr.get_child(2) as Label
	vb.add_child(hdr)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	for tname in ["GAME", "GRAPHICS", "CONTROLS"]:
		var tb := Button.new()
		tb.text = tname
		tb.toggle_mode = true
		tb.custom_minimum_size = Vector2(130, 32)
		_style_button(tb, false, 13)
		_style_chip(tb)
		var cap_t: String = tname
		tb.pressed.connect(func(): _show_settings_tab(cap_t))
		tab_row.add_child(tb)
		_settings_tab_btns[tname] = tb
		if tname == "CONTROLS":
			_touch_hide.append(tb) # keyboard bindings page
	var tab_sp := Control.new()
	tab_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_row.add_child(tab_sp)
	_settings_fb_btn = Button.new()
	_settings_fb_btn.text = "REPORT FEEDBACK"
	_settings_fb_btn.custom_minimum_size = Vector2(176, 32)
	_style_button(_settings_fb_btn, true, 13)
	_settings_fb_btn.pressed.connect(func(): emit_signal("open_feedback_requested"))
	tab_row.add_child(_settings_fb_btn)
	_touch_hide.append(_settings_fb_btn)
	vb.add_child(tab_row)
	vb.add_child(_rule())

	var body := Control.new()
	body.custom_minimum_size = Vector2(620, 414)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_settings_body = body

	# GAME tab
	var game_tab := VBoxContainer.new()
	game_tab.set_anchors_preset(Control.PRESET_FULL_RECT)
	game_tab.add_theme_constant_override("separation", 5)
	for spec in [
		["real_bodycam", "BODYCAM MODE"],
		["sens", "MOUSE SENSITIVITY"], ["ads_sens", "AIM-DOWN-SIGHTS SENSITIVITY"], ["fov", "FIELD OF VIEW"],
		["volume", "MASTER VOLUME"], ["crosshair", "HIP-FIRE CROSSHAIR"], ["ads_reticle", "ADS AIMING DOT"],
		["hud_mode", "HUD STYLE"], ["invert_y", "INVERT VERTICAL LOOK"], ["bodycam", "BODYCAM LENS DISTORTION"], ["grain", "SENSOR GRAIN"],
	]:
		game_tab.add_child(_option_row(str(spec[0]), str(spec[1])))
	body.add_child(game_tab)
	_settings_tabs["GAME"] = game_tab

	# GRAPHICS tab
	var gfx_tab := VBoxContainer.new()
	gfx_tab.set_anchors_preset(Control.PRESET_FULL_RECT)
	gfx_tab.add_theme_constant_override("separation", 2) # 11 option rows + 2 status lines must clear the footer rule
	_settings_renderer_lbl = _label("", 12, COL_GREEN)
	gfx_tab.add_child(_settings_renderer_lbl)
	_settings_res_lbl = _label("", 11, COL_DIM)
	gfx_tab.add_child(_settings_res_lbl)
	for k in ["preset", "auto_perf", "upscaler", "res_scale", "vsync", "ssr", "ssao", "vol_fog", "voxel_gi", "pom", "telemetry"]:
		var b := Button.new()
		b.custom_minimum_size = Vector2(620, 28)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_style_button(b, false, 12)
		var captured_k: String = k
		b.pressed.connect(func(): emit_signal("graphics_action", captured_k))
		gfx_tab.add_child(b)
		_settings_btns[k] = b
		if k == "telemetry":
			_touch_hide.append(b) # F3 desktop telemetry overlay
	body.add_child(gfx_tab)
	_settings_tabs["GRAPHICS"] = gfx_tab

	# CONTROLS tab
	var ctl_tab := VBoxContainer.new()
	ctl_tab.set_anchors_preset(Control.PRESET_FULL_RECT)
	ctl_tab.add_theme_constant_override("separation", 7)
	ctl_tab.add_child(_controls_grid())
	ctl_tab.add_child(_rule())
	for spec in [
		["MELEE", "LMB combo (hold: heavy)  ·  RMB block / perfect parry  ·  V kick / dropkick / stomp  ·  R throw"],
		["PARRY", "Raise the guard as the blow lands, then LMB to COUNTER. Parries, counters and stomps refill stamina."],
		["LEAN", "Tap Z / X to latch a lean, tap again to stand. Hold to peek and release to return."],
		["GRABBED", "Mash V or LMB to break free."],
		["SYSTEM", "F3 telemetry  ·  F8 quality preset  ·  F9 day / night"],
	]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var k := _label(str(spec[0]), 11, COL_AMBER)
		k.add_theme_font_override("font", _font_wide)
		k.custom_minimum_size = Vector2(70, 0)
		row.add_child(k)
		var cl := _label(str(spec[1]), 12, Color(COL_TEXT, 0.9))
		cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(cl)
		ctl_tab.add_child(row)
	body.add_child(ctl_tab)
	_settings_tabs["CONTROLS"] = ctl_tab
	vb.add_child(body)
	vb.add_child(_rule())

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	btn_row.add_theme_constant_override("separation", 8)
	var close_btn := Button.new()
	close_btn.text = "RESUME  [ESC]"
	close_btn.custom_minimum_size = Vector2(160, 40)
	_style_button(close_btn, true)
	close_btn.pressed.connect(func(): emit_signal("settings_closed"))
	btn_row.add_child(close_btn)
	_touch_btns.append(close_btn)
	_touch_relabel.append([close_btn, "RESUME  [ESC]", "RESUME"])
	_settings_inv_btn = Button.new()
	_settings_inv_btn.text = "LOADOUT  [I]"
	_settings_inv_btn.custom_minimum_size = Vector2(140, 40)
	_style_button(_settings_inv_btn)
	_settings_inv_btn.pressed.connect(func(): emit_signal("open_inventory_requested"))
	btn_row.add_child(_settings_inv_btn)
	_touch_btns.append(_settings_inv_btn)
	_touch_relabel.append([_settings_inv_btn, "LOADOUT  [I]", "LOADOUT"])
	_settings_rst_btn = Button.new()
	_settings_rst_btn.text = "RESTART RUN"
	_settings_rst_btn.custom_minimum_size = Vector2(140, 40)
	_style_button(_settings_rst_btn)
	_settings_rst_btn.pressed.connect(func(): emit_signal("restart_requested"))
	btn_row.add_child(_settings_rst_btn)
	_touch_btns.append(_settings_rst_btn)
	_settings_title_btn = Button.new()
	_settings_title_btn.text = "MAIN MENU"
	_settings_title_btn.custom_minimum_size = Vector2(130, 40)
	_style_button(_settings_title_btn)
	_settings_title_btn.pressed.connect(func(): emit_signal("quit_to_title_requested"))
	btn_row.add_child(_settings_title_btn)
	_touch_btns.append(_settings_title_btn)
	vb.add_child(btn_row)

	card.add_child(vb)
	settings_panel.add_child(card)
	add_child(settings_panel)
	_show_settings_tab("GAME")
	_build_inventory_overlay()
	_build_dev_overlay()
	_build_feedback_overlay()
	_build_feedback_rec_badge()


func _option_row(key: String, title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var l := _label(title, 13, COL_TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	if key == "sens":
		_touch_relabel.append([l, title, "LOOK SENSITIVITY"])
	var dn := Button.new()
	dn.text = "‹"
	dn.custom_minimum_size = Vector2(38, 28)
	_style_button(dn, false, 16)
	_compact_button(dn)
	dn.pressed.connect(func(): emit_signal("option_action", key, -1))
	row.add_child(dn)
	var val := _label("", 13, COL_AMBER, true)
	val.custom_minimum_size = Vector2(120, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(val)
	_option_value_lbls[key] = val
	var up := Button.new()
	up.text = "›"
	up.custom_minimum_size = Vector2(38, 28)
	_style_button(up, false, 16)
	_compact_button(up)
	up.pressed.connect(func(): emit_signal("option_action", key, 1))
	row.add_child(up)
	_touch_rows.append([row, key])
	return row


## Option-row arrows use 2 px vertical content margins (instead of 9) so all GAME rows, BODYCAM MODE included,
## stack above the RESUME / LOADOUT bar inside the 1280x720 canvas
func _compact_button(b: Button) -> void:
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := b.get_theme_stylebox(st)
		if sb is StyleBoxFlat:
			var c := (sb as StyleBoxFlat).duplicate() as StyleBoxFlat
			c.content_margin_top = 2.0
			c.content_margin_bottom = 2.0
			b.add_theme_stylebox_override(st, c)


func _show_settings_tab(tname: String) -> void:
	ensure_secondary_panels()
	for k in _settings_tabs.keys():
		(_settings_tabs[k] as Control).visible = (str(k) == tname)
	for k in _settings_tab_btns.keys():
		(_settings_tab_btns[k] as Button).button_pressed = (str(k) == tname)


## BODYCAM MODE switch from GameManager: `on` = Real Bodycam look active, `raw_pref` = HUD STYLE is RAW FOOTAGE
func set_real_bodycam_mode(on: bool, raw_pref: bool = true) -> void:
	real_bodycam_hud = on
	raw_footage_hud = on and raw_pref
	_sig = -1
	if _panels:
		_panels.queue_redraw()
	if _reticle:
		_reticle.queue_redraw()


func update_option_labels(vals: Dictionary) -> void:
	for k in vals.keys():
		if _option_value_lbls.has(k):
			(_option_value_lbls[k] as Label).text = str(vals[k])


func set_settings_context(in_match: bool) -> void:
	if _settings_hdr:
		_settings_hdr.text = "PAUSED" if in_match else "SETTINGS"
	if _settings_inv_btn:
		_settings_inv_btn.visible = in_match
	if _settings_rst_btn:
		_settings_rst_btn.visible = in_match
	if _settings_title_btn:
		_settings_title_btn.visible = in_match


func update_settings_labels(state: Dictionary) -> void:
	if _settings_renderer_lbl:
		_settings_renderer_lbl.text = str(state.get("renderer", "FORWARD+"))
	if _settings_res_lbl:
		_settings_res_lbl.text = str(state.get("res_info", ""))
	var on_off := func(v) -> String: return "ON" if v else "OFF"
	var rows := {
		"preset": "QUALITY PRESET  [F8]", "auto_perf": "AUTO PERFORMANCE GOVERNOR",
		"upscaler": "UPSCALER / ANTI-ALIASING", "res_scale": "3D RESOLUTION SCALE",
		"vsync": "V-SYNC", "ssr": "SCREEN-SPACE REFLECTIONS", "ssao": "AMBIENT OCCLUSION", "vol_fog": "VOLUMETRIC FOG",
		"voxel_gi": "VOXEL GI INDIRECT BOUNCE", "pom": "PARALLAX BRICK & GROUND", "telemetry": "PERFORMANCE TELEMETRY  [F3]",
	}
	if TouchControls.settings_row_enabled():
		rows["vsync"] = "TOUCH CONTROLS" # the web-only V-SYNC row (browser locked) doubles as the touch switch
	for k in rows.keys():
		if not _settings_btns.has(k):
			continue
		var v = state.get(k, "")
		var vs: String = on_off.call(v) if v is bool else str(v)
		var title := str(rows[k]) if not TouchControls.active else _strip_key_tokens(str(rows[k])) # no [F8] / [F3] on touch
		(_settings_btns[k] as Button).text = "%s     %s" % [title, vs]


# ---------------------------------------------------------------------------------------------------------------------
# Loadout
# ---------------------------------------------------------------------------------------------------------------------

func _build_inventory_overlay() -> void:
	inventory_panel = ColorRect.new()
	inventory_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	(inventory_panel as ColorRect).color = Color(0.010, 0.012, 0.016, 0.80)
	inventory_panel.visible = false

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -450
	card.offset_top = -316
	card.offset_right = 450
	card.offset_bottom = 316
	card.add_theme_stylebox_override("panel", _make_card_style(Color(0.46, 0.72, 0.56, 0.9)))

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var hdr := _card_header("LOADOUT & INTEL", "UNIT-04 · CAM 1  //  FIELD INVENTORY  ·  RUN PAUSED", Color(0.46, 0.80, 0.60))
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hdr)
	for tname in ["LOADOUT", "INTEL"]:
		var tb := Button.new()
		tb.text = "LOADOUT" if tname == "LOADOUT" else "CLASSIFIED INTEL  0 / 6"
		tb.toggle_mode = true
		tb.custom_minimum_size = Vector2(130 if tname == "LOADOUT" else 210, 32)
		tb.size_flags_vertical = Control.SIZE_SHRINK_END
		_style_button(tb, false, 12)
		_style_chip(tb)
		var cap_t: String = tname
		tb.pressed.connect(func(): _show_inventory_tab(cap_t))
		head.add_child(tb)
		_inv_tab_btns[tname] = tb
	outer.add_child(head)
	outer.add_child(_rule())

	var body := Control.new()
	body.custom_minimum_size = Vector2(860, 456)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var inv_scroll := ScrollContainer.new()
	inv_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	inv_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_inv_body = VBoxContainer.new()
	_inv_body.add_theme_constant_override("separation", 6)
	_inv_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inv_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inv_scroll.add_child(_inv_body)
	body.add_child(inv_scroll)
	_inv_tabs["LOADOUT"] = inv_scroll
	var intel_scroll := ScrollContainer.new()
	intel_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	intel_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_intel_body = VBoxContainer.new()
	_intel_body.add_theme_constant_override("separation", 7)
	_intel_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	intel_scroll.add_child(_intel_body)
	body.add_child(intel_scroll)
	_inv_tabs["INTEL"] = intel_scroll
	outer.add_child(body)
	outer.add_child(_rule())

	var close_b := Button.new()
	close_b.text = "RESUME  [I / ESC]"
	close_b.custom_minimum_size = Vector2(200, 40)
	close_b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_style_button(close_b, true)
	close_b.pressed.connect(func(): emit_signal("inventory_closed"))
	outer.add_child(close_b)

	card.add_child(outer)
	inventory_panel.add_child(card)
	add_child(inventory_panel)
	_show_inventory_tab("LOADOUT")


func _show_inventory_tab(tname: String) -> void:
	for k in _inv_tabs.keys():
		(_inv_tabs[k] as Control).visible = (str(k) == tname)
	for k in _inv_tab_btns.keys():
		(_inv_tab_btns[k] as Button).button_pressed = (str(k) == tname)


## Kills with weapon index wi this run (GameManager.weapon_kills; the HUD is its child). -1 when unavailable.
func _weapon_kills(wi: int) -> int:
	var gm := get_parent()
	if gm == null or not ("weapon_kills" in gm):
		return -1
	var d = gm.get("weapon_kills")
	return int((d as Dictionary).get(wi, 0)) if d is Dictionary else -1


func _mastery_line(wi: int) -> String:
	var k := _weapon_kills(wi)
	if k < 0:
		return ""
	var tier := 2 if k >= MASTERY_T2 else (1 if k >= MASTERY_T1 else 0)
	if tier == 2:
		return "MASTERY  ELITE II  ·  %d KILLS  ·  +10%% RELOAD  ·  +12%% HEADSHOT DMG" % k
	if tier == 1:
		return "MASTERY  VET I  ·  %d / %d TO ELITE II  ·  +10%% RELOAD" % [k, MASTERY_T2]
	return "MASTERY  %d / %d KILLS TO VET I" % [k, MASTERY_T1]


func _refresh_intel_archive() -> void:
	if _intel_body == null:
		return
	for ch in _intel_body.get_children():
		_intel_body.remove_child(ch)
		ch.queue_free()
	var total := WorldBuilder.INTEL_DOSSIERS.size()
	var found := 0
	var by_id := {}
	for e in _intel_logs:
		if e is Dictionary:
			by_id[int((e as Dictionary).get("id", -1))] = e
	found = by_id.size()
	if _inv_tab_btns.has("INTEL"):
		(_inv_tab_btns["INTEL"] as Button).text = "CLASSIFIED INTEL  %d / %d" % [found, total]
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	var tl := _label("CLASSIFIED INTEL ARCHIVE", 13, COL_AMBER, true)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(tl)
	top.add_child(_label("%d / %d RECOVERED  ·  +300 PTS EACH  ·  +1500 FOR THE FULL ARCHIVE" % [found, total], 11, COL_DIM))
	_intel_body.add_child(top)
	var prog := ProgressBar.new()
	prog.show_percentage = false
	prog.custom_minimum_size = Vector2(0, 3)
	prog.max_value = float(maxi(total, 1))
	prog.value = float(found)
	prog.add_theme_stylebox_override("background", _box(Color(1, 1, 1, 0.06), Color(0, 0, 0, 0), 0, 0.0, 0))
	prog.add_theme_stylebox_override("fill", _box(Color(COL_AMBER, 0.9), Color(0, 0, 0, 0), 0, 0.0, 0))
	_intel_body.add_child(prog)
	for spec in WorldBuilder.INTEL_DOSSIERS:
		var id := int(spec[0])
		var got: bool = by_id.has(id)
		var cardp := PanelContainer.new()
		var sb := _box(Color(0.04, 0.045, 0.05, 0.88) if got else Color(0.03, 0.033, 0.037, 0.70),
			Color(COL_AMBER, 0.45) if got else Color(1, 1, 1, 0.07), 1, 10.0, 2)
		sb.border_width_left = 3
		cardp.add_theme_stylebox_override("panel", sb)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 3)
		var row := HBoxContainer.new()
		var title := str(spec[1]) if got else ("LOG %02d  —  [REDACTED]" % id)
		var t_l := _label(title, 13, Color(0.97, 0.93, 0.82) if got else Color(COL_DIM, 0.8), true)
		t_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(t_l)
		var st := ("RECOVERED  ·  WAVE %02d" % int((by_id[id] as Dictionary).get("wave", 0))) if got else "LOCKED"
		var st_l := _label(st, 10, COL_GREEN if got else Color(COL_DIM, 0.6))
		st_l.add_theme_font_override("font", _font_wide)
		row.add_child(st_l)
		v.add_child(row)
		if got:
			var e: Dictionary = by_id[id]
			var sec := _label("SECTOR  ·  " + str(e.get("sector", spec[2])), 10, Color(COL_AMBER, 0.75))
			sec.add_theme_font_override("font", _font_wide)
			v.add_child(sec)
			var body_l := _label("\"" + str(e.get("body", "")) + "\"", 12, Color(COL_TEXT, 0.92))
			body_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(body_l)
		else:
			var enc := _label("[ENCRYPTED  —  SEARCH FACILITY]", 11, Color(0.95, 0.36, 0.30, 0.70))
			enc.add_theme_font_override("font", _font_wide)
			v.add_child(enc)
		cardp.add_child(v)
		_intel_body.add_child(cardp)


func _inv_small_btn(text: String, disabled := false) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = disabled
	b.custom_minimum_size = Vector2(0, 30)
	_style_button(b, false, 12)
	return b


func refresh_inventory(player: PlayerBodycam) -> void:
	if _inv_body == null or player == null:
		return
	for ch in _inv_body.get_children():
		ch.queue_free()

	_inv_body.add_child(_label("FIREARMS", 12, COL_GREEN, true))
	for i in range(PlayerBodycam.MAX_FIREARM_SLOTS):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 0)
		if i < player.firearm_slots.size():
			var wi := player.firearm_slots[i]
			var wname := str(PlayerBodycam.WEAPONS[wi]["name"])
			var tags: Array[String] = []
			if player.is_weapon_upgraded(wi): tags.append("MK-II")
			tags.append_array(player.get_attachment_tags(wi))
			if not tags.is_empty():
				wname += " [%s]" % "+".join(tags)
			var active := wi == player.current_weapon
			var nm := _label("[%d]  %s   %d / %d%s" % [i + 1, wname, player.ammo_in_mag[wi], player.ammo_reserve[wi], "    ◂ EQUIPPED" if active else ""], 14, Color(1.0, 0.95, 0.72) if active else COL_TEXT, active)
			col.add_child(nm)
			col.add_child(_label("      " + PlayerBodycam.describe_weapon(wi), 11, COL_DIM))
			var up_line := _upgrade_path_line(player, wi)
			if up_line != "":
				col.add_child(_label("      " + up_line, 11, COL_AMBER))
			var ms_line := _mastery_line(wi)
			if ms_line != "":
				col.add_child(_label("      " + ms_line, 11, Color(0.62, 0.86, 0.96, 0.9)))
			row.add_child(col)
			var ci := i
			var b_up := _inv_small_btn("▲", i == 0)
			b_up.pressed.connect(func(): emit_signal("inventory_action", "swap", [ci, ci - 1]))
			row.add_child(b_up)
			var b_dn := _inv_small_btn("▼", i >= player.firearm_slots.size() - 1)
			b_dn.pressed.connect(func(): emit_signal("inventory_action", "swap", [ci, ci + 1]))
			row.add_child(b_dn)
			var b_eq := _inv_small_btn("EQUIP")
			b_eq.pressed.connect(func(): emit_signal("inventory_action", "equip_slot", ci))
			row.add_child(b_eq)
			var b_dr := _inv_small_btn("DROP", player.firearm_slots.size() <= 1)
			b_dr.pressed.connect(func(): emit_signal("inventory_action", "drop_slot", ci))
			row.add_child(b_dr)
		else:
			col.add_child(_label("[%d]  — empty —   buy from a wall mount or an evidence chest" % (i + 1), 13, Color(0.46, 0.50, 0.52)))
			row.add_child(col)
		_inv_body.add_child(row)

	var sp_row := HBoxContainer.new()
	sp_row.add_theme_constant_override("separation", 6)
	if player.special_slot >= 0:
		var sw := player.special_slot
		var sp_tags: Array[String] = []
		if player.is_weapon_upgraded(sw): sp_tags.append("MK-II")
		sp_tags.append_array(player.get_attachment_tags(sw))
		var mk2 := (" [%s]" % "+".join(sp_tags)) if not sp_tags.is_empty() else ""
		var active_s := "    ◂ EQUIPPED" if player.current_weapon == sw else ""
		var sp_col := VBoxContainer.new()
		sp_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sp_col.add_theme_constant_override("separation", 0)
		var sp_lbl := _label("[4]  %s%s   %d / %d%s" % [PlayerBodycam.WEAPONS[sw]["name"], mk2, player.ammo_in_mag[sw], player.ammo_reserve[sw], active_s], 14, Color(1.0, 0.78, 0.36))
		sp_col.add_child(sp_lbl)
		var sp_up := _upgrade_path_line(player, sw)
		if sp_up != "":
			sp_col.add_child(_label("      " + sp_up, 11, COL_AMBER))
		var sp_ms := _mastery_line(sw)
		if sp_ms != "":
			sp_col.add_child(_label("      " + sp_ms, 11, Color(0.62, 0.86, 0.96, 0.9)))
		sp_row.add_child(sp_col)
		var b_sp := _inv_small_btn("EQUIP")
		b_sp.pressed.connect(func(): emit_signal("inventory_action", "equip_special", 0))
		sp_row.add_child(b_sp)
	else:
		sp_row.add_child(_label("[4]  — no special weapon —   evidence chests can roll one", 13, Color(0.46, 0.50, 0.52)))
	_inv_body.add_child(sp_row)
	_inv_body.add_child(_rule())

	_inv_body.add_child(_label("MELEE    [5] equip  ·  LMB: Combo (Hold: Heavy) · RMB: Block / Perfect Parry · V: Kick / Dropkick / Stomp · R: Throw", 12, COL_GREEN, true))
	var m_row := HFlowContainer.new()
	m_row.add_theme_constant_override("h_separation", 6)
	m_row.add_theme_constant_override("v_separation", 6)
	for mid: String in player.owned_melee:
		var m_nm := str(PlayerBodycam.MELEE_CATALOG[mid]["name"])
		var m_btn := _inv_small_btn(("★ " + m_nm) if player.equipped_melee_id == mid else m_nm)
		var cap_mid := mid
		m_btn.pressed.connect(func(): emit_signal("inventory_action", "select_melee", cap_mid))
		m_row.add_child(m_btn)
	var un_btn := _inv_small_btn("★ UNARMED (GUN BASH)" if player.equipped_melee_id == "" else "UNARMED (GUN BASH)")
	un_btn.pressed.connect(func(): emit_signal("inventory_action", "select_melee", ""))
	m_row.add_child(un_btn)
	_inv_body.add_child(m_row)
	if player.equipped_melee_id != "" and PlayerBodycam.MELEE_CATALOG.has(player.equipped_melee_id):
		var md: Dictionary = PlayerBodycam.MELEE_CATALOG[player.equipped_melee_id]
		_inv_body.add_child(_label("      DMG %d  ·  REACH %.1fm  ·  %s" % [int(md["damage"]), float(md["reach"]), str(md.get("trait", ""))], 11, COL_DIM))
	_inv_body.add_child(_rule())

	_inv_body.add_child(_label("THROWABLES    [G] throw  ·  [Q] cycle", 12, COL_GREEN, true))
	var g_row := HBoxContainer.new()
	g_row.add_theme_constant_override("separation", 8)
	for gt: String in PlayerBodycam.GRENADE_ORDER:
		var cnt: int = int(player.grenade_counts.get(gt, 0))
		var lbl := "%s  ×%d" % [PlayerBodycam.GRENADE_LABELS[gt], cnt]
		var gb := _inv_small_btn(("★ " + lbl) if player.equipped_grenade == gt else lbl)
		gb.custom_minimum_size = Vector2(150, 32)
		var cap_gt := gt
		gb.pressed.connect(func(): emit_signal("inventory_action", "select_grenade", cap_gt))
		g_row.add_child(gb)
	_inv_body.add_child(g_row)
	_refresh_intel_archive()


# ---------------------------------------------------------------------------------------------------------------------
# Dev menu
# ---------------------------------------------------------------------------------------------------------------------

func _build_dev_overlay() -> void:
	dev_panel = ColorRect.new()
	dev_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	(dev_panel as ColorRect).color = Color(0.015, 0.012, 0.022, 0.80)
	dev_panel.visible = false

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -450
	card.offset_top = -340
	card.offset_right = 450
	card.offset_bottom = 340
	card.add_theme_stylebox_override("panel", _make_card_style(Color(0.86, 0.56, 0.22, 0.94)))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	vb.add_child(_label("DEV SPAWN MENU  [`]", 18, Color(1.0, 0.76, 0.34), true))
	vb.add_child(_label("GIVE WEAPON", 11, COL_DIM, true))

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	for wi in range(PlayerBodycam.WEAPONS.size()):
		if wi == 3:
			continue
		var wb := Button.new()
		wb.text = str(PlayerBodycam.WEAPONS[wi]["name"])
		wb.custom_minimum_size = Vector2(208, 26)
		_style_button(wb, false, 11)
		var cap_wi := wi
		wb.pressed.connect(func(): emit_signal("dev_action", "give_weapon", cap_wi))
		grid.add_child(wb)
	vb.add_child(grid)

	vb.add_child(_label("GIVE MELEE", 11, COL_DIM, true))
	var mrow := GridContainer.new()
	mrow.columns = 3
	mrow.add_theme_constant_override("h_separation", 6)
	mrow.add_theme_constant_override("v_separation", 6)
	for mid in ["knife", "fire_axe", "machete", "bat", "bat_spiked", "crowbar"]:
		var mb := Button.new()
		mb.text = str(PlayerBodycam.MELEE_CATALOG[mid]["name"])
		mb.custom_minimum_size = Vector2(278, 26)
		_style_button(mb, false, 11)
		var cap_m: String = mid
		mb.pressed.connect(func(): emit_signal("dev_action", "give_melee", cap_m))
		mrow.add_child(mb)
	vb.add_child(mrow)

	vb.add_child(_label("DEBUG", 11, COL_DIM, true))
	var cgrid := GridContainer.new()
	cgrid.columns = 4
	cgrid.add_theme_constant_override("h_separation", 5)
	cgrid.add_theme_constant_override("v_separation", 5)
	var dbg_specs := [
		["+5000 POINTS", "add_points"],
		["MAX AMMO + GRENADES", "refill_all"],
		["GOD MODE: OFF", "toggle_god"],
		["UPGRADE HELD MK-II", "upgrade_cur"],
		["INSTALL OPTIC (RDS)", "attach_optic"],
		["INSTALL SUPPRESSOR", "attach_suppressor"],
		["KILL ALL ZOMBIES", "kill_all"],
		["SKIP TO NEXT WAVE", "next_wave"],
		["SPAWN RIOT BRUISER", "spawn_bruiser"],
		["SPAWN BLOATER", "spawn_exploder"],
		["SPAWN CRAWLER", "spawn_crawler"],
		["SPAWN ZOMBIE NEAR", "spawn_zombie"],
		["SPAWN SPITTER", "spawn_spitter"],
		["SPAWN SCREAMER", "spawn_screamer"],
		["SPAWN RUNNER", "spawn_runner"],
		["SPAWN BUTCHER", "spawn_butcher"],
		["SPAWN SIEGE BRUTE", "spawn_siege_brute"],
		["SPAWN SHIELD TROOPER", "spawn_shield"],
		["SPAWN HELLHOUND", "spawn_hellhound"],
		["SPAWN THE RAVAGER", "spawn_ravager"],
		["SPAWN WARDEN BOSS", "spawn_warden"],
		["TOGGLE DAYLIGHT [F9]", "toggle_daylight"],
		["POWER ON + OPEN GATES", "unlock_world"],
	]
	for sp in dbg_specs:
		var db := Button.new()
		db.text = sp[0]
		db.custom_minimum_size = Vector2(208, 27)
		_style_button(db, false, 11)
		var cap_a: String = sp[1]
		db.pressed.connect(func(): emit_signal("dev_action", cap_a, null))
		if cap_a == "toggle_god":
			_dev_god_btn = db
		cgrid.add_child(db)
	vb.add_child(cgrid)

	var close_d := Button.new()
	close_d.text = "CLOSE  [` / ESC]"
	close_d.custom_minimum_size = Vector2(200, 36)
	close_d.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_style_button(close_d, true)
	close_d.pressed.connect(func(): emit_signal("dev_closed"))
	vb.add_child(close_d)

	card.add_child(vb)
	dev_panel.add_child(card)
	add_child(dev_panel)


func refresh_dev_menu(player: PlayerBodycam) -> void:
	if _dev_god_btn and player:
		_dev_god_btn.text = "GOD MODE: ON" if player.god_mode else "GOD MODE: OFF"


# ---------------------------------------------------------------------------------------------------------------------
# Debrief
# ---------------------------------------------------------------------------------------------------------------------

func _build_defeat_overlay() -> void:
	defeat_panel = ColorRect.new()
	defeat_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	(defeat_panel as ColorRect).color = Color(0.03, 0.006, 0.006, 0.84)
	defeat_panel.visible = false

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -340
	card.offset_top = -205
	card.offset_right = 340
	card.offset_bottom = 205
	card.add_theme_stylebox_override("panel", _make_card_style(COL_RED))
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)

	var d_cap := ColorRect.new()
	d_cap.color = COL_RED
	d_cap.custom_minimum_size = Vector2(44, 2)
	d_cap.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vb.add_child(d_cap)
	_defeat_unit = _label("UNIT-04 · CAM 1  //  FEED TERMINATED  //  EVIDENCE SEALED", 10, Color(0.95, 0.40, 0.32, 0.9))
	_defeat_unit.add_theme_font_override("font", _font_wide)
	vb.add_child(_defeat_unit)
	_defeat_title = _label("SIGNAL LOST", 50, Color(0.96, 0.28, 0.22))
	_defeat_title.add_theme_font_override("font", _font_title)
	vb.add_child(_defeat_title)
	_defeat_tag = _label("", 14, COL_AMBER, true)
	vb.add_child(_defeat_tag)
	defeat_info = _label("", 13, COL_DIM)
	vb.add_child(defeat_info)
	vb.add_child(_rule())
	_defeat_grid = GridContainer.new()
	_defeat_grid.columns = 4
	_defeat_grid.add_theme_constant_override("h_separation", 26)
	_defeat_grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(_defeat_grid)
	vb.add_child(_rule())

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var btn := Button.new()
	btn.text = "REDEPLOY"
	btn.custom_minimum_size = Vector2(220, 46)
	_style_button(btn, true, 16)
	btn.pressed.connect(func(): emit_signal("restart_requested"))
	row.add_child(btn)
	_touch_btns.append(btn)
	var tb := Button.new()
	tb.text = "MAIN MENU"
	tb.custom_minimum_size = Vector2(160, 46)
	_style_button(tb)
	tb.pressed.connect(func(): emit_signal("quit_to_title_requested"))
	row.add_child(tb)
	_touch_btns.append(tb)
	vb.add_child(row)

	card.add_child(vb)
	defeat_panel.add_child(card)
	add_child(defeat_panel)


## `title` and `rows` ([label, value] pairs) replace the Horde debrief when given; the line under the title then comes
## from stats["info"].
func show_defeat(stats: Dictionary, title: String = "", rows: Array = []) -> void:
	ensure_secondary_panels()
	for ch in _defeat_grid.get_children():
		ch.queue_free()
	var custom := title != "" or not rows.is_empty()
	_defeat_title.text = title if title != "" else "SIGNAL LOST"
	_defeat_unit.text = "%s  //  FEED TERMINATED  //  EVIDENCE SEALED" % (_unit_stamp if _unit_stamp != "" else "UNIT-04 · CAM 1")
	var shown: Array = rows if not rows.is_empty() else [
		["WAVE REACHED", "%02d" % int(stats.get("wave", 1))],
		["TIME SURVIVED", str(stats.get("time", "0:00"))],
		["KILLS", str(int(stats.get("kills", 0)))],
		["HEADSHOTS", "%d  (%d%%)" % [int(stats.get("headshots", 0)), int(stats.get("hs_pct", 0))]],
		["ACCURACY", "%d%%" % int(stats.get("accuracy", 0))],
		["POINTS EARNED", str(int(stats.get("earned", 0)))],
		["DAMAGE TAKEN", str(int(stats.get("damage_taken", 0)))],
		["KILLED BY", str(stats.get("killer", "THE INFECTED"))],
	]
	for r in shown:
		var k := _label(str(r[0]), 10, COL_DIM)
		k.add_theme_font_override("font", _font_wide)
		k.custom_minimum_size = Vector2(120, 0)
		_defeat_grid.add_child(k)
		var v := _label(str(r[1]), 17, COL_TEXT, true)
		v.custom_minimum_size = Vector2(130, 0)
		_defeat_grid.add_child(v)
	_defeat_tag.text = "NEW BEST RUN" if bool(stats.get("new_best", false)) else ""
	defeat_info.text = str(stats.get("info", "")) if custom else "SURVIVED WAVE %d  •  KILLS: %d  •  HEADSHOTS: %d" % [int(stats.get("wave", 1)), int(stats.get("kills", 0)), int(stats.get("headshots", 0))]
	defeat_panel.visible = true
	_set_gameplay_layers_visible(false)


func _build_victory_overlay() -> void:
	victory_panel = ColorRect.new()
	victory_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	(victory_panel as ColorRect).color = Color(0.008, 0.024, 0.018, 0.84)
	victory_panel.visible = false

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -350
	card.offset_top = -215
	card.offset_right = 350
	card.offset_bottom = 215
	card.add_theme_stylebox_override("panel", _make_card_style(COL_GREEN))
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)

	var v_cap := ColorRect.new()
	v_cap.color = COL_GREEN
	v_cap.custom_minimum_size = Vector2(44, 2)
	v_cap.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vb.add_child(v_cap)
	var v_tag := _label("UNIT-04 · CAM 1  //  EXFIL CONFIRMED  //  FEED ARCHIVED", 10, Color(0.56, 0.90, 0.62, 0.9))
	v_tag.add_theme_font_override("font", _font_wide)
	vb.add_child(v_tag)
	var v_title := _label("EXTRACTION COMPLETE", 40, COL_GREEN)
	v_title.add_theme_font_override("font", _font_title)
	vb.add_child(v_title)
	vb.add_child(_label("SURVIVED BLACKWOOD", 18, COL_TEXT, true))
	_victory_tag = _label("", 14, COL_AMBER, true)
	vb.add_child(_victory_tag)
	vb.add_child(_rule())
	_victory_grid = GridContainer.new()
	_victory_grid.columns = 4
	_victory_grid.add_theme_constant_override("h_separation", 26)
	_victory_grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(_victory_grid)
	vb.add_child(_rule())

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var cont := Button.new()
	cont.text = "[CONTINUE ENDLESS]"
	cont.custom_minimum_size = Vector2(250, 46)
	_style_button(cont, true, 16)
	cont.pressed.connect(func(): emit_signal("continue_endless_requested"))
	row.add_child(cont)
	_touch_btns.append(cont)
	var nr := Button.new()
	nr.text = "[NEW RUN]"
	nr.custom_minimum_size = Vector2(180, 46)
	_style_button(nr)
	nr.pressed.connect(func(): emit_signal("new_run_requested"))
	row.add_child(nr)
	_touch_btns.append(nr)
	vb.add_child(row)

	card.add_child(vb)
	victory_panel.add_child(card)
	add_child(victory_panel)


func show_victory(stats: Dictionary) -> void:
	ensure_secondary_panels()
	for ch in _victory_grid.get_children():
		ch.queue_free()
	var rows := [
		["WAVE REACHED", "%02d" % int(stats.get("wave", 1))],
		["TIME SURVIVED", str(stats.get("time", "0:00"))],
		["KILLS", str(int(stats.get("kills", 0)))],
		["HEADSHOTS", "%d  (%d%%)" % [int(stats.get("headshots", 0)), int(stats.get("hs_pct", 0))]],
		["ACCURACY", "%d%%" % int(stats.get("accuracy", 0))],
		["POINTS EARNED", str(int(stats.get("earned", 0)))],
		["DAMAGE TAKEN", str(int(stats.get("damage_taken", 0)))],
		["WARDEN", "ELIMINATED"],
	]
	for r in rows:
		var k := _label(str(r[0]), 10, COL_DIM)
		k.add_theme_font_override("font", _font_wide)
		k.custom_minimum_size = Vector2(120, 0)
		_victory_grid.add_child(k)
		var v := _label(str(r[1]), 17, COL_TEXT, true)
		v.custom_minimum_size = Vector2(130, 0)
		_victory_grid.add_child(v)
	_victory_tag.text = "NEW BEST RUN" if bool(stats.get("new_best", false)) else ""
	_boss_frac = -1.0
	_evac_t = -1.0
	victory_panel.visible = true
	_set_gameplay_layers_visible(false)


func play_boot_sequence() -> void:
	## Non-blocking 2.2s diegetic camera boot drawn over the live HUD; the player can already move.
	if _clean_capture:
		return
	_boot_t = 0.0
	if _banners:
		_banners.queue_redraw()


func play_power_surge(dur := 1.2) -> void:
	if _clean_capture:
		return
	_surge_t = 0.0
	_surge_dur = maxf(dur, 0.2)


# ---------------------------------------------------------------------------------------------------------------------
# Runtime API
# ---------------------------------------------------------------------------------------------------------------------

func set_world_texture(tex: Texture2D) -> void:
	if post_rect:
		post_rect.texture = tex


func set_capture_mode(clean: bool) -> void:
	_clean_capture = clean
	title_panel.visible = false
	defeat_panel.visible = false
	if victory_panel:
		victory_panel.visible = false
	if clean:
		_boot_t = -1.0
		_surge_t = -1.0
	if settings_panel:
		settings_panel.visible = false
	if inventory_panel:
		inventory_panel.visible = false
	if dev_panel:
		dev_panel.visible = false
	if feedback_panel:
		feedback_panel.visible = false
	if _fb_rec_badge:
		_fb_rec_badge.visible = false
	if loading_overlay:
		loading_overlay.visible = false
	if perf_label:
		perf_label.visible = false
	rec_label.visible = not clean
	campaign_overlay_mount.visible = not clean
	_set_gameplay_layers_visible(not clean)
	if hit_marker:
		hit_marker.visible = false
	if scope_overlay:
		scope_overlay.update_scope(0.0, 1.0, Vector2.ZERO)
	post_mat.set_shader_parameter("fixed_time", 42.0 if clean else -1.0)
	post_mat.set_shader_parameter("glitch_amount", 0.0)
	post_mat.set_shader_parameter("yaw_vel", 0.0)
	post_mat.set_shader_parameter("pitch_vel", 0.0)
	post_mat.set_shader_parameter("roll_vel", 0.0)
	post_mat.set_shader_parameter("hit_ca_boost", 0.0)
	post_mat.set_shader_parameter("exposure_kick", 0.0)
	_zero_sensor_fx()


## good = true draws a green confirmation toast (ticket saved / sent) instead of the amber info style
func show_toast(msg: String, dur := 3.2, good := false) -> void:
	if TouchControls.active:
		msg = _strip_key_tokens(msg) # "[I] LOADOUT" style keyboard hints mean nothing on a touch screen
	if msg == "":
		return
	toast_label.text = msg
	toast_timer = dur
	# Newest message first; an identical message refreshes instead of stacking
	for t in _toasts:
		if str(t["text"]) == msg:
			t["age"] = 0.0
			t["dur"] = dur
			t["good"] = good
			return
	_toasts.push_front({"text": msg, "age": 0.0, "dur": dur, "good": good})
	while _toasts.size() > 3:
		_toasts.pop_back()
	if _banners:
		_banners.queue_redraw()


static var _key_token_re: RegEx


static func _strip_key_tokens(msg: String) -> String:
	if _key_token_re == null:
		_key_token_re = RegEx.create_from_string("\\[(?:[A-Z0-9]{1,2}|F[0-9]{1,2}|ESC|LMB|RMB|SHIFT|CTRL|SPACE|TAB)\\]\\s*")
	return _key_token_re.sub(msg, "", true).strip_edges()


func show_banner(title: String, sub: String, col := COL_TEXT, dur := 3.2) -> void:
	_banner_title = title
	_banner_sub = sub
	_banner_col = col
	_banner_age = 0.0
	_banner_dur = dur


func show_hit(is_headshot: bool, killed: bool = false) -> void:
	# RAW FOOTAGE is unedited bodycam video: no arcade hit X over the frame (the hit-confirm tick still plays).
	# STANDARD HUD keeps the marker.
	if raw_footage_hud:
		if hit_marker and hit_marker.visible:
			hit_marker.visible = false
		return
	hit_marker.trigger(is_headshot, killed)


func push_points(amount: int, label: String = "") -> void:
	if _campaign_hud or (amount == 0 and label == ""):
		return # the story campaign keeps no score
	var txt := (("+%d" % amount) if amount > 0 else str(amount)) if amount != 0 else ""
	if label != "":
		txt = (txt + "  " + label).strip_edges()
	var col := COL_AMBER if amount >= 0 else COL_RED
	if label.begins_with("HEADSHOT") or label.begins_with("BACKSTAB") or label.begins_with("SILENCED"):
		col = Color(1.0, 0.42, 0.30)
	_popups.push_front({"text": txt, "col": col, "age": 0.0})
	while _popups.size() > 5:
		_popups.pop_back()
	if amount > 0:
		play_ui("points_tick", randf_range(0.96, 1.08))


func is_any_menu_open() -> bool:
	return (title_panel != null and title_panel.visible) or (defeat_panel != null and defeat_panel.visible) or (settings_panel != null and settings_panel.visible) or (inventory_panel != null and inventory_panel.visible) or (dev_panel != null and dev_panel.visible) or (victory_panel != null and victory_panel.visible) or (feedback_panel != null and feedback_panel.visible)


func update_hud(delta: float, player: PlayerBodycam, wave: int, points: int, zombies_left: int, active_zombies: int = -1, ctx: Dictionary = {}) -> void:
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0:
			toast_label.text = ""

	var low_hp: float = clamp((45.0 - player.health) / 45.0, 0.0, 1.0) * 0.65
	var is_paused_now := get_tree().paused
	post_mat.set_shader_parameter("damage_vignette", clamp(max(low_hp, player.damage_flash), 0.0, 1.0))
	var glitch: float = 0.0 if is_paused_now else (0.75 if player.dead else player.hit_glitch)
	if _surge_t >= 0.0 and not is_paused_now:
		_surge_t += delta
		if _surge_t >= _surge_dur:
			_surge_t = -1.0
		else:
			# Breaker slam: a hard tear at the start, then crackling stutters as the bus settles
			var su := _surge_t / _surge_dur
			glitch = maxf(glitch, (0.85 * (1.0 - su) if su < 0.18 else 0.35 * (1.0 - su) * absf(sin(_surge_t * 41.0))))
	if _boot_t >= 0.0 and _boot_t < 0.5:
		glitch = maxf(glitch, 0.6 * (1.0 - _boot_t / 0.5))
	post_mat.set_shader_parameter("glitch_amount", glitch)
	post_mat.set_shader_parameter("yaw_vel", player.yaw_vel)
	post_mat.set_shader_parameter("pitch_vel", 0.0 if is_paused_now else player.pitch_vel)
	post_mat.set_shader_parameter("roll_vel", 0.0 if is_paused_now else player.roll_vel)
	post_mat.set_shader_parameter("hit_ca_boost", player.hit_ca_boost)
	post_mat.set_shader_parameter("hit_dir_screen", player.hit_dir_screen)
	post_mat.set_shader_parameter("exposure_kick", 0.0 if (is_paused_now or _clean_capture) else player.exposure_kick)
	var sa: float = player.sniper_scope_alpha if not player.dead else 0.0
	if scope_overlay:
		var ir: float = player.sniper_iris_scale if not player.dead else 1.0
		scope_overlay.update_scope(sa, ir, Vector2.ZERO)
		post_mat.set_shader_parameter("fisheye_strength", lerpf(float(ctx.get("fisheye", 0.212)), 0.035, sa))

	# Intel archive state is read by the loadout overlay too, so it is captured before the in-run gate
	if ctx.has("intel_logs"):
		_intel_logs = ctx["intel_logs"]
		_intel_found = int(ctx.get("intel_found", _intel_logs.size()))
		_intel_total = int(ctx.get("intel_total", _intel_total))

	var in_run := not _clean_capture and not (title_panel and title_panel.visible) and not (defeat_panel and defeat_panel.visible) and not _web_html_boot_active and not (loading_overlay and loading_overlay.visible) and not (victory_panel and victory_panel.visible)
	var want_panels := in_run and not immersive_hud
	if _panels.visible != want_panels:
		_panels.visible = want_panels
	if _reticle.visible != in_run:
		_reticle.visible = in_run
	if _banners.visible != in_run:
		_banners.visible = in_run
	if _stamp.visible != in_run:
		_stamp.visible = in_run
	_update_sensor_fx(delta, player, in_run, float(ctx.get("fisheye", 0.212)), ctx)
	if not in_run:
		return

	# --- boot cold-open, boss & evac finale state ---
	if _boot_t >= 0.0:
		_boot_t += delta
		if _boot_t > BOOT_DUR:
			_boot_t = -1.0
	_evac_t = float(ctx.get("evac_t", -1.0))
	_evac_msg = str(ctx.get("evac_msg", ""))
	_boss_extra = int(ctx.get("boss_extra_count", 0))
	_boss_name = str(ctx.get("boss_name", ""))
	var plus_at := _boss_name.rfind("  +")
	if plus_at > 0:
		_boss_name = _boss_name.substr(0, plus_at) # the +N extra-boss count gets its own badge
	_boss_subtitle = str(ctx.get("boss_subtitle", ""))
	_boss_phase = int(ctx.get("boss_phase", 1))
	_boss_wp_label = str(ctx.get("boss_weakpoint_label", ""))
	var wpf := float(ctx.get("boss_weakpoint_frac", -1.0))
	if _boss_wp_frac > 0.0 and wpf == 0.0:
		_wp_rupture_t = 1.8
	_boss_wp_frac = wpf
	_wp_rupture_t = maxf(0.0, _wp_rupture_t - delta)
	var bf := float(ctx.get("boss_frac", -1.0))
	if bf >= 0.0 and _boss_frac < 0.0:
		_boss_ghost = bf
	elif bf >= 0.0 and bf < _boss_frac - 0.0001:
		_boss_ghost_hold = 0.45 # the chip bar hangs for a beat, then eases down
	_boss_frac = bf
	if _boss_frac >= 0.0:
		if _boss_ghost > _boss_frac:
			if _boss_ghost_hold > 0.0:
				_boss_ghost_hold -= delta
			else:
				_boss_ghost = maxf(_boss_frac, _boss_ghost - delta * (0.06 + (_boss_ghost - _boss_frac) * 2.4))
		else:
			_boss_ghost = _boss_frac
	var raw_sector := str(ctx.get("sector", ""))
	_sector = str(SECTOR_NAMES.get(raw_sector, raw_sector.to_upper()))
	_blackout_t = float(ctx.get("blackout_t", 0.0))
	var cv = ctx.get("contract", {})
	_contract = cv if cv is Dictionary else {}
	var mv = ctx.get("weapon_mastery", {})
	_mastery = mv if mv is Dictionary else {}
	_lean = player.lean_amount
	_flash_on = player.flashlight_on
	# Armor readout only if the player script ever grows an armor stat (no allocation, property lookup only)
	var arm = player.get("armor")
	if arm != null and float(arm) > 0.0:
		var arm_max = player.get("max_armor")
		_armor_frac = clampf(float(arm) / maxf(float(arm_max) if arm_max != null else 100.0, 1.0), 0.0, 1.0)
	else:
		_armor_frac = -1.0

	# --- recorder stamp mirror, once a second (the stamp layer draws the visible one) ---
	_rec_accum += delta
	if _rec_accum >= 1.0 and rec_label.visible:
		_rec_accum = 0.0
		rec_label.text = "REC  %s\n%s%s" % [_incident_clock(int(Time.get_ticks_msec() / 1000.0)), _unit_stamp if _unit_stamp != "" else "UNIT-04 · CAM 1", "  [GOD]" if player.god_mode else ""]

	# --- snapshot ---
	var cw := player.current_weapon
	var wd: Dictionary = PlayerBodycam.WEAPONS[cw]
	_is_melee = bool(wd.get("is_melee", false))
	_mag = player.ammo_in_mag[cw]
	_reserve = player.ammo_reserve[cw]
	_mag_size = maxi(1, player.get_weapon_mag_size(cw))
	_reloading = player.is_reloading
	_reload_frac = clampf(player.reload_elapsed / maxf(player.reload_dur, 0.05), 0.0, 1.0) if _reloading else 0.0
	if player.health < _hp - 0.01:
		_hp_ghost_hold = 0.32 # hit-drain ghost hangs briefly before it bleeds down
	_hp = player.health
	_hp_max = player.max_health
	if _hp_ghost < _hp:
		_hp_ghost = _hp
	elif _hp_ghost_hold > 0.0:
		_hp_ghost_hold -= delta
	else:
		_hp_ghost = maxf(_hp, _hp_ghost - delta * 42.0)
	_regen = player.regen_delay <= 0.0 and _hp < _hp_max and not player.dead
	_slowed = player.slow_timer > 0.0
	_wave = wave
	_points = points
	_points_shown = move_toward(_points_shown, float(points), maxf(absf(float(points) - _points_shown) * delta * 6.0, delta * 120.0))
	_hostiles = zombies_left
	_wave_total = int(ctx.get("wave_total", 0))
	_campaign_stamp = str(ctx.get("campaign_stamp", ""))
	_campaign_hud = bool(ctx.get("campaign_hud", _campaign_stamp != ""))
	_unit_stamp = str(ctx.get("unit_stamp", ""))
	if _campaign_hud:
		_contract = {}
		_mastery = {}
		_blackout_t = 0.0
	_intermission = float(ctx.get("intermission", -1.0))
	_objective = str(ctx.get("objective", ""))
	_god = player.god_mode
	_perk_tags = player.get_perk_tags()
	_ads = player._ads_blend
	_sprint = player._sprint_blend
	_scope = sa
	_shotgun = (cw == 2 or cw == 9 or cw == 11)
	_melee_charge = player._melee_charge if player._melee_charging else 0.0
	_grab = player.grab_struggle if player.grabbed_by != null else -1.0
	_cam_xf = player.camera.global_transform
	_aim_px = _project_aim_px(player, float(ctx.get("fisheye", 0.212)))
	_heading = fposmod(-rad_to_deg(player.yaw), 360.0)
	if ctx.has("objective_pos"):
		var op: Vector3 = ctx["objective_pos"]
		var to := op - player.global_position
		_obj_dist = Vector2(to.x, to.z).length()
		_obj_bearing = fposmod(rad_to_deg(atan2(to.x, -to.z)), 360.0)
	else:
		_obj_bearing = INF

	var vp_h := maxf(_reticle.size.y, 1.0)
	var spread := player.get_spread_now()
	_spread_px = clampf(spread / tan(deg_to_rad(player.camera.fov) * 0.5) * (vp_h * 0.5) * 1.42, 4.0, 90.0)

	_focus_tick = (_focus_tick + 1) % 4
	if _is_melee:
		if _focus_tick == 0:
			var mi: Dictionary = player.get_melee_target_info()
			_melee_focus = bool(mi.get("in_range", false))
			var zn := str(mi.get("zone", ""))
			_melee_zone = "HEAD" if zn == "HEAD" else ("ARM" if zn.begins_with("ARM") else ("LEG" if zn.begins_with("LEG") else ""))
			_can_stomp = bool(mi.get("can_stomp", false))
		_can_counter = player._melee_counter_window > 0.0 and player._melee_counter_target != null and is_instance_valid(player._melee_counter_target) and not player._melee_counter_target.dead
	else:
		_melee_focus = false
		_melee_zone = ""
		_can_stomp = false
		_can_counter = false
	_stamina_frac = clampf(player.stamina / maxf(player.max_stamina, 1.0), 0.0, 1.0)
	_stamina_winded = player.stamina < 8.0
	_blocking = player._melee_blocking
	_parry_flash = player.parry_flash
	if player.blood_splash > _blood_splash + 0.3:
		_splash_seed += 1
	_blood_splash = player.blood_splash

	if player.last_damage_time != _last_dmg_time:
		_last_dmg_time = player.last_damage_time
		if player.last_damage_dir != Vector3.ZERO:
			_dmg_arcs.push_front({"pos": player.last_damage_dir, "t": 0.0})
			while _dmg_arcs.size() > 4:
				_dmg_arcs.pop_back()
	for a in _dmg_arcs:
		a["t"] = float(a["t"]) + delta
	while not _dmg_arcs.is_empty() and float(_dmg_arcs[_dmg_arcs.size() - 1]["t"]) > 1.6:
		_dmg_arcs.pop_back()
	for pp in _popups:
		pp["age"] = float(pp["age"]) + delta
	while not _popups.is_empty() and float(_popups[_popups.size() - 1]["age"]) > 1.5:
		_popups.pop_back()

	# Interaction prompt (every frame, never throttled)
	var obj := player.get_looked_interactable()
	_prompt = obj.get_prompt(points, player) if obj else player.get_retrieve_prompt()
	_prompt_detail = obj.get_prompt_detail(player) if (obj and obj.has_method("get_prompt_detail")) else ""
	prompt_label.text = _prompt

	# Weapon block text
	if _is_melee:
		var md: Dictionary = PlayerBodycam.MELEE_CATALOG.get(player.equipped_melee_id, PlayerBodycam.MELEE_CATALOG["knife"])
		_w_name = str(md["name"])
		_melee_trait = str(md.get("trait", ""))
		_w_mode = "MELEE"
		_w_tags = ""
	else:
		_w_name = str(wd["name"])
		_w_mode = player.get_fire_mode_label(cw)
		var tags: Array[String] = []
		if player.is_weapon_upgraded(cw): tags.append("MK-II")
		tags.append_array(player.get_attachment_tags(cw))
		_w_tags = " ".join(tags)
	_inspecting = player.has_method("is_inspecting") and bool(player.call("is_inspecting"))
	_gren_label = str(PlayerBodycam.GRENADE_LABELS.get(player.equipped_grenade, "FRAG"))
	_gren_count = int(player.grenade_counts.get(player.equipped_grenade, 0))
	_melee_label = "SPIKED BAT" if player.equipped_melee_id == "bat_spiked" else (str(PlayerBodycam.MELEE_CATALOG[player.equipped_melee_id]["name"]).split(" ")[-1] if (player.equipped_melee_id != "" and PlayerBodycam.MELEE_CATALOG.has(player.equipped_melee_id)) else "GUN BASH")

	_slots.clear()
	for i in range(PlayerBodycam.MAX_FIREARM_SLOTS):
		if i < player.firearm_slots.size():
			var wi := player.firearm_slots[i]
			_slots.append([str(i + 1), player._weapon_short_label(wi), wi == cw, false])
		else:
			_slots.append([str(i + 1), "", false, true])
	if player.special_slot >= 0:
		_slots.append(["4", player._weapon_short_label(player.special_slot), player.special_slot == cw, false])
	if player.equipped_melee_id != "":
		_slots.append(["5", _melee_label.split(" ")[-1], cw == 3, false])
	# Weapon slot strip: shows for 2.2 s after every weapon change, then fades away
	if cw != _last_cw:
		_last_cw = cw
		_strip_t = 2.2
	_strip_t = maxf(0.0, _strip_t - delta)

	# Redraw the static panels only when something they show has changed (or while a bar is animating)
	var sig := cw * 7919 + _mag * 131 + _reserve * 17 + int(_hp) * 3 + int(_hp_ghost) + wave * 1009 + int(_points_shown) * 5 + zombies_left * 53 + _wave_total * 11
	sig += (1 if _reloading else 0) * 97 + (1 if _regen else 0) * 89 + (1 if _slowed else 0) * 83 + _gren_count * 71 + hash(_objective) % 9973 + hash(_w_name + _w_tags + _gren_label + _melee_label) % 7907
	sig += _perk_tags.size() * 1999 + int(_hp_max)
	sig += int(_heading * 0.5) * 3 + int(_obj_dist) + (int(_intermission * 4.0) if _intermission >= 0.0 else -1) * 13 + _slots.size() * 5 + (1 if _god else 0)
	# Wave 4 readouts. Pulses (low HP / low mag) tick the signature at 12 Hz only while they are active.
	var pulse_q := int(Time.get_ticks_msec() / 83.0)
	if _hp <= _hp_max * 0.25 or (not _is_melee and float(_mag) <= float(_mag_size) * 0.25):
		sig += pulse_q * 7
	sig += int(_strip_alpha() * 20.0) * 263 + int(_stamina_frac * 50.0) * 37 + (1 if _stamina_winded else 0) * 41
	if not _contract.is_empty():
		sig += hash(str(_contract.get("title", ""))) % 4099 + int(float(_contract.get("progress", 0)) * 10.0) * 19 + int(float(_contract.get("time_left", 0.0))) * 29
	sig += int(_mastery.get("tier", 0)) * 3001 + int(_mastery.get("kills", 0)) * 47
	sig += _intel_found * 523 + (1 if _flash_on else 0) * 61 + int(_armor_frac * 20.0) * 67
	sig += (1 if raw_footage_hud else 0) * 15013 + hash(_campaign_stamp) % 6007 + (3571 if _campaign_hud else 0)
	sig += (1 if _inspecting else 0) * 4421
	# Health regen ticks the HP bar every frame; repaint the panels at most 20 times a second while it runs
	_panel_redraw_cd = maxf(0.0, _panel_redraw_cd - delta)
	if sig != _sig and (not _regen or _panel_redraw_cd <= 0.0):
		_sig = sig
		_panels.queue_redraw()
		if _regen:
			_panel_redraw_cd = 0.05
	_queue_reticle_redraw_if_dirty(delta)

	# Camera stamp: repaints on the second / blink edge, on wave / sector changes, and at 20 Hz during a blackout pulse
	var now_ms := Time.get_ticks_msec()
	var ss := int(now_ms / 500.0) * 31 + wave * 1009 + zombies_left * 53 + hash(_sector) % 7919 + (1 if _god else 0)
	ss += (int(_intermission * 10.0) if _intermission >= 0.0 else -1) * 13 + _wave_total * 11 + hash(_campaign_stamp) % 6007
	ss += hash(_unit_stamp) % 5003 + (3571 if _campaign_hud else 0)
	if _blackout_t > 0.0:
		ss += int(now_ms / 50.0) * 17 + int(_blackout_t) * 3
	# REC heartbeat: 20 Hz only while threatened; the mic meter repaints when its level steps
	if _stress > 0.08:
		ss += int(now_ms / 50.0) * 19
	ss += int(_rec_level * 6.0) * 7
	if ss != _stamp_sig:
		_stamp_sig = ss
		_stamp.queue_redraw()

	var banner_active := _banner_age < _banner_dur
	if banner_active:
		_banner_age += delta
	var any_toast := false
	for t in _toasts:
		t["age"] = float(t["age"]) + delta
		any_toast = true
	while not _toasts.is_empty() and float(_toasts[_toasts.size() - 1]["age"]) > float(_toasts[_toasts.size() - 1]["dur"]):
		_toasts.pop_back()
	var fx_active := _boot_t >= 0.0 or _surge_t >= 0.0 or _evac_t >= 0.0 or _boss_frac >= 0.0
	if banner_active or any_toast or fx_active or _fx_was_active:
		_banners.queue_redraw()
	_fx_was_active = fx_active

	stats_label.text = "[%s] %s  %s  •  HP %d%%  •  PTS %d  •  HOSTILES %d" % [
		player.get_slot_key_for_weapon(cw), _w_name, "MELEE" if _is_melee else ("%02d / %03d" % [_mag, _reserve]), int(_hp), points, zombies_left
	]


# ---------------------------------------------------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------------------------------------------------

func _txt(ci: CanvasItem, font: Font, pos: Vector2, text: String, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	ci.draw_string(font, pos + Vector2(1.0, 1.0), text, align, width, size, Color(0.0, 0.0, 0.0, col.a * 0.82))
	ci.draw_string(font, pos, text, align, width, size, col)


func _tw(font: Font, text: String, size: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x


func _keycap(ci: CanvasItem, pos: Vector2, key: String, size := 12, col := COL_AMBER) -> float:
	# Draws a key legend box with its left-middle at pos; returns the width used (nothing in touch mode)
	if TouchControls.active:
		return 0.0
	var w := maxf(_tw(_font_b, key, size) + 10.0, 20.0)
	var r := Rect2(pos.x, pos.y - 10.0, w, 20.0)
	ci.draw_rect(r, Color(0.02, 0.025, 0.03, 0.78), true)
	ci.draw_rect(r, Color(col.r, col.g, col.b, 0.85), false, 1.0)
	_txt(ci, _font_b, Vector2(pos.x, pos.y + float(size) * 0.36), key, size, col, HORIZONTAL_ALIGNMENT_CENTER, w)
	return w


func _strip_alpha() -> float:
	return clampf(_strip_t / 0.45, 0.0, 1.0)


## Points readout baseline (bottom-right block); the reticle layer floats score popups from here
func _points_baseline(h: float) -> float:
	return h - MARGIN - (100.0 if _is_melee else 124.0)


func _contract_progress_text() -> String:
	var prog := float(_contract.get("progress", 0))
	var tgt := float(_contract.get("target", 1))
	match str(_contract.get("id", "")):
		"headhunter":
			return "%d / %d HEADSHOTS" % [int(prog), int(tgt)]
		"untouched":
			return "%d / %d CLEAN KILLS" % [int(prog), int(tgt)]
		"hvt":
			return "MARKED ALPHA  %d / %d" % [int(prog), int(tgt)]
		"lockdown":
			var desc := str(_contract.get("desc", "HOLD"))
			var cut := desc.find(" FOR ")
			if cut > 0:
				desc = desc.substr(0, cut)
			return "%s  %d / %ds" % [desc, int(prog), int(tgt)]
	return "%d / %d" % [int(prog), int(tgt)]


func _draw_contract_card(ci: CanvasItem, p: Vector2) -> void:
	var cw := 330.0
	var ch := 46.0
	var r := Rect2(p.x, p.y, cw, ch)
	ci.draw_style_box(_sb_glass, r)
	ci.draw_rect(Rect2(p.x, p.y, 3.0, ch), Color(COL_AMBER, 0.95), true)
	var title := "CONTRACT  //  " + str(_contract.get("title", ""))
	_txt(ci, _font_wide, Vector2(p.x + 13.0, p.y + 17.0), title, 11, Color(COL_AMBER, 0.98))
	var tl := float(_contract.get("time_left", -1.0))
	if tl > 0.0:
		var ts := "%ds" % int(ceil(tl))
		var urgent := tl <= 15.0
		_txt(ci, _font_wide, Vector2(r.end.x - 70.0, p.y + 17.0), ts, 11, Color(COL_RED if urgent else COL_DIM, 0.95), HORIZONTAL_ALIGNMENT_RIGHT, 58.0)
	var ps := _contract_progress_text()
	_txt(ci, _font_b, Vector2(p.x + 13.0, p.y + 36.0), ps, 12, Color(COL_TEXT, 0.95))
	var bx0 := p.x + 13.0 + _tw(_font_b, ps, 12) + 12.0
	var bx1 := r.end.x - 12.0
	if bx1 - bx0 > 30.0:
		var fr := clampf(float(_contract.get("frac", 0.0)), 0.0, 1.0)
		ci.draw_rect(Rect2(bx0, p.y + 31.0, bx1 - bx0, 3.0), Color(1.0, 1.0, 1.0, 0.10), true)
		ci.draw_rect(Rect2(bx0, p.y + 31.0, (bx1 - bx0) * fr, 3.0), Color(COL_AMBER, 0.95), true)


## Small rounded pill with an optional left accent; returns its width
func _pill(ci: CanvasItem, pos: Vector2, text: String, col: Color, size := 10, filled := false) -> float:
	var tw := _tw(_font_wide, text, size) + 16.0
	var r := Rect2(pos.x, pos.y, tw, 17.0)
	ci.draw_rect(r, Color(col.r, col.g, col.b, 0.85 if filled else 0.12), true)
	ci.draw_rect(r, Color(col, 0.75), false, 1.0)
	_txt(ci, _font_wide, Vector2(pos.x, pos.y + 12.5), text, size, Color(0.05, 0.04, 0.03) if filled else col, HORIZONTAL_ALIGNMENT_CENTER, tw)
	return tw


func _draw_panels(ci: CanvasItem) -> void:
	if raw_footage_hud:
		_draw_raw_panels(ci)
		return
	var sz := _panels.size
	var w := sz.x
	var h := sz.y
	var a := 0.94
	var t_now := Time.get_ticks_msec() * 0.001
	var x0 := MARGIN
	var by := h - MARGIN

	# ---- Top-left: subtle objective line, then the field contract card ----
	var ty := 36.0
	if _objective != "":
		ci.draw_rect(Rect2(x0, ty - 11.0, 2.0, 14.0), Color(COL_AMBER, 0.9), true)
		_txt(ci, _font_b, Vector2(x0 + 10.0, ty), _objective, 12, Color(COL_TEXT, 0.86))
		ty += 16.0
	if not _contract.is_empty():
		_draw_contract_card(ci, Vector2(x0, ty))

	# ---- Top-centre: compass strip with objective marker ----
	var cx := w * 0.5
	var strip_w := 300.0
	var px_per_deg := strip_w / 120.0
	var cy := 26.0
	ci.draw_line(Vector2(cx - strip_w * 0.5, cy + 8.0), Vector2(cx + strip_w * 0.5, cy + 8.0), Color(1, 1, 1, 0.16), 1.0)
	var start_deg := int(floor((_heading - 60.0) / 15.0)) * 15
	for d in range(start_deg, start_deg + 136, 15):
		var off := angle_difference(deg_to_rad(_heading), deg_to_rad(float(d)))
		var dx := rad_to_deg(off) * px_per_deg
		if absf(dx) > strip_w * 0.5:
			continue
		var fade := clampf(1.0 - absf(dx) / (strip_w * 0.5), 0.0, 1.0)
		var dn := posmod(d, 360)
		if dn % 90 == 0:
			var letter: String = ["N", "E", "S", "W"][int(dn / 90.0)]
			_txt(ci, _font_b, Vector2(cx + dx - 20.0, cy + 2.0), letter, 12, Color(COL_TEXT, 0.85 * fade), HORIZONTAL_ALIGNMENT_CENTER, 40.0)
			ci.draw_line(Vector2(cx + dx, cy + 4.0), Vector2(cx + dx, cy + 12.0), Color(1, 1, 1, 0.6 * fade), 1.5)
		else:
			ci.draw_line(Vector2(cx + dx, cy + 6.0), Vector2(cx + dx, cy + 10.0), Color(1, 1, 1, 0.34 * fade), 1.0)
	ci.draw_line(Vector2(cx, cy + 12.0), Vector2(cx, cy + 16.0), Color(COL_TEXT, 0.8), 1.5)
	if _obj_bearing != INF:
		var ooff := rad_to_deg(angle_difference(deg_to_rad(_heading), deg_to_rad(_obj_bearing)))
		var odx := clampf(ooff * px_per_deg, -strip_w * 0.5, strip_w * 0.5)
		var mp := Vector2(cx + odx, cy + 8.0)
		ci.draw_colored_polygon(PackedVector2Array([mp + Vector2(0, -6), mp + Vector2(5, 0), mp + Vector2(0, 6), mp + Vector2(-5, 0)]), Color(COL_AMBER, 0.95))
		_txt(ci, _font_b, Vector2(mp.x - 30.0, cy + 30.0), "%dm" % int(_obj_dist), 10, Color(COL_AMBER, 0.85), HORIZONTAL_ALIGNMENT_CENTER, 60.0)

	# ---- Bottom-left: operator vitals ----
	var hp_frac := clampf(_hp / maxf(_hp_max, 1.0), 0.0, 1.0)
	var ghost_frac := clampf(_hp_ghost / maxf(_hp_max, 1.0), 0.0, 1.0)
	var low_hp := hp_frac <= 0.25
	var hp_pulse := (0.55 + 0.45 * absf(sin(t_now * 5.5))) if low_hp else 1.0
	var hp_col := COL_TEXT if hp_frac > 0.5 else (COL_AMBER if hp_frac > 0.25 else COL_RED)
	_txt(ci, _font_c, Vector2(x0, by - 4.0), "%d" % int(ceil(_hp)), 32, Color(hp_col, a * hp_pulse))
	var bx := x0 + 66.0
	var bw := 214.0
	var bar_y := by - 24.0
	if low_hp:
		ci.draw_rect(Rect2(bx - 3.0, bar_y - 3.0, bw + 6.0, 13.0), Color(COL_RED, 0.22 * hp_pulse), true)
	ci.draw_rect(Rect2(bx - 1.0, bar_y - 1.0, bw + 2.0, 9.0), Color(0.0, 0.0, 0.0, 0.55), true)
	ci.draw_rect(Rect2(bx, bar_y, bw * ghost_frac, 7.0), Color(1.0, 0.86, 0.72, 0.62), true)
	ci.draw_rect(Rect2(bx, bar_y, bw * hp_frac, 7.0), Color(hp_col, 0.94), true)
	ci.draw_rect(Rect2(bx, bar_y, bw * hp_frac, 1.0), Color(1.0, 1.0, 1.0, 0.30), true)
	for k in range(1, 10):
		ci.draw_rect(Rect2(bx + bw * 0.1 * float(k) - 0.5, bar_y, 1.0, 7.0), Color(0.0, 0.0, 0.0, 0.55 if k % 5 != 0 else 0.8), true)
	# Stamina sliver: quiet when full, brightens while it drains, red when winded
	var st_active := _stamina_frac < 0.98
	var st_col := COL_RED if _stamina_winded else (COL_AMBER if _stamina_frac < 0.35 else Color(0.86, 0.90, 0.84))
	var st_a := 0.92 if st_active else 0.22
	ci.draw_rect(Rect2(bx, bar_y + 11.0, bw, 2.0), Color(0.0, 0.0, 0.0, 0.45 * st_a), true)
	ci.draw_rect(Rect2(bx, bar_y + 11.0, bw * _stamina_frac, 2.0), Color(st_col, st_a), true)
	var status := "VITALS"
	var st_c := Color(COL_DIM, 0.85)
	if _slowed:
		status = "ACID BURN  ·  SLOWED"
		st_c = Color(0.66, 0.86, 0.22, a)
	elif _regen:
		status = "RECOVERING"
		st_c = Color(COL_GREEN, a)
	elif low_hp:
		status = "CRITICAL  ·  BREAK CONTACT"
		st_c = Color(COL_RED, a * hp_pulse)
	elif _stamina_winded:
		status = "WINDED"
		st_c = Color(COL_RED, a)
	_txt(ci, _font_wide, Vector2(bx, bar_y - 7.0), status, 10, st_c)
	if _armor_frac >= 0.0:
		var pips := 5
		var filled := int(ceil(_armor_frac * float(pips)))
		for pi in range(pips):
			var pr := Rect2(bx + bw - float(pips - pi) * 13.0, bar_y - 16.0, 10.0, 5.0)
			ci.draw_rect(pr, Color(0.55, 0.80, 1.0, 0.9) if pi < filled else Color(0.0, 0.0, 0.0, 0.5), true)
			ci.draw_rect(pr, Color(0.55, 0.80, 1.0, 0.6), false, 1.0)
	# Badges row: INTEL counter, perks, god mode
	var pkx := x0
	var pky := by - 64.0
	if not _campaign_hud: # the intel dossiers belong to the Horde map
		var ic := COL_AMBER if _intel_found > 0 else COL_DIM
		pkx += _pill(ci, Vector2(pkx, pky), "INTEL %d/%d" % [_intel_found, _intel_total], ic, 10, _intel_found >= _intel_total and _intel_total > 0) + 6.0
	for tag in _perk_tags:
		var pc := _perk_color(tag)
		var tw_p := _tw(_font_wide, tag, 9) + 14.0
		var prr := Rect2(pkx, pky, tw_p, 17.0)
		ci.draw_rect(prr, Color(pc.r * 0.14, pc.g * 0.14, pc.b * 0.14, 0.72), true)
		ci.draw_rect(Rect2(pkx, pky, 2.0, 17.0), Color(pc, 0.95), true)
		_txt(ci, _font_wide, Vector2(pkx + 2.0, pky + 12.5), tag, 9, Color(pc, a), HORIZONTAL_ALIGNMENT_CENTER, tw_p - 2.0)
		pkx += tw_p + 4.0
	if _god:
		_pill(ci, Vector2(pkx + 2.0, pky), "GOD MODE", COL_AMBER, 9)

	# ---- Bottom-right: equipment line, ammunition, weapon + mastery, points, slot strip ----
	var rx := w - MARGIN - touch_side_inset
	var ey := by - 8.0
	var ex := rx
	# Flashlight status: [F] + a lit / hollow dot
	var fdot := Vector2(ex - 5.0, ey)
	if _flash_on:
		ci.draw_circle(fdot, 6.0, Color(COL_AMBER, 0.22))
		ci.draw_circle(fdot, 3.6, Color(1.0, 0.86, 0.55, 0.95))
	else:
		ci.draw_arc(fdot, 3.8, 0.0, TAU, 16, Color(COL_DIM, 0.7), 1.2, true)
	ex -= 16.0
	ex -= _keycap_w("F", 10)
	_keycap(ci, Vector2(ex, ey), "F", 10, Color(COL_DIM, 0.9))
	ex -= 16.0
	# Grenade selector pill: [Q] TYPE xN
	var gtxt := "%s  x%d" % [_gren_label, _gren_count]
	var gw := _tw(_font_wide, gtxt, 11)
	var qw := _keycap_w("Q", 10)
	var gpill := Rect2(ex - gw - qw - 18.0, ey - 11.0, gw + qw + 18.0, 22.0)
	ci.draw_style_box(_sb_glass, gpill)
	_keycap(ci, Vector2(gpill.position.x + 4.0, ey), "Q", 10, COL_AMBER if _gren_count > 0 else COL_DIM)
	_txt(ci, _font_wide, Vector2(gpill.position.x + qw + 11.0, ey + 4.0), gtxt, 11, Color(COL_TEXT if _gren_count > 0 else COL_DIM, a))
	ex = gpill.position.x - 12.0
	# Quick melee / kick
	var vtxt := "KICK" if _is_melee else _melee_label
	var vw := _tw(_font_wide, vtxt, 11)
	_txt(ci, _font_wide, Vector2(ex - vw, ey + 4.0), vtxt, 11, Color(COL_TEXT, 0.82))
	ex -= vw + 6.0
	_keycap(ci, Vector2(ex - _keycap_w("V", 10), ey), "V", 10, Color(COL_DIM, 0.9))
	# Inspect / mag check micro-hint, amber while the inspect runs
	ex -= _keycap_w("V", 10) + 16.0
	var itxt := "INSPECT"
	var iw := _tw(_font_wide, itxt, 10)
	var icol := COL_AMBER if _inspecting else COL_DIM
	_txt(ci, _font_wide, Vector2(ex - iw, ey + 4.0), itxt, 10, Color(icol, 0.95 if _inspecting else 0.66))
	ex -= iw + 6.0
	_keycap(ci, Vector2(ex - _keycap_w("H", 10), ey), "H", 10, Color(icol, 0.9))

	var low_mag := not _is_melee and float(_mag) <= float(_mag_size) * 0.25
	var mag_pulse := (0.6 + 0.4 * absf(sin(t_now * 6.0))) if low_mag else 1.0
	var name_y := 0.0
	if _is_melee:
		_txt(ci, _font_c, Vector2(rx - 420.0, by - 32.0), _w_name, 28, Color(COL_TEXT, a), HORIZONTAL_ALIGNMENT_RIGHT, 420.0)
		name_y = by - 66.0
		_txt(ci, _font_wide, Vector2(rx - 420.0, name_y), _melee_trait, 10, Color(COL_AMBER, a), HORIZONTAL_ALIGNMENT_RIGHT, 420.0)
	else:
		var res_s := "%03d" % _reserve
		var res_w := _tw(_font_c, res_s, 19)
		var mag_col := COL_RED if _mag <= 0 else (COL_AMBER if low_mag else COL_TEXT)
		var base_y := by - 30.0
		_txt(ci, _font_c, Vector2(rx - res_w, base_y), res_s, 19, Color(COL_DIM if _reserve > 0 else COL_RED, 0.85))
		_txt(ci, _font_wide, Vector2(rx - res_w, base_y - 20.0), "RSV", 8, Color(COL_DIM, 0.6))
		var sl_x := rx - res_w - 12.0
		ci.draw_line(Vector2(sl_x + 4.0, base_y - 30.0), Vector2(sl_x - 4.0, base_y + 2.0), Color(COL_DIM, 0.55), 1.4, true)
		var mag_s := "%02d" % _mag
		var mag_w := _tw(_font_c, mag_s, 46)
		var mag_x := sl_x - 8.0 - mag_w
		_txt(ci, _font_c, Vector2(mag_x, base_y + 2.0), mag_s, 46, Color(mag_col, a * mag_pulse))
		if _mag <= 0 and not _reloading:
			var cue := "RELOAD" if _reserve > 0 else "NO AMMO"
			var cw2 := _tw(_font_wide, cue, 10)
			var cue_x := mag_x - 12.0 - cw2
			_txt(ci, _font_wide, Vector2(cue_x, base_y - 10.0), cue, 10, Color(COL_RED, 0.95 * mag_pulse))
			if _reserve > 0:
				_keycap(ci, Vector2(cue_x - _keycap_w("R", 10) - 6.0, base_y - 14.0), "R", 10, COL_RED)
		elif _reloading:
			var rl := "RELOADING"
			_txt(ci, _font_wide, Vector2(mag_x - 12.0 - _tw(_font_wide, rl, 10), base_y - 10.0), rl, 10, Color(COL_TEXT, 0.75))
		# Magazine pips: one cell per round up to 30, then proportional
		var cells := mini(_mag_size, 30)
		var cell_w := 4.0 if cells > 15 else 6.0
		var px0 := rx - float(cells) * (cell_w + 1.0)
		var filled_c := int(ceil(float(_mag) / float(_mag_size) * float(cells)))
		for c in range(cells):
			ci.draw_rect(Rect2(px0 + float(c) * (cell_w + 1.0), by - 80.0, cell_w, 4.0), Color(mag_col, 0.9) if c < filled_c else Color(0.0, 0.0, 0.0, 0.5), true)
		name_y = by - 92.0
		# Weapon name, then (right to left) tags chip, fire mode chip, mastery pill
		var nm_w := _tw(_font_b, _w_name, 13)
		_txt(ci, _font_b, Vector2(rx - nm_w, name_y), _w_name, 13, Color(COL_TEXT, a))
		var chip_x := rx - nm_w - 8.0
		if _w_tags != "":
			var tg_w := _tw(_font_wide, _w_tags, 9) + 12.0
			chip_x -= tg_w
			var tr := Rect2(chip_x, name_y - 12.0, tg_w, 15.0)
			ci.draw_rect(tr, Color(COL_AMBER, 0.16), true)
			ci.draw_rect(tr, Color(COL_AMBER, 0.8), false, 1.0)
			_txt(ci, _font_wide, Vector2(chip_x, name_y - 1.0), _w_tags, 9, COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER, tg_w)
			chip_x -= 5.0
		if _w_mode != "":
			var md_w := _tw(_font_wide, _w_mode, 9) + 12.0
			chip_x -= md_w
			var mr := Rect2(chip_x, name_y - 12.0, md_w, 15.0)
			ci.draw_rect(mr, Color(0.0, 0.0, 0.0, 0.45), true)
			ci.draw_rect(mr, Color(COL_DIM, 0.6), false, 1.0)
			_txt(ci, _font_wide, Vector2(chip_x, name_y - 1.0), _w_mode, 9, Color(COL_DIM, a), HORIZONTAL_ALIGNMENT_CENTER, md_w)
			chip_x -= 5.0
		_draw_mastery(ci, chip_x, name_y)
	if _is_melee:
		_draw_mastery(ci, rx - _tw(_font_wide, _melee_trait, 10) - 10.0, name_y)

	# Points: amber, unboxed
	var pts_y := _points_baseline(h)
	if not _campaign_hud:
		var pts_s := str(int(round(_points_shown)))
		var pts_w := _tw(_font_c, pts_s, 22)
		_txt(ci, _font_c, Vector2(rx - pts_w, pts_y), pts_s, 22, Color(COL_AMBER, a))
		_txt(ci, _font_wide, Vector2(rx - pts_w - 8.0 - _tw(_font_wide, "PTS", 9), pts_y - 2.0), "PTS", 9, Color(COL_AMBER, 0.7))

	# Weapon slot strip: only for 2.2 s after a switch, then it fades so the frame stays raw footage
	var sa := _strip_alpha()
	if sa > 0.01:
		var sx := rx
		var sy := pts_y - 36.0
		for i in range(_slots.size() - 1, -1, -1):
			var s: Array = _slots[i]
			var label := str(s[1]) if not bool(s[3]) else "--"
			var cw := _tw(_font_wide, label, 10) + 28.0
			var r := Rect2(sx - cw, sy - 10.0, cw, 20.0)
			var active := bool(s[2])
			ci.draw_rect(r, Color(0.86, 0.66, 0.28, 0.26 * sa) if active else Color(0.0, 0.0, 0.0, 0.42 * sa), true)
			ci.draw_rect(r, Color(COL_AMBER, 0.95 * sa) if active else Color(1, 1, 1, 0.14 * sa), false, 1.0)
			if active:
				ci.draw_rect(Rect2(r.position.x, r.end.y - 2.0, r.size.x, 2.0), Color(COL_AMBER, sa), true)
			_txt(ci, _font_b, Vector2(r.position.x + 6.0, sy + 4.0), str(s[0]), 10, Color(COL_AMBER, 0.95 * sa) if active else Color(COL_DIM, 0.8 * sa))
			_txt(ci, _font_wide, Vector2(r.position.x + 18.0, sy + 4.0), label, 10, Color(COL_TEXT, a * sa) if not bool(s[3]) else Color(COL_DIM, 0.5 * sa))
			sx -= cw + 4.0


## Raw leaked-footage HUD (REAL BODYCAM + HUD STYLE RAW FOOTAGE): a compact contract pill top-left and a tiny
## monochrome PTS + MAG / RSV block bottom-right with a quiet [R] pulse on an empty magazine. Everything else stays off
## the frame (the camera stamp, boss bar, toasts, hitmarker and damage crush live on their own layers).
func _draw_raw_panels(ci: CanvasItem) -> void:
	var sz := _panels.size
	var t_now := Time.get_ticks_msec() * 0.001
	var mono := Color(0.90, 0.92, 0.90)
	if not _contract.is_empty():
		var ct := "CONTRACT · " + _contract_progress_text()
		var tl := float(_contract.get("time_left", -1.0))
		if tl > 0.0:
			ct += "  %ds" % int(ceil(tl))
		var cw := _tw(_font_wide, ct, 9) + 18.0
		var cr := Rect2(MARGIN, 26.0, cw, 17.0)
		ci.draw_rect(cr, Color(0.0, 0.0, 0.0, 0.34), true)
		ci.draw_rect(Rect2(cr.position.x, cr.position.y, 2.0, cr.size.y), Color(COL_AMBER, 0.85), true)
		_txt(ci, _font_wide, Vector2(cr.position.x + 10.0, cr.position.y + 12.5), ct, 9, Color(mono, 0.86))
	var rx := sz.x - MARGIN - touch_side_inset
	var by := sz.y - MARGIN
	if not _is_melee:
		var empty := _mag <= 0 and not _reloading
		var pulse := (0.55 + 0.45 * absf(sin(t_now * 5.0))) if empty else 1.0
		var ammo := "%02d / %03d" % [_mag, _reserve]
		var aw := _tw(_font_c, ammo, 17)
		_txt(ci, _font_c, Vector2(rx - aw, by - 4.0), ammo, 17, Color(COL_RED if empty else mono, 0.86 * pulse))
		var lbl := "MAG / RSV"
		_txt(ci, _font_wide, Vector2(rx - _tw(_font_wide, lbl, 7), by - 24.0), lbl, 7, Color(mono, 0.42))
		if empty and _reserve > 0:
			_keycap(ci, Vector2(rx - aw - 12.0 - _keycap_w("R", 9), by - 10.0), "R", 9, Color(COL_RED, pulse))
	if not _campaign_hud:
		var pts_s := str(int(round(_points_shown)))
		var pw := _tw(_font_c, pts_s, 14)
		var py := by - (40.0 if not _is_melee else 4.0)
		_txt(ci, _font_c, Vector2(rx - pw, py), pts_s, 14, Color(mono, 0.74))
		_txt(ci, _font_wide, Vector2(rx - pw - 6.0 - _tw(_font_wide, "PTS", 7), py - 1.0), "PTS", 7, Color(mono, 0.42))
	# [H] INSPECT: a moment after each weapon change, and while the inspect runs (raw footage keeps the frame clean)
	var ih := maxf(_strip_alpha(), 1.0 if _inspecting else 0.0)
	if ih > 0.01:
		var iy := by - 4.0 - (38.0 if not _is_melee else 0.0) - (22.0 if not _campaign_hud else 0.0) - 14.0
		var it := "INSPECT"
		var itw := _tw(_font_wide, it, 7)
		var ic := Color(COL_AMBER, 0.9 * ih) if _inspecting else Color(mono, 0.55 * ih)
		_txt(ci, _font_wide, Vector2(rx - itw, iy), it, 7, ic)
		_keycap(ci, Vector2(rx - itw - 6.0 - _keycap_w("H", 9), iy - 3.0), "H", 9, Color(ic, ic.a))


## Mastery tier pill (VET I / ELITE II) with a hairline toward the next tier, drawn right-aligned ending at right_x
func _draw_mastery(ci: CanvasItem, right_x: float, base_y: float) -> void:
	if _mastery.is_empty():
		return
	var tier := int(_mastery.get("tier", 0))
	var kills := int(_mastery.get("kills", 0))
	var nxt := int(_mastery.get("next", -1))
	var bar_w := 34.0
	var x := right_x
	if nxt > 0:
		var prev := 0 if tier == 0 else MASTERY_T1
		var fr := clampf(float(kills - prev) / float(maxi(nxt - prev, 1)), 0.0, 1.0)
		x -= bar_w
		ci.draw_rect(Rect2(x, base_y - 5.0, bar_w, 2.0), Color(1.0, 1.0, 1.0, 0.14), true)
		ci.draw_rect(Rect2(x, base_y - 5.0, bar_w * fr, 2.0), Color(0.62, 0.86, 0.96, 0.9), true)
		x -= 5.0
	if tier <= 0:
		var rk := "MASTERY %d/%d" % [kills, nxt]
		var rw := _tw(_font_wide, rk, 8)
		_txt(ci, _font_wide, Vector2(x - rw, base_y - 1.0), rk, 8, Color(COL_DIM, 0.75))
		return
	var txt := str(MASTERY_NAMES[mini(tier, 2)])
	var col := Color(0.62, 0.86, 0.96) if tier == 1 else Color(1.0, 0.82, 0.40)
	var tw := _tw(_font_wide, txt, 9) + 12.0
	var r := Rect2(x - tw, base_y - 12.0, tw, 15.0)
	ci.draw_rect(r, Color(col, 0.85 if tier >= 2 else 0.16), true)
	ci.draw_rect(r, Color(col, 0.9), false, 1.0)
	_txt(ci, _font_wide, Vector2(r.position.x, base_y - 1.0), txt, 9, Color(0.05, 0.04, 0.03) if tier >= 2 else col, HORIZONTAL_ALIGNMENT_CENTER, tw)


func _keycap_w(key: String, size := 12) -> float:
	if TouchControls.active:
		return 0.0
	return maxf(_tw(_font_b, key, size) + 10.0, 20.0)


## Top-right camera stamp: raw telemetry, no card. REC dot, unit, incident clock, sector, wave / hostiles, blackout tag.
func _draw_cam_stamp(ci: CanvasItem) -> void:
	var w := _stamp.size.x
	var rx := w - MARGIN
	var now_ms := Time.get_ticks_msec()
	var y := 34.0
	# Line 1: (o) REC   UNIT-04 · CAM 1
	var unit := _unit_stamp if _unit_stamp != "" else "UNIT-04  ·  CAM 1"
	var uw := _tw(_font_wide, unit, 12)
	_txt(ci, _font_wide, Vector2(rx - uw, y), unit, 12, Color(0.94, 0.95, 0.92, 0.80))
	var rec_w := _tw(_font_wide, "REC", 12)
	var rec_x := rx - uw - 14.0 - rec_w
	_txt(ci, _font_wide, Vector2(rec_x, y), "REC", 12, Color(1.0, 0.88, 0.86, 0.92))
	var dot := Vector2(rec_x - 10.0, y - 4.5)
	if _stress > 0.08:
		# Threatened: the dot beats with the operator's pulse (lub-dub, faster and harder as the threat closes) and the
		# recorder flickers a hair on the beat
		var beat := _heartbeat_env()
		var flick := 1.0 - 0.22 * _stress * float((now_ms / 37) % 3 == 0)
		ci.draw_circle(dot, 6.5 + 2.6 * beat * _stress, Color(1.0, 0.16, 0.12, (0.16 + 0.34 * beat) * flick))
		ci.draw_circle(dot, 4.2, Color(1.0, 0.20, 0.14, (0.42 + 0.56 * beat) * flick))
	elif (now_ms % 1000) < 600:
		ci.draw_circle(dot, 6.5, Color(1.0, 0.16, 0.12, 0.22))
		ci.draw_circle(dot, 4.2, Color(1.0, 0.20, 0.14, 0.98))
	else:
		ci.draw_circle(dot, 4.2, Color(1.0, 0.20, 0.14, 0.22))
	# Live mic level: five hairline bars left of the dot (gunfire and screams kick it; a quiet room barely moves it)
	var lit_bars := int(round(_rec_level * 5.0))
	for bi in 5:
		var bh := 3.0 + float(bi) * 1.6
		var bx := dot.x - 33.0 + float(bi) * 4.0
		var on := bi < maxi(lit_bars, 1)
		var bc := Color(1.0, 0.30, 0.22, 0.92) if (on and bi >= 4) else Color(0.94, 0.95, 0.92, 0.78 if on else 0.18)
		ci.draw_rect(Rect2(bx, dot.y + 4.5 - bh, 2.0, bh), bc, true)
	# Line 2: incident clock
	y += 17.0
	var clk := _incident_clock(int(now_ms / 1000.0)) + ("   [GOD]" if _god else "")
	_txt(ci, _font_wide, Vector2(rx - _tw(_font_wide, clk, 11), y), clk, 11, Color(COL_DIM, 0.92))
	# Line 3: sector
	if _sector != "":
		y += 17.0
		var sw := _tw(_font_wide, _sector, 11)
		_txt(ci, _font_wide, Vector2(rx - sw, y), _sector, 11, Color(0.98, 0.84, 0.56, 0.90))
	# Line 4: WAVE NN  ·  XX HOSTILES (or the intermission countdown)
	y += 21.0
	var parts: Array = []
	if _campaign_hud:
		if _campaign_stamp != "":
			parts = [[_campaign_stamp, Color(0.97, 0.96, 0.92, 0.88), _font_wide]]
	elif _intermission >= 0.0:
		parts = [["NEXT WAVE IN  ", Color(COL_GREEN, 0.75), _font_wide], ["%0.1fs" % _intermission, COL_GREEN, _font_b]]
	else:
		parts = [["WAVE ", Color(COL_DIM, 0.95), _font_wide], ["%02d" % _wave, Color(0.97, 0.96, 0.92), _font_b], ["   ·   ", Color(COL_DIM, 0.6), _font_wide],
			[str(_hostiles), COL_RED if _hostiles > 0 else COL_GREEN, _font_b], [" HOSTILES", Color(COL_DIM, 0.95), _font_wide]]
	var px := rx
	for i in range(parts.size() - 1, -1, -1):
		var pt: Array = parts[i]
		var pw := _tw(pt[2], str(pt[0]), 13)
		px -= pw
		_txt(ci, pt[2], Vector2(px, y), str(pt[0]), 13, pt[1])
	if not _campaign_hud and _intermission < 0.0 and _wave_total > 0:
		var pw2 := 150.0
		var done := clampf(1.0 - float(_hostiles) / float(_wave_total), 0.0, 1.0)
		ci.draw_rect(Rect2(rx - pw2, y + 6.0, pw2, 1.0), Color(1, 1, 1, 0.16), true)
		ci.draw_rect(Rect2(rx - pw2, y + 6.0, pw2 * done, 1.0), Color(COL_RED, 0.85), true)
	# Line 5: grid blackout surge alert
	if _blackout_t > 0.0:
		y += 16.0
		var pulse := 0.55 + 0.45 * absf(sin(float(now_ms) * 0.001 * 5.0))
		var bt := "GRID BLACKOUT   +50%% PTS   %ds" % int(ceil(_blackout_t))
		var btw := _tw(_font_wide, bt, 11)
		var r := Rect2(rx - btw - 34.0, y, btw + 34.0, 22.0)
		ci.draw_rect(r, Color(0.55, 0.04, 0.03, 0.30 + 0.22 * pulse), true)
		ci.draw_rect(r, Color(1.0, 0.24, 0.18, 0.55 + 0.4 * pulse), false, 1.0)
		var bo := Vector2(r.position.x + 13.0, r.position.y + 11.0)
		var bolt := PackedVector2Array([bo + Vector2(1.5, -8.0), bo + Vector2(-4.0, 1.0), bo + Vector2(-0.5, 1.0), bo + Vector2(-2.0, 8.0), bo + Vector2(4.0, -1.5), bo + Vector2(0.5, -1.5)])
		ci.draw_colored_polygon(bolt, Color(1.0, 0.80, 0.40, 0.75 + 0.25 * pulse))
		_txt(ci, _font_wide, Vector2(r.position.x + 26.0, r.position.y + 15.5), bt, 11, Color(1.0, 0.86, 0.82, 0.8 + 0.2 * pulse))


func _draw_melee_cues(ci: CanvasItem, c: Vector2, t_now: float) -> void:
	# Lens splatter after a close execution: soft-edged droplets and spray mist thrown across the edges of the lens,
	# each run sliding down as it fades (drawn first so every cue stays readable on top)
	if _blood_splash > 0.01:
		var vs := _reticle.size
		var rng := RandomNumberGenerator.new()
		rng.seed = 7919 * (_splash_seed + 1)
		var a_s := clampf(_blood_splash, 0.0, 1.0)
		var slide := (1.0 - a_s) * 26.0
		# fine arterial mist: many tiny specks in a spray fan from one corner
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var origin := Vector2(vs.x * (0.5 + side * 0.5), vs.y * rng.randf_range(0.15, 0.45))
		for i in range(70):
			var ang := (PI if side > 0.0 else 0.0) + rng.randf_range(-0.75, 0.75)
			var dist := pow(rng.randf(), 0.6) * vs.x * 0.34
			var sp := origin + Vector2.from_angle(ang) * dist + Vector2(0.0, slide * rng.randf())
			ci.draw_circle(sp, rng.randf_range(0.8, 2.6), Color(0.26, 0.01, 0.008, 0.55 * a_s * rng.randf_range(0.4, 1.0)))
		for i in range(8):
			var edge := rng.randi() % 3
			var u := rng.randf()
			var pt := Vector2(u * vs.x, rng.randf_range(0.0, 0.16) * vs.y)
			if edge == 1:
				pt = Vector2(vs.x * (0.5 + side * rng.randf_range(0.32, 0.5)), u * vs.y)
			elif edge == 2:
				pt = Vector2(u * vs.x, vs.y * (1.0 - rng.randf_range(0.0, 0.12)))
			var r := rng.randf_range(5.0, 19.0)
			var base := Color(0.22, 0.008, 0.006, 0.0)
			# soft edge: a few stacked discs of rising opacity, darker clotted core
			for k in range(4):
				var rk := r * (1.0 - float(k) * 0.22)
				ci.draw_circle(pt + Vector2(0.0, slide * 0.5), rk, Color(base, (0.16 + 0.10 * float(k)) * a_s))
			for k in range(rng.randi_range(3, 7)):
				var off := Vector2.from_angle(rng.randf() * TAU) * r * rng.randf_range(1.0, 2.2)
				ci.draw_circle(pt + off + Vector2(0.0, slide * 0.5), r * rng.randf_range(0.08, 0.22), Color(base, 0.5 * a_s))
			var run := r * rng.randf_range(0.8, 3.0) * (0.4 + (1.0 - a_s))
			ci.draw_line(pt + Vector2(0.0, r * 0.4), pt + Vector2(rng.randf_range(-2.0, 2.0), r * 0.4 + run), Color(base, 0.42 * a_s), maxf(1.5, r * 0.22), true)
	# Stamina micro-bar under the charge cue with melee out (firearms read it from the vitals sliver instead)
	if _is_melee:
		var bw := 58.0
		var by := c.y + 31.0
		var low := _stamina_winded
		var fill_col := Color(COL_RED, 0.95) if low else (Color(COL_AMBER, 0.95) if _blocking else Color(0.86, 0.90, 0.84, 0.88))
		var a := 1.0 if (_stamina_frac < 0.98 or _blocking) else 0.5
		ci.draw_rect(Rect2(c.x - bw * 0.5 - 1.0, by - 1.0, bw + 2.0, 5.0), Color(0, 0, 0, 0.55 * a), true)
		ci.draw_rect(Rect2(c.x - bw * 0.5, by, bw * _stamina_frac, 3.0), Color(fill_col, fill_col.a * a), true)
		if low and fmod(t_now, 0.5) < 0.25:
			_txt(ci, _font_b, Vector2(c.x - 60.0, by + 15.0), "WINDED", 10, Color(COL_RED, 0.9), HORIZONTAL_ALIGNMENT_CENTER, 120.0)
	if not _is_melee:
		return
	# Perfect-parry flash: a crisp ring snapping outward from the crosshair
	if _parry_flash > 0.01:
		var pf := _parry_flash
		ci.draw_arc(c, 18.0 + (1.0 - pf) * 46.0, 0.0, TAU, 48, Color(1.0, 0.95, 0.80, 0.85 * pf), 2.0 + 2.0 * pf, true)
	# Context cue: counter > stomp > limb readout
	var cue := ""
	var key := ""
	var cue_col := COL_TEXT
	var pulse := 1.0
	if _can_counter:
		cue = "COUNTER"
		key = "LMB"
		cue_col = Color(1.0, 0.80, 0.26)
		pulse = 0.72 + 0.28 * sin(t_now * 18.0)
	elif _can_stomp:
		cue = "STOMP"
		key = "V"
		cue_col = COL_AMBER
		pulse = 0.65 + 0.35 * sin(t_now * 10.0)
	elif _melee_focus and _melee_zone != "":
		cue = _melee_zone
		cue_col = Color(0.96, 0.96, 0.92)
		pulse = 0.9
	if cue != "":
		var cy := c.y - 34.0
		var fs := 14 if key != "" else 11
		var tw := _tw(_font_b, cue, fs)
		var kw := (_tw(_font_b, key, 11) + 14.0) if key != "" else 0.0
		var total := tw + (kw + 6.0 if key != "" else 0.0)
		var x0 := c.x - total * 0.5
		_txt(ci, _font_b, Vector2(x0 + 1.0, cy + 1.0), cue, fs, Color(0, 0, 0, 0.6 * pulse))
		_txt(ci, _font_b, Vector2(x0, cy), cue, fs, Color(cue_col, pulse))
		if key != "":
			_keycap(ci, Vector2(x0 + tw + 6.0, cy - 5.0), key, 11, cue_col)


## The reticle layer is rebuilt only when something it draws changed, or every frame while one of its
## time-animated elements (damage arcs, popups, splatter, grab/counter/stomp pulses, blinking hints) is up.
## A 0.25 s safety repaint covers any input the signature does not track.
func _queue_reticle_redraw_if_dirty(delta: float) -> void:
	if not _reticle.visible:
		return
	var animated := not _dmg_arcs.is_empty() or not _popups.is_empty() or _blood_splash > 0.01 or _grab >= 0.0 		or _parry_flash > 0.01 or _can_counter or _can_stomp or _melee_charge > 0.01 or (_is_melee and _stamina_frac < 0.98) 		or (not _is_melee and not _reloading and _mag <= 0)
	_reticle_safety -= delta
	var rs := hash([_reticle.size, snappedf(_ads, 0.01), snappedf(_sprint, 0.02), snappedf(_scope, 0.01), _reloading,
		snappedf(_reload_frac, 0.005), snappedf(_spread_px, 0.25), _is_melee, _melee_focus, _melee_zone, _shotgun,
		_blocking, _mag, _reserve, _mag_size, _prompt, _prompt_detail, show_crosshair, immersive_hud, show_ads_reticle, raw_footage_hud,
		snappedf(_lean, 0.05), _points, (_aim_px * 2.0).round() if _aim_px.is_finite() else Vector2.ZERO])
	if animated or rs != _reticle_sig or _reticle_safety <= 0.0:
		_reticle_sig = rs
		_reticle_safety = 0.25
		_reticle.queue_redraw()


## Where the aimed barrel lands on the reticle layer. The 3D frame is drawn through bodycam_post.gdshader, which samples
## the scene at barrel_distort(screen uv): the on-screen position of a scene point is the inverse of that mapping
## (solved by fixed-point iteration, exact to < 0.01 px in 6 steps for the lens strengths in use).
func _project_aim_px(player: PlayerBodycam, fisheye: float) -> Vector2:
	if player == null or player.camera == null or _reticle == null:
		return Vector2.INF
	var d := player.camera.global_transform.basis.inverse() * (-player._aim_basis().z)
	if d.z > -0.05:
		return Vector2.INF
	var sz := _reticle.size
	var th := tan(deg_to_rad(player.camera.fov) * 0.5)
	# Scene-texture position in the shader's p = uv * 2 - 1 space (y down)
	var ps := Vector2((d.x / -d.z) / (th * sz.x / maxf(sz.y, 1.0)), -(d.y / -d.z) / th)
	if ps.length_squared() < 1e-10:
		return sz * 0.5
	var raw_mix := 1.0 if real_bodycam_hud else 0.0
	if post_mat:
		var rm = post_mat.get_shader_parameter("raw_bodycam_mix")
		if rm != null:
			raw_mix = float(rm)
	var kf := fisheye * (1.0 + 0.18 * raw_mix)
	var zoom := 1.0 / (1.0 + kf * 1.98)
	var q := ps / zoom
	for _i in range(6):
		q = ps / (zoom * (1.0 + kf * q.length_squared()))
	return (q * 0.5 + Vector2(0.5, 0.5)) * sz


# ---------------------------------------------------------------------------------------------------------------------
# Sensor & lens state (bodycam_post.gdshader): threat micro-glitches, emulated iris, wet glass, blood aerosol, heat haze
# ---------------------------------------------------------------------------------------------------------------------

func _is_compat_post() -> bool:
	if _compat_post < 0:
		_compat_post = 1 if (OS.has_feature("web") or RenderingServer.get_current_rendering_method() == "gl_compatibility") else 0
	return _compat_post == 1


## Back to calm, clean footage (capture mode, menus, loading screens).
func _zero_sensor_fx() -> void:
	_stress = 0.0
	_stress_raw = 0.0
	_heat = 0.0
	_iris = 1.0
	if post_mat == null:
		return
	post_mat.set_shader_parameter("sensor_stress", 0.0)
	post_mat.set_shader_parameter("iris_gain", 1.0)
	post_mat.set_shader_parameter("lens_wet", 0.0)
	post_mat.set_shader_parameter("blood_mist", 0.0)
	post_mat.set_shader_parameter("heat_haze", 0.0)


## Feeds the sensor / lens uniforms from the live game. Calm exploration rests at neutral: the micro-glitches need a
## threat, the blood a hit, the shimmer a long burst; only the damp-air droplets belong to the place itself.
func _update_sensor_fx(delta: float, player: PlayerBodycam, active: bool, fisheye: float, ctx: Dictionary) -> void:
	if not active or _clean_capture or player == null or post_mat == null:
		if not _sensor_zeroed:
			_sensor_zeroed = true
			_blood_mist = 0.0
			_lens_wet = 0.0
			_zero_sensor_fx()
		return
	_sensor_zeroed = false
	if get_tree().paused:
		# the frame behind the pause menu holds still: no new tears, no shimmer
		post_mat.set_shader_parameter("sensor_stress", 0.0)
		post_mat.set_shader_parameter("heat_haze", 0.0)
		return
	var dt := minf(delta, 0.1)
	# ---- Threat: nearby hunters (polled at 5 Hz), hits, low health, blast shake, campaign ambushes / sputter ----
	_stress_poll -= dt
	if _stress_poll <= 0.0:
		_stress_poll = 0.2
		_stress_raw = _poll_threat(player)
	var hp_frac := clampf(player.health / maxf(player.max_health, 1.0), 0.0, 1.0)
	var s := maxf(_stress_raw, player.hit_glitch * 1.5)
	s = maxf(s, player.damage_flash * 0.7)
	s = maxf(s, clampf((0.30 - hp_frac) / 0.30, 0.0, 1.0) * 0.55)
	s = maxf(s, clampf(player.trauma * 0.9, 0.0, 0.85))
	if player.dead:
		s = 0.0
	_stress = lerpf(_stress, s, 1.0 - exp(-dt * (7.0 if s > _stress else 0.7)))
	post_mat.set_shader_parameter("sensor_stress", _stress if _stress > 0.05 else 0.0)
	_heart_phase = fmod(_heart_phase + dt * lerpf(68.0, 150.0, clampf(_stress, 0.0, 1.0)) / 60.0, 1000.0)

	# ---- Emulated auto-iris ----
	# Compatibility / WebGL2 has no auto-exposure: with the lamp off the sensor lifts its gain over a few seconds (and
	# gets noisier), so switching the lamp back on blows the frame out for a beat until the iris closes. Forward+ adapts
	# physically and only gets the quick dip after a muzzle flash.
	var iris_tgt := 1.22 if (_is_compat_post() and not player.flashlight_on) else 1.0
	if player.exposure_kick > 0.2:
		_iris = minf(_iris, 0.94)
	_iris = lerpf(_iris, iris_tgt, 1.0 - exp(-dt * (0.55 if iris_tgt > _iris else 2.2)))
	post_mat.set_shader_parameter("iris_gain", _iris if absf(_iris - 1.0) > 0.003 else 1.0)

	# ---- Wet glass in damp air ----
	_lens_wet = move_toward(_lens_wet, _lens_wet_target(player, ctx), dt * 0.2)
	post_mat.set_shader_parameter("lens_wet", _lens_wet if _lens_wet > 0.01 else 0.0)

	# ---- Blood aerosol thrown onto the lens by a hit (not by acid) ----
	if not _mist_init:
		_mist_init = true
		_mist_dmg_time = player.last_damage_time
	elif player.last_damage_time != _mist_dmg_time:
		_mist_dmg_time = player.last_damage_time
		if player.slow_timer <= 0.0 and not player.dead:
			_blood_mist = clampf(_blood_mist + 0.42 + player.damage_flash * 0.4, 0.0, 1.0)
			_blood_seed = fmod(_blood_seed + 1.618, 97.0)
	_blood_mist = maxf(0.0, _blood_mist - dt * 0.4)
	post_mat.set_shader_parameter("blood_mist", _blood_mist)
	if _blood_mist > 0.0:
		post_mat.set_shader_parameter("blood_seed", _blood_seed)

	# ---- Barrel heat shimmer: long bursts and the flamethrower ----
	var shots := player.shots_fired
	if _heat_last_shots < 0 or shots < _heat_last_shots:
		_heat_last_shots = shots
	var now_s := Time.get_ticks_msec() * 0.001
	for _i in range(mini(shots - _heat_last_shots, 6)):
		_heat_shots.append(now_s)
	_heat_last_shots = shots
	while not _heat_shots.is_empty() and now_s - _heat_shots[0] > 2.4:
		_heat_shots.pop_front()
	var bh = player.get("_barrel_heat_timer")
	var hot := clampf((float(_heat_shots.size()) - 5.0) / 9.0, 0.0, 1.0) * clampf(float(bh) if bh != null else 0.0, 0.0, 1.0)
	var ff = player.get("_flame_firing_timer")
	if player.current_weapon == 16 and ff != null and float(ff) > 0.0:
		hot = 1.0
	_heat = lerpf(_heat, hot, 1.0 - exp(-dt * (4.0 if hot > _heat else 0.9)))
	if _heat > 0.01 and player.muzzle_flash_rig != null:
		post_mat.set_shader_parameter("heat_haze", _heat)
		post_mat.set_shader_parameter("heat_uv", _post_uv_of(player, player.muzzle_flash_rig.global_position, fisheye))
	else:
		post_mat.set_shader_parameter("heat_haze", 0.0)

	# ---- REC mic meter: master bus peak (web sample playback skips the bus meters, so loud events count too) ----
	var peak_db := maxf(AudioServer.get_bus_peak_volume_left_db(0, 0), AudioServer.get_bus_peak_volume_right_db(0, 0))
	var lvl := clampf((peak_db + 46.0) / 46.0, 0.0, 1.0)
	lvl = maxf(lvl, clampf(player.exposure_kick * 1.7, 0.0, 1.0))
	lvl = maxf(lvl, _stress * 0.3 * _heartbeat_env())
	_rec_level = maxf(lvl, _rec_level - dt * 1.7)


## 0..1: how close the nearest awake hostile is and whether it is coming, plus the campaign's scares.
func _poll_threat(player: PlayerBodycam) -> float:
	var gm = player.game_manager
	if gm == null:
		return 0.0
	var t := 0.0
	var zr = gm.get("zombies_root")
	if zr is Node:
		var pp := player.global_position
		for c in (zr as Node).get_children():
			var z := c as ZombieAI
			if z == null or z.dead:
				continue
			var d := pp.distance_to(z.global_position)
			if d > 9.0:
				continue
			var st := z.state
			if st == ZombieAI.State.DORMANT or st == ZombieAI.State.SPAWNING:
				continue
			var coming := st == ZombieAI.State.CHASE or st == ZombieAI.State.WINDUP or st == ZombieAI.State.STRIKE \
					or st == ZombieAI.State.CHARGE or st == ZombieAI.State.LEAP or st == ZombieAI.State.GRAB
			t = maxf(t, clampf((9.0 - d) / 7.0, 0.0, 1.0) * (1.0 if coming else 0.45))
	var camp = gm.get("campaign")
	if camp != null and is_instance_valid(camp):
		if camp.has_method("sputtering") and bool(camp.call("sputtering")):
			t = maxf(t, 0.5)
		var el = camp.get("elapsed")
		var now_t := float(el) if el != null else 0.0
		for log_name: String in ["ambush_log", "stalker_log"]:
			var lg = camp.get(log_name)
			if lg is Array and not (lg as Array).is_empty():
				var last = (lg as Array)[(lg as Array).size() - 1]
				if last is Dictionary:
					var ev := str((last as Dictionary).get("event", ""))
					var age := now_t - float((last as Dictionary).get("t", -99.0))
					if age >= 0.0 and age < 5.0 and (ev == "fired" or ev == "hunt" or ev == "bodies_dropped"):
						t = maxf(t, 0.75)
	return t


## Droplets on the glass where the air is damp: the underground chapters, the catacomb, boiler and morgue; melting
## flakes outdoors. Dry rooms stay dry.
func _lens_wet_target(player: PlayerBodycam, ctx: Dictionary) -> float:
	if bool(ctx.get("campaign_hud", false)):
		var gm = player.game_manager
		var camp = gm.get("campaign") if gm != null else null
		if camp != null and is_instance_valid(camp) and camp.has_method("chapter"):
			var ch = camp.call("chapter")
			var num := int(ch.call("number")) if (ch != null and ch.has_method("number")) else 0
			match num:
				1, 2, 4:
					return 0.55
				3:
					return 0.42 # cold storage: condensation more than drips
				5:
					return 0.25
		return 0.35
	match str(ctx.get("sector", "")):
		"Catacomb":
			return 0.6
		"Boiler Wing", "Quarantine Morgue":
			return 0.42
		"Courtyard", "Deep Forest", "Sawmill Yard", "Sawmill Shed", "Watchtower":
			return 0.22
	return 0.0


## Operator heartbeat envelope 0..1 (lub-dub) at the current phase.
func _heartbeat_env() -> float:
	var ph := fmod(_heart_phase, 1.0)
	var lub := exp(-pow((ph - 0.04) / 0.045, 2.0))
	var dub := 0.6 * exp(-pow((ph - 0.24) / 0.05, 2.0))
	return clampf(lub + dub, 0.0, 1.0)


## Where a world point lands in the post shader's screen uv (0..1), inverting its barrel distortion.
func _post_uv_of(player: PlayerBodycam, wp: Vector3, fisheye: float) -> Vector2:
	var cam := player.camera
	if cam == null:
		return Vector2(0.62, 0.8)
	var d := cam.global_transform.affine_inverse() * wp
	if d.z > -0.05:
		return Vector2(0.62, 0.8)
	var sz := _reticle.size if _reticle else Vector2(1280.0, 720.0)
	var th := tan(deg_to_rad(cam.fov) * 0.5)
	var ps := Vector2((d.x / -d.z) / (th * sz.x / maxf(sz.y, 1.0)), -(d.y / -d.z) / th)
	var raw_mix := 1.0 if real_bodycam_hud else 0.0
	var rm = post_mat.get_shader_parameter("raw_bodycam_mix")
	if rm != null:
		raw_mix = float(rm)
	var kf := fisheye * (1.0 + 0.18 * raw_mix)
	var zoom := 1.0 / (1.0 + kf * 1.98)
	var q := ps / zoom
	for _i in range(6):
		q = ps / (zoom * (1.0 + kf * q.length_squared()))
	return (q * 0.5 + Vector2(0.5, 0.5)).clamp(Vector2(-0.2, -0.2), Vector2(1.2, 1.2))


func _draw_reticle(ci: CanvasItem) -> void:
	var sz := _reticle.size
	var c := sz * 0.5
	var t_now := Time.get_ticks_msec() * 0.001
	# Crosshair and ADS dot sit on the aimed barrel (free aim, recoil jump, lean), never the bare viewport centre
	var ac := _aim_px if _aim_px.is_finite() else c

	# ---- Crosshair ----
	if show_crosshair and not immersive_hud and _scope < 0.05:
		var alpha := (1.0 - _ads) * lerpf(1.0, 0.35, _sprint) * (0.45 if _reloading else 0.8)
		if alpha > 0.02:
			var sh := Color(0.0, 0.0, 0.0, alpha * 0.6)
			var wc := Color(0.96, 0.96, 0.92, alpha)
			if _is_melee:
				var fc := Color(COL_AMBER, 0.95) if _melee_focus else wc
				ci.draw_circle(c, 2.6, sh)
				ci.draw_circle(c, 1.6, fc)
				if _melee_focus:
					# Brackets close in when a swing will connect
					for sgn: float in [-1.0, 1.0]:
						ci.draw_arc(c, 13.0, (PI if sgn < 0.0 else 0.0) - 0.62, (PI if sgn < 0.0 else 0.0) + 0.62, 10, fc, 1.6, true)
			elif _shotgun:
				ci.draw_arc(ac, _spread_px, 0.0, TAU, 40, sh, 2.6, true)
				ci.draw_arc(ac, _spread_px, 0.0, TAU, 40, Color(wc, alpha * 0.7), 1.2, true)
				ci.draw_circle(ac, 1.4, wc)
			else:
				var g := _spread_px
				for dir: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
					ci.draw_line(ac + dir * g, ac + dir * (g + 7.0), sh, 3.2)
					ci.draw_line(ac + dir * g, ac + dir * (g + 7.0), wc, 1.4)
				ci.draw_circle(ac, 1.2, wc)
	# ---- Optional ADS precision dot: OFF by default for authentic bodycam iron-sight realism;
	# toggleable in Settings > Game ("ADS AIMING DOT"). Its own switch: it no longer depends on the hip CROSSHAIR
	# option or the HUD style. Always hidden for melee and under the sniper scope.
	if show_ads_reticle and not _is_melee and _ads > 0.05 and _scope < 0.05:
		var k := smoothstep(0.05, 1.0, _ads)
		var ads_a := smoothstep(0.05, 0.55, _ads) * lerpf(1.0, 0.35, _sprint) * (0.35 if _reloading else 1.0)
		if ads_a > 0.02:
			# Snap to the pixel grid so the 1 px ticks and the dot edge stay razor sharp at any resolution
			var pc := ac.floor() + Vector2(0.5, 0.5)
			# Red-orange illuminated dot: a dark ring keeps it legible on white snow, the hot core on black interiors
			ci.draw_circle(pc, 4.4, Color(1.0, 0.30, 0.16, 0.16 * ads_a), true, -1.0, true)
			ci.draw_circle(pc, 3.0, Color(0.0, 0.0, 0.0, 0.72 * ads_a), true, -1.0, true)
			ci.draw_circle(pc, 1.75, Color(1.0, 0.36, 0.20, ads_a), true, -1.0, true)
			ci.draw_circle(pc, 0.8, Color(1.0, 0.88, 0.78, ads_a), true, -1.0, true)
			# Four micro ticks that close in from a loose bracket to a 3.5 px gap off the ring as ADS completes
			var gap := 3.0 + lerpf(9.0, 3.5, k)
			var tick_a := 0.45 * ads_a
			for dir: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
				var p0 := pc + dir * gap
				var p1 := pc + dir * (gap + 3.5)
				ci.draw_line(p0, p1, Color(0.0, 0.0, 0.0, tick_a * 0.8), 2.4)
				ci.draw_line(p0, p1, Color(1.0, 0.94, 0.86, tick_a), 1.0)

	# ---- Reload progress ring (raw footage: the hands tell you) ----
	if _reloading and not raw_footage_hud:
		ci.draw_arc(c, 24.0, -PI * 0.5, -PI * 0.5 + TAU, 48, Color(0, 0, 0, 0.35), 3.0, true)
		ci.draw_arc(c, 24.0, -PI * 0.5, -PI * 0.5 + TAU * _reload_frac, 48, Color(COL_TEXT, 0.9), 2.0, true)
	# ---- Heavy melee charge ring ----
	if _melee_charge > 0.01:
		var full := _melee_charge >= 1.0
		var cc := Color(1.0, 1.0, 0.92, 0.95) if (full and fmod(t_now, 0.16) < 0.08) else Color(COL_AMBER, 0.95)
		ci.draw_arc(c, 20.0, -PI * 0.5, -PI * 0.5 + TAU, 40, Color(0, 0, 0, 0.35), 4.0, true)
		ci.draw_arc(c, 20.0, -PI * 0.5, -PI * 0.5 + TAU * _melee_charge, 40, cc, 2.6, true)
	_draw_melee_cues(ci, c, t_now)

	# ---- Incoming damage direction ----
	for arc in _dmg_arcs:
		var loc := _cam_xf.basis.inverse() * ((arc["pos"] as Vector3) - _cam_xf.origin)
		var ang := atan2(loc.x, -loc.z) - PI * 0.5
		var fade := clampf(1.0 - float(arc["t"]) / 1.6, 0.0, 1.0)
		var rad := 96.0 + (1.0 - fade) * 10.0
		ci.draw_arc(c, rad, ang - 0.30, ang + 0.30, 16, Color(0.0, 0.0, 0.0, 0.5 * fade), 9.0, true)
		ci.draw_arc(c, rad, ang - 0.28, ang + 0.28, 16, Color(0.98, 0.20, 0.14, 0.92 * fade), 5.0, true)

	# ---- Score popups: rise from the bottom-right PTS readout (immersive mode keeps them by the crosshair) ----
	var pop_right := sz.x - MARGIN - 110.0
	var py := _points_baseline(sz.y) - 4.0
	if immersive_hud:
		pop_right = c.x + 260.0
		py = c.y + 40.0
	for i in range(0 if raw_footage_hud else _popups.size()):
		var pp: Dictionary = _popups[i]
		var age := float(pp["age"])
		var al := clampf(1.0 - (age - 0.9) / 0.6, 0.0, 1.0) * clampf(age / 0.06, 0.0, 1.0)
		var rise := (1.0 - exp(-age * 7.0)) * 16.0
		var pop := 1.0 + 0.25 * exp(-age * 14.0)
		var pc: Color = pp["col"]
		var fs := int(round(13.0 * pop))
		var ptxt := str(pp["text"])
		_txt(ci, _font_b, Vector2(pop_right - _tw(_font_b, ptxt, fs), py - float(i) * 18.0 - rise), ptxt, fs, Color(pc, al))

	# ---- Lean edge chevrons ----
	if absf(_lean) > 0.15 and not immersive_hud and not raw_footage_hud:
		var lk := clampf((absf(_lean) - 0.15) / 0.65, 0.0, 1.0)
		var side := signf(_lean)
		var ex := (sz.x - 30.0) if side > 0.0 else 30.0
		var la := 0.22 + 0.5 * lk
		for k in range(2):
			var ox := ex - side * float(k) * 9.0
			var tip := Vector2(ox, c.y)
			var pts := PackedVector2Array([tip + Vector2(-side * 8.0, -13.0), tip, tip + Vector2(-side * 8.0, 13.0)])
			var ca := la * (1.0 if k == 0 else 0.55)
			ci.draw_polyline(pts, Color(0.0, 0.0, 0.0, ca * 0.6), 4.0, true)
			ci.draw_polyline(pts, Color(1.0, 0.90, 0.70, ca), 2.0, true)
		var lt := "LEAN"
		var ltw := _tw(_font_wide, lt, 9)
		_txt(ci, _font_wide, Vector2(ex - ltw * 0.5 - side * 4.0, c.y + 30.0), lt, 9, Color(1.0, 0.90, 0.70, la * 0.8))

	# ---- Contextual hints under the crosshair ----
	var hint := ""
	var hint_col := COL_AMBER
	if _grab >= 0.0:
		var gw := 190.0
		var gy := c.y + 64.0
		_txt(ci, _font_b, Vector2(c.x - 200.0, gy), "GRABBED — MASH", 15, Color(COL_RED, 0.95 if fmod(t_now, 0.3) < 0.2 else 0.7), HORIZONTAL_ALIGNMENT_RIGHT, 284.0)
		_keycap(ci, Vector2(c.x + 92.0, gy - 5.0), "V", 13, COL_RED)
		ci.draw_rect(Rect2(c.x - gw * 0.5, gy + 12.0, gw, 6.0), Color(0, 0, 0, 0.6), true)
		ci.draw_rect(Rect2(c.x - gw * 0.5, gy + 12.0, gw * clampf(_grab, 0.0, 1.0), 6.0), Color(COL_RED, 0.95), true)
	elif not _is_melee and not _reloading and not raw_footage_hud:
		if _mag <= 0 and _reserve > 0:
			hint = "RELOAD"
		elif _mag <= 0 and _reserve <= 0:
			hint = "NO AMMO"
			hint_col = COL_RED
		elif float(_mag) <= float(_mag_size) * 0.25 and _mag_size > 2:
			hint = "LOW AMMO"
	if hint != "":
		var hy := c.y + 58.0
		var blink := 0.95 if (hint == "LOW AMMO" or fmod(t_now, 0.7) < 0.5) else 0.5
		var hw := _tw(_font_b, hint, 13)
		if hint == "RELOAD":
			var kc := _keycap(ci, Vector2(c.x - (hw + 30.0) * 0.5, hy - 5.0), "R", 12)
			_txt(ci, _font_b, Vector2(c.x - (hw + 30.0) * 0.5 + kc + 8.0, hy), hint, 13, Color(hint_col, blink))
		else:
			_txt(ci, _font_b, Vector2(c.x - hw * 0.5, hy), hint, 13, Color(hint_col, blink * (0.7 if hint == "LOW AMMO" else 1.0)))

	# ---- Interaction prompt: centre-bottom dark-glass pill, [E] keycap, affordability colour ----
	if _prompt != "" and _grab < 0.0:
		var txt := _prompt
		var has_key := txt.begins_with("[E] ")
		if has_key:
			txt = txt.substr(4)
		var locked := txt.contains("NEEDED") or txt.contains("FIRST]")
		var price := ""
		var pa := txt.rfind("(")
		if pa > 0 and txt.ends_with(")") and txt.contains("PTS"):
			price = txt.substr(pa + 1, txt.length() - pa - 2).replace(" NEEDED", "")
			txt = txt.substr(0, pa).strip_edges()
		var acc := Color(0.86, 0.30, 0.26) if locked else COL_AMBER
		var main_w := _tw(_font_b, txt, 15)
		var price_w := (_tw(_font_c, price, 15) + 26.0) if price != "" else 0.0
		var key_w := (_keycap_w("E", 13) + 12.0) if (has_key and not TouchControls.active) else 0.0
		var total := key_w + main_w + price_w + 40.0
		var y := clampf(sz.y * 0.70, c.y + 96.0, sz.y - 190.0)
		var r := Rect2(c.x - total * 0.5, y - 17.0, total, 34.0)
		ci.draw_style_box(_sb_pill_locked if locked else _sb_pill, r)
		var tx := r.position.x + 18.0
		if has_key:
			_keycap(ci, Vector2(tx, y), "E", 13, acc)
			tx += key_w
		_txt(ci, _font_b, Vector2(tx, y + 5.0), txt, 15, Color(0.86, 0.80, 0.78, 0.82) if locked else Color(1.0, 0.99, 0.96, 0.98))
		if price != "":
			var sep_x := tx + main_w + 12.0
			ci.draw_rect(Rect2(sep_x, y - 8.0, 1.0, 16.0), Color(1, 1, 1, 0.16), true)
			_txt(ci, _font_c, Vector2(sep_x + 12.0, y + 5.0), price, 15, Color(acc, 0.98))
		if _prompt_detail != "":
			var dw := minf(_tw(_font, _prompt_detail, 11) + 28.0, 640.0)
			ci.draw_style_box(_sb_glass, Rect2(c.x - dw * 0.5, y + 21.0, dw, 20.0))
			_txt(ci, _font, Vector2(c.x - 310.0, y + 35.0), _prompt_detail, 11, Color(0.82, 0.86, 0.84, 0.96), HORIZONTAL_ALIGNMENT_CENTER, 620.0)

func _draw_banners(ci: CanvasItem) -> void:
	var sz := _banners.size
	var cx := sz.x * 0.5
	# ---- Finale first: multi-phase boss bar + evac countdown under the compass (toasts stack below it) ----
	var ty := 80.0
	if _boss_frac >= 0.0 or _evac_t >= 0.0:
		ty = _draw_finale(ci, sz) + 24.0
	# ---- Toast stack ----
	for t in _toasts:
		var age := float(t["age"])
		var dur := float(t["dur"])
		var al := clampf(age / 0.15, 0.0, 1.0) * clampf((dur - age) / 0.5, 0.0, 1.0)
		var txt := str(t["text"])
		var tw := _tw(_font_b, txt, 13)
		# A long toast (intel log lines) would run under the contract card / camera stamp: drop it below them
		if tw > sz.x - 760.0 and ty < 132.0:
			ty = 132.0
		var r := Rect2(cx - tw * 0.5 - 16.0, ty - 15.0, tw + 32.0, 22.0)
		var good := bool(t.get("good", false))
		ci.draw_rect(r, Color(0.02, 0.06, 0.035, 0.78 * al) if good else Color(0.015, 0.018, 0.022, 0.64 * al), true)
		ci.draw_rect(r, Color(1, 1, 1, 0.06 * al), false, 1.0)
		ci.draw_rect(Rect2(r.position.x, r.position.y, 3.0, r.size.y), Color(COL_GREEN if good else COL_AMBER, 0.92 * al), true)
		_txt(ci, _font_b, Vector2(cx - tw * 0.5, ty), txt, 13, Color(COL_GREEN, al) if good else Color(0.96, 0.92, 0.80, al))
		ty += 26.0
	# ---- Wave banner ----
	if _banner_age < _banner_dur and _banner_title != "":
		var u := _banner_age / _banner_dur
		var al2 := clampf(_banner_age / 0.25, 0.0, 1.0) * clampf((_banner_dur - _banner_age) / 0.7, 0.0, 1.0)
		var by := maxf(sz.y * 0.27, ty + 70.0)
		var spread := lerpf(0.0, 1.0, 1.0 - exp(-_banner_age * 6.0))
		var tw2 := _tw(_font_b, _banner_title, 44)
		var line_w := (tw2 * 0.5 + 60.0) * spread
		ci.draw_line(Vector2(cx - line_w, by - 46.0), Vector2(cx + line_w, by - 46.0), Color(_banner_col, 0.55 * al2), 1.0)
		ci.draw_line(Vector2(cx - line_w, by + 14.0), Vector2(cx + line_w, by + 14.0), Color(_banner_col, 0.55 * al2), 1.0)
		ci.draw_rect(Rect2(cx - 3.0, by - 49.0, 6.0, 6.0), Color(_banner_col, 0.85 * al2), true)
		_txt(ci, _font_b, Vector2(cx - 500.0, by), _banner_title, 44, Color(_banner_col, al2), HORIZONTAL_ALIGNMENT_CENTER, 1000.0)
		if _banner_sub != "":
			_txt(ci, _font_wide, Vector2(cx - 500.0, by + 38.0), _banner_sub, 13, Color(COL_TEXT, al2 * (0.6 + 0.4 * u)), HORIZONTAL_ALIGNMENT_CENTER, 1000.0)
	# ---- Generator surge flash ----
	if _surge_t >= 0.0:
		var su := clampf(_surge_t / _surge_dur, 0.0, 1.0)
		var fl := (1.0 - su / 0.12) if su < 0.12 else (0.22 * (1.0 - su) * absf(sin(_surge_t * 37.0)))
		if fl > 0.003:
			ci.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.86, 0.92, 1.0, clampf(fl, 0.0, 1.0) * 0.55), true)
	# ---- Bodycam boot cold-open (drawn last: over everything) ----
	if _boot_t >= 0.0:
		_draw_boot(ci, sz)


## Multi-phase boss bar + evac countdown. Returns the bottom y of what it drew.
func _draw_finale(ci: CanvasItem, sz: Vector2) -> float:
	var cx := sz.x * 0.5
	var bw := clampf(sz.x * 0.36, 380.0, 600.0)
	var bx := cx - bw * 0.5
	var y := 68.0
	var t_now := float(Time.get_ticks_msec()) * 0.001
	if _boss_frac >= 0.0:
		var p2 := _boss_phase >= 2
		var accent := Color(1.0, 0.40, 0.16) if p2 else Color(0.90, 0.22, 0.17)
		var has_wp := _boss_wp_frac >= 0.0 and _boss_wp_label != ""
		var bh := 62.0 + (20.0 if has_wp else 0.0)
		var back := Rect2(bx - 16.0, y, bw + 32.0, bh)
		ci.draw_style_box(_sb_glass, back)
		ci.draw_rect(Rect2(back.position.x, back.position.y, back.size.x, 1.0), Color(accent, 0.75), true)
		# Row 1: NAME  [+N]  .......  [PHASE]
		var ny := y + 19.0
		var name_s := (_boss_name if _boss_name != "" else "WARDEN JUGGERNAUT").to_upper()
		_txt(ci, _font_wide, Vector2(bx, ny), name_s, 14, Color(0.98, 0.96, 0.92, 0.98))
		var nx := bx + _tw(_font_wide, name_s, 14) + 8.0
		if _boss_extra > 0:
			_pill(ci, Vector2(nx, ny - 13.0), "+%d" % _boss_extra, Color(0.95, 0.36, 0.30), 9)
		if p2:
			var pulse := 0.5 + 0.5 * absf(sin(t_now * 4.5))
			var ptxt := "PHASE II  ·  OVERDRIVE"
			var pw := _tw(_font_wide, ptxt, 10) + 18.0
			var pr := Rect2(bx + bw - pw, ny - 14.0, pw, 18.0)
			ci.draw_rect(pr.grow(2.0 + 2.0 * pulse), Color(accent, 0.12 * pulse), true)
			ci.draw_rect(pr, Color(accent, 0.55 + 0.35 * pulse), true)
			_txt(ci, _font_wide, Vector2(pr.position.x, ny - 1.0), ptxt, 10, Color(1.0, 0.97, 0.92), HORIZONTAL_ALIGNMENT_CENTER, pw)
		else:
			var ptxt1 := "PHASE I"
			_txt(ci, _font_wide, Vector2(bx + bw - _tw(_font_wide, ptxt1, 10), ny - 1.0), ptxt1, 10, Color(COL_DIM, 0.85))
		# Row 2: health bar with damage-drain ghost and the phase-2 notch
		var bar_y := y + 28.0
		var bar_h := 8.0
		ci.draw_rect(Rect2(bx - 1.0, bar_y - 1.0, bw + 2.0, bar_h + 2.0), Color(0.0, 0.0, 0.0, 0.62), true)
		ci.draw_rect(Rect2(bx, bar_y, bw * clampf(_boss_ghost, 0.0, 1.0), bar_h), Color(1.0, 0.88, 0.66, 0.78), true)
		ci.draw_rect(Rect2(bx, bar_y, bw * clampf(_boss_frac, 0.0, 1.0), bar_h), Color(accent, 0.96), true)
		ci.draw_rect(Rect2(bx, bar_y, bw * clampf(_boss_frac, 0.0, 1.0), 2.0), Color(1.0, 0.80, 0.70, 0.35), true)
		for k in range(1, 20):
			if k == 10:
				continue
			var tx := bx + bw * float(k) / 20.0
			ci.draw_line(Vector2(tx, bar_y), Vector2(tx, bar_y + bar_h), Color(0.0, 0.0, 0.0, 0.32), 1.0)
		var nxp := bx + bw * 0.5
		var notch_c := Color(1.0, 1.0, 1.0, 0.35) if p2 else Color(1.0, 0.95, 0.85, 0.95)
		ci.draw_line(Vector2(nxp, bar_y - 4.0), Vector2(nxp, bar_y + bar_h + 4.0), Color(0.0, 0.0, 0.0, 0.7), 3.0)
		ci.draw_line(Vector2(nxp, bar_y - 4.0), Vector2(nxp, bar_y + bar_h + 4.0), notch_c, 1.5)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(nxp - 4.0, bar_y - 8.0), Vector2(nxp + 4.0, bar_y - 8.0), Vector2(nxp, bar_y - 3.0)]), notch_c)
		ci.draw_rect(Rect2(bx - 1.0, bar_y - 1.0, bw + 2.0, bar_h + 2.0), Color(accent, 0.45), false, 1.0)
		# Row 3: subtitle  .......  pct
		var sy := bar_y + bar_h + 16.0
		if _boss_subtitle != "":
			_txt(ci, _font_wide, Vector2(bx, sy), _boss_subtitle, 9, Color(COL_DIM, 0.92))
		var pct_s := ("%d%%" % int(ceil(_boss_frac * 100.0))) if _boss_frac > 0.0 else "DOWN"
		_txt(ci, _font_b, Vector2(bx + bw - 80.0, sy), pct_s, 11, Color(COL_TEXT, 0.9), HORIZONTAL_ALIGNMENT_RIGHT, 80.0)
		# Row 4: destructible weak point sub-bar
		if has_wp:
			var wy := sy + 18.0
			var teal := Color(0.36, 0.92, 0.86)
			var wl := "WEAKPOINT: " + _boss_wp_label
			var broke := _boss_wp_frac <= 0.0
			var lc := Color(0.95, 0.36, 0.30, 0.9) if broke else Color(teal, 0.95)
			_txt(ci, _font_wide, Vector2(bx, wy), wl, 9, lc)
			var wx0 := bx + _tw(_font_wide, wl, 9) + 12.0
			var wx1 := bx + bw
			if broke:
				var flash := _wp_rupture_t > 0.0 and fmod(t_now, 0.16) < 0.09
				var rt := "RUPTURED!" if _wp_rupture_t > 0.0 else "RUPTURED"
				var rc := Color(1.0, 1.0, 1.0, 1.0) if flash else Color(1.0, 0.30, 0.22, 0.95 if _wp_rupture_t > 0.0 else 0.7)
				if _wp_rupture_t > 0.0:
					ci.draw_rect(Rect2(wx0, wy - 10.0, wx1 - wx0, 13.0), Color(1.0, 0.25, 0.18, 0.18 if flash else 0.08), true)
				_txt(ci, _font_wide, Vector2(wx0, wy), rt, 10 if _wp_rupture_t > 0.0 else 9, rc, HORIZONTAL_ALIGNMENT_CENTER, wx1 - wx0)
			else:
				ci.draw_rect(Rect2(wx0, wy - 5.0, wx1 - wx0, 3.0), Color(0.0, 0.0, 0.0, 0.6), true)
				ci.draw_rect(Rect2(wx0, wy - 5.0, (wx1 - wx0) * clampf(_boss_wp_frac, 0.0, 1.0), 3.0), Color(teal, 0.92), true)
		y = back.end.y
	if _evac_t >= 0.0:
		var ey := y + 30.0
		var secs := int(ceil(_evac_t))
		var urgent := _evac_t <= 10.0 and _evac_t > 0.0
		var pulse2 := 0.65 + 0.35 * absf(sin(t_now * 6.0)) if urgent else 1.0
		var col := (COL_RED if urgent else COL_AMBER)
		var evac_s := "EVAC  T-%02d:%02d" % [int(secs / 60.0), secs % 60]
		var ew := _tw(_font_c, evac_s, 20)
		ci.draw_style_box(_sb_glass, Rect2(cx - ew * 0.5 - 14.0, ey - 19.0, ew + 28.0, 26.0))
		ci.draw_rect(Rect2(cx - ew * 0.5 - 14.0, ey - 19.0, 3.0, 26.0), Color(col, 0.9), true)
		_txt(ci, _font_c, Vector2(cx - ew * 0.5, ey), evac_s, 20, Color(col, pulse2))
		y = ey + 8.0
		if _evac_msg != "":
			_txt(ci, _font_wide, Vector2(cx - 400.0, ey + 21.0), _evac_msg, 11, Color(COL_TEXT, 0.85), HORIZONTAL_ALIGNMENT_CENTER, 800.0)
			y = ey + 26.0
	return y


func _draw_boot(ci: CanvasItem, sz: Vector2) -> void:
	var t := _boot_t
	var w := sz.x
	var h := sz.y
	# Sensor black that lifts quickly so the player sees the room by ~0.6s while the overlay text finishes
	var black := 1.0 - smoothstep(0.30, 1.05, t)
	if black > 0.002:
		ci.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.0, 0.0, 0.0, black), true)
	# CRT-style power-on bar: a bright line that opens vertically
	if t < 0.42:
		var open := clampf(t / 0.32, 0.0, 1.0)
		var bar_h := lerpf(2.0, h, open * open)
		var bar_a := (1.0 - open) * 0.65 + 0.08
		ci.draw_rect(Rect2(0.0, h * 0.5 - bar_h * 0.5, w, bar_h), Color(0.80, 0.90, 0.86, bar_a * (0.35 if open > 0.15 else 1.0)), true)
	var text_a := clampf(t / 0.12, 0.0, 1.0) * (1.0 - smoothstep(1.55, BOOT_DUR, t))
	if text_a <= 0.003:
		return
	var green := Color(0.62, 0.96, 0.70, text_a)
	var dim := Color(0.62, 0.70, 0.66, text_a * 0.85)
	var x0 := MARGIN + 12.0
	var y0 := h * 0.36
	# Viewfinder corner brackets
	var m := 26.0
	var L := 46.0
	var bc := Color(0.86, 0.92, 0.88, text_a * 0.75)
	for corner in [Vector2(m, m), Vector2(w - m, m), Vector2(m, h - m), Vector2(w - m, h - m)]:
		var sx := 1.0 if corner.x < w * 0.5 else -1.0
		var sy := 1.0 if corner.y < h * 0.5 else -1.0
		ci.draw_line(corner, corner + Vector2(L * sx, 0.0), bc, 2.0)
		ci.draw_line(corner, corner + Vector2(0.0, L * sy), bc, 2.0)
	# Typed header line
	var typed := clampf((t - 0.10) / 0.70, 0.0, 1.0)
	var story := GameManager.boot_mode == "campaign"
	var line := CAMPAIGN_BOOT_LINE if story else BOOT_LINE
	var head := line.substr(0, int(round(float(line.length()) * typed)))
	var caret := "_" if fmod(t, 0.24) < 0.12 and typed < 1.0 else ""
	_txt(ci, _font_b, Vector2(x0, y0), head + caret, 20, green)
	# Diagnostics that tick in under it
	var diags := [
		["SENSOR  1/2.8\" CMOS", "OK"],
		["IR-CUT FILTER", "NIGHT"],
		["STORAGE  64GB", "REC"],
		["EVIDENCE CHAIN  SHA-256", "SEALED"],
		["UPLINK  LTE-B14", "NO CARRIER" if story else "3 BARS"],
	]
	for i in range(diags.size()):
		var t_in := 0.35 + float(i) * 0.12
		if t < t_in:
			break
		var a := clampf((t - t_in) / 0.1, 0.0, 1.0)
		var row_y := y0 + 30.0 + float(i) * 19.0
		_txt(ci, _font, Vector2(x0, row_y), str(diags[i][0]), 13, Color(dim, dim.a * a))
		_txt(ci, _font_b, Vector2(x0 + 250.0, row_y), str(diags[i][1]), 13, Color(green, green.a * a))
	# Progress bar + blinking REC dot
	var prog := clampf((t - 0.25) / 0.95, 0.0, 1.0)
	var py := y0 + 30.0 + 5.0 * 19.0 + 8.0
	ci.draw_rect(Rect2(x0, py, 320.0, 4.0), Color(0.0, 0.0, 0.0, 0.55 * text_a), true)
	ci.draw_rect(Rect2(x0, py, 320.0 * prog, 4.0), green, true)
	_txt(ci, _font_b, Vector2(x0 + 330.0, py + 6.0), "SIGNAL LOCKED" if prog >= 1.0 else "%d%%" % int(prog * 100.0), 12, green)
	if fmod(t, 0.6) < 0.36:
		ci.draw_circle(Vector2(w - MARGIN - 70.0, MARGIN + 46.0), 6.0, Color(1.0, 0.18, 0.12, text_a))
		_txt(ci, _font_b, Vector2(w - MARGIN - 58.0, MARGIN + 51.0), "REC", 14, Color(1.0, 0.86, 0.84, text_a))



# ---------------------------------------------------------------------------------------------------------------------
# Report Feedback modal (ESC menu) + live-recording badge
# ---------------------------------------------------------------------------------------------------------------------

func _fb_input_style() -> StyleBoxFlat:
	return _box(Color(0.02, 0.025, 0.03, 0.96), Color(0.30, 0.35, 0.37, 0.9), 1, 10.0, 2)


func _build_feedback_overlay() -> void:
	feedback_panel = ColorRect.new()
	feedback_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	(feedback_panel as ColorRect).color = Color(0.010, 0.012, 0.016, 0.84)
	feedback_panel.visible = false

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -460
	card.offset_top = -292
	card.offset_right = 460
	card.offset_bottom = 292
	card.add_theme_stylebox_override("panel", _make_card_style(Color(0.95, 0.27, 0.21, 0.92)))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(_label("REPORT FEEDBACK", 22, Color(0.95, 0.90, 0.72), true))
	var hsp := Control.new()
	hsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hsp)
	for tname in ["NEW REPORT", "TICKETS"]:
		var tb := Button.new()
		tb.text = tname
		tb.toggle_mode = true
		tb.custom_minimum_size = Vector2(150, 32)
		_style_button(tb, false, 13)
		_style_chip(tb)
		var cap_t: String = tname
		tb.pressed.connect(func():
			show_feedback_tab(cap_t)
			if cap_t == "TICKETS":
				emit_signal("feedback_action", "refresh", null))
		head.add_child(tb)
		_fb_tab_btns[tname] = tb
	vb.add_child(head)
	vb.add_child(_rule())

	var body := Control.new()
	body.custom_minimum_size = Vector2(880, 392)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL

	# ---- NEW REPORT ----
	var nr := VBoxContainer.new()
	nr.set_anchors_preset(Control.PRESET_FULL_RECT)
	nr.add_theme_constant_override("separation", 6)
	nr.add_child(_label("CATEGORY", 11, COL_DIM, true))
	var cats := HBoxContainer.new()
	cats.add_theme_constant_override("separation", 6)
	for cname in ["BUG", "BALANCE", "ANIMATION", "MAP", "OTHER"]:
		var cb := Button.new()
		cb.text = cname
		cb.toggle_mode = true
		cb.custom_minimum_size = Vector2(120, 30)
		_style_button(cb, false, 12)
		_style_chip(cb)
		var cap_c: String = cname
		cb.pressed.connect(func(): _fb_select_category(cap_c))
		cats.add_child(cb)
		_fb_cat_btns[cname] = cb
	nr.add_child(cats)
	nr.add_child(_label("DESCRIPTION", 11, COL_DIM, true))
	_fb_desc = TextEdit.new()
	_fb_desc.placeholder_text = "Describe what happened, what felt off, or steps to reproduce..."
	_fb_desc.custom_minimum_size = Vector2(860, 82)
	_fb_desc.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_fb_desc.add_theme_stylebox_override("normal", _fb_input_style())
	var foc := _fb_input_style()
	foc.border_color = COL_AMBER
	_fb_desc.add_theme_stylebox_override("focus", foc)
	_fb_desc.add_theme_color_override("font_color", COL_TEXT)
	_fb_desc.add_theme_color_override("font_placeholder_color", Color(COL_DIM, 0.7))
	_fb_desc.add_theme_color_override("caret_color", COL_AMBER)
	_fb_desc.add_theme_font_size_override("font_size", 14)
	nr.add_child(_fb_desc)

	nr.add_child(_label("ATTACH MEDIA", 11, COL_DIM, true))
	var media_row := HBoxContainer.new()
	media_row.add_theme_constant_override("separation", 6)
	var web_build := OS.has_feature("web")
	for spec in [["SCREENSHOT", "screenshot", 0], ["CLIP 10s", "clip", 10], ["CLIP 20s", "clip", 20], ["CLIP 30s", "clip", 30], ["● LIVE RECORD", "live_record", 0]]:
		if web_build and spec[1] == "clip":
			# Web has no passive replay buffer (its readbacks stall the browser), so one disabled note replaces the 3 clip buttons
			if int(spec[2]) != 10:
				continue
			var off_b := Button.new()
			off_b.text = "REPLAY OFF (WEB 60FPS)"
			off_b.tooltip_text = "Use Screenshot or Live Record on Web for smooth 60 FPS"
			off_b.custom_minimum_size = Vector2(240, 32)
			_style_button(off_b, false, 12)
			off_b.disabled = true
			off_b.focus_mode = Control.FOCUS_NONE
			media_row.add_child(off_b)
			continue
		var mb := Button.new()
		mb.text = str(spec[0])
		mb.custom_minimum_size = Vector2(150 if spec[1] != "live_record" else 190, 32)
		_style_button(mb, spec[1] == "live_record", 12)
		var cap_a: String = spec[1]
		var cap_v: int = spec[2]
		mb.pressed.connect(func(): emit_signal("feedback_action", cap_a, cap_v))
		media_row.add_child(mb)
		if cap_a == "live_record":
			_fb_live_btn = mb
			mb.add_theme_color_override("font_color", Color(1.0, 0.45, 0.38))
	nr.add_child(media_row)

	var prev := HBoxContainer.new()
	prev.add_theme_constant_override("separation", 12)
	var thumb_frame := PanelContainer.new()
	thumb_frame.add_theme_stylebox_override("panel", _box(Color(0.0, 0.0, 0.0, 0.9), Color(0.30, 0.35, 0.37, 0.9), 1, 2.0, 2))
	_fb_thumb = TextureRect.new()
	_fb_thumb.custom_minimum_size = Vector2(224, 126)
	_fb_thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fb_thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	thumb_frame.add_child(_fb_thumb)
	_fb_thumb_lbl = _label("NO MEDIA", 12, COL_DIM, true)
	_fb_thumb_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fb_thumb_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fb_thumb_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb_frame.add_child(_fb_thumb_lbl)
	prev.add_child(thumb_frame)
	var pinfo := VBoxContainer.new()
	pinfo.add_theme_constant_override("separation", 8)
	pinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fb_badge = _label("NO MEDIA ATTACHED", 13, COL_TEXT, true)
	_fb_badge.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pinfo.add_child(_fb_badge)
	_fb_remove_btn = Button.new()
	_fb_remove_btn.text = "×  REMOVE"
	_fb_remove_btn.custom_minimum_size = Vector2(120, 28)
	_fb_remove_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_style_button(_fb_remove_btn, false, 12)
	_fb_remove_btn.disabled = true
	_fb_remove_btn.pressed.connect(func(): emit_signal("feedback_action", "remove_media", null))
	pinfo.add_child(_fb_remove_btn)
	pinfo.add_child(_label("DEBUG METADATA  (AUTO-CAPTURED WITH EVERY TICKET)", 11, COL_DIM, true))
	_fb_meta = _label("", 12, COL_GREEN)
	_fb_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pinfo.add_child(_fb_meta)
	prev.add_child(pinfo)
	nr.add_child(prev)
	body.add_child(nr)
	_fb_tabs["NEW REPORT"] = nr

	# ---- TICKETS ----
	var tk := VBoxContainer.new()
	tk.set_anchors_preset(Control.PRESET_FULL_RECT)
	tk.add_theme_constant_override("separation", 6)
	_fb_db_lbl = _label("", 11, COL_DIM)
	_fb_db_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tk.add_child(_fb_db_lbl)
	var srv := HBoxContainer.new()
	srv.add_theme_constant_override("separation", 6)
	srv.add_child(_label("SERVER", 11, COL_DIM, true))
	_fb_srv_state = _label("CHECKING...", 12, COL_DIM, true)
	# Sized to its text (the URL box takes the rest); the minimum keeps the box from jumping between short states
	_fb_srv_state.custom_minimum_size = Vector2(220, 0)
	_fb_srv_state.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fb_srv_state.mouse_filter = Control.MOUSE_FILTER_PASS
	srv.add_child(_fb_srv_state)
	_fb_srv_edit = LineEdit.new()
	_fb_srv_edit.placeholder_text = "https://your-tunnel.trycloudflare.com  or  http://127.0.0.1:8788"
	_fb_srv_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fb_srv_edit.custom_minimum_size = Vector2(0, 28)
	_fb_srv_edit.tooltip_text = "Feedback server. Paste a new URL, then SET URL or SYNC NOW (saved for next time)."
	_fb_srv_edit.add_theme_stylebox_override("normal", _fb_input_style())
	var sfoc := _fb_input_style()
	sfoc.border_color = COL_AMBER
	_fb_srv_edit.add_theme_stylebox_override("focus", sfoc)
	_fb_srv_edit.add_theme_color_override("font_color", COL_TEXT)
	_fb_srv_edit.add_theme_color_override("font_placeholder_color", Color(COL_DIM, 0.7))
	_fb_srv_edit.add_theme_color_override("caret_color", COL_AMBER)
	_fb_srv_edit.add_theme_font_size_override("font_size", 12)
	_fb_srv_edit.text_submitted.connect(func(t: String) -> void:
		_fb_srv_edit.release_focus()
		emit_signal("feedback_action", "set_server_url", t))
	srv.add_child(_fb_srv_edit)
	var set_b := Button.new()
	set_b.text = "SET URL"
	set_b.custom_minimum_size = Vector2(88, 28)
	_style_button(set_b, false, 11)
	set_b.pressed.connect(func() -> void:
		_fb_srv_edit.release_focus()
		emit_signal("feedback_action", "set_server_url", _fb_srv_edit.text))
	srv.add_child(set_b)
	var sync_b := Button.new()
	sync_b.text = "⟳  SYNC NOW"
	sync_b.custom_minimum_size = Vector2(118, 28)
	_style_button(sync_b, true, 11)
	sync_b.pressed.connect(func() -> void:
		_fb_srv_edit.release_focus()
		emit_signal("feedback_action", "sync_now", _fb_srv_edit.text))
	srv.add_child(sync_b)
	tk.add_child(srv)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(880, 328)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = false
	_fb_list = VBoxContainer.new()
	_fb_list.mouse_filter = Control.MOUSE_FILTER_PASS
	_fb_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fb_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_fb_list)
	tk.add_child(scroll)
	body.add_child(tk)
	_fb_tabs["TICKETS"] = tk
	vb.add_child(body)
	vb.add_child(_rule())

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	var submit := Button.new()
	submit.text = "SUBMIT TICKET"
	submit.custom_minimum_size = Vector2(180, 40)
	_style_button(submit, true)
	submit.pressed.connect(func():
		emit_signal("feedback_action", "submit", {"category": _fb_category, "description": _fb_desc.text}))
	foot.add_child(submit)
	var back := Button.new()
	back.text = "BACK"
	back.custom_minimum_size = Vector2(100, 40)
	_style_button(back)
	back.pressed.connect(func(): emit_signal("feedback_action", "back", null))
	foot.add_child(back)
	var resume := Button.new()
	resume.text = "RESUME  [ESC]"
	resume.custom_minimum_size = Vector2(150, 40)
	_style_button(resume)
	resume.pressed.connect(func(): emit_signal("feedback_closed"))
	foot.add_child(resume)
	_fb_status = _label("", 12, COL_GREEN)
	_fb_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fb_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fb_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	foot.add_child(_fb_status)
	vb.add_child(foot)

	card.add_child(vb)
	feedback_panel.add_child(card)
	# Confirmation pill anchored safely near the bottom so it never clips off shorter laptop viewports
	_fb_flash = PanelContainer.new()
	_fb_flash.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_fb_flash.offset_left = 120
	_fb_flash.offset_right = -120
	_fb_flash.offset_top = -44
	_fb_flash.offset_bottom = -12
	_fb_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fb_flash_lbl = _label("", 14, COL_GREEN, true)
	_fb_flash_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fb_flash_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fb_flash_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_fb_flash_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fb_flash.add_child(_fb_flash_lbl)
	_fb_flash.visible = false
	feedback_panel.add_child(_fb_flash)
	add_child(feedback_panel)
	_fb_select_category("BUG")
	show_feedback_tab("NEW REPORT")


## Toggle chips (category / tab): the selected one is a solid amber pill with dark text, impossible to miss
func _style_chip(b: Button) -> void:
	var dark := Color(0.07, 0.055, 0.03)
	b.add_theme_stylebox_override("pressed", _box(Color(COL_AMBER, 0.94), Color(1.0, 0.90, 0.62), 2, 9.0))
	b.add_theme_stylebox_override("hover_pressed", _box(Color(COL_AMBER.lightened(0.10), 0.98), Color(1.0, 0.95, 0.80), 2, 9.0))
	b.add_theme_color_override("font_pressed_color", dark)
	b.add_theme_color_override("font_hover_pressed_color", dark)


## Green (ok) or red confirmation pill across the top of the Report Feedback card, fading after a few seconds
func feedback_flash(msg: String, ok := true) -> void:
	if _fb_flash == null:
		return
	var col := COL_GREEN if ok else COL_RED
	_fb_flash.add_theme_stylebox_override("panel", _box(Color(col.darkened(0.82), 0.97), col, 2, 5.0, 4))
	_fb_flash_lbl.add_theme_color_override("font_color", col)
	_fb_flash_lbl.text = msg
	_fb_flash.visible = true
	_fb_flash.modulate.a = 1.0
	if _fb_flash_tw and _fb_flash_tw.is_valid():
		_fb_flash_tw.kill()
	_fb_flash_tw = create_tween()
	_fb_flash_tw.tween_interval(3.2)
	_fb_flash_tw.tween_property(_fb_flash, "modulate:a", 0.0, 0.6)
	_fb_flash_tw.tween_callback(func(): _fb_flash.visible = false)


## Drops keyboard focus from the description box (overlay closed / ESC), so game keys work again immediately
func feedback_release_focus() -> void:
	if _fb_desc and _fb_desc.has_focus():
		_fb_desc.release_focus()
	if _fb_srv_edit and _fb_srv_edit.has_focus():
		_fb_srv_edit.release_focus()


func _build_feedback_rec_badge() -> void:
	_fb_rec_badge = PanelContainer.new()
	_fb_rec_badge.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_fb_rec_badge.offset_left = MARGIN
	_fb_rec_badge.offset_top = 112
	_fb_rec_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fb_rec_badge.add_theme_stylebox_override("panel", _box(Color(0.10, 0.015, 0.012, 0.82), Color(0.95, 0.27, 0.21, 0.95), 1, 7.0, 2))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fb_rec_lbl = _label("", 14, Color(1.0, 0.36, 0.30), true)
	_fb_rec_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fb_rec_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_fb_rec_lbl)
	# Shown only while the mouse is free (web: the browser's first ESC releases pointer lock without reaching the game)
	_fb_rec_stop_btn = Button.new()
	_fb_rec_stop_btn.text = "■  STOP REC"
	_fb_rec_stop_btn.custom_minimum_size = Vector2(118, 28)
	_style_button(_fb_rec_stop_btn, false, 12)
	_fb_rec_stop_btn.add_theme_color_override("font_color", Color(1.0, 0.45, 0.38))
	_fb_rec_stop_btn.add_theme_stylebox_override("normal", _box(Color(0.30, 0.04, 0.03, 0.92), Color(0.95, 0.27, 0.21, 0.95), 1, 6.0, 4))
	_fb_rec_stop_btn.add_theme_stylebox_override("hover", _box(Color(0.45, 0.06, 0.04, 0.96), Color(1.0, 0.55, 0.45), 1, 6.0, 4))
	_fb_rec_stop_btn.pressed.connect(func(): emit_signal("feedback_action", "stop_record", null))
	_fb_rec_stop_btn.visible = false
	row.add_child(_fb_rec_stop_btn)
	_fb_rec_badge.add_child(row)
	_fb_rec_badge.visible = false
	add_child(_fb_rec_badge)


func show_feedback_tab(tname: String) -> void:
	for k in _fb_tabs.keys():
		(_fb_tabs[k] as Control).visible = (str(k) == tname)
	for k in _fb_tab_btns.keys():
		(_fb_tab_btns[k] as Button).button_pressed = (str(k) == tname)


func _fb_select_category(cname: String) -> void:
	_fb_category = cname
	for k in _fb_cat_btns.keys():
		(_fb_cat_btns[k] as Button).button_pressed = (str(k) == cname)


func feedback_reset_form() -> void:
	if _fb_desc:
		_fb_desc.text = ""
		_fb_desc.clear_undo_history()
		_fb_desc.set_caret_line(0)
		_fb_desc.set_caret_column(0)
		_fb_desc.scroll_vertical = 0
	_fb_select_category("BUG")
	feedback_set_media({}, "NO MEDIA ATTACHED", null)


func feedback_set_media(media: Dictionary, badge: String, thumb: Texture2D) -> void:
	if _fb_badge:
		_fb_badge.text = badge
	var has_media := not media.is_empty() and str(media.get("media_type", "none")) != "none"
	if _fb_thumb:
		_fb_thumb.texture = thumb
	if _fb_thumb_lbl:
		_fb_thumb_lbl.visible = thumb == null
		_fb_thumb_lbl.text = "NO PREVIEW" if has_media else "NO MEDIA"
	if _fb_badge:
		_fb_badge.add_theme_color_override("font_color", COL_AMBER if has_media else COL_TEXT)
	if _fb_remove_btn:
		_fb_remove_btn.disabled = not has_media


func feedback_set_metadata(strip: String) -> void:
	if _fb_meta:
		_fb_meta.text = strip


## TICKETS tab server bar. info = FeedbackManager.server_status(): url, online (-1/0/1), server_count, pending,
## syncing, error.
func feedback_set_server_status(info: Dictionary) -> void:
	if _fb_srv_state == null:
		return
	var url := str(info.get("url", ""))
	if _fb_srv_edit and not _fb_srv_edit.has_focus() and _fb_srv_edit.text != url:
		_fb_srv_edit.text = url
	var pending := int(info.get("pending", 0))
	var online := int(info.get("online", -1))
	var txt := ""
	var col := COL_DIM
	if bool(info.get("syncing", false)):
		txt = "● SYNCING · %d PENDING..." % pending
		col = COL_AMBER
	elif online == 1:
		txt = "● CONNECTED · %d SERVER TICKET%s" % [int(info.get("server_count", 0)), "" if int(info.get("server_count", 0)) == 1 else "S"]
		if pending > 0:
			txt += " · %d PENDING" % pending
		col = COL_GREEN
	elif online == 0:
		txt = "● OFFLINE · %d PENDING" % pending
		col = COL_RED
	else:
		txt = "● CHECKING... · %d PENDING" % pending
	_fb_srv_state.text = txt
	_fb_srv_state.add_theme_color_override("font_color", col)
	var err := str(info.get("error", ""))
	_fb_srv_state.tooltip_text = "%s  (%s)%s" % [url, str(info.get("source", "")), ("
" + err) if err != "" else ""]


func feedback_set_status(msg: String, ok := true) -> void:
	if _fb_status:
		_fb_status.text = msg
		_fb_status.add_theme_color_override("font_color", COL_GREEN if ok else COL_RED)


func feedback_set_tickets(tickets: Array, db_path: String) -> void:
	if _fb_list == null:
		return
	if _fb_db_lbl:
		_fb_db_lbl.text = "%d TICKET%s  ·  LOCAL %s + SHARED SERVER QUEUE  ·  CLICK A STATUS PILL TO CYCLE OPEN -> IN PROGRESS -> RESOLVED" % [tickets.size(), "" if tickets.size() == 1 else "S", db_path]
	if _fb_tab_btns.has("TICKETS"):
		(_fb_tab_btns["TICKETS"] as Button).text = ("TICKETS (%d)" % tickets.size()) if not tickets.is_empty() else "TICKETS"
	for c in _fb_list.get_children():
		# Detach first so the old rows never share a layout pass with the new ones
		_fb_list.remove_child(c)
		c.queue_free()
	if tickets.is_empty():
		var e := _label("NO TICKETS YET - FILE ONE FROM THE NEW REPORT TAB.", 13, COL_DIM)
		_fb_list.add_child(e)
		return
	var ordered := tickets.duplicate()
	ordered.reverse()
	for t in ordered:
		if not (t is Dictionary):
			continue
		_fb_list.add_child(_fb_ticket_row(t))


func _fb_ticket_row(t: Dictionary) -> Control:
	var row := PanelContainer.new()
	# PASS everywhere so the mouse wheel over a row still scrolls the ticket list
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_stylebox_override("panel", _box(Color(0.05, 0.058, 0.066, 0.92), Color(0.24, 0.28, 0.30, 0.9), 1, 8.0, 2))
	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_PASS
	hb.add_theme_constant_override("separation", 10)
	var st := str(t.get("status", "open"))
	var pill := Button.new()
	pill.text = st.replace("_", " ").to_upper()
	pill.custom_minimum_size = Vector2(118, 30)
	_style_button(pill, false, 11)
	var pc := COL_RED if st == "open" else (COL_AMBER if st == "in_progress" else COL_GREEN)
	pill.add_theme_stylebox_override("normal", _box(Color(pc, 0.16), pc, 1, 6.0, 12))
	pill.add_theme_stylebox_override("hover", _box(Color(pc, 0.28), pc, 1, 6.0, 12))
	pill.add_theme_color_override("font_color", pc)
	pill.mouse_filter = Control.MOUSE_FILTER_PASS
	var tid := str(t.get("id", ""))
	var cur_st := st
	pill.pressed.connect(func(): emit_signal("feedback_action", "cycle_status", {"id": tid, "status": cur_st}))
	hb.add_child(pill)
	var info := VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_PASS
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	var mt := str(t.get("media_type", "none"))
	var media_s := "NO MEDIA"
	if mt == "screenshot":
		media_s = "SCREENSHOT"
	elif mt == "live_recording":
		media_s = "LIVE REC %.0fs" % float(t.get("clip_duration_s", 0.0))
	elif mt.begins_with("clip_"):
		media_s = "CLIP %s" % mt.trim_prefix("clip_")
	var when := str(t.get("created_at_utc", "")).replace("T", " ").trim_suffix("Z")
	var up := str(t.get("server_upload", ""))
	var server_only := bool(t.get("server_only", false))
	var up_s := ""
	var up_col := COL_TEXT
	if server_only:
		up_s = "  ·  SERVER" + ((" (%s)" % str(t.get("client_platform", ""))) if str(t.get("client_platform", "")) != "" else "")
	elif up == "sent":
		up_s = "  ·  SENT %s" % str(t.get("server_id", ""))
	elif up == "pending":
		up_s = "  ·  SENDING TO SERVER..."
		up_col = COL_AMBER
	else:
		# "local_only" (offline / failed) and "local" (older desktop builds that never uploaded)
		up_s = "  ·  NOT SENT - QUEUED FOR SYNC"
		up_col = COL_AMBER
	var head_l := _label("%s  ·  %s  ·  %s UTC  ·  %s%s" % [tid, str(t.get("category", "OTHER")), when, media_s, up_s], 13, up_col, true)
	var srv_err := str(t.get("server_error", ""))
	if up != "sent" and srv_err != "":
		head_l.tooltip_text = srv_err
		head_l.mouse_filter = Control.MOUSE_FILTER_PASS
	info.add_child(head_l)
	var desc := str(t.get("description", "")).replace("\n", " ")
	if desc.length() > 110:
		desc = desc.substr(0, 107) + "..."
	var dl := _label(desc if desc != "" else "(no description)", 12, COL_TEXT if desc != "" else COL_DIM)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(dl)
	var md: Dictionary = t.get("metadata", {}) if t.get("metadata", {}) is Dictionary else {}
	info.add_child(_label("%s  ·  WAVE %d  ·  %s  ·  %s" % [str(md.get("zone", "?")).to_upper(), int(md.get("wave", 0)), str(md.get("weapon_name", "?")), str(md.get("renderer", "?")).to_upper()], 11, COL_DIM))
	hb.add_child(info)
	var mp := str(t.get("media_path", ""))
	if mp != "":
		var ob := Button.new()
		ob.text = "OPEN" if not OS.has_feature("web") else "DOWNLOAD"
		ob.custom_minimum_size = Vector2(104, 30)
		_style_button(ob, false, 11)
		ob.mouse_filter = Control.MOUSE_FILTER_PASS
		ob.pressed.connect(func(): emit_signal("feedback_action", "open_media", mp))
		hb.add_child(ob)
	elif server_only and str(t.get("media_file", "")) != "":
		# Another playtester's media: open it from the server in the browser
		var mf := str(t.get("media_file", ""))
		var vb2 := Button.new()
		vb2.text = "VIEW"
		vb2.custom_minimum_size = Vector2(104, 30)
		_style_button(vb2, false, 11)
		vb2.mouse_filter = Control.MOUSE_FILTER_PASS
		vb2.pressed.connect(func(): emit_signal("feedback_action", "open_server_media", mf))
		hb.add_child(vb2)
	row.add_child(hb)
	return row


## Live-recording banner. finishing = the browser encoder is still handing the video back (web, under a second).
func set_feedback_recording(active: bool, elapsed: float, finishing := false) -> void:
	if _fb_rec_badge == null:
		return
	var want := (active or finishing) and not _clean_capture and not (feedback_panel != null and feedback_panel.visible)
	if _fb_rec_badge.visible != want:
		_fb_rec_badge.visible = want
		_fb_rec_sec = -1
		if want:
			move_child(_fb_rec_badge, -1)  # topmost, so the STOP REC button is always clickable
	if not want:
		return
	var unlocked := active and Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED
	if _fb_rec_stop_btn and _fb_rec_stop_btn.visible != unlocked:
		_fb_rec_stop_btn.visible = unlocked
	var sec := int(elapsed)
	var blink := fmod(elapsed, 1.0) < 0.6
	if sec != _fb_rec_sec or blink != _fb_rec_blink or unlocked != _fb_rec_unlocked or finishing != _fb_rec_finishing:
		_fb_rec_sec = sec
		_fb_rec_blink = blink
		_fb_rec_unlocked = unlocked
		_fb_rec_finishing = finishing
		if finishing and not active:
			_fb_rec_lbl.text = "●  SAVING RECORDING..."
			return
		var hint := "[F9 TO STOP]"
		if OS.has_feature("web"):
			hint = "[F9 / ESC OR CLICK STOP]" if unlocked else "[F9 OR CLICK STOP]"
		elif unlocked:
			hint = "[F9 / ESC OR CLICK STOP]"
		_fb_rec_lbl.text = "%s REC %02d:%02d  %s" % ["●" if blink else "○", int(sec / 60.0), sec % 60, hint]


## Distinct perk badge colours (tags come from PlayerBodycam.get_perk_tags()).
static func _perk_color(tag: String) -> Color:
	match tag:
		"VITALITY": return Color(0.56, 0.90, 0.62)
		"QUICK HANDS": return Color(0.40, 0.82, 1.00)
		"ADRENAL": return Color(0.98, 0.42, 0.66)
		"DEADSHOT": return Color(1.00, 0.30, 0.26)
		"STAMIN-UP": return Color(1.00, 0.86, 0.24)
		"BLAST SHIELD": return Color(1.00, 0.56, 0.16)
	return COL_GREEN


## One-line weapon-class upgrade path for the inventory: installed (✓) and still available at the bench.
static func _upgrade_path_line(player: PlayerBodycam, idx: int) -> String:
	if player == null or not player.has_method("get_attachment_tags"):
		return ""
	var path := PlayerBodycam.get_upgrade_path(idx)
	if path.is_empty():
		return ""
	var parts: Array[String] = []
	for id: String in path:
		var nm := PlayerBodycam.get_upgrade_label(idx, id)
		if player.has_attachment(idx, id):
			parts.append("✓ " + nm)
		else:
			parts.append("%s %d" % [nm, PlayerBodycam.get_upgrade_cost(idx, id)])
	return "UPGRADES:  " + "  ·  ".join(parts)
