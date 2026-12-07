class_name VFXManager
extends Node3D

static var instance: VFXManager = null
static var _cached_gore_drop: ImageTexture = null
static var _cached_gore_streak: ImageTexture = null

const _PREFETCH_PATHS := [
	"res://assets/textures/blood_decal.png",
	"res://assets/textures/blood_decal_normal.png",
	"res://assets/textures/blood_decal_orm.png",
	"res://assets/textures/blood_mist.png",
	"res://assets/textures/blood_arrival_noise.png",
	"res://assets/textures/bullet_hole.png",
	"res://assets/textures/bullet_hole_normal.png",
	"res://assets/textures/bullet_hole_orm.png",
	"res://assets/textures/wood_hole_albedo.png",
	"res://assets/textures/wood_hole_normal.png",
	"res://assets/textures/smoke_puff.png",
	"res://assets/textures/spark_streak.png",
	"res://assets/audio/impact_hard.wav",
	"res://shaders/soft_lit_particle.gdshader",
	"res://shaders/blood_pool.gdshader",
]

static func prefetch_resources() -> void:
	if OS.has_feature("web"):
		return
	for p: String in _PREFETCH_PATHS:
		TextureDedup.prefetch(p)

static func release_static_caches() -> void:
	_cached_gore_drop = null
	_cached_gore_streak = null

const MAX_BLOOD_DECALS := 56
const MAX_BLOOD_POOLS := 20
const MAX_IMPACT_DECALS := 64
const POOL_BLOOD_MIST := 14
const POOL_BLOOD_STREAKS := 14
const POOL_TISSUE_CHUNKS := 10
const POOL_IMPACT_DUST := 10
const POOL_IMPACT_CHIPS := 8
const POOL_METAL_SPARKS := 6
const POOL_MUZZLE_SPARKS := 4
const POOL_AUDIO_PLAYERS := 6

var _tex_blood_decal: Texture2D
var _tex_blood_decal_n: Texture2D
var _tex_blood_decal_orm: Texture2D
var _tex_blood_mist: Texture2D
var _tex_blood_arrival: Texture2D
var _tex_bullet_hole: Texture2D
var _tex_bullet_hole_n: Texture2D
var _tex_bullet_hole_orm: Texture2D
var _tex_wood_hole: Texture2D
var _tex_wood_hole_n: Texture2D
var _tex_smoke_puff: Texture2D
var _tex_spark_streak: Texture2D
var _tex_gore_drop: ImageTexture # wet arterial droplet (irregular round mask + glossy crimson body)
var _tex_gore_streak: ImageTexture # stretched teardrop splash streak
var _sfx_impact_hard: AudioStream

var _soft_lit_shader: Shader
var _blood_pool_shader: Shader

var _blood_decals: Array[Decal] = []
var _blood_decal_idx := 0
var _blood_splats: Array[MeshInstance3D] = []

var _impact_decals: Array[Decal] = []
var _impact_decal_idx := 0

var _blood_pools: Array[Dictionary] = []
var _blood_pool_idx := 0
var _active_pool_growths: Array[Dictionary] = []

var _mist_pool: Array[GPUParticles3D] = []
var _mist_idx := 0
var _streak_pool: Array[GPUParticles3D] = []
var _streak_idx := 0
var _chunk_pool: Array[GPUParticles3D] = []
var _chunk_idx := 0
var _dust_pool: Array[GPUParticles3D] = []
var _dust_idx := 0
var _chip_pool: Array[GPUParticles3D] = []
var _chip_idx := 0
var _chip_mesh_stone: BoxMesh
var _chip_mesh_masonry: BoxMesh
var _chip_mesh_wood: BoxMesh
var _spark_pool: Array[GPUParticles3D] = []
var _spark_idx := 0
var _muzzle_spark_pool: Array[GPUParticles3D] = []
var _muzzle_spark_idx := 0
var _audio_pool: Array[AudioStreamPlayer3D] = []
var _audio_idx := 0
# WebGL2 / Compatibility burning-body firelight: no light per burning zombie there (cost, and the 8-lights-per-mesh cap),
# so the two burning bodies nearest the camera share two pooled unshadowed spots (see report_burning)
const COMPAT_BURN_LIGHTS := 2
var _burn_lights: Array[SpotLight3D] = []
var _burn_light_owners := PackedInt64Array()
var _burners: Dictionary = {} # instance id -> [world centre of the flames, strength 0..1.1, ticks_msec reported]
var burn_light_energy := 22.0 # fitted at 2.4 m in the lobby against the Forward+ per-body omni (frame / floor means)
var burn_light_range := 7.0

# ---- Atmosphere & impact layers (beam dust, hot embers, lingering dust / gunsmoke, pool ageing) ----
const BEAM_MOTES_DESKTOP := 900
const BEAM_MOTES_WEB := 300 # WebGL2: a third of the specks, same look per speck
const MOTE_FIELD_HALF := 2.2 # metres: the speck field wraps round a box this far each side of a point ahead of the lens
## Weapon-light energy at which the beam dust and haze are fully lit: the lamp runs 21-34 in the campaign and 28-52 in
## horde tunnels, so this is "lamp on"; sputter, battery dips and the iris wall-dim fall below it
const LAMP_ENERGY_REF := 22.0
## Speck brightness (calibrated on both renderers in the Ch1 crypt: a sparse glitter in the beam, never snow)
const MOTE_GAIN := 20.0
const EMBERS_DESKTOP := 72
const EMBERS_WEB := 22
const POOL_AGE_SECONDS := 150.0 # a fresh pool skins over in about two and a half minutes
const POOL_AGE_DELAY := 12.0 # and stays fully wet this long first
const BEAM_CLIP_RAYS := 5
var _is_web := false
var _is_compat := false
var _player_ref: Node3D = null
var _motes_mmi: MultiMeshInstance3D = null
var _motes_mat: ShaderMaterial = null
var _ember_mmi: MultiMeshInstance3D = null
var _ember_mm: MultiMesh = null
var _ember_cap := 0
## Live embers: {p: Vector3, v: Vector3, age, life, floor, drift (rising fire ember instead of a bouncing fragment),
## size, seed}
var _embers: Array[Dictionary] = []
var _haze_pool: Array[GPUParticles3D] = [] # slow lingering plaster / concrete dust after a hit
var _haze_idx := 0
var _gunsmoke_pool: Array[GPUParticles3D] = [] # the cloud a long burst leaves hanging in the beam
var _gunsmoke_idx := 0
var _blood_puff_pool: Array[GPUParticles3D] = [] # the soft crimson aerosol a hit throws back toward the shooter
var _blood_puff_idx := 0
var _last_shots := -1
var _shot_stamps: Array[float] = []
var _burst_heat := 0.0
var _smoke_cd := 0.0
var _hz_seen: Dictionary = {} # hazard key -> seconds since it was seen (new frag blasts / fires throw embers)
var _hz_scan_t := 0.0
var _fire_ember_t := 0.0
var _pool_age_t := 0.0
var _beam_steps_set := false
var _motes_warm_frames := 0
var _clip_planes := PackedVector4Array()
var _air := 1.0
var _lamp_k := 0.0
var _air_t := 0.0
var _thin_beam: MeshInstance3D = null # desktop campaign: the haze cone drawn where the engine fog is too thin to show a shaft
var _thin_air := 0.0
var _thin_air_t := 0.0
var defer_pool_init: bool = false
var _pools_ready: bool = false

func _enter_tree() -> void:
	instance = self

func _exit_tree() -> void:
	if instance == self:
		instance = null

func _ready() -> void:
	if not (defer_pool_init and OS.has_feature("web")):
		_allocate_beam_dust()
	if not defer_pool_init:
		ensure_combat_pools()

func ensure_combat_pools() -> void:
	if _pools_ready:
		return
	_pools_ready = true
	if _motes_mmi == null:
		_allocate_beam_dust()
	_load_resources()
	_allocate_pools()
	_allocate_combat_atmosphere()

func _load_resources() -> void:
	_tex_blood_decal = TextureDedup.claim("res://assets/textures/blood_decal.png")
	_tex_blood_decal_n = TextureDedup.claim("res://assets/textures/blood_decal_normal.png")
	_tex_blood_decal_orm = TextureDedup.claim("res://assets/textures/blood_decal_orm.png")
	_tex_blood_mist = TextureDedup.claim("res://assets/textures/blood_mist.png")
	_tex_blood_arrival = TextureDedup.claim("res://assets/textures/blood_arrival_noise.png")
	_tex_bullet_hole = TextureDedup.claim("res://assets/textures/bullet_hole.png")
	_tex_bullet_hole_n = TextureDedup.claim("res://assets/textures/bullet_hole_normal.png")
	_tex_bullet_hole_orm = TextureDedup.claim("res://assets/textures/bullet_hole_orm.png")
	_tex_wood_hole = TextureDedup.claim("res://assets/textures/wood_hole_albedo.png")
	_tex_wood_hole_n = TextureDedup.claim("res://assets/textures/wood_hole_normal.png")
	_tex_smoke_puff = TextureDedup.claim("res://assets/textures/smoke_puff.png")
	_tex_spark_streak = TextureDedup.claim("res://assets/textures/spark_streak.png")
	_sfx_impact_hard = TextureDedup.claim("res://assets/audio/impact_hard.wav")
	_soft_lit_shader = TextureDedup.claim("res://shaders/soft_lit_particle.gdshader")
	if _cached_gore_drop == null:
		_cached_gore_drop = _make_gore_texture(64, 64, false)
	if _cached_gore_streak == null:
		_cached_gore_streak = _make_gore_texture(32, 128, true)
	_tex_gore_drop = _cached_gore_drop
	_tex_gore_streak = _cached_gore_streak
	_blood_pool_shader = TextureDedup.claim("res://shaders/blood_pool.gdshader")

func _allocate_pools() -> void:
	var is_web := OS.has_feature("web")
	var is_compat := is_web or RenderingServer.get_current_rendering_method() == "gl_compatibility"
	if not is_compat:
		for i in MAX_BLOOD_DECALS:
			var d := Decal.new()
			d.name = "BloodDecal_%d" % i
			d.texture_albedo = _tex_blood_decal
			d.texture_normal = _tex_blood_decal_n
			d.texture_orm = _tex_blood_decal_orm
			d.cull_mask = 1
			d.distance_fade_enabled = true
			d.distance_fade_begin = 22.0
			d.distance_fade_length = 8.0
			d.visible = false
			add_child(d)
			_blood_decals.append(d)

		for i in MAX_IMPACT_DECALS:
			var d := Decal.new()
			d.name = "ImpactDecal_%d" % i
			d.texture_albedo = _tex_bullet_hole
			d.texture_normal = _tex_bullet_hole_n
			d.texture_orm = _tex_bullet_hole_orm
			d.cull_mask = 1
			d.distance_fade_enabled = true
			d.distance_fade_begin = 18.0
			d.distance_fade_length = 6.0
			d.visible = false
			add_child(d)
			_impact_decals.append(d)

		# Keep all decal atlas textures registered at startup so the first wood/blood hit never rebuilds the atlas!
		for keeper_idx in range(3):
			var kd := Decal.new()
			kd.name = "DecalAtlasKeeper_%d" % keeper_idx
			kd.position = Vector3(float(keeper_idx) * 2.0, -48.0, 0.0)
			kd.size = Vector3(0.05, 0.05, 0.05)
			kd.cull_mask = 1
			if keeper_idx == 0:
				kd.texture_albedo = _tex_blood_decal
				kd.texture_normal = _tex_blood_decal_n
				kd.texture_orm = _tex_blood_decal_orm
			elif keeper_idx == 1:
				kd.texture_albedo = _tex_bullet_hole
				kd.texture_normal = _tex_bullet_hole_n
				kd.texture_orm = _tex_bullet_hole_orm
			else:
				kd.texture_albedo = _tex_wood_hole
				kd.texture_normal = _tex_wood_hole_n
			kd.visible = true
			add_child(kd)

	if is_compat:
		for bi in COMPAT_BURN_LIGHTS:
			var bl := SpotLight3D.new()
			bl.name = "CompatBurnLight_%d" % bi
			bl.shadow_enabled = false
			bl.light_color = Color(1.0, 0.44, 0.09)
			bl.light_energy = 0.0
			bl.spot_range = burn_light_range
			bl.spot_attenuation = 1.15
			bl.spot_angle = 80.0
			bl.spot_angle_attenuation = 1.6
			bl.light_specular = 0.25
			bl.light_cull_mask = 0xFFFFD # never the viewmodel
			bl.light_bake_mode = Light3D.BAKE_DISABLED
			bl.position = Vector3(0.0, -60.0 - 4.0 * float(bi), 0.0)
			# stays in the light set at zero energy (no light-count change when a body catches fire)
			add_child(bl)
			_burn_lights.append(bl)
			_burn_light_owners.append(0)
		var sheet := QuadMesh.new()
		var wet := ShaderMaterial.new()
		wet.shader = preload("res://shaders/splatter_projection.gdshader")
		# Floor blood draws before the burning fuel sheet (-1) and its char (-2): drawn after them (depth test is off
		# for the projected splat) it showed through an active Molotov pool as pale cut-outs
		wet.render_priority = -3
		wet.set_shader_parameter("stain", _tex_blood_decal)
		wet.set_shader_parameter("bloody_normal", _tex_blood_decal_n)
		sheet.material = wet
		for i in 24:
			var splat := MeshInstance3D.new()
			splat.name = "BloodSplat_%d" % i
			splat.mesh = sheet
			splat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			splat.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			splat.visible = false
			add_child(splat)
			_blood_splats.append(splat)

	var pool_mesh := QuadMesh.new()
	pool_mesh.size = Vector2(1.0, 1.0)
	pool_mesh.orientation = PlaneMesh.FACE_Z
	var n_blood_pools := 10 if is_web else MAX_BLOOD_POOLS
	for i in n_blood_pools:
		var mi := MeshInstance3D.new()
		mi.name = "BloodPool_%d" % i
		mi.mesh = pool_mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.layers = 1
		var sm := ShaderMaterial.new()
		sm.shader = _blood_pool_shader
		sm.render_priority = -3 # under fire sheets / char standing on the same floor
		sm.set_shader_parameter("noise_tex", _tex_blood_arrival)
		sm.set_shader_parameter("growth", 0.0)
		sm.set_shader_parameter("seed", float(i) * 1.73)
		mi.material_override = sm
		mi.visible = false
		add_child(mi)
		_blood_pools.append({"mesh": mi, "mat": sm, "growth": 0.0, "speed": 0.35})

	var n_mist := 4 if is_web else POOL_BLOOD_MIST
	for i in n_mist:
		_mist_pool.append(_make_soft_lit_emitter(
			# soft fade 7 cm: the spray starts a hand's width off the body, and a 20 cm fade erased it on Forward+
			"BloodMist_%d" % i, _tex_blood_mist, Color(0.34, 0.012, 0.016, 0.76),
			16, 0.41, Vector2(0.33, 0.28), 2.2, 4.8, 30.0, -1.9, 0.07, 0.45, 0.62
		))

	var n_streak := 4 if is_web else POOL_BLOOD_STREAKS
	# Arterial splash streaks: soft stretched wet teardrops (round head, thinning tail) in glossy crimson
	var streak_quad := QuadMesh.new()
	# Camera-facing, randomly rolled wet drops: the round irregular drop texture keeps its shape on a square
	# billboard (the 1:4 teardrop squashed onto it read as angular red flakes).
	streak_quad.size = Vector2(0.062, 0.062)
	var streak_mat := StandardMaterial3D.new()
	streak_mat.albedo_texture = _tex_gore_drop
	streak_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	# Compatibility has no auto-exposure under the hot flashlight: a deeper base keeps drops crimson, not candy red
	# Deep wet dark crimson (venous blood is nearly black-red; the wet highlight in the drop texture carries the life).
	# The old 0.40 base + 0.35 self-glow read as glowing red blobs on Forward+ and candy-red confetti on WebGL2.
	streak_mat.albedo_color = Color(0.150, 0.006, 0.009, 0.95) if is_compat else Color(0.200, 0.008, 0.011, 0.95)
	# only a trace of self-glow, so back-lit drops never read as black slivers
	streak_mat.emission_enabled = true
	streak_mat.emission = Color(0.20, 0.006, 0.008)
	streak_mat.emission_energy_multiplier = 0.05 if is_compat else 0.08
	streak_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	streak_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	streak_mat.vertex_color_use_as_albedo = is_web
	streak_mat.roughness = 0.12
	streak_mat.metallic_specular = 0.72
	streak_mat.rim_enabled = not is_web
	streak_mat.rim = 0.35
	streak_mat.rim_tint = 0.2
	streak_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	streak_quad.material = streak_mat
	for i in n_streak:
		var p := GPUParticles3D.new()
		p.name = "BloodStreak_%d" % i
		p.one_shot = true
		p.explosiveness = 0.94
		p.emitting = false
		p.amount = 16 if is_web else 24
		p.lifetime = 0.44
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pm := ParticleProcessMaterial.new()
		pm.angle_min = -180.0
		pm.angle_max = 180.0
		pm.angular_velocity_min = -85.0
		pm.angular_velocity_max = 75.0
		pm.direction = Vector3(0, 0, 1)
		pm.spread = 22.0
		pm.initial_velocity_min = 3.5
		pm.initial_velocity_max = 9.8
		pm.gravity = Vector3(0, -11.8, 0)
		pm.damping_min = 1.6
		pm.damping_max = 3.4
		pm.scale_min = 0.35
		pm.scale_max = 1.80
		p.process_material = pm
		p.draw_pass_1 = streak_quad
		add_child(p)
		_streak_pool.append(p)

	# Heavy wet gore droplets (decapitations, axe / bat heavies, head shots): camera-facing irregular blood drops with a
	# glossy dark-crimson body and a wet highlight, shrinking as they fall. No hard-edged geometry at all.
	var n_chunk := 3 if is_web else POOL_TISSUE_CHUNKS
	var chunk_box := QuadMesh.new()
	chunk_box.size = Vector2(0.030, 0.030)
	var chunk_mat := StandardMaterial3D.new()
	chunk_mat.albedo_texture = _tex_gore_drop
	chunk_mat.albedo_color = Color(0.16, 0.007, 0.010, 1.0) if is_compat else Color(0.21, 0.009, 0.012, 1.0)
	chunk_mat.emission_enabled = true
	chunk_mat.emission = Color(0.20, 0.006, 0.008)
	chunk_mat.emission_energy_multiplier = 0.06
	chunk_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	chunk_mat.cull_mode = BaseMaterial3D.CULL_DISABLED if is_web else BaseMaterial3D.CULL_BACK
	chunk_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	chunk_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	chunk_mat.vertex_color_use_as_albedo = true
	chunk_mat.roughness = 0.10
	chunk_mat.metallic_specular = 0.75
	chunk_mat.rim_enabled = not is_web
	chunk_mat.rim = 0.4
	chunk_mat.rim_tint = 0.25
	chunk_box.material = chunk_mat
	var chunk_pm := ParticleProcessMaterial.new()
	chunk_pm.direction = Vector3(0, 0.25, 1)
	chunk_pm.spread = 38.0
	chunk_pm.initial_velocity_min = 2.4
	chunk_pm.initial_velocity_max = 6.8
	chunk_pm.gravity = Vector3(0, -13.0, 0)
	chunk_pm.damping_min = 0.4
	chunk_pm.damping_max = 1.4
	chunk_pm.angle_min = -180.0
	chunk_pm.angle_max = 180.0
	chunk_pm.scale_min = 0.40
	chunk_pm.scale_max = 1.20
	var drop_curve := Curve.new()
	drop_curve.add_point(Vector2(0.0, 1.0))
	drop_curve.add_point(Vector2(0.7, 0.85))
	drop_curve.add_point(Vector2(1.0, 0.35))
	var drop_curve_tex := CurveTexture.new()
	drop_curve_tex.curve = drop_curve
	chunk_pm.scale_curve = drop_curve_tex
	var drop_grad := Gradient.new()
	drop_grad.offsets = PackedFloat32Array([0.0, 0.75, 1.0])
	drop_grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(0.85, 0.8, 0.8, 1), Color(0.6, 0.5, 0.5, 0.0)])
	var drop_grad_tex := GradientTexture1D.new()
	drop_grad_tex.gradient = drop_grad
	chunk_pm.color_ramp = drop_grad_tex
	for i in n_chunk:
		var p := GPUParticles3D.new()
		p.name = "GoreDroplets_%d" % i
		p.one_shot = true
		p.explosiveness = 0.96
		p.emitting = false
		p.amount = 10 if is_web else 18
		p.lifetime = 0.65
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.process_material = chunk_pm
		p.draw_pass_1 = chunk_box
		add_child(p)
		_chunk_pool.append(p)

	var n_dust := 4 if is_web else POOL_IMPACT_DUST
	for i in n_dust:
		_dust_pool.append(_make_soft_lit_emitter(
			"ImpactDust_%d" % i, _tex_smoke_puff, Color(0.74, 0.70, 0.64, 0.58),
			10, 0.44, Vector2(0.32, 0.32), 1.4, 3.6, 26.0, -1.2, 0.30, 0.72, 1.50
		))

	var _make_chip_mesh := func(sz: Vector3, col: Color) -> BoxMesh:
		var m := BoxMesh.new()
		m.size = sz
		var mt := StandardMaterial3D.new()
		mt.albedo_color = col
		mt.roughness = 0.90
		mt.metallic_specular = 0.14
		m.material = mt
		return m
	_chip_mesh_stone = _make_chip_mesh.call(Vector3(0.017, 0.022, 0.013), Color(0.62, 0.59, 0.54, 1.0))
	_chip_mesh_masonry = _make_chip_mesh.call(Vector3(0.018, 0.020, 0.014), Color(0.52, 0.22, 0.14, 1.0))
	_chip_mesh_wood = _make_chip_mesh.call(Vector3(0.008, 0.064, 0.007), Color(0.66, 0.48, 0.28, 1.0))

	var n_chip := 3 if is_web else POOL_IMPACT_CHIPS
	for i in n_chip:
		var p := GPUParticles3D.new()
		p.name = "ImpactChips_%d" % i
		p.one_shot = true
		p.explosiveness = 0.96
		p.emitting = false
		p.amount = 11
		p.lifetime = 0.58
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pm := ParticleProcessMaterial.new()
		pm.particle_flag_align_y = true
		pm.direction = Vector3(0, 0, 1)
		pm.spread = 42.0
		pm.initial_velocity_min = 2.2
		pm.initial_velocity_max = 6.4
		pm.gravity = Vector3(0, -12.5, 0)
		pm.angular_velocity_min = -360.0
		pm.angular_velocity_max = 360.0
		pm.scale_min = 0.65
		pm.scale_max = 1.35
		p.process_material = pm
		p.draw_pass_1 = _chip_mesh_stone
		add_child(p)
		_chip_pool.append(p)

	var n_spark := 2 if is_web else POOL_METAL_SPARKS
	for i in n_spark:
		_spark_pool.append(_make_spark_emitter("MetalSparks_%d" % i, 18, 0.24, 4.5, 11.5, 34.0))

	var n_mspark := 2 if is_web else POOL_MUZZLE_SPARKS
	for i in n_mspark:
		_muzzle_spark_pool.append(_make_spark_emitter("MuzzleSparks_%d" % i, 14, 0.12, 6.5, 14.5, 16.0))

	for i in POOL_AUDIO_PLAYERS:
		var ap := AudioStreamPlayer3D.new()
		ap.name = "ImpactSFX_%d" % i
		ap.stream = _sfx_impact_hard
		ap.unit_size = 2.6
		ap.max_distance = 22.0
		add_child(ap)
		_audio_pool.append(ap)

## Procedural wet blood texture (white-ish body for the material tint, alpha = shape). Round mode: an irregular
## droplet with a soft rim and a bright wet highlight; streak mode: a teardrop with a round head thinning into a tail.
static func _make_gore_texture(w: int, h: int, streak: bool) -> ImageTexture:
	var buf := PackedByteArray()
	buf.resize(w * h * 4)
	var inv_w := 2.0 / float(w)
	var inv_h := 2.0 / float(h)
	var idx := 0
	for y in range(h):
		var v := (float(y) + 0.5) * inv_h - 1.0
		var st_t := clampf((v + 0.62) / 1.55, 0.0, 1.0)
		var st_rad := 0.0
		var st_wob := 1.0
		var st_fade := 1.0
		var st_off := 0.0
		if streak:
			st_rad = lerpf(0.95, 0.10, pow(st_t, 0.75)) if v > -0.62 else sqrt(maxf(0.0, 1.0 - pow((v + 0.62) / 0.36, 2.0))) * 0.95
			st_wob = 1.0 + 0.20 * sin(v * 11.0 + 1.3) + 0.09 * sin(v * 18.0)
			st_fade = 1.0 - smoothstep(0.88, 1.0, v)
			st_off = 0.19 * st_t * sin(v * 5.0)
		var st_denom := maxf(st_rad * st_wob, 0.001)
		var st_hl_y := -pow((v + 0.66) / 0.14, 2.0)
		var rd_hl1_y := -pow((v + 0.28) / 0.13, 2.0)
		var rd_hl2_y := -pow((v - 0.34) / 0.10, 2.0)
		for x in range(w):
			var u := (float(x) + 0.5) * inv_w - 1.0
			var a := 0.0
			var shade := 1.0
			if streak:
				var d := absf(u + st_off) / st_denom
				a = clampf((1.0 - d) * 3.2, 0.0, 1.0) * st_fade
				shade = 0.78 + 0.22 * (1.0 - absf(u)) + exp(-pow((u + 0.28) / 0.18, 2.0) + st_hl_y) * 0.9
			else:
				var ang := atan2(v, u)
				var rr := sqrt(u * u + v * v)
				var edge := 0.62 + 0.09 * sin(ang * 3.0 + 0.7) + 0.06 * sin(ang * 5.0 + 2.1) + 0.04 * sin(ang * 9.0) + 0.025 * sin(ang * 17.0 + 1.1)
				a = clampf((edge - rr) * 7.0, 0.0, 1.0)
				if rr > 0.45:
					var d0 := sqrt((u - 0.70) * (u - 0.70) + (v + 0.38) * (v + 0.38))
					var d1 := sqrt((u + 0.58) * (u + 0.58) + (v - 0.62) * (v - 0.62))
					var d2 := sqrt((u - 0.20) * (u - 0.20) + (v - 0.82) * (v - 0.82))
					a = maxf(a, clampf((0.13 - d0) * 14.0, 0.0, 1.0))
					a = maxf(a, clampf((0.09 - d1) * 14.0, 0.0, 1.0))
					a = maxf(a, clampf((0.07 - d2) * 14.0, 0.0, 1.0))
				shade = 0.62 + 0.38 * sqrt(clampf(1.0 - rr / edge, 0.0, 1.0))
				shade += exp(-pow((u + 0.26) / 0.16, 2.0) + rd_hl1_y) * 1.1
				shade += exp(-pow((u - 0.30) / 0.22, 2.0) + rd_hl2_y) * 0.25
			var cb := int(clampf(shade, 0.0, 1.0) * 255.0 + 0.5)
			buf[idx] = cb
			buf[idx + 1] = cb
			buf[idx + 2] = cb
			buf[idx + 3] = int(clampf(a, 0.0, 1.0) * 255.0 + 0.5)
			idx += 4
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, buf)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _make_soft_lit_emitter(
	ename: String, tex: Texture2D, tint: Color, amount: int, lifetime: float,
	quad_size: Vector2, v_min: float, v_max: float, spread: float,
	grav_y: float, soft_fade: float, wrap_l: float, max_lit: float
) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = ename
	p.one_shot = true
	p.explosiveness = 0.88
	p.emitting = false
	p.amount = amount
	p.lifetime = lifetime
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0, 1)
	pm.spread = spread
	pm.initial_velocity_min = v_min
	pm.initial_velocity_max = v_max
	pm.gravity = Vector3(0, grav_y, 0)
	pm.damping_min = 3.2
	pm.damping_max = 6.5
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.scale_min = 0.65
	pm.scale_max = 1.55
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.16, 1.0])
	grad.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.0)])
	var grad_tex := GradientTexture1D.new()
	grad_tex.gradient = grad
	pm.color_ramp = grad_tex
	p.process_material = pm

	var q := QuadMesh.new()
	q.size = quad_size
	var sm := ShaderMaterial.new()
	sm.shader = _soft_lit_shader
	sm.set_shader_parameter("albedo_tex", tex)
	sm.set_shader_parameter("tint_color", tint)
	sm.set_shader_parameter("soft_fade_dist", soft_fade)
	sm.set_shader_parameter("wrap_lighting", wrap_l)
	sm.set_shader_parameter("max_lit", max_lit)
	if ename.begins_with("BloodMist"):
		sm.set_shader_parameter("self_ambient", 0.05)
	q.material = sm
	p.draw_pass_1 = q
	add_child(p)
	return p

func _make_spark_emitter(ename: String, amount: int, lifetime: float, v_min: float, v_max: float, spread: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = ename
	p.one_shot = true
	p.explosiveness = 0.96
	p.emitting = false
	p.amount = amount
	p.lifetime = lifetime
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.particle_flag_align_y = true
	pm.direction = Vector3(0, 0, 1)
	pm.spread = spread
	pm.initial_velocity_min = v_min
	pm.initial_velocity_max = v_max
	pm.gravity = Vector3(0, -9.8, 0)
	pm.damping_min = 1.8
	pm.damping_max = 4.5
	pm.scale_min = 0.6
	pm.scale_max = 1.35
	p.process_material = pm

	var q := QuadMesh.new()
	q.size = Vector2(0.012, 0.11)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_texture = _tex_spark_streak
	mat.albedo_color = Color(3.6, 1.95, 0.55, 1.0)
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	q.material = mat
	p.draw_pass_1 = q
	add_child(p)
	return p

func prewarm() -> void:
	var hide_pos := Vector3(0.0, -45.0, 0.0)
	for list in [_mist_pool, _streak_pool, _chunk_pool, _dust_pool, _chip_pool, _spark_pool, _muzzle_spark_pool, _haze_pool, _gunsmoke_pool, _blood_puff_pool]:
		if list.is_empty():
			continue
		var p: GPUParticles3D = list[0]
		p.global_position = hide_pos
		p.restart()
		p.emitting = true

func _process(delta: float) -> void:
	if not _burn_lights.is_empty():
		_update_compat_burn_lights(delta)
	_update_atmosphere(delta)
	var i := _active_pool_growths.size() - 1
	while i >= 0:
		var entry: Dictionary = _active_pool_growths[i]
		var g: float = minf(1.0, float(entry["growth"]) + delta * float(entry["speed"]))
		entry["growth"] = g
		var sm: ShaderMaterial = entry["mat"]
		sm.set_shader_parameter("growth", g)
		if g >= 1.0:
			_active_pool_growths.remove_at(i)
		i -= 1

func _orient_along_dir(dir: Vector3) -> Basis:
	var d := dir.normalized()
	if d.length_squared() < 0.001:
		d = Vector3.FORWARD
	var up_ref := Vector3.UP if absf(d.y) < 0.94 else Vector3.RIGHT
	var right := up_ref.cross(d).normalized()
	var up := d.cross(right).normalized()
	return Basis(right, up, d)

func _orient_decal_onto_surface(pos: Vector3, normal: Vector3, tangent_hint: Vector3 = Vector3.ZERO) -> Transform3D:
	var n := normal.normalized()
	if n.length_squared() < 0.001:
		n = Vector3.UP
	# Decal projects along its local -Y axis! So +Y of Decal must match surface normal.
	var ref := tangent_hint
	if ref.length_squared() < 0.01 or absf(ref.normalized().dot(n)) > 0.94:
		ref = Vector3.FORWARD if absf(n.z) < 0.9 else Vector3.RIGHT
	var x_axis := ref.cross(n).normalized()
	var z_axis := x_axis.cross(n).normalized()
	if tangent_hint.length_squared() < 0.01:
		var rot := Basis(n, randf() * TAU)
		x_axis = rot * x_axis
		z_axis = rot * z_axis
	return Transform3D(Basis(x_axis, n, z_axis), pos + n * 0.01)

func _orient_quad_normal(pos: Vector3, normal: Vector3, yaw_rand: float) -> Transform3D:
	var n := normal.normalized()
	if n.length_squared() < 0.001:
		n = Vector3.UP
	var ref := Vector3.FORWARD if absf(n.z) < 0.9 else Vector3.RIGHT
	var x_axis := ref.cross(n).normalized()
	var y_axis := n.cross(x_axis).normalized()
	# QuadMesh FACE_Z normal points along +Z; rotate around Z = surface normal
	var b := Basis(x_axis, y_axis, n) * Basis(Vector3.BACK, yaw_rand)
	return Transform3D(b, pos + n * 0.007)

func spawn_blood_impact(pos: Vector3, shot_dir: Vector3, intensity: float = 1.0, is_headshot: bool = false, is_close: bool = false, skip_floor_drip: bool = false) -> void:
	if not _pools_ready:
		ensure_combat_pools()
	var dir := shot_dir.normalized()
	if dir.length_squared() < 0.001:
		dir = Vector3.FORWARD

	# 1a. Lit crimson entry/front blood mist (visible toward camera on impact)
	var entry_mist := _mist_pool[_mist_idx % _mist_pool.size()]
	_mist_idx += 1
	entry_mist.global_transform = Transform3D(_orient_along_dir(-dir), pos - dir * 0.08)
	var em_pm := entry_mist.process_material as ParticleProcessMaterial
	em_pm.spread = 46.0
	em_pm.initial_velocity_min = 0.8 * intensity
	em_pm.initial_velocity_max = 2.6 * intensity
	em_pm.scale_min = 0.45 * clampf(intensity, 0.7, 1.25)
	em_pm.scale_max = 1.05 * clampf(intensity, 0.7, 1.40)
	var em_mat := entry_mist.draw_pass_1.material as ShaderMaterial
	if em_mat:
		em_mat.set_shader_parameter("tint_color", Color(0.30, 0.010, 0.016, 0.92))
	entry_mist.restart()
	entry_mist.emitting = true

	# 1b. Lit crimson exit blood mist (exit direction + gentle drift)
	var mist := _mist_pool[_mist_idx % _mist_pool.size()]
	_mist_idx += 1
	mist.global_transform = Transform3D(_orient_along_dir(dir), pos + dir * 0.14)
	var m_pm := mist.process_material as ParticleProcessMaterial
	m_pm.spread = 34.0
	m_pm.initial_velocity_min = 1.6 * intensity
	m_pm.initial_velocity_max = (4.2 if not is_headshot else 6.0) * intensity
	m_pm.scale_min = 0.55 * clampf(intensity, 0.7, 1.35)
	m_pm.scale_max = 1.25 * clampf(intensity, 0.7, 1.55)
	var m_mat := mist.draw_pass_1.material as ShaderMaterial
	if m_mat:
		m_mat.set_shader_parameter("tint_color", Color(0.26, 0.008, 0.013, 0.89 if is_headshot else 0.76))
	mist.restart()
	mist.emitting = true

	# 1c. Crimson aerosol cloud on the shooter's side of the wound
	_spawn_blood_puff(pos - dir * 0.10, -dir, intensity * (1.25 if is_headshot else 1.0))

	# 2. High-velocity arterial droplet streaks (exit cone)
	var st := _streak_pool[_streak_idx % _streak_pool.size()]
	_streak_idx += 1
	st.global_transform = Transform3D(_orient_along_dir(dir), pos)
	var s_pm := st.process_material as ParticleProcessMaterial
	s_pm.spread = 43.0 if is_headshot else 30.0
	s_pm.initial_velocity_min = 3.2 * intensity
	s_pm.initial_velocity_max = (10.5 if is_headshot else 8.2) * intensity
	st.restart()
	st.emitting = true

	# 3. Back-spatter mist + tissue chunks for headshots or close shotgun blasts
	if is_headshot or (is_close and intensity >= 1.2):
		var back_st := _streak_pool[_streak_idx % _streak_pool.size()]
		_streak_idx += 1
		back_st.global_transform = Transform3D(_orient_along_dir(-dir), pos)
		var bs_pm := back_st.process_material as ParticleProcessMaterial
		bs_pm.spread = 32.0
		bs_pm.initial_velocity_min = 2.0
		bs_pm.initial_velocity_max = 5.4
		back_st.restart()
		back_st.emitting = true

		var ch := _chunk_pool[_chunk_idx % _chunk_pool.size()]
		_chunk_idx += 1
		ch.global_transform = Transform3D(_orient_along_dir(dir), pos)
		ch.restart()
		ch.emitting = true

	# 4. World backdrop raycasts for stretched wall/floor arterial splatters
	var space := get_world_3d().direct_space_state
	if space == null:
		return
	var splat_rays := 2 if (is_headshot or intensity > 1.2) else 1
	for r_idx in splat_rays:
		var spread_dir := (dir + Vector3(randf_range(-0.18, 0.18), randf_range(-0.16, 0.08), randf_range(-0.18, 0.18))).normalized()
		var q := PhysicsRayQueryParameters3D.create(pos, pos + spread_dir * 3.8, 1)
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			var h_pos: Vector3 = hit["position"]
			var h_norm: Vector3 = hit["normal"]
			if h_norm.y > 0.3 and not WorldBuilder.stair_tread_at(h_pos).is_empty():
				# The flight collides as a ramp: one big sheet seated on it floated over 4-5 steps. Deposit compact
				# droplets on the real treads / risers along the spray instead.
				_spawn_stair_spray(pos, spread_dir, h_pos, randf_range(0.58, 1.05) * (1.25 if is_headshot else 1.0))
				continue
			var angle_cosine := absf(spread_dir.dot(h_norm))
			var stretch := clampf(1.0 / maxf(angle_cosine, 0.34), 1.0, 2.35)
			var tangent := spread_dir - h_norm * spread_dir.dot(h_norm)
			var sz := randf_range(0.58, 1.05) * (1.25 if is_headshot else 1.0)
			spawn_blood_decal(h_pos, h_norm, Vector3(sz, 0.32, sz * stretch), tangent)

	# 5. Floor drip directly beneath wound
	if not skip_floor_drip:
		var down_q := PhysicsRayQueryParameters3D.create(pos, pos + Vector3(randf_range(-0.22, 0.22), -2.6, randf_range(-0.22, 0.22)), 1)
		var f_hit := space.intersect_ray(down_q)
		if not f_hit.is_empty():
			var fs := randf_range(0.45, 0.85) * clampf(intensity, 0.8, 1.35)
			var f_pos: Vector3 = f_hit["position"]
			var f_size := Vector3(fs, 0.35, fs)
			# On a staircase the square drip draped over the step nose onto the riser: there it is a compact streak
			# bound to its own tread (same rule as ZombieAI._tread_bound_splat), pulled back from the nose
			var f_tan := Vector3.ZERO
			for ax: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
				for sg: float in [-1.0, 1.0]:
					var sp := f_pos + ax * (0.24 * sg)
					var sh := space.intersect_ray(PhysicsRayQueryParameters3D.create(sp + Vector3(0.0, 0.45, 0.0), sp - Vector3(0.0, 0.6, 0.0), 1))
					if not sh.is_empty() and absf((sh["position"] as Vector3).y - f_pos.y) > 0.07:
						if f_tan == Vector3.ZERO:
							f_tan = ax
						if (sh["position"] as Vector3).y < f_pos.y - 0.07:
							f_pos -= ax * (0.07 * sg)
			if f_tan != Vector3.ZERO:
				f_size = Vector3(randf_range(0.26, 0.38), 0.09, randf_range(0.14, 0.21))
			spawn_blood_decal(f_pos, f_hit["normal"], f_size, f_tan)

func spawn_dismember_burst(pos: Vector3, shot_dir: Vector3, is_head: bool = false) -> void:
	if not _pools_ready:
		ensure_combat_pools()
	var dir := shot_dir.normalized()
	if dir.length_squared() < 0.001:
		dir = Vector3.UP
	spawn_blood_impact(pos, dir, 1.65 if is_head else 1.40, true, true, true)
	# Extra upward arterial fountain + bone/flesh chunks for unmistakable dismemberment
	var up_dir := (dir * 0.45 + Vector3.UP * 0.85).normalized()
	var st := _streak_pool[_streak_idx % _streak_pool.size()]
	_streak_idx += 1
	st.global_transform = Transform3D(_orient_along_dir(up_dir), pos)
	var s_pm := st.process_material as ParticleProcessMaterial
	s_pm.spread = 42.0 if is_head else 34.0
	s_pm.initial_velocity_min = 3.8
	s_pm.initial_velocity_max = 11.2 if is_head else 8.8
	st.restart()
	st.emitting = true

	var ch := _chunk_pool[_chunk_idx % _chunk_pool.size()]
	_chunk_idx += 1
	ch.global_transform = Transform3D(_orient_along_dir(up_dir), pos)
	ch.restart()
	ch.emitting = true

	var space := get_world_3d().direct_space_state
	if space:
		var down_q := PhysicsRayQueryParameters3D.create(pos + Vector3(0, 0.15, 0), pos + Vector3(0, -3.5, 0), 1)
		var f_hit := space.intersect_ray(down_q)
		if not f_hit.is_empty():
			spawn_blood_pool(f_hit["position"], f_hit["normal"], 1.85 if is_head else 1.45, 0.42)

func spawn_blood_decal(pos: Vector3, normal: Vector3, size_vec: Vector3, tangent_hint: Vector3 = Vector3.ZERO) -> Node3D:
	if not _pools_ready:
		ensure_combat_pools()
	if normal.y > 0.45:
		var st := WorldBuilder.stair_tread_at(pos)
		if not st.is_empty():
			return _spawn_tread_mark(st, size_vec.x, size_vec.z, tangent_hint)
		var ap := WorldBuilder.stair_apron_at(pos)
		if not ap.is_empty():
			# flat on the floor in front of the first step, pushed clear of its riser
			var half := maxf(size_vec.x, size_vec.z) * 0.71 # a randomly turned footprint reaches its half-diagonal
			var fp: Vector3 = (ap["point"] as Vector3) + (ap["away"] as Vector3) * maxf(0.0, half + 0.02 - float(ap["room"]))
			pos = fp
			normal = Vector3.UP
	if not _blood_splats.is_empty():
		var splat := _blood_splats[_blood_decal_idx % _ring(_blood_splats.size())]
		_blood_decal_idx += 1
		var xf := _orient_decal_onto_surface(pos, normal, tangent_hint)
		var layer := float(_blood_decal_idx % 5) * 0.0006
		splat.global_transform = Transform3D(Basis(xf.basis.x * size_vec.x, -xf.basis.z * size_vec.z, xf.basis.y), xf.origin + xf.basis.y * layer)
		splat.visible = true
		return splat
	if _blood_decals.is_empty():
		return null
	var d := _blood_decals[_blood_decal_idx % _ring(_blood_decals.size())]
	_blood_decal_idx += 1
	d.global_transform = _orient_decal_onto_surface(pos, normal, tangent_hint)
	d.size = size_vec
	d.normal_fade = 0.0
	# Deep fresh crimson that still reads under the glossy wainscot sheen in the flashlight hotspot
	# (0.28-0.44 left a murky brown smudge; >1.4 turns into orange paint).
	var tone := randf_range(0.70, 0.92)
	d.modulate = Color(tone, tone * 0.032, tone * 0.04, 0.97)
	d.visible = true
	return d

func spawn_blood_pool(floor_pos: Vector3, normal: Vector3 = Vector3.UP, target_size: float = 1.65, speed: float = 0.32) -> MeshInstance3D:
	if not _pools_ready:
		ensure_combat_pools()
	if _blood_pools.is_empty():
		return null
	var entry: Dictionary = _blood_pools[_blood_pool_idx % _ring(_blood_pools.size())]
	_blood_pool_idx += 1
	var mi: MeshInstance3D = entry["mesh"]
	var sm: ShaderMaterial = entry["mat"]
	var st := WorldBuilder.stair_tread_at(floor_pos) if normal.y > 0.3 else {}
	if not st.is_empty():
		# On a staircase the pool is a flat quad on ONE tread (never a ramp-tilted sheet over several steps)
		var pl := _tread_mark_layout(st, minf(target_size * 0.8, 1.3), target_size, Vector3.ZERO, 0.0)
		var ax: Vector3 = pl["x"]
		var az: Vector3 = pl["z"]
		mi.global_transform = Transform3D(Basis(ax * float(pl["w"]), -az * float(pl["d"]), Vector3.UP), (pl["pos"] as Vector3) + Vector3(0.0, float(pl["lift"]) + 0.0045, 0.0))
	else:
		mi.global_transform = _orient_quad_normal(floor_pos, normal, randf() * TAU)
		mi.scale = Vector3(target_size, target_size, 1.0)
	entry["growth"] = 0.14
	entry["speed"] = speed
	entry["born"] = Time.get_ticks_msec()
	entry["age"] = 0.0
	sm.set_shader_parameter("growth", 0.14)
	sm.set_shader_parameter("seed", randf() * 10.0)
	sm.set_shader_parameter("age", 0.0)
	mi.visible = true
	if not _active_pool_growths.has(entry):
		_active_pool_growths.append(entry)
	return mi

## Footprint of a blood mark seated on ONE visible stair tread (info from WorldBuilder.stair_tread_at): `across` along
## the step, `run` up the flight. Run is clamped inside the tread (<= tread depth - 2 x 2.2 cm, so nothing overhangs the
## nose or climbs the riser), the width inside the stringers, with a little yaw toward `along` when it still fits.
## Returns {pos (on the tread top at the centre line height), x (across axis), z (run axis), w, d, lift (extra height
## that clears the dished tread under the whole footprint)}.
func _tread_mark_layout(st: Dictionary, across: float, run: float, along: Vector3, yaw_max: float = 0.14) -> Dictionary:
	var up_dir: Vector3 = st["up_dir"]
	var acr: Vector3 = st["across"]
	var run_max := float(st["run_world"]) - 0.044
	var w := clampf(absf(across), 0.06, float(st["width_world"]) * 2.0)
	var d := clampf(absf(run), 0.05, run_max)
	var yaw := randf_range(-yaw_max, yaw_max)
	var ah := Vector3(along.x, 0.0, along.z)
	if ah.length_squared() > 0.0004 and yaw_max > 0.0:
		# lean the long axis toward the travel direction (sign only; the footprint must stay inside the tread)
		yaw = absf(yaw) * signf(ah.normalized().dot(acr) * ah.normalized().dot(up_dir))
	# footprint extent along the run with this yaw must fit the tread
	while absf(sin(yaw)) * w + absf(cos(yaw)) * d > run_max and absf(yaw) > 0.005:
		yaw *= 0.5
	if absf(sin(yaw)) * w + absf(cos(yaw)) * d > run_max:
		yaw = 0.0
	var ext_run := absf(sin(yaw)) * w + absf(cos(yaw)) * d
	var ext_acr := absf(cos(yaw)) * w + absf(sin(yaw)) * d
	var nd := float(st["nose_dist"])
	var nd_c := clampf(nd, 0.022 + ext_run * 0.5, float(st["run_world"]) - 0.022 - ext_run * 0.5)
	var half_w := float(st["width_world"])
	var lat := float(st["lateral"])
	var lat_c := clampf(lat, -half_w + ext_acr * 0.5, half_w - ext_acr * 0.5) if ext_acr < half_w * 2.0 else 0.0
	var p: Vector3 = (st["point"] as Vector3) + up_dir * (nd_c - nd) + acr * (lat_c - lat)
	# tread height at the centre and at both lateral ends (the oak treads dish ~1 cm toward the stringers)
	var c_info := WorldBuilder.stair_tread_at(p, 0.45, true)
	var top_c := float(c_info["top_y"]) if not c_info.is_empty() else p.y
	var top_max := top_c
	for sg: float in [-1.0, 1.0]:
		var e_info := WorldBuilder.stair_tread_at(p + acr * (sg * ext_acr * 0.5), 0.45, true)
		if not e_info.is_empty():
			top_max = maxf(top_max, float(e_info["top_y"]))
	var xa := acr.rotated(Vector3.UP, yaw)
	var za := xa.cross(Vector3.UP).normalized()
	return {"pos": Vector3(p.x, top_c, p.z), "x": xa, "z": za, "w": w, "d": d, "lift": top_max - top_c}


## A blood mark lying flush on a visible stair tread. Forward+: a Decal centred ON the tread top (box >= 0.08 m deep,
## normal straight up, normal fade so it never paints the risers). Compatibility: the projected splat quad 4 mm above
## the highest point of the tread under it, flat (0 deg), with a +-4 cm receiver slab so it cannot reach the tread below.
func _spawn_tread_mark(st: Dictionary, across: float, run: float, along: Vector3 = Vector3.ZERO) -> Node3D:
	var lay := _tread_mark_layout(st, across, run, along)
	var xa: Vector3 = lay["x"]
	var za: Vector3 = lay["z"]
	var c: Vector3 = lay["pos"]
	if not _blood_splats.is_empty():
		var splat := _blood_splats[_blood_decal_idx % _ring(_blood_splats.size())]
		_blood_decal_idx += 1
		var layer := float(_blood_decal_idx % 4) * 0.0003
		splat.global_transform = Transform3D(Basis(xa * float(lay["w"]), -za * float(lay["d"]), Vector3.UP * 0.143), c + Vector3(0.0, float(lay["lift"]) + 0.004 + layer, 0.0))
		splat.visible = true
		return splat
	if _blood_decals.is_empty():
		return null
	var d := _blood_decals[_blood_decal_idx % _ring(_blood_decals.size())]
	_blood_decal_idx += 1
	d.global_transform = Transform3D(Basis(xa, Vector3.UP, za), c + Vector3(0.0, float(lay["lift"]) * 0.5, 0.0))
	d.size = Vector3(float(lay["w"]), 0.08 + float(lay["lift"]), float(lay["d"]))
	d.normal_fade = 0.5
	var tone := randf_range(0.70, 0.92)
	d.modulate = Color(tone, tone * 0.032, tone * 0.04, 0.97)
	d.visible = true
	return d


## A small splash on the riser that rises behind tread `st` (facing down the flight), at most `height` (<= 0.17 m) tall
## and kept between the tread below and the nosing above.
func _spawn_riser_mark(st: Dictionary, across: float, height: float) -> Node3D:
	if bool(st.get("last", false)):
		return null
	var n: Vector3 = st["riser_normal"]
	var acr: Vector3 = st["across"]
	var rh := float(st["riser_height"])
	var h := clampf(height, 0.05, minf(0.17, rh - 0.02))
	var w := clampf(across, 0.06, 0.34)
	var half_w := float(st["width_world"])
	var lat := float(st["lateral"])
	var lat_c := clampf(lat, -half_w + w * 0.5, half_w - w * 0.5)
	var base: Vector3 = (st["riser_point"] as Vector3) + acr * (lat_c - lat)
	var c := base + Vector3.UP * (0.012 + h * 0.5)
	var za := acr.cross(n).normalized() # vertical
	if not _blood_splats.is_empty():
		var splat := _blood_splats[_blood_decal_idx % _ring(_blood_splats.size())]
		_blood_decal_idx += 1
		splat.global_transform = Transform3D(Basis(acr * w, -za * h, n * 0.143), c + n * 0.004)
		splat.visible = true
		return splat
	if _blood_decals.is_empty():
		return null
	var d := _blood_decals[_blood_decal_idx % _ring(_blood_decals.size())]
	_blood_decal_idx += 1
	d.global_transform = Transform3D(Basis(acr, n, za), c)
	d.size = Vector3(w, 0.06, h)
	d.normal_fade = 0.5
	var tone := randf_range(0.70, 0.92)
	d.modulate = Color(tone, tone * 0.032, tone * 0.04, 0.97)
	d.visible = true
	return d


## An arterial shot spray that reaches a staircase: the exact strike point on the VISIBLE steps (tread top or riser face)
## gets the main splash, then 1-3 smaller droplets run on along the spray direction onto the next treads (with a small
## riser splash where the spray climbs a step). Every piece is seated on a real step surface.
func _spawn_stair_spray(origin: Vector3, dir: Vector3, ramp_hit: Vector3, sz: float) -> void:
	var ex := WorldBuilder.stair_ray_hit(origin, dir, origin.distance_to(ramp_hit) + 0.8)
	var start: Vector3
	var first_riser := false
	if ex.is_empty():
		var st0 := WorldBuilder.stair_tread_at(ramp_hit)
		if st0.is_empty():
			return
		start = st0["point"]
	else:
		start = ex["pos"]
		first_riser = bool(ex["riser"])
	var dh := Vector3(dir.x, 0.0, dir.z)
	var st_s := WorldBuilder.stair_tread_at(start + Vector3.UP * 0.02, 0.45, true)
	if st_s.is_empty():
		return
	if dh.length_squared() < 0.0025:
		dh = (st_s["across"] as Vector3) * (1.0 if randf() < 0.5 else -1.0)
	dh = dh.normalized()
	var climbing := dh.dot(st_s["up_dir"] as Vector3) > 0.3
	var pieces := clampi(2 + int(round((sz - 0.5) * 2.4)), 2, 3 if not _blood_splats.is_empty() else 4)
	if first_riser:
		_spawn_riser_mark(st_s, 0.20 + 0.12 * sz, 0.10 + 0.06 * sz)
	else:
		_spawn_tread_mark(st_s, 0.20 + 0.14 * sz, 0.13 + 0.09 * sz, dh)
	var prev_step := int(st_s["step"])
	var prev_info := st_s
	for i in range(1, pieces):
		var fall := pow(0.72, float(i))
		var q := start + dh * (0.10 + 0.24 * float(i)) + (st_s["across"] as Vector3) * randf_range(-0.06, 0.06)
		var st := WorldBuilder.stair_tread_at(q, 0.45, true)
		if st.is_empty():
			break
		if climbing and int(st["step"]) > prev_step and randf() < 0.8:
			_spawn_riser_mark(prev_info, (0.12 + 0.10 * sz) * fall, (0.06 + 0.06 * sz) * fall)
		_spawn_tread_mark(st, (0.12 + 0.14 * sz) * fall, (0.08 + 0.08 * sz) * fall, dh)
		prev_step = int(st["step"])
		prev_info = st


## A frozen corpse shares its flame lifetime with the light, including pauses and slow frames.
func report_burning(id: int, centre: Vector3, strength: float, smolder: SceneTreeTimer = null) -> void:
	if _burn_lights.is_empty():
		return
	_burners[id] = [centre, strength, Time.get_ticks_msec() + 160, smolder]


func clear_burning(id: int) -> void:
	_burners.erase(id)
	var slot := _burn_light_owners.find(id)
	if slot >= 0:
		_burn_lights[slot].light_energy = 0.0
		_burn_light_owners[slot] = 0


## The nearest 1-2 burning bodies each get a pooled spot held a little in front of the flames (toward the camera) and
## above them, aimed down past the body at the floor round its feet: the body's front and a warm flickering pool on the
## floor are lit the way the desktop per-body omni lights them. Fades out when nothing burns any more.
func _update_compat_burn_lights(delta: float) -> void:
	var now := Time.get_ticks_msec()
	var cam := get_viewport().get_camera_3d() if get_viewport() else null
	var cam_p := cam.global_position if cam else Vector3.ZERO
	var live := []
	for id in _burners.keys():
		var e: Array = _burners[id]
		var smolder := e[3] as SceneTreeTimer
		if smolder == null and int(e[2]) <= now:
			_burners.erase(id)
			continue
		var st := float(e[1])
		if smolder:
			st *= clampf(smolder.time_left / 0.5, 0.0, 1.0)
		live.append([(e[0] as Vector3).distance_squared_to(cam_p), e[0], st, int(id)])
	live.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var k := 1.0 - exp(-delta * 12.0)
	var t := float(now) * 0.001
	for i in _burn_lights.size():
		var bl := _burn_lights[i]
		if i < live.size():
			_burn_light_owners[i] = int(live[i][3])
			var c: Vector3 = live[i][1]
			var st: float = live[i][2]
			var to_cam := cam_p - c
			to_cam.y = 0.0
			to_cam = to_cam.normalized() if to_cam.length_squared() > 0.01 else Vector3.BACK
			var lp := c + to_cam * 0.85 + Vector3.UP * 0.60
			var aim := c - to_cam * 0.35 - Vector3.UP * 0.95
			if bl.global_position.distance_squared_to(lp) > 0.0001:
				bl.global_transform = Transform3D(Basis.looking_at(aim - lp, Vector3.UP if absf((aim - lp).normalized().y) < 0.98 else Vector3.BACK), lp)
			var seed := float(int(live[i][3]) % 97)
			var flick := 0.80 + 0.12 * sin(t * 27.0 + seed) + 0.08 * sin(t * 43.0 + 1.3 + seed) + 0.05 * sin(t * 11.0 + seed * 0.5)
			bl.light_energy = lerpf(bl.light_energy, burn_light_energy * clampf(st, 0.0, 1.1) * flick, k)
			if absf(bl.spot_range - burn_light_range) > 0.01:
				bl.spot_range = burn_light_range
		else:
			_burn_light_owners[i] = 0
			bl.light_energy = lerpf(bl.light_energy, 0.0, k)
			if bl.light_energy < 0.01 and bl.light_energy != 0.0:
				bl.light_energy = 0.0


func spawn_muzzle_sparks(pos: Vector3, fwd_dir: Vector3, is_shotgun: bool = false) -> void:
	if not _pools_ready:
		ensure_combat_pools()
	if _muzzle_spark_pool.is_empty():
		return
	var p := _muzzle_spark_pool[_muzzle_spark_idx % _muzzle_spark_pool.size()]
	_muzzle_spark_idx += 1
	p.global_transform = Transform3D(_orient_along_dir(fwd_dir), pos)
	var pm := p.process_material as ParticleProcessMaterial
	pm.spread = 22.0 if is_shotgun else 13.0
	pm.initial_velocity_min = 7.0
	pm.initial_velocity_max = 16.5 if is_shotgun else 13.5
	p.restart()
	p.emitting = true

func spawn_parry_sparks(pos: Vector3, dir: Vector3) -> void:
	# Steel deflection: a slow, wide fan of sparks that hangs in front of the camera long enough to read
	if not _pools_ready:
		ensure_combat_pools()
	if _muzzle_spark_pool.is_empty():
		return
	for k in range(2):
		var p := _muzzle_spark_pool[_muzzle_spark_idx % _muzzle_spark_pool.size()]
		_muzzle_spark_idx += 1
		var d := dir.normalized() if k == 0 else (dir.normalized() + Vector3.UP * 0.7).normalized()
		p.global_transform = Transform3D(_orient_along_dir(d), pos)
		var pm := p.process_material as ParticleProcessMaterial
		pm.spread = 75.0
		pm.initial_velocity_min = 1.6
		pm.initial_velocity_max = 5.2
		p.restart()
		p.emitting = true

func spawn_surface_impact(pos: Vector3, normal: Vector3, incident_dir: Vector3, collider: Object, weapon_idx: int) -> void:
	if not _pools_ready:
		ensure_combat_pools()
	var surface := "plaster"
	if collider is Node and (collider as Node).has_meta(&"surface"):
		surface = str((collider as Node).get_meta(&"surface"))

	var refl := incident_dir.normalized().bounce(normal.normalized()).normalized()
	var splash_dir := (normal.normalized() * 0.65 + refl * 0.35).normalized()
	var hole_scale := 0.17 if weapon_idx == 0 else (0.22 if weapon_idx == 1 else 0.19)

	# 1. Surface-specific dust plume (lit, soft depth-faded, never blown out white)
	var dust := _dust_pool[_dust_idx % _dust_pool.size()]
	_dust_idx += 1
	dust.global_transform = Transform3D(_orient_along_dir(splash_dir), pos + normal * 0.025)
	var d_pm := dust.process_material as ParticleProcessMaterial
	var d_mat := dust.draw_pass_1.material as ShaderMaterial
	match surface:
		"brick":
			if d_mat: d_mat.set_shader_parameter("tint_color", Color(0.62, 0.34, 0.24, 0.64))
			d_pm.initial_velocity_min = 1.4; d_pm.initial_velocity_max = 3.8
		"stone", "tile":
			if d_mat: d_mat.set_shader_parameter("tint_color", Color(0.56, 0.58, 0.61, 0.56))
			d_pm.initial_velocity_min = 1.5; d_pm.initial_velocity_max = 4.0
		"wood":
			if d_mat: d_mat.set_shader_parameter("tint_color", Color(0.68, 0.55, 0.38, 0.44))
			d_pm.initial_velocity_min = 1.2; d_pm.initial_velocity_max = 3.2
		"snow":
			if d_mat: d_mat.set_shader_parameter("tint_color", Color(0.84, 0.90, 0.98, 0.72))
			d_pm.initial_velocity_min = 2.0; d_pm.initial_velocity_max = 4.8
		"metal":
			if d_mat: d_mat.set_shader_parameter("tint_color", Color(0.45, 0.46, 0.48, 0.28))
			d_pm.initial_velocity_min = 0.8; d_pm.initial_velocity_max = 2.4
		_:
			if d_mat: d_mat.set_shader_parameter("tint_color", Color(0.76, 0.72, 0.66, 0.60))
			d_pm.initial_velocity_min = 1.4; d_pm.initial_velocity_max = 3.8
	dust.restart()
	dust.emitting = true
	# 1b. The fine fraction of the puff hangs in the air and drifts for a couple of seconds (lit by the beam)
	if surface != "metal" and surface != "snow":
		var hz_tint := Color(0.70, 0.67, 0.62, 0.20)
		if surface == "brick":
			hz_tint = Color(0.60, 0.40, 0.31, 0.20)
		elif surface == "wood":
			hz_tint = Color(0.62, 0.52, 0.40, 0.14)
		elif surface == "stone" or surface == "tile":
			hz_tint = Color(0.58, 0.59, 0.61, 0.18)
		_spawn_haze(pos + normal * 0.08, (normal + Vector3.UP * 0.35).normalized(), hz_tint)

	# 2. Tumbling 3D chips / wood splinters (no chips on snow or metal)
	if surface != "snow" and surface != "metal":
		var ch := _chip_pool[_chip_idx % _chip_pool.size()]
		_chip_idx += 1
		ch.global_transform = Transform3D(_orient_along_dir(splash_dir), pos + normal * 0.025)
		if surface == "wood":
			ch.draw_pass_1 = _chip_mesh_wood
		elif surface == "brick":
			ch.draw_pass_1 = _chip_mesh_masonry
		else:
			ch.draw_pass_1 = _chip_mesh_stone
		ch.restart()
		ch.emitting = true

	# 3. Real ricochet sparks ONLY on metal!
	if surface == "metal":
		var sp := _spark_pool[_spark_idx % _spark_pool.size()]
		_spark_idx += 1
		sp.global_transform = Transform3D(_orient_along_dir(refl), pos + normal * 0.02)
		sp.restart()
		sp.emitting = true
		# ...and a few hot fragments that fall, bounce on the floor and cool from yellow-white to dull red
		_spawn_hot_fragments(pos + normal * 0.03, normal, refl, 7 if not _is_web else 3)

	# 4. Normal+ORM Crater Decal (omitted cleanly on loose snow)
	if surface != "snow" and not _impact_decals.is_empty():
		var d := _impact_decals[_impact_decal_idx % _ring(_impact_decals.size())]
		_impact_decal_idx += 1
		d.global_transform = _orient_decal_onto_surface(pos, normal)
		if surface == "wood":
			d.texture_albedo = _tex_wood_hole
			d.texture_normal = _tex_wood_hole_n
			d.texture_orm = null
			d.modulate = Color(1.0, 1.0, 1.0, 0.96)
			d.size = Vector3(hole_scale * 0.95, 0.20, hole_scale * 1.45)
		else:
			d.texture_albedo = _tex_bullet_hole
			d.texture_normal = _tex_bullet_hole_n
			d.texture_orm = _tex_bullet_hole_orm
			if surface == "brick":
				d.modulate = Color(0.86, 0.64, 0.56, 0.95)
			elif surface == "metal":
				d.modulate = Color(0.32, 0.34, 0.38, 0.96)
			else:
				d.modulate = Color(0.92, 0.90, 0.86, 0.95)
			var mult := 0.65 if surface == "metal" else 1.0
			d.size = Vector3(hole_scale * mult, 0.20, hole_scale * mult)
		d.visible = true

	# 5. Pooled impact audio
	if _sfx_impact_hard and not _audio_pool.is_empty():
		var ap := _audio_pool[_audio_idx % _audio_pool.size()]
		_audio_idx += 1
		ap.global_position = pos
		match surface:
			"metal":
				ap.pitch_scale = randf_range(1.45, 1.85)
				ap.volume_db = -6.0
			"wood":
				ap.pitch_scale = randf_range(0.68, 0.88)
				ap.volume_db = -9.0
			"snow":
				ap.pitch_scale = randf_range(0.45, 0.62)
				ap.volume_db = -18.0
			_:
				ap.pitch_scale = randf_range(0.88, 1.15)
				ap.volume_db = -8.5
		ap.play()

func spawn_tinted_mist(pos: Vector3, dir: Vector3, tint: Color, intensity: float = 1.0) -> void:
	# Generic lit puff from the pooled dust emitters (acid splashes, slam dust, shattered visors)
	if not _pools_ready:
		ensure_combat_pools()
	if _dust_pool.is_empty():
		return
	var d_dir := dir.normalized() if dir.length_squared() > 0.001 else Vector3.UP
	var dust := _dust_pool[_dust_idx % _dust_pool.size()]
	_dust_idx += 1
	dust.global_transform = Transform3D(_orient_along_dir(d_dir), pos)
	var d_pm := dust.process_material as ParticleProcessMaterial
	var d_mat := dust.draw_pass_1.material as ShaderMaterial
	if d_mat:
		d_mat.set_shader_parameter("tint_color", tint)
	d_pm.initial_velocity_min = 1.2 * intensity
	d_pm.initial_velocity_max = 3.6 * intensity
	dust.restart()
	dust.emitting = true


func run_pipeline_warmup(cam_pos: Vector3, cam_fwd: Vector3) -> void:
	if not _pools_ready:
		ensure_combat_pools()
	var target_pos := cam_pos + cam_fwd.normalized() * 3.0
	# Warm EVERY GPUParticles3D pool slot (not just slot 0!) so WebGL2 Transform Feedback VAOs & shaders
	# never stall mid-gunfight on shots #2, #3, #4!
	var xf := Transform3D(_orient_along_dir(cam_fwd), target_pos)
	for p in _mist_pool:
		p.global_transform = xf; p.restart(); p.emitting = true
	for p in _streak_pool:
		p.global_transform = xf; p.restart(); p.emitting = true
	for p in _chunk_pool:
		p.global_transform = xf; p.restart(); p.emitting = true
	for p in _dust_pool:
		p.global_transform = xf; p.restart(); p.emitting = true
	for ci in range(_chip_pool.size()):
		var cp := _chip_pool[ci]
		cp.draw_pass_1 = [_chip_mesh_stone, _chip_mesh_masonry, _chip_mesh_wood][ci % 3]
		cp.global_transform = xf; cp.restart(); cp.emitting = true
	for p in _spark_pool:
		p.global_transform = xf; p.restart(); p.emitting = true
	for p in _muzzle_spark_pool:
		p.global_transform = Transform3D(_orient_along_dir(cam_fwd), cam_pos + cam_fwd * 0.7)
		p.restart(); p.emitting = true
	spawn_blood_decal(target_pos, -cam_fwd, Vector3(0.6, 0.3, 0.6))
	var dummy_wood := Node.new()
	dummy_wood.set_meta(&"surface", "wood")
	spawn_surface_impact(target_pos + Vector3(0.3, 0.0, 0.0), -cam_fwd, cam_fwd, dummy_wood, 2)
	var dummy_metal := Node.new()
	dummy_metal.set_meta(&"surface", "metal")
	spawn_surface_impact(target_pos + Vector3(-0.3, 0.0, 0.0), -cam_fwd, cam_fwd, dummy_metal, 1)
	dummy_wood.free()
	dummy_metal.free()
	spawn_blood_pool(Vector3(target_pos.x, 0.01, target_pos.z), Vector3.UP, 1.1, 1.5)
	# Atmosphere layers draw once here too, so their programs link behind the loading screen (WebGL2)
	for p in _haze_pool:
		p.global_transform = xf; p.restart(); p.emitting = true
	for p in _gunsmoke_pool:
		p.global_transform = xf; p.restart(); p.emitting = true
	for p in _blood_puff_pool:
		p.global_transform = xf; p.restart(); p.emitting = true
	_spawn_hot_fragments(target_pos, -cam_fwd, cam_fwd, 3)
	_spawn_drift_embers(target_pos, 3, 0.3)
	if _motes_mmi:
		_motes_mmi.visible = true
		_motes_mmi.global_position = target_pos
		_motes_warm_frames = 4

## Decal / pool ring length at the current performance tier (the whole pool at FULL).
func _ring(size: int) -> int:
	return AutoGraphics.cap(size, AutoGraphics.decal_scale, 6)


## Called when the performance tier changes: marks beyond the shorter rings would never be recycled, so hide them.
func apply_auto_caps() -> void:
	if not _pools_ready:
		return
	for pool: Array in [_blood_splats, _blood_decals, _impact_decals]:
		for i in range(_ring(pool.size()), pool.size()):
			(pool[i] as Node3D).visible = false
	for i in range(_ring(_blood_pools.size()), _blood_pools.size()):
		var entry: Dictionary = _blood_pools[i]
		(entry["mesh"] as MeshInstance3D).visible = false
		_active_pool_growths.erase(entry)


func clear_warmup_effects() -> void:
	for splat in _blood_splats:
		splat.visible = false
	for d in _blood_decals:
		d.visible = false
	for d in _impact_decals:
		d.visible = false
	for entry in _blood_pools:
		(entry["mesh"] as MeshInstance3D).visible = false
	_active_pool_growths.clear()
	_blood_decal_idx = 0
	_impact_decal_idx = 0
	_blood_pool_idx = 0
	_embers.clear()
	if _ember_mm:
		_ember_mm.visible_instance_count = 0
	for p in _haze_pool + _gunsmoke_pool:
		p.emitting = false
	_burst_heat = 0.0
	_shot_stamps.clear()


# ---------------------------------------------------------------------------------------------------------------------
# Atmosphere: beam dust, hot fragments and embers, lingering dust and gunsmoke, Compatibility beam clipping, pool age
# ---------------------------------------------------------------------------------------------------------------------

const _MOTE_SHADER := """
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
// Dust in the weapon light: world-anchored specks that wrap round a box ahead of the lens (an endless field from a fixed
// instance count), drifting on slow air and twinkling as flakes turn. Only specks inside the beam get any light.
uniform vec3 field_center;
uniform float field_half = 2.2;
uniform vec3 lamp_pos;
uniform vec3 lamp_dir = vec3(0.0, 0.0, -1.0);
uniform float lamp_cos_outer = 0.86;
uniform float lamp_cos_inner = 0.96;
uniform float lamp_range = 9.0;
uniform float lamp_energy = 0.0;
uniform vec3 mote_color : source_color = vec3(1.0, 0.95, 0.86);
uniform float gain = 1.0;
uniform float mote_size = 0.0034;
uniform float min_px = 1.5;
varying vec2 v_q;
varying float v_a;

void vertex() {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// Compatibility / WebGL2: no auto-exposure lifts the dark frame and the post FXAA smears one-pixel specks, so each
	// speck is drawn a little larger and carries more light
	const float R_MIN = 1.6;
	const float R_GAIN = 2.4;
#else
	const float R_MIN = 1.0;
	const float R_GAIN = 1.0;
#endif
	v_q = VERTEX.xy * 2.0;
	vec4 sd = INSTANCE_CUSTOM;
	float t = TIME;
	vec3 base = (sd.xyz * 2.0 - 1.0) * field_half;
	vec3 wob = vec3(sin(t * 0.21 + sd.w * 6.283), 0.7 * sin(t * 0.17 + sd.x * 6.283), cos(t * 0.19 + sd.y * 6.283)) * 0.3;
	vec3 creep = vec3(0.012, -0.005, 0.009) * t;
	vec3 rel = mod(base + wob + creep - field_center + vec3(field_half), vec3(2.0 * field_half)) - vec3(field_half);
	vec3 wp = field_center + rel;
	vec3 ef = vec3(1.0) - smoothstep(vec3(field_half * 0.72), vec3(field_half), abs(rel));
	float a = ef.x * ef.y * ef.z;
	vec3 tl = wp - lamp_pos;
	float dl = max(length(tl), 1e-3);
	a *= smoothstep(lamp_cos_outer, lamp_cos_inner, dot(tl / dl, lamp_dir));
	a *= (1.0 - smoothstep(lamp_range * 0.55, lamp_range, dl)) / (1.0 + dl * dl * 0.22);
	float tw = sin(t * (1.7 + sd.w * 3.1) + sd.x * 37.0);
	a *= (0.25 + 0.75 * tw * tw) * lamp_energy * gain * R_GAIN;
	vec3 vc = (VIEW_MATRIX * vec4(wp, 1.0)).xyz;
	float depth = -vc.z;
	a *= smoothstep(0.25, 0.65, depth);
	float px_per_m = PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y * 0.5 / max(depth, 0.05);
	float px = mote_size * (0.55 + 0.9 * sd.z) * px_per_m;
	float draw_px = max(px, min_px * R_MIN);
	a *= min(1.0, (px * px) / (draw_px * draw_px) * 2.6);
	if (a < 0.003) {
		vc = vec3(0.0, 0.0, 10.0);
	}
	v_a = a;
	VERTEX = vc + vec3(VERTEX.xy * (draw_px / px_per_m), 0.0);
}

void fragment() {
	float s = 1.0 - smoothstep(0.3, 1.0, length(v_q));
	ALBEDO = mote_color;
	ALPHA = clamp(s * v_a, 0.0, 1.0);
}
"""

const _EMBER_SHADER := """
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
// Hot metal fragments and fire embers: a glowing streak along the instance's +Y (its velocity, length = motion blur),
// turned to face the lens. INSTANCE_CUSTOM.x = heat 0..1 (white-yellow -> orange -> dull red), .y = opacity.
varying vec2 v_q;
varying vec2 v_c;

void vertex() {
	v_q = VERTEX.xy * 2.0;
	v_c = INSTANCE_CUSTOM.xy;
	vec3 wp = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 ax = MODEL_MATRIX[1].xyz;
	float len = max(length(ax), 1e-4);
	ax /= len;
	float wid = length(MODEL_MATRIX[0].xyz);
	vec3 to_cam = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 side = cross(ax, to_cam);
	float sl = length(side);
	side = sl > 1e-3 ? side / sl : INV_VIEW_MATRIX[0].xyz;
	vec3 world = wp + side * VERTEX.x * wid + ax * VERTEX.y * len;
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
}

void fragment() {
	float across = exp(-v_q.x * v_q.x * 4.5);
	float along = 1.0 - smoothstep(0.45, 1.0, abs(v_q.y));
	float h = clamp(v_c.x, 0.0, 1.0);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 hot = mix(mix(vec3(0.42, 0.05, 0.01), vec3(1.0, 0.36, 0.06), smoothstep(0.0, 0.55, h)), vec3(1.25, 1.0, 0.62), smoothstep(0.55, 1.0, h));
#else
	vec3 hot = mix(mix(vec3(0.75, 0.08, 0.015), vec3(2.2, 0.62, 0.10), smoothstep(0.0, 0.55, h)), vec3(3.6, 2.5, 1.1), smoothstep(0.55, 1.0, h));
#endif
	ALBEDO = hot;
	ALPHA = clamp(across * along * v_c.y, 0.0, 1.0);
}
"""


func _allocate_beam_dust() -> void:
	_is_web = OS.has_feature("web")
	_is_compat = _is_web or RenderingServer.get_current_rendering_method() == "gl_compatibility"
	# Beam dust field
	var mote_n := BEAM_MOTES_WEB if _is_web else BEAM_MOTES_DESKTOP
	var qm := QuadMesh.new()
	qm.size = Vector2(1.0, 1.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = qm
	mm.instance_count = mote_n
	var rng := RandomNumberGenerator.new()
	rng.seed = 90127
	for i in mote_n:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var msh := Shader.new()
	msh.code = _MOTE_SHADER
	_motes_mat = ShaderMaterial.new()
	_motes_mat.shader = msh
	_motes_mat.set_shader_parameter("field_half", MOTE_FIELD_HALF)
	# fewer specks on WebGL2: each carries a little more light so the beam reads the same
	_motes_mat.set_shader_parameter("gain", MOTE_GAIN * (1.35 if _is_web else 1.0))
	_motes_mmi = MultiMeshInstance3D.new()
	_motes_mmi.name = "BeamDust"
	_motes_mmi.multimesh = mm
	_motes_mmi.material_override = _motes_mat
	_motes_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_motes_mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_motes_mmi.layers = 1
	var b := MOTE_FIELD_HALF + 0.5
	_motes_mmi.custom_aabb = AABB(Vector3(-b, -b, -b), Vector3(b, b, b) * 2.0)
	# moved and filled from _process, not physics: no interpolation (it would warn and lag a frame)
	_motes_mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_motes_mmi.visible = false
	add_child(_motes_mmi)


func _allocate_combat_atmosphere() -> void:
	# Hot fragments / embers: CPU-simulated (they bounce on the real floor), drawn as one MultiMesh
	_ember_cap = EMBERS_WEB if _is_web else EMBERS_DESKTOP
	var eq := QuadMesh.new()
	eq.size = Vector2(1.0, 1.0)
	_ember_mm = MultiMesh.new()
	_ember_mm.transform_format = MultiMesh.TRANSFORM_3D
	_ember_mm.use_custom_data = true
	_ember_mm.mesh = eq
	_ember_mm.instance_count = _ember_cap
	_ember_mm.visible_instance_count = 0
	var esh := Shader.new()
	esh.code = _EMBER_SHADER
	var emat := ShaderMaterial.new()
	emat.shader = esh
	_ember_mmi = MultiMeshInstance3D.new()
	_ember_mmi.name = "HotFragments"
	_ember_mmi.multimesh = _ember_mm
	_ember_mmi.material_override = emat
	_ember_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ember_mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_ember_mmi.layers = 1
	_ember_mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_ember_mmi)

	# Lingering impact dust and post-burst gunsmoke: the existing lit soft-particle emitters, slower and longer lived
	for i in (2 if _is_web else 6):
		var hz := _make_soft_lit_emitter("ImpactHaze_%d" % i, _tex_smoke_puff, Color(0.70, 0.67, 0.62, 0.20),
			6 if not _is_web else 4, 2.3, Vector2(0.62, 0.62), 0.12, 0.55, 60.0, 0.10, 0.50, 0.78, 0.95)
		hz.explosiveness = 0.72
		var hpm := hz.process_material as ParticleProcessMaterial
		hpm.damping_min = 0.6
		hpm.damping_max = 1.4
		hpm.scale_min = 0.8
		hpm.scale_max = 1.6
		_haze_pool.append(hz)
	for i in (1 if _is_web else 3):
		# thin and dim: it hangs right in the weapon light, which would otherwise blow it up into a white ball
		var gs := _make_soft_lit_emitter("BurstSmoke_%d" % i, _tex_smoke_puff, Color(0.66, 0.68, 0.72, 0.07),
			6 if not _is_web else 4, 3.4, Vector2(0.95, 0.95), 0.08, 0.30, 50.0, 0.14, 0.6, 0.80, 0.40)
		gs.explosiveness = 0.35
		var gpm := gs.process_material as ParticleProcessMaterial
		gpm.damping_min = 0.4
		gpm.damping_max = 1.0
		gpm.scale_min = 0.7
		gpm.scale_max = 1.8
		gpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		gpm.emission_sphere_radius = 0.10
		_gunsmoke_pool.append(gs)
	# Crimson aerosol: the soft red cloud a hit throws toward the shooter, under the droplet mist and arterial streaks
	# (those are a few pixels each at combat range and vanish against a bloodied body). Lit by the scene: the weapon light
	# turns it crimson, the dark swallows it. Same process-shader features as the gunsmoke (sphere emission + colour
	# ramp), so it adds no particle shader variant to the WebGL2 boot compile.
	var puff_grad := Gradient.new()
	puff_grad.offsets = PackedFloat32Array([0.0, 0.07, 0.4, 1.0])
	puff_grad.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.0)])
	var puff_ramp := GradientTexture1D.new()
	puff_ramp.gradient = puff_grad
	for i in (2 if _is_web else 4):
		# a lit aerosol scatters far more light than the dark liquid it came from: a brighter crimson than the droplets,
		# and the red-only tint keeps the soft knee from ever bleaching it pink or white in a hot lamp
		var bp := _make_soft_lit_emitter("BloodPuff_%d" % i, _tex_smoke_puff, Color(0.50, 0.025, 0.03, 0.6),
			5 if not _is_web else 4, 0.62, Vector2(0.40, 0.40), 0.25, 0.95, 55.0, -0.55, 0.05, 0.60, 0.5)
		bp.explosiveness = 0.95
		var bpm := bp.process_material as ParticleProcessMaterial
		bpm.damping_min = 2.2
		bpm.damping_max = 3.8
		bpm.color_ramp = puff_ramp
		bpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		bpm.emission_sphere_radius = 0.05
		_blood_puff_pool.append(bp)


## The crimson aerosol of one hit: `toward` points back at the shooter (the spray leaves the wound that way).
func _spawn_blood_puff(pos: Vector3, toward: Vector3, intensity: float) -> void:
	if _blood_puff_pool.is_empty():
		return
	var bp := _blood_puff_pool[_blood_puff_idx % _blood_puff_pool.size()]
	_blood_puff_idx += 1
	bp.global_transform = Transform3D(_orient_along_dir((toward.normalized() + Vector3.UP * 0.25).normalized()), pos)
	var bpm := bp.process_material as ParticleProcessMaterial
	var k := clampf(intensity, 0.8, 1.6)
	bpm.scale_min = 0.75 * k
	bpm.scale_max = 1.35 * k
	bpm.initial_velocity_min = 0.25 * k
	bpm.initial_velocity_max = 0.95 * k
	bp.restart()
	bp.emitting = true


func _spawn_haze(pos: Vector3, dir: Vector3, tint: Color) -> void:
	if _haze_pool.is_empty():
		return
	var hz := _haze_pool[_haze_idx % _haze_pool.size()]
	_haze_idx += 1
	hz.global_transform = Transform3D(_orient_along_dir(dir), pos)
	var hm := hz.draw_pass_1.material as ShaderMaterial
	if hm:
		hm.set_shader_parameter("tint_color", tint)
	hz.restart()
	hz.emitting = true


## Hot metal fragments thrown off a ricochet: they arc, bounce on the floor under the hit and cool.
func _spawn_hot_fragments(pos: Vector3, normal: Vector3, refl: Vector3, count: int) -> void:
	var floor_y := pos.y - 3.0
	var space := get_world_3d().direct_space_state if get_world_3d() else null
	if space:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.05, pos - Vector3.UP * 3.0, 1))
		if not hit.is_empty():
			floor_y = (hit["position"] as Vector3).y
	var n := normal.normalized() if normal.length_squared() > 0.001 else Vector3.UP
	var r := refl.normalized() if refl.length_squared() > 0.001 else n
	for i in count:
		var d := (r * 0.55 + n * 0.45 + Vector3(randf_range(-0.6, 0.6), randf_range(-0.2, 0.7), randf_range(-0.6, 0.6))).normalized()
		_add_ember({"p": pos, "v": d * randf_range(2.2, 5.4), "age": 0.0, "life": randf_range(0.7, 1.5),
			"floor": floor_y, "drift": false, "size": randf_range(0.0045, 0.0075), "seed": randf() * 50.0})


## Rising embers off a blast or a fire: buoyant, wandering, flickering, gone in a couple of seconds.
func _spawn_drift_embers(pos: Vector3, count: int, spread: float) -> void:
	for i in count:
		var off := Vector3(randf_range(-1.0, 1.0), randf_range(0.0, 0.6), randf_range(-1.0, 1.0)) * spread
		var v := Vector3(randf_range(-0.9, 0.9), randf_range(0.6, 2.4), randf_range(-0.9, 0.9))
		_add_ember({"p": pos + off, "v": v, "age": 0.0, "life": randf_range(1.2, 2.8), "floor": -1e9,
			"drift": true, "size": randf_range(0.006, 0.011), "seed": randf() * 50.0})


func _add_ember(e: Dictionary) -> void:
	if _ember_cap <= 0:
		return
	if _embers.size() >= _ember_cap:
		_embers.pop_front() # the oldest has cooled the most
	_embers.append(e)


func _find_player() -> Node3D:
	if _player_ref != null and is_instance_valid(_player_ref):
		return _player_ref
	_player_ref = null
	var vp := get_parent()
	var gm := vp.get_parent() if vp else null
	if gm != null and "player" in gm:
		var p = gm.get("player")
		if p is Node3D:
			_player_ref = p
	return _player_ref


func _update_atmosphere(delta: float) -> void:
	var p := _find_player()
	if p != null and p.is_inside_tree():
		_update_beam_dust(p)
		_update_beam_cone(p)
		if not _pools_ready:
			return
		_update_gunsmoke(p, delta)
		_hz_scan_t -= delta
		if _hz_scan_t <= 0.0:
			_hz_scan_t = 0.1
			_scan_hazards(p, 0.1)
		_tick_fire_embers(p, delta)
	if not _pools_ready:
		return
	_tick_embers(delta)
	_pool_age_t -= delta
	if _pool_age_t <= 0.0:
		_pool_age_t = 0.5
		_age_pools()


func _update_beam_dust(p: Node3D) -> void:
	var lamp := p.get("flashlight") as SpotLight3D
	var cam := p.get("camera") as Camera3D
	var on := bool(p.get("flashlight_on")) and lamp != null and lamp.visible and cam != null
	_lamp_k = clampf(lamp.light_energy / LAMP_ENERGY_REF, 0.0, 1.0) if on else 0.0
	if _motes_mmi == null:
		return
	if not on or lamp.light_energy < 0.05:
		if _motes_warm_frames > 0:
			_motes_warm_frames -= 1
		elif _motes_mmi.visible:
			_motes_mmi.visible = false
		return
	var cxf := cam.global_transform
	var fwd := -cxf.basis.z
	var center := cxf.origin + fwd * (MOTE_FIELD_HALF * 0.8)
	_motes_mmi.visible = true
	_motes_mmi.global_position = center
	var lxf := lamp.global_transform
	var ang := deg_to_rad(clampf(lamp.spot_angle, 5.0, 80.0))
	_motes_mat.set_shader_parameter("field_center", center)
	_motes_mat.set_shader_parameter("lamp_pos", lxf.origin)
	_motes_mat.set_shader_parameter("lamp_dir", -lxf.basis.z.normalized())
	_motes_mat.set_shader_parameter("lamp_cos_outer", cos(ang))
	_motes_mat.set_shader_parameter("lamp_cos_inner", cos(ang * 0.55))
	_motes_mat.set_shader_parameter("lamp_range", minf(lamp.spot_range, 12.0))
	_air_t -= get_process_delta_time()
	if _air_t <= 0.0:
		_air_t = 0.5
		_air = _beam_air(p)
	_motes_mat.set_shader_parameter("lamp_energy", _lamp_k * _air)


## How dusty the air ahead of the lamp is: 1 indoors, 0.3 out in the open snow. The horde map tells by the player's own
## fleck emitter (it stops past the tunnel mouth); a campaign chapter by its number (Chapter 5 is the surface).
func _beam_air(p: Node3D) -> float:
	var gm := get_parent().get_parent() if get_parent() != null else null
	var camp = gm.get("campaign") if (gm != null and "campaign" in gm) else null
	var world = gm.get("world") if (gm != null and "world" in gm) else null
	if camp != null and is_instance_valid(camp) and world != null and is_instance_valid(world) and "chapter" in world:
		var ch = world.get("chapter")
		var num := int(ch.call("number")) if (ch != null and ch.has_method("number")) else 0
		return 0.45 if num == 5 else 1.0
	var dm := p.get("dust_motes") as GPUParticles3D
	return 1.0 if (dm == null or dm.emitting) else 0.3


## The weapon-light haze cone: fewer march steps on WebGL2, and on Compatibility (no depth texture in the shader) the
## beam is cut where it lands: up to five probe rays along the cone give the planes of the surfaces it hits.
func _update_beam_cone(p: Node3D) -> void:
	var cone := p.get("flashlight_cone") as MeshInstance3D
	if cone == null:
		return
	var mat := cone.material_override as ShaderMaterial
	if mat == null:
		return
	if not _beam_steps_set:
		_beam_steps_set = true
		if _is_web:
			mat.set_shader_parameter("march_steps", 6)
	# the haze follows the lamp: dips, sputter and the iris wall-dim thin it with the light
	mat.set_shader_parameter("energy", _lamp_k)
	_update_thin_air_beam(p, cone, mat)
	if not _is_compat or not cone.visible or not cone.is_inside_tree():
		return
	var space := get_world_3d().direct_space_state if get_world_3d() else null
	if space == null:
		return
	var xf := cone.global_transform
	var h := 2.5 # player_bodycam.gd builds the cone 5 m long
	var r0 := 0.025
	var r1 := 1.15
	var axis := xf.basis.y.normalized()
	var origin := xf * Vector3(0.0, -h + 0.04, 0.0)
	var tan_off := tan(atan((r1 - r0) / (2.0 * h)) * 0.72)
	var sx := xf.basis.x.normalized() * tan_off
	var sz := xf.basis.z.normalized() * tan_off
	var dirs := [axis, (axis + sx).normalized(), (axis - sx).normalized(), (axis + sz).normalized(), (axis - sz).normalized()]
	var excl: Array[RID] = []
	if p is CollisionObject3D:
		excl.append((p as CollisionObject3D).get_rid())
	if _clip_planes.size() != BEAM_CLIP_RAYS:
		_clip_planes.resize(BEAM_CLIP_RAYS)
	var count := 0
	for d: Vector3 in dirs:
		var q := PhysicsRayQueryParameters3D.create(origin, origin + d * (2.0 * h + 0.3), 1)
		q.exclude = excl
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		var n: Vector3 = (hit["normal"] as Vector3).normalized()
		if n.dot(d) > 0.0:
			n = -n
		var w := n.dot(hit["position"] as Vector3)
		var dup := false
		for k in count:
			var o := _clip_planes[k]
			if Vector3(o.x, o.y, o.z).dot(n) > 0.995 and absf(o.w - w) < 0.04:
				dup = true
				break
		if not dup:
			_clip_planes[count] = Vector4(n.x, n.y, n.z, w)
			count += 1
	mat.set_shader_parameter("clip_plane_count", count)
	mat.set_shader_parameter("clip_planes", _clip_planes)


## Forward+ with the engine's volumetric fog on leaves the weapon-light shaft to the fog, but campaign air is thin (the
## Chapter 1 crypt runs density 0.016 x lamp fog energy 0.72) and scatters too little to show one. In the campaign the
## same haze cone the Compatibility path draws is added on desktop, scaled by how thin the air is, so the beam never
## vanishes; dense fog keeps the engine shaft alone. Horde maps keep their tuned tunnel fog volumes untouched.
func _update_thin_air_beam(p: Node3D, cone: MeshInstance3D, mat: ShaderMaterial) -> void:
	if _is_compat:
		return
	var lamp := p.get("flashlight") as SpotLight3D
	var want := bool(p.get("flashlight_on")) and lamp != null and lamp.visible and not cone.visible and cone.is_inside_tree()
	if want:
		_thin_air_t -= get_process_delta_time()
		if _thin_air_t <= 0.0:
			_thin_air_t = 1.0
			_thin_air = _thin_air_amount(lamp)
		want = _thin_air > 0.02
	if not want:
		if _thin_beam != null and is_instance_valid(_thin_beam) and _thin_beam.visible:
			_thin_beam.visible = false
		return
	if _thin_beam == null or not is_instance_valid(_thin_beam) or _thin_beam.get_parent() != cone.get_parent():
		if _thin_beam != null and is_instance_valid(_thin_beam):
			_thin_beam.queue_free()
		_thin_beam = MeshInstance3D.new()
		_thin_beam.name = "ThinAirBeam"
		_thin_beam.mesh = cone.mesh
		_thin_beam.material_override = mat.duplicate()
		_thin_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_thin_beam.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		_thin_beam.layers = cone.layers
		cone.get_parent().add_child(_thin_beam)
	_thin_beam.transform = cone.transform
	_thin_beam.visible = true
	var tm := _thin_beam.material_override as ShaderMaterial
	tm.set_shader_parameter("intensity", mat.get_shader_parameter("intensity"))
	tm.set_shader_parameter("energy", _lamp_k * _thin_air)


## 0..1: how little the engine fog scatters the weapon light here (1 = no visible engine shaft). 0 outside the campaign.
func _thin_air_amount(lamp: SpotLight3D) -> float:
	var gm := get_parent().get_parent() if get_parent() != null else null
	var camp = gm.get("campaign") if (gm != null and "campaign" in gm) else null
	if camp == null or not is_instance_valid(camp):
		return 0.0
	var env: Environment = get_world_3d().environment if get_world_3d() != null else null
	var cam := get_viewport().get_camera_3d() if get_viewport() != null else null
	if cam != null and cam.environment != null:
		env = cam.environment
	if env == null or not env.volumetric_fog_enabled:
		return 1.0
	var scatter := env.volumetric_fog_density * lamp.light_volumetric_fog_energy
	return 1.0 - clampf((scatter - 0.006) / 0.03, 0.0, 1.0)


## A long burst leaves its smoke hanging: rounds fired close together heat the barrel; when the burst stops (or every
## 0.7 s while it keeps going) a slow cloud is let go just ahead of the muzzle.
func _update_gunsmoke(p: Node3D, delta: float) -> void:
	if _gunsmoke_pool.is_empty():
		return
	var shots := int(p.get("shots_fired")) if p.get("shots_fired") != null else 0
	var now := Time.get_ticks_msec() * 0.001
	if _last_shots < 0 or shots < _last_shots:
		_last_shots = shots
	var new_shots := shots - _last_shots
	_last_shots = shots
	for i in mini(new_shots, 6):
		_shot_stamps.append(now)
		_burst_heat = minf(1.8, _burst_heat + 0.2)
	while not _shot_stamps.is_empty() and now - _shot_stamps[0] > 1.6:
		_shot_stamps.pop_front()
	_burst_heat = maxf(0.0, _burst_heat - delta * 0.32)
	_smoke_cd = maxf(0.0, _smoke_cd - delta)
	if _shot_stamps.size() < 5 or _burst_heat < 0.7 or _smoke_cd > 0.0:
		return
	var since_last := now - _shot_stamps[_shot_stamps.size() - 1]
	if since_last < 0.22 and _shot_stamps.size() < 9:
		return
	var rig := p.get("muzzle_flash_rig") as Node3D
	var cam := p.get("camera") as Camera3D
	if rig == null or cam == null:
		return
	var fwd := -cam.global_transform.basis.z
	# let go a little ahead of the muzzle and above the sight line, so it rises across the beam instead of filling the lens
	var at := rig.global_position + fwd * 0.9 + Vector3.UP * 0.1
	var gs := _gunsmoke_pool[_gunsmoke_idx % _gunsmoke_pool.size()]
	_gunsmoke_idx += 1
	gs.global_transform = Transform3D(_orient_along_dir((Vector3.UP + fwd * 0.6).normalized()), at)
	var gm := gs.draw_pass_1.material as ShaderMaterial
	if gm:
		# thin wisps: the low lit cap (max_lit) keeps them from blooming into a white ball inside the lamp
		gm.set_shader_parameter("tint_color", Color(0.66, 0.68, 0.72, clampf(0.12 + 0.05 * _burst_heat, 0.12, 0.2)))
	gs.restart()
	gs.emitting = true
	_smoke_cd = 0.7
	_burst_heat *= 0.6


func _hz_key(h: Dictionary) -> String:
	var pv = h.get("pos", Vector3.ZERO)
	var pos: Vector3 = pv if pv is Vector3 else Vector3.ZERO
	return "%s|%d|%d|%d" % [str(h.get("kind", "")), int(pos.x * 20.0), int(pos.y * 20.0), int(pos.z * 20.0)]


## New frag blasts throw a shower of rising embers (once); live fires are tracked for a slow ember drift.
func _scan_hazards(p: Node3D, step: float) -> void:
	var hz = p.get("_hazards")
	for k in _hz_seen.keys():
		_hz_seen[k] = float(_hz_seen[k]) + step
		if float(_hz_seen[k]) > 6.0:
			_hz_seen.erase(k)
	if not (hz is Array):
		return
	for h in hz:
		if not (h is Dictionary):
			continue
		var kind := str(h.get("kind", ""))
		if kind != "frag_blast":
			continue
		var key := _hz_key(h)
		if _hz_seen.has(key):
			_hz_seen[key] = 0.0
			continue
		_hz_seen[key] = 0.0
		if float(h.get("age", 0.0)) < 0.6:
			var pos: Vector3 = h.get("pos", Vector3.ZERO)
			_spawn_drift_embers(pos + Vector3.UP * 0.35, 26 if not _is_web else 8, 0.5)
			_spawn_hot_fragments(pos + Vector3.UP * 0.25, Vector3.UP, Vector3.UP, 10 if not _is_web else 4)


func _tick_fire_embers(p: Node3D, delta: float) -> void:
	_fire_ember_t -= delta
	if _fire_ember_t > 0.0:
		return
	_fire_ember_t = 0.35 if _is_web else 0.12
	var hz = p.get("_hazards")
	if not (hz is Array) or (hz as Array).is_empty():
		return
	var cam_p := p.global_position
	var fires: Array = []
	for h in hz:
		if h is Dictionary and str(h.get("kind", "")) == "fire":
			var fp = h.get("pos", null)
			if fp is Vector3 and (fp as Vector3).distance_squared_to(cam_p) < 196.0:
				fires.append(h)
	if fires.is_empty():
		return
	var f: Dictionary = fires[randi() % fires.size()]
	var rad := clampf(float(f.get("radius", 0.8)), 0.3, 2.0)
	var at: Vector3 = (f["pos"] as Vector3) + Vector3(randf_range(-rad, rad) * 0.7, 0.25, randf_range(-rad, rad) * 0.7)
	_spawn_drift_embers(at, 1, 0.15)


func _tick_embers(delta: float) -> void:
	if _ember_mm == null:
		return
	if _embers.is_empty():
		if _ember_mm.visible_instance_count != 0:
			_ember_mm.visible_instance_count = 0
		return
	var t := Time.get_ticks_msec() * 0.001
	var i := 0
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	while i < _embers.size():
		var e: Dictionary = _embers[i]
		var age := float(e["age"]) + delta
		e["age"] = age
		var life := float(e["life"])
		if age >= life:
			_embers.remove_at(i)
			continue
		var pos: Vector3 = e["p"]
		var v: Vector3 = e["v"]
		if bool(e["drift"]):
			v += Vector3(randf_range(-1.0, 1.0), randf_range(-0.2, 0.8), randf_range(-1.0, 1.0)) * (1.6 * delta)
			v.y += (1.1 - age * 0.6) * delta
			v *= exp(-1.3 * delta)
		else:
			v.y -= 9.8 * delta
			v *= exp(-0.55 * delta)
		pos += v * delta
		var fl := float(e["floor"])
		if pos.y < fl + 0.008:
			pos.y = fl + 0.008
			if v.y < 0.0:
				v.y = -v.y * 0.36
				v.x *= 0.55
				v.z *= 0.55
				if v.y < 0.25:
					v.y = 0.0
		e["p"] = pos
		e["v"] = v
		i += 1
	var n := _embers.size()
	for k in n:
		var e: Dictionary = _embers[k]
		var pos: Vector3 = e["p"]
		var v: Vector3 = e["v"]
		var age := float(e["age"])
		var life := float(e["life"])
		var u := age / life
		var heat := clampf(1.0 - u * 1.15, 0.0, 1.0)
		var alpha := 1.0 - smoothstep(0.75, 1.0, u)
		var size := float(e["size"])
		var spd := v.length()
		var dir := v / spd if spd > 0.05 else Vector3.UP
		var slen := size * 2.0
		if bool(e["drift"]):
			heat = clampf(0.55 + 0.45 * (1.0 - u), 0.0, 1.0) * (0.78 + 0.22 * sin(t * 19.0 + float(e["seed"])))
			slen = size * 1.6 + spd * 0.012
		else:
			slen = clampf(size * 2.0 + spd * 0.018, size * 2.0, 0.085)
		var side := dir.cross(Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).normalized()
		var fwd := side.cross(dir).normalized()
		_ember_mm.set_instance_transform(k, Transform3D(Basis(side * size, dir * slen, fwd), pos))
		_ember_mm.set_instance_custom_data(k, Color(heat, alpha, 0.0, 0.0))
		lo = lo.min(pos)
		hi = hi.max(pos)
	_ember_mm.visible_instance_count = n
	_ember_mmi.custom_aabb = AABB(lo - Vector3(0.2, 0.2, 0.2), (hi - lo) + Vector3(0.4, 0.4, 0.4))


## Pools skin over: fully wet for a while, then darker and duller over a couple of minutes.
func _age_pools() -> void:
	var now := Time.get_ticks_msec()
	for entry in _blood_pools:
		if not entry.has("born"):
			continue
		var mi: MeshInstance3D = entry["mesh"]
		if not mi.visible:
			continue
		var secs := float(now - int(entry["born"])) * 0.001
		var a := clampf((secs - POOL_AGE_DELAY) / POOL_AGE_SECONDS, 0.0, 1.0)
		if absf(a - float(entry.get("age", 0.0))) >= 0.01 or (a >= 1.0 and float(entry.get("age", 0.0)) < 1.0):
			entry["age"] = a
			(entry["mat"] as ShaderMaterial).set_shader_parameter("age", a)
