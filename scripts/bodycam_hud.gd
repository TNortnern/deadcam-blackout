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
		var pop := 1.0 + (0.55 if killed else 0.38) * pow(progress, 2.0)
		var gap := 5.5 * pop
		var tick_len := (13.0 if (is_headshot or killed) else 10.5) * pop
		var main_col := Color(1.0, 0.18, 0.14, alpha) if (is_headshot or killed) else Color(0.96, 0.96, 0.94, alpha * 0.92)
		var shadow_col := Color(0.0, 0.0, 0.0, alpha * 0.72)
		var w := 2.0 if (is_headshot or killed) else 1.7
		for dir in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var dn := (dir as Vector2).normalized()
			var p0 := dn * gap
			var p1 := dn * (gap + tick_len)
			draw_line(p0, p1, shadow_col, w + 1.8, true)
			draw_line(p0, p1, main_col, w, true)
			if is_headshot and killed:
				var o0 := dn * (gap + tick_len + 3.5)
				var o1 := dn * (gap + tick_len + 7.5)
				draw_line(o0, o1, shadow_col, w + 1.4, true)
				draw_line(o0, o1, main_col, w * 0.9, true)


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
var _clean_capture: bool = false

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
const BOOT_LINE := "DEADCAM MK-IV // UNIT-04 // SIGNAL LOCKED // BLACKWOOD ASYLUM"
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

	for k in ["ui_click", "ui_hover", "ui_buy", "ui_deny", "points_tick", "wave_start", "wave_clear"]:
		var ap := "res://assets/audio/%s.wav" % k
		if ResourceLoader.exists(ap):
			_sfx[k] = load(ap)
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
	post_mat.shader = load("res://shaders/bodycam_post.gdshader")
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

	# Understated top-right recorder stamp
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
	rec_label.text = "REC ●  2026-11-24 23:41:08\nBODYCAM-04 // UNIT-K9"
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

	_build_title_overlay()
	_build_defeat_overlay()
	_build_victory_overlay()
	_build_settings_overlay()
	_build_loading_overlay()
	_set_gameplay_layers_visible(false)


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
	var base := Color(0.10, 0.115, 0.13, 0.92)
	var edge := Color(0.30, 0.34, 0.36, 0.9)
	if primary:
		base = Color(0.20, 0.155, 0.07, 0.95)
		edge = Color(0.86, 0.66, 0.28, 0.95)
	var n := _box(base, edge, 1, 9.0)
	var h := _box(base.lightened(0.10), COL_AMBER, 1, 9.0)
	var pr := _box(base.darkened(0.25), COL_AMBER, 2, 9.0)
	var d := _box(Color(0.07, 0.075, 0.08, 0.7), Color(0.18, 0.20, 0.21, 0.7), 1, 9.0)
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
	var sb := _box(COL_PANEL, border_col, 1, 20.0, 3)
	sb.border_width_top = 2
	return sb


func _rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(0.30, 0.35, 0.37, 0.55)
	r.custom_minimum_size = Vector2(0, 1)
	return r


# ---------------------------------------------------------------------------------------------------------------------
# Title
# ---------------------------------------------------------------------------------------------------------------------

func _build_title_overlay() -> void:
	title_panel = Control.new()
	title_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.012, 0.014, 0.018, 0.62)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_panel.add_child(shade)
	# Darker column behind the menu so text never fights the scene
	var col := ColorRect.new()
	col.anchor_bottom = 1.0
	col.offset_right = 520
	col.color = Color(0.008, 0.010, 0.013, 0.66)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_panel.add_child(col)

	var vb := VBoxContainer.new()
	vb.anchor_top = 0.5
	vb.anchor_bottom = 0.5
	vb.offset_left = 72
	vb.offset_right = 460
	vb.offset_top = -250
	vb.offset_bottom = 250
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)

	vb.add_child(_label("BODYCAM-04  //  UNIT-K9  //  CASE 1124", 11, Color(0.92, 0.36, 0.30, 0.9)))
	var t := _label("DEADCAM", 64, Color(0.95, 0.94, 0.90), true)
	vb.add_child(t)
	var t2 := Label.new()
	t2.text = "B L A C K O U T"
	t2.add_theme_font_size_override("font_size", 24)
	t2.add_theme_color_override("font_color", COL_AMBER)
	vb.add_child(t2)
	var tag := _label("The asylum lost power at 23:41. Nobody came back out.", 13, COL_DIM)
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(tag)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 14)
	vb.add_child(sp)

	var btn := Button.new()
	btn.text = "DEPLOY  —  BLACKOUT NIGHT"
	btn.custom_minimum_size = Vector2(380, 50)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_style_button(btn, true, 16)
	btn.pressed.connect(func(): emit_signal("start_requested"))
	vb.add_child(btn)

	var day_btn := Button.new()
	day_btn.text = "DEPLOY  —  WINTER DAYLIGHT"
	day_btn.custom_minimum_size = Vector2(380, 42)
	day_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_style_button(day_btn)
	day_btn.pressed.connect(func(): emit_signal("start_daylight_requested"))
	vb.add_child(day_btn)

	var cfg_btn := Button.new()
	cfg_btn.text = "SETTINGS"
	cfg_btn.custom_minimum_size = Vector2(380, 42)
	cfg_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_style_button(cfg_btn)
	cfg_btn.pressed.connect(func(): emit_signal("open_settings_requested"))
	vb.add_child(cfg_btn)

	if not OS.has_feature("web"):
		var quit_btn := Button.new()
		quit_btn.text = "QUIT TO DESKTOP"
		quit_btn.custom_minimum_size = Vector2(380, 38)
		quit_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_style_button(quit_btn)
		quit_btn.pressed.connect(func(): get_tree().quit())
		vb.add_child(quit_btn)

	_title_best_lbl = _label("", 12, COL_DIM)
	vb.add_child(_title_best_lbl)
	title_panel.add_child(vb)

	# Field manual: the whole control scheme and the loop, readable at a glance
	var manual := PanelContainer.new()
	manual.anchor_left = 1.0
	manual.anchor_right = 1.0
	manual.anchor_top = 0.5
	manual.anchor_bottom = 0.5
	manual.offset_left = -470
	manual.offset_right = -48
	manual.offset_top = -214
	manual.offset_bottom = 214
	manual.add_theme_stylebox_override("panel", _box(Color(0.03, 0.036, 0.044, 0.82), COL_LINE, 1, 18.0, 3))
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 7)
	mv.add_child(_label("FIELD MANUAL", 15, COL_AMBER, true))
	mv.add_child(_rule())
	mv.add_child(_controls_grid())
	mv.add_child(_rule())
	mv.add_child(_label("HOW TO SURVIVE", 12, COL_AMBER, true))
	for line in [
		"Kills pay points. Spend them on wall weapons, gates, traps and ammo.",
		"Start the generator to power the armory bench, then upgrade to MK-II.",
		"Headshots stagger, leg shots cripple, blunt melee breaks knees and arms.",
		"Health comes back after five seconds without taking a hit.",
	]:
		var hl := _label("›  " + line, 12, COL_TEXT)
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mv.add_child(hl)
	manual.add_child(mv)
	title_panel.add_child(manual)
	add_child(title_panel)


func _controls_grid() -> GridContainer:
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 4)
	var rows := [
		["WASD", "Move", "SHIFT", "Sprint"],
		["LMB", "Fire / combo (hold: heavy)", "RMB", "Aim / block · parry"],
		["R", "Reload / throw melee", "E", "Interact / retrieve"],
		["V", "Quick melee / kick · stomp", "G", "Throw grenade"],
		["Q", "Cycle grenade", "F", "Flashlight"],
		["1-3", "Firearms", "4 · 5", "Special · melee"],
		["C / CTRL", "Crouch", "SPACE", "Jump"],
		["I", "Loadout", "ESC", "Pause"],
	]
	for r in rows:
		for i in range(4):
			var is_key := (i % 2 == 0)
			var l := _label(str(r[i]), 12, COL_AMBER if is_key else COL_TEXT, is_key)
			if is_key:
				l.custom_minimum_size = Vector2(66, 0)
			else:
				l.custom_minimum_size = Vector2(118, 0)
			g.add_child(l)
	return g


func set_best_record(best_wave: int, best_kills: int) -> void:
	if _title_best_lbl:
		_title_best_lbl.text = ("BEST RUN   WAVE %02d   ·   %d KILLS" % [best_wave, best_kills]) if best_wave > 0 else ""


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
	if loading_overlay:
		loading_overlay.modulate.a = 1.0
		loading_overlay.visible = true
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
	# Snap visual progress forward gently when a major jump happens so every yielded frame reflects progress immediately
	if _loading_vis_pct < _loading_target_pct:
		_loading_vis_pct = lerpf(_loading_vis_pct, _loading_target_pct, 0.45)
	if _loading_bar:
		_loading_bar.size = Vector2(660.0 * _loading_vis_pct, 6.0)
	if _loading_canvas:
		_loading_canvas.queue_redraw()


func finish_loading_overlay() -> void:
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
	# Hold two frames so the player cleanly sees 100% before fading into the game
	await tree.process_frame
	await tree.process_frame
	if not is_instance_valid(loading_overlay) or not loading_overlay.visible:
		_loading_finishing = false
		return
	var tw := create_tween()
	tw.tween_property(loading_overlay, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tw.finished
	if is_instance_valid(loading_overlay):
		loading_overlay.visible = false
		loading_overlay.modulate.a = 1.0
	_loading_finishing = false


func _process(delta: float) -> void:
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
	var tr_title := "BODYCAM-04 // CH-01"
	var tr_sub := "WEBGL2 OPTICS   ·   SHADER PIPELINE" if OS.has_feature("web") else "FORWARD+ OPTICS   ·   GI & SHADERS"
	_txt(ci, _font_b, Vector2(tr_x - _tw(_font_b, tr_title, 17), rec_y), tr_title, 17, ink)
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
	var sub_txt := "SECTOR INITIALIZATION   //   PREPARING LIVE FEED"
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

	# ---- 5 Phase Progress Pills ----
	var pill_y := bar_y + 18.0
	var pill_gap := 8.0
	var n_st := LOADING_STAGES.size()
	var pill_w := (bar_w - pill_gap * float(n_st - 1)) / float(n_st)
	for si in range(n_st):
		var px := bar_x + float(si) * (pill_w + pill_gap)
		var done := (si < _loading_stage) or _loading_finishing
		var active := (si == _loading_stage) and not _loading_finishing
		var bg_c := Color(good, 0.14) if done else (Color(amber, 0.18) if active else Color(0.09, 0.11, 0.13, 0.72))
		var bd_c := Color(good, 0.55) if done else (Color(amber, 0.85) if active else Color(0.91, 0.89, 0.85, 0.12))
		var tx_c := good if done else (amber if active else Color(dim, 0.72))
		ci.draw_rect(Rect2(px, pill_y, pill_w, 22.0), bg_c, true)
		ci.draw_rect(Rect2(px, pill_y, pill_w, 22.0), bd_c, false, 1.0)
		var st_name := str(LOADING_STAGES[si])
		var lbl := ("✓ " + st_name.substr(3)) if done else st_name
		var lw := _tw(_font_b, lbl, 10)
		_txt(ci, _font_b, Vector2(px + (pill_w - lw) * 0.5, pill_y + 15.0), lbl, 10, tx_c)

	# Sub-detail & elapsed time row
	var det_y := pill_y + 42.0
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
	card.offset_top = -292
	card.offset_right = 330
	card.offset_bottom = 292
	card.add_theme_stylebox_override("panel", _make_card_style(Color(0.86, 0.66, 0.28, 0.9)))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 9)

	_settings_hdr = _label("PAUSED", 22, Color(0.95, 0.90, 0.72), true)
	vb.add_child(_settings_hdr)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	for tname in ["GAME", "GRAPHICS", "CONTROLS"]:
		var tb := Button.new()
		tb.text = tname
		tb.toggle_mode = true
		tb.custom_minimum_size = Vector2(130, 32)
		_style_button(tb, false, 13)
		var cap_t: String = tname
		tb.pressed.connect(func(): _show_settings_tab(cap_t))
		tab_row.add_child(tb)
		_settings_tab_btns[tname] = tb
	var tab_sp := Control.new()
	tab_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_row.add_child(tab_sp)
	_settings_fb_btn = Button.new()
	_settings_fb_btn.text = "REPORT FEEDBACK"
	_settings_fb_btn.custom_minimum_size = Vector2(176, 32)
	_style_button(_settings_fb_btn, true, 13)
	_settings_fb_btn.pressed.connect(func(): emit_signal("open_feedback_requested"))
	tab_row.add_child(_settings_fb_btn)
	vb.add_child(tab_row)
	vb.add_child(_rule())

	var body := Control.new()
	body.custom_minimum_size = Vector2(620, 378)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL

	# GAME tab
	var game_tab := VBoxContainer.new()
	game_tab.set_anchors_preset(Control.PRESET_FULL_RECT)
	game_tab.add_theme_constant_override("separation", 5)
	for spec in [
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
	gfx_tab.add_theme_constant_override("separation", 5)
	_settings_renderer_lbl = _label("", 12, COL_GREEN)
	gfx_tab.add_child(_settings_renderer_lbl)
	_settings_res_lbl = _label("", 11, COL_DIM)
	gfx_tab.add_child(_settings_res_lbl)
	for k in ["preset", "upscaler", "res_scale", "ssr", "ssao", "vol_fog", "voxel_gi", "pom", "telemetry"]:
		var b := Button.new()
		b.custom_minimum_size = Vector2(620, 30)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_style_button(b, false, 12)
		var captured_k: String = k
		b.pressed.connect(func(): emit_signal("graphics_action", captured_k))
		gfx_tab.add_child(b)
		_settings_btns[k] = b
	body.add_child(gfx_tab)
	_settings_tabs["GRAPHICS"] = gfx_tab

	# CONTROLS tab
	var ctl_tab := VBoxContainer.new()
	ctl_tab.set_anchors_preset(Control.PRESET_FULL_RECT)
	ctl_tab.add_theme_constant_override("separation", 8)
	ctl_tab.add_child(_controls_grid())
	ctl_tab.add_child(_rule())
	for line in [
		"MELEE   LMB: Combo (Hold: Heavy) · RMB: Block / Perfect Parry · V: Kick / Dropkick / Stomp · R: Throw",
		"PARRY   Raise the guard as the blow lands, then LMB to COUNTER. Swings cost stamina; parries, counters and stomps refill it.",
		"QUICK MELEE   V with a firearm out whips the melee weapon across without switching.",
		"GRABBED   Mash V or LMB to break free.",
		"F3 telemetry   ·   F8 quality preset   ·   F9 day / night",
	]:
		var cl := _label(line, 12, COL_TEXT)
		cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ctl_tab.add_child(cl)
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
	_settings_inv_btn = Button.new()
	_settings_inv_btn.text = "LOADOUT  [I]"
	_settings_inv_btn.custom_minimum_size = Vector2(140, 40)
	_style_button(_settings_inv_btn)
	_settings_inv_btn.pressed.connect(func(): emit_signal("open_inventory_requested"))
	btn_row.add_child(_settings_inv_btn)
	_settings_rst_btn = Button.new()
	_settings_rst_btn.text = "RESTART RUN"
	_settings_rst_btn.custom_minimum_size = Vector2(140, 40)
	_style_button(_settings_rst_btn)
	_settings_rst_btn.pressed.connect(func(): emit_signal("restart_requested"))
	btn_row.add_child(_settings_rst_btn)
	_settings_title_btn = Button.new()
	_settings_title_btn.text = "MAIN MENU"
	_settings_title_btn.custom_minimum_size = Vector2(130, 40)
	_style_button(_settings_title_btn)
	_settings_title_btn.pressed.connect(func(): emit_signal("quit_to_title_requested"))
	btn_row.add_child(_settings_title_btn)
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
	var dn := Button.new()
	dn.text = "‹"
	dn.custom_minimum_size = Vector2(38, 32)
	_style_button(dn, false, 16)
	dn.pressed.connect(func(): emit_signal("option_action", key, -1))
	row.add_child(dn)
	var val := _label("", 13, COL_AMBER, true)
	val.custom_minimum_size = Vector2(120, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(val)
	_option_value_lbls[key] = val
	var up := Button.new()
	up.text = "›"
	up.custom_minimum_size = Vector2(38, 32)
	_style_button(up, false, 16)
	up.pressed.connect(func(): emit_signal("option_action", key, 1))
	row.add_child(up)
	return row


func _show_settings_tab(tname: String) -> void:
	for k in _settings_tabs.keys():
		(_settings_tabs[k] as Control).visible = (str(k) == tname)
	for k in _settings_tab_btns.keys():
		(_settings_tab_btns[k] as Button).button_pressed = (str(k) == tname)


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
		"preset": "QUALITY PRESET  [F8]", "upscaler": "UPSCALER / ANTI-ALIASING", "res_scale": "3D RESOLUTION SCALE",
		"ssr": "SCREEN-SPACE REFLECTIONS", "ssao": "AMBIENT OCCLUSION", "vol_fog": "VOLUMETRIC FOG",
		"voxel_gi": "VOXEL GI INDIRECT BOUNCE", "pom": "PARALLAX BRICK & GROUND", "telemetry": "PERFORMANCE TELEMETRY  [F3]",
	}
	for k in rows.keys():
		if not _settings_btns.has(k):
			continue
		var v = state.get(k, "")
		var vs: String = on_off.call(v) if v is bool else str(v)
		(_settings_btns[k] as Button).text = "%s     %s" % [str(rows[k]), vs]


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
	card.offset_left = -390
	card.offset_top = -300
	card.offset_right = 390
	card.offset_bottom = 300
	card.add_theme_stylebox_override("panel", _make_card_style(Color(0.46, 0.72, 0.56, 0.9)))

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	outer.add_child(_label("LOADOUT", 22, Color(0.95, 0.90, 0.72), true))
	outer.add_child(_label("Three firearm slots, one special, one melee weapon, three throwables. The run is paused.", 12, COL_DIM))
	outer.add_child(_rule())

	_inv_body = VBoxContainer.new()
	_inv_body.add_theme_constant_override("separation", 6)
	_inv_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(_inv_body)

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

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.offset_left = -300
	vb.offset_top = -230
	vb.offset_right = 300
	vb.offset_bottom = 230
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)

	vb.add_child(_label("BODYCAM-04  //  FEED TERMINATED", 12, Color(0.92, 0.36, 0.30, 0.9)))
	vb.add_child(_label("SIGNAL LOST", 48, Color(0.94, 0.26, 0.21), true))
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
	var tb := Button.new()
	tb.text = "MAIN MENU"
	tb.custom_minimum_size = Vector2(160, 46)
	_style_button(tb)
	tb.pressed.connect(func(): emit_signal("quit_to_title_requested"))
	row.add_child(tb)
	vb.add_child(row)

	defeat_panel.add_child(vb)
	add_child(defeat_panel)


func show_defeat(stats: Dictionary) -> void:
	for ch in _defeat_grid.get_children():
		ch.queue_free()
	var rows := [
		["WAVE REACHED", "%02d" % int(stats.get("wave", 1))],
		["TIME SURVIVED", str(stats.get("time", "0:00"))],
		["KILLS", str(int(stats.get("kills", 0)))],
		["HEADSHOTS", "%d  (%d%%)" % [int(stats.get("headshots", 0)), int(stats.get("hs_pct", 0))]],
		["ACCURACY", "%d%%" % int(stats.get("accuracy", 0))],
		["POINTS EARNED", str(int(stats.get("earned", 0)))],
		["DAMAGE TAKEN", str(int(stats.get("damage_taken", 0)))],
		["KILLED BY", str(stats.get("killer", "THE INFECTED"))],
	]
	for r in rows:
		var k := _label(str(r[0]), 11, COL_DIM, true)
		k.custom_minimum_size = Vector2(120, 0)
		_defeat_grid.add_child(k)
		var v := _label(str(r[1]), 17, COL_TEXT, true)
		v.custom_minimum_size = Vector2(130, 0)
		_defeat_grid.add_child(v)
	_defeat_tag.text = "NEW BEST RUN" if bool(stats.get("new_best", false)) else ""
	defeat_info.text = "SURVIVED WAVE %d  •  KILLS: %d  •  HEADSHOTS: %d" % [int(stats.get("wave", 1)), int(stats.get("kills", 0)), int(stats.get("headshots", 0))]
	defeat_panel.visible = true
	_set_gameplay_layers_visible(false)


func _build_victory_overlay() -> void:
	victory_panel = ColorRect.new()
	victory_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	(victory_panel as ColorRect).color = Color(0.008, 0.024, 0.018, 0.84)
	victory_panel.visible = false

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.offset_left = -310
	vb.offset_top = -240
	vb.offset_right = 310
	vb.offset_bottom = 240
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)

	vb.add_child(_label("BODYCAM-04  //  EXFIL CONFIRMED  //  FEED ARCHIVED", 12, Color(0.56, 0.90, 0.62, 0.9)))
	vb.add_child(_label("EXTRACTION COMPLETE", 44, COL_GREEN, true))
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
	var nr := Button.new()
	nr.text = "[NEW RUN]"
	nr.custom_minimum_size = Vector2(180, 46)
	_style_button(nr)
	nr.pressed.connect(func(): emit_signal("new_run_requested"))
	row.add_child(nr)
	vb.add_child(row)

	victory_panel.add_child(vb)
	add_child(victory_panel)


func show_victory(stats: Dictionary) -> void:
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
		var k := _label(str(r[0]), 11, COL_DIM, true)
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
	_set_gameplay_layers_visible(not clean)
	if hit_marker:
		hit_marker.visible = false
	if scope_overlay:
		scope_overlay.update_scope(0.0, 1.0, Vector2.ZERO)
	post_mat.set_shader_parameter("fixed_time", 42.0 if clean else -1.0)
	post_mat.set_shader_parameter("glitch_amount", 0.0)
	post_mat.set_shader_parameter("yaw_vel", 0.0)
	post_mat.set_shader_parameter("hit_ca_boost", 0.0)
	post_mat.set_shader_parameter("exposure_kick", 0.0)


## good = true draws a green confirmation toast (ticket saved / sent) instead of the amber info style
func show_toast(msg: String, dur := 3.2, good := false) -> void:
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


func show_banner(title: String, sub: String, col := COL_TEXT, dur := 3.2) -> void:
	_banner_title = title
	_banner_sub = sub
	_banner_col = col
	_banner_age = 0.0
	_banner_dur = dur


func show_hit(is_headshot: bool, killed: bool = false) -> void:
	hit_marker.trigger(is_headshot, killed)


func push_points(amount: int, label: String = "") -> void:
	if amount == 0 and label == "":
		return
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
	return title_panel.visible or defeat_panel.visible or settings_panel.visible or inventory_panel.visible or dev_panel.visible or (victory_panel != null and victory_panel.visible) or (feedback_panel != null and feedback_panel.visible)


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
	post_mat.set_shader_parameter("hit_ca_boost", player.hit_ca_boost)
	post_mat.set_shader_parameter("hit_dir_screen", player.hit_dir_screen)
	post_mat.set_shader_parameter("exposure_kick", 0.0 if (is_paused_now or _clean_capture) else player.exposure_kick)
	var sa: float = player.sniper_scope_alpha if not player.dead else 0.0
	if scope_overlay:
		var ir: float = player.sniper_iris_scale if not player.dead else 1.0
		scope_overlay.update_scope(sa, ir, Vector2.ZERO)
		post_mat.set_shader_parameter("fisheye_strength", lerpf(float(ctx.get("fisheye", 0.212)), 0.035, sa))

	var in_run := not _clean_capture and not title_panel.visible and not defeat_panel.visible and not (loading_overlay and loading_overlay.visible) and not (victory_panel and victory_panel.visible)
	var want_panels := in_run and not immersive_hud
	if _panels.visible != want_panels:
		_panels.visible = want_panels
	if _reticle.visible != in_run:
		_reticle.visible = in_run
	if _banners.visible != in_run:
		_banners.visible = in_run
	if not in_run:
		return

	# --- boot cold-open, boss & evac finale state ---
	if _boot_t >= 0.0:
		_boot_t += delta
		if _boot_t > BOOT_DUR:
			_boot_t = -1.0
	_evac_t = float(ctx.get("evac_t", -1.0))
	_evac_msg = str(ctx.get("evac_msg", ""))
	_boss_name = str(ctx.get("boss_name", ""))
	var bf := float(ctx.get("boss_frac", -1.0))
	if bf >= 0.0 and _boss_frac < 0.0:
		_boss_ghost = bf
	_boss_frac = bf
	if _boss_frac >= 0.0:
		_boss_ghost = maxf(_boss_frac, _boss_ghost - delta * 0.35) if _boss_ghost > _boss_frac else _boss_frac

	# --- recorder stamp, once a second ---
	_rec_accum += delta
	if _rec_accum >= 1.0 and rec_label.visible:
		_rec_accum = 0.0
		var sec: int = int(Time.get_ticks_msec() / 1000.0)
		var blink := "●" if (sec % 2 == 0) else "  "
		rec_label.text = "REC %s  2026-11-24 23:%02d:%02d\nBODYCAM-04 // UNIT-K9%s" % [blink, (41 + int(sec / 60.0)) % 60, sec % 60, "  [GOD]" if player.god_mode else ""]

	# --- snapshot ---
	var cw := player.current_weapon
	var wd: Dictionary = PlayerBodycam.WEAPONS[cw]
	_is_melee = bool(wd.get("is_melee", false))
	_mag = player.ammo_in_mag[cw]
	_reserve = player.ammo_reserve[cw]
	_mag_size = maxi(1, player.get_weapon_mag_size(cw))
	_reloading = player.is_reloading
	_reload_frac = clampf(player.reload_elapsed / maxf(player.reload_dur, 0.05), 0.0, 1.0) if _reloading else 0.0
	_hp = player.health
	_hp_max = player.max_health
	if _hp_ghost < _hp:
		_hp_ghost = _hp
	else:
		_hp_ghost = maxf(_hp, _hp_ghost - delta * 42.0)
	_regen = player.regen_delay <= 0.0 and _hp < _hp_max and not player.dead
	_slowed = player.slow_timer > 0.0
	_wave = wave
	_points = points
	_points_shown = move_toward(_points_shown, float(points), maxf(absf(float(points) - _points_shown) * delta * 6.0, delta * 120.0))
	_hostiles = zombies_left
	_wave_total = int(ctx.get("wave_total", 0))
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

	# Redraw the static panels only when something they show has changed (or while a bar is animating)
	var sig := cw * 7919 + _mag * 131 + _reserve * 17 + int(_hp) * 3 + int(_hp_ghost) + wave * 1009 + int(_points_shown) * 5 + zombies_left * 53 + _wave_total * 11
	sig += (1 if _reloading else 0) * 97 + (1 if _regen else 0) * 89 + (1 if _slowed else 0) * 83 + _gren_count * 71 + hash(_objective) % 9973 + hash(_w_name + _w_tags + _gren_label + _melee_label) % 7907
	sig += _perk_tags.size() * 1999 + int(_hp_max)
	sig += int(_heading * 0.5) * 3 + int(_obj_dist) + (int(_intermission * 4.0) if _intermission >= 0.0 else -1) * 13 + _slots.size() * 5 + (1 if _god else 0)
	# Health regen ticks the HP bar every frame; repaint the panels at most 20 times a second while it runs
	_panel_redraw_cd = maxf(0.0, _panel_redraw_cd - delta)
	if sig != _sig and (not _regen or _panel_redraw_cd <= 0.0):
		_sig = sig
		_panels.queue_redraw()
		if _regen:
			_panel_redraw_cd = 0.05
	_queue_reticle_redraw_if_dirty(delta)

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
	# Draws a key legend box with its left-middle at pos; returns the width used
	var w := maxf(_tw(_font_b, key, size) + 10.0, 20.0)
	var r := Rect2(pos.x, pos.y - 10.0, w, 20.0)
	ci.draw_rect(r, Color(0.02, 0.025, 0.03, 0.78), true)
	ci.draw_rect(r, Color(col.r, col.g, col.b, 0.85), false, 1.0)
	_txt(ci, _font_b, Vector2(pos.x, pos.y + float(size) * 0.36), key, size, col, HORIZONTAL_ALIGNMENT_CENTER, w)
	return w


func _draw_panels(ci: CanvasItem) -> void:
	var sz := _panels.size
	var w := sz.x
	var h := sz.y
	var a := 0.92

	# ---- Top-left: wave, hostiles, points, objective ----
	var x0 := MARGIN
	_txt(ci, _font_b, Vector2(x0, 42.0), "WAVE", 12, Color(COL_DIM, a))
	_txt(ci, _font_c, Vector2(x0 + 46.0, 46.0), "%02d" % _wave, 30, Color(COL_TEXT, a))
	var hx := x0 + 104.0
	if _intermission >= 0.0:
		_txt(ci, _font_b, Vector2(hx, 30.0), "NEXT WAVE IN", 11, Color(COL_GREEN, a))
		_txt(ci, _font_c, Vector2(hx, 47.0), "%0.1fs" % _intermission, 16, Color(COL_GREEN, a))
	else:
		_txt(ci, _font_b, Vector2(hx, 30.0), "HOSTILES", 11, Color(COL_DIM, a))
		_txt(ci, _font_c, Vector2(hx + 66.0, 31.0), str(_hostiles), 14, Color(COL_RED if _hostiles > 0 else COL_GREEN, a))
		var bar_w := 118.0
		ci.draw_rect(Rect2(hx, 38.0, bar_w, 3.0), Color(0.0, 0.0, 0.0, 0.55), true)
		if _wave_total > 0:
			var done := clampf(1.0 - float(_hostiles) / float(_wave_total), 0.0, 1.0)
			ci.draw_rect(Rect2(hx, 38.0, bar_w * done, 3.0), Color(COL_RED, 0.85), true)
	var pts_s := str(int(round(_points_shown)))
	_txt(ci, _font_c, Vector2(x0, 76.0), pts_s, 22, Color(COL_AMBER, a))
	_txt(ci, _font_b, Vector2(x0 + _tw(_font_c, pts_s, 22) + 6.0, 75.0), "PTS", 11, Color(COL_AMBER, 0.75))
	if _objective != "":
		ci.draw_rect(Rect2(x0, 87.0, 2.0, 15.0), Color(COL_AMBER, 0.9), true)
		_txt(ci, _font, Vector2(x0 + 9.0, 99.0), _objective, 12, Color(COL_TEXT, 0.86))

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

	# ---- Bottom-left: vitals and carried equipment ----
	var by := h - MARGIN
	var hp_frac := clampf(_hp / maxf(_hp_max, 1.0), 0.0, 1.0)
	var ghost_frac := clampf(_hp_ghost / maxf(_hp_max, 1.0), 0.0, 1.0)
	var hp_col := COL_TEXT if hp_frac > 0.5 else (COL_AMBER if hp_frac > 0.25 else COL_RED)
	_txt(ci, _font_c, Vector2(x0, by - 4.0), "%d" % int(ceil(_hp)), 34, Color(hp_col, a))
	var bx := x0 + 74.0
	var bw := 190.0
	var bar_y := by - 22.0
	ci.draw_rect(Rect2(bx, bar_y, bw, 7.0), Color(0.0, 0.0, 0.0, 0.58), true)
	ci.draw_rect(Rect2(bx, bar_y, bw * ghost_frac, 7.0), Color(0.80, 0.14, 0.10, 0.75), true)
	ci.draw_rect(Rect2(bx, bar_y, bw * hp_frac, 7.0), Color(hp_col, 0.92), true)
	for k in range(1, 4):
		ci.draw_rect(Rect2(bx + bw * 0.25 * float(k) - 0.5, bar_y, 1.0, 7.0), Color(0.0, 0.0, 0.0, 0.7), true)
	var status := "VITALS"
	var st_col := Color(COL_DIM, a)
	if _slowed:
		status = "ACID BURN — SLOWED"
		st_col = Color(0.66, 0.86, 0.22, a)
	elif _regen:
		status = "RECOVERING"
		st_col = Color(COL_GREEN, a)
	elif hp_frac <= 0.25:
		status = "CRITICAL — BREAK CONTACT"
		st_col = Color(COL_RED, a)
	_txt(ci, _font_b, Vector2(bx, bar_y - 6.0), status, 10, st_col)
	if _god:
		_txt(ci, _font_b, Vector2(bx + bw - 90.0, bar_y - 6.0), "GOD MODE", 10, Color(COL_AMBER, a), HORIZONTAL_ALIGNMENT_RIGHT, 90.0)
	# equipment row
	var ex := x0
	var ey := by - 58.0
	ex += _keycap(ci, Vector2(ex, ey), "G", 11) + 6.0
	var gtxt := "%s  ×%d" % [_gren_label, _gren_count]
	_txt(ci, _font_b, Vector2(ex, ey + 4.0), gtxt, 12, Color(COL_TEXT if _gren_count > 0 else COL_DIM, a))
	ex += _tw(_font_b, gtxt, 12) + 16.0
	ex += _keycap(ci, Vector2(ex, ey), "V", 11) + 6.0
	_txt(ci, _font_b, Vector2(ex, ey + 4.0), "KICK" if _is_melee else _melee_label, 12, Color(COL_TEXT, a))
	# active perks
	var pkx := x0
	for tag in _perk_tags:
		var pc := _perk_color(tag)
		var tw_p := _tw(_font_b, tag, 10) + 18.0
		var pr := Rect2(pkx, ey - 34.0, tw_p, 16.0)
		ci.draw_rect(pr, Color(pc.r * 0.16, pc.g * 0.16, pc.b * 0.16, 0.78), true)
		ci.draw_rect(Rect2(pkx, ey - 34.0, 3.0, 16.0), Color(pc, 0.95 * a), true)
		ci.draw_rect(pr, Color(pc, 0.85), false, 1.0)
		_txt(ci, _font_b, Vector2(pkx + 3.0, ey - 22.0), tag, 10, Color(pc, a), HORIZONTAL_ALIGNMENT_CENTER, tw_p - 3.0)
		pkx += tw_p + 5.0

	# ---- Bottom-right: weapon, ammunition, slots ----
	var rx := w - MARGIN
	if _is_melee:
		_txt(ci, _font_c, Vector2(rx - 420.0, by - 4.0), _w_name, 28, Color(COL_TEXT, a), HORIZONTAL_ALIGNMENT_RIGHT, 420.0)
		_txt(ci, _font_b, Vector2(rx - 420.0, by - 36.0), _melee_trait, 11, Color(COL_AMBER, a), HORIZONTAL_ALIGNMENT_RIGHT, 420.0)
	else:
		var res_s := "/ %03d" % _reserve
		var res_w := _tw(_font_c, res_s, 18)
		var low := float(_mag) <= float(_mag_size) * 0.25
		var mag_col := COL_RED if _mag <= 0 else (COL_AMBER if low else COL_TEXT)
		_txt(ci, _font_c, Vector2(rx - res_w, by - 6.0), res_s, 18, Color(COL_DIM if _reserve > 0 else COL_RED, a))
		_txt(ci, _font_c, Vector2(rx - res_w - 8.0 - 160.0, by - 4.0), "%02d" % _mag, 44, Color(mag_col, a), HORIZONTAL_ALIGNMENT_RIGHT, 160.0)
		var nm := _w_name + (("  " + _w_tags) if _w_tags != "" else "")
		_txt(ci, _font_b, Vector2(rx - 420.0, by - 48.0), nm, 12, Color(COL_TEXT, a), HORIZONTAL_ALIGNMENT_RIGHT, 420.0)
		var mode_w := _tw(_font_b, _w_mode, 10) + 10.0
		var nm_w := _tw(_font_b, nm, 12)
		var mr := Rect2(rx - nm_w - mode_w - 8.0, by - 60.0, mode_w, 15.0)
		ci.draw_rect(mr, Color(0.0, 0.0, 0.0, 0.5), true)
		ci.draw_rect(mr, Color(COL_DIM, 0.7), false, 1.0)
		_txt(ci, _font_b, Vector2(mr.position.x, by - 49.0), _w_mode, 10, Color(COL_DIM, a), HORIZONTAL_ALIGNMENT_CENTER, mode_w)
		# magazine pips: one cell per round up to 30, then proportional
		var cells := mini(_mag_size, 30)
		var cell_w := 4.0 if cells > 15 else 6.0
		var px0 := rx - float(cells) * (cell_w + 1.0)
		var filled := int(ceil(float(_mag) / float(_mag_size) * float(cells)))
		for c in range(cells):
			ci.draw_rect(Rect2(px0 + float(c) * (cell_w + 1.0), by - 74.0, cell_w, 5.0), Color(mag_col, 0.9) if c < filled else Color(0.0, 0.0, 0.0, 0.55), true)
	# slot chips
	var sx := rx
	var sy := by - (64.0 if _is_melee else 100.0)
	for i in range(_slots.size() - 1, -1, -1):
		var s: Array = _slots[i]
		var label := str(s[1]) if not bool(s[3]) else "—"
		var cw := _tw(_font_b, label, 11) + 30.0
		var r := Rect2(sx - cw, sy - 10.0, cw, 20.0)
		var active := bool(s[2])
		ci.draw_rect(r, Color(0.86, 0.66, 0.28, 0.24) if active else Color(0.0, 0.0, 0.0, 0.46), true)
		ci.draw_rect(r, Color(COL_AMBER, 0.95) if active else Color(1, 1, 1, 0.16), false, 1.0)
		_txt(ci, _font_b, Vector2(r.position.x + 6.0, sy + 4.0), str(s[0]), 11, Color(COL_AMBER, 0.95) if active else Color(COL_DIM, 0.8))
		_txt(ci, _font_b, Vector2(r.position.x + 20.0, sy + 4.0), label, 11, Color(COL_TEXT, a) if not bool(s[3]) else Color(COL_DIM, 0.5))
		sx -= cw + 4.0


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
	# Stamina micro-bar under the charge cue: shown with melee out, or whenever stamina is not full
	if _is_melee or _stamina_frac < 0.98:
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
	var animated := not _dmg_arcs.is_empty() or not _popups.is_empty() or _blood_splash > 0.01 or _grab >= 0.0 		or _parry_flash > 0.01 or _can_counter or _can_stomp or _melee_charge > 0.01 or _stamina_frac < 0.98 		or (not _is_melee and not _reloading and _mag <= 0)
	_reticle_safety -= delta
	var rs := hash([_reticle.size, snappedf(_ads, 0.01), snappedf(_sprint, 0.02), snappedf(_scope, 0.01), _reloading,
		snappedf(_reload_frac, 0.005), snappedf(_spread_px, 0.25), _is_melee, _melee_focus, _melee_zone, _shotgun,
		_blocking, _mag, _reserve, _mag_size, _prompt, _prompt_detail, show_crosshair, immersive_hud, show_ads_reticle])
	if animated or rs != _reticle_sig or _reticle_safety <= 0.0:
		_reticle_sig = rs
		_reticle_safety = 0.25
		_reticle.queue_redraw()


func _draw_reticle(ci: CanvasItem) -> void:
	var sz := _reticle.size
	var c := sz * 0.5
	var t_now := Time.get_ticks_msec() * 0.001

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
				ci.draw_arc(c, _spread_px, 0.0, TAU, 40, sh, 2.6, true)
				ci.draw_arc(c, _spread_px, 0.0, TAU, 40, Color(wc, alpha * 0.7), 1.2, true)
				ci.draw_circle(c, 1.4, wc)
			else:
				var g := _spread_px
				for dir: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
					ci.draw_line(c + dir * g, c + dir * (g + 7.0), sh, 3.2)
					ci.draw_line(c + dir * g, c + dir * (g + 7.0), wc, 1.4)
				ci.draw_circle(c, 1.2, wc)
		# ---- Optional ADS precision dot: OFF by default for authentic bodycam iron-sight realism;
		# toggleable in Settings > Game ("ADS AIMING DOT"). Always hidden for melee and under the sniper scope.
		if show_ads_reticle and not _is_melee and _ads > 0.05:
			var k := smoothstep(0.05, 1.0, _ads)
			var ads_a := smoothstep(0.05, 0.55, _ads) * lerpf(1.0, 0.35, _sprint) * (0.35 if _reloading else 1.0)
			if ads_a > 0.02:
				# Snap to the pixel grid so the 1 px ticks and the dot edge stay razor sharp at any resolution
				var pc := c.floor() + Vector2(0.5, 0.5)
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

	# ---- Reload progress ring ----
	if _reloading:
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

	# ---- Score popups ----
	var py := c.y + 24.0
	for i in range(_popups.size()):
		var pp: Dictionary = _popups[i]
		var age := float(pp["age"])
		var al := clampf(1.0 - (age - 0.9) / 0.6, 0.0, 1.0) * clampf(age / 0.06, 0.0, 1.0)
		var rise := (1.0 - exp(-age * 7.0)) * 12.0
		var pc: Color = pp["col"]
		_txt(ci, _font_b, Vector2(c.x + 44.0, py + float(i) * 17.0 - rise), str(pp["text"]), 13, Color(pc, al))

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
	elif not _is_melee and not _reloading:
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

	# ---- Interaction prompt ----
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
		var main_w := _tw(_font_b, txt, 15)
		var price_w := (_tw(_font_c, price, 15) + 22.0) if price != "" else 0.0
		var key_w := 30.0 if has_key else 0.0
		var total := key_w + main_w + price_w + 28.0
		var y := c.y + 104.0
		var r := Rect2(c.x - total * 0.5, y - 17.0, total, 34.0)
		ci.draw_rect(r, Color(0.02, 0.025, 0.03, 0.72), true)
		ci.draw_rect(Rect2(r.position.x, r.position.y, 2.0, r.size.y), Color(COL_RED if locked else COL_AMBER, 0.95), true)
		var tx := r.position.x + 14.0
		if has_key:
			_keycap(ci, Vector2(tx, y), "E", 13, COL_DIM if locked else COL_AMBER)
			tx += key_w
		_txt(ci, _font_b, Vector2(tx, y + 5.0), txt, 15, Color(COL_TEXT, 0.72 if locked else 0.96))
		if price != "":
			_txt(ci, _font_c, Vector2(tx + main_w + 14.0, y + 5.0), price, 15, Color(COL_RED if locked else COL_AMBER, 0.98))
		if _prompt_detail != "":
			var dw := _tw(_font, _prompt_detail, 11) + 24.0
			ci.draw_rect(Rect2(c.x - dw * 0.5, y + 20.0, dw, 20.0), Color(0.02, 0.025, 0.03, 0.62), true)
			_txt(ci, _font, Vector2(c.x - 300.0, y + 34.0), _prompt_detail, 11, Color(0.80, 0.84, 0.82, 0.98), HORIZONTAL_ALIGNMENT_CENTER, 600.0)


func _draw_banners(ci: CanvasItem) -> void:
	var sz := _banners.size
	var cx := sz.x * 0.5
	# ---- Toast stack under the compass ----
	var ty := 78.0
	for t in _toasts:
		var age := float(t["age"])
		var dur := float(t["dur"])
		var al := clampf(age / 0.15, 0.0, 1.0) * clampf((dur - age) / 0.5, 0.0, 1.0)
		var txt := str(t["text"])
		var tw := _tw(_font_b, txt, 13)
		var r := Rect2(cx - tw * 0.5 - 14.0, ty - 15.0, tw + 28.0, 22.0)
		var good := bool(t.get("good", false))
		ci.draw_rect(r, Color(0.02, 0.06, 0.035, 0.80 * al) if good else Color(0.02, 0.025, 0.03, 0.62 * al), true)
		ci.draw_rect(Rect2(r.position.x, r.position.y, 2.0, r.size.y), Color(COL_GREEN if good else COL_AMBER, 0.9 * al), true)
		_txt(ci, _font_b, Vector2(cx - tw * 0.5, ty), txt, 13, Color(COL_GREEN, al) if good else Color(0.96, 0.90, 0.74, al))
		ty += 26.0
	# ---- Wave banner ----
	if _banner_age < _banner_dur and _banner_title != "":
		var u := _banner_age / _banner_dur
		var al2 := clampf(_banner_age / 0.25, 0.0, 1.0) * clampf((_banner_dur - _banner_age) / 0.7, 0.0, 1.0)
		var by := sz.y * 0.27
		var spread := lerpf(0.0, 1.0, 1.0 - exp(-_banner_age * 6.0))
		var tw2 := _tw(_font_b, _banner_title, 46)
		var line_w := (tw2 * 0.5 + 60.0) * spread
		ci.draw_line(Vector2(cx - line_w, by - 46.0), Vector2(cx + line_w, by - 46.0), Color(_banner_col, 0.55 * al2), 1.0)
		ci.draw_line(Vector2(cx - line_w, by + 14.0), Vector2(cx + line_w, by + 14.0), Color(_banner_col, 0.55 * al2), 1.0)
		_txt(ci, _font_b, Vector2(cx - 500.0, by), _banner_title, 46, Color(_banner_col, al2), HORIZONTAL_ALIGNMENT_CENTER, 1000.0)
		if _banner_sub != "":
			_txt(ci, _font_b, Vector2(cx - 500.0, by + 38.0), _banner_sub, 14, Color(COL_TEXT, al2 * (0.6 + 0.4 * u)), HORIZONTAL_ALIGNMENT_CENTER, 1000.0)
	# ---- Finale: boss health + evac countdown ----
	if _boss_frac >= 0.0 or _evac_t >= 0.0:
		_draw_finale(ci, sz)
	# ---- Generator surge flash ----
	if _surge_t >= 0.0:
		var su := clampf(_surge_t / _surge_dur, 0.0, 1.0)
		var fl := (1.0 - su / 0.12) if su < 0.12 else (0.22 * (1.0 - su) * absf(sin(_surge_t * 37.0)))
		if fl > 0.003:
			ci.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.86, 0.92, 1.0, clampf(fl, 0.0, 1.0) * 0.55), true)
	# ---- Bodycam boot cold-open (drawn last: over everything) ----
	if _boot_t >= 0.0:
		_draw_boot(ci, sz)


func _draw_finale(ci: CanvasItem, sz: Vector2) -> void:
	var cx := sz.x * 0.5
	var bw := minf(460.0, sz.x * 0.44)
	var bx := cx - bw * 0.5
	var by := 162.0
	var t_now := float(Time.get_ticks_msec()) * 0.001
	if _boss_frac >= 0.0:
		var name_s := _boss_name if _boss_name != "" else "WARDEN JUGGERNAUT"
		_txt(ci, _font_b, Vector2(bx, by - 8.0), name_s, 13, Color(0.96, 0.36, 0.28, 0.95))
		var pct_s := "%d%%" % int(ceil(_boss_frac * 100.0)) if _boss_frac > 0.0 else "DOWN"
		_txt(ci, _font_b, Vector2(bx, by - 8.0), pct_s, 12, Color(COL_TEXT, 0.82), HORIZONTAL_ALIGNMENT_RIGHT, bw)
		ci.draw_rect(Rect2(bx - 1.0, by - 1.0, bw + 2.0, 8.0), Color(0.0, 0.0, 0.0, 0.62), true)
		ci.draw_rect(Rect2(bx, by, bw * clampf(_boss_ghost, 0.0, 1.0), 6.0), Color(0.96, 0.76, 0.34, 0.55), true)
		ci.draw_rect(Rect2(bx, by, bw * clampf(_boss_frac, 0.0, 1.0), 6.0), Color(0.86, 0.16, 0.12, 0.95), true)
		for k in range(1, 10):
			var tx := bx + bw * float(k) / 10.0
			ci.draw_line(Vector2(tx, by), Vector2(tx, by + 6.0), Color(0.0, 0.0, 0.0, 0.45), 1.0)
		ci.draw_rect(Rect2(bx - 1.0, by - 1.0, bw + 2.0, 8.0), Color(0.62, 0.20, 0.16, 0.7), false, 1.0)
	if _evac_t >= 0.0:
		var ey := by + 30.0
		var secs := int(ceil(_evac_t))
		var urgent := _evac_t <= 10.0 and _evac_t > 0.0
		var pulse := 0.65 + 0.35 * absf(sin(t_now * 6.0)) if urgent else 1.0
		var col := (COL_RED if urgent else COL_AMBER)
		var evac_s := "EVAC  T-%02d:%02d" % [int(secs / 60.0), secs % 60]
		var ew := _tw(_font_c, evac_s, 20)
		ci.draw_rect(Rect2(cx - ew * 0.5 - 12.0, ey - 19.0, ew + 24.0, 26.0), Color(0.02, 0.025, 0.03, 0.6), true)
		ci.draw_rect(Rect2(cx - ew * 0.5 - 12.0, ey - 19.0, 2.0, 26.0), Color(col, 0.9), true)
		_txt(ci, _font_c, Vector2(cx - ew * 0.5, ey), evac_s, 20, Color(col, pulse))
		if _evac_msg != "":
			_txt(ci, _font_b, Vector2(cx - 400.0, ey + 20.0), _evac_msg, 12, Color(COL_TEXT, 0.85), HORIZONTAL_ALIGNMENT_CENTER, 800.0)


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
	var head := BOOT_LINE.substr(0, int(round(float(BOOT_LINE.length()) * typed)))
	var caret := "_" if fmod(t, 0.24) < 0.12 and typed < 1.0 else ""
	_txt(ci, _font_b, Vector2(x0, y0), head + caret, 20, green)
	# Diagnostics that tick in under it
	var diags := [
		["SENSOR  1/2.8\" CMOS", "OK"],
		["IR-CUT FILTER", "NIGHT"],
		["STORAGE  64GB", "REC"],
		["EVIDENCE CHAIN  SHA-256", "SEALED"],
		["UPLINK  LTE-B14", "3 BARS"],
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
