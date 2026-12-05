extends ChapterDef
## Chapter 5: SURFACE (Fort Blackwood, ground level). The campaign finale and the first time outdoors.
##
## Surface Shaft Airlock -> Fort Armory and CO's office -> Inner Courtyard and K9 run -> Sally Port (MG nest in the
## gatehouse; the override opens the blast gate and looses the Siege Brute) -> Frozen LZ: a 60 s extraction holdout.
##
## +X is east, -Z is north: the player rides up in the south and walks north to the landing zone.
## Walls, floors, ceilings, colliders and sandbags are plain tables so seams, clearances and light budgets can be checked
## from the data. Every masonry piece is cut to <= PIECE metres (the 8 m mesh-span budget).

const GLB_PATHS := [
	"res://assets/models/watchtower_aaa.glb", "res://assets/models/sawmill_shed_aaa.glb",
	"res://assets/models/sawmill_log_stack.glb", "res://assets/models/winter_pine.glb",
	"res://assets/models/dead_winter_tree.glb", "res://assets/models/fir_tree.glb",
	"res://assets/models/fallen_spruce.glb", "res://assets/models/coast_rocks.glb",
	"res://assets/models/rubble_boulder.glb", "res://assets/models/prop_breach_gate.glb",
	"res://assets/models/prop_control_console.glb", "res://assets/models/evidence_chest_aaa.glb",
	"res://assets/models/military_crate.glb", "res://assets/models/wooden_crate.glb",
	"res://assets/models/ammo_box.glb", "res://assets/models/drawer_cabinet.glb",
	"res://assets/models/medical_box.glb", "res://assets/models/caged_sconce.glb",
	"res://assets/models/hanging_industrial_lamp.glb", "res://assets/models/weapon_rifle.glb",
	"res://assets/models/weapon_magnum.glb", "res://assets/models/weapon_garand.glb",
	"res://assets/models/weapon_m249.glb", "res://assets/models/weapon_grenade_frag.glb",
	"res://assets/models/weapon_grenade_molotov.glb", "res://assets/models/prop_campaign_shroud_seated.glb",
	"res://assets/models/prop_campaign_shroud_floor.glb",
]

const PIECE := 7.6
## Widest a hand-gathered outdoor mesh may grow (the 8 m mesh-span budget).
const SPAN := 7.8

const MOON_FORWARD := 0.78
const MOON_COMPAT := 0.52
## Where the moon hangs: the direction environment()'s "moon_rot" light comes from.
const MOON_DIR := Vector3(-0.389, 0.559, 0.732)

const FLARE_AT := Vector3(0.0, 0.0, -44.0)
const HOLDOUT := "c5_lz_holdout"
const EVAC_BEAT := 4.5

## Room boxes [x0, x1, z0, z1]. First listed room that holds a point wins.
const ROOM_BOXES := {
	"c5_airlock": [[-4.3, 4.3, 59.7, 72.3], [-1.6, 1.6, 72.0, 75.3]],
	"c5_armory": [[-13.3, 13.3, 39.4, 60.0]],
	"c5_kennel_yard": [[-16.6, 16.6, 5.4, 40.0]],
	"c5_gatehouse": [[6.0, 14.3, -16.3, -1.7]],
	"c5_sally_port": [[-16.6, 6.3, -20.6, 6.0]],
	"c5_frozen_lz": [[-20.6, 20.6, -62.6, -20.0]],
}

const OUTDOOR_ROOMS := ["c5_kennel_yard", "c5_sally_port", "c5_frozen_lz"]

const ZONE_NAMES := {
	"c5_airlock": "Surface Shaft Airlock", "c5_armory": "Fort Blackwood Armory", "c5_kennel_yard": "Inner Courtyard",
	"c5_gatehouse": "Sally Port Gatehouse", "c5_sally_port": "Sally Port", "c5_frozen_lz": "Frozen Landing Zone",
}

## [room, x0, z0, x1, z1, material] (top face at y = 0; the short entries are the sills under every doorway)
const FLOORS := [
	["c5_airlock", -1.4, 72.3, 1.4, 75.0, "steel"], ["c5_airlock", -1.2, 72.0, 1.2, 72.3, "steel"],
	["c5_airlock", -4.0, 60.0, 4.0, 72.0, "slab"], ["c5_airlock", -1.2, 59.7, 1.2, 60.0, "slab"],
	["c5_armory", -13.0, 40.0, 13.0, 59.7, "slab"], ["c5_armory", -1.3, 39.4, 1.3, 40.0, "slab"],
	["c5_kennel_yard", -16.0, 6.0, -3.0, 39.4, "snow"], ["c5_kennel_yard", -3.0, 6.0, 3.0, 39.4, "mud"],
	["c5_kennel_yard", 3.0, 6.0, 16.0, 39.4, "snow"], ["c5_kennel_yard", -11.8, 5.4, -8.2, 6.0, "mud"],
	["c5_sally_port", -16.0, -20.0, -9.0, 5.4, "snow"], ["c5_sally_port", -9.0, -20.0, -1.4, 5.4, "mud"],
	["c5_sally_port", -1.4, -20.0, 6.0, 5.4, "snow"], ["c5_sally_port", -6.9, -20.6, -3.1, -20.0, "mud"],
	["c5_gatehouse", 6.0, -16.0, 14.0, -2.0, "planks"],
	["c5_frozen_lz", -20.0, -62.0, -6.0, -48.2, "snow"], ["c5_frozen_lz", -6.0, -62.0, 6.0, -48.2, "snow"],
	["c5_frozen_lz", 6.0, -62.0, 20.0, -48.2, "snow"], ["c5_frozen_lz", -20.0, -48.2, -6.0, -41.3, "snow"],
	["c5_frozen_lz", -6.0, -48.2, 6.0, -41.3, "mud"], ["c5_frozen_lz", 6.0, -48.2, 20.0, -41.3, "snow"],
	["c5_frozen_lz", -20.0, -41.3, 20.0, -20.6, "snow"],
]

## [room, x0, z0, x1, z1, height, material]
const CEILINGS := [
	["c5_airlock", -1.4, 72.3, 1.4, 75.0, 2.8, "steel"], ["c5_airlock", -4.0, 60.0, 4.0, 72.0, 3.2, "rough"],
	["c5_armory", -13.0, 40.0, 13.0, 59.7, 3.4, "rough"], ["c5_gatehouse", 6.3, -16.0, 14.0, -2.0, 3.4, "planks"],
]

## Walls thin in x: [room, x0, x1, z_from, z_to, top, material, [[from, to, head, sill]], crenellated]
const WALLS_NS := [
	["c5_airlock", -1.6, -1.4, 72.3, 75.0, 3.1, "steel", [], false],
	["c5_airlock", 1.4, 1.6, 72.3, 75.0, 3.1, "steel", [], false],
	["c5_airlock", -4.3, -4.0, 60.0, 72.0, 3.5, "rough", [], false],
	["c5_airlock", 4.0, 4.3, 60.0, 72.0, 3.5, "rough", [], false],
	["c5_armory", -13.3, -13.0, 40.0, 59.7, 3.7, "brick", [], false],
	["c5_armory", 13.0, 13.3, 40.0, 59.7, 3.7, "brick", [], false],
	["c5_armory", 7.6, 7.9, 43.0, 53.0, 3.7, "brick", [[46.8, 49.2, 2.5, 0.0]], false],
	["c5_kennel_yard", -16.6, -16.0, 6.0, 39.4, 5.2, "stone", [], true],
	["c5_kennel_yard", 16.0, 16.6, 6.0, 39.4, 5.2, "stone", [], true],
	["c5_sally_port", -16.6, -16.0, -20.0, 5.4, 5.2, "stone", [], true],
	["c5_sally_port", 6.0, 6.3, -20.0, 5.4, 5.2, "stone", [[-13.2, -8.0, 2.4, 1.0], [-6.0, -3.4, 2.6, 0.0]], true],
	["c5_gatehouse", 14.0, 14.3, -16.0, -2.0, 3.7, "brick", [], false],
	["c5_frozen_lz", -20.6, -20.0, -62.6, -20.6, 5.2, "stone", [], true],
	["c5_frozen_lz", 20.0, 20.6, -62.6, -20.6, 5.2, "stone", [], true],
]

## Walls thin in z: [room, z0, z1, x_from, x_to, top, material, [[from, to, head, sill]], crenellated]
const WALLS_EW := [
	["c5_airlock", 75.0, 75.3, -1.6, 1.6, 3.1, "steel", [], false],
	["c5_airlock", 72.0, 72.3, -4.3, 4.3, 3.5, "rough", [[-1.2, 1.2, 2.6, 0.0]], false],
	["c5_armory", 59.7, 60.0, -13.3, 13.3, 3.7, "brick", [[-1.2, 1.2, 2.6, 0.0]], false],
	["c5_armory", 42.7, 43.0, 7.6, 13.0, 3.7, "brick", [], false],
	["c5_armory", 53.0, 53.3, 7.6, 13.0, 3.7, "brick", [], false],
	["c5_armory", 39.4, 40.0, -16.6, 16.6, 5.4, "stone", [[-1.3, 1.3, 2.8, 0.0]], true],
	["c5_kennel_yard", 5.4, 6.0, -16.6, 16.6, 5.2, "stone", [[-11.8, -8.2, 3.6, 0.0]], true],
	["c5_gatehouse", -2.0, -1.7, 6.3, 14.3, 3.7, "brick", [], false],
	["c5_gatehouse", -16.3, -16.0, 6.3, 14.3, 3.7, "brick", [], false],
	["c5_sally_port", -20.6, -20.0, -20.6, 20.6, 6.0, "stone", [[-6.9, -3.1, 4.2, 0.0]], true],
	["c5_frozen_lz", -62.6, -62.0, -20.0, 20.0, 4.5, "stone", [], true],
]

## Static colliders that are not masonry: [room ("" = the never-culled landmarks), x, y, z, sx, sy, sz, surface, yaw]
const SOLIDS := [
	# airlock
	["c5_airlock", -3.6, 0.25, 63.0, 0.50, 0.50, 2.0, "metal", 0.0],
	["c5_airlock", -3.75, 0.94, 66.0, 0.49, 1.88, 1.14, "metal", 0.0],
	["c5_airlock", -3.75, 0.94, 67.3, 0.49, 1.88, 1.14, "metal", 0.0],
	["c5_airlock", 3.5, 0.095, 70.0, 0.62, 0.19, 1.15, "wood", 0.0],
	# armory
	["c5_armory", -6.0, 1.7, 50.0, 0.6, 3.4, 0.6, "stone", 0.0],
	["c5_armory", 2.0, 1.7, 50.0, 0.6, 3.4, 0.6, "stone", 0.0],
	["c5_armory", -12.6, 0.45, 52.0, 0.8, 0.9, 2.4, "wood", 0.0],
	["c5_armory", -12.5, 0.095, 54.4, 0.62, 0.19, 1.15, "wood", 0.0],
	["c5_armory", -12.55, 0.095, 49.6, 0.62, 0.19, 1.15, "wood", 0.0],
	["c5_armory", -12.72, 1.0, 45.5, 0.55, 2.0, 3.0, "metal", 0.0],
	["c5_armory", 10.0, 1.0, 59.4, 3.0, 2.0, 0.55, "metal", 0.0],
	["c5_armory", -11.4, 0.94, 40.28, 1.14, 1.88, 0.49, "metal", 0.0],
	["c5_armory", -9.9, 0.94, 40.26, 1.14, 1.88, 0.49, "metal", 0.0],
	["c5_armory", -8.6, 0.94, 40.26, 1.14, 1.88, 0.49, "metal", 0.0],
	["c5_armory", 12.74, 0.94, 56.5, 0.49, 1.88, 1.14, "metal", 0.0],
	["c5_armory", 4.0, 0.43, 56.0, 2.2, 0.86, 1.2, "wood", 0.0],
	["c5_armory", -2.0, 0.35, 55.0, 1.2, 0.7, 0.7, "wood", 0.0],
	["c5_armory", -8.0, 0.35, 48.0, 0.9, 0.7, 0.8, "wood", 0.0],
	["c5_armory", 11.2, 0.39, 45.0, 1.4, 0.78, 0.8, "wood", 0.0],
	["c5_armory", 8.8, 0.38, 52.55, 1.62, 0.76, 0.78, "wood", 0.0],
	["c5_armory", 12.74, 0.94, 43.9, 0.49, 1.88, 1.14, "metal", 0.0],
	# inner courtyard
	["c5_kennel_yard", 15.25, 0.55, 19.2, 1.3, 1.1, 1.5, "wood", 0.0],
	["c5_kennel_yard", 15.25, 0.55, 32.8, 1.3, 1.1, 1.5, "wood", 0.0],
	["c5_kennel_yard", -14.5, 2.0, 8.5, 0.5, 4.0, 0.5, "wood", 0.0],
	["c5_kennel_yard", 14.5, 1.5, 8.5, 0.6, 3.0, 0.6, "wood", 0.0],
	["c5_kennel_yard", -14.8, 0.6, 20.0, 1.7, 1.2, 2.3, "stone", 0.0],
	["c5_kennel_yard", 14.2, 0.6, 37.6, 1.7, 1.2, 2.0, "stone", 0.0],
	["", -14.95, 1.5, 32.65, 0.45, 3.0, 0.45, "wood", 0.0], ["", -9.45, 1.5, 32.65, 0.45, 3.0, 0.45, "wood", 0.0],
	["", -14.95, 1.5, 38.15, 0.45, 3.0, 0.45, "wood", 0.0], ["", -9.45, 1.5, 38.15, 0.45, 3.0, 0.45, "wood", 0.0],
	["c5_kennel_yard", -5.3, 0.095, 23.35, 1.15, 0.19, 0.62, "wood", 0.0],
	["c5_kennel_yard", 3.0, 0.17, 29.5, 0.82, 0.34, 0.41, "wood", 0.0],
	["c5_kennel_yard", 9.2, 0.17, 13.5, 0.82, 0.34, 0.41, "wood", 0.0],
	["c5_sally_port", -12.0, 0.095, -10.6, 1.15, 0.19, 0.62, "wood", 0.0],
	["c5_sally_port", 1.4, 0.17, -10.5, 0.82, 0.34, 0.41, "wood", 0.0],
	# sally port and gatehouse
	["c5_sally_port", 0.0, 2.0, 2.5, 0.5, 4.0, 0.5, "wood", 0.0],
	["c5_sally_port", 4.6, 1.4, 3.8, 0.45, 2.8, 0.45, "wood", 0.0],
	["c5_sally_port", -12.0, 0.5, -2.0, 1.2, 1.0, 1.2, "metal", 0.0],
	["c5_sally_port", 2.0, 0.5, -14.0, 1.2, 1.0, 1.2, "metal", 0.0],
	["c5_sally_port", -7.5, 3.0, -19.75, 1.0, 6.0, 0.5, "stone", 0.0],
	["c5_sally_port", -2.5, 3.0, -19.75, 1.0, 6.0, 0.5, "stone", 0.0],
	["c5_gatehouse", 13.54, 0.56, -9.0, 0.84, 1.12, 1.72, "metal", 0.0],
	["c5_gatehouse", 12.6, 0.4, -3.0, 1.4, 0.8, 0.8, "wood", 0.0],
	["c5_gatehouse", 13.72, 0.94, -4.4, 0.49, 1.88, 1.14, "metal", 0.0],
	["c5_gatehouse", 8.5, 0.095, -15.65, 1.15, 0.19, 0.62, "wood", 0.0],
	["c5_gatehouse", 10.0, 0.095, -15.65, 1.15, 0.19, 0.62, "wood", 0.0],
	# frozen landing zone
	["c5_frozen_lz", -15.5, 1.65, -27.0, 6.7, 3.3, 7.1, "wood", 0.0],
	["c5_frozen_lz", -15.8, 0.45, -57.5, 6.0, 0.9, 4.2, "stone", 0.0],
	["c5_frozen_lz", 16.5, 0.45, -33.0, 6.0, 0.9, 4.2, "stone", 0.0],
	["c5_frozen_lz", -6.8, 0.6, -35.5, 1.7, 1.2, 2.3, "stone", 0.0],
	["c5_frozen_lz", 9.0, 0.6, -38.0, 1.7, 1.2, 2.3, "stone", 0.0],
	["c5_frozen_lz", -10.0, 0.6, -50.0, 1.7, 1.2, 2.3, "stone", 0.0],
	["c5_frozen_lz", 7.0, 0.6, -52.0, 1.7, 1.2, 2.3, "stone", 0.0],
	["c5_frozen_lz", 8.0, 0.45, -32.0, 6.6, 0.9, 0.9, "wood", 0.3],
	["c5_frozen_lz", -15.5, 0.45, -40.0, 6.6, 0.9, 0.9, "wood", 1.5708],
	["c5_frozen_lz", 13.0, 0.6, -45.0, 2.2, 1.2, 4.6, "wood", 0.0],
	["c5_frozen_lz", -18.8, 1.4, -48.0, 0.45, 2.8, 0.45, "wood", 0.0],
	["c5_frozen_lz", -18.8, 1.4, -37.0, 0.45, 2.8, 0.45, "wood", 0.0],
	["c5_frozen_lz", 18.8, 1.4, -43.0, 0.45, 2.8, 0.45, "wood", 0.0],
	["c5_frozen_lz", -5.5, 1.4, -60.8, 0.45, 2.8, 0.45, "wood", 0.0],
	["c5_frozen_lz", 0.0, 0.36, -44.0, 1.2, 0.72, 0.66, "wood", 0.0],
	["c5_frozen_lz", -3.2, 0.4, -46.1, 1.3, 0.8, 1.7, "wood", 0.0],
	["", 12.75, 1.5, -59.25, 0.45, 3.0, 0.45, "wood", 0.0], ["", 18.25, 1.5, -59.25, 0.45, 3.0, 0.45, "wood", 0.0],
	["", 12.75, 1.5, -53.75, 0.45, 3.0, 0.45, "wood", 0.0], ["", 18.25, 1.5, -53.75, 0.45, 3.0, 0.45, "wood", 0.0],
]

## Sandbag walls: [room, x0, z0, x1, z1, courses]
const SANDBAGS := [
	["c5_kennel_yard", -6.0, 23.75, -2.0, 24.25, 5], ["c5_kennel_yard", 2.0, 29.75, 6.0, 30.25, 5],
	["c5_kennel_yard", -14.0, 16.75, -11.0, 17.25, 5], ["c5_kennel_yard", -2.0, 13.75, 3.0, 14.25, 5],
	["c5_kennel_yard", 8.0, 13.75, 11.0, 14.25, 5],
	["c5_sally_port", -13.5, -10.25, -10.5, -9.75, 5], ["c5_sally_port", 0.0, -10.25, 3.0, -9.75, 5],
	["c5_sally_port", -9.5, -15.25, -6.5, -14.75, 5],
	["c5_gatehouse", 6.45, -13.0, 7.35, -8.2, 6],
	["c5_frozen_lz", -7.0, -48.25, -4.0, -47.75, 4], ["c5_frozen_lz", 4.0, -40.25, 7.0, -39.75, 4],
]

## Snow drifted against the walls (no collision): [room, x0, z0, x1, z1, inward x, inward z, height]
const DRIFTS := [
	["c5_kennel_yard", -16.0, 6.2, -16.0, 31.6, 1.0, 0.0, 0.38], ["c5_kennel_yard", 16.0, 6.2, 16.0, 17.6, -1.0, 0.0, 0.34],
	["c5_kennel_yard", 16.0, 34.4, 16.0, 39.2, -1.0, 0.0, 0.34], ["c5_kennel_yard", -7.2, 6.0, 15.8, 6.0, 0.0, 1.0, 0.32],
	["c5_kennel_yard", 3.4, 39.4, 15.8, 39.4, 0.0, -1.0, 0.30], ["c5_kennel_yard", -8.6, 39.4, -3.4, 39.4, 0.0, -1.0, 0.30],
	["c5_sally_port", -16.0, -19.8, -16.0, 5.2, 1.0, 0.0, 0.38], ["c5_sally_port", -15.8, 5.4, -12.8, 5.4, 0.0, -1.0, 0.30],
	["c5_sally_port", -7.4, 5.4, 5.8, 5.4, 0.0, -1.0, 0.30], ["c5_sally_port", -15.8, -20.0, -9.0, -20.0, 0.0, 1.0, 0.30],
	["c5_sally_port", 0.0, -20.0, 5.8, -20.0, 0.0, 1.0, 0.30],
	["c5_frozen_lz", -20.0, -61.8, -20.0, -20.8, 1.0, 0.0, 0.46], ["c5_frozen_lz", 20.0, -61.8, 20.0, -20.8, -1.0, 0.0, 0.46],
	["c5_frozen_lz", -19.8, -62.0, 19.8, -62.0, 0.0, 1.0, 0.50], ["c5_frozen_lz", -19.8, -20.6, -9.0, -20.6, 0.0, -1.0, 0.36],
	["c5_frozen_lz", -1.0, -20.6, 19.8, -20.6, 0.0, -1.0, 0.36],
]

## Ceiling lamps indoors: [room, x, y, z, ceiling, colour, energy_forward, energy_compat, range]
const LAMPS := [
	["c5_airlock", 0.0, 2.96, 69.0, 3.2, "cool", 0.70, 0.90, 4.6],
	["c5_airlock", 0.0, 2.96, 62.5, 3.2, "red", 0.55, 0.75, 4.2],
	["c5_airlock", 0.0, 2.56, 73.8, 2.8, "warm", 0.45, 0.65, 2.8],
	["c5_armory", -9.0, 3.16, 56.0, 3.4, "cool", 0.75, 0.95, 5.0],
	["c5_armory", -9.0, 3.16, 46.0, 3.4, "cool", 0.75, 0.95, 5.0],
	["c5_armory", 0.0, 3.16, 53.0, 3.4, "warm", 0.80, 1.00, 5.6],
	["c5_armory", 0.0, 3.16, 43.5, 3.4, "cool", 0.60, 0.80, 4.5],
	["c5_armory", 9.6, 3.16, 56.5, 3.4, "cool", 0.55, 0.75, 4.5],
	["c5_armory", 10.4, 3.16, 48.0, 3.4, "warm", 0.60, 0.80, 4.2],
	["c5_gatehouse", 13.4, 3.16, -13.8, 3.4, "red", 0.45, 0.65, 3.0],
]

## Caged sconces: [room, x, y (of the lamp), z (the wall face), yaw (out of the wall), energy_forward, energy_compat, range]
const SCONCES := [
	["c5_kennel_yard", -2.4, 2.55, 39.4, PI, 1.00, 1.25, 4.5], ["c5_kennel_yard", 2.4, 2.55, 39.4, PI, 1.00, 1.25, 4.5],
	["c5_kennel_yard", -12.6, 2.55, 6.0, 0.0, 0.90, 1.15, 4.5], ["c5_kennel_yard", -7.4, 2.55, 6.0, 0.0, 0.90, 1.15, 4.5],
	["c5_sally_port", -8.2, 2.80, -20.0, 0.0, 1.00, 1.25, 4.5], ["c5_sally_port", -1.8, 2.80, -20.0, 0.0, 1.00, 1.25, 4.5],
	["c5_sally_port", -16.0, 2.80, -6.0, PI * 0.5, 0.80, 1.05, 4.5],
	["c5_frozen_lz", -5.0, 4.75, -20.6, PI, 1.10, 1.40, 6.0],
]

const LAMP_COLORS := {
	"cool": Color(0.70, 0.83, 1.0), "red": Color(1.0, 0.10, 0.05), "warm": Color(1.0, 0.72, 0.42),
	"flare": Color(1.0, 0.09, 0.04), "green": Color(0.35, 1.0, 0.55),
}

## Visual props: [room, model, x, y, z, yaw, scale]. Their collision, where they have any, is in SOLIDS.
const PROPS := [
	["c5_airlock", "drawer_cabinet", -3.75, 0.0, 66.0, PI * 0.5, 1.0],
	["c5_airlock", "drawer_cabinet", -3.75, 0.0, 67.3, PI * 0.5, 1.0],
	["c5_airlock", "military_crate", 3.5, 0.0, 70.0, PI * 0.5, 1.0],
	["c5_airlock", "medical_box", -3.6, 0.50, 62.6, PI * 0.5, 1.0],
	["c5_airlock", "prop_campaign_shroud_seated", 3.75, 0.0, 64.0, -PI * 0.5, 1.0],
	["c5_armory", "military_crate", -12.5, 0.0, 54.4, PI * 0.5, 1.0],
	["c5_armory", "military_crate", -12.55, 0.0, 49.6, PI * 0.5, 1.0],
	["c5_armory", "drawer_cabinet", -9.9, 0.0, 40.26, 0.0, 1.0],
	["c5_armory", "drawer_cabinet", -8.6, 0.0, 40.26, 0.0, 1.0],
	["c5_armory", "drawer_cabinet", 12.74, 0.0, 56.5, -PI * 0.5, 1.0],
	["c5_armory", "drawer_cabinet", 12.74, 0.0, 43.9, -PI * 0.5, 1.0],
	["c5_armory", "military_crate", -2.0, 0.0, 55.0, 0.0, 1.0],
	["c5_armory", "military_crate", -2.0, 0.19, 55.0, 0.12, 1.0],
	["c5_armory", "wooden_crate", -2.0, 0.38, 55.0, -0.2, 1.0],
	["c5_armory", "wooden_crate", -8.0, 0.0, 48.0, 0.15, 1.0],
	["c5_armory", "wooden_crate", -8.0, 0.35, 48.0, -0.25, 1.0],
	["c5_armory", "evidence_chest_aaa", 8.8, 0.0, 52.55, PI, 1.0],
	["c5_kennel_yard", "dead_winter_tree", -14.5, 0.0, 8.5, 0.7, 0.9],
	["c5_kennel_yard", "winter_pine", 14.5, 0.0, 8.5, 1.9, 2.0],
	["c5_kennel_yard", "rubble_boulder", -14.8, 0.0, 20.0, 0.0, 1.6],
	["c5_kennel_yard", "rubble_boulder", 14.2, 0.0, 37.6, PI, 1.5],
	["c5_kennel_yard", "military_crate", -5.3, 0.0, 23.35, 0.0, 1.0],
	["c5_kennel_yard", "ammo_box", -3.1, 0.0, 23.3, 1.1, 1.0],
	["c5_kennel_yard", "wooden_crate", 3.0, 0.0, 29.5, 0.0, 1.0],
	["c5_kennel_yard", "wooden_crate", 9.2, 0.0, 13.5, 0.0, 1.0],
	["c5_sally_port", "dead_winter_tree", 0.0, 0.0, 2.5, 2.4, 0.8],
	["c5_sally_port", "winter_pine", 4.6, 0.0, 3.8, 0.4, 1.8],
	["c5_sally_port", "prop_campaign_shroud_floor", -14.8, 0.0, -3.5, 0.0, 1.0],
	["c5_sally_port", "prop_campaign_shroud_floor", -14.8, 0.0, 0.6, 0.0, 1.0],
	["c5_sally_port", "military_crate", -12.0, 0.0, -10.6, 0.0, 1.0],
	["c5_sally_port", "wooden_crate", 1.4, 0.0, -10.5, 0.0, 1.0],
	["c5_gatehouse", "drawer_cabinet", 13.72, 0.0, -4.4, -PI * 0.5, 1.0],
	["c5_gatehouse", "military_crate", 8.5, 0.0, -15.65, 0.0, 1.0],
	["c5_gatehouse", "military_crate", 10.0, 0.0, -15.65, 0.0, 1.0],
	["c5_frozen_lz", "rubble_boulder", -6.8, 0.0, -35.5, 0.0, 1.6],
	["c5_frozen_lz", "rubble_boulder", 9.0, 0.0, -38.0, PI, 1.6],
	["c5_frozen_lz", "rubble_boulder", -10.0, 0.0, -50.0, PI, 1.6],
	["c5_frozen_lz", "rubble_boulder", 7.0, 0.0, -52.0, 0.0, 1.6],
	["c5_frozen_lz", "winter_pine", -18.8, 0.0, -48.0, 0.3, 2.0],
	["c5_frozen_lz", "winter_pine", -18.8, 0.0, -37.0, 2.2, 1.7],
	["c5_frozen_lz", "winter_pine", 18.8, 0.0, -43.0, 4.0, 1.9],
	["c5_frozen_lz", "winter_pine", -5.5, 0.0, -60.8, 1.1, 1.8],
	["c5_frozen_lz", "military_crate", 0.0, 0.0, -44.0, 0.0, 1.0],
	["c5_frozen_lz", "military_crate", 0.0, 0.19, -44.0, 0.05, 1.0],
	["c5_frozen_lz", "wooden_crate", 0.0, 0.38, -44.0, -0.04, 1.0],
]

## Skyline firs outside the walls, in chunks so distant stands drop to their low LODs: [[x, z], ...]
const TREELINE := [
	[[-22.0, 9.0], [-25.0, 18.0], [-21.5, 27.0], [-27.0, 34.0], [-31.0, 12.0]],
	[[22.0, 10.0], [25.0, 19.0], [21.5, 26.0], [26.0, 34.0], [31.0, 15.0]],
	[[-23.0, -2.0], [-28.0, -11.0], [-22.5, -17.0], [20.0, -4.0], [25.0, -12.0], [20.5, -19.0]],
	[[-25.0, -26.0], [-30.0, -34.0], [-24.5, -42.0], [-28.0, -51.0], [-25.0, -60.0]],
	[[25.0, -27.0], [30.0, -36.0], [24.5, -44.0], [28.0, -52.0], [25.0, -60.0]],
	[[-18.0, -68.0], [-11.0, -73.0], [-3.0, -67.5], [6.0, -72.0], [13.0, -67.0], [21.0, -69.0]],
]

var _m: Dictionary = {}
var _glow: Dictionary = {}
var _bag: ArrayMesh = null
var _crust: ArrayMesh = null
var _bins: Array = [] # outdoor stonework being gathered: {room, mat, box, parts, shadow}
var _landmarks: Node3D = null
var _moon_disc: MeshInstance3D = null
var _evac_t := 0.0
var _smoke_t := 0.0


func id() -> String:
	return "ch5_surface"


func number() -> int:
	return 5


func title() -> String:
	return "CHAPTER 5  ·  SURFACE"


## The campaign ends here.
func next_chapter() -> String:
	return ""


func unit_stamp() -> String:
	return "CPL. REYES // UNIT-04"


func nav_path() -> String:
	return "res://assets/baked/campaign/nav_ch5.res"


func warmup_variants() -> Array:
	return [ZombieAI.Variant.HELLHOUND, ZombieAI.Variant.SIEGE_BRUTE, ZombieAI.Variant.TACTICAL_SOLDIER]


func bounds() -> AABB:
	return AABB(Vector3(-21.0, -0.5, -63.0), Vector3(42.0, 3.0, 139.0))


func glb_list() -> Array:
	var out: Array = []
	for path: String in GLB_PATHS:
		out.append(path.get_file().get_basename())
	return out


func environment() -> Dictionary:
	return {"outdoor": true, "moon_color": Color(0.56, 0.72, 0.98), "moon_energy_forward": MOON_FORWARD,
			"moon_energy_compat": MOON_COMPAT, "moon_rot": Vector3(-34.0, -28.0, 0.0), "sky_ambient": 0.32,
			"ambient": Color(0.10, 0.14, 0.22), "ambient_forward": 0.14, "ambient_compat": 0.22,
			"fog_color": Color(0.03, 0.045, 0.075), "fog_density": 0.011, "volumetric_density": 0.012,
			"volumetric_length": 58.0, "volumetric_albedo": Color(0.55, 0.68, 0.88)}


func transit_card() -> Dictionary:
	return {"title": "SURFACE", "sub": "FREIGHT LIFT  ·  SURFACE SHAFT"}


func text_overrides() -> Dictionary:
	return {"debrief_end": "TRANSMISSION COMPLETE  ·  FORT BLACKWOOD RECORD UPLOADED",
			"load_assets_detail": "FORT BLACKWOOD", "load_build": "BUILDING FORT BLACKWOOD...",
			"prompt_lore": "[E] READ THE BLACKOUT DOSSIER", "toast_lore": "PROJECT BLACKOUT DOSSIER RECOVERED",
			"holdout_label": "EXTRACTION"}


static func _box(x0: float, x1: float, z0: float, z1: float, y0 := -1.0, y1 := 4.5) -> AABB:
	return AABB(Vector3(x0, y0, z0), Vector3(x1 - x0, y1 - y0, z1 - z0))


# ---- layout -----------------------------------------------------------------------------------------------------------

func rooms() -> Array:
	var out: Array = []
	for room_id: String in ROOM_BOXES:
		var top := 7.0 if OUTDOOR_ROOMS.has(room_id) else 4.5
		var boxes: Array = []
		for b: Array in ROOM_BOXES[room_id]:
			boxes.append(_box(float(b[0]), float(b[1]), float(b[2]), float(b[3]), -1.0, top))
		out.append({"id": room_id, "zone": ZONE_NAMES[room_id], "boxes": boxes})
	return out


func portals() -> Array:
	var p := func(a: String, b: String, box: AABB, door := "", see := true) -> Dictionary:
		return {"a": a, "b": b, "box": box, "door": door, "see_through": see}
	return [
		p.call("c5_airlock", "c5_armory", _box(-1.2, 1.2, 59.7, 60.0, 0.0, 2.6), "c5_d_hatch", false),
		p.call("c5_armory", "c5_kennel_yard", _box(-1.3, 1.3, 39.4, 40.0, 0.0, 2.8), "c5_d_bunker", false),
		p.call("c5_kennel_yard", "c5_sally_port", _box(-11.8, -8.2, 5.4, 6.0, 0.0, 3.6)),
		p.call("c5_sally_port", "c5_gatehouse", _box(6.0, 6.3, -6.0, -3.4, 0.0, 2.6)),
		p.call("c5_sally_port", "c5_gatehouse", _box(6.0, 6.3, -13.2, -8.0, 1.0, 2.4)),
		p.call("c5_sally_port", "c5_frozen_lz", _box(-6.9, -3.1, -20.6, -20.0, 0.0, 4.2), "c5_d_sally_gate", false),
	]


func doors() -> Array:
	return [
		{"id": "c5_d_lift", "room": "c5_airlock", "type": "slide_pair", "pos": Vector3(0.0, 0.0, 72.15), "width": 2.4,
				"height": 2.6},
		{"id": "c5_d_hatch", "room": "c5_airlock", "type": "slide_pair", "pos": Vector3(0.0, 0.0, 59.85), "width": 2.4,
				"height": 2.6},
		{"id": "c5_d_bunker", "room": "c5_armory", "type": "slide_pair", "pos": Vector3(0.0, 0.0, 39.7), "width": 2.6,
				"height": 2.8},
		{"id": "c5_d_sally_gate", "room": "c5_sally_port", "type": "slide_pair", "pos": Vector3(-5.0, 0.0, -20.3),
				"width": 3.8, "height": 4.2},
	]


func items() -> Array:
	return [
		# airlock
		{"id": "c5_i_hatch", "room": "c5_airlock", "kind": "door", "door": "c5_d_hatch", "pos": Vector3(0.0, 1.25, 60.04),
				"size": Vector3(1.8, 1.4, 0.12), "label": "CYCLE THE AIRLOCK HATCH", "sound": "door", "noise": 3.0,
				"open_time": 2.2},
		# armory
		{"id": "c5_i_ammo_armory", "room": "c5_armory", "kind": "pickup_ammo", "weapon": "M16A2", "rounds": 60,
				"pos": Vector3(-12.5, 0.31, 54.4), "size": Vector3(0.45, 0.28, 0.45)},
		{"id": "c5_i_m16", "room": "c5_armory", "kind": "pickup_firearm", "weapon": "M16A2", "mag": 30, "reserve": 90,
				"equip": true, "pos": Vector3(-12.55, 0.97, 52.0), "size": Vector3(0.45, 0.3, 1.2), "line": "c5_m16",
				"noise": 2.0},
		{"id": "c5_i_frags", "room": "c5_armory", "kind": "pickup_throwable", "grenade": "frag", "count": 4,
				"pos": Vector3(-12.55, 0.31, 49.6), "size": Vector3(0.45, 0.28, 0.45)},
		{"id": "c5_i_latchkey", "room": "c5_armory", "kind": "pickup_key", "pos": Vector3(-11.4, 1.05, 40.56),
				"size": Vector3(0.3, 0.2, 0.25), "label": "TAKE THE HONOR CASE LATCH KEY", "sets_flag": "c5_honor_key",
				"toast": "LATCH KEY  ·  HONOR GUARD CASE"},
		{"id": "c5_i_honor_case", "room": "c5_armory", "kind": "glass_case", "pos": Vector3(-4.6, 1.35, 40.24), "yaw": 0.0,
				"pane": Vector2(1.3, 0.56), "reveals": ["c5_i_garand"], "key_flag": "c5_honor_key",
				"key_label": "UNLOCK THE HONOR CASE  (SILENT)", "label": "SMASH THE HONOR CASE  (LOUD)"},
		{"id": "c5_i_garand", "room": "c5_armory", "kind": "pickup_firearm", "weapon": "M1 GARAND", "mag": 8,
				"reserve": 32, "equip": false, "pos": Vector3(-4.6, 1.33, 40.12), "size": Vector3(1.1, 0.2, 0.14),
				"line": "c5_garand", "noise": 2.0},
		# the commanding officer's office
		{"id": "c5_i_dossier", "room": "c5_armory", "kind": "lore", "pos": Vector3(11.0, 0.82, 45.2),
				"size": Vector3(0.45, 0.12, 0.35), "line": "c5_dossier", "sets_flag": "c5_co_key",
				"toast": "DOSSIER RECOVERED  ·  CASE KEY CLIPPED INSIDE"},
		{"id": "c5_i_co_case", "room": "c5_armory", "kind": "glass_case", "pos": Vector3(12.76, 1.35, 50.0),
				"yaw": -PI * 0.5, "pane": Vector2(0.62, 0.46), "reveals": ["c5_i_magnum"], "key_flag": "c5_co_key",
				"key_label": "UNLOCK THE CO'S CASE  (SILENT)", "label": "SMASH THE CO'S CASE  (LOUD)"},
		{"id": "c5_i_magnum", "room": "c5_armory", "kind": "pickup_firearm", "weapon": ".44 MAGNUM", "mag": 6,
				"reserve": 18, "equip": false, "pos": Vector3(12.88, 1.35, 50.0), "size": Vector3(0.12, 0.3, 0.5),
				"noise": 2.0},
		{"id": "c5_i_bunker", "room": "c5_armory", "kind": "door", "door": "c5_d_bunker", "pos": Vector3(0.0, 1.3, 40.05),
				"size": Vector3(2.0, 1.4, 0.12), "label": "OPEN THE BUNKER DOOR", "sound": "door", "noise": 4.0,
				"open_time": 2.8},
		# gatehouse
		{"id": "c5_i_m249", "room": "c5_gatehouse", "kind": "pickup_firearm", "weapon": "M249", "mag": 100,
				"reserve": 100, "equip": false, "pos": Vector3(7.0, 1.31, -10.6), "size": Vector3(0.9, 0.35, 0.3),
				"line": "c5_m249", "noise": 2.0},
		{"id": "c5_i_nest_556", "room": "c5_gatehouse", "kind": "pickup_ammo", "weapon": "M16A2", "rounds": 90,
				"pos": Vector3(8.5, 0.31, -15.55), "size": Vector3(0.46, 0.28, 0.4)},
		{"id": "c5_i_nest_frags", "room": "c5_gatehouse", "kind": "pickup_throwable", "grenade": "frag", "count": 3,
				"pos": Vector3(10.0, 0.31, -15.55), "size": Vector3(0.46, 0.28, 0.4)},
		{"id": "c5_i_gate_override", "room": "c5_gatehouse", "kind": "custom", "pos": Vector3(13.8, 1.3, -7.4),
				"size": Vector3(0.4, 0.6, 0.6), "label": "PULL THE SALLY PORT GATE OVERRIDE", "sound": "breaker",
				"noise": 4.0, "sets_flag": "c5_gate_open", "line": "c5_override",
				"toast": "SALLY PORT GATE  ·  OVERRIDE ENGAGED"},
		# the landing zone: the flare and the last cache
		{"id": "c5_i_lz_flare", "room": "c5_frozen_lz", "kind": "holdout", "holdout": HOLDOUT,
				"pos": Vector3(0.0, 0.8, -44.0), "size": Vector3(1.2, 0.5, 0.8), "label": "IGNITE THE LZ EXTRACTION FLARE"},
		{"id": "c5_i_lz_556", "room": "c5_frozen_lz", "kind": "pickup_ammo", "weapon": "M16A2", "rounds": 90,
				"pos": Vector3(-3.55, 0.92, -45.6), "size": Vector3(0.3, 0.28, 0.45)},
		{"id": "c5_i_lz_belt", "room": "c5_frozen_lz", "kind": "pickup_ammo", "weapon": "M249", "rounds": 100,
				"pos": Vector3(-3.2, 0.92, -45.6), "size": Vector3(0.3, 0.28, 0.45)},
		{"id": "c5_i_lz_shells", "room": "c5_frozen_lz", "kind": "pickup_ammo", "weapon": "M870", "rounds": 12,
				"pos": Vector3(-2.85, 0.92, -45.6), "size": Vector3(0.3, 0.28, 0.45)},
		{"id": "c5_i_lz_frags", "room": "c5_frozen_lz", "kind": "pickup_throwable", "grenade": "frag", "count": 3,
				"pos": Vector3(-3.45, 0.92, -46.6), "size": Vector3(0.38, 0.28, 0.45)},
		{"id": "c5_i_lz_molotov", "room": "c5_frozen_lz", "kind": "pickup_throwable", "grenade": "molotov", "count": 2,
				"pos": Vector3(-2.95, 0.92, -46.6), "size": Vector3(0.38, 0.28, 0.45)},
	]


# ---- bodies -----------------------------------------------------------------------------------------------------------

func _body(sid: String, variant: int, pose: String, pos: Vector3, yaw: float) -> Dictionary:
	return {"id": sid, "variant": variant, "pose": pose, "pos": pos, "yaw": yaw, "shroud": false}


## The garrison that never stood down.
func sleepers() -> Array:
	var soldier := ZombieAI.Variant.TACTICAL_SOLDIER
	return [
		_body("c5_s_barricade", soldier, "SEATED", Vector3(-4.0, 0.0, 23.35), PI),
		_body("c5_s_sentry_w", soldier, "SEATED", Vector3(-15.5, 0.0, -6.0), PI * 0.5),
		_body("c5_s_sentry_gate", soldier, "STANDING", Vector3(-9.5, 0.0, -17.0), 0.0),
	]


func corpses() -> Array:
	var soldier := ZombieAI.Variant.TACTICAL_SOLDIER
	return [
		_body("c5_x_armorer", soldier, "SEATED", Vector3(-12.65, 0.0, 57.9), PI * 0.5),
		_body("c5_x_yard", soldier, "FLOOR", Vector3(-13.0, 0.0, 29.0), 0.4),
		_body("c5_x_gunner", soldier, "SEATED", Vector3(10.0, 0.0, -2.35), PI),
		_body("c5_x_lz_runner", ZombieAI.Variant.RUNNER, "FLOOR", Vector3(-12.0, 0.0, -46.0), 1.2),
		_body("c5_x_lz_soldier", soldier, "FLOOR", Vector3(10.5, 0.0, -55.0), -0.6),
		_body("c5_x_lz_spitter", ZombieAI.Variant.SPITTER, "FLOOR", Vector3(12.0, 0.0, -28.0), 2.4),
	]


func triggers() -> Array:
	return [
		{"id": "c5_t_airlock", "box": _box(-3.8, 3.8, 64.0, 68.0)},
		{"id": "c5_t_armory", "box": _box(-4.0, 4.0, 54.0, 58.8), "checkpoint": "cp_c5_armory"},
		{"id": "c5_t_outside", "box": _box(-3.0, 3.0, 36.0, 39.0), "checkpoint": "cp_c5_yard"},
		# spawns the pack: no checkpoint here (spawned enemies are not saved)
		{"id": "c5_t_kennels", "box": _box(-12.0, 9.0, 24.8, 31.0)},
		{"id": "c5_t_sally", "box": _box(-12.0, -8.0, 1.0, 4.8), "checkpoint": "cp_c5_sally"},
		{"id": "c5_t_lz", "box": _box(-8.0, -2.0, -26.0, -22.0), "checkpoint": "cp_c5_lz"},
	]


func checkpoints() -> Dictionary:
	return {
		"cp_c5_start": {"pos": Vector3(0.0, 0.05, 73.6), "yaw": 0.0, "label": "SURFACE SHAFT"},
		"cp_c5_armory": {"pos": Vector3(0.0, 0.05, 57.0), "yaw": 0.0, "label": "FORT ARMORY"},
		"cp_c5_yard": {"pos": Vector3(0.0, 0.05, 37.4), "yaw": 0.0, "label": "INNER COURTYARD"},
		"cp_c5_sally": {"pos": Vector3(-10.0, 0.05, 2.6), "yaw": 0.0, "label": "SALLY PORT"},
		"cp_c5_lz": {"pos": Vector3(-5.0, 0.05, -23.4), "yaw": 0.0, "label": "FROZEN LZ"},
	}


func first_checkpoint() -> String:
	return "cp_c5_start"


func player_start() -> Dictionary:
	return {"pos": Vector3(0.0, 0.05, 73.6), "yaw": 0.0}


func title_view() -> Dictionary:
	return {"pos": Vector3(-10.5, 0.05, -24.0), "yaw": -0.45}


func cameras() -> Array:
	return [
		{"id": "c5_cam_airlock", "pos": Vector3(-2.0, 1.56, 70.8), "yaw": -0.20, "pitch": -0.06},
		{"id": "c5_cam_armory", "pos": Vector3(1.0, 1.56, 58.4), "yaw": 0.62, "pitch": -0.14},
		{"id": "c5_cam_office", "pos": Vector3(8.4, 1.56, 48.6), "yaw": -0.76, "pitch": -0.24},
		{"id": "c5_cam_kennels", "pos": Vector3(1.0, 1.56, 37.4), "yaw": -0.30, "pitch": 0.02},
		{"id": "c5_cam_sally", "pos": Vector3(-10.0, 1.56, 3.0), "yaw": -0.22, "pitch": 0.04},
		{"id": "c5_cam_nest", "pos": Vector3(12.4, 1.56, -5.0), "yaw": 0.78, "pitch": -0.14},
		{"id": "c5_cam_flare", "pos": Vector3(-3.5, 1.56, -36.5), "yaw": -0.44, "pitch": -0.12},
		{"id": "c5_cam_lz", "pos": Vector3(-5.0, 1.56, -23.0), "yaw": -0.15, "pitch": 0.06},
	]


## The web loader also looks down the stretches of the walk the audit cameras do not cover.
func warmup_views() -> Array:
	var out := cameras()
	out.append({"id": "c5_warm_bunker", "pos": Vector3(0.0, 1.56, 46.0), "yaw": 0.0, "pitch": -0.05})
	out.append({"id": "c5_warm_yard", "pos": Vector3(-9.0, 1.56, 24.0), "yaw": 2.6, "pitch": 0.08})
	out.append({"id": "c5_warm_gate", "pos": Vector3(-5.0, 1.56, -12.0), "yaw": 0.0, "pitch": 0.02})
	out.append({"id": "c5_warm_south", "pos": Vector3(0.0, 1.56, -52.0), "yaw": PI, "pitch": 0.18})
	return out


func golden_path() -> Array:
	var w := func(x: float, z: float, act := "") -> Dictionary: return {"pos": Vector3(x, 0.0, z), "act": act}
	return [
		w.call(0.0, 73.6), w.call(0.0, 70.5), w.call(0.0, 66.0), w.call(0.0, 61.2, "c5_i_hatch"), w.call(0.0, 58.0),
		w.call(-6.0, 55.0), w.call(-11.0, 54.4, "c5_i_ammo_armory"), w.call(-11.0, 52.0, "c5_i_m16"),
		w.call(-11.0, 49.6, "c5_i_frags"), w.call(-11.4, 41.8, "c5_i_latchkey"), w.call(-4.6, 41.8, "c5_i_honor_case"),
		w.call(-4.6, 41.8, "c5_i_garand"), w.call(0.0, 46.0), w.call(7.75, 48.0), w.call(10.8, 46.6, "c5_i_dossier"),
		w.call(11.4, 50.0, "c5_i_co_case"), w.call(11.4, 50.0, "c5_i_magnum"), w.call(7.75, 48.0), w.call(2.0, 44.0),
		w.call(0.0, 41.4, "c5_i_bunker"), w.call(0.0, 37.0), w.call(-2.0, 32.0), w.call(-9.0, 28.0), w.call(-9.0, 20.0),
		w.call(3.0, 18.0), w.call(6.0, 12.0), w.call(-4.0, 9.0), w.call(-10.0, 8.0), w.call(-10.0, 5.7),
		w.call(-10.0, 2.0), w.call(-6.0, -3.5), w.call(2.5, -4.7), w.call(6.15, -4.7), w.call(8.4, -4.7),
		w.call(8.4, -10.6, "c5_i_m249"), w.call(8.8, -13.9, "c5_i_nest_556"), w.call(10.0, -13.9, "c5_i_nest_frags"),
		w.call(12.0, -12.0), w.call(12.0, -7.4, "c5_i_gate_override"), w.call(8.4, -4.7), w.call(6.15, -4.7),
		w.call(2.0, -6.0), w.call(-5.0, -14.0), w.call(-5.0, -19.0), w.call(-5.0, -23.0), w.call(-9.0, -30.0),
		w.call(-10.0, -40.0), w.call(-3.4, -43.9, "c5_i_lz_556"), w.call(0.0, -42.5, "c5_i_lz_flare"),
		w.call(2.5, -42.8), w.call(3.0, -46.0), w.call(0.0, -50.0),
	]


# ---- devices ----------------------------------------------------------------------------------------------------------

func beacons() -> Array:
	var red := Color(1.0, 0.09, 0.04)
	var out: Array = []
	# [id, room, x, z, mode, period, range]
	for b: Array in [
			["c5_bk_yard_a", "c5_kennel_yard", -5.5, 33.8, "pulse", 2.4, 5.0],
			["c5_bk_yard_b", "c5_kennel_yard", 7.0, 22.0, "pulse", 2.9, 5.5],
			["c5_bk_yard_c", "c5_kennel_yard", -6.0, 11.0, "pulse", 2.6, 5.0],
			["c5_bk_sally_w", "c5_sally_port", -14.2, -13.5, "pulse", 2.2, 4.5],
			["c5_bk_sally_e", "c5_sally_port", 4.4, -17.8, "pulse", 2.2, 4.5],
			["c5_bk_lz_nw", "c5_frozen_lz", -18.6, -60.8, "pulse", 1.8, 6.0],
			["c5_bk_lz_ne", "c5_frozen_lz", 18.6, -60.8, "pulse", 1.8, 6.0],
			["c5_bk_lz_sw", "c5_frozen_lz", -18.6, -22.2, "pulse", 1.8, 6.0],
			["c5_bk_lz_se", "c5_frozen_lz", 18.6, -22.2, "pulse", 1.8, 6.0]]:
		out.append({"id": b[0], "room": b[1], "pos": Vector3(float(b[2]), 0.55, float(b[3])), "color": red,
				"mode": b[4], "period": b[5], "energy_forward": 0.9, "energy_compat": 1.15, "range": b[6]})
	return out


## An enemy that comes out of the dark already facing `face`.
func _foe(variant: int, x: float, z: float, face := FLARE_AT) -> Dictionary:
	return {"variant": variant, "pos": Vector3(x, 0.0, z), "yaw": atan2(face.x - x, face.z - z)}


func holdouts() -> Array:
	var runner := ZombieAI.Variant.RUNNER
	var hound := ZombieAI.Variant.HELLHOUND
	var spitter := ZombieAI.Variant.SPITTER
	var soldier := ZombieAI.Variant.TACTICAL_SOLDIER
	var exploder := ZombieAI.Variant.EXPLODER
	var crimson := Color(1.0, 0.06, 0.04)
	return [{
		"id": HOLDOUT, "seconds": 60.0, "label": "EXTRACTION", "sets_flag": "c5_lz_held", "done_line": "c5_evac_inbound",
		"strobes": [
			{"pos": Vector3(-5.5, 1.6, -44.5), "room": "c5_frozen_lz", "color": crimson, "range": 7.0},
			{"pos": Vector3(5.5, 1.6, -44.5), "room": "c5_frozen_lz", "color": crimson, "range": 7.0},
		],
		"vents": [Vector3(-3.0, 1.0, -44.0), Vector3(3.0, 1.0, -44.0), Vector3(0.0, 2.5, -50.0)],
		"events": [
			{"at": 0.5, "line": "c5_flare_lit", "sound": "klaxon"},
			{"at": 4.0, "spawn": [_foe(runner, -10.0, -60.0), _foe(runner, 3.0, -60.0), _foe(hound, -18.0, -43.0),
					_foe(hound, 18.0, -38.0)], "sound": "groan"},
			{"at": 14.0, "spawn": [_foe(spitter, -18.0, -43.0), _foe(spitter, 18.0, -38.0), _foe(soldier, -10.0, -60.0),
					_foe(soldier, 16.0, -26.0)], "line": "c5_spitters"},
			{"at": 22.0, "line": "c5_warden", "sound": "slam"},
			{"at": 42.0, "spawn": [_foe(runner, -18.0, -43.0), _foe(runner, 16.0, -26.0), _foe(runner, 3.0, -60.0),
					_foe(hound, -10.0, -60.0), _foe(exploder, 18.0, -38.0)], "line": "c5_final_push", "sound": "klaxon"},
		],
	}]


func finale_spec() -> Dictionary:
	return {"line": "c5_finale_upload", "card_title": "SUB-LEVEL ZERO  ·  TRANSMISSION COMPLETE",
			"card_sub": "FORT BLACKWOOD BLACK-BOX RECORD UPLOADED"}


func cold_open() -> Dictionary:
	return {"line": "c5_arrive", "black_seconds": 0.8, "fade_seconds": 2.0, "line_at": 0.8}


func ambience() -> Array:
	return [
		{"pos": Vector3(0.0, 0.4, 74.0), "sound": "hum", "every": [3.5, 6.0], "db": -9.0},
		{"pos": Vector3(-6.0, 2.8, 50.0), "sound": "pipe_bang", "every": [18.0, 34.0], "db": -11.0, "roam": 5.0},
		{"pos": Vector3(9.5, 1.0, 16.0), "sound": "stalker_scrape", "every": [16.0, 30.0], "db": -9.0, "roam": 5.0},
		# the wind over the walls, and what it moves
		{"pos": Vector3(0.0, 4.0, 22.0), "sound": "vent", "every": [7.0, 13.0], "db": -9.0},
		{"pos": Vector3(0.0, 4.0, -42.0), "sound": "vent", "every": [5.0, 10.0], "db": -7.0},
		{"pos": Vector3(-12.2, 7.0, 35.4), "sound": "creak", "every": [6.0, 13.0], "db": -9.0},
		{"pos": Vector3(15.5, 7.0, -56.5), "sound": "creak", "every": [7.0, 15.0], "db": -9.0},
		{"pos": Vector3(13.5, 1.2, 26.0), "sound": "chain", "every": [4.0, 9.0], "db": -10.0},
		{"pos": Vector3(-15.0, 3.0, -12.0), "sound": "groan", "every": [11.0, 22.0], "db": -15.0},
	]


# ---- scares -----------------------------------------------------------------------------------------------------------

## Something is still pacing the commanding officer's office. It comes out into the armory after whoever is arming up
## there: it walks while it is not watched, stands when the lamp finds it, and runs at a turned back.
func stalkers() -> Array:
	return [{
		"id": "c5_office_prowler", "variant": ZombieAI.Variant.RUNNER, "start_trigger": "c5_t_armory",
		"waypoints": [Vector3(10.6, 0.0, 47.4), Vector3(10.6, 0.0, 51.0), Vector3(5.4, 0.0, 48.0),
				Vector3(2.0, 0.0, 44.4), Vector3(-3.0, 0.0, 47.2), Vector3(4.6, 0.0, 52.4)],
		"speed_scale": 0.42, "alert_dist": 5.0, "back_dist": 10.0, "stare_break": 2.2, "dwell": [1.0, 3.0],
		"sound": "stalker_scrape", "sound_every": [8.0, 14.0], "sound_db": -4.0,
	}]


## The bunker door slams behind the first steps outside. Two more hounds come over the sandbags out of a flurry of
## snow as the yard is left, from behind; and stepping into the gatehouse brings a breach through the yard passage:
## three runners with two of the garrison at their backs, across open ground under the M249 on its tripod.
func ambushes() -> Array:
	var runner := ZombieAI.Variant.RUNNER
	var hound := ZombieAI.Variant.HELLHOUND
	var soldier := ZombieAI.Variant.TACTICAL_SOLDIER
	return [
		{"id": "c5_bunker_slam", "trigger": "c5_t_outside", "delay": 2.2, "slam_door": "c5_d_bunker", "trauma": 0.12},
		{"id": "c5_k9_flank", "box": _box(-13.0, -6.5, 6.6, 11.5, -0.5, 2.5),
				"spawn": [{"variant": hound, "pos": Vector3(-12.5, 0.0, 18.5), "alt": Vector3(9.5, 0.0, 15.4)},
						{"variant": hound, "pos": Vector3(0.5, 0.0, 15.4), "alt": Vector3(-5.0, 0.0, 25.4)}],
				"sound": "ambush_sting", "sound_db": 1.0, "trauma": 0.25, "grace": 1.5},
		{"id": "c5_breach", "box": _box(7.6, 13.8, -15.6, -2.4, -0.5, 2.5), "delay": 2.2,
				"spawn": [{"variant": runner, "pos": Vector3(-10.5, 0.0, 10.0)}, {"variant": runner, "pos": Vector3(-9.3, 0.0, 11.6)},
						{"variant": runner, "pos": Vector3(-10.7, 0.0, 13.2)}, {"variant": soldier, "pos": Vector3(-9.2, 0.0, 14.8)},
						{"variant": soldier, "pos": Vector3(-9.6, 0.0, 16.4)}],
				"sound": "ambush_sting", "sound_at": Vector3(-10.0, 1.6, 5.4), "sound_db": 6.0, "trauma": 0.3,
				"grace": 1.5, "enrage": 5.0},
	]


## The hounds of the flank come out of the snow they kick up.
func on_ambush(director: Node, ambush_id: String) -> void:
	var d := director as CampaignDirector
	if ambush_id == "c5_k9_flank":
		d.play_sound("vent", d.player_position() + Vector3(0.0, 3.0, 0.0), 1.0)
		if d.gm.vfx != null:
			for at: Vector3 in [Vector3(-12.5, 0.5, 17.6), Vector3(0.5, 0.5, 14.6), Vector3(-12.0, 0.6, 16.6)]:
				d.gm.vfx.spawn_tinted_mist(at, Vector3(0.0, 0.7, -0.7), Color(0.90, 0.94, 1.0, 0.6), 1.6)
	elif ambush_id == "c5_breach":
		d.play_sound("klaxon", Vector3(-10.0, 3.2, 4.0), 0.0)


# ---- kit --------------------------------------------------------------------------------------------------------------

## Ch5 played on its own: what a Marlow who made it this far would carry.
func apply_starting_kit(player: Node) -> void:
	var p := player as PlayerBodycam
	p.heal_full(true)
	var shotgun := CampaignDirector.weapon_index("M870")
	var smg := CampaignDirector.weapon_index("MP5A3")
	var flamer := CampaignDirector.weapon_index("M2 FLAMETHROWER")
	p.acquire_weapon(shotgun, true)
	p.ammo_in_mag[shotgun] = p.get_weapon_mag_size(shotgun)
	p.ammo_reserve[shotgun] = 24
	p.acquire_weapon(smg, false)
	p.ammo_in_mag[smg] = p.get_weapon_mag_size(smg)
	p.ammo_reserve[smg] = 90
	p.acquire_weapon(flamer, false)
	p.acquire_melee_weapon("fire_axe")
	p.select_melee_weapon("knife")
	p.grenade_counts = {"frag": 0, "molotov": 2, "shock": 0}
	p.select_grenade("molotov")
	p.set_flashlight_silent(false)


## The kit came up the shaft with Marlow; only a completely dry sidearm gets a few rounds.
func apply_carried_kit(player: Node) -> void:
	var p := player as PlayerBodycam
	if p.ammo_in_mag[0] + p.ammo_reserve[0] <= 0:
		p.ammo_in_mag[0] = 8
		p.ammo_reserve[0] = 15


func warmup_weapons() -> Array:
	return ["M870", "MP5A3", "M2 FLAMETHROWER"]


# ---- story hooks ------------------------------------------------------------------------------------------------------

func on_chapter_start(director: Node, _carried: bool) -> void:
	var d := director as CampaignDirector
	_evac_t = 0.0
	_smoke_t = 0.0
	d.open_door("c5_d_lift", 3.2)
	_apply_sky(d, d.player_position(), 10.0)


func on_restore(director: Node) -> void:
	var d := director as CampaignDirector
	_evac_t = 0.0
	_smoke_t = 0.0
	if not d.door_open("c5_d_lift"):
		d.open_door("c5_d_lift", 2.4)
	_apply_sky(d, d.player_position(), 10.0)


func on_trigger(director: Node, trigger_id: String) -> void:
	var d := director as CampaignDirector
	match trigger_id:
		"c5_t_airlock":
			d.say("c5_halloran_welcome")
			d.say("c5_confront")
			d.say("c5_halloran_mask")
		"c5_t_armory":
			d.say("c5_armory")
		"c5_t_outside":
			d.say("c5_outside")
		"c5_t_kennels":
			_loose_the_pack(d)
		"c5_t_sally":
			d.say("c5_sally")
		"c5_t_lz":
			d.say("c5_lz")


func _loose_the_pack(d: CampaignDirector) -> void:
	var hound := ZombieAI.Variant.HELLHOUND
	var soldier := ZombieAI.Variant.TACTICAL_SOLDIER
	var at := d.player_position()
	for spec: Dictionary in [_foe(hound, 13.5, 22.0, at), _foe(hound, 13.5, 31.0, at), _foe(hound, -13.0, 12.0, at),
			_foe(soldier, 4.0, 8.5, at), _foe(soldier, 12.0, 10.0, at)]:
		d.spawn_enemy(spec)
	d.play_sound("chain", Vector3(11.5, 1.2, 22.0), 5.0)
	d.play_sound("clank", Vector3(11.5, 1.2, 29.5), 3.0)
	d.say("c5_kennels")


func on_item_used(director: Node, item_id: String) -> void:
	var d := director as CampaignDirector
	match item_id:
		"c5_i_dossier":
			d.say("c5_dossier_marlow")
		"c5_i_gate_override":
			d.open_door("c5_d_sally_gate", 3.5)
			d.spawn_enemy({"id": "c5_brute", "variant": ZombieAI.Variant.SIEGE_BRUTE, "pos": Vector3(-5.0, 0.0, -27.0),
					"yaw": 0.0})
			d.play_sound("slam", Vector3(-5.0, 1.6, -20.3), 6.0)
			d.gm.player.trauma = minf(1.0, d.gm.player.trauma + 0.35)
			d.say("c5_brute")


## A fourth long gun has nowhere to hang: say that taking it swaps.
func item_prompt(director: Node, item: Node) -> Variant:
	var it := item as CampaignInteractable
	if it == null or it.item_kind != "pickup_firearm":
		return null
	var p: PlayerBodycam = (director as CampaignDirector).gm.player
	var wi := CampaignDirector.weapon_index(it.spec.get("weapon", -1))
	if wi < 0 or p.firearm_slots.has(wi) or p.special_slot == wi or p.firearm_slots.size() < PlayerBodycam.MAX_FIREARM_SLOTS:
		return null
	return "[E] SWAP FOR THE %s" % p._weapon_short_label(wi)


func on_enemy_died(director: Node, sleeper_id: String, _cause: String) -> void:
	if sleeper_id == "c5_warden":
		(director as CampaignDirector).say("c5_warden_down", true)


func on_holdout_event(director: Node, holdout_id: String, index: int) -> void:
	# index 3 is the 22 s event: the Warden comes out of the north tree line
	if holdout_id != HOLDOUT or index != 3:
		return
	var d := director as CampaignDirector
	d.spawn_enemy({"id": "c5_warden", "variant": ZombieAI.Variant.TACTICAL_SOLDIER, "boss_archetype": "warden",
			"hp_scale": 0.55, "pos": Vector3(0.0, 0.0, -60.0), "yaw": 0.0})
	d.gm.player.trauma = minf(1.0, d.gm.player.trauma + 0.4)


func on_holdout_done(director: Node, holdout_id: String) -> void:
	if holdout_id != HOLDOUT:
		return
	var d := director as CampaignDirector
	_evac_t = 0.0
	d.set_flag("c5_evac")
	# the door gunners hold the ring while the bird settles
	d.gm.player.damage_invuln = maxf(d.gm.player.damage_invuln, EVAC_BEAT + 6.0)
	d.toast("DUSTOFF ON STATION")


func on_tick(director: Node, delta: float) -> void:
	var d := director as CampaignDirector
	_apply_sky(d, d.player_position(), delta)
	if d.finishing or d.gm.player.dead:
		return
	if d.flag("c5_evac"):
		var w := d.gm.world as CampaignWorld
		for entry: Dictionary in w.strobes.get(HOLDOUT, []):
			CampaignWorld.set_strobe(entry, 1.0)
		_flare_smoke(d, delta)
		_evac_t += delta
		if _evac_t >= EVAC_BEAT:
			d.start_finale()
	elif d.holdout_running() == HOLDOUT:
		_flare_smoke(d, delta)


func _flare_smoke(d: CampaignDirector, delta: float) -> void:
	_smoke_t -= delta
	if _smoke_t > 0.0 or d.gm.vfx == null:
		return
	_smoke_t = 0.8
	# off the struck flare's tip in the marking kit, or the stand-in's rack of flares
	var at := FLARE_AT + Vector3(0.27, 1.08, 0.0)
	var w := d.gm.world as CampaignWorld
	var kit: Node3D = w.heroes.get("c5_lz_kit") if w != null else null
	if kit != null and is_instance_valid(kit):
		at = kit.flare_tip() + Vector3(0.0, 0.05, 0.0)
	d.gm.vfx.spawn_tinted_mist(at, Vector3.UP, Color(0.82, 0.10, 0.07, 0.55), 0.9)


## The moon casts no shadow on the web renderer, so it is turned down by where the player stands: out of the shaft and
## the armory, half under the gatehouse roof. The moon disc stays at infinity; the skyline hides while sealed inside.
func _apply_sky(d: CampaignDirector, at: Vector3, delta: float) -> void:
	var w := d.gm.world as CampaignWorld
	if w == null or w.moon_light == null:
		return
	var k := 1.0
	if at.z > 59.8:
		k = 0.08
	elif at.z > 40.0:
		k = lerpf(1.0, 0.12, smoothstep(40.0, 47.0, at.z))
	elif at.x > 6.1 and at.z < -2.0 and at.z > -16.0:
		k = 0.45
	var want := (MOON_COMPAT if w._is_compat_renderer() else MOON_FORWARD) * k
	var moon: DirectionalLight3D = w.moon_light
	if not moon.visible:
		moon.visible = true
	if absf(moon.light_energy - want) > 0.002:
		moon.light_energy = move_toward(moon.light_energy, want, delta * 1.5)
	if is_instance_valid(_landmarks):
		var seen := at.z < 40.2 or d.door_open("c5_d_bunker")
		if _landmarks.visible != seen:
			_landmarks.visible = seen
	if is_instance_valid(_moon_disc):
		_moon_disc.position = at + MOON_DIR * 112.0


func objective(director: Node) -> String:
	var d := director as CampaignDirector
	if d.finishing:
		return ""
	if not d.door_open("c5_d_hatch"):
		return "CYCLE THE AIRLOCK HATCH"
	if not d.door_open("c5_d_bunker"):
		return "OPEN THE BUNKER DOOR" if d.took("c5_i_m16") else "ARM UP IN THE FORT ARMORY"
	if not d.flag("c5_gate_open"):
		return "SALLY PORT SEALED  —  GATE OVERRIDE IN THE GATEHOUSE"
	if d.flag("c5_evac"):
		return "DUSTOFF ON FINAL"
	if d.holdout_running() == HOLDOUT:
		return "HOLD THE LANDING ZONE"
	return "IGNITE THE LZ EXTRACTION FLARE"


# ---- geometry ---------------------------------------------------------------------------------------------------------

func build_steps(world: Node3D) -> Array:
	return [
		["FORT BLACKWOOD STONEWORK", _build_shell.bind(world)],
		["SURFACE SHAFT AND ARMORY", _build_indoor.bind(world)],
		["COURTYARD AND KENNELS", _build_yard.bind(world)],
		["SALLY PORT AND GATEHOUSE", _build_sally.bind(world)],
		["LANDING ZONE", _build_lz.bind(world)],
		["WATCHTOWERS AND TREE LINE", _build_landmarks.bind(world)],
		["GATES AND FITTINGS", _build_fittings.bind(world)],
	]


func build(world: Node3D) -> void:
	world.ensure_snow_materials()
	for step: Array in build_steps(world):
		(step[1] as Callable).call()


func _build_materials(w: Node3D) -> void:
	w.ensure_snow_materials()
	_glow = {}
	_bag = null
	_crust = null
	_bins = []
	# the shared limestone ashlar, cold under the moon
	var stone := (w.mats["ashlar"] as ShaderMaterial).duplicate() as ShaderMaterial
	stone.set_shader_parameter("tint_color", Color(0.58, 0.63, 0.72))
	stone.set_meta(&"surface", "stone")
	w._pom_materials.append(stone)
	var canvas := StandardMaterial3D.new()
	canvas.albedo_texture = load("res://assets/textures/torn_field_canvas.jpg")
	canvas.albedo_color = Color(0.66, 0.60, 0.46)
	canvas.normal_enabled = true
	canvas.normal_texture = load("res://assets/textures/torn_field_canvas_normal.jpg")
	canvas.roughness = 0.95
	canvas.uv1_triplanar = true
	canvas.uv1_world_triplanar = true
	canvas.uv1_scale = Vector3(1.8, 1.8, 1.8)
	canvas.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_m = {"stone": stone, "canvas": canvas, "snow": w.mats["snow"], "mud": w.mats["snow_mud"], "slab": w.mats["slabfloor"],
			"brick": w.mats["brick"], "rough": w.mats["rough"], "steel": w.mats["steel"], "iron": w.mats["iron"],
			"rust": w.mats["rust"], "wood": w.mats["wood"], "planks": w.mats["planks"], "brass": w.mats["brass"]}


func _build_shell(w: Node3D) -> void:
	_build_materials(w)
	_night_sky(w)
	# the outdoor ground goes in first: it fixes the cells that wall tops, drifts and bag crusts then join
	for f: Array in FLOORS:
		_tiles(w, str(f[0]), float(f[1]), float(f[2]), float(f[3]), float(f[4]), -0.3, 0.0, _m[f[5]], false,
				OUTDOOR_ROOMS.has(f[0]))
	for c: Array in CEILINGS:
		var h := float(c[5])
		_tiles(w, str(c[0]), float(c[1]), float(c[2]), float(c[3]), float(c[4]), h, h + 0.3, _m[c[6]], true, false)
	for wall: Array in WALLS_NS:
		_wall(w, wall, true)
	for wall2: Array in WALLS_EW:
		_wall(w, wall2, false)
	for s: Array in SOLIDS:
		if str(s[0]) == "":
			continue
		var body: StaticBody3D = w.collider(w.room(s[0]), Vector3(s[1], s[2], s[3]), Vector3(s[4], s[5], s[6]), str(s[7]))
		body.rotation.y = float(s[8])


## Brighter than the underground's unused sky: a clear freezing night.
func _night_sky(w: Node3D) -> void:
	var env: Environment = w.world_env.environment
	var sky_mat: ProceduralSkyMaterial = null
	if env.sky != null:
		sky_mat = env.sky.sky_material as ProceduralSkyMaterial
	if sky_mat != null:
		sky_mat.sky_top_color = Color(0.006, 0.012, 0.030)
		sky_mat.sky_horizon_color = Color(0.050, 0.080, 0.130)
		sky_mat.ground_horizon_color = Color(0.030, 0.045, 0.075)
		sky_mat.energy_multiplier = 0.50
	env.background_energy_multiplier = 0.65 if w._is_compat_renderer() else 0.55
	if not w._is_compat_renderer():
		# desktop: real moon shadows keep the moonlight out of the roofed rooms and give the courtyards their shape
		var moon: DirectionalLight3D = w.moon_light
		moon.shadow_enabled = true
		moon.shadow_blur = 1.2
		moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		moon.directional_shadow_max_distance = 45.0
		moon.light_volumetric_fog_energy = 0.35


## One piece of outdoor stonework: it joins the same room's and material's mesh that grows least while staying within
## SPAN. The engine's own batcher takes pieces in position order and leaves wall tops, drifts and ground apart.
func _stash(room_id: String, mat: Material, mesh: Mesh, xf: Transform3D, shadow: bool) -> void:
	var box: AABB = xf * mesh.get_aabb()
	var best: Dictionary = {}
	var best_growth := INF
	for bin: Dictionary in _bins:
		if bin["room"] != room_id or bin["mat"] != mat:
			continue
		var held: AABB = bin["box"]
		var grown := held.merge(box)
		if grown.size.x > SPAN or grown.size.z > SPAN:
			continue
		var growth := grown.size.x * grown.size.z - held.size.x * held.size.z
		if growth < best_growth:
			best_growth = growth
			best = bin
	if best.is_empty():
		best = {"room": room_id, "mat": mat, "box": box, "parts": [], "shadow": false}
		_bins.append(best)
	else:
		best["box"] = (best["box"] as AABB).merge(box)
	(best["parts"] as Array).append([mesh, xf])
	if shadow:
		best["shadow"] = true


func _flush_bins(w: Node3D) -> void:
	for bin: Dictionary in _bins:
		var mi := _merged(w.room(bin["room"]), bin["parts"], bin["mat"], "SurfaceKit")
		mi.set_meta("batched", true) # always drawn, like the engine's own stone batches
		if not bool(bin["shadow"]):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bins.clear()


## A box of masonry. Gathered boxes get the collision (and surface tag) CampaignWorld.box would have given them.
func _masonry(w: Node3D, room_id: String, at: Vector3, size: Vector3, mat: Material, solid: bool, shadow: bool,
		gather: bool) -> void:
	if not gather:
		var mi: MeshInstance3D = w.box(w.room(room_id), at, size, mat, Vector3.ZERO, solid)
		if not shadow:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	_stash(room_id, mat, _bm(size), _at(at), shadow)
	if solid:
		w.collider(w.room(room_id), at, size, str(mat.get_meta(&"surface", "stone")))


## A horizontal slab cut into pieces no wider than PIECE.
func _tiles(w: Node3D, room_id: String, x0: float, z0: float, x1: float, z1: float, y0: float, y1: float, mat: Material,
		shadow: bool, gather: bool) -> void:
	var nx := maxi(1, ceili((x1 - x0) / PIECE - 0.001))
	var nz := maxi(1, ceili((z1 - z0) / PIECE - 0.001))
	var size := Vector3((x1 - x0) / float(nx), y1 - y0, (z1 - z0) / float(nz))
	for ix in nx:
		for iz in nz:
			var at := Vector3(x0 + size.x * (float(ix) + 0.5), (y0 + y1) * 0.5, z0 + size.z * (float(iz) + 0.5))
			_masonry(w, room_id, at, size, mat, true, shadow, gather)


## A run of masonry along a wall's long axis (`across` is its thickness range), cut into pieces no longer than PIECE.
func _run(w: Node3D, room_id: String, north_south: bool, across0: float, across1: float, from: float, to: float,
		y0: float, y1: float, mat: Material, solid: bool, shadow: bool, gather: bool) -> void:
	var n := maxi(1, ceili((to - from) / PIECE - 0.001))
	var step := (to - from) / float(n)
	var mid := (across0 + across1) * 0.5
	var thick := across1 - across0
	for i in n:
		var along := from + step * (float(i) + 0.5)
		var at := Vector3(mid, (y0 + y1) * 0.5, along) if north_south else Vector3(along, (y0 + y1) * 0.5, mid)
		var size := Vector3(thick, y1 - y0, step) if north_south else Vector3(step, y1 - y0, thick)
		_masonry(w, room_id, at, size, mat, solid, shadow, gather)


## One wall table entry: masonry between the openings, sills and lintels at them, merlons and snow on the outdoor tops.
func _wall(w: Node3D, spec: Array, north_south: bool) -> void:
	var room_id := str(spec[0])
	var a0 := float(spec[1])
	var a1 := float(spec[2])
	var from := float(spec[3])
	var to := float(spec[4])
	var top := float(spec[5])
	var mat: Material = _m[spec[6]]
	var outdoor := bool(spec[8])
	var cuts: Array = (spec[7] as Array).duplicate()
	cuts.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var at := from
	for o: Array in cuts:
		var lo := float(o[0])
		var hi := float(o[1])
		var head := float(o[2])
		var sill := float(o[3])
		if lo > at + 0.001:
			_run(w, room_id, north_south, a0, a1, at, lo, -0.3, top, mat, true, true, outdoor)
		if sill > 0.001:
			_run(w, room_id, north_south, a0, a1, lo, hi, -0.3, sill, mat, true, true, outdoor)
		if top > head + 0.001:
			_run(w, room_id, north_south, a0, a1, lo, hi, head, top, mat, true, true, outdoor)
		at = hi
	if to > at + 0.001:
		_run(w, room_id, north_south, a0, a1, at, to, -0.3, top, mat, true, true, outdoor)
	if not outdoor:
		return
	# the bunker front belongs to the armory, but only the courtyard ever sees over it
	var crest := "c5_kennel_yard" if room_id == "c5_armory" else room_id
	# the blast gate wall spans the whole landing zone: its snow joins the landing zone's ground cells
	var snow_crest := "c5_frozen_lz" if not north_south and room_id == "c5_sally_port" and a0 < -20.0 else crest
	_run(w, snow_crest, north_south, a0 - 0.04, a1 + 0.04, from, to, top, top + 0.08, _m["snow"], false, false, true)
	var count := maxi(1, int((to - from) / 1.7))
	var pitch := (to - from) / float(count)
	for k in count:
		var c := from + pitch * (float(k) + 0.5)
		_run(w, crest, north_south, a0, a1, c - 0.42, c + 0.42, top + 0.08, top + 0.55, mat, false, true, true)
		_run(w, snow_crest, north_south, a0 - 0.03, a1 + 0.03, c - 0.45, c + 0.45, top + 0.55, top + 0.62, _m["snow"],
				false, false, true)


func _glowing(w: Node3D, key: String, energy := 1.7) -> StandardMaterial3D:
	var cache := "%s_%.1f" % [key, energy]
	if not _glow.has(cache):
		_glow[cache] = w.emissive(LAMP_COLORS[key], energy)
	return _glow[cache]


func _lamp(w: Node3D, spec: Array) -> void:
	var g: Node3D = w.room(spec[0])
	var pos := Vector3(spec[1], spec[2], spec[3])
	var ceiling := float(spec[4])
	var key := str(spec[5])
	w.box(g, Vector3(pos.x, ceiling - 0.035, pos.z), Vector3(0.52, 0.07, 0.24), _m["steel"])
	w.box(g, Vector3(pos.x, ceiling - 0.082, pos.z), Vector3(0.40, 0.025, 0.15), _glowing(w, key))
	w.omni(g, pos, LAMP_COLORS[key], float(spec[6]), float(spec[7]), float(spec[8]))


## A wall lantern: the central caged lamp of the scanned set, its bulb and its unshadowed omni.
func _sconce(w: Node3D, spec: Array) -> void:
	var g: Node3D = w.room(spec[0])
	var face := Vector3(spec[1], spec[2], spec[3])
	var yaw := float(spec[4])
	var out := Basis(Vector3.UP, yaw) * Vector3.BACK
	var lamp := _model(w, "caged_sconce")
	if lamp != null:
		var keep: Node3D = w._find_named(lamp, "industrial_caged_sconce_c")
		if keep != null:
			for part: Node in lamp.find_children("*", "MeshInstance3D", true, false):
				if part != keep:
					part.get_parent().remove_child(part)
					part.free()
		lamp.position = face + out * 0.062 - Vector3(0.0, 0.09, 0.0)
		lamp.rotation.y = yaw
		lamp.set_meta(&"static_prop", true)
		g.add_child(lamp)
	w.box(g, face + out * 0.095, Vector3(0.045, 0.07, 0.045), _glowing(w, "warm", 2.4), Vector3(0.0, yaw, 0.0))
	w.omni(g, face + out * 0.38, LAMP_COLORS["warm"], float(spec[5]), float(spec[6]), float(spec[7]))


func _sign(w: Node3D, g: Node3D, pos: Vector3, yaw: float, text_line: String) -> void:
	var width := 0.14 + 0.105 * float(text_line.length())
	var plate := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(width, 0.30, 0.016)
	plate.mesh = bm
	plate.material_override = _m["steel"]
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


func _pipe(w: Node3D, g: Node3D, from: Vector3, to: Vector3, radius: float, mat: Material) -> void:
	var run := to - from
	var length := run.length()
	var n := maxi(1, ceili(length / 3.8 - 0.001))
	var axis := run / length
	for i in n:
		w.rod(g, from + run * ((float(i) + 0.5) / float(n)), length / float(n), radius, mat, axis)


func _stain(w: Node3D, g: Node3D, x: float, z: float, size: float, roll: float) -> void:
	w.decal(g, Vector3(x, 0.0, z), Vector3.UP, Vector2(size, size), "res://assets/textures/blood_decal.png",
			Color(0.62, 0.55, 0.55, 0.9), roll, 0.35)


## A plank-topped table or bench on four square legs.
func _table(w: Node3D, g: Node3D, x: float, z: float, sx: float, sz: float, top: float, mat: Material) -> void:
	w.box(g, Vector3(x, top - 0.035, z), Vector3(sx, 0.07, sz), mat)
	for ix: float in [-1.0, 1.0]:
		for iz: float in [-1.0, 1.0]:
			w.box(g, Vector3(x + ix * (sx * 0.5 - 0.07), (top - 0.07) * 0.5, z + iz * (sz * 0.5 - 0.07)),
					Vector3(0.08, top - 0.07, 0.08), mat)
	w.box(g, Vector3(x, top * 0.32, z), Vector3(sx - 0.12, 0.04, sz - 0.12), mat)


## A field radio, `pos` the middle of its base, its front turned `yaw` from +z: the hero set (a lit dial, a transmit
## lamp that answers radio voices); without it a case, dial, knobs and whip antenna facing +z.
func _radio(w: Node3D, g: Node3D, pos: Vector3, antenna: float, yaw := 0.0, hero_id := "c5_radio") -> void:
	if w.hero_prop(g, "radio", pos, yaw, {"id": hero_id}) != null:
		return
	w.box(g, pos + Vector3(0.0, 0.13, 0.0), Vector3(0.44, 0.26, 0.24), _m["steel"])
	w.box(g, pos + Vector3(-0.09, 0.16, 0.122), Vector3(0.14, 0.07, 0.006), _glowing(w, "green", 1.2))
	for k in 3:
		w.rod(g, pos + Vector3(0.05 + 0.065 * float(k), 0.09, 0.13), 0.025, 0.018, _m["iron"], Vector3.BACK)
	w.rod(g, pos + Vector3(0.17, 0.26 + antenna * 0.5, -0.06), antenna, 0.006, _m["iron"])


func _place_props(w: Node3D, rooms_wanted: Array) -> void:
	for p: Array in PROPS:
		if rooms_wanted.has(str(p[0])):
			w.prop(w.room(p[0]), str(p[1]), Vector3(p[2], p[3], p[4]), float(p[5]), Vector3.ONE * float(p[6]))


func _place_lamps(w: Node3D, rooms_wanted: Array) -> void:
	for lamp: Array in LAMPS:
		if rooms_wanted.has(str(lamp[0])):
			_lamp(w, lamp)
	for s: Array in SCONCES:
		if rooms_wanted.has(str(s[0])):
			_sconce(w, s)


func _place_cover(w: Node3D, rooms_wanted: Array) -> void:
	for s: Array in SANDBAGS:
		if rooms_wanted.has(str(s[0])):
			_sandbags(w, str(s[0]), float(s[1]), float(s[2]), float(s[3]), float(s[4]), int(s[5]))
	for d: Array in DRIFTS:
		if rooms_wanted.has(str(d[0])):
			_drift(str(d[0]), Vector3(d[1], 0.0, d[2]), Vector3(d[3], 0.0, d[4]), Vector3(d[5], 0.0, d[6]), float(d[7]))


static func _squircle(v: float, e: float) -> float:
	return signf(v) * pow(absf(v), e)


## One filled sandbag: a superellipsoid, flat-bellied and round-cornered (`scale` flattens it into its snow crust).
static func _bag_mesh(scale := Vector3.ONE) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lat := 6
	var lon := 12
	for i in lat + 1:
		var v := -PI * 0.5 + PI * float(i) / float(lat)
		for j in lon + 1:
			var u := -PI + TAU * float(j) / float(lon)
			var ring := _squircle(cos(v), 0.55)
			var pinch := 1.0 - 0.16 * pow(absf(cos(u)), 8.0)
			st.set_uv(Vector2(2.0 * float(j) / float(lon), float(i) / float(lat)))
			st.add_vertex(Vector3(0.31 * ring * _squircle(cos(u), 0.45), 0.105 * _squircle(sin(v), 0.7) * pinch,
					0.19 * ring * _squircle(sin(u), 0.45)) * scale)
	for i2 in lat:
		for j2 in lon:
			var a := i2 * (lon + 1) + j2
			var c := a + lon + 1
			for index: int in [a, a + 1, c + 1, a, c + 1, c]:
				st.add_index(index)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


## Courses of bags laid in bond, with a crust of snow on the top ones and one box of collision.
func _sandbags(w: Node3D, room_id: String, x0: float, z0: float, x1: float, z1: float, courses: int) -> void:
	if _bag == null:
		_bag = _bag_mesh()
		_crust = _bag_mesh(Vector3(0.86, 0.26, 0.80))
	var g: Node3D = w.room(room_id)
	var along_x := (x1 - x0) >= (z1 - z0)
	var length := (x1 - x0) if along_x else (z1 - z0)
	var depth := (z1 - z0) if along_x else (x1 - x0)
	var middle := Vector3((x0 + x1) * 0.5, 0.0, (z0 + z1) * 0.5)
	var rows := maxi(1, int(round(depth / 0.45)))
	var parts: Array = []
	var outdoor := OUTDOOR_ROOMS.has(room_id)
	for k in courses:
		var shift := 0.28 if k % 2 == 1 else 0.0
		var n := maxi(1, int((length - shift) / 0.56))
		var pitch := (length - shift) / float(n)
		for r in rows:
			var across := -depth * 0.5 + depth * (float(r) + 0.5) / float(rows)
			for i in n:
				var u := -length * 0.5 + shift * 0.5 + pitch * (float(i) + 0.5) + (shift * 0.5 if i % 2 == 0 else -shift * 0.2)
				u = clampf(u, -length * 0.5 + 0.28, length * 0.5 - 0.28)
				var jitter := sin(float(i) * 12.9 + float(k) * 4.1 + float(r) * 2.3)
				var y := 0.105 + 0.18 * float(k)
				var pos := middle + (Vector3(u, y, across) if along_x else Vector3(across, y, u))
				var basis := Basis(Vector3.UP, (0.0 if along_x else PI * 0.5) + 0.07 * jitter)
				parts.append([_bag, Transform3D(basis, pos)])
				if k == courses - 1 and outdoor:
					_stash(room_id, _m["snow"], _crust, Transform3D(basis, pos + Vector3(0.0, 0.092, 0.0)), false)
	_merged(g, parts, _m["canvas"], "Sandbags")
	var h := 0.21 + 0.18 * float(courses - 1)
	w.collider(g, middle + Vector3(0.0, h * 0.5, 0.0), Vector3(x1 - x0, h, z1 - z0), "snow")


## The drift's surface `d` metres along from `a` and `c` (0 at the wall .. 1 at its toe) across: highest against the
## wall, feathering into the floor, pinched off over its last metre at each end.
static func _drift_point(a: Vector3, along: Vector3, inward: Vector3, height: float, length: float, d: float,
		c: float) -> Vector3:
	var base := a + along * d
	var s := base.x * 1.7 + base.z * 2.3
	var swell := 0.80 + 0.20 * sin(s * 0.9) + 0.08 * sin(s * 2.7)
	var taper := smoothstep(0.0, 1.2, d) * smoothstep(0.0, 1.2, length - d)
	var reach := (0.75 + 0.2 * sin(s * 0.6)) * (0.45 + 0.55 * taper)
	var y := height * swell * taper * pow(maxf(1.0 - c, 0.0), 1.7) - 0.012 * c
	return base + inward * (reach * c) + Vector3(0.0, y, 0.0)


## One short length of a drift. Normals come from the surface itself, so neighbouring lengths shade without seams.
func _drift_mesh(a: Vector3, along: Vector3, inward: Vector3, height: float, length: float, from_d: float,
		to_d: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along_n := maxi(2, ceili((to_d - from_d) / 0.55))
	var across_n := 5
	var flip := inward.cross(along).y < 0.0
	for i in along_n + 1:
		var d := lerpf(from_d, to_d, float(i) / float(along_n))
		for j in across_n + 1:
			var c := float(j) / float(across_n)
			var run_d := (_drift_point(a, along, inward, height, length, d + 0.05, c)
					- _drift_point(a, along, inward, height, length, d - 0.05, c))
			var run_c := (_drift_point(a, along, inward, height, length, d, c + 0.05)
					- _drift_point(a, along, inward, height, length, d, c - 0.05))
			var normal := run_d.cross(run_c).normalized()
			st.set_normal(normal if normal.y >= 0.0 else -normal)
			st.set_uv(Vector2(d, c))
			st.add_vertex(_drift_point(a, along, inward, height, length, d, c))
	for i2 in along_n:
		for j2 in across_n:
			var p0 := i2 * (across_n + 1) + j2
			var p1 := p0 + across_n + 1
			var p2 := p1 + 1
			var p3 := p0 + 1
			var order: Array = [p0, p2, p1, p0, p3, p2] if flip else [p0, p1, p2, p0, p2, p3]
			for index: int in order:
				st.add_index(index)
	st.generate_tangents()
	return st.commit()


func _drift(room_id: String, from: Vector3, to: Vector3, inward: Vector3, height: float) -> void:
	var length := from.distance_to(to)
	var along := (to - from) / length
	# short lengths, so that each fits whichever ground cell it lies on
	var n := maxi(1, ceili(length / 1.6))
	for i in n:
		var mesh := _drift_mesh(from, along, inward, height, length, length * float(i) / float(n),
				length * float(i + 1) / float(n))
		_stash(room_id, _m["snow"], mesh, Transform3D(), false)


## The iron stake a ground beacon or strobe head hangs from (`pos` is the head's own position).
func _stake(w: Node3D, g: Node3D, pos: Vector3) -> void:
	var h := pos.y + 0.03
	w.rod(g, Vector3(pos.x - 0.22, h * 0.5, pos.z), h, 0.018, _m["rust"])
	w.rod(g, Vector3(pos.x - 0.105, pos.y + 0.014, pos.z), 0.25, 0.013, _m["rust"], Vector3.RIGHT)
	w.box(g, Vector3(pos.x - 0.22, 0.012, pos.z), Vector3(0.18, 0.024, 0.18), _m["iron"])


func _place_stakes(w: Node3D, room_wanted: String) -> void:
	for b: Dictionary in beacons():
		if str(b["room"]) == room_wanted:
			_stake(w, w.room(room_wanted), b["pos"])


# ---- the shaft and the armory -----------------------------------------------------------------------------------------

func _build_indoor(w: Node3D) -> void:
	_place_lamps(w, ["c5_airlock", "c5_armory"])
	_place_props(w, ["c5_airlock", "c5_armory"])
	var air: Node3D = w.room("c5_airlock")
	# the freight car that brought Marlow up
	for side: float in [-1.37, 1.37]:
		w.box(air, Vector3(side, 1.05, 73.65), Vector3(0.05, 0.06, 2.5), _m["iron"])
	w.box(air, Vector3(1.375, 1.32, 73.0), Vector3(0.05, 0.42, 0.28), _m["iron"])
	w.box(air, Vector3(1.345, 1.40, 73.0), Vector3(0.02, 0.07, 0.07), _glowing(w, "green"))
	# bench, floor grate, overhead pipe runs
	w.box(air, Vector3(-3.6, 0.47, 63.0), Vector3(0.5, 0.06, 2.0), _m["steel"])
	for z: float in [62.1, 63.9]:
		w.box(air, Vector3(-3.6, 0.22, z), Vector3(0.44, 0.44, 0.06), _m["iron"])
	for k in 9:
		w.box(air, Vector3(0.0, 0.006, 65.2 + 0.2 * float(k)), Vector3(1.8, 0.012, 0.07), _m["iron"])
	for x: float in [-3.75, 3.75]:
		_pipe(w, air, Vector3(x, 2.82, 60.2), Vector3(x, 2.82, 71.8), 0.07, _m["iron"])
		_pipe(w, air, Vector3(x, 2.6, 60.2), Vector3(x, 2.6, 71.8), 0.035, _m["rust"])
	# Halloran's wall speaker and the hatch control
	w.box(air, Vector3(2.1, 2.35, 60.05), Vector3(0.42, 0.34, 0.1), _m["steel"])
	for k2 in 5:
		w.box(air, Vector3(2.1, 2.24 + 0.055 * float(k2), 60.107), Vector3(0.30, 0.018, 0.012), _m["iron"])
	w.box(air, Vector3(2.26, 2.47, 60.107), Vector3(0.04, 0.04, 0.015), _glowing(w, "red"))
	w.box(air, Vector3(1.55, 1.35, 60.04), Vector3(0.22, 0.34, 0.07), _m["iron"])
	w.box(air, Vector3(1.55, 1.43, 60.082), Vector3(0.06, 0.06, 0.015), _glowing(w, "green"))
	_sign(w, air, Vector3(0.0, 2.9, 60.009), 0.0, "FORT BLACKWOOD ARMORY")
	_sign(w, air, Vector3(0.0, 2.9, 71.991), PI, "SURFACE SHAFT")
	_stain(w, air, -1.4, 64.8, 1.3, 0.7)

	var arm: Node3D = w.room("c5_armory")
	_armory_furniture(w, arm)
	_honor_case(w, arm)
	_co_office(w, arm)
	# the latch key lives in the one locker left open
	var locker: Node3D = w._add_glb(arm, "drawer_cabinet", Vector3(-11.4, 0.0, 40.28))
	if locker != null:
		var drawer: Node3D = w._find_named(locker, "drawer_cabinet_drawer_01")
		if drawer != null:
			drawer.position.z += 0.18
		w.compact(locker)
		locker.set_meta(&"static_prop", true)
	w.box(arm, Vector3(1.7, 1.35, 40.04), Vector3(0.24, 0.38, 0.07), _m["iron"])
	w.box(arm, Vector3(1.7, 1.45, 40.082), Vector3(0.07, 0.07, 0.015), _glowing(w, "red"))
	# the long-gun rack by the bunker door: lock bar thrown up, every slot emptied by whoever left in a hurry
	w.hero_prop(arm, "gun_rack", Vector3(4.6, 0.0, 40.0), 0.0, {"id": "c5_rifle_rack", "active": true,
			"collider": [[Vector3(0.0, 0.65, 0.23), Vector3(1.32, 1.3, 0.46)]]})
	_sign(w, arm, Vector3(0.0, 3.08, 40.009), 0.0, "INNER COURTYARD")
	var hazard := StandardMaterial3D.new()
	hazard.albedo_texture = w._tex_hazard()
	hazard.roughness = 0.62
	_m["hazard"] = hazard
	w._floor_quad(arm, Vector3(0.0, 0.006, 40.4), Vector2(2.6, 0.28), 0.0, hazard)
	w._floor_quad(air, Vector3(0.0, 0.006, 60.4), Vector2(2.4, 0.28), 0.0, hazard)
	_stain(w, arm, -11.6, 57.2, 1.5, 2.1)
	_stain(w, arm, 0.9, 42.6, 1.4, 0.4)


func _armory_furniture(w: Node3D, arm: Node3D) -> void:
	# stone piers carrying the vault
	for x: float in [-6.0, 2.0]:
		w.box(arm, Vector3(x, 1.7, 50.0), Vector3(0.6, 3.4, 0.6), _m["stone"])
		w.box(arm, Vector3(x, 0.16, 50.0), Vector3(0.78, 0.32, 0.78), _m["stone"])
		w.box(arm, Vector3(x, 3.26, 50.0), Vector3(0.82, 0.28, 0.82), _m["stone"])
	# the armorer's bench the M16 lies on, with its pegboard rail
	_table(w, arm, -12.6, 52.0, 0.8, 2.4, 0.9, _m["wood"])
	w.box(arm, Vector3(-12.97, 1.5, 52.0), Vector3(0.05, 0.1, 2.4), _m["wood"])
	for k in 6:
		w.rod(arm, Vector3(-12.9, 1.5, 51.0 + 0.4 * float(k)), 0.1, 0.012, _m["iron"], Vector3.RIGHT)
	# steel racking: west wall and south-east corner
	_shelving(w, arm, Vector3(-12.72, 0.0, 45.5), 3.0, true)
	_shelving(w, arm, Vector3(10.0, 0.0, 59.4), 3.0, false)
	# the duty officer's map table
	_table(w, arm, 4.0, 56.0, 2.2, 1.2, 0.86, _m["wood"])
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.62, 0.58, 0.46)
	paper.roughness = 0.92
	var ink := StandardMaterial3D.new()
	ink.albedo_color = Color(0.45, 0.05, 0.04)
	ink.roughness = 0.7
	_m["paper"] = paper
	_m["ink"] = ink
	w.box(arm, Vector3(3.8, 0.863, 55.95), Vector3(1.3, 0.005, 0.85), paper)
	for s: Array in [[3.4, 55.8, 0.4], [3.9, 56.1, -0.7], [4.25, 55.75, 1.2]]:
		w.box(arm, Vector3(s[0], 0.868, s[1]), Vector3(0.36, 0.003, 0.018), ink, Vector3(0.0, float(s[2]), 0.0))
	_radio(w, arm, Vector3(4.8, 0.86, 55.7), 0.7, -0.15, "c5_armory_radio")
	_medkit(w, arm, Vector3(4.7, 0.86, 56.22), -0.4, "c5_armory_medkit", -58.0)


## A medkit left open on a table (`lid_deg` about its hinge); without the hero model, the plain medical box.
func _medkit(w: Node3D, g: Node3D, pos: Vector3, yaw: float, hero_id: String, lid_deg: float) -> void:
	if w.hero_prop(g, "medkit", pos, yaw, {"id": hero_id, "lid_deg": lid_deg}) == null:
		w.prop(g, "medical_box", pos, yaw)


## Open steel racking loaded with ammunition tins; `along_z` runs it along a west or east wall.
func _shelving(w: Node3D, g: Node3D, pos: Vector3, length: float, along_z: bool) -> void:
	var run := Vector3.BACK if along_z else Vector3.RIGHT
	var deep := Vector3.RIGHT if along_z else Vector3.BACK
	for u: float in [-0.5, 0.0, 0.5]:
		for v: float in [-0.24, 0.24]:
			w.box(g, pos + run * (u * (length - 0.06)) + deep * v + Vector3(0.0, 1.0, 0.0), Vector3(0.05, 2.0, 0.05),
					_m["iron"])
	var size := Vector3(0.53, 0.035, length) if along_z else Vector3(length, 0.035, 0.53)
	for y: float in [0.28, 0.98, 1.68]:
		w.box(g, pos + Vector3(0.0, y, 0.0), size, _m["steel"])
		for k in 3:
			var model := "ammo_box" if (k + int(y * 10.0)) % 3 != 0 else "wooden_crate"
			var at := pos + run * (-0.95 + 0.95 * float(k)) + Vector3(0.0, y + 0.02, 0.0)
			var yaw := (PI * 0.5 if along_z else 0.0) + 0.12 * float(k - 1)
			if model == "ammo_box":
				yaw += PI * 0.5
			w.prop(g, model, at, yaw, Vector3.ONE * (0.9 if model == "wooden_crate" else 1.0))


## The wall cabinet behind a glass door: back, lining, four sides and two pegs under what hangs in it.
func _cabinet(w: Node3D, g: Node3D, centre: Vector3, yaw: float, width: float, height: float, depth: float,
		pegs: Array) -> void:
	var basis := Basis(Vector3.UP, yaw)
	var turned := Vector3(0.0, yaw, 0.0)
	var velvet := StandardMaterial3D.new()
	velvet.albedo_color = Color(0.20, 0.025, 0.03)
	velvet.roughness = 0.97
	# local +Z is out of the wall; the wall face is `depth` behind `centre`
	w.box(g, centre + basis * Vector3(0.0, 0.0, -depth + 0.015), Vector3(width, height, 0.03), _m["wood"], turned)
	w.box(g, centre + basis * Vector3(0.0, 0.0, -depth + 0.034), Vector3(width - 0.08, height - 0.08, 0.008), velvet, turned)
	for sx: float in [-1.0, 1.0]:
		w.box(g, centre + basis * Vector3(sx * (width * 0.5 - 0.02), 0.0, -depth * 0.5), Vector3(0.04, height, depth),
				_m["wood"], turned)
	for sy: float in [-1.0, 1.0]:
		w.box(g, centre + basis * Vector3(0.0, sy * (height * 0.5 - 0.02), -depth * 0.5), Vector3(width, 0.04, depth),
				_m["wood"], turned)
	for peg: Vector2 in pegs:
		var from := -depth + 0.03
		var to := -0.11
		w.rod(g, centre + basis * Vector3(peg.x, peg.y, (from + to) * 0.5), to - from, 0.009, _m["brass"], basis * Vector3.BACK)


func _honor_case(w: Node3D, arm: Node3D) -> void:
	_cabinet(w, arm, Vector3(-4.6, 1.35, 40.24), 0.0, 1.4, 0.66, 0.24, [Vector2(-0.25, -0.03), Vector2(0.27, -0.06)])
	_sign(w, arm, Vector3(-4.6, 1.95, 40.009), 0.0, "HONOR GUARD  1943")


func _co_office(w: Node3D, arm: Node3D) -> void:
	_cabinet(w, arm, Vector3(12.76, 1.35, 50.0), -PI * 0.5, 0.72, 0.56, 0.24, [Vector2(-0.09, -0.05), Vector2(0.10, -0.055)])
	_table(w, arm, 11.2, 45.0, 1.4, 0.8, 0.78, _m["wood"])
	# the final order on tape, cued on the desk beside the dossier it came with (a field radio without the recorder)
	if w.hero_prop(arm, "tape_deck", Vector3(11.6, 0.78, 44.86), 0.08, {"id": "c5_co_tape", "item": "c5_i_dossier"}) == null:
		_radio(w, arm, Vector3(11.65, 0.78, 44.8), 0.4, 0.0, "c5_co_radio")
	# a desk lamp left burning
	w.rod(arm, Vector3(10.7, 0.8, 44.8), 0.04, 0.08, _m["brass"])
	w.rod(arm, Vector3(10.7, 0.99, 44.8), 0.34, 0.012, _m["brass"])
	w.box(arm, Vector3(10.76, 1.16, 44.8), Vector3(0.2, 0.06, 0.12), _m["brass"])
	w.box(arm, Vector3(10.78, 1.127, 44.8), Vector3(0.13, 0.008, 0.08), _glowing(w, "warm", 2.4))
	# the chair, pushed back from the desk
	w.box(arm, Vector3(11.45, 0.46, 44.05), Vector3(0.46, 0.05, 0.44), _m["wood"])
	w.box(arm, Vector3(11.45, 0.78, 43.85), Vector3(0.46, 0.46, 0.04), _m["wood"])
	for ix: float in [-0.19, 0.19]:
		for iz: float in [-0.18, 0.18]:
			w.box(arm, Vector3(11.45 + ix, 0.23, 44.05 + iz), Vector3(0.04, 0.46, 0.04), _m["wood"])
	_sign(w, arm, Vector3(7.591, 2.78, 48.0), -PI * 0.5, "COMMANDING OFFICER")
	_stain(w, arm, 10.2, 49.4, 1.1, 1.3)


# ---- outdoors ---------------------------------------------------------------------------------------------------------

func _build_yard(w: Node3D) -> void:
	_place_lamps(w, ["c5_kennel_yard"])
	_place_props(w, ["c5_kennel_yard"])
	_place_cover(w, ["c5_kennel_yard"])
	_place_stakes(w, "c5_kennel_yard")
	var yard: Node3D = w.room("c5_kennel_yard")
	# the K9 run: two pens, both gates already thrown open
	for run: Array in [[18.0, 20.8], [23.2, 28.4], [30.8, 34.0]]:
		w.bar_section(yard, float(run[0]), float(run[1]), 11.5, 2.2, true)
	for z: float in [18.0, 26.0, 34.0]:
		w.bar_section(yard, 11.5, 16.0, z, 2.2, false)
	for gz: float in [20.8, 23.2, 28.4, 30.8]:
		w.box(yard, Vector3(11.5, 1.15, gz), Vector3(0.1, 2.3, 0.1), _m["iron"])
	# the gates, swung back into their pens
	for gate_z: float in [20.87, 28.47]:
		for k in 15:
			w.rod(yard, Vector3(11.62 + 0.12 * float(k), 1.1, gate_z), 2.1, 0.015, _m["rust"])
		for y: float in [0.1, 1.15, 2.12]:
			w.box(yard, Vector3(12.44, y, gate_z), Vector3(1.79, 0.045, 0.04), _m["iron"])
		w.collider(yard, Vector3(12.44, 1.1, gate_z), Vector3(1.8, 2.2, 0.07), "metal", true)
	_dog_house(w, yard, Vector3(15.25, 0.0, 19.2))
	_dog_house(w, yard, Vector3(15.25, 0.0, 32.8))
	for bowl: Array in [[12.6, 19.6], [12.5, 32.6]]:
		w.rod(yard, Vector3(bowl[0], 0.045, bowl[1]), 0.09, 0.17, _m["steel"])
	_sign(w, yard, Vector3(11.476, 1.75, 25.0), -PI * 0.5, "K9 KENNELS")
	_sign(w, yard, Vector3(0.0, 3.3, 39.391), PI, "FORT ARMORY")
	# the arch to the sally port: stone jambs and a keystone
	for x: float in [-12.1, -7.9]:
		w.box(yard, Vector3(x, 1.8, 6.1), Vector3(0.6, 3.6, 0.2), _m["stone"])
	w.box(yard, Vector3(-10.0, 3.78, 6.1), Vector3(4.8, 0.36, 0.2), _m["stone"])
	w.box(yard, Vector3(-10.0, 3.82, 6.16), Vector3(0.5, 0.62, 0.22), _m["stone"])
	_sign(w, yard, Vector3(-10.0, 4.4, 6.009), 0.0, "SALLY PORT")
	_stain(w, yard, -0.8, 33.4, 1.8, 1.2)
	_stain(w, yard, 5.2, 17.0, 1.6, 2.7)
	_stain(w, yard, 12.4, 22.0, 1.5, 0.3)
	w._add_fog_volume(yard, Vector3(0.0, 0.45, 22.0), Vector3(30.0, 0.9, 30.0), Color(0.75, 0.82, 0.95), 0.035)


func _dog_house(w: Node3D, g: Node3D, pos: Vector3) -> void:
	w.box(g, pos + Vector3(0.0, 0.36, 0.0), Vector3(1.2, 0.72, 1.4), _m["planks"])
	# the doorway, a dark panel on the side that faces the run
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.008, 0.007, 0.006)
	dark.roughness = 1.0
	w.box(g, pos + Vector3(-0.604, 0.27, 0.0), Vector3(0.01, 0.52, 0.5), dark)
	# gable boards under the pitch
	w.box(g, pos + Vector3(0.0, 0.78, 0.0), Vector3(1.19, 0.13, 0.92), _m["planks"])
	w.box(g, pos + Vector3(0.0, 0.89, 0.0), Vector3(1.19, 0.10, 0.44), _m["planks"])
	for side: float in [-1.0, 1.0]:
		w.box(g, pos + Vector3(0.0, 0.87, side * 0.34), Vector3(1.34, 0.06, 0.84), _m["wood"], Vector3(side * 0.42, 0.0, 0.0))
		w.box(g, pos + Vector3(0.0, 0.915, side * 0.34), Vector3(1.28, 0.045, 0.78), _m["snow"], Vector3(side * 0.42, 0.0, 0.0))


## Three crossed rails welded into an anti-vehicle hedgehog.
func _hedgehog(w: Node3D, g: Node3D, pos: Vector3) -> void:
	for axis: Vector3 in [Vector3(1.0, 1.0, 0.35), Vector3(-0.35, 1.0, 1.0), Vector3(-1.0, 1.0, -0.6)]:
		w.rod(g, pos + Vector3(0.0, 0.52, 0.0), 1.7, 0.055, _m["rust"], axis.normalized())


func _build_sally(w: Node3D) -> void:
	_place_lamps(w, ["c5_sally_port", "c5_gatehouse"])
	_place_props(w, ["c5_sally_port", "c5_gatehouse"])
	_place_cover(w, ["c5_sally_port", "c5_gatehouse"])
	_place_stakes(w, "c5_sally_port")
	var port: Node3D = w.room("c5_sally_port")
	_hedgehog(w, port, Vector3(-12.0, 0.0, -2.0))
	_hedgehog(w, port, Vector3(2.0, 0.0, -14.0))
	# buttresses either side of the blast gate
	for x: float in [-7.5, -2.5]:
		w.box(port, Vector3(x, 3.0, -19.75), Vector3(1.0, 6.0, 0.5), _m["stone"])
		w.box(port, Vector3(x, 6.04, -19.75), Vector3(1.1, 0.1, 0.6), _m["snow"])
	w.box(port, Vector3(-5.0, 4.34, -19.94), Vector3(4.0, 0.22, 0.12), _m["iron"])
	_sign(w, port, Vector3(-5.0, 4.85, -19.991), 0.0, "BLAST GATE  LZ")
	var hazard: StandardMaterial3D = _m["hazard"]
	w._floor_quad(port, Vector3(-5.0, 0.006, -19.4), Vector2(3.8, 0.3), 0.0, hazard)
	_stain(w, port, -8.2, -12.4, 1.9, 0.9)
	_stain(w, port, -3.6, -4.4, 1.4, 2.2)

	var house: Node3D = w.room("c5_gatehouse")
	# the hanging lamp over the middle of the floor
	var lamp: Node3D = w._add_glb(house, "hanging_industrial_lamp", Vector3(10.0, 3.4, -9.0))
	if lamp != null:
		lamp.set_meta(&"static_prop", true)
	w.box(house, Vector3(10.0, 2.12, -9.0), Vector3(0.09, 0.05, 0.09), _glowing(w, "warm", 2.4))
	w.omni(house, Vector3(10.0, 2.1, -9.0), LAMP_COLORS["warm"], 0.9, 1.15, 5.5)
	var console: Node3D = w._add_glb(house, "prop_control_console", Vector3(13.5, 0.0, -9.0), Vector3(0.0, -PI * 0.5, 0.0))
	if console != null:
		w._biolab_console_dress(console)
		w.compact(console)
		console.set_meta(&"static_prop", true)
	# the gate override: a lever box bolted to the east wall beside the console
	w.box(house, Vector3(13.93, 1.3, -7.4), Vector3(0.14, 0.52, 0.44), _m["steel"])
	w.box(house, Vector3(13.854, 1.3, -7.4), Vector3(0.016, 0.40, 0.08), _m["iron"])
	w.rod(house, Vector3(13.76, 1.40, -7.4), 0.26, 0.018, _m["iron"], Vector3(-0.82, 0.57, 0.0))
	w.box(house, Vector3(13.65, 1.477, -7.4), Vector3(0.06, 0.06, 0.12), _glowing(w, "red"))
	w.box(house, Vector3(13.854, 1.5, -7.27), Vector3(0.012, 0.05, 0.05), _glowing(w, "green"))
	_pipe(w, house, Vector3(13.93, 1.58, -7.4), Vector3(13.93, 3.38, -7.4), 0.03, _m["iron"])
	_sign(w, house, Vector3(13.99, 2.1, -7.4), -PI * 0.5, "GATE OVERRIDE")
	_table(w, house, 12.6, -3.0, 1.4, 0.8, 0.8, _m["wood"])
	# the gate crew's table: their radio and the medkit they got open, both turned to the room
	_radio(w, house, Vector3(12.85, 0.8, -3.05), 0.8, -2.12, "c5_gate_radio")
	_medkit(w, house, Vector3(12.2, 0.8, -2.95), -2.35, "c5_gate_medkit", -100.0)
	# spent belt links and brass around the nest
	for k in 18:
		var a := float(k) * 2.4
		var r := 0.25 + 0.035 * float(k)
		w.rod(house, Vector3(8.05 + cos(a) * r * 0.5, 0.008, -10.6 + sin(a) * r), 0.045, 0.006, _m["brass"],
				Vector3(cos(a * 3.0), 0.0, sin(a * 3.0)))
	_stain(w, house, 10.1, -3.4, 1.3, 0.2)


func _build_lz(w: Node3D) -> void:
	_place_lamps(w, ["c5_frozen_lz"])
	_place_props(w, ["c5_frozen_lz"])
	_place_cover(w, ["c5_frozen_lz"])
	_place_stakes(w, "c5_frozen_lz")
	var lz: Node3D = w.room("c5_frozen_lz")
	for big: Array in [["sawmill_shed_aaa", Vector3(-15.5, 0.0, -27.0), 0.0, Vector3.ONE * 0.55],
			["coast_rocks", Vector3(-15.51, 0.30, -56.82), 0.0, Vector3(0.12, 0.30, 0.12)],
			["coast_rocks", Vector3(16.79, 0.30, -32.32), 0.0, Vector3(0.12, 0.30, 0.12)],
			["fallen_spruce", Vector3(8.0, 0.0, -32.0), 0.3, Vector3.ONE * 0.5],
			["fallen_spruce", Vector3(-15.5, 0.0, -40.0), PI * 0.5, Vector3.ONE * 0.5],
			["sawmill_log_stack", Vector3(13.0, 0.0, -45.0), PI * 0.5, Vector3.ONE * 0.7]]:
		w.prop(lz, str(big[0]), big[1], float(big[2]), big[3])
	_sign(w, lz, Vector3(-5.0, 5.4, -20.609), PI, "FORT BLACKWOOD")
	var hazard: StandardMaterial3D = _m["hazard"]
	w._floor_quad(lz, Vector3(-5.0, 0.006, -21.2), Vector2(3.8, 0.3), 0.0, hazard)
	# the extraction beacon on its crates (top 0.72): the LZ marking kit, its strobe, handset and signal flare in the
	# chest, lit when the holdout starts; without it a field radio, antenna mast and a rack of flares
	var kit: Node3D = w.hero_prop(lz, "flare_crate", Vector3(0.0, 0.72, -44.0), 0.0, {"id": "c5_lz_kit",
			"item": "c5_i_lz_flare", "fade": false})
	if kit == null:
		_radio(w, lz, Vector3(-0.17, 0.72, -44.0), 1.5, 0.0, "c5_lz_kit_radio")
		for k in 4:
			var x := 0.17 + 0.065 * float(k)
			w.rod(lz, Vector3(x, 0.86, -44.0), 0.28, 0.022, _m["rust"])
			w.box(lz, Vector3(x, 1.015, -44.0), Vector3(0.03, 0.03, 0.03), _glowing(w, "flare", 2.2))
	# the radio's standby glow on the snow marks the kit in the dark
	w.omni(lz, Vector3(-0.2, 1.28, -43.6), LAMP_COLORS["green"], 0.45, 0.6, 2.6)
	# the last cache, laid out on a trestle table
	_table(w, lz, -3.2, -46.1, 1.3, 1.7, 0.8, _m["wood"])
	# the evac crew's radio in the gap between the ammunition rows, facing the flare kit: Dustoff comes through it
	w.hero_prop(lz, "radio", Vector3(-2.76, 0.8, -46.09), PI * 0.5, {"id": "c5_lz_radio"})
	# strobe stakes (the heads are the holdout's own)
	for h: Dictionary in holdouts():
		for s: Dictionary in h["strobes"]:
			_stake(w, lz, s["pos"])
	# the landing ring: road flares stood in the snow
	for k2 in 6:
		var a := TAU * float(k2) / 6.0 + 0.52
		var at := Vector3(cos(a) * 8.4, 0.0, -45.0 + sin(a) * 8.4)
		w.rod(lz, at + Vector3(0.0, 0.11, 0.0), 0.22, 0.02, _m["rust"])
		w.box(lz, at + Vector3(0.0, 0.245, 0.0), Vector3(0.035, 0.055, 0.035), _glowing(w, "flare", 2.6))
	_stain(w, lz, -8.6, -45.5, 2.0, 1.1)
	_stain(w, lz, 5.2, -55.4, 1.8, 0.2)
	_stain(w, lz, 10.6, -29.4, 1.7, 2.0)
	w._add_fog_volume(lz, Vector3(0.0, 0.5, -42.0), Vector3(36.0, 1.0, 36.0), Color(0.75, 0.82, 0.95), 0.040)


## Watchtowers, the tree line and the moon: never culled by rooms, since they stand above every wall.
func _build_landmarks(w: Node3D) -> void:
	_flush_bins(w) # every drift and wall top is in by now
	_landmarks = Node3D.new()
	_landmarks.name = "Landmarks"
	w.add_child(_landmarks)
	for at: Vector3 in [Vector3(-12.2, 0.0, 35.4), Vector3(15.5, 0.0, -56.5)]:
		var tower: Node3D = w._add_glb(_landmarks, "watchtower_aaa", at)
		if tower == null:
			continue
		# the roof scan is installed valley-up (the same correction the survival map applies)
		var roof := tower.find_child("WatchtowerRoof", true, false) as Node3D
		if roof != null:
			roof.rotation.z = PI
			roof.position.y = 20.72
	for s: Array in SOLIDS:
		if str(s[0]) == "":
			w.collider(_landmarks, Vector3(s[1], s[2], s[3]), Vector3(s[4], s[5], s[6]), str(s[7]))
	var thin := OS.has_feature("web")
	for chunk: Array in TREELINE:
		var stand: Array[Transform3D] = []
		for i in chunk.size():
			if thin and i % 2 == 1:
				continue
			var xz: Array = chunk[i]
			var seed_at := float(xz[0]) * 3.1 + float(xz[1]) * 1.7
			var s := 0.92 + 0.22 * sin(seed_at)
			var basis := Basis(Vector3.UP, seed_at).scaled(Vector3(s, s, s))
			stand.append(Transform3D(basis, Vector3(float(xz[0]), 0.0, float(xz[1]))))
		w._add_glb_multimesh(_landmarks, "fir_tree", stand)
	_hang_moon()


func _hang_moon() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 1887
	noise.frequency = 0.07
	var img := Image.create_empty(96, 48, false, Image.FORMAT_RGB8)
	for y in 48:
		for x in 96:
			var v := clampf(0.80 + noise.get_noise_2d(float(x), float(y)) * 0.55, 0.45, 1.0)
			img.set_pixel(x, y, Color(v, v, v))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.albedo_color = Color(1.30, 1.45, 1.72)
	mat.disable_fog = true
	var sphere := SphereMesh.new()
	sphere.radius = 2.4
	sphere.height = 4.8
	sphere.radial_segments = 32
	sphere.rings = 16
	_moon_disc = MeshInstance3D.new()
	_moon_disc.name = "Moon"
	_moon_disc.mesh = sphere
	_moon_disc.material_override = mat
	_moon_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_moon_disc.position = MOON_DIR * 112.0
	_landmarks.add_child(_moon_disc)


# ---- doors and item visuals -------------------------------------------------------------------------------------------

func _build_fittings(w: Node3D) -> void:
	for spec: Dictionary in doors():
		var d: CampaignDoor = w.make_door(str(spec["room"]), spec)
		d.set_meta(&"initial", float(spec.get("initial", 0.0)))
		if d.door_id == "c5_d_sally_gate":
			_blast_gate(w, d, float(spec["width"]), float(spec["height"]))
		else:
			_slide_leaves(d, float(spec["width"]), float(spec["height"]))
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


## Painted-steel blast doors that part into the wall, two draws a leaf.
func _slide_leaves(d: CampaignDoor, width: float, height: float) -> void:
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
			trim.append([_bm(Vector3(half * 1.05, 0.07, 0.02)), _at(Vector3(cx, height * 0.72, face * 0.058),
					Vector3(0.0, 0.0, side * 0.62))])
			for y: float in [0.16, height * 0.49, height - 0.1]:
				for i in 5:
					trim.append([_cm(0.015, 0.014), _at(Vector3(cx - half * 0.4 + half * 0.2 * float(i), y, face * 0.042),
							Vector3(PI * 0.5, 0.0, 0.0))])
		_merged(leaf, plate, _m["steel"], "Plate")
		_merged(leaf, trim, _m["iron"], "Trim")
		d.add_leaf(leaf, Transform3D(Basis(), Vector3(side * half * 1.03, 0.0, 0.0)))
		var sb := d.add_blocker(Vector3(cx, height * 0.5, 0.0), Vector3(half - 0.01, height, 0.12), "metal")
		sb.set_meta(&"leaf_blocker", true)
	d.pass_at = 0.9


## The sally port's blast gate: two security-gate castings stretched to the arch and strapped with iron. The casting is
## a plate below and open bars above, so a steel shutter closes the bars (the landing zone is culled while it is shut).
## Straps and stripes pass through the thin casting, so they are seated on both faces.
func _blast_gate(w: Node3D, d: CampaignDoor, width: float, height: float) -> void:
	var half := width * 0.5
	var bars_from := 2.0
	for side: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.set_meta("no_batch", true)
		d.add_child(leaf)
		var cx := side * half * 0.5
		var casting := _model(w, "prop_breach_gate")
		if casting != null:
			# the casting's origin is its left edge and its lock box sits near the right one: the right leaf is turned
			# about so that both locks meet in the middle
			casting.position = Vector3(side * (half + 0.03), 0.0, 0.0)
			casting.rotation.y = 0.0 if side < 0.0 else PI
			casting.scale = Vector3((half + 0.03) / 2.61, height / 3.06, 1.0)
			leaf.add_child(casting)
			w.compact(casting)
		_merged(leaf, [[_bm(Vector3(half - 0.02, height - bars_from, 0.01)),
				_at(Vector3(cx, (height + bars_from) * 0.5, 0.0))]], _m["steel"], "Shutter")
		var straps: Array = []
		for y: float in [0.22, height * 0.5, height - 0.24]:
			straps.append([_bm(Vector3(half - 0.02, 0.16, 0.09)), _at(Vector3(cx, y, 0.0))])
			for face: float in [-1.0, 1.0]:
				for i in 6:
					straps.append([_cm(0.028, 0.03), _at(Vector3(cx - half * 0.4 + half * 0.16 * float(i), y, face * 0.052),
							Vector3(PI * 0.5, 0.0, 0.0))])
		straps.append([_bm(Vector3(0.09, height, 0.11)), _at(Vector3(side * 0.047, height * 0.5, 0.0))])
		_merged(leaf, straps, _m["iron"], "Straps")
		_merged(leaf, [[_bm(Vector3(half - 0.14, 0.2, 0.044)), _at(Vector3(cx, 1.25, 0.0))]], _m["hazard"], "Stripes")
		d.add_leaf(leaf, Transform3D(Basis(), Vector3(side * half * 1.03, 0.0, 0.0)))
		var sb := d.add_blocker(Vector3(cx, height * 0.5, 0.0), Vector3(half - 0.01, height, 0.24), "metal")
		sb.set_meta(&"leaf_blocker", true)
	d.pass_at = 0.9


func _model(w: Node3D, key: String) -> Node3D:
	if not w.glbs.has(key):
		return null
	return (w.glbs[key] as PackedScene).instantiate() as Node3D


## A gun model without the parts that only belong to the viewmodel (`strip`), laid down by `xf`.
func _gun(w: Node3D, holder: Node3D, key: String, xf: Transform3D, strip: Array = []) -> bool:
	var gun := _model(w, key)
	if gun == null:
		return false
	for node_name: String in strip:
		var part: Node3D = w._find_named(gun, node_name)
		if part != null:
			part.get_parent().remove_child(part)
			part.free()
	gun.transform = xf
	holder.add_child(gun)
	w.compact(gun)
	return true


func _scatter(w: Node3D, holder: Node3D, key: String, spots: Array) -> bool:
	var any := false
	for i in spots.size():
		var model := _model(w, key)
		if model == null:
			continue
		model.position = spots[i]
		model.rotation.y = 0.4 + 0.9 * float(i)
		holder.add_child(model)
		w.compact(model)
		any = true
	return any


func _part(holder: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	holder.add_child(mi)


func _item_visual(w: Node3D, it: CampaignInteractable) -> void:
	var holder := Node3D.new()
	holder.set_meta("no_batch", true)
	it.add_child(holder)
	var shown := false
	var hides := true
	match it.item_id:
		"c5_i_ammo_armory", "c5_i_nest_556", "c5_i_lz_556", "c5_i_lz_belt", "c5_i_lz_shells":
			# the crate lid is 0.12 under the item's centre
			shown = _scatter(w, holder, "ammo_box", [Vector3(0.0, -0.12, 0.0)])
		"c5_i_frags", "c5_i_nest_frags", "c5_i_lz_frags":
			shown = _scatter(w, holder, "weapon_grenade_frag", [Vector3(-0.08, -0.065, -0.07), Vector3(0.07, -0.065, -0.05),
					Vector3(-0.05, -0.065, 0.08), Vector3(0.09, -0.065, 0.09)])
		"c5_i_lz_molotov":
			shown = _scatter(w, holder, "weapon_grenade_molotov", [Vector3(-0.07, 0.0, 0.0), Vector3(0.08, 0.0, 0.07)])
		"c5_i_m16":
			# on its side along the bench, magazine toward the room
			shown = _gun(w, holder, "weapon_rifle", Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-0.065, -0.035, 0.22)),
					["Object_67_hero"])
		"c5_i_garand":
			shown = _gun(w, holder, "weapon_garand", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.17, 0.05, 0.0)))
		"c5_i_magnum":
			shown = _gun(w, holder, "weapon_magnum", Transform3D(Basis(), Vector3(0.0, 0.015, 0.21)),
					["SpeedLoader", "SpeedLoaderRounds"])
		"c5_i_m249":
			# resting on the top course, muzzle through the window
			shown = _gun(w, holder, "weapon_m249", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.26, 0.0, 0.0)))
		"c5_i_latchkey":
			var brass: Material = _m["brass"]
			var bow := TorusMesh.new()
			bow.inner_radius = 0.013
			bow.outer_radius = 0.024
			bow.rings = 14
			bow.ring_segments = 8
			_part(holder, bow, brass, Vector3(-0.04, -0.07, 0.0))
			_part(holder, _cm(0.006, 0.075), brass, Vector3(0.018, -0.07, 0.0), Vector3(0.0, 0.0, PI * 0.5))
			for k in 2:
				_part(holder, _bm(Vector3(0.009, 0.008, 0.022)), brass, Vector3(0.032 + 0.018 * float(k), -0.07, 0.012))
			shown = true
		"c5_i_dossier":
			var manila := StandardMaterial3D.new()
			manila.albedo_color = Color(0.46, 0.36, 0.20)
			manila.roughness = 0.9
			_part(holder, _bm(Vector3(0.34, 0.012, 0.25)), manila, Vector3(0.0, -0.033, 0.0), Vector3(0.0, 0.14, 0.0))
			_part(holder, _bm(Vector3(0.30, 0.004, 0.215)), _m["paper"], Vector3(0.025, -0.025, 0.012), Vector3(0.0, 0.05, 0.0))
			_part(holder, _bm(Vector3(0.33, 0.004, 0.24)), manila, Vector3(-0.004, -0.021, -0.004), Vector3(0.0, 0.14, 0.0))
			_part(holder, _bm(Vector3(0.22, 0.002, 0.05)), _m["ink"], Vector3(0.0, -0.018, 0.045), Vector3(0.0, 0.14, 0.0))
			var label := Label3D.new()
			label.text = "PROJECT BLACKOUT"
			label.font_size = 48
			label.pixel_size = 0.00058
			label.shaded = true
			label.double_sided = false
			label.outline_size = 0
			label.modulate = Color(0.08, 0.05, 0.03)
			label.position = Vector3(-0.004, -0.017, -0.045)
			label.rotation = Vector3(-PI * 0.5, 0.14, 0.0)
			label.visibility_range_end = 8.0
			holder.add_child(label)
			shown = true
			hides = false
	if shown:
		it.visual = holder
		it.hide_when_spent = hides
	else:
		it.remove_child(holder)
		holder.free()
