extends CharacterBody3D
class_name ZombieAI

enum Variant { TACTICAL_SOLDIER, ASYLUM_PATIENT, RUNNER, BRUISER, EXPLODER, SPITTER, SCREAMER, BUTCHER, SIEGE_BRUTE, SHIELD_TROOPER, HELLHOUND }
enum State { SPAWNING, CHASE, WINDUP, STRIKE, RECOVER, STAGGER, TRIPPED, DEAD, KNOCKDOWN, GRAB, SPECIAL, CHARGE, LEAP, DORMANT }

@export var variant: Variant = Variant.TACTICAL_SOLDIER
@export var max_health: float = 110.0
@export var move_speed: float = 2.25
@export var attack_damage: float = 22.0

var health: float = 110.0
var dead: bool = false
var state: State = State.CHASE
var target: Node3D = null
var anim_phase: float = 0.0
var attack_cd: float = 0.0
var state_timer: float = 0.0
var growl_timer: float = 3.0
var pain_sfx_cd: float = 0.0
var deterministic_pose: bool = false

# Poise & locational damage state
var poise: float = 0.0
var poise_max: float = 60.0
var poise_immunity: float = 0.0
var head_dmg: float = 0.0
var l_arm_dmg: float = 0.0
var r_arm_dmg: float = 0.0
var left_leg_dmg: float = 0.0
var right_leg_dmg: float = 0.0
var dismembered: Dictionary = {} # zone -> true ("HEAD", "ARM_L", "ARM_R", "LEG_L", "LEG_R")
# REAL BODYCAM eye-shine: the zombie's own glossy eye surfaces get a faint pale retro-reflective glint while it faces the
# lens 4..26 m out of the dark (material emission only: zero lights, zero extra meshes, off on death / decapitation)
static var eyeshine_enabled: bool = false
var _eye_mats: Array[StandardMaterial3D] = []
var _eye_scanned: bool = false
var _eye_tick: float = 0.0
var _eye_e: float = 0.0
var _eye_glint: MeshInstance3D = null # bodies whose eyes live inside the head skin shader: two tiny socket glints
static var _eye_glint_mesh: ArrayMesh = null
static var _eye_glint_mat: StandardMaterial3D = null
# Eye-socket centres relative to the head bone in the rig's rest frame (metres: up, forward, half separation)
const EYE_GLINT_UP := 0.092
const EYE_GLINT_FWD := 0.084
const EYE_GLINT_SEP := 0.031
var _frozen_rest_rot: Dictionary = {} # bone_idx -> Quaternion
var crippled_side: int = 0 # -1 left, +1 right, 0 none
var is_crawler: bool = false
var disabled_arm_side: int = 0 # -1 left, +1 right
var disabled_arm_timer: float = 0.0
var burn_timer: float = 0.0
var burn_dps: float = 26.0
var _burn_tick: float = 0.0
var shock_timer: float = 0.0
var _shock_tick: float = 0.0
# --- Electrocution (Shock Grenade / electric traps): authored convulsion layer, body arcs and death finisher ---
var _shock_source: Vector3 = Vector3.INF # world position the current bolt came from (INF = unknown)
var _shock_is_chain: bool = false # arrived as a chain-jump from another body (softer jolt)
var _shock_peak: float = 0.0 # 0..1 bolt-strike jolt, snaps to 1 on a full strike and decays over ~0.6 s
var _shock_accum: float = 0.0 # cumulative seconds of exposure (Exploder sac overload), bleeds off slowly once clear
var _shock_dur: float = 0.0 # length of the current exposure window (drives the 0.08x -> 0.22x drift recovery)
var _shock_blend: float = 0.0 # 0..1 smoothed weight of the electrocution pose layer
var _shock_kneel: float = 0.0 # Runner: momentum skid onto one knee
var _shock_skid_t: float = 0.0
var _shock_clock: float = 0.0 # deterministic convulsion clock (frozen by set_shock_preview for contact sheets)
var _shock_age: float = 99.0 # seconds since the last full bolt strike
var _shock_sfx_cd: float = 0.0
var _corpse_shock_timer: float = 0.0 # residual galvanic twitching on a ragdoll that died electrocuted
var _corpse_twitch_t: float = 0.0
var _shock_fx_mi: MeshInstance3D = null
var _shock_fx_mesh: ImmediateMesh = null
var _shock_fx_on: bool = false
var _shock_fx_intensity: float = 0.0
var _shock_arc_t: float = 0.0
var _shock_spark_t: float = 0.0
var _shock_smoke_t: float = 0.0
var _shock_mist_t: float = 0.0
var _shock_strobe_hz: float = 45.0
var _shock_last_draw_frame: int = -100
static var _lite_fx: int = -1 # 1 on WebGL2 / Compatibility (lazy)
static var _ragdoll_frame: int = -1
static var _ragdolls_this_frame: int = 0
var _shock_rng: RandomNumberGenerator = null
var _shock_nodes: Array[Dictionary] = [] # arc endpoints: {"bone": int, "local": Vector3 (bone space), "part": Node3D?}
var _shock_pairs: Array[Vector3i] = [] # (node a, node b, 1 = kit hotspot pair)
var _shock_arcs: Array[Dictionary] = [] # live jagged arcs (random shape re-rolled every 0.06-0.09 s)
var _shock_sac_base: Dictionary = {} # Exploder kit sac -> [rest Transform3D, local AABB centre]
static var _shock_arc_mat: StandardMaterial3D = null
static var _sfx_electrocute: AudioStream = null
static var _electrocute_loaded: bool = false
static var _shock_spark_global_msec: int = 0 # crowd budgets for the shared pooled spark / mist emitters
static var _shock_mist_global_msec: int = 0
static var _shock_sfx_window_msec: int = 0
static var _shock_sfx_window_count: int = 0
var bleed_timer: float = 0.0
var bleed_dps: float = 20.0
var _bleed_tick: float = 0.0
var _status_light: OmniLight3D = null
var _burn_fx_root: Node3D = null
var _burn_attachments: Array[Node3D] = []
var _burn_flame_mats: Array[ShaderMaterial] = []
var _burn_flame_nodes: Array[MeshInstance3D] = []
var _burn_smoke_entries: Array[Dictionary] = []
var _burn_char: float = 0.0
var _burn_char_mats: Array[ShaderMaterial] = []
var _burn_char_inited: bool = false
var _burn_panic_cd: float = 0.0
var _burn_heat_level: float = 0.0
var _burn_flail: float = 0.0 # 1 -> 0 ignition panic (frantic face / chest swatting), drives the procedural flail
# Ragdoll tumble telemetry + stair impact thuds (see _tick_ragdoll_tumble)
var _rag_prev_v: Dictionary = {} # PhysicalBone3D -> last linear velocity
var _rag_thud_cd: float = 0.0
var _rag_thud_flip: bool = false
var _rag_on_slope: bool = false
var _rag_slope_n: Vector3 = Vector3.UP
var _rag_probe_tick: int = 0
var stair_thud_count: int = 0
var _rag_tumble_kick: Vector3 = Vector3.ZERO # stair-tumble death: one head-over-heels angular kick once the body is live
var ragdoll_roll_accum: float = 0.0 # radians the torso has rotated while tumbling (review telemetry)
var _rag_prev_basis: Basis = Basis.IDENTITY
# Living knockdown slides / tumbles down stairs and slopes
var _kd_last_dmg_y: float = 0.0
var _kd_sliding: bool = false
var _kd_stair_hits: int = 0
var _corpse_smolder_timer: float = 0.0
static var _burn_fire_shader: Shader = null
static var _burn_fire_tex: Texture2D = null
static var _burn_crackle_stream: AudioStream = null
static var _burn_crackle_voices: int = 0 # live burn-crackle emitters (bounded: 3 desktop / 2 web)
static var _burn_soot_last_ms: int = 0 # shared rate limit, so a burning horde cannot starve the soot pool
var _burn_crackle: AudioStreamPlayer3D = null
var _burn_soot_t: float = 0.0
var _burn_live: float = 0.0 # 0..1 smoothed "actively on fire" weight (skin ember / char boost, firelight, crackle)
var _burn_base_sizes: Array[Vector2] = []
# Body-hugging fire shell: one ShaderMaterial per burning body, set as next_pass of every (duplicated) body surface
static var _burn_shell_shader: Shader = null
static var _burn_shell_live: int = 0 # bodies currently wearing the shell (bounded: 10 desktop / 5 web & Compat)
var _burn_shell_mat: ShaderMaterial = null
var _burn_shell_on: bool = false
var _burn_body_mats: Array[BaseMaterial3D] = [] # duplicated clothing / gear surfaces that char with the skin
var _burn_body_orig: Array[Array] = [] # [albedo Color, roughness] of each, before charring
var _burn_all_dups: Array[Material] = [] # every duplicated body surface (skin + clothing): carriers of the shell pass


## Web and the native Compatibility renderer share the compact burn rig (5 emitters, no per-body light).
static func _burn_lite() -> bool:
	return OS.has_feature("web") or RenderingServer.get_current_rendering_method() == "gl_compatibility"


func _ensure_burn_fx() -> void:
	if not _burn_attachments.is_empty():
		return
	if _burn_fire_shader == null and ResourceLoader.exists("res://shaders/realistic_fire.gdshader"):
		_burn_fire_shader = load("res://shaders/realistic_fire.gdshader") as Shader
		if _burn_fire_shader and ResourceLoader.exists("res://assets/textures/fire_noise_256.png"):
			_burn_fire_shader.set_default_texture_parameter(&"noise_tex", load("res://assets/textures/fire_noise_256.png") as Texture2D)
		if _burn_fire_shader and ResourceLoader.exists("res://assets/textures/fire_plume_sheet_64.png"):
			_burn_fire_shader.set_default_texture_parameter(&"plume_tex", load("res://assets/textures/fire_plume_sheet_64.png") as Texture2D)
	if _burn_fire_tex == null and ResourceLoader.exists("res://assets/textures/fire_plume_sheet.png"):
		_burn_fire_tex = load("res://assets/textures/fire_plume_sheet.png") as Texture2D
	if _burn_fire_shader == null:
		return

	# Anchor photoreal video-plume flames directly to skeleton bones so fire moves 1:1 with torso, head, limbs & ragdoll.
	# Many small staggered tongues from the shins to the scalp (never one rectangular block on the chest over a pair of
	# unlit legs): each slot is a compact card whose size, playback rate and plate framing differ from its neighbours.
	# Leg bones run hip -> knee -> ankle along their local +Y, so those offsets slide the card down the limb.
	# The body itself burns through the fire shell pass (_attach_burn_shell). These cards are only the larger leaping
	# plumes that rise above the silhouette: over the head, off both shoulders, up the back and out of the waist.
	var slots: Array[Dictionary] = [
		{"bone": head_bone, "pos": Vector3(0.0, 0.24, 0.0), "size": Vector2(0.44, 0.72), "fps": 21.0, "flip": 1.0},
		{"bone": l_arm_bone, "pos": Vector3(0.0, 0.06, 0.0), "size": Vector2(0.36, 0.62), "fps": 19.5, "flip": -1.0},
		{"bone": r_arm_bone, "pos": Vector3(0.0, 0.06, 0.0), "size": Vector2(0.36, 0.62), "fps": 20.5, "flip": 1.0},
		{"bone": spine2_bone, "pos": Vector3(0.02, 0.22, -0.10), "size": Vector2(0.50, 0.78), "fps": 17.0, "flip": -1.0},
		{"bone": spine2_bone, "pos": Vector3(0.0, 0.12, 0.10), "size": Vector2(0.46, 0.66), "fps": 18.0, "flip": 1.0},
		{"bone": hips_bone, "pos": Vector3(0.0, 0.10, 0.06), "size": Vector2(0.44, 0.60), "fps": 18.5, "flip": -1.0},
	]
	if _burn_lite():
		# WebGL2 / Compatibility: 4 plumes (head, one shoulder alternating per body, back, waist)
		var odd := (get_instance_id() & 1) == 1
		slots = [
			{"bone": head_bone, "pos": Vector3(0.0, 0.24, 0.0), "size": Vector2(0.44, 0.72), "fps": 21.0, "flip": -1.0},
			{"bone": r_arm_bone if odd else l_arm_bone, "pos": Vector3(0.0, 0.06, 0.0), "size": Vector2(0.38, 0.64), "fps": 19.5, "flip": 1.0},
			{"bone": spine2_bone, "pos": Vector3(0.02, 0.20, -0.08), "size": Vector2(0.52, 0.80), "fps": 18.0, "flip": 1.0},
			{"bone": hips_bone, "pos": Vector3(0.0, 0.10, 0.06), "size": Vector2(0.46, 0.62), "fps": 18.5, "flip": -1.0},
		]

	for si in range(slots.size()):
		var cfg: Dictionary = slots[si]
		var b_idx: int = int(cfg["bone"])
		var holder: Node3D = null
		if skeleton != null and b_idx >= 0 and b_idx < skeleton.get_bone_count():
			var ba := BoneAttachment3D.new()
			ba.name = "BurnBoneFX_%d" % si
			ba.bone_idx = b_idx
			ba.visible = false
			skeleton.add_child(ba)
			holder = ba
		else:
			if _burn_fx_root == null or not is_instance_valid(_burn_fx_root):
				_burn_fx_root = Node3D.new()
				_burn_fx_root.name = "BurnFireFX"
				_burn_fx_root.visible = false
				add_child(_burn_fx_root)
			holder = _burn_fx_root
		var sm := ShaderMaterial.new()
		sm.shader = _burn_fire_shader
		if _burn_fire_tex:
			sm.set_shader_parameter("fire_tex", _burn_fire_tex)
			sm.set_shader_parameter("has_fire_tex", 1.0)
		sm.set_shader_parameter("atlas_fps", float(cfg["fps"]))
		# Engulfing flames play the 32-frame video plume (smooth cross-blended frames, calibrated heat colours)
		sm.set_shader_parameter("use_plume", 1.0)
		sm.set_shader_parameter("plume_fps", float(cfg["fps"]) + 4.0)
		sm.set_shader_parameter("flip_x", float(cfg["flip"]))
		sm.set_shader_parameter("flame_speed", 3.0 + fposmod(float(si) * 0.37, 1.6))
		sm.set_shader_parameter("phase_seed", float(si) * 3.17 + randf() * 6.0)
		sm.set_shader_parameter("intensity", 1.38)
		sm.set_shader_parameter("smoke_mix", 0.58)
		sm.set_shader_parameter("fade_alpha", 1.0)
		sm.set_shader_parameter("billboard_y", 1.0)
		sm.set_shader_parameter("jet_mode", 0.0)
		# Out to the surface of the limb it burns on (trunk ~0.22 m deep, limbs ~0.11 m), toward whoever is looking
		var trunk: bool = b_idx == spine2_bone or b_idx == hips_bone or b_idx == spine_bone or b_idx == l_upleg_bone or b_idx == r_upleg_bone
		sm.set_shader_parameter("view_push", (0.22 if trunk else (0.15 if b_idx == head_bone else 0.14)) * randf_range(0.9, 1.15))
		var sz := (cfg["size"] as Vector2) * Vector2(randf_range(0.88, 1.14), randf_range(0.86, 1.16))
		var qm := QuadMesh.new()
		qm.size = sz
		qm.material = sm
		var mi := MeshInstance3D.new()
		mi.mesh = qm
		mi.position = (cfg["pos"] as Vector3) if holder is BoneAttachment3D else Vector3(0.0, 0.55 + 0.11 * float(si % 8), 0.16)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mi)
		if not _burn_attachments.has(holder):
			_burn_attachments.append(holder)
		_burn_flame_mats.append(sm)
		_burn_flame_nodes.append(mi)
		_burn_base_sizes.append(sz)
	# Smoke is no longer parented to the body: _emit_burn_soot() releases it into world space, so a running burning
	# zombie leaves its soot rising behind it.


## Seconds a fire-killed corpse keeps smouldering (shorter on the web build)
static func _smolder_len() -> float:
	return 2.4 if OS.has_feature("web") else 5.0


func _end_corpse_smolder() -> void:
	_set_burn_fx_visible(false)
	if VFXManager.instance:
		VFXManager.instance.clear_burning(get_instance_id())


func _set_burn_fx_visible(vis: bool) -> void:
	for h in _burn_attachments:
		if is_instance_valid(h):
			h.visible = vis
	if _burn_fx_root and is_instance_valid(_burn_fx_root):
		_burn_fx_root.visible = vis
	_attach_burn_shell(vis)


## Puts the body-hugging fire shell on (or takes it off) every body surface. It is a next_pass of the per-body
## duplicated materials, so only a burning body pays for it, and the count of shelled bodies is bounded.
func _attach_burn_shell(on: bool) -> void:
	if on == _burn_shell_on:
		return
	if on:
		if DisplayServer.get_name() == "headless" or _burn_shell_live >= (5 if _burn_lite() else 10):
			return
		if _burn_shell_shader == null:
			if not ResourceLoader.exists("res://shaders/zombie_fire_shell.gdshader"):
				return
			_burn_shell_shader = load("res://shaders/zombie_fire_shell.gdshader") as Shader
			if ResourceLoader.exists("res://assets/textures/fire_noise_256.png"):
				_burn_shell_shader.set_default_texture_parameter(&"noise_tex", load("res://assets/textures/fire_noise_256.png") as Texture2D)
		if _burn_shell_mat == null:
			_burn_shell_mat = ShaderMaterial.new()
			_burn_shell_mat.shader = _burn_shell_shader
			_burn_shell_mat.set_shader_parameter("seed", randf_range(0.0, 40.0))
			_burn_shell_mat.set_shader_parameter("burn", 0.0)
			_burn_shell_mat.render_priority = 2
		_apply_burn_char(_burn_char) # makes sure every body surface has its own duplicate to carry the pass
		for m in _burn_all_dups:
			if m:
				m.next_pass = _burn_shell_mat
		_burn_shell_live += 1
		_burn_shell_on = true
	else:
		for m in _burn_all_dups:
			if m and m.next_pass == _burn_shell_mat:
				m.next_pass = null
		_burn_shell_live = maxi(0, _burn_shell_live - 1)
		_burn_shell_on = false


func _update_burn_fx_visuals(delta: float, strength: float) -> void:
	var s := clampf(strength, 0.0, 1.45)
	var t_now := Time.get_ticks_msec() * 0.001
	for fi in range(_burn_flame_mats.size()):
		var sm := _burn_flame_mats[fi]
		if sm:
			sm.set_shader_parameter("intensity", lerpf(0.55, 1.52, clampf(s, 0.0, 1.25)))
			sm.set_shader_parameter("fade_alpha", clampf(s * 1.15, 0.0, 1.0))
			sm.set_shader_parameter("smoke_mix", lerpf(0.85, 0.48, clampf(s, 0.0, 1.0)))
	for fi in range(_burn_flame_nodes.size()):
		var fn := _burn_flame_nodes[fi]
		if is_instance_valid(fn):
			# Each tongue breathes on its own slow phase, so the body never burns as one synchronised block
			var br := 1.0 + 0.13 * sin(t_now * (2.1 + 0.37 * float(fi % 5)) + float(fi) * 1.9)
			var sc := lerpf(0.45, 1.18, clampf(s, 0.0, 1.25)) * br
			fn.scale = Vector3(lerpf(0.70, 1.08, clampf(s, 0.0, 1.2)), sc, 1.0)
	_burn_live = lerpf(_burn_live, clampf(s, 0.0, 1.0), 1.0 - exp(-maxf(delta, 0.016) * 6.0))
	if _burn_shell_mat:
		var flick := 0.92 + 0.08 * sin(t_now * 9.0 + float(get_instance_id() % 31))
		_burn_shell_mat.set_shader_parameter("burn", clampf(s * 0.92, 0.0, 1.0) * flick)
		_burn_shell_mat.set_shader_parameter("intensity", lerpf(0.75, 1.15, clampf(s, 0.0, 1.0)))
	for cm in _burn_char_mats:
		if cm:
			cm.set_shader_parameter("burn_live", _burn_live)
	_update_burn_light_and_audio(delta, s, t_now)
	_emit_burn_soot(delta, s)


## Desktop: the body's own flickering firelight (burning zombies light themselves and the floor around them with the
## flashlight off). Every renderer: a bounded spatial burn crackle.
func _update_burn_light_and_audio(_delta: float, s: float, t_now: float) -> void:
	if _burn_lite() and VFXManager.instance and (burn_timer > 0.0 or _corpse_smolder_timer > 0.0) and shock_timer <= 0.0 and s > 0.03:
		# WebGL2 / Compatibility: the pooled burn spots (VFXManager) light the nearest burning bodies and their floor
		var bc := global_position + Vector3(0.0, 0.95, 0.0)
		if _pb_hips and is_instance_valid(_pb_hips) and (dead or _ragdoll_active):
			bc = _pb_hips.global_position + Vector3(0.0, 0.25, 0.0)
		VFXManager.instance.report_burning(get_instance_id(), bc, s)
	if _status_light and is_instance_valid(_status_light) and (burn_timer > 0.0 or _corpse_smolder_timer > 0.0) and shock_timer <= 0.0:
		var flick := 0.80 + 0.14 * sin(t_now * 27.0 + float(get_instance_id() % 97)) + 0.08 * sin(t_now * 43.0 + 1.3)
		_status_light.visible = s > 0.03
		_status_light.light_color = Color(1.0, 0.44, 0.09)
		_status_light.light_energy = 2.5 * clampf(s, 0.0, 1.1) * flick
		if _status_light.omni_range < 3.5:
			_status_light.omni_range = 3.6
			_status_light.omni_attenuation = 1.25
			_status_light.position = Vector3(0.0, 0.95, 0.0)
	if s > 0.25 and burn_timer > 0.0 and not dead:
		if not is_instance_valid(_burn_crackle) and _burn_crackle_voices < (2 if OS.has_feature("web") else 3):
			if _burn_crackle_stream == null and ResourceLoader.exists("res://assets/audio/fire_crackle.wav"):
				var wav := load("res://assets/audio/fire_crackle.wav") as AudioStreamWAV
				if wav:
					var dup := wav.duplicate() as AudioStreamWAV
					dup.loop_mode = AudioStreamWAV.LOOP_FORWARD
					dup.loop_begin = 0
					dup.loop_end = maxi(1, int(wav.get_length() * float(wav.mix_rate)) - 1)
					_burn_crackle_stream = dup
			if _burn_crackle_stream:
				_burn_crackle = AudioStreamPlayer3D.new()
				_burn_crackle.stream = _burn_crackle_stream
				_burn_crackle.unit_size = 2.4
				_burn_crackle.max_distance = 16.0
				_burn_crackle.volume_db = -24.0
				_burn_crackle.pitch_scale = randf_range(1.10, 1.32)
				_burn_crackle.position = Vector3(0.0, 1.1, 0.0)
				add_child(_burn_crackle)
				_burn_crackle.tree_exiting.connect(_on_burn_crackle_gone, CONNECT_ONE_SHOT)
				_burn_crackle_voices += 1
				_burn_crackle.play(randf_range(0.0, 2.0))
		if is_instance_valid(_burn_crackle):
			_burn_crackle.volume_db = lerpf(-26.0, -7.0, clampf(s, 0.0, 1.0))
	elif is_instance_valid(_burn_crackle):
		_burn_crackle.queue_free()
		_burn_crackle = null


func _on_burn_crackle_gone() -> void:
	_burn_crackle_voices = maxi(0, _burn_crackle_voices - 1)


## Releases the body's smoke into WORLD space (the player's pooled soot billows), so it stays where it was shed and
## rises there: a running burning zombie trails soot behind it instead of wearing a smoke hat.
func _emit_burn_soot(delta: float, s: float) -> void:
	if s < 0.15 or death_settled:
		return
	_burn_soot_t -= delta
	if _burn_soot_t > 0.0:
		return
	var lite := _burn_lite()
	_burn_soot_t = (randf_range(0.34, 0.50) if lite else randf_range(0.12, 0.19)) / clampf(s, 0.35, 1.0)
	var now := Time.get_ticks_msec()
	if now - _burn_soot_last_ms < (130 if lite else 40):
		return
	var pl: Node = target
	if pl == null or not is_instance_valid(pl) or not pl.has_method("spawn_world_soot"):
		var gm := _get_game_manager()
		pl = gm.get("player") if gm else null
	if pl == null or not is_instance_valid(pl) or not pl.has_method("spawn_world_soot"):
		return
	_burn_soot_last_ms = now
	var at := global_position + Vector3(randf_range(-0.16, 0.16), randf_range(0.95, 1.65), randf_range(-0.16, 0.16))
	if skeleton and spine2_bone >= 0 and randf() < 0.7:
		at = (skeleton.global_transform * skeleton.get_bone_global_pose(spine2_bone)).origin + Vector3(randf_range(-0.14, 0.14), randf_range(0.10, 0.45), randf_range(-0.14, 0.14))
	# A little of the body's own motion, then it hangs and rises on its own heat
	var v := velocity * 0.12 + Vector3(randf_range(-0.14, 0.14), randf_range(0.55, 0.95), randf_range(-0.14, 0.14))
	pl.call("spawn_world_soot", at, v, randf_range(1.9, 2.9), randf_range(0.55, 0.92) * lerpf(0.75, 1.0, clampf(s, 0.0, 1.0)), 0.85)


func _apply_burn_char(target_char: float) -> void:
	_burn_char = clampf(maxf(_burn_char, target_char), 0.0, 1.0)
	if not _burn_char_inited:
		_burn_char_inited = true
		_burn_char_mats.clear()
		_burn_body_mats.clear()
		_burn_body_orig.clear()
		_burn_all_dups.clear()
		for bmi in _body_meshes:
			if not is_instance_valid(bmi) or bmi.mesh == null:
				continue
			for s in range(bmi.mesh.get_surface_count()):
				var mat := bmi.get_active_material(s)
				if mat is ShaderMaterial:
					var dup := (mat as ShaderMaterial).duplicate() as ShaderMaterial
					bmi.set_surface_override_material(s, dup)
					_burn_char_mats.append(dup)
					_burn_all_dups.append(dup)
				elif mat is BaseMaterial3D:
					var bm := mat as BaseMaterial3D
					var rid := bm.resource_name.to_lower()
					if ("eye" in rid and not "brow" in rid) or bm.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA or bm.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS:
						continue # eyes / lashes / glass keep their own look
					# Trousers, shirts, boots and gear char with the skin (they used to stay pale grey on a black body)
					var bd := bm.duplicate() as BaseMaterial3D
					bmi.set_surface_override_material(s, bd)
					_burn_body_mats.append(bd)
					_burn_body_orig.append([bd.albedo_color, bd.roughness])
					_burn_all_dups.append(bd)
	for cm in _burn_char_mats:
		if cm:
			cm.set_shader_parameter("burn_char", _burn_char)
	# Cloth chars faster than skin and goes almost black (scorched fibre), via a warm brown sear on the way
	var ck := clampf(_burn_char * 1.15, 0.0, 1.0)
	for i in range(_burn_body_mats.size()):
		var bd := _burn_body_mats[i]
		if bd == null:
			continue
		var oc: Color = _burn_body_orig[i][0]
		var sear := oc.lerp(Color(0.16, 0.085, 0.05, oc.a), 0.75)
		# (Compatibility: no auto-exposure, so the char floor is lifted: dark scorched fabric with readable folds, not #000)
		var char_c := Color(0.085, 0.068, 0.058, oc.a) if _burn_lite() else Color(0.035, 0.028, 0.025, oc.a)
		bd.albedo_color = oc.lerp(sear, smoothstep(0.0, 0.35, ck)).lerp(char_c, smoothstep(0.25, 0.95, ck))
		bd.roughness = lerpf(float(_burn_body_orig[i][1]), 0.96, ck)
var _body_col: CollisionShape3D = null
var _death_pool_pending: bool = false
var _death_smear_t: float = 0.0


## A small blood smear where a falling / tumbling corpse touches down (the resting pool comes once it settles).
func _death_smear(at: Vector3, floor_y: float, n: Vector3) -> void:
	if VFXManager.instance == null:
		return
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	if hv.length_squared() < 0.0004 and _pb_hips and is_instance_valid(_pb_hips):
		var lv := _pb_hips.linear_velocity
		hv = Vector3(lv.x, 0.0, lv.z)
	var s := randf_range(0.22, 0.36)
	_tread_bound_splat(at, floor_y, n, hv, Vector3(s, 0.30, s * randf_range(1.2, 1.8)))


## Blood where a body slaps / crashes down. On a staircase a long smear projected over the step nose onto the riser
## and the next tread (a flat shield cut by the step edge, washed-out pink on the riser): there it is a compact ragged
## streak that stays on its own tread, its long axis across the step, its depth <= 0.21 m, pulled back from the nose
## and its projection box too shallow to reach the tread below. Off the stairs: `flat_size` along `dir`.
func _tread_bound_splat(at: Vector3, floor_y: float, n: Vector3, dir: Vector3, flat_size: Vector3) -> void:
	if VFXManager.instance == null:
		return
	var c := Vector3(at.x, floor_y, at.z)
	var hd := Vector3(dir.x, 0.0, dir.z)
	if not WorldBuilder.stair_tread_at(c).is_empty():
		# The grand staircase collides as a ramp: VFXManager seats the streak flush on the exact visible tread
		# (WorldBuilder.stair_tread_at), across the step, inside the tread's depth.
		VFXManager.instance.spawn_blood_decal(c, Vector3.UP, Vector3(randf_range(0.26, 0.40), 0.09, randf_range(0.13, 0.21)), hd)
		return
	var step_dir := hd.normalized() if hd.length_squared() > 0.0004 else Vector3.ZERO
	var on_stairs := false
	# probe along the travel direction and both horizontal axes (a body sliding ALONG a step never crosses its edge)
	var probes: Array[Vector3] = []
	if step_dir != Vector3.ZERO:
		probes.append(step_dir)
	probes.append(Vector3.RIGHT)
	probes.append(Vector3.BACK)
	var edge_axis := Vector3.ZERO
	for pd: Vector3 in probes:
		for sgn: float in [-1.0, 1.0]:
			var q := c + pd * (0.24 * sgn)
			var fl := _sample_walkable_floor(q, floor_y + 0.45)
			if fl["hit"] and absf(float(fl["y"]) - floor_y) > 0.07:
				if edge_axis == Vector3.ZERO:
					# the flight runs along this axis: the streak's long side goes across it
					edge_axis = pd
				on_stairs = true
				if float(fl["y"]) < floor_y - 0.07:
					# the nose is on this side: pull the streak back onto the tread
					c -= pd * (0.07 * sgn)
		if on_stairs:
			break
	if on_stairs:
		step_dir = edge_axis
	if on_stairs:
		# tangent hint = travel direction: the decal's x axis (= hint x normal) then runs across the step
		var w := randf_range(0.26, 0.40)
		var d := randf_range(0.13, 0.21)
		VFXManager.instance.spawn_blood_decal(c, n, Vector3(w, 0.09, d), step_dir.rotated(Vector3.UP, randf_range(-0.25, 0.25)))
		return
	VFXManager.instance.spawn_blood_decal(c, n, flat_size, hd if hd.length_squared() > 0.01 else Vector3.ZERO)
var _exploder_light: OmniLight3D = null
var _exploder_sac: Node3D = null
var _exploder_attach: BoneAttachment3D = null
var _exploder_detonated: bool = false
var _knockback_vel: Vector3 = Vector3.ZERO
var _kb_pre: Vector3 = Vector3.ZERO # knockback velocity at the start of this physics step (wall-slam test)
var _wall_slam_cd: float = 0.0
var parry_vulnerable: float = 0.0 # seconds left of the wide-open stagger after a perfect parry
var _kneecapped: Dictionary = {} # "LEG_L"/"LEG_R" -> true once a blunt blow has shattered that knee
static var _sfx_wall_slam: AudioStream = null

# Attack variety, reactions and per-variant identity
var kill_points: int = 100
var attack_kind: String = "swipe" # "swipe" or "grab"
var _special: String = "" # "slam", "charge", "leap", "spit", "scream_wind", "scream"
var _special_dur: float = 0.0
var _special_cd: float = 0.0
var _slam_cd: float = 0.0
var _combo_left: int = 0
var _react_local: Vector3 = Vector3.ZERO # last hit direction in the zombie's own space (drives directional staggers)
var _knock_t: float = 0.0
var _knock_lay: float = 0.0 # 0 upright .. 1 flat on the floor
var _knock_dur_down: float = 0.9
var _knock_face_down: bool = false
var _grab_bite_t: float = 0.0
var _grab_time: float = 0.0
var _enrage_timer: float = 0.0
var _helmet_hp: float = 0.0
var _helmet_max: float = 0.0
var _helmet_knocked: bool = false
var _shield_hp: float = 0.0 # Riot-Shield Trooper: ballistic shield soak
var _shield_max: float = 0.0
var _shield_broken: bool = false
var _shield_guard: float = 0.0 # 0..1 smoothed weight of the shield-raised guard pose
var _shield_open_t: float = 0.0 # seconds the shield stays lowered (leg stagger, shock)
var _leg_hits_l: int = 0 # separate shots that landed on each leg (a shotgun blast counts once)
var _leg_hits_r: int = 0
var _cripple_timer: float = 0.0 # temporary limp from a stray leg shot
var _wave_hp_k: float = 1.0 # HP multiplier applied by apply_wave_scaling (bosses read it too)
var wave_scale_applied: int = 0
var boss_archetype: String = "" # "warden" | "ravager" | "surgeon" | "incinerator"
## Multi-phase bosses: 1 until the HP threshold (or a ruptured weak point) flips them into their escalated phase 2
var boss_phase: int = 1
var _boss_wp_hp: float = 0.0 # destructible weak point (Surgeon serum tanks / Incinerator fuel pack)
var _boss_wp_max: float = 0.0
var boss_wp_broken: bool = false
var _boss_vuln_t: float = 0.0 # bonus-damage window after a weak-point rupture
var _boss_roar_pending: bool = false # phase 2 came while it reeled: it roars once the stagger ends
var _boss_alt_cd: float = 0.0 # second special (bio-mist / slag lob) on its own cooldown
var _boss_dash: bool = false # CHARGE state is the Surgeon's dash-slash, not a bruiser ram
var _boss_wp_mats: Array[BaseMaterial3D] = []
var _boss_fx_t: float = 0.0
var _jet_yaw0: float = 0.0
var _jet_tick: float = 0.0
var _jet_dmg_t: float = 0.0
var _rav_double: bool = false
var _slag_node: MeshInstance3D = null
var _slag_vel: Vector3 = Vector3.ZERO
var _slag_live: bool = false
var _slag_trail_t: float = 0.0
var high_value_target: bool = false
var _hvt_beacon: Node3D = null
var _hvt_mat: StandardMaterial3D = null
var _lod_level: int = 0 # 0 near, 1 far (>24 m), 2 very far: animation / nav / LOS / springs throttled
var _lod_tick: int = 0
# Per-entity uncanny cadence, seeded from the instance id so a horde never moves in robotic lockstep
var _gait_rate: float = 1.0 # walk-cycle playback multiplier
var _gait_asym: float = 0.0 # -1..1 favoured leg: uneven hip sway and a hitch on one side
var _neck_cant: float = 0.0 # resting head tilt (rad)
var _twitch_seed: float = 0.0
var _twitch_cd: float = 2.0 # seconds to the next involuntary neck / shoulder spasm
var _anim_accum: float = 0.0
var _anim_manual: bool = false
var _anim_mode_orig: int = -1
var _smash_cd: float = 0.0
var _hound_nodes: Dictionary = {} # Hellhound articulated nodes: "Body", "Head", "Jaw", "LegFL", "LegFL_Lower", ... -> Node3D
var _hound_rest: Dictionary = {} # node name -> rest Transform3D
var _hound_gait: float = 0.0
var _hound_t: float = 0.0
var _hound_body: RigidBody3D = null
var _hound_bark_cd: float = 0.0
var _ravager_leap_slam: bool = false
var _armor_broken: bool = false
var _kit_attachments: Array[BoneAttachment3D] = []
var _kit_skinned: Array[MeshInstance3D] = []
# --- Telegraph / heavy-variant state (spit charge, Butcher knee drop, Siege back tank) ---
var _tele_audio: AudioStreamPlayer3D = null # loud wide-range player for attack telegraphs (heard from behind / flanks)
var _tele_charge: float = 0.0 # 0..1 visual charge of the current telegraph (drives glow, sac swell, light)
var _tele_mist_t: float = 0.0
var _glow_mats: Array[BaseMaterial3D] = [] # per-instance emissive materials pulsed by the telegraph (spitter sacs, siege tank)
var _goitre_base_xf: Dictionary = {} # kit part name -> [rest Transform3D, local AABB centre]
var _tele_light: OmniLight3D = null # desktop only
var _tele_drips: CPUParticles3D = null
var _kneel_stun_timer: float = 0.0 # Butcher: buckled onto one knee, head low and exposed
var _kneel_amt: float = 0.0
var _kneel_leg_accum: float = 0.0
var _back_tank_hp: float = 0.0 # Siege Brute weak spot
var _vent_timer: float = 0.0 # Siege Brute: tank ruptured, venting before the internal blast
var _tank_blown: bool = false
var _vent_puff_t: float = 0.0
var _armor_flinch: float = 0.0
var _kit_parts: Dictionary = {} # "<BoneKey>__<Part>" -> MeshInstance3D
var _strafe_sign: float = 1.0
var _strafe_flip: float = 2.0
var _los_timer: float = 0.0
var _los_ok: bool = false
var _nav_path: PackedVector3Array = PackedVector3Array()
var _nav_idx: int = 0
var _nav_timer: float = 0.0
var _nav_retry_ms: int = 0 # a failed path query is not repeated before this time (ms)
var _nav_goal: Vector3 = Vector3.ZERO
static var nav_map: RID = RID()
static var nav_enabled: bool = false

# Melee telegraph state
var attack_side: int = 1 # -1 left arm, +1 right arm
var strike_hit_done: bool = false
var strike_dir: Vector3 = Vector3.FORWARD
var has_attack_token: bool = false
var _windup_dur: float = 0.48
var _strike_dur: float = 0.15
var _recover_dur: float = 0.58
var _trigger_range: float = 1.90
var _lunge_speed: float = 4.2
var _chest_armor_mult: float = 1.0
var _impulse_scale: float = 1.0
var _model_scale_val: float = 1.0
var _is_tactical: bool = false

# Staggered navigation & stuck-recovery state
var _nav_ray_tick: int = 0
var _cached_steer_dir: Vector3 = Vector3.FORWARD
var _sidestep_time := 0.0
var _sidestep_direction := Vector3.ZERO
var _stuck_timer: float = 0.0
var _stuck_anchor: Vector3 = Vector3.ZERO
var _barricade_cd: float = 0.0
var _runner_telegraphed: bool = false
# Runner voice and sprint bursts (see the "Runner: feral voice and sprint bursts" section)
var _runner_pitch: float = 1.0 # this body's own voice pitch, so no two runners shriek alike
var _runner_shriek_cd: float = 0.0
var _runner_wake_shriek_t: float = -1.0 # >= 0: seconds until the shriek that follows getting up
var _runner_wake_tries: int = 0
var _runner_lost_t: float = 0.0 # seconds without sight of the prey (re-arms the first-sight shriek)
var _runner_burst_t: float = 0.0 # seconds left of the current sprint burst
var _runner_burst_cd: float = 1.2
var _runner_burst_k: float = 0.0 # 0..1 smoothed burst weight (speed, lean, hunch)
var _runner_breath: AudioStreamPlayer3D = null
var _runner_pant_cd: float = 0.0
var _runner_pant_live: bool = false # this body holds one of the shared breath voices
# Prowl (campaign stalkers): the body walks to a point instead of hunting its target
var _prowl_on: bool = false
var _prowl_point: Vector3 = Vector3.ZERO
var _prowl_speed_k: float = 0.55
var _prowl_hold: bool = false
var _prowl_arrived: bool = false
var _prowl_health: float = 0.0

# Ragdoll & corpse settlement state
var death_floor_y: float = 0.0
var death_floor_normal: Vector3 = Vector3.UP
var death_landed: bool = false
var death_settled: bool = false
var dead_age: float = 0.0
var _ragdoll_active: bool = false
var _rag_floor_gap := INF
var _rag_drive_gap := INF # height above the slope of whichever part (pelvis, else chest) put the body on it
var _last_step_thud_y := INF
var _ragdoll_age: float = 0.0
var _ragdoll_settle_timer: float = 0.0
var _ragdoll_sim: PhysicalBoneSimulator3D = null
var _pb_entries: Array[Dictionary] = []
var _pb_hips: PhysicalBone3D = null
var _pb_spine2: PhysicalBone3D = null
var _pb_head: PhysicalBone3D = null
var _pb_l_arm: PhysicalBone3D = null
var _pb_r_arm: PhysicalBone3D = null
var _pb_l_leg: PhysicalBone3D = null
var _pb_r_leg: PhysicalBone3D = null
var _pending_impulse_frames: int = 0
var _pending_impulses: Dictionary = {}
var _pending_torques: Dictionary = {} # angular impulses staged with _pending_impulses (a flat club arc spins the body)
# Death-cause hint for the ragdoll hurl: "" (plain shot), "heavy_melee", "dropkick" or "blast".
# Set just before the lethal apply_shot() by apply_melee() / prime_blast_death(), cleared afterwards.
var _death_hurl_kind: String = ""
var _death_hurl: Vector3 = Vector3.ZERO
var _death_hurl_msec: int = -100000
var _ragdoll_vel_cap: float = 7.2
var _ragdoll_settle_damped: bool = false
# Muscle-tone loss right after death (see _tick_ragdoll_slump): seconds left, extra pull in g, knee-buckle push
var _slump_t: float = 0.0
var _slump_g: float = 0.0
var _slump_knee: float = 0.0
var _slump_dir := Vector3.ZERO # which way the knees fold, when not the way it faced (a stair tumble: back toward the blow)
const RAGDOLL_GRAVITY_SCALE := 2.0

# --- Hit reactions, gait damage and momentum (the pose half lives in ZombieSkeletonModifier) ---
var _hit_hitch: float = 0.0 # 0..1 stride broken by recent impacts: slows the advance and stutters the walk
var _fire_heat: float = 0.0 # 0..1 how sustained the incoming fire is (wound up by rounds landing close together)
var _attack_landed: bool = false # the lunge in progress connected (a Runner that misses skids)
var _skid_t: float = 0.0 # seconds left of a missed-lunge skid
var _skid_dur: float = 0.5
var _skid_side: int = 1 # +1: the right hand goes down
var _skid_vel: Vector3 = Vector3.ZERO
var _leap_dur: float = 0.95
var _crawl_eager: float = 0.0 # 0..1 crawler hauling itself frantically at prey in reach
var _crawl_scramble_t: float = 0.0 # seconds left of the frantic first scramble after the legs go
var _lunge_t: float = 0.0 # seconds left of the burst a sleeper comes up off the floor with
var _death_vel: Vector3 = Vector3.ZERO # what the body was doing when it died, carried into the ragdoll
var _wall_pin_t: float = 0.0 # seconds left of a body killed against a wall being held to it
var _wall_pin_n: Vector3 = Vector3.BACK # that wall's normal (horizontal)
var _reel_gut: float = 0.0 # 0..1 how much the stagger in progress is a gut double-over (set by the blow that broke its poise)
var _step_audio: AudioStreamPlayer3D = null
static var _sfx_heavy_steps: Array[AudioStream] = []
static var _heavy_steps_loaded: bool = false
const HIT_SLOW := 0.32 # share of its pace a body loses while its stride is fully broken by gunfire
const HIT_STUMBLE_CAP := 2.3 # m/s: bullet back-step momentum stays under the 2.6 m/s wall-slam threshold
const LUNGE_BURST := 0.55 # seconds
const SKID_MAX_SPEED := 5.0

# Warden Juggernaut boss (see make_boss_warden)
var is_boss: bool = false
var _boss_beacon: OmniLight3D = null
var _boss_strobe_mat: StandardMaterial3D = null
var _boss_pulse_t: float = 0.0

var rig_root: Node3D
var model_inst: Node3D
var anim_player: AnimationPlayer
var skeleton: Skeleton3D
var sk_mod: SkeletonModifier3D
var _ragdoll_unstuck_done: bool = false
var _merged_mesh_inst: MeshInstance3D = null

var root_joint_bone := -1
var hips_bone := -1
var spine_bone := -1
var spine1_bone := -1
var spine2_bone := -1
var neck_bone := -1
var head_bone := -1
var l_shoulder_bone := -1
var l_arm_bone := -1
var l_forearm_bone := -1
var l_hand_bone := -1
var r_shoulder_bone := -1
var r_arm_bone := -1
var r_forearm_bone := -1
var r_hand_bone := -1
var l_upleg_bone := -1
var l_leg_bone := -1
var l_foot_bone := -1
var r_upleg_bone := -1
var r_leg_bone := -1
var r_foot_bone := -1

var growl_player: AudioStreamPlayer3D
var impact_audio: AudioStreamPlayer3D
var _pellet_impulse_accum: float = 0.0

signal died(zombie: ZombieAI, was_headshot: bool)
## A dormant sleeper was roused (once per sleep): "flashlight", "proximity", a noise kind ("gunshot", "explosion", ...),
## "scripted", or what touched the body ("damage", "melee", "burn", "shock", "knockdown", "crawler", ...)
signal dormant_woke(zombie: Node, cause: String)
## What killed the body, set just before `died`: "gunshot", "melee", "explosion", "burn", "shock", "bleed",
## "damage" or "detonation"
var death_cause: String = ""

const MAX_CORPSES := 10
const MAX_ACTIVE_RAGDOLLS := 10
const MAX_COMPAT_RAGDOLLS := 6
# Pale cloth (ex 0.58/0.56/0.52, 0.52/0.50/0.46, 0.62/0.66/0.58) scaled ~0.68x (coat ~0.85x) toward
# grimy grey-khaki; the low wet term keeps the gear shader's cloth roughness >= 0.81 / specular <= 0.12.
const PALE_CLOTH_TINT_PATIENT := Color(0.40, 0.38, 0.335)
const PALE_CLOTH_TINT_RUNNER := Color(0.36, 0.34, 0.30)
const PALE_CLOTH_TINT_COAT := Color(0.53, 0.545, 0.47)
const PALE_CLOTH_WET := 0.30
const GEAR_SHADER_PATH := "res://shaders/zombie_tactical_gear.gdshader"
const RAGS_ALBEDO_PATH := "res://assets/textures/zombie_cloth_albedo.jpg"
const SODDEN_COAT_ALBEDO_PATH := "res://assets/textures/torn_field_canvas.jpg"
const BAKED_PATHS := {
	Variant.TACTICAL_SOLDIER: "res://assets/baked/zombie_tactical.scn",
	Variant.ASYLUM_PATIENT: "res://assets/baked/zombie_patient.scn",
	Variant.RUNNER: "res://assets/baked/zombie_runner.scn",
	Variant.BRUISER: "res://assets/baked/zombie_tactical.scn",
	Variant.EXPLODER: "res://assets/baked/zombie_patient.scn",
	Variant.SPITTER: "res://assets/baked/zombie_patient.scn",
	Variant.SCREAMER: "res://assets/baked/zombie_patient.scn",
	Variant.BUTCHER: "res://assets/baked/zombie_tactical.scn",
	Variant.SIEGE_BRUTE: "res://assets/baked/zombie_tactical.scn",
	Variant.SHIELD_TROOPER: "res://assets/baked/zombie_tactical.scn",
}
const HOUND_MODEL_PATH := "res://assets/models/zombie_hellhound.glb"
const RAVAGER_KIT_PATH := "res://assets/models/zombie_kit_ravager.glb"
const HOUND_NODE_NAMES := ["Body", "Head", "Jaw", "Eyes", "Tail", "LegFL", "LegFR", "LegBL", "LegBR", "LegFL_Lower", "LegFR_Lower", "LegBL_Lower", "LegBR_Lower"]
## Guard pose: the shield is authored on the back of the rest-pose forearm (tools/build_new_enemies.py); yawing the forearm
## by PI + SHIELD_GUARD_YAW about the character's up axis carries it across the chest with the face pointing forward.
const SHIELD_GUARD_YAW := 0.3460
const SHIELD_FRONT_COS := 0.42 # ~65 deg frontal block cone
const SMASH_RADIUS := 1.85

var _shadow_meshes: Array[GeometryInstance3D] = []
var _body_meshes: Array[MeshInstance3D] = []
var _shadow_tick: int = 0

static var _baked_scene_cache: Dictionary = {}

static var _scene_cache: Dictionary = {}
static var _norm_cache: Dictionary = {} # Variant -> {meshes, skins, bone_rests, anims}
static var _growl_streams: Array[AudioStream] = []
static var _snarl_streams: Array[AudioStream] = []
static var _pain_streams: Array[AudioStream] = []
static var _death_stream: AudioStream = null
static var _body_fall_stream: AudioStream = null
static var _audio_loaded: bool = false
static var _all_zombies: Array[ZombieAI] = []
static var _corpses: Array[ZombieAI] = []
static var _active_ragdolls: Array[ZombieAI] = []
const STUMP_GLB := "res://assets/models/wound_neck_stump.glb"
static var _stump_scene: PackedScene = null


class ZombieSkeletonModifier extends SkeletonModifier3D:
	var zombie: ZombieAI
	var _bones_ready: bool = false
	var _pelvis_spring_y: float = 0.0
	var _pelvis_vel_y: float = 0.0
	var _spring_rot: Dictionary = {} # bone_idx -> Vector3
	var _spring_vel: Dictionary = {} # bone_idx -> Vector3
	var _look := Vector2.ZERO # smoothed head-tracking yaw / pitch toward the player (character space)
	var _last_state: int = -1
	var _u_head := Vector3.ZERO
	var _u_neck := Vector3.ZERO
	# Runner: the held head-cock (current roll, the roll it is snapping to, seconds until the next change)
	var _cock := 0.0
	var _cock_to := 0.0
	var _cock_t := 1.5
	var _beam_lit := false # the player's torch beam is on its head (this tick)

	# ---- Locational hit reactions (see hit_react). Three things stack on every impact:
	#  * the slow bone springs above carry the gross reel of the struck part,
	#  * a second, stiff spring bank (~8 Hz) carries the flesh shudder of each round, so automatic fire shakes the body
	#    in time with the gun instead of pinning it against the slow springs' limit,
	#  * an authored whole-body flinch per zone (head whiplash, shoulder spin, gut crunch, chest slam, knee buckle) on a
	#    fast-attack / slow-release envelope, aimed by the direction the round was travelling.
	const F_HEAD := 0
	const F_ARM_L := 1
	const F_ARM_R := 2
	const F_GUT := 3
	const F_CHEST := 4
	const F_LEG_L := 5
	const F_LEG_R := 6
	const F_COUNT := 7
	const F_DECAY: Array[float] = [5.2, 4.0, 4.0, 2.5, 4.6, 2.9, 2.9] # per second: how fast each flinch lets go
	const JIT_STIFF := 2600.0
	const JIT_DAMP := 22.0
	const JIT_LIMIT := 0.32
	var _fl_e := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]) # envelope now
	var _fl_t := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]) # envelope target (decays)
	var _fl_lag := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]) # a beat behind: counterbalance and follow-through
	var _fl_dir: Array[Vector3] = [Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK]
	var _fl_live: bool = false
	var _jit_rot: Dictionary = {} # bone_idx -> Vector3
	var _jit_vel: Dictionary = {} # bone_idx -> Vector3
	var _jolt_pos := Vector3.ZERO # whole-body jolt of the pelvis (character space, metres)
	var _jolt_vel := Vector3.ZERO
	var _hit_alt := 1.0 # flips on every impact so successive rounds rock the body opposite ways
	var _burn_jolt_t := 0.0

	# ---- Locomotion layer (near bodies only): which foot carries the weight, read off the animated pose
	var _stance := 0.0 # -1 right foot planted .. +1 left foot planted
	var _stance_side := 0 # last foot counted as down
	var _stance_ev := 0.0 # the same read normalised by the clip's own swing between the feet: what counts footfalls
	# envelope of the clip's foot-height difference over the last few strides (some clips carry one foot higher all round)
	var _dy_init := false
	var _dy_mean := 0.0
	var _dy_lo := 0.0
	var _dy_hi := 0.0
	# ---- Runner low sprint (see _tick_sprint): the legs on their own cadence, each foot planted where it lands
	const SPRINT_DUTY := 0.30 # fraction of the cycle a foot is on the floor; the rest is swing, with flight between
	var _run_k := 0.0 # weight of the sprint legs over the clip's
	var _run_ph := 0.0 # sprint cycle 0..1: the left foot strikes at 0, the right at 0.5
	var _run_st := 0.0 # the sprint's own stance signal (+1 left foot mid-stance .. -1 right)
	var _run_plant: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO] # world ankle point of each foot while it is down
	var _run_lift: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO] # where each swing left the floor
	var _run_down: Array[bool] = [false, false]
	var _run_tgt: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO] # this tick's ankle targets
	var _run_pitch: Array[float] = [0.0, 0.0] # toes-down pitch of each foot this tick (rad)
	var _run_ok := false # plants initialised for this run
	var _run_toe: Array[int] = [-2, -2] # first child of each foot (-2: not looked up yet)
	var _run_foot_a := 0.45 # rest slope of the ankle -> toe segment below level (rad)
	var _run_foot_l := 0.12 # its length (world metres)
	var _run_seen_f := 0 # last frame the sprint ran (a body the modifier skipped for a while picks its feet up afresh)
	# ---- Walkers and heavies (see _tick_walk): the same planted-foot legs (_run_k / _run_ph / _run_plant / _run_tgt /
	# _run_down / _run_st) on a walking cadence
	var _walk_on := false # the planted-foot legs are the walk's (never set on a Runner)
	var _walk_duty: Array[float] = [0.5, 0.5] # share of the cycle each foot is on the floor
	var _walk_off: Array[float] = [0.0, 0.5] # where in the cycle each foot strikes (the left at 0)
	var _walk_load: Array[float] = [0.0, 0.0] # weight each foot carries this tick (0..1, peaks through its stance)
	var _walk_hj := -1.0 # hip-joint height over the floor, held at the top of the clip's own bob (world metres)
	var _walk_stride := 1.0 # the walk's stride (one left + one right step, world metres), eased
	var _walk_dt := 0.5 # its base duty factor, eased
	var _walk_gp: Array[Vector3] = [Vector3.INF, Vector3.INF] # where each swing's landing floor was last sampled
	var _walk_gy: Array[float] = [0.0, 0.0] # that floor's height
	var _leg_pole: Array[float] = [0.12, 0.12] # how far each knee splays out over its foot (the reach pole's sideways share)
	var _foot_yaw: Array[float] = [0.0, 0.0] # toe-out of each foot (rad, turned outward)
	var _walk_cad := 0.0 # steps per second the walk is taking (read by the gait probes)
	var _walk_g := 0.0 # the walk's own pelvis sink last tick (leg lengths, at full gait weight)
	var _walk_sink := 0.0 # the stance depth the body has settled into off the walk (leg lengths; see _ease_walk_sink)
	var _walk_engaged := false # the walk wants the legs this tick
	var _reach := 0.0 # 0..1 arms coming up for the prey
	var _weave_ph := 0.0
	var _heave_ph := 0.0
	var _last_special := ""
	var _recoil_from := "" # the special whose follow-through is still ringing through the body
	var _recoil_t := 0.0
	var _reel := 0.0 # 0..1 eased weight of the poise-break reel
	var _crawl_lift := 1.0 # 0 while a sleeper that has just dropped into the crawl must stay flat

	# Extra additive rotations of the layers above (character space; cleared at the start of every pass)
	var x_sp0 := Vector3.ZERO
	var x_sp1 := Vector3.ZERO
	var x_sp2 := Vector3.ZERO
	var x_neck := Vector3.ZERO
	var x_head := Vector3.ZERO
	var x_sh_l := Vector3.ZERO
	var x_sh_r := Vector3.ZERO
	var x_arm_l := Vector3.ZERO
	var x_arm_r := Vector3.ZERO
	var x_fore_l := Vector3.ZERO
	var x_fore_r := Vector3.ZERO
	var x_ul := Vector3.ZERO
	var x_ur := Vector3.ZERO
	var x_ll := Vector3.ZERO
	var x_lr := Vector3.ZERO
	var x_pelvis := Vector3.ZERO # pelvis tilt; the thighs counter-rotate so the feet stay under the body
	var x_drop: float = 0.0 # pelvis drop, fraction of leg length
	var x_shift := Vector3.ZERO # pelvis translation (character space, metres)
	var x_hang_l: float = 0.0 # weight of "upper arm hanging at the side" under the additive arm layer
	var x_hang_r: float = 0.0
	var x_gut_clutch: float = 0.0 # weight of both hands clamped over a belly wound (see _apply_gut_clutch)
	var _reel_ph: float = 0.0 # game-time phase of the arms wheeling for balance through a reel
	var _stag_age: float = 0.0 # seconds into the stagger in progress
	var _stag_len: float = 0.0 # how long that stagger was set to last when it began (> 0.9 s: it turns dazed)

	# Electrocution pose layer (character-space rotations added on top of every other layer)
	var sh_spine := Vector3.ZERO
	var sh_neck := Vector3.ZERO
	var sh_head := Vector3.ZERO
	var sh_sh_l := Vector3.ZERO
	var sh_sh_r := Vector3.ZERO
	var sh_arm_l := Vector3.ZERO
	var sh_arm_r := Vector3.ZERO
	var sh_fore_l := Vector3.ZERO
	var sh_fore_r := Vector3.ZERO
	var sh_ul := Vector3.ZERO
	var sh_ur := Vector3.ZERO
	var sh_ll := Vector3.ZERO
	var sh_lr := Vector3.ZERO
	var sh_drop: float = 0.0 # pelvis drop, fraction of leg length

	func setup(owner_z: ZombieAI) -> void:
		zombie = owner_z
		_bones_ready = true

	static func _tr(t: float, hz: float, ph: float) -> float:
		# Two incommensurate sines: an irregular, never-looping electrical tremor in -1..1
		return sin((t * hz + ph) * TAU) * 0.62 + sin((t * hz * 1.618 + ph * 2.3) * TAU) * 0.38

	static func _jolt(t: float, hz: float, ph: float) -> float:
		# Soft square wave: muscle groups slamming between their locked extremes
		return clampf(sin((t * hz + ph) * TAU) * 3.0, -1.0, 1.0)

	static func _mir(v: Vector3) -> Vector3:
		# Mirror a right-side limb rotation onto the left side
		return Vector3(v.x, -v.y, -v.z)

	func _clear_shock_layer() -> void:
		sh_spine = Vector3.ZERO
		sh_neck = Vector3.ZERO
		sh_head = Vector3.ZERO
		sh_sh_l = Vector3.ZERO
		sh_sh_r = Vector3.ZERO
		sh_arm_l = Vector3.ZERO
		sh_arm_r = Vector3.ZERO
		sh_fore_l = Vector3.ZERO
		sh_fore_r = Vector3.ZERO
		sh_ul = Vector3.ZERO
		sh_ur = Vector3.ZERO
		sh_ll = Vector3.ZERO
		sh_lr = Vector3.ZERO
		sh_drop = 0.0

	## Authored per-variant electrocution poses. `b` holds the locked silhouette, `amp` drives the tremor
	## (violent on the bolt strike, a steady buzz afterwards). Driven by zombie._shock_clock so a frozen
	## clock (set_shock_preview) yields a crisp, repeatable mid-convulsion frame for contact sheets.
	func _compose_shock(z: ZombieAI) -> void:
		_clear_shock_layer()
		var b := z._shock_blend
		if b <= 0.002:
			return
		var t := z._shock_clock
		var pk := z._shock_peak
		var amp := b * (0.55 + 0.45 * pk)
		var jolt := pk * pk * b
		if z.is_crawler:
			# Belly-flat floor seizure: neck and upper back arch off the ground, arms locked splayed and twitching
			var f := 24.0
			sh_spine = Vector3(-0.42 * b - 0.18 * jolt + _tr(t, f, 0.1) * 0.07 * amp, _tr(t, 9.0, 0.4) * 0.10 * amp, 0.0)
			sh_head = Vector3(-0.55 * b + _tr(t, f, 0.7) * 0.12 * amp, _jolt(t, 7.5, 0.2) * 0.22 * amp, 0.0)
			sh_arm_r = Vector3(0.35 * b + _tr(t, f, 0.3) * 0.16 * amp, -0.95 * b, 0.55 * b + _tr(t, 19.0, 0.9) * 0.14 * amp)
			sh_arm_l = Vector3(0.35 * b + _tr(t, f, 0.6) * 0.16 * amp, 0.95 * b, -0.55 * b - _tr(t, 19.0, 0.2) * 0.14 * amp)
			sh_fore_r = Vector3(-0.20 * b + _tr(t, 27.0, 0.5) * 0.14 * amp, 0.0, 0.0)
			sh_fore_l = Vector3(-0.20 * b + _tr(t, 27.0, 0.8) * 0.14 * amp, 0.0, 0.0)
			sh_ll = Vector3(_tr(t, 21.0, 0.3) * 0.12 * amp, 0.0, 0.0)
			sh_lr = Vector3(_tr(t, 21.0, 0.75) * 0.12 * amp, 0.0, 0.0)
			return
		if z.is_boss:
			# Warden: resists the knee drop, rears back with a roaring open-arm voltage flinch
			var fb := 14.0
			sh_spine = Vector3(-0.40 * b - 0.20 * jolt + _tr(t, fb, 0.0) * 0.05 * amp, _tr(t, 5.0, 0.3) * 0.06 * amp, 0.0)
			sh_head = Vector3(-0.48 * b + _tr(t, fb * 1.4, 0.5) * 0.07 * amp, _jolt(t, 6.0, 0.1) * 0.10 * amp, 0.0)
			sh_sh_r = Vector3(0.0, 0.0, 0.18 * b)
			sh_sh_l = Vector3(0.0, 0.0, -0.18 * b)
			sh_arm_r = Vector3(0.20 * b + _tr(t, fb, 0.2) * 0.08 * amp, -0.95 * b, 0.60 * b + _tr(t, fb, 0.6) * 0.10 * amp)
			sh_arm_l = Vector3(0.20 * b + _tr(t, fb, 0.7) * 0.08 * amp, 0.95 * b, -0.60 * b - _tr(t, fb, 0.1) * 0.10 * amp)
			sh_fore_r = Vector3(-0.55 * b + _tr(t, fb * 1.3, 0.4) * 0.10 * amp, 0.0, 0.0)
			sh_fore_l = Vector3(-0.55 * b + _tr(t, fb * 1.3, 0.9) * 0.10 * amp, 0.0, 0.0)
			sh_ll = Vector3(0.10 * b + _tr(t, fb, 0.35) * 0.05 * amp, 0.0, 0.0)
			sh_lr = Vector3(0.10 * b + _tr(t, fb, 0.85) * 0.05 * amp, 0.0, 0.0)
			return
		match z.variant:
			Variant.TACTICAL_SOLDIER:
				# Rigid tetanic arch: spine snapped back, shoulders hiked and locked, elbows clamped to the ribs,
				# head thrown back with a crisp 22 Hz jaw/neck tremor, stiff trembling knees
				var f := 22.0
				sh_spine = Vector3(-0.28 * b - 0.12 * jolt + _tr(t, f, 0.0) * 0.035 * amp, 0.0, 0.0)
				sh_neck = Vector3(-0.10 * b + _tr(t, f, 0.3) * 0.04 * amp, 0.0, 0.0)
				sh_head = Vector3(-0.32 * b + _tr(t, f, 0.6) * 0.08 * amp, _tr(t, f * 0.93, 0.2) * 0.07 * amp, 0.0)
				sh_sh_r = Vector3(0.0, 0.0, 0.30 * b)
				sh_sh_l = Vector3(0.0, 0.0, -0.30 * b)
				sh_arm_r = Vector3(-0.42 * b + _tr(t, f, 0.15) * 0.05 * amp, 0.38 * b, -0.22 * b)
				sh_arm_l = Vector3(-0.42 * b + _tr(t, f, 0.65) * 0.05 * amp, -0.38 * b, 0.22 * b)
				sh_fore_r = Vector3(-1.35 * b + _tr(t, f, 0.8) * 0.10 * amp, 0.0, 0.0)
				sh_fore_l = Vector3(-1.35 * b + _tr(t, f, 0.4) * 0.10 * amp, 0.0, 0.0)
				sh_ll = Vector3(-0.04 * b + _tr(t, f, 0.1) * 0.07 * amp, 0.0, 0.0)
				sh_lr = Vector3(-0.04 * b + _tr(t, f, 0.55) * 0.07 * amp, 0.0, 0.0)
			Variant.ASYLUM_PATIENT:
				# Hunched convulsive curl: spine folded and twisted, arms clamped across the ribs, head whipping
				var f := 17.0
				sh_spine = Vector3(0.48 * b + 0.15 * jolt + _tr(t, f, 0.0) * 0.06 * amp, 0.26 * b + _tr(t, 6.0, 0.3) * 0.10 * amp, 0.16 * b)
				sh_head = Vector3(0.18 * b + _tr(t, f, 0.4) * 0.10 * amp, _jolt(t, 4.3, 0.1) * 0.42 * amp + _tr(t, 13.0, 0.7) * 0.12 * amp, _tr(t, 9.0, 0.5) * 0.10 * amp)
				sh_arm_r = Vector3(-0.60 * b + _tr(t, f, 0.2) * 0.10 * amp, 0.95 * b, -0.05 * b)
				sh_arm_l = Vector3(-0.72 * b + _tr(t, f, 0.6) * 0.10 * amp, -0.88 * b, 0.08 * b)
				sh_fore_r = Vector3(-1.55 * b + _tr(t, f * 1.2, 0.3) * 0.12 * amp, 0.0, 0.0)
				sh_fore_l = Vector3(-1.45 * b + _tr(t, f * 1.2, 0.8) * 0.12 * amp, 0.0, 0.0)
				sh_ul = Vector3(-0.12 * b, 0.0, 0.0)
				sh_ur = Vector3(-0.12 * b, 0.0, 0.0)
				sh_ll = Vector3(0.25 * b + _tr(t, f, 0.25) * 0.06 * amp, 0.0, 0.0)
				sh_lr = Vector3(0.25 * b + _tr(t, f, 0.75) * 0.06 * amp, 0.0, 0.0)
			Variant.RUNNER:
				# Hyper-fast 26 Hz full-body seizure, hooked hands splayed out (the skid-kneel comes from _shock_kneel)
				var f := 26.0
				sh_spine = Vector3(0.10 * b + _tr(t, f, 0.0) * 0.08 * amp, _tr(t, f * 0.5, 0.3) * 0.10 * amp, _tr(t, 11.0, 0.6) * 0.06 * amp)
				sh_head = Vector3(-0.15 * b + _tr(t, f, 0.5) * 0.14 * amp, _tr(t, f * 0.8, 0.1) * 0.16 * amp, 0.0)
				sh_arm_r = Vector3(0.10 * b + _tr(t, f, 0.2) * 0.18 * amp, -0.80 * b + _tr(t, f, 0.45) * 0.12 * amp, 0.70 * b + _tr(t, f, 0.7) * 0.15 * amp)
				sh_arm_l = Vector3(0.10 * b + _tr(t, f, 0.9) * 0.18 * amp, 0.80 * b - _tr(t, f, 0.15) * 0.12 * amp, -0.70 * b - _tr(t, f, 0.35) * 0.15 * amp)
				sh_fore_r = Vector3(-0.95 * b + _tr(t, f, 0.9) * 0.20 * amp, 0.0, 0.0)
				sh_fore_l = Vector3(-0.95 * b + _tr(t, f, 0.3) * 0.20 * amp, 0.0, 0.0)
				sh_ul = Vector3(_tr(t, f, 0.2) * 0.10 * amp, 0.0, 0.0)
				sh_ur = Vector3(_tr(t, f, 0.6) * 0.10 * amp, 0.0, 0.0)
				sh_ll = Vector3(0.12 * b + _tr(t, f, 0.4) * 0.12 * amp, 0.0, 0.0)
				sh_lr = Vector3(0.12 * b + _tr(t, f, 0.85) * 0.12 * amp, 0.0, 0.0)
			Variant.BRUISER:
				# Heavy wide-braced fight-through: hunkered low, arms locked rigid outward against the current,
				# head and neck slammed side to side by heavy low-frequency jolts
				var f := 11.0
				var slam := _jolt(t, f * 0.5, 0.0)
				sh_spine = Vector3(0.16 * b + _tr(t, f, 0.0) * 0.04 * amp, _jolt(t, 2.6, 0.2) * 0.08 * amp, 0.0)
				sh_neck = Vector3(0.0, slam * 0.12 * amp, 0.0)
				sh_head = Vector3(0.08 * b, slam * 0.30 * amp + _tr(t, f, 0.3) * 0.05 * amp, slam * 0.10 * amp)
				sh_sh_r = Vector3(0.0, 0.0, 0.12 * b)
				sh_sh_l = Vector3(0.0, 0.0, -0.12 * b)
				sh_arm_r = Vector3(-0.10 * b, -0.30 * b, 0.95 * b + _tr(t, f, 0.4) * 0.06 * amp)
				sh_arm_l = Vector3(-0.10 * b, 0.30 * b, -0.95 * b - _tr(t, f, 0.9) * 0.06 * amp)
				sh_fore_r = Vector3(-0.18 * b + _tr(t, f * 1.5, 0.2) * 0.05 * amp, 0.0, 0.0)
				sh_fore_l = Vector3(-0.18 * b + _tr(t, f * 1.5, 0.7) * 0.05 * amp, 0.0, 0.0)
				sh_ur = Vector3(-0.30 * b, 0.0, 0.20 * b)
				sh_ul = Vector3(-0.30 * b, 0.0, -0.20 * b)
				sh_lr = Vector3(0.55 * b + _tr(t, f, 0.1) * 0.04 * amp, 0.0, 0.0)
				sh_ll = Vector3(0.55 * b + _tr(t, f, 0.6) * 0.04 * amp, 0.0, 0.0)
				sh_drop = 0.06 * b
			Variant.EXPLODER:
				# Spine arched far back, both hands clutching and flinching off the overcharged chest sac
				var f := 24.0
				var flinch := maxf(0.0, _jolt(t, 3.2, 0.0)) * amp
				var clutch := Vector3(-0.78 * b + 0.30 * flinch, 0.55 * b - 0.55 * flinch, 0.05 * b + 0.35 * flinch)
				sh_spine = Vector3(-0.55 * b - 0.15 * jolt + _tr(t, f, 0.0) * 0.06 * amp, _tr(t, 5.0, 0.4) * 0.06 * amp, 0.0)
				sh_head = Vector3(-0.38 * b + _tr(t, f, 0.5) * 0.10 * amp, _tr(t, 7.0, 0.2) * 0.14 * amp, 0.0)
				sh_arm_r = clutch + Vector3(_tr(t, f, 0.3) * 0.06 * amp, 0.0, 0.0)
				sh_arm_l = _mir(clutch) + Vector3(_tr(t, f, 0.8) * 0.06 * amp, 0.0, 0.0)
				sh_fore_r = Vector3(-1.45 * b + 0.60 * flinch + _tr(t, f, 0.6) * 0.08 * amp, 0.0, 0.0)
				sh_fore_l = Vector3(-1.45 * b + 0.60 * flinch + _tr(t, f, 0.1) * 0.08 * amp, 0.0, 0.0)
				sh_ll = Vector3(0.18 * b + _tr(t, f, 0.2) * 0.06 * amp, 0.0, 0.0)
				sh_lr = Vector3(0.18 * b + _tr(t, f, 0.7) * 0.06 * amp, 0.0, 0.0)
			Variant.SPITTER:
				# Neck whipping left-right, arms flinging wide then clawing frantically at the swollen throat
				var f := 19.0
				var claw := 0.5 + 0.5 * _jolt(t, 2.4, 0.15)
				var whip := _jolt(t, 3.1, 0.0)
				var wide := Vector3(0.25, -1.05, 0.40)
				var throat := Vector3(-1.25, 0.55, 0.45)
				var arm := wide.lerp(throat, claw) * b
				sh_spine = Vector3(-0.22 * b + _tr(t, f, 0.0) * 0.05 * amp, _tr(t, 4.0, 0.3) * 0.10 * amp, 0.0)
				sh_neck = Vector3(0.0, whip * 0.28 * amp, 0.0)
				sh_head = Vector3(-0.30 * b + _tr(t, f, 0.4) * 0.10 * amp, whip * 0.40 * amp, _tr(t, 8.0, 0.6) * 0.08 * amp)
				sh_arm_r = arm + Vector3(_tr(t, f, 0.2) * 0.10 * amp, 0.0, 0.0)
				sh_arm_l = _mir(arm) + Vector3(_tr(t, f, 0.7) * 0.10 * amp, 0.0, 0.0)
				sh_fore_r = Vector3(lerpf(-0.30, -1.85, claw) * b + _tr(t, f * 1.4, 0.5) * 0.15 * amp, 0.0, 0.0)
				sh_fore_l = Vector3(lerpf(-0.30, -1.85, claw) * b + _tr(t, f * 1.4, 0.0) * 0.15 * amp, 0.0, 0.0)
			Variant.SCREAMER:
				# Silent choked vocal-cord seizure: hands slammed over the ears, elbows flared, spine rigid, head trembling
				var f := 30.0
				var cover := Vector3(-1.55 * b + _tr(t, f, 0.1) * 0.05 * amp, 0.30 * b, 0.75 * b)
				sh_spine = Vector3(-0.40 * b - 0.12 * jolt + _tr(t, f, 0.0) * 0.04 * amp, 0.0, 0.0)
				sh_neck = Vector3(-0.10 * b, 0.0, 0.0)
				sh_head = Vector3(-0.34 * b + _tr(t, f, 0.3) * 0.09 * amp, _tr(t, 23.0, 0.6) * 0.08 * amp, 0.0)
				sh_sh_r = Vector3(0.0, 0.0, 0.15 * b)
				sh_sh_l = Vector3(0.0, 0.0, -0.15 * b)
				sh_arm_r = cover
				sh_arm_l = _mir(cover)
				sh_fore_r = Vector3(-2.05 * b + _tr(t, f, 0.5) * 0.08 * amp, 0.0, 0.0)
				sh_fore_l = Vector3(-2.05 * b + _tr(t, f, 0.9) * 0.08 * amp, 0.0, 0.0)
			Variant.BUTCHER:
				# Cleaver arm locked high and flared in a heavy forearm tremor, left hand wrenching at the sparking
				# iron face-cage, torso twisted (the knee buckle is driven through _kneel_amt)
				var f := 15.0
				var wrench := _jolt(t, 2.8, 0.4) * 0.12 * amp
				sh_spine = Vector3(-0.12 * b + _tr(t, f, 0.0) * 0.04 * amp, 0.38 * b + _tr(t, 4.0, 0.2) * 0.06 * amp, 0.06 * b)
				sh_head = Vector3(-0.20 * b + _tr(t, f, 0.5) * 0.08 * amp, -0.20 * b + _jolt(t, 5.0, 0.3) * 0.12 * amp, 0.0)
				sh_arm_r = Vector3(-1.55 * b + _tr(t, f, 0.1) * 0.08 * amp, -0.60 * b, 0.85 * b)
				sh_fore_r = Vector3(-0.35 * b + _tr(t, f, 0.5) * 0.22 * amp, 0.0, 0.0)
				sh_arm_l = Vector3(-1.70 * b + wrench, -0.50 * b, -0.30 * b)
				sh_fore_l = Vector3(-1.85 * b + wrench * 1.5, 0.0, 0.0)
			Variant.SIEGE_BRUTE:
				# Braced wide-legged shudder, armoured fists hammering alternately at the welder visor and boiler chest
				var f := 9.0
				var ham := _jolt(t, 2.2, 0.0)
				var r_w := 0.5 + 0.5 * ham
				var visor := Vector3(-1.45, 0.50, 0.35)
				var chest := Vector3(-0.65, 0.65, 0.15)
				sh_spine = Vector3(0.18 * b + _tr(t, f, 0.0) * 0.05 * amp, ham * 0.10 * amp, 0.0)
				sh_head = Vector3(0.20 * b + _tr(t, f, 0.3) * 0.06 * amp, _tr(t, 7.0, 0.4) * 0.10 * amp, 0.0)
				sh_arm_r = chest.lerp(visor, r_w) * b + Vector3(_tr(t, f, 0.2) * 0.06 * amp, 0.0, 0.0)
				sh_arm_l = _mir(chest.lerp(visor, 1.0 - r_w)) * b + Vector3(_tr(t, f, 0.7) * 0.06 * amp, 0.0, 0.0)
				sh_fore_r = Vector3(lerpf(-1.35, -1.95, r_w) * b, 0.0, 0.0)
				sh_fore_l = Vector3(lerpf(-1.35, -1.95, 1.0 - r_w) * b, 0.0, 0.0)
				sh_ur = Vector3(-0.30 * b, 0.0, 0.20 * b)
				sh_ul = Vector3(-0.30 * b, 0.0, -0.20 * b)
				sh_lr = Vector3(0.55 * b + _tr(t, f, 0.1) * 0.04 * amp, 0.0, 0.0)
				sh_ll = Vector3(0.55 * b + _tr(t, f, 0.6) * 0.04 * amp, 0.0, 0.0)
				sh_drop = 0.06 * b

	# ---- Variant body shaping. Applied every frame on top of the animation and never persisted (Skeleton3D restores the
	# pose after the modifiers run), so it is gone the moment the body dies / ragdolls. Each bone gets a target GLOBAL scale
	# (bone-local axes, +Y along the bone); its pose scale is that target divided by its nearest scaled ancestor's, so
	# swelling never compounds down the chain. Bones with rotated children (spine2, shoulders) stay uniform so the
	# counter-scale cannot shear the arms / neck.
	var _shape_bones: Array[int] = []
	var _shape_parent: Array[int] = [] # index into _shape_bones of the nearest shaped ancestor, -1 = none
	var _shape_g: Array[Vector3] = [] # the last global shape scales, per _shape_bones entry
	var _breath_ph: float = 0.0
	# Bloater: the gut is a damped spring (each footfall of the waddle and each hit sets it wobbling) and it swells as the
	# gas builds: a little as it closes on its prey, all the way through the wind-up before it bursts
	var _gut_jig: float = 0.0
	var _gut_jig_v: float = 0.0
	var _gait_sign: float = 0.0
	var _swell: float = 0.0
	var _ex_hug: float = 0.0 # bear-hug lunge arms still letting go after the STRIKE ended
	# Bloater arm poses over hanging arms: thrown out wide in the wind-up, clamped round the prey in the lunge
	const EX_WIDE_R := Vector3(-0.35, -0.20, 1.15)
	const EX_WIDE_L := Vector3(-0.35, 0.20, -1.15)
	const EX_HUG_R := Vector3(-1.30, 0.45, 0.0)
	const EX_HUG_L := Vector3(-1.30, -0.45, 0.0)
	# Shoulder-charge arms: the lead forearm guarding in front, the other arm swung back (the brace ends exactly here)
	const CHARGE_ARM_R := Vector3(-0.55, -0.35, 0.0)
	const CHARGE_ARM_L := Vector3(0.75, 0.25, 0.0)
	var _prowl_k: float = 0.0 # hunched prowl creep weight
	var _scan_ph: float = 0.0
	var _wall_k: float = 0.0 # hand-on-the-wall weight while creeping along one
	var _wall_side_used: float = 0.0
	var _wall_finger_l: int = -2
	var _wall_finger_r: int = -2

	func _shape_setup(sk: Skeleton3D) -> void:
		var z := zombie
		_shape_bones = []
		for b in [z.spine_bone, z.spine1_bone, z.spine2_bone, z.neck_bone, z.head_bone, z.l_shoulder_bone, z.r_shoulder_bone,
				z.l_arm_bone, z.r_arm_bone, z.l_forearm_bone, z.r_forearm_bone, z.l_upleg_bone, z.r_upleg_bone, z.l_leg_bone, z.r_leg_bone]:
			_shape_bones.append(int(b))
		_shape_parent = []
		for i in _shape_bones.size():
			var found := -1
			var b := _shape_bones[i]
			var p := sk.get_bone_parent(b) if b >= 0 else -1
			while p >= 0 and found < 0:
				var k := _shape_bones.find(p)
				if k >= 0:
					found = k
				p = sk.get_bone_parent(p)
			_shape_parent.append(found)

	func _apply_body_shape(sk: Skeleton3D, d: float) -> void:
		var z := zombie
		if _shape_bones.is_empty():
			_shape_setup(sk)
		var g: Array[Vector3] = []
		if z.variant == Variant.EXPLODER:
			# Gas-swollen gut breathing: slow heaving pants that turn into fast, ragged gasps as it is shot up or overcharged
			var dmg_k := 1.0 - clampf(z.health / maxf(z.max_health, 1.0), 0.0, 1.0)
			var over := clampf(z._shock_accum / 2.2, 0.0, 1.0) * z._shock_blend
			# Volatile swell: arming as it closes on the prey (inside ~4.5 m), all the way up through the wind-up and the
			# lunge, settling back slowly if it is driven off
			var arm_want := 0.0
			if z.state == State.WINDUP and z.attack_kind == "swipe":
				arm_want = 0.40 + 0.60 * clampf(1.0 - z.state_timer / maxf(z._windup_dur, 0.01), 0.0, 1.0)
			elif z.state == State.STRIKE:
				arm_want = 1.0
			elif z.state == State.CHASE and not z._prowl_on and z.target != null and is_instance_valid(z.target):
				arm_want = 0.32 * (1.0 - smoothstep(2.2, 4.5, z.global_position.distance_to(z.target.global_position)))
			_swell = move_toward(_swell, arm_want, d * (2.8 if arm_want > _swell else 0.9))
			_breath_ph += d * TAU * (0.55 + 1.6 * dmg_k * dmg_k + 2.4 * over + 2.6 * _swell)
			var br := sin(_breath_ph)
			# Belly wobble: every planted foot of the waddle drops the gut onto it and it bounces back a beat later
			var step_s := signf(sin(z.anim_phase))
			if z.state == State.CHASE and step_s != 0.0 and step_s != _gait_sign:
				_gut_jig_v -= 0.50 * clampf(Vector2(z.velocity.x, z.velocity.z).length() / 2.5, 0.3, 1.2)
			_gait_sign = step_s
			_gut_jig_v += (-170.0 * _gut_jig - 6.5 * _gut_jig_v) * d
			_gut_jig = clampf(_gut_jig + _gut_jig_v * d, -0.10, 0.10)
			# the skin crawls and quivers over the gut as it swells. The swell is a uniform scale on the trunk bones: a
			# lopsided one would be inherited as a shear by everything above them the moment the spine bends (it threw the
			# arms 29% long in the lunge); only the small breathing / wobble terms stay lopsided.
			var quiver := (sin(_breath_ph * 7.3) * 0.012 + sin(_breath_ph * 11.9) * 0.008) * _swell
			var gut := 1.0 + (0.035 + 0.02 * dmg_k) * br + _gut_jig
			var gut_y := 1.0 - 0.45 * _gut_jig
			var gut_u := 1.0 + 0.17 * _swell + quiver
			var low := 1.0 + 0.35 * _gut_jig
			var low_u := 1.0 + 0.06 * _swell
			var chest := 1.0 + 0.016 * sin(_breath_ph - 0.5) + 0.05 * _swell + 0.5 * quiver
			g = [Vector3(1.12 * low, 1.0, 1.16 * low) * low_u, Vector3(1.18 * gut, gut_y, 1.24 * gut) * gut_u, Vector3.ONE * 1.10 * chest,
				Vector3(1.22, 1.0, 1.20), Vector3(1.07, 1.02, 1.05),                       # neck, head (jowls)
				Vector3.ONE * 1.07, Vector3.ONE * 1.07,                                    # shoulders
				Vector3(1.14, 1.0, 1.14), Vector3(1.14, 1.0, 1.14),                        # swollen upper arms
				Vector3(1.05, 1.0, 1.05), Vector3(1.05, 1.0, 1.05),                        # forearms
				Vector3(1.13, 1.0, 1.13), Vector3(1.13, 1.0, 1.13),                        # heavy thighs
				Vector3(1.04, 1.0, 1.04), Vector3(1.04, 1.0, 1.04)]                        # calves
		else:
			# Runner: starved, wasp-waisted torso and stringy limbs (the chest stays uniform so the arms never shear)
			g = [Vector3(0.93, 1.0, 0.90), Vector3(0.90, 1.0, 0.84), Vector3.ONE * 0.97,
				Vector3(0.88, 1.0, 0.88), Vector3.ONE,
				Vector3.ONE * 0.97, Vector3.ONE * 0.97,
				Vector3(0.90, 1.0, 0.90), Vector3(0.90, 1.0, 0.90),
				Vector3(0.92, 1.0, 0.92), Vector3(0.92, 1.0, 0.92),
				Vector3(0.92, 1.0, 0.92), Vector3(0.92, 1.0, 0.92),
				Vector3(0.94, 1.0, 0.94), Vector3(0.94, 1.0, 0.94)]
		_shape_g = g
		for i in _shape_bones.size():
			var b := _shape_bones[i]
			if b < 0:
				continue
			var gp: Vector3 = g[_shape_parent[i]] if _shape_parent[i] >= 0 else Vector3.ONE
			sk.set_bone_pose_scale(b, sk.get_bone_pose_scale(b) * (g[i] / gp))
		if z.is_crawler or z._lod_level >= 2 or z.deterministic_pose:
			return
		var moving := z.state == State.CHASE and z._rise_t < 0.0 # (getting up out of a sleeping pose is not the gait)
		if not moving:
			return
		var rig_basis := z.rig_root.global_transform.basis.orthonormalized()
		var skb := sk.global_transform.basis.orthonormalized()
		var ph := z.anim_phase
		if z.variant == Variant.EXPLODER:
			# Wide-legged waddle: thighs splayed round the overhanging gut, the torso leaning back against its weight and
			# rolling side to side over each planted foot, the belly swinging a beat behind
			var sway := sin(ph)
			_rotate_bone_char(sk, rig_basis, skb, z.spine_bone, Vector3(-0.07, 0.0, 0.075 * sway))
			_rotate_bone_char(sk, rig_basis, skb, z.spine1_bone, Vector3(0.02 * sin(ph * 2.0 - 0.9), 0.045 * sin(ph - 0.7), -0.035 * sin(ph - 0.7)))
			_rotate_bone_char(sk, rig_basis, skb, z.head_bone, Vector3(0.06, 0.0, -0.05 * sway))
			_rotate_bone_char(sk, rig_basis, skb, z.l_upleg_bone, Vector3(0.0, 0.0, -0.10))
			_rotate_bone_char(sk, rig_basis, skb, z.r_upleg_bone, Vector3(0.0, 0.0, 0.10))
			_rotate_bone_char(sk, rig_basis, skb, z.l_leg_bone, Vector3(0.0, 0.0, 0.06))
			_rotate_bone_char(sk, rig_basis, skb, z.r_leg_bone, Vector3(0.0, 0.0, -0.06))
			_rotate_bone_char(sk, rig_basis, skb, z.l_arm_bone, Vector3(0.0, 0.0, -0.16))
			_rotate_bone_char(sk, rig_basis, skb, z.r_arm_bone, Vector3(0.0, 0.0, 0.16))
		else:
			# Predatory sprint crouch: spine bowed forward, shoulders rolled in, head craned up to keep the eyes on the prey.
			# A sprint burst drops it lower still, the head held level on the hunched back.
			var spd := clampf(Vector2(z.velocity.x, z.velocity.z).length() / 3.6, 0.35, 1.0) * (1.0 + 0.45 * z._runner_burst_k)
			var bob := sin(ph * 2.0) * 0.03 * spd
			_rotate_bone_char(sk, rig_basis, skb, z.spine_bone, Vector3(0.12 * spd + bob, 0.0, 0.0))
			_rotate_bone_char(sk, rig_basis, skb, z.spine1_bone, Vector3(0.12 * spd, 0.0, 0.0))
			_rotate_bone_char(sk, rig_basis, skb, z.spine2_bone, Vector3(0.10 * spd, 0.0, 0.0))
			_rotate_bone_char(sk, rig_basis, skb, z.neck_bone, Vector3(-0.12 * spd, 0.0, 0.0))
			_rotate_bone_char(sk, rig_basis, skb, z.head_bone, Vector3(-0.20 * spd - bob, 0.0, 0.0))
			_rotate_bone_char(sk, rig_basis, skb, z.l_shoulder_bone, Vector3(0.0, 0.10 * spd, 0.0))
			_rotate_bone_char(sk, rig_basis, skb, z.r_shoulder_bone, Vector3(0.0, -0.10 * spd, 0.0))

	## Holds a shaped body's arm and leg bones to their length after the pose. A limb thickened but not lengthened (or the
	## gut's wide trunk under the shoulders) turns into a shear the moment the joint above it bends, which TRS cannot
	## cancel: a Bloater's forearm came out 22% long in the bear hug, a Runner's shin short in the sprint's heel kick. Each
	## bone is scaled along its own length (the rig's bones point down +Y at their child) by the error, which puts the next
	## joint back where an unsheared limb has it.
	func _hold_limb_lengths(sk: Skeleton3D) -> void:
		var z := zombie
		if z._lod_level >= 2 or _shape_g.size() != _shape_bones.size():
			return
		var chains: Array = []
		if not z.dismembered.has("ARM_L"):
			chains.append([z.l_arm_bone, z.l_forearm_bone, z.l_hand_bone])
		if not z.dismembered.has("ARM_R"):
			chains.append([z.r_arm_bone, z.r_forearm_bone, z.r_hand_bone])
		if not z.dismembered.has("LEG_L"):
			chains.append([z.l_upleg_bone, z.l_leg_bone, z.l_foot_bone])
		if not z.dismembered.has("LEG_R"):
			chains.append([z.r_upleg_bone, z.r_leg_bone, z.r_foot_bone])
		for chain: Array in chains:
			for k in 2:
				var b: int = chain[k]
				var c: int = chain[k + 1]
				var gi := _shape_bones.find(b)
				if b < 0 or c < 0 or gi < 0:
					break
				var off := sk.get_bone_rest(c).origin
				var want := (sk.get_bone_global_rest(b).basis * off).length() * _shape_g[gi].y
				var cur := (sk.get_bone_global_pose(b).basis * off).length()
				if cur > 1e-6 and absf(want / cur - 1.0) > 0.003:
					var f := want / cur
					var oa := off.abs()
					var sv := Vector3(f, 1.0, 1.0) if (oa.x > oa.y and oa.x > oa.z) else (Vector3(1.0, 1.0, f) if oa.z > oa.y else Vector3(1.0, f, 1.0))
					sk.set_bone_pose_scale(b, sk.get_bone_pose_scale(b) * sv)

	func add_spring_impulse(bone_idx: int, char_rot_vel: Vector3) -> void:
		if bone_idx < 0 or (zombie != null and zombie._lod_level >= 2):
			return # far LOD: a 40 m flinch is sub-pixel, skip the secondary spring entirely
		var v: Vector3 = _spring_vel.get(bone_idx, Vector3.ZERO)
		v += char_rot_vel
		_spring_vel[bone_idx] = v.limit_length(16.0)

	func add_pelvis_drop(vel_y: float) -> void:
		_pelvis_vel_y = clampf(_pelvis_vel_y + vel_y, -3.5, 1.5)

	## The tilt (as _rotate_bone_char angles) that tips an upright part along `dir_c`, a direction in character space
	## (x = the body's left, y up, z forward). _rotate_bone_char rolls about the body's BACK axis, hence the flipped z.
	static func _tip(dir_c: Vector3) -> Vector3:
		var a := Vector3.UP.cross(dir_c)
		return Vector3(a.x, a.y, -a.z)

	## add_spring_impulse for impacts: a part already bent that way takes less of the next push. Rapid fire into one spot
	## used to drive the spring to its limit and hold it there, which read as a rigid body shrugging the rounds off.
	func add_hit_impulse(bone_idx: int, char_rot_vel: Vector3) -> void:
		if bone_idx < 0 or (zombie != null and zombie._lod_level >= 2):
			return
		var l := char_rot_vel.length()
		if l < 0.001:
			return
		var cur: Vector3 = _spring_rot.get(bone_idx, Vector3.ZERO)
		var att := clampf(1.0 - cur.dot(char_rot_vel / l) / 0.55, 0.22, 1.0)
		var v: Vector3 = _spring_vel.get(bone_idx, Vector3.ZERO)
		_spring_vel[bone_idx] = (v + char_rot_vel * att).limit_length(16.0)

	## A kick into the stiff "flesh" springs: small, fast, gone in a quarter second.
	func add_jitter(bone_idx: int, char_rot_vel: Vector3) -> void:
		if bone_idx < 0 or (zombie != null and zombie._lod_level >= 2):
			return
		var v: Vector3 = _jit_vel.get(bone_idx, Vector3.ZERO)
		_jit_vel[bone_idx] = (v + char_rot_vel).limit_length(14.0)

	func _flinch(ch: int, hd: Vector3, w: float, cap: float) -> void:
		# A fresh blow aims the flinch; more of them deepen it toward the cap instead of restarting it
		var cur := _fl_t[ch]
		var nxt := w
		if cur > 0.05:
			nxt = maxf(cur, w) + w * 0.22
			var mixed := _fl_dir[ch].lerp(hd, 0.6)
			_fl_dir[ch] = mixed.normalized() if mixed.length_squared() > 0.01 else hd
		else:
			_fl_dir[ch] = hd
		_fl_t[ch] = minf(cap, nxt)
		_fl_live = true

	## One impact: a round, a pellet cluster, a blade or a club. `zone` as apply_shot names it; `hd` the direction the blow
	## was travelling, in character space; `side` -1..1 which side of the body it landed on (+ = its left); `k` how much
	## this body gives (impulse scale, armour, rapid-fire allowance); `heavy` 0..1 the weight of the blow; `low` 0..1 how
	## far below the sternum a torso hit landed.
	func hit_react(zone: String, hd: Vector3, side: float, k: float, heavy: float, low: float) -> void:
		var z := zombie
		if z == null or z._lod_level >= 2 or z.deterministic_pose or k <= 0.0:
			return
		hd = hd.normalized() if hd.length_squared() > 0.01 else Vector3(0.0, 0.0, -1.0)
		_hit_alt = -_hit_alt
		var alt := _hit_alt
		var tip := _tip(hd)
		var fb := -hd.z # +1: taken from the front
		var w := clampf(k * (0.55 + 0.75 * heavy), 0.0, 1.25)
		match zone:
			"HEAD":
				_flinch(F_HEAD, hd, w * 1.15, 1.25)
				# an off-centre round also spins the skull: the struck side goes back
				add_hit_impulse(z.head_bone, tip * (13.5 * k) + Vector3(0.0, signf(side) * fb * 7.5 * k, 0.0))
				add_hit_impulse(z.neck_bone, tip * (7.0 * k))
				add_hit_impulse(z.spine2_bone, tip * (4.0 * k))
				add_jitter(z.head_bone, Vector3(randf_range(-2.0, 2.0), alt * 7.0, -alt * 5.0) * k)
				add_jitter(z.neck_bone, Vector3(0.0, -alt * 3.0, alt * 2.0) * k)
			"ARM_L", "ARM_R":
				var s := 1.0 if zone == "ARM_L" else -1.0
				var left := s > 0.0
				_flinch(F_ARM_L if left else F_ARM_R, hd, w, 1.2)
				var arm := z.l_arm_bone if left else z.r_arm_bone
				add_hit_impulse(arm, Vector3(9.0 * fb, 0.0, -s * 6.0) * k) # thrown back and out
				add_hit_impulse(z.l_forearm_bone if left else z.r_forearm_bone, Vector3(-6.0 * k, 0.0, 0.0))
				add_hit_impulse(z.l_shoulder_bone if left else z.r_shoulder_bone, Vector3(0.0, 8.0 * s * fb, 0.0) * k)
				add_hit_impulse(z.spine2_bone, Vector3(-2.0 * fb, 8.5 * s * fb, 2.5 * s) * k)
				add_hit_impulse(z.spine1_bone, Vector3(-1.0 * fb, 4.0 * s * fb, 0.0) * k)
				add_hit_impulse(z.head_bone, Vector3(1.5, -5.0 * s * fb, 0.0) * k) # the eyes stay on the prey a beat longer
				add_hit_impulse(z.r_arm_bone if left else z.l_arm_bone, Vector3(-4.5, 0.0, s * 6.5) * k) # off arm flung out
				add_jitter(z.spine2_bone, Vector3(0.0, alt * 4.0, alt * 2.5) * k)
				add_jitter(arm, Vector3(alt * 5.0, 0.0, -s * 3.0) * k)
			"LEG_L", "LEG_R":
				var s := 1.0 if zone == "LEG_L" else -1.0
				var left := s > 0.0
				_flinch(F_LEG_L if left else F_LEG_R, hd, w, 1.2)
				add_hit_impulse(z.l_upleg_bone if left else z.r_upleg_bone, Vector3(-5.5 * k, 0.0, 0.0))
				add_hit_impulse(z.l_leg_bone if left else z.r_leg_bone, Vector3(12.0 * k, 0.0, 0.0))
				add_hit_impulse(z.spine_bone, Vector3(4.5, 0.0, 4.0 * s) * k)
				add_hit_impulse(z.head_bone, Vector3(-3.0, 0.0, -3.0 * s) * k)
				add_pelvis_drop(-2.4 * k)
				add_jitter(z.spine1_bone, Vector3(alt * 3.0, 0.0, alt * 3.0) * k)
			_:
				# Low and heavy doubles the body over the wound; high slams the chest back
				var gut := clampf(low * (0.35 + 0.65 * heavy), 0.0, 1.0)
				if gut > 0.05:
					_flinch(F_GUT, hd, w * gut, 1.25)
				if gut < 0.95:
					_flinch(F_CHEST, hd, w * (1.0 - gut) * (0.5 + 0.5 * heavy), 1.1)
				# A blow high in the chest punches the ribcage back along the round. Low in the belly it drives the gut in
				# and the trunk above it folds forward round the wound (the shoulders' own weight carries on): the two
				# blend by how low the round went in.
				var slam := 1.0 - gut
				add_hit_impulse(z.spine_bone, tip * (2.5 * k * gut))
				add_hit_impulse(z.spine2_bone, tip * (k * (10.5 * slam - 5.5 * gut)) + Vector3(0.0, side * fb * 6.0 * k, 0.0))
				add_hit_impulse(z.spine1_bone, tip * (k * (6.0 * slam - 7.0 * gut)) + Vector3(0.0, side * fb * 3.0 * k, 0.0))
				add_hit_impulse(z.head_bone, -tip * (5.5 * k) + Vector3(0.0, -side * fb * 3.5 * k, 0.0)) # the neck lags the chest
				if absf(side) > 0.35:
					add_hit_impulse(z.l_shoulder_bone if side > 0.0 else z.r_shoulder_bone, Vector3(0.0, 8.0 * signf(side) * fb, 0.0) * (k * absf(side)))
				add_pelvis_drop(-(0.8 + 1.4 * gut) * k)
				add_jitter(z.spine2_bone, Vector3(randf_range(-2.0, 2.0), alt * 5.5, alt * 3.0) * k)
				add_jitter(z.spine1_bone, Vector3(0.0, -alt * 3.0, 0.0) * k)
				add_jitter(z.head_bone, Vector3(randf_range(-2.0, 2.0), -alt * 4.5, alt * 3.0) * k)
				add_jitter(z.l_shoulder_bone if alt > 0.0 else z.r_shoulder_bone, Vector3(0.0, alt * 4.0, -alt * 3.0) * k)
		# the pelvis itself is knocked along the blow and down
		_jolt_vel = (_jolt_vel + Vector3(hd.x, 0.0, hd.z) * (0.75 * k * (0.5 + heavy)) + Vector3(0.0, -0.35 * k * heavy, 0.0)).limit_length(2.2)
		if z.variant == Variant.EXPLODER:
			# the swollen gut takes the blow and wobbles with it (a round in the body far more than one in a limb)
			var limb := zone == "HEAD" or zone.begins_with("ARM") or zone.begins_with("LEG")
			_gut_jig_v -= 1.4 * k * (0.45 if limb else 1.0)

	## A burn or bleed tick: a ragged convulsion through whichever part the pain finds (no direction to it).
	func pain_jolt(k: float) -> void:
		var z := zombie
		if z == null or z._lod_level >= 2 or z.deterministic_pose:
			return
		_hit_alt = -_hit_alt
		var a := _hit_alt
		add_jitter(z.spine2_bone, Vector3(randf_range(-4.0, 2.0), a * randf_range(3.0, 7.0), a * randf_range(-4.0, 4.0)) * k)
		add_jitter(z.head_bone, Vector3(randf_range(-6.0, 3.0), -a * randf_range(2.0, 7.0), randf_range(-4.0, 4.0)) * k)
		add_hit_impulse(z.spine1_bone, Vector3(randf_range(-2.5, 1.5), a * 2.5, 0.0) * k)
		var arm := z.l_arm_bone if randf() < 0.5 else z.r_arm_bone
		add_hit_impulse(arm, Vector3(randf_range(-6.0, -2.0), 0.0, randf_range(-4.0, 4.0)) * k)

	## Sinks the pelvis by `f` leg lengths and folds both knees to match, so the feet stay on the floor.
	func _crouch(f: float) -> void:
		if f <= 0.0005:
			return
		var a := sqrt(2.0 * f)
		x_drop += f
		x_ul.x -= a
		x_ur.x -= a
		x_ll.x += 2.0 * a
		x_lr.x += 2.0 * a

	func _clear_extra() -> void:
		x_sp0 = Vector3.ZERO
		x_sp1 = Vector3.ZERO
		x_sp2 = Vector3.ZERO
		x_neck = Vector3.ZERO
		x_head = Vector3.ZERO
		x_sh_l = Vector3.ZERO
		x_sh_r = Vector3.ZERO
		x_arm_l = Vector3.ZERO
		x_arm_r = Vector3.ZERO
		x_fore_l = Vector3.ZERO
		x_fore_r = Vector3.ZERO
		x_ul = Vector3.ZERO
		x_ur = Vector3.ZERO
		x_ll = Vector3.ZERO
		x_lr = Vector3.ZERO
		x_pelvis = Vector3.ZERO
		x_drop = 0.0
		x_shift = Vector3.ZERO
		x_hang_l = 0.0
		x_hang_r = 0.0
		x_gut_clutch = 0.0

	func _reactions_live() -> bool:
		return _fl_live or not _jit_vel.is_empty() or not _jit_rot.is_empty() \
				or _jolt_pos.length_squared() > 1e-7 or _jolt_vel.length_squared() > 1e-5

	## Stiff springs and the pelvis jolt, sub-stepped: at 8 Hz one 50 ms frame would blow a single Euler step up.
	func _step_fast(d: float) -> void:
		var steps := clampi(int(ceil(d / 0.011)), 1, 6)
		var h := d / float(steps)
		if not _jit_vel.is_empty():
			var done: Array[int] = []
			for b_key in _jit_vel.keys():
				var b: int = b_key
				var p: Vector3 = _jit_rot.get(b, Vector3.ZERO)
				var v: Vector3 = _jit_vel[b]
				for _i in steps:
					v += (-JIT_STIFF * p - JIT_DAMP * v) * h
					p += v * h
				p = p.limit_length(JIT_LIMIT)
				if p.length_squared() < 4e-6 and v.length_squared() < 4e-4:
					done.append(b)
				else:
					_jit_rot[b] = p
					_jit_vel[b] = v
			for b in done:
				_jit_rot.erase(b)
				_jit_vel.erase(b)
		if _jolt_pos.length_squared() > 1e-7 or _jolt_vel.length_squared() > 1e-5:
			for _i in steps:
				_jolt_vel += (-900.0 * _jolt_pos - 30.0 * _jolt_vel) * h
				_jolt_pos += _jolt_vel * h
			_jolt_pos = _jolt_pos.limit_length(0.085)
			if _jolt_pos.length_squared() < 1e-7 and _jolt_vel.length_squared() < 1e-5:
				_jolt_pos = Vector3.ZERO
				_jolt_vel = Vector3.ZERO

	## Advances the flinch envelopes and writes their poses into the x_* accumulators.
	func _compose_flinch(d: float) -> void:
		var live := false
		var att := 1.0 - exp(-d * 36.0)
		var lagk := 1.0 - exp(-d * 8.5)
		for i in F_COUNT:
			var t := _fl_t[i] * exp(-d * F_DECAY[i])
			if t < 0.004:
				t = 0.0
			_fl_t[i] = t
			var e := lerpf(_fl_e[i], t, att)
			if t == 0.0 and e < 0.003:
				e = 0.0
			_fl_e[i] = e
			var lg := lerpf(_fl_lag[i], e, lagk)
			if e == 0.0 and lg < 0.003:
				lg = 0.0
			_fl_lag[i] = lg
			if e > 0.0 or lg > 0.0:
				live = true
		_fl_live = live
		if not live:
			return
		var w := _fl_e[F_HEAD]
		var lg := _fl_lag[F_HEAD]
		if w > 0.0 or lg > 0.0:
			# Whiplash: skull and neck snap along the round. A beat later the shoulders hike and the chest rocks the other
			# way to catch the weight of the head.
			var tip := _tip(_fl_dir[F_HEAD])
			x_head += tip * (0.58 * w)
			x_neck += tip * (0.34 * w)
			x_sp2 += tip * (0.10 * w - 0.20 * lg) + Vector3(0.08 * lg, 0.0, 0.0)
			x_sh_l += Vector3(0.0, 0.0, -0.26 * lg)
			x_sh_r += Vector3(0.0, 0.0, 0.26 * lg)
			# The reaching arms go slack under the blow, then jerk out wide to catch the weight. (Lifted instead, they rode
			# the chest tipping back and the walk's bent elbows stood the forearms straight up past the skull.)
			x_hang_l = maxf(x_hang_l, 0.55 * w)
			x_hang_r = maxf(x_hang_r, 0.55 * w)
			x_arm_l += Vector3(0.06 * lg, 0.0, -0.24 * lg)
			x_arm_r += Vector3(0.06 * lg, 0.0, 0.24 * lg)
		for side_i in 2:
			var ch := F_ARM_L if side_i == 0 else F_ARM_R
			w = _fl_e[ch]
			lg = _fl_lag[ch]
			if w <= 0.0 and lg <= 0.0:
				continue
			# The struck shoulder is spun back (forward, if shot from behind) with the hips turning the other way under it;
			# the far arm flies up and out to keep the body on its feet.
			var s := 1.0 if side_i == 0 else -1.0
			var fb := -_fl_dir[ch].z
			var twist := s * fb
			x_sp2 += Vector3(-0.08 * w * fb, 0.40 * twist * w, 0.09 * s * w)
			x_sp1 += Vector3(0.0, 0.20 * twist * w, 0.0)
			x_sp0 += Vector3(0.0, 0.08 * twist * w, 0.0)
			x_pelvis += Vector3(0.0, -0.07 * twist * lg, 0.0)
			x_neck += Vector3(0.0, -0.16 * twist * lg, 0.0)
			x_head += Vector3(0.0, -0.22 * twist * lg, 0.05 * s * lg)
			var struck := Vector3(0.62 * fb * w, 0.0, -s * 0.34 * w)
			var struck_fore := Vector3(-0.30 * w, 0.0, 0.0)
			var struck_sh := Vector3(0.0, 0.30 * twist * w, -s * 0.12 * w)
			var far := Vector3(-0.50 * lg, 0.0, s * 0.66 * lg)
			var far_fore := Vector3(-0.34 * lg, 0.0, 0.0)
			if s > 0.0:
				x_arm_l += struck
				x_fore_l += struck_fore
				x_sh_l += struck_sh
				x_arm_r += far
				x_fore_r += far_fore
			else:
				x_arm_r += struck
				x_fore_r += struck_fore
				x_sh_r += struck_sh
				x_arm_l += far
				x_fore_l += far_fore
		w = _fl_e[F_GUT]
		lg = _fl_lag[F_GUT]
		if w > 0.0 or lg > 0.0:
			# Doubled over: the belly caves round the wound, the back hunches, the knees give and both arms clamp
			# across it. The head whips back as the body folds, then hangs. From behind, the small of the back arches.
			var hd := _fl_dir[F_GUT]
			var fold := 1.0 if hd.z <= 0.15 else -0.55
			x_sp0 += Vector3(0.13 * w * fold, 0.0, 0.0)
			x_sp1 += Vector3(0.19 * w * fold, 0.10 * hd.x * w, 0.0)
			x_sp2 += Vector3(0.12 * w * fold, 0.0, 0.0)
			# the hips hinge forward under it (the thighs take the tilt back out, so the feet stay planted)
			x_pelvis += Vector3(0.10 * maxf(w, lg) * maxf(fold, 0.0), 0.0, 0.0)
			x_neck += Vector3(0.14 * lg * fold, 0.0, 0.0)
			x_head += Vector3(0.20 * lg * fold - 0.10 * w, 0.0, 0.0)
			# both hands go to the wound (two-bone reach after the arm layer; this only pre-bends the elbows under it)
			var clutch := clampf(maxf(w, lg) * maxf(fold, 0.0) * 1.7, 0.0, 1.0)
			x_gut_clutch = maxf(x_gut_clutch, clutch)
			x_fore_l += Vector3(-0.60 * clutch, 0.0, 0.0)
			x_fore_r += Vector3(-0.60 * clutch, 0.0, 0.0)
			_crouch(0.040 * w)
			x_shift += Vector3(hd.x * 0.03, 0.0, hd.z * 0.05) * w
		w = _fl_e[F_CHEST]
		lg = _fl_lag[F_CHEST]
		if w > 0.0 or lg > 0.0:
			# Chest slam: the ribcage is punched back along the round, shoulders rolling in round it; the arms and the
			# head trail a beat behind, thrown forward by their own weight.
			var hd := _fl_dir[F_CHEST]
			var tip := _tip(hd)
			x_sp2 += tip * (0.22 * w)
			x_sp1 += tip * (0.12 * w)
			x_head -= tip * (0.20 * lg)
			x_neck -= tip * (0.08 * lg)
			x_arm_l += Vector3(-0.34 * lg, 0.0, -0.16 * lg)
			x_arm_r += Vector3(-0.34 * lg, 0.0, 0.16 * lg)
			x_sh_l += Vector3(0.0, -0.14 * w, 0.0)
			x_sh_r += Vector3(0.0, 0.14 * w, 0.0)
			x_shift += Vector3(hd.x * 0.02, 0.0, hd.z * 0.035) * w
		for side_i in 2:
			var ch := F_LEG_L if side_i == 0 else F_LEG_R
			w = _fl_e[ch]
			lg = _fl_lag[ch]
			if w <= 0.0 and lg <= 0.0:
				continue
			# Knee buckle: the struck knee folds under the body and that hip drops; the trunk pitches over it, then
			# heaves back the other way with the far arm thrown out.
			var s := 1.0 if side_i == 0 else -1.0
			_crouch(0.050 * w)
			x_pelvis += Vector3(0.0, 0.0, 0.15 * s * w)
			x_sp1 += Vector3(0.20 * w, 0.0, 0.08 * s * w)
			x_sp2 += Vector3(0.08 * w, 0.0, -0.14 * s * lg)
			x_head += Vector3(-0.12 * lg, 0.0, -0.08 * s * lg)
			var thigh := Vector3(-0.22 * w, 0.0, 0.0)
			var shin := Vector3(0.50 * w, 0.0, 0.0)
			var near_arm := Vector3(-0.14 * w, 0.0, 0.0)
			var far_arm := Vector3(-0.20 * lg, 0.0, s * 0.48 * lg)
			if s > 0.0:
				x_ul += thigh
				x_ll += shin
				x_arm_l += near_arm
				x_arm_r += far_arm
			else:
				x_ur += thigh
				x_lr += shin
				x_arm_r += near_arm
				x_arm_l += far_arm

	## Two-bone reach: puts the `tip` joint on `target_w` (world) with the middle joint toward `pole_w`, blended by `w`.
	func _reach_limb(sk: Skeleton3D, sk_world_basis: Basis, root_b: int, mid: int, tip: int, target_w: Vector3, pole_w: Vector3, w: float) -> void:
		if root_b < 0 or mid < 0 or tip < 0 or w <= 0.001:
			return
		var gx := sk.global_transform
		var a := gx * sk.get_bone_global_pose(root_b).origin
		var m := gx * sk.get_bone_global_pose(mid).origin
		var la := a.distance_to(m)
		var lb := m.distance_to(gx * sk.get_bone_global_pose(tip).origin)
		var to := target_w - a
		if la < 0.01 or lb < 0.01 or to.length_squared() < 1e-6:
			return
		var dist := clampf(to.length(), absf(la - lb) + 0.005, (la + lb) * 0.985)
		var dir := to.normalized()
		var cos_a := clampf((la * la + dist * dist - lb * lb) / (2.0 * la * dist), -1.0, 1.0)
		var bend := pole_w - dir * pole_w.dot(dir)
		if bend.length_squared() < 1e-6:
			bend = Vector3.UP - dir * dir.y
		var joint := a + dir * (la * cos_a) + bend.normalized() * (la * sqrt(maxf(0.0, 1.0 - cos_a * cos_a)))
		_aim_bone(sk, sk_world_basis, root_b, mid, joint - a, w)
		_aim_bone(sk, sk_world_basis, mid, tip, (a + dir * dist) - gx * sk.get_bone_global_pose(mid).origin, w)

	## Runner low sprint. Its only clip is a slow shamble (one stride per 4 s, ~0.3 m/s), so at 3.6-4.9 m/s the planted
	## foot slid along the floor at the full body speed and the arms, pumping off the clip's feet, held one pose through a
	## whole burst. Flat out, the legs are its own: a stride that grows with speed (never longer than the legs can span
	## under the dropped hips) sets a run cadence; each foot is planted in world space where it lands, ahead of the hips by
	## half the ground the body covers over it, peels up over the ball of the foot, then whips through a heel kick to the
	## next landing. Writes the ankle targets (_apply_sprint_legs reaches the legs to them), the pelvis drop and bob, and
	## a stance signal for the arm pump.
	func _tick_sprint(sk: Skeleton3D, d: float, hv: float, mv: float, moving: bool) -> void:
		var z := zombie
		var legs_ok := z.l_upleg_bone >= 0 and z.r_upleg_bone >= 0 and z.l_leg_bone >= 0 and z.r_leg_bone >= 0 and z.l_foot_bone >= 0 \
				and z.r_foot_bone >= 0 and z.hips_bone >= 0 and not z.dismembered.has("LEG_L") and not z.dismembered.has("LEG_R")
		# a round in the legs or the gut breaks the stride: the buckle / double-over owns the legs until it lets go
		var hit := _fl_e[F_LEG_L] > 0.05 or _fl_e[F_LEG_R] > 0.05 or _fl_e[F_GUT] > 0.15 or _reel > 0.002
		var want := 1.0 if (legs_ok and moving and z.state == State.CHASE and hv > 1.5 and z.crippled_side == 0 and not hit) else 0.0
		_run_k = move_toward(_run_k, want, d * (5.0 if want > _run_k else 9.0))
		if _run_k <= 0.0 or not legs_ok:
			_run_k = 0.0
			_run_ok = false
			return
		var gx := sk.global_transform
		if _run_toe[0] == -2:
			for i in 2:
				var kids := sk.get_bone_children(z.l_foot_bone if i == 0 else z.r_foot_bone)
				_run_toe[i] = kids[0] if kids.size() > 0 else -1
			if _run_toe[0] >= 0:
				# the foot's rest slope, measured in the rig's own upright frame
				var to_rig := z.rig_root.global_transform.basis.orthonormalized().inverse() * gx.basis.orthonormalized()
				var seg := to_rig * (sk.get_bone_global_rest(_run_toe[0]).origin - sk.get_bone_global_rest(z.l_foot_bone).origin)
				if seg.length_squared() > 1e-8:
					_run_foot_a = asin(clampf(-seg.normalized().y, -1.0, 1.0))
					_run_foot_l = seg.length() * gx.basis.get_scale().x
		var vel := Vector3(z.velocity.x, 0.0, z.velocity.z)
		var face := z.global_transform.basis.z
		face.y = 0.0
		face = face.normalized() if face.length_squared() > 1e-6 else Vector3.FORWARD
		var fwd := vel / hv if hv > 0.3 else face
		var left := Vector3.UP.cross(face).normalized()
		var floor_y := z.global_position.y
		var hip_w := gx * sk.get_bone_global_pose(z.hips_bone).origin
		var center := Vector3(hip_w.x, floor_y, hip_w.z)
		var hip_j := gx * sk.get_bone_global_pose(z.l_upleg_bone).origin
		var knee_j := gx * sk.get_bone_global_pose(z.l_leg_bone).origin
		var thigh := hip_j.distance_to(knee_j)
		var leg := thigh + knee_j.distance_to(gx * sk.get_bone_global_pose(z.l_foot_bone).origin)
		var ank := thigh * 0.17
		var sc := z.rig_root.global_transform.basis.get_scale().x
		# low, driving sprint: the pelvis sits down into it (lower in a burst) and bobs, lowest at each mid-stance
		var drop_f := 0.10 + 0.03 * z._runner_burst_k
		var bob_f := 0.035
		var hip_h := hip_j.y - floor_y - ank - leg * (drop_f + 0.2 * bob_f)
		var half_max := sqrt(maxf(0.0, (leg * 0.95) * (leg * 0.95) - hip_h * hip_h))
		var stride := clampf(1.2 + 0.30 * hv, 1.6, 2.8) * sc
		if half_max > 0.08:
			stride = minf(stride, 2.0 * half_max / SPRINT_DUTY)
		var freq := hv / maxf(stride, 0.3)
		# feet planted before a gap in the ticks (culled, far LOD) or a teleport are stale: pick the cycle up afresh
		# (counted in frames, not wall time: one long hitch is not a gap)
		var now_f := Engine.get_process_frames()
		if now_f - _run_seen_f > 10:
			_run_ok = false
		_run_seen_f = now_f
		if _run_ok:
			for i in 2:
				if _run_down[i] and Vector2(_run_plant[i].x - center.x, _run_plant[i].z - center.z).length() > leg * 1.6:
					_run_ok = false
		if not _run_ok:
			# pick the cycle up with the foot the clip has lower already on the floor
			var lf := gx * sk.get_bone_global_pose(z.l_foot_bone).origin
			var rf := gx * sk.get_bone_global_pose(z.r_foot_bone).origin
			_run_ph = SPRINT_DUTY * 0.5 if lf.y <= rf.y else 0.5 + SPRINT_DUTY * 0.5
			for i in 2:
				var f := lf if i == 0 else rf
				_run_down[i] = false
				_run_lift[i] = Vector3(f.x, floor_y + ank, f.z)
				_run_plant[i] = _run_lift[i]
				_run_tgt[i] = f
			_run_ok = true
		else:
			_run_ph = fposmod(_run_ph + freq * d, 1.0)
		for i in 2:
			var ph_i := fposmod(_run_ph + 0.5 * float(i), 1.0)
			var lat := left * ((0.075 if i == 0 else -0.075) * sc)
			if ph_i < SPRINT_DUTY:
				if not _run_down[i]:
					# touchdown, ahead of the hips by half the ground the body will cover over this foot
					_run_down[i] = true
					_run_plant[i] = center + fwd * (stride * (SPRINT_DUTY * 0.5 - ph_i)) + lat + Vector3.UP * ank
					if _run_k >= 0.5:
						_stance_side = 1 if i == 0 else -1
						z._on_footfall(_stance_side, mv)
				var u := ph_i / SPRINT_DUTY
				# the heel peels up through the push-off, rolling over the ball of the foot
				var pitch := 0.55 * smoothstep(0.5, 1.0, u)
				_run_pitch[i] = pitch
				_run_tgt[i] = _run_plant[i] + Vector3.UP * (_run_foot_l * (sin(_run_foot_a + pitch) - sin(_run_foot_a)))
			else:
				if _run_down[i]:
					_run_down[i] = false
					_run_lift[i] = _run_tgt[i]
				var s := (ph_i - SPRINT_DUTY) / (1.0 - SPRINT_DUTY)
				var t_left := (1.0 - s) * (1.0 - SPRINT_DUTY) / maxf(freq, 0.1)
				var nxt := center + vel * t_left + fwd * (stride * SPRINT_DUTY * 0.5) + lat + Vector3.UP * ank
				var e := smoothstep(0.08, 0.92, s)
				var pt := _run_lift[i].lerp(nxt, e)
				# heel kick: the foot whips up behind first, then comes through low, reaching for the floor
				pt.y += (0.20 + 0.035 * hv) * sc * pow(sin(PI * pow(s, 0.7)), 1.2)
				_run_tgt[i] = pt
				_run_pitch[i] = lerpf(0.70, -0.10, smoothstep(0.15, 0.85, s))
		_run_st = cos(TAU * (_run_ph - SPRINT_DUTY * 0.5))
		x_drop += _run_k * (drop_f + bob_f * (0.5 + 0.5 * cos(2.0 * TAU * (_run_ph - SPRINT_DUTY * 0.5))))

	## Reaches both legs to the sprint's ankle targets (knees driving forward) and pitches each foot over its ball.
	## Under physics interpolation the body is drawn between its last two physics poses while the pose is solved against
	## the newest one, so a point pinned in world space (a planted sole, a planted palm) is drawn off its spot by up to a
	## tick of travel, by a different amount every frame once the display outruns the physics rate: a sprinting Runner's
	## planted sole shimmered 2-3 cm a frame (8 cm at worst). Maps where a point must be seen to where it is solved for.
	func _seen_to_solved(sk: Skeleton3D) -> Transform3D:
		if not sk.is_physics_interpolated_and_enabled():
			return Transform3D.IDENTITY
		return sk.global_transform * sk.get_global_transform_interpolated().affine_inverse()

	func _apply_sprint_legs(sk: Skeleton3D, sk_world_basis: Basis) -> void:
		var z := zombie
		var face := z.global_transform.basis.z
		face.y = 0.0
		if face.length_squared() < 1e-6:
			return
		face = face.normalized()
		var left := Vector3.UP.cross(face)
		var seen := _seen_to_solved(sk)
		for i in 2:
			var ft := z.l_foot_bone if i == 0 else z.r_foot_bone
			var out := 1.0 if i == 0 else -1.0
			# (the knee splays out over the foot and the toe turns out by the walk's own amounts; the sprint's are 0.12 / 0)
			var pole := face + left * (_leg_pole[i] * out) + Vector3.DOWN * 0.1
			_reach_limb(sk, sk_world_basis, z.l_upleg_bone if i == 0 else z.r_upleg_bone, z.l_leg_bone if i == 0 else z.r_leg_bone, ft, seen * _run_tgt[i], pole, _run_k)
			if _run_toe[i] >= 0:
				var a := _run_foot_a + _run_pitch[i]
				var fd := face.rotated(Vector3.UP, _foot_yaw[i] * out) if absf(_foot_yaw[i]) > 0.001 else face
				_aim_bone(sk, sk_world_basis, ft, _run_toe[i], fd * cos(a) + Vector3.DOWN * sin(a), _run_k)

	## The first child of each foot bone (the toe) and the foot's rest slope / length, looked up once.
	func _find_toes(sk: Skeleton3D) -> void:
		if _run_toe[0] != -2:
			return
		var z := zombie
		var gx := sk.global_transform
		for i in 2:
			var kids := sk.get_bone_children(z.l_foot_bone if i == 0 else z.r_foot_bone)
			_run_toe[i] = kids[0] if kids.size() > 0 else -1
		if _run_toe[0] >= 0:
			var to_rig := z.rig_root.global_transform.basis.orthonormalized().inverse() * gx.basis.orthonormalized()
			var seg := to_rig * (sk.get_bone_global_rest(_run_toe[0]).origin - sk.get_bone_global_rest(z.l_foot_bone).origin)
			if seg.length_squared() > 1e-8:
				_run_foot_a = asin(clampf(-seg.normalized().y, -1.0, 1.0))
				_run_foot_l = seg.length() * gx.basis.get_scale().x

	## How far the ankle rises when the foot pitches `p` toes-down about the ball of the foot (0 for a heel-first foot).
	func _toe_rise(p: float) -> float:
		return _run_foot_l * (sin(_run_foot_a + maxf(p, 0.0)) - sin(_run_foot_a))

	## Floor under a foot about to be planted: the visible tread on a staircase (it collides as a smooth ramp), else the
	## walkable floor straight below within a kerb's height of the body's own floor, else that floor.
	func _foot_ground(p: Vector3, floor_y: float) -> float:
		var tr := WorldBuilder.stair_tread_at(Vector3(p.x, floor_y + 0.25, p.z), 0.45, true)
		if not tr.is_empty() and absf(float(tr["top_y"]) - floor_y) < 0.55:
			return float(tr["top_y"])
		var z := zombie
		if not z.is_inside_tree():
			return floor_y
		var space := z.get_world_3d().direct_space_state
		if space == null:
			return floor_y
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, floor_y + 0.45, p.z), Vector3(p.x, floor_y - 0.45, p.z), 1))
		if hit.is_empty() or (hit["normal"] as Vector3).y < 0.45:
			return floor_y
		var gy := float((hit["position"] as Vector3).y)
		return gy if (gy < floor_y + 0.25 and gy > floor_y - 0.30) else floor_y

	## Where the hips will be drawn this pass. The pelvis layer pins the clip's sideways / fore-aft hip travel to nothing
	## whenever it sinks the pelvis (the tactical body's Zombie_Walk_Root carries the hips round its loop), and the walk
	## always sinks it, so the planted feet are laid out from the pinned hips, not the clip's.
	func _hips_pinned_w(sk: Skeleton3D) -> Vector3:
		var z := zombie
		var par := sk.get_bone_parent(z.hips_bone)
		var pg := sk.get_bone_global_pose(par) if par >= 0 else Transform3D.IDENTITY
		return sk.global_transform * (pg * Vector3(0.0, sk.get_bone_pose_position(z.hips_bone).y, 0.0))

	## Walkers and heavies. Every walk clip is a slow shamble (one stride per 2.6-4 s, ~0.3 m/s natively) played at 2-3 m/s,
	## so the planted boot slid along the floor at nearly the full body speed (a Patient's sole travelled ~3.4 m through one
	## "stance") and a heavy set a foot down less than once a second. Walking forward, the legs are the walk's own, on the
	## Runner's machinery: a cadence per build (a quick lurch for the shamblers, a slow wide stomp for the heavies), each
	## foot planted where it lands, ahead of the hips by its share of the ground the body covers over it, and never over
	## more ground than the legs span under the sunk hips (the lighter builds trade double support for a short loping flight
	## first, a heavy never leaves the ground; then the step shortens and the cadence rises). The broken-hip shamblers (and any lamed body) hurry off the bad leg and drag it through low with
	## the toe trailing, turned out; the heavies stomp flat-footed, knees out, sinking onto every boot. Writes the sprint's
	## ankle targets and flags (_apply_sprint_legs reaches the legs to them), the pelvis sink and a stance signal for the
	## weight-shift layers (+1 the left foot carrying the body).
	func _tick_walk(sk: Skeleton3D, d: float, hv: float, mv: float, moving: bool) -> void:
		var z := zombie
		_walk_on = true
		var legs_ok := z.l_upleg_bone >= 0 and z.r_upleg_bone >= 0 and z.l_leg_bone >= 0 and z.r_leg_bone >= 0 and z.l_foot_bone >= 0 \
				and z.r_foot_bone >= 0 and z.hips_bone >= 0 and z.rig_root != null and not z.dismembered.has("LEG_L") and not z.dismembered.has("LEG_R")
		var face := z.global_transform.basis.z
		face.y = 0.0
		face = face.normalized() if face.length_squared() > 1e-6 else Vector3.FORWARD
		var vel := Vector3(z.velocity.x, 0.0, z.velocity.z)
		var fwd := vel / hv if hv > 0.05 else face
		# Forward-ish only: side-stepping or backing off the clip keeps the legs (a cycle laid out along the travel would
		# cross the feet), as does a charge (a sprint, not a walk) and a stagger's reel (its own stumbling steps)
		var want := 1.0 if (legs_ok and moving and z.state == State.CHASE and hv > 0.40 and fwd.dot(face) > 0.30 and _reel <= 0.002) else 0.0
		_walk_engaged = want > 0.0
		_run_k = move_toward(_run_k, want, d * (4.5 if want > _run_k else 8.0))
		if _run_k <= 0.0 or not legs_ok:
			_run_k = 0.0
			_run_ok = false
			_walk_cad = 0.0
			return
		_find_toes(sk)
		# ---- The build's walk: steps / s at its own pace, share of the cycle a foot is down (wanted / least), pelvis sink
		# (leg lengths) and its extra sink at mid-stance, half track and swing clearance (x body scale), knee splay,
		# toe-out, heel strike / push-off pitch (rad), and how unevenly it favours one leg
		var sc := z.rig_root.global_transform.basis.get_scale().x
		var heavy := z._is_heavy()
		var cad := 2.5
		var duty := 0.52
		var duty_lo := 0.36
		var drop_f := 0.09
		var bob_f := 0.045
		var track := 0.090
		var clear := 0.075
		var splay := 0.14
		var toe_out := 0.07
		var strike := 0.12
		var peel := 0.42
		var peel_from := 0.55
		var bad := 0.0 # +1 the left leg is the bad one, -1 the right
		var ak := 0.0 # 0..1 how badly
		var shambler: bool = z.variant == Variant.TACTICAL_SOLDIER or z.variant == Variant.ASYLUM_PATIENT or z.variant == Variant.SPITTER
		if heavy:
			# heavy stomp: slow, wide, flat-footed, knees out; the biggest the slowest
			cad = 1.55 if (z.is_boss or z.variant == Variant.SIEGE_BRUTE) else (1.75 if z.variant == Variant.SHIELD_TROOPER else 1.65)
			duty = 0.60
			# (a heavy never leaves the ground: past its reach it steps quicker instead of bounding)
			duty_lo = 0.52
			drop_f = 0.13
			bob_f = 0.055
			track = 0.150
			clear = 0.10
			splay = 0.40
			toe_out = 0.20
			strike = 0.05
			peel = 0.30
			peel_from = 0.65
			bad = 1.0 if z._gait_asym >= 0.0 else -1.0
			ak = 0.25 * clampf(absf(z._gait_asym) / 0.38, 0.0, 1.0)
		elif z.variant == Variant.SCREAMER:
			# gaunt banshee: quick, light, up on the balls of the feet, narrow
			cad = 2.9
			duty = 0.46
			duty_lo = 0.33
			drop_f = 0.075
			bob_f = 0.035
			track = 0.075
			clear = 0.10
			splay = 0.10
			toe_out = 0.04
			strike = 0.08
			peel = 0.50
			peel_from = 0.45
		elif z.variant == Variant.EXPLODER:
			# swollen waddle: wide, toes out, rolling from boot to boot, feet barely clearing the floor
			cad = 2.7
			duty = 0.50
			duty_lo = 0.34
			drop_f = 0.09
			bob_f = 0.05
			track = 0.130
			clear = 0.060
			splay = 0.32
			toe_out = 0.30
			strike = 0.06
			peel = 0.34
			peel_from = 0.60
		if shambler or not heavy:
			bad = 1.0 if z._gait_asym >= 0.0 else -1.0
			ak = (0.45 + 0.55 * clampf(absf(z._gait_asym) / 0.38, 0.0, 1.0)) if shambler else 0.25 * clampf(absf(z._gait_asym) / 0.38, 0.0, 1.0)
		if z.crippled_side != 0:
			# a lamed leg is the bad leg, whatever the build
			bad = -float(z.crippled_side)
			ak = 1.0
			cad *= 0.85
		# ---- Geometry
		var gx := sk.global_transform
		var floor_y := z.global_position.y
		var hips_pin := _hips_pinned_w(sk)
		var hip_j := gx * sk.get_bone_global_pose(z.l_upleg_bone).origin
		var knee_j := gx * sk.get_bone_global_pose(z.l_leg_bone).origin
		var thigh := hip_j.distance_to(knee_j)
		var leg := thigh + knee_j.distance_to(gx * sk.get_bone_global_pose(z.l_foot_bone).origin)
		var ank := thigh * 0.17
		var hj := hip_j.y - floor_y
		var now_f := Engine.get_process_frames()
		if now_f - _run_seen_f > 10:
			_run_ok = false
		_run_seen_f = now_f
		if not _run_ok or _walk_hj < 0.0:
			_walk_hj = hj
		# (held at the top of the clip's own hip bob over the last couple of seconds: a stance must fit the highest hips)
		_walk_hj = maxf(hj, lerpf(_walk_hj, hj, 1.0 - exp(-d / 1.5)))
		var hip_h := _walk_hj - ank - leg * drop_f
		var reach_l := leg * 0.94
		# ahead of the hips a planted foot reaches as far as the leg spans; behind, the heel peeling up buys some more
		var front := sqrt(maxf(0.0, reach_l * reach_l - hip_h * hip_h))
		var hb := hip_h - _toe_rise(peel * 0.85)
		var back := sqrt(maxf(0.0, reach_l * reach_l - hb * hb))
		var span := (front + back) * 0.92
		var front_k := front / maxf(front + back, 0.01)
		# ---- Cadence and stride: the build's cadence at its own pace (slower when checked by a hit), then a stance never
		# spans more ground than the legs reach: first less double support / a short flight, then a shorter step
		var cad_now := cad * z._gait_rate * clampf(0.55 + 0.45 * hv / maxf(z.move_speed, 0.6), 0.55, 1.30)
		var stride := 2.0 * hv / maxf(cad_now, 0.3)
		var dk := 1.0 + 0.10 * ak # the good leg stays down longer than the base share
		var dt := duty
		if stride * dt * dk > span:
			dt = maxf(duty_lo, span / maxf(stride * dk, 0.01))
		if not _run_ok:
			_walk_stride = stride
			_walk_dt = dt
		var ease := 1.0 - exp(-d * 5.0)
		_walk_stride = lerpf(_walk_stride, stride, ease)
		_walk_dt = lerpf(_walk_dt, dt, ease)
		dt = _walk_dt
		stride = minf(_walk_stride, span / maxf(dt * dk, 0.05))
		var freq := hv / maxf(stride, 0.2)
		_walk_cad = 2.0 * freq
		# per leg: the good leg strikes at 0 and stays down longer; the bad one strikes late and is hurried off
		var off_r := 0.5 - 0.06 * ak * bad
		var lame_k := ak * absf(bad)
		var b_i := 0 if bad > 0.0 else 1
		var mv_k := d * 0.6
		for i in 2:
			var want_duty := dt * ((1.0 - 0.16 * lame_k) if i == b_i else (1.0 + 0.10 * lame_k))
			_walk_duty[i] = want_duty if not _run_ok else move_toward(_walk_duty[i], want_duty, mv_k)
		_walk_off[0] = 0.0
		_walk_off[1] = off_r if not _run_ok else move_toward(_walk_off[1], off_r, mv_k)
		# ---- Layout: along the travel from the pinned hips (the rig's lean included), each foot on its own line either
		# side of the line of travel
		var lat_dir := Vector3.UP.cross(fwd).normalized()
		var along := (hips_pin - z.global_position).dot(fwd)
		var center := Vector3(z.global_position.x, floor_y, z.global_position.z) + fwd * along
		if not _run_ok:
			# pick the cycle up with the foot the clip has lower mid-stance
			var lf := gx * sk.get_bone_global_pose(z.l_foot_bone).origin
			var rf := gx * sk.get_bone_global_pose(z.r_foot_bone).origin
			_run_ph = _walk_duty[0] * 0.5 if lf.y <= rf.y else fposmod(_walk_off[1] + _walk_duty[1] * 0.5, 1.0)
			for i in 2:
				var f := lf if i == 0 else rf
				_run_down[i] = false
				_run_plant[i] = Vector3(f.x, floor_y + ank, f.z)
				_run_lift[i] = _run_plant[i]
				_run_tgt[i] = f
				_run_pitch[i] = 0.0
				_walk_gp[i] = Vector3.INF
				_walk_load[i] = 0.0
			_run_ok = true
		else:
			_run_ph = fposmod(_run_ph + freq * d, 1.0)
		for i in 2:
			var is_bad := lame_k > 0.3 and i == b_i # dragged: the shamblers' broken hip, a lamed leg
			var lat := lat_dir * (track * sc * (1.0 if i == 0 else -1.0))
			_leg_pole[i] = splay + (0.20 * lame_k if is_bad else 0.0)
			_foot_yaw[i] = toe_out + (0.34 * lame_k if is_bad else 0.0)
			var dt_i := _walk_duty[i]
			var ph_i := fposmod(_run_ph - _walk_off[i], 1.0)
			var pk := peel * (0.55 if is_bad else 1.0)
			if ph_i < dt_i:
				if not _run_down[i]:
					# touchdown: ahead of the hips by this foot's share of the ground the body covers over it
					_run_down[i] = true
					var p := center + fwd * (stride * (dt_i * front_k - ph_i)) + lat
					_run_plant[i] = Vector3(p.x, _foot_ground(p, floor_y) + ank, p.z)
					_walk_gp[i] = Vector3.INF
					if _run_k >= 0.5:
						_stance_side = 1 if i == 0 else -1
						z._on_footfall(_stance_side, mv)
				var u := ph_i / dt_i
				# heel strike slapping down flat, then the heel peeling up over the ball through the push-off (a dragged
				# foot lands flat and barely pushes)
				var pitch := -(0.0 if is_bad else strike) * (1.0 - smoothstep(0.0, 0.16, u)) + pk * smoothstep(peel_from, 1.0, u)
				_run_pitch[i] = pitch
				_run_tgt[i] = _run_plant[i] + Vector3.UP * _toe_rise(pitch)
				_walk_load[i] = sin(PI * (pow(u, 0.75) if heavy else u))
			else:
				if _run_down[i]:
					_run_down[i] = false
					_run_lift[i] = _run_tgt[i]
				var s := clampf((ph_i - dt_i) / maxf(1.0 - dt_i, 0.05), 0.0, 1.0)
				var t_left := (1.0 - s) * (1.0 - dt_i) / maxf(freq, 0.05)
				var land := center + vel * t_left + fwd * (stride * dt_i * front_k) + lat
				if not _walk_gp[i].is_finite() or Vector2(land.x - _walk_gp[i].x, land.z - _walk_gp[i].z).length() > 0.12:
					_walk_gp[i] = land
					_walk_gy[i] = _foot_ground(land, floor_y)
				land.y = _walk_gy[i] + ank
				var base := _run_plant[i].lerp(land, smoothstep(0.0, 1.0, s))
				var pitch: float
				var lift: float
				if is_bad:
					# dragged through: toe trailing, scuffing the floor, brought flat only as it lands
					pitch = lerpf(pk, 0.62, smoothstep(0.0, 0.28, s))
					pitch = lerpf(pitch, 0.0, smoothstep(0.62, 1.0, s))
					lift = 0.012 * sc * sin(PI * s)
				else:
					pitch = lerpf(pk, -strike, smoothstep(0.0, 0.85, s))
					lift = clear * sc * pow(sin(PI * s), 0.8)
				_run_pitch[i] = pitch
				_run_tgt[i] = base + Vector3.UP * (_toe_rise(pitch) + lift)
				_walk_load[i] = 0.0
		_run_st = clampf(_walk_load[0] - _walk_load[1], -1.0, 1.0)
		# the pelvis sinks onto every planted leg (a heavy straight after the strike: the boot taking the weight)
		_walk_g = drop_f + bob_f * maxf(_walk_load[0], _walk_load[1])
		x_drop += _run_k * _walk_g
		if _walk_engaged:
			_walk_sink = lerpf(_walk_sink, _walk_g, 1.0 - exp(-d / 0.10))

	## The walk's sunk stance is let go slowly, not with its legs in an eighth of a second: a body that stops walking eases
	## up out of it (about a third of a second), and a heavy stays down on its braced knees right through a special, so the
	## blow drives its pelvis below the stance it walked in on. Applied as a crouch (the knees fold to match, so the clip's
	## feet stay on the floor) for the share of the pose the walk's legs no longer hold.
	func _ease_walk_sink(d: float) -> void:
		var z := zombie
		var st := z.state
		if not _walk_on or st == State.KNOCKDOWN or st == State.TRIPPED or st == State.LEAP or st == State.DEAD or st == State.DORMANT or st == State.SPAWNING:
			_walk_sink = 0.0
			return
		if not _walk_engaged and not (z._is_heavy() and st == State.SPECIAL):
			_walk_sink *= exp(-d / 0.35)
		if _walk_sink < 0.0005:
			_walk_sink = 0.0
			return
		_crouch(_walk_sink * (1.0 - _run_k))

	## Per-variant gait and approach layer for near, upright bodies. Reads which foot is down straight off the animated
	## pose (so it holds for every walk clip), counts footfalls, and writes the x_* accumulators.
	func _compose_locomotion(sk: Skeleton3D, d: float) -> void:
		var z := zombie
		var hv := Vector2(z.velocity.x, z.velocity.z).length()
		var mv := clampf(hv / maxf(z.move_speed, 0.4), 0.0, 1.2)
		if z.l_foot_bone >= 0 and z.r_foot_bone >= 0:
			var dy := (sk.global_transform.basis * (sk.get_bone_global_pose(z.r_foot_bone).origin - sk.get_bone_global_pose(z.l_foot_bone).origin)).y
			# Read about the centre of the clip's own swing, not the raw difference: the tactical body's Zombie_Walk_Root
			# (every heavy, the soldiers) holds the left ankle 0.0-0.12 m over the right the whole way round, so read raw the
			# weight never passed to the left boot. Each heavy got one footfall (one boot thud, one pelvis drop, one camera
			# kick) in its life, and the weight-shift, broken-hip and limp layers sat parked over one leg. The envelope relaxes
			# toward the running mean over a few strides, so a new clip re-centres it; the scale stays the old 0.09 m, so a
			# clip that was already centred (the patient body's) reads as it did.
			if not _dy_init:
				_dy_init = true
				_dy_mean = dy
				_dy_lo = dy
				_dy_hi = dy
			_dy_mean = lerpf(_dy_mean, dy, 1.0 - exp(-d / 3.0))
			var relax := 1.0 - exp(-d / 6.0)
			_dy_hi = maxf(dy, lerpf(_dy_hi, _dy_mean, relax))
			_dy_lo = minf(dy, lerpf(_dy_lo, _dy_mean, relax))
			var dyc := dy - (_dy_hi + _dy_lo) * 0.5
			var k_st := 1.0 - exp(-d * 16.0)
			_stance = lerpf(_stance, clampf(dyc / 0.09, -1.0, 1.0), k_st)
			# (footfalls count off the read normalised by the swing itself, so a clip with a short swing still crosses)
			_stance_ev = lerpf(_stance_ev, clampf(dyc / maxf((_dy_hi - _dy_lo) * 0.5, 0.06), -1.0, 1.0), k_st)
			if hv > 0.35 and _run_k < 0.5:
				if _stance_side <= 0 and _stance_ev > 0.40:
					_stance_side = 1
					z._on_footfall(1, mv)
				elif _stance_side >= 0 and _stance_ev < -0.40:
					_stance_side = -1
					z._on_footfall(-1, mv)
		var st := _stance
		var chasing := z.state == State.CHASE
		var moving := (chasing or z.state == State.CHARGE) and hv > 0.25
		if z.variant != Variant.RUNNER and z.variant != Variant.HELLHOUND:
			# Walkers and heavies walk on their own cadence, every boot planted where it lands; the weight-shift, broken-hip
			# and limp layers follow its feet instead of the clip's
			_tick_walk(sk, d, hv, mv, moving)
			if _run_k > 0.0:
				st = lerpf(st, _run_st, _run_k)
				_stance = st
		if z._is_heavy():
			if moving:
				# Every step is a transfer of a great deal of weight: the trunk loads over the planted boot, the shoulders
				# swing against it and the arms hang heavy and wide
				var m := minf(mv, 1.0)
				x_sp0 += Vector3(0.0, 0.0, 0.060 * st * m)
				x_sp1 += Vector3(0.02 * m, -0.05 * st * m, 0.045 * st * m)
				x_sp2 += Vector3(0.0, 0.07 * st * m, -0.03 * st * m)
				x_head += Vector3(0.0, -0.03 * st * m, -0.05 * st * m)
				x_arm_l += Vector3(0.12 * st * m, 0.0, -0.10 * m)
				x_arm_r += Vector3(-0.12 * st * m, 0.0, 0.10 * m)
		elif z.variant == Variant.RUNNER:
			# Flat out the legs run on their own cadence (the clip is a slow shamble) and the arms pump off the same cycle
			_tick_sprint(sk, d, hv, mv, moving)
			if _run_k > 0.0:
				st = lerpf(st, _run_st, _run_k)
			if moving:
				# Pumping elbows: upper arms dropped to the ribs and driven fore and aft against the legs, forearms cocked
				var pw := smoothstep(0.35, 0.85, clampf(hv / 3.6, 0.0, 1.3))
				var disarmed_l: bool = z.dismembered.has("ARM_L") or (z.disabled_arm_timer > 0.0 and z.disabled_arm_side < 0)
				var disarmed_r: bool = z.dismembered.has("ARM_R") or (z.disabled_arm_timer > 0.0 and z.disabled_arm_side > 0)
				if not disarmed_l:
					x_hang_l = 0.80 * pw
					x_arm_l += Vector3(-0.50 * st - 0.12, 0.0, -0.06) * pw
					x_fore_l += Vector3(-1.20 - 0.28 * st, 0.0, 0.0) * pw
				if not disarmed_r:
					x_hang_r = 0.80 * pw
					x_arm_r += Vector3(0.50 * st - 0.12, 0.0, 0.06) * pw
					x_fore_r += Vector3(-1.20 + 0.28 * st, 0.0, 0.0) * pw
				x_sp2 += Vector3(0.0, -0.11 * st * pw, 0.0)
				x_sp0 += Vector3(0.0, 0.06 * st * pw, 0.0)
				# In a burst the head weaves side to side on the hunched back, hunting for the gap
				var bk := z._runner_burst_k
				if bk > 0.01:
					_weave_ph = fmod(_weave_ph + d * TAU * 2.5, TAU)
					var wv := sin(_weave_ph) * bk
					x_neck += Vector3(0.0, 0.16 * wv, -0.10 * wv)
					x_head += Vector3(0.0, 0.13 * wv, -0.15 * wv)
					x_sp2 += Vector3(0.0, 0.0, 0.05 * wv)
		elif z.variant == Variant.TACTICAL_SOLDIER or z.variant == Variant.ASYLUM_PATIENT or z.variant == Variant.SPITTER:
			if moving and z.crippled_side == 0:
				# Broken-hip shamble: one hip (fixed per body) cannot carry it. The pelvis dumps onto that side every time
				# the leg is planted and the trunk lurches over it; then the leg is dragged through turned out, toe trailing.
				var bad := 1.0 if z._gait_asym >= 0.0 else -1.0
				var hipk := (0.45 + 0.55 * clampf(absf(z._gait_asym) / 0.38, 0.0, 1.0)) * minf(mv, 1.0)
				var on_bad := maxf(0.0, st * bad)
				var off_bad := maxf(0.0, -st * bad)
				x_pelvis += Vector3(0.0, 0.0, bad * 0.11 * hipk * on_bad)
				x_drop += 0.022 * hipk * on_bad
				x_sp1 += Vector3(0.05 * hipk * on_bad, 0.0, bad * 0.07 * hipk * on_bad)
				x_sp2 += Vector3(0.0, bad * 0.05 * hipk * off_bad, -bad * 0.05 * hipk * off_bad)
				x_head += Vector3(0.0, 0.0, bad * 0.05 * hipk)
				var drag := Vector3(0.12 * off_bad, bad * 0.20 * off_bad, 0.0) * hipk
				var dangle := Vector3(0.10 * hipk, 0.0, 0.0)
				if bad > 0.0:
					x_ul += drag
					x_arm_l += dangle
				else:
					x_ur += drag
					x_arm_r += dangle
		# Reaching for the prey: inside 3.5 m the arms come up and strain toward it, one leading, hands clawing the air
		var want := 0.0
		if chasing and z._prowl_on == false and z.target != null and is_instance_valid(z.target) \
				and (z.variant == Variant.TACTICAL_SOLDIER or z.variant == Variant.ASYLUM_PATIENT) and not z._is_heavy():
			var to := z.target.global_position - z.global_position
			if absf(to.y) < 1.6:
				to.y = 0.0
				want = 1.0 - smoothstep(1.7, 3.5, to.length())
		_reach = lerpf(_reach, want, 1.0 - exp(-d * (5.5 if want > _reach else 3.0)))
		if _reach < 0.004:
			_reach = 0.0
		# Prowling (stalking, unseen): a hunched, wary creep, knees bent and back bowed, shoulders up round the ears, the
		# head pushed out ahead and slowly scanning (still while it is held in a beam: the stare locks on the lamp)
		var prowl_want := 1.0 if (z._prowl_on and chasing and not z._is_heavy() and z.variant != Variant.HELLHOUND) else 0.0
		_prowl_k = move_toward(_prowl_k, prowl_want, d * 2.5)
		if _prowl_k > 0.002:
			var pk := _prowl_k * (0.60 + 0.40 * clampf(hv / 0.6, 0.0, 1.0))
			_scan_ph = fmod(_scan_ph + d * 0.85, TAU)
			var scan := sin(_scan_ph + z._twitch_seed) * (0.0 if z._prowl_hold else 1.0)
			x_sp1 += Vector3(0.14 * pk, 0.0, 0.0)
			x_sp2 += Vector3(0.12 * pk, 0.0, 0.0)
			x_neck += Vector3(0.10 * pk, 0.16 * scan * pk, 0.0)
			x_head += Vector3(-0.30 * pk, 0.10 * scan * pk, 0.0)
			x_sh_l += Vector3(0.0, -0.10 * pk, -0.12 * pk)
			x_sh_r += Vector3(0.0, 0.10 * pk, 0.12 * pk)
			x_hang_l = maxf(x_hang_l, 0.60 * pk)
			x_hang_r = maxf(x_hang_r, 0.60 * pk)
			x_arm_l += Vector3(-0.25 * pk, 0.0, 0.0)
			x_arm_r += Vector3(-0.25 * pk, 0.0, 0.0)
			x_fore_l += Vector3(-0.45 * pk, 0.0, 0.0)
			x_fore_r += Vector3(-0.45 * pk, 0.0, 0.0)
			_crouch(0.070 * pk)
		# Creeping along a wall within reach of the near shoulder: the trunk leans in to it and that hand trails along it
		# (laid on it by _apply_wall_trail after the arm pass)
		var wall_want := 0.0
		if _prowl_k > 0.5 and z._prowl_wall_side != 0.0 and hv > 0.15:
			if _wall_side_used != z._prowl_wall_side and _wall_k > 0.02:
				wall_want = 0.0 # changing walls: let go of the old one first
			else:
				_wall_side_used = z._prowl_wall_side
				var left := _wall_side_used > 0.0
				var ab := z.l_arm_bone if left else z.r_arm_bone
				var fb := z.l_forearm_bone if left else z.r_forearm_bone
				var hb := z.l_hand_bone if left else z.r_hand_bone
				if ab >= 0 and fb >= 0 and hb >= 0 and not z.dismembered.has("ARM_L" if left else "ARM_R"):
					var gx := sk.global_transform
					var sh := gx * sk.get_bone_global_pose(ab).origin
					var el := gx * sk.get_bone_global_pose(fb).origin
					var arm_len := sh.distance_to(el) + el.distance_to(gx * sk.get_bone_global_pose(hb).origin)
					var gap := (sh - z._prowl_wall_pt).dot(z._prowl_wall_n)
					wall_want = (1.0 - smoothstep(0.70 * arm_len, 0.82 * arm_len, gap)) * smoothstep(0.08 * arm_len, 0.16 * arm_len, gap)
		_wall_k = move_toward(_wall_k, wall_want, d * 3.0)
		if _wall_k > 0.002:
			var ws := _wall_side_used * _wall_k
			x_sp1 += Vector3(0.0, 0.0, 0.06 * ws)
			x_sp2 += Vector3(0.0, 0.0, 0.04 * ws)
			x_head += Vector3(0.0, -0.10 * ws, -0.06 * ws)

	## A prowler's hand laid on the wall it creeps along: the wrist just off the wall a little ahead of the shoulder at
	## chest height, sliding to and fro with the walk, elbow down and back, fingers spread along the wall. Two-bone reach
	## in world space, so it stays on the wall whatever the walk cycle does with the arm.
	func _apply_wall_trail(sk: Skeleton3D, rig_basis: Basis, sk_world_basis: Basis, w: float) -> void:
		var z := zombie
		var left := _wall_side_used > 0.0
		if z.dismembered.has("ARM_L" if left else "ARM_R") or (z.disabled_arm_timer > 0.0 and (z.disabled_arm_side < 0) == left):
			return
		var arm := z.l_arm_bone if left else z.r_arm_bone
		var fore := z.l_forearm_bone if left else z.r_forearm_bone
		var hand := z.l_hand_bone if left else z.r_hand_bone
		if arm < 0 or fore < 0 or hand < 0:
			return
		var gx := sk.global_transform
		var sh := gx * sk.get_bone_global_pose(arm).origin
		var el := gx * sk.get_bone_global_pose(fore).origin
		var arm_len := sh.distance_to(el) + el.distance_to(gx * sk.get_bone_global_pose(hand).origin)
		var n := z._prowl_wall_n
		var fwd := rig_basis.z.normalized()
		fwd -= n * fwd.dot(n)
		if fwd.length_squared() < 1e-4:
			return
		fwd = fwd.normalized()
		var gap := (sh - z._prowl_wall_pt).dot(n)
		var slide := sin(z.anim_phase) * 0.10 * arm_len
		var wrist := sh - n * (gap - 0.06 * arm_len) + fwd * (0.25 * arm_len + slide) + Vector3.DOWN * (0.35 * arm_len)
		_reach_limb(sk, sk_world_basis, arm, fore, hand, wrist, Vector3.DOWN * 0.8 - fwd * 0.5 + n * 0.25, w)
		var finger := _wall_finger(sk, hand, left)
		if finger >= 0:
			_aim_bone(sk, sk_world_basis, hand, finger, fwd * 0.75 + Vector3.UP * 0.5 - n * 0.18, w)

	## The left palm a staged get-up pushes off (ZombieAI._palm_pin_weight): the wrist held on its spot by two-bone reach,
	## the elbow kept on the side the pose has it, the hand laid flat along the floor. Done last, so nothing layered on the
	## get-up (twitch springs, the shaped bodies' trunk) can slide it.
	func _apply_palm_pin(sk: Skeleton3D, sk_world_basis: Basis, w: float) -> void:
		var z := zombie
		if z.l_arm_bone < 0 or z.l_forearm_bone < 0 or z.l_hand_bone < 0:
			return
		var gx := sk.global_transform
		var sh := gx * sk.get_bone_global_pose(z.l_arm_bone).origin
		var el := gx * sk.get_bone_global_pose(z.l_forearm_bone).origin
		var wr := gx * sk.get_bone_global_pose(z.l_hand_bone).origin
		_reach_limb(sk, sk_world_basis, z.l_arm_bone, z.l_forearm_bone, z.l_hand_bone, _seen_to_solved(sk) * z._palm_anchor, el - (sh + wr) * 0.5, w)
		var finger := _wall_finger(sk, z.l_hand_bone, true)
		if finger >= 0:
			var seg := sk_world_basis * (sk.get_bone_global_pose(finger).origin - sk.get_bone_global_pose(z.l_hand_bone).origin)
			seg.y = 0.0
			if seg.length_squared() > 1e-8:
				_aim_bone(sk, sk_world_basis, z.l_hand_bone, finger, seg.normalized() + Vector3.UP * 0.07, w)

	## The middle finger's root under `hand` (cached per side): aims the hand flat along a wall.
	func _wall_finger(sk: Skeleton3D, hand: int, left: bool) -> int:
		var cached := _wall_finger_l if left else _wall_finger_r
		if cached != -2:
			return cached
		var pick := -1
		var kids := sk.get_bone_children(hand)
		for c in kids:
			if sk.get_bone_name(c).to_lower().contains("middle"):
				pick = c
				break
		if pick < 0 and kids.size() > 0:
			pick = kids[kids.size() / 2]
		if left:
			_wall_finger_l = pick
		else:
			_wall_finger_r = pick
		return pick

	## Arms straining for the prey (after the spine pass, under the additive arm layer).
	func _apply_reach(sk: Skeleton3D, rig_basis: Basis, sk_world_basis: Basis) -> void:
		var z := zombie
		if z.target == null or not is_instance_valid(z.target):
			return
		var t := float(Time.get_ticks_msec()) * 0.001 + z._twitch_seed
		var aim := z.target.global_position + Vector3(0.0, 1.22, 0.0)
		var gx := sk.global_transform
		var up := rig_basis.y.normalized()
		for side_i in 2:
			var left := side_i == 0
			if z.dismembered.has("ARM_L" if left else "ARM_R"):
				continue
			if z.disabled_arm_timer > 0.0 and (z.disabled_arm_side < 0) == left:
				continue
			var arm := z.l_arm_bone if left else z.r_arm_bone
			var fore := z.l_forearm_bone if left else z.r_forearm_bone
			var hand := z.l_hand_bone if left else z.r_hand_bone
			if arm < 0 or fore < 0:
				continue
			# one arm leads, the other trails and grabs: the lead swaps on a slow, uneven clock
			var lead := 0.5 + 0.5 * sin(t * 2.3 + (0.0 if left else PI) + z._gait_asym * 4.0)
			var w := _reach * (0.50 + 0.34 * lead)
			var dir := (aim - gx * sk.get_bone_global_pose(arm).origin).normalized()
			var claw := sin(t * 7.3 + (1.7 if left else 0.0)) * 0.06
			_aim_bone(sk, sk_world_basis, arm, fore, dir + up * (0.08 + claw), w)
			if hand >= 0:
				_aim_bone(sk, sk_world_basis, fore, hand, dir - up * (0.10 - claw), w * 0.85)

	## One-shot secondary motion on attack phase changes: the body loads into the wind-up, and the strike releases with
	## a whip through the spine and the swinging arm (springs, so it settles organically into the authored pose)
	func _on_state_enter(st: int) -> void:
		var z := zombie
		if st == State.STAGGER:
			_stag_age = 0.0
			_stag_len = z.state_timer
		if st == State.RECOVER:
			# What the body is recovering FROM shapes the recovery (see the RECOVER pose): a two-fisted slam, a cleaver
			# buried in the floor and a missed pounce each ring through it differently
			_recoil_from = _last_special if _last_state == State.SPECIAL else ("leap" if _last_state == State.LEAP else "")
			_recoil_t = maxf(z.state_timer, 0.05)
			match _recoil_from:
				"slam", "siege_pound":
					add_pelvis_drop(-2.6)
					add_spring_impulse(z.head_bone, Vector3(7.0, 0.0, 0.0))
				"cleave_chop_hit":
					add_pelvis_drop(-1.8)
					add_spring_impulse(z.head_bone, Vector3(5.0, 0.0, 0.0))
					add_spring_impulse(z.r_forearm_bone, Vector3(4.0, 0.0, 0.0))
				"cleave_sweep_hit":
					add_spring_impulse(z.head_bone, Vector3(0.0, 5.0, 0.0))
					add_spring_impulse(z.l_arm_bone, Vector3(-3.0, 0.0, -5.0))
				"spit":
					add_spring_impulse(z.head_bone, Vector3(-6.0, 0.0, 0.0))
					add_spring_impulse(z.spine2_bone, Vector3(-3.0, 0.0, 0.0))
		elif st != State.RECOVER and _recoil_from != "":
			_recoil_from = ""
		if z.is_crawler or z.attack_kind != "swipe":
			return
		var s := float(z.attack_side)
		var heavy := 0.75 if z._is_heavy() else 1.0
		if st == State.WINDUP:
			add_pelvis_drop(-0.75 * heavy)
			add_spring_impulse(z.spine2_bone, Vector3(-1.6, -2.2 * s, 0.0) * heavy)
		elif st == State.STRIKE:
			add_pelvis_drop(-0.55 * heavy)
			add_spring_impulse(z.spine2_bone, Vector3(3.2, 6.0 * s, 0.0) * heavy)
			add_spring_impulse(z.spine1_bone, Vector3(1.8, 3.0 * s, 0.0) * heavy)
			add_spring_impulse(z.head_bone, Vector3(2.4, -2.0 * s, 0.0) * heavy)
			var arm := z.r_arm_bone if s > 0.0 else z.l_arm_bone
			add_spring_impulse(arm, Vector3(6.5, 2.5 * s, -3.0 * s) * heavy)

	## Organic idle layer for near bodies: head tracks the player with lag, a per-entity resting neck cant drifts, and
	## involuntary spasms fire on a random clock through the existing bone springs. Writes _u_head / _u_neck.
	func _uncanny_head(sk: Skeleton3D, rig_basis: Basis, d: float) -> void:
		var z := zombie
		var want := Vector2.ZERO
		if z.target and is_instance_valid(z.target):
			var head_w := sk.global_transform * sk.get_bone_global_pose(z.head_bone).origin
			var to_t := (z.target.global_position + Vector3(0.0, 1.45, 0.0)) - head_w
			if to_t.length_squared() < 256.0:
				var loc := rig_basis.inverse() * to_t
				want.x = clampf(atan2(loc.x, loc.z), -0.55, 0.55)
				want.y = clampf(-atan2(loc.y, Vector2(loc.x, loc.z).length()), -0.32, 0.28)
		var feral: bool = z.variant == Variant.RUNNER
		# Caught in the player's torch beam the basic infected fix on the lamp: the stare locks and the head starts
		# tipping over in slow, broken jerks (see the held tilt below)
		var lit := false
		if not feral and z.target is PlayerBodycam:
			var pl := z.target as PlayerBodycam
			if pl.flashlight_on and is_instance_valid(pl.flashlight):
				var from_lamp := sk.global_transform * sk.get_bone_global_pose(z.head_bone).origin - pl.flashlight.global_position
				var dl := from_lamp.length()
				lit = dl > 0.2 and dl < 16.0 and (-pl.flashlight.global_transform.basis.z).dot(from_lamp / dl) > 0.90
		# (a prowler caught in a beam holds its stare just as hard)
		var lock := 1.0 if (z.state == State.WINDUP or feral or z._prowl_hold or lit) else 0.62
		# The Runner snaps its head onto the prey (fast, bird-like tracking) and ticks with constant nervous jerks
		_look = _look.lerp(want * lock, 1.0 - exp(-d * (9.0 if z.state == State.WINDUP else (11.0 if feral else 4.5))))
		z._twitch_cd -= d
		if z._twitch_cd <= 0.0:
			z._twitch_cd = randf_range(0.35, 1.3) if feral else randf_range(1.4, 5.2)
			if z.state == State.CHASE:
				var tw := Vector3(randf_range(-2.4, 1.4), randf_range(-4.6, 4.6), randf_range(-3.6, 3.6)) * (1.35 if feral else 1.0)
				add_spring_impulse(z.head_bone, tw)
				add_spring_impulse(z.neck_bone, tw * 0.45)
				if randf() < 0.3:
					add_spring_impulse(z.l_shoulder_bone if randf() < 0.5 else z.r_shoulder_bone, Vector3(-5.0, 0.0, randf_range(-4.0, 4.0)))
		var t := float(Time.get_ticks_msec()) * 0.001
		var cant := z._neck_cant + sin(t * 0.41 + z._twitch_seed) * 0.035 + sin(t * 1.13 + z._twitch_seed * 2.0) * 0.015
		if feral:
			# The head snaps over onto one shoulder and hangs there a moment, listening, before it jerks back
			_cock_t -= d
			if _cock_t <= 0.0:
				if absf(_cock_to) > 0.01:
					_cock_to = 0.0
					_cock_t = randf_range(1.1, 3.4)
				else:
					_cock_to = randf_range(0.20, 0.36) * (1.0 if randf() < 0.5 else -1.0)
					_cock_t = randf_range(0.22, 0.7)
			_cock = lerpf(_cock, _cock_to, 1.0 - exp(-d * 22.0))
			cant += _cock
		elif z.variant == Variant.TACTICAL_SOLDIER or z.variant == Variant.ASYLUM_PATIENT:
			# The basic infected: the head drops onto one shoulder and hangs, then jerks to a new angle. Slow and rare in the
			# dark; in the beam it does not stop, each tilt further than a living neck would go.
			if lit and not _beam_lit:
				_cock_t = minf(_cock_t, randf_range(0.10, 0.45)) # the beam finds it: the first tilt comes at once
			_cock_t -= d
			if _cock_t <= 0.0:
				if lit:
					var side := -signf(_cock_to) if absf(_cock_to) > 0.02 else (1.0 if randf() < 0.5 else -1.0)
					_cock_to = randf_range(0.20, 0.44) * (side if randf() < 0.7 else -side)
					_cock_t = randf_range(0.45, 1.5)
				elif absf(_cock_to) > 0.01:
					_cock_to = 0.0
					_cock_t = randf_range(2.6, 6.5)
				else:
					_cock_to = randf_range(0.10, 0.24) * (1.0 if randf() < 0.5 else -1.0)
					_cock_t = randf_range(0.9, 2.4)
			# a creak, not the Runner's snap: it gets there in a fifth of a second, in two uneven halves
			var rate := 11.0 if absf(_cock_to - _cock) > 0.12 else 5.0
			_cock = lerpf(_cock, _cock_to, 1.0 - exp(-d * rate))
			cant += _cock
		_beam_lit = lit
		_u_head = Vector3(_look.y * 0.55, _look.x * 0.62, cant)
		_u_neck = Vector3(_look.y * 0.25, _look.x * 0.34, cant * 0.4)

	func _rotate_bone_char(sk: Skeleton3D, rig_basis: Basis, sk_world_basis: Basis, bone_idx: int, angles: Vector3) -> void:
		if bone_idx < 0 or angles.length_squared() < 1e-6:
			return
		var parent_idx := sk.get_bone_parent(bone_idx)
		var p_world_basis: Basis
		if parent_idx >= 0:
			p_world_basis = (sk_world_basis * sk.get_bone_global_pose(parent_idx).basis).orthonormalized()
		else:
			p_world_basis = sk_world_basis
		var inv_p := p_world_basis.inverse()

		var delta_q := Quaternion.IDENTITY
		if absf(angles.x) > 0.0005:
			var ax := (inv_p * (rig_basis * Vector3.RIGHT)).normalized()
			delta_q = Quaternion(ax, angles.x) * delta_q
		if absf(angles.y) > 0.0005:
			var ay := (inv_p * (rig_basis * Vector3.UP)).normalized()
			delta_q = Quaternion(ay, angles.y) * delta_q
		if absf(angles.z) > 0.0005:
			var az := (inv_p * (rig_basis * Vector3.FORWARD)).normalized()
			delta_q = Quaternion(az, angles.z) * delta_q
		sk.set_bone_pose_rotation(bone_idx, delta_q * sk.get_bone_pose_rotation(bone_idx))

	## Swing `bone` (shortest arc, in its parent's space) so the bone -> `child` segment points along `dir_w` (world).
	func _aim_bone(sk: Skeleton3D, sk_world_basis: Basis, bone: int, child: int, dir_w: Vector3, w: float) -> void:
		if bone < 0 or child < 0 or w <= 0.001:
			return
		var seg := sk_world_basis * (sk.get_bone_global_pose(child).origin - sk.get_bone_global_pose(bone).origin)
		if seg.length_squared() < 1e-8 or dir_w.length_squared() < 1e-8:
			return
		var from_d := seg.normalized()
		var to_d := dir_w.normalized()
		if from_d.dot(to_d) > 0.9999:
			return
		var q_w := Quaternion.IDENTITY.slerp(Quaternion(from_d, to_d), clampf(w, 0.0, 1.0))
		var parent_idx := sk.get_bone_parent(bone)
		var p_world := (sk_world_basis * sk.get_bone_global_pose(parent_idx).basis).orthonormalized() if parent_idx >= 0 else sk_world_basis
		var q_p := Quaternion((p_world.inverse() * Basis(q_w) * p_world).orthonormalized())
		sk.set_bone_pose_rotation(bone, q_p * sk.get_bone_pose_rotation(bone))

	## Upper arm hanging at the side (slightly out from the shoulder and a touch forward), forearm straight under it.
	func _hang_arm(sk: Skeleton3D, rig_basis: Basis, sk_world_basis: Basis, arm: int, fore: int, hand: int, w: float) -> void:
		if arm < 0 or fore < 0:
			return
		var up := rig_basis.y.normalized()
		var fwd := rig_basis.z.normalized() # the rig faces +Z
		var out := sk_world_basis * (sk.get_bone_global_pose(arm).origin - sk.get_bone_global_pose(maxi(zombie.spine2_bone, 0)).origin)
		out -= up * out.dot(up)
		out -= fwd * out.dot(fwd)
		out = out.normalized() if out.length_squared() > 1e-8 else Vector3.ZERO
		_aim_bone(sk, sk_world_basis, arm, fore, -up + out * 0.16 + fwd * 0.10, w)
		if hand >= 0:
			var upper := sk_world_basis * (sk.get_bone_global_pose(fore).origin - sk.get_bone_global_pose(arm).origin)
			_aim_bone(sk, sk_world_basis, fore, hand, upper, w * 0.9)

	func _process_modification_with_delta(delta: float) -> void:
		if not _bones_ready or zombie == null or zombie.dead:
			return
		var is_shocked := zombie._shock_blend > 0.002
		var sk := get_skeleton()
		if sk == null:
			return
		if zombie.variant == Variant.EXPLODER or zombie.variant == Variant.RUNNER:
			_apply_body_shape(sk, clampf(delta, 0.0, 0.05))
		# Deterministic (contact-sheet) poses still take the electrocution layer so a frozen convulsion can be captured
		if zombie.deterministic_pose and not is_shocked:
			return
		var st_now := int(zombie.state)
		if st_now != _last_state:
			if not zombie.deterministic_pose:
				_on_state_enter(st_now)
			_last_state = st_now

		var kn := maxf(zombie._kneel_amt, zombie._shock_kneel)
		var uncanny: bool = not zombie.deterministic_pose and zombie._lod_level == 0 and not zombie.is_crawler and zombie.head_bone >= 0 and zombie.neck_bone >= 0 \
				and (zombie.state == State.CHASE or zombie.state == State.WINDUP or zombie.state == State.STRIKE or zombie.state == State.RECOVER)
		var has_springs := not _spring_vel.is_empty() or not _spring_rot.is_empty() or absf(_pelvis_spring_y) > 0.002 or absf(_pelvis_vel_y) > 0.01
		var is_attack := zombie.state == State.WINDUP or zombie.state == State.STRIKE or zombie.state == State.RECOVER or zombie.state == State.SPECIAL or zombie.state == State.GRAB or zombie.state == State.CHARGE or zombie.state == State.LEAP or zombie.state == State.KNOCKDOWN or (zombie.state == State.STAGGER and zombie.parry_vulnerable > 0.0)
		var is_burning := zombie.burn_timer > 0.0
		var has_limp := zombie.crippled_side != 0 or zombie.disabled_arm_timer > 0.0 or zombie.is_crawler
		var has_dismember := not zombie.dismembered.is_empty()
		var has_heavy_pose := kn > 0.001 or zombie._vent_timer > 0.0 or zombie._armor_flinch > 0.001
		var has_guard: bool = zombie.variant == Variant.SHIELD_TROOPER and zombie._shield_guard > 0.01
		var has_react := _reactions_live()
		# Gait and approach layer: near, upright, on its feet and not still getting up out of a sleeping pose
		var loco: bool = not zombie.deterministic_pose and zombie._lod_level == 0 and not zombie.is_crawler and zombie._rise_t < 0.0 \
				and zombie.l_foot_bone >= 0 and (uncanny or zombie.state == State.CHARGE)
		# (a stagger with no hit behind it, e.g. a boss's weak point bursting or a heavy slammed into a wall, still reels)
		var reeling := _reel > 0.002 or (not zombie.deterministic_pose and (zombie.state == State.STAGGER or zombie.state == State.TRIPPED))
		if not has_springs and not is_attack and not is_burning and not has_limp and not has_dismember and not has_heavy_pose and not is_shocked and not has_guard and not uncanny \
				and not has_react and not loco and _reach <= 0.0 and not reeling:
			_last_special = ""
			_run_k = 0.0
			_run_ok = false
			_walk_sink = 0.0
			if zombie.variant == Variant.EXPLODER or zombie.variant == Variant.RUNNER:
				_hold_limb_lengths(sk)
			return
		_compose_shock(zombie)

		var d := clampf(delta, 0.0001, 0.05)
		_clear_extra()
		_walk_engaged = false
		if loco:
			_compose_locomotion(sk, d)
		else:
			_prowl_k = 0.0
			_wall_k = 0.0
			# off its feet or out of the gait (a hit, the pounce): the sprint legs let go over a tenth of a second, the
			# planted foot staying where it was (a walk's pelvis sink going with them)
			_run_k = move_toward(_run_k, 0.0, d * 10.0)
			if _run_k <= 0.0:
				_run_ok = false
			elif _walk_on:
				x_drop += _run_k * _walk_g
			if _reach > 0.0:
				_reach = maxf(0.0, _reach - d * 4.0)
		_ease_walk_sink(d)
		if has_react:
			_step_fast(d)
			_compose_flinch(d)
		if is_burning and not zombie.deterministic_pose:
			# Every lick of flame jolts through the body on top of the flailing
			_burn_jolt_t -= d
			if _burn_jolt_t <= 0.0:
				_burn_jolt_t = randf_range(0.14, 0.32)
				pain_jolt(0.55 + 0.45 * zombie._burn_flail)

		# Distance LOD: far bodies integrate their secondary springs every other frame (double step); the stored rotation is
		# still applied every frame, so nothing pops
		var spring_step := has_springs
		if has_springs and zombie._lod_level >= 1:
			spring_step = (Engine.get_process_frames() + zombie._nav_ray_tick) % 2 == 0
			d = minf(d * 2.0, 0.066)
		if spring_step:
			var k_stiff := 320.0
			var k_damp := 14.5
			var to_erase: Array[int] = []
			for b_key in _spring_vel.keys():
				var b: int = b_key
				var pos_v: Vector3 = _spring_rot.get(b, Vector3.ZERO)
				var vel_v: Vector3 = _spring_vel[b]
				var acc := -k_stiff * pos_v - k_damp * vel_v
				vel_v += acc * d
				pos_v += vel_v * d
				pos_v = Vector3(
					clampf(pos_v.x, -0.95, 0.95),
					clampf(pos_v.y, -0.95, 0.95),
					clampf(pos_v.z, -0.95, 0.95)
				)
				if pos_v.length_squared() < 1e-5 and vel_v.length_squared() < 1e-4:
					to_erase.append(b)
				else:
					_spring_rot[b] = pos_v
					_spring_vel[b] = vel_v
			for eb in to_erase:
				_spring_rot.erase(eb)
				_spring_vel.erase(eb)

			var p_acc := -220.0 * _pelvis_spring_y - 16.0 * _pelvis_vel_y
			_pelvis_vel_y += p_acc * d
			_pelvis_spring_y = clampf(_pelvis_spring_y + _pelvis_vel_y * d, -0.28, 0.12)

		var atk_spine := Vector3.ZERO
		var atk_arm_r := Vector3.ZERO
		var atk_arm_l := Vector3.ZERO
		var atk_fore_r := Vector3.ZERO
		var atk_fore_l := Vector3.ZERO
		var atk_head := Vector3.ZERO
		var clutch_w := 0.0 # hands clamped to the temples (Screamer)

		if zombie.state == State.SPECIAL and zombie._special != "":
			_last_special = zombie._special
		if zombie.state == State.STAGGER and zombie.parry_vulnerable > 0.0:
			# Parried: the blow is knocked aside, arms flung wide open, chest out and head thrown back, reeling
			var pv := clampf(zombie.parry_vulnerable / 1.9, 0.0, 1.0)
			var open := smoothstep(0.0, 0.12, 1.0 - pv) * smoothstep(0.0, 0.25, pv)
			var reel := sin(zombie.parry_vulnerable * 7.5) * 0.05
			atk_spine = Vector3(-0.38 * open + reel, 0.0, 0.0)
			atk_head = Vector3(-0.42 * open, reel * 2.0, 0.0)
			atk_arm_r = Vector3(0.30 * open, -1.05 * open, 0.30 * open)
			atk_arm_l = Vector3(0.30 * open, 1.05 * open, -0.30 * open)
			atk_fore_r = Vector3(-0.25 * open, 0.0, 0.0)
			atk_fore_l = Vector3(-0.25 * open, 0.0, 0.0)
		elif zombie.state == State.WINDUP and zombie.attack_kind == "grab":
			# Two-handed grab telegraph: both arms come up and open wide before the lunge
			var wg := sin(clampf(1.0 - zombie.state_timer / maxf(zombie._windup_dur * 1.25, 0.01), 0.0, 1.0) * PI * 0.5)
			atk_spine = Vector3(-0.16 * wg, 0.0, 0.0)
			atk_arm_r = Vector3(-0.22 * wg, -0.80 * wg, 0.20 * wg)
			atk_arm_l = Vector3(-0.22 * wg, 0.80 * wg, -0.20 * wg)
			atk_head = Vector3(0.20 * wg, 0.0, 0.0)
		elif zombie.state == State.STRIKE and zombie.attack_kind == "grab":
			var sg := smoothstep(0.0, 0.7, clampf(1.0 - zombie.state_timer / maxf(zombie._strike_dur, 0.01), 0.0, 1.0))
			atk_spine = Vector3(0.36 * sg, 0.0, 0.0)
			atk_arm_r = Vector3(-0.30, lerpf(-0.80, 0.22, sg), 0.20)
			atk_arm_l = Vector3(-0.30, lerpf(0.80, -0.22, sg), -0.20)
		elif zombie.state == State.GRAB:
			# Clamped on: arms locked forward, head snapping in on each bite
			var bite := maxf(0.0, sin(zombie._grab_time * 8.1))
			atk_spine = Vector3(0.30 + 0.10 * bite, 0.0, 0.0)
			atk_arm_r = Vector3(-0.28, 0.24, 0.16)
			atk_arm_l = Vector3(-0.28, -0.24, -0.16)
			atk_fore_r = Vector3(-0.45, 0.0, 0.0)
			atk_fore_l = Vector3(-0.45, 0.0, 0.0)
			atk_head = Vector3(0.42 * bite, sin(zombie._grab_time * 13.0) * 0.16, 0.0)
		elif zombie.state == State.SPECIAL:
			var su := clampf(1.0 - zombie.state_timer / maxf(zombie._special_dur, 0.01), 0.0, 1.0)
			var se := sin(su * PI * 0.5)
			match zombie._special:
				"slam":
					# Both fists hauled out wide and up overhead, hanging there trembling for a beat, then driven into the floor
					# in the last 15% with the knees folding under the blow
					var drop := smoothstep(0.84, 1.0, su)
					var wide := sin(clampf(su / 0.84, 0.0, 1.0) * PI) * (1.0 - drop) # the arc out to the sides on the way up
					var strain := sin(su * 52.0) * 0.022 * smoothstep(0.50, 0.84, su) * (1.0 - drop)
					atk_spine = Vector3(lerpf(-0.46 * se, 0.60, drop) + strain, 0.0, 0.0)
					atk_arm_r = Vector3(lerpf(-2.65 * se, -0.55, drop) + strain, -0.10 - 0.55 * wide, 0.12 + 0.20 * wide)
					atk_arm_l = Vector3(lerpf(-2.65 * se, -0.55, drop) + strain, 0.10 + 0.55 * wide, -0.12 - 0.20 * wide)
					atk_fore_r = Vector3(-0.40 * se * (1.0 - drop), 0.0, 0.0)
					atk_fore_l = Vector3(-0.40 * se * (1.0 - drop), 0.0, 0.0)
					atk_head = Vector3(-0.30 * se * (1.0 - drop) + 0.18 * drop, 0.0, 0.0)
					_crouch(0.035 * se * (1.0 - drop) + 0.095 * drop)
				"boss_roar":
					# Phase-two rage: fists driven down and back, chest heaved out, head thrown back and shaking with it; in
					# the last fifth the head whips down onto the prey
					var up := smoothstep(0.0, 0.16, su)
					var out := 1.0 - smoothstep(0.80, 1.0, su)
					var k_r := up * out
					var quake := sin(su * 88.0) * 0.035 * k_r
					atk_spine = Vector3(-0.50 * k_r + quake + 0.22 * (1.0 - out), 0.0, 0.0)
					atk_head = Vector3(-0.55 * k_r + quake * 2.0 + 0.30 * (1.0 - out), sin(su * 19.0) * 0.10 * k_r, 0.0)
					atk_arm_r = Vector3(0.55 * k_r + quake, 0.0, 0.62 * k_r)
					atk_arm_l = Vector3(0.55 * k_r + quake, 0.0, -0.62 * k_r)
					atk_fore_r = Vector3(-0.55 * k_r, 0.0, 0.0)
					atk_fore_l = Vector3(-0.55 * k_r, 0.0, 0.0)
					x_sh_l += Vector3(0.0, 0.30 * k_r, -0.16 * k_r)
					x_sh_r += Vector3(0.0, -0.30 * k_r, 0.16 * k_r)
					_crouch(0.045 * k_r + 0.04 * sin(up * PI))
				"charge":
					# Shoulder-charge brace: it rears up and bellows with both arms flexed out, then drops low behind the lead
					# shoulder while the back boot paws the floor twice like a bull's, and arrives exactly in the CHARGE pose
					var rear := sin(clampf(su / 0.34, 0.0, 1.0) * PI)
					var low := smoothstep(0.22, 0.82, su)
					var lead_yaw := 0.40 if zombie.variant == Variant.SIEGE_BRUTE else 0.0
					var paw_ph := clampf((su - 0.36) / 0.52, 0.0, 1.0)
					var paw_a := paw_ph * TAU * 2.0
					var paw_k := sin(paw_ph * PI)
					atk_spine = Vector3(-0.22 * rear + 0.42 * low, lead_yaw * low, 0.0)
					atk_head = Vector3(-0.45 * rear - 0.35 * low, 0.0, 0.0)
					atk_arm_r = Vector3(0.25 * rear, 0.0, 0.42 * rear) + CHARGE_ARM_R * low
					atk_arm_l = Vector3(0.25 * rear, 0.0, -0.42 * rear) + CHARGE_ARM_L * low
					atk_fore_r = Vector3(-0.95 * rear, 0.0, 0.0)
					atk_fore_l = Vector3(-0.95 * rear, 0.0, 0.0)
					x_sh_r += Vector3(0.0, 0.0, 0.18 * rear)
					x_sh_l += Vector3(0.0, 0.0, -0.18 * rear)
					# the back (left) boot: planted and dragged back along the floor, lifted and brought forward, twice
					x_ul += Vector3((0.10 + 0.25 * sin(paw_a)) * paw_k, 0.0, 0.0)
					x_ll += Vector3((0.35 - 0.30 * cos(paw_a)) * paw_k, 0.0, 0.0)
					_crouch(0.050 * low * (1.0 - smoothstep(0.84, 1.0, su)))
				"leap":
					atk_spine = Vector3(0.50 * se, 0.0, 0.0)
					atk_arm_r = Vector3(0.70 * se, -0.25 * se, 0.0)
					atk_arm_l = Vector3(0.70 * se, 0.25 * se, 0.0)
				"spit":
					# 0.00-0.88 charge: rear the torso and head far back, arms thrown wide, convulsing as the sac swells;
					# 0.88-1.00: whip the whole upper body forward and release
					var ch := sin(clampf(su / 0.88, 0.0, 1.0) * PI * 0.5)
					var snap := smoothstep(0.88, 1.0, su)
					var conv := sin(su * 74.0) * 0.035 * ch * (1.0 - snap)
					# (deep enough that the head is well back over the hips at any point of the walk clip's hunch and of
					# the convulsion: at -0.64 the rear read 0.08-0.11 m depending on where those were at the peak)
					atk_spine = Vector3(lerpf(-0.86 * ch, 0.42, snap) + conv, 0.0, 0.0)
					atk_head = Vector3(lerpf(-0.90 * ch, 0.58, snap) + conv * 2.0, sin(su * 31.0) * 0.05 * ch * (1.0 - snap), 0.0)
					atk_arm_r = Vector3(lerpf(0.28 * ch, -0.40, snap), lerpf(-1.12 * ch, -0.25, snap), lerpf(0.38 * ch, 0.05, snap))
					atk_arm_l = Vector3(lerpf(0.28 * ch, -0.40, snap), lerpf(1.12 * ch, 0.25, snap), lerpf(-0.38 * ch, -0.05, snap))
					atk_fore_r = Vector3(-0.35 * ch * (1.0 - snap), 0.0, 0.0)
					atk_fore_l = Vector3(-0.35 * ch * (1.0 - snap), 0.0, 0.0)
					# The throat works: retching heaves up the neck that come faster and harder as the sac fills, shoulders
					# hunched round it. On the release the whole neck punches forward.
					_heave_ph += d * TAU * lerpf(2.6, 8.5, ch * ch)
					var gulp := sin(_heave_ph) * ch * (1.0 - snap)
					x_neck += Vector3(-0.10 * ch * (1.0 - snap) + 0.10 * gulp + 0.42 * snap, 0.0, 0.0)
					x_sp2 += Vector3(0.05 * gulp, 0.0, 0.0)
					x_sp1 += Vector3(-0.04 * gulp, 0.0, 0.0)
					x_sh_l += Vector3(0.0, 0.0, (-0.20 * ch - 0.07 * gulp) * (1.0 - snap))
					x_sh_r += Vector3(0.0, 0.0, (0.20 * ch + 0.07 * gulp) * (1.0 - snap))
				"cleave_chop":
					# Cleaver hauled high overhead, torso coiled back and twisted, weight sunk onto the back leg, trembling at
					# the top; the free hand comes up to sight the blow
					var tr := sin(su * 58.0) * 0.03 * smoothstep(0.65, 1.0, su)
					atk_arm_r = Vector3(-2.70 * se + tr, -0.20 * se, 0.30 * se)
					atk_fore_r = Vector3(-0.85 * se, 0.0, 0.0)
					atk_arm_l = Vector3(-0.70 * se, 0.35 * se, -0.25 * se)
					atk_spine = Vector3(-0.38 * se + tr, -0.30 * se, 0.0)
					atk_head = Vector3(-0.22 * se, 0.10 * se, 0.0)
					x_sh_r += Vector3(0.0, -0.20 * se, 0.24 * se)
					_crouch(0.035 * se)
				"cleave_chop_hit":
					var dn := smoothstep(0.0, 0.55, su)
					atk_arm_r = Vector3(lerpf(-2.70, 0.45, dn), lerpf(-0.20, 0.10, dn), lerpf(0.30, 0.0, dn))
					atk_fore_r = Vector3(lerpf(-0.85, -0.05, dn), 0.0, 0.0)
					atk_arm_l = Vector3(lerpf(-0.70, 0.30, dn), 0.35 * (1.0 - dn), -0.25 * (1.0 - dn))
					atk_spine = Vector3(lerpf(-0.38, 0.62, dn), lerpf(-0.30, 0.10, dn), 0.0)
					atk_head = Vector3(lerpf(-0.22, 0.30, dn), 0.10 * (1.0 - dn), 0.0)
					# the shoulder and the knees go through with the blade
					x_sh_r += Vector3(0.0, lerpf(-0.20, 0.30, dn), 0.24 * (1.0 - dn))
					_crouch(lerpf(0.035, 0.085, dn))
				"cleave_sweep":
					# Right shoulder coiled far back, cleaver held out at shoulder height, knees loading for the turn
					atk_spine = Vector3(-0.10 * se, -0.80 * se, 0.0)
					atk_arm_r = Vector3(-1.20 * se, -1.05 * se, 0.35 * se)
					atk_fore_r = Vector3(-0.45 * se, 0.0, 0.0)
					atk_arm_l = Vector3(-0.50 * se, 0.60 * se, -0.20 * se)
					atk_head = Vector3(0.0, 0.25 * se, 0.0)
					x_sh_r += Vector3(0.0, -0.26 * se, 0.0)
					_crouch(0.040 * se)
				"cleave_sweep_hit":
					var sw := smoothstep(0.0, 0.60, su)
					atk_spine = Vector3(lerpf(-0.10, 0.25, sw), lerpf(-0.80, 0.75, sw), 0.0)
					atk_arm_r = Vector3(-1.20, lerpf(-1.05, 1.35, sw), lerpf(0.35, -0.10, sw))
					atk_fore_r = Vector3(-0.25, 0.0, 0.0)
					atk_arm_l = Vector3(-0.50, lerpf(0.60, -0.20, sw), -0.20)
					atk_head = Vector3(0.0, 0.25 * (1.0 - sw), 0.0)
					x_sh_r += Vector3(0.0, lerpf(-0.26, 0.30, sw), 0.0)
					_crouch(lerpf(0.040, 0.030, sw))
				"siege_pound":
					# Boots planted, both armoured fists hauled out and up overhead, then hammered into the floor in the last 12%
					var se2 := sin(clampf(su / 0.85, 0.0, 1.0) * PI * 0.5)
					var drop2 := smoothstep(0.88, 1.0, su)
					var wide2 := sin(clampf(su / 0.88, 0.0, 1.0) * PI) * (1.0 - drop2)
					var strain2 := sin(su * 44.0) * 0.020 * smoothstep(0.55, 0.88, su) * (1.0 - drop2)
					atk_spine = Vector3(lerpf(-0.46 * se2, 0.66, drop2) + strain2, 0.0, 0.0)
					atk_arm_r = Vector3(lerpf(-2.80 * se2, -0.45, drop2) + strain2, -0.12 - 0.50 * wide2, 0.14 + 0.18 * wide2)
					atk_arm_l = Vector3(lerpf(-2.80 * se2, -0.45, drop2) + strain2, 0.12 + 0.50 * wide2, -0.14 - 0.18 * wide2)
					atk_fore_r = Vector3(-0.50 * se2 * (1.0 - drop2), 0.0, 0.0)
					atk_fore_l = Vector3(-0.50 * se2 * (1.0 - drop2), 0.0, 0.0)
					atk_head = Vector3(lerpf(-0.30 * se2, 0.20, drop2), 0.0, 0.0)
					_crouch(0.030 * se2 * (1.0 - drop2) + 0.090 * drop2)
				"scream_wind":
					# The inhale: knees fold and the back rounds down over them while the ribcage drags the air in, in two
					# ragged gulps that lift the shoulders
					var gasp := sin(su * PI * 3.0) * 0.06 * se
					atk_spine = Vector3(0.46 * se - gasp, 0.0, 0.0)
					atk_head = Vector3(0.30 * se + gasp * 1.5, 0.0, 0.0)
					atk_arm_r = Vector3(-0.15 * se, 0.10 * se, -0.22 * se)
					atk_arm_l = Vector3(-0.15 * se, -0.10 * se, 0.22 * se)
					atk_fore_r = Vector3(-1.10 * se, 0.0, 0.0)
					atk_fore_l = Vector3(-1.10 * se, 0.0, 0.0)
					x_sh_l += Vector3(0.0, 0.0, -0.20 * se - gasp * 2.0)
					x_sh_r += Vector3(0.0, 0.0, 0.20 * se + gasp * 2.0)
					_crouch(0.13 * se)
				"scream":
					# The shriek: it comes up out of the crouch with the spine arched right back, head thrown back, both
					# hands clamped to the temples (see _apply_clutch), elbows flared, the whole frame shaking with it
					var rise := smoothstep(0.0, 0.14, su)
					var fade := 1.0 - smoothstep(0.86, 1.0, su)
					var shake := sin(su * 95.0) * 0.045 * fade
					atk_spine = Vector3(lerpf(0.46, -0.50 * fade, rise) + shake, 0.0, 0.0)
					atk_head = Vector3(lerpf(0.30, -0.52 * fade, rise) + shake * 2.0, sin(su * 23.0) * 0.07 * fade, 0.0)
					x_sh_l += Vector3(0.0, 0.0, -0.20 * fade)
					x_sh_r += Vector3(0.0, 0.0, 0.20 * fade)
					_crouch(lerpf(0.13, 0.03 * fade, rise))
					clutch_w = rise * fade
					if clutch_w < 0.999:
						# the arms it is leaving: drawn in to the ribs (start), hanging loose again (end)
						var drawn := 1.0 - rise
						atk_arm_r = Vector3(-0.15 * drawn, 0.10 * drawn, -0.22 * drawn)
						atk_arm_l = Vector3(-0.15 * drawn, -0.10 * drawn, 0.22 * drawn)
						atk_fore_r = Vector3(-1.10 * drawn, 0.0, 0.0)
						atk_fore_l = Vector3(-1.10 * drawn, 0.0, 0.0)
		elif zombie.state == State.CHARGE:
			atk_spine = Vector3(0.42, 0.40 if zombie.variant == Variant.SIEGE_BRUTE else 0.0, 0.0) # the siege brute turns its right boiler pauldron into the ram
			atk_arm_r = CHARGE_ARM_R
			atk_arm_l = CHARGE_ARM_L
			atk_head = Vector3(-0.35, 0.0, 0.0)
		elif zombie.state == State.LEAP:
			# Stretched out in the air: hurled long off the launch with both arms thrown ahead of the body and the legs
			# trailing; over the top of the arc the claws come down and the knees swing through to land
			var climb := clampf(zombie.velocity.y / 4.5, -1.0, 1.0)
			var up_k := maxf(climb, 0.0)
			var dn_k := maxf(-climb, 0.0)
			var lead := float(zombie.attack_side)
			atk_spine = Vector3(0.06 - 0.16 * up_k + 0.38 * dn_k, 0.0, 0.0)
			atk_head = Vector3(-0.38 + 0.16 * dn_k, 0.0, 0.0)
			atk_arm_r = Vector3(-2.15 + 0.75 * dn_k + 0.14 * lead, -0.22, 0.16)
			atk_arm_l = Vector3(-2.15 + 0.75 * dn_k - 0.14 * lead, 0.22, -0.16)
			atk_fore_r = Vector3(-0.12 - 0.55 * dn_k, 0.0, 0.0)
			atk_fore_l = Vector3(-0.12 - 0.55 * dn_k, 0.0, 0.0)
			x_ul += Vector3(0.10 + 0.62 * up_k - 0.55 * dn_k, 0.0, 0.0)
			x_ur += Vector3(0.10 + 0.40 * up_k - 0.85 * dn_k, 0.0, 0.0)
			x_ll += Vector3(0.30 * up_k + 0.95 * dn_k, 0.0, 0.0)
			x_lr += Vector3(0.55 * up_k + 0.70 * dn_k, 0.0, 0.0)
		elif zombie.state == State.KNOCKDOWN:
			var kd := zombie._knock_lay
			var sprawl := -1.0 if zombie._knock_face_down else 1.0
			atk_arm_r = Vector3(-0.9 * kd * sprawl, -0.7 * kd, 0.0)
			atk_arm_l = Vector3(-0.9 * kd * sprawl, 0.7 * kd, 0.0)
			atk_head = Vector3(-0.25 * kd * sprawl, 0.0, 0.0)
		elif zombie.variant == Variant.EXPLODER and zombie.state == State.WINDUP:
			# Bloater wind-up: it rears back and throws its arms out wide, baring the gut as it swells (the body shape pass
			# blows it up), shuddering harder the closer it comes to bursting; then it lunges in to hug the prey to it
			var wu := clampf(1.0 - zombie.state_timer / maxf(zombie._windup_dur, 0.01), 0.0, 1.0)
			var e := sin(wu * PI * 0.5)
			var shud := (sin(wu * 71.0 + zombie.anim_phase) * 0.030 + sin(wu * 113.0 + 0.7) * 0.018) * smoothstep(0.20, 0.90, wu)
			x_hang_l = maxf(x_hang_l, e)
			x_hang_r = maxf(x_hang_r, e)
			atk_spine = Vector3(-0.30 * e + shud, 0.8 * shud, 0.0)
			atk_head = Vector3(-0.38 * e + 1.5 * shud, 2.0 * shud, 0.0)
			atk_arm_r = EX_WIDE_R * e + Vector3(shud, 0.0, 0.0)
			atk_arm_l = EX_WIDE_L * e - Vector3(shud, 0.0, 0.0)
			atk_fore_r = Vector3(-0.55 * e, 0.0, 0.0)
			atk_fore_l = Vector3(-0.55 * e, 0.0, 0.0)
			x_sh_r += Vector3(0.0, 0.0, 0.14 * e)
			x_sh_l += Vector3(0.0, 0.0, -0.14 * e)
			_crouch(0.030 * e)
			_ex_hug = 0.0
		elif zombie.variant == Variant.EXPLODER and zombie.state == State.STRIKE:
			# The lunge: the wide-flung arms swing in to clamp round the prey, the chest driven at it (contact detonates)
			var st := clampf(1.0 - zombie.state_timer / maxf(zombie._strike_dur, 0.01), 0.0, 1.0)
			var sg := smoothstep(0.0, 0.55, st)
			_ex_hug = 1.0
			x_hang_l = 1.0
			x_hang_r = 1.0
			atk_spine = Vector3(lerpf(-0.30, 0.30, sg), 0.0, 0.0)
			atk_head = Vector3(lerpf(-0.38, 0.08, sg), 0.0, 0.0)
			atk_arm_r = EX_WIDE_R.lerp(EX_HUG_R, sg)
			atk_arm_l = EX_WIDE_L.lerp(EX_HUG_L, sg)
			atk_fore_r = Vector3(lerpf(-0.55, -0.85, sg), 0.0, 0.0)
			atk_fore_l = Vector3(lerpf(-0.55, -0.85, sg), 0.0, 0.0)
			x_sh_r += Vector3(0.0, 0.16 * sg, 0.14 * (1.0 - sg))
			x_sh_l += Vector3(0.0, -0.16 * sg, -0.14 * (1.0 - sg))
			_crouch(0.030 * (1.0 - sg))
		elif zombie.state == State.WINDUP:
			var wu := clampf(1.0 - zombie.state_timer / maxf(zombie._windup_dur, 0.01), 0.0, 1.0)
			var e := sin(wu * PI * 0.5)
			var s := float(zombie.attack_side)
			# Late anticipation coil: after the arm draw the torso keeps winding and the drawn arm trembles under load right
			# before release, so the strike reads clearly (fair to parry / dodge) without changing its timing
			var coil := smoothstep(0.45, 0.92, wu)
			var trem := sin(wu * 61.0 + zombie.anim_phase) * 0.028 * coil
			atk_spine = Vector3(-0.30 * e - 0.10 * coil + trem, (-0.40 * e - 0.20 * coil) * s, -0.10 * s * e)
			# Chin tucks and the head counter-turns over the coiled shoulder: the eyes stay locked on the target
			atk_head = Vector3(0.14 * coil, 0.12 * s * coil, 0.0)
			# The whole shoulder is drawn back and hiked with the arm, and the weight settles onto the back foot
			var draw := Vector3(0.0, -0.28 * s * e, 0.16 * s * e)
			if s > 0:
				atk_arm_r = Vector3(-0.88 * e - 0.28 * coil + trem, -0.25 * e - 0.18 * coil, 0.35 * e + 0.10 * coil)
				atk_fore_r = Vector3(-0.55 * e - 0.25 * coil, 0.0, 0.0)
				atk_arm_l = Vector3(-0.20 * e, 0.12 * e, -0.18 * e)
				x_sh_r += draw
			else:
				atk_arm_l = Vector3(-0.88 * e - 0.28 * coil + trem, 0.25 * e + 0.18 * coil, -0.35 * e - 0.10 * coil)
				atk_fore_l = Vector3(-0.55 * e - 0.25 * coil, 0.0, 0.0)
				atk_arm_r = Vector3(-0.20 * e, -0.12 * e, 0.18 * e)
				x_sh_l += draw
			_crouch(0.028 * coil)
		elif zombie.state == State.STRIKE:
			var st := clampf(1.0 - zombie.state_timer / maxf(zombie._strike_dur, 0.01), 0.0, 1.0)
			var s := float(zombie.attack_side)
			var swing := lerpf(-1.0, 1.15, smoothstep(0.0, 0.72, st))
			atk_spine = Vector3(0.42 * maxf(0.0, swing), 0.55 * s * swing, 0.18 * s)
			# Two stages. The claw: the shoulder girdle goes through with the arm. Then, in the back half of the lunge, the
			# bite: the neck drives the teeth in after the hand while the other hand comes up to grab a hold.
			var bite := smoothstep(0.42, 0.90, st)
			var girdle := Vector3(0.0, 0.32 * s * maxf(0.0, swing), 0.0)
			var grab := Vector3(-0.55 * bite, 0.15 * s * bite, 0.0)
			x_neck += Vector3(0.30 * bite, 0.0, 0.0)
			x_head += Vector3(-0.12 * bite, -0.18 * s * bite, 0.0)
			x_sp2 += Vector3(0.12 * bite, 0.0, 0.0)
			if s > 0:
				atk_arm_r = Vector3(-1.15 + swing * 1.95, 0.45 * swing, 0.30 - swing * 0.65)
				atk_fore_r = Vector3(-0.35, 0.0, 0.0)
				x_sh_r += girdle
				x_arm_l += grab
				x_fore_l += Vector3(-0.35 * bite, 0.0, 0.0)
			else:
				atk_arm_l = Vector3(-1.15 + swing * 1.95, -0.45 * swing, -0.30 + swing * 0.65)
				atk_fore_l = Vector3(-0.35, 0.0, 0.0)
				x_sh_l += girdle
				x_arm_r += grab
				x_fore_r += Vector3(-0.35 * bite, 0.0, 0.0)
		elif zombie.state == State.RECOVER:
			var rc := clampf(zombie.state_timer / maxf(zombie._recover_dur, 0.01), 0.0, 1.0)
			var s := float(zombie.attack_side)
			var ru := clampf(1.0 - zombie.state_timer / maxf(_recoil_t, 0.05), 0.0, 1.0) # 0 -> 1 through this recovery
			if zombie._skid_t > 0.0:
				# Missed: it lands long and skids. One hand slaps down to the floor, the other arm is thrown back, the legs
				# brace wide and the head snaps round to find the prey again.
				var sk_k := sin(clampf(zombie._skid_t / maxf(zombie._skid_dur, 0.05), 0.0, 1.0) * PI * 0.5)
				var hand := float(zombie._skid_side) # +1: the right hand goes down
				atk_spine = Vector3(0.40 * sk_k, 0.22 * hand * sk_k, 0.0)
				atk_head = Vector3(-0.42 * sk_k, -0.35 * hand * sk_k, 0.0)
				_crouch(0.17 * sk_k)
				var down_arm := Vector3(-0.35 * sk_k, 0.0, 0.28 * hand * sk_k)
				var back_arm := Vector3(0.95 * sk_k, 0.0, -0.55 * hand * sk_k)
				var brace_thigh := Vector3(-0.25 * sk_k, 0.0, 0.0)
				var brace_shin := Vector3(-0.55 * sk_k, 0.0, 0.0)
				var trail_thigh := Vector3(0.45 * sk_k, 0.0, 0.0)
				var trail_shin := Vector3(0.35 * sk_k, 0.0, 0.0)
				if hand > 0.0:
					atk_arm_r = down_arm
					atk_fore_r = Vector3(-0.20 * sk_k, 0.0, 0.0)
					atk_arm_l = back_arm
					atk_fore_l = Vector3(-0.50 * sk_k, 0.0, 0.0)
					x_ul += brace_thigh
					x_ll += brace_shin
					x_ur += trail_thigh
					x_lr += trail_shin
				else:
					atk_arm_l = down_arm
					atk_fore_l = Vector3(-0.20 * sk_k, 0.0, 0.0)
					atk_arm_r = back_arm
					atk_fore_r = Vector3(-0.50 * sk_k, 0.0, 0.0)
					x_ur += brace_thigh
					x_lr += brace_shin
					x_ul += trail_thigh
					x_ll += trail_shin
			elif _recoil_from == "slam" or _recoil_from == "siege_pound":
				# Both fists buried in the floor: the blow rings back up the arms, the trunk rebounds past upright and settles
				var ring := exp(-3.2 * ru) * cos(ru * 5.2)
				var hang := exp(-2.6 * ru)
				var fling := sin(ru * PI) * (1.0 - ru)
				atk_spine = Vector3(0.62 * ring, 0.0, 0.0)
				atk_arm_r = Vector3(-0.55 * hang - 0.42 * fling, -0.10 * hang, 0.12 * hang)
				atk_arm_l = Vector3(-0.55 * hang - 0.42 * fling, 0.10 * hang, -0.12 * hang)
				atk_head = Vector3(0.20 * ring - 0.22 * fling, 0.0, 0.0)
				_crouch(0.095 * hang * (1.0 - ru))
			elif _recoil_from == "cleave_chop_hit":
				# The cleaver is wrenched back out of whatever it bit into: a jerk up the arm, the shoulders heaving after it
				var ring := exp(-3.0 * ru) * cos(ru * 4.6)
				var yank := sin(clampf(ru / 0.5, 0.0, 1.0) * PI)
				atk_spine = Vector3(0.62 * ring, 0.10 * ring - 0.16 * yank, 0.0)
				atk_arm_r = Vector3(0.45 * exp(-4.0 * ru) - 0.55 * yank, 0.10 * (1.0 - ru), 0.0)
				atk_fore_r = Vector3(-0.05 * (1.0 - ru) - 0.45 * yank, 0.0, 0.0)
				atk_arm_l = Vector3(0.30 * exp(-3.0 * ru), 0.0, 0.0)
				atk_head = Vector3(0.30 * ring, 0.0, 0.0)
				x_sh_r += Vector3(0.0, 0.30 * (1.0 - ru) * (1.0 - yank), 0.20 * yank)
				_crouch(0.085 * exp(-3.0 * ru) * (1.0 - ru))
			elif _recoil_from == "cleave_sweep_hit":
				# The sweep carries on round past the mark before all that weight can be hauled back
				var over := sin(clampf(ru / 0.35, 0.0, 1.0) * PI * 0.5)
				var back := smoothstep(0.30, 1.0, ru)
				atk_spine = Vector3(0.25 * (1.0 - back), lerpf(0.75 + 0.22 * over, 0.0, back), 0.0)
				atk_arm_r = Vector3(-1.20 * (1.0 - back), lerpf(1.35 + 0.25 * over, 0.0, back), -0.10 * (1.0 - back))
				atk_fore_r = Vector3(-0.25 * (1.0 - back), 0.0, 0.0)
				atk_arm_l = Vector3(-0.50 * (1.0 - back), -0.20 * (1.0 - back), -0.20 * (1.0 - back))
				atk_head = Vector3(0.0, -0.30 * over * (1.0 - back), 0.0)
				x_sh_r += Vector3(0.0, 0.30 * (1.0 - back), 0.0)
				_crouch(0.030 * (1.0 - back))
			else:
				atk_spine = Vector3(0.32 * rc, 0.35 * s * rc, 0.0)
				# The follow-through: the arm carries on across the body, shoulder dragged after it; the head holds its
				# thrust a moment (teeth in) before it is pulled back
				var held := smoothstep(0.55, 1.0, rc)
				var girdle_r := Vector3(0.0, 0.30 * s * rc, 0.0)
				x_neck += Vector3(0.26 * held, 0.0, 0.0)
				x_head += Vector3(-0.10 * held, -0.16 * s * held, 0.0)
				if s > 0:
					atk_arm_r = Vector3(0.75 * rc, 0.25 * rc, -0.25 * rc)
					x_sh_r += girdle_r
				else:
					atk_arm_l = Vector3(0.75 * rc, -0.25 * rc, 0.25 * rc)
					x_sh_l += girdle_r
		if _ex_hug > 0.0 and zombie.state != State.STRIKE:
			# A missed (or shot-out-of) bear-hug lets go over the start of whatever follows instead of snapping out of it
			_ex_hug = move_toward(_ex_hug, 0.0, d * 3.2)
			var hk := smoothstep(0.0, 1.0, _ex_hug)
			x_hang_l = maxf(x_hang_l, hk)
			x_hang_r = maxf(x_hang_r, hk)
			atk_arm_r = atk_arm_r.lerp(EX_HUG_R, hk)
			atk_arm_l = atk_arm_l.lerp(EX_HUG_L, hk)
			atk_fore_r = atk_fore_r.lerp(Vector3(-0.85, 0.0, 0.0), hk)
			atk_fore_l = atk_fore_l.lerp(Vector3(-0.85, 0.0, 0.0), hk)
		if zombie._vent_timer > 0.0:
			# Tank ruptured: reeling, clawing back over the shoulders at the venting tank, head thrashing
			var vt := float(Time.get_ticks_msec()) * 0.012
			atk_spine = Vector3(-0.34 + sin(vt * 2.1) * 0.10, sin(vt * 1.3) * 0.25, 0.0)
			atk_head = Vector3(-0.30 + sin(vt * 3.3) * 0.18, cos(vt * 2.6) * 0.35, 0.0)
			atk_arm_r = Vector3(-1.55 + sin(vt * 2.4) * 0.45, -0.95, 0.55)
			atk_arm_l = Vector3(-1.55 + cos(vt * 2.2) * 0.45, 0.95, -0.55)
			atk_fore_r = Vector3(-1.10, 0.0, 0.0)
			atk_fore_l = Vector3(-1.10, 0.0, 0.0)
		if zombie._armor_flinch > 0.001:
			# Braced armour flinch: shoulders hunch, chin tucks, arms snap in to guard the plate (no fleshy reel)
			var af := zombie._armor_flinch
			atk_spine += Vector3(-0.10 * af, 0.0, 0.0)
			atk_head += Vector3(0.22 * af, 0.0, 0.0)
			atk_arm_r += Vector3(-0.30 * af, 0.35 * af, 0.20 * af)
			atk_arm_l += Vector3(-0.30 * af, -0.35 * af, -0.20 * af)
			atk_fore_r += Vector3(-0.60 * af, 0.0, 0.0)
			atk_fore_l += Vector3(-0.60 * af, 0.0, 0.0)
		if kn > 0.001:
			# Buckled onto the right knee, left boot planted forward, torso bowed and head hanging low (exposed)
			atk_spine += Vector3(0.38 * kn, 0.0, 0.0)
			atk_head += Vector3(0.45 * kn, 0.0, 0.0)
			atk_arm_r += Vector3(-0.25 * kn, 0.0, -0.25 * kn)
			atk_arm_l += Vector3(-0.55 * kn, 0.20 * kn, 0.0)
		if is_burning and zombie.state != State.KNOCKDOWN and zombie.state != State.GRAB:
			# Frantic burning flail & writhing upper body when engulfed in fire!
			var bt := float(Time.get_ticks_msec()) * 0.011 + zombie.anim_phase * 1.4
			var pf := zombie._burn_flail
			var b_amp := maxf(1.0 if zombie.state == State.STAGGER else 0.55, pf * 1.15)
			# Ignition panic: hands claw up at the burning face / chest, quicker and more ragged while pf is high,
			# with short convulsive coughs jerking the head forward
			var fr_k := 1.0 + pf * 0.9
			var cough := maxf(0.0, sin(bt * 3.1)) * maxf(0.0, sin(bt * 0.9 + 0.6)) * (0.18 + 0.22 * pf)
			atk_spine += Vector3(-0.18 * b_amp + sin(bt * 1.3 * fr_k) * 0.14 * b_amp + cough * 0.5, sin(bt * 1.7 * fr_k) * 0.24 * b_amp, cos(bt * 1.4) * 0.12 * b_amp)
			atk_head += Vector3(-0.34 * b_amp + sin(bt * 2.3 * fr_k) * 0.22 * b_amp + cough, cos(bt * 2.1 * fr_k) * 0.34 * b_amp, 0.0)
			atk_arm_r += Vector3(-1.05 * b_amp - 0.45 * pf + sin(bt * 2.2 * fr_k) * 0.55 * b_amp, -0.42 * b_amp, 0.35 * b_amp)
			atk_arm_l += Vector3(-1.05 * b_amp - 0.45 * pf + cos(bt * 2.4 * fr_k) * 0.55 * b_amp, 0.42 * b_amp, -0.35 * b_amp)
			atk_fore_r += Vector3(-0.62 * b_amp - 0.55 * pf, 0.0, 0.0)
			atk_fore_l += Vector3(-0.62 * b_amp - 0.55 * pf, 0.0, 0.0)

		# Reeling out of a blow that broke its poise: thrown along it, arms wheeling to stay up (eased in and out, so the
		# flinch that came with the blow hands over to it)
		var reel_want := 0.0
		if (zombie.state == State.STAGGER or zombie.state == State.TRIPPED) and zombie.parry_vulnerable <= 0.0 and not is_shocked and kn <= 0.001 \
				and zombie._vent_timer <= 0.0 and not zombie.is_crawler and not zombie.deterministic_pose:
			reel_want = clampf(zombie.state_timer / 0.22, 0.0, 1.0)
		_reel = move_toward(_reel, reel_want, d * (11.0 if reel_want > _reel else 5.0))
		if _reel > 0.002:
			var rl := zombie._react_local
			# (game time, not the wall clock: the hit slow-motion lands exactly on these reels)
			_reel_ph = fmod(_reel_ph + d * 13.0, TAU)
			var wheel := sin(_reel_ph + zombie._twitch_seed)
			_stag_age += d
			# A long stagger (a boss's weak point bursting under it) turns dazed once the first reel is spent: the flailing
			# stops, the arms drop and dangle, the head hangs and lolls round and the knees sag, the body swaying over its
			# planted boots: the window to punish it reads from across the room
			# (the stagger windows: a heavy slammed into a wall or ramming one, a boss's weak point bursting; the ordinary
			# poise-break staggers stay under 1.15 s and keep the flailing reel)
			var long_stag := zombie.state == State.STAGGER and _stag_len >= 1.15
			var frozen := long_stag and zombie.boss_archetype == "surgeon" and zombie.boss_wp_broken
			var dz := 0.0
			if frozen:
				dz = smoothstep(0.0, 0.16, _stag_age)
			elif long_stag:
				dz = smoothstep(0.30, 0.75, _stag_age)
			if dz > 0.0 and frozen:
				# The Surgeon's cryo burst: flash-frozen mid-recoil, arched away from the blast with the arms thrown up across
				# the face, held rigid under a fine shiver as the frost grips; over the last half-second it shudders harder
				# and harder and tears free (straight into the phase-two rage roar)
				var fk := _reel * dz
				var thaw := 1.0 - smoothstep(0.15, 0.60, zombie.state_timer)
				var shiver := (sin(_stag_age * 47.0) * 0.012 + sin(_stag_age * 71.0 + 0.9) * 0.008) * (1.0 + 5.0 * thaw)
				atk_spine += Vector3(-0.22 * fk + shiver, 0.18 * fk, shiver * 0.5)
				atk_head += Vector3(-0.22 * fk + shiver * 1.5, -0.38 * fk, 0.10 * fk)
				x_hang_l = maxf(x_hang_l, fk)
				x_hang_r = maxf(x_hang_r, fk)
				atk_arm_r += Vector3(-1.30 * fk + shiver * 2.0, 0.25 * fk, 0.35 * fk)
				atk_arm_l += Vector3(-1.20 * fk - shiver * 2.0, -0.22 * fk, -0.40 * fk)
				atk_fore_r += Vector3(-1.05 * fk, 0.0, 0.0)
				atk_fore_l += Vector3(-1.00 * fk, 0.0, 0.0)
				_crouch(0.05 * fk)
			elif dz > 0.0:
				var dk := _reel * dz
				var roll := sin(_stag_age * 2.3 + zombie._twitch_seed)
				var nod := sin(_stag_age * 3.7 + 1.3)
				atk_spine += Vector3(0.28 * dk, 0.10 * roll * dk, 0.08 * roll * dk)
				atk_head += Vector3((0.40 + 0.12 * nod) * dk, 0.30 * roll * dk, 0.14 * roll * dk)
				x_hang_l = maxf(x_hang_l, dk)
				x_hang_r = maxf(x_hang_r, dk)
				atk_arm_l += Vector3(0.10 * roll * dk, 0.0, -0.10 * dk)
				atk_arm_r += Vector3(-0.10 * roll * dk, 0.0, 0.10 * dk)
				atk_fore_l += Vector3(-0.18 * dk, 0.0, 0.0)
				atk_fore_r += Vector3(-0.18 * dk, 0.0, 0.0)
				x_pelvis += Vector3(0.0, 0.0, 0.05 * roll * dk)
				_crouch(0.07 * dk)
			if zombie.state == State.TRIPPED:
				# A leg shot out from under a sprint: pitched forward over it, both hands thrown out to break the fall
				atk_spine += Vector3(0.34 * _reel, 0.0, 0.0)
				atk_head += Vector3(-0.36 * _reel, 0.0, 0.0)
				atk_arm_r += Vector3((-1.10 + 0.20 * wheel) * _reel, 0.0, 0.26 * _reel)
				atk_arm_l += Vector3((-1.10 - 0.20 * wheel) * _reel, 0.0, -0.26 * _reel)
				atk_fore_r += Vector3(-0.30 * _reel, 0.0, 0.0)
				atk_fore_l += Vector3(-0.30 * _reel, 0.0, 0.0)
				_crouch(0.07 * _reel)
			else:
				var back := clampf(-rl.z, -1.0, 1.0) # +1: knocked backward
				# A gut blow (zombie._reel_gut) folds it over the wound instead of throwing it back
				var g: float = clampf(zombie._reel_gut, 0.0, 1.0)
				var br := _reel * (1.0 - g) * (1.0 - dz)
				var gr := _reel * g * (1.0 - dz)
				atk_spine += Vector3(-0.20 * back * br + 0.13 * gr, 0.0, 0.14 * rl.x * _reel)
				# (folded over, the face still comes up off the chest to glare at whatever shot it)
				atk_head += Vector3(0.22 * back * br - 0.16 * gr, 0.0, -0.12 * rl.x * _reel)
				# Thrown back, the arms are flung out wide to catch its balance (out and behind if it was hit from behind).
				# They swing from (mostly) hanging: the walk and run clips carry them reaching forward, and the fling
				# stacked on that threw both hands straight up over the head.
				x_hang_l = maxf(x_hang_l, 0.80 * br)
				x_hang_r = maxf(x_hang_r, 0.80 * br)
				atk_arm_r += Vector3((-0.42 * back + 0.24 * wheel) * br, 0.0, (0.80 + 0.20 * rl.x) * br)
				atk_arm_l += Vector3((-0.42 * back - 0.24 * wheel) * br, 0.0, (-0.80 + 0.20 * rl.x) * br)
				atk_fore_r += Vector3(-0.34 * br, 0.0, 0.0)
				atk_fore_l += Vector3(-0.34 * br, 0.0, 0.0)
				# Doubled over: the hips hinge forward, the knees give and both hands stay clamped over the wound
				x_pelvis += Vector3(0.12 * gr, 0.0, 0.0)
				x_gut_clutch = maxf(x_gut_clutch, _reel * smoothstep(0.10, 0.45, g))
				_crouch(0.035 * br + 0.040 * gr)

		var leg_l_mod := Vector3.ZERO
		var leg_r_mod := Vector3.ZERO
		var lame_side: int = zombie.crippled_side
		if zombie.is_crawler:
			# Trail legs flat behind crawler instead of bicycle-pedaling underground!
			leg_l_mod = Vector3(-0.35, 0.0, -0.10) * zombie._crawl_w
			leg_r_mod = Vector3(-0.35, 0.0, 0.10) * zombie._crawl_w
			lame_side = 0
		else:
			# Limp, graded by how badly the leg is torn up. A fresh leg wound lames it outright; damage that has piled up
			# without laming it leaves a hitch in the stride for good.
			var sev: float = zombie._limp_severity()
			var limp_k := 0.0
			if lame_side != 0:
				limp_k = 0.50 + 0.50 * sev
			elif sev > 0.12:
				lame_side = -1 if zombie.left_leg_dmg >= zombie.right_leg_dmg else 1
				limp_k = 0.55 * sev
			if lame_side != 0:
				var cs := float(lame_side) # -1 left, +1 right
				# which leg carries the body right now: read off the animated feet near, off the gait clock far away
				var bearing := (-_stance * cs) if loco else sin(zombie.anim_phase)
				var on_bad := maxf(0.0, bearing)
				var off_bad := maxf(0.0, -bearing)
				# Swinging through it is dragged stiff and turned out; bearing weight the knee gives, the hip on that side
				# dumps and the trunk pitches over it, then heaves back across onto the good leg
				var lame_leg := Vector3(0.20 + 0.36 * off_bad, 0.0, 0.14 * cs) * limp_k
				if cs < 0.0:
					leg_l_mod = lame_leg
					x_arm_r += Vector3(-0.10, 0.0, 0.30) * (limp_k * on_bad)
				else:
					leg_r_mod = lame_leg
					x_arm_l += Vector3(-0.10, 0.0, -0.30) * (limp_k * on_bad)
				x_pelvis += Vector3(0.0, 0.0, -cs * 0.12 * limp_k * on_bad)
				x_sp1 += Vector3(0.12 * limp_k * on_bad, 0.0, -cs * 0.08 * limp_k * on_bad)
				x_sp2 += Vector3(0.0, 0.0, cs * 0.07 * limp_k * off_bad)
				x_head += Vector3(-0.06 * limp_k * on_bad, 0.0, cs * 0.05 * limp_k)
				if kn < 0.5:
					x_drop += (0.045 + 0.075 * on_bad) * limp_k / maxf(zombie._leg_length_sk(), 0.2)

		if kn > 0.001:
			leg_r_mod = leg_r_mod.lerp(Vector3.ZERO, kn)
			leg_l_mod = leg_l_mod.lerp(Vector3.ZERO, kn)
		var arm_droop_l := Vector3(0.65, 0.0, 0.45) if (zombie.dismembered.has("ARM_L") or (zombie.disabled_arm_timer > 0.0 and zombie.disabled_arm_side < 0)) else Vector3.ZERO
		var arm_droop_r := Vector3(0.65, 0.0, -0.45) if (zombie.dismembered.has("ARM_R") or (zombie.disabled_arm_timer > 0.0 and zombie.disabled_arm_side > 0)) else Vector3.ZERO
		if zombie.is_crawler:
			# Dragging itself along on its hands: each arm in turn is flung out ahead, claws in and hauls, the shoulders and
			# ribs rolling into the reaching side and the head held up off the floor, fixed on the prey. With the prey in
			# reach the haul turns frantic (the gait clock runs faster) and the head comes up further.
			var cph := zombie.anim_phase * 1.45
			var cp := sin(cph)
			var grip := cos(cph)
			var cw: float = zombie._crawl_w # 1.0 except while a crippled sleeper settles into the crawl
			# (a sleeper that has just dropped into the crawl stays flat for a moment: no lift until that grace is over)
			_crawl_lift = move_toward(_crawl_lift, 0.0 if zombie._low_grace_t > 0.0 else 1.0, d * 2.5)
			var eager: float = zombie._crawl_eager * _crawl_lift
			arm_droop_l += Vector3(-1.35 + cp * (0.55 + 0.20 * eager), 0.15, 0.18) * cw
			arm_droop_r += Vector3(-1.35 - cp * (0.55 + 0.20 * eager), -0.15, -0.18) * cw
			# the left arm reaches while cp falls and hauls while it climbs (the right arm the other way round): the elbow
			# folds on the haul
			atk_fore_l += Vector3(-0.10 - 0.50 * maxf(0.0, grip), 0.0, 0.0) * cw
			atk_fore_r += Vector3(-0.10 - 0.50 * maxf(0.0, -grip), 0.0, 0.0) * cw
			atk_spine += Vector3(-0.32 - 0.12 * eager, cp * (0.14 + 0.08 * eager), 0.0) * cw
			x_sp2 += Vector3(0.0, 0.0, -cp * 0.10 * cw)
			x_sh_l += Vector3(0.0, 0.0, -0.18 * maxf(0.0, -cp) * cw)
			x_sh_r += Vector3(0.0, 0.0, 0.18 * maxf(0.0, cp) * cw)
			x_head += Vector3(-0.30 - 0.22 * eager, -cp * 0.10, 0.0) * (cw * _crawl_lift)
			x_neck += Vector3(-0.16 - 0.10 * eager, 0.0, 0.0) * (cw * _crawl_lift)

		var rig_basis := zombie.rig_root.global_transform.basis.orthonormalized()
		var sk_world_basis := sk.global_transform.basis.orthonormalized()

		# Pelvis: sprung drop, kneel, crouch and limp sink it; the hit jolt and the flinches shove it along the floor
		var shift_c := x_shift + _jolt_pos
		if zombie.hips_bone >= 0 and (absf(_pelvis_spring_y) > 0.002 or kn > 0.001 or sh_drop > 0.0005 or x_drop > 0.0005 or shift_c.length_squared() > 1e-7):
			var hp := sk.get_bone_pose_position(zombie.hips_bone)
			# Knee drop: ~45% of the leg length (measured in skeleton units, so rig scale never matters); an electrocuted
			# heavy also hunkers into its braced wide stance
			var m_drop := _pelvis_spring_y - zombie._leg_length_sk() * (0.45 * kn + sh_drop + x_drop)
			var off := Vector3.ZERO
			if shift_c.length_squared() > 1e-7:
				var par := sk.get_bone_parent(zombie.hips_bone)
				var pg := sk.global_transform.basis * (sk.get_bone_global_pose(par).basis if par >= 0 else Basis.IDENTITY)
				if absf(pg.determinant()) > 1e-9:
					off = pg.inverse() * (rig_basis * shift_c)
			sk.set_bone_pose_position(zombie.hips_bone, Vector3(off.x, hp.y + m_drop + off.y, off.z))
		if x_pelvis.length_squared() > 1e-7:
			_rotate_bone_char(sk, rig_basis, sk_world_basis, zombie.hips_bone, x_pelvis)

		atk_spine += sh_spine
		atk_head += sh_head
		atk_arm_l += sh_arm_l + x_arm_l
		atk_arm_r += sh_arm_r + x_arm_r
		atk_fore_l += sh_fore_l + x_fore_l
		atk_fore_r += sh_fore_r + x_fore_r
		var u_neck := Vector3.ZERO
		var u_head := Vector3.ZERO
		if uncanny and not is_shocked:
			_uncanny_head(sk, rig_basis, clampf(delta, 0.0001, 0.05))
			u_neck = _u_neck
			u_head = _u_head
		var no_rot := Vector3.ZERO
		_rotate_bone_char(sk, rig_basis, sk_world_basis, zombie.spine_bone, _spring_rot.get(zombie.spine_bone, no_rot) + _jit_rot.get(zombie.spine_bone, no_rot) + atk_spine * 0.35 + x_sp0)
		_rotate_bone_char(sk, rig_basis, sk_world_basis, zombie.spine1_bone, _spring_rot.get(zombie.spine1_bone, no_rot) + _jit_rot.get(zombie.spine1_bone, no_rot) + atk_spine * 0.45 + x_sp1)
		_rotate_bone_char(sk, rig_basis, sk_world_basis, zombie.spine2_bone, _spring_rot.get(zombie.spine2_bone, no_rot) + _jit_rot.get(zombie.spine2_bone, no_rot) + atk_spine * 0.65 + x_sp2)
		_rotate_bone_char(sk, rig_basis, sk_world_basis, zombie.neck_bone, _spring_rot.get(zombie.neck_bone, no_rot) + _jit_rot.get(zombie.neck_bone, no_rot) + sh_neck + u_neck + x_neck)
		_rotate_bone_char(sk, rig_basis, sk_world_basis, zombie.head_bone, _spring_rot.get(zombie.head_bone, no_rot) + _jit_rot.get(zombie.head_bone, no_rot) + atk_head + u_head + x_head)

		# Poses authored from "arms hanging at the sides" drop the arms first, after the spine pass. The electrocution
		# poses need it because the walk cycle frozen under the STAGGER lock holds the arms reaching forward and a
		# back-arch swings them further (that stacked the Exploder's clutch overhead and buried the patient's head);
		# the Runner's pumping elbows need it because its walk clip carries the arms out in front.
		var hang_l := x_hang_l
		var hang_r := x_hang_r
		if is_shocked and not zombie.is_crawler:
			hang_l = maxf(hang_l, zombie._shock_blend)
			hang_r = maxf(hang_r, zombie._shock_blend)
		if hang_l > 0.002:
			_hang_arm(sk, rig_basis, sk_world_basis, zombie.l_arm_bone, zombie.l_forearm_bone, zombie.l_hand_bone, hang_l)
		if hang_r > 0.002:
			_hang_arm(sk, rig_basis, sk_world_basis, zombie.r_arm_bone, zombie.r_forearm_bone, zombie.r_hand_bone, hang_r)
		if _reach > 0.004 and not is_shocked:
			_apply_reach(sk, rig_basis, sk_world_basis)

		_rotate_bone_char(sk, rig_basis, sk_world_basis, zombie.l_shoulder_bone, _spring_rot.get(zombie.l_shoulder_bone, no_rot) * 0.45 + _jit_rot.get(zombie.l_shoulder_bone, no_rot) + sh_sh_l + x_sh_l)
		_rotate_bone_char(sk, rig_basis, sk_world_basis, zombie.l_arm_bone, _spring_rot.get(zombie.l_arm_bone, no_rot) + _jit_rot.get(zombie.l_arm_bone, no_rot) + atk_arm_l + arm_droop_l)
		_rotate_bone_char(sk, rig_basis, sk_world_basis, zombie.l_forearm_bone, _spring_rot.get(zombie.l_forearm_bone, no_rot) * 0.5 + atk_fore_l)

		_rotate_bone_char(sk, rig_basis, sk_world_basis, zombie.r_shoulder_bone, _spring_rot.get(zombie.r_shoulder_bone, no_rot) * 0.45 + _jit_rot.get(zombie.r_shoulder_bone, no_rot) + sh_sh_r + x_sh_r)
		_rotate_bone_char(sk, rig_basis, sk_world_basis, zombie.r_arm_bone, _spring_rot.get(zombie.r_arm_bone, no_rot) + _jit_rot.get(zombie.r_arm_bone, no_rot) + atk_arm_r + arm_droop_r)
		_rotate_bone_char(sk, rig_basis, sk_world_basis, zombie.r_forearm_bone, _spring_rot.get(zombie.r_forearm_bone, no_rot) * 0.5 + atk_fore_r)

		if clutch_w > 0.002:
			_apply_clutch(sk, rig_basis, sk_world_basis, clutch_w)
		elif x_gut_clutch > 0.002 and not is_shocked:
			_apply_gut_clutch(sk, rig_basis, sk_world_basis, minf(x_gut_clutch, 1.0))
		elif _wall_k > 0.002 and not is_shocked:
			_apply_wall_trail(sk, rig_basis, sk_world_basis, _wall_k)

		# Knee-drop leg pose (thigh: +x swings back; shin: +x folds the knee). The thighs take the pelvis tilt back out,
		# so a dropped hip lowers that side of the body without swinging the feet off the floor.
		var kneel_ul := Vector3(-1.35, 0.0, -0.10) * kn
		var kneel_ll := Vector3(1.30, 0.0, 0.0) * kn
		var kneel_ur := Vector3(0.10, 0.0, 0.06) * kn
		var kneel_lr := Vector3(1.45, 0.0, 0.0) * kn
		_rotate_bone_char(sk, rig_basis, sk_world_basis, zombie.l_upleg_bone, _spring_rot.get(zombie.l_upleg_bone, no_rot) + leg_l_mod * 0.4 + kneel_ul + sh_ul + x_ul - x_pelvis)
		_rotate_bone_char(sk, rig_basis, sk_world_basis, zombie.l_leg_bone, _spring_rot.get(zombie.l_leg_bone, no_rot) * 1.15 + leg_l_mod + kneel_ll + sh_ll + x_ll)
		_rotate_bone_char(sk, rig_basis, sk_world_basis, zombie.r_upleg_bone, _spring_rot.get(zombie.r_upleg_bone, no_rot) + leg_r_mod * 0.4 + kneel_ur + sh_ur + x_ur - x_pelvis)
		_rotate_bone_char(sk, rig_basis, sk_world_basis, zombie.r_leg_bone, _spring_rot.get(zombie.r_leg_bone, no_rot) * 1.15 + leg_r_mod + kneel_lr + sh_lr + x_lr)

		if _run_k > 0.002:
			# the Runner's sprint or a walker's / heavy's walk: the legs reached to their planted feet
			_hold_limb_lengths(sk) # (the reach works on the legs' true lengths)
			_apply_sprint_legs(sk, sk_world_basis)

		if has_guard and not zombie.dismembered.has("ARM_L"):
			_apply_shield_guard(sk, rig_basis, sk_world_basis, zombie._shield_guard)

		if zombie.variant == Variant.EXPLODER or zombie.variant == Variant.RUNNER:
			_hold_limb_lengths(sk)

		if zombie._palm_pin_w > 0.001 and zombie._rise_t >= 0.0 and not zombie.dismembered.has("ARM_L"):
			_apply_palm_pin(sk, sk_world_basis, minf(zombie._palm_pin_w, 1.0))

		if not zombie.dismembered.is_empty():
			zombie._apply_dismembered_local_scales()

	## Both hands clamped to the temples, elbows flared (the Screamer's shriek). The hand joints are put beside the skull
	## by two-bone reach, so it holds whatever the spine and head are doing under them.
	func _apply_clutch(sk: Skeleton3D, rig_basis: Basis, sk_world_basis: Basis, w: float) -> void:
		var z := zombie
		if z.head_bone < 0:
			return
		var sc: float = z.rig_root.global_transform.basis.get_scale().x
		var head_xf := sk.global_transform * sk.get_bone_global_pose(z.head_bone)
		# the head's own up / left / forward: the character axes carried by however far the head has turned from rest
		var turn := (sk_world_basis * sk.get_bone_global_pose(z.head_bone).basis.orthonormalized()) \
				* (sk_world_basis * sk.get_bone_global_rest(z.head_bone).basis.orthonormalized()).inverse()
		var h_left := (turn * rig_basis.x).normalized()
		var h_up := (turn * rig_basis.y).normalized()
		var h_fwd := (turn * rig_basis.z).normalized()
		for side_i in 2:
			var left := side_i == 0
			if z.dismembered.has("ARM_L" if left else "ARM_R"):
				continue
			var s := 1.0 if left else -1.0
			var wrist := head_xf.origin + (h_up * 0.085 + h_left * (0.135 * s) + h_fwd * 0.035) * sc
			var elbow_out := h_left * s * 1.0 + h_fwd * 0.55 - h_up * 0.35
			_reach_limb(sk, sk_world_basis, z.l_arm_bone if left else z.r_arm_bone, z.l_forearm_bone if left else z.r_forearm_bone,
					z.l_hand_bone if left else z.r_hand_bone, wrist, elbow_out, w)

	## Both hands clamped over a belly wound, elbows out (the gut double-over). The wrists are put on the front of the
	## belly by two-bone reach, in the trunk's own frame, so they stay on the wound however far the body folds over it.
	func _apply_gut_clutch(sk: Skeleton3D, rig_basis: Basis, sk_world_basis: Basis, w: float) -> void:
		var z := zombie
		var b := z.spine_bone
		var b1 := z.spine1_bone
		if b < 0 or b1 < 0:
			return
		var sc: float = z.rig_root.global_transform.basis.get_scale().x
		var gx := sk.global_transform
		# the trunk's own left / up / forward: the character axes carried by however far the lower spine has turned
		var turn := (sk_world_basis * sk.get_bone_global_pose(b1).basis.orthonormalized()) \
				* (sk_world_basis * sk.get_bone_global_rest(b1).basis.orthonormalized()).inverse()
		var t_left := (turn * rig_basis.x).normalized()
		var t_up := (turn * rig_basis.y).normalized()
		var t_fwd := (turn * rig_basis.z).normalized()
		var belly := (gx * sk.get_bone_global_pose(b).origin).lerp(gx * sk.get_bone_global_pose(b1).origin, 0.35)
		var depth := 0.15
		if z.variant == Variant.EXPLODER:
			depth = 0.25 # round the swollen gut
		elif z.variant == Variant.RUNNER:
			depth = 0.12
		elif z._is_heavy():
			depth = 0.19
		var t := float(Time.get_ticks_msec()) * 0.001 + z._twitch_seed
		var shake := sin(t * 29.0) * 0.008 + sin(t * 47.0) * 0.005 # the grip trembles on the wound
		for side_i in 2:
			var left := side_i == 0
			if z.dismembered.has("ARM_L" if left else "ARM_R"):
				continue
			if z.disabled_arm_timer > 0.0 and (z.disabled_arm_side < 0) == left:
				continue
			var s := 1.0 if left else -1.0
			# one hand a little higher than the other, both pressed in from the sides, fingers toward the middle
			var wrist := belly + (t_fwd * (depth + shake) + t_left * (0.105 * s) + t_up * (0.035 if left else -0.025)) * sc
			var elbow_out := t_left * s - t_up * 0.55 - t_fwd * 0.25
			_reach_limb(sk, sk_world_basis, z.l_arm_bone if left else z.r_arm_bone, z.l_forearm_bone if left else z.r_forearm_bone,
					z.l_hand_bone if left else z.r_hand_bone, wrist, elbow_out, w)

	## Riot shield raised: elbow tucked down-forward, forearm yawed across the chest so the authored shield faces forward.
	func _apply_shield_guard(sk: Skeleton3D, rig_basis: Basis, sk_world_basis: Basis, w: float) -> void:
		var arm := zombie.l_arm_bone
		var fore := zombie.l_forearm_bone
		if arm < 0 or fore < 0:
			return
		var up := rig_basis.y.normalized()
		var fwd := rig_basis.z.normalized()
		var left := rig_basis.x.normalized()
		_aim_bone(sk, sk_world_basis, arm, fore, -up * 0.46 + fwd * 0.88 + left * 0.08, w)
		var up_sk := (sk_world_basis.inverse() * up).normalized()
		var rest_g := sk.get_bone_global_rest(fore).basis.orthonormalized()
		var target_g := (Basis(up_sk, PI + SHIELD_GUARD_YAW) * rest_g).orthonormalized()
		var par := sk.get_bone_parent(fore)
		var p_g := sk.get_bone_global_pose(par).basis.orthonormalized() if par >= 0 else Basis.IDENTITY
		var want := Quaternion((p_g.inverse() * target_g).orthonormalized())
		var cur := sk.get_bone_pose_rotation(fore)
		sk.set_bone_pose_rotation(fore, cur.slerp(want, clampf(w, 0.0, 1.0)))


static func prefetch_baked_assets(variants: Array = []) -> void:
	if OS.has_feature("web"):
		return
	var keys: Array = variants if not variants.is_empty() else BAKED_PATHS.keys()
	for v in keys:
		if BAKED_PATHS.has(v):
			TextureDedup.prefetch(str(BAKED_PATHS[v]))
		if KIT_PATHS.has(v):
			for kp: String in (KIT_PATHS[v] as Array):
				TextureDedup.prefetch(kp, "PackedScene")


static func preload_baked_assets(variants: Array = []) -> void:
	_ensure_audio_loaded()
	var keys: Array = variants if not variants.is_empty() else BAKED_PATHS.keys()
	var loaded_by_path: Dictionary = {}
	for v in keys:
		if not BAKED_PATHS.has(v):
			continue
		var bp: String = BAKED_PATHS[v]
		if _baked_scene_cache.has(v):
			loaded_by_path[bp] = _baked_scene_cache[v]
			continue
		if loaded_by_path.has(bp):
			_baked_scene_cache[v] = loaded_by_path[bp]
		elif ResourceLoader.exists(bp):
			var pk = TextureDedup.claim(bp)
			loaded_by_path[bp] = pk
			_baked_scene_cache[v] = pk


static func release_static_caches(keep_core := false) -> void:
	_kit_cache.clear()
	_skinned_kit_cache.clear()
	_kit_mat_cache.clear()
	_palette_cache.clear()
	_scene_cache.clear()
	_norm_cache.clear()
	_skin_repaired.clear()
	if not keep_core:
		_baked_scene_cache.clear()
		_stump_scene = null
		_eye_glint_mesh = null
		_eye_glint_mat = null
		_shock_arc_mat = null
		_burn_fire_shader = null
		_burn_fire_tex = null
		_burn_shell_shader = null
		_growl_streams.clear()
		_snarl_streams.clear()
		_pain_streams.clear()
		_death_stream = null
		_body_fall_stream = null
		_audio_loaded = false
		_sfx_spit_charge = null
		_sfx_butcher_roar = null
		_sfx_butcher_cleave = null
		_sfx_siege_stomp = null
		_sfx_siege_vent = null
		_sfx_spit = null
		_sfx_scream = null
		_sfx_grab = null
		_sfx_pounce = null
		_sfx_armor = null
		_sfx_visor = null
		_sfx_helmet_break = null
		_sfx_shield_clang = null
		_sfx_dog_bark = null
		_sfx_dog_snarl = null
		_sfx_stalker_roar = null
		_sfx_runner_shrieks.clear()
		_sfx_runner_pant = null
		_extra_audio_loaded = false
		_sfx_heavy_steps.clear()
		_heavy_steps_loaded = false
		_sfx_wall_slam = null
		_sfx_electrocute = null
		_electrocute_loaded = false
		_burn_crackle_stream = null
		_sfx_stair_thuds.clear()
		_sfx_neck_crack = null
		_sfx_dormant_scrape = null


static func _get_scene(path: String) -> PackedScene:
	if not _scene_cache.has(path):
		# The web export drops the raw zombie base GLBs when their baked .scn exists (tools/export_web.py), so a
		# fallback path may be absent there: answer null instead of logging a load error.
		_scene_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _scene_cache[path]


static func _ensure_audio_loaded() -> void:
	if _audio_loaded:
		return
	_audio_loaded = true
	for p in ["res://assets/audio/zombie_growl_a.wav", "res://assets/audio/zombie_growl_b.wav", "res://assets/audio/zombie_growl.wav"]:
		if ResourceLoader.exists(p):
			_growl_streams.append(load(p))
			if _growl_streams.size() >= 2:
				break
	for p in ["res://assets/audio/zombie_attack_snarl_a.wav", "res://assets/audio/zombie_attack_snarl_b.wav"]:
		if ResourceLoader.exists(p):
			_snarl_streams.append(load(p))
	for p in ["res://assets/audio/zombie_pain_a.wav", "res://assets/audio/zombie_pain_b.wav"]:
		if ResourceLoader.exists(p):
			_pain_streams.append(load(p))
	if ResourceLoader.exists("res://assets/audio/zombie_death.wav"):
		_death_stream = load("res://assets/audio/zombie_death.wav")
	if ResourceLoader.exists("res://assets/audio/body_fall.wav"):
		_body_fall_stream = load("res://assets/audio/body_fall.wav")


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	_nav_ray_tick = int(get_instance_id()) & 3
	match variant:
		Variant.TACTICAL_SOLDIER:
			_is_tactical = true
			max_health = 155.0
			move_speed = 2.05
			attack_damage = 22.0
			poise_max = 90.0
			_windup_dur = 0.55
			_strike_dur = 0.16
			_recover_dur = 0.70
			_trigger_range = 1.95
			_lunge_speed = 3.8
			_chest_armor_mult = 0.75
			_impulse_scale = 0.62
			_model_scale_val = 1.14
		Variant.ASYLUM_PATIENT:
			_is_tactical = false
			max_health = 100.0
			move_speed = 2.35
			attack_damage = 18.0
			poise_max = 55.0
			_windup_dur = 0.45
			_strike_dur = 0.14
			_recover_dur = 0.55
			_trigger_range = 1.85
			_lunge_speed = 4.3
			_chest_armor_mult = 1.0
			_impulse_scale = 1.0
			_model_scale_val = 1.02
		Variant.RUNNER:
			_is_tactical = false
			max_health = 72.0
			move_speed = 3.60
			attack_damage = 14.0
			poise_max = 35.0
			_windup_dur = 0.34
			_strike_dur = 0.12
			_recover_dur = 0.48
			_trigger_range = 2.25
			_lunge_speed = 6.2
			_chest_armor_mult = 1.0
			_impulse_scale = 1.35
			_model_scale_val = 0.99
		Variant.BRUISER:
			_is_tactical = true
			max_health = 400.0 # above the Butcher tier: the riot armour soaks, the helmet must be knocked off first
			move_speed = 1.68
			attack_damage = 36.0
			poise_max = 175.0
			_windup_dur = 0.68
			_strike_dur = 0.20
			_recover_dur = 0.85
			_trigger_range = 2.15
			_lunge_speed = 4.6
			_chest_armor_mult = 0.52
			_impulse_scale = 0.32
			_model_scale_val = 1.14 * 1.18
		Variant.SHIELD_TROOPER:
			_is_tactical = true
			max_health = 290.0
			move_speed = 1.82 # a steady, braced advance behind the shield
			attack_damage = 26.0
			poise_max = 150.0
			_windup_dur = 0.58
			_strike_dur = 0.18
			_recover_dur = 0.72
			_trigger_range = 2.0
			_lunge_speed = 3.4
			_chest_armor_mult = 0.80
			_impulse_scale = 0.42
			_model_scale_val = 1.14 * 1.04
			kill_points = 220
			_shield_hp = 260.0
			_shield_max = 260.0
			_shield_guard = 1.0
		Variant.HELLHOUND:
			_is_tactical = false
			max_health = 85.0
			move_speed = 5.4
			attack_damage = 16.0
			poise_max = 34.0
			_windup_dur = 0.30
			_strike_dur = 0.12
			_recover_dur = 0.42
			_trigger_range = 1.75
			_lunge_speed = 7.2
			_chest_armor_mult = 1.0
			_impulse_scale = 1.4
			_model_scale_val = 1.0
			kill_points = 140
			_special_cd = randf_range(0.8, 1.8)
		Variant.EXPLODER:
			_is_tactical = false
			max_health = 82.0
			move_speed = 2.95
			attack_damage = 28.0
			poise_max = 42.0
			_windup_dur = 0.42
			_strike_dur = 0.14
			_recover_dur = 0.55
			_trigger_range = 2.10
			_lunge_speed = 4.8
			_chest_armor_mult = 1.15
			_impulse_scale = 1.10
			_model_scale_val = 1.12 # swollen gut / chest / shoulder humps: reads bulky, still fits doorways
			kill_points = 120
		Variant.SPITTER:
			_is_tactical = false
			max_health = 88.0
			move_speed = 2.25
			attack_damage = 14.0
			poise_max = 40.0
			_windup_dur = 0.50
			_strike_dur = 0.14
			_recover_dur = 0.60
			_trigger_range = 1.80
			_lunge_speed = 3.6
			_chest_armor_mult = 1.0
			_impulse_scale = 1.05
			_model_scale_val = 1.02
			kill_points = 130
			_special_cd = randf_range(0.8, 2.0)
		Variant.SCREAMER:
			_is_tactical = false
			max_health = 95.0 # frail glass cannon: fast, loud, never tanky
			move_speed = 3.05
			attack_damage = 15.0
			poise_max = 38.0
			_windup_dur = 0.36
			_strike_dur = 0.12
			_recover_dur = 0.50
			_trigger_range = 2.05
			_lunge_speed = 5.4
			_chest_armor_mult = 1.0
			_impulse_scale = 1.25
			_model_scale_val = 0.94 # gaunt 0.92x banshee frame
			kill_points = 150
			_special_cd = randf_range(0.4, 1.2)
		Variant.BUTCHER:
			_is_tactical = true
			max_health = 420.0 # tankier brawler, still under the Siege Brute's 480 HP + 0.42 boiler armour
			move_speed = 2.05
			attack_damage = 30.0
			poise_max = 220.0
			_windup_dur = 0.62
			_strike_dur = 0.20
			_recover_dur = 0.80
			_trigger_range = 2.35
			_lunge_speed = 3.6
			_chest_armor_mult = 0.72 # thick leather apron over heavy muscle (stays > 0.7: no armour-block spark)
			_impulse_scale = 0.30
			_model_scale_val = 1.14 * 1.24
			kill_points = 240
			_special_cd = randf_range(0.5, 1.4)
		Variant.SIEGE_BRUTE:
			_is_tactical = true
			max_health = 560.0
			move_speed = 1.72
			attack_damage = 34.0
			poise_max = 240.0
			_windup_dur = 0.72
			_strike_dur = 0.22
			_recover_dur = 0.90
			_trigger_range = 2.40
			_lunge_speed = 3.4
			_chest_armor_mult = 0.42
			_impulse_scale = 0.22
			_model_scale_val = 1.14 * 1.32
			kill_points = 340
			_back_tank_hp = 150.0
			_special_cd = randf_range(0.8, 2.0)
	if variant == Variant.BRUISER:
		kill_points = 250
		_special_cd = randf_range(0.8, 2.0)
	elif variant == Variant.RUNNER:
		kill_points = 110
		_special_cd = randf_range(1.0, 3.0)
		var is_baking_init: bool = Engine.get_main_loop() != null and Engine.get_main_loop().has_meta("baking_zombies")
		if not is_baking_init:
			_model_scale_val = 0.99 * 0.94
	_strafe_sign = 1.0 if (int(get_instance_id()) % 2 == 0) else -1.0
	health = max_health
	anim_phase = randf() * TAU
	var cad := RandomNumberGenerator.new()
	cad.seed = hash(int(get_instance_id()))
	_gait_rate = cad.randf_range(0.90, 1.10)
	_gait_asym = cad.randf_range(-0.38, 0.38)
	_neck_cant = cad.randf_range(-0.11, 0.11)
	_twitch_seed = cad.randf() * 100.0
	_twitch_cd = cad.randf_range(1.0, 4.0)
	# drawn after everything above, so the older per-body values keep the numbers they always had
	_runner_pitch = cad.randf_range(0.90, 1.10)
	_runner_burst_cd = cad.randf_range(0.8, 2.2)
	growl_timer = randf_range(1.2, 4.5)
	set_process(false) # only a sleeper holding its pose ticks _process (its breathing)
	_build_body()
	_setup_audio()
	if not _all_zombies.has(self):
		_all_zombies.append(self)


func _find_node_of_type(root: Node, type_name: String) -> Node:
	if root.get_class() == type_name:
		return root
	for c in root.get_children():
		var f := _find_node_of_type(c, type_name)
		if f:
			return f
	return null


func _strip_junk_nodes(n: Node) -> void:
	for c in n.get_children():
		if c is Camera3D or c is Light3D:
			c.queue_free()
		else:
			_strip_junk_nodes(c)


func _accum_local_to(node: Node3D, ancestor: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node = node
	while cur != null and cur != ancestor:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf


func _reset_node_transforms_to_sk(cur: Node, sk: Skeleton3D) -> void:
	if cur is Node3D:
		(cur as Node3D).transform = Transform3D.IDENTITY
	if cur == sk:
		return
	for c in cur.get_children():
		_reset_node_transforms_to_sk(c, sk)


static func _upgrade_zombie_material(mat: Material, zv: int = Variant.TACTICAL_SOLDIER) -> Material:
	if mat is ShaderMaterial:
		return mat
	if not (mat is StandardMaterial3D):
		return mat
	var src := mat as StandardMaterial3D
	var id := src.resource_name.to_lower()
	if "necroticdermis" in id or "leozombieflesh" in id:
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/zombie_necrotic_skin.gdshader")
		sm.set_shader_parameter("detail_normal_tex", load("res://assets/textures/zombie_pores_normal.png"))
		if "necroticdermis" in id:
			sm.set_shader_parameter("albedo_tex", load("res://assets/textures/tactical_dermis_clean.jpg"))
			sm.set_shader_parameter("has_albedo_tex", true)
			sm.set_shader_parameter("is_head", true)
			sm.set_shader_parameter("albedo_gamma", 0.85)
			sm.set_shader_parameter("skin_tint", Color(0.96, 0.94, 0.92))
			sm.set_shader_parameter("blood_wetness", 0.86)
		else:
			if src.albedo_texture:
				sm.set_shader_parameter("albedo_tex", src.albedo_texture)
				sm.set_shader_parameter("has_albedo_tex", true)
			else:
				sm.set_shader_parameter("has_albedo_tex", false)
			sm.set_shader_parameter("is_head", false)
			sm.set_shader_parameter("albedo_gamma", 0.84)
			sm.set_shader_parameter("skin_tint", Color(0.96, 0.94, 0.92))
			sm.set_shader_parameter("blood_wetness", 0.84 if zv == Variant.ASYLUM_PATIENT else 0.88)
		if src.normal_texture:
			sm.set_shader_parameter("normal_tex", src.normal_texture)
			sm.set_shader_parameter("has_normal_tex", true)
		else:
			sm.set_shader_parameter("has_normal_tex", false)
		sm.set_shader_parameter("detail_uv_scale", 11.0)
		sm.set_shader_parameter("detail_strength", 0.72)
		sm.set_shader_parameter("gore_seed", float(zv) * 1.73)
		return sm
	elif "oldivory" in id:
		var jm := ShaderMaterial.new()
		jm.shader = load("res://shaders/zombie_jaw_gums.gdshader")
		jm.set_shader_parameter("has_albedo_tex", src.albedo_texture != null)
		if src.albedo_texture:
			jm.set_shader_parameter("albedo_tex", src.albedo_texture)
		jm.set_shader_parameter("has_normal_tex", src.normal_texture != null)
		if src.normal_texture:
			jm.set_shader_parameter("normal_tex", src.normal_texture)
		return jm
	elif "soddenfieldcoat" in id or "leozombierags" in id or "zombiewinterparka" in id or "oilskinwebbing" in id or "ribbedfieldcollar" in id or "foldedparkahood" in id or "coat" in id or "parka" in id or "rags" in id or "collar" in id or "webbing" in id:
		var gm := ShaderMaterial.new()
		gm.shader = load("res://shaders/zombie_tactical_gear.gdshader")
		gm.set_shader_parameter("weave_normal_tex", load("res://assets/textures/tactical_cloth_normal.jpg"))
		if "soddenfieldcoat" in id:
			gm.set_shader_parameter("albedo_tex", load("res://assets/textures/torn_field_canvas.jpg"))
			gm.set_shader_parameter("normal_tex", load("res://assets/textures/torn_field_canvas_normal.jpg"))
			gm.set_shader_parameter("has_albedo_tex", true)
			gm.set_shader_parameter("has_normal_tex", true)
			gm.set_shader_parameter("uv_scale", Vector2.ONE)
			gm.set_shader_parameter("uv_offset", Vector2.ZERO)
			gm.set_shader_parameter("albedo_gamma", 0.88)
			gm.set_shader_parameter("fabric_tint", PALE_CLOTH_TINT_COAT)
			gm.set_shader_parameter("blood_stain_strength", 0.72)
			gm.set_shader_parameter("wet_rain_strength", PALE_CLOTH_WET)
			gm.set_meta("pale_cloth_tuned", true)
		elif "leozombierags" in id:
			gm.set_shader_parameter("albedo_tex", load("res://assets/textures/zombie_cloth_albedo.jpg"))
			gm.set_shader_parameter("normal_tex", src.normal_texture if src.normal_texture else load("res://assets/textures/tactical_cloth_normal.jpg"))
			gm.set_shader_parameter("has_albedo_tex", true)
			gm.set_shader_parameter("has_normal_tex", true)
			gm.set_shader_parameter("uv_scale", Vector2(2.2, 2.2))
			gm.set_shader_parameter("uv_offset", Vector2.ZERO)
			gm.set_shader_parameter("albedo_gamma", 0.90)
			# Pale hospital/asylum trousers & coats: ~0.68x grimy sweat-stained off-white/khaki and a
			# low wet term (cloth roughness >= 0.81, specular <= 0.12) so the co-axial beam never clips them white.
			if zv == Variant.ASYLUM_PATIENT:
				gm.set_shader_parameter("fabric_tint", PALE_CLOTH_TINT_PATIENT)
				gm.set_shader_parameter("blood_stain_strength", 0.88)
			else:
				gm.set_shader_parameter("fabric_tint", PALE_CLOTH_TINT_RUNNER)
				gm.set_shader_parameter("blood_stain_strength", 0.78)
			gm.set_shader_parameter("wet_rain_strength", PALE_CLOTH_WET)
			gm.set_meta("pale_cloth_tuned", true)
		else:
			gm.set_shader_parameter("albedo_tex", src.albedo_texture if src.albedo_texture else load("res://assets/textures/tactical_cloth_normal.jpg"))
			gm.set_shader_parameter("normal_tex", src.normal_texture if src.normal_texture else load("res://assets/textures/tactical_cloth_normal.jpg"))
			gm.set_shader_parameter("has_albedo_tex", src.albedo_texture != null)
			gm.set_shader_parameter("has_normal_tex", true)
			gm.set_shader_parameter("uv_scale", Vector2(src.uv1_scale.x, src.uv1_scale.y))
			gm.set_shader_parameter("uv_offset", Vector2(src.uv1_offset.x, src.uv1_offset.y))
			if "oilskinwebbing" in id:
				gm.set_shader_parameter("albedo_gamma", 0.82)
				gm.set_shader_parameter("fabric_tint", Color(0.56, 0.58, 0.52))
				gm.set_shader_parameter("blood_stain_strength", 0.58)
			elif "zombiewinterparka" in id or "parka" in id:
				gm.set_shader_parameter("albedo_gamma", 0.56)
				gm.set_shader_parameter("fabric_tint", Color(0.86, 0.90, 0.84))
				gm.set_shader_parameter("blood_stain_strength", 0.64)
			else:
				gm.set_shader_parameter("albedo_gamma", 0.80)
				gm.set_shader_parameter("fabric_tint", Color(0.66, 0.68, 0.62))
				gm.set_shader_parameter("blood_stain_strength", 0.68)
		gm.set_shader_parameter("seed_offset", float(zv) * 2.11)
		return gm

	var m := src.duplicate() as StandardMaterial3D
	if "foggedeye0" in id:
		m.albedo_color = Color(0.015, 0.015, 0.020)
		m.roughness = 0.02
		m.metallic = 0.0
		m.metallic_specular = 0.85
		m.clearcoat_enabled = true
		m.clearcoat = 1.0
		m.clearcoat_roughness = 0.02
	elif "foggedeye1" in id:
		m.albedo_color = Color(0.28, 0.34, 0.32)
		m.roughness = 0.025
		m.metallic = 0.0
		m.metallic_specular = 0.82
		m.clearcoat_enabled = true
		m.clearcoat = 1.0
		m.clearcoat_roughness = 0.025
	elif "foggedeye" in id:
		m.albedo_color = Color(0.66, 0.54, 0.48)
		m.roughness = 0.035
		m.metallic = 0.0
		m.metallic_specular = 0.78
		m.clearcoat_enabled = true
		m.clearcoat = 1.0
		m.clearcoat_roughness = 0.03
	elif "smokedvisor" in id:
		m.albedo_color = Color(0.06, 0.07, 0.08)
		m.roughness = 0.12
		m.metallic = 0.12
		m.metallic_specular = 0.70
		m.clearcoat_enabled = true
		m.clearcoat = 0.85
		m.clearcoat_roughness = 0.05
	elif "frostedpile" in id:
		m.albedo_color = Color(0.56, 0.58, 0.62)
		m.roughness = 0.94
		m.metallic = 0.0
		m.metallic_specular = 0.08
		m.rim_enabled = true
		m.rim = 0.32
		m.rim_tint = 0.45
	elif "visor" in id or "goog" in id or "rubber" in id:
		m.albedo_color = Color(0.24, 0.24, 0.25)
		m.roughness = 0.74
		m.metallic = 0.0
		m.metallic_specular = 0.14
	return m


## Baked zombie scenes (assets/baked/*.scn) carry the cloth ShaderMaterials saved at bake time, so
## re-apply the pale-cloth tuning to them at spawn. Materials are shared through the PackedScene
## cache, so each one is tuned once (meta flag) and later spawns skip it.
static func _retune_baked_pale_cloth(root: Node, zv: int) -> void:
	if root == null:
		return
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var sm := mi.get_surface_override_material(s) as ShaderMaterial
			if sm == null:
				sm = mi.mesh.surface_get_material(s) as ShaderMaterial
			if sm == null or sm.has_meta("pale_cloth_tuned") or sm.shader == null or sm.shader.resource_path != GEAR_SHADER_PATH:
				continue
			var alb := sm.get_shader_parameter("albedo_tex") as Texture2D
			var alb_path := alb.resource_path if alb else ""
			if alb_path == RAGS_ALBEDO_PATH:
				sm.set_shader_parameter("fabric_tint", PALE_CLOTH_TINT_PATIENT if zv == Variant.ASYLUM_PATIENT else PALE_CLOTH_TINT_RUNNER)
			elif alb_path == SODDEN_COAT_ALBEDO_PATH:
				sm.set_shader_parameter("fabric_tint", PALE_CLOTH_TINT_COAT)
			else:
				continue
			sm.set_shader_parameter("wet_rain_strength", PALE_CLOTH_WET)
			sm.set_meta("pale_cloth_tuned", true)


static func _bake_unit_mesh(src: Mesh, scl: float, zv: int, to_sk: Transform3D) -> ArrayMesh:
	var im := ImporterMesh.new()
	for s in src.get_surface_count():
		var arrays := src.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES] if arrays[Mesh.ARRAY_BONES] != null else PackedInt32Array()
		var vc := verts.size()
		var uv2 := PackedVector2Array()
		uv2.resize(vc)
		var cols := PackedColorArray()
		cols.resize(vc)
		var n_basis := to_sk.basis.orthonormalized()
		for i in vc:
			var vs := verts[i] * scl
			verts[i] = vs
			var r_p := to_sk * vs
			var ny := 1.0
			if norms.size() == vc:
				ny = (n_basis * norms[i]).normalized().y
			uv2[i] = Vector2(r_p.x, r_p.y)
			cols[i] = Color(clampf((r_p.z + 1.5) / 3.0, 0.0, 1.0), clampf(ny * 0.5 + 0.5, 0.0, 1.0), 1.0, 1.0)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
		arrays[Mesh.ARRAY_COLOR] = cols
		var stride := (bones.size() / vc) if (vc > 0 and not bones.is_empty()) else 0
		var flags := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if stride == 8 else 0
		var mat := _upgrade_zombie_material(src.surface_get_material(s), zv)
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, mat, "", flags)
	im.generate_lods(45.0, 25.0, [])
	return im.get_mesh()


func _build_body() -> void:
	if variant == Variant.HELLHOUND:
		_build_hound_body()
		return
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.48 if _is_heavy() else (0.40 if _is_tactical else 0.38)
	cap.height = 2.08 if variant == Variant.BRUISER else (2.16 if variant == Variant.BUTCHER else (2.28 if variant == Variant.SIEGE_BRUTE else (1.88 if _is_tactical else 1.78)))
	col.shape = cap
	col.position = Vector3(0, cap.height * 0.5, 0)
	add_child(col)
	_body_col = col

	rig_root = Node3D.new()
	add_child(rig_root)

	var is_baking: bool = Engine.get_main_loop() != null and Engine.get_main_loop().has_meta("baking_zombies")
	var packed: PackedScene = null
	var used_baked := false
	if not is_baking:
		if _baked_scene_cache.has(variant):
			packed = _baked_scene_cache[variant]
			used_baked = (packed != null)
		elif BAKED_PATHS.has(variant) and ResourceLoader.exists(BAKED_PATHS[variant]):
			packed = load(BAKED_PATHS[variant])
			if packed:
				_baked_scene_cache[variant] = packed
				used_baked = true
	if variant == Variant.BRUISER and used_baked:
		# Uniform scale (natively supported by Jolt CapsuleShape3D with ZERO physics errors!)
		rig_root.scale = Vector3.ONE * 1.18
	elif variant == Variant.SCREAMER and used_baked:
		rig_root.scale = Vector3.ONE * 0.92 # gaunt banshee frame (kept uniform: ragdoll bodies cannot take a non-uniform scale)
	elif variant == Variant.SHIELD_TROOPER and used_baked:
		rig_root.scale = Vector3.ONE * 1.04
	elif variant == Variant.SPITTER and used_baked:
		rig_root.scale = Vector3.ONE * 1.03
	elif variant == Variant.BUTCHER and used_baked:
		rig_root.scale = Vector3.ONE * 1.24
	elif variant == Variant.SIEGE_BRUTE and used_baked:
		rig_root.scale = Vector3.ONE * 1.32
	elif variant == Variant.RUNNER and used_baked:
		rig_root.scale = Vector3.ONE * 0.94 # gaunt, wiry sprinter frame (uniform: ragdoll bodies need it)
	elif variant == Variant.EXPLODER and used_baked:
		rig_root.scale = Vector3.ONE * 1.12 # heavy, bloated frame (uniform: ragdoll bodies need it); the gut swells further per bone
	if packed == null:
		var glb_path := "res://assets/models/zombie_tactical.glb" if _is_tactical else "res://assets/models/zombie_runner.glb"
		packed = _get_scene(glb_path)
	if packed:
		model_inst = packed.instantiate()
		if not used_baked:
			_strip_junk_nodes(model_inst)
		else:
			# The patient scene is shared by Exploder/Spitter/Screamer and was baked as ASYLUM_PATIENT
			var baked_zv: int = Variant.ASYLUM_PATIENT if "patient" in str(BAKED_PATHS.get(variant, "")) else variant
			_retune_baked_pale_cloth(model_inst, baked_zv)
			_apply_variant_palette(model_inst)
		rig_root.add_child(model_inst)

		anim_player = _find_node_of_type(model_inst, "AnimationPlayer") as AnimationPlayer
		skeleton = _find_node_of_type(model_inst, "Skeleton3D") as Skeleton3D
		if skeleton:
			if not used_baked:
				_apply_unit_meter_rig()
			_resolve_bones()
			if _is_tactical and skin_repair_enabled:
				_repair_stray_limb_weights(model_inst)
			_collect_shadow_meshes()
			var mod := ZombieSkeletonModifier.new()
			mod.name = "LocationalReactionMod"
			mod.setup(self)
			skeleton.add_child(mod)
			sk_mod = mod
		_play_horror_anim("walk", randf() * 1.4)
		if not is_baking:
			_setup_variant_identity()


## Heavy variants share the bruiser's rules: never knocked flat, never crawl, never grab, shrug off shoves.
func _is_heavy() -> bool:
	return variant == Variant.BRUISER or variant == Variant.BUTCHER or variant == Variant.SIEGE_BRUTE or is_boss \
		or (variant == Variant.SHIELD_TROOPER and _shield_hp > 0.0 and not _shield_broken)


## Per-variant palettes so silhouettes read at 15-20 m: the Runner's ash-grey skin and charcoal/rust rags,
## the Spitter's jaundiced olive skin and hazmat-ochre cloth. The baked scenes share their materials with the
## Asylum Patient, so each variant gets its own cached duplicates (made once per source material).
const VARIANT_PALETTES := {
	# Runner: starved, bloodless grey-white pallor with dark necrotic veining and sunken black eye hollows, so it pops
	# hard in a flashlight beam; blood-soaked rags
	Variant.RUNNER: {"skin": Color(1.08, 1.08, 1.12), "skin_gamma": 0.72, "skin_desat": 0.82, "cloth": Color(0.22, 0.12, 0.10), "cloth_blood": 1.0,
		"veins": 0.55, "vein_tint": Color(0.34, 0.24, 0.30), "hollow": 0.55},
	# Bloater: bruised, livid greenish-grey bloat with sickly ochre mottling and dark green-black gas veining
	Variant.EXPLODER: {"skin": Color(1.02, 1.04, 0.80), "skin_gamma": 0.76, "skin_desat": 0.35, "cloth": Color(0.50, 0.46, 0.34), "cloth_blood": 0.85,
		"veins": 0.46, "vein_tint": Color(0.46, 0.58, 0.34), "hollow": 0.60},
	Variant.SPITTER: {"skin": Color(0.84, 0.92, 0.50), "skin_gamma": 0.88, "cloth": Color(0.46, 0.37, 0.15), "cloth_blood": 0.60},
	# Banshee: bloodless, waxy, hollow-eyed pallor (lifted gamma + heavy desaturation) under the grey-olive gown
	Variant.SCREAMER: {"skin": Color(0.97, 0.96, 1.0), "skin_gamma": 0.74, "skin_desat": 0.88, "cloth": Color(0.44, 0.46, 0.40), "cloth_blood": 1.0},
}
static var _palette_cache: Dictionary = {} # "variant:material id" -> ShaderMaterial


func _apply_variant_palette(root: Node) -> void:
	if not VARIANT_PALETTES.has(variant) or root == null:
		return
	var pal: Dictionary = VARIANT_PALETTES[variant]
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for si in mi.mesh.get_surface_count():
			var src := mi.get_surface_override_material(si) as ShaderMaterial
			if src == null:
				src = mi.mesh.surface_get_material(si) as ShaderMaterial
			if src == null or src.shader == null:
				continue
			var sp := src.shader.resource_path
			var is_skin := sp.ends_with("zombie_necrotic_skin.gdshader")
			var is_cloth := sp == GEAR_SHADER_PATH
			if not is_skin and not is_cloth:
				continue
			var key := "%d:%d" % [variant, src.get_instance_id()]
			var dup: ShaderMaterial = _palette_cache.get(key)
			if dup == null:
				dup = src.duplicate() as ShaderMaterial
				if is_skin:
					dup.set_shader_parameter("skin_tint", pal["skin"])
					dup.set_shader_parameter("albedo_gamma", float(pal["skin_gamma"]))
					dup.set_shader_parameter("skin_desat", float(pal.get("skin_desat", 0.0)))
					if pal.has("veins"):
						dup.set_shader_parameter("vein_strength", float(pal["veins"]))
						dup.set_shader_parameter("vein_tint", pal["vein_tint"])
					if pal.has("hollow"):
						dup.set_shader_parameter("socket_hollow", float(pal["hollow"]))
					if pal.has("blood"):
						dup.set_shader_parameter("blood_wetness", float(pal["blood"]))
				else:
					dup.set_shader_parameter("fabric_tint", pal["cloth"])
					dup.set_shader_parameter("blood_stain_strength", float(pal["cloth_blood"]))
				_palette_cache[key] = dup
			mi.set_surface_override_material(si, dup)


func _attach_exploder_visuals() -> void:
	var cluster := Node3D.new()
	cluster.name = "ExploderPustules"
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.84, 0.30, 0.06)
	mat.roughness = 0.32
	if ResourceLoader.exists("res://assets/textures/zombie_pores_normal.png"):
		mat.normal_enabled = true
		mat.normal_texture = load("res://assets/textures/zombie_pores_normal.png")
		mat.normal_scale = 1.6
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.42, 0.06)
	mat.emission_energy_multiplier = 2.6
	for spec in [
		[Vector3(0.0, 0.02, 0.14), Vector3(0.19, 0.24, 0.16)],
		[Vector3(-0.11, -0.05, 0.11), Vector3(0.13, 0.15, 0.12)],
		[Vector3(0.10, 0.08, 0.10), Vector3(0.12, 0.14, 0.11)],
	]:
		var lob := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.5; sm.height = 1.0; sm.radial_segments = 14; sm.rings = 8
		sm.material = mat
		lob.mesh = sm
		lob.position = spec[0]
		lob.scale = spec[1]
		lob.layers = 8
		lob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cluster.add_child(lob)
	if skeleton and spine2_bone >= 0:
		var ba := BoneAttachment3D.new()
		ba.bone_name = skeleton.get_bone_name(spine2_bone)
		ba.add_child(cluster)
		skeleton.add_child(ba)
		_exploder_attach = ba
	else:
		cluster.position = Vector3(0.0, 1.16, 0.14)
		rig_root.add_child(cluster)
	_exploder_sac = cluster

func _collect_shadow_meshes() -> void:
	_shadow_meshes.clear()
	_body_meshes.clear()
	if model_inst == null:
		return
	for mn in model_inst.find_children("*", "GeometryInstance3D", true, false):
		var gi := mn as GeometryInstance3D
		if gi is MeshInstance3D:
			_body_meshes.append(gi as MeshInstance3D)
		gi.layers = 8
		gi.lod_bias = 1.0
		gi.visibility_range_end = 0.0
		gi.extra_cull_margin = 0.5
		gi.custom_aabb = AABB(Vector3(-1.4, -0.4, -1.4), Vector3(2.8, 2.8, 2.8))
		var lname := str(gi.name).to_lower()
		if lname.begins_with("skigoggle") or "winterhelmet" in lname:
			gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			_shadow_meshes.append(gi)


func _set_shadow_casting(enabled: bool) -> void:
	var mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if enabled else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for gi in _shadow_meshes:
		if is_instance_valid(gi) and gi.cast_shadow != mode:
			gi.cast_shadow = mode


func _exit_tree() -> void:
	if is_queued_for_deletion():
		# Cleaned up with a thrown melee weapon still buried in it: hand the weapon back NOW, before the bone
		# attachment holding it is freed with this body
		var gmn := _get_game_manager()
		var pl = gmn.get("player") if gmn else null
		if pl != null and is_instance_valid(pl) and (pl as Object).has_method("release_thrown_from_host"):
			pl.release_thrown_from_host(self)
	if _burn_shell_on:
		_attach_burn_shell(false)
	if VFXManager.instance:
		VFXManager.instance.clear_burning(get_instance_id())
	_on_runner_pant_done()
	_all_zombies.erase(self)
	_active_ragdolls.erase(self)
	_corpses.erase(self)


func _apply_unit_meter_rig() -> void:
	var sk := skeleton
	var bc := sk.get_bone_count()
	if not _norm_cache.has(variant):
		# First spawn of this variant computes and caches normalized meshes, skins, rests, and anims once
		if _is_tactical and bc > 0 and "_rootjoint" in sk.get_bone_name(0).to_lower():
			sk.set_bone_rest(0, Transform3D(Basis().scaled(Vector3(0.01, 0.01, 0.01)), Vector3.ZERO))
			sk.set_bone_pose_scale(0, Vector3(0.01, 0.01, 0.01))
			sk.set_bone_pose_position(0, Vector3.ZERO)

		var sk_rel := _accum_local_to(sk, rig_root)
		var sk_with_target := Transform3D(Basis().scaled(Vector3.ONE * _model_scale_val), Vector3.ZERO) * sk_rel

		var orig_in_rig: Array[Transform3D] = []
		orig_in_rig.resize(bc)
		var unit_in_rig: Array[Transform3D] = []
		unit_in_rig.resize(bc)
		var bone_scales: Array[Vector3] = []
		bone_scales.resize(bc)
		for b in bc:
			var p := sk.get_bone_parent(b)
			var lr := sk.get_bone_rest(b)
			var g_rig := (sk_with_target * lr) if p < 0 else (orig_in_rig[p] * lr)
			orig_in_rig[b] = g_rig
			bone_scales[b] = Vector3(g_rig.basis.x.length(), g_rig.basis.y.length(), g_rig.basis.z.length())
			unit_in_rig[b] = Transform3D(g_rig.basis.orthonormalized(), g_rig.origin)

		var rests: Array[Transform3D] = []
		rests.resize(bc)
		for b in bc:
			var p := sk.get_bone_parent(b)
			var new_rest := unit_in_rig[b] if p < 0 else (unit_in_rig[p].affine_inverse() * unit_in_rig[b])
			new_rest.basis = new_rest.basis.orthonormalized()
			rests[b] = new_rest

		var mesh_map := {} # orig Mesh -> normalized ArrayMesh
		var skin_map := {} # orig Skin -> normalized Skin
		var mesh_nodes := model_inst.find_children("*", "MeshInstance3D", true, false)
		for mn in mesh_nodes:
			var mi := mn as MeshInstance3D
			if "eyelash" in str(mi.name).to_lower():
				continue
			var m := mi.mesh
			var skin := mi.skin
			var v_scale := _model_scale_val
			var bone_s0 := bone_scales[0] if bc > 0 else Vector3.ONE * _model_scale_val
			var to_sk := Transform3D.IDENTITY
			if skin and skin.get_bind_count() > 0:
				var bp0 := skin.get_bind_pose(0)
				var bp_scl := bp0.basis.x.length()
				var b0 := skin.get_bind_bone(0)
				if b0 < 0 and not skin.get_bind_name(0).is_empty():
					b0 = sk.find_bone(skin.get_bind_name(0))
				if b0 >= 0 and b0 < bc:
					bone_s0 = bone_scales[b0]
					to_sk = unit_in_rig[b0] * Transform3D(bp0.basis.orthonormalized(), bp0.origin * bone_s0.x)
				v_scale = bone_s0.x * bp_scl

			if m and not mesh_map.has(m):
				mesh_map[m] = _bake_unit_mesh(m, v_scale, variant, to_sk)
			if skin and not skin_map.has(skin):
				var new_skin := Skin.new()
				for j in skin.get_bind_count():
					var b_name := skin.get_bind_name(j)
					var b_idx := skin.get_bind_bone(j)
					if b_idx < 0 and not b_name.is_empty():
						b_idx = sk.find_bone(b_name)
					var bp := skin.get_bind_pose(j)
					var bs := bone_scales[b_idx] if (b_idx >= 0 and b_idx < bc) else bone_s0
					var new_bp := Transform3D(bp.basis.orthonormalized(), bp.origin * bs.x)
					if b_name.is_empty():
						new_skin.add_bind(b_idx, new_bp)
					else:
						new_skin.add_named_bind(b_name, new_bp)
				skin_map[skin] = new_skin

		var norm_lib := AnimationLibrary.new()
		if anim_player:
			var sk_raw_s := sk_rel.basis.x.length() * _model_scale_val
			var sk_path_str := str(model_inst.get_path_to(sk))
			for a_name in anim_player.get_animation_list():
				var src_anim := anim_player.get_animation(a_name)
				if src_anim == null:
					continue
				var anim := src_anim.duplicate() as Animation
				for t in anim.get_track_count():
					var tp := str(anim.track_get_path(t))
					var tt := anim.track_get_type(t)
					var colon := tp.find(":")
					if colon < 0:
						continue
					var bone_name := tp.substr(colon + 1)
					var b_idx := sk.find_bone(bone_name)
					if b_idx < 0:
						continue
					anim.track_set_path(t, NodePath(sk_path_str + ":" + bone_name))
					if tt == Animation.TYPE_SCALE_3D:
						for k in anim.track_get_key_count(t):
							anim.track_set_key_value(t, k, Vector3.ONE)
					elif tt == Animation.TYPE_POSITION_3D:
						var p := sk.get_bone_parent(b_idx)
						var ps := sk_raw_s if p < 0 else bone_scales[p].x
						var is_rj := "_rootjoint" in bone_name.to_lower()
						var is_hips := "hips" in bone_name.to_lower()
						for k in anim.track_get_key_count(t):
							var v: Vector3 = anim.track_get_key_value(t, k)
							if is_rj:
								anim.track_set_key_value(t, k, Vector3.ZERO)
							else:
								var sv := v * ps
								if is_hips:
									sv.x = 0.0; sv.z = 0.0
								anim.track_set_key_value(t, k, sv)
				norm_lib.add_animation(a_name, anim)

		_norm_cache[variant] = {
			"rests": rests,
			"meshes": mesh_map,
			"skins": skin_map,
			"lib": norm_lib,
		}

	var cache: Dictionary = _norm_cache[variant]
	var cached_rests: Array = cache["rests"]
	var cached_meshes: Dictionary = cache["meshes"]
	var cached_skins: Dictionary = cache["skins"]
	var cached_lib: AnimationLibrary = cache["lib"]

	var all_meshes := model_inst.find_children("*", "MeshInstance3D", true, false)
	_reset_node_transforms_to_sk(model_inst, sk)
	model_inst.transform = Transform3D.IDENTITY

	for b in bc:
		sk.set_bone_rest(b, cached_rests[b])
		sk.set_bone_pose(b, cached_rests[b])

	_body_meshes.clear()
	for mn in all_meshes:
		var mi := mn as MeshInstance3D
		if "eyelash" in str(mi.name).to_lower():
			if mi.get_parent():
				mi.get_parent().remove_child(mi)
			mi.free()
			continue
		if mi.get_parent() != sk:
			var kname := mi.name
			mi.get_parent().remove_child(mi)
			sk.add_child(mi)
			mi.name = kname
		mi.transform = Transform3D.IDENTITY
		if mi.mesh and cached_meshes.has(mi.mesh):
			mi.mesh = cached_meshes[mi.mesh]
		if mi.skin and cached_skins.has(mi.skin):
			mi.skin = cached_skins[mi.skin]
		mi.layers = 8
		mi.lod_bias = 1.0
		mi.visibility_range_end = 0.0
		mi.extra_cull_margin = 0.5
		mi.custom_aabb = AABB(Vector3(-1.4, -0.4, -1.4), Vector3(2.8, 2.8, 2.8))
		_body_meshes.append(mi)
		var lname := str(mi.name).to_lower()
		if lname.begins_with("skigoggle") or "winterhelmet" in lname:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	if anim_player:
		anim_player.root_node = anim_player.get_path_to(model_inst)
		for lib_name in anim_player.get_animation_library_list():
			anim_player.remove_animation_library(lib_name)
		anim_player.add_animation_library("", cached_lib)


## The tactical body (zombie_tactical.scn "Object_9", shared by the tactical / bruiser / shield / butcher / siege bodies)
## splits its vest panels, straps, torn sleeves and the rag strips hanging ~30 cm under each T-posed arm between torso
## and arm bones (Spine / Hips 35-100 % on rags that hang off the forearm): they tore apart as the arm swung and
## stretched a fan of shards off the forearm (converging on the stump once the arm was severed). Repaired once per mesh
## resource, in place in its skin buffer (LODs and vertex compression untouched), per connected gear island (welded by
## position) that mixes torso and arm influences:
##  * the rag strips (out along the arm, hanging well below it) cannot deform without cloth simulation: they collapse
##    onto the forearm joint through an extra zero-scale skin bind (degenerate triangles draw nothing);
##  * every other mixed island goes whole to one side - the torso when it lies within the torso width, else whichever
##    side carries more of its weight - so no island can stretch between the two.
## The body skin itself (large islands) keeps its shoulder blend.
static var _skin_repaired := {}
static var skin_repair_enabled := true # review harnesses compare against the shipped weights
const SKIN_ISLAND_MAX := 1500

func _repair_stray_limb_weights(root: Node) -> void:
	for mn in root.find_children("*", "MeshInstance3D", true, false):
		var mi := mn as MeshInstance3D
		if mi.skin == null or not (mi.mesh is ArrayMesh):
			continue
		var key := mi.mesh.get_rid().get_id()
		if _skin_repaired.has(key):
			continue
		var t_us := Time.get_ticks_usec()
		_skin_repaired[key] = 0
		var skin := mi.skin
		var nb := skin.get_bind_count()
		# bind class: 0 other (head, legs, shoulders), 1 torso (spine / hips), 2 / 3 left / right arm chain
		var cls := PackedInt32Array()
		cls.resize(nb)
		var upper := [-1, -1, -1, -1]
		var hand := [-1, -1, -1, -1]
		var org := PackedVector3Array()
		org.resize(nb)
		for bi in nb:
			var bn := str(skin.get_bind_name(bi)).to_lower()
			if bn == "" and skeleton and skin.get_bind_bone(bi) >= 0:
				bn = skeleton.get_bone_name(skin.get_bind_bone(bi)).to_lower()
			org[bi] = skin.get_bind_pose(bi).affine_inverse().origin # bone origin in mesh (bind) space
			var side := 2 if "left" in bn else (3 if "right" in bn else 0)
			if "spine" in bn or "hips" in bn:
				cls[bi] = 1
			elif side > 0 and ("arm" in bn or "hand" in bn) and not ("shoulder" in bn):
				cls[bi] = side
				if "forearm" not in bn and "arm" in bn:
					upper[side] = bi
				elif "hand" in bn and not ("thumb" in bn or "index" in bn or "middle" in bn or "ring" in bn or "pinky" in bn):
					hand[side] = bi
		var mesh := mi.mesh as ArrayMesh
		if mesh.get_aabb().size.x < 1.0 or upper[2] < 0 or upper[3] < 0 or hand[2] < 0 or hand[3] < 0:
			continue # head, goggles, helmet: no arm span, nothing to repair
		var fixed := 0
		var hidden := 0
		var collapse := [-1, -1, -1, -1] # extra zero-scale bind per side (added on first use)
		for s in mesh.get_surface_count():
			var arr := mesh.surface_get_arrays(s)
			var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if arr[Mesh.ARRAY_BONES] == null or arr[Mesh.ARRAY_WEIGHTS] == null or arr[Mesh.ARRAY_INDEX] == null:
				continue
			var BO: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var WE: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var IDX: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var nv := V.size()
			if BO.size() != nv * 4:
				continue
			var sd: PackedByteArray = RenderingServer.mesh_get_surface(mesh.get_rid(), s).get("skin_data", PackedByteArray())
			if sd.size() != nv * 16:
				continue # only the 4-influence u16 bone + unorm16 weight layout is handled
			# connected islands, welded by position (UV seams split vertices)
			var weld_of := {}
			var root_of := PackedInt32Array()
			root_of.resize(nv)
			for vi in nv:
				var q := Vector3i(roundi(V[vi].x * 20000.0), roundi(V[vi].y * 20000.0), roundi(V[vi].z * 20000.0))
				var w0: int = weld_of.get(q, -1)
				if w0 < 0:
					weld_of[q] = vi
					w0 = vi
				root_of[vi] = w0
			var par := root_of.duplicate()
			var t := 0
			while t + 2 < IDX.size():
				for e in 2:
					var ra: int = root_of[IDX[t + e]]
					while par[ra] != ra:
						par[ra] = par[par[ra]]
						ra = par[ra]
					var rb: int = root_of[IDX[t + e + 1]]
					while par[rb] != rb:
						par[rb] = par[par[rb]]
						rb = par[rb]
					if ra != rb:
						par[maxi(ra, rb)] = mini(ra, rb)
				t += 3
			var isl := PackedInt32Array()
			isl.resize(nv)
			# per island: [n, torso_w, left_w, right_w, max_l_left, max_l_right, best torso bone/w, best arm bone/w x2]
			var st := {}
			for vi in nv:
				var r: int = root_of[vi]
				while par[r] != r:
					r = par[r]
				isl[vi] = r
				var a: Array = st.get(r, [])
				if a.is_empty():
					a = [0, 0.0, 0.0, 0.0, -INF, -INF, {}, {}, {}, Vector3.ZERO]
					st[r] = a
				a[0] += 1
				a[9] += V[vi]
				for k in 4:
					var w: float = WE[vi * 4 + k]
					if w <= 0.0:
						continue
					var b: int = BO[vi * 4 + k]
					var c := cls[b]
					if c == 1:
						a[1] += w
						a[6][b] = float(a[6].get(b, 0.0)) + w
					elif c >= 2:
						a[c] += w
						a[c + 5][b] = float(a[c + 5].get(b, 0.0)) + w
				for sd_i in [2, 3]:
					if upper[sd_i] >= 0 and hand[sd_i] >= 0:
						var ax: Vector3 = org[hand[sd_i]] - org[upper[sd_i]]
						var l := (V[vi] - org[upper[sd_i]]).dot(ax) / maxf(ax.length_squared(), 1e-8)
						a[sd_i + 2] = maxf(a[sd_i + 2], l)
			# decide each small gear island
			var mode := {} # island -> [-1 collapse | 1 torso | side, bind]
			for r in st.keys():
				var a: Array = st[r]
				var n: int = a[0]
				if n > SKIN_ISLAND_MAX:
					continue
				var tw: float = a[1]
				var cen: Vector3 = a[9] / float(n)
				# rag strip: its centre lies out along an arm (past the torso) and hangs clearly below the arm line
				var rag_side := 0
				for sd_i in [2, 3]:
					var ax: Vector3 = org[hand[sd_i]] - org[upper[sd_i]]
					var lc := (cen - org[upper[sd_i]]).dot(ax) / ax.length_squared()
					if lc > 0.25 and lc < 1.05:
						var below := (org[upper[sd_i]] + ax * lc).y - cen.y
						if below > 0.22 * ax.length() and tw > 0.05 * n:
							rag_side = sd_i
				if rag_side > 0:
					if collapse[rag_side] < 0:
						var fb := -1
						for b in nb:
							if cls[b] == rag_side and str(skin.get_bind_name(b)).to_lower().contains("forearm"):
								fb = b
						if fb < 0:
							fb = upper[rag_side]
						var zero_pose := Transform3D(Basis().scaled(Vector3.ONE * 1e-4), Vector3.ZERO)
						if str(skin.get_bind_name(fb)) != "":
							skin.add_named_bind(skin.get_bind_name(fb), zero_pose)
						else:
							skin.add_bind(skin.get_bind_bone(fb), zero_pose)
						collapse[rag_side] = skin.get_bind_count() - 1
					mode[r] = [-1, collapse[rag_side]]
					hidden += n
					continue
				var side := 2 if float(a[2]) >= float(a[3]) else 3
				var aw: float = a[side]
				if tw < 0.05 * n or aw < 0.05 * n:
					continue
				var to_torso := float(a[side + 2]) < 0.15 or tw >= aw
				var pool: Dictionary = a[6] if to_torso else a[side + 5]
				var best := -1
				var bw := -1.0
				for b in pool.keys():
					if float(pool[b]) > bw:
						bw = float(pool[b])
						best = int(b)
				mode[r] = [1 if to_torso else side, best]
			if mode.is_empty():
				continue
			for vi in nv:
				var m: Array = mode.get(isl[vi], [])
				if m.is_empty():
					continue
				var keep: int = m[0]
				if keep < 0:
					for k in 4:
						sd.encode_u16(vi * 16 + k * 2, int(m[1]) if k == 0 else 0)
						sd.encode_u16(vi * 16 + 8 + k * 2, 65535 if k == 0 else 0)
					fixed += 1
					continue
				var w := [WE[vi * 4], WE[vi * 4 + 1], WE[vi * 4 + 2], WE[vi * 4 + 3]]
				var bo := [BO[vi * 4], BO[vi * 4 + 1], BO[vi * 4 + 2], BO[vi * 4 + 3]]
				var changed := false
				for k in 4:
					var c := cls[bo[k]]
					if w[k] > 0.0 and ((keep == 1 and c >= 2) or (keep >= 2 and c == 1)):
						w[k] = 0.0
						changed = true
				if not changed:
					continue
				var tot: float = w[0] + w[1] + w[2] + w[3]
				if tot <= 1e-4:
					w = [1.0, 0.0, 0.0, 0.0]
					bo = [m[1], 0, 0, 0]
					tot = 1.0
				for k in 4:
					var wn: float = w[k] / tot
					sd.encode_u16(vi * 16 + k * 2, int(bo[k]) if wn > 0.0 else 0)
					sd.encode_u16(vi * 16 + 8 + k * 2, int(round(clampf(wn, 0.0, 1.0) * 65535.0)))
				fixed += 1
			RenderingServer.mesh_surface_update_skin_region(mesh.get_rid(), s, 0, sd)
		if collapse[2] >= 0 or collapse[3] >= 0:
			# the skeleton re-registers the skin with its new bind count
			mi.skin = null
			mi.skin = skin
		_skin_repaired[key] = [fixed, hidden, (Time.get_ticks_usec() - t_us) / 1000.0]


func _resolve_bones() -> void:
	for bone in skeleton.get_bone_count():
		var bn := skeleton.get_bone_name(bone).to_lower()
		if root_joint_bone < 0 and ("_rootjoint" in bn or bn == "rootjoint"):
			root_joint_bone = bone
		elif hips_bone < 0 and "hips" in bn:
			hips_bone = bone
		elif spine2_bone < 0 and "spine2" in bn:
			spine2_bone = bone
		elif spine1_bone < 0 and "spine1" in bn:
			spine1_bone = bone
		elif spine_bone < 0 and "spine" in bn:
			spine_bone = bone
		elif neck_bone < 0 and "neck" in bn:
			neck_bone = bone
		elif head_bone < 0 and "head" in bn and "end" not in bn and "top" not in bn:
			head_bone = bone
		elif l_shoulder_bone < 0 and "leftshoulder" in bn:
			l_shoulder_bone = bone
		elif l_arm_bone < 0 and "leftarm" in bn:
			l_arm_bone = bone
		elif l_forearm_bone < 0 and "leftforearm" in bn:
			l_forearm_bone = bone
		elif l_hand_bone < 0 and "lefthand" in bn and "index" not in bn and "middle" not in bn and "ring" not in bn and "pinky" not in bn and "thumb" not in bn:
			l_hand_bone = bone
		elif r_shoulder_bone < 0 and "rightshoulder" in bn:
			r_shoulder_bone = bone
		elif r_arm_bone < 0 and "rightarm" in bn:
			r_arm_bone = bone
		elif r_forearm_bone < 0 and "rightforearm" in bn:
			r_forearm_bone = bone
		elif r_hand_bone < 0 and "righthand" in bn and "index" not in bn and "middle" not in bn and "ring" not in bn and "pinky" not in bn and "thumb" not in bn:
			r_hand_bone = bone
		elif l_upleg_bone < 0 and "leftupleg" in bn:
			l_upleg_bone = bone
		elif l_leg_bone < 0 and "leftleg" in bn:
			l_leg_bone = bone
		elif l_foot_bone < 0 and "leftfoot" in bn:
			l_foot_bone = bone
		elif r_upleg_bone < 0 and "rightupleg" in bn:
			r_upleg_bone = bone
		elif r_leg_bone < 0 and "rightleg" in bn:
			r_leg_bone = bone
		elif r_foot_bone < 0 and "rightfoot" in bn:
			r_foot_bone = bone


static func _ray_capsule_hit(ro: Vector3, rd: Vector3, a: Vector3, b: Vector3, radius: float, max_t: float) -> float:
	# Exact analytical ray vs capsule (line segment a..b with radius) returning closest t in [0, max_t], or -1.0
	var ab := b - a
	var ab_len_sq := ab.length_squared()
	var r2 := radius * radius
	# Check if ray origin starts inside capsule (only register if pointing forward into capsule & max_t > 0)
	var ao := ro - a
	var proj0 := clampf(ao.dot(ab) / maxf(ab_len_sq, 1e-6), 0.0, 1.0) if ab_len_sq > 1e-6 else 0.0
	var closest0 := a + ab * proj0
	if max_t > 0.0 and (ro - closest0).length_squared() <= r2:
		if (closest0 - ro).dot(rd) > 0.0:
			return minf(0.01, max_t)

	var best_t := -1.0
	# 1. Endpoint spheres (a and b)
	for c: Vector3 in ([a] if ab_len_sq <= 1e-6 else [a, b]):
		var oc := ro - c
		var hb := oc.dot(rd)
		var cc := oc.length_squared() - r2
		var disc := hb * hb - cc
		if disc >= 0.0:
			var t := -hb - sqrt(disc)
			if t >= 0.0 and t <= max_t and (best_t < 0.0 or t < best_t):
				best_t = t

	# 2. Infinite cylinder around segment a..b, clamped to [0, 1]
	if ab_len_sq > 1e-6:
		var m := ro - a
		var md := m.dot(ab)
		var nd := rd.dot(ab)
		var qa := ab_len_sq - nd * nd
		if qa > 1e-6:
			var qb := ab_len_sq * m.dot(rd) - nd * md
			var qc := ab_len_sq * (m.length_squared() - r2) - md * md
			var disc := qb * qb - qa * qc
			if disc >= 0.0:
				var t := (-qb - sqrt(disc)) / qa
				if t >= 0.0 and t <= max_t and (best_t < 0.0 or t < best_t):
					var s := md + t * nd
					if s >= 0.0 and s <= ab_len_sq:
						best_t = t
	return best_t


func raycast_skeleton(ray_orig: Vector3, ray_dir: Vector3, max_dist: float) -> Dictionary:
	var rd := ray_dir.normalized()
	var center := _bone_world_pos(hips_bone, Vector3(0.0, 0.95, 0.0)) if skeleton != null else (global_position + Vector3(0.0, 0.95, 0.0))
	# Fast broadphase sphere reject (2.3m radius covers full outstretched / ragdolled body)
	var oc := ray_orig - center
	var b_proj := oc.dot(rd)
	var c_val := oc.length_squared() - 5.29
	if c_val > 0.0 and b_proj > 0.0:
		return {}
	var disc := b_proj * b_proj - c_val
	if disc < 0.0:
		return {}
	if (-b_proj - sqrt(disc)) > max_dist:
		return {}

	var s := _model_scale_val * (0.72 if dead else 1.0)
	var best_t := max_dist
	var best_zone := ""
	if variant == Variant.HELLHOUND:
		return _hound_raycast(ray_orig, rd, max_dist)

	if skeleton == null:
		var t_fb := _ray_capsule_hit(ray_orig, rd, global_position + Vector3(0, 0.35, 0), global_position + Vector3(0, 1.65, 0), 0.38 * s, best_t)
		if t_fb >= 0.0:
			var hp := ray_orig + rd * t_fb
			return {"t": t_fb, "pos": hp, "zone": "HEAD" if (hp.y - global_position.y) > 1.38 else "CHEST"}
		return {}

	var p_hips := _bone_world_pos(hips_bone, Vector3(0, 0.92, 0))
	var p_spine2 := _bone_world_pos(spine2_bone, Vector3(0, 1.32, 0))
	var p_neck := _bone_world_pos(neck_bone, Vector3(0, 1.46, 0))
	var p_head := _bone_world_pos(head_bone, Vector3(0, 1.60, 0))

	# Head (skip if dismembered)
	if not dismembered.has("HEAD"):
		var head_dir := (p_head - p_neck).normalized() if p_head.distance_squared_to(p_neck) > 1e-4 else Vector3.UP
		var t_h := _ray_capsule_hit(ray_orig, rd, p_neck + head_dir * 0.04, p_head + head_dir * (0.14 * s), 0.21 * s, best_t)
		if t_h >= 0.0 and t_h < best_t:
			best_t = t_h
			best_zone = "HEAD"

	# Chest / Torso / Pelvis
	var t_c1 := _ray_capsule_hit(ray_orig, rd, p_hips, p_spine2, 0.26 * s, best_t)
	if t_c1 >= 0.0 and t_c1 < best_t:
		best_t = t_c1
		best_zone = "CHEST"
	var t_c2 := _ray_capsule_hit(ray_orig, rd, p_spine2, p_neck, 0.25 * s, best_t)
	if t_c2 >= 0.0 and t_c2 < best_t:
		best_t = t_c2
		best_zone = "CHEST"
	if variant == Variant.EXPLODER and _exploder_sac and is_instance_valid(_exploder_sac) and _exploder_sac.visible:
		var sp := _part_world_center(_exploder_sac)
		var t_sac := _ray_capsule_hit(ray_orig, rd, sp - Vector3(0, 0.08, 0), sp + Vector3(0, 0.08, 0), 0.26, best_t)
		if t_sac >= 0.0 and t_sac < best_t:
			best_t = t_sac
			best_zone = "CHEST"
		for gut_pn in ["Spine1__DistendedGut", "Spine__BloatedBelly"]:
			if _kit_parts.has(gut_pn) and is_instance_valid(_kit_parts[gut_pn]):
				var gc := _part_world_center(_kit_parts[gut_pn])
				var t_gut := _ray_capsule_hit(ray_orig, rd, gc - Vector3(0, 0.07, 0), gc + Vector3(0, 0.07, 0), 0.24 * s, best_t)
				if t_gut >= 0.0 and t_gut < best_t:
					best_t = t_gut
					best_zone = "CHEST"
	elif variant == Variant.SPITTER and _kit_parts.has("Neck__GoitreSac") and not dismembered.has("HEAD"):
		# The bile sac is the spitter's weak point: a hit there counts as a headshot
		var gp_sac := _part_world_center(_kit_parts["Neck__GoitreSac"])
		var t_g := _ray_capsule_hit(ray_orig, rd, gp_sac - Vector3(0, 0.05, 0), gp_sac + Vector3(0, 0.05, 0), 0.17, best_t)
		if t_g >= 0.0 and t_g < best_t:
			best_t = t_g
			best_zone = "HEAD"

	# Left Arm (upper always, forearm+hand unless dismembered)
	var p_la := _bone_world_pos(l_arm_bone, Vector3(-0.24, 1.32, 0))
	var p_lf := _bone_world_pos(l_forearm_bone, Vector3(-0.30, 1.08, 0.06))
	var t_la1 := _ray_capsule_hit(ray_orig, rd, p_la, p_lf, 0.135 * s, best_t)
	if t_la1 >= 0.0 and t_la1 < best_t:
		best_t = t_la1
		best_zone = "ARM_L"
	if not dismembered.has("ARM_L"):
		var p_lh := _bone_world_pos(l_hand_bone if l_hand_bone >= 0 else l_forearm_bone, Vector3(-0.34, 0.88, 0.12))
		var t_la2 := _ray_capsule_hit(ray_orig, rd, p_lf, p_lh, 0.13 * s, best_t)
		if t_la2 >= 0.0 and t_la2 < best_t:
			best_t = t_la2
			best_zone = "ARM_L"

	# Right Arm
	var p_ra := _bone_world_pos(r_arm_bone, Vector3(0.24, 1.32, 0))
	var p_rf := _bone_world_pos(r_forearm_bone, Vector3(0.30, 1.08, 0.06))
	var t_ra1 := _ray_capsule_hit(ray_orig, rd, p_ra, p_rf, 0.135 * s, best_t)
	if t_ra1 >= 0.0 and t_ra1 < best_t:
		best_t = t_ra1
		best_zone = "ARM_R"
	if not dismembered.has("ARM_R"):
		var p_rh := _bone_world_pos(r_hand_bone if r_hand_bone >= 0 else r_forearm_bone, Vector3(0.34, 0.88, 0.12))
		var t_ra2 := _ray_capsule_hit(ray_orig, rd, p_rf, p_rh, 0.13 * s, best_t)
		if t_ra2 >= 0.0 and t_ra2 < best_t:
			best_t = t_ra2
			best_zone = "ARM_R"

	# Left Leg
	var p_ll1 := _bone_world_pos(l_upleg_bone, Vector3(-0.14, 0.90, 0))
	var p_ll2 := _bone_world_pos(l_leg_bone, Vector3(-0.14, 0.48, 0))
	var t_ll1 := _ray_capsule_hit(ray_orig, rd, p_ll1, p_ll2, 0.165 * s, best_t)
	if t_ll1 >= 0.0 and t_ll1 < best_t:
		best_t = t_ll1
		best_zone = "LEG_L"
	if not dismembered.has("LEG_L"):
		var p_ll3 := _bone_world_pos(l_foot_bone if l_foot_bone >= 0 else l_leg_bone, Vector3(-0.14, 0.08, 0))
		var t_ll2 := _ray_capsule_hit(ray_orig, rd, p_ll2, p_ll3, 0.145 * s, best_t)
		if t_ll2 >= 0.0 and t_ll2 < best_t:
			best_t = t_ll2
			best_zone = "LEG_L"

	# Right Leg
	var p_rl1 := _bone_world_pos(r_upleg_bone, Vector3(0.14, 0.90, 0))
	var p_rl2 := _bone_world_pos(r_leg_bone, Vector3(0.14, 0.48, 0))
	var t_rl1 := _ray_capsule_hit(ray_orig, rd, p_rl1, p_rl2, 0.165 * s, best_t)
	if t_rl1 >= 0.0 and t_rl1 < best_t:
		best_t = t_rl1
		best_zone = "LEG_R"
	if not dismembered.has("LEG_R"):
		var p_rl3 := _bone_world_pos(r_foot_bone if r_foot_bone >= 0 else r_leg_bone, Vector3(0.14, 0.08, 0))
		var t_rl2 := _ray_capsule_hit(ray_orig, rd, p_rl2, p_rl3, 0.145 * s, best_t)
		if t_rl2 >= 0.0 and t_rl2 < best_t:
			best_t = t_rl2
			best_zone = "LEG_R"

	# Riot shield: a solid ballistic plate in front of the trooper (stops rounds for the zombies behind it too). The head
	# stays a valid target over / through the viewport; everything else that meets the plate first hits the plate.
	if variant == Variant.SHIELD_TROOPER and not _shield_broken and best_zone != "HEAD" and not dead:
		var t_s := _shield_ray_t(ray_orig, rd, best_t)
		if t_s >= 0.0:
			best_t = t_s
			best_zone = "CHEST"
	if best_zone == "":
		return {}
	return {"t": best_t, "pos": ray_orig + rd * best_t, "zone": best_zone}


static func raycast_all_zombies(ray_orig: Vector3, ray_dir: Vector3, max_dist: float, exclude: Array = []) -> Dictionary:
	var best_t := max_dist
	var best_res := {}
	for z in _all_zombies:
		if not is_instance_valid(z) or not z.is_inside_tree():
			continue
		if not exclude.is_empty() and exclude.has(z):
			continue
		var r := z.raycast_skeleton(ray_orig, ray_dir, best_t)
		if not r.is_empty():
			var t := float(r["t"])
			if t < best_t:
				best_t = t
				best_res = {"zombie": z, "zone": str(r["zone"]), "pos": r["pos"], "dist": t}
	return best_res


func _dismember_bone_for_zone(zone: String) -> int:
	match zone:
		"HEAD": return head_bone
		"ARM_L": return l_forearm_bone if l_forearm_bone >= 0 else l_arm_bone
		"ARM_R": return r_forearm_bone if r_forearm_bone >= 0 else r_arm_bone
		"LEG_L": return l_leg_bone if l_leg_bone >= 0 else l_upleg_bone
		"LEG_R": return r_leg_bone if r_leg_bone >= 0 else r_upleg_bone
	return -1


## Severed arm / leg / head: the collapsed child bone is also pulled ~9 cm back into the parent limb (the head down
## into the neck), so the sleeve / trouser / neck-skin vertices it drags along fold INTO the limb (an open cuff around a
## pocket) instead of closing into a rounded cap or a hollow funnel over the stump flesh mesh (which is seated at the
## outer rim, face out: cut flesh, clots and bone show).
var stump_retract_m: float = 0.09
var limb_stump_k: float = 1.25 # LimbStump radius as a share of the limb radius at the cut (its torn collar covers the cuff)
var limb_stump_at: float = 0.97 # seated at the outer cut rim, just short of the old joint
var neck_stump_at: float = 1.04 # NeckStump proud of the outer neck rim (muscle, vertebra and trachea stand clear of the edge)
var neck_stump_at_tac: float = 0.84 # tactical-base bodies: their head joint sits higher above the collar (1.04 bared the drum)

func _limb_retract_pos(b: int) -> Vector3:
	var rest := skeleton.get_bone_rest(b).origin
	var l := rest.length()
	if l < 1e-5:
		return rest
	var sk_s := skeleton.global_basis.get_scale().x
	var r := stump_retract_m / maxf(sk_s, 1e-4)
	var pb := skeleton.get_bone_parent(b)
	if pb >= 0:
		# rest offsets live in the parent's frame: undo any parent rest scale so the pull is ~9 cm in the world
		var ps := skeleton.get_bone_global_rest(pb).basis.get_scale().x
		r /= maxf(ps, 1e-4)
	return rest * maxf(0.15, 1.0 - r / l)


func _apply_dismembered_local_scales() -> void:
	if skeleton == null or dismembered.is_empty():
		return
	for z_key in dismembered.keys():
		var b := _dismember_bone_for_zone(str(z_key))
		if b >= 0:
			skeleton.set_bone_pose_scale(b, Vector3(0.001, 0.001, 0.001))
			skeleton.set_bone_pose_position(b, _limb_retract_pos(b))


func _attach_stump_cap(parent_bone: int, child_bone: int, radius: float, is_neck: bool = false) -> void:
	# Sculpted PBR wound stump (tools/build_wound_stumps.py -> assets/models/wound_neck_stump.glb): node "Body" is the
	# decapitation stump (torn skin collar, striated muscle, off-centre cervical vertebra + spinal canal, trachea,
	# oesophagus), "LimbStump" the arm / leg stump (splintered cortical bone ring around marrow). Stump space: +Y out of
	# the body along the severed bone, cut face at y ~ 0, +Z toward the character's front.
	if skeleton == null or parent_bone < 0:
		return
	if _stump_scene == null and ResourceLoader.exists(STUMP_GLB):
		_stump_scene = load(STUMP_GLB) as PackedScene
	if _stump_scene == null:
		return
	var ba := BoneAttachment3D.new()
	ba.name = "Stump_%d" % parent_bone
	ba.bone_name = skeleton.get_bone_name(parent_bone)
	skeleton.add_child(ba)
	ba.bone_idx = parent_bone

	var inst := _stump_scene.instantiate() as Node3D
	# two sculpted limb variants (different tear angle, bone, splinters, clots), alternating per limb and per zombie
	var keep_name := "Body"
	if not is_neck:
		keep_name = "LimbStump" if (parent_bone + int(get_instance_id() % 7)) % 2 == 0 else "LimbStumpB"
	var keep := inst.find_child(keep_name, true, false) as Node3D
	for nm in ["Body", "LimbStump", "LimbStumpB"]:
		if nm == keep_name:
			continue
		var drop := inst.find_child(nm, true, false)
		if drop:
			drop.get_parent().remove_child(drop)
			drop.free()
	if keep:
		keep.position = Vector3.ZERO # the limb stump is modelled beside the neck one in the source file
	for mn in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := mn as MeshInstance3D
		mi.layers = 8
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 0.2
	# model radius: neck 58 mm, limb 45 mm; `radius` is the old cap's (deliberately generous) radius
	var sc := (radius * 0.82 / 0.058) if is_neck else (radius * 0.78 * limb_stump_k / 0.045)
	inst.scale = Vector3.ONE * sc

	if child_bone >= 0:
		var p_g := skeleton.get_bone_global_pose(parent_bone)
		var c_g := skeleton.get_bone_global_pose(child_bone)
		var local_c := p_g.affine_inverse() * c_g.origin
		# measure the cut from the un-retracted joint (the collapsed child is pulled back into the limb / neck)
		if skeleton.get_bone_parent(child_bone) == parent_bone:
			local_c = skeleton.get_bone_rest(child_bone).origin
		else:
			local_c = (skeleton.get_bone_global_rest(parent_bone).affine_inverse() * skeleton.get_bone_global_rest(child_bone)).origin
		var dir := local_c.normalized() if local_c.length_squared() > 1e-5 else Vector3.UP
		# +Z of the stump toward the character's front (trachea forward, spine back), in the parent bone's frame
		var front := (p_g.basis.inverse() * Vector3(0.0, 0.0, 1.0)).normalized()
		front = front - dir * front.dot(dir)
		if front.length_squared() < 1e-4:
			front = Vector3.FORWARD if absf(dir.y) > 0.92 else Vector3.UP
			front = front - dir * front.dot(dir)
		front = front.normalized()
		var right_v := dir.cross(front).normalized()
		var at := local_c * ((neck_stump_at_tac if _is_tactical else neck_stump_at) if is_neck else limb_stump_at)
		inst.transform = Transform3D(Basis(right_v, dir, front).scaled_local(Vector3.ONE * sc), at)
	ba.add_child(inst)


func _dismember_zone(zone: String, hit_pos: Vector3, shot_dir: Vector3) -> bool:
	if skeleton == null or dismembered.has(zone):
		return false
	var child_b := _dismember_bone_for_zone(zone)
	if child_b < 0:
		return false
	var parent_b := skeleton.get_bone_parent(child_b)
	if zone == "HEAD" and neck_bone >= 0:
		parent_b = neck_bone
	dismembered[zone] = true
	skeleton.set_bone_pose_scale(child_b, Vector3(0.001, 0.001, 0.001))
	# the head too: left at the old joint, the collapsed head / neck skin closed into a hollow funnel over NeckStump
	skeleton.set_bone_pose_position(child_b, _limb_retract_pos(child_b))

	if zone == "HEAD":
		for bmi in _body_meshes:
			if is_instance_valid(bmi):
				var lname := str(bmi.name).to_lower()
				if lname.begins_with("skigoggle") or "winterhelmet" in lname or "helmet" in lname or (not _is_tactical and lname == "object_6"):
					bmi.visible = false

	# If dismembered during active ragdoll, remove the severed PhysicalBone3D so PhysicalBoneSimulator3D
	# stops overwriting the severed bone's 0.001 scale and stops propping the ragdoll on phantom limbs
	if _ragdoll_active:
		var idx := _pb_entries.size() - 1
		while idx >= 0:
			var entry: Dictionary = _pb_entries[idx]
			if int(entry["bone"]) == child_b:
				var pb := entry["pb"] as PhysicalBone3D
				if is_instance_valid(pb):
					pb.collision_layer = 0
					pb.collision_mask = 0
					if pb.get_parent():
						pb.get_parent().remove_child(pb)
					pb.queue_free()
				_pb_entries.remove_at(idx)
			idx -= 1
		if zone == "HEAD":
			_pb_head = null

	var rad := 0.075 * _model_scale_val if zone == "HEAD" else (0.055 * _model_scale_val if zone.begins_with("ARM") else 0.072 * _model_scale_val)
	_attach_stump_cap(parent_b, child_b, rad, zone == "HEAD")

	if VFXManager.instance:
		VFXManager.instance.spawn_dismember_burst(hit_pos, shot_dir, zone == "HEAD")
	return true


func _bone_world_pos(b: int, fallback: Vector3) -> Vector3:
	if skeleton and b >= 0:
		return skeleton.to_global(skeleton.get_bone_global_pose(b).origin)
	return to_global(fallback)


func _scan_eye_mats() -> void:
	_eye_scanned = true
	for mi in _body_meshes:
		if not is_instance_valid(mi) or mi.mesh == null:
			continue
		for si in mi.mesh.get_surface_count():
			var m := mi.get_active_material(si) as StandardMaterial3D
			if m == null:
				continue
			var id := m.resource_name.to_lower()
			if not ("eye" in id) or "lash" in id or "brow" in id or "lid" in id:
				continue
			var em := m.duplicate() as StandardMaterial3D
			em.emission_enabled = true
			em.emission = Color(0.80, 0.86, 0.82)
			em.emission_energy_multiplier = 0.0
			mi.set_surface_override_material(si, em)
			_eye_mats.append(em)
	if _eye_mats.is_empty() and variant != Variant.HELLHOUND and skeleton and head_bone >= 0:
		_build_eye_glint()


## Two 9 mm pale unshaded specks seated in the eye sockets on the head bone (no light, no shadow). Their quads face the
## character's forward axis with back-face culling, so they can only ever be seen from in front of the face.
func _build_eye_glint() -> void:
	if _eye_glint_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var h := 0.0045
		for sx: float in [-1.0, 1.0]:
			var c := Vector3(sx * EYE_GLINT_SEP, 0.0, 0.0)
			var q := [c + Vector3(-h, -h, 0.0), c + Vector3(h, -h, 0.0), c + Vector3(h, h, 0.0), c + Vector3(-h, h, 0.0)]
			var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
			for idx: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(Vector3(0, 0, 1))
				st.set_uv(uv[idx])
				st.add_vertex(q[idx])
		_eye_glint_mesh = st.commit()
		_eye_glint_mat = StandardMaterial3D.new()
		_eye_glint_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_eye_glint_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_eye_glint_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_eye_glint_mat.albedo_color = Color(0.78, 0.84, 0.80, 1.0)
		_eye_glint_mat.albedo_texture = _eye_glint_tex()
		_eye_glint_mat.cull_mode = BaseMaterial3D.CULL_BACK
		_eye_glint_mat.disable_receive_shadows = true
	var to_sk := Basis()
	if rig_root:
		to_sk = _accum_local_to(skeleton, rig_root).basis.inverse()
	var rest := skeleton.get_bone_global_rest(head_bone)
	var pos_sk := rest.origin + to_sk * Vector3(0.0, EYE_GLINT_UP, EYE_GLINT_FWD)
	var ba := BoneAttachment3D.new()
	ba.name = "EyeGlint"
	ba.bone_name = skeleton.get_bone_name(head_bone)
	skeleton.add_child(ba)
	ba.bone_idx = head_bone
	_eye_glint = MeshInstance3D.new()
	_eye_glint.mesh = _eye_glint_mesh
	_eye_glint.material_override = _eye_glint_mat
	_eye_glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_eye_glint.layers = 8
	_eye_glint.visible = false
	_eye_glint.transform = rest.affine_inverse() * Transform3D(to_sk, pos_sk)
	ba.add_child(_eye_glint)


## Soft round falloff for the glint specks (16 px, generated once)
static func _eye_glint_tex() -> ImageTexture:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var d := Vector2(x - 7.5, y - 7.5).length() / 7.5
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a * a))
	return ImageTexture.create_from_image(img)


func _update_eyeshine(delta: float) -> void:
	_eye_tick -= delta
	if _eye_tick > 0.0:
		return
	_eye_tick = 0.12
	if not _eye_scanned:
		if _body_meshes.is_empty():
			return
		_scan_eye_mats()
	if _eye_mats.is_empty() and _eye_glint == null:
		_eye_e = 0.0
		return
	var want := 0.0
	if eyeshine_enabled and not dead and not dismembered.has("HEAD") and is_inside_tree():
		var vp := get_viewport()
		var cam := vp.get_camera_3d() if vp else null
		if cam:
			var to_cam := cam.global_position - face_focus_position()
			var d := to_cam.length()
			if d > 4.0 and d < 26.0:
				var flat := Vector3(to_cam.x, 0.0, to_cam.z).normalized()
				var facing := global_transform.basis.z.dot(flat)
				# Retro-reflection needs a light beside the lens: only inside the player's lit flashlight beam
				var pl := target as PlayerBodycam
				var lit := false
				if pl and pl.flashlight_on and is_instance_valid(pl.flashlight):
					lit = (-pl.flashlight.global_transform.basis.z).dot(-to_cam / d) > 0.80
				if facing > 0.55 and lit:
					# Strongest at mid range (the pupils catch the beam), fading near the lens and into the far fog
					want = smoothstep(0.55, 0.92, facing) * smoothstep(4.0, 7.0, d) * (1.0 - smoothstep(18.0, 26.0, d)) * 2.4
	if absf(want - _eye_e) < 0.01:
		return
	_eye_e = want
	for em in _eye_mats:
		em.emission_energy_multiplier = want
	if _eye_glint:
		_eye_glint.visible = want > 0.05
		_eye_glint.transparency = clampf(1.0 - want / 2.4, 0.0, 1.0)


func face_focus_position() -> Vector3:
	if variant == Variant.HELLHOUND and _hound_nodes.has("Head") and is_instance_valid(_hound_nodes["Head"]):
		return (_hound_nodes["Head"] as Node3D).global_transform * Vector3(0.0, 0.03, 0.12)
	if skeleton and head_bone >= 0:
		return skeleton.to_global(skeleton.get_bone_global_pose(head_bone).origin) + Vector3.UP * 0.105
	return global_position + Vector3(0, 1.56 * _model_scale_val, 0)


func _play_horror_anim(kind: String, seek_time: float = -1.0) -> void:
	if anim_player == null:
		return
	var anims := anim_player.get_animation_list()
	if anims.is_empty():
		return
	var chosen := anims[0]
	for a in anims:
		var al := a.to_lower()
		if kind == "walk" and ("walk" in al or "run" in al):
			chosen = a
			break
		elif kind == "spot" and "spot" in al:
			chosen = a
			break
		elif kind == "skill" and "skill" in al:
			chosen = a
			break
		elif kind == "idle" and "idle" in al:
			chosen = a
			break
	if chosen == anims[0] and kind == "walk":
		for a in anims:
			if "spot" in a.to_lower():
				chosen = a
				break
	var anim_res := anim_player.get_animation(chosen)
	if anim_res:
		anim_res.loop_mode = Animation.LOOP_LINEAR
	anim_player.play(chosen)
	if seek_time >= 0.0:
		var dur := anim_res.length if anim_res and anim_res.length > 0.05 else 1.5
		anim_player.seek(fmod(seek_time, dur), true)
		if deterministic_pose:
			anim_player.pause()


func _setup_audio() -> void:
	_ensure_audio_loaded()
	growl_player = AudioStreamPlayer3D.new()
	if not _growl_streams.is_empty():
		growl_player.stream = _growl_streams[randi() % _growl_streams.size()]
	growl_player.unit_size = 4.5
	growl_player.max_distance = 24.0
	growl_player.volume_db = -4.0
	add_child(growl_player)

	impact_audio = AudioStreamPlayer3D.new()
	impact_audio.unit_size = 5.5
	impact_audio.max_distance = 24.0
	impact_audio.volume_db = -1.5
	add_child(impact_audio)

	if variant == Variant.SPITTER or variant == Variant.BUTCHER or variant == Variant.SIEGE_BRUTE or variant == Variant.HELLHOUND \
			or variant == Variant.RUNNER:
		# Attack telegraphs carry: loud, wide attenuation, highs kept so a hiss behind you still reads (the Runner's
		# shriek goes out on this one, so its snarls and pain cries never cut it short)
		_tele_audio = AudioStreamPlayer3D.new()
		_tele_audio.unit_size = 7.5
		_tele_audio.max_distance = 30.0
		_tele_audio.volume_db = 4.0
		_tele_audio.attenuation_filter_cutoff_hz = 12000.0
		add_child(_tele_audio)


func set_cinematic_pose(phase: float, hunch: float = 0.22, head_yaw: float = 0.14) -> void:
	deterministic_pose = true
	anim_phase = phase
	var anim_kind: String = "spot" if hunch < 0.25 else "skill"
	var t_seek: float = 0.28 + fmod(abs(phase) * 0.35, 1.15)
	_play_horror_anim(anim_kind, t_seek)
	if rig_root:
		rig_root.position = Vector3(0.0, -0.05, 0.72 if hunch >= 0.25 else 0.17)
		rig_root.rotation = Vector3(hunch * 0.92, head_yaw * 0.52, sin(phase) * 0.085)
	if skeleton and hunch >= 0.25 and neck_bone >= 0:
		var neck := skeleton.get_bone_global_pose(neck_bone)
		neck.basis = Basis(Vector3.RIGHT, -0.28) * neck.basis
		skeleton.set_bone_global_pose(neck_bone, neck)
	if skeleton and hunch < 0.20 and neck_bone >= 0:
		rig_root.position += Vector3(0.015, -0.067, 0.39)
		rig_root.rotation.y -= 1.15
		var neck := skeleton.get_bone_global_pose(neck_bone)
		neck.basis = Basis(Vector3.UP, 0.27) * neck.basis
		skeleton.set_bone_global_pose(neck_bone, neck)


func enter_spawn_cue(duration := 0.95) -> void:
	state = State.SPAWNING
	state_timer = duration
	if growl_player and not _growl_streams.is_empty():
		growl_player.stream = _growl_streams[randi() % _growl_streams.size()]
		growl_player.pitch_scale = randf_range(0.84, 1.12)
		growl_player.volume_db = -5.5
		growl_player.play()


func _sample_walkable_floor(xz_pos: Vector3, start_y: float) -> Dictionary:
	var space := get_world_3d().direct_space_state
	if space == null:
		return {"hit": false, "y": start_y, "normal": Vector3.UP}
	var origin := Vector3(xz_pos.x, start_y + 1.1, xz_pos.z)
	for _attempt in range(3):
		var q := PhysicsRayQueryParameters3D.create(origin, Vector3(xz_pos.x, start_y - 5.5, xz_pos.z), 1)
		var res := space.intersect_ray(q)
		if not res:
			break
		var n: Vector3 = res["normal"]
		if n.y >= 0.45:
			return {"hit": true, "y": res["position"].y, "normal": n}
		origin.y = res["position"].y - 0.08
	return {"hit": false, "y": start_y, "normal": Vector3.UP}


func get_corpse_ground_report() -> Dictionary:
	var hips_w := skeleton.to_global(skeleton.get_bone_global_pose(hips_bone).origin) if (skeleton and hips_bone >= 0) else global_position
	var spine_w := skeleton.to_global(skeleton.get_bone_global_pose(spine2_bone).origin) if (skeleton and spine2_bone >= 0) else global_position
	var head_w := skeleton.to_global(skeleton.get_bone_global_pose(head_bone).origin) if (skeleton and head_bone >= 0) else global_position
	var f_hips := _sample_walkable_floor(hips_w, hips_w.y + 0.8)
	var f_head := _sample_walkable_floor(head_w, head_w.y + 0.8)
	var fy_h: float = f_hips["y"] if f_hips["hit"] else death_floor_y
	var fy_hd: float = f_head["y"] if f_head["hit"] else fy_h
	return {
		"hips_gap": hips_w.y - fy_h,
		"spine_gap": spine_w.y - fy_h,
		"head_gap": head_w.y - fy_hd,
		"floor_y": fy_h,
		"settled": death_settled,
		"sk_mod_freed": (sk_mod == null or not is_instance_valid(sk_mod)),
		"anim_freed": (anim_player == null or not is_instance_valid(anim_player)),
	}


func _get_game_manager() -> Node:
	var n: Node = get_parent()
	while n != null:
		if n.has_method("request_attack_token"):
			return n
		n = n.get_parent()
	return null


func _release_token() -> void:
	if has_attack_token:
		has_attack_token = false
		var gm := _get_game_manager()
		if gm:
			gm.release_attack_token(self)


func _request_token() -> bool:
	if has_attack_token:
		return true
	var gm := _get_game_manager()
	if gm:
		has_attack_token = gm.request_attack_token(self)
		return has_attack_token
	return true


func apply_burn(dur: float, dps: float = 26.0, from_stream: bool = false) -> void:
	if dead or boss_archetype == "incinerator":
		return # sealed, fire-proofed hazmat rig
	dormant_disturb("burn")
	var was_burning := burn_timer > 0.05
	burn_timer = maxf(burn_timer, dur)
	if from_stream:
		_burn_heat_level = minf(1.35, _burn_heat_level + 0.22)
		burn_dps = maxf(burn_dps, dps * (1.0 + _burn_heat_level * 0.25))
		_apply_burn_char(_burn_char + 0.12)
	else:
		_burn_heat_level = maxf(_burn_heat_level, 0.72)
		burn_dps = maxf(burn_dps, dps)
		_apply_burn_char(_burn_char + 0.14)
	_ensure_status_light()
	_ensure_burn_fx()
	_set_burn_fx_visible(true)
	_update_burn_fx_visuals(0.0, maxf(0.85, _burn_heat_level))
	if _status_light and is_instance_valid(_status_light):
		_status_light.visible = true
		_status_light.light_color = Color(1.0, 0.42, 0.08)
		_status_light.light_energy = 2.2
	# Fire-panic stagger & burning agony shriek on ignition and periodic sustained roasting!
	if (not was_burning or (from_stream and _burn_panic_cd <= 0.0)):
		_burn_panic_cd = 0.95
		# Panic flail: a frantic first second of swatting at the face and chest, easing into a writhing burn
		_burn_flail = 1.0 if not was_burning else maxf(_burn_flail, 0.7)
		if growl_player and _death_stream and (not growl_player.playing or not was_burning):
			# Agonised, strangled shriek on ignition (higher and wavering on every fresh stream lick)
			growl_player.stream = _death_stream
			growl_player.pitch_scale = 0.78 if _is_heavy() else randf_range(1.16, 1.42)
			growl_player.volume_db = -2.0 if not was_burning else -4.0
			growl_player.play()
		if not _is_heavy() and (state == State.CHASE or state == State.WINDUP or state == State.SPECIAL or state == State.GRAB):
			_drop_grab()
			_release_token()
			state = State.STAGGER
			state_timer = maxf(state_timer, 0.44 if not was_burning else 0.30)
		elif sk_mod and spine2_bone >= 0:
			sk_mod.add_spring_impulse(spine2_bone, Vector3(-1.8, randf_range(-1.2, 1.2), 0.0))


## Electrocution entry point (Shock Grenade field, electric traps, chain arcs). Safe to call every tick while a
## zombie stands in a field: only the first call (or one after the re-strike gap) is a full bolt strike with a
## stagger lock, directional jolt and crackle; refreshes just extend the timer and keep attacks cancelled.
func apply_shock(dur: float, source_pos: Vector3 = Vector3.INF, is_chain: bool = false) -> void:
	if dur > 0.0:
		dormant_disturb("shock")
	if dead or dur <= 0.0:
		return
	var eff := dur * (0.55 if is_boss else 1.0)
	var heavy := _is_heavy()
	var was_shocked := shock_timer > 0.05
	var restrike_gap := 2.2 if is_boss else (1.25 if heavy else 1.0)
	var full_strike := (not was_shocked) or _shock_age >= restrike_gap
	shock_timer = maxf(shock_timer, eff)
	_shock_dur = maxf(_shock_dur, shock_timer) if was_shocked else shock_timer
	if source_pos.is_finite():
		_shock_source = source_pos
	_shock_is_chain = is_chain
	_ensure_status_light()
	_ensure_shock_fx()
	_set_shock_fx_active(true)
	if variant == Variant.SHIELD_TROOPER and not _shield_broken:
		# Current through the steel-rimmed plate: the arm locks, the shield drops and cracks
		_shield_open_t = maxf(_shield_open_t, eff + 0.4)
		_shield_hp -= 70.0 if full_strike else 25.0
		if _shield_hp <= 0.0:
			_shatter_shield(-global_transform.basis.z)
	var pre_state := state
	var pre_special := _special
	var pre_speed := Vector2(velocity.x, velocity.z).length()
	_shock_interrupt()
	if not full_strike:
		_shock_peak = maxf(_shock_peak, 0.35 if is_chain else 0.45)
		return

	_shock_age = 0.0
	_shock_peak = 0.8 if is_chain else 1.0
	_shock_accum += 0.12
	_shock_arc_t = 0.0 # re-roll the arcs on this very frame
	_shock_spark_t = 0.0
	if _shock_rng:
		_shock_strobe_hz = _shock_rng.randf_range(35.0, 55.0)
	var anchor := get_shock_anchor_pos()
	var away := Vector3.ZERO
	if source_pos.is_finite():
		away = anchor - source_pos
	away.y = 0.0
	if away.length_squared() < 0.0004:
		away = Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0))
	if away.length_squared() < 0.0004:
		away = -global_transform.basis.z
	away = away.normalized()
	var hd_char := (global_transform.basis.inverse() * away).normalized()
	_react_local = hd_char

	# Electrocution lock: the muscles seize. Regular bodies lock 0.85-1.35 s, heavies 0.65 s, the Warden 0.50 s
	if pre_state != State.KNOCKDOWN and pre_state != State.SPAWNING and pre_state != State.TRIPPED:
		var lock := 0.50 if is_boss else (0.65 if heavy else randf_range(0.85, 1.35))
		if state == State.STAGGER:
			state_timer = maxf(state_timer, lock)
		else:
			state = State.STAGGER
			state_timer = lock
	attack_cd = maxf(attack_cd, 0.35)
	# Runner: struck mid-sprint or mid-pounce, the momentum folds it onto one knee in a skid
	if variant == Variant.RUNNER and not is_crawler and (pre_speed > 2.4 or pre_state == State.LEAP or (pre_state == State.SPECIAL and pre_special == "leap")):
		_shock_skid_t = 0.62

	# Directional jolt away from the bolt on top of the authored convulsion
	if sk_mod and sk_mod is ZombieSkeletonModifier:
		var sm := sk_mod as ZombieSkeletonModifier
		var k := (0.35 if is_boss else (0.6 if heavy else 1.0)) * (0.7 if is_chain else 1.0)
		var bend := Vector3.UP.cross(hd_char)
		bend = bend.normalized() if bend.length_squared() > 0.002 else Vector3.RIGHT
		sm.add_spring_impulse(spine2_bone, bend * (8.5 * k))
		sm.add_spring_impulse(spine1_bone, bend * (4.5 * k))
		sm.add_spring_impulse(head_bone, -bend * (6.0 * k) + Vector3(-4.0 * k, randf_range(-3.0, 3.0) * k, 0.0))
		sm.add_spring_impulse(l_arm_bone, Vector3(-7.0, 5.5, -4.0) * k)
		sm.add_spring_impulse(r_arm_bone, Vector3(-7.0, -5.5, 4.0) * k)
		sm.add_spring_impulse(l_forearm_bone, Vector3(-6.0 * k, 0.0, 0.0))
		sm.add_spring_impulse(r_forearm_bone, Vector3(-6.0 * k, 0.0, 0.0))
		sm.add_pelvis_drop(-1.4 * k)
	_play_electrocute_sfx(heavy)
	if VFXManager.instance and _shock_vfx_slot(true, 35):
		VFXManager.instance.spawn_parry_sparks(anchor, (-away + Vector3.UP * 0.6).normalized())


## Cancels every attack / telegraph in progress: swipes, grabs, Spitter spit charge, Screamer shriek, Butcher
## cleaves, Bruiser slam, Siege pound, Bull Rush charges and Runner pounces.
func _shock_interrupt() -> void:
	var st := state
	var attacking := st == State.WINDUP or st == State.STRIKE or st == State.GRAB or st == State.SPECIAL or st == State.CHARGE or st == State.LEAP or st == State.RECOVER
	_drop_grab()
	if attacking or st == State.CHASE:
		_release_token()
	_combo_left = 0
	if st == State.SPECIAL:
		var sp := _special
		var scorer := target if (target and is_instance_valid(target) and target.has_signal("score_event")) else null
		if sp == "spit":
			_tele_charge = 0.0
			if _tele_audio and _tele_audio.playing:
				_tele_audio.stop()
			if _tele_light and is_instance_valid(_tele_light):
				_tele_light.visible = false
			if _tele_drips and is_instance_valid(_tele_drips):
				_tele_drips.emitting = false
			if VFXManager.instance:
				VFXManager.instance.spawn_tinted_mist(_mouth_position(), Vector3.UP, Color(0.45, 1.0, 0.75, 0.6), 0.9)
			if scorer:
				scorer.emit_signal("score_event", "SPIT INTERRUPTED", 40)
		elif sp == "scream_wind" or sp == "scream":
			if growl_player and growl_player.playing:
				growl_player.stop() # the shriek chokes off in the throat
			if scorer and sp == "scream_wind":
				scorer.emit_signal("score_event", "SCREAM SILENCED", 50)
		elif sp == "slam" or sp == "siege_pound":
			_slam_cd = maxf(_slam_cd, 2.5)
			if CombatDirector.instance:
				CombatDirector.instance.cancel_slam_telegraph(self) # pull the floor warning ring with the pound
		elif sp == "charge":
			_special_cd = maxf(_special_cd, 4.0)
		_special = ""
		_special_cd = maxf(_special_cd, 2.4)
	elif st == State.CHARGE:
		velocity.x *= 0.2
		velocity.z *= 0.2
		_special_cd = maxf(_special_cd, 4.0)
	elif st == State.LEAP:
		floor_snap_length = 0.1
		var keep := 0.55 if variant == Variant.RUNNER else 0.25 # the runner skids on its pounce momentum
		velocity = Vector3(velocity.x * keep, minf(velocity.y, 0.0), velocity.z * keep)
		_special_cd = maxf(_special_cd, 2.4)
	if attacking:
		state = State.STAGGER
		state_timer = 0.45


## Best live world-space point for an incoming electrical arc to strike (conductive kit steel where present).
func get_shock_anchor_pos() -> Vector3:
	var fb := global_position + Vector3(0.0, 0.45 if is_crawler else 1.15, 0.0)
	if skeleton == null or not is_instance_valid(skeleton):
		return fb
	var suffixes: Array[String] = []
	if not is_crawler:
		match variant:
			Variant.BUTCHER:
				suffixes = ["__IronCage", "__BoneCleaver"]
			Variant.SIEGE_BRUTE:
				suffixes = ["__BoilerArmor", "__BackTank"]
			Variant.EXPLODER:
				suffixes = ["Spine2__SacCluster", "__SacCluster", "__Belly"]
			Variant.SPITTER:
				suffixes = ["__GoitreSac"]
	for sfx in suffixes:
		for pn in _kit_parts.keys():
			if str(pn).ends_with(sfx):
				var part = _kit_parts[pn]
				if is_instance_valid(part) and (part as Node3D).is_visible_in_tree():
					return _part_world_center(part as Node3D)
	if variant == Variant.EXPLODER and not is_crawler and _exploder_sac and is_instance_valid(_exploder_sac) and _exploder_sac.is_visible_in_tree():
		return _part_world_center(_exploder_sac)
	var b := spine1_bone if (is_crawler and spine1_bone >= 0) else spine2_bone
	if b >= 0 and b < skeleton.get_bone_count():
		var p := skeleton.to_global(skeleton.get_bone_global_pose(b).origin)
		if p.is_finite():
			return p
	return fb


## Deterministic electrocution pose for contact sheets / visual checks: freezes the convulsion (pose, arcs,
## strobe) at `phase_t` seconds into the seizure. Puts the zombie into deterministic_pose.
func set_shock_preview(phase_t: float, intensity: float = 1.0) -> void:
	if dead:
		return
	deterministic_pose = true
	var k := clampf(intensity, 0.0, 1.0)
	shock_timer = maxf(shock_timer, 1.0)
	_shock_dur = maxf(_shock_dur, shock_timer)
	_shock_clock = phase_t
	_shock_blend = k
	_shock_peak = 0.5 * k
	if variant == Variant.RUNNER and not is_crawler:
		_shock_kneel = 0.85 * k
	if variant == Variant.BUTCHER and not is_crawler and not is_boss:
		_kneel_amt = maxf(_kneel_amt, 0.55 * k)
	_ensure_status_light()
	_ensure_shock_fx()
	if _shock_rng:
		_shock_rng.seed = int(phase_t * 1000.0) + 7919
	_set_shock_fx_active(true)
	_shock_fx_intensity = k
	_regen_shock_arcs(_shock_arc_count(k, false))
	_draw_shock_arcs()
	if _status_light and is_instance_valid(_status_light):
		_status_light.visible = k > 0.01
		_status_light.light_color = Color(0.32, 0.84, 1.0)
		_status_light.light_energy = 2.4 * k


func _is_shock_conductive() -> bool:
	return variant == Variant.BUTCHER or variant == Variant.SIEGE_BRUTE or variant == Variant.TACTICAL_SOLDIER


## Movement multiplier while electrocuted: regulars drift 0.08x at peak recovering to 0.22x, heavies 0.15x, Warden 0.42x.
func _shock_move_mult() -> float:
	if is_boss:
		return 0.42
	if _is_heavy():
		return 0.15
	var u := clampf(shock_timer / maxf(_shock_dur, 0.01), 0.0, 1.0)
	return lerpf(0.22, 0.08, maxf(_shock_peak, u))


## Whole-body pitch of the rig while seizing (per variant silhouette; +x pitches forward).
func _shock_rig_lean() -> float:
	if is_boss:
		return -0.16
	match variant:
		Variant.TACTICAL_SOLDIER: return -0.10
		Variant.ASYLUM_PATIENT: return 0.16
		Variant.RUNNER: return -0.04 + 0.34 * _shock_kneel
		Variant.BRUISER: return 0.10
		Variant.EXPLODER: return -0.14
		Variant.SPITTER: return -0.06
		Variant.SCREAMER: return -0.12
		Variant.BUTCHER: return 0.04
		Variant.SIEGE_BRUTE: return 0.08
	return 0.0


static func _ensure_electrocute_audio() -> void:
	if _electrocute_loaded:
		return
	_electrocute_loaded = true
	var p := "res://assets/audio/zombie_electrocute.wav"
	if ResourceLoader.exists(p):
		_sfx_electrocute = load(p)


func _play_electrocute_sfx(heavy: bool, force := false) -> void:
	if not force and _shock_sfx_cd > 0.0:
		return
	# Crowd limiter: at most 3 crackles start in any 120 ms window so a packed field never clips into mud
	var now := Time.get_ticks_msec()
	if now - _shock_sfx_window_msec > 120:
		_shock_sfx_window_msec = now
		_shock_sfx_window_count = 0
	if not force and _shock_sfx_window_count >= 3:
		return
	_shock_sfx_window_count += 1
	_shock_sfx_cd = 0.9
	_ensure_electrocute_audio()
	var pitch := randf_range(0.78, 0.88) if (heavy or is_boss) else randf_range(0.94, 1.12)
	if _sfx_electrocute and impact_audio:
		impact_audio.stream = _sfx_electrocute
		impact_audio.pitch_scale = pitch * (1.35 if force else 1.0)
		impact_audio.volume_db = 2.0 if force else (-4.0 if _shock_is_chain else -1.0)
		impact_audio.play()
	# Choked agony on the voice channel (the Screamer's vocal cords seize silent)
	if variant != Variant.SCREAMER and growl_player and not _pain_streams.is_empty() and pain_sfx_cd <= 0.0:
		pain_sfx_cd = 0.6
		growl_player.stream = _pain_streams[randi() % _pain_streams.size()]
		growl_player.pitch_scale = pitch * 1.15
		growl_player.volume_db = -2.0
		growl_player.play()


static func _shock_vfx_slot(sparks: bool, gap_ms: int) -> bool:
	# The spark / dust emitters are pooled and shared with gunfire: budget them across the whole crowd
	var now := Time.get_ticks_msec()
	if sparks:
		if now - _shock_spark_global_msec < gap_ms:
			return false
		_shock_spark_global_msec = now
	else:
		if now - _shock_mist_global_msec < gap_ms:
			return false
		_shock_mist_global_msec = now
	return true


func _ensure_shock_fx() -> void:
	if _shock_fx_mi != null and is_instance_valid(_shock_fx_mi):
		return
	if _shock_arc_mat == null:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		m.vertex_color_use_as_albedo = true
		m.albedo_color = Color(1.35, 1.6, 1.9, 1.0) # HDR push so the core blooms on Forward+; clamps cleanly on WebGL2
		m.disable_receive_shadows = true
		# Soft across-the-ribbon profile (transparent edges, hot centre) so arcs read as plasma, not flat paper strips
		var grad := Gradient.new()
		grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		grad.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.0), Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.0)])
		var gt := GradientTexture2D.new()
		gt.gradient = grad
		gt.width = 64
		gt.height = 4
		gt.fill_from = Vector2(0.0, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		m.albedo_texture = gt
		_shock_arc_mat = m
	if _shock_rng == null:
		_shock_rng = RandomNumberGenerator.new()
		_shock_rng.seed = hash(get_instance_id())
	_shock_fx_mesh = ImmediateMesh.new()
	var mi := MeshInstance3D.new()
	mi.name = "ShockArcFX"
	mi.mesh = _shock_fx_mesh
	mi.top_level = true # vertices are written in world space straight from the live bones
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.extra_cull_margin = 1.0
	mi.visible = false
	add_child(mi)
	_shock_fx_mi = mi
	_build_shock_nodes()


func _shock_node_for_part(mi: Node3D) -> Dictionary:
	var cur: Node = mi.get_parent()
	while cur != null and cur != skeleton:
		if cur is BoneAttachment3D:
			var ba := cur as BoneAttachment3D
			var b := ba.bone_idx if ba.bone_idx >= 0 else skeleton.find_bone(ba.bone_name)
			if b < 0:
				return {}
			var ctr := Vector3.ZERO
			if mi is MeshInstance3D and (mi as MeshInstance3D).mesh != null:
				ctr = (mi as MeshInstance3D).mesh.get_aabb().get_center()
			return {"bone": b, "local": _accum_local_to(mi, ba) * ctr, "part": mi}
		cur = cur.get_parent()
	return {}


## Endpoint table for the body arcs: core bones every body has, plus conductive kit hotspots per variant.
func _build_shock_nodes() -> void:
	_shock_nodes.clear()
	_shock_pairs.clear()
	if skeleton == null:
		return
	for b in [head_bone, spine2_bone, l_hand_bone, r_hand_bone, l_shoulder_bone, r_shoulder_bone, hips_bone, l_forearm_bone, r_forearm_bone, l_leg_bone, r_leg_bone]:
		_shock_nodes.append({"bone": int(b), "local": Vector3.ZERO})
	# 0 head, 1 spine2, 2 l_hand, 3 r_hand, 4 l_shoulder, 5 r_shoulder, 6 hips, 7 l_forearm, 8 r_forearm, 9 l_knee, 10 r_knee
	for pr in [[0, 1], [1, 2], [1, 3], [4, 5], [1, 6], [2, 7], [3, 8], [6, 9], [6, 10], [0, 4], [0, 5]]:
		_shock_pairs.append(Vector3i(int(pr[0]), int(pr[1]), 0))
	if boss_archetype == "ravager":
		for sfx_r in ["__BoneScythe", "__RavagerCrest", "__SpikeRidge"]:
			for pn_r in _kit_parts.keys():
				if str(pn_r).ends_with(sfx_r) and is_instance_valid(_kit_parts[pn_r]):
					var nd_r := _shock_node_for_part(_kit_parts[pn_r] as Node3D)
					if not nd_r.is_empty():
						_shock_pairs.append(Vector3i(_shock_nodes.size(), 1, 1))
						_shock_nodes.append(nd_r)
	if is_boss:
		# Warden: visor and pauldron steel arcs
		for pr in [[0, 4], [0, 5], [4, 5]]:
			_shock_pairs.append(Vector3i(int(pr[0]), int(pr[1]), 1))
	var suffixes: Array[String] = []
	match variant:
		Variant.BUTCHER: suffixes = ["__BoneCleaver", "__IronCage", "__HookPauldron"]
		Variant.SIEGE_BRUTE: suffixes = ["__BoilerArmor", "__BackTank", "__WelderMask", "__BoilerPauldron"]
		Variant.RUNNER: suffixes = ["__Shackle"]
		Variant.EXPLODER: suffixes = ["__SacCluster", "__Belly"]
		Variant.SPITTER: suffixes = ["__GoitreSac", "__DorsalSacs"]
		Variant.BRUISER: suffixes = ["__Helmet", "__ChestPlate", "__Pauldron"]
		Variant.SHIELD_TROOPER: suffixes = ["__RiotShield", "__BallisticHelmet", "__TacticalPlate"]
	var hot: Array[int] = []
	for sfx in suffixes:
		for pn in _kit_parts.keys():
			if str(pn).ends_with(sfx) and is_instance_valid(_kit_parts[pn]):
				var nd := _shock_node_for_part(_kit_parts[pn] as Node3D)
				if not nd.is_empty():
					hot.append(_shock_nodes.size())
					_shock_nodes.append(nd)
	if variant == Variant.EXPLODER and hot.is_empty() and _exploder_sac and is_instance_valid(_exploder_sac):
		var nd2 := _shock_node_for_part(_exploder_sac)
		if not nd2.is_empty():
			hot.append(_shock_nodes.size())
			_shock_nodes.append(nd2)
	# Each hotspot jumps to the spine and to its neighbouring hotspot; Runner shackles / Exploder sac also to the hands
	for i in range(hot.size()):
		_shock_pairs.append(Vector3i(hot[i], 1, 1))
		if i + 1 < hot.size():
			_shock_pairs.append(Vector3i(hot[i], hot[i + 1], 1))
		if variant == Variant.RUNNER or variant == Variant.EXPLODER or variant == Variant.SPITTER:
			_shock_pairs.append(Vector3i(hot[i], 2 if (i % 2 == 0) else 3, 1))
	if variant == Variant.BUTCHER and hot.size() >= 2:
		_shock_pairs.append(Vector3i(hot[0], 3, 1)) # cleaver -> its gripping hand


func _shock_node_pos(i: int, sk_xf: Transform3D) -> Vector3:
	if i < 0 or i >= _shock_nodes.size():
		return Vector3.INF
	var n: Dictionary = _shock_nodes[i]
	if n.has("part"):
		var part = n["part"]
		if not is_instance_valid(part) or not (part as Node3D).is_visible_in_tree():
			return Vector3.INF
	var b: int = int(n["bone"])
	if b < 0 or b >= skeleton.get_bone_count():
		return Vector3.INF
	return sk_xf * (skeleton.get_bone_global_pose(b) * (n["local"] as Vector3))


func _shock_arc_count(inten: float, corpse: bool) -> int:
	if OS.has_feature("web"):
		return 1 if corpse else 2
	if corpse:
		return 4 if inten > 0.45 else 3
	return 6 if inten > 0.75 else 5


func _regen_shock_arcs(count: int) -> void:
	_shock_arcs.clear()
	if _shock_pairs.is_empty() or _shock_rng == null:
		return
	var hot_idx: Array[int] = []
	for pi in range(_shock_pairs.size()):
		if _shock_pairs[pi].z == 1:
			hot_idx.append(pi)
	var segs := 5 if OS.has_feature("web") else 7
	for ai in range(count):
		var pick := 0
		if not hot_idx.is_empty() and (ai == 0 or _shock_rng.randf() < 0.45):
			pick = hot_idx[_shock_rng.randi() % hot_idx.size()]
		else:
			pick = _shock_rng.randi() % _shock_pairs.size()
		var pr := _shock_pairs[pick]
		var offs := PackedVector2Array()
		for _si in range(segs - 1):
			offs.append(Vector2(_shock_rng.randf_range(-1.0, 1.0), _shock_rng.randf_range(-1.0, 1.0)))
		var arc := {
			"a": pr.x, "b": pr.y, "offs": offs,
			"ja": Vector3(_shock_rng.randf_range(-1.0, 1.0), _shock_rng.randf_range(-1.0, 1.0), _shock_rng.randf_range(-1.0, 1.0)) * 0.045,
			"jb": Vector3(_shock_rng.randf_range(-1.0, 1.0), _shock_rng.randf_range(-1.0, 1.0), _shock_rng.randf_range(-1.0, 1.0)) * 0.045,
			"amp": _shock_rng.randf_range(0.10, 0.20),
			"gain": _shock_rng.randf_range(0.6, 1.0) * (1.15 if pr.z == 1 else 1.0),
			"fhz": _shock_rng.randf_range(35.0, 55.0) * TAU,
			"fph": _shock_rng.randf() * TAU,
			"fork": (_shock_rng.randi_range(1, segs - 2) if _shock_rng.randf() < 0.4 else -1),
			"fdir": Vector3(_shock_rng.randf_range(-1.0, 1.0), _shock_rng.randf_range(-0.4, 1.0), _shock_rng.randf_range(-1.0, 1.0)).normalized(),
			"flen": _shock_rng.randf_range(0.07, 0.17),
		}
		_shock_arcs.append(arc)


func _on_shock_skeleton_updated() -> void:
	_draw_shock_arcs()


## Rebuilds the arc ribbons from the final (animated + convulsion-posed or ragdoll) bone poses.
static func _is_lite_fx() -> bool:
	if _lite_fx < 0:
		_lite_fx = 1 if (OS.has_feature("web") or RenderingServer.get_current_rendering_method() == "gl_compatibility") else 0
	return _lite_fx == 1


func _draw_shock_arcs() -> void:
	if _shock_fx_mesh == null:
		return
	# WebGL2 / Compatibility: rebuild the ImmediateMesh ribbons every 3rd frame (staggered per zombie) while they
	# are live; each rebuild re-uploads a vertex buffer. Clearing them (shock over) still happens at once.
	if _is_lite_fx() and _shock_fx_on and not _shock_arcs.is_empty() and _shock_fx_mesh.get_surface_count() > 0 			and (Engine.get_process_frames() + int(get_instance_id() % 3)) % 3 != 0:
		return
	_shock_last_draw_frame = Engine.get_process_frames()
	_shock_fx_mesh.clear_surfaces()
	if not _shock_fx_on or _shock_arcs.is_empty() or skeleton == null or not is_instance_valid(skeleton):
		return
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp else null
	var cam_pos := cam.global_position if cam else global_position + Vector3(0.0, 1.6, 3.0)
	if cam_pos.distance_squared_to(global_position) > 2025.0:
		return # beyond 45 m the arcs are sub-pixel: skip the rebuild
	var sk_xf := skeleton.global_transform
	var w_k := clampf(_model_scale_val, 0.85, 1.6) * (1.25 if is_boss else 1.0)
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	for arc: Dictionary in _shock_arcs:
		var pa := _shock_node_pos(int(arc["a"]), sk_xf)
		var pb := _shock_node_pos(int(arc["b"]), sk_xf)
		if not pa.is_finite() or not pb.is_finite():
			continue
		pa += arc["ja"] as Vector3
		pb += arc["jb"] as Vector3
		var seg := pb - pa
		var ln := seg.length()
		if ln < 0.03:
			continue
		var flick := 0.66 + 0.34 * sin(_shock_clock * float(arc["fhz"]) + float(arc["fph"])) # strobes, never blinks out
		var g := float(arc["gain"]) * flick * _shock_fx_intensity
		if g < 0.04:
			continue
		var dir := seg / ln
		var p1 := dir.cross(Vector3.UP) if absf(dir.y) < 0.95 else dir.cross(Vector3.RIGHT)
		p1 = p1.normalized()
		var p2 := dir.cross(p1).normalized()
		var offs: PackedVector2Array = arc["offs"]
		var n := offs.size() + 1
		var amp := float(arc["amp"]) * ln
		var pts := PackedVector3Array()
		pts.append(pa)
		for i in range(1, n):
			var t := float(i) / float(n)
			var env := sin(PI * t)
			var o := offs[i - 1]
			pts.append(pa + seg * t + (p1 * o.x + p2 * o.y) * (amp * env))
		pts.append(pb)
		_shock_ribbon(verts, cols, uvs, pts, cam_pos, 0.055 * w_k, Color(0.22, 0.58, 1.0, 0.50 * g))
		_shock_ribbon(verts, cols, uvs, pts, cam_pos, 0.016 * w_k, Color(0.90, 0.98, 1.0, minf(1.0, 1.1 * g)))
		var fi := int(arc["fork"])
		if fi > 0 and fi < pts.size() - 1:
			var f0 := pts[fi]
			var fl := float(arc["flen"])
			var fd := arc["fdir"] as Vector3
			var kink := f0 + fd * (fl * 0.5) + p1 * (fl * 0.25 * offs[0].x)
			var fork_pts := PackedVector3Array([f0, kink, f0 + fd * fl])
			_shock_ribbon(verts, cols, uvs, fork_pts, cam_pos, 0.011 * w_k, Color(0.70, 0.90, 1.0, 0.85 * g))
	if verts.is_empty():
		return
	_shock_fx_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _shock_arc_mat)
	for vi in range(verts.size()):
		_shock_fx_mesh.surface_set_color(cols[vi])
		_shock_fx_mesh.surface_set_uv(uvs[vi])
		_shock_fx_mesh.surface_add_vertex(verts[vi])
	_shock_fx_mesh.surface_end()


static func _shock_ribbon(verts: PackedVector3Array, cols: PackedColorArray, uvs: PackedVector2Array, pts: PackedVector3Array, cam_pos: Vector3, half_w: float, col: Color) -> void:
	# Camera-facing strip along the bolt polyline (2 triangles per segment), tapered at both tips
	var last := pts.size() - 1
	for i in range(last):
		var a := pts[i]
		var b := pts[i + 1]
		var side := (b - a).cross(cam_pos - (a + b) * 0.5)
		if side.length_squared() < 1e-10:
			continue
		side = side.normalized()
		var wa := half_w * (0.35 if i == 0 else 1.0)
		var wb := half_w * (0.35 if i + 1 == last else 1.0)
		verts.append_array(PackedVector3Array([a - side * wa, a + side * wa, b + side * wb, a - side * wa, b + side * wb, b - side * wb]))
		uvs.append_array(PackedVector2Array([Vector2(0.0, 0.5), Vector2(1.0, 0.5), Vector2(1.0, 0.5), Vector2(0.0, 0.5), Vector2(1.0, 0.5), Vector2(0.0, 0.5)]))
		for _k in range(6):
			cols.append(col)


func _set_shock_fx_active(on: bool) -> void:
	if on and (_shock_fx_mi == null or not is_instance_valid(_shock_fx_mi)):
		return
	if on == _shock_fx_on:
		return
	_shock_fx_on = on
	if _shock_fx_mi and is_instance_valid(_shock_fx_mi):
		_shock_fx_mi.visible = on
	if skeleton and is_instance_valid(skeleton):
		var cb := Callable(self, "_on_shock_skeleton_updated")
		if on and not skeleton.skeleton_updated.is_connected(cb):
			skeleton.skeleton_updated.connect(cb)
		elif not on and skeleton.skeleton_updated.is_connected(cb):
			skeleton.skeleton_updated.disconnect(cb)
	if not on:
		if _shock_fx_mesh:
			_shock_fx_mesh.clear_surfaces()
		_shock_arcs.clear()
		_restore_shock_sacs()


func _free_shock_fx() -> void:
	_set_shock_fx_active(false)
	if _shock_fx_mi and is_instance_valid(_shock_fx_mi):
		_shock_fx_mi.queue_free()
	_shock_fx_mi = null
	_shock_fx_mesh = null
	_shock_nodes.clear()
	_shock_pairs.clear()


func _restore_shock_sacs() -> void:
	for pn in _shock_sac_base.keys():
		var mi = _kit_parts.get(pn)
		if is_instance_valid(mi):
			(mi as Node3D).transform = (_shock_sac_base[pn] as Array)[0]
	_shock_sac_base.clear()


## Per-frame electrocution FX: arc re-rolls, spark pops, ozone smoke, variant hotspots, desktop strobe light.
func _update_shock_fx(delta: float, intensity: float) -> void:
	_ensure_shock_fx()
	_set_shock_fx_active(true)
	if not _shock_fx_on:
		return
	var corpse := dead
	_shock_fx_intensity = clampf(intensity, 0.0, 1.0)
	var web := OS.has_feature("web")
	_shock_arc_t -= delta
	if _shock_arc_t <= 0.0:
		_shock_arc_t = _shock_rng.randf_range(0.06, 0.09) * (1.8 if corpse else 1.0)
		_regen_shock_arcs(_shock_arc_count(_shock_fx_intensity, corpse))
	# Skeleton updates normally drive the redraw; keep the arcs glued on when it skips frames (culled anim, web)
	if Engine.get_process_frames() - _shock_last_draw_frame > 2:
		_draw_shock_arcs()
	if VFXManager.instance:
		_shock_spark_t -= delta
		if _shock_spark_t <= 0.0:
			_shock_spark_t = _shock_rng.randf_range(0.20, 0.36) / maxf(_shock_fx_intensity, 0.35) * (2.0 if web else 1.0) * (2.2 if corpse else 1.0)
			if _shock_vfx_slot(true, 70):
				var sp_pos := get_shock_anchor_pos()
				if not _shock_arcs.is_empty() and skeleton:
					var arc: Dictionary = _shock_arcs[_shock_rng.randi() % _shock_arcs.size()]
					var ep := _shock_node_pos(int(arc["a"]) if _shock_rng.randf() < 0.5 else int(arc["b"]), skeleton.global_transform)
					if ep.is_finite():
						sp_pos = ep
				var sd := Vector3(_shock_rng.randf_range(-1.0, 1.0), _shock_rng.randf_range(0.3, 1.0), _shock_rng.randf_range(-1.0, 1.0)).normalized()
				VFXManager.instance.spawn_parry_sparks(sp_pos, sd)
		_shock_smoke_t -= delta
		if _shock_smoke_t <= 0.0:
			_shock_smoke_t = _shock_rng.randf_range(0.55, 0.85) * (1.6 if web else 1.0)
			if _shock_vfx_slot(false, 110):
				# Thin rising ozone / scorched-hair smoke
				VFXManager.instance.spawn_tinted_mist(get_shock_anchor_pos() + Vector3(0.0, 0.18, 0.0), Vector3.UP, Color(0.70, 0.78, 0.86, 0.22), 0.22)
		if variant == Variant.SPITTER and not corpse and not is_crawler:
			_shock_mist_t -= delta
			if _shock_mist_t <= 0.0:
				_shock_mist_t = 0.32
				if _shock_vfx_slot(false, 90):
					var fwd := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
					VFXManager.instance.spawn_tinted_mist(_mouth_position(), (fwd * 0.3 + Vector3.UP).normalized(), Color(0.45, 1.0, 0.80, 0.35), 0.35)
	# Exploder: the volatile kit sacs swell and throb as the charge builds toward overload
	if variant == Variant.EXPLODER and not corpse and not _exploder_detonated and not _kit_parts.is_empty():
		var over := clampf(_shock_accum / 2.2, 0.0, 1.0)
		var sc := 1.0 + _shock_blend * (0.04 + 0.05 * absf(sin(_shock_clock * 21.0))) + 0.06 * over * _shock_blend
		for pn in _kit_parts.keys():
			var nm := str(pn)
			if not ("Sac" in nm or "Belly" in nm):
				continue
			var mi = _kit_parts[pn]
			if not is_instance_valid(mi) or not (mi is MeshInstance3D) or (mi as MeshInstance3D).mesh == null:
				continue
			if not _shock_sac_base.has(pn):
				_shock_sac_base[pn] = [(mi as Node3D).transform, (mi as MeshInstance3D).mesh.get_aabb().get_center()]
			var base: Array = _shock_sac_base[pn]
			var bxf: Transform3D = base[0]
			var ctr: Vector3 = base[1]
			(mi as Node3D).transform = Transform3D(bxf.basis * Basis.from_scale(Vector3.ONE * sc), bxf.origin + bxf.basis * (ctr * (1.0 - sc)))


func _tick_shock_motion(delta: float) -> void:
	_shock_age = minf(_shock_age + delta, 99.0)
	if _shock_sfx_cd > 0.0:
		_shock_sfx_cd = maxf(0.0, _shock_sfx_cd - delta)
	var active := shock_timer > 0.0
	if not active and _shock_blend <= 0.0 and _shock_kneel <= 0.0 and not _shock_fx_on:
		return
	_shock_clock += delta
	var want := clampf(shock_timer / 0.35, 0.0, 1.0) if active else 0.0
	_shock_blend = move_toward(_shock_blend, want, delta * (12.0 if want > _shock_blend else 3.5))
	_shock_peak = move_toward(_shock_peak, 0.0, delta * 1.7)
	_shock_skid_t = maxf(0.0, _shock_skid_t - delta)
	var kw := 0.85 if (_shock_skid_t > 0.0 and active) else 0.0
	_shock_kneel = move_toward(_shock_kneel, kw, delta * (9.0 if kw > _shock_kneel else 2.2))
	var inten := _shock_blend * (0.7 + 0.3 * _shock_peak)
	if inten > 0.01:
		_update_shock_fx(delta, inten)
	elif _shock_fx_on:
		_set_shock_fx_active(false)


## Volatile Sac Overload: ~2.2 s of cumulative current destabilises the Exploder's chest sac and it goes up.
func _shock_overload_exploder() -> void:
	var p := get_shock_anchor_pos()
	if VFXManager.instance:
		VFXManager.instance.spawn_parry_sparks(p, Vector3.UP)
		VFXManager.instance.spawn_parry_sparks(p, (Vector3(sin(rotation.y), 0.0, cos(rotation.y)) + Vector3.UP).normalized())
		VFXManager.instance.spawn_tinted_mist(p, Vector3.UP, Color(0.55, 0.85, 1.0, 0.7), 1.2)
	_play_electrocute_sfx(false, true)
	if target and is_instance_valid(target) and target.has_signal("score_event"):
		target.emit_signal("score_event", "SAC OVERLOAD", 60)
	apply_status_damage(health + 50.0) # the death path detonates the sac and starts the electrocution finisher


## Electrocution death finisher: violent galvanic spasm on ragdoll entry, then residual arcs and twitches.
func _shock_death_finisher() -> void:
	shock_timer = 0.0
	_shock_blend = 0.0
	_shock_kneel = 0.0
	if _status_light and is_instance_valid(_status_light):
		_status_light.visible = false
	_corpse_shock_timer = 1.25
	_corpse_twitch_t = 0.05
	_ensure_shock_fx()
	_set_shock_fx_active(true)
	_shock_arc_t = 0.0
	if not _ragdoll_active:
		return
	var away := Vector3.ZERO
	if _shock_source.is_finite():
		away = global_position - _shock_source
	away.y = 0.0
	away = away.normalized() if away.length_squared() > 0.0004 else -global_transform.basis.z
	var k := clampf(_impulse_scale, 0.25, 1.35)
	_add_pending(_pb_spine2, (away * 10.0 + Vector3.UP * 7.0) * k)
	_add_pending(_pb_head, Vector3(randf_range(-1.0, 1.0), 0.6, randf_range(-1.0, 1.0)) * (4.0 * k))
	_add_pending(_pb_l_arm, Vector3(randf_range(-1.0, 1.0), 1.2, randf_range(-1.0, 1.0)).normalized() * (6.5 * k))
	_add_pending(_pb_r_arm, Vector3(randf_range(-1.0, 1.0), 1.2, randf_range(-1.0, 1.0)).normalized() * (6.5 * k))
	_add_pending(_pb_l_leg, Vector3(randf_range(-1.0, 1.0), 0.2, randf_range(-1.0, 1.0)).normalized() * (5.0 * k))
	_add_pending(_pb_r_leg, Vector3(randf_range(-1.0, 1.0), 0.2, randf_range(-1.0, 1.0)).normalized() * (5.0 * k))


func _tick_corpse_shock(delta: float) -> void:
	_corpse_shock_timer = maxf(0.0, _corpse_shock_timer - delta)
	_shock_clock += delta
	if _status_light and is_instance_valid(_status_light):
		_status_light.visible = false
	var u := _corpse_shock_timer / 1.25
	if u <= 0.0 or death_settled:
		_corpse_shock_timer = 0.0
		_free_shock_fx()
		return
	if _ragdoll_active:
		_corpse_twitch_t -= delta
		if _corpse_twitch_t <= 0.0:
			_corpse_twitch_t = randf_range(0.08, 0.16) + (1.0 - u) * 0.12
			var limbs := [_pb_l_arm, _pb_r_arm, _pb_head, _pb_l_leg, _pb_r_leg, _pb_spine2]
			var pb = limbs[randi() % limbs.size()]
			if is_instance_valid(pb):
				var pbb := pb as PhysicalBone3D
				var dir := Vector3(randf_range(-1.0, 1.0), randf_range(0.2, 1.0), randf_range(-1.0, 1.0)).normalized()
				pbb.apply_central_impulse(dir * (pbb.mass * (0.55 + 0.9 * u)))
	_update_shock_fx(delta, 0.30 + 0.62 * u) # residual crackle stays readable until the body settles


func apply_bleed(dur: float, dps: float = 22.0) -> void:
	dormant_disturb("bleed")
	if dead:
		return
	bleed_timer = maxf(bleed_timer, dur)
	bleed_dps = maxf(bleed_dps, dps)


func enter_crawler() -> void:
	dormant_disturb("crawler")
	if dead or is_crawler or _is_heavy() or variant == Variant.HELLHOUND:
		return
	# A crippled SEATED / FLOOR sleeper drops straight into the crawl from where it is, never standing up first
	if _is_low_sleeper_rising():
		if state == State.KNOCKDOWN:
			state = State.TRIPPED
			state_timer = 0.45
			_knock_lay = 0.0
			collision_layer = 4
		_begin_low_crawl()
	is_crawler = true
	move_speed = minf(move_speed, 1.18)
	_lunge_speed = 2.6
	_trigger_range = 1.65
	# The legs go and the body is thrown down onto its hands; it is already clawing forward as it lands
	_crawl_scramble_t = 1.6
	_crawl_eager = 1.0
	if sk_mod and sk_mod is ZombieSkeletonModifier and _low_mode == 0:
		var sm := sk_mod as ZombieSkeletonModifier
		sm.add_pelvis_drop(-3.0)
		sm.add_spring_impulse(l_arm_bone, Vector3(-9.0, 2.0, -3.0))
		sm.add_spring_impulse(r_arm_bone, Vector3(-9.0, -2.0, 3.0))
		sm.add_spring_impulse(head_bone, Vector3(8.0, randf_range(-3.0, 3.0), 0.0))
		sm.add_spring_impulse(spine2_bone, Vector3(5.0, 0.0, 0.0))
	if _body_col and is_instance_valid(_body_col) and _body_col.shape is CapsuleShape3D:
		var cap := (_body_col.shape as CapsuleShape3D).duplicate() as CapsuleShape3D
		cap.radius = 0.34
		cap.height = 0.72
		_body_col.shape = cap
		_body_col.position = Vector3(0.0, 0.36, 0.0)
	if state == State.CHASE or state == State.WINDUP or state == State.GRAB or state == State.SPECIAL or state == State.LEAP or state == State.CHARGE:
		_drop_grab()
		_release_token()
		floor_snap_length = 0.1
		state = State.TRIPPED
		state_timer = 0.45


func _detonate_exploder(was_headshot: bool) -> void:
	if _exploder_detonated or variant != Variant.EXPLODER:
		return
	_exploder_detonated = true
	for ka in _kit_attachments:
		if is_instance_valid(ka):
			ka.queue_free()
	for smi in _kit_skinned:
		if is_instance_valid(smi):
			smi.queue_free()
	if not _kit_attachments.is_empty() or not _kit_skinned.is_empty():
		_kit_attachments.clear()
		_kit_skinned.clear()
		_kit_parts.clear()
		_exploder_sac = null
	if _exploder_attach and is_instance_valid(_exploder_attach):
		_exploder_attach.queue_free()
		_exploder_attach = null
		_exploder_sac = null
		_exploder_light = null
	elif _exploder_sac and is_instance_valid(_exploder_sac):
		_exploder_sac.visible = false
	if _exploder_light and is_instance_valid(_exploder_light):
		_exploder_light.visible = false
	if was_headshot:
		# Precision headshot defuses the volatile chest sac cleanly!
		if VFXManager.instance:
			VFXManager.instance.spawn_blood_impact(global_position + Vector3(0, 1.2, 0), Vector3.UP, 1.1, true, true)
		return
	# Audible heavy blast SFX on Exploder detonation!
	if impact_audio and _death_stream:
		impact_audio.stream = _death_stream
		impact_audio.pitch_scale = 0.45
		impact_audio.volume_db = 4.0
		impact_audio.play()
	if target and is_instance_valid(target) and target.has_method("_play_gun_sfx") and "_weapon_audio" in target:
		var wa: Array = target._weapon_audio
		if wa.size() > 2 and wa[2]:
			target._play_gun_sfx(wa[2], 0.52)
	var pos := global_position + Vector3(0.0, 1.0, 0.0)
	var radius := 4.8
	var space := get_world_3d().direct_space_state
	if VFXManager.instance:
		VFXManager.instance.spawn_blood_impact(pos, Vector3.UP, 2.0, true, true)
	# Blast nearby zombies (chain reactions!)
	for z_raw in _all_zombies.duplicate():
		var oz := z_raw as ZombieAI
		if oz == self or not is_instance_valid(oz) or oz.dead:
			continue
		var d := oz.global_position.distance_to(global_position)
		if d <= radius and absf(oz.global_position.y - global_position.y) <= 2.5:
			var clear := true
			if space:
				var q := PhysicsRayQueryParameters3D.create(pos, oz.global_position + Vector3(0.0, 0.9, 0.0), 1)
				clear = space.intersect_ray(q).is_empty()
			if clear:
				var falloff := clampf(1.0 - (d / radius) * 0.65, 0.35, 1.0)
				var bdir := (oz.global_position + Vector3(0, 1.0, 0) - pos).normalized()
				oz.prime_blast_death(bdir, falloff)
				var res := oz.apply_shot([{"zone": "CHEST", "pos": oz.global_position + Vector3(0, 1.0, 0), "dir": bdir, "dmg": 185.0 * falloff, "dist": d}], 2)
				if bool(res.get("killed", false)) and target and is_instance_valid(target) and target.has_signal("hit_confirmed"):
					target.emit_signal("hit_confirmed", false, true)
				if not oz.dead:
					oz.velocity += bdir * (7.5 * falloff)
	# Blast nearby player (respects LOS & god_mode)
	if target and is_instance_valid(target):
		var dp := target.global_position.distance_to(global_position)
		if dp <= radius and absf(target.global_position.y - global_position.y) <= 2.5:
			var clear_p := true
			if space:
				var qp := PhysicsRayQueryParameters3D.create(pos, target.global_position + Vector3(0.0, 1.1, 0.0), 1)
				clear_p = space.intersect_ray(qp).is_empty()
			if clear_p and target.has_method("take_damage"):
				var pdmg := clampf(44.0 * (1.0 - dp / radius), 12.0, 44.0)
				_stamp_killer(); target.take_damage(pdmg, pos)
		if "trauma" in target:
			target.trauma = minf(1.0, float(target.trauma) + clampf(1.0 - dp / 12.0, 0.15, 0.75))
	if target and is_instance_valid(target) and target.has_method("_spawn_hazard_pool"):
		target._spawn_hazard_pool("frag_flash", global_position, 0.32, 3.2)


func _ensure_status_light() -> void:
	if OS.has_feature("web") or RenderingServer.get_current_rendering_method() == "gl_compatibility":
		return
	if _status_light == null or not is_instance_valid(_status_light):
		_status_light = OmniLight3D.new()
		_status_light.position = Vector3(0.0, 1.15, 0.0)
		_status_light.omni_range = 2.6
		_status_light.shadow_enabled = false
		_status_light.light_cull_mask = 0xFFFFD
		_status_light.light_volumetric_fog_energy = 0.0
		add_child(_status_light)


func apply_knockback(imp: Vector3) -> void:
	if dead:
		return
	dormant_disturb("knockback")
	var horiz := Vector3(imp.x, 0.0, imp.z) * _impulse_scale
	_knockback_vel = (_knockback_vel + horiz).limit_length(10.0)
	_knockback_edge_check(_knockback_vel)


func apply_status_damage(dmg: float) -> void:
	if dead or dmg <= 0.0:
		return
	dormant_disturb("status_damage")
	health -= dmg
	if health <= 0.0:
		var died_shocked := shock_timer > 0.05
		var died_burning := burn_timer > 0.05
		death_cause = "burn" if died_burning else ("shock" if died_shocked else ("bleed" if bleed_timer > 0.0 else "damage"))
		if died_burning:
			_corpse_smolder_timer = _smolder_len()
			_apply_burn_char(maxf(_burn_char, 0.85))
		else:
			_set_burn_fx_visible(false)
		# Corpses never keep a dynamic status OmniLight: the self-lit smolder flames carry the glow
		if _status_light and is_instance_valid(_status_light):
			_status_light.visible = false
		burn_timer = 0.0
		shock_timer = 0.0
		bleed_timer = 0.0
		dead = true
		_drop_grab()
		state = State.DEAD
		_release_token()
		if variant == Variant.EXPLODER:
			_detonate_exploder(false)
		_death_extras()
		if growl_player and _death_stream:
			growl_player.stream = _death_stream
			growl_player.pitch_scale = 0.72 if _is_heavy() else randf_range(0.90, 1.08)
			growl_player.volume_db = -1.5
			growl_player.play()
		if target and is_instance_valid(target) and target.has_signal("hit_confirmed"):
			target.emit_signal("hit_confirmed", false, true)
		emit_signal("died", self, false)
		# it goes down the way it was heading (on its face, if it was standing still)
		var fall := Vector3(velocity.x, 0.0, velocity.z)
		if fall.length_squared() < 0.09:
			fall = Vector3(sin(rotation.y), 0.0, cos(rotation.y))
		_enter_ragdoll((fall.normalized() + Vector3(0.0, 0.15, 0.0)).normalized(), dmg, "CHEST", 2.0, 1)
		if died_shocked:
			_shock_death_finisher()
		_register_corpse(self)


func _tick_status_effects(delta: float) -> void:
	if _burn_panic_cd > 0.0:
		_burn_panic_cd = maxf(0.0, _burn_panic_cd - delta)
	if _burn_flail > 0.0:
		_burn_flail = maxf(0.0, _burn_flail - delta * 0.75)
	if dead:
		if _corpse_shock_timer > 0.0:
			_tick_corpse_shock(delta)
		elif _shock_fx_on:
			_free_shock_fx()
		if _exploder_light and is_instance_valid(_exploder_light):
			_exploder_light.visible = false
		if _corpse_smolder_timer > 0.0 and not death_settled:
			_corpse_smolder_timer = maxf(0.0, _corpse_smolder_timer - delta)
			var sm_u := clampf(_corpse_smolder_timer / _smolder_len(), 0.0, 1.0)
			_set_burn_fx_visible(sm_u > 0.02)
			# Flames die back fast, then the charred body keeps smouldering: low licks, thick smoke, glowing char
			_update_burn_fx_visuals(delta, maxf(smoothstep(0.55, 1.0, sm_u) * 0.85, 0.24 * minf(1.0, sm_u * 6.0)))
			if _status_light and is_instance_valid(_status_light):
				_status_light.visible = false
			if _corpse_smolder_timer <= 0.0:
				_set_burn_fx_visible(false)
				if _status_light and is_instance_valid(_status_light):
					_status_light.visible = false
		else:
			if _status_light and is_instance_valid(_status_light):
				_status_light.visible = false
			_set_burn_fx_visible(false)
		return
	if variant == Variant.EXPLODER and _exploder_sac and is_instance_valid(_exploder_sac):
		_tick_bloater_glow()
		var pulse := 1.0 + 0.14 * sin(Time.get_ticks_msec() * 0.012)
		var shk := _shock_blend
		if _kit_parts.is_empty():
			_exploder_sac.scale = Vector3.ONE * (pulse + shk * (0.06 + 0.08 * absf(sin(_shock_clock * 21.0))))
		if _exploder_light and is_instance_valid(_exploder_light):
			_exploder_light.light_energy = ((0.50 + 0.22 * sin(Time.get_ticks_msec() * 0.012)) if not _kit_parts.is_empty() else (1.6 + 0.9 * sin(Time.get_ticks_msec() * 0.012))) \
					* (1.0 + 1.5 * _volatile_swell())
			_exploder_light.light_color = Color(1.0, 0.50, 0.12).lerp(Color(0.62, 0.88, 1.0), 0.65 * shk)
			if shk > 0.01:
				# Overcharged sac strobing faster and harder as the cumulative charge nears overload
				var over := clampf(_shock_accum / 2.2, 0.0, 1.0)
				var strobe := 1.0 if fposmod(_shock_clock * (9.0 + 26.0 * over), 1.0) < 0.45 else 0.2
				_exploder_light.light_energy += shk * strobe * (1.2 + 2.4 * over)
	var any_fx := false
	if burn_timer > 0.0:
		any_fx = true
		_ensure_burn_fx()
		_set_burn_fx_visible(true)
		if _status_light == null or not is_instance_valid(_status_light):
			_ensure_status_light()
		_burn_heat_level = maxf(0.75, _burn_heat_level - delta * 0.25)
		var fade_b := clampf(burn_timer / 0.85, 0.25, 1.0)
		_update_burn_fx_visuals(delta, _burn_heat_level * fade_b)
		# Charring starts the moment the body catches: a fast sear over the first ~1.5 s, then a slow deepening
		_apply_burn_char(_burn_char + delta * (0.52 if _burn_char < 0.72 else 0.14))
		burn_timer = maxf(0.0, burn_timer - delta)
		_burn_tick += delta
		if _burn_tick >= 0.22:
			# Damage the burn time actually elapsed, so long frames never under-burn
			var burn_dt := _burn_tick
			_burn_tick = 0.0
			apply_status_damage(burn_dps * burn_dt)
			if dead:
				return
	else:
		_burn_heat_level = 0.0
		_set_burn_fx_visible(false)
		if _burn_live > 0.0:
			_burn_live = maxf(0.0, _burn_live - delta * 1.5)
			for cm in _burn_char_mats:
				if cm:
					cm.set_shader_parameter("burn_live", _burn_live)
		if is_instance_valid(_burn_crackle):
			_burn_crackle.queue_free()
			_burn_crackle = null
	if shock_timer > 0.0:
		any_fx = true
		shock_timer = maxf(0.0, shock_timer - delta)
		_shock_accum += delta
		_shock_tick += delta
		if _shock_tick >= 0.40:
			_shock_tick = 0.0
			# Metal-armoured bodies conduct: Butcher steel, Siege boiler plate, Soldier webbing & plates
			var sdmg := 20.0 if _is_shock_conductive() else 16.0
			if variant == Variant.SIEGE_BRUTE and _back_tank_hp > 0.0 and not _tank_blown and _vent_timer <= 0.0:
				# The current cooks the pressurised back tank (1.6x) and can rupture it into the steam-vent panic
				_back_tank_hp -= sdmg * 1.6
				if VFXManager.instance and _shock_vfx_slot(true, 60):
					VFXManager.instance.spawn_parry_sparks(_tank_world_pos(), (-Vector3(sin(rotation.y), 0.0, cos(rotation.y)) + Vector3.UP).normalized())
				if _back_tank_hp <= 0.0:
					_rupture_tank()
			apply_status_damage(sdmg)
			if dead:
				return
		if variant == Variant.EXPLODER and not is_crawler and not _exploder_detonated and _shock_accum >= 2.2:
			_shock_overload_exploder()
			if dead:
				return
	else:
		_shock_accum = maxf(0.0, _shock_accum - delta * 0.35)
	_tick_shock_motion(delta)
	if _shock_blend > 0.05:
		any_fx = true
	if bleed_timer > 0.0:
		bleed_timer = maxf(0.0, bleed_timer - delta)
		_bleed_tick += delta
		if _bleed_tick >= 0.40:
			_bleed_tick = 0.0
			if VFXManager.instance:
				VFXManager.instance.spawn_blood_impact(global_position + Vector3(0.0, 0.45 if is_crawler else 1.05, 0.0), Vector3.DOWN, 0.45, false, false)
			if sk_mod and sk_mod is ZombieSkeletonModifier:
				(sk_mod as ZombieSkeletonModifier).pain_jolt(0.45) # each pulse of the wound doubles it a little
			apply_status_damage(bleed_dps * 0.40)
			if dead:
				return
	if _status_light and is_instance_valid(_status_light):
		_status_light.visible = any_fx and not dead
		if any_fx and not dead:
			if shock_timer > 0.0 or _shock_blend > 0.05:
				# Erratic 35-55 Hz arc strobe (aliases against the frame rate into a crackling, never-regular flicker)
				_status_light.light_color = Color(0.32, 0.84, 1.0)
				var strobe := 1.0 if fposmod(_shock_clock * _shock_strobe_hz, 1.0) < 0.42 else 0.12
				var flick := 0.6 + 0.4 * sin(_shock_clock * 151.0)
				_status_light.light_energy = (0.35 + 2.9 * strobe * flick) * maxf(_shock_blend, 0.3)
			else:
				_status_light.light_color = Color(1.0, 0.40, 0.08)
				_status_light.light_energy = (1.7 + 0.75 * sin(Time.get_ticks_msec() * 0.032)) * maxf(0.75, _burn_heat_level)


func get_bone_for_zone(zone: String) -> int:
	match zone:
		"HEAD": return head_bone if head_bone >= 0 else spine2_bone
		"ARM_L": return l_arm_bone if l_arm_bone >= 0 else spine2_bone
		"ARM_R": return r_arm_bone if r_arm_bone >= 0 else spine2_bone
		"LEG_L": return l_upleg_bone if l_upleg_bone >= 0 else hips_bone
		"LEG_R": return r_upleg_bone if r_upleg_bone >= 0 else hips_bone
		_: return spine2_bone if spine2_bone >= 0 else hips_bone


func _can_relocate_unseen() -> bool:
	if global_position.y < -15.0:
		return true
	var cam := (target as PlayerBodycam).camera if target is PlayerBodycam else get_viewport().get_camera_3d()
	if cam == null:
		return false
	# Test a conservative volume so a head, limb or large variant at the screen edge counts.
	var radius := maxf(1.65, _model_scale_val * 1.65)
	var centre := global_position + Vector3.UP * radius * 0.75
	var outside := false
	for plane in cam.get_frustum():
		if plane.distance_to(centre) > radius:
			outside = true
			break
	if not outside:
		return false
	if global_position.distance_squared_to(target.global_position) <= 18.0 * 18.0:
		var space := get_world_3d().direct_space_state
		for height: float in [0.25, 1.0, 1.85]:
			var ray := PhysicsRayQueryParameters3D.create(cam.global_position, global_position + Vector3.UP * height * _model_scale_val, 1)
			if space.intersect_ray(ray).is_empty():
				return false
	return true


func _recover_locally(heading: Vector3) -> void:
	_nav_path.clear()
	_nav_timer = 0.0
	_cached_steer_dir = Vector3.ZERO
	var side := heading.cross(Vector3.UP).normalized() * _strafe_sign
	_strafe_sign = -_strafe_sign
	for direction: Vector3 in [side, -side, -heading]:
		var endpoint := global_position + direction * 0.55
		var support := PhysicsRayQueryParameters3D.create(endpoint + Vector3.UP * 0.35, endpoint - Vector3.UP * 0.55, 1)
		if test_move(global_transform, direction * 0.55) or get_world_3d().direct_space_state.intersect_ray(support).is_empty():
			continue
		_sidestep_direction = direction
		_sidestep_time = 0.35
		break


func _tower_fallback(gp: Vector3, tp: Vector3) -> Variant:
	var foot := WorldBuilder.TOWER_FOOT
	var lower := WorldBuilder.TOWER_LOWER_LANDING
	var upper := WorldBuilder.TOWER_UPPER_LANDING
	var entry := WorldBuilder.TOWER_ENTRY
	var player_above := tp.y > 5.0 and absf(tp.x + 13.0) < 3.5 and absf(tp.z + 84.0) < 3.6
	var on_tower := gp.y > 1.5 and gp.x > -20.0 and gp.x < -9.5 and gp.z > -87.4 and gp.z < -70.8
	if player_above:
		if gp.y > 6.85 and gp.z < -81.35:
			return null
		if gp.y < 1.5 and (absf(gp.x - foot.x) > 0.85 or gp.z < foot.z - 0.5 or gp.z > foot.z + 4.0):
			return foot
		if gp.x < -16.15 and gp.z < lower.z - 0.5:
			return lower
		if gp.y < 4.1 and gp.x < upper.x - 0.35:
			return upper
		return entry
	if on_tower and tp.y < 2.0:
		if gp.y > 6.8 and gp.z < entry.z - 0.25:
			return entry
		if gp.x > -16.2 and gp.z < upper.z - 0.5:
			return upper
		if gp.y > 3.4 and gp.x > lower.x + 0.35:
			return lower
		return foot
	return null


func _choose_nav_dir(to_target: Vector3) -> Vector3:
	var tp := target.global_position
	var gp := global_position
	var way := tp
	var p_saw := tp.z < -66.0
	var p_morgue := tp.x < -18.45 and tp.x > -40.7 and tp.z < -40.45 and tp.z > -56.55
	var p_out := tp.z < -27.5 and tp.z >= -66.0 and not p_morgue
	var p_tun := tp.z <= -8.0 and tp.z >= -27.5
	var p_boiler := tp.x > 10.35 and tp.z > -6.6 and tp.z < 9.6
	var p_in := tp.z > -8.0 and not p_boiler
	var z_saw := gp.z < -66.0
	var z_morgue := gp.x < -18.45 and gp.x > -40.7 and gp.z < -40.45 and gp.z > -56.55
	var z_out := gp.z < -27.5 and gp.z >= -66.0 and not z_morgue
	var z_tun := gp.z <= -8.0 and gp.z >= -27.5
	var z_boiler := gp.x > 10.35 and gp.z > -6.6 and gp.z < 9.6
	var z_in := gp.z > -8.0 and not z_boiler

	# Preferred: follow the baked navigation mesh. The hand-authored route graph below is the fallback.
	var nav_wp: Variant = _nav_waypoint(tp)
	if nav_wp == null and z_saw:
		nav_wp = _tower_fallback(gp, tp)
	if nav_wp != null:
		way = nav_wp
	# 0. Prioritize elevated balcony / Watchtower descent FIRST before cross-wing horizontal routing!
	elif z_in and gp.y > 2.2 and (not p_in or tp.y < 1.8):
		way = Vector3(-7.55, 0.0, -1.60) if (gp.z < -2.0 or gp.x > -4.8) else Vector3(-7.55, 0.0, 3.85)
	# 1. Cross-zone bidirectional route graph with 2-point doorway alignment (ZERO jamb snags!)
	elif z_boiler and not p_boiler:
		way = Vector3(11.6, 0.0, 3.25) if absf(gp.z - 3.25) > 1.1 else Vector3(9.4, 0.0, 3.25)
	elif not z_boiler and p_boiler:
		if z_in:
			way = Vector3(8.6, 0.0, 3.25) if absf(gp.z - 3.25) > 0.9 else Vector3(11.4, 0.0, 3.25)
		elif z_tun:
			way = Vector3(0.0, 0.0, -7.2)
		elif z_morgue:
			way = Vector3(-17.0, 0.0, -48.5)
		elif z_saw:
			way = Vector3(8.0, 0.0, -64.0)
		else:
			way = Vector3(0.0, 0.0, -28.0)
	elif z_morgue and not p_morgue:
		way = Vector3(-19.8, 0.0, -48.5) if absf(gp.z + 48.5) > 1.2 else Vector3(-12.6, 0.0, -48.5)
	elif not z_morgue and p_morgue:
		if z_out:
			way = Vector3(-12.8, 0.0, -48.5) if ((gp.x < -13.2 and absf(gp.z + 48.5) > 1.4) or absf(gp.z + 48.5) > 1.2) else Vector3(-19.8, 0.0, -48.5)
		elif z_saw:
			way = Vector3(8.0, 0.0, -64.0)
		elif z_tun:
			way = Vector3(0.0, 0.0, -28.5)
		else:
			way = Vector3(0.0, 0.0, -9.5)
	elif z_in and (p_out or p_saw):
		way = Vector3(0.0, 0.0, -9.5)
	elif z_in and p_tun:
		way = Vector3(0.0, 0.0, -8.5)
	elif (z_out or z_saw) and (p_in or p_tun):
		if z_saw:
			way = Vector3(8.0, 0.0, -64.0)
		else:
			way = Vector3(0.0, 0.0, -28.0)
	elif z_tun and p_in:
		way = Vector3(0.0, 0.0, -7.2)
	elif z_tun and (p_out or p_saw):
		way = Vector3(0.0, 0.0, -28.5)
	elif z_out and p_saw:
		# Route cleanly through Sawmill Breach Gate opening at X = 8.0, Z = -66.0
		way = Vector3(8.0, 0.0, -68.5)
	elif z_saw and p_out:
		way = Vector3(8.0, 0.0, -63.5)
	elif z_saw and p_saw:
		var z_shed := gp.x > 11.8 and gp.x < 23.2 and gp.z > -88.2 and gp.z < -75.8
		var p_shed := tp.x > 11.8 and tp.x < 23.2 and tp.z > -88.2 and tp.z < -75.8
		if (z_shed != p_shed) and (gp.z < -86.5 or tp.z < -86.5):
			# Route around solid Sawmill Shed north wall via its West door (10.0, -82.0)!
			way = Vector3(10.0, 0.0, -82.0)
	elif z_in and gp.y < 1.8 and tp.y > 2.4:
		way = Vector3(-7.55, 0.0, 3.85) if gp.z > 2.8 else Vector3(-7.55, 0.0, -1.60)

	var d_vec := way - gp
	d_vec.y = 0.0
	if d_vec.length_squared() < 0.04:
		d_vec = to_target
	var dir := d_vec.normalized()

	# Local zombie-to-zombie avoidance + gentle flank spread when waiting for an attack token
	var sep := Vector3.ZERO
	for oz in _all_zombies:
		if oz == self or not is_instance_valid(oz) or oz.dead:
			continue
		var diff := gp - oz.global_position
		diff.y = 0.0
		var d2 := diff.length_squared()
		if d2 > 0.001 and d2 < 1.35:
			sep += diff.normalized() * (1.15 - sqrt(d2))
	if not has_attack_token and to_target.length_squared() < 20.0 and to_target.length_squared() > 1.8:
		var side_s := 1.0 if (int(get_instance_id()) % 2 == 0) else -1.0
		sep += Vector3(-dir.z, 0.0, dir.x) * (0.42 * side_s)
	if sep.length_squared() > 0.001:
		dir = (dir + sep * 0.72).normalized()

	# Stagger whisker raycasts to every 4th physics frame
	_nav_ray_tick = (_nav_ray_tick + 1) & 3
	if _nav_ray_tick == 0:
		var space := get_world_3d().direct_space_state
		if space:
			var eye := gp + Vector3(0, 0.42 if is_crawler else 1.05, 0)
			var q_fwd := PhysicsRayQueryParameters3D.create(eye, eye + dir * 1.45, 1)
			if space.intersect_ray(q_fwd):
				var l_dir := dir.rotated(Vector3.UP, 0.78)
				var r_dir := dir.rotated(Vector3.UP, -0.78)
				var l_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + l_dir * 1.75, 1))
				var r_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + r_dir * 1.75, 1))
				if not l_hit and r_hit:
					dir = l_dir
				elif not r_hit and l_hit:
					dir = r_dir
				else:
					dir = l_dir if (int(get_instance_id()) % 2 == 0) else r_dir
		_cached_steer_dir = dir
	elif _cached_steer_dir.length_squared() > 0.1:
		dir = _cached_steer_dir
	return dir


func _add_pbone(sim: PhysicalBoneSimulator3D, b_idx: int, end_idx: int, radius: float, min_len: float, is_hips: bool, is_hinge: bool, cone_swing: float, mass: float) -> PhysicalBone3D:
	if skeleton == null or b_idx < 0:
		return null
	var pb := PhysicalBone3D.new()
	pb.bone_name = skeleton.get_bone_name(b_idx)
	pb.mass = mass
	# Low enough that a limp body slides and rolls over stair nosings and ledges instead of sticking like Velcro,
	# with a touch of bounce so each step knocks it on (damping is raised on flat ground, see _damp_settling_ragdoll)
	pb.friction = 0.42
	pb.bounce = 0.12
	pb.collision_layer = 32
	pb.collision_mask = 1
	pb.can_sleep = true
	# Heavy, limp collapse: ~2x gravity and near-zero air damping so the body hits the floor in
	# ~0.35-0.55 s instead of floating down; damping is raised again on landing (see _damp_settling_ragdoll).
	pb.gravity_scale = RAGDOLL_GRAVITY_SCALE
	pb.linear_damp_mode = PhysicalBone3D.DAMP_MODE_REPLACE
	pb.linear_damp = 0.02
	pb.angular_damp_mode = PhysicalBone3D.DAMP_MODE_REPLACE
	pb.angular_damp = 0.08

	var b_g := skeleton.get_bone_global_pose(b_idx)
	var b_pos := b_g.origin
	var e_pos := skeleton.get_bone_global_pose(end_idx).origin if end_idx >= 0 else (b_pos + Vector3(0, min_len, 0))
	var diff := e_pos - b_pos
	var blen := maxf(diff.length(), min_len)

	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = radius
	cap.height = maxf(blen, radius * 2.15)
	cs.shape = cap

	var mid_skel := (b_pos + e_pos) * 0.5
	var dir_skel := diff.normalized() if diff.length_squared() > 1e-5 else Vector3.UP
	var ref_v := Vector3.FORWARD if absf(dir_skel.y) > 0.92 else Vector3.UP
	var right_v := dir_skel.cross(ref_v).normalized()
	var fwd_v := right_v.cross(dir_skel).normalized()
	var cap_in_skel := Transform3D(Basis(right_v, dir_skel, fwd_v), mid_skel)

	pb.body_offset = b_g.affine_inverse() * cap_in_skel
	pb.joint_offset = pb.body_offset.affine_inverse()
	pb.transform = cap_in_skel
	pb.add_child(cs)

	if is_hips:
		pb.joint_type = PhysicalBone3D.JOINT_TYPE_NONE
	elif is_hinge:
		# Permissive cone constraint avoids arbitrary GLB bone-roll axis locking on knees/elbows under Jolt
		pb.joint_type = PhysicalBone3D.JOINT_TYPE_CONE
		# Slightly wider than before (1.15) so knees/elbows can fold into a heap instead of locking the body upright
		pb.set("joint_constraints/swing_span", 1.35)
		pb.set("joint_constraints/twist_span", 0.20)
		pb.set("joint_constraints/bias", 0.3)
		pb.set("joint_constraints/relaxation", 1.0)
	else:
		pb.joint_type = PhysicalBone3D.JOINT_TYPE_CONE
		pb.set("joint_constraints/swing_span", cone_swing)
		pb.set("joint_constraints/twist_span", 0.45)
		pb.set("joint_constraints/bias", 0.3)
		pb.set("joint_constraints/relaxation", 1.0)

	sim.add_child(pb)
	_pb_entries.append({"pb": pb, "bone": b_idx, "inv_bo": pb.body_offset.affine_inverse()})
	return pb


func _sync_bones_from_jolt() -> void:
	if skeleton == null or _pb_entries.is_empty():
		return
	var sk_inv := skeleton.global_transform.affine_inverse()
	for entry in _pb_entries:
		var pb := entry["pb"] as PhysicalBone3D
		if is_instance_valid(pb):
			var b_idx: int = entry["bone"]
			var inv_bo: Transform3D = entry["inv_bo"]
			var b_xf := sk_inv * pb.global_transform * inv_bo
			b_xf.basis = b_xf.basis.orthonormalized()
			skeleton.set_bone_global_pose(b_idx, b_xf)
	if not dismembered.is_empty():
		for z_key in dismembered.keys():
			var b := _dismember_bone_for_zone(str(z_key))
			if b >= 0:
				var p := skeleton.get_bone_parent(b)
				var base_xf := skeleton.get_bone_global_pose(p) if p >= 0 else skeleton.get_bone_global_pose(b)
				var rest := skeleton.get_bone_rest(b)
				var joint_pos := (base_xf * rest.origin) if p >= 0 else base_xf.origin
				var joint_basis := (base_xf.basis * rest.basis).orthonormalized() if p >= 0 else base_xf.basis.orthonormalized()
				skeleton.set_bone_global_pose(b, Transform3D(joint_basis.scaled(Vector3(0.001, 0.001, 0.001)), joint_pos))


func _can_settle_ragdoll() -> bool:
	if _ragdoll_age < 1.5 or not death_landed or _rag_on_slope or _rag_floor_gap > 0.46 or _ragdoll_settle_timer < 0.10:
		return false
	for entry in _pb_entries:
		var bone := entry.pb as PhysicalBone3D
		if is_instance_valid(bone) and bone.linear_velocity.length_squared() > 0.35 * 0.35:
			return false
	return true


func _trim_ragdoll_budget() -> void:
	var cap := MAX_COMPAT_RAGDOLLS if OS.has_feature("web") or RenderingServer.get_current_rendering_method() == "gl_compatibility" else MAX_ACTIVE_RAGDOLLS
	cap = AutoGraphics.cap(cap, AutoGraphics.corpse_scale, 3)
	var cam := get_viewport().get_camera_3d()
	while _active_ragdolls.size() > cap:
		var best: ZombieAI
		var best_offscreen := false
		for candidate in _active_ragdolls:
			if not candidate._can_settle_ragdoll():
				continue
			var offscreen := cam != null and not cam.is_position_in_frustum(candidate._pb_hips.global_position)
			if best == null or (offscreen and not best_offscreen) or (offscreen == best_offscreen and candidate._ragdoll_age > best._ragdoll_age):
				best = candidate
				best_offscreen = offscreen
		if best == null:
			break
		best._freeze_ragdoll_to_static()


func _freeze_ragdoll_to_static() -> void:
	if not _ragdoll_active:
		return
	_ragdoll_active = false
	_active_ragdolls.erase(self)
	if _death_pool_pending and is_instance_valid(_pb_hips):
		# frozen early (ragdoll budget): the pool still spreads under where the body came to rest
		_death_pool_pending = false
		var rp := _pb_hips.global_position
		var rfl := _sample_walkable_floor(rp, rp.y + 0.35)
		if VFXManager.instance:
			VFXManager.instance.spawn_blood_pool(Vector3(rp.x, float(rfl["y"]) if rfl["hit"] else death_floor_y, rp.z), rfl["normal"] if rfl["hit"] else death_floor_normal)
	if skeleton:
		_sync_bones_from_jolt()
		# Bake final global poses into local poses cleanly so freeing PhysicalBoneSimulator3D keeps exact corpse pose!
		var bc := skeleton.get_bone_count()
		var globals: Array[Transform3D] = []
		globals.resize(bc)
		for b in bc:
			globals[b] = skeleton.get_bone_global_pose(b)
		if _ragdoll_sim and is_instance_valid(_ragdoll_sim):
			_ragdoll_sim.physical_bones_stop_simulation()
			_ragdoll_sim.queue_free()
		_ragdoll_sim = null
		_frozen_rest_rot.clear()
		for b in bc:
			var p := skeleton.get_bone_parent(b)
			var lp := globals[b] if p < 0 else (globals[p].affine_inverse() * globals[b])
			skeleton.set_bone_pose(b, lp)
			_frozen_rest_rot[b] = skeleton.get_bone_pose_rotation(b)
		_apply_dismembered_local_scales()
		if hips_bone >= 0 and hips_bone < bc:
			var hips_l := globals[hips_bone].origin
			# Rebase the logical corpse without translating its already-baked pose a second time.
			var rig_pose := rig_root.global_transform
			global_position = skeleton.to_global(hips_l)
			rig_root.global_transform = rig_pose
			reset_physics_interpolation()
			var rag_box := AABB(hips_l - Vector3(1.6, 0.9, 1.6), Vector3(3.2, 2.0, 3.2))
			for bmi in _body_meshes:
				if is_instance_valid(bmi):
					bmi.custom_aabb = rag_box
	elif _ragdoll_sim and is_instance_valid(_ragdoll_sim):
		_ragdoll_sim.physical_bones_stop_simulation()
		_ragdoll_sim.queue_free()
		_ragdoll_sim = null

	_pb_entries.clear()
	_pb_hips = null
	_pb_spine2 = null
	_pb_head = null
	_pb_l_arm = null
	_pb_r_arm = null
	_pb_l_leg = null
	_pb_r_leg = null
	if sk_mod and is_instance_valid(sk_mod):
		sk_mod.queue_free()
	sk_mod = null
	if anim_player and is_instance_valid(anim_player):
		anim_player.queue_free()
	anim_player = null
	if _status_light and is_instance_valid(_status_light):
		_status_light.visible = false
	if _boss_beacon and is_instance_valid(_boss_beacon):
		_boss_beacon.visible = false
	if _boss_strobe_mat:
		_boss_strobe_mat.emission_energy_multiplier = 0.12
	if _corpse_smolder_timer > 0.15 and not _burn_attachments.is_empty():
		# Frozen charred corpse keeps smouldering (static bones; the flame / smoke shaders still animate) and goes out later
		var smolder_rem := maxf(_corpse_smolder_timer, 2.5)
		_set_burn_fx_visible(true)
		_update_burn_fx_visuals(0.0, 0.24)
		if is_inside_tree():
			var lifetime := get_tree().create_timer(smolder_rem)
			lifetime.timeout.connect(_end_corpse_smolder)
			if _burn_lite() and VFXManager.instance:
				var bc := global_position + Vector3(0.0, 0.25, 0.0)
				VFXManager.instance.report_burning(get_instance_id(), bc, 0.58, lifetime)
	else:
		_set_burn_fx_visible(false)
	burn_timer = 0.0
	_corpse_smolder_timer = 0.0
	shock_timer = 0.0
	_corpse_shock_timer = 0.0
	_free_shock_fx()
	if _exploder_attach and is_instance_valid(_exploder_attach):
		_exploder_attach.queue_free()
		_exploder_attach = null
		_exploder_sac = null
		_exploder_light = null
	_set_shadow_casting(false)
	death_settled = true
	set_physics_process(false)
	set_process(false)
	_trim_corpse_budget()


## Web only: at most 2 ragdolls are built per physics frame (each adds ~11 PhysicalBone3D bodies + joints).
func _should_defer_ragdoll() -> bool:
	if not OS.has_feature("web") or variant == Variant.HELLHOUND:
		return false
	var f := Engine.get_physics_frames()
	if f != _ragdoll_frame:
		_ragdoll_frame = f
		_ragdolls_this_frame = 0
	return _ragdolls_this_frame >= 2


func _enter_ragdoll_deferred(shot_dir: Vector3, total_dmg: float, primary_zone: String, hit_dist: float, weapon_idx: int, cause: String, hurl: Vector3) -> void:
	if not is_inside_tree() or _ragdoll_active:
		return
	if _should_defer_ragdoll():
		get_tree().physics_frame.connect(_enter_ragdoll_deferred.bind(shot_dir, total_dmg, primary_zone, hit_dist, weapon_idx, cause, hurl), CONNECT_ONE_SHOT)
		return
	_death_hurl_kind = cause
	_death_hurl = hurl
	_death_hurl_msec = Time.get_ticks_msec()
	_enter_ragdoll(shot_dir, total_dmg, primary_zone, hit_dist, weapon_idx)


func _enter_ragdoll(shot_dir: Vector3, _total_dmg: float, primary_zone: String, hit_dist: float, weapon_idx: int) -> void:
	if variant == Variant.HELLHOUND:
		_enter_hound_death(shot_dir, _total_dmg)
		return
	if _ragdoll_active or skeleton == null:
		return
	var pf := Engine.get_physics_frames()
	if pf != _ragdoll_frame:
		_ragdoll_frame = pf
		_ragdolls_this_frame = 0
	_ragdolls_this_frame += 1
	_ragdoll_active = true
	_ragdoll_age = 0.0
	_ragdoll_settle_timer = 0.0
	_ragdoll_unstuck_done = false
	collision_layer = 0
	collision_mask = 0
	# What the body was doing when it died goes with it: a Runner cut down mid-sprint pitches on along its line, a body
	# shoved or blown back keeps going, one shot out of the air carries on through its arc
	_death_vel = velocity # (every state folds its knockback into the velocity it moves with)
	_death_vel.y = clampf(_death_vel.y, -3.0, 3.0)
	_death_vel = _death_vel.limit_length(6.4)
	velocity = Vector3.ZERO

	# Free AnimationPlayer and SkeletonModifier3D so Skeleton3D holds live pose cleanly for ragdoll takeover
	if sk_mod and is_instance_valid(sk_mod):
		sk_mod.queue_free()
	sk_mod = null
	if anim_player and is_instance_valid(anim_player):
		anim_player.stop()
		anim_player.queue_free()
	anim_player = null

	_active_ragdolls.append(self)
	_trim_ragdoll_budget()

	_pb_entries.clear()
	var sim := PhysicalBoneSimulator3D.new()
	sim.name = "RagdollSim"
	_ragdoll_sim = sim

	_pb_hips = _add_pbone(sim, hips_bone, spine2_bone, 0.16, 0.28, true, false, 0.35, 16.0)
	_pb_spine2 = _add_pbone(sim, spine2_bone, head_bone, 0.18, 0.34, false, false, 0.55, 18.0)
	_pb_head = null if dismembered.has("HEAD") else _add_pbone(sim, head_bone, -1, 0.13, 0.24, false, false, 0.65, 5.5)
	_pb_l_arm = _add_pbone(sim, l_arm_bone, l_forearm_bone, 0.075, 0.26, false, false, 1.35, 3.5)
	if not dismembered.has("ARM_L"):
		_add_pbone(sim, l_forearm_bone, l_hand_bone, 0.065, 0.24, false, true, 0.25, 2.5)
	_pb_r_arm = _add_pbone(sim, r_arm_bone, r_forearm_bone, 0.075, 0.26, false, false, 1.35, 3.5)
	if not dismembered.has("ARM_R"):
		_add_pbone(sim, r_forearm_bone, r_hand_bone, 0.065, 0.24, false, true, 0.25, 2.5)
	_pb_l_leg = _add_pbone(sim, l_upleg_bone, l_leg_bone, 0.10, 0.40, false, false, 1.05, 8.0)
	if not dismembered.has("LEG_L"):
		_add_pbone(sim, l_leg_bone, l_foot_bone, 0.085, 0.38, false, true, 0.20, 5.5)
	_pb_r_leg = _add_pbone(sim, r_upleg_bone, r_leg_bone, 0.10, 0.40, false, false, 1.05, 8.0)
	if not dismembered.has("LEG_R"):
		_add_pbone(sim, r_leg_bone, r_foot_bone, 0.085, 0.38, false, true, 0.20, 5.5)

	skeleton.add_child(sim)
	sim.active = true
	sim.physical_bones_start_simulation()

	# Stage directional ballistic impulse 1 physics tick after bodies enter Jolt world
	var sd := shot_dir.normalized()
	if sd.length_squared() < 0.01:
		sd = -global_transform.basis.z
	var sd_horiz := Vector3(sd.x, 0.0, sd.z).normalized()
	_pending_impulses.clear()
	_pending_torques.clear()
	var is_close_shotgun := ((weapon_idx == 2 or weapon_idx == 9 or weapon_idx == 11) and hit_dist < 5.8)
	var dist_att := clampf(1.25 - hit_dist * 0.11, 0.45, 1.25)

	# A hint primed by a non-lethal hit must not leak into a later, unrelated kill
	var hurl_kind := _death_hurl_kind if (Time.get_ticks_msec() - _death_hurl_msec) <= 80 else ""
	var hurl := _death_hurl
	_death_hurl_kind = ""
	_death_hurl = Vector3.ZERO
	_ragdoll_settle_damped = false
	_ragdoll_vel_cap = 7.2
	var imp_k := clampf(_impulse_scale, 0.25, 1.35)
	var down := Vector3.DOWN
	_slump_t = 0.0
	_slump_g = 0.0
	_slump_knee = 0.0
	_slump_dir = Vector3.ZERO

	if is_close_shotgun:
		_slump_t = 0.36; _slump_g = 3.0; _slump_knee = 0.75
		# Point-blank buckshot: violent backward torso/pelvis throw
		var blast := 64.0 * dist_att * _chest_armor_mult * imp_k
		_add_pending(_pb_spine2, sd_horiz * blast + Vector3(0.0, 3.2 * dist_att, 0.0))
		_add_pending(_pb_hips, sd_horiz * (blast * 0.55) + Vector3(0.0, 1.4, 0.0))
		_add_pending(_pb_head, sd * (14.0 * dist_att) + Vector3(0.0, 1.2, 0.0))
		_ragdoll_vel_cap = 8.5
	elif primary_zone == "HEAD":
		_slump_t = 0.58; _slump_g = 4.4; _slump_knee = 1.35
		# Headshot = instant loss of muscle tone: knees buckle toward the shooter, pelvis drops straight
		# down, torso slumps and the head snaps back crisply along the shot line -> drops into a heap.
		_add_pending(_pb_head, sd * 15.0 + Vector3(0.0, 2.2, 0.0))
		if _pb_head == null:
			_add_pending(_pb_spine2, sd_horiz * 15.0 + Vector3(0.0, 2.2, 0.0)) # head blown off: the neck stump whips back
		_add_pending(_pb_spine2, sd_horiz * 9.0 + down * 14.0)
		_add_pending(_pb_hips, down * 30.0 - sd_horiz * 3.0)
		_add_pending(_pb_l_leg, -sd_horiz * 7.0 + down * 6.0)
		_add_pending(_pb_r_leg, -sd_horiz * 7.0 + down * 6.0)
	elif primary_zone == "ARM_L" and _pb_l_arm:
		_slump_t = 0.48; _slump_g = 3.6; _slump_knee = 0.9
		_add_pending(_pb_l_arm, sd * 24.0)
		_add_pending(_pb_spine2, sd_horiz * 32.0 * imp_k + down * 4.0)
		_add_pending(_pb_hips, down * 10.0)
	elif primary_zone == "ARM_R" and _pb_r_arm:
		_slump_t = 0.48; _slump_g = 3.6; _slump_knee = 0.9
		_add_pending(_pb_r_arm, sd * 24.0)
		_add_pending(_pb_spine2, sd_horiz * 32.0 * imp_k + down * 4.0)
		_add_pending(_pb_hips, down * 10.0)
	elif (primary_zone == "LEG_L" and _pb_l_leg) or (primary_zone == "LEG_R" and _pb_r_leg):
		_slump_t = 0.45; _slump_g = 4.0; _slump_knee = 1.05
		# Swept out from under it: the legs go with the round and the trunk pitches the other way, face first (a body
		# coming on at the shooter goes down on its face; one shot through the legs from behind sits back on them)
		_add_pending(_pb_l_leg if primary_zone == "LEG_L" else _pb_r_leg, sd * 26.0)
		_add_pending(_pb_hips, sd_horiz * 24.0 - Vector3(0.0, 14.0, 0.0))
		_add_pending(_pb_spine2, -sd_horiz * 13.0 + down * 3.0)
		_add_pending(_pb_head, -sd_horiz * 2.5)
	else:
		_slump_t = 0.48; _slump_g = 3.6; _slump_knee = 0.9
		_add_pending(_pb_spine2, sd_horiz * (48.0 * imp_k) + Vector3(0.0, 2.0, 0.0))
		_add_pending(_pb_hips, sd_horiz * (24.0 * imp_k) + down * 8.0)

	# Cause-specific hurls stack on top of the locational reaction
	var hurl_h := Vector3(hurl.x, 0.0, hurl.z)
	var hurl_dir := hurl_h.normalized() if hurl_h.length_squared() > 0.0001 else sd_horiz
	if hurl_kind == "dropkick" or hurl_kind == "heavy_melee":
		var ahead := _sample_walkable_floor(global_position + hurl_dir * 0.7, global_position.y + 0.2)
		if ahead.hit and (ahead.normal as Vector3).y < 0.94 and (ahead.normal as Vector3).dot(hurl_dir) > 0.22:
			hurl_kind = "stair_tumble"
	match hurl_kind:
		"blast":
			# Grenade / RPG / exploder: whole body thrown away from the blast and off its feet
			_slump_t = 0.0 # let the blast carry the body through the air
			# (armour stops fragments, not the blast wave: a heavy's bulk only halves its say in how far the body goes. The
			# chest takes the brunt and the legs trail, so it goes over backward chest first, lifted just off its feet.)
			var f := clampf(hurl.length(), 0.25, 1.0) * lerpf(1.0, imp_k, 0.5)
			_add_pending(_pb_spine2, hurl_dir * (112.0 * f) + Vector3(0.0, 30.0 * f, 0.0))
			_add_pending(_pb_hips, hurl_dir * (80.0 * f) + Vector3(0.0, 26.0 * f, 0.0))
			_add_pending(_pb_head, hurl_dir * (10.0 * f) + Vector3(0.0, 3.0 * f, 0.0))
			_add_pending(_pb_l_leg, hurl_dir * (14.0 * f) + Vector3(0.0, 6.0 * f, 0.0))
			_add_pending(_pb_r_leg, hurl_dir * (14.0 * f) + Vector3(0.0, 6.0 * f, 0.0))
			_ragdoll_vel_cap = 8.5
		"dropkick":
			# Two-footed kick to the chest: torso folds backward hard, feet swept forward
			_add_pending(_pb_spine2, hurl_dir * (74.0 * imp_k) + Vector3(0.0, 4.0, 0.0))
			_add_pending(_pb_hips, hurl_dir * (40.0 * imp_k))
			_add_pending(_pb_head, hurl_dir * (8.0 * imp_k))
			_add_pending(_pb_l_leg, -hurl_dir * (5.0 * imp_k))
			_add_pending(_pb_r_leg, -hurl_dir * (5.0 * imp_k))
			_ragdoll_vel_cap = 8.5
		"heavy_melee":
			# Bat / axe / crowbar: follow the swing line (sideways on horizontal arcs) with the club's weight
			var kb_len := clampf(hurl.length(), 4.0, 12.0)
			var swing := sd_horiz.lerp(hurl_dir, 0.5).normalized() if sd_horiz.length_squared() > 0.01 else hurl_dir
			_add_pending(_pb_spine2, swing * ((26.0 + 4.2 * kb_len) * imp_k) + Vector3(0.0, 1.5, 0.0))
			_add_pending(_pb_hips, swing * ((12.0 + 2.0 * kb_len) * imp_k))
			_add_pending(_pb_head, sd * (6.0 * imp_k))
			_ragdoll_vel_cap = 8.0
			# A flat arc running across the body spins it round as it drops (a corkscrew fall toward the side it was swept
			# to); an overhead blow or a thrust straight down the line only folds it. The spin is the blow's own: the club
			# strikes the front of the body (the side facing whoever swung it) moving across it. (The swing direction the
			# player sends is forward + across its own view, so "across" is measured off the line from the swinger.)
			var into := sd_horiz
			if target != null and is_instance_valid(target):
				var from_t := global_position - target.global_position
				from_t.y = 0.0
				if from_t.length_squared() > 0.04 and from_t.length_squared() < 16.0:
					into = from_t.normalized()
			var lateral := hurl_dir - into * hurl_dir.dot(into)
			var across := lateral.length()
			if across > 0.3:
				# (the whole body turns as one, ~4.4 rad/s for a full bat arc: a twist put into the trunk alone was soaked up
				# by the planted legs and the corpse fell straight)
				var spin := (-into).cross(lateral / across) * minf(across * clampf(kb_len / 8.0, 0.6, 1.4) * imp_k * 8.0, 5.0)
				_add_spin(spin)
				_slump_t = minf(_slump_t, 0.15) # it is turned off its feet, not folded where it stands
		"stair_tumble":
			_pending_impulses.clear()
			# Driven off its feet and over the edge of the flight: the tumble drive only takes the body once the pelvis is
			# over the slope. From the head of the stairs the old shove (~0.5 m/s, and no slump) left a corpse standing
			# stiff on its thighs for a second before it toppled whichever way it leant, mostly onto the landing. Now
			# the knees fold back toward the blow (the hips go the other way, over the edge) while the trunk is driven on.
			_slump_t = 0.42; _slump_g = 4.2; _slump_knee = 1.2
			_slump_dir = -hurl_dir
			var tf := clampf(hurl.length() / 8.0, 0.6, 1.4) * imp_k
			_add_pending(_pb_spine2, hurl_dir * (40.0 * tf) + Vector3.DOWN * 6.0)
			_add_pending(_pb_hips, hurl_dir * (26.0 * tf) + Vector3.DOWN * 8.0)
			_add_pending(_pb_head, hurl_dir * (4.0 * tf))
			_add_pending(_pb_l_leg, -hurl_dir * (3.0 * tf))
			_add_pending(_pb_r_leg, -hurl_dir * (3.0 * tf))
			# and the whole body goes with the blow (~1.2 m/s more at the centre of mass): the shove above pivots the trunk
			# over the legs but moved the body as a whole under 0.8 m/s, so where it came down depended on how it stood,
			# often across the lip, turning over on the landing instead of going down the flight
			for entry in _pb_entries:
				var pb_s := entry["pb"] as PhysicalBone3D
				if is_instance_valid(pb_s):
					_add_pending(pb_s, hurl_dir * (pb_s.mass * 1.3 * tf))
			_ragdoll_vel_cap = 8.5
			_rag_tumble_kick = hurl_dir
	# The momentum it died with, shared across every part by mass so the body moves on as one piece and the killing
	# blow above bends it from there. The feet were on the floor: they drag, and the body pitches over them.
	var carry := _death_vel
	if carry.length_squared() > 0.16 and hurl_kind != "stair_tumble":
		for entry in _pb_entries:
			var pb_m := entry["pb"] as PhysicalBone3D
			var share := 1.0
			if pb_m == _pb_l_leg or pb_m == _pb_r_leg:
				share = 0.62
			elif pb_m == _pb_head or pb_m == _pb_spine2:
				share = 1.12
			_add_pending(pb_m, carry * (pb_m.mass * share))
		if carry.length() > 3.0:
			_ragdoll_vel_cap = maxf(_ragdoll_vel_cap, 8.5)
			_slump_t = minf(_slump_t, 0.20) # it is thrown down by its own speed, not folded on the spot
	# Killing blows land crisply: the struck part is driven along the round on top of the reaction above, harder for a
	# heavier weapon (buckshot and blasts already throw the whole body)
	var punch := clampf((_total_dmg - 30.0) / 130.0, 0.0, 1.0)
	if hurl_kind == "" and not is_close_shotgun and punch > 0.0:
		var struck := _pb_for_zone(primary_zone)
		if is_instance_valid(struck):
			_add_pending(struck, sd * (struck.mass * 2.6 * punch * imp_k))
		if primary_zone == "HEAD" or primary_zone == "CHEST":
			_add_pending(_pb_spine2, sd_horiz * (16.0 * punch * imp_k))
			_add_pending(_pb_hips, sd_horiz * (7.0 * punch * imp_k))
	# Against a wall the body does not bounce off it: it is pinned there and slides down (see _tick_ragdoll_slump)
	_wall_pin_t = 0.0
	var back_dir := sd_horiz if carry.length_squared() < 1.0 else (sd_horiz + Vector3(carry.x, 0.0, carry.z).normalized() * 0.6).normalized()
	if back_dir.length_squared() > 0.5 and hurl_kind != "stair_tumble" and is_inside_tree():
		var w_space := get_world_3d().direct_space_state
		if w_space:
			var chest := _bone_w(spine2_bone)
			var wq := PhysicsRayQueryParameters3D.create(chest, chest + back_dir * 1.15, 1)
			var wh := w_space.intersect_ray(wq)
			if not wh.is_empty() and absf((wh["normal"] as Vector3).y) < 0.35:
				_wall_pin_t = 0.75
				_wall_pin_n = Vector3((wh["normal"] as Vector3).x, 0.0, (wh["normal"] as Vector3).z).normalized()
	_pending_impulse_frames = 1


func _add_pending(pb: PhysicalBone3D, imp: Vector3) -> void:
	if pb == null:
		return
	_pending_impulses[pb] = (_pending_impulses[pb] as Vector3) + imp if _pending_impulses.has(pb) else imp


func _add_torque(pb: PhysicalBone3D, ang_imp: Vector3) -> void:
	if pb == null or not ang_imp.is_finite():
		return
	_pending_torques[pb] = (_pending_torques[pb] as Vector3) + ang_imp if _pending_torques.has(pb) else ang_imp


## Turns the whole ragdoll as one rigid body at `omega` (rad/s) about the axis through its centre of mass: every part
## gets the push that carries it round the axis plus its own share of the turn (a capsule ~0.15 m round), so no joint is
## wrenched against the rest.
func _add_spin(omega: Vector3) -> void:
	if not omega.is_finite() or omega.length_squared() < 1e-4:
		return
	var c := Vector3.ZERO
	var m_sum := 0.0
	for e in _pb_entries:
		var pb := e["pb"] as PhysicalBone3D
		if is_instance_valid(pb):
			c += pb.global_position * pb.mass
			m_sum += pb.mass
	if m_sum <= 0.0:
		return
	c /= m_sum
	var ax := omega.normalized()
	for e in _pb_entries:
		var pb := e["pb"] as PhysicalBone3D
		if not is_instance_valid(pb):
			continue
		var r := pb.global_position - c
		r -= ax * r.dot(ax)
		_add_pending(pb, omega.cross(r) * pb.mass)
		_add_torque(pb, omega * (pb.mass * 0.012))


## Called by explosives just before their lethal apply_shot(): `dir` points away from the blast,
## `strength` 0..1 is the falloff. Only consumed if this hit kills (ragdoll entry).
func prime_blast_death(dir: Vector3, strength: float) -> void:
	if dead:
		return
	_death_hurl_kind = "blast"
	var d := dir.normalized() if dir.length_squared() > 0.0001 else -global_transform.basis.z
	_death_hurl = d * clampf(strength, 0.25, 1.0)
	_death_hurl_msec = Time.get_ticks_msec()


func _tick_ragdoll_slump(delta: float) -> void:
	# Loss of muscle tone: the legs stop holding the body up. Pull pelvis + chest down beyond gravity and push the
	# thighs forward so the knees fold instead of propping the corpse upright like a stiff mannequin.
	_slump_t -= delta
	if death_landed:
		_slump_t = 0.0 # pelvis is down: never keep pressing the heap into the floor
		return
	var g := 9.8 * _slump_g * delta
	var fwd := global_transform.basis.z
	fwd = Vector3(fwd.x, 0.0, fwd.z)
	fwd = fwd.normalized() if fwd.length_squared() > 0.01 else Vector3.FORWARD
	if _wall_pin_t > 0.0:
		# Dead against a wall: the knees fold out AWAY from it, so the hips drop straight down the face of it
		fwd = _wall_pin_n
	elif _slump_dir.length_squared() > 0.5:
		fwd = _slump_dir
	for pb in [_pb_hips, _pb_spine2]:
		if is_instance_valid(pb):
			(pb as PhysicalBone3D).apply_central_impulse(Vector3.DOWN * (g * (pb as PhysicalBone3D).mass))
	# The knees are folded by the body's own muscles letting go, an internal force: the pelvis goes back as far as the
	# thighs come forward, so the heap drops where it stood instead of being driven across the floor the way it faced
	# (pushing the thighs alone added up to more than any round: a headshot body skated 2 m on toward the shooter). Against
	# a wall the pin wants the hips pressed to it, so there the thighs alone are pushed off it.
	var knee_h := Vector3.ZERO
	for pb in [_pb_l_leg, _pb_r_leg]:
		if is_instance_valid(pb):
			var m := (pb as PhysicalBone3D).mass
			(pb as PhysicalBone3D).apply_central_impulse((fwd * _slump_knee + Vector3.DOWN * 0.3) * (g * m))
			knee_h += fwd * (_slump_knee * g * m)
	if _wall_pin_t <= 0.0 and is_instance_valid(_pb_hips):
		_pb_hips.apply_central_impulse(-knee_h)


## A body killed against a wall: for three quarters of a second its back is held to the wall while the legs go, so it
## slides down into a slump instead of rebounding into the room. Pure assist forces; the solver does the rest.
func _tick_wall_pin(delta: float) -> void:
	_wall_pin_t -= delta
	if not is_instance_valid(_pb_spine2) or not is_instance_valid(_pb_hips):
		_wall_pin_t = 0.0
		return
	var k := clampf(_wall_pin_t / 0.75, 0.0, 1.0)
	for pb in [_pb_spine2, _pb_hips]:
		var b := pb as PhysicalBone3D
		# take the rebound off the wall out of the trunk and lean it gently in
		var away := b.linear_velocity.dot(_wall_pin_n)
		if away > 0.0:
			b.linear_velocity -= _wall_pin_n * (away * minf(1.0, delta * 14.0))
		b.apply_central_impulse(-_wall_pin_n * (b.mass * 5.5 * k * delta))
	if is_instance_valid(_pb_head):
		_pb_head.apply_central_impulse(-_wall_pin_n * (_pb_head.mass * 3.0 * k * delta))
	for pb in [_pb_l_leg, _pb_r_leg]:
		if is_instance_valid(pb):
			(pb as PhysicalBone3D).apply_central_impulse(_wall_pin_n * ((pb as PhysicalBone3D).mass * 7.0 * k * delta))


## Staircase / slope tumbling for a killed ragdoll. Probes the floor under the pelvis (mask 1), applies a down-slope
## gravitational tumble torque about UP x slope_down so the torso flips head-over-heels down the flight, and plays a
## heavy body thud (alternating takes, 3D at the bone) with a blood smear for every hard step / wall impact.
## Returns true while the body must stay undamped and unfrozen (on a slope, or still moving fast).
func _tick_ragdoll_tumble(delta: float) -> bool:
	if not is_instance_valid(_pb_hips):
		return false
	_rag_thud_cd = maxf(0.0, _rag_thud_cd - delta)
	var hp := _pb_hips.global_position
	_rag_probe_tick = (_rag_probe_tick + 1) % 3
	if _rag_probe_tick == 0:
		var space := get_world_3d().direct_space_state
		_rag_on_slope = false
		_rag_floor_gap = INF
		_rag_drive_gap = INF
		if space:
			# the pelvis, then the chest: a body draped over the head of a flight (pelvis still on the landing, chest out
			# over the stairs) is on its way down. Probing the pelvis alone left it lolling at the lip for most of a
			# second, turning over in place, before the drive took it (and some runs it never got down the flight).
			for pb in [_pb_hips, _pb_spine2]:
				if _rag_on_slope or not is_instance_valid(pb):
					continue
				var pp := (pb as PhysicalBone3D).global_position
				var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(pp + Vector3(0.0, 0.2, 0.0), pp - Vector3(0.0, 1.85, 0.0), 1))
				if h.is_empty():
					continue
				var n := (h["normal"] as Vector3).normalized()
				var gap := pp.y - (h.position as Vector3).y
				if pb == _pb_hips:
					_rag_floor_gap = gap
					_rag_slope_n = n
				if n.y < 0.94 and n.y > 0.35:
					_rag_on_slope = true
					_rag_slope_n = n
					_rag_drive_gap = gap
	var lin := _pb_hips.linear_velocity
	var moving := lin.length() > 0.35 or _pb_hips.angular_velocity.length() > 1.6
	if _rag_on_slope and _ragdoll_age < 5.5 and _pending_impulse_frames == 0:
		var down := Vector3.DOWN.slide(_rag_slope_n).normalized()
		var axis := Vector3.UP.cross(down).normalized()
		# Drive the whole articulated body about its centre of mass. Spinning only the
		# torso fights the joints and lifts the pelvis away from the staircase.
		var center := Vector3.ZERO
		var total_mass := 0.0
		for entry in _pb_entries:
			var b := entry.pb as PhysicalBone3D
			center += b.global_position * b.mass
			total_mass += b.mass
		center /= maxf(total_mass, 0.01)
		var kicked := _rag_tumble_kick.length_squared() > 0.01
		var spin := axis * (18.8 if kicked else 9.0)
		var descending := down * (1.55 if kicked else 2.4)
		descending -= _rag_slope_n * clampf((_rag_drive_gap - 0.26) * 11.0, 0.55, 5.0)
		var follow := 1.0 - exp(-delta * (37.0 if kicked else 12.0))
		for entry in _pb_entries:
			var b := entry.pb as PhysicalBone3D
			var orbit := spin.cross(b.global_position - center)
			b.linear_velocity = b.linear_velocity.lerp(descending + orbit, follow)
			b.angular_velocity = b.angular_velocity.lerp(spin, follow)
		if _rag_floor_gap < 0.55 and _rag_thud_cd <= 0.0 and hp.y < _last_step_thud_y - 0.22:
			_ragdoll_stair_thud(hp - _rag_slope_n * 0.12, maxf(2.5, lin.length()))
	# Hard impacts: sudden velocity change on the pelvis / chest / head (one thud per 0.24 s)
	if _ragdoll_age > 0.30 and _pending_impulse_frames == 0:
		for pb in [_pb_hips, _pb_spine2, _pb_head]:
			if not is_instance_valid(pb):
				continue
			var b := pb as PhysicalBone3D
			var v := b.linear_velocity
			if _rag_prev_v.has(b):
				var pv: Vector3 = _rag_prev_v[b]
				var dv := (v - pv).length()
				if dv > 2.2 and pv.length() > 1.5 and _rag_thud_cd <= 0.0 and (_rag_on_slope or not death_landed or pv.length() > 2.4):
					_ragdoll_stair_thud(b.global_position, dv)
			_rag_prev_v[b] = v
	else:
		for pb in [_pb_hips, _pb_spine2, _pb_head]:
			if is_instance_valid(pb):
				_rag_prev_v[pb] = (pb as PhysicalBone3D).linear_velocity
	# Roll telemetry: total rotation of the torso while the body tumbles
	if is_instance_valid(_pb_spine2):
		var bb := _pb_spine2.global_transform.basis.orthonormalized()
		if _ragdoll_age > 0.02:
			ragdoll_roll_accum += (_rag_prev_basis.inverse() * bb).get_rotation_quaternion().get_angle()
		_rag_prev_basis = bb
	return _rag_on_slope or moving


static var _sfx_stair_thuds: Array[AudioStream] = []


func _ragdoll_stair_thud(at: Vector3, dv: float) -> void:
	_rag_thud_cd = 0.14
	_last_step_thud_y = _pb_hips.global_position.y
	stair_thud_count += 1
	if _sfx_stair_thuds.is_empty():
		for pth in ["res://assets/audio/ragdoll_stair_thud_a.wav", "res://assets/audio/ragdoll_stair_thud_b.wav"]:
			if ResourceLoader.exists(pth):
				_sfx_stair_thuds.append(load(pth))
	_rag_thud_flip = not _rag_thud_flip
	if impact_audio and not _sfx_stair_thuds.is_empty():
		# The corpse root never moves during ragdoll: carry the emitter to the impacting bone
		impact_audio.global_position = at
		impact_audio.stream = _sfx_stair_thuds[(1 if _rag_thud_flip else 0) % _sfx_stair_thuds.size()]
		impact_audio.pitch_scale = randf_range(0.90, 1.08)
		impact_audio.volume_db = lerpf(-4.0, 3.0, clampf((dv - 2.2) / 5.0, 0.0, 1.0))
		impact_audio.play()
	if VFXManager.instance and is_inside_tree():
		var space := get_world_3d().direct_space_state
		if space:
			var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0.0, 0.3, 0.0), at - Vector3(0.0, 1.0, 0.0), 1))
			if not h.is_empty():
				var s := randf_range(0.35, 0.6)
				var hp := h["position"] as Vector3
				_tread_bound_splat(hp, hp.y, h["normal"] as Vector3, _pb_hips.linear_velocity if is_instance_valid(_pb_hips) else Vector3.ZERO, Vector3(s, 0.4, s * 1.4))


func _undamp_ragdoll() -> void:
	_ragdoll_settle_damped = false
	for entry in _pb_entries:
		var pb := entry["pb"] as PhysicalBone3D
		if is_instance_valid(pb):
			pb.linear_damp = 0.02
			pb.angular_damp = 0.06


## Reeling / planted / recovering: the carried velocity bleeds off and this tick's shove goes on top, both per 60 Hz tick
## as the feel was tuned. (Added whole every tick, the shove compounded with the tick count: in the hit slow-motion,
## whose ticks are short, a staggered body slid several metres instead of one.)
func _bleed_vel(rate: float, delta: float) -> void:
	var keep := maxf(0.0, 1.0 - delta * rate)
	var kb_k := delta * 60.0
	velocity.x = velocity.x * keep + _knockback_vel.x * kb_k
	velocity.z = velocity.z * keep + _knockback_vel.z * kb_k


func _damp_settling_ragdoll() -> void:
	# Once the pelvis is on the floor, bleed off energy so the heap settles without jitter or Jolt drift
	_ragdoll_settle_damped = true
	for entry in _pb_entries:
		var pb := entry["pb"] as PhysicalBone3D
		if is_instance_valid(pb):
			pb.linear_damp = 0.8
			pb.angular_damp = 1.8


func _physics_process(delta: float) -> void:
	if deterministic_pose:
		return
	if eyeshine_enabled or _eye_e > 0.0:
		_update_eyeshine(delta)
	if state == State.DORMANT:
		# only reached while settling into the pose or playing a wake tell (a sleeping body has physics off)
		if _settle_t >= 0.0:
			_tick_settle(delta)
		else:
			_tick_dormant_tell(delta)
		return
	if _crawl_w < 1.0 and _low_mode != 2:
		_crawl_w = minf(1.0, _crawl_w + delta * 2.5)
	if _low_grace_t > 0.0 and _low_mode != 2 and not dead:
		_low_grace_t -= delta
		_clamp_head_height(global_position.y + _low_head_cap)

	_shadow_tick = (_shadow_tick + 1) & 3
	if _shadow_tick == (int(get_instance_id()) & 3) and target and is_instance_valid(target):
		var vp := get_viewport()
		var cam := vp.get_camera_3d() if vp else null
		if cam:
			var to_z := global_position - cam.global_position
			var dist_sq := to_z.length_squared()
			var fwd := -cam.global_transform.basis.z
			var shad_r := (15.0 if OS.has_feature("web") else 20.0) * AutoGraphics.shadow_scale
			var shad_r2 := shad_r * shad_r
			var in_cone := (dist_sq < shad_r2) and (dist_sq < 4.0 or to_z.normalized().dot(fwd) > 0.22)
			_set_shadow_casting(in_cone)
			# Distance LOD (18 m+ / 30 m+): throttled animation, nav refresh, LOS and secondary springs. Movement stays per-frame.
			var far_lod := 0
			var lod_near := 18.0 * AutoGraphics.lod_scale
			var lod_far := 30.0 * AutoGraphics.lod_scale
			if dist_sq > lod_near * lod_near:
				far_lod = 2 if (OS.has_feature("web") or dist_sq > lod_far * lod_far) else 1
			if is_boss and far_lod > 1:
				far_lod = 1
			_lod_level = far_lod
			# Skip skeletal animation for bodies well outside the view cone (a big CPU saving on the web build)
			if not dead and anim_player and is_instance_valid(anim_player):
				var want_anim := dist_sq < 36.0 or to_z.normalized().dot(fwd) > -0.15
				if anim_player.active != want_anim:
					anim_player.active = want_anim

	_pellet_impulse_accum = maxf(0.0, _pellet_impulse_accum - delta * 6.0)
	if _hit_hitch > 0.0:
		_hit_hitch = maxf(0.0, _hit_hitch - delta * 2.6)
	if _fire_heat > 0.0:
		_fire_heat = maxf(0.0, _fire_heat - delta * 1.5)
	if _skid_t > 0.0:
		_skid_t = maxf(0.0, _skid_t - delta) if state == State.RECOVER else 0.0
	if _crawl_scramble_t > 0.0:
		_crawl_scramble_t = maxf(0.0, _crawl_scramble_t - delta)
	if _lunge_t > 0.0:
		_lunge_t = maxf(0.0, _lunge_t - delta) if state == State.CHASE else 0.0
	if _reel_gut > 0.0 and state != State.STAGGER:
		_reel_gut = 0.0 # whatever took over from the double-over (a knockdown, a special, death) owns the pose now
	_tick_anim_lod(delta)
	if _smash_cd > 0.0:
		_smash_cd -= delta
	if _cripple_timer > 0.0:
		_cripple_timer -= delta
		if _cripple_timer <= 0.0 and not is_crawler and not dismembered.has("LEG_L") and not dismembered.has("LEG_R") and _kneecapped.is_empty() \
				and left_leg_dmg < max_health * 0.40 and right_leg_dmg < max_health * 0.40:
			crippled_side = 0 # the stray leg shot only lamed it for a few seconds
	if variant == Variant.SHIELD_TROOPER:
		_tick_shield(delta)
	if pain_sfx_cd > 0.0:
		pain_sfx_cd -= delta
	if poise_immunity > 0.0:
		poise_immunity -= delta
	if poise > 0.0:
		poise = maxf(0.0, poise - delta * 38.0)
	if disabled_arm_timer > 0.0:
		disabled_arm_timer -= delta
		if disabled_arm_timer <= 0.0:
			disabled_arm_side = 0
	if _wall_slam_cd > 0.0:
		_wall_slam_cd -= delta
	if parry_vulnerable > 0.0:
		parry_vulnerable = maxf(0.0, parry_vulnerable - delta)
		if state != State.STAGGER:
			parry_vulnerable = 0.0
	_tick_status_effects(delta)
	if is_boss:
		_tick_boss_beacon(delta)
	if is_boss or high_value_target or _slag_live:
		_tick_boss_systems(delta)
	_tick_heavy_variant(delta)

	if dead:
		dead_age += delta
		if variant == Variant.HELLHOUND:
			_tick_hound_corpse(delta)
		if _ragdoll_active:
			_ragdoll_age += delta
			if _pending_impulse_frames > 0:
				_pending_impulse_frames -= 1
				if _pending_impulse_frames == 0:
					for pb_key in _pending_impulses.keys():
						var pb := pb_key as PhysicalBone3D
						if is_instance_valid(pb):
							pb.apply_central_impulse(_pending_impulses[pb_key])
					_pending_impulses.clear()
					for pb_key in _pending_torques.keys():
						var pb_t := pb_key as PhysicalBone3D
						if is_instance_valid(pb_t):
							# (PhysicalBone3D has no torque impulse: an equal and opposite pair of impulses either side of
							# the centre is a pure couple, 2 r x f = L, with no net push)
							var ang: Vector3 = _pending_torques[pb_key]
							var ax := ang.normalized()
							var r := ax.cross(Vector3.UP if absf(ax.y) < 0.9 else Vector3.RIGHT).normalized() * 0.15
							var f := (ang * 0.5).cross(r) / r.length_squared()
							pb_t.apply_impulse(f, r)
							pb_t.apply_impulse(-f, -r)
					_pending_torques.clear()
			if _slump_t > 0.0:
				_tick_ragdoll_slump(delta)
			if _wall_pin_t > 0.0:
				_tick_wall_pin(delta)
			var tumbling := _tick_ragdoll_tumble(delta)
			if _ragdoll_age < 0.28:
				# Anti-tunnel / anti-constraint-explosion clamp (7.2 m/s, 8.0-8.5 for hurls: < one capsule per tick)
				var cap_sq := _ragdoll_vel_cap * _ragdoll_vel_cap
				for entry in _pb_entries:
					var pb_c := entry["pb"] as PhysicalBone3D
					if is_instance_valid(pb_c) and pb_c.linear_velocity.length_squared() > cap_sq:
						pb_c.linear_velocity = pb_c.linear_velocity.limit_length(_ragdoll_vel_cap)
			if tumbling:
				# Still rolling, or lying on a staircase / slope: keep the body limp and free so it carries on down
				if _ragdoll_settle_damped:
					_undamp_ragdoll()
			elif death_landed and not _ragdoll_settle_damped and _ragdoll_age > 0.45:
				_damp_settling_ragdoll()

			_sync_bones_from_jolt()
			if is_instance_valid(_pb_hips) and skeleton:
				var hips_loc := skeleton.to_local(_pb_hips.global_position)
				var rag_box := AABB(hips_loc - Vector3(1.6, 1.1, 1.6), Vector3(3.2, 2.4, 3.2))
				for bmi in _body_meshes:
					if is_instance_valid(bmi):
						bmi.custom_aabb = rag_box

			if not death_landed and _ragdoll_age > 0.14 and is_instance_valid(_pb_hips):
				var hp := _pb_hips.global_position
				var fl := _sample_walkable_floor(hp, hp.y + 0.35)
				if fl["hit"] and (hp.y - float(fl["y"])) <= 0.36:
					death_landed = true
					death_floor_y = float(fl["y"])
					death_floor_normal = fl["normal"]
					if impact_audio and _body_fall_stream:
						impact_audio.stream = _body_fall_stream
						impact_audio.pitch_scale = randf_range(0.88, 1.08)
						impact_audio.play()
					# First contact only smears the floor: the resting pool waits until the body has stopped
					# (a pool spreading on the first stair tread while the corpse tumbles on to the landing read wrong)
					_death_pool_pending = true
					_death_smear_t = 0.0
					_death_smear(hp, death_floor_y, death_floor_normal)
				elif not _ragdoll_unstuck_done and _ragdoll_age > 1.8:
					_ragdoll_unstuck_done = true
					_pb_hips.apply_central_impulse(Vector3(0.0, -14.0, 3.5))

			var max_vel := 0.0
			for check_pb in [_pb_hips, _pb_spine2, _pb_head, _pb_l_leg, _pb_r_leg]:
				if is_instance_valid(check_pb):
					max_vel = maxf(max_vel, (check_pb as PhysicalBone3D).linear_velocity.length())
			if max_vel < 0.35 and death_landed and not tumbling and _rag_floor_gap <= 0.46:
				_ragdoll_settle_timer += delta
			else:
				_ragdoll_settle_timer = 0.0
			if _death_pool_pending and is_instance_valid(_pb_hips):
				if tumbling or max_vel > 0.9:
					# small tread smears where the tumbling body slaps down on the way
					_death_smear_t -= delta
					if _death_smear_t <= 0.0:
						var sp := _pb_hips.global_position
						var sfl := _sample_walkable_floor(sp, sp.y + 0.35)
						if sfl["hit"] and (sp.y - float(sfl["y"])) <= 0.40:
							_death_smear_t = 0.30
							_death_smear(sp, float(sfl["y"]), sfl["normal"])
				if (_ragdoll_settle_timer >= 0.30 and death_landed) or _ragdoll_age > 7.0:
					# the body has come to rest: the pool spreads beneath it
					_death_pool_pending = false
					var rp := _pb_hips.global_position
					var rfl := _sample_walkable_floor(rp, rp.y + 0.35)
					var ry := float(rfl["y"]) if rfl["hit"] else death_floor_y
					var rn: Vector3 = rfl["normal"] if rfl["hit"] else death_floor_normal
					if VFXManager.instance:
						VFXManager.instance.spawn_blood_pool(Vector3(rp.x, ry, rp.z), rn)

			if _ragdoll_settle_timer >= 0.38 and _can_settle_ragdoll():
				_freeze_ragdoll_to_static()
			elif (_ragdoll_age >= 9.0 and max_vel < 1.2) or _ragdoll_age >= 14.0:
				# Safety net: a body jittering on clutter or resting out of reach of the floor probe still settles.
				_freeze_ragdoll_to_static()
			elif _ragdoll_settle_timer >= 0.10 and _active_ragdolls.size() > MAX_COMPAT_RAGDOLLS:
				_trim_ragdoll_budget()
		return

	if variant == Variant.HELLHOUND:
		_tick_hound_anim(delta)
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	elif state != State.LEAP:
		velocity.y = 0.0

	if attack_cd > 0.0:
		attack_cd -= delta
	if _special_cd > 0.0:
		_special_cd -= delta
	if _slam_cd > 0.0:
		_slam_cd -= delta
	if _enrage_timer > 0.0:
		_enrage_timer -= delta
	if variant == Variant.RUNNER:
		_tick_runner_voice(delta)

	if _rise_t >= 0.0:
		if _low_mode == 2 or state != State.KNOCKDOWN:
			if _low_mode == 2:
				_tick_low_crawl(delta)
			else:
				if _low_mode == 1:
					var taken_by := state # something else took over mid-knockdown: get up from where it lies
					_begin_dormant_rise(true, false)
					state = taken_by
				_tick_dormant_rise(delta)
			# (the staged get-up carries the body forward over its feet; everything else stays put)
			var rise_from := global_position
			velocity.x = _rise_vel.x
			velocity.z = _rise_vel.z
			move_and_slide()
			if _rise_vel != Vector3.ZERO:
				_rise_adv_done += (global_position - rise_from).dot(global_transform.basis.z.normalized())
				_rise_vel = Vector3.ZERO
			return
		elif _low_mode == 0:
			_finish_dormant_rise() # a standing sleeper blown off its feet half-way up: the knockdown takes it over

	if state == State.SPAWNING:
		state_timer -= delta
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		if state_timer <= 0.0:
			state = State.CHASE
		return

	_kb_pre = _knockback_vel
	if _knockback_vel.length_squared() > 0.002:
		_knockback_vel = _knockback_vel.lerp(Vector3.ZERO, minf(1.0, delta * 6.2))
	else:
		_knockback_vel = Vector3.ZERO

	if state == State.KNOCKDOWN:
		_tick_knockdown(delta)
		_check_wall_slam()
		return

	if state == State.STAGGER or state == State.TRIPPED:
		state_timer -= delta
		_bleed_vel(8.5, delta)
		if is_crawler:
			var crawl_pitch := 1.28 if state == State.STAGGER else 1.44
			if _low_grace_t > 0.0:
				crawl_pitch = 1.46 # just dropped out of a sleeping pose: no rearing back up off the floor
			rig_root.rotation.x = lerp(rig_root.rotation.x, crawl_pitch, delta * 12.0)
			rig_root.position = rig_root.position.lerp(Vector3(0.0, 0.24, -0.92), delta * 10.0)
		else:
			# Reel away from the blow: pitch along the hit's front/back component, roll along its sideways component
			var lean_x := 0.30 # tripped: pitched forward over the leg that went
			if state == State.STAGGER:
				lean_x = clampf(_react_local.z * 0.32, -0.32, 0.30) if absf(_react_local.z) > 0.25 else -0.20
				if parry_vulnerable > 0.0:
					lean_x = -0.26 # parried: reeling back, wide open
				if _kneel_stun_timer > 0.0:
					lean_x = 0.08 # down on one knee: the hips drop, the body stays over the planted boot
				elif _vent_timer > 0.0:
					lean_x = -0.18
				elif shock_timer > 0.0 and parry_vulnerable <= 0.0:
					# Electrocuted: per-variant seizure silhouette, rocked away from the bolt on the strike
					lean_x = _shock_rig_lean() + clampf(_react_local.z * 0.14, -0.12, 0.12) * _shock_peak
				elif _reel_gut > 0.01 and parry_vulnerable <= 0.0:
					# Gut blow: the feet are driven back but the trunk folds forward over the wound (the rest of the fold is
					# the modifier's: pelvis hinged forward, back hunched, hands clamped to the belly). A Runner is already
					# thrown forward over its feet at a sprint: it folds on from there instead of standing up into the blow.
					if variant == Variant.RUNNER:
						lean_x = lerpf(lean_x, 0.30, smoothstep(0.10, 0.45, _reel_gut))
					else:
						lean_x = lerpf(lean_x, 0.12, _reel_gut)
			if (_kneel_stun_timer > 0.0 or _vent_timer > 0.0) and anim_player and is_instance_valid(anim_player):
				anim_player.speed_scale = lerpf(anim_player.speed_scale, 0.05, minf(1.0, delta * 12.0))
			elif shock_timer > 0.0 and anim_player and is_instance_valid(anim_player):
				# Muscles locked: the gait freezes under the convulsion (the Warden keeps grinding forward)
				anim_player.speed_scale = lerpf(anim_player.speed_scale, 0.35 if is_boss else 0.10, minf(1.0, delta * 12.0))
			elif anim_player and is_instance_valid(anim_player) and not deterministic_pose:
				# The feet go where the body is thrown: driven backward they back-pedal (the walk cycle runs in reverse),
				# pitched forward they scrabble to catch up, and a body knocked still stands on planted feet
				var along := velocity.x * sin(rotation.y) + velocity.z * cos(rotation.y)
				var step := clampf(along / 1.9, -1.5, 1.6)
				if absf(step) < 0.22:
					step = 0.22 * (1.0 if step >= 0.0 else -1.0)
				anim_player.speed_scale = lerpf(anim_player.speed_scale, step, minf(1.0, delta * 14.0))
			var roll := clampf(-_react_local.x * 0.36, -0.36, 0.36)
			if shock_timer > 0.0:
				roll = roll * (0.35 + 0.65 * _shock_peak) + sin(_shock_clock * TAU * 9.0) * 0.03 * _shock_blend
			rig_root.rotation.x = lerp(rig_root.rotation.x, lean_x, delta * 12.0)
			rig_root.rotation.z = lerp(rig_root.rotation.z, roll, delta * 12.0)
		move_and_slide()
		_check_wall_slam()
		if state_timer <= 0.0:
			state = State.CHASE
			parry_vulnerable = 0.0
			_reel_gut = 0.0
			if anim_player and is_instance_valid(anim_player) and anim_player.speed_scale < 0.0:
				anim_player.speed_scale = 0.45 # never leave the walk running backward
		return

	if _prowl_on and state == State.CHASE:
		_tick_prowl(delta)
		return

	growl_timer -= delta
	if growl_timer <= 0.0 and state == State.CHASE and target and global_position.distance_to(target.global_position) < 18.0:
		growl_timer = randf_range(4.2, 8.5)
		if variant == Variant.HELLHOUND and (_sfx_dog_snarl or _sfx_dog_bark):
			_play_voice(_sfx_dog_snarl if (_sfx_dog_snarl and randf() < 0.6) or _sfx_dog_bark == null else _sfx_dog_bark, randf_range(0.92, 1.08), -1.0)
			growl_timer = randf_range(2.4, 4.6)
		elif growl_player and not _growl_streams.is_empty():
			growl_player.stream = _growl_streams[randi() % _growl_streams.size()]
			growl_player.pitch_scale = randf_range(0.66, 0.78) if _is_heavy() else (randf_range(1.18, 1.34) if variant == Variant.SCREAMER else randf_range(0.84, 1.16))
			growl_player.volume_db = -2.0 if _is_heavy() else -4.0
			growl_player.play()

	if target and is_instance_valid(target):
		var raw_to := target.global_position - global_position
		var dy_player := raw_to.y
		var to_xz := Vector3(raw_to.x, 0.0, raw_to.z)
		var dist := to_xz.length()
		var dir_to_player := (to_xz / dist) if dist > 0.05 else -global_transform.basis.z
		var desired_yaw := atan2(dir_to_player.x, dir_to_player.z)

		if state == State.GRAB:
			_tick_grab(delta, dir_to_player, dist, dy_player, desired_yaw)
			return

		if state == State.CHARGE:
			_tick_charge(delta, dir_to_player, dist, dy_player)
			return

		if state == State.LEAP:
			_tick_leap(delta, dist, dy_player)
			return

		if state == State.SPECIAL:
			state_timer -= delta
			var planted := _special == "spit" or _special.begins_with("cleave") or _special.begins_with("siege_pound") or _special == "slam" \
				or _special == "surgeon_mist" or _special.begins_with("incin_") or _special == "boss_roar" or _special == "charge"
			if _special != "scream" and not _special.ends_with("_hit"):
				var turn := 2.2 if (_special == "slam" or _special == "siege_pound") else (1.6 if (_special.begins_with("cleave") or _special == "boss_roar") else 5.0)
				# the spit locks its aim for the last 0.25 s so a sidestep during the hiss is a real dodge
				if _special == "spit" and state_timer < 0.25:
					turn = 0.0
				# the dash-slash commits its line for the last 0.15 s; the napalm sweep steers the body itself
				if (_special == "surgeon_dash" and state_timer < 0.15) or _special == "incin_jet_fire":
					turn = 0.0
				elif _special == "incin_jet" or _special == "incin_slag":
					turn = 3.0
				rotation.y = lerp_angle(rotation.y, desired_yaw, delta * turn)
			_bleed_vel(10.0, delta)
			if planted and anim_player and is_instance_valid(anim_player):
				anim_player.speed_scale = lerpf(anim_player.speed_scale, 0.06, minf(1.0, delta * 12.0)) # feet planted: no walk cycle
			var sp_lean := 0.30
			if _special == "spit":
				sp_lean = -0.10
			elif _special == "scream_wind":
				sp_lean = 0.16 # folded down over its knees for the inhale
			elif _special == "boss_roar":
				sp_lean = -0.20
			elif _special == "scream" or _special == "slam" or _special == "siege_pound":
				sp_lean = -0.26
			elif _special.begins_with("cleave"):
				sp_lean = 0.22 if _special.ends_with("_hit") else -0.12
			elif _special == "surgeon_dash":
				sp_lean = 0.46 # deep predatory crouch while the canisters hiss
			elif _special == "charge":
				# reared up for the bellow, then dropping into the ram's own lean before it launches
				sp_lean = lerpf(-0.10, 0.36, smoothstep(0.25, 0.85, 1.0 - state_timer / maxf(_special_dur, 0.01)))
			elif _special == "surgeon_mist" or _special == "incin_slag":
				sp_lean = -0.20
			elif _special.begins_with("incin_jet"):
				sp_lean = 0.06
			rig_root.rotation.x = lerp(rig_root.rotation.x, sp_lean, delta * 9.0)
			move_and_slide()
			if is_boss and (_special.begins_with("surgeon_") or _special.begins_with("incin_")):
				_tick_boss_special(delta, dir_to_player, dist, dy_player)
				if dead or state != State.SPECIAL:
					return
			if _special.ends_with("_hit") and not strike_hit_done and state_timer <= _special_dur * 0.55:
				strike_hit_done = true
				_resolve_cleaver_hit(_special, raw_to, dist, dy_player)
				if dead or state != State.SPECIAL:
					return
			if state_timer <= 0.0:
				_finish_special(dir_to_player, dist)
			return

		if state == State.WINDUP:
			state_timer -= delta
			if state_timer > 0.14:
				rotation.y = lerp_angle(rotation.y, desired_yaw, delta * 2.4)
			velocity.x = dir_to_player.x * move_speed * 0.15 + _knockback_vel.x
			velocity.z = dir_to_player.z * move_speed * 0.15 + _knockback_vel.z
			rig_root.rotation.x = lerp(rig_root.rotation.x, 1.24 if is_crawler else -0.14, delta * 10.0)
			if is_crawler:
				rig_root.position = rig_root.position.lerp(Vector3(0.0, 0.24, -0.92), delta * 10.0)
			move_and_slide()
			if _check_wall_slam():
				return
			if state_timer <= 0.0:
				state = State.STRIKE
				state_timer = _strike_dur
				strike_hit_done = false
				_attack_landed = false
				strike_dir = Vector3(sin(rotation.y), 0.0, cos(rotation.y)).normalized()
			return

		if state == State.STRIKE:
			state_timer -= delta
			var prog := 1.0 - (state_timer / maxf(_strike_dur, 0.01))
			velocity.x = strike_dir.x * _lunge_speed + _knockback_vel.x
			velocity.z = strike_dir.z * _lunge_speed + _knockback_vel.z
			rig_root.rotation.x = lerp(rig_root.rotation.x, 1.46 if is_crawler else 0.22, delta * 22.0)
			if is_crawler:
				rig_root.position = rig_root.position.lerp(Vector3(0.0, 0.24, -0.92), delta * 10.0)
			move_and_slide()
			if prog >= 0.50 and not strike_hit_done:
				strike_hit_done = true
				_attempt_melee_hit(raw_to, dist, dy_player)
				if dead or state == State.GRAB:
					return
			if state_timer <= 0.0:
				state = State.RECOVER
				state_timer = _recover_dur
				attack_cd = randf_range(0.95, 1.35)
				if variant == Variant.RUNNER and not is_crawler and not _attack_landed and _combo_left <= 0 and crippled_side == 0:
					_begin_skid(0.34)
			return

		if state == State.RECOVER:
			state_timer -= delta
			if _skid_t > 0.0:
				# Missed: the momentum of the lunge carries it on, feet dug in, body low, coming round to face the prey
				_skid_vel = _skid_vel.lerp(Vector3.ZERO, minf(1.0, delta * 3.4))
				velocity.x = _skid_vel.x + _knockback_vel.x
				velocity.z = _skid_vel.z + _knockback_vel.z
				rotation.y = lerp_angle(rotation.y, desired_yaw, delta * 4.5 * (1.0 - _skid_t / maxf(_skid_dur, 0.05)))
				if anim_player and is_instance_valid(anim_player) and not deterministic_pose:
					anim_player.speed_scale = lerpf(anim_player.speed_scale, 0.08, minf(1.0, delta * 14.0))
			else:
				_bleed_vel(11.0, delta)
			rig_root.rotation.x = lerp(rig_root.rotation.x, 1.38 if is_crawler else (0.34 if _skid_t > 0.0 else 0.05), delta * 8.0)
			if is_crawler:
				rig_root.position = rig_root.position.lerp(Vector3(0.0, 0.24, -0.92), delta * 10.0)
			move_and_slide()
			if _check_wall_slam():
				return
			if state_timer <= 0.0:
				# Follow-up swipe with the other arm while the player is still in reach
				if _combo_left > 0 and not is_crawler and dist <= _trigger_range + 0.35 and absf(dy_player) < 1.35 and has_attack_token and shock_timer <= 0.0:
					_combo_left -= 1
					state = State.WINDUP
					state_timer = _windup_dur * 0.62
					attack_kind = "swipe"
					var other_bad := dismembered.has("ARM_L") if attack_side > 0 else dismembered.has("ARM_R")
					if not other_bad:
						attack_side = -attack_side
					attack_cd = 0.0
				else:
					_release_token()
					state = State.CHASE
			return

		if dist > 0.05:
			var steer_dir := _choose_nav_dir(to_xz)
			if _sidestep_time > 0.0:
				_sidestep_time -= delta
				steer_dir = _sidestep_direction
			var steer_yaw := atan2(steer_dir.x, steer_dir.z)
			var has_los := _refresh_los(delta)

			var shock_mult := _shock_move_mult() if shock_timer > 0.0 else 1.0
			var enrage_mult := 1.32 if _enrage_timer > 0.0 else 1.0
			var effective_speed := (1.15 if is_crawler else move_speed * (0.34 if crippled_side != 0 else 1.0) * enrage_mult) * shock_mult
			if variant == Variant.RUNNER:
				effective_speed *= _runner_burst_mult(delta, dist, has_los)
			if is_crawler:
				# Legs gone, it does not slow down: a frantic scramble for the first moments, and whenever the prey is
				# nearly in reach it hauls itself at them twice as fast
				var near_k := 1.0 - smoothstep(2.4, 4.2, dist)
				_crawl_eager = move_toward(_crawl_eager, maxf(near_k, 1.0 if _crawl_scramble_t > 0.0 else 0.0), delta * 3.0)
				effective_speed *= 1.0 + 0.55 * _crawl_eager * (1.0 if _low_grace_t <= 0.0 else 0.0)
			else:
				# Rounds landing break the stride; leg damage that has piled up leaves a hitch that slows it for good
				effective_speed *= 1.0 - HIT_SLOW * _hit_hitch * clampf(_impulse_scale * 1.2, 0.2, 1.0)
				if crippled_side == 0:
					effective_speed *= 1.0 - 0.22 * _limp_severity()
				if _lunge_t > 0.0:
					# Up off the floor and straight at the prey: the burst a sleeper comes out of its get-up with
					effective_speed *= 1.0 + 0.50 * sin(_lunge_t / LUNGE_BURST * PI * 0.5)

			if _sidestep_time > 0.0:
				effective_speed = minf(effective_speed, 1.5)

			# Spitters hold the mid-range: back off when crowded, circle while they have a shot, otherwise close in
			var kiting := false
			if variant == Variant.SPITTER and not is_crawler and absf(dy_player) < 1.6:
				if dist < 4.6 and not is_on_wall():
					steer_dir = (-dir_to_player + Vector3(-dir_to_player.z, 0.0, dir_to_player.x) * 0.45 * _strafe_sign).normalized()
					effective_speed *= 0.92
					kiting = true
				elif dist < 11.5 and has_los:
					steer_dir = Vector3(-dir_to_player.z, 0.0, dir_to_player.x) * _strafe_sign
					effective_speed *= 0.42
					kiting = true
					_strafe_flip -= delta
					if _strafe_flip <= 0.0 or is_on_wall():
						_strafe_flip = randf_range(1.4, 3.2)
						_strafe_sign = -_strafe_sign
			if variant == Variant.HELLHOUND and not kiting and dist > 3.2 and dist < 13.0 and has_los:
				# Pack predator: arc in from the flank (paired hounds take opposite sides) instead of a straight run
				var flank := Vector3(-dir_to_player.z, 0.0, dir_to_player.x) * _strafe_sign
				var flank_w := clampf((dist - 3.2) / 6.0, 0.0, 1.0) * 0.75
				steer_dir = (steer_dir + flank * flank_w).normalized()
				steer_yaw = atan2(steer_dir.x, steer_dir.z)
			rotation.y = lerp_angle(rotation.y, desired_yaw if (dist < 4.0 or kiting) else steer_yaw, delta * (9.0 if variant == Variant.HELLHOUND else 6.5))

			if anim_player and not deterministic_pose:
				anim_player.speed_scale = clampf(effective_speed / 2.15 * _gait_rate, 0.12 if shock_timer > 0.0 else 0.45, 1.85 + 0.4 * _runner_burst_k)
			# Runner first-sight telegraph: its shriek the moment it has its prey in the open (it carries, so one coming
			# from behind is heard), armed again once it has lost them for a few seconds. With the shriek still on
			# cooldown, or two already in the air, it is the old approach snarl.
			if variant == Variant.RUNNER:
				if has_los:
					_runner_lost_t = 0.0
				else:
					_runner_lost_t += delta
					if _runner_lost_t > RUNNER_RESPOT_AFTER:
						_runner_telegraphed = false
				if not _runner_telegraphed and dist < RUNNER_SPOT_RANGE and has_los:
					_runner_telegraphed = true
					if not _runner_shriek(5.0) and growl_player and not _snarl_streams.is_empty():
						growl_player.stream = _snarl_streams[randi() % _snarl_streams.size()]
						growl_player.pitch_scale = randf_range(1.12, 1.28)
						growl_player.volume_db = 0.5
						growl_player.play()
			# Periodically tear down nearby window barricade planks
			if _barricade_cd > 0.0:
				_barricade_cd -= delta
			elif global_position.z > -4.0 and global_position.x > 7.2:
				var gm_b := _get_game_manager()
				if gm_b and gm_b.world:
					for inter in gm_b.world.interactables:
						if inter is InteractableObject and inter.kind == InteractableObject.Kind.BARRICADE and inter.plank_count > 0:
							if global_position.distance_to(inter.global_position) < 2.6:
								inter.damage_barricade()
								_barricade_cd = 2.4
								break
			# Stuck-zombie watchdog -> relocate off-camera so waves NEVER stall!
			if dist > 2.8 and not kiting:
				if _stuck_anchor == Vector3.ZERO:
					_stuck_anchor = global_position
				elif global_position.distance_to(_stuck_anchor) > 0.65:
					_stuck_anchor = global_position
					_stuck_timer = 0.0
				else:
					_stuck_timer += delta
					if _stuck_timer >= 6.0:
						_stuck_timer = 0.0
						var gm_s := _get_game_manager()
						if gm_s and gm_s.has_method("relocate_stuck_zombie") and _can_relocate_unseen():
							gm_s.relocate_stuck_zombie(self)
						else:
							_recover_locally(steer_dir)
						_stuck_anchor = global_position

			# --- Ranged / special openers (telegraphed, on their own cooldown) ---
			var level := absf(dy_player) < 0.9
			if is_boss and not is_crawler and has_los and shock_timer <= 0.0 and _boss_opener(dist, dy_player):
				return
			if not is_crawler and _special_cd <= 0.0 and has_los and shock_timer <= 0.0:
				if variant == Variant.SPITTER and dist > 3.4 and dist < 15.0:
					_start_special("spit", SPIT_WINDUP)
					return
				if variant == Variant.SCREAMER and dist < 15.0 and dist > 2.5:
					_start_special("scream_wind", 0.45)
					_play_voice(_snarl_streams[0] if not _snarl_streams.is_empty() else null, 1.35, 1.0)
					return
				if (variant == Variant.BRUISER or variant == Variant.SIEGE_BRUTE) and boss_archetype != "incinerator" and level and dist > 4.6 and dist < 13.0 and _request_token():
					_start_special("charge", 0.78 if variant == Variant.BRUISER else 0.92)
					return
				if variant == Variant.RUNNER and level and dist > 3.4 and dist < 6.4 and is_on_floor() and crippled_side == 0 and _request_token():
					_start_special("leap", 0.36)
					return
				if variant == Variant.HELLHOUND and level and dist > 2.6 and dist < 7.2 and is_on_floor() and crippled_side == 0 and _request_token():
					_start_special("leap", 0.28)
					return
				if boss_archetype == "ravager" and absf(dy_player) < 1.8 and dist > 4.2 and dist < 14.0 and is_on_floor() and _request_token():
					_start_special("ravager_leap", 0.62)
					return

			var can_windup := dist <= _trigger_range and absf(dy_player) < 1.35 and attack_cd <= 0.0 and shock_timer <= 0.0
			if can_windup and has_los and _request_token():
				if variant == Variant.BRUISER and not is_crawler and _slam_cd <= 0.0 and randf() < (0.85 if boss_phase == 2 else 0.6):
					_start_special("slam", 0.72 if (boss_archetype == "warden" and boss_phase == 2) else 0.85)
					return
				if variant == Variant.BUTCHER and not is_crawler:
					# Telegraphed cleaver: overhead chop (parryable) or a wide horizontal sweep
					if randf() < 0.6:
						_start_special("cleave_chop", 0.98)
					else:
						_start_special("cleave_sweep", 0.78)
					return
				if variant == Variant.SIEGE_BRUTE and not is_crawler and _slam_cd <= 0.0 and randf() < 0.7:
					_start_special("siege_pound", 1.18)
					return
				state = State.WINDUP
				state_timer = _windup_dur
				if variant == Variant.SHIELD_TROOPER and _shield_guard > 0.5:
					attack_side = 1
					attack_kind = "swipe"
					_combo_left = 0
					return
				if boss_archetype == "ravager":
					# Bone-scythe flurry: three rapid alternating lunge slashes
					attack_side = 1 if randf() < 0.5 else -1
					attack_kind = "swipe"
					_combo_left = 3 if boss_phase == 2 else 2
					_play_tele(_sfx_stalker_roar if _sfx_stalker_roar else _sfx_butcher_roar, randf_range(1.05, 1.18), 2.0)
					return
				var l_bad := dismembered.has("ARM_L") or (disabled_arm_timer > 0.0 and disabled_arm_side == -1)
				var r_bad := dismembered.has("ARM_R") or (disabled_arm_timer > 0.0 and disabled_arm_side == 1)
				attack_side = 1 if (l_bad and not r_bad) else (-1 if (r_bad and not l_bad) else (1 if randf() < 0.5 else -1))
				# Two-handed grab instead of a swipe when both arms work and the player is not already held
				var can_grab: bool = not is_crawler and not l_bad and not r_bad and not _is_heavy() and variant != Variant.EXPLODER and variant != Variant.SPITTER
				can_grab = can_grab and target.get("grabbed_by") == null and float(target.get("grab_immunity")) <= 0.0
				attack_kind = "grab" if (can_grab and randf() < 0.26) else "swipe"
				_combo_left = 1 if (attack_kind == "swipe" and not _is_heavy() and variant != Variant.EXPLODER and randf() < 0.45) else 0
				if attack_kind == "grab":
					state_timer = _windup_dur * 1.25
				if variant == Variant.EXPLODER:
					# the gas hissing up through the gut as it swells to burst (the wind-up pose throws the arms wide)
					_ensure_tele_audio()
					_play_tele(_sfx_siege_vent, 1.9, -2.0)
				if growl_player and not _snarl_streams.is_empty():
					growl_player.stream = _snarl_streams[randi() % _snarl_streams.size()]
					growl_player.pitch_scale = randf_range(0.92, 1.12) * (1.18 if attack_kind == "grab" else 1.0)
					growl_player.volume_db = 0.0
					growl_player.play()
			elif dist < (1.05 if is_crawler else 0.88):
				velocity.x = -dir_to_player.x * 2.4 + _knockback_vel.x
				velocity.z = -dir_to_player.z * 2.4 + _knockback_vel.z
			else:
				velocity.x = steer_dir.x * effective_speed + _knockback_vel.x
				velocity.z = steer_dir.z * effective_speed + _knockback_vel.z
				anim_phase += delta * effective_speed * (4.8 if is_crawler else 3.4)
				if is_crawler:
					rig_root.rotation.z = lerpf(rig_root.rotation.z, sin(anim_phase * 1.45) * 0.16, delta * 9.0)
					rig_root.position = rig_root.position.lerp(Vector3(0.0, 0.24 + absf(sin(anim_phase * 1.45)) * 0.04, -0.92), delta * 10.0)
				else:
					var sway_amp := 0.14 if crippled_side != 0 else 0.055
					var cripple_drop := -0.14 if crippled_side != 0 else 0.0
					# Per-entity asymmetric gait: the favoured leg sways wider and the other side hitches, so no two
					# bodies in a horde share the same rhythm. On the planted-foot walk the roll goes over whichever boot
					# carries the body and the walk's own pelvis sink replaces the bob.
					var wk := _walk_gait_k()
					var sp := lerpf(sin(anim_phase), -_walk_gait_stance(), wk)
					var asym := 1.0 + _gait_asym * signf(sp)
					var hitch := maxf(0.0, -sp * signf(_gait_asym)) * absf(_gait_asym) * 0.030
					rig_root.rotation.z = lerpf(rig_root.rotation.z, sp * sway_amp * asym + float(crippled_side) * 0.10 + _gait_asym * 0.025, delta * 8.0)
					rig_root.position = rig_root.position.lerp(Vector3(0.0, cripple_drop + absf(sin(anim_phase * 2.0)) * 0.032 * asym * (1.0 - wk) - hitch, 0.0), delta * 8.0)

	move_and_slide()
	_check_wall_slam()
	var base_lean := 0.09
	if variant == Variant.SPITTER:
		base_lean = 0.20
	elif variant == Variant.SCREAMER:
		base_lean = 0.02
	elif variant == Variant.HELLHOUND:
		base_lean = 0.0
	elif variant == Variant.RUNNER:
		base_lean = 0.17 + 0.21 * _runner_burst_k # thrown forward over its own feet, further in a burst
	if _lunge_t > 0.0:
		base_lean += 0.20 * (_lunge_t / LUNGE_BURST)
	if _fire_heat > 0.01 and not is_crawler:
		# Walking into sustained fire: the rounds stand it up and lean it back (from behind they pitch it forward)
		base_lean -= 0.16 * _fire_heat * clampf(-_react_local.z, -1.0, 1.0) * clampf(_impulse_scale * 1.3, 0.25, 1.0)
	if _shock_blend > 0.01 and not is_crawler:
		base_lean = lerpf(base_lean, _shock_rig_lean(), _shock_blend)
	rig_root.rotation.x = lerp(rig_root.rotation.x, 1.38 if is_crawler else base_lean, delta * (10.0 if is_crawler else 6.0))


# ---------------------------------------------------------------------------------------------------------------------
# Runner: feral voice and sprint bursts
# ---------------------------------------------------------------------------------------------------------------------

const RUNNER_SPOT_RANGE := 11.0 # first sight inside this far sets off the shriek
const RUNNER_RESPOT_AFTER := 4.0 # seconds out of sight before the next first sight counts again
const RUNNER_SHRIEK_GAP := 2.6 # one body never shrieks more often than this
const RUNNER_BURST_SPEED := 0.36 # share of its pace a sprint burst adds
const RUNNER_PANT_RANGE := 13.0
static var _runner_shriek_window_tick: int = -1000 # physics tick the current crowd window opened on
static var _runner_shriek_window_count: int = 0


## The Runner's shriek: on getting up, on first sight of its prey and into every pounce. Pitched per body. Goes out on
## the telegraph player so it carries round corners. Without the recordings it is the stock scream, then a snarl.
## False when nothing was played (cooldown, two already in the air, or no sound at all).
func _runner_shriek(vol_db := 5.0) -> bool:
	if variant != Variant.RUNNER or dead or _runner_shriek_cd > 0.0:
		return false
	# game time, not the wall clock: the window is the same length paused, slowed or run flat out by a test
	var now := Engine.get_physics_frames()
	if now - _runner_shriek_window_tick > int(0.9 * float(Engine.physics_ticks_per_second)) or now < _runner_shriek_window_tick:
		_runner_shriek_window_tick = now
		_runner_shriek_window_count = 0
	if _runner_shriek_window_count >= 2:
		return false # a pack arriving together: two voices cut through, a dozen would only be noise
	var stream: AudioStream = null
	var pitch := _runner_pitch * randf_range(0.97, 1.04)
	if not _sfx_runner_shrieks.is_empty():
		stream = _sfx_runner_shrieks[randi() % _sfx_runner_shrieks.size()]
	elif _sfx_scream != null:
		stream = _sfx_scream
		pitch *= 1.22
	elif not _snarl_streams.is_empty():
		stream = _snarl_streams[randi() % _snarl_streams.size()]
		pitch *= 1.30
	if stream == null:
		return false
	_runner_shriek_window_count += 1
	_runner_shriek_cd = RUNNER_SHRIEK_GAP
	_play_tele(stream, pitch, vol_db)
	# the cry jolts through it: head thrown back, shoulders hiked
	var mod := sk_mod as ZombieSkeletonModifier
	if mod != null and not deterministic_pose:
		mod.add_spring_impulse(head_bone, Vector3(-7.0, randf_range(-2.5, 2.5), 0.0))
		mod.add_spring_impulse(spine2_bone, Vector3(-3.2, 0.0, 0.0))
	return true


## Cuts the Runner's voice (death, or settling back into a sleeping pose).
func _silence_runner() -> void:
	_runner_wake_shriek_t = -1.0
	if variant != Variant.RUNNER:
		return
	if _tele_audio != null and is_instance_valid(_tele_audio) and _tele_audio.playing:
		_tele_audio.stop()
	if _runner_breath != null and is_instance_valid(_runner_breath) and _runner_breath.playing:
		_runner_breath.stop()
	_on_runner_pant_done()


## Gives back this body's share of the breath voices.
func _on_runner_pant_done() -> void:
	if _runner_pant_live:
		_runner_pant_live = false
		_runner_pant_voices = maxi(0, _runner_pant_voices - 1)


## Every live frame for a Runner: the shriek that follows getting up, and the fast raspy breath of one running its prey
## down. The breath is near bodies only and a few voices at most; each clip is pitched off the body's own voice.
func _tick_runner_voice(delta: float) -> void:
	if _runner_shriek_cd > 0.0:
		_runner_shriek_cd -= delta
	if _runner_wake_shriek_t >= 0.0:
		_runner_wake_shriek_t -= delta
		if _runner_wake_shriek_t < 0.0:
			_runner_wake_shriek_t = -1.0
			_runner_wake_tries += 1
			# two others already screaming: it waits its turn, so a row of them getting up cry out one after another
			if not _runner_shriek(5.0) and _runner_shriek_cd <= 0.0 and _runner_wake_tries < 4:
				_runner_wake_shriek_t = 0.4
	if state != State.CHASE:
		_runner_burst_t = 0.0
		_runner_burst_k = move_toward(_runner_burst_k, 0.0, delta * 4.0)
	if _sfx_runner_pant == null:
		return
	var charging := state == State.CHASE and not _prowl_on and not is_crawler and _rise_t < 0.0 and shock_timer <= 0.0 \
			and _lod_level == 0 and velocity.x * velocity.x + velocity.z * velocity.z > 2.0 and target != null \
			and is_instance_valid(target) \
			and global_position.distance_squared_to(target.global_position) < RUNNER_PANT_RANGE * RUNNER_PANT_RANGE
	var playing := _runner_breath != null and _runner_breath.playing
	if not charging:
		# a clip already going is left to run out over a strike; one that loops, or a body gone still, is cut
		_runner_pant_cd += delta
		if playing and (_runner_pant_cd > 0.9 or state == State.KNOCKDOWN or is_crawler):
			_runner_breath.stop()
			_on_runner_pant_done()
		return
	_runner_pant_cd = 0.0
	if playing:
		return
	if not _runner_pant_live:
		if _runner_pant_voices >= (2 if OS.has_feature("web") else 3):
			return
		_runner_pant_live = true
		_runner_pant_voices += 1
	if _runner_breath == null:
		_runner_breath = AudioStreamPlayer3D.new()
		_runner_breath.name = "RunnerBreath"
		_runner_breath.unit_size = 3.4
		_runner_breath.max_distance = 16.0
		_runner_breath.attenuation_filter_cutoff_hz = 9000.0
		add_child(_runner_breath)
		_runner_breath.position = Vector3(0.0, 1.45, 0.0)
		_runner_breath.finished.connect(_on_runner_pant_done)
	_runner_breath.stream = _sfx_runner_pant
	_runner_breath.pitch_scale = _runner_pitch * randf_range(0.96, 1.06) * (1.0 + 0.10 * _runner_burst_k)
	_runner_breath.volume_db = -5.0 + 3.0 * _runner_burst_k
	_runner_breath.play()


## Stop-start rushes: on an irregular clock a Runner with its prey in sight drops lower and tears forward for half a
## second. Returns the speed multiplier for this frame (1 outside a burst).
func _runner_burst_mult(delta: float, dist: float, has_los: bool) -> float:
	var able := not is_crawler and crippled_side == 0 and shock_timer <= 0.0 and _sidestep_time <= 0.0 and not deterministic_pose
	if _runner_burst_t > 0.0:
		_runner_burst_t = _runner_burst_t - delta if able else 0.0
	elif able:
		_runner_burst_cd -= delta
		if _runner_burst_cd <= 0.0 and has_los and dist > 2.4 and dist < 12.0:
			_runner_burst_t = randf_range(0.45, 0.80)
			_runner_burst_cd = randf_range(1.3, 2.9)
			# the rush starts with a jolt: the shoulders drop and the head snaps onto the prey
			var mod := sk_mod as ZombieSkeletonModifier
			if mod != null:
				mod.add_pelvis_drop(-1.1)
				mod.add_spring_impulse(spine2_bone, Vector3(4.0, randf_range(-2.0, 2.0), 0.0))
				mod.add_spring_impulse(head_bone, Vector3(-3.0, randf_range(-5.0, 5.0), randf_range(-4.0, 4.0)))
	_runner_burst_k = move_toward(_runner_burst_k, 1.0 if _runner_burst_t > 0.0 else 0.0, delta * (9.0 if _runner_burst_t > 0.0 else 4.0))
	return 1.0 + RUNNER_BURST_SPEED * _runner_burst_k


# ---------------------------------------------------------------------------------------------------------------------
# Prowl: a body that walks the dark instead of hunting (campaign stalkers; see CampaignDirector)
# ---------------------------------------------------------------------------------------------------------------------

const PROWL_ARRIVE := 0.7
var _prowl_stuck_t: float = 0.0
var _prowl_stuck_at: Vector3 = Vector3.ZERO
# A wall within reach while prowling (+1 on its left, -1 on its right, 0 none): the creep drifts in to hug it and the
# skeleton modifier lays a hand on it
var _prowl_wall_side: float = 0.0
var _prowl_wall_pt: Vector3 = Vector3.ZERO
var _prowl_wall_n: Vector3 = Vector3.ZERO
var _prowl_wall_t: float = 0.0
const PROWL_WALL_GAP := 0.50 # body centre to wall while hugging it


## Sends an upright, awake body walking to `point` at `speed_scale` of its pace. While it prowls it makes no sound,
## starts no attack and takes no notice of its target; any damage, fire or shock ends the prowl by itself. Call again
## to move the point.
func set_prowl(point: Vector3, speed_scale := 0.55) -> void:
	if dead or state == State.DORMANT:
		return
	if not _prowl_on:
		_prowl_health = health
		_release_token()
		_prowl_stuck_at = global_position
	_prowl_on = true
	_prowl_point = point
	_prowl_speed_k = clampf(speed_scale, 0.05, 1.5)
	_prowl_arrived = false
	_prowl_stuck_t = 0.0


## Freezes a prowling body where it stands, its face turned to its target, until released.
func hold_prowl(hold: bool) -> void:
	_prowl_hold = hold and _prowl_on


## Back to hunting its target.
func end_prowl() -> void:
	if not _prowl_on:
		return
	_prowl_on = false
	_prowl_hold = false
	_prowl_wall_side = 0.0
	_nav_path.clear()
	_nav_timer = 0.0
	_stuck_timer = 0.0
	_stuck_anchor = Vector3.ZERO
	growl_timer = minf(growl_timer, 0.6)
	if anim_player and is_instance_valid(anim_player):
		anim_player.speed_scale = 1.0


func is_prowling() -> bool:
	return _prowl_on and not dead


func prowl_held() -> bool:
	return _prowl_on and _prowl_hold


## The cry of a body that has just turned on its prey, loud enough to turn a head: the Runner's shriek, a hound's
## snarl, anything else's low growl.
func cry_out() -> void:
	if dead:
		return
	growl_timer = maxf(growl_timer, 2.5)
	if variant == Variant.RUNNER:
		_runner_telegraphed = true
		_runner_wake_shriek_t = -1.0
		_runner_shriek_cd = 0.0
		if _runner_shriek(6.0):
			return
	if variant == Variant.HELLHOUND and (_sfx_dog_snarl != null or _sfx_dog_bark != null):
		_play_voice(_sfx_dog_snarl if _sfx_dog_snarl != null else _sfx_dog_bark, randf_range(0.92, 1.05), 3.0)
	elif not _growl_streams.is_empty():
		_play_voice(_growl_streams[randi() % _growl_streams.size()], randf_range(0.62, 0.72) if _is_heavy() else randf_range(0.74, 0.90), 3.0)


## True once the prowl point is reached (or cannot be: a body that makes no headway for three seconds gives up on it).
func prowl_arrived() -> bool:
	return _prowl_arrived


func _tick_prowl(delta: float) -> void:
	if health < _prowl_health - 0.01 or burn_timer > 0.0 or shock_timer > 0.0:
		end_prowl()
		return
	var to := _prowl_point - global_position
	to.y = 0.0
	if to.length() < PROWL_ARRIVE:
		_prowl_arrived = true
	var moving := not _prowl_hold and not _prowl_arrived
	var dir := Vector3.ZERO
	if moving:
		var corner: Variant = _nav_waypoint(_prowl_point)
		var step: Vector3 = to
		if corner != null:
			step = (corner as Vector3) - global_position
			step.y = 0.0
			if step.length_squared() < 0.01:
				step = to
		dir = step.normalized()
		if global_position.distance_to(_prowl_stuck_at) > 0.4:
			_prowl_stuck_at = global_position
			_prowl_stuck_t = 0.0
		else:
			_prowl_stuck_t += delta
			if _prowl_stuck_t > 3.0:
				_prowl_arrived = true
	else:
		_prowl_stuck_t = 0.0
	# Creeping along a wall: moving along one within 1.5 m it drifts in to arm's length and hugs it (never over the last
	# stretch to the point, so where and when it arrives is unchanged)
	_prowl_wall_t -= delta
	if _prowl_wall_t <= 0.0:
		_prowl_wall_t = 0.10
		_probe_prowl_wall()
	if moving and _prowl_wall_side != 0.0 and to.length() > 1.8 and absf(dir.dot(_prowl_wall_n)) < 0.45:
		var gap := (global_position - _prowl_wall_pt).dot(_prowl_wall_n)
		dir = (dir - _prowl_wall_n * clampf((gap - PROWL_WALL_GAP) * 1.1, -0.30, 0.30)).normalized()
	var pace := (1.15 if is_crawler else move_speed * (0.34 if crippled_side != 0 else 1.0)) * _prowl_speed_k
	var speed := pace if moving else 0.0
	var blend := minf(1.0, delta * 7.0)
	velocity.x = lerpf(velocity.x, dir.x * speed, blend) + _knockback_vel.x
	velocity.z = lerpf(velocity.z, dir.z * speed, blend) + _knockback_vel.z
	if moving:
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), delta * 5.0)
		anim_phase += delta * speed * (4.8 if is_crawler else 3.4)
	elif _prowl_hold and target != null and is_instance_valid(target):
		# caught in the light: it stops dead and its whole body comes slowly round to face the lamp
		var look := target.global_position - global_position
		if look.x * look.x + look.z * look.z > 0.01:
			rotation.y = lerp_angle(rotation.y, atan2(look.x, look.z), delta * 1.8)
	if anim_player and is_instance_valid(anim_player) and not deterministic_pose:
		var rate := clampf(speed / 2.15 * _gait_rate, 0.25, 1.6) if moving else 0.03
		anim_player.speed_scale = lerpf(anim_player.speed_scale, rate, minf(1.0, delta * 9.0))
	if variant == Variant.HELLHOUND or rig_root == null:
		move_and_slide()
		return
	if is_crawler:
		rig_root.rotation.x = lerp(rig_root.rotation.x, 1.38, delta * 10.0)
		rig_root.position = rig_root.position.lerp(Vector3(0.0, 0.24, -0.92), delta * 10.0)
	else:
		var wk := _walk_gait_k()
		var sway := lerpf(sin(anim_phase), -_walk_gait_stance(), wk) * 0.05 if moving else 0.0
		var lift := absf(sin(anim_phase * 2.0)) * 0.03 * (1.0 - wk) if moving else 0.0
		rig_root.rotation.z = lerpf(rig_root.rotation.z, sway + _gait_asym * 0.025, delta * 8.0)
		rig_root.position = rig_root.position.lerp(Vector3(0.0, lift, 0.0), delta * 8.0)
		rig_root.rotation.x = lerp(rig_root.rotation.x, 0.09 if moving else 0.03, delta * 5.0)
	move_and_slide()


## Looks left and right at chest height for a wall within 1.5 m of a prowling body (sticks to the one it is on, so a
## narrow corridor does not flip it from side to side).
func _probe_prowl_wall() -> void:
	if not _prowl_on or is_crawler or variant == Variant.HELLHOUND or not is_inside_tree():
		_prowl_wall_side = 0.0
		return
	var space := get_world_3d().direct_space_state
	if space == null:
		return
	var fwd := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	var left := Vector3(fwd.z, 0.0, -fwd.x)
	var p0 := global_position + Vector3(0.0, 1.05, 0.0)
	var best := 99.0
	var side := 0.0
	for s: float in [1.0, -1.0]:
		var q := PhysicsRayQueryParameters3D.create(p0, p0 + left * (s * 1.5), 1)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		var n: Vector3 = hit["normal"]
		if absf(n.y) > 0.3:
			continue
		var dd := p0.distance_to(hit["position"]) - (0.15 if s == _prowl_wall_side else 0.0)
		if dd < best:
			best = dd
			side = s
			_prowl_wall_pt = hit["position"]
			_prowl_wall_n = Vector3(n.x, 0.0, n.z).normalized()
	_prowl_wall_side = side


func _has_clear_los_to_player() -> bool:
	if target == null:
		return false
	var space := get_world_3d().direct_space_state
	if space == null:
		return true
	var p0 := global_position + Vector3(0, 0.45 if is_crawler else 1.32, 0)
	var p1 := target.global_position + Vector3(0, 1.32, 0)
	var q := PhysicsRayQueryParameters3D.create(p0, p1, 1)
	return not space.intersect_ray(q)


func _attempt_melee_hit(raw_to: Vector3, dist_xz: float, dy_player: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	if absf(dy_player) > 1.25 or dist_xz > (1.85 if variant == Variant.EXPLODER else 1.72):
		return
	var z_fwd := Vector3(sin(rotation.y), 0.0, cos(rotation.y)).normalized()
	var to_p_xz := Vector3(raw_to.x, 0.0, raw_to.z)
	if to_p_xz.length_squared() > 0.01 and z_fwd.dot(to_p_xz.normalized()) < 0.42:
		return
	if not _has_clear_los_to_player():
		return
	_attack_landed = true # in reach, in front and unobstructed: whatever the guard does with it, the lunge found its mark
	if variant == Variant.EXPLODER:
		# Exploder suicide-detonates on close contact!
		health = 0.0
		dead = true
		state = State.DEAD
		burn_timer = 0.0
		_corpse_smolder_timer = 0.0
		if _status_light and is_instance_valid(_status_light):
			_status_light.visible = false
		_set_burn_fx_visible(false)
		_release_token()
		_detonate_exploder(false)
		_enter_ragdoll(-z_fwd, 120.0, "CHEST", 1.5, 2)
		_register_corpse(self)
		death_cause = "detonation"
		emit_signal("died", self, false)
		return
	# A raised melee guard turns a grab into a blow that can be blocked or parried
	if attack_kind == "grab" and target.has_method("is_guarding_against") and target.is_guarding_against(self):
		attack_kind = "swipe"
	_tag_attacker()
	if attack_kind == "grab" and target.has_method("begin_grab") and target.begin_grab(self):
		state = State.GRAB
		_grab_time = 0.0
		_grab_bite_t = 0.45
		_play_voice(_sfx_grab, randf_range(0.95, 1.1), 2.0)
		if target.has_method("take_damage"):
			_stamp_killer(); target.take_damage(6.0, global_position + Vector3(0, 1.35, 0))
		return
	if target.has_method("take_damage"):
		_stamp_killer(); target.take_damage(attack_damage, global_position + Vector3(0, 0.55 if is_crawler else 1.35, 0))
	if parry_vulnerable > 0.0:
		return
	if is_crawler and target.has_method("apply_slow"):
		target.apply_slow(0.55, 1.3)


## 0..1 how badly the worse leg is torn up (1 = shattered, severed, or one more solid hit from crawling).
func _limp_severity() -> float:
	if not _kneecapped.is_empty() or dismembered.has("LEG_L") or dismembered.has("LEG_R"):
		return 1.0
	return clampf(maxf(left_leg_dmg, right_leg_dmg) / maxf(max_health * 0.48, 1.0), 0.0, 1.0)


## The body-level half of a hit reaction. Every impact breaks the stride (the advance slows and the walk stutters while
## rounds keep landing) and winds up the sustained-fire lean; a heavy one also shoves the whole body back a step.
## `k` is how much this body gives, `heavy_k` 0..1 the weight of the blow.
func _hit_stumble(hd_world: Vector3, k: float, heavy_k: float, zone: String, weapon_idx: int) -> void:
	if dead:
		return
	var give := clampf(k * 1.2, 0.0, 1.0)
	_fire_heat = minf(1.0, _fire_heat + 0.24)
	_hit_hitch = minf(1.0, _hit_hitch + (0.16 + 0.42 * heavy_k) * give * (1.35 if zone.begins_with("LEG") else 1.0))
	# Melee carries its own knockback; a body in the air, charging, down or crawling has no step to lose
	if weapon_idx == 3 or is_crawler or state == State.KNOCKDOWN or state == State.CHARGE or state == State.LEAP \
			or state == State.DORMANT or state == State.SPAWNING or variant == Variant.HELLHOUND:
		return
	var push := Vector3(hd_world.x, 0.0, hd_world.z)
	if push.length_squared() < 0.01:
		return
	var kick := (0.30 + 1.80 * heavy_k * heavy_k) * give
	_knockback_vel += push.normalized() * minf(kick, maxf(0.0, HIT_STUMBLE_CAP - _knockback_vel.length()))


## Weight of the modifier's planted-foot walk (0 while the clip has the legs). With it on, the rig's roll follows the
## walk's feet (_walk_gait_stance: +1 the left foot carrying the body) and its pelvis sink replaces the clip-clock bob.
func _walk_gait_k() -> float:
	if sk_mod == null or not (sk_mod is ZombieSkeletonModifier):
		return 0.0
	var sm := sk_mod as ZombieSkeletonModifier
	return sm._run_k if sm._walk_on else 0.0


func _walk_gait_stance() -> float:
	if sk_mod == null or not (sk_mod is ZombieSkeletonModifier):
		return 0.0
	return (sk_mod as ZombieSkeletonModifier)._run_st


## A foot came down (reported by the pose modifier for near bodies). The heavies land every step: the pelvis sinks
## under the weight, the trunk and head jar, the floor shakes near the camera and a low boot thud carries.
func _on_footfall(side: int, mv: float) -> void:
	if dead or is_crawler or not _is_heavy() or sk_mod == null or not (sk_mod is ZombieSkeletonModifier):
		return
	var sm := sk_mod as ZombieSkeletonModifier
	var m := clampf(mv, 0.3, 1.0)
	var big := 1.0 if (is_boss or variant == Variant.SIEGE_BRUTE) else (0.8 if variant == Variant.BUTCHER else 0.6)
	sm.add_pelvis_drop(-1.15 * m * big)
	sm.add_spring_impulse(spine1_bone, Vector3(1.5, 0.0, 2.0 * float(side)) * (m * big))
	sm.add_spring_impulse(head_bone, Vector3(2.0 * m * big, 0.0, 0.0))
	sm.add_spring_impulse(l_arm_bone if side > 0 else r_arm_bone, Vector3(1.6 * m * big, 0.0, 0.0))
	if target == null or not is_instance_valid(target):
		return
	var dist := global_position.distance_to(target.global_position)
	if dist < 7.0 and "trauma" in target:
		target.trauma = minf(1.0, float(target.trauma) + 0.035 * big * m * (1.0 - dist / 7.0))
	if dist > 16.0:
		return
	if not _heavy_steps_loaded:
		_heavy_steps_loaded = true
		for pth: String in ["res://assets/audio/footstep_concrete_a.wav", "res://assets/audio/footstep_concrete_b.wav"]:
			if ResourceLoader.exists(pth):
				_sfx_heavy_steps.append(load(pth))
	if _sfx_heavy_steps.is_empty():
		return
	if _step_audio == null:
		# its own player: a footstep must never cut an armour clank or a cleaver hit off the shared impact player
		_step_audio = AudioStreamPlayer3D.new()
		_step_audio.name = "HeavyStep"
		_step_audio.unit_size = 4.0
		_step_audio.max_distance = 18.0
		_step_audio.attenuation_filter_cutoff_hz = 3200.0
		add_child(_step_audio)
		_step_audio.position = Vector3(0.0, 0.1, 0.0)
	_step_audio.stream = _sfx_heavy_steps[(0 if side > 0 else 1) % _sfx_heavy_steps.size()]
	_step_audio.pitch_scale = randf_range(0.52, 0.60) if big >= 1.0 else randf_range(0.60, 0.70)
	_step_audio.volume_db = lerpf(-9.0, -4.0, big * m)
	_step_audio.play()


## A lunge or pounce that found nothing: the body lands long and skids out of it (pose in the modifier's RECOVER layer).
func _begin_skid(dur: float) -> void:
	_skid_dur = dur
	_skid_t = dur
	_skid_side = 1 if randf() < 0.5 else -1
	_skid_vel = Vector3(velocity.x, 0.0, velocity.z).limit_length(SKID_MAX_SPEED)
	state_timer = maxf(state_timer, dur + 0.10)
	if sk_mod and sk_mod is ZombieSkeletonModifier:
		var sm := sk_mod as ZombieSkeletonModifier
		sm.add_pelvis_drop(-2.2)
		sm.add_spring_impulse(head_bone, Vector3(6.0, 0.0, 0.0))
		sm.add_spring_impulse(spine2_bone, Vector3(3.0, 4.0 * float(_skid_side), 0.0))
	if impact_audio and _body_fall_stream and not impact_audio.playing:
		impact_audio.stream = _body_fall_stream
		impact_audio.pitch_scale = randf_range(1.25, 1.40)
		impact_audio.volume_db = -7.0
		impact_audio.play()


func _pb_for_zone(zone: String) -> PhysicalBone3D:
	match zone:
		"HEAD": return _pb_head if is_instance_valid(_pb_head) else _pb_spine2
		"ARM_L": return _pb_l_arm if is_instance_valid(_pb_l_arm) else _pb_spine2
		"ARM_R": return _pb_r_arm if is_instance_valid(_pb_r_arm) else _pb_spine2
		"LEG_L": return _pb_l_leg if is_instance_valid(_pb_l_leg) else _pb_hips
		"LEG_R": return _pb_r_leg if is_instance_valid(_pb_r_leg) else _pb_hips
		_: return _pb_spine2 if is_instance_valid(_pb_spine2) else _pb_hips


func apply_shot(hits: Array, weapon_idx: int) -> Dictionary:
	dormant_disturb("damage")
	if hits.is_empty():
		return {"headshot": false, "killed": false, "corpse_hit": dead, "dismembered": false, "zone": "CHEST"}

	if dead:
		var any_hs_d := false
		var primary_z_d := str(hits[0].get("zone", "CHEST"))
		var avg_pos_d := Vector3.ZERO
		var avg_dir_d := Vector3.ZERO
		var total_d := 0.0
		var did_dismember_d := false
		var zone_pos_d: Dictionary = {}
		for h_raw in hits:
			var h: Dictionary = h_raw
			var hz := str(h.get("zone", "CHEST"))
			var amt := float(h.get("dmg", 30.0))
			var hp_d: Vector3 = h.get("pos", global_position)
			avg_pos_d += hp_d
			avg_dir_d += (h.get("dir", Vector3.FORWARD) as Vector3).normalized()
			total_d += amt
			if not zone_pos_d.has(hz):
				zone_pos_d[hz] = hp_d
			if hz == "HEAD":
				any_hs_d = true
				primary_z_d = "HEAD"
				head_dmg += amt
			elif hz == "ARM_L":
				l_arm_dmg += amt
			elif hz == "ARM_R":
				r_arm_dmg += amt
			elif hz == "LEG_L":
				left_leg_dmg += amt
			elif hz == "LEG_R":
				right_leg_dmg += amt
		avg_pos_d /= float(hits.size())
		var hd_d := (avg_dir_d / float(hits.size())).normalized()
		if hd_d.length_squared() < 0.01:
			hd_d = Vector3.FORWARD

		# Post-mortem dismemberment across ALL hit zones in the blast (handles multi-pellet shotguns!)
		for hz_k in zone_pos_d.keys():
			var hz_s := str(hz_k)
			var z_pt: Vector3 = zone_pos_d[hz_k]
			if hz_s == "HEAD" and not dismembered.has("HEAD") and (head_dmg >= 32.0 or weapon_idx == 2 or weapon_idx == 9 or weapon_idx == 11):
				did_dismember_d = _dismember_zone("HEAD", z_pt, hd_d) or did_dismember_d
			elif hz_s == "ARM_L" and not dismembered.has("ARM_L") and l_arm_dmg >= 38.0:
				did_dismember_d = _dismember_zone("ARM_L", z_pt, hd_d) or did_dismember_d
			elif hz_s == "ARM_R" and not dismembered.has("ARM_R") and r_arm_dmg >= 38.0:
				did_dismember_d = _dismember_zone("ARM_R", z_pt, hd_d) or did_dismember_d
			elif hz_s == "LEG_L" and not dismembered.has("LEG_L") and left_leg_dmg >= 42.0:
				did_dismember_d = _dismember_zone("LEG_L", z_pt, hd_d) or did_dismember_d
			elif hz_s == "LEG_R" and not dismembered.has("LEG_R") and right_leg_dmg >= 42.0:
				did_dismember_d = _dismember_zone("LEG_R", z_pt, hd_d) or did_dismember_d

		if not did_dismember_d and VFXManager.instance:
			var b_int := clampf(0.80 + 0.14 * float(hits.size()), 0.80, 1.45)
			VFXManager.instance.spawn_blood_impact(avg_pos_d, hd_d, b_int, any_hs_d, true)

		# Kick active ragdoll bone physically so shooting dying/ragdolling bodies jolts them!
		if _ragdoll_active:
			var pb := _pb_for_zone(primary_z_d)
			if is_instance_valid(pb):
				var imp := (24.0 if (weapon_idx == 2 or weapon_idx == 6 or weapon_idx == 7 or weapon_idx == 9 or weapon_idx == 11 or weapon_idx == 13 or weapon_idx == 14) else 11.0) * clampf(total_d / 35.0, 0.7, 2.2)
				pb.apply_central_impulse(hd_d * imp + Vector3(0.0, 2.2, 0.0))
				_ragdoll_settle_timer = 0.0
		elif skeleton:
			# Frozen corpse: bounded bone twitch around _frozen_rest_rot (never twists unboundedly!)
			var tb := head_bone if primary_z_d == "HEAD" else (l_arm_bone if primary_z_d == "ARM_L" else (r_arm_bone if primary_z_d == "ARM_R" else (l_upleg_bone if primary_z_d == "LEG_L" else (r_upleg_bone if primary_z_d == "LEG_R" else spine2_bone))))
			if tb >= 0 and not (primary_z_d == "HEAD" and dismembered.has("HEAD")):
				var base_r: Quaternion = _frozen_rest_rot.get(tb, skeleton.get_bone_pose_rotation(tb))
				var twitch := Quaternion(Vector3.RIGHT, randf_range(-0.18, 0.18)) * Quaternion(Vector3.UP, randf_range(-0.14, 0.14))
				skeleton.set_bone_pose_rotation(tb, twitch * base_r)
				_apply_dismembered_local_scales()

		return {"headshot": any_hs_d, "killed": false, "corpse_hit": true, "dismembered": did_dismember_d, "zone": primary_z_d}

	var any_hs := false
	var total_dmg := 0.0
	var raw_dmg := 0.0 # before armour and zone multipliers: the weight of the blow itself
	var primary_zone := str(hits[0].get("zone", "CHEST"))
	var avg_pos := Vector3.ZERO
	var avg_dir := Vector3.ZERO
	var min_dist := 99.0
	var rig_basis := global_transform.basis
	var inv_rig := rig_basis.inverse()
	var zone_pos: Dictionary = {}
	var armor_block := false
	var sever := float((hits[0] as Dictionary).get("sever", 1.0))
	var tank_hits := 0
	var tank_pos := Vector3.ZERO
	var wp_hits := 0
	var wp_pos := Vector3.ZERO
	var siege_brace := false
	var butcher_deflect := false
	var deflect_pos := Vector3.ZERO
	var helmet_hit := false
	var helmet_broken := false
	var helmet_pos := Vector3.ZERO
	var helmet_dir := Vector3.FORWARD
	var shield_hit := false
	var shield_pos := Vector3.ZERO
	var shield_dir := Vector3.FORWARD
	var blasted := _death_hurl_kind == "blast" and Time.get_ticks_msec() - _death_hurl_msec <= 80
	var ap_hit := _is_ap_shot(hits[0] as Dictionary, weapon_idx)
	var shield_bypass: bool = blasted or (weapon_idx == 15 and target != null and is_instance_valid(target) and target.has_method("has_attachment") and target.has_attachment(15, "explosive_bolts"))

	for h_raw in hits:
		var h: Dictionary = h_raw
		var hz := str(h.get("zone", "CHEST"))
		var amt := float(h.get("dmg", 30.0))
		var hpos: Vector3 = h.get("pos", face_focus_position())
		var hdir: Vector3 = h.get("dir", -rig_basis.z)
		var hdist := float(h.get("dist", 6.0))
		min_dist = minf(min_dist, hdist)
		avg_pos += hpos
		avg_dir += hdir.normalized()
		raw_dmg += amt
		if not zone_pos.has(hz):
			zone_pos[hz] = hpos

		var zone_mult := 1.0
		var poise_mult := 1.0
		# Riot shield: frontal torso / arm hits ring off the ballistic plate (no health damage) unless an explosion,
		# an explosive bolt or a shock has it open. Legs stay exposed below it.
		if variant == Variant.SHIELD_TROOPER and (hz == "CHEST" or hz == "ARM_L" or hz == "ARM_R") and _shield_blocks(hdir):
			if shield_bypass:
				_shield_hp -= amt * 2.4 # the blast wraps round / shatters the plate and still reaches the body
			else:
				_shield_hp -= amt * (1.4 if ap_hit else 1.0) * (1.6 if weapon_idx == 3 else 1.0)
				shield_hit = true
				shield_pos = hpos
				shield_dir = hdir
				poise += amt * 0.12
				continue
		match hz:
			"HEAD":
				if _helmet_hp > 0.0:
					# Helmet: only 0.22x bleeds through until it is knocked off. AP rounds / Deadshot shred it 40% faster,
					# full-weight melee dents it fast. The shot that breaks it still bleeds through at 0.22x.
					var shred := (1.4 if ap_hit else 1.0) * (1.8 if weapon_idx == 3 else 1.0)
					_helmet_hp -= amt * shred
					armor_block = true
					helmet_hit = true
					helmet_pos = hpos
					helmet_dir = hdir
					zone_mult = 0.22
					poise_mult = 0.9
					if _helmet_hp <= 0.0:
						helmet_broken = true
				else:
					zone_mult = 2.65 * _mastery_hs_k(weapon_idx)
					poise_mult = 2.4
					if boss_archetype == "warden":
						# Juggernaut skull and neck: the bare head is a weak spot, never a two-second melt
						zone_mult = minf(zone_mult, WARDEN_HEADSHOT_CAP)
						poise_mult = 1.2
					any_hs = true
					primary_zone = "HEAD"
					head_dmg += amt
			"CHEST":
				var cm := _chest_armor_mult
				if boss_archetype == "warden" and ap_hit:
					cm = minf(1.0, cm * 1.4) # armour-piercing rounds punch through the riot plate
				zone_mult = 1.0 * cm
				poise_mult = 1.0 * cm
				if cm < 0.7:
					armor_block = true
			"ARM_L", "ARM_R":
				zone_mult = 0.72
				poise_mult = 0.75
			"LEG_L", "LEG_R":
				zone_mult = 0.68
				poise_mult = 1.25
		# Boss weak points: Surgeon serum tanks / Incinerator fuel pack (rear upper torso; AP rounds punch through from the front)
		if _boss_wp_hp > 0.0 and hz != "LEG_L" and hz != "LEG_R" and hz != "HEAD" and BOSS_WP_PARTS.has(boss_archetype):
			if _is_boss_wp_hit(hpos, hdir):
				zone_mult = 1.75
				poise_mult = 1.3
				_boss_wp_hp -= amt * (1.3 if ap_hit else 1.0)
				wp_hits += 1
				wp_pos = hpos
			elif ap_hit and hz == "CHEST":
				_boss_wp_hp -= amt * 0.45
				wp_hits += 1
				wp_pos = hpos
		# Locational armour / weak points of the heavy variants
		if variant == Variant.SIEGE_BRUTE and _back_tank_hp > 0.0 and (hz == "CHEST" or hz == "ARM_L" or hz == "ARM_R") and _is_back_tank_hit(hpos, hdir):
			# Pressurised back tank: 2.2x, straight through the boiler armour
			zone_mult = 2.2
			poise_mult = 1.4
			_back_tank_hp -= amt
			tank_hits += 1
			tank_pos = hpos
		elif variant == Variant.SIEGE_BRUTE and (hz == "CHEST" or hz == "HEAD"):
			siege_brace = true
			armor_block = true
		elif variant == Variant.BUTCHER:
			if (hz == "ARM_L" or hz == "ARM_R" or hz == "CHEST") and _pauldron_hit(hpos):
				# Bolted hook pauldron: the round skips off steel
				zone_mult *= 0.35
				poise_mult *= 0.5
				armor_block = true
				butcher_deflect = true
				deflect_pos = hpos
			elif hz == "HEAD" and _kneel_stun_timer > 0.0:
				zone_mult *= 1.35 # knelt, head hanging low: a brutal opening
			elif hz == "LEG_L" or hz == "LEG_R":
				_kneel_leg_accum += amt

		var fd := amt * zone_mult * (1.45 if _boss_vuln_t > 0.0 else 1.0)
		total_dmg += fd
		health -= fd
		poise += amt * poise_mult

		if hz == "LEG_L":
			left_leg_dmg += amt
			if amt >= 10.0 or left_leg_dmg >= max_health * 0.28:
				crippled_side = -1 # lamed for a few seconds; permanent once the leg is badly torn up
				_cripple_timer = maxf(_cripple_timer, 2.4)
		elif hz == "LEG_R":
			right_leg_dmg += amt
			if amt >= 10.0 or right_leg_dmg >= max_health * 0.28:
				crippled_side = 1
				_cripple_timer = maxf(_cripple_timer, 2.4)
		elif hz == "ARM_L":
			l_arm_dmg += amt
			if not dismembered.has("ARM_R"):
				disabled_arm_side = -1; disabled_arm_timer = 0.65
		elif hz == "ARM_R":
			r_arm_dmg += amt
			if not dismembered.has("ARM_L"):
				disabled_arm_side = 1; disabled_arm_timer = 0.65

	avg_pos /= float(hits.size())
	var hd_world := (avg_dir / float(hits.size())).normalized()
	if hd_world.length_squared() < 0.01:
		hd_world = -rig_basis.z
	# One leg "hit" per shot / blast, however many pellets landed
	if zone_pos.has("LEG_L"):
		_leg_hits_l += 1
	if zone_pos.has("LEG_R"):
		_leg_hits_r += 1
	if variant == Variant.SHIELD_TROOPER and (zone_pos.has("LEG_L") or zone_pos.has("LEG_R")) and not _shield_broken:
		_shield_open_t = maxf(_shield_open_t, 0.95) # shot in the shins: the shield dips and the torso opens up
		poise += 22.0
	if helmet_hit and VFXManager.instance:
		VFXManager.instance.spawn_parry_sparks(helmet_pos, (-hd_world + Vector3.UP * 0.5).normalized())
	if helmet_broken:
		_knock_off_helmet(helmet_pos, helmet_dir)
	if shield_hit:
		_on_shield_hit(shield_pos, shield_dir)
	if variant == Variant.SHIELD_TROOPER and not _shield_broken and _shield_hp <= 0.0:
		_shatter_shield(shield_dir if shield_hit else hd_world)
	var hd_char := (inv_rig * hd_world).normalized()
	_react_local = hd_char
	if armor_block and not shield_hit and not helmet_broken and impact_audio and _sfx_armor and not impact_audio.playing:
		impact_audio.stream = _sfx_armor
		impact_audio.pitch_scale = randf_range(0.66, 0.80) if variant == Variant.SIEGE_BRUTE else randf_range(0.9, 1.15)
		impact_audio.volume_db = -1.0
		impact_audio.play()
	var bend_axis := Vector3.UP.cross(hd_char)
	if bend_axis.length_squared() < 0.002:
		bend_axis = Vector3.RIGHT
	bend_axis = bend_axis.normalized()

	# Weapon-weighted dismemberment & genuine leg-crippling (bow pins without popping heads on weak shots; leg hits cripple instead of instant-killing at 48 dmg!)
	var is_shotgun := (weapon_idx == 2 or weapon_idx == 9 or weapon_idx == 11)
	var is_heavy_melee := (weapon_idx == 3)
	var is_bow := (weapon_idx == 4)
	var head_thresh := 125.0 if is_bow else (44.0 if (is_shotgun and min_dist < 6.5) else 62.0)
	if is_heavy_melee:
		# Edged weapons take heads off; blunt ones only crush a skull on the killing blow
		head_thresh = 62.0 / maxf(sever, 0.05)
	var limb_thresh := 42.0 if (is_shotgun and min_dist < 6.5) else ((58.0 / maxf(sever, 0.05)) if is_heavy_melee else 78.0)
	var did_dismember := false
	# Bosses and heavy elites are never decapitated (or, for bosses, disarmed) by an accumulated-damage threshold while
	# they still have health: head_dmg / arm damage pile up over a long fight and one charged axe blow would end a
	# 3,400 HP boss at 98%. Their head comes off only on the genuinely lethal blow.
	var dism_guard := is_boss or _is_heavy()
	var limb_guard := is_boss and health > 0.0
	for hz_k in zone_pos.keys():
		var hz_s := str(hz_k)
		var z_pt: Vector3 = zone_pos[hz_k]
		if hz_s == "HEAD" and not dismembered.has("HEAD") and ((health <= 0.0 and not is_bow) or (head_dmg >= head_thresh and not dism_guard)):
			did_dismember = _dismember_zone("HEAD", z_pt, hd_world) or did_dismember
			health = 0.0
		elif limb_guard and (hz_s == "ARM_L" or hz_s == "ARM_R" or hz_s == "LEG_L" or hz_s == "LEG_R"):
			pass
		elif hz_s == "ARM_L" and not dismembered.has("ARM_L") and l_arm_dmg >= limb_thresh:
			did_dismember = _dismember_zone("ARM_L", z_pt, hd_world) or did_dismember
			poise = poise_max
		elif hz_s == "ARM_R" and not dismembered.has("ARM_R") and r_arm_dmg >= limb_thresh:
			did_dismember = _dismember_zone("ARM_R", z_pt, hd_world) or did_dismember
			poise = poise_max
		elif hz_s == "LEG_L" and not dismembered.has("LEG_L") and left_leg_dmg >= limb_thresh and _leg_sever_ok(left_leg_dmg, _leg_hits_l, is_shotgun and min_dist < 3.5, blasted, is_heavy_melee and sever >= 1.4):
			did_dismember = _dismember_zone("LEG_L", z_pt, hd_world) or did_dismember
			crippled_side = -1
			if health > 0.0:
				enter_crawler()
		elif hz_s == "LEG_R" and not dismembered.has("LEG_R") and right_leg_dmg >= limb_thresh and _leg_sever_ok(right_leg_dmg, _leg_hits_r, is_shotgun and min_dist < 3.5, blasted, is_heavy_melee and sever >= 1.4):
			did_dismember = _dismember_zone("LEG_R", z_pt, hd_world) or did_dismember
			crippled_side = 1
			if health > 0.0:
				enter_crawler()
	if not is_crawler and health > 0.0 and ((left_leg_dmg >= max_health * 0.48 and _leg_hits_l >= 2) or (right_leg_dmg >= max_health * 0.48 and _leg_hits_r >= 2)):
		enter_crawler()
	if dismembered.has("ARM_L") and dismembered.has("ARM_R") and not is_boss:
		health = 0.0

	var imp_allow := clampf(1.35 - _pellet_impulse_accum, 0.25, 1.0)
	_pellet_impulse_accum += 0.45
	var k := _impulse_scale * imp_allow * clampf(1.0 + 0.14 * float(hits.size() - 1), 1.0, 1.65)
	if siege_brace and tank_hits == 0:
		k *= 0.45 # braced in the boiler plate: a stiff upright flinch instead of a fleshy reel
		_armor_flinch = 1.0
	if butcher_deflect:
		k *= 0.6

	# How heavy the blow was, from the raw damage of everything that landed in this call: a pistol or rifle round is a
	# sharp jab, a pattern of buckshot, a magnum, a bolt-action round or a swung axe is a sledgehammer
	var heavy_k := clampf((raw_dmg - 18.0) / 100.0, 0.18, 1.0)
	if weapon_idx == 3:
		heavy_k = maxf(heavy_k, 0.80 if _death_hurl_kind == "heavy_melee" else 0.45)
	# 0 at the sternum .. 1 at the hips: a low torso hit folds the body, a high one slams it back
	var low_k := 0.0
	if skeleton and spine2_bone >= 0 and hips_bone >= 0 and primary_zone == "CHEST":
		var y_hi := _bone_w(spine2_bone).y
		var y_lo := _bone_w(hips_bone).y
		low_k = clampf((y_hi - avg_pos.y) / maxf(y_hi - y_lo, 0.05), 0.0, 1.0)
	# How much of it doubles the body over the wound: low and heavy, taken from the front (or the flank)
	var gut_k := clampf(low_k * (0.35 + 0.65 * heavy_k), 0.0, 1.0) * clampf((0.15 - hd_char.z) / 0.5, 0.0, 1.0)
	if sk_mod and sk_mod is ZombieSkeletonModifier:
		var sm := sk_mod as ZombieSkeletonModifier
		var offset_right := (inv_rig * (avg_pos - face_focus_position())).x
		# -1..1 lateral side of the impact (body-local +x, the same side as ARM_L), for twist / shoulder punch direction
		var side_k := clampf(offset_right / 0.20, -1.0, 1.0)
		sm.hit_react(primary_zone, hd_char, side_k, k, heavy_k, low_k)
	_hit_stumble(hd_world, k, heavy_k, primary_zone, weapon_idx)
	if variant == Variant.HELLHOUND:
		# rigid-bodied: the whole trunk is knocked round away from the round and the head thrown with it
		_hound_flinch_v += Vector3(-hd_char.z * 3.0, -hd_char.x * 7.5, hd_char.x * 5.0) * (k * (0.6 + 0.8 * heavy_k))

	if sk_mod and sk_mod is ZombieSkeletonModifier:
		var smh := sk_mod as ZombieSkeletonModifier
		if butcher_deflect:
			# Stiff armoured recoil: the shoulder snaps back, the torso barely gives
			var side_f := 1.0 if (inv_rig * (deflect_pos - global_position)).x > 0.0 else -1.0
			smh.add_spring_impulse(l_shoulder_bone if side_f > 0.0 else r_shoulder_bone, Vector3(-6.0, 0.0, 4.0 * side_f))
			smh.add_spring_impulse(spine2_bone, Vector3(-2.5, -3.0 * side_f, 0.0))
		elif variant == Variant.BUTCHER and primary_zone == "CHEST" and total_dmg >= 40.0:
			smh.add_spring_impulse(spine2_bone, bend_axis * 9.0)
			smh.add_spring_impulse(spine1_bone, bend_axis * 5.0)
			smh.add_pelvis_drop(-1.4)
	if butcher_deflect and VFXManager.instance:
		VFXManager.instance.spawn_parry_sparks(deflect_pos, (-hd_world + Vector3.UP * 0.4).normalized())
	if wp_hits > 0:
		_on_boss_wp_hit(wp_pos, hd_world)
	if tank_hits > 0:
		if VFXManager.instance:
			VFXManager.instance.spawn_parry_sparks(tank_pos, (-hd_world + Vector3.UP * 0.5).normalized())
			VFXManager.instance.spawn_tinted_mist(tank_pos, (-hd_world + Vector3.UP).normalized(), Color(0.92, 0.92, 0.90, 0.6), 0.9)
		if impact_audio and _sfx_siege_vent:
			impact_audio.stream = _sfx_siege_vent
			impact_audio.pitch_scale = randf_range(1.6, 1.9)
			impact_audio.volume_db = -4.0
			impact_audio.play()
		if target and is_instance_valid(target) and target.has_signal("score_event") and _back_tank_hp > 0.0:
			target.emit_signal("score_event", "WEAK SPOT", 10)
	# ONE aggregated pooled blood spray burst per hit zombie per blast (skip duplicate if dismember burst already fired)
	if not did_dismember and VFXManager.instance:
		var b_int := clampf(0.85 + 0.16 * float(hits.size()), 0.85, 1.55)
		VFXManager.instance.spawn_blood_impact(avg_pos, hd_world, b_int, any_hs, min_dist < 5.5)

	if health <= 0.0:
		var was_on_fire := burn_timer > 0.05
		var was_shocked := shock_timer > 0.05
		var blast_kill := _death_hurl_kind == "blast" and Time.get_ticks_msec() - _death_hurl_msec <= 80
		death_cause = "explosion" if blast_kill else ("melee" if weapon_idx == 3 else "gunshot")
		dead = true
		_drop_grab()
		state = State.DEAD
		burn_timer = 0.0
		_release_token()
		if was_on_fire:
			_corpse_smolder_timer = _smolder_len()
			_apply_burn_char(maxf(_burn_char, 0.78))
		else:
			_set_burn_fx_visible(false)
		if _status_light and is_instance_valid(_status_light):
			_status_light.visible = false
		if variant == Variant.EXPLODER:
			_detonate_exploder(any_hs and not zone_pos.has("CHEST"))
		_death_extras()
		if growl_player and _death_stream and variant != Variant.HELLHOUND:
			growl_player.stream = _death_stream
			growl_player.pitch_scale = randf_range(0.90, 1.08)
			growl_player.volume_db = -1.5
			growl_player.play()
		if not was_shocked and _should_defer_ragdoll():
			# WebGL2 crowd kill: a third+ ragdoll in one frame waits for the next physics frame
			var cause := _death_hurl_kind if Time.get_ticks_msec() - _death_hurl_msec <= 80 else ""
			get_tree().physics_frame.connect(_enter_ragdoll_deferred.bind(hd_world, total_dmg, primary_zone, min_dist, weapon_idx, cause, _death_hurl), CONNECT_ONE_SHOT)
		else:
			_enter_ragdoll(hd_world, total_dmg, primary_zone, min_dist, weapon_idx)
		if was_shocked:
			_shock_death_finisher()
		_register_corpse(self)
		emit_signal("died", self, any_hs)
		return {"headshot": any_hs, "killed": true, "corpse_hit": false, "dismembered": did_dismember, "zone": primary_zone, "armor_block": false,
			"helmet_hit": helmet_hit, "helmet_broken": helmet_broken, "shield_hit": shield_hit}

	if variant == Variant.SPITTER and state == State.SPECIAL and _special == "spit" and (any_hs or total_dmg >= 22.0):
		_interrupt_spit(hd_world)
	if variant == Variant.SIEGE_BRUTE and tank_hits > 0 and _back_tank_hp <= 0.0 and _vent_timer <= 0.0 and not _tank_blown:
		_rupture_tank()
	if wp_hits > 0 and _boss_wp_hp <= 0.0 and not boss_wp_broken:
		_rupture_boss_wp()
		return {"headshot": any_hs, "killed": false, "corpse_hit": false, "dismembered": did_dismember, "zone": primary_zone, "armor_block": false,
			"helmet_hit": helmet_hit, "helmet_broken": helmet_broken, "shield_hit": shield_hit, "weak_point_broken": true}
	if variant == Variant.BUTCHER and _kneel_leg_accum >= 75.0:
		_kneel_leg_accum = 0.0
		if _start_kneel() and target and is_instance_valid(target) and target.has_signal("score_event"):
			target.emit_signal("score_event", "KNEE DROP", 30)
	var runner_tripped: bool = ((variant == Variant.RUNNER or variant == Variant.SCREAMER) and primary_zone.begins_with("LEG") and state == State.CHASE and poise > 18.0)
	# A leap shot out of the air is a knockdown; a charging bruiser shrugs off anything but a poise break
	if state == State.LEAP and (any_hs or poise >= poise_max * 0.5):
		floor_snap_length = 0.1
		velocity = Vector3(0.0, minf(velocity.y, 0.0), 0.0)
		state = State.CHASE
		enter_knockdown(hd_world)
	elif (any_hs or poise >= poise_max or runner_tripped) and poise_immunity <= 0.0 and state != State.KNOCKDOWN and not (state == State.CHARGE and poise < poise_max):
		poise = 0.0
		poise_immunity = 0.60
		_drop_grab()
		_release_token()
		var heavy_break := weapon_idx == 3 or weapon_idx == 2 or weapon_idx == 9 or weapon_idx == 11
		var shock_lock_left := state_timer if (shock_timer > 0.0 and state == State.STAGGER) else 0.0
		state = State.TRIPPED if runner_tripped else State.STAGGER
		state_timer = 0.65 if runner_tripped else (0.34 if any_hs else (0.42 if heavy_break else 0.24))
		# A gut blow doubles it over instead of throwing it back (see the STAGGER lean and the modifier's reel)
		_reel_gut = 0.0 if (runner_tripped or any_hs or shock_timer > 0.0) else gut_k
		if _reel_gut > 0.3 and heavy_break:
			state_timer = maxf(state_timer, 0.42 + 0.12 * _reel_gut) # folded round the wound for a moment longer
		if not runner_tripped:
			state_timer = maxf(state_timer, shock_lock_left) # a flinch never cuts an electrocution lock short

	velocity += hd_world * ((3.0 if any_hs else 1.5) * _impulse_scale)
	if variant == Variant.HELLHOUND and pain_sfx_cd <= 0.0 and (_sfx_dog_snarl or _sfx_dog_bark):
		pain_sfx_cd = 0.45
		_play_voice(_sfx_dog_snarl if _sfx_dog_snarl else _sfx_dog_bark, randf_range(1.15, 1.35), -1.0) # pained yelp-snarl
	elif pain_sfx_cd <= 0.0 and growl_player and not _pain_streams.is_empty():
		pain_sfx_cd = 0.38
		growl_player.stream = _pain_streams[randi() % _pain_streams.size()]
		growl_player.pitch_scale = randf_range(0.90, 1.14)
		growl_player.volume_db = -2.5
		growl_player.play()
	return {"headshot": any_hs, "killed": false, "corpse_hit": false, "dismembered": did_dismember, "zone": primary_zone, "armor_block": armor_block,
		"helmet_hit": helmet_hit, "helmet_broken": helmet_broken, "shield_hit": shield_hit}


func take_damage(amount: float, hit_pos: Vector3, hit_dir: Vector3, hit_info = "CHEST") -> bool:
	var hit_zone := "CHEST"
	if hit_info is bool:
		hit_zone = "HEAD" if hit_info else "CHEST"
	else:
		hit_zone = str(hit_info)
	var dist := global_position.distance_to(target.global_position) if (target and is_instance_valid(target)) else 5.0
	var res := apply_shot([{"zone": hit_zone, "pos": hit_pos, "dir": hit_dir, "dmg": amount, "dist": dist}], 0)
	return bool(res.get("killed", false))


static func _register_corpse(z: ZombieAI) -> void:
	_corpses.append(z)
	_trim_corpse_budget()


static func _trim_corpse_budget() -> void:
	var corpse_cap := AutoGraphics.cap(MAX_CORPSES, AutoGraphics.corpse_scale, 4)
	while _corpses.size() > corpse_cap:
		var oldest: ZombieAI
		for corpse in _corpses:
			if corpse.death_settled:
				oldest = corpse
				break
		if oldest == null:
			break
		_corpses.erase(oldest)
		oldest.queue_free()


# ---------------------------------------------------------------------------------------------------------------------
# Variant kits, armour, special attacks, knockdowns and navigation
# ---------------------------------------------------------------------------------------------------------------------

## Each variant lists one or more Blender kits (all authored on the same rest-pose body).
const KIT_PATHS := {
	# The basic infected's own kit. Optional like every other: a missing GLB leaves the bare body (_attach_kit_scene).
	Variant.ASYLUM_PATIENT: ["res://assets/models/zombie_kit_patient.glb"],
	Variant.SPITTER: ["res://assets/models/zombie_kit_spitter.glb", "res://assets/models/zombie_kit_spitter_hazmat.glb"],
	Variant.SCREAMER: ["res://assets/models/zombie_kit_screamer.glb"],
	Variant.BRUISER: ["res://assets/models/zombie_kit_riot.glb"],
	Variant.EXPLODER: ["res://assets/models/zombie_kit_bloater.glb"],
	Variant.RUNNER: ["res://assets/models/zombie_kit_runner.glb"],
	Variant.BUTCHER: ["res://assets/models/zombie_kit_butcher.glb"],
	Variant.SIEGE_BRUTE: ["res://assets/models/zombie_kit_siege.glb"],
	Variant.SHIELD_TROOPER: ["res://assets/models/zombie_kit_shield.glb"],
}
const VARIANT_LABELS := {
	Variant.TACTICAL_SOLDIER: "SOLDIER", Variant.ASYLUM_PATIENT: "PATIENT", Variant.RUNNER: "RUNNER",
	Variant.BRUISER: "RIOT BRUISER", Variant.EXPLODER: "BLOATER", Variant.SPITTER: "SPITTER", Variant.SCREAMER: "SCREAMER",
	Variant.BUTCHER: "THE BUTCHER", Variant.SIEGE_BRUTE: "SIEGE BRUTE",
	Variant.SHIELD_TROOPER: "RIOT SHIELD", Variant.HELLHOUND: "HELLHOUND",
}
const SPIT_WINDUP := 1.15 # 0.00-0.88 charge, 0.88-1.00 whip-forward release

static var _kit_cache: Dictionary = {} # kit path -> PackedScene
static var _sfx_spit_charge: AudioStream = null
static var _sfx_butcher_roar: AudioStream = null
static var _sfx_butcher_cleave: AudioStream = null
static var _sfx_siege_stomp: AudioStream = null
static var _sfx_siege_vent: AudioStream = null
static var _sfx_spit: AudioStream = null
static var _sfx_scream: AudioStream = null
static var _sfx_grab: AudioStream = null
static var _sfx_pounce: AudioStream = null
static var _sfx_armor: AudioStream = null
static var _sfx_visor: AudioStream = null
static var _sfx_helmet_break: AudioStream = null
static var _sfx_shield_clang: AudioStream = null
static var _sfx_dog_bark: AudioStream = null
static var _sfx_dog_snarl: AudioStream = null
static var _sfx_stalker_roar: AudioStream = null
static var _sfx_runner_shrieks: Array[AudioStream] = []
static var _sfx_runner_pant: AudioStream = null
static var _runner_pant_voices: int = 0 # live Runner breath emitters (bounded: 3 desktop / 2 web)
static var _extra_audio_loaded: bool = false


static func _ensure_extra_audio() -> void:
	if _extra_audio_loaded:
		return
	_extra_audio_loaded = true
	for pair in [["spitter_charge", "c"], ["butcher_roar", "r"], ["butcher_cleave", "k"], ["siege_stomp", "s"], ["siege_vent", "v"]]:
		var pth := "res://assets/audio/%s.wav" % pair[0]
		if ResourceLoader.exists(pth):
			match str(pair[1]):
				"c": _sfx_spit_charge = load(pth)
				"r": _sfx_butcher_roar = load(pth)
				"k": _sfx_butcher_cleave = load(pth)
				"s": _sfx_siege_stomp = load(pth)
				"v": _sfx_siege_vent = load(pth)
	var spec := {"zombie_spit": "_sfx_spit", "zombie_scream": "_sfx_scream", "zombie_grab": "_sfx_grab", "zombie_pounce": "_sfx_pounce", "armor_clank": "_sfx_armor", "visor_break": "_sfx_visor"}
	for k: String in spec.keys():
		var p := "res://assets/audio/%s.wav" % k
		if ResourceLoader.exists(p):
			match str(spec[k]):
				"_sfx_spit": _sfx_spit = load(p)
				"_sfx_scream": _sfx_scream = load(p)
				"_sfx_grab": _sfx_grab = load(p)
				"_sfx_pounce": _sfx_pounce = load(p)
				"_sfx_armor": _sfx_armor = load(p)
				"_sfx_visor": _sfx_visor = load(p)
	# New enemy roster audio (ElevenLabs batch). Every clip is optional: each falls back to an existing sound.
	_sfx_helmet_break = _load_first(["res://assets/audio/helmet_break.wav", "res://assets/audio/visor_break.wav", "res://assets/audio/armor_clank.wav"])
	_sfx_shield_clang = _load_first(["res://assets/audio/shield_clang.wav", "res://assets/audio/melee_parry_clang.wav", "res://assets/audio/armor_clank.wav"])
	_sfx_dog_bark = _load_first(["res://assets/audio/dog_bark.wav"])
	_sfx_dog_snarl = _load_first(["res://assets/audio/dog_snarl.wav"])
	_sfx_stalker_roar = _load_first(["res://assets/audio/boss_stalker_roar.wav"])
	# The Runner's own voice. Both are optional: without the shrieks it keeps the stock scream / snarl, without the
	# pant it simply runs without one.
	for shriek_path: String in ["res://assets/audio/runner_shriek_a.wav", "res://assets/audio/runner_shriek_b.wav"]:
		var shriek := _load_first([shriek_path])
		if shriek != null:
			_sfx_runner_shrieks.append(shriek)
	_sfx_runner_pant = _load_first(["res://assets/audio/runner_pant.wav"])


static func _load_first(paths: Array) -> AudioStream:
	for p in paths:
		if ResourceLoader.exists(str(p)):
			var st := load(str(p)) as AudioStream
			if st:
				return st
	return null


static func preload_kits() -> void:
	_ensure_extra_audio()
	for v in KIT_PATHS.keys():
		for kp_raw in KIT_PATHS[v]:
			var kp := str(kp_raw)
			if not _kit_cache.has(kp) and ResourceLoader.exists(kp):
				_kit_cache[kp] = load(kp)
	for kp2 in [RAVAGER_KIT_PATH, HOUND_MODEL_PATH, SURGEON_KIT_PATH, INCINERATOR_KIT_PATH]:
		if not _kit_cache.has(kp2) and ResourceLoader.exists(kp2):
			_kit_cache[kp2] = load(kp2)


## Asset paths a variant pulls in on its first spawn (kits / hound model), for staged prewarming.
static func variant_asset_paths(v: int) -> Array[String]:
	var out: Array[String] = []
	for kp in KIT_PATHS.get(v, []):
		out.append(str(kp))
	if v == Variant.HELLHOUND:
		out.append(HOUND_MODEL_PATH)
	return out


## Loads one kit / model into the kit cache (no-op when already cached). Returns true if it did any work.
static func prewarm_asset(path: String) -> bool:
	if _kit_cache.has(path) or not ResourceLoader.exists(path):
		return false
	_kit_cache[path] = load(path)
	return true


func variant_label() -> String:
	if is_boss:
		return str(BOSS_NAMES.get(boss_archetype, "WARDEN JUGGERNAUT"))
	if high_value_target:
		return "ALPHA INFECTED"
	return str(VARIANT_LABELS.get(variant, "INFECTED"))


const BOSS_NAMES := {"warden": "WARDEN JUGGERNAUT", "ravager": "THE RAVAGER", "surgeon": "THE SURGEON", "incinerator": "INCINERATOR X-09"}
const BOSS_SUBTITLES := {"warden": "ASYLUM ENFORCER", "ravager": "APEX BONE PREDATOR", "surgeon": "PATIENT ZERO BIO-ARCHITECT",
	"incinerator": "HAZMAT SCORCHER JUGGERNAUT"}
const BOSS_WP_LABELS := {"surgeon": "SERUM TANKS", "incinerator": "FUEL BACKPACK"}
const BOSS_WP_PARTS := {"surgeon": "Spine2__SerumTanks", "incinerator": "Spine2__FuelBackpack"}
const SURGEON_KIT_PATH := "res://assets/models/zombie_kit_surgeon.glb"
const INCINERATOR_KIT_PATH := "res://assets/models/zombie_kit_incinerator.glb"


func boss_subtitle() -> String:
	return str(BOSS_SUBTITLES.get(boss_archetype, ""))


## Weak-point HUD readout: -1 when this boss has none (or it is not a boss), else remaining fraction 0..1.
func boss_weakpoint_frac() -> float:
	if not is_boss or _boss_wp_max <= 0.0:
		return -1.0
	return clampf(_boss_wp_hp / _boss_wp_max, 0.0, 1.0)


func boss_weakpoint_label() -> String:
	return str(BOSS_WP_LABELS.get(boss_archetype, "")) if (is_boss and _boss_wp_max > 0.0) else ""


# ---------------------------------------------------------------------------------------------------------------------
# Warden Juggernaut boss
# ---------------------------------------------------------------------------------------------------------------------

## Strobe mount on the upper-left chest strap: offsets (metres, rest-pose skeleton space) from the spine2 joint.
const BOSS_STROBE_UP := 0.13
const BOSS_STROBE_SIDE := 0.11
const BOSS_STROBE_SINK := 0.004 # how far the strobe base presses into the strap so it never floats
## Warden Juggernaut durability: melee damage / poise taken, the bare-head multiplier cap (vs 2.65x on regular zombies)
## and the cracked riot plate's soak once phase 2 starts.
const WARDEN_MELEE_DMG_K := 0.55
const WARDEN_MELEE_POISE_K := 0.45
const WARDEN_HEADSHOT_CAP := 1.55
const WARDEN_PHASE2_ARMOR := 0.72
## Every boss: the most one melee blow may take off, as a fraction of max health (>= 8 heavy blows to kill)
const BOSS_MELEE_HIT_CAP := 0.12

## Turns this zombie into the Warden Juggernaut. Safe to call before or after the node enters the tree:
## if the body is not built yet the call re-runs once _ready() has finished.
func make_boss_warden() -> void:
	is_boss = true
	if rig_root == null:
		if not ready.is_connected(make_boss_warden):
			ready.connect(make_boss_warden, CONNECT_ONE_SHOT)
		return
	if boss_archetype == "warden":
		return # already a Warden (the ready-deferred re-run must not stack the poise / damage buffs)
	boss_archetype = "warden"
	rig_root.scale = Vector3.ONE * 1.30 # uniform: ragdoll bodies cannot take a non-uniform scale
	var wk := clampf(_wave_hp_k, 1.0, 2.4)
	max_health = 3400.0 * wk
	health = max_health
	_helmet_hp = 520.0 * sqrt(wk)
	_helmet_max = _helmet_hp
	_helmet_knocked = false
	# Reinforced riot plate: half of every un-armour-piercing body shot is soaked until phase 2 cracks it
	_chest_armor_mult = 0.50
	poise_max *= 1.75
	attack_damage *= 1.15
	kill_points = 650
	_impulse_scale = 0.22
	_build_boss_beacon()


func _build_boss_beacon() -> void:
	if _boss_strobe_mat != null or skeleton == null or spine2_bone < 0:
		return
	var mount_sk := _boss_strobe_mount_rest()
	var ba := BoneAttachment3D.new()
	ba.name = "WardenStrobe"
	ba.bone_name = skeleton.get_bone_name(spine2_bone)
	skeleton.add_child(ba)
	var root := Node3D.new()
	root.name = "StrobeMount"
	root.transform = skeleton.get_bone_global_rest(spine2_bone).affine_inverse() * mount_sk
	ba.add_child(root)

	# Housing: textured dark polymer/gunmetal body (+Y points out of the chest), seated on a strap clip
	var housing_mat := StandardMaterial3D.new()
	housing_mat.albedo_color = Color(0.20, 0.21, 0.21)
	housing_mat.roughness = 0.62
	housing_mat.metallic = 0.25
	for pair in [["albedo_texture", "res://assets/textures/metal_tactical_albedo.jpg"],
			["normal_texture", "res://assets/textures/metal_tactical_normal.jpg"],
			["roughness_texture", "res://assets/textures/metal_tactical_rough.jpg"],
			["ao_texture", "res://assets/textures/metal_tactical_ao.jpg"]]:
		if ResourceLoader.exists(pair[1]):
			housing_mat.set(pair[0], load(pair[1]))
	housing_mat.normal_enabled = housing_mat.normal_texture != null
	housing_mat.ao_enabled = housing_mat.ao_texture != null
	housing_mat.uv1_scale = Vector3(0.35, 0.35, 0.35)

	var clip := MeshInstance3D.new()
	var clip_m := BoxMesh.new()
	clip_m.size = Vector3(0.034, 0.006, 0.052)
	clip_m.material = housing_mat
	clip.mesh = clip_m
	clip.position = Vector3(0.0, 0.003, 0.0)
	root.add_child(clip)

	var body := MeshInstance3D.new()
	var body_m := CylinderMesh.new()
	body_m.top_radius = 0.019
	body_m.bottom_radius = 0.021
	body_m.height = 0.026
	body_m.radial_segments = 24
	body_m.rings = 2
	body_m.material = housing_mat
	body.mesh = body_m
	body.position = Vector3(0.0, 0.006 + 0.013, 0.0)
	root.add_child(body)

	# Crimson dome lens (emissive, strobed in _tick_boss_beacon)
	_boss_strobe_mat = StandardMaterial3D.new()
	_boss_strobe_mat.albedo_color = Color(0.55, 0.03, 0.02)
	_boss_strobe_mat.roughness = 0.18
	_boss_strobe_mat.metallic_specular = 0.6
	_boss_strobe_mat.emission_enabled = true
	_boss_strobe_mat.emission = Color(1.0, 0.06, 0.04)
	_boss_strobe_mat.emission_energy_multiplier = 0.6
	var lens := MeshInstance3D.new()
	var lens_m := SphereMesh.new()
	lens_m.radius = 0.0175
	lens_m.height = 0.0175
	lens_m.is_hemisphere = true
	lens_m.radial_segments = 24
	lens_m.rings = 8
	lens_m.material = _boss_strobe_mat
	lens.mesh = lens_m
	lens.position = Vector3(0.0, 0.006 + 0.026, 0.0)
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(lens)
	for mi in [clip, body, lens]:
		(mi as MeshInstance3D).layers = 8

	# Desktop only: real crimson light spill from the strobe (WebGL2 keeps the emissive lens only)
	if not OS.has_feature("web"):
		_boss_beacon = OmniLight3D.new()
		_boss_beacon.name = "WardenBeacon"
		_boss_beacon.light_color = Color(1.0, 0.07, 0.05)
		_boss_beacon.light_energy = 0.4
		_boss_beacon.omni_range = 4.2
		_boss_beacon.omni_attenuation = 1.6
		_boss_beacon.shadow_enabled = false
		_boss_beacon.light_cull_mask = 0xFFFFD
		_boss_beacon.light_volumetric_fog_energy = 0.35
		_boss_beacon.position = Vector3(0.0, 0.07, 0.0)
		root.add_child(_boss_beacon)


## Rest-pose skeleton-space transform for the strobe base: anchored above/left of spine2 and pushed
## out along the character's forward axis to the outermost body/kit surface found there (+Y = outward).
func _boss_strobe_mount_rest() -> Transform3D:
	var fwd := Vector3(0.0, 0.0, 1.0)
	var up := Vector3.UP
	if rig_root:
		var inv := _accum_local_to(skeleton, rig_root).basis.inverse()
		fwd = (inv * Vector3(0.0, 0.0, 1.0)).normalized()
		up = (inv * Vector3.UP).normalized()
	var side := up.cross(fwd).normalized()
	var anchor := skeleton.get_bone_global_rest(spine2_bone).origin + up * BOSS_STROBE_UP + side * BOSS_STROBE_SIDE
	var depth := -INF
	for mn in skeleton.find_children("*", "MeshInstance3D", true, false):
		var mi := mn as MeshInstance3D
		if not (mi.mesh is ArrayMesh) or mi.mesh.get_surface_count() == 0:
			continue
		var xf := _rest_xf_in_skeleton(mi)
		var aabb := xf * mi.mesh.get_aabb()
		if aabb.grow(0.03).intersects_segment(anchor - fwd * 0.10, anchor + fwd * 0.45) == null:
			continue
		for s in mi.mesh.get_surface_count():
			var verts: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			for v in verts:
				var rel := xf * v - anchor
				var along := rel.dot(fwd)
				if along > depth and (rel - fwd * along).length_squared() < 0.0009:
					depth = along
	if depth == -INF or depth > 0.40:
		depth = 0.14
	var origin := anchor + fwd * (depth - BOSS_STROBE_SINK)
	var y_ax := fwd
	var x_ax := side
	var z_ax := x_ax.cross(y_ax).normalized()
	return Transform3D(Basis(x_ax, y_ax, z_ax), origin)


func _rest_xf_in_skeleton(mi: Node3D) -> Transform3D:
	# Kit parts ride BoneAttachment3Ds (rigid in bone space); everything else is authored in skeleton rest space.
	var cur: Node = mi.get_parent()
	while cur != null and cur != skeleton:
		if cur is BoneAttachment3D:
			var ba := cur as BoneAttachment3D
			var b := skeleton.find_bone(ba.bone_name)
			if b >= 0:
				return skeleton.get_bone_global_rest(b) * _accum_local_to(mi, ba)
		cur = cur.get_parent()
	return _accum_local_to(mi, skeleton)


func _tick_boss_beacon(delta: float) -> void:
	if _boss_strobe_mat == null:
		return
	_boss_pulse_t += delta
	# Double-flash tactical strobe every 1.1 s over a slow crimson breathing glow
	var cyc := fmod(_boss_pulse_t, 1.1)
	var flash := 0.0
	if cyc < 0.07:
		flash = 1.0
	elif cyc > 0.16 and cyc < 0.23:
		flash = 0.85
	var breath := 0.5 + 0.5 * sin(_boss_pulse_t * 2.4)
	var fade := 1.0
	if dead:
		fade = clampf(1.0 - dead_age / 1.2, 0.0, 1.0)
	_boss_strobe_mat.emission_energy_multiplier = (0.5 + 0.6 * breath + 7.5 * flash) * maxf(fade, 0.12)
	if _boss_beacon and is_instance_valid(_boss_beacon):
		_boss_beacon.light_energy = (0.25 + 0.35 * breath + 3.4 * flash) * fade
		_boss_beacon.visible = fade > 0.01


func _bone_for_kit_key(key: String) -> int:
	if skeleton == null:
		return -1
	var want := ("mixamorig_%s_" % key).to_lower()
	for b in skeleton.get_bone_count():
		if skeleton.get_bone_name(b).to_lower().begins_with(want):
			return b
	return -1


func _attach_variant_kit() -> bool:
	# Kit meshes are authored in rest-pose character space and named "<BoneKey>__<Part>"; each is parented rigidly to its bone.
	if skeleton == null or not KIT_PATHS.has(variant):
		return false
	var any := false
	var attach_by_bone := {}
	for kp_raw in KIT_PATHS[variant]:
		if _attach_kit_scene(str(kp_raw), attach_by_bone):
			any = true
	return any


static var _skinned_kit_cache: Dictionary = {} # "kp|variant" -> {skinned_mesh, skin, skinned_names, dynamic}

const _DYNAMIC_KIT_PARTS := {
	"Head__Visor": true, "Head__WelderVisor": true, "Head__Helmet": true,
	"Head__IronCage": true, "Head__BallisticHelmet": true, "Head__WelderMask": true,
	"Head__HazmatHelm": true, "Head__SurgeonVisor": true,
	"Spine2__ChestPlate": true, "Spine2__BoilerArmor": true, "Spine1__BellyGuard": true,
	"Spine2__BackTank": true, "Spine2__TankHarness": true, "Spine2__DorsalSacs": true,
	"Spine2__FuelBackpack": true, "Spine2__TacticalPlate": true, "Spine2__SerumTanks": true,
	"LeftForeArm__RiotShield": true, "RightHand__FlameNozzle": true,
	"RightHand__BoneCleaver": true, "RightHand__SurgicalSaw": true,
	"LeftShoulder__HookPauldron": true, "LeftArm__Pauldron": true, "RightArm__Pauldron": true,
	"Neck__GoitreSac": true, "Neck__GoitreSmall": true,
}

static func _is_dynamic_kit_part(nm: String) -> bool:
	if _DYNAMIC_KIT_PARTS.has(nm):
		return true
	if "Sac" in nm or "Belly" in nm:
		return true
	return nm.ends_with("__Shackle") or nm.ends_with("__BoneScythe") or nm.ends_with("__RavagerCrest") or nm.ends_with("__SpikeRidge")


func _build_skinned_kit_entry(kp: String, packed: PackedScene) -> Dictionary:
	var kit := packed.instantiate() as Node3D
	if kit == null:
		return {"skinned_mesh": null, "skin": null, "skinned_names": [], "dynamic": []}
	var sk_rel := _accum_local_to(skeleton, rig_root)
	var sk_rel_inv := sk_rel.affine_inverse()
	var static_pieces: Array = []
	var dynamic_pieces: Array = []
	for mn in kit.find_children("*", "MeshInstance3D", true, false):
		var mi := mn as MeshInstance3D
		var nm := str(mi.name)
		var sep := nm.find("__")
		if sep <= 0 or mi.mesh == null:
			continue
		var b := _bone_for_kit_key(nm.substr(0, sep))
		if b < 0:
			continue
		var node_xf := kit.transform * _accum_local_to(mi, kit)
		var mats: Array = []
		var sc := mi.mesh.get_surface_count()
		for si in sc:
			mats.append(_tune_kit_material(mi.get_active_material(si)))
		var rec := {"name": nm, "bone": b, "mesh": mi.mesh, "node_xf": node_xf, "mats": mats}
		if _is_dynamic_kit_part(nm):
			dynamic_pieces.append(rec)
		else:
			static_pieces.append(rec)
	kit.free()
	if static_pieces.size() < 2:
		for sp in static_pieces:
			dynamic_pieces.append(sp)
		static_pieces.clear()
	var out_mesh: ArrayMesh = null
	var out_skin: Skin = null
	var skinned_names: Array[String] = []
	if not static_pieces.is_empty():
		out_skin = Skin.new()
		var bone_to_bind: Dictionary = {}
		var buckets: Dictionary = {} # mat_key -> {mat, entries: [{rec, si, bind_idx}]}
		for rec in static_pieces:
			var b: int = int(rec["bone"])
			if not bone_to_bind.has(b):
				var bidx := out_skin.get_bind_count()
				out_skin.add_named_bind(skeleton.get_bone_name(b), skeleton.get_bone_global_rest(b).affine_inverse())
				bone_to_bind[b] = bidx
			var bind_idx: int = int(bone_to_bind[b])
			skinned_names.append(str(rec["name"]))
			var msh := rec["mesh"] as Mesh
			var mats: Array = rec["mats"]
			for si in msh.get_surface_count():
				if msh.surface_get_primitive_type(si) != Mesh.PRIMITIVE_TRIANGLES:
					continue
				var mat: Material = mats[si] if si < mats.size() else null
				var mkey: int = mat.get_instance_id() if mat != null else 0
				if not buckets.has(mkey):
					buckets[mkey] = {"mat": mat, "entries": []}
				(buckets[mkey]["entries"] as Array).append({"rec": rec, "si": si, "bind_idx": bind_idx})
		out_mesh = ArrayMesh.new()
		for mkey in buckets.keys():
			var bucket: Dictionary = buckets[mkey]
			var entries: Array = bucket["entries"]
			var has_nrm := true
			var has_tan := true
			var has_uv := true
			var has_uv2 := true
			var has_col := true
			var src_list: Array = []
			for ent in entries:
				var msh := ent["rec"]["mesh"] as Mesh
				var arr := msh.surface_get_arrays(int(ent["si"]))
				if arr.is_empty() or arr[Mesh.ARRAY_VERTEX] == null or (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
					continue
				src_list.append({"ent": ent, "arr": arr})
				if arr[Mesh.ARRAY_NORMAL] == null or (arr[Mesh.ARRAY_NORMAL] as PackedVector3Array).is_empty(): has_nrm = false
				if arr[Mesh.ARRAY_TANGENT] == null or (arr[Mesh.ARRAY_TANGENT] as PackedFloat32Array).is_empty(): has_tan = false
				if arr[Mesh.ARRAY_TEX_UV] == null or (arr[Mesh.ARRAY_TEX_UV] as PackedVector2Array).is_empty(): has_uv = false
				if arr[Mesh.ARRAY_TEX_UV2] == null or (arr[Mesh.ARRAY_TEX_UV2] as PackedVector2Array).is_empty(): has_uv2 = false
				if arr[Mesh.ARRAY_COLOR] == null or (arr[Mesh.ARRAY_COLOR] as PackedColorArray).is_empty(): has_col = false
			if src_list.is_empty():
				continue
			var total_v := 0
			var total_i := 0
			for item in src_list:
				var sa: Array = item["arr"]
				var vc := (sa[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
				total_v += vc
				var idxs = sa[Mesh.ARRAY_INDEX]
				total_i += (idxs as PackedInt32Array).size() if (idxs != null and not (idxs as PackedInt32Array).is_empty()) else vc
			var verts := PackedVector3Array(); verts.resize(total_v)
			var nrms := PackedVector3Array(); if has_nrm: nrms.resize(total_v)
			var tans := PackedFloat32Array(); if has_tan: tans.resize(total_v * 4)
			var uvs := PackedVector2Array(); if has_uv: uvs.resize(total_v)
			var uv2s := PackedVector2Array(); if has_uv2: uv2s.resize(total_v)
			var cols := PackedColorArray(); if has_col: cols.resize(total_v)
			var bones := PackedInt32Array(); bones.resize(total_v * 4)
			var weights := PackedFloat32Array(); weights.resize(total_v * 4)
			var indices := PackedInt32Array(); indices.resize(total_i)
			var v_off := 0
			var i_off := 0
			for item in src_list:
				var ent: Dictionary = item["ent"]
				var sa: Array = item["arr"]
				var local_xf: Transform3D = sk_rel_inv * (ent["rec"]["node_xf"] as Transform3D)
				var n_basis: Basis = local_xf.basis.inverse().transposed()
				var t_basis: Basis = local_xf.basis
				var flip_t := -1.0 if t_basis.determinant() < 0.0 else 1.0
				var bind_idx: int = int(ent["bind_idx"])
				var sv: PackedVector3Array = sa[Mesh.ARRAY_VERTEX]
				var vc := sv.size()
				var sn: PackedVector3Array = sa[Mesh.ARRAY_NORMAL] if has_nrm else PackedVector3Array()
				var st: PackedFloat32Array = sa[Mesh.ARRAY_TANGENT] if has_tan else PackedFloat32Array()
				var suv: PackedVector2Array = sa[Mesh.ARRAY_TEX_UV] if has_uv else PackedVector2Array()
				var suv2: PackedVector2Array = sa[Mesh.ARRAY_TEX_UV2] if has_uv2 else PackedVector2Array()
				var scol: PackedColorArray = sa[Mesh.ARRAY_COLOR] if has_col else PackedColorArray()
				for vi in vc:
					var dv := v_off + vi
					verts[dv] = local_xf * sv[vi]
					if has_nrm:
						nrms[dv] = (n_basis * sn[vi]).normalized()
					if has_tan:
						var ti := vi * 4
						var dti := dv * 4
						var tv := (t_basis * Vector3(st[ti], st[ti + 1], st[ti + 2])).normalized()
						tans[dti] = tv.x
						tans[dti + 1] = tv.y
						tans[dti + 2] = tv.z
						tans[dti + 3] = st[ti + 3] * flip_t
					if has_uv:
						uvs[dv] = suv[vi]
					if has_uv2:
						uv2s[dv] = suv2[vi]
					if has_col:
						cols[dv] = scol[vi]
					var b4 := dv * 4
					bones[b4] = bind_idx
					bones[b4 + 1] = 0
					bones[b4 + 2] = 0
					bones[b4 + 3] = 0
					weights[b4] = 1.0
					weights[b4 + 1] = 0.0
					weights[b4 + 2] = 0.0
					weights[b4 + 3] = 0.0
				var sidx = sa[Mesh.ARRAY_INDEX]
				if sidx != null and not (sidx as PackedInt32Array).is_empty():
					var si_arr: PackedInt32Array = sidx
					for k in si_arr.size():
						indices[i_off + k] = si_arr[k] + v_off
					i_off += si_arr.size()
				else:
					for k in vc:
						indices[i_off + k] = v_off + k
					i_off += vc
				v_off += vc
			var out_arr := []
			out_arr.resize(Mesh.ARRAY_MAX)
			out_arr[Mesh.ARRAY_VERTEX] = verts
			if has_nrm: out_arr[Mesh.ARRAY_NORMAL] = nrms
			if has_tan: out_arr[Mesh.ARRAY_TANGENT] = tans
			if has_uv: out_arr[Mesh.ARRAY_TEX_UV] = uvs
			if has_uv2: out_arr[Mesh.ARRAY_TEX_UV2] = uv2s
			if has_col: out_arr[Mesh.ARRAY_COLOR] = cols
			out_arr[Mesh.ARRAY_BONES] = bones
			out_arr[Mesh.ARRAY_WEIGHTS] = weights
			out_arr[Mesh.ARRAY_INDEX] = indices
			var s_idx := out_mesh.get_surface_count()
			out_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out_arr)
			if bucket["mat"] != null:
				out_mesh.surface_set_material(s_idx, bucket["mat"] as Material)
	# Pre-compute bone-local transforms for dynamic pieces so repeat spawns skip kit.instantiate() completely!
	var dyn_out: Array = []
	for drec in dynamic_pieces:
		var db: int = int(drec["bone"])
		dyn_out.append({
			"name": drec["name"],
			"bone": db,
			"mesh": drec["mesh"],
			"xf": skeleton.get_bone_global_rest(db).affine_inverse() * sk_rel_inv * (drec["node_xf"] as Transform3D),
			"mats": drec["mats"],
		})
	return {"skinned_mesh": out_mesh, "skin": out_skin, "skinned_names": skinned_names, "dynamic": dyn_out}


func _attach_kit_scene(kp: String, attach_by_bone: Dictionary) -> bool:
	if not _kit_cache.has(kp):
		if not ResourceLoader.exists(kp):
			return false
		_kit_cache[kp] = load(kp)
	var packed := _kit_cache[kp] as PackedScene
	if packed == null:
		return false
	var cache_key := "%s|%d" % [kp, variant]
	var entry: Dictionary
	if _skinned_kit_cache.has(cache_key):
		entry = _skinned_kit_cache[cache_key]
	else:
		entry = _build_skinned_kit_entry(kp, packed)
		_skinned_kit_cache[cache_key] = entry
	var any := false
	var smesh := entry["skinned_mesh"] as ArrayMesh
	if smesh != null and smesh.get_surface_count() > 0:
		var smi := MeshInstance3D.new()
		smi.name = "KitSkinned_" + kp.get_file().get_basename()
		smi.mesh = smesh
		smi.skin = entry["skin"] as Skin
		smi.layers = 8
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		smi.extra_cull_margin = 0.6
		skeleton.add_child(smi)
		smi.skeleton = NodePath("..")
		_kit_skinned.append(smi)
		for spn in entry["skinned_names"]:
			_kit_parts[str(spn)] = smi
		any = true
	for drec in entry["dynamic"]:
		var b: int = int(drec["bone"])
		if not attach_by_bone.has(b):
			var ba := BoneAttachment3D.new()
			ba.name = "Kit_%d" % b
			ba.bone_name = skeleton.get_bone_name(b)
			skeleton.add_child(ba)
			ba.bone_idx = b
			attach_by_bone[b] = ba
			_kit_attachments.append(ba)
		var holder := attach_by_bone[b] as BoneAttachment3D
		var piece := MeshInstance3D.new()
		var nm := str(drec["name"])
		piece.name = nm
		piece.mesh = drec["mesh"] as Mesh
		piece.transform = drec["xf"] as Transform3D
		piece.layers = 8
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.extra_cull_margin = 0.6
		var mats: Array = drec["mats"]
		for si in range(mats.size()):
			var tuned: Material = mats[si]
			if tuned != null:
				piece.set_surface_override_material(si, tuned)
		holder.add_child(piece)
		_kit_parts[nm] = piece
		any = true
	return any


static var _kit_mat_cache: Dictionary = {}

static func _tune_kit_material(mat: Material) -> Material:
	if mat == null or not (mat is BaseMaterial3D):
		return mat
	var key := mat.get_instance_id()
	if _kit_mat_cache.has(key):
		return _kit_mat_cache[key]
	var src := mat as BaseMaterial3D
	var nm := str(src.resource_name).to_lower()
	var out: Material = mat
	if "bilesac" in nm or "pustulesac" in nm:
		# Stretched fluid-filled tissue: wet clearcoat, light bleeding through the membrane, a faint inner glow
		var m := src.duplicate() as BaseMaterial3D
		# Bloater sacs keep their baked wet-mucus roughness map (0.14-0.28); the scalar only caps it
		m.roughness = minf(m.roughness, 0.30 if "bile" in nm else 0.26)
		m.clearcoat_enabled = true
		m.clearcoat = 0.75
		m.clearcoat_roughness = 0.12
		m.rim_enabled = true
		m.rim = 0.35 if "bile" in nm else 0.16
		m.rim_tint = 0.7 if "bile" in nm else 0.9
		m.emission_enabled = true
		m.emission = Color(0.42, 0.50, 0.06) if "bile" in nm else Color(0.95, 0.52, 0.10)
		# Only a hint of light through the membrane; it should read as wet tissue, not a lamp
		m.emission_energy_multiplier = 0.07 if "bile" in nm else 0.09
		if m.albedo_texture:
			m.emission_texture = m.albedo_texture
		out = m
	elif "bloaterskin" in nm or "bloatergown" in nm or "spitterbelly" in nm:
		# Dull stretched flesh / sodden cloth: a weak specular lobe so the flashlight never glazes them white
		var fl := src.duplicate() as BaseMaterial3D
		fl.metallic_specular = 0.28
		out = fl
	elif "ravagerbone" in nm or "bansheedress" in nm:
		# Ravager bone plates / scythes and the Banshee's shift baked pale enough to read as bleached white next to the
		# infected skin: grade them down to old, grimy bone / filthy linen and soften the specular lobe
		var gr := src.duplicate() as BaseMaterial3D
		gr.albedo_color = Color(0.70, 0.64, 0.56) if "ravagerbone" in nm else Color(0.66, 0.62, 0.57)
		gr.metallic_specular = 0.32
		out = gr
	elif "riotvisor" in nm:
		var v := src.duplicate() as BaseMaterial3D
		v.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		# Scuffed smoked polycarbonate: the face shows through, the cracks and smears stay readable
		v.albedo_color = Color(0.46, 0.50, 0.53, 0.40)
		v.roughness = minf(v.roughness, 0.16)
		v.cull_mode = BaseMaterial3D.CULL_DISABLED
		out = v
	elif "spitterblister" in nm:
		# Dorsal acid blisters: wet, translucent, glowing toxic green from inside
		var bl := src.duplicate() as BaseMaterial3D
		bl.roughness = minf(bl.roughness, 0.26)
		bl.clearcoat_enabled = true
		bl.clearcoat = 0.8
		bl.clearcoat_roughness = 0.10
		bl.rim_enabled = true
		bl.rim = 0.45
		bl.rim_tint = 0.8
		bl.emission_enabled = true
		bl.emission = Color(0.45, 1.0, 0.12)
		bl.emission_energy_multiplier = 0.30
		if bl.albedo_texture:
			bl.emission_texture = bl.albedo_texture
		out = bl
	elif "siegevisor" in nm:
		# Cracked furnace-glass slit: hot amber glow behind the iron face plate
		var sv := src.duplicate() as BaseMaterial3D
		sv.roughness = minf(sv.roughness, 0.18)
		sv.emission_enabled = true
		sv.emission = Color(1.0, 0.52, 0.10)
		sv.emission_energy_multiplier = 2.4
		if sv.albedo_texture:
			sv.emission_texture = sv.albedo_texture
		out = sv
	elif "shieldglass" in nm:
		# Scuffed, cracked ballistic polycarbonate viewport
		var sg := src.duplicate() as BaseMaterial3D
		sg.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sg.albedo_color = Color(0.50, 0.54, 0.57, 0.46)
		sg.roughness = minf(sg.roughness, 0.18)
		sg.cull_mode = BaseMaterial3D.CULL_DISABLED
		out = sg
	elif "houndwet" in nm:
		var hw := src.duplicate() as BaseMaterial3D
		hw.clearcoat_enabled = true
		hw.clearcoat = 0.6
		hw.clearcoat_roughness = 0.15
		out = hw
	elif "surgeonglass" in nm:
		# Cryo-serum canisters + loupe lenses: wet glass over bioluminescent teal fluid (pulsed per boss instance)
		var sgl := src.duplicate() as BaseMaterial3D
		sgl.roughness = minf(sgl.roughness, 0.14)
		sgl.clearcoat_enabled = true
		sgl.clearcoat = 0.9
		sgl.clearcoat_roughness = 0.06
		sgl.emission_enabled = true
		sgl.albedo_color = Color(0.62, 1.0, 0.92)
		sgl.emission = Color(0.10, 0.95, 0.78)
		sgl.emission_energy_multiplier = 0.30
		if sgl.albedo_texture:
			sgl.emission_texture = sgl.albedo_texture
		out = sgl
	elif "incinvisor" in nm:
		# Cracked amber hazmat visor, pressure-gauge face and igniter tip: furnace-lit from inside
		var iv := src.duplicate() as BaseMaterial3D
		iv.roughness = minf(iv.roughness, 0.16)
		iv.emission_enabled = true
		iv.emission = Color(1.0, 0.50, 0.10)
		iv.albedo_color = Color(0.74, 0.62, 0.52)
		iv.emission_energy_multiplier = 0.32 # glows, but the cracks and grime still read
		if iv.albedo_texture:
			iv.emission_texture = iv.albedo_texture
		out = iv
	elif "riotarmor" in nm or "riotfabric" in nm:
		var ra := src.duplicate() as BaseMaterial3D
		ra.albedo_color = Color(0.62, 0.63, 0.66)
		out = ra
	TextureDedup.dedup_material(out)
	_kit_mat_cache[key] = out
	return out


func _setup_variant_identity() -> void:
	# Runs once the body exists: bolt on the Blender-built kit for this variant and set up armour / tints / posture.
	if model_inst:
		TextureDedup.dedup_subtree(model_inst)
	_ensure_extra_audio()
	var has_kit := _attach_variant_kit()
	match variant:
		Variant.BRUISER, Variant.BUTCHER, Variant.SIEGE_BRUTE:
			if has_kit:
				# The riot helmet / iron cage / welder mask replaces the tactical body's own headgear
				for bmi in _body_meshes:
					if is_instance_valid(bmi):
						var ln := str(bmi.name).to_lower()
						if ln.begins_with("skigoggle") or "winterhelmet" in ln or "helmet" in ln:
							bmi.visible = false
				if variant == Variant.BRUISER:
					_helmet_hp = 150.0
				elif variant == Variant.SIEGE_BRUTE:
					_helmet_hp = 180.0
					_setup_glow_parts(["Spine2__BackTank"], Color(1.0, 0.32, 0.06), 0.25)
		Variant.SHIELD_TROOPER:
			if has_kit:
				for bmi in _body_meshes:
					if is_instance_valid(bmi):
						var ln2 := str(bmi.name).to_lower()
						if ln2.begins_with("skigoggle") or "winterhelmet" in ln2 or "helmet" in ln2:
							bmi.visible = false
			else:
				_shield_hp = 0.0
				_shield_broken = true
				_shield_guard = 0.0
			_helmet_hp = 85.0
		Variant.TACTICAL_SOLDIER:
			# Winter combat helmet on the base body: absorbs headshots until it is knocked off
			_helmet_hp = 55.0
		Variant.SPITTER:
			if has_kit:
				_setup_glow_parts(["Neck__GoitreSac", "Neck__GoitreSmall", "Spine2__DorsalSacs"], Color(0.45, 1.0, 0.12), 0.15)
				for pn in ["Neck__GoitreSac", "Neck__GoitreSmall", "Spine2__DorsalSacs"]:
					if _kit_parts.has(pn):
						var mi := _kit_parts[pn] as MeshInstance3D
						_goitre_base_xf[pn] = [mi.transform, mi.mesh.get_aabb().get_center()]
		Variant.EXPLODER:
			if has_kit:
				# The volatile chest cluster is THE sac (pulse, shock anchor, defuse); fall back to any other sac part
				for pn in ["Spine2__SacCluster", "Spine1__SacCluster", "RightShoulder__SacCluster"]:
					if _exploder_sac == null and _kit_parts.has(pn):
						_exploder_sac = _kit_parts[pn]
				for pn in _kit_parts.keys():
					if _exploder_sac == null:
						_exploder_sac = _kit_parts[pn]
				_setup_bloater_sac_glow()
			else:
				_attach_exploder_visuals()
			if _exploder_sac != null and not OS.has_feature("web") and _exploder_light == null:
				var el := OmniLight3D.new()
				el.light_color = Color(1.0, 0.50, 0.12)
				el.light_energy = 0.55
				el.light_specular = 0.25 # warm glow on the wet sacs without white specular blow-outs
				el.omni_range = 2.6
				el.shadow_enabled = false
				el.light_cull_mask = 0xFFFFD
				el.light_volumetric_fog_energy = 0.0
				el.position = Vector3(0.0, 1.22, 0.38)
				add_child(el)
				_exploder_light = el
	_helmet_max = _helmet_hp


## Per-instance copies of the Bloater's translucent gas-sac material (only the sac surfaces, not the ulcer flesh) so each
## body's sacs pulse on their own clock, faster and hotter as it is shot up or overcharged.
func _setup_bloater_sac_glow() -> void:
	var seen_mi: Dictionary = {}
	for pn in _kit_parts.keys():
		var mi := _kit_parts[pn] as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var iid := mi.get_instance_id()
		if seen_mi.has(iid):
			continue
		seen_mi[iid] = true
		for si in mi.mesh.get_surface_count():
			var src := mi.get_active_material(si) as BaseMaterial3D
			if src == null or not ("pustulesac" in str(src.resource_name).to_lower()):
				continue
			var m := src.duplicate() as BaseMaterial3D
			m.emission_enabled = true
			if m.albedo_texture and m.emission_texture == null:
				m.emission_texture = m.albedo_texture
			mi.set_surface_override_material(si, m)
			_glow_mats.append(m)


## How far the Bloater's gut has swollen toward bursting (0 at rest, 1 through the lunge), from the body-shape pass.
func _volatile_swell() -> float:
	var m := sk_mod as ZombieSkeletonModifier
	return m._swell if m != null else 0.0


func _tick_bloater_glow() -> void:
	if _glow_mats.is_empty():
		return
	var t := float(Time.get_ticks_msec()) * 0.001 + anim_phase * 0.31
	var dmg_k := 1.0 - clampf(health / maxf(max_health, 1.0), 0.0, 1.0)
	var over := clampf(_shock_accum / 2.2, 0.0, 1.0) * _shock_blend
	var sw := _volatile_swell()
	var rate := 1.1 + 5.5 * dmg_k * dmg_k + 9.0 * over + 4.5 * sw
	var beat := 0.5 + 0.5 * sin(t * TAU * rate)
	beat = beat * beat
	var e := 0.10 + 0.16 * beat + (0.55 * beat + 0.15) * dmg_k + 1.4 * over * beat + (0.20 + 0.85 * beat) * sw
	# Toxic amber at rest, souring to a sickly green-yellow as the gas builds toward detonation
	var col := Color(1.0, 0.56, 0.12).lerp(Color(0.70, 1.0, 0.22), clampf(dmg_k * 0.8 + over + 0.55 * sw, 0.0, 1.0))
	for m in _glow_mats:
		if m:
			m.emission = col
			m.emission_energy_multiplier = e


func _part_world_center(n: Node3D) -> Vector3:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		return n.global_transform * (n as MeshInstance3D).mesh.get_aabb().get_center()
	return n.global_position


func _death_extras() -> void:
	# Variant-specific pay-offs at the moment of death
	_prowl_on = false
	if variant == Variant.RUNNER:
		_silence_runner() # the shriek dies with it
	if variant == Variant.SPITTER and CombatDirector.instance:
		CombatDirector.instance.spawn_acid_pool(global_position, 1.15, 3.2)
	elif variant == Variant.SCREAMER and _special == "scream_wind" and target and is_instance_valid(target) and target.has_signal("score_event"):
		target.emit_signal("score_event", "SILENCED", 75)
	if _exploder_light and is_instance_valid(_exploder_light):
		_exploder_light.visible = false
	for ka in _kit_attachments:
		# The goitre and pustules burst with the body; armour and restraints stay on the corpse
		if is_instance_valid(ka) and (variant == Variant.SPITTER and str(ka.bone_name).to_lower().contains("neck")):
			ka.visible = false
	if variant == Variant.SPITTER and _kit_parts.has("Spine2__DorsalSacs") and is_instance_valid(_kit_parts["Spine2__DorsalSacs"]):
		(_kit_parts["Spine2__DorsalSacs"] as Node3D).visible = false
	if _tele_light and is_instance_valid(_tele_light):
		_tele_light.visible = false
	if _tele_drips and is_instance_valid(_tele_drips):
		_tele_drips.emitting = false
	if variant == Variant.SIEGE_BRUTE and _vent_timer > 0.0 and not _tank_blown:
		_tank_blast(false) # killed while venting: the tank goes up with the body
	if _hvt_beacon and is_instance_valid(_hvt_beacon):
		_hvt_beacon.visible = false
	if boss_archetype == "surgeon" and CombatDirector.instance:
		# The serum lines burst with the body: a last corrosive cryo-acid spill
		CombatDirector.instance.spawn_acid_pool(global_position, 2.0, 5.0)
		if VFXManager.instance:
			VFXManager.instance.spawn_tinted_mist(_boss_wp_world_pos(), Vector3.UP, Color(0.35, 1.0, 0.85, 0.75), 1.8)
	elif boss_archetype == "incinerator" and not boss_wp_broken and CombatDirector.instance:
		# Killed with the fuel pack intact: it cooks off over the corpse
		boss_wp_broken = true
		CombatDirector.instance.tank_blast(_boss_wp_world_pos(), 4.6, 110.0, self)
		if _kit_parts.has("Spine2__FuelBackpack") and is_instance_valid(_kit_parts["Spine2__FuelBackpack"]):
			(_kit_parts["Spine2__FuelBackpack"] as Node3D).visible = false
	if _slag_node and is_instance_valid(_slag_node) and not _slag_live:
		_slag_node.visible = false


func _stamp_killer() -> void:
	if target and is_instance_valid(target) and "last_hit_by" in target:
		target.last_hit_by = "CRAWLER" if is_crawler else variant_label()


func _drop_grab() -> void:
	if target and is_instance_valid(target) and target.get("grabbed_by") == self:
		target.end_grab(false)


func on_grab_broken(push_dir: Vector3) -> void:
	if dead:
		return
	_release_token()
	state = State.STAGGER
	state_timer = 0.95
	poise = 0.0
	poise_immunity = 0.3
	attack_cd = 2.2
	_react_local = Vector3(0.0, 0.0, -1.0)
	apply_knockback(Vector3(push_dir.x, 0.0, push_dir.z).normalized() * 6.5)


func enrage(dur: float) -> void:
	if dead:
		return
	dormant_disturb("enrage")
	_enrage_timer = maxf(_enrage_timer, dur)


func _can_be_knocked_down() -> bool:
	return not dead and not is_crawler and not _is_heavy() and state != State.KNOCKDOWN and state != State.SPAWNING


func enter_knockdown(world_dir: Vector3) -> bool:
	dormant_disturb("knockdown")
	if not _can_be_knocked_down():
		return false
	_drop_grab()
	_release_token()
	# A SEATED / FLOOR sleeper (asleep or still getting up) goes down from where it is, never through standing
	if _is_low_sleeper_rising():
		_begin_low_knockdown()
	state = State.KNOCKDOWN
	_knock_t = 0.0
	_kd_last_dmg_y = global_position.y
	_kd_sliding = false
	_kd_slide = Vector3.ZERO
	var loc := global_transform.basis.inverse() * world_dir
	_knock_face_down = loc.z > 0.25 or _low_mode == 1
	_knock_dur_down = randf_range(0.75, 1.15) * (0.8 if _is_tactical else 1.0)
	collision_layer = 0
	if anim_player and is_instance_valid(anim_player):
		anim_player.speed_scale = 0.10
	if sk_mod and sk_mod is ZombieSkeletonModifier:
		var sm := sk_mod as ZombieSkeletonModifier
		sm.add_spring_impulse(l_arm_bone, Vector3(-9.0, 6.0, -5.0))
		sm.add_spring_impulse(r_arm_bone, Vector3(-9.0, -6.0, 5.0))
		sm.add_spring_impulse(head_bone, Vector3(-8.0, 0.0, 0.0))
	return true


func _tick_knockdown(delta: float) -> void:
	const FALL := 0.34
	const GETUP := 0.80
	_knock_t += delta
	var t_down_end := FALL + _knock_dur_down
	var lay := 1.0
	if _knock_t < FALL:
		var f := _knock_t / FALL
		lay = f * f
	elif _knock_t > t_down_end:
		lay = 1.0 - smoothstep(0.0, 1.0, (_knock_t - t_down_end) / GETUP)
	_knock_lay = lay
	var sgn := 1.0 if _knock_face_down else -1.0
	if _low_mode == 1:
		_knock_lay = 0.0 # the held pose already sprawls: no flailing layer on top of it
		_tick_low_knockdown(FALL, t_down_end, GETUP)
	elif variant == Variant.HELLHOUND:
		# A bowled-over dog rolls onto its flank, legs kicking, then scrambles back up
		rig_root.rotation.x = 0.0
		rig_root.rotation.z = sgn * 1.35 * lay
		rig_root.position = Vector3(0.0, 0.05 * lay, 0.0)
	else:
		rig_root.rotation.x = sgn * 1.46 * lay
		rig_root.rotation.z = sin(_knock_t * 7.0) * 0.09 * lay * (1.0 - lay) * 4.0
		rig_root.position = Vector3(0.0, 0.14 * lay, 0.0)
	# Down a staircase / slope: the limp body keeps its momentum and slides / tumbles down the flight (gravity's along-
	# slope pull past reduced friction), staying down while it moves; every ~1.2 m of drop slams it into the steps
	var on_slope := false
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	if is_on_floor():
		var fn := get_floor_normal()
		if fn.y < 0.94:
			var down := Vector3(fn.x, 0.0, fn.z)
			if down.length_squared() > 0.0004:
				on_slope = true
				down = down.normalized()
				if not _kd_sliding and _kd_slide.length_squared() < 0.01:
					# First contact with the flight: the momentum it carries is turned down the slope
					_kd_slide = down * maxf(hv.dot(down), 0.0)
				var sin_t := sqrt(maxf(0.0, 1.0 - fn.y * fn.y))
				_kd_slide += down * (9.8 * maxf(0.0, sin_t - 0.18 * fn.y)) * 1.35 * delta
	if not on_slope and is_on_floor():
		_kd_slide = _kd_slide.lerp(Vector3.ZERO, minf(1.0, delta * 3.2))
	_kd_slide = _kd_slide.limit_length(6.5)
	_kd_sliding = _kd_slide.length() > 0.9
	if _kd_sliding and _knock_t > FALL and _knock_t < t_down_end + 0.2:
		_knock_t = minf(_knock_t, t_down_end - 0.02)
		if _low_mode != 1:
			rig_root.rotation.z += sin(_knock_t * 11.0) * 0.18 * clampf(_kd_slide.length() / 4.0, 0.0, 1.0)
	if on_slope or _kd_sliding:
		# Down the flight: follow the slide (gravity along the slope + carried momentum), never a runaway sum
		var tgt := _kd_slide + _knockback_vel
		hv = hv.lerp(tgt, minf(1.0, delta * 6.0))
	else:
		hv = Vector3(lerpf(velocity.x, 0.0, delta * 7.0) + _knockback_vel.x, 0.0, lerpf(velocity.z, 0.0, delta * 7.0) + _knockback_vel.z)
	# A bowled-over body skids, it is not fired out of a cannon: cap the horizontal speed (the old running sum of
	# knockback reached ~26 m/s and launched bodies clean over a whole staircase)
	hv = hv.limit_length(KNOCKDOWN_MAX_SPEED)
	velocity.x = hv.x
	velocity.z = hv.z
	move_and_slide()
	_tick_knockdown_fall_damage()
	if dead:
		return
	if _knock_t >= t_down_end + GETUP:
		if _low_mode == 1:
			_finish_dormant_rise()
		state = State.CHASE
		_knock_lay = 0.0
		collision_layer = 4
		rig_root.position = Vector3.ZERO
		rig_root.rotation.z = 0.0
		poise = 0.0
		poise_immunity = 0.8
		attack_cd = maxf(attack_cd, 0.5)


var _kd_slide: Vector3 = Vector3.ZERO
const KNOCKDOWN_MAX_SPEED := 6.0


## Stair-tumble / fall damage while knocked down: each ~1.2 m of vertical drop crashes the body into the steps for
## 18-45 damage (heavy thud + blood on the step). A badly hurt zombie dies mid-tumble into a head-over-heels ragdoll.
func _tick_knockdown_fall_damage() -> void:
	if dead:
		return
	if global_position.y > _kd_last_dmg_y:
		_kd_last_dmg_y = global_position.y
		return
	var drop := _kd_last_dmg_y - global_position.y
	if drop < 1.2:
		return
	_kd_last_dmg_y = global_position.y
	_kd_stair_hits += 1
	stair_thud_count += 1
	var down := Vector3(_kd_slide.x, 0.0, _kd_slide.z)
	if down.length_squared() < 0.04:
		down = Vector3(velocity.x, 0.0, velocity.z)
	down = down.normalized() if down.length_squared() > 0.0004 else -global_transform.basis.z
	var dmg := clampf(12.0 + drop * 13.0 + _kd_slide.length() * 2.0, 18.0, 45.0)
	var at := global_position + Vector3(0.0, 0.35, 0.0)
	if _sfx_stair_thuds.is_empty():
		for pth in ["res://assets/audio/ragdoll_stair_thud_a.wav", "res://assets/audio/ragdoll_stair_thud_b.wav"]:
			if ResourceLoader.exists(pth):
				_sfx_stair_thuds.append(load(pth))
	_rag_thud_flip = not _rag_thud_flip
	if impact_audio and not _sfx_stair_thuds.is_empty():
		impact_audio.stream = _sfx_stair_thuds[(1 if _rag_thud_flip else 0) % _sfx_stair_thuds.size()]
		impact_audio.pitch_scale = randf_range(0.88, 1.04)
		impact_audio.volume_db = 2.0
		impact_audio.play()
	if VFXManager.instance:
		# (tread-bound on the stairs: the old 0.5 x 0.8 m splat draped over the step noses onto the risers)
		_tread_bound_splat(global_position, global_position.y + 0.02, get_floor_normal() if is_on_floor() else Vector3.UP, down, Vector3(0.5, 0.4, 0.8))
	# Prime a down-slope head-over-heels hurl in case this crash is the one that kills it
	_death_hurl_kind = "stair_tumble"
	_death_hurl = down * clampf(_kd_slide.length() + 2.0, 3.0, 8.0)
	_death_hurl_msec = Time.get_ticks_msec()
	apply_shot([{"zone": "CHEST", "pos": at, "dir": (down + Vector3.DOWN * 0.4).normalized(), "dmg": dmg, "dist": 1.0, "sever": 0.0}], 3)
	_death_hurl_kind = ""
	if dead and target and is_instance_valid(target) and target.has_signal("score_event"):
		target.emit_signal("score_event", "STAIR TUMBLE", 40)


## Heavy knockback toward a staircase / slope / drop-off (dropkick, full-weight bat or crowbar, blast, boot) bowls the
## zombie over so it slides and tumbles down instead of stepping back onto the landing.
func _knockback_edge_check(horiz: Vector3) -> void:
	if dead or state == State.KNOCKDOWN or not is_inside_tree() or horiz.length() < 5.5 or not _can_be_knocked_down():
		return
	var dir := horiz.normalized()
	var space := get_world_3d().direct_space_state
	if space == null:
		return
	var tip := false
	if is_on_floor() and get_floor_normal().y < 0.94 and Vector3(get_floor_normal().x, 0.0, get_floor_normal().z).dot(dir) > 0.25:
		tip = true # already standing on the flight, knocked down it
	else:
		var probe := global_position + dir * 1.0 + Vector3(0.0, 0.5, 0.0)
		var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(probe, probe - Vector3(0.0, 2.6, 0.0), 1))
		if h.is_empty():
			tip = true # open drop-off (catwalk edge)
		else:
			var hy := (h["position"] as Vector3).y
			var hn := (h["normal"] as Vector3)
			if hy < global_position.y - 0.35 or (hn.y < 0.94 and hn.y > 0.35 and Vector3(hn.x, 0.0, hn.z).dot(dir) > 0.25):
				tip = true
	if tip:
		enter_knockdown(dir)


func is_downed() -> bool:
	return state == State.KNOCKDOWN and not dead


func _break_visor(hit_pos: Vector3, hit_dir: Vector3) -> void:
	_helmet_hp = 0.0
	for vn in ["Head__Visor", "Head__WelderVisor"]:
		if _kit_parts.has(vn) and is_instance_valid(_kit_parts[vn]):
			(_kit_parts[vn] as Node3D).visible = false
	if impact_audio and _sfx_visor:
		impact_audio.stream = _sfx_visor
		impact_audio.pitch_scale = randf_range(0.94, 1.06)
		impact_audio.volume_db = 2.0
		impact_audio.play()
	if VFXManager.instance:
		VFXManager.instance.spawn_tinted_mist(hit_pos, -hit_dir, Color(0.80, 0.86, 0.90, 0.55), 0.8)
	if state != State.KNOCKDOWN and state != State.CHARGE:
		_release_token()
		_drop_grab()
		state = State.STAGGER
		state_timer = 0.7
		_react_local = Vector3(0.0, 0.0, -1.0)


func _break_chest_armor() -> void:
	if _chest_armor_mult >= 1.0:
		return
	_chest_armor_mult = 1.0
	_armor_broken = true
	for pn in ["Spine2__ChestPlate", "Spine2__BoilerArmor", "Spine1__BellyGuard"]:
		if _kit_parts.has(pn) and is_instance_valid(_kit_parts[pn]):
			(_kit_parts[pn] as Node3D).visible = false
	if impact_audio and _sfx_armor:
		impact_audio.stream = _sfx_armor
		impact_audio.pitch_scale = 0.72
		impact_audio.volume_db = 3.0
		impact_audio.play()


func _play_voice(stream: AudioStream, pitch := 1.0, vol_db := 0.0) -> void:
	if growl_player and stream:
		growl_player.stream = stream
		growl_player.pitch_scale = pitch
		growl_player.volume_db = vol_db
		growl_player.play()


func apply_melee(hit: Dictionary, opts: Dictionary) -> Dictionary:
	dormant_disturb("melee")
	# Melee entry point: adds poise, armour interaction, knockback, knockdown and bleed on top of the shared damage model.
	if dead:
		return apply_shot([hit], 3)
	var zone := str(hit.get("zone", "CHEST"))
	var ap := float(opts.get("armor_pierce", 1.0))
	var armoured_chest := zone == "CHEST" and _chest_armor_mult < 1.0
	if ap > 1.0 and armoured_chest:
		hit["dmg"] = float(hit["dmg"]) * ap
	# A single plate-breaking blow strips a regular heavy's armour; a boss's plate only ever cracks in phase 2
	if bool(opts.get("armor_break", false)) and bool(opts.get("heavy", false)) and armoured_chest and not is_boss:
		_break_chest_armor()
	if state == State.KNOCKDOWN:
		hit["dmg"] = float(hit["dmg"]) * 2.5 # ground execution
	var warden_k := 1.0
	if boss_archetype == "warden" and not bool(opts.get("shove", false)):
		# Juggernaut mass: melee (above all a charged heavy) lands at 0.55x damage and 0.45x poise
		warden_k = WARDEN_MELEE_DMG_K
		hit["dmg"] = float(hit["dmg"]) * warden_k
	if is_boss:
		# No single melee blow (charged heavy, parry counter, backstab) takes more than BOSS_MELEE_HIT_CAP of a boss's
		# health: estimate the zone multiplier apply_shot() will use and clamp the raw damage to fit
		var zk := 1.0
		match zone:
			"HEAD":
				zk = 0.22 if _helmet_hp > 0.0 else (WARDEN_HEADSHOT_CAP if boss_archetype == "warden" else 2.65 * _mastery_hs_k(3))
			"CHEST":
				zk = _chest_armor_mult
			"ARM_L", "ARM_R":
				zk = 0.72
			"LEG_L", "LEG_R":
				zk = 0.68
		zk *= 1.45 if _boss_vuln_t > 0.0 else 1.0
		hit["dmg"] = minf(float(hit["dmg"]), max_health * BOSS_MELEE_HIT_CAP / maxf(zk, 0.05))
	hit["sever"] = float(opts.get("sever", 1.0))
	var is_shove := bool(opts.get("shove", false))
	poise += float(opts.get("poise", 40.0)) * (0.35 if (_is_heavy() and is_shove) else 1.0) * (WARDEN_MELEE_POISE_K if warden_k < 1.0 else 1.0)
	var hp_before := health
	var was_full := health >= max_health - 0.5
	var dism_before := dismembered.duplicate()
	# Prime the death hurl: dropkicks and full-weight club/axe/bar blows throw the corpse along the blow
	var kb_hint: Vector3 = opts.get("kb", Vector3.ZERO)
	var m_cls := str(opts.get("class", "blade"))
	if is_shove and kb_hint.length() >= 10.0:
		_death_hurl_kind = "dropkick"
	elif not is_shove and not bool(opts.get("gun_bash", false)) and (bool(opts.get("heavy", false)) or m_cls == "axe" or m_cls == "blunt" or m_cls == "bar"):
		_death_hurl_kind = "heavy_melee"
	else:
		_death_hurl_kind = ""
	_death_hurl = kb_hint
	_death_hurl_msec = Time.get_ticks_msec()
	var res := apply_shot([hit], 3)
	_death_hurl_kind = ""
	var kb: Vector3 = opts.get("kb", Vector3.ZERO)
	var events: Array = []
	var reaction := ""
	_melee_limb_consequences(zone, hit, opts, res, hp_before, was_full, dism_before, kb, events)
	reaction = str(res.get("reaction", ""))
	res["events"] = events
	var heavy_blow := not is_shove and not bool(opts.get("gun_bash", false)) and (bool(opts.get("heavy", false)) or m_cls == "blunt" or m_cls == "bar" or m_cls == "axe")
	if heavy_blow or (is_shove and kb.length() >= 10.0):
		_interrupt_voice(dead)
	if dead:
		res["killed"] = true
		res["reaction"] = reaction
		return res
	apply_knockback(kb)
	if not res.get("corpse_hit", false) and kb.length_squared() > 0.01:
		_melee_body_whip(kb, heavy_blow, bool(opts.get("heavy", false)))
	if is_shove and kb.length() >= 10.0:
		_dropkick_domino(kb)
	var b_dps := float(opts.get("bleed_dps", 0.0))
	if b_dps > 0.0:
		apply_bleed(float(opts.get("bleed_dur", 3.0)), b_dps)
	if bool(opts.get("knockdown", false)) and enter_knockdown(kb if kb.length_squared() > 0.01 else Vector3.FORWARD):
		res["knockdown"] = true
	elif is_shove and state != State.KNOCKDOWN and not _is_heavy():
		_drop_grab()
		_release_token()
		state = State.STAGGER
		state_timer = maxf(state_timer, 0.62)
		_react_local = Vector3(0.0, 0.0, -1.0)
	return res


## A full-weight blow knocks the wind / jaw out of it: the growl or shriek in flight is cut off and replaced by a choked,
## pitch-dropped grunt (dying bodies keep their own death vocal).
func _interrupt_voice(killed: bool) -> void:
	if growl_player == null or killed:
		return
	if growl_player.playing:
		growl_player.stop()
	if not _pain_streams.is_empty():
		growl_player.stream = _pain_streams[randi() % _pain_streams.size()]
		growl_player.pitch_scale = randf_range(0.60, 0.72) * (0.85 if _is_heavy() else 1.0)
		growl_player.volume_db = -2.5
		growl_player.play()
		pain_sfx_cd = maxf(pain_sfx_cd, 0.45)


## Directional upper-body whip: a heavy horizontal club / bar / axe swing snaps the torso and head sideways along the
## swing, a frontal blow reels them back (character-space spring velocities: x pitch, y yaw, z roll).
func _melee_body_whip(kb: Vector3, heavy_blow: bool, charged: bool) -> void:
	if sk_mod == null or not (sk_mod is ZombieSkeletonModifier):
		return
	var loc := global_transform.basis.orthonormalized().inverse() * kb.normalized()
	var k := (1.0 if heavy_blow else 0.55) * (1.3 if charged else 1.0) * (0.45 if _is_heavy() else 1.0)
	var sm := sk_mod as ZombieSkeletonModifier
	sm.add_spring_impulse(spine2_bone, Vector3(loc.z * 6.0, loc.x * 6.5, -loc.x * 8.5) * k)
	sm.add_spring_impulse(head_bone, Vector3(loc.z * 8.0, loc.x * 10.0, -loc.x * 11.0) * k)
	if absf(loc.x) > 0.35:
		# The trailing arm flops across with the torso
		var arm := l_arm_bone if loc.x > 0.0 else r_arm_bone
		sm.add_spring_impulse(arm, Vector3(-2.0, loc.x * 5.0, -loc.x * 6.0) * k)


## A boot, a falling body and a stomp all stop at solid world geometry.
func contact_is_clear(origin: Vector3, point: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(origin, point, 1)
	query.hit_from_inside = true
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func stomp_point() -> Vector3:
	return _bone_world_pos(head_bone, face_focus_position()) + Vector3.UP * 0.035


func can_receive_stomp() -> bool:
	if dead:
		return death_settled and skeleton != null and not dismembered.has("HEAD") and not is_boss
	return state == State.KNOCKDOWN or is_crawler


func apply_blast_stagger(duration: float, direction: Vector3) -> void:
	dormant_disturb("blast")
	if dead or _is_heavy() or state in [State.SPAWNING, State.KNOCKDOWN]:
		return
	_drop_grab()
	_release_token()
	strike_hit_done = true
	_react_local = global_basis.orthonormalized().inverse() * direction
	state_timer = maxf(state_timer, duration) if state == State.STAGGER else duration
	state = State.STAGGER


## Dropkick launch: the body is driven back into whoever stands behind it, staggering or bowling them over.
func _dropkick_domino(kb: Vector3) -> void:
	var dir := Vector3(kb.x, 0.0, kb.z)
	if dir.length_squared() < 0.01:
		return
	dir = dir.normalized()
	for z_raw in _all_zombies:
		var oz := z_raw as ZombieAI
		if oz == null or oz == self or not is_instance_valid(oz) or oz.dead:
			continue
		var to := oz.global_position - global_position
		to.y = 0.0
		var along := to.dot(dir)
		if along < 0.2 or along > 2.6 or (to - dir * along).length() > 0.85 or absf(oz.global_position.y - global_position.y) > 1.2:
			continue
		if not oz.contact_is_clear(global_position + Vector3.UP * 0.92, oz.global_position + Vector3.UP * 0.92):
			continue
		var k := 1.0 - along / 2.6
		oz.apply_knockback(dir * lerpf(3.0, 6.5, k))
		if along < 1.4 and oz._can_be_knocked_down():
			oz.enter_knockdown(dir)
		elif oz.state != State.KNOCKDOWN and not oz._is_heavy():
			oz._drop_grab()
			oz._release_token()
			oz.state = State.STAGGER
			oz.state_timer = maxf(oz.state_timer, 0.55)
			oz._react_local = Vector3(0.0, 0.0, -1.0)


func _melee_limb_consequences(zone: String, hit: Dictionary, opts: Dictionary, res: Dictionary, hp_before: float, was_full: bool,
		dism_before: Dictionary, kb: Vector3, events: Array) -> void:
	# Locational consequences of a melee blow: blunt weapons break knees, arms and skulls; edges sever.
	# Fills res["reaction"] with the anatomical Foley layer to stack on the weapon impact ("bone", "flesh", "skull").
	if bool(res.get("corpse_hit", false)) or bool(opts.get("shove", false)) or bool(opts.get("gun_bash", false)):
		return
	var m_class := str(opts.get("class", "blade"))
	var blunt := m_class == "blunt" or m_class == "bar"
	var heavy := bool(opts.get("heavy", false))
	var finisher := bool(opts.get("finisher", false))
	var hpos: Vector3 = hit.get("pos", face_focus_position())
	var hdir: Vector3 = hit.get("dir", -global_transform.basis.z)
	var reaction := ""
	if blunt:
		if zone == "HEAD":
			var lethal := dead
			if not dead and (heavy or finisher) and not _is_heavy() and _helmet_hp <= 0.0 and health <= max_health * 0.5:
				# A full-weight blow to an already battered head caves the skull in
				apply_shot([{"zone": "HEAD", "pos": hpos, "dir": hdir, "dmg": health * 2.0 + 60.0, "dist": 1.0, "sever": 0.0}], 3)
				lethal = dead
			if lethal and not dism_before.has("HEAD"):
				if not dismembered.has("HEAD"):
					_dismember_zone("HEAD", hpos, hdir)
				reaction = "skull"
				events.append(["SKULL CRUSH", 50])
			elif heavy or finisher:
				reaction = "bone"
		elif zone == "LEG_L" or zone == "LEG_R":
			if not dead and variant == Variant.BUTCHER and (heavy or finisher or hp_before - health > 30.0):
				# Full-weight blow to the Butcher's knee: it buckles down onto one knee, head low and open
				if _start_kneel():
					reaction = "bone"
					events.append(["KNEE DROP", 30])
			elif not dead and not _is_heavy() and not is_crawler:
				var second := _kneecapped.has(zone)
				_kneecapped[zone] = true
				crippled_side = -1 if zone == "LEG_L" else 1
				var broke := false
				if was_full and not heavy and not second and state != State.KNOCKDOWN:
					# First clean blow to a fresh knee: the leg buckles and the body slams down
					broke = enter_knockdown(kb if kb.length_squared() > 0.01 else hdir)
				if not broke:
					enter_crawler()
					broke = is_crawler
				if broke:
					reaction = "bone"
					events.append(["KNEECAP BREAK", 25])
			elif not dead:
				reaction = "bone"
		elif zone == "ARM_L" or zone == "ARM_R":
			if not dead and not dismembered.has(zone):
				var side := -1 if zone == "ARM_L" else 1
				var fresh := disabled_arm_timer <= 0.7 or disabled_arm_side != side
				disabled_arm_side = side
				disabled_arm_timer = 4.8
				if state == State.WINDUP or state == State.STRIKE or state == State.GRAB:
					_drop_grab()
					_release_token()
					state = State.STAGGER
					state_timer = maxf(state_timer, 0.55)
				reaction = "bone"
				if fresh:
					events.append(["ARM BREAK", 25])
		elif heavy and not dead:
			reaction = "bone"
	else:
		var head_off := dismembered.has("HEAD") and not dism_before.has("HEAD")
		var limb_off := false
		for zk in ["ARM_L", "ARM_R", "LEG_L", "LEG_R"]:
			if dismembered.has(zk) and not dism_before.has(zk):
				limb_off = true
		if head_off:
			reaction = "flesh"
			events.append(["DECAPITATION", 50])
		elif limb_off:
			reaction = "flesh"
			events.append(["DISMEMBER", 25])
		elif heavy or finisher or dead or hp_before - health > 60.0:
			reaction = "flesh"
	res["reaction"] = reaction


func _tag_attacker() -> void:
	# Lets the player's melee guard know exactly which body threw the blow it is about to absorb
	if target and is_instance_valid(target) and "incoming_attacker" in target:
		target.incoming_attacker = self


func apply_parry_stun(dur: float = 1.90) -> void:
	dormant_disturb("parry")
	# Perfect parry: the attack is knocked aside and the zombie reels wide open for a counter
	if dead:
		return
	_drop_grab()
	_release_token()
	if state == State.LEAP:
		floor_snap_length = 0.1
		velocity = Vector3(0.0, minf(velocity.y, 0.0), 0.0)
	if state == State.KNOCKDOWN:
		return
	_special = ""
	_combo_left = 0
	state = State.STAGGER
	state_timer = dur
	parry_vulnerable = dur
	attack_cd = maxf(attack_cd, dur + 0.45)
	poise = 0.0
	poise_immunity = 0.0
	strike_hit_done = true
	_react_local = Vector3(0.0, 0.0, -1.0)
	if target and is_instance_valid(target):
		var away := global_position - target.global_position
		away.y = 0.0
		if away.length_squared() > 0.01:
			apply_knockback(away.normalized() * 2.6)
	if sk_mod and sk_mod is ZombieSkeletonModifier:
		var sm := sk_mod as ZombieSkeletonModifier
		sm.add_spring_impulse(head_bone, Vector3(-9.0, 0.0, 0.0))
		sm.add_spring_impulse(spine2_bone, Vector3(-6.0, 0.0, 0.0))
		sm.add_spring_impulse(l_arm_bone, Vector3(3.0, 8.0, -4.0))
		sm.add_spring_impulse(r_arm_bone, Vector3(3.0, -8.0, 4.0))
	if pain_sfx_cd <= 0.0 and not _pain_streams.is_empty():
		pain_sfx_cd = 0.4
		_play_voice(_pain_streams[randi() % _pain_streams.size()], randf_range(0.82, 0.95), -1.0)


func apply_head_stomp(attacker: Node3D = null) -> Dictionary:
	dormant_disturb("stomp")
	if attacker and not contact_is_clear(attacker.global_position + Vector3.UP * 0.62, stomp_point()):
		return {"killed": false, "blocked": true}
	if dead:
		if can_receive_stomp():
			return apply_shot([{"zone": "HEAD", "pos": stomp_point(), "dir": Vector3.DOWN, "dmg": 320.0, "dist": 0.8, "sever": 8.0}], 3)
		return {"killed": false, "corpse_hit": true}
	var hpos := _bone_world_pos(head_bone, face_focus_position())
	var down := Vector3(0.0, -1.0, 0.0)
	if attacker and is_instance_valid(attacker):
		var fl := hpos - attacker.global_position
		fl.y = 0.0
		if fl.length_squared() > 0.01:
			down = (Vector3(0.0, -1.0, 0.0) + fl.normalized() * 0.25).normalized()
	if is_boss:
		# Never an execution on a boss: a heavy boot to the skull, nothing more
		return apply_shot([{"zone": "HEAD", "pos": hpos, "dir": down, "dmg": 120.0, "dist": 0.8, "sever": 0.0}], 3)
	_helmet_hp = 0.0
	var res := apply_shot([{"zone": "HEAD", "pos": hpos, "dir": down, "dmg": maxf(health * 3.0 + 80.0, 320.0), "dist": 0.8, "sever": 8.0}], 3)
	if not dismembered.has("HEAD"):
		_dismember_zone("HEAD", hpos, down)
	if not dead:
		health = 0.0
		res = apply_shot([{"zone": "CHEST", "pos": hpos, "dir": down, "dmg": 1.0, "dist": 0.8, "sever": 0.0}], 3)
	if VFXManager.instance:
		# Arterial fountain from the neck stump plus a wide floor splash
		VFXManager.instance.spawn_blood_impact(hpos + Vector3(0.0, 0.05, 0.0), Vector3(0.0, 1.0, 0.0), 1.55, true, true)
		VFXManager.instance.spawn_blood_impact(hpos, down, 1.4, true, true)
		VFXManager.instance.spawn_blood_pool(Vector3(hpos.x, global_position.y + 0.01, hpos.z), Vector3.UP, 1.25, 0.6)
	res["killed"] = dead
	return res


func _check_wall_slam() -> bool:
	# A body thrown hard into solid geometry slams into it: bonus damage, dust and blood, and it drops
	if dead or _wall_slam_cd > 0.0 or _kb_pre.length() <= 2.6:
		return false
	var kb_dir := Vector3(_kb_pre.x, 0.0, _kb_pre.z).normalized()
	for ci in range(get_slide_collision_count()):
		var col := get_slide_collision(ci)
		if not (col.get_collider() is StaticBody3D):
			continue
		var nrm := col.get_normal()
		if absf(nrm.y) > 0.6:
			continue
		var flat_n := Vector3(nrm.x, 0.0, nrm.z).normalized()
		if flat_n.dot(kb_dir) < -0.45:
			_do_wall_slam(col.get_position(), flat_n, col.get_collider())
			return true
	return false


func _do_wall_slam(contact: Vector3, nrm: Vector3, collider: Object) -> void:
	_wall_slam_cd = 0.65
	var speed := _kb_pre.length()
	_knockback_vel = nrm * minf(speed * 0.18, 1.6)
	var impact_pos := Vector3(contact.x, global_position.y + (0.45 if is_crawler else 1.15), contact.z)
	if VFXManager.instance:
		VFXManager.instance.spawn_surface_impact(impact_pos, nrm, -nrm, collider, 2)
		VFXManager.instance.spawn_blood_impact(impact_pos + nrm * 0.08, -nrm, 1.15, false, true)
	if _sfx_wall_slam == null:
		for pth in ["res://assets/audio/melee_kick_thud.wav", "res://assets/audio/impact_hard.wav"]:
			if ResourceLoader.exists(pth):
				_sfx_wall_slam = load(pth)
				break
	if impact_audio and _sfx_wall_slam:
		impact_audio.stream = _sfx_wall_slam
		impact_audio.pitch_scale = randf_range(0.70, 0.80)
		impact_audio.volume_db = 3.0
		impact_audio.play()
	var was_alive := not dead
	apply_shot([{"zone": "CHEST", "pos": impact_pos, "dir": -nrm, "dmg": 35.0, "dist": 1.0, "sever": 0.0}], 3)
	if not dead:
		if _is_heavy() or is_crawler:
			if state != State.KNOCKDOWN:
				_drop_grab()
				_release_token()
				state = State.STAGGER
				state_timer = maxf(state_timer, 1.2)
				_react_local = Vector3(0.0, 0.0, 1.0)
		elif state != State.KNOCKDOWN:
			enter_knockdown(nrm)
	if was_alive and target and is_instance_valid(target) and target.has_signal("score_event"):
		target.emit_signal("score_event", "WALL SLAM", 35)
	if target and is_instance_valid(target) and "trauma" in target:
		var d := global_position.distance_to(target.global_position)
		if d < 6.0:
			target.trauma = minf(1.0, float(target.trauma) + 0.12 * (1.0 - d / 6.0))


func _mouth_position() -> Vector3:
	return face_focus_position() + Vector3(sin(rotation.y), 0.0, cos(rotation.y)) * 0.16


func _refresh_los(delta: float) -> bool:
	_los_timer -= delta
	if _los_timer <= 0.0:
		_los_timer = (0.22 + float(int(get_instance_id()) % 7) * 0.012) * (1.0 + float(_lod_level))
		_los_ok = _has_clear_los_to_player()
	return _los_ok


func _start_special(kind: String, dur: float) -> void:
	state = State.SPECIAL
	_special = kind
	_special_dur = dur
	state_timer = dur
	match kind:
		"slam":
			_play_voice(_snarl_streams[0] if not _snarl_streams.is_empty() else null, 0.58, 3.0)
			if boss_archetype == "warden" and boss_phase == 2 and CombatDirector.instance:
				# Phase 2: amplified shockwave slam with a wide floor warning ring
				CombatDirector.instance.show_slam_telegraph(global_position + Vector3(sin(rotation.y), 0.0, cos(rotation.y)) * 1.25, 5.2, dur, self, "slam")
		"surgeon_dash":
			_play_tele(_sfx_siege_vent, 1.65, 4.0)
			_play_voice(_snarl_streams[0] if not _snarl_streams.is_empty() else null, 1.25, 2.0)
		"surgeon_mist":
			_play_tele(_sfx_siege_vent, 1.25, 5.0)
		"incin_jet":
			_play_tele(_sfx_siege_vent, 0.85, 6.0)
		"incin_jet_fire":
			_jet_yaw0 = rotation.y
			_jet_tick = 0.0
			_jet_dmg_t = 0.0
			_play_tele(_sfx_siege_vent, 0.60, 8.0)
		"incin_slag":
			_play_voice(_growl_streams[0] if not _growl_streams.is_empty() else null, 0.50, 4.0)
		"charge":
			_play_voice(_growl_streams[0] if not _growl_streams.is_empty() else null, 0.55, 4.0)
		"leap":
			if variant == Variant.HELLHOUND:
				_play_voice(_sfx_dog_bark if _sfx_dog_bark else _sfx_pounce, randf_range(0.95, 1.08) if _sfx_dog_bark else 1.45, 2.0)
			else:
				_play_voice(_sfx_pounce, randf_range(0.95, 1.1), 1.0)
				if variant == Variant.RUNNER:
					_runner_shriek(4.0) # over the pounce snarl, on its own player
		"ravager_leap":
			_play_tele(_sfx_stalker_roar if _sfx_stalker_roar else _sfx_butcher_roar, randf_range(0.94, 1.02) if _sfx_stalker_roar else 0.78, 7.0)
			if CombatDirector.instance and target and is_instance_valid(target):
				CombatDirector.instance.show_slam_telegraph(target.global_position, 2.8, dur + 0.75, self, "") # stays up through the airborne leap
		"spit":
			# The wet gurgle -> pressurised hiss starts the instant the charge begins (heard from behind too)
			_play_tele(_sfx_spit_charge, randf_range(0.97, 1.03), 4.0)
		"cleave_chop", "cleave_sweep":
			# Escalating scrape -> roar charge-up on BOTH cleaver windups. The roar peaks ~0.98 s in, so the shorter
			# sweep windup starts the clip later to land the peak on the swing (the scrape still reads first).
			var pitch := randf_range(0.94, 1.05)
			var skip := maxf(0.0, 0.98 / pitch - dur) * pitch
			_play_tele(_sfx_butcher_roar, pitch, 6.0, skip)
		"cleave_chop_hit", "cleave_sweep_hit":
			if impact_audio and _sfx_butcher_cleave:
				impact_audio.stream = _sfx_butcher_cleave
				impact_audio.pitch_scale = randf_range(0.94, 1.04) * (1.08 if kind == "cleave_sweep_hit" else 1.0)
				impact_audio.volume_db = 3.0
				impact_audio.play()
		"siege_pound":
			_play_tele(_sfx_siege_vent, 1.30, -1.0)
			_play_voice(_growl_streams[0] if not _growl_streams.is_empty() else null, 0.50, 4.0)
			if CombatDirector.instance:
				CombatDirector.instance.show_slam_telegraph(_pound_point(), 3.4, dur, self, "siege_pound")
		"scream":
			_play_voice(_sfx_scream, randf_range(0.94, 1.04), 6.0)


func _finish_special(dir_to_player: Vector3, dist: float) -> void:
	var kind := _special
	_special = ""
	match kind:
		"slam":
			var fwd := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
			var amp := boss_phase == 2 and (boss_archetype == "warden" or boss_archetype == "incinerator")
			var w_amp := amp and boss_archetype == "warden"
			var slam_r := 5.2 if w_amp else (4.4 if amp else 3.0)
			if CombatDirector.instance:
				CombatDirector.instance.ground_slam(global_position + fwd * 1.25, slam_r, attack_damage * (1.30 if w_amp else (1.15 if amp else 0.95)), self)
			if amp and target and is_instance_valid(target) and target.has_method("apply_external_impulse"):
				var tp := target.global_position - (global_position + fwd * 1.25)
				if Vector2(tp.x, tp.z).length() < slam_r and absf(tp.y) < 1.4:
					# heavier shockwave shove (the enraged Warden throws the player clean off their feet)
					target.apply_external_impulse(Vector3(tp.x, 0.0, tp.z).normalized() * (6.8 if w_amp else 5.0) + Vector3(0.0, 2.0 if w_amp else 1.5, 0.0))
			if w_amp and target and is_instance_valid(target) and "trauma" in target and global_position.distance_to(target.global_position) < 9.0:
				target.trauma = minf(1.0, float(target.trauma) + 0.35)
			state = State.RECOVER
			state_timer = 0.80 if w_amp else 1.05
			attack_cd = 1.1 if w_amp else 1.5
			_slam_cd = 2.5 if w_amp else (3.2 if amp else 5.0)
		"surgeon_dash":
			# Blazing low lunge along a led line through the player
			var aim := dir_to_player
			if target and is_instance_valid(target) and target is CharacterBody3D:
				var tv := (target as CharacterBody3D).velocity
				var lead := target.global_position + Vector3(tv.x, 0.0, tv.z) * 0.22 - global_position
				lead.y = 0.0
				if lead.length() > 0.5:
					aim = lead.normalized()
			state = State.CHARGE
			state_timer = clampf(dist / 13.0 + 0.14, 0.30, 0.85)
			strike_dir = aim
			strike_hit_done = false
			_boss_dash = true
			_special_cd = randf_range(2.4, 3.0) if boss_phase == 2 else randf_range(4.0, 5.0)
			_play_voice(_sfx_pounce, randf_range(0.80, 0.90), 3.0)
		"surgeon_mist":
			_surgeon_bio_mist()
			state = State.RECOVER
			state_timer = 0.50
			_boss_alt_cd = randf_range(4.0, 5.5) if boss_phase == 2 else randf_range(7.0, 9.0)
		"incin_jet":
			_start_special("incin_jet_fire", 1.6)
		"incin_jet_fire":
			_boss_jet_light(global_position, 0.0)
			state = State.RECOVER
			state_timer = 0.80
			attack_cd = 1.0
			_special_cd = randf_range(4.2, 5.0) if boss_phase == 2 else randf_range(6.2, 7.2)
		"incin_slag":
			_launch_slag()
			state = State.RECOVER
			state_timer = 0.55
			_boss_alt_cd = randf_range(3.8, 4.6) if boss_phase == 2 else randf_range(7.0, 8.2)
		"charge":
			state = State.CHARGE
			state_timer = 1.5
			strike_dir = dir_to_player
			strike_hit_done = false
			_special_cd = 9.0
		"leap":
			state = State.LEAP
			state_timer = 0.95
			_leap_dur = 0.95
			strike_hit_done = false
			strike_dir = dir_to_player
			var sp := clampf(dist / 0.52, 5.0, 10.5)
			var vy := 5.0
			if variant == Variant.HELLHOUND:
				sp = clampf(dist / 0.42, 6.0, 12.0) # low, flat, fast lunge at the throat
				vy = 3.4
			velocity = Vector3(dir_to_player.x * sp, vy, dir_to_player.z * sp)
			floor_snap_length = 0.0
			_special_cd = 3.6 if variant == Variant.HELLHOUND else 5.5
			move_and_slide()
		"ravager_leap":
			# Bounding apex-predator leap: high arc onto the player, smashing through anything on the way down
			state = State.LEAP
			state_timer = 1.25
			strike_hit_done = false
			strike_dir = dir_to_player
			_ravager_leap_slam = true
			var sp_r := clampf(dist / 0.78, 6.0, 15.0)
			velocity = Vector3(dir_to_player.x * sp_r, 6.6, dir_to_player.z * sp_r)
			floor_snap_length = 0.0
			_special_cd = randf_range(4.5, 6.5)
			if boss_phase == 2:
				# Feral frenzy: every other leap chains straight into a second lunge
				_rav_double = not _rav_double
				_special_cd = 0.45 if _rav_double else randf_range(3.2, 4.4)
			move_and_slide()
		"spit":
			if CombatDirector.instance and target and is_instance_valid(target):
				# Light lead only (0.40x of the glob's flight time): strafing or ducking behind cover dodges it
				var lead := Vector3.ZERO
				if target is CharacterBody3D:
					var tv := (target as CharacterBody3D).velocity
					lead = Vector3(tv.x, 0.0, tv.z) * clampf(dist / 10.5, 0.55, 1.25) * 0.40
				CombatDirector.instance.spawn_acid_glob(_mouth_position(), target.global_position + lead + Vector3(0.0, 0.35, 0.0))
			_play_voice(_sfx_spit, randf_range(0.92, 1.08), 3.0)
			state = State.RECOVER
			state_timer = 0.60
			_special_cd = randf_range(5.2, 7.0)
		"cleave_chop":
			strike_hit_done = false
			_start_special("cleave_chop_hit", 0.24)
		"cleave_sweep":
			strike_hit_done = false
			_start_special("cleave_sweep_hit", 0.26)
		"cleave_chop_hit", "cleave_sweep_hit":
			attack_side = 1
			state = State.RECOVER
			state_timer = 0.85 if kind == "cleave_chop_hit" else 0.70
			attack_cd = randf_range(1.2, 1.6)
		"siege_pound":
			if CombatDirector.instance:
				CombatDirector.instance.ground_slam(_pound_point(), 3.4, 38.0, self)
			if impact_audio and _sfx_siege_stomp:
				impact_audio.stream = _sfx_siege_stomp
				impact_audio.pitch_scale = randf_range(0.95, 1.03)
				impact_audio.volume_db = 5.0
				impact_audio.play()
			state = State.RECOVER
			state_timer = 1.10
			attack_cd = 1.6
			_slam_cd = 4.5
		"scream_wind":
			_start_special("scream", 1.25)
			if CombatDirector.instance:
				CombatDirector.instance.scream_wave(global_position, self)
			var gm := _get_game_manager()
			if gm and gm.has_method("spawn_reinforcements"):
				gm.spawn_reinforcements(self, 2)
		"scream":
			state = State.CHASE
			_special_cd = 15.0
			enrage(6.0)
		_:
			state = State.CHASE


func _tick_grab(delta: float, dir_to_player: Vector3, dist: float, dy_player: float, desired_yaw: float) -> void:
	_grab_time += delta
	rotation.y = lerp_angle(rotation.y, desired_yaw, delta * 10.0)
	var close_in := 1.4 if dist > 0.95 else 0.0
	velocity.x = dir_to_player.x * close_in + _knockback_vel.x
	velocity.z = dir_to_player.z * close_in + _knockback_vel.z
	rig_root.rotation.x = lerpf(rig_root.rotation.x, 0.30, delta * 12.0)
	move_and_slide()
	var held: bool = target != null and is_instance_valid(target) and target.get("grabbed_by") == self
	if not held or dist > 2.3 or absf(dy_player) > 1.4 or _grab_time > 5.0:
		_drop_grab()
		_release_token()
		state = State.RECOVER
		state_timer = _recover_dur
		attack_cd = 1.6
		return
	_grab_bite_t -= delta
	if _grab_bite_t <= 0.0:
		_grab_bite_t = 0.78
		if target.has_method("take_damage"):
			_stamp_killer(); target.take_damage(9.0, face_focus_position())
		if not _snarl_streams.is_empty():
			_play_voice(_snarl_streams[randi() % _snarl_streams.size()], randf_range(1.05, 1.2), 1.0)


func _tick_charge(delta: float, dir_to_player: Vector3, dist: float, dy_player: float) -> void:
	if _boss_dash and boss_archetype == "surgeon":
		_tick_dash_slash(delta, dir_to_player, dist, dy_player)
		return
	state_timer -= delta
	var ram_speed := 7.0 if variant == Variant.SIEGE_BRUTE else 8.0
	velocity.x = strike_dir.x * ram_speed
	velocity.z = strike_dir.z * ram_speed
	rotation.y = lerp_angle(rotation.y, atan2(strike_dir.x, strike_dir.z), delta * 14.0)
	rig_root.rotation.x = lerpf(rig_root.rotation.x, 0.36, delta * 9.0)
	if anim_player and is_instance_valid(anim_player):
		anim_player.speed_scale = 1.85
	anim_phase += delta * 14.0
	move_and_slide()
	_smash_props(strike_dir)
	if not strike_hit_done and dist < 1.6 and absf(dy_player) < 1.3 and strike_dir.dot(dir_to_player) > 0.25:
		strike_hit_done = true
		_tag_attacker()
		if target.has_method("take_damage"):
			_stamp_killer(); target.take_damage(attack_damage * 0.9, global_position + Vector3(0.0, 1.3, 0.0))
		if state == State.STAGGER and parry_vulnerable > 0.0:
			return # the charge was parried: no shove, stay staggered
		if target.has_method("apply_external_impulse"):
			target.apply_external_impulse(strike_dir * 9.0 + Vector3(0.0, 3.0, 0.0))
		state = State.RECOVER
		state_timer = 0.95
		attack_cd = 1.6
		return
	# Missing the player and ploughing into a wall leaves the bruiser stunned and open
	for ci in range(get_slide_collision_count()):
		var col := get_slide_collision(ci)
		if col.get_collider() is StaticBody3D and col.get_normal().dot(strike_dir) < -0.6 and state_timer < 1.35:
			_release_token()
			state = State.STAGGER
			state_timer = 1.8 if variant == Variant.SIEGE_BRUTE else 1.6 # dazed facing the wall: the back tank is wide open
			_react_local = Vector3(0.0, 0.0, -1.0)
			if CombatDirector.instance:
				CombatDirector.instance._play_at(CombatDirector.instance._sfx_slam, global_position, 1.25 if variant != Variant.SIEGE_BRUTE else 0.85, -2.0 if variant != Variant.SIEGE_BRUTE else 2.0)
			if variant == Variant.SIEGE_BRUTE:
				_armor_flinch = 1.0
				if target and is_instance_valid(target) and "trauma" in target:
					target.trauma = minf(1.0, float(target.trauma) + 0.15)
			return
	if state_timer <= 0.0:
		state = State.RECOVER
		state_timer = 0.7
		attack_cd = 1.2


func _tick_leap(delta: float, dist: float, dy_player: float) -> void:
	state_timer -= delta
	if variant != Variant.HELLHOUND:
		rig_root.rotation.x = lerpf(rig_root.rotation.x, 0.55 if boss_archetype != "ravager" else 0.30, delta * 10.0)
		if anim_player and is_instance_valid(anim_player) and not deterministic_pose:
			anim_player.speed_scale = lerpf(anim_player.speed_scale, 0.10, minf(1.0, delta * 16.0)) # no pedalling in the air
	move_and_slide()
	if variant == Variant.HELLHOUND or boss_archetype == "ravager":
		_smash_props(strike_dir)
	var reach := 2.0 if boss_archetype == "ravager" else 1.35
	if not strike_hit_done and dist < reach and absf(dy_player) < 1.5:
		strike_hit_done = true
		_tag_attacker()
		if target.has_method("take_damage"):
			_stamp_killer(); target.take_damage(attack_damage * (1.25 if boss_archetype == "ravager" else 1.0), global_position + Vector3(0.0, 1.2, 0.0))
		if boss_archetype == "ravager" and target.has_method("apply_external_impulse") and not (state == State.STAGGER and parry_vulnerable > 0.0):
			target.apply_external_impulse(strike_dir * 7.5 + Vector3(0.0, 2.5, 0.0))
		if state == State.STAGGER and parry_vulnerable > 0.0:
			floor_snap_length = 0.1
			return # pounce parried out of the air
		if (target.has_method("is_guarding_against") and target.is_guarding_against(self)):
			pass # a raised guard never lets a pounce turn into a grab
		elif boss_archetype != "ravager" and randf() < (0.35 if variant == Variant.HELLHOUND else 0.55) and target.has_method("begin_grab") and target.begin_grab(self):
			floor_snap_length = 0.1
			state = State.GRAB
			_grab_time = 0.0
			_grab_bite_t = 0.6
			_play_voice(_sfx_grab, randf_range(0.95, 1.1), 2.0)
			return
	if (is_on_floor() and state_timer < (1.0 if boss_archetype == "ravager" else 0.72)) or state_timer <= 0.0:
		floor_snap_length = 0.1
		state = State.RECOVER
		state_timer = 0.5
		attack_cd = 1.2
		if _ravager_leap_slam:
			_ravager_leap_slam = false
			_ravager_landing()
		elif variant == Variant.RUNNER and not strike_hit_done and not is_crawler:
			_begin_skid(0.58) # the pounce found nothing: it lands long and skids out, wide open


func _nav_waypoint(tp: Vector3) -> Variant:
	# Baked navigation mesh path following. Returns the next corner to walk at, or null when no usable path exists.
	if not nav_enabled or not nav_map.is_valid():
		return null
	_nav_timer -= get_physics_process_delta_time()
	var gp := global_position
	var now_ms := Time.get_ticks_msec()
	# An empty path (target off-mesh, mid-jump, ...) waits out a 0.45 s backoff instead of re-querying the
	# NavigationServer every physics tick
	if _nav_timer <= 0.0 or (_nav_path.is_empty() and now_ms >= _nav_retry_ms) or _nav_goal.distance_squared_to(tp) > 2.25:
		_nav_timer = (0.32 + float(int(get_instance_id()) % 9) * 0.02) * (1.0 if _lod_level == 0 else (2.2 if _lod_level == 1 else 3.2))
		_nav_goal = tp
		_nav_path = NavigationServer3D.map_get_path(nav_map, gp, tp, true)
		_nav_idx = 0
		if _nav_path.size() < 2:
			_nav_retry_ms = now_ms + 450
			_nav_timer = maxf(_nav_timer, 0.45)
	if _nav_path.size() < 2:
		return null
	# The path must actually end near the player, otherwise the target is off-mesh (e.g. standing on a prop)
	var last := _nav_path[_nav_path.size() - 1]
	if Vector2(last.x - tp.x, last.z - tp.z).length() > 2.2 or absf(last.y - tp.y) > 1.6:
		return null
	while _nav_idx < _nav_path.size() - 1:
		var c := _nav_path[_nav_idx]
		if Vector2(c.x - gp.x, c.z - gp.z).length() < 0.55 and absf(c.y - gp.y) < 1.2:
			_nav_idx += 1
		else:
			break
	return _nav_path[_nav_idx]


# ---------------------------------------------------------------------------------------------------------------------
# Telegraphs and heavy-variant reactions: Spitter charge, Butcher cleaver / knee drop, Siege Brute pound / back tank
# ---------------------------------------------------------------------------------------------------------------------

func _play_tele(stream: AudioStream, pitch := 1.0, vol_db := 4.0, from_pos := 0.0) -> void:
	var ap := _tele_audio if _tele_audio else growl_player
	if ap == null or stream == null:
		return
	ap.stream = stream
	ap.pitch_scale = pitch
	ap.volume_db = vol_db
	ap.play(from_pos)


## Hip-to-ankle length in skeleton units (cached): lets poses drop the pelvis independent of rig scale / import units.
func _leg_length_sk() -> float:
	if has_meta("leg_len_sk"):
		return float(get_meta("leg_len_sk"))
	var ln := 0.9
	if skeleton and l_upleg_bone >= 0 and l_foot_bone >= 0:
		ln = (skeleton.get_bone_global_rest(l_upleg_bone).origin - skeleton.get_bone_global_rest(l_foot_bone).origin).length()
	set_meta("leg_len_sk", ln)
	return ln


func _pound_point() -> Vector3:
	return global_position + Vector3(sin(rotation.y), 0.0, cos(rotation.y)) * 1.35


## Per-instance emissive copies of kit materials, so each spitter / siege brute glows on its own schedule.
func _setup_glow_parts(names: Array, col: Color, energy: float) -> void:
	for pn in names:
		if not _kit_parts.has(pn):
			continue
		var mi := _kit_parts[pn] as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for si in mi.mesh.get_surface_count():
			var src := mi.get_active_material(si) as BaseMaterial3D
			if src == null:
				continue
			var m := src.duplicate() as BaseMaterial3D
			m.emission_enabled = true
			m.emission = col
			m.emission_energy_multiplier = energy
			if m.albedo_texture and m.emission_texture == null:
				m.emission_texture = m.albedo_texture
			mi.set_surface_override_material(si, m)
			_glow_mats.append(m)


func _tick_heavy_variant(delta: float) -> void:
	if _armor_flinch > 0.0:
		_armor_flinch = maxf(0.0, _armor_flinch - delta * 3.2)
	if _kneel_stun_timer > 0.0:
		_kneel_stun_timer = maxf(0.0, _kneel_stun_timer - delta)
	var kneel_want := 1.0 if (_kneel_stun_timer > 0.0 and not dead) else 0.0
	if variant == Variant.BUTCHER and not dead and not is_crawler and not is_boss and shock_timer > 0.0:
		# Electrocuted Butcher: knees buckle into a brief partial stagger-kneel, then it fights back up
		kneel_want = maxf(kneel_want, (0.55 if _shock_age < 0.95 else 0.22) * _shock_blend)
	_kneel_amt = move_toward(_kneel_amt, kneel_want, delta * (7.0 if kneel_want > _kneel_amt else 2.6))
	if _kneel_leg_accum > 0.0:
		_kneel_leg_accum = maxf(0.0, _kneel_leg_accum - delta * 6.0)
	if variant == Variant.SPITTER:
		_tick_spitter_fx(delta)
	elif variant == Variant.SIEGE_BRUTE:
		_tick_siege_fx(delta)


func _tick_spitter_fx(delta: float) -> void:
	var spit_on := not dead and state == State.SPECIAL and _special == "spit"
	var want := 0.0
	if spit_on:
		var su := clampf(1.0 - state_timer / maxf(_special_dur, 0.01), 0.0, 1.0)
		want = clampf(su / 0.88, 0.0, 1.0)
	_tele_charge = want if want > _tele_charge else move_toward(_tele_charge, want, delta * 3.0)
	var t := float(Time.get_ticks_msec()) * 0.001 + anim_phase
	var c := _tele_charge
	var ce := c * c * (3.0 - 2.0 * c)
	# Goitre: idle it breathes slightly swollen (1.10x); the charge inflates it to 1.55x with a fast throb
	for pn in _goitre_base_xf.keys():
		var mi := _kit_parts.get(pn) as MeshInstance3D
		if mi == null or not is_instance_valid(mi):
			continue
		var base: Array = _goitre_base_xf[pn]
		var bxf: Transform3D = base[0]
		var ctr: Vector3 = base[1]
		var sc := 1.10 + 0.025 * sin(t * 2.6) + 0.45 * ce * (1.0 + 0.10 * sin(t * 26.0))
		# Electrocuted: the throat goitre spasms in hard irregular pulses
		sc += 0.16 * _shock_blend * absf(sin(_shock_clock * 17.0) * sin(_shock_clock * 5.3 + 0.7))
		if str(pn) == "Spine2__DorsalSacs":
			sc = 1.0 + 0.012 * sin(t * 2.2) + 0.035 * ce + 0.03 * _shock_blend * absf(sin(_shock_clock * 13.0))
		mi.transform = Transform3D(bxf.basis * Basis.from_scale(Vector3.ONE * sc), bxf.origin + bxf.basis * (ctr * (1.0 - sc)))
	# Toxic neon-green glow ramps 0.15 -> 2.4 and pulses faster as the release nears (kept below the bloom clip so
	# the swollen sac stays green and textured instead of burning out to a white bulb)
	var pulse := 0.5 + 0.5 * sin(t * (3.0 + 20.0 * ce))
	var e := lerpf(0.15 + 0.10 * pulse, 2.4 * (0.75 + 0.25 * pulse), ce)
	e += _shock_blend * (0.5 + 0.9 * absf(sin(_shock_clock * 23.0)))
	for m in _glow_mats:
		if m:
			m.emission_energy_multiplier = e
	var mouth := _mouth_position()
	if c > 0.02 and not dead and not OS.has_feature("web"):
		if _tele_light == null:
			_tele_light = OmniLight3D.new()
			_tele_light.name = "SpitTelegraphLight"
			_tele_light.omni_range = 4.0
			_tele_light.omni_attenuation = 1.4
			_tele_light.shadow_enabled = false
			_tele_light.light_cull_mask = 0xFFFFD
			_tele_light.light_volumetric_fog_energy = 0.6
			add_child(_tele_light)
		_tele_light.light_color = Color(0.45, 1.0, 0.15)
		_tele_light.visible = true
		_tele_light.global_position = mouth + Vector3(0.0, -0.12, 0.0)
		_tele_light.light_energy = 1.7 * ce * (0.7 + 0.3 * pulse)
	elif _tele_light and is_instance_valid(_tele_light):
		_tele_light.visible = false
	if spit_on and c > 0.05:
		if _tele_drips == null:
			_tele_drips = _make_acid_drips()
			add_child(_tele_drips)
		_tele_drips.global_position = mouth + Vector3(0.0, -0.05, 0.0)
		_tele_drips.emitting = true
		_tele_mist_t -= delta
		if _tele_mist_t <= 0.0 and VFXManager.instance:
			_tele_mist_t = 0.12
			var fwd := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
			VFXManager.instance.spawn_tinted_mist(mouth, (fwd * 0.35 + Vector3.DOWN).normalized(), Color(0.45, 1.0, 0.15, 0.55), 0.30 + 0.45 * ce)
	elif _tele_drips and is_instance_valid(_tele_drips):
		_tele_drips.emitting = false


static func _make_acid_drips() -> CPUParticles3D:
	# Neon acid dripping from the mouth while the spit charges (CPU particles: identical on desktop and WebGL2)
	var p := CPUParticles3D.new()
	p.name = "AcidDrips"
	p.amount = 28
	p.lifetime = 0.75
	p.local_coords = false
	p.emitting = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.06
	p.direction = Vector3(0.0, -1.0, 0.0)
	p.spread = 35.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.9
	p.gravity = Vector3(0.0, -7.5, 0.0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var sm := SphereMesh.new()
	sm.radius = 0.011
	sm.height = 0.026
	sm.radial_segments = 6
	sm.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.30, 0.62, 0.05)
	mat.roughness = 0.08
	mat.emission_enabled = true
	mat.emission = Color(0.45, 1.0, 0.12)
	mat.emission_energy_multiplier = 3.0
	sm.material = mat
	p.mesh = sm
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


func _interrupt_spit(_hit_dir: Vector3) -> void:
	# Shooting the glowing throat / head mid-charge chokes the spit: it staggers and the acid never leaves
	_special = ""
	_release_token()
	state = State.STAGGER
	state_timer = 0.95
	poise = 0.0
	poise_immunity = 0.7
	_special_cd = maxf(_special_cd, 2.6)
	if _tele_audio and _tele_audio.playing:
		_tele_audio.stop()
	if VFXManager.instance:
		VFXManager.instance.spawn_tinted_mist(_mouth_position(), Vector3.UP, Color(0.45, 1.0, 0.15, 0.75), 1.3)
	if not _pain_streams.is_empty():
		_play_voice(_pain_streams[randi() % _pain_streams.size()], randf_range(1.15, 1.3), 1.0)
	if target and is_instance_valid(target) and target.has_signal("score_event"):
		target.emit_signal("score_event", "SPIT INTERRUPTED", 40)


func _start_kneel() -> bool:
	if dead or variant != Variant.BUTCHER or _kneel_stun_timer > 0.0 or state == State.KNOCKDOWN:
		return false
	_drop_grab()
	_release_token()
	_special = ""
	_combo_left = 0
	_kneel_stun_timer = 1.15
	state = State.STAGGER
	state_timer = 1.15
	poise = 0.0
	poise_immunity = 1.2
	attack_cd = maxf(attack_cd, 0.6)
	_react_local = Vector3(0.0, 0.0, 1.0)
	if impact_audio and _body_fall_stream:
		impact_audio.stream = _body_fall_stream
		impact_audio.pitch_scale = 0.72
		impact_audio.volume_db = 3.0
		impact_audio.play()
	if sk_mod and sk_mod is ZombieSkeletonModifier:
		var sm := sk_mod as ZombieSkeletonModifier
		sm.add_spring_impulse(head_bone, Vector3(7.0, 0.0, 0.0))
		sm.add_spring_impulse(spine2_bone, Vector3(5.0, 0.0, 0.0))
	if target and is_instance_valid(target) and "trauma" in target and global_position.distance_to(target.global_position) < 6.0:
		target.trauma = minf(1.0, float(target.trauma) + 0.12)
	return true


func _pauldron_hit(hpos: Vector3) -> bool:
	for pn in ["LeftShoulder__HookPauldron", "RightShoulder__HookPauldron"]:
		if _kit_parts.has(pn) and is_instance_valid(_kit_parts[pn]):
			if hpos.distance_to(_part_world_center(_kit_parts[pn])) < 0.26:
				return true
	return false


func _tank_world_pos() -> Vector3:
	if _kit_parts.has("Spine2__BackTank") and is_instance_valid(_kit_parts["Spine2__BackTank"]):
		return _part_world_center(_kit_parts["Spine2__BackTank"])
	return global_position + Vector3(0.0, 1.9, 0.0) - Vector3(sin(rotation.y), 0.0, cos(rotation.y)) * 0.45


func _is_back_tank_hit(hpos: Vector3, hdir: Vector3) -> bool:
	if _tank_blown or not _kit_parts.has("Spine2__BackTank"):
		return false
	var tank := _kit_parts["Spine2__BackTank"] as Node3D
	if tank == null or not is_instance_valid(tank) or not tank.visible:
		return false
	var tc := _part_world_center(tank)
	if hpos.distance_to(tc) < 0.34:
		return true
	# Anything striking the upper back from behind finds the tank or its valves
	var fwd := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	var from_behind := hdir.normalized().dot(fwd) > 0.25
	var upper := hpos.y > global_position.y + (tc.y - global_position.y) * 0.62
	return from_behind and upper


func _rupture_tank() -> void:
	_back_tank_hp = 0.0
	_vent_timer = 1.8
	_drop_grab()
	_release_token()
	_special = ""
	state = State.STAGGER
	state_timer = 1.8
	poise = 0.0
	poise_immunity = 1.9
	_react_local = Vector3(0.0, 0.0, 1.0)
	_play_tele(_sfx_siege_vent, 1.0, 6.0)
	if target and is_instance_valid(target):
		if target.has_signal("score_event"):
			target.emit_signal("score_event", "TANK RUPTURED", 60)
		if "trauma" in target and global_position.distance_to(target.global_position) < 9.0:
			target.trauma = minf(1.0, float(target.trauma) + 0.18)


func _tick_siege_fx(delta: float) -> void:
	var t := float(Time.get_ticks_msec()) * 0.001 + anim_phase
	var dmg_k := 1.0 - clampf(_back_tank_hp / 140.0, 0.0, 1.0)
	var e := 0.0
	if _vent_timer > 0.0:
		e = 2.2 + 1.6 * absf(sin(t * 23.0))
	elif not _tank_blown:
		# Weak-spot breathing glow, hotter and faster as the tank takes damage
		e = 0.22 + 0.12 * (0.5 + 0.5 * sin(t * (2.4 + 6.0 * dmg_k))) + 1.1 * dmg_k
		# Current arcing through the boiler plate overloads the tank glow in hard flickers
		e += 1.4 * _shock_blend * absf(sin(_shock_clock * 41.0))
	for m in _glow_mats:
		if m:
			m.emission_energy_multiplier = e
	if _vent_timer > 0.0 and not dead:
		_vent_timer -= delta
		var tp := _tank_world_pos()
		var back := -Vector3(sin(rotation.y), 0.0, cos(rotation.y))
		_vent_puff_t -= delta
		if _vent_puff_t <= 0.0 and VFXManager.instance:
			# White steam and orange flame jets roaring out of the ruptured tank
			_vent_puff_t = 0.07
			VFXManager.instance.spawn_tinted_mist(tp + Vector3(0.0, 0.25, 0.0), (Vector3.UP + back * 0.5).normalized(), Color(0.95, 0.95, 0.93, 0.7), 1.5)
			VFXManager.instance.spawn_tinted_mist(tp, (back + Vector3.UP * 0.3).normalized(), Color(1.0, 0.45, 0.10, 0.8), 1.2)
			if randf() < 0.35:
				VFXManager.instance.spawn_parry_sparks(tp, (back + Vector3.UP).normalized())
		if not OS.has_feature("web"):
			if _tele_light == null:
				_tele_light = OmniLight3D.new()
				_tele_light.name = "TankVentLight"
				_tele_light.omni_range = 5.0
				_tele_light.omni_attenuation = 1.3
				_tele_light.shadow_enabled = false
				_tele_light.light_cull_mask = 0xFFFFD
				_tele_light.light_volumetric_fog_energy = 0.8
				add_child(_tele_light)
			_tele_light.light_color = Color(1.0, 0.50, 0.15)
			_tele_light.visible = true
			_tele_light.global_position = tp + back * 0.35
			_tele_light.light_energy = 2.0 + 1.8 * absf(sin(t * 31.0))
		if _vent_timer <= 0.0:
			_tank_blast(true)
	elif _tele_light and is_instance_valid(_tele_light) and _tele_light.visible:
		_tele_light.visible = false


func _tank_blast(self_damage: bool) -> void:
	# The ruptured tank lets go: radial blast that ignites the crowd, strips the brute's boiler armour and guts it
	if _tank_blown:
		return
	_tank_blown = true
	_vent_timer = 0.0
	var tp := _tank_world_pos()
	if _kit_parts.has("Spine2__BackTank") and is_instance_valid(_kit_parts["Spine2__BackTank"]):
		(_kit_parts["Spine2__BackTank"] as Node3D).visible = false
	if _kit_parts.has("Spine2__TankHarness") and is_instance_valid(_kit_parts["Spine2__TankHarness"]):
		(_kit_parts["Spine2__TankHarness"] as Node3D).visible = false
	if _tele_light and is_instance_valid(_tele_light):
		_tele_light.visible = false
	if CombatDirector.instance:
		CombatDirector.instance.tank_blast(tp, 4.5, 260.0, self)
	if self_damage and not dead:
		_break_chest_armor()
		apply_burn(4.0, 30.0)
		apply_shot([{"zone": "CHEST", "pos": tp, "dir": Vector3(sin(rotation.y), 0.0, cos(rotation.y)), "dmg": 260.0, "dist": 2.0, "sever": 0.0}], 2)


func _resolve_cleaver_hit(kind: String, raw_to: Vector3, dist: float, dy_player: float) -> void:
	if target == null or not is_instance_valid(target) or absf(dy_player) > 1.45:
		return
	var chop := kind == "cleave_chop_hit"
	if dist > (2.75 if chop else 2.95):
		return
	var fwd := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	var to := Vector3(raw_to.x, 0.0, raw_to.z)
	var dotv := fwd.dot(to.normalized()) if to.length_squared() > 0.01 else 1.0
	if dotv < (0.45 if chop else -0.15):
		return
	if not _has_clear_los_to_player():
		return
	var guarding: bool = target.has_method("is_guarding_against") and target.is_guarding_against(self)
	_tag_attacker()
	if target.has_method("take_damage"):
		_stamp_killer(); target.take_damage(36.0 if chop else 28.0, global_position + Vector3(0.0, 1.7, 0.0))
	if state == State.STAGGER and parry_vulnerable > 0.0:
		return # perfect parry: the cleaver is knocked aside and the Butcher reels open
	var left := Vector3(cos(rotation.y), 0.0, -sin(rotation.y))
	var imp: Vector3 = (fwd * 6.5 + Vector3(0.0, 2.6, 0.0)) if chop else (left * 6.0 + fwd * 2.5 + Vector3(0.0, 1.8, 0.0))
	if guarding:
		imp *= 0.4
	if target.has_method("apply_external_impulse"):
		target.apply_external_impulse(imp)
	if "trauma" in target:
		target.trauma = minf(1.0, float(target.trauma) + (0.45 if chop else 0.32))


# ---------------------------------------------------------------------------------------------------------------------
# Armour balance: helmets that must be knocked off, the riot shield, leg-shot rules, late-wave scaling
# ---------------------------------------------------------------------------------------------------------------------

## AP-class hit: heavy rifle / magnum calibres, an "ap" / "ap_rounds" flagged hit, an "armor_pierce" multiplier above 1
## (AP rounds, AP flechette, Deadshot, explosive broadheads), AP attachments on the weapon, or the Deadshot perk.
func _is_ap_shot(h: Dictionary, weapon_idx: int) -> bool:
	if bool(h.get("ap", false)) or bool(h.get("ap_rounds", false)) or weapon_idx == 6 or weapon_idx == 7 or weapon_idx == 13 or weapon_idx == 14:
		return true
	var pierce = h.get("armor_pierce", 1.0)
	if (pierce is float or pierce is int) and float(pierce) > 1.01:
		return true
	if pierce is bool and pierce:
		return true
	if target != null and is_instance_valid(target):
		if target.has_method("has_perk") and bool(target.has_perk("deadshot")):
			return true
		if weapon_idx >= 0 and target.has_method("has_attachment"):
			for ap_id in ["ap_rounds", "ap_flechette", "armor_piercing"]:
				if bool(target.has_attachment(weapon_idx, ap_id)):
					return true
	return false


## Public: an explosive broadhead / satchel detonating against the plate shatters it outright.
func break_shield() -> void:
	if variant != Variant.SHIELD_TROOPER or _shield_broken:
		return
	var away := Vector3.ZERO
	if target != null and is_instance_valid(target) and target is Node3D:
		away = global_position - (target as Node3D).global_position
	_shatter_shield(away)


## A leg only comes off after real punishment: >= 48% max HP of leg damage over at least two separate hits.
## Point-blank buckshot, explosions and full-weight edged melee are the exceptions.
func _leg_sever_ok(leg_dmg: float, leg_hits: int, point_blank_shotgun: bool, blasted: bool, edged_heavy: bool) -> bool:
	if variant == Variant.HELLHOUND:
		return false
	if point_blank_shotgun or blasted or edged_heavy:
		return true
	return leg_dmg >= max_health * 0.48 and leg_hits >= 2


func _shield_blocks(hdir: Vector3) -> bool:
	if _shield_broken or _shield_hp <= 0.0 or _shield_guard < 0.55 or dead:
		return false
	if state == State.STAGGER or state == State.TRIPPED or state == State.KNOCKDOWN or shock_timer > 0.0 or _shield_open_t > 0.0:
		return false
	var fwd := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	var incoming := Vector3(-hdir.x, 0.0, -hdir.z)
	if incoming.length_squared() < 1e-4:
		return true
	return incoming.normalized().dot(fwd) >= SHIELD_FRONT_COS


## Ray vs the shield plate as an oriented box in the kit's rest space (u across, v up, w out of the face).
func _shield_ray_t(o: Vector3, d: Vector3, max_t: float) -> float:
	if not _kit_parts.has("LeftForeArm__RiotShield"):
		return -1.0
	var mi := _kit_parts["LeftForeArm__RiotShield"] as MeshInstance3D
	if mi == null or not is_instance_valid(mi) or not mi.is_visible_in_tree() or mi.mesh == null:
		return -1.0
	var inv := mi.global_transform.affine_inverse()
	var lo := inv * o
	var ld := inv.basis * d
	var c := mi.mesh.get_aabb().get_center()
	var axes := [Vector3(-cos(SHIELD_GUARD_YAW), 0.0, -sin(SHIELD_GUARD_YAW)), Vector3.UP, Vector3(sin(SHIELD_GUARD_YAW), 0.0, -cos(SHIELD_GUARD_YAW))]
	var half := [0.29, 0.49, 0.055]
	var t0 := 0.0
	var t1 := max_t
	for i in 3:
		var ax: Vector3 = axes[i]
		var p := (lo - c).dot(ax)
		var dd := ld.dot(ax)
		var hw: float = half[i]
		if absf(dd) < 1e-8:
			if p < -hw or p > hw:
				return -1.0
		else:
			var ta := (-hw - p) / dd
			var tb := (hw - p) / dd
			if ta > tb:
				var tmp := ta
				ta = tb
				tb = tmp
			t0 = maxf(t0, ta)
			t1 = minf(t1, tb)
			if t0 > t1:
				return -1.0
	return t0


func _tick_shield(delta: float) -> void:
	if _shield_open_t > 0.0:
		_shield_open_t -= delta
	var want := 0.0
	if not dead and not _shield_broken and _shield_hp > 0.0 and not is_crawler and not dismembered.has("ARM_L"):
		want = 1.0
		if state == State.STAGGER or state == State.TRIPPED or shock_timer > 0.0 or _shield_open_t > 0.0:
			want = 0.30 # dipped: the torso is open
		if state == State.KNOCKDOWN:
			want = 0.0
	_shield_guard = move_toward(_shield_guard, want, delta * (3.2 if want > _shield_guard else 6.5))


func _on_shield_hit(pos: Vector3, dir: Vector3) -> void:
	if VFXManager.instance:
		VFXManager.instance.spawn_parry_sparks(pos, (-dir + Vector3.UP * 0.3).normalized())
		VFXManager.instance.spawn_parry_sparks(pos, (-dir).normalized())
	if impact_audio and _sfx_shield_clang:
		impact_audio.stream = _sfx_shield_clang
		impact_audio.pitch_scale = randf_range(0.86, 1.06)
		impact_audio.volume_db = 2.0
		impact_audio.play()
	_armor_flinch = maxf(_armor_flinch, 0.45)
	if sk_mod and sk_mod is ZombieSkeletonModifier:
		(sk_mod as ZombieSkeletonModifier).add_spring_impulse(spine2_bone, Vector3(-2.5, 0.0, 0.0))


func _shatter_shield(dir: Vector3) -> void:
	if _shield_broken:
		return
	_shield_broken = true
	_shield_hp = 0.0
	_shield_guard = 0.0
	var mi := _kit_parts.get("LeftForeArm__RiotShield") as MeshInstance3D
	if mi and is_instance_valid(mi) and mi.visible:
		var away := Vector3(dir.x, 0.0, dir.z)
		away = away.normalized() if away.length_squared() > 1e-4 else -Vector3(sin(rotation.y), 0.0, cos(rotation.y))
		_spawn_debris([mi], away * 3.2 + Vector3.UP * 2.6 + global_transform.basis.x * randf_range(-1.0, 1.0), 7.0)
		mi.visible = false
	if impact_audio:
		var st := _sfx_helmet_break if _sfx_helmet_break else _sfx_shield_clang
		if st:
			impact_audio.stream = st
			impact_audio.pitch_scale = 0.72
			impact_audio.volume_db = 4.0
			impact_audio.play()
	if VFXManager.instance:
		var p := _part_world_center(mi) if mi else face_focus_position()
		VFXManager.instance.spawn_parry_sparks(p, Vector3.UP)
		VFXManager.instance.spawn_tinted_mist(p, Vector3.UP, Color(0.75, 0.78, 0.80, 0.5), 0.9)
	if not dead and state != State.KNOCKDOWN:
		_release_token()
		_drop_grab()
		state = State.STAGGER
		state_timer = 1.0
		_react_local = Vector3(0.0, 0.0, -1.0)
	if target and is_instance_valid(target) and target.has_signal("score_event"):
		target.emit_signal("score_event", "SHIELD BROKEN", 40)


## Bone-space -> world transform of a skinned body part that rides a single bone (the tactical body's winter helmet).
func _skinned_world_xf(mi: MeshInstance3D, bone: int) -> Transform3D:
	var bind := Transform3D.IDENTITY
	var found := false
	if mi.skin:
		for i in mi.skin.get_bind_count():
			var bb := mi.skin.get_bind_bone(i)
			if bb == bone or (bb < 0 and skeleton.find_bone(mi.skin.get_bind_name(i)) == bone):
				bind = mi.skin.get_bind_pose(i)
				found = true
				break
	if not found:
		bind = skeleton.get_bone_global_rest(bone).affine_inverse() * (skeleton.global_transform.affine_inverse() * mi.global_transform)
	return skeleton.global_transform * skeleton.get_bone_global_pose(bone) * bind


## Helmet knocked clean off: hide it, throw a tumbling physical copy up and back, stagger. Headshots are lethal from here.
func _knock_off_helmet(pos: Vector3, dir: Vector3) -> void:
	if _helmet_knocked:
		return
	_helmet_knocked = true
	_helmet_hp = 0.0
	var parts: Array = []
	var xfo := {}
	for pn in ["Head__BallisticHelmet", "Head__Helmet", "Head__Visor", "Head__WelderMask", "Head__WelderVisor"]:
		if _kit_parts.has(pn) and is_instance_valid(_kit_parts[pn]) and (_kit_parts[pn] as Node3D).visible:
			parts.append(_kit_parts[pn])
	if parts.is_empty() and skeleton and head_bone >= 0:
		for bmi in _body_meshes:
			if is_instance_valid(bmi) and bmi.visible:
				var ln := str(bmi.name).to_lower()
				if "winterhelmet" in ln or ln.begins_with("skigoggle"):
					parts.append(bmi)
					xfo[bmi] = _skinned_world_xf(bmi, head_bone)
	var back := Vector3(dir.x, 0.0, dir.z)
	back = back.normalized() if back.length_squared() > 1e-4 else -Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	if not parts.is_empty():
		_spawn_debris(parts, back * 2.4 + Vector3.UP * 3.6 + global_transform.basis.x * randf_range(-0.8, 0.8), 1.6, xfo)
		for p in parts:
			(p as Node3D).visible = false
	if impact_audio and _sfx_helmet_break:
		impact_audio.stream = _sfx_helmet_break
		impact_audio.pitch_scale = randf_range(0.92, 1.05)
		impact_audio.volume_db = 3.0
		impact_audio.play()
	if VFXManager.instance:
		VFXManager.instance.spawn_parry_sparks(pos, (Vector3.UP - back * 0.4).normalized())
		VFXManager.instance.spawn_parry_sparks(pos, (-back + Vector3.UP * 0.2).normalized())
	if sk_mod and sk_mod is ZombieSkeletonModifier:
		var sm := sk_mod as ZombieSkeletonModifier
		sm.add_spring_impulse(head_bone, Vector3(-12.0, randf_range(-5.0, 5.0), 0.0))
		sm.add_spring_impulse(neck_bone, Vector3(-6.0, 0.0, 0.0))
	if not dead and state != State.KNOCKDOWN and state != State.CHARGE and state != State.LEAP:
		_release_token()
		_drop_grab()
		state = State.STAGGER
		state_timer = maxf(state_timer, 0.55 if is_boss else 0.75)
		_react_local = Vector3(0.0, 0.0, -1.0)
	if target and is_instance_valid(target) and target.has_signal("score_event"):
		target.emit_signal("score_event", "HELMET OFF", 25)


## Physical debris copy of kit / body parts (shield, helmet) that tumbles away and despawns.
func _spawn_debris(nodes: Array, lin_vel: Vector3, mass: float, xf_override: Dictionary = {}) -> void:
	var host: Node = get_parent() if get_parent() else self
	var items: Array = []
	var center := Vector3.ZERO
	for nd in nodes:
		var mi := nd as MeshInstance3D
		if mi == null or not is_instance_valid(mi) or mi.mesh == null:
			continue
		var gxf: Transform3D = xf_override.get(mi, mi.global_transform)
		items.append([mi, gxf])
		center += gxf * mi.mesh.get_aabb().get_center()
	if items.is_empty():
		return
	center /= float(items.size())
	var rb := RigidBody3D.new()
	rb.name = "Debris_%s" % variant_label().replace(" ", "")
	rb.mass = mass
	rb.collision_layer = 0
	rb.collision_mask = 1
	rb.angular_damp = 0.6
	host.add_child(rb)
	rb.global_transform = Transform3D(Basis.IDENTITY, center)
	var ext := 0.06
	for it in items:
		var src := it[0] as MeshInstance3D
		var m := MeshInstance3D.new()
		m.mesh = src.mesh
		for si in src.mesh.get_surface_count():
			var mat := src.get_active_material(si)
			if mat:
				m.set_surface_override_material(si, mat)
		m.layers = src.layers
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if not OS.has_feature("web") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rb.add_child(m)
		m.global_transform = it[1]
		var gxf2: Transform3D = it[1]
		ext = maxf(ext, src.mesh.get_aabb().size.length() * 0.5 * gxf2.basis.get_scale().x)
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = clampf(ext * 0.42, 0.08, 0.32)
	cs.shape = sh
	rb.add_child(cs)
	rb.linear_velocity = lin_vel
	rb.angular_velocity = Vector3(randf_range(-10.0, 10.0), randf_range(-6.0, 6.0), randf_range(-10.0, 10.0))
	var wr: WeakRef = weakref(rb)
	get_tree().create_timer(16.0).timeout.connect(func():
		var o = wr.get_ref()
		if o != null and is_instance_valid(o):
			(o as Node).queue_free())


## Progressive late-wave toughness (called by game_manager on spawn). Wave 3-8: +10% HP per wave, wave 9+: +14% per wave,
## capped (2.0x for armoured heavies, 2.8x for the rest) so AP rounds and upgraded weapons stay punchy. Slightly faster too.
func apply_wave_scaling(wave_num: int) -> void:
	if wave_num < 3 or wave_scale_applied == wave_num:
		return
	var steps_a := clampi(wave_num - 2, 0, 6)
	var steps_b := maxi(0, wave_num - 8)
	var k := 1.0 + 0.10 * float(steps_a) + 0.14 * float(steps_b)
	k = minf(k, 2.0 if (_is_heavy() or variant == Variant.SHIELD_TROOPER) else 2.8)
	var prev := _wave_hp_k
	var frac := health / maxf(max_health, 1.0)
	max_health = max_health / prev * k
	health = max_health * frac
	var armor_k := sqrt(k / prev)
	_helmet_hp *= armor_k
	_helmet_max *= armor_k
	_shield_hp *= armor_k
	_shield_max *= armor_k
	_back_tank_hp *= armor_k
	var prev_agg := minf(0.12, 0.012 * float(maxi(0, wave_scale_applied - 2)))
	var agg := minf(0.12, 0.012 * float(wave_num - 2))
	move_speed *= (1.0 + agg) / (1.0 + prev_agg)
	_windup_dur *= (1.0 - agg * 0.6) / (1.0 - prev_agg * 0.6)
	_wave_hp_k = k
	wave_scale_applied = wave_num


# ---------------------------------------------------------------------------------------------------------------------
# THE RAVAGER: leaping bone-scythe apex predator boss
# ---------------------------------------------------------------------------------------------------------------------

func make_boss_ravager() -> void:
	is_boss = true
	boss_archetype = "ravager"
	if rig_root == null:
		if not ready.is_connected(make_boss_ravager):
			ready.connect(make_boss_ravager, CONNECT_ONE_SHOT)
		return
	rig_root.scale = Vector3.ONE * 1.42
	_model_scale_val = 1.14 * 1.42
	var k := clampf(_wave_hp_k, 1.0, 2.2)
	max_health = 1550.0 * k
	health = max_health
	_helmet_hp = 0.0
	_helmet_max = 0.0
	move_speed = 3.25
	attack_damage = 32.0
	poise_max = 320.0
	_windup_dur = 0.36
	_strike_dur = 0.13
	_recover_dur = 0.40
	_trigger_range = 2.7
	_lunge_speed = 7.5
	_chest_armor_mult = 0.62
	_impulse_scale = 0.22
	kill_points = 600
	_special_cd = 1.4
	if _body_col and is_instance_valid(_body_col) and _body_col.shape is CapsuleShape3D:
		var cap := (_body_col.shape as CapsuleShape3D).duplicate() as CapsuleShape3D
		cap.radius = 0.50
		cap.height = 2.35
		_body_col.shape = cap
		_body_col.position = Vector3(0.0, cap.height * 0.5, 0.0)
	for bmi in _body_meshes:
		if is_instance_valid(bmi):
			var ln := str(bmi.name).to_lower()
			if ln.begins_with("skigoggle") or "winterhelmet" in ln:
				bmi.visible = false
	if skeleton:
		var attach := {}
		for ka in _kit_attachments:
			if is_instance_valid(ka):
				attach[ka.bone_idx] = ka
		_attach_kit_scene(RAVAGER_KIT_PATH, attach)
	if _tele_audio == null:
		_tele_audio = AudioStreamPlayer3D.new()
		_tele_audio.unit_size = 8.0
		_tele_audio.max_distance = 34.0
		_tele_audio.volume_db = 5.0
		_tele_audio.attenuation_filter_cutoff_hz = 12000.0
		add_child(_tele_audio)
	_ensure_extra_audio()
	_play_tele(_sfx_stalker_roar if _sfx_stalker_roar else _sfx_butcher_roar, 1.0 if _sfx_stalker_roar else 0.74, 7.0)


func _ravager_landing() -> void:
	var fwd := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	if CombatDirector.instance:
		CombatDirector.instance.ground_slam(global_position + fwd * 0.7, 3.0, 30.0, self)
	_smash_cd = 0.0
	_smash_props(fwd, 2.6)
	if impact_audio and _sfx_siege_stomp:
		impact_audio.stream = _sfx_siege_stomp
		impact_audio.pitch_scale = randf_range(1.05, 1.15)
		impact_audio.volume_db = 5.0
		impact_audio.play()
	if target and is_instance_valid(target) and "trauma" in target:
		var d := global_position.distance_to(target.global_position)
		target.trauma = minf(1.0, float(target.trauma) + 0.35 * clampf(1.0 - d / 9.0, 0.0, 1.0))


## Charging / leaping bodies plough straight through mall glass, display tables and crates.
func _smash_props(dir: Vector3, radius: float = SMASH_RADIUS) -> void:
	if _smash_cd > 0.0 or not is_inside_tree():
		return
	_smash_cd = 0.10
	var fwd := Vector3(dir.x, 0.0, dir.z)
	if fwd.length_squared() < 1e-4:
		fwd = Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	get_tree().call_group("destructible_props", "smash_by_charge", global_position + Vector3(0, 0.8, 0), radius, fwd.normalized())


# ---------------------------------------------------------------------------------------------------------------------
# THE SURGEON (bio-architect, dash-slash + cryo-acid mist, serum-tank weak point) and INCINERATOR X-09 (hazmat
# scorcher, sweeping napalm jet + molten slag lob, explosive fuel-pack weak point). Shared multi-phase plumbing below
# also drives the Warden / Ravager phase-2 escalations.
# ---------------------------------------------------------------------------------------------------------------------

const BOSS_PHASE2_AT := {"warden": 0.50, "ravager": 0.50, "surgeon": 0.50, "incinerator": 0.45}
const SERUM_TEAL := Color(0.08, 0.95, 0.76)
const NAPALM_ORANGE := Color(1.0, 0.46, 0.10)


func make_boss_surgeon() -> void:
	is_boss = true
	boss_archetype = "surgeon"
	if rig_root == null:
		if not ready.is_connected(make_boss_surgeon):
			ready.connect(make_boss_surgeon, CONNECT_ONE_SHOT)
		return
	rig_root.scale = Vector3.ONE * 1.36
	_model_scale_val = 1.02 * 1.36
	var k := clampf(_wave_hp_k, 1.0, 2.2)
	max_health = 1450.0 * k
	health = max_health
	_boss_wp_max = max_health * 0.30
	_boss_wp_hp = _boss_wp_max
	_helmet_hp = 0.0
	_helmet_max = 0.0
	move_speed = 2.85
	attack_damage = 27.0
	poise_max = 300.0
	_windup_dur = 0.40
	_strike_dur = 0.14
	_recover_dur = 0.42
	_trigger_range = 2.4
	_lunge_speed = 6.5
	_chest_armor_mult = 0.85
	_impulse_scale = 0.24
	kill_points = 650
	_special_cd = 2.2
	_boss_alt_cd = 5.0
	_boss_resize_capsule(0.46, 2.30)
	# The Patient body may arrive wearing its own kit: strip it for the surgeon's (as the Incinerator sheds the riot kit)
	for pn in _kit_parts.keys():
		var old := _kit_parts[pn] as Node
		if old and is_instance_valid(old):
			old.queue_free()
	_kit_parts.clear()
	_kit_skinned.clear()
	_attach_boss_kit(SURGEON_KIT_PATH)
	_setup_wp_glow("Spine2__SerumTanks", "surgeonglass", SERUM_TEAL, 0.45)
	_ensure_tele_audio()
	_play_tele(_sfx_scream if _sfx_scream else _sfx_butcher_roar, 0.62, 6.0)


func make_boss_incinerator() -> void:
	is_boss = true
	boss_archetype = "incinerator"
	if rig_root == null:
		if not ready.is_connected(make_boss_incinerator):
			ready.connect(make_boss_incinerator, CONNECT_ONE_SHOT)
		return
	rig_root.scale = Vector3.ONE * 1.48
	_model_scale_val = 1.14 * 1.48
	var k := clampf(_wave_hp_k, 1.0, 2.2)
	max_health = 1900.0 * k
	health = max_health
	_boss_wp_max = max_health * 0.32
	_boss_wp_hp = _boss_wp_max
	_helmet_hp = 0.0
	_helmet_max = 0.0
	move_speed = 2.15
	attack_damage = 34.0
	poise_max = 420.0
	_windup_dur = 0.55
	_trigger_range = 2.6
	_chest_armor_mult = 0.72
	_impulse_scale = 0.18
	kill_points = 700
	_special_cd = 3.0
	_boss_alt_cd = 4.0
	_slam_cd = 2.0
	_boss_resize_capsule(0.52, 2.35)
	# The Bruiser body arrives wearing the riot kit: strip it for the hazmat kit (headgear is already hidden)
	for pn in _kit_parts.keys():
		var old := _kit_parts[pn] as Node
		if old and is_instance_valid(old):
			old.queue_free()
	_kit_parts.clear()
	_kit_skinned.clear()
	for bmi in _body_meshes:
		if is_instance_valid(bmi):
			var ln := str(bmi.name).to_lower()
			if ln.begins_with("skigoggle") or "winterhelmet" in ln or "helmet" in ln:
				bmi.visible = false
	_attach_boss_kit(INCINERATOR_KIT_PATH)
	_setup_wp_glow("Spine2__FuelBackpack", "incinvisor", NAPALM_ORANGE, 0.9)
	_ensure_tele_audio()
	_play_tele(_sfx_siege_vent if _sfx_siege_vent else _sfx_butcher_roar, 0.70, 7.0)


func _boss_resize_capsule(r: float, h: float) -> void:
	if _body_col and is_instance_valid(_body_col) and _body_col.shape is CapsuleShape3D:
		var cap := (_body_col.shape as CapsuleShape3D).duplicate() as CapsuleShape3D
		cap.radius = r
		cap.height = h
		_body_col.shape = cap
		_body_col.position = Vector3(0.0, cap.height * 0.5, 0.0)


func _attach_boss_kit(path: String) -> void:
	if skeleton == null:
		return
	var attach := {}
	for ka in _kit_attachments:
		if is_instance_valid(ka):
			attach[ka.bone_idx] = ka
	_attach_kit_scene(path, attach)


func _ensure_tele_audio() -> void:
	_ensure_extra_audio()
	if _tele_audio == null:
		_tele_audio = AudioStreamPlayer3D.new()
		_tele_audio.unit_size = 8.0
		_tele_audio.max_distance = 34.0
		_tele_audio.volume_db = 5.0
		_tele_audio.attenuation_filter_cutoff_hz = 12000.0
		add_child(_tele_audio)


## Per-instance emissive copies of only the surfaces of `part` whose material name contains `key`.
func _setup_wp_glow(part: String, key: String, col: Color, energy: float) -> void:
	if not _kit_parts.has(part):
		return
	var mi := _kit_parts[part] as MeshInstance3D
	if mi == null or mi.mesh == null:
		return
	for si in mi.mesh.get_surface_count():
		var src := mi.get_active_material(si) as BaseMaterial3D
		if src == null or not (key in str(src.resource_name).to_lower()):
			continue
		var m := src.duplicate() as BaseMaterial3D
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = energy
		if m.albedo_texture and m.emission_texture == null:
			m.emission_texture = m.albedo_texture
		mi.set_surface_override_material(si, m)
		_boss_wp_mats.append(m)


func _boss_wp_world_pos() -> Vector3:
	var pn := str(BOSS_WP_PARTS.get(boss_archetype, ""))
	if pn != "" and _kit_parts.has(pn) and is_instance_valid(_kit_parts[pn]):
		return _part_world_center(_kit_parts[pn])
	var sc := rig_root.scale.x if rig_root else 1.0
	return global_position + Vector3(0.0, 1.45 * sc, 0.0) - Vector3(sin(rotation.y), 0.0, cos(rotation.y)) * 0.32 * sc


func _boss_nozzle_pos() -> Vector3:
	var fwd := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	if _kit_parts.has("RightHand__FlameNozzle") and is_instance_valid(_kit_parts["RightHand__FlameNozzle"]):
		var p := _part_world_center(_kit_parts["RightHand__FlameNozzle"])
		# The hand swings with the gait; keep the jet origin at chest height in front of the body
		return Vector3(p.x, maxf(p.y, global_position.y + 1.25), p.z) + fwd * 0.30
	var sc := rig_root.scale.x if rig_root else 1.0
	return global_position + Vector3(0.0, 1.35 * sc, 0.0) + fwd * 0.8


func _is_boss_wp_hit(hpos: Vector3, hdir: Vector3) -> bool:
	var pn := str(BOSS_WP_PARTS.get(boss_archetype, ""))
	if boss_wp_broken or pn == "" or not _kit_parts.has(pn):
		return false
	var part := _kit_parts[pn] as Node3D
	if part == null or not is_instance_valid(part) or not part.visible:
		return false
	var tc := _part_world_center(part)
	var sc := rig_root.scale.x if rig_root else 1.0
	if hpos.distance_to(tc) < 0.30 * sc:
		return true
	# Anything striking the upper back from behind finds the canisters / fuel cylinders
	var fwd := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	return hdir.normalized().dot(fwd) > 0.30 and hpos.y > global_position.y + (tc.y - global_position.y) * 0.62


func _on_boss_wp_hit(pos: Vector3, hd_world: Vector3) -> void:
	if VFXManager.instance:
		VFXManager.instance.spawn_parry_sparks(pos, (-hd_world + Vector3.UP * 0.5).normalized())
		var tint := Color(SERUM_TEAL.r, SERUM_TEAL.g, SERUM_TEAL.b, 0.65) if boss_archetype == "surgeon" else Color(1.0, 0.55, 0.15, 0.7)
		VFXManager.instance.spawn_tinted_mist(pos, (-hd_world + Vector3.UP).normalized(), tint, 0.9)
	if impact_audio and _sfx_siege_vent and not impact_audio.playing:
		impact_audio.stream = _sfx_siege_vent
		impact_audio.pitch_scale = randf_range(1.6, 1.9)
		impact_audio.volume_db = -4.0
		impact_audio.play()
	if target and is_instance_valid(target) and target.has_signal("score_event") and _boss_wp_hp > 0.0:
		target.emit_signal("score_event", "WEAK SPOT", 10)


func _rupture_boss_wp() -> void:
	if boss_wp_broken or dead:
		return
	boss_wp_broken = true
	_boss_wp_hp = 0.0
	var wp := _boss_wp_world_pos()
	_drop_grab()
	_release_token()
	_special = ""
	_boss_dash = false
	if CombatDirector.instance:
		CombatDirector.instance.cancel_slam_telegraph(self)
	state = State.STAGGER
	poise = 0.0
	_react_local = Vector3(0.0, 0.0, 1.0)
	if boss_archetype == "surgeon":
		# CRYO BURST: the canisters shatter, flash-freezing the Surgeon in place (2.2 s) and opening a +45% damage window
		state_timer = 2.2
		poise_immunity = 2.3
		_boss_vuln_t = 3.6
		for m in _boss_wp_mats:
			if m:
				m.emission_energy_multiplier = 0.04
				m.albedo_color = Color(0.32, 0.36, 0.36)
		if VFXManager.instance:
			for k in range(8):
				var a := TAU * float(k) / 8.0
				var d := Vector3(cos(a), 0.45, sin(a)).normalized()
				VFXManager.instance.spawn_tinted_mist(wp + d * 0.15, d, Color(0.55, 1.0, 0.95, 0.8), 1.7)
			VFXManager.instance.spawn_parry_sparks(wp, Vector3.UP)
		if CombatDirector.instance:
			CombatDirector.instance.spawn_acid_pool(global_position, 2.0, 5.0)
		_play_tele(_sfx_siege_vent, 1.35, 7.0)
		if target and is_instance_valid(target) and target.has_signal("score_event"):
			target.emit_signal("score_event", "SERUM TANKS RUPTURED", 150)
	else:
		# MASSIVE CHAIN DETONATION: the napalm pack goes up, shredding the crowd, chunking the Incinerator, 2.5 s stagger
		state_timer = 2.5
		poise_immunity = 2.6
		_boss_vuln_t = 3.0
		_vent_timer = 0.0
		if _kit_parts.has("Spine2__FuelBackpack") and is_instance_valid(_kit_parts["Spine2__FuelBackpack"]):
			(_kit_parts["Spine2__FuelBackpack"] as Node3D).visible = false
		if CombatDirector.instance:
			CombatDirector.instance.tank_blast(wp, 5.2, 140.0, self)
		health = maxf(1.0, health - max_health * 0.12)
		if target and is_instance_valid(target) and target.has_method("_spawn_hazard_pool"):
			target._spawn_hazard_pool("fire", Vector3(global_position.x, global_position.y + 0.02, global_position.z), 6.0, 2.6)
		if target and is_instance_valid(target) and target.has_signal("score_event"):
			target.emit_signal("score_event", "FUEL PACK DETONATED", 200)
	if target and is_instance_valid(target) and "trauma" in target and global_position.distance_to(target.global_position) < 12.0:
		target.trauma = minf(1.0, float(target.trauma) + 0.30)
	_enter_boss_phase2()


func _enter_boss_phase2() -> void:
	if boss_phase >= 2 or dead or not is_boss:
		return
	boss_phase = 2
	match boss_archetype:
		"warden":
			# ENRAGED JUGGERNAUT: the riot plate cracks (body shots bite harder), but he hunts faster, hits harder and
			# chains wider shockwave slams
			move_speed *= 1.22
			attack_damage *= 1.15
			_lunge_speed *= 1.25
			_windup_dur *= 0.85
			_recover_dur *= 0.80
			_chest_armor_mult = maxf(_chest_armor_mult, WARDEN_PHASE2_ARMOR)
			_slam_cd = 0.0
		"ravager":
			move_speed *= 1.10
			_windup_dur *= 0.80
			_special_cd = minf(_special_cd, 0.8)
		"surgeon":
			move_speed *= 1.22
			_special_cd = minf(_special_cd, 1.2)
			_boss_alt_cd = minf(_boss_alt_cd, 2.0)
		"incinerator":
			move_speed *= 1.18
			attack_damage *= 1.12
			_boss_alt_cd = minf(_boss_alt_cd, 2.0)
	_ensure_tele_audio()
	if boss_archetype == "warden":
		_warden_rage_roar()
		_play_tele(_sfx_stalker_roar if _sfx_stalker_roar else _sfx_butcher_roar, 0.86, 8.0)
	else:
		_boss_rage_roar() # (voices the roar itself when it really roars: after the stagger window, if it is reeling)
	if VFXManager.instance:
		var chest := global_position + Vector3(0.0, 1.5 * (rig_root.scale.x if rig_root else 1.0), 0.0)
		for k in range(3):
			VFXManager.instance.spawn_parry_sparks(chest + Vector3(randf_range(-0.3, 0.3), randf_range(-0.2, 0.3), randf_range(-0.3, 0.3)), Vector3.UP)
	if target and is_instance_valid(target) and "trauma" in target and global_position.distance_to(target.global_position) < 16.0:
		target.trauma = minf(1.0, float(target.trauma) + 0.28)


## Warden phase 2: he plants his boots and roars, and the riot visor bursts off his face with it. The helmet shell stays
## on (it still has to be knocked off); only the glass goes. Planted for the length of the roar, as open as any special.
func _warden_rage_roar() -> void:
	if dead or is_crawler:
		return
	var free := state == State.CHASE or state == State.WINDUP or state == State.RECOVER or state == State.STRIKE
	if free or (state == State.SPECIAL and (_special == "slam" or _special == "charge")):
		_drop_grab()
		_release_token()
		if CombatDirector.instance:
			CombatDirector.instance.cancel_slam_telegraph(self)
		_combo_left = 0
		strike_hit_done = true
		_start_special("boss_roar", 1.35)
	var glass := _kit_parts.get("Head__Visor") as MeshInstance3D
	if glass != null and is_instance_valid(glass) and glass.visible and not _helmet_knocked:
		var fwd := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
		_spawn_debris([glass], fwd * 3.2 + Vector3.UP * 2.4 + global_transform.basis.x * randf_range(-1.0, 1.0), 0.5)
		glass.visible = false
		var at := face_focus_position()
		if VFXManager.instance:
			VFXManager.instance.spawn_tinted_mist(at + fwd * 0.12, fwd, Color(0.80, 0.86, 0.90, 0.55), 0.9)
			VFXManager.instance.spawn_parry_sparks(at + fwd * 0.10, (fwd + Vector3.UP * 0.4).normalized())
		if impact_audio and _sfx_visor:
			impact_audio.stream = _sfx_visor
			impact_audio.pitch_scale = randf_range(0.86, 0.94)
			impact_audio.volume_db = 3.0
			impact_audio.play()
	if sk_mod and sk_mod is ZombieSkeletonModifier:
		var sm := sk_mod as ZombieSkeletonModifier
		sm.add_pelvis_drop(-2.0)
		sm.add_spring_impulse(head_bone, Vector3(-8.0, 0.0, 0.0))
		sm.add_spring_impulse(spine2_bone, Vector3(-4.0, 0.0, 0.0))


## Phase 2 for the Ravager, Surgeon and Incinerator: planted, chest heaved out and roaring for the length of the special
## (as open as any of them). One in the middle of a dash, leap or jet finishes it first; one knocked reeling by its own
## weak point rupturing roars as soon as it has its feet back (the stagger window comes first).
func _boss_rage_roar() -> void:
	if dead or is_crawler:
		return
	var free := state == State.CHASE or state == State.WINDUP or state == State.RECOVER or state == State.STRIKE
	if not free:
		_boss_roar_pending = true # (_tick_boss_systems fires it the moment it is back on the hunt)
		return
	_boss_roar_pending = false
	_drop_grab()
	_release_token()
	if CombatDirector.instance:
		CombatDirector.instance.cancel_slam_telegraph(self)
	_combo_left = 0
	strike_hit_done = true
	_start_special("boss_roar", 1.2)
	_ensure_tele_audio()
	if boss_archetype == "ravager":
		_play_tele(_sfx_stalker_roar if _sfx_stalker_roar else _sfx_butcher_roar, 1.08, 8.0)
	elif boss_archetype == "surgeon":
		_play_tele(_sfx_scream if _sfx_scream else _sfx_butcher_roar, 0.58, 8.0)
	else:
		_play_tele(_sfx_butcher_roar if _sfx_butcher_roar else _sfx_siege_vent, 0.66, 8.0)
	if sk_mod and sk_mod is ZombieSkeletonModifier:
		var sm := sk_mod as ZombieSkeletonModifier
		sm.add_pelvis_drop(-1.6)
		sm.add_spring_impulse(head_bone, Vector3(-7.0, 0.0, 0.0))
		sm.add_spring_impulse(spine2_bone, Vector3(-3.5, 0.0, 0.0))


## Boss / high-value-target per-frame upkeep (runs before the dead early-out so a lobbed slag glob still lands).
func _tick_boss_systems(delta: float) -> void:
	if _slag_live:
		_tick_slag(delta)
	if high_value_target:
		_tick_hvt()
	if not is_boss or dead:
		return
	if _boss_vuln_t > 0.0:
		_boss_vuln_t -= delta
	if _boss_alt_cd > 0.0:
		_boss_alt_cd -= delta
	if boss_phase == 1 and health < max_health * float(BOSS_PHASE2_AT.get(boss_archetype, 0.5)):
		_enter_boss_phase2()
	elif _boss_roar_pending and state == State.CHASE and _rise_t < 0.0:
		_boss_rage_roar()
	var t := float(Time.get_ticks_msec()) * 0.001 + anim_phase
	if not boss_wp_broken and not _boss_wp_mats.is_empty():
		var dmg_k := 1.0 - boss_weakpoint_frac()
		var e := 0.42 + 0.16 * sin(t * (2.2 + 5.0 * dmg_k)) + 0.6 * dmg_k
		if boss_archetype == "incinerator":
			e = 0.6 + 0.4 * absf(sin(t * (3.0 + 7.0 * dmg_k))) + 1.0 * dmg_k # pressure gauge needle hammering into the red
		if state == State.SPECIAL and (_special == "surgeon_mist" or _special == "surgeon_dash" or _special == "incin_jet"):
			e *= 1.6
		for m in _boss_wp_mats:
			if m:
				m.emission_energy_multiplier = e
	_boss_fx_t -= delta
	if boss_phase == 2 and _boss_fx_t <= 0.0 and VFXManager.instance:
		var web := OS.has_feature("web")
		if boss_archetype == "incinerator":
			# MELTDOWN: venting embers off the shoulders / scorched pack
			_boss_fx_t = randf_range(0.18, 0.30) if web else randf_range(0.08, 0.14)
			var sc := rig_root.scale.x if rig_root else 1.0
			var p := global_position + Vector3(randf_range(-0.35, 0.35) * sc, randf_range(1.2, 1.7) * sc, randf_range(-0.3, 0.2) * sc)
			VFXManager.instance.spawn_tinted_mist(p, (Vector3.UP + Vector3(randf_range(-0.3, 0.3), 0.0, randf_range(-0.3, 0.3))).normalized(),
				Color(1.0, 0.42, 0.08, 0.7), 0.55)
			if randf() < 0.25:
				VFXManager.instance.spawn_parry_sparks(p, Vector3.UP)
		elif boss_archetype == "surgeon":
			# SURGEON OVERDRIVE: erratic cryo-acid bursts (small pooled acid patches) while it hunts
			_boss_fx_t = randf_range(2.6, 4.4)
			if CombatDirector.instance and state == State.CHASE:
				var off := Vector3(randf_range(-1.6, 1.6), 0.0, randf_range(-1.6, 1.6))
				CombatDirector.instance.spawn_acid_pool(global_position + off, 1.25, 3.4)
				VFXManager.instance.spawn_tinted_mist(global_position + off + Vector3(0.0, 0.3, 0.0), Vector3.UP, Color(0.45, 1.0, 0.85, 0.7), 1.1)
		else:
			_boss_fx_t = 1.0


## Telegraphed boss openers. Returns true when a special started.
func _boss_opener(dist: float, dy: float) -> bool:
	match boss_archetype:
		"surgeon":
			if _special_cd <= 0.0 and absf(dy) < 1.4 and dist > 3.2 and dist < 11.5 and is_on_floor() and _request_token():
				_start_special("surgeon_dash", 0.55)
				return true
			if _boss_alt_cd <= 0.0 and dist < 10.0 and absf(dy) < 2.5:
				_start_special("surgeon_mist", 0.75 if boss_phase == 1 else 0.50)
				return true
		"incinerator":
			if _special_cd <= 0.0 and absf(dy) < 1.8 and dist > 2.0 and dist < 8.5:
				_start_special("incin_jet", 0.75)
				return true
			if _boss_alt_cd <= 0.0 and dist > 4.5 and dist < 18.0:
				_start_special("incin_slag", 0.62)
				return true
	return false


func _tick_boss_special(delta: float, dir_to_player: Vector3, dist: float, dy_player: float) -> void:
	var su := clampf(1.0 - state_timer / maxf(_special_dur, 0.01), 0.0, 1.0)
	var web := OS.has_feature("web")
	_jet_tick -= delta
	match _special:
		"surgeon_dash", "surgeon_mist":
			# Crouched cryo-hiss: the canisters vent teal vapour while it coils
			if _jet_tick <= 0.0 and VFXManager.instance and not boss_wp_broken:
				_jet_tick = 0.16 if web else 0.08
				var wp := _boss_wp_world_pos()
				VFXManager.instance.spawn_tinted_mist(wp + Vector3(0.0, 0.25, 0.0), (Vector3.UP + Vector3(randf_range(-0.5, 0.5), 0.0, randf_range(-0.5, 0.5))).normalized(),
					Color(0.45, 1.0, 0.88, 0.6), 0.5 + 0.6 * su)
		"incin_jet":
			# Ignition telegraph: the igniter flares bright orange and spits embers before the jet lights
			var nz := _boss_nozzle_pos()
			if _jet_tick <= 0.0 and VFXManager.instance:
				_jet_tick = 0.10 if web else 0.05
				VFXManager.instance.spawn_tinted_mist(nz, (Vector3(sin(rotation.y), 0.0, cos(rotation.y)) + Vector3.UP * 0.4).normalized(), Color(1.0, 0.55, 0.12, 0.75), 0.35 + 0.5 * su)
				if randf() < 0.35:
					VFXManager.instance.spawn_parry_sparks(nz, Vector3.UP)
			_boss_jet_light(nz, 1.2 + 4.0 * su)
		"incin_jet_fire":
			_tick_napalm_jet(delta, su, dist, dy_player)


func _boss_jet_light(pos: Vector3, energy: float) -> void:
	if OS.has_feature("web"):
		return # WebGL2: emissive / particle read only, no extra dynamic light
	if _tele_light == null:
		_tele_light = OmniLight3D.new()
		_tele_light.name = "NapalmLight"
		_tele_light.omni_range = 6.0
		_tele_light.omni_attenuation = 1.3
		_tele_light.shadow_enabled = false
		_tele_light.light_cull_mask = 0xFFFFD
		_tele_light.light_volumetric_fog_energy = 0.9
		add_child(_tele_light)
	_tele_light.light_color = Color(1.0, 0.50, 0.15)
	_tele_light.visible = energy > 0.01
	_tele_light.global_position = pos
	_tele_light.light_energy = energy


func _tick_napalm_jet(delta: float, su: float, _dist: float, _dy: float) -> void:
	# 1.6 s sweeping flame cone: the body yaws across the player's position; cover or a sprint out of the arc dodges it
	var sweep := 0.62 if boss_phase == 1 else 0.85
	var yaw := _jet_yaw0 + lerpf(-sweep, sweep, su) * (1.0 if (int(get_instance_id()) & 1) == 0 else -1.0)
	rotation.y = lerp_angle(rotation.y, yaw, minf(1.0, delta * 14.0))
	var fwd := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	var nz := _boss_nozzle_pos()
	var web := OS.has_feature("web")
	var reach := 7.2
	if _jet_tick <= 0.0 and target and is_instance_valid(target) and target.has_method("emit_enemy_flame_puff"):
		# Pooled flamethrower napalm billboards (same budget / pooling as the player's flamethrower)
		var aim := fwd
		if target is Node3D:
			var dy := ((target as Node3D).global_position.y + 0.9) - nz.y
			aim = (fwd * 6.0 + Vector3(0.0, clampf(dy, -1.5, 1.0), 0.0)).normalized()
		target.emit_enemy_flame_puff(nz, aim, 0.15, randi())
		if not web:
			target.emit_enemy_flame_puff(nz, aim, 0.55, randi())
	if _jet_tick <= 0.0 and VFXManager.instance:
		_jet_tick = 0.09 if web else 0.045
		var ds: Array[float] = [1.6, 4.0, 6.4]
		if web:
			ds = [3.0]
		for d in ds:
			var p := nz + fwd * d + Vector3(0.0, -0.10 * d * 0.25, 0.0) + Vector3(randf_range(-0.12, 0.12), randf_range(-0.08, 0.10), randf_range(-0.12, 0.12)) * (0.4 + d * 0.15)
			VFXManager.instance.spawn_tinted_mist(p, (fwd + Vector3.UP * 0.25).normalized(), Color(1.0, 0.40 + 0.1 * randf(), 0.08, 0.9), 1.35 + d * 0.16)
			if not web and d < 3.0:
				VFXManager.instance.spawn_tinted_mist(p + Vector3(0.0, 0.08, 0.0), fwd, Color(1.0, 0.70, 0.25, 0.85), 0.9)
		if target and is_instance_valid(target) and target.has_method("_spawn_flame_ember") and randf() < (0.4 if web else 0.8):
			target._spawn_flame_ember(nz + fwd * randf_range(0.5, 2.5), fwd * randf_range(7.0, 11.0) + Vector3(randf_range(-1.0, 1.0), randf_range(0.5, 2.0), randf_range(-1.0, 1.0)), randf_range(0.4, 0.8))
	_boss_jet_light(nz + fwd * 2.0, 6.0 + 2.0 * sin(su * 40.0))
	_jet_dmg_t -= delta
	if _jet_dmg_t > 0.0:
		return
	_jet_dmg_t = 0.20 # damage tick
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	if target and is_instance_valid(target) and not bool(target.get("dead")):
		var to := target.global_position + Vector3(0.0, 1.0, 0.0) - nz
		var flat := Vector3(to.x, 0.0, to.z)
		if flat.length() < reach and absf(target.global_position.y - global_position.y) < 1.8 and flat.normalized().dot(fwd) > cos(deg_to_rad(16.0)):
			var clear := true
			if space:
				var q := PhysicsRayQueryParameters3D.create(nz, target.global_position + Vector3(0.0, 1.0, 0.0), 1)
				clear = space.intersect_ray(q).is_empty()
			if clear and target.has_method("take_damage"):
				if "last_hit_by" in target:
					target.last_hit_by = "NAPALM JET"
				target.take_damage(6.5 * (1.2 if boss_phase == 2 else 1.0), nz)
				if target.has_method("apply_slow"):
					target.apply_slow(0.85, 0.35)
	for z_raw in _all_zombies:
		var oz := z_raw as ZombieAI
		if oz == null or oz == self or not is_instance_valid(oz) or oz.dead:
			continue
		var tz := oz.global_position - global_position
		if Vector2(tz.x, tz.z).length() < reach and Vector3(tz.x, 0.0, tz.z).normalized().dot(fwd) > cos(deg_to_rad(16.0)):
			oz.apply_burn(3.0, 24.0)


func _surgeon_bio_mist() -> void:
	var cd := CombatDirector.instance
	if cd == null:
		return
	cd.spawn_acid_pool(global_position, 2.2 if boss_phase == 1 else 2.8, 5.5)
	var sc := rig_root.scale.x if rig_root else 1.0
	var mouth := global_position + Vector3(0.0, 1.55 * sc, 0.0) + Vector3(sin(rotation.y), 0.0, cos(rotation.y)) * 0.35
	if target and is_instance_valid(target):
		var n := 1 if boss_phase == 1 else 3
		for i in range(n):
			var side := Vector3(-cos(rotation.y), 0.0, sin(rotation.y)) * (float(i) - float(n - 1) * 0.5) * 1.6
			cd.spawn_acid_glob(mouth, target.global_position + side + Vector3(0.0, 0.35, 0.0))
	if VFXManager.instance:
		for k in range(8 if not OS.has_feature("web") else 5):
			var a := TAU * float(k) / 8.0
			var d := Vector3(cos(a), 0.25, sin(a)).normalized()
			VFXManager.instance.spawn_tinted_mist(global_position + d * 0.9 + Vector3(0.0, 0.4, 0.0), d, Color(0.45, 1.0, 0.86, 0.7), 1.5)
	_play_voice(_sfx_spit if _sfx_spit else null, 0.72, 4.0)


func _launch_slag() -> void:
	if target == null or not is_instance_valid(target) or not is_inside_tree():
		return
	if _slag_node == null or not is_instance_valid(_slag_node):
		_slag_node = MeshInstance3D.new()
		_slag_node.name = "MoltenSlag"
		var sm := SphereMesh.new()
		sm.radius = 0.13
		sm.height = 0.24
		sm.radial_segments = 12
		sm.rings = 6
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.30, 0.08, 0.02)
		mat.roughness = 0.55
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.42, 0.08)
		mat.emission_energy_multiplier = 3.5
		sm.material = mat
		_slag_node.mesh = sm
		_slag_node.top_level = true
		_slag_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_slag_node)
	var origin := _boss_nozzle_pos() + Vector3(0.0, 0.25, 0.0)
	var tp := target.global_position
	if target is CharacterBody3D:
		var tv := (target as CharacterBody3D).velocity
		tp += Vector3(tv.x, 0.0, tv.z) * 0.35
	var flight := clampf(origin.distance_to(tp) / 10.5, 0.65, 1.35)
	_slag_vel = (tp - origin) / flight + Vector3(0.0, 0.5 * 9.5 * flight, 0.0)
	_slag_node.global_position = origin
	_slag_node.visible = true
	_slag_live = true
	_slag_trail_t = 0.0
	_play_voice(_growl_streams[0] if not _growl_streams.is_empty() else null, 0.55, 3.0)


func _tick_slag(delta: float) -> void:
	if _slag_node == null or not is_instance_valid(_slag_node):
		_slag_live = false
		return
	var p0 := _slag_node.global_position
	_slag_vel.y -= 9.5 * delta
	var p1 := p0 + _slag_vel * delta
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	var hit := {}
	if space:
		hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(p0, p1, 1))
	var direct := false
	if target and is_instance_valid(target) and p1.distance_to(target.global_position + Vector3(0.0, 0.9, 0.0)) < 0.65:
		direct = true
	if not hit.is_empty() or direct or p1.y < global_position.y - 30.0:
		var ip: Vector3 = hit["position"] if not hit.is_empty() else p1
		_slag_impact(ip, direct)
		return
	_slag_node.global_position = p1
	_slag_trail_t -= delta
	if _slag_trail_t <= 0.0 and VFXManager.instance:
		_slag_trail_t = 0.08 if OS.has_feature("web") else 0.04
		VFXManager.instance.spawn_tinted_mist(p1, -_slag_vel.normalized(), Color(1.0, 0.45, 0.10, 0.7), 0.45)


func _slag_impact(pos: Vector3, direct: bool) -> void:
	_slag_live = false
	if _slag_node and is_instance_valid(_slag_node):
		_slag_node.visible = false
	var floor_p := pos
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	if space:
		var fh := space.intersect_ray(PhysicsRayQueryParameters3D.create(pos + Vector3(0.0, 0.6, 0.0), pos + Vector3(0.0, -4.0, 0.0), 1))
		if not fh.is_empty():
			floor_p = fh["position"]
	if VFXManager.instance:
		VFXManager.instance.spawn_parry_sparks(pos, Vector3.UP)
		for k in range(4):
			var a := TAU * float(k) / 4.0
			VFXManager.instance.spawn_tinted_mist(pos + Vector3(0.0, 0.1, 0.0), Vector3(cos(a), 0.8, sin(a)).normalized(), Color(1.0, 0.42, 0.08, 0.8), 1.2)
	if target and is_instance_valid(target):
		if target.has_method("_spawn_hazard_pool"):
			target._spawn_hazard_pool("fire", floor_p, 8.0 if boss_phase == 2 else 6.5, 2.3)
		var d := target.global_position.distance_to(floor_p)
		if (direct or d < 1.2) and target.has_method("take_damage") and not bool(target.get("dead")):
			if "last_hit_by" in target:
				target.last_hit_by = "MOLTEN SLAG"
			target.take_damage(12.0 if direct else 7.0, pos)


## THE SURGEON's Phantom Dash-Slash: a ~13 m/s low lunge that rakes the bone-saw across anything on its line.
func _tick_dash_slash(delta: float, dir_to_player: Vector3, dist: float, dy_player: float) -> void:
	state_timer -= delta
	velocity.x = strike_dir.x * 13.0
	velocity.z = strike_dir.z * 13.0
	rotation.y = lerp_angle(rotation.y, atan2(strike_dir.x, strike_dir.z), delta * 16.0)
	rig_root.rotation.x = lerpf(rig_root.rotation.x, 0.42, delta * 12.0)
	if anim_player and is_instance_valid(anim_player):
		anim_player.speed_scale = 1.85
	anim_phase += delta * 16.0
	move_and_slide()
	_smash_props(strike_dir, 1.4)
	_boss_fx_t -= delta
	if _boss_fx_t <= 0.0 and VFXManager.instance:
		# cryo after-image streaming off the canisters
		_boss_fx_t = 0.07 if OS.has_feature("web") else 0.035
		VFXManager.instance.spawn_tinted_mist(_boss_wp_world_pos(), -strike_dir, Color(0.50, 1.0, 0.90, 0.55), 0.7)
	if not strike_hit_done and dist < 1.9 and absf(dy_player) < 1.4 and strike_dir.dot(dir_to_player) > 0.0:
		strike_hit_done = true
		_tag_attacker()
		if target.has_method("take_damage"):
			_stamp_killer(); target.take_damage(attack_damage * 1.15, global_position + Vector3(0.0, 1.3, 0.0))
		if impact_audio and _sfx_butcher_cleave:
			impact_audio.stream = _sfx_butcher_cleave
			impact_audio.pitch_scale = randf_range(1.15, 1.30)
			impact_audio.volume_db = 3.0
			impact_audio.play()
		if state == State.STAGGER and parry_vulnerable > 0.0:
			_boss_dash = false
			return # parried mid-lunge
		if target.has_method("apply_external_impulse"):
			var side := Vector3(-strike_dir.z, 0.0, strike_dir.x) * (1.0 if randf() < 0.5 else -1.0)
			target.apply_external_impulse(strike_dir * 4.0 + side * 2.5 + Vector3(0.0, 1.5, 0.0))
	var hit_wall := false
	for ci in range(get_slide_collision_count()):
		var col := get_slide_collision(ci)
		if col.get_collider() is StaticBody3D and col.get_normal().dot(strike_dir) < -0.6:
			hit_wall = true
	if hit_wall or state_timer <= 0.0:
		_boss_dash = false
		_release_token()
		velocity.x *= 0.2
		velocity.z *= 0.2
		state = State.STAGGER if hit_wall else State.RECOVER
		state_timer = 0.9 if hit_wall else 0.55
		attack_cd = 0.8


## Weapon Mastery TIER II: +12% headshot damage for that weapon (tracked by GameManager, mirrored on the player).
func _mastery_hs_k(weapon_idx: int) -> float:
	if target and is_instance_valid(target) and "weapon_mastery_hs" in target:
		return float((target.weapon_mastery_hs as Dictionary).get(weapon_idx, 1.0))
	return 1.0


# ---------------------------------------------------------------------------------------------------------------------
# Field Contract "HIGH-VALUE TARGET": an Alpha Infected with a glowing amber beacon and 2.2x health
# ---------------------------------------------------------------------------------------------------------------------

func mark_high_value(hp_mult: float = 2.2) -> void:
	if high_value_target:
		return
	high_value_target = true
	max_health *= hp_mult
	health = max_health
	kill_points = maxi(kill_points, 300)
	_hvt_beacon = Node3D.new()
	_hvt_beacon.name = "AlphaBeacon"
	var sc := rig_root.scale.x if rig_root else 1.0
	_hvt_beacon.position = Vector3(0.0, 2.15 * sc, 0.0)
	add_child(_hvt_beacon)
	_hvt_mat = StandardMaterial3D.new()
	_hvt_mat.albedo_color = Color(1.0, 0.62, 0.12)
	_hvt_mat.emission_enabled = true
	_hvt_mat.emission = Color(1.0, 0.58, 0.10)
	_hvt_mat.emission_energy_multiplier = 4.0
	_hvt_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var orb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.06
	sm.height = 0.12
	sm.radial_segments = 12
	sm.rings = 6
	sm.material = _hvt_mat
	orb.mesh = sm
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hvt_beacon.add_child(orb)
	var halo := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.13
	tm.outer_radius = 0.15
	tm.rings = 24
	tm.ring_segments = 6
	tm.material = _hvt_mat
	halo.mesh = tm
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hvt_beacon.add_child(halo)
	if not OS.has_feature("web"):
		var gl := OmniLight3D.new()
		gl.light_color = Color(1.0, 0.60, 0.15)
		gl.light_energy = 1.1
		gl.omni_range = 3.2
		gl.shadow_enabled = false
		gl.light_cull_mask = 0xFFFFD
		gl.light_volumetric_fog_energy = 0.4
		_hvt_beacon.add_child(gl)


func _tick_hvt() -> void:
	if _hvt_beacon == null or not is_instance_valid(_hvt_beacon):
		return
	if dead:
		_hvt_beacon.visible = false
		return
	var t := float(Time.get_ticks_msec()) * 0.001
	_hvt_beacon.rotation.y = t * 1.6
	_hvt_beacon.position.y = 2.15 * (rig_root.scale.x if rig_root else 1.0) + 0.04 * sin(t * 2.4)
	if _hvt_mat:
		_hvt_mat.emission_energy_multiplier = 2.5 + 2.5 * (0.5 + 0.5 * sin(t * 5.0))


# ---------------------------------------------------------------------------------------------------------------------
# Distance LOD: far bodies tick their skeletal animation every 2nd / 3rd physics frame (with the accumulated delta, so
# the gait speed is unchanged); movement, AI timers and hit detection stay per-frame.
# ---------------------------------------------------------------------------------------------------------------------

func _tick_anim_lod(delta: float) -> void:
	if anim_player == null or not is_instance_valid(anim_player) or deterministic_pose or dead:
		return
	var want_manual := _lod_level > 0
	if want_manual != _anim_manual:
		if _anim_mode_orig < 0:
			_anim_mode_orig = int(anim_player.callback_mode_process)
		_anim_manual = want_manual
		if want_manual:
			anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		else:
			anim_player.callback_mode_process = _anim_mode_orig as AnimationMixer.AnimationCallbackModeProcess
		_anim_accum = 0.0
	if not _anim_manual:
		return
	_anim_accum += delta
	_lod_tick += 1
	var every := 2 if _lod_level == 1 else 3
	if (_lod_tick + _nav_ray_tick) % every == 0:
		if anim_player.active:
			anim_player.advance(_anim_accum)
		_anim_accum = 0.0


# ---------------------------------------------------------------------------------------------------------------------
# HELLHOUND: infected K9. Rigid articulated Blender model (no skeleton) driven procedurally: rotary gallop, crouch-and-
# lunge bite, snapping jaw, latch-on shake, and a rigid-body tumble on death with limp legs and dying twitches.
# ---------------------------------------------------------------------------------------------------------------------

func _build_hound_body() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.30
	cap.height = 0.85
	col.shape = cap
	col.position = Vector3(0, cap.height * 0.5, 0)
	add_child(col)
	_body_col = col
	rig_root = Node3D.new()
	add_child(rig_root)
	var packed: PackedScene = _kit_cache.get(HOUND_MODEL_PATH) as PackedScene
	if packed == null and ResourceLoader.exists(HOUND_MODEL_PATH):
		packed = load(HOUND_MODEL_PATH) as PackedScene
		_kit_cache[HOUND_MODEL_PATH] = packed
	_ensure_extra_audio()
	if packed == null:
		return
	model_inst = packed.instantiate() as Node3D
	rig_root.add_child(model_inst)
	for nm in HOUND_NODE_NAMES:
		var n := model_inst.find_child(nm, true, false) as Node3D
		if n:
			_hound_nodes[nm] = n
			_hound_rest[nm] = n.transform
	for mn in model_inst.find_children("*", "MeshInstance3D", true, false):
		var mi := mn as MeshInstance3D
		_body_meshes.append(mi)
		_shadow_meshes.append(mi)
		mi.layers = 8
		mi.extra_cull_margin = 0.4
		if mi.mesh == null:
			continue
		if str(mi.name) == "Eyes":
			# Predatory amber-red eyeshine
			for si in mi.mesh.get_surface_count():
				var src := mi.get_active_material(si) as BaseMaterial3D
				var em := (src.duplicate() as BaseMaterial3D) if src else StandardMaterial3D.new()
				em.emission_enabled = true
				em.emission = Color(1.0, 0.30, 0.05)
				em.emission_energy_multiplier = 3.2
				em.roughness = 0.12
				mi.set_surface_override_material(si, em)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			for si in mi.mesh.get_surface_count():
				var tuned := _tune_kit_material(mi.get_active_material(si))
				if tuned != mi.get_active_material(si):
					mi.set_surface_override_material(si, tuned)


func _hound_set(nm: String, rot: Vector3, offset: Vector3 = Vector3.ZERO) -> void:
	var n := _hound_nodes.get(nm) as Node3D
	if n == null or not is_instance_valid(n):
		return
	var rest: Transform3D = _hound_rest[nm]
	n.transform = Transform3D(rest.basis * Basis.from_euler(rot), rest.origin + offset)
	_hound_pose[nm] = rot
	_hound_pose_off[nm] = offset


var _hound_pose: Dictionary = {} # the rotation each articulated node was last posed at (over its rest), by name
var _hound_pose_off: Dictionary = {} # and its offset


func _tick_hound_anim(delta: float) -> void:
	if _hound_nodes.is_empty():
		return
	_hound_t += delta
	if _hound_bark_cd > 0.0:
		_hound_bark_cd -= delta
	var hv := Vector2(velocity.x, velocity.z).length()
	var sn := clampf(hv / 5.4, 0.0, 1.0)
	var freq := lerpf(1.2, 3.1, sn)
	_hound_gait = fmod(_hound_gait + delta * freq * TAU, TAU * 64.0)
	var g := _hound_gait
	var amp := lerpf(0.08, 0.68, sn)
	var jaw := 0.10 + 0.05 * sin(_hound_t * 7.5) # panting
	var head := Vector3(0.10, 0.0, 0.0)
	var tail := Vector3(-0.20 + 0.10 * sin(g), 0.22 * sin(g * 0.5 + _hound_t), 0.0)
	var body_rot := Vector3(0.05 * sin(g + 1.2) * sn, 0.0, 0.0)
	var body_off := Vector3(0.0, 0.022 * absf(sin(g)) * sn, 0.0)
	var legs := {"LegFL": 0.0, "LegFR": 0.0, "LegBL": 0.0, "LegBR": 0.0}
	var lows := {"LegFL_Lower": 0.0, "LegFR_Lower": 0.0, "LegBL_Lower": 0.0, "LegBR_Lower": 0.0}
	var offs := {"LegFL": 0.0, "LegFR": 0.55, "LegBL": 3.30, "LegBR": 3.90} # rotary gallop footfall order
	for lg in offs.keys():
		var ph := g + float(offs[lg])
		legs[lg] = -sin(ph) * amp
		lows[lg + "_Lower"] = maxf(0.0, cos(ph)) * amp * (1.15 if str(lg).begins_with("LegF") else 0.85)
	# Flat out it stops trotting and bounds. The model is one rigid trunk, so the spine's arch-and-extend is carried by
	# what a dog's back drives: GATHERED, the hind feet reach forward under the belly as the fore feet sweep back to
	# meet them, the rump tucks under and the back rounds (nose down); EXTENDED, the hind legs fire out behind, the
	# fore legs reach out ahead, the trunk flattens long and lifts off the floor, head and tail streaming level.
	var bound := smoothstep(0.55, 0.92, sn) if (state == State.CHASE or state == State.CHARGE) else 0.0
	if bound > 0.001:
		var ext := sin(g) # +1 stretched out in the air, -1 gathered under itself
		var ext_k := maxf(ext, 0.0)
		var gat_k := maxf(-ext, 0.0)
		var lead := 0.16 * cos(g) # the leading leg of each pair lands a beat after its partner
		var front := 0.14 - 0.98 * ext_k + 0.80 * gat_k
		var hind := -0.05 + 0.98 * ext_k - 0.96 * gat_k
		var front_low := 0.10 + 0.20 * ext_k + 0.84 * gat_k
		var hind_low := 0.06 + 0.24 * ext_k + 0.76 * gat_k
		legs["LegFL"] = lerpf(float(legs["LegFL"]), front - lead, bound)
		legs["LegFR"] = lerpf(float(legs["LegFR"]), front + lead, bound)
		legs["LegBL"] = lerpf(float(legs["LegBL"]), hind + lead, bound)
		legs["LegBR"] = lerpf(float(legs["LegBR"]), hind - lead, bound)
		lows["LegFL_Lower"] = lerpf(float(lows["LegFL_Lower"]), front_low, bound)
		lows["LegFR_Lower"] = lerpf(float(lows["LegFR_Lower"]), front_low, bound)
		lows["LegBL_Lower"] = lerpf(float(lows["LegBL_Lower"]), hind_low, bound)
		lows["LegBR_Lower"] = lerpf(float(lows["LegBR_Lower"]), hind_low, bound)
		# the trunk rocks through the stride: rump high and nose down as it gathers, level and long in the air
		body_rot.x = lerpf(body_rot.x, 0.17 * gat_k - 0.09 * ext_k, bound)
		body_off.y = lerpf(body_off.y, 0.075 * ext_k - 0.035 * gat_k, bound)
		head.x = lerpf(head.x, 0.04 + 0.10 * gat_k, bound)
		tail = tail.lerp(Vector3(-0.42 * ext_k + 0.30 * gat_k, tail.y * 0.4, 0.0), bound)
		jaw = lerpf(jaw, 0.20 + 0.10 * ext_k, bound)
	var dist := 99.0
	if target and is_instance_valid(target):
		dist = global_position.distance_to(target.global_position)
	if dist < 5.0:
		jaw = maxf(jaw, 0.26 + 0.06 * sin(_hound_t * 11.0)) # snarling
		head.x = maxf(head.x, 0.20 * (1.0 - bound))
	match state:
		State.WINDUP:
			var wu := clampf(1.0 - state_timer / maxf(_windup_dur, 0.01), 0.0, 1.0)
			jaw = lerpf(jaw, 0.62, wu)
			head = Vector3(0.28 * wu, 0.0, 0.0)
			for lg in legs.keys():
				legs[lg] = lerpf(float(legs[lg]), (-0.35 if str(lg).begins_with("LegF") else 0.30), wu) # coiled to spring
		State.STRIKE:
			var st := clampf(1.0 - state_timer / maxf(_strike_dur, 0.01), 0.0, 1.0)
			jaw = lerpf(0.72, 0.04, smoothstep(0.35, 0.8, st)) # the bite snaps shut mid-lunge
			head = Vector3(-0.10, 0.0, 0.0)
			legs["LegFL"] = -0.95
			legs["LegFR"] = -0.85
			legs["LegBL"] = 0.70
			legs["LegBR"] = 0.60
		State.LEAP:
			jaw = 0.78
			head = Vector3(-0.22, 0.0, 0.0)
			body_rot.x = -0.18 + 0.30 * clampf(-velocity.y / 5.0, -0.5, 1.0)
			legs = {"LegFL": -1.10, "LegFR": -1.00, "LegBL": 0.95, "LegBR": 0.85}
			lows = {"LegFL_Lower": 0.25, "LegFR_Lower": 0.30, "LegBL_Lower": -0.10, "LegBR_Lower": -0.05}
		State.GRAB:
			# Latched on: jaws clamped and wrenching side to side, legs braced back
			jaw = 0.18 + 0.12 * maxf(0.0, sin(_grab_time * 9.0))
			head = Vector3(0.30, sin(_hound_t * 14.0) * 0.32, sin(_hound_t * 11.0) * 0.18)
			legs = {"LegFL": -0.30, "LegFR": -0.25, "LegBL": 0.55, "LegBR": 0.50}
		State.SPECIAL:
			# The leap is telegraphed: it drops onto its elbows with its rump up, the jaw working open wider and wider in
			# a snarl and the head sinking between the shoulders, trembling; in the last instant the head snaps up
			var su := clampf(1.0 - state_timer / maxf(_special_dur, 0.01), 0.0, 1.0)
			var bow := sin(minf(su / 0.8, 1.0) * PI * 0.5)
			var snap_up := smoothstep(0.80, 1.0, su)
			var snarl := sin(_hound_t * 46.0) * 0.035 * bow
			jaw = lerpf(0.26, 0.74, bow) + snarl
			head = Vector3(lerpf(0.36 * bow, -0.20, snap_up), snarl * 1.5, 0.0)
			body_rot.x = 0.20 * bow * (1.0 - snap_up) - 0.10 * snap_up
			body_off.y = -0.060 * bow
			legs = {"LegFL": -0.62 * bow, "LegFR": -0.55 * bow, "LegBL": 0.30 * bow, "LegBR": 0.36 * bow}
			lows = {"LegFL_Lower": 0.82 * bow, "LegFR_Lower": 0.76 * bow, "LegBL_Lower": 0.50 * bow, "LegBR_Lower": 0.55 * bow}
			tail = Vector3(-0.50 * bow, snarl * 2.0, 0.0)
		State.KNOCKDOWN, State.STAGGER, State.TRIPPED:
			# Paws scrabbling for purchase
			for lg in legs.keys():
				legs[lg] = sin(_hound_t * 17.0 + float(offs[lg]) * 2.0) * 0.55
			jaw = 0.40
		State.RECOVER:
			jaw = 0.30
			if not strike_hit_done or _skid_t > 0.0:
				# overshot: fore legs braced out stiff, haunches dropped, claws raking as it slews round
				var brace := clampf(state_timer / 0.42, 0.0, 1.0)
				legs = {"LegFL": -0.70 * brace, "LegFR": -0.60 * brace, "LegBL": -0.45 * brace, "LegBR": -0.55 * brace}
				lows = {"LegFL_Lower": 0.10, "LegFR_Lower": 0.10, "LegBL_Lower": 0.85 * brace, "LegBR_Lower": 0.90 * brace}
				body_rot.x = -0.16 * brace
				body_off.y = -0.05 * brace
				head = Vector3(0.18, 0.0, 0.0)
	if crippled_side != 0 and state == State.CHASE:
		var lame := "LegBL" if crippled_side < 0 else "LegBR"
		legs[lame] = float(legs[lame]) * 0.25 - 0.25 # holds the shot leg up off the floor
		lows[lame + "_Lower"] = 0.55
	# A round landing knocks it off its line: the trunk yaws and rolls away from the hit and the head is thrown round
	if _hound_flinch.length_squared() > 1e-6 or _hound_flinch_v.length_squared() > 1e-4:
		_hound_flinch_v += (-260.0 * _hound_flinch - 17.0 * _hound_flinch_v) * delta
		_hound_flinch += _hound_flinch_v * delta
		_hound_flinch = _hound_flinch.limit_length(0.5)
		body_rot += Vector3(_hound_flinch.x * 0.45, _hound_flinch.y * 0.5, _hound_flinch.z)
		head += Vector3(-_hound_flinch.x * 0.6, _hound_flinch.y, _hound_flinch.z * 0.6)
		jaw = maxf(jaw, 0.25 + absf(_hound_flinch.y) * 0.8)
		if _hound_flinch.length_squared() < 1e-6 and _hound_flinch_v.length_squared() < 1e-4:
			_hound_flinch = Vector3.ZERO
			_hound_flinch_v = Vector3.ZERO
	_hound_set("Body", body_rot, body_off)
	_hound_set("Head", head - Vector3(body_rot.x * 0.8, 0.0, 0.0))
	_hound_set("Jaw", Vector3(jaw, 0.0, 0.0))
	_hound_set("Tail", tail)
	for lg in legs.keys():
		_hound_set(str(lg), Vector3(float(legs[lg]), 0.0, 0.0))
	for lw in lows.keys():
		_hound_set(str(lw), Vector3(float(lows[lw]), 0.0, 0.0))


var _hound_flinch := Vector3.ZERO # sprung body recoil (pitch, yaw, roll)
var _hound_flinch_v := Vector3.ZERO


func _hound_raycast(ray_orig: Vector3, rd: Vector3, max_dist: float) -> Dictionary:
	if rig_root == null or _hound_nodes.is_empty():
		var t_fb := _ray_capsule_hit(ray_orig, rd, global_position + Vector3(0, 0.25, 0), global_position + Vector3(0, 0.7, 0), 0.3, max_dist)
		return {} if t_fb < 0.0 else {"t": t_fb, "pos": ray_orig + rd * t_fb, "zone": "CHEST"}
	var xf := rig_root.global_transform
	var best_t := max_dist
	var best_zone := ""
	var segs := [
		["CHEST", Vector3(0, 0.52, -0.43), Vector3(0, 0.49, 0.24), 0.165],
		["CHEST", Vector3(0, 0.56, 0.30), Vector3(0, 0.69, 0.45), 0.085],
		["LEG_L", Vector3(0.10, 0.46, 0.22), Vector3(0.09, 0.04, 0.24), 0.05],
		["LEG_R", Vector3(-0.10, 0.46, 0.22), Vector3(-0.09, 0.04, 0.24), 0.05],
		["LEG_L", Vector3(0.10, 0.48, -0.35), Vector3(0.095, 0.04, -0.38), 0.065],
		["LEG_R", Vector3(-0.10, 0.48, -0.35), Vector3(-0.095, 0.04, -0.38), 0.065],
	]
	var sc := xf.basis.get_scale().x
	for sg in segs:
		var t := _ray_capsule_hit(ray_orig, rd, xf * (sg[1] as Vector3), xf * (sg[2] as Vector3), float(sg[3]) * sc, best_t)
		if t >= 0.0 and t < best_t:
			best_t = t
			best_zone = str(sg[0])
	var hn := _hound_nodes.get("Head") as Node3D
	if hn and is_instance_valid(hn):
		var hx := hn.global_transform
		var t_h := _ray_capsule_hit(ray_orig, rd, hx * Vector3(0, 0.040, 0.030), hx * Vector3(0, 0.016, 0.262), 0.078 * sc, best_t)
		if t_h >= 0.0 and t_h < best_t:
			best_t = t_h
			best_zone = "HEAD"
	if best_zone == "":
		return {}
	return {"t": best_t, "pos": ray_orig + rd * best_t, "zone": best_zone}


func _enter_hound_death(shot_dir: Vector3, total_dmg: float) -> void:
	if _hound_body != null or rig_root == null:
		return
	collision_layer = 0
	collision_mask = 0
	# It dies at a gallop and goes straight down: the legs give way under it, the trunk drops onto the floor carrying the
	# speed it had, the round rolls it a quarter turn onto a flank and it skids out on its side. Nothing throws it up off
	# the floor: the old 1.8 m/s pop and ~80 rad/s spin bounced the trunk 12 cm up and spun it through upright, so the
	# splayed legs swung under it and it stood for a few frames mid-roll.
	var run := Vector3(velocity.x, 0.0, velocity.z).limit_length(7.5)
	velocity = Vector3.ZERO
	var rb := RigidBody3D.new()
	rb.name = "HoundCorpse"
	rb.mass = 28.0
	rb.collision_layer = 0
	rb.collision_mask = 1
	rb.linear_damp = 0.15
	rb.angular_damp = 2.2
	rb.top_level = true
	var pm := PhysicsMaterial.new()
	pm.friction = 0.32 # (a flank on the floor skids a couple of metres out of a full gallop)
	pm.bounce = 0.0
	rb.physics_material_override = pm
	add_child(rb)
	rb.global_transform = global_transform
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.28, 0.32, 0.92)
	cs.shape = bx
	cs.position = Vector3(0.0, 0.46, -0.08)
	rb.add_child(cs)
	var cs2 := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 0.11
	cs2.shape = sp
	cs2.position = Vector3(0.0, 0.70, 0.56)
	rb.add_child(cs2)
	rig_root.reparent(rb, true)
	var d := Vector3(shot_dir.x, 0.0, shot_dir.z)
	d = d.normalized() if d.length_squared() > 1e-4 else -global_transform.basis.z
	var power := clampf(total_dmg / 55.0, 0.7, 2.2)
	var fwd := global_transform.basis.z.normalized()
	var side_axis := global_transform.basis.x.normalized()
	var across := d.dot(side_axis) # which flank the round came through
	var speed := Vector2(run.x, run.z).length()
	# Onto the flank the round drives it toward (or the way it was leaning into its turn)
	var roll_sign := 1.0 if across > 0.0 else -1.0
	if absf(across) < 0.25:
		roll_sign = 1.0 if _strafe_sign >= 0.0 else -1.0
	_hound_roll_sign = roll_sign
	# carried on along its line and nudged along the round, already dropping as the legs fold
	rb.linear_velocity = run * 0.92 + d * (0.55 * power) + Vector3.DOWN * 1.1
	# about a quarter roll by the time it is down (a little more the faster it was going), the rump slewing round past the
	# head and the chest going down first over the buckled fore legs
	rb.angular_velocity = fwd * (-roll_sign * (5.2 + 0.30 * speed + 0.6 * (power - 0.7))) \
			+ Vector3.UP * (roll_sign * 0.22 * speed + randf_range(-0.35, 0.35)) + side_axis * (0.10 * speed)
	_hound_body = rb
	_play_voice(_sfx_dog_bark if _sfx_dog_bark else _death_stream, 1.45 if _sfx_dog_bark else 1.3, 0.0)


var _hound_roll_sign := 1.0 # the flank a dead hound goes down on (+1 its left)


func _tick_hound_corpse(delta: float) -> void:
	if _hound_body == null or not is_instance_valid(_hound_body):
		return
	var b := _hound_body.global_transform.basis.orthonormalized()
	var level := b.y.dot(Vector3.UP) # 1 belly-down, 0 on a flank
	if not _hound_body.freeze and dead_age < 3.0:
		# Keeps the roll to the flank it went down on: a soft keel about the long axis toward lying on that side, never
		# strong enough to tip a body resting on its belly, and the roll past it damped (no going over onto its back
		# and round through upright)
		var f := b.z
		var lay := Vector3.UP.cross(f)
		if lay.length_squared() > 1e-4:
			lay = lay.normalized() * _hound_roll_sign
			var err := b.y.cross(lay).dot(f)
			var w_roll := _hound_body.angular_velocity.dot(f)
			_hound_body.apply_torque(f * (err * 9.0 - w_roll * 1.6))
	var tw := maxf(0.0, 1.0 - dead_age / 1.8) # dying spasms fade out
	# The legs give way at once: fore legs buckled back under the chest, hind legs folded up under the belly. Down on a
	# flank they slacken out limp along the floor; belly-down they stay tucked under it.
	var fold := minf(1.0, delta * (18.0 if dead_age < 0.35 else 5.0))
	var slack := smoothstep(0.55, 1.3, dead_age) * smoothstep(0.65, 0.35, level)
	var offs := {"LegFL": 0.0, "LegFR": 1.7, "LegBL": 3.1, "LegBR": 4.6}
	for lg in offs.keys():
		var front := str(lg).begins_with("LegF")
		var twitch := sin(dead_age * 21.0 + float(offs[lg])) * 0.32 * tw * smoothstep(0.30, 0.65, dead_age)
		var want := lerpf(0.55 if front else -0.38, 0.12 if front else 0.18, slack) + twitch
		var want_low := lerpf(1.10 if front else 0.95, 0.40 if front else 0.30, slack) + absf(twitch) * 0.4
		var cur: Vector3 = _hound_pose.get(lg, Vector3.ZERO)
		var cur_low: Vector3 = _hound_pose.get(str(lg) + "_Lower", Vector3.ZERO)
		_hound_set(str(lg), Vector3(lerpf(cur.x, want, fold), 0.0, 0.0))
		_hound_set(str(lg) + "_Lower", Vector3(lerpf(cur_low.x, want_low, fold), 0.0, 0.0))
	# the gallop's rock and bound let go; the head drops, jaw slack (eased from wherever the gallop had them, no pop)
	var cur_body: Vector3 = _hound_pose.get("Body", Vector3.ZERO)
	var cur_body_off: Vector3 = _hound_pose_off.get("Body", Vector3.ZERO)
	_hound_set("Body", cur_body.lerp(Vector3.ZERO, fold), cur_body_off.lerp(Vector3.ZERO, fold))
	var cur_jaw: Vector3 = _hound_pose.get("Jaw", Vector3.ZERO)
	_hound_set("Jaw", cur_jaw.lerp(Vector3(0.42, 0.0, 0.0), fold))
	var cur_head: Vector3 = _hound_pose.get("Head", Vector3.ZERO)
	_hound_set("Head", cur_head.lerp(Vector3(0.30 + sin(dead_age * 15.0) * 0.12 * tw, 0.0, 0.0), fold))
	var cur_tail: Vector3 = _hound_pose.get("Tail", Vector3.ZERO)
	_hound_set("Tail", cur_tail.lerp(Vector3(0.35, 0.0, 0.0), fold))
	if not _hound_body.freeze and ((dead_age > 2.6 and _hound_body.linear_velocity.length() < 0.2) or dead_age > 6.0):
		_hound_body.freeze = true
		death_settled = true


# ---------------------------------------------------------------------------------------------------------------------
# DORMANT (campaign sleepers). The body is posed once on its skeleton and then costs nothing: no physics tick, no
# AnimationPlayer, no SkeletonModifier3D. wake_from_dormant() plays an audible tell (groan, cloth scrape, the head
# turning toward the noise) for at least DORMANT_MIN_TELL seconds, then the body rises and joins the normal chase.
# Any hit or status effect rouses it at once (dormant_disturb). Horde mode never calls enter_dormant().
# ---------------------------------------------------------------------------------------------------------------------
const DORMANT_POSES := ["SEATED", "FLOOR", "STANDING"]
const DORMANT_MIN_TELL := 0.6
const DORMANT_RISE := {"SEATED": 1.15, "FLOOR": 0.80, "STANDING": 0.50}
var dormant_pose: String = ""
var _wake_t := -1.0 # >= 0 while the wake tell plays (state is still DORMANT)
var _wake_delay := 0.65
var _wake_yaw := 0.0
var _wake_scraped := false
var _rise_t := -1.0 # >= 0 while getting up out of the dormant pose
var _rise_dur := 0.8
var _rise_from: Array = [] # per bone [position, rotation]
var _rise_root_pos := Vector3.ZERO
var _rise_root_rot := Vector3.ZERO
var _rest_pose: Array = [] # per bone [position, rotation, scale] of the walk frame the sleeper gets up into
var _dormant_anim_time := 0.0
var _tell_neck := Quaternion.IDENTITY
var _tell_head := Quaternion.IDENTITY
var _dormant_aabbs: Array = [] # [MeshInstance3D, original custom_aabb]
var _woke_emitted := false # dormant_woke fires once per sleep
# Settling an awake body back into a held pose (settle_to_dormant)
var _settle_t := -1.0
var _settle_dur := 0.85
var _settle_from: Dictionary = {}
var _settle_to: Dictionary = {}
var _settle_from_pos := Vector3.ZERO
var _settle_to_pos := Vector3.ZERO
var _settle_from_yaw := 0.0
var _settle_to_yaw := 0.0
# A SEATED / FLOOR sleeper that is knocked down or crippled goes straight there from its pose, never through standing
const LOW_HEAD_RISE := 0.08 # the head never lifts more than this above where the transition started
const LOW_CRAWL_BLEND := 0.35
# For a moment after that blend the new crawler stays flat: no stagger rear-up, head capped near where it started
const LOW_CRAWL_GRACE := 1.5
const LOW_CRAWL_HEAD_RISE := 0.13
var _low_grace_t := 0.0
var _low_head_cap := 0.0 # head height limit above the node origin during the grace
var _low_mode := 0 # 0 none, 1 knocked down from a low pose, 2 settling into the crawl
var _low_t := 0.0
var _low_from: Dictionary = {}
var _low_to: Dictionary = {}
var _low_ceiling := 0.0 # head height limit above the node origin
var _crawl_w := 1.0 # weight of the modifier's crawl arm / spine layer, eased in after a low crawl transition
# Staged get-up (see _build_rise_keys): the held pose, one or two composed in-between poses, then the walk frame
const RISE_KEY_U := {"SEATED": [0.30, 0.61], "FLOOR": [0.26, 0.55], "STANDING": [0.50]}
const RISE_GROUP_LAG: Array[float] = [0.0, -0.14, 0.12, 0.08, -0.06] # trunk, left arm (leads), right arm, left leg, right leg
var _dormant_posed := false # the held pose is fully settled, so the staged get-up can be played from it
var _rise_keys: Array = [] # [[u, pose], ...] (empty: the plain blend straight up to the walk frame)
var _rise_groups := PackedInt32Array() # per bone: 0 trunk, 1 left arm, 2 right arm, 3 left leg, 4 right leg
var _rise_adv := 0.0 # metres the body travels along its facing while it gets up
var _rise_adv_done := 0.0
# The left palm a staged get-up from the floor / from sitting pushes off: the world spot the first composed pose put it
# on, and how hard it is held there this tick (see _palm_pin_weight; the skeleton modifier does the holding)
var _palm_anchor := Vector3.ZERO
var _palm_anchor_ok := false
var _palm_released := false
var _palm_pin_w := 0.0
# rise progress at which the planted palm started to come off the floor (-1: still down, or not planted yet)
var _palm_fade_u := -1.0
const PALM_LIFT_S := 0.12 # the palm peels off the floor over this long (an arm out of length, or the commit)
var _rise_vel := Vector3.ZERO
var _rise_clock := 0.0
var _face_local := Vector3.ZERO # the direction the face points, in the head bone's own frame
var _tell_side := 1.0 # which shoulder the head cracks over onto
var _tell_fingers: Array = [] # [bone, held rotation, curl axis in the hand's frame, angle]
var _tell_cracks := 0
# Live sleepers breathe (see _process): a few millimetres of ribcage and, now and then, the fingers of one hand.
# Corpses never do: CampaignZombie.make_corpse() switches the tick off for good.
const SLEEP_BREATH_RANGE := 9.0
const SLEEP_CHEST_LIFT := 0.003 # metres the chest rises at the top of a breath
var _sleep_bones: Array = [] # [bone, held rotation]
var _sleep_amp := PackedFloat32Array() # breath twist of spine, spine1, spine2, neck at full inhale (_solve_sleep_breath)
var _sleep_ph := 0.0
var _sleep_rate := 0.21 # breaths per second
var _sleep_acc := 0.0
var _sleep_near := false
var _sleep_check_t := 0.0
var _sleep_twitch_t := 6.0 # seconds to the next twitch
var _sleep_twitch_u := -1.0 # >= 0 while one plays
var _sleep_twitch_bones: Array = [] # [bone, held rotation, curl axis, angle, delay]
static var _sfx_neck_crack: AudioStream = null


func is_dormant() -> bool:
	return state == State.DORMANT


## True from the wake call until the body is upright and free to move (a sleeper knocked down or crippled out of its
## pose counts until it is back on its feet or crawling). Never true for a corpse.
func is_waking() -> bool:
	if dead:
		return false
	return (state == State.DORMANT and _wake_t >= 0.0) or _rise_t >= 0.0


## True while settle_to_dormant() is still lowering the body into its pose.
func is_settling() -> bool:
	return not dead and state == State.DORMANT and _settle_t >= 0.0


## Poses the body ("SEATED" against whatever is behind it, "FLOOR" feigning death face down, "STANDING" slumped) and
## switches off its CPU work. Call after the node is in the tree. The node's origin is the floor point, +Z its facing.
func enter_dormant(pose_mode: String) -> bool:
	var mode := pose_mode.to_upper()
	if not DORMANT_POSES.has(mode):
		push_warning("Unknown dormant pose '%s'" % pose_mode)
		return false
	if dead or is_crawler or skeleton == null or rig_root == null or not is_inside_tree() or state == State.DORMANT:
		return false
	_drop_grab()
	_release_token()
	_end_sleep_breath()
	velocity = Vector3.ZERO
	_knockback_vel = Vector3.ZERO
	_wake_t = -1.0
	_rise_t = -1.0
	_settle_t = -1.0
	_low_mode = 0
	_low_grace_t = 0.0
	_crawl_w = 1.0
	_woke_emitted = false
	_prowl_on = false
	_prowl_hold = false
	_runner_burst_t = 0.0
	_runner_burst_k = 0.0
	_runner_wake_shriek_t = -1.0
	_silence_runner()
	state = State.DORMANT
	state_timer = 0.0
	dormant_pose = mode
	rig_root.position = Vector3.ZERO
	rig_root.rotation = Vector3.ZERO
	if sk_mod and is_instance_valid(sk_mod):
		sk_mod.active = false
	_capture_rest_pose()
	_pose_dormant(mode)
	_finish_dormant_entry()
	return true


## One frozen frame of the walk clip: the base every held pose is built on, so getting up blends straight back into the
## gait it resumes.
func _capture_rest_pose() -> void:
	_dormant_anim_time = fposmod(anim_phase, 1.4)
	if anim_player and is_instance_valid(anim_player):
		anim_player.active = true
		anim_player.speed_scale = 1.0
		_play_horror_anim("walk", _dormant_anim_time)
		anim_player.pause()
		anim_player.active = false
	_rest_pose = []
	for i in skeleton.get_bone_count():
		_rest_pose.append([skeleton.get_bone_pose_position(i), skeleton.get_bone_pose_rotation(i), skeleton.get_bone_pose_scale(i)])


func _pose_dormant(mode: String) -> void:
	# Bloater / runner proportions normally come from the modifier every frame; bake them into the held pose
	if (variant == Variant.EXPLODER or variant == Variant.RUNNER) and sk_mod is ZombieSkeletonModifier:
		(sk_mod as ZombieSkeletonModifier)._apply_body_shape(skeleton, 0.0)
	match mode:
		"SEATED":
			_pose_seated()
		"FLOOR":
			_pose_floor()
		"STANDING":
			_pose_standing()
	if not dismembered.is_empty():
		_apply_dismembered_local_scales()


## Culling bounds, collision and shadows for a body now holding its pose; physics goes off.
func _finish_dormant_entry() -> void:
	_set_dormant_aabb()
	# A body lying or sitting is walked over / past, not bumped into; bullets still hit it (raycast_skeleton is bone based)
	var solid := dormant_pose == "STANDING"
	collision_layer = 4 if solid else 0
	if _body_col:
		_body_col.disabled = not solid
	_set_shadow_casting(not OS.has_feature("web"))
	if growl_player:
		growl_player.stop()
	_dim_eyes()
	set_physics_process(false)
	_begin_sleep_breath()


## Starts the sleeper's breathing tick on the pose it now holds.
func _begin_sleep_breath() -> void:
	_dormant_posed = true
	_sleep_bones = []
	_sleep_twitch_bones = []
	if skeleton == null or dead:
		return
	for b: int in [spine_bone, spine1_bone, spine2_bone, neck_bone, l_shoulder_bone, r_shoulder_bone]:
		if b >= 0:
			_sleep_bones.append([b, skeleton.get_bone_pose_rotation(b)])
	_solve_sleep_breath()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(int(get_instance_id()) * 31 + 7)
	_sleep_rate = rng.randf_range(0.17, 0.25) # slow, and not quite at a living rate
	_sleep_ph = rng.randf()
	_sleep_twitch_t = rng.randf_range(3.0, 11.0)
	_sleep_twitch_u = -1.0
	_sleep_near = false
	_sleep_acc = 0.0
	_sleep_check_t = rng.randf_range(0.0, 0.4)
	set_process(not _sleep_bones.is_empty())


## Solves the breath for the pose this sleeper holds: the smallest twists of spine, spine1, spine2 and neck about the
## body's left-right axis that lift the chest SLEEP_CHEST_LIFT away from what it rests on at the top of a breath while
## the head keeps both its place and its angle. Fixed angles cannot do that for every pose (on a FLOOR sleeper they
## moved the head 3.5 mm and the chest 0.5 mm). Small-angle: a twist of a bone by a about axis k moves a point q of
## its subtree by a * k x (q - bone origin). Leaves _sleep_amp empty (the old fixed angles) if the pose is degenerate.
func _solve_sleep_breath() -> void:
	_sleep_amp = PackedFloat32Array()
	var bones: Array[int] = [spine_bone, spine1_bone, spine2_bone, neck_bone]
	if bones.has(-1) or head_bone < 0 or l_arm_bone < 0 or r_arm_bone < 0 or skeleton == null:
		return
	var across := _bone_w(l_arm_bone) - _bone_w(r_arm_bone)
	var s2 := _bone_w(spine2_bone)
	var hd := _bone_w(head_bone)
	var up_sp := _bone_w(neck_bone) - s2
	if across.length_squared() < 1e-6 or up_sp.length_squared() < 1e-6:
		return
	across = across.normalized()
	up_sp = up_sp.normalized()
	# the way the chest swells: its front for an upright body, straight up off the floor for a lying one (a body face
	# down lifts its back)
	var t := across.cross(up_sp).normalized()
	if absf(up_sp.y) < 0.5 and t.y < 0.0:
		t = -t
	var jh: Array[Vector3] = []
	var lift := PackedFloat32Array()
	for i in 4:
		var o := _bone_w(bones[i])
		jh.append(across.cross(hd - o))
		lift.append(across.cross(s2 - o).dot(t) if i < 2 else 0.0)
	if jh[0].length_squared() < 1e-6:
		return
	var g := jh[0].normalized()
	# rows: head angle (the twists cancel), head place (along the way it would move), chest lift
	var rows: Array[PackedFloat32Array] = [PackedFloat32Array([1.0, 1.0, 1.0, 1.0]),
		PackedFloat32Array([jh[0].dot(g), jh[1].dot(g), jh[2].dot(g), jh[3].dot(g)]), lift]
	# smallest angles meeting all three: a = R^T (R R^T)^-1 y with y = (0, 0, lift)
	var m := Basis()
	for r in 3:
		for c in 3:
			var d := 0.0
			for i in 4:
				d += rows[r][i] * rows[c][i]
			m[c][r] = d
	if absf(m.determinant()) < 1e-9:
		return
	var zv := m.inverse() * Vector3(0.0, 0.0, SLEEP_CHEST_LIFT)
	var amp := PackedFloat32Array()
	var biggest := 0.0
	for i in 4:
		var a := rows[0][i] * zv.x + rows[1][i] * zv.y + rows[2][i] * zv.z
		if not is_finite(a):
			return
		amp.append(a)
		biggest = maxf(biggest, absf(a))
	if biggest > 0.06: # a pose that needs more than ~3.4 degrees anywhere gets a shallower breath instead
		for i in 4:
			amp[i] *= 0.06 / biggest
	_sleep_amp = amp


## Puts every bone the breathing touched back exactly on the held pose.
func _rest_sleep_pose() -> void:
	if skeleton == null:
		return
	for e: Array in _sleep_bones:
		skeleton.set_bone_pose_rotation(int(e[0]), e[1])
	for e: Array in _sleep_twitch_bones:
		skeleton.set_bone_pose_rotation(int(e[0]), e[1])
	_sleep_twitch_bones = []
	_sleep_twitch_u = -1.0


func _end_sleep_breath() -> void:
	if not _sleep_bones.is_empty() or not _sleep_twitch_bones.is_empty():
		_rest_sleep_pose()
	_sleep_bones = []
	_sleep_near = false
	set_process(false)


## Runs only for a live sleeper holding its pose (every other body has processing switched off): the breath, and the
## odd twitch of a hand. Near the camera only; a body out of sight or under a shroud is put back on its pose and left.
func _process(delta: float) -> void:
	if state != State.DORMANT or dead or _wake_t >= 0.0 or _settle_t >= 0.0 or skeleton == null or _sleep_bones.is_empty():
		_end_sleep_breath()
		return
	_sleep_check_t -= delta
	if _sleep_check_t <= 0.0:
		_sleep_check_t = 0.4
		var near := false
		if is_visible_in_tree() and not has_meta(&"under_shroud"):
			var vp := get_viewport()
			var cam := vp.get_camera_3d() if vp else null
			near = cam != null and cam.global_position.distance_squared_to(global_position) < SLEEP_BREATH_RANGE * SLEEP_BREATH_RANGE
		if _sleep_near and not near:
			_rest_sleep_pose()
		_sleep_near = near
	if not _sleep_near:
		return
	_sleep_acc += delta
	if _sleep_acc < 0.033:
		return
	var dt := _sleep_acc
	_sleep_acc = 0.0
	_sleep_ph = fposmod(_sleep_ph + dt * _sleep_rate, 1.0)
	# in over two fifths of the cycle, out over the next half, then a held pause
	var br := smoothstep(0.0, 0.40, _sleep_ph) * (1.0 - smoothstep(0.42, 0.92, _sleep_ph))
	var across := _bone_w(l_arm_bone) - _bone_w(r_arm_bone)
	if across.length_squared() < 1e-6:
		return
	across = across.normalized()
	for e: Array in _sleep_bones:
		skeleton.set_bone_pose_rotation(int(e[0]), e[1])
	# The ribcage lifts as it fills: a degree or so up the spine, a few millimetres at the chest, and the head stays
	# where it rests (amplitudes solved for this pose in _solve_sleep_breath)
	if _sleep_amp.size() == 4:
		_twist_bone(spine_bone, across, _sleep_amp[0] * br)
		_twist_bone(spine1_bone, across, _sleep_amp[1] * br)
		_twist_bone(spine2_bone, across, _sleep_amp[2] * br)
		_twist_bone(neck_bone, across, _sleep_amp[3] * br)
		# the shoulders keep their angle, so the arms lie where they were left instead of sweeping with the ribcage
		var arm := -(_sleep_amp[0] + _sleep_amp[1] + _sleep_amp[2]) * br
		_twist_bone(l_shoulder_bone, across, arm)
		_twist_bone(r_shoulder_bone, across, arm)
	else:
		_twist_bone(spine_bone, across, 0.004 * br)
		_twist_bone(spine1_bone, across, -0.011 * br)
		_twist_bone(spine2_bone, across, -0.008 * br)
		_twist_bone(neck_bone, across, 0.015 * br)
	_sleep_twitch_t -= dt
	if _sleep_twitch_u < 0.0 and _sleep_twitch_t <= 0.0:
		var right := randf() < 0.5
		if dismembered.has("ARM_R" if right else "ARM_L"):
			right = not right
		_sleep_twitch_bones = []
		if not dismembered.has("ARM_R" if right else "ARM_L"):
			var n := 0
			for f: Array in _finger_curls(r_hand_bone if right else l_hand_bone, right):
				if randf() < 0.65:
					_sleep_twitch_bones.append([f[0], f[1], f[2], randf_range(0.16, 0.34), float(n) * randf_range(0.04, 0.10)])
					n += 1
		_sleep_twitch_u = 0.0 if not _sleep_twitch_bones.is_empty() else -1.0
		_sleep_twitch_t = randf_range(4.5, 13.0)
	if _sleep_twitch_u >= 0.0:
		_sleep_twitch_u += dt / 0.42
		for e: Array in _sleep_twitch_bones:
			var u := clampf(_sleep_twitch_u - float(e[4]), 0.0, 1.0)
			# a quick curl, a slower letting go
			var env := sin(minf(u * 2.2, 1.0) * PI * 0.5) * (1.0 - smoothstep(0.45, 1.0, u))
			skeleton.set_bone_pose_rotation(int(e[0]), Quaternion(e[2] as Vector3, float(e[3]) * env) * (e[1] as Quaternion))
		if _sleep_twitch_u >= 1.35:
			for e: Array in _sleep_twitch_bones:
				skeleton.set_bone_pose_rotation(int(e[0]), e[1])
			_sleep_twitch_bones = []
			_sleep_twitch_u = -1.0


## The first joint of each finger of `hand` (not the thumb) with the axis that curls it toward the palm, in the hand
## bone's frame: [[bone, current rotation, axis], ...].
func _finger_curls(hand: int, right: bool) -> Array:
	var out: Array = []
	if hand < 0 or skeleton == null:
		return out
	var kids := skeleton.get_bone_children(hand)
	var index_b := -1
	var pinky_b := -1
	var middle_b := -1
	var fingers: Array[int] = []
	for c in kids:
		var nm := skeleton.get_bone_name(c).to_lower()
		if "thumb" in nm:
			continue
		if "index" in nm:
			index_b = c
		elif "pinky" in nm:
			pinky_b = c
		elif "middle" in nm:
			middle_b = c
		fingers.append(c)
	if index_b < 0 or pinky_b < 0 or middle_b < 0:
		return out
	# palm normal from the knuckle line and the finger direction (mirrored for the left hand)
	var across := _bone_w(index_b) - _bone_w(pinky_b)
	var along := _bone_w(middle_b) - _bone_w(hand)
	var palm := across.cross(along) * (1.0 if right else -1.0)
	var axis_w := along.cross(palm)
	if axis_w.length_squared() < 1e-10:
		return out
	var hand_w := (skeleton.global_basis.orthonormalized() * skeleton.get_bone_global_pose(hand).basis.orthonormalized()).orthonormalized()
	var axis := (hand_w.inverse() * axis_w.normalized()).normalized()
	for f in fingers:
		out.append([f, skeleton.get_bone_pose_rotation(f), axis])
	return out


func _dim_eyes() -> void:
	_eye_e = 0.0
	for em in _eye_mats:
		em.emission_energy_multiplier = 0.0
	if _eye_glint:
		_eye_glint.visible = false


## Starts the wake tell toward `target_pos` (the noise / light that woke it). Movement begins only after the tell
## (never shorter than DORMANT_MIN_TELL) and the get-up that follows it. `cause` is passed on to dormant_woke.
func wake_from_dormant(target_pos: Vector3, tell_delay: float = 0.65, cause: String = "scripted") -> bool:
	if state != State.DORMANT or _wake_t >= 0.0 or dead:
		return false
	_settle_t = -1.0 # roused half-way down: the tell plays from where the body is
	_end_sleep_breath()
	_wake_delay = maxf(tell_delay, DORMANT_MIN_TELL)
	_wake_t = 0.0
	_wake_scraped = false
	_tell_cracks = 0
	if neck_bone >= 0:
		_tell_neck = skeleton.get_bone_pose_rotation(neck_bone)
	if head_bone >= 0:
		_tell_head = skeleton.get_bone_pose_rotation(head_bone)
	var local := global_transform.basis.orthonormalized().inverse() * (target_pos - global_position)
	_wake_yaw = clampf(atan2(local.x, local.z), -1.05, 1.05)
	# the head cracks over toward the side it turned to (either, when the noise is dead ahead)
	_tell_side = (1.0 if _wake_yaw >= 0.0 else -1.0) if absf(_wake_yaw) > 0.15 else (1.0 if randf() < 0.5 else -1.0)
	# the hand that is on the floor claws at it while the shudder builds
	_tell_fingers = []
	if _dormant_posed and dormant_pose != "STANDING":
		var claw_right := dismembered.has("ARM_L")
		if not dismembered.has("ARM_R" if claw_right else "ARM_L"):
			for f: Array in _finger_curls(r_hand_bone if claw_right else l_hand_bone, claw_right):
				_tell_fingers.append([f[0], f[1], f[2], randf_range(0.30, 0.52)])
	if growl_player and not _growl_streams.is_empty():
		growl_player.stream = _growl_streams[randi() % _growl_streams.size()]
		growl_player.pitch_scale = randf_range(0.62, 0.74)
		growl_player.volume_db = 0.0
		growl_player.play()
	set_physics_process(true)
	_emit_woke(cause)
	return true


## Rouses a sleeping body immediately (it was hit, burnt, shocked, blasted or enraged): no tell, a faster get-up.
func dormant_disturb(cause: String = "damage") -> void:
	if state != State.DORMANT or dead:
		return
	_begin_dormant_rise(true)
	_emit_woke(cause)


func _emit_woke(cause: String) -> void:
	if _woke_emitted:
		return
	_woke_emitted = true
	dormant_woke.emit(self, cause)


## Lowers an awake body back into a held pose over `blend_dur` seconds (the sleepers settle when the lights go),
## clearing its attack and status state first. Does nothing for a corpse, a ragdoll, a crawler, a hellhound, a body
## already asleep, or a Siege Brute whose ruptured tank is about to blow.
func settle_to_dormant(pose: String = "SEATED", blend_dur: float = 0.85) -> void:
	var mode := pose.to_upper()
	if not DORMANT_POSES.has(mode):
		push_warning("Unknown dormant pose '%s'" % pose)
		return
	if dead or _ragdoll_active or is_crawler or variant == Variant.HELLHOUND or skeleton == null or rig_root == null \
			or not is_inside_tree() or _vent_timer > 0.0 or (state == State.DORMANT and _wake_t < 0.0):
		return
	_calm_for_dormancy()
	_end_sleep_breath()
	_dormant_posed = false
	var from := _capture_pose()
	if sk_mod and is_instance_valid(sk_mod):
		sk_mod.active = false
	if _rest_pose.size() == skeleton.get_bone_count():
		# Bones the walk clip does not key still hold an older pose: put them back before sampling a new rest frame
		for i in skeleton.get_bone_count():
			skeleton.set_bone_pose_position(i, _rest_pose[i][0])
			skeleton.set_bone_pose_rotation(i, _rest_pose[i][1])
			skeleton.set_bone_pose_scale(i, _rest_pose[i][2])
	_restore_dormant_aabbs()
	_capture_rest_pose()
	# Compose the target where the body will end up: on the floor, and for a face-down pose facing clear floor
	var start_pos := global_position
	var start_yaw := rotation.y
	var floor_pos := _floor_under(start_pos)
	var yaw := _clear_lie_yaw(floor_pos, start_yaw) if mode == "FLOOR" else start_yaw
	global_position = floor_pos
	rotation.y = yaw
	var to := _compose_dormant_pose(mode)
	global_position = start_pos
	rotation.y = start_yaw
	# Body proportions (bloater / runner) are baked in the target: take them at once, the modifier is off from here on
	var from_bones: Array = from["bones"]
	for i in from_bones.size():
		from_bones[i][2] = to["bones"][i][2]
	_settle_from = from
	_settle_to = to
	_settle_from_pos = start_pos
	_settle_to_pos = floor_pos
	_settle_from_yaw = start_yaw
	_settle_to_yaw = yaw
	state = State.DORMANT
	state_timer = 0.0
	dormant_pose = mode
	_woke_emitted = false
	_wake_t = -1.0
	_rise_t = -1.0
	_low_mode = 0
	_low_grace_t = 0.0
	_crawl_w = 1.0
	_settle_t = 0.0
	_settle_dur = maxf(blend_dur, 0.2)
	var solid := mode == "STANDING"
	collision_layer = 4 if solid else 0
	if _body_col:
		_body_col.disabled = not solid
	_blend_pose(_settle_from, _settle_to, 0.0, true)
	set_physics_process(true)


## Everything an awake body carries that a sleeper must not: attack, telegraph, status effects and momentum.
func _calm_for_dormancy() -> void:
	_drop_grab()
	_release_token()
	_prowl_on = false
	_prowl_hold = false
	_runner_burst_t = 0.0
	_runner_burst_k = 0.0
	_runner_telegraphed = false
	_silence_runner()
	velocity = Vector3.ZERO
	_knockback_vel = Vector3.ZERO
	_kd_slide = Vector3.ZERO
	_kd_sliding = false
	_knock_lay = 0.0
	_special = ""
	_combo_left = 0
	_boss_dash = false
	strike_hit_done = true
	parry_vulnerable = 0.0
	_enrage_timer = 0.0
	_kneel_stun_timer = 0.0
	_kneel_amt = 0.0
	_armor_flinch = 0.0
	poise = 0.0
	poise_immunity = 0.0
	disabled_arm_timer = 0.0
	disabled_arm_side = 0
	burn_timer = 0.0
	burn_dps = 0.0
	_burn_heat_level = 0.0
	_burn_flail = 0.0
	_burn_live = 0.0
	for cm in _burn_char_mats:
		if cm:
			cm.set_shader_parameter("burn_live", 0.0)
	if is_instance_valid(_burn_crackle):
		_burn_crackle.queue_free()
		_burn_crackle = null
	_set_burn_fx_visible(false)
	shock_timer = 0.0
	_shock_accum = 0.0
	_shock_blend = 0.0
	_shock_kneel = 0.0
	_shock_peak = 0.0
	_shock_skid_t = 0.0
	_free_shock_fx()
	bleed_timer = 0.0
	if _status_light and is_instance_valid(_status_light):
		_status_light.visible = false
	_tele_charge = 0.0
	if _tele_audio and _tele_audio.playing:
		_tele_audio.stop()
	if _tele_light and is_instance_valid(_tele_light):
		_tele_light.visible = false
	if _tele_drips and is_instance_valid(_tele_drips):
		_tele_drips.emitting = false
	if CombatDirector.instance:
		CombatDirector.instance.cancel_slam_telegraph(self)
	_hit_hitch = 0.0
	_fire_heat = 0.0
	_skid_t = 0.0
	_lunge_t = 0.0
	_crawl_eager = 0.0
	_reel_gut = 0.0
	if sk_mod and sk_mod is ZombieSkeletonModifier:
		var sm := sk_mod as ZombieSkeletonModifier
		sm._spring_rot.clear()
		sm._spring_vel.clear()
		sm._pelvis_spring_y = 0.0
		sm._pelvis_vel_y = 0.0
		sm._jit_rot.clear()
		sm._jit_vel.clear()
		sm._jolt_pos = Vector3.ZERO
		sm._jolt_vel = Vector3.ZERO
		sm._fl_t.fill(0.0)
		sm._fl_e.fill(0.0)
		sm._fl_lag.fill(0.0)
		sm._fl_live = false
		sm._reach = 0.0
		sm._reel = 0.0


func _tick_settle(delta: float) -> void:
	_settle_t += delta
	var u := clampf(_settle_t / _settle_dur, 0.0, 1.0)
	var k := smoothstep(0.0, 1.0, u)
	global_position = _settle_from_pos.lerp(_settle_to_pos, k)
	rotation.y = lerp_angle(_settle_from_yaw, _settle_to_yaw, k)
	_blend_pose(_settle_from, _settle_to, k, true)
	if u >= 1.0:
		_settle_t = -1.0
		_finish_dormant_entry()


func _floor_under(at: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	if space == null:
		return at
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.5, at + Vector3.DOWN * 4.0, 1)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	return at if hit.is_empty() else Vector3(at.x, (hit["position"] as Vector3).y, at.z)


## A face-down body needs about 1.75 m of clear floor ahead: keep the facing if that is clear, else take the nearest
## turn that is (the most open one if none).
func _clear_lie_yaw(at: Vector3, yaw: float) -> float:
	var space := get_world_3d().direct_space_state
	if space == null:
		return yaw
	var from := at + Vector3.UP * 0.3
	var best_yaw := yaw
	var best_d := -1.0
	for off in [0.0, PI * 0.25, -PI * 0.25, PI * 0.5, -PI * 0.5, PI * 0.75, -PI * 0.75, PI]:
		var y := yaw + float(off)
		var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(sin(y), 0.0, cos(y)) * 1.75, 1)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return y
		var d := from.distance_to(hit["position"])
		if d > best_d:
			best_d = d
			best_yaw = y
	return best_yaw


func _capture_pose() -> Dictionary:
	var bones: Array = []
	for i in skeleton.get_bone_count():
		bones.append([skeleton.get_bone_pose_position(i), skeleton.get_bone_pose_rotation(i), skeleton.get_bone_pose_scale(i)])
	return {"bones": bones, "pos": rig_root.position, "rot": rig_root.rotation}


## Sets the skeleton and rig to a blend of two poses. Scales follow only when asked: during a get-up or a fall the live
## modifier owns the body proportions.
func _blend_pose(from: Dictionary, to: Dictionary, k: float, scales := false) -> void:
	var a: Array = from["bones"]
	var b: Array = to["bones"]
	if a.size() != skeleton.get_bone_count() or b.size() != a.size():
		return
	for i in a.size():
		skeleton.set_bone_pose_position(i, (a[i][0] as Vector3).lerp(b[i][0], k))
		skeleton.set_bone_pose_rotation(i, (a[i][1] as Quaternion).slerp(b[i][1], k))
		if scales:
			skeleton.set_bone_pose_scale(i, (a[i][2] as Vector3).lerp(b[i][2], k))
	rig_root.position = (from["pos"] as Vector3).lerp(to["pos"], k)
	rig_root.rotation = (from["rot"] as Vector3).lerp(to["rot"], k)
	if not dismembered.is_empty():
		_apply_dismembered_local_scales()


## Builds the held pose for `mode` on the rest frame and returns it, leaving the body exactly as it was.
func _compose_dormant_pose(mode: String) -> Dictionary:
	var live := _capture_pose()
	var was := state
	state = State.DORMANT # the body-shape bake must not add the live waddle layer
	_blend_pose(_rest_pose_at(Vector3.ZERO, Vector3.ZERO), _rest_pose_at(Vector3.ZERO, Vector3.ZERO), 0.0, true)
	_pose_dormant(mode)
	var out := _capture_pose()
	_blend_pose(live, live, 0.0, true)
	state = was
	return out


## The standing walk frame, with the rig where the caller wants it.
func _rest_pose_at(pos: Vector3, rot: Vector3) -> Dictionary:
	return {"bones": _rest_pose, "pos": pos, "rot": rot}


func _clamp_head_height(max_y: float) -> void:
	if head_bone < 0:
		return
	var over := _bone_w(head_bone).y - max_y
	if over > 0.0:
		rig_root.global_position.y -= over


func _keep_soles_on_floor() -> void:
	var thigh := _thigh_length()
	var low := minf(_bone_w(l_foot_bone).y, _bone_w(r_foot_bone).y) - thigh * 0.17
	if low < global_position.y:
		rig_root.global_position.y += global_position.y - low


## A staged get-up blends its composed poses bone by bone, and a leg swinging forward under a body that is still low
## passes its knee and foot down through the floor. _keep_soles_on_floor alone hoisted the whole rig clear of it: the
## body floated up to 0.37 m in mid heave and dropped back, tearing the planted palm off the floor. Instead the leg
## folds on the floor: the knee slides up onto it on the same heading from the hip, the shin keeps its bend round the
## knee and then turns about the knee hinge (the smallest turn, never past straight or a full fold) until the ankle
## clears the floor, and the foot keeps the attitude it had. Whatever is left still lifts the rig.
func _fold_legs_onto_floor() -> void:
	var t := _thigh_length()
	var knee_min := global_position.y + t * 0.09
	var foot_min := global_position.y + t * 0.17
	for side in 2:
		var hb := l_upleg_bone if side == 0 else r_upleg_bone
		var kb := l_leg_bone if side == 0 else r_leg_bone
		var fb := l_foot_bone if side == 0 else r_foot_bone
		if hb < 0 or kb < 0 or fb < 0 or dismembered.has("LEG_L" if side == 0 else "LEG_R"):
			continue
		var h := _bone_w(hb)
		var k := _bone_w(kb)
		var f := _bone_w(fb)
		if k.y >= knee_min and f.y >= foot_min:
			continue
		var thigh := k - h
		var lt := thigh.length()
		if lt < 0.01 or k.distance_to(f) < 0.01:
			continue
		var k2 := k
		var dy := knee_min - h.y
		if k.y < knee_min and absf(dy) < lt:
			var hz := Vector3(thigh.x, 0.0, thigh.z)
			if hz.length_squared() < 1e-8:
				hz = global_transform.basis.z
			k2 = h + hz.normalized() * sqrt(lt * lt - dy * dy) + Vector3.UP * dy
		var a := thigh / lt
		var b := (k2 - h) / lt
		var rot := Basis.IDENTITY
		var c := a.cross(b)
		if c.length_squared() > 1e-10:
			rot = Basis(c.normalized(), a.angle_to(b))
		var shin := rot * (f - k)
		var bend := b.angle_to(shin)
		var hinge := b.cross(shin)
		if shin.y + k2.y < foot_min and bend > 0.05 and hinge.length_squared() > 1e-10:
			hinge = hinge.normalized()
			var along := hinge * hinge.dot(shin)
			var pa := along.y
			var ca := (shin - along).y
			var sa := hinge.cross(shin).y
			var rr := sqrt(ca * ca + sa * sa)
			if rr > 1e-5:
				var phi := atan2(sa, ca)
				var want := clampf((foot_min - k2.y - pa) / rr, -1.0, 1.0)
				var dl := acos(want)
				var best := 0.0
				var found := false
				for cand: float in [wrapf(phi + dl, -PI, PI), wrapf(phi - dl, -PI, PI)]:
					var nb := bend + cand
					if nb < 0.02 or nb > 2.6:
						continue
					if not found or absf(cand) < absf(best):
						best = cand
						found = true
				if found:
					shin = Basis(hinge, best) * shin
		var f2 := k2 + shin
		var foot_par := skeleton.get_bone_parent(fb)
		var fq := skeleton.get_bone_global_pose(fb).basis.get_rotation_quaternion()
		_ik_limb(hb, kb, fb, f2, k2 - (h + f2) * 0.5)
		if foot_par >= 0:
			skeleton.set_bone_pose_rotation(fb, skeleton.get_bone_global_pose(foot_par).basis.get_rotation_quaternion().inverse() * fq)


## A SEATED / FLOOR sleeper that has been roused but is not yet on its feet.
func _is_low_sleeper_rising() -> bool:
	return not dead and _rise_t >= 0.0 and (dormant_pose == "SEATED" or dormant_pose == "FLOOR") \
			and skeleton != null and _rest_pose.size() == skeleton.get_bone_count()


func _begin_low_knockdown() -> void:
	_low_mode = 1
	_low_ceiling = _bone_w(head_bone).y - global_position.y + LOW_HEAD_RISE
	_low_from = _capture_pose()
	_low_to = _compose_dormant_pose("FLOOR")


## Driven by _tick_knockdown: tip from wherever the body was onto its face, lie there, then get up.
func _tick_low_knockdown(fall: float, down_end: float, getup: float) -> void:
	if _knock_t <= down_end:
		_blend_pose(_low_from, _low_to, smoothstep(0.0, 1.0, clampf(_knock_t / fall, 0.0, 1.0)))
		_clamp_head_height(global_position.y + _low_ceiling)
		return
	var k := smoothstep(0.0, 1.0, clampf((_knock_t - down_end) / getup, 0.0, 1.0))
	_blend_pose(_low_to, _rest_pose_at(Vector3.ZERO, Vector3.ZERO), k)
	_keep_soles_on_floor()


func _begin_low_crawl() -> void:
	_low_mode = 2
	_low_t = 0.0
	_crawl_w = 0.0
	var head_h := _bone_w(head_bone).y - global_position.y
	_low_ceiling = head_h + LOW_HEAD_RISE
	_low_head_cap = head_h + LOW_CRAWL_HEAD_RISE
	_low_from = _capture_pose()
	# The crawl rig trails 0.92 m behind the origin: move the origin forward under the body (where there is room), so
	# the legs do not sweep back through a wall or slide along the floor
	var shift := _crawl_origin_shift()
	if shift > 0.01:
		global_position += global_transform.basis.z.normalized() * shift
		_low_from["pos"] = (_low_from["pos"] as Vector3) - Vector3(0.0, 0.0, shift)
		rig_root.position = _low_from["pos"]
		reset_physics_interpolation()
	_low_to = _rest_pose_at(Vector3(0.0, 0.24, -0.92), Vector3(1.44, 0.0, 0.0))


func _crawl_origin_shift() -> float:
	var space := get_world_3d().direct_space_state
	if space == null:
		return 0.0
	var fwd := global_transform.basis.z.normalized()
	var at := global_position + Vector3.UP * 0.4
	var want := 0.92
	if dormant_pose == "SEATED":
		# the hips are already over the origin: only make room for the legs if there is a wall behind
		var back_q := PhysicsRayQueryParameters3D.create(at, at - fwd * 1.3, 1)
		back_q.exclude = [get_rid()]
		var back := space.intersect_ray(back_q)
		want = 0.0 if back.is_empty() else clampf(0.95 - at.distance_to(back["position"]), 0.0, 0.92)
	if want <= 0.0:
		return 0.0
	var ahead_q := PhysicsRayQueryParameters3D.create(at, at + fwd * (want + 0.36), 1)
	ahead_q.exclude = [get_rid()]
	var ahead := space.intersect_ray(ahead_q)
	if not ahead.is_empty():
		want = clampf(at.distance_to(ahead["position"]) - 0.36, 0.0, want)
	return want


func _tick_low_crawl(delta: float) -> void:
	_low_t += delta
	var u := clampf(_low_t / LOW_CRAWL_BLEND, 0.0, 1.0)
	_blend_pose(_low_from, _low_to, smoothstep(0.0, 1.0, u))
	_clamp_head_height(global_position.y + _low_ceiling)
	if u >= 1.0:
		var held_pos := rig_root.position
		var held_rot := rig_root.rotation
		_finish_dormant_rise()
		rig_root.position = held_pos # the crawl gait's own lerp carries it the last few centimetres
		rig_root.rotation = held_rot
		_low_grace_t = LOW_CRAWL_GRACE


## Stage 1 of the wake, the tell. Nothing for a breath; then the head SNAPS round onto whatever woke it (a tenth of a
## second, overshooting and settling), cracks over onto one shoulder in two ratchet clicks and holds there, while a
## shudder builds through the neck and the hand on the floor claws at it.
func _tick_dormant_tell(delta: float) -> void:
	if _wake_t < 0.0:
		set_physics_process(false)
		return
	_wake_t += delta
	var u := clampf(_wake_t / _wake_delay, 0.0, 1.0)
	var fwd := global_transform.basis.z.normalized()
	var nod_axis := Vector3.UP.cross(fwd).normalized()
	var lift := -0.55 if dormant_pose == "SEATED" else (-0.40 if dormant_pose == "STANDING" else -0.65) # face-down heads peel off the floor
	var yaw_k := 0.5 if dormant_pose == "FLOOR" else 1.0
	var pre := sin(clampf(u / 0.16, 0.0, 1.0) * PI) * 0.035 # the first sign: a twitch before anything moves
	var sn := clampf((u - 0.16) / 0.13, 0.0, 1.0) - 1.0
	var snap := (1.0 + 2.70158 * sn * sn * sn + 1.70158 * sn * sn) if u > 0.16 else 0.0 # ease-out with a 10% overshoot
	var cant := (smoothstep(0.34, 0.40, u) * 0.55 + smoothstep(0.50, 0.55, u) * 0.45) * 0.34 * _tell_side
	var shud := smoothstep(0.58, 1.0, u)
	var tremor := (sin(_wake_t * 41.0) * 0.030 + sin(_wake_t * 67.0) * 0.014) * shud
	if neck_bone >= 0:
		skeleton.set_bone_pose_rotation(neck_bone, _tell_neck)
		_twist_bone(neck_bone, Vector3.UP, _wake_yaw * yaw_k * 0.45 * snap)
		_twist_bone(neck_bone, nod_axis, lift * 0.4 * snap + pre)
		_twist_bone(neck_bone, fwd, cant * 0.45)
	if head_bone >= 0:
		skeleton.set_bone_pose_rotation(head_bone, _tell_head)
		_twist_bone(head_bone, Vector3.UP, _wake_yaw * yaw_k * 0.55 * snap + tremor)
		_twist_bone(head_bone, nod_axis, lift * 0.6 * snap + tremor * 0.6)
		_twist_bone(head_bone, fwd, cant * 0.55)
	if not _tell_fingers.is_empty():
		var claw := smoothstep(0.30, 0.52, u)
		for i in _tell_fingers.size():
			var e: Array = _tell_fingers[i]
			var grip := claw * (0.78 + 0.22 * sin(_wake_t * 23.0 + float(i) * 1.9) * shud)
			skeleton.set_bone_pose_rotation(int(e[0]), Quaternion(e[2] as Vector3, float(e[3]) * grip) * (e[1] as Quaternion))
	# each ratchet of the neck is a dry crack
	var cracks := (1 if u >= 0.36 else 0) + (1 if u >= 0.52 else 0)
	if cracks > _tell_cracks:
		_tell_cracks = cracks
		if _sfx_neck_crack == null and ResourceLoader.exists("res://assets/audio/melee_bone_crack.wav"):
			_sfx_neck_crack = load("res://assets/audio/melee_bone_crack.wav")
		if impact_audio and _sfx_neck_crack:
			impact_audio.stream = _sfx_neck_crack
			impact_audio.pitch_scale = randf_range(1.30, 1.45) if cracks == 1 else randf_range(1.08, 1.18)
			impact_audio.volume_db = -9.0
			impact_audio.play()
	if _wake_t >= _wake_delay:
		_begin_dormant_rise(false)


## Stages 2 and 3 of the wake: the heave up off the floor / wall through the composed in-between poses, and the commit
## into the walk frame. `staged` false (or a pose that never finished settling) gives the plain blend straight up.
func _begin_dormant_rise(from_damage: bool, staged: bool = true) -> void:
	set_physics_process(true)
	_end_sleep_breath()
	_wake_t = -1.0
	_settle_t = -1.0
	_low_mode = 0
	_rise_dur = float(DORMANT_RISE.get(dormant_pose, 0.8)) * (0.6 if from_damage else 1.0)
	_rise_t = 0.0
	_rise_clock = 0.0
	_rise_vel = Vector3.ZERO
	_rise_from = []
	for i in skeleton.get_bone_count():
		_rise_from.append([skeleton.get_bone_pose_position(i), skeleton.get_bone_pose_rotation(i)])
		# Held proportions come off here; the live modifier re-applies them every frame (ragdolls need uniform bones)
		skeleton.set_bone_pose_scale(i, _rest_pose[i][2])
	if not dismembered.is_empty():
		_apply_dismembered_local_scales()
	_rise_root_pos = rig_root.position
	_rise_root_rot = rig_root.rotation
	_rise_keys = []
	_rise_adv = 0.0
	_rise_adv_done = 0.0
	_palm_anchor_ok = false
	_palm_released = false
	_palm_pin_w = 0.0
	_palm_fade_u = -1.0
	if staged and _dormant_posed and RISE_KEY_U.has(dormant_pose) and not dismembered.has("LEG_L") and not dismembered.has("LEG_R"):
		_build_rise_keys()
	_dormant_posed = false
	if sk_mod and is_instance_valid(sk_mod):
		sk_mod.active = true
	state = State.CHASE
	collision_layer = 4
	if _body_col:
		_body_col.disabled = false
	if variant == Variant.RUNNER:
		# It comes up screaming. A beat later, so one killed where it sleeps (a silent takedown) never makes a sound.
		_runner_wake_shriek_t = 0.12 if from_damage else 0.05
		_runner_wake_tries = 0
		_runner_telegraphed = true
	if not _rise_keys.is_empty():
		# the drag of cloth and hands on concrete as the body starts to come up
		if _sfx_dormant_scrape == null and ResourceLoader.exists("res://assets/audio/reload_cloth.wav"):
			_sfx_dormant_scrape = load("res://assets/audio/reload_cloth.wav")
		if impact_audio and _sfx_dormant_scrape:
			impact_audio.stream = _sfx_dormant_scrape
			impact_audio.pitch_scale = randf_range(0.55, 0.68)
			impact_audio.volume_db = 2.0
			impact_audio.play()
			_wake_scraped = true


## How far along its facing the body may travel while it gets up: clear of the world and short of the prey.
func _rise_room(want: float) -> float:
	if want <= 0.0 or not is_inside_tree():
		return 0.0
	var fwd := global_transform.basis.z.normalized()
	var room := want
	var space := get_world_3d().direct_space_state
	if space:
		for h: float in [0.35, 1.0]:
			var from := global_position + Vector3.UP * h
			var q := PhysicsRayQueryParameters3D.create(from, from + fwd * (want + 0.55), 1)
			q.exclude = [get_rid()]
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				room = minf(room, from.distance_to(hit["position"]) - 0.55)
	if target != null and is_instance_valid(target):
		var to := target.global_position - global_position
		to.y = 0.0
		var along := to.dot(fwd)
		if along > 0.0 and (to - fwd * along).length() < 0.9:
			room = minf(room, along - 0.95)
	return clampf(room, 0.0, want)


## Composes the in-between poses of the get-up on the walk frame (the body is left exactly as it was) and lines the
## track up: [0, held pose] .. [1, walk frame standing `_rise_adv` further along its facing].
func _build_rise_keys() -> void:
	var held := _capture_pose()
	var t := _thigh_length()
	var want := t * 2.3 if dormant_pose == "FLOOR" else (t * 0.95 if dormant_pose == "SEATED" else t * 0.40)
	_rise_adv = _rise_room(want)
	var us: Array = RISE_KEY_U[dormant_pose]
	var mode := dormant_pose
	var keys: Array = [[0.0, held]]
	var was := state
	state = State.DORMANT
	for stage in us.size():
		_blend_pose(_rest_pose_at(Vector3.ZERO, Vector3.ZERO), _rest_pose_at(Vector3.ZERO, Vector3.ZERO), 0.0, true)
		match mode:
			"SEATED":
				_pose_rise_seated(stage)
			"FLOOR":
				_pose_rise_floor(stage)
			_:
				_pose_rise_standing()
		if stage == 0 and (mode == "SEATED" or mode == "FLOOR") and l_hand_bone >= 0 and not dismembered.has("ARM_L"):
			_palm_anchor = _bone_w(l_hand_bone)
			_palm_anchor_ok = true
		keys.append([float(us[stage]), _capture_pose()])
	state = was
	_blend_pose(held, held, 0.0, true)
	for i in skeleton.get_bone_count():
		skeleton.set_bone_pose_scale(i, _rest_pose[i][2])
	if not dismembered.is_empty():
		_apply_dismembered_local_scales()
	var fwd_l := Vector3(0.0, 0.0, _rise_adv)
	keys.append([1.0, _rest_pose_at(fwd_l, Vector3.ZERO)])
	_rise_keys = keys
	# which limb each bone belongs to: the limbs run a little ahead of or behind the trunk, so nothing rises in step
	var n := skeleton.get_bone_count()
	_rise_groups.resize(n)
	for b in n:
		var g := 0
		var c := b
		while c >= 0 and g == 0:
			if c == l_shoulder_bone:
				g = 1
			elif c == r_shoulder_bone:
				g = 2
			elif c == l_upleg_bone:
				g = 3
			elif c == r_upleg_bone:
				g = 4
			c = skeleton.get_bone_parent(c)
		_rise_groups[b] = g
	if _face_local == Vector3.ZERO and head_bone >= 0:
		# the face points along the rig's +Z in the rest pose
		var to_sk := _accum_local_to(skeleton, rig_root).basis.inverse()
		_face_local = (skeleton.get_bone_global_rest(head_bone).basis.orthonormalized().inverse() * (to_sk * Vector3(0.0, 0.0, 1.0))).normalized()


## SEATED get-up. Stage 0: both heels dragged in, the trunk rocked forward off the wall onto a planted left palm, the
## right hand gripping its knee. Stage 1: up onto its haunches over those feet, back hunched, hands off the floor.
func _pose_rise_seated(stage: int) -> void:
	var fwd := global_transform.basis.z.normalized()
	var up := Vector3.UP
	var o := global_position
	var floor_y := o.y
	var t := _thigh_length()
	var out_ll := _limb_out(l_upleg_bone)
	var out_rl := _limb_out(r_upleg_bone)
	var out_la := _limb_out(l_arm_bone)
	var out_ra := _limb_out(r_arm_bone)
	var ankle_y := floor_y + t * 0.19
	# the feet are planted at the same two spots through both stages (the body comes up over them)
	var reach := minf(1.0, 0.45 + _rise_adv / maxf(t * 0.95, 0.01) * 0.55)
	var foot_l := Vector3(o.x, ankle_y, o.z) + fwd * (t * 1.05 * reach) + out_ll * (t * 0.42)
	var foot_r := Vector3(o.x, ankle_y, o.z) + fwd * (t * 0.90 * reach) + out_rl * (t * 0.42)
	if stage == 0:
		rig_root.global_position += up * ((floor_y + t * 0.42) - _bone_w(hips_bone).y) + fwd * (t * 0.10)
		_point_bone(spine_bone, spine1_bone, up * 0.92 + fwd * 0.30)
		_point_bone(spine1_bone, spine2_bone, up * 0.82 + fwd * 0.52 + out_la * 0.06)
		_point_bone(spine2_bone, neck_bone, up * 0.74 + fwd * 0.62 + out_la * 0.10)
		# the trunk sinks forward onto the palm until the arm is bent under it: hung off a straight arm (or reaching for
		# a floor it cannot touch, the soldier's vest) it has nothing to push with and the plant lasts a few frames
		var lean_ax := up.cross(fwd + out_la * 0.35).normalized()
		for _i in 10:
			var s0 := _bone_w(l_arm_bone)
			var e0 := _bone_w(l_forearm_bone)
			var arm := s0.distance_to(e0) + e0.distance_to(_bone_w(l_hand_bone))
			if s0.distance_to(Vector3(s0.x, floor_y + t * 0.18, s0.z) + out_la * (t * 0.30) - fwd * (t * 0.10)) <= 0.80 * arm:
				break
			# from the small of the back up (a rig whose upper spine bones sit just under the shoulders barely lowers them)
			_twist_bone(spine_bone, lean_ax, 0.04)
			_twist_bone(spine1_bone, lean_ax, 0.04)
			_twist_bone(spine2_bone, lean_ax, 0.04)
		_point_bone(neck_bone, head_bone, up * 0.85 + fwd * 0.45)
		_ik_limb(l_upleg_bone, l_leg_bone, l_foot_bone, foot_l, up + out_ll * 0.35)
		_ik_limb(r_upleg_bone, r_leg_bone, r_foot_bone, foot_r, up + out_rl * 0.35)
		_point_bone(l_foot_bone, _end_child(l_foot_bone, "toe"), fwd - up * 0.22 + out_ll * 0.18)
		_point_bone(r_foot_bone, _end_child(r_foot_bone, "toe"), fwd - up * 0.22 + out_rl * 0.15)
		var sl := _bone_w(l_arm_bone)
		_ik_limb(l_arm_bone, l_forearm_bone, l_hand_bone, Vector3(sl.x, floor_y + t * 0.18, sl.z) + out_la * (t * 0.30) - fwd * (t * 0.10), out_la - fwd * 0.8)
		_flatten_hand(l_hand_bone)
		_ik_limb(r_arm_bone, r_forearm_bone, r_hand_bone, _bone_w(r_leg_bone) + up * (t * 0.12) - fwd * (t * 0.04), out_ra - up * 0.5)
	else:
		rig_root.rotation = Vector3(0.55, 0.0, 0.0)
		var hips_at := Vector3(o.x, floor_y + t * 1.12, o.z) + fwd * (t * 0.50 * reach)
		rig_root.global_position += hips_at - _bone_w(hips_bone)
		_point_bone(spine_bone, spine1_bone, up * 0.74 + fwd * 0.67)
		_point_bone(spine1_bone, spine2_bone, up * 0.58 + fwd * 0.81 - out_la * 0.05)
		_point_bone(spine2_bone, neck_bone, up * 0.48 + fwd * 0.88 - out_la * 0.08)
		_point_bone(neck_bone, head_bone, up * 0.88 + fwd * 0.48)
		_ik_limb(l_upleg_bone, l_leg_bone, l_foot_bone, foot_l, fwd + up * 0.5 + out_ll * 0.45)
		_ik_limb(r_upleg_bone, r_leg_bone, r_foot_bone, foot_r, fwd + up * 0.5 + out_rl * 0.45)
		_point_bone(l_foot_bone, _end_child(l_foot_bone, "toe"), fwd - up * 0.20 + out_ll * 0.20)
		_point_bone(r_foot_bone, _end_child(r_foot_bone, "toe"), fwd - up * 0.20 + out_rl * 0.16)
		# arms off the floor and hanging forward, clawed: the left low (it has only just let go), the right already reaching
		_point_bone(l_arm_bone, l_forearm_bone, -up + fwd * 0.40 + out_la * 0.22)
		_point_bone(l_forearm_bone, l_hand_bone, -up * 0.75 + fwd * 0.66)
		_point_bone(r_arm_bone, r_forearm_bone, -up * 0.70 + fwd * 0.70 + out_ra * 0.20)
		_point_bone(r_forearm_bone, r_hand_bone, fwd + up * 0.12)


## FLOOR get-up. Stage 0: the chest peeled up off the floor on a straightening left arm, the right forearm still down,
## the hips and legs still flat. Stage 1: a sprinter's crouch, the right foot planted under the chest, the left leg
## trailing on its toes, the left hand down beside the foot and the right already off the floor.
func _pose_rise_floor(stage: int) -> void:
	var up := Vector3.UP
	var o := global_position
	var floor_y := o.y
	var t := _thigh_length()
	var fwd := global_transform.basis.z.normalized()
	if stage == 0:
		_pose_floor()
		var out_la := _limb_out(l_arm_bone)
		var out_ra := _limb_out(r_arm_bone)
		_point_bone(spine_bone, spine1_bone, fwd + up * 0.30)
		_point_bone(spine1_bone, spine2_bone, fwd * 0.90 + up * 0.60 + out_ra * 0.06)
		_point_bone(spine2_bone, neck_bone, fwd * 0.76 + up * 0.78 + out_ra * 0.10)
		_point_bone(neck_bone, head_bone, fwd * 0.55 + up * 0.90)
		var sl := _bone_w(l_arm_bone)
		var sr := _bone_w(r_arm_bone)
		var hand_y := floor_y + t * 0.16
		_ik_limb(l_arm_bone, l_forearm_bone, l_hand_bone, Vector3(sl.x, hand_y, sl.z) + out_la * (t * 0.24) + fwd * (t * 0.02), out_la + up * 0.35 - fwd * 0.35)
		_ik_limb(r_arm_bone, r_forearm_bone, r_hand_bone, Vector3(sr.x, hand_y, sr.z) + fwd * (t * 0.62) + out_ra * (t * 0.20), out_ra - up * 0.45 - fwd * 0.2)
		_flatten_hand(l_hand_bone)
		_flatten_hand(r_hand_bone)
		return
	rig_root.rotation = Vector3(0.92, 0.0, 0.0)
	var out_ll := _limb_out(l_upleg_bone)
	var out_rl := _limb_out(r_upleg_bone)
	var out_la2 := _limb_out(l_arm_bone)
	var out_ra2 := _limb_out(r_arm_bone)
	var ankle_y := floor_y + t * 0.19
	# everything is laid out round the spot the body will stand on
	var stand := Vector3(o.x, floor_y, o.z) + fwd * _rise_adv
	var hips_at := stand - fwd * (t * 0.30) + up * (t * 1.12)
	rig_root.global_position += hips_at - _bone_w(hips_bone)
	_point_bone(spine_bone, spine1_bone, fwd * 0.90 + up * 0.40)
	_point_bone(spine1_bone, spine2_bone, fwd * 0.95 + up * 0.28 + out_la2 * 0.05)
	_point_bone(spine2_bone, neck_bone, fwd + up * 0.16 + out_la2 * 0.08)
	_point_bone(neck_bone, head_bone, fwd * 0.62 + up * 0.80)
	var foot_r := stand + fwd * (t * 0.28) + out_rl * (t * 0.36) + up * (t * 0.19)
	var foot_l := stand - fwd * (t * 1.22) + out_ll * (t * 0.36) + up * (t * 0.36)
	_ik_limb(r_upleg_bone, r_leg_bone, r_foot_bone, foot_r, fwd + up * 0.8 + out_rl * 0.35)
	_ik_limb(l_upleg_bone, l_leg_bone, l_foot_bone, foot_l, fwd * 0.7 - up * 0.6 + out_ll * 0.2)
	_point_bone(r_foot_bone, _end_child(r_foot_bone, "toe"), fwd - up * 0.20 + out_rl * 0.16)
	_point_bone(l_foot_bone, _end_child(l_foot_bone, "toe"), fwd * 0.45 - up * 0.90) # up on the ball of the foot
	var sl2 := _bone_w(l_arm_bone)
	_ik_limb(l_arm_bone, l_forearm_bone, l_hand_bone, Vector3(sl2.x, floor_y + t * 0.16, sl2.z) + fwd * (t * 0.10) + out_la2 * (t * 0.18), out_la2 - fwd * 0.6 + up * 0.2)
	_flatten_hand(l_hand_bone)
	_point_bone(r_arm_bone, r_forearm_bone, fwd * 0.72 - up * 0.62 + out_ra2 * 0.22)
	_point_bone(r_forearm_bone, r_hand_bone, fwd + up * 0.10)


## STANDING get-up: the slumped figure jolts upright past straight, knees still slack, arms flaring off its sides.
func _pose_rise_standing() -> void:
	var fwd := global_transform.basis.z.normalized()
	var up := Vector3.UP
	var t := _thigh_length()
	var out_la := _limb_out(l_arm_bone)
	var out_ra := _limb_out(r_arm_bone)
	var fl := _bone_w(l_foot_bone)
	var fr := _bone_w(r_foot_bone)
	rig_root.global_position.y -= t * 0.13
	_ik_limb(l_upleg_bone, l_leg_bone, l_foot_bone, fl, fwd)
	_ik_limb(r_upleg_bone, r_leg_bone, r_foot_bone, fr, fwd)
	_point_bone(spine1_bone, spine2_bone, up - fwd * 0.06)
	_point_bone(spine2_bone, neck_bone, up - fwd * 0.14)
	_point_bone(neck_bone, head_bone, up + fwd * 0.10)
	_point_bone(l_arm_bone, l_forearm_bone, -up + out_la * 0.50 + fwd * 0.10)
	_point_bone(l_forearm_bone, l_hand_bone, -up * 0.70 + fwd * 0.62 + out_la * 0.10)
	_point_bone(r_arm_bone, r_forearm_bone, -up + out_ra * 0.42 + fwd * 0.18)
	_point_bone(r_forearm_bone, r_hand_bone, -up * 0.55 + fwd * 0.80)


## Turns the head (and, for a share of it, the neck) so the face points along `dir_w`; never further than `max_ang`.
func _aim_face(dir_w: Vector3, w: float, max_ang: float = 1.0) -> void:
	if head_bone < 0 or w <= 0.001 or _face_local == Vector3.ZERO or dir_w.length_squared() < 1e-8:
		return
	var want := dir_w.normalized()
	for pass_i in 2:
		var b := neck_bone if pass_i == 0 else head_bone
		if b < 0:
			continue
		var face := (skeleton.global_basis.orthonormalized() * skeleton.get_bone_global_pose(head_bone).basis.orthonormalized() * _face_local).normalized()
		var axis := face.cross(want)
		if axis.length_squared() < 1e-8:
			continue
		var ang := minf(face.angle_to(want), max_ang) * w * (0.40 if pass_i == 0 else 1.0)
		_twist_bone(b, axis, ang)


func _tick_dormant_rise(delta: float) -> void:
	_rise_vel = Vector3.ZERO
	if dead or skeleton == null or _rise_from.size() != skeleton.get_bone_count():
		_rise_t = -1.0
		return
	_rise_t += delta
	_rise_clock += delta
	var u := clampf(_rise_t / _rise_dur, 0.0, 1.0)
	if u >= 1.0:
		_finish_dormant_rise(true)
		return
	if _rise_keys.size() < 2:
		var k := smoothstep(0.0, 1.0, u)
		for i in skeleton.get_bone_count():
			skeleton.set_bone_pose_position(i, (_rise_from[i][0] as Vector3).lerp(_rest_pose[i][0], k))
			skeleton.set_bone_pose_rotation(i, (_rise_from[i][1] as Quaternion).slerp(_rest_pose[i][1], k))
		if not dismembered.is_empty():
			_apply_dismembered_local_scales()
		# The same root motion as the knockdown get-up: tilt and lift unwind together
		rig_root.position = _rise_root_pos * (1.0 - k)
		rig_root.rotation = _rise_root_rot * (1.0 - k)
		# Keep the soles on the floor while the legs unfold
		_keep_soles_on_floor()
		return
	# which pair of poses, and how far between them
	var seg := 0
	while seg < _rise_keys.size() - 2 and u >= float(_rise_keys[seg + 1][0]):
		seg += 1
	var u0 := float(_rise_keys[seg][0])
	var u1 := float(_rise_keys[seg + 1][0])
	var x := clampf((u - u0) / maxf(u1 - u0, 0.001), 0.0, 1.0)
	var last := seg == _rise_keys.size() - 2
	var a: Dictionary = _rise_keys[seg][1]
	var b: Dictionary = _rise_keys[seg + 1][1]
	var ab: Array = a["bones"]
	var bb: Array = b["bones"]
	for i in ab.size():
		# the limbs run ahead of or behind the trunk; the commit (last pair) goes off like a spring, everything at once
		var lag := 0.0 if last else RISE_GROUP_LAG[_rise_groups[i]]
		var xi := x
		if lag > 0.0:
			xi = clampf((x - lag) / (1.0 - lag), 0.0, 1.0)
		elif lag < 0.0:
			xi = clampf(x / (1.0 + lag), 0.0, 1.0)
		var ki := (1.0 - pow(1.0 - xi, 2.4)) if last else smoothstep(0.0, 1.0, xi)
		skeleton.set_bone_pose_position(i, (ab[i][0] as Vector3).lerp(bb[i][0], ki))
		skeleton.set_bone_pose_rotation(i, (ab[i][1] as Quaternion).slerp(bb[i][1], ki))
	if not dismembered.is_empty():
		_apply_dismembered_local_scales()
	var kt := (1.0 - pow(1.0 - x, 2.4)) if last else smoothstep(0.0, 1.0, x)
	# The body travels along its facing as it comes up. The poses are laid out from where it lay, so whatever the
	# node has already covered comes back off the rig.
	var done_l := Vector3(0.0, 0.0, _rise_adv_done)
	rig_root.position = (a["pos"] as Vector3).lerp(b["pos"], kt) - done_l
	rig_root.rotation = (a["rot"] as Vector3).lerp(b["rot"], kt)
	# straining: a tremor through the back and head while the weight is on the arms, gone once it is on its feet
	var strain := sin(clampf(u / maxf(u0 if last else u1, 0.05), 0.0, 1.0) * PI) * (0.0 if last else 1.0)
	if strain > 0.01:
		var across := _bone_w(l_arm_bone) - _bone_w(r_arm_bone)
		if across.length_squared() > 1e-6:
			var q := sin(_rise_clock * 37.0) * 0.016 + sin(_rise_clock * 61.0) * 0.009
			_twist_bone(spine2_bone, across.normalized(), q * strain)
			_twist_bone(head_bone, Vector3.UP, q * 1.6 * strain)
	# the eyes never leave what woke it
	if target != null and is_instance_valid(target):
		var aim_w := smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.86, 1.0, u))
		_aim_face(target.global_position + Vector3(0.0, 1.45, 0.0) - _bone_w(head_bone), aim_w * 0.85, 1.1)
	_fold_legs_onto_floor()
	_keep_soles_on_floor()
	_palm_pin_w = _palm_pin_weight(u, last)
	if last and target != null and is_instance_valid(target):
		# the commit: the whole body comes round onto the prey as it leaves the floor
		var to_t := target.global_position - global_position
		if to_t.x * to_t.x + to_t.z * to_t.z > 0.04:
			rotation.y = lerp_angle(rotation.y, atan2(to_t.x, to_t.z), minf(1.0, delta * 7.0) * kt)
	if _rise_adv > 0.001 and delta > 0.0:
		var want := _rise_adv * smoothstep(0.22, 0.96, u)
		var fwd := global_transform.basis.z.normalized()
		_rise_vel = fwd * clampf((want - _rise_adv_done) / delta, 0.0, 5.0)


## How hard the left palm is held on its spot this tick of a staged get-up (1 = planted). It comes down onto the spot the
## first composed pose put it on and stays there while the body comes up over it. Once the arm runs out of length, or
## the body commits to standing, it peels off over PALM_LIFT_S (the arm, still aimed at the spot, lifts it straight off
## the floor while the hold blends out) and lets go for good. (Blending the composed poses bone by bone would skate it
## across the floor between them.)
func _palm_pin_weight(u: float, last: bool) -> float:
	if not _palm_anchor_ok or _palm_released or dismembered.has("ARM_L") or not RISE_KEY_U.has(dormant_pose):
		return 0.0
	var u_plant := float((RISE_KEY_U[dormant_pose] as Array)[0])
	var down := smoothstep(u_plant * 0.55, u_plant, u)
	if down <= 0.0:
		return 0.0
	if _palm_fade_u < 0.0:
		var sh := _bone_w(l_arm_bone)
		var el := _bone_w(l_forearm_bone)
		var reach := sh.distance_to(el) + el.distance_to(_bone_w(l_hand_bone))
		var d := sh.distance_to(_palm_anchor)
		if last or (u > u_plant and d > 0.99 * reach):
			_palm_fade_u = u
		else:
			# still reaching down for the spot: never yank a straight arm at a spot it cannot touch yet
			return down * (1.0 - smoothstep(0.99 * reach, 1.08 * reach, d))
	var f := 1.0 - smoothstep(0.0, PALM_LIFT_S / maxf(_rise_dur, 0.05), u - _palm_fade_u)
	if f <= 0.0:
		_palm_released = true
		return 0.0
	return down * f


## True while a staged get-up has its left palm planted on the floor.
func rise_palm_planted() -> bool:
	return _rise_t >= 0.0 and _palm_pin_w > 0.95 and _palm_fade_u < 0.0


## `completed` is true only when the staged get-up ran to its end: then it comes off the floor straight into a burst.
func _finish_dormant_rise(completed: bool = false) -> void:
	var staged := not _rise_keys.is_empty()
	_rise_t = -1.0
	_wake_t = -1.0
	_low_mode = 0
	_rise_vel = Vector3.ZERO
	_rise_keys = []
	_dormant_posed = false
	dormant_pose = ""
	if skeleton and _rest_pose.size() == skeleton.get_bone_count():
		for i in skeleton.get_bone_count():
			skeleton.set_bone_pose_position(i, _rest_pose[i][0])
			skeleton.set_bone_pose_rotation(i, _rest_pose[i][1])
			skeleton.set_bone_pose_scale(i, _rest_pose[i][2])
		if not dismembered.is_empty():
			_apply_dismembered_local_scales()
	if rig_root:
		# whatever of the forward travel the node could not make (something in the way) is left on the rig for a
		# moment: the chase eases it back over the capsule instead of snapping
		var left_over := clampf(_rise_adv - _rise_adv_done, 0.0, 0.45) if (staged and completed) else 0.0
		rig_root.position = Vector3(0.0, 0.0, left_over)
		rig_root.rotation = Vector3.ZERO
	_rise_adv = 0.0
	_rise_adv_done = 0.0
	_palm_pin_w = 0.0
	_palm_fade_u = -1.0
	_palm_anchor_ok = false
	_restore_dormant_aabbs()
	_rest_pose = []
	_rise_from = []
	if sk_mod and is_instance_valid(sk_mod):
		sk_mod.active = true
	if anim_player and is_instance_valid(anim_player):
		anim_player.active = true
		anim_player.speed_scale = 1.0
		_play_horror_anim("walk", _dormant_anim_time)
	if completed and not dead and not is_crawler:
		# Stage 3, the commit: off the floor and straight at the prey
		_lunge_t = LUNGE_BURST
		if sk_mod and sk_mod is ZombieSkeletonModifier:
			var sm := sk_mod as ZombieSkeletonModifier
			sm.add_pelvis_drop(-1.6)
			sm.add_spring_impulse(spine2_bone, Vector3(5.0, 0.0, 0.0))
			sm.add_spring_impulse(head_bone, Vector3(-5.5, 0.0, 0.0))
			sm.add_spring_impulse(l_arm_bone, Vector3(-7.0, 2.0, -3.0))
			sm.add_spring_impulse(r_arm_bone, Vector3(-7.0, -2.0, 3.0))


func _restore_dormant_aabbs() -> void:
	for pair in _dormant_aabbs:
		if is_instance_valid(pair[0]):
			(pair[0] as MeshInstance3D).custom_aabb = pair[1]
	_dormant_aabbs = []


## Skinned bounds follow the bind pose, so a body lying 1.7 m from its origin could be culled while still on screen.
func _set_dormant_aabb() -> void:
	_restore_dormant_aabbs()
	var box := AABB()
	var first := true
	for i in skeleton.get_bone_count():
		var p := skeleton.get_bone_global_pose(i).origin
		if first:
			box = AABB(p, Vector3.ZERO)
			first = false
		else:
			box = box.expand(p)
	var sk_scale := maxf(skeleton.global_basis.get_scale().x, 0.0001)
	box = box.grow(0.45 / sk_scale)
	for mi in _body_meshes:
		if is_instance_valid(mi):
			_dormant_aabbs.append([mi, mi.custom_aabb])
			var to_mesh := mi.global_transform.affine_inverse() * skeleton.global_transform
			mi.custom_aabb = to_mesh * box


func _bone_w(b: int) -> Vector3:
	if b < 0 or skeleton == null:
		return global_position
	return skeleton.global_transform * skeleton.get_bone_global_pose(b).origin


func _thigh_length() -> float:
	var l := _bone_w(l_upleg_bone).distance_to(_bone_w(l_leg_bone))
	return l if l > 0.1 else 0.42


## Horizontal "outboard" direction of a left / right limb root, measured from the hips (rig-convention free).
func _limb_out(b: int) -> Vector3:
	var fwd := global_transform.basis.z.normalized()
	var v := _bone_w(b) - _bone_w(hips_bone)
	v.y = 0.0
	v -= fwd * v.dot(fwd)
	return v.normalized() if v.length_squared() > 1e-6 else global_transform.basis.x.normalized()


## Rotates a bone about a world axis, in its parent's space.
func _twist_bone(b: int, axis_w: Vector3, angle: float) -> void:
	if b < 0 or absf(angle) < 0.0005 or axis_w.length_squared() < 1e-8:
		return
	var par := skeleton.get_bone_parent(b)
	var pw := skeleton.global_basis.orthonormalized()
	if par >= 0:
		pw = (pw * skeleton.get_bone_global_pose(par).basis).orthonormalized()
	var ax := (pw.inverse() * axis_w.normalized()).normalized()
	skeleton.set_bone_pose_rotation(b, Quaternion(ax, angle) * skeleton.get_bone_pose_rotation(b))


## Swings `b` (shortest arc) so the segment b -> child points along `dir_w`.
func _point_bone(b: int, child: int, dir_w: Vector3) -> void:
	if b < 0 or child < 0 or b == child or dir_w.length_squared() < 1e-8:
		return
	var seg := _bone_w(child) - _bone_w(b)
	if seg.length_squared() < 1e-8:
		return
	var from_d := seg.normalized()
	var to_d := dir_w.normalized()
	var axis := from_d.cross(to_d)
	if axis.length_squared() < 1e-10:
		return
	_twist_bone(b, axis, from_d.angle_to(to_d))


## Two-bone IK (hip-knee-ankle or shoulder-elbow-wrist): puts `tip` on `target_w` with the middle joint toward `pole_w`.
func _ik_limb(root_b: int, mid: int, tip: int, target_w: Vector3, pole_w: Vector3) -> void:
	if root_b < 0 or mid < 0 or tip < 0:
		return
	var a := _bone_w(root_b)
	var la := a.distance_to(_bone_w(mid))
	var lb := _bone_w(mid).distance_to(_bone_w(tip))
	var to := target_w - a
	if la < 0.01 or lb < 0.01 or to.length_squared() < 1e-6:
		return
	var d := clampf(to.length(), absf(la - lb) + 0.005, (la + lb) * 0.999)
	var dir := to.normalized()
	var cos_a := clampf((la * la + d * d - lb * lb) / (2.0 * la * d), -1.0, 1.0)
	var side := pole_w - dir * pole_w.dot(dir)
	if side.length_squared() < 1e-6:
		side = Vector3.UP - dir * dir.y
	var joint := a + dir * (la * cos_a) + side.normalized() * (la * sqrt(1.0 - cos_a * cos_a))
	_point_bone(root_b, mid, joint - a)
	_point_bone(mid, tip, (a + dir * d) - _bone_w(mid))


## The child that carries a hand or foot onward (middle finger / toe), else the first child.
func _end_child(b: int, hint: String) -> int:
	if b < 0:
		return -1
	var kids := skeleton.get_bone_children(b)
	for c in kids:
		if hint in skeleton.get_bone_name(c).to_lower():
			return c
	return kids[0] if not kids.is_empty() else -1


## Lays palm and fingers along the floor (the walk clip's claw would dig into it).
func _flatten_hand(hand: int) -> void:
	if hand < 0:
		return
	var queue: Array[int] = [hand]
	while not queue.is_empty():
		var b: int = queue.pop_front()
		var kids := skeleton.get_bone_children(b)
		if kids.is_empty():
			continue
		var c := _end_child(b, "middle") if b == hand else kids[0]
		var seg := _bone_w(c) - _bone_w(b)
		var flat := Vector3(seg.x, 0.0, seg.z)
		if flat.length_squared() < 1e-6:
			flat = global_transform.basis.z
		_point_bone(b, c, flat.normalized() + Vector3.UP * 0.07)
		for k in kids:
			queue.append(k)


## Slides a sitting body along its facing until its back meets whatever static geometry is behind it.
func _seat_against_backing(t: float) -> void:
	var space := get_world_3d().direct_space_state
	if space == null:
		return
	var fwd := global_transform.basis.z.normalized()
	var gap := INF
	for probe in [[spine2_bone, t * 0.40], [hips_bone, t * 0.36]]:
		var from := _bone_w(probe[0]) + fwd * 0.25
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from - fwd * 1.15, 1))
		if not hit.is_empty():
			gap = minf(gap, from.distance_to(hit["position"]) - 0.25 - float(probe[1]))
	if gap != INF and absf(gap) < 0.6:
		rig_root.global_position -= fwd * gap


## Sitting on the floor, back toward -Z (a wall or bars), head lolled, one leg out and one knee drawn up.
func _pose_seated() -> void:
	var fwd := global_transform.basis.z.normalized()
	var up := Vector3.UP
	var floor_y := global_position.y
	var t := _thigh_length()
	var out_ll := _limb_out(l_upleg_bone)
	var out_rl := _limb_out(r_upleg_bone)
	var out_la := _limb_out(l_arm_bone)
	var out_ra := _limb_out(r_arm_bone)
	rig_root.global_position.y += (floor_y + t * 0.30) - _bone_w(hips_bone).y
	_point_bone(spine_bone, spine1_bone, up - fwd * 0.34)
	_point_bone(spine1_bone, spine2_bone, up - fwd * 0.20 + out_la * 0.04)
	_point_bone(spine2_bone, neck_bone, up + fwd * 0.18 + out_la * 0.08)
	_point_bone(neck_bone, head_bone, up * 0.40 + fwd * 0.75 + out_la * 0.34)
	_twist_bone(head_bone, up.cross(fwd), 0.55)
	_twist_bone(head_bone, fwd, 0.30)
	var hl := _bone_w(l_upleg_bone)
	var hr := _bone_w(r_upleg_bone)
	var ankle_y := floor_y + t * 0.19
	_ik_limb(l_upleg_bone, l_leg_bone, l_foot_bone, Vector3(hl.x, ankle_y, hl.z) + fwd * (t * 1.82) + out_ll * (t * 0.34), up + out_ll * 0.3)
	_ik_limb(r_upleg_bone, r_leg_bone, r_foot_bone, Vector3(hr.x, ankle_y, hr.z) + fwd * (t * 1.08) + out_rl * (t * 0.42), up + out_rl * 0.45)
	_point_bone(l_foot_bone, _end_child(l_foot_bone, "toe"), up * 0.75 + fwd * 0.55 + out_ll * 0.40) # heel down, toes up and out
	_point_bone(r_foot_bone, _end_child(r_foot_bone, "toe"), fwd - up * 0.22 + out_rl * 0.15) # sole on the floor
	# Left hand slack on the floor beside the hip (or in the lap if this body's arm cannot reach), right hand on the knee
	var sh := _bone_w(l_arm_bone)
	var reach := sh.distance_to(_bone_w(l_forearm_bone)) + _bone_w(l_forearm_bone).distance_to(_bone_w(l_hand_bone))
	var floor_hand := Vector3(sh.x, floor_y + t * 0.18, sh.z) + out_la * (t * 0.20) + fwd * (t * 0.30)
	var on_floor := sh.distance_to(floor_hand) <= reach * 1.03
	if not on_floor:
		floor_hand = _bone_w(l_upleg_bone).lerp(_bone_w(l_leg_bone), 0.45) + up * (t * 0.26) + out_ll * (t * 0.08)
	_ik_limb(l_arm_bone, l_forearm_bone, l_hand_bone, floor_hand, out_la - fwd * 0.7)
	_flatten_hand(l_hand_bone)
	_ik_limb(r_arm_bone, r_forearm_bone, r_hand_bone, _bone_w(r_leg_bone) + up * (t * 0.22) + fwd * (t * 0.18) - out_ra * (t * 0.05), out_ra - up * 0.4 - fwd * 0.3)
	_seat_against_backing(t)


## Standing slumped: knees slack, spine curled, head hung, arms dead at the sides.
func _pose_standing() -> void:
	var fwd := global_transform.basis.z.normalized()
	var up := Vector3.UP
	var floor_y := global_position.y
	var t := _thigh_length()
	var out_ll := _limb_out(l_upleg_bone)
	var out_rl := _limb_out(r_upleg_bone)
	var out_la := _limb_out(l_arm_bone)
	var out_ra := _limb_out(r_arm_bone)
	var ankle_y := floor_y + t * 0.19
	# Square the stance (the walk frame is mid-stride) and let the weight sag into the knees
	var leg_len := _bone_w(l_upleg_bone).distance_to(_bone_w(l_leg_bone)) + _bone_w(l_leg_bone).distance_to(_bone_w(l_foot_bone))
	rig_root.global_position.y += (ankle_y + leg_len * 0.965) - _bone_w(l_upleg_bone).y
	var hl := _bone_w(l_upleg_bone)
	var hr := _bone_w(r_upleg_bone)
	_ik_limb(l_upleg_bone, l_leg_bone, l_foot_bone, Vector3(hl.x, ankle_y, hl.z) + fwd * (t * 0.16) + out_ll * (t * 0.12), fwd)
	_ik_limb(r_upleg_bone, r_leg_bone, r_foot_bone, Vector3(hr.x, ankle_y, hr.z) - fwd * (t * 0.10) + out_rl * (t * 0.10), fwd)
	_point_bone(l_foot_bone, _end_child(l_foot_bone, "toe"), fwd - up * 0.40 + out_ll * 0.22)
	_point_bone(r_foot_bone, _end_child(r_foot_bone, "toe"), fwd - up * 0.40 + out_rl * 0.14)
	_point_bone(spine_bone, spine1_bone, up + fwd * 0.12)
	_point_bone(spine1_bone, spine2_bone, up + fwd * 0.28)
	_point_bone(spine2_bone, neck_bone, up + fwd * 0.48 + out_ra * 0.06)
	_point_bone(neck_bone, head_bone, up * 0.45 + fwd * 0.85 + out_ra * 0.18)
	_twist_bone(head_bone, up.cross(fwd), 0.35)
	_twist_bone(head_bone, fwd, -0.22)
	_point_bone(l_arm_bone, l_forearm_bone, -up + out_la * 0.15 + fwd * 0.12)
	_point_bone(l_forearm_bone, l_hand_bone, -up + out_la * 0.06 + fwd * 0.24)
	_point_bone(r_arm_bone, r_forearm_bone, -up + out_ra * 0.13 + fwd * 0.08)
	_point_bone(r_forearm_bone, r_hand_bone, -up + out_ra * 0.04 + fwd * 0.18)


## Feigning death: frame 0 of the knockdown get-up (face down), then the spine and limbs settled flat onto the floor.
func _pose_floor() -> void:
	var up := Vector3.UP
	var floor_y := global_position.y
	var t := _thigh_length()
	rig_root.rotation = Vector3(1.46, 0.0, 0.0)
	rig_root.position = Vector3(0.0, 0.14, 0.0)
	var fwd := global_transform.basis.z.normalized() # the head lies toward +Z
	var out_ll := _limb_out(l_upleg_bone)
	var out_rl := _limb_out(r_upleg_bone)
	var out_la := _limb_out(l_arm_bone)
	var out_ra := _limb_out(r_arm_bone)
	# The pelvis rests on the floor and the back lies level (the walk frame's hunch would leave a gap under it).
	# Clearance and spine pitch are measured per body: field gear and the bloater's gut ride higher than a bare ribcage.
	var girth := 0.42 # pelvis height in thigh lengths
	var spine_lift := Vector3(-0.08, -0.07, -0.02) # rise of the three spine segments (hips -> neck)
	var l_hand_lift := 0.0
	var r_hand_lift := 0.0
	if variant == Variant.EXPLODER:
		girth = 0.64
		spine_lift = Vector3(0.05, 0.08, 0.04)
	elif _is_tactical:
		girth = 0.55
		spine_lift = Vector3(0.05, 0.20, 0.04)
		r_hand_lift = 0.08
	elif variant == Variant.RUNNER:
		girth = 0.40
		spine_lift = Vector3(0.02, 0.03, 0.02)
		l_hand_lift = 0.10 # the shackle ring around that forearm
	rig_root.global_position.y += (floor_y + t * girth) - _bone_w(hips_bone).y
	_point_bone(spine_bone, spine1_bone, fwd + up * spine_lift.x)
	_point_bone(spine1_bone, spine2_bone, fwd + up * spine_lift.y)
	_point_bone(spine2_bone, neck_bone, fwd + up * spine_lift.z)
	_point_bone(neck_bone, head_bone, fwd + out_ra * 0.22)
	_twist_bone(head_bone, fwd, 0.95) # cheek to the floor
	var hl := _bone_w(l_upleg_bone)
	var hr := _bone_w(r_upleg_bone)
	var ankle_y := floor_y + t * 0.19
	_ik_limb(l_upleg_bone, l_leg_bone, l_foot_bone, Vector3(hl.x, ankle_y, hl.z) - fwd * (t * 1.88) + out_ll * (t * 0.35), out_ll - up * 0.2)
	_ik_limb(r_upleg_bone, r_leg_bone, r_foot_bone, Vector3(hr.x, ankle_y, hr.z) - fwd * (t * 1.80) + out_rl * (t * 0.55), out_rl - up * 0.2)
	_point_bone(l_foot_bone, _end_child(l_foot_bone, "toe"), -fwd + out_ll * 0.55)
	_point_bone(r_foot_bone, _end_child(r_foot_bone, "toe"), -fwd + out_rl * 0.35)
	# One arm bent up beside the head, the other trailing along the body
	var sl := _bone_w(l_arm_bone)
	var sr := _bone_w(r_arm_bone)
	var hand_y := floor_y + t * 0.16
	_ik_limb(l_arm_bone, l_forearm_bone, l_hand_bone, Vector3(sl.x, hand_y + l_hand_lift, sl.z) + fwd * (t * 0.50) + out_la * (t * 0.62), out_la - fwd * 0.4 + up * 0.15)
	_ik_limb(r_arm_bone, r_forearm_bone, r_hand_bone, Vector3(sr.x, hand_y + r_hand_lift, sr.z) - fwd * (t * 1.02) + out_ra * (t * 0.46), out_ra + up * 0.25)
	_flatten_hand(l_hand_bone)
	_flatten_hand(r_hand_bone)


static var _sfx_dormant_scrape: AudioStream = null
