extends DestructibleProp
class_name CampaignGlassCase
## The glazed door of a locked cabinet (fire-hose, key, medical): shatter it (any damage; GameManager.on_prop_broken
## carries the 14 m glass noise) or swing it open quietly with the key. The pane faces local +Z; the cabinet body around
## it is the chapter's. Items behind it stay locked until it is broken or opened.

const GLASS_THICK := 0.006
const FRAME := 0.032

var case_id := ""
var opened := false
var _pivot: Node3D = null
var _hinge := -1.0
var _open_tween: Tween = null


func _init() -> void:
	prop_type = "glass"
	set_meta(&"nav_skip", true)
	set_meta(&"see_through", true) # the director's sight and noise rays pass the pane


## `size` is the whole door (frame included); `hinge` -1 hangs it on the left edge, +1 on the right.
func build_door(size: Vector2, hinge: float, frame_mat: Material) -> void:
	_hinge = -1.0 if hinge < 0.0 else 1.0
	_pivot = Node3D.new()
	_pivot.name = "Hinge"
	_pivot.position = Vector3(_hinge * size.x * 0.5, 0.0, 0.0)
	add_child(_pivot)
	var leaf := Node3D.new()
	leaf.name = "Leaf"
	leaf.position = Vector3(-_hinge * size.x * 0.5, 0.0, 0.0)
	_pivot.add_child(leaf)

	var glass := StandardMaterial3D.new()
	glass.resource_name = "CaseGlass"
	glass.albedo_color = Color(0.62, 0.74, 0.76, 0.16)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.04
	glass.metallic_specular = 0.85
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED

	var inner := Vector2(size.x - 2.0 * FRAME, size.y - 2.0 * FRAME)
	var pane := _box_mesh(leaf, Vector3.ZERO, Vector3(inner.x, inner.y, GLASS_THICK), glass)
	pane.name = "Pane"
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual = pane
	# painted steel frame with mitred corners, two knuckle hinges and a pull
	for side: float in [-1.0, 1.0]:
		_box_mesh(leaf, Vector3(side * (size.x - FRAME) * 0.5, 0.0, 0.0), Vector3(FRAME, size.y, 0.022), frame_mat)
		_box_mesh(leaf, Vector3(0.0, side * (size.y - FRAME) * 0.5, 0.0), Vector3(size.x - 2.0 * FRAME, FRAME, 0.022), frame_mat)
		_cylinder_mesh(leaf, Vector3(_hinge * (size.x * 0.5 - 0.006), side * size.y * 0.3, 0.012), 0.009, 0.07, frame_mat)
	_cylinder_mesh(leaf, Vector3(-_hinge * (size.x * 0.5 - FRAME * 0.5), 0.0, 0.026), 0.012, 0.05, frame_mat)

	# what is left in the frame once the glass is gone
	var shards := MeshInstance3D.new()
	shards.name = "Shards"
	shards.mesh = _shard_ring(inner, hash(case_id))
	shards.material_override = glass
	shards.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shards.visible = false
	leaf.add_child(shards)
	reveal_on_break = [shards]

	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(size.x, size.y, 0.024)
	cs.shape = sh
	add_child(cs)
	fx_center = Vector3(0.0, 0.0, 0.03)


## Unlocked: swings out on its hinge without a sound worth waking for.
func open_quietly(instant := false) -> void:
	if is_broken or opened:
		return
	opened = true
	collision_layer = 0
	var angle := _hinge * 1.85
	if instant:
		_pivot.rotation.y = angle
		return
	_open_tween = create_tween()
	_open_tween.tween_property(_pivot, "rotation:y", angle, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Restores a broken pane without sound or debris (checkpoint restore).
func set_broken_quietly() -> void:
	if is_broken:
		return
	is_broken = true
	hp = 0.0
	collision_layer = 0
	if visual != null:
		visual.visible = false
	for n in reveal_on_break:
		n.visible = true


func _break_bottle(dir: Vector3, kind: String) -> void:
	super._break_bottle(dir, kind)
	for n in reveal_on_break:
		if is_instance_valid(n):
			n.visible = true


func reset_prop() -> void:
	if _open_tween != null and _open_tween.is_valid():
		_open_tween.kill()
	opened = false
	if _pivot != null:
		_pivot.rotation.y = 0.0
	super.reset_prop()


static func _box_mesh(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _cylinder_mesh(parent: Node3D, pos: Vector3, radius: float, height: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 10
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


## Jagged teeth of glass still held in the rebate, around all four edges.
static func _shard_ring(size: Vector2, seed_key: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_key
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	var hw := size.x * 0.5
	var hh := size.y * 0.5
	var edges := [[Vector2(-hw, -hh), Vector2(hw, -hh), Vector2(0, 1)], [Vector2(hw, -hh), Vector2(hw, hh), Vector2(-1, 0)],
			[Vector2(hw, hh), Vector2(-hw, hh), Vector2(0, -1)], [Vector2(-hw, hh), Vector2(-hw, -hh), Vector2(1, 0)]]
	for e: Array in edges:
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		var inward: Vector2 = e[2]
		var u := 0.0
		while u < 1.0:
			var w := rng.randf_range(0.08, 0.2)
			var p0 := a.lerp(b, u)
			var p1 := a.lerp(b, minf(1.0, u + w))
			var tip := a.lerp(b, clampf(u + w * rng.randf(), 0.0, 1.0)) + inward * rng.randf_range(0.012, 0.09)
			for v: Vector2 in [p0, p1, tip]:
				st.add_vertex(Vector3(v.x, v.y, 0.0))
			u += w * rng.randf_range(0.9, 1.5)
	return st.commit()
