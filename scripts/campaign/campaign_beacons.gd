extends Node
class_name CampaignBeacons
## Drives a chapter's emergency beacons (slow pulse or turning reflector) on unshadowed lamps. Light energies change,
## the lamps themselves are never shown or hidden.
##
## A pulse lamp breathes like a battery beacon with a filament behind its dome: a swell and a longer fall, warming up
## faster than it cools (FILAMENT_RISE / FILAMENT_FALL), never below FLOOR, drifting a few percent with its battery,
## a touch of amber at the top of each breath and a deeper ember red at the bottom. A turning reflector sweeps with a
## soft edge. Once the player has stood near a lamp, finishing the objective it led them to (objective_advanced) eases
## it down to standby over STANDBY_EASE seconds: still glowing, breathing slower, no longer calling. Under a frozen
## capture every lamp holds its authored colour at full brightness.

## {light, mat, rotor, mode, period, energy, glow, phase}; the lamp's running state is kept beside it under "_" keys
var lamps: Array[Dictionary] = []
var _t := 0.0
var _advances := 0

## Share of full brightness a pulse never drops below
const FLOOR := 0.16
## Share of each breath spent swelling (the rest is the fall)
const SWELL := 0.42
## Filament lag (seconds): it brightens faster than it fades
const FILAMENT_RISE := 0.14
const FILAMENT_FALL := 0.32
## Battery drift: depth and the period range it wanders over
const DRIFT := 0.06
const DRIFT_PERIOD := Vector2(11.0, 17.0)
## How near (across the floor) the player has to come for a lamp to count as reached
const REACH := 4.5
## Standby: share of brightness, how much slower it breathes, and how long the ease takes
const STANDBY := 0.5
const STANDBY_SLOW := 1.35
const STANDBY_EASE := 4.0
## Warm leak at the top of a breath (blended in by brightness squared)
const AMBER := Color(1.0, 0.42, 0.08)
const AMBER_MIX := 0.16


func _init() -> void:
	name = "Beacons"
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _process(delta: float) -> void:
	if lamps.is_empty():
		set_process(false)
		return
	_t += delta
	var frozen := DestructibleProp.is_capture_frozen()
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	var eye := cam.global_position if cam != null and cam.is_inside_tree() else Vector3.INF
	for e: Dictionary in lamps:
		var light := e["light"] as Light3D
		if light == null or not is_instance_valid(light):
			continue
		var mat := e["mat"] as StandardMaterial3D
		if not e.has("_c0"):
			_adopt(e, light)
		var period := float(e["period"])
		var phase := float(e["phase"])
		if not bool(e["_reached"]) and eye != Vector3.INF and light.is_inside_tree():
			var p := light.global_position
			if Vector2(p.x - eye.x, p.z - eye.z).length() < REACH and absf(p.y - eye.y) < 4.0:
				e["_reached"] = true
		# standby eases in (or back out) at a steady rate
		var duty := float(e["_duty"])
		var want := float(e["_duty_to"])
		if duty != want:
			var step := delta * (1.0 - STANDBY) / STANDBY_EASE
			duty = minf(want, duty + step) if want > duty else maxf(want, duty - step)
			e["_duty"] = duty
		var standby := clampf((1.0 - duty) / (1.0 - STANDBY), 0.0, 1.0)
		var k := 1.0
		var tint := 0.0
		if not frozen:
			if str(e["mode"]) == "rotate":
				var turn := TAU * (_t / period) + phase
				(e["rotor"] as Node3D).rotation.y = turn
				k = 0.2 + 0.8 * pow(maxf(0.0, cos(turn)), 2.4)
			else:
				var u := fposmod(float(e["_u"]) + delta / (period * lerpf(1.0, STANDBY_SLOW, standby)), 1.0)
				e["_u"] = u
				var s := 0.5 - 0.5 * cos(PI * u / SWELL) if u < SWELL else 0.5 + 0.5 * cos(PI * (u - SWELL) / (1.0 - SWELL))
				var target := FLOOR + (1.0 - FLOOR) * pow(s, 1.6)
				var lvl := float(e["_lvl"])
				var tau := FILAMENT_RISE if target > lvl else FILAMENT_FALL
				lvl += (target - lvl) * (1.0 - exp(-delta / tau))
				e["_lvl"] = lvl
				k = lvl
			var drift := 1.0 + DRIFT * sin(TAU * _t / float(e["_drift_p"]) + phase * 1.7)
			tint = k
			k = maxf(0.05, k * drift * duty)
		e["_k"] = k
		light.light_energy = float(e["energy"]) * k
		var c0: Color = e["_c0"]
		var c := c0
		if not frozen:
			# the filament: deeper ember red low in the breath, a little amber leaking through at the top
			c = Color(c0.r, c0.g * (0.6 + 0.4 * tint), c0.b * (0.6 + 0.4 * tint)).lerp(AMBER, AMBER_MIX * tint * tint * duty)
		light.light_color = c
		if mat != null:
			mat.emission = c
			mat.emission_energy_multiplier = float(e["glow"]) * (0.25 + 0.75 * k)


## The objective changed: every lamp the player has already reached eases down to standby.
func objective_advanced() -> void:
	_advances += 1
	for e: Dictionary in lamps:
		if not e.has("_c0"):
			var light := e["light"] as Light3D
			if light == null or not is_instance_valid(light):
				continue
			_adopt(e, light)
		if bool(e["_reached"]):
			e["_duty_to"] = STANDBY


## Back to full guidance (a chapter restart).
func reset() -> void:
	_advances = 0
	for e: Dictionary in lamps:
		if e.has("_c0"):
			e["_reached"] = false
			e["_duty_to"] = 1.0
			e["_duty"] = 1.0


## Running brightness share of lamp i (1 = authored), for verification.
func lamp_level(i: int) -> float:
	return float(lamps[i].get("_k", 1.0)) if i >= 0 and i < lamps.size() else 0.0


func reached_count() -> int:
	var n := 0
	for e: Dictionary in lamps:
		if bool(e.get("_reached", false)):
			n += 1
	return n


func standby_count() -> int:
	var n := 0
	for e: Dictionary in lamps:
		if float(e.get("_duty_to", 1.0)) < 1.0:
			n += 1
	return n


func _adopt(e: Dictionary, light: Light3D) -> void:
	var phase := float(e.get("phase", 0.0))
	e["_c0"] = light.light_color
	e["_u"] = fposmod(phase / TAU, 1.0)
	e["_lvl"] = FLOOR
	e["_duty"] = 1.0
	e["_duty_to"] = 1.0
	e["_reached"] = false
	e["_k"] = 1.0
	# each lamp's battery wanders on its own slow clock
	e["_drift_p"] = lerpf(DRIFT_PERIOD.x, DRIFT_PERIOD.y, fposmod(phase * 0.618, 1.0))
