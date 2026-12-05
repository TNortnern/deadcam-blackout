extends StaticBody3D
class_name InteractableObject

enum Kind { GENERATOR, MYSTERY_BOX, BARRICADE, MELEE_PICKUP, BREACH_GATE, UPGRADE_BENCH, AMMO_CRATE, WALL_BUY, TRAP, PERK, EXFIL_RADIO, INTEL_DOSSIER }
const EXFIL_MIN_WAVE := 3
enum BoxState { IDLE, CYCLING, READY_CLAIM, CLOSING }
enum TrapState { READY, ACTIVE, COOLDOWN }

@export var kind: Kind = Kind.GENERATOR
@export var prompt_text: String = "Press [E] to Interact"
@export var cost: int = 0
@export var melee_id: String = "fire_axe"
@export var weapon_label: String = "FIRE AXE"
@export var weapon_index: int = 2
@export var wall_buy_id: String = ""
@export var ammo_cost: int = 250
@export var gate_id: String = "sawmill"
@export var gate_label: String = "SAWMILL BREACH GATE"
@export var gate_open_yaw: float = 1.65
@export var trap_type: String = "flame" # "flame", "electric", "sawblade"
@export var trap_label: String = "FLAME JET TRAP"
@export var trap_duration: float = 16.0
@export var trap_cooldown: float = 32.0
@export var trap_zone_center: Vector3 = Vector3.ZERO
@export var trap_zone_half_extents: Vector3 = Vector3(2.4, 2.2, 2.4)
@export var perk_id: String = "vitality"
@export var perk_label: String = "" # empty -> PlayerBodycam.get_perk_label(perk_id)
## Classified Intel Dossier (Kind.INTEL_DOSSIER): log id 1..6, title shown on pickup, sector label for the prompt
@export var intel_id: int = 0
@export var intel_title: String = ""
@export var intel_sector: String = ""
var intel_visual: Node3D = null
var intel_led_mat: StandardMaterial3D = null
var intel_led_light: OmniLight3D = null
var lamp_mat: StandardMaterial3D = null
var drawer_node: Node3D = null
var _drawer_t: float = 0.0
# Perk cabinet status-lamp omni is kept gentle so it never washes out the enamel at close range
const PERK_GLOW_SCALE := 0.55


signal gate_state_changed(open: bool)
var activated: bool = false:
	set(value):
		if activated == value:
			return
		activated = value
		if kind == Kind.BREACH_GATE:
			gate_state_changed.emit(value)
var plank_count: int = 4
var max_planks: int = 4
var lid_node: Node3D = null
var glow_light: OmniLight3D = null
var plank_nodes: Array[Node3D] = []
var cooldown: float = 0.0
var gate_visual: Node3D = null
var trap_state: TrapState = TrapState.READY
var trap_timer: float = 0.0
var _trap_tick: float = 0.0
var trap_fx_node: Node3D = null
var trap_blade_node: Node3D = null
var trap_second_blade: Node3D = null
var trap_warning_lamps: Array[Node3D] = []
var trap_sparks: Array[GPUParticles3D] = []
var trap_motor: AudioStreamPlayer3D = null
var trap_light: OmniLight3D = null
var _trap_owner_player: Node = null
# Photoreal activator parts (prop_trap_switch / prop_trap_ripsaw, wired by WorldBuilder)
var trap_lever: Node3D = null                      # ThrowLever, pivot axis X: 0 = READY, +70 deg = thrown
var trap_lamp_ready_mat: StandardMaterial3D = null # green READY pilot dome
var trap_lamp_active_mat: StandardMaterial3D = null # red ACTIVE pilot dome (amber during cooldown)
var trap_warning_mats: Array[StandardMaterial3D] = [] # rip-saw beacons: flash while the blades run
var _lever_angle: float = 0.0
var _trap_warming: bool = false
const LEVER_THROW := deg_to_rad(70.0)

## True while the trap runs (GameManager's background warm-up reads it before hiding a trap's FX again)
var trap_active: bool:
	get:
		return trap_state == TrapState.ACTIVE

# ---- mechanical life: everything below is visual / audio; the state machine, timers and damage are untouched ----
const SAW_TOP_SPEED := 46.0 # rad/s of the rip-saw blades at full revs
const LEVER_STOP := LEVER_THROW + 0.045 # the throw's hard stop just past its rest angle
const LID_STOP := -1.42 # the chest lid's stay chain
const DRAWER_TIME := 1.6
const DRAWER_OUT := 0.165
const HUM_DB := -9.0
var _lever_vel := 0.0
var _lever_hit := false
var _ratchet_step := -1
var _saw_prepped := false
var _saw_speed := 0.0
var _saw_load := 0.0 # momentary drag of a body in the blades (bogs the motor down)
var _saw_frame: Node3D = null # the gantry visual that trembles at speed (never a node holding a collider)
var _saw_frame_rest := Vector3.ZERO
var _motor_ready := false
var _motor_db := 0.0
var _motor_pitch := 1.0
var _motor_tw: Tween = null
var _heat := 0.0 # nozzle / electrode temperature 0..1
var _glow_ready := false
var _glow_mats: Array[StandardMaterial3D] = []
var _glow_nodes: Array[Node3D] = []
var _glow_last := -1.0
var _surge := 0.0
var _surge_t := 0.6
var _surge_age := 9.0
var _surge_peak := 0.0
var _wisp_t := 0.0
var _light_base := Color.WHITE
var _light_base_set := false
var _tesla_ready := false
var _tesla_bolts: MeshInstance3D = null
var _tesla_im: ImmediateMesh = null
var _tesla_pairs: Array = [] # [fx-local tip a, tip b]
var _tesla_core: Material = null
var _tesla_halo: Material = null
var _tesla_glow: Material = null # a fainter copy of the halo (same shader) for the outer bloom
var _tesla_t := 0.0
var _tesla_victims: Array = [] # [fx-local chest, seconds left]
var _strobe := 0.0
var _hum: AudioStreamPlayer3D = null
var _hum_tw: Tween = null
var _lid_ready := false
var _lid_angle := 0.0
var _lid_vel := 0.0
var _box_flick := 0.0
var _gate_tw: Tween = null
var _perk_ballast: DestructibleProp.Ballast = null
var _perk_was_powered := false
var _perk_flick_t := 8.0
var _perk_hum: AudioStreamPlayer3D = null
var _drawer_clunk := false
var _fx_rng := RandomNumberGenerator.new()
static var _sfx_clack: AudioStream = null
static var _sfx_thud: AudioStream = null
static var _sfx_arm: AudioStream = null
static var _sfx_arc_loop: AudioStream = null
static var _sfx_hum_loop: AudioStream = null

# Explicit Mystery Box state machine (IDLE -> CYCLING -> READY_CLAIM -> CLOSING)
var box_state: BoxState = BoxState.IDLE
var _box_timer: float = 0.0
var _cycle_tick: float = 0.0
var _preview_holder: Node3D = null
# Stripped, normalised weapon previews built once per weapon and reused by every later roll (instancing a weapon
# GLB, stripping its arms and walking its meshes for the AABB was repeated ~10x per roll before)
var _preview_pivots: Dictionary = {} # weapon index -> Node3D pivot under _preview_holder
var _roll_new_builds: int = 0
var _rolled_weapon_idx: int = -1
var _rolled_lucky_mod: String = ""
var _rolled_owner_player: Node = null
var _box_audio: AudioStreamPlayer3D = null

static var _sfx_latch: AudioStream = null
static var _sfx_trap_ignite: AudioStream = null # boiler flame trap: gas ignition whoomph / valve shut-off
static var _sfx_trap_shutoff: AudioStream = null
static var _sfx_cycle: AudioStream = null
static var _sfx_reveal: AudioStream = null
static var _preview_scene_cache: Dictionary = {}


static func release_static_caches() -> void:
	_preview_scene_cache.clear()
	_sfx_clack = null
	_sfx_thud = null
	_sfx_arm = null
	_sfx_arc_loop = null
	_sfx_hum_loop = null
	_sfx_latch = null
	_sfx_trap_ignite = null
	_sfx_trap_shutoff = null
	_sfx_cycle = null
	_sfx_reveal = null

const BOX_POOL := [1, 2, 7, 4, 5, 6, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17]
const BOX_CYCLE_DUR := 1.45
const BOX_CLAIM_DUR := 6.50
const BOX_CLOSE_DUR := 0.55

signal generator_activated
signal mystery_box_rolled(weapon_index: int, weapon_name: String)
signal barricade_rebuilt(planks: int)
signal gate_opened
signal weapon_upgraded(weapon_index: int, weapon_name: String)


func _ready() -> void:
	if _sfx_latch == null and ResourceLoader.exists("res://assets/audio/reload_bolt.wav"):
		_sfx_latch = load("res://assets/audio/reload_bolt.wav")
	if _sfx_cycle == null and ResourceLoader.exists("res://assets/audio/reload_shell_in.wav"):
		_sfx_cycle = load("res://assets/audio/reload_shell_in.wav")
	if _sfx_reveal == null and ResourceLoader.exists("res://assets/audio/reload_mag_in.wav"):
		_sfx_reveal = load("res://assets/audio/reload_mag_in.wav")
	if kind == Kind.MYSTERY_BOX and ResourceLoader.exists("res://assets/audio/mystery_box_hum.wav"):
		var hum := AudioStreamPlayer3D.new()
		hum.stream = load("res://assets/audio/mystery_box_hum.wav")
		hum.max_distance = 13.0
		hum.unit_size = 2.0
		hum.volume_db = -12.0
		add_child(hum)
		hum.finished.connect(hum.play.bind(0.0))
		visibility_changed.connect(func():
			if is_visible_in_tree(): hum.play()
			else: hum.stop())
		if is_visible_in_tree(): hum.play()
	if kind == Kind.MYSTERY_BOX or kind == Kind.UPGRADE_BENCH or kind == Kind.BREACH_GATE or kind == Kind.WALL_BUY or kind == Kind.TRAP or kind == Kind.PERK or kind == Kind.EXFIL_RADIO:
		_box_audio = AudioStreamPlayer3D.new()
		_box_audio.unit_size = 5.0
		_box_audio.max_distance = 22.0
		_box_audio.volume_db = -2.0
		_box_audio.position = Vector3(0.0, 0.75, 0.0)
		add_child(_box_audio)


var _perk_powered: bool = false
var _drawer_rest_z: float = 0.0


func set_powered(on: bool) -> void:
	_perk_powered = on


func _play_spatial(stream: AudioStream, pitch := 1.0) -> void:
	if _box_audio and stream:
		_box_audio.stream = stream
		_box_audio.pitch_scale = pitch
		_box_audio.play()


func _process(delta: float) -> void:
	if cooldown > 0.0:
		cooldown = maxf(0.0, cooldown - delta)

	if kind == Kind.MYSTERY_BOX:
		_update_mystery_box(delta)
	elif kind == Kind.UPGRADE_BENCH and glow_light:
		var pulse := 0.15 * sin(Time.get_ticks_msec() * 0.005)
		glow_light.light_energy = (2.2 + pulse) if activated else 0.25
	elif kind == Kind.TRAP:
		_update_trap(delta)
	elif kind == Kind.EXFIL_RADIO:
		_update_exfil_radio()
	elif kind == Kind.INTEL_DOSSIER and not activated:
		# Subtle amber status LED breathing on the dossier so it reads in the dark without a beam
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.0042 + float(intel_id))
		if intel_led_mat:
			intel_led_mat.emission_energy_multiplier = 1.2 + 3.2 * pulse
		if intel_led_light and is_instance_valid(intel_led_light):
			intel_led_light.light_energy = 0.10 + 0.32 * pulse
	elif kind == Kind.PERK:
		_update_perk(delta)


## Lever + pilot lamps: READY (lever home, green lamp breathing) -> ACTIVE (lever snaps thrown 70 deg, red lamp
## strobing) -> COOLDOWN (lever spring-returns slowly, ACTIVE dome glows amber) -> READY.
func _update_trap_activator(delta: float) -> void:
	var t := float(Time.get_ticks_msec()) * 0.001
	# The throw snaps over against its stop and rebounds off it; the cooldown ratchets it home a click at a time
	var target := 0.0
	var k := 160.0
	var c := 18.0
	if trap_state == TrapState.ACTIVE or _trap_warming:
		target = LEVER_THROW
		k = 950.0
		c = 30.0
		_ratchet_step = -1
	elif trap_state == TrapState.COOLDOWN:
		var home := clampf((trap_timer - trap_cooldown * 0.55) / maxf(trap_cooldown * 0.45, 0.01), 0.0, 1.0)
		var step_i := ceili(home * 7.0)
		if _ratchet_step >= 0 and step_i < _ratchet_step and delta < 0.2 and trap_lever and is_instance_valid(trap_lever):
			_one_shot(_clack_stream(), trap_lever.global_position, randf_range(2.0, 2.3), -19.0, 10.0)
		_ratchet_step = step_i
		target = LEVER_THROW * float(step_i) / 7.0
		k = 700.0
		c = 26.0
	else:
		_ratchet_step = -1
	if delta >= 0.2:
		_lever_angle = target
		_lever_vel = 0.0
	else:
		var n := maxi(1, ceili(delta / 0.006))
		var h := delta / float(n)
		for i in n:
			_lever_vel += ((target - _lever_angle) * k - _lever_vel * c) * h
			_lever_angle += _lever_vel * h
			if _lever_angle > LEVER_STOP:
				_lever_angle = LEVER_STOP
				if _lever_vel > 2.5 and not _lever_hit and trap_lever and is_instance_valid(trap_lever):
					_lever_hit = true
					_one_shot(_clack_stream(), trap_lever.global_position, randf_range(1.25, 1.4), -5.0, 16.0)
				_lever_vel *= -0.32
			elif _lever_angle < 0.0:
				_lever_angle = 0.0
				_lever_vel *= -0.25
		if target < LEVER_THROW * 0.5:
			_lever_hit = false
	if trap_lever and is_instance_valid(trap_lever):
		if trap_lever.physics_interpolation_mode != Node.PHYSICS_INTERPOLATION_MODE_OFF:
			trap_lever.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		trap_lever.rotation.x = _lever_angle
	var ready_e := 0.0
	var act_e := 0.0
	var act_col := Color(1.0, 0.10, 0.05)
	if trap_state == TrapState.ACTIVE or _trap_warming:
		act_e = 5.5 if fmod(t, 0.36) < 0.22 else 1.2
	elif trap_state == TrapState.COOLDOWN:
		act_col = Color(1.0, 0.52, 0.08)
		act_e = 1.6 + 0.5 * sin(t * 3.2)
	else:
		ready_e = 2.4 + 0.7 * sin(t * 4.0)
	if trap_lamp_ready_mat:
		trap_lamp_ready_mat.emission_energy_multiplier = ready_e
	if trap_lamp_active_mat:
		trap_lamp_active_mat.emission = act_col
		trap_lamp_active_mat.emission_energy_multiplier = act_e
	if not trap_warning_mats.is_empty():
		var running := trap_state == TrapState.ACTIVE or _trap_warming
		var be := (6.0 if fmod(t, 0.42) < 0.26 else 0.4) if running else 0.0
		for wm in trap_warning_mats:
			wm.emission_energy_multiplier = be


## Loading-screen warmup: shows the activator lit / thrown and the beacons flashing for the warmup frames.
func warm_trap_visuals(on: bool) -> void:
	_trap_warming = on
	if on:
		# build the bolts and the emissive nozzle / electrode copies now, so the warm-up frame draws them lit
		_prep_trap_fx()
		if _tesla_im != null:
			_draw_bolts()
		_apply_glow(true)
	else:
		_lever_angle = LEVER_THROW if trap_state == TrapState.ACTIVE else 0.0
		_lever_vel = 0.0
		if _tesla_im != null and trap_state != TrapState.ACTIVE:
			_tesla_im.clear_surfaces()
		_glow_last = -1.0
		_apply_glow()
	_update_trap_activator(1.0)


func _update_trap(delta: float) -> void:
	_update_trap_activator(delta)
	var msec := float(Time.get_ticks_msec()) * 0.001
	var dt := minf(delta, 0.1)
	if trap_state == TrapState.ACTIVE:
		trap_timer -= delta
		var el := trap_duration - trap_timer
		if trap_blade_node and is_instance_valid(trap_blade_node):
			for lamp in trap_warning_lamps:
				lamp.visible = fmod(msec, 0.42) < 0.26
		if trap_fx_node and is_instance_valid(trap_fx_node):
			trap_fx_node.visible = true
			if trap_type == "flame":
				_animate_flames(el, msec, dt)
			elif trap_type == "electric":
				_animate_tesla(dt, msec)
		if trap_light and is_instance_valid(trap_light):
			trap_light.visible = true
			trap_light.light_energy = _trap_light_energy(el, msec)
		_trap_tick += delta
		if _trap_tick >= 0.22:
			_trap_tick = 0.0
			_apply_trap_damage_tick()
		if trap_timer <= 0.0:
			_set_saw_active(false, true)
			trap_state = TrapState.COOLDOWN
			trap_timer = trap_cooldown
			if trap_fx_node and is_instance_valid(trap_fx_node):
				trap_fx_node.visible = false
			_trap_light_off()
			_on_trap_shutoff()
			if glow_light and is_instance_valid(glow_light):
				glow_light.light_color = Color(1.0, 0.62, 0.12)
				glow_light.light_energy = 0.45
			if trap_type == "flame":
				if _sfx_trap_shutoff == null and ResourceLoader.exists("res://assets/audio/flamethrower_stop.wav"):
					_sfx_trap_shutoff = load("res://assets/audio/flamethrower_stop.wav")
				_play_spatial(_sfx_trap_shutoff if _sfx_trap_shutoff else _sfx_latch, 0.78)
			else:
				_play_spatial(_sfx_latch, 0.72)
	elif trap_state == TrapState.COOLDOWN:
		trap_timer -= delta
		if glow_light and is_instance_valid(glow_light):
			glow_light.light_color = Color(1.0, 0.62, 0.12)
			glow_light.light_energy = 0.45
		if trap_timer <= 0.0:
			trap_state = TrapState.READY
			trap_timer = 0.0
			if glow_light and is_instance_valid(glow_light):
				glow_light.light_color = Color(0.28, 0.96, 0.42)
				glow_light.light_energy = 1.4
	else:
		if glow_light and is_instance_valid(glow_light):
			glow_light.light_color = Color(0.28, 0.96, 0.42)
			glow_light.light_energy = 1.15 + 0.2 * sin(Time.get_ticks_msec() * 0.004)
	_animate_trap_mechanics(delta, dt, msec)


## WebGL2: an OmniLight3D toggling visibility changes the light set of every nearby draw, which switches them to
## another shader specialization (a blocking program link on first use). On the web the trap light stays visible
## at zero energy instead.
func _trap_light_off() -> void:
	if trap_light and is_instance_valid(trap_light):
		trap_light.light_energy = 0.0
		trap_light.visible = OS.has_feature("web")


## `coast`: the trap ran out rather than being reset, so the motor winds down (the saw's revs fall away, the burner
## roar dies with the gas) instead of cutting dead.
func _set_saw_active(on: bool, coast := false) -> void:
	for sparks in trap_sparks:
		sparks.emitting = on
		if on:
			sparks.amount_ratio = 0.1 # the shower builds with the revs
	for lamp in trap_warning_lamps:
		lamp.visible = on
	if trap_motor:
		_prep_motor()
		if _motor_tw != null and _motor_tw.is_valid():
			_motor_tw.kill()
		_motor_tw = null
		if on:
			trap_motor.volume_db = _motor_db
			trap_motor.pitch_scale = _motor_pitch * (0.62 if trap_type == "sawblade" else 1.0)
			trap_motor.play()
		elif coast and trap_motor.playing and trap_motor.is_inside_tree():
			var fade := 0.5 if trap_type == "flame" else 3.4
			var m := trap_motor
			_motor_tw = m.create_tween()
			_motor_tw.set_parallel(true)
			_motor_tw.tween_property(m, "volume_db", _motor_db - 36.0, fade).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			_motor_tw.tween_property(m, "pitch_scale", _motor_pitch * (0.8 if trap_type == "flame" else 0.4), fade)
			_motor_tw.chain().tween_callback(_end_motor_fade)
		else:
			trap_motor.stop()
			trap_motor.volume_db = _motor_db
			trap_motor.pitch_scale = _motor_pitch


func _exfil_state(game_manager: Node) -> String:
	# "active" / "done" / "no_power" / "early" / "ready"
	if game_manager == null:
		return "ready"
	if bool(game_manager.get("extraction_active")):
		return "active"
	if bool(game_manager.get("extraction_done")):
		return "done"
	if not bool(game_manager.get("power_restored")):
		return "no_power"
	if int(game_manager.get("wave")) < EXFIL_MIN_WAVE:
		return "early"
	return "ready"


func _resolve_gm(player: Node) -> Node:
	if player != null:
		var g = player.get("game_manager")
		if g is Node:
			return g
	return DestructibleProp.game_manager


func _update_exfil_radio() -> void:
	# Radio status lamp: dead red without power, slow amber pulse once it can be keyed, rapid red strobe during evac
	if glow_light == null or not is_instance_valid(glow_light):
		return
	var gm: Node = DestructibleProp.game_manager
	var st := _exfil_state(gm)
	var ms := float(Time.get_ticks_msec()) * 0.001
	var col := Color(1.0, 0.18, 0.10)
	var e := 0.18
	match st:
		"ready":
			col = Color(1.0, 0.66, 0.22)
			e = 0.55 + 0.35 * sin(ms * 3.2)
		"early":
			col = Color(1.0, 0.42, 0.14)
			e = 0.30
		"active":
			col = Color(1.0, 0.12, 0.08)
			e = 1.4 if fmod(ms, 0.5) < 0.25 else 0.25
		"done":
			col = Color(0.35, 1.0, 0.45)
			e = 0.5
	glow_light.light_color = col
	glow_light.light_energy = e
	if lamp_mat:
		lamp_mat.emission = col
		lamp_mat.emission_energy_multiplier = e * 2.4


func _apply_trap_damage_tick() -> void:
	if _trap_owner_player and is_instance_valid(_trap_owner_player) and _trap_owner_player.dead:
		return
	var c := trap_fx_node.global_position if (trap_fx_node and is_instance_valid(trap_fx_node)) else trap_zone_center
	var he := trap_zone_half_extents
	var any_hit := false
	for z_raw in ZombieAI._all_zombies.duplicate():
		var z := z_raw as ZombieAI
		if not is_instance_valid(z) or z.dead:
			continue
		var d := (z.global_position + Vector3(0.0, 0.9, 0.0)) - c
		if absf(d.x) <= he.x and absf(d.y) <= he.y and absf(d.z) <= he.z:
			any_hit = true
			if trap_type == "flame":
				z.apply_burn(4.0, 52.0)
				z.apply_status_damage(34.0)
			elif trap_type == "electric":
				z.apply_shock(2.4)
				z.apply_status_damage(42.0)
				# the arc jumps to the body and grounds through it
				if trap_fx_node and is_instance_valid(trap_fx_node) and _tesla_victims.size() < 3:
					_tesla_victims.append([trap_fx_node.to_local(z.global_position + Vector3(0.0, 1.1, 0.0)), 0.24])
					_strobe = maxf(_strobe, 1.3)
			else:
				# Spinning Sawmill Blade shreds & dismembers zombies!
				var hit_zone := "HEAD" if randf() < 0.45 else "CHEST"
				var spray := Vector3(1.0 if d.x >= 0.0 else -1.0, 0.35, 0.15).normalized()
				var impact := z.global_position + Vector3(0.0, 1.15, 0.0)
				var res := z.apply_shot([{"zone": hit_zone, "pos": impact, "dir": spray, "dmg": 92.0, "dist": 1.2}], 3)
				if _trap_owner_player and is_instance_valid(_trap_owner_player) and not bool(res.get("corpse_hit", false)):
					_trap_owner_player.emit_signal("hit_confirmed", bool(res.get("headshot", false)), bool(res.get("killed", false)))
				# the teeth bite bone: the plate bogs down, the motor labours and sparks spit off the cut
				if _saw_speed > 6.0:
					_saw_load = minf(1.0, _saw_load + 0.55)
					var vfx := VFXManager.instance
					if vfx and vfx.has_method("spawn_parry_sparks"):
						vfx.spawn_parry_sparks(impact - Vector3(0.0, 0.3, 0.0), (-spray + Vector3.UP * 0.4).normalized())
	# (the flame trap is carried by its roaring burner bed and the victims' own burn crackle: no per-tick click)
	if any_hit and _box_audio and _sfx_cycle and trap_motor == null and trap_type != "flame":
		_box_audio.global_position = c
		_play_spatial(_sfx_cycle, 1.45 if trap_type == "electric" else (0.72 if trap_type == "flame" else 1.18))
	# Reckless player hazard check (respects god_mode inside take_damage!)
	if _trap_owner_player and is_instance_valid(_trap_owner_player) and not _trap_owner_player.dead:
		var pd: Vector3 = (_trap_owner_player.global_position + Vector3(0.0, 0.9, 0.0)) - c
		if absf(pd.x) <= he.x * 0.82 and absf(pd.y) <= he.y and absf(pd.z) <= he.z * 0.82:
			if _trap_owner_player.has_method("take_damage"):
				_trap_owner_player.take_damage(12.0, c)


func _update_mystery_box(delta: float) -> void:
	var lid_target := 0.0
	if box_state == BoxState.CYCLING:
		lid_target = -1.25
		_box_timer -= delta
		_cycle_tick -= delta
		if _cycle_tick <= 0.0:
			_cycle_tick = 0.14
			_set_box_preview(_pick_cycle_preview(), 0.56)
			_play_spatial(_sfx_cycle, randf_range(1.18, 1.38))
			_box_flick = 1.0 # the warm light inside jumps with each swap
		if _preview_holder and is_instance_valid(_preview_holder):
			_preview_holder.rotation.y += delta * 5.2
			_preview_holder.position.y = lerpf(_preview_holder.position.y, 0.92, delta * 5.0)
		if _box_timer <= 0.0:
			box_state = BoxState.READY_CLAIM
			_box_timer = BOX_CLAIM_DUR
			_set_box_preview(_rolled_weapon_idx, 0.96)
			_play_spatial(_sfx_reveal, 0.92)
	elif box_state == BoxState.READY_CLAIM:
		lid_target = -1.25
		_box_timer -= delta
		if _preview_holder and is_instance_valid(_preview_holder):
			_preview_holder.rotation.y += delta * 1.8
			_preview_holder.position.y = 0.96 + sin(Time.get_ticks_msec() * 0.004) * 0.045
		if _box_timer <= 0.0:
			# Auto-secure ONLY when an open slot exists (or already owned for ammo top-off) — NEVER overwrite a capped loadout!
			if _rolled_owner_player and is_instance_valid(_rolled_owner_player) and not _rolled_owner_player.dead and _rolled_weapon_idx >= 0:
				var p_ref := _rolled_owner_player
				var is_spec := bool(PlayerBodycam.WEAPONS[_rolled_weapon_idx].get("is_special", false))
				var can_auto: bool = (is_spec and int(p_ref.special_slot) < 0) or (not is_spec and (p_ref.firearm_slots.size() < PlayerBodycam.MAX_FIREARM_SLOTS or p_ref.firearm_slots.has(_rolled_weapon_idx)))
				if can_auto and p_ref.has_method("unlock_weapon_silent"):
					p_ref.unlock_weapon_silent(_rolled_weapon_idx)
					if _rolled_lucky_mod != "" and p_ref.has_method("add_attachment"):
						p_ref.add_attachment(_rolled_weapon_idx, _rolled_lucky_mod)
			_begin_box_close()
	elif box_state == BoxState.CLOSING:
		lid_target = 0.0
		_box_timer -= delta
		if _preview_holder and is_instance_valid(_preview_holder):
			_preview_holder.position.y = lerpf(_preview_holder.position.y, 0.35, delta * 9.0)
			_preview_holder.scale = _preview_holder.scale.lerp(Vector3.ONE * 0.05, delta * 10.0)
		if _box_timer <= 0.0:
			_hide_box_preview()
			_rolled_weapon_idx = -1
			_rolled_owner_player = null
			box_state = BoxState.IDLE

	if lid_node and is_instance_valid(lid_node):
		_drive_lid(lid_target, delta)
	if glow_light and is_instance_valid(glow_light):
		var base_e := 2.8 if box_state == BoxState.READY_CLAIM else (2.2 if box_state == BoxState.CYCLING else 0.95)
		# the warm interior spills out as the lid lifts (and dies back as it shuts)
		var spill := clampf(-_lid_angle / 1.25, 0.0, 1.0) if (lid_node and is_instance_valid(lid_node)) else 1.0
		_box_flick = maxf(0.0, _box_flick - delta * 7.0)
		glow_light.light_energy = lerpf(0.95, base_e, spill) + sin(Time.get_ticks_msec() * 0.0045) * 0.22 + spill * 0.5 * _box_flick


func _begin_box_close() -> void:
	box_state = BoxState.CLOSING
	_box_timer = BOX_CLOSE_DUR
	_rolled_lucky_mod = ""
	_play_spatial(_sfx_latch, 0.78)


func reset_state() -> void:
	activated = false
	cooldown = 0.0
	box_state = BoxState.IDLE
	_box_timer = 0.0
	_rolled_weapon_idx = -1
	_rolled_lucky_mod = ""
	_rolled_owner_player = null
	_hide_box_preview()
	_lid_angle = 0.0
	_lid_vel = 0.0
	_box_flick = 0.0
	if lid_node and is_instance_valid(lid_node):
		lid_node.rotation.x = 0.0
	if kind == Kind.MELEE_PICKUP:
		visible = true
		collision_layer = 16
	elif kind == Kind.BREACH_GATE:
		visible = true
		collision_layer = 1 | 16
		if _gate_tw != null and _gate_tw.is_valid():
			_gate_tw.kill()
		_gate_tw = null
		if gate_visual and is_instance_valid(gate_visual):
			gate_visual.rotation.y = 0.0
	elif kind == Kind.BARRICADE:
		plank_count = max_planks
		_refresh_planks()
	elif kind == Kind.INTEL_DOSSIER:
		visible = true
		collision_layer = 16 # interaction ray only: never a layer-1 world collider (navmesh fingerprint stays untouched)
		if intel_led_light and is_instance_valid(intel_led_light):
			intel_led_light.visible = true
	elif kind == Kind.GENERATOR and glow_light:
		glow_light.light_color = Color(1.0, 0.25, 0.15)
		glow_light.light_energy = 1.1
	elif kind == Kind.UPGRADE_BENCH and glow_light:
		glow_light.light_color = Color(0.24, 0.88, 1.0)
		glow_light.light_energy = 0.25
	elif kind == Kind.PERK:
		_perk_powered = false
		_perk_was_powered = false
		if _perk_ballast != null:
			_perk_ballast.cancel(1.0)
		if _perk_hum != null and is_instance_valid(_perk_hum):
			_perk_hum.stop()
		if _drawer_t > 0.0 and drawer_node and is_instance_valid(drawer_node):
			drawer_node.position.z = _drawer_rest_z
		_drawer_t = 0.0
	elif kind == Kind.TRAP:
		_set_saw_active(false)
		trap_state = TrapState.READY
		trap_timer = 0.0
		_trap_tick = 0.0
		_trap_owner_player = null
		_reset_trap_mechanics()
		if trap_fx_node and is_instance_valid(trap_fx_node):
			trap_fx_node.visible = false
		_trap_light_off()
		if glow_light and is_instance_valid(glow_light):
			glow_light.light_color = Color(0.28, 0.96, 0.42)
			glow_light.light_energy = 1.2


func _strip_preview_arms(n: Node) -> void:
	var nl := n.name.to_lower()
	if "arm" in nl or "hand" in nl or "glove" in nl or "sleeve" in nl or "skeleton" in nl or nl == "feedround" or nl == "speedloader" or nl == "bullet_pack" or nl == "object_86_hero" or nl == "object_67_hero":
		if n is Node3D:
			(n as Node3D).visible = false
		if n.get_parent():
			n.get_parent().remove_child(n)
		n.queue_free()
		return
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		mi.layers = 1
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children().duplicate():
		_strip_preview_arms(c)


func _compute_local_aabb(root: Node3D) -> AABB:
	var box := AABB()
	var has_box := false
	for mn in root.find_children("*", "MeshInstance3D", true, false):
		var mi := mn as MeshInstance3D
		if mi.mesh == null or not mi.visible:
			continue
		var a := mi.mesh.get_aabb()
		var xf := mi.transform
		var cur: Node = mi.get_parent()
		while cur != null and cur != root:
			if cur is Node3D:
				xf = (cur as Node3D).transform * xf
			cur = cur.get_parent()
		for i in range(8):
			var pt := xf * a.get_endpoint(i)
			if not has_box:
				box = AABB(pt, Vector3.ZERO)
				has_box = true
			else:
				box = box.expand(pt)
	return box


func _hide_box_preview() -> void:
	if _preview_holder and is_instance_valid(_preview_holder):
		_preview_holder.visible = false


## Weapon shown on the next flash of a roll: already-built previews (or weapons whose GLB is already in memory)
## are free to show; at most one brand-new preview is built per roll, so a roll never loads the whole pool.
func _pick_cycle_preview() -> int:
	var ready: Array[int] = []
	for idx: int in BOX_POOL:
		if _preview_pivots.has(idx):
			ready.append(idx)
		elif idx < PlayerBodycam.WEAPONS.size():
			var glb_p := str(PlayerBodycam.WEAPONS[idx].get("glb", ""))
			if glb_p != "" and (_preview_scene_cache.has(glb_p) or ResourceLoader.has_cached(glb_p)):
				ready.append(idx)
	if _roll_new_builds < 1 or ready.size() < 2:
		_roll_new_builds += 1
		return BOX_POOL[randi() % BOX_POOL.size()]
	return ready[randi() % ready.size()]


func _set_box_preview(weapon_idx: int, target_y: float) -> void:
	if weapon_idx < 0 or weapon_idx >= PlayerBodycam.WEAPONS.size():
		return
	if _preview_holder == null or not is_instance_valid(_preview_holder):
		_preview_holder = Node3D.new()
		_preview_holder.position = Vector3(0.0, 0.44, 0.0)
		_preview_pivots.clear()
		add_child(_preview_holder)
	if not _preview_holder.visible:
		# Fresh roll: rise from inside the chest again
		_preview_holder.visible = true
		_preview_holder.position = Vector3(0.0, 0.44, 0.0)
		_preview_holder.scale = Vector3.ONE
	_preview_holder.position.y = lerpf(_preview_holder.position.y, target_y, 0.35)
	var pivot := _preview_pivots.get(weapon_idx) as Node3D
	if pivot == null or not is_instance_valid(pivot):
		pivot = _build_box_preview(weapon_idx)
		if pivot == null:
			return
		_preview_pivots[weapon_idx] = pivot
		_preview_holder.add_child(pivot)
	for k in _preview_pivots:
		var pv := _preview_pivots[k] as Node3D
		if pv and is_instance_valid(pv):
			pv.visible = (pv == pivot)


func _build_box_preview(weapon_idx: int) -> Node3D:
	var glb_p := str(PlayerBodycam.WEAPONS[weapon_idx].get("glb", ""))
	if glb_p == "" or not ResourceLoader.exists(glb_p):
		return null
	if not _preview_scene_cache.has(glb_p):
		_preview_scene_cache[glb_p] = load(glb_p)
	var packed := _preview_scene_cache[glb_p] as PackedScene
	if packed == null:
		return null
	var inst := packed.instantiate() as Node3D
	_strip_preview_arms(inst)
	if weapon_idx == 13:
		# Hide & detach M1 Garand's reload-only en-bloc clip immediately BEFORE _compute_local_aabb()!
		var g_mag := inst.find_child("Mag", true, false)
		if g_mag:
			if g_mag is Node3D: (g_mag as Node3D).visible = false
			if g_mag.get_parent(): g_mag.get_parent().remove_child(g_mag)
			g_mag.queue_free()
	# Normalize preview size & center cleanly inside the 1.2m chest display envelope!
	var aabb := _compute_local_aabb(inst)
	var max_dim := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
	var norm_scale := clampf(0.88 / maxf(max_dim, 0.15), 0.55, 1.35)
	inst.scale = Vector3.ONE * norm_scale
	inst.position = -aabb.get_center() * norm_scale
	# Display sideways along chest width
	var pivot := Node3D.new()
	pivot.rotation.y = PI * 0.5
	pivot.add_child(inst)
	return pivot


func _get_box_action(player: Node) -> Dictionary:
	if box_state == BoxState.CYCLING or box_state == BoxState.CLOSING:
		return {"action": "busy", "price": 0, "label": "MYSTERY BOX CYCLING..."}
	if box_state == BoxState.READY_CLAIM and _rolled_weapon_idx >= 0:
		var wd: Dictionary = PlayerBodycam.WEAPONS[_rolled_weapon_idx]
		var wname := str(wd.get("name", "WEAPON"))
		if player != null and player.has_method("get_claim_prompt_label"):
			return {"action": "claim", "price": 0, "label": player.get_claim_prompt_label(_rolled_weapon_idx)}
		return {"action": "claim", "price": 0, "label": "[E] CLAIM %s" % wname}
	if player == null:
		return {"action": "roll", "price": cost, "label": "[E] OPEN MYSTERY BOX (%d PTS)" % cost}
	var unowned: Array[int] = []
	for idx: int in BOX_POOL:
		if idx < player.unlocked_weapons.size() and not player.unlocked_weapons[idx]:
			unowned.append(idx)
	if not unowned.is_empty():
		return {"action": "roll", "price": cost, "unowned": unowned, "label": "[E] OPEN MYSTERY BOX (%d PTS)" % cost}
	# All pool weapons owned -> offer 250 PTS ammo refill ONLY if current weapon actually needs ammo!
	var cur: int = player.current_weapon
	var is_melee := bool(PlayerBodycam.WEAPONS[cur].get("is_melee", false))
	var no_refill: bool = player.has_method("is_no_refill_weapon") and player.is_no_refill_weapon(cur)
	var max_m: int = player.get_weapon_mag_size(cur) if player.has_method("get_weapon_mag_size") else int(PlayerBodycam.WEAPONS[cur]["mag_size"])
	var full_mag: bool = player.ammo_in_mag[cur] >= max_m
	var full_res: bool = player.ammo_reserve[cur] >= int(PlayerBodycam.WEAPONS[cur]["reserve_max"])
	if is_melee or no_refill or (full_mag and full_res):
		return {"action": "full", "price": 0, "label": "SPECIAL AMMO CANNOT BE REFILLED" if no_refill else "ARSENAL COMPLETE — AMMO FULL"}
	var refill_cost := mini(cost, 250)
	return {"action": "refill", "price": refill_cost, "label": "[E] REFILL AMMO (%d PTS)" % refill_cost}


func get_prompt(player_points: int, player: Node = null) -> String:
	match kind:
		Kind.GENERATOR:
			if activated:
				return "GENERATOR ONLINE [POWER RESTORED]"
			return "[E] START ASYLUM GENERATOR"
		Kind.MYSTERY_BOX:
			var act := _get_box_action(player)
			var price := int(act.get("price", 0))
			if price > 0 and player_points < price:
				return "%s (%d PTS NEEDED)" % [str(act["label"]).split("(")[0].strip_edges(), price]
			return str(act["label"])
		Kind.BARRICADE:
			if plank_count >= max_planks:
				return "BARRICADE INTACT (%d/%d)" % [plank_count, max_planks]
			return "[E] REBUILD BARRICADE (%d/%d)" % [plank_count, max_planks]
		Kind.MELEE_PICKUP:
			if activated:
				return ""
			return "[E] PICK UP %s ([V] QUICK MELEE)" % weapon_label
		Kind.BREACH_GATE:
			if activated:
				return ""
			if player_points < cost:
				return "[E] UNLOCK %s (%d PTS NEEDED)" % [gate_label, cost]
			return "[E] UNLOCK %s (%d PTS)" % [gate_label, cost]
		Kind.UPGRADE_BENCH:
			if not activated:
				return "ARMORY UPGRADE BENCH [RESTORE ASYLUM POWER FIRST]"
			if player != null:
				var cur: int = player.current_weapon
				var is_melee := bool(PlayerBodycam.WEAPONS[cur].get("is_melee", false))
				if is_melee:
					if str(player.equipped_melee_id) == "bat" and not player.owned_melee.has("bat_spiked"):
						if player_points < 750:
							return "[E] DRIVE SPIKES INTO BASEBALL BAT (750 PTS NEEDED)"
						return "[E] DRIVE SPIKES INTO BASEBALL BAT (750 PTS — +40% DMG & BLEED)"
					return "EQUIP A FIREARM, BOW, OR BASEBALL BAT TO UPGRADE"
				var already_up: bool = player.has_method("is_weapon_upgraded") and player.is_weapon_upgraded(cur)
				var no_refill: bool = player.has_method("is_no_refill_weapon") and player.is_no_refill_weapon(cur)
				if already_up:
					# Each weapon's own path (PlayerBodycam.get_upgrade_path): the sawed-off never offers an optic
					var nxt: String = player.get_next_workbench_upgrade(cur) if player.has_method("get_next_workbench_upgrade") else ""
					if nxt != "":
						var up_cost := PlayerBodycam.get_upgrade_cost(cur, nxt)
						var up_name := PlayerBodycam.get_upgrade_label(cur, nxt)
						if player_points < up_cost:
							return "[E] INSTALL %s (%d PTS NEEDED)" % [up_name, up_cost]
						return "[E] INSTALL %s (%d PTS)" % [up_name, up_cost]
					if no_refill:
						return "%s MK-II [LIMITED SPECIAL AMMO — NO REFILL]" % PlayerBodycam.WEAPONS[cur]["name"]
					var full_a: bool = player.ammo_in_mag[cur] >= player.get_weapon_mag_size(cur) and player.ammo_reserve[cur] >= int(PlayerBodycam.WEAPONS[cur]["reserve_max"])
					if full_a:
						return "%s MK-II [AMMO FULL]" % PlayerBodycam.WEAPONS[cur]["name"]
					if player_points < 250:
						return "[E] REFILL MK-II AMMO (250 PTS NEEDED)"
					return "[E] REFILL MK-II AMMO (250 PTS)"
				if no_refill and player.ammo_in_mag[cur] <= 0 and player.ammo_reserve[cur] <= 0:
					return "%s DEPLETED (NO AMMO LEFT TO UPGRADE)" % PlayerBodycam.WEAPONS[cur]["name"]
				if player_points < cost:
					return "[E] UPGRADE %s TO MK-II (%d PTS NEEDED)" % [PlayerBodycam.WEAPONS[cur]["name"], cost]
				return "[E] UPGRADE %s TO MK-II (%d PTS)" % [PlayerBodycam.WEAPONS[cur]["name"], cost]
			return "[E] ARMORY UPGRADE BENCH (%d PTS)" % cost
		Kind.AMMO_CRATE:
			if player != null:
				var cur: int = player.current_weapon
				if bool(PlayerBodycam.WEAPONS[cur].get("is_melee", false)):
					return "EQUIP A FIREARM OR BOW TO RESUPPLY AMMO"
				if player.has_method("is_no_refill_weapon") and player.is_no_refill_weapon(cur):
					return "%s — SPECIAL WEAPON (NO NORMAL AMMO REFILL)" % PlayerBodycam.WEAPONS[cur]["name"]
				var max_m: int = player.get_weapon_mag_size(cur) if player.has_method("get_weapon_mag_size") else int(PlayerBodycam.WEAPONS[cur]["mag_size"])
				var full_a: bool = player.ammo_in_mag[cur] >= max_m and player.ammo_reserve[cur] >= int(PlayerBodycam.WEAPONS[cur]["reserve_max"])
				if full_a:
					return "%s [AMMO FULL]" % PlayerBodycam.WEAPONS[cur]["name"]
				if player_points < cost:
					return "[E] RESUPPLY %s AMMO (%d PTS NEEDED)" % [PlayerBodycam.WEAPONS[cur]["name"], cost]
				return "[E] RESUPPLY %s AMMO (%d PTS)" % [PlayerBodycam.WEAPONS[cur]["name"], cost]
			return "[E] AMMO CRATE (%d PTS)" % cost
		Kind.WALL_BUY:
			if wall_buy_id == "explosive_crossbow" and not _owns_explosive_crossbow(player):
				return "[E] BUY EXPLOSIVE CROSSBOW (%d PTS%s)" % [cost, " NEEDED" if player_points < cost else ""]
			var wname := str(PlayerBodycam.WEAPONS[weapon_index]["name"]) if (weapon_index >= 0 and weapon_index < PlayerBodycam.WEAPONS.size()) else weapon_label
			if player != null and weapon_index >= 0 and weapon_index < player.unlocked_weapons.size() and player.unlocked_weapons[weapon_index]:
				var max_m: int = player.get_weapon_mag_size(weapon_index) if player.has_method("get_weapon_mag_size") else int(PlayerBodycam.WEAPONS[weapon_index]["mag_size"])
				var full_w: bool = player.ammo_in_mag[weapon_index] >= max_m and player.ammo_reserve[weapon_index] >= int(PlayerBodycam.WEAPONS[weapon_index]["reserve_max"])
				if full_w:
					return "%s WALL MOUNT [AMMO FULL]" % wname
				if player_points < ammo_cost:
					return "[E] BUY %s AMMO (%d PTS NEEDED)" % [wname, ammo_cost]
				return "[E] BUY %s AMMO (%d PTS)" % [wname, ammo_cost]
			var swap_note := ""
			if player != null and player.firearm_slots.size() >= PlayerBodycam.MAX_FIREARM_SLOTS:
				var rep_slot: int = player.firearm_slots.find(player.current_weapon)
				if rep_slot < 0:
					rep_slot = player.firearm_slots.size() - 1
				var rep_name := str(PlayerBodycam.WEAPONS[player.firearm_slots[rep_slot]]["name"])
				swap_note = " — SWAP [%d] %s" % [rep_slot + 1, rep_name]
			if player_points < cost:
				return "[E] BUY %s%s (%d PTS NEEDED)" % [wname, swap_note, cost]
			return "[E] BUY %s%s (%d PTS)" % [wname, swap_note, cost]
		Kind.PERK:
			if activated:
				return "%s — ALREADY ADMINISTERED" % _perk_name()
			if not _perk_powered:
				return "%s [RESTORE ASYLUM POWER FIRST]" % _perk_name()
			if player_points < cost:
				return "[E] TAKE %s (%d PTS NEEDED)" % [_perk_name(), cost]
			return "[E] TAKE %s (%d PTS)" % [_perk_name(), cost]
		Kind.TRAP:
			if trap_state == TrapState.ACTIVE:
				return "%s ACTIVE (%ds)" % [trap_label, ceili(trap_timer)]
			if trap_state == TrapState.COOLDOWN:
				return "%s RECHARGING (%ds)" % [trap_label, ceili(trap_timer)]
			if player_points < cost:
				return "[E] ACTIVATE %s (%d PTS NEEDED)" % [trap_label, cost]
			return "[E] ACTIVATE %s (%d PTS)" % [trap_label, cost]
		Kind.EXFIL_RADIO:
			match _exfil_state(_resolve_gm(player)):
				"active":
					return "EXTRACTION IN PROGRESS — HOLD THE LZ"
				"done":
					return "EVAC COMPLETE — CHANNEL CLOSED"
				"no_power":
					return "EXTRACTION RADIO [RESTORE ASYLUM POWER FIRST]"
				"early":
					return "EXTRACTION RADIO [SURVIVE TO WAVE %d]" % EXFIL_MIN_WAVE
			return "[E] CALL EXTRACTION ON FIELD RADIO (0 PTS)"
		Kind.INTEL_DOSSIER:
			if activated:
				return ""
			return "[E] COLLECT CLASSIFIED INTEL DOSSIER"
	return prompt_text


func _perk_name() -> String:
	return perk_label if perk_label != "" else PlayerBodycam.get_perk_label(perk_id)


## Bench detail line: MK-II first, then the held weapon's tailored upgrade path in bench order.
func _bench_detail(player: Node) -> String:
	if player == null or not ("current_weapon" in player):
		return "MK-II: +45% DAMAGE, LARGER MAGAZINE  ·  THEN WEAPON-SPECIFIC UPGRADES"
	var cur: int = player.current_weapon
	if cur < 0 or cur >= PlayerBodycam.WEAPONS.size() or bool(PlayerBodycam.WEAPONS[cur].get("is_melee", false)):
		return "MK-II: +45% DAMAGE, LARGER MAGAZINE  ·  THEN WEAPON-SPECIFIC UPGRADES"
	var already_up: bool = player.has_method("is_weapon_upgraded") and player.is_weapon_upgraded(cur)
	var nxt: String = player.get_next_workbench_upgrade(cur) if player.has_method("get_next_workbench_upgrade") else ""
	if already_up and nxt != "":
		return PlayerBodycam.get_upgrade_desc(cur, nxt)
	var names: Array[String] = []
	for id: String in PlayerBodycam.get_upgrade_path(cur):
		names.append("%s %d" % [PlayerBodycam.get_upgrade_label(cur, id), PlayerBodycam.get_upgrade_cost(cur, id)])
	if already_up:
		return "ALL UPGRADES INSTALLED  ·  MK-II AMMO REFILL 250"
	if names.is_empty():
		return "MK-II: +45% DAMAGE, LARGER MAGAZINE"
	return "MK-II: +45% DAMAGE  ·  THEN " + "  ·  ".join(names)


func get_prompt_detail(player: Node = null) -> String:
	# Second line under the prompt: what the thing actually does, so a purchase is an informed one
	match kind:
		Kind.WALL_BUY:
			if wall_buy_id == "explosive_crossbow":
				return "HEAVY CROSSBOW WITH EXPLOSIVE BROADHEAD BOLTS"
			if weapon_index >= 0 and weapon_index < PlayerBodycam.WEAPONS.size():
				return PlayerBodycam.describe_weapon(weapon_index)
		Kind.MELEE_PICKUP:
			if not activated and PlayerBodycam.MELEE_CATALOG.has(melee_id):
				var m: Dictionary = PlayerBodycam.MELEE_CATALOG[melee_id]
				return "DMG %d  ·  REACH %.1fm  ·  %s" % [int(m["damage"]), float(m["reach"]), str(m.get("trait", ""))]
		Kind.MYSTERY_BOX:
			if box_state == BoxState.READY_CLAIM and _rolled_weapon_idx >= 0:
				return PlayerBodycam.describe_weapon(_rolled_weapon_idx)
			if box_state == BoxState.IDLE:
				return "RANDOM WEAPON  ·  25% CHANCE OF A PRE-FITTED ATTACHMENT"
		Kind.UPGRADE_BENCH:
			if activated:
				return _bench_detail(player)
			return "NEEDS POWER — START THE GENERATOR IN THE LOBBY"
		Kind.AMMO_CRATE:
			return "REFILLS THE WEAPON IN YOUR HANDS"
		Kind.PERK:
			return PlayerBodycam.get_perk_info(perk_id)
		Kind.TRAP:
			if trap_state == TrapState.READY:
				var what := "BURNS" if trap_type == "flame" else ("SHOCKS AND STUNS" if trap_type == "electric" else "SHREDS")
				return "%s EVERYTHING IN THE KILL ZONE FOR %ds  ·  IT WILL HURT YOU TOO" % [what, int(trap_duration)]
		Kind.BREACH_GATE:
			if not activated:
				return "OPENS A NEW WING  ·  MORE ROUTES, MORE SPAWNS"
		Kind.GENERATOR:
			if not activated:
				return "POWERS THE LIGHTS AND THE ARMORY UPGRADE BENCH  ·  +200 PTS"
		Kind.BARRICADE:
			if plank_count < max_planks:
				return "+25 PTS PER PLANK"
		Kind.EXFIL_RADIO:
			if _exfil_state(_resolve_gm(player)) == "ready":
				return "SUMMONS THE EVAC CHOPPER  ·  HOLD THE LZ FOR 60s  ·  A WARDEN JUGGERNAUT WILL COME"
		Kind.INTEL_DOSSIER:
			if not activated:
				return "%s  ·  +300 PTS" % (intel_sector if intel_sector != "" else "FIELD LOG")
	return ""


func _owns_explosive_crossbow(player: Node) -> bool:
	return player != null and player.unlocked_weapons[weapon_index] and player.has_attachment(weapon_index, "explosive_bolts")


func _cancel_player_reload(player: Node) -> void:
	if player == null:
		return
	player.is_reloading = false
	player.reload_cancel_req = false
	player._shotgun_fire_on_cancel = false
	player._burst_remaining = 0
	player._burst_timer = 0.0
	player.reload_pos_off = Vector3.ZERO
	player.reload_rot_off = Vector3.ZERO
	if player.has_method("_reset_weapon_parts"):
		player._reset_weapon_parts()


func interact(game_manager: Node, player: Node) -> String:
	match kind:
		Kind.INTEL_DOSSIER:
			if activated:
				return ""
			activated = true
			visible = false
			collision_layer = 0
			if intel_led_light and is_instance_valid(intel_led_light):
				intel_led_light.visible = false
			_play_spatial(_sfx_latch, 1.25)
			if game_manager and game_manager.has_method("collect_intel"):
				return str(game_manager.collect_intel(self))
			return "INTEL RECOVERED: %s" % intel_title
		Kind.GENERATOR:
			if activated:
				return "Power is already restored."
			activated = true
			if glow_light:
				glow_light.light_color = Color(0.35, 1.0, 0.45)
				glow_light.light_energy = 1.8
			emit_signal("generator_activated")
			if game_manager and game_manager.has_method("on_generator_activated"):
				game_manager.on_generator_activated()
			return "GENERATOR ONLINE — ASYLUM POWER & SAWMILL BENCH RESTORED"
		Kind.MYSTERY_BOX:
			var act := _get_box_action(player)
			var mode := str(act["action"])
			if mode == "busy":
				return "Mystery box cycling..."
			if mode == "full":
				return "Ammo is already full."
			if mode == "claim":
				var claimed := _rolled_weapon_idx
				var lucky := _rolled_lucky_mod
				var wd: Dictionary = PlayerBodycam.WEAPONS[claimed]
				var wname := str(wd["name"])
				var slot_lbl := ""
				if player and player.has_method("acquire_weapon"):
					var info: Dictionary = player.acquire_weapon(claimed, true)
					slot_lbl = str(info.get("slot_key", ""))
					if lucky != "" and player.has_method("add_attachment"):
						player.add_attachment(claimed, lucky)
				elif player and player.has_method("unlock_and_equip"):
					player.unlock_and_equip(claimed)
				_rolled_lucky_mod = ""
				_begin_box_close()
				var lucky_lbl := lucky.replace("_", " ").to_upper()
				var lucky_tag := (" [LUCKY PRE-MOD: %s!]" % lucky_lbl) if lucky != "" else ""
				return ("CLAIMED: [%s] %s%s" % [slot_lbl, wname, lucky_tag]) if slot_lbl != "" else ("CLAIMED: %s%s" % [wname, lucky_tag])
			var price := int(act["price"])
			if game_manager and game_manager.points < price:
				return "Need %d points!" % price
			if mode == "refill":
				if game_manager:
					game_manager.add_points(-price)
				var cur: int = player.current_weapon
				player.ammo_in_mag[cur] = player.get_weapon_mag_size(cur) if player.has_method("get_weapon_mag_size") else int(PlayerBodycam.WEAPONS[cur]["mag_size"])
				player.ammo_reserve[cur] = int(PlayerBodycam.WEAPONS[cur]["reserve_max"])
				player.weapon_chambered[cur] = true
				_cancel_player_reload(player)
				_play_spatial(_sfx_reveal, 1.05)
				return "AMMO REFILLED (-%d PTS)" % price
			# Roll a new unowned weapon!
			var unowned: Array = act.get("unowned", [])
			if unowned.is_empty():
				return ""
			if game_manager:
				game_manager.add_points(-price)
			var roll: int = int(unowned[randi() % unowned.size()])
			_rolled_weapon_idx = roll
			_rolled_owner_player = player
			var w_dict: Dictionary = PlayerBodycam.WEAPONS[roll]
			# 25% Lucky Pre-Modded Mystery Box roll on standard firearms (only valid mods for this weapon!)
			_rolled_lucky_mod = ""
			if not bool(w_dict.get("is_special", false)) and randf() < 0.25:
				# Only cheap mods that sit on this weapon's own workbench path (no red dot on the sawed-off)
				var mods: Array[String] = []
				for id: String in PlayerBodycam.get_upgrade_path(roll):
					if id in ["optic", "suppressor", "ext_mag", "speed_loader", "choke"]:
						mods.append(id)
				if not mods.is_empty():
					_rolled_lucky_mod = mods[randi() % mods.size()]
			var wname: String = str(w_dict["name"])
			box_state = BoxState.CYCLING
			_roll_new_builds = 0
			_box_timer = BOX_CYCLE_DUR
			_cycle_tick = 0.0
			_play_spatial(_sfx_latch, 1.05)
			emit_signal("mystery_box_rolled", roll, wname)
			var mod_note := (" (LUCKY %s SPEC!)" % PlayerBodycam.get_upgrade_label(roll, _rolled_lucky_mod)) if _rolled_lucky_mod != "" else ""
			return "MYSTERY BOX ROLLING: %s%s — PRESS [E] TO CLAIM!" % [wname, mod_note]
		Kind.BARRICADE:
			if plank_count >= max_planks:
				return "Barricade fully reinforced."
			plank_count += 1
			_refresh_planks()
			if game_manager:
				game_manager.add_points(25)
			emit_signal("barricade_rebuilt", plank_count)
			return "REBUILT BARRICADE (+25 PTS)"
		Kind.MELEE_PICKUP:
			if activated:
				return ""
			activated = true
			visible = false
			collision_layer = 0
			if player and player.has_method("acquire_melee_weapon"):
				player.acquire_melee_weapon(melee_id)
			return "UPGRADED QUICK MELEE: %s ([V])" % weapon_label
		Kind.BREACH_GATE:
			if activated:
				return ""
			if game_manager and game_manager.points < cost:
				return "Need %d points to unlock %s!" % [cost, gate_label]
			if game_manager:
				game_manager.add_points(-cost)
			activated = true
			collision_layer = 0
			if gate_visual and is_instance_valid(gate_visual):
				_swing_gate()
			_play_spatial(_sfx_latch, 0.72)
			emit_signal("gate_opened")
			if gate_id == "mall":
				return "MALL SECURITY GATE OPEN — DEADLINE PLAZA UNLOCKED"
			if game_manager and game_manager.has_method("on_breach_gate_opened"):
				game_manager.on_breach_gate_opened(gate_id)
			elif game_manager and game_manager.has_method("on_sawmill_gate_opened"):
				game_manager.on_sawmill_gate_opened()
			return "%s BREACHED — NEW WING UNLOCKED!" % gate_label
		Kind.UPGRADE_BENCH:
			if not activated:
				return "Restore Asylum Generator power first!"
			if player == null:
				return ""
			var cur: int = player.current_weapon
			if bool(PlayerBodycam.WEAPONS[cur].get("is_melee", false)):
				if str(player.equipped_melee_id) == "bat" and not player.owned_melee.has("bat_spiked"):
					if game_manager and game_manager.points < 750:
						return "Need 750 points to spike the Baseball Bat!"
					if game_manager:
						game_manager.add_points(-750)
					player.acquire_melee_weapon("bat_spiked")
					_play_spatial(_sfx_reveal, 0.90)
					return "UPGRADED: SPIKED BASEBALL BAT (+40% DMG & BLEED DOT!)"
				return "Equip a firearm, bow, or Baseball Bat to upgrade!"
			var already_up: bool = player.has_method("is_weapon_upgraded") and player.is_weapon_upgraded(cur)
			var no_refill: bool = player.has_method("is_no_refill_weapon") and player.is_no_refill_weapon(cur)
			if already_up:
				var nxt: String = player.get_next_workbench_upgrade(cur) if player.has_method("get_next_workbench_upgrade") else ""
				if nxt != "" and player.has_method("buy_attachment"):
					var res: Dictionary = player.buy_attachment(cur, nxt)
					if bool(res.get("ok", false)):
						_play_spatial(_sfx_reveal, 1.12)
					return str(res.get("msg", ""))
				if no_refill:
					return "Special weapons have limited ammo — no normal refills!"
				var max_m: int = player.get_weapon_mag_size(cur) if player.has_method("get_weapon_mag_size") else int(PlayerBodycam.WEAPONS[cur]["mag_size"])
				if player.ammo_in_mag[cur] >= max_m and player.ammo_reserve[cur] >= int(PlayerBodycam.WEAPONS[cur]["reserve_max"]):
					return "MK-II ammo is already full."
				if game_manager and game_manager.points < 250:
					return "Need 250 points for MK-II ammo!"
				if game_manager:
					game_manager.add_points(-250)
				player.ammo_in_mag[cur] = max_m
				player.ammo_reserve[cur] = int(PlayerBodycam.WEAPONS[cur]["reserve_max"])
				player.weapon_chambered[cur] = true
				_cancel_player_reload(player)
				_play_spatial(_sfx_reveal, 1.12)
				return "MK-II AMMO REFILLED (-250 PTS)"
			if no_refill and player.ammo_in_mag[cur] <= 0 and player.ammo_reserve[cur] <= 0:
				return "Special weapon depleted — no ammo left to upgrade!"
			if game_manager and game_manager.points < cost:
				return "Need %d points to upgrade!" % cost
			if game_manager:
				game_manager.add_points(-cost)
			if player.has_method("upgrade_weapon"):
				player.upgrade_weapon(cur)
			_cancel_player_reload(player)
			_play_spatial(_sfx_reveal, 0.85)
			var wname := str(PlayerBodycam.WEAPONS[cur]["name"])
			emit_signal("weapon_upgraded", cur, wname)
			var has_ext_m: bool = player.has_method("get_weapon_mag_size") and player.get_weapon_mag_size(cur) > int(PlayerBodycam.WEAPONS[cur]["mag_size"])
			return ("UPGRADED: %s MK-II (+45%% DMG & EXTENDED MAG!)" % wname) if has_ext_m else ("UPGRADED: %s MK-II (+45%% DAMAGE!)" % wname)
		Kind.AMMO_CRATE:
			if player == null:
				return ""
			var cur: int = player.current_weapon
			if bool(PlayerBodycam.WEAPONS[cur].get("is_melee", false)):
				return "Equip a firearm or bow to resupply ammo!"
			if player.has_method("is_no_refill_weapon") and player.is_no_refill_weapon(cur):
				return "Special weapon — limited ammo (cannot buy ammo refills!)"
			var max_m: int = player.get_weapon_mag_size(cur) if player.has_method("get_weapon_mag_size") else int(PlayerBodycam.WEAPONS[cur]["mag_size"])
			if player.ammo_in_mag[cur] >= max_m and player.ammo_reserve[cur] >= int(PlayerBodycam.WEAPONS[cur]["reserve_max"]):
				return "Ammo is already full."
			if game_manager and game_manager.points < cost:
				return "Need %d points for ammo resupply!" % cost
			if game_manager:
				game_manager.add_points(-cost)
			player.ammo_in_mag[cur] = max_m
			player.ammo_reserve[cur] = int(PlayerBodycam.WEAPONS[cur]["reserve_max"])
			player.weapon_chambered[cur] = true
			_cancel_player_reload(player)
			_play_spatial(_sfx_reveal, 1.08)
			return "RESUPPLIED %s AMMO (-%d PTS)" % [PlayerBodycam.WEAPONS[cur]["name"], cost]
		Kind.WALL_BUY:
			if player == null or weapon_index < 0 or weapon_index >= PlayerBodycam.WEAPONS.size():
				return ""
			var wname := str(PlayerBodycam.WEAPONS[weapon_index]["name"])
			if wall_buy_id == "explosive_crossbow" and not _owns_explosive_crossbow(player):
				if game_manager and game_manager.points < cost:
					return "Need %d points for explosive broadheads!" % cost
				player.grant_explosive_crossbow()
				if game_manager:
					game_manager.add_points(-cost)
				_play_spatial(_sfx_reveal)
				return "EXPLOSIVE CROSSBOW EQUIPPED — BROADHEAD BOLTS LOADED"
			if player.unlocked_weapons[weapon_index]:
				var max_m: int = player.get_weapon_mag_size(weapon_index) if player.has_method("get_weapon_mag_size") else int(PlayerBodycam.WEAPONS[weapon_index]["mag_size"])
				if player.ammo_in_mag[weapon_index] >= max_m and player.ammo_reserve[weapon_index] >= int(PlayerBodycam.WEAPONS[weapon_index]["reserve_max"]):
					return "%s ammo is already full." % wname
				if game_manager and game_manager.points < ammo_cost:
					return "Need %d points for %s ammo!" % [ammo_cost, wname]
				if game_manager:
					game_manager.add_points(-ammo_cost)
				player.ammo_in_mag[weapon_index] = max_m
				player.ammo_reserve[weapon_index] = int(PlayerBodycam.WEAPONS[weapon_index]["reserve_max"])
				player.weapon_chambered[weapon_index] = true
				if player.current_weapon == weapon_index:
					_cancel_player_reload(player)
				_play_spatial(_sfx_reveal, 1.10)
				return "BOUGHT %s AMMO (-%d PTS)" % [wname, ammo_cost]
			if game_manager and game_manager.points < cost:
				return "Need %d points to buy %s!" % [cost, wname]
			if game_manager:
				game_manager.add_points(-cost)
			if player.has_method("acquire_weapon"):
				player.acquire_weapon(weapon_index, true)
			player.fire_cd = maxf(player.fire_cd, 0.25)
			_play_spatial(_sfx_reveal, 0.96)
			return "PURCHASED WALL WEAPON: %s (-%d PTS)" % [wname, cost]
		Kind.PERK:
			if activated:
				return "Already administered."
			if not _perk_powered:
				return "The dispensary has no power. Start the generator."
			if game_manager and game_manager.points < cost:
				return "Need %d points for %s!" % [cost, _perk_name()]
			if player == null or not player.has_method("grant_perk"):
				return ""
			if game_manager:
				game_manager.add_points(-cost)
			activated = true
			player.grant_perk(perk_id)
			if drawer_node and is_instance_valid(drawer_node):
				if _drawer_t <= 0.0:
					_drawer_rest_z = drawer_node.position.z
				_drawer_t = DRAWER_TIME
				_drawer_clunk = false
				drawer_node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			_play_spatial(_sfx_reveal, 0.8)
			return "%s ADMINISTERED — %s" % [_perk_name(), PlayerBodycam.get_perk_info(perk_id)]
		Kind.TRAP:
			if trap_state == TrapState.ACTIVE:
				return "%s is already active (%ds left)!" % [trap_label, ceili(trap_timer)]
			if trap_state == TrapState.COOLDOWN:
				return "%s recharging (%ds left)..." % [trap_label, ceili(trap_timer)]
			if game_manager and game_manager.points < cost:
				return "Need %d points to activate %s!" % [cost, trap_label]
			if game_manager:
				game_manager.add_points(-cost)
			_prep_trap_fx()
			_set_saw_active(true)
			trap_state = TrapState.ACTIVE
			trap_timer = trap_duration
			_trap_tick = 0.0
			_trap_owner_player = player
			_surge_t = 0.7
			_strobe = 0.0
			if trap_type == "electric":
				_start_hum()
			if trap_fx_node and is_instance_valid(trap_fx_node):
				trap_fx_node.visible = true
			if trap_light and is_instance_valid(trap_light):
				trap_light.visible = true
			if glow_light and is_instance_valid(glow_light):
				glow_light.light_color = Color(1.0, 0.25, 0.14)
				glow_light.light_energy = 2.0
			if trap_type == "flame":
				if _sfx_trap_ignite == null and ResourceLoader.exists("res://assets/audio/flamethrower_ignite.wav"):
					_sfx_trap_ignite = load("res://assets/audio/flamethrower_ignite.wav")
				if trap_fx_node and is_instance_valid(trap_fx_node) and _box_audio:
					_box_audio.global_position = trap_fx_node.global_position
				_play_spatial(_sfx_trap_ignite if _sfx_trap_ignite else _sfx_latch, 0.82)
			elif trap_motor == null:
				_play_spatial(_sfx_latch, 1.25)
			return "ACTIVATED %s (%ds) — CLEAR THE KILL ZONE!" % [trap_label, int(trap_duration)]
		Kind.EXFIL_RADIO:
			match _exfil_state(game_manager):
				"active":
					return "Extraction already inbound — hold the LZ!"
				"done":
					return "Evac is complete."
				"no_power":
					return "The radio is dead. Restore asylum power first."
				"early":
					return "No channel yet — survive to wave %d." % EXFIL_MIN_WAVE
			if game_manager == null or not game_manager.has_method("start_extraction"):
				return ""
			activated = true
			_play_spatial(_sfx_latch, 1.1)
			game_manager.start_extraction()
			return "MAYDAY SENT — EVAC CHOPPER INBOUND. HOLD THE LZ!"
	return ""


func damage_barricade() -> bool:
	if kind != Kind.BARRICADE or plank_count <= 0:
		return false
	plank_count -= 1
	_refresh_planks()
	return true


func _refresh_planks() -> void:
	for i in range(plank_nodes.size()):
		plank_nodes[i].visible = i < plank_count


# =====================================================================================================================
# Mechanical life: the motors, valves, arcs, hinges and lamps that make the machines feel like machines. Everything here
# is visual or audio; the state machines, timers, prompts and damage above are untouched.
# =====================================================================================================================

const PILOT_TIME := 0.22 # the flame trap's blue pilot tongues burn this long before the gas catches


func _one_shot(stream: AudioStream, at: Vector3, pitch: float, vol_db: float, max_d := 18.0) -> void:
	if stream == null or not is_inside_tree():
		return
	var ap := AudioStreamPlayer3D.new()
	ap.stream = stream
	ap.pitch_scale = pitch
	ap.volume_db = vol_db
	ap.unit_size = 3.0
	ap.max_distance = max_d
	add_child(ap)
	ap.global_position = at
	ap.finished.connect(ap.queue_free)
	ap.play()


static func _clack_stream() -> AudioStream:
	if _sfx_clack == null and ResourceLoader.exists("res://assets/audio/reload_bolt_close.wav"):
		_sfx_clack = load("res://assets/audio/reload_bolt_close.wav")
	return _sfx_clack


static func _thud_stream() -> AudioStream:
	if _sfx_thud == null and ResourceLoader.exists("res://assets/audio/melee_kick_thud.wav"):
		_sfx_thud = load("res://assets/audio/melee_kick_thud.wav")
	return _sfx_thud


func _player_near(r: float) -> bool:
	var p := DestructibleProp._player_node()
	return p != null and p.global_position.distance_squared_to(global_position) < r * r


# ---- perk dispensary ------------------------------------------------------------------------------------------------

## Status lamp: red while unpowered, green when ready, steady amber once taken. The backlight runs off a tired
## ballast: it strikes like a tube when the power comes back, now and then blinks or stutters, and hums. The drawer
## shoots out against its stop, holds, and slides home with a soft thunk.
func _update_perk(delta: float) -> void:
	if _perk_ballast == null:
		_perk_ballast = DestructibleProp.Ballast.new(DestructibleProp.Ballast.FLUORESCENT, absi(hash(name)) + 1)
	var b := _perk_ballast
	if _perk_powered and not _perk_was_powered:
		b.cancel(0.0)
		b.rest = 1.0
		b.play("power_on")
		_perk_flick_t = _fx_rng.randf_range(6.0, 14.0)
	elif not _perk_powered and _perk_was_powered:
		b.cancel(1.0)
	_perk_was_powered = _perk_powered
	var msec := float(Time.get_ticks_msec())
	var col := Color(1.0, 0.22, 0.12)
	var e := 0.5
	var k := 1.0
	if activated:
		col = Color(1.0, 0.70, 0.22)
		e = 0.7
	elif _perk_powered:
		col = Color(0.30, 1.0, 0.45)
		e = 1.0 + 0.3 * sin(msec * 0.005)
	if _perk_powered:
		_perk_flick_t -= delta
		if _perk_flick_t <= 0.0:
			_perk_flick_t = _fx_rng.randf_range(6.0, 16.0)
			if not b.busy() and not DestructibleProp.is_capture_frozen() and _player_near(10.0):
				b.play("double_blink" if _fx_rng.randf() < 0.6 else "stutter")
		k = b.tick(delta)
		# and under it all, the faint shimmer of a ballast that has run for decades
		k *= 1.0 - 0.05 * (0.5 + 0.5 * sin(msec * 0.041) * sin(msec * 0.067 + 1.3))
	e *= k
	if glow_light and is_instance_valid(glow_light):
		glow_light.light_color = col
		glow_light.light_energy = e * PERK_GLOW_SCALE
	if lamp_mat:
		lamp_mat.emission = col
		lamp_mat.emission_energy_multiplier = e * 1.6
	_update_perk_hum(k)
	if _drawer_t > 0.0 and drawer_node and is_instance_valid(drawer_node):
		_drawer_t = maxf(0.0, _drawer_t - delta)
		var u := 1.0 - _drawer_t / DRAWER_TIME
		var out := 0.0
		if u < 0.14:
			var x := u / 0.14 - 1.0
			out = 1.0 + 2.70158 * x * x * x + 1.70158 * x * x # ease-out-back: it overshoots its stop and settles
		elif u < 0.66:
			out = 1.0
			if not _drawer_clunk:
				_drawer_clunk = true
				_one_shot(_clack_stream(), drawer_node.global_position, 0.8, -9.0, 10.0)
		else:
			out = 1.0 - smoothstep(0.66, 1.0, u)
		drawer_node.position.z = _drawer_rest_z + out * DRAWER_OUT
		if _drawer_t <= 0.0:
			drawer_node.position.z = _drawer_rest_z
			_one_shot(_thud_stream(), drawer_node.global_position, 1.5, -16.0, 8.0)


func _update_perk_hum(k: float) -> void:
	var want := _perk_powered and is_visible_in_tree() and _player_near(7.0)
	if not want:
		if _perk_hum != null and is_instance_valid(_perk_hum) and _perk_hum.playing:
			_perk_hum.stop()
		return
	if _perk_hum == null:
		if _sfx_hum_loop == null and ResourceLoader.exists("res://assets/audio/mystery_box_hum.wav"):
			_sfx_hum_loop = PlayerBodycam._make_loop_stream(load("res://assets/audio/mystery_box_hum.wav") as AudioStream)
		if _sfx_hum_loop == null:
			return
		_perk_hum = AudioStreamPlayer3D.new()
		_perk_hum.name = "BallastHum"
		_perk_hum.stream = _sfx_hum_loop
		_perk_hum.unit_size = 1.2
		_perk_hum.max_distance = 6.5
		_perk_hum.pitch_scale = 1.9
		_perk_hum.volume_db = -26.0
		add_child(_perk_hum)
		_perk_hum.position = Vector3(0.0, 1.6, 0.2)
	if not _perk_hum.playing:
		_perk_hum.play(_fx_rng.randf() * 2.5)
	# the hum dips with the lamp when the ballast stutters
	_perk_hum.volume_db = -31.0 + 6.0 * clampf(k, 0.0, 1.15)


# ---- traps ----------------------------------------------------------------------------------------------------------

func _prep_trap_fx() -> void:
	if kind != Kind.TRAP:
		return
	_prep_motor()
	if not _glow_ready:
		_prep_glow()
	if trap_type == "electric" and not _tesla_ready:
		_prep_tesla()
	if trap_blade_node and is_instance_valid(trap_blade_node) and not _saw_prepped:
		_prep_saw()


func _prep_motor() -> void:
	if _motor_ready or trap_motor == null or not is_instance_valid(trap_motor):
		return
	_motor_ready = true
	_motor_db = trap_motor.volume_db
	_motor_pitch = trap_motor.pitch_scale
	trap_motor.finished.connect(_on_motor_finished)


## A winding-down motor keeps sounding until its fade is done (its own loop only replays while the trap runs).
func _on_motor_finished() -> void:
	if _motor_tw != null and _motor_tw.is_valid() and _motor_tw.is_running() and trap_state != TrapState.ACTIVE:
		trap_motor.play()


func _end_motor_fade() -> void:
	_motor_tw = null
	if trap_motor and is_instance_valid(trap_motor):
		trap_motor.stop()
		trap_motor.volume_db = _motor_db
		trap_motor.pitch_scale = _motor_pitch


## Emissive copies for the parts that heat up: the flame trap's brass nozzles and the tesla pylons' electrode balls.
## Emission stays enabled in every state (energy 0 = cold), like the activator's pilot lamps, so heating up never
## changes the shader.
func _prep_glow() -> void:
	_glow_ready = true
	var prefix := ""
	if trap_type == "flame":
		prefix = "Nozzle_"
	elif trap_type == "electric":
		prefix = "Electrode_"
	else:
		return
	var by_src := {}
	for n in find_children(prefix + "*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var src := mi.get_active_material(0)
		var m := by_src.get(src) as StandardMaterial3D
		if m == null:
			if src is StandardMaterial3D:
				m = (src as StandardMaterial3D).duplicate() as StandardMaterial3D
			else:
				m = StandardMaterial3D.new()
				m.albedo_color = Color(0.42, 0.36, 0.28)
				m.metallic = 0.8
				m.roughness = 0.4
			m.emission_enabled = true
			m.emission = Color.BLACK
			m.emission_energy_multiplier = 0.0
			m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
			by_src[src] = m
			_glow_mats.append(m)
		mi.material_override = m
		_glow_nodes.append(mi)


func _apply_glow(warm := false) -> void:
	if _glow_mats.is_empty():
		return
	var col := Color.BLACK
	var e := 0.0
	if warm:
		col = Color(1.0, 0.45, 0.15)
		e = 1.0
	elif trap_type == "flame":
		# brass going from dull red to orange as it heats; back down the same way as it cools
		col = Color(0.62, 0.08, 0.02).lerp(Color(1.0, 0.48, 0.14), clampf(_heat * 1.25 - 0.25, 0.0, 1.0))
		e = 1.7 * _heat * _heat
	elif trap_type == "electric":
		if trap_state == TrapState.ACTIVE:
			col = Color(0.55, 0.86, 1.0)
			e = 1.1 + 4.5 * minf(_strobe, 1.4)
		else:
			col = Color(1.0, 0.4, 0.12) # the arc-heated tips cooling
			e = 1.4 * _heat * _heat
	if e <= 0.002 and _glow_last >= 0.0 and _glow_last <= 0.002:
		return
	_glow_last = e
	for m in _glow_mats:
		m.emission = col
		m.emission_energy_multiplier = e


func _prep_saw() -> void:
	_saw_prepped = true
	for n: Node3D in [trap_blade_node, trap_second_blade]:
		if n != null and is_instance_valid(n):
			n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			n.set_meta(&"rest_xy", Vector2(n.rotation.x, n.rotation.y))
	var p := trap_blade_node.get_parent() as Node3D
	# The photoreal gantry trembles with the revs. Never the frame the column blockers live on, never anything holding
	# a collider (the nav fingerprint covers those).
	if p != null and p != self and p.get_parent() != self and p.find_children("*", "CollisionObject3D", true, false).is_empty():
		_saw_frame = p
		_saw_frame_rest = p.position
		p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _spin_saw(delta: float, msec: float) -> void:
	var s := _saw_speed / SAW_TOP_SPEED
	var spin := delta * _saw_speed
	# a 2.4 m plate never runs quite true: it flutters on its arbor, more under load
	var wob := 0.0035 * s * (1.0 + 1.5 * _saw_load)
	var i := 0
	for n: Node3D in [trap_blade_node, trap_second_blade]:
		if n == null or not is_instance_valid(n):
			continue
		var rest: Vector2 = n.get_meta(&"rest_xy", Vector2.ZERO)
		n.rotation.z = fposmod(n.rotation.z + (spin if i == 0 else -spin), TAU)
		n.rotation.x = rest.x + wob * sin(msec * (31.0 - 2.0 * i) + 0.7 * i)
		n.rotation.y = rest.y + wob * sin(msec * (23.0 + 14.0 * i) + 1.3 + 0.8 * i)
		i += 1
	if _saw_frame != null and is_instance_valid(_saw_frame):
		var a := 0.0011 * s * s * (1.0 + 2.0 * _saw_load)
		_saw_frame.position = _saw_frame_rest + Vector3(sin(msec * 97.0) * a, sin(msec * 131.0 + 1.0) * a * 0.6, sin(msec * 83.0 + 2.0) * a)
	for sp in trap_sparks:
		if sp.emitting:
			sp.amount_ratio = clampf(0.1 + 0.9 * s * s, 0.0, 1.0)
			sp.speed_scale = 0.55 + 0.55 * s + 0.6 * _saw_load
	if trap_motor and trap_motor.playing and (_motor_tw == null or not _motor_tw.is_valid()):
		trap_motor.pitch_scale = _motor_pitch * (0.62 + 0.4 * s - 0.14 * _saw_load)


func _settle_saw() -> void:
	for n: Node3D in [trap_blade_node, trap_second_blade]:
		if n != null and is_instance_valid(n) and n.has_meta(&"rest_xy"):
			var rest: Vector2 = n.get_meta(&"rest_xy")
			n.rotation.x = rest.x
			n.rotation.y = rest.y
	if _saw_frame != null and is_instance_valid(_saw_frame):
		_saw_frame.position = _saw_frame_rest


## Rip-saw spin-up / coast, nozzle and electrode heat, the tesla strobe: runs every frame in every trap state.
func _animate_trap_mechanics(delta: float, dt: float, msec: float) -> void:
	var active := trap_state == TrapState.ACTIVE
	_strobe = maxf(0.0, _strobe - dt * 7.0)
	if trap_blade_node and is_instance_valid(trap_blade_node):
		if not _saw_prepped:
			_prep_saw()
		var was_moving := _saw_speed > 0.0005
		if active:
			# the hydraulic drive pulls the plates up to speed, sagging whenever a body is in the teeth
			var target := SAW_TOP_SPEED * (1.0 - 0.22 * _saw_load)
			_saw_speed += (target - _saw_speed) * (1.0 - exp(-delta / 0.45))
		elif _saw_speed > 0.0:
			# power cut: the heavy plates coast down for several seconds
			_saw_speed = maxf(0.0, _saw_speed - delta * (3.0 + 0.16 * _saw_speed))
		_saw_load = maxf(0.0, _saw_load - dt * 2.2)
		if _saw_speed > 0.0005:
			_spin_saw(delta, msec)
		elif was_moving:
			_settle_saw()
	if trap_type == "flame" or trap_type == "electric":
		if active:
			_heat = minf(1.0, _heat + dt / (5.0 if trap_type == "flame" else 2.5))
		elif _heat > 0.0:
			_heat = maxf(0.0, _heat - dt / (9.0 if trap_type == "flame" else 4.0))
			if trap_type == "flame" and _heat > 0.35:
				_wisp(dt)
		if not _trap_warming:
			_apply_glow()


## Smoke curling off the hot nozzles after the gas is cut.
func _wisp(dt: float) -> void:
	_wisp_t -= dt
	if _wisp_t > 0.0 or _glow_nodes.is_empty():
		return
	_wisp_t = _fx_rng.randf_range(0.3, 0.7)
	var vfx := VFXManager.instance
	if vfx == null or not vfx.has_method("spawn_tinted_mist") or not _player_near(26.0):
		return
	var n := _glow_nodes[_fx_rng.randi() % _glow_nodes.size()]
	if is_instance_valid(n):
		vfx.spawn_tinted_mist(n.global_position + Vector3(0.0, 0.06, 0.0), Vector3.UP, Color(0.2, 0.19, 0.18, 0.3 * _heat), 0.22 * _heat)


## Burner bed: a blue pilot tongue at every nozzle, then each burner catches on its own delay with a whoomph that
## overshoots and settles into its own flow rhythm; gas pressure surges through the header every couple of seconds;
## the bed sags as the gas is cut. Meta "burner" = (phase, flow rate rad/s, ignition delay s, flow depth), set by
## WorldBuilder.
func _animate_flames(el: float, msec: float, dt: float) -> void:
	var gas := 1.0 - smoothstep(trap_duration - 0.7, trap_duration, el)
	_surge_t -= dt
	if _surge_t <= 0.0:
		_surge_t = _fx_rng.randf_range(1.3, 2.6)
		_surge_peak = _fx_rng.randf_range(0.1, 0.22)
		_surge_age = 0.0
	_surge_age += dt
	_surge = _surge_peak * sin(PI * clampf(_surge_age / 0.4, 0.0, 1.0)) * gas
	for ch in trap_fx_node.get_children():
		if not ch.has_meta(&"burner"):
			continue
		var b: Vector4 = ch.get_meta(&"burner")
		var t0 := PILOT_TIME + b.z
		var pilot := smoothstep(0.0, 0.06, el) * (1.0 - smoothstep(t0, t0 + 0.1, el))
		var ign := smoothstep(t0, t0 + 0.32, el)
		var whoomph := 1.0 + 0.4 * smoothstep(t0, t0 + 0.18, el) * exp(-maxf(0.0, el - t0 - 0.18) * 5.0)
		var flow := 1.0 + b.w * (0.62 * sin(msec * b.y + b.x) + 0.38 * sin(msec * b.y * 2.37 + b.x * 1.7))
		var h := ign * flow * whoomph * (1.0 + _surge) * lerpf(0.25, 1.0, gas)
		var lit := maxf(h, pilot * 0.085)
		(ch as Node3D).visible = lit > 0.02
		(ch as Node3D).scale = Vector3(lerpf(0.18, 1.0, ign) * lerpf(0.9, 1.0, gas), maxf(0.04, lit), 1.0)
	if trap_motor and trap_motor.playing and (_motor_tw == null or not _motor_tw.is_valid()):
		trap_motor.pitch_scale = _motor_pitch * (1.0 + 0.3 * _surge)
		trap_motor.volume_db = _motor_db + 5.0 * _surge


func _trap_light_energy(el: float, msec: float) -> float:
	if not _light_base_set:
		_light_base_set = true
		_light_base = trap_light.light_color
	if trap_type == "flame":
		var flk := 0.78 + 0.36 * sin(msec * 25.0)
		var ign := smoothstep(PILOT_TIME, PILOT_TIME + 0.12, el)
		var flash := exp(-maxf(0.0, el - PILOT_TIME - 0.1) * 6.0) * ign
		trap_light.light_color = _light_base.lerp(Color(1.0, 0.86, 0.62), flash * 0.6)
		return 7.2 * flk * maxf(ign * (1.0 + 1.5 * flash) * (1.0 + 1.3 * _surge), 0.06)
	if trap_type == "electric":
		return 7.2 * (0.1 + 0.3 * absf(sin(msec * 42.0)) + 1.4 * minf(_strobe, 1.4))
	return 5.5 * (0.78 + 0.36 * sin(msec * 25.0)) * clampf(_saw_speed / SAW_TOP_SPEED, 0.15, 1.0)


## The straight arc tubes become live bolts: jagged, forking ribbons between each electrode pair, re-struck a few
## dozen times a second, using the tubes' own additive materials (so no new shader).
func _prep_tesla() -> void:
	_tesla_ready = true
	if trap_fx_node == null or not is_instance_valid(trap_fx_node):
		return
	var cores: Array[MeshInstance3D] = []
	for ch in trap_fx_node.get_children():
		var mi := ch as MeshInstance3D
		if mi == null or not (mi.mesh is CylinderMesh):
			continue
		var cm := mi.mesh as CylinderMesh
		if cm.top_radius < 0.03:
			cores.append(mi)
			if _tesla_core == null:
				_tesla_core = cm.material
		elif _tesla_halo == null:
			_tesla_halo = cm.material
	if cores.is_empty() or _tesla_core == null:
		return
	if _tesla_halo is StandardMaterial3D:
		var g := (_tesla_halo as StandardMaterial3D).duplicate() as StandardMaterial3D
		g.albedo_color.a *= 0.3
		_tesla_glow = g
	for mi in cores:
		var h := (mi.mesh as CylinderMesh).height * 0.5
		var axis := (mi.transform.basis * Vector3.UP).normalized()
		_tesla_pairs.append([mi.position + axis * h, mi.position - axis * h])
	for ch in trap_fx_node.get_children():
		if ch is MeshInstance3D and (ch as MeshInstance3D).mesh is CylinderMesh:
			(ch as MeshInstance3D).visible = false
	_tesla_im = ImmediateMesh.new()
	_tesla_bolts = MeshInstance3D.new()
	_tesla_bolts.name = "ArcBolts"
	_tesla_bolts.mesh = _tesla_im
	_tesla_bolts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tesla_bolts.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	trap_fx_node.add_child(_tesla_bolts)


func _animate_tesla(dt: float, msec: float) -> void:
	if not _tesla_ready:
		_prep_tesla()
	if _tesla_im == null:
		# no bolts could be built: the old straight-arc jitter
		for ci in range(trap_fx_node.get_child_count()):
			var ch := trap_fx_node.get_child(ci)
			if ch is MeshInstance3D:
				(ch as Node3D).scale.x = 0.7 + 0.6 * absf(sin(msec * 52.0 + float(ci) * 2.1))
		return
	for v: Array in _tesla_victims:
		v[1] = float(v[1]) - dt
	_tesla_victims = _tesla_victims.filter(func(v: Array) -> bool: return float(v[1]) > 0.0)
	_tesla_t -= dt
	if _tesla_t <= 0.0:
		_tesla_t = _fx_rng.randf_range(0.035, 0.085)
		_draw_bolts()
	if _hum != null and is_instance_valid(_hum) and _hum.playing and (_hum_tw == null or not _hum_tw.is_valid()):
		_hum.pitch_scale = 1.0 + 0.1 * minf(_strobe, 1.4)
		_hum.volume_db = HUM_DB + 3.0 * minf(_strobe, 1.0)


func _draw_bolts() -> void:
	if _tesla_im == null:
		return
	var eye := Vector3(0.0, 0.0, 12.0)
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp != null else null
	if cam != null and trap_fx_node.is_inside_tree():
		eye = trap_fx_node.global_transform.affine_inverse() * cam.global_position
	var paths: Array[PackedVector3Array] = []
	var widths := PackedFloat32Array()
	var fired := 0
	for pr: Array in _tesla_pairs:
		if _fx_rng.randf() < 0.2:
			continue # this gap missed the strike: the crackle is in the gaps
		fired += 1
		var a: Vector3 = pr[0]
		var b: Vector3 = pr[1]
		var path := _bolt_path(a, b, 0.07, 6, 0.1)
		paths.append(path)
		widths.append(1.0)
		# a fork or two crawling off the main channel
		for f in _fx_rng.randi_range(0, 2):
			var from := path[_fx_rng.randi_range(3, path.size() - 4)]
			var to := from + Vector3(_fx_rng.randf_range(-0.35, 0.35), _fx_rng.randf_range(-0.45, 0.12), _fx_rng.randf_range(-0.3, 0.3))
			paths.append(_bolt_path(from, to, 0.16, 4, 0.0))
			widths.append(-0.55) # negative: tapers to a point
	for vv: Array in _tesla_victims:
		var to: Vector3 = vv[0]
		var best := Vector3.ZERO
		var bd := INF
		for pr: Array in _tesla_pairs:
			for e: Vector3 in [pr[0], pr[1]]:
				var d := e.distance_squared_to(to)
				if d < bd:
					bd = d
					best = e
		if bd < INF:
			paths.append(_bolt_path(best, to, 0.1, 5, 0.0))
			widths.append(1.2)
	_tesla_im.clear_surfaces()
	if paths.is_empty():
		return
	# three additive layers fake the plasma's falloff: a wide faint bloom, a tight halo, a hair-thin white-hot core
	# (one flat halo band read as a neon tube's outline)
	if _tesla_glow != null:
		_tesla_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _tesla_glow)
		for i in paths.size():
			_bolt_ribbon(paths[i], 0.17 * widths[i], eye)
		_tesla_im.surface_end()
	if _tesla_halo != null:
		_tesla_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _tesla_halo)
		for i in paths.size():
			_bolt_ribbon(paths[i], 0.055 * widths[i], eye)
		_tesla_im.surface_end()
	_tesla_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _tesla_core)
	for i in paths.size():
		_bolt_ribbon(paths[i], 0.02 * widths[i], eye)
	_tesla_im.surface_end()
	if fired > 0:
		_strobe = maxf(_strobe, 0.45 + 0.4 * float(fired) / float(maxi(1, _tesla_pairs.size())))


## A lightning channel from a to b: midpoint displacement (amp x length at the first split, then 0.6x each level, so
## the fine kinks survive), bowed up by `lift` metres at the middle (hot plasma rises).
func _bolt_path(a: Vector3, b: Vector3, amp: float, levels: int, lift: float) -> PackedVector3Array:
	var pts := PackedVector3Array([a, b])
	var ax := b - a
	var length := ax.length()
	if length < 0.01:
		return pts
	var dir := ax / length
	var s1 := dir.cross(Vector3.UP)
	if s1.length_squared() < 0.01:
		s1 = dir.cross(Vector3.RIGHT)
	s1 = s1.normalized()
	var s2 := dir.cross(s1).normalized()
	var disp := amp * length
	for lv in levels:
		var out := PackedVector3Array()
		for i in pts.size() - 1:
			out.append(pts[i])
			out.append((pts[i] + pts[i + 1]) * 0.5 + s1 * _fx_rng.randf_range(-disp, disp) + s2 * _fx_rng.randf_range(-disp, disp) * 0.8)
		out.append(pts[pts.size() - 1])
		pts = out
		disp *= 0.6
	if lift != 0.0:
		for i in pts.size():
			var t := float(i) / float(pts.size() - 1)
			pts[i] += Vector3.UP * lift * 4.0 * t * (1.0 - t)
	return pts


## A camera-facing ribbon along a bolt; `w` < 0 tapers it to a point at the far end (a fork).
func _bolt_ribbon(pts: PackedVector3Array, w: float, eye: Vector3) -> void:
	var n := pts.size()
	if n < 2:
		return
	var taper := w < 0.0
	var width := absf(w)
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	for i in n:
		var p := pts[i]
		var tan := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var side := tan.cross(eye - p)
		if side.length_squared() < 1e-8:
			side = tan.cross(Vector3.UP)
		side = side.normalized()
		var t := float(i) / float(n - 1)
		var hw := width * 0.5 * ((1.0 - 0.85 * t) if taper else 1.0)
		var l := p - side * hw
		var r := p + side * hw
		if i > 0:
			_im_tri(prev_l, prev_r, r, eye)
			_im_tri(prev_l, r, l, eye)
		prev_l = l
		prev_r = r


func _im_tri(a: Vector3, b: Vector3, c: Vector3, eye: Vector3) -> void:
	var nrm := (c - a).cross(b - a)
	if nrm.dot(eye - a) < 0.0:
		var t := b
		b = c
		c = t
		nrm = -nrm
	_tesla_im.surface_set_normal(nrm.normalized())
	_tesla_im.surface_set_uv(Vector2(0.0, 0.0))
	_tesla_im.surface_add_vertex(a)
	_tesla_im.surface_set_uv(Vector2(1.0, 0.0))
	_tesla_im.surface_add_vertex(b)
	_tesla_im.surface_set_uv(Vector2(1.0, 1.0))
	_tesla_im.surface_add_vertex(c)


func _start_hum() -> void:
	if trap_fx_node == null or not is_instance_valid(trap_fx_node) or not is_inside_tree():
		return
	if _hum == null:
		if _sfx_arc_loop == null and ResourceLoader.exists("res://assets/audio/shock_arc_loop.wav"):
			_sfx_arc_loop = PlayerBodycam._make_loop_stream(load("res://assets/audio/shock_arc_loop.wav") as AudioStream)
		if _sfx_arc_loop == null:
			return
		_hum = AudioStreamPlayer3D.new()
		_hum.name = "ArcHum"
		_hum.stream = _sfx_arc_loop
		_hum.unit_size = 4.0
		_hum.max_distance = 26.0
		add_child(_hum)
		_hum.position = trap_fx_node.position
	if _hum_tw != null and _hum_tw.is_valid():
		_hum_tw.kill()
	_hum.pitch_scale = 0.7
	_hum.volume_db = HUM_DB - 18.0
	_hum.play(_fx_rng.randf() * 2.0)
	_hum_tw = _hum.create_tween()
	_hum_tw.set_parallel(true)
	_hum_tw.tween_property(_hum, "volume_db", HUM_DB, 0.45)
	_hum_tw.tween_property(_hum, "pitch_scale", 1.0, 0.45).set_ease(Tween.EASE_OUT)
	if _sfx_arm == null and ResourceLoader.exists("res://assets/audio/shock_arm.wav"):
		_sfx_arm = load("res://assets/audio/shock_arm.wav")
	_one_shot(_sfx_arm, trap_fx_node.global_position, 0.9, -4.0, 24.0)


## The coils discharge and the hum sags away.
func _fade_hum() -> void:
	if _hum == null or not is_instance_valid(_hum) or not _hum.playing:
		return
	if _hum_tw != null and _hum_tw.is_valid():
		_hum_tw.kill()
	_hum_tw = _hum.create_tween()
	_hum_tw.set_parallel(true)
	_hum_tw.tween_property(_hum, "volume_db", HUM_DB - 34.0, 2.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_hum_tw.tween_property(_hum, "pitch_scale", 0.5, 2.6)
	_hum_tw.chain().tween_callback(_hum.stop)


func _on_trap_shutoff() -> void:
	_tesla_victims.clear()
	if _tesla_im != null:
		_tesla_im.clear_surfaces()
	_surge = 0.0
	if trap_type == "electric":
		_fade_hum()


func _reset_trap_mechanics() -> void:
	_saw_speed = 0.0
	_saw_load = 0.0
	if _saw_prepped:
		_settle_saw()
	_heat = 0.0
	_strobe = 0.0
	_surge = 0.0
	_glow_last = -1.0
	_apply_glow()
	_lever_angle = 0.0
	_lever_vel = 0.0
	_lever_hit = false
	_ratchet_step = -1
	if trap_lever and is_instance_valid(trap_lever):
		trap_lever.rotation.x = 0.0
	_tesla_victims.clear()
	if _tesla_im != null:
		_tesla_im.clear_surfaces()
	if _hum_tw != null and _hum_tw.is_valid():
		_hum_tw.kill()
	_hum_tw = null
	if _hum != null and is_instance_valid(_hum):
		_hum.stop()


# ---- chest lid, gates -----------------------------------------------------------------------------------------------

## The chest lid on its hinge: flung up against its stay chain (and bouncing off it), dropped shut under its own
## weight (slams, kicks up off the rim and settles).
func _drive_lid(target: float, delta: float) -> void:
	if not _lid_ready:
		_lid_ready = true
		_lid_angle = lid_node.rotation.x
		lid_node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if delta >= 0.2:
		_lid_angle = target
		_lid_vel = 0.0
		lid_node.rotation.x = _lid_angle
		return
	var opening := target < -0.1
	var n := maxi(1, ceili(delta / 0.006))
	var h := delta / float(n)
	for i in n:
		var acc := 0.0
		if opening:
			acc = (target - _lid_angle) * 62.0 - _lid_vel * 6.2
		else:
			# its own weight: the closing torque grows as the lid tips toward flat
			acc = (target - _lid_angle) * 14.0 + 22.0 * cos(_lid_angle) - _lid_vel * 1.6
		_lid_vel += acc * h
		_lid_angle += _lid_vel * h
		if _lid_angle > 0.0:
			if _lid_vel > 1.0:
				_one_shot(_thud_stream(), lid_node.global_position, randf_range(0.7, 0.8), lerpf(-24.0, -6.0, clampf(_lid_vel / 9.0, 0.0, 1.0)), 18.0)
				_lid_vel = -_lid_vel * 0.24
			else:
				_lid_vel = 0.0
			_lid_angle = 0.0
		elif _lid_angle < LID_STOP:
			_lid_angle = LID_STOP
			if _lid_vel < -1.5:
				_one_shot(_clack_stream(), lid_node.global_position, 0.62, -12.0, 14.0)
			_lid_vel = -_lid_vel * 0.3
	lid_node.rotation.x = _lid_angle


## A paid-for gate swings open on its hinges, overruns a touch and settles back off its stop. A gate whose leaf holds a
## collider still jumps open at once (nothing solid ever sweeps through the player).
func _swing_gate() -> void:
	if _gate_tw != null and _gate_tw.is_valid():
		_gate_tw.kill()
	_gate_tw = null
	if not gate_visual.is_inside_tree() or not gate_visual.find_children("*", "CollisionObject3D", true, false).is_empty():
		gate_visual.rotation.y = gate_open_yaw
		return
	var gv := gate_visual
	gv.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_gate_tw = create_tween()
	_gate_tw.tween_property(gv, "rotation:y", gate_open_yaw * 1.035, 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_gate_tw.tween_property(gv, "rotation:y", gate_open_yaw * 0.992, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_gate_tw.tween_property(gv, "rotation:y", gate_open_yaw, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
