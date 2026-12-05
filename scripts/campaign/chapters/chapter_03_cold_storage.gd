extends ChapterDef
## Chapter 3: COLD STORAGE (Sub-Level B2, morgue and bio-lab). You throw the breakers yourself, and light wakes
## everything it falls on.
##
## Receiving -> Decon entry (dead escort: badge, MP5A3, shock grenades) -> Ward Two (dark) -> Autopsy West
## (Breaker A: the ward's tubes tick on) -> Bio-Lab East (Breaker B) -> cold bypass -> Decon purge holdout ->
## B1 freight lift. The drawer aisle is the dark way round the south half of the ward.
##
## +X is east, -Z is north: the player arrives in the south-west and leaves to the north.
## The static layout is kept in plain tables (walls: [room, thin_lo, thin_hi, long_lo, long_hi, top, material,
## [[opening_from, opening_to, opening_height], ...]]) so seams and light budgets can be checked from the data.

const GLB_PATHS := [
	"res://assets/models/prop_morgue_drawers.glb", "res://assets/models/prop_morgue_table.glb",
	"res://assets/models/prop_bio_pod.glb", "res://assets/models/prop_decon_arch.glb",
	"res://assets/models/prop_gurney.glb", "res://assets/models/prop_control_console.glb",
	"res://assets/models/prop_campaign_shroud_floor.glb", "res://assets/models/prop_campaign_shroud_seated.glb",
	"res://assets/models/prop_campaign_shroud_heap.glb", "res://assets/models/wheelchair.glb",
	"res://assets/models/trashbag.glb", "res://assets/models/medical_box.glb",
	"res://assets/models/military_crate.glb", "res://assets/models/drawer_cabinet.glb",
	"res://assets/models/cardboard_box.glb", "res://assets/models/wooden_crate.glb",
	"res://assets/models/ammo_box.glb", "res://assets/models/weapon_mp5.glb",
	"res://assets/models/weapon_shotgun.glb", "res://assets/models/weapon_grenade_shock.glb",
]

## Room boxes [x0, x1, z0, z1]. Each reaches over the walls it shares, so those are drawn from both sides.
const ROOM_BOXES := {
	"c3_receiving": [[-5.3, 5.3, 14.0, 31.3], [-22.3, -5.0, 26.7, 31.3]],
	"c3_decon_entry": [[-4.1, 4.1, 6.0, 14.3]],
	"c3_ward_two": [[-4.1, 4.1, -40.3, 6.3]],
	"c3_autopsy_west": [[-22.3, -3.8, -12.3, 4.3]],
	"c3_drawer_aisle": [[-7.5, -3.8, -20.3, -12.0]],
	"c3_biolab_east": [[3.8, 21.3, -28.3, -7.7]],
	"c3_cold_bypass": [[14.7, 18.3, -40.0, -28.0], [3.8, 18.3, -40.0, -36.4]],
	"c3_decon_chamber": [[-8.8, 8.8, -56.1, -40.0]],
	"c3_b1_chute": [[-4.3, 4.3, -73.3, -55.8]],
}

const ZONE_NAMES := {
	"c3_receiving": "Receiving Bay", "c3_decon_entry": "Bio-Lab Security", "c3_ward_two": "Ward Two",
	"c3_autopsy_west": "Autopsy Bay West", "c3_drawer_aisle": "Drawer Aisle", "c3_biolab_east": "Bio-Containment East",
	"c3_cold_bypass": "Cold Storage Bypass", "c3_decon_chamber": "Decon Chamber", "c3_b1_chute": "B1 Freight Lift",
}

## [room, x0, z0, x1, z1] (top face at y = 0). The short entries are the sills under every doorway.
const FLOORS := [
	["c3_receiving", -5.0, 14.3, 5.0, 31.0], ["c3_receiving", -22.0, 27.0, -5.0, 31.0],
	["c3_receiving", -1.1, 14.0, 1.1, 14.3],
	["c3_decon_entry", -3.8, 6.3, 3.8, 14.0], ["c3_decon_entry", -1.0, 6.0, 1.0, 6.3],
	["c3_ward_two", -3.8, -40.0, 3.8, 6.0],
	["c3_ward_two", -4.1, -4.0, -3.8, -2.0], ["c3_ward_two", -4.1, -18.5, -3.8, -16.5],
	["c3_ward_two", 3.8, -15.0, 4.1, -13.0], ["c3_ward_two", 3.8, -39.2, 4.1, -37.2],
	["c3_ward_two", -1.1, -40.3, 1.1, -40.0],
	["c3_autopsy_west", -22.0, -12.0, -4.1, 4.0],
	["c3_drawer_aisle", -7.2, -20.0, -4.1, -12.3], ["c3_drawer_aisle", -6.8, -12.3, -4.8, -12.0],
	["c3_biolab_east", 4.1, -28.0, 21.0, -8.0], ["c3_biolab_east", 15.5, -28.3, 17.5, -28.0],
	["c3_cold_bypass", 15.0, -39.7, 18.0, -28.3], ["c3_cold_bypass", 4.1, -39.7, 15.0, -36.7],
	["c3_decon_chamber", -6.0, -55.8, 6.0, -40.3],
	["c3_decon_chamber", -8.5, -53.0, -6.3, -50.0], ["c3_decon_chamber", -6.3, -53.0, -6.0, -50.0],
	["c3_decon_chamber", 6.3, -47.0, 8.5, -44.0], ["c3_decon_chamber", 6.0, -47.0, 6.3, -44.0],
	["c3_decon_chamber", -1.2, -56.1, 1.2, -55.8],
	["c3_b1_chute", -4.0, -70.0, 4.0, -56.1], ["c3_b1_chute", -1.0, -70.3, 1.0, -70.0],
	["c3_b1_chute", -1.2, -73.0, 1.2, -70.3],
]

## [room, x0, z0, x1, z1, height]
const CEILINGS := [
	["c3_receiving", -5.0, 14.3, 5.0, 31.0, 3.0], ["c3_receiving", -22.0, 27.0, -5.0, 31.0, 3.0],
	["c3_decon_entry", -3.8, 6.3, 3.8, 14.0, 3.0],
	["c3_ward_two", -3.8, -40.0, 3.8, 6.0, 3.2],
	["c3_autopsy_west", -22.0, -12.0, -4.1, 4.0, 3.0],
	["c3_drawer_aisle", -7.2, -20.0, -4.1, -12.3, 2.7],
	["c3_biolab_east", 4.1, -28.0, 21.0, -8.0, 3.2],
	["c3_cold_bypass", 15.0, -39.7, 18.0, -28.3, 2.7], ["c3_cold_bypass", 4.1, -39.7, 15.0, -36.7, 2.7],
	["c3_decon_chamber", -6.0, -55.8, 6.0, -40.3, 3.8],
	["c3_decon_chamber", -8.5, -53.0, -6.3, -50.0, 2.7], ["c3_decon_chamber", 6.3, -47.0, 8.5, -44.0, 2.7],
	["c3_b1_chute", -4.0, -70.0, 4.0, -56.1, 3.2], ["c3_b1_chute", -1.2, -73.0, 1.2, -70.3, 2.6],
]

## Walls running north-south (thin in x).
const WALLS_NS := [
	["c3_receiving", 5.0, 5.3, 14.3, 31.0, 3.3, "wall", []],
	["c3_receiving", -5.3, -5.0, 14.3, 27.0, 3.3, "wall", []],
	["c3_receiving", -22.3, -22.0, 26.7, 31.0, 3.3, "wall", []],
	["c3_decon_entry", -4.1, -3.8, 6.3, 14.0, 3.3, "wall", []],
	["c3_decon_entry", 3.8, 4.1, 6.3, 14.0, 3.3, "wall", []],
	["c3_ward_two", -4.1, -3.8, -40.0, 6.0, 3.5, "wall", [[-18.5, -16.5, 2.5], [-4.0, -2.0, 2.5]]],
	["c3_ward_two", 3.8, 4.1, -40.0, 6.0, 3.5, "wall", [[-39.2, -37.2, 2.5], [-15.0, -13.0, 2.5]]],
	["c3_autopsy_west", -22.3, -22.0, -12.0, 4.0, 3.3, "wall", []],
	["c3_drawer_aisle", -7.5, -7.2, -20.0, -12.3, 3.0, "wall", []],
	["c3_biolab_east", 21.0, 21.3, -28.0, -8.0, 3.5, "wall", []],
	["c3_cold_bypass", 18.0, 18.3, -39.7, -28.3, 3.0, "rough", []],
	["c3_cold_bypass", 14.7, 15.0, -36.4, -28.3, 3.0, "rough", []],
	["c3_decon_chamber", -6.3, -6.0, -55.8, -40.3, 4.1, "wall", [[-53.0, -50.0, 2.7]]],
	["c3_decon_chamber", 6.0, 6.3, -55.8, -40.3, 4.1, "wall", [[-47.0, -44.0, 2.7]]],
	["c3_decon_chamber", -8.8, -8.5, -53.3, -49.7, 3.0, "wall", []],
	["c3_decon_chamber", 8.5, 8.8, -47.3, -43.7, 3.0, "wall", []],
	["c3_b1_chute", -4.3, -4.0, -70.0, -56.1, 3.5, "brick", []],
	["c3_b1_chute", 4.0, 4.3, -70.0, -56.1, 3.5, "brick", []],
	["c3_b1_chute", -1.4, -1.2, -73.0, -70.3, 3.0, "olive", []],
	["c3_b1_chute", 1.2, 1.4, -73.0, -70.3, 3.0, "olive", []],
]

## Walls running east-west (thin in z).
const WALLS_EW := [
	["c3_receiving", 31.0, 31.3, -22.3, 5.3, 3.3, "wall", []],
	["c3_receiving", 26.7, 27.0, -22.0, -5.3, 3.3, "wall", []],
	["c3_receiving", 14.0, 14.3, -5.3, 5.3, 3.3, "wall", [[-1.1, 1.1, 2.5]]],
	["c3_decon_entry", 6.0, 6.3, -4.1, 4.1, 3.5, "wall", [[-1.0, 1.0, 2.5]]],
	["c3_autopsy_west", 4.0, 4.3, -22.3, -4.1, 3.3, "wall", []],
	["c3_autopsy_west", -12.3, -12.0, -22.3, -4.1, 3.3, "wall", [[-6.8, -4.8, 2.5]]],
	["c3_autopsy_west", -1.3, -1.0, -22.0, -19.0, 3.0, "wall", []],
	["c3_drawer_aisle", -20.3, -20.0, -7.5, -4.1, 3.0, "wall", []],
	["c3_biolab_east", -8.0, -7.7, 4.1, 21.3, 3.5, "wall", []],
	["c3_biolab_east", -28.3, -28.0, 4.1, 21.3, 3.5, "wall", [[15.5, 17.5, 2.5]]],
	["c3_cold_bypass", -40.0, -39.7, 4.1, 18.3, 3.0, "rough", []],
	["c3_cold_bypass", -36.7, -36.4, 4.1, 15.0, 3.0, "rough", []],
	["c3_ward_two", -40.3, -40.0, -6.3, 6.3, 4.1, "wall", [[-1.1, 1.1, 2.5]]],
	["c3_decon_chamber", -56.1, -55.8, -6.3, 6.3, 4.1, "wall", [[-1.2, 1.2, 2.8]]],
	["c3_decon_chamber", -53.3, -53.0, -8.5, -6.3, 3.0, "wall", []],
	["c3_decon_chamber", -50.0, -49.7, -8.5, -6.3, 3.0, "wall", []],
	["c3_decon_chamber", -47.3, -47.0, 6.3, 8.5, 3.0, "wall", []],
	["c3_decon_chamber", -44.3, -44.0, 6.3, 8.5, 3.0, "wall", []],
	["c3_b1_chute", -70.3, -70.0, -4.3, 4.3, 3.5, "olive", [[-1.0, 1.0, 2.4]]],
	["c3_b1_chute", -73.3, -73.0, -1.4, 1.4, 3.0, "olive", []],
]

## Room lamps: [room, x, y, z, ceiling, colour, energy_forward, energy_compat, range]
const LAMPS := [
	["c3_receiving", -17.0, 2.74, 29.0, 3.0, "cool", 0.75, 0.95, 4.6],
	["c3_receiving", -8.8, 2.74, 29.0, 3.0, "cool", 0.55, 0.75, 4.6],
	["c3_receiving", 0.0, 2.74, 21.5, 3.0, "cool", 0.85, 1.05, 5.6],
	["c3_decon_entry", 0.0, 2.74, 10.2, 3.0, "cool", 0.60, 0.80, 4.4],
	["c3_ward_two", 0.0, 3.00, -39.2, 3.2, "red", 0.55, 0.75, 3.4],
	["c3_autopsy_west", -9.3, 2.74, -3.0, 3.0, "cool", 0.60, 0.80, 4.6],
	["c3_autopsy_west", -15.6, 2.74, -5.4, 3.0, "cool", 0.60, 0.80, 4.8],
	["c3_autopsy_west", -19.8, 2.74, 1.7, 3.0, "sick", 0.45, 0.60, 3.4],
	["c3_autopsy_west", -19.8, 2.45, -11.2, 3.0, "red", 0.50, 0.65, 2.6],
	["c3_biolab_east", 9.3, 2.90, -10.8, 3.2, "cyan", 0.55, 0.75, 4.0],
	["c3_biolab_east", 9.6, 2.90, -25.2, 3.2, "cyan", 0.55, 0.75, 4.0],
	["c3_biolab_east", 14.6, 2.90, -17.6, 3.2, "cyan", 0.60, 0.80, 4.6],
	["c3_biolab_east", 20.4, 2.45, -11.0, 3.2, "red", 0.50, 0.65, 2.6],
	["c3_cold_bypass", 16.5, 2.45, -37.9, 2.7, "red", 0.40, 0.55, 3.2],
	["c3_decon_chamber", 0.0, 3.50, -47.8, 3.8, "cool", 0.60, 0.80, 5.5],
	["c3_b1_chute", -2.6, 2.90, -60.6, 3.2, "furnace", 0.90, 1.10, 4.8],
	["c3_b1_chute", 2.6, 2.90, -66.2, 3.2, "furnace", 0.90, 1.10, 4.8],
	["c3_b1_chute", 0.0, 2.33, -71.7, 2.6, "warm", 0.50, 0.70, 2.8],
]

const LAMP_COLORS := {
	"cool": Color(0.70, 0.83, 1.0), "sick": Color(0.62, 1.0, 0.70), "red": Color(1.0, 0.10, 0.05),
	"cyan": Color(0.45, 0.95, 0.92), "furnace": Color(1.0, 0.46, 0.13), "warm": Color(1.0, 0.76, 0.50),
}

## Ward Two's tubes, south to north: the order they tick on in
const WARD_TUBES_Z := [-2.0, -7.5, -13.0, -18.5, -24.0, -29.5]

## Bio-containment pods: [x, z, yaw, breached]
const PODS := [
	[8.0, -9.0, PI, false], [11.0, -9.0, PI, false], [14.0, -9.0, PI, true],
	[7.0, -27.2, 0.0, false], [10.0, -27.2, 0.0, false], [13.0, -27.2, 0.0, true],
	[11.8, -18.2, PI * 0.5, false], [14.4, -18.2, PI * 0.5, true], [20.2, -21.0, -PI * 0.5, true],
]

## Morgue drawer banks: [room, x, z, yaw, one_drawer_hanging_open]
const DRAWERS := [
	["c3_autopsy_west", -21.5, -4.4, PI * 0.5, false], ["c3_autopsy_west", -21.5, -7.5, PI * 0.5, true],
	["c3_drawer_aisle", -6.7, -14.2, PI * 0.5, false], ["c3_drawer_aisle", -6.7, -17.4, PI * 0.5, false],
]

## Props with an upright box collider: [room, model, x, z, yaw, collider x, y, z] (zero size: no collider)
const PROPS := [
	["c3_receiving", "prop_gurney", 4.45, 24.0, PI * 0.5, 1.96, 0.9, 0.75],
	["c3_receiving", "wheelchair", -4.3, 18.2, 0.7, 0.7, 1.0, 0.8],
	["c3_receiving", "military_crate", -4.5, 22.8, PI * 0.5, 1.15, 0.2, 0.62],
	["c3_receiving", "drawer_cabinet", 4.7, 17.4, -PI * 0.5, 1.14, 1.88, 0.49],
	["c3_receiving", "medical_box", 1.9, 19.2, 0.9, 0.0, 0.0, 0.0],
	["c3_receiving", "trashbag", -4.6, 30.4, 0.3, 0.0, 0.0, 0.0],
	["c3_receiving", "trashbag", -4.2, 30.6, 2.1, 0.0, 0.0, 0.0],
	["c3_receiving", "cardboard_box", -14.5, 30.5, 0.2, 0.0, 0.0, 0.0],
	["c3_receiving", "wheelchair", -11.5, 27.6, -1.2, 0.7, 1.0, 0.8],
	["c3_decon_entry", "military_crate", 2.95, 8.4, PI * 0.5, 1.15, 0.19, 0.62],
	["c3_decon_entry", "prop_gurney", -3.35, 10.8, PI * 0.5, 1.96, 0.9, 0.75],
	["c3_ward_two", "prop_gurney", -3.35, -20.0, PI * 0.5, 1.96, 0.9, 0.75],
	["c3_ward_two", "prop_gurney", 3.35, -17.6, PI * 0.5, 1.96, 0.9, 0.75],
	["c3_autopsy_west", "prop_morgue_table", -15.5, -2.0, 0.0, 2.2, 1.0, 0.85],
	["c3_autopsy_west", "prop_morgue_table", -12.0, -6.5, 0.0, 2.2, 1.0, 0.85],
	["c3_autopsy_west", "military_crate", -7.6, 3.4, 0.0, 1.15, 0.19, 0.62],
	["c3_autopsy_west", "drawer_cabinet", -9.9, 3.72, PI, 1.14, 1.88, 0.49],
	["c3_autopsy_west", "medical_box", -13.4, 3.6, 0.4, 0.0, 0.0, 0.0],
	["c3_biolab_east", "military_crate", 6.0, -8.5, 0.0, 1.15, 0.19, 0.62],
	["c3_biolab_east", "prop_gurney", 7.2, -18.8, PI * 0.5, 1.96, 0.9, 0.75],
	["c3_biolab_east", "medical_box", 18.0, -8.5, 0.2, 0.0, 0.0, 0.0],
	["c3_biolab_east", "trashbag", 20.5, -27.4, 0.8, 0.0, 0.0, 0.0],
	["c3_cold_bypass", "wooden_crate", 17.6, -30.2, PI * 0.5, 0.82, 0.35, 0.4],
	["c3_cold_bypass", "cardboard_box", 17.7, -31.0, 0.5, 0.0, 0.0, 0.0],
	["c3_cold_bypass", "wooden_crate", 5.4, -39.4, 0.0, 0.82, 0.35, 0.4],
	["c3_decon_chamber", "military_crate", -4.4, -41.4, 0.0, 1.15, 0.19, 0.62],
	["c3_decon_chamber", "military_crate", -3.6, -53.8, 0.3, 1.15, 0.2, 0.62],
	["c3_decon_chamber", "drawer_cabinet", 5.7, -53.4, -PI * 0.5, 1.14, 1.88, 0.49],
	["c3_b1_chute", "wooden_crate", -3.5, -68.8, PI * 0.5, 0.82, 0.35, 0.4],
	["c3_b1_chute", "military_crate", 3.5, -58.8, PI * 0.5, 1.15, 0.19, 0.62],
]

## Stencilled signs over the doorways: [room, x, y, z, yaw, text]
const SIGNS := [
	["c3_receiving", 0.0, 2.76, 14.32, 0.0, "COLD STORAGE  B2"],
	["c3_decon_entry", 0.0, 2.76, 6.32, 0.0, "BIO-LAB SECURITY"],
	["c3_ward_two", 0.0, 2.78, 5.98, PI, "RECEIVING"],
	["c3_ward_two", -3.78, 2.78, -3.0, PI * 0.5, "AUTOPSY"],
	["c3_ward_two", 3.78, 2.78, -14.0, -PI * 0.5, "BIO-LAB"],
	["c3_ward_two", 0.0, 2.78, -39.98, 0.0, "DECON AIRLOCK  A + B"],
	["c3_b1_chute", 0.0, 2.72, -69.98, 0.0, "FREIGHT LIFT  B1"],
]

var _m: Dictionary = {}
var _glow: Dictionary = {}


func id() -> String:
	return "ch3_cold_storage"


func number() -> int:
	return 3


func title() -> String:
	return "CHAPTER 3  ·  COLD STORAGE"


func unit_stamp() -> String:
	return "CPL. REYES // UNIT-04"


func nav_path() -> String:
	return "res://assets/baked/campaign/nav_ch3.res"


## R3 chains "ch4_plant" here.
func next_chapter() -> String:
	return "ch4_plant"


func bounds() -> AABB:
	return AABB(Vector3(-22.8, -0.5, -73.8), Vector3(44.6, 3.0, 105.6))


func glb_list() -> Array:
	var out: Array = []
	for path: String in GLB_PATHS:
		out.append(path.get_file().get_basename())
	return out


func environment() -> Dictionary:
	return {"ambient": Color(0.045, 0.060, 0.080), "ambient_compat": 0.095, "ambient_forward": 0.032,
			"fog_density": 0.016, "volumetric_density": 0.022, "fog_color": Color(0.006, 0.009, 0.013),
			"volumetric_albedo": Color(0.78, 0.86, 0.96)}


func transit_card() -> Dictionary:
	return {"title": "COLD STORAGE", "sub": "DECONTAMINATION AIRLOCK  ·  SEALING"}


func text_overrides() -> Dictionary:
	return {"load_assets_detail": "COLD STORAGE", "load_build": "BUILDING COLD STORAGE...",
			"prompt_lore": "[E] PLAY THE LAB LOG", "toast_lore": "LAB LOG RECOVERED"}


static func _box(x0: float, x1: float, z0: float, z1: float, y0 := -1.0, y1 := 4.5) -> AABB:
	return AABB(Vector3(x0, y0, z0), Vector3(x1 - x0, y1 - y0, z1 - z0))


# ---- layout -----------------------------------------------------------------------------------------------------------

func rooms() -> Array:
	var out: Array = []
	for room_id: String in ROOM_BOXES:
		var boxes: Array = []
		for b: Array in ROOM_BOXES[room_id]:
			boxes.append(_box(float(b[0]), float(b[1]), float(b[2]), float(b[3])))
		out.append({"id": room_id, "zone": ZONE_NAMES[room_id], "boxes": boxes})
	return out


func portals() -> Array:
	var p := func(a: String, b: String, x0: float, x1: float, z0: float, z1: float, door := "", see := true) -> Dictionary:
		return {"a": a, "b": b, "box": _box(x0, x1, z0, z1, 0.0, 2.5), "door": door, "see_through": see}
	return [
		p.call("c3_receiving", "c3_decon_entry", -1.1, 1.1, 14.0, 14.3),
		p.call("c3_decon_entry", "c3_ward_two", -1.0, 1.0, 6.0, 6.3, "c3_d_bio_gate", true),
		p.call("c3_ward_two", "c3_autopsy_west", -4.1, -3.8, -4.0, -2.0),
		p.call("c3_autopsy_west", "c3_drawer_aisle", -6.8, -4.8, -12.3, -12.0),
		p.call("c3_drawer_aisle", "c3_ward_two", -4.1, -3.8, -18.5, -16.5),
		p.call("c3_ward_two", "c3_biolab_east", 3.8, 4.1, -15.0, -13.0, "c3_d_biolab", false),
		p.call("c3_biolab_east", "c3_cold_bypass", 15.5, 17.5, -28.3, -28.0, "c3_d_bypass", false),
		p.call("c3_cold_bypass", "c3_ward_two", 3.8, 4.1, -39.2, -37.2),
		p.call("c3_ward_two", "c3_decon_chamber", -1.1, 1.1, -40.3, -40.0, "c3_d_airlock", false),
		p.call("c3_decon_chamber", "c3_b1_chute", -1.2, 1.2, -56.1, -55.8, "c3_d_blast", false),
	]


func doors() -> Array:
	return [
		{"id": "c3_d_bio_gate", "room": "c3_decon_entry", "type": "swing_pair", "pos": Vector3(0.0, 0.0, 6.15),
				"width": 2.0, "height": 2.5},
		{"id": "c3_d_biolab", "room": "c3_ward_two", "type": "slide_pair", "pos": Vector3(3.95, 0.0, -14.0),
				"yaw": -PI * 0.5, "width": 2.0, "height": 2.5},
		{"id": "c3_d_bypass", "room": "c3_biolab_east", "type": "slide_pair", "pos": Vector3(16.5, 0.0, -28.15),
				"width": 2.0, "height": 2.5},
		{"id": "c3_d_airlock", "room": "c3_ward_two", "type": "slide_pair", "pos": Vector3(0.0, 0.0, -40.15),
				"width": 2.2, "height": 2.5},
		{"id": "c3_d_blast", "room": "c3_decon_chamber", "type": "slide_pair", "pos": Vector3(0.0, 0.0, -55.95),
				"width": 2.4, "height": 2.8},
		{"id": "c3_d_lift", "room": "c3_b1_chute", "type": "slide_pair", "pos": Vector3(0.0, 0.0, -70.15),
				"width": 2.0, "height": 2.4, "initial": 1.0},
	]


func items() -> Array:
	return [
		# the dead escort at the gate and what he was carrying
		{"id": "c3_i_badge", "room": "c3_decon_entry", "kind": "pickup_key", "pos": Vector3(2.4, 0.62, 6.98),
				"size": Vector3(0.45, 0.45, 0.35), "label": "TAKE THE BIO-LAB BADGE", "sets_flag": "c3_badge",
				"line": "c3_escort", "toast": "BIO-LAB BADGE TAKEN"},
		{"id": "c3_i_mp5", "room": "c3_decon_entry", "kind": "pickup_firearm", "weapon": "MP5A3", "mag": 30,
				"reserve": 60, "equip": true, "pos": Vector3(2.95, 0.31, 8.70), "size": Vector3(0.46, 0.28, 0.70),
				"line": "c3_mp5", "noise": 2.0},
		{"id": "c3_i_shock", "room": "c3_decon_entry", "kind": "pickup_throwable", "grenade": "shock", "count": 3,
				"pos": Vector3(2.95, 0.31, 7.98), "size": Vector3(0.46, 0.28, 0.34)},
		{"id": "c3_i_gate", "room": "c3_decon_entry", "kind": "door", "door": "c3_d_bio_gate",
				"pos": Vector3(0.0, 1.2, 6.33), "size": Vector3(1.6, 1.1, 0.12), "label": "OPEN THE SECURITY GATE",
				"requires_flag": "c3_badge", "refusal": "LOCKED  —  BIO-LAB BADGE REQUIRED", "open_time": 1.8,
				"noise": 3.0},
		# autopsy: scarce rounds, the breaching gun, the log and Breaker A
		{"id": "c3_i_ammo_a", "room": "c3_autopsy_west", "kind": "pickup_ammo", "weapon": "MP5A3", "rounds": 30,
				"pos": Vector3(-15.5, 1.13, -2.0), "size": Vector3(0.35, 0.24, 0.42)},
		{"id": "c3_i_shells", "room": "c3_autopsy_west", "kind": "pickup_ammo", "weapon": "M870", "rounds": 6,
				"pos": Vector3(-8.7, 0.17, 3.45), "size": Vector3(0.40, 0.34, 0.46)},
		{"id": "c3_i_m870", "room": "c3_autopsy_west", "kind": "pickup_firearm", "weapon": "M870", "mag": 5,
				"reserve": 8, "equip": false, "pos": Vector3(-7.6, 0.33, 3.4), "size": Vector3(1.14, 0.28, 0.52),
				"noise": 2.0},
		{"id": "c3_i_tape", "room": "c3_autopsy_west", "kind": "lore", "pos": Vector3(-12.0, 1.12, 2.98),
				"size": Vector3(0.62, 0.52, 0.30), "line": "c3_tape_1887"},
		{"id": "c3_i_breaker_a", "room": "c3_autopsy_west", "kind": "breaker", "pos": Vector3(-19.8, 1.35, -11.87),
				"size": Vector3(0.70, 0.90, 0.22), "label": "THROW BREAKER A", "noise": 5.0, "checkpoint": "cp_c3_power"},
		# bio-lab: Breaker B
		{"id": "c3_i_ammo_b", "room": "c3_biolab_east", "kind": "pickup_ammo", "weapon": "MP5A3", "rounds": 30,
				"pos": Vector3(6.0, 0.31, -8.5), "size": Vector3(0.46, 0.28, 0.36)},
		{"id": "c3_i_breaker_b", "room": "c3_biolab_east", "kind": "breaker", "pos": Vector3(20.87, 1.35, -11.0),
				"size": Vector3(0.22, 0.90, 0.70), "label": "THROW BREAKER B", "noise": 5.0},
		# decon: the restock before the purge, and the console that starts it
		{"id": "c3_i_ammo_c", "room": "c3_decon_chamber", "kind": "pickup_ammo", "weapon": "MP5A3", "rounds": 60,
				"pos": Vector3(-4.76, 0.31, -41.4), "size": Vector3(0.32, 0.28, 0.46)},
		{"id": "c3_i_shells_b", "room": "c3_decon_chamber", "kind": "pickup_ammo", "weapon": "M870", "rounds": 8,
				"pos": Vector3(-4.40, 0.31, -41.4), "size": Vector3(0.30, 0.28, 0.46)},
		{"id": "c3_i_shock_b", "room": "c3_decon_chamber", "kind": "pickup_throwable", "grenade": "shock", "count": 3,
				"pos": Vector3(-4.04, 0.31, -41.4), "size": Vector3(0.32, 0.28, 0.46)},
		{"id": "c3_i_purge", "room": "c3_decon_chamber", "kind": "holdout", "holdout": "c3_decon_purge",
				"pos": Vector3(2.9, 1.1, -50.5), "size": Vector3(0.28, 0.55, 0.80), "label": "START THE DECON PURGE",
				"requires_flag": "c3_airlock_live", "refusal": "PURGE CONSOLE  —  NO POWER"},
		# the lift car
		{"id": "c3_i_lift", "room": "c3_b1_chute", "kind": "button", "pos": Vector3(1.12, 1.32, -71.8),
				"size": Vector3(0.20, 0.45, 0.40), "label": "LIFT  —  CLOSE THE DOORS",
				"stand": _box(-1.2, 1.2, -73.0, -70.4)},
	]


func _sleeper(sid: String, variant: int, pose: String, pos: Vector3, yaw: float, shroud := false, style := "") -> Dictionary:
	return {"id": sid, "variant": variant, "pose": pose, "pos": pos, "yaw": yaw, "shroud": shroud, "shroud_style": style}


## Order matters: a loud noise wakes them front to back until six are up.
func sleepers() -> Array:
	var patient := ZombieAI.Variant.ASYLUM_PATIENT
	return [
		# Ward Two, south to north: sheeted sitters against the tiles and live ones zipped among the dead
		_sleeper("c3_s_ward_1", patient, "SEATED", Vector3(3.45, 0.0, -6.5), -PI * 0.5, true),
		_sleeper("c3_s_ward_2", patient, "SEATED", Vector3(-3.45, 0.0, -6.0), PI * 0.5, true),
		_sleeper("c3_s_ward_3", patient, "FLOOR", Vector3(-2.9, 0.0, -9.2), 0.0, true, "body_bag"),
		_sleeper("c3_s_ward_4", patient, "FLOOR", Vector3(2.9, 0.0, -11.0), 0.0, true, "body_bag"),
		_sleeper("c3_s_ward_5", patient, "SEATED", Vector3(-3.45, 0.0, -23.0), PI * 0.5, true),
		_sleeper("c3_s_ward_6", patient, "SEATED", Vector3(3.45, 0.0, -24.5), -PI * 0.5, true),
		_sleeper("c3_s_ward_7", patient, "FLOOR", Vector3(2.9, 0.0, -30.0), 0.0, true, "body_bag"),
		_sleeper("c3_s_ward_8", patient, "SEATED", Vector3(-3.45, 0.0, -31.0), PI * 0.5, true),
		# Autopsy: the first Spitter, alone in the washbay
		_sleeper("c3_s_spitter", ZombieAI.Variant.SPITTER, "STANDING", Vector3(-20.2, 0.0, 2.4), PI * 0.5),
		_sleeper("c3_s_morgue", patient, "SEATED", Vector3(-14.0, 0.0, -11.65), 0.0, true),
		_sleeper("c3_s_slab", patient, "FLOOR", Vector3(-17.8, 0.0, -3.0), 0.0, true, "body_bag"),
		# Bio-lab: one knife-able patient and the first Exploders, upright beside their burst pods
		_sleeper("c3_s_pod_a", patient, "STANDING", Vector3(9.6, 0.0, -24.6), 0.0),
		_sleeper("c3_s_pod_x1", ZombieAI.Variant.EXPLODER, "STANDING", Vector3(13.0, 0.0, -24.8), 0.0),
		_sleeper("c3_s_pod_x2", ZombieAI.Variant.EXPLODER, "STANDING", Vector3(19.8, 0.0, -23.4), -PI * 0.5),
		_sleeper("c3_s_lab_seated", patient, "SEATED", Vector3(20.65, 0.0, -16.0), -PI * 0.5, true),
		# Decon holding cells
		_sleeper("c3_s_cell_w", patient, "SEATED", Vector3(-8.15, 0.0, -50.7), PI * 0.5, true),
		_sleeper("c3_s_cell_e", patient, "SEATED", Vector3(8.15, 0.0, -46.3), -PI * 0.5, true),
	]


func corpses() -> Array:
	var patient := ZombieAI.Variant.ASYLUM_PATIENT
	var out: Array = [
		{"id": "c3_x_escort", "variant": ZombieAI.Variant.TACTICAL_SOLDIER, "pose": "SEATED",
				"pos": Vector3(2.4, 0.0, 6.68), "yaw": 0.0, "shroud": false},
	]
	# [x, z, yaw]
	var bags := [[-2.9, 1.0, 0.0], [2.9, -1.0, 0.0], [-2.9, -12.6, 0.0], [2.9, -20.5, 0.0], [-2.9, -27.0, 0.0],
			[2.9, -34.0, 0.0], [-2.9, -36.0, 0.0], [-10.6, -10.6, PI * 0.5], [17.3, -33.0, PI], [9.0, -38.9, PI * 0.5]]
	for i in bags.size():
		var b: Array = bags[i]
		out.append({"id": "c3_x_bag%d" % (i + 1), "variant": patient, "pose": "FLOOR",
				"pos": Vector3(float(b[0]), 0.0, float(b[1])), "yaw": float(b[2]), "shroud": true, "shroud_style": "body_bag"})
	return out


func triggers() -> Array:
	return [
		{"id": "c3_t_bay", "box": _box(-7.0, -4.0, 27.0, 31.0)},
		{"id": "c3_t_ward", "box": _box(-3.8, 3.8, 2.0, 5.2), "checkpoint": "cp_c3_ward"},
		{"id": "c3_t_autopsy", "box": _box(-6.8, -4.6, -4.4, -1.6), "checkpoint": "cp_c3_autopsy"},
		{"id": "c3_t_washbay", "box": _box(-18.6, -16.0, -0.8, 4.0)},
		{"id": "c3_t_biolab", "box": _box(4.5, 6.5, -15.4, -12.6), "checkpoint": "cp_c3_biolab"},
		{"id": "c3_t_decon", "box": _box(-6.0, 6.0, -43.0, -41.0), "checkpoint": "cp_c3_decon"},
		{"id": "c3_t_chute", "box": _box(-4.0, 4.0, -60.0, -57.0)},
	]


func checkpoints() -> Dictionary:
	return {
		"cp_c3_start": {"pos": Vector3(-20.2, 0.05, 29.0), "yaw": -PI * 0.5, "label": "RECEIVING"},
		"cp_c3_ward": {"pos": Vector3(0.0, 0.05, 4.4), "yaw": 0.0, "label": "WARD TWO"},
		"cp_c3_autopsy": {"pos": Vector3(-5.6, 0.05, -3.0), "yaw": PI * 0.5, "label": "AUTOPSY WEST"},
		"cp_c3_power": {"pos": Vector3(-18.8, 0.05, -10.0), "yaw": -PI * 0.5, "label": "BREAKER A"},
		"cp_c3_biolab": {"pos": Vector3(5.4, 0.05, -14.0), "yaw": -PI * 0.5, "label": "BIO-LAB EAST"},
		"cp_c3_decon": {"pos": Vector3(0.0, 0.05, -41.8), "yaw": 0.0, "label": "DECON CHAMBER"},
		"cp_c3_done": {"pos": Vector3(0.0, 0.05, -52.5), "yaw": 0.0, "label": "PURGE COMPLETE"},
	}


func first_checkpoint() -> String:
	return "cp_c3_start"


func player_start() -> Dictionary:
	return {"pos": Vector3(-20.2, 0.05, 29.0), "yaw": -PI * 0.5}


func title_view() -> Dictionary:
	return {"pos": Vector3(-0.8, 0.05, 25.5), "yaw": 0.10}


func cameras() -> Array:
	return [
		{"id": "c3_cam_receiving", "pos": Vector3(-3.6, 1.56, 29.6), "yaw": -0.40, "pitch": -0.10},
		{"id": "c3_cam_gate", "pos": Vector3(-1.4, 1.56, 12.4), "yaw": -0.52, "pitch": -0.18},
		{"id": "c3_cam_ward", "pos": Vector3(0.0, 1.56, 4.8), "yaw": 0.0, "pitch": -0.10},
		{"id": "c3_cam_autopsy", "pos": Vector3(-5.8, 1.56, -2.4), "yaw": 1.72, "pitch": -0.14},
		{"id": "c3_cam_biolab", "pos": Vector3(5.0, 1.56, -13.4), "yaw": -1.80, "pitch": -0.04},
		{"id": "c3_cam_decon", "pos": Vector3(-0.6, 1.56, -41.4), "yaw": -0.10, "pitch": 0.02},
		{"id": "c3_cam_chute", "pos": Vector3(0.0, 1.56, -57.4), "yaw": 0.0, "pitch": -0.04},
	]


func golden_path() -> Array:
	var w := func(x: float, z: float, act := "") -> Dictionary: return {"pos": Vector3(x, 0.0, z), "act": act}
	return [
		w.call(-18.0, 29.0), w.call(-6.0, 29.0), w.call(-1.0, 27.0), w.call(0.0, 17.0), w.call(0.0, 12.5),
		w.call(2.0, 8.0, "c3_i_badge"), w.call(1.95, 8.7, "c3_i_mp5"), w.call(1.95, 8.0, "c3_i_shock"),
		w.call(0.0, 7.2, "c3_i_gate"), w.call(0.0, 4.0), w.call(0.0, -3.0), w.call(-6.0, -3.0),
		w.call(-12.0, 1.9, "c3_i_tape"), w.call(-13.6, -0.4), w.call(-14.0, -4.4), w.call(-18.8, -9.4),
		w.call(-19.8, -10.8, "c3_i_breaker_a"), w.call(-13.8, -4.4), w.call(-6.0, -3.0), w.call(0.0, -3.0),
		w.call(0.0, -14.0), w.call(6.0, -14.0), w.call(10.0, -13.0), w.call(16.5, -12.0),
		w.call(19.6, -11.0, "c3_i_breaker_b"), w.call(16.4, -17.0), w.call(16.4, -26.0), w.call(16.5, -30.0),
		w.call(16.0, -37.6), w.call(9.0, -37.4), w.call(5.0, -38.1), w.call(2.5, -38.2), w.call(0.0, -39.0),
		w.call(0.0, -42.5), w.call(0.0, -48.8), w.call(1.9, -50.5, "c3_i_purge"), w.call(0.0, -53.5),
		w.call(0.0, -58.0), w.call(0.0, -68.0), w.call(0.0, -71.6, "c3_i_lift"),
	]


# ---- devices ----------------------------------------------------------------------------------------------------------

func light_groups() -> Array:
	var fixtures: Array = []
	for i in WARD_TUBES_Z.size():
		fixtures.append({"id": "c3_tube_%d" % (i + 1), "pos": Vector3(0.0, 3.02, float(WARD_TUBES_Z[i])), "yaw": 0.0,
				"room": "c3_ward_two"})
	return [{"id": "c3_lg_ward", "zone": "c3_ward", "rooms": ["c3_ward_two"], "fixtures": fixtures, "delay": 0.8,
			"stagger": 0.45, "color": Color(0.80, 0.91, 1.0), "energy_forward": 0.95, "energy_compat": 1.15, "range": 4.4,
			"wake_dwell": 1.8, "wake_reach": 3.9, "dark_pose": "STANDING", "settle_delay": 2.0}]


## Breaker A alone lights the ward; the airlock wants A and B.
func breaker_circuits() -> Array:
	return [
		{"id": "c3_ward_lights", "breakers": ["c3_i_breaker_a"], "groups": ["c3_lg_ward"], "sets_flag": "c3_ward_lit",
				"line": "c3_pa_morning"},
		{"id": "c3_airlock_power", "breakers": ["c3_i_breaker_a", "c3_i_breaker_b"], "groups": [],
				"sets_flag": "c3_airlock_live", "line": "c3_breaker_b", "partial_line": "c3_need_b"},
	]


func holdouts() -> Array:
	var runner := ZombieAI.Variant.RUNNER
	var spitter := ZombieAI.Variant.SPITTER
	var west := func(variant: int) -> Dictionary:
		return {"variant": variant, "pos": Vector3(-7.2, 0.0, -52.2), "yaw": PI * 0.5}
	var east := func(variant: int) -> Dictionary:
		return {"variant": variant, "pos": Vector3(7.2, 0.0, -44.8), "yaw": -PI * 0.5}
	return [{
		"id": "c3_decon_purge", "seconds": 45.0, "close": ["c3_d_airlock"], "open": ["c3_d_blast"], "open_time": 2.6,
		"label": "DECON PURGE", "sets_flag": "c3_purge_done", "done_line": "c3_purge_done", "checkpoint": "cp_c3_done",
		"strobes": [
			{"pos": Vector3(-3.0, 3.78, -44.0), "room": "c3_decon_chamber", "color": Color(1.0, 0.55, 0.08), "range": 5.5},
			{"pos": Vector3(3.0, 3.78, -52.0), "room": "c3_decon_chamber", "color": Color(1.0, 0.10, 0.04), "range": 5.5},
		],
		"vents": [Vector3(-5.8, 2.5, -45.0), Vector3(5.8, 2.5, -52.0), Vector3(0.0, 3.5, -54.0)],
		"events": [
			{"at": 0.4, "line": "c3_purge_start", "sound": "vent"},
			{"at": 4.0, "spawn": [west.call(runner)], "sound": "slam"},
			{"at": 8.0, "spawn": [east.call(runner)], "line": "c3_purge_hold"},
			{"at": 13.0, "spawn": [west.call(spitter)], "sound": "vent"},
			{"at": 19.0, "spawn": [east.call(runner)], "wake": ["c3_s_cell_w"], "sound": "klaxon"},
			{"at": 23.0, "spawn": [west.call(runner)], "line": "c3_purge_half"},
			{"at": 28.0, "spawn": [west.call(ZombieAI.Variant.EXPLODER)], "sound": "groan"},
			{"at": 33.0, "spawn": [east.call(spitter)], "wake": ["c3_s_cell_e"], "sound": "vent"},
			{"at": 38.0, "spawn": [west.call(runner), east.call(runner)], "sound": "klaxon"},
		],
	}]


func finale_spec() -> Dictionary:
	return {"door": "c3_d_lift", "line": "c3_lift_down", "card_title": "CHAPTER 3 COMPLETE", "card_sub": "COLD STORAGE"}


func cold_open() -> Dictionary:
	return {"line": "c3_arrive", "black_seconds": 0.6, "fade_seconds": 1.8, "line_at": 0.8}


## Water only in the washbay, and seldom. The ward breathes in its bags; the cold pipes knock; something is dragged.
func ambience() -> Array:
	return [
		{"pos": Vector3(-19.6, 2.2, 2.0), "sound": "drip", "every": [9.0, 17.0], "db": -10.0},
		{"pos": Vector3(-1.5, 1.0, -22.0), "sound": "stalker_scrape", "every": [18.0, 32.0], "db": -11.0, "roam": 5.0},
		{"pos": Vector3(2.9, 0.4, -11.0), "sound": "breath", "every": [14.0, 26.0], "db": -16.0},
		{"pos": Vector3(-6.0, 2.4, -16.0), "sound": "creak", "every": [13.0, 24.0], "db": -12.0},
		{"pos": Vector3(12.0, 2.6, -20.0), "sound": "vent", "every": [11.0, 20.0], "db": -13.0},
		{"pos": Vector3(16.5, 2.4, -34.0), "sound": "pipe_bang", "every": [16.0, 30.0], "db": -10.0, "roam": 2.5},
		{"pos": Vector3(0.0, 3.4, -48.0), "sound": "pipe_bang", "every": [22.0, 40.0], "db": -12.0, "roam": 4.0},
		# the plant below: a turbine that never quite stops, heard louder the nearer the lift
		{"pos": Vector3(0.0, 0.4, -67.0), "sound": "hum", "every": [3.5, 6.0], "db": -7.0},
		{"pos": Vector3(0.0, 0.2, -72.0), "sound": "thud", "every": [3.5, 6.0], "db": -9.0},
	]


# ---- scares -----------------------------------------------------------------------------------------------------------

## Breaker A lights the ward and unlocks the bio-lab, and something in there starts to walk: a patient the pods never
## held. It waits inside the bio-lab door, out of the ward's sight, for whoever comes to throw Breaker B.
func stalkers() -> Array:
	return [{
		"id": "c3_prowler", "variant": ZombieAI.Variant.ASYLUM_PATIENT, "start_flag": "c3_ward_lit",
		"waypoints": [Vector3(6.6, 0.0, -14.0), Vector3(12.0, 0.0, -12.6), Vector3(18.0, 0.0, -13.0),
				Vector3(16.8, 0.0, -21.8), Vector3(11.0, 0.0, -22.0), Vector3(5.8, 0.0, -21.6)],
		"speed_scale": 0.6, "alert_dist": 5.0, "back_dist": 9.0, "stare_break": 2.4, "dwell": [1.2, 3.5],
		"sound": "stalker_scrape", "sound_every": [9.0, 16.0], "sound_db": -4.0,
	}]


## The security gate slams behind the first steps into the ward. While Breaker A is being found, one of the ward's
## sheeted sitters gets up and stands in the middle of the aisle, waiting under the tube that is about to come on. A
## runner bursts out of the drawer aisle as the ward is walked north, and another comes round the corner of the cold
## bypass.
func ambushes() -> Array:
	var runner := ZombieAI.Variant.RUNNER
	return [
		{"id": "c3_gate_slam", "trigger": "c3_t_ward", "delay": 0.8, "slam_door": "c3_d_bio_gate", "trauma": 0.12},
		{"id": "c3_drawer_burst", "box": _box(-3.2, 3.2, -12.6, -9.8, -0.5, 2.5),
				"spawn": [{"variant": runner, "pos": Vector3(-4.7, 0.0, -17.5), "alt": Vector3(-5.6, 0.0, -3.0)}],
				"flicker": 0.45, "sound": "ambush_sting", "sound_at": Vector3(-4.2, 1.4, -17.5), "sound_db": 1.0,
				"trauma": 0.3, "grace": 1.4, "enrage": 2.5},
		{"id": "c3_bypass_burst", "box": _box(15.6, 17.5, -33.6, -30.4, -0.5, 2.5),
				"spawn": [{"variant": runner, "pos": Vector3(10.6, 0.0, -38.0), "alt": Vector3(7.4, 0.0, -38.0)}],
				"flicker": 0.45, "sound": "ambush_sting", "sound_at": Vector3(14.6, 1.4, -38.0), "sound_db": 1.0,
				"trauma": 0.3, "grace": 1.4, "enrage": 3.0},
		{"id": "c3_ward_stander", "trigger": "c3_t_autopsy", "sound": "pipe_bang", "sound_at": Vector3(0.0, 2.6, -20.0),
				"sound_db": -3.0,
				"reposition": {"ids": ["c3_s_ward_5", "c3_s_ward_6", "c3_s_ward_8"], "pos": Vector3(0.0, 0.0, -16.2),
						"yaw": 0.0, "pose": "STANDING", "wake": false, "window": 40.0}},
	]


func apply_starting_kit(player: Node) -> void:
	(player as PlayerBodycam).heal_full(true)


func warmup_weapons() -> Array:
	return ["MP5A3", "M870"]


# ---- story hooks ------------------------------------------------------------------------------------------------------

func on_trigger(director: Node, trigger_id: String) -> void:
	var d := director as CampaignDirector
	match trigger_id:
		"c3_t_bay":
			d.say("c3_halloran_issue")
		"c3_t_ward":
			d.say("c3_ward_first")
			d.say("c3_airlock_dead")
		"c3_t_washbay":
			if d.sleeper_alive("c3_s_spitter"):
				d.say("c3_spitter")
		"c3_t_biolab":
			d.say("c3_biolab_first")
			d.say("c3_exploder")
		"c3_t_chute":
			d.say("c3_chute")


func on_item_used(director: Node, item_id: String) -> void:
	if item_id == "c3_i_tape":
		(director as CampaignDirector).say("c3_tape_power")


func on_circuit_powered(director: Node, circuit_id: String) -> void:
	var d := director as CampaignDirector
	if circuit_id == "c3_ward_lights":
		d.open_door("c3_d_biolab", 2.2)
	elif circuit_id == "c3_airlock_power":
		d.open_door("c3_d_airlock", 2.6)
		d.open_door("c3_d_bypass", 2.0)
		# the pods lose their sedative feed: whoever was not dealt with quietly gets up
		d.wake("c3_s_pod_a", "power")
		d.wake("c3_s_pod_x1", "power")


func on_sleeper_woke(director: Node, _sleeper_id: String, cause: String) -> void:
	var d := director as CampaignDirector
	if cause == "fixture" and not d.flag("c3_said_tubes"):
		d.set_flag("c3_said_tubes")
		d.say("c3_tubes")


func on_zone_dark(director: Node, zone: String) -> void:
	if zone != "c3_ward":
		return
	var d := director as CampaignDirector
	d.say("c3_dark_again")
	d.toast("WARD TWO IS DARK  —  BREAK CONTACT AND THEY SETTLE")


func objective(director: Node) -> String:
	var d := director as CampaignDirector
	if d.finishing:
		return ""
	if not d.took("c3_i_badge"):
		return "FIND A WAY PAST BIO-LAB SECURITY"
	if not d.door_open("c3_d_bio_gate"):
		return "OPEN THE SECURITY GATE"
	if not d.flag("c3_ward_lit"):
		return "AIRLOCK DEAD  —  BREAKER A, AUTOPSY WEST"
	if not d.flag("c3_airlock_live"):
		return "BREAKER B  —  BIO-LAB EAST"
	if not d.flag("c3_purge_done"):
		return "SURVIVE THE PURGE" if d.holdout_running() else "START THE DECON PURGE"
	return "TAKE THE FREIGHT LIFT DOWN"


## The ward's two-tube battens: the stock fixture's shape welded into three draws, since six hang in one view.
func build_fixture(world: Node3D, body: Node3D, _spec: Dictionary, group: Dictionary) -> bool:
	var f := body as CampaignFixture
	var color: Color = group.get("color", Color(0.80, 0.90, 1.0))
	var tube_mat: StandardMaterial3D = world.emissive(color, 2.2)
	var tray: Array = [[_bm(Vector3(1.30, 0.045, 0.22)), _at(Vector3(0.0, 0.035, 0.0))]]
	var guard: Array = [[_cm(0.004, 1.22), _at(Vector3(0.0, -0.047, 0.0), Vector3(0.0, 0.0, PI * 0.5))]]
	var tubes: Array = []
	for side: float in [-1.0, 1.0]:
		tray.append([_bm(Vector3(1.26, 0.006, 0.06)), _at(Vector3(0.0, 0.0, side * 0.095), Vector3(side * 0.55, 0.0, 0.0))])
		tray.append([_bm(Vector3(0.055, 0.055, 0.17)), _at(Vector3(side * 0.625, -0.008, 0.0))])
		guard.append([_cm(0.006, 0.14), _at(Vector3(side * 0.45, 0.12, 0.0))])
		tubes.append([_cm(0.017, 1.18), _at(Vector3(0.0, -0.012, side * 0.042), Vector3(0.0, 0.0, PI * 0.5))])
	for k in 4:
		guard.append([_cm(0.004, 0.2), _at(Vector3(-0.42 + 0.28 * float(k), -0.045, 0.0), Vector3(PI * 0.5, 0.0, 0.0))])
	var housing := _merged(f, tray, world.mats["steel"], "Tray")
	var cage := _merged(f, guard, world.mats["iron"], "Guard")
	var glass := _merged(f, tubes, tube_mat, "Tubes")
	for part: MeshInstance3D in [housing, cage, glass]:
		part.visibility_range_end = 34.0
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.hide_on_break.append(glass) # the glass is gone once shot
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.32, 0.11, 0.23)
	shape.shape = box
	f.add_child(shape)
	var lamp: OmniLight3D = world.omni(f, Vector3(0.0, -0.16, 0.0), color, float(group.get("energy_forward", 0.9)),
			float(group.get("energy_compat", 1.1)), float(group.get("range", 4.4)))
	f.linked_lights = [lamp]
	f.glow_mats = [tube_mat]
	f.fx_center = Vector3(0.0, -0.02, 0.0)
	return true


# ---- geometry ---------------------------------------------------------------------------------------------------------

func build_steps(world: Node3D) -> Array:
	return [
		["COLD STORAGE SHELL", _build_shell.bind(world)],
		["RECEIVING AND WARD TWO", _build_south.bind(world)],
		["AUTOPSY AND BIO-LAB", _build_wings.bind(world)],
		["DECON AND PLANT LIFT", _build_north.bind(world)],
		["DOORS AND FITTINGS", _build_fittings.bind(world)],
	]


func build(world: Node3D) -> void:
	for step: Array in build_steps(world):
		(step[1] as Callable).call()


func _build_materials(w: Node3D) -> void:
	var wall: StandardMaterial3D = w._make_pbr("tile_asylum", 0.52, 0.0, Color(0.72, 0.81, 0.84), Vector3.ONE * 0.55, 1.4, true)
	wall.set_meta(&"surface", "stone")
	var floor_tile: StandardMaterial3D = w._make_pbr("tile_asylum", 0.30, 0.0, Color(0.33, 0.39, 0.43), Vector3.ONE * 0.80, 1.1, true)
	floor_tile.set_meta(&"surface", "stone")
	var plaster: StandardMaterial3D = w._make_pbr("plaster_smooth", 0.86, 0.0, Color(0.44, 0.49, 0.52), Vector3.ONE * 0.42, 0.6, true)
	plaster.set_meta(&"surface", "stone")
	var stainless := (w.mats["metal"] as StandardMaterial3D).duplicate() as StandardMaterial3D
	stainless.albedo_color = Color(0.80, 0.82, 0.84)
	stainless.metallic = 0.92
	stainless.roughness = 0.30
	stainless.uv1_triplanar = true
	stainless.uv1_world_triplanar = true
	stainless.set_meta(&"surface", "metal")
	_m = {"wall": wall, "floor": floor_tile, "ceil": plaster, "stainless": stainless, "olive": w.mats["steel"],
			"iron": w.mats["iron"], "rough": w.mats["rough"], "brick": w.mats["brick"]}


func _build_shell(w: Node3D) -> void:
	_build_materials(w)
	for f: Array in FLOORS:
		w.slab(w.room(f[0]), Vector3(f[1], -0.3, f[2]), Vector3(f[3], 0.0, f[4]), _m["floor"])
	for c: Array in CEILINGS:
		var top := float(c[5])
		w.slab(w.room(c[0]), Vector3(c[1], top, c[2]), Vector3(c[3], top + 0.3, c[4]), _m["ceil"])
	for wall: Array in WALLS_NS:
		_wall(w, wall, true)
	for wall2: Array in WALLS_EW:
		_wall(w, wall2, false)
	for lamp: Array in LAMPS:
		_lamp(w, lamp)
	for s: Array in SIGNS:
		_sign(w, w.room(s[0]), Vector3(s[1], s[2], s[3]), float(s[4]), str(s[5]))


## One wall table entry: masonry between the openings, and above each opening a lintel without collision.
func _wall(w: Node3D, spec: Array, north_south: bool) -> void:
	var g: Node3D = w.room(spec[0])
	var t0 := float(spec[1])
	var t1 := float(spec[2])
	var top := float(spec[5])
	var mat: Material = _m[spec[6]]
	var cuts: Array = (spec[7] as Array).duplicate()
	cuts.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var piece := func(from: float, to: float, bottom: float, solid: bool) -> void:
		if north_south:
			w.slab(g, Vector3(t0, bottom, from), Vector3(t1, top, to), mat, solid)
		else:
			w.slab(g, Vector3(from, bottom, t0), Vector3(to, top, t1), mat, solid)
	var at := float(spec[3])
	for o: Array in cuts:
		var a := float(o[0])
		var b := float(o[1])
		if a > at + 0.001:
			piece.call(at, a, -0.3, true)
		piece.call(a, b, float(o[2]), false)
		at = b
	if float(spec[4]) > at + 0.001:
		piece.call(at, float(spec[4]), -0.3, true)


## A caged ceiling lamp: housing, lit diffuser and its unshadowed omni.
func _lamp(w: Node3D, spec: Array) -> void:
	var g: Node3D = w.room(spec[0])
	var pos := Vector3(spec[1], spec[2], spec[3])
	var ceiling := float(spec[4])
	var key := str(spec[5])
	var color: Color = LAMP_COLORS[key]
	if not _glow.has(key):
		_glow[key] = w.emissive(color, 1.7)
	w.box(g, Vector3(pos.x, ceiling - 0.035, pos.z), Vector3(0.52, 0.07, 0.24), _m["olive"])
	w.box(g, Vector3(pos.x, ceiling - 0.082, pos.z), Vector3(0.40, 0.025, 0.15), _glow[key])
	w.omni(g, pos, color, float(spec[6]), float(spec[7]), float(spec[8]))


func _sign(w: Node3D, g: Node3D, pos: Vector3, yaw: float, text_line: String) -> void:
	var width := 0.14 + 0.105 * float(text_line.length())
	var plate := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(width, 0.30, 0.016)
	plate.mesh = bm
	plate.material_override = _m["olive"]
	plate.position = pos
	plate.rotation.y = yaw
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(plate)
	var label := Label3D.new()
	label.text = text_line
	label.font_size = 48
	label.pixel_size = 0.0032
	label.shaded = true
	label.double_sided = false
	label.outline_size = 0
	label.modulate = Color(0.86, 0.88, 0.80)
	label.position = pos + Vector3(sin(yaw), 0.0, cos(yaw)) * 0.012
	label.rotation.y = yaw
	label.visibility_range_end = 22.0
	g.add_child(label)


## A pipe along x or z, in lengths short enough to batch.
func _pipe(w: Node3D, g: Node3D, from: Vector3, to: Vector3, radius: float, mat: Material) -> void:
	var run := to - from
	var length := run.length()
	var n := maxi(1, ceili(length / 3.8 - 0.001))
	var axis := run / length
	for i in n:
		w.rod(g, from + run * ((float(i) + 0.5) / float(n)), length / float(n), radius, mat, axis)


## A floor drain: a stainless frame with iron slats.
func _drain(w: Node3D, g: Node3D, x: float, z: float) -> void:
	w.box(g, Vector3(x, 0.002, z), Vector3(0.46, 0.004, 0.46), _m["stainless"])
	for i in 4:
		w.box(g, Vector3(x - 0.15 + 0.1 * float(i), 0.006, z), Vector3(0.035, 0.004, 0.38), _m["iron"])


func _stain(w: Node3D, g: Node3D, x: float, z: float, size: float, roll: float) -> void:
	w.decal(g, Vector3(x, 0.0, z), Vector3.UP, Vector2(size, size), "res://assets/textures/blood_decal.png",
			Color(0.62, 0.55, 0.55, 0.9), roll, 0.35)


func _place_props(w: Node3D, rooms_wanted: Array) -> void:
	for p: Array in PROPS:
		if not rooms_wanted.has(str(p[0])):
			continue
		var col := Vector3(p[5], p[6], p[7])
		w.prop(w.room(p[0]), str(p[1]), Vector3(p[2], 0.0, p[3]), float(p[4]), Vector3.ONE, col)


func _place_drawers(w: Node3D, room_wanted: String) -> void:
	for spec: Array in DRAWERS:
		if str(spec[0]) != room_wanted:
			continue
		var g: Node3D = w.room(spec[0])
		var pos := Vector3(spec[1], 0.0, spec[2])
		var yaw := float(spec[3])
		var inst: Node3D = w._add_glb(g, "prop_morgue_drawers", pos, Vector3(0.0, yaw, 0.0), Vector3.ONE,
				Vector3(2.9, 2.2, 0.9))
		if inst == null:
			continue
		if not bool(spec[4]):
			var drawer: Node3D = w._find_named(inst, "DrawerDoorOpen")
			if drawer != null:
				drawer.rotation = Vector3.ZERO
		w.compact(inst)
		inst.set_meta(&"static_prop", true)


func _build_south(w: Node3D) -> void:
	_place_props(w, ["c3_receiving", "c3_decon_entry", "c3_ward_two"])
	var bay: Node3D = w.room("c3_receiving")
	# the gurney somebody went over in a hurry
	w.prop(bay, "prop_gurney", Vector3(-2.5, 0.39, 20.4), 0.35, Vector3.ONE, Vector3.ZERO, Vector3(PI * 0.5, 0.0, 0.0))
	w.collider(bay, Vector3(-2.4, 0.39, 20.8), Vector3(1.9, 0.78, 1.15), "metal")
	# the dead arrival lift behind the player
	for side: float in [-0.52, 0.52]:
		w.box(bay, Vector3(-21.97, 1.2, 29.0 + side), Vector3(0.05, 2.4, 1.0), _m["olive"])
	w.box(bay, Vector3(-21.96, 2.47, 29.0), Vector3(0.07, 0.12, 2.3), _m["iron"])
	for z: float in [27.18, 30.82]:
		_pipe(w, bay, Vector3(-21.8, 2.72, z), Vector3(-5.4, 2.72, z), 0.055, _m["iron"])
	_drain(w, bay, -13.0, 29.0)
	_drain(w, bay, 0.0, 23.5)
	_stain(w, bay, -1.2, 21.6, 1.5, 0.8)
	# the escort team's field radio, still on, across the battens of their shut supply crate and facing the bay: its
	# transmit lamp answers Halloran as the player comes in
	w.hero_prop(bay, "radio", Vector3(-4.384, 0.19, 23.113), PI * 0.5, {"id": "c3_bay_radio"})

	var entry: Node3D = w.room("c3_decon_entry")
	_stain(w, entry, 2.3, 7.4, 1.4, 2.3)
	_drain(w, entry, -1.6, 9.4)
	# gate posts and the dead badge reader
	for sx: float in [-1.07, 1.07]:
		w.box(entry, Vector3(sx, 1.25, 6.34), Vector3(0.13, 2.5, 0.07), _m["olive"])
	w.box(entry, Vector3(1.32, 1.3, 6.34), Vector3(0.16, 0.26, 0.07), _m["iron"])

	var ward: Node3D = w.room("c3_ward_two")
	# crash rails at trolley height, broken at every doorway, and the pipe runs overhead
	for run: Array in [[-3.77, -40.0, -18.6], [-3.77, -16.4, -4.1], [-3.77, -1.9, 6.0], [3.77, -37.1, -15.1],
			[3.77, -12.9, 6.0]]:
		_pipe(w, ward, Vector3(run[0], 1.52, run[1]), Vector3(run[0], 1.52, run[2]), 0.026, _m["stainless"])
	for x: float in [-3.35, 3.35]:
		_pipe(w, ward, Vector3(x, 3.04, -39.8), Vector3(x, 3.04, 5.8), 0.07, _m["iron"])
	for z2: float in [2.5, -8.5, -19.5, -30.5]:
		_drain(w, ward, 0.0, z2)
		# curtain rail posts between the rows
		for x2: float in [-3.72, 3.72]:
			w.box(ward, Vector3(x2, 1.6, z2 - 2.2), Vector3(0.08, 3.2, 0.16), _m["stainless"])
	_stain(w, ward, 0.7, -4.4, 1.3, 1.9)
	_stain(w, ward, -1.5, -21.0, 1.7, 0.4)
	w.decal(ward, Vector3(-3.8, 1.7, -29.0), Vector3.RIGHT, Vector2(1.8, 1.1),
			"res://assets/textures/ward_inscriptions_0.png", Color(0.75, 0.72, 0.68, 0.9))


func _build_wings(w: Node3D) -> void:
	_place_props(w, ["c3_autopsy_west", "c3_biolab_east", "c3_cold_bypass"])
	_place_drawers(w, "c3_autopsy_west")
	_place_drawers(w, "c3_drawer_aisle")

	var cut: Node3D = w.room("c3_autopsy_west")
	# somebody worked on a casualty at the second table: the medkit still sits there, lid ajar
	w.hero_prop(cut, "medkit", Vector3(-11.55, 0.918, -6.49), 0.2, {"id": "c3_autopsy_medkit", "lid_deg": -58.0})
	# the washbay: a tiled stub wall, a long stainless trough, shower heads and standing water
	w.slab(cut, Vector3(-17.3, -0.3, 2.0), Vector3(-17.0, 3.0, 4.0), _m["wall"])
	w.box(cut, Vector3(-21.74, 0.86, 1.5), Vector3(0.48, 0.16, 3.6), _m["stainless"])
	for z: float in [-0.2, 1.5, 3.2]:
		w.box(cut, Vector3(-21.74, 0.39, z), Vector3(0.06, 0.78, 0.06), _m["stainless"])
		w.rod(cut, Vector3(-21.88, 1.9, z), 0.9, 0.022, _m["stainless"])
		w.rod(cut, Vector3(-21.72, 2.33, z), 0.3, 0.022, _m["stainless"], Vector3.RIGHT)
		w.rod(cut, Vector3(-21.56, 2.29, z), 0.06, 0.07, _m["iron"])
	w.collider(cut, Vector3(-21.74, 0.47, 1.5), Vector3(0.48, 0.94, 3.6), "metal")
	w.box(cut, Vector3(-20.0, 0.003, 1.9), Vector3(2.6, 0.004, 3.0), w.mats["water"])
	_drain(w, cut, -19.2, 1.2)
	_drain(w, cut, -13.8, -4.0)
	_stain(w, cut, -15.4, -3.0, 1.6, 0.9)
	_stain(w, cut, -11.2, -7.4, 1.2, 2.6)
	# the lab terminal on its stand against the south wall
	var term: Node3D = w._add_glb(cut, "prop_control_console", Vector3(-12.0, 0.0, 3.52), Vector3(0.0, PI, 0.0))
	if term != null:
		w._biolab_console_dress(term)
		w.compact(term)
		term.set_meta(&"static_prop", true)
	w.collider(cut, Vector3(-12.0, 0.56, 3.55), Vector3(1.72, 1.12, 0.82), "metal")
	if term != null:
		# the lab's dictation recorder on the console top, between the two CRT housings (which leave 0.34 m: it is the
		# compact model, 0.85 of the full deck), its transport toward the operator
		w.hero_prop(cut, "tape_deck", Vector3(-12.007, 1.103, 3.707), PI, {"id": "c3_lab_log", "item": "c3_i_tape",
				"scale": 0.85, "lines": ["c3_tape_power"]})
	_pipe(w, cut, Vector3(-21.7, 2.78, 3.7), Vector3(-4.4, 2.78, 3.7), 0.08, _m["iron"])
	_breaker(w, cut, "c3_breaker_a", "c3_i_breaker_a", Vector3(-19.8, 1.35, -12.0), 0.0)

	var aisle: Node3D = w.room("c3_drawer_aisle")
	_pipe(w, aisle, Vector3(-4.3, 2.52, -19.8), Vector3(-4.3, 2.52, -12.5), 0.05, _m["iron"])
	_drain(w, aisle, -5.2, -15.8)

	var lab: Node3D = w.room("c3_biolab_east")
	for spec: Array in PODS:
		var at := Vector3(spec[0], 0.0, spec[1])
		var breached := bool(spec[3])
		var pod: Node3D = w._add_glb(lab, "prop_bio_pod", at, Vector3(0.0, float(spec[2]), 0.0))
		if pod != null:
			# never compact(): glass, fluid and shell share one source material
			w._biolab_pod_dress(pod, breached)
			pod.set_meta(&"static_prop", true)
		w._add_cyl_blocker(lab, at + Vector3(0.0, 1.375, 0.0), 0.66, 2.75)
		# the feed line from the ceiling
		w.rod(lab, at + Vector3(0.0, 2.97, 0.0), 0.46, 0.06, _m["iron"])
		if breached:
			for k in 7:
				var a := float(k) * 2.4 + float(spec[0])
				var r := 0.78 + 0.07 * float(k % 3)
				w.box(lab, at + Vector3(cos(a) * r, 0.008, sin(a) * r), Vector3(0.12, 0.008, 0.07), _m["stainless"],
						Vector3(0.0, a * 1.7, 0.0))
	for z2: float in [-9.0, -27.2]:
		_pipe(w, lab, Vector3(5.0, 3.08, z2), Vector3(16.0, 3.08, z2), 0.09, _m["stainless"])
	_drain(w, lab, 13.1, -18.2)
	_drain(w, lab, 12.0, -23.0)
	_stain(w, lab, 14.8, -23.6, 1.8, 1.1)
	_stain(w, lab, 18.6, -19.4, 1.3, 2.8)
	_breaker(w, lab, "c3_breaker_b", "c3_i_breaker_b", Vector3(21.0, 1.35, -11.0), -PI * 0.5)

	var bypass: Node3D = w.room("c3_cold_bypass")
	# racking along the cold walls
	for y: float in [0.5, 1.25, 2.0]:
		w.box(bypass, Vector3(17.75, y, -31.0), Vector3(0.45, 0.04, 2.6), _m["iron"])
		w.box(bypass, Vector3(6.4, y, -39.47), Vector3(3.0, 0.04, 0.45), _m["iron"])
	for corner: Array in [[17.55, -29.8], [17.55, -32.2], [5.0, -39.27], [7.8, -39.27]]:
		w.box(bypass, Vector3(corner[0], 1.05, corner[1]), Vector3(0.05, 2.1, 0.05), _m["iron"])
	w.collider(bypass, Vector3(17.75, 1.05, -31.0), Vector3(0.5, 2.1, 2.6), "metal")
	_pipe(w, bypass, Vector3(4.4, 2.5, -37.0), Vector3(14.8, 2.5, -37.0), 0.08, _m["iron"])
	_pipe(w, bypass, Vector3(15.3, 2.5, -36.8), Vector3(15.3, 2.5, -28.6), 0.08, _m["iron"])
	_stain(w, bypass, 12.2, -38.0, 1.4, 0.2)
	# the brine bypass valve on the east wall south of the racking, its packing weeping; the box covers only its pipe,
	# inside the band the navigation bake keeps clear of the wall
	var valve: Node3D = w.hero_prop(bypass, "valve", Vector3(18.0, 0.0, -35.2), -PI * 0.5, {"id": "c3_bypass_valve",
			"leak": true, "collider": [[Vector3(0.0, 0.82, 0.095), Vector3(0.4, 1.64, 0.19)]]})
	if valve != null:
		# its riser carries on up off the bonnet flange, clipped to the wall, and tees into the overhead run
		w.rod(bypass, Vector3(17.835, 2.115, -35.2), 0.93, 0.08, _m["iron"])
		w.box(bypass, Vector3(17.93, 2.2, -35.2), Vector3(0.14, 0.08, 0.2), _m["iron"])
		_pipe(w, bypass, Vector3(17.835, 2.5, -35.2), Vector3(15.3, 2.5, -35.2), 0.08, _m["iron"])


func _build_north(w: Node3D) -> void:
	_place_props(w, ["c3_decon_chamber", "c3_b1_chute"])
	var decon: Node3D = w.room("c3_decon_chamber")
	var arch: Node3D = w.prop(decon, "prop_decon_arch", Vector3(0.0, 0.0, -47.8))
	if arch != null:
		arch.name = "DeconArch"
	for sx: float in [-1.68, 1.68]:
		w.collider(decon, Vector3(sx, 1.43, -47.8), Vector3(0.36, 2.86, 0.46), "metal")
	var console: Node3D = w._add_glb(decon, "prop_control_console", Vector3(3.4, 0.0, -50.5), Vector3(0.0, -PI * 0.5, 0.0))
	if console != null:
		w._biolab_console_dress(console)
		w.compact(console)
		console.set_meta(&"static_prop", true)
	w.collider(decon, Vector3(3.43, 0.56, -50.5), Vector3(0.82, 1.12, 1.72), "metal")
	# shower manifolds and their heads
	for x: float in [-4.2, 4.2]:
		_pipe(w, decon, Vector3(x, 3.55, -54.9), Vector3(x, 3.55, -41.2), 0.06, _m["stainless"])
		for k in 5:
			var z := -53.0 + 2.6 * float(k)
			w.rod(decon, Vector3(x, 3.4, z), 0.24, 0.025, _m["stainless"])
			w.rod(decon, Vector3(x, 3.26, z), 0.05, 0.09, _m["iron"])
	for dz: float in [-44.5, -47.8, -51.5]:
		_drain(w, decon, 0.0, dz)
	# vent grilles where the purge gas comes in
	for v: Array in [[-5.97, -45.0, 0.06, 0.8], [5.97, -52.0, 0.06, 0.8]]:
		for k2 in 5:
			w.box(decon, Vector3(v[0], 2.28 + 0.11 * float(k2), v[1]), Vector3(v[2], 0.05, v[3]), _m["iron"])
	w.box(decon, Vector3(0.0, 3.45, -55.78), Vector3(1.6, 0.4, 0.05), _m["iron"])
	var hazard := StandardMaterial3D.new()
	hazard.albedo_texture = w._tex_hazard()
	hazard.roughness = 0.62
	w._floor_quad(decon, Vector3(0.0, 0.006, -40.75), Vector2(2.4, 0.28), 0.0, hazard)
	w._floor_quad(decon, Vector3(0.0, 0.006, -55.35), Vector2(2.6, 0.28), 0.0, hazard)
	_stain(w, decon, -2.4, -51.4, 1.9, 0.6)

	var chute: Node3D = w.room("c3_b1_chute")
	# furnace glow through floor gratings, and the fat lagged pipes going down to the plant
	if not _glow.has("ember"):
		_glow["ember"] = w.emissive(Color(1.0, 0.36, 0.07), 1.5)
	for gx: float in [-3.3, 3.3]:
		w.box(chute, Vector3(gx, 0.004, -63.4), Vector3(0.7, 0.006, 5.0), _glow["ember"])
		for k3 in 12:
			w.box(chute, Vector3(gx, 0.014, -65.7 + 0.42 * float(k3)), Vector3(0.74, 0.014, 0.09), _m["iron"])
	for px: float in [-3.65, 3.65]:
		_pipe(w, chute, Vector3(px, 2.3, -69.8), Vector3(px, 2.3, -56.3), 0.22, _m["iron"])
		_pipe(w, chute, Vector3(px, 1.72, -69.8), Vector3(px, 1.72, -56.3), 0.09, w.mats["rust"])
		for k4 in 4:
			w.box(chute, Vector3(px, 2.3, -68.0 + 3.4 * float(k4)), Vector3(0.52, 0.52, 0.09), w.mats["rust"])
	for fx: float in [-1.1, 1.1]:
		w.box(chute, Vector3(fx, 1.2, -69.97), Vector3(0.16, 2.4, 0.07), _m["iron"])
	# the lift's call plate and [E] button inside the car
	w.box(chute, Vector3(1.18, 1.32, -71.8), Vector3(0.04, 0.42, 0.30), _m["olive"])
	w.rod(chute, Vector3(1.15, 1.32, -71.8), 0.03, 0.045, w.mats["brass"], Vector3.RIGHT)


## The cabinet of a breaker, `pos` on the wall, facing along `yaw`.
## A wall breaker on the wall face at `wall_pos`: the hero cabinet (its lever thrown by `item_id`, its door folded back
## along the wall) or, while that GLB is not imported, the primitive panel. Either way the ceiling conduit comes down
## 0.06 m off the wall into the riser hub. The cabinet's box is 0.1 m deep: the camera stays clear of its door edge and
## the box stays inside the band the navigation bake keeps clear of the wall.
func _breaker(w: Node3D, g: Node3D, hero_id: String, item_id: String, wall_pos: Vector3, yaw: float) -> void:
	var basis := Basis(Vector3.UP, yaw)
	var hero: Node3D = w.hero_prop(g, "breaker", wall_pos, yaw, {"id": hero_id, "item": item_id,
			"collider": [[Vector3(0.015, 0.03, 0.05), Vector3(0.66, 1.12, 0.1)]]})
	if hero == null:
		_breaker_panel(w, g, wall_pos + basis * Vector3(0.0, 0.0, 0.06), yaw)
		return
	w.rod(g, wall_pos + basis * Vector3(0.0, 1.05, 0.06), 1.24, 0.035, _m["iron"])


func _breaker_panel(w: Node3D, g: Node3D, pos: Vector3, yaw: float) -> void:
	var basis := Basis(Vector3.UP, yaw)
	var turned := Vector3(0.0, yaw, 0.0)
	w.box(g, pos, Vector3(0.62, 0.86, 0.12), _m["olive"], turned)
	w.box(g, pos + basis * Vector3(0.0, 0.0, 0.066), Vector3(0.46, 0.60, 0.016), _m["iron"], turned)
	w.rod(g, pos + basis * Vector3(0.0, 0.06, 0.11), 0.30, 0.022, w.mats["brass"])
	w.box(g, pos + basis * Vector3(0.0, 0.21, 0.11), Vector3(0.16, 0.05, 0.05), _m["iron"], turned)
	if not _glow.has("red"):
		_glow["red"] = w.emissive(LAMP_COLORS["red"], 1.7)
	w.box(g, pos + basis * Vector3(0.18, 0.34, 0.072), Vector3(0.06, 0.06, 0.02), _glow["red"], turned)
	# the conduit up to the ceiling
	w.rod(g, pos + Vector3(0.0, 1.05, 0.0), 1.24, 0.035, _m["iron"])


# ---- doors and item visuals -------------------------------------------------------------------------------------------

func _build_fittings(w: Node3D) -> void:
	for spec: Dictionary in doors():
		var d: CampaignDoor = w.make_door(str(spec["room"]), spec)
		d.set_meta(&"initial", float(spec.get("initial", 0.0)))
		if d.door_id == "c3_d_bio_gate":
			_barred_gate(w, d)
		else:
			_slide_leaves(w, d, float(spec["width"]), float(spec["height"]))
		d.set_fraction(float(spec.get("initial", 0.0)))
	for spec2: Dictionary in items():
		var it: CampaignInteractable = w.make_item(str(spec2["room"]), spec2)
		_item_visual(w, it)


## Merged mesh from [[Mesh, Transform3D], ...] under one material.
func _merged(parent: Node3D, parts: Array, mat: Material, node_name: String) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Array in parts:
		st.append_from(p[0], 0, p[1])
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


static func _cm(radius: float, height: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = 8
	m.rings = 1
	return m


static func _at(pos: Vector3, rot := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(rot), pos)


## Painted-steel doors that part into the wall, two draws a leaf.
func _slide_leaves(w: Node3D, d: CampaignDoor, width: float, height: float) -> void:
	var half := width * 0.5
	for side: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.set_meta("no_batch", true)
		d.add_child(leaf)
		var cx := side * half * 0.5
		var plate: Array = [[_bm(Vector3(half, height, 0.07)), _at(Vector3(cx, height * 0.5, 0.0))]]
		var trim: Array = [
			[_bm(Vector3(0.045, height, 0.095)), _at(Vector3(side * 0.024, height * 0.5, 0.0))],
			[_bm(Vector3(half, 0.07, 0.095)), _at(Vector3(cx, 0.035, 0.0))],
		]
		for face: float in [-1.0, 1.0]:
			plate.append([_bm(Vector3(half - 0.2, height * 0.30, 0.016)), _at(Vector3(cx, height * 0.27, face * 0.042))])
			plate.append([_bm(Vector3(half - 0.2, height * 0.36, 0.016)), _at(Vector3(cx, height * 0.72, face * 0.042))])
			for y: float in [0.16, height * 0.49, height - 0.1]:
				for i in 5:
					trim.append([_cm(0.015, 0.014), _at(Vector3(cx - half * 0.4 + half * 0.2 * float(i), y, face * 0.042),
							Vector3(PI * 0.5, 0.0, 0.0))])
		_merged(leaf, plate, _m["olive"], "Plate")
		_merged(leaf, trim, _m["iron"], "Trim")
		d.add_leaf(leaf, Transform3D(Basis(), Vector3(side * half * 1.03, 0.0, 0.0)))
		var sb := d.add_blocker(Vector3(cx, height * 0.5, 0.0), Vector3(half - 0.01, height, 0.12), "metal")
		sb.set_meta(&"leaf_blocker", true)
	d.pass_at = 0.9


## The barred Bio-Lab security gate: you can see the dark ward through it.
func _barred_gate(w: Node3D, d: CampaignDoor) -> void:
	for side: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.set_meta("no_batch", true)
		leaf.position = Vector3(side, 0.0, 0.0)
		leaf.rotation.y = 0.0 if side < 0.0 else PI
		var parts: Array = []
		for i in 8:
			parts.append([_cm(0.016, 2.38), _at(Vector3(0.07 + 0.125 * float(i), 1.21, 0.0))])
		for y: float in [0.09, 0.95, 1.35, 2.37]:
			parts.append([_bm(Vector3(0.99, 0.06, 0.045)), _at(Vector3(0.5, y, 0.0))])
		for x: float in [0.025, 0.975]:
			parts.append([_bm(Vector3(0.05, 2.4, 0.055)), _at(Vector3(x, 1.2, 0.0))])
		parts.append([_bm(Vector3(0.12, 0.2, 0.08)), _at(Vector3(0.91, 1.15, 0.0))])
		_merged(leaf, parts, _m["iron"], "Bars")
		d.add_child(leaf)
		var swing := 1.65 if side < 0.0 else PI - 1.65
		d.add_leaf(leaf, Transform3D(Basis(Vector3.UP, swing), leaf.position))
	d.add_blocker(Vector3(0.0, 1.2, 0.0), Vector3(2.0, 2.4, 0.10), "metal", true)


func _model(w: Node3D, key: String) -> Node3D:
	if not w.glbs.has(key):
		return null
	return (w.glbs[key] as PackedScene).instantiate() as Node3D


func _item_visual(w: Node3D, it: CampaignInteractable) -> void:
	var holder := Node3D.new()
	holder.set_meta("no_batch", true)
	it.add_child(holder)
	var shown := false
	match it.item_kind:
		"pickup_key":
			# the badge clipped to the escort's chest rig
			var card := MeshInstance3D.new()
			card.mesh = _bm(Vector3(0.086, 0.054, 0.006))
			card.material_override = w.emissive(Color(0.35, 0.80, 1.0), 0.9)
			card.position = Vector3(-0.06, 0.04, -0.08)
			card.rotation = Vector3(-0.25, 0.1, 0.18)
			holder.add_child(card)
			shown = true
		"pickup_ammo":
			var ammo := _model(w, "ammo_box")
			if ammo != null:
				ammo.position = Vector3(0.0, -0.12, 0.0)
				ammo.rotation.y = 0.35
				holder.add_child(ammo)
				w.compact(ammo)
				shown = true
		"pickup_firearm":
			var smg := it.item_id == "c3_i_mp5"
			var gun := _model(w, "weapon_mp5" if smg else "weapon_shotgun")
			if gun != null:
				var arms: Node3D = w._find_named(gun, "ShotgunArms")
				if arms != null:
					arms.get_parent().remove_child(arms)
					arms.free()
				# laid on its side on the crate lid, which is 0.12 below the item's centre
				var yaw := 0.12 if smg else PI * 0.5
				gun.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, PI * 0.5), Vector3(0.0, -0.075, 0.0))
				holder.add_child(gun)
				w.compact(gun)
				shown = true
		"pickup_throwable":
			for i in 3:
				var can := _model(w, "weapon_grenade_shock")
				if can == null:
					continue
				can.position = Vector3(-0.09 + 0.09 * float(i), -0.048, 0.03 * float(i % 2))
				can.rotation.y = 0.9 * float(i)
				holder.add_child(can)
				w.compact(can)
				shown = true
	if shown:
		it.visual = holder
		it.hide_when_spent = true
	else:
		it.remove_child(holder)
		holder.free()
