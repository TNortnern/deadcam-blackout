extends ChapterDef
## Chapter 2: CELLBLOCK B (Sub-Level B4 up to B2). The military detention block under Fort Blackwood: service lift,
## intake desk, the two-tier cell row with its flooded side drain, the interrogation wing with its observation loop and
## fire cabinet, the guard control booth, the lockdown hall with a maintenance pipe round its flank, and the B2 lift.
##
## The rule of this chapter is that sound is the enemy. A Screamer is the block's living alarm, and every forced noise
## has a quiet answer: the drain beside the cells, the latch key for the cabinet, the sergeant's keys lifted with the
## light off, and the maintenance hatch instead of the bulkhead release.
##
## +X is east, -Z is north: the player arrives in the south, works north to the guard booth, then comes back south down
## the east side of the block to the lift.

## Dark olive field uniform for the booth sergeant (same recipe as Chapter 1's dead soldiers)
const FATIGUES := {"tint_mul": Color(0.9, 0.94, 0.68), "albedo_gamma": 0.86, "mud_strength": 0.14,
		"blood_stain_strength": 0.24, "wet_rain_strength": 0.0, "weave_strength": 1.15,
		"recloth": {"match": "zh_tactical_suit", "albedo": "res://assets/textures/torn_field_canvas.jpg",
				"normal": "res://assets/textures/torn_field_canvas_normal.jpg", "uv_scale": Vector2(2.5, 2.5),
				"tint": Color(0.286, 0.307, 0.192), "mud_strength": 0.06, "blood_stain_strength": 0.08}}

const STENCIL := "res://assets/textures/campaign_stencil_b4.png"
const BLOOD := "res://assets/textures/blood_decal.png"
const SPLAT := "res://assets/textures/blood_splat.png"
const CHALK_A := "res://assets/textures/ward_inscriptions_0.png"
const CHALK_B := "res://assets/textures/ward_inscriptions_1.png"
const GRAFFITI := "res://assets/textures/graffiti_decal.png"
const HOLES := "res://assets/textures/bullet_hole.png"

const SEATED := "SEATED"
const FLOOR := "FLOOR"
const STANDING := "STANDING"

const BEACON_RED := Color(1.0, 0.07, 0.03)
## The booth's armoury rack and the M870 standing in its second slot, in the rack's own space (its GLB scaled by
## RACK_SCALE): belly out, the barrel down in the rubber-lined notch, the magazine tube against the shut lock bar, the
## butt on the tray floor. Measured against both meshes (no interpenetration beyond 0.4 mm of rubber).
const RACK_SCALE := 1.15
const M870_IN_RACK := Transform3D(Basis(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(0.0, -1.0, 0.0)),
		Vector3(-0.115, 0.4918, 0.26378))
## Cells are 4 m of wall each; cell k spans z = CELL_FIRST - 4k .. CELL_FIRST - 4k + 4
const CELL_FIRST := -11.0
## Which cells have their bar door standing open (the ones with somebody who can get up, and the drain bypass)
const OPEN_EAST := [0, 1, 4, 5]
const OPEN_WEST := [0, 3, 4, 6]


func id() -> String:
	return "ch2_cellblock"


func number() -> int:
	return 2


func title() -> String:
	return "CHAPTER 2  ·  CELLBLOCK B"


func next_chapter() -> String:
	return "ch3_cold_storage"


func unit_stamp() -> String:
	return "CPL. REYES // UNIT-04"


func nav_path() -> String:
	return "res://assets/baked/campaign/nav_ch2.res"


func bounds() -> AABB:
	return AABB(Vector3(-10.5, -0.5, -54.5), Vector3(30.5, 3.4, 66.5))


## Every GLB is named by its full path so the export scan keeps it.
func glb_list() -> Array:
	var out: Array = []
	for path: String in [
			"res://assets/models/prop_gurney.glb",
			"res://assets/models/prop_control_console.glb",
			"res://assets/models/drawer_cabinet.glb",
			"res://assets/models/wooden_table.glb",
			"res://assets/models/wooden_chair.glb",
			"res://assets/models/folding_wooden_stool.glb",
			"res://assets/models/wheelchair.glb",
			"res://assets/models/hanging_industrial_lamp.glb",
			"res://assets/models/clipboard.glb",
			"res://assets/models/office_notepads.glb",
			"res://assets/models/binder_notebook.glb",
			"res://assets/models/vintage_lamp.glb",
			"res://assets/models/medical_box.glb",
			"res://assets/models/trashbag.glb",
			"res://assets/models/wooden_crate.glb",
			"res://assets/models/military_crate.glb",
			"res://assets/models/ammo_box.glb",
			"res://assets/models/weapon_melee_axe.glb",
			"res://assets/models/weapon_shotgun.glb",
			"res://assets/models/weapon_grenade_shock.glb",
			"res://assets/models/prop_campaign_shroud_seated.glb",
			"res://assets/models/prop_campaign_shroud_floor.glb",
			"res://assets/models/prop_campaign_shroud_heap.glb"]:
		out.append(path.get_file().get_basename())
	return out


func text_overrides() -> Dictionary:
	return {"load_assets_detail": "CELLBLOCK B", "load_build": "BUILDING CELLBLOCK B...",
			"load_warm_rooms": "INTAKE, CELLS, INTERROGATION & GUARD BOOTH",
			"prompt_lore": "[E] PLAY THE EVIDENCE TAPE", "toast_lore": "EVIDENCE TAPE RECOVERED"}


func environment() -> Dictionary:
	return {"ambient": Color(0.060, 0.050, 0.052), "ambient_compat": 0.092, "ambient_forward": 0.030,
			"fog_density": 0.012, "volumetric_density": 0.015, "fog_color": Color(0.010, 0.003, 0.003)}


func transit_card() -> Dictionary:
	return {"title": "CELLBLOCK B", "sub": "SERVICE LIFT  ·  DESCENDING"}


static func _box(x0: float, x1: float, z0: float, z1: float, y0 := -1.0, y1 := 4.0) -> AABB:
	return AABB(Vector3(x0, y0, z0), Vector3(x1 - x0, y1 - y0, z1 - z0))


# ---- layout ------------------------------------------------------------------------------------------------------------

func rooms() -> Array:
	return [
		{"id": "c2_lift_arrival", "zone": "Service Lift", "boxes": [_box(-1.8, 1.8, 7.85, 11.3)]},
		{"id": "c2_intake", "zone": "Detention Intake", "boxes": [_box(-6.3, 6.3, -4.15, 7.85)]},
		{"id": "c2_block_s", "zone": "Cellblock B", "boxes": [_box(-7.15, 7.15, -19.0, -4.15, -1.0, 5.5)]},
		{"id": "c2_block_n", "zone": "Cellblock B", "boxes": [_box(-7.15, 7.15, -35.85, -19.0, -1.0, 5.5)]},
		{"id": "c2_flood", "zone": "Flooded Side Drain", "boxes": [_box(-10.05, -7.15, -35.3, -7.2)]},
		{"id": "c2_interrog", "zone": "Interrogation Wing", "boxes": [_box(-8.3, 8.15, -54.05, -35.85)]},
		{"id": "c2_booth", "zone": "Guard Control", "boxes": [_box(8.15, 18.05, -54.05, -43.1)]},
		{"id": "c2_lockdown", "zone": "Lockdown Hall", "boxes": [_box(8.7, 15.75, -43.1, 1.15)]},
		{"id": "c2_pipe", "zone": "Maintenance Run", "boxes": [_box(15.75, 19.55, -43.1, -3.7)]},
		{"id": "c2_exit_lift", "zone": "B2 Cold Storage Lift", "boxes": [_box(9.7, 14.8, 1.15, 6.3)]},
	]


func portals() -> Array:
	return [
		{"a": "c2_lift_arrival", "b": "c2_intake", "box": _box(-1.1, 1.1, 7.7, 8.0, 0.0, 2.4), "door": "c2_d_arrive"},
		{"a": "c2_intake", "b": "c2_block_s", "box": _box(-1.25, 1.25, -4.3, -4.0, 0.0, 2.6), "door": "c2_d_block"},
		{"a": "c2_block_s", "b": "c2_block_n", "box": _box(0.25, 2.75, -19.15, -18.85, 0.0, 2.6), "door": "", "see_through": true},
		{"a": "c2_block_s", "b": "c2_flood", "box": _box(-7.3, -7.0, -10.0, -8.25, 0.0, 2.4), "door": ""},
		{"a": "c2_block_n", "b": "c2_flood", "box": _box(-7.3, -7.0, -34.0, -32.25, 0.0, 2.4), "door": ""},
		{"a": "c2_block_n", "b": "c2_interrog", "box": _box(-1.25, 1.25, -36.0, -35.7, 0.0, 2.6), "door": "c2_d_interrog"},
		{"a": "c2_interrog", "b": "c2_booth", "box": _box(8.0, 8.3, -49.75, -48.0, 0.0, 2.4), "door": "c2_d_booth"},
		{"a": "c2_booth", "b": "c2_lockdown", "box": _box(11.75, 14.25, -43.25, -42.95, 0.0, 2.7), "door": "c2_d_bulkhead"},
		{"a": "c2_booth", "b": "c2_lockdown", "box": _box(9.1, 10.4, -43.25, -42.95, 1.0, 2.3), "door": "", "see_through": true},
		{"a": "c2_booth", "b": "c2_pipe", "box": _box(16.0, 17.5, -43.25, -42.95, 0.0, 1.5), "door": "c2_d_hatch"},
		{"a": "c2_lockdown", "b": "c2_pipe", "box": _box(15.5, 16.0, -24.75, -23.25, 1.1, 1.7), "door": "", "see_through": true},
		{"a": "c2_lockdown", "b": "c2_pipe", "box": _box(15.5, 16.0, -5.75, -4.0, 0.0, 1.5), "door": ""},
		{"a": "c2_lockdown", "b": "c2_exit_lift", "box": _box(11.05, 13.45, 1.0, 1.3, 0.0, 2.6), "door": "c2_d_airlock"},
	]


func doors() -> Array:
	return [
		{"id": "c2_d_arrive", "room": "c2_intake", "type": "slide_pair", "pos": Vector3(0.0, 0.0, 7.85), "width": 2.2,
				"height": 2.4, "initial": 0.0},
		{"id": "c2_d_block", "room": "c2_intake", "type": "swing_pair", "pos": Vector3(0.0, 0.0, -4.15), "width": 2.5, "height": 2.6},
		{"id": "c2_d_interrog", "room": "c2_block_n", "type": "swing_pair", "pos": Vector3(0.0, 0.0, -35.85), "width": 2.5,
				"height": 2.6},
		{"id": "c2_d_booth", "room": "c2_interrog", "type": "swing", "pos": Vector3(8.15, 0.0, -49.75), "yaw": -PI * 0.5,
				"width": 1.75, "height": 2.4},
		{"id": "c2_d_bulkhead", "room": "c2_booth", "type": "slide_pair", "pos": Vector3(13.0, 0.0, -43.1), "width": 2.5,
				"height": 2.7},
		{"id": "c2_d_hatch", "room": "c2_booth", "type": "swing", "pos": Vector3(16.0, 0.0, -43.1), "width": 1.5, "height": 1.5},
		{"id": "c2_d_airlock", "room": "c2_lockdown", "type": "slide_pair", "pos": Vector3(12.25, 0.0, 1.15), "width": 2.4,
				"height": 2.6, "initial": 1.0},
	]


func items() -> Array:
	return [
		{"id": "c2_i_ammo_intake", "room": "c2_intake", "kind": "pickup_ammo", "rounds": 7, "pos": Vector3(1.35, 1.15, 1.85),
				"size": Vector3(0.35, 0.3, 0.45)},
		{"id": "c2_i_block_gate", "room": "c2_intake", "kind": "door", "door": "c2_d_block", "pos": Vector3(0.0, 1.2, -3.9),
				"size": Vector3(2.4, 2.3, 0.26), "label": "OPEN THE CELLBLOCK GATE", "noise": 4.0, "sound": "door", "open_time": 1.8},
		{"id": "c2_i_interrog_door", "room": "c2_block_n", "kind": "door", "door": "c2_d_interrog",
				"pos": Vector3(0.0, 1.2, -35.55), "size": Vector3(2.4, 2.3, 0.26), "label": "OPEN THE INTERROGATION WING",
				"noise": 5.0, "sound": "door", "open_time": 1.8},
		{"id": "c2_i_tape", "room": "c2_interrog", "kind": "lore", "line": "c2_tape_a", "pos": Vector3(-2.6, 0.82, -45.0),
				"size": Vector3(0.45, 0.3, 0.4)},
		{"id": "c2_i_ammo_interrog", "room": "c2_interrog", "kind": "pickup_ammo", "rounds": 7, "pos": Vector3(1.4, 0.86, -43.6),
				"size": Vector3(0.4, 0.3, 0.45)},
		{"id": "c2_i_latchkey", "room": "c2_interrog", "kind": "pickup_key", "sets_flag": "c2_cabinet_key",
				"pos": Vector3(4.55, 0.52, -40.25), "size": Vector3(0.34, 0.24, 0.34), "label": "TAKE THE CABINET LATCH KEY",
				"toast": "CABINET LATCH KEY"},
		{"id": "c2_i_case", "room": "c2_interrog", "kind": "glass_case", "pos": Vector3(7.78, 1.3, -43.5), "yaw": -PI * 0.5,
				"pane": Vector2(0.7, 0.9), "reveals": ["c2_i_axe"], "key_flag": "c2_cabinet_key",
				"key_label": "UNLOCK THE FIRE CABINET  (SILENT)", "label": "SMASH THE FIRE CABINET  (LOUD)"},
		{"id": "c2_i_axe", "room": "c2_interrog", "kind": "pickup_melee", "melee": "fire_axe", "keep_melee": "knife",
				"pos": Vector3(7.9, 1.3, -43.5), "size": Vector3(0.1, 0.75, 0.3), "label": "TAKE THE FIRE AXE", "noise": 2.0,
				"sound": "clank", "toast": "FIRE AXE ACQUIRED  ·  [I] TO SWAP MELEE"},
		{"id": "c2_i_booth_door", "room": "c2_interrog", "kind": "door", "door": "c2_d_booth", "pos": Vector3(7.9, 1.2, -48.875),
				"size": Vector3(0.3, 2.1, 1.6), "label": "EASE OPEN THE GUARD BOOTH", "noise": 2.0, "sound": "creak",
				"open_time": 2.2},
		{"id": "c2_i_keys", "room": "c2_booth", "kind": "pickpocket", "target": "c2_s_sergeant", "pos": Vector3(13.5, 0.2, -53.1),
				"size": Vector3(0.34, 0.34, 0.34), "sets_flag": "c2_booth_keys", "silent_if_light_off": true, "follow": true,
				"follow_offset": Vector3(0.22, 0.04, 0.1), "label": "LIFT THE BOOTH KEY RING", "toast": "BOOTH KEY RING TAKEN",
				"line": "c2_keys", "checkpoint": "cp_c2_gauntlet"},
		{"id": "c2_i_m870", "room": "c2_booth", "kind": "pickup_firearm", "weapon": "M870", "mag": 6, "reserve": 16,
				"requires_flag": "c2_booth_keys", "refusal": "RACK LOCKED  —  THE KEYS ARE ON THE SERGEANT",
				"pos": Vector3(17.62, 1.2, -48.0), "size": Vector3(0.25, 0.4, 1.15), "label": "TAKE THE M870 BREACHER",
				"noise": 2.0},
		{"id": "c2_i_shells", "room": "c2_booth", "kind": "pickup_ammo", "weapon": "M870", "rounds": 8,
				"pos": Vector3(17.5, 0.82, -46.8), "size": Vector3(0.35, 0.3, 0.45)},
		{"id": "c2_i_release", "room": "c2_booth", "kind": "door", "door": "c2_d_bulkhead", "requires_flag": "c2_booth_keys",
				"refusal": "RELEASE IS KEYED  —  NEEDS THE BOOTH KEY RING", "pos": Vector3(15.0, 1.3, -43.3),
				"size": Vector3(0.45, 0.5, 0.2), "label": "THROW THE B2 BULKHEAD RELEASE  (LOUD)", "noise": 3.0,
				"sound": "breaker", "open_time": 3.0},
		{"id": "c2_i_hatch", "room": "c2_booth", "kind": "door", "door": "c2_d_hatch", "requires_flag": "c2_booth_keys",
				"refusal": "MAINTENANCE HATCH LOCKED  —  THE BOOTH RING FITS", "pos": Vector3(16.75, 0.8, -43.35),
				"size": Vector3(1.4, 1.4, 0.18), "label": "UNLOCK THE MAINTENANCE HATCH  (QUIET)", "noise": 0.0,
				"sound": "clank", "open_time": 1.6, "line": "c2_pipe"},
		{"id": "c2_i_pipe_shock", "room": "c2_pipe", "kind": "pickup_throwable", "grenade": "shock", "count": 1,
				"pos": Vector3(18.9, 0.44, -24.0), "size": Vector3(0.4, 0.3, 0.4), "noise": 1.0},
		{"id": "c2_i_lift", "room": "c2_exit_lift", "kind": "button", "pos": Vector3(14.35, 1.32, 4.0),
				"size": Vector3(0.3, 0.45, 0.4), "label": "LIFT — SEAL THE AIRLOCK", "stand": _box(10.2, 14.3, 2.0, 5.8)},
	]


## Order matters: a loud noise wakes sleepers from the top of this list until six are up.
func sleepers() -> Array:
	var asylum := ZombieAI.Variant.ASYLUM_PATIENT
	var runner := ZombieAI.Variant.RUNNER
	var screamer := ZombieAI.Variant.SCREAMER
	return [
		# Cellblock B: the alarm stands in the middle of the north half, past the dividing wall
		{"id": "c2_s_screamer1", "variant": screamer, "pose": STANDING, "pos": Vector3(0.0, 0.0, -21.75), "yaw": 0.0,
				"shroud": false},
		{"id": "c2_s_cell1", "variant": asylum, "pose": SEATED, "pos": Vector3(6.65, 0.0, -9.0), "yaw": -PI * 0.5, "shroud": false},
		{"id": "c2_s_run1", "variant": runner, "pose": SEATED, "pos": Vector3(-6.65, 0.0, -21.0), "yaw": PI * 0.5, "shroud": false},
		{"id": "c2_s_e2", "variant": asylum, "pose": SEATED, "pos": Vector3(6.65, 0.0, -13.0), "yaw": -PI * 0.5, "shroud": true},
		{"id": "c2_s_e4", "variant": runner, "pose": SEATED, "pos": Vector3(6.65, 0.0, -25.0), "yaw": -PI * 0.5, "shroud": true},
		{"id": "c2_s_w4", "variant": asylum, "pose": FLOOR, "pos": Vector3(-5.6, 0.0, -25.0), "yaw": 0.0, "shroud": true,
				"shroud_style": "body_bag"},
		{"id": "c2_s_e5", "variant": asylum, "pose": SEATED, "pos": Vector3(6.65, 0.0, -29.0), "yaw": -PI * 0.5, "shroud": true},
		# Interrogation wing: runners in the corners of the observation loop
		{"id": "c2_s_run2", "variant": runner, "pose": SEATED, "pos": Vector3(7.6, 0.0, -39.8), "yaw": -PI * 0.5, "shroud": false},
		{"id": "c2_s_run3", "variant": runner, "pose": SEATED, "pos": Vector3(7.65, 0.0, -53.3), "yaw": -PI * 0.5, "shroud": true,
				"proximity": 1.2},
		# The booth sergeant, asleep against the back wall with the key ring on his belt
		{"id": "c2_s_sergeant", "variant": ZombieAI.Variant.TACTICAL_SOLDIER, "pose": SEATED, "pos": Vector3(13.25, 0.0, -53.35),
				"yaw": 0.0, "shroud": false, "proximity": 1.4, "hide": ["SkiGoggle"], "gear": FATIGUES},
		# Lockdown hall
		{"id": "c2_s_screamer2", "variant": screamer, "pose": STANDING, "pos": Vector3(12.25, 0.0, -18.0), "yaw": PI,
				"shroud": false},
		{"id": "c2_s_hall_run1", "variant": runner, "pose": SEATED, "pos": Vector3(15.15, 0.0, -30.0), "yaw": -PI * 0.5,
				"shroud": false},
		{"id": "c2_s_hall_run2", "variant": runner, "pose": SEATED, "pos": Vector3(9.35, 0.0, -24.0), "yaw": PI * 0.5,
				"shroud": false},
		{"id": "c2_s_hall_sh1", "variant": asylum, "pose": SEATED, "pos": Vector3(9.35, 0.0, -33.0), "yaw": PI * 0.5,
				"shroud": true},
		{"id": "c2_s_hall_sh2", "variant": runner, "pose": FLOOR, "pos": Vector3(10.2, 0.0, -11.5), "yaw": 0.0, "shroud": true},
	]


func corpses() -> Array:
	var asylum := ZombieAI.Variant.ASYLUM_PATIENT
	return [
		{"id": "c2_x_intake", "variant": asylum, "pose": FLOOR, "pos": Vector3(4.9, 0.0, -1.5), "yaw": 0.0, "shroud": true,
				"shroud_style": "body_bag"},
		{"id": "c2_x_e3", "variant": asylum, "pose": SEATED, "pos": Vector3(6.65, 0.0, -21.0), "yaw": -PI * 0.5, "shroud": true},
		{"id": "c2_x_w1", "variant": asylum, "pose": SEATED, "pos": Vector3(-6.65, 0.0, -13.0), "yaw": PI * 0.5, "shroud": true},
		{"id": "c2_x_w5", "variant": asylum, "pose": SEATED, "pos": Vector3(-6.65, 0.0, -29.0), "yaw": PI * 0.5, "shroud": true},
		{"id": "c2_x_e6", "variant": asylum, "pose": SEATED, "pos": Vector3(6.65, 0.0, -33.0), "yaw": -PI * 0.5, "shroud": true},
		{"id": "c2_x_bag1", "variant": asylum, "pose": FLOOR, "pos": Vector3(2.2, 0.0, -34.4), "yaw": PI * 0.5, "shroud": true,
				"shroud_style": "body_bag"},
		{"id": "c2_x_bag2", "variant": asylum, "pose": FLOOR, "pos": Vector3(2.25, 0.0, -33.2), "yaw": PI * 0.5, "shroud": true,
				"shroud_style": "body_bag"},
		{"id": "c2_x_drain", "variant": asylum, "pose": FLOOR, "pos": Vector3(-9.3, 0.0, -19.0), "yaw": 0.0, "shroud": true,
				"shroud_style": "body_bag"},
		{"id": "c2_x_lobby", "variant": asylum, "pose": FLOOR, "pos": Vector3(6.9, 0.0, -37.0), "yaw": PI * 0.5, "shroud": true},
		{"id": "c2_x_hall1", "variant": asylum, "pose": FLOOR, "pos": Vector3(9.7, 0.0, -41.0), "yaw": 0.0, "shroud": true,
				"shroud_style": "body_bag"},
		{"id": "c2_x_hall2", "variant": asylum, "pose": FLOOR, "pos": Vector3(14.6, 0.0, -6.8), "yaw": 0.0, "shroud": true,
				"shroud_style": "body_bag"},
	]


func triggers() -> Array:
	return [
		{"id": "c2_t_intake", "box": _box(-5.0, 5.0, 3.0, 6.8)},
		{"id": "c2_t_block", "box": _box(-3.0, 3.0, -7.5, -4.6), "checkpoint": "cp_c2_block"},
		{"id": "c2_t_screamer", "box": _box(-3.25, 3.25, -15.5, -13.0)},
		{"id": "c2_t_flood", "box": _box(-9.75, -7.3, -12.5, -7.5)},
		{"id": "c2_t_interrog", "box": _box(-2.0, 2.0, -38.5, -36.4), "checkpoint": "cp_c2_interrog"},
		{"id": "c2_t_cabinet", "box": _box(5.25, 8.0, -46.0, -40.5)},
		{"id": "c2_t_booth", "box": _box(8.3, 10.5, -50.5, -47.0), "checkpoint": "cp_c2_booth"},
		{"id": "c2_t_airlock", "box": _box(9.0, 15.5, -4.0, -0.5), "checkpoint": "cp_c2_airlock"},
	]


func checkpoints() -> Dictionary:
	return {
		"cp_c2_start": {"pos": Vector3(0.0, 0.05, 9.6), "yaw": 0.0, "label": "CELLBLOCK B LIFT"},
		"cp_c2_block": {"pos": Vector3(0.0, 0.05, -5.5), "yaw": 0.0, "label": "CELLBLOCK B"},
		"cp_c2_interrog": {"pos": Vector3(0.0, 0.05, -37.2), "yaw": 0.0, "label": "INTERROGATION WING"},
		"cp_c2_booth": {"pos": Vector3(9.2, 0.05, -48.9), "yaw": -PI * 0.5, "label": "GUARD CONTROL BOOTH"},
		"cp_c2_gauntlet": {"pos": Vector3(14.0, 0.05, -46.0), "yaw": PI, "label": "BOOTH KEYS TAKEN"},
		"cp_c2_airlock": {"pos": Vector3(12.25, 0.05, -1.5), "yaw": PI, "label": "B2 LIFT APPROACH"},
	}


func first_checkpoint() -> String:
	return "cp_c2_start"


func player_start() -> Dictionary:
	return {"pos": Vector3(0.0, 0.05, 9.8), "yaw": 0.0}


func title_view() -> Dictionary:
	return {"pos": Vector3(-1.3, 0.05, 6.0), "yaw": -0.2}


func cameras() -> Array:
	return [
		{"id": "c2_cam_intake", "pos": Vector3(-0.8, 1.56, 6.8), "yaw": -0.12, "pitch": -0.16},
		{"id": "c2_cam_block", "pos": Vector3(-1.2, 1.56, -5.4), "yaw": -0.10, "pitch": -0.04},
		{"id": "c2_cam_screamer", "pos": Vector3(1.5, 1.56, -17.0), "yaw": 0.31, "pitch": -0.08},
		{"id": "c2_cam_flood", "pos": Vector3(-8.5, 1.56, -9.6), "yaw": 0.0, "pitch": -0.18},
		{"id": "c2_cam_interrog", "pos": Vector3(-6.7, 1.56, -39.6), "yaw": -0.22, "pitch": -0.12},
		{"id": "c2_cam_booth", "pos": Vector3(9.4, 1.56, -47.5), "yaw": -0.58, "pitch": -0.20},
		{"id": "c2_cam_hall", "pos": Vector3(13.0, 1.56, -41.0), "yaw": 0.0, "pitch": -0.08},
		{"id": "c2_cam_airlock", "pos": Vector3(12.25, 1.56, -5.6), "yaw": PI, "pitch": -0.08},
	]


func golden_path() -> Array:
	var p := func(x: float, z: float, act := "") -> Dictionary: return {"pos": Vector3(x, 0.0, z), "act": act}
	return [
		p.call(0.0, 9.8), p.call(0.0, 6.0), p.call(0.0, 0.0), p.call(0.0, -3.4, "c2_i_block_gate"), p.call(0.0, -5.6),
		# the quiet way: through the first west cell into the drain, north, and out through the last cell
		p.call(-2.0, -9.1), p.call(-5.0, -9.1), p.call(-8.5, -9.1), p.call(-8.5, -20.0), p.call(-8.5, -33.1),
		p.call(-5.0, -33.1), p.call(-1.6, -33.4), p.call(0.0, -35.0, "c2_i_interrog_door"), p.call(0.0, -37.6),
		# the observation loop: interrogation room one (tape), room two (latch key), the fire cabinet
		p.call(-6.6, -38.1), p.call(-6.6, -45.0), p.call(-6.6, -52.1), p.call(-2.6, -52.1), p.call(-2.6, -47.8),
		p.call(-2.6, -45.9, "c2_i_tape"), p.call(-2.6, -52.1), p.call(2.6, -52.1), p.call(2.6, -46.0),
		p.call(3.9, -41.4, "c2_i_latchkey"), p.call(2.6, -46.0), p.call(2.6, -52.1), p.call(6.4, -52.1),
		p.call(6.4, -43.5, "c2_i_case"), p.call(6.9, -43.5, "c2_i_axe"), p.call(6.5, -48.9, "c2_i_booth_door"),
		# the booth
		p.call(9.8, -48.9), p.call(13.25, -51.7, "c2_i_keys"), p.call(16.4, -48.4, "c2_i_m870"),
		p.call(16.4, -46.8, "c2_i_shells"), p.call(15.0, -44.6, "c2_i_release"), p.call(13.0, -44.4),
		# the lockdown run
		p.call(13.0, -41.0), p.call(11.0, -30.0), p.call(13.8, -18.0), p.call(12.25, -4.0), p.call(12.25, 0.4),
		p.call(12.25, 3.6), p.call(13.6, 4.0, "c2_i_lift"),
	]


## The maintenance run behind the lockdown hall: crouch from the booth hatch to the valve chamber, stand there, crouch
## again to the hole that comes out beside the lift airlock.
func low_zones() -> Array:
	var north := _box(15.65, 17.85, -43.65, -25.65, -0.5, 2.0)
	return [
		{"under": north, "mouth": _box(15.65, 17.85, -44.8, -43.65, -0.5, 2.0)},
		{"under": north, "mouth": _box(15.65, 17.85, -25.65, -24.5, -0.5, 2.0)},
		{"under": _box(15.65, 17.85, -22.35, -5.75, -0.5, 2.0), "mouth": _box(15.65, 17.85, -23.5, -22.35, -0.5, 2.0)},
		{"under": _box(15.1, 17.85, -6.1, -3.7, -0.5, 2.0), "mouth": _box(14.0, 15.1, -5.75, -4.0, -0.5, 2.0)},
	]


func warmup_views() -> Array:
	var out := cameras()
	out.append_array([
		{"pos": Vector3(0.0, 1.56, 9.8), "yaw": 0.0, "pitch": -0.10},
		{"pos": Vector3(6.4, 1.56, -42.0), "yaw": -0.75, "pitch": -0.15},
		{"pos": Vector3(14.6, 1.56, -48.0), "yaw": -PI * 0.5, "pitch": -0.15},
		{"pos": Vector3(16.75, 0.94, -30.0), "yaw": PI, "pitch": -0.05},
	])
	return out


# ---- shared devices ----------------------------------------------------------------------------------------------------

func alarms() -> Array:
	return [
		{"id": "c2_a_block", "sources": ["c2_s_screamer1"],
				"wakes": ["c2_s_cell1", "c2_s_run1", "c2_s_e2", "c2_s_e4", "c2_s_w4", "c2_s_e5"], "radius": 26.0, "cap": 6,
				"stagger": 0.35, "once": true, "shriek_on_wake": true, "flag": "c2_alarmed", "line": "c2_alarm"},
		{"id": "c2_a_lockdown", "sources": ["c2_s_screamer2"],
				"wakes": ["c2_s_hall_run1", "c2_s_hall_run2", "c2_s_hall_sh1", "c2_s_hall_sh2"], "radius": 26.0, "cap": 6,
				"stagger": 0.45, "once": true, "shriek_on_wake": true, "flag": "c2_alarmed_hall"},
	]


## Each hangs from the underside of whatever is above it (its own lamp is 0.16 m lower).
func beacons() -> Array:
	var out: Array = []
	for b: Array in [
			["c2_b_intake", "c2_intake", Vector3(0.0, 3.0, 0.8), "rotate", 3.2, 5.2],
			["c2_b_block_s", "c2_block_s", Vector3(-3.0, 2.9, -12.0), "pulse", 2.8, 5.2],
			["c2_b_block_n", "c2_block_n", Vector3(3.0, 2.9, -26.0), "pulse", 3.4, 5.2],
			["c2_b_lobby", "c2_interrog", Vector3(0.0, 3.0, -37.6), "pulse", 3.0, 4.6],
			["c2_b_east", "c2_interrog", Vector3(6.6, 3.0, -44.8), "pulse", 3.6, 4.2],
			["c2_b_hall_n", "c2_lockdown", Vector3(12.25, 3.4, -31.0), "rotate", 2.6, 5.0],
			["c2_b_hall_s", "c2_lockdown", Vector3(12.25, 3.4, -11.5), "rotate", 2.2, 5.0]]:
		out.append({"id": b[0], "room": b[1], "pos": b[2], "color": BEACON_RED, "mode": b[3], "period": b[4],
				"energy_forward": 0.8, "energy_compat": 1.0, "range": b[5]})
	return out


# ---- story data --------------------------------------------------------------------------------------------------------

func finale_spec() -> Dictionary:
	return {"door": "c2_d_airlock", "line": "c2_halloran_end", "card_title": "CHAPTER 2 COMPLETE",
			"card_sub": "CELLBLOCK B  ·  SUB-LEVEL B3"}


func cold_open() -> Dictionary:
	return {"line": "c2_arrive", "black_seconds": 1.2, "fade_seconds": 2.6, "line_at": 0.8}


## The flooded drain is the one place water is heard, and seldom. The block itself breathes, drags and knocks.
func ambience() -> Array:
	return [
		{"pos": Vector3(0.0, 2.7, 2.0), "sound": "creak", "every": [11.0, 20.0], "db": -10.0},
		{"pos": Vector3(-8.5, 2.2, -22.0), "sound": "drip", "every": [10.0, 18.0], "db": -12.0},
		{"pos": Vector3(0.0, 4.2, -24.0), "sound": "groan", "every": [15.0, 26.0], "db": -15.0},
		{"pos": Vector3(4.5, 2.7, -13.0), "sound": "chain", "every": [13.0, 23.0], "db": -14.0},
		{"pos": Vector3(-1.5, 1.0, -27.0), "sound": "stalker_scrape", "every": [17.0, 31.0], "db": -11.0, "roam": 5.0},
		{"pos": Vector3(5.6, 0.9, -17.0), "sound": "breath", "every": [14.0, 26.0], "db": -16.0},
		{"pos": Vector3(-6.6, 2.7, -48.0), "sound": "vent", "every": [11.0, 20.0], "db": -13.0},
		{"pos": Vector3(0.0, 2.8, -45.0), "sound": "pipe_bang", "every": [19.0, 35.0], "db": -10.0, "roam": 5.0},
		{"pos": Vector3(10.0, 1.4, -44.0), "sound": "hum", "every": [9.0, 16.0], "db": -18.0},
		{"pos": Vector3(12.25, 3.2, -22.0), "sound": "creak", "every": [11.0, 20.0], "db": -11.0},
		{"pos": Vector3(16.75, 1.2, -33.0), "sound": "pipe_bang", "every": [17.0, 32.0], "db": -11.0, "roam": 6.0},
	]


# ---- scares ------------------------------------------------------------------------------------------------------------

## The quiet way round is no longer empty: a patient walks the flooded drain, end to end. In the beam it stops and
## stares; in the dark it keeps coming.
func stalkers() -> Array:
	return [{
		"id": "c2_prowler", "variant": ZombieAI.Variant.ASYLUM_PATIENT, "start_trigger": "c2_t_block",
		"waypoints": [Vector3(-8.5, 0.0, -10.6), Vector3(-8.5, 0.0, -15.5), Vector3(-8.5, 0.0, -21.5),
				Vector3(-8.5, 0.0, -27.0), Vector3(-8.5, 0.0, -31.6)],
		"speed_scale": 0.5, "alert_dist": 4.5, "back_dist": 8.0, "stare_break": 2.6, "dwell": [1.5, 4.5],
		"hp_scale": 0.8, "sound": "stalker_scrape", "sound_every": [9.0, 16.0], "sound_db": -5.0,
	}]


## The block gate slams behind the first steps in; a runner tears out of the interrogation room as the loop is walked;
## the wing door slams and the sleeper by the cabinet sits bolt upright the moment the axe is lifted; the sheeted one
## by the booth door comes through it behind whoever takes the keys; and at the airlock the last sheet in the hall
## gets up.
func ambushes() -> Array:
	var runner := ZombieAI.Variant.RUNNER
	return [
		{"id": "c2_gate_slam_a", "trigger": "c2_t_screamer", "slam_door": "c2_d_block", "trauma": 0.1},
		{"id": "c2_gate_slam_b", "trigger": "c2_t_flood", "slam_door": "c2_d_block", "trauma": 0.1},
		{"id": "c2_room_burst", "box": _box(-7.3, -4.6, -53.6, -50.7, -0.5, 2.5),
				"spawn": [{"variant": runner, "pos": Vector3(-2.3, 0.0, -47.4), "alt": Vector3(-6.4, 0.0, -40.8)}],
				"flicker": 0.45, "sound": "ambush_sting", "sound_db": 1.0, "trauma": 0.3, "grace": 1.3, "enrage": 2.5},
		{"id": "c2_axe_rear", "item": "c2_i_axe", "delay": 0.5, "slam_door": "c2_d_interrog", "wake": ["c2_s_run2"],
				"backup": [{"variant": runner, "pos": Vector3(-3.0, 0.0, -37.5), "alt": Vector3(3.0, 0.0, -52.0)}],
				"flicker": 0.4, "trauma": 0.25, "grace": 1.5},
		{"id": "c2_keys_rear", "item": "c2_i_keys", "delay": 1.2, "wake": ["c2_s_run3"],
				"backup": [{"variant": runner, "pos": Vector3(6.7, 0.0, -45.5), "alt": Vector3(3.0, 0.0, -52.0)}],
				"flicker": 0.4, "sound": "ambush_sting", "sound_at": Vector3(8.6, 1.4, -48.9), "sound_db": 0.0,
				"trauma": 0.25, "grace": 1.5, "enrage": 3.0},
		{"id": "c2_airlock_burst", "trigger": "c2_t_airlock", "delay": 0.6, "wake": ["c2_s_hall_sh2"],
				"flicker": 0.45, "sound": "ambush_sting", "sound_db": 1.0, "trauma": 0.3, "grace": 1.4, "enrage": 3.0},
	]


# ---- kit ---------------------------------------------------------------------------------------------------------------

## A fresh run that starts here (nothing carried over): sidearm, knife and the crowbar from Chapter 1.
func apply_starting_kit(player: Node) -> void:
	var p := player as PlayerBodycam
	p.heal_full(true)
	p.grenade_counts = {"frag": 0, "molotov": 0, "shock": 0}
	p.ammo_in_mag[0] = 11
	p.ammo_reserve[0] = 14
	p.acquire_melee_weapon("crowbar")
	p.select_melee_weapon("knife")
	p.set_flashlight_silent(false)


func apply_carried_kit(player: Node) -> void:
	var p := player as PlayerBodycam
	p.ammo_reserve[0] = maxi(int(p.ammo_reserve[0]), 14)


func warmup_weapons() -> Array:
	return [CampaignDirector.weapon_index("M870")]


# ---- story -------------------------------------------------------------------------------------------------------------

func on_chapter_start(director: Node, _carried: bool) -> void:
	(director as CampaignDirector).open_door("c2_d_arrive", 2.8)


func on_restore(director: Node) -> void:
	var d := director as CampaignDirector
	if not d.door_open("c2_d_arrive"):
		d.open_door("c2_d_arrive", 0.2)


func on_trigger(director: Node, trigger_id: String) -> void:
	var d := director as CampaignDirector
	match trigger_id:
		"c2_t_intake":
			d.say("c2_checkin")
		"c2_t_block":
			d.say("c2_block")
		"c2_t_screamer":
			if d.sleeper_dormant("c2_s_screamer1"):
				d.say("c2_screamer")
		"c2_t_flood":
			d.say("c2_flood")
		"c2_t_interrog":
			d.say("c2_interrog")
		"c2_t_cabinet":
			if not d.took("c2_i_axe") and not d.flag("c2_cabinet_key"):
				d.say("c2_cabinet")
		"c2_t_booth":
			if d.sleeper_dormant("c2_s_sergeant") and not d.took("c2_i_keys"):
				d.say("c2_sergeant")
		"c2_t_airlock":
			d.say("c2_airlock")


func on_item_used(director: Node, item_id: String) -> void:
	var d := director as CampaignDirector
	match item_id:
		"c2_i_tape":
			d.say("c2_tape_b")
			d.say("c2_tape_marlow")
		"c2_i_release":
			# The loud way out: the klaxon gets the whole hall up
			d.set_flag("c2_lockdown_open")
			d.play_sound("klaxon", Vector3(12.25, 3.0, -38.0), 2.0)
			d.say("c2_pa_lockdown", true)
			d.say("c2_run")
			for sid: String in ["c2_s_screamer2", "c2_s_hall_run1", "c2_s_hall_run2"]:
				d.wake(sid, "scripted", d.player_position())


func on_case_opened(director: Node, _item_id: String, how: String) -> void:
	if how == "broken":
		(director as CampaignDirector).say("c2_glass", true)


func on_sleeper_woke(director: Node, sleeper_id: String, _cause: String) -> void:
	var d := director as CampaignDirector
	if sleeper_id == "c2_s_sergeant" and not d.flag("c2_sergeant_up"):
		d.set_flag("c2_sergeant_up")
		d.say("c2_sarge_wakes", true)


func objective(director: Node) -> String:
	var d := director as CampaignDirector
	if d.finishing:
		return ""
	if d.flag("c2_lockdown_open") or d.door_open("c2_d_hatch"):
		return "REACH THE B2 COLD STORAGE LIFT"
	if d.flag("c2_booth_keys"):
		return "THROW THE BULKHEAD RELEASE, OR SLIP OUT THE HATCH"
	if d.door_open("c2_d_booth"):
		return "TAKE THE SERGEANT'S KEYS  ·  LIGHT OFF"
	if d.door_open("c2_d_interrog"):
		return "FIND THE GUARD CONTROL BOOTH"
	if d.door_open("c2_d_block"):
		return "CROSS CELLBLOCK B  ·  QUIETLY"
	return "REACH CELLBLOCK B"


# ---- geometry ----------------------------------------------------------------------------------------------------------

func build_steps(world: Node3D) -> Array:
	return [
		["DETENTION MATERIALS", _build_materials.bind(world)],
		["SERVICE LIFT", _build_arrival.bind(world)],
		["DETENTION INTAKE", _build_intake.bind(world)],
		["CELLBLOCK B", _build_cellblock.bind(world)],
		["SIDE DRAIN", _build_flood.bind(world)],
		["INTERROGATION WING", _build_interrog.bind(world)],
		["GUARD CONTROL", _build_booth.bind(world)],
		["LOCKDOWN HALL", _build_hall.bind(world)],
		["MAINTENANCE RUN", _build_pipe.bind(world)],
		["B2 LIFT AIRLOCK", _build_airlock.bind(world)],
		["DOORS AND FITTINGS", _build_fittings.bind(world)],
	]


func build(world: Node3D) -> void:
	for entry: Array in build_steps(world):
		(entry[1] as Callable).call()


## The detention block's own finishes, all from textures already in the game.
func _build_materials(w: Node3D) -> void:
	var concrete: ShaderMaterial = w._make_weathered("concrete_rubble", Color(0.42, 0.43, 0.42), 0.36, 1.0, 2.0, 0.9, 0.56,
			1.0, 0.40)
	concrete.set_meta(&"surface", "stone")
	w.mats["c2_concrete"] = concrete
	var peel: ShaderMaterial = w._make_weathered("plaster_peeling", Color(0.62, 0.65, 0.58), 0.30, 0.78, 2.05, 0.88, 0.46,
			1.35, 0.30)
	peel.set_meta(&"surface", "plaster")
	w.mats["c2_peel"] = peel
	var tile: StandardMaterial3D = w._make_pbr("tile_asylum", 0.66, 0.0, Color(0.46, 0.48, 0.45), Vector3(0.55, 0.55, 0.55),
			1.5, true)
	tile.set_meta(&"surface", "stone")
	w.mats["c2_tile"] = tile
	var canvas := StandardMaterial3D.new()
	canvas.albedo_texture = load("res://assets/textures/torn_field_canvas.jpg")
	canvas.normal_enabled = true
	canvas.normal_texture = load("res://assets/textures/torn_field_canvas_normal.jpg")
	canvas.albedo_color = Color(0.50, 0.50, 0.46)
	canvas.roughness = 0.94
	canvas.uv1_triplanar = true
	canvas.uv1_world_triplanar = true
	canvas.uv1_scale = Vector3(1.6, 1.6, 1.6)
	canvas.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	canvas.set_meta(&"surface", "wood")
	w.mats["c2_canvas"] = canvas
	var red := (w.mats["steel"] as StandardMaterial3D).duplicate() as StandardMaterial3D
	red.albedo_color = Color(1.0, 0.13, 0.09)
	red.set_meta(&"surface", "metal")
	w.mats["c2_red"] = red
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.55, 0.68, 0.70, 0.13)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic_specular = 0.8
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.set_meta(&"surface", "metal")
	w.mats["c2_glass"] = glass
	w.mats["c2_lamp_warm"] = w.emissive(Color(1.0, 0.66, 0.34), 1.6)
	w.mats["c2_lamp_red"] = w.emissive(Color(1.0, 0.10, 0.05), 1.5)
	w.mats["c2_lamp_cold"] = w.emissive(Color(0.74, 0.86, 1.0), 1.4)


## Wall running along x (thickness z0..z1). Openings: [x_from, x_to, head height, sill height (optional)].
func _wall_x(w: Node3D, g: Node3D, z0: float, z1: float, x_lo: float, x_hi: float, openings: Array, mat: Material,
		top := 3.4) -> void:
	var cuts := openings.duplicate()
	cuts.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	var at := x_lo
	for o: Array in cuts:
		var a := float(o[0])
		var b := float(o[1])
		var head := float(o[2])
		var sill := float(o[3]) if o.size() > 3 else 0.0
		if a > at + 0.001:
			w.slab(g, Vector3(at, -0.3, z0), Vector3(a, top, z1), mat)
		if sill > 0.0:
			w.slab(g, Vector3(a, -0.3, z0), Vector3(b, sill, z1), mat)
		w.slab(g, Vector3(a, head, z0), Vector3(b, top, z1), mat)
		at = b
	if x_hi > at + 0.001:
		w.slab(g, Vector3(at, -0.3, z0), Vector3(x_hi, top, z1), mat)


## The same running along z (thickness x0..x1). Openings: [z_from, z_to, head height, sill height (optional)].
func _wall_z(w: Node3D, g: Node3D, x0: float, x1: float, z_lo: float, z_hi: float, openings: Array, mat: Material,
		top := 3.4) -> void:
	var cuts := openings.duplicate()
	cuts.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	var at := z_lo
	for o: Array in cuts:
		var a := float(o[0])
		var b := float(o[1])
		var head := float(o[2])
		var sill := float(o[3]) if o.size() > 3 else 0.0
		if a > at + 0.001:
			w.slab(g, Vector3(x0, -0.3, at), Vector3(x1, top, a), mat)
		if sill > 0.0:
			w.slab(g, Vector3(x0, -0.3, a), Vector3(x1, sill, b), mat)
		w.slab(g, Vector3(x0, head, a), Vector3(x1, top, b), mat)
		at = b
	if z_hi > at + 0.001:
		w.slab(g, Vector3(x0, -0.3, at), Vector3(x1, top, z_hi), mat)


## Steel jambs and header round a doorway; `center` is the middle of the opening at floor level.
func _frame(w: Node3D, g: Node3D, center: Vector3, width: float, height: float, depth: float, along_z := false) -> void:
	for side: float in [-1.0, 1.0]:
		var off := Vector3(side * (width * 0.5 + 0.04), height * 0.5, 0.0)
		var size := Vector3(0.08, height, depth)
		if along_z:
			off = Vector3(0.0, height * 0.5, side * (width * 0.5 + 0.04))
			size = Vector3(depth, height, 0.08)
		w.box(g, center + off, size, w.mats["iron"])
	var head := Vector3(width + 0.16, 0.1, depth)
	if along_z:
		head = Vector3(depth, 0.1, width + 0.16)
	w.box(g, center + Vector3(0.0, height + 0.05, 0.0), head, w.mats["iron"])


## A caged bulkhead lamp screwed to a ceiling at `at`.
func _cage_lamp(w: Node3D, g: Node3D, at: Vector3, glow: Material) -> void:
	w.box(g, at + Vector3(0.0, -0.02, 0.0), Vector3(0.22, 0.04, 0.22), w.mats["iron"])
	w.rod(g, at + Vector3(0.0, -0.085, 0.0), 0.09, 0.045, glow)
	for k in 4:
		var angle := TAU * float(k) / 4.0 + PI * 0.25
		w.rod(g, at + Vector3(cos(angle) * 0.065, -0.09, sin(angle) * 0.065), 0.11, 0.005, w.mats["rust"])
	w.box(g, at + Vector3(0.0, -0.142, 0.0), Vector3(0.13, 0.006, 0.13), w.mats["rust"])


## A pipe along z, in lengths short enough to batch.
func _pipe_run(w: Node3D, g: Node3D, x: float, y: float, z0: float, z1: float, radius: float, mat: Material) -> void:
	var n := maxi(1, ceili((z1 - z0) / 3.9))
	var length := (z1 - z0) / float(n)
	for i in n:
		var zc := z0 + length * (float(i) + 0.5)
		w.rod(g, Vector3(x, y, zc), length, radius, mat, Vector3.BACK)
		w.rod(g, Vector3(x, y, zc), 0.07, radius * 1.4, w.mats["iron"], Vector3.BACK)


## A rail along z, in lengths short enough to batch.
func _rail(w: Node3D, g: Node3D, x: float, y: float, z0: float, z1: float) -> void:
	var n := maxi(1, ceili((z1 - z0) / 3.9))
	var length := (z1 - z0) / float(n)
	for i in n:
		w.box(g, Vector3(x, y, z0 + length * (float(i) + 0.5)), Vector3(0.05, 0.05, length), w.mats["metal"])


## A steel detention bunk running along x; `head` is the end the folded blanket lies at.
func _bunk(w: Node3D, g: Node3D, cx: float, cz: float, head: float) -> void:
	w.box(g, Vector3(cx, 0.45, cz), Vector3(1.9, 0.06, 0.7), w.mats["metal"])
	for dx: float in [-0.92, 0.92]:
		for dz: float in [-0.31, 0.31]:
			w.box(g, Vector3(cx + dx, 0.31, cz + dz), Vector3(0.05, 0.62, 0.05), w.mats["metal"])
		w.box(g, Vector3(cx + dx, 0.6, cz), Vector3(0.04, 0.04, 0.62), w.mats["metal"])
	w.box(g, Vector3(cx, 0.52, cz), Vector3(1.8, 0.08, 0.62), w.mats["c2_canvas"])
	w.box(g, Vector3(cx + head * 0.68, 0.595, cz), Vector3(0.34, 0.07, 0.48), w.mats["c2_canvas"], Vector3(0.0, 0.12, 0.0))
	w.collider(g, Vector3(cx, 0.31, cz), Vector3(1.9, 0.62, 0.7), "metal")


## An observation window: dirty glass in a steel frame, solid to bodies but not to sight.
func _window(w: Node3D, g: Node3D, center: Vector3, width: float, height: float, along_z := false) -> void:
	var pane_size := Vector3(width, height, 0.012)
	var col_size := Vector3(width, height, 0.08)
	if along_z:
		pane_size = Vector3(0.012, height, width)
		col_size = Vector3(0.08, height, width)
	var pane: MeshInstance3D = w.box(g, center, pane_size, w.mats["c2_glass"])
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side: float in [-1.0, 0.0, 1.0]:
		var off := Vector3(side * (width * 0.5 - 0.025), 0.0, 0.0)
		var size := Vector3(0.05, height, 0.27)
		if along_z:
			off = Vector3(0.0, 0.0, side * (width * 0.5 - 0.025))
			size = Vector3(0.27, height, 0.05)
		w.box(g, center + off, size, w.mats["iron"])
	for side2: float in [-1.0, 1.0]:
		var rail := Vector3(width, 0.05, 0.27)
		if along_z:
			rail = Vector3(0.27, 0.05, width)
		w.box(g, center + Vector3(0.0, side2 * (height * 0.5 - 0.025), 0.0), rail, w.mats["iron"])
	w.collider(g, center, col_size, "metal", true)


func _build_arrival(w: Node3D) -> void:
	var g: Node3D = w.room("c2_lift_arrival")
	var steel: Material = w.mats["steel"]
	w.slab(g, Vector3(-1.8, -0.3, 7.85), Vector3(1.8, 0.0, 11.3), w.mats["metal"])
	w.slab(g, Vector3(-1.8, 2.6, 7.85), Vector3(1.8, 3.0, 11.3), steel)
	w.slab(g, Vector3(-1.8, -0.3, 8.0), Vector3(-1.5, 2.6, 11.0), steel)
	w.slab(g, Vector3(1.5, -0.3, 8.0), Vector3(1.8, 2.6, 11.0), steel)
	w.slab(g, Vector3(-1.8, -0.3, 11.0), Vector3(1.8, 2.6, 11.3), steel)
	# handrails, kick plates and corner posts of the car
	w.rod(g, Vector3(0.0, 0.96, 10.93), 2.7, 0.024, w.mats["iron"], Vector3.RIGHT)
	w.box(g, Vector3(0.0, 0.1, 10.985), Vector3(2.95, 0.2, 0.024), w.mats["iron"])
	for sx: float in [-1.0, 1.0]:
		w.rod(g, Vector3(sx * 1.43, 0.96, 9.5), 2.6, 0.024, w.mats["iron"], Vector3.BACK)
		for pz: float in [8.5, 10.5]:
			w.rod(g, Vector3(sx * 1.465, 0.96, pz), 0.07, 0.014, w.mats["iron"], Vector3.RIGHT)
		w.box(g, Vector3(sx * 1.485, 0.1, 9.5), Vector3(0.024, 0.2, 2.9), w.mats["iron"])
		w.box(g, Vector3(sx * 1.47, 1.3, 10.96), Vector3(0.07, 2.6, 0.07), w.mats["iron"])
	for k in 9:
		w.box(g, Vector3(0.0, 0.004, 8.3 + 0.32 * float(k)), Vector3(2.8, 0.008, 0.04), w.mats["iron"])
	w.box(g, Vector3(1.475, 1.3, 8.5), Vector3(0.05, 0.42, 0.24), w.mats["iron"])
	for y: float in [1.2, 1.34, 1.44]:
		w.rod(g, Vector3(1.445, y, 8.5), 0.02, 0.022, w.mats["brass"], Vector3.RIGHT)
	_cage_lamp(w, g, Vector3(0.0, 2.6, 9.6), w.mats["c2_lamp_warm"])
	w.omni(g, Vector3(0.0, 2.45, 9.6), Color(1.0, 0.80, 0.56), 0.55, 0.8, 3.4)


func _build_intake(w: Node3D) -> void:
	var g: Node3D = w.room("c2_intake")
	var peel: Material = w.mats["c2_peel"]
	var concrete: Material = w.mats["c2_concrete"]
	w.slab(g, Vector3(-6.3, -0.3, -4.15), Vector3(6.3, 0.0, 7.85), w.mats["slabfloor"])
	w.slab(g, Vector3(-6.3, 3.0, -4.15), Vector3(6.3, 3.4, 7.85), concrete)
	w.slab(g, Vector3(-6.3, -0.3, -4.0), Vector3(-6.0, 3.0, 7.7), peel)
	w.slab(g, Vector3(6.0, -0.3, -4.0), Vector3(6.3, 3.0, 7.7), peel)
	_wall_x(w, g, 7.7, 8.0, -6.3, 6.3, [[-1.1, 1.1, 2.4]], peel, 3.4)
	# the cellblock's south wall, tall enough for its two tiers
	_wall_x(w, g, -4.3, -4.0, -7.3, 7.3, [[-1.25, 1.25, 2.6]], concrete, 5.0)
	_frame(w, g, Vector3(0.0, 0.0, 7.85), 2.2, 2.4, 0.36)
	_frame(w, g, Vector3(0.0, 0.0, -4.15), 2.5, 2.6, 0.36)
	# booking counter
	w.box(g, Vector3(2.5, 0.49, 1.85), Vector3(3.0, 0.98, 0.6), w.mats["steel"], Vector3.ZERO, true)
	w.box(g, Vector3(2.5, 1.015, 1.85), Vector3(3.14, 0.07, 0.74), w.mats["wood"], Vector3.ZERO, true)
	for px: float in [1.2, 2.5, 3.8]:
		w.box(g, Vector3(px, 0.5, 1.54), Vector3(0.06, 0.9, 0.02), w.mats["iron"])
	w.prop(g, "clipboard", Vector3(2.15, 1.05, 1.74), 0.4)
	w.prop(g, "office_notepads", Vector3(2.9, 1.05, 1.9), -0.15)
	w.prop(g, "binder_notebook", Vector3(3.45, 1.05, 1.76), -0.3)
	w.prop(g, "vintage_lamp", Vector3(3.85, 1.05, 2.0), 0.0)
	w.prop(g, "folding_wooden_stool", Vector3(3.0, 0.0, 2.7), 0.5)
	for pz: float in [1.8, 3.1]:
		w.prop(g, "drawer_cabinet", Vector3(-5.74, 0.0, pz), PI * 0.5, Vector3.ONE, Vector3(1.14, 1.88, 0.49))
	w.prop(g, "wheelchair", Vector3(-3.4, 0.0, -2.2), 0.8, Vector3.ONE, Vector3(0.82, 1.0, 0.95))
	w.prop(g, "trashbag", Vector3(5.6, 0.0, 6.9), 0.3)
	w.prop(g, "trashbag", Vector3(5.2, 0.0, 7.25), 2.1)
	# a bench bolted along the west wall for the prisoners waiting to be booked
	w.box(g, Vector3(-5.75, 0.45, -1.6), Vector3(0.42, 0.06, 2.2), w.mats["wood"])
	for pz2: float in [-2.55, -1.6, -0.65]:
		w.box(g, Vector3(-5.8, 0.21, pz2), Vector3(0.32, 0.42, 0.05), w.mats["iron"])
	w.collider(g, Vector3(-5.75, 0.3, -1.6), Vector3(0.45, 0.6, 2.2), "wood")
	_pipe_run(w, g, -5.86, 2.74, -4.0, 7.7, 0.07, w.mats["rust"])
	# somebody was dragged from the lift to the cellblock gate
	w.decal(g, Vector3(0.75, 0.0, 3.0), Vector3.UP, Vector2(0.62, 1.9), BLOOD, Color(0.8, 0.8, 0.8), 0.12)
	w.decal(g, Vector3(0.48, 0.0, 0.9), Vector3.UP, Vector2(0.5, 1.8), BLOOD, Color(0.76, 0.76, 0.76), -0.08)
	w.decal(g, Vector3(0.28, 0.0, -1.5), Vector3.UP, Vector2(0.56, 2.1), BLOOD, Color(0.8, 0.8, 0.8), 0.05)
	w.decal(g, Vector3(1.4, 0.0, 3.7), Vector3.UP, Vector2(0.95, 0.95), SPLAT, Color(0.72, 0.72, 0.72))
	w.decal(g, Vector3(5.999, 1.5, 3.4), Vector3.LEFT, Vector2(1.1, 1.1), SPLAT, Color(0.68, 0.68, 0.68))
	w.decal(g, Vector3(5.999, 1.55, -0.4), Vector3.LEFT, Vector2(0.22, 0.22), HOLES)
	w.decal(g, Vector3(5.999, 1.34, -0.8), Vector3.LEFT, Vector2(0.2, 0.2), HOLES)
	w.decal(g, Vector3(-3.4, 1.7, -3.999), Vector3.BACK, Vector2(1.8, 1.2), CHALK_A, Color(0.86, 0.84, 0.78, 0.9))


func _build_cellblock(w: Node3D) -> void:
	var gs: Node3D = w.room("c2_block_s")
	var gn: Node3D = w.room("c2_block_n")
	var concrete: Material = w.mats["c2_concrete"]
	var trim: Material = w.mats["metal"] # shares the rails' batches: fewer draws down the long room
	w.slab(gs, Vector3(-7.15, -0.3, -19.0), Vector3(7.15, 0.0, -4.15), w.mats["slabfloor"])
	w.slab(gn, Vector3(-7.15, -0.3, -35.85), Vector3(7.15, 0.0, -19.0), w.mats["slabfloor"])
	w.slab(gs, Vector3(-7.3, 4.6, -19.0), Vector3(7.3, 5.0, -4.3), concrete)
	w.slab(gn, Vector3(-7.3, 4.6, -35.7), Vector3(7.3, 5.0, -19.0), concrete)
	_wall_z(w, gs, -7.3, -7.0, -19.0, -4.3, [[-10.0, -8.25, 2.4]], concrete, 5.0)
	_wall_z(w, gn, -7.3, -7.0, -35.7, -19.0, [[-34.0, -32.25, 2.4]], concrete, 5.0)
	w.slab(gs, Vector3(7.0, -0.3, -19.0), Vector3(7.3, 5.0, -4.3), concrete)
	w.slab(gn, Vector3(7.0, -0.3, -35.7), Vector3(7.3, 5.0, -19.0), concrete)
	_wall_x(w, gn, -36.0, -35.7, -8.3, 8.3, [[-1.25, 1.25, 2.6]], concrete, 5.0)
	_frame(w, gn, Vector3(0.0, 0.0, -35.85), 2.5, 2.6, 0.36)
	# the dividing wall: the Screamer stands behind it
	_wall_x(w, gs, -19.15, -18.85, -7.0, 7.0, [[0.25, 2.75, 2.6]], concrete, 4.6)
	_frame(w, gs, Vector3(1.5, 0.0, -19.0), 2.5, 2.6, 0.36)
	for pz: float in [-7.0, -11.0, -15.0, -23.0, -27.0, -31.0, -35.0]:
		var group: Node3D = gs if pz > -19.0 else gn
		for side: float in [-1.0, 1.0]:
			w.slab(group, Vector3(minf(side * 3.25, side * 7.0), -0.3, pz - 0.1),
					Vector3(maxf(side * 3.25, side * 7.0), 2.9, pz + 0.1), concrete)
	# the side catwalks of the upper tier, which are also the cell ceilings
	for side2: float in [-1.0, 1.0]:
		var x0 := minf(side2 * 2.85, side2 * 7.0)
		var x1 := maxf(side2 * 2.85, side2 * 7.0)
		w.slab(gs, Vector3(x0, 2.9, -19.0), Vector3(x1, 3.1, -6.9), concrete)
		w.slab(gn, Vector3(x0, 2.9, -35.1), Vector3(x1, 3.1, -19.0), concrete)
		for y: float in [3.65, 4.2]:
			_rail(w, gs, side2 * 2.9, y, -18.85, -6.9)
			_rail(w, gn, side2 * 2.9, y, -35.1, -19.15)
		for k in 15:
			var pz2 := -7.0 - 2.0 * float(k)
			w.rod(gs if pz2 > -19.0 else gn, Vector3(side2 * 2.9, 3.66, pz2), 1.12, 0.022, w.mats["metal"])
	# fourteen cells
	for k2 in 7:
		var a := CELL_FIRST - 4.0 * float(k2)
		var b := a + 4.0
		var mid := a + 2.0
		var group2: Node3D = gs if a >= -19.0 else gn
		for side3: float in [-1.0, 1.0]:
			var front := side3 * 3.25
			var open_door: bool = k2 in (OPEN_EAST if side3 > 0.0 else OPEN_WEST)
			if open_door:
				w.bar_section(group2, a + 0.1, mid - 0.875, front, 2.9, true)
				w.bar_section(group2, mid + 0.875, b - 0.1, front, 2.9, true)
				for jz: float in [mid - 0.875, mid + 0.875]:
					w.box(group2, Vector3(front, 1.45, jz), Vector3(0.09, 2.9, 0.09), trim)
				w.box(group2, Vector3(front, 2.52, mid), Vector3(0.07, 0.08, 1.75), trim)
				for r in 12:
					w.rod(group2, Vector3(front, 2.72, mid - 0.8 + 0.145 * float(r)), 0.34, 0.017, w.mats["rust"])
			else:
				w.bar_section(group2, a + 0.1, b - 0.1, front, 2.9, true)
				w.box(group2, Vector3(front - side3 * 0.04, 1.18, mid + 0.7), Vector3(0.08, 0.24, 0.18), trim)
			_bunk(w, group2, side3 * 5.55, a + 0.47, side3)
			# the upper tier's doors
			w.box(group2, Vector3(side3 * 6.97, 3.75, mid), Vector3(0.06, 1.3, 1.0), trim)
			w.box(group2, Vector3(side3 * 6.93, 4.05, mid), Vector3(0.025, 0.16, 0.34), w.mats["rust"])
	_pipe_run(w, gs, -6.86, 4.4, -18.85, -4.3, 0.08, w.mats["rust"])
	_pipe_run(w, gn, 6.86, 4.4, -35.7, -19.15, 0.08, w.mats["rust"])
	# an abandoned gurney short of the dividing wall
	w.prop(gs, "prop_gurney", Vector3(-2.1, 0.0, -17.5), 0.12, Vector3.ONE, Vector3(1.96, 0.9, 0.75))
	w.prop(gs, "trashbag", Vector3(2.8, 0.0, -6.2), 1.1)
	w.prop(gn, "wooden_chair", Vector3(2.6, 0.0, -20.1), 2.4)
	# tallies, scratched warnings and what was left on the floor
	w.decal(gs, Vector3(6.999, 1.55, -17.0), Vector3.LEFT, Vector2(2.0, 1.33), CHALK_B, Color(0.86, 0.84, 0.78, 0.9))
	w.decal(gn, Vector3(-6.999, 1.6, -29.0), Vector3.RIGHT, Vector2(2.0, 1.33), CHALK_A, Color(0.86, 0.84, 0.78, 0.9))
	w.decal(gs, Vector3(-4.6, 1.7, -18.849), Vector3.BACK, Vector2(1.7, 1.13), GRAFFITI, Color(0.82, 0.80, 0.74, 0.85))
	w.decal(gs, Vector3(1.9, 0.0, -10.4), Vector3.UP, Vector2(1.2, 1.2), SPLAT, Color(0.7, 0.7, 0.7))
	w.decal(gs, Vector3(1.4, 0.0, -17.4), Vector3.UP, Vector2(0.7, 1.9), BLOOD, Color(0.76, 0.76, 0.76), -0.2)
	w.decal(gn, Vector3(-1.2, 0.0, -29.6), Vector3.UP, Vector2(1.4, 1.4), SPLAT, Color(0.68, 0.68, 0.68), 1.3)


func _build_flood(w: Node3D) -> void:
	var g: Node3D = w.room("c2_flood")
	var concrete: Material = w.mats["c2_concrete"]
	w.slab(g, Vector3(-10.05, -0.3, -35.3), Vector3(-7.15, 0.0, -7.2), w.mats["mud"])
	w.slab(g, Vector3(-10.05, 2.5, -35.3), Vector3(-7.15, 3.0, -7.2), concrete)
	w.slab(g, Vector3(-10.05, -0.3, -35.3), Vector3(-9.75, 2.5, -7.2), concrete)
	w.slab(g, Vector3(-9.75, -0.3, -7.5), Vector3(-7.3, 2.5, -7.2), concrete)
	w.slab(g, Vector3(-9.75, -0.3, -35.3), Vector3(-7.3, 2.5, -35.0), concrete)
	# standing water, in four sheets
	var length := 27.5 / 4.0
	for i in 4:
		var plane := PlaneMesh.new()
		plane.size = Vector2(2.45, length)
		var water := MeshInstance3D.new()
		water.mesh = plane
		water.material_override = w.mats["water"]
		water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		water.position = Vector3(-8.525, 0.03, -35.0 + length * (float(i) + 0.5))
		water.set_meta("no_batch", true)
		g.add_child(water)
	_pipe_run(w, g, -9.62, 2.12, -35.0, -7.5, 0.10, w.mats["rust"])
	_pipe_run(w, g, -9.68, 1.78, -35.0, -7.5, 0.045, w.mats["iron"])
	_pipe_run(w, g, -7.42, 2.34, -31.8, -10.4, 0.06, w.mats["rust"])
	for pz: float in [-12.0, -18.0, -24.0, -30.0]:
		w.box(g, Vector3(-9.72, 1.4, pz), Vector3(0.06, 2.2, 0.1), w.mats["iron"])
	w.prop(g, "trashbag", Vector3(-9.4, 0.0, -13.6), 0.7)
	w.prop(g, "trashbag", Vector3(-9.4, 0.0, -26.2), 2.6)
	w.decal(g, Vector3(-9.749, 1.35, -23.0), Vector3.RIGHT, Vector2(1.5, 1.0), CHALK_B, Color(0.8, 0.78, 0.72, 0.85))
	_cage_lamp(w, g, Vector3(-8.5, 2.5, -31.5), w.mats["c2_lamp_warm"])
	w.omni(g, Vector3(-8.5, 2.3, -31.5), Color(1.0, 0.55, 0.30), 0.35, 0.55, 2.8)


func _build_interrog(w: Node3D) -> void:
	var g: Node3D = w.room("c2_interrog")
	var peel: Material = w.mats["c2_peel"]
	var tile: Material = w.mats["c2_tile"]
	var concrete: Material = w.mats["c2_concrete"]
	w.slab(g, Vector3(-8.3, -0.3, -54.05), Vector3(8.15, 0.0, -35.85), tile)
	w.slab(g, Vector3(-8.3, 3.0, -54.05), Vector3(8.15, 3.4, -36.0), concrete)
	w.slab(g, Vector3(-8.3, -0.3, -53.75), Vector3(-8.0, 3.4, -36.0), peel)
	_wall_z(w, g, 8.0, 8.3, -53.75, -36.0, [[-49.75, -48.0, 2.4]], peel, 3.4)
	w.slab(g, Vector3(-8.3, -0.3, -54.05), Vector3(18.05, 3.4, -53.75), concrete)
	_frame(w, g, Vector3(8.15, 0.0, -48.875), 1.75, 2.4, 0.36, true)
	# the two glass-fronted rooms inside the observation loop
	_wall_x(w, g, -39.75, -39.5, -5.25, 5.25, [[-3.8, -1.4, 2.4, 0.9], [1.4, 3.8, 2.4, 0.9]], tile, 3.0)
	_wall_x(w, g, -50.5, -50.25, -5.25, 5.25, [[-3.5, -1.75, 2.4], [1.75, 3.5, 2.4]], tile, 3.0)
	_wall_z(w, g, -5.25, -5.0, -50.25, -39.75, [[-47.0, -43.0, 2.4, 0.9]], tile, 3.0)
	_wall_z(w, g, 5.0, 5.25, -50.25, -39.75, [[-47.0, -43.0, 2.4, 0.9]], tile, 3.0)
	w.slab(g, Vector3(-0.125, -0.3, -50.25), Vector3(0.125, 3.0, -39.75), tile)
	for sx: float in [-2.6, 2.6]:
		_window(w, g, Vector3(sx, 1.65, -39.625), 2.4, 1.5)
	for sx2: float in [-5.125, 5.125]:
		_window(w, g, Vector3(sx2, 1.65, -45.0), 4.0, 1.5, true)
	for dx: float in [-2.625, 2.625]:
		_frame(w, g, Vector3(dx, 0.0, -50.375), 1.75, 2.4, 0.3)
	# room one: where Reyes was questioned
	w.prop(g, "wooden_table", Vector3(-2.6, 0.0, -45.0), 0.0, Vector3(1.0, 1.36, 1.0), Vector3(1.8, 0.55, 0.66))
	w.prop(g, "wooden_chair", Vector3(-2.6, 0.0, -44.3), PI)
	w.prop(g, "wooden_chair", Vector3(-3.9, 0.14, -46.4), 0.9, Vector3.ONE, Vector3.ZERO, Vector3(0.0, 0.0, PI * 0.5))
	w.prop(g, "clipboard", Vector3(-2.05, 0.75, -44.9), -0.5)
	w.prop(g, "vintage_lamp", Vector3(-3.3, 0.75, -45.1), 0.0)
	# the evidence recorder on the table, its transport toward the officer's side; the reels turn while its tape plays
	w.hero_prop(g, "tape_deck", Vector3(-2.6, 0.7466, -45.02), PI, {"id": "c2_evidence_tape", "item": "c2_i_tape",
			"lines": ["c2_tape_b"]})
	w.prop(g, "prop_gurney", Vector3(-4.45, 0.0, -42.0), PI * 0.5, Vector3.ONE, Vector3(1.96, 0.9, 0.75))
	w.prop(g, "hanging_industrial_lamp", Vector3(-2.6, 3.0, -45.0), 0.0, Vector3(0.45, 0.45, 0.45))
	w.omni(g, Vector3(-2.6, 2.35, -45.0), Color(1.0, 0.86, 0.64), 0.6, 0.85, 3.4)
	w.decal(g, Vector3(-0.126, 1.6, -45.2), Vector3.LEFT, Vector2(2.4, 1.6), CHALK_A, Color(0.9, 0.88, 0.82, 0.92))
	w.decal(g, Vector3(-2.9, 0.0, -43.9), Vector3.UP, Vector2(0.9, 0.9), SPLAT, Color(0.7, 0.7, 0.7))
	# room two
	w.prop(g, "wooden_table", Vector3(1.4, 0.0, -43.6), PI * 0.5, Vector3(1.0, 1.36, 1.0), Vector3(1.8, 0.55, 0.66))
	w.prop(g, "wooden_chair", Vector3(2.1, 0.0, -43.2), -PI * 0.5)
	w.prop(g, "binder_notebook", Vector3(1.35, 0.75, -44.2), 1.3)
	w.prop(g, "office_notepads", Vector3(1.4, 0.75, -43.0), 1.7)
	w.prop(g, "folding_wooden_stool", Vector3(4.55, 0.0, -40.25), 0.2)
	w.prop(g, "drawer_cabinet", Vector3(0.38, 0.0, -48.4), PI * 0.5, Vector3.ONE, Vector3(1.14, 1.88, 0.49))
	w.decal(g, Vector3(0.126, 1.6, -42.4), Vector3.RIGHT, Vector2(2.2, 1.47), CHALK_B, Color(0.9, 0.88, 0.82, 0.92))
	# the loop round them
	w.prop(g, "drawer_cabinet", Vector3(-7.74, 0.0, -37.2), PI * 0.5, Vector3.ONE, Vector3(1.14, 1.88, 0.49))
	w.prop(g, "wheelchair", Vector3(-7.5, 0.0, -49.4), 0.15, Vector3.ONE, Vector3(0.82, 1.0, 0.95))
	_pipe_run(w, g, -7.86, 2.72, -53.75, -36.0, 0.07, w.mats["rust"])
	w.decal(g, Vector3(-7.999, 1.6, -43.5), Vector3.RIGHT, Vector2(1.8, 1.2), GRAFFITI, Color(0.82, 0.80, 0.74, 0.85))
	w.decal(g, Vector3(-6.7, 0.0, -42.0), Vector3.UP, Vector2(0.55, 2.0), BLOOD, Color(0.76, 0.76, 0.76), 0.1)
	w.decal(g, Vector3(3.8, 0.0, -52.4), Vector3.UP, Vector2(1.3, 1.3), SPLAT, Color(0.68, 0.68, 0.68), 0.7)
	w.decal(g, Vector3(-2.0, 1.5, -53.749), Vector3.BACK, Vector2(1.6, 1.07), CHALK_B, Color(0.86, 0.84, 0.78, 0.9))
	# the fire cabinet on the east wall: red case, hose reel, the axe on two clips behind the glass
	var red: Material = w.mats["c2_red"]
	w.box(g, Vector3(7.99, 1.3, -43.5), Vector3(0.02, 0.98, 0.82), red)
	for sy: float in [-0.47, 0.47]:
		w.box(g, Vector3(7.89, 1.3 + sy, -43.5), Vector3(0.22, 0.04, 0.82), red)
	for sz: float in [-0.39, 0.39]:
		w.box(g, Vector3(7.89, 1.3, -43.5 + sz), Vector3(0.22, 0.9, 0.04), red)
	for y: float in [1.1, 1.42]:
		w.box(g, Vector3(7.96, y, -43.5), Vector3(0.05, 0.025, 0.07), w.mats["brass"])
	var reel := TorusMesh.new()
	reel.inner_radius = 0.095
	reel.outer_radius = 0.139
	reel.rings = 20
	reel.ring_segments = 6
	_merged(g, [[reel, _at(Vector3(7.958, 1.08, -43.34), Vector3(0.0, 0.0, PI * 0.5))]], w.mats["c2_canvas"], "HoseReel")
	w.box(g, Vector3(7.985, 1.95, -43.5), Vector3(0.03, 0.14, 0.52), red)
	w.box(g, Vector3(7.968, 1.95, -43.5), Vector3(0.006, 0.035, 0.38), w.mats["brass"])


func _build_booth(w: Node3D) -> void:
	var g: Node3D = w.room("c2_booth")
	var peel: Material = w.mats["c2_peel"]
	var concrete: Material = w.mats["c2_concrete"]
	var iron: Material = w.mats["iron"]
	w.slab(g, Vector3(8.15, -0.3, -54.05), Vector3(18.05, 0.0, -43.1), w.mats["slabfloor"])
	w.slab(g, Vector3(8.3, 3.0, -53.75), Vector3(18.05, 3.4, -43.25), concrete)
	w.slab(g, Vector3(17.75, -0.3, -53.75), Vector3(18.05, 3.4, -43.25), peel)
	# the wall to the lockdown hall: watch window, bulkhead, maintenance hatch
	_wall_x(w, g, -43.25, -42.95, 8.15, 18.05, [[9.1, 10.4, 2.3, 1.0], [11.75, 14.25, 2.7], [16.0, 17.5, 1.5]], concrete, 3.8)
	_frame(w, g, Vector3(13.0, 0.0, -43.1), 2.5, 2.7, 0.36)
	_frame(w, g, Vector3(16.75, 0.0, -43.1), 1.5, 1.5, 0.36)
	_frame(w, g, Vector3(9.75, 0.99, -43.1), 1.3, 1.31, 0.36)
	for i in 5:
		w.rod(g, Vector3(9.32 + 0.215 * float(i), 1.65, -43.1), 1.3, 0.014, w.mats["rust"])
	w.collider(g, Vector3(9.75, 1.65, -43.1), Vector3(1.3, 1.3, 0.06), "metal", true)
	# the control desk under the window, its screen facing into the booth
	w.prop(g, "prop_control_console", Vector3(10.0, 0.0, -43.75), PI, Vector3.ONE, Vector3(1.73, 1.3, 0.87))
	w.omni(g, Vector3(10.0, 1.55, -44.4), Color(0.35, 0.80, 0.66), 0.3, 0.45, 1.7)
	w.prop(g, "folding_wooden_stool", Vector3(10.2, 0.0, -44.75), 0.3)
	w.prop(g, "wooden_table", Vector3(10.6, 0.0, -53.4), 0.0, Vector3(1.0, 1.36, 1.0), Vector3(1.8, 0.55, 0.66))
	w.prop(g, "wooden_chair", Vector3(10.4, 0.0, -52.75), PI + 0.4)
	w.prop(g, "vintage_lamp", Vector3(11.3, 0.75, -53.45), 0.0)
	# on the guard desk: the booth's medkit, left open, and the duty officer's radio with its dial still lit
	if w.hero_prop(g, "medkit", Vector3(9.98, 0.747, -53.43), 0.14, {"id": "c2_booth_medkit", "lid_deg": -100.0}) == null:
		w.prop(g, "medical_box", Vector3(9.95, 0.79, -53.45), 0.1)
	if w.hero_prop(g, "radio", Vector3(10.62, 0.747, -53.45), -0.1, {"id": "c2_guard_radio"}) == null:
		w.prop(g, "office_notepads", Vector3(10.5, 0.75, -53.4), 0.2)
	else:
		# the spread of notepads would run under both: one clipboard beside the radio instead
		w.prop(g, "clipboard", Vector3(10.99, 0.749, -53.36), 0.3)
	w.prop(g, "folding_wooden_stool", Vector3(12.35, 0.27, -53.1), 0.6, Vector3.ONE, Vector3.ZERO, Vector3(0.0, 0.0, PI * 0.5))
	w.prop(g, "drawer_cabinet", Vector3(17.5, 0.0, -52.0), -PI * 0.5, Vector3.ONE, Vector3(1.14, 1.88, 0.49))
	# the shotgun rack: a six-slot armoury rack on the east wall, its lock bar padlocked over the barrel notches. Built
	# 15 % over its authored size so the M870's barrel and magazine tube fit the pocket between notch and bar. The
	# tray's box stays inside the 0.5 m band the navigation bake keeps clear along the wall.
	var rack: Node3D = w.hero_prop(g, "gun_rack", Vector3(17.75, 0.0, -48.0), -PI * 0.5, {"id": "c2_shotgun_rack",
			"item": "c2_i_m870", "scale": RACK_SCALE, "collider": [[Vector3(0.0, 0.0875, 0.25), Vector3(1.518, 0.175, 0.5)]]})
	if rack == null:
		# the stand-in: two uprights, cradles under stock and barrel, a locking bar
		for rz: float in [-48.68, -47.32]:
			w.box(g, Vector3(17.72, 1.22, rz), Vector3(0.06, 1.2, 0.06), iron)
		for ry: float in [0.72, 1.66]:
			w.box(g, Vector3(17.72, ry, -48.0), Vector3(0.05, 0.07, 1.42), w.mats["steel"])
		w.box(g, Vector3(17.66, 1.075, -47.55), Vector3(0.18, 0.025, 0.05), iron)
		w.box(g, Vector3(17.66, 1.19, -48.46), Vector3(0.18, 0.025, 0.05), iron)
		w.box(g, Vector3(17.72, 1.19, -48.46), Vector3(0.05, 0.1, 0.05), iron)
	# shell shelf
	w.box(g, Vector3(17.55, 0.70, -46.8), Vector3(0.4, 0.04, 0.6), w.mats["steel"])
	for bz: float in [-47.05, -46.55]:
		w.box(g, Vector3(17.66, 0.63, bz), Vector3(0.18, 0.1, 0.03), iron)
	# the bulkhead release: keyed panel and its red mushroom button
	w.box(g, Vector3(15.0, 1.3, -43.28), Vector3(0.44, 0.52, 0.06), w.mats["steel"])
	for by: float in [1.06, 1.54]:
		w.box(g, Vector3(15.0, by, -43.318), Vector3(0.4, 0.025, 0.012), w.mats["brass"])
	w.rod(g, Vector3(15.0, 1.34, -43.33), 0.04, 0.05, iron, Vector3.BACK)
	w.rod(g, Vector3(15.0, 1.34, -43.37), 0.045, 0.07, w.mats["c2_red"], Vector3.BACK)
	w.rod(g, Vector3(15.0, 1.17, -43.32), 0.02, 0.02, w.mats["c2_lamp_red"], Vector3.BACK)
	# duty board and evidence of the last shift
	w.box(g, Vector3(8.33, 1.7, -46.0), Vector3(0.05, 0.9, 1.4), w.mats["wood"])
	w.decal(g, Vector3(8.357, 1.7, -46.0), Vector3.RIGHT, Vector2(1.25, 0.83), CHALK_B, Color(0.9, 0.9, 0.86, 0.9))
	w.decal(g, Vector3(13.4, 0.0, -52.7), Vector3.UP, Vector2(0.8, 0.8), SPLAT, Color(0.66, 0.66, 0.66), 0.4)
	w.prop(g, "trashbag", Vector3(8.7, 0.0, -53.3), 0.9)
	_cage_lamp(w, g, Vector3(13.0, 3.0, -48.6), w.mats["c2_lamp_red"])
	w.omni(g, Vector3(13.0, 2.8, -48.6), Color(1.0, 0.14, 0.08), 0.55, 0.8, 4.8)


func _build_hall(w: Node3D) -> void:
	var g: Node3D = w.room("c2_lockdown")
	var concrete: Material = w.mats["c2_concrete"]
	var iron: Material = w.mats["iron"]
	w.slab(g, Vector3(8.7, -0.3, -43.1), Vector3(15.75, 0.0, 1.15), w.mats["slabfloor"])
	w.slab(g, Vector3(8.7, 3.4, -42.95), Vector3(15.75, 3.8, 1.15), concrete)
	w.slab(g, Vector3(8.7, -0.3, -42.95), Vector3(9.0, 3.4, 1.0), concrete)
	# the east wall, shared with the maintenance run: its vent grate and the crawl-out beside the lift
	_wall_z(w, g, 15.5, 16.0, -42.95, 1.0, [[-24.75, -23.25, 1.7, 1.1], [-5.75, -4.0, 1.5]], concrete, 3.8)
	_wall_x(w, g, 1.0, 1.3, 8.7, 16.0, [[11.05, 13.45, 2.6]], concrete, 3.8)
	_frame(w, g, Vector3(12.25, 0.0, 1.15), 2.4, 2.6, 0.36)
	for i in 9:
		w.rod(g, Vector3(15.55, 1.4, -24.66 + 0.165 * float(i)), 0.6, 0.012, w.mats["rust"])
	w.box(g, Vector3(15.55, 1.4, -24.0), Vector3(0.03, 0.03, 1.5), iron)
	w.collider(g, Vector3(15.55, 1.4, -24.0), Vector3(0.06, 0.6, 1.5), "metal", true)
	_frame(w, g, Vector3(15.52, 0.0, -4.875), 1.75, 1.5, 0.08, true)
	# holding cages off the main run: cover that never closes the way
	for cage: Array in [[9.0, 10.4, -37.0], [9.0, 10.3, -20.0], [14.2, 15.5, -14.0], [14.3, 15.5, -36.0]]:
		var from := float(cage[0])
		var to := float(cage[1])
		var cz := float(cage[2])
		w.bar_section(g, from, to, cz, 2.6)
		var free_end := to if from < 9.5 else from
		w.box(g, Vector3(free_end, 1.7, cz), Vector3(0.09, 3.4, 0.09), iron)
	_bunk(w, g, 10.0, -36.45, -1.0)
	_bunk(w, g, 10.05, -14.5, -1.0)
	w.prop(g, "prop_gurney", Vector3(10.15, 0.0, -27.8), PI * 0.5, Vector3.ONE, Vector3(1.96, 0.9, 0.75))
	for stack: Vector3 in [Vector3(9.5, 0.0, -8.0), Vector3(15.0, 0.0, -37.6)]:
		w.prop(g, "wooden_crate", stack, 0.1)
		w.prop(g, "wooden_crate", stack + Vector3(0.03, 0.35, 0.02), -0.14)
		w.collider(g, stack + Vector3(0.0, 0.35, 0.0), Vector3(0.85, 0.7, 0.48), "wood")
	w.prop(g, "military_crate", Vector3(9.65, 0.0, -3.6), PI * 0.5)
	w.prop(g, "military_crate", Vector3(9.62, 0.19, -3.58), PI * 0.5 + 0.12)
	w.collider(g, Vector3(9.65, 0.31, -3.6), Vector3(0.66, 0.62, 1.18), "wood")
	w.prop(g, "wheelchair", Vector3(14.8, 0.0, -21.5), -0.9, Vector3.ONE, Vector3(0.82, 1.0, 0.95))
	w.prop(g, "trashbag", Vector3(9.4, 0.0, -17.2), 1.8)
	_pipe_run(w, g, 9.14, 3.12, -42.95, 1.0, 0.09, w.mats["rust"])
	_pipe_run(w, g, 15.38, 3.18, -42.95, 1.0, 0.06, iron)
	# ribs of the bulkhead bays
	for rz: float in [-34.0, -26.0, -17.0, -8.0]:
		w.box(g, Vector3(12.25, 3.34, rz), Vector3(6.5, 0.12, 0.22), w.mats["metal"])
		for rx: float in [9.05, 15.45]:
			w.box(g, Vector3(rx, 1.7, rz), Vector3(0.1, 3.4, 0.22), w.mats["metal"])
	w.decal(g, Vector3(9.001, 1.7, -29.5), Vector3.RIGHT, Vector2(2.0, 1.33), GRAFFITI, Color(0.84, 0.82, 0.76, 0.88))
	w.decal(g, Vector3(15.499, 1.65, -11.0), Vector3.LEFT, Vector2(1.9, 1.27), CHALK_A, Color(0.86, 0.84, 0.78, 0.9))
	w.decal(g, Vector3(12.8, 0.0, -34.5), Vector3.UP, Vector2(1.5, 1.5), SPLAT, Color(0.68, 0.68, 0.68), 0.2)
	w.decal(g, Vector3(11.4, 0.0, -20.5), Vector3.UP, Vector2(0.7, 2.2), BLOOD, Color(0.76, 0.76, 0.76), 0.5)
	w.decal(g, Vector3(13.0, 0.0, -7.2), Vector3.UP, Vector2(1.2, 1.2), SPLAT, Color(0.7, 0.7, 0.7), 2.0)
	w.decal(g, Vector3(9.001, 1.4, -12.6), Vector3.RIGHT, Vector2(0.22, 0.22), HOLES)
	w.decal(g, Vector3(9.001, 1.62, -12.2), Vector3.RIGHT, Vector2(0.2, 0.2), HOLES)
	# the caged lamp over the airlock approach, on its drop tube
	w.rod(g, Vector3(12.25, 3.15, 0.2), 0.5, 0.018, iron)
	_cage_lamp(w, g, Vector3(12.25, 2.9, 0.2), w.mats["c2_lamp_cold"])
	w.omni(g, Vector3(12.25, 2.7, 0.2), Color(0.75, 0.85, 1.0), 0.45, 0.7, 2.8)


func _build_pipe(w: Node3D) -> void:
	var g: Node3D = w.room("c2_pipe")
	var concrete: Material = w.mats["c2_concrete"]
	var iron: Material = w.mats["iron"]
	var rust: Material = w.mats["rust"]
	w.slab(g, Vector3(15.75, -0.3, -43.1), Vector3(17.8, 0.0, -3.7), w.mats["slabfloor"])
	w.slab(g, Vector3(17.8, -0.3, -26.3), Vector3(19.55, 0.0, -21.7), w.mats["slabfloor"])
	# the low lid, broken by the valve chamber where a person can stand
	w.slab(g, Vector3(16.0, 1.5, -42.95), Vector3(17.5, 3.0, -26.0), concrete)
	w.slab(g, Vector3(16.0, 1.5, -22.0), Vector3(17.5, 3.0, -4.0), concrete)
	w.slab(g, Vector3(16.0, 2.6, -26.0), Vector3(19.25, 3.0, -22.0), concrete)
	w.slab(g, Vector3(17.5, -0.3, -42.95), Vector3(17.8, 3.0, -26.0), concrete)
	w.slab(g, Vector3(17.5, -0.3, -22.0), Vector3(17.8, 3.0, -4.0), concrete)
	w.slab(g, Vector3(16.0, -0.3, -4.0), Vector3(17.8, 3.0, -3.7), concrete)
	w.slab(g, Vector3(19.25, -0.3, -26.3), Vector3(19.55, 3.0, -21.7), concrete)
	w.slab(g, Vector3(17.8, -0.3, -26.3), Vector3(19.25, 3.0, -26.0), concrete)
	w.slab(g, Vector3(17.8, -0.3, -22.0), Vector3(19.25, 3.0, -21.7), concrete)
	for run: Array in [[-42.95, -26.0], [-22.0, -4.0]]:
		_pipe_run(w, g, 17.40, 1.16, float(run[0]), float(run[1]), 0.08, rust)
		_pipe_run(w, g, 17.43, 0.82, float(run[0]), float(run[1]), 0.045, iron)
		_pipe_run(w, g, 17.41, 0.18, float(run[0]), float(run[1]), 0.06, rust)
	for pz: float in [-39.0, -34.0, -29.0, -18.0, -13.0, -8.0]:
		w.box(g, Vector3(17.47, 0.75, pz), Vector3(0.05, 1.5, 0.08), iron)
	# valve wheels on the chamber wall
	var wheel := TorusMesh.new()
	wheel.inner_radius = 0.14
	wheel.outer_radius = 0.175
	wheel.rings = 20
	wheel.ring_segments = 6
	var parts: Array = []
	for wz: float in [-25.2, -22.8]:
		var turn := Vector3(0.0, 0.0, PI * 0.5)
		parts.append([wheel, _at(Vector3(19.12, 1.2, wz), turn)])
		parts.append([_cyl(0.022, 0.14, 8), _at(Vector3(19.18, 1.2, wz), turn)])
		for k in 3:
			parts.append([_bm(Vector3(0.016, 0.30, 0.016)), _at(Vector3(19.12, 1.2, wz), Vector3(PI * float(k) / 3.0, 0.0, 0.0))])
	_merged(g, parts, rust, "Valves")
	for wz2: float in [-25.2, -22.8]:
		w.rod(g, Vector3(19.19, 1.3, wz2), 2.6, 0.07, rust)
	w.prop(g, "wooden_crate", Vector3(18.9, 0.0, -24.0), PI * 0.5)
	w.decal(g, Vector3(18.4, 1.45, -25.999), Vector3.BACK, Vector2(1.3, 0.87), CHALK_B, Color(0.84, 0.82, 0.76, 0.9))
	_cage_lamp(w, g, Vector3(18.4, 2.6, -24.0), w.mats["c2_lamp_warm"])
	w.omni(g, Vector3(18.4, 2.4, -24.0), Color(1.0, 0.70, 0.36), 0.45, 0.65, 3.0)


func _build_airlock(w: Node3D) -> void:
	var g: Node3D = w.room("c2_exit_lift")
	var concrete: Material = w.mats["c2_concrete"]
	var iron: Material = w.mats["iron"]
	var steel: Material = w.mats["steel"]
	w.slab(g, Vector3(9.7, -0.3, 1.15), Vector3(14.8, 0.0, 6.3), w.mats["metal"])
	w.slab(g, Vector3(9.7, 3.0, 1.15), Vector3(14.8, 3.4, 6.3), concrete)
	w.slab(g, Vector3(9.7, -0.3, 1.3), Vector3(10.0, 3.0, 6.0), concrete)
	w.slab(g, Vector3(14.5, -0.3, 1.3), Vector3(14.8, 3.0, 6.0), concrete)
	w.slab(g, Vector3(9.7, -0.3, 6.0), Vector3(14.8, 3.0, 6.3), concrete)
	# the shut doors of the cold storage lift
	for sx: float in [11.695, 12.805]:
		w.box(g, Vector3(sx, 1.2, 5.975), Vector3(1.1, 2.4, 0.05), steel)
		for y: float in [0.66, 1.74]:
			w.box(g, Vector3(sx, y, 5.94), Vector3(0.84, 0.9, 0.02), steel)
	w.box(g, Vector3(12.25, 1.2, 5.96), Vector3(0.03, 2.4, 0.04), iron)
	_frame(w, g, Vector3(12.25, 0.0, 5.96), 2.22, 2.4, 0.08)
	for rx: float in [10.07, 14.43]:
		w.rod(g, Vector3(rx, 0.96, 2.7), 2.4, 0.024, iron, Vector3.BACK)
		for pz: float in [1.7, 3.3]:
			w.rod(g, Vector3(rx + (-0.035 if rx < 12.0 else 0.035), 0.96, pz), 0.07, 0.014, iron, Vector3.RIGHT)
	for k in 12:
		w.box(g, Vector3(12.25, 0.004, 1.55 + 0.38 * float(k)), Vector3(4.4, 0.008, 0.04), iron)
	# call panel
	w.box(g, Vector3(14.48, 1.32, 4.0), Vector3(0.04, 0.42, 0.3), steel)
	w.rod(g, Vector3(14.45, 1.32, 4.0), 0.03, 0.045, w.mats["brass"], Vector3.RIGHT)
	w.rod(g, Vector3(14.455, 1.46, 4.0), 0.02, 0.018, w.mats["c2_lamp_cold"], Vector3.RIGHT)
	_cage_lamp(w, g, Vector3(12.25, 3.0, 3.6), w.mats["c2_lamp_cold"])
	w.omni(g, Vector3(12.25, 2.85, 3.6), Color(0.80, 0.90, 1.0), 0.6, 0.9, 4.4)


# ---- doors, interactables and item visuals -----------------------------------------------------------------------------

## Merged mesh from [[Mesh, Transform3D], ...] under one material.
func _merged(parent: Node3D, parts: Array, mat: Material, node_name := "Merged") -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Array in parts:
		st.append_from(part[0], 0, part[1])
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = st.commit()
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


## A riveted steel cell door leaf, hinged at x = 0 and reaching toward +x, with a pull handle on both faces.
func _steel_leaf(w: Node3D, width: float, height: float) -> Node3D:
	var leaf := Node3D.new()
	leaf.set_meta("no_batch", true)
	var plate: Array = [[_bm(Vector3(width - 0.01, height - 0.01, 0.07)), _at(Vector3(width * 0.5, height * 0.5, 0.0))]]
	for face: float in [-0.042, 0.042]:
		for y: float in [height * 0.28, height * 0.73]:
			plate.append([_bm(Vector3(width - 0.2, height * 0.34, 0.016)), _at(Vector3(width * 0.5, y, face))])
	_merged(leaf, plate, w.mats["steel"], "Plate")
	var iron: Array = []
	for y2: float in [0.08, height * 0.505, height - 0.08]:
		for face2: float in [-0.045, 0.045]:
			iron.append([_bm(Vector3(width - 0.04, 0.09, 0.018)), _at(Vector3(width * 0.5, y2, face2))])
			for i in 6:
				iron.append([_cyl(0.015, 0.016, 8), _at(Vector3(0.08 + (width - 0.16) * float(i) / 5.0, y2, face2 * 1.3),
						Vector3(PI * 0.5, 0.0, 0.0))])
	for y3: float in [0.25, height - 0.25]:
		iron.append([_cyl(0.028, 0.18, 10), _at(Vector3(0.015, y3, 0.0))])
	for face3: float in [-0.095, 0.095]:
		iron.append([_cyl(0.016, 0.26, 8), _at(Vector3(width - 0.14, height * 0.42, face3))])
		for dy: float in [-0.11, 0.11]:
			iron.append([_cyl(0.011, 0.065, 6), _at(Vector3(width - 0.14, height * 0.42 + dy, face3 * 0.67),
					Vector3(PI * 0.5, 0.0, 0.0))])
	_merged(leaf, iron, w.mats["iron"], "Ironwork")
	return leaf


func _door_swing_pair(w: Node3D, d: CampaignDoor, width: float, height: float) -> void:
	var half := width * 0.5
	var left := _steel_leaf(w, half - 0.004, height - 0.015)
	left.position = Vector3(-half, 0.0, 0.0)
	d.add_child(left)
	d.add_leaf(left, Transform3D(Basis(Vector3.UP, 1.62), left.position))
	var right := _steel_leaf(w, half - 0.004, height - 0.015)
	right.position = Vector3(half, 0.0, 0.0)
	right.rotation.y = PI
	d.add_child(right)
	d.add_leaf(right, Transform3D(Basis(Vector3.UP, PI - 1.62), right.position))
	d.add_blocker(Vector3(0.0, height * 0.5, 0.0), Vector3(width, height, 0.1), "metal")


## One leaf hinged at the door's origin; `swing` is the open angle.
func _door_single(w: Node3D, d: CampaignDoor, width: float, height: float, swing: float) -> Node3D:
	var leaf := _steel_leaf(w, width - 0.01, height - 0.015)
	d.add_child(leaf)
	d.add_leaf(leaf, Transform3D(Basis(Vector3.UP, swing), Vector3.ZERO))
	d.add_blocker(Vector3(width * 0.5, height * 0.5, 0.0), Vector3(width, height, 0.1), "metal")
	return leaf


## The hand wheel on the booth side of the maintenance hatch.
func _hatch_wheel(w: Node3D, leaf: Node3D, at: Vector3) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = 0.13
	ring.outer_radius = 0.162
	ring.rings = 20
	ring.ring_segments = 6
	var flat := Vector3(PI * 0.5, 0.0, 0.0)
	var parts: Array = [[ring, _at(at + Vector3(0.0, 0.0, -0.06), flat)],
			[_cyl(0.024, 0.09, 8), _at(at + Vector3(0.0, 0.0, -0.025), flat)]]
	for k in 3:
		parts.append([_bm(Vector3(0.016, 0.28, 0.016)), _at(at + Vector3(0.0, 0.0, -0.06), Vector3(0.0, 0.0, PI * float(k) / 3.0))])
	_merged(leaf, parts, w.mats["rust"], "HandWheel")


func _build_fittings(w: Node3D) -> void:
	for spec: Dictionary in doors():
		var d: CampaignDoor = w.make_door(str(spec["room"]), spec)
		d.set_meta(&"initial", float(spec.get("initial", 0.0)))
		var width := float(spec["width"])
		var height := float(spec["height"])
		match str(spec["id"]):
			"c2_d_arrive":
				w.add_lift_leaves(d, width, height)
				# the level they came up from, stencilled on the arrival doors (the first leaf built is the west one)
				for child in d.get_children():
					var leaf := child as Node3D
					if leaf != null and not leaf is StaticBody3D:
						w.decal(leaf, Vector3(-0.55, 1.72, 0.047), Vector3.BACK, Vector2(0.72, 0.36), STENCIL, Color.WHITE, 0.0, 0.62)
						break
			"c2_d_bulkhead", "c2_d_airlock":
				w.add_lift_leaves(d, width, height)
			"c2_d_block", "c2_d_interrog":
				_door_swing_pair(w, d, width, height)
			"c2_d_booth":
				_door_single(w, d, width, height, 1.55)
			"c2_d_hatch":
				var hatch := _door_single(w, d, width, height, -1.55)
				_hatch_wheel(w, hatch, Vector3(width * 0.5, height * 0.62, -0.05))
		d.set_fraction(float(spec.get("initial", 0.0)))
	for spec2: Dictionary in items():
		var it: CampaignInteractable = w.make_item(str(spec2["room"]), spec2)
		_item_visual(w, it)


## A key: a bow, a shank and two teeth, lying flat and pointing along +z.
func _key_parts(at: Vector3, yaw: float) -> Array:
	var bow := TorusMesh.new()
	bow.inner_radius = 0.010
	bow.outer_radius = 0.019
	bow.rings = 12
	bow.ring_segments = 6
	var turn := Basis(Vector3.UP, yaw)
	var out: Array = []
	for part: Array in [[bow, Vector3.ZERO], [_bm(Vector3(0.008, 0.006, 0.065)), Vector3(0.0, 0.0, 0.048)],
			[_bm(Vector3(0.016, 0.005, 0.008)), Vector3(0.01, 0.0, 0.074)],
			[_bm(Vector3(0.012, 0.005, 0.007)), Vector3(0.008, 0.0, 0.060)]]:
		var local: Vector3 = part[1]
		out.append([part[0], Transform3D(turn, at + turn * local)])
	return out


func _item_visual(w: Node3D, it: CampaignInteractable) -> void:
	if not it.item_kind in ["pickup_ammo", "pickup_melee", "pickup_firearm", "pickup_throwable", "pickup_key",
			"pickpocket", "lore"]:
		return
	var holder := Node3D.new()
	holder.set_meta("no_batch", true)
	it.add_child(holder)
	match it.item_kind:
		"pickup_ammo":
			if w.glbs.has("ammo_box"):
				var crate := (w.glbs["ammo_box"] as PackedScene).instantiate() as Node3D
				crate.position = Vector3(0.0, -0.1, 0.0)
				crate.rotation.y = 0.4
				holder.add_child(crate)
				w.compact(crate)
		"pickup_melee":
			if w.glbs.has("weapon_melee_axe"):
				var axe := (w.glbs["weapon_melee_axe"] as PackedScene).instantiate() as Node3D
				axe.position = Vector3(0.0, -0.14, 0.0)
				holder.add_child(axe)
		"pickup_firearm":
			# The breacher, without the first-person arms: stood in the armoury rack behind its lock bar, or lying
			# on the stand-in's cradles
			if w.glbs.has("weapon_shotgun"):
				var gun := (w.glbs["weapon_shotgun"] as PackedScene).instantiate() as Node3D
				var arms := gun.find_child("ShotgunArms", true, false)
				if arms != null:
					arms.get_parent().remove_child(arms)
					arms.free()
				holder.add_child(gun)
				var rack := it.hero as Node3D
				if rack != null and is_instance_valid(rack) and str(rack.get("kind")) == "gun_rack":
					var stand := rack.global_transform * M870_IN_RACK
					it.set_box(stand * Vector3(0.0, -0.06, -0.17), Vector3(0.26, 1.1, 0.2))
					holder.global_transform = stand
					# gone once the padlock is off and the bar is up
					it.hide_delay = 0.35
				else:
					gun.position = Vector3(0.0, 0.064, 0.165)
		"pickup_throwable":
			if w.glbs.has("weapon_grenade_shock"):
				var grenade := (w.glbs["weapon_grenade_shock"] as PackedScene).instantiate() as Node3D
				grenade.position = Vector3(0.0, -0.05, 0.0)
				grenade.rotation.y = 0.6
				holder.add_child(grenade)
		"pickup_key":
			# one brass latch key on the stool, with its paper tag
			holder.position = Vector3(0.0, -0.075, 0.0)
			_merged(holder, _key_parts(Vector3(0.0, 0.0, -0.03), 0.5), w.mats["brass"], "LatchKey")
			_merged(holder, [[_bm(Vector3(0.05, 0.003, 0.032)), _at(Vector3(-0.045, -0.001, -0.052), Vector3(0.0, 0.7, 0.0))]],
					w.mats["c2_red"], "Tag")
		"pickpocket":
			# the ring and its three keys, riding the sergeant's belt
			var ring := TorusMesh.new()
			ring.inner_radius = 0.030
			ring.outer_radius = 0.038
			ring.rings = 16
			ring.ring_segments = 6
			var parts: Array = [[ring, _at(Vector3.ZERO)]]
			for k in 3:
				var angle := -0.6 + 0.6 * float(k)
				parts.append_array(_key_parts(Vector3(sin(angle) * 0.045, 0.0, cos(angle) * 0.045), angle))
			_merged(holder, parts, w.mats["brass"], "KeyRing")
		"lore":
			# the hero recorder on the table is the visual (and stays put once played)
			if it.hero != null:
				holder.free()
				return
			# the stand-in: a reel-to-reel evidence recorder
			holder.position = Vector3(0.0, -0.045, 0.0)
			_merged(holder, [[_bm(Vector3(0.28, 0.06, 0.18)), _at(Vector3.ZERO)]], w.mats["iron"], "Deck")
			var reel := _cyl(0.045, 0.012, 18)
			var hub := _cyl(0.012, 0.02, 8)
			_merged(holder, [[reel, _at(Vector3(-0.063, 0.036, -0.022))], [reel, _at(Vector3(0.063, 0.036, -0.022))]],
					w.mats["metal"], "Reels")
			var keys: Array = [[hub, _at(Vector3(-0.063, 0.044, -0.022))], [hub, _at(Vector3(0.063, 0.044, -0.022))]]
			for k2 in 5:
				keys.append([_bm(Vector3(0.024, 0.012, 0.03)), _at(Vector3(-0.07 + 0.032 * float(k2), 0.036, 0.062))])
			_merged(holder, keys, w.mats["brass"], "Keys")
			_merged(holder, [[_cyl(0.006, 0.006, 8), _at(Vector3(0.115, 0.033, 0.062))]], w.mats["c2_lamp_red"], "Diode")
	it.visual = holder
	it.hide_when_spent = true
