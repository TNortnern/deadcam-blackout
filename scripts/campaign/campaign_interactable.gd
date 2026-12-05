extends InteractableObject
class_name CampaignInteractable
## An [E] item of a campaign chapter. It is looked at through the player's interact ray (layer 16) but is never put in
## WorldBuilder.interactables, so no Horde system sees it. What it does is decided by the running chapter.

var item_id: String = ""
var item_kind: String = ""
var spec: Dictionary = {}
var director: Node = null
## Cleared once taken / used up: no prompt, no ray hit, visuals hidden when `hide_when_spent`.
var spent: bool = false
## Behind glass or otherwise out of reach: seen, but no prompt and no ray hit until it is unlocked.
var locked: bool = false
var hide_when_spent: bool = true
var visual: Node3D = null
## Taken in play, the visual goes this long after (a rack's lock comes off before the gun leaves it)
var hide_delay: float = 0.0
## The CampaignWorld.HeroProp this item drives (a breaker's lever, a deck's reels, a rack's lock), and the world
var hero = null
var world: Node3D = null
var _shape: CollisionShape3D = null
## True while the player's own [E] is being answered: what changes then animates instead of snapping
var _live := false


func _ready() -> void:
	# The Horde setup in InteractableObject._ready() / _process() does not apply
	set_process(false)
	set_physics_process(false)


func _process(_delta: float) -> void:
	pass


func setup_item(item_spec: Dictionary) -> void:
	spec = item_spec
	item_id = str(spec["id"])
	item_kind = str(spec["kind"])
	name = "Item_" + item_id
	position = spec["pos"]
	rotation.y = float(spec.get("yaw", 0.0))
	collision_layer = 16
	collision_mask = 0
	set_meta(&"surface", "metal")
	set_meta(&"surface_type", "metal")
	set_meta(&"nav_skip", true)
	_shape = CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = spec.get("size", Vector3(0.5, 0.5, 0.5))
	_shape.shape = sh
	_shape.position = spec.get("offset", Vector3.ZERO)
	add_child(_shape)


## Moves the pick box onto a visual a hero prop seats somewhere else (a long gun standing in a rack). Call it before
## placing the visual: the visual rides on this node.
func set_box(pos: Vector3, size: Vector3) -> void:
	position = pos
	spec["pos"] = pos
	spec["size"] = size
	spec.erase("offset")
	if _shape != null:
		(_shape.shape as BoxShape3D).size = size
		_shape.position = Vector3.ZERO


func set_spent(v: bool) -> void:
	var fresh := _live and v and not spent
	spent = v
	_sync_layer()
	if fresh and item_kind == "pry":
		var d := _door()
		if d != null:
			d.mark_breach()
	if hero != null and is_instance_valid(hero):
		hero.on_item_spent(v, fresh)
	if visual != null and hide_when_spent:
		if fresh and hide_delay > 0.0 and is_inside_tree():
			get_tree().create_timer(hide_delay, false).timeout.connect(_hide_if_spent)
		else:
			visual.visible = not v


func _hide_if_spent() -> void:
	if spent and visual != null and is_instance_valid(visual) and hide_when_spent:
		visual.visible = false


func set_locked(v: bool) -> void:
	locked = v
	_sync_layer()


func _sync_layer() -> void:
	collision_layer = 0 if spent or locked else 16


func get_prompt(_player_points: int, _player: Node = null) -> String:
	if spent or locked or director == null or not is_instance_valid(director):
		return ""
	return director.item_prompt(self)


func get_prompt_detail(_player: Node = null) -> String:
	if spent or locked or director == null or not is_instance_valid(director):
		return ""
	return director.item_detail(self)


func interact(_game_manager: Node, _player: Node) -> String:
	if spent or locked or director == null or not is_instance_valid(director):
		return ""
	_live = true
	var msg: String = director.use_item(self)
	_live = false
	if not spent:
		_tried()
	return msg


## [E] did nothing (locked, refused, no tool for it): the thing still answers the hand.
func _tried() -> void:
	match item_kind:
		"door", "pry":
			var d := _door()
			if d == null or d.is_open():
				return
			d.rattle(1.0 if item_kind == "pry" else 0.8)
			# a pry without its tool already clanks (CampaignDirector.use_item)
			if item_kind == "door" and director.has_method("play_sound"):
				director.play_sound("clank", global_position, -13.0)
		"crank", "glass_case", "button", "pickpocket", "holdout":
			pass
		_:
			if hero != null and is_instance_valid(hero):
				hero.rattle()


func _door() -> CampaignDoor:
	if world == null or not is_instance_valid(world) or not spec.has("door"):
		return null
	var all: Variant = world.get("doors")
	if not all is Dictionary:
		return null
	return (all as Dictionary).get(str(spec["door"])) as CampaignDoor
