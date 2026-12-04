class_name WebMaterialCanon
extends RefCounted

## Web-only (WebGL2) material canonicalizer.
##
## Godot generates one shader per distinct BaseMaterial3D feature key, and on WebGL2 every shader costs several
## blocking program links (~0.25 s each). The game's GLBs, kits and procedural materials produce dozens of keys that
## differ only in switches that are visually inert for that material: normal mapping without a normal map, AO without
## an AO map, emission switched off with a black colour, or texture channels with no texture behind them. This pass
## normalises those switches in place so most lit materials share a handful of shaders:
##   * normal mapping on; a material without a normal map samples a shared 1x1 flat normal (0.5, 0.5, 1)
##   * AO on; a material without AO samples a shared 1x1 white map (AO 1.0 == no occlusion). ORM materials whose
##     packed map would start occluding keep AO off
##   * emission on when the stored emission is black and untextured (adds 0; a script that enables emission later
##     has to set a colour anyway)
##   * roughness channels with no texture (or a grayscale roughness map) read G like the glTF materials; metallic
##     channels with no texture are reset
## Albedo, roughness, metallic, alpha, transparency, cull mode, emission colours, UVs and every texture that was
## really bound are untouched, so the picture is the same while the shader count drops. Scripts that test emission
## use WebMaterialCanon.emits(), which ignores the inert black emission.
##
## Run apply_tree() after WorldBuilder's static batching; nodes added later are handled by GameManager.

const META_DONE := &"_web_canon"

static var _done := {}            # BaseMaterial3D -> true once normalised (or found ineligible)
static var _flat_normal: ImageTexture
static var _white: ImageTexture
static var _black: ImageTexture
static var enabled := false
static var converted := 0


static func setup() -> void:
	enabled = OS.has_feature("web") or OS.get_cmdline_user_args().has("--web-canon")
	if not enabled or _flat_normal != null:
		return
	var n := Image.create(1, 1, false, Image.FORMAT_RGB8)
	n.set_pixel(0, 0, Color8(128, 128, 255))
	_flat_normal = ImageTexture.create_from_image(n)
	var w := Image.create(1, 1, false, Image.FORMAT_RGB8)
	w.set_pixel(0, 0, Color.WHITE)
	_white = ImageTexture.create_from_image(w)
	var b := Image.create(1, 1, false, Image.FORMAT_RGB8)
	b.set_pixel(0, 0, Color.BLACK)
	_black = ImageTexture.create_from_image(b)


## Forget which materials were normalised (called as a game scene leaves the tree, so a reload does not keep the old
## scene's materials alive). The three 1 px fallback textures are reused.
static func release_scene_state() -> void:
	_done.clear()
	converted = 0


## True when the material really emits light (an enabled emission that is black and untextured does not).
static func emits(m: BaseMaterial3D) -> bool:
	if m == null or not m.emission_enabled:
		return false
	return (m.emission_texture != null and m.emission_texture != _black) or m.emission != Color.BLACK


static func is_fallback(tex: Texture2D) -> bool:
	return tex != null and (tex == _flat_normal or tex == _white or tex == _black)


## Canonicalize every geometry instance under `root` (inclusive).
static func apply_tree(root: Node) -> void:
	if not enabled or root == null:
		return
	_apply_node(root)
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		_apply_node(n)


static func _apply_node(n: Node) -> void:
	if not (n is GeometryInstance3D) or n.has_meta(META_DONE):
		return
	n.set_meta(META_DONE, true)
	var gi := n as GeometryInstance3D
	normalize(gi.material_override)
	var mesh: Mesh = null
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		mesh = mi.mesh
		if mesh:
			for s in mesh.get_surface_count():
				normalize(mi.get_surface_override_material(s))
	elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh:
		mesh = (n as MultiMeshInstance3D).multimesh.mesh
	if mesh:
		for s in mesh.get_surface_count():
			normalize(mesh.surface_get_material(s))


static func normalize(mat: Material) -> void:
	while mat != null:
		if mat is BaseMaterial3D and not _done.has(mat):
			_done[mat] = true
			var m := mat as BaseMaterial3D
			if _eligible(m) and _normalize(m):
				converted += 1
		mat = mat.next_pass


static func _eligible(m: BaseMaterial3D) -> bool:
	if m.shading_mode != BaseMaterial3D.SHADING_MODE_PER_PIXEL:
		return false
	# Exotic features keep their own shader; they are rare and normalising around them buys nothing.
	if m.heightmap_enabled or m.refraction_enabled or m.detail_enabled or m.subsurf_scatter_enabled \
			or m.backlight_enabled or m.anisotropy_enabled or m.grow or m.use_point_size \
			or m.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED or m.proximity_fade_enabled \
			or m.distance_fade_mode != BaseMaterial3D.DISTANCE_FADE_DISABLED:
		return false
	return true


static func _is_grayscale_rough(t: Texture2D) -> bool:
	var p := t.resource_path.to_lower()
	return p.begins_with("res://assets/textures/") and (p.ends_with("_rough.jpg") or p.ends_with("_roughness.jpg"))


static func _normalize(m: BaseMaterial3D) -> bool:
	var changed := false
	var is_orm := m is ORMMaterial3D
	if not m.normal_enabled:
		m.normal_enabled = true
		changed = true
	if m.normal_texture == null:
		m.normal_texture = _flat_normal
	if not m.ao_enabled:
		if not is_orm:
			m.ao_enabled = true
			m.ao_texture = _white
			changed = true
		elif (m as ORMMaterial3D).orm_texture == null:
			m.ao_enabled = true
			changed = true
	if not m.emission_enabled and m.emission == Color.BLACK and m.emission_texture == null:
		m.emission_enabled = true
		m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
		changed = true
	if m.emission_enabled and m.emission_texture == null and m.emission_operator == BaseMaterial3D.EMISSION_OP_ADD:
		m.emission_texture = _black
	# WebGL2 only: fold rare clearcoat / rim-light flags into standard PBR roughness so they don't spawn
	# 6 extra StandardMaterial3D shader families (~36 blocking ANGLE/FXC program links!).
	if m.clearcoat_enabled:
		m.clearcoat_enabled = false
		m.roughness = maxf(m.roughness * 0.88, 0.08)
		changed = true
	if m.rim_enabled:
		m.rim_enabled = false
		changed = true
	# Roughness & metallic channels are part of the shader key. glTF ORM materials read G for roughness and B for
	# metallic, so untextured materials MUST match G / B (not R!) to collapse into the exact same WebGL2 shader!
	var rt := m.roughness_texture
	if is_orm or rt == null or (m.roughness_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_RED and _is_grayscale_rough(rt)):
		if m.roughness_texture_channel != BaseMaterial3D.TEXTURE_CHANNEL_GREEN:
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			changed = true
	if (is_orm or m.metallic_texture == null) and m.metallic_texture_channel != BaseMaterial3D.TEXTURE_CHANNEL_BLUE:
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		changed = true
	return changed
