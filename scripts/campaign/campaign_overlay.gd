extends Control
class_name CampaignOverlay
## The campaign's own HUD layer, mounted in hud.campaign_overlay_mount: the black transition curtain, the bodycam
## subtitles with the comms strip (a live waveform, tape reels and timecode for recordings, a signal readout for radio
## and PA traffic), the fading objective line, the chapter title card over the cold open, and the chapter debrief card.

signal replay_requested
signal title_requested
signal continue_requested

const PREFS := "user://campaign_prefs.cfg"
const TOAST_HOLD := 4.6
const TOAST_FADE := 0.8
## Subtitle block sits below the [E] prompt (which HUD draws at about 0.70 of the height)
const SUB_TOP := 0.835
const TINT_RADIO := Color(0.96, 0.76, 0.34)
const TINT_TAPE := Color(0.93, 0.90, 0.80)
const TINT_PA := Color(1.0, 0.50, 0.34)
const TINT_MIC := Color(0.80, 0.86, 0.84)
## Chapter title card: rises 0.5 s into the cold open, dissolves as the picture comes up (or after its hold)
const CARD_IN_DELAY := 0.5
const CARD_IN := 1.4
const CARD_OUT := 1.5
const CARD_MAX_HOLD := 7.5
const CARD_SHADER := """
shader_type canvas_item;
// Film-grain dissolve: every 2 x 2 grain cell of the card switches on (or off) at its own random point of `reveal`,
// so the title builds out of grain and crumbles back into it; a faint frame-rate flicker keeps it on film.
uniform float reveal : hint_range(0.0, 1.0) = 0.0;
float h12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
void fragment() {
	float step24 = floor(TIME * 24.0);
	vec2 cell = floor(FRAGCOORD.xy * 0.5);
	float g = h12(cell);
	float shimmer = h12(cell + vec2(step24 * 7.0, 1.3));
	float on = smoothstep(g - 0.1, g + 0.1, reveal * 1.2 - 0.1);
	float flicker = 0.93 + 0.07 * h12(vec2(step24, 3.7));
	COLOR.a *= on * flicker;
	COLOR.rgb *= 0.86 + 0.24 * shimmer;
}
"""

var hud: BodycamHUD = null
var voice: CampaignVoice = null
var subtitles_enabled := true
## 0 clear .. 1 black
var curtain_alpha := 0.0
var curtain_target := 0.0
var _curtain_speed := 1.0
var _curtain: ColorRect = null
var _sub_root: Control = null
var _sub_back: Panel = null
var _sub_label: Label = null
var _speaker_label: Label = null
var _comms: Comms = null
var _toast: Control = null
var _toast_label: Label = null
var _toast_t := -1.0
var _takedown: Label = null
var _takedown_on := false
var _card: PanelContainer = null
var _card_title: Label = null
var _card_sub: Label = null
var _card_grid: GridContainer = null
var _continue_btn: Button = null
var replay_btn: Button = null
var title_btn: Button = null
var _card_footer: Label = null
## The card shown over black while the campaign travels into the next chapter
var _transit: Control = null
var _transit_title: Label = null
var _transit_sub: Label = null
var _transit_detail: Label = null
var _transit_fill: ColorRect = null
## Top-centre countdown of a timed set piece
var _progress: Control = null
var _progress_label: Label = null
var _progress_fill: ColorRect = null
var _progress_on := false
## Chapter title card over the cold open
var _chapter: Control = null
var _chapter_num: Label = null
var _chapter_title: Label = null
var _chapter_sub: Label = null
var _chapter_mat: ShaderMaterial = null
var _chapter_t := -1.0
var _chapter_out := -1.0
var _chapter_shown := ""
## Speech envelope of the line on air (text cadence spread over its duration: web has no analyser on samples)
var _env := PackedFloat32Array()
var _env_line := ""


## The comms strip in front of the speaker name: what kind of channel the voice comes over and how loud it is right now.
## mic = the operator's own breath, radio = a transmission, pa = the facility tannoy, tape = a recording being played
## (spinning reels and a running timecode).
class Comms extends Control:
	const BARS := 26
	const BAR_W := 2.0
	const BAR_GAP := 1.2
	var kind := "mic"
	var tint := Color(0.80, 0.86, 0.84)
	var font: Font = null
	var tc_text := ""
	var level := 0.0
	var spin := 0.0
	var hist := PackedFloat32Array()
	var _acc := 0.0
	var _head := 0

	func _init() -> void:
		hist.resize(BARS)
		hist.fill(0.0)

	func clear() -> void:
		hist.fill(0.0)
		level = 0.0

	func push(dt: float, lvl: float) -> void:
		level = lvl
		spin += dt * (2.4 + 5.5 * lvl)
		_acc += dt
		while _acc >= 1.0 / 30.0:
			_acc -= 1.0 / 30.0
			hist[_head] = lvl
			_head = (_head + 1) % BARS
		queue_redraw()

	func glyph_width() -> float:
		match kind:
			"tape":
				return 29.0
			"radio", "pa":
				return 22.0
		return 15.0

	func tc_width() -> float:
		if tc_text == "" or font == null:
			return 0.0
		return font.get_string_size("TC 00:00:00:00", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10).x + 10.0

	func content_width() -> float:
		return glyph_width() + float(BARS) * (BAR_W + BAR_GAP) + tc_width()

	func _draw() -> void:
		var cy := size.y * 0.5
		match kind:
			"tape":
				# two reels with turning spokes (the take-up reel a little slower) and the tape run between them
				for k in 2:
					var c := Vector2(6.0 + 14.0 * float(k), cy)
					draw_arc(c, 5.4, 0.0, TAU, 20, Color(tint, 0.85), 1.3, true)
					draw_circle(c, 1.3, Color(tint, 0.9))
					for sp in 3:
						var a := spin * (1.0 if k == 0 else 0.74) + TAU * float(sp) / 3.0
						draw_line(c + Vector2.from_angle(a) * 1.9, c + Vector2.from_angle(a) * 4.7, Color(tint, 0.8), 1.1, true)
				draw_line(Vector2(6.0, cy + 5.4), Vector2(20.0, cy + 5.4), Color(tint, 0.5), 1.0)
			"radio":
				# signal strength: three to four bars while the transmission carries
				for k in 4:
					var bh := 3.0 + 3.0 * float(k)
					var on := float(k) <= 2.0 + level * 2.2
					draw_rect(Rect2(1.0 + 4.0 * float(k), cy + 6.0 - bh, 2.5, bh), Color(tint, 0.9 if on else 0.22))
			"pa":
				# loudspeaker horn and two sound arcs
				var pts := PackedVector2Array([Vector2(1.0, cy - 2.5), Vector2(5.0, cy - 2.5), Vector2(10.5, cy - 6.5),
						Vector2(10.5, cy + 6.5), Vector2(5.0, cy + 2.5), Vector2(1.0, cy + 2.5)])
				draw_colored_polygon(pts, Color(tint, 0.85))
				for k in 2:
					var arc_a := 0.3 + 0.6 * clampf(level * 2.2 - float(k) * 0.6, 0.0, 1.0)
					draw_arc(Vector2(10.5, cy), 3.5 + 3.5 * float(k), -0.85, 0.85, 8, Color(tint, arc_a), 1.2, true)
			_:
				# lapel mic capsule
				draw_circle(Vector2(5.0, cy - 1.5), 3.0, Color(tint, 0.85))
				draw_line(Vector2(5.0, cy + 1.5), Vector2(5.0, cy + 6.0), Color(tint, 0.7), 1.2)
				draw_arc(Vector2(5.0, cy - 1.0), 5.0, 0.25, PI - 0.25, 10, Color(tint, 0.5), 1.0, true)
		# live waveform history, oldest on the left, mirrored about the centre line
		var x0 := glyph_width()
		var half := size.y * 0.5 - 1.5
		for i in BARS:
			var v := hist[(_head + i) % BARS]
			var age := float(BARS - 1 - i) / float(BARS - 1)
			var hh := 0.8 + half * v
			var a := (0.30 + 0.70 * (1.0 - age * 0.65)) * (0.5 + 0.5 * v)
			draw_rect(Rect2(x0 + float(i) * (BAR_W + BAR_GAP), cy - hh, BAR_W, hh * 2.0), Color(tint, a))
		if tc_text != "" and font != null:
			var tx := x0 + float(BARS) * (BAR_W + BAR_GAP) + 8.0
			var pulse := 0.72 + 0.28 * level
			draw_string(font, Vector2(tx + 1.0, cy + 5.0), tc_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, Color(0, 0, 0, 0.8))
			draw_string(font, Vector2(tx, cy + 4.0), tc_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, Color(tint, pulse))


func setup(game_hud: BodycamHUD, voice_node: CampaignVoice) -> void:
	hud = game_hud
	voice = voice_node
	name = "CampaignOverlay"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cfg := ConfigFile.new()
	if cfg.load(PREFS) == OK:
		subtitles_enabled = bool(cfg.get_value("campaign", "subtitles", true))
	_build()


func set_subtitles(on: bool, persist := true) -> void:
	subtitles_enabled = on
	if persist:
		var cfg := ConfigFile.new()
		cfg.load(PREFS)
		cfg.set_value("campaign", "subtitles", on)
		cfg.save(PREFS)


func _font_or(f: Font) -> Font:
	return f if f != null else ThemeDB.fallback_font


func _label(parent: Control, font: Font, size_px: int, col: Color) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", _font_or(font))
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	parent.add_child(l)
	return l


func _rect(c: Control, l: float, t: float, r: float, b: float) -> void:
	c.anchor_left = l
	c.anchor_top = t
	c.anchor_right = r
	c.anchor_bottom = b
	c.offset_left = 0.0
	c.offset_top = 0.0
	c.offset_right = 0.0
	c.offset_bottom = 0.0


func _build() -> void:
	_curtain = ColorRect.new()
	_curtain.name = "Curtain"
	_curtain.color = Color(0, 0, 0, 1)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect(_curtain, 0.0, 0.0, 1.0, 1.0)
	_curtain.visible = false
	add_child(_curtain)
	_build_chapter_card()
	_build_transit()
	_build_progress()

	_sub_root = Control.new()
	_sub_root.name = "Subtitles"
	_sub_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect(_sub_root, 0.14, SUB_TOP, 0.86, 0.975)
	_sub_root.visible = false
	add_child(_sub_root)
	_sub_back = Panel.new()
	_sub_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.0, 0.0, 0.0, 0.52)
	sb.set_corner_radius_all(2)
	_sub_back.add_theme_stylebox_override("panel", sb)
	_sub_root.add_child(_sub_back)
	_speaker_label = _label(_sub_root, hud._font_wide if hud else null, 11, TINT_RADIO)
	_comms = Comms.new()
	_comms.name = "Comms"
	_comms.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_comms.font = _font_or(hud._font_wide if hud else null)
	_comms.size = Vector2(_comms.content_width(), 20.0)
	_sub_root.add_child(_comms)
	_sub_label = _label(_sub_root, hud._font if hud else null, 18, Color(0.94, 0.95, 0.92))
	_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rect(_sub_label, 0.0, 0.0, 1.0, 1.0)
	_sub_label.offset_top = 24.0
	_sub_label.offset_left = 16.0
	_sub_label.offset_right = -16.0

	_toast = Control.new()
	_toast.name = "ObjectiveToast"
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.position = Vector2(34.0, 104.0)
	_toast.size = Vector2(520.0, 40.0)
	_toast.visible = false
	add_child(_toast)
	var bar := ColorRect.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.color = Color(0.96, 0.76, 0.34, 0.95)
	bar.position = Vector2(0, 4)
	bar.size = Vector2(3, 22)
	_toast.add_child(bar)
	_toast_label = _label(_toast, hud._font_b if hud else null, 14, Color(0.92, 0.93, 0.89))
	_toast_label.position = Vector2(12, 5)

	# The takedown hint sits where the [E] prompt does: a sleeper is never an [E] item
	_takedown = _label(self, hud._font_b if hud else null, 15, Color(0.94, 0.95, 0.92))
	_takedown.name = "TakedownHint"
	_takedown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rect(_takedown, 0.2, 0.655, 0.8, 0.70)
	_takedown.visible = false

	_build_card()
	if TouchControls.active and hud:
		apply_touch_layout(true)
		set_touch_side_inset(hud.touch_side_inset)


## Touch mode (BodycamHUD.apply_touch_layout): debrief buttons at least 40 pt tall
func apply_touch_layout(on: bool) -> void:
	var tap_h := 40.0 * (hud.touch_u if hud else 1.0)
	for b in [_continue_btn, replay_btn, title_btn]:
		if b:
			(b as Button).custom_minimum_size = Vector2(170, maxf(38.0, tap_h) if on else 38.0)


## Touch mode: subtitles stay clear of the right thumb arc (symmetrically, so they stay centred)
func set_touch_side_inset(inset: float) -> void:
	if _sub_root == null:
		return
	var host: Node = self if is_inside_tree() else hud # setup() builds before the overlay joins the tree
	var w := host.get_viewport().get_visible_rect().size.x if host != null and host.is_inside_tree() else 1280.0
	var extra := maxf(0.0, inset - w * 0.14 + (24.0 if inset > 0.0 else 0.0))
	_sub_root.offset_left = extra
	_sub_root.offset_right = -extra


func _build_card() -> void:
	var center := CenterContainer.new()
	center.name = "DebriefCenter"
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect(center, 0.0, 0.0, 1.0, 1.0)
	add_child(center)
	_card = PanelContainer.new()
	_card.name = "Debrief"
	_card.custom_minimum_size = Vector2(520, 0)
	if hud:
		_card.add_theme_stylebox_override("panel", hud._make_card_style(Color(0.56, 0.90, 0.62, 0.9)))
	_card.visible = false
	center.add_child(_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	_card.add_child(col)
	_card_title = _label(col, hud._font_title if hud else null, 28, Color(0.94, 0.96, 0.92))
	_card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_sub = _label(col, hud._font_wide if hud else null, 12, Color(0.96, 0.76, 0.34))
	_card_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(HSeparator.new())
	_card_grid = GridContainer.new()
	_card_grid.columns = 2
	_card_grid.add_theme_constant_override("h_separation", 40)
	_card_grid.add_theme_constant_override("v_separation", 6)
	_card_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(_card_grid)
	col.add_child(HSeparator.new())
	_card_footer = _label(col, hud._font_wide if hud else null, 12, Color(0.62, 0.66, 0.64))
	_card_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_footer.visible = false
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 14)
	col.add_child(btns)
	_continue_btn = _button(btns, "CONTINUE", true)
	_continue_btn.pressed.connect(_on_continue_pressed)
	replay_btn = _button(btns, "REPLAY CHAPTER", false)
	replay_btn.pressed.connect(func(): replay_requested.emit())
	title_btn = _button(btns, "RETURN TO TITLE", false)
	title_btn.pressed.connect(func(): title_requested.emit())


func _button(parent: Control, caption: String, primary: bool) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(170, 38)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	if hud:
		hud._style_button(b, primary, 13)
	parent.add_child(b)
	return b


# ---- curtain ---------------------------------------------------------------------------------------------------------

func set_curtain(a: float) -> void:
	curtain_alpha = clampf(a, 0.0, 1.0)
	curtain_target = curtain_alpha
	_apply_curtain()


func fade_curtain(a: float, duration: float) -> void:
	curtain_target = clampf(a, 0.0, 1.0)
	_curtain_speed = 1.0 / maxf(duration, 0.01)


func _apply_curtain() -> void:
	if _curtain == null:
		return
	_curtain.visible = curtain_alpha > 0.001
	_curtain.color = Color(0, 0, 0, curtain_alpha)


# ---- chapter title card ----------------------------------------------------------------------------------------------

func _build_chapter_card() -> void:
	_chapter = Control.new()
	_chapter.name = "ChapterCard"
	_chapter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect(_chapter, 0.0, 0.0, 1.0, 1.0)
	_chapter.visible = false
	var sh := Shader.new()
	sh.code = CARD_SHADER
	_chapter_mat = ShaderMaterial.new()
	_chapter_mat.shader = sh
	_chapter.material = _chapter_mat
	add_child(_chapter)
	_chapter_num = _label(_chapter, hud._font_wide if hud else null, 12, Color(0.96, 0.76, 0.34, 0.92))
	_chapter_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rect(_chapter_num, 0.1, 0.405, 0.9, 0.44)
	_chapter_title = _label(_chapter, hud._font_title if hud else null, 34, Color(0.93, 0.94, 0.91))
	_chapter_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rect(_chapter_title, 0.05, 0.44, 0.95, 0.515)
	var rule := ColorRect.new()
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.color = Color(0.96, 0.76, 0.34, 0.55)
	_rect(rule, 0.44, 0.528, 0.56, 0.5295)
	_chapter.add_child(rule)
	_chapter_sub = _label(_chapter, hud._font_wide if hud else null, 10, Color(0.62, 0.66, 0.64, 0.9))
	_chapter_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rect(_chapter_sub, 0.1, 0.542, 0.9, 0.575)
	for c in _chapter.get_children():
		(c as CanvasItem).use_parent_material = true


func _director() -> Node:
	if hud == null:
		return null
	var gm := hud.get_parent()
	if gm == null or not ("campaign" in gm):
		return null
	var d = gm.get("campaign")
	return d if (d != null and is_instance_valid(d)) else null


## Starts the title card for chapter `ch` (a ChapterDef). Public so a harness or a chapter hook can show it on demand.
func show_chapter_card(ch: Object) -> void:
	if ch == null:
		return
	var num := int(ch.call("number")) if ch.has_method("number") else 0
	var full := str(ch.call("title")) if ch.has_method("title") else ""
	var parts := full.split("·")
	var name_part := parts[parts.size() - 1].strip_edges() if parts.size() > 0 else full
	_chapter_num.text = ("CHAPTER  %d" % num) if num > 0 else ""
	_chapter_title.text = name_part
	_chapter_sub.text = str(ch.call("unit_stamp")) if ch.has_method("unit_stamp") else ""
	_chapter_t = 0.0
	_chapter_out = -1.0
	_chapter_mat.set_shader_parameter("reveal", 0.0)
	_chapter.visible = true


func chapter_card_visible() -> bool:
	return _chapter != null and _chapter.visible


func _tick_chapter_card(delta: float) -> void:
	if _chapter_t < 0.0:
		var d := _director()
		if d == null or bool(d.get("loading")) or _transit.visible or _card.visible:
			return
		var ot = d.get("_open_t")
		if ot == null or float(ot) < 0.0 or curtain_alpha < 0.98:
			return
		var ch = d.call("chapter")
		if ch == null or not ch.has_method("id"):
			return
		# once per chapter start (a replay starts a new generation and shows it again)
		var cid := "%s#%s" % [str(ch.call("id")), str(d.get("_generation"))]
		if cid == _chapter_shown:
			return
		_chapter_shown = cid
		show_chapter_card(ch)
		return
	_chapter_t += delta
	var rise := clampf((_chapter_t - CARD_IN_DELAY) / CARD_IN, 0.0, 1.0)
	# it dissolves as soon as the picture starts to come up, or after its hold if the curtain stays down
	if _chapter_out < 0.0 and (curtain_alpha < 0.97 or _chapter_t > CARD_MAX_HOLD):
		_chapter_out = 0.0
	var fall := 0.0
	if _chapter_out >= 0.0:
		_chapter_out += delta
		fall = clampf(_chapter_out / CARD_OUT, 0.0, 1.0)
	_chapter_mat.set_shader_parameter("reveal", rise * (1.0 - fall))
	if fall >= 1.0:
		_chapter.visible = false
		_chapter_t = -1.0
		_chapter_out = -1.0


func _hide_chapter_card() -> void:
	_chapter_t = -1.0
	_chapter_out = -1.0
	if _chapter:
		_chapter.visible = false


# ---- objective -------------------------------------------------------------------------------------------------------

func show_objective(line: String) -> void:
	if line == "":
		_toast.visible = false
		_toast_t = -1.0
		return
	_toast_label.text = line
	_toast_t = 0.0
	_toast.visible = true
	_toast.modulate.a = 0.0


func objective_visible() -> bool:
	return _toast.visible


func objective_text() -> String:
	return _toast_label.text


# ---- takedown hint ---------------------------------------------------------------------------------------------------

func show_takedown(line: String) -> void:
	if TouchControls.active:
		line = BodycamHUD._strip_key_tokens(line)
	if line != "":
		if _takedown.text != line:
			_takedown.text = line
		if not _takedown.visible:
			_takedown.modulate.a = 0.0
			_takedown.visible = true
	_takedown_on = line != ""


func takedown_text() -> String:
	return _takedown.text if _takedown_on else ""


# ---- chapter transit -------------------------------------------------------------------------------------------------

func _build_transit() -> void:
	_transit = Control.new()
	_transit.name = "Transit"
	_transit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect(_transit, 0.0, 0.0, 1.0, 1.0)
	_transit.visible = false
	add_child(_transit)
	_transit_title = _label(_transit, hud._font_title if hud else null, 28, Color(0.94, 0.96, 0.92))
	_transit_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rect(_transit_title, 0.05, 0.40, 0.95, 0.46)
	_transit_sub = _label(_transit, hud._font_wide if hud else null, 12, Color(0.96, 0.76, 0.34))
	_transit_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rect(_transit_sub, 0.05, 0.47, 0.95, 0.50)
	var track := ColorRect.new()
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.color = Color(1.0, 1.0, 1.0, 0.12)
	_rect(track, 0.34, 0.545, 0.66, 0.549)
	_transit.add_child(track)
	_transit_fill = ColorRect.new()
	_transit_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transit_fill.color = Color(0.96, 0.76, 0.34, 0.95)
	_rect(_transit_fill, 0.0, 0.0, 0.0, 1.0)
	track.add_child(_transit_fill)
	_transit_detail = _label(_transit, hud._font if hud else null, 12, Color(0.52, 0.56, 0.54))
	_transit_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rect(_transit_detail, 0.05, 0.565, 0.95, 0.60)


func show_transit(card_title: String, card_sub: String) -> void:
	_hide_chapter_card()
	_transit_title.text = card_title
	_transit_sub.text = card_sub
	_transit.visible = true
	set_transit_progress(0.0, "")


func set_transit_progress(p: float, detail: String) -> void:
	_transit_fill.anchor_right = clampf(p, 0.0, 1.0)
	_transit_detail.text = detail


func hide_transit() -> void:
	_transit.visible = false


func transit_visible() -> bool:
	return _transit != null and _transit.visible


# ---- timed set pieces ------------------------------------------------------------------------------------------------

func _build_progress() -> void:
	_progress = Control.new()
	_progress.name = "Progress"
	_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect(_progress, 0.35, 0.075, 0.65, 0.14)
	_progress.visible = false
	add_child(_progress)
	_progress_label = _label(_progress, hud._font_b if hud else null, 14, Color(0.94, 0.95, 0.92))
	_progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rect(_progress_label, 0.0, 0.0, 1.0, 0.62)
	var track := ColorRect.new()
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.color = Color(0.0, 0.0, 0.0, 0.62)
	_rect(track, 0.0, 0.72, 1.0, 0.84)
	_progress.add_child(track)
	_progress_fill = ColorRect.new()
	_progress_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress_fill.color = Color(0.93, 0.30, 0.18, 0.95)
	_rect(_progress_fill, 0.0, 0.0, 0.0, 1.0)
	track.add_child(_progress_fill)


## `frac` 0..1 done, `seconds_left` shown as a countdown.
func show_progress(label: String, frac: float, seconds_left: float) -> void:
	var s := maxi(0, int(ceil(seconds_left)))
	var line := "%s   %d:%02d" % [label, s / 60, s % 60]
	if _progress_label.text != line:
		_progress_label.text = line
	_progress_fill.anchor_right = clampf(frac, 0.0, 1.0)
	if not _progress.visible:
		_progress.modulate.a = 0.0
		_progress.visible = true
	_progress_on = true


func hide_progress() -> void:
	_progress_on = false


func progress_visible() -> bool:
	return _progress != null and _progress_on


func progress_text() -> String:
	return _progress_label.text


# ---- debrief ---------------------------------------------------------------------------------------------------------

## One press only: the chapter change it starts hides the card a moment later.
func _on_continue_pressed() -> void:
	if _continue_btn.disabled:
		return
	_continue_btn.disabled = true
	continue_requested.emit()


## `footer` is a closing line under the figures (the end of what is available).
func show_debrief(card_title: String, card_sub: String, rows: Array, has_next: bool, footer := "") -> void:
	_card_title.text = card_title
	_card_sub.text = card_sub
	for c in _card_grid.get_children():
		c.queue_free()
	for r: Array in rows:
		var k := _label(_card_grid, hud._font_wide if hud else null, 12, Color(0.62, 0.66, 0.64))
		k.text = str(r[0])
		var v := _label(_card_grid, hud._font_b if hud else null, 15, Color(0.94, 0.95, 0.92))
		v.text = str(r[1])
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.custom_minimum_size = Vector2(120, 0)
	_continue_btn.visible = has_next
	_continue_btn.disabled = false
	_card_footer.text = footer
	_card_footer.visible = footer != ""
	title_btn.text = "RETURN TO TITLE" if has_next else "MAIN MENU"
	_card.visible = true


func hide_debrief() -> void:
	if _card:
		_card.visible = false
		# the figures go with the card: a chapter change leaves the node count where it started
		for c in _card_grid.get_children():
			c.queue_free()


func debrief_visible() -> bool:
	return _card != null and _card.visible


func debrief_rows() -> Array:
	var out: Array = []
	var cells: Array = []
	for c in _card_grid.get_children():
		if not c.is_queued_for_deletion():
			cells.append((c as Label).text)
	for i in range(0, cells.size() - 1, 2):
		out.append([cells[i], cells[i + 1]])
	return out


# ---- subtitles -------------------------------------------------------------------------------------------------------

func subtitle_visible() -> bool:
	return _sub_root.visible


func subtitle_text() -> String:
	return _sub_label.text


func reset() -> void:
	show_objective("")
	show_takedown("")
	_takedown.visible = false
	hide_debrief()
	hide_progress()
	_progress.visible = false
	hide_transit()
	_hide_chapter_card()
	set_curtain(0.0)
	_sub_root.visible = false
	_env_line = ""
	if _comms:
		_comms.clear()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_N:
		set_subtitles(not subtitles_enabled)
		if hud and is_visible_in_tree():
			hud.show_toast("SUBTITLES %s" % ("ON" if subtitles_enabled else "OFF"), 1.8)


func _process(delta: float) -> void:
	if curtain_alpha != curtain_target:
		curtain_alpha = move_toward(curtain_alpha, curtain_target, _curtain_speed * delta)
		_apply_curtain()
	_tick_chapter_card(delta)
	if _toast_t >= 0.0:
		_toast_t += delta
		var rise := minf(1.0, _toast_t / 0.35)
		var a := rise * (1.0 - clampf((_toast_t - TOAST_HOLD) / TOAST_FADE, 0.0, 1.0))
		_toast.modulate.a = a
		# slides in from the left edge as it fades up (eased), drifts a touch left again as it goes
		var ease_in := 1.0 - pow(1.0 - rise, 3.0)
		_toast.position.x = 34.0 - 14.0 * (1.0 - ease_in) - 6.0 * clampf((_toast_t - TOAST_HOLD) / TOAST_FADE, 0.0, 1.0)
		if _toast_t >= TOAST_HOLD + TOAST_FADE:
			_toast.visible = false
			_toast_t = -1.0
	# takedown hint and set-piece countdown fade instead of popping
	if _takedown.visible:
		_takedown.modulate.a = move_toward(_takedown.modulate.a, 1.0 if _takedown_on else 0.0, delta * 7.0)
		if not _takedown_on and _takedown.modulate.a <= 0.0:
			_takedown.visible = false
	if _progress.visible:
		_progress.modulate.a = move_toward(_progress.modulate.a, 1.0 if _progress_on else 0.0, delta * 4.0)
		if not _progress_on and _progress.modulate.a <= 0.0:
			_progress.visible = false
	var talking := voice != null and voice.current_id != ""
	_sub_root.visible = talking and subtitles_enabled
	if talking:
		var who := voice.speaker
		if _speaker_label.text != who or _sub_label.text != voice.text or _env_line != voice.current_id:
			_speaker_label.text = who
			_sub_label.text = voice.text
			_begin_line()
			_layout_subtitle()
		var lvl := _envelope_at(voice.elapsed, voice.duration)
		if _comms.kind == "radio" or _comms.kind == "pa":
			lvl = maxf(lvl, (0.05 + 0.06 * randf()) * clampf(minf(voice.elapsed, voice.duration - voice.elapsed) * 6.0, 0.0, 1.0))
		_comms.push(delta, lvl)
		if _comms.tc_text != "":
			_comms.tc_text = _timecode(voice.elapsed)
		# the block fades up at the start of a line and down over its last moment (it stays logically visible)
		var fade_up := clampf(voice.elapsed / 0.18, 0.0, 1.0)
		var fade_dn := clampf((voice.duration - voice.elapsed) / 0.22, 0.0, 1.0)
		_sub_root.modulate.a = minf(fade_up, fade_dn)
	elif _env_line != "":
		_env_line = ""
		_comms.clear()


## A new line is on air: channel kind, tint, timecode and the speech envelope from its text cadence.
func _begin_line() -> void:
	_env_line = voice.current_id
	var kind := _comms_kind()
	_comms.kind = kind
	var tint := TINT_MIC
	match kind:
		"radio":
			tint = TINT_RADIO
		"tape":
			tint = TINT_TAPE
		"pa":
			tint = TINT_PA
	_comms.tint = tint
	_comms.tc_text = "" if kind == "mic" else _timecode(0.0)
	_comms.clear()
	_speaker_label.add_theme_color_override("font_color", tint)
	_build_envelope(voice.text)


func _comms_kind() -> String:
	var line: Dictionary = VoiceManifest.LINES.get(voice.current_id, {})
	var cue := str(line.get("cue", "breath"))
	var who := voice.speaker.to_upper()
	if who.ends_with("// PA") or who.ends_with(" PA"):
		return "pa"
	if cue == "tape":
		return "tape"
	if cue == "radio":
		return "radio"
	return "mic"


## Recording timecode (24 fps frames): TC HH:MM:SS:FF from the start of the line.
func _timecode(t: float) -> String:
	var tt := maxf(t, 0.0)
	var ff := int(tt * 24.0) % 24
	var ss := floori(tt) % 60
	var mm := floori(tt / 60.0) % 60
	return "TC 00:%02d:%02d:%02d" % [mm, ss, ff]


## Speech cadence from the subtitle: letters carry level (vowels the most), spaces dip, punctuation is silence.
func _build_envelope(text: String) -> void:
	_env = PackedFloat32Array()
	for i in text.length():
		var ch := text[i]
		if ch == " ":
			_env.append(0.3)
		elif ch == "," or ch == ";" or ch == ":":
			for _k in 3:
				_env.append(0.0)
		elif ch == "." or ch == "!" or ch == "?":
			for _k in 6:
				_env.append(0.0)
		elif ch == "-":
			for _k in 4:
				_env.append(0.0)
		else:
			_env.append(0.95 if "AEIOUYaeiouy".contains(ch) else 0.62)
	if _env.is_empty():
		_env.append(0.5)


func _envelope_at(elapsed: float, duration: float) -> float:
	if _env.is_empty():
		return 0.0
	var speech := maxf(duration - 0.45, 0.3)
	var u := clampf((elapsed - 0.15) / speech, 0.0, 0.9999)
	var fi := u * float(_env.size())
	var i0 := int(fi)
	var v := lerpf(_env[i0], _env[mini(i0 + 1, _env.size() - 1)], fi - float(i0))
	# syllable flutter so a held vowel still moves
	v *= 0.76 + 0.24 * absf(sin(elapsed * 23.0 + float(i0) * 1.3))
	var fade := clampf(minf(elapsed, duration - elapsed) * 5.0, 0.0, 1.0)
	return clampf(v * fade, 0.0, 1.0)


func _layout_subtitle() -> void:
	var w := _sub_root.size.x
	if w <= 1.0:
		w = 920.0
	var font := _sub_label.get_theme_font("font")
	var text_w := font.get_string_size(_sub_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18).x
	var sp_w := _speaker_label.get_theme_font("font").get_string_size(_speaker_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11).x
	var cw := _comms.content_width()
	var row_w := cw + 10.0 + sp_w
	var box_w := clampf(maxf(text_w + 56.0, row_w + 40.0), 280.0, w)
	var lines := 1 + int(text_w > box_w - 40.0)
	_sub_back.position = Vector2((w - box_w) * 0.5, 0.0)
	_sub_back.size = Vector2(box_w, 32.0 + 26.0 * float(lines))
	var x := (w - row_w) * 0.5
	_comms.position = Vector2(x, 3.0)
	_comms.size = Vector2(cw, 20.0)
	_speaker_label.position = Vector2(x + cw + 10.0, 5.0)
