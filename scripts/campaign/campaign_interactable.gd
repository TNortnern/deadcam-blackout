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
var _shape: CollisionShape3D = null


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


func set_spent(v: bool) -> void:
	spent = v
	_sync_layer()
	if visual != null and hide_when_spent:
		visual.visible = not v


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
	return director.use_item(self)
