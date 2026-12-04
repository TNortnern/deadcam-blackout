extends Control
class_name CampaignOverlay
## The campaign's own HUD layer, mounted in hud.campaign_overlay_mount: the black transition curtain, the bodycam
## subtitles with the comms speaker meter, the fading objective line and the chapter debrief card.

signal replay_requested
signal title_requested
signal continue_requested

const PREFS := "user://campaign_prefs.cfg"
const TOAST_HOLD := 4.6
const TOAST_FADE := 0.8
## Subtitle block sits below the [E] prompt (which HUD draws at about 0.70 of the height)
const SUB_TOP := 0.835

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
var _meter: Control = null
var _toast: Control = null
var _toast_label: Label = null
var _toast_t := -1.0
var _takedown: Label = null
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


class Meter extends Control:
	var level := 0.0
	var tint := Color(0.96, 0.76, 0.34)
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		for i in 9:
			var k := 0.25 + 0.75 * absf(sin(_t * (7.0 + float(i) * 1.37) + float(i) * 2.1))
			var h := 3.0 + 13.0 * level * k
			draw_rect(Rect2(float(i) * 5.0, 10.0 - h * 0.5, 3.0, h), Color(tint, 0.55 + 0.45 * level))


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
	_speaker_label = _label(_sub_root, hud._font_wide if hud else null, 11, Color(0.96, 0.76, 0.34))
	_meter = Meter.new()
	_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_meter.custom_minimum_size = Vector2(46, 20)
	_meter.size = Vector2(46, 20)
	_sub_root.add_child(_meter)
	_sub_label = _label(_sub_root, hud._font if hud else null, 18, Color(0.94, 0.95, 0.92))
	_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rect(_sub_label, 0.0, 0.0, 1.0, 1.0)
	_sub_label.offset_top = 22.0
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
	if _takedown.text != line:
		_takedown.text = line
	_takedown.visible = line != ""


func takedown_text() -> String:
	return _takedown.text if _takedown.visible else ""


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
	_progress.visible = true


func hide_progress() -> void:
	_progress.visible = false


func progress_visible() -> bool:
	return _progress != null and _progress.visible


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
	hide_debrief()
	hide_progress()
	hide_transit()
	set_curtain(0.0)
	_sub_root.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_N:
		set_subtitles(not subtitles_enabled)
		if hud and is_visible_in_tree():
			hud.show_toast("SUBTITLES %s" % ("ON" if subtitles_enabled else "OFF"), 1.8)


func _process(delta: float) -> void:
	if curtain_alpha != curtain_target:
		curtain_alpha = move_toward(curtain_alpha, curtain_target, _curtain_speed * delta)
		_apply_curtain()
	if _toast_t >= 0.0:
		_toast_t += delta
		var a := minf(1.0, _toast_t / 0.35) * (1.0 - clampf((_toast_t - TOAST_HOLD) / TOAST_FADE, 0.0, 1.0))
		_toast.modulate.a = a
		if _toast_t >= TOAST_HOLD + TOAST_FADE:
			_toast.visible = false
			_toast_t = -1.0
	var talking := voice != null and voice.current_id != ""
	_sub_root.visible = talking and subtitles_enabled
	if talking:
		var who := voice.speaker
		if _speaker_label.text != who or _sub_label.text != voice.text:
			_speaker_label.text = who
			_sub_label.text = voice.text
			_layout_subtitle()
		(_meter as Meter).level = voice.level()


func _layout_subtitle() -> void:
	var w := _sub_root.size.x
	if w <= 1.0:
		w = 920.0
	var font := _sub_label.get_theme_font("font")
	var text_w := font.get_string_size(_sub_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18).x
	var box_w := clampf(text_w + 56.0, 280.0, w)
	var lines := 1 + int(text_w > box_w - 40.0)
	_sub_back.position = Vector2((w - box_w) * 0.5, 0.0)
	_sub_back.size = Vector2(box_w, 30.0 + 26.0 * float(lines))
	var sp_w := _speaker_label.get_theme_font("font").get_string_size(_speaker_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11).x
	var x := (w - (sp_w + 8.0 + 46.0)) * 0.5
	_meter.position = Vector2(x, 4.0)
	_speaker_label.position = Vector2(x + 54.0, 5.0)
