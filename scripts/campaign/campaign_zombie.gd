extends ZombieAI
class_name CampaignZombie
## A chapter body. Adds three campaign rules on top of ZombieAI:
##  * a knife SWING into a DORMANT sleeper is a silent takedown: it dies where it sleeps, with no wake report, no death
##    cry and only a 2.5 m noise;
##  * make_corpse() turns a posed sleeper into a body that is dead for good but looks exactly like the sleepers;
##  * a Screamer's scream is reported (`screamed`) and the director decides who it carries to: there is no Horde
##    reinforcement call down here.

signal silent_takedown(zombie: CampaignZombie)
signal screamed(zombie: CampaignZombie)

const TAKEDOWN_NOISE := 2.5

var sleeper_id: String = ""
var is_corpse: bool = false
var taken_down: bool = false


## A corpse offers no stomp: the prompt would give away which of the covered figures is only a body.
func can_receive_stomp() -> bool:
	return false if is_corpse else super.can_receive_stomp()


func _start_special(kind: String, dur: float) -> void:
	super._start_special(kind, dur)
	if kind == "scream":
		screamed.emit(self)


## The wind-up of a scream ends in the scream itself; the director answers `screamed` instead of the Horde's
## scream wave and reinforcements.
func _finish_special(dir_to_player: Vector3, dist: float) -> void:
	if _special == "scream_wind":
		_special = ""
		_start_special("scream", 1.25)
		return
	super._finish_special(dir_to_player, dist)


func apply_melee(hit: Dictionary, opts: Dictionary) -> Dictionary:
	if not dead and is_dormant() and _is_knife_swing(opts):
		return _take_down(hit)
	return super.apply_melee(hit, opts)


## A swing of the equipped combat knife (not a shove, pistol whip, boot or thrown blade).
func _is_knife_swing(opts: Dictionary) -> bool:
	var p := target as PlayerBodycam
	if p == null or p.equipped_melee_id != "knife":
		return false
	return opts.has("gun_bash") and not bool(opts.get("gun_bash", false)) and not bool(opts.get("shove", false))


func _take_down(hit: Dictionary) -> Dictionary:
	taken_down = true
	_woke_emitted = true # it never wakes: no dormant_woke report
	var at: Vector3 = hit.get("pos", global_position + Vector3(0.0, 0.8, 0.0))
	var stab := {"zone": "CHEST", "pos": at, "dir": hit.get("dir", Vector3.FORWARD), "dmg": maxf(max_health, health) * 4.0,
			"dist": float(hit.get("dist", 1.0))}
	var res := apply_shot([stab], 3)
	_quiet()
	_play_wet_thud(at)
	var p := target as PlayerBodycam
	if p:
		p.emit_player_noise(at, TAKEDOWN_NOISE, "takedown")
	silent_takedown.emit(self)
	res["killed"] = true
	res["headshot"] = false
	res["reaction"] = ""
	res["events"] = []
	return res


## Cuts the death cry (and any growl) a normal kill starts.
func _quiet() -> void:
	if growl_player and is_instance_valid(growl_player):
		growl_player.stop()


func _play_wet_thud(at: Vector3) -> void:
	var parent := get_parent()
	if parent == null:
		return
	for spec: Array in [[CampaignAudio.get_stream("thud"), -4.0, 1.0], [load("res://assets/audio/melee_flesh_tear.wav"), -11.0, 0.72]]:
		var a := AudioStreamPlayer3D.new()
		a.name = "TakedownThud"
		a.stream = spec[0]
		a.volume_db = float(spec[1])
		a.pitch_scale = float(spec[2])
		a.unit_size = 2.0
		a.max_distance = 14.0
		parent.add_child(a)
		a.global_position = at
		a.finished.connect(a.queue_free)
		a.play()


## Kills the posed body without any death event, pay-out or fall: it keeps the sleepers' exact pose. Call right after
## enter_dormant().
func make_corpse() -> void:
	is_corpse = true
	_woke_emitted = true
	health = 0.0
	dead = true
	death_settled = true
	state = State.DEAD
	death_cause = "damage"
	_frozen_rest_rot.clear()
	if skeleton:
		for b in skeleton.get_bone_count():
			_frozen_rest_rot[b] = skeleton.get_bone_pose_rotation(b)
	collision_layer = 0
	if _body_col:
		_body_col.disabled = true
	if growl_player:
		growl_player.stop()
	_dim_eyes()
	set_physics_process(false)
	set_process(false)
