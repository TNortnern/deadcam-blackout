extends DestructibleProp
class_name CampaignFixture
## A powered fixture of a campaign light group: a shootable lamp that stays dark until its circuit is live. Breaking
## (glass, sparks, shards, the 14 m noise through GameManager.on_prop_broken) is DestructibleProp's; this adds power.
## Its collider never blocks sight or navigation. Reset returns it to unbroken and unpowered.

var fixture_id := ""
var group_id := ""
var zone_id := ""
var room_id := ""
var powered := false
var _tween: Tween = null


func _init() -> void:
	prop_type = "lamp"
	set_meta(&"see_through", true)
	set_meta(&"nav_skip", true)


## Records the lamps and glow at their full (powered) values and switches them off. Call once, after the builder linked
## the lights and materials.
func seal() -> void:
	_capture_base()
	_apply(0.0)


func power_on(instant := false) -> void:
	if is_broken:
		return
	powered = true
	_kill_tween()
	if instant:
		_apply(1.0)
		return
	# A tired ballast: two false starts before the tube holds
	_apply(0.0)
	_tween = create_tween()
	for step: Array in [[0.04, 1.0], [0.07, 0.05], [0.06, 0.7], [0.05, 0.12], [0.07, 1.0]]:
		_tween.tween_interval(float(step[0]))
		_tween.tween_callback(_apply.bind(float(step[1])))


func power_off() -> void:
	powered = false
	_kill_tween()
	_apply(0.0)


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
	for i in linked_lights.size():
		var l := linked_lights[i]
		if is_instance_valid(l) and i < _light_base.size():
			l.light_energy = _light_base[i] * k
			l.visible = k > 0.0 or compat
	for i in glow_mats.size():
		if glow_mats[i] != null and i < _glow_base.size():
			glow_mats[i].emission_energy_multiplier = _glow_base[i] * k


func _on_partial_hit(hit_pos: Vector3, hit_dir: Vector3) -> void:
	if powered:
		super._on_partial_hit(hit_pos, hit_dir)


func _process(delta: float) -> void:
	if not powered:
		set_process(false)
		return
	super._process(delta)


func _break_lamp(dir: Vector3) -> void:
	_kill_tween()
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


## Restores a broken fixture without sound or debris (checkpoint restore).
func set_broken_quietly() -> void:
	if is_broken:
		return
	_kill_tween()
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


func reset_prop() -> void:
	_kill_tween()
	super.reset_prop()
	powered = false
	_apply(0.0)
