extends Node3D
class_name CombatDirector
## Owns the world-space enemy hazards that outlive a single zombie: spitter acid globs and the pools they leave,
## plus the area effects of screams, ground slams (with their floor telegraph rings) and the Siege Brute's tank blast.
## Everything is pooled so a late wave allocates nothing.

static var instance: CombatDirector = null

const MAX_GLOBS := 6
const MAX_POOLS := 8
const MAX_RINGS := 3
const GLOB_GRAVITY := 9.5
const GLOB_DIRECT_DMG := 9.0 # fair, dodgeable: was 14
const POOL_GRACE := 0.45 # seconds a fresh pool only sizzles before it starts to burn
const POOL_DPS := 5.0
const POOL_TICK := 0.5

var player: PlayerBodycam = null

var _globs: Array[Dictionary] = []
var _pools: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _pool_idx: int = 0
var _glob_mesh: SphereMesh
var _glob_mat: StandardMaterial3D
var _pool_shader: Shader
var _ring_shader: Shader
var _noise_tex: Texture2D
var _audio: Array[AudioStreamPlayer3D] = []
var _audio_idx: int = 0
var _sfx_sizzle: AudioStream
var _sfx_slam: AudioStream

const RING_SHADER_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 ring_color : source_color = vec4(1.0, 0.34, 0.07, 1.0);
uniform float progress = 0.0;
uniform float pulse = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float inside = 1.0 - step(1.0, r);
	float edge = smoothstep(0.88, 0.965, r) * (1.0 - smoothstep(0.965, 1.0, r));
	float sw = smoothstep(progress - 0.12, progress, r) * (1.0 - smoothstep(progress, progress + 0.025, r));
	float fill = (1.0 - r) * 0.16 * progress * progress;
	float a = (edge * (0.55 + 0.45 * pulse) + sw * 0.85 + fill) * inside;
	ALBEDO = ring_color.rgb * a * 2.2;
	ALPHA = clamp(a, 0.0, 1.0);
}
"""


func _enter_tree() -> void:
	instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	if ResourceLoader.exists("res://assets/audio/acid_sizzle.wav"):
		_sfx_sizzle = load("res://assets/audio/acid_sizzle.wav")
	if ResourceLoader.exists("res://assets/audio/zombie_slam.wav"):
		_sfx_slam = load("res://assets/audio/zombie_slam.wav")
	_pool_shader = load("res://shaders/blood_pool.gdshader")
	var nt := NoiseTexture2D.new()
	nt.width = 128
	nt.height = 128
	nt.seamless = true
	var fn := FastNoiseLite.new()
	fn.seed = 9041
	fn.frequency = 0.035
	nt.noise = fn
	_noise_tex = nt

	# Acid glob: an unmistakable glowing toxic neon-green ball of bile
	_glob_mesh = SphereMesh.new()
	_glob_mesh.radius = 0.085
	_glob_mesh.height = 0.17
	_glob_mesh.radial_segments = 14
	_glob_mesh.rings = 7
	_glob_mat = StandardMaterial3D.new()
	_glob_mat.albedo_color = Color(0.40, 0.95, 0.10)
	_glob_mat.roughness = 0.08
	_glob_mat.metallic_specular = 0.85
	_glob_mat.rim_enabled = true
	_glob_mat.rim = 0.6
	_glob_mat.rim_tint = 0.3
	_glob_mat.emission_enabled = true
	_glob_mat.emission = Color(0.45, 1.0, 0.12)
	_glob_mat.emission_energy_multiplier = 4.0
	_glob_mesh.material = _glob_mat
	var trail_mesh := _make_mist_quad()
	for _i in range(MAX_GLOBS):
		var mi := MeshInstance3D.new()
		mi.mesh = _glob_mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		var trail := _make_glob_trail(trail_mesh)
		add_child(trail)
		var lt: OmniLight3D = null
		if not OS.has_feature("web"):
			# Desktop: the glob throws real green light on walls and floor as it arcs in
			lt = OmniLight3D.new()
			lt.light_color = Color(0.45, 1.0, 0.15)
			lt.light_energy = 1.6
			lt.omni_range = 2.4
			lt.omni_attenuation = 1.5
			lt.shadow_enabled = false
			lt.light_volumetric_fog_energy = 0.4
			lt.visible = false
			mi.add_child(lt)
		_globs.append({"node": mi, "trail": trail, "light": lt, "active": false, "vel": Vector3.ZERO, "age": 0.0})

	for _i in range(MAX_POOLS):
		var pm := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(1.0, 1.0)
		pm.mesh = qm
		var sm := ShaderMaterial.new()
		sm.shader = _pool_shader
		sm.set_shader_parameter("noise_tex", _noise_tex)
		sm.set_shader_parameter("core_color", Color(0.16, 0.24, 0.02))
		sm.set_shader_parameter("rim_color", Color(0.34, 0.46, 0.06))
		sm.set_shader_parameter("wet_roughness", 0.05)
		sm.set_shader_parameter("rim_roughness", 0.16)
		sm.set_shader_parameter("growth", 0.14)
		pm.material_override = sm
		pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pm.visible = false
		add_child(pm)
		_pools.append({"node": pm, "mat": sm, "active": false, "age": 0.0, "dur": 0.0, "radius": 1.0, "tick": 0.0, "pos": Vector3.ZERO, "puff": 0.0})

	_ring_shader = Shader.new()
	_ring_shader.code = RING_SHADER_CODE
	for _i in range(MAX_RINGS):
		var rm := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(1.0, 1.0)
		rm.mesh = plane
		var rmat := ShaderMaterial.new()
		rmat.shader = _ring_shader
		rm.material_override = rmat
		rm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rm.visible = false
		add_child(rm)
		_rings.append({"node": rm, "mat": rmat, "active": false, "age": 0.0, "dur": 1.0, "owner_id": 0, "owner_special": ""})

	for _i in range(4):
		var ap := AudioStreamPlayer3D.new()
		ap.unit_size = 5.0
		ap.max_distance = 26.0
		add_child(ap)
		_audio.append(ap)


static func _make_mist_quad() -> QuadMesh:
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 64
	gt.height = 64
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = gt
	m.no_depth_test = false
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.16)
	q.material = m
	return q


static func _make_glob_trail(quad: QuadMesh) -> CPUParticles3D:
	# Continuous glowing green mist streaming off the glob along its arc (CPU particles: same on desktop and WebGL2)
	var p := CPUParticles3D.new()
	p.amount = 36
	p.lifetime = 0.55
	p.local_coords = false
	p.emitting = false
	p.mesh = quad
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.05
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.35
	p.gravity = Vector3(0.0, -1.2, 0.0)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.6
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 0.6))
	sc.add_point(Vector2(1.0, 1.8))
	p.scale_amount_curve = sc
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.55, 1.0, 0.20, 0.85))
	ramp.set_color(1, Color(0.20, 0.45, 0.05, 0.0))
	p.color_ramp = ramp
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


func _play_at(stream: AudioStream, pos: Vector3, pitch := 1.0, vol_db := -3.0) -> void:
	if stream == null or _audio.is_empty():
		return
	var ap := _audio[_audio_idx % _audio.size()]
	_audio_idx += 1
	ap.global_position = pos
	ap.stream = stream
	ap.pitch_scale = pitch
	ap.volume_db = vol_db
	ap.play()


func clear_all() -> void:
	for g in _globs:
		_deactivate_glob(g)
	for p in _pools:
		p["active"] = false
		(p["node"] as Node3D).visible = false
	for r in _rings:
		_end_ring(r)


func _deactivate_glob(g: Dictionary) -> void:
	g["active"] = false
	(g["node"] as Node3D).visible = false
	var tr := g["trail"] as CPUParticles3D
	if tr:
		tr.emitting = false
	var lt := g["light"] as OmniLight3D
	if lt:
		lt.visible = false


func spawn_acid_glob(from: Vector3, target_pos: Vector3) -> void:
	# Ballistic lob: pick a flight time from the range, then solve the launch velocity that lands on the target.
	# Slower than before (d / 10.5, 0.55-1.25 s) so a strafe or a step behind cover reliably beats it.
	var slot: Dictionary = {}
	for g in _globs:
		if not bool(g["active"]):
			slot = g
			break
	if slot.is_empty():
		slot = _globs[0]
	var d := from.distance_to(target_pos)
	var t := clampf(d / 10.5, 0.55, 1.25)
	var vel := (target_pos - from - Vector3(0.0, -0.5 * GLOB_GRAVITY * t * t, 0.0)) / t
	slot["active"] = true
	slot["vel"] = vel
	slot["age"] = 0.0
	var n := slot["node"] as MeshInstance3D
	n.global_position = from
	n.visible = true
	var tr := slot["trail"] as CPUParticles3D
	if tr:
		tr.global_position = from
		tr.restart()
		tr.emitting = true
	var lt := slot["light"] as OmniLight3D
	if lt:
		lt.visible = true


func show_slam_telegraph(pos: Vector3, radius: float, dur: float, src: Node = null, src_special: String = "") -> void:
	# Pulsing floor ring that sweeps outward to its full radius exactly when the slam lands.
	# With an owner, the ring is withdrawn the moment that attack stops (shock, parry, death, tank rupture).
	var slot: Dictionary = {}
	for r in _rings:
		if not bool(r["active"]):
			slot = r
			break
	if slot.is_empty():
		slot = _rings[0]
	var n := slot["node"] as MeshInstance3D
	var floor_y := pos.y
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	if space:
		var q := PhysicsRayQueryParameters3D.create(pos + Vector3(0.0, 1.0, 0.0), pos + Vector3(0.0, -2.0, 0.0), 1)
		var res := space.intersect_ray(q)
		if not res.is_empty():
			floor_y = float((res["position"] as Vector3).y)
	n.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3(radius * 2.0, 1.0, radius * 2.0)), Vector3(pos.x, floor_y + 0.03, pos.z))
	n.visible = true
	slot["active"] = true
	slot["age"] = 0.0
	slot["dur"] = maxf(dur, 0.1)
	slot["owner_id"] = src.get_instance_id() if src != null else 0
	slot["owner_special"] = src_special
	(slot["mat"] as ShaderMaterial).set_shader_parameter("progress", 0.0)


## Hides every floor warning ring `src` put down (its slam or pound was cancelled before landing).
func cancel_slam_telegraph(src: Node) -> void:
	if src == null:
		return
	for r in _rings:
		if bool(r["active"]) and int(r.get("owner_id", 0)) == src.get_instance_id():
			_end_ring(r)


func _end_ring(r: Dictionary) -> void:
	r["active"] = false
	r["owner_id"] = 0
	r["owner_special"] = ""
	(r["node"] as Node3D).visible = false


func active_slam_telegraphs(src: Node = null) -> int:
	var n := 0
	for r in _rings:
		if bool(r["active"]) and (src == null or int(r.get("owner_id", 0)) == src.get_instance_id()):
			n += 1
	return n


func _process(delta: float) -> void:
	for r in _rings:
		if not bool(r["active"]):
			continue
		var age := float(r["age"]) + delta
		r["age"] = age
		var dur := float(r["dur"])
		var oid := int(r.get("owner_id", 0))
		if oid != 0 and age < dur - 0.06:
			# The attack that put this ring down stopped before landing: never leave an orphan warning
			var ow := instance_from_id(oid)
			if ow == null or bool(ow.get("dead")) or (str(r.get("owner_special", "")) != "" and str(ow.get("_special")) != str(r["owner_special"])):
				_end_ring(r)
				continue
		var sm := r["mat"] as ShaderMaterial
		sm.set_shader_parameter("progress", clampf(age / dur, 0.0, 1.0))
		sm.set_shader_parameter("pulse", 0.5 + 0.5 * sin(age * (10.0 + 16.0 * age / dur)))
		if age >= dur + 0.12:
			_end_ring(r)


func _physics_process(delta: float) -> void:
	var space := get_world_3d().direct_space_state
	for g in _globs:
		if not bool(g["active"]):
			continue
		var n := g["node"] as MeshInstance3D
		var vel: Vector3 = g["vel"]
		var p0 := n.global_position
		vel.y -= GLOB_GRAVITY * delta
		var p1 := p0 + vel * delta
		g["vel"] = vel
		g["age"] = float(g["age"]) + delta
		var hit_pos := Vector3.ZERO
		var hit_n := Vector3.UP
		var landed := false
		var direct := false
		# Direct hit on the player: segment against the capsule's centre line
		if player and is_instance_valid(player) and not player.dead:
			var c := player.global_position + Vector3(0.0, 0.9, 0.0)
			var seg := p1 - p0
			var tt := clampf((c - p0).dot(seg) / maxf(seg.length_squared(), 0.0001), 0.0, 1.0)
			var closest := p0 + seg * tt
			var dv := closest - c
			if Vector2(dv.x, dv.z).length() < 0.44 and absf(dv.y) < 1.0:
				landed = true
				direct = true
				hit_pos = closest
				hit_n = Vector3.UP
				player.last_hit_by = "SPITTER ACID"
				player.take_damage(GLOB_DIRECT_DMG, p0 - vel.normalized())
				player.apply_slow(0.82, 0.9)
		if not landed and space:
			var q := PhysicsRayQueryParameters3D.create(p0, p1, 1)
			var res := space.intersect_ray(q)
			if not res.is_empty():
				landed = true
				hit_pos = res["position"]
				hit_n = res["normal"]
		if landed or float(g["age"]) > 4.0:
			_deactivate_glob(g)
			if landed:
				_acid_splash(hit_pos, hit_n, direct)
		else:
			n.global_position = p1
			var tr := g["trail"] as CPUParticles3D
			if tr:
				tr.global_position = p1
			# Stretch the glob along its velocity so it reads as a thrown string of bile rather than a ball
			var sp := vel.length()
			if sp > 0.5:
				var fwd := vel / sp
				var up := Vector3.UP if absf(fwd.y) < 0.95 else Vector3.RIGHT
				var bx := up.cross(fwd).normalized()
				var by := fwd.cross(bx).normalized()
				n.global_transform.basis = Basis(bx, by, fwd * clampf(1.0 + sp * 0.11, 1.0, 2.6))

	for p in _pools:
		if not bool(p["active"]):
			continue
		var age := float(p["age"]) + delta
		p["age"] = age
		var dur := float(p["dur"])
		var sm := p["mat"] as ShaderMaterial
		var grow := clampf(age / 0.35, 0.0, 1.0)
		var fade := clampf((dur - age) / 0.8, 0.0, 1.0)
		sm.set_shader_parameter("growth", maxf(0.05, grow * fade))
		# Grace window: the fresh pool flares bright and sizzles before it can hurt anyone
		var flare := 1.0 - smoothstep(0.0, POOL_GRACE + 0.25, age)
		var fl := 0.5 + 0.5 * sin(age * 30.0)
		sm.set_shader_parameter("rim_color", Color(0.34, 0.46, 0.06).lerp(Color(0.55, 0.95, 0.12), flare * (0.6 + 0.4 * fl)))
		if age >= dur:
			p["active"] = false
			(p["node"] as Node3D).visible = false
			continue
		p["puff"] = float(p["puff"]) - delta
		if float(p["puff"]) <= 0.0 and VFXManager.instance:
			p["puff"] = 0.18 if age < POOL_GRACE else 0.45
			var c3: Vector3 = p["pos"]
			var ang := randf() * TAU
			var off := Vector3(cos(ang), 0.0, sin(ang)) * float(p["radius"]) * randf_range(0.1, 0.7) * fade
			VFXManager.instance.spawn_tinted_mist(c3 + off + Vector3(0.0, 0.05, 0.0), Vector3.UP, Color(0.50, 0.92, 0.14, 0.45), 0.35)
		if age < POOL_GRACE:
			continue
		p["tick"] = float(p["tick"]) - delta
		if float(p["tick"]) <= 0.0:
			p["tick"] = POOL_TICK
			if player and is_instance_valid(player) and not player.dead:
				var pp := player.global_position
				var c2: Vector3 = p["pos"]
				if Vector2(pp.x - c2.x, pp.z - c2.z).length() <= float(p["radius"]) * fade and absf(pp.y - c2.y) < 1.2:
					player.last_hit_by = "ACID POOL"
					player.take_damage(POOL_DPS * POOL_TICK, c2)
					player.apply_slow(0.78, 0.6)


func _acid_splash(pos: Vector3, normal: Vector3, direct := false) -> void:
	_play_at(_sfx_sizzle, pos, randf_range(0.92, 1.1), -2.0)
	if VFXManager.instance:
		VFXManager.instance.spawn_tinted_mist(pos + normal * 0.08, normal, Color(0.52, 0.95, 0.14, 0.78), 1.2)
	# A near miss only spatters (no double-dip on a direct hit)
	if not direct and player and is_instance_valid(player) and not player.dead:
		var d := player.global_position.distance_to(pos)
		if d < 1.3:
			player.last_hit_by = "SPITTER ACID"
			player.take_damage(lerpf(5.0, 1.5, d / 1.3), pos)
	if normal.y > 0.6:
		spawn_acid_pool(pos, 1.35, 4.2)


func spawn_acid_pool(pos: Vector3, radius: float, dur: float) -> void:
	var p := _pools[_pool_idx % _pools.size()]
	_pool_idx += 1
	var n := p["node"] as MeshInstance3D
	n.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).rotated(Vector3.UP, randf() * TAU), pos + Vector3(0.0, 0.025, 0.0))
	n.scale = Vector3(radius * 2.3, radius * 2.3, 1.0)
	n.visible = true
	(p["mat"] as ShaderMaterial).set_shader_parameter("seed", randf() * 10.0)
	p["active"] = true
	p["age"] = 0.0
	p["dur"] = dur
	p["radius"] = radius
	p["tick"] = 0.0
	p["puff"] = 0.0
	p["pos"] = pos


func ground_slam(pos: Vector3, radius: float, damage: float, source: Node3D) -> void:
	_play_at(_sfx_slam, pos, randf_range(0.9, 1.05), 2.0)
	if VFXManager.instance:
		for k in range(5):
			var a := TAU * float(k) / 5.0 + randf() * 0.5
			var off := Vector3(cos(a), 0.0, sin(a)) * radius * 0.55
			VFXManager.instance.spawn_tinted_mist(pos + off + Vector3(0.0, 0.08, 0.0), (off.normalized() + Vector3.UP).normalized(), Color(0.62, 0.58, 0.52, 0.55), 1.3)
	if player == null or not is_instance_valid(player) or player.dead:
		return
	var to := player.global_position - pos
	var d := Vector2(to.x, to.z).length()
	player.trauma = minf(1.0, player.trauma + clampf(1.0 - d / (radius * 3.0), 0.0, 0.6))
	if d <= radius and absf(to.y) < 1.4:
		var fall := clampf(1.0 - (d / radius) * 0.5, 0.5, 1.0)
		player.take_damage(damage * fall, source.global_position + Vector3(0.0, 1.2, 0.0) if source else pos)
		var dir := Vector3(to.x, 0.0, to.z).normalized() if d > 0.05 else Vector3.FORWARD
		player.apply_external_impulse(dir * 7.5 * fall + Vector3(0.0, 3.2, 0.0))


func tank_blast(pos: Vector3, radius: float, damage: float, source: Node3D) -> void:
	# Siege Brute's pressure tank lets go: shreds and ignites the crowd around it, hammers the player at close range
	_play_at(_sfx_slam, pos, 0.62, 6.0)
	_play_at(_sfx_sizzle, pos, 0.55, 2.0)
	if VFXManager.instance:
		VFXManager.instance.spawn_muzzle_sparks(pos, Vector3.UP, true)
		for k in range(7):
			var a := TAU * float(k) / 7.0 + randf() * 0.4
			var dir := (Vector3(cos(a), 0.35, sin(a))).normalized()
			VFXManager.instance.spawn_tinted_mist(pos + dir * 0.3, dir, Color(1.0, 0.46, 0.10, 0.85) if k % 2 == 0 else Color(0.92, 0.92, 0.90, 0.7), 1.8)
	var space := get_world_3d().direct_space_state
	for z_raw in ZombieAI._all_zombies.duplicate():
		var oz := z_raw as ZombieAI
		if oz == null or oz == source or not is_instance_valid(oz) or oz.dead:
			continue
		var d := oz.global_position.distance_to(pos)
		if d > radius or absf(oz.global_position.y - pos.y) > 2.8:
			continue
		if space:
			var q := PhysicsRayQueryParameters3D.create(pos, oz.global_position + Vector3(0.0, 0.9, 0.0), 1)
			if not space.intersect_ray(q).is_empty():
				continue
		var falloff := clampf(1.0 - (d / radius) * 0.65, 0.35, 1.0)
		var bdir := (oz.global_position + Vector3(0.0, 1.0, 0.0) - pos).normalized()
		oz.prime_blast_death(bdir, falloff)
		oz.apply_shot([{"zone": "CHEST", "pos": oz.global_position + Vector3(0.0, 1.0, 0.0), "dir": bdir, "dmg": damage * falloff, "dist": d}], 2)
		if not oz.dead:
			oz.apply_burn(4.5, 28.0)
			oz.velocity += bdir * (6.0 * falloff)
	if player == null or not is_instance_valid(player) or player.dead:
		return
	var dp := player.global_position.distance_to(pos)
	player.trauma = minf(1.0, player.trauma + clampf(1.0 - dp / 14.0, 0.15, 0.8))
	if dp <= radius * 0.85:
		var clear := true
		if space:
			var qp := PhysicsRayQueryParameters3D.create(pos, player.global_position + Vector3(0.0, 1.1, 0.0), 1)
			clear = space.intersect_ray(qp).is_empty()
		if clear:
			player.last_hit_by = "TANK BLAST"
			player.take_damage(clampf(46.0 * (1.0 - dp / (radius * 0.85)), 10.0, 46.0), pos)
			var away := Vector3(player.global_position.x - pos.x, 0.0, player.global_position.z - pos.z)
			player.apply_external_impulse((away.normalized() if away.length_squared() > 0.01 else Vector3.FORWARD) * 6.0 + Vector3(0.0, 2.5, 0.0))
	if player.has_method("_spawn_hazard_pool"):
		player._spawn_hazard_pool("frag_flash", pos, 0.32, 3.2)


func scream_wave(pos: Vector3, source: ZombieAI) -> void:
	# Rallies every zombie in earshot and rattles the bodycam if the player is close
	for z_raw in ZombieAI._all_zombies:
		var z := z_raw as ZombieAI
		if is_instance_valid(z) and not z.dead and z != source and z.global_position.distance_to(pos) < 17.0:
			z.enrage(6.5)
	if player and is_instance_valid(player) and not player.dead:
		var d := player.global_position.distance_to(pos)
		if d < 11.0:
			var k := 1.0 - d / 11.0
			player.trauma = minf(1.0, player.trauma + 0.35 + 0.35 * k)
			player.hit_glitch = maxf(player.hit_glitch, 0.22 + 0.3 * k)
			player.ads_lockout = maxf(player.ads_lockout, 0.35 + 0.5 * k)
