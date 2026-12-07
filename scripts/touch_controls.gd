class_name TouchControls
extends Control
## Mobile-web touch layer: floating move stick, drag look and a right-thumb button arc, drawn in the AXON bodycam
## style. It exists only on coarse-pointer touch devices (the web shell's window.__dcTouch), with the saved
## TOUCH CONTROLS setting (AUTO / ON / OFF, mirrored to localStorage 'deadcam.touch'), with ?touch=1 in the URL, or with
## the `-- --touch` command line flag for testing. Desktop browsers and native builds never instantiate it.
##
## It is mounted in BodycamHUD's CanvasLayer right after the campaign overlay mount, so every menu built after it
## draws above it. It redraws only when its state changes, and it never touches the mouse path: drags call
## PlayerBodycam.apply_look_delta(), buttons press actions or synthesize the same physical keys the keyboard sends.

const SETTINGS_PATH := "user://deadcam_settings.cfg"
const MODE_NAMES: Array[String] = ["AUTO", "ON", "OFF"]
const MODE_AUTO := 0
const MODE_ON := 1
const MODE_OFF := 2

## Mouse-button bindings lifted off these actions while the touch layer is active (touch-to-mouse emulation would
## otherwise fire the gun under every joystick or look finger), put back verbatim when it goes away.
const MOUSE_ISOLATED_ACTIONS: Array[String] = ["fire", "aim", "melee"]

const STICK_R_PT := 52.0
const SPRINT_K := 1.35 # dragging past 1.35x the stick radius deliberately engages sprint
const STICK_DEADZONE := 0.10
const STICK_ZONE_W := 0.48 # entire left 48 % of the screen is movement/flashlight only — NEVER camera look
const STICK_ZONE_TOP := 0.08 # keep only the very top strip clear of stick starts
const HIT_SLOP := 1.25
const TAP_HOLD_S := 0.09 # synthesized taps stay down long enough for process and physics frames to see them
## Touch look in mouse-pixel equivalents per CSS point (mouse_sens is 0.0022 rad/px x the user sensitivity, so one
## point of drag turns 0.0055 rad = 0.32 degrees at sensitivity 1.0)
const LOOK_PER_PT := 2.5
## Guard against browser/WebGL touch-teleport jumps on multi-touch or first-move frames (in CSS points per event)
const LOOK_JUMP_REJECT_PT := 160.0
const LOOK_STEP_CLAMP_PT := 64.0

const COL_RING := Color(0.92, 0.93, 0.90)
const COL_AMBER := Color(1.0, 0.71, 0.28)
const COL_FILL := Color(0.02, 0.025, 0.03)
const IDLE_A := 0.35

static var active: bool = false

static var _probed := false
static var _web_auto := false
static var _web_query := ""
static var _saved_mouse: Dictionary = {} # action -> Array[InputEvent]

var hud: BodycamHUD

var _u := 1.0
var _vr := Vector2(1280, 720)
var _look_gain := 1.0
var _stick_r := 52.0
## id -> {"c": Vector2, "r": float, "rect": Rect2 (rect buttons), "label": String}
var _btns: Dictionary = {}
var _own: Dictionary = {} # finger index -> {"kind": "stick" | "look" | "btn" | "ignore", "id": String}
var _last_pos: Dictionary = {} # finger index -> last Vector2 position in viewport coords (avoids spiky Web sd.relative)
var _held_actions: Dictionary = {} # action -> true (pressed through Input.action_press)
var _held_keys: Dictionary = {} # Key -> true (synthesized physical key down)
var _tap_release: Dictionary = {} # Key -> seconds left before its synthesized release
var _btn_down: Dictionary = {} # id -> finger index

var _has_stick := false
var _stick_finger := -1
var _has_look := false
var _look_finger := -1
var _stick_home := Vector2.ZERO
var _stick_origin := Vector2.ZERO
var _stick_vec := Vector2.ZERO # raw offset in logical px
var _zero_finger_s := 0.0
var _finger_poll_accum := 0.0
var _sprinting := false
var _ads_latched := false
var _crouch_latched := false
var _guard_mode := false
var _use_vis := false
var _live := false
var _sig := ""
var _pulse_t := 0.0

# Counters for the verification harness
var dbg_look_events := 0
var dbg_last_look := Vector2.ZERO


# ---- detection / settings (static) -----------------------------------------------------------------------------------

static func cli_forced() -> bool:
	return OS.get_cmdline_user_args().has("--touch")


## True where the TOUCH CONTROLS setting row exists (it reuses the web-only V-SYNC row; native only under --touch)
static func settings_row_enabled() -> bool:
	return OS.has_feature("web") or cli_forced()


static func _probe_web() -> void:
	if _probed:
		return
	_probed = true
	if not OS.has_feature("web") or not ClassDB.class_exists("JavaScriptBridge"):
		return
	var js := ("(function(){try{var t=window.__dcTouch||{};var q=new URLSearchParams(location.search).get('touch')||'';"
			+ "return (t.auto?'1':'0')+'|'+q;}catch(e){return '0|';}})()")
	var r: Variant = JavaScriptBridge.eval(js, true)
	if typeof(r) == TYPE_STRING:
		var parts := (r as String).split("|")
		_web_auto = parts.size() > 0 and parts[0] == "1"
		_web_query = parts[1] if parts.size() > 1 else ""


## Raw device detection on the web (coarse touch-primary pointer, no hover), independent of the setting
static func is_mobile_web() -> bool:
	if not OS.has_feature("web"):
		return false
	_probe_web()
	return _web_auto


static func load_mode() -> int:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) != OK:
		return MODE_AUTO
	return clampi(int(cf.get_value("game", "touch_controls", MODE_AUTO)), MODE_AUTO, MODE_OFF)


static func save_mode(m: int) -> void:
	m = clampi(m, MODE_AUTO, MODE_OFF)
	var cf := ConfigFile.new()
	cf.load(SETTINGS_PATH)
	cf.set_value("game", "touch_controls", m)
	cf.save(SETTINGS_PATH)
	if OS.has_feature("web") and ClassDB.class_exists("JavaScriptBridge"):
		var js := "try{localStorage.removeItem('deadcam.touch');}catch(e){}"
		if m == MODE_ON:
			js = "try{localStorage.setItem('deadcam.touch','1');}catch(e){}"
		elif m == MODE_OFF:
			js = "try{localStorage.setItem('deadcam.touch','0');}catch(e){}"
		JavaScriptBridge.eval(js, true)


## Whether the touch layer should exist. Native builds and desktop browsers answer false without touching anything,
## unless --touch (native test flag), ?touch=1 or the saved ON setting asks for it.
static func detect() -> bool:
	var cli := cli_forced()
	if not OS.has_feature("web") and not cli:
		return false
	if cli:
		return true
	_probe_web()
	if _web_query == "1":
		return true
	if _web_query == "0":
		return false
	match load_mode():
		MODE_ON:
			return true
		MODE_OFF:
			return false
	return _web_auto


static func mode_label() -> String:
	var m := load_mode()
	if m == MODE_AUTO:
		return "AUTO  (%s)" % ("ON" if detect() else "OFF")
	return MODE_NAMES[m]


## The page's size in CSS points (the unit touch targets are designed in)
static func css_size() -> Vector2:
	if OS.has_feature("web") and ClassDB.class_exists("JavaScriptBridge"):
		var r: Variant = JavaScriptBridge.eval("(function(){return Math.max(1,window.innerWidth||0)+'x'+Math.max(1,window.innerHeight||0);})()", true)
		if typeof(r) == TYPE_STRING:
			var p := (r as String).split("x")
			if p.size() == 2 and float(p[0]) > 0.0 and float(p[1]) > 0.0:
				return Vector2(float(p[0]), float(p[1]))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--touch-css="):
			var p2 := a.substr(12).split("x")
			if p2.size() == 2 and float(p2[0]) > 0.0 and float(p2[1]) > 0.0:
				return Vector2(float(p2[0]), float(p2[1]))
	var ws := Vector2(DisplayServer.window_get_size())
	return ws / maxf(DisplayServer.screen_get_scale(), 1.0)


static func _isolate_mouse_bindings(on: bool) -> void:
	if on:
		for a in MOUSE_ISOLATED_ACTIONS:
			if _saved_mouse.has(a) or not InputMap.has_action(a):
				continue
			var lifted: Array[InputEvent] = []
			for ev in InputMap.action_get_events(a):
				if ev is InputEventMouseButton:
					lifted.append(ev)
			for ev in lifted:
				InputMap.action_erase_event(a, ev)
			_saved_mouse[a] = lifted
	else:
		for a in _saved_mouse.keys():
			if not InputMap.has_action(a):
				continue
			for ev in (_saved_mouse[a] as Array):
				if not InputMap.action_has_event(a, ev):
					InputMap.action_add_event(a, ev)
		_saved_mouse.clear()


# ---- lifecycle ---------------------------------------------------------------------------------------------------------

func _init() -> void:
	name = "TouchControls"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	active = true
	_isolate_mouse_bindings(true)
	get_viewport().size_changed.connect(_relayout)
	_relayout()


func _exit_tree() -> void:
	shutdown()


## Releases everything and hands the mouse bindings back (also called when the setting turns the layer off)
func shutdown() -> void:
	_release_all()
	_isolate_mouse_bindings(false)
	active = false
	if hud:
		hud.set_touch_side_inset(0.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_all()


func _gm() -> Node:
	return hud.get_parent() if hud else null


func _player() -> PlayerBodycam:
	var gm := _gm()
	if gm == null:
		return null
	var p: Variant = gm.get("player")
	return p as PlayerBodycam if p is PlayerBodycam and is_instance_valid(p) else null


func is_live() -> bool:
	return _live


func _compute_live() -> bool:
	var gm := _gm()
	var p := _player()
	if gm == null or p == null or hud == null:
		return false
	if not bool(gm.get("game_active")) or not p.input_enabled or p.dead or get_tree().paused:
		return false
	if hud.is_any_menu_open() or hud.is_loading_active():
		return false
	return true


# ---- layout ------------------------------------------------------------------------------------------------------------

func _relayout() -> void:
	_vr = get_viewport().get_visible_rect().size
	var css := css_size()
	_u = _vr.x / maxf(css.x, 1.0)
	_look_gain = LOOK_PER_PT / _u
	_stick_r = STICK_R_PT * _u
	_stick_home = Vector2(92.0 * _u, _vr.y - 96.0 * _u)
	var u := _u
	var fire := Vector2(_vr.x - 66.0 * u, _vr.y - 74.0 * u)
	_btns.clear()
	_add_circle("fire", fire, 36.0, "FIRE")
	_add_circle("ads", fire + Vector2(-22.0, -86.0) * u, 26.0, "ADS")
	_add_circle("reload", fire + Vector2(-90.0, -6.0) * u, 23.0, "RELOAD")
	_add_circle("melee", fire + Vector2(-82.0, -66.0) * u, 23.0, "MELEE")
	_add_circle("crouch", fire + Vector2(-152.0, 10.0) * u, 22.0, "CROUCH")
	_add_circle("grenade", fire + Vector2(-146.0, -52.0) * u, 21.0, "NADE")
	_add_circle("use", fire + Vector2(-64.0, -150.0) * u, 29.0, "USE")
	var sw_c := fire + Vector2(18.0, -150.0) * u
	var sw_sz := Vector2(70.0, 36.0) * u
	_btns["swap"] = {"c": sw_c, "r": 0.0, "rect": Rect2(sw_c - sw_sz * 0.5, sw_sz), "label": "SWAP"}
	_add_circle("flashlight", Vector2(35.0 * u, _vr.y * 0.40), 21.0, "LIGHT")
	_add_circle("pause", Vector2(_vr.x - 34.0 * u, 104.0 + 20.0 * u), 20.0, "PAUSE")
	# Bottom-corner HUD blocks move left of the arc's leftmost button (CROUCH) so ammo never sits under a thumb
	var arc_left: float = (_btns["crouch"]["c"] as Vector2).x - 22.0 * u
	if hud:
		hud.set_touch_side_inset(maxf(0.0, _vr.x - BodycamHUD.MARGIN - (arc_left - 10.0 * u)), u)
	_sig = ""
	queue_redraw()


func _add_circle(id: String, c: Vector2, r_pt: float, label: String) -> void:
	_btns[id] = {"c": c, "r": r_pt * _u, "label": label}


func _btn_visible(id: String) -> bool:
	if id == "use":
		return _use_vis or _btn_down.has("use")
	return true


func _hit_button(pos: Vector2) -> String:
	var best := ""
	var best_d := INF
	for id in _btns.keys():
		if not _btn_visible(id) or _btn_down.has(id):
			continue
		var b: Dictionary = _btns[id]
		var c: Vector2 = b["c"]
		if b.has("rect"):
			var r: Rect2 = b["rect"]
			var grown := r.grow_individual(r.size.x * (HIT_SLOP - 1.0) * 0.5, r.size.y * (HIT_SLOP - 1.0) * 0.5,
					r.size.x * (HIT_SLOP - 1.0) * 0.5, r.size.y * (HIT_SLOP - 1.0) * 0.5)
			if grown.has_point(pos):
				var d := pos.distance_to(c)
				if d < best_d:
					best_d = d
					best = id
		else:
			var d2 := pos.distance_to(c)
			if d2 <= float(b["r"]) * HIT_SLOP and d2 / float(b["r"]) < best_d:
				best_d = d2 / float(b["r"])
				best = id
	return best


func _in_stick_zone(pos: Vector2) -> bool:
	return pos.x < _vr.x * STICK_ZONE_W and pos.y > _vr.y * STICK_ZONE_TOP


# ---- input router ------------------------------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not _live:
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and not st.canceled:
			_finger_down(st.index, st.position)
		else:
			_finger_up(st.index)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_finger_drag(sd.index, sd.position, sd.relative)
		get_viewport().set_input_as_handled()


func _finger_down(idx: int, pos: Vector2) -> void:
	if _own.has(idx):
		_finger_up(idx)
	_last_pos[idx] = pos
	_zero_finger_s = 0.0
	var id := _hit_button(pos)
	if id != "":
		_own[idx] = {"kind": "btn", "id": id}
		_btn_down[id] = idx
		_on_button(id, true)
	elif pos.x < _vr.x * STICK_ZONE_W:
		# Entire left 48 % of screen belongs exclusively to movement (never falls through to camera look, so a palm
		# graze, re-touch or upper-left thumb placement can NEVER make the camera spaz).
		if pos.y > _vr.y * STICK_ZONE_TOP and not _has_stick:
			_own[idx] = {"kind": "stick", "id": ""}
			_has_stick = true
			_stick_finger = idx
			_stick_origin = pos
			_stick_vec = Vector2.ZERO
			_apply_stick()
		else:
			_own[idx] = {"kind": "ignore", "id": ""}
	elif not _has_look:
		_own[idx] = {"kind": "look", "id": ""}
		_has_look = true
		_look_finger = idx
	else:
		_own[idx] = {"kind": "ignore", "id": ""}
	_sig = ""
	queue_redraw()


func _finger_up(idx: int) -> void:
	_last_pos.erase(idx)
	if not _own.has(idx):
		return
	var o: Dictionary = _own[idx]
	_own.erase(idx)
	match str(o["kind"]):
		"btn":
			var id := str(o["id"])
			_btn_down.erase(id)
			_on_button(id, false)
		"stick":
			if _has_stick and _stick_finger == idx:
				_has_stick = false
				_stick_finger = -1
				_stick_vec = Vector2.ZERO
				_apply_stick()
		"look":
			if _has_look and _look_finger == idx:
				_has_look = false
				_look_finger = -1
	_sig = ""
	queue_redraw()


func _finger_drag(idx: int, pos: Vector2, _rel: Vector2) -> void:
	if not _own.has(idx):
		return
	var prev: Vector2 = _last_pos.get(idx, pos)
	var step := pos - prev
	_last_pos[idx] = pos
	var o: Dictionary = _own[idx]
	var kind := str(o["kind"])
	if kind == "stick":
		if not _has_stick or _stick_finger != idx:
			return
		_stick_vec = pos - _stick_origin
		_apply_stick()
		queue_redraw()
	elif (kind == "look" and _has_look and _look_finger == idx) or (kind == "btn" and str(o["id"]) == "fire"):
		# Compute delta strictly from our own per-finger position history (never Godot Web's spiky sd.relative) and
		# reject/clamp bogus single-frame teleports that mobile browsers emit on multitouch index shifts.
		var max_jump := LOOK_JUMP_REJECT_PT * _u
		if step.length_squared() > max_jump * max_jump:
			return
		step = step.limit_length(LOOK_STEP_CLAMP_PT * _u)
		# Drags on the FIRE finger also look, so a target can be tracked while firing
		var p := _player()
		if p and step.length_squared() > 0.0:
			var d := step * _look_gain
			p.apply_look_delta(d)
			dbg_look_events += 1
			dbg_last_look = d


func _apply_stick() -> void:
	var v := Vector2.ZERO
	var dist := _stick_vec.length()
	if _has_stick and dist > 0.0:
		var t := clampf(dist / _stick_r, 0.0, 1.0)
		if t > STICK_DEADZONE:
			# Pre-scale past the action deadzone so Input.get_vector's rescale gives a linear response from the edge of
			# the stick's own small deadzone
			var dz := InputMap.action_get_deadzone("move_forward") if InputMap.has_action("move_forward") else 0.2
			var lin := (t - STICK_DEADZONE) / (1.0 - STICK_DEADZONE)
			v = _stick_vec / dist * (dz + (1.0 - dz) * lin + 0.001)
	_set_action("move_forward", maxf(0.0, -v.y))
	_set_action("move_backward", maxf(0.0, v.y))
	_set_action("move_left", maxf(0.0, -v.x))
	_set_action("move_right", maxf(0.0, v.x))
	var sprint := _has_stick and dist > _stick_r * SPRINT_K
	if sprint != _sprinting:
		_sprinting = sprint
		_set_action("sprint", 1.0 if sprint else 0.0)
		if sprint and _ads_latched:
			_ads_latched = false
			_sync_aim()
		_sig = ""


func _set_action(action: String, strength: float) -> void:
	if strength > 0.0:
		Input.action_press(action, clampf(strength, 0.0, 1.0))
		_held_actions[action] = true
	elif _held_actions.has(action):
		Input.action_release(action)
		_held_actions.erase(action)


func _key(code: Key, pressed: bool) -> void:
	if pressed == _held_keys.has(code):
		return
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = pressed
	Input.parse_input_event(ev)
	if pressed:
		_held_keys[code] = true
	else:
		_held_keys.erase(code)
		_tap_release.erase(code)


func _tap(code: Key) -> void:
	if _held_keys.has(code):
		return
	_key(code, true)
	_tap_release[code] = TAP_HOLD_S


func _holding_melee() -> bool:
	var p := _player()
	if p == null:
		return false
	return bool(PlayerBodycam.WEAPONS[p.current_weapon].get("is_melee", false))


func _sync_aim() -> void:
	var want := _btn_down.has("ads") if _guard_mode else _ads_latched
	_set_action("aim", 1.0 if want else 0.0)


func _on_button(id: String, down: bool) -> void:
	match id:
		"fire":
			_set_action("fire", 1.0 if down else 0.0)
		"ads":
			if _guard_mode:
				_sync_aim()
			elif down:
				_ads_latched = not _ads_latched
				_sync_aim()
		"reload":
			if down:
				_tap(KEY_R)
		"melee":
			if down:
				_tap(KEY_V)
		"crouch":
			if down:
				_crouch_latched = not _crouch_latched
				_key(KEY_C, _crouch_latched)
		"use":
			# press / hold / release: winch cranks and other hold interactions read the held key
			_key(KEY_E, down)
		"swap":
			if down:
				var p := _player()
				if p:
					p._cycle_owned_weapon(1)
		"grenade":
			# hold to cook, release to throw (PlayerBodycam reads the physical G key while cooking)
			_key(KEY_G, down)
		"flashlight":
			if down:
				_tap(KEY_F)
		"pause":
			if down:
				_release_all()
				_tap(KEY_ESCAPE)


## Lets go of every held action and synthesized key, and forgets every finger. Runs on the falling edge of "live"
## (pause, menus, death, cutscenes) and on focus loss, so nothing is ever left stuck down.
func _release_all() -> void:
	for a in _held_actions.keys():
		Input.action_release(a)
	_held_actions.clear()
	for k in _held_keys.keys():
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		ev.keycode = k
		ev.pressed = false
		Input.parse_input_event(ev)
	_held_keys.clear()
	_tap_release.clear()
	_own.clear()
	_last_pos.clear()
	_btn_down.clear()
	_has_stick = false
	_stick_finger = -1
	_has_look = false
	_look_finger = -1
	_stick_vec = Vector2.ZERO
	_zero_finger_s = 0.0
	_sprinting = false
	_ads_latched = false
	_crouch_latched = false
	_sig = ""
	queue_redraw()


## Held-input count (actions + synthesized keys) for the verification harness
func held_count() -> int:
	return _held_actions.size() + _held_keys.size()


# ---- per-frame state (cheap; redraws only on change) -------------------------------------------------------------------

func _process(delta: float) -> void:
	if not _tap_release.is_empty():
		for k in _tap_release.keys():
			_tap_release[k] = float(_tap_release[k]) - delta
			if float(_tap_release[k]) <= 0.0:
				_key(k, false)
	var live := _compute_live()
	if live != _live:
		_live = live
		if not live:
			_release_all()
		_sig = ""
	if not _live:
		if _sig != "off":
			_sig = "off"
			queue_redraw()
		return
	# Keep layout synced if viewport resized asynchronously (e.g. mobile fullscreen / orientation transition)
	if get_viewport().get_visible_rect().size != _vr:
		_relayout()
	# Web watchdog (throttled to 5 Hz): if the browser dropped a touchend (edge-swipe / OS interruption) and reports
	# 0 active fingers while we still hold a finger in _own, release cleanly so stick/look can never stay stuck.
	if not _own.is_empty() and OS.has_feature("web") and ClassDB.class_exists("JavaScriptBridge"):
		_finger_poll_accum += delta
		if _finger_poll_accum >= 0.20:
			var step_s := _finger_poll_accum
			_finger_poll_accum = 0.0
			var fc: Variant = JavaScriptBridge.eval("(function(){var t=window.__dcTouch;return (t&&typeof t.fingers==='number')?t.fingers:-1;})()", true)
			if typeof(fc) == TYPE_INT or typeof(fc) == TYPE_FLOAT:
				if int(fc) == 0:
					_zero_finger_s += step_s
					if _zero_finger_s >= 0.15:
						_release_all()
				else:
					_zero_finger_s = 0.0
	else:
		_zero_finger_s = 0.0
		_finger_poll_accum = 0.0
	_use_vis = hud != null and hud.prompt_label != null and hud.prompt_label.text != ""
	var guard := _holding_melee()
	if guard != _guard_mode:
		_guard_mode = guard
		_ads_latched = false
		_sync_aim()
	var s := "%d%d%d%d%d%s" % [int(_use_vis), int(_guard_mode), int(_ads_latched), int(_crouch_latched), int(_sprinting), str(_btn_down.keys())]
	if _use_vis:
		_pulse_t += delta
		queue_redraw() # the contextual USE button pulses
	if s != _sig:
		_sig = s
		queue_redraw()


# ---- drawing -----------------------------------------------------------------------------------------------------------

func _font() -> Font:
	if hud and hud._font_wide:
		return hud._font_wide
	return ThemeDB.fallback_font


func _draw() -> void:
	if not _live:
		return
	var lw := maxf(1.5, 1.5 * _u)
	for id in _btns.keys():
		if not _btn_visible(id):
			continue
		_draw_button(id, lw)
	if _has_stick:
		var hot := _sprinting
		var col := COL_AMBER if hot else COL_RING
		draw_circle(_stick_origin, _stick_r, Color(COL_FILL, 0.16))
		draw_arc(_stick_origin, _stick_r, 0.0, TAU, 48, Color(col, 0.55), lw, true)
		draw_arc(_stick_origin, _stick_r * SPRINT_K, 0.0, TAU, 56, Color(col, 0.22 if not hot else 0.6), lw * 0.8, true)
		var nub := _stick_origin + _stick_vec.limit_length(_stick_r)
		draw_circle(nub, 22.0 * _u, Color(col, 0.30))
		draw_arc(nub, 22.0 * _u, 0.0, TAU, 32, Color(col, 0.9), lw, true)
		if hot:
			_label(_stick_origin + Vector2(0.0, -_stick_r * SPRINT_K - 8.0 * _u), "SPRINT", COL_AMBER, 0.95, 9.0)
	else:
		# Subtle resting left-stick home ring so players know immediately where to place their left thumb
		draw_circle(_stick_home, _stick_r, Color(COL_FILL, 0.08))
		draw_arc(_stick_home, _stick_r, 0.0, TAU, 48, Color(COL_RING, 0.20), lw, true)
		draw_circle(_stick_home, 18.0 * _u, Color(COL_RING, 0.12))
		draw_arc(_stick_home, 18.0 * _u, 0.0, TAU, 32, Color(COL_RING, 0.24), lw * 0.85, true)


func _draw_button(id: String, lw: float) -> void:
	var b: Dictionary = _btns[id]
	var c: Vector2 = b["c"]
	var r: float = b["r"]
	var down := _btn_down.has(id)
	var latched := (id == "ads" and _ads_latched) or (id == "crouch" and _crouch_latched)
	var hot := down or latched
	var a := 0.95 if hot else IDLE_A
	var col := COL_AMBER if hot else COL_RING
	var label := str(b["label"])
	if id == "ads" and _guard_mode:
		label = "GUARD"
	if id == "use":
		# contextual: pulsing amber while an interactable is in front of the camera
		var pulse := 0.5 + 0.5 * sin(_pulse_t * 5.0)
		col = COL_AMBER
		a = 0.95 if down else (0.62 + 0.3 * pulse)
		draw_circle(c, r + (3.0 + 4.0 * pulse) * _u, Color(COL_AMBER, 0.10 + 0.08 * pulse))
	if b.has("rect"):
		var rr: Rect2 = b["rect"]
		draw_rect(rr, Color(COL_FILL, 0.12 if not hot else 0.30), true)
		if hot:
			draw_rect(rr.grow(2.0 * _u), Color(COL_AMBER, 0.18), false, lw * 2.0)
		draw_rect(rr, Color(col, a), false, lw)
		_icon(id, c + Vector2(-rr.size.x * 0.24, 0.0), rr.size.y * 0.5, Color(col, a), lw)
		_label(c + Vector2(rr.size.x * 0.14, 3.5 * _u), label, col, a, 10.0)
		return
	draw_circle(c, r, Color(COL_FILL, 0.12 if not hot else 0.30))
	if hot:
		draw_arc(c, r + 2.5 * _u, 0.0, TAU, 48, Color(COL_AMBER, 0.22), lw * 2.6, true) # amber glow
	draw_arc(c, r, 0.0, TAU, 48, Color(col, a), lw, true)
	_icon(id if not (id == "ads" and _guard_mode) else "guard", c + Vector2(0.0, -r * 0.16), r, Color(col, a), lw)
	var fs := 8.0 if r < 24.0 * _u else 9.0
	_label(c + Vector2(0.0, r * 0.62), label, col, a, fs, r * 1.5)


## Tracked-caps label centred on `at`, shrunk until it fits `max_w` (labels stay inside their rings)
func _label(at: Vector2, text: String, col: Color, a: float, size_pt: float, max_w := 0.0) -> void:
	var f := _font()
	var fs := maxi(8, int(round(size_pt * _u)))
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs).x
	while max_w > 0.0 and w > max_w and fs > 8:
		fs -= 1
		w = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs).x
	draw_string(f, Vector2(at.x - w * 0.5 + 1.0, at.y + 1.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, Color(0, 0, 0, 0.55 * a))
	draw_string(f, Vector2(at.x - w * 0.5, at.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, Color(col, a))


## Small vector glyphs (no font glyphs: the web build has no fallback font for symbols)
func _icon(id: String, c: Vector2, r: float, col: Color, lw: float) -> void:
	var s := r * 0.34
	match id:
		"fire":
			draw_arc(c, s, 0.0, TAU, 32, col, lw, true)
			for k in 4:
				var d := Vector2.from_angle(float(k) * PI * 0.5)
				draw_line(c + d * s * 0.55, c + d * s * 1.45, col, lw, true)
			draw_circle(c, lw * 0.9, col)
		"ads":
			draw_arc(c, s, 0.0, TAU, 32, col, lw, true)
			draw_line(c + Vector2(-s, 0), c + Vector2(-s * 0.35, 0), col, lw, true)
			draw_line(c + Vector2(s * 0.35, 0), c + Vector2(s, 0), col, lw, true)
			draw_line(c + Vector2(0, s * 0.35), c + Vector2(0, s), col, lw, true)
			draw_circle(c, lw, col)
		"guard":
			var pts := PackedVector2Array([c + Vector2(-s, -s * 0.9), c + Vector2(s, -s * 0.9), c + Vector2(s * 0.85, s * 0.2),
					c + Vector2(0, s * 1.05), c + Vector2(-s * 0.85, s * 0.2), c + Vector2(-s, -s * 0.9)])
			draw_polyline(pts, col, lw, true)
		"reload":
			draw_arc(c, s, -PI * 0.35, PI * 1.45, 28, col, lw, true)
			var tip := c + Vector2.from_angle(-PI * 0.35) * s
			draw_colored_polygon(PackedVector2Array([tip + Vector2(-s * 0.05, -s * 0.5), tip + Vector2(s * 0.5, s * 0.1), tip + Vector2(-s * 0.45, s * 0.25)]), col)
		"melee":
			draw_line(c + Vector2(-s * 0.9, s * 0.9), c + Vector2(s * 0.9, -s * 0.9), col, lw * 1.4, true)
			draw_line(c + Vector2(-s * 0.75, s * 0.15), c + Vector2(-s * 0.15, s * 0.75), col, lw, true)
		"crouch":
			for k in 2:
				var y := c.y - s * 0.55 + float(k) * s * 0.7
				draw_polyline(PackedVector2Array([Vector2(c.x - s, y), Vector2(c.x, y + s * 0.6), Vector2(c.x + s, y)]), col, lw, true)
		"use":
			var dpts := PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, 0), c + Vector2(0, s), c + Vector2(-s, 0), c + Vector2(0, -s)])
			draw_polyline(dpts, col, lw, true)
			draw_circle(c, s * 0.3, col)
		"swap":
			draw_line(c + Vector2(-s, -s * 0.35), c + Vector2(s, -s * 0.35), col, lw, true)
			draw_line(c + Vector2(s, -s * 0.35), c + Vector2(s * 0.55, -s * 0.75), col, lw, true)
			draw_line(c + Vector2(-s, s * 0.35), c + Vector2(s, s * 0.35), col, lw, true)
			draw_line(c + Vector2(-s, s * 0.35), c + Vector2(-s * 0.55, s * 0.75), col, lw, true)
		"grenade":
			draw_arc(c + Vector2(0, s * 0.15), s * 0.8, 0.0, TAU, 28, col, lw, true)
			draw_line(c + Vector2(-s * 0.25, -s * 0.65), c + Vector2(s * 0.45, -s * 0.95), col, lw, true)
			draw_arc(c + Vector2(-s * 0.55, -s * 0.8), s * 0.22, 0.0, TAU, 12, col, lw * 0.8, true)
		"flashlight":
			draw_rect(Rect2(c.x - s, c.y - s * 0.3, s * 0.9, s * 0.6), col, false, lw)
			draw_line(c + Vector2(-s * 0.1, -s * 0.45), c + Vector2(-s * 0.1, s * 0.45), col, lw, true)
			for k in 3:
				var yy := (float(k) - 1.0) * s * 0.55
				draw_line(c + Vector2(s * 0.15, yy * 0.4), c + Vector2(s, yy), col, lw * 0.8, true)
		"pause":
			draw_rect(Rect2(c.x - s * 0.55, c.y - s * 0.6, s * 0.35, s * 1.2), col, true)
			draw_rect(Rect2(c.x + s * 0.2, c.y - s * 0.6, s * 0.35, s * 1.2), col, true)
