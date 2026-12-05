extends ChapterDef
## Chapter 4: THE PLANT (Sub-Level B1, generators and incinerator). The Butcher hunts this floor by ear.
##
## B1 freight lift -> steam manifold -> incinerator bay (flamethrower) -> boiler hall (Valve A), by the shutter or by
## the crouch-only pipe duct -> diesel room (Prime B) -> foreman's gallery (Reyes's last clip, Switch C) -> turbine
## floor -> surface lift: a forty second charge, then up.
##
## +X is east, -Z is north: the player arrives in the south and leaves to the north. The static layout is kept in plain
## tables (walls: [room, thin_lo, thin_hi, long_lo, long_hi, top, material, [[opening_from, opening_to, height], ...]])
## so seams and light budgets can be checked from the data.

const GLB_PATHS := [
	"res://assets/models/prop_boiler.glb", "res://assets/models/diesel_generator_aaa.glb",
	"res://assets/models/modular_pipes.glb", "res://assets/models/hanging_industrial_lamp.glb",
	"res://assets/models/caged_sconce.glb", "res://assets/models/prop_control_console.glb",
	"res://assets/models/prop_trap_flame.glb", "res://assets/models/prop_trap_switch.glb",
	"res://assets/models/prop_breach_gate.glb", "res://assets/models/upgrade_bench_aaa.glb",
	"res://assets/models/military_crate.glb", "res://assets/models/wooden_crate.glb",
	"res://assets/models/wine_barrel.glb", "res://assets/models/trashbag.glb",
	"res://assets/models/trash_can.glb", "res://assets/models/ammo_box.glb",
	"res://assets/models/drawer_cabinet.glb", "res://assets/models/wooden_table.glb",
	"res://assets/models/cardboard_box.glb", "res://assets/models/prop_campaign_shroud_floor.glb",
	"res://assets/models/prop_campaign_shroud_seated.glb", "res://assets/models/prop_campaign_shroud_heap.glb",
	"res://assets/models/weapon_flamethrower.glb", "res://assets/models/weapon_grenade_molotov.glb",
	"res://assets/models/weapon_melee_machete.glb", "res://assets/models/weapon_grenade_shock.glb",
]

const FIRE_SHADER_PATH := "res://shaders/realistic_fire.gdshader"
const FIRE_NOISE_PATH := "res://assets/textures/fire_noise_256.png"
const FIRE_PLUME_PATH := "res://assets/textures/fire_plume_sheet_64.png"
const COAL_TEXTURE_PATH := "res://assets/textures/mud_rocks_albedo.jpg"

## Longest static piece: two of them still fit one CampaignWorld batch (7.8 m).
const PIECE := 3.9

## The ash-pit burners in the boiler hall: where they burn and where their light and heat come from.
const BURN_ZONE := AABB(Vector3(-4.5, -0.2, -10.2), Vector3(3.8, 2.4, 2.8))
const BURN_CENTER := Vector3(-2.5, 0.6, -8.8)
const BURN_SECONDS := 6.0

## The turbine trains: two hero generator sets to each, scaled to fill the train's 12.9 m collider. The GLB's skid runs
## x -2.74..2.312 and z -0.898..0.775; its steam inlet flange is at (-1.4, 2.47, -0.58) and takes a 0.16 m pipe (all
## before scaling). The sets come up to speed one after another once the turbine circuit is live.
const TURBINE_SCALE := 1.19
const TURBINE_GAP := 0.4
const TURBINE_WEST := 2.74 * TURBINE_SCALE
const TURBINE_EAST := 2.312 * TURBINE_SCALE
const TURBINE_MID_Z := (-0.898 + 0.775) * 0.5 * TURBINE_SCALE
const TURBINE_INLET := Vector3(-1.4, 2.47, -0.58) * TURBINE_SCALE
const TURBINE_HEADER_Y := 4.55
const TURBINE_SPIN_UP := [[0.4, "c4_turbine_a1"], [1.1, "c4_turbine_a2"], [1.8, "c4_turbine_b1"], [2.5, "c4_turbine_b2"]]

## Room boxes [x0, x1, z0, z1]. Each reaches over the walls it shares, so those are drawn from both sides.
const ROOM_BOXES := {
	"c4_lift_arrival": [[-4.3, 4.3, 30.0, 40.3], [-1.4, 1.4, 40.0, 43.3]],
	"c4_steam_hall": [[-5.3, 5.3, 7.9, 30.3]],
	"c4_incinerator": [[-19.3, -5.0, 10.8, 27.3]],
	"c4_pipe_duct": [[-17.5, -15.3, -14.3, 10.9], [-17.5, -14.1, -14.3, -12.1]],
	"c4_boiler_hall": [[-14.3, 10.3, -18.1, 8.0]],
	"c4_generator_room": [[10.0, 24.6, -18.1, -1.7]],
	"c4_control_gallery": [[7.9, 24.6, -29.3, -18.1]],
	"c4_turbine_floor": [[-12.3, 8.0, -46.2, -18.1]],
	"c4_surface_shaft": [[-9.8, 9.8, -60.6, -46.2], [-1.4, 1.4, -64.3, -60.3]],
}

const ZONE_NAMES := {
	"c4_lift_arrival": "B1 Freight Lift", "c4_steam_hall": "Steam Manifold", "c4_incinerator": "Incinerator Bay",
	"c4_pipe_duct": "Pipe Duct", "c4_boiler_hall": "Boiler Hall", "c4_generator_room": "Diesel Generators",
	"c4_control_gallery": "Foreman's Gallery", "c4_turbine_floor": "Turbine Floor", "c4_surface_shaft": "Surface Lift",
}

## [room, x0, z0, x1, z1, material] (top face at y = 0). The short entries are the sills under every doorway.
const FLOORS := [
	["c4_lift_arrival", -1.2, 40.3, 1.2, 43.0, "plate"], ["c4_lift_arrival", -1.0, 40.0, 1.0, 40.3, "plate"],
	["c4_lift_arrival", -4.0, 30.3, 4.0, 40.0, "floor"],
	["c4_steam_hall", -3.4, 30.0, -1.2, 30.3, "floor"], ["c4_steam_hall", -5.0, 8.0, 5.0, 30.0, "floor"],
	["c4_steam_hall", -4.6, 7.7, -2.2, 8.0, "floor"],
	["c4_incinerator", -19.0, 11.0, -5.3, 27.0, "floor"], ["c4_incinerator", -5.3, 22.0, -5.0, 24.4, "floor"],
	["c4_pipe_duct", -17.2, -14.0, -15.6, 10.7, "plate"], ["c4_pipe_duct", -15.6, -14.0, -14.3, -12.4, "plate"],
	["c4_pipe_duct", -17.2, 10.7, -15.6, 11.0, "plate"], ["c4_pipe_duct", -14.3, -14.0, -14.0, -12.4, "plate"],
	["c4_boiler_hall", -14.0, -18.0, 10.0, 7.7, "floor"], ["c4_boiler_hall", 10.0, -6.0, 10.3, -3.6, "floor"],
	["c4_generator_room", 10.3, -18.0, 24.3, -2.0, "plate"], ["c4_generator_room", 18.4, -18.3, 20.8, -18.0, "plate"],
	["c4_control_gallery", 8.0, -29.0, 24.3, -18.3, "floor"],
	["c4_turbine_floor", 7.7, -25.6, 8.0, -23.2, "plate"], ["c4_turbine_floor", -12.0, -46.0, 7.7, -18.3, "plate"],
	["c4_surface_shaft", -1.2, -46.3, 1.2, -46.0, "plate"], ["c4_surface_shaft", -7.0, -60.3, 7.0, -46.3, "floor"],
	["c4_surface_shaft", -9.5, -56.0, -7.3, -53.0, "floor"], ["c4_surface_shaft", -7.3, -56.0, -7.0, -53.0, "floor"],
	["c4_surface_shaft", 7.3, -52.0, 9.5, -49.0, "floor"], ["c4_surface_shaft", 7.0, -52.0, 7.3, -49.0, "floor"],
	["c4_surface_shaft", -1.1, -60.6, 1.1, -60.3, "plate"], ["c4_surface_shaft", -1.2, -63.9, 1.2, -60.6, "plate"],
]

## [room, x0, z0, x1, z1, underside, top]. The duct is solid above its 1.45 m crawl so the bake finds no floor up there.
const CEILINGS := [
	["c4_lift_arrival", -1.2, 40.3, 1.2, 43.0, 2.6, 2.9], ["c4_lift_arrival", -4.0, 30.3, 4.0, 40.0, 3.2, 3.5],
	["c4_steam_hall", -5.0, 8.0, 5.0, 30.0, 3.4, 3.7],
	["c4_incinerator", -19.0, 11.0, -5.3, 27.0, 3.8, 4.1],
	["c4_pipe_duct", -17.2, -14.0, -15.6, 10.7, 1.45, 2.6], ["c4_pipe_duct", -15.6, -14.0, -14.3, -12.4, 1.45, 2.6],
	["c4_boiler_hall", -14.0, -18.0, 10.0, 7.7, 5.8, 6.1],
	["c4_generator_room", 10.3, -18.0, 24.3, -2.0, 4.0, 4.3],
	["c4_control_gallery", 8.0, -29.0, 24.3, -18.3, 3.2, 3.5],
	["c4_turbine_floor", -12.0, -46.0, 7.7, -18.3, 5.0, 5.3],
	["c4_surface_shaft", -7.0, -60.3, 7.0, -46.3, 4.2, 4.5],
	["c4_surface_shaft", -9.5, -56.0, -7.3, -53.0, 2.7, 3.0], ["c4_surface_shaft", 7.3, -52.0, 9.5, -49.0, 2.7, 3.0],
	["c4_surface_shaft", -1.2, -63.9, 1.2, -60.6, 2.7, 3.0],
]

## Walls running north-south (thin in x).
const WALLS_NS := [
	["c4_lift_arrival", -1.4, -1.2, 40.3, 43.0, 2.9, "steel", []],
	["c4_lift_arrival", 1.2, 1.4, 40.3, 43.0, 2.9, "steel", []],
	["c4_lift_arrival", -4.3, -4.0, 30.3, 40.0, 3.5, "brick", []],
	["c4_lift_arrival", 4.0, 4.3, 30.3, 40.0, 3.5, "brick", []],
	["c4_steam_hall", -5.3, -5.0, 8.0, 30.0, 4.1, "brick", [[22.0, 24.4, 2.6]]],
	["c4_steam_hall", 5.0, 5.3, 8.0, 30.0, 3.7, "brick", []],
	["c4_incinerator", -19.3, -19.0, 11.0, 27.0, 4.1, "brick", []],
	["c4_pipe_duct", -17.5, -17.2, -14.0, 10.7, 2.6, "rough", []],
	["c4_pipe_duct", -15.6, -15.3, -12.4, 10.7, 2.6, "rough", []],
	["c4_boiler_hall", -14.3, -14.0, -18.0, 7.7, 6.1, "brick", [[-14.0, -12.4, 1.45]]],
	["c4_boiler_hall", 10.0, 10.3, -18.0, 7.7, 6.1, "brick", [[-6.0, -3.6, 2.8]]],
	["c4_generator_room", 24.3, 24.6, -18.0, -2.0, 4.3, "rough", []],
	["c4_control_gallery", 24.3, 24.6, -29.0, -18.3, 3.5, "rough", []],
	["c4_turbine_floor", 7.7, 8.0, -46.0, -18.3, 5.3, "rough", [[-25.6, -23.2, 2.6]]],
	["c4_turbine_floor", -12.3, -12.0, -46.0, -18.3, 5.3, "rough", []],
	["c4_surface_shaft", -7.3, -7.0, -60.3, -46.3, 4.5, "rough", [[-56.0, -53.0, 2.7]]],
	["c4_surface_shaft", 7.0, 7.3, -60.3, -46.3, 4.5, "rough", [[-52.0, -49.0, 2.7]]],
	["c4_surface_shaft", -9.8, -9.5, -56.3, -52.7, 3.0, "rough", []],
	["c4_surface_shaft", 9.5, 9.8, -52.3, -48.7, 3.0, "rough", []],
	["c4_surface_shaft", -1.4, -1.2, -63.9, -60.6, 3.0, "steel", []],
	["c4_surface_shaft", 1.2, 1.4, -63.9, -60.6, 3.0, "steel", []],
]

## Walls running east-west (thin in z).
const WALLS_EW := [
	["c4_lift_arrival", 43.0, 43.3, -1.4, 1.4, 2.9, "steel", []],
	["c4_lift_arrival", 40.0, 40.3, -4.3, 4.3, 3.5, "brick", [[-1.0, 1.0, 2.4]]],
	["c4_steam_hall", 30.0, 30.3, -5.3, 5.3, 3.7, "brick", [[-3.4, -1.2, 2.5]]],
	["c4_steam_hall", 17.7, 18.0, -1.8, 5.0, 3.4, "brick", []],
	["c4_steam_hall", 12.7, 13.0, -5.0, 1.8, 3.4, "brick", []],
	["c4_boiler_hall", 7.7, 8.0, -14.3, 10.3, 6.1, "brick", [[-4.6, -2.2, 2.8]]],
	["c4_incinerator", 27.0, 27.3, -19.3, -5.3, 4.1, "brick", []],
	["c4_incinerator", 10.7, 11.0, -19.3, -5.3, 4.1, "brick", [[-17.2, -15.6, 1.45]]],
	["c4_pipe_duct", -14.3, -14.0, -17.5, -14.3, 2.6, "rough", []],
	["c4_pipe_duct", -12.4, -12.1, -15.3, -14.3, 2.6, "rough", []],
	["c4_boiler_hall", -18.3, -18.0, -14.3, 10.3, 6.1, "brick", []],
	["c4_generator_room", -18.3, -18.0, 10.3, 24.6, 4.3, "rough", [[18.4, 20.8, 2.6]]],
	["c4_generator_room", -2.0, -1.7, 10.3, 24.6, 4.3, "rough", []],
	["c4_control_gallery", -29.3, -29.0, 7.7, 24.6, 3.5, "rough", []],
	["c4_turbine_floor", -46.3, -46.0, -12.3, 8.0, 5.3, "rough", [[-1.2, 1.2, 2.8]]],
	["c4_surface_shaft", -60.6, -60.3, -7.3, 7.3, 4.5, "rough", [[-1.1, 1.1, 2.6]]],
	["c4_surface_shaft", -56.3, -56.0, -9.5, -7.3, 3.0, "rough", []],
	["c4_surface_shaft", -53.0, -52.7, -9.5, -7.3, 3.0, "rough", []],
	["c4_surface_shaft", -52.3, -52.0, 7.3, 9.5, 3.0, "rough", []],
	["c4_surface_shaft", -49.0, -48.7, 7.3, 9.5, 3.0, "rough", []],
	["c4_surface_shaft", -64.2, -63.9, -1.4, 1.4, 3.0, "steel", []],
]

## Steady lamps: [room, x, y, z, ceiling, colour, energy_forward, energy_compat, range, fitting, wall_x, wall_z, yaw]
## fitting "sconce": a caged lamp on the wall at wall_x / wall_z facing `yaw`; "hang": an industrial lamp from the
## ceiling; "ceil": a bulkhead flush on the ceiling.
const LAMPS := [
	["c4_lift_arrival", 0.0, 2.45, 41.6, 2.6, "warm", 0.55, 0.75, 2.8, "ceil", 0.0, 0.0, 0.0],
	["c4_lift_arrival", -3.6, 2.4, 35.0, 3.2, "amber", 0.75, 0.95, 4.6, "sconce", -3.91, 35.0, PI * 0.5],
	["c4_lift_arrival", 2.5, 2.45, 32.0, 3.2, "furnace", 0.55, 0.75, 3.8, "hang", 0.0, 0.0, 0.0],
	["c4_steam_hall", 4.6, 2.4, 26.5, 3.4, "amber", 0.70, 0.90, 4.4, "sconce", 4.91, 26.5, -PI * 0.5],
	["c4_steam_hall", -4.6, 2.4, 19.8, 3.4, "furnace", 0.70, 0.90, 4.2, "sconce", -4.91, 19.8, PI * 0.5],
	["c4_steam_hall", 4.6, 2.4, 15.2, 3.4, "amber", 0.65, 0.85, 4.2, "sconce", 4.91, 15.2, -PI * 0.5],
	["c4_steam_hall", -4.6, 2.4, 10.2, 3.4, "furnace", 0.65, 0.85, 4.0, "sconce", -4.91, 10.2, PI * 0.5],
	["c4_incinerator", -14.0, 3.0, 25.4, 3.8, "warm", 0.75, 0.95, 4.5, "hang", 0.0, 0.0, 0.0],
	["c4_incinerator", -6.6, 3.0, 20.0, 3.8, "amber", 0.60, 0.80, 4.0, "hang", 0.0, 0.0, 0.0],
	["c4_incinerator", -16.4, 2.4, 11.4, 3.8, "red", 0.45, 0.60, 2.8, "sconce", -16.4, 11.09, 0.0],
	["c4_pipe_duct", -16.4, 1.30, 0.0, 1.45, "red", 0.30, 0.42, 3.0, "ceil", 0.0, 0.0, 0.0],
	["c4_pipe_duct", -16.4, 1.30, -12.8, 1.45, "red", 0.30, 0.42, 2.6, "ceil", 0.0, 0.0, 0.0],
	["c4_boiler_hall", -3.4, 3.4, 7.3, 5.8, "amber", 0.70, 0.90, 4.4, "sconce", -3.4, 7.61, PI],
	["c4_boiler_hall", -11.4, 2.7, 7.3, 5.8, "warm", 0.55, 0.75, 3.2, "sconce", -11.4, 7.61, PI],
	["c4_boiler_hall", 9.6, 3.0, -2.8, 5.8, "amber", 0.60, 0.80, 3.8, "sconce", 9.91, -2.8, -PI * 0.5],
	["c4_boiler_hall", -13.6, 2.4, -9.4, 5.8, "red", 0.50, 0.65, 3.0, "sconce", -13.91, -9.4, PI * 0.5],
	["c4_boiler_hall", -2.5, 4.4, -15.0, 5.8, "furnace", 0.80, 1.00, 5.0, "hang", 0.0, 0.0, 0.0],
	["c4_generator_room", 13.0, 3.2, -3.4, 4.0, "amber", 0.80, 1.00, 4.8, "hang", 0.0, 0.0, 0.0],
	["c4_generator_room", 21.5, 3.2, -10.0, 4.0, "warm", 0.80, 1.00, 4.8, "hang", 0.0, 0.0, 0.0],
	["c4_generator_room", 13.0, 3.2, -15.0, 4.0, "amber", 0.70, 0.90, 4.6, "hang", 0.0, 0.0, 0.0],
	["c4_control_gallery", 19.6, 3.0, -20.0, 3.2, "warm", 0.55, 0.75, 3.6, "ceil", 0.0, 0.0, 0.0],
	["c4_control_gallery", 13.0, 2.6, -27.5, 3.2, "green", 0.45, 0.60, 3.6, "", 0.0, 0.0, 0.0],
	["c4_control_gallery", 22.0, 3.0, -26.0, 3.2, "amber", 0.55, 0.75, 3.8, "ceil", 0.0, 0.0, 0.0],
	["c4_control_gallery", 10.0, 3.0, -21.5, 3.2, "amber", 0.50, 0.70, 3.4, "ceil", 0.0, 0.0, 0.0],
	["c4_turbine_floor", -11.6, 2.4, -24.0, 5.0, "red", 0.45, 0.60, 3.0, "sconce", -11.91, -24.0, PI * 0.5],
	["c4_turbine_floor", 7.3, 2.4, -42.0, 5.0, "red", 0.45, 0.60, 3.0, "sconce", 7.61, -42.0, -PI * 0.5],
	["c4_surface_shaft", 0.0, 4.0, -48.9, 4.2, "warm", 0.80, 1.00, 3.8, "ceil", 0.0, 0.0, 0.0],
	["c4_surface_shaft", 0.0, 3.2, -58.6, 4.2, "amber", 0.65, 0.85, 4.0, "hang", 0.0, 0.0, 0.0],
	["c4_surface_shaft", 0.0, 2.55, -62.5, 2.7, "warm", 0.50, 0.70, 2.6, "ceil", 0.0, 0.0, 0.0],
]

const LAMP_COLORS := {
	"furnace": Color(1.0, 0.46, 0.13), "amber": Color(1.0, 0.66, 0.28), "warm": Color(1.0, 0.76, 0.50),
	"red": Color(1.0, 0.10, 0.05), "green": Color(0.55, 1.0, 0.62),
}

## The tubes that come back with the turbine, in the order they tick on: [x, z]
const BOILER_TUBES := [[-11.85, 0.0], [-2.5, 1.5], [-2.5, -10.5], [4.6, -10.0]]
const TURBINE_TUBES := [[4.0, -24.0], [-6.0, -24.0], [4.0, -33.5], [-6.0, -34.5], [-6.0, -41.5], [1.5, -41.0]]
const BOILER_TUBE_Y := 4.4
const TURBINE_TUBE_Y := 3.9

## Props with an upright box collider: [room, model, x, z, yaw, collider x, y, z] (zero size: no collider)
const PROPS := [
	["c4_lift_arrival", "military_crate", 3.4, 34.0, PI * 0.5, 1.15, 0.19, 0.62],
	["c4_lift_arrival", "drawer_cabinet", -3.74, 37.5, PI * 0.5, 1.14, 1.88, 0.49],
	["c4_lift_arrival", "trashbag", -3.55, 39.45, 0.4, 0.0, 0.0, 0.0],
	["c4_lift_arrival", "cardboard_box", -3.5, 31.0, 0.3, 0.0, 0.0, 0.0],
	["c4_steam_hall", "wine_barrel", 4.5, 29.35, 0.2, 0.76, 0.88, 0.76],
	["c4_steam_hall", "wine_barrel", 3.7, 29.45, 1.4, 0.76, 0.88, 0.76],
	["c4_steam_hall", "trash_can", -4.7, 28.9, PI * 0.5, 1.41, 0.72, 0.44],
	["c4_steam_hall", "wooden_crate", -4.7, 17.0, PI * 0.5, 0.82, 0.35, 0.41],
	["c4_steam_hall", "trashbag", 4.55, 12.2, 1.1, 0.0, 0.0, 0.0],
	["c4_incinerator", "upgrade_bench_aaa", -17.4, 26.5, PI, 1.96, 1.0, 0.88],
	["c4_incinerator", "drawer_cabinet", -7.5, 26.72, PI, 1.14, 1.88, 0.49],
	["c4_incinerator", "wine_barrel", -18.55, 24.6, 0.7, 0.76, 0.88, 0.76],
	["c4_incinerator", "trash_can", -5.65, 13.4, PI * 0.5, 1.41, 0.72, 0.44],
	["c4_incinerator", "wooden_crate", -6.4, 11.45, 0.0, 0.82, 0.35, 0.41],
	["c4_incinerator", "wooden_table", -11.0, 11.75, 0.0, 1.8, 0.55, 0.66],
	["c4_boiler_hall", "wine_barrel", 9.3, 6.7, 0.5, 0.76, 0.88, 0.76],
	["c4_boiler_hall", "wine_barrel", 9.35, 5.85, 2.1, 0.76, 0.88, 0.76],
	["c4_boiler_hall", "military_crate", -13.0, 7.0, 0.0, 1.15, 0.19, 0.62],
	["c4_boiler_hall", "trashbag", 9.4, -17.4, 0.9, 0.0, 0.0, 0.0],
	["c4_boiler_hall", "trashbag", 8.8, -17.55, 2.4, 0.0, 0.0, 0.0],
	["c4_boiler_hall", "drawer_cabinet", -13.73, -16.0, PI * 0.5, 1.14, 1.88, 0.49],
	["c4_boiler_hall", "wooden_crate", -12.9, -17.55, 0.0, 0.82, 0.35, 0.41],
	["c4_generator_room", "military_crate", 11.2, -16.8, 0.0, 1.15, 0.19, 0.62],
	["c4_generator_room", "wooden_crate", 23.75, -3.0, PI * 0.5, 0.82, 0.35, 0.41],
	["c4_generator_room", "drawer_cabinet", 20.0, -2.27, PI, 1.14, 1.88, 0.49],
	# (the corner by the door, 11.0 -2.5, holds the backup generator: _backup_generator)
	["c4_generator_room", "trash_can", 23.8, -17.0, PI * 0.5, 1.41, 0.72, 0.44],
	["c4_control_gallery", "military_crate", 9.0, -19.2, 0.0, 1.15, 0.19, 0.62],
	["c4_control_gallery", "wooden_table", 18.0, -28.6, 0.0, 1.8, 0.55, 0.66],
	["c4_control_gallery", "cardboard_box", 19.5, -28.65, 0.5, 0.0, 0.0, 0.0],
	["c4_control_gallery", "drawer_cabinet", 22.4, -28.72, 0.0, 1.14, 1.88, 0.49],
	["c4_control_gallery", "cardboard_box", 23.8, -19.0, 1.2, 0.0, 0.0, 0.0],
	["c4_turbine_floor", "wooden_crate", 7.25, -19.1, PI * 0.5, 0.82, 0.35, 0.41],
	["c4_turbine_floor", "wine_barrel", -11.5, -45.4, 0.3, 0.76, 0.88, 0.76],
	["c4_turbine_floor", "wine_barrel", -10.65, -45.5, 1.7, 0.76, 0.88, 0.76],
	["c4_turbine_floor", "trashbag", 7.2, -37.0, 0.8, 0.0, 0.0, 0.0],
	["c4_surface_shaft", "military_crate", -5.6, -46.9, 0.0, 1.15, 0.19, 0.62],
	["c4_surface_shaft", "military_crate", -4.2, -46.9, 0.0, 1.15, 0.19, 0.62],
	["c4_surface_shaft", "wooden_crate", 6.4, -46.8, 0.0, 0.82, 0.35, 0.41],
	["c4_surface_shaft", "wine_barrel", -6.5, -59.7, 0.9, 0.76, 0.88, 0.76],
]

## Pipework overhead and along the walls: [room, x0, y0, z0, x1, y1, z1, radius, material]
const PIPES := [
	["c4_lift_arrival", -3.6, 2.95, 30.5, -3.6, 2.95, 39.8, 0.09, "rust"],
	["c4_steam_hall", -3.7, 3.12, 8.2, -3.7, 3.12, 29.8, 0.14, "rust"],
	["c4_steam_hall", -3.3, 3.24, 8.2, -3.3, 3.24, 29.8, 0.07, "iron"],
	["c4_steam_hall", 3.7, 3.12, 8.2, 3.7, 3.12, 29.8, 0.14, "rust"],
	["c4_steam_hall", 3.3, 3.24, 8.2, 3.3, 3.24, 29.8, 0.07, "iron"],
	["c4_steam_hall", 4.86, 0.0, 24.0, 4.86, 3.4, 24.0, 0.08, "rust"],
	["c4_steam_hall", 4.86, 0.0, 24.45, 4.86, 3.4, 24.45, 0.08, "rust"],
	["c4_steam_hall", 4.86, 0.0, 9.4, 4.86, 3.4, 9.4, 0.11, "iron"],
	["c4_pipe_duct", -17.09, 0.28, -13.8, -17.09, 0.28, 10.6, 0.08, "rust"],
	["c4_pipe_duct", -17.1, 0.55, -13.8, -17.1, 0.55, 10.6, 0.05, "iron"],
	["c4_pipe_duct", -15.69, 0.22, -12.3, -15.69, 0.22, 10.6, 0.06, "iron"],
	["c4_pipe_duct", -16.9, 1.37, -13.8, -16.9, 1.37, 10.6, 0.06, "rust"],
	["c4_pipe_duct", -17.0, 0.28, -13.89, -14.4, 0.28, -13.89, 0.08, "rust"],
	["c4_boiler_hall", -6.2, 4.6, -4.9, 1.2, 4.6, -4.9, 0.22, "rust"],
	["c4_boiler_hall", -13.8, 4.2, -17.76, 9.8, 4.2, -17.76, 0.18, "rust"],
	["c4_boiler_hall", -2.5, 5.55, -17.7, -2.5, 5.55, 7.5, 0.12, "iron"],
	["c4_boiler_hall", -13.86, 3.2, -11.8, -13.86, 3.2, 7.5, 0.1, "iron"],
	["c4_generator_room", 14.0, 2.3, -11.0, 14.0, 4.0, -11.0, 0.16, "iron"],
	["c4_generator_room", 17.5, 2.3, -11.0, 17.5, 4.0, -11.0, 0.16, "iron"],
	["c4_generator_room", 10.5, 3.72, -16.0, 24.1, 3.72, -16.0, 0.1, "rust"],
	["c4_generator_room", 24.16, 2.7, -17.8, 24.16, 2.7, -2.2, 0.07, "iron"],
	["c4_control_gallery", 8.2, 2.95, -28.86, 24.1, 2.95, -28.86, 0.06, "iron"],
	["c4_surface_shaft", -6.8, 3.9, -60.1, -6.8, 3.9, -46.5, 0.12, "iron"],
	["c4_surface_shaft", 6.8, 3.9, -60.1, 6.8, 3.9, -46.5, 0.12, "iron"],
]

## Stencilled signs: [room, x, y, z, yaw, text]
const SIGNS := [
	["c4_lift_arrival", 0.0, 2.75, 39.98, PI, "B2  FREIGHT"],
	["c4_lift_arrival", -2.3, 2.8, 30.32, 0.0, "B1  THE PLANT"],
	["c4_steam_hall", -4.98, 2.95, 23.2, PI * 0.5, "INCINERATOR"],
	["c4_steam_hall", -3.4, 3.08, 8.02, 0.0, "BOILER HALL"],
	["c4_boiler_hall", -10.0, 2.15, 7.68, PI, "STEAM VALVE  A"], # beside the valve's riser, not behind it
	["c4_boiler_hall", 9.98, 3.15, -4.8, -PI * 0.5, "DIESEL GENERATORS"],
	["c4_boiler_hall", -13.98, 2.0, -10.6, PI * 0.5, "ASH PIT BURNERS"],
	["c4_generator_room", 19.6, 2.85, -17.98, 0.0, "FOREMAN'S GALLERY"],
	["c4_generator_room", 24.28, 2.3, -9.05, -PI * 0.5, "FUEL PRIME  B"],
	["c4_control_gallery", 24.28, 2.25, -23.5, -PI * 0.5, "TURBINE SWITCH  C"],
	["c4_control_gallery", 8.02, 2.88, -24.4, PI * 0.5, "TURBINE FLOOR"],
	["c4_turbine_floor", 0.0, 3.1, -45.98, 0.0, "SURFACE LIFT"],
	["c4_surface_shaft", 0.0, 2.95, -60.28, 0.0, "SURFACE"],
]

var _m: Dictionary = {}
var _glow: Dictionary = {}
var _fire_shader: Shader = null

# set-piece state, reset with every start and restore
var _burn_t := 0.0
var _burn_tick := 0.0
var _rage_cd := 0.0
var _wake_queue: Array = [] # [seconds left, sleeper id]
var _spin_queue: Array = [] # [seconds left, turbine set id] still to come up to speed after the power-up
var _dread_cd := 0.0 # seconds until the Butcher's nearness may take the lamp again
var _bang_cd := 0.0 # seconds until a hunting Butcher next hits the pipework
var _butcher_gap := INF # how far off he was at the last look (the lamp only dips while he is closing)


# ---- identity ---------------------------------------------------------------------------------------------------------

func id() -> String:
	return "ch4_plant"


func number() -> int:
	return 4


func title() -> String:
	return "CHAPTER 4  ·  THE PLANT"


func next_chapter() -> String:
	return "ch5_surface"


func unit_stamp() -> String:
	return "CPL. REYES // UNIT-04"


func nav_path() -> String:
	return "res://assets/baked/campaign/nav_ch4.res"


func bounds() -> AABB:
	return AABB(Vector3(-20.0, -0.5, -65.0), Vector3(45.5, 3.0, 109.0))


func glb_list() -> Array:
	var out: Array = []
	for path: String in GLB_PATHS:
		out.append(path.get_file().get_basename())
	return out


func environment() -> Dictionary:
	return {"ambient": Color(0.075, 0.052, 0.036), "ambient_compat": 0.10, "ambient_forward": 0.035,
			"fog_density": 0.018, "volumetric_density": 0.022, "fog_color": Color(0.016, 0.008, 0.004),
			"volumetric_albedo": Color(1.0, 0.82, 0.64)}


func transit_card() -> Dictionary:
	return {"title": "THE PLANT", "sub": "SUB-LEVEL B1  ·  GENERATORS AND INCINERATOR"}


func text_overrides() -> Dictionary:
	return {"load_assets_detail": "THE PLANT", "load_build": "BUILDING THE PLANT...",
			"prompt_lore": "[E] PLAY THE RECORDING", "toast_lore": "RECORDING RECOVERED",
			"toast_breaker": "PLANT RESTART  %d / %d", "toast_breaker_on": "TURBINE ONLINE",
			"holdout_label": "LIFT CHARGE"}


static func _box(x0: float, x1: float, z0: float, z1: float, y0 := -1.0, y1 := 4.5) -> AABB:
	return AABB(Vector3(x0, y0, z0), Vector3(x1 - x0, y1 - y0, z1 - z0))


# ---- layout -----------------------------------------------------------------------------------------------------------

func rooms() -> Array:
	var out: Array = []
	for room_id: String in ROOM_BOXES:
		var boxes: Array = []
		for b: Array in ROOM_BOXES[room_id]:
			boxes.append(_box(float(b[0]), float(b[1]), float(b[2]), float(b[3]), -1.0, 6.5))
		out.append({"id": room_id, "zone": ZONE_NAMES[room_id], "boxes": boxes})
	return out


func portals() -> Array:
	var p := func(a: String, b: String, x0: float, x1: float, z0: float, z1: float, door := "", see := true) -> Dictionary:
		return {"a": a, "b": b, "box": _box(x0, x1, z0, z1, 0.0, 2.8), "door": door, "see_through": see}
	return [
		p.call("c4_lift_arrival", "c4_steam_hall", -3.4, -1.2, 30.0, 30.3),
		p.call("c4_steam_hall", "c4_incinerator", -5.3, -5.0, 22.0, 24.4),
		p.call("c4_incinerator", "c4_pipe_duct", -17.2, -15.6, 10.7, 11.0),
		p.call("c4_pipe_duct", "c4_boiler_hall", -14.3, -14.0, -14.0, -12.4),
		p.call("c4_steam_hall", "c4_boiler_hall", -4.6, -2.2, 7.7, 8.0, "c4_d_boiler", false),
		p.call("c4_boiler_hall", "c4_generator_room", 10.0, 10.3, -6.0, -3.6),
		p.call("c4_generator_room", "c4_control_gallery", 18.4, 20.8, -18.3, -18.0),
		p.call("c4_control_gallery", "c4_turbine_floor", 7.7, 8.0, -25.6, -23.2, "c4_d_turbine", false),
		p.call("c4_turbine_floor", "c4_surface_shaft", -1.2, 1.2, -46.3, -46.0, "c4_d_shaft", false),
	]


func doors() -> Array:
	return [
		{"id": "c4_d_lift_in", "room": "c4_lift_arrival", "type": "slide_pair", "pos": Vector3(0.0, 0.0, 40.15),
				"width": 2.0, "height": 2.4, "initial": 1.0},
		{"id": "c4_d_boiler", "room": "c4_steam_hall", "type": "slide_pair", "pos": Vector3(-3.4, 0.0, 7.85),
				"width": 2.4, "height": 2.8},
		{"id": "c4_d_turbine", "room": "c4_control_gallery", "type": "slide_pair", "pos": Vector3(7.85, 0.0, -24.4),
				"yaw": -PI * 0.5, "width": 2.4, "height": 2.6},
		{"id": "c4_d_shaft", "room": "c4_turbine_floor", "type": "slide_pair", "pos": Vector3(0.0, 0.0, -46.15),
				"width": 2.4, "height": 2.8, "initial": 1.0},
		{"id": "c4_d_surface", "room": "c4_surface_shaft", "type": "slide_pair", "pos": Vector3(0.0, 0.0, -60.45),
				"width": 2.2, "height": 2.6},
	]


func items() -> Array:
	return [
		{"id": "c4_i_ammo_lobby", "room": "c4_lift_arrival", "kind": "pickup_ammo", "weapon": "G17", "rounds": 14,
				"pos": Vector3(3.4, 0.31, 34.0), "size": Vector3(0.45, 0.26, 0.45)},
		# the incinerator crew's rack: fire, bottles and a blade
		{"id": "c4_i_flamer", "room": "c4_incinerator", "kind": "pickup_firearm", "weapon": "M2 FLAMETHROWER",
				"mag": 55, "reserve": 45, "equip": true, "pos": Vector3(-15.0, 1.04, 26.55), "yaw": PI * 0.5,
				"size": Vector3(0.50, 0.36, 1.15), "label": "TAKE THE M2 FLAMETHROWER", "line": "c4_flamer",
				"noise": 2.0},
		{"id": "c4_i_molotov", "room": "c4_incinerator", "kind": "pickup_throwable", "grenade": "molotov", "count": 3,
				"pos": Vector3(-12.6, 0.99, 26.55), "size": Vector3(0.50, 0.28, 0.55)},
		{"id": "c4_i_machete", "room": "c4_incinerator", "kind": "pickup_melee", "melee": "machete",
				"pos": Vector3(-10.4, 0.93, 26.55), "size": Vector3(0.70, 0.22, 0.55), "label": "TAKE THE MACHETE",
				"toast": "MACHETE EQUIPPED  —  KNIFE STILL ON YOU"},
		{"id": "c4_i_log_incinerator", "room": "c4_incinerator", "kind": "lore", "pos": Vector3(-10.6, 0.68, 11.75),
				"size": Vector3(0.40, 0.26, 0.40), "line": "c4_log_incinerator"},
		# boiler hall: the shutter, Valve A and the burners
		{"id": "c4_i_boiler_door", "room": "c4_steam_hall", "kind": "door", "door": "c4_d_boiler",
				"pos": Vector3(-3.4, 1.2, 8.06), "size": Vector3(1.8, 1.1, 0.12), "label": "OPEN THE BOILER SHUTTER",
				"noise": 6.0, "open_time": 2.0},
		{"id": "c4_i_valve_a", "room": "c4_boiler_hall", "kind": "breaker", "pos": Vector3(-11.0, 1.25, 7.42),
				"size": Vector3(0.70, 0.80, 0.30), "label": "OPEN STEAM VALVE A", "noise": 5.0, "sound": "ratchet",
				"checkpoint": "cp_c4_valve"},
		{"id": "c4_i_vent", "room": "c4_boiler_hall", "kind": "custom", "pos": Vector3(-13.2, 1.2, -9.8),
				"size": Vector3(0.40, 0.50, 0.50), "label": "OPEN THE ASH-PIT BURNERS", "noise": 12.0, "sound": "vent"},
		# diesel room: Prime B and spare rounds
		{"id": "c4_i_prime_b", "room": "c4_generator_room", "kind": "breaker", "pos": Vector3(24.15, 1.35, -10.0),
				"size": Vector3(0.24, 0.90, 0.70), "label": "PRIME THE FUEL PUMPS (B)", "noise": 6.0,
				"checkpoint": "cp_c4_prime"},
		{"id": "c4_i_fuel", "room": "c4_generator_room", "kind": "pickup_ammo", "weapon": "M2 FLAMETHROWER",
				"rounds": 30, "pos": Vector3(23.72, 0.50, -3.0), "size": Vector3(0.46, 0.30, 0.50),
				"toast": "+30 FLAMETHROWER FUEL"},
		{"id": "c4_i_shells", "room": "c4_generator_room", "kind": "pickup_ammo", "weapon": "M870", "rounds": 8,
				"pos": Vector3(11.2, 0.31, -16.8), "size": Vector3(0.45, 0.26, 0.55)},
		# foreman's gallery: Reyes's last clip and Switch C
		{"id": "c4_i_reyes_twist", "room": "c4_control_gallery", "kind": "lore", "pos": Vector3(13.0, 1.12, -27.93),
				"size": Vector3(0.62, 0.52, 0.30), "line": "c4_reyes_a"},
		{"id": "c4_i_switch_c", "room": "c4_control_gallery", "kind": "breaker", "pos": Vector3(22.85, 1.25, -23.5),
				"size": Vector3(0.35, 0.45, 0.45), "label": "ENGAGE MAIN TURBINE SWITCH C", "noise": 6.0,
				"checkpoint": "cp_c4_switch"},
		{"id": "c4_i_ammo_gallery", "room": "c4_control_gallery", "kind": "pickup_ammo", "weapon": "MP5A3",
				"rounds": 30, "pos": Vector3(9.0, 0.31, -19.2), "size": Vector3(0.45, 0.26, 0.55)},
		# surface lift: restock, charge, ride
		{"id": "c4_i_ammo_shaft", "room": "c4_surface_shaft", "kind": "pickup_ammo", "weapon": "MP5A3", "rounds": 60,
				"pos": Vector3(-5.88, 0.31, -46.9), "size": Vector3(0.46, 0.26, 0.55)},
		{"id": "c4_i_shells_shaft", "room": "c4_surface_shaft", "kind": "pickup_ammo", "weapon": "M870", "rounds": 8,
				"pos": Vector3(-5.32, 0.31, -46.9), "size": Vector3(0.46, 0.26, 0.55)},
		{"id": "c4_i_shock_shaft", "room": "c4_surface_shaft", "kind": "pickup_throwable", "grenade": "shock",
				"count": 2, "pos": Vector3(-4.2, 0.31, -46.9), "size": Vector3(0.50, 0.26, 0.55)},
		{"id": "c4_i_lift_power", "room": "c4_surface_shaft", "kind": "holdout", "holdout": "c4_lift_holdout",
				"pos": Vector3(4.5, 1.12, -59.2), "size": Vector3(0.62, 0.52, 0.30), "label": "CHARGE THE SURFACE LIFT",
				"requires_flag": "c4_turbine_live", "refusal": "SURFACE LIFT  —  TURBINE OFFLINE"},
		{"id": "c4_i_lift", "room": "c4_surface_shaft", "kind": "button", "pos": Vector3(1.12, 1.32, -62.8),
				"size": Vector3(0.20, 0.45, 0.40), "label": "SURFACE LIFT  —  GO UP",
				"stand": _box(-1.2, 1.2, -63.9, -60.8)},
	]


func _sleeper(sid: String, variant: int, pose: String, x: float, z: float, yaw: float, shroud := false,
		style := "") -> Dictionary:
	return {"id": sid, "variant": variant, "pose": pose, "pos": Vector3(x, 0.0, z), "yaw": yaw, "shroud": shroud,
			"shroud_style": style}


## Order matters: a loud noise wakes them front to back until six are up.
func sleepers() -> Array:
	var patient := ZombieAI.Variant.ASYLUM_PATIENT
	var runner := ZombieAI.Variant.RUNNER
	# the Butcher stands over the ash pit between the two boilers and never goes back to sleep
	var butcher := _sleeper("c4_butcher", ZombieAI.Variant.BUTCHER, "STANDING", -2.5, -9.0, 0.0)
	butcher["boss"] = true
	return [
		# steam manifold: bodies against the warm pipes
		_sleeper("c4_s_steam_1", patient, "SEATED", 4.62, 26.0, -PI * 0.5, true),
		_sleeper("c4_s_steam_2", patient, "FLOOR", 2.6, 21.5, 0.0, true, "body_bag"),
		_sleeper("c4_s_steam_3", runner, "SEATED", -4.62, 13.8, PI * 0.5),
		_sleeper("c4_s_steam_4", patient, "FLOOR", 0.6, 8.55, PI * 0.5),
		# incinerator bay
		_sleeper("c4_s_inc_1", patient, "SEATED", -8.0, 11.35, 0.0, true),
		_sleeper("c4_s_inc_2", runner, "FLOOR", -15.0, 13.5, PI * 0.5),
		_sleeper("c4_s_inc_3", patient, "SEATED", -18.65, 14.5, PI * 0.5),
		# boiler hall
		butcher,
		_sleeper("c4_s_boil_1", patient, "SEATED", 9.62, 2.0, -PI * 0.5, true),
		_sleeper("c4_s_boil_2", patient, "FLOOR", -12.8, -4.0, 0.0),
		_sleeper("c4_s_boil_3", runner, "SEATED", 7.8, 7.35, PI),
		_sleeper("c4_s_boil_4", ZombieAI.Variant.SPITTER, "STANDING", 8.0, -15.5, -PI * 0.5),
		# diesel room
		_sleeper("c4_s_gen_1", patient, "SEATED", 15.0, -2.35, PI, true),
		_sleeper("c4_s_gen_2", runner, "FLOOR", 13.0, -15.5, PI * 0.5),
		_sleeper("c4_s_gen_3", patient, "SEATED", 23.95, -15.0, -PI * 0.5),
		# turbine floor: dark until the plant comes back
		_sleeper("c4_s_turb_1", patient, "SEATED", -11.65, -22.0, PI * 0.5, true),
		_sleeper("c4_s_turb_2", runner, "FLOOR", -4.0, -22.5, PI * 0.5),
		_sleeper("c4_s_turb_3", ZombieAI.Variant.BRUISER, "STANDING", 5.5, -44.0, -PI * 0.5),
		_sleeper("c4_s_turb_4", patient, "SEATED", 7.35, -33.5, -PI * 0.5, true),
		_sleeper("c4_s_turb_5", runner, "SEATED", -11.65, -40.0, PI * 0.5),
	]


func corpses() -> Array:
	var patient := ZombieAI.Variant.ASYLUM_PATIENT
	return [
		{"id": "c4_x_guard", "variant": ZombieAI.Variant.TACTICAL_SOLDIER, "pose": "SEATED",
				"pos": Vector3(9.0, 0.0, -28.65), "yaw": 0.0, "shroud": false},
		{"id": "c4_x_furnace", "variant": patient, "pose": "FLOOR", "pos": Vector3(-16.6, 0.0, 14.85), "yaw": PI * 0.5,
				"shroud": true, "shroud_style": "body_bag"},
		{"id": "c4_x_ash", "variant": patient, "pose": "FLOOR", "pos": Vector3(-17.4, 0.0, 23.4), "yaw": 0.2,
				"shroud": true, "shroud_style": "body_bag"},
		{"id": "c4_x_worker", "variant": patient, "pose": "SEATED", "pos": Vector3(10.65, 0.0, -13.0), "yaw": PI * 0.5,
				"shroud": false},
		{"id": "c4_x_stoker", "variant": patient, "pose": "FLOOR", "pos": Vector3(-11.0, 0.0, -13.0), "yaw": 0.6,
				"shroud": false},
	]


func triggers() -> Array:
	return [
		{"id": "c4_t_lobby", "box": _box(-4.0, 4.0, 30.4, 33.0)},
		{"id": "c4_t_steam", "box": _box(-5.0, 5.0, 26.0, 29.0), "checkpoint": "cp_c4_steam"},
		{"id": "c4_t_incinerator", "box": _box(-8.5, -5.3, 22.0, 24.4), "checkpoint": "cp_c4_inc"},
		{"id": "c4_t_boiler", "box": _box(-5.5, -1.5, 4.5, 7.4), "checkpoint": "cp_c4_boiler"},
		{"id": "c4_t_duct", "box": _box(-17.2, -15.6, 7.0, 10.4)},
		{"id": "c4_t_duct_exit", "box": _box(-14.0, -12.0, -14.0, -12.4)},
		{"id": "c4_t_gen", "box": _box(10.3, 12.6, -6.0, -3.6), "checkpoint": "cp_c4_gen"},
		{"id": "c4_t_gallery", "box": _box(18.4, 20.8, -21.0, -18.6), "checkpoint": "cp_c4_gallery"},
		{"id": "c4_t_turbine", "box": _box(4.0, 7.7, -26.0, -22.0), "checkpoint": "cp_c4_turbine"},
		{"id": "c4_t_shaft", "box": _box(-5.0, 5.0, -50.0, -47.0), "checkpoint": "cp_c4_shaft"},
	]


func checkpoints() -> Dictionary:
	return {
		"cp_c4_start": {"pos": Vector3(0.0, 0.05, 41.8), "yaw": 0.0, "label": "B1 FREIGHT LIFT"},
		"cp_c4_steam": {"pos": Vector3(-2.3, 0.05, 28.0), "yaw": 0.0, "label": "STEAM MANIFOLD"},
		"cp_c4_inc": {"pos": Vector3(-7.0, 0.05, 23.2), "yaw": PI * 0.5, "label": "INCINERATOR BAY"},
		"cp_c4_boiler": {"pos": Vector3(-3.4, 0.05, 5.4), "yaw": 0.0, "label": "BOILER HALL"},
		"cp_c4_valve": {"pos": Vector3(-10.6, 0.05, 6.0), "yaw": PI, "label": "VALVE A"},
		"cp_c4_gen": {"pos": Vector3(11.8, 0.05, -4.8), "yaw": -PI * 0.5, "label": "DIESEL GENERATORS"},
		"cp_c4_prime": {"pos": Vector3(22.4, 0.05, -10.0), "yaw": -PI * 0.5, "label": "FUEL PRIME B"},
		"cp_c4_gallery": {"pos": Vector3(19.6, 0.05, -20.0), "yaw": 0.0, "label": "FOREMAN'S GALLERY"},
		"cp_c4_switch": {"pos": Vector3(21.6, 0.05, -23.5), "yaw": -PI * 0.5, "label": "SWITCH C"},
		"cp_c4_turbine": {"pos": Vector3(5.5, 0.05, -24.4), "yaw": PI * 0.5, "label": "TURBINE FLOOR"},
		"cp_c4_shaft": {"pos": Vector3(0.0, 0.05, -48.0), "yaw": 0.0, "label": "SURFACE LIFT"},
		"cp_c4_done": {"pos": Vector3(0.0, 0.05, -55.0), "yaw": 0.0, "label": "LIFT CHARGED"},
	}


func first_checkpoint() -> String:
	return "cp_c4_start"


func player_start() -> Dictionary:
	return {"pos": Vector3(0.0, 0.05, 41.8), "yaw": 0.0}


func title_view() -> Dictionary:
	return {"pos": Vector3(0.0, 0.05, 37.5), "yaw": 0.0}


func cameras() -> Array:
	return [
		{"id": "c4_cam_lobby", "pos": Vector3(2.6, 1.56, 39.0), "yaw": 0.50, "pitch": -0.10},
		{"id": "c4_cam_steam", "pos": Vector3(-3.0, 1.56, 28.5), "yaw": -0.44, "pitch": -0.08},
		{"id": "c4_cam_incinerator", "pos": Vector3(-6.2, 1.56, 23.2), "yaw": 1.22, "pitch": -0.08},
		{"id": "c4_cam_boiler", "pos": Vector3(-3.4, 1.56, 6.8), "yaw": -0.06, "pitch": 0.04},
		{"id": "c4_cam_generator", "pos": Vector3(11.4, 1.56, -4.8), "yaw": -0.95, "pitch": -0.08},
		{"id": "c4_cam_gallery", "pos": Vector3(19.8, 1.56, -19.8), "yaw": 0.69, "pitch": -0.12},
		{"id": "c4_cam_turbine", "pos": Vector3(6.4, 1.56, -24.4), "yaw": 0.91, "pitch": -0.02},
		{"id": "c4_cam_shaft", "pos": Vector3(0.0, 1.56, -47.6), "yaw": 0.0, "pitch": -0.02},
	]


func warmup_views() -> Array:
	var views := cameras()
	views.append({"id": "c4_warm_duct", "pos": Vector3(-16.4, 0.90, 3.0), "yaw": 0.0, "pitch": 0.0})
	views.append({"id": "c4_warm_valve", "pos": Vector3(-9.0, 1.56, 4.0), "yaw": 2.61, "pitch": -0.08})
	views.append({"id": "c4_warm_vent", "pos": Vector3(-8.0, 1.56, -9.6), "yaw": PI * 0.5, "pitch": -0.14})
	return views


func golden_path() -> Array:
	var w := func(x: float, z: float, act := "") -> Dictionary: return {"pos": Vector3(x, 0.0, z), "act": act}
	return [
		w.call(0.0, 41.8), w.call(0.0, 38.0), w.call(-2.3, 31.5), w.call(-2.3, 29.0), w.call(-3.0, 23.2),
		w.call(-7.0, 23.2), w.call(-15.0, 25.4, "c4_i_flamer"), w.call(-12.6, 25.4, "c4_i_molotov"),
		w.call(-10.4, 25.4, "c4_i_machete"), w.call(-10.6, 13.0, "c4_i_log_incinerator"), w.call(-7.0, 23.2),
		w.call(-3.8, 23.2), w.call(-3.4, 20.0), w.call(-3.4, 16.0), w.call(3.4, 15.5), w.call(3.4, 11.0),
		w.call(-3.4, 10.5), w.call(-3.4, 9.0, "c4_i_boiler_door"), w.call(-3.4, 7.0), w.call(-3.4, 5.0),
		w.call(-11.0, 6.5, "c4_i_valve_a"), w.call(-4.0, 3.0), w.call(6.0, 2.0), w.call(7.5, -4.8),
		w.call(12.0, -4.8), w.call(20.0, -6.0), w.call(23.0, -10.0, "c4_i_prime_b"), w.call(21.0, -14.5),
		w.call(19.6, -17.0), w.call(19.6, -20.0), w.call(14.0, -26.5), w.call(13.0, -27.0, "c4_i_reyes_twist"),
		w.call(21.8, -23.5, "c4_i_switch_c"), w.call(10.0, -24.4), w.call(5.5, -24.4), w.call(3.8, -26.5),
		w.call(3.8, -33.0), w.call(-7.8, -34.0), w.call(-8.3, -38.5), w.call(-7.8, -42.0), w.call(0.0, -43.0),
		w.call(0.0, -48.0), w.call(0.0, -50.0), w.call(4.5, -58.3, "c4_i_lift_power"), w.call(0.0, -57.0),
		w.call(0.0, -60.45), w.call(0.0, -62.8, "c4_i_lift"),
	]


## The pipe duct: the dark way round, too low for the Butcher.
func low_zones() -> Array:
	return [
		{"under": _box(-17.2, -15.6, -14.0, 11.36, -0.5, 2.0), "mouth": _box(-17.2, -15.6, 11.36, 12.2, -0.5, 2.0)},
		{"under": _box(-15.6, -13.64, -14.0, -12.4, -0.5, 2.0), "mouth": _box(-13.64, -12.8, -14.0, -12.4, -0.5, 2.0)},
	]


# ---- devices ----------------------------------------------------------------------------------------------------------

func _tube_row(prefix: String, room_id: String, spots: Array, y: float, ceiling: float) -> Array:
	var out: Array = []
	for i in spots.size():
		var spot: Array = spots[i]
		out.append({"id": "%s_%d" % [prefix, i + 1], "pos": Vector3(float(spot[0]), y, float(spot[1])), "yaw": 0.0,
				"room": room_id, "drop": ceiling - y})
	return out


func light_groups() -> Array:
	var amber: Color = LAMP_COLORS["amber"]
	return [
		{"id": "c4_lg_boiler", "zone": "c4_boiler", "rooms": ["c4_boiler_hall"],
				"fixtures": _tube_row("c4_tube_boiler", "c4_boiler_hall", BOILER_TUBES, BOILER_TUBE_Y, 5.8),
				"delay": 0.6, "stagger": 0.4, "color": amber, "energy_forward": 1.10, "energy_compat": 1.35,
				"range": 5.5, "wake_dwell": 1.8, "wake_reach": 3.6, "dark_pose": "STANDING", "settle_delay": 2.0},
		{"id": "c4_lg_turbine", "zone": "c4_turbine", "rooms": ["c4_turbine_floor"],
				"fixtures": _tube_row("c4_tube_turbine", "c4_turbine_floor", TURBINE_TUBES, TURBINE_TUBE_Y, 5.0),
				"delay": 0.4, "stagger": 0.4, "color": amber, "energy_forward": 1.10, "energy_compat": 1.35,
				"range": 5.2, "wake_dwell": 1.8, "wake_reach": 3.6, "dark_pose": "STANDING", "settle_delay": 2.0},
	]


func breaker_circuits() -> Array:
	return [
		{"id": "c4_turbine", "breakers": ["c4_i_valve_a", "c4_i_prime_b", "c4_i_switch_c"],
				"groups": ["c4_lg_boiler", "c4_lg_turbine"], "sets_flag": "c4_turbine_live", "line": "c4_pa_turbine",
				"partial_line": "c4_need_more"},
	]


func holdouts() -> Array:
	var runner := ZombieAI.Variant.RUNNER
	var west := func(variant: int) -> Dictionary:
		return {"variant": variant, "pos": Vector3(-8.4, 0.0, -54.5), "yaw": PI * 0.5}
	var east := func(variant: int) -> Dictionary:
		return {"variant": variant, "pos": Vector3(8.4, 0.0, -50.5), "yaw": -PI * 0.5}
	return [{
		"id": "c4_lift_holdout", "seconds": 40.0, "close": ["c4_d_shaft"], "open": ["c4_d_surface"], "open_time": 2.4,
		"label": "LIFT CHARGE", "sets_flag": "c4_lift_ready", "done_line": "c4_holdout_done",
		"checkpoint": "cp_c4_done",
		"strobes": [
			{"pos": Vector3(-4.0, 4.18, -53.0), "room": "c4_surface_shaft", "color": Color(1.0, 0.10, 0.04),
					"range": 5.5},
			{"pos": Vector3(4.0, 4.18, -55.0), "room": "c4_surface_shaft", "color": Color(1.0, 0.55, 0.08),
					"range": 5.5},
		],
		"vents": [Vector3(-7.0, 2.4, -54.5), Vector3(7.0, 2.4, -50.5), Vector3(0.0, 4.0, -58.0)],
		"events": [
			{"at": 0.4, "line": "c4_holdout_start", "sound": "klaxon"},
			{"at": 3.0, "spawn": [west.call(runner)], "sound": "slam"},
			{"at": 8.0, "spawn": [east.call(runner)], "sound": "vent"},
			{"at": 13.0, "spawn": [west.call(ZombieAI.Variant.ASYLUM_PATIENT), east.call(ZombieAI.Variant.SPITTER)],
					"sound": "vent"},
			{"at": 19.0, "spawn": [east.call(runner)], "sound": "klaxon"},
			{"at": 24.0, "spawn": [west.call(ZombieAI.Variant.EXPLODER)], "sound": "groan"},
			{"at": 29.0, "spawn": [east.call(runner), west.call(runner)], "sound": "klaxon"},
			{"at": 34.0, "spawn": [west.call(ZombieAI.Variant.BRUISER)], "sound": "groan"},
		],
	}]


func beacons() -> Array:
	return [
		{"id": "c4_b_turbine", "room": "c4_turbine_floor", "pos": Vector3(6.8, 4.98, -45.0),
				"color": Color(1.0, 0.07, 0.03), "mode": "rotate", "period": 2.4, "energy_forward": 0.7,
				"energy_compat": 0.9, "range": 3.2},
	]


func finale_spec() -> Dictionary:
	return {"door": "c4_d_surface", "line": "c4_lift_up", "card_title": "CHAPTER 4 COMPLETE", "card_sub": "THE PLANT"}


func cold_open() -> Dictionary:
	return {"line": "c4_arrive", "black_seconds": 0.6, "fade_seconds": 1.8, "line_at": 0.8}


## No water down here: steam, the furnace, and the pipework hammering as the pressure moves through it, never twice
## from the same place.
func ambience() -> Array:
	return [
		{"pos": Vector3(0.0, 2.9, 20.0), "sound": "vent", "every": [7.0, 14.0], "db": -9.0},
		{"pos": Vector3(3.5, 3.0, 17.0), "sound": "pipe_bang", "every": [13.0, 26.0], "db": -8.0, "roam": 4.0},
		{"pos": Vector3(-18.4, 1.2, 19.0), "sound": "thud", "every": [5.0, 10.0], "db": -10.0},
		{"pos": Vector3(-2.5, 3.0, -5.0), "sound": "hum", "every": [3.0, 5.0], "db": -10.0},
		{"pos": Vector3(-2.5, 4.2, -5.0), "sound": "pipe_bang", "every": [9.0, 19.0], "db": -6.0, "roam": 8.0},
		{"pos": Vector3(15.7, 1.5, -11.0), "sound": "hum", "every": [3.0, 5.0], "db": -8.0},
		{"pos": Vector3(16.0, 2.8, -24.0), "sound": "creak", "every": [12.0, 22.0], "db": -11.0},
		{"pos": Vector3(-3.0, 1.0, -34.0), "sound": "stalker_scrape", "every": [15.0, 28.0], "db": -9.0, "roam": 6.0},
		{"pos": Vector3(0.0, 3.0, -59.0), "sound": "chain", "every": [10.0, 18.0], "db": -12.0},
	]


# ---- scares -----------------------------------------------------------------------------------------------------------

## The Butcher no longer waits to be woken. Valve A's hiss gets him up, and from then on he walks the boiler aisles,
## the diesel room, the gallery and (once its door is open) the turbine floor, hammering the pipes as he goes, always
## working toward the place the player is not watching. He stands in a beam, comes for a turned back or a loud noise,
## and when he loses his prey he goes back to looking for it. The aisle over the ash pit is on his beat.
func stalkers() -> Array:
	return [{
		"id": "c4_butcher_hunt", "sleeper": "c4_butcher", "variant": ZombieAI.Variant.BUTCHER, "start_item": "c4_i_valve_a",
		"waypoints": [Vector3(-2.5, 0.0, -12.6), Vector3(-11.3, 0.0, -15.0), Vector3(-11.3, 0.0, -3.0),
				Vector3(-11.3, 0.0, 3.6), Vector3(-2.5, 0.0, 3.6), Vector3(7.0, 0.0, 3.6), Vector3(7.0, 0.0, -4.8),
				Vector3(7.0, 0.0, -12.6), Vector3(-2.5, 0.0, -4.6), Vector3(12.4, 0.0, -5.0), Vector3(20.5, 0.0, -6.4),
				Vector3(21.0, 0.0, -14.6), Vector3(19.6, 0.0, -21.6), Vector3(12.0, 0.0, -24.0), Vector3(4.6, 0.0, -24.4),
				Vector3(3.8, 0.0, -33.2), Vector3(-7.8, 0.0, -33.6), Vector3(-2.0, 0.0, -43.0)],
		"speed_scale": 0.8, "alert_dist": 6.0, "back_dist": 10.0, "stare_break": 2.0, "hears": 8.0, "keep_off": 4.5,
		"dwell": [0.8, 2.4], "lose_after": 8.0, "grace": 1.0, "enrage": 4.0,
		"sound": "pipe_bang", "sound_every": [8.0, 15.0], "sound_db": 1.0,
	}]


## The boiler shutter comes down behind whoever walks in on him, and a runner comes out of the steam at the bend of
## the manifold, round the baffle, while the one asleep against the pipes has all the attention.
func ambushes() -> Array:
	return [
		{"id": "c4_steam_runner", "box": _box(-4.4, -1.9, 14.2, 17.2, -0.5, 2.5),
				"spawn": [{"variant": ZombieAI.Variant.RUNNER, "pos": Vector3(3.5, 0.0, 10.4), "alt": Vector3(-2.2, 0.0, 26.5)}],
				"flicker": 0.45, "sound": "ambush_sting", "sound_at": Vector3(3.4, 1.4, 12.9), "sound_db": 1.0,
				"trauma": 0.3, "grace": 1.4, "enrage": 3.0},
		{"id": "c4_shutter_slam", "trigger": "c4_t_boiler", "delay": 1.0, "slam_door": "c4_d_boiler", "trauma": 0.15},
	]


# ---- kit --------------------------------------------------------------------------------------------------------------

## Chapter 4 played on its own: roughly what a careful run through B2 brings up.
func apply_starting_kit(player: Node) -> void:
	var p := player as PlayerBodycam
	p.heal_full(true)
	var guns := [["M870", 5, 16], ["MP5A3", 30, 90]]
	for g: Array in guns:
		var wi := CampaignDirector.weapon_index(g[0])
		if wi < 0:
			continue
		p.acquire_weapon(wi, false)
		p.ammo_in_mag[wi] = int(g[1])
		p.ammo_reserve[wi] = int(g[2])
	p.ammo_in_mag[0] = 17
	p.ammo_reserve[0] = 34
	p.acquire_melee_weapon("fire_axe")
	p.select_melee_weapon("knife")
	p.grenade_counts = {"frag": 0, "molotov": 0, "shock": 2}
	p.select_grenade("shock")
	p.set_flashlight_silent(false)


## The carried kit stays as it is; a gun that came up bone dry gets one magazine.
func apply_carried_kit(player: Node) -> void:
	var p := player as PlayerBodycam
	p.ammo_reserve[0] = maxi(int(p.ammo_reserve[0]), 17)
	for wi: int in p.firearm_slots:
		if wi != 0 and int(p.ammo_in_mag[wi]) + int(p.ammo_reserve[wi]) <= 0:
			p.ammo_reserve[wi] = p.get_weapon_mag_size(wi)


func warmup_weapons() -> Array:
	return ["M2 FLAMETHROWER", "M870", "MP5A3"]


# ---- story hooks ------------------------------------------------------------------------------------------------------

func _reset_set_pieces() -> void:
	_burn_t = 0.0
	_burn_tick = 0.0
	_rage_cd = 0.0
	_wake_queue.clear()
	_spin_queue.clear()
	_dread_cd = 6.0
	_bang_cd = 0.0
	_butcher_gap = INF


func on_chapter_start(director: Node, _carried: bool) -> void:
	_reset_set_pieces()
	_show_burners(director as CampaignDirector, false)


func on_restore(director: Node) -> void:
	var d := director as CampaignDirector
	_reset_set_pieces()
	_show_burners(d, false)
	var world := d.gm.world as CampaignWorld
	# both doors start open; the story shut them
	if d.flag("c4_lift_sealed"):
		(world.doors["c4_d_lift_in"] as CampaignDoor).set_fraction(0.0)
	if d.flag("c4_lift_ready"):
		(world.doors["c4_d_shaft"] as CampaignDoor).set_fraction(0.0)
	# the turbine sets run on, already at speed, once the circuit has come back
	if d.flag("c4_turbine_live"):
		for entry: Array in TURBINE_SPIN_UP:
			_spin_turbine(d, str(entry[1]), false)
	_power_backup(d, d.took("c4_i_prime_b"), false)


func on_trigger(director: Node, trigger_id: String) -> void:
	var d := director as CampaignDirector
	match trigger_id:
		"c4_t_lobby":
			if not d.flag("c4_lift_sealed"):
				d.set_flag("c4_lift_sealed")
				d.close_door("c4_d_lift_in", 0.9)
				d.say("c4_lift_sealed")
		"c4_t_steam":
			d.say("c4_halloran_plant")
			d.say("c4_steam")
		"c4_t_incinerator":
			d.say("c4_crew_locker")
		"c4_t_duct":
			d.say("c4_duct")
		"c4_t_boiler", "c4_t_duct_exit":
			d.set_flag("c4_in_boiler")
			if d.sleeper_dormant("c4_butcher") and not d.flag("c4_butcher_seen"):
				d.set_flag("c4_butcher_seen")
				d.say("c4_butcher_seen")


## The Butcher hunts by ear: running or anything loud within reach gets him up, or sends him into a rage.
func on_noise(director: Node, pos: Vector3, radius: float, kind: String) -> void:
	if radius < 8.0 and kind != "sprint":
		return
	var d := director as CampaignDirector
	if not d.sleeper_alive("c4_butcher"):
		return
	var butcher := d.body("c4_butcher")
	if butcher.global_position.distance_to(pos) > radius + 10.0:
		return
	if butcher.is_dormant() and not butcher.is_waking():
		d.wake("c4_butcher", "noise", pos)
	elif _rage_cd <= 0.0:
		_rage_cd = 8.0
		butcher.enrage(4.5)
	else:
		return
	if not d.flag("c4_butcher_heard"):
		d.set_flag("c4_butcher_heard")
		d.say("c4_butcher_hears", true)


func on_item_used(director: Node, item_id: String) -> void:
	var d := director as CampaignDirector
	match item_id:
		"c4_i_reyes_twist":
			# the clip the director just started, then the same script Marlow was given, then the lock
			d.say("c4_reyes_halloran_a")
			d.say("c4_reyes_halloran_b")
			d.say("c4_reyes_locked")
			d.say("c4_reyes_marlow")
		"c4_i_prime_b":
			_power_backup(d, true, true)
		"c4_i_vent":
			_burn_t = BURN_SECONDS
			_burn_tick = 0.0
			_show_burners(d, true)
			d.say("c4_vent_ambush")


func on_circuit_powered(director: Node, circuit_id: String) -> void:
	if circuit_id != "c4_turbine":
		return
	var d := director as CampaignDirector
	d.open_door("c4_d_turbine", 2.4)
	d.say("c4_wake_plant")
	_wake_queue = [[1.2, "c4_butcher"], [2.4, "c4_s_boil_4"], [4.0, "c4_s_turb_2"], [5.5, "c4_s_turb_4"]]
	_spin_queue = TURBINE_SPIN_UP.duplicate(true)


## A turbine set comes up to speed: spooling (`live`) or already turning (a restore).
func _spin_turbine(d: CampaignDirector, set_id: String, live: bool) -> void:
	var world := d.gm.world as CampaignWorld
	if world == null:
		return
	var hp: Node3D = world.heroes.get(set_id)
	if hp != null and is_instance_valid(hp):
		hp.set_active(true, live)


func on_tick(director: Node, delta: float) -> void:
	var d := director as CampaignDirector
	_rage_cd = maxf(0.0, _rage_cd - delta)
	for i in range(_wake_queue.size() - 1, -1, -1):
		var entry: Array = _wake_queue[i]
		entry[0] = float(entry[0]) - delta
		if float(entry[0]) <= 0.0:
			d.wake(str(entry[1]), "power")
			_wake_queue.remove_at(i)
	for j in range(_spin_queue.size() - 1, -1, -1):
		var spin: Array = _spin_queue[j]
		spin[0] = float(spin[0]) - delta
		if float(spin[0]) <= 0.0:
			_spin_turbine(d, str(spin[1]), true)
			_spin_queue.remove_at(j)
	if _burn_t > 0.0:
		_tick_burners(d, delta)
	_tick_butcher_dread(d, delta)


## The Butcher is felt before he is seen. Hunting, he hammers the pipework every few seconds on his way; and each time
## he closes inside nine metres the flashlight's voltage sags (never twice in ten seconds, and only while he is still
## coming on).
func _tick_butcher_dread(d: CampaignDirector, delta: float) -> void:
	_dread_cd = maxf(0.0, _dread_cd - delta)
	_bang_cd = maxf(0.0, _bang_cd - delta)
	var butcher := d.body("c4_butcher")
	if butcher == null or butcher.dead or butcher.is_dormant():
		_butcher_gap = INF
		return
	var gap: float = d.player_distance(butcher.global_position)
	var closing := gap < _butcher_gap - 0.02
	_butcher_gap = gap
	if d.stalker_state("c4_butcher_hunt") != "prowl" and _bang_cd <= 0.0 and gap < 24.0 and gap > 5.0:
		_bang_cd = randf_range(6.0, 10.0)
		d.play_scare("pipe_bang", butcher.global_position + Vector3(randf_range(-1.5, 1.5), 2.6, randf_range(-1.5, 1.5)), 2.0)
	if _dread_cd <= 0.0 and closing and gap < 9.0 and gap > 3.0 and d.sputter_flashlight(0.4):
		_dread_cd = randf_range(10.0, 16.0)


## The moment he turns from prowling to hunting: the pipe beside him rings and the lamp gives.
func on_stalker_hunt(director: Node, stalker_id: String, _cause: String) -> void:
	if stalker_id != "c4_butcher_hunt":
		return
	var d := director as CampaignDirector
	var butcher := d.body("c4_butcher")
	if butcher == null:
		return
	d.play_scare("pipe_bang", butcher.global_position + Vector3(0.0, 2.4, 0.0), 5.0)
	_bang_cd = randf_range(4.0, 6.0)
	if d.sputter_flashlight(0.45):
		_dread_cd = randf_range(10.0, 16.0)
	if not d.flag("c4_butcher_heard"):
		d.set_flag("c4_butcher_heard")
		d.say("c4_butcher_hears", true)


## The runner in the manifold comes out of a burst of steam.
func on_ambush(director: Node, ambush_id: String) -> void:
	if ambush_id != "c4_steam_runner":
		return
	var d := director as CampaignDirector
	d.play_sound("vent", Vector3(3.6, 2.2, 12.9), 3.0)
	if d.gm.vfx != null:
		for at: Vector3 in [Vector3(4.4, 1.6, 12.4), Vector3(3.0, 2.4, 13.4)]:
			d.gm.vfx.spawn_tinted_mist(at, Vector3(-0.6, 0.5, 0.2), Color(0.86, 0.86, 0.84, 0.55), 1.5)


func _show_burners(d: CampaignDirector, on: bool) -> void:
	var world: Node = d.gm.world
	var flames := world.find_child("C4BurnerFlames", true, false) as Node3D
	if flames != null:
		flames.visible = on
	var lamp := world.find_child("C4BurnerLight", true, false) as OmniLight3D
	if lamp != null:
		lamp.visible = on


## Burns whatever stands on the ash pit, the player included.
func _tick_burners(d: CampaignDirector, delta: float) -> void:
	_burn_t -= delta
	if _burn_t <= 0.0:
		_show_burners(d, false)
		return
	var lamp := d.gm.world.find_child("C4BurnerLight", true, false) as OmniLight3D
	if lamp != null:
		lamp.light_energy = 2.0 + 0.5 * sin(_burn_t * 31.0) + 0.3 * sin(_burn_t * 17.0)
	_burn_tick -= delta
	if _burn_tick > 0.0:
		return
	_burn_tick = 0.4
	for sleeper_id: String in d.sleeper_ids():
		var z := d.body(sleeper_id)
		if z != null and not z.dead and BURN_ZONE.has_point(z.global_position + Vector3(0.0, 0.5, 0.0)):
			z.apply_burn(2.0, 40.0)
	var p: PlayerBodycam = d.gm.player
	if BURN_ZONE.has_point(p.global_position + Vector3(0.0, 0.9, 0.0)):
		p.take_damage(5.0, BURN_CENTER)


func objective(director: Node) -> String:
	var d := director as CampaignDirector
	if d.finishing:
		return ""
	if not d.flag("c4_turbine_live"):
		if not d.took("c4_i_valve_a"):
			if not d.flag("c4_in_boiler") and not d.door_open("c4_d_boiler"):
				return "RESTART THE TURBINE  —  REACH THE BOILER HALL"
			return "VALVE A  —  BOILER HALL, SOUTH WALL"
		if not d.took("c4_i_prime_b"):
			return "PRIME THE FUEL PUMPS  —  GENERATOR ROOM"
		return "TURBINE SWITCH C  —  FOREMAN'S GALLERY"
	if not d.flag("c4_lift_ready"):
		return "SURVIVE THE POWER-UP" if d.holdout_running() != "" else "CHARGE THE SURFACE LIFT"
	return "TAKE THE LIFT TO THE SURFACE"


## Industrial two-tube battens hung on drop rods, three draws each.
func build_fixture(world: Node3D, body: Node3D, spec: Dictionary, group: Dictionary) -> bool:
	var f := body as CampaignFixture
	var color: Color = group.get("color", Color(1.0, 0.66, 0.28))
	var tube_mat: StandardMaterial3D = world.emissive(color, 2.1)
	var drop := float(spec.get("drop", 1.0))
	var tray: Array = [[_bm(Vector3(1.30, 0.08, 0.24)), _at(Vector3(0.0, 0.05, 0.0))]]
	var guard: Array = [[_cm(0.005, 1.24), _at(Vector3(0.0, -0.055, 0.0), Vector3(0.0, 0.0, PI * 0.5))]]
	var tubes: Array = []
	for side: float in [-1.0, 1.0]:
		tray.append([_bm(Vector3(0.06, 0.10, 0.22)), _at(Vector3(side * 0.65, 0.01, 0.0))])
		guard.append([_cm(0.009, drop - 0.08), _at(Vector3(side * 0.45, 0.08 + (drop - 0.08) * 0.5, 0.0))])
		guard.append([_bm(Vector3(0.09, 0.025, 0.09)), _at(Vector3(side * 0.45, drop - 0.012, 0.0))])
		tubes.append([_cm(0.022, 1.18), _at(Vector3(0.0, -0.012, side * 0.055), Vector3(0.0, 0.0, PI * 0.5))])
	for k in 4:
		var x := -0.45 + 0.30 * float(k)
		guard.append([_cm(0.005, 0.22), _at(Vector3(x, -0.055, 0.0), Vector3(PI * 0.5, 0.0, 0.0))])
		for side2: float in [-1.0, 1.0]:
			guard.append([_cm(0.005, 0.075), _at(Vector3(x, -0.02, side2 * 0.108))])
	var housing := _merged(f, tray, world.mats["steel"], "Tray")
	var cage := _merged(f, guard, world.mats["iron"], "Guard")
	var glass := _merged(f, tubes, tube_mat, "Tubes")
	for part: MeshInstance3D in [housing, cage, glass]:
		part.visibility_range_end = 40.0
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.hide_on_break.append(glass) # the glass is gone once shot
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.36, 0.16, 0.26)
	shape.shape = box
	f.add_child(shape)
	var lamp: OmniLight3D = world.omni(f, Vector3(0.0, -0.18, 0.0), color, float(group.get("energy_forward", 1.1)),
			float(group.get("energy_compat", 1.35)), float(group.get("range", 6.0)))
	f.linked_lights = [lamp]
	f.glow_mats = [tube_mat]
	f.fx_center = Vector3(0.0, -0.02, 0.0)
	return true


# ---- geometry ---------------------------------------------------------------------------------------------------------

func build_steps(world: Node3D) -> Array:
	return [
		["PLANT SHELL", _build_shell.bind(world)],
		["LIFT AND STEAM MANIFOLD", _build_south.bind(world)],
		["INCINERATOR AND DUCT", _build_incinerator.bind(world)],
		["BOILER HALL", _build_boilers.bind(world)],
		["GENERATORS AND GALLERY", _build_east.bind(world)],
		["TURBINES AND SURFACE LIFT", _build_north.bind(world)],
		["DOORS AND FITTINGS", _build_fittings.bind(world)],
	]


func build(world: Node3D) -> void:
	for step: Array in build_steps(world):
		(step[1] as Callable).call()


func _build_materials(w: Node3D) -> void:
	var red := (w.mats["rust"] as StandardMaterial3D).duplicate() as StandardMaterial3D
	red.albedo_color = Color(0.72, 0.09, 0.05)
	red.set_meta(&"surface", "metal")
	var coal := StandardMaterial3D.new()
	coal.albedo_color = Color(0.09, 0.05, 0.03)
	coal.roughness = 0.9
	coal.emission_enabled = true
	coal.emission = Color(1.0, 0.36, 0.08)
	coal.emission_texture = load(COAL_TEXTURE_PATH)
	coal.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	coal.emission_energy_multiplier = 3.0
	coal.uv1_triplanar = true
	coal.uv1_scale = Vector3(2.2, 2.2, 2.2)
	_m = {"floor": w.mats["floor"], "plate": w.mats["slabfloor"], "ceil": w.mats["rough"], "brick": w.mats["brick"],
			"rough": w.mats["rough"], "steel": w.mats["steel"], "iron": w.mats["iron"], "rust": w.mats["rust"],
			"brass": w.mats["brass"], "red": red, "coal": coal}
	_glow.clear()
	_fire_shader = load(FIRE_SHADER_PATH) as Shader
	if _fire_shader != null:
		_fire_shader.set_default_texture_parameter(&"noise_tex", load(FIRE_NOISE_PATH) as Texture2D)
		_fire_shader.set_default_texture_parameter(&"plume_tex", load(FIRE_PLUME_PATH) as Texture2D)


func _glow_mat(w: Node3D, key: String, color: Color, energy := 1.7) -> StandardMaterial3D:
	if not _glow.has(key):
		_glow[key] = w.emissive(color, energy)
	return _glow[key]


func _build_shell(w: Node3D) -> void:
	_build_materials(w)
	for f: Array in FLOORS:
		_slab(w, w.room(f[0]), Vector3(f[1], -0.3, f[2]), Vector3(f[3], 0.0, f[4]), _m[f[5]])
	for c: Array in CEILINGS:
		_slab(w, w.room(c[0]), Vector3(c[1], c[5], c[2]), Vector3(c[3], c[6], c[4]), _m["ceil"])
	for wall: Array in WALLS_NS:
		_wall(w, wall, true)
	for wall2: Array in WALLS_EW:
		_wall(w, wall2, false)
	for lamp: Array in LAMPS:
		_lamp(w, lamp)
	for pipe: Array in PIPES:
		_pipe(w, w.room(pipe[0]), Vector3(pipe[1], pipe[2], pipe[3]), Vector3(pipe[4], pipe[5], pipe[6]),
				float(pipe[7]), _m[pipe[8]])
	for s: Array in SIGNS:
		_sign(w.room(s[0]), Vector3(s[1], s[2], s[3]), float(s[4]), str(s[5]))
	# lintels carry no collision: these close the wall above the two crawlspace mouths
	w.collider(w.room("c4_incinerator"), Vector3(-16.4, 2.775, 10.85), Vector3(1.6, 2.65, 0.3), "brick")
	w.collider(w.room("c4_boiler_hall"), Vector3(-14.15, 3.775, -13.2), Vector3(0.3, 4.65, 1.6), "brick")


## A slab cut into pieces short enough that neighbours still batch in pairs.
func _slab(w: Node3D, g: Node3D, mn: Vector3, mx: Vector3, mat: Material, collide := true) -> void:
	var size := mx - mn
	var nx := maxi(1, ceili(size.x / PIECE - 0.001))
	var nz := maxi(1, ceili(size.z / PIECE - 0.001))
	var step := Vector3(size.x / float(nx), size.y, size.z / float(nz))
	for ix in nx:
		for iz in nz:
			var a := mn + Vector3(step.x * float(ix), 0.0, step.z * float(iz))
			w.slab(g, a, a + step, mat, collide)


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
			_slab(w, g, Vector3(t0, bottom, from), Vector3(t1, top, to), mat, solid)
		else:
			_slab(w, g, Vector3(from, bottom, t0), Vector3(to, top, t1), mat, solid)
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


## One steady lamp: its fitting (seated on the wall or ceiling) and its unshadowed omni.
func _lamp(w: Node3D, spec: Array) -> void:
	var g: Node3D = w.room(spec[0])
	var pos := Vector3(spec[1], spec[2], spec[3])
	var ceiling := float(spec[4])
	var key := str(spec[5])
	var color: Color = LAMP_COLORS[key]
	var glow := _glow_mat(w, key, color)
	match str(spec[9]):
		"sconce":
			var yaw := float(spec[12])
			var base := Vector3(spec[10], pos.y - 0.3, spec[11])
			var sconce: Node3D = w._add_glb(g, "caged_sconce", base, Vector3(0.0, yaw, 0.0))
			if sconce != null:
				w.compact(sconce)
				sconce.set_meta(&"static_prop", true)
			w.box(g, base + Vector3(0.0, 0.09, 0.0) + Basis(Vector3.UP, yaw) * Vector3(0.0, 0.0, 0.03),
					Vector3(0.07, 0.10, 0.05), glow, Vector3(0.0, yaw, 0.0))
		"hang":
			var scl := clampf((ceiling - pos.y) / 1.34, 0.3, 0.7)
			var pivot := minf(ceiling, pos.y + 1.34 * scl)
			if ceiling - pivot > 0.02:
				w.rod(g, Vector3(pos.x, (ceiling + pivot) * 0.5, pos.z), ceiling - pivot, 0.012, _m["iron"])
			var hung: Node3D = w._add_glb(g, "hanging_industrial_lamp", Vector3(pos.x, pivot, pos.z), Vector3.ZERO,
					Vector3.ONE * scl)
			if hung != null:
				w.compact(hung)
				hung.set_meta(&"static_prop", true)
			w.box(g, Vector3(pos.x, pivot - 1.22 * scl, pos.z), Vector3.ONE * (0.11 * scl), glow)
		"ceil":
			w.box(g, Vector3(pos.x, ceiling - 0.03, pos.z), Vector3(0.34, 0.06, 0.20), _m["steel"])
			w.box(g, Vector3(pos.x, ceiling - 0.07, pos.z), Vector3(0.24, 0.025, 0.12), glow)
	w.omni(g, pos, color, float(spec[6]), float(spec[7]), float(spec[8]))


func _sign(g: Node3D, pos: Vector3, yaw: float, text_line: String) -> void:
	var width := 0.14 + 0.105 * float(text_line.length())
	var plate := MeshInstance3D.new()
	plate.mesh = _bm(Vector3(width, 0.30, 0.016))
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
	label.modulate = Color(0.90, 0.84, 0.66)
	label.position = pos + Vector3(sin(yaw), 0.0, cos(yaw)) * 0.012
	label.rotation.y = yaw
	label.visibility_range_end = 22.0
	g.add_child(label)


## A pipe along any axis, in lengths short enough to batch.
func _pipe(w: Node3D, g: Node3D, from: Vector3, to: Vector3, radius: float, mat: Material) -> void:
	var run := to - from
	var length := run.length()
	var n := maxi(1, ceili(length / 3.8 - 0.001))
	var axis := run / length
	for i in n:
		w.rod(g, from + run * ((float(i) + 0.5) / float(n)), length / float(n), radius, mat, axis)


## A cylinder round enough to stand next to the camera (the world's rods have eight sides).
func _drum(g: Node3D, pos: Vector3, length: float, radius: float, mat: Material, axis := Vector3.UP,
		segments := 32) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = length
	cm.radial_segments = segments
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	if absf(axis.dot(Vector3.UP)) < 0.999:
		mi.basis = Basis(Quaternion(Vector3.UP, axis))
	g.add_child(mi)
	return mi


## A hand wheel facing along `yaw` on its stub: rim, three spokes and a brass hub.
func _wheel(w: Node3D, g: Node3D, pos: Vector3, yaw: float, radius: float) -> void:
	var holder := Node3D.new()
	holder.set_meta("no_batch", true)
	holder.position = pos
	holder.rotation.y = yaw
	g.add_child(holder)
	var rim: Array = []
	var segs := 20
	for i in segs:
		var a := TAU * float(i) / float(segs)
		rim.append([_cm(0.019, TAU * radius / float(segs) * 1.12),
				_at(Vector3(cos(a) * radius, sin(a) * radius, 0.0), Vector3(0.0, 0.0, a))])
	for k in 3:
		var b := PI * float(k) / 3.0
		rim.append([_cm(0.012, radius * 2.0), _at(Vector3.ZERO, Vector3(0.0, 0.0, b))])
	_merged(holder, rim, _m["red"], "Rim")
	_merged(holder, [
		[_cm(0.045, 0.07), _at(Vector3.ZERO, Vector3(PI * 0.5, 0.0, 0.0))],
		[_cm(0.028, 0.16), _at(Vector3(0.0, 0.0, -0.08), Vector3(PI * 0.5, 0.0, 0.0))],
	], _m["brass"], "Hub")
	w.box(g, pos + Basis(Vector3.UP, yaw) * Vector3(0.0, 0.0, -0.17), Vector3(0.22, 0.22, 0.05), _m["iron"],
			Vector3(0.0, yaw, 0.0))


func _stain(w: Node3D, g: Node3D, x: float, z: float, size: float, roll: float) -> void:
	w.decal(g, Vector3(x, 0.0, z), Vector3.UP, Vector2(size, size), "res://assets/textures/blood_decal.png",
			Color(0.60, 0.50, 0.48, 0.9), roll, 0.35)


## A floor drain: a steel frame with iron slats.
func _drain(w: Node3D, g: Node3D, x: float, z: float) -> void:
	w.box(g, Vector3(x, 0.002, z), Vector3(0.46, 0.004, 0.46), _m["rust"])
	for i in 4:
		w.box(g, Vector3(x - 0.15 + 0.1 * float(i), 0.006, z), Vector3(0.035, 0.004, 0.38), _m["iron"])


func _hazard_strip(w: Node3D, g: Node3D, pos: Vector3, size: Vector2, yaw: float) -> void:
	if not _m.has("hazard"):
		var hazard := StandardMaterial3D.new()
		hazard.albedo_texture = w._tex_hazard()
		hazard.roughness = 0.62
		_m["hazard"] = hazard
	w._floor_quad(g, pos, size, yaw, _m["hazard"])


func _place_props(w: Node3D, rooms_wanted: Array) -> void:
	for p: Array in PROPS:
		if not rooms_wanted.has(str(p[0])):
			continue
		var col := Vector3(p[5], p[6], p[7])
		w.prop(w.room(p[0]), str(p[1]), Vector3(p[2], 0.0, p[3]), float(p[4]), Vector3.ONE, col)


## The portable backup set in the corner by the diesel room's door, cold until the fuel pumps are primed. Its box is
## the one the wine barrel in that corner used to have (same place, size and turn), so the baked navigation holds;
## without the hero model the barrel stays.
func _backup_generator(w: Node3D, g: Node3D) -> void:
	var at := Vector3(11.0, 0.0, -2.5)
	var box := Vector3(0.76, 0.88, 0.76)
	if w.hero_prop(g, "generator", at, 1.0 + PI * 0.5, {"id": "c4_backup_gen"}) == null:
		w.prop(g, "wine_barrel", at, 1.0, Vector3.ONE, box)
		return
	var body: StaticBody3D = w.collider(g, at + Vector3(0.0, box.y * 0.5, 0.0), box, "metal")
	body.rotation.y = 1.0


## Primed pumps feed the backup set too (`live`: it is pull-started in front of the player).
func _power_backup(director: CampaignDirector, on: bool, live: bool) -> void:
	var world := director.gm.world as CampaignWorld
	var backup := world.heroes.get("c4_backup_gen") as CampaignWorld.HeroProp
	if backup != null:
		backup.set_active(on, live)


## A console against a wall, screen lit, with its own collider (`yaw` 0 or PI: width along x).
func _console(w: Node3D, g: Node3D, x: float, z: float, yaw: float) -> void:
	var cons: Node3D = w._add_glb(g, "prop_control_console", Vector3(x, 0.0, z), Vector3(0.0, yaw, 0.0))
	if cons != null:
		w._biolab_console_dress(cons)
		w.compact(cons)
		cons.set_meta(&"static_prop", true)
	w.collider(g, Vector3(x, 0.6, z - 0.04 * cos(yaw)), Vector3(1.75, 1.2, 0.9), "metal")


## The cast-base disconnect switch, its front along `yaw`.
func _switch_post(w: Node3D, g: Node3D, x: float, z: float, yaw: float) -> void:
	var post: Node3D = w._add_glb(g, "prop_trap_switch", Vector3(x, 0.0, z), Vector3(0.0, yaw, 0.0))
	if post != null:
		w.compact(post)
		post.set_meta(&"static_prop", true)
	w.collider(g, Vector3(x, 0.65, z), Vector3(0.45, 1.3, 0.45), "metal")


## One flame card of the burner shader, standing on `pos`.
func _fire_card(holder: Node3D, pos: Vector3, size: Vector2, seed_value: float, intensity: float) -> void:
	if _fire_shader == null:
		return
	var sm := ShaderMaterial.new()
	sm.shader = _fire_shader
	sm.set_shader_parameter("use_plume", 1.0)
	sm.set_shader_parameter("atlas_fps", 16.0 + fmod(seed_value, 3.0) * 3.0)
	sm.set_shader_parameter("plume_fps", 22.0 + fmod(seed_value * 2.7, 7.0))
	sm.set_shader_parameter("flip_x", -1.0 if int(seed_value) % 2 == 1 else 1.0)
	sm.set_shader_parameter("flame_speed", 2.9 + fmod(seed_value * 0.47, 1.3))
	sm.set_shader_parameter("phase_seed", seed_value * 5.3)
	sm.set_shader_parameter("intensity", intensity)
	sm.set_shader_parameter("smoke_mix", 0.5)
	sm.set_shader_parameter("billboard_y", 1.0)
	sm.set_shader_parameter("root_pivot", 1.0)
	sm.set_shader_parameter("jet_mode", 0.0)
	sm.set_shader_parameter("blue_core", 0.35)
	sm.set_shader_parameter("cam_tilt", 0.22)
	sm.set_shader_parameter("edge_erode", 1.0)
	var qm := QuadMesh.new()
	qm.size = size
	qm.center_offset = Vector3(0.0, size.y * 0.5, 0.0)
	qm.material = sm
	var card := MeshInstance3D.new()
	card.mesh = qm
	card.position = pos
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.set_meta("no_batch", true)
	holder.add_child(card)


## A fire's own light, flickering together with whatever glows in it.
func _fire_light(w: Node3D, g: Node3D, pos: Vector3, energy_forward: float, energy_compat: float, reach: float,
		glowing: StandardMaterial3D) -> void:
	var l: OmniLight3D = w.omni(g, pos, LAMP_COLORS["furnace"], energy_forward, energy_compat, reach)
	l.set_meta("keep_vol_fog", true)
	var flicker := DestructibleProp.Flicker.new()
	flicker.amount = 0.28
	flicker.speed = 7.0
	flicker.lights.append(l)
	if glowing != null:
		flicker.mats.append(glowing)
	g.add_child(flicker)


## The burner grate sunk into the floor (no collision: it is walked over).
func _grate(w: Node3D, g: Node3D, pos: Vector3, yaw: float) -> void:
	var grate: Node3D = w._add_glb(g, "prop_trap_flame", pos, Vector3(0.0, yaw, 0.0))
	if grate != null:
		w.compact(grate)
		grate.set_meta(&"static_prop", true)


func _build_south(w: Node3D) -> void:
	_place_props(w, ["c4_lift_arrival", "c4_steam_hall"])
	var lobby: Node3D = w.room("c4_lift_arrival")
	for fx: float in [-1.08, 1.08]:
		w.box(lobby, Vector3(fx, 1.2, 39.97), Vector3(0.16, 2.4, 0.07), _m["iron"])
	w.box(lobby, Vector3(0.0, 2.46, 39.97), Vector3(2.32, 0.12, 0.07), _m["iron"])
	_hazard_strip(w, lobby, Vector3(0.0, 0.006, 39.75), Vector2(2.0, 0.28), 0.0)
	_drain(w, lobby, 0.6, 35.6)
	_stain(w, lobby, -1.6, 32.4, 1.4, 0.6)

	var steam: Node3D = w.room("c4_steam_hall")
	# the lagged run of old pipework on the west wall and the manifold's hand wheels on the east
	for spec: Array in [[-4.95, 27.4], [-4.95, 21.0]]:
		var run: Node3D = w._add_glb(steam, "modular_pipes", Vector3(spec[0], 0.55, spec[1]), Vector3(0.0, PI * 0.5, 0.0))
		if run != null:
			w.compact(run)
			run.set_meta(&"static_prop", true)
	for wz: float in [24.0, 24.45]:
		_wheel(w, steam, Vector3(4.64, 1.35 if wz < 24.2 else 1.75, wz), -PI * 0.5, 0.17)
	_wheel(w, steam, Vector3(4.62, 1.3, 9.4), -PI * 0.5, 0.22)
	for dz: float in [27.0, 15.4, 10.4]:
		_drain(w, steam, 0.0, dz)
	_stain(w, steam, 3.6, 26.4, 1.6, 1.7)
	_stain(w, steam, -3.9, 14.6, 1.3, 0.3)
	_stain(w, steam, -1.0, 9.2, 1.5, 2.4)
	_hazard_strip(w, steam, Vector3(-3.4, 0.006, 8.3), Vector2(2.4, 0.28), 0.0)


func _build_incinerator(w: Node3D) -> void:
	_place_props(w, ["c4_incinerator"])
	var inc: Node3D = w.room("c4_incinerator")

	# the furnace: the refuse destructor's brick setting in the west wall (its flue up to the ceiling), the left door
	# pushed to on the coal bed, the right one swung back against the brickwork. Its band keeps a body off the doors.
	var furnace: Node3D = w.hero_prop(inc, "furnace", Vector3(-19.0, 0.0, 19.0), PI * 0.5, {"id": "c4_destructor",
			"ajar": Vector2(-6.0, 170.0), "collider": [[Vector3(0.0, 0.975, 0.9), Vector3(4.6, 1.95, 0.4)]]})
	var blaze := Node3D.new()
	blaze.name = "C4Furnace"
	blaze.set_meta("no_batch", true)
	inc.add_child(blaze)
	if furnace != null:
		# flames on the bed, all inside the 2.1 m mouth so none cuts the brickwork
		for i in 3:
			_fire_card(blaze, Vector3(-18.62, 0.64, 19.62 - 0.62 * float(i)), Vector2(0.62, 1.0 + 0.08 * float(i % 2)),
					float(i + 2), 1.25)
	else:
		# an iron mouth in the wall, coals, bars and the stack
		_slab(w, inc, Vector3(-19.0, 0.0, 16.5), Vector3(-18.85, 2.8, 21.5), _m["iron"], false)
		_slab(w, inc, Vector3(-18.85, 0.0, 16.5), Vector3(-18.3, 2.8, 17.6), _m["rust"], false)
		_slab(w, inc, Vector3(-18.85, 0.0, 20.4), Vector3(-18.3, 2.8, 21.5), _m["rust"], false)
		_slab(w, inc, Vector3(-18.85, 0.0, 17.6), Vector3(-18.3, 0.55, 20.4), _m["rust"], false)
		_slab(w, inc, Vector3(-18.85, 1.85, 17.6), Vector3(-18.3, 2.8, 20.4), _m["rust"], false)
		for ty: float in [0.55, 1.87, 2.72]:
			w.box(inc, Vector3(-18.29, ty, 19.0), Vector3(0.05, 0.12, 5.0), _m["iron"])
		for tz: float in [16.58, 17.56, 20.44, 21.42]:
			w.box(inc, Vector3(-18.29, 1.4, tz), Vector3(0.05, 2.8, 0.14), _m["iron"])
		for k in 7:
			w.rod(inc, Vector3(-18.33, 1.2, 17.95 + 0.35 * float(k)), 1.3, 0.025, _m["iron"])
		var coals: MeshInstance3D = w.box(inc, Vector3(-18.6, 0.6, 19.0), Vector3(0.46, 0.10, 2.7), _m["coal"])
		coals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i2 in 4:
			_fire_card(blaze, Vector3(-18.58, 0.56, 18.0 + 0.66 * float(i2)), Vector2(0.82, 1.05 + 0.12 * float(i2 % 2)),
					float(i2 + 2), 1.25)
		_drum(inc, Vector3(-18.65, 3.3, 19.0), 1.0, 0.34, _m["rust"])
		_drum(inc, Vector3(-18.65, 2.86, 19.0), 0.12, 0.40, _m["iron"])
	w.collider(inc, Vector3(-18.65, 1.4, 19.0), Vector3(0.7, 2.8, 5.0), "metal")
	# the hero's own coal bed breathes by itself; the stand-in's coal flickers with the light
	_fire_light(w, inc, Vector3(-17.9, 1.2, 19.0), 1.25, 1.5, 6.0, null if furnace != null else _m["coal"])
	_grate(w, inc, Vector3(-16.6, -0.2, 19.0), PI * 0.5)
	_hazard_strip(w, inc, Vector3(-15.05, 0.006, 19.0), Vector2(4.8, 0.26), PI * 0.5)
	# the crew's reel recorder on the table by the duct, its log still threaded (top 0.549)
	w.hero_prop(inc, "tape_deck", Vector3(-10.6, 0.549, 11.75), 0.05, {"id": "c4_crew_log", "item": "c4_i_log_incinerator"})

	# the crew's three racks along the south wall
	for rack: Array in [[-15.0, 1.7], [-12.6, 1.4], [-10.4, 1.4]]:
		var cx := float(rack[0])
		var wide := float(rack[1])
		w.box(inc, Vector3(cx, 0.84, 26.62), Vector3(wide, 0.04, 0.56), _m["steel"])
		w.box(inc, Vector3(cx, 0.34, 26.62), Vector3(wide - 0.06, 0.03, 0.50), _m["steel"])
		for sx: float in [-1.0, 1.0]:
			var px := cx + sx * (wide * 0.5 - 0.03)
			w.box(inc, Vector3(px, 0.41, 26.38), Vector3(0.05, 0.82, 0.05), _m["iron"])
			w.box(inc, Vector3(px, 1.0, 26.88), Vector3(0.05, 2.0, 0.05), _m["iron"])
		w.box(inc, Vector3(cx, 1.92, 26.88), Vector3(wide, 0.06, 0.05), _m["iron"])
		w.box(inc, Vector3(cx, 1.45, 26.9), Vector3(wide, 0.05, 0.03), _m["iron"])
		w.collider(inc, Vector3(cx, 0.43, 26.62), Vector3(wide, 0.86, 0.56), "metal")

	_stain(w, inc, -16.2, 14.4, 1.9, 0.9)
	_stain(w, inc, -13.5, 20.6, 1.5, 2.1)
	_stain(w, inc, -9.0, 12.8, 1.2, 0.4)
	w.decal(inc, Vector3(-19.0, 1.6, 13.4), Vector3.RIGHT, Vector2(0.5, 0.5), "res://assets/textures/bullet_hole.png")
	_drain(w, inc, -12.0, 19.0)

	# the duct mouths: iron frames
	for fx: float in [-17.24, -15.56]:
		w.box(inc, Vector3(fx, 0.75, 11.02), Vector3(0.09, 1.5, 0.06), _m["iron"])
	w.box(inc, Vector3(-16.4, 1.52, 11.02), Vector3(1.78, 0.11, 0.06), _m["iron"])
	var duct: Node3D = w.room("c4_pipe_duct")
	for rz: float in [7.4, 2.2, -3.0, -8.2]:
		w.box(duct, Vector3(-16.4, 1.43, rz), Vector3(1.6, 0.04, 0.12), _m["iron"])
		for sx2: float in [-17.17, -15.63]:
			w.box(duct, Vector3(sx2, 0.72, rz), Vector3(0.06, 1.44, 0.12), _m["iron"])
	_stain(w, duct, -16.4, -6.4, 0.9, 1.2)


func _build_boilers(w: Node3D) -> void:
	_place_props(w, ["c4_boiler_hall"])
	var hall: Node3D = w.room("c4_boiler_hall")
	var firebox := _glow_mat(w, "firebox", Color(1.0, 0.42, 0.08), 2.8)
	for bx: float in [-7.5, 2.5]:
		var boiler: Node3D = w._add_glb(hall, "prop_boiler", Vector3(bx, 0.0, -5.0), Vector3(0.0, PI * 0.5, 0.0))
		if boiler != null:
			var glow := w._find_named(boiler, "FireGlow") as MeshInstance3D
			if glow != null:
				glow.material_override = firebox
			w.compact(boiler)
			boiler.set_meta(&"static_prop", true)
		w.collider(hall, Vector3(bx, 2.5, -4.9), Vector3(2.75, 5.0, 6.0), "metal")
		_drum(hall, Vector3(bx, 5.4, -5.0), 0.8, 0.30, _m["rust"])
		_drum(hall, Vector3(bx, 5.74, -5.0), 0.12, 0.38, _m["iron"])
		_fire_light(w, hall, Vector3(bx, 1.35, -1.5), 0.95, 1.2, 4.2, firebox)
		_hazard_strip(w, hall, Vector3(bx, 0.006, -1.1), Vector2(2.6, 0.26), 0.0)

	# Valve A: the riser's gate valve on the south wall, its red hand wheel into the hall and its packing weeping steam;
	# the riser climbs off its bonnet flange and runs east under the ceiling
	var valve: Node3D = w.hero_prop(hall, "valve", Vector3(-11.0, 0.0, 7.7), PI, {"id": "c4_valve_a", "item": "c4_i_valve_a",
			"leak": true, "collider": [[Vector3(0.0, 0.82, 0.095), Vector3(0.4, 1.64, 0.19)]]})
	if valve != null:
		_pipe(w, hall, Vector3(-11.0, 1.6, 7.535), Vector3(-11.0, 3.6, 7.535), 0.09, _m["rust"])
		_pipe(w, hall, Vector3(-11.0, 3.6, 7.535), Vector3(-7.5, 3.6, 7.535), 0.09, _m["rust"])
	else:
		_wheel(w, hall, Vector3(-11.0, 1.25, 7.44), PI, 0.28)
		_pipe(w, hall, Vector3(-11.0, 1.25, 7.62), Vector3(-11.0, 3.6, 7.62), 0.09, _m["rust"])
		_pipe(w, hall, Vector3(-11.0, 3.6, 7.6), Vector3(-7.5, 3.6, 7.6), 0.09, _m["rust"])

	# the ash pit between the boilers: its grate, the flames it can throw and the post that opens them
	_grate(w, hall, Vector3(-2.5, -0.2, -8.8), 0.0)
	var flames := Node3D.new()
	flames.name = "C4BurnerFlames"
	flames.set_meta("no_batch", true)
	flames.visible = false
	hall.add_child(flames)
	var n := 0
	for fz: float in [-1.25, 1.25]:
		for fx: float in [-1.45, -0.5, 0.5, 1.45]:
			var height := 0.95 + 0.22 * float((n * 3) % 5)
			_fire_card(flames, Vector3(-2.5 + fx, 0.12 - height * 0.085, -8.8 + fz), Vector2(0.9, height), float(n + 1),
					1.35)
			n += 1
	var burner: OmniLight3D = w.omni(hall, BURN_CENTER, LAMP_COLORS["furnace"], 2.2, 2.2, 4.0)
	burner.name = "C4BurnerLight"
	burner.visible = false
	_switch_post(w, hall, -13.55, -9.8, PI * 0.5)

	for dz: Array in [[-2.5, 1.0], [-11.0, -2.0], [6.0, -12.5]]:
		_drain(w, hall, dz[0], dz[1])
	_stain(w, hall, -4.8, -11.6, 2.0, 0.5)
	_stain(w, hall, -0.6, -6.8, 1.4, 2.7)
	_stain(w, hall, 7.2, -9.0, 1.3, 1.4)
	# iron buttresses up the long walls
	for pz: float in [-16.8, -8.0, 3.6]:
		w.box(hall, Vector3(-13.93, 2.9, pz), Vector3(0.14, 5.8, 0.30), _m["iron"])
		w.box(hall, Vector3(9.93, 2.9, pz), Vector3(0.14, 5.8, 0.30), _m["iron"])
	# the generator doorway frame
	for jz: float in [-6.08, -3.52]:
		w.box(hall, Vector3(9.96, 1.4, jz), Vector3(0.09, 2.8, 0.16), _m["iron"])


func _build_east(w: Node3D) -> void:
	_place_props(w, ["c4_generator_room", "c4_control_gallery"])
	var gen: Node3D = w.room("c4_generator_room")
	_backup_generator(w, gen)
	for gx: float in [14.0, 17.5]:
		w.prop(gen, "diesel_generator_aaa", Vector3(gx, 0.0, -11.0), 0.0, Vector3.ONE, Vector3(1.72, 2.6, 2.85))
		_hazard_strip(w, gen, Vector3(gx, 0.006, -9.2), Vector2(1.8, 0.24), 0.0)
	for spec: Array in [[14.0, -17.94, 0.0], [23.5, -17.94, 0.0]]:
		var run: Node3D = w._add_glb(gen, "modular_pipes", Vector3(spec[0], 0.75, spec[1]), Vector3(0.0, spec[2], 0.0))
		if run != null:
			w.compact(run)
			run.set_meta(&"static_prop", true)
	# Prime B: the fused fuel-pump switch on the east wall, its feed conduit up to the ceiling
	var prime: Node3D = w.hero_prop(gen, "breaker", Vector3(24.3, 1.35, -10.0), -PI * 0.5, {"id": "c4_prime_b",
			"item": "c4_i_prime_b", "collider": [[Vector3(0.015, 0.03, 0.05), Vector3(0.66, 1.12, 0.1)]]})
	if prime != null:
		w.rod(gen, Vector3(24.24, 2.95, -10.0), 2.1, 0.035, _m["iron"])
	else:
		_breaker_panel(w, gen, Vector3(24.23, 1.35, -10.0), -PI * 0.5)
	for dz: Array in [[15.75, -8.2], [21.0, -12.6]]:
		_drain(w, gen, dz[0], dz[1])
	_stain(w, gen, 12.4, -13.8, 1.6, 0.8)
	_stain(w, gen, 20.4, -4.6, 1.2, 2.2)

	var gallery: Node3D = w.room("c4_control_gallery")
	for cx: float in [11.0, 13.0, 15.0]:
		_console(w, gallery, cx, -28.5, 0.0)
	_switch_post(w, gallery, 23.2, -23.5, -PI * 0.5)
	w.box(gallery, Vector3(24.25, 1.5, -23.5), Vector3(0.10, 1.1, 0.9), _m["steel"])
	w.rod(gallery, Vector3(24.18, 2.62, -23.5), 1.16, 0.035, _m["iron"])
	w.box(gallery, Vector3(24.19, 1.78, -23.5), Vector3(0.03, 0.07, 0.07), _glow_mat(w, "red", LAMP_COLORS["red"]))
	# the dead foreman's board of gauges over the consoles
	w.box(gallery, Vector3(13.0, 2.05, -28.96), Vector3(5.6, 0.9, 0.08), _m["steel"])
	for i in 9:
		var gx2 := 10.6 + 0.6 * float(i)
		_drum(gallery, Vector3(gx2, 2.12, -28.9), 0.05, 0.15, _m["brass"], Vector3.BACK, 20)
		_drum(gallery, Vector3(gx2, 2.12, -28.87), 0.012, 0.118, _m["iron"], Vector3.BACK, 20)
	_stain(w, gallery, 9.2, -27.9, 1.5, 1.9)
	_stain(w, gallery, 17.4, -22.0, 1.2, 0.2)
	for jz: float in [-25.68, -23.12]:
		w.box(gallery, Vector3(8.04, 1.3, jz), Vector3(0.09, 2.6, 0.16), _m["iron"])


## A turbine train lying along x on its collider (x0 .. x1 + 0.36, 2.4 deep): two hero generator sets end to end, shafts
## along x and gauges toward the walkway on +z, each fed by a drop off the steam header onto its inlet flange. Without
## the hero model: a casing in short sections, bolted flanges on saddles, the manifold on its back and drops at `drops`.
func _turbine(w: Node3D, g: Node3D, x0: float, x1: float, z: float, id: String, drops: Array) -> void:
	var length := x1 - x0
	var mid := (x0 + x1 + 0.36) * 0.5
	var oz := z - TURBINE_MID_Z
	var west: Node3D = w.hero_prop(g, "turbine", Vector3(mid - TURBINE_GAP * 0.5 - TURBINE_EAST, 0.0, oz), 0.0,
			{"id": id + "1", "scale": TURBINE_SCALE})
	if west != null:
		var east: Node3D = w.hero_prop(g, "turbine", Vector3(mid + TURBINE_GAP * 0.5 + TURBINE_WEST, 0.0, oz), 0.0,
				{"id": id + "2", "scale": TURBINE_SCALE})
		var header_z := oz + TURBINE_INLET.z
		_pipe(w, g, Vector3(-11.8, TURBINE_HEADER_Y, header_z), Vector3(7.5, TURBINE_HEADER_Y, header_z), 0.2, _m["rust"])
		for unit: Node3D in [west, east]:
			if unit == null:
				continue
			# the drop sits on the flange face inside its stud circle (0.16 m before scaling)
			var inlet := unit.position + TURBINE_INLET
			_drum(g, Vector3(inlet.x, (inlet.y + TURBINE_HEADER_Y) * 0.5, inlet.z), TURBINE_HEADER_Y - inlet.y,
					0.16 * TURBINE_SCALE, _m["rust"], Vector3.UP, 24)
	else:
		var n := maxi(1, ceili(length / 3.8 - 0.001))
		var step := length / float(n)
		for i in n:
			var cx := x0 + step * (float(i) + 0.5)
			_drum(g, Vector3(cx, 1.2, z), step, 1.1, _m["steel"], Vector3.RIGHT)
			_drum(g, Vector3(cx, 2.42, z), step - 0.5, 0.24, _m["rust"], Vector3.RIGHT, 20)
		for k in n + 1:
			var fx := clampf(x0 + step * float(k), x0 + 0.1, x1 - 0.1)
			_drum(g, Vector3(fx, 1.2, z), 0.18, 1.19, _m["iron"], Vector3.RIGHT)
			w.box(g, Vector3(fx, 0.24, z), Vector3(0.42, 0.48, 1.9), _m["iron"])
		_drum(g, Vector3(x1 + 0.12, 1.2, z), 0.24, 0.62, _m["rust"], Vector3.RIGHT)
		_drum(g, Vector3(x1 + 0.3, 1.2, z), 0.14, 0.24, _m["brass"], Vector3.RIGHT, 20)
		_pipe(w, g, Vector3(-11.8, TURBINE_HEADER_Y, z), Vector3(7.5, TURBINE_HEADER_Y, z), 0.2, _m["rust"])
		for dx: float in drops:
			_pipe(w, g, Vector3(dx, 2.5, z), Vector3(dx, TURBINE_HEADER_Y, z), 0.16, _m["rust"])
	w.collider(g, Vector3((x0 + x1) * 0.5 + 0.18, 1.5, z), Vector3(length + 0.36, 3.0, 2.4), "metal")


func _build_north(w: Node3D) -> void:
	_place_props(w, ["c4_turbine_floor", "c4_surface_shaft"])
	var hall: Node3D = w.room("c4_turbine_floor")
	_turbine(w, hall, -12.0, 0.5, -29.0, "c4_turbine_a", [-7.0, -1.5])
	_turbine(w, hall, -5.0, 7.35, -38.2, "c4_turbine_b", [-2.0, 4.5])
	_hazard_strip(w, hall, Vector3(-6.0, 0.006, -27.45), Vector2(10.0, 0.26), 0.0)
	_hazard_strip(w, hall, Vector3(1.2, 0.006, -36.65), Vector2(10.0, 0.26), 0.0)
	var run: Node3D = w._add_glb(hall, "modular_pipes", Vector3(-11.95, 0.8, -33.0), Vector3(0.0, PI * 0.5, 0.0))
	if run != null:
		w.compact(run)
		run.set_meta(&"static_prop", true)
	for dz: Array in [[2.0, -33.0], [-9.0, -36.0], [-2.0, -43.0]]:
		_drain(w, hall, dz[0], dz[1])
	_stain(w, hall, 3.0, -31.2, 1.7, 0.7)
	_stain(w, hall, -9.6, -42.8, 1.9, 2.0)

	var shaft: Node3D = w.room("c4_surface_shaft")
	# blast gates racked flat against the side walls
	for gate: Array in [[-6.9, -47.4, PI * 0.5, -48.7], [6.9, -59.9, -PI * 0.5, -58.6]]:
		var plate: Node3D = w._add_glb(shaft, "prop_breach_gate", Vector3(gate[0], 0.0, gate[1]),
				Vector3(0.0, gate[2], 0.0))
		if plate != null:
			w.compact(plate)
			plate.set_meta(&"static_prop", true)
		w.collider(shaft, Vector3(gate[0], 1.55, gate[3]), Vector3(0.22, 3.1, 2.6), "metal")
	_console(w, shaft, 4.5, -59.78, 0.0)
	for rx: float in [-1.42, 1.42]:
		w.box(shaft, Vector3(rx, 2.1, -60.22), Vector3(0.18, 4.2, 0.14), _m["iron"])
	w.box(shaft, Vector3(0.0, 2.68, -60.27), Vector3(2.7, 0.14, 0.07), _m["iron"])
	_hazard_strip(w, shaft, Vector3(0.0, 0.006, -59.9), Vector2(2.4, 0.3), 0.0)
	_hazard_strip(w, shaft, Vector3(-6.7, 0.006, -54.5), Vector2(3.0, 0.26), PI * 0.5)
	_hazard_strip(w, shaft, Vector3(6.7, 0.006, -50.5), Vector2(3.0, 0.26), PI * 0.5)
	# the vent grilles over the alcove mouths
	for v: Array in [[-6.97, -54.5], [6.97, -50.5]]:
		for k in 5:
			w.box(shaft, Vector3(v[0], 2.9 + 0.11 * float(k), v[1]), Vector3(0.06, 0.05, 2.2), _m["iron"])
	_stain(w, shaft, -2.8, -55.4, 1.8, 1.3)
	_drain(w, shaft, 0.0, -53.0)
	# the lift's call plate and [E] button inside the car
	w.box(shaft, Vector3(1.18, 1.32, -62.8), Vector3(0.04, 0.42, 0.30), _m["rust"])
	w.rod(shaft, Vector3(1.15, 1.32, -62.8), 0.03, 0.045, _m["brass"], Vector3.RIGHT)


## The cabinet of the fuel-pump breaker, `pos` on the wall, facing along `yaw`.
func _breaker_panel(w: Node3D, g: Node3D, pos: Vector3, yaw: float) -> void:
	var basis := Basis(Vector3.UP, yaw)
	var turned := Vector3(0.0, yaw, 0.0)
	w.box(g, pos, Vector3(0.62, 0.86, 0.12), _m["steel"], turned)
	w.box(g, pos + basis * Vector3(0.0, 0.0, 0.066), Vector3(0.46, 0.60, 0.016), _m["iron"], turned)
	w.rod(g, pos + basis * Vector3(0.0, 0.06, 0.11), 0.30, 0.022, _m["brass"])
	w.box(g, pos + basis * Vector3(0.0, 0.21, 0.11), Vector3(0.16, 0.05, 0.05), _m["iron"], turned)
	w.box(g, pos + basis * Vector3(0.18, 0.34, 0.072), Vector3(0.06, 0.06, 0.02),
			_glow_mat(w, "red", LAMP_COLORS["red"]), turned)
	# the conduit up the wall
	w.rod(g, pos + Vector3(0.0, 1.05, 0.0), 1.24, 0.035, _m["iron"])


# ---- doors and item visuals -------------------------------------------------------------------------------------------

func _build_fittings(w: Node3D) -> void:
	for spec: Dictionary in doors():
		var d: CampaignDoor = w.make_door(str(spec["room"]), spec)
		d.set_meta(&"initial", float(spec.get("initial", 0.0)))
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
	m.radial_segments = 10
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
		_merged(leaf, plate, w.mats["steel"], "Plate")
		_merged(leaf, trim, w.mats["iron"], "Trim")
		d.add_leaf(leaf, Transform3D(Basis(), Vector3(side * half * 1.03, 0.0, 0.0)))
		var sb := d.add_blocker(Vector3(cx, height * 0.5, 0.0), Vector3(half - 0.01, height, 0.12), "metal")
		sb.set_meta(&"leaf_blocker", true)
	d.pass_at = 0.9


func _model(w: Node3D, key: String) -> Node3D:
	if not w.glbs.has(key):
		return null
	return (w.glbs[key] as PackedScene).instantiate() as Node3D


## Hangs one model in an item's holder at `xf`; false when the model is missing.
func _show_model(w: Node3D, holder: Node3D, key: String, xf: Transform3D) -> bool:
	var inst := _model(w, key)
	if inst == null:
		return false
	inst.transform = xf
	holder.add_child(inst)
	w.compact(inst)
	return true


func _item_visual(w: Node3D, it: CampaignInteractable) -> void:
	var holder := Node3D.new()
	holder.set_meta("no_batch", true)
	it.add_child(holder)
	var shown := false
	var keep := false
	match it.item_id:
		"c4_i_ammo_lobby", "c4_i_shells", "c4_i_ammo_gallery", "c4_i_ammo_shaft", "c4_i_shells_shaft":
			shown = _show_model(w, holder, "ammo_box", _at(Vector3(0.0, -0.12, 0.0), Vector3(0.0, 0.35, 0.0)))
		"c4_i_flamer":
			# laid on its side on the rack top
			shown = _show_model(w, holder, "weapon_flamethrower",
					Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-0.055, 0.08, 0.19)))
		"c4_i_molotov":
			for i in 3:
				var at := Vector3(-0.15 + 0.15 * float(i), -0.01, 0.05 * float(i % 2))
				shown = _show_model(w, holder, "weapon_grenade_molotov", _at(at, Vector3(0.0, 1.1 * float(i), 0.0))) or shown
		"c4_i_machete":
			shown = _show_model(w, holder, "weapon_melee_machete",
					Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.14, -0.049, 0.0)))
		"c4_i_shock_shaft":
			for i2 in 2:
				var at2 := Vector3(-0.07 + 0.14 * float(i2), -0.048, 0.03 * float(i2))
				shown = _show_model(w, holder, "weapon_grenade_shock", _at(at2, Vector3(0.0, 0.9 * float(i2), 0.0))) or shown
		"c4_i_fuel":
			# a pressurised fuel bottle standing on the crate (top 0.35, item 0.50)
			var body: Array = [
				[_cm(0.095, 0.24), _at(Vector3(0.0, -0.03, 0.0))],
				[_cm(0.065, 0.04), _at(Vector3(0.0, 0.11, 0.0))],
			]
			var fittings: Array = [
				[_cm(0.022, 0.05), _at(Vector3(0.0, 0.155, 0.0))],
				[_bm(Vector3(0.09, 0.016, 0.016)), _at(Vector3(0.0, 0.175, 0.0))],
				[_cm(0.099, 0.018), _at(Vector3(0.0, -0.11, 0.0))],
				[_cm(0.099, 0.018), _at(Vector3(0.0, 0.05, 0.0))],
			]
			_merged(holder, body, _m["red"], "Bottle")
			_merged(holder, fittings, _m["brass"], "Fittings")
			shown = true
		"c4_i_log_incinerator":
			if it.hero != null:
				pass # the hero recorder stands there already (_build_incinerator)
			else:
				_crew_deck(w, holder)
				shown = true
				keep = true
	if shown:
		it.visual = holder
		it.hide_when_spent = not keep
	else:
		it.remove_child(holder)
		holder.free()


## The stand-in for the crew's reel recorder on the table (top 0.55, item 0.68).
func _crew_deck(w: Node3D, holder: Node3D) -> void:
	var deck: Array = [[_bm(Vector3(0.32, 0.09, 0.24)), _at(Vector3(0.0, -0.085, 0.0))]]
	var reels: Array = [
		[_cm(0.062, 0.016), _at(Vector3(-0.075, -0.032, -0.02))],
		[_cm(0.062, 0.016), _at(Vector3(0.075, -0.032, -0.02))],
		[_cm(0.012, 0.03), _at(Vector3(-0.075, -0.027, -0.02))],
		[_cm(0.012, 0.03), _at(Vector3(0.075, -0.027, -0.02))],
		[_bm(Vector3(0.20, 0.014, 0.035)), _at(Vector3(0.0, -0.034, 0.085))],
	]
	_merged(holder, deck, _m["steel"], "Deck")
	_merged(holder, reels, _m["brass"], "Reels")
	var pilot := MeshInstance3D.new()
	pilot.mesh = _bm(Vector3(0.016, 0.012, 0.016))
	pilot.material_override = _glow_mat(w, "red", LAMP_COLORS["red"])
	pilot.position = Vector3(0.135, -0.035, 0.085)
	holder.add_child(pilot)
