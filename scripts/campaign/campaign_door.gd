extends Node3D
class_name CampaignDoor
## A moving door: each leaf is a pivot with a closed and an open transform. Colliders stay solid until the opening is
## wide enough to pass (a portcullis only when fully raised), and are marked so the navigation bake ignores them: the
## mesh is baked with every door open, so awake bodies behind a shut door simply push against it.
##
## Weight is drawn on the leaves only: a heavy swing (slow to start, slow to finish), a slam that hits the frame at speed
## and rebounds with dust (sparks off steel), a rattle in the frame when it is tried while locked, and a jammed bulkhead
## that shudders, sparks at the latch and sheds dust from its head as it is pried. `fraction`, passability, the
## blockers and the `opened` signal keep exactly the timing they always had.

signal opened(door_id: String)

const SLAM_TIME := 0.35 # a close() quicker than this, from well open, is a slam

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
## Drawn-only motion over `fraction`: {left, length, amp, hz}
var _shake_left := 0.0
var _shake_len := 0.0
var _shake_amp := 0.0
var _shake_hz := 15.0
var _slam := false # this close hits the frame at speed
var _accel := false # ... from wide open, so the leaf keeps speeding up all the way in
var _settle := false # this close lands with a thump
var _breach := false # the next open() is a pry: it gives with a jolt, sparks and dust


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
	_slam = false
	_accel = false
	_settle = false
	if _breach:
		_breach = false
		if fraction < 0.05:
			_shake(0.05, 0.5, 13.0)
			_breach_fx()
	set_process(true)


func close(duration := 0.8) -> void:
	var from := fraction
	target = 0.0
	speed = 1.0 / maxf(duration, 0.05)
	_reported = false
	_slam = duration < SLAM_TIME and from > 0.6
	_accel = _slam and from > 0.97 and door_type != "portcullis"
	_settle = not _slam and from > 0.3
	if duration < SLAM_TIME and from <= 0.02:
		# slammed on a door already shut: something hit it
		_shake(0.03, 0.45, 16.0)
		_impact_fx(0.7)
	set_process(true)


## Jumps to a state (checkpoint restore, chapter reset, the crank's own progress).
func set_fraction(f: float) -> void:
	fraction = clampf(f, 0.0, 1.0)
	target = fraction
	_reported = fraction >= 1.0
	_shake_left = 0.0
	_slam = false
	_accel = false
	_settle = false
	_breach = false
	set_process(false)
	_apply()


## Shakes in its frame (tried while locked, struck): the drawn leaf only.
func rattle(strength := 1.0) -> void:
	_shake(0.022 * strength, 0.4 + 0.12 * strength, 15.0)


## The next open() is a pry on a jammed leaf (CampaignInteractable, as the pry is used).
func mark_breach() -> void:
	_breach = true


func _shake(amp: float, length: float, hz: float) -> void:
	_shake_amp = amp
	_shake_len = length
	_shake_left = length
	_shake_hz = hz
	set_process(true)


func _process(delta: float) -> void:
	fraction = move_toward(fraction, target, speed * delta)
	if _shake_left > 0.0:
		_shake_left = maxf(0.0, _shake_left - delta)
	var arrived := is_equal_approx(fraction, target)
	if arrived and target <= 0.0 and (_slam or _settle):
		if _slam:
			_shake(0.05, 0.6, 6.5)
			_impact_fx(1.0)
		else:
			_shake(0.012, 0.3, 9.0)
		_slam = false
		_accel = false
		_settle = false
	_apply()
	if arrived:
		if target >= 1.0 and not _reported:
			_reported = true
			opened.emit(door_id)
		if _shake_left <= 0.0:
			set_process(false)


func _apply() -> void:
	var f := _ease(fraction)
	var w := _wobble()
	if w != 0.0:
		f = clampf(f + w, 0.0, 1.0)
	for leaf in _leaves:
		var n: Node3D = leaf["node"]
		var a: Transform3D = leaf["closed"]
		var b: Transform3D = leaf["open"]
		n.transform = a.interpolate_with(b, f)
	var solid := not is_passable()
	for sb in _bodies:
		sb.collision_layer = 1 if solid else 0


## Where the leaves are drawn for a fraction: a portcullis runs straight on its chains; a slam keeps accelerating into
## the frame; a heavy leaf is slow to start and slow to stop.
func _ease(x: float) -> float:
	if door_type == "portcullis":
		return x
	if _accel:
		return x * (2.0 - x)
	return x * x * x * (x * (x * 6.0 - 15.0) + 10.0)


## Never into the frame: a shut leaf rattles open a hair, an open one back toward shut.
func _wobble() -> float:
	if _shake_left <= 0.0 or _shake_len <= 0.0:
		return 0.0
	var age := _shake_len - _shake_left
	var k := _shake_left / _shake_len
	var s := sin(age * TAU * _shake_hz) * _shake_amp * k * k
	if fraction <= 0.02:
		return absf(s)
	if fraction >= 0.98:
		return -absf(s)
	return s


## Dust off the head (and sparks off steel) where a slammed leaf meets its frame.
func _impact_fx(strength: float) -> void:
	var vfx := _vfx()
	if vfx == null:
		return
	for leaf in _leaves:
		var box := _leaf_box(leaf["node"])
		if not box.has_volume():
			continue
		var head := Vector3(box.get_center().x, box.end.y - 0.05, box.get_center().z)
		vfx.call("spawn_tinted_mist", head, Vector3.DOWN, Color(0.42, 0.40, 0.36, 0.5), 0.45 * strength)
		if _steel():
			vfx.call("spawn_parry_sparks", _latch(leaf["node"], box), Vector3.UP * 0.4 + _face(leaf["node"]))


## A pried leaf tears free: sparks at the latch, dust and grit down from the head.
func _breach_fx() -> void:
	var vfx := _vfx()
	if vfx == null:
		return
	for leaf in _leaves:
		var box := _leaf_box(leaf["node"])
		if not box.has_volume():
			continue
		var latch := _latch(leaf["node"], box)
		if _steel():
			vfx.call("spawn_parry_sparks", latch, _face(leaf["node"]) + Vector3.UP * 0.3)
		vfx.call("spawn_tinted_mist", Vector3(box.get_center().x, box.end.y - 0.05, box.get_center().z), Vector3.DOWN,
				Color(0.40, 0.38, 0.34, 0.55), 0.6)
		vfx.call("spawn_tinted_mist", latch, _face(leaf["node"]), Color(0.45, 0.42, 0.38, 0.45), 0.35)


func _vfx() -> Object:
	var gm: Node = DestructibleProp.game_manager
	if gm == null or not is_instance_valid(gm) or DestructibleProp.is_capture_frozen() or not is_inside_tree():
		return null
	var v: Variant = gm.get("vfx")
	if not v is Object or not (v as Object).has_method("spawn_tinted_mist"):
		return null
	return v as Object


func _steel() -> bool:
	return not _bodies.is_empty() and str(_bodies[0].get_meta(&"surface", "metal")) in ["metal", "steel", "iron"]


## World bounds of what is drawn on a leaf.
func _leaf_box(node: Node3D) -> AABB:
	var out := AABB()
	var any := false
	var found: Array = node.find_children("*", "GeometryInstance3D", true, false)
	if node is GeometryInstance3D:
		found.append(node)
	for n in found:
		var g := n as GeometryInstance3D
		var b := g.global_transform * g.get_aabb()
		out = out.merge(b) if any else b
		any = true
	return out


## The leaf's free edge at hand height: the vertical edge of its bounds farthest from its pivot.
func _latch(node: Node3D, box: AABB) -> Vector3:
	var hinge := node.global_position
	var y := clampf(1.0, box.position.y, box.end.y)
	var best := box.get_center()
	var far := -1.0
	for corner: Vector2 in [Vector2(box.position.x, box.position.z), Vector2(box.end.x, box.position.z),
			Vector2(box.position.x, box.end.z), Vector2(box.end.x, box.end.z)]:
		var d := Vector2(corner.x - hinge.x, corner.y - hinge.z).length()
		if d > far:
			far = d
			best = Vector3(corner.x, y, corner.y)
	return best


func _face(node: Node3D) -> Vector3:
	var z := node.global_transform.basis.z
	z.y = 0.0
	return z.normalized() if z.length_squared() > 0.0001 else Vector3.FORWARD
