extends StaticBody3D
class_name DestructibleProp
## Breakable world clutter: shootable lamps, wooden crates / chairs, glass bottles / jars, wall frames, ceramic planters,
## dented metal canisters and pressurised barrels.
##
## Layer 1 so bullets, melee sweeps and grenade queries reach it with no special casing. The weapon code calls
##     take_prop_damage(dmg, hit_pos, hit_dir, kind)   for bullets / melee / arrows
##     apply_blast(blast_pos, radius, dmg)             for grenades / explosions
## Debris is choreographed by material class: wood splinters follow the blow out of the far side with a few kicking back
## off the struck face, glass leaves in an exit lobe with a back-spray, planters shed curved ceramic plates and soil,
## cardboard sheds flapping panels, metal dents, sparks and vents. Physics splinters settle into frozen bodies; chips and
## shards are CPU-animated MultiMesh bursts (pooled, WebGL2-safe) that land on whatever is below them and stay there as
## one mesh. A global debris cap (lower on the web build) frees the oldest pieces, so a long fight never piles up nodes.
## Lamps die with a filament pop and a sputter of sparks; failing ballasts stutter on authored patterns (Ballast).

signal broken(prop: DestructibleProp)

const HP_BY_TYPE := {"lamp": 15.0, "crate": 45.0, "bottle": 8.0, "frame": 20.0, "glass": 14.0, "furniture": 35.0, "planter": 25.0,
		"canister": 30.0, "barrel": 60.0}
const SURFACE_BY_TYPE := {"lamp": "metal", "crate": "wood", "bottle": "tile", "frame": "wood", "glass": "tile", "furniture": "wood",
		"planter": "tile", "canister": "metal", "barrel": "metal"}
## Live debris pieces (physics splinters and landed shard meshes) across every prop: past the cap the oldest are freed.
const DEBRIS_CAP := 110
const DEBRIS_CAP_WEB := 36
const BURST_POOL_MAX := 10
## Barrel: seconds of hissing between the puncture and the detonation (a blast or a charge cuts it short).
const BARREL_FUSE := 1.15
const BARREL_FUSE_SHORT := 0.32
const BARREL_RADIUS := 6.5
# Burst piece layout (CPU MultiMesh bursts): see _piece()
const P_V0 := 0
const P_AXIS := 1
const P_SPIN := 2
const P_SCALE := 3
const P_DAMP := 4
const P_START := 5
const P_LAND_T := 6
const P_LAND_XF := 7
const P_SKID := 8
const P_FLOOR := 9
const P_REST_H := 10
const P_SKID_K := 11
const P_BASE := 12

## Set by GameManager so broken crates can pay out salvage and drops.
static var game_manager: Node = null
static var _sfx_glass: AudioStream = null
static var _sfx_heavy: AudioStream = null
static var _sfx_wood: AudioStream = null
static var _sfx_metal: AudioStream = null
static var _sfx_clank: AudioStream = null
static var _sfx_hiss: AudioStream = null
static var _sfx_crackle: AudioStream = null
static var _sfx_thud: AudioStream = null
static var _sfx_boom: AudioStream = null
## Jagged glass shard (floor scatter, bursts, warmup). A Mesh with its own surface material.
static var _shard_mesh: Mesh = null
static var _shard_mat: StandardMaterial3D = null
static var _amber_shard_mat: StandardMaterial3D = null
static var _pane_shard_mat: StandardMaterial3D = null
## Kept for scripts that still emit GPU shard particles; the props themselves animate shards on the CPU.
static var _shard_pm: ParticleProcessMaterial = null
# Bursts are CPU-animated MultiMesh pieces (recycled) on every renderer: on WebGL2 the first GPUParticles3D links a
# transform-feedback process program (~1.3-1.5 s on ANGLE), and only the CPU path can land pieces on the floor.
static var _burst_pool: Array[MultiMeshInstance3D] = []
static var _splinter_meshes: Array[ArrayMesh] = []
static var _chunk_meshes: Array[ArrayMesh] = []
static var _wood_mat: StandardMaterial3D = null
static var _soil_mat: StandardMaterial3D = null
static var _metal_mat: StandardMaterial3D = null
static var _live_debris: Array = []
static var _debris_adds := 0
static var _last_clank_ms := 0
static var _last_flash_ms := 0


## Called by GameManager as its scene leaves the tree. Statics survive reload_current_scene(), so nothing in them may
## keep pointing into the old scene (a freed instance popped from a typed pool is a script error).
static func release_scene_state(scene_root: Node) -> void:
	if not is_instance_valid(game_manager) or game_manager == scene_root:
		game_manager = null
	for i in range(_burst_pool.size() - 1, -1, -1):
		var shards: Variant = _burst_pool[i]
		if not is_instance_valid(shards) or (scene_root != null and scene_root.is_ancestor_of(shards)):
			_burst_pool.remove_at(i)
	for j in range(_live_debris.size() - 1, -1, -1):
		var d: Variant = _live_debris[j]
		if not is_instance_valid(d) or (scene_root != null and scene_root.is_ancestor_of(d)):
			_live_debris.remove_at(j)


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
## Fluorescent stutter (morgue tubes): the ballast fails now and then on its own.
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
var _ballast: Ballast = null
var _last_hit_pos := Vector3.ZERO
# visual-only hit reaction (a damped spring on the visual root; the collider never moves)
var _jolting := false
var _jolt_off := Vector3.ZERO
var _jolt_vel := Vector3.ZERO
var _jolt_rot := Vector3.ZERO
var _jolt_rot_vel := Vector3.ZERO
var _dent := Basis.IDENTITY
var _sputter_tw: Tween = null
var _bursts: Array = [] # [Tween, MultiMeshInstance3D] in flight
# barrel fuse
var _fuse_t := -1.0
var _fuse_len := BARREL_FUSE
var _vent_local := Vector3.UP
var _vent_dir_local := Vector3.UP
var _vent_tick := 0.0
var _hiss: AudioStreamPlayer3D = null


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


static func _load_sfx(path: String) -> AudioStream:
	return load(path) as AudioStream if ResourceLoader.exists(path) else null


static func _ensure_shared() -> void:
	if _sfx_glass == null:
		_sfx_glass = _load_sfx("res://assets/audio/glass_shatter.wav")
	if _sfx_heavy == null:
		_sfx_heavy = _load_sfx("res://assets/audio/prop_smash_heavy.wav")
	if _sfx_wood == null:
		_sfx_wood = _load_sfx("res://assets/audio/wood_splinter.wav")
	if _sfx_metal == null:
		_sfx_metal = _load_sfx("res://assets/audio/grenade_bounce_metal.wav")
	if _sfx_clank == null:
		_sfx_clank = _load_sfx("res://assets/audio/armor_clank.wav")
	if _sfx_hiss == null:
		_sfx_hiss = _load_sfx("res://assets/audio/siege_vent.wav")
	if _sfx_crackle == null:
		_sfx_crackle = _load_sfx("res://assets/audio/shock_arc_loop.wav")
	if _sfx_thud == null:
		_sfx_thud = _load_sfx("res://assets/audio/melee_kick_thud.wav")
	if _sfx_boom == null:
		_sfx_boom = _load_sfx("res://assets/audio/frag_explode.wav")
	if _shard_mesh == null:
		_shard_mat = StandardMaterial3D.new()
		_shard_mat.albedo_color = Color(0.80, 0.86, 0.88, 0.55)
		_shard_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shard_mat.roughness = 0.04
		_shard_mat.metallic_specular = 0.9
		_shard_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		# same feature set as the clear shard: amber bottle glass never links another shader
		_amber_shard_mat = _shard_mat.duplicate() as StandardMaterial3D
		_amber_shard_mat.albedo_color = Color(0.62, 0.36, 0.12, 0.62)
		# a pane's pieces are thin sheet glass: mostly see-through, catching the light at their faces (the pale bottle
		# shard under the weapon light read as flakes of white paper)
		_pane_shard_mat = _shard_mat.duplicate() as StandardMaterial3D
		_pane_shard_mat.albedo_color = Color(0.25, 0.28, 0.29, 0.4)
		_pane_shard_mat.metallic_specular = 1.0
		_shard_mesh = _build_shard_mesh(_shard_mat)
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
	if _splinter_meshes.is_empty():
		for s: int in [11, 23, 37, 51]:
			_splinter_meshes.append(_build_splinter_mesh(s))
		for s2: int in [5, 17]:
			_chunk_meshes.append(_build_chunk_mesh(s2))
		_wood_mat = StandardMaterial3D.new()
		_wood_mat.albedo_color = Color(0.46, 0.34, 0.22)
		_wood_mat.roughness = 0.82
		_soil_mat = StandardMaterial3D.new()
		_soil_mat.albedo_color = Color(0.15, 0.105, 0.07)
		_soil_mat.roughness = 0.97
		_metal_mat = StandardMaterial3D.new()
		_metal_mat.albedo_color = Color(0.30, 0.31, 0.32)
		_metal_mat.metallic = 0.82
		_metal_mat.roughness = 0.42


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
	mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	parent.add_child(mmi)
	mmi.global_position = at
	return mmi


func center_global() -> Vector3:
	return global_transform * fx_center


## True while automated verification is capturing deterministic frames: ambient animation holds still.
static func is_capture_frozen() -> bool:
	return game_manager != null and is_instance_valid(game_manager) and bool(game_manager.get("deterministic_mode"))


static func _player_node() -> Node3D:
	if game_manager != null and is_instance_valid(game_manager):
		var p: Variant = game_manager.get("player")
		if p is Node3D and is_instance_valid(p):
			return p as Node3D
	return null


# ---------------------------------------------------------------------------------------------------------------------
# Damage contract
# ---------------------------------------------------------------------------------------------------------------------

func take_prop_damage(dmg: float, hit_pos: Vector3, hit_dir: Vector3, kind: String = "bullet") -> void:
	if is_broken or dmg <= 0.0:
		return
	if not _captured:
		_capture_base()
	_last_hit_pos = hit_pos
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


func _on_partial_hit(hit_pos: Vector3, hit_dir: Vector3) -> void:
	# Frames knock askew on their nail; lamps stutter and rock; crates and furniture jolt; metal dents, sparks and clanks
	match prop_type:
		"frame":
			if visual and is_instance_valid(visual):
				var local_dir := global_basis.inverse() * hit_dir
				visual.rotation.z += clampf(local_dir.x * 0.18 + randf_range(-0.06, 0.06), -0.2, 0.2)
		"lamp":
			if not linked_lights.is_empty():
				_flick_burst = maxf(_flick_burst, 0.25)
				_get_ballast().play("hit")
				set_process(true)
			_jolt(hit_dir, 0.005, 0.05)
		"crate", "furniture":
			_jolt(hit_dir, 0.010, 0.035)
		"bottle", "planter":
			_jolt(hit_dir, 0.004, 0.07)
		"canister":
			_metal_hit(hit_pos, hit_dir, false)
		"barrel":
			_metal_hit(hit_pos, hit_dir, true)


# ---------------------------------------------------------------------------------------------------------------------
# Break behaviours
# ---------------------------------------------------------------------------------------------------------------------

func _break(hit_pos: Vector3, hit_dir: Vector3, kind: String) -> void:
	is_broken = true
	hp = 0.0
	collision_layer = 0
	if not _captured:
		_capture_base()
	if _jolting:
		_settle_jolt()
	_last_hit_pos = hit_pos if hit_pos != Vector3.ZERO else center_global()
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
		"canister":
			_break_canister(_last_hit_pos, dir, kind)
		"barrel":
			_start_barrel_fuse(_last_hit_pos, dir, kind)
		_:
			if visual:
				visual.visible = false
	emit_signal("broken", self)
	if game_manager and is_instance_valid(game_manager) and game_manager.has_method("on_prop_broken"):
		game_manager.on_prop_broken(self, hit_pos if hit_pos != Vector3.ZERO else center_global())


func _any_lit() -> bool:
	for l in linked_lights:
		if is_instance_valid(l) and l.light_energy > 0.01:
			return true
	for m in glow_mats:
		if m and m.emission_energy_multiplier > 0.01:
			return true
	return false


func _break_lamp(dir: Vector3) -> void:
	var c := center_global()
	var was_lit := _any_lit()
	for n in hide_on_break:
		if is_instance_valid(n):
			n.visible = false
	for n in reveal_on_break:
		if is_instance_valid(n):
			n.visible = true
	_play_at(_sfx_glass, c, randf_range(1.05, 1.22), -3.0)
	var web := OS.has_feature("web")
	_glass_spray(c, dir, "bullet", 8 if web else 20, 1)
	var vfx := VFXManager.instance
	if vfx:
		vfx.spawn_parry_sparks(c, (Vector3.DOWN + dir * 0.4).normalized())
		vfx.spawn_tinted_mist(c, Vector3.UP, Color(0.22, 0.22, 0.24, 0.42), 0.35)
	_kill_sputter()
	var tw := create_tween()
	_sputter_tw = tw
	if not was_lit:
		# a dead lamp just bursts
		tw.tween_interval(0.07)
		tw.tween_callback(_kill_lights)
		return
	# Filament overload: a bright pop, the arc gutters, catches once more and the corner goes dark (all inside ~0.1 s),
	# then the live socket sputters a few times
	for l in linked_lights:
		if is_instance_valid(l):
			l.light_energy = l.light_energy * 2.4 + 0.6
	for m in glow_mats:
		if m:
			m.emission_energy_multiplier *= 2.0
	_spark_flash(c, 6.0, 0.09)
	tw.tween_interval(0.035)
	tw.tween_callback(_scale_lights.bind(0.16))
	tw.tween_interval(0.03)
	tw.tween_callback(_scale_lights.bind(1.7))
	tw.tween_interval(0.025)
	tw.tween_callback(_kill_lights)
	for k in randi_range(2, 4):
		tw.tween_interval(randf_range(0.12, 0.42) * (1.0 + 0.35 * float(k)))
		tw.tween_callback(_sputter_spark.bind(k))


func _scale_lights(k: float) -> void:
	for i in range(linked_lights.size()):
		var l := linked_lights[i]
		if is_instance_valid(l) and i < _light_base.size():
			l.light_energy = _light_base[i] * k
	for i in range(glow_mats.size()):
		if glow_mats[i] and i < _glow_base.size():
			glow_mats[i].emission_energy_multiplier = _glow_base[i] * k


## One gasp of the dying socket: a fan of sparks, a short crackle and (Forward+) a blue-white arc flash.
func _sputter_spark(k: int) -> void:
	if not is_broken or not is_inside_tree():
		return
	var c := center_global()
	var vfx := VFXManager.instance
	if vfx:
		var fan := (Vector3.DOWN + Vector3(randf_range(-0.6, 0.6), 0.0, randf_range(-0.6, 0.6))).normalized()
		vfx.spawn_parry_sparks(c + Vector3(randf_range(-0.04, 0.04), -0.02, randf_range(-0.04, 0.04)), fan)
	_play_for(_sfx_crackle, c, randf_range(1.45, 1.85), -15.0 - 2.5 * float(k), randf_range(0.07, 0.15))
	_spark_flash(c, 2.6 / (1.0 + 0.5 * float(k)), 0.06, Color(0.72, 0.84, 1.0))


func _kill_sputter() -> void:
	if _sputter_tw != null and _sputter_tw.is_valid():
		_sputter_tw.kill()
	_sputter_tw = null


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


func _is_cardboard() -> bool:
	return visual != null and is_instance_valid(visual) and _named_like(visual, "cardboard", 3)


static func _named_like(n: Node, key: String, depth: int) -> bool:
	if key in str(n.name).to_lower():
		return true
	if depth <= 0:
		return false
	for ch in n.get_children():
		if _named_like(ch, key, depth - 1):
			return true
	return false


func _break_crate(dir: Vector3, kind: String) -> void:
	var c := center_global()
	if debris_mat == null and visual:
		debris_mat = _first_surface_material(visual)
	var card := _is_cardboard()
	if visual:
		visual.visible = false
	var vfx := VFXManager.instance
	var is_web := OS.has_feature("web")
	var force := 1.8 if kind in ["blast", "charge"] else 1.0
	if card:
		# Cardboard: a dull burst, panels that flap down instead of flying, a puff of fibre dust
		_play_at(_sfx_thud if _sfx_thud else _sfx_wood, c, randf_range(1.05, 1.2), -4.0)
		_play_at(_sfx_wood, c, randf_range(1.45, 1.6), -13.0)
		if vfx:
			vfx.spawn_tinted_mist(c, Vector3.UP, Color(0.58, 0.50, 0.40, 0.42), 0.6)
		var nf := randi_range(4, 5) if is_web else randi_range(5, 7)
		for i in range(nf):
			_spawn_flap(c, dir, force, i)
		_chip_burst(c, dir, 5 if is_web else 12, true, force)
		return
	_play_at(_sfx_wood, c, randf_range(0.92, 1.08), -1.0)
	if vfx:
		vfx.spawn_tinted_mist(c, Vector3.UP, Color(0.60, 0.50, 0.38, 0.55), 0.9)
		vfx.spawn_tinted_mist(c + Vector3(0.0, -0.15, 0.0), (dir + Vector3.UP).normalized(), Color(0.52, 0.46, 0.38, 0.45), 0.6)
	var count := randi_range(5, 6) if is_web else randi_range(6, 9)
	for i in range(count):
		_spawn_splinter(c, dir, force, i)
	_chip_burst(c, dir, 8 if is_web else 20, false, force)


func _break_bottle(dir: Vector3, kind: String) -> void:
	if prop_type == "planter":
		_break_planter(dir, kind)
		return
	var c := center_global()
	if visual:
		visual.visible = false
	var web := OS.has_feature("web")
	if prop_type == "glass":
		_play_at(_sfx_glass, c, randf_range(0.92, 1.06), -1.0)
		var pane := _pane_area()
		var area: Vector2 = pane[0]
		if area != Vector2.ZERO:
			var m2 := area.x * area.y
			var n := clampi(int(m2 * (8.0 if web else 22.0)), 10 if web else 24, 26 if web else 72)
			_glass_spray(c, dir, kind, n, 3 if web else 8, area, pane[1])
		else:
			_glass_spray(c, dir, kind, 12 if web else 30, 2 if web else 3)
	else:
		_play_at(_sfx_glass, c, randf_range(1.22, 1.42), -4.0)
		# jars are clear, the spirit bottles amber
		var amber := liquid_tint.a > 0.01 and liquid_tint.g < 0.4
		_glass_spray(c, dir, kind, 12 if web else 30, 2 if web else 3, Vector2.ZERO, Basis.IDENTITY, _amber_shard_mat if amber else null)
	var vfx := VFXManager.instance
	if vfx and liquid_tint.a > 0.01:
		vfx.spawn_tinted_mist(c, (Vector3.UP - dir * 0.4).normalized(), liquid_tint, 0.7)


## Ceramic planter: curved plates of glazed pot, a slump of soil clods and a dark soil cloud.
func _break_planter(dir: Vector3, kind: String) -> void:
	var c := center_global()
	var mat: Material = debris_mat
	if mat == null and visual:
		mat = _first_surface_material(visual)
	if visual:
		visual.visible = false
	_play_at(_sfx_heavy, c, randf_range(1.12, 1.25), -3.0)
	_play_at(_sfx_glass, c, randf_range(0.62, 0.72), -11.0)
	var vfx := VFXManager.instance
	if vfx:
		vfx.spawn_tinted_mist(c, Vector3.UP, Color(0.28, 0.22, 0.16, 0.62), 0.9)
		vfx.spawn_tinted_mist(c + Vector3(0.0, -0.2, 0.0), (dir + Vector3.UP).normalized(), Color(0.55, 0.52, 0.48, 0.4), 0.5)
	var web := OS.has_feature("web")
	var force := 1.6 if kind in ["blast", "charge"] else 1.0
	var d := _flat_dir(dir)
	for i in range(4 if web else 7):
		var ang := TAU * float(i) / 7.0 + randf_range(-0.35, 0.35)
		var radial := Vector3(cos(ang), 0.0, sin(ang))
		var vel := (radial * randf_range(0.8, 2.0) + d * randf_range(0.5, 1.5) + Vector3.UP * randf_range(0.9, 2.2)) * force
		var size := Vector3(randf_range(0.07, 0.15), randf_range(0.012, 0.018), randf_range(0.06, 0.13))
		_spawn_piece_body(c + radial * randf_range(0.08, 0.25) + Vector3(0.0, randf_range(-0.2, 0.15), 0.0), vel, size,
				_splinter_meshes[(i + 1) % _splinter_meshes.size()], mat, 0.3, 0.2, 0.4, randf_range(4.0, 5.5))
	var pieces: Array = []
	for i in range(6 if web else 16):
		var v := _basis_toward((d * 0.6 + Vector3.UP).normalized()) * _cone(65.0) * randf_range(0.8, 2.6) * force
		var s := randf_range(0.025, 0.06)
		pieces.append(_piece(v, Vector3(s, s * randf_range(0.6, 0.9), s * randf_range(0.8, 1.2)), randf_range(0.6, 1.4),
				Vector3(randf_range(-0.15, 0.15), randf_range(0.0, 0.2), randf_range(-0.15, 0.15)), s * 0.3, 0.02, 240.0))
	_launch_burst(c, _chunk_meshes[0], _soil_mat, pieces, 1.3, true, d)


func _break_frame(dir: Vector3, kind: String) -> void:
	var c := center_global()
	_play_at(_sfx_wood, c, randf_range(1.12, 1.28), -5.0)
	_play_at(_sfx_glass, c, randf_range(1.35, 1.55), -12.0)
	# the glazing goes first: a small spray off the face of the picture
	var away := (global_basis * wall_normal).normalized()
	_glass_spray(c + away * 0.02, (away + dir * 0.5).normalized(), "bullet", 4 if OS.has_feature("web") else 10, 0)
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
	body.reset_physics_interpolation()
	var push := away * (0.9 if kind != "blast" else 2.4) + dir * 0.8 + Vector3.UP * 0.4
	body.linear_velocity = push
	body.angular_velocity = Vector3(randf_range(-2.5, 2.5), randf_range(-1.0, 1.0), randf_range(-3.0, 3.0))
	_fall_body = body
	_settle_later(body, 4.0)
	var vfx := VFXManager.instance
	if vfx:
		vfx.spawn_tinted_mist(c, away, Color(0.70, 0.66, 0.60, 0.40), 0.5)


# ---------------------------------------------------------------------------------------------------------------------
# Metal: dents, sparks, canisters that vent and tumble, barrels that hiss and blow
# ---------------------------------------------------------------------------------------------------------------------

func _metal_hit(hit_pos: Vector3, hit_dir: Vector3, pressurised: bool) -> void:
	_jolt(hit_dir, 0.007 if pressurised else 0.016, 0.025 if pressurised else 0.09)
	_add_dent(hit_dir, 0.012 if pressurised else 0.02)
	var now := Time.get_ticks_msec()
	if now - _last_clank_ms > 90:
		_last_clank_ms = now
		if pressurised:
			_play_at(_sfx_clank, hit_pos, randf_range(0.78, 0.9), -5.0)
		else:
			_play_at(_sfx_metal, hit_pos, randf_range(1.1, 1.3), -6.0)
	var vfx := VFXManager.instance
	if vfx:
		vfx.spawn_parry_sparks(hit_pos, (-hit_dir + Vector3.UP * 0.3).normalized())
	_spark_flash(hit_pos, 1.6, 0.05)
	if pressurised and hp < max_hp * 0.6:
		# a holed drum spits gas through the puncture
		_vent_puff(hit_pos, -hit_dir, 0.5)
		_play_at(_sfx_hiss, hit_pos, randf_range(1.5, 1.7), -12.0)


## Permanent: each blow squashes the shell a little along the line of the hit (visual only, capped).
func _add_dent(hit_dir: Vector3, amount: float) -> void:
	if visual == null or not is_instance_valid(visual):
		return
	var a := (global_basis.inverse() * hit_dir)
	if a.length_squared() < 0.0001:
		return
	a = a.normalized()
	var d := amount
	var squash := Basis(Vector3(1.0, 0.0, 0.0) - a * d * a.x, Vector3(0.0, 1.0, 0.0) - a * d * a.y, Vector3(0.0, 0.0, 1.0) - a * d * a.z)
	var next := squash * _dent
	if next.determinant() > 0.9:
		_dent = next
	if not _jolting:
		visual.transform = Transform3D(_dent, Vector3.ZERO) * _visual_rest


func _vent_puff(pos: Vector3, dir: Vector3, amount: float) -> void:
	var vfx := VFXManager.instance
	if vfx:
		vfx.spawn_tinted_mist(pos, dir.normalized() if dir.length_squared() > 0.0001 else Vector3.UP, Color(0.86, 0.88, 0.9, 0.5), amount)


func _break_canister(hit_pos: Vector3, dir: Vector3, _kind: String) -> void:
	var c := center_global()
	var vent_out := (-dir + Vector3.UP * 0.2).normalized()
	_play_at(_sfx_hiss, c, randf_range(1.25, 1.45), -2.0)
	_play_at(_sfx_metal, c, randf_range(0.8, 0.9), -4.0)
	var vfx := VFXManager.instance
	if vfx:
		vfx.spawn_tinted_mist(hit_pos, vent_out, Color(0.85, 0.87, 0.9, 0.55), 0.9)
		vfx.spawn_parry_sparks(hit_pos, vent_out)
	_spark_flash(hit_pos, 2.2, 0.07)
	if visual == null or not is_instance_valid(visual):
		return
	# The punctured canister kicks off its stand and tumbles away from the jet, venting as it goes
	var body := RigidBody3D.new()
	body.name = "VentingCanister"
	body.collision_layer = 0
	body.collision_mask = 1
	body.mass = 1.4
	body.continuous_cd = false
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = (_charge_boxes[0].shape as BoxShape3D).size if not _charge_boxes.is_empty() and _charge_boxes[0].shape is BoxShape3D else Vector3(0.2, 0.4, 0.2)
	cs.shape = bs
	cs.position = fx_center
	body.add_child(cs)
	add_child(body)
	body.global_transform = Transform3D(visual.global_basis.orthonormalized(), visual.global_position)
	visual.reparent(body, true)
	body.reset_physics_interpolation()
	body.linear_velocity = dir * 1.4 + Vector3.UP * 2.0
	body.angular_velocity = Vector3(randf_range(-7.0, 7.0), randf_range(-4.0, 4.0), randf_range(-7.0, 7.0))
	_fall_body = body
	_settle_later(body, 3.5)
	var tw := create_tween()
	for i in range(5):
		tw.tween_interval(0.13)
		tw.tween_callback(_canister_jet.bind(body, i))


func _canister_jet(body, i: int) -> void:
	if not is_instance_valid(body) or not is_broken:
		return
	var b := body as RigidBody3D
	_vent_puff(b.global_position + Vector3.UP * 0.1, Vector3.UP + Vector3(randf_range(-0.6, 0.6), 0.0, randf_range(-0.6, 0.6)), 0.55 - 0.08 * float(i))
	b.apply_central_impulse(Vector3(randf_range(-0.6, 0.6), 0.5, randf_range(-0.6, 0.6)) * (1.0 - 0.15 * float(i)))


func _start_barrel_fuse(hit_pos: Vector3, dir: Vector3, kind: String) -> void:
	_fuse_len = BARREL_FUSE_SHORT if kind in ["blast", "charge"] else BARREL_FUSE
	_fuse_t = 0.0
	_vent_tick = 0.0
	_vent_local = to_local(hit_pos)
	_vent_dir_local = global_basis.inverse() * (-dir)
	_play_at(_sfx_metal, hit_pos, randf_range(0.7, 0.8), -3.0)
	if _sfx_hiss and is_inside_tree():
		_hiss = AudioStreamPlayer3D.new()
		_hiss.stream = PlayerBodycam._make_loop_stream(_sfx_hiss)
		_hiss.unit_size = 6.0
		_hiss.max_distance = 34.0
		_hiss.volume_db = -3.0
		_hiss.pitch_scale = 1.0
		add_child(_hiss)
		_hiss.global_position = hit_pos
		_hiss.play()
	set_process(true)


func _tick_fuse(delta: float) -> void:
	_fuse_t += delta
	var f := clampf(_fuse_t / maxf(_fuse_len, 0.01), 0.0, 1.0)
	if visual and is_instance_valid(visual):
		# the drum shudders harder as the pressure climbs
		var shake := Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0))
		visual.transform = Transform3D(Basis.from_euler(shake * 0.035 * f) * _dent, shake * 0.006 * f) * _visual_rest
	_vent_tick -= delta
	if _vent_tick <= 0.0:
		_vent_tick = lerpf(0.16, 0.05, f)
		_vent_puff(global_transform * _vent_local, global_basis * _vent_dir_local, 0.45 + 0.6 * f)
	if _hiss and is_instance_valid(_hiss):
		_hiss.pitch_scale = lerpf(1.0, 1.65, f)
		_hiss.volume_db = lerpf(-3.0, 2.0, f)
	if _fuse_t >= _fuse_len:
		_fuse_t = -1.0
		_explode_barrel()
		set_process(false)


func _explode_barrel() -> void:
	var c := center_global()
	if _hiss and is_instance_valid(_hiss):
		_hiss.queue_free()
	_hiss = null
	if visual and is_instance_valid(visual):
		visual.visible = false
		visual.transform = _visual_rest
	var p := _player_node()
	if p != null and p.has_method("_detonate_frag"):
		# The player's frag detonation carries the shrapnel, knockdowns, crater, camera shock and the blast broadcast
		# (chain reactions). It would bill self-damage to "YOUR OWN FRAG GRENADE", so the player is shielded for the
		# call and takes the barrel's own hit afterwards.
		var near := p.global_position.distance_to(c) < BARREL_RADIUS and not bool(p.get("dead"))
		var was_god := bool(p.get("god_mode"))
		if near:
			p.set("god_mode", true)
		p.call("_detonate_frag", c)
		if near:
			p.set("god_mode", was_god)
			if p.has_method("take_blast_damage"):
				var dc := (p.global_position + Vector3(0.0, 1.1, 0.0)).distance_to(c)
				p.call("take_blast_damage", lerpf(85.0, 10.0, clampf(dc / BARREL_RADIUS, 0.0, 1.0)), c, "AN EXPLODING BARREL")
	else:
		_play_at(_sfx_boom, c, randf_range(0.88, 0.96), 4.0)
		var vfx := VFXManager.instance
		if vfx:
			vfx.spawn_tinted_mist(c, Vector3.UP, Color(0.18, 0.16, 0.15, 0.7), 1.4)
			vfx.spawn_parry_sparks(c, Vector3.UP)
		if is_inside_tree():
			get_tree().call_group("destructible_props", "apply_blast", c, BARREL_RADIUS, 140.0)
			get_tree().call_group("swinging_lights", "apply_blast", c, BARREL_RADIUS)
	_spark_flash(c, 9.0, 0.14, Color(1.0, 0.62, 0.3))
	var web := OS.has_feature("web")
	var pieces: Array = []
	for i in range(6 if web else 14):
		var v := _cone(80.0) * randf_range(3.0, 7.5)
		var s := randf_range(0.03, 0.08)
		pieces.append(_piece(v, Vector3(s, s * 0.4, s * randf_range(0.8, 1.6)), randf_range(0.3, 0.8), Vector3.ZERO, s * 0.2, 0.05, 900.0))
	_launch_burst(c, _chunk_meshes[1], _metal_mat, pieces, 1.6, true)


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


static func _flat_dir(dir: Vector3) -> Vector3:
	var d := Vector3(dir.x, 0.0, dir.z)
	return d.normalized() if d.length_squared() > 0.0001 else Vector3.FORWARD


## Wood splinters: broken boards leave the faces they were nailed to (lid and sides, lying along the face), thrown on
## along the blow; every fifth kicks back off the struck face. Each tumbles end over end.
func _spawn_splinter(c: Vector3, dir: Vector3, force: float, idx: int) -> void:
	var d := dir.normalized() if dir.length_squared() > 0.0001 else Vector3.UP
	var size := Vector3(randf_range(0.04, 0.09), randf_range(0.014, 0.026), randf_range(0.2, 0.5))
	var mesh := _splinter_meshes[idx % _splinter_meshes.size()]
	var mat: Material = debris_mat if debris_mat else _wood_mat
	var slot := _board_slot(idx, d, size)
	if not slot.is_empty():
		var n: Vector3 = slot[1]
		var vel := (n * randf_range(1.0, 2.2) + d * randf_range(0.8, 2.2) + Vector3.UP * randf_range(1.0, 2.6)) * force
		if idx % 5 == 4:
			vel = (n * randf_range(0.9, 1.7) + Vector3.UP * randf_range(1.0, 2.2)) * force
		_spawn_piece_body(slot[0], vel, size, mesh, mat, 0.35, 0.0, 0.0, randf_range(4.5, 6.0), slot[2])
		return
	var ang := TAU * float(idx) / 7.0 + randf_range(-0.4, 0.4)
	var radial := Vector3(cos(ang), 0.0, sin(ang))
	var vel2 := (radial * randf_range(1.0, 2.4) + d * randf_range(0.9, 2.4) + Vector3.UP * randf_range(1.5, 3.4)) * force
	if idx % 5 == 4:
		vel2 = (-d * randf_range(0.6, 1.4) + Vector3.UP * randf_range(1.2, 2.4) + radial * 0.6) * force
	var at := c + radial * randf_range(0.05, 0.2) + Vector3(0.0, randf_range(-0.1, 0.12), 0.0)
	_spawn_piece_body(at, vel2, size, mesh, mat, 0.35, 0.0, 0.0, randf_range(4.5, 6.0))


## Where board `idx` was nailed before the box burst: [position, outward face normal, basis (x width, y thickness = the
## face normal, z length along the face's long side)]. Lid and sides only (never the bottom); every fifth board comes
## off the face the blow struck. [] when the prop has no box collider.
func _board_slot(idx: int, d: Vector3, size: Vector3) -> Array:
	if not _captured:
		_capture_base()
	if _charge_boxes.is_empty() or not is_instance_valid(_charge_boxes[0]) or not (_charge_boxes[0].shape is BoxShape3D):
		return []
	var box := _charge_boxes[0]
	var he: Vector3 = (box.shape as BoxShape3D).size * box.global_basis.get_scale().abs() * 0.5
	var gb := box.global_basis.orthonormalized()
	var axes: Array[Vector3] = [gb.x, gb.y, gb.z]
	var half: Array[float] = [he.x, he.y, he.z]
	var k := 1
	var sgn := 1.0
	if idx % 5 == 4:
		# the struck face: the one turned most squarely to the blow (the bottom never takes it)
		var best := INF
		for i in 3:
			for s2: float in [1.0, -1.0]:
				if i == 1 and s2 < 0.0:
					continue
				var dd := (axes[i] * s2).dot(d)
				if dd < best:
					best = dd
					k = i
					sgn = s2
	else:
		var faces: Array[Vector2i] = [Vector2i(1, 1), Vector2i(0, 1), Vector2i(2, 1), Vector2i(0, -1), Vector2i(2, -1)]
		var f := faces[(idx - int(idx / 5.0)) % faces.size()] # the boards before it that did not take the blow
		k = f.x
		sgn = float(f.y)
	var i_a := (k + 1) % 3
	var i_b := (k + 2) % 3
	var lng := i_a if half[i_a] >= half[i_b] else i_b
	var sht := i_b if lng == i_a else i_a
	var n := axes[k] * sgn
	var at := box.global_position + n * (half[k] - size.y * 0.5)
	at += axes[lng] * randf_range(-1.0, 1.0) * maxf(half[lng] - size.z * 0.5, 0.0)
	at += axes[sht] * randf_range(-1.0, 1.0) * maxf(half[sht] - size.x * 0.5, 0.0)
	var z_ax := axes[lng].rotated(n, randf_range(-0.12, 0.12))
	var x_ax := n.cross(z_ax).normalized()
	return [at, n, Basis(x_ax, n, x_ax.cross(n).normalized())]


## Cardboard: light panels that catch the air and flap down.
func _spawn_flap(c: Vector3, dir: Vector3, force: float, idx: int) -> void:
	var d := _flat_dir(dir)
	var ang := TAU * float(idx) / 6.0 + randf_range(-0.4, 0.4)
	var radial := Vector3(cos(ang), 0.0, sin(ang))
	var vel := (radial * randf_range(0.8, 1.8) + d * randf_range(0.5, 1.4) + Vector3.UP * randf_range(1.2, 2.6)) * force
	var size := Vector3(randf_range(0.14, 0.26), 0.006, randf_range(0.12, 0.24))
	_spawn_piece_body(c + radial * 0.12, vel, size, _splinter_meshes[(idx + 2) % _splinter_meshes.size()], debris_mat if debris_mat else _wood_mat,
			0.08, 2.4, 1.6, randf_range(4.0, 5.0))


func _spawn_piece_body(at: Vector3, vel: Vector3, size: Vector3, mesh: Mesh, mat: Material, mass: float, lin_damp: float,
		ang_damp: float, settle: float, orient: Variant = null) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 1
	body.mass = mass
	body.continuous_cd = false
	if lin_damp > 0.0:
		body.linear_damp = lin_damp
	if ang_damp > 0.0:
		body.angular_damp = ang_damp
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.scale = size
	if mat:
		mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(maxf(size.x * 0.9, 0.01), maxf(size.y, 0.008), maxf(size.z * 0.85, 0.01))
	cs.shape = bs
	body.add_child(cs)
	add_child(body)
	if orient is Basis:
		body.global_transform = Transform3D(orient as Basis, at)
	else:
		var fwd := vel.normalized() if vel.length_squared() > 0.0001 else Vector3.UP
		var up_ref := Vector3.UP if absf(fwd.y) < 0.95 else Vector3.RIGHT
		body.global_transform = Transform3D(Basis.looking_at(fwd, up_ref) * Basis(Vector3.FORWARD, randf() * TAU), at)
	body.reset_physics_interpolation()
	body.linear_velocity = vel
	var b := body.global_basis
	body.angular_velocity = b.x * randf_range(-14.0, 14.0) + b.y * randf_range(-5.0, 5.0) + b.z * randf_range(-3.0, 3.0)
	_debris.append(body)
	_register_debris(body)
	_settle_later(body, settle)
	return body


static func _register_debris(n: Node) -> void:
	_live_debris.append(n)
	_debris_adds += 1
	if _debris_adds % 24 == 0:
		for i in range(_live_debris.size() - 1, -1, -1):
			if not is_instance_valid(_live_debris[i]):
				_live_debris.remove_at(i)
	var cap := DEBRIS_CAP_WEB if OS.has_feature("web") else DEBRIS_CAP
	var guard := 0
	while _live_debris.size() > cap and guard < 64:
		guard += 1
		var old: Variant = _live_debris.pop_front()
		if is_instance_valid(old):
			(old as Node).queue_free()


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


## Legacy entry point (all props now use the directional spray).
func _spawn_glass_burst(c: Vector3, dir: Vector3, scale_mult: float) -> void:
	_glass_spray(c, dir, "bullet", int((12.0 if OS.has_feature("web") else 26.0) * scale_mult), 1)


func _spawn_glass_burst_lite(c: Vector3, dir: Vector3, scale_mult: float) -> void:
	_glass_spray(c, dir, "bullet", int(12.0 * scale_mult), 1)


static func _cone(deg: float) -> Vector3:
	var yaw := randf() * TAU
	var tilt := deg_to_rad(randf() * deg)
	return Vector3(sin(tilt) * cos(yaw), cos(tilt), sin(tilt) * sin(yaw))


static func _random_basis() -> Basis:
	return Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, randf() * TAU))


## Glass by the round: an exit lobe along the shot, a back-spray off the struck face and a few that just drop. A pane
## (area set, basis x/y in its plane, z its normal) sheds pieces from its whole face, its big panes sliding out last.
func _glass_spray(c: Vector3, dir: Vector3, kind: String, n: int, big: int, area := Vector2.ZERO, area_basis := Basis.IDENTITY,
		mat: Material = null) -> void:
	var d := dir.normalized() if dir.length_squared() > 0.0001 else Vector3.UP
	var exit_b := _basis_toward((d + Vector3.UP * 0.25).normalized())
	var back_b := _basis_toward((-d + Vector3.UP * 0.6).normalized())
	var blast_b := _basis_toward((d + Vector3.UP * 0.4).normalized())
	var pane := area != Vector2.ZERO
	var pane_base := Basis(area_basis.x.normalized(), area_basis.z.normalized(), -area_basis.y.normalized()) if pane else Basis.IDENTITY
	if mat == null and pane:
		mat = _pane_shard_mat
	var pieces: Array = []
	for i in range(n + big):
		var is_big := i >= n
		var r := randf()
		var v: Vector3
		if kind == "blast":
			v = blast_b * _cone(70.0) * randf_range(2.4, 5.4)
		elif pane:
			if is_big:
				v = d * randf_range(0.2, 0.7) + Vector3(0.0, randf_range(-0.3, 0.1), 0.0)
			elif r < 0.42:
				v = exit_b * _cone(40.0) * randf_range(0.8, 3.0)
			elif r < 0.72:
				v = d * randf_range(0.1, 0.5) + Vector3(randf_range(-0.3, 0.3), randf_range(-0.4, 0.3), randf_range(-0.3, 0.3))
			else:
				v = back_b * _cone(50.0) * randf_range(0.6, 2.0)
		elif r < 0.58:
			v = exit_b * _cone(38.0) * randf_range(1.8, 4.6)
		elif r < 0.84:
			v = back_b * _cone(55.0) * randf_range(0.7, 2.2)
		else:
			v = Vector3(randf_range(-0.6, 0.6), randf_range(-0.4, 0.6), randf_range(-0.6, 0.6))
		var s := (randf_range(2.6, 4.6) if pane else randf_range(2.0, 3.2)) if is_big else randf_range(0.55, 1.6)
		var sc := Vector3(s, 1.0, s * randf_range(0.6, 1.4))
		var start := Vector3.ZERO
		var base := _random_basis()
		if pane:
			start = area_basis.x.normalized() * randf_range(-0.48, 0.48) * area.x + area_basis.y.normalized() * randf_range(-0.48, 0.48) * area.y
			base = pane_base * Basis(Vector3.UP, randf() * TAU)
		var pc := _piece(v, sc, randf_range(0.4, 1.2), start, 0.0024, 0.05 if is_big else 0.09, 300.0 if is_big else 900.0)
		pc[P_BASE] = base
		pieces.append(pc)
	_launch_burst(c, _shard_mesh, mat, pieces, 1.45 if pane else 1.35, true, d)


## Wood chips / cardboard scraps: a CPU burst along the blow that lands and stays.
func _chip_burst(c: Vector3, dir: Vector3, n: int, card: bool, force: float) -> void:
	if n <= 0 or _splinter_meshes.is_empty():
		return
	var d := dir.normalized() if dir.length_squared() > 0.0001 else Vector3.UP
	var b := _basis_toward((d + Vector3.UP * 0.55).normalized())
	var pieces: Array = []
	for i in range(n):
		var v := b * _cone(62.0) * randf_range(1.6, 4.4) * force
		if i % 6 == 5:
			v = _basis_toward((-d + Vector3.UP).normalized()) * _cone(40.0) * randf_range(0.8, 1.8)
		var sc := Vector3(randf_range(0.008, 0.018), randf_range(0.004, 0.008), randf_range(0.025, 0.075))
		if card:
			sc = Vector3(randf_range(0.03, 0.065), 0.004, randf_range(0.03, 0.065))
		pieces.append(_piece(v, sc, randf_range(2.2, 3.4) if card else randf_range(0.5, 1.4), Vector3.ZERO, sc.y * 0.5, 0.03, 720.0))
	_launch_burst(c, _splinter_meshes[0], debris_mat if debris_mat else _wood_mat, pieces, 1.3, true, d)


static func _piece(v0: Vector3, sc: Vector3, damp: float, start: Vector3, rest_h: float, skid_k: float, spin_deg := 720.0) -> Array:
	var axis := Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0))
	axis = axis.normalized() if axis.length_squared() > 0.0001 else Vector3.RIGHT
	return [v0, axis, deg_to_rad(randf_range(-spin_deg, spin_deg)), sc, damp, start, -1.0, Transform3D.IDENTITY, Vector3.ZERO,
		0.0, rest_h, skid_k, _random_basis()]


## The floor plane under `origin` and the first wall along `probe_dir` (both relative to origin): [floor_y, wall_p, wall_n].
func _burst_env(origin: Vector3, probe_dir: Vector3) -> Array:
	var fy := -3.0
	var wp := Vector3.ZERO
	var wn := Vector3.ZERO
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	if space:
		var q := PhysicsRayQueryParameters3D.create(origin + Vector3(0.0, 0.05, 0.0), origin + Vector3(0.0, -4.0, 0.0), 1)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.6:
			fy = (hit["position"] as Vector3).y - origin.y
		var pd := Vector3(probe_dir.x, 0.0, probe_dir.z)
		if pd.length_squared() > 0.01:
			var q2 := PhysicsRayQueryParameters3D.create(origin, origin + pd.normalized() * 1.8, 1)
			q2.exclude = [get_rid()]
			var h2 := space.intersect_ray(q2)
			if not h2.is_empty() and absf((h2["normal"] as Vector3).y) < 0.5:
				wn = h2["normal"]
				wp = (h2["position"] as Vector3) - origin + wn * 0.01
	return [fy, wp, wn]


func _take_burst_mmi() -> MultiMeshInstance3D:
	var mmi: MultiMeshInstance3D = null
	while mmi == null and not _burst_pool.is_empty():
		var cand: Variant = _burst_pool.pop_back()
		if is_instance_valid(cand):
			mmi = cand as MultiMeshInstance3D
	if mmi == null:
		mmi = MultiMeshInstance3D.new()
		mmi.multimesh = MultiMesh.new()
		mmi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.top_level = true
		mmi.custom_aabb = AABB(Vector3(-4, -6, -4), Vector3(8, 10, 8))
		# animated from _process: an interpolated MultiMesh would lag a tick and warn on every instance write
		mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return mmi


func _launch_burst(origin: Vector3, mesh: Mesh, mat: Material, pieces: Array, life: float, keep: bool, probe_dir := Vector3.ZERO) -> void:
	if not is_inside_tree() or pieces.is_empty() or mesh == null:
		return
	var env := _burst_env(origin, probe_dir)
	for pc: Array in pieces:
		pc[P_FLOOR] = env[0]
	var mmi := _take_burst_mmi()
	var mm := mmi.multimesh
	if mm.mesh != mesh:
		mm.mesh = mesh
	if mm.instance_count != pieces.size():
		mm.instance_count = pieces.size()
	mmi.material_override = mat
	if mmi.get_parent() != self:
		if mmi.get_parent():
			mmi.get_parent().remove_child(mmi)
		add_child(mmi)
	mmi.global_transform = Transform3D(Basis.IDENTITY, origin)
	mmi.visible = true
	_animate_pieces(0.0, mmi, pieces, env)
	var tw := create_tween()
	tw.tween_method(_animate_pieces.bind(mmi, pieces, env), 0.0, life, life)
	tw.tween_callback(_finish_burst.bind(mmi, pieces, keep, origin))
	_bursts.append([tw, mmi])


func _animate_pieces(t: float, mmi, pieces: Array, env: Array) -> void:
	if not is_instance_valid(mmi):
		return
	var m := mmi as MultiMeshInstance3D
	var mm := m.multimesh
	var origin := m.global_position
	var wp: Vector3 = env[1]
	var wn: Vector3 = env[2]
	for i in range(mini(pieces.size(), mm.instance_count)):
		var pc: Array = pieces[i]
		var land_t: float = pc[P_LAND_T]
		if land_t >= 0.0:
			# landed: skitters a moment, then lies still
			var xf: Transform3D = pc[P_LAND_XF]
			var s := 1.0 - exp(-(t - land_t) * 9.0)
			mm.set_instance_transform(i, Transform3D(xf.basis, xf.origin + (pc[P_SKID] as Vector3) * s))
			continue
		var v0: Vector3 = pc[P_V0]
		var k := maxf(float(pc[P_DAMP]), 0.01)
		var e := exp(-k * t)
		# damped ballistic flight: v(t) = v0 e^(-k t) + g t
		var pos: Vector3 = (pc[P_START] as Vector3) + v0 * ((1.0 - e) / k) + Vector3(0.0, -4.9 * t * t, 0.0)
		if wn != Vector3.ZERO:
			var depth := (pos - wp).dot(wn)
			if depth < 0.0:
				pos -= wn * depth * 1.4 # off the wall with a little restitution
		if pos.y <= float(pc[P_FLOOR]) and _try_land(pc, pos, t, origin, v0 * e + Vector3(0.0, -9.8 * t, 0.0)):
			mm.set_instance_transform(i, pc[P_LAND_XF])
			continue
		var sc: Vector3 = pc[P_SCALE]
		var rot := Basis(pc[P_AXIS] as Vector3, float(pc[P_SPIN]) * t) * (pc[P_BASE] as Basis)
		mm.set_instance_transform(i, Transform3D(rot * Basis.from_scale(sc), pos))


## Lands a piece on what is really under it: over an edge (a shelf, a table) it keeps falling to the next surface.
func _try_land(pc: Array, pos: Vector3, t: float, origin: Vector3, vel: Vector3) -> bool:
	var ground := float(pc[P_FLOOR])
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	if space:
		var top := origin + Vector3(pos.x, maxf(pos.y, ground) + 0.12, pos.z)
		var q := PhysicsRayQueryParameters3D.create(top, top + Vector3(0.0, -0.32, 0.0), 1)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			var q2 := PhysicsRayQueryParameters3D.create(top + Vector3(0.0, -0.32, 0.0), top + Vector3(0.0, -4.5, 0.0), 1)
			q2.exclude = [get_rid()]
			var h2 := space.intersect_ray(q2)
			pc[P_FLOOR] = ((h2["position"] as Vector3).y - origin.y) if not h2.is_empty() else -60.0
			return false
		ground = (hit["position"] as Vector3).y - origin.y
	var sc: Vector3 = pc[P_SCALE]
	var b := Basis(Vector3.UP, randf() * TAU) * Basis(Vector3.RIGHT, randf_range(-0.08, 0.08)) * Basis.from_scale(sc)
	pc[P_LAND_T] = t
	pc[P_LAND_XF] = Transform3D(b, Vector3(pos.x, ground + float(pc[P_REST_H]), pos.z))
	var skid := Vector3(vel.x, 0.0, vel.z) * float(pc[P_SKID_K])
	pc[P_SKID] = skid.limit_length(0.07)
	return true


func _finish_burst(mmi, pieces: Array, keep: bool, origin: Vector3) -> void:
	for i in range(_bursts.size() - 1, -1, -1):
		if _bursts[i][1] == mmi:
			_bursts.remove_at(i)
	if keep and is_inside_tree() and is_instance_valid(mmi):
		var landed: Array[Transform3D] = []
		for pc: Array in pieces:
			if float(pc[P_LAND_T]) >= 0.0:
				var xf: Transform3D = pc[P_LAND_XF]
				landed.append(Transform3D(xf.basis, xf.origin + (pc[P_SKID] as Vector3)))
		if not landed.is_empty():
			var src := mmi as MultiMeshInstance3D
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = src.multimesh.mesh
			mm.instance_count = landed.size()
			for i in range(landed.size()):
				mm.set_instance_transform(i, landed[i])
			var rest := MultiMeshInstance3D.new()
			rest.name = "LandedDebris"
			rest.multimesh = mm
			rest.material_override = src.material_override
			rest.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			rest.visibility_range_end = 24.0
			rest.top_level = true
			rest.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			add_child(rest)
			rest.global_transform = Transform3D(Basis.IDENTITY, origin)
			_debris.append(rest)
			_register_debris(rest)
	_recycle_burst(mmi)


func _recycle_burst(mmi) -> void:
	if not is_instance_valid(mmi):
		return
	(mmi as MultiMeshInstance3D).visible = false
	if _burst_pool.size() < BURST_POOL_MAX:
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


## [size, basis (x: width, y: height, z: normal)] of a thin pane collider, or [Vector2.ZERO, Basis.IDENTITY].
func _pane_area() -> Array:
	if _charge_boxes.is_empty() or not is_instance_valid(_charge_boxes[0]) or not (_charge_boxes[0].shape is BoxShape3D):
		return [Vector2.ZERO, Basis.IDENTITY]
	var box := _charge_boxes[0]
	var s: Vector3 = (box.shape as BoxShape3D).size * box.global_basis.get_scale().abs()
	var gb := box.global_basis.orthonormalized()
	var axes: Array[Vector3] = [gb.x, gb.y, gb.z]
	var dims: Array[float] = [s.x, s.y, s.z]
	var thin := 0
	for i in range(1, 3):
		if dims[i] < dims[thin]:
			thin = i
	var u := (thin + 1) % 3
	var v := (thin + 2) % 3
	if absf(axes[u].y) > absf(axes[v].y):
		var t := u
		u = v
		v = t
	if dims[thin] > 0.15 or dims[u] * dims[v] < 0.2:
		return [Vector2.ZERO, Basis.IDENTITY]
	return [Vector2(dims[u], dims[v]), Basis(axes[u], axes[v], axes[thin])]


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
	mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(mmi)
	mmi.global_position = floor_p
	_debris.append(mmi)
	_register_debris(mmi)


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


## A clipped one-shot (the stream may loop): fades and frees itself after `dur`.
func _play_for(stream: AudioStream, pos: Vector3, pitch: float, vol_db: float, dur: float) -> void:
	if stream == null or not is_inside_tree():
		return
	var ap := AudioStreamPlayer3D.new()
	ap.stream = stream
	ap.unit_size = 5.0
	ap.max_distance = 30.0
	ap.volume_db = vol_db
	ap.pitch_scale = pitch
	add_child(ap)
	ap.global_position = pos
	ap.play()
	var tw := ap.create_tween()
	tw.tween_interval(maxf(dur - 0.05, 0.0))
	tw.tween_property(ap, "volume_db", vol_db - 30.0, 0.05)
	tw.tween_callback(ap.queue_free)


## Forward+ only: a brief spark light (a pop, an arc, a dent spark). Compatibility / WebGL2 never get a new light.
func _spark_flash(pos: Vector3, energy: float, dur: float, col := Color(1.0, 0.72, 0.38)) -> void:
	if OS.has_feature("web") or not is_inside_tree() or RenderingServer.get_current_rendering_method() != "forward_plus":
		return
	var now := Time.get_ticks_msec()
	if now - _last_flash_ms < 45:
		return
	_last_flash_ms = now
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = 3.2
	l.omni_attenuation = 1.6
	l.shadow_enabled = false
	l.light_volumetric_fog_energy = 0.0
	add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, dur)
	tw.tween_callback(l.queue_free)


# ---------------------------------------------------------------------------------------------------------------------
# Visual hit reaction (jolt): a damped spring on the visual root only
# ---------------------------------------------------------------------------------------------------------------------

func _jolt(dir: Vector3, push: float, tilt: float) -> void:
	if visual == null or not is_instance_valid(visual) or prop_type == "frame" or prop_type == "glass" or is_capture_frozen():
		return
	var ld := global_basis.inverse() * dir
	ld.y = 0.0
	if ld.length_squared() < 0.000001:
		ld = Vector3(randf() - 0.5, 0.0, randf() - 0.5)
	ld = ld.normalized()
	_jolt_vel += ld * push * 18.0
	_jolt_rot_vel += Vector3.UP.cross(ld) * tilt * 22.0
	if not _jolting:
		_jolting = true
		visual.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	set_process(true)


func _tick_jolt(delta: float) -> bool:
	if visual == null or not is_instance_valid(visual):
		_jolting = false
		return false
	var dt := minf(delta, 0.05)
	_jolt_vel += (-_jolt_off * 260.0 - _jolt_vel * 14.0) * dt
	_jolt_off += _jolt_vel * dt
	_jolt_rot_vel += (-_jolt_rot * 260.0 - _jolt_rot_vel * 14.0) * dt
	_jolt_rot += _jolt_rot_vel * dt
	if _jolt_off.length_squared() < 1e-8 and _jolt_vel.length_squared() < 1e-6 and _jolt_rot.length_squared() < 1e-7 and _jolt_rot_vel.length_squared() < 1e-5:
		_settle_jolt()
		return false
	visual.transform = Transform3D(Basis.from_euler(_jolt_rot) * _dent, _jolt_off) * _visual_rest
	return true


func _settle_jolt() -> void:
	_jolting = false
	_jolt_off = Vector3.ZERO
	_jolt_vel = Vector3.ZERO
	_jolt_rot = Vector3.ZERO
	_jolt_rot_vel = Vector3.ZERO
	if visual and is_instance_valid(visual):
		if visual.get_parent() == self:
			visual.transform = Transform3D(_dent, Vector3.ZERO) * _visual_rest
		visual.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT


# ---------------------------------------------------------------------------------------------------------------------
# Ballast stutter + run reset
# ---------------------------------------------------------------------------------------------------------------------

## Subclass hook: extra per-frame work (swing, vibration). Returns true while it still needs frames.
func _tick_extra(_delta: float) -> bool:
	return false


func _process(delta: float) -> void:
	if _fuse_t >= 0.0:
		_tick_fuse(delta)
		return
	var busy := _tick_extra(delta)
	if is_broken:
		if _jolting:
			_settle_jolt()
		if not busy:
			set_process(false)
		return
	if _jolting:
		busy = _tick_jolt(delta) or busy
	busy = _tick_flicker(delta) or busy
	if not busy:
		set_process(false)


func _get_ballast() -> Ballast:
	if _ballast == null:
		_ballast = Ballast.new(_lamp_kind())
	return _ballast


## Sodium (deep orange) arcs answer slowly, filament bulbs and flames glow down, everything else is a fluorescent tube.
func _lamp_kind() -> int:
	for l in linked_lights:
		if is_instance_valid(l):
			var c := l.light_color
			if c.r > 0.01 and c.g / c.r < 0.72 and c.b / c.r < 0.4:
				return Ballast.SODIUM
			if c.b < c.r * 0.8:
				return Ballast.FILAMENT
			return Ballast.FLUORESCENT
	return Ballast.FLUORESCENT


func _tick_flicker(delta: float) -> bool:
	if not _captured or (linked_lights.is_empty() and glow_mats.is_empty()):
		return false
	var b := _get_ballast()
	if not b.busy():
		if not flicker:
			return false
		if is_capture_frozen():
			return true
		_flick_timer -= delta
		if _flick_timer > 0.0:
			return true
		_flick_timer = randf_range(3.0, 9.0)
		b.play(b.random_failure())
	var k := b.tick(delta)
	_flick_dim = k < 0.5
	_flick_burst = maxf(0.0, _flick_burst - delta)
	_apply_flicker(k)
	return b.busy() or flicker


func _apply_flicker(k: float) -> void:
	for i in range(linked_lights.size()):
		var l := linked_lights[i]
		if is_instance_valid(l) and i < _light_base.size():
			l.light_energy = _light_base[i] * k
	# the glass loses its glow a touch faster than the room loses its light
	var g := k if k >= 1.0 else k * k * (3.0 - 2.0 * k)
	for i in range(glow_mats.size()):
		if glow_mats[i] and i < _glow_base.size():
			glow_mats[i].emission_energy_multiplier = _glow_base[i] * maxf(g, 0.0)


## Power surge stutter (generator restart): every light-bearing prop crackles for a moment.
func surge_flicker(dur: float) -> void:
	if is_broken or linked_lights.is_empty():
		return
	_flick_burst = maxf(_flick_burst, dur)
	_get_ballast().play("surge", dur)
	set_process(true)


func reset_prop() -> void:
	_kill_sputter()
	_fuse_t = -1.0
	if _hiss and is_instance_valid(_hiss):
		_hiss.queue_free()
	_hiss = null
	for e: Array in _bursts:
		var tw: Variant = e[0]
		if tw is Tween and (tw as Tween).is_valid():
			(tw as Tween).kill()
		_recycle_burst(e[1])
	_bursts.clear()
	for d in _debris:
		if is_instance_valid(d):
			d.queue_free()
	_debris.clear()
	if _fall_body and is_instance_valid(_fall_body):
		if visual and is_instance_valid(visual) and visual.get_parent() == _fall_body:
			visual.reparent(self, false)
		_fall_body.queue_free()
	_fall_body = null
	_dent = Basis.IDENTITY
	_settle_jolt()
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
	if _ballast != null:
		_ballast.cancel(1.0)
	set_process(flicker)


# ---------------------------------------------------------------------------------------------------------------------
# Procedural debris meshes (built once, shared)
# ---------------------------------------------------------------------------------------------------------------------

## Adds one flat-shaded triangle whose normal faces `outward` (Godot fronts are clockwise: n = (c - a) x (b - a)).
static func _tri_out(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward: Vector3) -> void:
	var p1 := b
	var p2 := c
	var n := (p2 - a).cross(p1 - a)
	if n.dot(outward) < 0.0:
		p1 = c
		p2 = b
		n = -n
	n = n.normalized() if n.length_squared() > 1e-14 else outward.normalized()
	for v: Vector3 in [a, p1, p2]:
		st.set_normal(n)
		st.set_uv(Vector2(v.z * 0.55 + 0.5, (v.x + v.y) * 0.08 + 0.5))
		st.add_vertex(v)


## A broken-off splinter in a unit box: slightly irregular section, a slanted fibrous point at +Z, a ragged butt at -Z.
static func _build_splinter_mesh(seed_v: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners: Array[Vector2] = [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]
	var front: Array[Vector3] = []
	var back: Array[Vector3] = []
	var slant := rng.randf_range(-0.3, 0.3)
	for k in range(4):
		var cxy := corners[k] * Vector2(rng.randf_range(0.82, 1.0), rng.randf_range(0.78, 1.0))
		front.append(Vector3(cxy.x, cxy.y, 0.5 - rng.randf_range(0.06, 0.38) - slant * cxy.x))
		back.append(Vector3(cxy.x, cxy.y, -0.5 + rng.randf_range(0.0, 0.16)))
	var tip_f := Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.25, 0.25), 0.5)
	var tip_b := Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.2, 0.2), -0.5)
	for k in range(4):
		var k2 := (k + 1) % 4
		var side_out := Vector3((front[k].x + front[k2].x) * 0.5, (front[k].y + front[k2].y) * 0.5, 0.0)
		_tri_out(st, back[k], back[k2], front[k2], side_out)
		_tri_out(st, back[k], front[k2], front[k], side_out)
		_tri_out(st, front[k], front[k2], tip_f, (front[k] + front[k2] + tip_f) / 3.0)
		_tri_out(st, back[k2], back[k], tip_b, (back[k] + back[k2] + tip_b) / 3.0)
	st.generate_tangents()
	return st.commit()


## A rough chunk (soil clod, steel fragment): a jittered octahedron with every face tented outward.
static func _build_chunk_mesh(seed_v: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tips: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]
	var p: Array[Vector3] = []
	for t in tips:
		p.append(t * 0.5 * rng.randf_range(0.62, 1.0) + Vector3(rng.randf_range(-0.1, 0.1), rng.randf_range(-0.1, 0.1), rng.randf_range(-0.1, 0.1)))
	var faces := [[0, 2, 4], [2, 1, 4], [1, 3, 4], [3, 0, 4], [2, 0, 5], [1, 2, 5], [3, 1, 5], [0, 3, 5]]
	for f: Array in faces:
		var a: Vector3 = p[int(f[0])]
		var b: Vector3 = p[int(f[1])]
		var c: Vector3 = p[int(f[2])]
		var mid := (a + b + c) / 3.0
		var tent := mid.normalized() * mid.length() * rng.randf_range(1.05, 1.3)
		_tri_out(st, a, b, tent, (a + b + tent) / 3.0)
		_tri_out(st, b, c, tent, (b + c + tent) / 3.0)
		_tri_out(st, c, a, tent, (c + a + tent) / 3.0)
	st.generate_tangents()
	return st.commit()


## An irregular pentagonal glass flake ~3.3 x 2 cm, its faces faintly domed so a tumbling shard throws its glint across
## the face instead of flashing all at once.
static func _build_shard_mesh(mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var poly: Array[Vector2] = [Vector2(-0.017, -0.003), Vector2(-0.006, -0.0105), Vector2(0.013, -0.0075), Vector2(0.016, 0.004), Vector2(-0.002, 0.0095)]
	var th := 0.0017
	var top_c := Vector3(-0.001, th + 0.0007, 0.0005)
	var bot_c := Vector3(0.001, -th - 0.0004, -0.0005)
	for i in range(poly.size()):
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var at := Vector3(a.x, th, a.y)
		var bt := Vector3(b.x, th, b.y)
		var ab := Vector3(a.x, -th, a.y)
		var bb := Vector3(b.x, -th, b.y)
		_tri_out(st, at, bt, top_c, Vector3.UP)
		_tri_out(st, ab, bb, bot_c, Vector3.DOWN)
		var side_out := Vector3((a.x + b.x) * 0.5, 0.0, (a.y + b.y) * 0.5)
		_tri_out(st, at, ab, bb, side_out)
		_tri_out(st, at, bb, bt, side_out)
	st.set_material(mat)
	return st.commit()


# =====================================================================================================================
# Ballast: authored failure patterns for a lamp's brightness (1 = rated). Fluorescent tubes answer instantly (strobing
# blinks), sodium arcs drift on a thermal lag, filament bulbs dim through their own glow. Steps are (hold, level); every
# step lasts at least one frame, so a blink is never lost at a low frame rate.
# =====================================================================================================================

class Ballast extends RefCounted:
	const FLUORESCENT := 0
	const SODIUM := 1
	const FILAMENT := 2
	var kind := FLUORESCENT
	var rest := 1.0
	var level := 1.0
	var target := 1.0
	var shimmer := 0.0
	var rng := RandomNumberGenerator.new()
	var _seq: PackedFloat32Array = PackedFloat32Array()
	var _shim: PackedFloat32Array = PackedFloat32Array()
	var _i := 0
	var _t := 0.0
	var _clock := 0.0

	func _init(p_kind := 0, seed_v := 0) -> void:
		kind = p_kind
		if seed_v != 0:
			rng.seed = seed_v
		else:
			rng.randomize()
		_clock = rng.randf() * 10.0

	func busy() -> bool:
		return _i < _seq.size() or absf(level - target) > 0.004

	func cancel(to := 1.0) -> void:
		_seq.clear()
		_shim.clear()
		_i = 0
		_t = 0.0
		rest = to
		target = to
		level = to
		shimmer = 0.0

	func step(dur: float, to: float, shim := 0.0) -> void:
		_seq.append(maxf(dur, 0.0))
		_seq.append(to)
		_shim.append(shim)

	func ramp(to: float, dur: float, n := 6, shim := 0.0) -> void:
		var from := _seq[_seq.size() - 1] if _seq.size() >= 2 else level
		for k in range(n):
			step(dur / float(n), lerpf(from, to, float(k + 1) / float(n)), shim)

	func begin() -> void:
		_seq.clear()
		_shim.clear()
		_i = 0
		_t = 0.0

	func random_failure() -> String:
		var r := rng.randf()
		match kind:
			SODIUM:
				return "sag" if r < 0.62 else "cycle"
			FILAMENT:
				return "buzz" if r < 0.7 else "double_blink"
		if r < 0.34:
			return "double_blink"
		if r < 0.64:
			return "stutter"
		if r < 0.84:
			return "dropout"
		return "brownout"

	func play(pattern: String, dur := 0.0) -> void:
		begin()
		var r := rng
		match pattern:
			"hit": # a round through the housing: the arc gutters, catches, gutters again and holds
				step(0.03, 0.0)
				step(0.04, 1.25)
				step(0.05, 0.15)
				step(0.03, 0.9)
				step(0.06, 0.0)
				step(0.05, 1.05)
			"double_blink":
				step(r.randf_range(0.04, 0.07), 0.0)
				step(r.randf_range(0.05, 0.09), 1.0)
				step(r.randf_range(0.03, 0.06), 0.0)
				step(r.randf_range(0.08, 0.14), 0.95)
			"stutter":
				for k in range(r.randi_range(4, 8)):
					step(r.randf_range(0.02, 0.06), r.randf_range(0.0, 0.22))
					step(r.randf_range(0.03, 0.10), r.randf_range(0.65, 1.0))
			"brownout": # the supply sags: the tube dims, hums at half brightness and claws back with a little overshoot
				ramp(r.randf_range(0.42, 0.6), r.randf_range(0.22, 0.4), 5)
				step(r.randf_range(0.5, 1.2), r.randf_range(0.36, 0.5), 0.12)
				ramp(1.08, r.randf_range(0.3, 0.5), 5)
				step(0.12, 1.0)
			"dropout": # the tube drops out, then restrikes: flash, gutter, flash, hold
				step(r.randf_range(0.18, 0.55), 0.0)
				step(0.03, 1.0)
				step(0.05, 0.08)
				step(0.04, 0.8)
				step(0.06, 0.12)
				step(0.05, 1.0)
			"buzz": # hot filament on a loose contact: chatters dim, drops, recovers bright
				step(r.randf_range(0.35, 0.8), r.randf_range(0.7, 0.85), 0.28)
				step(0.06, 0.3)
				step(0.12, 1.06)
				step(0.15, 1.0)
			"sag": # sodium: the arc sags, holds dim and claws back
				ramp(r.randf_range(0.35, 0.5), r.randf_range(0.5, 0.9), 6)
				step(r.randf_range(0.8, 1.6), r.randf_range(0.3, 0.45), 0.05)
				ramp(1.0, r.randf_range(1.2, 2.0), 8)
			"cycle": # sodium end of life: dims out, restrikes faint and slowly warms back
				ramp(0.12, r.randf_range(0.8, 1.3), 6)
				step(r.randf_range(0.5, 1.0), 0.0)
				step(0.05, 0.22)
				ramp(1.0, r.randf_range(2.4, 3.6), 10)
			"surge": # generator restart: the whole circuit crackles for `dur`
				var left := maxf(dur, 0.2)
				while left > 0.0:
					var a := r.randf_range(0.02, 0.07)
					var b := r.randf_range(0.03, 0.12)
					step(a, r.randf_range(0.0, 0.3))
					step(b, r.randf_range(0.7, 1.15))
					left -= a + b
			"power_on":
				match kind:
					SODIUM: # a faint pink strike, then the slow climb to full orange
						step(r.randf_range(0.2, 0.5), 0.0)
						step(0.04, 0.12)
						ramp(0.55, r.randf_range(1.3, 1.9), 8)
						ramp(1.0, r.randf_range(1.8, 2.6), 8)
					FILAMENT:
						step(0.06, 0.55)
						step(0.08, 1.0)
					_: # rapid-start tube: the cathodes preheat, two false strikes, then it holds with a last flutter
						step(r.randf_range(0.12, 0.35), 0.0)
						step(0.03, 0.4)
						step(0.05, 0.0)
						step(r.randf_range(0.1, 0.28), 0.0)
						step(0.03, 1.0)
						step(0.05, 0.05)
						step(0.04, 0.75)
						step(0.06, 0.1)
						step(0.05, 1.0)
						step(0.1, 0.86)
						step(0.12, 1.0)

	func tick(delta: float) -> float:
		_clock += delta
		if _i < _seq.size():
			_t += delta
			if _t >= _seq[_i]:
				_t = 0.0
				_i += 2
			if _i < _seq.size():
				target = _seq[_i + 1]
				shimmer = _shim[_i >> 1]
			else:
				target = rest
				shimmer = 0.0
		var tau := 0.0
		if kind == SODIUM:
			tau = 0.18
		elif kind == FILAMENT:
			tau = 0.045
		if tau <= 0.0 or delta <= 0.0:
			level = target
		else:
			level = lerpf(level, target, 1.0 - exp(-delta / tau))
		if _i >= _seq.size() and absf(level - target) <= 0.004:
			level = target
		var out := level
		if shimmer > 0.0:
			out *= 1.0 - shimmer * (0.5 + 0.5 * sin(_clock * 113.0) * sin(_clock * 71.7 + 1.3))
		return maxf(out, 0.0)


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
