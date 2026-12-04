extends StaticBody3D
class_name DestructibleProp
## Breakable world clutter: shootable lamps, wooden crates / chairs, glass bottles / jars and wall frames.
##
## Layer 1 so bullets, melee sweeps and grenade queries reach it with no special casing. The weapon code calls
##     take_prop_damage(dmg, hit_pos, hit_dir, kind)   for bullets / melee / arrows
##     apply_blast(blast_pos, radius, dmg)             for grenades / explosions
## Everything is pooled-light and WebGL2-safe: no per-frame work unless a prop flickers, debris counts and particle
## amounts drop on the web build, and broken pieces settle into frozen bodies that cost nothing.

signal broken(prop: DestructibleProp)

const HP_BY_TYPE := {"lamp": 15.0, "crate": 45.0, "bottle": 8.0, "frame": 20.0, "glass": 14.0, "furniture": 35.0, "planter": 25.0}
const SURFACE_BY_TYPE := {"lamp": "metal", "crate": "wood", "bottle": "tile", "frame": "wood", "glass": "tile", "furniture": "wood", "planter": "tile"}

## Set by GameManager so broken crates can pay out salvage and drops.
static var game_manager: Node = null
static var _sfx_glass: AudioStream = null
static var _sfx_heavy: AudioStream = null
static var _sfx_wood: AudioStream = null
static var _shard_mesh: BoxMesh = null
static var _shard_mat: StandardMaterial3D = null
static var _shard_pm: ParticleProcessMaterial = null
# WebGL2: glass bursts are CPU-animated MultiMesh shards (recycled), not GPUParticles3D. The first GPUParticles3D
# links a transform-feedback process program (~1.3-1.5 s on ANGLE); the shard mesh shader is already warm.
static var _burst_pool: Array[MultiMeshInstance3D] = []


## Called by GameManager as its scene leaves the tree. Statics survive reload_current_scene(), so nothing in them may
## keep pointing into the old scene (a freed instance popped from a typed pool is a script error).
static func release_scene_state(scene_root: Node) -> void:
	if not is_instance_valid(game_manager) or game_manager == scene_root:
		game_manager = null
	for i in range(_burst_pool.size() - 1, -1, -1):
		var shards: Variant = _burst_pool[i]
		if not is_instance_valid(shards) or (scene_root != null and scene_root.is_ancestor_of(shards)):
			_burst_pool.remove_at(i)


@export var prop_type: String = "crate"
var max_hp: float = 45.0
var hp: float = 45.0
var is_broken: bool = false

## Intact visual root (a child of this body). Hidden for crates and bottles, turned into a falling body for frames.
var visual: Node3D = null
## Pieces that vanish on break (glass chimney, linen shade, glowing tube) and pieces that appear (charred socket).
var hide_on_break: Array[Node3D] = []
var reveal_on_break: Array[Node3D] = []
## Real scene lights this prop feeds. Breaking the prop kills them, darkening that part of the room.
var linked_lights: Array[Light3D] = []
## Emissive materials (tubes, bulbs) dimmed with the lights.
var glow_mats: Array[BaseMaterial3D] = []
## Material for flying splinters; defaults to the crate's own wood surface.
var debris_mat: Material = null
## Local-space centre of the breakable mass (fx origin and blast distance reference).
var fx_center: Vector3 = Vector3(0.0, 0.3, 0.0)
## Frames: collision size of the tumbling body and the direction away from the wall.
var frame_size: Vector3 = Vector3(1.0, 0.8, 0.05)
var wall_normal: Vector3 = Vector3.FORWARD
## Fluorescent stutter (morgue tubes).
var flicker: bool = false
var loot_chance: float = 0.25
## Glass liquid tint for jars (alpha 0 = empty).
var liquid_tint: Color = Color(0, 0, 0, 0)

var _col_layer: int = 1
var _light_base: Array[float] = []
var _glow_base: Array[float] = []
var _visual_rest: Transform3D = Transform3D.IDENTITY
var _debris: Array[Node] = []
var _fall_body: RigidBody3D = null
var _flick_timer: float = 0.0
var _flick_burst: float = 0.0
var _flick_dim: bool = false
var _captured: bool = false
var _charge_boxes: Array[CollisionShape3D] = []
var _charge_extent := 0.0


func _ready() -> void:
	add_to_group("destructible_props")
	max_hp = float(HP_BY_TYPE.get(prop_type, 30.0))
	hp = max_hp
	collision_layer = 1
	collision_mask = 0
	_col_layer = collision_layer
	if not has_meta(&"surface"):
		set_meta(&"surface", str(SURFACE_BY_TYPE.get(prop_type, "plaster")))
	_ensure_shared()
	_flick_timer = randf_range(2.0, 7.0)
	set_process(flicker)
	# Lights and glow materials are linked by the builder after the node enters the tree
	call_deferred("_capture_base")


func _capture_base() -> void:
	if _captured:
		return
	_captured = true
	for child in get_children():
		if child is CollisionShape3D and child.shape is BoxShape3D:
			_charge_boxes.append(child)
			var scaled_size: Vector3 = child.shape.size * child.global_basis.get_scale().abs()
			_charge_extent = maxf(_charge_extent, center_global().distance_to(child.global_position) + scaled_size.length() * 0.5)
	_light_base.clear()
	for l in linked_lights:
		_light_base.append(l.light_energy if is_instance_valid(l) else 0.0)
	_glow_base.clear()
	for m in glow_mats:
		_glow_base.append(m.emission_energy_multiplier if m else 0.0)
	if visual and is_instance_valid(visual):
		_visual_rest = visual.transform


static func _ensure_shared() -> void:
	if _sfx_glass == null and ResourceLoader.exists("res://assets/audio/glass_shatter.wav"):
		_sfx_glass = load("res://assets/audio/glass_shatter.wav")
	if _sfx_heavy == null and ResourceLoader.exists("res://assets/audio/prop_smash_heavy.wav"):
		_sfx_heavy = load("res://assets/audio/prop_smash_heavy.wav")
	if _sfx_wood == null and ResourceLoader.exists("res://assets/audio/wood_splinter.wav"):
		_sfx_wood = load("res://assets/audio/wood_splinter.wav")
	if _shard_mesh == null:
		_shard_mat = StandardMaterial3D.new()
		_shard_mat.albedo_color = Color(0.80, 0.86, 0.88, 0.55)
		_shard_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shard_mat.roughness = 0.04
		_shard_mat.metallic_specular = 0.9
		_shard_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_shard_mesh = BoxMesh.new()
		_shard_mesh.size = Vector3(0.028, 0.0035, 0.018)
		_shard_mesh.material = _shard_mat
		_shard_pm = ParticleProcessMaterial.new()
		_shard_pm.direction = Vector3(0.0, 1.0, 0.0)
		_shard_pm.spread = 75.0
		_shard_pm.initial_velocity_min = 1.4
		_shard_pm.initial_velocity_max = 4.2
		_shard_pm.gravity = Vector3(0.0, -9.8, 0.0)
		_shard_pm.angular_velocity_min = -720.0
		_shard_pm.angular_velocity_max = 720.0
		_shard_pm.scale_min = 0.55
		_shard_pm.scale_max = 1.6
		_shard_pm.damping_min = 0.4
		_shard_pm.damping_max = 1.2
		_shard_pm.particle_flag_rotate_y = true


## Loading-screen warmup: one frame of the glass shard mesh (burst + floor scatter share it) in front of the camera.
## Returns the temporary node; the caller frees it after the frame.
static func warm_glass_fx(parent: Node, at: Vector3) -> Node3D:
	_ensure_shared()
	if _shard_mesh == null or parent == null:
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _shard_mesh
	mm.instance_count = 4
	for i in range(4):
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, float(i)), Vector3(0.05 * float(i), 0.0, 0.0)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)
	mmi.global_position = at
	return mmi


func center_global() -> Vector3:
	return global_transform * fx_center


## True while automated verification is capturing deterministic frames: ambient animation holds still.
static func is_capture_frozen() -> bool:
	return game_manager != null and is_instance_valid(game_manager) and bool(game_manager.get("deterministic_mode"))


# ---------------------------------------------------------------------------------------------------------------------
# Damage contract
# ---------------------------------------------------------------------------------------------------------------------

func take_prop_damage(dmg: float, hit_pos: Vector3, hit_dir: Vector3, kind: String = "bullet") -> void:
	if is_broken or dmg <= 0.0:
		return
	hp -= dmg
	if hp > 0.0:
		_on_partial_hit(hit_pos, hit_dir)
		return
	_break(hit_pos, hit_dir, kind)


func apply_blast(blast_pos: Vector3, radius: float, dmg: float) -> void:
	if is_broken or radius <= 0.0:
		return
	var c := center_global()
	var d := c.distance_to(blast_pos)
	if d > radius:
		return
	var f := 1.0 - d / radius
	var dir := (c - blast_pos)
	dir = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.UP
	take_prop_damage(dmg * (0.35 + 0.65 * f) + 4.0, c, (dir + Vector3.UP * 0.35).normalized(), "blast")


## Measure to the nearest point on the collider so wide storefront panes break at their edges.
func smash_by_charge(origin: Vector3, radius: float, charge_dir: Vector3) -> bool:
	if is_broken or radius <= 0.0:
		return false
	if not _captured:
		_capture_base()
	var hit := center_global()
	var reach := radius + _charge_extent
	if origin.distance_squared_to(hit) > reach * reach:
		return false
	for box in _charge_boxes:
		var half_size: Vector3 = (box.shape as BoxShape3D).size * 0.5
		var nearest := box.to_global(box.to_local(origin).clamp(-half_size, half_size))
		if origin.distance_squared_to(nearest) < origin.distance_squared_to(hit):
			hit = nearest
	if origin.distance_squared_to(hit) > radius * radius:
		return false
	var dir := charge_dir.normalized() if not charge_dir.is_zero_approx() else Vector3.FORWARD
	_break(hit, dir, "charge")
	return true


func _on_partial_hit(_hit_pos: Vector3, hit_dir: Vector3) -> void:
	# Frames knock askew on their nail; lamps buzz; crates just take the hole (the weapon spawns the decal)
	if prop_type == "frame" and visual and is_instance_valid(visual):
		var local_dir := global_basis.inverse() * hit_dir
		visual.rotation.z += clampf(local_dir.x * 0.18 + randf_range(-0.06, 0.06), -0.2, 0.2)
	elif prop_type == "lamp" and not linked_lights.is_empty():
		_flick_burst = maxf(_flick_burst, 0.25)
		set_process(true)


# ---------------------------------------------------------------------------------------------------------------------
# Break behaviours
# ---------------------------------------------------------------------------------------------------------------------

func _break(hit_pos: Vector3, hit_dir: Vector3, kind: String) -> void:
	is_broken = true
	hp = 0.0
	collision_layer = 0
	if not _captured:
		_capture_base()
	var dir := hit_dir.normalized() if hit_dir.length_squared() > 0.0001 else Vector3.DOWN
	if kind == "charge" and _sfx_heavy:
		_play_at(_sfx_heavy, hit_pos, randf_range(0.94, 1.04), 0.0)
	match prop_type:
		"lamp":
			_break_lamp(dir)
		"crate", "furniture":
			_break_crate(dir, kind)
		"bottle", "glass", "planter":
			_break_bottle(dir, kind)
		"frame":
			_break_frame(dir, kind)
		_:
			if visual:
				visual.visible = false
	emit_signal("broken", self)
	if game_manager and is_instance_valid(game_manager) and game_manager.has_method("on_prop_broken"):
		game_manager.on_prop_broken(self, hit_pos if hit_pos != Vector3.ZERO else center_global())


func _break_lamp(dir: Vector3) -> void:
	var c := center_global()
	for n in hide_on_break:
		if is_instance_valid(n):
			n.visible = false
	for n in reveal_on_break:
		if is_instance_valid(n):
			n.visible = true
	_play_at(_sfx_glass, c, randf_range(1.05, 1.22), -3.0)
	_spawn_glass_burst(c, (dir * -0.4 + Vector3.UP * 0.6).normalized(), 1.0)
	_scatter_floor_glass(c, 10)
	var vfx := VFXManager.instance
	if vfx:
		vfx.spawn_parry_sparks(c, (Vector3.DOWN + dir * 0.4).normalized())
		vfx.spawn_tinted_mist(c, Vector3.UP, Color(0.22, 0.22, 0.24, 0.42), 0.35)
	# Filament overload: one bright pop, then the corner goes dark
	for l in linked_lights:
		if is_instance_valid(l):
			l.light_energy = l.light_energy * 2.4 + 0.6
	for m in glow_mats:
		if m:
			m.emission_energy_multiplier *= 2.0
	var tw := create_tween()
	tw.tween_interval(0.07)
	tw.tween_callback(_kill_lights)


func _kill_lights() -> void:
	var web := OS.has_feature("web")
	for l in linked_lights:
		if is_instance_valid(l):
			l.light_energy = 0.0
			# WebGL2: hiding a light changes the per-object light set, which switches nearby draws to another shader
			# specialization (a blocking program link). A visible light at zero energy contributes nothing.
			if not web:
				l.visible = false
	for m in glow_mats:
		if m:
			m.emission_energy_multiplier = 0.0
	set_process(false)


func _break_crate(dir: Vector3, kind: String) -> void:
	var c := center_global()
	if debris_mat == null and visual:
		debris_mat = _first_surface_material(visual)
	if visual:
		visual.visible = false
	_play_at(_sfx_wood, c, randf_range(0.92, 1.08), -1.0)
	var vfx := VFXManager.instance
	if vfx:
		vfx.spawn_tinted_mist(c, Vector3.UP, Color(0.60, 0.50, 0.38, 0.55), 0.9)
		vfx.spawn_tinted_mist(c + Vector3(0.0, -0.15, 0.0), (dir + Vector3.UP).normalized(), Color(0.52, 0.46, 0.38, 0.45), 0.6)
	var is_web := OS.has_feature("web")
	var count := randi_range(5, 6) if is_web else randi_range(6, 9)
	var force := 1.8 if kind in ["blast", "charge"] else 1.0
	for i in range(count):
		_spawn_splinter(c, dir, force, i)


func _break_bottle(dir: Vector3, kind: String) -> void:
	var c := center_global()
	if visual:
		visual.visible = false
	_play_at(_sfx_glass, c, randf_range(1.22, 1.42), -4.0)
	var spray := dir + Vector3.UP * 0.3 if kind == "charge" else Vector3.UP * 0.7 - dir * 0.3
	_spawn_glass_burst(c, spray.normalized(), 1.3)
	_scatter_floor_glass(c, 14)
	var vfx := VFXManager.instance
	if vfx and liquid_tint.a > 0.01:
		vfx.spawn_tinted_mist(c, (Vector3.UP - dir * 0.4).normalized(), liquid_tint, 0.7)


func _break_frame(dir: Vector3, kind: String) -> void:
	var c := center_global()
	_play_at(_sfx_wood, c, randf_range(1.12, 1.28), -5.0)
	_play_at(_sfx_glass, c, randf_range(1.35, 1.55), -12.0)
	if visual == null or not is_instance_valid(visual):
		return
	var body := RigidBody3D.new()
	body.name = "FallingFrame"
	body.collision_layer = 0
	body.collision_mask = 1
	body.mass = 2.2
	body.continuous_cd = false
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = frame_size
	cs.shape = bs
	body.add_child(cs)
	add_child(body)
	# Physics bodies must stay unscaled: the frame's scale lives on the reparented visual
	body.global_transform = Transform3D(visual.global_basis.orthonormalized(), visual.global_position)
	visual.reparent(body, true)
	var away := (global_basis * wall_normal).normalized()
	var push := away * (0.9 if kind != "blast" else 2.4) + dir * 0.8 + Vector3.UP * 0.4
	body.linear_velocity = push
	body.angular_velocity = Vector3(randf_range(-2.5, 2.5), randf_range(-1.0, 1.0), randf_range(-3.0, 3.0))
	_fall_body = body
	_settle_later(body, 4.0)
	var vfx := VFXManager.instance
	if vfx:
		vfx.spawn_tinted_mist(c, away, Color(0.70, 0.66, 0.60, 0.40), 0.5)


# ---------------------------------------------------------------------------------------------------------------------
# Debris helpers
# ---------------------------------------------------------------------------------------------------------------------

func _first_surface_material(n: Node) -> Material:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.material_override:
			return mi.material_override
		if mi.mesh and mi.mesh.get_surface_count() > 0:
			var m := mi.get_active_material(0)
			if m:
				return m
	for ch in n.get_children():
		var r := _first_surface_material(ch)
		if r:
			return r
	return null


func _spawn_splinter(c: Vector3, dir: Vector3, force: float, idx: int) -> void:
	var body := RigidBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 1
	body.mass = 0.35
	body.continuous_cd = false
	var long := randf_range(0.22, 0.52)
	var size := Vector3(randf_range(0.05, 0.10), randf_range(0.016, 0.028), long)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	if debris_mat:
		mi.material_override = debris_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	add_child(body)
	var ang := TAU * float(idx) / 7.0 + randf_range(-0.4, 0.4)
	var radial := Vector3(cos(ang), 0.0, sin(ang))
	body.global_position = c + radial * randf_range(0.05, 0.22) + Vector3(0.0, randf_range(-0.12, 0.12), 0.0)
	body.global_rotation = Vector3(randf_range(-0.6, 0.6), randf_range(0.0, TAU), randf_range(-0.6, 0.6))
	body.linear_velocity = (radial * randf_range(1.2, 2.8) + dir * randf_range(0.6, 1.8) + Vector3.UP * randf_range(1.6, 3.6)) * force
	body.angular_velocity = Vector3(randf_range(-9.0, 9.0), randf_range(-6.0, 6.0), randf_range(-9.0, 9.0))
	_debris.append(body)
	_settle_later(body, randf_range(4.5, 6.0))


func _settle_later(body: RigidBody3D, after: float) -> void:
	# Pieces come to rest, then freeze: they stay on the floor as scenery at zero physics cost
	var tw := create_tween()
	tw.tween_interval(after)
	tw.tween_callback(_freeze_body.bind(body))


## Untyped on purpose: the piece may already be freed (prop reset / cleanup) when the tween fires, and a freed
## object cannot be converted to a typed RigidBody3D argument.
func _freeze_body(body) -> void:
	if is_instance_valid(body) and body is RigidBody3D:
		(body as RigidBody3D).freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		(body as RigidBody3D).freeze = true


func _spawn_glass_burst(c: Vector3, dir: Vector3, scale_mult: float) -> void:
	if OS.has_feature("web"):
		_spawn_glass_burst_lite(c, dir, scale_mult)
		return
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = int((12 if OS.has_feature("web") else 26) * scale_mult)
	p.lifetime = 0.85
	p.process_material = _shard_pm
	p.draw_pass_1 = _shard_mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
	p.local_coords = false
	add_child(p)
	p.global_transform = Transform3D(_basis_toward(dir), c)
	p.emitting = true
	var tw := create_tween()
	tw.tween_interval(p.lifetime + 0.4)
	tw.tween_callback(p.queue_free)


func _spawn_glass_burst_lite(c: Vector3, dir: Vector3, scale_mult: float) -> void:
	if not is_inside_tree():
		return
	var n := int(12 * scale_mult)
	var mmi: MultiMeshInstance3D = null
	while mmi == null and not _burst_pool.is_empty():
		var cand: MultiMeshInstance3D = _burst_pool.pop_back()
		if is_instance_valid(cand):
			mmi = cand
	if mmi == null:
		mmi = MultiMeshInstance3D.new()
		mmi.multimesh = MultiMesh.new()
		mmi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		mmi.multimesh.mesh = _shard_mesh
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.top_level = true
		mmi.custom_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
	var mm := mmi.multimesh
	if mm.instance_count != n:
		mm.instance_count = n
	if mmi.get_parent() != self:
		if mmi.get_parent():
			mmi.get_parent().remove_child(mmi)
		add_child(mmi)
	mmi.global_transform = Transform3D(Basis.IDENTITY, c)
	mmi.visible = true
	# Same launch envelope as _shard_pm: 75 degree cone around dir, 1.4-4.2 m/s, gravity, light damping, tumbling
	var b := _basis_toward(dir)
	var shards: Array = []
	for i in range(n):
		var yaw := randf() * TAU
		var tilt := deg_to_rad(randf() * 75.0)
		var d := b * Vector3(sin(tilt) * cos(yaw), cos(tilt), sin(tilt) * sin(yaw))
		shards.append([d * randf_range(1.4, 4.2), Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized(),
			deg_to_rad(randf_range(-720.0, 720.0)), randf_range(0.55, 1.6), randf_range(0.4, 1.2)])
	var tw := create_tween()
	tw.tween_method(_animate_burst.bind(mmi, shards), 0.0, 0.85, 0.85)
	tw.tween_callback(_recycle_burst.bind(mmi))


func _animate_burst(t: float, mmi, shards: Array) -> void:
	if not is_instance_valid(mmi):
		return
	var mm := (mmi as MultiMeshInstance3D).multimesh
	for i in range(mini(shards.size(), mm.instance_count)):
		var sh: Array = shards[i]
		var v0: Vector3 = sh[0]
		var damp: float = sh[4]
		# Damped ballistic flight: v(t) = v0 * e^(-k t) + g t
		var k := maxf(damp, 0.01)
		var drift := v0 * ((1.0 - exp(-k * t)) / k)
		var pos := drift + Vector3(0.0, -4.9 * t * t, 0.0)
		var sc: float = sh[3]
		var bas := Basis(sh[1] as Vector3, float(sh[2]) * t).scaled(Vector3(sc, sc, sc))
		mm.set_instance_transform(i, Transform3D(bas, pos))


func _recycle_burst(mmi) -> void:
	if not is_instance_valid(mmi):
		return
	(mmi as MultiMeshInstance3D).visible = false
	if _burst_pool.size() < 8:
		_burst_pool.append(mmi)
	else:
		(mmi as Node).queue_free()


func _basis_toward(dir: Vector3) -> Basis:
	# Particle emitter emits along +Y; rotate +Y onto dir
	var d := dir.normalized()
	if d.is_equal_approx(Vector3.UP):
		return Basis.IDENTITY
	if d.is_equal_approx(Vector3.DOWN):
		return Basis(Vector3.RIGHT, PI)
	var axis := Vector3.UP.cross(d).normalized()
	return Basis(axis, Vector3.UP.angle_to(d))


func _scatter_floor_glass(c: Vector3, count: int) -> void:
	if not is_inside_tree():
		return
	var space := get_world_3d().direct_space_state
	if space == null:
		return
	var q := PhysicsRayQueryParameters3D.create(c + Vector3(0.0, 0.05, 0.0), c + Vector3(0.0, -4.0, 0.0), 1)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return
	var floor_p: Vector3 = hit["position"]
	var n: Vector3 = hit["normal"]
	if n.y < 0.7:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _shard_mesh
	mm.instance_count = count
	var spread := clampf((c.y - floor_p.y) * 0.35 + 0.18, 0.18, 0.75)
	for i in range(count):
		var a := randf() * TAU
		var r := sqrt(randf()) * spread
		var s := randf_range(0.6, 1.8)
		var b := Basis(Vector3.UP, randf() * TAU).scaled(Vector3(s, 1.0, s * randf_range(0.6, 1.4)))
		mm.set_instance_transform(i, Transform3D(b, Vector3(cos(a) * r, 0.003, sin(a) * r)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 22.0
	mmi.top_level = true
	add_child(mmi)
	mmi.global_position = floor_p
	_debris.append(mmi)


func _play_at(stream: AudioStream, pos: Vector3, pitch: float, vol_db: float) -> void:
	if stream == null or not is_inside_tree():
		return
	var ap := AudioStreamPlayer3D.new()
	ap.stream = stream
	ap.unit_size = 6.0
	ap.max_distance = 42.0
	ap.volume_db = vol_db
	ap.pitch_scale = pitch
	ap.attenuation_filter_cutoff_hz = 9000.0
	add_child(ap)
	ap.global_position = pos
	ap.finished.connect(ap.queue_free)
	ap.play()


# ---------------------------------------------------------------------------------------------------------------------
# Fluorescent stutter + run reset
# ---------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if is_broken:
		set_process(false)
		return
	if not _captured:
		return
	if is_capture_frozen() and _flick_burst <= 0.0:
		return
	_flick_timer -= delta
	if _flick_burst > 0.0:
		_flick_burst -= delta
		if randf() < delta * 22.0:
			_flick_dim = not _flick_dim
		if _flick_burst <= 0.0:
			_flick_dim = false
	elif _flick_timer <= 0.0:
		_flick_timer = randf_range(3.0, 9.0)
		_flick_burst = randf_range(0.25, 0.9)
	var k := 0.14 if _flick_dim else 1.0
	for i in range(linked_lights.size()):
		var l := linked_lights[i]
		if is_instance_valid(l) and i < _light_base.size():
			l.light_energy = _light_base[i] * k
	for i in range(glow_mats.size()):
		if glow_mats[i] and i < _glow_base.size():
			glow_mats[i].emission_energy_multiplier = _glow_base[i] * (0.08 if _flick_dim else 1.0)
	if not flicker and _flick_burst <= 0.0:
		set_process(false)


## Power surge stutter (generator restart): every light-bearing prop crackles for a moment.
func surge_flicker(dur: float) -> void:
	if is_broken or linked_lights.is_empty():
		return
	_flick_burst = maxf(_flick_burst, dur)
	set_process(true)


func reset_prop() -> void:
	for d in _debris:
		if is_instance_valid(d):
			d.queue_free()
	_debris.clear()
	if _fall_body and is_instance_valid(_fall_body):
		if visual and is_instance_valid(visual) and visual.get_parent() == _fall_body:
			visual.reparent(self, false)
		_fall_body.queue_free()
	_fall_body = null
	if visual and is_instance_valid(visual):
		visual.transform = _visual_rest
		visual.visible = true
	for n in hide_on_break:
		if is_instance_valid(n):
			n.visible = true
	for n in reveal_on_break:
		if is_instance_valid(n):
			n.visible = false
	for i in range(linked_lights.size()):
		var l := linked_lights[i]
		if is_instance_valid(l) and i < _light_base.size():
			l.visible = true
			l.light_energy = _light_base[i]
	for i in range(glow_mats.size()):
		if glow_mats[i] and i < _glow_base.size():
			glow_mats[i].emission_energy_multiplier = _glow_base[i]
	is_broken = false
	hp = max_hp
	collision_layer = _col_layer
	_flick_burst = 0.0
	_flick_dim = false
	set_process(flicker)


# =====================================================================================================================
# SwingingLight: a hanging fixture on a damped spherical pendulum. Grenade blasts and stray rounds set it swinging and
# its child lights sweep the room with it.
# =====================================================================================================================

class SwingingLight extends Node3D:
	## Pivot (this node) sits at the ceiling anchor; the fixture hangs `length` metres below it.
	var length: float = 1.8
	var damping: float = 0.42
	var max_angle: float = 0.62
	var hit_radius: float = 0.55
	var idle_sway: float = 0.02
	var angle: Vector2 = Vector2.ZERO      # x: tilt about X (fixture toward -Z), y: tilt about Z (fixture toward +X)
	var ang_vel: Vector2 = Vector2.ZERO
	var _t: float = 0.0

	func _ready() -> void:
		add_to_group("swinging_lights")
		_t = randf() * 10.0

	func fixture_global() -> Vector3:
		return global_transform * Vector3(0.0, -length, 0.0)

	func _physics_process(delta: float) -> void:
		if DestructibleProp.is_capture_frozen() and ang_vel.length_squared() < 0.0001:
			return
		_t += delta
		var w2 := 9.8 / maxf(length, 0.2)
		var acc := Vector2(-w2 * sin(angle.x), -w2 * sin(angle.y)) - ang_vel * damping
		acc += Vector2(sin(_t * 0.71), cos(_t * 0.53)) * idle_sway
		ang_vel += acc * delta
		angle += ang_vel * delta
		if absf(angle.x) > max_angle:
			angle.x = signf(angle.x) * max_angle
			ang_vel.x *= -0.35
		if absf(angle.y) > max_angle:
			angle.y = signf(angle.y) * max_angle
			ang_vel.y *= -0.35
		rotation = Vector3(angle.x, 0.0, angle.y)

	func _kick(world_push: Vector3) -> void:
		var parent_basis := (get_parent() as Node3D).global_basis if get_parent() is Node3D else Basis.IDENTITY
		var lp := parent_basis.inverse() * world_push
		ang_vel.x += -lp.z / maxf(length, 0.2)
		ang_vel.y += lp.x / maxf(length, 0.2)

	func apply_blast(blast_pos: Vector3, radius: float, _dmg: float = 0.0) -> void:
		var c := fixture_global()
		var reach := maxf(radius, 0.5) * 1.6
		var d := c.distance_to(blast_pos)
		if d > reach:
			return
		var f := clampf(1.0 - d / reach, 0.0, 1.0)
		var push := c - blast_pos
		push.y = 0.0
		if push.length_squared() < 0.0001:
			push = Vector3(randf() - 0.5, 0.0, randf() - 0.5)
		_kick(push.normalized() * (0.6 + 2.6 * f))

	## Bullets: called by the fixture's hit body (confirmed hit) or by anyone with a ray that may pass nearby.
	func apply_bullet_impulse(hit_pos: Vector3, dir: Vector3, strength: float = 1.0, confirmed: bool = false) -> void:
		if dir.length_squared() < 0.0001:
			return
		var nd := dir.normalized()
		if not confirmed:
			var c := fixture_global()
			var a := hit_pos - nd * 80.0
			var seg := hit_pos - a
			var u := clampf((c - a).dot(seg) / seg.length_squared(), 0.0, 1.0)
			if (a + seg * u).distance_to(c) > hit_radius:
				return
		var push := nd
		push.y = 0.0
		var k := 0.75 * clampf(strength, 0.1, 2.5)
		_kick(push.normalized() * k if push.length_squared() > 0.0001 else Vector3(0.3 * k, 0.0, 0.0))

	## Adds a layer-1 collider around the fixture so rounds physically hit it; it forwards impulses to the pendulum.
	func add_hit_body(size: Vector3, center_local: Vector3) -> void:
		var hb := SwingHitBody.new()
		hb.swing = self
		hb.collision_layer = 1
		hb.collision_mask = 0
		hb.set_meta(&"surface", "metal")
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		hb.add_child(cs)
		hb.position = center_local
		add_child(hb)

	func reset_swing() -> void:
		angle = Vector2.ZERO
		ang_vel = Vector2.ZERO
		rotation = Vector3.ZERO


class SwingHitBody extends StaticBody3D:
	var swing: Node = null

	func apply_bullet_impulse(hit_pos: Vector3, dir: Vector3, strength: float = 1.0) -> void:
		if swing and is_instance_valid(swing):
			swing.apply_bullet_impulse(hit_pos, dir, strength, true)


# =====================================================================================================================
# StripCurtain: hanging translucent PVC quarantine strips. No collision at all; bodies passing through push the strips
# aside on a damped spring so players and zombies walk straight through.
# =====================================================================================================================

class StripCurtain extends Node3D:
	var strips: Array[Node3D] = []
	var strip_height: float = 2.9
	var _ang: PackedFloat32Array = PackedFloat32Array()
	var _vel: PackedFloat32Array = PackedFloat32Array()
	var _xs: PackedFloat32Array = PackedFloat32Array()

	func finalize() -> void:
		_ang.resize(strips.size())
		_vel.resize(strips.size())
		_xs.resize(strips.size())
		for i in range(strips.size()):
			_ang[i] = 0.0
			_vel[i] = 0.0
			_xs[i] = strips[i].position.x

	func _movers() -> Array[CharacterBody3D]:
		var out: Array[CharacterBody3D] = []
		var gm := DestructibleProp.game_manager
		if gm and is_instance_valid(gm) and gm.get("player") != null:
			var p = gm.get("player")
			if p is CharacterBody3D:
				out.append(p)
		for z in ZombieAI._all_zombies:
			if is_instance_valid(z) and not z.dead:
				out.append(z)
		return out

	func _physics_process(delta: float) -> void:
		if strips.is_empty() or not is_visible_in_tree():
			return
		var inv := global_transform.affine_inverse()
		var inv_b := global_basis.inverse()
		for m in _movers():
			var lp := inv * (m.global_position + Vector3(0.0, 0.9, 0.0))
			if absf(lp.z) > 0.6 or lp.y < -strip_height - 0.3 or lp.y > 0.4:
				continue
			var lv := inv_b * m.velocity
			var push_dir := signf(lv.z) if absf(lv.z) > 0.05 else signf(lp.z)
			for i in range(strips.size()):
				if absf(lp.x - _xs[i]) < 0.34:
					_vel[i] += (-push_dir * 1.25 - _ang[i]) * 14.0 * delta
		for i in range(strips.size()):
			_vel[i] += (-_ang[i] * 22.0 - _vel[i] * 3.2) * delta
			_ang[i] = clampf(_ang[i] + _vel[i] * delta, -1.35, 1.35)
			strips[i].rotation.x = _ang[i]


# =====================================================================================================================
# Flicker: cheap firelight / flare / furnace modulation for a set of lights and emissive materials.
# =====================================================================================================================

class Flicker extends Node:
	var lights: Array[Light3D] = []
	var mats: Array[BaseMaterial3D] = []
	var amount: float = 0.25
	var speed: float = 8.0
	var _base_l: PackedFloat32Array = PackedFloat32Array()
	var _base_m: PackedFloat32Array = PackedFloat32Array()
	var _t: float = 0.0
	var _ready_done: bool = false

	func _capture() -> void:
		_ready_done = true
		_base_l.resize(lights.size())
		for i in range(lights.size()):
			_base_l[i] = lights[i].light_energy if is_instance_valid(lights[i]) else 0.0
		_base_m.resize(mats.size())
		for i in range(mats.size()):
			_base_m[i] = mats[i].emission_energy_multiplier if mats[i] else 0.0

	func _ready() -> void:
		_t = randf() * 20.0
		call_deferred("_capture")

	func _process(delta: float) -> void:
		if not _ready_done or DestructibleProp.is_capture_frozen():
			return
		var any_vis := lights.is_empty()
		for l in lights:
			if is_instance_valid(l) and l.is_visible_in_tree():
				any_vis = true
				break
		if not any_vis:
			return
		_t += delta * speed
		var n := 0.5 + 0.5 * sin(_t) * sin(_t * 1.73 + 1.3) + 0.15 * sin(_t * 4.1)
		var k := clampf(1.0 - amount * n, 0.05, 1.3)
		for i in range(lights.size()):
			if is_instance_valid(lights[i]) and lights[i].visible:
				lights[i].light_energy = _base_l[i] * k
		for i in range(mats.size()):
			if mats[i]:
				mats[i].emission_energy_multiplier = _base_m[i] * k


# =====================================================================================================================
# LazySweep: a hovering searchlight that wanders slowly around its aim point (evac chopper light on the LZ).
# =====================================================================================================================

class LazySweep extends Node3D:
	var wander: float = 0.10
	var bob: float = 0.35
	var _t: float = 0.0
	var _rest: Vector3 = Vector3.ZERO

	func _ready() -> void:
		_rest = position

	func _process(delta: float) -> void:
		if not is_visible_in_tree() or DestructibleProp.is_capture_frozen():
			return
		_t += delta
		rotation = Vector3(sin(_t * 0.37) * wander, _t * 0.05, cos(_t * 0.29) * wander)
		position = _rest + Vector3(sin(_t * 0.21) * 1.2, sin(_t * 0.9) * bob, cos(_t * 0.17) * 1.0)
