extends Node3D
class_name CombatDirector
## Owns the world-space enemy hazards that outlive a single zombie: spitter acid globs and the pools they leave,
## plus the area effects of screams, ground slams (with their floor telegraph rings) and the Siege Brute's tank blast.
## Everything is pooled so a late wave allocates nothing. It also paces the horde (see "Tension director" at the end):
## surges, breathers, dread before flanking packs and arrival beats for specials, all on the GameManager's spawn budget.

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
	_pace_reset()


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
	_tick_pacing(delta)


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


# ---- Tension director (Overnight Wave 3C) ----------------------------------------------------------------------------
# Breathing horde pacing layered on the GameManager's spawn clock. It only ever spends the wave's own budget
# (zombies_to_spawn), never exceeds the live cap by more than the +2 the GM allows its own reinforcements, never
# relocates or despawns a zombie, and stays inert in wave 1, campaign chapters, benchmarks, deterministic captures and
# while the player is down. Extraction windows and living bosses switch it to observe-only.
#   BUILD  - the GM's own cadence while tension accumulates (damage taken, kills, bodies closing in)
#   SURGE  - the horde presses: every spawn gap the GM sets is cut to ~55%
#   RECOIL - a breather: new arrivals are held so the player can reload, heal and reposition
#   DREAD  - arrivals held while the lights die, beacons flare and something sounds off where a pack will come from
#   FLANK  - a coordinated pack arrives out of sight across two or three approach routes at once
# Pushing into the horde while killing breaks a surge early and earns the breather; digging into a dead-end corner for
# too long gets flanked (late waves also close some surges with a pincer). Specials the GM sends in get an arrival
# beat: a hush on the spawn clock, the asylum reacting where they came in, and a sound from that direction.

enum Pace { BUILD, SURGE, RECOIL, DREAD, FLANK }
const PACE_NAMES := ["BUILD", "SURGE", "RECOIL", "DREAD", "FLANK"]
const PACE_HEAVIES := [ZombieAI.Variant.BRUISER, ZombieAI.Variant.BUTCHER, ZombieAI.Variant.SIEGE_BRUTE]
const PACE_BEAT_VARIANTS := [ZombieAI.Variant.BRUISER, ZombieAI.Variant.BUTCHER, ZombieAI.Variant.SIEGE_BRUTE,
	ZombieAI.Variant.SHIELD_TROOPER, ZombieAI.Variant.HELLHOUND, ZombieAI.Variant.SCREAMER, ZombieAI.Variant.SPITTER,
	ZombieAI.Variant.EXPLODER]
const PACE_CLOSE_WALL := 2.6 # m: a ray that hits within this counts as "my back is covered" in the corner probe

var pacing_enabled := true
var pace_verbose := false
var pace_phase: int = Pace.BUILD
var pace_t := 0.0
var pace_intensity := 0.0
var pace_log: Array[String] = []
var pace_stats := {}
var _pace_gm_ref: Node = null
var _pace_wave := -1
var _pace_was_active := false
var _pace_was_passive := false
var _pace_clock := 0.0
var _pace_wave_clock := 0.0
var _pace_dur := 20.0
var _pace_hold_t := 0.0
var _pace_hold_total := 0.0
var _pace_empty_t := 0.0
var _pace_flank_cd := 25.0
var _pace_push_cd := 0.0
var _pace_beat_cd := 0.0
var _pace_scan_t := 0.0
var _pace_probe_t := 0.0
var _pace_last_st := 0.0
var _pace_last_kills := -1
var _pace_last_dmg := -1.0
var _pace_blackout := false
var _pace_seen := {}
var _pace_seen_primed := false
var _pace_pack: Array[Dictionary] = []
var _pace_alive := 0
var _pace_floor := 0.0
var _pace_horde_c := Vector3.ZERO
var _pace_horde_n := 0
var _pace_anchor := Vector3.ZERO
var _pace_anchor_t := 0.0
var _pace_prev_pos := Vector3.ZERO
var _pace_push := 0.0
var _pace_advance := 0.0
var _pace_kill_times: Array[float] = []
var _pace_cornered := false
var _pace_close_dirs := 0
var _pace_reason := ""
var _pace_dread_pts: Array[Vector3] = []
var _pace_cues: Array[Dictionary] = []
var _pace_sfx := {}
var _pace_audio: Array[AudioStreamPlayer3D] = []
var _pace_audio_idx := 0


func _pace_reset() -> void:
	pace_phase = Pace.BUILD
	pace_t = 0.0
	pace_intensity = 0.0
	pace_log.clear()
	pace_stats = {"surges": 0, "recoils": 0, "dreads": 0, "flanks": 0, "flank_spawns": 0, "rallies": 0, "push_breaks": 0,
		"mercy_breaks": 0, "pincers": 0, "camp_punish": 0, "special_beats": 0, "beat_cues": 0, "gm_spawn_cuts": 0,
		"hold_s": 0.0}
	_pace_wave = -1
	_pace_was_active = false
	_pace_was_passive = false
	_pace_clock = 0.0
	_pace_wave_clock = 0.0
	_pace_hold_t = 0.0
	_pace_hold_total = 0.0
	_pace_empty_t = 0.0
	_pace_flank_cd = 25.0
	_pace_push_cd = 0.0
	_pace_beat_cd = 0.0
	_pace_last_kills = -1
	_pace_last_dmg = -1.0
	_pace_blackout = false
	_pace_seen.clear()
	_pace_seen_primed = false
	_pace_pack.clear()
	_pace_anchor_t = 0.0
	_pace_push = 0.0
	_pace_advance = 0.0
	_pace_kill_times.clear()
	_pace_cornered = false
	_pace_dread_pts.clear()
	_pace_cues.clear()


func _pace_gm() -> Node:
	if _pace_gm_ref != null and is_instance_valid(_pace_gm_ref):
		return _pace_gm_ref
	var n := get_parent()
	while n != null:
		if n.has_method("spawn_zombie_at") and n.has_method("max_alive_for_wave"):
			_pace_gm_ref = n
			return n
		n = n.get_parent()
	return null


func _pace_active(gm: Node) -> bool:
	if not pacing_enabled or gm == null or player == null or not is_instance_valid(player) or player.dead:
		return false
	if not bool(gm.get("game_active")) or bool(gm.get("deterministic_mode")) or bool(gm.get("bench_mode")):
		return false
	if gm.get("campaign") != null:
		return false
	return int(gm.get("wave")) >= 2


func _pace_passive(gm: Node) -> bool:
	# Extraction windows and boss fights have their own staging: observe only
	if bool(gm.get("extraction_active")):
		return true
	var bosses = gm.get("bosses")
	if bosses is Array:
		for b in bosses:
			if b != null and is_instance_valid(b) and not bool(b.get("dead")):
				return true
	return false


func _pace_in_mall(gm: Node) -> bool:
	if not gm.has_method("_active_mall_spawns"):
		return false
	var mp = gm.call("_active_mall_spawns")
	var c = gm.get("_mall_centroid")
	return mp is Array and (mp as Array).size() >= 3 and c is Vector3 and player.global_position.distance_to(c) < 44.0


func _pace_k() -> float:
	return clampf(float(_pace_wave - 2) / 8.0, 0.0, 1.0)


func _pace_log_line(msg: String) -> void:
	var line := "t=%.1f w%d %s" % [_pace_clock, _pace_wave, msg]
	pace_log.append(line)
	if pace_log.size() > 80:
		pace_log.pop_front()
	if pace_verbose:
		print("PACE ", line)


func _pace_set(p: int, dur: float, why: String) -> void:
	_pace_log_line("%s -> %s (%s) %.1fs i=%.2f" % [PACE_NAMES[pace_phase], PACE_NAMES[p], why, dur, pace_intensity])
	pace_phase = p
	pace_t = 0.0
	_pace_dur = dur
	match p:
		Pace.SURGE:
			pace_stats["surges"] = int(pace_stats.get("surges", 0)) + 1
		Pace.RECOIL:
			pace_stats["recoils"] = int(pace_stats.get("recoils", 0)) + 1
		Pace.DREAD:
			pace_stats["dreads"] = int(pace_stats.get("dreads", 0)) + 1


func _pace_build_dur() -> float:
	return lerpf(22.0, 13.0, _pace_k()) * randf_range(0.85, 1.15)


func _pace_begin_wave(gm: Node, w: int) -> void:
	if pace_stats.is_empty():
		_pace_reset()
	_pace_wave = w
	_pace_wave_clock = 0.0
	_pace_hold_total = 0.0
	_pace_hold_t = 0.0
	_pace_flank_cd = maxf(_pace_flank_cd, 25.0)
	pace_intensity *= 0.3
	_pace_last_st = float(gm.get("spawn_timer"))
	_pace_anchor = player.global_position
	_pace_anchor_t = 0.0
	_pace_prev_pos = player.global_position
	_pace_set(Pace.BUILD, _pace_build_dur(), "wave %d start" % w)


func _tick_pacing(delta: float) -> void:
	var gm := _pace_gm()
	var active := _pace_active(gm)
	_pace_scan_t -= delta
	var scan := _pace_scan_t <= 0.0
	if scan:
		_pace_scan_t = 0.1
	if not active:
		if _pace_was_active:
			_pace_log_line("inert")
			_pace_was_active = false
		if scan and gm != null:
			_pace_scan_zombies(gm, false, 0.1)
		return
	var w := int(gm.get("wave"))
	if w != _pace_wave or not _pace_was_active:
		_pace_begin_wave(gm, w)
	_pace_was_active = true
	_pace_clock += delta
	_pace_wave_clock += delta
	pace_t += delta
	_pace_flank_cd -= delta
	_pace_push_cd -= delta
	_pace_beat_cd -= delta
	_pace_hold_t = maxf(0.0, _pace_hold_t - delta)
	var ppos := player.global_position
	if scan:
		_pace_scan_zombies(gm, true, 0.1)
	_pace_sense(gm, delta, ppos)
	_pace_run_cues(ppos)
	var passive := _pace_passive(gm)
	if passive != _pace_was_passive:
		_pace_was_passive = passive
		_pace_log_line("observe-only" if passive else "directing")
		if passive and pace_phase != Pace.BUILD:
			_pace_set(Pace.BUILD, _pace_build_dur(), "boss / extraction")
	if passive:
		_pace_pack.clear()
		_pace_last_st = float(gm.get("spawn_timer"))
		return
	_pace_step(gm, ppos, w)
	_pace_run_pack(gm, ppos, w)
	_pace_drive_clock(gm, delta)


func _pace_sense(gm: Node, delta: float, ppos: Vector3) -> void:
	# Tension: damage taken and kills push it up, bodies within 7 m hold a floor under it, quiet lets it drain
	var dmg_v = player.get("damage_taken_total")
	var dmg_total := float(dmg_v) if dmg_v != null else 0.0
	if _pace_last_dmg < 0.0:
		_pace_last_dmg = dmg_total
	var dmg := maxf(0.0, dmg_total - _pace_last_dmg)
	_pace_last_dmg = dmg_total
	pace_intensity += dmg / maxf(1.0, float(player.max_health)) * 1.6
	var kills := int(gm.get("kills"))
	if _pace_last_kills < 0:
		_pace_last_kills = kills
	var dk := clampi(kills - _pace_last_kills, 0, 12)
	_pace_last_kills = kills
	for _i in range(dk):
		_pace_kill_times.append(_pace_clock)
	while not _pace_kill_times.is_empty() and _pace_kill_times[0] < _pace_clock - 12.0:
		_pace_kill_times.pop_front()
	pace_intensity += 0.03 * float(dk)
	if pace_intensity < _pace_floor:
		pace_intensity = move_toward(pace_intensity, _pace_floor, delta * 0.5)
	else:
		pace_intensity = move_toward(pace_intensity, _pace_floor, delta * (0.03 if pace_phase == Pace.SURGE else 0.07))
	pace_intensity = clampf(pace_intensity, 0.0, 1.5)
	# Camping: how long the player has held one spot
	var flat := Vector3(ppos.x - _pace_anchor.x, 0.0, ppos.z - _pace_anchor.z)
	if flat.length() > 4.0 or absf(ppos.y - _pace_anchor.y) > 1.6:
		_pace_anchor = ppos
		_pace_anchor_t = 0.0
		_pace_cornered = false
	else:
		_pace_anchor_t += delta
	# Pushing: ground covered toward the bodies the player is facing (backing off counts against it) plus every kill made
	# on the advance (net forward movement over the last ~1.5 s); drains ~10%/s. Only the forward cone counts, so a pack
	# closing in from behind never reads as the player advancing on it, and holding still while firing is not a push.
	var mv := Vector3(ppos.x - _pace_prev_pos.x, 0.0, ppos.z - _pace_prev_pos.z)
	_pace_prev_pos = ppos
	var toward := 0.0
	if mv.length() < 3.0 and _pace_horde_n > 0:
		var to_h := Vector3(_pace_horde_c.x - ppos.x, 0.0, _pace_horde_c.z - ppos.z)
		if to_h.length() > 1.0:
			toward = mv.dot(to_h.normalized())
			_pace_push += toward if toward > 0.0 else toward * 0.6
	_pace_advance = _pace_advance * exp(-delta / 1.5) + toward
	if dk > 0 and _pace_advance > 0.8:
		_pace_push += float(dk)
	_pace_push = maxf(0.0, _pace_push - _pace_push * 0.1 * delta)
	# Corner probe: only once the player has settled somewhere
	_pace_probe_t -= delta
	if _pace_probe_t <= 0.0:
		_pace_probe_t = 0.5
		if _pace_anchor_t >= 4.0:
			_pace_probe_corner(ppos)
		else:
			_pace_cornered = false


func _pace_probe_corner(ppos: Vector3) -> void:
	# Eight chest-height rays: a single contiguous arc of 4+ walls within 2.6 m means the player's back is in a corner
	# or a dead end (a flat wall gives 3, a corridor gives two separate arcs)
	if not is_inside_tree():
		return
	var space := get_world_3d().direct_space_state
	if space == null:
		return
	var o := ppos + Vector3(0.0, 1.1, 0.0)
	var close: Array[bool] = []
	var n_close := 0
	for i in range(8):
		var a := TAU * float(i) / 8.0
		var q := PhysicsRayQueryParameters3D.create(o, o + Vector3(cos(a), 0.0, sin(a)) * PACE_CLOSE_WALL, 1)
		var hit := space.intersect_ray(q)
		close.append(not hit.is_empty())
		if not hit.is_empty():
			n_close += 1
	var arcs := 0
	for i in range(8):
		if close[i] and not close[(i + 7) % 8]:
			arcs += 1
	_pace_close_dirs = n_close
	_pace_cornered = n_close >= 8 or (n_close >= 4 and arcs == 1)


func _pace_pushing() -> bool:
	return _pace_push >= 7.0 and _pace_kill_times.size() >= 3


func _pace_health_frac() -> float:
	return clampf(float(player.health) / maxf(1.0, float(player.max_health)), 0.0, 1.0)


func _pace_step(gm: Node, ppos: Vector3, w: int) -> void:
	var k := _pace_k()
	var budget := int(gm.get("zombies_to_spawn"))
	var blackout := float(gm.get("blackout_t")) > 0.0
	# A grid blackout is the surge; its end is the breather
	if blackout and not _pace_blackout:
		_pace_blackout = true
		if pace_phase != Pace.DREAD:
			_pace_set(Pace.SURGE, maxf(8.0, float(gm.get("blackout_t"))), "grid blackout")
		return
	if _pace_blackout and not blackout:
		_pace_blackout = false
		_pace_set(Pace.RECOIL, 6.0, "grid restored")
		return
	var camp_need := lerpf(18.0, 11.0, k)
	var camping := _pace_cornered and _pace_anchor_t >= camp_need
	var can_flank := _pace_flank_cd <= 0.0 and _pace_health_frac() > 0.25 and not _pace_in_mall(gm)
	match pace_phase:
		Pace.BUILD:
			if camping and can_flank:
				_pace_begin_dread(gm, ppos, "camping %.0fs in a corner" % _pace_anchor_t)
			elif pace_t >= 4.0 and (pace_t >= _pace_dur or pace_intensity >= 0.65) and not blackout:
				_pace_set(Pace.SURGE, lerpf(10.0, 16.0, k) * randf_range(0.85, 1.15), "tension %.2f" % pace_intensity if pace_intensity >= 0.65 else "build elapsed")
		Pace.SURGE:
			if camping and can_flank:
				_pace_begin_dread(gm, ppos, "camping %.0fs in a corner" % _pace_anchor_t)
			elif blackout:
				pass
			elif pace_t >= 3.0 and _pace_pushing() and _pace_push_cd <= 0.0:
				_pace_push_cd = 40.0
				_pace_flank_cd = maxf(_pace_flank_cd, 20.0)
				pace_stats["push_breaks"] = int(pace_stats.get("push_breaks", 0)) + 1
				_pace_set(Pace.RECOIL, lerpf(8.0, 6.0, k), "player pushing %.1f / %d kills" % [_pace_push, _pace_kill_times.size()])
				_pace_toast("MOMENTUM — THE HORDE IS FALTERING", true)
			elif _pace_health_frac() < 0.3 and pace_t >= 2.0:
				pace_stats["mercy_breaks"] = int(pace_stats.get("mercy_breaks", 0)) + 1
				_pace_set(Pace.RECOIL, lerpf(7.5, 5.0, k) + 3.0, "mercy hp %.0f%%" % (_pace_health_frac() * 100.0))
			elif pace_t >= _pace_dur or (pace_intensity >= 0.95 and pace_t >= 5.0):
				# Late waves close some surges with a pincer from two directions instead of letting them simply ebb
				if w >= 6 and can_flank and budget >= 3 and randf() < 0.3:
					pace_stats["pincers"] = int(pace_stats.get("pincers", 0)) + 1
					_pace_begin_dread(gm, ppos, "pincer")
				else:
					_pace_set(Pace.RECOIL, lerpf(7.5, 5.0, k) * randf_range(0.9, 1.1), "surge spent" if pace_t >= _pace_dur else "peak %.2f" % pace_intensity)
		Pace.RECOIL:
			if pace_t >= _pace_dur:
				_pace_set(Pace.BUILD, _pace_build_dur(), "breather over")
			elif _pace_alive == 0 and budget > 0 and pace_t >= 2.5:
				_pace_set(Pace.BUILD, _pace_build_dur(), "arena empty")
		Pace.DREAD:
			if pace_t >= _pace_dur:
				pace_phase = Pace.FLANK
				_pace_do_flank(gm, ppos, w)
		Pace.FLANK:
			_pace_set(Pace.BUILD, _pace_build_dur() * 0.6, "pack in")


func _pace_drive_clock(gm: Node, delta: float) -> void:
	var budget := int(gm.get("zombies_to_spawn"))
	var st := float(gm.get("spawn_timer"))
	var reset := st > _pace_last_st + 0.02
	if budget <= 0:
		_pace_last_st = st
		_pace_empty_t = 0.0
		return
	if _pace_alive == 0:
		_pace_empty_t += delta
	else:
		_pace_empty_t = 0.0
	var hold := pace_phase == Pace.RECOIL or pace_phase == Pace.DREAD or _pace_hold_t > 0.0
	if hold:
		# Never let a hush starve the arena: an empty map or holds past ~35% of the wave release the clock
		if _pace_empty_t > 2.5 or _pace_hold_total > maxf(12.0, _pace_wave_clock * 0.35):
			hold = false
	if hold:
		st = maxf(st, 0.2)
		_pace_hold_total += delta
		pace_stats["hold_s"] = snappedf(float(pace_stats.get("hold_s", 0.0)) + delta, 0.01)
	elif pace_phase == Pace.SURGE and reset and st >= 0.6:
		st = maxf(0.35, st * 0.55)
		pace_stats["gm_spawn_cuts"] = int(pace_stats.get("gm_spawn_cuts", 0)) + 1
	gm.set("spawn_timer", st)
	_pace_last_st = st


func _pace_scan_zombies(gm: Node, act: bool, _dt: float) -> void:
	var seen := {}
	var fresh: Array[ZombieAI] = []
	var close := 0
	var alive := 0
	var c := Vector3.ZERO
	var cn := 0
	var has_p := player != null and is_instance_valid(player)
	var ppos := player.global_position if has_p else Vector3.ZERO
	var fwd := Vector3.ZERO
	if has_p and player.camera:
		fwd = -player.camera.global_transform.basis.z
		fwd.y = 0.0
		fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.ZERO
	for z_raw in ZombieAI._all_zombies:
		if not is_instance_valid(z_raw):
			continue
		var z := z_raw as ZombieAI
		if z == null or z.dead or z.is_queued_for_deletion():
			continue
		var id := z.get_instance_id()
		seen[id] = true
		if not _pace_seen.has(id):
			fresh.append(z)
		alive += 1
		var d := z.global_position.distance_to(ppos)
		if d < 7.0:
			close += 1
		if d < 26.0 and d > 0.5:
			var flat := Vector3(z.global_position.x - ppos.x, 0.0, z.global_position.z - ppos.z)
			if fwd != Vector3.ZERO and flat.length() > 0.3 and fwd.dot(flat.normalized()) > 0.5:
				c += z.global_position
				cn += 1
	_pace_seen = seen
	_pace_alive = alive
	_pace_floor = minf(1.0, float(close) * 0.13)
	_pace_horde_c = c / float(cn) if cn > 0 else ppos
	_pace_horde_n = cn
	# The first scan after a reset only learns who is already out there: none of them is an arrival
	var primed := _pace_seen_primed
	_pace_seen_primed = true
	if not act or not primed or _pace_passive(gm) or pace_phase == Pace.DREAD:
		return
	for z in fresh:
		if _pace_beat_cd > 0.0:
			break
		if not z.is_boss and z.variant in PACE_BEAT_VARIANTS:
			_pace_special_beat(gm, z)


func _pace_special_beat(gm: Node, z: ZombieAI) -> void:
	# Distinct arrival per archetype: heavies hush the spawn clock longest and announce themselves with a slam and a growl
	var v: int = z.variant
	var strength := 0.6
	var hold := 0.0
	var key := ""
	var pitch := 1.0
	var follow := ""
	if v in PACE_HEAVIES:
		strength = 1.35
		hold = 2.8
		key = "slam"
		pitch = 0.78
		follow = "growl"
	elif v == ZombieAI.Variant.SHIELD_TROOPER:
		strength = 0.9
		hold = 1.8
		key = "slam"
		pitch = 1.18
	elif v == ZombieAI.Variant.HELLHOUND:
		strength = 1.0
		hold = 1.6
		key = "bark"
		pitch = 0.84
	elif v == ZombieAI.Variant.SCREAMER:
		strength = 0.85
		hold = 1.4
	var cues := 0
	var w = gm.get("world")
	if w != null and is_instance_valid(w) and w.has_method("stage_arrival_cue"):
		cues = int(w.call("stage_arrival_cue", z.global_position, strength))
	if hold > 0.0:
		_pace_hold_t = maxf(_pace_hold_t, hold)
	if key != "":
		_pace_queue_cue(0.0, key, z.global_position, pitch, -2.0)
	if follow != "":
		_pace_queue_cue(1.3, follow, z.global_position, 0.72, -3.0)
	_pace_beat_cd = 7.0
	pace_stats["special_beats"] = int(pace_stats.get("special_beats", 0)) + 1
	pace_stats["beat_cues"] = int(pace_stats.get("beat_cues", 0)) + cues
	_pace_log_line("beat %s cues=%d hold=%.1f" % [ZombieAI.Variant.keys()[v], cues, hold])


func _pace_begin_dread(gm: Node, ppos: Vector3, why: String) -> void:
	_pace_reason = why
	_pace_dread_pts = _pace_pick_flank_points(gm, ppos, 3)
	if _pace_dread_pts.is_empty():
		_pace_flank_cd = 8.0
		_pace_log_line("dread skipped: no hidden approach (%s)" % why)
		return
	_pace_set(Pace.DREAD, 3.2, why)
	var w = gm.get("world")
	for i in range(mini(2, _pace_dread_pts.size())):
		var p := _pace_dread_pts[i]
		if w != null and is_instance_valid(w) and w.has_method("stage_arrival_cue"):
			pace_stats["beat_cues"] = int(pace_stats.get("beat_cues", 0)) + int(w.call("stage_arrival_cue", p, 0.9))
		_pace_queue_cue(0.25 + 1.1 * float(i), "growl", p, randf_range(0.82, 0.95), -3.0)
	_pace_queue_cue(2.2, "shriek" if int(gm.get("wave")) >= 3 else "slam", _pace_dread_pts[0], 0.9, -4.0)


func _pace_do_flank(gm: Node, ppos: Vector3, w: int) -> void:
	var camp := _pace_reason.begins_with("camping")
	var want := clampi(2 + w / 3, 3, 5)
	var budget := int(gm.get("zombies_to_spawn"))
	var cap := int(gm.call("max_alive_for_wave", w)) + 2
	var room := cap - int(gm.call("get_living_zombies"))
	var n := mini(want, mini(budget, room))
	var spawned := 0
	var queued := 0
	if n >= 1:
		# Re-pick at the moment of arrival: anything the player turned to face during the dread is no longer used.
		# The first body on each route comes in now; the rest of the pack follows down the same routes ~1 s apart.
		var pts := _pace_pick_flank_points(gm, ppos, n)
		for i in range(mini(n, pts.size() * 3)):
			var sp := pts[i % pts.size()]
			if i < pts.size():
				if _pace_spawn_flanker(gm, sp, _pace_flank_variant(i, w), ppos, cap):
					spawned += 1
			else:
				_pace_pack.append({"pos": sp, "v": _pace_flank_variant(i, w), "at": _pace_clock + 0.9 * float(i / pts.size()) + 0.25 * float(i % pts.size()),
					"until": _pace_clock + 8.0})
				queued += 1
	if spawned > 0:
		pace_stats["flanks"] = int(pace_stats.get("flanks", 0)) + 1
		if camp:
			pace_stats["camp_punish"] = int(pace_stats.get("camp_punish", 0)) + 1
			_pace_toast("MOVEMENT ON YOUR FLANK — DON'T GET PINNED", false)
		_pace_log_line("flank x%d now + %d following (%s)" % [spawned, queued, _pace_reason])
	if spawned + queued < 2:
		# Too little budget (or no hidden route) for a pack: the bodies already out there converge on the player too
		var rallied := 0
		var by_d: Array = []
		for z_raw in ZombieAI._all_zombies:
			if not is_instance_valid(z_raw):
				continue
			var z := z_raw as ZombieAI
			if z.dead or z.is_boss or z.variant in PACE_HEAVIES:
				continue
			var d := z.global_position.distance_to(ppos)
			if d < 40.0:
				by_d.append([d, z])
		by_d.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
		for i in range(mini(4, by_d.size())):
			(by_d[i][1] as ZombieAI).enrage(6.0)
			rallied += 1
		pace_stats["rallies"] = int(pace_stats.get("rallies", 0)) + 1
		_pace_log_line("rally x%d (%s)" % [rallied, _pace_reason])
	_pace_flank_cd = 40.0
	_pace_anchor_t = 0.0
	_pace_set(Pace.BUILD, _pace_build_dur() * 0.6, "pack in")


func _pace_spawn_flanker(gm: Node, sp: Vector3, v: int, ppos: Vector3, cap: int) -> bool:
	if int(gm.get("zombies_to_spawn")) <= 0 or int(gm.call("get_living_zombies")) >= cap:
		return false
	gm.set("zombies_to_spawn", int(gm.get("zombies_to_spawn")) - 1)
	var z = gm.call("spawn_zombie_at", sp, v, atan2(ppos.x - sp.x, ppos.z - sp.z), true)
	if z == null or not is_instance_valid(z):
		return false
	_pace_seen[z.get_instance_id()] = true
	z.enrage(5.0)
	pace_stats["flank_spawns"] = int(pace_stats.get("flank_spawns", 0)) + 1
	return true


func _pace_run_pack(gm: Node, ppos: Vector3, w: int) -> void:
	# Followers of a flanking pack: each waits until its route's spawn point is clear and still out of sight
	if _pace_pack.is_empty():
		return
	var cap := int(gm.call("max_alive_for_wave", w)) + 2
	var cam: Camera3D = player.camera
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	var i := 0
	while i < _pace_pack.size():
		var f: Dictionary = _pace_pack[i]
		if float(f["at"]) > _pace_clock:
			i += 1
			continue
		var sp: Vector3 = f["pos"]
		if _pace_clock > float(f["until"]) or int(gm.get("zombies_to_spawn")) <= 0:
			_pace_pack.remove_at(i)
			continue
		if _pace_point_occupied(sp) or not _pace_point_hidden(sp, cam, space) or ppos.distance_to(sp) < 9.0:
			f["at"] = _pace_clock + 0.5
			i += 1
			continue
		_pace_pack.remove_at(i)
		_pace_spawn_flanker(gm, sp, int(f["v"]), ppos, cap)


func _pace_point_occupied(sp: Vector3) -> bool:
	for z_raw in ZombieAI._all_zombies:
		if is_instance_valid(z_raw) and not (z_raw as ZombieAI).dead and (z_raw as ZombieAI).global_position.distance_to(sp) < 2.4:
			return true
	return false


func _pace_point_hidden(sp: Vector3, cam: Camera3D, space: PhysicsDirectSpaceState3D) -> bool:
	var head := sp + Vector3(0.0, 1.25, 0.0)
	if cam == null or not cam.is_position_in_frustum(head):
		return true
	if space == null:
		return false
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, head, 1)
	return not space.intersect_ray(q).is_empty()


func _pace_flank_variant(i: int, w: int) -> ZombieAI.Variant:
	var r := randf()
	if w >= 3:
		if i == 0 or r < 0.3:
			return ZombieAI.Variant.RUNNER
		return ZombieAI.Variant.TACTICAL_SOLDIER if r < 0.62 else ZombieAI.Variant.ASYLUM_PATIENT
	return ZombieAI.Variant.TACTICAL_SOLDIER if r < 0.4 else ZombieAI.Variant.ASYLUM_PATIENT


func _pace_pick_flank_points(gm: Node, ppos: Vector3, want: int) -> Array[Vector3]:
	# Hidden spawn points 10.5-36 m out (the GM's own indoor fairness floor), scored toward the edges of and behind the
	# player's view, spread across up to three approach bearings at least 50 degrees apart so the pack converges from
	# different routes at once
	var out: Array[Vector3] = []
	var w = gm.get("world")
	if w == null or not is_instance_valid(w):
		return out
	var pts = w.get("spawn_points")
	if not (pts is Array) or (pts as Array).is_empty():
		return out
	var cam: Camera3D = player.camera
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	var fwd := (-cam.global_transform.basis.z) if cam else (-player.global_transform.basis.z)
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var cands: Array[Dictionary] = []
	for sp_v in pts:
		var sp: Vector3 = sp_v
		var d := ppos.distance_to(sp)
		if d < 10.5 or d > 36.0:
			continue
		if _pace_point_occupied(sp) or not _pace_point_hidden(sp, cam, space):
			continue # taken, or in plain view: a pack never pops in on screen
		var dir := Vector3(sp.x - ppos.x, 0.0, sp.z - ppos.z)
		if dir.length() < 0.5:
			continue
		dir = dir.normalized()
		var off := rad_to_deg(acos(clampf(fwd.dot(dir), -1.0, 1.0)))
		cands.append({"pos": sp, "dir": dir, "score": off * 0.5 - absf(d - 18.0) * 1.2 + randf_range(-5.0, 5.0)})
	if cands.is_empty():
		return out
	cands.sort_custom(func(a, b): return float(a["score"]) > float(b["score"]))
	var cos_sep := cos(deg_to_rad(50.0))
	var routes: Array[Dictionary] = []
	for c in cands:
		var ok := true
		for r in routes:
			if (r["dir"] as Vector3).dot(c["dir"] as Vector3) > cos_sep:
				ok = false
				break
		if ok:
			routes.append(c)
			if routes.size() >= 3:
				break
	var used := {}
	for r in routes:
		if out.size() >= want:
			break
		out.append(r["pos"])
		used[r["pos"]] = true
	# Fill the rest of the pack along the chosen routes (each spawn point used once), then anywhere hidden
	for pass_i in range(2):
		for c in cands:
			if out.size() >= want:
				break
			if used.has(c["pos"]):
				continue
			var near_route := pass_i == 1
			for r in routes:
				if (r["dir"] as Vector3).dot(c["dir"] as Vector3) > cos(deg_to_rad(35.0)):
					near_route = true
					break
			if near_route:
				out.append(c["pos"])
				used[c["pos"]] = true
	return out


func _pace_queue_cue(delay: float, key: String, from_pos: Vector3, pitch: float, vol_db: float) -> void:
	_pace_cues.append({"at": _pace_clock + delay, "key": key, "pos": from_pos, "pitch": pitch, "vol": vol_db})


func _pace_run_cues(ppos: Vector3) -> void:
	var i := 0
	while i < _pace_cues.size():
		var c: Dictionary = _pace_cues[i]
		if float(c["at"]) > _pace_clock:
			i += 1
			continue
		_pace_cues.remove_at(i)
		var s := _pace_stream(str(c["key"]))
		if s == null:
			continue
		# Sounded from the source's bearing but pulled in to <= 15 m so it carries through the halls
		var src: Vector3 = c["pos"]
		var to := Vector3(src.x - ppos.x, 0.0, src.z - ppos.z)
		var d := to.length()
		var at := ppos + (to / d * minf(d * 0.75, 15.0) if d > 0.5 else Vector3.ZERO) + Vector3(0.0, 1.2, 0.0)
		if _pace_audio.is_empty():
			for _k in range(2):
				var ap := AudioStreamPlayer3D.new()
				ap.unit_size = 7.0
				ap.max_distance = 45.0
				add_child(ap)
				_pace_audio.append(ap)
		var p := _pace_audio[_pace_audio_idx % _pace_audio.size()]
		_pace_audio_idx += 1
		p.global_position = at
		p.stream = s
		p.pitch_scale = float(c["pitch"])
		p.volume_db = float(c["vol"])
		p.play()


func _pace_stream(key: String) -> AudioStream:
	if _pace_sfx.has(key):
		return _pace_sfx[key]
	var path := ""
	match key:
		"slam":
			path = "res://assets/audio/door_slam_heavy.wav"
		"growl":
			path = "res://assets/audio/zombie_growl_b.wav" if ResourceLoader.exists("res://assets/audio/zombie_growl_b.wav") else "res://assets/audio/zombie_growl.wav"
		"bark":
			path = "res://assets/audio/dog_bark.wav"
		"shriek":
			path = "res://assets/audio/runner_shriek_a.wav"
	var s: AudioStream = (load(path) as AudioStream) if path != "" and ResourceLoader.exists(path) else null
	_pace_sfx[key] = s
	return s


func _pace_toast(msg: String, good: bool) -> void:
	var gm := _pace_gm()
	var hud = gm.get("hud") if gm != null else null
	if hud != null and is_instance_valid(hud) and hud.has_method("show_toast"):
		hud.show_toast(msg, 3.0, good)


## Live state of the tension director (verification harnesses and the debug overlay).
func pacing_report() -> Dictionary:
	return {"phase": PACE_NAMES[pace_phase], "phase_t": snappedf(pace_t, 0.1), "intensity": snappedf(pace_intensity, 0.01),
		"wave": _pace_wave, "active": _pace_was_active, "observe_only": _pace_was_passive, "anchor_t": snappedf(_pace_anchor_t, 0.1),
		"cornered": _pace_cornered, "close_dirs": _pace_close_dirs, "push": snappedf(_pace_push, 0.1),
		"recent_kills": _pace_kill_times.size(), "hold_total": snappedf(_pace_hold_total, 0.1), "flank_cd": snappedf(_pace_flank_cd, 0.1),
		"stats": pace_stats.duplicate(), "log": pace_log.duplicate()}
