extends Node
class_name CampaignBeacons
## Drives a chapter's emergency beacons (slow pulse or turning reflector) on unshadowed lamps. Light energies change,
## the lamps themselves are never shown or hidden.

## {light, mat, rotor, mode, period, energy, glow, phase}
var lamps: Array[Dictionary] = []
var _t := 0.0


func _init() -> void:
	name = "Beacons"
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _process(delta: float) -> void:
	if lamps.is_empty():
		set_process(false)
		return
	_t += delta
	var frozen := DestructibleProp.is_capture_frozen()
	for e: Dictionary in lamps:
		var period := float(e["period"])
		var turn := TAU * (_t / period) + float(e["phase"])
		var k := 1.0
		if not frozen:
			if str(e["mode"]) == "rotate":
				(e["rotor"] as Node3D).rotation.y = turn
				k = 0.18 + 0.82 * pow(maxf(0.0, cos(turn)), 3.0)
			else:
				k = 0.12 + 0.88 * pow(0.5 + 0.5 * sin(turn), 2.0)
		(e["light"] as Light3D).light_energy = float(e["energy"]) * k
		(e["mat"] as StandardMaterial3D).emission_energy_multiplier = float(e["glow"]) * (0.25 + 0.75 * k)
