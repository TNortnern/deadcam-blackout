extends ChapterDef
## Chapter 1: THE OUBLIETTE (Sub-Level Zero). A limestone catacomb prison under Fort Blackwood: Holding Cell 04, the
## Solitary Row where light first wakes something, the Oubliette Gallery of shrouded burial niches, the Crypt Passage
## ("count them"), the flooded Cistern Maintenance room with the crowbar, the Hand-Crank Gatehouse and the B4 lift.
## The gate winch has lost its handle: a crouch-only drain from the cistern leads to the Turnkey's Lodge, where it lies,
## and a barred latch there breaks back into the gallery through the back of a burial niche.
##
## +X is east, -Z is north. The golden path runs north, west to the cistern, back, north to the winch, west to the
## cistern again, south and east through the drain, back through the niche door, then north to the lift.

## Dark olive field uniform for the two dead soldiers: the stock gear reads as flat pale grey at arm's length.
## The stock trouser texture is almost blank, so that one surface is re-clothed in the creased field canvas.
const FATIGUES := {"tint_mul": Color(0.9, 0.94, 0.68), "albedo_gamma": 0.86, "mud_strength": 0.14,
		"blood_stain_strength": 0.24, "wet_rain_strength": 0.0, "weave_strength": 1.15,
		"recloth": {"match": "zh_tactical_suit", "albedo": "res://assets/textures/torn_field_canvas.jpg",
				"normal": "res://assets/textures/torn_field_canvas_normal.jpg", "uv_scale": Vector2(2.5, 2.5),
				"tint": Color(0.286, 0.307, 0.192), "mud_strength": 0.06, "blood_stain_strength": 0.08}}
const GLB_LIST := ["prop_gurney", "prop_breach_gate", "folding_wooden_stool", "medical_box", "clipboard", "trashbag",
		"wooden_table", "wooden_crate", "wine_barrel", "wooden_lantern", "ammo_box", "weapon_melee_crowbar",
		"vault_brickfall", "prop_campaign_shroud_seated", "prop_campaign_shroud_floor", "prop_campaign_shroud_heap",
		"prop_campaign_winch"]
## The props built for the campaign (tools/build_campaign_*.py), named in full so the export scan can read them
const CAMPAIGN_PROPS := ["res://assets/models/prop_campaign_shroud_seated.glb",
		"res://assets/models/prop_campaign_shroud_floor.glb", "res://assets/models/prop_campaign_shroud_heap.glb",
		"res://assets/models/prop_campaign_winch.glb"]
const STENCIL := "res://assets/textures/campaign_stencil_b4.png"

const SEATED := "SEATED"
const FLOOR := "FLOOR"
const STANDING := "STANDING"

const NICHE_HALF := 1.05
const GALLERY_NICHES_Z := [-14.6, -17.8, -21.0, -24.2, -27.4]
const GATE_ALCOVES_Z := [-36.8, -40.0]
const FIFTH_SPOT := Vector3(-17.75, 0.0, -37.6)
const AMBUSH_SPOT := Vector3(-14.45, 0.0, -32.95)
const AMBUSH_YAW := -PI * 0.5
## The one burial niche whose back is the Turnkey's Lodge door
const NICHE_DOOR_Z := -21.0

## The winch's crank wheel, shown on the spindle once the handle has been fitted
var _winch_crank: Node3D = null
## The winch's chain drum, geared 4:1 off the crank: it turns the other way at a quarter of the crank's rate
var _winch_drum: Node3D = null
var _winch_drum_rest := Transform3D.IDENTITY
var _winch_drum_angle := 0.0
var _winch_crank_angle := 0.0


func id() -> String:
	return "ch1_oubliette"


func number() -> int:
	return 1


func title() -> String:
	return "CHAPTER 1  ·  THE OUBLIETTE"


func next_chapter() -> String:
	return "ch2_cellblock"


func unit_stamp() -> String:
	return "CPL. REYES // UNIT-04"


func nav_path() -> String:
	return "res://assets/baked/campaign/nav_ch1.res"


func bounds() -> AABB:
	return AABB(Vector3(-22.5, -0.5, -55.5), Vector3(27.5, 3.4, 62.5))


func glb_list() -> Array:
	return GLB_LIST


func text_overrides() -> Dictionary:
	return {"load_assets": "LOADING SUB-LEVEL ZERO...", "load_build": "BUILDING SUB-LEVEL ZERO...",
			"load_warm": "WARMING UP SUB-LEVEL ZERO...", "load_warm_rooms": "CELLS, GALLERY & GATEHOUSE"}


## The two mouths of the drain: crouch to get in, and no standing up until out the other end.
func low_zones() -> Array:
	return [
		{"under": _box(-20.9, -19.45, -39.66, -20.45, -0.5, 2.0), "mouth": _box(-20.9, -19.45, -40.5, -39.66, -0.5, 2.0)},
		{"under": _box(-20.9, -8.64, -21.9, -20.45, -0.5, 2.0), "mouth": _box(-8.64, -7.8, -21.9, -20.45, -0.5, 2.0)},
	]


func environment() -> Dictionary:
	return {"ambient": Color(0.050, 0.058, 0.075), "ambient_compat": 0.090, "ambient_forward": 0.030,
			"fog_density": 0.012, "volumetric_density": 0.016}


static func _box(x0: float, x1: float, z0: float, z1: float, y0 := -1.0, y1 := 4.0) -> AABB:
	return AABB(Vector3(x0, y0, z0), Vector3(x1 - x0, y1 - y0, z1 - z0))


func rooms() -> Array:
	return [
		{"id": "cell04", "zone": "Holding Cell 04", "boxes": [_box(-2.3, 2.3, 2.1, 6.5)]},
		{"id": "row", "zone": "Solitary Row", "boxes": [_box(-2.55, 1.8, -12.15, 2.1), _box(1.5, 3.7, -9.1, -6.1)]},
		{"id": "gallery", "zone": "Oubliette Gallery", "boxes": [_box(-3.4, 3.4, -30.9, -12.15), _box(-2.45, 3.4, -34.15, -30.9)]},
		{"id": "crypt", "zone": "Crypt Passage", "boxes": [_box(-18.3, -2.45, -33.7, -30.9)]},
		# The passage turns a blind corner: its north leg is its own room so nothing past the turn is drawn from afar
		{"id": "crypt_n", "zone": "Crypt Passage", "boxes": [_box(-18.3, -15.3, -39.15, -33.4)]},
		{"id": "cistern", "zone": "Cistern Maintenance", "boxes": [_box(-21.9, -12.9, -47.9, -39.15)]},
		{"id": "gatehouse", "zone": "Crank Gatehouse", "boxes": [_box(-5.3, 5.3, -46.15, -34.15)]},
		{"id": "vestibule", "zone": "B4 Service Lift", "boxes": [_box(-2.5, 2.5, -54.7, -46.15)]},
		# The drain bends once: each leg is its own room, so neither is drawn from beyond the bend
		{"id": "culvert_a", "zone": "Drainage Culvert", "boxes": [_box(-21.2, -19.15, -39.0, -20.15)]},
		{"id": "culvert_b", "zone": "Drainage Culvert", "boxes": [_box(-19.15, -9.0, -22.2, -20.15)]},
		{"id": "lodge", "zone": "Turnkey's Lodge", "boxes": [_box(-9.0, -3.16, -24.7, -17.7)]},
	]


func portals() -> Array:
	return [
		{"a": "cell04", "b": "row", "box": _box(-1.3, 1.3, 2.0, 2.2, 0.0, 2.35), "door": "", "see_through": true},
		{"a": "row", "b": "gallery", "box": _box(-1.0, 1.0, -12.3, -12.0, 0.0, 2.3), "door": "d_gallery"},
		{"a": "gallery", "b": "crypt", "box": _box(-2.6, -2.3, -33.4, -31.2, 0.0, 2.4), "door": ""},
		{"a": "crypt", "b": "crypt_n", "box": _box(-18.0, -15.6, -33.45, -33.35, 0.0, 2.14), "door": ""},
		{"a": "crypt_n", "b": "cistern", "box": _box(-17.8, -15.8, -39.3, -39.0, 0.0, 2.2), "door": ""},
		{"a": "gallery", "b": "gatehouse", "box": _box(-1.0, 1.0, -34.3, -34.0, 0.0, 2.4), "door": "d_bulkhead"},
		{"a": "gatehouse", "b": "vestibule", "box": _box(-1.3, 1.3, -46.3, -46.0, 0.0, 2.7), "door": "d_portcullis", "see_through": true},
		{"a": "cistern", "b": "culvert_a", "box": _box(-20.9, -19.45, -39.35, -39.0, 0.0, 1.28), "door": "d_grate", "see_through": true},
		{"a": "culvert_a", "b": "culvert_b", "box": _box(-19.5, -19.4, -21.9, -20.45, 0.0, 1.3), "door": ""},
		{"a": "culvert_b", "b": "lodge", "box": _box(-9.05, -8.95, -21.9, -20.45, 0.0, 1.3), "door": ""},
		{"a": "lodge", "b": "gallery", "box": _box(-3.46, -3.16, -21.75, -20.25, 0.0, 1.9), "door": "d_niche"},
	]


func doors() -> Array:
	return [
		{"id": "d_gallery", "room": "gallery", "type": "swing_pair", "pos": Vector3(0.0, 0.0, -12.15), "width": 2.0, "height": 2.3},
		{"id": "d_bulkhead", "room": "gallery", "type": "swing", "pos": Vector3(-1.0, 0.0, -34.15), "width": 2.0, "height": 2.4},
		{"id": "d_grate", "room": "cistern", "type": "swing", "pos": Vector3(-20.9, 0.0, -39.33), "width": 1.45, "height": 1.2},
		{"id": "d_portcullis", "room": "gatehouse", "type": "portcullis", "pos": Vector3(0.0, 0.0, -46.15), "width": 2.6, "height": 2.7},
		{"id": "d_lift", "room": "vestibule", "type": "slide_pair", "pos": Vector3(0.0, 0.0, -51.65), "width": 2.2, "height": 2.4, "initial": 1.0},
		{"id": "d_niche", "room": "lodge", "type": "swing", "pos": Vector3(-3.25, 0.0, -21.75), "yaw": -PI * 0.5, "width": 1.5,
				"height": 1.9},
	]


func items() -> Array:
	return [
		{"id": "i_gallery_door", "room": "row", "kind": "door", "door": "d_gallery", "pos": Vector3(0.0, 1.15, -11.92), "size": Vector3(1.9, 2.1, 0.26),
				"label": "OPEN THE IRON-BOUND DOOR", "noise": 4.0, "sound": "door", "open_time": 1.7},
		{"id": "i_bulkhead", "room": "gallery", "kind": "pry", "door": "d_bulkhead", "needs": "crowbar", "pos": Vector3(0.0, 1.2, -33.9),
				"needs_label": "CROWBAR NEEDED", "needs_detail": "THE LATCH IS RUSTED SOLID",
				"size": Vector3(1.9, 2.2, 0.28), "label": "PRY THE RUSTED LATCH", "noise": 12.0, "sound": "groan", "open_time": 2.4, "line": "c1_pried"},
		# The drain only matters once the winch has been seen to lack its handle
		{"id": "i_grate", "room": "cistern", "kind": "pry", "door": "d_grate", "needs": "crowbar", "pos": Vector3(-20.175, 0.7, -39.45),
				"needs_label": "CROWBAR NEEDED", "needs_detail": "THE LATCH IS RUSTED SOLID", "requires_flag": "need_handle",
				"refusal": "NO REASON TO CRAWL IN THERE YET",
				"size": Vector3(1.1, 1.2, 0.2), "label": "PRY THE DRAIN GRATE", "noise": 10.0, "sound": "groan", "open_time": 1.4},
		{"id": "i_crowbar", "room": "cistern", "kind": "pickup_melee", "melee": "crowbar", "pos": Vector3(-21.36, 1.02, -43.0), "size": Vector3(0.5, 0.9, 0.8),
				"label": "TAKE THE STEEL CROWBAR", "line": "c1_crowbar", "checkpoint": "cp_cistern", "noise": 5.0, "sound": "clank",
				"keep_melee": "knife", "toast": "CROWBAR FOR LATCHES [I]  ·  KNIFE STAYS YOUR SILENT BLADE"},
		{"id": "i_turnkey_ammo", "room": "cistern", "kind": "pickup_ammo", "rounds": 7, "pos": Vector3(-13.62, 0.44, -43.35), "size": Vector3(0.5, 0.35, 0.5)},
		{"id": "i_grate_ammo", "room": "lodge", "kind": "pickup_ammo", "rounds": 7, "pos": Vector3(-8.55, 0.552, -18.45), "size": Vector3(0.45, 0.35, 0.4)},
		{"id": "i_gate_ammo", "room": "gatehouse", "kind": "pickup_ammo", "rounds": 7, "pos": Vector3(3.55, 0.44, -43.4), "size": Vector3(0.5, 0.35, 0.6)},
		{"id": "i_clip_a", "room": "gallery", "kind": "lore", "line": "c1_clip_a", "pos": Vector3(1.83, 0.62, -30.55), "size": Vector3(0.42, 0.3, 0.5)},
		# On Reyes himself, short of the gallery: the beam rule arrives just before it is needed
		{"id": "i_clip_b", "room": "row", "kind": "lore", "line": "c1_clip_b", "pos": Vector3(0.97, 0.731, -0.80), "size": Vector3(0.45, 0.4, 0.45)},
		{"id": "i_clip_c", "room": "lodge", "kind": "lore", "line": "c1_clip_c", "pos": Vector3(-6.42, 0.40, -24.12), "size": Vector3(0.45, 0.3, 0.4)},
		{"id": "i_handle", "room": "lodge", "kind": "pickup_part", "pos": Vector3(-6.25, 0.70, -18.40), "size": Vector3(0.66, 0.3, 0.62),
				"label": "TAKE THE IRON WINCH HANDLE", "toast": "IRON WINCH HANDLE", "noise": 3.0, "sound": "clank",
				"sets_flag": "have_handle", "checkpoint": "cp_lodge"},
		{"id": "i_niche_latch", "room": "lodge", "kind": "door", "door": "d_niche", "pos": Vector3(-3.40, 1.1, -20.52),
				"size": Vector3(0.2, 0.35, 0.35), "label": "UNBAR THE RUSTED LATCH", "noise": 8.0, "sound": "groan", "open_time": 1.8,
				"line": "c1_niche"},
		{"id": "i_crank", "room": "gatehouse", "kind": "crank", "pos": Vector3(-3.55, 1.1, -44.6), "size": Vector3(0.75, 1.1, 0.95)},
		{"id": "i_lift", "room": "vestibule", "kind": "button", "pos": Vector3(1.21, 1.32, -53.2), "size": Vector3(0.22, 0.45, 0.4),
				"label": "LIFT — CLOSE THE DOORS", "stand": _box(-1.3, 1.3, -54.4, -51.9)},
	]


func sleepers() -> Array:
	var asylum := ZombieAI.Variant.ASYLUM_PATIENT
	return [
		# The teaching beat: seated in an open cell, unshrouded, turned a little toward whoever comes down the row
		{"id": "s_row", "variant": asylum, "pose": SEATED, "pos": Vector3(2.9, 0.0, -7.65), "yaw": -1.12, "shroud": false},
		{"id": "s_g1", "variant": asylum, "pose": SEATED, "pos": Vector3(2.82, 0.0, -14.6), "yaw": -PI * 0.5, "shroud": true},
		{"id": "s_g2", "variant": asylum, "pose": FLOOR, "pos": Vector3(-2.57, 0.0, -18.7), "yaw": 0.32, "shroud": true},
		{"id": "s_g3", "variant": asylum, "pose": SEATED, "pos": Vector3(2.82, 0.0, -21.0), "yaw": -PI * 0.5, "shroud": true},
		{"id": "s_g4", "variant": asylum, "pose": SEATED, "pos": Vector3(-2.82, 0.0, -24.2), "yaw": PI * 0.5, "shroud": true},
		# The passage is narrower than the usual reach: this one only stirs when somebody all but steps on it
		{"id": "s_fifth", "variant": asylum, "pose": SEATED, "pos": FIFTH_SPOT, "yaw": PI * 0.5, "shroud": true, "tag": "fifth",
				"proximity": 0.7},
		{"id": "s_gh1", "variant": asylum, "pose": SEATED, "pos": Vector3(-4.7, 0.0, -36.8), "yaw": PI * 0.5, "shroud": true, "tag": "crank"},
		{"id": "s_gh2", "variant": asylum, "pose": SEATED, "pos": Vector3(4.7, 0.0, -36.8), "yaw": -PI * 0.5, "shroud": true, "tag": "crank"},
		{"id": "s_gh3", "variant": asylum, "pose": FLOOR, "pos": Vector3(-4.46, 0.0, -40.84), "yaw": 0.32, "shroud": true, "tag": "crank"},
		{"id": "s_gh4", "variant": ZombieAI.Variant.RUNNER, "pose": SEATED, "pos": Vector3(4.7, 0.0, -40.0), "yaw": -PI * 0.5, "shroud": false, "tag": "crank"},
		# The turnkey, asleep at his post an arm's reach from the log he recorded
		{"id": "s_turnkey", "variant": ZombieAI.Variant.TACTICAL_SOLDIER, "pose": SEATED, "pos": Vector3(-7.8, 0.0, -24.05), "yaw": 0.0,
				"shroud": false, "gear": FATIGUES, "hide": ["SkiGoggle"]},
	]


func corpses() -> Array:
	var asylum := ZombieAI.Variant.ASYLUM_PATIENT
	var soldier := ZombieAI.Variant.TACTICAL_SOLDIER
	return [
		{"id": "k_reyes", "variant": soldier, "pose": SEATED, "pos": Vector3(1.16, 0.0, -0.45), "yaw": -PI * 0.5, "shroud": false,
				"gear": FATIGUES},
		{"id": "k_a1", "variant": asylum, "pose": SEATED, "pos": Vector3(-1.9, 0.0, -3.4), "yaw": PI * 0.5, "shroud": true},
		{"id": "k_a2", "variant": asylum, "pose": SEATED, "pos": Vector3(-1.9, 0.0, -7.4), "yaw": PI * 0.5, "shroud": true},
		{"id": "k_w1", "variant": asylum, "pose": SEATED, "pos": Vector3(-2.82, 0.0, -14.6), "yaw": PI * 0.5, "shroud": true},
		{"id": "k_e2", "variant": asylum, "pose": SEATED, "pos": Vector3(2.82, 0.0, -17.8), "yaw": -PI * 0.5, "shroud": true},
		{"id": "k_e4", "variant": asylum, "pose": FLOOR, "pos": Vector3(2.57, 0.0, -23.3), "yaw": PI + 0.32, "shroud": true},
		{"id": "k_w5", "variant": asylum, "pose": SEATED, "pos": Vector3(-2.82, 0.0, -27.4), "yaw": PI * 0.5, "shroud": true},
		{"id": "k_e5", "variant": asylum, "pose": SEATED, "pos": Vector3(2.82, 0.0, -27.4), "yaw": -PI * 0.5, "shroud": true},
		{"id": "k_c1", "variant": asylum, "pose": SEATED, "pos": Vector3(-4.7, 0.0, -33.12), "yaw": 0.0, "shroud": true},
		{"id": "k_c2", "variant": asylum, "pose": SEATED, "pos": Vector3(-7.3, 0.0, -33.12), "yaw": 0.0, "shroud": true},
		{"id": "k_c3", "variant": asylum, "pose": SEATED, "pos": Vector3(-9.9, 0.0, -33.12), "yaw": 0.0, "shroud": true},
		{"id": "k_c4", "variant": asylum, "pose": SEATED, "pos": Vector3(-12.4, 0.0, -33.12), "yaw": 0.0, "shroud": true},
		{"id": "k_cistern", "variant": soldier, "pose": SEATED, "pos": Vector3(-13.55, 0.0, -42.2), "yaw": -PI * 0.5, "shroud": false,
				"hide": ["SkiGoggle"], "gear": FATIGUES},
	]


func triggers() -> Array:
	return [
		{"id": "t_reyes", "box": _box(-1.5, 1.5, 0.2, 1.85)},
		{"id": "t_teach", "box": _box(-1.5, 1.5, -5.6, -3.2)},
		{"id": "t_gallery", "box": _box(-2.3, 2.3, -14.4, -12.9)},
		{"id": "t_latch", "box": _box(-1.6, 1.6, -33.9, -31.4)},
		# Said round the corner, where the fifth figure by the far door comes into view
		{"id": "t_count", "box": _box(-18.0, -15.6, -36.4, -34.0)},
		{"id": "t_cistern", "box": _box(-18.0, -15.6, -41.2, -39.5)},
		{"id": "t_gatehouse", "box": _box(-1.8, 1.8, -36.0, -34.4), "checkpoint": "cp_gate"},
		{"id": "t_vestibule", "box": _box(-1.6, 1.6, -48.6, -46.6)},
		{"id": "t_lodge", "box": _box(-9.0, -7.0, -22.0, -20.4)},
	]


func checkpoints() -> Dictionary:
	return {
		"cp_start": {"pos": Vector3(0.0, 0.05, 5.0), "yaw": 0.0, "label": "HOLDING CELL 04"},
		"cp_cistern": {"pos": Vector3(-20.0, 0.05, -43.0), "yaw": -PI * 0.5, "label": "CISTERN MAINTENANCE"},
		"cp_gate": {"pos": Vector3(0.0, 0.05, -35.1), "yaw": 0.0, "label": "CRANK GATEHOUSE"},
		"cp_lodge": {"pos": Vector3(-8.2, 0.05, -21.15), "yaw": -PI * 0.5, "label": "TURNKEY'S LODGE"},
	}


func first_checkpoint() -> String:
	return "cp_start"


func player_start() -> Dictionary:
	return {"pos": Vector3(0.0, 0.05, 5.0), "yaw": 0.0}


func title_view() -> Dictionary:
	return {"pos": Vector3(-0.35, 0.05, 3.5), "yaw": -0.33}


func cameras() -> Array:
	return [
		{"id": "cam_cell", "pos": Vector3(-0.35, 1.56, 4.55), "yaw": -0.20, "pitch": -0.20},
		{"id": "cam_reyes", "pos": Vector3(-0.75, 1.56, 1.35), "yaw": -0.80, "pitch": -0.42},
		{"id": "cam_teach", "pos": Vector3(-0.55, 1.56, -4.6), "yaw": -0.86, "pitch": -0.20},
		{"id": "cam_gallery", "pos": Vector3(0.0, 1.56, -13.2), "yaw": 0.0, "pitch": -0.10},
		{"id": "cam_crypt", "pos": Vector3(-3.1, 1.56, -31.75), "yaw": PI * 0.5 + 0.10, "pitch": -0.20},
		{"id": "cam_cistern", "pos": Vector3(-16.7, 1.56, -40.0), "yaw": 0.78, "pitch": -0.18},
		{"id": "cam_gatehouse", "pos": Vector3(0.0, 1.56, -35.2), "yaw": 0.0, "pitch": -0.08},
		{"id": "cam_vestibule", "pos": Vector3(0.0, 1.56, -47.0), "yaw": 0.0, "pitch": -0.08},
		{"id": "cam_drain", "pos": Vector3(-20.17, 0.78, -37.6), "yaw": PI, "pitch": -0.08},
		{"id": "cam_lodge", "pos": Vector3(-8.5, 1.56, -21.1), "yaw": -PI * 0.5 - 0.15, "pitch": -0.26},
		{"id": "cam_niche", "pos": Vector3(0.4, 1.56, -19.4), "yaw": PI * 0.5 - 0.42, "pitch": -0.12},
	]


func golden_path() -> Array:
	var w := func(x: float, z: float, act := "") -> Dictionary: return {"pos": Vector3(x, 0.0, z), "act": act}
	return [
		w.call(0.0, 3.0), w.call(0.0, 1.2), w.call(0.0, -2.0), w.call(0.0, -10.4, "i_gallery_door"), w.call(0.0, -13.4),
		w.call(0.0, -24.0), w.call(0.0, -31.4), w.call(-1.7, -32.3), w.call(-3.6, -32.0), w.call(-9.0, -31.75),
		w.call(-14.0, -31.75), w.call(-16.6, -32.2), w.call(-16.8, -34.4), w.call(-16.8, -38.0), w.call(-16.8, -40.4),
		w.call(-19.9, -43.0, "i_crowbar"), w.call(-16.8, -40.4), w.call(-16.8, -38.0), w.call(-16.8, -32.3),
		w.call(-14.0, -31.7), w.call(-9.0, -31.75), w.call(-3.6, -32.0), w.call(-1.7, -32.3), w.call(0.0, -32.5, "i_bulkhead"),
		w.call(0.0, -35.4), w.call(-1.4, -41.0), w.call(-2.65, -44.6, "i_crank"),
		# The spindle is bare: back to the cistern and into the drain
		w.call(-1.4, -41.0), w.call(0.0, -35.4), w.call(0.0, -32.5), w.call(-1.7, -32.3), w.call(-3.6, -32.0),
		w.call(-9.0, -31.75), w.call(-14.0, -31.7), w.call(-16.8, -32.3), w.call(-16.8, -38.0), w.call(-17.4, -40.4),
		w.call(-20.17, -40.4, "i_grate"), w.call(-20.17, -39.0), w.call(-20.17, -30.0), w.call(-20.17, -21.18),
		w.call(-14.0, -21.18), w.call(-8.4, -21.18), w.call(-6.25, -19.35, "i_handle"), w.call(-4.4, -20.7, "i_niche_latch"),
		w.call(-2.6, -21.0), w.call(-0.6, -22.2), w.call(0.0, -26.0), w.call(0.0, -32.5), w.call(0.0, -35.4),
		w.call(-1.4, -41.0), w.call(-2.65, -44.6, "i_crank"), w.call(0.0, -44.8), w.call(0.0, -47.4),
		w.call(0.0, -51.0), w.call(0.0, -53.1, "i_lift"),
	]


func crank_spec() -> Dictionary:
	return {"item": "i_crank", "door": "d_portcullis", "seconds": 20.0, "noise_radius": 14.0, "noise_every": 3.5,
			"lamp": "GateLamp", "light": "GateLight",
			"wakes": [[0.16, "s_gh2"], [0.40, "s_gh1"], [0.64, "s_gh4"], [0.82, "s_gh3"]], "done_line": "c1_open",
			"part": "i_handle", "spindle_prompt": "[E] INSPECT THE WINCH", "spindle_detail": "THE SPINDLE IS BARE",
			"spindle_flag": "need_handle", "spindle_line": "c1_spindle", "fit_prompt": "[E] FIT THE WINCH HANDLE",
			"fit_toast": "HANDLE SEATED ON THE SPINDLE", "fitted_flag": "handle_fitted"}


## Where the web loader looks from while it draws the staged chapter once: the audit cameras, then the three views that
## still add shader programs after them. Twenty more used to follow and linked nothing (see CAMPAIGN_WARMUP in the log).
func warmup_views() -> Array:
	var v := func(x: float, y: float, z: float, yaw: float, pitch := -0.15) -> Dictionary:
		return {"pos": Vector3(x, y, z), "yaw": yaw, "pitch": pitch}
	var out := cameras()
	out.append_array([v.call(0.0, 1.56, 1.2, 0.0), v.call(0.0, 1.56, -8.0, 0.0), v.call(0.0, 1.56, -9.0, PI)])
	return out


func finale_spec() -> Dictionary:
	return {"door": "d_lift", "line": "c1_halloran", "card_title": "CHAPTER 1 COMPLETE", "card_sub": "THE OUBLIETTE  ·  SUB-LEVEL B4"}


func cold_open() -> Dictionary:
	return {"line": "c1_record", "black_seconds": 7.0, "fade_seconds": 12.0, "line_at": 2.4}


## Water is heard in the one wet room and nowhere else, and seldom. Everywhere else the dark has its own sounds: stone
## settling, something breathing, something dragged, iron struck a long way off, never twice from the same place.
func ambience() -> Array:
	return [
		{"pos": Vector3(1.4, 2.2, 3.6), "sound": "creak", "every": [15.0, 27.0], "db": -11.0},
		{"pos": Vector3(2.7, 0.9, -7.6), "sound": "breath", "every": [13.0, 24.0], "db": -15.0},
		{"pos": Vector3(0.0, 2.6, -18.0), "sound": "creak", "every": [12.0, 22.0], "db": -8.0},
		{"pos": Vector3(-2.6, 0.9, -24.2), "sound": "breath", "every": [16.0, 29.0], "db": -16.0},
		{"pos": Vector3(0.0, 2.8, -29.0), "sound": "pipe_bang", "every": [21.0, 38.0], "db": -9.0, "roam": 4.0},
		{"pos": Vector3(-10.0, 1.2, -32.0), "sound": "stalker_scrape", "every": [17.0, 31.0], "db": -10.0, "roam": 4.0},
		{"pos": Vector3(-18.6, 2.6, -43.5), "sound": "drip", "every": [9.0, 18.0], "db": -11.0},
		{"pos": Vector3(2.0, 3.0, -41.0), "sound": "creak", "every": [13.0, 24.0], "db": -9.0},
		{"pos": Vector3(-20.2, 1.2, -27.0), "sound": "drip", "every": [12.0, 20.0], "db": -13.0},
		{"pos": Vector3(-12.5, 1.2, -21.2), "sound": "pipe_bang", "every": [19.0, 34.0], "db": -13.0, "roam": 2.5},
		{"pos": Vector3(-6.0, 2.4, -22.0), "sound": "creak", "every": [10.0, 19.0], "db": -12.0},
	]


# ---- scares -----------------------------------------------------------------------------------------------------------

## Something walks the gallery and the crypt passage from the moment the crowbar leaves its hook: a patient that was
## never under a sheet. It keeps to where Ines is not looking, stands dead still in the beam, and comes for a turned
## back. The winch and the latches do not bring it; running does.
func stalkers() -> Array:
	return [{
		"id": "c1_prowler", "variant": ZombieAI.Variant.ASYLUM_PATIENT, "start_item": "i_crowbar",
		"waypoints": [Vector3(0.0, 0.0, -19.5), Vector3(0.0, 0.0, -26.0), Vector3(-0.6, 0.0, -31.9),
				Vector3(-6.6, 0.0, -32.2), Vector3(-11.6, 0.0, -32.2), Vector3(-16.75, 0.0, -32.3),
				Vector3(-16.75, 0.0, -36.4)],
		"speed_scale": 0.55, "alert_dist": 4.5, "back_dist": 8.0, "stare_break": 2.8, "hears": 99.0, "hp_scale": 0.7,
		"dwell": [1.5, 4.5], "sound": "stalker_scrape", "sound_every": [10.0, 18.0], "sound_db": -4.0,
	}]


## The gallery door slams behind the first walk north; the cistern answers the crowbar with struck iron and a dying
## lamp; a runner comes out of the burial niches of the crypt passage on the way back for the handle; and on the last
## walk to the winch one of the sheeted sitters is standing in the aisle behind.
func ambushes() -> Array:
	var runner := ZombieAI.Variant.RUNNER
	return [
		{"id": "c1_door_slam", "box": _box(-1.8, 1.8, -23.0, -20.0, -0.5, 2.5), "unless_flag": "took_crowbar",
				"slam_door": "d_gallery", "trauma": 0.12},
		{"id": "c1_crowbar_dread", "item": "i_crowbar", "delay": 0.7, "flicker": 0.4, "sound": "pipe_bang",
				"sound_at": Vector3(-16.75, 1.7, -36.5), "sound_db": 3.0, "trauma": 0.18},
		{"id": "c1_niche_runner", "box": _box(-9.5, -6.5, -33.6, -30.9, -0.5, 2.5), "requires_flag": "need_handle",
				"spawn": [{"variant": runner, "pos": Vector3(-13.3, 0.0, -32.2), "alt": Vector3(-1.8, 0.0, -32.4),
						"hp_scale": 0.75}],
				"flicker": 0.45, "sound": "ambush_sting", "sound_db": 1.0, "trauma": 0.3, "grace": 1.3, "enrage": 2.5},
		{"id": "c1_false_safe", "box": _box(-1.8, 1.8, -29.6, -26.4, -0.5, 2.5), "requires_flag": "have_handle",
				"sound": "stalker_scrape", "sound_at": Vector3(0.0, 0.7, -22.4), "sound_db": 0.0,
				"reposition": {"ids": ["s_g3", "s_g1", "s_g4", "s_g2"], "pos": Vector3(0.0, 0.0, -21.9), "yaw": PI,
						"pose": STANDING, "wake": true, "wake_dist": 9.0, "wake_after": 6.0, "window": 20.0}},
	]


func apply_starting_kit(player: Node) -> void:
	# Reyes' kit: the G17 with eleven rounds and nothing spare, the combat knife, no throwables, light off
	var p := player as PlayerBodycam
	p.heal_full(true)
	p.grenade_counts = {"frag": 0, "molotov": 0, "shock": 0}
	p.ammo_in_mag[0] = 11
	p.ammo_reserve[0] = 0
	p.set_flashlight_silent(false)


# ---- story ------------------------------------------------------------------------------------------------------------

func on_trigger(director: Node, trigger_id: String) -> void:
	var d := director as CampaignDirector
	match trigger_id:
		"t_reyes":
			d.say("c1_reyes")
		"t_teach":
			if d.sleeper_alive("s_row"):
				d.say("c1_breathing")
		"t_gallery":
			d.say("c1_gallery")
		"t_latch":
			if not d.has_melee("crowbar") and not d.door_open("d_bulkhead"):
				d.say("c1_latch")
				d.set_flag("found_latch")
		"t_count":
			if not d.flag("took_crowbar"):
				d.say("c1_count")
		"t_cistern":
			d.say("c1_cistern")
		"t_gatehouse":
			d.set_flag("reached_gate")
			d.say("c1_gate")
		"t_lodge":
			if d.sleeper_dormant("s_turnkey"):
				d.say("c1_lodge")


func on_item_used(director: Node, item_id: String) -> void:
	var d := director as CampaignDirector
	match item_id:
		"i_crowbar":
			d.set_flag("took_crowbar")
		"i_bulkhead":
			d.set_flag("pried")


## The turnkey's log is on his own reel-to-reel, not a bodycam.
func item_prompt(_director: Node, item: Node) -> Variant:
	var it := item as CampaignInteractable
	if it != null and it.item_id == "i_clip_c" and it.hero != null:
		return "[E] PLAY THE TURNKEY'S TAPE"
	return null


## The first time the knife could take a sleeper, say so out loud.
func on_takedown_offer(director: Node, _sleeper_id: String) -> void:
	var d := director as CampaignDirector
	if not d.flag("takedown_taught"):
		d.set_flag("takedown_taught")
		d.say("c1_takedown", true)


## The Count-Them beat: while Ines is busy in the cistern the fifth figure gets up without a sound and stands waiting
## round the blind corner of the passage.
func on_tick(director: Node, _delta: float) -> void:
	var d := director as CampaignDirector
	_turn_winch_drum()
	if d.flag("took_crowbar") and not d.flag("fifth_moved") and not d.flag("scare_void"):
		if not d.sleeper_dormant("s_fifth"):
			d.set_flag("scare_void") # it was woken or killed where it sat
		elif not d.can_see_point(FIFTH_SPOT + Vector3(0.25, 0.8, 0.0)) and not d.can_see_point(AMBUSH_SPOT + Vector3(0.0, 1.4, 0.0)) \
				and d.player_distance(AMBUSH_SPOT) > 6.0:
			_move_fifth(d)
			d.set_flag("fifth_moved")
	if d.flag("fifth_moved") and not d.flag("scare_said"):
		var at: Vector3 = d.player_position()
		# Said on the way out: past the empty place by the door, before the corner
		if at.z > -39.0 and at.x < -15.0 and at.z > -38.6:
			d.set_flag("scare_said")
			d.say("c1_scare", true)
	if d.crank_progress() > 0.2 and d.awake_count() > 0 and not d.flag("behind_said"):
		d.set_flag("behind_said")
		d.say("c1_behind", true)


## The drum follows whatever the crank actually turned since the last tick, so it stops, resumes and stays in mesh with
## the gearing however the crank is driven.
func _turn_winch_drum() -> void:
	if not is_instance_valid(_winch_crank) or not is_instance_valid(_winch_drum):
		return
	var spoke := _winch_crank.transform.basis.x # the crank turns about its own z
	var angle := atan2(spoke.y, spoke.x)
	var step := wrapf(angle - _winch_crank_angle, -PI, PI)
	if absf(step) < 0.00001:
		return
	_winch_crank_angle = angle
	_winch_drum_angle = fposmod(_winch_drum_angle - step * 0.25, TAU)
	_winch_drum.transform = _winch_drum_rest * Transform3D(Basis(Vector3.BACK, _winch_drum_angle), Vector3.ZERO)


## The director saves where it went, so a restored checkpoint puts it back there.
func _move_fifth(d: CampaignDirector) -> void:
	d.relocate_sleeper("s_fifth", AMBUSH_SPOT, AMBUSH_YAW, STANDING)


func objective(director: Node) -> String:
	var d := director as CampaignDirector
	if d.door_open("d_portcullis"):
		return "REACH THE SERVICE LIFT"
	if d.flag("handle_fitted"):
		return "CRANK THE GATE UP"
	if d.took("i_handle"):
		return "FIT THE HANDLE TO THE GATE WINCH"
	if d.flag("need_handle"):
		return "FIND THE WINCH HANDLE"
	if d.flag("reached_gate"):
		return "RAISE THE GATE"
	if d.flag("pried"):
		return "FIND THE LIFT"
	if d.flag("took_crowbar"):
		return "PRY THE MAINTENANCE BULKHEAD"
	if d.flag("found_latch"):
		return "FIND SOMETHING TO LEVER THE LATCH"
	if d.door_open("d_gallery"):
		return "GET THROUGH THE GALLERY"
	return "FIND A WAY OUT OF THE CELL BLOCK"


# ---- geometry ---------------------------------------------------------------------------------------------------------

func build_steps(world: Node3D) -> Array:
	return [
		["HOLDING CELL 04", _build_cell.bind(world)],
		["SOLITARY ROW", _build_row.bind(world)],
		["OUBLIETTE GALLERY", _build_gallery.bind(world)],
		["CRYPT PASSAGE", _build_crypt.bind(world)],
		["CISTERN", _build_cistern.bind(world)],
		["DRAINAGE CULVERT", _build_culvert.bind(world)],
		["TURNKEY'S LODGE", _build_lodge.bind(world)],
		["GATEHOUSE", _build_gatehouse.bind(world)],
		["SERVICE LIFT", _build_vestibule.bind(world)],
		["DOORS AND FITTINGS", _build_fittings.bind(world)],
	]


func supports_title_staged_build() -> bool:
	return true


func title_glb_list() -> Array:
	return ["prop_gurney", "folding_wooden_stool", "clipboard", "medical_box", "trashbag", "vault_brickfall"]


## Builds ONLY Holding Cell 04, Solitary Row, and the closed iron-bound gallery door + red lock lamp
## visible from title_view(), so Desktop reaches the live interactive Title Screen in < 400 ms!
func build_title_stage(w: Node3D) -> void:
	_build_cell(w)
	_build_row(w)
	# South wall of gallery framing d_gallery + sill + closed door + red lock lamp
	_wall_x(w, w.room("gallery"), -12.3, -12.0, -3.4, 3.4, [[-1.0, 1.0, 2.3]], w.mats["ashlar"])
	w.slab(w.room("gallery"), Vector3(-1.0, -0.3, -12.3), Vector3(1.0, 0.0, -12.0), w.mats["slabfloor"])
	for spec: Dictionary in doors():
		if str(spec["id"]) == "d_gallery":
			var d: CampaignDoor = w.make_door(str(spec["room"]), spec)
			d.set_meta(&"initial", float(spec.get("initial", 0.0)))
			_door_gallery(w, d)
			d.set_fraction(float(spec.get("initial", 0.0)))
			break
	var row: Node3D = w.room("row")
	_wall_lamp(w, row, Vector3(0.0, 2.50, -11.96), Vector3.BACK, Color(1.0, 0.09, 0.04), 1.0)
	var lamp: OmniLight3D = w.omni(row, Vector3(0.0, 2.38, -11.55), Color(1.0, 0.10, 0.05), 0.9, 1.25, 3.4)
	lamp.name = "RowLamp"
	for sx: float in [-1.09, 1.09]:
		w.box(row, Vector3(sx, 1.17, -11.97), Vector3(0.17, 2.34, 0.07), w.mats["rough"])
	w.box(row, Vector3(0.0, 2.36, -11.97), Vector3(2.35, 0.14, 0.07), w.mats["rough"])
	w.set_meta(&"title_staged_fittings", true)


func remaining_build_steps(world: Node3D) -> Array:
	return [
		["OUBLIETTE GALLERY", _build_gallery.bind(world)],
		["CRYPT PASSAGE", _build_crypt.bind(world)],
		["CISTERN", _build_cistern.bind(world)],
		["DRAINAGE CULVERT", _build_culvert.bind(world)],
		["TURNKEY'S LODGE", _build_lodge.bind(world)],
		["GATEHOUSE", _build_gatehouse.bind(world)],
		["SERVICE LIFT", _build_vestibule.bind(world)],
		["DOORS AND FITTINGS", _build_fittings.bind(world)],
	]


func build(world: Node3D) -> void:
	for step: Array in build_steps(world):
		(step[1] as Callable).call()


## Wall along z (thickness x0..x1) with openings [[z_from, z_to, sill_height_of_the_opening], ...] left in it.
func _wall_z(w: Node3D, g: Node3D, x0: float, x1: float, z_lo: float, z_hi: float, openings: Array, mat: Material, top := 3.4) -> void:
	var cuts := openings.duplicate()
	cuts.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	var at := z_lo
	for o: Array in cuts:
		var a := float(o[0])
		var b := float(o[1])
		if a > at + 0.001:
			w.slab(g, Vector3(x0, -0.3, at), Vector3(x1, top, a), mat)
		# Masonry above the opening (no collision: nothing walks up there)
		w.slab(g, Vector3(x0, float(o[2]), a), Vector3(x1, top, b), mat, false)
		at = b
	if z_hi > at + 0.001:
		w.slab(g, Vector3(x0, -0.3, at), Vector3(x1, top, z_hi), mat)


## The same along x (thickness z0..z1).
func _wall_x(w: Node3D, g: Node3D, z0: float, z1: float, x_lo: float, x_hi: float, openings: Array, mat: Material, top := 3.4) -> void:
	var cuts := openings.duplicate()
	cuts.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	var at := x_lo
	for o: Array in cuts:
		var a := float(o[0])
		var b := float(o[1])
		if a > at + 0.001:
			w.slab(g, Vector3(at, -0.3, z0), Vector3(a, top, z1), mat)
		w.slab(g, Vector3(a, float(o[2]), z0), Vector3(b, top, z1), mat, false)
		at = b
	if x_hi > at + 0.001:
		w.slab(g, Vector3(at, -0.3, z0), Vector3(x_hi, top, z1), mat)


## Corbelled stone at the two top corners of an opening, so a rectangular recess reads as a hewn arch.
func _arch_corners(w: Node3D, g: Node3D, face: float, c: float, half: float, spring: float, along_z: bool, mat: Material) -> void:
	for side: float in [-1.0, 1.0]:
		for step_i in 2:
			var s := 0.34 - 0.15 * step_i
			var off := c + side * (half - 0.02 - 0.12 * step_i * 0.0)
			var y := spring - 0.02 + 0.10 * step_i
			var pos := Vector3(face, y, off) if along_z else Vector3(off, y, face)
			var rot := Vector3(PI * 0.25, 0.0, 0.0) if along_z else Vector3(0.0, 0.0, PI * 0.25)
			w.box(g, pos, Vector3(0.16, s, s) if along_z else Vector3(s, s, 0.16), mat, rot)


## A recessed burial niche in a wall facing +/-x: back, cheeks, floor, lintel and arch (`closed` false leaves the back
## to somebody else).
func _niche(w: Node3D, g: Node3D, face_x: float, dir: float, cz: float, half: float, depth: float, height: float,
		closed := true) -> void:
	var back := face_x + dir * depth
	var x0 := minf(face_x, back)
	var x1 := maxf(face_x, back)
	if closed:
		w.slab(g, Vector3(minf(back, back + dir * 0.3), -0.3, cz - half - 0.3), Vector3(maxf(back, back + dir * 0.3), 3.0, cz + half + 0.3), w.mats["rough"])
	for side: float in [-1.0, 1.0]:
		var za := cz + side * half
		var zb := za + side * 0.3
		w.slab(g, Vector3(minf(x0 + (0.3 if dir > 0.0 else 0.0), x1), -0.3, minf(za, zb)),
				Vector3(maxf(x1 - (0.3 if dir < 0.0 else 0.0), x0), 3.0, maxf(za, zb)), w.mats["rough"])
	w.slab(g, Vector3(x0, -0.3, cz - half), Vector3(x1, 0.0, cz + half), w.mats["slabfloor"])
	w.slab(g, Vector3(x0, height, cz - half), Vector3(x1, 3.4, cz + half), w.mats["ashlar"], false)
	_arch_corners(w, g, face_x + dir * 0.06, cz, half, height - 0.04, true, w.mats["ashlar"])


func _build_cell(w: Node3D) -> void:
	var g: Node3D = w.room("cell04")
	w.slab(g, Vector3(-2.0, -0.3, 2.2), Vector3(2.0, 0.0, 6.2), w.mats["slabfloor"])
	w.slab(g, Vector3(-2.3, 2.7, 2.2), Vector3(2.3, 3.4, 6.5), w.mats["rough"])
	w.slab(g, Vector3(-2.3, -0.3, 2.2), Vector3(-2.0, 2.7, 6.5), w.mats["ashlar"])
	w.slab(g, Vector3(2.0, -0.3, 2.2), Vector3(2.3, 2.7, 6.5), w.mats["ashlar"])
	w.slab(g, Vector3(-2.0, -0.3, 6.2), Vector3(2.0, 2.7, 6.5), w.mats["ashlar"])
	# Front partition: dressed shoulders, a lintel and iron bars either side of the door
	w.slab(g, Vector3(-2.3, -0.3, 2.0), Vector3(-1.3, 3.4, 2.2), w.mats["ashlar"])
	w.slab(g, Vector3(1.3, -0.3, 2.0), Vector3(2.3, 3.4, 2.2), w.mats["ashlar"])
	w.slab(g, Vector3(-1.3, 2.35, 2.0), Vector3(1.3, 3.4, 2.2), w.mats["ashlar"])
	w.slab(g, Vector3(-1.3, -0.3, 2.0), Vector3(1.3, 0.0, 2.2), w.mats["slabfloor"])
	w.bar_section(g, -1.3, -0.96, 2.1, 2.35)
	w.bar_section(g, 0.96, 1.3, 2.1, 2.35)
	for sx: float in [-0.92, 0.92]:
		w.box(g, Vector3(sx, 1.175, 2.1), Vector3(0.08, 2.35, 0.13), w.mats["metal"], Vector3.ZERO, true)
	# The barred door, left ajar: swung out into the row on the right post
	var door := Node3D.new()
	door.name = "CellDoorAjar"
	door.position = Vector3(0.94, 0.0, 1.97)
	door.rotation.y = -1.58
	g.add_child(door)
	var dw := 1.70
	for i in 13:
		w.rod(door, Vector3(-0.07 - (dw - 0.14) * float(i) / 12.0, 1.14, 0.0), 2.20, 0.016, w.mats["rust"])
	for ry: float in [0.07, 1.02, 1.22, 2.24]:
		w.box(door, Vector3(-dw * 0.5, ry, 0.0), Vector3(dw, 0.062, 0.045), w.mats["metal"])
	for sx2: float in [-0.03, -dw + 0.03]:
		w.box(door, Vector3(sx2, 1.155, 0.0), Vector3(0.06, 2.24, 0.045), w.mats["metal"])
	w.box(door, Vector3(-dw + 0.17, 1.12, 0.0), Vector3(0.17, 0.24, 0.085), w.mats["metal"])
	w.collider(door, Vector3(-dw * 0.5, 1.15, 0.0), Vector3(dw, 2.3, 0.07), "metal", true)
	# Cot, stool, case file, med box
	w.prop(g, "prop_gurney", Vector3(-1.57, 0.0, 4.55), PI * 0.5, Vector3.ONE, Vector3(1.96, 0.86, 0.75))
	w.prop(g, "folding_wooden_stool", Vector3(1.55, 0.0, 5.55), 0.5, Vector3.ONE, Vector3(0.45, 0.44, 0.45))
	w.prop(g, "clipboard", Vector3(1.55, 0.446, 5.55), 0.9)
	w.prop(g, "medical_box", Vector3(1.68, 0.0, 4.4), -1.2)
	# Scratched tally and an old stain on the cell wall
	for i in 9:
		w.box(g, Vector3(-1.999 + 0.002, 1.32 + 0.004 * float(i % 3), 3.02 + 0.045 * float(i) + (0.05 if i > 4 else 0.0)),
				Vector3(0.004, 0.17, 0.008), w.mats["rough"], Vector3(0.0 if i != 4 else 1.15, 0.0, 0.0))
	w.decal(g, Vector3(2.0, 0.62, 3.4), Vector3.LEFT, Vector2(0.9, 0.9), "res://assets/textures/blood_decal.png", Color(0.30, 0.20, 0.16, 0.75), 0.6)


func _build_row(w: Node3D) -> void:
	var g: Node3D = w.room("row")
	w.slab(g, Vector3(-1.5, -0.3, -12.0), Vector3(1.5, 0.0, 2.0), w.mats["floor"])
	_wall_z(w, g, -1.8, -1.5, -12.0, 2.0, [[-8.05, -6.75, 1.96], [-4.05, -2.75, 1.96]], w.mats["ashlar"])
	_wall_z(w, g, 1.5, 1.8, -12.0, 2.0, [[-8.8, -6.4, 2.1]], w.mats["ashlar"])
	for cz: float in [-7.4, -3.4]:
		_niche(w, g, -1.5, -1.0, cz, 0.65, 0.78, 1.96)
	# The open cell: its occupant sleeps against the far wall behind a half-open gate
	w.slab(g, Vector3(1.5, -0.3, -8.8), Vector3(3.4, 0.0, -6.4), w.mats["slabfloor"])
	w.slab(g, Vector3(3.4, -0.3, -9.1), Vector3(3.7, 3.0, -6.1), w.mats["ashlar"])
	w.slab(g, Vector3(1.8, -0.3, -9.1), Vector3(3.4, 3.0, -8.8), w.mats["ashlar"])
	w.slab(g, Vector3(1.8, -0.3, -6.4), Vector3(3.4, 3.0, -6.1), w.mats["ashlar"])
	w.slab(g, Vector3(1.5, 2.45, -9.1), Vector3(3.7, 3.4, -6.1), w.mats["rough"], false)
	w.bar_section(g, -8.8, -8.15, 1.62, 2.1, true)
	w.bar_section(g, -7.05, -6.4, 1.62, 2.1, true)
	var gate := Node3D.new()
	gate.name = "RowCellGate"
	gate.position = Vector3(1.66, 0.0, -8.13)
	gate.rotation.y = -1.15
	g.add_child(gate)
	for i in 8:
		w.rod(gate, Vector3(0.0, 1.03, 0.08 + 0.125 * float(i)), 2.02, 0.016, w.mats["rust"])
	for ry: float in [0.06, 1.02, 2.03]:
		w.box(gate, Vector3(0.0, ry, 0.52), Vector3(0.045, 0.055, 1.02), w.mats["metal"])
	w.box(g, Vector3(1.62, 2.13, -7.6), Vector3(0.11, 0.09, 2.4), w.mats["metal"])
	# Vault over the row, closed against the cell front
	w.vault(g, 0.0, -12.0, 2.0, 1.56, 2.02, 0.74)
	w.collider(g, Vector3(0.0, 3.3, -3.0), Vector3(3.4, 0.4, 4.0), "stone")
	w.collider(g, Vector3(0.0, 3.3, -7.0), Vector3(3.4, 0.4, 4.0), "stone")
	w.collider(g, Vector3(0.0, 3.3, -11.0), Vector3(3.4, 0.4, 2.0), "stone")
	w.collider(g, Vector3(0.0, 3.3, 0.5), Vector3(3.4, 0.4, 3.0), "stone")
	for pz: float in [-1.3, -5.4, -10.2]:
		for sx: float in [-1.455, 1.455]:
			w.box(g, Vector3(sx, 1.02, pz), Vector3(0.09, 2.04, 0.36), w.mats["rough"])
			w.box(g, Vector3(sx * 0.985, 2.07, pz), Vector3(0.13, 0.10, 0.42), w.mats["ashlar"])
	# Four chipped bullet holes opposite Reyes: he fired six
	var rng := RandomNumberGenerator.new()
	rng.seed = 4404
	for hole: Vector2 in [Vector2(-0.18, 1.34), Vector2(-0.62, 1.52), Vector2(-0.43, 1.07), Vector2(0.16, 1.45)]:
		w.decal(g, Vector3(-1.5, hole.y, hole.x), Vector3.RIGHT, Vector2(0.115, 0.115), "res://assets/textures/bullet_hole.png", Color(1, 1, 1, 1), rng.randf() * TAU)
		w.decal(g, Vector3(-1.4995, hole.y - 0.015, hole.x), Vector3.RIGHT, Vector2(0.24, 0.22), "res://assets/textures/bullet_hole.png", Color(1.5, 1.45, 1.35, 0.55), rng.randf() * TAU)
	for i in 6:
		var at := Vector3(rng.randf_range(0.05, 0.55), 0.0065, rng.randf_range(-0.95, 0.15))
		var c: MeshInstance3D = w.rod(g, at, 0.019, 0.0052, w.mats["brass"], Vector3(rng.randf_range(-1, 1), 0.0, rng.randf_range(-1, 1)))
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.decal(g, Vector3(1.16, 0.0, -0.45), Vector3.UP, Vector2(1.25, 1.35), "res://assets/textures/blood_decal.png", Color(0.34, 0.04, 0.03, 0.92), 1.1, 0.22)
	w.decal(g, Vector3(1.5, 0.95, -0.4), Vector3.LEFT, Vector2(0.65, 0.8), "res://assets/textures/blood_decal.png", Color(0.30, 0.035, 0.025, 0.85), 2.4, 0.4)
	w.prop(g, "trashbag", Vector3(-1.2, 0.0, -11.45), 0.7)
	w.prop(g, "vault_brickfall", Vector3(1.28, -0.30, -11.2), 1.9, Vector3(0.42, 0.55, 0.42))


func _build_gallery(w: Node3D) -> void:
	var g: Node3D = w.room("gallery")
	w.slab(g, Vector3(-2.3, -0.3, -34.0), Vector3(2.3, 0.0, -12.3), w.mats["floor"])
	if not bool(w.get_meta(&"title_staged_fittings", false)):
		_wall_x(w, g, -12.3, -12.0, -3.4, 3.4, [[-1.0, 1.0, 2.3]], w.mats["ashlar"])
	var west: Array = []
	var east: Array = []
	for cz: float in GALLERY_NICHES_Z:
		west.append([cz - NICHE_HALF, cz + NICHE_HALF, 1.98])
		east.append([cz - NICHE_HALF, cz + NICHE_HALF, 1.98])
	west.append([-33.4, -31.2, 2.3]) # the crypt passage
	_wall_z(w, g, -2.6, -2.3, -34.0, -12.3, west, w.mats["ashlar"])
	_wall_z(w, g, 2.3, 2.6, -34.0, -12.3, east, w.mats["ashlar"])
	for cz: float in GALLERY_NICHES_Z:
		_niche(w, g, -2.3, -1.0, cz, NICHE_HALF, 0.86, 1.98, not is_equal_approx(cz, NICHE_DOOR_Z))
		_niche(w, g, 2.3, 1.0, cz, NICHE_HALF, 0.86, 1.98)
	_arch_corners(w, g, -2.36, -32.3, 1.1, 2.26, true, w.mats["ashlar"])
	# North end: the maintenance bulkhead
	_wall_x(w, g, -34.3, -34.0, -2.6, 2.6, [[-1.0, 1.0, 2.4]], w.mats["ashlar"])
	for sx: float in [-1.07, 1.07]:
		w.box(g, Vector3(sx, 1.22, -33.99), Vector3(0.16, 2.46, 0.07), w.mats["rust"])
	w.box(g, Vector3(0.0, 2.48, -33.99), Vector3(2.3, 0.16, 0.07), w.mats["rust"])
	_wall_lamp(w, g, Vector3(0.0, 2.72, -33.96), Vector3.BACK, Color(1.0, 0.62, 0.30), 0.42)
	w.omni(g, Vector3(0.0, 2.55, -33.35), Color(1.0, 0.60, 0.28), 1.5, 1.8, 3.6)
	w.vault(g, 0.0, -34.0, -12.3, 2.36, 2.16, 0.92)
	for zi in 6:
		w.collider(g, Vector3(0.0, 3.35, -14.1 - 3.6 * zi), Vector3(5.2, 0.4, 3.6), "stone")
	# Transverse ribs break the run of the vault between the niches
	for rz: float in [-16.2, -19.4, -22.6, -25.8, -29.4]:
		for sx2: float in [-2.24, 2.24]:
			w.box(g, Vector3(sx2, 1.09, rz), Vector3(0.12, 2.18, 0.42), w.mats["rough"])
			w.box(g, Vector3(sx2 * 0.985, 2.2, rz), Vector3(0.18, 0.11, 0.5), w.mats["ashlar"])
	# The sexton's table at the junction, a lantern still burning on it
	w.prop(g, "wooden_table", Vector3(1.86, 0.0, -30.45), PI * 0.5, Vector3.ONE, Vector3(1.8, 0.55, 0.66))
	w.prop(g, "wooden_lantern", Vector3(1.93, 0.55, -30.02), 0.4)
	_lamp_glass(w, g, Vector3(1.93, 0.80, -30.02), Color(1.0, 0.56, 0.20), 0.9)
	w.omni(g, Vector3(1.62, 1.05, -30.02), Color(1.0, 0.55, 0.22), 1.6, 1.9, 3.2)
	w.prop(g, "clipboard", Vector3(1.8, 0.552, -31.0), -0.4)
	w.prop(g, "wooden_lantern", Vector3(-2.06, 0.0, -19.4), -0.7)
	_lamp_glass(w, g, Vector3(-2.06, 0.25, -19.4), Color(1.0, 0.50, 0.16), 0.7)
	w.omni(g, Vector3(-1.8, 0.62, -19.4), Color(1.0, 0.50, 0.18), 0.78, 0.96, 2.9)
	w.prop(g, "vault_brickfall", Vector3(1.9, -0.16, -33.3), 0.8, Vector3(0.55, 0.7, 0.55))
	w.prop(g, "trashbag", Vector3(-1.9, 0.0, -30.0), 2.1)


func _lamp_glass(w: Node3D, g: Node3D, pos: Vector3, color: Color, energy: float) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.022
	sm.height = 0.07
	mi.mesh = sm
	# Kept near 1.0: a hotter lens tonemaps to white and loses its colour
	mi.material_override = w.emissive(color, energy * 1.15)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_batch", true)
	g.add_child(mi)


func _build_crypt(w: Node3D) -> void:
	var g: Node3D = w.room("crypt")
	var gn: Node3D = w.room("crypt_n")
	w.slab(g, Vector3(-18.0, -0.3, -33.4), Vector3(-2.3, 0.0, -31.2), w.mats["floor"])
	w.slab(gn, Vector3(-18.0, -0.3, -39.0), Vector3(-15.6, 0.0, -33.4), w.mats["floor"])
	w.slab(g, Vector3(-15.6, -0.3, -33.7), Vector3(-2.6, 3.0, -33.4), w.mats["ashlar"]) # north wall, long leg
	w.slab(g, Vector3(-18.3, -0.3, -31.2), Vector3(-2.6, 3.0, -30.9), w.mats["ashlar"]) # south wall
	w.slab(g, Vector3(-18.3, -0.3, -33.4), Vector3(-18.0, 3.0, -31.2), w.mats["ashlar"]) # west wall, at the corner
	w.slab(gn, Vector3(-18.3, -0.3, -39.0), Vector3(-18.0, 3.0, -33.4), w.mats["ashlar"]) # west wall, north leg
	w.slab(gn, Vector3(-15.6, -0.3, -39.0), Vector3(-15.3, 3.0, -33.7), w.mats["ashlar"]) # east wall, north leg
	w.vault(g, -32.3, -15.6, -2.6, 1.16, 1.98, 0.52, true)
	w.vault(gn, -16.8, -39.0, -33.4, 1.26, 1.98, 0.52)
	# The corner is roofed with great flat stones, lower than the vaults
	w.slab(g, Vector3(-18.0, 2.14, -33.4), Vector3(-15.6, 3.0, -31.2), w.mats["rough"], false)
	for zc: float in [-33.36, -31.24]:
		w.box(g, Vector3(-15.55, 1.07, zc), Vector3(0.22, 2.14, 0.09), w.mats["rough"])
	for xi in 5:
		w.collider(g, Vector3(-4.4 - 3.0 * xi, 3.2, -32.3), Vector3(3.0, 0.4, 2.4), "stone")
	w.collider(gn, Vector3(-16.8, 3.2, -35.5), Vector3(2.6, 0.4, 4.2), "stone")
	w.collider(gn, Vector3(-16.8, 3.2, -38.3), Vector3(2.6, 0.4, 1.4), "stone")
	# Between the resting figures: piers, so each one sits in its own bay
	for px: float in [-3.4, -6.0, -8.6, -11.2, -13.75]:
		w.box(g, Vector3(px, 1.0, -33.31), Vector3(0.34, 2.0, 0.18), w.mats["rough"], Vector3.ZERO, true)
		w.box(g, Vector3(px, 1.0, -31.255), Vector3(0.34, 2.0, 0.07), w.mats["rough"])
		w.box(g, Vector3(px, 2.03, -33.28), Vector3(0.40, 0.10, 0.24), w.mats["ashlar"])
	# The far door, standing half open on the cistern
	_wall_x(w, gn, -39.3, -39.0, -18.3, -15.3, [[-17.8, -15.8, 2.2]], w.mats["ashlar"])
	var leaf := _timber_leaf(w, 0.98, 2.12)
	leaf.position = Vector3(-17.8, 0.0, -39.22)
	leaf.rotation.y = 1.38
	gn.add_child(leaf)
	w.box(gn, Vector3(-16.8, 2.25, -38.99), Vector3(2.2, 0.12, 0.06), w.mats["iron"])


func _build_cistern(w: Node3D) -> void:
	var g: Node3D = w.room("cistern")
	w.slab(g, Vector3(-21.6, -0.3, -47.0), Vector3(-13.2, 0.0, -39.3), w.mats["mud"])
	w.slab(g, Vector3(-21.9, 3.0, -47.9), Vector3(-12.9, 3.4, -39.0), w.mats["rough"])
	w.slab(g, Vector3(-21.9, -0.3, -47.3), Vector3(-21.6, 3.0, -39.0), w.mats["ashlar"])
	w.slab(g, Vector3(-13.2, -0.3, -47.3), Vector3(-12.9, 3.0, -39.0), w.mats["ashlar"])
	# South wall, with the mouth of the drain low in its corner behind a rusted grate
	_wall_x(w, g, -39.3, -39.0, -21.6, -18.3, [[-20.9, -19.45, 1.28]], w.mats["ashlar"], 3.0)
	w.collider(g, Vector3(-20.175, 2.09, -39.15), Vector3(1.45, 1.62, 0.3), "stone")
	for sx: float in [-20.975, -19.375]:
		w.box(g, Vector3(sx, 0.66, -39.33), Vector3(0.15, 1.32, 0.06), w.mats["rough"])
	w.box(g, Vector3(-20.175, 1.40, -39.33), Vector3(1.75, 0.20, 0.06), w.mats["ashlar"])
	w.slab(g, Vector3(-15.3, -0.3, -39.3), Vector3(-13.2, 3.0, -39.0), w.mats["ashlar"])
	w.slab(g, Vector3(-21.6, -0.3, -47.3), Vector3(-13.2, 3.0, -47.0), w.mats["ashlar"])
	# Standing water over the whole floor
	for ix in 3:
		for iz in 2:
			var mi := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(2.8, 3.85)
			mi.mesh = pm
			mi.material_override = w.mats["water"]
			mi.position = Vector3(-20.2 + 2.8 * ix, 0.022, -45.08 + 3.85 * iz)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.add_child(mi)
	# Piers, ceiling timbers and the rising mains
	for px: float in [-18.5, -15.9]:
		w.box(g, Vector3(px, 1.5, -43.9), Vector3(0.52, 3.0, 0.52), w.mats["ashlar"], Vector3.ZERO, true)
		w.box(g, Vector3(px, 0.13, -43.9), Vector3(0.66, 0.26, 0.66), w.mats["rough"])
		w.box(g, Vector3(px, 2.86, -43.9), Vector3(0.70, 0.16, 0.70), w.mats["rough"])
	for bz: float in [-41.3, -43.9, -46.0]:
		for xi in 3:
			w.box(g, Vector3(-20.2 + 2.8 * xi, 2.91, bz), Vector3(2.8, 0.18, 0.22), w.mats["wood"])
	for z0: float in [-39.5, -43.0]:
		w.rod(g, Vector3(-21.47, 2.52, z0 - 1.75), 3.5, 0.075, w.mats["rust"], Vector3.BACK)
		w.rod(g, Vector3(-21.50, 2.27, z0 - 1.75), 3.5, 0.04, w.mats["iron"], Vector3.BACK)
	for i in 7:
		w.box(g, Vector3(-21.54, 2.40, -39.9 - 1.1 * i), Vector3(0.12, 0.40, 0.07), w.mats["iron"])
	# The rising main, its gate valve at hand height (north of the crates so the wheel clears them), backed onto the wall.
	# Its box covers only the pipe, deep inside the band the navigation bake keeps clear of the wall
	var valve: Node3D = w.hero_prop(g, "valve", Vector3(-21.6, 0.0, -44.75), PI * 0.5,
			{"id": "c1_cistern_valve", "collider": [[Vector3(0.0, 0.82, 0.095), Vector3(0.4, 1.64, 0.19)]]})
	if valve != null:
		w.rod(g, Vector3(-21.435, 2.08, -44.75), 0.88, 0.08, w.mats["rust"])
		w.box(g, Vector3(-21.53, 1.95, -44.75), Vector3(0.14, 0.08, 0.2), w.mats["iron"])
	else:
		w.rod(g, Vector3(-21.47, 1.26, -45.2), 2.52, 0.065, w.mats["rust"])
		for yk: float in [0.5, 1.9]:
			w.box(g, Vector3(-21.53, yk, -45.2), Vector3(0.14, 0.08, 0.18), w.mats["iron"])
	# The maintenance grate somebody failed to lever open: a framed iron lattice over a black recess
	w.box(g, Vector3(-21.592, 1.02, -43.0), Vector3(0.012, 1.24, 1.02), w.mats["iron"])
	for sy: float in [0.38, 1.66]:
		w.box(g, Vector3(-21.55, sy, -43.0), Vector3(0.09, 0.09, 1.18), w.mats["rust"])
	for sz: float in [-43.55, -42.45]:
		w.box(g, Vector3(-21.55, 1.02, sz), Vector3(0.09, 1.30, 0.09), w.mats["rust"])
	for i in 6:
		w.rod(g, Vector3(-21.545, 1.02, -43.42 + 0.17 * i), 1.22, 0.016, w.mats["rust"])
	for hy: float in [0.72, 1.32]:
		w.rod(g, Vector3(-21.54, hy, -43.0), 1.08, 0.013, w.mats["rust"], Vector3.BACK)
	# Barrels, crates, fallen brick
	w.prop(g, "wine_barrel", Vector3(-19.3, 0.0, -46.4), 0.3, Vector3.ONE, Vector3(0.7, 0.88, 0.7))
	w.prop(g, "wine_barrel", Vector3(-20.2, 0.0, -46.55), 1.9, Vector3.ONE, Vector3(0.7, 0.88, 0.7))
	w.prop(g, "wooden_crate", Vector3(-13.62, 0.0, -43.35), PI * 0.5, Vector3.ONE, Vector3(0.82, 0.35, 0.4))
	w.prop(g, "wooden_crate", Vector3(-21.15, 0.0, -45.75), 1.5, Vector3.ONE, Vector3(0.82, 0.35, 0.4))
	w.prop(g, "wooden_crate", Vector3(-21.14, 0.35, -45.77), 1.9, Vector3(0.8, 0.8, 0.8))
	w.prop(g, "vault_brickfall", Vector3(-14.0, -0.2, -46.4), 2.6, Vector3(0.65, 0.8, 0.65))
	w.decal(g, Vector3(-13.2, 0.9, -42.2), Vector3.LEFT, Vector2(0.8, 0.95), "res://assets/textures/blood_decal.png", Color(0.28, 0.035, 0.025, 0.88), 0.3, 0.4)
	_wall_lamp(w, g, Vector3(-13.24, 2.42, -45.1), Vector3.LEFT, Color(0.50, 0.85, 0.55), 0.8)
	w.omni(g, Vector3(-13.9, 2.3, -45.1), Color(0.45, 0.80, 0.52), 1.2, 1.4, 3.8)


## The old drain: 1.45 m wide and barely 1.3 m high, cistern to lodge by way of one blind bend.
func _build_culvert(w: Node3D) -> void:
	var a: Node3D = w.room("culvert_a")
	var b: Node3D = w.room("culvert_b")
	var rough: Material = w.mats["rough"]
	w.slab(a, Vector3(-20.9, -0.3, -39.3), Vector3(-19.45, 0.0, -20.45), w.mats["mud"])
	w.slab(b, Vector3(-19.45, -0.3, -21.9), Vector3(-9.0, 0.0, -20.45), w.mats["mud"])
	w.slab(a, Vector3(-21.2, -0.3, -39.0), Vector3(-20.9, 3.0, -20.15), rough)
	w.slab(a, Vector3(-19.45, -0.3, -39.0), Vector3(-19.15, 3.0, -22.2), rough)
	w.slab(a, Vector3(-20.9, -0.3, -20.45), Vector3(-19.45, 3.0, -20.15), rough)
	w.slab(b, Vector3(-19.45, -0.3, -22.2), Vector3(-9.3, 3.0, -21.9), rough)
	w.slab(b, Vector3(-19.45, -0.3, -20.45), Vector3(-9.3, 3.0, -20.15), rough)
	# Solid rock overhead (it reaches past the navigation window, so nothing paths along its top)
	w.slab(a, Vector3(-20.9, 1.28, -39.0), Vector3(-19.45, 3.0, -20.45), rough)
	w.slab(b, Vector3(-19.45, 1.28, -21.9), Vector3(-9.3, 3.0, -20.45), rough)
	# Stone ribs every few metres, so the crawl has a measure to it
	for i in 5:
		var z := -36.4 + 3.4 * i
		for sx: float in [-20.865, -19.485]:
			w.box(a, Vector3(sx, 0.64, z), Vector3(0.07, 1.28, 0.26), rough)
		w.box(a, Vector3(-20.175, 1.245, z), Vector3(1.45, 0.07, 0.26), w.mats["ashlar"])
	for i2 in 3:
		var x := -17.2 + 3.1 * i2
		for sz: float in [-21.865, -20.485]:
			w.box(b, Vector3(x, 0.64, sz), Vector3(0.26, 1.28, 0.07), rough)
		w.box(b, Vector3(x, 1.245, -21.175), Vector3(0.26, 0.07, 1.45), w.mats["ashlar"])
	# A rusted pipe run and the trickle that still drains along the floor
	for i3 in 5:
		w.rod(a, Vector3(-20.83, 1.10, -37.2 + 3.6 * i3), 3.62, 0.045, w.mats["rust"], Vector3.BACK)
	for i4 in 3:
		w.rod(b, Vector3(-17.7 + 3.1 * i4, 1.10, -21.83), 3.12, 0.045, w.mats["rust"], Vector3.RIGHT)
	for i5 in 5:
		_trickle(w, a, Vector3(-20.2, 0.012, -37.45 + 3.7 * i5), Vector2(0.42, 3.7))
	for i6 in 3:
		_trickle(w, b, Vector3(-17.7 + 3.1 * i6, 0.012, -21.2), Vector2(3.1, 0.42))
	w.prop(a, "vault_brickfall", Vector3(-20.7, -0.14, -26.3), 2.2, Vector3(0.26, 0.4, 0.26))
	w.prop(b, "vault_brickfall", Vector3(-13.6, -0.14, -20.65), 0.7, Vector3(0.24, 0.36, 0.24))
	w.omni(b, Vector3(-9.7, 0.95, -21.18), Color(1.0, 0.56, 0.22), 0.35, 0.45, 3.2)


func _trickle(w: Node3D, g: Node3D, pos: Vector3, size: Vector2) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = w.mats["water"]
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(mi)


## The turnkey's watchroom: a cramped, damp vault where a lantern still burns on the desk and the winch handle lies
## beside it. Its east wall is the back of the gallery's burial niches.
func _build_lodge(w: Node3D) -> void:
	var g: Node3D = w.room("lodge")
	var rough: Material = w.mats["rough"]
	w.slab(g, Vector3(-9.0, -0.3, -24.4), Vector3(-3.46, 0.0, -18.0), w.mats["slabfloor"])
	w.slab(g, Vector3(-3.46, -0.3, -21.75), Vector3(-3.16, 0.0, -20.25), w.mats["slabfloor"])
	w.slab(g, Vector3(-9.3, 2.6, -24.7), Vector3(-3.46, 3.0, -17.7), rough)
	_wall_z(w, g, -9.3, -9.0, -24.7, -17.7, [[-21.9, -20.45, 1.28]], rough, 2.6)
	w.collider(g, Vector3(-9.15, 2.09, -21.175), Vector3(0.3, 1.62, 1.45), "stone")
	w.slab(g, Vector3(-9.0, -0.3, -24.7), Vector3(-3.46, 2.6, -24.4), rough)
	w.slab(g, Vector3(-9.0, -0.3, -18.0), Vector3(-3.46, 2.6, -17.7), rough)
	# East: the neighbouring niches already close most of it; fill between them, and cut the door through the middle one
	w.slab(g, Vector3(-3.46, -0.3, -22.85), Vector3(-3.16, 2.6, -22.35), rough)
	w.slab(g, Vector3(-3.46, -0.3, -19.65), Vector3(-3.16, 2.6, -19.15), rough)
	_wall_z(w, g, -3.46, -3.16, -22.35, -19.65, [[-21.75, -20.25, 1.9]], rough, 3.0)
	w.collider(g, Vector3(-3.31, 2.4, -21.0), Vector3(0.3, 1.0, 1.5), "stone")
	for jz: float in [-21.81, -20.19]:
		w.box(g, Vector3(-3.49, 0.95, jz), Vector3(0.06, 1.9, 0.12), w.mats["iron"])
	w.box(g, Vector3(-3.49, 1.96, -21.0), Vector3(0.06, 0.12, 1.74), w.mats["iron"])
	for bz: float in [-22.7, -19.7]:
		for bx: float in [-7.6, -4.85]:
			w.box(g, Vector3(bx, 2.5, bz), Vector3(2.8, 0.2, 0.2), w.mats["wood"])
	# The watch desk under the south wall
	w.prop(g, "wooden_table", Vector3(-6.4, 0.0, -18.34), 0.0, Vector3.ONE, Vector3(1.8, 0.55, 0.66))
	w.prop(g, "wooden_lantern", Vector3(-5.72, 0.549, -18.34), 0.9)
	_lamp_glass(w, g, Vector3(-5.72, 0.80, -18.34), Color(1.0, 0.56, 0.20), 0.9)
	w.omni(g, Vector3(-5.85, 1.1, -18.75), Color(1.0, 0.55, 0.22), 0.88, 0.98, 3.8)
	w.prop(g, "clipboard", Vector3(-7.0, 0.552, -18.38), 0.3)
	w.prop(g, "folding_wooden_stool", Vector3(-8.55, 0.0, -18.45), 0.2, Vector3.ONE, Vector3(0.45, 0.44, 0.45))
	# Cot, stores and the crate by the sleeping man
	w.prop(g, "prop_gurney", Vector3(-4.55, 0.0, -23.92), 0.0, Vector3.ONE, Vector3(1.96, 0.86, 0.75))
	# the turnkey's medkit, thrown open on the cot: dressings, bottles and shears catch the torch
	if w.hero_prop(g, "medkit", Vector3(-4.12, 0.806, -23.93), 0.22, {"id": "c1_lodge_medkit"}) == null:
		w.prop(g, "medical_box", Vector3(-4.12, 0.806, -23.93), 0.22)
	w.prop(g, "wooden_crate", Vector3(-6.45, 0.0, -24.14), 0.04, Vector3.ONE, Vector3(0.82, 0.33, 0.4))
	# The turnkey's reel-to-reel on the crate, his last log still threaded (it plays i_clip_c; see _item_visual)
	w.hero_prop(g, "tape_deck", Vector3(-6.45, 0.331, -24.10), 0.06, {"id": "c1_turnkey_tape", "item": "i_clip_c"})
	w.prop(g, "wine_barrel", Vector3(-3.9, 0.0, -18.45), 2.3, Vector3.ONE, Vector3(0.7, 0.88, 0.7))
	w.decal(g, Vector3(-7.7, 1.05, -24.4), Vector3.BACK, Vector2(0.9, 1.0), "res://assets/textures/blood_decal.png",
			Color(0.28, 0.035, 0.025, 0.85), 1.4, 0.4)
	_wall_lamp(w, g, Vector3(-3.50, 2.24, -21.0), Vector3.LEFT, Color(1.0, 0.62, 0.30), 0.40)
	w.omni(g, Vector3(-3.95, 2.1, -21.0), Color(1.0, 0.60, 0.28), 0.34, 0.40, 2.4)


## A caged bulkhead lamp on a wall; `out` points away from the wall.
func _wall_lamp(w: Node3D, g: Node3D, pos: Vector3, out: Vector3, color: Color, energy: float) -> MeshInstance3D:
	var along := Vector3.UP.cross(out).normalized()
	var basis := Basis(along, Vector3.UP, out)
	var holder := Node3D.new()
	holder.transform = Transform3D(basis, pos)
	g.add_child(holder)
	w.box(holder, Vector3(0, 0, 0.0), Vector3(0.18, 0.16, 0.07), w.mats["iron"])
	var lens := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.040
	sm.height = 0.080
	lens.mesh = sm
	lens.material_override = w.emissive(color, energy * 0.9)
	lens.position = Vector3(0, 0, 0.055)
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lens.set_meta("no_batch", true)
	holder.add_child(lens)
	for ly: float in [-0.058, 0.058]:
		w.box(holder, Vector3(0, ly, 0.075), Vector3(0.13, 0.012, 0.07), w.mats["iron"])
	for lx: float in [-0.052, 0.0, 0.052]:
		w.rod(holder, Vector3(lx, 0, 0.104), 0.128, 0.0045, w.mats["rust"])
	return lens


func _build_gatehouse(w: Node3D) -> void:
	var g: Node3D = w.room("gatehouse")
	w.slab(g, Vector3(-4.2, -0.3, -46.0), Vector3(4.2, 0.0, -34.3), w.mats["slabfloor"])
	w.slab(g, Vector3(-5.5, 3.3, -46.3), Vector3(5.5, 3.8, -34.0), w.mats["rough"])
	var west: Array = []
	var east: Array = []
	for cz: float in GATE_ALCOVES_Z:
		west.append([cz - NICHE_HALF, cz + NICHE_HALF, 1.98])
		east.append([cz - NICHE_HALF, cz + NICHE_HALF, 1.98])
	_wall_z(w, g, -4.5, -4.2, -46.3, -34.0, west, w.mats["ashlar"], 3.3)
	_wall_z(w, g, 4.2, 4.5, -46.3, -34.0, east, w.mats["ashlar"], 3.3)
	for cz: float in GATE_ALCOVES_Z:
		_niche(w, g, -4.2, -1.0, cz, NICHE_HALF, 0.90, 1.98)
		_niche(w, g, 4.2, 1.0, cz, NICHE_HALF, 0.90, 1.98)
	w.slab(g, Vector3(-4.2, -0.3, -34.3), Vector3(-2.6, 3.3, -34.0), w.mats["ashlar"])
	w.slab(g, Vector3(2.6, -0.3, -34.3), Vector3(4.2, 3.3, -34.0), w.mats["ashlar"])
	# The gate wall and the slot the portcullis rises into
	w.slab(g, Vector3(-4.2, -0.3, -46.3), Vector3(-1.3, 3.3, -46.0), w.mats["ashlar"])
	w.slab(g, Vector3(1.3, -0.3, -46.3), Vector3(4.2, 3.3, -46.0), w.mats["ashlar"])
	w.slab(g, Vector3(-1.3, 2.7, -46.02), Vector3(1.3, 3.3, -46.0), w.mats["ashlar"], false)
	w.slab(g, Vector3(-1.3, 2.7, -46.3), Vector3(1.3, 3.3, -46.28), w.mats["ashlar"], false)
	for sx: float in [-1.42, 1.42]:
		w.box(g, Vector3(sx, 1.46, -45.93), Vector3(0.24, 2.92, 0.14), w.mats["rough"], Vector3.ZERO, true)
		w.box(g, Vector3(sx, 0.16, -45.92), Vector3(0.36, 0.32, 0.18), w.mats["ashlar"])
	w.box(g, Vector3(0.0, 2.86, -45.93), Vector3(3.1, 0.30, 0.14), w.mats["rough"])
	for bz: float in [-37.6, -41.4, -44.6]:
		for xi in 3:
			w.box(g, Vector3(-2.8 + 2.8 * xi, 3.18, bz), Vector3(2.8, 0.26, 0.38), w.mats["rough"])
		for sx2: float in [-4.1, 4.1]:
			w.box(g, Vector3(sx2, 1.55, bz), Vector3(0.22, 3.1, 0.46), w.mats["rough"], Vector3.ZERO, true)
	_wall_lamp(w, g, Vector3(0.0, 3.04, -45.84), Vector3.BACK, Color(1.0, 0.10, 0.05), 1.0).name = "GateLamp"
	var gl: OmniLight3D = w.omni(g, Vector3(0.0, 2.8, -45.35), Color(1.0, 0.10, 0.05), 1.0, 1.35, 3.8)
	gl.name = "GateLight"
	# The hand winch bolted to the west wall (its crank wheel stays off until the handle is found), and the chain
	# running off its drum up to the roof pulleys
	var winch := (w.glbs["prop_campaign_winch"] as PackedScene).instantiate() as Node3D
	winch.name = "Winch"
	winch.position = Vector3(-4.2, 0.0, -44.6)
	winch.rotation.y = PI * 0.5
	g.add_child(winch)
	_winch_crank = winch.find_child("Crank", true, false) as Node3D
	_winch_crank.visible = false
	_winch_drum = winch.find_child("Drum", true, false) as Node3D
	_winch_drum_angle = 0.0
	_winch_crank_angle = 0.0
	if _winch_drum != null:
		_winch_drum_rest = _winch_drum.transform
		for turning: Node3D in [_winch_crank, _winch_drum]:
			turning.set_meta(&"moving_part", true)
			turning.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	w.collider(g, Vector3(-3.875, 0.675, -44.6), Vector3(0.65, 1.35, 0.6), "metal")
	var links: Array = []
	_chain(links, Vector3(-3.968, 1.25, -44.6), Vector3(-3.968, 3.08, -44.6))
	_chain(links, Vector3(-3.92, 3.08, -44.66), Vector3(-1.55, 3.08, -45.82))
	_chain(links, Vector3(-1.55, 3.08, -45.84), Vector3(1.0, 3.08, -45.84))
	_merged(g, links, w.mats["iron"], "Chain") # one draw: the whole run is within 5 m
	for p: Vector3 in [Vector3(-3.97, 3.10, -44.6), Vector3(-1.55, 3.10, -45.83)]:
		w.rod(g, p, 0.07, 0.11, w.mats["iron"], Vector3.RIGHT)
		w.box(g, p + Vector3(0, 0.10, 0), Vector3(0.09, 0.16, 0.09), w.mats["rust"])
	# Stores
	w.prop(g, "wooden_crate", Vector3(3.55, 0.0, -43.4), PI * 0.5 + 0.1, Vector3.ONE, Vector3(0.82, 0.35, 0.4))
	w.prop(g, "wine_barrel", Vector3(3.62, 0.0, -45.2), 0.2, Vector3.ONE, Vector3(0.7, 0.88, 0.7))
	w.prop(g, "wine_barrel", Vector3(2.9, 0.0, -45.4), 1.4, Vector3.ONE, Vector3(0.7, 0.88, 0.7))
	w.prop(g, "wooden_crate", Vector3(-3.1, 0.0, -34.75), 0.1, Vector3.ONE, Vector3(0.82, 0.33, 0.4))
	w.prop(g, "vault_brickfall", Vector3(3.5, -0.2, -34.9), 1.2, Vector3(0.6, 0.7, 0.6))
	w.decal(g, Vector3(0.4, 0.0, -41.0), Vector3.UP, Vector2(1.6, 2.2), "res://assets/textures/blood_decal.png", Color(0.24, 0.05, 0.03, 0.7), 0.2, 0.35)


## Iron chain links from a to b, appended to `parts`: alternate links turned a quarter.
func _chain(parts: Array, a: Vector3, b: Vector3) -> void:
	var link := TorusMesh.new()
	link.inner_radius = 0.017
	link.outer_radius = 0.034
	link.rings = 8
	link.ring_segments = 5
	var dir := (b - a).normalized()
	var side := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
	var other := dir.cross(side).normalized()
	for i in int(a.distance_to(b) / 0.048):
		var ring_normal := side if i % 2 == 0 else other
		var z := ring_normal.cross(dir).normalized()
		parts.append([link, Transform3D(Basis(dir * 1.25, ring_normal, z * 0.9), a + dir * (0.048 * float(i) + 0.024))])


func _build_vestibule(w: Node3D) -> void:
	var g: Node3D = w.room("vestibule")
	w.slab(g, Vector3(-2.2, -0.3, -51.5), Vector3(2.2, 0.0, -46.3), w.mats["slabfloor"])
	w.slab(g, Vector3(-2.5, 3.0, -54.7), Vector3(2.5, 3.4, -46.3), w.mats["rough"])
	w.slab(g, Vector3(-2.5, -0.3, -51.5), Vector3(-2.2, 3.0, -46.3), w.mats["ashlar"])
	w.slab(g, Vector3(2.2, -0.3, -51.5), Vector3(2.5, 3.0, -46.3), w.mats["ashlar"])
	_wall_x(w, g, -51.8, -51.5, -2.5, 2.5, [[-1.1, 1.1, 2.42]], w.mats["ashlar"], 3.0)
	for sx: float in [-1.19, 1.19]:
		w.box(g, Vector3(sx, 1.25, -51.47), Vector3(0.18, 2.5, 0.08), w.mats["iron"])
	w.box(g, Vector3(0.0, 2.52, -51.47), Vector3(2.56, 0.18, 0.08), w.mats["iron"])
	w.box(g, Vector3(0.0, 2.72, -51.47), Vector3(0.70, 0.18, 0.05), w.mats["rust"])
	# The car: riveted steel on three sides, a worn plate floor, a ceiling lamp
	w.slab(g, Vector3(-1.3, -0.3, -54.4), Vector3(1.3, 0.0, -51.5), w.mats["rust"])
	w.slab(g, Vector3(-1.6, -0.3, -54.7), Vector3(1.6, 2.6, -54.4), w.mats["steel"])
	w.slab(g, Vector3(-1.6, -0.3, -54.4), Vector3(-1.3, 2.6, -51.8), w.mats["steel"])
	w.slab(g, Vector3(1.3, -0.3, -54.4), Vector3(1.6, 2.6, -51.8), w.mats["steel"])
	w.slab(g, Vector3(-1.6, 2.5, -54.7), Vector3(1.6, 2.7, -51.8), w.mats["steel"], false)
	_lift_fittings(w, g)
	for wall: Array in [[Vector3(0, 0, -54.385), Vector3(2.6, 0.07, 0.03), 0], [Vector3(-1.285, 0, -53.1), Vector3(0.03, 0.07, 2.6), 1], [Vector3(1.285, 0, -53.1), Vector3(0.03, 0.07, 2.6), 1]]:
		for yy: float in [0.12, 1.02, 2.38]:
			w.box(g, (wall[0] as Vector3) + Vector3(0, yy, 0), wall[1], w.mats["iron"])
		for i in 10:
			var u := -1.17 + 0.26 * i
			for yy2: float in [1.09, 2.31]:
				var at := (wall[0] as Vector3) + (Vector3(u, yy2, 0.012) if int(wall[2]) == 0 else Vector3(-0.012 * signf((wall[0] as Vector3).x), yy2, u))
				w.box(g, at, Vector3(0.022, 0.022, 0.022), w.mats["metal"])
	# Raised, chamfered steel panels between the strips, two to a wall, and the level stencilled across the back
	var panels: Array = []
	for row: Array in [[0.585, 0.66], [1.71, 1.10]]:
		var lo := _panel_mesh(Vector2(1.12, row[1]), 0.024, 0.04)
		var side := _panel_mesh(Vector2(1.06, row[1]), 0.024, 0.04)
		for px: float in [-0.62, 0.62]:
			panels.append([lo, _at(Vector3(px, row[0], -54.4))])
		for pz: float in [-53.75, -52.5]:
			panels.append([side, _at(Vector3(-1.3, row[0], pz), Vector3(0, PI * 0.5, 0))])
			panels.append([side, _at(Vector3(1.3, row[0], pz), Vector3(0, -PI * 0.5, 0))])
	_merged(g, panels, w.mats["steel"], "CarPanels")
	w.decal(g, Vector3(-0.62, 1.72, -54.376), Vector3.BACK, Vector2(0.84, 0.42), STENCIL, Color(1, 1, 1, 1), 0.0, 0.62)
	# Button panel on the car's right wall
	w.box(g, Vector3(1.27, 1.32, -53.2), Vector3(0.06, 0.42, 0.24), w.mats["metal"])
	w.rod(g, Vector3(1.225, 1.40, -53.2), 0.05, 0.036, w.mats["brass"], Vector3.RIGHT)
	var btn := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.026
	cm.bottom_radius = 0.026
	cm.height = 0.03
	btn.mesh = cm
	btn.material_override = w.emissive(Color(1.0, 0.45, 0.08), 1.4)
	btn.position = Vector3(1.195, 1.40, -53.2)
	btn.rotation.z = PI * 0.5
	btn.set_meta("no_batch", true)
	g.add_child(btn)
	w.box(g, Vector3(1.235, 1.22, -53.2), Vector3(0.02, 0.05, 0.09), w.mats["rust"])
	_wall_lamp(w, g, Vector3(-2.15, 2.3, -49.0), Vector3.RIGHT, Color(0.80, 0.86, 0.92), 0.40)
	w.omni(g, Vector3(-1.75, 2.25, -49.0), Color(0.78, 0.84, 0.92), 1.3, 1.6, 3.4)
	_lamp_glass(w, g, Vector3(0.0, 2.44, -53.1), Color(1.0, 0.62, 0.26), 0.9)
	w.box(g, Vector3(0.0, 2.485, -53.1), Vector3(0.24, 0.05, 0.24), w.mats["metal"])
	w.omni(g, Vector3(0.0, 2.25, -53.1), Color(1.0, 0.62, 0.28), 1.1, 1.4, 3.1)
	w.prop(g, "wooden_crate", Vector3(-1.75, 0.0, -47.2), 1.2, Vector3.ONE, Vector3(0.82, 0.35, 0.4))
	w.decal(g, Vector3(2.2, 1.2, -49.6), Vector3.LEFT, Vector2(0.7, 0.9), "res://assets/textures/blood_decal.png", Color(0.26, 0.035, 0.025, 0.8), 1.9, 0.4)
	# The lift's isolator on the west wall, thrown on: its red pilot lamp marks the way out. Door folded back north,
	# clear of the lift wall; conduit up from its gland to the vault
	var iso: Node3D = w.hero_prop(g, "breaker", Vector3(-2.2, 1.35, -50.6), PI * 0.5,
			{"id": "c1_lift_isolator", "active": true, "collider": [[Vector3(0.015, 0.03, 0.1), Vector3(0.66, 1.12, 0.2)]]})
	if iso != null:
		w.rod(g, Vector3(-2.14, 2.465, -50.6), 1.07, 0.035, w.mats["iron"])


## What makes the car read as a service lift from across the room: hand rails, corner posts, kick plates, a ribbed
## floor and the scissor gate folded back against each jamb.
func _lift_fittings(w: Node3D, g: Node3D) -> void:
	var rails: Array = []
	var posts: Array = []
	rails.append([_cyl(0.024, 2.36, 10), _at(Vector3(0.0, 0.96, -54.31), Vector3(0, 0, PI * 0.5))])
	for sx: float in [-1.21, 1.21]:
		rails.append([_cyl(0.024, 2.2, 10), _at(Vector3(sx, 0.96, -53.2), Vector3(PI * 0.5, 0, 0))])
		for pz: float in [-52.3, -53.7]:
			posts.append([_cyl(0.015, 0.09, 8), _at(Vector3(sx * 1.037, 0.96, pz), Vector3(0, 0, PI * 0.5))])
		posts.append([_bm(Vector3(0.09, 2.5, 0.09)), _at(Vector3(sx * 1.04, 1.25, -54.355))])
		posts.append([_bm(Vector3(0.024, 0.2, 2.55)), _at(Vector3(sx * 1.065, 0.1, -53.1))])
	for px: float in [-0.7, 0.7]:
		posts.append([_cyl(0.015, 0.09, 8), _at(Vector3(px, 0.96, -54.355), Vector3(PI * 0.5, 0, 0))])
	posts.append([_bm(Vector3(2.55, 0.2, 0.024)), _at(Vector3(0.0, 0.1, -54.385))])
	for i in 11:
		posts.append([_bm(Vector3(2.5, 0.006, 0.035)), _at(Vector3(0.0, 0.003, -51.75 - 0.245 * i))])
	posts.append_array(rails)
	_merged(g, posts, w.mats["iron"], "LiftFrame")
	var gate: Array = []
	for side: float in [-1.0, 1.0]:
		for i in 5:
			gate.append([_cyl(0.011, 2.3, 8), _at(Vector3(side * (0.90 + 0.046 * i), 1.19, -51.72))])
		for j in 6:
			for lean: float in [-1.0, 1.0]:
				gate.append([_bm(Vector3(0.016, 0.42, 0.008)), _at(Vector3(side * 0.992, 0.28 + 0.38 * j, -51.70), Vector3(0, 0, lean * 0.52))])
	gate.append([_bm(Vector3(2.62, 0.05, 0.07)), _at(Vector3(0.0, 2.39, -51.72))])
	_merged(g, gate, w.mats["rust"], "ScissorGate")


# ---- doors, interactables and item visuals ----------------------------------------------------------------------------

## Merged mesh from [[Mesh, Transform3D], ...] under one material.
func _merged(parent: Node3D, parts: Array, mat: Material, node_name := "Merged") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = FastMeshBatch.merge_pairs(parts)
	mi.material_override = mat
	mi.set_meta("no_batch", true)
	parent.add_child(mi)
	return mi


static func _bm(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


static func _cyl(radius: float, height: float, seg := 10) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = seg
	m.rings = 1
	return m


static func _at(pos: Vector3, rot := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(rot), pos)


## A raised plate with chamfered edges, standing `depth` proud of z = 0 and facing +z: the pressed panel work of a
## military steel door.
static func _panel_mesh(size: Vector2, depth: float, bevel: float) -> ArrayMesh:
	var o := size * 0.5
	var i := o - Vector2(bevel, bevel)
	var outer := [Vector3(-o.x, o.y, 0.0), Vector3(o.x, o.y, 0.0), Vector3(o.x, -o.y, 0.0), Vector3(-o.x, -o.y, 0.0)]
	var inner := [Vector3(-i.x, i.y, depth), Vector3(i.x, i.y, depth), Vector3(i.x, -i.y, depth), Vector3(-i.x, -i.y, depth)]
	var faces: Array = [[inner[0], inner[1], inner[2], inner[3]]]
	for k in 4:
		faces.append([outer[k], outer[(k + 1) % 4], inner[(k + 1) % 4], inner[k]])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f: Array in faces:
		# Clockwise from outside, which is what Godot calls the front
		var normal: Vector3 = (f[2] - f[0]).cross(f[1] - f[0]).normalized()
		for k2: int in [0, 1, 2, 0, 2, 3]:
			var p: Vector3 = f[k2]
			st.set_normal(normal)
			st.set_uv(Vector2(p.x, -p.y))
			st.add_vertex(p)
	st.index()
	st.generate_tangents()
	return st.commit()


## A plank door leaf bound with iron straps, hinged at x = 0 and reaching toward +x.
func _timber_leaf(w: Node3D, width: float, height: float) -> Node3D:
	var leaf := Node3D.new()
	leaf.set_meta("no_batch", true)
	var planks: Array = []
	var n := 5
	var pw := width / float(n)
	for i in n:
		var hgt := height - (0.012 if i % 2 == 1 else 0.0)
		planks.append([_bm(Vector3(pw - 0.008, hgt, 0.075)), _at(Vector3(pw * (i + 0.5), hgt * 0.5, 0.0))])
	_merged(leaf, planks, w.mats["planks"], "Planks")
	var iron: Array = []
	for y: float in [0.22, height * 0.52, height - 0.22]:
		for face: float in [-0.045, 0.045]:
			iron.append([_bm(Vector3(width - 0.04, 0.10, 0.018)), _at(Vector3(width * 0.5, y, face))])
			for i in 7:
				iron.append([_cyl(0.017, 0.016, 8), _at(Vector3(0.07 + (width - 0.14) * float(i) / 6.0, y, face * 1.3), Vector3(PI * 0.5, 0, 0))])
	for y2: float in [0.22, height - 0.22]:
		iron.append([_cyl(0.028, 0.18, 10), _at(Vector3(0.012, y2, 0.0))])
	var ring := TorusMesh.new()
	ring.inner_radius = 0.052
	ring.outer_radius = 0.070
	ring.rings = 14
	ring.ring_segments = 6
	for face2: float in [-0.062, 0.062]:
		iron.append([ring, _at(Vector3(width - 0.14, height * 0.45, face2), Vector3(PI * 0.5, 0, 0))])
		iron.append([_bm(Vector3(0.09, 0.14, 0.016)), _at(Vector3(width - 0.14, height * 0.50, face2 * 0.8))])
	_merged(leaf, iron, w.mats["iron"], "Ironwork")
	return leaf


## Creates only the interactables inside Holding Cell 04 & Solitary Row (before closed d_gallery)
## so Web Ch1 is playable immediately from pack_ch1 while deep rooms stream silently in pack_ch1_deep.
func build_early_fittings(w: Node3D) -> void:
	for spec2: Dictionary in items():
		var iid := str(spec2["id"])
		if str(spec2.get("room", "")) in ["cell04", "row"] and not w.items.has(iid):
			var it: CampaignInteractable = w.make_item(str(spec2["room"]), spec2)
			_item_visual(w, it)


func _build_fittings(w: Node3D) -> void:
	var staged := bool(w.get_meta(&"title_staged_fittings", false))
	# Sills under the doorways that pierce a wall: without them the navigation mesh stops at every one
	for sill: Array in [["gallery", -1.0, 1.0, -12.3, -12.0], ["gallery", -1.0, 1.0, -34.3, -34.0],
			["cistern", -17.8, -15.8, -39.3, -39.0], ["gatehouse", -1.3, 1.3, -46.3, -46.0]]:
		if staged and str(sill[0]) == "gallery" and is_equal_approx(float(sill[3]), -12.3):
			continue
		w.slab(w.room(sill[0]), Vector3(sill[1], -0.3, sill[3]), Vector3(sill[2], 0.0, sill[4]), w.mats["slabfloor"])
	for spec: Dictionary in doors():
		var did := str(spec["id"])
		if staged and w.doors.has(did):
			continue
		var d: CampaignDoor = w.make_door(str(spec["room"]), spec)
		d.set_meta(&"initial", float(spec.get("initial", 0.0)))
		match d.door_id:
			"d_gallery":
				_door_gallery(w, d)
			"d_bulkhead":
				_door_bulkhead(w, d)
			"d_grate":
				_door_grate(w, d)
			"d_portcullis":
				_door_portcullis(w, d)
			"d_lift":
				_door_lift(w, d)
			"d_niche":
				_door_niche(w, d)
		d.set_fraction(float(spec.get("initial", 0.0)))
	for spec2: Dictionary in items():
		if w.items.has(str(spec2["id"])):
			continue
		var it: CampaignInteractable = w.make_item(str(spec2["room"]), spec2)
		_item_visual(w, it)
	if not staged:
		# The red lock lamp that draws the eye down the row
		var row: Node3D = w.room("row")
		_wall_lamp(w, row, Vector3(0.0, 2.50, -11.96), Vector3.BACK, Color(1.0, 0.09, 0.04), 1.0)
		var lamp: OmniLight3D = w.omni(row, Vector3(0.0, 2.38, -11.55), Color(1.0, 0.10, 0.05), 0.9, 1.25, 3.4)
		lamp.name = "RowLamp"
		for sx: float in [-1.09, 1.09]:
			w.box(row, Vector3(sx, 1.17, -11.97), Vector3(0.17, 2.34, 0.07), w.mats["rough"])
		w.box(row, Vector3(0.0, 2.36, -11.97), Vector3(2.35, 0.14, 0.07), w.mats["rough"])


func _door_gallery(w: Node3D, d: CampaignDoor) -> void:
	var left := _timber_leaf(w, 0.995, 2.28)
	left.position = Vector3(-1.0, 0.0, 0.0)
	d.add_child(left)
	d.add_leaf(left, Transform3D(Basis(Vector3.UP, 1.72), left.position))
	var right := _timber_leaf(w, 0.995, 2.28)
	right.position = Vector3(1.0, 0.0, 0.0)
	right.rotation.y = PI
	d.add_child(right)
	d.add_leaf(right, Transform3D(Basis(Vector3.UP, PI - 1.72), right.position))
	d.add_blocker(Vector3(0.0, 1.15, 0.0), Vector3(2.0, 2.3, 0.10), "wood")


func _door_bulkhead(w: Node3D, d: CampaignDoor) -> void:
	var leaf := Node3D.new()
	leaf.set_meta("no_batch", true)
	d.add_child(leaf)
	if w.glbs.has("prop_breach_gate"):
		var gate := (w.glbs["prop_breach_gate"] as PackedScene).instantiate() as Node3D
		gate.position = Vector3(0.016, -0.012, 0.0)
		gate.scale = Vector3(2.0 / 2.612, 2.4 / 3.06, 1.0)
		leaf.add_child(gate)
	# Painted steel plate behind the bars, pressed into panels: nothing shows through the maintenance bulkhead
	var plate: Array = [[_bm(Vector3(1.96, 2.36, 0.03)), _at(Vector3(1.0, 1.19, -0.085))]]
	var pressed := _panel_mesh(Vector2(0.84, 1.00), 0.022, 0.04)
	for px: float in [0.52, 1.48]:
		for py: float in [0.62, 1.76]:
			plate.append([pressed, _at(Vector3(px, py, -0.07))])
	_merged(leaf, plate, w.mats["steel"], "BackPlate")
	w.decal(leaf, Vector3(0.52, 1.80, -0.048), Vector3.BACK, Vector2(0.66, 0.33), STENCIL, Color(1, 1, 1, 1), 0.0, 0.62)
	var ribs: Array = []
	for y: float in [0.1, 0.82, 1.55, 2.28]:
		ribs.append([_bm(Vector3(1.94, 0.07, 0.025)), _at(Vector3(1.0, y, -0.108))])
		for i in 9:
			ribs.append([_cyl(0.016, 0.02, 7), _at(Vector3(0.1 + 0.225 * i, y, -0.125), Vector3(PI * 0.5, 0, 0))])
	# The seized latch bar across the front
	ribs.append([_bm(Vector3(0.62, 0.08, 0.05)), _at(Vector3(1.74, 1.18, 0.11))])
	ribs.append([_bm(Vector3(0.09, 0.2, 0.06)), _at(Vector3(1.52, 1.18, 0.09))])
	_merged(leaf, ribs, w.mats["iron"], "Ribs")
	d.add_leaf(leaf, Transform3D(Basis(Vector3.UP, 1.68), Vector3.ZERO))
	d.add_blocker(Vector3(1.0, 1.2, 0.0), Vector3(2.0, 2.4, 0.14), "metal")


func _door_grate(w: Node3D, d: CampaignDoor) -> void:
	var leaf := Node3D.new()
	leaf.set_meta("no_batch", true)
	d.add_child(leaf)
	var parts: Array = []
	for y: float in [0.07, 0.62, 1.17]:
		parts.append([_bm(Vector3(1.43, 0.06, 0.045)), _at(Vector3(0.725, y, 0.0))])
	for i in 11:
		parts.append([_cyl(0.016, 1.14, 8), _at(Vector3(0.08 + 0.129 * i, 0.62, 0.0))])
	for x: float in [0.03, 1.42]:
		parts.append([_bm(Vector3(0.055, 1.18, 0.055)), _at(Vector3(x, 0.62, 0.0))])
	parts.append([_bm(Vector3(0.13, 0.17, 0.065)), _at(Vector3(1.31, 0.62, -0.01))])
	for y2: float in [0.25, 0.99]:
		parts.append([_cyl(0.026, 0.14, 8), _at(Vector3(0.012, y2, 0.0))])
	_merged(leaf, parts, w.mats["rust"], "Lattice")
	d.add_leaf(leaf, Transform3D(Basis(Vector3.UP, 1.9), Vector3.ZERO))
	d.add_blocker(Vector3(0.725, 0.62, 0.0), Vector3(1.45, 1.22, 0.08), "metal", true)


## A slab of the niche's own stone on iron straps: from the gallery it is just the back of a grave. The latch bolt is on
## the lodge face (+z of the door).
func _door_niche(w: Node3D, d: CampaignDoor) -> void:
	var leaf := Node3D.new()
	leaf.set_meta("no_batch", true)
	d.add_child(leaf)
	# Mapped by the mesh, not by world position, so the stone does not swim as the door swings
	var stone := (w.mats["rough"] as ShaderMaterial).duplicate() as ShaderMaterial
	stone.set_shader_parameter("use_mesh_uv", true)
	stone.set_shader_parameter("uv_scale", 1.55)
	stone.set_meta(&"surface", "stone")
	_merged(leaf, [[_bm(Vector3(1.49, 1.89, 0.12)), _at(Vector3(0.75, 0.945, 0.0))]], stone, "StoneFace")
	var iron: Array = []
	for y: float in [0.24, 0.92, 1.68]:
		iron.append([_bm(Vector3(1.44, 0.09, 0.016)), _at(Vector3(0.75, y, 0.067))])
		for i in 8:
			iron.append([_cyl(0.016, 0.018, 8), _at(Vector3(0.1 + 0.186 * i, y, 0.078), Vector3(PI * 0.5, 0, 0))])
	_merged(leaf, iron, w.mats["iron"], "Straps")
	var bolt: Array = [[_cyl(0.022, 0.40, 10), _at(Vector3(1.28, 1.12, 0.105), Vector3(0, 0, PI * 0.5))],
			[_cyl(0.012, 0.07, 8), _at(Vector3(1.19, 1.12, 0.14), Vector3(PI * 0.5, 0, 0))],
			[_cyl(0.022, 0.03, 8), _at(Vector3(1.19, 1.12, 0.185), Vector3(PI * 0.5, 0, 0))]]
	for kx: float in [1.13, 1.41]:
		bolt.append([_bm(Vector3(0.045, 0.11, 0.06)), _at(Vector3(kx, 1.12, 0.09))])
	_merged(leaf, bolt, w.mats["rust"], "Bolt")
	d.add_leaf(leaf, Transform3D(Basis(Vector3.UP, -1.68), Vector3(0.07, 0.0, 0.23)))
	d.add_blocker(Vector3(0.75, 0.95, 0.0), Vector3(1.5, 1.9, 0.14), "stone")


func _door_portcullis(w: Node3D, d: CampaignDoor) -> void:
	d.pass_at = 1.0
	var gate := Node3D.new()
	gate.name = "Portcullis"
	gate.set_meta("no_batch", true)
	d.add_child(gate)
	var bars: Array = []
	for i in 12:
		var x := -1.21 + 0.22 * i
		bars.append([_cyl(0.028, 2.78, 9), _at(Vector3(x, 1.50, 0.0))])
		var spike := CylinderMesh.new()
		spike.top_radius = 0.030
		spike.bottom_radius = 0.0
		spike.height = 0.16
		spike.radial_segments = 8
		spike.rings = 1
		bars.append([spike, _at(Vector3(x, 0.08, 0.0))])
	_merged(gate, bars, w.mats["iron"], "Bars")
	var flats: Array = []
	for y: float in [0.30, 0.92, 1.54, 2.16, 2.78]:
		flats.append([_bm(Vector3(2.58, 0.09, 0.075)), _at(Vector3(0.0, y, 0.0))])
		for i in 12:
			flats.append([_cyl(0.022, 0.10, 8), _at(Vector3(-1.21 + 0.22 * i, y, 0.0), Vector3(PI * 0.5, 0, 0))])
	_merged(gate, flats, w.mats["rust"], "Flats")
	d.add_leaf(gate, Transform3D(Basis(), Vector3(0.0, 2.52, 0.0)))
	d.add_blocker(Vector3(0.0, 1.35, 0.0), Vector3(2.6, 2.7, 0.14), "metal", true)
	# The winch's crank wheel turns with the gate
	d.set_meta(&"wheel", _winch_crank)
	d.set_meta(&"wheel_axis", Vector3.BACK)


func _door_lift(w: Node3D, d: CampaignDoor) -> void:
	for side: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.set_meta("no_batch", true)
		d.add_child(leaf)
		# Painted steel pressed into two chamfered panels a face, riveted round the frame
		var steel: Array = [[_bm(Vector3(1.12, 2.42, 0.07)), _at(Vector3(side * 0.555, 1.21, 0.0))]]
		var lower := _panel_mesh(Vector2(0.86, 0.90), 0.024, 0.042)
		var upper := _panel_mesh(Vector2(0.86, 0.98), 0.024, 0.042)
		for face: float in [1.0, -1.0]:
			var turn := Vector3(0.0, 0.0 if face > 0.0 else PI, 0.0)
			steel.append([lower, _at(Vector3(side * 0.555, 0.66, face * 0.035), turn)])
			steel.append([upper, _at(Vector3(side * 0.555, 1.74, face * 0.035), turn)])
			for y: float in [0.13, 1.19, 2.32]:
				for i in 6:
					steel.append([_cyl(0.016, 0.014, 8), _at(Vector3(side * (0.09 + 0.186 * i), y, face * 0.041), Vector3(PI * 0.5, 0, 0))])
		_merged(leaf, steel, w.mats["steel"], "Plate")
		_merged(leaf, [[_bm(Vector3(0.045, 2.42, 0.10)), _at(Vector3(side * 0.025, 1.21, 0.0))],
				[_bm(Vector3(1.12, 0.07, 0.10)), _at(Vector3(side * 0.555, 0.035, 0.0))]], w.mats["iron"], "Seals")
		if side > 0.0:
			# Read from inside the car once the doors have shut
			w.decal(leaf, Vector3(0.555, 1.76, -0.059), Vector3.FORWARD, Vector2(0.72, 0.36), STENCIL, Color(1, 1, 1, 1), 0.0, 0.62)
		# Open: slid back into the masonry on its own side
		d.add_leaf(leaf, Transform3D(Basis(), Vector3(side * 1.14, 0.0, 0.0)))
		var sb := d.add_blocker(Vector3(side * 0.555, 1.21, 0.0), Vector3(1.11, 2.42, 0.12), "metal")
		sb.set_meta(&"leaf_blocker", true)
	d.pass_at = 0.9


## A small bodycam unit: matte housing, glass lens, status diode.
func _bodycam(w: Node3D, parent: Node3D) -> void:
	_merged(parent, [[_bm(Vector3(0.075, 0.105, 0.042)), _at(Vector3.ZERO)], [_bm(Vector3(0.04, 0.05, 0.016)), _at(Vector3(0.0, 0.0, -0.028))]], w.mats["iron"], "Housing")
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.015, 0.02, 0.03)
	glass.roughness = 0.04
	glass.metallic = 0.6
	_merged(parent, [[_cyl(0.019, 0.012, 14), _at(Vector3(0.0, 0.022, 0.026), Vector3(PI * 0.5, 0, 0))]], glass, "Lens")
	_merged(parent, [[_cyl(0.026, 0.008, 14), _at(Vector3(0.0, 0.022, 0.022), Vector3(PI * 0.5, 0, 0))]], w.mats["metal"], "Bezel")
	_merged(parent, [[_cyl(0.0055, 0.006, 8), _at(Vector3(0.022, -0.032, 0.023), Vector3(PI * 0.5, 0, 0))]], w.emissive(Color(1.0, 0.12, 0.05), 2.0), "Diode")
	# five-centimetre glass and its ring: only the casing and the red lamp read from further off
	for fine in ["Lens", "Bezel"]:
		(parent.get_node(fine) as MeshInstance3D).visibility_range_end = 8.0


func _item_visual(w: Node3D, it: CampaignInteractable) -> void:
	var holder := Node3D.new()
	holder.set_meta("no_batch", true)
	it.add_child(holder)
	match it.item_kind:
		"pickup_melee":
			if w.glbs.has("weapon_melee_crowbar"):
				var bar := (w.glbs["weapon_melee_crowbar"] as PackedScene).instantiate() as Node3D
				# Jammed claw-first between the bars, the shaft hanging out into the room
				bar.transform = Transform3D(Basis.from_euler(Vector3(0.0, PI * 0.5, -0.55)), Vector3(0.02, -0.06, 0.0))
				holder.add_child(bar)
		"pickup_ammo":
			if w.glbs.has("ammo_box"):
				var box_i := (w.glbs["ammo_box"] as PackedScene).instantiate() as Node3D
				box_i.position = Vector3(0.0, -0.11, 0.0)
				box_i.rotation.y = 0.4
				holder.add_child(box_i)
				w.compact(box_i)
		"pickup_part":
			# The winch's own crank wheel lying on the desk, resting on its hub and the near edge of its rim
			var spare := (w.glbs["prop_campaign_winch"] as PackedScene).instantiate() as Node3D
			var wheel := spare.find_child("Crank", true, false) as Node3D
			wheel.get_parent().remove_child(wheel)
			wheel.owner = null
			wheel.transform = Transform3D(Basis(Vector3.BACK, -0.1) * Basis(Vector3.RIGHT, -PI * 0.5),
					Vector3(0.0, 0.587 - it.position.y, 0.0))
			holder.add_child(wheel)
			spare.free()
		"lore":
			if it.hero != null:
				# Played on the turnkey's own deck, which stays where it is
				holder.queue_free()
				holder = null
				it.spec["toast"] = "TURNKEY'S TAPE RECOVERED"
			else:
				holder.position = Vector3(0.0, -0.045, 0.0)
				holder.rotation = Vector3(-1.38, 0.5, 0.0)
				_bodycam(w, holder)
		_:
			holder.queue_free()
			holder = null
	it.visual = holder
	it.hide_when_spent = holder != null
