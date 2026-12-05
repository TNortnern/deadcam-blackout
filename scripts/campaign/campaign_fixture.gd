extends DestructibleProp
class_name CampaignFixture
## A powered fixture of a campaign light group: a shootable lamp that stays dark until its circuit is live. Breaking
## (glass, sparks, shards, the 14 m noise through GameManager.on_prop_broken) is DestructibleProp's; this adds power,
## an authored ballast and a hanging that moves.
##   Hanging: seal() hangs the fixture's meshes (and, off the web build, its lights) from a pivot at the top of the
##   fixture. Drop-rod pendants are pendulums that breathe in the draft while the player is near; battens screwed up
##   under the slab only shudder. Blasts, rounds, slams, shocks and gunfire close by kick them (the player's
##   noise_emitted signal and apply_blast). The collider never moves, so sight, navigation and the nav fingerprint are
##   untouched.
##   Ballast: tubes strike on a rapid-start preheat, sodium arcs climb slowly from a pink strike; a share of fixtures
##   have tired ballasts that double-blink, stutter, brown out or drop out and restrike while the player is near.
## Its collider never blocks sight or navigation. Reset returns it to unbroken and unpowered.

const DRAFT_RANGE := 13.0 # pendants breathe in the draft only this close to the player
const FAIL_RANGE := 18.0 # tired ballasts act up only this close to the player
const TIRED_SHARE := 28 # percent of fixtures whose ballast is failing
const PENDANT_MIN := 0.45 # a mount this deep (m) hangs as a pendulum; shallower ones are rigid battens
const SODIUM_STRIKE := Color(1.0, 0.34, 0.24) # a cold sodium arc strikes pink-red before it warms to orange

var fixture_id := ""
var group_id := ""
var zone_id := ""
var room_id := ""
var powered := false
var _tween: Tween = null

var _swing: Node3D = null
var _mount := 0.2
var _pendant := false
var _ang := Vector2.ZERO # x: tilt about local X (fixture toward -Z), y: tilt about local Z (fixture toward +X)
var _vel := Vector2.ZERO
var _w2 := 420.0
var _damp := 7.5
var _limit := 0.06
var _draft_t := 0.0
var _draft_phase := 0.0
var _near := false
var _near_check := 0.0
var _tired := false
var _fail_timer := 0.0
var _color_base: Array[Color] = []
var _hooked := false
var _creak_cd := 0.0
static var _sfx_creak: AudioStream = null


func _init() -> void:
	prop_type = "lamp"
	set_meta(&"see_through", true)
	set_meta(&"nav_skip", true)


## Records the lamps and glow at their full (powered) values and switches them off. Call once, after the builder linked
## the lights and materials.
func seal() -> void:
	_capture_base()
	_build_swing()
	_tired = absi(hash(fixture_id)) % 100 < TIRED_SHARE
	_fail_timer = randf_range(5.0, 14.0)
	_draft_phase = randf() * TAU
	_color_base.clear()
	for l in linked_lights:
		_color_base.append(l.light_color if is_instance_valid(l) else Color.WHITE)
	_get_ballast().cancel(0.0)
	_apply(0.0)
	call_deferred("_ensure_noise_hook")
	if _pendant:
		set_process(true) # lit or dark, a pendant drifts in the draft once the player is near


func power_on(instant := false) -> void:
	if is_broken:
		return
	powered = true
	_kill_tween()
	_ensure_noise_hook()
	var b := _get_ballast()
	if instant:
		b.cancel(1.0)
		_apply(1.0)
		set_process(true)
		return
	# A tired ballast warms up: tubes preheat and false-start, sodium strikes pink and climbs (Ballast "power_on")
	b.cancel(0.0)
	b.rest = 1.0
	b.play("power_on")
	_apply(0.0)
	set_process(true)


func power_off() -> void:
	powered = false
	_kill_tween()
	var b := _get_ballast()
	if is_broken or b.kind == DestructibleProp.Ballast.FLUORESCENT:
		b.cancel(0.0)
		_apply(0.0)
		return
	# a sodium arc fades out over a second, a filament glows down
	b.begin()
	b.rest = 0.0
	b.ramp(0.0, 0.9 if b.kind == DestructibleProp.Ballast.SODIUM else 0.16, 6)
	set_process(true)


## Lit and whole: it shows what is under it.
func is_lit() -> bool:
	return powered and not is_broken


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


func _apply(k: float) -> void:
	if is_broken:
		return
	# Compatibility keeps a dark lamp visible at zero energy: toggling it would change the light set and link new
	# shader variants in the middle of play
	var compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var warm := _sodium_tint(k)
	for i in linked_lights.size():
		var l := linked_lights[i]
		if is_instance_valid(l) and i < _light_base.size():
			l.light_energy = _light_base[i] * k
			l.visible = k > 0.0 or compat
			if warm >= 0.0 and i < _color_base.size():
				l.light_color = _color_base[i].lerp(SODIUM_STRIKE, warm)
	for i in glow_mats.size():
		if glow_mats[i] != null and i < _glow_base.size():
			glow_mats[i].emission_energy_multiplier = _glow_base[i] * k


## Sodium: 1 at the cold pink strike, 0 once the arc is warm (>= 60 %). -1 for every other lamp (colour untouched).
func _sodium_tint(k: float) -> float:
	if _ballast == null or _ballast.kind != DestructibleProp.Ballast.SODIUM:
		return -1.0
	return clampf(1.0 - k / 0.6, 0.0, 1.0)


func _apply_flicker(k: float) -> void:
	_apply(k)


func _on_partial_hit(hit_pos: Vector3, hit_dir: Vector3) -> void:
	_kick(hit_dir * 0.6)
	if powered:
		super._on_partial_hit(hit_pos, hit_dir)


func apply_blast(blast_pos: Vector3, radius: float, dmg: float) -> void:
	if _swing != null and radius > 0.0:
		var c := _swing.global_position
		var reach := maxf(radius, 0.5) * 2.4
		var d := c.distance_to(blast_pos)
		if d < reach:
			var f := clampf(1.0 - d / reach, 0.0, 1.0)
			var push := c - blast_pos
			push.y = 0.0
			if push.length_squared() < 0.0001:
				push = Vector3(randf() - 0.5, 0.0, randf() - 0.5)
			_kick(push.normalized() * (0.5 + 2.4 * f))
			if powered and not is_broken and f > 0.25:
				# the shock rattles the tube in its holders
				_get_ballast().play("stutter")
				set_process(true)
	super.apply_blast(blast_pos, radius, dmg)


## Power surge stutter: only a live circuit crackles.
func surge_flicker(dur: float) -> void:
	if powered:
		super.surge_flicker(dur)


func _break_lamp(dir: Vector3) -> void:
	_kill_tween()
	if _ballast != null:
		_ballast.cancel(1.0 if powered else 0.0)
	super._break_lamp(dir)
	if not powered:
		# a dead tube bursts without the last bright pop
		for l in linked_lights:
			if is_instance_valid(l):
				l.light_energy = 0.0
		for m in glow_mats:
			if m != null:
				m.emission_energy_multiplier = 0.0
	powered = false
	_kick(dir * 0.9)


## Restores a broken fixture without sound or debris (checkpoint restore).
func set_broken_quietly() -> void:
	if is_broken:
		return
	_kill_tween()
	if _ballast != null:
		_ballast.cancel(0.0)
	_apply(0.0)
	is_broken = true
	powered = false
	hp = 0.0
	collision_layer = 0
	for n in hide_on_break:
		n.visible = false
	for n2 in reveal_on_break:
		n2.visible = true


## A dead lamp stays in the light set on Compatibility (see _apply), also after the break's last flash.
func _kill_lights() -> void:
	super._kill_lights()
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		for l in linked_lights:
			if is_instance_valid(l):
				l.visible = true
	if _swing != null and (_pendant or _vel.length_squared() > 1e-6 or _near):
		set_process(true) # the base stops processing; a hanging or swinging housing keeps going


func reset_prop() -> void:
	_kill_tween()
	super.reset_prop()
	powered = false
	if _ballast != null:
		_ballast.cancel(0.0)
	_ang = Vector2.ZERO
	_vel = Vector2.ZERO
	if _swing != null:
		_swing.rotation = Vector3.ZERO
	_apply(0.0)
	if _pendant:
		set_process(true)


# ---- ballast ---------------------------------------------------------------------------------------------------------

## A batten's tubes strike and fail like fluorescents whatever sleeve tints them (by colour alone the Plant's amber
## tubes would warm up like sodium arcs); only a compact lamp answers by its colour.
func _lamp_kind() -> int:
	for n in hide_on_break:
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var sz := mi.get_aabb().size
		var dims: Array[float] = [sz.x, sz.y, sz.z]
		dims.sort()
		if dims[2] > 0.5 and dims[2] > 4.0 * dims[1]:
			return DestructibleProp.Ballast.FLUORESCENT
	return super._lamp_kind()


func _tick_flicker(delta: float) -> bool:
	if not _captured:
		return false
	var b := _get_ballast()
	if not powered:
		# a sodium / filament glow-out runs to its end; a dead tube does nothing
		if b.busy() and not is_broken:
			_apply(b.tick(delta))
			return true
		return false
	if is_broken:
		return false
	if not b.busy():
		if not _tired or is_capture_frozen():
			return false
		_fail_timer -= delta
		if _fail_timer > 0.0:
			return true
		_fail_timer = randf_range(6.0, 16.0)
		if not is_visible_in_tree() or not _player_within(FAIL_RANGE):
			return true
		b.play(b.random_failure())
	_apply(b.tick(delta))
	return true


# ---- hanging ---------------------------------------------------------------------------------------------------------

## Hangs every mesh of the fixture (and its lights, except on the web build: a moving light changes Compatibility's
## per-object light sets) from a pivot at the top of the mount. The collider stays where it is.
func _build_swing() -> void:
	if _swing != null:
		return
	var meshes: Array[MeshInstance3D] = []
	var top := -INF
	for ch in get_children():
		var mi := ch as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		meshes.append(mi)
		var bb: AABB = mi.transform * mi.get_aabb()
		top = maxf(top, bb.end.y)
	if meshes.is_empty() or top <= 0.0:
		return
	_mount = top
	_pendant = top >= PENDANT_MIN
	_swing = Node3D.new()
	_swing.name = "Swing"
	_swing.position = Vector3(0.0, top, 0.0)
	_swing.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_swing)
	var shift := Transform3D(Basis.IDENTITY, Vector3(0.0, -top, 0.0))
	for mi in meshes:
		var xf := mi.transform
		remove_child(mi)
		_swing.add_child(mi)
		mi.transform = shift * xf
	if not OS.has_feature("web"):
		for l in linked_lights:
			if is_instance_valid(l) and l.get_parent() == self:
				var lx := l.transform
				remove_child(l)
				_swing.add_child(l)
				l.transform = shift * lx
	if _pendant:
		_w2 = 9.8 / top # a pendulum on its drop rods
		_damp = 0.5
		_limit = 0.5
	else:
		_w2 = 420.0 # a batten screwed up under the slab: a stiff ~3.3 Hz shudder
		_damp = 7.5
		_limit = 0.06


func _kick(world_push: Vector3) -> void:
	if _swing == null or is_capture_frozen():
		return
	var lp := global_basis.inverse() * world_push
	var k := 0.55 / maxf(_mount, 0.3) if _pendant else 0.4
	_vel.x += -lp.z * k
	_vel.y += lp.x * k
	set_process(true)


func _ensure_noise_hook() -> void:
	if _hooked:
		return
	var p := DestructibleProp._player_node()
	if p == null or not p.has_signal("noise_emitted"):
		return
	if not p.is_connected("noise_emitted", _on_noise):
		p.connect("noise_emitted", _on_noise)
	_hooked = true


## The player's noises reach the hanging: a slammed door or a pried hatch rattles it, a shock canister jolts it, a
## gunshot under it makes it tremble. (Explosions arrive through apply_blast.)
func _on_noise(pos: Vector3, _radius: float, kind: String) -> void:
	if _swing == null or not is_inside_tree() or not is_visible_in_tree():
		return
	var reach := 0.0
	var k := 0.0
	match kind:
		"gunshot":
			reach = 4.5
			k = 0.35
		"shock":
			reach = 6.0
			k = 0.8
		"door", "pry", "crank", "breaker":
			reach = 5.0
			k = 0.5
		"fire", "flamethrower":
			reach = 4.0
			k = 0.3
		"melee_metal", "melee_wall":
			reach = 3.0
			k = 0.3
		"glass", "prop_break":
			reach = 3.5
			k = 0.25
		"takedown":
			reach = 2.5
			k = 0.15
	if reach <= 0.0:
		return
	var c := _swing.global_position
	var d := c.distance_to(pos)
	if d > reach:
		return
	var f := 1.0 - d / reach
	var push := c - pos
	push.y = 0.0
	if push.length_squared() < 0.0001:
		push = Vector3(randf() - 0.5, 0.0, randf() - 0.5)
	_kick(push.normalized() * k * f)
	if powered and not is_broken and kind == "shock" and f > 0.3:
		_get_ballast().play("stutter")
		set_process(true)


func _player_within(r: float) -> bool:
	var p := DestructibleProp._player_node()
	return p != null and p.global_position.distance_squared_to(global_position) < r * r


func _tick_extra(delta: float) -> bool:
	return _tick_swing(delta)


func _tick_swing(delta: float) -> bool:
	if _swing == null:
		return false
	if not _hooked:
		_ensure_noise_hook()
	_near_check -= delta
	if _near_check <= 0.0:
		_near_check = 0.5 + randf() * 0.2
		_near = _pendant and not is_capture_frozen() and is_visible_in_tree() and _player_within(DRAFT_RANGE)
	if not _near and _vel.length_squared() < 1e-6 and _ang.length_squared() < 1e-7:
		if _ang != Vector2.ZERO or _vel != Vector2.ZERO:
			_ang = Vector2.ZERO
			_vel = Vector2.ZERO
			_swing.rotation = Vector3.ZERO
		# a pendant at rest keeps its cheap proximity check ticking, so the draft finds it when the player walks up
		return _pendant
	var dt := minf(delta, 0.05)
	var acc := -_ang * _w2 - _vel * _damp
	if _near:
		# a slow, uneven draft: the pendant breathes about a degree, never in step with its neighbours
		_draft_t += dt
		var gust := Vector2(sin(_draft_t * 0.43 + _draft_phase) + 0.5 * sin(_draft_t * 1.07 + _draft_phase * 2.1),
				0.7 * cos(_draft_t * 0.31 + _draft_phase))
		acc += gust * 0.012 * _w2
	_vel += acc * dt
	_ang += _vel * dt
	if absf(_ang.x) > _limit:
		_ang.x = signf(_ang.x) * _limit
		_vel.x *= -0.3
	if absf(_ang.y) > _limit:
		_ang.y = signf(_ang.y) * _limit
		_vel.y *= -0.3
	_swing.rotation = Vector3(_ang.x, 0.0, _ang.y)
	_creak(dt)
	return true


## A pendant swung hard groans on its hooks at the end of each swing.
func _creak(dt: float) -> void:
	_creak_cd -= dt
	if not _pendant or _creak_cd > 0.0 or _ang.length() < 0.14 or _vel.length() > 0.25:
		return
	_creak_cd = 1.4
	if _sfx_creak == null:
		_sfx_creak = DestructibleProp._load_sfx("res://assets/audio/campaign/sfx/creak.wav")
	_play_at(_sfx_creak, _swing.global_position, randf_range(1.25, 1.45), -16.0)
