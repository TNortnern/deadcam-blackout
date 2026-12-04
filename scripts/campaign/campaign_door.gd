extends Node3D
class_name CampaignDoor
## A moving door: each leaf is a pivot with a closed and an open transform. Colliders stay solid until the opening is
## wide enough to pass (a portcullis only when fully raised), and are marked so the navigation bake ignores them: the
## mesh is baked with every door open, so awake bodies behind a shut door simply push against it.

signal opened(door_id: String)

var door_id: String = ""
var door_type: String = "swing"
## 0 shut .. 1 open
var fraction: float = 0.0
var target: float = 0.0
var speed: float = 0.6
var pass_at: float = 0.55
var _leaves: Array[Dictionary] = [] # {node, closed: Transform3D, open: Transform3D}
var _bodies: Array[StaticBody3D] = []
var _reported := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	set_process(false)


func add_leaf(node: Node3D, open_xf: Transform3D) -> void:
	_leaves.append({"node": node, "closed": node.transform, "open": open_xf})


## A solid box in door space, removed from collision once the door passes `pass_at`.
func add_blocker(center: Vector3, size: Vector3, surf := "metal", see_through := false) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.set_meta(&"surface", surf)
	sb.set_meta(&"surface_type", surf)
	sb.set_meta(&"nav_skip", true)
	if see_through:
		sb.set_meta(&"see_through", true)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	sb.add_child(cs)
	sb.position = center
	add_child(sb)
	_bodies.append(sb)
	return sb


func blockers() -> Array[StaticBody3D]:
	return _bodies


func is_open() -> bool:
	return target >= 0.5


## True once a body can get through.
func is_passable() -> bool:
	return fraction >= pass_at - 0.001


## Anything can be seen or heard through it once it starts to move.
func is_ajar() -> bool:
	return fraction > 0.02


func open(duration := 1.6) -> void:
	target = 1.0
	speed = 1.0 / maxf(duration, 0.05)
	set_process(true)


func close(duration := 0.8) -> void:
	target = 0.0
	speed = 1.0 / maxf(duration, 0.05)
	_reported = false
	set_process(true)


## Jumps to a state (checkpoint restore, chapter reset, the crank's own progress).
func set_fraction(f: float) -> void:
	fraction = clampf(f, 0.0, 1.0)
	target = fraction
	_reported = fraction >= 1.0
	set_process(false)
	_apply()


func _process(delta: float) -> void:
	fraction = move_toward(fraction, target, speed * delta)
	_apply()
	if is_equal_approx(fraction, target):
		set_process(false)
		if target >= 1.0 and not _reported:
			_reported = true
			opened.emit(door_id)


func _apply() -> void:
	var f := smoothstep(0.0, 1.0, fraction)
	if door_type == "portcullis":
		f = fraction
	for leaf in _leaves:
		var n: Node3D = leaf["node"]
		var a: Transform3D = leaf["closed"]
		var b: Transform3D = leaf["open"]
		n.transform = a.interpolate_with(b, f)
	var solid := not is_passable()
	for sb in _bodies:
		sb.collision_layer = 1 if solid else 0
