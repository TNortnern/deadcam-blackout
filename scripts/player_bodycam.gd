extends CharacterBody3D
class_name PlayerBodycam

const WEAPONS := [
	{
		"name": "G17 TACTICAL",
		"key": "1",
		"glb": "res://assets/models/weapon_pistol.glb",
		"audio": "res://assets/audio/gun_pistol.wav",
		"audio_b": "res://assets/audio/gun_pistol_b.wav",
		"mag_size": 15,
		"reserve_max": 90,
		"damage": 38.0,
		"fire_rate": 0.18,
		"auto": false,
		"pellets": 1,
		"spread": 0.012,
		"recoil_pitch": 0.055,
		"recoil_kick": 0.045,
		"flash_scale": 0.72,
		"hip_pos": Vector3(0.077, -0.180, -0.221),
		"hip_rot": Vector3(-0.13, 0.06, -0.062),
		"ads_pos": Vector3(0.0, -0.095, -0.26),
		"ads_rot": Vector3(0.0, 0.0, 0.0),
		"muzzle": Vector3(0.0, 0.05, -0.28),
		"ejection": Vector3(0.025, 0.055, -0.08),
		"has_holo": false,
		"holo_pos": Vector3(0.0, 0.072, -0.12),
	},
	{
		"name": "M16A2 REFLEX",
		"key": "2",
		"glb": "res://assets/models/weapon_rifle.glb",
		"audio": "res://assets/audio/gun_rifle.wav",
		"audio_b": "res://assets/audio/gun_rifle_b.wav",
		"mag_size": 30,
		"reserve_max": 180,
		"damage": 34.0,
		"fire_rate": 0.095,
		"auto": true,
		"pellets": 1,
		"spread": 0.010,
		"recoil_pitch": 0.038,
		"recoil_kick": 0.032,
		"flash_scale": 1.0,
		"hip_pos": Vector3(0.116, -0.229, -0.249),
		"hip_rot": Vector3(0.02, 0.11, -0.05),
		"ads_pos": Vector3(0.0, -0.091, -0.273),
		"ads_rot": Vector3(0.0, 0.0, 0.0),
		"muzzle": Vector3(0.0, 0.03, -0.62),
		"ejection": Vector3(0.055, 0.045, -0.06),
		"has_holo": true,
		"holo_pos": Vector3(0.0, 0.091, -0.096),
	},
	{
		"name": "M870 BREACHER",
		"key": "3",
		"glb": "res://assets/models/weapon_shotgun.glb",
		"audio": "res://assets/audio/gun_shotgun.wav",
		"audio_b": "res://assets/audio/gun_shotgun_b.wav",
		"mag_size": 8,
		"reserve_max": 48,
		"damage": 24.0,
		"fire_rate": 0.72,
		"auto": false,
		"pellets": 7,
		"spread": 0.055,
		"recoil_pitch": 0.11,
		"recoil_kick": 0.085,
		"flash_scale": 1.35,
		"hip_pos": Vector3(0.112, -0.205, -0.245),
		"hip_rot": Vector3(0.02, 0.10, -0.05),
		"ads_pos": Vector3(0.0, -0.036, -0.270),
		"ads_rot": Vector3(0.0, 0.0, 0.0),
		"muzzle": Vector3(0.0, 0.015, -0.695),
		"ejection": Vector3(0.024, 0.014, -0.150),
		"has_holo": false,
		"holo_pos": Vector3(0.0, 0.048, -0.12),
	},
	{
		"name": "COMBAT KNIFE",
		"key": "V",
		"glb": "",
		"audio": "res://assets/audio/melee_swing.wav",
		"is_melee": true,
		"mag_size": 1,
		"reserve_max": 0,
		"damage": 55.0,
		"fire_rate": 0.44,
		"auto": false,
		"pellets": 1,
		"spread": 0.0,
		"recoil_pitch": 0.02,
		"recoil_kick": 0.02,
		"flash_scale": 0.0,
		"hip_pos": Vector3(0.24, -0.155, -0.29),
		"hip_rot": Vector3(-0.04, -0.14, 0.10),
		"ads_pos": Vector3(0.20, -0.145, -0.27),
		"ads_rot": Vector3(-0.02, -0.10, 0.12),
		"muzzle": Vector3(0.0, 0.0, -0.35),
		"ejection": Vector3.ZERO,
		"has_holo": false,
		"holo_pos": Vector3.ZERO,
	},
	{
		"name": "COMPOUND BOW",
		"key": "4",
		"glb": "res://assets/models/weapon_bow.glb",
		"arm_src": 1,
		"audio": "res://assets/audio/bow_release.wav",
		"is_bow": true,
		"is_special": true,
		"mag_size": 1,
		"reserve_max": 24,
		"damage": 165.0,
		"fire_rate": 0.38,
		"auto": false,
		"pellets": 1,
		"spread": 0.002,
		"recoil_pitch": 0.024,
		"recoil_kick": 0.020,
		"flash_scale": 0.0,
		"ads_fov": 72.0,
		"hip_pos": Vector3(0.30, -0.140, -0.50),
		"hip_rot": Vector3(0.02, 0.05, 0.48),
		"ads_pos": Vector3(0.044, -0.068, -0.44),
		"ads_rot": Vector3(0.0, 0.0, 0.20),
		"muzzle": Vector3(0.0, 0.03, -0.45),
		"ejection": Vector3.ZERO,
		"has_holo": false,
		"holo_pos": Vector3.ZERO,
	},
	{
		"name": "MP5A3 9MM",
		"key": "6",
		"glb": "res://assets/models/weapon_mp5.glb",
		"arm_src": 1,
		"audio": "res://assets/audio/gun_pistol.wav",
		"audio_b": "res://assets/audio/gun_pistol_b.wav",
		"mag_size": 30,
		"reserve_max": 180,
		"damage": 24.0,
		"fire_rate": 0.068,
		"auto": true,
		"pellets": 1,
		"spread": 0.014,
		"recoil_pitch": 0.022,
		"recoil_kick": 0.020,
		"flash_scale": 0.78,
		"hip_pos": Vector3(0.125, -0.175, -0.30),
		"hip_rot": Vector3(0.02, 0.09, -0.05),
		"ads_pos": Vector3(0.0, -0.020, -0.22),
		"ads_rot": Vector3(0.0, 0.0, 0.0),
		"muzzle": Vector3(0.0, 0.016, -0.40),
		"ejection": Vector3(0.036, 0.032, -0.09),
		"has_holo": false,
		"holo_pos": Vector3(0.0, 0.036, -0.10),
	},
	{
		"name": ".44 MAGNUM",
		"key": "7",
		"glb": "res://assets/models/weapon_magnum.glb",
		"arm_src": 0,
		"audio": "res://assets/audio/gun_magnum.wav",
		"audio_b": "res://assets/audio/gun_magnum_b.wav",
		"mag_size": 6,
		"reserve_max": 42,
		"damage": 115.0,
		"fire_rate": 0.42,
		"auto": false,
		"pellets": 1,
		"spread": 0.009,
		"recoil_pitch": 0.135,
		"recoil_kick": 0.075,
		"flash_scale": 1.25,
		"hip_pos": Vector3(0.105, -0.160, -0.28),
		"hip_rot": Vector3(-0.04, 0.06, -0.05),
		"ads_pos": Vector3(0.0, -0.072, -0.26),
		"ads_rot": Vector3(0.0, 0.0, 0.0),
		"muzzle": Vector3(0.0, 0.042, -0.38),
		"ejection": Vector3.ZERO,
		"has_holo": false,
		"holo_pos": Vector3(0.0, 0.075, -0.14),
	},
	{
		"name": "SPRINGFIELD M1903",
		"key": "4",
		"glb": "res://assets/models/weapon_springfield.glb",
		"arm_src": 1,
		"audio": "res://assets/audio/gun_hunting.wav",
		"audio_b": "res://assets/audio/gun_hunting_b.wav",
		"mag_size": 5,
		"reserve_max": 35,
		"damage": 175.0,
		"fire_rate": 1.05,
		"auto": false,
		"pellets": 1,
		"spread": 0.002,
		"recoil_pitch": 0.120,
		"recoil_kick": 0.080,
		"flash_scale": 1.30,
		"ads_fov": 26.0,
		"hip_pos": Vector3(0.132, -0.185, -0.32),
		"hip_rot": Vector3(0.02, 0.08, -0.04),
		"ads_pos": Vector3(0.0, -0.088, -0.032),
		"ads_rot": Vector3(0.0, 0.0, 0.042),
		"muzzle": Vector3(0.0, 0.030, -0.82),
		"ejection": Vector3(0.040, 0.036, -0.10),
		"has_holo": false,
		"holo_pos": Vector3.ZERO,
	},
	{
		"name": "AK-74M",
		"key": "8",
		"glb": "res://assets/models/weapon_ak74.glb",
		"arm_src": 1,
		"audio": "res://assets/audio/gun_ak74.wav",
		"audio_b": "res://assets/audio/gun_ak74_b.wav",
		"mag_size": 30,
		"reserve_max": 180,
		"damage": 38.0,
		"fire_rate": 0.102,
		"auto": true,
		"pellets": 1,
		"spread": 0.013,
		"recoil_pitch": 0.044,
		"recoil_kick": 0.036,
		"flash_scale": 1.08,
		"hip_pos": Vector3(0.122, -0.188, -0.29),
		"hip_rot": Vector3(0.02, 0.10, -0.05),
		"ads_pos": Vector3(0.0, -0.068, -0.26),
		"ads_rot": Vector3(0.0, 0.0, 0.0),
		"muzzle": Vector3(0.0, 0.024, -0.74),
		"ejection": Vector3(0.042, 0.034, -0.14),
		"has_holo": false,
		"holo_pos": Vector3(0.0, 0.082, -0.12),
	},
	{
		"name": "BENELLI M4",
		"key": "9",
		"glb": "res://assets/models/weapon_benelli.glb",
		"arm_src": 1,
		"audio": "res://assets/audio/gun_benelli.wav",
		"audio_b": "res://assets/audio/gun_benelli_b.wav",
		"mag_size": 7,
		"reserve_max": 42,
		"damage": 22.0,
		"fire_rate": 0.28,
		"auto": false,
		"pellets": 7,
		"spread": 0.052,
		"recoil_pitch": 0.095,
		"recoil_kick": 0.072,
		"flash_scale": 1.25,
		"hip_pos": Vector3(0.120, -0.185, -0.29),
		"hip_rot": Vector3(0.02, 0.09, -0.05),
		"ads_pos": Vector3(0.0, -0.064, -0.25),
		"ads_rot": Vector3(0.0, 0.0, 0.0),
		"muzzle": Vector3(0.0, 0.032, -0.72),
		"ejection": Vector3(0.040, 0.028, -0.14),
		"has_holo": false,
		"holo_pos": Vector3(0.0, 0.076, -0.12),
	},
	{
		"name": "M249 SAW",
		"key": "0",
		"glb": "res://assets/models/weapon_m249.glb",
		"arm_src": 1,
		"audio": "res://assets/audio/gun_m249.wav",
		"audio_b": "res://assets/audio/gun_m249_b.wav",
		"mag_size": 100,
		"reserve_max": 300,
		"damage": 30.0,
		"fire_rate": 0.082,
		"auto": true,
		"pellets": 1,
		"spread": 0.018,
		"recoil_pitch": 0.036,
		"recoil_kick": 0.030,
		"flash_scale": 1.15,
		"hip_pos": Vector3(0.135, -0.205, -0.32),
		"hip_rot": Vector3(0.02, 0.08, -0.04),
		"ads_pos": Vector3(0.0, -0.105, -0.25),
		"ads_rot": Vector3(0.0, 0.0, 0.0),
		"muzzle": Vector3(0.0, 0.034, -0.78),
		"ejection": Vector3(0.048, 0.026, -0.16),
		"has_holo": false,
		"holo_pos": Vector3(0.0, 0.104, -0.09),
	},
	{
		"name": "SAWED-OFF DB 12GA",
		"key": "1",
		"glb": "res://assets/models/weapon_sawed_off.glb",
		"arm_src": 1,
		"audio": "res://assets/audio/gun_shotgun.wav",
		"audio_b": "res://assets/audio/gun_shotgun_b.wav",
		"mag_size": 2,
		"reserve_max": 32,
		"damage": 22.0,
		"fire_rate": 0.28,
		"auto": false,
		"pellets": 12,
		"spread": 0.095,
		"recoil_pitch": 0.165,
		"recoil_kick": 0.105,
		"flash_scale": 1.65,
		"hip_pos": Vector3(0.115, -0.165, -0.27),
		"hip_rot": Vector3(0.01, 0.07, -0.04),
		"ads_pos": Vector3(0.0, -0.062, -0.22),
		"ads_rot": Vector3(0.0, 0.0, 0.0),
		"muzzle": Vector3(0.0, 0.022, -0.40),
		"ejection": Vector3(0.0, 0.020, -0.06),
		"has_holo": false,
		"holo_pos": Vector3(0.0, 0.062, -0.10),
	},
	{
		"name": "FAMAS F1 5.56",
		"key": "2",
		"glb": "res://assets/models/weapon_famas.glb",
		"arm_src": 1,
		"audio": "res://assets/audio/gun_rifle.wav",
		"audio_b": "res://assets/audio/gun_rifle_b.wav",
		"mag_size": 30,
		"reserve_max": 180,
		"damage": 34.0,
		"fire_rate": 0.24,
		"burst_count": 3,
		"burst_interval": 0.058,
		"auto": false,
		"pellets": 1,
		"spread": 0.008,
		"recoil_pitch": 0.024,
		"recoil_kick": 0.024,
		"flash_scale": 0.92,
		"hip_pos": Vector3(0.125, -0.175, -0.29),
		"hip_rot": Vector3(0.02, 0.08, -0.04),
		"ads_pos": Vector3(0.0, -0.106, -0.22),
		"ads_rot": Vector3(0.0, 0.0, 0.0),
		"muzzle": Vector3(0.0, 0.018, -0.48),
		"ejection": Vector3(0.036, 0.025, -0.14),
		"has_holo": false,
		"holo_pos": Vector3(0.0, 0.091, -0.12),
	},
	{
		"name": "M1 GARAND .30-06",
		"key": "3",
		"glb": "res://assets/models/weapon_garand.glb",
		"arm_src": 1,
		"audio": "res://assets/audio/gun_hunting.wav",
		"audio_b": "res://assets/audio/gun_hunting_b.wav",
		"mag_size": 8,
		"reserve_max": 64,
		"damage": 88.0,
		"fire_rate": 0.22,
		"auto": false,
		"pellets": 1,
		"spread": 0.006,
		"recoil_pitch": 0.068,
		"recoil_kick": 0.056,
		"flash_scale": 1.15,
		"hip_pos": Vector3(0.120, -0.180, -0.29),
		"hip_rot": Vector3(0.02, 0.08, -0.04),
		"ads_pos": Vector3(0.0, -0.056, -0.22),
		"ads_rot": Vector3(0.0, 0.0, 0.0),
		"muzzle": Vector3(0.0, 0.018, -0.72),
		"ejection": Vector3(0.032, 0.032, -0.08),
		"has_holo": false,
		"holo_pos": Vector3(0.0, 0.072, -0.12),
	},
	{
		"name": "KAR98K MAUSER",
		"key": "3",
		"glb": "res://assets/models/weapon_kar98k.glb",
		"arm_src": 1,
		"audio": "res://assets/audio/gun_hunting.wav",
		"audio_b": "res://assets/audio/gun_hunting_b.wav",
		"mag_size": 5,
		"reserve_max": 40,
		"damage": 195.0,
		"fire_rate": 0.96,
		"auto": false,
		"pellets": 1,
		"spread": 0.003,
		"recoil_pitch": 0.115,
		"recoil_kick": 0.082,
		"flash_scale": 1.25,
		"ads_fov": 52.0,
		"hip_pos": Vector3(0.122, -0.182, -0.29),
		"hip_rot": Vector3(0.02, 0.08, -0.04),
		"ads_pos": Vector3(0.0, -0.056, -0.22),
		"ads_rot": Vector3(0.0, 0.0, 0.0),
		"muzzle": Vector3(0.0, 0.016, -0.74),
		"ejection": Vector3(0.036, 0.026, -0.08),
		"has_holo": false,
		"holo_pos": Vector3(0.0, 0.072, -0.12),
	},
	{
		"name": "HEAVY CROSSBOW",
		"key": "3",
		"glb": "res://assets/models/weapon_crossbow.glb",
		"arm_src": 1,
		"audio": "res://assets/audio/bow_release.wav",
		"is_crossbow": true,
		"mag_size": 1,
		"reserve_max": 24,
		"damage": 188.0,
		"fire_rate": 0.42,
		"auto": false,
		"pellets": 1,
		"spread": 0.002,
		"recoil_pitch": 0.032,
		"recoil_kick": 0.028,
		"flash_scale": 0.0,
		"ads_fov": 64.0,
		"hip_pos": Vector3(0.125, -0.185, -0.32),
		"hip_rot": Vector3(0.01, 0.06, -0.03),
		"ads_pos": Vector3(0.0, -0.072, -0.26),
		"ads_rot": Vector3(0.0, 0.0, 0.0),
		"muzzle": Vector3(0.0, 0.020, -0.52),
		"ejection": Vector3.ZERO,
		"has_holo": false,
		"holo_pos": Vector3(0.0, 0.019, -0.11),
	},
	{
		"name": "M2 FLAMETHROWER",
		"key": "4",
		"glb": "res://assets/models/weapon_flamethrower.glb",
		"arm_src": 1,
		"audio": "res://assets/audio/flamethrower_jet.wav",
		"is_special": true,
		"is_flamethrower": true,
		"no_ammo_refill": true,
		"mag_size": 90,
		"reserve_max": 0,
		"damage": 16.0,
		"fire_rate": 0.075,
		"auto": true,
		"pellets": 1,
		"spread": 0.055,
		"recoil_pitch": 0.008,
		"recoil_kick": 0.010,
		"flash_scale": 0.65,
		"hip_pos": Vector3(0.140, -0.205, -0.30),
		"hip_rot": Vector3(0.01, 0.06, -0.03),
		"ads_pos": Vector3(0.060, -0.135, -0.26),
		"ads_rot": Vector3(0.0, 0.03, 0.0),
		"muzzle": Vector3(0.0, 0.028, -0.68),
		"ejection": Vector3.ZERO,
		"has_holo": false,
		"holo_pos": Vector3.ZERO,
	},
	{
		"name": "RPG-7 LAUNCHER",
		"key": "4",
		"glb": "res://assets/models/weapon_rpg7.glb",
		"arm_src": 1,
		"audio": "res://assets/audio/gun_shotgun.wav",
		"is_special": true,
		"is_rpg": true,
		"no_ammo_refill": true,
		"mag_size": 1,
		"reserve_max": 4,
		"damage": 420.0,
		"fire_rate": 0.85,
		"auto": false,
		"pellets": 1,
		"spread": 0.004,
		"recoil_pitch": 0.185,
		"recoil_kick": 0.140,
		"flash_scale": 1.85,
		"ads_fov": 68.0,
		"hip_pos": Vector3(0.145, -0.185, -0.14),
		"hip_rot": Vector3(0.01, 0.05, -0.02),
		"ads_pos": Vector3(0.026, -0.094, -0.14),
		"ads_rot": Vector3(0.0, 0.0, 0.0),
		"muzzle": Vector3(0.0, 0.040, -0.78),
		"ejection": Vector3.ZERO,
		"has_holo": false,
		"holo_pos": Vector3.ZERO,
	}
]

# Per-weapon melee identity. "class" drives impact audio and gore: blades and axes sever, blunt weapons break poise and
# knock down. "cleave" is how many bodies one swing can pass through, "weight" scales hit-stop and camera heft, "heavy" is the
# charged RMB move and "charge" the seconds of hold needed for full power.
const MELEE_CATALOG := {
	"knife": {"name": "COMBAT KNIFE", "class": "blade", "damage": 55.0, "reach": 2.15, "dur": 0.38, "poise": 35.0, "kb": 3.6,
		"cleave": 1, "weight": 0.6, "sever": 0.8, "heavy": "lunge", "heavy_mult": 2.1, "charge": 0.30, "backstab": 2.0,
		"trait": "FAST · 2x BACKSTAB · LUNGE STAB"},
	"fire_axe": {"name": "FIRE AXE", "class": "axe", "damage": 94.0, "reach": 2.48, "dur": 0.60, "poise": 72.0, "kb": 6.4,
		"cleave": 2, "weight": 1.3, "sever": 1.7, "heavy": "overhead", "heavy_mult": 1.9, "charge": 0.55, "knockdown": true,
		"trait": "SEVERS LIMBS · OVERHEAD CLEAVE"},
	"machete": {"name": "TACTICAL MACHETE", "class": "blade", "damage": 78.0, "reach": 2.34, "dur": 0.46, "poise": 48.0, "kb": 5.0,
		"cleave": 3, "weight": 0.85, "sever": 1.4, "heavy": "sweep", "heavy_mult": 1.5, "charge": 0.40,
		"trait": "CLEAVES 3 · WIDE SWEEP"},
	"bat": {"name": "BASEBALL BAT", "class": "blunt", "damage": 76.0, "reach": 2.42, "dur": 0.52, "poise": 78.0, "kb": 7.6,
		"cleave": 2, "weight": 1.05, "sever": 0.0, "heavy": "homerun", "heavy_mult": 1.6, "charge": 0.50, "knockdown": true,
		"trait": "STAGGERS · KNOCKDOWN SWING"},
	"bat_spiked": {"name": "SPIKED BASEBALL BAT", "class": "blunt", "damage": 108.0, "reach": 2.46, "dur": 0.54, "poise": 88.0, "kb": 8.2,
		"cleave": 2, "weight": 1.15, "sever": 0.6, "heavy": "homerun", "heavy_mult": 1.6, "charge": 0.50, "knockdown": true,
		"bleed_dps": 24.0, "bleed_dur": 4.5, "trait": "BLEED · KNOCKDOWN SWING"},
	"crowbar": {"name": "STEEL CROWBAR", "class": "bar", "damage": 84.0, "reach": 2.30, "dur": 0.46, "poise": 68.0, "kb": 6.0,
		"cleave": 2, "weight": 1.0, "sever": 0.4, "heavy": "overhead", "heavy_mult": 1.7, "charge": 0.45, "armor_pierce": 1.45,
		"armor_break": true, "trait": "ARMOR PIERCE · BREAKS PLATES"},
}

# Viewmodel swing poses as offsets from the weapon's hip pose: "w" is the wound-up pose, "t" the follow-through.
# "arc" tells the swept hit test which way the edge travels: yaw sweep (+1 = right-to-left), pitch sweep, or a thrust.
const MELEE_MOVES := {
	# The viewmodel is one rigid forearm entering from the bottom-right of frame. Swings therefore read through hand
	# travel across the view plus a modest roll (about -0.95..+0.66 rad); larger roll or yaw swings the elbow into shot.
	"slash_rl": {"wp": Vector3(0.05, 0.09, 0.06), "wr": Vector3(0.30, -0.28, -0.55), "tp": Vector3(-0.30, -0.14, -0.16), "tr": Vector3(-0.45, -0.15, 0.62), "arc": "yaw", "sign": 1.0, "span": 46.0},
	# Backhand wind-up: the hand cocks across to the left shoulder a little lower and further out, with less roll, so the
	# forearm angles up out of the bottom-right instead of lying flat across half the frame
	"slash_lr": {"wp": Vector3(-0.24, -0.03, -0.03), "wr": Vector3(0.08, 0.22, 0.62), "tp": Vector3(0.05, -0.07, -0.14), "tr": Vector3(-0.38, -0.32, -0.95), "arc": "yaw", "sign": -1.0, "span": 46.0},
	"stab": {"wp": Vector3(0.02, -0.02, 0.14), "wr": Vector3(-0.22, -0.05, -0.10), "tp": Vector3(-0.14, 0.03, -0.30), "tr": Vector3(0.05, -0.28, 0.42), "arc": "thrust", "sign": 1.0, "span": 10.0},
	# Lunge (knife heavy): chambered low at the hip with the point laid forward (the held charge pose draws this too),
	# not drawn up against the lens
	"lunge": {"wp": Vector3(0.05, -0.06, 0.11), "wr": Vector3(-0.30, -0.10, -0.20), "tp": Vector3(-0.18, 0.03, -0.36), "tr": Vector3(0.05, -0.30, 0.50), "arc": "thrust", "sign": 1.0, "span": 12.0},
	"overhead": {"wp": Vector3(-0.02, 0.15, 0.10), "wr": Vector3(0.50, -0.10, -0.25), "tp": Vector3(-0.24, -0.16, -0.20), "tr": Vector3(-0.42, -0.10, 0.55), "arc": "pitch", "sign": 1.0, "span": 52.0},
	"sweep": {"wp": Vector3(0.10, 0.02, 0.06), "wr": Vector3(0.10, -0.25, -0.95), "tp": Vector3(-0.40, -0.12, -0.16), "tr": Vector3(-0.30, -0.15, 0.62), "arc": "yaw", "sign": 1.0, "span": 78.0},
	"homerun": {"wp": Vector3(0.10, 0.06, 0.08), "wr": Vector3(0.20, -0.30, -0.85), "tp": Vector3(-0.40, -0.10, -0.18), "tr": Vector3(-0.25, -0.18, 0.66), "arc": "yaw", "sign": 1.0, "span": 70.0},
	"shove": {"wp": Vector3(-0.04, 0.00, 0.10), "wr": Vector3(0.10, 0.20, 0.40), "tp": Vector3(-0.17, -0.04, -0.30), "tr": Vector3(-0.20, -0.15, 0.55), "arc": "thrust", "sign": 1.0, "span": 50.0},
	# Boot kick / dropkick / stomp: the weapon hand braces back and low while the leg (off-screen) does the work
	"kick": {"wp": Vector3(0.04, 0.03, 0.06), "wr": Vector3(0.16, -0.10, -0.22), "tp": Vector3(0.07, -0.07, 0.09), "tr": Vector3(-0.22, -0.12, -0.30), "arc": "thrust", "sign": 1.0, "span": 56.0},
	"stomp": {"wp": Vector3(0.03, 0.06, 0.04), "wr": Vector3(0.22, -0.08, -0.18), "tp": Vector3(0.05, 0.05, 0.10), "tr": Vector3(0.30, -0.10, -0.26), "arc": "thrust", "sign": 1.0, "span": 20.0},
	"bash_pistol": {"wp": Vector3(0.08, 0.06, 0.05), "wr": Vector3(0.24, -0.35, -0.40), "tp": Vector3(-0.18, -0.04, -0.16), "tr": Vector3(-0.48, 0.85, 0.78), "arc": "yaw", "sign": 1.0, "span": 30.0},
	"bash_rifle": {"wp": Vector3(-0.04, -0.03, 0.09), "wr": Vector3(-0.18, 0.45, 0.52), "tp": Vector3(0.03, 0.04, -0.22), "tr": Vector3(0.26, -0.55, 0.32), "arc": "thrust", "sign": 1.0, "span": 24.0},
}

var head: Node3D
var camera_mount: Node3D
var camera: Camera3D
var _floor_card_pool: Node3D = null
var _optic_built: bool = false
var _melee_holder: Node3D = null
var _melee_blood_seq: int = 0
var cam_attrs: CameraAttributesPractical
var weapon_clearance: Node3D
var weapon_pivot: Node3D
var weapon_rig_holder: Node3D
var holo_quad: MeshInstance3D
var optic_hood: Node3D
var _optic_clamp: Node3D = null
var _optic_riser: Node3D = null # M16A2 carry-handle mount under the RMR clamp (optic_reflex_rmr.glb CarryRiser)
var _optic_rest_pos: Vector3 = Vector3(0.0, 0.072, -0.12)
var vm_rim: OmniLight3D
# REAL BODYCAM viewmodel fill (layer 2 only): the weapon light's own spill / back-scatter raking the gun, arms, sights,
# melee tools and grenade hands from beside the lens, so they never sit at pure black in an unlit room
var vm_fill: SpotLight3D
var vm_warm: OmniLight3D # desktop only: faint warm counter-fill from low right (the cool rim sits high left)
var _vm_bounce_k: float = 0.0 # 0..1 close-wall bounce reaching the viewmodel (from the beam hit distance)
var _vm_bounce_col: Color = Color(0.92, 0.88, 0.82)
var flashlight: SpotLight3D
var flashlight_spill: SpotLight3D
var flashlight_bounce: OmniLight3D
var flashlight_cone: MeshInstance3D
var dust_motes: GPUParticles3D
var muzzle_light: OmniLight3D
var muzzle_vm_light: OmniLight3D
var _is_compat_renderer: bool = false
var _fx_flash_light: OmniLight3D
# Compatibility / WebGL2: the frag detonation's room flash. A wide downward SPOT hung over the blast (always visible at
# zero energy): the pooled omni above is one of 11+ omnis in reach in the lobby and the 8-omni-per-mesh cap dropped it,
# so a frag barely lit the hall there.
var _fx_flash_spot: SpotLight3D = null
var _fx_flash_spot_peak: float = 0.0
var _fx_flash_age: float = 0.0
var _fx_flash_dur: float = 0.0
var _fx_flash_peak: float = 0.0
# Compatibility / WebGL2 only: ONE persistent pooled firelight that rides the nearest burning pool / wall fire for its
# whole life (crossfaded between fires, never borrowed by blast flashes or the flamethrower stream)
var _pool_fire_light: SpotLight3D
var _pool_fire_e: float = 0.0
var _pool_fire_src: Vector3 = Vector3.INF # hazard position the pooled firelight is riding
# WebGL2 only: permanent zero-visual-impact frustum guard lights attached to camera so every visible surface stays in
# ONE canonical (OMNI + SPOT) shader permutation across all rooms & flashlight states (eliminates mid-play shader stalls!)
var _web_guard_spot: SpotLight3D = null
var _web_guard_omni: OmniLight3D = null
static var _shock_dome_mesh: SphereMesh = null
var muzzle_flash_rig: Node3D
var _flash_mats: Array[ShaderMaterial] = []
var muzzle_smoke: GPUParticles3D
var _heat_wisps: Array[GPUParticles3D] = []
var _heat_wisp_index := 0
var interact_ray: RayCast3D

var sfx_gun: AudioStreamPlayer
var _sfx_gun_pool: Array[AudioStreamPlayer] = []
var _sfx_gun_pool_idx: int = 0
var sfx_misc: AudioStreamPlayer
var sfx_reload: AudioStreamPlayer
var _sfx_reload_pool: Array[AudioStreamPlayer] = []
var _sfx_reload_pool_idx: int = 0
var sfx_step: AudioStreamPlayer
var sfx_hit: AudioStreamPlayer
var sfx_hit_tick: AudioStreamPlayer
var sfx_casing: AudioStreamPlayer
var sfx_hurt: AudioStreamPlayer
var sfx_slash: AudioStreamPlayer
var sfx_bow_draw: AudioStreamPlayer

var health: float = 100.0
var max_health: float = 100.0
var dead: bool = false
var flashlight_on: bool = true
var is_ads: bool = false
var is_crouching: bool = false
var is_sprinting: bool = false
var is_reloading: bool = false

# Multi-stage reload sequencer state (authoritative physics clock + timestamp-crossing events!)
var reload_elapsed: float = 0.0
var _reload_prev_t: float = 0.0
var reload_dur: float = 1.85
var reload_was_empty: bool = false
var reload_flags: int = 0
var reload_shell_timer: float = 0.0
var reload_shell_phase: int = 0 # 0=enter, 1=loop, 2=exit
var reload_cancel_req: bool = false
var _shotgun_fire_on_cancel: bool = false
var _shotgun_exit_arm_p: Vector3 = Vector3.ZERO
var _shotgun_exit_arm_r: Vector3 = Vector3.ZERO
var _magnum_spent_count: int = 0
var _sniper_pending_eject: bool = false
var _fire_buffer_timer: float = 0.0
var _base_head_roll: float = 0.0
var _last_near_focus: float = -1.0
var reload_pos_off: Vector3 = Vector3.ZERO
var reload_rot_off: Vector3 = Vector3.ZERO
var _rl_layer_p: Vector3 = Vector3.ZERO
var _rl_layer_r: Vector3 = Vector3.ZERO
# Reload choreography: crisp viewmodel tracking of the reload offsets and a spring-damped camera layer
const RL_CAM_W := 34.0
const RL_CAM_Z := 0.42
var _vm_rl_p: Vector3 = Vector3.ZERO
var _vm_rl_r: Vector3 = Vector3.ZERO
var _rl_cam_rot: Vector3 = Vector3.ZERO
var _rl_cam_vel: Vector3 = Vector3.ZERO
var _rl_fov_kick: float = 0.0
var _sfx_cod := {}

var fire_cd: float = 0.0
var muzzle_elapsed: float = 9.0
var muzzle_peak_e: float = 0.0
var muzzle_flash_timer: float = 0.0
var _muzzle_hold: bool = false # a shot was fired this tick: the next drawn frame shows the flash / light at full strength
var damage_flash: float = 0.0
var damage_invuln: float = 0.0
var ads_lockout: float = 0.0
var hit_glitch: float = 0.0
var hit_ca_boost: float = 0.0
var hit_dir_screen: Vector2 = Vector2.ZERO
var _ads_blend: float = 0.0
var _sprint_blend: float = 0.0
var _sprint_out_timer: float = 0.0
var _iris_wall_dim: float = 1.0
var _was_on_floor: bool = true
var _pre_land_vy: float = 0.0
var _land_dip: float = 0.0

const MAX_FIREARM_SLOTS := 3
const GRENADE_ORDER := ["frag", "molotov", "shock"]
const GRENADE_LABELS := {"frag": "FRAG", "molotov": "MOLOTOV", "shock": "SHOCK"}

var current_weapon: int = 0
# Dynamic pickup-order loadout cap: 3 firearms [1-3], 1 special [4], 1 active melee [5 / V], + throwables [G/Q]!
var firearm_slots: Array[int] = [0]
var special_slot: int = -1
var owned_melee: Array[String] = ["knife"]
var god_mode: bool = false
var unlocked_weapons: Array[bool] = [true, false, false, true, false, false, false, false, false, false, false, false, false, false, false, false, false, false]
var upgraded_weapons: Array[bool] = [false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false]
var weapon_chambered: Array[bool] = [true, true, true, true, true, true, true, true, true, true, true, true, true, true, true, true, true, true]
var ammo_in_mag: Array[int] = [15, 30, 8, 1, 1, 30, 6, 5, 30, 7, 100, 2, 30, 8, 5, 1, 60, 1]
var ammo_reserve: Array[int] = [90, 180, 48, 0, 24, 180, 42, 35, 180, 42, 300, 32, 180, 64, 40, 24, 0, 4]
var weapon_attachments: Dictionary = {} # weapon_idx -> {"optic": bool, "suppressor": bool, "ext_mag": bool}
var _burst_remaining: int = 0
var _burst_timer: float = 0.0
var _rockets: Array[Dictionary] = []
var _flame_jets: Array[Dictionary] = []
# WebGL2 / Compatibility flamethrower: recycled puff nodes on one shared quad (no per-puff node + mesh allocation)
var _flame_puff_pool: Array[MeshInstance3D] = []
static var _flame_puff_quad: QuadMesh = null
var _flame_ray_tick: int = 0
var _flame_embers: Array[Dictionary] = []
var _flame_pool_cd: float = 0.0
var _flame_firing_timer: float = 0.0
var _flame_emit_window: float = 0.0
var _flame_emit_accum: float = 0.0
var _flame_emit_w: Dictionary = {}
var _flame_hit_tick_cd: float = 0.0
var _flamer_pilot_node: MeshInstance3D = null
var _flamer_pilot_mat: ShaderMaterial = null
var sfx_flame_loop: AudioStreamPlayer = null
static var _fire_shader: Shader = null
static var _pool_quad := QuadMesh.new() # unit quad shared by floor flames and smoke; dimensions live on each instance
var _idle_floor_cards: Array = [[], [], [], []] # crossed core, inner billboards, middle, rim
var _floor_card_rng := RandomNumberGenerator.new()
static var _pool_floor := PlaneMesh.new() # 2 x 2 metres, scaled only on flat indoor floors
static var _char_shader: Shader = null
static var _smoke_wisp_tex: Texture2D = null
static var _smoke_puff_tex: Texture2D = null
static var _fire_plume_tex: Texture2D = null
static var _napalm_puff_tex: Texture2D = null
static var _ember_mat: StandardMaterial3D = null
static var _ember_mesh: QuadMesh = null
static var _sfx_flame_jet_loop: AudioStream = null
static var _sfx_fire_crackle_loop: AudioStream = null
var _flamer_flare: float = 0.0
# --- Combat satisfaction pass: flamethrower layers, soot pool, delayed blast foley, melee impact layers ---
var _flame_was_firing: bool = false
var sfx_flame_fx: AudioStreamPlayer = null # one-shot ignition whoomph / valve shutoff (never steals the roar loop)
var _flame_vib_p: Vector3 = Vector3.ZERO # high-frequency barrel tremor while spraying (post-filter viewmodel layer)
var _flame_vib_r: Vector3 = Vector3.ZERO
var _flame_tremor: float = 0.0
var _flame_light: OmniLight3D = null # desktop Forward+: warm flickering firelight that rides the stream
var _flame_light_owns_flash: bool = false # Compat / Web: the pooled _fx_flash_light is borrowed while spraying
var _flame_light_k: float = 0.0
var _flame_splash_cd: float = 0.0
var _flame_wall_fire_cd: float = 0.0
var _flame_soot_t: float = 0.0
# --- Continuous liquid-napalm stream: one persistent crossed-ribbon mesh rebuilt in place every frame ---
const RIB_N := 40 # spine points from the nozzle to the impact (denser toward the nozzle, where the jet flares fastest)
const RIB_U_POW := 1.35 # spine point i sits at u = (i / (RIB_N - 1)) ^ RIB_U_POW
const RIB_SWEEP := 16 # world-collision segments along the trajectory (independent of the render spine)
# Width of the jet s metres from the nozzle: w = lerp(RIB_W0, far_w * RIB_W1K, 1 - exp(-s / RIB_W_FALL)), a smooth
# flare with a finite slope at the nozzle. napalm_ribbon.gdshader evaluates the SAME curve per vertex (w_* uniforms)
# to interpolate its UVs perspective-correctly across each tapering quad.
const RIB_W0 := 0.15
const RIB_W1K := 1.14
const RIB_W_FALL := 3.0
const RIB_BLOOM := 0.72 # extra width where the stream piles up on a surface
const RIB_PLANES := 3 # longitudinal planes at 0 / 60 / 120 deg around the tangent (plane 0 faces the camera)
const RIB_HIST := 96 # emission history (nozzle pose per frame) so a sweeping stream whips like a real hose jet
const RIB_V0 := 15.5 # m/s muzzle velocity of the gelled fuel
const RIB_DRAG := 0.32 # 1/s
const RIB_GRAV := 4.5 # m/s^2 sag of the heavy fuel rope
const RIB_REACH := 11.5
const RIB_CARDS := 16 # camera-facing cross-section cards carrying the stream body when it is seen down its axis
var _rib_mi: MeshInstance3D = null
var _rib_cards_mi: MultiMeshInstance3D = null
var _rib_cards_mm: MultiMesh = null
var _rib_cards_mat: ShaderMaterial = null
var _rib_mesh: ArrayMesh = null
var _rib_mat: ShaderMaterial = null
var _rib_inplace := false
var _rib_pos := PackedVector3Array()
var _rib_spine := PackedVector3Array()
var _rib_width := PackedFloat32Array()
var _rib_hist_p := PackedVector3Array()
var _rib_hist_d := PackedVector3Array()
var _rib_hist_v := PackedVector3Array()
var _rib_hist_t := PackedFloat64Array()
var _rib_hist_head := -1
var _rib_hist_count := 0
var _rib_clock := 0.0
var _rib_fire_t := 0.0 # seconds the trigger has been held (the fuel front is still in flight early on)
var _rib_release_t := -1.0 # seconds since the trigger let go (< 0 while spraying)
var _rib_alpha := 0.0
var _rib_len := 0.0
var _rib_hit := false
var _rib_hit_pos := Vector3.ZERO
var _rib_hit_n := Vector3.UP
var _rib_soot_t := 0.0
var _rib_ember_t := 0.0
var _rib_u := PackedFloat32Array() # u of every spine point
var _rib_front_s := 0.0 # metres the fuel front has flown this pull
var _rib_tail_s := 0.0 # metres the detached tail has flown since release
var _rib_hit_s := RIB_REACH # trajectory length to the first world / body contact (RIB_REACH = none)
var _rib_hit_is_z := false
var _rib_bloom_k := 0.0 # 0..1 eased splash flare once the front has actually arrived
static var _napalm_ribbon_shader: Shader = null
static var _napalm_jet_tex: Texture2D = null
# Oily fire soot: ONE MultiMesh of camera-facing billows (18 on Web / Compat, 56 on desktop), recycled round-robin.
# Per-instance colour carries the fade and the firelight on the underside (shaders/soot_billow.gdshader).
var _soot_live: Array[Dictionary] = []
var _soot_next: int = 0
var _soot_mm: MultiMesh = null
var _soot_mmi: MultiMeshInstance3D = null
static var _soot_shader: Shader = null
static var _shimmer_shader: Shader = null
# Burnt-out fires leave their char decal behind for SCORCH_DUR seconds: glowing embers die down over the first half,
# thin smoulder wisps keep rising, then the mark fades (floor pools and clinging wall fire alike)
const SCORCH_DUR := 25.0
var _scorches: Array[Dictionary] = []
static var _sfx_flame_ignite: AudioStream = null
static var _sfx_flame_stop: AudioStream = null
static var _sfx_napalm_roar: AudioStream = null
static var _sfx_grenade_spoon: AudioStream = null
static var _sfx_frag_debris: AudioStream = null
static var _sfx_melee_blunt_heavy: AudioStream = null
static var _sfx_melee_blade_chop: AudioStream = null
var _delayed_sfx: Array[Dictionary] = [] # {"t", "st", "pos", "vol", "pitch", "unit", "max"}
var sfx_melee_layer: AudioStreamPlayer = null # third melee layer (bone snap / flesh tear on top of weapon + reaction)
var _melee_drag_timer: float = 0.0 # blade meat-drag: the swing crawls through tissue for 45-75 ms
var equipped_melee_id: String = "knife"
var _melee_timer: float = 0.0
var _melee_dur: float = 0.42
var _melee_hit_done: bool = false
var _quick_melee_active: bool = false
var _melee_is_heavy: bool = false
var _melee_is_gun_bash: bool = false
var _melee_combo_idx: int = 0
var _melee_combo_reset: float = 0.0
var _melee_hitstop_timer: float = 0.0
var _melee_nodes: Dictionary = {} # melee_id -> Node3D
var _melee_arm_left: Node3D = null # gloved left forearm for two-handed melee (see MELEE_LEFT_GRIP)
var _melee_arm_left_id: String = ""
var _rifle_arm_donor_rig: Node3D = null # Web Ch1 lightweight gloved-arms donor (fp_rifle_arms.glb) when M16A2 is still in pack_ch2_5
var _rifle_arm_donor_parts: Dictionary = {}
var _melee_move: String = "slash_rl"
var _melee_win0: float = 0.10 # seconds into the swing when the edge becomes live
var _melee_win1: float = 0.24 # seconds into the swing when the edge stops being live
var _melee_prev_u: float = 0.0
# Viewmodel swing layer (unfiltered, see _melee_swing_pose): current offsets and whether a swing drew last frame
var _vm_sw_p: Vector3 = Vector3.ZERO
var _vm_sw_r: Vector3 = Vector3.ZERO
var _vm_sw_live: bool = false
var _flash_pull: float = 0.0 # 0..1 weapon light eased back from the rail to the lens (wall inside 1.3 m)
# Compatibility / WebGL2 weapon-light calibration (no auto-exposure, no projector gobo). Fitted on frame-mean luma against
# Forward+ (refine wave F, both 1600x900): walls at 1.85 / 2.6 / 3.3 m in the lobby, east room, tunnel and west room land
# within -18..+25 %, floors at 1.0 / 1.5 / 2.5 m (lobby, tunnel) within -16..+4 %, and a zombie at 1.2 / 1.5 m aimed at
# centre mass keeps its head and shoulders lit (upper-body mean 55-78 vs Forward+ 52-64).
var cb_scale: float = 0.44 # share of the Forward+ hip / ADS energy
var cb_near: float = 0.45 # graded down only inside ~1.2 m (cb_d0 .. cb_d1) so plaster keeps texture at arm's length
var cb_d0: float = 0.5
var cb_d1: float = 1.2
var cb_spill: float = 0.10 # unshadowed halo spot as a share of the core (stands in for the gobo's reflector ring)
var cb_spill_close: float = 0.0 # extra halo fill from a wall inside ~1.6 m (the halo already carries it)
var cb_satt: float = 5.0 # Compatibility's cone exponent runs the other way round from the gobo'd Forward+ spot: ~5 feathers a hot centre out to a rim that is gone before the cone edge
var cb_ang: float = 24.0 # (wave F: 34 deg flooded walls at 2-4 m with a wide flat disc)
var cb_spill_range: float = 5.5
# Floors vs walls (wave F): without Forward+'s auto-exposure a wall filling the beam read +30..+100 % too bright while
# floors at a grazing angle were on par, and no cone shape changes that ratio (it moves both together). The core is
# narrower and dimmer, and the share of the beam footprint that lands on up-facing surfaces (9 rays over the cone,
# smoothed) lifts it by up to cb_floor_k. Nine rays and the smoothing keep the response a gentle ramp across a skirting
# edge (each ray is ~1/11 of the weight), never the x3 step a single centre-ray normal gave in wave D.
var cb_floor_k: float = 2.0
var _cb_floor_share: float = 0.0
# A body close in the beam (1-2.8 m): the soft halo spot is raised by up to cb_spill_zboost so the head and shoulders
# above a centre-mass aim get Forward+'s soft beam tail (the core is dimmed for pale skin there; the face went black)
var cb_spill_zboost: float = 4.6
var _beam_z_near: float = 99.0
var _cb_zclose: float = 0.0
var cb_spill_ang: float = 60.0 # halo cone (degrees) and its Compatibility cone exponent (larger = softer, dimmer)
var cb_spill_satt: float = 2.4
var cb_tunnel_k: float = 0.84
var cb_far: float = 1.35 # gain once the beam runs out into open space (rooms / corridors seen end to end)
var cb_far_d0: float = 8.0
var cb_far_d1: float = 11.5
var cb_att: float = 0.85 # distance falloff exponent (Forward+'s auto-exposure steepens the perceived falloff; Compatibility has none)
const MELEE_BURY := 0.026
const MELEE_LAYER_TRIM_DB := 3.5
# Mastering headroom (wave D): frag / molotov / shock / bolt blasts and heavy melee impacts sat on the -0.3 dBFS
# master limiter for 4-6 % of their samples. Trimmed so they stay the loudest events in the mix without pinning it.
const BLAST_TRIM_DB := 3.0
# Near blasts ride the 3D player's max_db clamp (unit_size boosts them past it), so the trim has to come off the clamp
const BLAST_MAX_DB := 6.0 - BLAST_TRIM_DB
# frag / shock / bolt detonations are dense, long full-band bursts: they need ~5 dB off the clamp to stay under 0.5 %
# of samples on the limiter ceiling (still the loudest events: ~13 dB RMS above a pistol shot)
# (wave F: -2.5 dB more, so a single detonation peaks ~3 dB under the master ceiling and a cluster has room to sound
# bigger: at 1.0 one frag already rode the limiter and five at once came out ~1 dB quieter than one)
const DETONATION_MAX_DB := -1.5
# Concurrent blasts (wave F): the lead detonation of a cluster always plays at its full level and is never touched; each
# blast arriving while others still ring comes in BLAST_DUCK_DB lower per blast already sounding, capped at
# BLAST_DUCK_CAP_DB. (Wave E ducked every blast, the first one included, 4.5 dB per newcomer: five frags at once ended
# ~10 dB QUIETER than a single one.) Same-frame onsets are still staggered by 6-20 ms so identical cracks never sum
# coherently, and the master hard limiter (look-ahead, -1 dB ceiling) takes the remaining transient peaks cleanly.
const BLAST_DUCK_WINDOW := 0.45
const BLAST_DUCK_DB := 0.75
const BLAST_DUCK_CAP_DB := 6.0
const MASTER_CEILING_DB := -1.0
var _blast_recent: Array = [] # [ticks_msec, AudioStreamPlayer3D] of detonations inside BLAST_DUCK_WINDOW
const HEAVY_MELEE_TRIM_DB := 2.5 # share of the swing the edge travels into a body before the hit resolves
var _melee_swing_hits: Dictionary = {} # ZombieAI -> true (one hit per body per swing)
var _melee_hits_left: int = 1
var _melee_any_hit: bool = false
var _melee_wall_done: bool = false
var _melee_power: float = 1.0 # damage multiplier of the swing in flight
var _melee_charging: bool = false
var _melee_charge: float = 0.0 # 0..1 held heavy-attack charge
var _melee_charge_pose: float = 0.0
var _melee_lunge_vel: Vector3 = Vector3.ZERO
var _melee_lunge_timer: float = 0.0
var _shove_cd: float = 0.0

# Melee depth: stamina rhythm, active guard / perfect parry / counter, kicks and stomps, weapon throw, blood and slow-mo
var stamina: float = 100.0
var max_stamina: float = 100.0
var _stamina_regen_delay: float = 0.0
var _melee_winded: bool = false
var _melee_blocking: bool = false
var _melee_block_from_input: bool = false
var _melee_block_elapsed: float = 0.0
var _melee_block_cd: float = 0.0
var _melee_guard_pose: float = 0.0
var _melee_parry_hold: float = 0.0 # a quick RMB tap still runs the full parry sweep for at least this long
var _melee_parry_whip: float = 0.0 # 1 -> 0 outward deflect whip after a perfect parry (viewmodel)
var _melee_guard_brace: float = 0.0 # eased guard amount driving the camera brace-in (FOV / roll)
var _melee_counter_window: float = 0.0
var _melee_counter_target: ZombieAI = null
var _melee_is_counter: bool = false
var _melee_is_finisher: bool = false
var _melee_kick_kind: String = "" # "", "kick", "dropkick", "stomp"
var _lmb_pending: bool = false
var _lmb_hold: float = 0.0
var _melee_tap_buffer: float = 0.0
var _melee_blood: float = 0.0
var _melee_blood_mats: Array[ShaderMaterial] = []
var _blood_by_id: Dictionary = {} # melee_id -> 0..1 blood coat on that weapon
var _blood_mats_by_id: Dictionary = {} # melee_id -> Array of overlay ShaderMaterials
var _melee_tip_info: Dictionary = {} # melee_id -> {"dir": Vector3, "tip": Vector3, "center": Vector3, "len": float}
var _slowmo_end_usec: int = 0
var _thrown: Dictionary = {} # live thrown melee weapon (see trigger_melee_throw)
var _thrown_fell_to_gun: bool = false
var incoming_attacker: Node3D = null # set by a zombie right before its blow lands (guard / parry attribution)
var parry_flash: float = 0.0 # 1 -> 0 after a perfect parry (HUD / viewmodel deflection)
var blood_splash: float = 0.0 # 1 -> 0 lens splatter pulse after close executions
var _kick_tilt: float = 0.0
var _stomp_drop: float = 0.0
var _guard_jolt: float = 0.0
var sfx_melee_aux: AudioStreamPlayer
static var _sfx_bone_crack: AudioStream = null
static var _sfx_flesh_tear: AudioStream = null
static var _sfx_skull_crush: AudioStream = null
static var _sfx_parry_clang: AudioStream = null
static var _sfx_counter_boom: AudioStream = null
static var _sfx_kick_thud: AudioStream = null
static var _sfx_throw_whoosh: AudioStream = null
static var _sfx_exert: AudioStream = null
static var _blood_coat_shader: Shader = null
const PARRY_WINDOW := 0.28
const GUARD_CONE_DOT := 0.537 # cos(57.5 deg): a 115-degree guard arc in front
const GUARD_POS := Vector3(-0.115, 0.05, -0.06)
const GUARD_ROT := Vector3(0.22, 0.22, 0.84)
# The short knife guards blade-up across the face instead of laying a long haft across the body
const GUARD_KNIFE_POS := Vector3(-0.08, 0.065, -0.085)
const GUARD_KNIFE_ROT := Vector3(0.30, 0.16, 0.44)
# Per-weapon guard brace as offsets from the melee hip pose: [guard pos, guard rot, parry-deflect whip pos, whip rot].
# Long hafts come up across the chest/face diagonally (head high-left, grip low-right); the knife and machete stand
# blade-up in front of the face while the left forearm braces across the lower left (see _sync_melee_left_grip).
const MELEE_GUARD := {
	"knife": [Vector3(-0.105, 0.085, -0.075), Vector3(0.40, 0.20, 0.56), Vector3(0.100, 0.030, -0.050), Vector3(0.22, -0.40, -0.92)],
	"machete": [Vector3(-0.120, 0.070, -0.085), Vector3(0.34, 0.22, 0.80), Vector3(0.110, 0.035, -0.055), Vector3(0.26, -0.40, -0.98)],
	"fire_axe": [Vector3(-0.125, 0.052, -0.080), Vector3(0.30, 0.22, 0.80), Vector3(0.110, 0.040, -0.065), Vector3(0.30, -0.38, -1.00)],
	"bat": [Vector3(-0.125, 0.055, -0.078), Vector3(0.28, 0.24, 0.82), Vector3(0.115, 0.040, -0.065), Vector3(0.30, -0.40, -1.02)],
	"bat_spiked": [Vector3(-0.125, 0.055, -0.078), Vector3(0.28, 0.24, 0.82), Vector3(0.115, 0.040, -0.065), Vector3(0.30, -0.40, -1.02)],
	"crowbar": [Vector3(-0.120, 0.052, -0.082), Vector3(0.30, 0.20, 0.78), Vector3(0.105, 0.036, -0.060), Vector3(0.28, -0.38, -0.98)],
}
# One-handed weapons whose guard adds the left forearm brace (holder-relative camera-space target, see _melee_brace_xf)
const MELEE_BRACE_IDS := ["knife", "machete"]
const MELEE_BRACE_PALM := Vector3(-0.030, -0.165, -0.300)
const MELEE_BRACE_ROT := Vector3(0.30, -1.30, 0.40)  # rolled so the sleeve's cuff leaves the bottom edge in the RMB guard
const MELEE_HEAD_START := {"knife": 0.40, "fire_axe": 0.70, "machete": 0.30, "bat": 0.48, "bat_spiked": 0.48, "crowbar": 0.60}
# The source meshes carry their striking side (axe bit, machete and knife edge, crowbar claw) on +Z, which the ready
# stance yaw turns back toward the player. Each one is turned half a revolution about its own grip shaft (a least-squares
# line through the handle vertices: point at y = 0, direction) so the edge leads on -Z, canted inward by the stance yaw,
# while the handle stays exactly where it sits in the palm. The third value is the turn: past PI cants the edge further
# inward, so the axe bit sits ~30 deg in from straight ahead and its beveled cheek catches the light.
const MELEE_GRIP_FLIP := {
	"knife": [Vector3(-0.0051, 0.0, -0.0009), Vector3(-0.0586, 1.0, 0.0138), PI],
	"fire_axe": [Vector3(-0.0003, 0.0, -0.0581), Vector3(0.0225, 1.0, 0.0193), PI + 0.21],
	"machete": [Vector3(0.0001, 0.0, -0.0067), Vector3(0.0007, 1.0, 0.0202), PI + 0.05],
	"crowbar": [Vector3(0.0018, 0.0, -0.0462), Vector3(-0.0418, 1.0, 0.0868), PI],
}
# Two-handed melee: rest transform of the cloned M16A2 gloved ArmLeft pivot (melee-holder space, Euler YXZ) that seats
# the left palm on the lower haft ~10-13.5 cm below the right hand. Solved offline from the GLB geometry (haft axis +
# handle radius at the grip vs the AR handguard grip) and screened over idle, guard, charge and every swing key pose:
# the sleeve stays in the bottom edge of frame (<= 6.2% of screen) and never reaches the 0.03 m near plane.
# knife / machete are absent on purpose: they stay one-handed.
const MELEE_LEFT_GRIP := {
	"fire_axe": [Vector3(-0.1487, -0.5055, 0.1701), Vector3(0.9443, -0.5938, 2.8013)],
	"bat": [Vector3(-0.1441, -0.4427, 0.1933), Vector3(0.9091, -0.7254, 2.8265)],
	"bat_spiked": [Vector3(-0.1411, -0.4238, 0.2318), Vector3(0.8192, -0.6178, 2.9331)],
	"crowbar": [Vector3(-0.0501, -0.5422, 0.1514), Vector3(1.1329, -0.4813, -2.9825)],
}
# Weapons that bite edge-first when thrown: the side of the source mesh the edge is on (before the grip flip)
const MELEE_BIT_EDGE := {"fire_axe": Vector3.BACK}
const MELEE_THROW_LEN := {"knife": 0.30, "fire_axe": 0.82, "machete": 0.62, "bat": 0.84, "bat_spiked": 0.86, "crowbar": 0.76}

# Survival state: regenerating health, zombie grabs, external shoves and score-relevant stats
var regen_delay: float = 0.0
var grabbed_by: Node3D = null
var grab_struggle: float = 0.0
var grab_immunity: float = 0.0
var slow_timer: float = 0.0
var slow_mult: float = 1.0
var _ext_vel: Vector3 = Vector3.ZERO
var _coyote_timer: float = 0.0
var _jump_buffer: float = 0.0
var _spread_bloom: float = 0.0
var shots_fired: int = 0
var shots_hit: int = 0
var damage_taken_total: float = 0.0
var last_damage_dir: Vector3 = Vector3.ZERO # world-space point the last hit came from (HUD direction arc)
var last_damage_time: float = -99.0
var last_hit_by: String = "" # label of whatever last hurt the player (shown on the debrief screen)
var base_fov: float = 94.0
var perks: Dictionary = {} # perk id -> true, bought from dispensary cabinets, lost when the run ends
## Weapon Mastery (GameManager): weapon index -> reload-speed / headshot-damage multipliers earned this run
var weapon_mastery_reload: Dictionary = {}
var weapon_mastery_hs: Dictionary = {}
# Perk ids (exact lowercase): vitality, quickhands, adrenal, deadshot, staminup, blastshield
const PERK_DESCRIPTIONS := {
	"vitality": "+50 MAXIMUM HEALTH FOR THIS RUN",
	"quickhands": "35% FASTER RELOADS AND WEAPON HANDLING",
	"adrenal": "+25% MELEE DAMAGE  ·  FASTER SPRINT  ·  HEALTH RECOVERS SOONER",
	"deadshot": "-40% SPREAD & SWAY  ·  +30% DAMAGE VS ARMOR & SHIELDS  ·  +15% HEADSHOT DAMAGE",
	"staminup": "+22% SPRINT SPEED  ·  +40% STAMINA REGEN  ·  -30% MELEE STAMINA COST",
	"blastshield": "-65% SELF BLAST DAMAGE  ·  DROPKICKS & HIGH FALLS RELEASE A SHOCKWAVE",
}

# Cabinet names and short HUD badge tags, in display order (bodycam_hud colours badges by tag).
const PERK_LABELS := {
	"vitality": "VITALITY SERUM", "quickhands": "QUICK HANDS", "adrenal": "ADRENAL SHOT",
	"deadshot": "DEADSHOT DAIQUIRI", "staminup": "STAMIN-UP", "blastshield": "BLAST SHIELD",
}
const PERK_TAGS := {
	"vitality": "VITALITY", "quickhands": "QUICK HANDS", "adrenal": "ADRENAL",
	"deadshot": "DEADSHOT", "staminup": "STAMIN-UP", "blastshield": "BLAST SHIELD",
}

# Weapon-class upgrade paths (workbench). Each id is stored in weapon_attachments like the original optic /
# suppressor / ext_mag, so has_attachment(idx, id) keeps working everywhere.
const UPGRADE_COSTS := {
	"optic": 500, "suppressor": 600, "ext_mag": 550, "speed_loader": 450, "choke": 500, "dragons_breath": 750,
	"ap_flechette": 700, "ap_rounds": 650, "explosive_bolts": 900, "quick_draw": 450,
}
const RELOAD_SPEED_BONUS := {11: 0.40, 2: 0.35, 9: 0.35} # speed_loader per weapon (default 0.30)
const AP_ARMOR_MULT := 1.55
const EXPLOSIVE_BOLT_FUSE := 0.35
const EXPLOSIVE_BOLT_RADIUS := 5.2
const EXPLOSIVE_BOLT_DMG := 240.0
const EXPLOSIVE_BOLT_SELF_RADIUS := 4.2
const EXPLOSIVE_BOLT_SELF_MAX := 58.0
const BLASTSHIELD_SELF_MULT := 0.35
static var _sfx_shield_clang: AudioStream = null
static var _sfx_helmet_break: AudioStream = null
static var _sfx_armor_clank: AudioStream = null
static var _sfx_bolt_beep: AudioStream = null
var sfx_armor_fb: AudioStreamPlayer
# Surface footsteps (ElevenLabs a/b takes per surface; missing files fall back to footstep.wav)
const ROOM_BUS := &"Bodycam Room"
const OCCLUDED_BUS := &"Bodycam Occluded"
var _concussion_filter: AudioEffectLowPassFilter
var _concussion_left := 0.0
var _concussion_duration := 0.0
var _concussion_strength := 0.0
var _tinnitus: AudioStreamPlayer
static var _ring_tone: AudioStreamWAV
var _sfx_steps: Dictionary = {} # surface -> Array[AudioStream]
var _step_alt: int = 0
var _last_step_surface: String = "wood"
# Snow kick-up puffs and pressed boot prints
var _snow_puffs: Array[Dictionary] = []
var _boot_prints: Array[Dictionary] = []
static var _snow_puff_tex: Texture2D = null
static var _boot_print_shader: Shader = null
static var _sfx_step_fallback: AudioStream = null
const BOOT_PRINT_FADE := 14.0
var ads_sens_mult: float = 0.62
var invert_y: bool = false
static var _sfx_melee_blunt: AudioStream = null
static var _sfx_melee_wall: AudioStream = null
static var _sfx_shove: AudioStream = null
static var _sfx_heartbeat: AudioStream = null
var sfx_heart: AudioStreamPlayer

signal score_event(kind: String, amount: int)
signal feed_message(msg: String)
## Something the player did that can be heard: at `pos`, out to `radius` metres. `kind` is "gunshot",
## "gunshot_suppressed", "bow", "flamethrower", "melee_wall", "melee_metal", "explosion", "fire", "shock", "glass" or
## "prop_break" (campaign interactables pass their own). Nothing in Horde listens.
signal noise_emitted(pos: Vector3, radius: float, kind: String)

const NOISE_GUNSHOT := 22.0
const NOISE_SUPPRESSED := 4.5
const NOISE_BOW := 3.5
const NOISE_ROCKET_LAUNCH := 30.0
const NOISE_FLAMETHROWER := 12.0
const NOISE_MELEE_WALL := 6.0
const NOISE_MELEE_METAL := 11.0
const NOISE_EXPLOSION := 32.0
const NOISE_MOLOTOV := 12.0
const NOISE_SHOCK := 16.0


func emit_player_noise(pos: Vector3, radius: float, kind: String) -> void:
	if radius > 0.0:
		noise_emitted.emit(pos, radius, kind)


# Throwables state (Frag, Molotov, Shock)
var grenade_counts: Dictionary = {"frag": 2, "molotov": 1, "shock": 1}
var equipped_grenade: String = "frag"
var _grenade_cd: float = 0.0
var _grenades: Array[Dictionary] = []
var _hazards: Array[Dictionary] = []
var _gfx_parts: Array[Dictionary] = [] # grenade sparks / glass glints / fuze smoke
var _streaks: Array[Dictionary] = [] # motion-blurred shrapnel sparks and flung dirt (one shared ImmediateMesh)
var _streak_mi: MeshInstance3D = null
var _streak_mesh: ImmediateMesh = null
var _grenade_sfx_nodes: Array[AudioStreamPlayer3D] = [] # live spatial one-shots (bounces, blasts), voice-capped
# Throwable tuning (M67 frag, Molotov, shock canister)
const GRENADE_THROW_SPEED := 16.5
const GRENADE_THROW_SPEED_MOLOTOV := 15.5
const GRENADE_GRAVITY := 11.0 # 9.8 m/s^2 plus a little effective drag on a tumbling body
const GRENADE_REST_FLOOR := 0.36
const GRENADE_REST_WALL := 0.48
const GRENADE_TANG_FRICTION := 0.68 # share of sliding speed lost per floor impact (half on walls)
const FRAG_FUSE := 2.3
const FRAG_RADIUS := 9.5
const FRAG_CORE_RADIUS := 4.8
const FRAG_CORE_DMG := 340.0
const FRAG_DISMEMBER_RADIUS := 4.2
const FRAG_KNOCKDOWN_RADIUS := 6.8
const FRAG_SELF_RADIUS := 5.5
const FRAG_SELF_MAX := 105.0 # a frag cooked off in the hand kills an unarmoured player
const MOLOTOV_RADIUS := 5.4
const MOLOTOV_DUR := 10.0
const MOLOTOV_SPLASH_RADIUS := 4.8
const SHOCK_FUSE := 1.45
const SHOCK_RADIUS := 7.2
const SHOCK_CHAIN_RADIUS := 3.2
const SHOCK_DUR := 6.5
static var _sfx_grenade_bounce: AudioStream = null
static var _sfx_frag_explode: AudioStream = null
static var _sfx_molotov_shatter: AudioStream = null
static var _sfx_shock_detonate: AudioStream = null
static var _sfx_shock_arc: AudioStream = null
static var _sfx_shock_arc_loop: AudioStream = null
static var _electric_field_shader: Shader = null
static var _frag_dust_material: ShaderMaterial
static var _blast_scorch_shader: Shader
static var _frag_chip_meshes: Dictionary = {}
static var _shock_dome_shader: Shader = null
static var _shock_band_shader: Shader = null
static var _bolt_mat: StandardMaterial3D = null
static var _shock_spark_mesh: QuadMesh = null
static var _glass_glint_mesh: QuadMesh = null
static var _streak_dirt_mat: StandardMaterial3D = null
static var _blast_flash_mesh: QuadMesh = null
static var _fuze_smoke_mesh: QuadMesh = null
static var _grenade_aabb_cache: Dictionary = {}

# Authored first-person grenade throw (KEY_G -> start_grenade_throw). Timeline, seconds:
#   0.00-0.12 weapon stows down-right | 0.12-0.38 grenade hand rises, left hand pulls pin / lights rag / arms collar
#   0.38-0.52 cock up-right, overhand whip forward-left, release at 0.45 | 0.52-0.76 weapon re-raises
const GRENADE_THROW_DUR := 0.76
const GRENADE_RELEASE_T := 0.45
const GRENADE_ACTION_T := {"frag": 0.24, "molotov": 0.22, "shock": 0.23}
# Throw-rig rest pose in weapon_clearance space (the prepare beat, centre-right of frame)
const GRENADE_HOLD_POS := Vector3(0.150, -0.128, -0.285)
const GRENADE_HOLD_ROT := Vector3(0.05, -0.10, 0.07)
# Cloned M16A2 gloved ArmRight pivot inside the throw rig, and each grenade seated in that fist (arm-pivot space):
# [position, rotation, point on the grenade's own axis where the left hand works (pin ring / rag / collar)]
const GRENADE_ARM_R_POS := Vector3(0.026, 0.040, 0.026)
const GRENADE_ARM_R_ROT := Vector3(0.32, 0.40, -0.04)
# The ArmRight glove mesh closes around (0.003, -0.120, -0.020) in pivot space (measured from the mesh: the hand
# spans y -0.185..-0.071, z -0.075..0.015), so each grenade body fills that fist with the index finger tucked behind it.
const GRENADE_IN_FIST := {
	"frag": [Vector3(0.004, -0.100, -0.030), Vector3(-0.30, 0.0, 0.0), Vector3(-0.012, 0.050, 0.0)],
	"molotov": [Vector3(0.004, -0.088, -0.022), Vector3(-0.30, 0.0, 0.0), Vector3(0.018, 0.112, 0.0)],
	"shock": [Vector3(0.004, -0.104, -0.026), Vector3(-0.30, 0.0, 0.0), Vector3(-0.004, 0.040, 0.0)],
}
# Centre of the ArmLeft glove's closed grip (the M16A2 handguard wrap), measured from the mesh in pivot space
const LEFT_PALM_GRIP := Vector3(0.006, -0.030, -0.336)
const GRENADE_RAG_TIP := Vector3(0.022, 0.120, -0.002)
# Left gloved hand working the grenade: Euler of the cloned ArmLeft pivot (forearm hangs down-left out of the lens)
# and where its palm sits relative to the work point
const LEFT_GRENADE_ROT := Vector3(1.00, 0.50, 1.40)
const LEFT_GRENADE_GRIP_OFF := Vector3(-0.065, -0.060, 0.050)
const GRENADE_SHOCK_BAND_H := 0.030
var _grenade_vm_root: Node3D = null
var _grenade_vm_models: Dictionary = {} # g_type -> Node3D (photoreal GLB seated in the right fist)
var _grenade_vm_arm_r: Node3D = null
var _grenade_vm_arm_l: Node3D = null
var _grenade_vm_flame: MeshInstance3D = null
var _grenade_vm_flame_mat: ShaderMaterial = null
var _grenade_vm_light: OmniLight3D = null
var _grenade_vm_shock_mat: ShaderMaterial = null
var _grenade_throw_timer: float = -1.0 # seconds into the authored throw; < 0 when no throw is running
var _grenade_throw_type: String = ""
var _grenade_throw_flags: int = 0
var _grenade_flare: float = 0.0
var _grenade_cam_p: float = 0.0
var _grenade_cam_r: float = 0.0
# Holding G pauses the two-handed pose. A frag runs its fuse here and releases at expiry.
# Shock and Molotov remain safe while aiming. A quick tap
# (and every scripted start_grenade_throw()) never holds.
const GRENADE_HOLD_T := 0.34
const GRENADE_HOLD_MAX := 6.0
const GRENADE_AIM_L_CAM := Vector3(-0.150, -0.112, -0.430) # left fist out front-left, framing the throw (camera space)
const GRENADE_AIM_L_ROT := Vector3(0.16, 0.30, -0.10)
var _grenade_from_key: bool = false
var _grenade_holding: bool = false
var _grenade_hold_time: float = 0.0
var _grenade_release_state: Dictionary = {}
var _grenade_warning_sent := false
var _grenade_aim_w: float = 0.0
var _grenade_rig_desired: Transform3D = Transform3D.IDENTITY
var _grenade_arc_mi: MeshInstance3D = null
var _grenade_arc_mesh: ImmediateMesh = null
static var _grenade_arc_mat: StandardMaterial3D = null
var grenade_arc_landing: Vector3 = Vector3.INF # last predicted rest point (review / tests)
static var _sfx_grenade_pin: AudioStream = null
static var _sfx_grenade_throw: AudioStream = null
static var _sfx_molotov_ignite: AudioStream = null
static var _sfx_shock_arm: AudioStream = null
static var _sfx_guard_raise: AudioStream = null

# Bow, Revolver & CoD-Style Sniper Scope Transition state
const BOW_NOCK_DUR := 0.78
var _bow_drawing: bool = false
var _bow_draw: float = 0.0
var _bow_hold_time: float = 0.0
var _bow_nock_timer: float = 0.0
var _bow_nock_sfx_played: bool = false
var _bow_release_timer: float = 0.0
var _bow_release_from_draw: float = 0.0
var _bow_require_repull: bool = false
var _bow_parts: Dictionary = {}
var _bow_charge_mats: Array[StandardMaterial3D] = []
var _arrows: Array[Dictionary] = []
var _benelli_shell_rig: Node3D = null
var _revolver_cyl_angle: float = 0.0
var _revolver_hammer: float = 0.0
var _hunting_bolt_timer: float = 0.0
var _hunting_bolt_did_sfx: bool = false
var _sniper_ads_raw: float = 0.0
var sniper_scope_alpha: float = 0.0
var sniper_iris_scale: float = 1.0

var yaw: float = 0.0
var pitch: float = 0.0
var yaw_vel: float = 0.0
var _last_yaw: float = 0.0
# Lens pitch / roll rates (rad/s) for the CMOS rolling shutter (yaw_vel covers the horizontal skew)
var pitch_vel: float = 0.0
var roll_vel: float = 0.0
var _last_lens_pitch: float = 0.0
var _last_lens_roll: float = 0.0
var sway_offset: Vector2 = Vector2.ZERO
var recoil_vel: Vector2 = Vector2.ZERO
var recoil_z: float = 0.0
var recoil_roll: float = 0.0
var recoil_fov: float = 0.0
var exposure_kick: float = 0.0
var _harness_roll: float = 0.0
var _harness_pitch: float = 0.0
var hit_roll_kick: float = 0.0
var hit_pitch_kick: float = 0.0
var trauma: float = 0.0
var _noise: FastNoiseLite
var bob_phase: float = 0.0
var step_dist: float = 0.0
var step_side: float = 1.0
var step_roll_impulse: float = 0.0
var bolt_blowback: float = 0.0
var shotgun_pump_timer: float = 0.0
var shotgun_pump_did_sfx: bool = false
var _barrel_heat_timer: float = 0.0
var _barrel_heat_step: float = 0.0
var _flash_shadow_boost: float = 0.0
var mouse_sens: float = 0.0022
var input_enabled: bool = true
var deterministic_camera: bool = false
var skip_initial_weapon_prebuild: bool = false
var defer_combat_init: bool = false
var _combat_fx_loaded: bool = false
var _surface_steps_loaded: bool = false
var _initial_weapon_built: bool = false

# ---------------------------------------------------------------------------------------------------------------------
# Bodycam animation layers (all inert while deterministic_camera is true; _process returns before any of them run)
# ---------------------------------------------------------------------------------------------------------------------
# Free-aim deadzone: the wrists / muzzle lead inside a small cone, the chest-mounted camera catches up (aim is conserved:
# yaw + _free_aim.x is always exactly the sum of mouse input, so recentering never drifts the point of aim)
const FREE_AIM_HIP := Vector2(0.082, 0.058)
const FREE_AIM_ADS := Vector2(0.012, 0.012)
const FREE_AIM_DIRECT := 0.55 # share of each hip mouse delta that turns the torso camera at once
var _free_aim: Vector2 = Vector2.ZERO
var _free_aim_vis: Vector2 = Vector2.ZERO
var _free_aim_vis_v: Vector2 = Vector2.ZERO
# REAL BODYCAM wrist recoil: most of every shot's climb jumps the wrists (so the barrel, the sights and the rounds)
# inside the free-aim cone on a snappy spring and comes back, instead of ratcheting the torso camera upward
var _fa_rec: Vector2 = Vector2.ZERO
var _fa_rec_v: Vector2 = Vector2.ZERO
const RB_RECOIL_WRIST := 0.65 # share of the per-shot climb routed to the wrists (the rest still walks the chest)
const RB_RECOIL_WRIST_GAIN := 2.4 # transient wrist jump relative to the permanent climb it replaces
const RB_REC_W := 17.0 # rad/s natural frequency of the wrist recovery
const RB_REC_Z := 0.68 # damping ratio (one small overshoot, then settled)
var _cam_follow_lag: float = 3.3 # 1/s: how fast the torso camera catches up with the wrists at the hip
# BODYCAM MODE = REAL BODYCAM (GameManager.opt_real_bodycam, default on). Inert while deterministic_camera is true.
# Chest-mounted lens (1.38 / 0.94 m, sternum offset), wide persistent free-aim cone the chest only lazily squares up to,
# centred low-chest hip framing, chest-cam "punch-out" point-shoot ADS (no eye-level teleport), boosted harness roll /
# CQB cant, and a flashlight riding the weapon rail. CLASSIC TACTICAL (false) keeps every previous value exactly.
var real_bodycam_mode: bool = false
# Weapon-class free-aim cones in REAL BODYCAM mode (pistols swing wide on outstretched arms; shouldered rifles stay tighter).
# ADS keeps true independent Bodycam free-aim while orbiting around the camera eye so the iron sights & barrel always
# point straight forward along the exact bullet line at every angle inside the cone!
const RB_FREE_AIM_HIP_PISTOL := Vector2(0.384, 0.262)  # ±22.0° yaw x ±15.0° pitch
const RB_FREE_AIM_ADS_PISTOL := Vector2(0.175, 0.122)  # ±10.0° yaw x ±7.0° pitch
const RB_FREE_AIM_HIP_SMG := Vector2(0.297, 0.209)     # ±17.0° yaw x ±12.0° pitch
const RB_FREE_AIM_ADS_SMG := Vector2(0.131, 0.096)     # ±7.5°  yaw x ±5.5° pitch
const RB_FREE_AIM_HIP := Vector2(0.236, 0.166)         # ±13.5° yaw x ±9.5° pitch (rifles / shotguns)
const RB_FREE_AIM_ADS := Vector2(0.096, 0.070)         # ±5.5°  yaw x ±4.0° pitch
const RB_FREE_AIM_HIP_HEAVY := Vector2(0.175, 0.131)   # ±10.0° yaw x ±7.5° pitch (M249 / flamer / RPG)
const RB_FREE_AIM_ADS_HEAVY := Vector2(0.070, 0.052)   # ±4.0°  yaw x ±3.0° pitch
const RB_FREE_AIM_DIRECT := 0.18 # fallback chest share (real mode scales by weapon class + deadzone rim proximity)
const RB_ALIGN_MOVING := 0.85 # 1/s: the chest lazily squares up with the gun while walking / sprinting
const RB_ALIGN_RIM := 0.14 # 1/s: standing still, only a gun parked at the very outer rim drifts slowly back
const RB_CAM_STAND := 1.38
const RB_CAM_CROUCH := 0.94
const RB_STERNUM_X := 0.032
const RB_ROLL_K := 1.85
const RB_LEAN_CANT := 0.45 # ~26 deg CQB weapon cant at full lean (classic 0.22)
const RB_ADS_FOV_DROP := 9.0
var _rb_sternum: float = 0.0
var _vm_rest_rot: Vector3 = Vector3.ZERO # hip/ADS rest rotation of the weapon this frame (flashlight rail reference)
var _rb_mount_w: float = 1.0 # 1 = flashlight rides the weapon rail, 0 = chest lens (melee / grenade stow)
var free_aim_offset: Vector2:
	get:
		return _free_aim
	set(_v):
		pass
# Tactical lean (Z / X): hold to peek, quick-tap (< 0.24 s) to latch, tap again / opposite / sprint to clear
const LEAN_DIST := 0.34
const LEAN_MARGIN := 0.16
const LEAN_ROLL := 0.175
const LEAN_TAP_MS := 240
var _lean_target: float = 0.0
var _lean_cur: float = 0.0
var _lean_vel: float = 0.0
var _lean_clear: float = 1.0
var _lean_hold_dir: int = 0
var _lean_toggled: int = 0
var _lean_press_ms: int = 0
var _lean_query: PhysicsRayQueryParameters3D = null
var lean_amount: float:
	get:
		return _lean_cur
	set(_v):
		pass
# Second-order chest-harness springs (head offsets) and viewmodel inertia springs
var _head_base_y: float = 1.56
var _cam_spring_pos: Vector3 = Vector3.ZERO
var _cam_spring_vel: Vector3 = Vector3.ZERO
var _cam_spring_rot: Vector3 = Vector3.ZERO
var _cam_spring_rot_vel: Vector3 = Vector3.ZERO
var _vm_spring_p: Vector3 = Vector3.ZERO
var _vm_spring_v: Vector3 = Vector3.ZERO
var _vm_spring_r: Vector3 = Vector3.ZERO
var _vm_spring_rv: Vector3 = Vector3.ZERO
var _vm_fx_p: Vector3 = Vector3.ZERO # additive post-filter viewmodel layer applied last frame (removed before filtering)
var _vm_fx_r: Vector3 = Vector3.ZERO
var _last_local_vel: Vector3 = Vector3.ZERO
var _last_want_sprint: bool = false
var _breath_phase: float = 0.0
var _heart_phase: float = 0.0
# Multi-axis 2nd-order recoil (x lateral / y up / z back; rot = pitch, yaw, roll)
var _rec_pos: Vector3 = Vector3.ZERO
var _rec_pos_v: Vector3 = Vector3.ZERO
var _rec_rot: Vector3 = Vector3.ZERO
var _rec_rot_v: Vector3 = Vector3.ZERO
var _rec_k: Vector3 = Vector3(440.0, 420.0, 0.48) # pos stiffness, rot stiffness, damping ratio of the weapon fired last
# Per weapon index: recoil spring (pos stiffness, rot stiffness, damping ratio). Higher = snappier recovery.
const RECOIL_SPRING := [
	Vector3(560.0, 520.0, 0.50), # 0 G17: crisp snap
	Vector3(440.0, 420.0, 0.48), # 1 M16A2
	Vector3(300.0, 270.0, 0.42), # 2 M870: authoritative shove
	Vector3(400.0, 400.0, 0.60), # 3 knife (unused)
	Vector3(380.0, 360.0, 0.60), # 4 bow (unused)
	Vector3(600.0, 560.0, 0.58), # 5 MP5
	Vector3(320.0, 250.0, 0.40), # 6 .44 Magnum: big flip, slow settle
	Vector3(320.0, 300.0, 0.45), # 7 Springfield
	Vector3(420.0, 400.0, 0.46), # 8 AK-74M: punchy
	Vector3(300.0, 280.0, 0.44), # 9 Benelli
	Vector3(260.0, 240.0, 0.62), # 10 M249: heavy, well damped
	Vector3(280.0, 250.0, 0.40), # 11 sawed-off
	Vector3(520.0, 500.0, 0.55), # 12 FAMAS
	Vector3(380.0, 360.0, 0.45), # 13 Garand
	Vector3(320.0, 300.0, 0.45), # 14 Kar98k
	Vector3(300.0, 280.0, 0.50), # 15 crossbow
	Vector3(220.0, 220.0, 0.70), # 16 flamethrower
	Vector3(160.0, 150.0, 0.55), # 17 RPG-7: heavy tube heave
]
# Weapon-weight equip / draw spring
var _equip_p: Vector3 = Vector3.ZERO
var _equip_v: Vector3 = Vector3.ZERO
var _equip_r: Vector3 = Vector3.ZERO
var _equip_rv: Vector3 = Vector3.ZERO
var _equip_k: float = 150.0
var _equip_c: float = 16.0
# Close-quarters wall / obstacle tuck (see _update_wall_tuck). A probe runs down the bore from the grip (TUCK_PROBE_MIN
# .. TUCK_PROBE_MAX metres by weapon length, longer for barrels that out-reach it) and the weapon swings to high ready /
# port arms (handguns and melee: a compressed ready at the chest) exactly as far as the geometry needs.
const TUCK_PROBE_MIN := 0.65
const TUCK_PROBE_MAX := 0.85
const TUCK_CLEAR_HARD := 0.045 # metres the weapon's outline always keeps in front of the collider (covers thin trim)
const TUCK_FIRE_SNAP := 0.36 # seconds the muzzle stays presented forward after a shot
var _wall_tuck: float = 0.0 # 0..1 ready tuck actually applied this frame
var _wall_tuck_v: float = 0.0
var _tuck_fire_relief: float = 0.0 # seconds of forward presentation left after a shot
var _wall_query: PhysicsRayQueryParameters3D = null
var _tuck_retract: float = 0.0 # 0..1 straight pull-back along the bore while firing / aiming into a close surface
var _tuck_retract_v: float = 0.0
var _tuck_p: Vector3 = Vector3.ZERO # tuck offsets applied this frame (post-filter layer)
var _tuck_hull_cache: Dictionary = {} # weapon index / "m_<melee id>" -> outline points in weapon_pivot space
var _tuck_r: Vector3 = Vector3.ZERO
# Weapon inspect (H): a keyframed 3.0-3.8 s choreography per weapon (see the inspect clips). INSPECT_DUR is the default.
const INSPECT_DUR := 3.4
var _inspect_t: float = -1.0
var _inspect_dur: float = INSPECT_DUR
var _inspect_clip: Dictionary = {}
var _inspect_flags: int = 0
var _inspect_live: bool = false # the clip posed parts / hands last frame (they are put back when it ends)
var _inspect_glint: float = 0.0 # 0..1 steel catching the lamp as a blade / receiver rolls through the beam
var _insp_p: Vector3 = Vector3.ZERO
var _insp_r: Vector3 = Vector3.ZERO

var game_manager: Node = null
var _glb_cache: Dictionary = {}
var _casings: Array[Dictionary] = []
var _casing_pool: Array[MeshInstance3D] = []
var _weapon_rigs: Array[Node3D] = []
var _weapon_audio: Array[AudioStream] = []
var _weapon_audio_vars: Array = []
var _gun_alt_flip: int = 0
var _m16_dust_open: bool = false
var _shotgun_shell_rig: Node3D = null
var _w_parts_by_idx: Array[Dictionary] = []
var _w_parts: Dictionary = {} # group_name -> Array[Node3D]
var _w_rest_pos: Dictionary = {} # instance_id -> Vector3
var _w_rest_rot: Dictionary = {} # instance_id -> Vector3

const EJECT_G17 := Vector3(0.0, -0.9336, 0.3583)
const PIVOT_G17_SLIDESTOP := Vector3(-0.010, 0.025, -0.162)
const PIVOT_G17_TRIGGER := Vector3(0.0, 0.022, -0.155)
const EJECT_AR := Vector3(0.012, -0.9758, -0.2183)
const PIVOT_AR_MAG := Vector3(0.0, -0.135, -0.135)
const PIVOT_AR_HAND := Vector3(-0.010, -0.055, -0.310)
const PIVOT_AR_LATCH := Vector3(-0.028, 0.0066, 0.038)
const PIVOT_AR_DUST := Vector3(0.0185, -0.0275, -0.119)
const PIVOT_AR_CATCH := Vector3(-0.0185, -0.039, -0.081)
const AXIS_AR_ASSIST := Vector3(-0.38, 0.0, -0.92)
const PORT_M870 := Vector3(0.001, -0.058, -0.124)
const SHELL_M870_START := Vector3(0.001, -0.165, -0.105)
const SHELL_M870_ENTER := Vector3(0.001, -0.038, -0.158)
const SHELL_M870_SEAT := Vector3(0.001, -0.029, -0.198)
const PIVOT_M870_LIFTER := Vector3(0.001, -0.036, -0.184)

static var _casing_mesh: CylinderMesh = null
static var _hull_mesh: CylinderMesh = null
static var _mag_mesh_g17: BoxMesh = null
static var _mag_mesh_ar: Mesh = null
static var _mag_mat_ar: Material = null
static var _mag_mat_dark: StandardMaterial3D = null
static var _sfx_flashlight_click: AudioStream = null
static var _sfx_reload_mech: AudioStream = null
static var _sfx_mag_out: AudioStream = null
static var _sfx_mag_in: AudioStream = null
static var _sfx_bolt: AudioStream = null
static var _sfx_shell_in: AudioStream = null
static var _sfx_hit_flesh: Array[AudioStream] = []
static var _sfx_hit_head: Array[AudioStream] = []
static var _sfx_hit_confirm: AudioStream = null
static var _sfx_shell_clink: Array[AudioStream] = []
static var _sfx_impact_hard: AudioStream = null
static var _sfx_player_slash: Array[AudioStream] = []
static var _sfx_player_hurt: AudioStream = null
static var _sfx_melee_swing: AudioStream = null
static var _sfx_melee_cleave: AudioStream = null
static var _sfx_bow_draw: AudioStream = null
static var _sfx_bow_release: AudioStream = null
static var _sfx_bow_nock: AudioStream = null
static var _sfx_arrow_impact: AudioStream = null
static var _sfx_flamethrower_jet: AudioStream = null
static var _sfx_fire_crackle: AudioStream = null
static var _sfx_garand_ping: AudioStream = null

signal player_died
signal weapon_changed(index: int, name: String)
signal hit_confirmed(is_headshot: bool, killed: bool)
signal status_message(msg: String)


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4
	# Stairs are ramp colliders: keep the capsule glued to them on the way down and hold walking speed constant on slopes.
	floor_snap_length = 0.45
	floor_constant_speed = true
	floor_max_angle = deg_to_rad(50.0)
	_noise = FastNoiseLite.new()
	_noise.seed = 4077
	_noise.frequency = 1.8
	if not defer_combat_init:
		_preload_combat_fx()
	_build_rig()
	if not skip_initial_weapon_prebuild and not defer_combat_init:
		_equip_weapon(0)
		_initial_weapon_built = true


## Completes deferred combat SFX, surface footsteps, and G17 viewmodel rig (called incrementally during
## Title Screen idle or synchronously if the player clicks Play immediately).
func finish_deferred_combat_init(step := -1) -> void:
	if (step == -1 or step == 0) and not _combat_fx_loaded:
		_preload_flashlight_click()
		_preload_combat_fx()
		if sfx_heart and _sfx_heartbeat and sfx_heart.stream == null:
			if _sfx_heartbeat is AudioStreamWAV:
				(_sfx_heartbeat as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
				(_sfx_heartbeat as AudioStreamWAV).loop_end = int(round(_sfx_heartbeat.get_length() * float((_sfx_heartbeat as AudioStreamWAV).mix_rate)))
			sfx_heart.stream = _sfx_heartbeat
	if (step == -1 or step == 1) and not _surface_steps_loaded:
		_surface_steps_loaded = true
		if sfx_step and sfx_step.stream == null and ResourceLoader.exists("res://assets/audio/footstep.wav"):
			sfx_step.stream = TextureDedup.claim("res://assets/audio/footstep.wav")
		_load_surface_footsteps()
	if (step == -1 or step == 2) and not _initial_weapon_built:
		_initial_weapon_built = true
		if dust_motes == null:
			_build_dust_motes()
		if muzzle_flash_rig == null:
			_build_muzzle_flash_rig()
		if muzzle_smoke == null:
			_build_muzzle_smoke()
		_prebuild_weapon_rigs()
		_equip_weapon(0)
		if weapon_rig_holder and not input_enabled:
			weapon_rig_holder.visible = false


## Refreshes combat, surface footstep & weapon audio after a deferred Web split pack (ch2_5 / horde) mounts mid-session.
func refresh_mounted_pack_audio() -> void:
	_sfx_hit_flesh.clear()
	_sfx_hit_head.clear()
	_sfx_shell_clink.clear()
	_sfx_player_slash.clear()
	_combat_fx_loaded = false
	_preload_flashlight_click()
	_preload_combat_fx()
	_load_surface_footsteps()
	for wi in range(_weapon_audio.size()):
		if _weapon_audio[wi] == null:
			_ensure_weapon_audio(wi)


static func _load_sfx_opt(stem: String) -> AudioStream:
	var ap := "res://assets/audio/%s.wav" % stem
	return load(ap) as AudioStream if ResourceLoader.exists(ap) else null


func _preload_combat_fx() -> void:
	if _combat_fx_loaded:
		return
	_combat_fx_loaded = true
	for p in ["res://assets/audio/hit_flesh_a.wav", "res://assets/audio/hit_flesh_b.wav"]:
		if ResourceLoader.exists(p):
			_sfx_hit_flesh.append(load(p))
	for p in ["res://assets/audio/hit_headshot_a.wav", "res://assets/audio/hit_headshot_b.wav"]:
		if ResourceLoader.exists(p):
			_sfx_hit_head.append(load(p))
	for p in ["res://assets/audio/shell_clink_a.wav", "res://assets/audio/shell_clink_b.wav"]:
		if ResourceLoader.exists(p):
			_sfx_shell_clink.append(load(p))
	for p in ["res://assets/audio/player_hit_slash_a.wav", "res://assets/audio/player_hit_slash_b.wav"]:
		if ResourceLoader.exists(p):
			_sfx_player_slash.append(load(p))
	if ResourceLoader.exists("res://assets/audio/player_hurt.wav"):
		_sfx_player_hurt = load("res://assets/audio/player_hurt.wav")
	if ResourceLoader.exists("res://assets/audio/reload_mag_out.wav"):
		_sfx_mag_out = load("res://assets/audio/reload_mag_out.wav")
	if ResourceLoader.exists("res://assets/audio/reload_mag_in.wav"):
		_sfx_mag_in = load("res://assets/audio/reload_mag_in.wav")
	if ResourceLoader.exists("res://assets/audio/reload_bolt.wav"):
		_sfx_bolt = load("res://assets/audio/reload_bolt.wav")
	if ResourceLoader.exists("res://assets/audio/reload_shell_in.wav"):
		_sfx_shell_in = load("res://assets/audio/reload_shell_in.wav")
	if ResourceLoader.exists("res://assets/audio/hit_confirm.wav"):
		_sfx_hit_confirm = load("res://assets/audio/hit_confirm.wav")
	if ResourceLoader.exists("res://assets/audio/impact_hard.wav"):
		_sfx_impact_hard = load("res://assets/audio/impact_hard.wav")
	if ResourceLoader.exists("res://assets/audio/melee_swing.wav"):
		_sfx_melee_swing = load("res://assets/audio/melee_swing.wav")
	if ResourceLoader.exists("res://assets/audio/melee_cleave.wav"):
		_sfx_melee_cleave = load("res://assets/audio/melee_cleave.wav")
	if ResourceLoader.exists("res://assets/audio/bow_draw.wav"):
		_sfx_bow_draw = load("res://assets/audio/bow_draw.wav")
	if ResourceLoader.exists("res://assets/audio/bow_release.wav"):
		_sfx_bow_release = load("res://assets/audio/bow_release.wav")
	if ResourceLoader.exists("res://assets/audio/bow_nock.wav"):
		_sfx_bow_nock = load("res://assets/audio/bow_nock.wav")
	if ResourceLoader.exists("res://assets/audio/arrow_impact.wav"):
		_sfx_arrow_impact = load("res://assets/audio/arrow_impact.wav")
	if ResourceLoader.exists("res://assets/audio/flamethrower_jet.wav"):
		_sfx_flamethrower_jet = load("res://assets/audio/flamethrower_jet.wav")
	if ResourceLoader.exists("res://assets/audio/fire_crackle.wav"):
		_sfx_fire_crackle = load("res://assets/audio/fire_crackle.wav")
	if ResourceLoader.exists("res://assets/audio/garand_ping.wav"):
		_sfx_garand_ping = load("res://assets/audio/garand_ping.wav")
	# Combat satisfaction layers (ElevenLabs studio Foley); each falls back to the older sound when missing
	_sfx_flame_ignite = _load_sfx_opt("flamethrower_ignite")
	_sfx_flame_stop = _load_sfx_opt("flamethrower_stop")
	_sfx_napalm_roar = _load_sfx_opt("flamethrower_napalm_roar")
	_sfx_grenade_spoon = _load_sfx_opt("grenade_spoon")
	_sfx_frag_debris = _load_sfx_opt("frag_debris_tail")
	_sfx_melee_blunt_heavy = _load_sfx_opt("melee_blunt_heavy")
	_sfx_melee_blade_chop = _load_sfx_opt("melee_blade_chop")
	for k in ["cloth", "hk_slap", "ak_bolt", "ar_catch", "lmg_cover_open", "lmg_cover_slam", "lmg_belt", "revolver_open", "revolver_snap", "db_open", "db_shut", "bolt_open", "bolt_close", "rpg_lock"]:
		var rp := "res://assets/audio/reload_%s.wav" % k
		if ResourceLoader.exists(rp):
			_sfx_cod[k] = load(rp)
	if ResourceLoader.exists("res://assets/audio/melee_blunt.wav"):
		_sfx_melee_blunt = load("res://assets/audio/melee_blunt.wav")
	if ResourceLoader.exists("res://assets/audio/melee_wall.wav"):
		_sfx_melee_wall = load("res://assets/audio/melee_wall.wav")
	if ResourceLoader.exists("res://assets/audio/shove.wav"):
		_sfx_shove = load("res://assets/audio/shove.wav")
	if ResourceLoader.exists("res://assets/audio/heartbeat.wav"):
		_sfx_heartbeat = load("res://assets/audio/heartbeat.wav")
	if ResourceLoader.exists("res://assets/audio/melee_bone_crack.wav"):
		_sfx_bone_crack = load("res://assets/audio/melee_bone_crack.wav")
	if ResourceLoader.exists("res://assets/audio/melee_flesh_tear.wav"):
		_sfx_flesh_tear = load("res://assets/audio/melee_flesh_tear.wav")
	if ResourceLoader.exists("res://assets/audio/melee_skull_crush.wav"):
		_sfx_skull_crush = load("res://assets/audio/melee_skull_crush.wav")
	if ResourceLoader.exists("res://assets/audio/melee_parry_clang.wav"):
		_sfx_parry_clang = load("res://assets/audio/melee_parry_clang.wav")
	if ResourceLoader.exists("res://assets/audio/melee_counter_boom.wav"):
		_sfx_counter_boom = load("res://assets/audio/melee_counter_boom.wav")
	if ResourceLoader.exists("res://assets/audio/melee_kick_thud.wav"):
		_sfx_kick_thud = load("res://assets/audio/melee_kick_thud.wav")
	if ResourceLoader.exists("res://assets/audio/melee_throw_whoosh.wav"):
		_sfx_throw_whoosh = load("res://assets/audio/melee_throw_whoosh.wav")
	if ResourceLoader.exists("res://assets/audio/melee_exert.wav"):
		_sfx_exert = load("res://assets/audio/melee_exert.wav")
	# Authored grenade throw & guard Foley (tools/gen_anim_sfx.py); every use falls back to an older sound if missing
	if ResourceLoader.exists("res://assets/audio/grenade_pin.wav"):
		_sfx_grenade_pin = load("res://assets/audio/grenade_pin.wav")
	if ResourceLoader.exists("res://assets/audio/grenade_throw.wav"):
		_sfx_grenade_throw = load("res://assets/audio/grenade_throw.wav")
	if ResourceLoader.exists("res://assets/audio/molotov_ignite.wav"):
		_sfx_molotov_ignite = load("res://assets/audio/molotov_ignite.wav")
	if ResourceLoader.exists("res://assets/audio/shock_arm.wav"):
		_sfx_shock_arm = load("res://assets/audio/shock_arm.wav")
	# Dedicated throwable detonations / bounces / arc loop (tools/gen_grenade_sfx.py); missing -> legacy shotgun pitch
	if ResourceLoader.exists("res://assets/audio/grenade_bounce_metal.wav"):
		_sfx_grenade_bounce = load("res://assets/audio/grenade_bounce_metal.wav")
	if ResourceLoader.exists("res://assets/audio/frag_explode.wav"):
		_sfx_frag_explode = load("res://assets/audio/frag_explode.wav")
	if ResourceLoader.exists("res://assets/audio/molotov_shatter.wav"):
		_sfx_molotov_shatter = load("res://assets/audio/molotov_shatter.wav")
	if ResourceLoader.exists("res://assets/audio/shock_detonate.wav"):
		_sfx_shock_detonate = load("res://assets/audio/shock_detonate.wav")
	if ResourceLoader.exists("res://assets/audio/shock_arc_loop.wav"):
		_sfx_shock_arc = load("res://assets/audio/shock_arc_loop.wav")
	if ResourceLoader.exists("res://assets/audio/guard_raise.wav"):
		_sfx_guard_raise = load("res://assets/audio/guard_raise.wav")
	# Armour feedback on bullet hits (shield / helmet / plate); any missing file simply stays silent
	if _sfx_shield_clang == null and ResourceLoader.exists("res://assets/audio/shield_clang.wav"):
		_sfx_shield_clang = load("res://assets/audio/shield_clang.wav")
	if _sfx_helmet_break == null and ResourceLoader.exists("res://assets/audio/helmet_break.wav"):
		_sfx_helmet_break = load("res://assets/audio/helmet_break.wav")
	elif _sfx_helmet_break == null and ResourceLoader.exists("res://assets/audio/visor_break.wav"):
		_sfx_helmet_break = load("res://assets/audio/visor_break.wav")
	if _sfx_armor_clank == null and ResourceLoader.exists("res://assets/audio/armor_clank.wav"):
		_sfx_armor_clank = load("res://assets/audio/armor_clank.wav")
	if _sfx_bolt_beep == null and ResourceLoader.exists("res://assets/audio/points_tick.wav"):
		_sfx_bolt_beep = load("res://assets/audio/points_tick.wav")

	if _casing_mesh == null:
		_casing_mesh = CylinderMesh.new()
		_casing_mesh.top_radius = 0.0045
		_casing_mesh.bottom_radius = 0.0052
		_casing_mesh.height = 0.026
		_casing_mesh.radial_segments = 8
		_casing_mesh.rings = 1
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = Color(0.92, 0.72, 0.30)
		cmat.metallic = 0.94
		cmat.roughness = 0.22
		_casing_mesh.material = cmat
	if _hull_mesh == null:
		_hull_mesh = CylinderMesh.new()
		_hull_mesh.top_radius = 0.0090
		_hull_mesh.bottom_radius = 0.0094
		_hull_mesh.height = 0.062
		_hull_mesh.radial_segments = 8
		_hull_mesh.rings = 1
		var hmat := StandardMaterial3D.new()
		hmat.albedo_color = Color(0.68, 0.06, 0.04)
		hmat.metallic = 0.14
		hmat.roughness = 0.34
		_hull_mesh.material = hmat


func _build_rig() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.72
	col.shape = cap
	col.position = Vector3(0, 0.86, 0)
	add_child(col)

	head = Node3D.new()
	head.position = Vector3(0, 1.56, 0)
	add_child(head)

	# Intermediary mount receives per-frame _process ADS height & roll so Camera3D's own local transform
	# stays identity, silencing Godot's per-2048-frame "Interpolated Camera3D triggered from outside physics process"
	# while preserving 240Hz mouse-look and smooth physics-interpolated movement!
	camera_mount = Node3D.new()
	camera_mount.name = "CameraMount"
	head.add_child(camera_mount)

	camera = Camera3D.new()
	camera.fov = 94.0
	camera.near = 0.03
	camera.far = 150.0
	camera.current = true
	camera.cull_mask = 0xFFFFF
	cam_attrs = CameraAttributesPractical.new()
	cam_attrs.dof_blur_far_enabled = false
	cam_attrs.dof_blur_near_enabled = false
	cam_attrs.dof_blur_amount = 0.075
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		cam_attrs.auto_exposure_enabled = true
		cam_attrs.auto_exposure_scale = 0.68
		cam_attrs.auto_exposure_speed = 1.8
		cam_attrs.auto_exposure_min_sensitivity = 320.0
		cam_attrs.auto_exposure_max_sensitivity = 960.0
	camera.attributes = cam_attrs
	camera_mount.add_child(camera)

	interact_ray = RayCast3D.new()
	interact_ray.target_position = Vector3(0, 0, -3.2)
	interact_ray.collision_mask = 1 | 16
	camera.add_child(interact_ray)

	weapon_clearance = Node3D.new()
	camera.add_child(weapon_clearance)
	weapon_pivot = Node3D.new()
	weapon_clearance.add_child(weapon_pivot)

	weapon_rig_holder = Node3D.new()
	weapon_pivot.add_child(weapon_rig_holder)

	vm_rim = OmniLight3D.new()
	vm_rim.light_color = Color(0.86, 0.90, 0.96)
	vm_rim.light_energy = 0.16
	vm_rim.light_volumetric_fog_energy = 0.0
	vm_rim.omni_range = 1.8
	vm_rim.omni_attenuation = 1.6
	vm_rim.light_cull_mask = 2
	vm_rim.shadow_enabled = false
	vm_rim.light_bake_mode = Light3D.BAKE_DISABLED
	vm_rim.position = Vector3(-0.24, 0.15, -0.04)
	camera.add_child(vm_rim)

	# REAL BODYCAM viewmodel fill: a soft spot riding the weapon light (see _update_vm_fill), on every renderer.
	# A spot on purpose. The Compatibility renderer lights each mesh with at most 8 omni AND 8 spot lights, picked in
	# no particular order: the lobby alone has 11 omnis in reach, so an omni fill was dropped at random. Almost nothing
	# else is a spot, so this one always makes the cut. It is always visible (zero energy when idle / in CLASSIC), so
	# the light set of the viewmodel never changes mid-fight.
	var fill_compat := RenderingServer.get_current_rendering_method() == "gl_compatibility" or OS.has_feature("web")
	vm_fill = SpotLight3D.new()
	vm_fill.spot_range = 2.4
	vm_fill.spot_attenuation = 0.85
	vm_fill.spot_angle = 64.0
	vm_fill.spot_angle_attenuation = 0.75
	vm_fill.name = "ViewmodelFill"
	vm_fill.light_color = Color(0.93, 0.95, 1.0)
	vm_fill.light_energy = 0.0
	vm_fill.light_specular = 0.22
	vm_fill.light_volumetric_fog_energy = 0.0
	vm_fill.light_cull_mask = 2
	vm_fill.shadow_enabled = false
	vm_fill.light_bake_mode = Light3D.BAKE_DISABLED
	vm_fill.position = Vector3(-0.02, 0.10, 0.30)
	camera.add_child(vm_fill)
	if not fill_compat:
		vm_warm = OmniLight3D.new()
		vm_warm.name = "ViewmodelWarmFill"
		vm_warm.light_color = Color(1.0, 0.80, 0.60)
		vm_warm.light_energy = 0.0
		vm_warm.light_specular = 0.0
		vm_warm.light_volumetric_fog_energy = 0.0
		vm_warm.omni_range = 1.7
		vm_warm.omni_attenuation = 1.3
		vm_warm.light_cull_mask = 2
		vm_warm.shadow_enabled = false
		vm_warm.light_bake_mode = Light3D.BAKE_DISABLED
		vm_warm.position = Vector3(0.30, -0.20, 0.12)
		camera.add_child(vm_warm)

	holo_quad = MeshInstance3D.new()
	var hqm := QuadMesh.new()
	hqm.size = Vector2(0.014, 0.014)
	holo_quad.mesh = hqm
	var hmat := ShaderMaterial.new()
	hmat.render_priority = 8
	hmat.shader = load("res://shaders/holographic_sight.gdshader")
	holo_quad.material_override = hmat
	holo_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holo_quad.layers = 2
	weapon_pivot.add_child(holo_quad)

	# Optional red-dot: lazy-loaded on first holo/optic weapon equip or optic attachment (saves ~20ms & VRAM at boot!)
	optic_hood = Node3D.new()
	optic_hood.name = "ModularOpticHood"
	optic_hood.visible = false
	weapon_pivot.add_child(optic_hood)

	flashlight = SpotLight3D.new()
	flashlight.light_color = Color(0.96, 0.98, 1.0)
	flashlight.light_energy = 28.0
	flashlight.light_size = 0.0
	flashlight.light_indirect_energy = 1.0
	flashlight.light_volumetric_fog_energy = 0.72
	flashlight.light_bake_mode = Light3D.BAKE_DISABLED
	flashlight.spot_range = 26.0
	flashlight.spot_attenuation = 1.12
	flashlight.spot_angle = 55.0
	flashlight.spot_angle_attenuation = 0.68
	flashlight.shadow_enabled = true
	var is_compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	flashlight.shadow_bias = 0.055 if is_compat else 0.025
	flashlight.shadow_normal_bias = 1.35 if is_compat else 0.45
	flashlight.shadow_caster_mask = 1 | 8
	flashlight.light_cull_mask = 0xFFFFD
	# Tactical LED gobo (hot-spot + reflector ring + lens dust) on Desktop Forward+ only;
	# WebGL2 / Compatibility keeps a plain projector-free spot for rock-solid stability.
	flashlight.light_projector = null
	if not is_compat and not OS.has_feature("web"):
		var gobo_tex: Texture2D = load("res://assets/textures/flashlight_gobo.png") as Texture2D if ResourceLoader.exists("res://assets/textures/flashlight_gobo.png") else null
		if gobo_tex == null and ResourceLoader.exists("res://assets/textures/flashlight_cookie.png"):
			gobo_tex = load("res://assets/textures/flashlight_cookie.png") as Texture2D
		flashlight.light_projector = gobo_tex
	flashlight.position = Vector3(0.09, -0.07, -0.44)
	camera.add_child(flashlight)
	if not defer_combat_init:
		_preload_flashlight_click() # first F press must not hit the disk mid-fight

	# Outer spill: Forward+ keeps it disabled (the gobo carries the reflector halo). Compatibility / WebGL2 has no gobo:
	# there it is a wide soft unshadowed spot riding the weapon light (_update_flashlight_spill), always visible at zero
	# energy so toggling the light never changes the light set.
	flashlight_spill = SpotLight3D.new()
	flashlight_spill.name = "FlashlightSpill"
	flashlight_spill.light_energy = 0.0
	flashlight_spill.spot_range = 0.01
	flashlight_spill.shadow_enabled = false
	flashlight_spill.light_bake_mode = Light3D.BAKE_DISABLED
	flashlight_spill.visible = false
	if is_compat:
		flashlight_spill.spot_range = 5.5
		flashlight_spill.spot_attenuation = 1.6
		flashlight_spill.spot_angle = 72.0
		# Compatibility's cone exponent: ~3 fades the halo out to nothing at its rim (0.9 ended on a visible ring)
		flashlight_spill.spot_angle_attenuation = 3.0
		flashlight_spill.light_specular = 0.08
		flashlight_spill.light_volumetric_fog_energy = 0.0
		flashlight_spill.light_cull_mask = 0xFFFFD
		flashlight_spill.visible = true
	camera.add_child(flashlight_spill)

	# Single unshadowed dynamic bounce light driven by the flashlight hit ray (zero GI grid relight)
	flashlight_bounce = OmniLight3D.new()
	flashlight_bounce.top_level = true
	flashlight_bounce.light_color = Color(0.92, 0.88, 0.82)
	flashlight_bounce.light_energy = 0.0
	flashlight_bounce.light_specular = 0.0
	flashlight_bounce.light_volumetric_fog_energy = 0.0
	flashlight_bounce.light_bake_mode = Light3D.BAKE_DISABLED
	flashlight_bounce.shadow_enabled = false
	flashlight_bounce.omni_range = 4.5
	flashlight_bounce.omni_attenuation = 2.0
	flashlight_bounce.light_cull_mask = 0xFFFFD
	flashlight_bounce.visible = false
	camera.add_child(flashlight_bounce)

	# Corrected cone orientation: narrow tip at emitter (-0.45) expanding outward toward -Z!
	flashlight_cone = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.15
	cm.bottom_radius = 0.025
	cm.height = 5.0
	cm.radial_segments = 24
	cm.rings = 4
	cm.cap_top = false
	cm.cap_bottom = false
	flashlight_cone.mesh = cm
	var cmat := ShaderMaterial.new()
	cmat.shader = load("res://shaders/flashlight_vol.gdshader")
	cmat.set_shader_parameter("intensity", 0.009)
	flashlight_cone.material_override = cmat
	flashlight_cone.position = Vector3(0.09, -0.07, -2.95)
	flashlight_cone.rotation.x = -PI * 0.5
	flashlight_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.add_child(flashlight_cone)

	# Camera-following ambient floating dust motes (lit strictly by real flashlight/lamps!)
	# Deferred on staged Title boot: GPUParticles3D triggers ~2.9s of cold ANGLE shader linking + gunsmoke_wisp load!
	if not defer_combat_init:
		_build_dust_motes()

	# World muzzle flash light + dedicated viewmodel flash light
	# On gl_compatibility (WebGL2), keep pooled dynamic lights visible with energy=0.0 so firing, grenades &
	# flashlight toggles NEVER trigger Godot Compatibility's 1-2s shader-variant recompile or shadow FBO rebuild!
	_is_compat_renderer = (RenderingServer.get_current_rendering_method() == "gl_compatibility")
	# Floor fire cards are pooled lazily inside an invisible scene-tree container (zero startup cost, 0 orphan nodes!)
	_floor_card_pool = Node3D.new()
	_floor_card_pool.name = "FloorCardPool"
	_floor_card_pool.visible = false
	add_child(_floor_card_pool)
	muzzle_light = OmniLight3D.new()
	muzzle_light.light_color = Color(1.0, 0.78, 0.44)
	muzzle_light.light_energy = 0.0
	muzzle_light.light_volumetric_fog_energy = 0.0
	muzzle_light.omni_range = 5.5
	muzzle_light.omni_attenuation = 1.65
	muzzle_light.shadow_enabled = false
	muzzle_light.light_bake_mode = Light3D.BAKE_DISABLED
	muzzle_light.light_cull_mask = 0xFFFFD
	muzzle_light.visible = _is_compat_renderer
	weapon_pivot.add_child(muzzle_light)

	muzzle_vm_light = OmniLight3D.new()
	muzzle_vm_light.light_color = Color(1.0, 0.72, 0.36)
	muzzle_vm_light.light_energy = 0.0
	muzzle_vm_light.light_volumetric_fog_energy = 0.0
	muzzle_vm_light.omni_range = 1.4
	muzzle_vm_light.omni_attenuation = 1.8
	muzzle_vm_light.shadow_enabled = false
	muzzle_vm_light.light_bake_mode = Light3D.BAKE_DISABLED
	muzzle_vm_light.light_cull_mask = 2
	muzzle_vm_light.visible = _is_compat_renderer
	weapon_pivot.add_child(muzzle_vm_light)

	if _is_compat_renderer:
		_fx_flash_light = OmniLight3D.new()
		_fx_flash_light.top_level = true
		_fx_flash_light.light_color = Color(1.0, 0.82, 0.50)
		_fx_flash_light.light_energy = 0.0
		_fx_flash_light.omni_range = 14.0
		_fx_flash_light.omni_attenuation = 1.2
		_fx_flash_light.shadow_enabled = false
		_fx_flash_light.light_bake_mode = Light3D.BAKE_DISABLED
		_fx_flash_light.light_cull_mask = 0xFFFFD
		_fx_flash_light.light_volumetric_fog_energy = 0.0
		_fx_flash_light.visible = true
		add_child(_fx_flash_light)
		_fx_flash_spot = SpotLight3D.new()
		_fx_flash_spot.name = "FragFlashSpot"
		_fx_flash_spot.top_level = true
		_fx_flash_spot.light_color = Color(1.0, 0.88, 0.70)
		_fx_flash_spot.light_energy = 0.0
		_fx_flash_spot.spot_range = 18.0
		_fx_flash_spot.spot_attenuation = 0.75
		_fx_flash_spot.spot_angle = 88.0
		_fx_flash_spot.spot_angle_attenuation = 0.45
		_fx_flash_spot.shadow_enabled = false
		_fx_flash_spot.light_bake_mode = Light3D.BAKE_DISABLED
		_fx_flash_spot.light_cull_mask = 0xFFFFD
		_fx_flash_spot.light_volumetric_fog_energy = 0.0
		_fx_flash_spot.visible = true
		add_child(_fx_flash_spot)
		_fx_flash_spot.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, -200.0, 0.0))
		# Second (and last) pooled world light on this renderer: the burning-pool firelight. Always visible at zero
		# energy, so lighting a fire never changes the light set of nearby draws (no shader-variant link mid-fight).
		# It is a wide downward SPOT hung over the fire, not an omni: this renderer lights each mesh with at most 8
		# omnis picked in no particular order, and the lobby floor and walls already have 11 in reach, so an omni
		# firelight (the borrowed _fx_flash_light before it) simply was not drawn there. Spots have their own budget
		# of 8 and only the weapon light uses it.
		_pool_fire_light = SpotLight3D.new()
		_pool_fire_light.name = "PoolFireLight"
		_pool_fire_light.top_level = true
		_pool_fire_light.light_color = Color(1.0, 0.44, 0.09)
		_pool_fire_light.light_energy = 0.0
		_pool_fire_light.spot_range = 14.0
		_pool_fire_light.spot_attenuation = 0.85
		_pool_fire_light.spot_angle = 86.0
		_pool_fire_light.spot_angle_attenuation = 0.35
		_pool_fire_light.shadow_enabled = false
		_pool_fire_light.light_bake_mode = Light3D.BAKE_DISABLED
		_pool_fire_light.light_cull_mask = 0xFFFFD
		_pool_fire_light.light_volumetric_fog_energy = 0.0
		_pool_fire_light.visible = true
		add_child(_pool_fire_light)
		_pool_fire_light.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, -200.0, 0.0))

	if OS.has_feature("web"):
		# WebGL2 shader-permutation lock: keep every mesh in the camera frustum (world + viewmodel) touched by at
		# least one SpotLight (and in Campaign, one OmniLight) at sub-8bit energy (0.0001, specular=0 -> 0 pixel delta).
		# Eliminates Godot GLES3's 4x (OMNI/NO_OMNI x SPOT/NO_SPOT) shader recompiles on room entry & flashlight toggle!
		_web_guard_spot = SpotLight3D.new()
		_web_guard_spot.name = "WebGuardSpot"
		_web_guard_spot.light_color = Color.WHITE
		_web_guard_spot.light_energy = 0.0001
		_web_guard_spot.light_specular = 0.0
		_web_guard_spot.light_volumetric_fog_energy = 0.0
		_web_guard_spot.spot_range = 80.0
		_web_guard_spot.spot_attenuation = 0.01
		_web_guard_spot.spot_angle = 89.0
		_web_guard_spot.spot_angle_attenuation = 0.01
		_web_guard_spot.shadow_enabled = false
		_web_guard_spot.light_bake_mode = Light3D.BAKE_DISABLED
		_web_guard_spot.light_cull_mask = 0xFFFFF
		_web_guard_spot.position = Vector3(0.0, 0.0, 4.0)
		_web_guard_spot.visible = true
		camera.add_child(_web_guard_spot)
		if game_manager == null or game_manager.campaign != null:
			_web_guard_omni = OmniLight3D.new()
			_web_guard_omni.name = "WebGuardOmni"
			_web_guard_omni.light_color = Color.WHITE
			_web_guard_omni.light_energy = 0.0001
			_web_guard_omni.light_specular = 0.0
			_web_guard_omni.light_volumetric_fog_energy = 0.0
			_web_guard_omni.omni_range = 80.0
			_web_guard_omni.omni_attenuation = 0.01
			_web_guard_omni.shadow_enabled = false
			_web_guard_omni.light_bake_mode = Light3D.BAKE_DISABLED
			_web_guard_omni.light_cull_mask = 0xFFFFF
			_web_guard_omni.position = Vector3.ZERO
			_web_guard_omni.visible = true
			camera.add_child(_web_guard_omni)

	if not defer_combat_init:
		_build_muzzle_flash_rig()
		_build_muzzle_smoke()

	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0 and not OS.has_feature("web"):
		# Look-ahead hard limiter (replaces the old soft AudioEffectLimiter, which let clustered blasts sit ON its
		# -0.3 dBFS ceiling for 0.1-0.6 % of their samples): it predicts each peak and eases the gain down ahead of it,
		# so nothing ever reaches -0.3 dBFS and a big cluster keeps its weight instead of being ducked away.
		# WebGL2 single-threaded Sample playback does not process bus effects; skipping keeps Master zero-overhead.
		var has_limiter := false
		for bi in range(AudioServer.get_bus_effect_count(master_idx) - 1, -1, -1):
			var fx := AudioServer.get_bus_effect(master_idx, bi)
			if fx is AudioEffectLimiter:
				AudioServer.remove_bus_effect(master_idx, bi)
			elif fx is AudioEffectHardLimiter:
				has_limiter = true
		if not has_limiter:
			var lim := AudioEffectHardLimiter.new()
			lim.ceiling_db = MASTER_CEILING_DB
			lim.pre_gain_db = 0.0
			lim.release = 0.05
			AudioServer.add_bus_effect(master_idx, lim)

	# Everyday combat sits ~3.5 dB under the old levels, so regular shots and melee stay clear of the -0.3 dBFS
	# limiter ceiling and a frag detonation keeps real dynamic punch above them
	sfx_gun = AudioStreamPlayer.new()
	sfx_gun.volume_db = -4.5
	sfx_gun.max_polyphony = 6
	add_child(sfx_gun)
	_sfx_gun_pool.clear()
	for _gi in range(6):
		var gp := AudioStreamPlayer.new()
		gp.volume_db = -4.5
		add_child(gp)
		_sfx_gun_pool.append(gp)

	sfx_misc = AudioStreamPlayer.new()
	sfx_misc.volume_db = -5.0
	add_child(sfx_misc)

	sfx_reload = AudioStreamPlayer.new()
	sfx_reload.volume_db = -3.0
	add_child(sfx_reload)
	_sfx_reload_pool.clear()
	for _ri in range(4):
		var rp := AudioStreamPlayer.new()
		rp.volume_db = -3.0
		add_child(rp)
		_sfx_reload_pool.append(rp)

	sfx_bow_draw = AudioStreamPlayer.new()
	sfx_bow_draw.volume_db = -3.5
	add_child(sfx_bow_draw)

	sfx_flame_loop = AudioStreamPlayer.new()
	sfx_flame_loop.volume_db = -28.0
	add_child(sfx_flame_loop)
	sfx_flame_fx = AudioStreamPlayer.new()
	sfx_flame_fx.volume_db = -2.0
	sfx_flame_fx.max_polyphony = 2
	add_child(sfx_flame_fx)
	if not _is_compat_renderer and not OS.has_feature("web"):
		# Desktop Forward+ only: one persistent warm firelight that rides the stream (never allocated mid-fight)
		_flame_light = OmniLight3D.new()
		_flame_light.name = "FlameStreamLight"
		_flame_light.top_level = true
		_flame_light.light_color = Color(1.0, 0.52, 0.16)
		_flame_light.light_energy = 0.0
		_flame_light.omni_range = 9.0
		_flame_light.omni_attenuation = 1.15
		_flame_light.shadow_enabled = false
		_flame_light.light_bake_mode = Light3D.BAKE_DISABLED
		_flame_light.light_cull_mask = 0xFFFFD
		_flame_light.light_volumetric_fog_energy = 0.9
		_flame_light.visible = false
		add_child(_flame_light)

	sfx_step = AudioStreamPlayer.new()
	sfx_step.volume_db = -10.5
	add_child(sfx_step)
	if not defer_combat_init:
		sfx_step.stream = TextureDedup.claim("res://assets/audio/footstep.wav")
		_surface_steps_loaded = true
		_load_surface_footsteps()

	sfx_armor_fb = AudioStreamPlayer.new()
	sfx_armor_fb.volume_db = -7.0
	add_child(sfx_armor_fb)

	sfx_hit = AudioStreamPlayer.new()
	sfx_hit.volume_db = -5.0
	add_child(sfx_hit)

	sfx_hit_tick = AudioStreamPlayer.new()
	sfx_hit_tick.volume_db = -5.5
	add_child(sfx_hit_tick)

	# Second impact layer: the anatomical reaction (bone, flesh, skull) stacked on the weapon's own impact
	sfx_melee_aux = AudioStreamPlayer.new()
	sfx_melee_aux.volume_db = -2.0
	add_child(sfx_melee_aux)
	sfx_melee_layer = AudioStreamPlayer.new()
	sfx_melee_layer.volume_db = -3.0
	add_child(sfx_melee_layer)

	sfx_casing = AudioStreamPlayer.new()
	sfx_casing.volume_db = -9.0
	add_child(sfx_casing)

	sfx_hurt = AudioStreamPlayer.new()
	sfx_hurt.volume_db = -1.5
	add_child(sfx_hurt)

	sfx_slash = AudioStreamPlayer.new()
	sfx_slash.volume_db = -1.0
	add_child(sfx_slash)

	sfx_heart = AudioStreamPlayer.new()
	sfx_heart.volume_db = -60.0
	if _sfx_heartbeat:
		if _sfx_heartbeat is AudioStreamWAV:
			(_sfx_heartbeat as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			(_sfx_heartbeat as AudioStreamWAV).loop_end = int(round(_sfx_heartbeat.get_length() * float((_sfx_heartbeat as AudioStreamWAV).mix_rate)))
		sfx_heart.stream = _sfx_heartbeat
	add_child(sfx_heart)
	_setup_room_audio()

	if not skip_initial_weapon_prebuild and not defer_combat_init:
		_prebuild_weapon_rigs()
		_initial_weapon_built = true


func _setup_room_audio() -> void:
	# WebGL2 single-threaded Sample playback ignores bus effects AND Godot 4.7's JS Bus.addAt(-1) shifts Master off
	# index 0 so a subsequent set_bus_send() disconnects Master from AudioContext.destination (silencing all audio).
	# Keep every Web voice directly on Master; Desktop retains full room reverb and wall-occlusion buses untouched.
	if not OS.has_feature("web"):
		var room := AudioServer.get_bus_index(ROOM_BUS)
		if room < 0:
			AudioServer.add_bus()
			room = AudioServer.bus_count - 1
			AudioServer.set_bus_name(room, ROOM_BUS)
			var reverb := AudioEffectReverb.new()
			reverb.room_size = 0.46
			reverb.damping = 0.72
			reverb.predelay_msec = 18.0
			reverb.wet = 0.085
			reverb.dry = 0.98
			AudioServer.add_bus_effect(room, reverb)
		if AudioServer.get_bus_index(OCCLUDED_BUS) < 0:
			AudioServer.add_bus()
			var occluded := AudioServer.bus_count - 1
			AudioServer.set_bus_name(occluded, OCCLUDED_BUS)
			AudioServer.set_bus_send(occluded, ROOM_BUS)
			var wall_filter := AudioEffectLowPassFilter.new()
			wall_filter.cutoff_hz = 2450.0
			wall_filter.resonance = 0.5
			AudioServer.add_bus_effect(occluded, wall_filter)
		for voice in get_children():
			if voice is AudioStreamPlayer and voice != sfx_heart and voice != sfx_hit_tick:
				voice.bus = ROOM_BUS
	_tinnitus = AudioStreamPlayer.new()
	_tinnitus.name = "PostBlastRing"
	add_child(_tinnitus)
	if not OS.has_feature("web"):
		_concussion_filter = AudioEffectLowPassFilter.new()
		_concussion_filter.cutoff_hz = 20000.0
		_concussion_filter.resonance = 0.5
		AudioServer.add_bus_effect(0, _concussion_filter, 0)
		AudioServer.set_bus_effect_enabled(0, 0, false)


func _ensure_ring_tone() -> void:
	if _ring_tone != null:
		return
	# A quiet descending two-partial tone, with a short attack and a smooth release (synthesized lazily on first blast).
	_ring_tone = AudioStreamWAV.new()
	_ring_tone.format = AudioStreamWAV.FORMAT_16_BITS
	_ring_tone.mix_rate = 16000
	var samples := PackedByteArray()
	samples.resize(80000)
	var phase := 0.0
	for i in 40000:
		var t := float(i) / 16000.0
		phase += TAU * (2130.0 + 115.0 * exp(-t * 3.0)) / 16000.0
		var envelope := smoothstep(0.015, 0.08, t) * (1.0 - smoothstep(0.18, 2.48, t))
		samples.encode_s16(i * 2, roundi(6500.0 * envelope * (sin(phase) + 0.12 * sin(phase * 1.013))))
	_ring_tone.data = samples


func _ensure_optic_hood() -> void:
	if _optic_built or not is_instance_valid(optic_hood):
		return
	_optic_built = true
	var optic_ps := load("res://assets/models/optic_reflex_rmr.glb") as PackedScene if ResourceLoader.exists("res://assets/models/optic_reflex_rmr.glb") else null
	if optic_ps == null:
		return
	var optic := optic_ps.instantiate() as Node3D
	optic.name = "ReflexRMR"
	TextureDedup.dedup_subtree(optic)
	optic_hood.add_child(optic)
	var lens_mat := StandardMaterial3D.new()
	lens_mat.albedo_color = Color(0.10, 0.22, 0.20, 0.14)
	lens_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lens_mat.roughness = 0.04
	lens_mat.metallic = 0.25
	lens_mat.metallic_specular = 0.9
	lens_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	lens_mat.render_priority = 6
	for mn in optic.find_children("*", "MeshInstance3D", true, false):
		var mi := mn as MeshInstance3D
		mi.layers = 2
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if str(mi.name).begins_with("Lens"):
			mi.material_override = lens_mat
		elif mi.mesh:
			for si in mi.mesh.get_surface_count():
				var hm := mi.get_active_material(si) as StandardMaterial3D
				if hm == null:
					continue
				var hd := hm.duplicate() as StandardMaterial3D
				hd.albedo_color = Color(0.76, 0.76, 0.78)
				hd.metallic_specular = 0.28
				hd.roughness = minf(1.0, hd.roughness * 1.08)
				mi.set_surface_override_material(si, hd)
	_optic_clamp = optic.find_child("Clamp", true, false) as Node3D
	_optic_riser = optic.find_child("CarryRiser", true, false) as Node3D


func _concussion_slot() -> int:
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, i) == _concussion_filter:
			return i
	return -1


func _start_concussion(strength: float) -> void:
	if _concussion_filter == null:
		return
	_ensure_ring_tone()
	if _tinnitus and _tinnitus.stream == null:
		_tinnitus.stream = _ring_tone
	if _concussion_left <= 0.0:
		var slot := _concussion_slot()
		if slot >= 0:
			AudioServer.set_bus_effect_enabled(0, slot, true)
	_concussion_strength = maxf(strength, _concussion_strength * _concussion_left / maxf(_concussion_duration, 0.01))
	_concussion_duration = lerpf(1.5, 2.45, _concussion_strength)
	_concussion_left = _concussion_duration
	_tinnitus.volume_db = lerpf(-18.0, -8.0, _concussion_strength)
	_tinnitus.pitch_scale = 2.5 / _concussion_duration
	_tinnitus.play()


func _update_concussion(dt: float) -> void:
	if _concussion_left <= 0.0:
		return
	_concussion_left = maxf(0.0, _concussion_left - dt)
	var elapsed := _concussion_duration - _concussion_left
	var envelope := smoothstep(0.015, 0.065, elapsed) * (1.0 - smoothstep(0.14, _concussion_duration, elapsed))
	var cutoff := lerpf(2300.0, 700.0, pow(_concussion_strength, 0.6))
	_concussion_filter.cutoff_hz = exp(lerpf(log(20000.0), log(cutoff), envelope))
	if _concussion_left <= 0.0:
		_clear_concussion()


func _clear_concussion() -> void:
	_concussion_left = 0.0
	_concussion_strength = 0.0
	if _concussion_filter:
		var slot := _concussion_slot()
		if slot >= 0:
			AudioServer.set_bus_effect_enabled(0, slot, false)
		_concussion_filter.cutoff_hz = 20000.0
	if is_instance_valid(_tinnitus):
		_tinnitus.stop()


func _build_dust_motes() -> void:
	dust_motes = GPUParticles3D.new()
	dust_motes.amount = 140
	dust_motes.lifetime = 5.0
	dust_motes.preprocess = 0.0 if OS.has_feature("web") else 2.0
	dust_motes.local_coords = false
	dust_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust_motes.visibility_aabb = AABB(Vector3(-8, -5, -10), Vector3(16, 10, 14))
	dust_motes.position = Vector3(0.0, 0.0, -5.8)

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(4.2, 2.2, 3.0)
	pm.direction = Vector3(0.15, 0.4, 0.1).normalized()
	pm.spread = 180.0
	pm.initial_velocity_min = 0.03
	pm.initial_velocity_max = 0.10
	pm.gravity = Vector3(0.0, 0.015, 0.0)
	pm.scale_min = 0.45
	pm.scale_max = 1.0
	pm.color = Color(0.68, 0.72, 0.78, 0.11)
	dust_motes.process_material = pm

	var qm := QuadMesh.new()
	qm.size = Vector2(0.013, 0.013)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	if ResourceLoader.exists("res://assets/textures/gunsmoke_wisp.png"):
		sm.albedo_texture = load("res://assets/textures/gunsmoke_wisp.png")
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.material = sm
	dust_motes.draw_pass_1 = qm
	camera.add_child(dust_motes)


## WebGL2 Title Frame-1 shader deduplication: _web_guard_spot / _web_guard_omni stay permanently active on camera,
## so _fx_flash_spot stays safely parked until a frag detonation needs it.
func align_web_title_spot_guard(active: bool) -> void:
	if _web_guard_spot != null and is_instance_valid(_web_guard_spot):
		return
	if _fx_flash_spot == null or not is_instance_valid(_fx_flash_spot):
		return
	if active and camera != null and is_instance_valid(camera):
		var cxf := camera.global_transform
		_fx_flash_spot.light_energy = 0.0
		_fx_flash_spot.spot_range = 34.0
		_fx_flash_spot.spot_angle = 88.0
		_fx_flash_spot.global_transform = Transform3D(cxf.basis, cxf.origin + cxf.basis.z * 2.5)
	else:
		_fx_flash_spot.light_energy = 0.0
		_fx_flash_spot.spot_range = 18.0
		_fx_flash_spot.spot_angle = 88.0


## Ensures camera-attached WebGL2 warmup FX (dust motes + volumetric beam cone) are built and visible during
## background staging when player.process_mode is disabled so they never compile their first shader mid-play.
func ensure_web_warmup_fx_visible(on: bool) -> void:
	if on and dust_motes == null:
		_build_dust_motes()
		if WebMaterialCanon.enabled and dust_motes != null:
			WebMaterialCanon.apply_tree(dust_motes)
	if dust_motes != null and is_instance_valid(dust_motes):
		dust_motes.visible = true
		dust_motes.emitting = on
	if flashlight_cone != null and is_instance_valid(flashlight_cone):
		flashlight_cone.visible = on if on else _should_show_flashlight_cone()


func _build_muzzle_flash_rig() -> void:
	muzzle_flash_rig = Node3D.new()
	muzzle_flash_rig.visible = false
	weapon_pivot.add_child(muzzle_flash_rig)

	var flash_shader := load("res://shaders/muzzle_flash.gdshader") as Shader
	var front_tex := load("res://assets/textures/muzzle_flash_front.png")
	var side_tex := load("res://assets/textures/muzzle_flash_side.png")

	var f_mat := ShaderMaterial.new()
	f_mat.shader = flash_shader
	f_mat.set_shader_parameter("shape_tex", front_tex)
	f_mat.set_shader_parameter("is_side", 0.0)
	f_mat.set_shader_parameter("intensity", 3.1)
	f_mat.set_shader_parameter("cool_t", 0.0)
	_flash_mats.append(f_mat)

	var front_mi := MeshInstance3D.new()
	var fq := QuadMesh.new()
	fq.size = Vector2(0.24, 0.24)
	front_mi.mesh = fq
	front_mi.material_override = f_mat
	front_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	front_mi.layers = 2
	muzzle_flash_rig.add_child(front_mi)

	var s_mat := ShaderMaterial.new()
	s_mat.shader = flash_shader
	s_mat.set_shader_parameter("shape_tex", side_tex)
	s_mat.set_shader_parameter("is_side", 1.0)
	s_mat.set_shader_parameter("intensity", 2.8)
	s_mat.set_shader_parameter("cool_t", 0.0)
	_flash_mats.append(s_mat)

	for roll_z: float in [0.0, PI * 0.5]:
		var holder := Node3D.new()
		holder.rotation.z = roll_z
		var side_mi := MeshInstance3D.new()
		var sq := QuadMesh.new()
		sq.size = Vector2(0.35, 0.16)
		side_mi.mesh = sq
		side_mi.material_override = s_mat
		side_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		side_mi.layers = 2
		side_mi.rotation.y = PI * 0.5
		side_mi.position = Vector3(0.0, 0.0, -0.15)
		holder.add_child(side_mi)
		muzzle_flash_rig.add_child(holder)


func _build_muzzle_smoke() -> void:
	muzzle_smoke = GPUParticles3D.new()
	muzzle_smoke.emitting = false
	if _is_compat_renderer or OS.has_feature("web"):
		muzzle_smoke.one_shot = true
		muzzle_smoke.explosiveness = 0.90
		muzzle_smoke.amount = 6
	else:
		muzzle_smoke.amount = 24
	muzzle_smoke.lifetime = 1.05
	muzzle_smoke.local_coords = false
	muzzle_smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 0.85, -0.35)
	pm.spread = 24.0
	pm.initial_velocity_min = 0.25
	pm.initial_velocity_max = 0.80
	pm.gravity = Vector3(0.0, 0.45, 0.0)
	pm.damping_min = 0.9
	pm.damping_max = 1.6
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.scale_min = 0.45
	pm.scale_max = 1.25
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.18, 1.0])
	grad.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.0)])
	var grad_tex := GradientTexture1D.new()
	grad_tex.gradient = grad
	pm.color_ramp = grad_tex
	muzzle_smoke.process_material = pm

	var qm := QuadMesh.new()
	qm.size = Vector2(0.14, 0.14)
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/soft_lit_particle.gdshader")
	sm.set_shader_parameter("albedo_tex", load("res://assets/textures/gunsmoke_wisp.png"))
	sm.set_shader_parameter("tint_color", Color(0.72, 0.74, 0.78, 0.16))
	sm.set_shader_parameter("soft_fade_dist", 0.24)
	sm.set_shader_parameter("near_fade_start", 0.10)
	sm.set_shader_parameter("near_fade_end", 0.38)
	sm.set_shader_parameter("wrap_lighting", 0.72)
	sm.set_shader_parameter("max_lit", 0.85)
	qm.material = sm
	muzzle_smoke.draw_pass_1 = qm
	weapon_pivot.add_child(muzzle_smoke)
	if _is_compat_renderer or OS.has_feature("web"):
		for i in 3:
			var wisp := GPUParticles3D.new()
			wisp.amount = 1
			wisp.one_shot = true
			wisp.explosiveness = 1.0
			wisp.lifetime = 0.70
			wisp.emitting = false
			wisp.local_coords = false
			wisp.process_material = pm
			wisp.draw_pass_1 = qm
			wisp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			muzzle_smoke.add_child(wisp)
			_heat_wisps.append(wisp)


func _prep_viewmodel_node(n: Node) -> void:
	if n is GeometryInstance3D:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.layers = 2
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			var source := n.get_active_material(i) as StandardMaterial3D
			if source == null:
				continue
			var mname := str(source.resource_name).to_lower()
			if mname.begins_with("aaa_"):
				# Preserve Blender 5.3 authored PBR materials intact!
				continue
			if mname.begins_with("arms"):
				var cloth := source.duplicate() as StandardMaterial3D
				if ResourceLoader.exists("res://assets/textures/field_glove_albedo.jpg"):
					cloth.albedo_texture = load("res://assets/textures/field_glove_albedo.jpg")
				cloth.albedo_color = Color(0.56, 0.56, 0.54)
				cloth.normal_scale = 1.35
				cloth.roughness = 0.92
				cloth.metallic = 0.0
				cloth.metallic_specular = 0.05
				cloth.rim_enabled = false
				n.set_surface_override_material(i, cloth)
			elif (source.roughness_texture != null or source.metallic_texture != null) and not ("m16" in mname or "remington" in mname or "shotgun" in mname or "glock" in mname or mname == "material" or "magazine_m16a2" in n.name.to_lower()):
				# Preserve real Objaverse PBR textures & metallic/roughness maps (MP5A3, Melee, Grenades, new firearms)!
				continue
			else:
				var gun := source.duplicate() as StandardMaterial3D
				var nname := n.name.to_lower()
				if "magazine_m16a2" in nname:
					gun.albedo_color = Color(2.35, 2.40, 2.24)
					gun.metallic = 0.48
					gun.roughness = 0.36
					gun.metallic_specular = 0.62
					gun.anisotropy_enabled = false
				elif "m16" in mname or "slide" in mname or "barrel" in mname or "reflex" in mname or "frame" in mname or "bolt" in mname or "mag" in mname or "charge" in mname or gun.metallic > 0.20:
					gun.metallic = 0.56
					gun.roughness = 0.44
					gun.metallic_specular = 0.56
					gun.anisotropy_enabled = false
				elif mname == "material" or "remington" in mname or "shotgun" in mname:
					gun.metallic = clampf(maxf(gun.metallic, 0.38), 0.35, 0.66)
					gun.roughness = clampf(gun.roughness, 0.38, 0.58)
					gun.metallic_specular = 0.48
					gun.anisotropy_enabled = false
				else:
					gun.metallic = 0.04
					gun.roughness = clampf(gun.roughness, 0.48, 0.65)
				n.set_surface_override_material(i, gun)
	for c in n.get_children():
		_prep_viewmodel_node(c)


const _TAMED_METAL_SHADER_CODE := """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, %CULL%, diffuse_burley, specular_schlick_ggx;

uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_albedo_tex = false;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_rough_tex = false;
uniform vec4 rough_channel = vec4(0.0, 1.0, 0.0, 0.0);
uniform sampler2D metal_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_metal_tex = false;
uniform vec4 metal_channel = vec4(0.0, 0.0, 1.0, 0.0);
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_normal_tex = false;
uniform float normal_scale = 1.0;
uniform sampler2D ao_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_ao_tex = false;
uniform vec4 ao_channel = vec4(1.0, 0.0, 0.0, 0.0);
uniform float ao_light_affect = 0.0;
uniform float metallic = 0.0;
uniform float roughness = 1.0;
uniform float specular = 0.5;
uniform vec2 uv_scale = vec2(1.0);
uniform vec2 uv_offset = vec2(0.0);
uniform float rough_floor = 0.28;
uniform float albedo_peak = 0.62;

void fragment() {
	vec2 uv = UV * uv_scale + uv_offset;
	vec3 alb = albedo_color.rgb;
	if (has_albedo_tex) { alb *= texture(albedo_tex, uv).rgb; }
	float metal = metallic;
	if (has_metal_tex) { metal *= dot(texture(metal_tex, uv), metal_channel); }
	float rough = roughness;
	if (has_rough_tex) { rough *= dot(texture(rough_tex, uv), rough_channel); }
	// Machined satin finish: no mirror-smooth texels, and the metal F0 peak is capped below flat white
	rough = max(rough, rough_floor);
	float lum = dot(alb, vec3(0.2126, 0.7152, 0.0722));
	vec3 capped = alb * min(1.0, albedo_peak / max(lum, 1e-4));
	ALBEDO = mix(alb, capped, clamp(metal, 0.0, 1.0));
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = specular;
	if (has_normal_tex) {
		NORMAL_MAP = texture(normal_tex, uv).rgb;
		NORMAL_MAP_DEPTH = normal_scale;
	}
	if (has_ao_tex) {
		AO = dot(texture(ao_tex, uv), ao_channel);
		AO_LIGHT_AFFECT = ao_light_affect;
	}
}
"""
static var _tamed_metal_shader: Shader = null # cull_back variant
static var _tamed_metal_shader_2s: Shader = null # cull_disabled variant (double-sided GLB materials)


static func _tex_channel_vec(ch: int) -> Vector4:
	match ch:
		BaseMaterial3D.TEXTURE_CHANNEL_RED: return Vector4(1, 0, 0, 0)
		BaseMaterial3D.TEXTURE_CHANNEL_GREEN: return Vector4(0, 1, 0, 0)
		BaseMaterial3D.TEXTURE_CHANNEL_BLUE: return Vector4(0, 0, 1, 0)
		BaseMaterial3D.TEXTURE_CHANNEL_ALPHA: return Vector4(0, 0, 0, 1)
	return Vector4(0.3333, 0.3333, 0.3334, 0.0)


## Raise the roughness floor and cap the metallic albedo peak on every surface of a weapon GLB.
## Textured PBR surfaces move to an equivalent inline shader (StandardMaterial3D multiplies the
## roughness map, so it cannot express a floor); untextured ones just get their factors clamped.
func _tame_bright_metal_rig(root: Node, rough_floor: float, albedo_peak: float) -> void:
	if _tamed_metal_shader == null:
		_tamed_metal_shader = Shader.new()
		_tamed_metal_shader.code = _TAMED_METAL_SHADER_CODE.replace("%CULL%", "cull_back")
		_tamed_metal_shader_2s = Shader.new()
		_tamed_metal_shader_2s.code = _TAMED_METAL_SHADER_CODE.replace("%CULL%", "cull_disabled")
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var src := mi.get_active_material(s) as StandardMaterial3D
			if src == null:
				continue
			var textured := src.albedo_texture != null or src.roughness_texture != null or src.metallic_texture != null
			var exotic := src.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or src.cull_mode == BaseMaterial3D.CULL_FRONT \
				or src.uv1_triplanar or WebMaterialCanon.emits(src) or src.shading_mode != BaseMaterial3D.SHADING_MODE_PER_PIXEL
			if not textured or exotic:
				var m := src.duplicate() as StandardMaterial3D
				m.roughness = maxf(m.roughness, rough_floor) if m.roughness_texture == null else m.roughness
				var c := m.albedo_color
				var lum := 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
				if m.metallic > 0.3 and lum > albedo_peak:
					var k := albedo_peak / lum
					m.albedo_color = Color(c.r * k, c.g * k, c.b * k, c.a)
				mi.set_surface_override_material(s, m)
				continue
			var sm := ShaderMaterial.new()
			sm.shader = _tamed_metal_shader_2s if src.cull_mode == BaseMaterial3D.CULL_DISABLED else _tamed_metal_shader
			sm.resource_name = src.resource_name
			sm.set_shader_parameter("albedo_color", src.albedo_color)
			sm.set_shader_parameter("has_albedo_tex", src.albedo_texture != null)
			if src.albedo_texture: sm.set_shader_parameter("albedo_tex", src.albedo_texture)
			sm.set_shader_parameter("has_rough_tex", src.roughness_texture != null)
			if src.roughness_texture: sm.set_shader_parameter("rough_tex", src.roughness_texture)
			sm.set_shader_parameter("rough_channel", _tex_channel_vec(src.roughness_texture_channel))
			sm.set_shader_parameter("has_metal_tex", src.metallic_texture != null)
			if src.metallic_texture: sm.set_shader_parameter("metal_tex", src.metallic_texture)
			sm.set_shader_parameter("metal_channel", _tex_channel_vec(src.metallic_texture_channel))
			var has_n := src.normal_enabled and src.normal_texture != null
			sm.set_shader_parameter("has_normal_tex", has_n)
			if has_n:
				sm.set_shader_parameter("normal_tex", src.normal_texture)
				sm.set_shader_parameter("normal_scale", src.normal_scale)
			var has_ao := src.ao_enabled and src.ao_texture != null
			sm.set_shader_parameter("has_ao_tex", has_ao)
			if has_ao:
				sm.set_shader_parameter("ao_tex", src.ao_texture)
				sm.set_shader_parameter("ao_channel", _tex_channel_vec(src.ao_texture_channel))
				sm.set_shader_parameter("ao_light_affect", src.ao_light_affect)
			sm.set_shader_parameter("metallic", src.metallic)
			sm.set_shader_parameter("roughness", src.roughness)
			sm.set_shader_parameter("specular", src.metallic_specular)
			sm.set_shader_parameter("uv_scale", Vector2(src.uv1_scale.x, src.uv1_scale.y))
			sm.set_shader_parameter("uv_offset", Vector2(src.uv1_offset.x, src.uv1_offset.y))
			sm.set_shader_parameter("rough_floor", rough_floor)
			sm.set_shader_parameter("albedo_peak", albedo_peak)
			mi.set_surface_override_material(s, sm)


func _find_mesh_islands(verts: PackedVector3Array, indices: PackedInt32Array) -> Array:
	var nv := verts.size()
	var parent := PackedInt32Array()
	parent.resize(nv)
	for i in nv:
		parent[i] = i
	var tri_count := int(indices.size() / 3)
	for ti in tri_count:
		var a := indices[ti * 3]
		var b := indices[ti * 3 + 1]
		var c := indices[ti * 3 + 2]
		var ra := a
		while parent[ra] != ra:
			parent[ra] = parent[parent[ra]]
			ra = parent[ra]
		var rb := b
		while parent[rb] != rb:
			parent[rb] = parent[parent[rb]]
			rb = parent[rb]
		if ra != rb:
			parent[rb] = ra
		var rc := c
		while parent[rc] != rc:
			parent[rc] = parent[parent[rc]]
			rc = parent[rc]
		if ra != rc:
			parent[rc] = ra

	var comp_tris: Dictionary = {}
	var comp_vset: Dictionary = {}
	for ti in tri_count:
		var a := indices[ti * 3]
		var b := indices[ti * 3 + 1]
		var c := indices[ti * 3 + 2]
		var r := a
		while parent[r] != r:
			parent[r] = parent[parent[r]]
			r = parent[r]
		if not comp_tris.has(r):
			comp_tris[r] = PackedInt32Array()
			comp_vset[r] = {}
		var ta: PackedInt32Array = comp_tris[r]
		ta.append(a)
		ta.append(b)
		ta.append(c)
		comp_tris[r] = ta
		var vs: Dictionary = comp_vset[r]
		vs[a] = true
		vs[b] = true
		vs[c] = true

	var islands: Array = []
	for r in comp_tris.keys():
		var vs: Dictionary = comp_vset[r]
		var sum := Vector3.ZERO
		var min_z_v := Vector3(0.0, 0.0, 1e9)
		var max_z_v := Vector3(0.0, 0.0, -1e9)
		for vi: int in vs.keys():
			var v := verts[vi]
			sum += v
			if v.z < min_z_v.z:
				min_z_v = v
			if v.z > max_z_v.z:
				max_z_v = v
		var cnt := vs.size()
		islands.append({
			"tris": comp_tris[r],
			"count": cnt,
			"avg": sum / float(maxi(cnt, 1)),
			"min_z_v": min_z_v,
			"max_z_v": max_z_v,
		})
	return islands


func _build_submesh_from_tris(src_arrays: Array, tri_indices: PackedInt32Array, mat: Material) -> ArrayMesh:
	var am := ArrayMesh.new()
	if tri_indices.is_empty():
		return am
	var src_v: PackedVector3Array = src_arrays[Mesh.ARRAY_VERTEX]
	var has_n: bool = src_arrays[Mesh.ARRAY_NORMAL] != null
	var has_t: bool = src_arrays[Mesh.ARRAY_TANGENT] != null
	var has_uv: bool = src_arrays[Mesh.ARRAY_TEX_UV] != null
	var has_uv2: bool = src_arrays[Mesh.ARRAY_TEX_UV2] != null
	var has_col: bool = src_arrays[Mesh.ARRAY_COLOR] != null
	var src_n: PackedVector3Array = src_arrays[Mesh.ARRAY_NORMAL] if has_n else PackedVector3Array()
	var src_t: PackedFloat32Array = src_arrays[Mesh.ARRAY_TANGENT] if has_t else PackedFloat32Array()
	var src_uv: PackedVector2Array = src_arrays[Mesh.ARRAY_TEX_UV] if has_uv else PackedVector2Array()
	var src_uv2: PackedVector2Array = src_arrays[Mesh.ARRAY_TEX_UV2] if has_uv2 else PackedVector2Array()
	var src_col: PackedColorArray = src_arrays[Mesh.ARRAY_COLOR] if has_col else PackedColorArray()

	var remap := PackedInt32Array()
	remap.resize(src_v.size())
	remap.fill(-1)
	var dst_v := PackedVector3Array()
	var dst_n := PackedVector3Array()
	var dst_t := PackedFloat32Array()
	var dst_uv := PackedVector2Array()
	var dst_uv2 := PackedVector2Array()
	var dst_col := PackedColorArray()
	var dst_idx := PackedInt32Array()
	dst_idx.resize(tri_indices.size())

	for k in tri_indices.size():
		var oi := tri_indices[k]
		var ni := remap[oi]
		if ni < 0:
			ni = dst_v.size()
			remap[oi] = ni
			dst_v.append(src_v[oi])
			if has_n:
				dst_n.append(src_n[oi])
			if has_t:
				var ti4 := oi * 4
				dst_t.append(src_t[ti4])
				dst_t.append(src_t[ti4 + 1])
				dst_t.append(src_t[ti4 + 2])
				dst_t.append(src_t[ti4 + 3])
			if has_uv:
				dst_uv.append(src_uv[oi])
			if has_uv2:
				dst_uv2.append(src_uv2[oi])
			if has_col:
				dst_col.append(src_col[oi])
		dst_idx[k] = ni

	var out_arr := []
	out_arr.resize(Mesh.ARRAY_MAX)
	out_arr[Mesh.ARRAY_VERTEX] = dst_v
	if has_n:
		out_arr[Mesh.ARRAY_NORMAL] = dst_n
	if has_t:
		out_arr[Mesh.ARRAY_TANGENT] = dst_t
	if has_uv:
		out_arr[Mesh.ARRAY_TEX_UV] = dst_uv
	if has_uv2:
		out_arr[Mesh.ARRAY_TEX_UV2] = dst_uv2
	if has_col:
		out_arr[Mesh.ARRAY_COLOR] = dst_col
	out_arr[Mesh.ARRAY_INDEX] = dst_idx
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out_arr)
	if mat != null:
		am.surface_set_material(0, mat)
	return am


func _find_mesh_by_name(n: Node, target_lower: String) -> MeshInstance3D:
	if n is MeshInstance3D and n.name.to_lower() == target_lower:
		return n as MeshInstance3D
	for c in n.get_children():
		var found := _find_mesh_by_name(c, target_lower)
		if found != null:
			return found
	return null


## Removes and frees every node with one of `names` under `root`. Overrides and meshes are dropped first so the render
## instance never outlives a material it still references.
func _free_viewmodel_primitives(root: Node, names: Array) -> void:
	for nn in names:
		var rn := root.find_child(str(nn), true, false)
		while rn:
			for g in rn.find_children("*", "GeometryInstance3D", true, false) + ([rn] if rn is GeometryInstance3D else []):
				var gi := g as GeometryInstance3D
				gi.material_override = null
				gi.material_overlay = null
				if gi is MeshInstance3D:
					var mi := gi as MeshInstance3D
					if mi.mesh:
						for si in mi.mesh.get_surface_count():
							mi.set_surface_override_material(si, null)
					mi.mesh = null
			rn.get_parent().remove_child(rn)
			rn.free()
			rn = root.find_child(str(nn), true, false)


func _split_weapon_rig_meshes(inst: Node3D, weapon_idx: int) -> void:
	# 1. Split combined arms mesh into independent ArmLeft and ArmRight siblings
	var arm_target := "object_86_hero" if weapon_idx == 0 else ("object_67_hero" if weapon_idx == 1 else "shotgunarms")
	var arm_mi := _find_mesh_by_name(inst, arm_target)
	if arm_mi != null and arm_mi.mesh != null and arm_mi.mesh.get_surface_count() > 0:
		var arrays := arm_mi.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if not verts.is_empty() and not indices.is_empty():
			var islands := _find_mesh_islands(verts, indices)
			islands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["count"]) > int(b["count"]))
			if islands.size() >= 2:
				var s0: Dictionary = islands[0]
				var s1: Dictionary = islands[1]
				var left_sleeve: Dictionary = s0 if (s0["avg"] as Vector3).x < (s1["avg"] as Vector3).x else s1
				var right_sleeve: Dictionary = s1 if left_sleeve == s0 else s0
				var left_cuff: Vector3 = left_sleeve["min_z_v"]
				var right_cuff: Vector3 = right_sleeve["min_z_v"]
				var left_tris := PackedInt32Array()
				var right_tris := PackedInt32Array()
				left_tris.append_array(left_sleeve["tris"])
				right_tris.append_array(right_sleeve["tris"])
				for ii in range(2, islands.size()):
					var isl: Dictionary = islands[ii]
					var cuff: Vector3 = isl["max_z_v"]
					if cuff.distance_to(left_cuff) <= cuff.distance_to(right_cuff):
						left_tris.append_array(isl["tris"])
					else:
						right_tris.append_array(isl["tris"])
				var base_mat := arm_mi.mesh.surface_get_material(0)
				var ovr_mat := arm_mi.get_surface_override_material(0)
				var pnode := arm_mi.get_parent()
				for pair in [["ArmLeft", left_tris], ["ArmRight", right_tris]]:
					var smi := MeshInstance3D.new()
					smi.name = pair[0]
					smi.mesh = _build_submesh_from_tris(arrays, pair[1], base_mat)
					smi.transform = arm_mi.transform
					smi.layers = 2
					smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					if ovr_mat != null:
						smi.set_surface_override_material(0, ovr_mat)
					pnode.add_child(smi)
				pnode.remove_child(arm_mi)
				arm_mi.queue_free()

	# 2. For M870, split loading-gate lifter island out of ShotgunReceiver
	if weapon_idx == 2:
		var recv_mi := _find_mesh_by_name(inst, "shotgunreceiver")
		if recv_mi != null and recv_mi.mesh != null and recv_mi.mesh.get_surface_count() > 0:
			var arrays := recv_mi.mesh.surface_get_arrays(0)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			if not verts.is_empty() and not indices.is_empty():
				var islands := _find_mesh_islands(verts, indices)
				var lifter_tris := PackedInt32Array()
				var body_tris := PackedInt32Array()
				for isl: Dictionary in islands:
					var avg: Vector3 = isl["avg"]
					var cnt: int = isl["count"]
					if cnt < 400 and absf(avg.x) < 0.015 and avg.y >= -0.050 and avg.y <= -0.025 and avg.z >= -0.195 and avg.z <= -0.095:
						lifter_tris.append_array(isl["tris"])
					else:
						body_tris.append_array(isl["tris"])
				if not lifter_tris.is_empty() and not body_tris.is_empty():
					var base_mat := recv_mi.mesh.surface_get_material(0)
					var ovr_mat := recv_mi.get_surface_override_material(0)
					recv_mi.mesh = _build_submesh_from_tris(arrays, body_tris, base_mat)
					if ovr_mat != null:
						recv_mi.set_surface_override_material(0, ovr_mat)
					var lmi := MeshInstance3D.new()
					lmi.name = "ShotgunLifter"
					lmi.mesh = _build_submesh_from_tris(arrays, lifter_tris, base_mat)
					lmi.transform = recv_mi.transform
					lmi.layers = 2
					lmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					if ovr_mat != null:
						lmi.set_surface_override_material(0, ovr_mat)
					recv_mi.get_parent().add_child(lmi)


## M2: the fuel canister under the barrel (it doubles as the fore-grip, the way a handheld unit's tank does) is one
## piece with the gun in the source mesh. Every island inside its box, on both surfaces (steel shell + clamp bands,
## rubber grip sleeve), is cut out into its own "Mag" node at the same transform with the same materials, so the tank
## swap can twist it off, drop it and seat a fresh one. The two mounting brackets reach up into the barrel and stay.
const FLAMER_CAN_MIN := Vector3(-0.045, -0.095, -0.48)
const FLAMER_CAN_MAX := Vector3(0.045, -0.018, -0.22)
const FLAMER_CAN_C := Vector3(0.0, -0.050, -0.335) # canister axis centre (holder space): grip point and turn pivot
# M1 Garand: the operating rod (the bar along the right of the stock with its hooked handle beside the clip) is one piece
# with the receiver in the source mesh. Cut out the same way, it cycles with every shot, stays locked back on an empty
# rifle and slams home when the clip is thumbed in.
const GARAND_OPROD_MIN := Vector3(0.0, -0.012, -0.26)
const GARAND_OPROD_MAX := Vector3(0.04, 0.02, -0.07)
const GARAND_OPROD_TRAVEL := 0.060 # handle travel to the locked-open position (rest space, +Z = rearward)


func _split_flamer_canister(inst: Node3D) -> void:
	_split_mesh_part(inst, "body", "Mag", FLAMER_CAN_MIN, FLAMER_CAN_MAX)


func _split_garand_oprod(inst: Node3D) -> void:
	_split_mesh_part(inst, "receiver", "OpRod", GARAND_OPROD_MIN, GARAND_OPROD_MAX)


## Cuts every index-connected island of mesh `src_lower` that lies wholly inside [box_min, box_max] (its own space) out
## into a sibling MeshInstance3D named `new_name`: same transform, layers and per-surface materials, so a moving part
## that was modelled into one mesh with its weapon can be posed on its own. No-op if `new_name` already exists.
func _split_mesh_part(inst: Node3D, src_lower: String, new_name: String, box_min: Vector3, box_max: Vector3) -> void:
	var mi := _find_mesh_by_name(inst, src_lower)
	if mi == null or mi.mesh == null or _find_mesh_by_name(inst, new_name.to_lower()) != null:
		return
	var src := mi.mesh
	var body_m := ArrayMesh.new()
	var can_m := ArrayMesh.new()
	var body_mats: Array[Material] = []
	var can_mats: Array[Material] = []
	for si in src.get_surface_count():
		var arrays := src.surface_get_arrays(si)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var mat := mi.get_active_material(si)
		if verts.is_empty() or indices.is_empty():
			continue
		var t_can := PackedInt32Array()
		var t_body := PackedInt32Array()
		for isl: Dictionary in _find_mesh_islands(verts, indices):
			var tris: PackedInt32Array = isl["tris"]
			var lo := Vector3(INF, INF, INF)
			var hi := Vector3(-INF, -INF, -INF)
			for vi in tris:
				lo = lo.min(verts[vi])
				hi = hi.max(verts[vi])
			var inside := lo.x >= box_min.x and lo.y >= box_min.y and lo.z >= box_min.z \
					and hi.x <= box_max.x and hi.y <= box_max.y and hi.z <= box_max.z
			if inside:
				t_can.append_array(tris)
			else:
				t_body.append_array(tris)
		for pair in [[t_body, body_m, body_mats], [t_can, can_m, can_mats]]:
			var tris2: PackedInt32Array = pair[0]
			if tris2.is_empty():
				continue
			var sub := _build_submesh_from_tris(arrays, tris2, mat)
			if sub.get_surface_count() == 0:
				continue
			(pair[1] as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sub.surface_get_arrays(0))
			(pair[2] as Array[Material]).append(mat)
	if can_m.get_surface_count() == 0 or body_m.get_surface_count() == 0:
		return
	mi.mesh = body_m
	for s in body_mats.size():
		mi.set_surface_override_material(s, body_mats[s])
	var cmi := MeshInstance3D.new()
	cmi.name = new_name
	cmi.mesh = can_m
	for s in can_mats.size():
		cmi.set_surface_override_material(s, can_mats[s])
	cmi.transform = mi.transform
	cmi.layers = mi.layers
	cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.get_parent().add_child(cmi)


func _collect_weapon_parts(n: Node, target_parts: Dictionary = _w_parts) -> void:
	if n is Node3D:
		var nl := n.name.to_lower()
		var grp := ""
		if "g17_magazine_03" in nl or "magazine_m16a2" in nl or "g17_base_03" in nl:
			grp = "mag"
		elif "g17_bullet" in nl:
			grp = "mag_bullet"
		elif "g17_slidestopper" in nl:
			grp = "slidestop"
		elif "g17_trigger" in nl:
			grp = "trigger"
		elif "m16a2_bolt_m16a2" in nl or "g17_slide_" in nl:
			grp = "slide"
		elif "m16a2_chargehandle2" in nl:
			grp = "charge_latch"
		elif "chargehandle" in nl:
			grp = "charge"
		elif "m16a2_ejection_port_cover" in nl:
			grp = "dust_cover"
		elif "m16a2_release" in nl:
			grp = "bolt_catch"
		elif "m16a2_boltcatch" in nl:
			grp = "fwd_assist"
		elif "pump" in nl or "forend" in nl:
			grp = "pump"
		elif nl == "armleft":
			grp = "arm_left"
		elif nl == "armright":
			grp = "arm_right"
		elif nl == "shotgunlifter":
			grp = "lifter"
		elif nl == "mag":
			grp = "mag"
		elif nl == "magbullet":
			grp = "mag_bullet"
		elif nl == "charge":
			grp = "charge"
		elif nl == "bolt":
			grp = "bolt"
		elif nl == "crane":
			grp = "crane"
		elif nl == "cylinder":
			grp = "cylinder"
		elif nl == "hammer":
			grp = "hammer"
		elif nl == "topcover":
			grp = "top_cover"
		elif nl == "ammobelt":
			grp = "ammo_belt"
		elif nl == "limbtop":
			grp = "limb_top"
		elif nl == "limbbot":
			grp = "limb_bot"
		elif nl == "camtop":
			grp = "cam_top"
		elif nl == "cambot":
			grp = "cam_bot"
		elif nl == "stringtop":
			grp = "str_top"
		elif nl == "stringbot":
			grp = "str_bot"
		elif nl == "busscable_0":
			grp = "buss_0"
		elif nl == "busscable_1":
			grp = "buss_1"
		elif nl == "arrow":
			grp = "bow_arrow"
		elif nl == "speedloader":
			grp = "speed_loader"
		elif nl == "feedround":
			grp = "feed_round"
		elif nl == "lifter":
			grp = "lifter"
		elif nl == "quiver":
			grp = "quiver"
		elif nl == "barrel":
			grp = "barrel"
		elif nl == "warhead":
			grp = "warhead"
		elif nl == "oprod":
			grp = "op_rod"
		elif nl.begins_with("chargebar_"):
			grp = "charge_bars"
		if grp != "":
			if not target_parts.has(grp):
				target_parts[grp] = []
			(target_parts[grp] as Array).append(n)
			var iid := n.get_instance_id()
			_w_rest_pos[iid] = (n as Node3D).position
			_w_rest_rot[iid] = (n as Node3D).rotation
	for c in n.get_children():
		_collect_weapon_parts(c, target_parts)


func _build_shotgun_shell_rig() -> Node3D:
	var rig := Node3D.new()
	rig.name = "ShotgunReloadShell"
	rig.visible = false
	var hull := MeshInstance3D.new()
	var hmesh := CylinderMesh.new()
	hmesh.top_radius = 0.0084
	hmesh.bottom_radius = 0.0084
	hmesh.height = 0.042
	hmesh.radial_segments = 16
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(0.66, 0.07, 0.06)
	hmat.roughness = 0.52
	hmat.metallic = 0.04
	hmesh.material = hmat
	hull.mesh = hmesh
	hull.rotation.x = PI * 0.5
	hull.layers = 2
	hull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.add_child(hull)

	var brass := MeshInstance3D.new()
	var bmesh := CylinderMesh.new()
	bmesh.top_radius = 0.0088
	bmesh.bottom_radius = 0.0088
	bmesh.height = 0.014
	bmesh.radial_segments = 16
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.88, 0.70, 0.30)
	bmat.metallic = 0.88
	bmat.roughness = 0.24
	bmesh.material = bmat
	brass.mesh = bmesh
	brass.position = Vector3(0.0, 0.0, 0.022)
	brass.rotation.x = PI * 0.5
	brass.layers = 2
	brass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.add_child(brass)
	return rig


func _attach_ar_top_cartridge(inst: Node3D, parts: Dictionary) -> void:
	var mag_mi := _find_mesh_by_name(inst, "magazine_m16a2_0_hero")
	if mag_mi == null:
		return
	if mag_mi.mesh != null:
		_mag_mesh_ar = mag_mi.mesh
		_mag_mat_ar = mag_mi.get_surface_override_material(0)
	var round_rig := Node3D.new()
	round_rig.name = "ARTopCartridge"
	round_rig.position = Vector3(0.0, -0.036, -0.122)
	round_rig.rotation = Vector3(PI * 0.5 - 0.14, 0.0, 0.0)
	var brass := MeshInstance3D.new()
	var bmesh := CylinderMesh.new()
	bmesh.top_radius = 0.0046
	bmesh.bottom_radius = 0.0046
	bmesh.height = 0.044
	bmesh.radial_segments = 12
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.92, 0.74, 0.32)
	bmat.metallic = 0.90
	bmat.roughness = 0.22
	bmesh.material = bmat
	brass.mesh = bmesh
	brass.layers = 2
	brass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	round_rig.add_child(brass)
	var tip := MeshInstance3D.new()
	var tmesh := CylinderMesh.new()
	tmesh.top_radius = 0.0010
	tmesh.bottom_radius = 0.0044
	tmesh.height = 0.013
	tmesh.radial_segments = 12
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(0.82, 0.44, 0.24)
	tmat.metallic = 0.86
	tmat.roughness = 0.26
	tmesh.material = tmat
	tip.mesh = tmesh
	tip.position = Vector3(0.0, 0.028, 0.0)
	tip.layers = 2
	tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	round_rig.add_child(tip)
	mag_mi.add_child(round_rig)
	if not parts.has("mag_bullet"):
		parts["mag_bullet"] = []
	(parts["mag_bullet"] as Array).append(round_rig)
	var iid := round_rig.get_instance_id()
	_w_rest_pos[iid] = round_rig.position
	_w_rest_rot[iid] = round_rig.rotation


const MELEE_MODEL_SPECS := {
	"knife": ["res://assets/models/weapon_melee_knife.glb", Vector3(0.002, -0.056, 0.012), Vector3(-0.34, 0.65, 0.18), Vector3.ONE * 1.15],
	"fire_axe": ["res://assets/models/weapon_melee_axe.glb", Vector3(0.010, -0.072, 0.016), Vector3(-0.38, 0.50, -0.34), Vector3.ONE * 0.90],
	"machete": ["res://assets/models/weapon_melee_machete.glb", Vector3(0.006, -0.068, 0.014), Vector3(-0.36, 0.58, -0.24), Vector3.ONE * 0.95],
	"bat": ["res://assets/models/weapon_melee_bat.glb", Vector3(0.012, -0.064, 0.018), Vector3(-0.40, 0.36, -0.38), Vector3.ONE * 0.88],
	"bat_spiked": ["res://assets/models/weapon_melee_bat_spiked.glb", Vector3(0.012, -0.064, 0.018), Vector3(-0.40, 0.36, -0.38), Vector3.ONE * 0.88],
	"crowbar": ["res://assets/models/weapon_melee_crowbar.glb", Vector3(0.008, -0.102, 0.016), Vector3(-0.38, 0.54, -0.30), Vector3.ONE * 0.92],
}


func _build_melee_viewmodel_rig(holder: Node3D) -> void:
	_melee_nodes.clear()
	_melee_holder = holder
	_melee_blood_seq = 0
	var init_id := equipped_melee_id if MELEE_MODEL_SPECS.has(equipped_melee_id) else "knife"
	ensure_melee_node(init_id)


func ensure_melee_node(mid: String) -> Node3D:
	if mid == "" or not MELEE_MODEL_SPECS.has(mid):
		return null
	if _melee_nodes.has(mid) and is_instance_valid(_melee_nodes[mid]):
		return _melee_nodes[mid] as Node3D
	if _melee_holder == null or not is_instance_valid(_melee_holder):
		ensure_weapon_rig(3)
		if _melee_nodes.has(mid) and is_instance_valid(_melee_nodes[mid]):
			return _melee_nodes[mid] as Node3D
		if _melee_holder == null or not is_instance_valid(_melee_holder):
			return null
	var sp: Array = MELEE_MODEL_SPECS[mid]
	var glb_path: String = sp[0]
	var root_n := Node3D.new()
	root_n.name = "Melee_%s" % mid
	root_n.visible = (mid == equipped_melee_id)
	root_n.position = sp[1]
	root_n.rotation = sp[2]
	root_n.scale = sp[3]
	if ResourceLoader.exists(glb_path):
		if not _glb_cache.has(glb_path):
			_glb_cache[glb_path] = load(glb_path)
		var pk: PackedScene = _glb_cache[glb_path]
		if pk:
			var inst := pk.instantiate()
			TextureDedup.dedup_subtree(inst)
			_prep_viewmodel_node(inst)
			if MELEE_GRIP_FLIP.has(mid) and inst is Node3D:
				var fl: Array = MELEE_GRIP_FLIP[mid]
				var fb := Basis((fl[1] as Vector3).normalized(), float(fl[2]))
				var fp: Vector3 = fl[0]
				(inst as Node3D).transform = Transform3D(fb, fp - fb * fp) * (inst as Node3D).transform
			if mid == "bat":
				# Clamp wooden baseball bat metallic <= 0.05 so ash wood isn't metallic!
				for mn in inst.find_children("*", "MeshInstance3D", true, false):
					var mi := mn as MeshInstance3D
					if mi.mesh:
						for si in mi.mesh.get_surface_count():
							var sm := mi.get_active_material(si) as StandardMaterial3D
							if sm:
								var wm := sm.duplicate() as StandardMaterial3D
								wm.metallic = 0.04
								wm.roughness = maxf(wm.roughness, 0.62)
								mi.set_surface_override_material(si, wm)
			root_n.add_child(inst)
	_melee_holder.add_child(root_n)
	_melee_nodes[mid] = root_n
	_build_melee_blood_overlay_for(mid)
	return root_n


## Shows the left forearm only while a two-handed melee weapon is the one in hand (also covers quick-melee,
## which shows the knife, and throws, which swap the visible weapon) and seats it on that weapon's haft.
## The arm rides the melee holder rigidly, so idle, heavy charge, RMB guard and every swing keep both hands on.
func _sync_melee_left_grip() -> void:
	if _melee_arm_left == null or not is_instance_valid(_melee_arm_left):
		return
	var held := ""
	for k in _melee_nodes.keys():
		var n := _melee_nodes[k] as Node3D
		if n != null and is_instance_valid(n) and n.visible:
			held = str(k)
			break
	var two_handed := MELEE_LEFT_GRIP.has(held)
	if two_handed and held != _melee_arm_left_id:
		var g: Array = MELEE_LEFT_GRIP[held]
		_melee_arm_left.position = g[0]
		_melee_arm_left.rotation = g[1]
		_w_rest_pos[_melee_arm_left.get_instance_id()] = g[0]
		_w_rest_rot[_melee_arm_left.get_instance_id()] = g[1]
	# One-handed knife / machete guard: the free left forearm comes up as a brace across the lower left of frame
	var brace := not two_handed and current_weapon == 3 and not _quick_melee_active and MELEE_BRACE_IDS.has(held) and _melee_guard_brace > 0.02
	if brace:
		_melee_arm_left.transform = _melee_brace_xf(_melee_guard_brace)
		_melee_arm_left_id = "brace"
	elif _melee_arm_left_id == "brace":
		_melee_arm_left_id = ""
	elif not two_handed:
		_melee_arm_left_id = ""
	else:
		_melee_arm_left_id = held
	var show_l := two_handed or brace
	if _melee_arm_left.visible != show_l:
		_melee_arm_left.visible = show_l


## Brace transform of the left forearm in melee-holder space: the target is authored in camera (weapon_clearance)
## space so it stays put across the screen while the knife hand moves, and rises in from below with the guard.
func _melee_brace_xf(amount: float) -> Transform3D:
	var b := Basis.from_euler(MELEE_BRACE_ROT + Vector3(0.35, 0.0, 0.0) * (1.0 - amount))
	var palm := MELEE_BRACE_PALM + Vector3(-0.02, -0.16, 0.05) * (1.0 - amount)
	# Parry deflect: the brace forearm shoves outward-left with the blade
	if _melee_parry_whip > 0.0:
		palm += Vector3(-0.030, 0.012, -0.010) * _cod_punch(1.0 - _melee_parry_whip, 0.0, 1.0)
	var cam_xf := Transform3D(b, palm - b * LEFT_PALM_GRIP)
	var holder := _melee_arm_left.get_parent() as Node3D
	var to_holder := weapon_pivot.transform
	if holder != null and holder != weapon_pivot:
		to_holder = to_holder * _rel_xf(holder, weapon_pivot)
	return to_holder.affine_inverse() * cam_xf


func _make_vm_mat(col: Color, rough: float, metal: float = 0.0, spec: float = 0.45, emit := Color.BLACK, pbr_prefix := "") -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	m.metallic_specular = spec
	if pbr_prefix != "":
		var ap := "res://assets/textures/%s_albedo.jpg" % pbr_prefix
		var np := "res://assets/textures/%s_normal.jpg" % pbr_prefix
		var rp := "res://assets/textures/%s_rough.jpg" % pbr_prefix
		if ResourceLoader.exists(ap):
			m.albedo_texture = load(ap)
		if ResourceLoader.exists(np):
			m.normal_enabled = true
			m.normal_texture = load(np)
			m.normal_scale = 0.85
		if ResourceLoader.exists(rp):
			m.roughness_texture = load(rp)
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(4.0, 4.0, 4.0)
	if emit != Color.BLACK:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = 2.4
	return m


func _add_vm_mesh(parent: Node3D, m: Mesh, pos: Vector3, rot := Vector3.ZERO, n_name := "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if n_name != "":
		mi.name = n_name
	mi.mesh = m
	mi.position = pos
	mi.rotation = rot
	mi.layers = 2
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _ensure_rifle_arm_donor() -> void:
	if not _rifle_arm_donor_parts.is_empty():
		return
	const DONOR_PATH := "res://assets/models/fp_rifle_arms.glb"
	if not ResourceLoader.exists(DONOR_PATH):
		return
	var packed := TextureDedup.claim(DONOR_PATH) as PackedScene
	if packed == null:
		return
	var holder := Node3D.new()
	holder.name = "RifleArmsDonor"
	holder.visible = false
	weapon_rig_holder.add_child(holder)
	var inst := packed.instantiate()
	TextureDedup.dedup_subtree(inst)
	_prep_viewmodel_node(inst)
	_split_weapon_rig_meshes(inst, 1)
	holder.add_child(inst)
	_collect_weapon_parts(inst, _rifle_arm_donor_parts)
	_rifle_arm_donor_rig = holder


func _clone_tactical_arms(src_idx: int, holder: Node3D, parts: Dictionary,
		left_off := Vector3.ZERO, left_rot := Vector3.ZERO,
		right_off := Vector3.ZERO, right_rot := Vector3.ZERO,
		include_left := true, include_right := true) -> void:
	if src_idx < 0 or src_idx >= _w_parts_by_idx.size():
		return
	var src_parts: Dictionary = _w_parts_by_idx[src_idx]
	if src_idx == 1 and src_parts.is_empty():
		_ensure_rifle_arm_donor()
		src_parts = _rifle_arm_donor_parts
	for spec in [
		["arm_left", include_left, left_off, left_rot, "ArmLeftPivot"],
		["arm_right", include_right, right_off, right_rot, "ArmRightPivot"],
	]:
		var grp: String = spec[0]
		if not bool(spec[1]) or not src_parts.has(grp):
			continue
		var arr: Array = src_parts[grp]
		if arr.is_empty():
			continue
		var src_mi := arr[0] as MeshInstance3D
		if src_mi == null or src_mi.mesh == null:
			continue
		var piv := Node3D.new()
		piv.name = spec[4]
		piv.position = spec[2]
		piv.rotation = spec[3]
		var dup := MeshInstance3D.new()
		dup.name = src_mi.name
		dup.mesh = src_mi.mesh
		# Strip stray inner-seam/cuff islands (< 900 verts) on cloned ArmRight so NO white cuff shard juts into camera FOV!
		if (src_idx == 0 or src_idx == 1) and grp == "arm_right" and src_mi.mesh.get_surface_count() > 0:
			var arr0 := src_mi.mesh.surface_get_arrays(0)
			var sv0: PackedVector3Array = arr0[Mesh.ARRAY_VERTEX]
			var si0: PackedInt32Array = arr0[Mesh.ARRAY_INDEX]
			if not sv0.is_empty() and not si0.is_empty():
				var islands := _find_mesh_islands(sv0, si0)
				var keep_tris := PackedInt32Array()
				for isl: Dictionary in islands:
					if int(isl["count"]) >= 900:
						keep_tris.append_array(isl["tris"] as PackedInt32Array)
				if not keep_tris.is_empty():
					dup.mesh = _build_submesh_from_tris(arr0, keep_tris, src_mi.get_active_material(0))
		dup.transform = src_mi.transform
		dup.layers = 2
		dup.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ovr := src_mi.get_surface_override_material(0)
		if ovr != null:
			dup.set_surface_override_material(0, ovr)
		piv.add_child(dup)
		holder.add_child(piv)
		if not parts.has(grp):
			parts[grp] = []
		(parts[grp] as Array).append(piv)
		_w_rest_pos[piv.get_instance_id()] = piv.position
		_w_rest_rot[piv.get_instance_id()] = piv.rotation


func _setup_bow_rig_refs(parts: Dictionary) -> void:
	_bow_parts.clear()
	_bow_charge_mats.clear()
	for k in ["limb_top", "limb_bot", "cam_top", "cam_bot", "str_top", "str_bot", "buss_0", "buss_1", "quiver"]:
		if parts.has(k) and not (parts[k] as Array).is_empty():
			_bow_parts[k] = parts[k][0]
	if parts.has("bow_arrow") and not (parts["bow_arrow"] as Array).is_empty():
		_bow_parts["arrow"] = parts["bow_arrow"][0]
	if parts.has("arm_right") and not (parts["arm_right"] as Array).is_empty():
		_bow_parts["arm_draw"] = parts["arm_right"][0]
	if parts.has("charge_bars"):
		var bars: Array = parts["charge_bars"]
		bars.sort_custom(func(a: Node, b: Node): return a.name < b.name)
		for b_node in bars:
			var mi := b_node as MeshInstance3D
			if mi and mi.mesh and mi.mesh.get_surface_count() > 0:
				var src_m := mi.get_active_material(0) as StandardMaterial3D
				if src_m:
					var dup_m := src_m.duplicate() as StandardMaterial3D
					dup_m.emission_energy_multiplier = 0.0
					mi.set_surface_override_material(0, dup_m)
					_bow_charge_mats.append(dup_m)
	_pose_bow_rig()


func _build_bow_viewmodel_rig(holder: Node3D, parts: Dictionary) -> void:
	_bow_parts.clear()
	var riser_mat := _make_vm_mat(Color(0.18, 0.20, 0.19), 0.42, 0.72, 0.56, Color.BLACK, "metal_tactical")
	var limb_mat := _make_vm_mat(Color(0.12, 0.13, 0.12), 0.46, 0.30, 0.44, Color.BLACK, "metal_tactical")
	var cam_mat := _make_vm_mat(Color(0.24, 0.25, 0.27), 0.28, 0.88, 0.68, Color.BLACK, "metal_tactical")
	var cam_accent := _make_vm_mat(Color(0.38, 0.10, 0.08), 0.36, 0.72, 0.55)
	var string_mat := _make_vm_mat(Color(0.22, 0.22, 0.21), 0.82, 0.0, 0.12)
	var grip_mat := _make_vm_mat(Color(0.28, 0.18, 0.12), 0.85, 0.0, 0.14, Color.BLACK, "wood_carved")
	var shaft_mat := _make_vm_mat(Color(0.10, 0.11, 0.12), 0.34, 0.38, 0.48)
	var tip_mat := _make_vm_mat(Color(0.76, 0.78, 0.82), 0.22, 0.92, 0.75)
	var fletch_mat := _make_vm_mat(Color(0.58, 0.11, 0.09), 0.56, 0.0, 0.22)
	var pin_g := _make_vm_mat(Color(0.2, 1.0, 0.3), 0.2, 0.0, 0.2, Color(0.2, 1.0, 0.35))
	var pin_y := _make_vm_mat(Color(1.0, 0.8, 0.15), 0.2, 0.0, 0.2, Color(1.0, 0.75, 0.15))

	# Compact sculpted tactical compound bow riser (twin machined truss bars + grip + sight cage)
	var r_front := BoxMesh.new(); r_front.size = Vector3(0.015, 0.24, 0.014); r_front.material = riser_mat
	_add_vm_mesh(holder, r_front, Vector3(-0.022, 0.01, -0.175))
	var r_back := BoxMesh.new(); r_back.size = Vector3(0.013, 0.20, 0.011); r_back.material = riser_mat
	_add_vm_mesh(holder, r_back, Vector3(-0.022, 0.01, -0.148))
	var r_bridge := BoxMesh.new(); r_bridge.size = Vector3(0.015, 0.014, 0.036); r_bridge.material = riser_mat
	_add_vm_mesh(holder, r_bridge, Vector3(-0.022, 0.11, -0.162))
	_add_vm_mesh(holder, r_bridge, Vector3(-0.022, -0.09, -0.162))
	_add_vm_mesh(holder, r_bridge, Vector3(-0.022, 0.025, -0.162))
	# Contoured grip + tactical stabilizer + arrow rest
	var r_grip := CylinderMesh.new(); r_grip.top_radius = 0.012; r_grip.bottom_radius = 0.014; r_grip.height = 0.095; r_grip.material = grip_mat
	_add_vm_mesh(holder, r_grip, Vector3(-0.022, -0.038, -0.145), Vector3(0.14, 0, 0))
	var stab := CylinderMesh.new(); stab.top_radius = 0.0065; stab.bottom_radius = 0.008; stab.height = 0.14; stab.material = riser_mat
	_add_vm_mesh(holder, stab, Vector3(-0.022, -0.082, -0.245), Vector3(PI * 0.5, 0, 0))
	var stab_cap := CylinderMesh.new(); stab_cap.top_radius = 0.011; stab_cap.bottom_radius = 0.011; stab_cap.height = 0.022; stab_cap.material = cam_mat
	_add_vm_mesh(holder, stab_cap, Vector3(-0.022, -0.082, -0.318), Vector3(PI * 0.5, 0, 0))
	# Fiber-optic sight ring + glowing aiming pins
	var s_arm := BoxMesh.new(); s_arm.size = Vector3(0.022, 0.008, 0.010); s_arm.material = riser_mat
	_add_vm_mesh(holder, s_arm, Vector3(-0.012, 0.048, -0.188))
	var s_ring := CylinderMesh.new(); s_ring.top_radius = 0.017; s_ring.bottom_radius = 0.017; s_ring.height = 0.010; s_ring.material = cam_mat
	_add_vm_mesh(holder, s_ring, Vector3(0.002, 0.048, -0.192), Vector3(PI * 0.5, 0, 0))
	var p1 := BoxMesh.new(); p1.size = Vector3(0.010, 0.0020, 0.0020); p1.material = pin_g
	_add_vm_mesh(holder, p1, Vector3(-0.001, 0.051, -0.192))
	var p2 := BoxMesh.new(); p2.size = Vector3(0.009, 0.0018, 0.0018); p2.material = pin_y
	_add_vm_mesh(holder, p2, Vector3(-0.002, 0.045, -0.192))

	# Compact split-limb recurve arms + dark gunmetal cams (NOT giant red discs!)
	var limb_top := Node3D.new(); limb_top.name = "BowLimbTop"; limb_top.position = Vector3(-0.022, 0.115, -0.165)
	var lt_m := BoxMesh.new(); lt_m.size = Vector3(0.006, 0.165, 0.010); lt_m.material = limb_mat
	_add_vm_mesh(limb_top, lt_m, Vector3(-0.006, 0.074, 0.028), Vector3(0.36, 0, 0))
	_add_vm_mesh(limb_top, lt_m, Vector3(0.006, 0.074, 0.028), Vector3(0.36, 0, 0))
	var cam_t := CylinderMesh.new(); cam_t.top_radius = 0.017; cam_t.bottom_radius = 0.017; cam_t.height = 0.008; cam_t.material = cam_mat
	_add_vm_mesh(limb_top, cam_t, Vector3(0.0, 0.155, 0.058), Vector3(0, 0, PI * 0.5))
	var cam_ta := CylinderMesh.new(); cam_ta.top_radius = 0.008; cam_ta.bottom_radius = 0.008; cam_ta.height = 0.010; cam_ta.material = cam_accent
	_add_vm_mesh(limb_top, cam_ta, Vector3(0.0, 0.155, 0.058), Vector3(0, 0, PI * 0.5))
	holder.add_child(limb_top)

	var limb_bot := Node3D.new(); limb_bot.name = "BowLimbBot"; limb_bot.position = Vector3(-0.022, -0.095, -0.165)
	var lb_m := BoxMesh.new(); lb_m.size = Vector3(0.006, 0.165, 0.010); lb_m.material = limb_mat
	_add_vm_mesh(limb_bot, lb_m, Vector3(-0.006, -0.074, 0.028), Vector3(-0.36, 0, 0))
	_add_vm_mesh(limb_bot, lb_m, Vector3(0.006, -0.074, 0.028), Vector3(-0.36, 0, 0))
	var cam_b := CylinderMesh.new(); cam_b.top_radius = 0.017; cam_b.bottom_radius = 0.017; cam_b.height = 0.008; cam_b.material = cam_mat
	_add_vm_mesh(limb_bot, cam_b, Vector3(0.0, -0.155, 0.058), Vector3(0, 0, PI * 0.5))
	var cam_ba := CylinderMesh.new(); cam_ba.top_radius = 0.008; cam_ba.bottom_radius = 0.008; cam_ba.height = 0.010; cam_ba.material = cam_accent
	_add_vm_mesh(limb_bot, cam_ba, Vector3(0.0, -0.155, 0.058), Vector3(0, 0, PI * 0.5))
	holder.add_child(limb_bot)

	# Dark braided dynamic bowstring halves (unit height = 1.0, scaled locally from cam to nock)
	var st_m := CylinderMesh.new(); st_m.top_radius = 0.0014; st_m.bottom_radius = 0.0014; st_m.height = 1.0; st_m.material = string_mat
	var str_top := _add_vm_mesh(holder, st_m, Vector3(-0.020, 0.14, -0.105), Vector3.ZERO, "BowStringTop")
	var str_bot := _add_vm_mesh(holder, st_m, Vector3(-0.020, -0.12, -0.105), Vector3.ZERO, "BowStringBot")

	# Nocked carbon arrow with steel broadhead & dark crimson fletching
	var arrow := Node3D.new(); arrow.name = "BowNockedArrow"; arrow.position = Vector3(-0.008, 0.032, -0.22)
	var sh := CylinderMesh.new(); sh.top_radius = 0.0030; sh.bottom_radius = 0.0030; sh.height = 0.42; sh.material = shaft_mat
	_add_vm_mesh(arrow, sh, Vector3(0, 0, -0.10), Vector3(PI * 0.5, 0, 0))
	var bh := CylinderMesh.new(); bh.top_radius = 0.0005; bh.bottom_radius = 0.0085; bh.height = 0.038; bh.radial_segments = 4; bh.material = tip_mat
	_add_vm_mesh(arrow, bh, Vector3(0, 0, -0.325), Vector3(-PI * 0.5, 0, 0))
	var fl := BoxMesh.new(); fl.size = Vector3(0.0018, 0.013, 0.056); fl.material = fletch_mat
	_add_vm_mesh(arrow, fl, Vector3(0, 0.007, 0.072))
	_add_vm_mesh(arrow, fl, Vector3(0.006, -0.004, 0.072), Vector3(0, 0, 2.09))
	_add_vm_mesh(arrow, fl, Vector3(-0.006, -0.004, 0.072), Vector3(0, 0, -2.09))
	holder.add_child(arrow)

	# Attach real gloved tactical arms: ArmLeft grips bow riser, ArmRight pulls bowstring!
	_clone_tactical_arms(1, holder, parts,
		Vector3(0.02, -0.01, 0.12), Vector3(0.08, -0.10, 0.20),
		Vector3(0.03, 0.02, 0.08), Vector3(0.10, 0.18, -0.15),
		true, true)

	_bow_parts = {
		"limb_top": limb_top,
		"limb_bot": limb_bot,
		"str_top": str_top,
		"str_bot": str_bot,
		"arrow": arrow,
		"arm_draw": (parts["arm_right"][0] if (parts.has("arm_right") and not (parts["arm_right"] as Array).is_empty()) else null),
	}
	parts["bow_arrow"] = [arrow]
	_pose_bow_rig()


func _build_mp5_viewmodel_rig(holder: Node3D, parts: Dictionary) -> void:
	var steel := _make_vm_mat(Color(0.32, 0.34, 0.36), 0.38, 0.78, 0.58, Color.BLACK, "metal_tactical")
	var poly := _make_vm_mat(Color(0.14, 0.15, 0.16), 0.74, 0.08, 0.24, Color.BLACK, "metal_tactical")
	var sd_mat := _make_vm_mat(Color(0.28, 0.29, 0.30), 0.60, 0.48, 0.38, Color.BLACK, "metal_tactical")
	var optic_m := _make_vm_mat(Color(0.24, 0.24, 0.26), 0.36, 0.65, 0.55, Color.BLACK, "metal_tactical")

	# Upper stamped steel receiver + lower polymer trigger housing
	var rec := BoxMesh.new(); rec.size = Vector3(0.038, 0.052, 0.28); rec.material = steel
	_add_vm_mesh(holder, rec, Vector3(0.0, 0.022, -0.14))
	var low := BoxMesh.new(); low.size = Vector3(0.032, 0.038, 0.16); low.material = poly
	_add_vm_mesh(holder, low, Vector3(0.0, -0.018, -0.09))
	var grip := BoxMesh.new(); grip.size = Vector3(0.028, 0.095, 0.040); grip.material = poly
	_add_vm_mesh(holder, grip, Vector3(0.0, -0.068, -0.032), Vector3(-0.26, 0, 0))
	# Integrated MP5SD ribbed cylindrical suppressor & forend
	var fore := CylinderMesh.new(); fore.top_radius = 0.024; fore.bottom_radius = 0.025; fore.height = 0.16; fore.material = poly
	_add_vm_mesh(holder, fore, Vector3(0.0, 0.020, -0.34), Vector3(PI * 0.5, 0, 0))
	var supp := CylinderMesh.new(); supp.top_radius = 0.019; supp.bottom_radius = 0.019; supp.height = 0.22; supp.material = sd_mat
	_add_vm_mesh(holder, supp, Vector3(0.0, 0.024, -0.49), Vector3(PI * 0.5, 0, 0))
	# Cocking tube + animated HK charging handle
	var tube := CylinderMesh.new(); tube.top_radius = 0.011; tube.bottom_radius = 0.011; tube.height = 0.18; tube.material = steel
	_add_vm_mesh(holder, tube, Vector3(0.0, 0.044, -0.31), Vector3(PI * 0.5, 0, 0))
	var ch_m := CylinderMesh.new(); ch_m.top_radius = 0.0055; ch_m.bottom_radius = 0.0055; ch_m.height = 0.036; ch_m.material = steel
	var ch_node := _add_vm_mesh(holder, ch_m, Vector3(-0.026, 0.046, -0.34), Vector3(0, 0, PI * 0.42), "MP5_Charge")
	# Curved 30-rd magazine
	var mag_root := Node3D.new(); mag_root.name = "MP5_Mag"; mag_root.position = Vector3(0.0, -0.045, -0.185)
	var m1 := BoxMesh.new(); m1.size = Vector3(0.022, 0.105, 0.036); m1.material = steel
	_add_vm_mesh(mag_root, m1, Vector3(0.0, -0.045, 0.0), Vector3(0.14, 0, 0))
	var m2 := BoxMesh.new(); m2.size = Vector3(0.021, 0.090, 0.035); m2.material = steel
	_add_vm_mesh(mag_root, m2, Vector3(0.0, -0.130, -0.020), Vector3(0.28, 0, 0))
	holder.add_child(mag_root)
	# Compact red-dot sight frame
	var rail := BoxMesh.new(); rail.size = Vector3(0.024, 0.010, 0.10); rail.material = optic_m
	_add_vm_mesh(holder, rail, Vector3(0.0, 0.052, -0.095))
	var opt_l := BoxMesh.new(); opt_l.size = Vector3(0.005, 0.032, 0.044); opt_l.material = optic_m
	_add_vm_mesh(holder, opt_l, Vector3(-0.017, 0.074, -0.088))
	_add_vm_mesh(holder, opt_l, Vector3(0.017, 0.074, -0.088))
	var opt_t := BoxMesh.new(); opt_t.size = Vector3(0.038, 0.005, 0.044); opt_t.material = optic_m
	_add_vm_mesh(holder, opt_t, Vector3(0.0, 0.091, -0.088))
	# Collapsible stock rails
	var sr := BoxMesh.new(); sr.size = Vector3(0.006, 0.012, 0.14); sr.material = steel
	_add_vm_mesh(holder, sr, Vector3(-0.021, 0.016, 0.04))
	_add_vm_mesh(holder, sr, Vector3(0.021, 0.016, 0.04))

	parts["mag"] = [mag_root]
	parts["charge"] = [ch_node]
	for n: Node3D in [mag_root, ch_node]:
		_w_rest_pos[n.get_instance_id()] = n.position
		_w_rest_rot[n.get_instance_id()] = n.rotation
	_clone_tactical_arms(1, holder, parts, Vector3(0.0, 0.025, 0.02), Vector3.ZERO, Vector3(0.0, 0.025, 0.02), Vector3.ZERO)


func _build_magnum_viewmodel_rig(holder: Node3D, parts: Dictionary) -> void:
	var chrome := _make_vm_mat(Color(0.86, 0.88, 0.90), 0.26, 0.88, 0.72, Color.BLACK, "metal_tactical")
	var dark_st := _make_vm_mat(Color(0.24, 0.25, 0.27), 0.38, 0.82, 0.55, Color.BLACK, "metal_tactical")
	var walnut := _make_vm_mat(Color(0.58, 0.36, 0.22), 0.62, 0.02, 0.22, Color.BLACK, "wood_carved")
	var ramp := _make_vm_mat(Color(0.95, 0.24, 0.08), 0.35, 0.0, 0.3, Color(0.85, 0.18, 0.04))

	# Frame, top strap, trigger guard
	var frame := BoxMesh.new(); frame.size = Vector3(0.026, 0.056, 0.115); frame.material = chrome
	_add_vm_mesh(holder, frame, Vector3(0.0, 0.012, -0.105))
	var strap := BoxMesh.new(); strap.size = Vector3(0.022, 0.012, 0.095); strap.material = chrome
	_add_vm_mesh(holder, strap, Vector3(0.0, 0.050, -0.125))
	# Heavy 6.5" ventilated-rib barrel + full underlug
	var bbl := CylinderMesh.new(); bbl.top_radius = 0.012; bbl.bottom_radius = 0.012; bbl.height = 0.20; bbl.material = chrome
	_add_vm_mesh(holder, bbl, Vector3(0.0, 0.040, -0.265), Vector3(PI * 0.5, 0, 0))
	var lug := BoxMesh.new(); lug.size = Vector3(0.018, 0.026, 0.195); lug.material = chrome
	_add_vm_mesh(holder, lug, Vector3(0.0, 0.024, -0.262))
	var rib := BoxMesh.new(); rib.size = Vector3(0.012, 0.010, 0.195); rib.material = chrome
	_add_vm_mesh(holder, rib, Vector3(0.0, 0.054, -0.262))
	var fs := BoxMesh.new(); fs.size = Vector3(0.004, 0.011, 0.016); fs.material = ramp
	_add_vm_mesh(holder, fs, Vector3(0.0, 0.062, -0.350))
	# Checkered walnut grip
	var grip := BoxMesh.new(); grip.size = Vector3(0.030, 0.105, 0.046); grip.material = walnut
	_add_vm_mesh(holder, grip, Vector3(0.0, -0.055, -0.052), Vector3(-0.32, 0, 0))
	# Swing-out crane + 6-shot fluted cylinder
	var crane := Node3D.new(); crane.name = "Magnum_Crane"; crane.position = Vector3(-0.014, 0.002, -0.130)
	var cyl := Node3D.new(); cyl.name = "Magnum_Cyl"; cyl.position = Vector3(0.014, 0.022, 0.0)
	var cm := CylinderMesh.new(); cm.top_radius = 0.023; cm.bottom_radius = 0.023; cm.height = 0.056; cm.radial_segments = 18; cm.material = chrome
	_add_vm_mesh(cyl, cm, Vector3.ZERO, Vector3(PI * 0.5, 0, 0))
	var fl_m := CylinderMesh.new(); fl_m.top_radius = 0.006; fl_m.bottom_radius = 0.006; fl_m.height = 0.058; fl_m.material = dark_st
	for k in range(6):
		var a := float(k) * TAU / 6.0
		_add_vm_mesh(cyl, fl_m, Vector3(cos(a) * 0.013, sin(a) * 0.013, 0.0), Vector3(PI * 0.5, 0, 0))
	crane.add_child(cyl)
	holder.add_child(crane)
	# External hammer
	var hm_m := BoxMesh.new(); hm_m.size = Vector3(0.009, 0.024, 0.020); hm_m.material = dark_st
	var hammer := _add_vm_mesh(holder, hm_m, Vector3(0.0, 0.044, -0.062), Vector3(-0.35, 0, 0), "Magnum_Hammer")

	parts["crane"] = [crane]
	parts["cylinder"] = [cyl]
	parts["hammer"] = [hammer]
	for n: Node3D in [crane, cyl, hammer]:
		_w_rest_pos[n.get_instance_id()] = n.position
		_w_rest_rot[n.get_instance_id()] = n.rotation
	_clone_tactical_arms(0, holder, parts, Vector3(0.0, -0.02, 0.08), Vector3.ZERO, Vector3(0.0, -0.02, 0.08), Vector3.ZERO)


func _build_hunting_rifle_viewmodel_rig(holder: Node3D, parts: Dictionary) -> void:
	var blued := _make_vm_mat(Color(0.26, 0.28, 0.32), 0.30, 0.86, 0.65, Color.BLACK, "metal_tactical")
	var walnut := _make_vm_mat(Color(0.56, 0.36, 0.22), 0.56, 0.02, 0.26, Color.BLACK, "wood_carved")
	var ebony := _make_vm_mat(Color(0.14, 0.12, 0.12), 0.45, 0.05, 0.25)
	var brass := _make_vm_mat(Color(0.78, 0.62, 0.26), 0.30, 0.88, 0.66)
	var bolt_st := _make_vm_mat(Color(0.80, 0.82, 0.84), 0.22, 0.92, 0.72, Color.BLACK, "metal_tactical")

	# Walnut stock, forend, ebony tip & cheek piece
	var stock := BoxMesh.new(); stock.size = Vector3(0.036, 0.056, 0.44); stock.material = walnut
	_add_vm_mesh(holder, stock, Vector3(0.0, -0.005, -0.18))
	var butt := BoxMesh.new(); butt.size = Vector3(0.038, 0.095, 0.20); butt.material = walnut
	_add_vm_mesh(holder, butt, Vector3(0.0, -0.024, 0.12))
	var tip := BoxMesh.new(); tip.size = Vector3(0.035, 0.040, 0.042); tip.material = ebony
	_add_vm_mesh(holder, tip, Vector3(0.0, -0.002, -0.415))
	# Steel receiver + 24" free-floating barrel
	var rec := CylinderMesh.new(); rec.top_radius = 0.017; rec.bottom_radius = 0.017; rec.height = 0.22; rec.material = blued
	_add_vm_mesh(holder, rec, Vector3(0.0, 0.028, -0.15), Vector3(PI * 0.5, 0, 0))
	var bbl := CylinderMesh.new(); bbl.top_radius = 0.0085; bbl.bottom_radius = 0.0125; bbl.height = 0.56; bbl.material = blued
	_add_vm_mesh(holder, bbl, Vector3(0.0, 0.030, -0.53), Vector3(PI * 0.5, 0, 0))
	# Animated bolt assembly + swept bolt knob
	var bolt_root := Node3D.new(); bolt_root.name = "M700_Bolt"; bolt_root.position = Vector3(0.0, 0.028, -0.085)
	var bbody := CylinderMesh.new(); bbody.top_radius = 0.011; bbody.bottom_radius = 0.011; bbody.height = 0.11; bbody.material = bolt_st
	_add_vm_mesh(bolt_root, bbody, Vector3(0.0, 0.0, -0.02), Vector3(PI * 0.5, 0, 0))
	var bstem := CylinderMesh.new(); bstem.top_radius = 0.004; bstem.bottom_radius = 0.004; bstem.height = 0.042; bstem.material = bolt_st
	_add_vm_mesh(bolt_root, bstem, Vector3(0.026, -0.008, 0.018), Vector3(0, 0, -1.25))
	var bknob := SphereMesh.new(); bknob.radius = 0.0095; bknob.height = 0.019; bknob.material = bolt_st
	_add_vm_mesh(bolt_root, bknob, Vector3(0.046, -0.016, 0.018))
	holder.add_child(bolt_root)
	# 4x Telescopic hunting scope with brass rings
	var sc_tube := CylinderMesh.new(); sc_tube.top_radius = 0.015; sc_tube.bottom_radius = 0.015; sc_tube.height = 0.24; sc_tube.material = blued
	_add_vm_mesh(holder, sc_tube, Vector3(0.0, 0.088, -0.17), Vector3(PI * 0.5, 0, 0))
	var sc_obj := CylinderMesh.new(); sc_obj.top_radius = 0.023; sc_obj.bottom_radius = 0.015; sc_obj.height = 0.075; sc_obj.material = blued
	_add_vm_mesh(holder, sc_obj, Vector3(0.0, 0.088, -0.32), Vector3(PI * 0.5, 0, 0))
	var sc_eye := CylinderMesh.new(); sc_eye.top_radius = 0.015; sc_eye.bottom_radius = 0.020; sc_eye.height = 0.055; sc_eye.material = blued
	_add_vm_mesh(holder, sc_eye, Vector3(0.0, 0.088, -0.03), Vector3(PI * 0.5, 0, 0))
	var ring := CylinderMesh.new(); ring.top_radius = 0.0185; ring.bottom_radius = 0.0185; ring.height = 0.014; ring.material = brass
	_add_vm_mesh(holder, ring, Vector3(0.0, 0.088, -0.11), Vector3(PI * 0.5, 0, 0))
	_add_vm_mesh(holder, ring, Vector3(0.0, 0.088, -0.23), Vector3(PI * 0.5, 0, 0))

	parts["bolt"] = [bolt_root]
	_w_rest_pos[bolt_root.get_instance_id()] = bolt_root.position
	_w_rest_rot[bolt_root.get_instance_id()] = bolt_root.rotation
	_clone_tactical_arms(1, holder, parts, Vector3(0.0, 0.015, 0.01), Vector3.ZERO, Vector3(0.0, 0.015, 0.01), Vector3.ZERO)


# ---------------------------------------------------------------------------------------------------------------------
# Tritium 3-dot night sights. Positions are in weapon_pivot space (metres) at the rest pose, measured off each GLB's own
# sight geometry (rear-view depth maps at 0.5 mm, see deadcam_cc0_cache/refine_wave_a/probe_seat.gd): two vials on the
# rear blade / ghost ring flanking the notch, one slightly brighter vial on the rear face of the front post. Each vial
# is a 1.1-1.8 mm lens seated half-way into the surface along its normal and parented to the mesh that carries the
# sight (the G17's reciprocating slide), so it is never floating and travels with the action.
#   node   : name fragment of the part that carries the sights
#   rear   : the two rear vial centres      n_rear / n_front : surface normals      r_rear / r_front : vial radii
#   front  : the front vial centre
#   eye_a / eye_b : rear and front points of the line of sight (notch / aperture centre -> front vial). REAL BODYCAM
#                   ADS seats this exact line on the lens axis, so the three dots line up on the point the round hits.
# ---------------------------------------------------------------------------------------------------------------------
const TRITIUM_SIGHTS := {
	0: { # G17: square-notch rear, ramped post
		"node": "slide_04_sights",
		"rear": [Vector3(-0.0051, 0.0568, -0.08832), Vector3(0.0041, 0.0568, -0.08832)],
		"front": Vector3(-0.0005, 0.0567, -0.25247),
		"n_rear": Vector3(0.0, 0.39, 0.92), "n_front": Vector3(0.0, 0.42, 0.91),
		"r_rear": 0.00085, "r_front": 0.00085,
		"eye_a": Vector3(-0.0005, 0.0568, -0.0883), "eye_b": Vector3(-0.0005, 0.0567, -0.2525),
	},
	2: { # M870: ghost ring, bead
		"node": "shotgunreceiver",
		"rear": [Vector3(-0.0034, 0.0389, -0.0742), Vector3(0.0054, 0.0389, -0.0742)],
		"front": Vector3(0.0010, 0.0269, -0.6746),
		"n_rear": Vector3(0.0, 0.0, 1.0), "n_front": Vector3(0.0, 0.0, 1.0),
		"r_rear": 0.00060, "r_front": 0.00075,
		"eye_a": Vector3(0.0010, 0.0389, -0.0742), "eye_b": Vector3(0.0010, 0.0269, -0.6746),
	},
	5: { # MP5A3: tritium insert in the hooded front post only (the model's rear drum sits 11 mm under the post tip,
		# so there is no true rear aperture to flank and the classic ADS pose is kept)
		"node": "receiver",
		"front": Vector3(0.0, 0.0223, -0.3473),
		"n_front": Vector3(0.0, 0.0, 1.0),
		"r_front": 0.00075,
	},
	8: { # AK-74M: U-notch leaf, protected post
		"node": "receiver",
		"rear": [Vector3(-0.0032, 0.0769, -0.2494), Vector3(0.0032, 0.0769, -0.2494)],
		"front": Vector3(0.0, 0.0770, -0.6220),
		"n_rear": Vector3(0.0, 0.0, 1.0), "n_front": Vector3(0.0, 0.0, 1.0),
		"r_rear": 0.00070, "r_front": 0.00070,
		"eye_a": Vector3(0.0, 0.0770, -0.2494), "eye_b": Vector3(0.0, 0.0770, -0.6220),
	},
	9: { # Benelli M4: ghost ring with wing dots, post
		"node": "receiver",
		"rear": [Vector3(-0.0044, 0.0639, -0.0187), Vector3(0.0044, 0.0639, -0.0187)],
		"front": Vector3(0.0, 0.0624, -0.5953),
		"n_rear": Vector3(0.0, 0.0, 1.0), "n_front": Vector3(0.0, 0.0, 1.0),
		"r_rear": 0.00080, "r_front": 0.00080,
		"eye_a": Vector3(0.0, 0.0639, -0.0187), "eye_b": Vector3(0.0, 0.0624, -0.5953),
	},
}
static var _tritium_mesh: SphereMesh = null
static var _tritium_mat_rear: StandardMaterial3D = null
static var _tritium_mat_front: StandardMaterial3D = null
var _tritium_nodes: Dictionary = {} # weapon idx -> [rear_l, rear_r, front] MeshInstance3D
var _rb_sight_pose_cache: Dictionary = {} # weapon idx -> [ads position, ads rotation (euler)]


func _find_named_part(n: Node, frag: String) -> Node3D:
	if n is Node3D and frag in n.name.to_lower():
		return n as Node3D
	for c in n.get_children():
		var f := _find_named_part(c, frag)
		if f != null:
			return f
	return null


## Seats the three tritium vials on weapon `i` (no-op for weapons without an entry in TRITIUM_SIGHTS).
func _attach_tritium_sights(i: int, holder: Node3D) -> void:
	if not TRITIUM_SIGHTS.has(i) or _tritium_nodes.has(i):
		return
	var spec: Dictionary = TRITIUM_SIGHTS[i]
	var host := _find_named_part(holder, str(spec["node"]))
	if host == null:
		host = holder
	if _tritium_mesh == null:
		_tritium_mesh = SphereMesh.new()
		_tritium_mesh.radius = 1.0
		_tritium_mesh.height = 2.0
		_tritium_mesh.radial_segments = 14
		_tritium_mesh.rings = 7
		# Pale green self-luminous vials. Compatibility has no tonemapper headroom, so it runs a lower output.
		var compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
		for front in [false, true]:
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.20, 0.30, 0.22)
			m.roughness = 0.35
			m.metallic = 0.0
			m.emission_enabled = true
			m.emission = Color(0.42, 1.0, 0.52)
			m.emission_energy_multiplier = (1.7 if compat else 1.25) * (1.3 if front else 1.0)
			m.disable_receive_shadows = true
			if front:
				_tritium_mat_front = m
			else:
				_tritium_mat_rear = m
	var host_inv := _rel_xf(host, weapon_pivot).affine_inverse()
	var made: Array = []
	var rear_st: SurfaceTool = null
	if spec.has("rear"):
		var rear: Array = spec["rear"]
		var nr: Vector3 = (spec["n_rear"] as Vector3).normalized()
		var bxr := Vector3.UP.cross(nr)
		bxr = bxr.normalized() if bxr.length_squared() > 1e-6 else Vector3.RIGHT
		var byr := nr.cross(bxr).normalized()
		var rr: float = spec["r_rear"]
		var br := Basis(bxr * rr, byr * rr, nr * (rr * 0.42))
		rear_st = SurfaceTool.new()
		for rpos in rear:
			rear_st.append_from(_tritium_mesh, 0, host_inv * Transform3D(br, rpos as Vector3))
		var rmi := MeshInstance3D.new()
		rmi.name = "TritiumRearPair"
		rmi.mesh = rear_st.commit()
		rmi.material_override = _tritium_mat_rear
		rmi.layers = 2
		rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		host.add_child(rmi)
		made.append(rmi)
	var nf: Vector3 = (spec["n_front"] as Vector3).normalized()
	var bxf := Vector3.UP.cross(nf)
	bxf = bxf.normalized() if bxf.length_squared() > 1e-6 else Vector3.RIGHT
	var byf := nf.cross(bxf).normalized()
	var rf: float = spec["r_front"]
	var bf := Basis(bxf * rf, byf * rf, nf * (rf * 0.42))
	var fmi := MeshInstance3D.new()
	fmi.name = "TritiumFront"
	fmi.mesh = _tritium_mesh
	fmi.material_override = _tritium_mat_front
	fmi.layers = 2
	fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	host.add_child(fmi)
	fmi.transform = host_inv * Transform3D(bf, spec["front"] as Vector3)
	made.append(fmi)
	_tritium_nodes[i] = made


## REAL BODYCAM ADS pose that puts weapon `i`'s true line of sight (rear notch -> front vial) exactly on the lens axis:
## [position, euler rotation] for weapon_pivot, or an empty array for weapons without measured iron sights.
func _rb_sight_pose(i: int, ads_z: float) -> Array:
	if not TRITIUM_SIGHTS.has(i) or not (TRITIUM_SIGHTS[i] as Dictionary).has("eye_a"):
		return []
	if _rb_sight_pose_cache.has(i) and absf(float(_rb_sight_pose_cache[i][2]) - ads_z) < 1e-6:
		return _rb_sight_pose_cache[i]
	var spec: Dictionary = TRITIUM_SIGHTS[i]
	var a: Vector3 = spec["eye_a"]
	var d: Vector3 = ((spec["eye_b"] as Vector3) - a).normalized()
	var b := Basis(Quaternion(d, Vector3.FORWARD)).orthonormalized()
	var ra := b * a
	var out := [Vector3(-ra.x, -ra.y, ads_z), b.get_euler(), ads_z]
	_rb_sight_pose_cache[i] = out
	return out


func _init_weapon_rig_slots() -> void:
	_weapon_rigs.clear()
	_w_parts_by_idx.clear()
	_weapon_audio.clear()
	_weapon_audio_vars.clear()
	_shotgun_shell_rig = null
	_benelli_shell_rig = null
	var audio_cache: Dictionary = {}
	for k in range(WEAPONS.size()):
		_weapon_rigs.append(null)
		_w_parts_by_idx.append({})
		var w: Dictionary = WEAPONS[k]
		var pa := str(w.get("audio", ""))
		var s_a: AudioStream = null
		if pa != "":
			if not audio_cache.has(pa):
				audio_cache[pa] = TextureDedup.claim(pa) if ResourceLoader.exists(pa) else null
			s_a = audio_cache[pa] as AudioStream
		var pb := str(w.get("audio_b", ""))
		var s_b: AudioStream = null
		if pb != "":
			if not audio_cache.has(pb):
				audio_cache[pb] = TextureDedup.claim(pb) if ResourceLoader.exists(pb) else null
			s_b = audio_cache[pb] as AudioStream
		_weapon_audio.append(s_a)
		var v_arr: Array[AudioStream] = []
		if s_a: v_arr.append(s_a)
		if s_b: v_arr.append(s_b)
		_weapon_audio_vars.append(v_arr)


func _ensure_weapon_audio(i: int) -> void:
	if i < 0 or i >= WEAPONS.size():
		return
	if _weapon_audio.size() < WEAPONS.size():
		_init_weapon_rig_slots()
	if _weapon_audio[i] != null:
		return
	var w: Dictionary = WEAPONS[i]
	var s_a: AudioStream = load(w["audio"]) if ResourceLoader.exists(w["audio"]) else null
	var s_b_path := str(w.get("audio_b", ""))
	var s_b: AudioStream = load(s_b_path) if (s_b_path != "" and ResourceLoader.exists(s_b_path)) else null
	_weapon_audio[i] = s_a
	var v_arr: Array[AudioStream] = []
	if s_a: v_arr.append(s_a)
	if s_b: v_arr.append(s_b)
	_weapon_audio_vars[i] = v_arr


func ensure_weapon_rig(i: int) -> void:
	if i < 0 or i >= WEAPONS.size():
		return
	if _weapon_rigs.size() < WEAPONS.size():
		_init_weapon_rig_slots()
	if is_instance_valid(_weapon_rigs[i]):
		return
	# Non-core weapons clone tactical arms from G17 (0) or M16A2 (1): guarantee those two exist first
	if i != 0 and not is_instance_valid(_weapon_rigs[0]):
		_build_single_weapon_rig(0)
	if i != 1 and not is_instance_valid(_weapon_rigs[1]):
		if ResourceLoader.exists(str(WEAPONS[1].get("glb", ""))):
			_build_single_weapon_rig(1)
		else:
			_ensure_rifle_arm_donor()
	_build_single_weapon_rig(i)


func _build_single_weapon_rig(i: int) -> void:
	if _weapon_rigs.size() < WEAPONS.size():
		_init_weapon_rig_slots()
	if is_instance_valid(_weapon_rigs[i]):
		return
	var w: Dictionary = WEAPONS[i]
	var glb_path: String = w["glb"]
	var holder := Node3D.new()
	holder.name = "WeaponRig_%d" % i
	holder.visible = false
	weapon_rig_holder.add_child(holder)
	var parts := {}
	if bool(w.get("is_melee", false)):
		_build_melee_viewmodel_rig(holder)
		_melee_tip_info.clear()
		_build_melee_blood_overlays()
		_clone_tactical_arms(1, holder, parts, Vector3.ZERO, Vector3.ZERO, Vector3(0.026, 0.040, 0.026), Vector3(0.32, 0.40, -0.04), false, true)
		# Two-handed grip: clone the M16A2 gloved ArmLeft onto the haft (kept out of `parts` so firearm
		# reload choreography that poses "arm_left" can never move or unhide it)
		var left_tmp := {}
		_clone_tactical_arms(1, holder, left_tmp, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, true, false)
		if left_tmp.has("arm_left") and not (left_tmp["arm_left"] as Array).is_empty():
			_melee_arm_left = left_tmp["arm_left"][0] as Node3D
			_melee_arm_left.name = "MeleeArmLeftPivot"
			_melee_arm_left.visible = false
			_melee_arm_left_id = ""
	elif glb_path != "":
		if not _glb_cache.has(glb_path):
			_glb_cache[glb_path] = TextureDedup.claim(glb_path)
		var packed: PackedScene = _glb_cache[glb_path]
		if packed:
			var inst := packed.instantiate()
			TextureDedup.dedup_subtree(inst)
			if i == 1:
				# The M16A2 REFLEX's stock sight was a primitive slab (box + cylinder + ring, flat untextured grey in ADS):
				# it now carries the Blender PBR RMR on its carry-handle riser (optic_hood, window centre on holo_pos).
				# Delete the primitives outright, BEFORE part collection: _collect_weapon_parts files any node named
				# "Cylinder" under the revolver "cylinder" group, and _reset_weapon_parts re-showed the grey disc.
				# Also BEFORE _prep_viewmodel_node: freeing a mesh instance that owns a duplicated override material
				# released the material ahead of its render instance (4 x 'Parameter "material" is null' at boot).
				_free_viewmodel_primitives(inst, ["Cube", "Cylinder", "ReflexHood"])
			_prep_viewmodel_node(inst)
			# Bright metal rigs: satin-nickel .44 and M2 steel must gleam, not clip flat white in the beam
			if glb_path.ends_with("weapon_magnum.glb"):
				_tame_bright_metal_rig(inst, 0.28, 0.62)
			elif bool(w.get("is_flamethrower", false)):
				_tame_bright_metal_rig(inst, 0.36, 0.46)
				_split_flamer_canister(inst)
			elif glb_path.ends_with("weapon_garand.glb"):
				_split_garand_oprod(inst)
			if i <= 2:
				_split_weapon_rig_meshes(inst, i)
			holder.add_child(inst)
			_collect_weapon_parts(inst, parts)
			if i == 1:
				_attach_ar_top_cartridge(inst, parts)
			var arm_src := int(w.get("arm_src", -1))
			if arm_src >= 0:
				if i == 4:
					# Compound Bow: Left hand grips riser throat (0,0,0), Right hand pinches nock & pulls string!
					_clone_tactical_arms(1, holder, parts,
						Vector3(0.015, 0.02, 0.25), Vector3(0.05, -0.08, 0.12),
						Vector3(0.055, -0.01, 0.18), Vector3(0.06, 0.16, -0.12),
						true, true)
					_setup_bow_rig_refs(parts)
				elif i == 6:
					_clone_tactical_arms(0, holder, parts, Vector3(0.0, -0.02, 0.08), Vector3.ZERO, Vector3(0.0, -0.02, 0.08), Vector3.ZERO)
				elif i == 11:
					_clone_tactical_arms(1, holder, parts, Vector3(0.01, -0.028, 0.05), Vector3.ZERO, Vector3(0.0, -0.010, 0.04), Vector3.ZERO)
				elif i == 12:
					_clone_tactical_arms(1, holder, parts, Vector3(0.01, -0.036, 0.02), Vector3.ZERO, Vector3(0.0, -0.010, 0.02), Vector3.ZERO)
				elif i == 13:
					_clone_tactical_arms(1, holder, parts, Vector3(0.01, -0.040, 0.03), Vector3.ZERO, Vector3(0.0, -0.014, 0.03), Vector3.ZERO)
				elif i == 14:
					_clone_tactical_arms(1, holder, parts, Vector3(0.015, -0.064, 0.04), Vector3.ZERO, Vector3(0.0, -0.016, 0.03), Vector3.ZERO)
				elif i == 15:
					_clone_tactical_arms(1, holder, parts, Vector3(0.01, -0.052, 0.04), Vector3.ZERO, Vector3(0.0, -0.018, 0.04), Vector3.ZERO)
				elif i == 16:
					_clone_tactical_arms(1, holder, parts, Vector3(0.02, -0.036, 0.02), Vector3.ZERO, Vector3(0.0, -0.014, 0.02), Vector3.ZERO)
				elif i == 17:
					_clone_tactical_arms(1, holder, parts, Vector3(0.01, -0.046, 0.06), Vector3.ZERO, Vector3(0.0, -0.020, 0.06), Vector3.ZERO)
				else:
					_clone_tactical_arms(1, holder, parts, Vector3(0.0, 0.02, 0.02), Vector3.ZERO, Vector3(0.0, 0.02, 0.02), Vector3.ZERO)
	if i == 2:
		_shotgun_shell_rig = _build_shotgun_shell_rig()
		holder.add_child(_shotgun_shell_rig)
	elif i == 9:
		_benelli_shell_rig = _build_shotgun_shell_rig()
		holder.add_child(_benelli_shell_rig)
	_attach_tritium_sights(i, holder)
	_weld_static_weapon_parts(i, holder, parts)
	_weapon_rigs[i] = holder
	_w_parts_by_idx[i] = parts
	_ensure_weapon_audio(i)


static func prefetch_boot_assets() -> void:
	if OS.has_feature("web"):
		return
	if WEAPONS.size() > 0:
		TextureDedup.prefetch(str(WEAPONS[0].get("glb", "")), "PackedScene")
	TextureDedup.prefetch("res://assets/textures/muzzle_flash_star.png")
	for w: Dictionary in WEAPONS:
		TextureDedup.prefetch(str(w.get("audio", "")))
		TextureDedup.prefetch(str(w.get("audio_b", "")))
	for sfx_p: String in [
		"res://assets/audio/flashlight_click.wav",
		"res://assets/audio/reload_mech.wav",
		"res://assets/audio/mag_out.wav",
		"res://assets/audio/mag_in.wav",
		"res://assets/audio/bolt_rack.wav",
		"res://assets/audio/shell_insert.wav",
		"res://assets/audio/hit_confirm.wav",
		"res://assets/audio/impact_hard.wav",
		"res://assets/audio/player_hurt.wav",
		"res://assets/audio/melee_swing.wav",
		"res://assets/audio/melee_cleave.wav",
		"res://assets/audio/grenade_bounce.wav",
		"res://assets/audio/frag_blast.wav",
		"res://assets/audio/molotov_shatter.wav",
		"res://assets/audio/shock_arc.wav",
	]:
		TextureDedup.prefetch(sfx_p)


func _weld_static_weapon_parts(weapon_idx: int, holder: Node3D, parts: Dictionary) -> void:
	# Merge static non-animated weapon receiver sub-meshes sharing a material (e.g. G17 frame/pins/rails/sights)
	# into one MeshInstance3D per material: cuts ~14-22 Forward+ draw calls on EVERY frame with zero animation impact!
	var protected: Dictionary = {}
	for arr in parts.values():
		for pn in (arr as Array):
			if pn is Node:
				var cur: Node = pn as Node
				while cur != null and cur != holder:
					protected[cur.get_instance_id()] = true
					cur = cur.get_parent()
				for desc in (pn as Node).find_children("*", "", true, false):
					protected[desc.get_instance_id()] = true
	if _tritium_nodes.has(weapon_idx):
		for tn in (_tritium_nodes[weapon_idx] as Array):
			if tn is Node:
				protected[(tn as Node).get_instance_id()] = true
	var groups: Dictionary = {} # "matId_layers" -> Array[{mi, si, xf, mat, layers}]
	var candidate_mis: Array[MeshInstance3D] = []
	for mn in holder.find_children("*", "MeshInstance3D", true, false):
		var mi := mn as MeshInstance3D
		if protected.has(mi.get_instance_id()) or mi.mesh == null or mi.skin != null or not (mi.mesh is ArrayMesh):
			continue
		var am := mi.mesh as ArrayMesh
		if am.get_blend_shape_count() > 0 or am.get_surface_count() != 1 or am.surface_get_primitive_type(0) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var mat := mi.get_active_material(0)
		if mat == null:
			continue
		var has_child_node := false
		for ch in mi.get_children():
			if ch is Node3D:
				has_child_node = true
				break
		if has_child_node:
			continue
		var xf := Transform3D.IDENTITY
		var q: Node3D = mi
		while q != null and q != holder:
			xf = q.transform * xf
			q = q.get_parent() as Node3D
		var gk := "%d_%d" % [mat.get_instance_id(), mi.layers]
		if not groups.has(gk):
			groups[gk] = []
		(groups[gk] as Array).append({"mi": mi, "xf": xf, "mat": mat, "layers": mi.layers})
	for gk: String in groups.keys():
		var items: Array = groups[gk]
		if items.size() < 2:
			continue
		var batch_items: Array[Dictionary] = []
		batch_items.resize(items.size())
		for bi in items.size():
			var item: Dictionary = items[bi]
			var mi_i := item["mi"] as MeshInstance3D
			batch_items[bi] = {"mesh": mi_i.mesh, "surface": 0, "xf": item["xf"] as Transform3D}
			candidate_mis.append(mi_i)
		var out := MeshInstance3D.new()
		out.name = "StaticReceiver_%s" % gk
		out.mesh = FastMeshBatch.merge_items(batch_items)
		out.material_override = items[0]["mat"] as Material
		out.layers = int(items[0]["layers"])
		out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(out)
	for old_mi in candidate_mis:
		if is_instance_valid(old_mi):
			old_mi.queue_free()


func _prebuild_weapon_rigs() -> void:
	# AAA on-demand weapon streaming: build ONLY the starting G17 (0) at boot!
	# M16A2, M870, Melee weapons, Grenades, and all late-game firearms stream lazily on first pickup/use
	# (or pre-fetch on background threads during the 60 FPS title screen), saving ~230ms boot & ~95MB VRAM!
	_init_weapon_rig_slots()
	if WEAPONS.size() > 0:
		_build_single_weapon_rig(0)


func release_unowned_weapon_rigs() -> void:
	var keep: Dictionary = {0: true, current_weapon: true}
	for s: int in firearm_slots:
		keep[s] = true
	if special_slot >= 0:
		keep[special_slot] = true
	if is_instance_valid(_grenade_vm_root):
		keep[1] = true
	for i in range(_weapon_rigs.size()):
		if keep.has(i) or i == 3:
			continue
		var rig := _weapon_rigs[i]
		if is_instance_valid(rig):
			rig.queue_free()
			_weapon_rigs[i] = null
			if i < _w_parts_by_idx.size():
				_w_parts_by_idx[i] = {}
			if i == 2:
				_shotgun_shell_rig = null
			elif i == 9:
				_benelli_shell_rig = null
	_glb_cache.clear()


func prebuild_weapon_rigs_web_async(hud: BodycamHUD = null) -> void:
	_init_weapon_rig_slots()
	var tree := get_tree()
	# Campaign Ch1 only needs G17 (0) and Knife/Melee (3) (cloning arms from lightweight fp_rifle_arms.glb) — M16A2/M870/grenades stream in pack_ch2_5!
	var core_rigs: Array[int] = [0, 3] if (GameManager.boot_mode == "campaign" and not ResourceLoader.exists(str(WEAPONS[1].get("glb", "")))) else ([0, 1, 3] if GameManager.boot_mode == "campaign" else [0, 1, 2, 3])
	var total := core_rigs.size()
	for ci in range(total):
		var i: int = core_rigs[ci]
		if i >= WEAPONS.size():
			continue
		if hud:
			var wname := str(WEAPONS[i].get("name", "WEAPON"))
			var pct := 0.54 + (float(ci + 1) / float(total)) * 0.12
			hud.set_loading_status("PREPARING CORE ARSENAL...", pct, 3, "%d / %d  ·  %s" % [ci + 1, total, wname])
		_build_single_weapon_rig(i)
		await tree.process_frame
	if GameManager.boot_mode != "campaign":
		_build_grenade_viewmodel_rig()
	_equip_weapon(0)
	_initial_weapon_built = true


func _pose_part(grp: String, delta_pos: Vector3, delta_rot := Vector3.ZERO, pivot := Vector3.ZERO, is_vis := true) -> void:
	if not _w_parts.has(grp):
		return
	var rot_off := Vector3.ZERO
	if delta_rot != Vector3.ZERO and pivot != Vector3.ZERO:
		rot_off = pivot - Basis.from_euler(delta_rot) * pivot
	for p: Node3D in _w_parts[grp]:
		if is_instance_valid(p):
			var iid := p.get_instance_id()
			p.position = _w_rest_pos.get(iid, Vector3.ZERO) + delta_pos + rot_off
			p.rotation = _w_rest_rot.get(iid, Vector3.ZERO) + delta_rot
			p.visible = is_vis


func _move_part_group(grp: String, delta_pos: Vector3, delta_rot := Vector3.ZERO, is_vis := true) -> void:
	_pose_part(grp, delta_pos, delta_rot, Vector3.ZERO, is_vis)


func _pose_optic_hood(delta_pos: Vector3, delta_rot := Vector3.ZERO, pivot := Vector3.ZERO) -> void:
	if not is_instance_valid(optic_hood) or not optic_hood.visible:
		return
	if delta_rot != Vector3.ZERO and pivot != Vector3.ZERO:
		optic_hood.position = pivot + Basis.from_euler(delta_rot) * (_optic_rest_pos - pivot) + delta_pos
	else:
		optic_hood.position = _optic_rest_pos + delta_pos
	optic_hood.rotation = delta_rot


func _apply_idle_bolt_and_cover() -> void:
	if current_weapon == 0:
		var empty_g17 := ammo_in_mag[0] <= 0 or not weapon_chambered[0]
		var locked_back := 1.0 if empty_g17 else 0.0
		var slide_z := maxf(bolt_blowback, locked_back) * 0.034
		_pose_part("slide", Vector3(0.0, 0.0, slide_z))
		_pose_optic_hood(Vector3(0.0, 0.0, slide_z))
		_pose_part("slidestop", Vector3.ZERO, Vector3(-0.22 * locked_back, 0.0, 0.0), PIVOT_G17_SLIDESTOP)
		_pose_part("trigger", Vector3.ZERO, Vector3(-0.22 * clampf(bolt_blowback, 0.0, 1.0), 0.0, 0.0), PIVOT_G17_TRIGGER)
		_pose_part("mag_bullet", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, ammo_in_mag[0] > 0)
	elif current_weapon == 1:
		var locked_ar := 1.0 if (ammo_in_mag[1] <= 0 or not weapon_chambered[1]) else 0.0
		_pose_part("slide", Vector3(0.0, 0.0, maxf(bolt_blowback, locked_ar) * 0.052))
		_pose_part("dust_cover", Vector3.ZERO, Vector3.ZERO if (_m16_dust_open or locked_ar > 0.5) else Vector3(0.0, 0.0, 1.48), PIVOT_AR_DUST)
	elif current_weapon == 5:
		var locked_mp5 := 1.0 if (ammo_in_mag[5] <= 0 or not weapon_chambered[5]) else 0.0
		_pose_part("charge", Vector3(0.0, 0.0, locked_mp5 * 0.068), Vector3(0.0, 0.0, -locked_mp5 * 0.52))
	elif current_weapon == 6:
		_pose_part("speed_loader", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, false)
	elif current_weapon == 7 or current_weapon == 14:
		_pose_part("feed_round", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, false)
	elif current_weapon == 13:
		_pose_part("mag", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, false)
		# Op-rod: cycles with each shot and stays locked back once the empty clip has pinged out
		var locked_m1 := 1.0 if (ammo_in_mag[13] <= 0 or not weapon_chambered[13]) else 0.0
		_pose_part("op_rod", Vector3(0.0, 0.0, maxf(bolt_blowback, locked_m1) * GARAND_OPROD_TRAVEL))
	elif current_weapon == 15:
		_pose_part("bow_arrow", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, ammo_in_mag[15] > 0)
	elif current_weapon == 17:
		_pose_part("warhead", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, ammo_in_mag[17] > 0)


func _reset_weapon_parts() -> void:
	if is_instance_valid(_shotgun_shell_rig):
		_shotgun_shell_rig.visible = false
	if is_instance_valid(_benelli_shell_rig):
		_benelli_shell_rig.visible = false
	for grp in _w_parts.keys():
		var gs := str(grp)
		var hide_rest: bool = (gs == "speed_loader" or gs == "feed_round")
		for p: Node3D in _w_parts[grp]:
			if is_instance_valid(p):
				var iid := p.get_instance_id()
				p.position = _w_rest_pos.get(iid, Vector3.ZERO)
				p.rotation = _w_rest_rot.get(iid, Vector3.ZERO)
				p.visible = not hide_rest
	_pose_optic_hood(Vector3.ZERO)
	_apply_idle_bolt_and_cover()


func _equip_weapon(idx: int, force_preview: bool = false) -> void:
	if idx < 0 or idx >= WEAPONS.size():
		return
	if not force_preview and not unlocked_weapons[idx]:
		return
	ensure_weapon_rig(idx)
	if idx == 3 and equipped_melee_id != "":
		ensure_melee_node(equipped_melee_id)
		for mk in _melee_nodes.keys():
			if is_instance_valid(_melee_nodes[mk]):
				(_melee_nodes[mk] as Node3D).visible = (str(mk) == equipped_melee_id)
	# Pressing the already-equipped weapon's key never cancels an active reload or quick-melee!
	if not force_preview and idx == current_weapon and not _weapon_rigs.is_empty() and is_instance_valid(_weapon_rigs[idx]) and (_weapon_rigs[idx].visible or _quick_melee_active):
		return
	if current_weapon == 4:
		cancel_bow_draw(false)
	if is_grenade_throwing():
		# Swapping weapons mid-throw aborts it before release (the grenade stays in the pouch)
		_cancel_grenade_throw()
	_melee_parry_hold = 0.0
	_melee_parry_whip = 0.0
	var draw_anim := idx != current_weapon and not force_preview and not deterministic_camera
	# An inspection in progress puts the outgoing weapon's parts (and a melee tool turned in the hand) back first
	cancel_weapon_inspect()
	current_weapon = idx
	is_reloading = false
	if draw_anim:
		_start_equip_spring(idx)
	_burst_remaining = 0
	_burst_timer = 0.0
	_quick_melee_active = false
	_melee_timer = 0.0
	_melee_hitstop_timer = 0.0
	_melee_charging = false
	_melee_charge = 0.0
	reload_cancel_req = false
	_shotgun_fire_on_cancel = false
	_fire_buffer_timer = 0.0
	reload_pos_off = Vector3.ZERO
	reload_rot_off = Vector3.ZERO
	shotgun_pump_timer = 0.0
	bolt_blowback = 0.0
	_bow_drawing = false
	_bow_draw = 0.0
	_bow_hold_time = 0.0
	_bow_release_timer = 0.0
	_bow_release_from_draw = 0.0
	if idx == 4 and ammo_in_mag[4] <= 0 and ammo_reserve[4] > 0:
		_bow_nock_timer = BOW_NOCK_DUR
		_bow_nock_sfx_played = false
	else:
		_bow_nock_timer = 0.0
		_bow_nock_sfx_played = false
	if idx != 16:
		_flame_firing_timer = 0.0
		_flame_emit_window = 0.0
		if sfx_flame_loop and sfx_flame_loop.playing:
			sfx_flame_loop.stop()
	if idx == 16:
		_ensure_flamer_pilot()
	_hunting_bolt_timer = 0.0
	_hunting_bolt_did_sfx = false
	_sniper_ads_raw = 0.0
	sniper_scope_alpha = 0.0
	sniper_iris_scale = 1.0
	if weapon_rig_holder:
		weapon_rig_holder.visible = true

	var w: Dictionary = WEAPONS[idx]
	for i in range(_weapon_rigs.size()):
		if is_instance_valid(_weapon_rigs[i]):
			_weapon_rigs[i].visible = (i == idx)
	_w_parts = _w_parts_by_idx[idx] if idx < _w_parts_by_idx.size() else {}
	_reset_weapon_parts()
	if idx == 4:
		_pose_bow_rig()

	var use_holo := bool(w["has_holo"]) or has_attachment(idx, "optic")
	var show_hood := has_attachment(idx, "optic") or bool(w["has_holo"])
	var hpos: Vector3 = w.get("holo_pos", Vector3.ZERO)
	if hpos == Vector3.ZERO:
		hpos = Vector3(0.0, 0.072, -0.12)
	_optic_rest_pos = hpos
	holo_quad.visible = use_holo
	holo_quad.position = hpos
	if show_hood:
		_ensure_optic_hood()
	if is_instance_valid(optic_hood):
		optic_hood.visible = show_hood
		optic_hood.position = hpos
		optic_hood.rotation = Vector3.ZERO
		if is_instance_valid(_optic_clamp):
			# handguns take the sight on a slide cut; long guns on its picatinny cross-bolt clamp
			_optic_clamp.visible = _weapon_weight_class(idx) > 0
		if is_instance_valid(_optic_riser):
			# only the M16A2 has a carry handle: the riser saddle is measured on it (flush, zero gap)
			_optic_riser.visible = idx == 1
	if is_instance_valid(weapon_pivot) and get_tree() and get_tree().paused:
		weapon_pivot.position = w["hip_pos"]
		weapon_pivot.rotation = w["hip_rot"]
		_vm_fx_p = Vector3.ZERO
		_vm_fx_r = Vector3.ZERO
		_vm_sw_p = Vector3.ZERO
		_vm_sw_r = Vector3.ZERO
		_equip_p = Vector3.ZERO
		_equip_r = Vector3.ZERO
		_equip_v = Vector3.ZERO
		_equip_rv = Vector3.ZERO
		is_ads = false
		_ads_blend = 0.0
		if camera:
			camera.fov = base_fov
	muzzle_light.position = w["muzzle"]
	muzzle_vm_light.position = w["muzzle"]
	if muzzle_flash_rig:
		muzzle_flash_rig.position = w["muzzle"]
	if muzzle_smoke:
		muzzle_smoke.position = w["muzzle"]
	if idx < _weapon_audio.size() and _weapon_audio[idx]:
		sfx_gun.stream = _weapon_audio[idx]
	emit_signal("weapon_changed", idx, w["name"])


func _fx_parent() -> Node:
	if game_manager and game_manager.zombies_root and game_manager.zombies_root.get_parent():
		return game_manager.zombies_root.get_parent()
	if get_tree().current_scene:
		return get_tree().current_scene
	return get_tree().root


func _apply_deterministic_auto_iris() -> void:
	var flash_rim := 0.14 if muzzle_flash_timer > 0.0 else 0.0
	vm_rim.light_energy = (0.28 if is_ads else 0.22) + flash_rim
	camera_mount.position.y = 0.065 if is_ads else 0.0
	camera_mount.rotation.z = (-0.045 if is_ads else -0.061) + recoil_roll
	flashlight.light_volumetric_fog_energy = 0.18 if is_ads else 0.84
	var in_lit_lobby := global_position.z > -8.5
	var base_e := (145.0 if in_lit_lobby else 204.0) if is_ads else (26.0 if in_lit_lobby else 63.0)
	var on_snow := global_position.z < -28.3
	if on_snow and not is_ads:
		base_e = 8.6
	flashlight.spot_angle = 30.0 if is_ads else 58.0
	flashlight.spot_angle_attenuation = 0.52 if is_ads else 0.72
	flashlight.position = Vector3(0.09, -0.07, -0.44)
	flashlight.rotation.y = -0.043 if is_ads else 0.0
	flashlight.rotation.x = 0.063 if is_ads else (-0.74 if on_snow else -0.11)

	flashlight.light_color = Color(0.94, 0.96, 1.0)
	var nearest := 99.0
	var subject := Vector3.ZERO
	if game_manager and game_manager.zombies_root:
		var cam_pos := camera.global_position
		var fwd := -camera.global_transform.basis.z
		for z in game_manager.zombies_root.get_children():
			if z is ZombieAI and not z.dead:
				var v: Vector3 = (z.global_position + Vector3(0, 1.5, 0)) - cam_pos
				var d := v.length()
				if d < 4.5 and d > 0.2 and v.normalized().dot(fwd) > 0.35 and d < nearest:
					nearest = d
					subject = z.face_focus_position()

	var crowding := 0.0 if is_ads else (1.0 - smoothstep(1.1, 1.75, nearest))
	weapon_clearance.position = Vector3(0.022, -0.20, 0.05) * crowding
	weapon_clearance.rotation.x = -0.26 * crowding
	if nearest < 4.2:
		var t: float = clampf((nearest - 0.85) / 3.35, 0.0, 1.0)
		flashlight.light_energy = lerpf(0.24, base_e, t * t)
		flashlight.spot_angle = 57.0
		flashlight.rotation.x = 0.042
		if nearest < 2.2:
			flashlight.position = Vector3(-0.38, 0.25, -0.11)
			flashlight.look_at(subject, Vector3.UP)
			flashlight.light_color = Color(0.96, 0.96, 1.0)
			# Close-up key: tighten smoothly inside 2.2 m so skin/cloth keep texture instead of clipping white
			flashlight.light_energy *= 1.45 * lerpf(0.68, 1.0, smoothstep(0.6, 2.2, nearest))
	else:
		flashlight.light_energy = base_e * _close_surface_flash_scale(-1.0)
	if not flashlight_on:
		flashlight.light_energy = _flashlight_off_energy()

	if game_manager and game_manager.hud and game_manager.hud.post_mat:
		if nearest < 2.4:
			var screen_point := camera.unproject_position(subject) / camera.get_viewport().get_visible_rect().size
			game_manager.hud.post_mat.set_shader_parameter("focus_uv", screen_point)
		game_manager.hud.post_mat.set_shader_parameter("near_focus", 1.0 - smoothstep(1.1, 2.4, nearest))
	if cam_attrs:
		cam_attrs.auto_exposure_enabled = false
		cam_attrs.exposure_multiplier = 1.0
		if nearest < 2.0:
			cam_attrs.dof_blur_far_enabled = true
			cam_attrs.dof_blur_far_distance = camera.global_position.distance_to(subject) + 0.16
			cam_attrs.dof_blur_far_transition = 1.0
			cam_attrs.dof_blur_amount = 0.014
		else:
			cam_attrs.dof_blur_far_enabled = false


func _update_flashlight_and_iris(delta: float) -> void:
	if deterministic_camera:
		_reset_rail_light()
		_apply_deterministic_auto_iris()
		return

	var k := 1.0 - exp(-delta * 10.0)
	_ads_blend = lerpf(_ads_blend, 1.0 if is_ads else 0.0, 1.0 - exp(-delta * 14.0))
	var rb := real_bodycam_mode
	# Real bodycam: the lens stays on the chest harness (only the scoped sniper lifts to the eyepiece)
	camera_mount.position.y = lerpf(0.0, 0.065, _ads_blend if (not rb or current_weapon == 7) else 0.0)

	var flash_rim := 0.14 if muzzle_elapsed < 0.05 else 0.0
	var base_rim := 0.46 if is_reloading else lerpf(0.22, 0.28, _ads_blend)
	var rim_pos_tgt := Vector3(-0.22, -0.06, -0.02) if is_reloading else Vector3(-0.24, 0.15, -0.04)
	if rb:
		# The viewmodel is outside the weapon light's cull mask. A faint cool rim from high left (night sky / spill) plus
		# the beam-slaved fill (_update_vm_fill) keep gun, sights and hands readable without flattening them.
		base_rim = RB_VM_RIM_E * (1.35 if is_reloading else 1.0)
		rim_pos_tgt = Vector3(-0.30, 0.22, 0.08) if not is_reloading else Vector3(-0.26, 0.10, 0.02)
	# Matte bounce in Real Bodycam (no clipped specular streaks on the slide / receiver); classic keeps its default
	var rim_spec := 0.12 if rb else 0.5
	if absf(vm_rim.light_specular - rim_spec) > 0.001:
		vm_rim.light_specular = rim_spec
	vm_rim.light_energy = lerpf(vm_rim.light_energy, base_rim + flash_rim, k)
	vm_rim.position = vm_rim.position.lerp(rim_pos_tgt, k)
	if dust_motes:
		dust_motes.emitting = (global_position.z > -26.5)

	# Smooth zone transition weights (zero hard snaps at Z thresholds!)
	var tunnel_w := smoothstep(-6.5, -10.5, global_position.z) * (1.0 - smoothstep(-26.5, -30.5, global_position.z))
	var snow_w := smoothstep(-26.5, -30.5, global_position.z)
	var hip_e := lerpf(28.0, 52.0, tunnel_w)
	hip_e = lerpf(hip_e, 34.0, snow_w)
	var ads_e := lerpf(72.0, 118.0, tunnel_w)
	ads_e = lerpf(ads_e, 78.0, snow_w)
	if rb:
		# Harsh focused weapon light: brighter hot centre over a tighter cone (the ADS cone tightens only a little)
		hip_e = lerpf(lerpf(38.0, 46.0, tunnel_w), 34.0, snow_w)
		ads_e = lerpf(lerpf(50.0, 60.0, tunnel_w), 42.0, snow_w)
		if _is_compat_renderer:
			# Compatibility / WebGL2 has no auto-exposure to pull the hot spot back: same look, less raw energy.
			# (lower still now that the cone feathers from the centre: at 0.62 the whole disc sat above white and
			# the falloff could not show)
			# (the brick tunnel needs none of the desktop's extra tunnel energy: its walls hold the light close in)
			hip_e *= cb_scale * lerpf(1.0, cb_tunnel_k, tunnel_w)
			ads_e *= cb_scale * lerpf(1.0, cb_tunnel_k, tunnel_w)
	var target_e := lerpf(hip_e, ads_e, _ads_blend)
	# Weapon-rail mount (camera-local): the beam rides the live weapon holder 1:1, so free aim, recoil kick, wall tuck,
	# lean cant and reload tilts all swing it. Measured as the holder's deviation from its hip/ADS rest pose so the
	# beam centre sits on the barrel line (= the aimed bullet line) instead of the model's static grip cant.
	var mount_xf := Transform3D(Basis(), Vector3(0.09, -0.07, -0.44))
	var rb_mount := 0.0
	if rb and weapon_pivot and weapon_clearance:
		rb_mount = clampf(_rb_mount_w, 0.0, 1.0)
		var vm_xf := weapon_clearance.transform * weapon_pivot.transform
		var dev := (vm_xf.basis.orthonormalized() * Basis.from_euler(_vm_rest_rot).inverse()).orthonormalized()
		var fa_b := Basis.from_euler(Vector3(_free_aim_vis.y, _free_aim_vis.x, 0.0))
		# Melee / grenade stow hands the beam back to the chest lens (still following the free-aim wrists)
		var rail_b := dev if rb_mount >= 0.999 else fa_b.slerp(dev, rb_mount)
		var rail_p := vm_xf.origin + dev * Vector3(0.0, -0.02, -0.14)
		# Keep the emitter close to the lens (~14 cm fwd/right) so it never pokes through a wall the camera is against
		rail_p = Vector3(clampf(rail_p.x, -0.10, 0.16), clampf(rail_p.y, -0.20, 0.02), clampf(rail_p.z, -0.46, -0.18))
		mount_xf = Transform3D(rail_b, Vector3(0.09, -0.07, -0.44).lerp(rail_p, rb_mount))

	# Forward beam raycast for subtle bodycam exposure pump + physical wall bounce light
	var space := get_world_3d().direct_space_state
	var hit_dim := 1.0
	var beam_d := 99.0
	var beam_hit := {}
	var close_lens_d := 99.0
	var vm_b_tgt := 0.0
	var vm_b_col := Color(0.92, 0.88, 0.82)
	if space and flashlight_on:
		var orig := camera.global_position
		var fwd := -camera.global_transform.basis.z
		if rb:
			# Cast from the rail emitter down the weapon light's own axis, so the close-wall / close-body response
			# follows the live beam (free aim, lean, recoil), not the lens centre
			fwd = -(camera.global_transform.basis * mount_xf.basis).z
			var emit := camera.global_transform * mount_xf.origin
			# (an emitter that pokes past a surface the lens is pressed against falls back to the lens origin)
			var eq := PhysicsRayQueryParameters3D.create(orig, emit, 1)
			eq.exclude = [get_rid()]
			if space.intersect_ray(eq).is_empty():
				orig = emit
		if rb and _is_compat_renderer:
			_compat_floor_share(space, orig, fwd, delta)
		var q := PhysicsRayQueryParameters3D.create(orig, orig + fwd * 12.0, 1 | 4)
		q.exclude = [get_rid()]
		beam_hit = space.intersect_ray(q)
		beam_d = 12.0
		if beam_hit:
			var dist := orig.distance_to(beam_hit["position"])
			beam_d = dist
			var is_z := beam_hit.get("collider") is ZombieAI
			close_lens_d = camera.global_position.distance_to(beam_hit["position"])
			if rb and not is_z and dist < (7.0 if _is_compat_renderer else 2.6):
				# Graded close-wall falloff: the weapon light eases down as a wall closes in, so plaster, wainscot and
				# blood at 1.3 m keep their texture under the hot spot instead of clipping to a flat white disc (the old
				# 1.10-1.55x CMOS boost). Compatibility has no auto-exposure: it grades from 5 m and cuts much deeper.
				if _is_compat_renderer:
					# Monotonic close-to-far grade: flat at cb_near inside cb_d0, easing to full by cb_d1. The old curve
					# (0.05 at 1 m) left the floor 1-2.5 m ahead 92 % black while the far field ran 4-6x brighter
					# than Forward+; the base energy (cb_scale) now carries the long range instead.
					# (no per-surface gain: keying energy to the centre ray's normal stepped the whole beam x3 across every
					# skirting / floor edge and burnt anything lying on a floor to white)
					hit_dim = lerpf(cb_near, 1.0, smoothstep(cb_d0, cb_d1, dist))
				else:
					hit_dim = lerpf(0.62, 1.0, smoothstep(0.45, 2.6, dist))
			elif dist < 2.8:
				# Zombies get a deeper close-range cut than walls: pale cloth/skin is the first thing to clip
				var hit_floor := 0.30 if is_z else 0.44
				if rb:
					# A body filling the hot spot at arm's length pulls the light down hard so skin / gown keep
					# midtone detail (melee range), a close wall only a little
					hit_floor = (0.44 if _is_compat_renderer else 0.24) if is_z else 0.52
				hit_dim = lerpf(hit_floor, 1.0, smoothstep(0.55, 2.8, dist))
			if rb and not is_z and dist < 4.0:
				# Close plaster / brick throws the beam back at the gun: the viewmodel fill picks it up
				vm_b_tgt = pow(1.0 - smoothstep(0.5, 4.0, dist), 1.4)
				var bc = beam_hit.get("collider")
				var bs := str(bc.get_meta(&"surface", "")) if (bc != null and bc is Object and (bc as Object).has_meta(&"surface")) else ""
				vm_b_col = _surface_bounce_color(bs)
	# Any live zombie filling the beam cone (not just the centre ray) inside 2.8 m also tightens the curve
	_beam_z_near = 99.0
	if flashlight_on and game_manager and game_manager.zombies_root:
		var zc_pos := camera.global_position
		var zc_fwd := -camera.global_transform.basis.z
		var zc_near := 99.0
		for z in game_manager.zombies_root.get_children():
			var zc := z as ZombieAI
			if zc and not zc.dead:
				var zv: Vector3 = (zc.global_position + Vector3(0.0, 1.3, 0.0)) - zc_pos
				var zd := zv.length()
				if zd < 2.8 and zd > 0.15 and zv.normalized().dot(zc_fwd) > 0.55:
					zc_near = minf(zc_near, zd)
		if zc_near < 2.8:
			hit_dim = minf(hit_dim, lerpf((0.46 if _is_compat_renderer else 0.26) if rb else 0.34, 1.0, smoothstep(0.6, 2.8, zc_near)))
		_beam_z_near = zc_near

	if rb and _is_compat_renderer and flashlight_on and beam_d < 98.0:
		# Compatibility: a monotonic close-to-far grade, the beam carrying a little further down open rooms
		hit_dim *= lerpf(1.0, cb_far, smoothstep(cb_far_d0, cb_far_d1, beam_d))
	if rb and _is_compat_renderer and flashlight_on:
		# ...and the share of the beam footprint lying on floors (see _compat_floor_share)
		hit_dim *= lerpf(1.0, cb_floor_k, _cb_floor_share)
	_iris_wall_dim = lerpf(_iris_wall_dim, hit_dim, 1.0 - exp(-delta * 8.0))
	if cam_attrs:
		var exp_tgt := lerpf(0.90, 1.06, _iris_wall_dim)
		if rb and _is_compat_renderer:
			exp_tgt = minf(exp_tgt, 1.0)
		cam_attrs.exposure_multiplier = lerpf(cam_attrs.exposure_multiplier, exp_tgt, 1.0 - exp(-delta * 6.5))
	# A wall inside 1.3 m: the emitter eases back from the rail to the lens. Left on the rail it sits a hand's width
	# from the surface right behind the gun, so the whole lit patch hid behind the slide (WebGL2 went 99 % black at
	# 0.6 m); from the lens the beam opens over the wall the camera actually sees.
	var pull_tgt := (1.0 - smoothstep(0.55, 1.3, close_lens_d)) if flashlight_on else 0.0
	_flash_pull = lerpf(_flash_pull, pull_tgt, 1.0 - exp(-delta * 9.0))
	if rb:
		# Slight downward throw at hip so the hot spot lands on the aim point; dead-center straight behind the front sight in ADS
		var rb_xf := mount_xf * Transform3D(Basis.from_euler(Vector3(lerpf(-0.030, 0.0, _ads_blend), 0.0, 0.0)), Vector3.ZERO)
		if _flash_pull > 0.001:
			rb_xf.origin = rb_xf.origin.lerp(Vector3(0.03, -0.045, -0.02), _flash_pull)
		flashlight.transform = rb_xf
		# The volumetric cone mesh rides the same rail (tip at the emitter, opening down the beam)
		flashlight_cone.transform = rb_xf * Transform3D(Basis.from_euler(Vector3(-PI * 0.5, 0.0, 0.0)), Vector3(0.0, 0.0, -2.51))
	else:
		if flashlight.position.distance_squared_to(Vector3(0.09, -0.07, -0.44)) > 1e-6:
			flashlight.position = Vector3(0.09, -0.07, -0.44)
		_reset_rail_light()
	# Authentic weapon-mounted tactical flashlight coupling: beam physically swings & jolts with muzzle sway, recoil & reloads!
	var beam_jolt_x := 0.0
	var beam_jolt_y := 0.0
	if not deterministic_camera and not rb:
		var hip_w := lerpf(1.0, 0.25, _ads_blend)
		beam_jolt_x = recoil_vel.y * 0.68 + reload_rot_off.x * 0.28 - _sprint_blend * 0.14 - sway_offset.y * 1.15 * hip_w
		beam_jolt_y = -sway_offset.x * 1.45 * hip_w + reload_rot_off.y * 0.24 + _sprint_blend * 0.12
	if not rb:
		var frot := Vector3(lerpf(-0.10, 0.04, _ads_blend) + beam_jolt_x, lerpf(0.0, -0.025, _ads_blend) + beam_jolt_y, 0.0)
		if flashlight.rotation.distance_squared_to(frot) > 1e-6:
			flashlight.rotation = frot
	# Compatibility / WebGL2 has no projector gobo: instead of a flat-topped disc (angle attenuation 2.8) the cone is a
	# little wider with a sub-linear attenuation, so the beam is a tight hot core that feathers out to nothing
	# (Compatibility: the core cone sits well inside the 72 deg spill, so its rim lands on the halo instead of on black)
	var sang := (lerpf(cb_ang, cb_ang - 5.0, _ads_blend) if _is_compat_renderer else lerpf(31.0, 27.0, _ads_blend)) if rb else lerpf(55.0, 32.0, _ads_blend)
	if rb and _flash_pull > 0.001:
		sang += 6.0 * _flash_pull # pressed against a wall the reflector's spill opens the patch a little
	if absf(flashlight.spot_angle - sang) > 0.02:
		flashlight.spot_angle = sang
	# Compatibility (no projector gobo): a sub-linear exponent (1 - rim^0.46) gives a hot centre that feathers out
	# gradually and meets the cone edge with a gentle slope instead of a flat-topped disc with a hard rim; the wide
	# spill spot below fills the halo past that edge
	var satt := (lerpf(cb_satt, cb_satt * 0.91, _ads_blend) if _is_compat_renderer else lerpf(0.60, 0.52, _ads_blend)) if rb else lerpf(0.68, 0.52, _ads_blend)
	if absf(flashlight.spot_angle_attenuation - satt) > 0.002:
		flashlight.spot_angle_attenuation = satt
	if rb and _is_compat_renderer and absf(flashlight.spot_attenuation - cb_att) > 0.002:
		flashlight.spot_attenuation = cb_att
	var vfog_e := lerpf(0.72, 0.28, _ads_blend)
	if absf(flashlight.light_volumetric_fog_energy - vfog_e) > 0.002:
		flashlight.light_volumetric_fog_energy = vfog_e
	var fcol := Color(0.95, 0.97, 1.0).lerp(Color(1.0, 0.72, 0.40), _flash_shadow_boost * 0.75)
	if not flashlight.light_color.is_equal_approx(fcol):
		flashlight.light_color = fcol
	var fe := (target_e * _iris_wall_dim * (1.0 + 0.28 * _flash_shadow_boost)) if flashlight_on else 0.0
	var fe_set := fe if flashlight_on else _flashlight_off_energy()
	if absf(flashlight.light_energy - fe_set) > 0.02 or (not flashlight_on and flashlight.light_energy != fe_set):
		flashlight.light_energy = fe_set
	_update_flashlight_bounce(beam_hit, fe, k)
	_update_flashlight_spill(rb, fe, beam_hit, close_lens_d, delta)
	_vm_bounce_k = lerpf(_vm_bounce_k, vm_b_tgt if flashlight_on else 0.0, 1.0 - exp(-delta * 7.0))
	_vm_bounce_col = _vm_bounce_col.lerp(vm_b_col, 1.0 - exp(-delta * 5.0))
	_update_vm_fill(rb, target_e, k)
	var show_cone := _should_show_flashlight_cone()
	if flashlight_cone.visible != show_cone:
		flashlight_cone.visible = show_cone

	# Keep live zombies' crowding subtle weapon clearance without teleporting flashlight!
	var nearest := 99.0
	if game_manager and game_manager.zombies_root:
		var cam_pos := camera.global_position
		var fwd := -camera.global_transform.basis.z
		for z in game_manager.zombies_root.get_children():
			var zb := z as ZombieAI
			if zb and not zb.dead and zb.state != ZombieAI.State.SPAWNING:
				var d: float = zb.global_position.distance_to(cam_pos)
				if d < 2.2 and v_dot(zb.global_position - cam_pos, fwd) > 0.35:
					nearest = minf(nearest, d)
	var crowding := 0.0 if is_ads else (1.0 - smoothstep(0.95, 1.45, nearest))
	var cp := Vector3(0.015, -0.14, 0.06) * crowding
	if weapon_clearance.position.distance_squared_to(cp) > 1e-6:
		weapon_clearance.position = weapon_clearance.position.lerp(cp, k)
	var crx := -0.18 * crowding
	if absf(weapon_clearance.rotation.x - crx) > 0.001:
		weapon_clearance.rotation.x = lerpf(weapon_clearance.rotation.x, crx, k)

	if game_manager and game_manager.hud and game_manager.hud.post_mat and absf(_last_near_focus) > 0.001:
		_last_near_focus = 0.0
		game_manager.hud.post_mat.set_shader_parameter("near_focus", 0.0)
	if cam_attrs:
		if not cam_attrs.auto_exposure_enabled and RenderingServer.get_current_rendering_method() != "gl_compatibility":
			cam_attrs.auto_exposure_enabled = true
		if cam_attrs.dof_blur_far_enabled:
			cam_attrs.dof_blur_far_enabled = false


# REAL BODYCAM viewmodel light levels (layer 2 only). Calibrated on the G17 / M870 / knife in the unlit lobby so the
# gun reads as dark gun-metal with a distinct notch and post (never 0,0,0, never a flat lit cartoon prop).
const RB_VM_RIM_E := 0.40 # cool high-left rim
const RB_VM_AMBIENT_E := 0.21 # fill floor with the weapon light off (starlight / practicals)
const RB_VM_SPILL_E := 0.27 # share of the weapon light's own spill reaching the viewmodel (~10-14 %)
const RB_VM_BOUNCE_E := 0.34 # extra fill at a wall right in front of the muzzle
const RB_VM_WARM_E := 0.14 # warm counter-fill (desktop only)


## Beam-slaved viewmodel fill: seated behind / above the rail emitter and pointing down the beam, so it swings with
## free aim, lean and recoil exactly like the weapon light whose spill and wall bounce it stands in for.
func _update_vm_fill(rb: bool, beam_e: float, k: float) -> void:
	if vm_fill == null:
		return
	if not rb:
		if vm_fill.light_energy != 0.0:
			vm_fill.light_energy = 0.0
		if vm_warm and vm_warm.light_energy != 0.0:
			vm_warm.light_energy = 0.0
		return
	vm_fill.transform = flashlight.transform * Transform3D(Basis(), Vector3(-0.09, 0.17, 0.66))
	# beam_e is the hip / ADS target energy (38..60 desktop): the fill follows it as a fraction, not the iris pump
	var on_k := 1.0 if flashlight_on else 0.0
	var beam_k := clampf(beam_e / (18.0 if _is_compat_renderer else 44.0), 0.5, 1.5)
	# Compatibility has no auto exposure to lift a dark frame and crushes its shadows harder: with the lamp off it
	# needs about 3x the fill for the same readable gun-metal, with it on about 1.5x
	var amb := RB_VM_AMBIENT_E * (2.2 if _is_compat_renderer else 1.0)
	var e := amb + on_k * (RB_VM_SPILL_E * beam_k + RB_VM_BOUNCE_E * _vm_bounce_k) * (1.5 if _is_compat_renderer else 1.0)
	if is_grenade_throwing():
		e *= 1.6 # two gloves bracket the chest-mounted beam during the hold
	elif is_reloading:
		e *= 1.25 # hands working at the chest sit deeper in the spill
	elif _inspect_t >= 0.0 or _inspect_glint > 0.001:
		# Turned over in the spill for a look: steel flares as a flat or an edge rolls through the beam
		e *= lerpf(1.0, 1.18, _inspect_env) + 0.55 * _inspect_glint
	vm_fill.light_energy = lerpf(vm_fill.light_energy, e, k)
	var col := Color(0.93, 0.95, 1.0).lerp(_vm_bounce_col, 0.75 * _vm_bounce_k * on_k)
	if not vm_fill.light_color.is_equal_approx(col):
		vm_fill.light_color = col
	if vm_warm:
		vm_warm.light_energy = lerpf(vm_warm.light_energy, RB_VM_WARM_E * (0.55 + 0.45 * on_k), k)


## Puts the flashlight / beam cone back on the classic chest mount (roll and cone pose a Real Bodycam frame may leave)
func _reset_rail_light() -> void:
	if vm_fill and vm_fill.light_energy != 0.0:
		vm_fill.light_energy = 0.0
	if vm_warm and vm_warm.light_energy != 0.0:
		vm_warm.light_energy = 0.0
	if absf(vm_rim.light_specular - 0.5) > 0.001:
		vm_rim.light_specular = 0.5
	if absf(flashlight.rotation.z) > 1e-6:
		flashlight.rotation.z = 0.0
	if flashlight_cone.position.distance_squared_to(Vector3(0.09, -0.07, -2.95)) > 1e-6 or absf(flashlight_cone.rotation.x + PI * 0.5) > 1e-4:
		flashlight_cone.transform = Transform3D(Basis.from_euler(Vector3(-PI * 0.5, 0.0, 0.0)), Vector3(0.09, -0.07, -2.95))


func v_dot(v: Vector3, fwd: Vector3) -> float:
	return v.normalized().dot(fwd) if v.length_squared() > 0.001 else 0.0


## Close-range flashlight energy scale (1.0 beyond 2.8 m). Casts the beam centre ray when
## `dist` < 0 so the deterministic capture path also tightens on walls/doors right in front.
func _close_surface_flash_scale(dist: float) -> float:
	var is_zombie := false
	if dist < 0.0:
		var space := get_world_3d().direct_space_state if is_inside_tree() else null
		if space == null or camera == null:
			return 1.0
		var orig := camera.global_position
		var q := PhysicsRayQueryParameters3D.create(orig, orig - camera.global_transform.basis.z * 2.8, 1 | 4)
		q.exclude = [get_rid()]
		var h := space.intersect_ray(q)
		if h.is_empty():
			return 1.0
		dist = orig.distance_to(h["position"])
		is_zombie = h.get("collider") is ZombieAI
	if dist >= 2.8:
		return 1.0
	return lerpf(0.30 if is_zombie else 0.44, 1.0, smoothstep(0.55, 2.8, dist))


func get_current_weapon_name() -> String:
	if current_weapon == 3:
		var m: Dictionary = MELEE_CATALOG.get(equipped_melee_id, MELEE_CATALOG["knife"])
		return str(m["name"])
	var base := str(WEAPONS[current_weapon]["name"])
	var tags: Array[String] = []
	if is_weapon_upgraded(current_weapon):
		tags.append("MK-II")
	tags.append_array(get_attachment_tags(current_weapon))
	return base if tags.is_empty() else ("%s [%s]" % [base, "+".join(tags)])


## Short HUD tags for every installed attachment / upgrade (MK-II is added separately by callers).
func get_attachment_tags(idx: int) -> Array[String]:
	var tags: Array[String] = []
	if has_attachment(idx, "optic"): tags.append("RDS")
	if has_attachment(idx, "suppressor"): tags.append("SD")
	if has_attachment(idx, "ext_mag") and not is_weapon_upgraded(idx): tags.append("EXT")
	if has_attachment(idx, "speed_loader"): tags.append("SPD")
	if has_attachment(idx, "choke"): tags.append("CHOKE")
	if has_attachment(idx, "dragons_breath"): tags.append("DB")
	if has_attachment(idx, "ap_flechette"): tags.append("FLECH")
	if has_attachment(idx, "ap_rounds"): tags.append("AP")
	if has_attachment(idx, "explosive_bolts"): tags.append("EXPL")
	if has_attachment(idx, "quick_draw"): tags.append("QD")
	return tags


## Weapon-authentic workbench upgrade path, in the order the bench offers them. Shotguns never get a forced
## red dot (the sawed-off has none at all); optics stay an optional last pick where the weapon takes one.
static func get_upgrade_path(idx: int) -> Array[String]:
	var out: Array[String] = []
	match idx:
		11: # Sawed-off double barrel
			out.assign(["speed_loader", "choke", "dragons_breath", "ap_flechette"])
		2, 9: # M870, Benelli M4
			out.assign(["speed_loader", "choke", "dragons_breath", "ext_mag", "optic"])
		1, 5, 8, 10, 12, 13, 14, 7: # rifles, SMG, LMG, bolt guns
			out.assign(["speed_loader", "ap_rounds", "ext_mag", "suppressor", "optic"])
			if idx == 13 or idx == 14 or idx == 7:
				out.erase("ext_mag") # en-bloc clip / stripper-fed internal magazines
			if idx == 7 or idx == 13 or idx == 14:
				out.erase("optic") # carry their own sights (and the M1903's scope)
		0: # G17
			out.assign(["speed_loader", "ap_rounds", "ext_mag", "suppressor", "optic"])
		6: # .44 Magnum
			out.assign(["speed_loader", "ap_rounds", "optic"])
		15, 4: # Heavy crossbow, compound bow
			out.assign(["explosive_bolts", "quick_draw"])
	if idx >= 0 and idx < WEAPONS.size() and bool(WEAPONS[idx].get("has_holo", false)):
		out.erase("optic")
	return out


## Display name of an upgrade on a given weapon (the same id reads differently per weapon class).
static func get_upgrade_label(idx: int, id: String) -> String:
	match id:
		"speed_loader":
			if idx == 11: return "SPEED LOADER"
			if idx == 2 or idx == 9: return "QUICK SHELL FEED"
			return "SLEIGHT OF HAND"
		"choke":
			return "TIGHT CHOKE" if idx == 11 else "TACTICAL CHOKE"
		"dragons_breath": return "DRAGON'S BREATH"
		"ap_flechette": return "AP FLECHETTE"
		"ext_mag": return "EXTENDED TUBE" if (idx == 2 or idx == 9) else "EXTENDED MAG"
		"optic": return "RED-DOT OPTIC"
		"suppressor": return "SUPPRESSOR"
		"ap_rounds": return "AP ROUNDS"
		"explosive_bolts": return "EXPLOSIVE BROADHEADS"
		"quick_draw": return "QUICK-DRAW LIMBS"
	return id.to_upper()


static func get_upgrade_desc(idx: int, id: String) -> String:
	match id:
		"speed_loader": return "+%d%% RELOAD SPEED" % int(round(float(RELOAD_SPEED_BONUS.get(idx, 0.30)) * 100.0))
		"choke": return "TIGHTER LETHAL PELLET PATTERN  ·  +40% RANGE"
		"dragons_breath": return "INCENDIARY SHELLS IGNITE ZOMBIES ON HIT"
		"ap_flechette": return "SHREDS HELMETS & RIOT SHIELDS  ·  PIERCES A BODY"
		"ext_mag": return "+2 SHELLS" if (idx == 2 or idx == 9) else "+45% MAGAZINE"
		"optic": return "OPTIONAL RED-DOT SIGHT"
		"suppressor": return "-35% RECOIL  ·  QUIET MUZZLE"
		"ap_rounds": return "+55% DAMAGE VS HELMETS, SHIELDS & BOILER ARMOR"
		"explosive_bolts": return "STICKY BROADHEAD DETONATES AFTER 0.35 S  ·  5.2 M BLAST"
		"quick_draw": return "+35% DRAW & RELOAD SPEED"
	return ""


static func get_upgrade_cost(_idx: int, id: String) -> int:
	return int(UPGRADE_COSTS.get(id, 500))


func can_install_attachment(idx: int, id: String) -> bool:
	return get_upgrade_path(idx).has(id) and not has_attachment(idx, id)


## Remaining (not yet installed) upgrades for a weapon: [{id, name, desc, cost}], bench order.
func get_available_upgrades(idx: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in get_upgrade_path(idx):
		if not has_attachment(idx, id):
			out.append({"id": id, "name": get_upgrade_label(idx, id), "desc": get_upgrade_desc(idx, id), "cost": get_upgrade_cost(idx, id)})
	return out


## Next upgrade the workbench should offer for this weapon ("" when the path is complete).
func get_next_workbench_upgrade(idx: int) -> String:
	for id: String in get_upgrade_path(idx):
		if not has_attachment(idx, id):
			return id
	return ""


## Validated purchase: only upgrades on this weapon's path, charged through the game manager's points.
## Returns {"ok": bool, "msg": String, "cost": int}.
func buy_attachment(idx: int, id: String) -> Dictionary:
	if idx < 0 or idx >= WEAPONS.size():
		return {"ok": false, "msg": "NO WEAPON", "cost": 0}
	var label := get_upgrade_label(idx, id)
	if not get_upgrade_path(idx).has(id):
		return {"ok": false, "msg": "%s CANNOT TAKE %s" % [WEAPONS[idx]["name"], label], "cost": 0}
	if has_attachment(idx, id):
		return {"ok": false, "msg": "%s ALREADY INSTALLED" % label, "cost": 0}
	var cost := get_upgrade_cost(idx, id)
	if game_manager and "points" in game_manager:
		if int(game_manager.points) < cost:
			return {"ok": false, "msg": "NEED %d POINTS FOR %s" % [cost, label], "cost": cost}
		if game_manager.has_method("add_points"):
			game_manager.add_points(-cost)
	add_attachment(idx, id)
	return {"ok": true, "msg": "INSTALLED %s (-%d PTS)  ·  %s" % [label, cost, get_upgrade_desc(idx, id)], "cost": cost}


## Mall Armory special wall-buy: Heavy Crossbow with Explosive Broadheads, full quiver, equipped immediately.
func grant_explosive_crossbow() -> void:
	acquire_weapon(15, false)
	add_attachment(15, "explosive_bolts")
	ammo_in_mag[15] = get_weapon_mag_size(15)
	ammo_reserve[15] = int(WEAPONS[15]["reserve_max"])
	weapon_chambered[15] = true
	if current_weapon != 15:
		_equip_weapon(15, true)
	emit_signal("status_message", "EXPLOSIVE CROSSBOW  ·  STICKY BROADHEADS DETONATE IN A 5.2 M BLAST")


## Reload / draw speed multiplier: speed loader / quick-draw limbs stack multiplicatively with Quick Hands.
func get_reload_speed_mult(idx: int) -> float:
	var k := 1.35 if perks.has("quickhands") else 1.0
	if has_attachment(idx, "speed_loader"):
		k *= 1.0 + float(RELOAD_SPEED_BONUS.get(idx, 0.30))
	if has_attachment(idx, "quick_draw"):
		k *= 1.35
	k *= float(weapon_mastery_reload.get(idx, 1.0))
	return k


func has_attachment(idx: int, mod_key: String) -> bool:
	if not weapon_attachments.has(idx):
		return false
	return bool((weapon_attachments[idx] as Dictionary).get(mod_key, false))


func add_attachment(idx: int, mod_key: String) -> void:
	if idx < 0 or idx >= WEAPONS.size():
		return
	if not weapon_attachments.has(idx):
		weapon_attachments[idx] = {}
	(weapon_attachments[idx] as Dictionary)[mod_key] = true
	if mod_key == "ext_mag":
		ammo_in_mag[idx] = get_weapon_mag_size(idx)
	if idx == current_weapon:
		var w: Dictionary = WEAPONS[idx]
		var use_holo := bool(w["has_holo"]) or has_attachment(idx, "optic")
		var show_hood := has_attachment(idx, "optic") or bool(w["has_holo"])
		var hpos: Vector3 = w.get("holo_pos", Vector3.ZERO)
		if hpos == Vector3.ZERO:
			hpos = Vector3(0.0, 0.072, -0.12)
		_optic_rest_pos = hpos
		holo_quad.visible = use_holo
		holo_quad.position = hpos
		if show_hood:
			_ensure_optic_hood()
		if is_instance_valid(optic_hood):
			optic_hood.visible = show_hood
			optic_hood.position = hpos
			optic_hood.rotation = Vector3.ZERO
			if is_instance_valid(_optic_clamp):
				_optic_clamp.visible = _weapon_weight_class(idx) > 0
			if is_instance_valid(_optic_riser):
				_optic_riser.visible = idx == 1


func is_no_refill_weapon(idx: int) -> bool:
	if idx < 0 or idx >= WEAPONS.size():
		return false
	return bool(WEAPONS[idx].get("no_ammo_refill", false))


func get_weapon_mag_size(idx: int) -> int:
	if idx < 0 or idx >= WEAPONS.size():
		return 1
	var base := int(WEAPONS[idx]["mag_size"])
	if bool(WEAPONS[idx].get("is_bow", false)) or bool(WEAPONS[idx].get("is_melee", false)) or bool(WEAPONS[idx].get("is_crossbow", false)) or bool(WEAPONS[idx].get("is_rpg", false)) or bool(WEAPONS[idx].get("is_flamethrower", false)) or idx == 6 or idx == 11:
		return base
	if (idx == 2 or idx == 9) and has_attachment(idx, "ext_mag") and not is_weapon_upgraded(idx):
		return base + 2 # extended magazine tube: two more shells
	if is_weapon_upgraded(idx) or has_attachment(idx, "ext_mag"):
		return maxi(base + 2, int(round(float(base) * 1.45)))
	return base


func is_weapon_upgraded(idx: int) -> bool:
	return idx >= 0 and idx < upgraded_weapons.size() and upgraded_weapons[idx]


func upgrade_weapon(idx: int) -> void:
	if idx < 0 or idx >= WEAPONS.size():
		return
	upgraded_weapons[idx] = true
	if not is_no_refill_weapon(idx):
		ammo_in_mag[idx] = get_weapon_mag_size(idx)
		ammo_reserve[idx] = int(WEAPONS[idx]["reserve_max"])
		weapon_chambered[idx] = true


func _sync_unlocked_from_loadout() -> void:
	for i in range(unlocked_weapons.size()):
		unlocked_weapons[i] = false
	for idx: int in firearm_slots:
		if idx >= 0 and idx < unlocked_weapons.size():
			unlocked_weapons[idx] = true
	if special_slot >= 0 and special_slot < unlocked_weapons.size():
		unlocked_weapons[special_slot] = true
	unlocked_weapons[3] = (equipped_melee_id != "")


func get_slot_key_for_weapon(idx: int) -> String:
	if idx == 3:
		return "5"
	if idx == special_slot and special_slot >= 0:
		return "4"
	var pos := firearm_slots.find(idx)
	if pos >= 0:
		return str(pos + 1)
	return str(WEAPONS[idx].get("key", "?"))


func get_claim_prompt_label(idx: int) -> String:
	if idx < 0 or idx >= WEAPONS.size():
		return "[E] CLAIM WEAPON"
	var wname := str(WEAPONS[idx]["name"])
	if bool(WEAPONS[idx].get("is_special", false)):
		if special_slot >= 0 and special_slot != idx:
			return "[E] SWAP [4] %s -> %s" % [WEAPONS[special_slot]["name"], wname]
		return "[E] CLAIM [4] %s (SPECIAL)" % wname
	if firearm_slots.has(idx):
		return "[E] REFILL [%d] %s" % [firearm_slots.find(idx) + 1, wname]
	if firearm_slots.size() < MAX_FIREARM_SLOTS:
		return "[E] CLAIM [%d] %s" % [firearm_slots.size() + 1, wname]
	var rep_slot := firearm_slots.find(current_weapon)
	if rep_slot < 0:
		rep_slot = MAX_FIREARM_SLOTS - 1
	var old_idx := firearm_slots[rep_slot]
	return "[E] SWAP [%d] %s -> %s" % [rep_slot + 1, WEAPONS[old_idx]["name"], wname]


func acquire_weapon(idx: int, equip_now: bool = true) -> Dictionary:
	if idx < 0 or idx >= WEAPONS.size() or idx == 3:
		return {"ok": false}
	ensure_weapon_rig(idx)
	var is_spec := bool(WEAPONS[idx].get("is_special", false))
	var slot_key := ""
	var replaced := -1
	if is_spec:
		if special_slot >= 0 and special_slot != idx:
			replaced = special_slot
		special_slot = idx
		slot_key = "4"
	else:
		var existing := firearm_slots.find(idx)
		if existing >= 0:
			slot_key = str(existing + 1)
		elif firearm_slots.size() < MAX_FIREARM_SLOTS:
			firearm_slots.append(idx)
			slot_key = str(firearm_slots.size())
		else:
			var rep_slot := firearm_slots.find(current_weapon)
			if rep_slot < 0:
				rep_slot = MAX_FIREARM_SLOTS - 1
			replaced = firearm_slots[rep_slot]
			firearm_slots[rep_slot] = idx
			slot_key = str(rep_slot + 1)
	if replaced >= 0 and replaced < upgraded_weapons.size():
		upgraded_weapons[replaced] = false
		weapon_attachments.erase(replaced)
	_sync_unlocked_from_loadout()
	ammo_in_mag[idx] = get_weapon_mag_size(idx)
	ammo_reserve[idx] = int(WEAPONS[idx]["reserve_max"])
	weapon_chambered[idx] = true
	if equip_now or replaced == current_weapon:
		_equip_weapon(idx, true)
	return {"ok": true, "slot_key": slot_key, "replaced": replaced}


func swap_firearm_slots(a: int, b: int) -> bool:
	if a < 0 or b < 0 or a >= firearm_slots.size() or b >= firearm_slots.size() or a == b:
		return false
	var tmp := firearm_slots[a]
	firearm_slots[a] = firearm_slots[b]
	firearm_slots[b] = tmp
	return true


func drop_firearm_slot(slot_idx: int) -> bool:
	if firearm_slots.size() <= 1 or slot_idx < 0 or slot_idx >= firearm_slots.size():
		return false
	var removed := firearm_slots[slot_idx]
	firearm_slots.remove_at(slot_idx)
	if removed >= 0 and removed < upgraded_weapons.size():
		upgraded_weapons[removed] = false
		weapon_attachments.erase(removed)
	_sync_unlocked_from_loadout()
	if current_weapon == removed and not firearm_slots.is_empty():
		_equip_weapon(firearm_slots[0], true)
	return true


func equip_firearm_slot(slot_idx: int) -> void:
	if slot_idx >= 0 and slot_idx < firearm_slots.size():
		_equip_weapon(firearm_slots[slot_idx], false)


func equip_special_slot() -> void:
	if special_slot >= 0:
		_equip_weapon(special_slot, false)


func equip_melee_slot() -> void:
	if equipped_melee_id != "":
		_equip_weapon(3, false)


func unlock_weapon_silent(idx: int) -> void:
	acquire_weapon(idx, false)


func acquire_melee_weapon(m_id: String) -> void:
	if not MELEE_CATALOG.has(m_id):
		return
	# Never downgrade Spiked Baseball Bat back to plain Bat, and replace plain Bat in owned_melee when upgrading!
	if m_id == "bat" and owned_melee.has("bat_spiked"):
		select_melee_weapon("bat_spiked")
		return
	if m_id == "bat_spiked":
		var bi := owned_melee.find("bat")
		if bi >= 0:
			owned_melee[bi] = "bat_spiked"
		elif not owned_melee.has("bat_spiked"):
			owned_melee.append("bat_spiked")
	elif not owned_melee.has(m_id):
		owned_melee.append(m_id)
	select_melee_weapon(m_id)


func select_melee_weapon(m_id: String) -> void:
	if m_id == "":
		equipped_melee_id = ""
		_sync_unlocked_from_loadout()
		if current_weapon == 3 and not firearm_slots.is_empty():
			_equip_weapon(firearm_slots[0], true)
		return
	if not MELEE_CATALOG.has(m_id):
		return
	if not _thrown.is_empty() and str(_thrown["id"]) == m_id:
		return # still buried in something: retrieve it first
	if not owned_melee.has(m_id):
		owned_melee.append(m_id)
	if equipped_melee_id != m_id:
		_melee_counter_window = 0.0
		stop_melee_block()
	equipped_melee_id = m_id
	if _melee_holder != null and is_instance_valid(_melee_holder):
		ensure_melee_node(m_id)
	for k in _melee_nodes.keys():
		if is_instance_valid(_melee_nodes[k]):
			(_melee_nodes[k] as Node3D).visible = (str(k) == m_id)
	_sync_melee_left_grip()
	_sync_unlocked_from_loadout()


func unlock_and_equip(idx: int) -> void:
	acquire_weapon(idx, true)


func dev_give_all_ammo_and_grenades() -> void:
	for idx: int in firearm_slots:
		ammo_in_mag[idx] = get_weapon_mag_size(idx)
		ammo_reserve[idx] = int(WEAPONS[idx]["reserve_max"])
		weapon_chambered[idx] = true
	if special_slot >= 0:
		ammo_in_mag[special_slot] = get_weapon_mag_size(special_slot)
		ammo_reserve[special_slot] = int(WEAPONS[special_slot]["reserve_max"])
		weapon_chambered[special_slot] = true
	grenade_counts["frag"] = maxi(int(grenade_counts.get("frag", 0)), 4)
	grenade_counts["molotov"] = maxi(int(grenade_counts.get("molotov", 0)), 3)
	grenade_counts["shock"] = maxi(int(grenade_counts.get("shock", 0)), 3)


func _weapon_short_label(wi: int) -> String:
	const SHORT_MAP := {
		0: "G17", 1: "M16A2", 2: "M870", 3: "MELEE", 4: "BOW", 5: "MP5",
		6: ".44", 7: "M1903", 8: "AK-74", 9: "BENELLI", 10: "M249",
		11: "SAWED", 12: "FAMAS", 13: "GARAND", 14: "KAR98K", 15: "XBOW", 16: "FLAMER", 17: "RPG-7",
	}
	return str(SHORT_MAP.get(wi, str(WEAPONS[wi]["name"]).split(" ")[0]))


func get_hotbar_summary() -> String:
	var parts: Array[String] = []
	for i in range(MAX_FIREARM_SLOTS):
		if i < firearm_slots.size():
			var wi := firearm_slots[i]
			var short_nm := _weapon_short_label(wi)
			var mark := "*" if wi == current_weapon else ""
			parts.append("[%d]%s%s" % [i + 1, mark, short_nm])
		else:
			parts.append("[%d]---" % (i + 1))
	if special_slot >= 0:
		var snm := _weapon_short_label(special_slot)
		parts.append("[4]%s%s" % ["*" if special_slot == current_weapon else "", snm])
	var m_lbl := "SPIKED" if equipped_melee_id == "bat_spiked" else (str(MELEE_CATALOG[equipped_melee_id]["name"]).split(" ")[-1] if (equipped_melee_id != "" and MELEE_CATALOG.has(equipped_melee_id)) else "BASH")
	parts.append("[V]%s" % m_lbl)
	var g_lbl: String = str(GRENADE_LABELS.get(equipped_grenade, "FRAG"))
	var g_cnt: int = int(grenade_counts.get(equipped_grenade, 0))
	parts.append("[G]%s:%d" % [g_lbl, g_cnt])
	return "  ".join(parts)


func cycle_grenade() -> void:
	var idx := GRENADE_ORDER.find(equipped_grenade)
	for step in range(1, GRENADE_ORDER.size() + 1):
		var cand: String = GRENADE_ORDER[(idx + step) % GRENADE_ORDER.size()]
		if int(grenade_counts.get(cand, 0)) > 0 or step == GRENADE_ORDER.size():
			equipped_grenade = cand
			emit_signal("status_message", "THROWABLE: %s (%d) [G TO THROW]" % [GRENADE_LABELS[cand], int(grenade_counts.get(cand, 0))])
			return


func select_grenade(g_type: String) -> void:
	if GRENADE_LABELS.has(g_type):
		equipped_grenade = g_type


func add_grenade(g_type: String, count: int = 1) -> void:
	if GRENADE_LABELS.has(g_type):
		grenade_counts[g_type] = mini(6, int(grenade_counts.get(g_type, 0)) + count)


func cancel_bow_draw(require_repull: bool = false) -> void:
	if _bow_drawing:
		_bow_drawing = false
		_bow_draw = 0.0
		_bow_hold_time = 0.0
		if sfx_bow_draw and sfx_bow_draw.playing:
			sfx_bow_draw.stop()
	if require_repull:
		_bow_require_repull = true


func _finish_reload() -> void:
	if not is_reloading:
		return
	_commit_mag_ammo()
	weapon_chambered[current_weapon] = true
	is_reloading = false
	reload_cancel_req = false
	_shotgun_fire_on_cancel = false
	reload_pos_off = Vector3.ZERO
	reload_rot_off = Vector3.ZERO
	_reset_weapon_parts()


func _cycle_owned_weapon(dir: int) -> void:
	var owned: Array[int] = []
	for idx: int in firearm_slots:
		owned.append(idx)
	if special_slot >= 0:
		owned.append(special_slot)
	if equipped_melee_id != "":
		owned.append(3)
	if owned.size() <= 1:
		return
	var pos := owned.find(current_weapon)
	if pos < 0:
		_equip_weapon(owned[0])
		return
	_equip_weapon(owned[(pos + dir + owned.size()) % owned.size()])


## One look step in mouse pixels. Captured mouse motion and TouchControls drag look share this path (the touch layer
## converts its drag to the same pixel scale), so sensitivity, ADS / scope scaling, grab damping and sway match.
func apply_look_delta(rel: Vector2) -> void:
	var sens := mouse_sens * (0.35 if (current_weapon == 7 and sniper_scope_alpha > 0.5) else (ads_sens_mult if is_ads else 1.0))
	if grabbed_by != null:
		sens *= 0.55
	var dx: float = -rel.x * sens
	var dy: float = -rel.y * sens * (-1.0 if invert_y else 1.0)
	_apply_free_aim_input(dx, dy)
	sway_offset.x = clamp(sway_offset.x + dx * 1.6, -0.065, 0.065)
	sway_offset.y = clamp(sway_offset.y + dy * 1.6, -0.055, 0.055)


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled or dead or deterministic_camera:
		return
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED and not TouchControls.active:
		apply_look_delta(event.relative)
	elif event is InputEventKey:
		var lean_d := _lean_dir_of(event)
		if lean_d != 0:
			if not event.echo:
				_on_lean_key(lean_d, event.pressed)
			return
		if not event.pressed or event.echo:
			return
		match event.physical_keycode:
			KEY_1: equip_firearm_slot(0)
			KEY_2: equip_firearm_slot(1)
			KEY_3: equip_firearm_slot(2)
			KEY_4: equip_special_slot()
			KEY_5: equip_melee_slot()
			KEY_G:
				if start_grenade_throw():
					_grenade_from_key = true
			KEY_Q: cycle_grenade()
			KEY_H: start_weapon_inspect()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cycle_owned_weapon(1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cycle_owned_weapon(-1)


# =====================================================================================================================
# Bodycam animation layers: free-aim deadzone, tactical lean, chest-harness springs, wall tuck, recoil springs, equip
# weight and weapon inspect. Every one of these runs from _process after the deterministic_camera early-out, so the
# verification captures and their exact hit rays are untouched.
# =====================================================================================================================

## Weight class of a weapon for draw / footstep feel: 0 handgun, 1 SMG, 2 rifle, 3 shotgun, 4 heavy, 5 melee
func _weapon_weight_class(idx: int) -> int:
	match idx:
		0, 6:
			return 0
		5:
			return 1
		2, 9, 11:
			return 3
		10, 16, 17:
			return 4
		3:
			return 5
	return 2


func _weapon_weight_k(idx: int) -> float:
	match _weapon_weight_class(idx):
		0:
			return 0.80
		1:
			return 0.90
		3:
			return 1.12
		4:
			return 1.38
		5:
			return 0.85
	return 1.0


## True while REAL BODYCAM drives the live camera (never during deterministic verification views)
func _rb_active() -> bool:
	return real_bodycam_mode and not deterministic_camera


func _rb_scoped() -> bool:
	return current_weapon == 7 and sniper_scope_alpha > 0.5


## Free-aim cone half-extents (radians) for the current mode, weapon class and ADS blend
func _free_aim_limits(ads: float) -> Vector2:
	if _rb_active():
		if _rb_scoped():
			return Vector2.ZERO
		match _weapon_weight_class(current_weapon):
			0:
				return RB_FREE_AIM_HIP_PISTOL.lerp(RB_FREE_AIM_ADS_PISTOL, ads)
			1, 5:
				return RB_FREE_AIM_HIP_SMG.lerp(RB_FREE_AIM_ADS_SMG, ads)
			4:
				return RB_FREE_AIM_HIP_HEAVY.lerp(RB_FREE_AIM_ADS_HEAVY, ads)
		return RB_FREE_AIM_HIP.lerp(RB_FREE_AIM_ADS, ads)
	return FREE_AIM_HIP.lerp(FREE_AIM_ADS, ads)


func _rb_inner_direct() -> float:
	match _weapon_weight_class(current_weapon):
		0:
			return 0.04 # handguns: ~96% pure wrist/arm sweep inside the inner deadzone
		1, 5:
			return 0.10
		4:
			return 0.28
	return RB_FREE_AIM_DIRECT


func _apply_free_aim_input(dx: float, dy: float) -> void:
	# Part of every mouse delta turns the torso camera at once; the rest swings the wrists inside the free-aim cone, and
	# whatever overflows the cone turns the torso too. Aim (yaw + free aim) always equals the summed mouse input.
	var ads := clampf(_ads_blend, 0.0, 1.0)
	var lim := _free_aim_limits(ads)
	var direct := lerpf(FREE_AIM_DIRECT, 1.0, ads)
	if _rb_active():
		# Smoothly ramp chest turn from near-zero in the inner deadzone to 0.55 near the outer rim (no hard wall bump!)
		var rim_f := maxf(absf(_free_aim.x) / maxf(lim.x, 1e-4), absf(_free_aim.y) / maxf(lim.y, 1e-4))
		direct = lerpf(_rb_inner_direct(), 0.55, smoothstep(0.55, 1.0, rim_f))
	if grabbed_by != null or _rb_scoped():
		direct = 1.0
	yaw += dx * direct
	pitch = clampf(pitch + dy * direct, -1.35, 1.35)
	var fx := _free_aim.x + dx * (1.0 - direct)
	var fy := _free_aim.y + dy * (1.0 - direct)
	var cx := clampf(fx, -lim.x, lim.x)
	var cy := clampf(fy, -lim.y, lim.y)
	yaw += fx - cx
	pitch = clampf(pitch + (fy - cy), -1.35, 1.35)
	_free_aim = Vector2(cx, cy)


func _update_free_aim(delta: float) -> void:
	var ads := clampf(_ads_blend, 0.0, 1.0)
	var lim := _free_aim_limits(ads)
	# Shouldering the weapon squeezes the cone: the overflow is handed to the torso camera as the cone tightens
	var cx := clampf(_free_aim.x, -lim.x, lim.x)
	var cy := clampf(_free_aim.y, -lim.y, lim.y)
	var kf := 1.0 - exp(-delta * lerpf(_cam_follow_lag, 9.0, ads) * (1.35 if is_sprinting else 1.0))
	if _rb_active():
		# Real bodycam: the gun STAYS where it was aimed (both hip & ADS!). Walking squares the chest up with it;
		# standing still only a gun parked on the outer rim drifts back, very slowly. Aim (yaw + free aim) is conserved.
		var moving := Vector2(velocity.x, velocity.z).length() > 0.6
		var rim := maxf(absf(cx) / maxf(lim.x, 1e-4), absf(cy) / maxf(lim.y, 1e-4))
		var rate := RB_ALIGN_MOVING * (1.3 if is_sprinting else 1.0) if moving else RB_ALIGN_RIM * smoothstep(0.82, 1.0, rim)
		kf = 1.0 - exp(-delta * rate)
	var tx := (_free_aim.x - cx) + cx * kf
	var ty := (_free_aim.y - cy) + cy * kf
	if absf(tx) > 1e-7 or absf(ty) > 1e-7:
		_free_aim.x -= tx
		_free_aim.y -= ty
		yaw += tx
		pitch = clampf(pitch + ty, -1.35, 1.35)


## Free-aim offset the barrel really points along: the wrists plus the live recoil jump, kept inside the cone (a hard
## kick at the rim can overshoot it by 12 %). Equal to _free_aim whenever no recoil is ringing.
func _aim_free() -> Vector2:
	if _fa_rec == Vector2.ZERO:
		return _free_aim
	var lim := _free_aim_limits(clampf(_ads_blend, 0.0, 1.0)) * 1.12
	return Vector2(clampf(_free_aim.x + _fa_rec.x, -lim.x, lim.x), clampf(_free_aim.y + _fa_rec.y, -lim.y, lim.y))


## Camera basis rotated onto the aimed barrel: the free-aim offset at the hip, blending to the exact camera centre as the
## sights come up. Exactly the camera basis while deterministic_camera is on. The single source of truth for where a
## round goes: the REAL BODYCAM ADS sight picture, the HUD reticle / ADS dot, the weapon light's clearance ray and the
## projectiles are all derived from this one basis.
func _aim_basis() -> Basis:
	var b := camera.global_transform.basis
	if deterministic_camera:
		return b
	var fa := _aim_free()
	var off := fa * (1.0 - clampf(_ads_blend, 0.0, 1.0))
	if real_bodycam_mode:
		# Chest-cam ADS keeps its own +-3.9 deg free aim: rounds always follow the physical barrel (scope = lens centre)
		off = fa * (1.0 - (sniper_scope_alpha if current_weapon == 7 else 0.0))
	if off.length_squared() < 1e-10:
		return b
	b = Basis(Vector3.UP, off.x) * b
	b = Basis(b.x.normalized(), off.y) * b
	return b.orthonormalized()


## Height from the chest-mounted lens up to the shoulder / eye line hand throws leave from (0 in Classic Tactical)
func _rb_shoulder_lift() -> float:
	if not _rb_active():
		return 0.0
	return (1.05 - RB_CAM_CROUCH) if is_crouching else (1.56 - RB_CAM_STAND)


## Launch basis for projectiles (bow / crossbow / flamethrower / RPG). REAL BODYCAM sends them down the aimed barrel like
## the hitscan rounds; CLASSIC TACTICAL and deterministic runs keep the exact camera centre they always used.
func _projectile_basis() -> Basis:
	if real_bodycam_mode and not deterministic_camera:
		return _aim_basis()
	return camera.global_transform.basis


func _lean_dir_of(ev: InputEvent) -> int:
	var k := ev as InputEventKey
	if k:
		if k.physical_keycode == KEY_Z:
			return -1
		if k.physical_keycode == KEY_X:
			return 1
	if InputMap.has_action(&"lean_left") and ev.is_action(&"lean_left"):
		return -1
	if InputMap.has_action(&"lean_right") and ev.is_action(&"lean_right"):
		return 1
	return 0


func _lean_key_down(dir: int) -> bool:
	if dir < 0:
		return Input.is_physical_key_pressed(KEY_Z) or (InputMap.has_action(&"lean_left") and Input.is_action_pressed(&"lean_left"))
	return Input.is_physical_key_pressed(KEY_X) or (InputMap.has_action(&"lean_right") and Input.is_action_pressed(&"lean_right"))


func _on_lean_key(dir: int, pressed: bool) -> void:
	if pressed:
		if _lean_toggled == dir:
			# Tapping the latched side again stands back up; this press's release does nothing
			_lean_toggled = 0
			_lean_hold_dir = 0
			return
		_lean_toggled = 0 # pressing the opposite side cleanly hands over
		_lean_hold_dir = dir
		_lean_press_ms = Time.get_ticks_msec()
	elif _lean_hold_dir == dir:
		if Time.get_ticks_msec() - _lean_press_ms < LEAN_TAP_MS:
			_lean_toggled = dir
		_lean_hold_dir = 0


func clear_lean() -> void:
	_lean_hold_dir = 0
	_lean_toggled = 0


func _update_lean(delta: float) -> void:
	# A release swallowed by a menu / pause must never leave the peek stuck on
	if _lean_hold_dir != 0 and not _lean_key_down(_lean_hold_dir):
		_on_lean_key(_lean_hold_dir, false)
	if is_sprinting or grabbed_by != null or dead:
		clear_lean()
	var want := _lean_hold_dir if _lean_hold_dir != 0 else _lean_toggled
	_lean_target = float(want)
	# Critically-damped-ish spring (k 140, c 22): the shoulders roll out with weight and settle without a wobble
	var steps := clampi(int(ceil(delta / 0.006)), 1, 8)
	var h := delta / float(steps)
	for _i in range(steps):
		_lean_vel += (140.0 * (_lean_target - _lean_cur) - 22.0 * _lean_vel) * h
		_lean_cur += _lean_vel * h
	_lean_cur = clampf(_lean_cur, -1.08, 1.08)
	if absf(_lean_cur) < 0.0005 and _lean_target == 0.0 and absf(_lean_vel) < 0.001:
		_lean_cur = 0.0
		_lean_vel = 0.0
		_lean_clear = lerpf(_lean_clear, 1.0, 1.0 - exp(-delta * 6.0))
		return
	# One short wall probe from the head centre toward the lean side, only while leaning
	var side := signf(_lean_target) if _lean_target != 0.0 else signf(_lean_cur)
	var clear_tgt := 1.0
	var space := get_world_3d().direct_space_state
	if space:
		if _lean_query == null:
			_lean_query = PhysicsRayQueryParameters3D.new()
			_lean_query.collision_mask = 1
			_lean_query.exclude = [get_rid()]
		var from := global_transform * Vector3(0.0, _head_base_y, 0.0)
		_lean_query.from = from
		_lean_query.to = from + global_transform.basis.x.normalized() * side * (LEAN_DIST + LEAN_MARGIN)
		var hit := space.intersect_ray(_lean_query)
		if not hit.is_empty():
			clear_tgt = clampf((from.distance_to(hit["position"]) - LEAN_MARGIN) / LEAN_DIST, 0.0, 1.0)
	# Pull in instantly when a wall closes in, ease back out slowly
	_lean_clear = lerpf(_lean_clear, clear_tgt, 1.0 - exp(-delta * (30.0 if clear_tgt < _lean_clear else 6.0)))


## Length of the bore probe for the weapon in hand: TUCK_PROBE_MIN for a G17 / knife up to TUCK_PROBE_MAX for the
## M249 / RPG-7, and never shorter than the barrel itself plus the lead the tuck needs to start in time.
func _tuck_probe_len(w: Dictionary, melee: bool) -> float:
	if melee:
		return TUCK_PROBE_MIN
	var m_len := absf((w["muzzle"] as Vector3).z)
	return maxf(lerpf(TUCK_PROBE_MIN, TUCK_PROBE_MAX, clampf((m_len - 0.28) / 0.50, 0.0, 1.0)), m_len + 0.30)


## Offsets [position, euler] of the ready tuck at amount `u` (0..1) for a weapon resting at `pos0`, plus `retract`
## (0..1) straight back along the bore `bore_back` (camera space, unit). Long guns come to HIGH READY / port arms
## about the firing grip: the weapon rolls onto its side first (magazine inboard, so neither it nor the support elbow
## is ever turned into the wall), then the muzzle swings up while the grip settles low at the right of the chest.
## Handguns and melee tools come back to a COMPRESSED READY at the chest (drawn in, muzzle / blade tipped up).
## A muzzle-down low ready is not offered: under a chest lens it puts the whole weapon below the frame.
func _tuck_pose(u: float, retract: float, cls: int, pos0: Vector3, bore_back: Vector3) -> Array:
	if u <= 0.00001 and retract <= 0.00001:
		return [Vector3.ZERO, Vector3.ZERO]
	var ang := Vector3(1.53, 0.06, -1.45) # pitch up, yaw inboard, roll (rifles / shotguns)
	var seat := Vector3(0.150, -0.315, -0.235) # where the firing grip sits at full tuck (weapon_clearance space)
	var back := 0.20 # bore-axis retraction at retract = 1
	var roll_lead := 0.45 # share of the tuck over which the roll completes
	var rel := false # `seat` is an offset from the resting grip instead of a place
	match cls:
		0:
			ang = Vector3(1.22, 0.16, 0.30)
			seat = Vector3(-0.010, 0.010, 0.110)
			rel = true
			back = 0.15
			roll_lead = 1.0
		1:
			ang = Vector3(1.50, 0.08, -1.40)
			seat = Vector3(0.140, -0.290, -0.225)
			back = 0.18
		4:
			seat = Vector3(0.150, -0.320, -0.245)
			back = 0.18
		5:
			ang = Vector3(0.50, -0.10, -0.20)
			seat = Vector3(0.020, -0.045, 0.215)
			rel = true
			back = 0.0
			roll_lead = 1.0
	if current_weapon == 15:
		# Crossbow: no roll onto its side. Rolled and then stood on end, one limb of the prod points straight at the wall;
		# kept level, the prod stays parallel to the surface as the stock comes up
		ang.z = 0.0
	var e := u * u * (3.0 - 2.0 * u)
	var r_off := Vector3(ang.x * u, ang.y * e, ang.z * smoothstep(0.0, roll_lead, u))
	var p_off := (seat if rel else (seat - pos0)) * e
	if retract > 0.00001:
		p_off += bore_back * (back * retract)
	return [p_off, r_off]


## Outline of the weapon in hand for the tuck solver: support points of its own meshes (arms excluded) along 26
## directions, in weapon_pivot space. Built once per weapon / melee tool from a sparse vertex sample and cached.
func _tuck_hull(melee: bool) -> Array:
	var key: Variant = ("m_" + equipped_melee_id) if melee else current_weapon
	if _tuck_hull_cache.has(key):
		return _tuck_hull_cache[key]
	var out: Array = []
	var root_n: Node3D = (_melee_nodes.get(equipped_melee_id) as Node3D) if melee else (_weapon_rigs[current_weapon] if current_weapon < _weapon_rigs.size() else null)
	if root_n == null or not is_instance_valid(root_n) or not root_n.is_inside_tree():
		return out
	var metas: Array = []
	var total := 0
	for mn in root_n.find_children("*", "MeshInstance3D", true, false):
		var mi := mn as MeshInstance3D
		var par := mi.get_parent()
		# (primitive meshes are the loose cartridges / shells of the reload rigs: they sit inside the outline)
		if not (mi.mesh is ArrayMesh) or str(mi.name).to_lower().begins_with("arm") or (par != null and str(par.name).contains("Arm")):
			continue
		if not melee and (str(mi.name).begins_with("Tritium") or str(mi.name).begins_with("Melee") or (par != null and str(par.name).begins_with("Melee"))):
			continue
		var grp_hidden := false
		for hg in ["speed_loader", "feed_round"]:
			if _w_parts.has(hg) and ((_w_parts[hg] as Array).has(mi) or (_w_parts[hg] as Array).has(par)):
				grp_hidden = true
		if grp_hidden:
			continue
		for si in mi.mesh.get_surface_count():
			total += (mi.mesh as ArrayMesh).surface_get_array_len(si)
		metas.append(mi)
	if metas.is_empty():
		return out
	var dirs: Array[Vector3] = []
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				if dx != 0 or dy != 0 or dz != 0:
					dirs.append(Vector3(dx, dy, dz).normalized())
	var best: Array[float] = []
	var pts: Array[Vector3] = []
	for _d in dirs:
		best.append(-INF)
		pts.append(Vector3.ZERO)
	var stride := maxi(1, int(ceil(float(total) / 2600.0)))
	var inv := weapon_pivot.global_transform.affine_inverse()
	for mi: MeshInstance3D in metas:
		var xf := inv * mi.global_transform
		for si in mi.mesh.get_surface_count():
			var vs: PackedVector3Array = mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
			var i := 0
			while i < vs.size():
				var pv := xf * vs[i]
				for k in dirs.size():
					var d := pv.dot(dirs[k])
					if d > best[k]:
						best[k] = d
						pts[k] = pv
				i += stride
	for pv in pts:
		var dup := false
		for q: Vector3 in out:
			if q.distance_squared_to(pv) < 0.000036:
				dup = true
				break
		if not dup:
			out.append(pv)
	_tuck_hull_cache[key] = out
	return out


## Smallest distance (m) of the weapon's outline points in front of the probed surfaces for a candidate tuck
## (negative = buried). `planes` are [normal, offset] in weapon_clearance space, `pos0` / `rot0` the untucked pose.
func _tuck_clearance(u: float, retract: float, cls: int, pos0: Vector3, rot0: Vector3, bore_back: Vector3, tips: Array, planes: Array) -> float:
	var pose := _tuck_pose(u, retract, cls, pos0, bore_back)
	var b := Basis.from_euler(rot0 + (pose[1] as Vector3))
	var p0 := pos0 + (pose[0] as Vector3)
	var worst := 99.0
	for pl: Array in planes:
		var n: Vector3 = pl[0]
		# n . (p0 + b * tip) - d  ==  (b^T n) . tip + (n . p0 - d)
		var nb := n * b
		var base := n.dot(p0) - float(pl[1])
		for tip: Vector3 in tips:
			worst = minf(worst, nb.dot(tip) + base)
	return worst


## Close-quarters wall / obstacle tuck. Returns the [position, euler] offsets for weapon_pivot this frame; `pos0` /
## `rot0` is the pose the weapon would take without it.
## Two probes (grip -> down the bore, lens -> past the resting muzzle; _tuck_probe_len) find the surfaces in the
## barrel's way, then the ready tuck is solved from the real geometry: the least swing that keeps the whole outline of
## the weapon (_tuck_hull) TUCK_CLEAR_HARD in front of them. A spring leads it in (earlier the faster the surface
## closes) and that geometric minimum is a hard floor under the spring, so a weapon at the ready is never drawn
## inside a wall. A shot (TUCK_FIRE_SNAP) or the sights present the weapon straight forward at once, drawn back along
## the bore as far as that helps; reloads and inspections keep their choreography and are only drawn back.
func _update_wall_tuck(delta: float, w: Dictionary, pos0: Vector3, rot0: Vector3) -> Array:
	_tuck_fire_relief = maxf(0.0, _tuck_fire_relief - delta)
	var melee := bool(w.get("is_melee", false)) or _quick_melee_active
	var cls := 5 if melee else _weapon_weight_class(current_weapon)
	var ads := clampf(_ads_blend, 0.0, 1.0)
	var busy := is_reloading or _inspect_t >= 0.0 or (current_weapon == 4 and (_bow_drawing or _bow_nock_timer > 0.0))
	var forward := _tuck_fire_relief > 0.0 or ads > 0.35 or busy
	var active := grabbed_by == null and not dead and _melee_timer <= 0.0 and not _grenade_hides_weapon(_grenade_throw_timer) and sniper_scope_alpha < 0.5
	var need_soft := 0.0
	var need_hard := 0.0
	var need_retract := 0.0
	var b0 := Basis.from_euler(rot0)
	var bore_back := Vector3.BACK if busy else (b0 * Vector3.BACK)
	var space := get_world_3d().direct_space_state if active else null
	if space:
		if _wall_query == null:
			_wall_query = PhysicsRayQueryParameters3D.new()
			_wall_query.collision_mask = 1
			_wall_query.exclude = [get_rid()]
		var xf := camera.global_transform * weapon_clearance.transform
		var tip0 := Vector3.ZERO
		var have_tip := false
		if melee:
			var root_n := _melee_nodes.get(equipped_melee_id) as Node3D
			if root_n != null and is_instance_valid(root_n) and root_n.is_inside_tree():
				var info := _compute_melee_tip_info(equipped_melee_id)
				tip0 = (weapon_pivot.global_transform.affine_inverse() * root_n.global_transform) * (info["tip"] as Vector3)
				have_tip = true
		else:
			tip0 = w["muzzle"]
			if current_weapon == 16:
				tip0 += Vector3(0.0, 0.0, -0.035) # igniter prong ahead of the nozzle
			have_tip = true
		var planes: Array = []
		if have_tip:
			var lens := camera.global_position
			var grip_w := xf * pos0
			var tip_w := xf * (pos0 + b0 * tip0)
			var probe := _tuck_probe_len(w, melee)
			var inv := xf.affine_inverse()
			for ri in range(2):
				var from := grip_w if ri == 0 else lens
				var dirv := (tip_w - from).normalized()
				_wall_query.from = from
				_wall_query.to = from + dirv * (probe if ri == 0 else (from.distance_to(tip_w) + 0.30))
				var hit := space.intersect_ray(_wall_query)
				if not hit.is_empty():
					var n_l := (inv.basis * (hit["normal"] as Vector3)).normalized()
					planes.append([n_l, n_l.dot(inv * (hit["position"] as Vector3)), hit["normal"]])
		if not planes.is_empty():
			# The muzzle / blade tip plus the weapon's own outline (a magazine or stock must not swing into the wall either)
			var tips: Array = [tip0]
			tips.append_array(_tuck_hull(melee))
			var iters := 6 if OS.has_feature("web") else 9
			var c0 := _tuck_clearance(0.0, 0.0, cls, pos0, rot0, bore_back, tips, planes)
			# Lead: start earlier the faster the surface closes (walking / sprinting into it, or swinging the muzzle at it)
			var closing := maxf(0.0, -(velocity.dot(planes[0][2] as Vector3))) + absf(yaw_vel) * 0.25
			var c_soft := TUCK_CLEAR_HARD + clampf(0.085 + 0.05 * closing, 0.085, 0.30)
			if forward:
				if cls != 5 and c0 < TUCK_CLEAR_HARD:
					# Presented forward: how far straight back along the bore keeps the muzzle out of the surface
					var rl := 0.0
					var rh := 1.0
					for _it in range(iters):
						var rm := (rl + rh) * 0.5
						if _tuck_clearance(0.0, rm, cls, pos0, rot0, bore_back, tips, planes) >= TUCK_CLEAR_HARD:
							rh = rm
						else:
							rl = rm
					need_retract = rh * lerpf(1.0, 0.4, ads)
			elif c0 < c_soft:
				var c1 := _tuck_clearance(1.0, 0.0, cls, pos0, rot0, bore_back, tips, planes)
				var marg := [TUCK_CLEAR_HARD, c_soft]
				for mi in range(2):
					var m: float = marg[mi]
					var need := 0.0
					if c0 < m:
						if c1 < m:
							need = 1.0
						else:
							var lo := 0.0
							var hi := 1.0
							for _it in range(iters):
								var mid := (lo + hi) * 0.5
								if _tuck_clearance(mid, 0.0, cls, pos0, rot0, bore_back, tips, planes) >= m:
									hi = mid
								else:
									lo = mid
							need = hi
					if mi == 0:
						need_hard = need
					else:
						need_soft = need
	var tgt := 0.0 if forward else need_soft
	var floor_u := 0.0 if forward else need_hard
	# Comes up with weight, eases back out; a shot or the sights snap it forward at once
	var k_u := 2200.0 if forward else (420.0 if tgt > _wall_tuck else 130.0)
	var c_u := 2.0 * (0.80 if forward else 0.94) * sqrt(k_u)
	var steps := clampi(int(ceil(delta / 0.004)), 1, 12)
	var h := delta / float(steps)
	for _i in range(steps):
		_wall_tuck_v += (k_u * (tgt - _wall_tuck) - c_u * _wall_tuck_v) * h
		_wall_tuck += _wall_tuck_v * h
		_tuck_retract_v += (1100.0 * (need_retract - _tuck_retract) - 58.0 * _tuck_retract_v) * h
		_tuck_retract += _tuck_retract_v * h
	if _wall_tuck < floor_u:
		_wall_tuck = floor_u
		_wall_tuck_v = maxf(_wall_tuck_v, 0.0)
	_wall_tuck = clampf(_wall_tuck, 0.0, 1.0)
	_tuck_retract = clampf(_tuck_retract, 0.0, 1.0)
	if _wall_tuck < 0.0005 and tgt <= 0.0 and absf(_wall_tuck_v) < 0.01:
		_wall_tuck = 0.0
		_wall_tuck_v = 0.0
	if _tuck_retract < 0.0005 and need_retract <= 0.0 and absf(_tuck_retract_v) < 0.01:
		_tuck_retract = 0.0
		_tuck_retract_v = 0.0
	var pose := _tuck_pose(_wall_tuck, _tuck_retract, cls, pos0, bore_back)
	_tuck_p = pose[0]
	_tuck_r = pose[1]
	return pose


## High ready turns a long gun onto its side and stands it on end. Left rigid on the weapon, the support sleeve would
## swing straight at the lens, so both palms stay closed on the handguard / grip while the forearms are steered in
## camera space (elbows down and outboard), eased in with the tuck. Handguns, the bow and melee tools keep their arms.
const DL_TUCK := Vector3(-0.46, -0.84, 0.28)
const DR_TUCK := Vector3(0.16, -0.95, 0.26)
const TUCK_HAND_SLIDE := 0.20
var _tuck_arms_live: bool = false


func _tuck_steer_arms() -> void:
	var cls := _weapon_weight_class(current_weapon)
	var can := _wall_tuck > 0.003 and cls != 0 and cls != 5 and current_weapon != 4 and not is_reloading and _inspect_t < 0.0 \
			and not _quick_melee_active and _hunting_bolt_timer <= 0.0 and shotgun_pump_timer <= 0.0 and not is_grenade_throwing()
	if not can:
		if _tuck_arms_live:
			_tuck_arms_live = false
			if not is_reloading and _inspect_t < 0.0 and not _quick_melee_active and _hunting_bolt_timer <= 0.0 and shotgun_pump_timer <= 0.0:
				_pose_part("arm_left", Vector3.ZERO)
				_pose_part("arm_right", Vector3.ZERO)
		return
	_tuck_arms_live = true
	var gb := _mw_gun_basis()
	var k := smoothstep(0.04, 0.50, _wall_tuck)
	# As the weapon stands on end the support hand slides back from the handguard to the magazine well / receiver,
	# so it rides low beside the firing hand instead of across the middle of the view
	var slide := TUCK_HAND_SLIDE * smoothstep(0.42, 0.95, _wall_tuck)
	for grp: String in ["arm_left", "arm_right"]:
		if not _w_parts.has(grp) or (_w_parts[grp] as Array).is_empty():
			continue
		var a := _mw_arm(grp)
		var rest_c: Vector3 = (gb * (a[2] as Vector3)).normalized()
		var d := rest_c.slerp((DL_TUCK if grp == "arm_left" else DR_TUCK).normalized(), k)
		var grip: Vector3 = a[5]
		if grp == "arm_left" and slide > 0.0:
			grip.z = minf(grip.z + slide, maxf(grip.z, -0.115))
		_mw_hand_set(grp, grip, d, 0.0, a[3])


func _start_equip_spring(idx: int) -> void:
	# Draw from the holster / sling: the rig starts low and canted and a weight-tuned spring brings it up
	var cls := _weapon_weight_class(idx)
	var w_omega := 15.0
	var zeta := 0.70
	match cls:
		0:
			_equip_p = Vector3(0.020, -0.150, 0.040)
			_equip_r = Vector3(-0.72, 0.12, 0.28)
			w_omega = 17.0
			zeta = 0.72
		1:
			_equip_p = Vector3(0.040, -0.190, 0.050)
			_equip_r = Vector3(-0.85, 0.28, 0.40)
			w_omega = 14.0
			zeta = 0.70
		3:
			_equip_p = Vector3(0.055, -0.230, 0.070)
			_equip_r = Vector3(-0.98, 0.36, 0.48)
			w_omega = 11.5
			zeta = 0.66
		4:
			_equip_p = Vector3(0.080, -0.300, 0.085)
			_equip_r = Vector3(-1.05, 0.46, 0.56)
			w_omega = 8.6
			zeta = 0.60
		5:
			_equip_p = Vector3(0.060, -0.180, 0.020)
			_equip_r = Vector3(-0.60, -0.32, 0.42)
			w_omega = 15.5
			zeta = 0.68
		_:
			_equip_p = Vector3(0.050, -0.210, 0.060)
			_equip_r = Vector3(-0.92, 0.32, 0.44)
			w_omega = 12.5
			zeta = 0.68
	_equip_v = Vector3.ZERO
	_equip_rv = Vector3.ZERO
	_equip_k = w_omega * w_omega
	_equip_c = 2.0 * zeta * w_omega
	if cls == 4:
		# Heavy kit heaves the shoulder down as it comes up
		_cam_spring_rot_vel.x -= 0.32
		_cam_spring_vel.y -= 0.18


func _fire_recoil_spring(w: Dictionary, rec_mult: float) -> void:
	var prof: Vector3 = RECOIL_SPRING[current_weapon] if current_weapon < RECOIL_SPRING.size() else Vector3(440.0, 420.0, 0.48)
	_rec_k = prof
	var wp := sqrt(prof.x)
	var wr := sqrt(prof.y)
	var ads := clampf(_ads_blend, 0.0, 1.0)
	var kick := float(w["recoil_kick"]) * rec_mult
	var climb := float(w["recoil_pitch"]) * rec_mult * lerpf(1.0, 0.58, ads)
	# Impulse velocities sized so the first peak lands near the target displacement for each spring's natural frequency
	var back := kick * 0.72 * lerpf(1.0, 0.85, ads)
	_rec_pos_v += Vector3(randf_range(-0.0045, 0.0045) * rec_mult, back * 0.26, back) * wp * 1.7
	var pk := climb * 1.45
	_rec_rot_v += Vector3(pk, randf_range(-0.36, 0.36) * pk, randf_range(-0.65, 0.65) * pk) * wr * 1.7
	if _weapon_weight_class(current_weapon) == 4:
		# Heavy weapons drive back into the shoulder: a slower torso shove on the chest-cam
		_cam_spring_rot_vel.x += climb * 2.2
		_cam_spring_vel.z += kick * 1.6


# =====================================================================================================================
# Weapon inspection (H). Every firearm and melee tool has its own 3.0-3.8 s clip on the reload keyframe engine: the
# weapon's pose, its moving parts (press check, cylinder, bolt, feed cover, break action, warhead...) and both hands,
# with handling Foley on the beats. Firing, aiming, sprinting, reloading, a melee swing, a grenade or a weapon switch cut
# it at once (the parts and hands go straight back to rest; the pose eases out through the viewmodel filter).
# =====================================================================================================================
const INSPECT_SFX_DB := -10.0 # handling noise: well under a reload's -3 dB
const GARAND_OP_HANDLE := Vector3(0.024, 0.001, -0.093) # op-rod handle hook on the right of the receiver (rest space)
var _inspect_env: float = 0.0 # 0..1 eased "looking it over" amount (drives the chest-lens look-down)
var _insp_spin_n: Node3D = null # melee tool turned in the fingers / hands by the clip's "spin" track
var _insp_spin_base: Transform3D = Transform3D.IDENTITY
var _insp_spin_axis: Vector3 = Vector3.UP
var _insp_spin_pt: Vector3 = Vector3.ZERO


func start_weapon_inspect() -> bool:
	if dead or not input_enabled or deterministic_camera or _inspect_t >= 0.0:
		return false
	if is_reloading or is_ads or is_sprinting or _melee_timer > 0.0 or _quick_melee_active or is_grenade_throwing() or grabbed_by != null:
		return false
	if _bow_drawing or _bow_nock_timer > 0.0 or _bow_release_timer > 0.0 or _melee_blocking or _melee_charging or _burst_remaining > 0:
		return false
	if _hunting_bolt_timer > 0.0 or shotgun_pump_timer > 0.0:
		return false
	if current_weapon == 3 and (equipped_melee_id == "" or not _melee_nodes.has(equipped_melee_id)):
		return false
	var c := _inspect_clip_get()
	if c.is_empty():
		return false
	_inspect_clip = c
	_inspect_dur = float(c["dur"])
	_inspect_t = 0.0
	_inspect_flags = 0
	_insp_spin_n = null
	if c.has("spin") and current_weapon == 3 and MELEE_GRIP_FLIP.has(equipped_melee_id):
		# The tool turns about its own grip shaft (the line MELEE_GRIP_FLIP measured), so the handle never leaves the palm
		var root_n := _melee_nodes.get(equipped_melee_id) as Node3D
		if root_n != null and is_instance_valid(root_n) and root_n.get_child_count() > 0 and root_n.get_child(0) is Node3D:
			var fl: Array = MELEE_GRIP_FLIP[equipped_melee_id]
			_insp_spin_n = root_n.get_child(0) as Node3D
			_insp_spin_base = _insp_spin_n.transform
			_insp_spin_axis = (fl[1] as Vector3).normalized()
			_insp_spin_pt = fl[0]
	_play_reload_sfx(_sfx_cod.get("cloth") as AudioStream, 1.0, INSPECT_SFX_DB)
	return true


func cancel_weapon_inspect() -> void:
	_inspect_t = -1.0
	if _insp_spin_n != null:
		if is_instance_valid(_insp_spin_n):
			_insp_spin_n.transform = _insp_spin_base
		_insp_spin_n = null
	if _inspect_live:
		_inspect_live = false
		if not is_reloading:
			_reset_weapon_parts()


func is_inspecting() -> bool:
	return _inspect_t >= 0.0


func _update_inspect(delta: float) -> void:
	if _inspect_t >= 0.0:
		var stop := is_reloading or is_ads or is_sprinting or _melee_timer > 0.0 or _quick_melee_active or is_grenade_throwing() or _melee_blocking or _melee_charging or grabbed_by != null or dead
		stop = stop or (input_enabled and (Input.is_action_pressed("fire") or Input.is_action_pressed("aim")))
		if stop:
			cancel_weapon_inspect()
		else:
			_inspect_t += delta
			if _inspect_t >= _inspect_dur:
				cancel_weapon_inspect()
	if _inspect_t < 0.0:
		_insp_p = Vector3.ZERO
		_insp_r = Vector3.ZERO
		_inspect_glint = move_toward(_inspect_glint, 0.0, delta * 5.0)
		_inspect_env = move_toward(_inspect_env, 0.0, delta * 4.0)
		return
	var t := _inspect_t
	var c := _inspect_clip
	var body := _mw_body(c, t)
	# A living hold: the weapon is never frozen while it is being looked over
	var cant := clampf((body[1] as Vector3).length() / 0.5, 0.0, 1.0)
	var drift := sin(t * 3.1) * 0.0045 + sin(t * 5.3 + 0.7) * 0.0022
	_insp_p = (body[0] as Vector3) + Vector3(drift, drift * 0.6, 0.0) * cant
	_insp_r = (body[1] as Vector3) + Vector3(drift * 1.6, drift * 1.1, drift * 2.2) * cant
	_inspect_glint = clampf(float(_kf(c["glint"], t)), 0.0, 1.0) if c.has("glint") else 0.0
	_inspect_env = move_toward(_inspect_env, 1.0 if t < _inspect_dur - 0.55 else 0.0, delta * 3.2)
	var evs: Array = c.get("ev", [])
	for i in range(mini(evs.size(), 30)):
		var ev: Array = evs[i]
		if t >= float(ev[0]) and (_inspect_flags & (1 << i)) == 0:
			_inspect_flags |= 1 << i
			_inspect_snd(str(ev[1]), float(ev[2]) if ev.size() > 2 else 1.0, float(ev[3]) if ev.size() > 3 else 0.0)


## Parts and hands of the running inspection. Called after the idle weapon mechanics have posed the parts for this
## frame, so the clip only overrides the parts it names.
func _inspect_pose_parts() -> void:
	if _inspect_t < 0.0:
		return
	var c := _inspect_clip
	var t := _inspect_t
	if c.has("parts") or c.has("arm_left") or c.has("arm_right"):
		_mw_pose(c, t)
		_inspect_live = true
	if _insp_spin_n != null and is_instance_valid(_insp_spin_n) and c.has("spin"):
		var sb := Basis(_insp_spin_axis, float(_kf(c["spin"], t)))
		_insp_spin_n.transform = Transform3D(sb, _insp_spin_pt - sb * _insp_spin_pt) * _insp_spin_base
	var parts: Dictionary = c.get("parts", {})
	match int(c.get("fx", -1)):
		0:
			# G17: a slide-mounted optic rides the press check
			if parts.has("slide"):
				_pose_optic_hood(_kf(parts["slide"]["p"], t))
		6:
			# .44: thumb the swung-out cylinder round; it lands back on a chamber
			var spin: float = TAU * (4.0 / 6.0) * smoothstep(float(c["spin0"]), float(c["spin1"]), t)
			_pose_part("cylinder", Vector3.ZERO, Vector3(0.0, 0.0, _revolver_cyl_angle + spin))
			_inspect_live = true
		2:
			# M870: the forend, action bars, bolt and the hand on it all move as one
			var pump: Vector3 = _kf(c["pump"], t)
			for grp: String in ["pump", "arm_left", "slide", "charge"]:
				_pose_part(grp, pump)
			_inspect_live = true
		10:
			if parts.has("top_cover"):
				_pose_optic_hood(Vector3.ZERO, _kf(parts["top_cover"]["r"], t), Vector3(0.0, 0.0371, -0.3087))
		11:
			# Sawed-off: barrels, shells, the support hand and any optic hinge together
			var hinge := Vector3(-float(_kf(c["hinge"], t)), 0.0, 0.0)
			var hp := Vector3(0.0, 0.004, -0.032)
			_pose_part("barrel", Vector3.ZERO, hinge, hp)
			_pose_part("mag", Vector3.ZERO, hinge, hp)
			_pose_part("arm_left", Vector3.ZERO, hinge, hp)
			_pose_optic_hood(Vector3.ZERO, hinge, hp)
			_inspect_live = true


func _inspect_snd(key: String, pitch: float, cam: float) -> void:
	var st: AudioStream = null
	match key:
		"mag_in": st = _sfx_mag_in
		"mag_out": st = _sfx_mag_out
		"shell_in": st = _sfx_shell_in
		"bolt": st = _sfx_bolt
		"click": st = _sfx_flashlight_click
		"pin": st = _sfx_grenade_pin
		"swing": st = _sfx_melee_swing
		_: st = _sfx_cod.get(key) as AudioStream
	_play_reload_sfx(st, pitch, INSPECT_SFX_DB + (4.0 if key == "click" else (-2.0 if key == "swing" else 0.0)))
	if cam != 0.0 and not deterministic_camera:
		_rl_cam(cam, -cam * 0.4, cam * 0.5)


func _inspect_clip_get() -> Dictionary:
	var cw := current_weapon
	var loaded := ammo_in_mag[cw] > 0 and weapon_chambered[cw]
	var key := ("insp_m_" + equipped_melee_id) if cw == 3 else ("insp_%d%s" % [cw, "" if loaded else "_e"])
	if _mw_clips.has(key):
		return _mw_clips[key]
	var c := {}
	match _weapon_weight_class(cw):
		5:
			c = _insp_clip_melee()
		0:
			c = _insp_clip_g17(loaded) if cw == 0 else _insp_clip_magnum()
		3, 4:
			c = _insp_clip_heavy(cw, loaded)
		_:
			c = _insp_clip_bow() if cw == 4 else _insp_clip_rifle(cw, loaded)
	_mw_clips[key] = c
	return c


## Body tracks shared by the inspections: settle into pose A (first look), hold it alive, roll over to pose B (second
## look), hold, then come back to the ready with a weighted overshoot. Heavy weapons ease instead of snapping.
func _insp_body(dur: float, pa: Vector3, ra: Vector3, pb: Vector3, rb: Vector3, heavy: bool) -> Dictionary:
	var Z := Vector3.ZERO
	var e_in := EZ_IO if heavy else EZ_SPR
	var sag_p := Vector3(0.0, -0.018, 0.006) if heavy else Vector3(0.002, -0.010, 0.004)
	var sag_r := Vector3(-0.07, 0.0, 0.03) if heavy else Vector3(-0.045, 0.0, 0.02)
	var t_a := dur * (0.22 if heavy else 0.19)
	return {
		"dur": dur,
		"gp": [[0.0, Z], [dur * 0.045, Vector3(-0.004, -0.012, 0.006), EZ_OUT], [t_a, pa, e_in], [dur * 0.30, pa + Vector3(0.004, 0.005, -0.002)],
			[dur * 0.41, pa + Vector3(-0.003, -0.003, 0.002)], [dur * 0.575, pb, EZ_IO], [dur * 0.67, pb + Vector3(0.003, -0.004, 0.0)],
			[dur * 0.765, pb + Vector3(-0.002, 0.003, 0.0)], [dur * 0.905, sag_p, EZ_IO if heavy else EZ_OUT], [dur, Z]],
		"gr": [[0.0, Z], [dur * 0.045, Vector3(-0.04, 0.0, 0.03), EZ_OUT], [t_a, ra, e_in], [dur * 0.30, ra + Vector3(0.03, -0.02, 0.03)],
			[dur * 0.41, ra + Vector3(-0.02, 0.02, -0.03)], [dur * 0.575, rb, EZ_IO], [dur * 0.67, rb + Vector3(0.02, 0.02, 0.03)],
			[dur * 0.765, rb + Vector3(-0.02, -0.01, -0.02)], [dur * 0.905, sag_r, EZ_IO if heavy else EZ_OUT], [dur, Z]],
	}


## Adds the "work the action, then tug the magazine" hand choreography to an inspection clip.
## spec: hand ("arm_left" / "arm_right"), pt (grip point on the handle, rest space), grp (part the palm rides, "" = none),
## moves ([[group, delta pos, delta rot, pivot], ...] while the action is held open), n / d (palm normal in weapon space,
## forearm direction in camera space), snd ([open key, pitch, close key, pitch]), mag / mag_dir (floorplate point and
## the direction the magazine leaves along; omit for weapons without a box magazine).
func _insp_add_action(c: Dictionary, spec: Dictionary) -> void:
	var Z := Vector3.ZERO
	var D: float = c["dur"]
	var hand := str(spec.get("hand", "arm_left"))
	var rest: Vector3 = _mw_arm(hand)[5]
	var pt: Vector3 = spec["pt"]
	var n_a: Vector3 = spec.get("n", N_DOWN)
	var d_a: Vector3 = spec.get("d", DL_SIDE)
	var grp := str(spec.get("grp", ""))
	var t_r0 := D * 0.205
	var t_r1 := D * 0.268
	var t_p1 := D * 0.312
	var t_h := D * 0.372
	var t_rel := D * 0.390
	var t_off := D * 0.455
	var has_mag: bool = spec.has("mag") and hand == "arm_left"
	var mag: Vector3 = spec.get("mag", Z)
	var t_m0 := D * 0.585
	var t_t1 := D * 0.640
	var t_t2 := D * 0.705
	var t_m1 := D * 0.750
	var t_home := D * (0.885 if has_mag else 0.60)
	var pk := [[0.0, rest], [t_r0, rest], [t_r1 - D * 0.02, pt + (spec.get("approach", Vector3(-0.02, 0.02, 0.02)) as Vector3), EZ_OUT], [t_r1, pt, EZ_IO],
		[t_rel, pt], [t_off, pt + (spec.get("leave", Vector3(-0.025, 0.02, 0.03)) as Vector3), EZ_OUT]]
	var dk := [[0.0, Z], [t_r0, Z], [t_r1, d_a, EZ_OUT], [t_off, d_a]]
	var nk := [[0.0, Z], [t_r0, Z], [t_r1, n_a, EZ_OUT], [t_off, n_a]]
	if has_mag:
		pk.append_array([[t_m0, mag + Vector3(-0.010, -0.038, 0.022), EZ_IO], [t_t1, mag, EZ_IN], [t_t1 + D * 0.028, mag + Vector3(0.0, -0.014, 0.0), EZ_OUT],
			[t_t2, mag, EZ_IN], [t_m1, mag + Vector3(-0.012, -0.038, 0.022), EZ_OUT], [t_home, rest, EZ_IO], [D, rest]])
		dk.append_array([[t_m0, DL_MAG], [t_m1, DL_MAG], [t_home, Z], [D, Z]])
		nk.append_array([[t_m0, N_UP], [t_m1, N_UP], [t_home, Z], [D, Z]])
	else:
		pk.append_array([[t_home, rest, EZ_IO], [D, rest]])
		dk.append_array([[t_home, Z], [D, Z]])
		nk.append_array([[t_home, Z], [D, Z]])
	var hs := {"p": pk, "d": dk, "n": nk}
	if grp != "":
		hs["att"] = [[grp, pt, [[0.0, 0.0], [t_r1 - D * 0.004, 0.0], [t_r1, 1.0], [t_rel + D * 0.004, 1.0], [t_rel + D * 0.03, 0.0]]]]
	c[hand] = hs
	if not c.has("parts"):
		c["parts"] = {}
	for mv: Array in spec.get("moves", []):
		var ps := {"p": [[0.0, Z], [t_r1 + D * 0.01, Z], [t_p1, mv[1], EZ_OUT], [t_h, mv[1]], [t_rel, Z, EZ_IN]]}
		if mv.size() > 2 and (mv[2] as Vector3) != Z:
			ps["r"] = [[0.0, Z], [t_r1 + D * 0.004, Z], [t_p1 - D * 0.012, mv[2], EZ_OUT], [t_h + D * 0.006, mv[2]], [t_rel + D * 0.012, Z, EZ_IN]]
			ps["piv"] = mv[3] if mv.size() > 3 else Z
		c["parts"][str(mv[0])] = ps
	if has_mag:
		var md: Vector3 = (spec.get("mag_dir", Vector3.DOWN) as Vector3).normalized()
		c["parts"]["mag"] = {"p": [[0.0, Z], [t_t1 + D * 0.006, Z], [t_t1 + D * 0.03, md * 0.006, EZ_OUT], [t_t2, md * 0.005], [t_t2 + D * 0.012, Z, EZ_IN]], "piv": spec.get("mag_piv", Z)}
	var snd: Array = spec.get("snd", ["bolt_open", 1.2, "bolt_close", 1.2])
	var evs: Array = c.get("ev", [])
	evs.append_array([[t_r1 + D * 0.012, snd[0], snd[1], 0.5], [t_rel, snd[2], snd[3], -0.7]])
	if has_mag:
		evs.append_array([[t_t1, "mag_out", 1.25, 0.4], [t_t2 + D * 0.012, "mag_in", 1.2, -0.5]])
	evs.append([t_home - 0.2, "cloth", 1.1])
	c["ev"] = evs
	var imps: Array = c.get("imp", [])
	imps.append_array([[t_r1 + D * 0.012, 0.22, 1, Z, Vector3(0.0, 0.02, -0.03)], [t_rel, 0.26, 0, Vector3(0.0, 0.004, -0.006), Vector3(0.03, 0.0, 0.03)]])
	if has_mag:
		imps.append_array([[t_t1, 0.20, 0, Vector3(0.0, -0.006, 0.0), Vector3(-0.02, 0.0, 0.0)], [t_t2 + D * 0.012, 0.24, 0, Vector3(0.0, 0.010, -0.004), Vector3(0.035, 0.0, 0.02)]])
	c["imp"] = imps


# ------------------------------------------------------------------------------- rifles / SMGs / bolt guns / crossbow
func _insp_clip_rifle(cw: int, loaded: bool) -> Dictionary:
	# A: canted 45 degrees across the chest, ejection port / bolt / optic up to the lens, with a brass check on the
	#    charging handle. B: rolled a little the other way, muzzle up, magazine well and floorplate: a tug to prove the seat.
	var Z := Vector3.ZERO
	var c := _insp_body(3.5, Vector3(-0.050, 0.070, 0.040), Vector3(0.16, 0.44, 0.82), Vector3(-0.040, 0.085, 0.030), Vector3(0.40, 0.20, -0.34), false)
	c["fx"] = cw
	match cw:
		1:
			var mv := [["charge", Vector3(0.0, 0.0, 0.034)], ["charge_latch", Vector3(0.0, 0.0, 0.034)]]
			if loaded:
				mv.append(["slide", Vector3(0.0, 0.0, 0.030)])
			_insp_add_action(c, {"pt": Vector3(0.0, 0.010, 0.036), "grp": "charge", "moves": mv, "n": Vector3(0.55, -0.45, -0.70), "d": DL_SIDE,
				"approach": Vector3(-0.03, 0.02, 0.03), "leave": Vector3(-0.03, 0.01, 0.04), "snd": ["bolt_open", 1.30, "ar_catch", 1.18],
				"mag": Vector3(0.0, -0.236, -0.152), "mag_dir": EJECT_AR, "mag_piv": PIVOT_AR_MAG})
		5:
			_insp_add_action(c, {"pt": Vector3(-0.0433, 0.0063, -0.2682), "grp": "charge", "moves": ([["charge", Vector3(0.0, 0.0, 0.030)]] if loaded else []),
				"n": Vector3(0.6, -0.7, 0.2), "d": Vector3(-0.50, -0.76, 0.42), "approach": Vector3(-0.02, 0.03, 0.0), "leave": Vector3(-0.03, 0.03, 0.02),
				"snd": ["bolt_open", 1.40, "bolt_close", 1.34], "mag": Vector3(0.0, -0.244, -0.212), "mag_dir": Vector3(-0.02, -0.94, -0.33)})
		8:
			_insp_add_action(c, {"pt": Vector3(0.0390, 0.0374, -0.2558), "grp": "bolt", "moves": [["bolt", Vector3(0.0, 0.0, 0.034)]],
				"n": Vector3(-0.6, -0.8, 0.0), "d": DL_HIGH, "approach": Vector3(0.0, 0.03, -0.01), "leave": Vector3(-0.01, 0.03, 0.03),
				"snd": ["bolt_open", 1.06, "bolt_close", 1.02], "mag": Vector3(0.0, -0.172, -0.262), "mag_dir": Vector3(0.0, -0.97, -0.24)})
		12:
			_insp_add_action(c, {"pt": Vector3(0.0, 0.040, -0.070), "n": N_DOWN, "d": DL_HIGH, "approach": Vector3(-0.01, 0.03, -0.01),
				"leave": Vector3(-0.02, 0.03, 0.02), "snd": ["click", 0.9, "click", 0.8], "mag": Vector3(0.001, -0.157, 0.077), "mag_dir": Vector3(0.0, -0.95, 0.30),
				"mag_piv": Vector3(0.0, -0.05, 0.06)})
		13:
			# Press check: the op-rod is drawn back far enough to see brass on the bolt face (an empty rifle is already
			# locked open, so the hand only rests on the handle)
			_insp_add_action(c, {"pt": GARAND_OP_HANDLE, "grp": "op_rod",
				"moves": ([["op_rod", Vector3(0.0, 0.0, 0.032)]] if loaded else []),
				"n": Vector3(-0.6, -0.8, 0.0), "d": DL_HIGH, "approach": Vector3(0.0, 0.03, -0.01), "leave": Vector3(-0.01, 0.03, 0.03),
				"snd": ["bolt_open", 1.0, "bolt_close", 1.0]})
		14:
			_insp_add_action(c, {"hand": "arm_right", "pt": Vector3(0.0272, -0.0561, -0.0033), "grp": "bolt",
				"moves": [["bolt", Vector3(0.0, 0.0, 0.024), Vector3(0.0, 0.0, 0.85)]], "n": Vector3(-1.0, 0.3, 0.0), "d": DR_SIDE,
				"approach": Vector3(0.02, 0.01, 0.01), "leave": Vector3(0.01, 0.03, 0.03), "snd": ["bolt_open", 1.12, "bolt_close", 1.10]})
			c["arm_left"] = {"d": [[0.0, Z], [c["dur"] * 0.19, DL_HOLD], [c["dur"] * 0.78, DL_HOLD], [c["dur"], Z]]}
		7:
			_insp_add_action(c, {"hand": "arm_right", "pt": Vector3(0.0366, 0.0248, -0.0520), "grp": "bolt",
				"moves": [["bolt", Vector3(0.0, 0.0, 0.026), Vector3(0.0, 0.0, 0.85)]], "n": Vector3(-1.0, 0.3, 0.0), "d": DR_SIDE,
				"approach": Vector3(0.02, 0.01, 0.01), "leave": Vector3(0.01, 0.03, 0.03), "snd": ["bolt_open", 1.08, "bolt_close", 1.06]})
			c["arm_left"] = {"d": [[0.0, Z], [c["dur"] * 0.19, DL_HOLD], [c["dur"] * 0.78, DL_HOLD], [c["dur"], Z]]}
		_:
			# Crossbow and anything without a worked action: the two looks only, support forearm kept low
			c["arm_left"] = {"d": [[0.0, Z], [c["dur"] * 0.19, DL_HOLD], [c["dur"] * 0.78, DL_HOLD], [c["dur"], Z]]}
			c["ev"] = [[c["dur"] * 0.56, "cloth", 1.15]]
	return c


func _insp_clip_bow() -> Dictionary:
	# Riser turned to the lens (cams, limb bolts), then the string side; the bow rig keeps both hands on
	var c := _insp_body(3.0, Vector3(-0.060, 0.030, 0.060), Vector3(0.10, 0.34, 0.42), Vector3(-0.040, 0.040, 0.050), Vector3(0.22, -0.16, -0.34), false)
	c["ev"] = [[c["dur"] * 0.56, "cloth", 1.2]]
	return c


# ------------------------------------------------------------------------------------------------------------ handguns
func _insp_clip_g17(loaded: bool) -> Dictionary:
	# A: one-handed, wrist rolled out: slide markings and the three tritium vials. B: rolled inward, ejection port up,
	#    the support hand pinches the rear serrations for a press check (brass in the chamber), then back to the ready.
	var Z := Vector3.ZERO
	var RL: Vector3 = _mw_arm("arm_left")[5]
	# press check pinch on the LEFT flank of the rear serrations (palm toward the slide from the left), so the support
	# glove sits beside / below the slide and never over the top the lens is looking at
	var SLP := Vector3(-0.012, 0.040, -0.098)
	# B: held low and out in front of the chest (a chest lens only sees the slide top and port when the pistol sits below
	# it), ~31 degrees of inward roll. The gun hand is one rigid glove + sleeve with the frame, so a harder roll (or
	# pulling the pistol in to the chest) swung the right forearm flat across the frame
	var c := _insp_body(3.2, Vector3(-0.030, 0.075, 0.055), Vector3(0.20, 0.40, -0.80), Vector3(-0.030, 0.030, -0.040), Vector3(0.18, 0.20, 0.55), false)
	c["fx"] = 0
	var off := RL + Vector3(-0.030, -0.150, 0.060)
	var hov := SLP + Vector3(-0.030, 0.008, 0.016)
	# press-check forearm: elbow low and outboard so the sleeve drops out of the bottom of frame
	var d_pc := Vector3(-0.46, -0.78, 0.40)
	var hs := {
		"p": [[0.0, RL], [0.10, RL], [0.36, off, EZ_IO], [1.26, off], [1.58, hov, EZ_OUT], [1.66, SLP, EZ_IO], [2.06, SLP], [2.20, hov + Vector3(-0.02, 0.0, 0.02), EZ_OUT], [2.72, RL, EZ_IO], [3.2, RL]],
		"d": [[0.0, Z], [0.10, Z], [0.36, Vector3(-0.30, -0.90, 0.30), EZ_OUT], [1.26, Vector3(-0.30, -0.90, 0.30)], [1.62, d_pc], [2.20, d_pc], [2.72, Z], [3.2, Z]],
		"n": [[0.0, Z], [1.26, Z], [1.62, N_IN], [2.20, N_IN], [2.72, Z], [3.2, Z]],
		"att": [["slide", SLP, [[0.0, 0.0], [1.64, 0.0], [1.67, 1.0], [2.07, 1.0], [2.12, 0.0]]]],
	}
	c["arm_left"] = hs
	# Gun hand through the inward roll: the palm stays closed on the grip (rest palm normal, frame space) while the
	# forearm is held down and back in camera space, the wrist taking the roll the way a real one does
	var DRP := Vector3(0.16, -0.58, 0.80)
	c["arm_right"] = {
		"d": [[0.0, Z], [1.10, Z], [1.66, DRP, EZ_IO], [2.40, DRP], [2.86, Z, EZ_IO], [3.2, Z]],
		"n": [[0.0, _mw_arm("arm_right")[3]]],
	}
	if loaded:
		c["parts"] = {"slide": {"p": [[0.0, Z], [1.70, Z], [1.82, Vector3(0.0, 0.0, 0.013), EZ_OUT], [2.00, Vector3(0.0, 0.0, 0.013)], [2.05, Z, EZ_IN]]}}
		c["ev"] = [[1.70, "bolt_open", 1.55, 0.4], [2.05, "bolt_close", 1.50, -0.6], [2.5, "cloth", 1.2]]
		c["imp"] = [[2.05, 0.22, 0, Vector3(0.0, 0.003, -0.005), Vector3(0.03, 0.0, 0.02)]]
	else:
		c["ev"] = [[1.70, "click", 1.0], [2.5, "cloth", 1.2]]
	return c


func _insp_clip_magnum() -> Dictionary:
	# A: wrist rolled out, the barrel rib and cylinder gap. B: latch, the cylinder swings out into the support palm,
	#    a thumb spins it past all six chambers, a wrist flick snaps it shut.
	var Z := Vector3.ZERO
	var RL: Vector3 = _mw_arm("arm_left")[5]
	var OPEN := Vector3(0.0, 0.0, 1.32)
	var PUSH := Vector3(-0.034, 0.004, -0.128)
	var c := _insp_body(3.3, Vector3(-0.030, 0.075, 0.055), Vector3(0.20, 0.40, -0.78), Vector3(-0.030, 0.085, 0.050), Vector3(0.34, 0.26, -0.34), false)
	c["fx"] = 6
	c["spin0"] = 1.66
	c["spin1"] = 2.20
	c["parts"] = {"crane": {"piv": Vector3(-0.006, -0.020, 0.0), "r": [[0.0, Z], [1.26, Z], [1.38, OPEN * 1.04, EZ_SNAP], [1.45, OPEN, EZ_IO], [2.50, OPEN], [2.56, Z, EZ_IN]]}}
	var off := RL + Vector3(-0.030, -0.150, 0.060)
	var cup := PUSH + Vector3(-0.030, -0.012, 0.0)
	c["arm_left"] = {
		"p": [[0.0, RL], [0.10, RL], [0.36, off, EZ_IO], [1.02, off], [1.22, PUSH + Vector3(-0.022, -0.010, 0.0), EZ_OUT], [1.30, cup, EZ_IO], [2.46, cup], [2.62, cup + Vector3(-0.03, -0.03, 0.03), EZ_OUT], [2.96, RL, EZ_IO], [3.3, RL]],
		"d": [[0.0, Z], [0.10, Z], [0.36, Vector3(-0.30, -0.90, 0.30), EZ_OUT], [1.02, Vector3(-0.30, -0.90, 0.30)], [1.26, DL_MAG], [2.60, DL_MAG], [2.96, Z], [3.3, Z]],
		"n": [[0.0, Z], [1.02, Z], [1.26, Vector3(1.0, 0.3, 0.0)], [2.60, Vector3(1.0, 0.3, 0.0)], [2.96, Z], [3.3, Z]],
		"att": [["crane", PUSH, [[0.0, 0.0], [1.26, 0.0], [1.30, 1.0], [2.50, 1.0], [2.56, 0.0]]]],
	}
	c["ev"] = [[1.27, "revolver_open", 1.0, 0.5], [1.74, "click", 1.5], [1.86, "click", 1.6], [1.98, "click", 1.5], [2.10, "click", 1.65], [2.56, "revolver_snap", 1.0, -0.9], [2.9, "cloth", 1.2]]
	c["imp"] = [[1.38, 0.24, 0, Vector3(-0.004, 0.004, 0.0), Vector3(0.02, 0.0, 0.05)], [2.56, 0.30, 0, Vector3(-0.008, 0.005, 0.0), Vector3(0.02, 0.0, 0.10)], [2.56, 0.28, 1, Z, Vector3(0.02, -0.04, 0.08)]]
	return c


# -------------------------------------------------------------------------------------- heavy weapons and shotguns
func _insp_clip_heavy(cw: int, loaded: bool) -> Dictionary:
	# Both hands stay on the weight. The cant is smaller and slower than a rifle's and the return sags before it settles.
	var Z := Vector3.ZERO
	var RL: Vector3 = _mw_arm("arm_left")[5]
	var c := _insp_body(3.8, Vector3(-0.040, 0.055, 0.035), Vector3(0.10, 0.36, 0.58), Vector3(-0.032, 0.066, 0.030), Vector3(0.28, 0.20, -0.26), true)
	c["fx"] = cw
	var D: float = c["dur"]
	match cw:
		10:
			# M249: thumb the latch and lift the feed cover to see the belt lying in the tray, press it shut, heft the box
			var LATCH := Vector3(0.0, 0.072, -0.060)
			var BOXB := Vector3(0.0, -0.164, -0.228)
			var LID := Vector3(-0.50, 0.0, 0.0)
			c["parts"] = {
				"top_cover": {"r": [[0.0, Z], [1.10, Z], [1.30, LID, EZ_OUT], [1.56, LID], [1.66, LID * 0.9, EZ_OUT], [1.72, Z, EZ_IN]]},
				"mag": {"p": [[0.0, Z], [2.46, Z], [2.50, Vector3(0.0, 0.004, 0.0), EZ_OUT], [2.60, Z], [2.66, Z], [2.70, Vector3(0.0, 0.004, 0.0), EZ_OUT], [2.80, Z]]},
			}
			c["arm_left"] = {
				"p": [[0.0, RL], [0.72, RL], [1.00, LATCH + Vector3(0.0, 0.025, 0.0), EZ_OUT], [1.08, LATCH, EZ_IO], [1.74, LATCH], [1.86, LATCH + Vector3(-0.012, 0.03, 0.02), EZ_OUT],
					[2.26, BOXB + Vector3(-0.012, -0.040, 0.020), EZ_IO], [2.46, BOXB, EZ_IN], [2.54, BOXB + Vector3(0.0, -0.016, 0.0), EZ_OUT], [2.66, BOXB, EZ_IN], [2.78, BOXB + Vector3(-0.012, -0.040, 0.020), EZ_OUT], [3.34, RL, EZ_IO], [D, RL]],
				"d": [[0.0, Z], [0.72, Z], [1.04, DL_HIGH, EZ_OUT], [1.86, DL_HIGH], [2.26, DL_MAG], [2.78, DL_MAG], [3.34, Z], [D, Z]],
				"n": [[0.0, Z], [0.72, Z], [1.04, N_DOWN, EZ_OUT], [1.86, N_DOWN], [2.26, N_UP], [2.78, N_UP], [3.34, Z], [D, Z]],
				"att": [["top_cover", LATCH, [[0.0, 0.0], [1.06, 0.0], [1.09, 1.0], [1.73, 1.0], [1.78, 0.0]]]],
			}
			c["ev"] = [[1.10, "lmg_cover_open", 1.15, 0.6], [1.72, "lmg_cover_slam", 1.12, -1.0], [2.46, "shell_in", 0.62, 0.4], [2.66, "shell_in", 0.68, 0.4], [3.2, "cloth", 0.95]]
			c["imp"] = [[1.72, 0.34, 0, Vector3(0.0, -0.016, 0.004), Vector3(-0.05, 0.0, 0.02)], [2.46, 0.2, 0, Vector3(0.0, 0.008, 0.0), Vector3(0.02, 0.0, 0.0)], [2.66, 0.2, 0, Vector3(0.0, 0.008, 0.0), Vector3(0.02, 0.0, 0.0)]]
		16:
			# M2: rolled so the brass pressure gauge on the left flank faces the lens; two fingertip taps on its glass
			# (a sticky needle), then the nozzle and igniter tipped up for a look
			c = _insp_body(3.8, Vector3(-0.030, 0.070, 0.045), Vector3(0.08, 0.30, -0.66), Vector3(-0.036, 0.070, 0.035), Vector3(0.40, 0.22, 0.26), true)
			c["fx"] = 16
			var G := Vector3(-0.088, 0.045, -0.038)
			var hov := G + Vector3(-0.030, 0.012, 0.010)
			# after the second tap the fingers drop off below the dial (never left hanging between it and the lens)
			# and the hand goes straight back to the canister grip while the wand rolls the dial up to the light
			var off_g := G + Vector3(-0.024, -0.034, 0.014)
			c["arm_left"] = {
				"p": [[0.0, RL], [0.70, RL], [1.06, hov, EZ_IO], [1.20, G, EZ_IN], [1.27, hov, EZ_OUT], [1.42, G, EZ_IN], [1.52, off_g, EZ_OUT], [1.92, RL, EZ_IO], [D, RL]],
				"d": [[0.0, Z], [0.70, Z], [1.06, DL_MAG, EZ_OUT], [1.52, DL_MAG], [1.92, Z], [D, Z]],
				"n": [[0.0, Z], [0.70, Z], [1.06, Vector3(1.0, -0.3, 0.0), EZ_OUT], [1.52, Vector3(1.0, -0.3, 0.0)], [1.92, Z], [D, Z]],
			}
			c["ev"] = [[1.20, "click", 0.82, 0.3], [1.42, "click", 0.88, 0.3], [2.2, "cloth", 0.95]]
			c["imp"] = [[1.20, 0.16, 0, Vector3(0.003, 0.0, 0.0), Vector3(0.0, 0.0, -0.015)], [1.42, 0.16, 0, Vector3(0.003, 0.0, 0.0), Vector3(0.0, 0.0, -0.015)]]
		2:
			# M870: ejection port up, forend eased back for a look at the chamber and run home again
			c["pump"] = [[0.0, Z], [1.10, Z], [1.30, Vector3(0.0, 0.0, 0.024 if loaded else 0.050), EZ_OUT], [1.62, Vector3(0.0, 0.0, 0.024 if loaded else 0.050)], [1.72, Z, EZ_IN], [D, Z]]
			c["ev"] = [[1.12, "bolt_open", 0.92, 0.5], [1.72, "bolt_close", 0.90, -0.9], [3.1, "cloth", 0.95]]
			c["imp"] = [[1.72, 0.30, 0, Vector3(0.0, 0.004, -0.010), Vector3(0.04, 0.0, 0.03)]]
		9:
			# Benelli M4: overhand on the bolt handle, drawn back far enough to see brass, let go
			var KC := Vector3(0.0349, 0.0272, -0.1679)
			_insp_add_action(c, {"pt": KC, "grp": "bolt", "moves": [["bolt", Vector3(0.0, 0.0, 0.030)]], "n": Vector3(-0.6, -0.8, 0.0), "d": DL_HIGH,
				"approach": Vector3(0.0, 0.03, -0.01), "leave": Vector3(-0.01, 0.03, 0.03), "snd": ["bolt_open", 1.10, "bolt_close", 1.0]})
		11:
			# Sawed-off: top lever, the barrels drop a hand's width to show both shell rims, snapped shut
			c["hinge"] = [[0.0, 0.0], [1.06, 0.0], [1.20, 0.34, EZ_SPR], [1.66, 0.34], [1.76, 0.0, EZ_IN], [D, 0.0]]
			c["ev"] = [[1.07, "db_open", 1.08, 0.6], [1.76, "db_shut", 1.06, -1.0], [3.1, "cloth", 0.95]]
			c["imp"] = [[1.20, 0.26, 0, Vector3(0.0, -0.010, 0.004), Vector3(-0.05, 0.0, 0.02)], [1.76, 0.30, 0, Vector3(0.0, 0.012, 0.004), Vector3(0.07, 0.0, -0.03)]]
		17:
			# RPG-7: sight and trigger group first, then the support hand runs forward along the tube to the seated
			# warhead: a twist each way and a tug prove the lock before it slides back to the grip
			var WH := Vector3(-0.001, -0.018, -0.560)
			var WPIV := Vector3(0.0, -0.018, 0.0)
			var app := WH + Vector3(0.06, -0.10, 0.08)
			c["parts"] = {"warhead": {"piv": WPIV,
				"r": [[0.0, Z], [1.46, Z], [1.56, Vector3(0.0, 0.0, 0.11), EZ_OUT], [1.70, Vector3(0.0, 0.0, -0.06), EZ_IO], [1.80, Z, EZ_IN], [D, Z]],
				"p": [[0.0, Z], [1.92, Z], [1.98, Vector3(0.0, 0.0, -0.0035), EZ_OUT], [2.06, Z, EZ_IN], [D, Z]],
				"v": [[0.0, 1.0 if loaded else 0.0]]}}
			if loaded:
				c["arm_left"] = {
					"p": [[0.0, RL], [0.84, RL], [1.20, app, EZ_IO], [1.40, WH, EZ_IO], [2.10, WH], [2.24, app + Vector3(-0.02, 0.0, 0.0), EZ_OUT], [2.80, RL, EZ_IO], [D, RL]],
					"d": [[0.0, Z], [0.84, Z], [1.20, DL_POUCH, EZ_OUT], [1.40, DL_MAG], [2.10, DL_MAG], [2.40, DL_SIDE], [2.80, Z], [D, Z]],
					"n": [[0.0, Z], [0.84, Z], [1.40, Vector3(0.8, 0.6, 0.0), EZ_OUT], [2.10, Vector3(0.8, 0.6, 0.0)], [2.80, Z], [D, Z]],
					"tw": [[0.0, 0.0], [1.46, 0.0], [1.56, 0.11, EZ_OUT], [1.70, -0.06, EZ_IO], [1.80, 0.0, EZ_IN], [D, 0.0]],
					"att": [["warhead", WH, [[0.0, 0.0], [1.36, 0.0], [1.42, 1.0], [2.10, 1.0], [2.16, 0.0]]]],
				}
				c["ev"] = [[1.40, "cloth", 1.05], [1.56, "click", 0.70, 0.3], [1.80, "rpg_lock", 1.25, -0.4], [2.6, "cloth", 0.95]]
				c["imp"] = [[1.80, 0.22, 0, Vector3(0.0, 0.003, -0.004), Vector3(0.02, 0.0, -0.02)], [1.98, 0.20, 0, Vector3(0.0, 0.0, -0.006), Vector3(0.0, 0.0, 0.0)]]
			else:
				c["ev"] = [[D * 0.56, "cloth", 0.95]]
		_:
			c["ev"] = [[D * 0.56, "cloth", 0.95]]
	return c


# --------------------------------------------------------------------------------------------------------------- melee
func _insp_clip_melee() -> Dictionary:
	if equipped_melee_id == "knife":
		return _insp_clip_knife()
	if equipped_melee_id == "fire_axe":
		return _insp_clip_axe()
	# The flat of the blade / head is laid toward the lens, rolled slowly through the lamp so wet blood and the ground
	# edge flare (see _inspect_glint), tipped up edge-on, and brought back down to the ready.
	# Rolls stay moderate: the forearm runs back toward the lens, so a hard roll would sweep the sleeve across the frame.
	var Z := Vector3.ZERO
	var w_k := clampf(float(_melee_profile().get("weight", 1.0)), 0.6, 1.3)
	var D := lerpf(3.0, 3.4, clampf((w_k - 0.6) / 0.7, 0.0, 1.0))
	var k := lerpf(1.0, 0.80, clampf((w_k - 0.6) / 0.7, 0.0, 1.0))
	var pa := Vector3(-0.045, 0.036, 0.036)
	var ra := Vector3(0.30, 0.42, 0.58) * k
	var pb := Vector3(-0.036, 0.046, 0.030)
	var rb := Vector3(0.44, 0.10, -0.36) * k
	var pc := Vector3(-0.030, 0.056, 0.030)
	var rc := Vector3(0.52, 0.20, 0.14) * k
	var heavy := w_k > 0.95
	var c := {
		"dur": D,
		"gp": [[0.0, Z], [D * 0.05, Vector3(-0.004, -0.010, 0.004), EZ_OUT], [D * 0.20, pa, EZ_IO if heavy else EZ_SPR], [D * 0.32, pa + Vector3(0.003, 0.004, 0.0)],
			[D * 0.56, pb, EZ_IO], [D * 0.63, pb + Vector3(0.0, 0.003, 0.0)], [D * 0.76, pc, EZ_IO], [D * 0.82, pc + Vector3(0.0, -0.003, 0.0)],
			[D * 0.93, Vector3(0.002, -0.010 * w_k, 0.004), EZ_IO], [D, Z]],
		"gr": [[0.0, Z], [D * 0.05, Vector3(-0.04, 0.0, 0.03), EZ_OUT], [D * 0.20, ra, EZ_IO if heavy else EZ_SPR], [D * 0.32, ra + Vector3(0.02, -0.03, 0.05)],
			[D * 0.56, rb, EZ_IO], [D * 0.63, rb + Vector3(0.02, 0.02, -0.04)], [D * 0.76, rc, EZ_IO], [D * 0.82, rc + Vector3(0.02, 0.0, 0.03)],
			[D * 0.93, Vector3(-0.05 * w_k, 0.0, 0.02), EZ_IO], [D, Z]],
		# the steel flares twice: as the flat sweeps through the beam, and again as the edge comes up
		"glint": [[0.0, 0.0], [D * 0.30, 0.15], [D * 0.42, 1.0, EZ_IO], [D * 0.52, 0.25], [D * 0.60, 0.1], [D * 0.76, 0.85, EZ_IO], [D * 0.88, 0.0], [D, 0.0]],
		"ev": [[D * 0.38, "cloth", 1.25], [D * 0.72, "cloth", 1.35]],
	}
	return c


func _insp_clip_knife() -> Dictionary:
	# KA-BAR: the flat laid toward the lens and rolled through the lamp, then a full twirl in the fingers about the
	# grip (both flats and the edge flash past), caught edge-up with the point raised, and flipped back to the ready.
	var Z := Vector3.ZERO
	var D := 3.1
	var pa := Vector3(-0.045, 0.040, 0.034)
	var ra := Vector3(0.30, 0.42, 0.58)
	var pt := Vector3(-0.040, 0.048, 0.032)
	var rt := Vector3(0.36, 0.30, 0.36)
	var pc := Vector3(-0.030, 0.058, 0.030)
	var rc := Vector3(0.54, 0.20, 0.12)
	var c := {
		"dur": D,
		"gp": [[0.0, Z], [0.14, Vector3(-0.004, -0.010, 0.004), EZ_OUT], [0.56, pa, EZ_SPR], [0.80, pa + Vector3(0.003, 0.004, 0.0)], [1.04, pa + Vector3(-0.002, 0.0, 0.0)],
			[1.16, pt, EZ_IO], [1.30, pt + Vector3(0.0, 0.010, 0.0), EZ_OUT], [1.52, pt, EZ_IN], [1.60, pt + Vector3(0.0, -0.006, 0.0), EZ_OUT],
			[1.96, pc, EZ_IO], [2.36, pc + Vector3(0.0, -0.003, 0.0)], [2.86, Vector3(0.002, -0.008, 0.004), EZ_IO], [D, Z]],
		"gr": [[0.0, Z], [0.14, Vector3(-0.04, 0.0, 0.03), EZ_OUT], [0.56, ra, EZ_SPR], [0.80, ra + Vector3(0.02, -0.03, 0.06)], [1.04, ra + Vector3(-0.01, 0.02, -0.03)],
			[1.16, rt, EZ_IO], [1.52, rt + Vector3(0.03, 0.0, -0.04)], [1.60, rt + Vector3(-0.04, 0.0, 0.03), EZ_OUT],
			[1.96, rc, EZ_IO], [2.36, rc + Vector3(0.02, 0.0, 0.03)], [2.86, Vector3(-0.04, 0.0, 0.02), EZ_IO], [D, Z]],
		# one full turn about the grip shaft: the hand stays closed, the blade rolls through the fingers
		"spin": [[0.0, 0.0], [1.16, 0.0], [1.56, TAU, EZ_IO], [D, TAU]],
		"glint": [[0.0, 0.0], [0.50, 0.2], [0.80, 1.0, EZ_IO], [1.04, 0.3], [1.30, 0.9, EZ_IO], [1.44, 0.2], [1.52, 0.8, EZ_IO], [1.70, 0.1], [2.10, 0.85, EZ_IO], [2.50, 0.0], [D, 0.0]],
		"ev": [[0.40, "cloth", 1.25], [1.18, "swing", 1.65], [1.56, "click", 1.9], [2.70, "cloth", 1.3]],
		"imp": [[1.56, 0.18, 0, Vector3(0.0, -0.003, 0.0), Vector3(-0.03, 0.0, 0.02)]],
	}
	return c


func _insp_clip_axe() -> Dictionary:
	# Fire axe: hefted (a weighted dip and catch), the bit's edge turned to the lens, then the haft rolled half a turn
	# in both hands to show the pick, a bounce of the head to feel the weight, and rolled back before it sags to the ready.
	var Z := Vector3.ZERO
	var D := 3.6
	var pa := Vector3(-0.040, 0.044, 0.030)
	var ra := Vector3(0.24, 0.34, 0.46)
	var pb := Vector3(-0.034, 0.052, 0.028)
	var rb := Vector3(0.40, 0.18, 0.10)
	var c := {
		"dur": D,
		"gp": [[0.0, Z], [0.22, Vector3(-0.004, -0.024, 0.008), EZ_OUT], [0.40, Vector3(-0.010, -0.010, 0.010), EZ_IO], [0.84, pa, EZ_IO], [1.16, pa + Vector3(0.003, 0.004, 0.0)],
			[1.90, pb, EZ_IO], [2.20, pb + Vector3(0.0, 0.012, 0.0), EZ_OUT], [2.32, pb + Vector3(0.0, -0.006, 0.0), EZ_IN], [2.44, pb, EZ_OUT],
			[3.24, Vector3(0.002, -0.016, 0.006), EZ_IO], [D, Z]],
		"gr": [[0.0, Z], [0.22, Vector3(-0.08, 0.0, 0.03), EZ_OUT], [0.40, Vector3(-0.03, 0.04, 0.06), EZ_IO], [0.84, ra, EZ_IO], [1.16, ra + Vector3(0.02, -0.02, 0.04)],
			[1.90, rb, EZ_IO], [2.20, rb + Vector3(0.06, 0.0, 0.0), EZ_OUT], [2.32, rb + Vector3(-0.04, 0.0, 0.0), EZ_IN], [2.44, rb, EZ_OUT],
			[3.24, Vector3(-0.07, 0.0, 0.03), EZ_IO], [D, Z]],
		# half a turn of the haft in the hands (pick toward the lens), then the other half back round to the edge
		"spin": [[0.0, 0.0], [1.24, 0.0], [1.86, PI, EZ_IO], [2.56, PI], [3.10, TAU, EZ_IO], [D, TAU]],
		"glint": [[0.0, 0.0], [0.70, 0.3], [1.00, 1.0, EZ_IO], [1.24, 0.3], [1.60, 0.6, EZ_IO], [1.90, 0.1], [2.80, 0.7, EZ_IO], [3.10, 0.0], [D, 0.0]],
		"ev": [[0.24, "cloth", 0.95], [1.26, "cloth", 1.05], [2.22, "click", 0.55, 0.3], [2.62, "cloth", 1.0], [3.24, "cloth", 0.9]],
		"imp": [[0.22, 0.30, 0, Vector3(0.0, -0.010, 0.0), Vector3(-0.04, 0.0, 0.0)], [2.32, 0.26, 0, Vector3(0.0, -0.008, 0.0), Vector3(-0.05, 0.0, 0.02)]],
	}
	return c


func _bodycam_footstep_impulse() -> void:
	# Heel strike: asymmetric drop (dominant foot lands harder), alternating shoulder torque, forward nod
	var wk := _weapon_weight_k(current_weapon)
	var foot := 1.0 if step_side > 0.0 else 0.82
	var gait := 1.0 if is_sprinting else (0.42 if is_crouching else 0.60)
	var base := gait * wk * foot * randf_range(0.88, 1.12) * lerpf(1.0, 0.55, clampf(_ads_blend, 0.0, 1.0))
	_cam_spring_vel += Vector3(step_side * 0.070, -0.40, 0.0) * base
	_cam_spring_rot_vel += Vector3(-0.20, 0.0, step_side * 0.34) * base
	_vm_spring_v += Vector3(step_side * 0.05, -0.30, 0.04) * base
	_vm_spring_rv += Vector3(-0.55, step_side * 0.18, step_side * 0.45) * base


func _bodycam_land_impulse(imp: float) -> void:
	# Spring compression on landing, proportional to impact speed (imp 0.08..0.42), then a rebound
	var wk := _weapon_weight_k(current_weapon)
	_cam_spring_vel.y -= imp * 2.3
	_cam_spring_rot_vel.x -= imp * 1.5
	_vm_spring_v.y -= imp * 1.9 * wk
	_vm_spring_rv.x -= imp * 3.2 * wk


func _step_bodycam_springs(delta: float) -> void:
	var steps := clampi(int(ceil(delta / 0.005)), 1, 10)
	var h := delta / float(steps)
	var kp := _rec_k.x
	var kr := _rec_k.y
	var cp := 2.0 * _rec_k.z * sqrt(kp)
	var cr := 2.0 * _rec_k.z * sqrt(kr)
	for _i in range(steps):
		# Chest harness: slightly underdamped so a heel strike rings once and settles
		_cam_spring_vel += (-170.0 * _cam_spring_pos - 15.5 * _cam_spring_vel) * h
		_cam_spring_pos += _cam_spring_vel * h
		_cam_spring_rot_vel += (-150.0 * _cam_spring_rot - 14.0 * _cam_spring_rot_vel) * h
		_cam_spring_rot += _cam_spring_rot_vel * h
		# Viewmodel inertia (wrists / sling)
		_vm_spring_v += (-120.0 * _vm_spring_p - 12.5 * _vm_spring_v) * h
		_vm_spring_p += _vm_spring_v * h
		_vm_spring_rv += (-110.0 * _vm_spring_r - 11.5 * _vm_spring_rv) * h
		_vm_spring_r += _vm_spring_rv * h
		# Recoil
		_rec_pos_v += (-kp * _rec_pos - cp * _rec_pos_v) * h
		_rec_pos += _rec_pos_v * h
		_rec_rot_v += (-kr * _rec_rot - cr * _rec_rot_v) * h
		_rec_rot += _rec_rot_v * h
		# Equip / draw
		_equip_v += (-_equip_k * _equip_p - _equip_c * _equip_v) * h
		_equip_p += _equip_v * h
		_equip_rv += (-_equip_k * _equip_r - _equip_c * _equip_rv) * h
		_equip_r += _equip_rv * h
		# Wrist recoil jump (REAL BODYCAM): snaps up inside the cone and springs back
		_fa_rec_v += (-(RB_REC_W * RB_REC_W) * _fa_rec - 2.0 * RB_REC_Z * RB_REC_W * _fa_rec_v) * h
		_fa_rec += _fa_rec_v * h
		# Wrist free-aim follow (fast, a touch of overshoot)
		_free_aim_vis_v += ((_aim_free() - _free_aim_vis) * 620.0 - _free_aim_vis_v * 38.0) * h
		_free_aim_vis += _free_aim_vis_v * h
	_cam_spring_pos = _cam_spring_pos.limit_length(0.09)
	_cam_spring_rot = _cam_spring_rot.limit_length(0.07)
	_vm_spring_p = _vm_spring_p.limit_length(0.06)
	_vm_spring_r = _vm_spring_r.limit_length(0.20)
	_rec_pos = _rec_pos.limit_length(0.14)
	_rec_rot = _rec_rot.limit_length(0.42)
	_fa_rec = _fa_rec.limit_length(0.16)
	if _fa_rec.length_squared() < 1e-10 and _fa_rec_v.length_squared() < 1e-8:
		_fa_rec = Vector2.ZERO
		_fa_rec_v = Vector2.ZERO


func _reset_bodycam_layers() -> void:
	_free_aim = Vector2.ZERO
	_free_aim_vis = Vector2.ZERO
	_free_aim_vis_v = Vector2.ZERO
	_fa_rec = Vector2.ZERO
	_fa_rec_v = Vector2.ZERO
	clear_lean()
	_lean_cur = 0.0
	_lean_vel = 0.0
	_lean_target = 0.0
	_lean_clear = 1.0
	_cam_spring_pos = Vector3.ZERO
	_cam_spring_vel = Vector3.ZERO
	_cam_spring_rot = Vector3.ZERO
	_cam_spring_rot_vel = Vector3.ZERO
	_vm_spring_p = Vector3.ZERO
	_vm_spring_v = Vector3.ZERO
	_vm_spring_r = Vector3.ZERO
	_vm_spring_rv = Vector3.ZERO
	_rec_pos = Vector3.ZERO
	_rec_pos_v = Vector3.ZERO
	_rec_rot = Vector3.ZERO
	_rec_rot_v = Vector3.ZERO
	_equip_p = Vector3.ZERO
	_equip_v = Vector3.ZERO
	_equip_r = Vector3.ZERO
	_equip_rv = Vector3.ZERO
	_wall_tuck = 0.0
	_wall_tuck_v = 0.0
	_tuck_retract = 0.0
	_tuck_retract_v = 0.0
	_tuck_fire_relief = 0.0
	_tuck_p = Vector3.ZERO
	_tuck_r = Vector3.ZERO
	cancel_weapon_inspect()
	_inspect_env = 0.0
	_inspect_glint = 0.0
	_insp_p = Vector3.ZERO
	_insp_r = Vector3.ZERO
	_vm_fx_p = Vector3.ZERO
	_vm_fx_r = Vector3.ZERO
	_vm_sw_p = Vector3.ZERO
	_vm_sw_r = Vector3.ZERO
	_last_local_vel = Vector3.ZERO
	if head:
		head.position.x = 0.0
		head.position.z = 0.0


func _should_show_flashlight_cone() -> bool:
	if not flashlight_on:
		return false
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		return true
	if game_manager and game_manager.world:
		return not game_manager.world.user_vol_fog_enabled
	return false


func _surface_bounce_color(surf: String) -> Color:
	match surf:
		"brick":
			return Color(1.0, 0.68, 0.48)
		"snow":
			return Color(0.76, 0.86, 1.0)
		"wood":
			return Color(0.98, 0.80, 0.56)
		"mud":
			return Color(0.68, 0.62, 0.54)
		_:
			return Color(0.92, 0.88, 0.82)


## Compatibility / WebGL2 only: a wide, dim, unshadowed spot riding the weapon light. It draws the soft outer halo
## around the hot core (this renderer has no gobo), and when a wall closes in it carries the warm bounce fill the
## Forward+ omni bounce gives (an omni here would be one of 11+ in the lobby and dropped by the 8-omni-per-mesh cap;
## spots have their own budget). Always visible at zero energy so the light set never changes mid-fight.
## Compatibility weapon light: weighted share (0..1) of nine rays across the core cone that land on up-facing surfaces
## (floors, stair treads) within 10 m; misses count as not-floor. Smoothed over ~0.2 s.
func _compat_floor_share(space: PhysicsDirectSpaceState3D, orig: Vector3, fwd: Vector3, delta: float) -> void:
	var right := fwd.cross(Vector3.UP)
	right = right.normalized() if right.length_squared() > 1e-4 else Vector3.RIGHT
	var up := right.cross(fwd).normalized()
	var sum := 0.0
	var wsum := 0.0
	for iy in range(-1, 2):
		for ix in range(-1, 2):
			var d := (fwd + right * (0.16 * float(ix)) + up * (0.16 * float(iy))).normalized()
			var w := 3.0 if (ix == 0 and iy == 0) else 1.0
			var q := PhysicsRayQueryParameters3D.create(orig, orig + d * 10.0, 1)
			q.exclude = [get_rid()]
			var h := space.intersect_ray(q)
			if not h.is_empty():
				sum += w * smoothstep(0.55, 0.9, (h["normal"] as Vector3).y)
			wsum += w
	var share := sum / maxf(wsum, 0.001)
	_cb_floor_share = lerpf(_cb_floor_share, share, 1.0 - exp(-delta * 6.0))


func _update_flashlight_spill(rb: bool, flash_e: float, hit: Dictionary, close_d: float, delta: float) -> void:
	if flashlight_spill == null or not _is_compat_renderer:
		return
	var k := 1.0 - exp(-delta * 10.0)
	var close_k := 1.0 - smoothstep(0.45, 1.6, close_d)
	var tgt := 0.0
	var col := Color(0.95, 0.96, 1.0)
	if flashlight_on:
		# The halo carries ~20 % of the core at the beam edge (feathers the rim); a close wall adds the bounce fill.
		# flash_e already carries the close-wall dim, so the spill eases down with the core.
		tgt = flash_e * (cb_spill if rb else 0.16) + flash_e * cb_spill_close * close_k
		_cb_zclose = lerpf(_cb_zclose, 1.0 - smoothstep(1.6, 2.8, _beam_z_near), k)
		if rb:
			tgt *= lerpf(1.0, cb_spill_zboost, _cb_zclose)
		if not hit.is_empty() and close_k > 0.0:
			var cn = hit.get("collider")
			var surf := str(cn.get_meta(&"surface", "")) if (cn != null and cn is Object and (cn as Object).has_meta(&"surface")) else ""
			col = col.lerp(_surface_bounce_color(surf), 0.65 * close_k)
	flashlight_spill.transform = flashlight.transform
	flashlight_spill.light_energy = lerpf(flashlight_spill.light_energy, tgt, k)
	flashlight_spill.light_color = flashlight_spill.light_color.lerp(col, k)
	flashlight_spill.spot_angle = lerpf(cb_spill_ang, maxf(cb_spill_ang, 80.0), close_k)
	if absf(flashlight_spill.spot_angle_attenuation - cb_spill_satt) > 0.002:
		flashlight_spill.spot_angle_attenuation = cb_spill_satt
	if absf(flashlight_spill.spot_range - cb_spill_range) > 0.01:
		flashlight_spill.spot_range = cb_spill_range


func _update_flashlight_bounce(hit: Dictionary, flash_e: float, k: float) -> void:
	if flashlight_bounce == null:
		return
	if not flashlight_on or RenderingServer.get_current_rendering_method() == "gl_compatibility" or hit.is_empty():
		flashlight_bounce.light_energy = lerpf(flashlight_bounce.light_energy, 0.0, k)
		if flashlight_bounce.light_energy < 0.01:
			flashlight_bounce.visible = false
		return
	var hpos := hit["position"] as Vector3
	var hnrm := hit["normal"] as Vector3
	var dist := camera.global_position.distance_to(hpos)
	var pos := hpos + hnrm * 0.34
	var col_node = hit.get("collider")
	var surf := str(col_node.get_meta(&"surface", "")) if (col_node != null and col_node is Object and (col_node as Object).has_meta(&"surface")) else ""
	var tgt_col := _surface_bounce_color(surf)
	var tgt_e := clampf(flash_e / (1.0 + dist * dist * 0.42), 0.0, 2.4) * 0.34
	if not flashlight_bounce.visible:
		flashlight_bounce.global_position = pos
		flashlight_bounce.light_color = tgt_col
		flashlight_bounce.light_energy = tgt_e * 0.5
		flashlight_bounce.visible = true
	else:
		flashlight_bounce.global_position = flashlight_bounce.global_position.lerp(pos, k)
		flashlight_bounce.light_color = flashlight_bounce.light_color.lerp(tgt_col, k)
		flashlight_bounce.light_energy = lerpf(flashlight_bounce.light_energy, tgt_e, k)


func set_deterministic_view(pos: Vector3, look_yaw: float, look_pitch: float, weapon_idx: int,
		ads_state: bool, light_state: bool, flash_energy := 0.0) -> void:
	deterministic_camera = true
	_reset_bodycam_layers()
	global_position = pos
	yaw = look_yaw
	pitch = look_pitch
	rotation.y = yaw
	head.rotation = Vector3(pitch, 0.0, 0.0)
	_equip_weapon(weapon_idx, true)
	is_ads = ads_state
	_ads_blend = 1.0 if ads_state else 0.0
	_sniper_ads_raw = 1.0 if (ads_state and current_weapon == 7) else 0.0
	sniper_scope_alpha = 1.0 if (ads_state and current_weapon == 7) else 0.0
	sniper_iris_scale = 1.0
	if weapon_rig_holder:
		weapon_rig_holder.visible = not (current_weapon == 7 and sniper_scope_alpha >= 0.92)
	flashlight_on = light_state
	if _is_compat_renderer:
		flashlight.visible = true
		flashlight.shadow_caster_mask = (1 | 8) if flashlight_on else 0
		if not flashlight_on:
			flashlight.light_energy = _flashlight_off_energy()
	else:
		flashlight.visible = flashlight_on
	flashlight_spill.visible = _is_compat_renderer # Compat spill stays in the light set at zero energy
	flashlight_cone.visible = _should_show_flashlight_cone()
	if flashlight_bounce and not flashlight_on:
		flashlight_bounce.visible = false
		flashlight_bounce.light_energy = 0.0
	var w: Dictionary = WEAPONS[current_weapon]
	var ads_p_eff: Vector3 = w["ads_pos"] as Vector3
	var has_added_optic := has_attachment(current_weapon, "optic") and not bool(w["has_holo"])
	if has_added_optic and is_instance_valid(holo_quad):
		ads_p_eff = Vector3(-holo_quad.position.x, -holo_quad.position.y, ads_p_eff.z)
	weapon_pivot.position = ads_p_eff if is_ads else w["hip_pos"]
	weapon_pivot.rotation = w["ads_rot"] if is_ads else w["hip_rot"]
	camera.fov = float(w.get("ads_fov", 60.5)) if is_ads else base_fov
	muzzle_light.light_energy = flash_energy
	muzzle_light.visible = flash_energy > 0.05
	muzzle_vm_light.light_energy = minf(flash_energy * 0.45, 1.4)
	muzzle_vm_light.visible = flash_energy > 0.05
	muzzle_flash_timer = 0.025 if flash_energy > 0.1 else 0.0
	if muzzle_flash_rig:
		muzzle_flash_rig.visible = flash_energy > 0.1
	for fm in _flash_mats:
		fm.set_shader_parameter("cool_t", 0.0)
	if flash_energy > 0.1 and muzzle_flash_rig:
		var fs: float = w["flash_scale"]
		muzzle_flash_rig.scale = Vector3.ONE * fs
	damage_flash = 0.0
	_apply_deterministic_auto_iris()
	if game_manager == null and get_parent() and get_parent().has_node("World"):
		var w_n := get_parent().get_node("World")
		if w_n.has_method("update_zone_culling"):
			w_n.update_zone_culling(camera)


func _acquire_casing_mi() -> MeshInstance3D:
	while not _casing_pool.is_empty():
		var mi := _casing_pool.pop_back() as MeshInstance3D
		if is_instance_valid(mi) and mi.is_inside_tree():
			mi.material_override = null
			mi.scale = Vector3.ONE
			mi.layers = 1
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visible = true
			return mi
	var fresh := MeshInstance3D.new()
	fresh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fx_parent().add_child(fresh)
	return fresh


func _release_casing_mi(mi: MeshInstance3D) -> void:
	if not is_instance_valid(mi):
		return
	if _casing_pool.size() < 20 and mi.is_inside_tree():
		mi.visible = false
		if mi.mesh != null:
			for si in range(mi.mesh.get_surface_count()):
				mi.set_surface_override_material(si, null)
		mi.mesh = null
		mi.material_override = null
		_casing_pool.append(mi)
	else:
		mi.queue_free()


func _update_casings(delta: float) -> void:
	var i := _casings.size() - 1
	while i >= 0:
		var c: Dictionary = _casings[i]
		c["age"] += delta
		var mi: MeshInstance3D = c["node"]
		var max_age := 3.2 if bool(c.get("is_mag", false)) else 2.4
		if c["age"] > max_age or not is_instance_valid(mi):
			if is_instance_valid(mi):
				_release_casing_mi(mi)
			_casings.remove_at(i)
			i -= 1
			continue
		var vel: Vector3 = c["vel"]
		vel.y -= 13.5 * delta
		mi.global_position += vel * delta
		mi.rotation += (c["ang"] as Vector3) * delta
		var floor_y: float = float(c.get("floor_y", global_position.y + 0.012))
		if mi.global_position.y <= floor_y:
			mi.global_position.y = floor_y
			if not c["bounced"]:
				c["bounced"] = true
				vel.y = absf(vel.y) * (0.24 if bool(c.get("is_mag", false)) else 0.34)
				vel.x *= 0.55
				vel.z *= 0.55
				c["ang"] = (c["ang"] as Vector3) * 0.35
				if sfx_casing and not _sfx_shell_clink.is_empty():
					sfx_casing.stream = _sfx_shell_clink[randi() % _sfx_shell_clink.size()]
					if bool(c.get("is_mag", false)):
						sfx_casing.pitch_scale = randf_range(0.54, 0.68)
					else:
						sfx_casing.pitch_scale = randf_range(0.76, 0.92) if bool(c.get("is_hull", false)) else randf_range(0.92, 1.16)
					sfx_casing.play()
			else:
				vel = Vector3.ZERO
				c["ang"] = Vector3.ZERO
		c["vel"] = vel
		i -= 1


func _load_surface_footsteps() -> void:
	_sfx_steps.clear()
	for surf: String in ["snow", "wood", "tile", "concrete"]:
		var arr: Array[AudioStream] = []
		for take: String in ["a", "b"]:
			var path := "res://assets/audio/footstep_%s_%s.wav" % [surf, take]
			if ResourceLoader.exists(path):
				var st := load(path) as AudioStream
				if st:
					arr.append(st)
		if not arr.is_empty():
			_sfx_steps[surf] = arr


## Floor surface under the player: the collider's surface_type / surface meta, else a map-zone fallback.
## Returns one of "snow", "wood", "tile", "concrete", "metal".
func _detect_floor_surface() -> String:
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	if space:
		var fq := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.25, 0), global_position + Vector3(0, -0.6, 0), 1)
		fq.exclude = [get_rid()]
		var fhit := space.intersect_ray(fq)
		if fhit and fhit.has("collider"):
			return _contact_surface(fhit.collider, fhit.position, fhit.normal)
	return _contact_surface(null, global_position, Vector3.UP)


func _contact_surface(collider: Object, p: Vector3, normal: Vector3) -> String:
	if is_instance_valid(collider):
		var raw := str(collider.get_meta(&"surface_type", collider.get_meta(&"surface", ""))).to_lower()
		if raw in ["snow", "wood", "carpet", "tile", "metal"]:
			return raw
		if raw in ["concrete", "stone", "brick", "plaster"]:
			return "concrete"
	if normal.y < 0.55:
		return "concrete"
	var space := get_world_3d().direct_space_state
	if p.z < -186.0:
		return "tile"
	if p.z < -7.7 and p.z > -28.3 and absf(p.x) < 2.6:
		return "concrete"
	if p.z < -27.5:
		if space:
			var rq := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.7, 0), p + Vector3(0, 7.5, 0), 1)
			rq.exclude = [get_rid()]
			if not space.intersect_ray(rq).is_empty():
				return "wood" # roofed: inside a cabin / farmhouse / barn
		return "snow"
	return "wood"


func _play_surface_footstep(is_land := false) -> void:
	if sfx_step == null:
		return
	var surf := _detect_floor_surface()
	_last_step_surface = surf
	var key := "concrete" if surf == "metal" else surf
	var pool: Array = _sfx_steps.get(key, [])
	var stream: AudioStream = null
	if not pool.is_empty():
		_step_alt = (_step_alt + 1 + (randi() % 2 if pool.size() > 1 else 0)) % pool.size()
		stream = pool[_step_alt]
	var dedicated := stream != null
	if stream == null:
		if _sfx_step_fallback == null:
			_sfx_step_fallback = load("res://assets/audio/footstep.wav")
		stream = _sfx_step_fallback
	if stream == null:
		return
	# Dedicated takes already carry the surface; the shared fallback is pitched to suggest it
	var base_pitch := 1.0
	var base_vol := -10.0
	match surf:
		"snow":
			base_pitch = 1.0 if dedicated else 0.78
			base_vol = -9.5 if dedicated else -12.0
		"tile":
			base_pitch = 1.0 if dedicated else 1.16
			base_vol = -10.5 if dedicated else -9.5
		"concrete":
			base_pitch = 1.0 if dedicated else 1.10
			base_vol = -10.0 if dedicated else -9.5
		"metal":
			base_pitch = 1.22
			base_vol = -9.0
		_:
			base_pitch = 1.0 if dedicated else 0.96
			base_vol = -10.5
	if is_land:
		base_pitch *= 0.86
		base_vol += 3.0
	elif is_sprinting:
		base_pitch *= 1.04
		base_vol += 2.0
	elif is_crouching:
		base_pitch *= 0.90
		base_vol -= 4.0
	if sfx_step.stream != stream:
		sfx_step.stream = stream
	sfx_step.volume_db = base_vol + randf_range(-1.2, 1.0)
	sfx_step.pitch_scale = base_pitch * randf_range(0.92, 1.08)
	sfx_step.play()
	if surf == "snow" and not deterministic_camera:
		_snow_step_fx(is_land)


# --- Snow kick-up puffs and pressed boot prints ---

const _BOOT_PRINT_SHADER_CODE := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Pressed boot print in the snow: compacted blue-grey sole with lug tread and a thin pushed-up rim
uniform float fade = 1.0;
uniform float side = 1.0;
uniform float snow_conform = 1.0;
uniform float conform_lift = 0.02;
#include "res://shaders/snow_height.gdshaderinc"
void vertex() {
	if (snow_conform > 0.5) {
		vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		VERTEX.y += snow_height_fast(wp.xz) + conform_lift - wp.y;
	}
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	p.x *= side;
	float fore = length((p - vec2(0.06, -0.36)) / vec2(0.78, 0.54));
	float heel = length((p - vec2(-0.02, 0.58)) / vec2(0.62, 0.34));
	float waist = length((p - vec2(0.0, 0.16)) / vec2(0.52, 0.42));
	float d = min(min(fore, heel), waist);
	float sole = 1.0 - smoothstep(0.84, 1.0, d);
	float rim = smoothstep(0.90, 1.02, d) * (1.0 - smoothstep(1.02, 1.22, d));
	float lugs = smoothstep(0.35, 0.65, fract(p.y * 7.0 + 0.25 * step(0.5, fract(p.x * 3.0))));
	// Compacted sole: darker blue-grey, with the inner wall of the print in its own shadow so it reads in daylight
	float wall = smoothstep(0.50, 0.94, d) * sole;
	vec3 pressed = vec3(0.40, 0.46, 0.55) * mix(0.72, 1.0, lugs) * (1.0 - 0.38 * wall);
	ALBEDO = mix(pressed, vec3(0.93, 0.95, 0.98), rim);
	ROUGHNESS = 0.72;
	ALPHA = clamp(sole * mix(0.80, 0.66, lugs) + rim * 0.38, 0.0, 1.0) * fade;
}
"""


func _ensure_snow_fx_assets() -> void:
	if _snow_puff_tex == null:
		var grad := Gradient.new()
		grad.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		grad.colors = PackedColorArray([Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.42), Color(1, 1, 1, 0.0)])
		var gt := GradientTexture2D.new()
		gt.gradient = grad
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 64
		gt.height = 64
		_snow_puff_tex = gt
	if _boot_print_shader == null:
		_boot_print_shader = Shader.new()
		_boot_print_shader.code = _BOOT_PRINT_SHADER_CODE


func _preload_flashlight_click() -> void:
	if _sfx_flashlight_click == null and ResourceLoader.exists("res://assets/audio/flashlight_click.wav"):
		_sfx_flashlight_click = load("res://assets/audio/flashlight_click.wav")


## Boot-time snow FX: builds the full puff / boot-print pools (hidden) so the first courtyard step allocates
## nothing. warm_snow_fx() then shows one of each in front of the camera for the warmup frame (shader compile),
## and end_snow_fx_warmup() hides them again.
func prewarm_snow_fx(at: Vector3) -> void:
	if not is_inside_tree():
		return
	_ensure_snow_fx_assets()
	var web := OS.has_feature("web")
	var puff_cap := 16 if web else 44
	var print_cap := 10 if web else 24
	var guard := 0
	while _snow_puffs.size() < puff_cap and guard < 64:
		_spawn_snow_kick(at, Vector3.ZERO, 1.0)
		guard += 1
	guard = 0
	while _boot_prints.size() < print_cap and guard < 64:
		_stamp_boot_print(at, 0.0, 1.0)
		guard += 1
	end_snow_fx_warmup()


func warm_snow_fx(at: Vector3) -> void:
	prewarm_snow_fx(at)
	_spawn_snow_kick(at, Vector3.ZERO, 0.5)
	_stamp_boot_print(at, 0.0, 1.0)
	for e: Dictionary in _snow_puffs:
		var mat := e.get("mat") as StandardMaterial3D
		if mat:
			mat.albedo_color.a = 0.4


func end_snow_fx_warmup() -> void:
	for e: Dictionary in _snow_puffs:
		var node := e.get("node") as MeshInstance3D
		if is_instance_valid(node):
			node.visible = false
		e["age"] = 99.0
	for e: Dictionary in _boot_prints:
		var node := e.get("node") as MeshInstance3D
		if is_instance_valid(node):
			node.visible = false
		e["age"] = 999.0


func _snow_step_fx(is_land: bool) -> void:
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length_squared() > 0.001 else Vector3.FORWARD
	var right := global_transform.basis.x
	right.y = 0.0
	right = right.normalized() if right.length_squared() > 0.001 else Vector3.RIGHT
	var foot := global_position + right * (0.11 * step_side)
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	var amount := 2.2 if is_land else (1.5 if is_sprinting else (0.55 if is_crouching else 0.9))
	_spawn_snow_kick(foot, hv, amount)
	if not is_land:
		var yaw := atan2(hv.x, hv.z) if hv.length_squared() > 0.04 else atan2(fwd.x, fwd.z)
		_stamp_boot_print(foot, yaw, step_side)


## Burst of powdery snow spray kicked up from the boot (bigger when sprinting / landing).
func _spawn_snow_kick(at: Vector3, hvel: Vector3, amount: float) -> void:
	if not is_inside_tree():
		return
	_ensure_snow_fx_assets()
	var web := OS.has_feature("web")
	var cap := 16 if web else 44
	var n := int(round((3.0 if web else 6.0) * amount))
	var base_y := _snow_surface_y(at.x, at.z)
	var gy := at.y if is_nan(base_y) else clampf(base_y, at.y - 0.25, at.y + 0.3)
	for _k in range(n):
		var e: Dictionary
		if _snow_puffs.size() >= cap:
			e = _snow_puffs.pop_front()
		else:
			var mat := StandardMaterial3D.new()
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			mat.billboard_keep_scale = true
			mat.albedo_texture = _snow_puff_tex
			mat.albedo_color = Color(0.92, 0.94, 0.98, 0.0)
			mat.roughness = 1.0
			mat.disable_receive_shadows = true
			var qm := QuadMesh.new()
			qm.size = Vector2(0.22, 0.22)
			qm.material = mat
			var mi := MeshInstance3D.new()
			mi.mesh = qm
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.layers = 1
			_fx_parent().add_child(mi)
			e = {"node": mi, "mat": mat}
		var node := e.get("node") as MeshInstance3D
		if not is_instance_valid(node):
			continue
		var spray := hvel * randf_range(0.18, 0.42) + Vector3(randf_range(-0.55, 0.55), randf_range(0.55, 1.35) * (0.8 + 0.3 * amount), randf_range(-0.55, 0.55))
		node.global_position = Vector3(at.x + randf_range(-0.08, 0.08), gy + 0.04, at.z + randf_range(-0.08, 0.08))
		node.visible = true
		e["vel"] = spray
		e["age"] = 0.0
		e["life"] = randf_range(0.45, 0.85) * (1.0 + 0.25 * amount)
		e["size0"] = randf_range(0.55, 0.95) * (0.75 + 0.25 * amount)
		e["peak_a"] = randf_range(0.38, 0.62)
		_snow_puffs.append(e)


## Pressed dark boot print on the snow (pooled: 24 desktop / 10 WebGL2), fading out over BOOT_PRINT_FADE seconds.
func _stamp_boot_print(at: Vector3, yaw: float, side: float) -> void:
	if not is_inside_tree():
		return
	_ensure_snow_fx_assets()
	var cap := 10 if OS.has_feature("web") else 24
	var e: Dictionary
	if _boot_prints.size() >= cap:
		e = _boot_prints.pop_front()
	else:
		var mat := ShaderMaterial.new()
		mat.shader = _boot_print_shader
		mat.render_priority = -3
		var pm := PlaneMesh.new()
		pm.size = Vector2(0.13, 0.31)
		pm.subdivide_width = 2
		pm.subdivide_depth = 4
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.material_override = mat
		mi.extra_cull_margin = 0.6
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.layers = 1
		_fx_parent().add_child(mi)
		e = {"node": mi, "mat": mat}
	var node := e.get("node") as MeshInstance3D
	var mat2 := e.get("mat") as ShaderMaterial
	if not is_instance_valid(node) or mat2 == null:
		return
	node.global_position = at
	node.rotation = Vector3(0.0, yaw, 0.0)
	node.visible = true
	mat2.set_shader_parameter("side", 1.0 if side >= 0.0 else -1.0)
	mat2.set_shader_parameter("fade", 1.0)
	mat2.set_shader_parameter("snow_conform", 1.0)
	mat2.set_shader_parameter("conform_lift", 0.02)
	e["age"] = 0.0
	_boot_prints.append(e)


func _update_snow_fx(delta: float) -> void:
	for e: Dictionary in _snow_puffs:
		var node := e.get("node") as MeshInstance3D
		if not is_instance_valid(node) or not node.visible:
			continue
		var age := float(e.get("age", 0.0)) + delta
		e["age"] = age
		var life := float(e.get("life", 0.6))
		if age >= life:
			node.visible = false
			continue
		var v: Vector3 = e["vel"]
		v.y -= 3.2 * delta # light powder: drag-dominated fall
		v *= exp(-delta * 3.4)
		e["vel"] = v
		node.global_position += v * delta
		var u := age / life
		var sc := float(e.get("size0", 0.7)) * lerpf(0.55, 1.7, sqrt(u))
		node.scale = Vector3(sc, sc, sc)
		var mat := e.get("mat") as StandardMaterial3D
		if mat:
			mat.albedo_color.a = float(e.get("peak_a", 0.5)) * smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.45, 1.0, u))
	for e: Dictionary in _boot_prints:
		var node := e.get("node") as MeshInstance3D
		if not is_instance_valid(node) or not node.visible:
			continue
		var age := float(e.get("age", 0.0)) + delta
		e["age"] = age
		if age >= BOOT_PRINT_FADE:
			node.visible = false
			continue
		var mat := e.get("mat") as ShaderMaterial
		if mat:
			mat.set_shader_parameter("fade", 1.0 - smoothstep(BOOT_PRINT_FADE * 0.45, BOOT_PRINT_FADE, age))


func _clear_snow_fx() -> void:
	for e: Dictionary in _snow_puffs:
		if is_instance_valid(e.get("node")):
			(e["node"] as Node).queue_free()
	for e: Dictionary in _boot_prints:
		if is_instance_valid(e.get("node")):
			(e["node"] as Node).queue_free()
	_snow_puffs.clear()
	_boot_prints.clear()


func _physics_process(delta: float) -> void:
	_update_casings(delta)
	_update_snow_fx(delta)
	_update_arrows(delta)
	_update_grenades(delta)
	_update_hazards(delta)
	_update_flame_jets(delta)
	_update_flame_embers(delta)
	_update_flamethrower_audio_and_pilot(delta)
	_update_rockets(delta)
	if _flame_pool_cd > 0.0:
		_flame_pool_cd = maxf(0.0, _flame_pool_cd - delta)
	if _flame_hit_tick_cd > 0.0:
		_flame_hit_tick_cd = maxf(0.0, _flame_hit_tick_cd - delta)
	if _grenade_cd > 0.0:
		_grenade_cd = maxf(0.0, _grenade_cd - delta)
	_update_grenade_throw(delta)
	if _melee_parry_hold > 0.0:
		_melee_parry_hold = maxf(0.0, _melee_parry_hold - delta)
	if _melee_combo_reset > 0.0:
		_melee_combo_reset = maxf(0.0, _melee_combo_reset - delta)
		if _melee_combo_reset <= 0.0:
			_melee_combo_idx = 0
	if _shove_cd > 0.0:
		_shove_cd = maxf(0.0, _shove_cd - delta)
	_tick_slowmo()
	_update_thrown_melee(delta)
	if _melee_block_cd > 0.0:
		_melee_block_cd = maxf(0.0, _melee_block_cd - delta)
	if _melee_blocking:
		_melee_block_elapsed += delta
		if current_weapon != 3 or dead:
			stop_melee_block()
	if _melee_counter_window > 0.0:
		_melee_counter_window = maxf(0.0, _melee_counter_window - delta)
		if _melee_counter_window <= 0.0 and not _melee_is_counter:
			_melee_counter_target = null
	if _melee_tap_buffer > 0.0:
		_melee_tap_buffer = maxf(0.0, _melee_tap_buffer - delta)
	if not dead:
		_tick_stamina(delta)
	if grab_immunity > 0.0:
		grab_immunity = maxf(0.0, grab_immunity - delta)
	if slow_timer > 0.0:
		slow_timer = maxf(0.0, slow_timer - delta)
		if slow_timer <= 0.0:
			slow_mult = 1.0
	_spread_bloom = maxf(0.0, _spread_bloom - delta * 2.6)
	if deterministic_camera or dead or not input_enabled:
		return

	# Regenerating health: 5 s after the last hit, recover steadily (never while a zombie has hold of you)
	if regen_delay > 0.0:
		regen_delay = maxf(0.0, regen_delay - delta)
	elif health < max_health and grabbed_by == null:
		health = minf(max_health, health + (18.0 if perks.has("adrenal") else 13.0) * delta)
	_update_grab(delta)

	is_crouching = Input.is_action_pressed("crouch")
	if ads_lockout > 0.0:
		ads_lockout -= delta
	var holding_melee := bool(WEAPONS[current_weapon].get("is_melee", false))
	var throwing := is_grenade_throwing()
	var can_ads := not holding_melee and not _quick_melee_active and not throwing
	is_ads = can_ads and Input.is_action_pressed("aim") and not is_reloading and ads_lockout <= 0.0
	var iv := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	# Guard / parry always wins over sprint: Shift+W while blocking must never drop the weapon into low-ready
	is_sprinting = Input.is_action_pressed("sprint") and not is_crouching and not is_ads and not is_reloading and _burst_remaining <= 0 and iv.length() > 0.1 and iv.y < 0.35 and grabbed_by == null and not _melee_charging and not _melee_blocking and not throwing
	if is_sprinting and _bow_drawing:
		cancel_bow_draw(true)

	var basis_fwd := -global_transform.basis.z
	var basis_right := global_transform.basis.x
	var move_dir := (basis_right * iv.x - basis_fwd * iv.y).normalized()
	var spd := 2.4 if is_crouching else (6.2 if is_sprinting else (2.7 if is_ads else 4.1))
	if holding_melee and not is_crouching:
		spd *= 1.06
	if is_sprinting and perks.has("adrenal"):
		spd *= 1.10
	if is_sprinting and perks.has("staminup"):
		spd *= 1.22
	if _melee_charging:
		spd *= 0.62
	if _melee_blocking:
		spd *= 0.70
	if grabbed_by != null:
		spd *= 0.16
	spd *= slow_mult

	var accel := 10.5 if is_on_floor() else 3.2
	velocity.x = lerp(velocity.x, move_dir.x * spd, delta * accel)
	velocity.z = lerp(velocity.z, move_dir.z * spd, delta * accel)
	if _melee_lunge_timer > 0.0:
		_melee_lunge_timer = maxf(0.0, _melee_lunge_timer - delta)
		velocity.x += _melee_lunge_vel.x
		velocity.z += _melee_lunge_vel.z
	if _ext_vel.length_squared() > 0.01:
		velocity.x += _ext_vel.x
		velocity.z += _ext_vel.z
		_ext_vel = _ext_vel.lerp(Vector3.ZERO, minf(1.0, delta * 7.5))
	else:
		_ext_vel = Vector3.ZERO

	if Input.is_action_just_pressed("jump"):
		_jump_buffer = 0.12
	elif _jump_buffer > 0.0:
		_jump_buffer = maxf(0.0, _jump_buffer - delta)
	if not is_on_floor():
		velocity.y -= 18.0 * delta
		_pre_land_vy = minf(_pre_land_vy, velocity.y)
		_was_on_floor = false
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
	else:
		if not _was_on_floor and _pre_land_vy < -2.2:
			var imp := clampf(-_pre_land_vy / 9.5, 0.08, 0.42)
			trauma = minf(1.0, trauma + imp * 0.38)
			_land_dip = minf(0.08, imp * 0.11)
			_bodycam_land_impulse(imp)
			_play_surface_footstep(true)
			if perks.has("blastshield") and _pre_land_vy < -7.2:
				# Blast Shield: a high fall slams down as a concussive shockwave
				_blastshield_shockwave(global_position, clampf((-_pre_land_vy - 7.2) / 6.0 + 0.6, 0.6, 1.3))
		_was_on_floor = true
		_pre_land_vy = 0.0
		velocity.y = 0.0
		_coyote_timer = 0.11
	# Buffered jump with coyote time: a press slightly early or slightly late still jumps
	if _jump_buffer > 0.0 and _coyote_timer > 0.0 and grabbed_by == null:
		_jump_buffer = 0.0
		_coyote_timer = 0.0
		velocity.y = 5.4
		floor_snap_length = 0.0
	elif is_on_floor() and velocity.y <= 0.0:
		floor_snap_length = 0.45

	move_and_slide()

	if Input.is_action_just_pressed("flashlight"):
		toggle_flashlight()
	if Input.is_action_just_pressed("reload") and not throwing:
		if holding_melee and equipped_melee_id != "":
			trigger_melee_throw()
		else:
			start_reload()
	if Input.is_action_just_pressed("melee") and (not throwing or grabbed_by != null):
		if grabbed_by != null:
			struggle_against_grab()
		elif holding_melee:
			trigger_shove()
		else:
			trigger_melee()

	_update_melee_swing(delta)

	# Single authoritative simulation clock for reloads + firing + shell-cancel!
	if is_reloading:
		_update_reload(delta)

	if _burst_remaining > 0 and not is_reloading and not dead and _melee_timer <= 0.0:
		_burst_timer -= delta
		if _burst_timer <= 0.0:
			_burst_remaining -= 1
			if ammo_in_mag[current_weapon] > 0:
				fire_weapon(true)
				if _burst_remaining > 0:
					_burst_timer = float(WEAPONS[current_weapon].get("burst_interval", 0.058))
			else:
				_burst_remaining = 0
	if fire_cd > 0.0:
		fire_cd -= delta
	if _fire_buffer_timer > 0.0:
		_fire_buffer_timer = maxf(0.0, _fire_buffer_timer - delta)

	var w: Dictionary = WEAPONS[current_weapon]
	var is_auto := bool(w["auto"])
	var just_fire := Input.is_action_just_pressed("fire")
	if just_fire and not is_auto and not bool(w.get("is_bow", false)):
		_fire_buffer_timer = 0.22
	var wants_fire := Input.is_action_pressed("fire") if is_auto else (just_fire or _fire_buffer_timer > 0.0)
	if throwing:
		wants_fire = false
	elif bool(w.get("is_melee", false)):
		# LMB tap: three-hit combo. Hold LMB >= 0.22 s: charge the heavy, release to unleash.
		# RMB held: active guard (first 0.28 s is the perfect-parry window). LMB in a counter window: counter-attack.
		# RMB always wins: it drops a held heavy charge instantly and cuts a swing's follow-through once the edge has
		# finished its live window, so a reflex parry is never eaten by recovery frames. A quick tap still runs the full
		# parry sweep (_melee_parry_hold) before the guard drops.
		var lmb_down := Input.is_action_pressed("fire")
		var want_guard := Input.is_action_pressed("aim") and grabbed_by == null and equipped_melee_id != ""
		if want_guard and not _melee_blocking and _melee_block_cd <= 0.0:
			if _melee_timer > 0.10 and _melee_swing_cancellable():
				_cancel_melee_swing_for_guard()
			if _melee_timer <= 0.10:
				start_melee_block(true)
		elif _melee_blocking and _melee_block_from_input and not want_guard and _melee_parry_hold <= 0.0:
			stop_melee_block()
		if just_fire:
			_fire_buffer_timer = 0.0
			if grabbed_by != null:
				struggle_against_grab()
			elif _melee_counter_window > 0.0 and trigger_melee_counter():
				_lmb_pending = false
			elif not _melee_blocking:
				_lmb_pending = true
				_lmb_hold = 0.0
		if _lmb_pending:
			if lmb_down and not _melee_blocking:
				_lmb_hold += delta
				if _lmb_hold >= 0.22 and _melee_timer <= 0.10:
					_lmb_pending = false
					_melee_charging = true
					_melee_charge = 0.0
			else:
				_lmb_pending = false
				if not _melee_blocking and not trigger_melee(false):
					_melee_tap_buffer = 0.30
		elif _melee_tap_buffer > 0.0 and not _melee_blocking and _melee_timer <= 0.08:
			if trigger_melee(false):
				_melee_tap_buffer = 0.0
		if _melee_charging:
			var m_ch: Dictionary = MELEE_CATALOG.get(equipped_melee_id, MELEE_CATALOG["knife"])
			_melee_charge = minf(1.0, _melee_charge + delta / maxf(float(m_ch.get("charge", 0.45)), 0.05))
			if not lmb_down or _melee_blocking or grabbed_by != null:
				_melee_charging = false
				if not _melee_blocking and grabbed_by == null:
					trigger_melee(true)
		wants_fire = false
	elif _melee_charging:
		_melee_charging = false
		_melee_charge = 0.0
	if bool(w.get("is_bow", false)):
		if not throwing:
			_update_bow_input(delta)
		wants_fire = false
	# Interruptible shell/round-by-round reload cancel for M870 (2), Benelli M4 (9), and Springfield (7)!
	var is_shell_gun := (current_weapon == 2 or current_weapon == 9 or current_weapon == 7)
	if is_reloading and is_shell_gun and ammo_in_mag[current_weapon] > 0 and wants_fire:
		reload_cancel_req = true
		_shotgun_fire_on_cancel = true
		_fire_buffer_timer = 0.30
	if wants_fire and fire_cd <= 0.0 and not is_reloading and _melee_timer <= 0.0 and not throwing:
		# If weapon had an interrupted empty reload and is still unchambered, finish reload/chambering instead of firing!
		if not weapon_chambered[current_weapon] and ammo_in_mag[current_weapon] > 0:
			start_reload()
			_fire_buffer_timer = 0.0
		else:
			if _sprint_blend > 0.25 and _sprint_out_timer <= 0.0:
				# Sprint-to-fire: the weapon has to swing up out of the run before it can shoot; how long that takes follows
				# its weight (pistol / revolver 0.14, MP5 0.16, rifles 0.19, shotguns 0.22, M249 / M2 / RPG 0.30 s)
				match _weapon_weight_class(current_weapon):
					0:
						_sprint_out_timer = 0.14
					1:
						_sprint_out_timer = 0.16
					3:
						_sprint_out_timer = 0.22
					4:
						_sprint_out_timer = 0.30
					_:
						_sprint_out_timer = 0.19
				_vm_spring_rv += Vector3(0.10, 0.0, -0.05) * _weapon_weight_k(current_weapon) * _sprint_blend
				if not is_auto:
					_fire_buffer_timer = maxf(_fire_buffer_timer, _sprint_out_timer + 0.08)
			if _sprint_out_timer <= 0.0:
				_fire_buffer_timer = 0.0
				fire_weapon()
	elif not wants_fire and fire_cd < 0.0:
		fire_cd = 0.0
	if _sprint_out_timer > 0.0:
		_sprint_out_timer = maxf(0.0, _sprint_out_timer - delta)

	if Input.is_action_just_pressed("interact"):
		# World interactables first, then yanking a thrown weapon back, then a stomp on whatever is at your feet
		if get_looked_interactable() != null:
			try_interact()
		elif not try_retrieve_thrown(false):
			if current_weapon == 3 and _find_stomp_target() != null:
				trigger_shove()
			else:
				try_interact()


func _process(delta: float) -> void:
	_update_concussion(delta / maxf(Engine.time_scale, 0.05))
	_tick_slowmo()
	if deterministic_camera:
		_update_melee_blood(0.0)
		_update_flashlight_and_iris(delta)
		_update_napalm_ribbon(delta)
		return
	# Real-time decay for the melee juice (unaffected by the hit slow-mo)
	var rdt := delta / maxf(Engine.time_scale, 0.05)
	parry_flash = maxf(0.0, parry_flash - rdt * 2.6)
	blood_splash = maxf(0.0, blood_splash - rdt * 0.85)
	_update_melee_blood(delta)
	# Guard raises fast (30/s) and drops slower; the pose itself is eased once (1 - (1 - g)^2), never squared
	var guard_up := _melee_blocking and current_weapon == 3 and not _quick_melee_active
	_melee_guard_pose = lerpf(_melee_guard_pose, 1.0 if guard_up else 0.0, 1.0 - exp(-rdt * (30.0 if guard_up else 13.0)))
	_melee_guard_brace = 1.0 - pow(1.0 - clampf(_melee_guard_pose, 0.0, 1.0), 2.0)
	if _melee_hitstop_timer <= 0.0:
		_melee_parry_whip = maxf(0.0, _melee_parry_whip - rdt / 0.34)
		_guard_jolt = lerpf(_guard_jolt, 0.0, 1.0 - exp(-delta * 9.0))
	_kick_tilt = lerpf(_kick_tilt, 0.0, 1.0 - exp(-delta * 7.5))
	_stomp_drop = lerpf(_stomp_drop, 0.0, 1.0 - exp(-delta * 6.0))

	# Smooth muzzle exponential decay & 2-frame flash cooling
	# The frame being built right now is the first one drawn since the shot: it shows the flash rig, the muzzle light
	# and the sensor kick at full strength. Without this a 30 fps frame decayed the light by 86 % and expired the
	# 36 ms flash card before it was ever rendered.
	var shot_frame := _muzzle_hold
	_muzzle_hold = false
	_flash_shadow_boost = maxf(0.0, _flash_shadow_boost - (0.0 if shot_frame else delta * 24.0))
	if shot_frame:
		pass
	elif muzzle_elapsed < 0.065:
		muzzle_elapsed += delta
		var e := muzzle_peak_e * exp(-muzzle_elapsed / 0.017) if muzzle_elapsed < 0.060 else 0.0
		var active := e > 0.01
		if not _is_compat_renderer:
			muzzle_light.visible = active
			muzzle_vm_light.visible = active
		muzzle_light.light_energy = e
		muzzle_vm_light.light_energy = minf(e * 0.38, 1.25)
	else:
		muzzle_light.light_energy = 0.0
		muzzle_vm_light.light_energy = 0.0
		if not _is_compat_renderer:
			muzzle_light.visible = false
			muzzle_vm_light.visible = false

	if muzzle_flash_timer > 0.0 and not shot_frame:
		muzzle_flash_timer -= delta
		var cool := clampf(1.0 - muzzle_flash_timer / 0.036, 0.0, 1.0)
		for fm in _flash_mats:
			fm.set_shader_parameter("cool_t", cool)
		if muzzle_flash_timer <= 0.0 and muzzle_flash_rig:
			muzzle_flash_rig.visible = false

	if _barrel_heat_timer > 0.0 and muzzle_smoke:
		_barrel_heat_timer -= delta
		_barrel_heat_step -= delta
		if _barrel_heat_step <= 0.0:
			if not _heat_wisps.is_empty():
				_barrel_heat_step = 0.26
				var wisp := _heat_wisps[_heat_wisp_index]
				_heat_wisp_index = (_heat_wisp_index + 1) % _heat_wisps.size()
				wisp.restart()
				wisp.emitting = true
			else:
				_barrel_heat_step = 0.16
				var hv := Vector3(randf_range(-0.08, 0.08), randf_range(0.28, 0.45), randf_range(-0.08, 0.08))
				muzzle_smoke.emit_particle(muzzle_smoke.global_transform, hv, Color.WHITE, Color.WHITE, GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_VELOCITY)

	damage_flash = maxf(0.0, damage_flash - delta * 1.4)
	damage_invuln = maxf(0.0, damage_invuln - delta)
	hit_glitch = maxf(0.0, hit_glitch - delta * 1.9)
	hit_ca_boost = maxf(0.0, hit_ca_boost - delta * 0.08)

	if dead:
		head.position.y = lerp(head.position.y, 0.28, delta * 4.0)
		head.position.x = lerpf(head.position.x, 0.0, 1.0 - exp(-delta * 6.0))
		head.rotation.z = lerp(head.rotation.z, 0.65, delta * 3.0)
		_head_base_y = head.position.y
		_update_napalm_ribbon(delta)
		return

	# Compute yaw angular speed for subtle CMOS rolling shutter
	var d_yaw := yaw - _last_yaw
	_last_yaw = yaw
	yaw_vel = lerpf(yaw_vel, d_yaw / maxf(delta, 0.001), 1.0 - exp(-delta * 18.0))

	if not input_enabled:
		_update_flashlight_and_iris(delta)
		_update_napalm_ribbon(delta)
		return

	# Torso camera catches up with the free-aim wrists before the body yaw is applied
	_update_free_aim(delta)
	_update_lean(delta)
	_update_inspect(delta)
	_step_bodycam_springs(delta)
	rotation.y = yaw

	# Trauma noise shake
	trauma = maxf(0.0, trauma - delta * 2.1)
	var shake := trauma * trauma
	var t_now := Time.get_ticks_msec() * 0.001
	var shake_p := _noise.get_noise_1d(t_now * 19.0) * 0.042 * shake
	var shake_y := _noise.get_noise_1d(t_now * 23.0 + 40.0) * 0.036 * shake
	var shake_r := _noise.get_noise_1d(t_now * 29.0 + 90.0) * 0.055 * shake

	# Distance-based footstep cadence & head dip
	var iv := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var horiz_spd := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and horiz_spd > 0.35:
		var stride := 1.65 if is_crouching else (2.65 if is_sprinting else 2.15)
		bob_phase += (horiz_spd * delta / stride) * PI
		step_dist += horiz_spd * delta
		if step_dist >= stride:
			step_dist -= stride
			step_side *= -1.0
			# The heel-strike springs carry most of the step now; the legacy dip / roll / trauma stay as a light seasoning
			step_roll_impulse = step_side * (0.007 if is_sprinting else 0.003)
			_land_dip = maxf(_land_dip, 0.010 if is_sprinting else 0.004)
			trauma = minf(1.0, trauma + (0.030 if is_sprinting else 0.008))
			_bodycam_footstep_impulse()
			_play_surface_footstep(false)
	else:
		bob_phase += delta * 1.3

	# Torso inertia: accelerating / braking pitches the chest-cam and surges the weapon against its sling (local space)
	var local_vel := global_transform.basis.inverse() * Vector3(velocity.x, 0.0, velocity.z)
	var lin_acc := ((local_vel - _last_local_vel) / maxf(delta, 0.001)).limit_length(70.0)
	_last_local_vel = local_vel
	_vm_spring_v += Vector3(-lin_acc.x * 0.028, 0.0, -lin_acc.z * 0.022) * delta
	_cam_spring_rot_vel.x += -lin_acc.z * 0.040 * delta
	_cam_spring_rot_vel.z += lin_acc.x * 0.020 * delta
	# Lens settle on quick flicks: turning rolls the chest rig a touch and it rings down when the turn stops
	_cam_spring_rot_vel.z -= clampf(yaw_vel, -9.0, 9.0) * 0.85 * delta

	# Layered breathing (rate and depth climb with exertion) + low-HP / low-stamina heartbeat pulse (smooth, never jitter)
	var exert := clampf(maxf(1.0 - stamina / maxf(max_stamina, 1.0), _sprint_blend * 0.6), 0.0, 1.0)
	var hurt := 1.0 - smoothstep(0.18, 0.42, health / maxf(max_health, 1.0))
	_breath_phase = fmod(_breath_phase + delta * TAU * lerpf(0.24, 0.62, exert), TAU * 64.0)
	var breath_w := sin(_breath_phase) + 0.34 * sin(_breath_phase * 2.0 + 0.6) + 0.12 * sin(_breath_phase * 3.0 + 1.7)
	var breath_amp := lerpf(1.0, 2.6, exert) * lerpf(1.0, 0.45, clampf(_ads_blend, 0.0, 1.0))
	var heart_amt := maxf(hurt, smoothstep(0.30, 0.05, stamina / maxf(max_stamina, 1.0)) * 0.7)
	var heart := 0.0
	if heart_amt > 0.001:
		_heart_phase = fmod(_heart_phase + delta * lerpf(1.35, 2.25, heart_amt), 1.0)
		var hp0 := _heart_phase
		var hp1 := _heart_phase - 0.17
		heart = (exp(-hp0 * hp0 / 0.0016) + 0.62 * exp(-hp1 * hp1 / 0.0016)) * heart_amt
	var breath_pos_y := breath_w * 0.0034 * breath_amp
	var breath_pitch := breath_w * 0.0026 * breath_amp + heart * 0.0022
	var lean_dist := _lean_cur * LEAN_DIST * _lean_clear
	var lean_roll := -_lean_cur * LEAN_ROLL * lerpf(0.55, 1.0, _lean_clear)
	# Looking the weapon over: the chest lens dips a touch with the shoulders and eases back as the clip winds down
	var inspect_look := 0.045 * smoothstep(0.0, 1.0, _inspect_env)

	step_roll_impulse = lerpf(step_roll_impulse, 0.0, 1.0 - exp(-delta * 12.0))
	hit_roll_kick = lerpf(hit_roll_kick, 0.0, 1.0 - exp(-delta * 10.0))
	hit_pitch_kick = lerpf(hit_pitch_kick, 0.0, 1.0 - exp(-delta * 10.0))
	_land_dip = lerpf(_land_dip, 0.0, 1.0 - exp(-delta * 14.0))
	recoil_roll = lerpf(recoil_roll, 0.0, 1.0 - exp(-delta * 18.0))
	recoil_fov = lerpf(recoil_fov, 0.0, 1.0 - exp(-delta * 18.0))
	if not shot_frame:
		# Two-stage iris: the hard 1-frame sensor strobe of a shot collapses fast, the soft tail recovers slowly
		exposure_kick = lerpf(exposure_kick, 0.0, 1.0 - exp(-delta * (30.0 if exposure_kick > 0.15 else 11.5)))
	# Chest-mount bodycam harness micro-inertia: subtle asymmetric shoulder strap settle during footsteps & quick turns
	var want_hp := clampf(-velocity.y * 0.004 - absf(sin(bob_phase)) * (0.0045 if is_sprinting else 0.0016), -0.035, 0.035)
	var want_hr := clampf(-yaw_vel * 0.0085 + cos(bob_phase) * (0.006 if is_sprinting else 0.002), -0.045, 0.045)
	_harness_pitch = lerpf(_harness_pitch, want_hp, 1.0 - exp(-delta * 10.0))
	_harness_roll = lerpf(_harness_roll, want_hr, 1.0 - exp(-delta * 9.0))

	# ADS subtle breathing micro-sway
	var ads_sway_amp := (0.5 if is_crouching else 1.0) * (1.8 if horiz_spd > 0.4 else 1.0) * (0.6 if perks.has("deadshot") else 1.0)
	var breath_x := (sin(t_now * 1.37) * 0.0022 + sin(t_now * 2.41) * 0.0011) * ads_sway_amp * _ads_blend
	var breath_y := (cos(t_now * 1.73) * 0.0018 + sin(t_now * 2.91) * 0.0009) * ads_sway_amp * _ads_blend

	var bob_amp := (0.042 if is_sprinting else 0.022) if horiz_spd > 0.35 else 0.005
	# Stomp: the view drops and pitches down onto the boot; kicks lean the camera into the blow
	var stomp_k := sin(clampf(_stomp_drop, 0.0, 1.0) * PI * 0.5)
	var rb := real_bodycam_mode # deterministic_camera already returned above
	var stand_h := (RB_CAM_CROUCH if is_crouching else RB_CAM_STAND) if rb else (1.05 if is_crouching else 1.56)
	var target_h := stand_h - _land_dip - 0.13 * stomp_k - 0.055 * absf(_lean_cur)
	# A low pelvis sine stays underneath (the body really does rise and fall), the heel-strike springs give it the punch
	_head_base_y = lerpf(_head_base_y, target_h + sin(bob_phase * 2.0) * bob_amp * 0.42, 1.0 - exp(-delta * 15.0))
	# Chest harness sits a hair right of the sternum (eases in / out when BODYCAM MODE is switched live)
	_rb_sternum = lerpf(_rb_sternum, RB_STERNUM_X if rb else 0.0, 1.0 - exp(-delta * 8.0))
	head.position = Vector3(lean_dist + _rb_sternum + _cam_spring_pos.x, _head_base_y + _cam_spring_pos.y + breath_pos_y, _cam_spring_pos.z)
	_grenade_camera_offsets(_grenade_vis_time())
	_update_reload_cam_spring(delta)
	head.rotation.x = clampf(pitch + recoil_vel.y + hit_pitch_kick + shake_p + breath_y + _harness_pitch - 0.30 * stomp_k - 0.045 * _kick_tilt + _grenade_cam_p + _rl_cam_rot.x + _cam_spring_rot.x + breath_pitch + _rec_rot.x * 0.10 - inspect_look, -1.42, 1.42)
	head.rotation.y = shake_y + breath_x + _rl_cam_rot.y + _cam_spring_rot.y
	# Smooth base roll separately so hit_roll_kick NEVER accumulates across render frames!
	# Real bodycam: the unstabilised chest harness rolls ~1.85x harder on turns, heel strikes, recoil and hits
	var roll_k := RB_ROLL_K if rb else 1.0
	_base_head_roll = lerpf(_base_head_roll, -iv.x * 0.048 + sin(bob_phase) * bob_amp * 0.34 + (step_roll_impulse + _harness_roll) * roll_k, 1.0 - exp(-delta * 12.0))
	head.rotation.z = _base_head_roll + (hit_roll_kick + _cam_spring_rot.z) * roll_k + shake_r + 0.055 * _kick_tilt + _grenade_cam_r + _rl_cam_rot.z + lean_roll + _rec_rot.z * 0.22 * roll_k
	# Guard brace: a slight protective roll of the view toward the raised weapon
	camera_mount.rotation.z = lerpf(-0.061, -0.042, _ads_blend) + recoil_roll * roll_k + 0.022 * (_melee_guard_brace if current_weapon == 3 else 0.0)
	# Lens pitch / roll rates for the rolling shutter (head + harness + recoil, everything the sensor actually does)
	var lens_p := head.rotation.x
	var lens_r := head.rotation.z + camera_mount.rotation.z
	var inv_dt := 1.0 / maxf(delta, 0.001)
	pitch_vel = lerpf(pitch_vel, clampf((lens_p - _last_lens_pitch) * inv_dt, -12.0, 12.0), 1.0 - exp(-delta * 18.0))
	roll_vel = lerpf(roll_vel, clampf((lens_r - _last_lens_roll) * inv_dt, -12.0, 12.0), 1.0 - exp(-delta * 18.0))
	_last_lens_pitch = lens_p
	_last_lens_roll = lens_r

	# Reloads & Bow re-nock advance in _physics_process; smoothly relax offsets when idle
	if not is_reloading and not (current_weapon == 4 and _bow_nock_timer > 0.0):
		reload_pos_off = reload_pos_off.lerp(Vector3.ZERO, 1.0 - exp(-delta * 14.0))
		reload_rot_off = reload_rot_off.lerp(Vector3.ZERO, 1.0 - exp(-delta * 14.0))

	_update_weapon_mechanics(delta)
	_inspect_pose_parts()

	var want_sprint :=is_sprinting and not is_reloading and _burst_remaining <= 0 and _sprint_out_timer <= 0.0 and not _melee_blocking and _melee_parry_whip <= 0.0 and not is_grenade_throwing()
	_sprint_blend = lerpf(_sprint_blend, 1.0 if want_sprint else 0.0, 1.0 - exp(-delta * 11.0))
	if _last_want_sprint and not want_sprint and _sprint_blend > 0.35:
		# Sprint-to-ready: the weapon snaps up out of low-ready and overshoots the sight line a hair before settling
		var wk_s := _weapon_weight_k(current_weapon)
		_vm_spring_rv += Vector3(1.45, -0.35, -0.30) / wk_s
		_vm_spring_v += Vector3(0.0, 0.10, -0.06) / wk_s
		_cam_spring_rot_vel.x += 0.10
	_last_want_sprint = want_sprint

	sway_offset = sway_offset.lerp(Vector2.ZERO, 1.0 - exp(-delta * 9.0))
	recoil_vel = recoil_vel.lerp(Vector2.ZERO, 1.0 - exp(-delta * 12.0))
	recoil_z = lerpf(recoil_z, 0.0, 1.0 - exp(-delta * 15.0))

	var w: Dictionary = WEAPONS[current_weapon]
	var ads_p_eff: Vector3 = w["ads_pos"] as Vector3
	var has_added_optic := has_attachment(current_weapon, "optic") and not bool(w["has_holo"])
	if has_added_optic and is_instance_valid(holo_quad):
		# Zero aftermarket Red-Dot Optic dead-center to camera aim ray (ads_pos.y + holo_pos.y == 0.0)!
		ads_p_eff = Vector3(-holo_quad.position.x, -holo_quad.position.y, ads_p_eff.z)
	var hip_p: Vector3 = w["hip_pos"]
	var hip_r: Vector3 = w["hip_rot"]
	var rb_frame := rb and current_weapon != 3 and current_weapon != 4 and not bool(w.get("is_melee", false))
	if rb_frame:
		# Authentic Bodycam low-ready hipfire: low centred stance with subtle inward left pistol cant (~15 deg);
		# ADS raises decisively up to dead-center upright iron-sight / optic alignment pointing straight forward!
		var is_hg := _weapon_weight_class(current_weapon) == 0
		if is_hg:
			hip_p = Vector3(hip_p.x * 0.48, hip_p.y - 0.012, hip_p.z + 0.012)
			hip_r = hip_r + Vector3(-0.04, 0.025, 0.26)
			# Centered upright two-handed ADS: extends slightly forward with front sight post dead-on screen center!
			ads_p_eff = Vector3(ads_p_eff.x, ads_p_eff.y + 0.022, ads_p_eff.z - 0.022)
		else:
			hip_p = Vector3(hip_p.x * 0.42, hip_p.y - 0.026, hip_p.z)
			hip_r = hip_r + Vector3(0.0, 0.014, 0.08)
		if current_weapon == 16:
			# M2 wand carried low on the right hip: the nozzle sits ~8 deg right / 13 deg below the lens axis, so the
			# pressurised jet visibly crosses the frame from the lower right to the aim point instead of running
			# straight down the view axis (where it collapsed to a blob on the crosshair)
			var fh: Vector3 = w["hip_pos"]
			hip_p = Vector3(fh.x + 0.085, fh.y - 0.080, fh.z + 0.020)
			hip_r = (w["hip_rot"] as Vector3) + Vector3(0.035, -0.015, 0.04)
	var ads_r_eff: Vector3 = w["ads_rot"]
	if rb_frame and not has_added_optic and not bool(w["has_holo"]):
		# Iron sights with measured geometry: seat the true rear-notch -> front-vial line on the lens axis
		var sp := _rb_sight_pose(current_weapon, ads_p_eff.z)
		if not sp.is_empty():
			ads_p_eff = sp[0]
			ads_r_eff = sp[1]
	var base_pos: Vector3 = hip_p.lerp(ads_p_eff, _ads_blend)
	var base_rot: Vector3 = hip_r.lerp(ads_r_eff, _ads_blend)
	_vm_rest_rot = base_rot
	if is_instance_valid(holo_quad):
		var want_holo := (bool(w["has_holo"]) or has_attachment(current_weapon, "optic")) and not bool(w.get("is_melee", false)) and not _quick_melee_active and not is_reloading and sniper_scope_alpha < 0.92
		holo_quad.visible = want_holo
	if is_instance_valid(optic_hood):
		var want_hood := (has_attachment(current_weapon, "optic") or bool(w["has_holo"])) and not bool(w.get("is_melee", false)) and not _quick_melee_active and sniper_scope_alpha < 0.92
		optic_hood.visible = want_hood

	var sway_scale := lerpf(1.0, 0.18, _ads_blend) * (0.6 if perks.has("deadshot") else 1.0)
	# REAL BODYCAM ADS: the lens already breathes and bobs (and the aim with it); a second positional bob on the gun
	# alone would slide the sight picture off the bullet line by ~0.1 deg, so it fades out as the sights come up
	var bob_scale := sway_scale * ((1.0 - _ads_blend) if rb else 1.0)
	var low_ready_pos := Vector3(-0.048, -0.062, 0.038) * _sprint_blend
	var low_ready_rot := Vector3(-0.36, 0.34, 0.24) * _sprint_blend
	if _sprint_blend > 0.01:
		# Running arm swing: an asymmetric figure-8 locked to the stride (lateral at the step rate, vertical / pitch at
		# twice it), so the weapon rides the pumping arms instead of bobbing on a single sine
		var sp := _sprint_blend
		var s1 := sin(bob_phase)
		var c2 := cos(bob_phase * 2.0)
		low_ready_pos += Vector3(s1 * 0.019 + 0.004 * c2, -absf(cos(bob_phase)) * 0.015 + sin(bob_phase * 2.0 + 0.5) * 0.006, c2 * 0.007) * sp
		low_ready_rot += Vector3(sin(bob_phase * 2.0 + 0.4) * 0.050, s1 * 0.075, cos(bob_phase) * 0.070 + s1 * 0.018) * sp
	low_ready_pos += _insp_p
	low_ready_rot += _insp_r

	var pump_off_p := Vector3.ZERO
	var pump_off_r := Vector3.ZERO
	if shotgun_pump_timer > 0.0 and current_weapon == 2 and not is_reloading:
		var pt := clampf(1.0 - shotgun_pump_timer / 0.36, 0.0, 1.0)
		var pulse := sin(pt * PI)
		pump_off_p = Vector3(0.014, -0.026, 0.036) * pulse
		pump_off_r = Vector3(-0.14, 0.08, 0.24) * pulse

	var target_pos := base_pos + reload_pos_off + low_ready_pos + pump_off_p + Vector3(
		-sway_offset.x * 0.88 * sway_scale + cos(bob_phase) * bob_amp * 0.48 * bob_scale,
		-sway_offset.y * 0.68 * sway_scale + absf(sin(bob_phase)) * -bob_amp * 0.68 * bob_scale - _land_dip * 0.38,
		recoil_z
	)
	var target_rot := base_rot + reload_rot_off + low_ready_rot + pump_off_r + Vector3(
		recoil_vel.y * 0.55 - sway_offset.y * 1.6 * sway_scale,
		-sway_offset.x * 3.4 * sway_scale,
		sway_offset.x * 2.6 * sway_scale + (-iv.x * 0.068 * (lerpf(1.0, 0.12, _ads_blend) if rb else 1.0))
	)
	var melee_p := Vector3.ZERO
	var melee_r := Vector3.ZERO
	# Swing layer: drawn 1:1 (unfiltered) on top of the smoothed base. Wind-up eases back, the strike snaps through,
	# the follow-through hangs for a beat, then recovers. The hit test sweeps through this exact pose
	# (_melee_swing_pose), so the frame that freezes on contact shows the edge on the body.
	var sw_tp := Vector3.ZERO
	var sw_tr := Vector3.ZERO
	var swinging := _melee_timer > 0.0
	if swinging:
		var sw_pose := _melee_swing_pose(clampf(1.0 - _melee_timer / maxf(_melee_dur, 0.01), 0.0, 1.0))
		sw_tp = sw_pose[0]
		sw_tr = sw_pose[1]
		if not _vm_sw_live:
			# Swing start: the held pose (a charged heavy is already drawn back) becomes the swing layer's start, so
			# nothing doubles up or jumps on release
			_vm_sw_p = sw_tp
			_vm_sw_r = sw_tr
	_vm_sw_live = swinging
	if not swinging and _melee_charge_pose > 0.01 and current_weapon == 3:
		# Held heavy attack: the weapon draws back into its wound-up pose and trembles at full charge
		var mh: Dictionary = MELEE_CATALOG.get(equipped_melee_id, MELEE_CATALOG["knife"])
		var mvh: Dictionary = MELEE_MOVES.get(str(mh.get("heavy", "overhead")), MELEE_MOVES["overhead"])
		var cp := _melee_charge_pose
		var shake_c := (sin(t_now * 61.0) * 0.004 + sin(t_now * 43.0) * 0.003) * smoothstep(0.85, 1.0, cp)
		melee_p = (mvh["wp"] as Vector3) * cp + Vector3(shake_c, shake_c * 0.6, 0.0)
		melee_r = (mvh["wr"] as Vector3) * cp
	var guard_w := 0.0
	if current_weapon == 3 and not _quick_melee_active and (_melee_guard_brace > 0.003 or _melee_parry_whip > 0.0):
		# Active guard: each weapon snaps up into its own bold brace across the body (see MELEE_GUARD). A perfect parry
		# whips it outward in a hard deflect arc and recovers; a heavy blocked blow jolts it back toward the face.
		var gp := _melee_guard_brace
		if _melee_timer > 0.0:
			gp *= 1.0 - smoothstep(0.0, 0.3, 1.0 - _melee_timer / maxf(_melee_dur, 0.01))
		guard_w = gp
		var gspec: Array = MELEE_GUARD.get(equipped_melee_id, MELEE_GUARD["fire_axe"])
		var g_pos: Vector3 = gspec[0]
		var g_rot: Vector3 = gspec[1]
		var dfl_p: Vector3 = gspec[2]
		var dfl_r: Vector3 = gspec[3]
		# Deflect whip: explosive outward knock peaking ~50 ms in, one spring rebound, settle (0.34 s)
		var wk := _cod_punch(1.0 - _melee_parry_whip, 0.0, 1.0) if _melee_parry_whip > 0.0 else 0.0
		# Brace tremor while the guard is fully up (muscle tension), plus the blocked-hit jolt
		var trem := (sin(t_now * 37.0) * 0.0012 + sin(t_now * 53.0 + 1.3) * 0.0008) * smoothstep(0.85, 1.0, gp)
		melee_p += g_pos * gp + dfl_p * wk + Vector3(trem, trem * 0.7, 0.0) + Vector3(0.0, -0.014, 0.034) * _guard_jolt * gp
		melee_r += g_rot * gp + dfl_r * wk + Vector3(-0.10, 0.0, 0.06) * _guard_jolt * gp
	if _quick_melee_active and _melee_timer > 0.0:
		# Anchor quick-melee knife rig neatly to melee hip pose during slash!
		var mw: Dictionary = WEAPONS[3]
		target_pos = (mw["hip_pos"] as Vector3)
		target_rot = (mw["hip_rot"] as Vector3)
	# Grenade throw: the held weapon drops briskly down-right out of frame, then rises back with a spring settle
	var g_vis_t := _grenade_vis_time()
	var g_stow := _grenade_stow_amount(g_vis_t)
	if g_stow != 0.0:
		melee_p += Vector3(0.090, -0.250, 0.070) * g_stow
		melee_r += Vector3(-0.62, 0.22, -0.38) * g_stow
	var vm_fast := _melee_timer > 0.0 or parry_flash > 0.05 or g_vis_t >= 0.0 or _melee_parry_whip > 0.0 or (current_weapon == 3 and _melee_guard_pose > 0.02 and _melee_guard_pose < 0.97)
	var vm_rate_p := 34.0 if (g_vis_t >= 0.0 or _melee_parry_whip > 0.0) else (28.0 if vm_fast else 18.0)
	var vm_rate_r := 32.0 if (g_vis_t >= 0.0 or _melee_parry_whip > 0.0) else (26.0 if vm_fast else 16.0)
	# The reload offsets ride on top of the smoothed hip/sway base as their own filter state. Exponential smoothing is
	# linear, so at equal rates this is identical to smoothing the sum (G17/M870 and every non-reload state unchanged);
	# during the other reloads that layer tracks at ~50/s so 35-50 ms snaps, seats and slams keep their edge
	var rl_tp := Vector3.ZERO if (_quick_melee_active and _melee_timer > 0.0) else reload_pos_off
	var rl_tr := Vector3.ZERO if (_quick_melee_active and _melee_timer > 0.0) else reload_rot_off
	var rl_crisp := is_reloading and current_weapon != 0 and current_weapon != 2
	var base_vp := (weapon_pivot.position - _vm_rl_p - _vm_fx_p - _vm_sw_p).lerp(target_pos + melee_p - rl_tp, 1.0 - exp(-delta * vm_rate_p))
	var base_vr := (weapon_pivot.rotation - _vm_rl_r - _vm_fx_r - _vm_sw_r).lerp(target_rot + melee_r - rl_tr, 1.0 - exp(-delta * vm_rate_r))
	if swinging:
		_vm_sw_p = sw_tp
		_vm_sw_r = sw_tr
	else:
		# A cancelled swing (block, grenade, stomp) eases its leftover offset out instead of snapping
		_vm_sw_p = _vm_sw_p.lerp(Vector3.ZERO, 1.0 - exp(-delta * 26.0))
		_vm_sw_r = _vm_sw_r.lerp(Vector3.ZERO, 1.0 - exp(-delta * 24.0))
	_vm_rl_p = _vm_rl_p.lerp(rl_tp, 1.0 - exp(-delta * (52.0 if rl_crisp else vm_rate_p)))
	_vm_rl_r = _vm_rl_r.lerp(rl_tr, 1.0 - exp(-delta * (50.0 if rl_crisp else vm_rate_r)))
	# Post-filter spring layer: recoil, draw weight, wall tuck, free-aim wrists, lean cant, harness inertia, heartbeat.
	# These are already 2nd-order springs, so they are added after the exponential filter (which would blunt their snap)
	# and removed again before next frame's filtering.
	var ads_k := clampf(_ads_blend, 0.0, 1.0)
	var fa_w := _free_aim_vis * (1.0 - ads_k * 0.82)
	var lean_c := _lean_cur * lerpf(1.0, 0.25, ads_k)
	var cant_k := 0.22
	if rb:
		# The barrel visibly tracks the full free aim (both hip & ADS); CQB lean cants the weapon hard
		fa_w = _free_aim_vis * (1.0 - (sniper_scope_alpha if current_weapon == 7 else 0.0))
		lean_c = _lean_cur * lerpf(1.0, 0.6, ads_k)
		cant_k = RB_LEAN_CANT
	var hb_tremor := heart * 0.0016
	var is_handgun := _weapon_weight_class(current_weapon) == 0
	var fa_tx := (0.29 if is_handgun else 0.32) if rb else 0.32
	var fa_ty := (0.27 if is_handgun else 0.25) if rb else 0.24
	var fa_tz := (0.015 if is_handgun else 0.015) if rb else 0.0
	var fa_roll := (0.42 if is_handgun else 0.35) if rb else 0.35
	var hip_fa_p := Vector3(-fa_w.x * fa_tx, fa_w.y * fa_ty, absf(fa_w.x) * fa_tz)
	var hip_fa_r := Vector3(fa_w.y, fa_w.x, fa_w.x * fa_roll)
	var fa_p := hip_fa_p
	var fa_r := hip_fa_r
	var lean_w := 1.0 # share of the lean cant applied about the weapon pivot (the rest rolls about the line of sight)
	if rb and ads_k > 0.001:
		# True Bodycam free-aim ADS: orbit the raised sights around the camera eye origin (0,0,0) by ONE shared
		# camera-local aim rotation, the exact basis the rounds leave along. The weapon still swings freely ±10°x±7°
		# (pistols) / ±5.5°x±4° (rifles) across the screen independently of the torso camera, and rear notch, front
		# post, barrel and bullet stay collinear at any pitch and under full lean: _aim_basis() yaws about world up, so
		# a camera-local Basis(UP) * Basis(RIGHT) drifted apart from it by up to 3.9 deg once the lens pitched / rolled.
		var eye_b := (camera.global_basis.inverse() * _aim_basis()).orthonormalized()
		# Cosmetic wrist lag / overshoot rides on top, explicitly additive (zero whenever the wrists are at rest)
		var wl := (_free_aim_vis - _aim_free()) * (1.0 - (sniper_scope_alpha if current_weapon == 7 else 0.0)) * 0.6
		if wl.length_squared() > 1e-12:
			eye_b = eye_b * Basis.from_euler(Vector3(wl.y, wl.x, 0.0))
		# CQB lean: the cant rolls the sight picture about the line of sight through the lens instead of about the
		# grip, so a canted gun keeps its notch and post on the bullet line (and no extra roll rides the free aim)
		var orbit := eye_b * Basis(Vector3.BACK, -lean_c * cant_k)
		var ads_fa_p := (orbit * base_vp) - base_vp
		var ads_fa_r := (orbit * Basis.from_euler(base_vr)).get_euler() - base_vr
		fa_p = hip_fa_p.lerp(ads_fa_p, ads_k)
		fa_r = hip_fa_r.lerp(ads_fa_r, ads_k)
		lean_w = 1.0 - ads_k
	var fx_p := _rec_pos + _equip_p + _vm_spring_p * lerpf(1.0, 0.4, ads_k) + _flame_vib_p \
			+ fa_p + Vector3(-lean_c * 0.012 * lean_w, -0.006 * absf(lean_c) * lean_w + hb_tremor, 0.0)
	var fx_r := _rec_rot + _equip_r + _vm_spring_r * lerpf(1.0, 0.35, ads_k) + _flame_vib_r \
			+ fa_r + Vector3(hb_tremor * 1.5, 0.0, -lean_c * cant_k * lean_w)
	# Wall / obstacle tuck: solved against the pose every other layer has produced, so it is applied last.
	# (The Springfield places its pivot on the scope path below: its tuck is solved against that pose.)
	var pre_p := base_vp + _vm_rl_p + fx_p + _vm_sw_p
	var pre_r := base_vr + _vm_rl_r + fx_r + _vm_sw_r
	var sn_direct := current_weapon == 7 and not (_quick_melee_active and _melee_timer > 0.0)
	if sn_direct:
		var s7 := _sniper_ads_raw * _sniper_ads_raw * (3.0 - 2.0 * _sniper_ads_raw)
		pre_p = (w["hip_pos"] as Vector3).lerp(w["ads_pos"] as Vector3, s7) + reload_pos_off + melee_p + low_ready_pos * (1.0 - s7) + Vector3(0.0, 0.0, recoil_z) + fx_p
		pre_r = (w["hip_rot"] as Vector3).lerp(w["ads_rot"] as Vector3, s7) + reload_rot_off + melee_r + low_ready_rot * (1.0 - s7) + Vector3(recoil_vel.y * 0.6, 0.0, 0.0) + fx_r
	var tuck := _update_wall_tuck(delta, w, pre_p, pre_r)
	fx_p += tuck[0] as Vector3
	fx_r += tuck[1] as Vector3
	# The weapon light follows only part of the swing, so a muzzle at high ready still lights the wall ahead
	_vm_rest_rot = base_rot + (tuck[1] as Vector3) * 0.66
	_vm_fx_p = fx_p
	_vm_fx_r = fx_r
	weapon_pivot.position = base_vp + _vm_rl_p + fx_p + _vm_sw_p
	weapon_pivot.rotation = base_vr + _vm_rl_r + fx_r + _vm_sw_r
	_tuck_steer_arms()
	_sync_melee_left_grip()
	var mount_tgt := 0.0 if (current_weapon == 3 or _quick_melee_active) else 1.0 - clampf(absf(g_stow), 0.0, 1.0)
	_rb_mount_w = lerpf(_rb_mount_w, mount_tgt, 1.0 - exp(-delta * 10.0))

	var ads_fov_val := float(w.get("ads_fov", 60.5))
	if current_weapon == 7:
		# CoD-style reversible sniper scope-in transition (0.34s in / 0.24s out, drops out during bolt throw or quick-melee!)
		var want_scope := is_ads and not is_reloading and not dead and _hunting_bolt_timer <= 0.15 and not _quick_melee_active
		var spd_s := (1.0 / 0.34) if want_scope else (1.0 / 0.24)
		_sniper_ads_raw = move_toward(_sniper_ads_raw, 1.0 if want_scope else 0.0, delta * spd_s)
		var s := _sniper_ads_raw * _sniper_ads_raw * (3.0 - 2.0 * _sniper_ads_raw)
		var fov_s := pow(s, 1.55)
		camera.fov = lerpf(base_fov, ads_fov_val, fov_s) + _sprint_blend * 5.5 + recoil_fov + _rl_fov_kick
		if not (_quick_melee_active and _melee_timer > 0.0):
			# Snap weapon_pivot cleanly along exact eye-relief path into ocular center (the sprint low ready and the
			# inspection ride it at the hip and are gone by the time the eye reaches the ocular)
			weapon_pivot.position = (w["hip_pos"] as Vector3).lerp(w["ads_pos"] as Vector3, s) + reload_pos_off + melee_p + low_ready_pos * (1.0 - s) + Vector3(0.0, 0.0, recoil_z) + fx_p
			weapon_pivot.rotation = (w["hip_rot"] as Vector3).lerp(w["ads_rot"] as Vector3, s) + reload_rot_off + melee_r + low_ready_rot * (1.0 - s) + Vector3(recoil_vel.y * 0.6, 0.0, 0.0) + fx_r
		sniper_scope_alpha = 0.0 if _quick_melee_active else smoothstep(0.74, 0.88, s)
		sniper_iris_scale = lerpf(0.76, 1.0, smoothstep(0.72, 0.94, s))
		if weapon_rig_holder:
			weapon_rig_holder.visible = _quick_melee_active or sniper_scope_alpha < 0.92
	else:
		_sniper_ads_raw = 0.0
		sniper_scope_alpha = 0.0
		sniper_iris_scale = 1.0
		# Guard brace-in: the view tightens ~2.5 deg while the guard is up
		# Real bodycam ADS is a mild chest-cam push (-9 deg), not an eye-level sight zoom
		var ads_fov_eff := (base_fov - RB_ADS_FOV_DROP) if rb else ads_fov_val
		var target_fov := lerpf(base_fov, ads_fov_eff, _ads_blend) + _sprint_blend * 5.5 + recoil_fov - 2.5 * (_melee_guard_brace if current_weapon == 3 else 0.0) + _rl_fov_kick
		camera.fov = lerpf(camera.fov, target_fov, 1.0 - exp(-delta * 14.0))
		if weapon_rig_holder and not weapon_rig_holder.visible:
			weapon_rig_holder.visible = true
	_update_grenade_vm_pose(g_vis_t, delta)
	# The napalm stream is seated on the final nozzle pose of this frame
	_update_napalm_ribbon(delta)

	_update_flashlight_and_iris(delta)


func _spawn_dropped_mag(weapon_idx: int) -> void:
	if _casings.size() >= 18:
		var old: Dictionary = _casings.pop_front()
		if is_instance_valid(old["node"]):
			_release_casing_mi(old["node"] as MeshInstance3D)
	var mi := _acquire_casing_mi()
	# Hand off the ACTUAL visible magazine mesh, material, and current world transform!
	var src_mi: MeshInstance3D = null
	if _w_parts.has("mag"):
		for pn in _w_parts["mag"]:
			if pn is MeshInstance3D and (pn as MeshInstance3D).mesh != null:
				src_mi = pn as MeshInstance3D
				break
			elif pn is Node:
				var found := (pn as Node).find_children("*", "MeshInstance3D", true, false)
				if not found.is_empty():
					src_mi = found[0] as MeshInstance3D
					break
	if src_mi != null and src_mi.mesh != null:
		mi.mesh = src_mi.mesh
		for si in range(src_mi.mesh.get_surface_count()):
			var sm := src_mi.get_active_material(si)
			if sm != null:
				mi.set_surface_override_material(si, sm)
	else:
		if _mag_mat_dark == null:
			_mag_mat_dark = StandardMaterial3D.new()
			_mag_mat_dark.albedo_color = Color(0.11, 0.12, 0.13)
			_mag_mat_dark.metallic = 0.28
			_mag_mat_dark.roughness = 0.54
		if _mag_mesh_g17 == null:
			_mag_mesh_g17 = BoxMesh.new()
			_mag_mesh_g17.size = Vector3(0.024, 0.112, 0.036)
			_mag_mesh_g17.material = _mag_mat_dark
		if _mag_mesh_ar == null:
			var ar_box := BoxMesh.new()
			ar_box.size = Vector3(0.026, 0.162, 0.066)
			ar_box.material = _mag_mat_dark
			_mag_mesh_ar = ar_box
		mi.mesh = _mag_mesh_g17 if weapon_idx == 0 else _mag_mesh_ar
		if weapon_idx == 1 and _mag_mat_ar != null:
			mi.set_surface_override_material(0, _mag_mat_ar)
	mi.layers = 1 | 2
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var spawn_p: Vector3
	if src_mi != null and src_mi.is_inside_tree():
		mi.global_transform = src_mi.global_transform
		spawn_p = src_mi.global_position
	else:
		var local_spawn := (Vector3(0.0, -0.04, -0.145) + EJECT_G17 * 0.20) if weapon_idx == 0 else (Vector3(0.0, -0.11, -0.135) + EJECT_AR * 0.20)
		spawn_p = weapon_pivot.to_global(local_spawn)
		mi.global_position = spawn_p
		mi.global_rotation = weapon_pivot.global_rotation + Vector3(-0.36 if weapon_idx == 0 else -0.17, 0.0, 0.0)
	var local_eject := (EJECT_G17 if weapon_idx == 0 else EJECT_AR).normalized()
	var world_dir := (weapon_pivot.global_transform.basis * local_eject).normalized()
	var ej_vel := world_dir * randf_range(1.15, 1.65) + velocity * 0.35
	var floor_y := global_position.y + 0.020
	var space := get_world_3d().direct_space_state
	if space:
		var land_xz := spawn_p + Vector3(ej_vel.x, 0.0, ej_vel.z) * 0.25
		var fq := PhysicsRayQueryParameters3D.create(Vector3(land_xz.x, spawn_p.y + 0.2, land_xz.z), Vector3(land_xz.x, spawn_p.y - 4.0, land_xz.z), 1)
		var fhit := space.intersect_ray(fq)
		if fhit:
			floor_y = float(fhit["position"].y) + 0.018
	_casings.append({
		"node": mi,
		"vel": ej_vel,
		"ang": Vector3(randf_range(4.0, 9.0), randf_range(-6.0, 6.0), randf_range(-8.0, 8.0)),
		"age": 0.0,
		"bounced": false,
		"floor_y": floor_y,
		"is_hull": false,
		"is_mag": true,
	})


static var _enbloc_clip_mesh: ArrayMesh = null
static var _enbloc_clip_mat: StandardMaterial3D = null


static func _st_add_plate(st: SurfaceTool, c: Vector3, h: Vector3) -> void:
	# Thin stamped plate (box with half-extents h) with per-face normals and size-proportional UVs
	var faces := [
		[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)],
		[Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
		[Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)],
		[Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
		[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)],
		[Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)],
	]
	for f in faces:
		var n: Vector3 = f[0]
		var tu: Vector3 = f[1]
		var tv: Vector3 = f[2]
		var o := c + n * absf(n.dot(h))
		var su := absf(tu.dot(h))
		var sv := absf(tv.dot(h))
		var corners := [o - tu * su - tv * sv, o + tu * su - tv * sv, o + tu * su + tv * sv, o - tu * su + tv * sv]
		var uvs := [Vector2(0, sv * 2.0), Vector2(su * 2.0, sv * 2.0), Vector2(su * 2.0, 0), Vector2(0, 0)]
		# Both windings with the outward normal: exactly one survives back-face culling from outside, whatever the convention
		for idx: int in [0, 2, 1, 0, 3, 2, 0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.set_uv((uvs[idx] as Vector2) * 9.0)
			st.add_vertex(corners[idx])


static func _get_enbloc_clip_mesh() -> ArrayMesh:
	# M1 en-bloc clip: stamped spring-steel U-channel (spine + two side walls with in-rolled rim lips)
	if _enbloc_clip_mesh != null:
		return _enbloc_clip_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := 0.0108
	var hh := 0.0295
	var hd := 0.0062
	var tk := 0.00055
	_st_add_plate(st, Vector3(0.0, 0.0, hd), Vector3(hw, hh, tk))
	_st_add_plate(st, Vector3(hw, 0.0, 0.0), Vector3(tk, hh, hd))
	_st_add_plate(st, Vector3(-hw, 0.0, 0.0), Vector3(tk, hh, hd))
	_st_add_plate(st, Vector3(hw - 0.0018, 0.0, -hd), Vector3(0.0018, hh * 0.92, tk))
	_st_add_plate(st, Vector3(-hw + 0.0018, 0.0, -hd), Vector3(0.0018, hh * 0.92, tk))
	# Pressed stiffening rib down the spine
	_st_add_plate(st, Vector3(0.0, 0.0, hd + tk * 1.6), Vector3(0.0022, hh * 0.78, tk))
	st.generate_tangents()
	_enbloc_clip_mesh = st.commit()
	return _enbloc_clip_mesh


func _spawn_garand_clip_eject() -> void:
	# Iconic M1 Garand empty steel en-bloc clip spinning upward-right out of the open top breech!
	if _casings.size() >= 18:
		var old: Dictionary = _casings.pop_front()
		if is_instance_valid(old["node"]):
			_release_casing_mi(old["node"] as MeshInstance3D)
	var mi := _acquire_casing_mi()
	mi.mesh = _get_enbloc_clip_mesh()
	# Tileable Parkerized-steel PBR (albedo + normal), triplanar so the stamped plates never sample a UV atlas
	if _enbloc_clip_mat == null:
		_enbloc_clip_mat = _make_vm_mat(Color(0.58, 0.60, 0.56), 0.50, 0.80, 0.55, Color.BLACK, "metal_tactical")
		_enbloc_clip_mat.uv1_scale = Vector3(14.0, 14.0, 14.0)
	mi.material_override = _enbloc_clip_mat
	mi.layers = 1 | 2
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var spawn_p := weapon_pivot.to_global(Vector3(0.008, 0.048, -0.10))
	mi.global_position = spawn_p
	mi.global_rotation = weapon_pivot.global_rotation
	var right := camera.global_transform.basis.x
	var up := camera.global_transform.basis.y
	var fwd := -camera.global_transform.basis.z
	var ej_vel := up * randf_range(2.6, 3.2) + right * randf_range(1.1, 1.6) - fwd * randf_range(0.35, 0.70) + velocity * 0.45
	var floor_y := global_position.y + 0.02
	var space := get_world_3d().direct_space_state
	if space:
		var fq := PhysicsRayQueryParameters3D.create(spawn_p, spawn_p - Vector3(0.0, 4.0, 0.0), 1)
		var fhit := space.intersect_ray(fq)
		if fhit:
			floor_y = float(fhit["position"].y) + 0.02
	_casings.append({
		"node": mi,
		"vel": ej_vel,
		"ang": Vector3(randf_range(14.0, 22.0), randf_range(-10.0, 10.0), randf_range(12.0, 20.0)),
		"age": 0.0,
		"bounced": false,
		"floor_y": floor_y,
		"is_hull": false,
		"is_mag": true,
	})


func _update_weapon_mechanics(delta: float) -> void:
	bolt_blowback = maxf(0.0, bolt_blowback - delta * (14.0 if current_weapon == 0 else 18.0))
	if shotgun_pump_timer > 0.0:
		shotgun_pump_timer = maxf(0.0, shotgun_pump_timer - delta)
		if not shotgun_pump_did_sfx and shotgun_pump_timer < 0.26:
			shotgun_pump_did_sfx = true
			_eject_brass_casing(WEAPONS[2], true)
			if sfx_reload and _sfx_bolt:
				sfx_reload.stream = _sfx_bolt
				sfx_reload.pitch_scale = 0.85
				sfx_reload.play()

	if _hunting_bolt_timer > 0.0:
		_hunting_bolt_timer = maxf(0.0, _hunting_bolt_timer - delta)
		if not _hunting_bolt_did_sfx and _hunting_bolt_timer < 0.50:
			_hunting_bolt_did_sfx = true
			_eject_brass_casing(WEAPONS[current_weapon], false)
			if sfx_reload and _sfx_bolt:
				sfx_reload.stream = _sfx_bolt
				sfx_reload.pitch_scale = 0.76
				sfx_reload.play()
	_revolver_hammer = maxf(0.0, _revolver_hammer - delta * 8.0)

	if is_reloading:
		return

	if current_weapon == 0 or current_weapon == 1 or current_weapon == 5 or current_weapon == 13 or current_weapon == 17:
		_apply_idle_bolt_and_cover()
	elif current_weapon == 2:
		var pump_pull := 0.0
		if shotgun_pump_timer > 0.0:
			var pt := clampf(1.0 - shotgun_pump_timer / 0.36, 0.0, 1.0)
			pump_pull = sin(pt * PI) * 0.068
		_pose_part("pump", Vector3(0, 0, pump_pull))
		_pose_part("arm_left", Vector3(0, 0, pump_pull))
		_pose_part("slide", Vector3(0, 0, maxf(bolt_blowback * 0.04, pump_pull)))
		_pose_part("charge", Vector3(0, 0, pump_pull))
		_pose_part("lifter", Vector3.ZERO)
	elif current_weapon == 4:
		_pose_bow_rig()
	elif current_weapon == 6:
		_pose_part("crane", Vector3.ZERO)
		_pose_part("cylinder", Vector3.ZERO, Vector3(0.0, 0.0, _revolver_cyl_angle))
		_pose_part("hammer", Vector3.ZERO, Vector3(0.55 * _revolver_hammer, 0.0, 0.0))
	elif current_weapon == 7 or current_weapon == 14:
		if _hunting_bolt_timer > 0.0:
			var u := clampf(1.0 - _hunting_bolt_timer / 0.78, 0.0, 1.0)
			var lift := sin(smoothstep(0.0, 0.25, u) * PI * 0.5) * (1.0 - smoothstep(0.75, 1.0, u))
			var pull := sin(smoothstep(0.18, 0.82, u) * PI)
			_pose_part("bolt", Vector3(0.0, 0.0, pull * 0.082), Vector3(0.0, 0.0, lift * 1.05))
			var hand_reach := smoothstep(0.0, 0.18, u) * (1.0 - smoothstep(0.80, 1.0, u))
			_pose_part("arm_right", Vector3(0.056, 0.076, -0.015) * hand_reach + Vector3(0.0, 0.0, pull * 0.082), Vector3(0.16, -0.18, -0.30) * hand_reach)
		else:
			_pose_part("bolt", Vector3.ZERO)
			_pose_part("arm_right", Vector3.ZERO)
	elif current_weapon == 8 or current_weapon == 9:
		_pose_part("bolt", Vector3(0.0, 0.0, bolt_blowback * 0.055))
	elif current_weapon == 10:
		_pose_part("charge", Vector3(0.0, 0.0, bolt_blowback * 0.048))
		_pose_part("top_cover", Vector3.ZERO)


## vol_db is absolute (the pool's reload level is -3 dB): inspections play their handling Foley well under it.
func _play_reload_sfx(stream: AudioStream, pitch_sc := 1.0, vol_db := -3.0) -> void:
	if stream == null:
		return
	if not _sfx_reload_pool.is_empty():
		var p: AudioStreamPlayer = _sfx_reload_pool[_sfx_reload_pool_idx]
		_sfx_reload_pool_idx = (_sfx_reload_pool_idx + 1) % _sfx_reload_pool.size()
		p.stream = stream
		p.pitch_scale = pitch_sc
		p.volume_db = vol_db
		p.play()
	elif sfx_reload:
		sfx_reload.stream = stream
		sfx_reload.pitch_scale = pitch_sc
		sfx_reload.volume_db = vol_db
		sfx_reload.play()


func _play_gun_sfx(stream: AudioStream, pitch_sc := 1.0) -> void:
	if stream == null:
		return
	if not _sfx_gun_pool.is_empty():
		var p: AudioStreamPlayer = _sfx_gun_pool[_sfx_gun_pool_idx]
		_sfx_gun_pool_idx = (_sfx_gun_pool_idx + 1) % _sfx_gun_pool.size()
		p.stream = stream
		p.pitch_scale = pitch_sc
		p.play()
	elif sfx_gun:
		sfx_gun.stream = stream
		sfx_gun.pitch_scale = pitch_sc
		sfx_gun.play()


func _reload_event(ts: float, bit: int) -> bool:
	if (reload_flags & bit) == 0 and reload_elapsed >= ts:
		reload_flags |= bit
		return true
	return false


func _commit_mag_ammo() -> void:
	var mag_cap := get_weapon_mag_size(current_weapon)
	var need: int = mag_cap - ammo_in_mag[current_weapon]
	var take: int = mini(need, ammo_reserve[current_weapon])
	ammo_in_mag[current_weapon] += take
	ammo_reserve[current_weapon] -= take


# --- Call of Duty-grade reload motion & impulse helpers ---
func _cod_ease_out(u: float) -> float:
	# Energetic start, cushioned deceleration (cubic ease-out)
	var x := clampf(u, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)


func _cod_spring_over(u: float) -> float:
	# Explosive start (3x linear speed) that overshoots the target by ~7% at the halfway point, then a damped
	# spring settle that lands on exactly 1.0 (MW-style snap). Use for body / hinge motion, never for a part seat.
	var x := clampf(u, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0) * cos(x * PI * 1.40)


func _cod_index(t: float, t0: float, t_align: float, t_hold: float, t_seat: float) -> float:
	# Mag / clip / shell insertion as one 0..1 curve: fast travel to the receiver lip (0 -> 0.72 by t_align), a brief
	# deliberate hesitation while the lip indexes (creeps to 0.78 until t_hold), then an accelerating palm-slap seat
	# that lands on 1.0 exactly at t_seat
	if t <= t0:
		return 0.0
	if t < t_align:
		return 0.72 * _cod_ease_out((t - t0) / maxf(t_align - t0, 0.001))
	if t < t_hold:
		return lerpf(0.72, 0.78, smoothstep(t_align, t_hold, t))
	if t < t_seat:
		var s := (t - t_hold) / maxf(t_seat - t_hold, 0.001)
		return lerpf(0.78, 1.0, s * s)
	return 1.0


func _cod_torque(t: float, t0: float, dur: float) -> float:
	# Rotational counter-torque kick: instant reaction against a yank or slap, one overshoot swing back, settle
	if dur <= 0.0 or t <= t0 or t >= t0 + dur:
		return 0.0
	var x := (t - t0) / dur
	return sin(x * PI * 2.0) * exp(-4.2 * x) * smoothstep(0.0, 0.06, x) * (1.0 - smoothstep(0.85, 1.0, x)) * 1.35


func _cod_punch(t: float, t0: float, dur: float) -> float:
	# Sharp mechanical impact rise (peaks ~12% into the window) followed by a spring-damped rebound
	if dur <= 0.0 or t <= t0 or t >= t0 + dur:
		return 0.0
	var x := (t - t0) / dur
	var rise := smoothstep(0.0, 0.12, x)
	return rise * exp(-3.6 * x) * cos((x - 0.12) * 11.0) * 1.54 * (1.0 - smoothstep(0.85, 1.0, x))


func _reload_cam_kick(pitch_k: float, roll_k: float, z_k: float, tr: float) -> void:
	# Subtle authentic camera/viewmodel impulse on mag clicks, seat slaps, bolt slams, lid slams & cylinder flicks
	hit_pitch_kick += pitch_k
	hit_roll_kick += roll_k
	recoil_z += z_k
	if tr > 0.0:
		trauma = minf(1.0, trauma + tr)


func _reload_settle(t: float) -> void:
	# Weapon lands back on the shoulder: a weighted dip, then the sight picture rings down on pitch, yaw and roll
	# (damped counter-swing) so the reload never ends on a dead stop
	var pk := _cod_punch(t, reload_dur - 0.30, 0.30)
	var tq := _cod_torque(t, reload_dur - 0.26, 0.26)
	reload_pos_off += Vector3(0.0, -0.009, 0.005) * pk
	reload_rot_off += Vector3(-0.028, 0.0, 0.012) * pk + Vector3(0.006, -0.010, 0.016) * tq


func start_reload() -> bool:
	if _melee_timer > 0.0 or _quick_melee_active or is_grenade_throwing():
		return false
	var w: Dictionary = WEAPONS[current_weapon]
	if bool(w.get("is_melee", false)) or bool(w.get("is_bow", false)):
		return false
	if bool(w.get("is_flamethrower", false)):
		# M2 tank swap: only with spare fuel to swap in (ammo crates never refill it; campaign fuel cans do).
		# A fuel valve has no chamber: fuel in the tank always counts as ready.
		if ammo_in_mag[current_weapon] > 0:
			weapon_chambered[current_weapon] = true
		if ammo_reserve[current_weapon] <= 0:
			return false
	var mag_cap := get_weapon_mag_size(current_weapon)
	var needs_chamber_only := (not weapon_chambered[current_weapon] and ammo_in_mag[current_weapon] > 0)
	if is_reloading:
		return false
	if not needs_chamber_only and (ammo_in_mag[current_weapon] >= mag_cap or ammo_reserve[current_weapon] <= 0):
		return false
	is_reloading = true
	_burst_remaining = 0
	_burst_timer = 0.0
	reload_elapsed = 0.0
	_reload_prev_t = -0.001
	reload_flags = 0
	reload_was_empty = (ammo_in_mag[current_weapon] <= 0) or not weapon_chambered[current_weapon]
	if ammo_in_mag[current_weapon] <= 0:
		weapon_chambered[current_weapon] = false
	reload_shell_timer = 0.0
	reload_shell_phase = 0
	reload_cancel_req = false
	_shotgun_fire_on_cancel = false
	_shotgun_exit_arm_p = Vector3.ZERO
	_shotgun_exit_arm_r = Vector3.ZERO
	shotgun_pump_timer = 0.0
	_sniper_pending_eject = ((current_weapon == 7 or current_weapon == 14) and _hunting_bolt_timer > 0.0 and not _hunting_bolt_did_sfx)
	_hunting_bolt_timer = 0.0
	_magnum_spent_count = clampi(mag_cap - ammo_in_mag[6], 1, 6) if current_weapon == 6 else (clampi(2 - ammo_in_mag[11], 1, 2) if current_weapon == 11 else 0)
	_rl_layer_p = Vector3.ZERO
	_rl_layer_r = Vector3.ZERO

	if current_weapon == 0:
		reload_dur = 1.66 if reload_was_empty else 1.28
	elif current_weapon == 1:
		reload_dur = 2.28 if reload_was_empty else 1.88
	elif current_weapon == 5:
		reload_dur = 2.12 if reload_was_empty else 1.60
	elif current_weapon == 6:
		reload_dur = 2.24
	elif current_weapon == 7:
		reload_dur = 1.2 # Managed by per-round feed loop phases
	elif current_weapon == 8:
		reload_dur = 2.40 if reload_was_empty else 1.88
	elif current_weapon == 9:
		reload_dur = 1.2 # Managed by interruptible shell loop phases
	elif current_weapon == 10:
		reload_dur = 3.40
	elif current_weapon == 11:
		reload_dur = 1.95
	elif current_weapon == 12:
		reload_dur = 2.25 if reload_was_empty else 1.78
	elif current_weapon == 13:
		reload_dur = 1.90 if reload_was_empty else 2.14
	elif current_weapon == 14:
		reload_dur = 2.20
	elif current_weapon == 15:
		reload_dur = 1.52
	elif current_weapon == 16:
		reload_dur = 3.0
		_flamer_relit = false
	elif current_weapon == 17:
		reload_dur = 2.35
	else:
		reload_dur = 1.2 # Managed by shell loop phases
	return true


func _update_reload(delta: float) -> void:
	# Quick Hands x speed loader / quick-draw limbs (stacked multiplicatively)
	delta *= get_reload_speed_mult(current_weapon)
	_reload_prev_t = reload_elapsed
	reload_elapsed += delta
	# Remove last frame's shared motion layer so branches that don't re-assign the offsets never accumulate it
	reload_pos_off -= _rl_layer_p
	reload_rot_off -= _rl_layer_r
	_rl_layer_p = Vector3.ZERO
	_rl_layer_r = Vector3.ZERO
	_dispatch_reload(delta)
	if is_reloading and current_weapon != 0 and current_weapon != 2:
		# Shared CoD layer for every non-pistol/non-M870 reload: a quick anticipation dip on the first beat,
		# then a living shoulder sway that scales with how far the weapon is canted (never frozen still)
		var tt := reload_elapsed
		var antic := sin(clampf(tt / 0.16, 0.0, 1.0) * PI) if tt < 0.16 else 0.0
		var cant_mag := clampf(reload_rot_off.length() / 0.55, 0.0, 1.0)
		_rl_layer_p = Vector3(-0.004, -0.014, 0.008) * antic + Vector3(sin(tt * 4.6) * 0.0035, sin(tt * 3.3 + 0.8) * 0.0042, sin(tt * 2.6) * 0.002) * cant_mag
		_rl_layer_r = Vector3(-0.055, 0.0, 0.045) * antic + Vector3(sin(tt * 3.9 + 0.3) * 0.015, sin(tt * 2.7 + 1.1) * 0.011, sin(tt * 3.1 + 2.0) * 0.018) * cant_mag
		reload_pos_off += _rl_layer_p
		reload_rot_off += _rl_layer_r
		if not deterministic_camera:
			# Camera-coupled weight through the reload camera spring: the shoulder drops into the reload, and the
			# chest-cam is pulled as the weapon re-shoulders (looped shell / round feeds are excluded: no fixed end)
			if _reload_prev_t <= 0.0 and reload_elapsed > 0.0:
				_rl_cam(-0.9, 0.35, 0.9)
			if current_weapon != 7 and current_weapon != 9:
				var settle_t := reload_dur - 0.24
				if _reload_prev_t < settle_t and reload_elapsed >= settle_t:
					_rl_cam(0.75, -0.25, -0.6)


func _dispatch_reload(delta: float) -> void:
	if current_weapon == 0:
		_update_reload_pistol()
	elif current_weapon == 1:
		_update_reload_rifle()
	elif current_weapon == 5:
		_update_reload_mp5()
	elif current_weapon == 6:
		_update_reload_magnum()
	elif current_weapon == 7:
		_update_reload_hunting(delta)
	elif current_weapon == 8:
		_update_reload_ak74()
	elif current_weapon == 9:
		_update_reload_benelli(delta)
	elif current_weapon == 10:
		_update_reload_m249()
	elif current_weapon == 11:
		_update_reload_sawed_off()
	elif current_weapon == 12:
		_update_reload_famas()
	elif current_weapon == 13:
		_update_reload_garand()
	elif current_weapon == 14:
		_update_reload_kar98k()
	elif current_weapon == 15:
		_update_reload_crossbow()
	elif current_weapon == 16:
		_update_reload_flamer()
	elif current_weapon == 17:
		_update_reload_rpg7()
	else:
		_update_reload_shotgun(delta)


# =====================================================================================================================
# MW2019-grade reload choreography (every reload except the G17 and M870, which keep their own hand-tuned functions).
# Each reload is a keyframed clip: weapon pose, moving parts, and both palms. Palms are placed at absolute holder-space
# points measured from the meshes (inspect_cod_reloads_v1/measure_rigs.gd); a palm can lock onto a moving part
# (mag, bolt handle, cover, loader) so it never floats off it. Forearm direction is aimed in camera space, so elbows
# always run down and out of frame however far the weapon cants.
# =====================================================================================================================
const EZ_LIN := 0
const EZ_IO := 1
const EZ_OUT := 2
const EZ_IN := 3
const EZ_SPR := 4
const EZ_HOLD := 5
const EZ_SNAP := 6

# Per gloved arm mesh (pivot-node space): palm centroid, rest forearm direction (palm -> cuff), palm normal (the
# direction from the palm to whatever the closed hand holds at rest) and grip radius (palm centroid -> held axis)
const ARM_RIFLE_L := [Vector3(0.0122, -0.0263, -0.3300), Vector3(-0.4341, -0.3316, 0.8376), Vector3(-0.42, 0.91, 0.0), 0.026]
const ARM_RIFLE_R := [Vector3(0.0005, -0.1152, -0.0128), Vector3(-0.1038, -0.1129, 0.9882), Vector3(-1.0, 0.0, 0.0), 0.014]
const ARM_PISTOL_L := [Vector3(0.0103, -0.0518, -0.1313), Vector3(-0.2534, -0.1923, 0.9480), Vector3(-0.20, 0.98, 0.0), 0.022]
const ARM_PISTOL_R := [Vector3(0.0006, -0.0250, -0.1314), Vector3(0.1522, -0.0833, 0.9848), Vector3(-1.0, 0.0, 0.0), 0.014]

# Forearm directions (camera space, palm -> elbow): every working pose keeps the elbow low and outboard
const DL_MAG := Vector3(-0.28, -0.86, 0.42)
const DL_POUCH := Vector3(-0.52, -0.74, 0.42)
const DL_SIDE := Vector3(-0.45, -0.80, 0.40)
const DL_HIGH := Vector3(-0.40, -0.82, 0.42)
const DR_LOW := Vector3(0.30, -0.85, 0.43)
const DR_SIDE := Vector3(0.40, -0.80, 0.45)
const DL_OVER := Vector3(-0.70, -0.55, 0.45)
const DR_FLAT := Vector3(0.55, -0.70, 0.45)
# Support hand still on the handguard of a weapon pushed out into the workspace: forearm runs back toward the body so
# the open cuff end stays below/behind the frame instead of hanging in view
const DL_HOLD := Vector3(-0.30, -0.42, 0.86)
# Palm normals (holder space, palm -> held part)
const N_MAG := Vector3(0.90, 0.35, -0.10)
const N_UP := Vector3(0.15, 1.0, 0.0)
const N_DOWN := Vector3(0.15, -1.0, 0.0)
const N_IN := Vector3(1.0, 0.0, 0.0)

var _mw_clips := {}


func _ez(u: float, e: int) -> float:
	var x := clampf(u, 0.0, 1.0)
	if e == EZ_LIN:
		return x
	if e == EZ_OUT:
		return 1.0 - pow(1.0 - x, 3.0)
	if e == EZ_IN:
		return x * x * x
	if e == EZ_SPR:
		return 1.0 - pow(1.0 - x, 3.0) * cos(x * PI * 1.40)
	if e == EZ_HOLD:
		return 1.0 if x >= 1.0 else 0.0
	if e == EZ_SNAP:
		return 1.0 - pow(1.0 - x, 5.0)
	return x * x * (3.0 - 2.0 * x)


func _kf(tr: Array, t: float) -> Variant:
	# Keys are [time, value, ease-into-this-key]; values are float or Vector3
	var k0: Array = tr[0]
	if t <= float(k0[0]):
		return k0[1]
	for i in range(1, tr.size()):
		var k1: Array = tr[i]
		if t < float(k1[0]):
			var span := maxf(float(k1[0]) - float(k0[0]), 0.0001)
			return lerp(k0[1], k1[1], _ez((t - float(k0[0])) / span, int(k1[2]) if k1.size() > 2 else EZ_IO))
		k0 = k1
	return k0[1]


func _kf_dir(tr: Array, t: float, rest_c: Vector3) -> Vector3:
	# Direction track; a ZERO key means "the arm's rest direction"
	var k0: Array = tr[0]
	var v0: Vector3 = rest_c if (k0[1] as Vector3) == Vector3.ZERO else (k0[1] as Vector3).normalized()
	if t <= float(k0[0]):
		return v0
	for i in range(1, tr.size()):
		var k1: Array = tr[i]
		var v1: Vector3 = rest_c if (k1[1] as Vector3) == Vector3.ZERO else (k1[1] as Vector3).normalized()
		if t < float(k1[0]):
			var span := maxf(float(k1[0]) - float(k0[0]), 0.0001)
			return v0.lerp(v1, _ez((t - float(k0[0])) / span, int(k1[2]) if k1.size() > 2 else EZ_IO)).normalized()
		k0 = k1
		v0 = v1
	return v0


func _mw_arm(grp: String) -> Array:
	# [rest palm (holder), palm (pivot-node space), rest forearm dir, rest palm normal, grip radius, rest grip point]
	var spec: Array = (ARM_PISTOL_L if grp == "arm_left" else ARM_PISTOL_R) if (current_weapon == 6 or current_weapon == 0) else (ARM_RIFLE_L if grp == "arm_left" else ARM_RIFLE_R)
	var rest := Vector3.ZERO
	if _w_parts.has(grp) and not (_w_parts[grp] as Array).is_empty():
		rest = _w_rest_pos.get((_w_parts[grp][0] as Node3D).get_instance_id(), Vector3.ZERO)
	var d: Vector3 = (spec[1] as Vector3).normalized()
	var n: Vector3 = spec[2]
	n = (n - d * n.dot(d)).normalized()
	var palm: Vector3 = rest + (spec[0] as Vector3)
	return [palm, spec[0], d, n, float(spec[3]), palm + n * float(spec[3])]


func _mw_gun_basis() -> Basis:
	# The weapon's real orientation in camera space (hip / ADS pose, REAL BODYCAM framing, free aim, reload and
	# inspect offsets, wall tuck): forearm directions authored in camera space stay true under every layer
	if weapon_pivot != null and is_instance_valid(weapon_pivot):
		return weapon_pivot.transform.basis.orthonormalized()
	return Basis.from_euler((WEAPONS[current_weapon]["hip_rot"] as Vector3) + reload_rot_off)


func _mw_hand_set(grp: String, grip: Vector3, dir_cam: Vector3, twist := 0.0, n_h := Vector3.ZERO) -> void:
	# Close the hand on a holder-space grip point: the forearm runs along dir_cam (camera space, ZERO = rest), the palm
	# faces n_h (holder space, ZERO = carried by the forearm swing) and sits one grip radius back from the point, so the
	# glove wraps the part instead of hovering beside it. The arm rotates about the palm, never about the cuff.
	if not _w_parts.has(grp) or (_w_parts[grp] as Array).is_empty():
		return
	var a := _mw_arm(grp)
	var r_loc: Vector3 = a[2]
	var n_loc: Vector3 = a[3]
	var dh := r_loc if dir_cam == Vector3.ZERO else (_mw_gun_basis().inverse() * dir_cam).normalized()
	var b := Basis.IDENTITY
	if r_loc.dot(dh) < 0.99999:
		b = Basis(Quaternion(r_loc, dh))
	if n_h != Vector3.ZERO:
		var nt := n_h - dh * n_h.dot(dh)
		if nt.length_squared() > 1e-6:
			nt = nt.normalized()
			var b_t := Basis(dh, nt, dh.cross(nt))
			var b_0 := Basis(r_loc, n_loc, r_loc.cross(n_loc))
			b = (b_t * b_0.inverse()).orthonormalized()
	if absf(twist) > 0.0001:
		b = Basis(dh, twist) * b
	var palm := grip - (b * n_loc) * float(a[4])
	_pose_part(grp, palm - (a[0] as Vector3), b.get_euler() if not b.is_equal_approx(Basis.IDENTITY) else Vector3.ZERO, a[1])


func _mw_holder_xf(n: Node3D, rest: bool) -> Transform3D:
	var holder: Node = _weapon_rigs[current_weapon] if current_weapon < _weapon_rigs.size() else null
	var xf := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != holder and cur is Node3D:
		var c3 := cur as Node3D
		var lx := c3.transform
		var iid := c3.get_instance_id()
		if rest and _w_rest_pos.has(iid):
			lx = Transform3D(Basis.from_euler(_w_rest_rot.get(iid, Vector3.ZERO)) * Basis.from_scale(c3.scale), _w_rest_pos[iid])
		xf = lx * xf
		cur = cur.get_parent()
	return xf


func _mw_part_pt(grp: String, c_rest: Vector3) -> Vector3:
	# Where a holder-space point rigidly attached to a part (measured at rest) is right now
	if not _w_parts.has(grp) or (_w_parts[grp] as Array).is_empty():
		return c_rest
	var nd := _w_parts[grp][0] as Node3D
	return _mw_holder_xf(nd, false) * (_mw_holder_xf(nd, true).affine_inverse() * c_rest)


func _mw_play(c: Dictionary, t: float) -> void:
	var body := _mw_body(c, t)
	reload_pos_off = body[0]
	reload_rot_off = body[1]
	_mw_pose(c, t)


## Weapon body offsets [position, euler] of clip `c` at time `t`: the keyed pose plus its impact / torque impulses.
func _mw_body(c: Dictionary, t: float) -> Array:
	var bp: Vector3 = _kf(c["gp"], t)
	var br: Vector3 = _kf(c["gr"], t)
	for im: Array in c.get("imp", []):
		var k := _cod_punch(t, im[0], im[1]) if int(im[2]) == 0 else _cod_torque(t, im[0], im[1])
		if k != 0.0:
			bp += (im[3] as Vector3) * k
			br += (im[4] as Vector3) * k
	return [bp, br]


## Moving parts and both hands of clip `c` at time `t`.
func _mw_pose(c: Dictionary, t: float) -> void:
	var parts: Dictionary = c.get("parts", {})
	for grp in parts:
		var ps: Dictionary = parts[grp]
		var dp: Vector3 = _kf(ps["p"], t) if ps.has("p") else Vector3.ZERO
		var dr: Vector3 = _kf(ps["r"], t) if ps.has("r") else Vector3.ZERO
		var vis: bool = float(_kf(ps["v"], t)) > 0.5 if ps.has("v") else true
		_pose_part(grp, dp, dr, ps.get("piv", Vector3.ZERO), vis)
	for grp in ["arm_left", "arm_right"]:
		if not c.has(grp):
			continue
		var hs: Dictionary = c[grp]
		var a := _mw_arm(grp)
		var pos: Vector3 = _kf(hs["p"], t) if hs.has("p") else (a[5] as Vector3)
		for at: Array in hs.get("att", []):
			var w := clampf(float(_kf(at[2], t)), 0.0, 1.0)
			if w > 0.0001:
				pos = pos.lerp(_mw_part_pt(at[0], at[1]), w)
		var gb := _mw_gun_basis()
		var dc: Vector3 = _kf_dir(hs["d"], t, gb * (a[2] as Vector3)) if hs.has("d") else Vector3.ZERO
		var tw: float = float(_kf(hs["tw"], t)) if hs.has("tw") else 0.0
		var nh := Vector3.ZERO
		if hs.has("n"):
			# Palm-normal track (holder space); a ZERO key means "whatever the forearm swing carries it to"
			var dh: Vector3 = (a[2] as Vector3) if dc == Vector3.ZERO else (gb.inverse() * dc).normalized()
			var n_def: Vector3 = (Basis(Quaternion(a[2] as Vector3, dh)) * (a[3] as Vector3)) if (a[2] as Vector3).dot(dh) < 0.99999 else (a[3] as Vector3)
			nh = _kf_dir(hs["n"], t, n_def)
		_mw_hand_set(grp, pos, dc, tw, nh)


func _mw_clip(key: String) -> Dictionary:
	if _mw_clips.has(key):
		return _mw_clips[key]
	var c := {}
	match key:
		"m16_e": c = _mw_clip_m16(true)
		"m16_t": c = _mw_clip_m16(false)
		"mp5_e": c = _mw_clip_mp5(true)
		"mp5_t": c = _mw_clip_mp5(false)
		"ak_e": c = _mw_clip_ak(true)
		"ak_t": c = _mw_clip_ak(false)
		"famas_e": c = _mw_clip_famas(true)
		"famas_t": c = _mw_clip_famas(false)
		"m249": c = _mw_clip_m249()
		"db": c = _mw_clip_db()
		"magnum": c = _mw_clip_magnum()
		"garand": c = _mw_clip_garand()
		"kar": c = _mw_clip_kar()
		"xbow": c = _mw_clip_xbow()
		"rpg": c = _mw_clip_rpg()
		"flamer": c = _mw_clip_flamer()
	_mw_clips[key] = c
	return c


func _rl_cam(pitch_deg: float, yaw_deg: float, roll_deg: float, fov_k := 0.0, tr := 0.0) -> void:
	# Spring-damped camera impulse (peaks ~37 ms later at roughly the given angles, ~23% rebound, settles in ~0.2 s)
	_rl_cam_vel += Vector3(deg_to_rad(pitch_deg), deg_to_rad(yaw_deg), deg_to_rad(roll_deg)) * (RL_CAM_W / 0.591)
	_rl_fov_kick += fov_k
	if tr > 0.0:
		trauma = minf(1.0, trauma + tr)


func _update_reload_cam_spring(delta: float) -> void:
	var steps := clampi(int(ceil(delta / 0.004)), 1, 12)
	var h := delta / float(steps)
	for _i in range(steps):
		var acc := -RL_CAM_W * RL_CAM_W * _rl_cam_rot - 2.0 * RL_CAM_Z * RL_CAM_W * _rl_cam_vel
		_rl_cam_vel += acc * h
		_rl_cam_rot += _rl_cam_vel * h
	_rl_cam_rot = _rl_cam_rot.limit_length(0.12)
	_rl_fov_kick = lerpf(_rl_fov_kick, 0.0, 1.0 - exp(-delta * 9.0))


func _rl_snd(key: String, fallback: AudioStream, pitch := 1.0) -> void:
	_play_reload_sfx(_sfx_cod.get(key, fallback) as AudioStream, pitch)


func _mw_end(t: float) -> void:
	_reload_settle(t)
	if t >= reload_dur:
		is_reloading = false
		_reset_weapon_parts()


# --------------------------------------------------------------------------------------------------- M16A2
func _mw_clip_m16(empty: bool) -> Dictionary:
	var Z := Vector3.ZERO
	var RL: Vector3 = _mw_arm("arm_left")[5]
	var E := EJECT_AR
	var WP := Vector3(-0.060, 0.165, -0.090)
	var WR := Vector3(0.18, 0.30, -0.48)
	var FP := Vector3(-0.050, 0.150, -0.080)
	var FR := Vector3(0.10, 0.36, -0.66)
	var MG := Vector3(0.000, -0.172, -0.150)    # grip point: STANAG body, lower half (palm on its left flank)
	var MB := Vector3(0.000, -0.236, -0.152)    # floorplate (palm under it for the seat slap)
	var POUCH := E * 0.30 + Vector3(-0.11, -0.13, 0.12)
	var BC := Vector3(-0.0194, -0.0351, -0.0806)  # bolt-catch paddle centroid
	var BC_HIT := BC
	var BC_HOV := BC + Vector3(-0.032, -0.012, 0.004)
	var BC_COCK := BC + Vector3(-0.052, 0.006, 0.010)
	var c := {}
	var gp := [[0.0, Z], [0.10, Vector3(-0.006, -0.014, 0.006), EZ_OUT], [0.28, WP, EZ_SPR], [0.60, WP + Vector3(-0.010, -0.016, 0.004)], [0.86, WP + Vector3(0.004, 0.006, -0.004)], [1.06, WP + Vector3(0.0, -0.004, 0.0)]]
	var gr := [[0.0, Z], [0.10, Vector3(-0.05, 0.0, 0.05), EZ_OUT], [0.28, WR, EZ_SPR], [0.60, WR + Vector3(-0.04, 0.03, 0.06)], [0.86, WR + Vector3(0.02, -0.01, -0.02)], [1.06, WR]]
	if empty:
		gp.append_array([[1.30, FP, EZ_SPR], [1.47, FP + Vector3(-0.004, 0.004, 0.0)], [1.66, FP], [2.06, Vector3(0.0, -0.006, 0.004), EZ_OUT], [2.28, Z]])
		gr.append_array([[1.30, FR, EZ_SPR], [1.47, FR + Vector3(0.0, 0.02, -0.03)], [1.66, FR], [2.06, Vector3(-0.02, 0.0, 0.01), EZ_OUT], [2.28, Z]])
	else:
		gp.append_array([[1.24, WP + Vector3(0.0, 0.004, 0.0)], [1.68, Vector3(0.0, -0.006, 0.004), EZ_OUT], [1.88, Z]])
		gr.append_array([[1.24, WR + Vector3(0.02, 0.0, 0.0)], [1.68, Vector3(-0.02, 0.0, 0.01), EZ_OUT], [1.88, Z]])
	c["gp"] = gp
	c["gr"] = gr
	var drop_t := 0.44 if empty else 0.52
	var mp := [[0.0, Z], [0.24, Z, EZ_LIN], [0.27, E * 0.008, EZ_OUT]]
	var mr := [[0.0, Z], [0.27, Z]]
	if empty:
		# Drop-free: the release pops it and the empty STANAG falls out under its own weight
		mp.append_array([[0.45, E * 0.30 + Vector3(0.0, 0.0, 0.03), EZ_IN]])
		mr.append_array([[0.45, Vector3(-0.30, 0.0, 0.12), EZ_IN]])
	else:
		mp.append_array([[0.30, E * 0.012], [0.50, E * 0.25, EZ_OUT]])
		mr.append_array([[0.30, Z], [0.50, Vector3(-0.18, 0.0, 0.0), EZ_OUT]])
	mp.append_array([[0.62, POUCH, EZ_HOLD], [0.90, E * 0.075, EZ_OUT], [0.98, E * 0.050, EZ_IO], [1.08, Z, EZ_IN]])
	mr.append_array([[0.62, Vector3(-0.40, 0.0, 0.30), EZ_HOLD], [0.90, Vector3(-0.16, 0.0, 0.0), EZ_OUT], [0.98, Vector3(-0.10, 0.0, 0.0)], [1.08, Z, EZ_IN]])
	c["parts"] = {"mag": {"p": mp, "r": mr, "piv": PIVOT_AR_MAG, "v": [[0.0, 1.0], [drop_t, 0.0, EZ_HOLD], [0.66, 1.0, EZ_HOLD]]}}
	var lp := [[0.0, RL], [0.10, RL + Vector3(-0.010, -0.030, 0.030), EZ_OUT], [0.20, MG, EZ_OUT]]
	var att_w := [[0.0, 0.0], [0.15, 0.0], [0.20, 1.0]]
	if empty:
		lp.append_array([[0.30, MG + E * 0.010], [0.42, MG + Vector3(-0.06, -0.12, 0.06), EZ_IN], [0.60, MG + POUCH]])
		att_w.append_array([[0.26, 1.0], [0.31, 0.0]])
	else:
		lp.append_array([[0.50, MG + E * 0.25, EZ_OUT], [0.62, MG + POUCH]])
		att_w.append_array([[0.50, 1.0], [0.53, 0.0]])
	att_w.append_array([[0.62, 0.0], [0.65, 1.0], [1.02, 1.0], [1.045, 0.0]])
	lp.append_array([[0.98, MG + E * 0.05], [1.03, MB + E * 0.035], [1.08, MB, EZ_IN], [1.15, MB + Vector3(-0.010, -0.030, 0.020), EZ_OUT]])
	var ld := [[0.0, Z], [0.20, DL_MAG, EZ_OUT], [0.50, DL_MAG], [0.62, DL_POUCH], [0.92, DL_MAG], [1.10, DL_MAG]]
	var ln := [[0.0, Z], [0.20, N_MAG, EZ_OUT], [1.02, N_MAG], [1.06, N_UP], [1.16, N_UP]]
	if empty:
		lp.append_array([[1.28, BC_HOV, EZ_OUT], [1.43, BC_COCK, EZ_IO], [1.50, BC_HIT, EZ_IN], [1.55, BC_HIT + Vector3(-0.004, 0.0, 0.0)], [1.66, BC_HOV + Vector3(-0.02, -0.03, 0.02), EZ_OUT], [1.98, RL], [2.28, RL]])
		ld.append_array([[1.30, DL_SIDE], [1.66, DL_SIDE], [1.98, Z], [2.28, Z]])
		ln.append_array([[1.30, N_IN], [1.66, N_IN], [1.98, Z], [2.28, Z]])
	else:
		lp.append_array([[1.32, RL + Vector3(-0.010, -0.030, 0.020)], [1.62, RL], [1.88, RL]])
		ld.append_array([[1.40, Z], [1.88, Z]])
		ln.append_array([[1.40, Z], [1.88, Z]])
	c["arm_left"] = {"p": lp, "d": ld, "n": ln, "att": [["mag", MG, att_w]]}
	var imps := [[0.28, 0.30, 0, Vector3(0.006, 0.010, 0.002), Vector3(0.03, -0.02, -0.06)], [1.08, 0.36, 0, Vector3(0.0, 0.030, -0.012), Vector3(0.10, 0.0, 0.07)], [1.08, 0.32, 1, Z, Vector3(0.0, 0.045, -0.055)], [0.62, 0.40, 0, Vector3(0.0, -0.006, 0.0), Vector3(-0.02, 0.0, 0.03)]]
	if empty:
		imps.append_array([[1.50, 0.32, 0, Vector3(0.016, -0.006, 0.004), Vector3(-0.02, -0.06, 0.10)], [1.50, 0.30, 1, Z, Vector3(0.02, -0.05, 0.09)], [1.40, 0.18, 0, Vector3(-0.004, 0.004, 0.0), Vector3(0.02, 0.0, -0.02)]])
	c["imp"] = imps
	return c


func _update_reload_rifle() -> void:
	var t := reload_elapsed
	var empty := reload_was_empty
	_pose_part("dust_cover", Vector3.ZERO, Vector3.ZERO if (_m16_dust_open or empty) else Vector3(0.0, 0.0, 1.48), PIVOT_AR_DUST)
	if _reload_event(0.24, 1):
		_play_reload_sfx(_sfx_mag_out, 1.0)
		_rl_cam(-1.4, 0.4, 0.8)
	if _reload_event(0.44 if empty else 0.52, 32):
		_spawn_dropped_mag(1)
	if _reload_event(0.62, 64):
		_rl_snd("cloth", null, 1.0)
	if _reload_event(1.08, 2):
		_play_reload_sfx(_sfx_mag_in, 1.0)
		_rl_cam(2.6, -0.6, -1.4, -1.2)
	if _reload_event(1.14, 4):
		_commit_mag_ammo()
		if not empty:
			weapon_chambered[1] = true
		trauma = minf(1.0, trauma + 0.09)
	if empty and _reload_event(1.50, 8):
		weapon_chambered[1] = true
		_m16_dust_open = true
		_rl_snd("ar_catch", _sfx_bolt, 1.0)
		_rl_cam(-1.2, 3.0, 2.2, -0.8, 0.10)
	_mw_play(_mw_clip("m16_e" if empty else "m16_t"), t)
	# Bolt stays locked back until the paddle is slapped, then the carrier slams home
	_pose_part("slide", Vector3(0.0, 0.0, 0.052 * (1.0 - smoothstep(1.50, 1.535, t))) if empty else Vector3.ZERO)
	_pose_part("mag_bullet", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, (not empty) if t < 0.66 else true)
	if empty:
		var slap := smoothstep(1.48, 1.50, t) * (1.0 - smoothstep(1.56, 1.64, t))
		_pose_part("bolt_catch", Vector3.ZERO, Vector3(0.0, 0.0, 0.28 * slap), PIVOT_AR_CATCH)
	_mw_end(t)


# --------------------------------------------------------------------------------------------------- MP5A3
func _mw_clip_mp5(empty: bool) -> Dictionary:
	var Z := Vector3.ZERO
	var RL: Vector3 = _mw_arm("arm_left")[5]
	var E := Vector3(-0.02, -0.94, -0.33).normalized()
	var WP := Vector3(-0.046, 0.085, -0.010)
	var WR := Vector3(0.14, 0.30, -0.48)
	var HP := Vector3(-0.036, 0.100, -0.110)
	var HR := Vector3(0.30, 0.42, -0.30)
	var MG := Vector3(0.000, -0.176, -0.198)    # grip point on the curved 9 mm mag body
	var MB := Vector3(0.000, -0.244, -0.212)    # floorplate
	var POUCH := E * 0.28 + Vector3(-0.11, -0.12, 0.14)
	var KNOB := Vector3(-0.0393, 0.0003, -0.2682)
	var CH := KNOB + Vector3(-0.004, 0.006, 0.0)    # cocking-handle knob (rest-space, rides the handle)
	var c := {}
	var gp := [[0.0, Z], [0.09, Vector3(-0.006, -0.014, 0.006), EZ_OUT], [0.26, WP, EZ_SPR], [0.62, WP + Vector3(-0.010, -0.016, 0.004)], [0.84, WP + Vector3(0.004, 0.006, -0.004)], [1.04, WP]]
	var gr := [[0.0, Z], [0.09, Vector3(-0.05, 0.0, 0.05), EZ_OUT], [0.26, WR, EZ_SPR], [0.62, WR + Vector3(-0.04, 0.03, 0.06)], [0.84, WR + Vector3(0.02, -0.01, -0.02)], [1.04, WR]]
	if empty:
		gp.append_array([[1.16, WP], [1.36, HP, EZ_SPR], [1.47, HP + Vector3(0.0, 0.006, 0.004)], [1.60, HP], [1.98, Vector3(0.0, -0.006, 0.004), EZ_OUT], [2.12, Z]])
		gr.append_array([[1.16, WR], [1.36, HR, EZ_SPR], [1.47, HR + Vector3(0.03, 0.0, 0.02)], [1.60, HR], [1.98, Vector3(-0.02, 0.0, 0.01), EZ_OUT], [2.12, Z]])
	else:
		gp.append_array([[1.20, WP + Vector3(0.0, 0.004, 0.0)], [1.48, Vector3(0.0, -0.006, 0.004), EZ_OUT], [1.60, Z]])
		gr.append_array([[1.20, WR + Vector3(0.02, 0.0, 0.0)], [1.48, Vector3(-0.02, 0.0, 0.01), EZ_OUT], [1.60, Z]])
	c["gp"] = gp
	c["gr"] = gr
	var piv := Vector3(0.0, 0.006, 0.022)
	var mp := [[0.0, Z], [0.24, Z, EZ_LIN], [0.28, E * 0.006 + Vector3(0.0, 0.0, -0.002), EZ_OUT], [0.48, E * 0.20, EZ_OUT], [0.62, POUCH, EZ_HOLD], [0.92, E * 0.07 + Vector3(0.0, 0.0, -0.012), EZ_OUT], [0.99, E * 0.045], [1.10, Z, EZ_IN]]
	var mr := [[0.0, Z], [0.24, Z], [0.28, Vector3(0.10, 0.0, 0.0), EZ_OUT], [0.48, Vector3(0.38, 0.0, -0.06), EZ_OUT], [0.62, Vector3(0.40, 0.0, 0.25), EZ_HOLD], [0.92, Vector3(0.26, 0.0, 0.0), EZ_OUT], [0.99, Vector3(0.16, 0.0, 0.0)], [1.10, Z, EZ_IN]]
	var parts := {"mag": {"p": mp, "r": mr, "piv": piv, "v": [[0.0, 1.0], [0.50, 0.0, EZ_HOLD], [0.66, 1.0, EZ_HOLD]]}}
	if empty:
		parts["charge"] = {"p": [[0.0, Vector3(0.0, 0.0, 0.068)], [1.50, Vector3(0.0, 0.0, 0.068), EZ_LIN], [1.53, Vector3(0.0, 0.0, 0.060), EZ_IN], [1.56, Z, EZ_IN]], "r": [[0.0, Vector3(0.0, 0.0, -0.52)], [1.50, Vector3(0.0, 0.0, -0.52), EZ_LIN], [1.53, Z, EZ_IN]]}
	c["parts"] = parts
	var lp := [[0.0, RL], [0.09, RL + Vector3(-0.010, -0.030, 0.030), EZ_OUT], [0.20, MG, EZ_OUT], [0.48, MG + E * 0.20, EZ_OUT], [0.62, MG + POUCH], [0.99, MG + E * 0.045], [1.05, MB + E * 0.03], [1.10, MB, EZ_IN], [1.16, MB + Vector3(-0.010, -0.030, 0.020), EZ_OUT]]
	var aw := [[0.0, 0.0], [0.15, 0.0], [0.20, 1.0], [0.48, 1.0], [0.51, 0.0], [0.62, 0.0], [0.65, 1.0], [1.03, 1.0], [1.055, 0.0]]
	var ld := [[0.0, Z], [0.20, DL_MAG, EZ_OUT], [0.48, DL_MAG], [0.62, DL_POUCH], [0.92, DL_MAG], [1.12, DL_MAG]]
	var ln := [[0.0, Z], [0.20, N_MAG, EZ_OUT], [1.03, N_MAG], [1.07, N_UP], [1.16, N_UP]]
	var hand := {"p": lp, "d": ld, "n": ln, "att": [["mag", MG, aw]]}
	if empty:
		var hov := CH + Vector3(-0.010, 0.050, 0.010)
		lp.append_array([[1.36, hov, EZ_OUT], [1.45, hov + Vector3(-0.004, 0.022, 0.010), EZ_IO], [1.50, hov], [1.64, CH + Vector3(-0.02, 0.05, 0.03), EZ_OUT], [1.95, RL], [2.12, RL]])
		ld.append_array([[1.36, Vector3(-0.40, -0.82, 0.41)], [1.62, Vector3(-0.40, -0.82, 0.41)], [1.95, Z], [2.12, Z]])
		ln.append_array([[1.36, N_DOWN], [1.62, N_DOWN], [1.95, Z], [2.12, Z]])
		hand["att"].append(["charge", CH, [[0.0, 0.0], [1.465, 0.0], [1.50, 1.0, EZ_IN], [1.565, 1.0], [1.61, 0.0]]])
	else:
		lp.append_array([[1.30, RL + Vector3(-0.010, -0.030, 0.020)], [1.50, RL], [1.60, RL]])
		ld.append_array([[1.34, Z], [1.60, Z]])
		ln.append_array([[1.34, Z], [1.60, Z]])
	c["arm_left"] = hand
	var imps := [[0.27, 0.30, 0, Vector3(0.006, 0.010, 0.002), Vector3(0.03, -0.02, -0.06)], [1.10, 0.36, 0, Vector3(0.0, 0.028, -0.012), Vector3(0.09, 0.0, 0.06)], [1.10, 0.32, 1, Z, Vector3(0.0, 0.04, -0.05)]]
	if empty:
		imps.append_array([[1.50, 0.38, 0, Vector3(0.020, -0.036, 0.008), Vector3(-0.10, -0.03, -0.18)], [1.50, 0.36, 1, Z, Vector3(0.0, 0.07, -0.10)], [1.42, 0.14, 0, Vector3(0.0, 0.005, 0.003), Vector3(0.03, 0.0, 0.0)]])
	c["imp"] = imps
	return c


func _update_reload_mp5() -> void:
	var t := reload_elapsed
	var empty := reload_was_empty
	if _reload_event(0.24, 1):
		_play_reload_sfx(_sfx_mag_out, 1.12)
		_rl_cam(-1.4, 0.4, 0.8)
	if _reload_event(0.50, 32):
		_spawn_dropped_mag(5)
	if _reload_event(0.62, 64):
		_rl_snd("cloth", null, 1.08)
	if _reload_event(1.10, 2):
		_play_reload_sfx(_sfx_mag_in, 1.14)
		_rl_cam(2.4, -0.6, -1.2, -1.0)
	if _reload_event(1.16, 4):
		_commit_mag_ammo()
		if not empty:
			weapon_chambered[5] = true
		trauma = minf(1.0, trauma + 0.08)
	if empty and _reload_event(1.50, 8):
		# THE HK SLAP: palm drives the cocking handle down out of its notch, the bolt slams home
		weapon_chambered[5] = true
		_rl_snd("hk_slap", _sfx_bolt, 1.0)
		_rl_cam(-3.6, -1.0, 2.4, -1.6, 0.16)
	_mw_play(_mw_clip("mp5_e" if empty else "mp5_t"), t)
	if empty and t > 1.50 and t < 1.80:
		var sh := sin((t - 1.50) * 74.0) * exp(-(t - 1.50) * 15.0)
		reload_pos_off += Vector3(0.0020, 0.0030, 0.0010) * sh
		reload_rot_off += Vector3(0.014, 0.004, 0.020) * sh
	_mw_end(t)


# --------------------------------------------------------------------------------------------------- AK-74M
func _mw_clip_ak(empty: bool) -> Dictionary:
	var Z := Vector3.ZERO
	var RL: Vector3 = _mw_arm("arm_left")[5]
	var WP := Vector3(-0.070, 0.130, -0.170)
	var WR := Vector3(0.26, 0.30, -0.40)
	var RP := Vector3(-0.070, 0.130, -0.170)
	var RR := Vector3(0.22, 0.30, 0.36)
	var MG := Vector3(0.000, -0.105, -0.232)    # grip point on the plum mag body (thumb on the paddle)
	var POUCH := Vector3(-0.10, -0.36, 0.08)
	var KNOB := Vector3(0.0390, 0.0374, -0.2558)
	var KC := KNOB                                 # charging-handle knob (rides the carrier); overhand grip
	var c := {}
	var gp := [[0.0, Z], [0.09, Vector3(-0.006, -0.016, 0.006), EZ_OUT], [0.26, WP, EZ_SPR], [0.40, WP + Vector3(0.004, 0.008, 0.0)], [0.70, WP + Vector3(-0.010, -0.018, 0.006)], [0.98, WP + Vector3(0.004, 0.006, -0.004)], [1.24, WP + Vector3(0.0, 0.004, 0.0)], [1.36, WP]]
	var gr := [[0.0, Z], [0.09, Vector3(-0.05, 0.0, -0.04), EZ_OUT], [0.26, WR, EZ_SPR], [0.40, WR + Vector3(0.03, 0.0, -0.03)], [0.70, WR + Vector3(-0.04, 0.03, 0.05)], [0.98, WR + Vector3(0.02, -0.01, -0.02)], [1.24, WR + Vector3(0.012, 0.0, 0.0)], [1.36, WR]]
	if empty:
		gp.append_array([[1.56, RP, EZ_SPR], [1.66, RP + Vector3(0.004, 0.0, 0.0)], [1.78, RP + Vector3(0.006, -0.004, 0.008)], [1.92, RP], [2.26, Vector3(0.0, -0.006, 0.004), EZ_OUT], [2.40, Z]])
		gr.append_array([[1.56, RR, EZ_SPR], [1.66, RR], [1.78, RR + Vector3(0.0, -0.04, 0.06)], [1.92, RR], [2.26, Vector3(-0.02, 0.0, 0.01), EZ_OUT], [2.40, Z]])
	else:
		gp.append_array([[1.50, WP + Vector3(0.0, 0.004, 0.0)], [1.76, Vector3(0.0, -0.006, 0.004), EZ_OUT], [1.88, Z]])
		gr.append_array([[1.50, WR + Vector3(0.02, 0.0, 0.0)], [1.76, Vector3(-0.02, 0.0, 0.01), EZ_OUT], [1.88, Z]])
	c["gp"] = gp
	c["gr"] = gr
	# Mag pivots on its front lug (node origin): rock FORWARD (bottom forward) off the latch, then rip it clear
	var mp := [[0.0, Z], [0.24, Z], [0.34, Vector3(0.0, -0.004, -0.004), EZ_OUT], [0.54, Vector3(0.0, -0.20, -0.07), EZ_OUT], [0.66, POUCH, EZ_HOLD], [1.04, Vector3(0.0, -0.012, -0.010), EZ_OUT], [1.08, Vector3(0.0, -0.003, -0.002), EZ_IN], [1.24, Z]]
	var mr := [[0.0, Z], [0.24, Z], [0.34, Vector3(0.44, 0.0, 0.0), EZ_SPR], [0.54, Vector3(0.50, 0.0, -0.06)], [0.66, Vector3(0.6, 0.0, 0.3), EZ_HOLD], [1.04, Vector3(0.44, 0.0, 0.0), EZ_OUT], [1.24, Vector3(0.42, 0.0, 0.0)], [1.36, Z, EZ_IN]]
	var parts := {"mag": {"p": mp, "r": mr, "v": [[0.0, 1.0], [0.56, 0.0, EZ_HOLD], [0.76, 1.0, EZ_HOLD]]}}
	if empty:
		parts["bolt"] = {"p": [[0.0, Z], [1.64, Z], [1.70, Vector3(0.0, 0.0, 0.050), EZ_OUT], [1.76, Vector3(0.0, 0.0, 0.078), EZ_IO], [1.79, Vector3(0.0, 0.0, 0.078)], [1.82, Z, EZ_IN]]}
	c["parts"] = parts
	var lp := [[0.0, RL], [0.09, RL + Vector3(-0.010, -0.030, 0.030), EZ_OUT], [0.22, MG, EZ_OUT], [0.54, MG + Vector3(0.0, -0.20, -0.07)], [0.70, MG + POUCH], [1.24, MG], [1.30, MG + Vector3(0.0, -0.012, 0.0)], [1.36, MG + Vector3(0.0, 0.004, 0.0), EZ_IN], [1.44, MG + Vector3(-0.012, -0.03, 0.02), EZ_OUT]]
	var aw := [[0.0, 0.0], [0.17, 0.0], [0.22, 1.0], [0.54, 1.0], [0.57, 0.0], [0.72, 0.0], [0.76, 1.0], [1.30, 1.0], [1.36, 0.0]]
	var ld := [[0.0, Z], [0.22, DL_MAG, EZ_OUT], [0.54, DL_MAG], [0.70, DL_POUCH], [1.00, DL_MAG], [1.40, DL_MAG]]
	var ln := [[0.0, Z], [0.22, N_MAG, EZ_OUT], [1.30, N_MAG], [1.40, N_UP]]
	var hand := {"p": lp, "d": ld, "n": ln, "att": [["mag", MG, aw]]}
	if empty:
		ln.append_array([[1.56, Vector3(-0.6, -0.8, 0.0)], [1.90, Vector3(-0.6, -0.8, 0.0)], [2.16, Z], [2.40, Z]])
		lp.append_array([[1.58, KC + Vector3(0.0, 0.03, -0.01), EZ_OUT], [1.64, KC], [1.90, KC + Vector3(0.0, 0.01, 0.10)], [2.16, RL], [2.40, RL]])
		ld.append_array([[1.58, DL_HIGH], [1.90, DL_HIGH], [2.16, Z], [2.40, Z]])
		hand["att"].append(["bolt", KC, [[0.0, 0.0], [1.60, 0.0], [1.64, 1.0, EZ_OUT], [1.79, 1.0], [1.80, 0.0, EZ_LIN]]])
	else:
		lp.append_array([[1.60, RL], [1.88, RL]])
		ld.append_array([[1.60, Z], [1.88, Z]])
		ln.append_array([[1.60, Z], [1.88, Z]])
	c["arm_left"] = hand
	var imps := [[0.34, 0.30, 0, Vector3(0.004, 0.010, 0.002), Vector3(0.04, 0.0, -0.05)], [1.08, 0.20, 0, Vector3(0.0, 0.004, 0.0), Vector3(0.012, 0.0, 0.0)], [1.36, 0.38, 0, Vector3(0.0, 0.028, -0.012), Vector3(0.10, 0.0, 0.07)], [1.36, 0.34, 1, Z, Vector3(0.03, 0.0, -0.06)]]
	if empty:
		imps.append_array([[1.66, 0.26, 1, Z, Vector3(0.0, -0.06, 0.08)], [1.82, 0.36, 0, Vector3(0.012, -0.012, 0.008), Vector3(-0.05, 0.0, 0.10)], [1.82, 0.32, 1, Z, Vector3(0.02, 0.07, -0.10)]])
	c["imp"] = imps
	return c


func _update_reload_ak74() -> void:
	var t := reload_elapsed
	var empty := reload_was_empty
	if _reload_event(0.24, 1):
		_play_reload_sfx(_sfx_mag_out, 0.94)
		_rl_cam(-1.6, 0.6, -1.0)
	if _reload_event(0.56, 32):
		_spawn_dropped_mag(8)
	if _reload_event(0.70, 64):
		_rl_snd("cloth", null, 0.96)
	if _reload_event(1.08, 16):
		# Front lug hooks into the magwell: dull metal tick and a micro-pause before the rock
		_play_reload_sfx(_sfx_shell_in, 0.80)
		_rl_cam(0.8, 0.0, 0.3)
	if _reload_event(1.36, 2):
		_play_reload_sfx(_sfx_mag_in, 0.92)
		_rl_cam(2.8, -0.8, 1.6, -1.2)
	if _reload_event(1.40, 4):
		_commit_mag_ammo()
		if not empty:
			weapon_chambered[8] = true
		trauma = minf(1.0, trauma + 0.10)
	if empty and _reload_event(1.66, 128):
		_rl_snd("ak_bolt", _sfx_bolt, 1.0)
		_rl_cam(0.6, -1.4, -1.2)
	if empty and _reload_event(1.82, 8):
		weapon_chambered[8] = true
		if not _sfx_cod.has("ak_bolt"):
			_play_reload_sfx(_sfx_bolt, 0.92)
		_rl_cam(-2.2, 2.8, 3.0, -1.0, 0.12)
	_mw_play(_mw_clip("ak_e" if empty else "ak_t"), t)
	_mw_end(t)


# --------------------------------------------------------------------------------------------------- FAMAS F1
func _mw_clip_famas(empty: bool) -> Dictionary:
	var Z := Vector3.ZERO
	var RL: Vector3 = _mw_arm("arm_left")[5]
	var E := Vector3(0.0, -0.95, 0.30).normalized()
	var WP := Vector3(-0.140, 0.140, -0.160)
	var WR := Vector3(0.15, 0.95, -0.40)
	var CP := Vector3(-0.060, 0.080, -0.070)
	var CR := Vector3(0.10, 0.30, -0.10)
	var MG := Vector3(0.001, -0.118, 0.070)    # grip point on the rear bullpup mag body
	var MB := Vector3(0.001, -0.157, 0.077)    # floorplate
	var POUCH := E * 0.26 + Vector3(-0.12, -0.10, 0.06)
	var LEVER := Vector3(0.000, 0.040, -0.070)    # charging lever under the carry handle (hooked from above)
	var c := {}
	var gp := [[0.0, Z], [0.10, Vector3(-0.006, -0.014, 0.006), EZ_OUT], [0.30, WP, EZ_SPR], [0.64, WP + Vector3(-0.010, -0.016, 0.004)], [0.90, WP + Vector3(0.004, 0.006, -0.004)], [1.16, WP]]
	var gr := [[0.0, Z], [0.10, Vector3(0.04, 0.0, -0.04), EZ_OUT], [0.30, WR, EZ_SPR], [0.64, WR + Vector3(-0.03, 0.03, 0.05)], [0.90, WR + Vector3(0.02, -0.01, -0.02)], [1.16, WR]]
	if empty:
		gp.append_array([[1.42, CP, EZ_SPR], [1.58, CP + Vector3(0.0, 0.004, 0.0)], [1.78, CP], [2.10, Vector3(0.0, -0.006, 0.004), EZ_OUT], [2.25, Z]])
		gr.append_array([[1.42, CR, EZ_SPR], [1.58, CR + Vector3(0.02, 0.0, 0.0)], [1.78, CR], [2.10, Vector3(-0.02, 0.0, 0.01), EZ_OUT], [2.25, Z]])
	else:
		gp.append_array([[1.34, WP + Vector3(0.0, 0.004, 0.0)], [1.66, Vector3(0.0, -0.006, 0.004), EZ_OUT], [1.78, Z]])
		gr.append_array([[1.34, WR + Vector3(0.02, 0.0, 0.0)], [1.66, Vector3(-0.02, 0.0, 0.01), EZ_OUT], [1.78, Z]])
	c["gp"] = gp
	c["gr"] = gr
	var mp := [[0.0, Z], [0.24, Z], [0.28, E * 0.008, EZ_OUT], [0.50, E * 0.24, EZ_OUT], [0.66, POUCH, EZ_HOLD], [1.00, E * 0.07, EZ_OUT], [1.08, E * 0.045], [1.18, Z, EZ_IN]]
	var mr := [[0.0, Z], [0.28, Z], [0.50, Vector3(0.18, 0.0, 0.0), EZ_OUT], [0.66, Vector3(0.40, 0.0, 0.2), EZ_HOLD], [1.00, Vector3(0.14, 0.0, 0.0), EZ_OUT], [1.08, Vector3(0.08, 0.0, 0.0)], [1.18, Z, EZ_IN]]
	c["parts"] = {"mag": {"p": mp, "r": mr, "piv": Vector3(0.0, -0.05, 0.06), "v": [[0.0, 1.0], [0.54, 0.0, EZ_HOLD], [0.72, 1.0, EZ_HOLD]]}}
	var lp := [[0.0, RL], [0.10, RL + Vector3(-0.010, -0.030, 0.040), EZ_OUT], [0.24, MG, EZ_OUT], [0.50, MG + E * 0.24, EZ_OUT], [0.66, MG + POUCH], [1.08, MG + E * 0.045], [1.13, MB + E * 0.03], [1.18, MB, EZ_IN], [1.24, MB + Vector3(-0.010, -0.030, 0.010), EZ_OUT]]
	var aw := [[0.0, 0.0], [0.19, 0.0], [0.24, 1.0], [0.50, 1.0], [0.53, 0.0], [0.68, 0.0], [0.72, 1.0], [1.11, 1.0], [1.135, 0.0]]
	var ld := [[0.0, Z], [0.24, DL_MAG, EZ_OUT], [0.50, DL_MAG], [0.66, DL_POUCH], [1.00, DL_MAG], [1.20, DL_MAG]]
	if empty:
		lp.append_array([[1.42, LEVER + Vector3(-0.006, 0.020, -0.010), EZ_OUT], [1.52, LEVER, EZ_IO], [1.62, LEVER + Vector3(0.0, 0.004, 0.062), EZ_SNAP], [1.66, LEVER + Vector3(0.0, 0.004, 0.064)], [1.72, LEVER + Vector3(-0.01, 0.03, 0.06), EZ_OUT], [2.02, RL], [2.25, RL]])
		ld.append_array([[1.42, DL_HIGH], [1.72, DL_HIGH], [2.02, Z], [2.25, Z]])
	else:
		lp.append_array([[1.40, RL + Vector3(-0.01, -0.03, 0.02)], [1.60, RL], [1.78, RL]])
		ld.append_array([[1.44, Z], [1.78, Z]])
	var ln := [[0.0, Z], [0.24, N_MAG, EZ_OUT], [1.11, N_MAG], [1.15, N_UP], [1.26, N_UP]]
	if empty:
		ln.append_array([[1.42, N_DOWN], [1.72, N_DOWN], [2.02, Z], [2.25, Z]])
	else:
		ln.append_array([[1.44, Z], [1.78, Z]])
	c["arm_left"] = {"p": lp, "d": ld, "n": ln, "att": [["mag", MG, aw]]}
	var imps := [[0.28, 0.30, 0, Vector3(0.006, 0.010, 0.002), Vector3(0.03, -0.02, -0.06)], [1.18, 0.36, 0, Vector3(0.0, 0.026, -0.010), Vector3(0.09, 0.0, 0.06)], [1.18, 0.32, 1, Z, Vector3(0.0, 0.04, -0.05)]]
	if empty:
		imps.append_array([[1.60, 0.30, 1, Z, Vector3(0.0, -0.05, 0.07)], [1.66, 0.34, 0, Vector3(0.0, -0.010, 0.016), Vector3(-0.05, 0.0, -0.06)]])
	c["imp"] = imps
	return c


func _update_reload_famas() -> void:
	var t := reload_elapsed
	var empty := reload_was_empty
	if _reload_event(0.24, 1):
		_play_reload_sfx(_sfx_mag_out, 1.06)
		_rl_cam(-1.4, 0.4, 0.8)
	if _reload_event(0.54, 32):
		_spawn_dropped_mag(12)
	if _reload_event(0.66, 64):
		_rl_snd("cloth", null, 1.04)
	if _reload_event(1.18, 2):
		_play_reload_sfx(_sfx_mag_in, 1.06)
		_rl_cam(2.4, -0.6, -1.2, -1.0)
	if _reload_event(1.24, 4):
		_commit_mag_ammo()
		if not empty:
			weapon_chambered[12] = true
		trauma = minf(1.0, trauma + 0.09)
	if empty and _reload_event(1.66, 8):
		weapon_chambered[12] = true
		_play_reload_sfx(_sfx_bolt, 1.08)
		_rl_cam(-1.8, 1.6, 2.2, -0.8, 0.11)
	_mw_play(_mw_clip("famas_e" if empty else "famas_t"), t)
	_mw_end(t)


# --------------------------------------------------------------------------------------------------- M249 SAW
func _mw_clip_m249() -> Dictionary:
	var Z := Vector3.ZERO
	var RL: Vector3 = _mw_arm("arm_left")[5]
	var WP := Vector3(-0.100, 0.070, -0.160)
	var WR := Vector3(0.0, 0.70, -0.30)
	var KP := Vector3(-0.090, 0.070, -0.160)
	var KR := Vector3(0.04, 0.55, 0.35)
	var LID_OPEN := Vector3(-1.15, 0.0, 0.0)
	var LATCH := Vector3(0.000, 0.072, -0.060)     # TopCover rear half (rest space, rides the cover)
	var BOX := Vector3(-0.040, -0.098, -0.228)     # box left face
	var BOXB := Vector3(0.000, -0.164, -0.228)     # box underside (heave)
	var BELT := Vector3(-0.006, 0.050, -0.196)     # belt lying on the feed tray
	var KNOB := Vector3(0.0393, 0.014, -0.230)
	var KC := KNOB
	var c := {}
	c["gp"] = [[0.0, Z], [0.14, Vector3(-0.008, -0.022, 0.008), EZ_OUT], [0.46, WP, EZ_SPR], [0.62, WP + Vector3(0.0, -0.004, 0.0)], [1.02, WP + Vector3(-0.004, -0.010, 0.004)], [1.10, WP + Vector3(0.0, 0.010, 0.0), EZ_OUT], [1.40, WP + Vector3(-0.006, -0.012, 0.004)], [1.86, WP + Vector3(0.0, -0.026, 0.006)], [2.00, WP + Vector3(0.0, 0.004, 0.0), EZ_OUT], [2.40, WP], [2.56, WP + Vector3(0.0, 0.012, 0.0)], [2.66, WP], [2.86, KP, EZ_SPR], [3.08, KP + Vector3(0.006, -0.008, 0.008)], [3.18, KP], [3.40, Z, EZ_IO]]
	c["gr"] = [[0.0, Z], [0.14, Vector3(-0.06, 0.0, 0.05), EZ_OUT], [0.46, WR, EZ_SPR], [0.62, WR], [1.02, WR + Vector3(-0.03, 0.02, 0.04)], [1.10, WR + Vector3(0.03, 0.0, 0.0), EZ_OUT], [1.40, WR + Vector3(-0.03, 0.02, 0.03)], [1.86, WR + Vector3(-0.07, 0.02, 0.04)], [2.00, WR + Vector3(0.02, 0.0, 0.0), EZ_OUT], [2.40, WR], [2.56, WR + Vector3(0.04, 0.0, 0.0)], [2.66, WR], [2.86, KR, EZ_SPR], [3.08, KR + Vector3(0.0, -0.04, 0.06)], [3.18, KR], [3.40, Z, EZ_IO]]
	var parts := {}
	# The hand lifts the cover a third of the way and flicks it: the lid swings on open under its own momentum, so the
	# raised forearm never climbs high enough for its sleeve end to hang in view
	parts["top_cover"] = {"r": [[0.0, Z], [0.28, Z, EZ_LIN], [0.36, LID_OPEN * 0.30, EZ_OUT], [0.52, LID_OPEN, EZ_SPR], [2.50, LID_OPEN], [2.54, LID_OPEN * 0.92, EZ_OUT], [2.60, Z, EZ_IN]]}
	parts["mag"] = {"p": [[0.0, Z], [0.70, Z], [0.80, Vector3(0.0, -0.012, 0.0), EZ_OUT], [1.00, Vector3(-0.03, -0.26, 0.02), EZ_IN], [1.30, Vector3(-0.06, -0.34, 0.10), EZ_HOLD], [1.70, Vector3(-0.012, -0.05, 0.0), EZ_OUT], [1.86, Vector3(0.0, -0.014, 0.0)], [1.94, Z, EZ_IN]], "v": [[0.0, 1.0], [1.00, 0.0, EZ_HOLD], [1.36, 1.0, EZ_HOLD]]}
	parts["ammo_belt"] = {"p": [[0.0, Z], [0.56, Z], [0.74, Vector3(-0.07, -0.12, 0.0), EZ_OUT], [1.96, Vector3(-0.06, -0.12, 0.0), EZ_HOLD], [2.16, Vector3(-0.006, -0.004, 0.0), EZ_OUT], [2.22, Z]], "r": [[0.0, Z], [0.56, Z], [0.74, Vector3(0.0, 0.0, 0.50), EZ_OUT], [1.96, Vector3(0.0, 0.0, 0.50), EZ_HOLD], [2.16, Vector3(0.0, 0.0, 0.05), EZ_OUT], [2.22, Z]], "v": [[0.0, 1.0], [0.74, 0.0, EZ_HOLD], [1.98, 1.0, EZ_HOLD]]}
	parts["charge"] = {"p": [[0.0, Z], [2.92, Z], [3.04, Vector3(0.0, 0.0, 0.072), EZ_IO], [3.065, Vector3(0.0, 0.0, 0.072)], [3.09, Z, EZ_IN]]}
	c["parts"] = parts
	var lp := [[0.0, RL], [0.14, RL + Vector3(-0.010, -0.030, 0.030), EZ_OUT], [0.26, LATCH + Vector3(0.0, 0.02, 0.0), EZ_OUT], [0.30, LATCH], [0.48, LATCH + Vector3(-0.03, 0.05, 0.02)], [0.62, BELT + Vector3(-0.02, 0.0, 0.0), EZ_OUT], [0.74, BELT + Vector3(-0.08, -0.10, 0.0), EZ_OUT], [0.82, BOX], [1.00, BOX + Vector3(-0.03, -0.26, 0.02), EZ_IN], [1.30, BOXB + Vector3(-0.06, -0.34, 0.10)], [1.70, BOXB + Vector3(-0.012, -0.05, 0.0)], [1.94, BOXB], [2.04, BOXB + Vector3(-0.02, -0.03, 0.03), EZ_OUT], [2.10, BELT + Vector3(-0.04, -0.06, 0.0)], [2.18, BELT + Vector3(0.0, 0.012, 0.0)], [2.24, BELT, EZ_IN], [2.29, BELT + Vector3(0.0, 0.014, 0.0)], [2.34, BELT, EZ_IN], [2.44, LATCH + Vector3(0.0, 0.03, 0.0)], [2.62, LATCH], [2.70, LATCH + Vector3(-0.01, 0.03, 0.02), EZ_OUT], [2.86, KC + Vector3(0.0, 0.03, -0.01), EZ_OUT], [2.92, KC], [3.14, KC + Vector3(0.0, 0.01, 0.10)], [3.40, RL]]
	var w_lid := [[0.0, 0.0], [0.26, 0.0], [0.30, 1.0], [0.33, 1.0], [0.39, 0.0], [2.44, 0.0], [2.50, 1.0], [2.64, 1.0], [2.68, 0.0]]
	var w_ch := [[0.0, 0.0], [2.88, 0.0], [2.92, 1.0, EZ_OUT], [3.065, 1.0], [3.075, 0.0, EZ_LIN]]
	var ld := [[0.0, Z], [0.26, DL_HIGH, EZ_OUT], [0.62, DL_HIGH], [0.82, DL_SIDE], [1.20, DL_POUCH], [1.60, DL_MAG], [1.98, DL_MAG], [2.14, DL_HIGH], [2.80, DL_HIGH], [3.16, DL_HIGH], [3.40, Z]]
	var ln := [[0.0, Z], [0.26, N_DOWN, EZ_OUT], [0.62, N_DOWN], [0.80, N_IN], [1.00, N_IN], [1.30, N_UP], [1.96, N_UP], [2.10, N_DOWN], [2.70, N_DOWN], [2.86, Vector3(-1.0, -0.2, 0.0)], [3.14, Vector3(-1.0, -0.2, 0.0)], [3.40, Z]]
	c["arm_left"] = {"p": lp, "d": ld, "n": ln, "att": [["top_cover", LATCH, w_lid], ["mag", BOXB, [[0.0, 0.0], [1.34, 0.0], [1.38, 1.0], [1.94, 1.0], [1.98, 0.0]]], ["mag", BOX, [[0.0, 0.0], [0.78, 0.0], [0.82, 1.0], [0.98, 1.0], [1.01, 0.0]]], ["charge", KC, w_ch]]}
	c["imp"] = [[0.30, 0.36, 0, Vector3(0.0, -0.008, 0.0), Vector3(-0.03, 0.0, 0.0)], [1.00, 0.36, 0, Vector3(0.0, 0.014, 0.0), Vector3(0.04, 0.0, 0.0)], [1.94, 0.40, 0, Vector3(0.0, 0.024, -0.008), Vector3(0.07, 0.0, 0.05)], [1.94, 0.40, 1, Z, Vector3(0.0, 0.03, -0.05)], [2.24, 0.16, 0, Vector3(0.0, -0.004, 0.0), Vector3(-0.012, 0.0, 0.0)], [2.34, 0.16, 0, Vector3(0.0, -0.004, 0.0), Vector3(-0.012, 0.0, 0.0)], [2.60, 0.42, 0, Vector3(0.0, -0.036, 0.006), Vector3(-0.11, 0.0, 0.03)], [2.60, 0.40, 1, Z, Vector3(0.02, -0.04, 0.07)], [2.94, 0.26, 1, Z, Vector3(0.0, -0.05, 0.07)], [3.09, 0.32, 0, Vector3(0.012, -0.012, 0.010), Vector3(-0.04, 0.0, 0.08)], [3.09, 0.32, 1, Z, Vector3(0.02, 0.05, -0.08)]]
	return c


func _update_reload_m249() -> void:
	var t := reload_elapsed
	if _reload_event(0.30, 1):
		_rl_snd("lmg_cover_open", _sfx_bolt, 1.0)
		_rl_cam(1.4, -0.6, -1.0)
	if _reload_event(0.66, 2):
		_rl_snd("lmg_belt", _sfx_mag_out, 0.96)
	if _reload_event(1.00, 32):
		_spawn_dropped_mag(10)
		_play_reload_sfx(_sfx_mag_out, 0.78)
		_rl_cam(0.8, 0.6, 0.6)
	if _reload_event(1.20, 128):
		_rl_snd("cloth", null, 0.9)
	if _reload_event(1.94, 4):
		_play_reload_sfx(_sfx_mag_in, 0.76)
		_rl_cam(2.6, -1.0, -1.4, -1.0, 0.08)
	if _reload_event(2.16, 16):
		_rl_snd("lmg_belt", _sfx_shell_in, 1.04)
	if _reload_event(2.60, 8):
		_commit_mag_ammo()
		_rl_snd("lmg_cover_slam", _sfx_bolt, 1.0)
		_rl_cam(-3.8, 0.8, -1.6, -1.8, 0.20)
	if _reload_event(2.96, 256):
		_rl_snd("bolt_open", _sfx_bolt, 0.84)
		_rl_cam(0.6, -1.2, -1.0)
	if _reload_event(3.09, 64):
		weapon_chambered[10] = true
		_play_reload_sfx(_sfx_bolt, 0.88)
		_rl_cam(-1.8, 2.2, 2.4, -0.8, 0.10)
	_mw_play(_mw_clip("m249"), t)
	var lid_rot: Vector3 = _kf(_mw_clip("m249")["parts"]["top_cover"]["r"], t)
	_pose_optic_hood(Vector3.ZERO, lid_rot, Vector3(0.0, 0.0371, -0.3087))
	if t > 2.60 and t < 2.90:
		var sh := sin((t - 2.60) * 66.0) * exp(-(t - 2.60) * 13.0)
		reload_pos_off += Vector3(0.0016, 0.0030, 0.0008) * sh
		reload_rot_off += Vector3(0.012, 0.003, 0.016) * sh
	_mw_end(t)


# --------------------------------------------------------------------------------------------------- SAWED-OFF DB
func _mw_clip_db() -> Dictionary:
	var Z := Vector3.ZERO
	var RL: Vector3 = _mw_arm("arm_left")[5]
	var WP := Vector3(-0.050, 0.095, -0.180)
	var WR := Vector3(0.30, 0.40, -0.55)
	var BRE := Vector3(-0.008, 0.028, -0.030)   # rear face of the two fresh shells (rest space; rides them into the chambers)
	var FORE := RL + Vector3(-0.004, 0.010, 0.040)
	var c := {}
	c["gp"] = [[0.0, Z], [0.12, Vector3(-0.004, 0.010, 0.0), EZ_OUT], [0.22, Vector3(-0.020, 0.030, -0.010), EZ_IN], [0.36, WP, EZ_SPR], [0.60, WP + Vector3(-0.008, -0.014, 0.004)], [0.86, WP + Vector3(0.004, 0.006, -0.004)], [1.30, WP], [1.46, WP + Vector3(0.0, -0.016, 0.006), EZ_IO], [1.58, Vector3(-0.020, 0.040, -0.020), EZ_SNAP], [1.80, Vector3(0.0, -0.006, 0.004), EZ_OUT], [1.95, Z]]
	c["gr"] = [[0.0, Z], [0.12, Vector3(0.06, 0.0, 0.0), EZ_OUT], [0.22, Vector3(-0.08, 0.10, -0.12), EZ_IN], [0.36, WR, EZ_SPR], [0.60, WR + Vector3(-0.04, 0.03, 0.06)], [0.86, WR + Vector3(0.02, -0.01, -0.02)], [1.30, WR], [1.46, WR + Vector3(-0.12, 0.0, 0.02), EZ_IO], [1.58, Vector3(0.10, 0.10, -0.12), EZ_SNAP], [1.80, Vector3(-0.02, 0.0, 0.01), EZ_OUT], [1.95, Z]]
	c["arm_left"] = {"p": [[0.0, RL], [0.20, RL + Vector3(-0.008, -0.020, 0.020)], [0.32, RL + Vector3(-0.04, -0.12, 0.10), EZ_OUT], [0.56, BRE + Vector3(-0.10, -0.26, 0.20)], [0.86, BRE + Vector3(0.0, 0.0, 0.09), EZ_OUT], [1.32, BRE], [1.40, FORE + Vector3(0.0, -0.02, 0.0), EZ_OUT], [1.95, RL]], "d": [[0.0, Z], [0.30, DL_POUCH], [0.86, DL_MAG], [1.32, DL_MAG], [1.50, Z], [1.95, Z]], "n": [[0.0, Z], [0.32, Z], [0.86, Vector3(0.65, 0.30, -0.70)], [1.32, Vector3(0.65, 0.30, -0.70)], [1.50, Z]], "att": [["mag", BRE, [[0.0, 0.0], [0.80, 0.0], [0.86, 1.0], [1.30, 1.0], [1.34, 0.0]]]]}
	c["imp"] = [[0.22, 0.30, 0, Vector3(0.0, -0.020, 0.006), Vector3(-0.10, 0.0, 0.03)], [0.22, 0.28, 1, Z, Vector3(0.0, 0.04, -0.06)], [0.98, 0.22, 0, Vector3(0.0, 0.008, -0.004), Vector3(0.03, 0.0, 0.02)], [1.24, 0.22, 0, Vector3(0.0, 0.008, -0.004), Vector3(0.03, 0.0, 0.02)], [1.58, 0.34, 0, Vector3(0.0, 0.022, 0.006), Vector3(0.14, 0.0, -0.05)], [1.58, 0.32, 1, Z, Vector3(0.02, -0.05, 0.08)]]
	return c


func _update_reload_sawed_off() -> void:
	# Break-action DB: downward wrist-flick cracks the barrels open (hulls kicked back past the lens) -> two punchy
	# staggered thumb shoves -> violent upward wrist-whip snaps the breech shut
	var t := reload_elapsed
	if _reload_event(0.24, 1):
		weapon_chambered[11] = false
		_rl_snd("db_open", _sfx_bolt, 1.0)
		_rl_cam(-2.4, 0.6, 1.4, 0.0, 0.04)
		for _hi in range(maxi(1, _magnum_spent_count)):
			_eject_brass_casing(WEAPONS[11], true)
	if _reload_event(0.56, 64):
		_rl_snd("cloth", null, 1.0)
	if _reload_event(0.98, 2):
		_play_reload_sfx(_sfx_shell_in, 0.96)
		_rl_cam(1.0, -0.4, 0.6)
	if _reload_event(1.24, 4):
		_play_reload_sfx(_sfx_shell_in, 1.04)
		_rl_cam(1.0, 0.4, 0.6)
		_commit_mag_ammo()
	if _reload_event(1.58, 8):
		weapon_chambered[11] = true
		_rl_snd("db_shut", _sfx_bolt, 1.0)
		_rl_cam(3.4, -1.2, -2.0, -1.4, 0.14)
	var open_u := _cod_ease_out((t - 0.20) / 0.10) - 0.07 * maxf(0.0, _cod_punch(t, 0.30, 0.20))
	var shut_u := pow(smoothstep(1.48, 1.58, t), 2.0)
	var hinge := open_u * (1.0 - shut_u)
	var hinge_piv := Vector3(0.0, 0.004, -0.032)
	var hinge_rot := Vector3(-0.62 * hinge, 0.0, 0.0)
	_pose_part("barrel", Vector3.ZERO, hinge_rot, hinge_piv)
	_pose_optic_hood(Vector3.ZERO, hinge_rot, hinge_piv)
	# Shells ride along the tilted bore: out with the extractor, back in from the fingers, two staggered shoves home
	var shell_slide := 0.11 * smoothstep(0.24, 0.40, t)
	if t >= 0.56:
		shell_slide = lerpf(0.30, 0.09, _cod_ease_out((t - 0.56) / 0.30))
	if t >= 0.86:
		shell_slide = lerpf(lerpf(0.09, 0.046, pow(smoothstep(0.90, 0.98, t), 2.0)), 0.0, pow(smoothstep(1.16, 1.24, t), 2.0))
	var drop := Vector3(-0.10, -0.26, 0.20) * (1.0 - _cod_ease_out((t - 0.56) / 0.30)) if (t >= 0.56 and t < 0.86) else Vector3.ZERO
	var shell_vis := t < 0.40 or t >= 0.62
	_pose_part("mag", Basis.from_euler(hinge_rot) * Vector3(0.0, 0.0, shell_slide) + drop, hinge_rot, hinge_piv, shell_vis)
	_mw_play(_mw_clip("db"), t)
	_mw_end(t)


# --------------------------------------------------------------------------------------------------- .44 MAGNUM
func _mw_clip_magnum() -> Dictionary:
	var Z := Vector3.ZERO
	var RL: Vector3 = _mw_arm("arm_left")[5]
	var HP := Vector3(-0.030, 0.090, -0.170)
	var HR := Vector3(0.22, 0.28, -0.36)
	var LP := Vector3(-0.030, 0.080, -0.170)
	var LR := Vector3(0.12, 0.30, -0.50)
	var OPEN := Vector3(0.0, 0.0, 1.32)
	var PUSH := Vector3(-0.034, 0.004, -0.128)    # cylinder flank (fingers push it out through the frame window)
	var ROD := Vector3(-0.015, 0.002, -0.172)     # ejector rod head ahead of the cylinder (rest space, rides the crane)
	var SL := Vector3(-0.015, 0.004, -0.100)      # speedloader rear face / knob (rest space, rides the loader)
	var c := {}
	c["gp"] = [[0.0, Z], [0.10, Vector3(-0.004, -0.010, 0.004), EZ_OUT], [0.26, HP, EZ_SPR], [0.30, HP], [0.38, HP + Vector3(0.0, 0.012, 0.022), EZ_SNAP], [0.62, HP + Vector3(0.0, 0.010, 0.018)], [0.74, HP], [0.90, LP, EZ_OUT], [1.20, LP + Vector3(0.0, -0.004, 0.0)], [1.50, LP], [1.58, LP + Vector3(-0.016, 0.004, 0.0), EZ_IN], [1.66, LP + Vector3(-0.010, 0.0, 0.0), EZ_OUT], [2.06, Vector3(0.0, -0.006, 0.004), EZ_OUT], [2.24, Z]]
	c["gr"] = [[0.0, Z], [0.10, Vector3(-0.04, 0.0, 0.06), EZ_OUT], [0.26, HR, EZ_SPR], [0.30, HR], [0.38, HR + Vector3(0.52, 0.0, -0.06), EZ_SNAP], [0.62, HR + Vector3(0.48, 0.0, -0.06)], [0.74, HR], [0.90, LR, EZ_OUT], [1.20, LR + Vector3(0.02, 0.0, 0.0)], [1.50, LR], [1.58, LR + Vector3(0.10, 0.0, 0.40), EZ_IN], [1.66, LR + Vector3(0.06, 0.0, 0.30), EZ_OUT], [2.06, Vector3(-0.02, 0.0, 0.01), EZ_OUT], [2.24, Z]]
	var crane_piv := Vector3(-0.006, -0.020, 0.0)
	var parts := {}
	parts["crane"] = {"piv": crane_piv, "r": [[0.0, Z], [0.12, Z], [0.21, OPEN * 1.04, EZ_SNAP], [0.27, OPEN, EZ_IO], [1.56, OPEN], [1.62, Z, EZ_IN]]}
	parts["speed_loader"] = {"p": [[0.0, Vector3(0.0, 0.0, 0.11)], [0.86, Vector3(-0.04, -0.10, 0.22)], [1.04, Vector3(0.0, 0.0, 0.040), EZ_OUT], [1.10, Vector3(0.0, 0.0, 0.030)], [1.20, Z, EZ_IN], [1.34, Z], [1.50, Vector3(-0.02, -0.04, 0.16), EZ_OUT]], "r": [[0.0, Z], [1.24, Z], [1.32, Vector3(0.0, 0.0, -0.55), EZ_SNAP], [1.50, Vector3(0.0, 0.0, -0.30)]], "v": [[0.0, 0.0], [0.86, 1.0, EZ_HOLD], [1.48, 0.0, EZ_HOLD]]}
	c["parts"] = parts
	var lp := [[0.0, RL], [0.08, RL], [0.14, PUSH + Vector3(-0.012, 0.0, 0.0), EZ_OUT], [0.21, PUSH + Vector3(-0.030, 0.0, 0.0), EZ_SNAP], [0.30, PUSH + Vector3(-0.034, -0.02, 0.0)], [0.38, ROD + Vector3(0.0, -0.01, -0.03), EZ_OUT], [0.42, ROD, EZ_IN], [0.47, ROD + Vector3(0.0, 0.0, -0.016), EZ_OUT], [0.54, ROD, EZ_IN], [0.62, ROD + Vector3(-0.02, -0.03, -0.03), EZ_OUT], [0.80, SL + Vector3(-0.04, -0.10, 0.24)], [1.46, SL + Vector3(-0.02, -0.04, 0.16)], [1.56, RL + Vector3(-0.03, -0.04, 0.06), EZ_OUT], [1.80, RL], [2.24, RL]]
	var ld := [[0.0, Z], [0.14, DL_SIDE, EZ_OUT], [0.36, DL_MAG], [0.62, DL_MAG], [0.86, DL_POUCH], [1.10, DL_MAG], [1.46, DL_MAG], [1.80, Z], [2.24, Z]]
	c["arm_left"] = {"p": lp, "d": ld, "n": [[0.0, Z], [0.14, Vector3(1.0, 0.2, 0.0)], [0.30, Vector3(1.0, 0.2, 0.0)], [0.38, Vector3(0.0, 0.2, 1.0)], [0.62, Vector3(0.0, 0.2, 1.0)], [0.86, Vector3(0.0, 0.2, -1.0)], [1.46, Vector3(0.0, 0.2, -1.0)], [1.80, Z], [2.24, Z]], "tw": [[0.0, 0.0], [1.24, 0.0], [1.32, -0.45, EZ_SNAP], [1.46, -0.30], [1.80, 0.0]], "att": [["crane", ROD, [[0.0, 0.0], [0.38, 0.0], [0.42, 1.0, EZ_IN], [0.45, 1.0], [0.48, 0.3], [0.52, 0.3], [0.54, 1.0, EZ_IN], [0.58, 1.0], [0.62, 0.0]]], ["speed_loader", SL, [[0.0, 0.0], [0.86, 1.0, EZ_HOLD], [1.44, 1.0], [1.48, 0.0]]]]}
	c["imp"] = [[0.21, 0.24, 0, Vector3(-0.004, 0.004, 0.0), Vector3(0.02, 0.0, 0.05)], [0.42, 0.14, 0, Vector3(0.0, 0.008, 0.0), Vector3(0.05, 0.0, 0.0)], [0.54, 0.14, 0, Vector3(0.0, 0.008, 0.0), Vector3(0.05, 0.0, 0.0)], [1.20, 0.28, 0, Vector3(0.0, 0.014, -0.006), Vector3(0.05, 0.0, 0.0)], [1.28, 0.22, 1, Z, Vector3(0.0, 0.0, -0.05)], [1.62, 0.36, 0, Vector3(-0.010, 0.006, 0.0), Vector3(0.02, 0.0, 0.12)], [1.62, 0.34, 1, Z, Vector3(0.02, -0.05, 0.10)]]
	return c


func _update_reload_magnum() -> void:
	var t := reload_elapsed
	if _reload_event(0.14, 1):
		_rl_snd("revolver_open", _sfx_mag_out, 1.0)
		_rl_cam(-1.0, 1.2, -1.6)
	if _reload_event(0.42, 2):
		var cyl_w := weapon_pivot.to_global(Vector3(-0.045, 0.015, -0.130))
		if _w_parts.has("cylinder") and not (_w_parts["cylinder"] as Array).is_empty():
			var cn := _w_parts["cylinder"][0] as Node3D
			if is_instance_valid(cn) and cn.is_inside_tree():
				cyl_w = cn.global_position
		for _c in range(maxi(1, _magnum_spent_count)):
			_eject_brass_casing(WEAPONS[6], false, cyl_w)
		_rl_cam(2.0, 0.0, 0.6)
	if _reload_event(0.54, 16):
		_play_reload_sfx(_sfx_shell_in, 0.70)
		_rl_cam(1.6, 0.0, 0.4)
	if _reload_event(0.86, 64):
		_rl_snd("cloth", null, 1.1)
	if _reload_event(1.20, 4):
		_play_reload_sfx(_sfx_shell_in, 0.88)
		_rl_cam(1.4, -0.4, 0.4)
	if _reload_event(1.30, 128):
		_play_reload_sfx(_sfx_mag_in, 1.30)
	if _reload_event(1.62, 8):
		_commit_mag_ammo()
		weapon_chambered[6] = true
		_rl_snd("revolver_snap", _sfx_mag_in, 1.0)
		_rl_cam(0.8, -1.6, 3.6, -1.2, 0.12)
	_mw_play(_mw_clip("magnum"), t)
	var twist := smoothstep(1.24, 1.32, t)
	_pose_part("cylinder", Vector3.ZERO, Vector3(0.0, 0.0, _revolver_cyl_angle + twist * (TAU / 24.0)))
	_mw_end(t)


# --------------------------------------------------------------------------------------------------- M1 GARAND
func _mw_clip_garand() -> Dictionary:
	# Authored on the empty timeline (1.90 s); the tactical reload runs it 0.24 s late after the op-rod yank + PING
	var Z := Vector3.ZERO
	var RR: Vector3 = _mw_arm("arm_right")[5]
	# Rifle presented low, close and turned across the body (muzzle up-left, butt under the firing arm): the open
	# receiver and barrel read on the diagonal, the stock stays below the reaching sleeve, and the support forearm runs
	# down and back so its cuff leaves the bottom edge (swept: no sleeve end in frame at any beat, arms <= 14.1 %)
	var GP := Vector3(-0.060, 0.030, -0.150)
	var GR := Vector3(0.20, 0.60, 0.45)
	var CL := Vector3(0.000, 0.045, -0.068)    # top round of the en-bloc clip (rest space, rides the clip); thumb on top
	var CLEAR := Vector3(0.070, 0.105, 0.030)
	var DL_G := Vector3(-0.20, -0.55, 0.81)
	var DR_G := Vector3(0.50, -0.72, 0.48)
	var c := {}
	c["gp"] = [[0.0, Z], [0.12, Vector3(-0.006, -0.012, 0.006), EZ_OUT], [0.30, GP, EZ_SPR], [0.62, GP + Vector3(0.0, -0.004, 0.0)], [0.78, GP + Vector3(0.0, -0.010, 0.0), EZ_OUT], [0.92, GP + Vector3(0.0, 0.002, 0.0)], [1.06, GP + Vector3(0.0, -0.012, 0.0), EZ_OUT], [1.19, GP], [1.48, GP + Vector3(0.0, -0.004, 0.004)], [1.78, Vector3(0.0, -0.006, 0.004), EZ_OUT], [1.90, Z]]
	c["gr"] = [[0.0, Z], [0.12, Vector3(-0.04, 0.0, -0.05), EZ_OUT], [0.30, GR, EZ_SPR], [0.62, GR], [0.78, GR + Vector3(-0.04, 0.0, 0.0), EZ_OUT], [0.92, GR], [1.06, GR + Vector3(-0.05, 0.0, 0.0), EZ_OUT], [1.19, GR], [1.48, GR + Vector3(0.0, 0.0, -0.04)], [1.78, Vector3(-0.02, 0.0, 0.01), EZ_OUT], [1.90, Z]]
	c["parts"] = {"mag": {"p": [[0.0, Vector3(0.10, -0.22, 0.14)], [0.40, Vector3(0.03, 0.12, 0.0), EZ_OUT], [0.46, Vector3(0.0, 0.085, 0.0), EZ_IO], [0.62, Vector3(0.0, 0.040, 0.0), EZ_OUT], [0.76, Vector3(0.0, 0.034, 0.0)], [0.92, Vector3(0.0, 0.032, 0.0)], [1.06, Vector3(0.0, -0.015, 0.0), EZ_IN]], "r": [[0.0, Vector3(0.0, 0.0, 0.5)], [0.40, Vector3(0.10, 0.0, 0.0), EZ_OUT], [0.46, Z]], "v": [[0.0, 0.0], [0.30, 1.0, EZ_HOLD], [1.22, 0.0, EZ_HOLD]]},
		# Locked open over the empty well; the clip thumbed down trips the catch and the op-rod slams home with the thumb
		# clear (1.19 s, the bolt_close beat and camera kick), a hair of bounce off the receiver
		"op_rod": {"p": [[0.0, Vector3(0.0, 0.0, GARAND_OPROD_TRAVEL)], [1.175, Vector3(0.0, 0.0, GARAND_OPROD_TRAVEL)], [1.205, Z, EZ_IN], [1.225, Vector3(0.0, 0.0, 0.0025), EZ_OUT], [1.25, Z, EZ_IN]]}}
	var rp := [[0.0, RR], [0.12, RR + Vector3(0.010, -0.010, 0.020), EZ_OUT], [0.28, CL + Vector3(0.10, -0.22, 0.14)], [0.40, CL + Vector3(0.03, 0.12, 0.0)], [1.06, CL], [1.10, CL + Vector3(0.004, 0.02, 0.0), EZ_OUT], [1.18, CLEAR, EZ_SNAP], [1.30, CLEAR + Vector3(0.0, -0.01, 0.02)], [1.62, RR, EZ_IO], [1.90, RR]]
	var w := [[0.0, 0.0], [0.26, 0.0], [0.32, 1.0], [0.76, 1.0], [0.84, 0.6], [0.88, 0.6], [0.92, 1.0, EZ_IN], [1.07, 1.0], [1.10, 0.0, EZ_LIN]]
	c["arm_left"] = {"d": [[0.0, Z], [0.30, DL_G], [1.54, DL_G], [1.90, Z]]}
	c["arm_right"] = {"p": rp, "d": [[0.0, Z], [0.24, DR_LOW], [0.40, DR_G], [1.12, DR_G], [1.30, DR_LOW], [1.62, Z], [1.90, Z]], "n": [[0.0, Z], [0.24, Z], [0.40, N_DOWN], [1.10, N_DOWN], [1.30, Z]], "att": [["mag", CL, w]]}
	c["imp"] = [[0.76, 0.24, 0, Vector3(0.0, -0.010, 0.0), Vector3(-0.04, 0.0, 0.0)], [1.06, 0.22, 0, Vector3(0.0, -0.010, 0.0), Vector3(-0.04, 0.0, 0.0)], [1.19, 0.38, 0, Vector3(0.0, -0.016, 0.024), Vector3(-0.08, 0.02, 0.09)], [1.19, 0.34, 1, Z, Vector3(0.02, 0.06, -0.08)]]
	return c


func _update_reload_garand() -> void:
	var t := reload_elapsed
	var o := 0.0 if reload_was_empty else 0.24
	if not reload_was_empty and _reload_event(0.20, 16):
		# Tactical top-off: rounds still in the ejected clip go back to the bandolier
		ammo_reserve[13] += ammo_in_mag[13]
		ammo_in_mag[13] = 0
		weapon_chambered[13] = false
		if sfx_casing and _sfx_garand_ping:
			sfx_casing.stream = _sfx_garand_ping
			sfx_casing.pitch_scale = randf_range(0.98, 1.04)
			sfx_casing.play()
		_spawn_garand_clip_eject()
		_rl_cam(-1.6, 1.4, 1.8, 0.0, 0.04)
	if _reload_event(0.18 + o, 1):
		weapon_chambered[13] = false
		_rl_snd("cloth", null, 1.0)
	if _reload_event(0.76 + o, 2):
		_play_reload_sfx(_sfx_mag_in, 1.10)
		_rl_cam(-1.2, 0.0, 0.4)
	if _reload_event(1.06 + o, 32):
		_play_reload_sfx(_sfx_mag_in, 1.22)
		_rl_cam(-1.6, 0.0, 0.6)
	if _reload_event(1.19 + o, 4):
		_commit_mag_ammo()
		weapon_chambered[13] = true
		_rl_snd("bolt_close", _sfx_bolt, 1.06)
		_rl_cam(-2.8, 1.6, 2.6, -1.4, 0.14)
	var tt := t - o
	_mw_play(_mw_clip("garand"), tt)
	if not reload_was_empty and t < o + 0.30:
		# Tactical: the rifle rolls breech-up, the firing hand snaps forward onto the op-rod handle and yanks it
		# rearward to PING the part-spent clip out; the clip timeline then takes over from this pose
		var reach := _cod_ease_out(t / 0.12)
		var w_clip := smoothstep(o, o + 0.30, t)
		var yp := Vector3(-0.044, 0.070, -0.024) * reach + Vector3(0.0, 0.012, 0.014) * _cod_punch(t, 0.18, 0.32)
		var yr := Vector3(0.12, 0.22, 0.40) * reach + Vector3(0.05, 0.0, -0.04) * _cod_punch(t, 0.18, 0.32)
		reload_pos_off = yp.lerp(reload_pos_off, w_clip)
		reload_rot_off = yr.lerp(reload_rot_off, w_clip)
		# The op-rod rides the yank all the way back and stays there (bolt locked open over the empty well) until the
		# clip timeline slams it home
		var rod_back := _cod_ease_out(clampf((t - 0.13) / 0.06, 0.0, 1.0))
		if t < o:
			_pose_part("op_rod", Vector3(0.0, 0.0, GARAND_OPROD_TRAVEL * rod_back))
		if t < o + 0.10:
			var RR: Vector3 = _mw_arm("arm_right")[5]
			var u_ret := smoothstep(0.22, o + 0.10, t)
			var to_rod := RR.lerp(GARAND_OP_HANDLE + Vector3(0.0, 0.0, GARAND_OPROD_TRAVEL * rod_back), reach)
			_mw_hand_set("arm_right", to_rod.lerp(RR + Vector3(0.010, -0.010, 0.020), u_ret), DR_SIDE.lerp(DR_LOW, u_ret))
	_reload_settle(t)
	if t >= reload_dur:
		is_reloading = false
		_reset_weapon_parts()


# --------------------------------------------------------------------------------------------------- KAR98K
func _mw_clip_kar() -> Dictionary:
	var Z := Vector3.ZERO
	var RR: Vector3 = _mw_arm("arm_right")[5]
	var KP := Vector3(-0.030, 0.110, -0.240)
	var KR := Vector3(0.06, 0.26, 0.40)
	var KNOB := Vector3(0.0272, -0.0561, -0.0033)
	var KH := KNOB                                    # bolt knob (rest space, rides the bolt)
	var FRC := Vector3(0.000, 0.021, -0.056)          # stripper clip's top round (rest space, rides the clip)
	var c := {}
	var s0 := 0.66
	var sl := 0.13
	var gp := [[0.0, Z], [0.10, Vector3(-0.006, -0.012, 0.006), EZ_OUT], [0.30, KP, EZ_SPR]]
	var gr := [[0.0, Z], [0.10, Vector3(-0.04, 0.0, -0.05), EZ_OUT], [0.30, KR, EZ_SPR]]
	var fr_p := [[0.0, Vector3(0.10, -0.20, 0.14)], [0.50, Vector3(0.02, 0.15, 0.0), EZ_OUT], [0.60, Vector3(0.0, 0.120, 0.0), EZ_IO]]
	for k in range(5):
		var ta := s0 + sl * float(k)
		var y0 := 0.120 - 0.022 * float(k)
		fr_p.append([ta + 0.03, Vector3(0.0, y0 - 0.004, 0.0), EZ_IO])
		fr_p.append([ta + 0.08, Vector3(0.0, y0 - 0.022, 0.0), EZ_IN])
		gp.append([ta + 0.08, KP + Vector3(0.0, -0.007, 0.0), EZ_IN])
		gp.append([ta + sl, KP, EZ_OUT])
		gr.append([ta + 0.08, KR + Vector3(-0.025, 0.0, 0.0), EZ_IN])
		gr.append([ta + sl, KR, EZ_OUT])
	fr_p.append_array([[1.36, Vector3(0.06, 0.12, 0.02), EZ_OUT]])
	gp.append_array([[1.52, KP], [1.60, KP + Vector3(0.0, 0.0, -0.010), EZ_IN], [1.67, KP + Vector3(0.0, -0.006, 0.0)], [2.04, Vector3(0.0, -0.006, 0.004), EZ_OUT], [2.20, Z]])
	gr.append_array([[1.52, KR], [1.60, KR], [1.67, KR + Vector3(-0.02, 0.0, -0.04)], [2.04, Vector3(-0.02, 0.0, 0.01), EZ_OUT], [2.20, Z]])
	c["gp"] = gp
	c["gr"] = gr
	c["parts"] = {
		"bolt": {"p": [[0.0, Z], [0.24, Z], [0.38, Vector3(0.0, 0.0, 0.082), EZ_OUT], [1.52, Vector3(0.0, 0.0, 0.082)], [1.60, Z, EZ_IN]], "r": [[0.0, Z], [0.14, Z], [0.24, Vector3(0.0, 0.0, 1.05), EZ_SNAP], [1.60, Vector3(0.0, 0.0, 1.05)], [1.67, Z, EZ_IN]]},
		"feed_round": {"p": fr_p, "r": [[0.0, Vector3(0.3, 0.0, 0.4)], [0.50, Vector3(0.10, 0.0, 0.0), EZ_OUT], [0.60, Z], [1.30, Z], [1.38, Vector3(0.0, 0.0, -0.9), EZ_OUT]], "v": [[0.0, 0.0], [0.44, 1.0, EZ_HOLD], [1.38, 0.0, EZ_HOLD]]},
	}
	var rp := [[0.0, RR], [0.06, RR + Vector3(0.0, -0.008, 0.010), EZ_OUT], [0.14, KH, EZ_OUT], [0.40, KH + Vector3(0.0, 0.06, 0.08)], [0.48, FRC + Vector3(0.10, -0.20, 0.14), EZ_OUT], [0.50, FRC + Vector3(0.02, 0.15, 0.0)], [1.30, FRC + Vector3(0.0, 0.01, 0.0)], [1.38, FRC + Vector3(0.07, 0.15, 0.03), EZ_OUT], [1.48, KH + Vector3(0.01, 0.06, 0.09)], [1.80, KH], [2.04, RR, EZ_IO], [2.20, RR]]
	c["arm_left"] = {"d": [[0.0, Z], [0.30, DL_HOLD], [1.84, DL_HOLD], [2.20, Z]]}
	c["arm_right"] = {"p": rp, "d": [[0.0, Z], [0.14, DR_SIDE, EZ_OUT], [0.42, DR_SIDE], [0.50, DR_FLAT], [1.32, DR_FLAT], [1.44, DR_SIDE], [1.82, DR_SIDE], [2.06, Z], [2.20, Z]], "n": [[0.0, Z], [0.14, Vector3(-1.0, 0.3, 0.0)], [0.42, Vector3(-1.0, 0.3, 0.0)], [0.50, N_DOWN], [1.32, N_DOWN], [1.46, Vector3(-1.0, 0.3, 0.0)], [1.82, Vector3(-1.0, 0.3, 0.0)], [2.06, Z]], "att": [["bolt", KH, [[0.0, 0.0], [0.11, 0.0], [0.14, 1.0, EZ_OUT], [0.38, 1.0], [0.42, 0.0]]], ["feed_round", FRC, [[0.0, 0.0], [0.46, 0.0], [0.50, 1.0], [1.30, 1.0], [1.34, 0.0]]], ["bolt", KH, [[0.0, 0.0], [1.46, 0.0], [1.51, 1.0, EZ_OUT], [1.76, 1.0], [1.82, 0.0]]]]}
	c["imp"] = [[0.14, 0.22, 1, Z, Vector3(0.0, 0.03, -0.07)], [0.36, 0.26, 0, Vector3(0.0, 0.0, 0.010), Vector3(0.02, 0.0, 0.03)], [1.60, 0.36, 0, Vector3(0.0, -0.012, -0.016), Vector3(-0.07, 0.0, 0.08)], [1.66, 0.30, 1, Z, Vector3(0.02, -0.04, 0.08)]]
	return c


func _update_reload_kar98k() -> void:
	var t := reload_elapsed
	if _reload_event(0.18, 1):
		weapon_chambered[14] = false
		if _sniper_pending_eject:
			_sniper_pending_eject = false
			_eject_brass_casing(WEAPONS[14], false)
		_rl_snd("bolt_open", _sfx_bolt, 1.0)
		_rl_cam(-1.0, 1.0, -2.0)
	if _reload_event(0.36, 2):
		_rl_cam(0.8, -0.6, 0.8)
	for k in range(5):
		if _reload_event(0.66 + 0.13 * float(k) + 0.08, 64 << k):
			_play_reload_sfx(_sfx_shell_in, 1.02 + 0.04 * float(k))
			_rl_cam(-0.7, 0.0, 0.2)
	if _reload_event(1.32, 4):
		_commit_mag_ammo()
	if _reload_event(1.60, 8):
		weapon_chambered[14] = true
		_rl_snd("bolt_close", _sfx_bolt, 1.0)
		_rl_cam(-2.6, 1.4, 2.8, -1.2, 0.12)
	_mw_play(_mw_clip("kar"), t)
	_mw_end(t)


# --------------------------------------------------------------------------------------------------- HEAVY CROSSBOW
func _mw_clip_xbow() -> Dictionary:
	var Z := Vector3.ZERO
	var RR: Vector3 = _mw_arm("arm_right")[5]
	var STR0 := Vector3(0.000, 0.026, -0.400)    # slack bowstring out by the limbs (fingers hook it from above)
	var LATCH := Vector3(0.000, 0.026, -0.110)   # string drawn back into the trigger latch
	var NK := Vector3(0.000, 0.016, -0.095)      # bolt shaft just ahead of the nock (rest space, rides it)
	var c := {}
	c["gp"] = [[0.0, Z], [0.20, Vector3(-0.030, 0.030, -0.040), EZ_OUT], [0.50, Vector3(-0.036, 0.024, -0.034)], [0.56, Vector3(-0.030, 0.034, -0.050), EZ_OUT], [0.76, Vector3(-0.060, 0.075, -0.130), EZ_SPR], [1.04, Vector3(-0.060, 0.072, -0.128)], [1.30, Vector3(0.0, -0.006, 0.004), EZ_OUT], [1.52, Z]]
	c["gr"] = [[0.0, Z], [0.20, Vector3(-0.18, 0.22, -0.16), EZ_OUT], [0.50, Vector3(-0.22, 0.22, -0.18)], [0.56, Vector3(-0.12, 0.20, -0.14), EZ_OUT], [0.76, Vector3(0.28, 0.50, -0.40), EZ_SPR], [1.04, Vector3(0.30, 0.52, -0.40)], [1.30, Vector3(-0.02, 0.0, 0.01), EZ_OUT], [1.52, Z]]
	c["parts"] = {"bow_arrow": {"p": [[0.0, Vector3(0.0, 0.12, 0.10)], [0.62, Vector3(0.06, -0.10, 0.16)], [0.80, Vector3(0.0, 0.055, -0.12), EZ_OUT], [0.88, Vector3(0.0, 0.002, -0.12), EZ_IO], [0.95, Vector3(0.0, 0.0, -0.04), EZ_OUT], [0.99, Vector3(0.0, 0.0, -0.032)], [1.04, Z, EZ_IN]], "r": [[0.0, Z], [0.62, Vector3(0.5, 0.0, 0.0)], [0.80, Vector3(0.10, 0.0, 0.0), EZ_OUT], [0.88, Z]], "v": [[0.0, 0.0], [0.64, 1.0, EZ_HOLD]]}}
	var rp := [[0.0, RR], [0.10, STR0, EZ_OUT], [0.16, STR0 + Vector3(0.0, 0.0, 0.010)], [0.50, LATCH, EZ_IO], [0.54, LATCH + Vector3(0.02, 0.02, 0.02), EZ_OUT], [0.62, NK + Vector3(0.06, -0.10, 0.16), EZ_OUT], [1.04, NK], [1.10, NK + Vector3(0.02, 0.03, 0.02), EZ_OUT], [1.36, RR, EZ_IO], [1.52, RR]]
	c["arm_left"] = {"d": [[0.0, Z], [0.20, DL_HOLD], [1.20, DL_HOLD], [1.52, Z]]}
	c["arm_right"] = {"p": rp, "d": [[0.0, Z], [0.10, DR_LOW, EZ_OUT], [0.50, Vector3(0.40, -0.55, 0.73)], [0.62, DR_LOW], [1.10, DR_SIDE], [1.36, Z], [1.52, Z]], "n": [[0.0, Z], [0.10, N_DOWN], [0.54, N_DOWN], [0.66, N_DOWN], [1.10, N_DOWN], [1.36, Z]], "att": [["bow_arrow", NK, [[0.0, 0.0], [0.62, 0.0], [0.66, 1.0], [1.04, 1.0], [1.08, 0.0]]]]}
	c["imp"] = [[0.49, 0.30, 0, Vector3(0.0, 0.018, 0.014), Vector3(0.07, 0.0, 0.03)], [0.88, 0.22, 0, Vector3(0.0, -0.006, 0.0), Vector3(-0.02, 0.0, 0.0)], [1.04, 0.28, 0, Vector3(0.0, 0.0, 0.010), Vector3(0.02, 0.0, 0.03)]]
	return c


func _update_reload_crossbow() -> void:
	var t := reload_elapsed
	if _reload_event(0.10, 1):
		if _sfx_bow_draw:
			_play_reload_sfx(_sfx_bow_draw, 1.15)
	if _reload_event(0.50, 2):
		_play_reload_sfx(_sfx_bolt, 1.36)
		_rl_cam(-2.2, 1.0, 1.6, -0.8, 0.08)
	if _reload_event(0.88, 16):
		_rl_cam(-0.6, 0.0, 0.2)
	if _reload_event(1.04, 4):
		if _sfx_bow_nock:
			_play_reload_sfx(_sfx_bow_nock, randf_range(0.97, 1.04))
		else:
			_play_reload_sfx(_sfx_shell_in, 1.2)
		_commit_mag_ammo()
		weapon_chambered[15] = true
		_rl_cam(1.2, -0.6, 0.6)
	_mw_play(_mw_clip("xbow"), t)
	# Draw strain: a micro-tremor that builds to the latch
	var effort := smoothstep(0.16, 0.48, t) * (1.0 - smoothstep(0.48, 0.52, t))
	var tremble := (sin(t * 57.0) * 0.6 + sin(t * 83.0) * 0.4) * effort
	reload_pos_off += Vector3(0.0015, 0.0012, 0.0) * tremble
	reload_rot_off += Vector3(0.006, 0.0, 0.008) * tremble
	_mw_end(t)


# --------------------------------------------------------------------------------------------------- RPG-7
func _mw_clip_rpg() -> Dictionary:
	var Z := Vector3.ZERO
	var RL: Vector3 = _mw_arm("arm_left")[5]
	var LP := Vector3(-0.060, 0.080, -0.260)
	var LR := Vector3(0.28, 1.00, 0.08)
	var GRIP := Vector3(-0.001, -0.018, -0.560)  # warhead motor body behind the nose (rest space); palm on its left/under side
	var c := {}
	c["gp"] = [[0.0, Z], [0.18, Vector3(0.0, -0.024, 0.010), EZ_OUT], [0.48, LP, EZ_SPR], [0.70, LP + Vector3(0.0, 0.004, 0.0)], [0.96, LP + Vector3(0.0, -0.020, 0.004)], [1.20, LP + Vector3(0.0, -0.006, 0.0)], [1.40, LP + Vector3(0.0, 0.0, 0.010)], [1.64, LP], [1.90, Vector3(0.0, -0.020, 0.010), EZ_IO], [2.12, Vector3(0.0, 0.004, -0.002), EZ_OUT], [2.35, Z]]
	c["gr"] = [[0.0, Z], [0.18, Vector3(-0.06, 0.0, 0.04), EZ_OUT], [0.48, LR, EZ_SPR], [0.70, LR], [0.96, LR + Vector3(-0.07, 0.0, 0.02)], [1.20, LR + Vector3(-0.02, 0.0, 0.0)], [1.40, LR], [1.64, LR], [1.90, Vector3(-0.06, 0.0, 0.02), EZ_IO], [2.12, Vector3(0.01, 0.0, 0.0), EZ_OUT], [2.35, Z]]
	c["parts"] = {"warhead": {"p": [[0.0, Vector3(0.06, -0.24, -0.10)], [0.62, Vector3(0.06, -0.24, -0.10)], [0.92, Vector3(0.0, -0.012, -0.17), EZ_OUT], [1.00, Vector3(0.0, 0.0, -0.16)], [1.24, Vector3(0.0, 0.0, -0.040), EZ_IO], [1.32, Z, EZ_IN]], "r": [[0.0, Vector3(0.4, 0.0, 0.0)], [0.62, Vector3(0.4, 0.0, 0.0)], [0.92, Vector3(0.04, 0.0, 0.0), EZ_OUT], [1.00, Z], [1.32, Z], [1.40, Vector3(0.0, 0.0, 0.42), EZ_SNAP], [1.90, Vector3(0.0, 0.0, 0.42)], [2.20, Z]], "v": [[0.0, 0.0], [0.60, 1.0, EZ_HOLD]]}}
	var lp := [[0.0, RL], [0.18, RL + Vector3(-0.010, -0.030, 0.030), EZ_OUT], [0.40, GRIP + Vector3(0.10, -0.30, 0.10), EZ_OUT], [0.60, GRIP + Vector3(0.06, -0.24, -0.10)], [1.44, GRIP], [1.50, GRIP + Vector3(-0.02, -0.03, 0.04), EZ_OUT], [1.90, RL], [2.35, RL]]
	# Warhead held out at the muzzle, far left: the forearm runs out and back toward the shoulder so the sleeve leaves
	# the left edge (a low DL_MAG / DL_SIDE forearm ended in view for most of the heave)
	var DL_RPG := Vector3(-0.62, -0.30, 0.72)
	c["arm_left"] = {"p": lp, "d": [[0.0, Z], [0.40, DL_POUCH], [0.62, DL_RPG], [1.46, DL_RPG], [1.90, Z], [2.35, Z]], "n": [[0.0, Z], [0.40, Z], [0.62, Vector3(0.8, 0.6, 0.0)], [1.46, Vector3(0.8, 0.6, 0.0)], [1.90, Z]], "tw": [[0.0, 0.0], [1.32, 0.0], [1.40, 0.40, EZ_SNAP], [1.50, 0.40], [1.80, 0.0]], "att": [["warhead", GRIP, [[0.0, 0.0], [0.56, 0.0], [0.62, 1.0], [1.42, 1.0], [1.47, 0.0]]]]}
	c["imp"] = [[0.48, 0.40, 0, Vector3(0.0, -0.010, 0.0), Vector3(-0.03, 0.0, 0.02)], [0.92, 0.40, 0, Vector3(0.0, -0.016, 0.0), Vector3(-0.05, 0.0, 0.0)], [1.32, 0.30, 0, Vector3(0.0, 0.004, 0.018), Vector3(0.02, 0.0, 0.0)], [1.40, 0.40, 0, Vector3(0.0, 0.006, 0.024), Vector3(0.04, 0.0, -0.06)], [1.40, 0.40, 1, Z, Vector3(0.0, 0.03, -0.05)]]
	return c


func _update_reload_rpg7() -> void:
	var t := reload_elapsed
	if _reload_event(0.30, 1):
		_rl_snd("cloth", _sfx_mag_out, 0.9)
	if _reload_event(0.92, 16):
		_rl_cam(1.8, 0.0, -0.6)
	if _reload_event(1.32, 32):
		_play_reload_sfx(_sfx_mag_out, 0.70)
	if _reload_event(1.40, 2):
		_rl_snd("rpg_lock", _sfx_mag_in, 1.0)
		_commit_mag_ammo()
		weapon_chambered[17] = true
		_rl_cam(-2.4, -1.6, -2.4, -1.2, 0.14)
	_mw_play(_mw_clip("rpg"), t)
	_mw_end(t)


# --------------------------------------------------------------------------------------------------- M2 FLAMETHROWER
# Tank swap: roll the wand so the fuel canister (the fore-grip) faces the support hand, quarter-turn it off its bayonet
# lock, pull it clear and let the empty fall; a fresh canister comes up from the pouch, indexes, seats with a palm
# shove and twists home; then the igniter is tested (the pilot pops alight) before the wand comes back to the ready.
var _flamer_relit: bool = false # the tank-swap igniter test has relit the pilot (shown again before the swap ends)
var _flamer_relight_pop: float = 0.0 # 1 -> 0 flare of a freshly lit pilot


func _mw_clip_flamer() -> Dictionary:
	var Z := Vector3.ZERO
	var RL: Vector3 = _mw_arm("arm_left")[5]
	var CAN := FLAMER_CAN_C
	var WP := Vector3(-0.050, 0.120, -0.120)
	var WR := Vector3(0.14, 0.34, -0.60)
	var MP := Vector3(-0.020, 0.052, -0.050)
	var MR := Vector3(0.06, 0.14, -0.20)
	var TP := Vector3(-0.012, 0.044, -0.040)
	var TR := Vector3(0.12, 0.06, -0.06)
	var TW := Vector3(0.0, 0.0, 1.10)             # bayonet quarter-turn (counter-clockwise from behind: palm rolls under)
	var PULL := Vector3(0.0, -0.040, -0.030)      # clear of the brackets: down and a little forward
	var DROP := PULL + Vector3(-0.020, -0.200, -0.040)
	var POUCH := Vector3(-0.160, -0.300, 0.160)
	var ALIGN := Vector3(0.0, -0.050, -0.020)
	var N0 := Vector3(0.94, 0.34, 0.0)            # palm low on the canister's left flank
	var N1 := Basis(Vector3.BACK, TW.z) * N0      # ...rolled under it by the turn
	var c := {}
	c["gp"] = [[0.0, Z], [0.10, Vector3(-0.006, -0.016, 0.006), EZ_OUT], [0.32, WP, EZ_SPR], [0.58, WP + Vector3(0.0, -0.004, 0.0)], [0.80, WP + Vector3(-0.006, -0.012, 0.004)],
		[1.00, WP + Vector3(0.004, 0.006, -0.002), EZ_OUT], [1.40, WP + Vector3(0.0, -0.004, 0.0)], [1.84, WP + Vector3(0.0, 0.004, 0.0)], [2.14, WP],
		[2.40, MP, EZ_IO], [2.62, TP, EZ_IO], [2.80, TP + Vector3(0.0, -0.004, 0.002)], [3.0, Z, EZ_IO]]
	c["gr"] = [[0.0, Z], [0.10, Vector3(-0.05, 0.0, 0.05), EZ_OUT], [0.32, WR, EZ_SPR], [0.58, WR + Vector3(0.0, 0.0, 0.03)], [0.80, WR + Vector3(-0.04, 0.02, 0.05)],
		[1.00, WR + Vector3(0.02, -0.01, -0.02), EZ_OUT], [1.40, WR], [1.84, WR + Vector3(0.02, 0.0, -0.02)], [2.14, WR],
		[2.40, MR, EZ_IO], [2.62, TR, EZ_IO], [2.80, TR + Vector3(-0.02, 0.0, 0.0)], [3.0, Z, EZ_IO]]
	c["parts"] = {"mag": {
		"piv": CAN,
		"p": [[0.0, Z], [0.58, Z], [0.78, PULL, EZ_OUT], [0.90, DROP, EZ_IN], [1.22, POUCH, EZ_HOLD], [1.62, ALIGN, EZ_OUT], [1.72, ALIGN * 0.62], [1.84, Z, EZ_IN]],
		"r": [[0.0, Z], [0.34, Z], [0.58, TW, EZ_IO], [0.78, TW], [0.90, TW + Vector3(-0.50, 0.0, 0.30), EZ_IN], [1.22, TW + Vector3(0.40, 0.0, -0.30), EZ_HOLD],
			[1.62, TW, EZ_OUT], [1.88, TW], [2.12, Z, EZ_IO]],
		"v": [[0.0, 1.0], [0.86, 0.0, EZ_HOLD], [1.22, 1.0, EZ_HOLD]],
	}}
	c["arm_left"] = {
		"p": [[0.0, RL], [0.10, RL + Vector3(-0.010, -0.020, 0.020), EZ_OUT], [0.30, CAN, EZ_IO], [0.82, CAN + PULL], [0.94, CAN + DROP * 0.5 + Vector3(-0.04, -0.06, 0.04), EZ_OUT],
			[1.20, CAN + POUCH, EZ_IO], [1.62, CAN + ALIGN], [1.84, CAN], [2.30, CAN], [2.60, RL, EZ_IO], [3.0, RL]],
		"d": [[0.0, Z], [0.30, DL_MAG, EZ_OUT], [0.84, DL_MAG], [1.00, DL_POUCH], [1.24, DL_POUCH], [1.62, DL_MAG], [2.30, DL_MAG], [2.60, Z], [3.0, Z]],
		"n": [[0.0, Z], [0.30, N0, EZ_OUT], [0.58, N1, EZ_IO], [0.84, N1], [1.00, N_UP], [1.62, N1], [1.88, N1], [2.12, N0, EZ_IO], [2.30, N0], [2.60, Z], [3.0, Z]],
		"tw": [[0.0, 0.0], [0.34, 0.0], [0.58, 0.35, EZ_IO], [0.84, 0.35], [1.20, 0.0], [1.62, 0.35], [1.88, 0.35], [2.12, 0.0, EZ_IO], [3.0, 0.0]],
		"att": [["mag", CAN, [[0.0, 0.0], [0.24, 0.0], [0.30, 1.0], [0.80, 1.0], [0.84, 0.0], [1.18, 0.0], [1.24, 1.0], [2.24, 1.0], [2.40, 0.0]]]],
	}
	c["imp"] = [[0.40, 0.22, 1, Z, Vector3(0.0, 0.0, 0.05)], [0.58, 0.26, 0, Vector3(0.0, -0.008, 0.004), Vector3(-0.03, 0.0, 0.02)],
		[0.70, 0.30, 0, Vector3(0.006, -0.010, -0.006), Vector3(0.02, 0.02, -0.04)], [1.84, 0.34, 0, Vector3(0.0, 0.022, -0.010), Vector3(0.08, 0.0, 0.05)],
		[1.84, 0.30, 1, Z, Vector3(0.0, 0.03, -0.05)], [2.12, 0.30, 0, Vector3(0.004, -0.006, 0.004), Vector3(-0.03, 0.0, 0.06)],
		[2.12, 0.26, 1, Z, Vector3(0.01, -0.03, 0.06)], [2.54, 0.28, 0, Vector3(0.0, 0.004, 0.012), Vector3(0.04, 0.0, 0.0)]]
	return c


func _update_reload_flamer() -> void:
	var t := reload_elapsed
	if _reload_event(0.10, 1):
		_rl_snd("cloth", null, 0.92)
	if _reload_event(0.40, 2):
		_play_reload_sfx(_sfx_flashlight_click, 0.72, -2.0)
		_rl_cam(0.4, 0.3, 0.8)
	if _reload_event(0.49, 4):
		_play_reload_sfx(_sfx_flashlight_click, 0.80, -2.0)
	if _reload_event(0.58, 8):
		_play_reload_sfx(_sfx_mag_out, 0.80)
		_rl_cam(-1.4, 0.4, 1.0)
	if _reload_event(0.86, 16):
		_spawn_dropped_mag(16)
	if _reload_event(1.10, 32):
		_rl_snd("cloth", null, 0.98)
	if _reload_event(1.84, 64):
		_play_reload_sfx(_sfx_mag_in, 0.82)
		_rl_cam(2.4, -0.6, -1.2, -1.0)
	if _reload_event(1.96, 128):
		_play_reload_sfx(_sfx_flashlight_click, 0.74, -2.0)
	if _reload_event(2.12, 256):
		_commit_mag_ammo()
		weapon_chambered[16] = true
		_rl_snd("rpg_lock", _sfx_mag_in, 1.18)
		_rl_cam(-1.2, 1.2, 1.8, -0.6, 0.06)
	if _reload_event(2.52, 512):
		# Igniter test: the pilot pops alight and flares before it settles to its idle flicker
		_flamer_relit = true
		_flamer_relight_pop = 1.0
		_ensure_flamer_pilot()
		_play_on(sfx_flame_fx, _sfx_flame_ignite, randf_range(1.12, 1.20), -9.0)
		_play_reload_sfx(_sfx_flashlight_click, 1.25, -3.0)
		_rl_cam(-0.6, 0.0, 0.5)
	_mw_play(_mw_clip("flamer"), t)
	_mw_end(t)


# --------------------------------------------------------------------------------------------------- BENELLI M4
func _update_reload_benelli(delta: float) -> void:
	# Interruptible shell-by-shell: brisk rhythmic thumb shoves into the underside port (palm rides the shell), a
	# receiver bump per shell; empty = roll onto the left side and an overhand rack of the right-side bolt handle
	reload_shell_timer += delta
	var Z := Vector3.ZERO
	var RL: Vector3 = _mw_arm("arm_left")[5]
	var cant_p := Vector3(-0.034, 0.100, -0.060)
	var cant_r := Vector3(0.22, 0.30, -0.96)
	var rack_p := Vector3(-0.056, 0.080, -0.046)
	var rack_r := Vector3(0.16, 0.26, 0.62)
	var CADDY := Vector3(-0.160, -0.450, 0.050)
	var SH_OFF := Vector3(0.0, -0.004, 0.028)       # shell base (thumb drives it from below-behind)
	var N_SH := Vector3(0.25, 1.0, -0.35)
	var N_KN := Vector3(-0.6, -0.8, 0.0)
	var KNOB := Vector3(0.0349, 0.0272, -0.1679)
	var KC := KNOB
	var mag_cap := get_weapon_mag_size(9)
	var p_start := Vector3(0.0, -0.145, -0.105)
	var p_port := Vector3(0.0, -0.042, -0.128)
	var p_enter := Vector3(0.0, -0.016, -0.158)
	var p_seat := Vector3(0.0, -0.008, -0.195)
	if reload_shell_phase == 0:
		if is_instance_valid(_benelli_shell_rig):
			_benelli_shell_rig.visible = false
		_pose_part("lifter", Vector3.ZERO)
		var u := _cod_ease_out(reload_shell_timer / 0.24)
		if reload_cancel_req and ammo_in_mag[9] > 0:
			reload_shell_phase = 2
			reload_shell_timer = 0.0
			reload_flags = 0
			_shotgun_exit_arm_p = RL.lerp(CADDY, u)
			_shotgun_exit_arm_r = Vector3.ZERO
			return
		var antic := sin(clampf(reload_shell_timer / 0.12, 0.0, 1.0) * PI)
		reload_pos_off = cant_p * _cod_spring_over(reload_shell_timer / 0.24) + Vector3(0.0, -0.010, 0.004) * antic
		reload_rot_off = cant_r * _cod_spring_over(reload_shell_timer / 0.24)
		_mw_hand_set("arm_left", RL.lerp(CADDY, u), DL_POUCH * u + _mw_gun_basis() * (_mw_arm("arm_left")[2] as Vector3) * (1.0 - u))
		if reload_shell_timer >= 0.24:
			reload_shell_phase = 1
			reload_shell_timer = 0.0
			reload_flags = 0
	elif reload_shell_phase == 1:
		var st := reload_shell_timer
		var bump := _cod_punch(st, 0.27, 0.14) if st < 0.41 else 0.0
		var bob := sin(clampf(st / 0.38, 0.0, 1.0) * PI)
		var tq_sh := _cod_torque(st, 0.28, 0.16) if st < 0.44 else 0.0
		reload_pos_off = cant_p + Vector3(0.0, 0.020 * bump - 0.006 * bob, -0.010 * bump)
		reload_rot_off = cant_r + Vector3(-0.06 * bump, 0.025 * tq_sh, 0.08 * bump + 0.03 * bob - 0.03 * tq_sh)
		var lift_u := sin(smoothstep(0.13, 0.31, st) * PI) if (st >= 0.13 and st < 0.31) else 0.0
		_pose_part("lifter", Vector3(0.0, 0.012 * lift_u, 0.0), Vector3(0.24 * lift_u, 0.0, 0.0))
		var sp := p_start
		var sr := Vector3(0.38, 0.18, 0.14)
		var vis := true
		if st < 0.14:
			var a := _cod_ease_out(st / 0.14)
			sp = p_start.lerp(p_port, a)
			sr = Vector3(0.38, 0.18, 0.14).lerp(Vector3(0.22, 0.0, 0.0), a)
		elif st < 0.22:
			var b := smoothstep(0.14, 0.22, st)
			sp = p_port.lerp(p_enter, b)
			sr = Vector3(lerpf(0.22, 0.08, b), 0.0, 0.0)
		elif st < 0.30:
			var cc := pow(smoothstep(0.22, 0.29, st), 1.5)
			sp = p_enter.lerp(p_seat, cc)
			sr = Vector3(lerpf(0.08, 0.0, cc), 0.0, 0.0)
			vis = cc < 0.90
		else:
			vis = false
			sp = p_seat
		if is_instance_valid(_benelli_shell_rig):
			_benelli_shell_rig.visible = vis
			_benelli_shell_rig.position = sp
			_benelli_shell_rig.rotation = sr
		# Palm rides the shell base 1:1 up to the port and through the shove, then snaps back down to the caddy
		var palm := sp + Vector3(0.0, 0.0, 0.024) + SH_OFF
		var dl := DL_MAG
		if st < 0.06:
			palm = CADDY.lerp(palm, _cod_ease_out(st / 0.06))
		elif st >= 0.30:
			palm = (p_seat + Vector3(0.0, 0.0, 0.024) + SH_OFF).lerp(CADDY, _cod_ease_out((st - 0.30) / 0.08))
			dl = DL_MAG.lerp(DL_POUCH, smoothstep(0.30, 0.38, st))
		_mw_hand_set("arm_left", palm, dl, 0.0, N_SH)
		if st >= 0.28 and not (reload_flags & 1):
			reload_flags |= 1
			_play_reload_sfx(_sfx_shell_in, randf_range(1.00, 1.08))
			_rl_cam(1.2, -0.4, 0.8)
			if ammo_in_mag[9] < mag_cap and ammo_reserve[9] > 0:
				ammo_in_mag[9] += 1
				ammo_reserve[9] -= 1
				trauma = minf(1.0, trauma + 0.05)
		if st >= 0.38 or (reload_cancel_req and ammo_in_mag[9] > 0 and (st >= 0.30 or (st < 0.14 and not reload_was_empty))):
			if reload_cancel_req or ammo_in_mag[9] >= mag_cap or ammo_reserve[9] <= 0:
				_shotgun_exit_arm_p = palm
				_shotgun_exit_arm_r = Vector3.ZERO
				reload_shell_phase = 2
				reload_shell_timer = 0.0
				reload_flags = 0
				_pose_part("lifter", Vector3.ZERO)
				if is_instance_valid(_benelli_shell_rig):
					_benelli_shell_rig.visible = false
			else:
				reload_shell_timer = 0.0
				reload_flags = 0
	elif reload_shell_phase == 2:
		if is_instance_valid(_benelli_shell_rig):
			_benelli_shell_rig.visible = false
		_pose_part("lifter", Vector3.ZERO)
		var et := reload_shell_timer
		var exit_dur := 0.56 if reload_was_empty else (0.14 if reload_cancel_req else 0.26)
		var start_palm: Vector3 = _shotgun_exit_arm_p if _shotgun_exit_arm_p != Vector3.ZERO else CADDY
		if reload_was_empty:
			# Roll onto the left side, overhand grab of the bolt handle, snatch back (0.20..0.27), release slams it home
			var roll_in := _cod_spring_over(et / 0.18)
			var roll_out := smoothstep(0.38, exit_dur, et)
			var rack := 0.0
			if et < 0.29:
				rack = _cod_ease_out((et - 0.20) / 0.07)
			else:
				rack = 1.0 - pow(smoothstep(0.29, 0.32, et), 2.0)
			var pk_r := _cod_punch(et, 0.31, 0.26)
			var tq_r := _cod_torque(et, 0.31, 0.26)
			var tq_y := _cod_torque(et, 0.20, 0.20)
			reload_pos_off = cant_p.lerp(rack_p, roll_in).lerp(Vector3.ZERO, roll_out) + Vector3(0.010, -0.010, 0.008) * pk_r
			reload_rot_off = cant_r.lerp(rack_r, roll_in).lerp(Vector3.ZERO, roll_out) + Vector3(-0.03, 0.0, 0.08) * pk_r + Vector3(0.02, 0.06, -0.08) * tq_r + Vector3(0.0, -0.05, 0.07) * tq_y
			_pose_part("bolt", Vector3(0.0, 0.0, 0.068 * rack))
			var reach := _cod_ease_out(et / 0.18)
			var on_knob := KC + Vector3(0.0, 0.0, 0.068 * rack)
			var palm := start_palm.lerp(on_knob, reach)
			if et > 0.30:
				palm = (KC + Vector3(0.0, 0.01, 0.068)).lerp(RL, smoothstep(0.30, exit_dur, et))
			var dl := DL_MAG.lerp(DL_HIGH, reach).lerp(_mw_gun_basis() * (_mw_arm("arm_left")[2] as Vector3), smoothstep(0.34, exit_dur, et))
			_mw_hand_set("arm_left", palm, dl, 0.0, N_KN.lerp(_mw_arm("arm_left")[3] as Vector3, smoothstep(0.34, exit_dur, et)))
			if et >= 0.20 and not (reload_flags & 2):
				reload_flags |= 2
				_rl_snd("bolt_open", _sfx_bolt, 1.12)
				_rl_cam(0.6, -1.0, -1.0)
			if et >= 0.31 and not (reload_flags & 4):
				reload_flags |= 4
				weapon_chambered[9] = true
				_play_reload_sfx(_sfx_bolt, 0.96)
				_rl_cam(-2.0, 2.4, 2.6, -1.0, 0.10)
		else:
			var u := _cod_ease_out(et / exit_dur)
			reload_pos_off = cant_p.lerp(Vector3.ZERO, u)
			reload_rot_off = cant_r.lerp(Vector3.ZERO, u)
			_mw_hand_set("arm_left", start_palm.lerp(RL, u), DL_MAG.lerp(_mw_gun_basis() * (_mw_arm("arm_left")[2] as Vector3), u))
		if reload_shell_timer >= exit_dur:
			weapon_chambered[9] = true
			is_reloading = false
			reload_cancel_req = false
			_reset_weapon_parts()


# --------------------------------------------------------------------------------------------------- SPRINGFIELD M1903
func _update_reload_hunting(delta: float) -> void:
	# Interruptible per-round bolt-action: 90-degree lift with a rifle counter-roll, forceful pull, each .30-06 thumbed
	# from the fingers into the open breech with a tactile dip, then a forceful bolt throw and 90-degree lock-down
	reload_shell_timer += delta
	var RR: Vector3 = _mw_arm("arm_right")[5]
	var cant_p := Vector3(-0.040, 0.110, -0.220)
	var cant_r := Vector3(0.20, 0.26, 0.42)
	var KNOB := Vector3(0.0366, 0.0248, -0.0520)
	var KH := KNOB
	var FR := Vector3(0.000, 0.053, -0.140)   # the round's case head over the open breech (thumb presses it down)
	var N_KN := Vector3(-1.0, 0.3, 0.0)
	var mag_cap := get_weapon_mag_size(7)
	var lw := 1.0
	if reload_shell_phase == 0:
		lw = _cod_ease_out(reload_shell_timer / 0.30)
	elif reload_shell_phase == 2:
		lw = 1.0 - smoothstep(0.26, 0.52, reload_shell_timer)
	_mw_hand_set("arm_left", _mw_arm("arm_left")[5], (_mw_gun_basis() * (_mw_arm("arm_left")[2] as Vector3)).lerp(DL_HOLD, lw))
	if reload_shell_phase == 0:
		var st := reload_shell_timer
		var u := _cod_spring_over(st / 0.30)
		var reach := _cod_ease_out(st / 0.08)
		var lift := _cod_ease_out((st - 0.08) / 0.08)
		var pull := _cod_ease_out((st - 0.17) / 0.12)
		var pk_open := _cod_punch(st, 0.29, 0.20)
		var tq_lift := _cod_torque(st, 0.08, 0.22)
		reload_pos_off = cant_p * u + Vector3(0.0, 0.0, 0.010) * pk_open
		reload_rot_off = cant_r * u + Vector3(0.03, 0.0, -0.04) * pk_open + Vector3(0.0, 0.03, -0.08) * tq_lift
		_pose_part("bolt", Vector3(0.0, 0.0, 0.085 * pull), Vector3(0.0, 0.0, 1.05 * lift))
		_pose_part("feed_round", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, false)
		_mw_hand_set("arm_right", RR.lerp(_mw_part_pt("bolt", KH), reach), (_mw_gun_basis() * (_mw_arm("arm_right")[2] as Vector3)).lerp(DR_SIDE, reach), 0.0, (_mw_arm("arm_right")[3] as Vector3).lerp(N_KN, reach))
		if st >= 0.09 and not (reload_flags & 8):
			reload_flags |= 8
			_rl_cam(-0.8, 0.8, -1.8)
		if st >= 0.18 and not (reload_flags & 1):
			reload_flags |= 1
			_rl_snd("bolt_open", _sfx_bolt, 1.04)
			_rl_cam(0.8, -0.6, 0.6)
			if _sniper_pending_eject:
				_sniper_pending_eject = false
				_eject_brass_casing(WEAPONS[7], false)
		if st >= 0.36:
			reload_shell_phase = 1
			reload_shell_timer = 0.0
			reload_flags = 0
	elif reload_shell_phase == 1:
		var st := reload_shell_timer
		var press := _cod_punch(st, 0.23, 0.13) if st < 0.36 else 0.0
		var bob := sin(clampf(st / 0.36, 0.0, 1.0) * PI)
		reload_pos_off = cant_p + Vector3(0.0, -0.012 * press + 0.006 * bob, 0.0)
		reload_rot_off = cant_r + Vector3(-0.05 * press, 0.0, 0.03 * bob)
		_pose_part("bolt", Vector3(0.0, 0.0, 0.085), Vector3(0.0, 0.0, 1.05))
		# Round comes up from the bandolier in the fingers, aligns over the breech, then is thumbed down past the lips
		var u_up := _cod_ease_out(st / 0.14)
		var u_in := pow(smoothstep(0.16, 0.24, st), 1.6)
		var fp := Vector3(0.06, -0.16, 0.10).lerp(Vector3(0.0, 0.020, 0.010), u_up).lerp(Vector3(0.0, -0.014, 0.0), u_in)
		_pose_part("feed_round", fp, Vector3(0.30, 0.0, 0.40).lerp(Vector3.ZERO, u_up), Vector3.ZERO, st < 0.26 and st > 0.02)
		var palm := FR + fp + Vector3(0.0, -0.004 * maxf(0.0, press), 0.0)
		if st >= 0.26:
			palm = (FR + Vector3(0.0, -0.014, 0.0)).lerp(FR + Vector3(0.06, -0.16, 0.10), _cod_ease_out((st - 0.26) / 0.10))
		_mw_hand_set("arm_right", palm, DR_LOW.lerp(DR_FLAT, u_up), 0.0, N_DOWN)
		if st >= 0.25 and not (reload_flags & 2):
			reload_flags |= 2
			_play_reload_sfx(_sfx_shell_in, randf_range(1.06, 1.16))
			_rl_cam(-0.9, 0.0, 0.3)
			if ammo_in_mag[7] < mag_cap and ammo_reserve[7] > 0:
				ammo_in_mag[7] += 1
				ammo_reserve[7] -= 1
				trauma = minf(1.0, trauma + 0.04)
		if st >= 0.36 or (reload_cancel_req and ammo_in_mag[7] > 0 and st >= 0.28):
			if reload_cancel_req or ammo_in_mag[7] >= mag_cap or ammo_reserve[7] <= 0:
				reload_shell_phase = 2
				reload_shell_timer = 0.0
				reload_flags = 0
				_pose_part("feed_round", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, false)
			else:
				reload_shell_timer = 0.0
				reload_flags = 0
	elif reload_shell_phase == 2:
		var st := reload_shell_timer
		var exit_dur := 0.52
		var reach := _cod_ease_out(st / 0.07)
		var close_u := pow(smoothstep(0.08, 0.18, st), 1.5)
		var lock_u := pow(smoothstep(0.18, 0.24, st), 1.4)
		var back := smoothstep(0.26, exit_dur, st)
		var pk_slam := _cod_punch(st, 0.18, 0.30)
		var tq_lock := _cod_torque(st, 0.22, 0.30)
		var stl := _cod_punch(st, exit_dur - 0.24, 0.24)
		reload_pos_off = cant_p.lerp(Vector3.ZERO, back) + Vector3(0.0, -0.010, -0.014) * pk_slam + Vector3(0.0, -0.006, 0.004) * stl
		reload_rot_off = cant_r.lerp(Vector3.ZERO, back) + Vector3(-0.06, 0.0, -0.07) * pk_slam + Vector3(0.02, -0.04, 0.10) * tq_lock + Vector3(-0.02, 0.0, 0.0) * stl
		_pose_part("bolt", Vector3(0.0, 0.0, 0.085 * (1.0 - close_u)), Vector3(0.0, 0.0, 1.05 * (1.0 - lock_u)))
		_pose_part("feed_round", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, false)
		var knob := _mw_part_pt("bolt", KH)
		var palm := (FR + Vector3(0.06, -0.16, 0.10)).lerp(knob, reach)
		var ret := smoothstep(0.28, exit_dur, st)
		_mw_hand_set("arm_right", palm.lerp(RR, ret), DR_SIDE.lerp(_mw_gun_basis() * (_mw_arm("arm_right")[2] as Vector3), ret), 0.0, N_KN.lerp(_mw_arm("arm_right")[3] as Vector3, ret))
		if st >= 0.18 and not (reload_flags & 4):
			reload_flags |= 4
			weapon_chambered[7] = true
			_rl_snd("bolt_close", _sfx_bolt, 1.0)
			_rl_cam(-2.4, 1.2, 2.6, -1.0, 0.10)
		if st >= exit_dur:
			weapon_chambered[7] = true
			is_reloading = false
			reload_cancel_req = false
			_reset_weapon_parts()


func _update_reload_pistol() -> void:
	var t := reload_elapsed
	var cant_p := Vector3(-0.032, 0.095, -0.068)
	var cant_r := Vector3(0.26, 0.36, 0.56)
	var hand_drop_p := Vector3(-0.115, -0.175, 0.065)
	var hand_drop_r := Vector3(-0.28, 0.22, 0.26)
	var hand_seat_p := Vector3(-0.018, -0.072, 0.036)
	var hand_seat_r := Vector3(-0.14, 0.10, 0.14)
	var hand_slide_p := Vector3(-0.026, 0.018, 0.022)
	var hand_slide_r := Vector3(-0.06, 0.05, 0.08)

	# Authoritative timestamp-crossing events (fixes 0.42-0.46s frame-skip bug!)
	if _reload_event(0.16, 1):
		_play_reload_sfx(_sfx_mag_out, 1.18)
	if _reload_event(0.42, 32):
		if reload_was_empty:
			_spawn_dropped_mag(0)
	if _reload_event(0.86, 2):
		_play_reload_sfx(_sfx_mag_in, 1.16)
	if _reload_event(0.95, 4):
		_commit_mag_ammo()
		if not reload_was_empty:
			weapon_chambered[0] = true
		trauma = minf(1.0, trauma + 0.08)
	if reload_was_empty and _reload_event(1.18, 8):
		weapon_chambered[0] = true
		_play_reload_sfx(_sfx_bolt, 1.24)
		trauma = minf(1.0, trauma + 0.09)

	var snap_t := 1.0 - smoothstep(1.18, 1.25, t) if reload_was_empty else 0.0
	var p_slide_z := (0.034 if t < 1.18 else 0.034 * snap_t) if reload_was_empty else 0.0
	_pose_part("slide", Vector3(0.0, 0.0, p_slide_z))
	_pose_optic_hood(Vector3(0.0, 0.0, p_slide_z))
	_pose_part("slidestop", Vector3.ZERO, Vector3(-0.22 * (1.0 if t < 1.16 else (1.0 - smoothstep(1.16, 1.22, t))) if reload_was_empty else 0.0, 0.0, 0.0), PIVOT_G17_SLIDESTOP)
	var bullet_vis := (not reload_was_empty) or t >= 0.76

	if t < 0.16:
		var u := smoothstep(0.0, 0.16, t)
		reload_pos_off = cant_p * u
		reload_rot_off = cant_r * u
		_pose_part("mag", Vector3.ZERO)
		_pose_part("mag_bullet", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, not reload_was_empty)
		var start_hp := hand_drop_p if reload_was_empty else hand_seat_p
		var start_hr := hand_drop_r if reload_was_empty else hand_seat_r
		_pose_part("arm_left", start_hp * u, start_hr * u)
	elif t < 0.46:
		var u := smoothstep(0.16, 0.44, t)
		reload_pos_off = cant_p + Vector3(0.0, -0.015 * sin(u * PI), 0.0)
		reload_rot_off = cant_r + Vector3(0.06 * sin(u * PI), 0.0, 0.0)
		var mp := EJECT_G17 * (0.22 * u)
		_pose_part("mag", mp, Vector3.ZERO, Vector3.ZERO, t < 0.42 if reload_was_empty else u < 0.92)
		_pose_part("mag_bullet", mp, Vector3.ZERO, Vector3.ZERO, (not reload_was_empty) and u < 0.92)
		if reload_was_empty:
			_pose_part("arm_left", hand_drop_p + Vector3(-0.025 * u, -0.065 * u, 0.02 * u), hand_drop_r)
		else:
			_pose_part("arm_left", hand_seat_p + mp, hand_seat_r.lerp(hand_drop_r, u))
	elif t < 0.76:
		var u := smoothstep(0.46, 0.76, t)
		var dip := sin(u * PI)
		reload_pos_off = cant_p + Vector3(0.0, -0.028 * dip, 0.01)
		reload_rot_off = cant_r
		_pose_part("mag", EJECT_G17 * 0.22, Vector3.ZERO, Vector3.ZERO, false)
		_pose_part("mag_bullet", EJECT_G17 * 0.22, Vector3.ZERO, Vector3.ZERO, false)
		var fetch_start := (hand_drop_p + Vector3(-0.025, -0.065, 0.02)) if reload_was_empty else (hand_seat_p + EJECT_G17 * 0.22)
		var fetch_p := fetch_start.lerp(hand_seat_p + EJECT_G17 * 0.20, u)
		_pose_part("arm_left", fetch_p, hand_drop_r.lerp(hand_seat_r, u))
	elif t < 1.02:
		var u := smoothstep(0.76, 0.95, t)
		var slap := sin(smoothstep(0.90, 1.02, t) * PI)
		reload_pos_off = cant_p + Vector3(0.0, 0.022 * slap, 0.0)
		reload_rot_off = cant_r + Vector3(0.08 * slap, 0.0, 0.0)
		var mp := EJECT_G17 * lerpf(0.20, 0.0, u)
		_pose_part("mag", mp, Vector3.ZERO, Vector3.ZERO, true)
		_pose_part("mag_bullet", mp, Vector3.ZERO, Vector3.ZERO, bullet_vis)
		_pose_part("arm_left", hand_seat_p + mp + Vector3(0.0, 0.016 * slap, 0.0), hand_seat_r)
	elif reload_was_empty and t < 1.36:
		# Support hand stays engaged to thumb the slide stop cleanly at 1.18s while holding partial cant!
		var reach := smoothstep(1.02, 1.18, t)
		var dip := sin(smoothstep(1.16, 1.30, t) * PI)
		reload_pos_off = cant_p.lerp(cant_p * 0.45, reach) + Vector3(0.0, -0.012 * dip, 0.012 * dip)
		reload_rot_off = cant_r.lerp(cant_r * 0.45, reach) + Vector3(-0.06 * dip, 0.0, -0.08 * dip)
		_pose_part("mag", Vector3.ZERO)
		_pose_part("mag_bullet", Vector3.ZERO)
		_pose_part("arm_left", hand_seat_p.lerp(hand_slide_p, reach), hand_seat_r.lerp(hand_slide_r, reach))
	else:
		# Smooth continuous settle from exact previous cant (ZERO snap back to full cant at 1.40s!)
		var start_s := 1.36 if reload_was_empty else 1.02
		var u := smoothstep(start_s, reload_dur, t)
		var prev_p := (cant_p * 0.45) if reload_was_empty else cant_p
		var prev_r := (cant_r * 0.45) if reload_was_empty else cant_r
		var prev_hp := hand_slide_p if reload_was_empty else hand_seat_p
		var prev_hr := hand_slide_r if reload_was_empty else hand_seat_r
		reload_pos_off = prev_p.lerp(Vector3.ZERO, u)
		reload_rot_off = prev_r.lerp(Vector3.ZERO, u)
		_pose_part("mag", Vector3.ZERO)
		_pose_part("mag_bullet", Vector3.ZERO)
		_pose_part("arm_left", prev_hp.lerp(Vector3.ZERO, u), prev_hr.lerp(Vector3.ZERO, u))

	if t >= reload_dur:
		is_reloading = false
		_reset_weapon_parts()


func _update_reload_shotgun(delta: float) -> void:
	reload_shell_timer += delta
	var cant_p := Vector3(-0.026, 0.092, -0.048)
	var cant_r := Vector3(0.28, 0.22, -1.18)
	var hand_caddy_p := Vector3(-0.015, -0.155, 0.165)
	var hand_caddy_r := Vector3(0.22, 0.08, 0.22)
	var hand_port_p := Vector3(0.032, -0.058, 0.160)
	var hand_port_r := Vector3(0.14, 0.06, 0.16)
	var hand_push_p := Vector3(0.036, -0.026, 0.118)
	var hand_push_r := Vector3(0.06, 0.04, 0.08)
	var mag_cap := get_weapon_mag_size(2)

	if reload_shell_phase == 0:
		if is_instance_valid(_shotgun_shell_rig):
			_shotgun_shell_rig.visible = false
		_pose_part("lifter", Vector3.ZERO)
		var u := smoothstep(0.0, 0.26, reload_shell_timer)
		if reload_cancel_req and ammo_in_mag[2] > 0:
			_shotgun_exit_arm_p = hand_caddy_p * u
			_shotgun_exit_arm_r = hand_caddy_r * u
			reload_shell_phase = 2
			reload_shell_timer = 0.0
			reload_flags = 0
			return
		reload_pos_off = cant_p * u
		reload_rot_off = cant_r * u
		_pose_part("arm_left", hand_caddy_p * u, hand_caddy_r * u)
		if reload_shell_timer >= 0.26:
			reload_shell_phase = 1
			reload_shell_timer = 0.0
			reload_flags = 0
	elif reload_shell_phase == 1:
		var st := reload_shell_timer
		var push := sin(smoothstep(0.14, 0.34, st) * PI)
		reload_pos_off = cant_p + Vector3(0.0, 0.018 * push, -0.012 * push)
		reload_rot_off = cant_r + Vector3(-0.06 * push, 0.0, 0.08 * push)
		var lift_u := sin(smoothstep(0.14, 0.34, st) * PI) if (st >= 0.14 and st < 0.34) else 0.0
		_pose_part("lifter", Vector3(0.0, 0.012 * lift_u, 0.0), Vector3(-0.16 * lift_u, 0.0, 0.0), PIVOT_M870_LIFTER)

		var cur_ap := hand_caddy_p
		var cur_ar := hand_caddy_r
		if st < 0.16:
			var a := smoothstep(0.0, 0.16, st)
			cur_ap = hand_caddy_p.lerp(hand_port_p, a)
			cur_ar = hand_caddy_r.lerp(hand_port_r, a)
			if is_instance_valid(_shotgun_shell_rig):
				_shotgun_shell_rig.visible = true
				_shotgun_shell_rig.position = SHELL_M870_START.lerp(PORT_M870, a)
				_shotgun_shell_rig.rotation = Vector3(0.42, 0.22, 0.18).lerp(Vector3(0.26, 0.0, 0.0), a)
		elif st < 0.25:
			var b := smoothstep(0.16, 0.25, st)
			cur_ap = hand_port_p.lerp(hand_push_p, b * 0.55)
			cur_ar = hand_port_r.lerp(hand_push_r, b * 0.55)
			if is_instance_valid(_shotgun_shell_rig):
				_shotgun_shell_rig.visible = true
				_shotgun_shell_rig.position = PORT_M870.lerp(SHELL_M870_ENTER, b)
				_shotgun_shell_rig.rotation = Vector3(lerpf(0.26, 0.10, b), 0.0, 0.0)
		elif st < 0.33:
			var c := smoothstep(0.25, 0.33, st)
			cur_ap = hand_port_p.lerp(hand_push_p, lerpf(0.55, 1.0, c))
			cur_ar = hand_port_r.lerp(hand_push_r, lerpf(0.55, 1.0, c))
			if is_instance_valid(_shotgun_shell_rig):
				_shotgun_shell_rig.visible = c < 0.90
				_shotgun_shell_rig.position = SHELL_M870_ENTER.lerp(SHELL_M870_SEAT, c)
				_shotgun_shell_rig.rotation = Vector3(lerpf(0.10, 0.0, c), 0.0, 0.0)
		else:
			var d := smoothstep(0.33, 0.42, st)
			cur_ap = hand_push_p.lerp(hand_caddy_p, d)
			cur_ar = hand_push_r.lerp(hand_caddy_r, d)
			if is_instance_valid(_shotgun_shell_rig):
				_shotgun_shell_rig.visible = false
		_pose_part("arm_left", cur_ap, cur_ar)

		# Single unified commit event at seating (0.31s): audio + ammo + visual hide all agree!
		if st >= 0.31 and not (reload_flags & 1):
			reload_flags |= 1
			_play_reload_sfx(_sfx_shell_in, randf_range(0.96, 1.04))
			if ammo_in_mag[2] < mag_cap and ammo_reserve[2] > 0:
				ammo_in_mag[2] += 1
				ammo_reserve[2] -= 1
				trauma = minf(1.0, trauma + 0.05)

		if st >= 0.42 or (reload_cancel_req and ammo_in_mag[2] > 0 and (st >= 0.33 or (st < 0.15 and not reload_was_empty))):
			if reload_cancel_req or ammo_in_mag[2] >= mag_cap or ammo_reserve[2] <= 0:
				_shotgun_exit_arm_p = cur_ap
				_shotgun_exit_arm_r = cur_ar
				reload_shell_phase = 2
				reload_shell_timer = 0.0
				reload_flags = 0
				_pose_part("lifter", Vector3.ZERO)
				if is_instance_valid(_shotgun_shell_rig):
					_shotgun_shell_rig.visible = false
			else:
				reload_shell_timer = 0.0
				reload_flags = 0
	elif reload_shell_phase == 2:
		if is_instance_valid(_shotgun_shell_rig):
			_shotgun_shell_rig.visible = false
		_pose_part("lifter", Vector3.ZERO)
		var exit_dur := (0.24 if reload_cancel_req else 0.40) if reload_was_empty else (0.12 if reload_cancel_req else 0.26)
		var u := smoothstep(0.0, exit_dur, reload_shell_timer)
		var hand_ret := smoothstep(0.0, exit_dur * 0.50, reload_shell_timer)
		var arm_p := _shotgun_exit_arm_p.lerp(Vector3.ZERO, hand_ret)
		var arm_r := _shotgun_exit_arm_r.lerp(Vector3.ZERO, hand_ret)
		if reload_was_empty:
			var pull := sin(smoothstep(exit_dur * 0.20, exit_dur * 0.88, reload_shell_timer) * PI)
			var pz := pull * 0.072
			_pose_part("pump", Vector3(0, 0, pz))
			_pose_part("slide", Vector3(0, 0, pull * 0.060))
			_pose_part("charge", Vector3(0, 0, pull * 0.060))
			arm_p += Vector3(0, 0, pz)
			if reload_shell_timer >= exit_dur * 0.38 and not (reload_flags & 4):
				reload_flags |= 4
				weapon_chambered[2] = true
				_play_reload_sfx(_sfx_bolt, 0.84)
				trauma = minf(1.0, trauma + 0.12)
		_pose_part("arm_left", arm_p, arm_r)
		reload_pos_off = cant_p.lerp(Vector3.ZERO, u)
		reload_rot_off = cant_r.lerp(Vector3.ZERO, u)
		if reload_shell_timer >= exit_dur:
			weapon_chambered[2] = true
			is_reloading = false
			reload_cancel_req = false
			_reset_weapon_parts()
			if _shotgun_fire_on_cancel:
				_shotgun_fire_on_cancel = false
				_fire_buffer_timer = maxf(_fire_buffer_timer, 0.24)
				reload_pos_off = Vector3.ZERO
				reload_rot_off = Vector3.ZERO


func _align_bow_string_segment(seg: Node3D, p0: Vector3, p1: Vector3) -> void:
	if not is_instance_valid(seg):
		return
	var diff := p1 - p0
	var length := diff.length()
	if length < 0.001:
		return
	var y_axis := diff / length
	var ref := Vector3.RIGHT if absf(y_axis.x) < 0.9 else Vector3.FORWARD
	var z_axis := ref.cross(y_axis).normalized()
	var x_axis := y_axis.cross(z_axis).normalized()
	seg.position = (p0 + p1) * 0.5
	seg.basis = Basis(x_axis, y_axis, z_axis).scaled_local(Vector3(1.0, length, 1.0))


func _pose_bow_rig() -> void:
	if _bow_parts.is_empty():
		return
	var d_vis := 1.0 - pow(1.0 - _bow_draw, 1.45)
	var vib := 0.0
	if _bow_release_timer > 0.0:
		var rt := 0.14 - _bow_release_timer
		# Snap smoothly FROM the actual release draw percentage (never jumping to 0.65!)
		d_vis = maxf(d_vis, (1.0 - smoothstep(0.0, 0.042, rt)) * _bow_release_from_draw)
		vib = sin(rt * 98.0) * 0.0042 * _bow_release_from_draw * exp(-rt * 28.0)

	var limb_top: Node3D = _bow_parts.get("limb_top")
	var limb_bot: Node3D = _bow_parts.get("limb_bot")
	var cam_top: Node3D = _bow_parts.get("cam_top")
	var cam_bot: Node3D = _bow_parts.get("cam_bot")
	var str_top: Node3D = _bow_parts.get("str_top")
	var str_bot: Node3D = _bow_parts.get("str_bot")
	var buss_0: Node3D = _bow_parts.get("buss_0")
	var buss_1: Node3D = _bow_parts.get("buss_1")
	var arrow: Node3D = _bow_parts.get("arrow")
	var arm_draw: Node3D = _bow_parts.get("arm_draw")

	if is_instance_valid(limb_top):
		limb_top.rotation.x = 0.16 * d_vis
	if is_instance_valid(limb_bot):
		limb_bot.rotation.x = -0.16 * d_vis
	if is_instance_valid(cam_top):
		cam_top.rotation.x = 0.68 * d_vis
	if is_instance_valid(cam_bot):
		cam_bot.rotation.x = -0.68 * d_vis

	# Sequential glowing charge bars starting right at minimum release threshold (16% -> 96%)!
	var thresholds: Array[float] = [0.16, 0.42, 0.70, 0.96]
	for bi in range(_bow_charge_mats.size()):
		var lit: bool = _bow_draw >= thresholds[mini(bi, 3)]
		_bow_charge_mats[bi].emission_energy_multiplier = (5.8 if _bow_draw >= 0.96 else 3.8) if lit else 0.30

	# Aligned nock & arrow-rest plane (x = -0.022) so arrow shaft points straight down -Z!
	var arrow_rest := Vector3(-0.022, 0.036, -0.055)
	var nock_rest := Vector3(-0.020, 0.036, 0.090)
	var nock_full := Vector3(-0.020, 0.034, 0.228)
	var nock_pos := nock_rest.lerp(nock_full, d_vis) + Vector3(vib, 0.0, 0.0)

	# Anchor working bowstring on outer REAR pulley rims (not axle centers!) and drive dynamic buss cables!
	var top_rim_p := limb_top.transform * Vector3(0.0, 0.152, 0.104) if is_instance_valid(limb_top) else Vector3(0.0, 0.315, 0.090)
	var bot_rim_p := limb_bot.transform * Vector3(0.0, -0.152, 0.104) if is_instance_valid(limb_bot) else Vector3(0.0, -0.305, 0.090)
	_align_bow_string_segment(str_top, top_rim_p, nock_pos)
	_align_bow_string_segment(str_bot, bot_rim_p, nock_pos)

	var top_buss_p := limb_top.transform * Vector3(0.005, 0.135, 0.064) if is_instance_valid(limb_top) else Vector3(0.005, 0.295, 0.056)
	var bot_buss_p := limb_bot.transform * Vector3(0.005, -0.135, 0.052) if is_instance_valid(limb_bot) else Vector3(0.005, -0.285, 0.044)
	_align_bow_string_segment(buss_0, top_buss_p, bot_buss_p)
	var top_buss_l := limb_top.transform * Vector3(-0.005, 0.135, 0.052) if is_instance_valid(limb_top) else Vector3(-0.005, 0.295, 0.044)
	var bot_buss_l := limb_bot.transform * Vector3(-0.005, -0.135, 0.064) if is_instance_valid(limb_bot) else Vector3(-0.005, -0.285, 0.056)
	_align_bow_string_segment(buss_1, top_buss_l, bot_buss_l)

	if _bow_nock_timer > 0.0 and ammo_reserve[4] > 0:
		# Unmistakable 4-beat 0.78s AAA quiver-draw & string re-nock choreography:
		# 0.00..0.18: cant bow inward into frame & sweep draw hand to quiver
		# 0.18..0.52: draw fresh broadhead arrow visibly up & arc across onto whisker-biscuit rest
		# 0.52..0.78: slide shaft cleanly back & SNAP nock onto bowstring with audible click & settle bump!
		var nu := clampf(1.0 - _bow_nock_timer / BOW_NOCK_DUR, 0.0, 1.0)
		var cant_in := smoothstep(0.04, 0.24, nu)
		var cant_out := 1.0 - smoothstep(0.76, 1.0, nu)
		var cant_env := cant_in * cant_out
		var nock_bump := sin(smoothstep(0.68, 0.84, nu) * PI)
		var sway_n := sin(nu * TAU) * 0.008 * cant_env
		reload_pos_off = Vector3(-0.046 + sway_n, -0.024 + 0.012 * nock_bump, 0.036 + 0.014 * nock_bump) * cant_env
		reload_rot_off = Vector3(0.15 + 0.04 * nock_bump, 0.34, 0.44 - 0.05 * nock_bump) * cant_env

		var quiv_pick := Vector3(0.115, -0.155, 0.115)
		var arc_mid := Vector3(0.068, 0.018, 0.040)
		var rest_entry := Vector3(-0.014, 0.038, 0.018)
		var hand_nock_off := Vector3.ZERO
		if is_instance_valid(arrow):
			arrow.visible = nu >= 0.18
			if arrow.visible:
				var ap: Vector3
				if nu < 0.48:
					var u1 := smoothstep(0.18, 0.48, nu)
					var a1 := quiv_pick.lerp(arc_mid, u1)
					var a2 := arc_mid.lerp(rest_entry, u1)
					ap = a1.lerp(a2, u1)
				elif nu < 0.74:
					var u2 := smoothstep(0.48, 0.74, nu)
					ap = rest_entry.lerp(nock_rest + Vector3(0.0, 0.0, 0.012), u2)
				else:
					var u3 := smoothstep(0.74, 0.88, nu)
					ap = (nock_rest + Vector3(0.0, 0.0, 0.012)).lerp(nock_rest, u3)
				arrow.position = ap
				var aim_tgt := arrow_rest + Vector3(0.055 * (1.0 - smoothstep(0.18, 0.56, nu)), 0.04 * sin(smoothstep(0.18, 0.58, nu) * PI), -0.04 * (1.0 - smoothstep(0.18, 0.56, nu)))
				var dir_a := (aim_tgt - arrow.position).normalized()
				if dir_a.length_squared() > 0.01:
					var rl := dir_a.cross(Vector3.UP).normalized()
					var ul := rl.cross(dir_a).normalized()
					arrow.basis = Basis(rl, ul, -dir_a)
				hand_nock_off = arrow.position - nock_rest
		if is_instance_valid(arm_draw):
			var rp: Vector3 = _w_rest_pos.get(arm_draw.get_instance_id(), Vector3.ZERO)
			var rr: Vector3 = _w_rest_rot.get(arm_draw.get_instance_id(), Vector3.ZERO)
			var dp: Vector3
			var dr: Vector3
			if nu < 0.18:
				var u0 := smoothstep(0.0, 0.18, nu)
				dp = (quiv_pick - nock_rest) * u0
				dr = Vector3(0.24, -0.32, 0.22) * u0
			elif nu < 0.78:
				dp = hand_nock_off
				var reach_w := 1.0 - smoothstep(0.48, 0.78, nu)
				dr = Vector3(0.24 * reach_w, -0.32 * reach_w, 0.22 * reach_w)
			else:
				var u_set := smoothstep(0.78, 1.0, nu)
				dp = hand_nock_off.lerp(Vector3.ZERO, u_set)
				dr = Vector3.ZERO
			arm_draw.position = rp + dp
			arm_draw.rotation = rr + dr
	else:
		if is_instance_valid(arrow):
			var has_arrow := ammo_in_mag[4] > 0
			arrow.visible = has_arrow
			arrow.position = nock_pos
			var dir_l := (arrow_rest - nock_pos).normalized()
			if dir_l.length_squared() > 0.01:
				var right_l := dir_l.cross(Vector3.UP).normalized()
				var up_l := right_l.cross(dir_l).normalized()
				arrow.basis = Basis(right_l, up_l, -dir_l)
		if is_instance_valid(arm_draw):
			var rp: Vector3 = _w_rest_pos.get(arm_draw.get_instance_id(), Vector3.ZERO)
			var rr: Vector3 = _w_rest_rot.get(arm_draw.get_instance_id(), Vector3.ZERO)
			arm_draw.position = rp + (nock_pos - nock_rest)
			arm_draw.rotation = rr + Vector3(0.08 * d_vis, -0.16 * d_vis, 0.14 * d_vis)


func _update_bow_input(delta: float) -> void:
	if _bow_release_timer > 0.0:
		_bow_release_timer = maxf(0.0, _bow_release_timer - delta)
	if _bow_nock_timer > 0.0:
		_bow_nock_timer = maxf(0.0, _bow_nock_timer - delta * get_reload_speed_mult(4))
		var nu := clampf(1.0 - _bow_nock_timer / BOW_NOCK_DUR, 0.0, 1.0)
		if nu >= 0.70 and not _bow_nock_sfx_played and ammo_reserve[4] > 0:
			_bow_nock_sfx_played = true
			if _sfx_bow_nock:
				_play_reload_sfx(_sfx_bow_nock, randf_range(0.96, 1.05))
			else:
				_play_reload_sfx(_sfx_shell_in, 1.45)
			trauma = minf(1.0, trauma + 0.025)
		if _bow_nock_timer <= 0.0 and ammo_in_mag[4] <= 0 and ammo_reserve[4] > 0:
			ammo_in_mag[4] = 1
			ammo_reserve[4] -= 1
			_bow_nock_sfx_played = false

	var holding := Input.is_action_pressed("fire")
	if _bow_require_repull:
		if not holding:
			_bow_require_repull = false
		return

	if Input.is_action_just_pressed("fire") and ammo_in_mag[4] <= 0 and ammo_reserve[4] <= 0 and _bow_nock_timer <= 0.0:
		# Audible dry-click cue when out of arrows
		_play_reload_sfx(_sfx_mag_out, 1.55)
		return

	if holding and not _bow_drawing and ammo_in_mag[4] > 0 and _bow_nock_timer <= 0.0 and fire_cd <= 0.0 and _melee_timer <= 0.0 and not is_sprinting:
		_bow_drawing = true
		_bow_draw = 0.0
		_bow_hold_time = 0.0
		if sfx_bow_draw and _sfx_bow_draw:
			sfx_bow_draw.stream = _sfx_bow_draw
			sfx_bow_draw.pitch_scale = randf_range(0.95, 1.05)
			sfx_bow_draw.play()
	elif _bow_drawing:
		if holding:
			_bow_draw = minf(1.0, _bow_draw + delta * (1.35 if has_attachment(4, "quick_draw") else 1.0) / 0.58)
			if _bow_draw >= 0.99:
				_bow_hold_time += delta
				sway_offset.x = clampf(sway_offset.x + sin(_bow_hold_time * 3.4) * delta * 0.018, -0.055, 0.055)
				sway_offset.y = clampf(sway_offset.y + cos(_bow_hold_time * 2.7) * delta * 0.014, -0.045, 0.045)
		else:
			var power := _bow_draw
			_bow_drawing = false
			_bow_draw = 0.0
			_bow_hold_time = 0.0
			if sfx_bow_draw and sfx_bow_draw.playing:
				sfx_bow_draw.stop()
			if power >= 0.16:
				_bow_release_from_draw = power
				_bow_release_timer = 0.14
				_fire_bow_arrow(power)
			else:
				# Deliberate soft let-down cue (no silent snap!)
				_bow_release_from_draw = power * 0.4
				_bow_release_timer = 0.06
				_play_reload_sfx(_sfx_shell_in, 0.82)


func _build_world_arrow_node() -> Node3D:
	var root := Node3D.new()
	var sh_m := CylinderMesh.new(); sh_m.top_radius = 0.004; sh_m.bottom_radius = 0.004; sh_m.height = 0.62
	var sh_mat := _make_vm_mat(Color(0.08, 0.09, 0.10), 0.36, 0.35, 0.45)
	sh_m.material = sh_mat
	var sh := MeshInstance3D.new(); sh.mesh = sh_m; sh.rotation.x = PI * 0.5; sh.position.z = 0.18
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sh)
	var bh_m := CylinderMesh.new(); bh_m.top_radius = 0.0006; bh_m.bottom_radius = 0.011; bh_m.height = 0.048; bh_m.radial_segments = 4
	bh_m.material = _make_vm_mat(Color(0.76, 0.78, 0.82), 0.22, 0.92, 0.75)
	var bh := MeshInstance3D.new(); bh.mesh = bh_m; bh.rotation.x = -PI * 0.5; bh.position.z = -0.14
	bh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(bh)
	var fl_m := BoxMesh.new(); fl_m.size = Vector3(0.0025, 0.020, 0.078)
	fl_m.material = _make_vm_mat(Color(0.84, 0.12, 0.10), 0.50, 0.0, 0.25)
	for rz: float in [0.0, 2.09, -2.09]:
		var fl := MeshInstance3D.new(); fl.mesh = fl_m; fl.position = Vector3(0, 0.010, 0.44); fl.rotation.z = rz
		fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(fl)
	return root


## Explosive broadhead: a knurled steel charge collar behind the head with a red arming LED (blinks once stuck).
## Returns [led material, led light or null].
func _attach_explosive_head(root: Node3D) -> Array:
	var col_m := CylinderMesh.new()
	col_m.top_radius = 0.0095
	col_m.bottom_radius = 0.0095
	col_m.height = 0.055
	col_m.radial_segments = 12
	col_m.material = _make_vm_mat(Color(0.20, 0.21, 0.22), 0.42, 0.85, 0.55)
	var col := MeshInstance3D.new()
	col.mesh = col_m
	col.rotation.x = PI * 0.5
	col.position.z = -0.085
	col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(col)
	var band_m := CylinderMesh.new()
	band_m.top_radius = 0.0101
	band_m.bottom_radius = 0.0101
	band_m.height = 0.008
	band_m.radial_segments = 12
	band_m.material = _make_vm_mat(Color(0.62, 0.07, 0.05), 0.5, 0.2, 0.3)
	var band := MeshInstance3D.new()
	band.mesh = band_m
	band.rotation.x = PI * 0.5
	band.position.z = -0.104
	band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(band)
	var led_m := SphereMesh.new()
	led_m.radius = 0.0042
	led_m.height = 0.0084
	led_m.radial_segments = 8
	led_m.rings = 4
	var led_mat := StandardMaterial3D.new()
	led_mat.albedo_color = Color(0.35, 0.02, 0.02)
	led_mat.emission_enabled = true
	led_mat.emission = Color(1.0, 0.06, 0.03)
	led_mat.emission_energy_multiplier = 2.5
	led_m.material = led_mat
	var led := MeshInstance3D.new()
	led.mesh = led_m
	led.position = Vector3(0.0, 0.0098, -0.078)
	led.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(led)
	var lt: OmniLight3D = null
	if not OS.has_feature("web"):
		lt = OmniLight3D.new()
		lt.light_color = Color(1.0, 0.08, 0.04)
		lt.light_energy = 0.35
		lt.omni_range = 0.9
		lt.shadow_enabled = false
		lt.light_volumetric_fog_energy = 0.0
		lt.position = Vector3(0.0, 0.03, -0.078)
		root.add_child(lt)
	return [led_mat, lt]


func _fire_bow_arrow(power: float, weapon_idx: int = 4) -> void:
	var is_xbow := (weapon_idx == 15)
	emit_player_noise(global_position, NOISE_BOW, "bow")
	if not is_xbow:
		ammo_in_mag[4] = maxi(0, ammo_in_mag[4] - 1)
		# Trigger full 0.78s visible quiver-draw & string re-nock sequence if reserve arrows remain!
		_bow_nock_timer = BOW_NOCK_DUR if ammo_reserve[4] > 0 else 0.0
		_bow_nock_sfx_played = false
		fire_cd = 0.22
		recoil_vel.y += 0.024 * power
		recoil_z += 0.022 * power
		trauma = minf(1.0, trauma + 0.07 * power)
		if _sfx_bow_release:
			_play_gun_sfx(_sfx_bow_release, lerpf(0.88, 1.06, power))

	if _arrows.size() >= 24:
		var old: Dictionary = _arrows.pop_front()
		if is_instance_valid(old["node"]):
			(old["node"] as Node).queue_free()

	var arrow_node := _build_world_arrow_node()
	if is_xbow:
		arrow_node.scale = Vector3(1.15, 1.15, 0.78)
	var explosive := has_attachment(weapon_idx, "explosive_bolts")
	var led_mat: StandardMaterial3D = null
	var led_light: OmniLight3D = null
	if explosive:
		var eh := _attach_explosive_head(arrow_node)
		led_mat = eh[0]
		led_light = eh[1]
	_fx_parent().add_child(arrow_node)
	var cam_orig := camera.global_position
	var cam_fwd := -_projectile_basis().z
	var speed := 76.0 if is_xbow else lerpf(24.0, 62.0, power)

	# Unified zeroed ballistic solution:
	# 1. Sweep from camera eye along cam_fwd to find true aim target (zeroed cleanly at 25m for full draw!).
	var space := get_world_3d().direct_space_state
	var aim_dist := 25.0
	if space:
		var aq := PhysicsRayQueryParameters3D.create(cam_orig, cam_orig + cam_fwd * 40.0, 1)
		aq.exclude = [get_rid()]
		var ahit := space.intersect_ray(aq)
		if ahit:
			aim_dist = clampf(cam_orig.distance_to(ahit["position"]), 1.2, 40.0)
	var z_aim := ZombieAI.raycast_all_zombies(cam_orig, cam_fwd, aim_dist)
	if not z_aim.is_empty():
		aim_dist = clampf(float(z_aim["dist"]), 1.0, aim_dist)
	var zero_dist := minf(aim_dist, 25.0)
	var flight_t := zero_dist / maxf(speed, 10.0)
	var drop_comp := 0.5 * 9.8 * flight_t * flight_t * clampf(power, 0.25, 1.0)
	var target_pt := cam_orig + cam_fwd * zero_dist + Vector3(0.0, drop_comp, 0.0)

	# 2. Launch from muzzle-side arrow rest (clamped behind any close cover so nearby walls intercept cleanly!)
	var rest_local := Vector3(0.0, 0.020, -0.44) if is_xbow else Vector3(-0.022, 0.036, -0.34)
	var rest_w := weapon_pivot.to_global(rest_local)
	var start_pos := rest_w
	if space:
		var cq := PhysicsRayQueryParameters3D.create(cam_orig, rest_w, 1)
		cq.exclude = [get_rid()]
		var chit := space.intersect_ray(cq)
		if chit:
			start_pos = (chit["position"] as Vector3) - (rest_w - cam_orig).normalized() * 0.08
	var launch_dir := (target_pt - start_pos).normalized()
	if launch_dir.length_squared() < 0.01:
		launch_dir = cam_fwd
	var vel := launch_dir * speed
	arrow_node.global_position = start_pos
	arrow_node.look_at(start_pos + launch_dir, Vector3.UP)
	var upg_mult := 1.45 if is_weapon_upgraded(weapon_idx) else 1.0
	var base_dmg := float(WEAPONS[15]["damage"]) if is_xbow else lerpf(28.0, 170.0, pow(power, 1.15))
	_arrows.append({
		"node": arrow_node,
		"vel": vel,
		"dmg": base_dmg * upg_mult,
		"weapon_idx": weapon_idx,
		"total_dist": 0.0,
		"stuck": false,
		"stuck_zombie": null,
		"stuck_bone": -1,
		"stuck_local_pos": Vector3.ZERO,
		"stuck_local_rot": Basis.IDENTITY,
		"age": 0.0,
		"explosive": explosive,
		"fuse": -1.0,
		"blink_t": 0.0,
		"led_mat": led_mat,
		"led_light": led_light,
	})


func _update_arrows(delta: float) -> void:
	if _arrows.is_empty():
		return
	var space := get_world_3d().direct_space_state
	var can_recover := not dead and input_enabled
	var i := _arrows.size() - 1
	while i >= 0:
		var a: Dictionary = _arrows[i]
		a["age"] = float(a["age"]) + delta
		var node: Node3D = a["node"]
		if not is_instance_valid(node) or float(a["age"]) > 35.0:
			if is_instance_valid(node):
				node.queue_free()
			_arrows.remove_at(i)
			i -= 1
			continue
		if bool(a["stuck"]):
			var sz: ZombieAI = a["stuck_zombie"]
			if sz != null:
				if is_instance_valid(sz):
					var sb := int(a.get("stuck_bone", -1))
					if sz.skeleton and sb >= 0:
						var b_glob := sz.skeleton.global_transform * sz.skeleton.get_bone_global_pose(sb)
						node.global_position = b_glob * (a["stuck_local_pos"] as Vector3)
						node.global_transform.basis = (b_glob.basis.orthonormalized()) * (a["stuck_local_rot"] as Basis)
					else:
						node.global_position = sz.global_transform * (a["stuck_local_pos"] as Vector3)
						node.global_transform.basis = sz.global_transform.basis * (a["stuck_local_rot"] as Basis)
				else:
					if bool(a.get("explosive", false)):
						_detonate_explosive_bolt(node.global_position)
					node.queue_free()
					_arrows.remove_at(i)
					i -= 1
					continue
			# Sticky explosive broadhead: blinks and beeps on its short fuse, then detonates where it is stuck
			if bool(a.get("explosive", false)):
				if _tick_explosive_fuse(a, delta):
					_detonate_explosive_bolt(node.global_position - node.global_transform.basis.z * 0.02)
					node.queue_free()
					_arrows.remove_at(i)
				i -= 1
				continue
			# Guarded, line-of-sight-checked walk-over arrow recovery into reserve!
			if can_recover and float(a["age"]) > 0.65:
				var p_eye := global_position + Vector3(0.0, 1.05, 0.0)
				if node.global_position.distance_to(p_eye) < 1.85:
					var blocked := false
					if space:
						var rq := PhysicsRayQueryParameters3D.create(p_eye, node.global_position + Vector3(0, 0.08, 0), 1)
						rq.exclude = [get_rid()]
						blocked = not space.intersect_ray(rq).is_empty()
					var a_widx := int(a.get("weapon_idx", 4))
					if not blocked and unlocked_weapons[a_widx] and ammo_reserve[a_widx] < int(WEAPONS[a_widx]["reserve_max"]):
						ammo_reserve[a_widx] = mini(int(WEAPONS[a_widx]["reserve_max"]), ammo_reserve[a_widx] + 1)
						if a_widx == 4 and current_weapon == 4 and ammo_in_mag[4] <= 0 and _bow_nock_timer <= 0.0:
							_bow_nock_timer = BOW_NOCK_DUR
							_bow_nock_sfx_played = false
						_play_reload_sfx(_sfx_shell_in, 1.35)
						node.queue_free()
						_arrows.remove_at(i)
			i -= 1
			continue

		if bool(a.get("explosive", false)) and float(a["age"]) > 6.0:
			_detonate_explosive_bolt(node.global_position)
			node.queue_free()
			_arrows.remove_at(i)
			i -= 1
			continue
		var prev_pos := node.global_position
		var vel: Vector3 = a["vel"]
		vel.y -= 9.8 * delta
		var next_pos := prev_pos + vel * delta
		var step_v := next_pos - prev_pos
		var step_len := step_v.length()
		var dir := step_v / maxf(step_len, 1e-5)

		var max_d := step_len
		var wall_hit := {}
		if space:
			var wq := PhysicsRayQueryParameters3D.create(prev_pos, next_pos, 1)
			wq.exclude = [get_rid()]
			wall_hit = space.intersect_ray(wq)
			if not wall_hit.is_empty():
				max_d = prev_pos.distance_to(wall_hit["position"])

		var z_hit := ZombieAI.raycast_all_zombies(prev_pos, dir, max_d)
		if not z_hit.is_empty():
			var z := z_hit["zombie"] as ZombieAI
			if is_instance_valid(z) and not z.dead:
				var hpos: Vector3 = z_hit["pos"]
				var hz := str(z_hit["zone"])
				var true_dist := float(a["total_dist"]) + float(z_hit["dist"])
				var a_w := int(a.get("weapon_idx", 4))
				var armor_k := get_armor_pierce_mult(a_w) * (AP_ARMOR_MULT if bool(a.get("explosive", false)) else 1.0)
				var res := z.apply_shot([{"zone": hz, "pos": hpos, "dir": dir, "dmg": float(a["dmg"]) * _zone_damage_mult(z, hz, armor_k), "dist": true_dist, "armor_pierce": armor_k}], a_w)
				var is_hs := bool(res.get("headshot", false))
				var killed := bool(res.get("killed", false))
				emit_signal("hit_confirmed", is_hs, killed)
				_play_armor_feedback(bool(res.get("shield_hit", false)), bool(res.get("helmet_hit", false)), bool(res.get("helmet_broken", false)), bool(res.get("armor_hit", false)))
				if bool(a.get("explosive", false)):
					a["fuse"] = EXPLOSIVE_BOLT_FUSE
				if sfx_hit_tick and _sfx_hit_confirm:
					sfx_hit_tick.stream = _sfx_hit_confirm
					sfx_hit_tick.pitch_scale = 1.18 if is_hs else 0.96
					sfx_hit_tick.play()
				if sfx_hit and _sfx_arrow_impact:
					sfx_hit.stream = _sfx_arrow_impact
					sfx_hit.pitch_scale = randf_range(0.92, 1.08)
					sfx_hit.play()
				node.global_position = hpos - dir * 0.04
				node.look_at(node.global_position + dir, Vector3.UP)
				a["stuck"] = true
				a["stuck_zombie"] = z
				var b_idx := z.get_bone_for_zone(hz) if z.has_method("get_bone_for_zone") else -1
				if z.skeleton and b_idx >= 0 and z.dismembered.has(hz):
					var p_idx := z.skeleton.get_bone_parent(b_idx)
					if p_idx >= 0:
						b_idx = p_idx
				if z.skeleton and b_idx >= 0:
					var b_glob := z.skeleton.global_transform * z.skeleton.get_bone_global_pose(b_idx)
					a["stuck_bone"] = b_idx
					a["stuck_local_pos"] = b_glob.affine_inverse() * node.global_position
					a["stuck_local_rot"] = b_glob.basis.orthonormalized().inverse() * node.global_transform.basis
				else:
					a["stuck_bone"] = -1
					a["stuck_local_pos"] = z.global_transform.affine_inverse() * node.global_position
					a["stuck_local_rot"] = z.global_transform.basis.inverse() * node.global_transform.basis
				i -= 1
				continue

		if not wall_hit.is_empty():
			node.global_position = (wall_hit["position"] as Vector3) - dir * 0.04
			node.look_at(node.global_position + dir, Vector3.UP)
			a["stuck"] = true
			if bool(a.get("explosive", false)):
				a["fuse"] = EXPLOSIVE_BOLT_FUSE
			if sfx_misc and _sfx_arrow_impact:
				sfx_misc.stream = _sfx_arrow_impact
				sfx_misc.pitch_scale = randf_range(0.86, 1.04)
				sfx_misc.play()
			i -= 1
			continue

		a["vel"] = vel
		a["total_dist"] = float(a["total_dist"]) + step_len
		node.global_position = next_pos
		if step_len > 0.001:
			node.look_at(next_pos + dir, Vector3.UP)
		i -= 1


## Advance a stuck explosive bolt's fuse: the arming LED strobes faster and beeps; true once it should detonate.
func _tick_explosive_fuse(a: Dictionary, delta: float) -> bool:
	var fuse := float(a.get("fuse", -1.0))
	if fuse < 0.0:
		a["fuse"] = EXPLOSIVE_BOLT_FUSE
		fuse = EXPLOSIVE_BOLT_FUSE
	fuse -= delta
	a["fuse"] = fuse
	var bt := float(a.get("blink_t", 0.0)) - delta
	var led_mat := a.get("led_mat") as StandardMaterial3D
	var lv = a.get("led_light")
	var led_light: OmniLight3D = lv as OmniLight3D if is_instance_valid(lv) else null
	if bt <= 0.0:
		bt = lerpf(0.045, 0.11, clampf(fuse / EXPLOSIVE_BOLT_FUSE, 0.0, 1.0))
		a["blink_on"] = not bool(a.get("blink_on", false))
		if bool(a["blink_on"]) and _sfx_bolt_beep:
			var n3 := a.get("node") as Node3D
			if is_instance_valid(n3):
				_play_world_oneshot(_sfx_bolt_beep, n3.global_position, -4.0, 2.35, 3.0, 28.0)
	a["blink_t"] = bt
	var on := bool(a.get("blink_on", false))
	if led_mat:
		led_mat.emission_energy_multiplier = 9.0 if on else 0.6
	if led_light:
		led_light.light_energy = 1.4 if on else 0.08
	return fuse <= 0.0


## Explosive broadhead detonation: 5.2 m concussive blast (240 at the core), shreds armour, launches ragdolls,
## and reuses the frag flash, dust, debris and audio.
func _detonate_explosive_bolt(pos: Vector3) -> void:
	if not is_inside_tree():
		return
	var floor_p := _project_to_floor(pos)
	var grounded := pos.y - floor_p.y <= 1.2
	var dist_p := global_position.distance_to(pos)
	if dist_p <= 10.0:
		var k := 1.0 - dist_p / 10.0
		trauma = minf(1.0, trauma + lerpf(0.10, 0.70, k))
		hit_glitch = maxf(hit_glitch, lerpf(0.08, 0.50, k * k))
		hit_ca_boost = maxf(hit_ca_boost, 0.018 * k)
	else:
		trauma = minf(1.0, trauma + 0.06)
	if _sfx_frag_explode:
		_play_world_oneshot(_sfx_frag_explode, pos + Vector3(0.0, 0.2, 0.0), 2.5 - BLAST_TRIM_DB, randf_range(1.04, 1.12), 12.0, 140.0, DETONATION_MAX_DB)
	var R := EXPLOSIVE_BOLT_RADIUS
	for z_raw in ZombieAI._all_zombies.duplicate():
		if not is_instance_valid(z_raw):
			continue
		var z := z_raw as ZombieAI
		if z == null or z.dead:
			continue
		var d := z.global_position.distance_to(pos)
		var d_core := (z.global_position + Vector3(0.0, 1.0, 0.0)).distance_to(pos)
		d = minf(d, d_core)
		if d > R or absf(z.global_position.y - pos.y) > 3.0 or not _has_aoe_los(pos, z.global_position + Vector3(0.0, 0.9, 0.0)):
			continue
		var zc := z.global_position + Vector3(0.0, 1.0, 0.0)
		var dir := (zc - pos).normalized()
		if dir.length_squared() < 0.01:
			dir = Vector3.UP
		var u := clampf(d / R, 0.0, 1.0)
		var dmg := EXPLOSIVE_BOLT_DMG * (1.0 - 0.72 * u * u)
		var falloff := clampf(dmg / EXPLOSIVE_BOLT_DMG, 0.0, 1.0)
		# Shred armour inside the lethal core: plate carrier, visor, riot shield
		if d <= 2.6:
			var cam = z.get("_chest_armor_mult")
			if cam != null and float(cam) < 0.99 and z.has_method("_break_chest_armor"):
				z.call("_break_chest_armor")
			var hh = z.get("_helmet_hp")
			if hh != null and float(hh) > 0.0 and z.has_method("_break_visor"):
				z.set("_helmet_hp", 0.0)
				z.call("_break_visor", zc + Vector3(0.0, 0.6, 0.0), dir)
			if z.has_method("break_shield"):
				z.call("break_shield")
		z.prime_blast_death(dir, falloff)
		var armor_k := AP_ARMOR_MULT * (1.3 if perks.has("deadshot") else 1.0)
		var res := z.apply_shot([{"zone": "CHEST", "pos": zc, "dir": dir, "dmg": dmg * _zone_damage_mult(z, "CHEST", armor_k), "dist": d, "armor_pierce": armor_k}], 2)
		if not bool(res.get("corpse_hit", false)):
			emit_signal("hit_confirmed", bool(res.get("headshot", false)), bool(res.get("killed", false)))
		if is_instance_valid(z) and not z.dead:
			var flat := Vector3(dir.x, 0.0, dir.z)
			flat = flat.normalized() if flat.length_squared() > 0.0004 else Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)).normalized()
			if d <= 3.2:
				var kd := lerpf(9.0, 5.5, d / 3.2)
				if z.has_method("apply_knockdown"):
					z.call("apply_knockdown", flat * kd)
				else:
					z.apply_knockback(flat * kd * 1.2)
			else:
				z.apply_knockback(flat * lerpf(5.0, 2.4, (d - 3.2) / maxf(R - 3.2, 0.1)))
				if z.has_method("apply_stagger"):
					z.call("apply_stagger", 0.5)
	# Self-damage at close range (Blast Shield soaks 65%)
	if dist_p <= EXPLOSIVE_BOLT_SELF_RADIUS and absf(global_position.y - pos.y) <= 3.0 and _has_aoe_los(pos, global_position + Vector3(0.0, 0.9, 0.0)):
		var sk := 1.0 - dist_p / EXPLOSIVE_BOLT_SELF_RADIUS
		take_blast_damage(clampf(EXPLOSIVE_BOLT_SELF_MAX * pow(sk, 1.2), 6.0, EXPLOSIVE_BOLT_SELF_MAX), pos, "YOUR OWN EXPLOSIVE BOLT")
	_spawn_frag_blast(pos, floor_p, grounded)
	if grounded:
		_spawn_crater(floor_p, 2.8)
	_broadcast_blast(pos, R)
	emit_player_noise(pos, NOISE_EXPLOSION, "explosion")


## Energy of the "off" flashlight. Compatibility keeps the SpotLight3D visible (shadow casters masked off) so the
## forward-light set and its shader specialization never change on F; a near-zero energy instead of exactly 0
## keeps the light in the per-object light list (GLES3 drops zero-energy lights, which relinks the next draws).
func _flashlight_off_energy() -> float:
	return 0.001 if _is_compat_renderer else 0.0


## Sets the flashlight state without the click (loading-screen warmup, scripted views).
func set_flashlight_silent(on: bool) -> void:
	if flashlight_on == on or flashlight == null:
		return
	flashlight_on = on
	if _is_compat_renderer:
		flashlight.visible = true
		flashlight.shadow_caster_mask = (1 | 8) if on else 0
		if not on:
			flashlight.light_energy = _flashlight_off_energy()
	else:
		flashlight.visible = on
	flashlight_spill.visible = _is_compat_renderer # Compat spill stays in the light set at zero energy
	flashlight_cone.visible = _should_show_flashlight_cone()
	if flashlight_bounce and not on:
		flashlight_bounce.visible = false
		flashlight_bounce.light_energy = 0.0


func toggle_flashlight() -> void:
	flashlight_on = not flashlight_on
	if _is_compat_renderer:
		# Keep SpotLight3D visible at energy=0 with shadow_caster_mask=0 when OFF: eliminates Godot Compatibility's
		# 1-2s shader-variant recompile & shadow FBO rebuild on toggle while dropping shadow draw calls to 0!
		flashlight.visible = true
		flashlight.shadow_caster_mask = (1 | 8) if flashlight_on else 0
		if not flashlight_on:
			flashlight.light_energy = _flashlight_off_energy()
	else:
		flashlight.visible = flashlight_on
	flashlight_spill.visible = _is_compat_renderer # Compat spill stays in the light set at zero energy
	flashlight_cone.visible = _should_show_flashlight_cone()
	if flashlight_bounce and not flashlight_on:
		flashlight_bounce.visible = false
		flashlight_bounce.light_energy = 0.0
	if sfx_misc:
		_preload_flashlight_click()
		sfx_misc.stream = _sfx_flashlight_click
		sfx_misc.play()


func _eject_brass_casing(w: Dictionary, is_hull := false, override_world_pos := Vector3.ZERO) -> void:
	if _casings.size() >= 18:
		var old: Dictionary = _casings.pop_front()
		if is_instance_valid(old["node"]):
			_release_casing_mi(old["node"] as MeshInstance3D)
	var mi := _acquire_casing_mi()
	mi.mesh = _hull_mesh if is_hull else _casing_mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var spawn_p := override_world_pos if override_world_pos != Vector3.ZERO else weapon_pivot.to_global(w["ejection"])
	mi.global_position = spawn_p
	mi.global_rotation = weapon_pivot.global_rotation + Vector3(PI * 0.5, 0, 0)
	var right := weapon_pivot.global_transform.basis.x
	var up := weapon_pivot.global_transform.basis.y
	var back := weapon_pivot.global_transform.basis.z
	var ej_vel := (Vector3(randf_range(-0.6, 0.2), randf_range(-0.4, 0.2), randf_range(-0.4, 0.4)) if override_world_pos != Vector3.ZERO else (right * randf_range(2.0, 3.2) + up * randf_range(1.6, 2.5) + back * randf_range(0.35, 1.0)))
	var floor_y := global_position.y + 0.012
	var space := get_world_3d().direct_space_state
	if space:
		var land_xz := spawn_p + Vector3(ej_vel.x, 0.0, ej_vel.z) * 0.25
		var fq := PhysicsRayQueryParameters3D.create(Vector3(land_xz.x, spawn_p.y + 0.2, land_xz.z), Vector3(land_xz.x, spawn_p.y - 4.0, land_xz.z), 1)
		var fhit := space.intersect_ray(fq)
		if fhit:
			floor_y = float(fhit["position"].y) + (0.012 if is_hull else 0.008)
	_casings.append({
		"node": mi,
		"vel": ej_vel,
		"ang": Vector3(randf_range(14, 28), randf_range(12, 26), randf_range(-20, 20)),
		"age": 0.0,
		"bounced": false,
		"floor_y": floor_y,
		"is_hull": is_hull,
	})


func _melee_profile() -> Dictionary:
	return MELEE_CATALOG.get(equipped_melee_id, MELEE_CATALOG["knife"])


## Swing offsets of the viewmodel at swing progress `mu` (0..1 of _melee_dur): [pos offset, rot offset, strike 0..1].
## The ONE curve shared by the drawn viewmodel and the hit sweep. Asymmetric weight: a deliberate wind-up that loads a
## touch past the pose just before release (anticipation), then an explosive snap through the impact zone that brakes
## into the follow-through.
func _melee_swing_pose(mu: float) -> Array:
	var wu_f := clampf(_melee_win0 / maxf(_melee_dur, 0.01), 0.05, 0.6)
	var wl := clampf(mu / maxf(wu_f * 0.92, 0.01), 0.0, 1.0)
	var load_k := wl * wl * (3.0 - 2.0 * wl) + 0.10 * smoothstep(0.55, 1.0, wl) * (1.0 - smoothstep(wu_f, wu_f + 0.05, mu))
	var wind := load_k * (1.0 - smoothstep(wu_f, wu_f + 0.08, mu))
	var sx := clampf((mu - wu_f) / 0.14, 0.0, 1.0)
	var strike := 1.0 - pow(1.0 - sx, 3.0)
	var slash := strike * (1.0 - smoothstep(0.62, 1.0, mu))
	if _melee_is_heavy:
		wind = 1.0 - smoothstep(wu_f * 0.5, wu_f + 0.10, mu)
		slash *= 1.08
	var mvp: Dictionary = MELEE_MOVES.get(_melee_move, MELEE_MOVES["slash_rl"])
	return [(mvp["wp"] as Vector3) * wind + (mvp["tp"] as Vector3) * slash, (mvp["wr"] as Vector3) * wind + (mvp["tr"] as Vector3) * slash, strike]


## True when this swing's hit test follows the drawn melee weapon (every swing of a held or quick-drawn melee tool).
## Kicks, shoves, stomps, counters and gun-butt bashes keep the angular sweep.
func _melee_blade_swing() -> bool:
	if _melee_is_gun_bash or _melee_is_counter or _melee_kick_kind != "" or camera == null or weapon_pivot == null:
		return false
	if _melee_move == "shove" or _melee_move == "kick" or _melee_move == "stomp":
		return false
	if current_weapon != 3 and not _quick_melee_active:
		return false
	var root_n := _melee_nodes.get(equipped_melee_id) as Node3D
	return root_n != null and is_instance_valid(root_n) and root_n.is_inside_tree()


## World-space points along the striking end of the melee weapon at swing progress `mu`, posed by the same curve the
## viewmodel draws (hip pose + _melee_swing_pose + the live post-filter springs), so a ray from the lens through them
## lands exactly where the edge is on screen.
func _melee_blade_points(mu: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var root_n := _melee_nodes.get(equipped_melee_id) as Node3D
	if root_n == null or not is_instance_valid(root_n):
		return out
	var info := _compute_melee_tip_info(equipped_melee_id)
	var sw := _melee_swing_pose(mu)
	var w3: Dictionary = WEAPONS[3]
	var pv := Transform3D(Basis.from_euler((w3["hip_rot"] as Vector3) + (sw[1] as Vector3) + _vm_fx_r), (w3["hip_pos"] as Vector3) + (sw[0] as Vector3) + _vm_fx_p)
	var below := weapon_pivot.global_transform.affine_inverse() * root_n.global_transform
	var xf := camera.global_transform * weapon_clearance.transform * pv * below
	var d: Vector3 = info["dir"]
	var c: Vector3 = info["center"]
	var tmin := float(info["tmin"])
	var tmax := float(info["tmax"])
	var hs := float(MELEE_HEAD_START.get(equipped_melee_id, 0.5))
	for f: float in [lerpf(hs, 1.0, 0.15), lerpf(hs, 1.0, 0.55), 0.97]:
		var lp := c + d * (lerpf(tmin, tmax, f) - c.dot(d))
		out.append(xf * lp)
	if info.has("bit"):
		out.append(xf * (info["bit"] as Vector3))
	return out


## Edge sweep between swing progress mu0 and mu1: rays from the lens through the drawn striking end, sub-stepped so a
## fast snap never tunnels through a body between two physics ticks.
func _sweep_melee_blade(mu0: float, mu1: float) -> void:
	var steps := clampi(int(ceil((mu1 - mu0) / 0.012)), 1, 8)
	var cam_p := camera.global_position
	var dirs: Array[Vector3] = []
	for k in range(1, steps + 1):
		for bp in _melee_blade_points(lerpf(mu0, mu1, float(k) / float(steps))):
			var v := bp - cam_p
			if v.length_squared() > 1e-6:
				dirs.append(v.normalized())
	_sweep_melee_dirs(dirs)


func trigger_melee(heavy: bool = false) -> bool:
	if _melee_timer > 0.08 or dead or is_grenade_throwing():
		return false
	if equipped_melee_id != "":
		ensure_weapon_rig(3)
		ensure_melee_node(equipped_melee_id)
		for mk in _melee_nodes.keys():
			if is_instance_valid(_melee_nodes[mk]):
				(_melee_nodes[mk] as Node3D).visible = (str(mk) == equipped_melee_id)
		_sync_melee_left_grip()
	_burst_remaining = 0
	_burst_timer = 0.0
	if _bow_drawing:
		cancel_bow_draw(true)
	if is_reloading:
		is_reloading = false
		reload_cancel_req = false
		_shotgun_fire_on_cancel = false
		reload_pos_off = Vector3.ZERO
		reload_rot_off = Vector3.ZERO
		_reset_weapon_parts()
	var m: Dictionary = _melee_profile()
	var weight := float(m.get("weight", 1.0))
	_melee_is_heavy = heavy and current_weapon == 3
	_melee_power = 1.0
	_melee_is_counter = false
	_melee_is_finisher = false
	_melee_kick_kind = ""
	_melee_winded = false
	if current_weapon == 3 and _melee_blocking:
		stop_melee_block()
	if current_weapon != 3 and equipped_melee_id != "":
		# Quick melee while holding a firearm: whip out the equipped melee weapon for one fast slash
		_quick_melee_active = true
		_melee_is_gun_bash = false
		_melee_combo_idx = 0
		_melee_move = "slash_rl"
		if sniper_scope_alpha > 0.35 and is_instance_valid(weapon_pivot):
			sniper_scope_alpha = 0.0
			_sniper_ads_raw = 0.0
			weapon_pivot.position = WEAPONS[3]["hip_pos"]
			weapon_pivot.rotation = WEAPONS[3]["hip_rot"]
		for ri in range(_weapon_rigs.size()):
			if is_instance_valid(_weapon_rigs[ri]):
				_weapon_rigs[ri].visible = (ri == 3)
	elif current_weapon != 3:
		# No melee weapon equipped: weapon-specific gun-butt bash
		_quick_melee_active = false
		_melee_is_gun_bash = true
		_melee_combo_idx = 0
		_melee_move = "bash_pistol" if (current_weapon == 0 or current_weapon == 6) else "bash_rifle"
	else:
		# Holding the melee weapon: three-hit directional combo, or the weapon's charged heavy move
		_quick_melee_active = false
		_melee_is_gun_bash = false
		if _melee_is_heavy:
			_melee_move = str(m.get("heavy", "overhead"))
			_melee_power = lerpf(1.25, float(m.get("heavy_mult", 1.6)), clampf(_melee_charge, 0.0, 1.0))
			_melee_combo_idx = 0
			_melee_combo_reset = 0.0
		else:
			_melee_combo_idx = (_melee_combo_idx + 1) % 3 if _melee_combo_reset > 0.0 else 0
			_melee_combo_reset = float(m["dur"]) + 0.55
			if _melee_combo_idx == 2:
				# Combo finisher: a thrust for the knife, an overhead chop for everything with a head
				_melee_move = "stab" if equipped_melee_id == "knife" else "overhead"
				_melee_power = 1.3
				_melee_is_finisher = true
			else:
				_melee_move = "slash_rl" if _melee_combo_idx == 0 else "slash_lr"
	if _melee_is_gun_bash:
		_melee_dur = 0.38
	elif _melee_is_heavy:
		_melee_dur = float(m["dur"]) * 1.34
	else:
		_melee_dur = float(m["dur"]) if current_weapon == 3 else minf(0.38, float(m["dur"]))
	if current_weapon == 3 and not _quick_melee_active and not _melee_is_gun_bash:
		# Stamina rhythm: a winded swing still lands, just slower and weaker, so full-stamina blows feel devastating
		var cost := _melee_stamina_cost("heavy" if _melee_is_heavy else "light")
		_melee_winded = stamina < 8.0
		_spend_stamina(cost)
		if _melee_winded:
			_melee_dur /= 0.78
			_melee_power *= 0.68
			_play_on(sfx_hurt, _sfx_exert, randf_range(0.94, 1.06), -7.0)
	# Heavier weapons spend longer winding up; the edge is live for ~20% of the swing after that
	var wu := 0.24 if _melee_is_gun_bash else clampf(0.20 + 0.10 * weight, 0.22, 0.36)
	if _melee_is_heavy:
		wu = 0.18 # the wind-up already happened while charging
	_melee_win0 = wu * _melee_dur
	_melee_win1 = (wu + 0.20) * _melee_dur
	_melee_timer = _melee_dur
	_melee_hit_done = false
	_melee_prev_u = 0.0
	_melee_swing_hits.clear()
	_melee_hits_left = 1 if (_melee_is_gun_bash or _quick_melee_active) else (int(m.get("cleave", 1)) + (1 if _melee_is_heavy else 0))
	_melee_any_hit = false
	_melee_wall_done = false
	_melee_charging = false
	_melee_hitstop_timer = 0.0
	fire_cd = maxf(fire_cd, _melee_dur)
	var mv: Dictionary = MELEE_MOVES.get(_melee_move, MELEE_MOVES["slash_rl"])
	recoil_roll += (-0.085 if _melee_is_heavy else -0.055) * float(mv.get("sign", 1.0)) * (0.4 if str(mv["arc"]) != "yaw" else 1.0)
	trauma = minf(1.0, trauma + (0.14 if _melee_is_heavy else 0.07) * weight)
	_start_melee_lunge(m, mv)
	if sfx_misc and _sfx_melee_swing:
		sfx_misc.stream = _sfx_melee_swing
		var base_pitch := lerpf(1.22, 0.78, clampf((weight - 0.6) / 0.7, 0.0, 1.0))
		sfx_misc.pitch_scale = base_pitch * (0.86 if _melee_is_heavy else 1.0) * randf_range(0.95, 1.06)
		sfx_misc.volume_db = -7.0 if _melee_is_heavy else -9.0
		sfx_misc.play()
	return true


func _start_melee_lunge(m: Dictionary, mv: Dictionary) -> void:
	# Soft target magnetism: step into a zombie that is just out of reach so swings connect instead of whiffing
	_melee_lunge_timer = 0.0
	if camera == null:
		return
	var fwd := -camera.global_transform.basis.z
	var flat := Vector3(fwd.x, 0.0, fwd.z)
	if flat.length_squared() < 0.01:
		return
	flat = flat.normalized()
	var reach := float(m.get("reach", 2.2))
	var best_d := 99.0
	for z_raw in ZombieAI._all_zombies:
		var z := z_raw as ZombieAI
		if not is_instance_valid(z) or z.dead:
			continue
		var to := z.global_position - global_position
		if absf(to.y) > 1.3:
			continue
		to.y = 0.0
		var d := to.length()
		if d < 1.15 or d > reach + 1.35:
			continue
		if flat.dot(to / d) < 0.86:
			continue
		best_d = minf(best_d, d)
	var is_lunge := _melee_move == "lunge"
	if best_d < 90.0 or is_lunge:
		var step := clampf(best_d - 1.25, 0.0, 1.6) if best_d < 90.0 else 1.1
		if is_lunge:
			step = maxf(step, 1.1)
		_melee_lunge_timer = 0.16
		_melee_lunge_vel = flat * (step / 0.16) * 0.55


func trigger_shove() -> bool:
	# [V] with a melee weapon in hand. Context decides the move:
	#   a downed body or crawler at your feet -> HEAD STOMP execution
	#   airborne -> FLYING DROPKICK that flattens everything in a wide cone
	#   otherwise -> a fast BOOT KICK that breaks windups and grabs and shoves the pack back
	if _shove_cd > 0.0 or _melee_timer > 0.08 or dead or camera == null or is_grenade_throwing():
		return false
	if _melee_blocking:
		stop_melee_block()
	_melee_charging = false
	_melee_charge = 0.0
	_lmb_pending = false
	_quick_melee_active = false
	_melee_is_gun_bash = false
	_melee_is_heavy = false
	_melee_is_counter = false
	_melee_is_finisher = false
	_melee_winded = false
	_melee_power = 1.0
	if current_weapon == 3:
		var sz := _find_stomp_target()
		if sz != null:
			return _do_head_stomp(sz)
		if not is_on_floor():
			return _do_dropkick()
	_melee_kick_kind = "kick" if current_weapon == 3 else ""
	_shove_cd = 0.62 if current_weapon == 3 else 0.85
	_melee_move = "kick" if current_weapon == 3 else "shove"
	_melee_dur = 0.34
	_melee_win0 = 0.07
	_melee_win1 = 0.15
	_melee_timer = _melee_dur
	_melee_hit_done = false
	_melee_prev_u = 0.0
	_melee_swing_hits.clear()
	_melee_hits_left = 4
	_melee_any_hit = false
	_melee_wall_done = true
	fire_cd = maxf(fire_cd, _melee_dur)
	trauma = minf(1.0, trauma + 0.06)
	if current_weapon == 3:
		_spend_stamina(_melee_stamina_cost("kick"))
		_kick_tilt = 1.0
		_lunge_forward(0.9)
	if sfx_misc and (_sfx_shove or _sfx_melee_swing):
		sfx_misc.stream = _sfx_shove if _sfx_shove else _sfx_melee_swing
		sfx_misc.pitch_scale = randf_range(0.94, 1.06)
		sfx_misc.volume_db = -5.0
		sfx_misc.play()
	return true


func _update_melee_swing(delta: float) -> void:
	_melee_charge_pose = lerpf(_melee_charge_pose, _melee_charge if _melee_charging else 0.0, 1.0 - exp(-delta * 16.0))
	if _melee_hitstop_timer > 0.0:
		var held := minf(delta, _melee_hitstop_timer * maxf(Engine.time_scale, 0.05))
		_melee_hitstop_timer = maxf(0.0, _melee_hitstop_timer - held / maxf(Engine.time_scale, 0.05))
		delta -= held
		if delta <= 0.000001:
			return
	if _melee_timer <= 0.0:
		_melee_drag_timer = 0.0
		return
	if _melee_drag_timer > 0.0:
		# Blade meat-drag: the edge crawls through tissue at quarter speed before it shears clean through
		_melee_drag_timer = maxf(0.0, _melee_drag_timer - delta)
		delta *= 0.25
	_melee_timer = maxf(0.0, _melee_timer - delta)
	var elapsed := _melee_dur - _melee_timer
	if _melee_is_counter and not _melee_hit_done and elapsed >= _melee_win0:
		_melee_hit_done = true
		_apply_counter_hit()
	elif not _melee_hit_done and _melee_blade_swing():
		# The edge is live from the moment it leaves the wind-up until it has braked into the follow-through, and it
		# only meets what the drawn weapon actually passes over on screen
		var dur := maxf(_melee_dur, 0.01)
		var wu_f := clampf(_melee_win0 / dur, 0.05, 0.6)
		# The sweep trails the drawn edge by MELEE_BURY of the swing: contact resolves (and hitstop freezes) once the
		# edge has carried a few centimetres INTO the silhouette, so the frozen frame shows it buried, not grazing
		var mu1 := clampf(elapsed / dur, 0.0, 1.0) - MELEE_BURY
		var mu0 := maxf(_melee_prev_u, wu_f - 0.004)
		if mu1 > mu0:
			_sweep_melee_blade(mu0, mu1)
			_melee_prev_u = mu1
		if mu1 >= wu_f + 0.22:
			_melee_hit_done = true
	elif elapsed >= _melee_win0 and not _melee_hit_done:
		var span_t := maxf(_melee_win1 - _melee_win0, 0.01)
		var u1 := clampf((elapsed - _melee_win0) / span_t, 0.0, 1.0)
		_sweep_melee(_melee_prev_u, u1)
		_melee_prev_u = u1
		if u1 >= 1.0:
			_melee_hit_done = true
	if _melee_timer <= 0.0 and _quick_melee_active:
		_quick_melee_active = false
		for ri in range(_weapon_rigs.size()):
			if is_instance_valid(_weapon_rigs[ri]):
				_weapon_rigs[ri].visible = (ri == current_weapon)


func _perform_melee_hit() -> void:
	# Whole-arc resolve in one call (scripted tests and anything that needs an instant swing result)
	_sweep_melee(0.0, 1.0)
	_melee_prev_u = 1.0
	_melee_hit_done = true


func _melee_ray_dirs(u0: float, u1: float) -> Array[Vector3]:
	var cb := camera.global_transform.basis
	var fwd := -cb.z
	var right := cb.x
	var up := cb.y
	var mv: Dictionary = MELEE_MOVES.get(_melee_move, MELEE_MOVES["slash_rl"])
	var span := deg_to_rad(float(mv.get("span", 40.0)))
	var sgn := float(mv.get("sign", 1.0))
	var out: Array[Vector3] = []
	match str(mv.get("arc", "yaw")):
		"thrust":
			if u0 <= 0.001:
				for a: float in [0.0, -0.5, 0.5, -1.0, 1.0]:
					var ang := a * span * 0.5
					out.append((fwd * cos(ang) + right * sin(ang)).normalized())
				out.append((fwd * 0.97 - up * 0.24).normalized())
			else:
				out.append(fwd)
		"pitch":
			for k in range(3):
				var uu := lerpf(u0, u1, float(k + 1) / 3.0)
				# An overhead chop carries on down to the floor, so it finishes crawlers and anything knocked flat
				var ang_p := lerpf(span * 0.5, -span * 0.95, uu)
				var base := (fwd * cos(ang_p) + up * sin(ang_p)).normalized()
				out.append(base)
				out.append((base + right * 0.11).normalized())
				out.append((base - right * 0.11).normalized())
		_:
			for k in range(4):
				var uu := lerpf(u0, u1, float(k + 1) / 4.0)
				var ang_y := lerpf(span * 0.5, -span * 0.5, uu) * sgn
				var base_y := (fwd * cos(ang_y) + right * sin(ang_y)).normalized()
				out.append(base_y)
				out.append((base_y - up * 0.16).normalized())
	return out


func _melee_swing_dir() -> Vector3:
	var cb := camera.global_transform.basis
	var fwd := -cb.z
	var mv: Dictionary = MELEE_MOVES.get(_melee_move, MELEE_MOVES["slash_rl"])
	match str(mv.get("arc", "yaw")):
		"pitch":
			return (fwd * 0.72 - cb.y * 0.65).normalized()
		"thrust":
			return fwd
		_:
			return (fwd * 0.62 - cb.x * 0.76 * float(mv.get("sign", 1.0))).normalized()


func _sweep_melee(u0: float, u1: float) -> void:
	if camera == null:
		return
	_sweep_melee_dirs(_melee_ray_dirs(u0, u1))


func _sweep_melee_dirs(dirs: Array[Vector3]) -> void:
	var space := get_world_3d().direct_space_state
	if space == null or camera == null:
		return
	var m: Dictionary = _melee_profile()
	var is_shove := _melee_move == "shove" or _melee_move == "kick"
	var reach: float = 1.85 if _melee_is_gun_bash else (1.95 if is_shove else float(m["reach"]) * (1.12 if _melee_is_heavy else 1.0))
	var origin := camera.global_position
	var swing_dir := _melee_swing_dir()
	var fwd := -camera.global_transform.basis.z
	for dir: Vector3 in dirs:
		if _melee_hits_left <= 0:
			break
		var wq := PhysicsRayQueryParameters3D.create(origin, origin + dir * reach, 1)
		wq.exclude = [get_rid()]
		var wh := space.intersect_ray(wq)
		var max_d := origin.distance_to(wh["position"]) if not wh.is_empty() else reach
		var zh := ZombieAI.raycast_all_zombies(origin, dir, max_d)
		if not zh.is_empty():
			var z := zh["zombie"] as ZombieAI
			if is_instance_valid(z) and not _melee_swing_hits.has(z):
				_melee_swing_hits[z] = true
				_melee_hits_left -= 1
				_apply_melee_to_zombie(z, zh, swing_dir, m, is_shove)
		elif not wh.is_empty() and not _melee_wall_done and not _melee_any_hit and dir.dot(fwd) > 0.965 and max_d < reach * 0.82:
			_melee_wall_done = true
			_melee_wall_impact(wh, dir, m)


func _apply_melee_to_zombie(z: ZombieAI, zh: Dictionary, swing_dir: Vector3, m: Dictionary, is_shove: bool) -> void:
	var m_class := "blunt" if (_melee_is_gun_bash or is_shove) else str(m.get("class", "blade"))
	var zone := str(zh["zone"])
	var dmg: float = 34.0 if _melee_is_gun_bash else (9.0 if is_shove else float(m["damage"]) * _melee_power)
	if perks.has("adrenal") and not is_shove:
		dmg *= 1.25
	var is_kick := is_shove and _melee_kick_kind == "kick"
	var poise_add := 45.0 if _melee_is_gun_bash else ((160.0 if is_kick else 140.0) if is_shove else float(m.get("poise", 40.0)) * (1.45 if _melee_is_heavy else 1.0))
	var kb := 5.2 if _melee_is_gun_bash else ((8.8 if is_kick else 7.5) if is_shove else float(m.get("kb", 4.2)) * (1.35 if _melee_is_heavy else 1.0))
	var horiz := Vector3(swing_dir.x, 0.0, swing_dir.z)
	if is_shove or horiz.length_squared() < 0.01:
		var f := -camera.global_transform.basis.z
		horiz = Vector3(f.x, 0.0, f.z)
	horiz = horiz.normalized()
	# Knife backstab: a zombie facing away from the blade takes a multiplied hit
	var backstab := false
	if not _melee_is_gun_bash and not is_shove and m.has("backstab") and not z.dead:
		var z_fwd := Vector3(sin(z.rotation.y), 0.0, cos(z.rotation.y))
		var p_fwd := -camera.global_transform.basis.z
		if z_fwd.dot(Vector3(p_fwd.x, 0.0, p_fwd.z).normalized()) > 0.35:
			dmg *= float(m["backstab"])
			backstab = true
	var is_tool := not _melee_is_gun_bash and not is_shove
	var opts := {
		"class": m_class,
		"poise": poise_add,
		"kb": horiz * kb,
		"sever": float(m.get("sever", 0.0)) * (1.25 if _melee_is_heavy else 1.0) if is_tool else 0.0,
		"heavy": _melee_is_heavy,
		"knockdown": (_melee_is_heavy and bool(m.get("knockdown", false)) and _melee_power >= 1.4) or (is_shove and z.variant == ZombieAI.Variant.RUNNER)
			or (is_kick and (z.state == ZombieAI.State.STAGGER or z.state == ZombieAI.State.TRIPPED)),
		"armor_pierce": float(m.get("armor_pierce", 1.0)) if is_tool else 1.0,
		"armor_break": is_tool and bool(m.get("armor_break", false)),
		"bleed_dps": float(m.get("bleed_dps", 0.0)) if is_tool else 0.0,
		"bleed_dur": float(m.get("bleed_dur", 0.0)),
		"shove": is_shove,
		"gun_bash": _melee_is_gun_bash,
		"finisher": _melee_is_finisher,
	}
	var hit := {"zone": zone, "pos": zh["pos"], "dir": swing_dir, "dmg": dmg, "dist": float(zh["dist"])}
	var res: Dictionary = z.apply_melee(hit, opts)
	if bool(res.get("corpse_hit", false)):
		if is_tool:
			_add_melee_blood(0.18)
		return
	var is_hs := bool(res.get("headshot", false))
	var killed := bool(res.get("killed", false))
	var blocked := bool(res.get("armor_block", false))
	var _melee_any_hit_before := _melee_any_hit
	_melee_any_hit = true
	if not is_shove:
		emit_signal("hit_confirmed", is_hs, killed)
	if is_tool and not blocked:
		_add_melee_blood(0.35)
	if killed and backstab:
		emit_signal("score_event", "BACKSTAB", 50)
	for ev in res.get("events", []):
		emit_signal("score_event", str(ev[0]), int(ev[1]))
	var reaction := str(res.get("reaction", ""))
	if reaction == "skull" or (reaction == "flesh" and zone == "HEAD" and killed):
		_close_execution_pulse(float(zh["dist"]))
	if is_kick:
		_play_melee_aux(_sfx_kick_thud, randf_range(0.92, 1.06), -1.0)
	else:
		_play_melee_reaction(reaction)
	# Pause at contact; the wrist rebound and blade drag play as the swing resumes.
	var weight := float(m.get("weight", 1.0)) if is_tool else 0.7
	var mv: Dictionary = MELEE_MOVES.get(_melee_move, MELEE_MOVES["slash_rl"])
	var arc := str(mv.get("arc", "yaw"))
	var sgn := float(mv.get("sign", 1.0))
	var is_blunt_cls := m_class == "blunt" or m_class == "bar"
	var big := _melee_is_heavy or _melee_is_finisher or killed or is_hs
	var heft := clampf((weight - 0.6) / 0.7, 0.0, 1.0)
	var strong := _melee_is_heavy or _melee_is_finisher or killed
	var stop := 0.022
	if is_shove:
		stop = 0.022
	elif is_blunt_cls or not is_tool:
		stop = lerpf(0.085, 0.115, heft) if strong else lerpf(0.052, 0.065, heft)
		if not blocked and not _melee_any_hit_before:
			# Rebound off bone: the club springs back against the swing direction
			var rb_s := (0.55 if big else 0.36) * weight
			if arc == "pitch":
				_vm_spring_v += Vector3(0.0, 0.42, 0.26) * rb_s
				_vm_spring_rv += Vector3(0.95, 0.0, 0.0) * rb_s
			else:
				_vm_spring_v += Vector3(0.38 * sgn, 0.05, 0.22) * rb_s
				_vm_spring_rv += Vector3(0.0, -0.55 * sgn, -0.85 * sgn) * rb_s
	else:
		stop = lerpf(0.070, 0.095, heft) if strong else lerpf(0.036, 0.048, heft)
		if not blocked and not _melee_any_hit_before:
			_melee_drag_timer = maxf(_melee_drag_timer, clampf(0.045 + 0.022 * weight * (1.35 if big else 1.0), 0.045, 0.075))
	_melee_hitstop_timer = maxf(_melee_hitstop_timer, minf(stop, 0.115))
	trauma = minf(1.0, trauma + (0.10 + 0.10 * weight) * (1.4 if _melee_is_heavy else 1.0))
	if arc == "pitch":
		hit_pitch_kick -= 0.035 * weight
	else:
		hit_roll_kick += 0.030 * weight * sgn
		hit_pitch_kick -= 0.012 * weight * (1.5 if big else 1.0) # forward punch into the blow
	recoil_fov = minf(recoil_fov, -(0.9 + (0.8 if big else 0.0)) * weight)
	if sfx_hit:
		var st: AudioStream = null
		if blocked and _sfx_melee_wall:
			st = _sfx_melee_wall
		elif is_blunt_cls or not is_tool:
			st = _sfx_melee_blunt_heavy if (big and _sfx_melee_blunt_heavy and not is_shove) else (_sfx_melee_blunt if _sfx_melee_blunt else _sfx_melee_cleave)
		else:
			st = _sfx_melee_blade_chop if ((big or m_class == "axe") and _sfx_melee_blade_chop) else _sfx_melee_cleave
		if st == null and not _sfx_hit_flesh.is_empty():
			st = _sfx_hit_flesh[0]
		if st:
			sfx_hit.stream = st
			sfx_hit.pitch_scale = (randf_range(0.80, 0.90) if _melee_is_heavy else randf_range(0.94, 1.08)) * (1.25 if blocked else 1.0)
			# explicit level: sfx_hit is shared with kicks / parries / counters, which leave it at 0..+2 dB
			sfx_hit.volume_db = -5.0 - (HEAVY_MELEE_TRIM_DB if (_melee_is_heavy or _melee_is_finisher) else 0.0)
			sfx_hit.play()
	# Third layer: blunt crits / heads add the bone snap, heavy cleaves add the wet tear (unless the reaction already did)
	if not blocked and is_tool:
		if is_blunt_cls and (is_hs or _melee_is_heavy or _melee_is_finisher) and reaction != "bone" and reaction != "skull":
			_play_on(sfx_melee_layer, _sfx_bone_crack, randf_range(0.90, 1.05), -3.5)
		elif not is_blunt_cls and big and reaction != "flesh":
			_play_on(sfx_melee_layer, _sfx_flesh_tear, randf_range(0.92, 1.06), -4.0)
	if is_tool and not blocked and not is_blunt_cls and big and VFXManager.instance:
		_melee_arterial_streak(zh["pos"] as Vector3, swing_dir)
	if not is_shove and sfx_hit_tick and _sfx_hit_confirm:
		sfx_hit_tick.stream = _sfx_hit_confirm
		sfx_hit_tick.pitch_scale = 1.16 if is_hs else 0.94
		sfx_hit_tick.play()


## Heavy blade cleave: arterial streaks flung along the swing paint the nearest wall / floor behind the body.
func _melee_arterial_streak(at: Vector3, swing_dir: Vector3) -> void:
	var space := get_world_3d().direct_space_state
	if space == null:
		return
	# One streak flung along the edge's travel, one exit spray straight through the body onto the wall behind it
	var through := -camera.global_transform.basis.z
	through = Vector3(through.x, 0.0, through.z).normalized()
	for k in range(3):
		var base := swing_dir if k < 2 else (through + Vector3(0.0, 0.10, 0.0)).normalized()
		var d := (base + Vector3(randf_range(-0.25, 0.25), randf_range(-0.30, 0.05) - 0.10 * float(k % 2), randf_range(-0.25, 0.25)) * (1.0 if k < 2 else 0.4)).normalized()
		var q := PhysicsRayQueryParameters3D.create(at, at + d * 3.2, 1)
		q.exclude = [get_rid()]
		var h := space.intersect_ray(q)
		if h.is_empty():
			continue
		var hn: Vector3 = h["normal"]
		var tang := d - hn * d.dot(hn)
		var stretch := clampf(1.0 / maxf(absf(d.dot(hn)), 0.30), 1.2, 2.8)
		var sz := randf_range(0.45, 0.80)
		VFXManager.instance.spawn_blood_decal(h["position"] as Vector3, hn, Vector3(sz * 0.6, 0.32, sz * stretch), tang)


func _melee_wall_impact(wh: Dictionary, dir: Vector3, m: Dictionary) -> void:
	# Swinging into a wall bites the surface, clanks, and bounces the swing short instead of passing through silently
	var col = wh.get("collider")
	if VFXManager.instance:
		VFXManager.instance.spawn_surface_impact(wh["position"], wh["normal"], dir, col, 0)
	# Destructible props (crates, doors, glass, ...) take the blow (contract with world_builder props)
	if col != null and is_instance_valid(col) and (col as Object).has_method("take_prop_damage"):
		col.take_prop_damage(float(m.get("damage", 65.0)) * _melee_power, wh["position"], dir, "melee")
	var weight := 0.7 if _melee_is_gun_bash else float(m.get("weight", 1.0))
	trauma = minf(1.0, trauma + 0.12 * weight)
	hit_pitch_kick += 0.02 * weight
	_melee_hitstop_timer = maxf(_melee_hitstop_timer, 0.03)
	_melee_timer = minf(_melee_timer, _melee_dur * 0.42)
	_melee_hit_done = true
	var surf := _melee_impact_noise(wh["position"], col)
	if sfx_hit and (_sfx_melee_wall or _sfx_impact_hard):
		sfx_hit.stream = _sfx_melee_wall if _sfx_melee_wall else _sfx_impact_hard
		sfx_hit.pitch_scale = (1.25 if surf == "metal" else (0.72 if surf == "wood" else 0.95)) * randf_range(0.94, 1.06)
		sfx_hit.play()


## Reports a blade or blunt weapon striking the world (metal rings further) and returns the struck surface.
func _melee_impact_noise(pos: Vector3, col: Variant) -> String:
	var surf := "plaster"
	if col != null and is_instance_valid(col) and (col as Object).has_meta(&"surface"):
		surf = str((col as Object).get_meta(&"surface"))
	if surf == "metal":
		emit_player_noise(pos, NOISE_MELEE_METAL, "melee_metal")
	else:
		emit_player_noise(pos, NOISE_MELEE_WALL, "melee_wall")
	return surf


func get_melee_focus() -> bool:
	# True when a living zombie sits inside the equipped melee weapon's reach along the crosshair (HUD "in range" cue)
	if camera == null or dead:
		return false
	var m: Dictionary = _melee_profile()
	var zh := ZombieAI.raycast_all_zombies(camera.global_position, -camera.global_transform.basis.z, float(m.get("reach", 2.2)))
	return not zh.is_empty() and is_instance_valid(zh["zombie"]) and not (zh["zombie"] as ZombieAI).dead


# ---------------------------------------------------------------------------------------------------------------------
# Melee depth: stamina, guard / perfect parry / counter, boot kick / dropkick / head stomp, weapon throw, blood, slow-mo
# ---------------------------------------------------------------------------------------------------------------------

func _melee_weight_t() -> float:
	return clampf((float(_melee_profile().get("weight", 1.0)) - 0.6) / 0.7, 0.0, 1.0)


func _melee_stamina_cost(kind: String) -> float:
	var c := 0.0
	match kind:
		"light": c = lerpf(11.0, 20.0, _melee_weight_t())
		"heavy": c = lerpf(24.0, 34.0, _melee_weight_t())
		"kick": c = 4.0
		"dropkick": c = 16.0
		"throw": c = 18.0
		"block": c = 22.0
	return c * (0.8 if perks.has("adrenal") else 1.0) * (0.7 if perks.has("staminup") else 1.0)


func _spend_stamina(cost: float) -> void:
	stamina = maxf(0.0, stamina - cost)
	_stamina_regen_delay = 0.55


func _restore_stamina(amount: float) -> void:
	stamina = minf(max_stamina, stamina + amount)


func _tick_stamina(delta: float) -> void:
	if _stamina_regen_delay > 0.0:
		_stamina_regen_delay = maxf(0.0, _stamina_regen_delay - delta)
	elif stamina < max_stamina:
		var rate := 28.0 * (1.35 if perks.has("adrenal") else 1.0) * (1.4 if perks.has("staminup") else 1.0) * (0.4 if _melee_blocking else 1.0)
		stamina = minf(max_stamina, stamina + rate * delta)


func _play_on(pl: AudioStreamPlayer, st: AudioStream, pitch := 1.0, vol_db := 0.0) -> void:
	if pl == null or st == null:
		return
	pl.stream = st
	pl.pitch_scale = pitch
	# melee impact layers share the -3.5 dB combat headroom trim
	var layer := pl == sfx_melee_aux or pl == sfx_melee_layer
	pl.volume_db = vol_db - ((MELEE_LAYER_TRIM_DB + (HEAVY_MELEE_TRIM_DB if _melee_is_heavy else 0.0)) if layer else 0.0)
	pl.play()


func _play_melee_aux(st: AudioStream, pitch := 1.0, vol_db := -2.0) -> void:
	_play_on(sfx_melee_aux, st, pitch, vol_db)


func _play_melee_reaction(reaction: String) -> void:
	# The anatomical layer of a hit, stacked on the weapon impact that sfx_hit is already playing
	match reaction:
		"bone": _play_melee_aux(_sfx_bone_crack, randf_range(0.92, 1.08), -1.5)
		"flesh": _play_melee_aux(_sfx_flesh_tear, randf_range(0.92, 1.08), -1.5)
		"skull": _play_melee_aux(_sfx_skull_crush, randf_range(0.94, 1.04), 0.0)


func _add_melee_blood(amount: float, mid: String = "") -> void:
	var id := mid if mid != "" else equipped_melee_id
	if id == "":
		return
	_blood_by_id[id] = minf(1.0, float(_blood_by_id.get(id, 0.0)) + amount)
	if id == equipped_melee_id:
		_melee_blood = float(_blood_by_id[id])


func _close_execution_pulse(dist: float) -> void:
	# Arterial spray across the bodycam lens on a close decapitation, skull crush or stomp
	if dist < 2.4:
		blood_splash = maxf(blood_splash, clampf(1.25 - dist * 0.3, 0.45, 1.0))


func _slowmo_allowed() -> bool:
	return not deterministic_camera and DisplayServer.get_name() != "headless" and not dead and is_inside_tree() and not get_tree().paused


func _trigger_hit_slowmo(scale: float, real_dur: float) -> void:
	# Impact micro slow-motion, timed against the wall clock so time_scale always comes back to exactly 1.0
	if not _slowmo_allowed():
		return
	Engine.time_scale = clampf(minf(Engine.time_scale, scale), 0.05, 1.0)
	_slowmo_end_usec = maxi(_slowmo_end_usec, Time.get_ticks_usec() + int(real_dur * 1000000.0))


func _tick_slowmo() -> void:
	if _slowmo_end_usec != 0 and (Time.get_ticks_usec() >= _slowmo_end_usec or not _slowmo_allowed()):
		_reset_time_scale()


func _reset_time_scale() -> void:
	_slowmo_end_usec = 0
	if Engine.time_scale != 1.0:
		Engine.time_scale = 1.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_EXIT_TREE or what == NOTIFICATION_PREDELETE:
		if _slowmo_end_usec != 0 or Engine.time_scale != 1.0:
			_reset_time_scale()


func _exit_tree() -> void:
	for bin: Array in _idle_floor_cards:
		for mi: MeshInstance3D in bin:
			if is_instance_valid(mi) and mi.get_parent() == null:
				mi.free()
		bin.clear()
	_glb_cache.clear()
	_casing_pool.clear()
	_clear_concussion()
	if _concussion_filter:
		var slot := _concussion_slot()
		if slot >= 0:
			AudioServer.remove_bus_effect(0, slot)
	_reset_time_scale()


static func release_static_caches() -> void:
	_smoke_wisp_tex = null
	_smoke_puff_tex = null
	_fire_plume_tex = null
	_napalm_puff_tex = null
	_napalm_jet_tex = null
	_snow_puff_tex = null
	_ember_mat = null
	_ember_mesh = null
	_flame_puff_quad = null
	_shock_dome_mesh = null
	_frag_dust_material = null
	_frag_chip_meshes.clear()
	_bolt_mat = null
	_shock_spark_mesh = null
	_glass_glint_mesh = null
	_streak_dirt_mat = null
	_blast_flash_mesh = null
	_fuze_smoke_mesh = null
	_grenade_aabb_cache.clear()
	_grenade_arc_mat = null
	_grenade_scene_cache.clear()
	_crater_debris_meshes.clear()
	_casing_mesh = null
	_hull_mesh = null
	_mag_mesh_g17 = null
	_mag_mesh_ar = null
	_mag_mat_ar = null
	_mag_mat_dark = null
	_tritium_mesh = null
	_tritium_mat_rear = null
	_tritium_mat_front = null
	_enbloc_clip_mesh = null
	_enbloc_clip_mat = null
	_fire_shader = null
	_char_shader = null
	_shimmer_shader = null
	_blood_coat_shader = null
	_boot_print_shader = null
	_electric_field_shader = null
	_blast_scorch_shader = null
	_shock_dome_shader = null
	_shock_band_shader = null
	_tamed_metal_shader = null
	_tamed_metal_shader_2s = null


# --- Active guard, perfect parry and counter-attack ---

func start_melee_block(from_input: bool = false) -> bool:
	if dead or current_weapon != 3 or equipped_melee_id == "" or _melee_block_cd > 0.0 or grabbed_by != null or is_grenade_throwing():
		return false
	if _melee_blocking:
		return true
	_melee_blocking = true
	_melee_block_from_input = from_input
	_melee_block_elapsed = 0.0
	_melee_charging = false
	_melee_charge = 0.0
	_lmb_pending = false
	_melee_tap_buffer = 0.0
	# A tapped RMB still sweeps through the whole perfect-parry arc before the guard may drop
	_melee_parry_hold = PARRY_WINDOW if from_input else 0.0
	# Weighted brace whoosh, pitched by the weapon's heft; a short view brace-in comes from _melee_guard_brace
	var wt := _melee_weight_t()
	_play_on(sfx_melee_aux, _sfx_guard_raise if _sfx_guard_raise else _sfx_melee_swing, lerpf(1.10, 0.86, wt) * randf_range(0.97, 1.03), -4.0 if _sfx_guard_raise else -9.0)
	trauma = minf(1.0, trauma + 0.03 + 0.03 * wt)
	return true


func stop_melee_block() -> void:
	_melee_blocking = false
	_melee_block_from_input = false
	_melee_parry_hold = 0.0


## True once a running swing has nothing left to commit: the edge finished its live window (or already hit),
## a counter has landed, or a plain boot kick connected. Wind-ups and live strikes stay committed.
func _melee_swing_cancellable() -> bool:
	if _melee_timer <= 0.0:
		return true
	if _quick_melee_active or _melee_is_gun_bash or _melee_kick_kind == "dropkick" or _melee_kick_kind == "stomp":
		return false
	var elapsed := _melee_dur - _melee_timer
	return _melee_hit_done or elapsed >= _melee_win1


## Cuts the swing's follow-through so RMB snaps straight into the guard (the strike itself already resolved).
func _cancel_melee_swing_for_guard() -> void:
	_melee_timer = 0.0
	_melee_hitstop_timer = 0.0
	_melee_hit_done = true
	_melee_lunge_timer = 0.0
	_melee_is_counter = false
	_melee_is_finisher = false
	_melee_kick_kind = ""
	_melee_charging = false
	_melee_charge = 0.0
	_lmb_pending = false
	_melee_tap_buffer = 0.0


func _guard_faces(src: Vector3) -> bool:
	var to := src - global_position
	to.y = 0.0
	if to.length_squared() < 0.0004:
		return true
	var f := -global_transform.basis.z
	f.y = 0.0
	return f.normalized().dot(to.normalized()) >= GUARD_CONE_DOT


func is_guarding_against(attacker: Node3D) -> bool:
	return _melee_blocking and current_weapon == 3 and not dead and grabbed_by == null and attacker != null and is_instance_valid(attacker) and _guard_faces(attacker.global_position)


func _resolve_attacker(from_pos: Vector3) -> ZombieAI:
	var tagged := incoming_attacker as ZombieAI
	incoming_attacker = null
	if tagged != null and is_instance_valid(tagged) and not tagged.dead:
		return tagged
	# Fallback: the nearest zombie that is mid-blow right next to us
	var best: ZombieAI = null
	var best_d := 3.0
	for z_raw in ZombieAI._all_zombies:
		var z := z_raw as ZombieAI
		if not is_instance_valid(z) or z.dead:
			continue
		if z.state != ZombieAI.State.STRIKE and z.state != ZombieAI.State.CHARGE and z.state != ZombieAI.State.LEAP and z.state != ZombieAI.State.GRAB:
			continue
		var ref := from_pos if from_pos != Vector3.ZERO else global_position
		var d := z.global_position.distance_to(ref)
		if d < best_d:
			best_d = d
			best = z
	return best


func _melee_defend(amount: float, from_pos: Vector3) -> float:
	# Returns the damage that gets through the guard (0 on a perfect parry); untouched when not guarding this blow
	var attacker := _resolve_attacker(from_pos)
	if not _melee_blocking or current_weapon != 3 or grabbed_by != null or attacker == null:
		return amount
	var src := attacker.global_position if from_pos == Vector3.ZERO else from_pos
	if not _guard_faces(src):
		return amount
	var to_att := attacker.global_position - global_position
	to_att.y = 0.0
	var away := to_att.normalized() if to_att.length_squared() > 0.01 else -global_transform.basis.z
	if _melee_block_elapsed <= PARRY_WINDOW:
		# PERFECT PARRY: deflect, stagger it wide open, and open the counter window
		attacker.apply_parry_stun(1.90)
		_melee_counter_window = 1.35
		_melee_counter_target = attacker
		_restore_stamina(15.0)
		_melee_hitstop_timer = maxf(_melee_hitstop_timer, 0.072)
		parry_flash = 1.0
		_melee_parry_whip = 1.0
		damage_invuln = maxf(damage_invuln, 0.25)
		_play_on(sfx_hit, _sfx_parry_clang, randf_range(0.97, 1.04), 0.0)
		_play_melee_aux(_sfx_melee_wall if _sfx_melee_wall else _sfx_impact_hard, 1.35, -5.0)
		if VFXManager.instance and camera:
			var cb := camera.global_transform.basis
			var guard_pt := camera.global_position - cb.z * 0.62 + cb.x * 0.05 + cb.y * 0.02
			# Steel-on-bone deflection: sparks spray off the guard to both sides and away, with a hot flash
			VFXManager.instance.spawn_muzzle_sparks(guard_pt, (away + Vector3.UP * 0.35).normalized(), true)
			VFXManager.instance.spawn_parry_sparks(guard_pt, (cb.x * 0.9 + cb.y * 0.35 - cb.z * 0.4).normalized())
			VFXManager.instance.spawn_parry_sparks(guard_pt, (-cb.x * 0.9 + cb.y * 0.35 - cb.z * 0.4).normalized())
		muzzle_elapsed = 0.0
		muzzle_peak_e = 2.2
		hit_roll_kick += 0.16 * (1.0 if randf() < 0.5 else -1.0)
		hit_pitch_kick += 0.045
		trauma = minf(1.0, trauma + 0.28)
		recoil_fov = maxf(recoil_fov, 1.6)
		_trigger_hit_slowmo(0.25, 0.085)
		emit_signal("score_event", "PERFECT PARRY", 35)
		return 0.0
	# NORMAL BLOCK: soak 75%, pay stamina, shove the attacker back; an empty tank breaks the guard
	_spend_stamina(_melee_stamina_cost("block"))
	attacker.apply_knockback(away * 3.2)
	_play_on(sfx_hit, _sfx_kick_thud if _sfx_kick_thud else _sfx_melee_blunt, randf_range(0.78, 0.88), -1.0)
	_play_melee_aux(_sfx_melee_wall, randf_range(0.82, 0.92), -7.0)
	trauma = minf(1.0, trauma + 0.16)
	hit_pitch_kick += 0.03
	_melee_hitstop_timer = maxf(_melee_hitstop_timer, 0.054)
	_guard_jolt = maxf(_guard_jolt, 0.6)
	if stamina <= 0.0:
		stop_melee_block()
		_melee_block_cd = 0.5
		_guard_jolt = 1.0
		trauma = minf(1.0, trauma + 0.25)
		hit_roll_kick += 0.10
		emit_signal("status_message", "GUARD BROKEN")
	return amount * 0.25


func trigger_melee_counter() -> bool:
	# LMB inside the counter window after a perfect parry: lunge in and execute the staggered attacker
	if dead or current_weapon != 3 or equipped_melee_id == "" or _melee_counter_window <= 0.0 or camera == null:
		return false
	var z := _melee_counter_target
	if z == null or not is_instance_valid(z) or z.dead:
		_melee_counter_window = 0.0
		_melee_counter_target = null
		return false
	stop_melee_block()
	_melee_charging = false
	_melee_charge = 0.0
	_lmb_pending = false
	var m: Dictionary = _melee_profile()
	_quick_melee_active = false
	_melee_is_gun_bash = false
	_melee_is_heavy = true
	_melee_is_counter = true
	_melee_is_finisher = true
	_melee_kick_kind = ""
	_melee_winded = false
	_melee_move = "lunge" if equipped_melee_id == "knife" else str(m.get("heavy", "overhead"))
	_melee_power = 2.8
	_melee_dur = float(m["dur"]) * 1.12
	_melee_win0 = 0.20 * _melee_dur
	_melee_win1 = 0.40 * _melee_dur
	_melee_timer = _melee_dur
	_melee_hit_done = false
	_melee_prev_u = 0.0
	_melee_swing_hits.clear()
	_melee_hits_left = 0
	_melee_any_hit = false
	_melee_wall_done = true
	_melee_hitstop_timer = 0.0
	_melee_combo_idx = 0
	_melee_combo_reset = 0.0
	_melee_counter_window = 0.0
	fire_cd = maxf(fire_cd, _melee_dur)
	# Lunge and turn into the stunned body
	var to := z.global_position - global_position
	to.y = 0.0
	var d := to.length()
	if d > 0.05:
		var dir := to / d
		var step := clampf(d - 1.05, 0.0, 2.4)
		_melee_lunge_timer = 0.14
		_melee_lunge_vel = dir * (step / 0.14) * 0.6
		var want_yaw := atan2(-dir.x, -dir.z)
		if absf(wrapf(want_yaw - yaw, -PI, PI)) < 1.3:
			yaw = lerp_angle(yaw, want_yaw, 0.65)
			rotation.y = yaw
	trauma = minf(1.0, trauma + 0.18)
	recoil_roll -= 0.09
	if sfx_misc and _sfx_melee_swing:
		_play_on(sfx_misc, _sfx_melee_swing, lerpf(1.1, 0.74, _melee_weight_t()), -2.5)
	return true


func _apply_counter_hit() -> void:
	var z := _melee_counter_target
	_melee_counter_target = null
	if z == null or not is_instance_valid(z) or z.dead or camera == null:
		return
	var m: Dictionary = _melee_profile()
	var cls := str(m.get("class", "blade"))
	var edged := cls == "blade" or cls == "axe"
	var dmg := float(m["damage"]) * 2.8 * (1.25 if perks.has("adrenal") else 1.0)
	var hpos := z.face_focus_position()
	var dir := (hpos - camera.global_position).normalized()
	var flat := Vector3(dir.x, 0.0, dir.z).normalized()
	var opts := {
		"class": cls, "poise": 400.0, "kb": flat * (4.5 if edged else 9.5), "sever": 8.0 if edged else 0.0, "heavy": true,
		"finisher": true, "knockdown": not edged, "armor_pierce": 2.0, "armor_break": true,
		"bleed_dps": float(m.get("bleed_dps", 0.0)), "bleed_dur": float(m.get("bleed_dur", 0.0)), "shove": false,
	}
	_melee_swing_hits[z] = true
	var res: Dictionary = z.apply_melee({"zone": "HEAD", "pos": hpos, "dir": dir, "dmg": dmg, "dist": 1.0}, opts)
	if not z.dead and z.variant != ZombieAI.Variant.BRUISER and not z.is_boss:
		# The counter is an execution: edges take the head clean off, blunt caves the skull in (bosses only take the hit)
		var r2 := z.apply_shot([{"zone": "HEAD", "pos": hpos, "dir": dir, "dmg": z.health * 3.0 + 120.0, "dist": 1.0, "sever": 8.0 if edged else 0.0}], 3)
		if not z.dismembered.has("HEAD"):
			z._dismember_zone("HEAD", hpos, dir)
		res["killed"] = bool(r2.get("killed", false)) or z.dead
		if not edged:
			res["events"] = (res.get("events", []) as Array) + [["SKULL CRUSH", 50]]
	_melee_any_hit = true
	emit_signal("hit_confirmed", true, z.dead)
	for ev in res.get("events", []):
		emit_signal("score_event", str(ev[0]), int(ev[1]))
	emit_signal("score_event", "COUNTER", 75)
	_restore_stamina(28.0)
	_add_melee_blood(0.5)
	_close_execution_pulse(1.0)
	_play_on(sfx_hit, _sfx_counter_boom, randf_range(0.96, 1.03), 0.0)
	_play_melee_reaction("flesh" if edged else "skull")
	_melee_hitstop_timer = maxf(_melee_hitstop_timer, 0.10)
	_trigger_hit_slowmo(0.28, 0.09)
	trauma = minf(1.0, trauma + 0.5)
	hit_pitch_kick -= 0.05
	recoil_fov = maxf(recoil_fov, 2.2)


# --- Boot kick, flying dropkick and head stomp ---

func _lunge_forward(dist: float) -> void:
	if camera == null:
		return
	var f := -global_transform.basis.z
	f.y = 0.0
	if f.length_squared() < 0.01:
		return
	_melee_lunge_timer = 0.12
	_melee_lunge_vel = f.normalized() * (dist / 0.12) * 0.45


func _find_stomp_target() -> ZombieAI:
	var f := -global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var best: ZombieAI = null
	var best_d := 2.15
	for z_raw in ZombieAI._all_zombies:
		var z := z_raw as ZombieAI
		if not is_instance_valid(z) or not z.is_inside_tree():
			continue
		if not z.can_receive_stomp():
			continue
		var to := z.global_position - global_position
		if absf(to.y) > 1.4:
			continue
		# Aim at the skull, not the hips: a body lying flat puts its head well away from its origin
		var head_point := z.stomp_point()
		var hp := head_point - global_position
		hp.y = 0.0
		to.y = 0.0
		var d := hp.length()
		if d > best_d or not z.contact_is_clear(global_position + Vector3.UP * 0.62, head_point):
			continue
		var aim := hp
		if aim.length() > 0.35 and f.dot(aim.normalized()) <= 0.50:
			continue
		best_d = d
		best = z
	return best


func _start_kick_pose(kind: String, dur: float) -> void:
	_melee_kick_kind = kind
	_melee_move = "stomp" if kind == "stomp" else "kick"
	_melee_dur = dur
	_melee_win0 = 0.07
	_melee_win1 = 0.15
	_melee_timer = dur
	_melee_hit_done = true
	_melee_prev_u = 1.0
	_melee_swing_hits.clear()
	_melee_hits_left = 0
	_melee_any_hit = false
	_melee_wall_done = true
	fire_cd = maxf(fire_cd, dur)


func _do_head_stomp(z: ZombieAI) -> bool:
	if not is_instance_valid(z) or not z.can_receive_stomp() or not z.contact_is_clear(global_position + Vector3.UP * 0.62, z.stomp_point()):
		return false
	var was_dead := z.dead
	_shove_cd = 0.55
	_start_kick_pose("stomp", 0.42)
	_melee_swing_hits[z] = true
	var res: Dictionary = z.apply_head_stomp(self)
	var killed := bool(res.get("killed", false)) or z.dead
	_melee_any_hit = true
	if not was_dead:
		emit_signal("hit_confirmed", true, killed)
	_stomp_drop = 1.0
	trauma = minf(1.0, trauma + 0.45)
	hit_pitch_kick -= 0.07
	hit_roll_kick += randf_range(-0.03, 0.03)
	recoil_fov = minf(recoil_fov, -1.6)
	_land_dip = maxf(_land_dip, 0.06)
	_play_on(sfx_hit, _sfx_kick_thud, randf_range(0.74, 0.82), 1.0)
	_play_melee_reaction("skull")
	_melee_hitstop_timer = maxf(_melee_hitstop_timer, 0.105)
	_trigger_hit_slowmo(0.26, 0.09)
	if not was_dead:
		_restore_stamina(28.0)
		_close_execution_pulse(1.0)
		emit_signal("score_event", "HEAD STOMP", 75)
	return true


func _do_dropkick() -> bool:
	_shove_cd = 0.9
	_start_kick_pose("dropkick", 0.48)
	_spend_stamina(_melee_stamina_cost("dropkick"))
	var f := -global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	# Launch straight into the velocity: air control is low, so the burst carries the body through the kick
	velocity.x += f.x * 8.5
	velocity.z += f.z * 8.5
	_kick_tilt = 1.6
	var hits := 0
	for z_raw in ZombieAI._all_zombies:
		var z := z_raw as ZombieAI
		if not is_instance_valid(z) or z.dead or not z.is_inside_tree():
			continue
		var to := z.global_position - global_position
		if absf(to.y) > 2.2:
			continue
		to.y = 0.0
		var d := to.length()
		if d > 2.5:
			continue
		var dir := to / d if d > 0.05 else f
		if d > 0.8 and f.dot(dir) < 0.25:
			continue
		var chest := z.global_position + Vector3.UP * 1.10
		if not z.contact_is_clear(global_position + Vector3.UP * 0.78, chest):
			continue
		var push := (dir * 0.55 + f * 0.45).normalized()
		var opts := {"class": "blunt", "poise": 200.0, "kb": push * 12.5, "sever": 0.0, "heavy": false, "knockdown": true, "shove": true}
		z.apply_melee({"zone": "CHEST", "pos": chest, "dir": push, "dmg": 22.0, "dist": d}, opts)
		_melee_swing_hits[z] = true
		hits += 1
	if sfx_misc and (_sfx_shove or _sfx_melee_swing):
		_play_on(sfx_misc, _sfx_shove if _sfx_shove else _sfx_melee_swing, 0.86, -3.0)
	if hits > 0:
		_melee_any_hit = true
		_play_on(sfx_hit, _sfx_kick_thud, randf_range(0.80, 0.88), 2.0)
		_play_melee_aux(_sfx_bone_crack, randf_range(0.9, 1.0), -6.0)
		_melee_hitstop_timer = maxf(_melee_hitstop_timer, 0.085)
		_trigger_hit_slowmo(0.30, 0.08)
		trauma = minf(1.0, trauma + 0.38)
		# Two boots into a chest: a hard forward pitch punch, a lateral roll and a quick lens squeeze
		hit_pitch_kick -= 0.05
		hit_roll_kick += randf_range(-0.04, 0.04)
		recoil_fov = minf(recoil_fov, -2.2)
		_cam_spring_vel += Vector3(0.0, -0.20, -0.35)
		emit_signal("score_event", "DROPKICK", 50)
	if perks.has("blastshield"):
		_blastshield_shockwave(global_position + f * 1.1, 0.8)
	return true


## Blast Shield shockwave (dropkick impact / high-fall landing): knocks down and shoves everything around `center`.
func _blastshield_shockwave(center: Vector3, power: float) -> void:
	var R := 3.4 * clampf(power, 0.5, 1.4)
	var n_hit := 0
	for z_raw in ZombieAI._all_zombies.duplicate():
		var z := z_raw as ZombieAI
		if z == null or not is_instance_valid(z) or z.dead or not z.is_inside_tree():
			continue
		var to := z.global_position - center
		if absf(to.y) > 2.0:
			continue
		to.y = 0.0
		var d := to.length()
		if d > R or not z.contact_is_clear(global_position + Vector3.UP * 0.78, z.global_position + Vector3.UP):
			continue
		var flat := to / d if d > 0.05 else Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)).normalized()
		var k := 1.0 - d / R
		var opts := {"class": "blunt", "poise": 140.0 + 120.0 * k, "kb": flat * lerpf(4.0, 10.5, k) * power, "sever": 0.0, "heavy": false, "knockdown": k > 0.35, "shove": true}
		z.apply_melee({"zone": "CHEST", "pos": z.global_position + Vector3(0.0, 1.0, 0.0), "dir": flat, "dmg": lerpf(10.0, 38.0, k) * power, "dist": d}, opts)
		n_hit += 1
	trauma = minf(1.0, trauma + 0.30 * power)
	recoil_fov = maxf(recoil_fov, 2.0)
	_spawn_flash(center + Vector3(0.0, 0.3, 0.0), Color(1.0, 0.72, 0.42), 3.5 * power, 0.14, 5.0)
	if _sfx_frag_explode:
		_play_world_oneshot(_sfx_frag_explode, center, -9.0, 1.55, 6.0, 40.0)
	if _last_step_surface == "snow":
		_spawn_snow_kick(center, Vector3.ZERO, 2.2)
	if n_hit > 0:
		emit_signal("score_event", "SHOCKWAVE", 25 * n_hit)


# --- Combat readout for the HUD ---

func get_melee_target_info() -> Dictionary:
	var info := {"in_range": false, "zone": "", "zombie": null, "can_stomp": false, "can_counter": false, "weapon_stuck": not _thrown.is_empty()}
	if camera == null or dead or current_weapon != 3:
		return info
	var m: Dictionary = _melee_profile()
	var zh := ZombieAI.raycast_all_zombies(camera.global_position, -camera.global_transform.basis.z, float(m.get("reach", 2.2)))
	if not zh.is_empty() and is_instance_valid(zh["zombie"]) and not (zh["zombie"] as ZombieAI).dead:
		info["in_range"] = true
		info["zone"] = str(zh["zone"])
		info["zombie"] = zh["zombie"]
	info["can_stomp"] = _find_stomp_target() != null
	info["can_counter"] = _melee_counter_window > 0.0 and _melee_counter_target != null and is_instance_valid(_melee_counter_target) and not _melee_counter_target.dead
	return info


# --- Blood-coated weapon ---

func _rel_xf(n: Node3D, ancestor: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != ancestor:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf


func _compute_melee_tip_info(mid: String) -> Dictionary:
	# Weapon length axis in the melee root's space: the grip sits at the origin, the striking end is the far end
	if _melee_tip_info.has(mid):
		return _melee_tip_info[mid]
	var root_n := _melee_nodes.get(mid) as Node3D
	var info := {"dir": Vector3.UP, "tip": Vector3.UP * 0.3, "center": Vector3.UP * 0.15, "len": 0.3, "tmin": 0.0, "tmax": 0.3}
	if root_n == null or not is_instance_valid(root_n):
		return info
	var have := false
	var box := AABB()
	for mn in root_n.find_children("*", "MeshInstance3D", true, false):
		var mi := mn as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf := _rel_xf(mi, root_n)
		var bb := xf * mi.mesh.get_aabb()
		box = bb if not have else box.merge(bb)
		have = true
	if not have:
		return info
	var sz := box.size
	var axis := Vector3.RIGHT if (sz.x >= sz.y and sz.x >= sz.z) else (Vector3.UP if sz.y >= sz.z else Vector3.BACK)
	var lo := box.position.dot(axis)
	var hi := (box.position + sz).dot(axis)
	var dir := axis if absf(hi) >= absf(lo) else -axis
	var c := box.get_center()
	var tmin := minf(lo, hi) if dir == axis else -maxf(lo, hi)
	var tmax := maxf(lo, hi) if dir == axis else -minf(lo, hi)
	var length := tmax - tmin
	info = {"dir": dir, "center": c, "tip": c + dir * (tmax - c.dot(dir)), "len": length, "tmin": tmin, "tmax": tmax}
	if MELEE_BIT_EDGE.has(mid):
		# The middle of the cutting edge: vertices within 6 mm of the furthest point along the edge side
		var e_dir := Vector3.ZERO
		var pts: Array[Vector3] = []
		for mn in root_n.find_children("*", "MeshInstance3D", true, false):
			var mi := mn as MeshInstance3D
			if mi.mesh == null:
				continue
			var xf := _rel_xf(mi, root_n)
			if e_dir == Vector3.ZERO:
				e_dir = (xf.basis * (MELEE_BIT_EDGE[mid] as Vector3)).normalized()
			for s in mi.mesh.get_surface_count():
				for v: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
					pts.append(xf * v)
		var far := -INF
		for p in pts:
			far = maxf(far, p.dot(e_dir))
		var acc := Vector3.ZERO
		var cnt := 0
		for p in pts:
			if p.dot(e_dir) > far - 0.006:
				acc += p
				cnt += 1
		if cnt > 0:
			info["bit_dir"] = (e_dir - dir * e_dir.dot(dir)).normalized()
			info["bit"] = acc / float(cnt)
	_melee_tip_info[mid] = info
	return info


func _ensure_blood_shader() -> void:
	if _blood_coat_shader != null:
		return
	_blood_coat_shader = Shader.new()
	_blood_coat_shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;
uniform float coverage = 0.0;
uniform vec3 axis_model = vec3(0.0, 1.0, 0.0);
uniform float axis_offset = 0.0;
uniform float t_min = 0.0;
uniform float t_max = 1.0;
uniform float head_start = 0.5;
uniform float noise_freq = 30.0;
uniform float seed = 0.0;
varying vec3 mpos;
float h3(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float vnoise(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() { mpos = VERTEX; }
void fragment() {
	float t = clamp((dot(mpos, axis_model) + axis_offset - t_min) / max(t_max - t_min, 1e-4), 0.0, 1.0);
	vec3 q = mpos * noise_freq + vec3(seed);
	float n = vnoise(q) * 0.55 + vnoise(q * 2.7 + 7.1) * 0.30 + vnoise(q * 7.3 + 3.3) * 0.15;
	float c = clamp(coverage, 0.0, 1.0);
	// The coat creeps from the striking end toward the grip as it builds up, with a ragged front
	float front = mix(1.02, head_start, c);
	float zone = smoothstep(front - 0.05, front + 0.12, t + (n - 0.5) * 0.34);
	// Splatter and smears that thicken with coverage but always leave bare steel showing through
	float splat = smoothstep(0.63 - 0.12 * c, 0.71 - 0.12 * c, n);
	// Runs streaking back along the length of the weapon
	float along = dot(mpos, axis_model) * noise_freq;
	float streak = smoothstep(0.62, 0.86, vnoise(vec3(q.x * 3.1, along * 0.35, q.z * 3.1))) * smoothstep(0.2, 0.9, c);
	float film = 0.20 * c * smoothstep(0.35, 0.65, vnoise(q * 0.6 + 21.0));
	float wet = vnoise(q * 1.7 + 11.0);
	float dried = smoothstep(0.55, 0.95, n) * 0.6;
	// Thin smears stay translucent so the steel reads through them; thick clots go opaque and dark
	float a = zone * max(max(splat * mix(0.62, 0.90, n), streak * 0.58), film) * smoothstep(0.02, 0.18, c);
	ALBEDO = mix(mix(vec3(0.055, 0.003, 0.002), vec3(0.11, 0.007, 0.005), wet), vec3(0.032, 0.006, 0.004), dried);
	ROUGHNESS = mix(0.06, 0.42, dried + (1.0 - wet) * 0.25);
	METALLIC = 0.0;
	SPECULAR = 0.62;
	ALPHA = clamp(a, 0.0, 0.92);
}
"""


func _build_melee_blood_overlays() -> void:
	# A wet crimson coat laid over the weapon's own PBR materials (weapon meshes only: arms live outside these roots)
	_melee_blood_mats.clear()
	_blood_mats_by_id.clear()
	_melee_blood_seq = 0
	for mid in _melee_nodes.keys():
		_build_melee_blood_overlay_for(str(mid))


func _build_melee_blood_overlay_for(mid: String) -> void:
	if DisplayServer.get_name() == "headless":
		return # nothing is drawn headless, and the dummy renderer cannot hold shader materials
	if _blood_mats_by_id.has(mid):
		return
	var root_n := _melee_nodes.get(mid) as Node3D
	if root_n == null or not is_instance_valid(root_n):
		return
	_ensure_blood_shader()
	var info := _compute_melee_tip_info(mid)
	var d: Vector3 = info["dir"]
	var length := maxf(float(info["len"]), 0.01)
	var group: Array = []
	_blood_mats_by_id[mid] = group
	for mn in root_n.find_children("*", "MeshInstance3D", true, false):
		var mi := mn as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf := _rel_xf(mi, root_n)
		var axis_m := xf.basis.transposed() * d
		var mat := ShaderMaterial.new()
		mat.shader = _blood_coat_shader
		mat.set_shader_parameter("axis_model", axis_m)
		mat.set_shader_parameter("axis_offset", d.dot(xf.origin))
		mat.set_shader_parameter("t_min", float(info["tmin"]))
		mat.set_shader_parameter("t_max", float(info["tmax"]))
		mat.set_shader_parameter("head_start", float(MELEE_HEAD_START.get(mid, 0.5)))
		mat.set_shader_parameter("noise_freq", 14.0 * maxf(axis_m.length(), 0.001) / length)
		mat.set_shader_parameter("seed", float(_melee_blood_seq) * 3.7)
		mat.set_shader_parameter("coverage", 0.0)
		mi.material_overlay = mat
		_melee_blood_mats.append(mat)
		group.append(mat)
		_melee_blood_seq += 1


func _update_melee_blood(delta: float) -> void:
	# Each weapon carries its own coat, drying off over ~22 s
	for id in _blood_by_id.keys():
		var b := float(_blood_by_id[id])
		if b > 0.0 and delta > 0.0:
			b = maxf(0.0, b - delta / 22.0)
			_blood_by_id[id] = b
		var cov := 0.0 if b <= 0.001 else clampf(0.18 + b * 0.82, 0.0, 1.0)
		for mat in _blood_mats_by_id.get(id, []):
			(mat as ShaderMaterial).set_shader_parameter("coverage", cov)
	_melee_blood = float(_blood_by_id.get(equipped_melee_id, 0.0))


func set_melee_blood(amount: float, mid: String = "") -> void:
	if mid == "*":
		for id in MELEE_CATALOG.keys():
			_blood_by_id[id] = clampf(amount, 0.0, 1.0)
	else:
		var id := mid if mid != "" else equipped_melee_id
		if id != "":
			_blood_by_id[id] = clampf(amount, 0.0, 1.0)
	_update_melee_blood(0.0)


# --- Melee weapon throw, impale and retrieval ---

func _make_world_melee_clone(mid: String) -> Node3D:
	var src := ensure_melee_node(mid)
	if src == null or not is_instance_valid(src):
		return null
	var info := _compute_melee_tip_info(mid)
	var pivot := Node3D.new()
	pivot.name = "ThrownMelee_%s" % mid
	var scaler := Node3D.new()
	scaler.name = "Scaler"
	pivot.add_child(scaler)
	var clone := src.duplicate() as Node3D
	clone.transform = Transform3D.IDENTITY
	clone.visible = true
	scaler.add_child(clone)
	var s := float(MELEE_THROW_LEN.get(mid, 0.7)) / maxf(float(info["len"]), 0.01)
	scaler.scale = Vector3.ONE * s
	scaler.position = -(info["center"] as Vector3) * s
	for gn in clone.find_children("*", "GeometryInstance3D", true, false):
		var gi := gn as GeometryInstance3D
		gi.layers = 1
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	pivot.set_meta(&"tip_local", ((info["tip"] as Vector3) - (info["center"] as Vector3)) * s)
	pivot.set_meta(&"tip_dir", info["dir"])
	if info.has("bit"):
		pivot.set_meta(&"bit_local", ((info["bit"] as Vector3) - (info["center"] as Vector3)) * s)
		pivot.set_meta(&"bit_dir", info["bit_dir"])
	var snd := AudioStreamPlayer3D.new()
	snd.name = "Snd"
	snd.unit_size = 6.0
	snd.max_db = 3.0
	pivot.add_child(snd)
	return pivot


func _thrown_node() -> Node3D:
	# The thrown weapon's world node, or null once it is gone (freed along with a body it was buried in)
	var nv = _thrown.get("node")
	if nv == null or not is_instance_valid(nv):
		return null
	return nv as Node3D


func _thrown_align(tip_dir_world: Vector3) -> Basis:
	var tn := _thrown_node()
	var d0: Vector3 = tn.get_meta(&"tip_dir", Vector3.UP) if tn else Vector3.UP
	var v := tip_dir_world.normalized()
	if d0.dot(v) < -0.9999:
		return Basis(Vector3.RIGHT if absf(d0.x) < 0.9 else Vector3.UP, PI)
	return Basis(Quaternion(d0.normalized(), v))


func _thrown_bite_xf(v: Vector3, back: Vector3, at: Vector3, bury: float) -> Variant:
	# Edge-first placement for weapons that chop in (the axe bit): the edge drives in along v, the handle hangs down
	# and swings back out toward the thrower. Returns null for weapons that go in point-first.
	var tn := _thrown_node()
	if tn == null or not tn.has_meta(&"bit_local"):
		return null
	var e_l: Vector3 = tn.get_meta(&"bit_dir")
	var h_l: Vector3 = -(tn.get_meta(&"tip_dir", Vector3.UP) as Vector3)
	e_l = e_l.normalized()
	h_l = (h_l - e_l * h_l.dot(e_l)).normalized()
	var e0 := v.normalized()
	var h0 := Vector3.DOWN - e0 * Vector3.DOWN.dot(e0)
	if h0.length_squared() < 0.04:
		# Chopping straight down into a floor: the handle lies back toward the thrower instead
		h0 = back - e0 * back.dot(e0)
		if h0.length_squared() < 0.0001:
			h0 = Vector3.FORWARD - e0 * Vector3.FORWARD.dot(e0)
	h0 = h0.normalized()
	# Swing the handle ~35 deg out of the body toward the thrower; the bit tips down into the cut to match
	var a := 0.61
	var e_w := (e0 * cos(a) + h0 * sin(a)).normalized()
	var h_w := (h0 * cos(a) - e0 * sin(a)).normalized()
	var lb := Basis(e_l, h_l, e_l.cross(h_l))
	var wb := Basis(e_w, h_w, e_w.cross(h_w))
	var b := (wb * lb.inverse()).orthonormalized()
	var bit_local: Vector3 = tn.get_meta(&"bit_local")
	return Transform3D(b, at + e_w * bury - b * bit_local)


func _thrown_play(st: AudioStream, pitch := 1.0, vol := 0.0) -> void:
	var node := _thrown_node()
	if node == null or st == null:
		return
	var snd := node.get_node_or_null("Snd") as AudioStreamPlayer3D
	if snd:
		snd.stream = st
		snd.pitch_scale = pitch
		snd.volume_db = vol
		snd.play()


func trigger_melee_throw() -> bool:
	if dead or current_weapon != 3 or equipped_melee_id == "" or not _thrown.is_empty() or _melee_timer > 0.08 or camera == null or grabbed_by != null:
		return false
	var mid := equipped_melee_id
	var node := _make_world_melee_clone(mid)
	if node == null:
		return false
	stop_melee_block()
	_melee_charging = false
	_melee_charge = 0.0
	_lmb_pending = false
	_spend_stamina(_melee_stamina_cost("throw"))
	var cb := _projectile_basis()
	var fwd := -cb.z
	# Real bodycam: the lens sits on the chest, but the weapon leaves the hand above the shoulder (eye line)
	var eye := camera.global_position + Vector3.UP * _rb_shoulder_lift()
	var start := eye + fwd * 0.55 + cb.x * 0.14 - cb.y * 0.06
	var aim_pt := eye + fwd * 40.0
	var space := get_world_3d().direct_space_state
	if space:
		var q := PhysicsRayQueryParameters3D.create(eye, aim_pt, 1)
		q.exclude = [get_rid()]
		var h := space.intersect_ray(q)
		if not h.is_empty():
			aim_pt = h["position"]
	var dir := (aim_pt - start).normalized()
	_fx_parent().add_child(node)
	node.global_position = start
	_thrown = {"id": mid, "node": node, "state": "flight", "vel": dir * 22.0 + Vector3.UP * 0.9, "dir0": dir, "spin": 0.0,
		"axis": cb.x.normalized(), "age": 0.0, "zombie": null, "attach": null}
	node.global_basis = _thrown_align(dir)
	_thrown_play(_sfx_throw_whoosh, lerpf(1.15, 0.85, _melee_weight_t()), 0.0)
	_play_on(sfx_misc, _sfx_melee_swing, 0.82, -4.0)
	trauma = minf(1.0, trauma + 0.10)
	recoil_roll -= 0.06
	hit_pitch_kick -= 0.02
	fire_cd = maxf(fire_cd, 0.25)
	# Fall back to another owned melee weapon, or to the first firearm (gun bash) until the throw is retrieved
	var backup := ""
	for o: String in owned_melee:
		if o != mid:
			backup = o
			break
	if backup != "":
		_thrown_fell_to_gun = false
		select_melee_weapon(backup)
	else:
		_thrown_fell_to_gun = true
		equipped_melee_id = ""
		_sync_unlocked_from_loadout()
		if not firearm_slots.is_empty():
			_equip_weapon(firearm_slots[0], false)
	return true


func _update_thrown_melee(delta: float) -> void:
	if _thrown.is_empty():
		return
	var node := _thrown_node()
	if node == null or not node.is_inside_tree():
		# The body it was buried in was cleaned up: the weapon goes straight back to the inventory
		_return_thrown_weapon(false)
		return
	var st := str(_thrown["state"])
	_thrown["age"] = float(_thrown["age"]) + delta
	if st == "flight" or st == "drop":
		var vel: Vector3 = _thrown["vel"]
		vel.y -= 13.5 * delta
		var p0 := node.global_position
		var p1 := p0 + vel * delta
		var seg := p1 - p0
		var seg_len := seg.length()
		var dir := seg / maxf(seg_len, 0.0001)
		var space := get_world_3d().direct_space_state
		var wh := {}
		if space and seg_len > 0.0001:
			var q := PhysicsRayQueryParameters3D.create(p0, p1 + dir * 0.06, 1)
			q.exclude = [get_rid()]
			wh = space.intersect_ray(q)
		var max_d := p0.distance_to(wh["position"]) if not wh.is_empty() else seg_len + 0.06
		var zh := {}
		if st == "flight":
			zh = ZombieAI.raycast_all_zombies(p0, dir, max_d + 0.12)
		_thrown["vel"] = vel
		if not zh.is_empty():
			_thrown_hit_zombie(zh, dir)
			return
		if not wh.is_empty():
			_thrown_hit_world(wh, dir)
			return
		node.global_position = p1
		var spin := float(_thrown["spin"]) + delta * (15.0 if st == "flight" else 6.0)
		_thrown["spin"] = spin
		node.global_basis = Basis(_thrown["axis"] as Vector3, -spin) * _thrown_align(_thrown["dir0"] as Vector3)
		if float(_thrown["age"]) > 5.0 or node.global_position.y < -30.0:
			_return_thrown_weapon(false)
			return
	elif st == "stuck_zombie":
		var zv = _thrown.get("zombie")
		if zv == null or not is_instance_valid(zv):
			_return_thrown_weapon(false)
			return
		# The limb holding it was severed (its bone collapses to zero scale): the weapon falls out
		var zs := zv as ZombieAI
		var hb := int(_thrown.get("bone", -1))
		if zs.skeleton and hb >= 0 and zs.skeleton.get_bone_global_pose(hb).basis.get_scale().x < 0.5:
			var gxf := node.global_transform
			node.get_parent().remove_child(node)
			_fx_parent().add_child(node)
			node.global_transform = Transform3D(gxf.basis.orthonormalized(), gxf.origin)
			var bav = _thrown.get("attach")
			if bav != null and is_instance_valid(bav):
				(bav as Node).queue_free()
			_thrown["attach"] = null
			_thrown["zombie"] = null
			_thrown["state"] = "drop"
			_thrown["vel"] = Vector3(0.0, 0.5, 0.0)
			_thrown["dir0"] = gxf.basis * (node.get_meta(&"tip_dir", Vector3.UP) as Vector3)
			_thrown["axis"] = Vector3.RIGHT
			_thrown["spin"] = 0.0
			return
	# Walking over it picks it back up
	if st != "flight" and float(_thrown["age"]) > 0.35:
		if global_position.distance_to(node.global_position) < 1.55 or (Vector2(global_position.x - node.global_position.x, global_position.z - node.global_position.z).length() < 1.1 and absf(global_position.y - node.global_position.y) < 2.0):
			try_retrieve_thrown(true)


func _thrown_hit_zombie(zh: Dictionary, dir: Vector3) -> void:
	var z := zh["zombie"] as ZombieAI
	var zone := str(zh["zone"])
	var hp: Vector3 = zh["pos"]
	var mid := str(_thrown["id"])
	var m: Dictionary = MELEE_CATALOG.get(mid, MELEE_CATALOG["knife"])
	var cls := str(m.get("class", "blade"))
	var edged := cls == "blade" or cls == "axe"
	var was_alive := not z.dead
	var flat := Vector3(dir.x, 0.0, dir.z).normalized()
	var opts := {
		"class": cls, "poise": 140.0, "kb": flat * 5.5, "sever": float(m.get("sever", 0.0)) * 1.6 + (0.4 if edged else 0.0),
		"heavy": true, "knockdown": not edged, "armor_pierce": float(m.get("armor_pierce", 1.0)), "armor_break": bool(m.get("armor_break", false)),
		"bleed_dps": float(m.get("bleed_dps", 0.0)), "bleed_dur": float(m.get("bleed_dur", 0.0)), "shove": false,
	}
	var dmg := float(m["damage"]) * 2.3 * (1.25 if perks.has("adrenal") else 1.0)
	var res: Dictionary = z.apply_melee({"zone": zone, "pos": hp, "dir": dir, "dmg": dmg, "dist": global_position.distance_to(hp)}, opts)
	if was_alive:
		emit_signal("hit_confirmed", bool(res.get("headshot", false)), z.dead)
		for ev in res.get("events", []):
			emit_signal("score_event", str(ev[0]), int(ev[1]))
		if z.dead:
			emit_signal("score_event", "IMPALE", 40)
	_add_melee_blood(0.25, mid)
	_thrown_play(_sfx_flesh_tear if edged else _sfx_bone_crack, randf_range(0.94, 1.04), 2.0)
	_play_melee_aux(_sfx_melee_cleave if edged else _sfx_melee_blunt, randf_range(0.9, 1.0), -6.0)
	if mid == "bat" or mid == "bat_spiked" or z.skeleton == null:
		# Blunt weapons rebound instead of embedding.
		_thrown["state"] = "drop"
		_thrown["vel"] = -dir * 2.2 + Vector3.UP * 2.6
		_thrown["dir0"] = (_thrown["dir0"] as Vector3)
		return
	_embed_in_zombie(z, zone, hp, dir)


func _embed_in_zombie(z: ZombieAI, zone: String, hp: Vector3, dir: Vector3) -> void:
	var node := _thrown_node()
	var b := _embed_bone(z, zone, hp)
	# Damage may already have severed the struck limb. Seat the edge at the cut joint
	# on its surviving parent; the collapsed child cannot carry an attachment.
	if z.skeleton and z.dismembered.has(zone):
		var cut := z._dismember_bone_for_zone(zone)
		if cut >= 0:
			hp = z._bone_world_pos(cut, hp)
			b = z.skeleton.get_bone_parent(cut)
	if node == null or b < 0 or z.skeleton == null:
		return
	var ba := BoneAttachment3D.new()
	ba.name = "ImpaledMelee"
	ba.bone_name = z.skeleton.get_bone_name(b)
	z.skeleton.add_child(ba)
	# Tip first, buried ~13 cm along the flight line, the handle angled slightly up and out of the body
	var v := (dir + Vector3.UP * 0.12).normalized()
	var basis := _thrown_align(v)
	var tip_local: Vector3 = node.get_meta(&"tip_local", Vector3.UP * 0.3)
	var bury := 0.13 if str(_thrown["id"]) != "knife" else 0.07
	var origin := hp + v * bury - basis * tip_local
	var desired := Transform3D(basis, origin)
	# The hitbox shell sits proud of the skin, so the bit drives a little past it to read as chopped into the flesh
	var bite = _thrown_bite_xf(dir, -Vector3(dir.x, 0.0, dir.z).normalized(), hp, 0.15)
	if bite != null:
		desired = bite
	var bone_global := z.skeleton.global_transform * z.skeleton.get_bone_global_pose(b)
	node.get_parent().remove_child(node)
	ba.add_child(node)
	node.transform = bone_global.affine_inverse() * desired
	_thrown["state"] = "stuck_zombie"
	_thrown["zombie"] = z
	_thrown["host"] = z # kept if the weapon later falls out of a severed limb (release_thrown_from_host)
	_thrown["attach"] = ba
	_thrown["bone"] = b
	_thrown["age"] = 0.0


func _embed_bone(z: ZombieAI, zone: String, hp: Vector3) -> int:
	# The bone whose flesh actually surrounds the hit point, so the weapon rides the body instead of drifting off it
	var cands: Array[int] = []
	match zone:
		"HEAD": cands = [z.head_bone, z.neck_bone]
		"ARM_L": cands = [z.l_arm_bone, z.l_forearm_bone]
		"ARM_R": cands = [z.r_arm_bone, z.r_forearm_bone]
		"LEG_L": cands = [z.l_upleg_bone, z.l_leg_bone]
		"LEG_R": cands = [z.r_upleg_bone, z.r_leg_bone]
		_: cands = [z.hips_bone, z.spine_bone, z.spine1_bone, z.spine2_bone]
	var best := -1
	var best_d := INF
	for cb in cands:
		if cb < 0:
			continue
		var d := z._bone_world_pos(cb, z.global_position).distance_to(hp)
		if d < best_d:
			best_d = d
			best = cb
	return best if best >= 0 else z.get_bone_for_zone(zone)


func _thrown_hit_world(wh: Dictionary, dir: Vector3) -> void:
	var node := _thrown_node()
	if node == null:
		return
	var pos: Vector3 = wh["position"]
	var nrm: Vector3 = wh["normal"]
	var mid := str(_thrown["id"])
	var st := str(_thrown["state"])
	if VFXManager.instance:
		VFXManager.instance.spawn_surface_impact(pos, nrm, dir, wh.get("collider"), 0)
	# Destructible props take the first in-flight impact only (later bounces/rest contacts do not re-damage)
	var wcol = wh.get("collider")
	if st == "flight" and wcol != null and is_instance_valid(wcol) and (wcol as Object).has_method("take_prop_damage"):
		wcol.take_prop_damage(90.0, pos, dir, "melee")
	if st == "flight":
		_melee_impact_noise(pos, wcol)
	var blunt := mid == "bat" or mid == "bat_spiked"
	if not blunt:
		# Edges and the crowbar's claw bite into walls, props and floors and stay there
		_thrown_play(_sfx_melee_wall, randf_range(1.05, 1.2), 0.0 if st == "flight" else -4.0)
		var v := (dir - nrm * 0.35).normalized()
		if v.dot(-nrm) < 0.35:
			v = (v - nrm * 0.6).normalized()
		var basis := _thrown_align(v)
		var tip_local: Vector3 = node.get_meta(&"tip_local", Vector3.UP * 0.3)
		node.global_transform = Transform3D(basis, pos + v * 0.05 - basis * tip_local)
		var bite = _thrown_bite_xf(v, -Vector3(dir.x, 0.0, dir.z).normalized(), pos, 0.04)
		if bite != null:
			node.global_transform = bite
		_thrown["state"] = "stuck_world"
		_thrown["age"] = 0.0
		return
	# Bats clatter off walls and come to rest lying on the floor
	_thrown_play(_sfx_melee_wall, randf_range(0.70, 0.80), -3.0)
	var vel: Vector3 = _thrown["vel"]
	if (nrm.y > 0.6 and absf(vel.y) < 3.0) or float(_thrown["age"]) > 2.5:
		var flat_dir := Vector3(dir.x, 0.0, dir.z)
		if flat_dir.length_squared() < 0.01:
			flat_dir = Vector3.FORWARD
		flat_dir = flat_dir.normalized()
		var basis := _thrown_align(flat_dir)
		# Lift by the barrel radius so the bat rests on the floor instead of sinking into it
		node.global_transform = Transform3D(basis, pos + nrm * 0.045)
		_thrown["state"] = "stuck_world"
		_thrown["age"] = 0.0
		return
	_thrown["vel"] = vel.bounce(nrm) * 0.32
	_thrown["state"] = "drop"
	node.global_position = pos + nrm * 0.05


## A living carrier is an interaction target too. Its stagger or crawl can swing the
## embedded handle to the far side while the carrier itself is already within reach.
func _thrown_in_reach(node: Node3D) -> bool:
	if global_position.distance_to(node.global_position) <= 2.6:
		return true
	var host = _thrown.get("zombie")
	return is_instance_valid(host) and not host.dead and global_position.distance_to(host.global_position) <= 2.6


func get_retrieve_prompt() -> String:
	if _thrown.is_empty() or str(_thrown["state"]) == "flight":
		return ""
	var node := _thrown_node()
	if node == null or not _thrown_in_reach(node):
		return ""
	return "[E] RETRIEVE %s" % str(MELEE_CATALOG.get(str(_thrown["id"]), {"name": "WEAPON"})["name"])


func try_retrieve_thrown(auto: bool = false) -> bool:
	if _thrown.is_empty() or str(_thrown["state"]) == "flight" or dead:
		return false
	var node := _thrown_node()
	if node == null:
		_return_thrown_weapon(false)
		return true
	if not auto and not _thrown_in_reach(node):
		return false
	var zv = _thrown.get("zombie")
	var z: ZombieAI = zv as ZombieAI if (zv != null and is_instance_valid(zv)) else null
	var yanked_live := false
	if str(_thrown["state"]) == "stuck_zombie" and z != null:
		if VFXManager.instance:
			VFXManager.instance.spawn_blood_impact(node.global_position, (global_position - node.global_position).normalized(), 1.2, false, true)
		if not z.dead:
			# Tearing the weapon back out of a living body hurts it
			yanked_live = true
			var res := z.apply_shot([{"zone": "CHEST", "pos": node.global_position, "dir": (global_position - node.global_position).normalized(), "dmg": 20.0, "dist": 1.0, "sever": 0.0}], 3)
			z.apply_bleed(3.0, 18.0)
			emit_signal("hit_confirmed", false, bool(res.get("killed", false)))
		_play_melee_aux(_sfx_flesh_tear, randf_range(1.05, 1.15), -3.0)
	_play_on(sfx_misc, _sfx_melee_wall if _sfx_melee_wall else _sfx_melee_swing, randf_range(1.3, 1.45), -6.0)
	_return_thrown_weapon(true)
	if yanked_live:
		trauma = minf(1.0, trauma + 0.1)
	return true


## The body the thrown melee weapon is buried in (or fell out of) is being cleaned up: the weapon comes back to the
## inventory synchronously, from ZombieAI._exit_tree, before the body and its bone attachment are freed (waiting for the
## next physics tick to notice the freed node could miss it). Idempotent: a second call finds _thrown empty.
func release_thrown_from_host(z: Node) -> void:
	if _thrown.is_empty() or str(_thrown.get("state", "")) == "flight":
		return
	var zv = _thrown.get("zombie")
	var hv = _thrown.get("host")
	if (zv != null and is_instance_valid(zv) and zv == z) or (hv != null and is_instance_valid(hv) and hv == z):
		_return_thrown_weapon(false)


func _return_thrown_weapon(equip: bool) -> void:
	if _thrown.is_empty():
		return
	var mid := str(_thrown["id"])
	var node := _thrown_node()
	var bav = _thrown.get("attach")
	if node:
		node.queue_free()
	if bav != null and is_instance_valid(bav):
		(bav as Node).queue_free()
	_thrown.clear()
	if not owned_melee.has(mid) and not (mid == "bat" and owned_melee.has("bat_spiked")):
		owned_melee.append(mid)
	var fell := _thrown_fell_to_gun
	_thrown_fell_to_gun = false
	if dead:
		return
	if fell or equipped_melee_id == "" or equip:
		select_melee_weapon(mid)
		if fell and equip and current_weapon != 3:
			_equip_weapon(3, false)
	emit_signal("status_message", "RETRIEVED %s" % str(MELEE_CATALOG.get(mid, {"name": "WEAPON"})["name"]))


func has_perk(id: String) -> bool:
	return perks.has(id)


func grant_perk(id: String) -> void:
	if perks.has(id):
		return
	perks[id] = true
	if id == "vitality":
		max_health = 150.0
		health = max_health


func get_perk_tags() -> Array[String]:
	var out: Array[String] = []
	for id: String in PERK_TAGS:
		if perks.has(id):
			out.append(str(PERK_TAGS[id]))
	return out


## Description line for a perk id ("" for unknown ids).
static func get_perk_info(id: String) -> String:
	return str(PERK_DESCRIPTIONS.get(id, ""))


## Cabinet / prompt name for a perk id (falls back to the upper-cased id).
static func get_perk_label(id: String) -> String:
	return str(PERK_LABELS.get(id, id.to_upper()))


## Self-inflicted / environmental blast damage scale (Blast Shield perk).
func get_blast_self_mult() -> float:
	return BLASTSHIELD_SELF_MULT if perks.has("blastshield") else 1.0


## Explosive self-damage entry point (frag, molotov, explosive bolts, RPG, bloaters): Blast Shield soaks 65%.
## `source` names a self-inflicted blast on the debrief screen (it must never read KILLED BY THE INFECTED).
func take_blast_damage(amount: float, from_pos: Vector3 = Vector3.ZERO, source: String = "") -> void:
	if source != "" and not dead and damage_invuln <= 0.0 and not god_mode:
		last_hit_by = source
	take_damage(amount * get_blast_self_mult(), from_pos)


func apply_external_impulse(imp: Vector3) -> void:
	_ext_vel = (_ext_vel + Vector3(imp.x, 0.0, imp.z)).limit_length(11.0)
	if imp.y > 0.5 and is_on_floor():
		velocity.y = minf(imp.y, 4.5)
		floor_snap_length = 0.0


func apply_slow(mult: float, dur: float) -> void:
	var m := clampf(mult, 0.2, 1.0)
	slow_mult = minf(slow_mult, m) if slow_timer > 0.0 else m
	slow_timer = maxf(slow_timer, dur)


func begin_grab(z: Node3D) -> bool:
	if dead or god_mode or grabbed_by != null or grab_immunity > 0.0:
		return false
	grabbed_by = z
	grab_struggle = 0.0
	_melee_charging = false
	if _bow_drawing:
		cancel_bow_draw(true)
	trauma = minf(1.0, trauma + 0.35)
	return true


func end_grab(broke_free: bool) -> void:
	if grabbed_by == null:
		return
	var z := grabbed_by
	grabbed_by = null
	grab_struggle = 0.0
	grab_immunity = 4.0
	if broke_free and is_instance_valid(z) and z.has_method("on_grab_broken"):
		z.on_grab_broken(-global_transform.basis.z)


func struggle_against_grab() -> void:
	if grabbed_by == null:
		return
	grab_struggle += 0.26
	trauma = minf(1.0, trauma + 0.10)
	hit_roll_kick += randf_range(-0.05, 0.05)
	if sfx_misc and (_sfx_shove or _sfx_melee_swing):
		sfx_misc.stream = _sfx_shove if _sfx_shove else _sfx_melee_swing
		sfx_misc.pitch_scale = randf_range(1.1, 1.3)
		sfx_misc.play()
	if grab_struggle >= 1.0:
		end_grab(true)


func _update_grab(delta: float) -> void:
	if grabbed_by == null:
		return
	if not is_instance_valid(grabbed_by) or bool(grabbed_by.get("dead")) or global_position.distance_to(grabbed_by.global_position) > 2.6:
		end_grab(false)
		return
	grab_struggle = maxf(0.0, grab_struggle - delta * 0.22)


static var _grenade_scene_cache: Dictionary = {}

func _instantiate_grenade_visual(g_type: String) -> Node3D:
	var glb_map := {
		"frag": "res://assets/models/weapon_grenade_frag.glb",
		"molotov": "res://assets/models/weapon_grenade_molotov.glb",
		"shock": "res://assets/models/weapon_grenade_shock.glb",
	}
	var glb_path := str(glb_map.get(g_type, glb_map["frag"]))
	var holder := Node3D.new()
	holder.name = "Grenade_%s" % g_type
	var inst: Node3D = null
	if ResourceLoader.exists(glb_path):
		if not _grenade_scene_cache.has(glb_path):
			_grenade_scene_cache[glb_path] = load(glb_path)
		var pk := _grenade_scene_cache[glb_path] as PackedScene
		if pk:
			inst = pk.instantiate() as Node3D
			if inst:
				for mn in inst.find_children("*", "MeshInstance3D", true, false):
					var mi := mn as MeshInstance3D
					mi.layers = 1
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				holder.add_child(inst)
	var bb := _grenade_local_aabb(g_type, inst)
	if g_type == "molotov" or g_type == "shock":
		var glow := OmniLight3D.new()
		glow.name = "Glow"
		glow.position = Vector3(0.0, 0.14 if g_type == "molotov" else 0.06, 0.0)
		glow.light_color = Color(1.0, 0.48, 0.10) if g_type == "molotov" else Color(0.22, 0.82, 1.0)
		glow.light_energy = 1.4
		glow.omni_range = 2.4
		glow.shadow_enabled = false
		glow.light_cull_mask = 0xFFFFD
		glow.light_volumetric_fog_energy = 0.0
		holder.add_child(glow)
	if g_type == "molotov":
		# The rag lit in the hand keeps blazing in flight: two layered flipbook flames on the rag tip
		_ensure_fire_fx_assets()
		if _fire_shader != null:
			for layer in range(2):
				var fm := ShaderMaterial.new()
				fm.shader = _fire_shader
				if _fire_plume_tex:
					fm.set_shader_parameter("fire_tex", _fire_plume_tex)
					fm.set_shader_parameter("has_fire_tex", 1.0)
					fm.set_shader_parameter("flip_x", -1.0 if layer == 1 else 1.0)
				fm.set_shader_parameter("atlas_fps", 22.0 if layer == 0 else 27.0)
				fm.set_shader_parameter("blue_core", 0.10)
				fm.set_shader_parameter("flame_speed", 4.4 if layer == 0 else 5.6)
				fm.set_shader_parameter("phase_seed", randf_range(0.0, 40.0))
				fm.set_shader_parameter("intensity", 1.5 if layer == 0 else 1.15)
				fm.set_shader_parameter("smoke_mix", 0.15 if layer == 0 else 0.05)
				fm.set_shader_parameter("fade_alpha", 1.0)
				fm.set_shader_parameter("billboard_y", 1.0)
				fm.set_shader_parameter("jet_mode", 1.0)
				var fq := QuadMesh.new()
				fq.size = Vector2(0.10, 0.16) if layer == 0 else Vector2(0.075, 0.12)
				fq.center_offset = Vector3(0.0, 0.05, 0.0)
				var fl := MeshInstance3D.new()
				fl.name = "RagFlame" if layer == 0 else "RagFlameCross"
				fl.mesh = fq
				fl.material_override = fm
				fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				fl.position = GRENADE_RAG_TIP + (Vector3.ZERO if layer == 0 else Vector3(0.004, 0.008, 0.003))
				fl.rotation.y = PI * 0.5 * float(layer)
				holder.add_child(fl)
	elif g_type == "frag":
		# Faint striker / fuze-train ember glowing at the fuze head once the spoon has flown
		_ensure_fire_fx_assets()
		if _ember_mesh:
			var sp := MeshInstance3D.new()
			sp.name = "FuzeEmber"
			sp.mesh = _ember_mesh
			sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sp.position = Vector3(0.0, bb.end.y if bb.size.y > 0.01 else 0.06, 0.0)
			sp.scale = Vector3.ONE * 0.6
			holder.add_child(sp)
	elif g_type == "shock" and inst != null:
		# Live capacitor band strobing on the real canister mesh in flight
		var bm := ShaderMaterial.new()
		bm.shader = _get_shock_band_shader()
		bm.set_shader_parameter("band_h", GRENADE_SHOCK_BAND_H)
		bm.set_shader_parameter("glow", 1.0)
		for mn in inst.find_children("*", "MeshInstance3D", true, false):
			(mn as MeshInstance3D).material_overlay = bm
		holder.set_meta(&"band_mat", bm)
	return holder


## Bounding box of a grenade GLB in its own space (cached per type; computed from the first instance seen).
func _grenade_local_aabb(g_type: String, inst: Node3D) -> AABB:
	if _grenade_aabb_cache.has(g_type):
		return _grenade_aabb_cache[g_type]
	if inst == null:
		return AABB()
	var out := AABB()
	var first := true
	for mn in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := mn as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n != null and n != inst:
			if n is Node3D:
				xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var box := xf * mi.mesh.get_aabb()
		out = box if first else out.merge(box)
		first = false
	if not first:
		_grenade_aabb_cache[g_type] = out
	return out


static func _get_shock_band_shader() -> Shader:
	if _shock_band_shader == null:
		_shock_band_shader = Shader.new()
		_shock_band_shader.code = _SHOCK_BAND_SHADER_CODE
	return _shock_band_shader


## Instant throw: the projectile is in `_grenades` when this returns (scripted tests and AI-free callers rely on it).
## Pass `animated = true` (or call start_grenade_throw()) for the authored first-person throw used by KEY_G.
func throw_grenade(animated: bool = false) -> bool:
	if animated:
		return start_grenade_throw()
	if dead or _grenade_cd > 0.0 or _melee_timer > 0.0 or is_reloading or is_grenade_throwing():
		return false
	var g_type := _pick_grenade_type()
	if g_type == "":
		emit_signal("status_message", "NO GRENADES LEFT")
		return false
	_burst_remaining = 0
	_burst_timer = 0.0
	if _bow_drawing:
		cancel_bow_draw(true)
	return _release_grenade_projectile(g_type, false)


func is_grenade_throwing() -> bool:
	return _grenade_throw_timer >= 0.0


## Equipped type, or the first type with stock left (switches the selection); "" when every pouch is empty.
func _pick_grenade_type() -> String:
	if int(grenade_counts.get(equipped_grenade, 0)) > 0:
		return equipped_grenade
	for cand: String in GRENADE_ORDER:
		if int(grenade_counts.get(cand, 0)) > 0:
			equipped_grenade = cand
			return cand
	return ""


## The release socket is camera-relative so visual hand sway cannot move the landing marker.
func _grenade_launch_state(g_type: String) -> Dictionary:
	var b := camera.global_basis.orthonormalized()
	var origin := camera.global_position + b * Vector3(0.14, -0.08, -0.45)
	var q := PhysicsRayQueryParameters3D.create(camera.global_position, origin, 1, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		origin = hit.position + hit.normal * 0.08
	var speed := GRENADE_THROW_SPEED_MOLOTOV if g_type == "molotov" else GRENADE_THROW_SPEED
	var bb := _grenade_local_aabb(g_type, null)
	var radius := clampf(maxf(bb.size.x, bb.size.z) * 0.5, 0.02, 0.06) if bb.has_volume() else 0.035
	var fuse := 4.0
	if g_type == "frag":
		fuse = maxf(0.0, FRAG_FUSE - _grenade_hold_time)
	elif g_type == "shock":
		fuse = SHOCK_FUSE
	return {"type": g_type, "pos": origin, "vel": -b.z * speed + b.y * 1.1 + Vector3.UP * 1.35 + velocity * 0.35,
		"rest_r": radius, "fuse": fuse, "bounces": 0, "rolling": false, "rest": false, "floor_n": Vector3.UP}


func _release_grenade_projectile(g_type: String, from_hand: bool = true) -> bool:
	var cnt: int = int(grenade_counts.get(g_type, 0))
	if cnt <= 0 or camera == null:
		return false
	grenade_counts[g_type] = cnt - 1
	_grenade_cd = 0.65
	var node := _instantiate_grenade_visual(g_type)
	_fx_parent().add_child(node)
	var launch := _grenade_launch_state(g_type) if _grenade_release_state.is_empty() else _grenade_release_state.duplicate()
	node.global_position = launch.pos
	var vm_model := _grenade_vm_models.get(g_type) as Node3D
	if from_hand and is_instance_valid(vm_model):
		node.global_basis = vm_model.global_basis.orthonormalized()
	var spin := -camera.global_basis.x * randf_range(9.0, 13.5)
	spin += Vector3(randf_range(-1.5, 1.5), randf_range(-2.5, 2.5), randf_range(-1.5, 1.5))
	launch.merge({"node": node, "ang_vel": spin * (0.7 if g_type == "molotov" else 1.0), "age": 0.0,
		"rest_t": 0.0, "fx_t": 0.0, "snd_cd": 0.0, "band_mat": node.get_meta(&"band_mat") if node.has_meta(&"band_mat") else null,
		"glow": node.get_node_or_null("Glow"), "ember": node.get_node_or_null("FuzeEmber"), "flame": node.get_node_or_null("RagFlame")})
	_grenades.append(launch)
	recoil_vel.y += 0.06
	trauma = minf(1.0, trauma + 0.08)
	if not from_hand and sfx_misc and _sfx_melee_swing:
		sfx_misc.stream = _sfx_melee_swing
		sfx_misc.pitch_scale = 1.18
		sfx_misc.play()
	if not from_hand and g_type == "frag" and _sfx_grenade_spoon:
		_play_on(sfx_melee_layer, _sfx_grenade_spoon, randf_range(0.97, 1.05), -3.0)
	return true


## Begin the first-person throw. An interrupted live frag drops with the remaining fuse.
func start_grenade_throw() -> bool:
	if dead or camera == null or is_grenade_throwing() or _grenade_cd > 0.0 or _melee_timer > 0.0 or grabbed_by != null:
		return false
	var g_type := _pick_grenade_type()
	if g_type == "":
		emit_signal("status_message", "NO GRENADES LEFT")
		return false
	_build_grenade_viewmodel_rig()
	if not is_instance_valid(_grenade_vm_root):
		# No viewmodel available (rigs not built yet): fall back to the instant throw
		return throw_grenade(false)
	_burst_remaining = 0
	_burst_timer = 0.0
	if _bow_drawing:
		cancel_bow_draw(true)
	if is_reloading:
		# Throwing interrupts the reload exactly like a melee strike does (nothing is committed)
		is_reloading = false
		reload_cancel_req = false
		_shotgun_fire_on_cancel = false
		_reset_weapon_parts()
	if _melee_blocking:
		stop_melee_block()
	_melee_charging = false
	_melee_charge = 0.0
	_lmb_pending = false
	_melee_tap_buffer = 0.0
	_melee_parry_hold = 0.0
	_fire_buffer_timer = 0.0
	is_ads = false
	_grenade_throw_type = g_type
	_grenade_throw_timer = 0.0
	_grenade_throw_flags = 0
	_grenade_flare = 0.0
	_clear_grenade_aim()
	fire_cd = maxf(fire_cd, GRENADE_THROW_DUR - 0.06)
	for k in _grenade_vm_models.keys():
		var mn := _grenade_vm_models[k] as Node3D
		if is_instance_valid(mn):
			mn.visible = (str(k) == g_type)
	if is_instance_valid(_grenade_vm_flame):
		_grenade_vm_flame.visible = false
	if is_instance_valid(_grenade_vm_light):
		_grenade_vm_light.visible = false
		_grenade_vm_light.light_energy = 0.0
	if _grenade_vm_shock_mat:
		_grenade_vm_shock_mat.set_shader_parameter("glow", 0.0)
	if is_instance_valid(_grenade_vm_arm_l):
		_grenade_vm_arm_l.visible = false
	return true


func _clear_grenade_aim() -> void:
	_grenade_from_key = false
	_grenade_holding = false
	_grenade_hold_time = 0.0
	_grenade_warning_sent = false
	_grenade_release_state.clear()
	_grenade_aim_w = 0.0
	if is_instance_valid(_grenade_arc_mi):
		_grenade_arc_mi.visible = false


func _cancel_grenade_throw(discard := false) -> void:
	if not discard and _grenade_throw_type == "frag" and _grenade_hold_time > 0.0 and (_grenade_throw_flags & 8) == 0:
		_grenade_release_state = _grenade_launch_state("frag")
		_grenade_release_state.vel = velocity
		_release_grenade_projectile("frag")
	_clear_grenade_aim()
	_grenade_throw_timer = -1.0
	_grenade_throw_type = ""
	_grenade_throw_flags = 0
	_grenade_flare = 0.0
	_grenade_cam_p = 0.0
	_grenade_cam_r = 0.0
	if is_instance_valid(_grenade_vm_root):
		_grenade_vm_root.visible = false
	if is_instance_valid(_grenade_vm_light):
		_grenade_vm_light.visible = false
	if weapon_rig_holder and not weapon_rig_holder.visible and not (current_weapon == 7 and sniper_scope_alpha >= 0.92):
		weapon_rig_holder.visible = true


## Simulation clock of the throw (physics tick): fires the left-hand action, the release and the end of the throw.
func _update_grenade_throw(delta: float) -> void:
	if _grenade_throw_timer < 0.0:
		return
	if dead or not is_instance_valid(_grenade_vm_root):
		_cancel_grenade_throw()
		return
	_grenade_throw_timer += delta
	if _grenade_from_key and _grenade_throw_timer >= GRENADE_HOLD_T and (_grenade_throw_flags & 16) == 0:
		var held := input_enabled and Input.is_physical_key_pressed(KEY_G)
		var frag := _grenade_throw_type == "frag"
		var limit := FRAG_FUSE if frag else GRENADE_HOLD_MAX
		if held and _grenade_hold_time < limit:
			if frag and not _grenade_holding:
				_play_on(sfx_melee_layer, _sfx_grenade_spoon, 1.0, -2.0)
			_grenade_holding = true
			_grenade_hold_time = minf(limit, _grenade_hold_time + delta)
			_grenade_throw_timer = GRENADE_HOLD_T
			fire_cd = maxf(fire_cd, 0.30)
			if frag and not _grenade_warning_sent and FRAG_FUSE - _grenade_hold_time <= 0.65:
				_grenade_warning_sent = true
				status_message.emit("FRAG LIVE")
		if not held or _grenade_hold_time >= limit:
			if _grenade_holding:
				# Commit the last displayed launch on key-up, at the start of the follow-through.
				if _grenade_release_state.is_empty():
					_grenade_release_state = _grenade_launch_state(_grenade_throw_type)
				if frag:
					_grenade_release_state.fuse = FRAG_FUSE - _grenade_hold_time
				_grenade_throw_timer = GRENADE_RELEASE_T
			_grenade_throw_flags |= 16
			_grenade_holding = false
	var t := _grenade_throw_timer
	var g_type := _grenade_throw_type
	var act_t := float(GRENADE_ACTION_T.get(g_type, 0.24))
	# Foley lead-ins: the pin scrape / lighter lid start a beat before the action peak
	var lead := 0.02 if g_type == "frag" else (0.06 if g_type == "molotov" else 0.0)
	if (_grenade_throw_flags & 1) == 0 and t >= act_t - lead:
		_grenade_throw_flags |= 1
		if g_type == "frag":
			_play_on(sfx_misc, _sfx_grenade_pin if _sfx_grenade_pin else _sfx_shell_in, randf_range(0.97, 1.04), -1.0)
		elif g_type == "molotov":
			_play_on(sfx_misc, _sfx_molotov_ignite if _sfx_molotov_ignite else _sfx_flashlight_click, randf_range(0.97, 1.03), -1.5)
		else:
			_play_on(sfx_misc, _sfx_shock_arm if _sfx_shock_arm else _sfx_bolt, randf_range(0.98, 1.03), -3.0)
	if (_grenade_throw_flags & 2) == 0 and t >= act_t:
		_grenade_throw_flags |= 2
		# Small reactive jolt through the grenade hand as the pin rips out / the rag catches / the collar clicks
		_reload_cam_kick(0.004, -0.006 if g_type == "frag" else 0.004, 0.002, 0.02)
	if (_grenade_throw_flags & 4) == 0 and t >= 0.38:
		_grenade_throw_flags |= 4
		_play_on(sfx_melee_aux, _sfx_grenade_throw if _sfx_grenade_throw else _sfx_melee_swing, randf_range(0.95, 1.05), -2.0)
	if (_grenade_throw_flags & 32) == 0 and t >= 0.40:
		_grenade_throw_flags |= 32
		_rl_snd("cloth", null, randf_range(1.05, 1.15)) # sleeve / webbing whoosh through the whip
	if (_grenade_throw_flags & 8) == 0 and t >= GRENADE_RELEASE_T:
		_grenade_throw_flags |= 8
		if not _release_grenade_projectile(g_type, true):
			emit_signal("status_message", "NO GRENADES LEFT")
		elif g_type == "frag" and _grenade_hold_time <= 0.0:
			# The safety lever flies off as the grenade leaves the fist: crisp metallic spoon ping
			_play_on(sfx_misc, _sfx_grenade_spoon, randf_range(0.97, 1.05), -2.0)
		var vm_model := _grenade_vm_models.get(g_type) as Node3D
		if is_instance_valid(vm_model):
			vm_model.visible = false
		if is_instance_valid(_grenade_vm_flame):
			_grenade_vm_flame.visible = false
		if is_instance_valid(_grenade_vm_light):
			_grenade_vm_light.visible = false
		# Follow-through: the whole view pitches down and rolls with the arm
		hit_pitch_kick -= 0.035
		hit_roll_kick += 0.045
		recoil_z += 0.012
		trauma = minf(1.0, trauma + 0.06)
	if t >= GRENADE_THROW_DUR:
		_cancel_grenade_throw()


## Interpolated render-time position on the throw timeline (smooth above the 60 Hz physics rate); -1 when idle.
func _grenade_vis_time() -> float:
	if _grenade_throw_timer < 0.0:
		return -1.0
	if _grenade_holding:
		return GRENADE_HOLD_T # held aim: the physics clock is parked, so is the pose
	var tick := 1.0 / maxf(float(Engine.physics_ticks_per_second), 1.0)
	return minf(_grenade_throw_timer + Engine.get_physics_interpolation_fraction() * tick, GRENADE_THROW_DUR)


## 0 -> 1: how far the held weapon is stowed out of frame (with a cushioned overshoot on the way back up).
func _grenade_stow_amount(t: float) -> float:
	if t < 0.0:
		return 0.0
	if t < 0.12:
		return _cod_ease_out(t / 0.12)
	if t < 0.52:
		return 1.0
	return 1.0 - _cod_spring_over((t - 0.52) / 0.24)


func _grenade_hides_weapon(t: float) -> bool:
	return t >= 0.115 and t < 0.525


## Camera beats of the throw: lean into the wind-up, then pitch & roll through the whip.
func _grenade_camera_offsets(t: float) -> void:
	_grenade_cam_p = 0.0
	_grenade_cam_r = 0.0
	if t < 0.0:
		return
	var cock := _cod_ease_out((t - 0.36) / 0.07) * (1.0 - smoothstep(0.43, 0.48, t))
	var whip := sin(clampf((t - 0.43) / 0.16, 0.0, 1.0) * PI) * (1.0 - smoothstep(0.62, 0.74, t))
	var settle := _cod_punch(t, 0.52, 0.24)
	_grenade_cam_p = 0.020 * cock - 0.030 * whip + 0.006 * settle
	_grenade_cam_r = -0.030 * cock + 0.038 * whip


func _build_grenade_viewmodel_rig() -> void:
	if is_instance_valid(_grenade_vm_root) or weapon_pivot == null:
		return
	ensure_weapon_rig(1)
	if _w_parts_by_idx.size() <= 1:
		return
	_grenade_vm_root = Node3D.new()
	_grenade_vm_root.name = "GrenadeThrowRig"
	_grenade_vm_root.visible = false
	weapon_pivot.add_child(_grenade_vm_root)
	# Gloved hands: the same field-glove M16A2 arm meshes every firearm uses (layer 2, no shadows, island-stripped cuff)
	var arms := {}
	_clone_tactical_arms(1, _grenade_vm_root, arms, Vector3.ZERO, Vector3.ZERO, GRENADE_ARM_R_POS, GRENADE_ARM_R_ROT, true, true)
	if arms.has("arm_right") and not (arms["arm_right"] as Array).is_empty():
		_grenade_vm_arm_r = arms["arm_right"][0] as Node3D
		_grenade_vm_arm_r.name = "GrenadeArmRight"
	if arms.has("arm_left") and not (arms["arm_left"] as Array).is_empty():
		_grenade_vm_arm_l = arms["arm_left"][0] as Node3D
		_grenade_vm_arm_l.name = "GrenadeArmLeft"
		_grenade_vm_arm_l.visible = false
	var hand: Node3D = _grenade_vm_arm_r if is_instance_valid(_grenade_vm_arm_r) else _grenade_vm_root
	var glb_map := {
		"frag": "res://assets/models/weapon_grenade_frag.glb",
		"molotov": "res://assets/models/weapon_grenade_molotov.glb",
		"shock": "res://assets/models/weapon_grenade_shock.glb",
	}
	for g_type: String in GRENADE_ORDER:
		var path := str(glb_map[g_type])
		if not ResourceLoader.exists(path):
			continue
		if not _grenade_scene_cache.has(path):
			_grenade_scene_cache[path] = load(path)
		var pk := _grenade_scene_cache[path] as PackedScene
		if pk == null:
			continue
		var seat := Node3D.new()
		seat.name = "Grenade_%s" % g_type
		var spec: Array = GRENADE_IN_FIST[g_type]
		seat.position = spec[0]
		seat.rotation = spec[1]
		seat.visible = false
		var inst := pk.instantiate()
		TextureDedup.dedup_subtree(inst)
		_prep_viewmodel_node(inst)
		seat.add_child(inst)
		hand.add_child(seat)
		_grenade_vm_models[g_type] = seat
		if g_type == "molotov":
			_build_grenade_rag_flame(seat)
		elif g_type == "shock":
			_build_grenade_shock_band(inst)
	_grenade_vm_light = OmniLight3D.new()
	_grenade_vm_light.name = "GrenadeHandGlow"
	_grenade_vm_light.light_energy = 0.0
	_grenade_vm_light.omni_range = 1.3
	_grenade_vm_light.omni_attenuation = 1.4
	_grenade_vm_light.shadow_enabled = false
	_grenade_vm_light.light_volumetric_fog_energy = 0.0
	_grenade_vm_light.light_bake_mode = Light3D.BAKE_DISABLED
	_grenade_vm_light.visible = false
	hand.add_child(_grenade_vm_light)


func _build_grenade_rag_flame(seat: Node3D) -> void:
	_ensure_fire_fx_assets()
	if _fire_shader == null:
		return
	_grenade_vm_flame_mat = ShaderMaterial.new()
	_grenade_vm_flame_mat.shader = _fire_shader
	if _fire_plume_tex:
		_grenade_vm_flame_mat.set_shader_parameter("fire_tex", _fire_plume_tex)
		_grenade_vm_flame_mat.set_shader_parameter("has_fire_tex", 1.0)
	_grenade_vm_flame_mat.set_shader_parameter("atlas_fps", 22.0)
	_grenade_vm_flame_mat.set_shader_parameter("blue_core", 0.10)
	_grenade_vm_flame_mat.set_shader_parameter("flame_speed", 4.4)
	_grenade_vm_flame_mat.set_shader_parameter("phase_seed", randf_range(0.0, 40.0))
	_grenade_vm_flame_mat.set_shader_parameter("intensity", 1.4)
	_grenade_vm_flame_mat.set_shader_parameter("smoke_mix", 0.12)
	_grenade_vm_flame_mat.set_shader_parameter("fade_alpha", 1.0)
	# Cylindrical Y billboard: the flame always licks straight up, however hard the bottle is tipped or whipped
	_grenade_vm_flame_mat.set_shader_parameter("billboard_y", 1.0)
	_grenade_vm_flame_mat.set_shader_parameter("jet_mode", 0.0)
	# Viewmodel quad (layer 2) rooted on the rag tip: a fist-sized burning rag, never camera-clipped
	var qm := QuadMesh.new()
	qm.size = Vector2(0.070, 0.110)
	qm.center_offset = Vector3(0.0, 0.042, 0.0)
	_grenade_vm_flame = MeshInstance3D.new()
	_grenade_vm_flame.name = "RagFlame"
	_grenade_vm_flame.mesh = qm
	_grenade_vm_flame.material_override = _grenade_vm_flame_mat
	_grenade_vm_flame.layers = 2
	_grenade_vm_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grenade_vm_flame.position = GRENADE_RAG_TIP
	_grenade_vm_flame.visible = false
	seat.add_child(_grenade_vm_flame)


const _SHOCK_BAND_SHADER_CODE := """
shader_type spatial;
render_mode blend_add, depth_draw_never, unshaded, cull_back, shadows_disabled, fog_disabled;
// Cyan capacitor arc ring painted onto the real shock-grenade mesh: a height band along the grenade axis
uniform vec3 axis_origin = vec3(0.0);
uniform vec3 axis_dir = vec3(0.0, 1.0, 0.0);
uniform float band_h = 0.038;
uniform float band_w = 0.0032;
uniform float glow = 0.0;
uniform float t_anim = 0.0;
uniform vec4 glow_color : source_color = vec4(0.30, 0.86, 1.0, 1.0);
varying vec3 v_world;
void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 rel = v_world - axis_origin;
	float h = dot(rel, axis_dir);
	vec3 radial = rel - axis_dir * h;
	float ang = atan(radial.z, radial.x);
	float d = abs(h - band_h);
	float core = 1.0 - smoothstep(band_w * 0.30, band_w, d);
	float halo = (1.0 - smoothstep(band_w, band_w * 2.6, d)) * 0.18;
	// Arc crawl: brighter segments race around the collar
	float crawl = 0.70 + 0.30 * sin(ang * 6.0 + t_anim * 21.0) * sin(ang * 3.0 - t_anim * 13.0);
	ALBEDO = glow_color.rgb * (core * crawl + halo) * glow;
}
"""


func _build_grenade_shock_band(inst: Node) -> void:
	_grenade_vm_shock_mat = ShaderMaterial.new()
	_grenade_vm_shock_mat.shader = _get_shock_band_shader()
	_grenade_vm_shock_mat.set_shader_parameter("band_h", GRENADE_SHOCK_BAND_H)
	_grenade_vm_shock_mat.set_shader_parameter("glow", 0.0)
	for mn in inst.find_children("*", "MeshInstance3D", true, false):
		(mn as MeshInstance3D).material_overlay = _grenade_vm_shock_mat


func _ensure_grenade_arc() -> void:
	if is_instance_valid(_grenade_arc_mi):
		return
	if _grenade_arc_mat == null:
		_grenade_arc_mat = StandardMaterial3D.new()
		_grenade_arc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_grenade_arc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_grenade_arc_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_grenade_arc_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_grenade_arc_mat.vertex_color_use_as_albedo = true
		_grenade_arc_mat.disable_receive_shadows = true
		_grenade_arc_mat.disable_fog = true
	_grenade_arc_mesh = ImmediateMesh.new()
	_grenade_arc_mi = MeshInstance3D.new()
	_grenade_arc_mi.name = "GrenadeAimArc"
	_grenade_arc_mi.mesh = _grenade_arc_mesh
	_grenade_arc_mi.top_level = true
	_grenade_arc_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grenade_arc_mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_grenade_arc_mi.extra_cull_margin = 32.0
	_grenade_arc_mi.visible = false
	add_child(_grenade_arc_mi)
	_grenade_arc_mi.global_transform = Transform3D.IDENTITY


## The marker ends at rest, impact or fuse expiry, whichever the live projectile reaches first.
func _predict_grenade_path(g_type: String, launch: Dictionary = {}) -> Dictionary:
	var state := _grenade_launch_state(g_type) if launch.is_empty() else launch
	var space := get_world_3d().direct_space_state
	var pts := PackedVector3Array([state.pos])
	var first := Vector3.INF
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	for i in range(maxi(1, ceili(float(state.fuse) / dt - 0.000001))):
		state = _grenade_motion_step(state, space, dt)
		if state.has("contact") and first == Vector3.INF:
			first = state.contact.position
		if i % 3 == 0 or state.has("contact"):
			pts.append(state.pos)
		if state.rest or state.get("shatter", false):
			break
	if g_type == "molotov" and not state.get("shatter", false):
		state.pos = _project_to_floor(state.pos)
	pts.append(state.pos)
	return {"pts": pts, "land": state.pos, "land_n": state.floor_n, "first": first}


func _update_grenade_arc(g_type: String) -> void:
	var show_arc := _grenade_aim_w > 0.25 and _grenade_holding and camera != null
	if not show_arc:
		if is_instance_valid(_grenade_arc_mi) and _grenade_arc_mi.visible:
			_grenade_arc_mi.visible = false
		return
	_ensure_grenade_arc()
	_grenade_release_state = _grenade_launch_state(g_type)
	var pr := _predict_grenade_path(g_type, _grenade_release_state)
	grenade_arc_landing = pr["land"]
	_draw_grenade_arc(pr["pts"], pr["land"], pr["land_n"], clampf((_grenade_aim_w - 0.25) / 0.5, 0.0, 1.0))
	_grenade_arc_mi.visible = true


func _draw_grenade_arc(pts: PackedVector3Array, land: Vector3, land_n: Vector3, fade: float) -> void:
	_grenade_arc_mesh.clear_surfaces()
	if pts.size() < 2:
		return
	var cam_pos := camera.global_position
	var urgent := (0.55 + 0.40 * sin(_grenade_hold_time * 27.0)) if _grenade_warning_sent else 0.0
	_grenade_arc_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _grenade_arc_mat)
	var total := 0.0
	for i in range(pts.size() - 1):
		total += pts[i].distance_to(pts[i + 1])
	var run := 0.0
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var seg := a.distance_to(b)
		run += seg
		if seg < 0.001 or a.distance_to(cam_pos) < 0.9:
			continue
		var side := (b - a).cross(cam_pos - a)
		if side.length_squared() < 1e-10:
			continue
		var u := run / maxf(total, 0.01)
		# Roughly constant on-screen width (~3 px at 1080p) however far the arc reaches
		var w := clampf(0.005 * b.distance_to(cam_pos), 0.012, 0.085)
		side = side.normalized() * w
		var dash := 0.28 if fmod(run, 0.92) > 0.66 else 1.0
		var al := fade * dash * smoothstep(0.0, 0.04, u)
		var halo := side * 1.9
		_arc_quad(a - halo, a + halo, b + halo, b - halo, Color(1.0, 0.32, 0.055, 0.19 * al))
		_arc_quad(a - side, a + side, b + side, b - side, Color(1.0, 0.77 - 0.53 * urgent, 0.32 - 0.23 * urgent, 0.91 * al))
	if land != Vector3.INF:
		var n := land_n.normalized()
		var t1 := n.cross(Vector3.FORWARD if absf(n.z) < 0.9 else Vector3.RIGHT).normalized()
		var t2 := n.cross(t1).normalized()
		var c := land + n * 0.03
		var rk := clampf(0.035 * land.distance_to(cam_pos), 1.0, 1.8)
		var segs := 36
		for k in range(segs):
			var a0 := TAU * float(k) / float(segs)
			var a1 := TAU * float(k + 1) / float(segs)
			var d0 := t1 * cos(a0) + t2 * sin(a0)
			var d1 := t1 * cos(a1) + t2 * sin(a1)
			# Landing ring + soft inner dot
			_arc_quad(c + d0 * 0.30 * rk, c + d0 * 0.37 * rk, c + d1 * 0.37 * rk, c + d1 * 0.30 * rk, Color(1.0, 0.75 - 0.54 * urgent, 0.28 - 0.20 * urgent, 0.95 * fade))
			_arc_quad(c, c + d0 * 0.06 * rk, c + d1 * 0.06 * rk, c, Color(1.0, 0.88, 0.57, 0.80 * fade))
	_grenade_arc_mesh.surface_end()


func _arc_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	_grenade_arc_mesh.surface_set_color(col)
	_grenade_arc_mesh.surface_add_vertex(a)
	_grenade_arc_mesh.surface_add_vertex(b)
	_grenade_arc_mesh.surface_add_vertex(c)
	_grenade_arc_mesh.surface_add_vertex(a)
	_grenade_arc_mesh.surface_add_vertex(c)
	_grenade_arc_mesh.surface_add_vertex(d)


## Places the left gloved hand so the centre of its closed grip (LEFT_PALM_GRIP) lands on `palm_at`.
func _pose_grenade_left_hand(palm_at: Vector3, rot: Vector3) -> void:
	if not is_instance_valid(_grenade_vm_arm_l):
		return
	var b := Basis.from_euler(rot)
	_grenade_vm_arm_l.transform = Transform3D(b, palm_at - b * LEFT_PALM_GRIP)


## Render-time pose of the whole throw: weapon visibility, the rising grenade hand, the left-hand action,
## the wind-up and whip, plus the live rag flame / arc ring. Runs after weapon_pivot is final for the frame.
func _update_grenade_vm_pose(t: float, delta: float) -> void:
	if not is_instance_valid(_grenade_vm_root):
		return
	if t < 0.0:
		if _grenade_vm_root.visible:
			_grenade_vm_root.visible = false
		return
	var hide_w := _grenade_hides_weapon(t)
	if weapon_rig_holder:
		weapon_rig_holder.visible = not hide_w and not (current_weapon == 7 and sniper_scope_alpha >= 0.92)
	if hide_w:
		if is_instance_valid(holo_quad):
			holo_quad.visible = false
		if is_instance_valid(optic_hood):
			optic_hood.visible = false
		if is_instance_valid(_flamer_pilot_node):
			_flamer_pilot_node.visible = false
	var rig_vis := t >= 0.115 and t < 0.525
	_grenade_vm_root.visible = rig_vis
	if not rig_vis:
		return
	var g_type := _grenade_throw_type
	var t_now := Time.get_ticks_msec() * 0.001
	# --- Whole-rig motion, in weapon_clearance space ---
	var rise := _cod_spring_over((t - 0.12) / 0.17)
	var p := Vector3(0.060, -0.250, 0.070) * (1.0 - rise)
	var r := Vector3(-0.60, 0.10, -0.30) * (1.0 - rise)
	# Living hand: subtle breathing drift while the left hand works
	var breathe := smoothstep(0.20, 0.30, t) * (1.0 - smoothstep(0.34, 0.40, t))
	p += Vector3(sin(t_now * 5.1) * 0.0018, sin(t_now * 3.7 + 0.6) * 0.0022, 0.0) * breathe
	var act_t := float(GRENADE_ACTION_T.get(g_type, 0.24))
	var pk_act := _cod_punch(t, act_t, 0.20)
	if g_type == "frag":
		# Pin rips out to the left: the grenade fist recoils right & rolls against the pull
		p += Vector3(0.010, -0.004, 0.004) * pk_act
		r += Vector3(0.02, 0.05, -0.08) * pk_act
	elif g_type == "molotov":
		# Neck tips in toward the lighter, then the bottle rocks back as the rag catches
		var lean := smoothstep(0.15, 0.21, t) * (1.0 - smoothstep(0.27, 0.36, t))
		r += Vector3(0.0, 0.0, 0.16) * lean + Vector3(0.05, 0.0, -0.04) * pk_act
		p += Vector3(-0.010, 0.006, 0.0) * lean
	else:
		# Collar twist: the fist counter-rotates against the left-hand twist, then the tap knocks it back
		var twist := smoothstep(0.17, 0.23, t) * (1.0 - smoothstep(0.26, 0.34, t))
		r += Vector3(0.0, -0.14, 0.05) * twist + Vector3(0.03, 0.0, 0.0) * pk_act
	# Wind-up (cock up-right & back), whip (forward-left & down), follow-through out of frame
	var cock := _cod_ease_out((t - 0.38) / 0.05)
	var whip := 0.0
	if t >= 0.43:
		var wu := clampf((t - 0.43) / 0.032, 0.0, 1.0)
		whip = wu * wu * (3.0 - 2.0 * wu)
	var follow := pow(clampf((t - 0.462) / 0.055, 0.0, 1.0), 1.3)
	# The forearm trails the fist toward the lower right, so the whip stays on the right half and drives forward/down:
	# swinging the fist across to the left would lay the whole sleeve across the lens
	var cock_p := Vector3(0.050, 0.080, 0.070)
	var cock_r := Vector3(0.55, -0.22, -0.40)
	var whip_p := Vector3(-0.050, -0.020, -0.100)
	var whip_r := Vector3(-0.22, 0.10, 0.16)
	var out_p := Vector3(-0.070, -0.300, -0.040)
	var out_r := Vector3(-0.95, 0.15, 0.28)
	var wp := Vector3.ZERO
	var wr := Vector3.ZERO
	if t >= 0.38:
		wp = cock_p * cock
		wr = cock_r * cock
		if t >= 0.43:
			wp = cock_p.lerp(whip_p, whip)
			wr = cock_r.lerp(whip_r, whip)
		if t >= 0.462:
			wp = whip_p.lerp(out_p, follow)
			wr = whip_r.lerp(out_r, follow)
	p += wp
	r += wr
	# Hold-to-aim: fist drawn up and back into a ready cock with a slow breathing sway (thumb on the spoon)
	_grenade_aim_w = move_toward(_grenade_aim_w, 1.0 if _grenade_holding else 0.0, delta * (7.0 if _grenade_holding else 12.0))
	if _grenade_aim_w > 0.001:
		var aw := _grenade_aim_w * _grenade_aim_w * (3.0 - 2.0 * _grenade_aim_w)
		var sway := Vector3(sin(t_now * 1.35) * 0.0035, sin(t_now * 1.9 + 0.8) * 0.0030, 0.0)
		if g_type == "frag":
			var urgency := smoothstep(0.75, FRAG_FUSE, _grenade_hold_time)
			sway += Vector3(sin(t_now * 46.0), cos(t_now * 37.0), 0.0) * 0.005 * urgency
			r.z += 0.018 * urgency * sin(t_now * 43.0)
		p += (Vector3(0.024, 0.050, 0.046) + sway) * aw
		r += Vector3(0.30, -0.12, -0.20) * aw
	var desired := Transform3D(Basis.from_euler(GRENADE_HOLD_ROT + r), GRENADE_HOLD_POS + p)
	_grenade_rig_desired = desired
	# Child of weapon_pivot (per the rig contract) but held in camera space: cancel the stowing pivot
	_grenade_vm_root.transform = weapon_pivot.transform.affine_inverse() * desired
	# --- Left hand: per-grenade authored action ---
	_pose_grenade_left_action(t, g_type, act_t)
	_update_grenade_arc(g_type)
	# --- Live effects on the grenade itself ---
	var model := _grenade_vm_models.get(g_type) as Node3D
	var released := t >= GRENADE_RELEASE_T
	if is_instance_valid(model):
		model.visible = not released
	var lit := false
	if g_type == "molotov":
		lit = t >= act_t and not released
		var flare_goal := 1.0 if lit else 0.0
		# Ignition flares hot, then settles into a steady flickering burn
		if lit and t < act_t + 0.10:
			flare_goal = 1.75
		_grenade_flare = move_toward(_grenade_flare, flare_goal, delta * (16.0 if lit else 8.0))
		if is_instance_valid(_grenade_vm_flame):
			_grenade_vm_flame.visible = lit
			if lit:
				var flick := 1.0 + 0.10 * sin(t_now * 24.0) + 0.07 * sin(t_now * 39.0 + 1.1) + randf_range(-0.04, 0.04)
				var sc := clampf(_grenade_flare, 0.0, 2.0) * flick
				_grenade_vm_flame.scale = Vector3(lerpf(0.6, 1.0, minf(sc, 1.0)) * (0.9 + 0.1 * sc), sc, lerpf(0.6, 1.0, minf(sc, 1.0)))
				if _grenade_vm_flame_mat:
					_grenade_vm_flame_mat.set_shader_parameter("intensity", lerpf(1.2, 2.2, clampf(_grenade_flare - 0.5, 0.0, 1.0)) * flick)
		if is_instance_valid(_grenade_vm_light):
			_grenade_vm_light.visible = lit
			_grenade_vm_light.light_color = Color(1.0, 0.52, 0.16)
			_grenade_vm_light.omni_range = 1.3
			_grenade_vm_light.light_energy = 0.24 * _grenade_flare * (1.0 + 0.12 * sin(t_now * 27.0))
			if is_instance_valid(_grenade_vm_flame):
				_grenade_vm_light.position = _grenade_vm_flame.position + model.position + Vector3(0.0, 0.05, 0.0) if is_instance_valid(model) else Vector3.ZERO
	elif g_type == "shock":
		lit = t >= act_t and not released
		var goal := 0.0
		if lit:
			goal = 1.5 if t < act_t + 0.08 else 0.75 + 0.22 * sin(t_now * 18.0)
		elif t >= act_t - 0.05 and not released:
			goal = 0.20
		_grenade_flare = move_toward(_grenade_flare, goal, delta * 22.0)
		if _grenade_vm_shock_mat and is_instance_valid(model):
			var gb := model.global_basis.orthonormalized()
			_grenade_vm_shock_mat.set_shader_parameter("axis_origin", model.global_position)
			_grenade_vm_shock_mat.set_shader_parameter("axis_dir", gb.y)
			_grenade_vm_shock_mat.set_shader_parameter("glow", _grenade_flare)
			_grenade_vm_shock_mat.set_shader_parameter("t_anim", t_now)
		if is_instance_valid(_grenade_vm_light):
			_grenade_vm_light.visible = _grenade_flare > 0.05 and not released
			_grenade_vm_light.light_color = Color(0.30, 0.82, 1.0)
			# Tight, faint spill: the arc lights its own collar and a hint of the fingertips, never tints the whole glove
			_grenade_vm_light.omni_range = 0.42
			_grenade_vm_light.light_energy = 0.018 * _grenade_flare
			if is_instance_valid(model):
				_grenade_vm_light.position = model.position + model.basis * Vector3(0.0, GRENADE_SHOCK_BAND_H, 0.0)
	elif is_instance_valid(_grenade_vm_light):
		_grenade_vm_light.visible = false


func _pose_grenade_left_action(t: float, g_type: String, act_t: float) -> void:
	if not is_instance_valid(_grenade_vm_arm_l) or not is_instance_valid(_grenade_vm_arm_r):
		return
	var model := _grenade_vm_models.get(g_type) as Node3D
	if model == null or not is_instance_valid(model):
		_grenade_vm_arm_l.visible = false
		return
	var spec: Array = GRENADE_IN_FIST.get(g_type, GRENADE_IN_FIST["frag"])
	# Work point on the grenade (pin ring / rag / collar) in throw-rig space: the left palm tracks it exactly
	var work: Vector3 = _grenade_vm_arm_r.transform * (model.transform * (spec[2] as Vector3))
	var reach_t0 := act_t - 0.085
	var vis := (t >= reach_t0 - 0.03 and t < 0.40) or (_grenade_aim_w > 0.02 and t < 0.45)
	_grenade_vm_arm_l.visible = vis
	if not vis:
		return
	# Off-screen low-left start, palm on the work point, then the authored pull / flick / twist and drop away
	var rest_rot := LEFT_GRENADE_ROT
	var hidden_p := work + Vector3(-0.080, -0.220, 0.080)
	var reach := _cod_spring_over((t - (reach_t0 - 0.03)) / 0.10)
	var at_p := work + LEFT_GRENADE_GRIP_OFF
	var palm := hidden_p.lerp(at_p, reach)
	var rot := rest_rot + Vector3(0.30, 0.0, 0.20) * (1.0 - reach)
	var away := 0.0
	if g_type == "frag":
		# Hold on the ring a beat, then rip it outward-left; the hand carries the pin away and drops out of frame
		var yank := _cod_ease_out((t - act_t) / 0.055)
		palm += Vector3(-0.085, -0.010, 0.030) * yank
		rot += Vector3(0.10, 0.25, 0.30) * yank
		away = smoothstep(act_t + 0.07, 0.38, t)
		palm += Vector3(-0.040, -0.200, 0.070) * away
	elif g_type == "molotov":
		# Lighter thumb-flick at the rag: a quick upward snap, then the hand pulls back down-left
		var flick := maxf(0.0, _cod_punch(t, act_t - 0.02, 0.12))
		palm += Vector3(0.004, 0.018, -0.004) * flick
		rot += Vector3(0.0, 0.0, -0.18) * flick
		away = smoothstep(act_t + 0.06, 0.37, t)
		palm += Vector3(-0.070, -0.200, 0.070) * away
	else:
		# Twist the charge collar a quarter turn, then a sharp arming tap
		var twist := _cod_ease_out((t - (act_t - 0.04)) / 0.05)
		rot += Vector3(0.0, 0.0, -0.45) * twist
		var tap := maxf(0.0, _cod_punch(t, act_t, 0.10))
		palm += Vector3(0.006, -0.006, 0.0) * tap
		away = smoothstep(act_t + 0.06, 0.37, t)
		palm += Vector3(-0.070, -0.200, 0.070) * away
	if _grenade_aim_w > 0.001:
		# Two-handed aim: the off hand reaches out front-left and frames the throw (blends out as the arm whips)
		var aw := _grenade_aim_w * _grenade_aim_w * (3.0 - 2.0 * _grenade_aim_w)
		var inv := _grenade_rig_desired.affine_inverse()
		var aim_palm := inv * GRENADE_AIM_L_CAM
		var aim_q := (inv.basis * Basis.from_euler(GRENADE_AIM_L_ROT)).orthonormalized().get_rotation_quaternion()
		var cur_q := Basis.from_euler(rot).get_rotation_quaternion()
		palm = palm.lerp(aim_palm, aw)
		rot = Basis(cur_q.slerp(aim_q, aw)).get_euler()
	_pose_grenade_left_hand(palm, rot)


func _project_to_floor(pos: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	if space:
		var q := PhysicsRayQueryParameters3D.create(pos + Vector3(0.0, 0.25, 0.0), pos - Vector3(0.0, 8.0, 0.0), 1)
		q.exclude = [get_rid()]
		var h := space.intersect_ray(q)
		if not h.is_empty():
			return h["position"] as Vector3
	return pos


func _has_aoe_los(origin: Vector3, target_pos: Vector3, blast_normal: Vector3 = Vector3.UP) -> bool:
	var space := get_world_3d().direct_space_state
	if space == null:
		return true
	var n := blast_normal.normalized() if blast_normal.length_squared() > 0.01 else Vector3.UP
	var start_p := origin + (Vector3(0.0, 0.35, 0.0) if n.y > 0.4 else n * 0.25)
	var q := PhysicsRayQueryParameters3D.create(start_p, target_pos + Vector3(0.0, 0.95, 0.0), 1)
	q.exclude = [get_rid()]
	return space.intersect_ray(q).is_empty()


func _update_grenades(delta: float) -> void:
	_update_gfx_parts(delta)
	_update_streaks(delta)
	if not _delayed_sfx.is_empty():
		for di in range(_delayed_sfx.size() - 1, -1, -1):
			var ds: Dictionary = _delayed_sfx[di]
			ds["t"] = float(ds["t"]) - delta
			if float(ds["t"]) <= 0.0:
				_delayed_sfx.remove_at(di)
				_play_world_oneshot(ds["st"], ds["pos"], float(ds["vol"]), float(ds["pitch"]), float(ds["unit"]), float(ds["max"]))
	if _grenades.is_empty():
		return
	var space := get_world_3d().direct_space_state
	var i := _grenades.size() - 1
	while i >= 0:
		var g: Dictionary = _grenades[i]
		var nv = g.get("node")
		if nv == null or not is_instance_valid(nv):
			_grenades.remove_at(i)
			i -= 1
			continue
		var node := nv as Node3D
		g["age"] = float(g["age"]) + delta
		g["snd_cd"] = maxf(0.0, float(g.get("snd_cd", 0.0)) - delta)
		var g_type := str(g["type"])
		g.pos = node.global_position
		var was_at_rest := bool(g.rest)
		var step := _grenade_motion_step(g, space, delta)
		g.merge(step, true)
		node.global_position = step.pos
		if step.has("contact"):
			var hit: Dictionary = step.contact
			_grenade_impact_sfx(g, hit, float(step.impact))
		if step.rest:
			g.rest_t = float(g.get("rest_t", 0.0)) + delta
			if not was_at_rest:
				g.ang_vel = Vector3.ZERO
				_grenade_settle_pose(node, step.floor_n, PI)
		else:
			var ang: Vector3 = g.ang_vel
			if step.rolling:
				ang = (step.floor_n as Vector3).cross(step.vel) / float(step.rest_r)
			elif step.has("contact"):
				ang = (ang * 0.5 + (step.contact.normal as Vector3).cross(step.vel) * 3.0).limit_length(40.0)
			else:
				ang *= exp(-0.12 * delta)
			g.ang_vel = ang
			_grenade_spin(node, ang, delta)
			if step.rolling and (step.vel as Vector3).length_squared() < 0.64:
				_grenade_settle_pose(node, step.floor_n, 5.0 * delta)
		var shatter := bool(step.get("shatter", false))
		_update_grenade_flight_fx(g, node, delta)
		var go := shatter or float(g["age"]) + 0.000001 >= float(g["fuse"])
		# Shock canister: the capacitor dumps 0.35 s after it comes to rest on the floor
		if g_type == "shock" and bool(g.get("rest", false)) and float(g.get("rest_t", 0.0)) >= 0.35:
			go = true
		if go:
			if g_type == "molotov" and not shatter:
				node.global_position = _project_to_floor(node.global_position)
			_detonate_grenade(g)
			node.queue_free()
			_grenades.remove_at(i)
		i -= 1


## Read-only collision queries. Each call returns a fresh state and contact data.
## Only the live caller changes a scene node, plays Foley or advances the visual spin.
func _grenade_motion_step(prev: Dictionary, space: PhysicsDirectSpaceState3D, dt: float) -> Dictionary:
	var p: Vector3 = prev.pos
	var v: Vector3 = prev.vel
	var n: Vector3 = prev.floor_n
	var r := float(prev.rest_r)
	var kind := str(prev.type)
	var s := {"type": kind, "pos": p, "vel": v, "rest_r": r, "rolling": prev.rolling,
		"rest": prev.rest, "floor_n": n, "bounces": prev.bounces, "fuse": prev.fuse}
	if s.rest:
		return s
	var gravity := Vector3.DOWN * GRENADE_GRAVITY
	if s.rolling:
		var pull := gravity.slide(n)
		v = (v + pull * dt).slide(n)
		v = v.move_toward(Vector3.ZERO, ((2.8 if kind == "shock" else 2.2) + 0.35 * v.length()) * dt)
	else:
		v = (v + gravity * dt) * exp(-0.05 * dt)
	var next := p + v * dt
	var dir := v.normalized()
	var hit := {}
	if space and p.distance_squared_to(next) > 0.00000025:
		hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(p, next + dir * r, 1, [get_rid()]))
	if kind == "molotov":
		var limit := p.distance_to(hit.position) if not hit.is_empty() else p.distance_to(next)
		var target_hit := ZombieAI.raycast_all_zombies(p, dir, limit)
		if not target_hit.is_empty():
			s.pos = _project_to_floor(target_hit.pos)
			s.vel = v
			s.shatter = true
			return s
	if not hit.is_empty():
		var normal: Vector3 = hit.normal
		var inward := -v.dot(normal)
		if kind == "molotov":
			s.pos = hit.position + normal * 0.05 if normal.y >= 0.5 else _project_to_floor(hit.position + normal * 0.22)
			s.vel = v
			s.shatter = true
			s.contact = hit
			s.impact = 0.0
			s.floor_n = normal
			return s
		if inward > 0.0 and (not s.rolling or normal.y <= 0.6):
			var floor_hit := normal.y > 0.6
			var friction := GRENADE_TANG_FRICTION * (1.0 if floor_hit else 0.5)
			v = v.slide(normal) * (1.0 - friction) + normal * inward * (GRENADE_REST_FLOOR if floor_hit else GRENADE_REST_WALL)
			next = hit.position + normal * r
			s.contact = hit
			s.impact = inward
			s.bounces += 1
			if floor_hit and v.dot(normal) < 1.0:
				s.rolling = true
				s.floor_n = normal
				v = v.slide(normal)
	if s.rolling and space:
		n = s.floor_n
		var support := space.intersect_ray(PhysicsRayQueryParameters3D.create(next + n * 0.15, next - n * (r + 0.22), 1, [get_rid()]))
		if support.is_empty() or support.normal.y < 0.6:
			s.rolling = false
		else:
			s.floor_n = support.normal
			next = support.position + support.normal * r
			if v.length() < 0.05 and gravity.slide(support.normal).length() < 2.0:
				v = Vector3.ZERO
				s.rest = true
				s.rolling = false
	s.pos = next
	s.vel = v
	return s


## Ease the long axis onto the contact plane during the last stretch of the roll.
func _grenade_settle_pose(node: Node3D, n: Vector3, max_angle: float) -> void:
	var b := node.global_basis
	var flat := b.y - n * b.y.dot(n)
	if flat.length_squared() < 1e-6:
		flat = b.x - n * b.x.dot(n)
	if flat.length_squared() < 1e-6:
		return
	flat = flat.normalized()
	if b.y.angle_to(flat) > 0.01:
		node.global_basis = _rotate_basis_toward(b, b.y, flat, max_angle).orthonormalized()


static func _rotate_basis_toward(b: Basis, from: Vector3, to: Vector3, max_ang: float) -> Basis:
	var c := from.cross(to)
	var a := from.angle_to(to)
	if a < 0.0001 or c.length_squared() < 1e-10:
		return b
	return Basis(c.normalized(), minf(a, max_ang)) * b


static func _grenade_spin(node: Node3D, ang: Vector3, delta: float) -> void:
	var w := ang.length()
	if w > 0.001:
		node.global_basis = (Basis(ang / w, w * delta) * node.global_basis).orthonormalized()


func _grenade_impact_sfx(g: Dictionary, hit: Dictionary, impact: float) -> void:
	if impact <= 1.3 or float(g.get("snd_cd", 0.0)) > 0.0:
		return
	g["snd_cd"] = 0.07
	var k := clampf((impact - 1.3) / 9.0, 0.0, 1.0)
	var vol := lerpf(-17.0, -1.0, sqrt(k))
	var pitch := randf_range(0.92, 1.08) * lerpf(1.06, 0.94, k) * (1.08 if str(g["type"]) == "shock" else 1.0)
	var at: Vector3 = hit.position
	var surface := _contact_surface(hit.collider, at, hit.normal)
	var cue := _sfx_grenade_bounce
	if surface in ["snow", "wood", "carpet"]:
		var takes: Array = _sfx_steps.get("wood" if surface == "wood" else "snow", [])
		if not takes.is_empty():
			cue = takes.pick_random()
		pitch *= 0.86 if surface == "wood" else 0.78
		vol -= 3.0
	elif surface == "metal":
		pitch *= 1.18
	if cue:
		_play_world_oneshot(cue, at, vol, pitch, 4.0, 40.0)
	elif sfx_casing and not _sfx_shell_clink.is_empty():
		sfx_casing.stream = _sfx_shell_clink[0]
		sfx_casing.pitch_scale = 0.62
		sfx_casing.play()


## Live flight / rest FX: frag fuze smoke + ember, Molotov rag embers, shock capacitor strobe + spark ticks.
func _update_grenade_flight_fx(g: Dictionary, node: Node3D, delta: float) -> void:
	var g_type := str(g["type"])
	var web := OS.has_feature("web")
	var t := float(g["age"])
	g["fx_t"] = float(g.get("fx_t", 0.0)) - delta
	var emit := float(g["fx_t"]) <= 0.0
	var gvel: Vector3 = g.get("vel", Vector3.ZERO)
	if g_type == "frag":
		var em := g.get("ember") as Node3D
		var top := node.global_position
		if em != null:
			em.scale = Vector3.ONE * (0.40 + 0.35 * randf())
			top = em.global_position
		if emit:
			g["fx_t"] = randf_range(0.10, 0.16) if web else randf_range(0.045, 0.075)
			var drift := gvel * -0.06 + Vector3(randf_range(-0.08, 0.08), randf_range(0.18, 0.34), randf_range(-0.08, 0.08))
			_spawn_gfx_part("fuze_smoke", top, drift, randf_range(0.8, 1.2), randf_range(0.7, 1.0))
			if randf() < 0.3:
				_spawn_gfx_part("spark_fire", top, Vector3(randf_range(-0.6, 0.6), randf_range(0.3, 1.0), randf_range(-0.6, 0.6)), randf_range(0.12, 0.25), 0.45)
	elif g_type == "molotov":
		var fl := g.get("flame") as Node3D
		if emit and fl != null:
			g["fx_t"] = randf_range(0.10, 0.16) if web else randf_range(0.035, 0.06)
			var ev := gvel * -0.06 + Vector3(randf_range(-0.35, 0.35), randf_range(0.4, 1.2), randf_range(-0.35, 0.35))
			_spawn_flame_ember(fl.global_position + Vector3(0.0, 0.05, 0.0), ev, randf_range(0.5, 1.0))
		var gl := g.get("glow") as OmniLight3D
		if gl != null:
			gl.light_energy = 1.25 + 0.35 * sin(t * 27.0) + randf_range(-0.12, 0.12)
	elif g_type == "shock":
		# Capacitor charge pulse quickens as the fuse runs down
		var fuse_k := clampf(t / maxf(float(g["fuse"]), 0.1), 0.0, 1.0)
		var pulse := 0.5 + 0.5 * sin(t * TAU * lerpf(4.0, 14.0, fuse_k))
		var bm := g.get("band_mat") as ShaderMaterial
		if bm:
			bm.set_shader_parameter("axis_origin", node.global_position)
			bm.set_shader_parameter("axis_dir", node.global_basis.y.normalized())
			bm.set_shader_parameter("glow", lerpf(0.9, 2.4, pulse) * (0.85 + 0.15 * randf()))
			bm.set_shader_parameter("t_anim", t)
		var gl := g.get("glow") as OmniLight3D
		if gl != null:
			gl.light_energy = lerpf(0.6, 1.9, pulse)
		if emit:
			g["fx_t"] = randf_range(0.12, 0.20) if web else randf_range(0.05, 0.10)
			var sv := Vector3(randf_range(-1.0, 1.0), randf_range(-0.2, 1.0), randf_range(-1.0, 1.0)).normalized() * randf_range(0.8, 2.2) - gvel * 0.05
			_spawn_gfx_part("spark_shock", node.global_position + node.global_basis.y * GRENADE_SHOCK_BAND_H, sv, randf_range(0.10, 0.22), 0.55)


func _detonate_grenade(g: Dictionary) -> void:
	var g_type := str(g["type"])
	var pos: Vector3 = (g["node"] as Node3D).global_position
	if g_type == "frag":
		_detonate_frag(pos)
	elif g_type == "molotov":
		var tv: Vector3 = g.get("vel", Vector3.ZERO)
		_detonate_molotov(pos, tv)
	elif g_type == "shock":
		_detonate_shock(pos)


## M67 shrapnel damage: 340 at ground zero easing to 255 at the 4.8 m lethal core edge, then inverse-square to ~58 at 9.5 m.
static func _frag_damage_at(d: float) -> float:
	if d <= FRAG_CORE_RADIUS:
		var u := d / FRAG_CORE_RADIUS
		return FRAG_CORE_DMG - 85.0 * u * u
	var v := clampf((d - FRAG_CORE_RADIUS) / (FRAG_RADIUS - FRAG_CORE_RADIUS), 0.0, 1.0)
	return 255.0 / (1.0 + 3.397 * v * v)


func _detonate_frag(pos: Vector3) -> void:
	var floor_p := _project_to_floor(pos)
	var grounded := pos.y - floor_p.y <= 1.2
	var dist_p := global_position.distance_to(pos)
	var kick := 1.0 - smoothstep(0.0, 14.0, dist_p)
	trauma = minf(1.0, trauma + lerpf(0.05, 0.9, kick))
	if kick > 0.0:
		var local := global_basis.orthonormalized().inverse() * (pos - global_position).normalized()
		hit_pitch_kick += (0.07 - local.z * 0.035) * kick
		hit_roll_kick -= (0.055 * local.x + 0.012) * kick
		recoil_fov = minf(recoil_fov, -3.6 * kick)
		_cam_spring_vel += Vector3(-local.x * 0.32, -0.46, 0.32) * kick
		_cam_spring_rot_vel += Vector3(1.02, -local.x * 0.62, -local.x * 0.9) * kick
		hit_glitch = maxf(hit_glitch, 0.20 * kick)
		hit_ca_boost = maxf(hit_ca_boost, 0.014 * kick)
	if dist_p < 10.5:
		# Concussion: ~0.43 at 7 m (low-pass sweeps to ~1.35 kHz, ringing ears, a hard shove of the lens), full inside 2 m
		var conc := clampf(1.0 - pow(dist_p / 10.5, 1.4), 0.0, 1.0)
		_start_concussion(conc)
		trauma = minf(1.0, trauma + 0.55 * conc)
		_cam_spring_rot_vel += Vector3(0.55, randf_range(-0.3, 0.3), randf_range(-0.45, 0.45)) * conc
	if _sfx_frag_explode:
		_play_world_oneshot(_sfx_frag_explode, pos + Vector3(0.0, 0.3, 0.0), 1.5 - BLAST_TRIM_DB, randf_range(0.95, 1.04), 14.0, 160.0, DETONATION_MAX_DB)
	elif sfx_gun and _weapon_audio.size() > 2 and _weapon_audio[2]:
		_play_gun_sfx(_weapon_audio[2], 0.56)
	if _sfx_frag_debris and grounded:
		# Falling dirt, gravel and shrapnel pattering back down a beat after the crack
		# (clustered frags: each debris patter still pending ducks this one like the cracks themselves, same cap)
		var deb_live := 0
		for ds_p: Dictionary in _delayed_sfx:
			if ds_p.get("st") == _sfx_frag_debris and float(ds_p["t"]) > 0.22 - BLAST_DUCK_WINDOW:
				deb_live += 1
		_delayed_sfx.append({"t": 0.22, "st": _sfx_frag_debris, "pos": floor_p + Vector3(0.0, 0.4, 0.0), "vol": -BLAST_TRIM_DB - minf(BLAST_DUCK_CAP_DB, BLAST_DUCK_DB * float(deb_live)), "pitch": randf_range(0.95, 1.05), "unit": 9.0, "max": 70.0})
	for z_raw in ZombieAI._all_zombies.duplicate():
		if not is_instance_valid(z_raw):
			continue
		var z := z_raw as ZombieAI
		if z == null or z.dead:
			continue
		var d := z.global_position.distance_to(pos)
		if d > FRAG_RADIUS or absf(z.global_position.y - pos.y) > 3.2 or not _has_aoe_los(pos, z.global_position):
			continue
		var zc := z.global_position + Vector3(0.0, 1.0, 0.0)
		var dir := (zc - pos).normalized()
		var dmg := _frag_damage_at(d)
		var falloff := clampf(dmg / FRAG_CORE_DMG, 0.0, 1.0)
		z.prime_blast_death(dir, falloff)
		var close := d <= FRAG_DISMEMBER_RADIUS
		var hits: Array = [{"zone": "CHEST", "pos": zc, "dir": dir, "dmg": dmg * (0.78 if close else 1.0), "dist": d}]
		if close and randf() < lerpf(0.9, 0.35, d / FRAG_DISMEMBER_RADIUS):
			# Close blast: the limb facing ground zero takes a shrapnel slug heavy enough to tear it off
			var zb := z.global_transform.basis
			var sgn := 1.0 if zb.x.dot(-dir) > 0.0 else -1.0
			var legs := pos.y < z.global_position.y + 0.6 and randf() < 0.65
			var zone := ("LEG" if legs else "ARM") + ("_R" if sgn > 0.0 else "_L")
			var lpos := z.global_position + Vector3(0.0, 0.45 if legs else 1.25, 0.0) + zb.x.normalized() * sgn * (0.14 if legs else 0.30)
			hits.append({"zone": zone, "pos": lpos, "dir": dir, "dmg": dmg * 0.36, "dist": d})
		var res := z.apply_shot(hits, 2)
		if not bool(res.get("corpse_hit", false)):
			emit_signal("hit_confirmed", bool(res.get("headshot", false)), bool(res.get("killed", false)))
		if is_instance_valid(z) and not z.dead:
			var flat := Vector3(dir.x, 0.0, dir.z)
			flat = flat.normalized() if flat.length_squared() > 0.0004 else Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)).normalized()
			if d <= FRAG_KNOCKDOWN_RADIUS:
				var downed := z.enter_knockdown(flat)
				z.apply_knockback(flat * lerpf(9.5, 5.0, d / FRAG_KNOCKDOWN_RADIUS))
				if not downed:
					z.apply_blast_stagger(0.85, flat)
			else:
				z.apply_knockback(flat * lerpf(5.5, 2.5, inverse_lerp(FRAG_KNOCKDOWN_RADIUS, FRAG_RADIUS, d)))
				z.apply_blast_stagger(0.45, flat)
	# Self-damage only from your own grenade at close range (take_damage respects god_mode)
	if dist_p <= FRAG_SELF_RADIUS and absf(global_position.y - pos.y) <= 3.0 and _has_aoe_los(pos, global_position):
		# Measured from the torso, with a lethal core: a frag going off within 0.6 m of the chest (cooked to zero in
		# the hand) deals the full FRAG_SELF_MAX, i.e. kills an unarmoured player; one at your feet nearly does
		var d_chest := (global_position + Vector3(0.0, 1.1, 0.0)).distance_to(pos)
		var sk := 1.0 - clampf((d_chest - 0.6) / (FRAG_SELF_RADIUS - 0.6), 0.0, 1.0)
		take_blast_damage(clampf(FRAG_SELF_MAX * pow(sk, 1.25), 8.0, FRAG_SELF_MAX), pos, "YOUR OWN FRAG GRENADE")
	_spawn_frag_blast(pos, floor_p, grounded)
	if grounded:
		_spawn_crater(floor_p, 3.8)
	_broadcast_blast(pos, FRAG_RADIUS)
	emit_player_noise(pos, NOISE_EXPLOSION, "explosion")


func _detonate_molotov(pos: Vector3, throw_vel: Vector3) -> void:
	var web := OS.has_feature("web")
	var fp := _project_to_floor(pos)
	var dist_p := global_position.distance_to(fp)
	trauma = minf(1.0, trauma + clampf(1.0 - dist_p / 14.0, 0.08, 0.45))
	if _sfx_molotov_shatter:
		_play_world_oneshot(_sfx_molotov_shatter, fp + Vector3(0.0, 0.2, 0.0), 2.0 - BLAST_TRIM_DB, randf_range(0.95, 1.05), 8.0, 70.0, BLAST_MAX_DB)
	elif sfx_gun and _weapon_audio.size() > 2 and _weapon_audio[2]:
		_play_gun_sfx(_weapon_audio[2], 0.78)
	# 0.22 s ignition flash, flying glass and burning fuel droplets
	_spawn_flash(fp + Vector3(0.0, 0.5, 0.0), Color(1.0, 0.62, 0.22), 10.0, 0.22, 9.0)
	# Fuel splash flashes over into a rolling fireball for half a second before the pool settles in
	_spawn_hazard_pool("frag_flash", fp + Vector3(0.0, _floor_fx_local_y(fp, Vector3.ZERO), 0.0), 0.6, 2.6, false, true)
	for _k in range(8 if web else 22):
		var gd := Vector3(randf_range(-1.0, 1.0), randf_range(0.2, 1.0), randf_range(-1.0, 1.0)).normalized()
		_spawn_gfx_part("glass", fp + Vector3(0.0, 0.12, 0.0), gd * randf_range(2.0, 6.5), randf_range(0.35, 0.8), randf_range(0.6, 1.1), fp.y)
	for _k in range(6 if web else 16):
		var ev := Vector3(randf_range(-3.2, 3.2), randf_range(1.2, 4.2), randf_range(-3.2, 3.2))
		_spawn_flame_ember(fp + Vector3(randf_range(-0.2, 0.2), 0.15, randf_range(-0.2, 0.2)), ev, randf_range(0.5, 1.2))
	_spawn_hazard_pool("fire", fp, MOLOTOV_DUR, MOLOTOV_RADIUS)
	_spawn_molotov_satellites(fp, throw_vel)
	# Splash ignition: soaked in burning fuel. The scald never finishes a zombie by itself, the fire takes
	# the kill a tick later (charred death + burn-kill scoring).
	for z_raw in ZombieAI._all_zombies.duplicate():
		if not is_instance_valid(z_raw):
			continue
		var z := z_raw as ZombieAI
		if z == null or z.dead:
			continue
		if z.global_position.distance_to(fp) > MOLOTOV_SPLASH_RADIUS or absf(z.global_position.y - fp.y) > 2.4 or not _has_aoe_los(fp, z.global_position):
			continue
		z.apply_burn(5.0, 36.0)
		var splash := minf(45.0, z.health - 1.0)
		if splash > 0.0:
			z.apply_status_damage(splash)
	_broadcast_blast(fp, 3.6)
	emit_player_noise(fp, NOISE_MOLOTOV, "fire")


## Organic multi-lobe gasoline splatter: 3 smaller burning pockets thrown on along the bottle's travel,
## each pulled back from any wall so the flames never poke through it. WebGL2 throws one wider merged pocket
## down the line of travel instead: each fire pool is several stacked alpha layers, and 4 overlapping pools
## spike fill-rate on the frame they ignite.
func _spawn_molotov_satellites(center: Vector3, throw_vel: Vector3) -> void:
	var space := get_world_3d().direct_space_state
	var fwd := Vector3(throw_vel.x, 0.0, throw_vel.z)
	var base_ang := atan2(fwd.z, fwd.x) if fwd.length_squared() > 0.25 else randf() * TAU
	var web := OS.has_feature("web")
	for k in ([1] if web else [0, 1, 2]):
		var ang := base_ang + (float(k) - 1.0) * randf_range(0.7, 1.15) + randf_range(-0.25, 0.25)
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var dist := randf_range(2.0, 2.8) if web else randf_range(1.6, 3.2)
		var sr := randf_range(2.6, 3.0) if web else randf_range(1.9, 2.4)
		var from := center + Vector3(0.0, 0.3, 0.0)
		if space:
			var h := _wall_ray(space, from, from + dir * (dist + sr * 0.45))
			if not h.is_empty():
				dist = from.distance_to(h["position"] as Vector3) - sr * 0.45
				if dist < 0.5:
					continue
		var fp := _project_to_floor(from + dir * dist)
		if absf(fp.y - center.y) > 1.4:
			continue
		_spawn_hazard_pool("fire", fp, randf_range(7.5, 9.0), sr, false, true)


func _detonate_shock(pos: Vector3) -> void:
	var fp := _project_to_floor(pos)
	var dist_p := global_position.distance_to(fp)
	# Bodycam EMP static
	if dist_p <= 8.5:
		var k := 1.0 - dist_p / 8.5
		hit_glitch = maxf(hit_glitch, lerpf(0.04, 0.23, k))
		trauma = minf(1.0, trauma + lerpf(0.15, 0.6, k))
		hit_ca_boost = maxf(hit_ca_boost, 0.012 * k)
	if _sfx_shock_detonate:
		_play_world_oneshot(_sfx_shock_detonate, fp + Vector3(0.0, 0.3, 0.0), 3.0 - BLAST_TRIM_DB, randf_range(0.97, 1.03), 10.0, 90.0, DETONATION_MAX_DB)
	elif sfx_gun and _weapon_audio.size() > 2 and _weapon_audio[2]:
		_play_gun_sfx(_weapon_audio[2], 1.35)
	_spawn_shock_field(fp)
	emit_player_noise(fp, NOISE_SHOCK, "shock")


## Loading-screen pipeline warm-up: builds every grenade / shock FX material in front of the camera for a frame
## (frag core flash, dust, crater, debris; shock canister band, electric_field corona, EMP dome,
## lightning ribbons and sparks) so the first live throw never compiles a shader mid-fight. Silent: no blast SFX,
## the arc loop is stopped. Pair with clear_grenade_fx_warmup().
func warm_grenade_fx(center: Vector3) -> void:
	var fp := _project_to_floor(center + Vector3(0.0, 0.5, 0.0))
	_spawn_frag_blast(fp + Vector3(0.0, 0.25, 0.0), fp, true)
	_spawn_crater(fp, 3.8)
	_spawn_hazard_pool("fire", fp + Vector3(-0.6, 0.0, 0.0), 4.0, 2.6, false, false)
	_spawn_gfx_part("glass", fp + Vector3(0.0, 0.4, 0.0), Vector3.ZERO, 0.5, 1.0, fp.y)
	_spawn_gfx_part("fuze_smoke", fp + Vector3(0.0, 0.4, 0.0), Vector3.ZERO, 0.5, 1.0, fp.y)
	_spawn_streak("fire", fp + Vector3(0.0, 0.5, 0.0), Vector3(3.0, 1.0, 0.0), 0.5, 0.02, fp.y)
	_spawn_streak("dirt", fp + Vector3(0.0, 0.5, 0.0), Vector3(-3.0, 1.0, 0.0), 0.5, 0.03, fp.y)
	_draw_streaks()
	_spawn_shock_field(fp + Vector3(0.8, 0.0, 0.0), true)
	# Hold-to-aim arc + landing ring and the pooled charcoal soot compile here, never on the first live throw / spray
	if camera != null:
		_ensure_grenade_arc()
		var wp := PackedVector3Array([fp + Vector3(-0.5, 0.6, 0.0), fp + Vector3(0.0, 0.9, 0.0), fp + Vector3(0.5, 0.6, 0.0)])
		_draw_grenade_arc(wp, fp, Vector3.UP, 1.0)
		_grenade_arc_mi.visible = true
	_spawn_soot(fp + Vector3(0.0, 0.8, 0.0), Vector3.ZERO, 0.5, 1.0)
	# Also warm grenade viewmodel + shock-band overlay so the first grenade throw never compiles a shader mid-fight!
	if is_instance_valid(_grenade_vm_root):
		_grenade_vm_root.visible = true
		if _grenade_vm_shock_mat:
			_grenade_vm_shock_mat.set_shader_parameter("glow", 1.0)
	for h: Dictionary in _hazards:
		var arc := h.get("arc") as AudioStreamPlayer3D
		if arc != null and is_instance_valid(arc):
			arc.stop()
		var crk := h.get("crackle") as AudioStreamPlayer3D
		if crk != null and is_instance_valid(crk):
			crk.stop()
		if str(h.get("kind", "")) == "shock":
			# Draw the lightning ribbons this very frame (their material compiles on first draw)
			h["fade"] = 1.0
			_add_lightning_bolt_warm(h)


func _add_lightning_bolt_warm(h: Dictionary) -> void:
	var mesh := h.get("bolt_mesh") as ImmediateMesh
	if mesh == null or camera == null:
		return
	var tip: Vector3 = h["emitter"]
	var bolts: Array = []
	_add_lightning_bolt(bolts, tip, tip + Vector3(1.2, -0.2, 0.4), 0.02, 1.0, 1, 0.1, tip.y - 0.3)
	_rebuild_lightning_bolts(mesh, camera.global_position, bolts)


func clear_grenade_fx_warmup() -> void:
	var i := _hazards.size() - 1
	while i >= 0:
		var h: Dictionary = _hazards[i]
		if str(h.get("kind", "")) in ["frag_blast", "crater", "shock", "flash", "fire", "frag_flash"]:
			_recycle_floor_cards(h)
			if is_instance_valid(h.get("node")):
				(h["node"] as Node).queue_free()
			_hazards.remove_at(i)
		i -= 1
	if is_instance_valid(_grenade_vm_root):
		_grenade_vm_root.visible = false
		if _grenade_vm_shock_mat:
			_grenade_vm_shock_mat.set_shader_parameter("glow", 0.0)
	if is_instance_valid(_grenade_arc_mi):
		_grenade_arc_mi.visible = false
	_soot_reset()
	_clear_scorches()
	if is_instance_valid(_fx_flash_light):
		_fx_flash_light.light_energy = 0.0
		_fx_flash_dur = 0.0
	# The warm-up frag also lit the pooled room spot (energy 46): leave it dark, or the lobby is floodlit until the first live blast
	if is_instance_valid(_fx_flash_spot):
		_fx_flash_spot.light_energy = 0.0
	_fx_flash_spot_peak = 0.0
	if is_instance_valid(_pool_fire_light):
		_pool_fire_light.light_energy = 0.0
		_pool_fire_e = 0.0
	for gp: Dictionary in _gfx_parts:
		if is_instance_valid(gp.get("node")):
			(gp["node"] as Node).queue_free()
	_gfx_parts.clear()
	_streaks.clear()
	if _streak_mesh:
		_streak_mesh.clear_surfaces()


## True when the floor under `p` is the courtyard / forest snowfield (its visual surface is displaced in the shader).
func _is_snow_floor(p: Vector3) -> bool:
	if not is_inside_tree():
		return false
	var space := get_world_3d().direct_space_state
	if space == null:
		return false
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0.0, 0.6, 0.0), p - Vector3(0.0, 1.5, 0.0), 1)
	q.exclude = [get_rid()]
	var h := space.intersect_ray(q)
	if h.is_empty():
		return false
	var col = h.get("collider")
	return col is Object and is_instance_valid(col) and (col as Object).has_meta(&"surface") and str((col as Object).get_meta(&"surface")) == "snow"


## CPU estimate of the snow surface (WorldBuilder._snow_height_at; the drift hash differs from the GPU by ~0.1 m),
## or NAN when no world is available. Good enough to seat billboards; floor sheets displace on the GPU instead.
func _snow_surface_y(wx: float, wz: float) -> float:
	var gmw = game_manager.get("world") if game_manager else null
	if gmw == null or not is_instance_valid(gmw) or not (gmw as Object).has_method("_snow_height_at"):
		return NAN
	return float((gmw as Object).call("_snow_height_at", wx, wz))


## Floor FX sheet (blast ring, scorch, shock corona, fuel char). A flat plane sinks into the snowfield's drifts and
## ruts (only the low ruts showed through), so on snow the plane is subdivided and the material displaces every vertex
## onto the GPU snow surface (`snow_conform`, snow_height.gdshaderinc) - the CPU mirror is off by up to half a metre.
## Indoor floors are flat and keep a single quad. Callers give the instance `extra_cull_margin` for the displacement.
func _floor_fx_mesh(at: Vector3, size: float, mat: ShaderMaterial, lift := 0.07) -> PlaneMesh:
	var pm := PlaneMesh.new()
	pm.size = Vector2(size, size)
	var snow := _is_snow_floor(at)
	if mat:
		mat.set_shader_parameter("snow_conform", 1.0 if snow else 0.0)
		mat.set_shader_parameter("conform_lift", lift)
	if snow:
		var step := 0.5 if OS.has_feature("web") else 0.22
		var n := clampi(int(ceil(size / step)), 4, 96)
		pm.subdivide_width = n - 1
		pm.subdivide_depth = n - 1
	return pm


## Snow-aware ground height under a horizontal offset from a floor FX root, relative to the root (0 indoors).
func _floor_fx_local_y(root_pos: Vector3, off: Vector3) -> float:
	if not _is_snow_floor(root_pos):
		return 0.0
	var sy := _snow_surface_y(root_pos.x + off.x, root_pos.z + off.z)
	if is_nan(sy):
		return 0.0
	return clampf(sy - root_pos.y, -0.6, 0.6)


## Free floor distance around `center` (horizontal rays at knee height), for clipping floor FX against walls.
func _wall_clearance(center: Vector3, max_d: float, rays: int = 8) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(rays)
	out.fill(max_d)
	var space := get_world_3d().direct_space_state
	if space == null:
		return out
	var from := center + Vector3(0.0, 0.3, 0.0)
	for k in range(rays):
		var a := TAU * float(k) / float(rays)
		var h := _wall_ray(space, from, from + Vector3(cos(a), 0.0, sin(a)) * max_d)
		if not h.is_empty():
			out[k] = from.distance_to(h["position"] as Vector3)
	return out


## Horizontal wall probe that looks past the snowfield heightfield: a drift rising above knee height is ground the
## floor FX follow (see _floor_fx_mesh), not a wall to clip against.
func _wall_ray(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	var excl: Array[RID] = [get_rid()]
	for _i in range(2):
		var q := PhysicsRayQueryParameters3D.create(from, to, 1)
		q.exclude = excl
		var h := space.intersect_ray(q)
		if h.is_empty():
			return h
		var col = h.get("collider")
		if col is Object and is_instance_valid(col) and (col as Object).has_meta(&"surface") and str((col as Object).get_meta(&"surface")) == "snow":
			excl.append(h["rid"] as RID)
			continue
		return h
	return {}


static func _min_of(arr: PackedFloat32Array, fallback: float) -> float:
	var m := fallback
	for v in arr:
		m = minf(m, v)
	return m


func _play_world_oneshot(st: AudioStream, at: Vector3, vol_db := 0.0, pitch := 1.0, unit := 6.0, max_d := 60.0, max_db := 6.0) -> void:
	if st == null or not is_inside_tree():
		return
	var cap := 6 if OS.has_feature("web") else 12
	var j := _grenade_sfx_nodes.size() - 1
	while j >= 0:
		if not is_instance_valid(_grenade_sfx_nodes[j]):
			_grenade_sfx_nodes.remove_at(j)
		j -= 1
	while _grenade_sfx_nodes.size() >= cap:
		var old: AudioStreamPlayer3D = _grenade_sfx_nodes.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	var pl := AudioStreamPlayer3D.new()
	if not OS.has_feature("web"):
		pl.bus = ROOM_BUS
		if is_instance_valid(camera) and camera.global_position.distance_squared_to(at) > 0.16:
			var start := at.move_toward(camera.global_position, 0.08)
			var ray := PhysicsRayQueryParameters3D.create(start, camera.global_position, 1, [get_rid()])
			if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				pl.bus = OCCLUDED_BUS
	pl.stream = st
	pl.unit_size = unit
	pl.max_distance = max_d
	var start_delay := 0.0
	if max_db <= BLAST_MAX_DB + 0.01:
		# a detonation (they ride the trimmed blast clamps): duck it against blasts still ringing, and duck those
		var now_ms := Time.get_ticks_msec()
		var k := _blast_recent.size() - 1
		while k >= 0:
			var ent: Array = _blast_recent[k]
			if now_ms - int(ent[0]) > int(BLAST_DUCK_WINDOW * 1000.0) or not is_instance_valid(ent[1]):
				_blast_recent.remove_at(k)
			k -= 1
		var n_live := _blast_recent.size()
		if n_live > 0:
			# only the newcomer is ducked (the lead blast and earlier ones keep their level): a bigger cluster is louder
			var duck := minf(BLAST_DUCK_CAP_DB, BLAST_DUCK_DB * float(n_live))
			vol_db -= duck
			max_db -= duck
			for ent: Array in _blast_recent:
				if now_ms - int(ent[0]) < 60:
					# never start sample-locked to a blast still in its attack: identical cracks begun in the same frame
					# added almost coherently (+9.5 dB) whenever their random pitches landed close together
					start_delay += randf_range(0.006, 0.020)
		_blast_recent.append([now_ms, pl])
	pl.volume_db = vol_db
	pl.max_db = max_db
	pl.pitch_scale = pitch
	pl.attenuation_filter_cutoff_hz = 12000.0
	_fx_parent().add_child(pl)
	pl.global_position = at
	pl.finished.connect(pl.queue_free)
	if start_delay > 0.0:
		get_tree().create_timer(start_delay).timeout.connect(func() -> void:
			if is_instance_valid(pl):
				pl.play())
	else:
		pl.play()
	_grenade_sfx_nodes.append(pl)


# ---------------------------------------------------------------------------------------------------------------
# Blast / shock FX building blocks
# ---------------------------------------------------------------------------------------------------------------

const _SHOCK_DOME_SHADER_CODE := """
shader_type spatial;
render_mode blend_add, depth_draw_never, unshaded, shadows_disabled, cull_disabled, fog_disabled;
uniform float fade = 1.0;
uniform vec3 tint : source_color = vec3(0.45, 0.85, 1.0);
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
varying vec3 shell;
varying float shell_face;
void vertex() {
	shell = VERTEX / max(length(VERTEX), 0.0001);
	shell_face = NORMAL.y;
}
void fragment() {
	// SphereMesh closes a hemisphere with a coplanar disc. The discharge climbs the shell only.
	if (shell_face < -0.25 || shell.y < 0.045) { discard; }
	float depth = texture(scene_depth, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	depth = depth * 2.0 - 1.0;
#endif
	vec4 receiver = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float clearance = VERTEX.z - receiver.z / max(receiver.w, 0.00001);
	vec3 p = shell * 8.0;
	float drift = TIME * 6.0;
	float cell = sin(p.x * 1.8 + sin(p.y * 1.7 + drift)) + sin(p.z * 2.3 - p.y + drift * 0.53);
	float filaments = smoothstep(0.26, 1.12, cell) * (0.55 + 0.45 * sin(p.y * 5.0 + cell * 4.0));
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.7);
	float mask = fade * (rim * 0.48 + 0.035) * pow(filaments, 1.7) * smoothstep(0.02, 0.68, clearance);
	ALBEDO = tint * mask;
	ALPHA = sqrt(mask);
}
"""


static func _get_shock_dome_shader() -> Shader:
	if _shock_dome_shader == null:
		_shock_dome_shader = Shader.new()
		_shock_dome_shader.code = _SHOCK_DOME_SHADER_CODE
	return _shock_dome_shader


static func _get_electric_field_shader() -> Shader:
	if _electric_field_shader == null and ResourceLoader.exists("res://shaders/electric_field.gdshader"):
		_electric_field_shader = load("res://shaders/electric_field.gdshader") as Shader
	return _electric_field_shader


static func _make_glow_sprite_mat(cols: PackedColorArray, tint: Color) -> StandardMaterial3D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.18, 0.45, 1.0])
	grad.colors = cols
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 32
	gt.height = 32
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.disable_receive_shadows = true
	m.disable_fog = true
	m.albedo_texture = gt
	m.albedo_color = tint
	return m


func _ensure_grenade_fx_assets() -> void:
	_ensure_fire_fx_assets()
	if _shock_spark_mesh == null:
		_shock_spark_mesh = QuadMesh.new()
		_shock_spark_mesh.size = Vector2(0.05, 0.05)
		_shock_spark_mesh.material = _make_glow_sprite_mat(PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(0.62, 0.92, 1.0, 0.95), Color(0.20, 0.62, 1.0, 0.45), Color(0.05, 0.25, 1.0, 0.0)]), Color(0.75, 0.95, 1.0, 1.0))
	if _glass_glint_mesh == null:
		_glass_glint_mesh = QuadMesh.new()
		_glass_glint_mesh.size = Vector2(0.03, 0.03)
		_glass_glint_mesh.material = _make_glow_sprite_mat(PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(0.92, 0.90, 0.80, 0.8), Color(0.70, 0.62, 0.45, 0.3), Color(0.5, 0.4, 0.3, 0.0)]), Color(0.95, 0.92, 0.85, 0.85))
	if _blast_flash_mesh == null:
		# White-hot thermal flash of the detonation (soft radial sprite, HDR so it blooms)
		_blast_flash_mesh = QuadMesh.new()
		_blast_flash_mesh.size = Vector2(1.0, 1.0)
		_blast_flash_mesh.material = _make_glow_sprite_mat(PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 0.92, 0.70, 0.85), Color(1.0, 0.55, 0.18, 0.30), Color(0.9, 0.3, 0.05, 0.0)]), Color(1.6, 1.45, 1.2, 1.0))
	if _streak_dirt_mat == null:
		# Flung soil / snow-crust clods: soft-edged dark streaks (alpha blended, never blocky meshes)
		var grad := Gradient.new()
		grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		grad.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.0), Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.0)])
		var gt := GradientTexture2D.new()
		gt.gradient = grad
		gt.width = 64
		gt.height = 4
		gt.fill_from = Vector2(0.0, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		_streak_dirt_mat = StandardMaterial3D.new()
		_streak_dirt_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_streak_dirt_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_streak_dirt_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_streak_dirt_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_streak_dirt_mat.vertex_color_use_as_albedo = true
		_streak_dirt_mat.disable_receive_shadows = true
		_streak_dirt_mat.albedo_texture = gt
	if _fuze_smoke_mesh == null and _smoke_wisp_tex != null:
		_fuze_smoke_mesh = QuadMesh.new()
		_fuze_smoke_mesh.size = Vector2(0.22, 0.22)
		var sm := StandardMaterial3D.new()
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		sm.billboard_keep_scale = true
		sm.disable_receive_shadows = true
		sm.albedo_texture = _smoke_wisp_tex
		sm.albedo_color = Color(0.66, 0.65, 0.63, 0.30)
		_fuze_smoke_mesh.material = sm


## Lightweight ballistic FX particle (sparks, shrapnel, glass, debris, fuze smoke). Freed on restart.
func _spawn_gfx_part(kind: String, pos: Vector3, vel: Vector3, dur: float, size: float = 1.0, floor_y: float = -INF) -> void:
	_ensure_grenade_fx_assets()
	var mesh: Mesh = null
	match kind:
		"spark_fire":
			mesh = _ember_mesh
		"spark_shock":
			mesh = _shock_spark_mesh
		"glass":
			mesh = _glass_glint_mesh
		"fuze_smoke":
			mesh = _fuze_smoke_mesh
		"wood_chip", "stone_chip", "snow_chip":
			if not _frag_chip_meshes.has(kind):
				var wedge := PrismMesh.new()
				wedge.left_to_right = 0.27
				wedge.size = Vector3(0.055, 0.036, 0.16 if kind == "wood_chip" else 0.082)
				var mat := StandardMaterial3D.new()
				mat.albedo_color = Color("4a3427") if kind == "wood_chip" else (Color("85827c") if kind == "snow_chip" else Color("514d47"))
				mat.roughness = 0.94
				wedge.material = mat
				_frag_chip_meshes[kind] = wedge
			mesh = _frag_chip_meshes[kind]
	if mesh == null or not is_inside_tree():
		return
	var cap := 60 if OS.has_feature("web") else 160
	while _gfx_parts.size() >= cap:
		var old: Dictionary = _gfx_parts.pop_front()
		if is_instance_valid(old.get("node")):
			(old["node"] as Node).queue_free()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.layers = 1
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fx_parent().add_child(mi)
	mi.global_position = pos
	mi.scale = Vector3.ONE * size
	_gfx_parts.append({
		"node": mi,
		"kind": kind,
		"vel": vel,
		"age": 0.0,
		"dur": maxf(dur, 0.05),
		"size": size,
		"base_scale": mi.scale,
		"floor_y": floor_y,
		"spin": Vector3(randf_range(-14.0, 14.0), randf_range(-14.0, 14.0), randf_range(-14.0, 14.0)),
		"seed": randf_range(0.0, TAU),
	})


## Motion-blurred ballistic streak: "fire" = incandescent shrapnel spark, "dirt" = flung soil / snow crust clod.
## Drawn as camera-facing soft ribbons along the velocity (one shared ImmediateMesh), freed on restart.
func _spawn_streak(kind: String, pos: Vector3, vel: Vector3, dur: float, width: float, floor_y: float = -INF) -> void:
	var cap := 40 if OS.has_feature("web") else 120
	while _streaks.size() >= cap:
		_streaks.pop_front()
	_streaks.append({"kind": kind, "pos": pos, "vel": vel, "age": 0.0, "dur": maxf(dur, 0.05), "w": width, "floor_y": floor_y, "rest": false})


func _update_streaks(delta: float) -> void:
	if _streaks.is_empty():
		if _streak_mesh:
			_streak_mesh.clear_surfaces()
		return
	var i := _streaks.size() - 1
	while i >= 0:
		var st: Dictionary = _streaks[i]
		st["age"] = float(st["age"]) + delta
		if float(st["age"]) >= float(st["dur"]):
			_streaks.remove_at(i)
			i -= 1
			continue
		var vel: Vector3 = st["vel"]
		var fire := str(st["kind"]) == "fire"
		vel.y -= (7.5 if fire else 9.8) * delta
		vel *= exp(-delta * (1.1 if fire else 0.45))
		var pos: Vector3 = st["pos"] + vel * delta
		var fy := float(st["floor_y"])
		if fy > -1e20 and pos.y < fy + 0.02 and vel.y < 0.0:
			pos.y = fy + 0.02
			if fire:
				vel = Vector3(vel.x * 0.45, -vel.y * 0.3, vel.z * 0.45)
			else:
				# a clod lands and stays: no bounce, it just settles out of sight
				vel = Vector3.ZERO
				st["rest"] = true
				st["dur"] = minf(float(st["dur"]), float(st["age"]) + 0.25)
		st["pos"] = pos
		st["vel"] = vel
		i -= 1
	_draw_streaks()


func _draw_streaks() -> void:
	if camera == null or not is_inside_tree():
		return
	if _streak_mi == null or not is_instance_valid(_streak_mi):
		_streak_mesh = ImmediateMesh.new()
		_streak_mi = MeshInstance3D.new()
		_streak_mi.name = "BlastStreaks"
		_streak_mi.mesh = _streak_mesh
		_streak_mi.top_level = true
		_streak_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_streak_mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		_streak_mi.extra_cull_margin = 16.0
		_fx_parent().add_child(_streak_mi)
		_streak_mi.global_transform = Transform3D.IDENTITY
	_ensure_grenade_fx_assets()
	_streak_mesh.clear_surfaces()
	var cam_pos := camera.global_position
	for pass_i in range(2):
		var want_fire := pass_i == 0
		var any := false
		for st: Dictionary in _streaks:
			if (str(st["kind"]) == "fire") == want_fire:
				any = true
				break
		if not any:
			continue
		_streak_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _ensure_lightning_mat() if want_fire else _streak_dirt_mat)
		for st: Dictionary in _streaks:
			if (str(st["kind"]) == "fire") != want_fire:
				continue
			var u := float(st["age"]) / float(st["dur"])
			var head: Vector3 = st["pos"]
			var vel: Vector3 = st["vel"]
			var tail := head - vel * (clampf(float(st.dur) * 0.038, 0.006, 0.019) if want_fire else 0.05)
			if head.distance_squared_to(tail) < 0.0016:
				tail = head - (vel.normalized() if vel.length_squared() > 0.0001 else Vector3.UP) * 0.04
			var col: Color
			var w := float(st["w"])
			if want_fire:
				# white-hot -> orange -> dull red as the fragment cools
				col = Color(1.0, 0.67, 0.30).lerp(Color(0.86, 0.21, 0.035), clampf(u * 1.6, 0.0, 1.0))
				col.a = 1.0 - u * u
			else:
				col = Color(0.075, 0.062, 0.052, 0.88 * (1.0 - smoothstep(0.7, 1.0, u)))
				if bool(st["rest"]):
					w *= 0.6
			var side := (head - tail).cross(cam_pos - head)
			if side.length_squared() < 1e-10:
				continue
			side = side.normalized() * w
			_streak_mesh.surface_set_color(col)
			_streak_mesh.surface_set_uv(Vector2(0.0, 0.5))
			_streak_mesh.surface_add_vertex(tail - side * 0.4)
			_streak_mesh.surface_set_uv(Vector2(1.0, 0.5))
			_streak_mesh.surface_add_vertex(tail + side * 0.4)
			_streak_mesh.surface_set_uv(Vector2(1.0, 0.5))
			_streak_mesh.surface_add_vertex(head + side)
			_streak_mesh.surface_set_uv(Vector2(0.0, 0.5))
			_streak_mesh.surface_add_vertex(tail - side * 0.4)
			_streak_mesh.surface_set_uv(Vector2(1.0, 0.5))
			_streak_mesh.surface_add_vertex(head + side)
			_streak_mesh.surface_set_uv(Vector2(0.0, 0.5))
			_streak_mesh.surface_add_vertex(head - side)
		_streak_mesh.surface_end()


func _update_gfx_parts(delta: float) -> void:
	if _gfx_parts.is_empty():
		return
	var i := _gfx_parts.size() - 1
	while i >= 0:
		var p: Dictionary = _gfx_parts[i]
		var nv = p.get("node")
		p["age"] = float(p["age"]) + delta
		var dur := float(p["dur"])
		if not is_instance_valid(nv) or float(p["age"]) >= dur:
			if is_instance_valid(nv):
				(nv as Node).queue_free()
			_gfx_parts.remove_at(i)
			i -= 1
			continue
		var node := nv as MeshInstance3D
		var u := float(p["age"]) / dur
		var kind := str(p["kind"])
		var vel: Vector3 = p["vel"]
		if kind == "fuze_smoke":
			vel *= exp(-delta * 1.4)
			vel.y += 0.25 * delta
		elif kind == "spark_shock":
			vel.y -= 6.5 * delta
			vel *= exp(-delta * 1.6)
		else:
			vel.y -= 9.8 * delta
			vel *= exp(-delta * 0.8)
		var pos := node.global_position + vel * delta
		var fy := float(p["floor_y"])
		if kind != "fuze_smoke" and fy > -1e20 and pos.y < fy + 0.012 and vel.y < 0.0:
			pos.y = fy + 0.012
			vel.y = -vel.y * 0.38
			vel.x *= 0.55
			vel.z *= 0.55
		node.global_position = pos
		p["vel"] = vel
		if kind.ends_with("_chip"):
			if pos.y > fy + 0.018:
				node.rotation += (p.spin as Vector3) * delta
			node.scale = (p.base_scale as Vector3) * (1.0 - 0.98 * smoothstep(0.75, 1.0, u))
		elif kind == "fuze_smoke":
			node.scale = Vector3.ONE * (float(p["size"]) * (1.0 + 2.6 * u))
			node.transparency = clampf(0.25 + 0.75 * u, 0.0, 1.0)
		else:
			var flick := 0.75 + 0.25 * sin(float(p["age"]) * 47.0 + float(p["seed"]))
			node.scale = Vector3.ONE * (float(p["size"]) * (1.0 - u * u) * flick + 0.001)
			node.transparency = clampf(smoothstep(0.55, 1.0, u), 0.0, 0.98)
		i -= 1


func _pulse_fx_flash_light(pos: Vector3, col: Color, peak: float, dur: float, rng: float, room_spot: float = 0.0) -> void:
	if not is_instance_valid(_fx_flash_light):
		return
	_fx_flash_light.global_position = pos
	_fx_flash_light.light_color = col
	_fx_flash_light.light_energy = peak
	_fx_flash_light.omni_range = clampf(rng, 4.0, 14.0)
	_fx_flash_peak = peak
	_fx_flash_dur = maxf(dur, 0.08)
	_fx_flash_age = 0.0
	_fx_flash_spot_peak = 0.0
	if room_spot <= 0.0 and is_instance_valid(_fx_flash_spot):
		_fx_flash_spot.light_energy = 0.0
	if room_spot > 0.0 and is_instance_valid(_fx_flash_spot):
		# hung under the ceiling over the blast, shining down and out over the whole room
		var lift := 3.2
		var space := get_world_3d().direct_space_state
		if space:
			var cq := PhysicsRayQueryParameters3D.create(pos, pos + Vector3(0.0, 3.5, 0.0), 1)
			cq.exclude = [get_rid()]
			var ch := space.intersect_ray(cq)
			if not ch.is_empty():
				lift = maxf(0.6, (ch["position"] as Vector3).y - pos.y - 0.2)
		_fx_flash_spot.global_position = pos + Vector3(0.0, lift, 0.0)
		_fx_flash_spot.light_color = col
		_fx_flash_spot_peak = room_spot
		_fx_flash_spot.light_energy = room_spot


## Generic short light-only flash hazard (Molotov ignition, etc.). Uses pooled flash light on gl_compatibility (zero shader compile!).
func _spawn_flash(pos: Vector3, col: Color, peak: float, dur: float, rng: float) -> void:
	if _is_compat_renderer:
		_pulse_fx_flash_light(pos, col, peak, dur, rng)
		return
	var root_n := Node3D.new()
	root_n.position = pos
	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = peak
	light.omni_range = rng
	light.shadow_enabled = false
	light.light_cull_mask = 0xFFFFD
	light.light_volumetric_fog_energy = 0.0
	light.light_bake_mode = Light3D.BAKE_DISABLED
	root_n.add_child(light)
	_fx_parent().add_child(root_n)
	_hazards.append({"node": root_n, "light": light, "kind": "flash", "pos": pos, "radius": 0.0, "age": 0.0, "dur": maxf(dur, 0.05), "tick": 0.0, "peak": peak})


## Organic scorched blast crater: slow 18 s fade, no hard circle edge, shrunk near walls so it never shows through them.
const CRATER_DUR := 180.0
const CRATER_CAP := 8

func _spawn_crater(fp: Vector3, size: float) -> void:
	if _blast_scorch_shader == null:
		_blast_scorch_shader = load("res://shaders/blast_scorch.gdshader") as Shader
	if _blast_scorch_shader == null:
		return
	var clear := _min_of(_wall_clearance(fp, size * 0.5, 8), size * 0.5)
	var sz := clampf(2.0 * (clear + 0.3), 1.2, size)
	var root_n := Node3D.new()
	var support := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(fp + Vector3.UP * 0.22, fp - Vector3.UP * 0.30, 1))
	var normal: Vector3 = support.get("normal", Vector3.UP)
	# The lobby boards rise 19 mm above their collider; parquet blocks vary a few mm more.
	root_n.position = fp + normal * 0.042
	# Only tilt onto real slopes: a near-flat collider normal off a board seam would cut the scar into the parquet.
	if not _is_snow_floor(fp) and normal.y > 0.3 and normal.y < 0.985:
		root_n.basis = Basis(Quaternion(Vector3.UP, normal))
	var mat := ShaderMaterial.new()
	mat.shader = _blast_scorch_shader
	mat.set_shader_parameter("fade_alpha", 1.0)
	mat.set_shader_parameter("size_m", sz)
	mat.set_shader_parameter("seed", randf_range(0.0, 50.0))
	var yaw_c := randf() * TAU
	var mi := MeshInstance3D.new()
	mi.mesh = _floor_fx_mesh(root_n.position, sz, mat, 0.06)
	mi.material_override = mat
	mi.extra_cull_margin = 1.0
	mi.rotation.y = yaw_c
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_n.add_child(mi)
	_add_crater_debris(root_n, fp, normal, support.get("collider"), sz)
	_fx_parent().add_child(root_n)
	# Blast scars and their debris stay for the whole wave (CRATER_DUR, fading over the last 10 %); only the newest
	# CRATER_CAP are kept, the oldest one is retired when another lands
	var live: Array[int] = []
	for hi in range(_hazards.size()):
		if str(_hazards[hi].get("kind", "")) == "crater":
			live.append(hi)
	while live.size() >= CRATER_CAP:
		var oi: int = live.pop_front()
		var old: Dictionary = _hazards[oi]
		if is_instance_valid(old.get("node")):
			(old["node"] as Node).queue_free()
		_hazards.remove_at(oi)
		for k in range(live.size()):
			live[k] -= 1
	_hazards.append({"node": root_n, "light": null, "kind": "crater", "pos": fp, "radius": 0.0, "age": 0.0, "dur": CRATER_DUR, "tick": 0.0, "char_mat": mat})


## 10-14 blast-torn fragments resting round the scar for its whole life: purpose-built PBR chips
## (tools/build_blast_debris.py -> debris_blast_chips.glb): jagged plaster / screed / concrete chunks with flat
## fracture facets, and splintered, charred floorboard pieces. One MultiMesh per chip shape.
const BLAST_DEBRIS_GLB := "res://assets/models/debris_blast_chips.glb"
static var _crater_debris_meshes: Dictionary = {}

func _crater_debris_mesh_set(kind: String) -> Array:
	if _crater_debris_meshes.is_empty():
		var stone: Array = []
		var wood: Array = []
		if ResourceLoader.exists(BLAST_DEBRIS_GLB):
			var ps := load(BLAST_DEBRIS_GLB) as PackedScene
			if ps:
				var inst := ps.instantiate()
				for mn in inst.find_children("*", "MeshInstance3D", true, false):
					var mi := mn as MeshInstance3D
					var nm := str(mi.name) + str(mi.get_parent().name)
					if "Wood" in nm:
						wood.append(mi.mesh)
					else:
						stone.append(mi.mesh)
				inst.free()
		_crater_debris_meshes["stone"] = stone
		_crater_debris_meshes["wood"] = wood
	return _crater_debris_meshes.get(kind, [])


func _add_crater_debris(root_n: Node3D, fp: Vector3, normal: Vector3, collider: Object, sz: float) -> void:
	if _is_snow_floor(fp):
		return
	var surf := _contact_surface(collider, fp, normal)
	var main_set := _crater_debris_mesh_set("wood" if surf == "wood" else "stone")
	var other_set := _crater_debris_mesh_set("stone" if surf == "wood" else "wood")
	if main_set.is_empty():
		return
	var lite := OS.has_feature("web") or _is_compat_renderer
	var count := randi_range(9, 11) if lite else randi_range(12, 14)
	# per shape: the transforms of its pieces (mostly the floor's own material, a few from the walls / the other one)
	var per: Dictionary = {}
	for i in range(count):
		var from_other := not other_set.is_empty() and randf() < 0.22
		var m: Mesh = (other_set if from_other else main_set)[randi() % (other_set.size() if from_other else main_set.size())]
		var ab := m.get_aabb()
		var ang := TAU * (float(i) + randf_range(-0.4, 0.4)) / float(count)
		# heavier chunks stop near the seat, small chips are flung out to the scar's edge
		var sc := randf_range(0.85, 1.45)
		var r := sz * 0.5 * clampf(randf_range(0.28, 1.0) * (1.40 - 0.45 * sc), 0.22, 1.05)
		# lying on a broad face: random yaw, a small rock / pitch so no two rest the same way
		var b := Basis(Vector3.UP, randf() * TAU) * Basis(Vector3.RIGHT, randf_range(-0.22, 0.22)) * Basis(Vector3.FORWARD, randf_range(-0.22, 0.22))
		b = b.scaled(Vector3.ONE * sc)
		# seated on the floor: the root sits 42 mm above the boards, the piece's lowest point touches them
		var y := -0.040 - ab.position.y * sc * 0.82
		if not per.has(m):
			per[m] = []
		(per[m] as Array).append(Transform3D(b, Vector3(cos(ang) * r, y, sin(ang) * r)))
	for m: Mesh in per.keys():
		var xs: Array = per[m]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m
		mm.instance_count = xs.size()
		for k in range(xs.size()):
			mm.set_instance_transform(k, xs[k])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "BlastDebris"
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.layers = 1
		root_n.add_child(mmi)


## A floor-level dust skirt expands first. Slower eddies carry the charcoal column upward.
func _spawn_frag_blast(pos: Vector3, floor_p: Vector3, grounded: bool) -> void:
	_ensure_grenade_fx_assets()
	var lite := _is_compat_renderer or OS.has_feature("web")
	var root_n := Node3D.new()
	root_n.name = "FragBlast"
	_fx_parent().add_child(root_n)
	root_n.global_position = pos
	var light: OmniLight3D
	if lite:
		# (0.16 s so a 30 fps WebGL2 frame always catches the room lit; the spot is what reaches the whole lobby)
		_pulse_fx_flash_light(pos + Vector3.UP * 0.30, Color(1.0, 0.91, 0.75), 21.0, 0.16, 14.0, 46.0)
	else:
		light = OmniLight3D.new()
		light.position.y = 0.30
		light.light_color = Color(1.0, 0.92, 0.78)
		light.light_energy = 27.0
		light.omni_range = 16.0
		light.shadow_enabled = false
		light.light_cull_mask = 0xFFFFD
		light.light_volumetric_fog_energy = 0.6
		light.light_bake_mode = Light3D.BAKE_DISABLED
		root_n.add_child(light)
	var flash := MeshInstance3D.new()
	flash.name = "CoreFlash"
	flash.mesh = _blast_flash_mesh
	flash.position.y = 0.16
	flash.scale = Vector3(3.0, 2.0, 1.0)
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_n.add_child(flash)
	if _frag_dust_material == null:
		_frag_dust_material = ShaderMaterial.new()
		_frag_dust_material.shader = load("res://shaders/frag_dust.gdshader")
		_frag_dust_material.set_shader_parameter("billow", load("res://assets/textures/soot_billow.png"))
		_frag_dust_material.set_shader_parameter("noise_map", load("res://assets/textures/fire_noise_256.png"))
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	var quad := QuadMesh.new()
	quad.material = _frag_dust_material
	batch.mesh = quad
	var skirt_count := (8 if lite else 12) if grounded else 0
	var column_count := 9 if lite else 15
	batch.instance_count = skirt_count + column_count
	batch.custom_aabb = AABB(Vector3(-7.0, -2.0, -7.0), Vector3(14.0, 10.0, 14.0))
	var dust := MultiMeshInstance3D.new()
	dust.name = "BlastDust"
	dust.multimesh = batch
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_n.add_child(dust)
	var lobes: Array[Dictionary] = []
	for i in batch.instance_count:
		var low := i < skirt_count
		var angle := TAU * (float(i) / maxi(skirt_count, 1) + randf_range(-0.045, 0.045)) if low else randf() * TAU
		var dir := Vector3(cos(angle), 0.0, sin(angle))
		var base := dir * randf_range(0.03, 0.33) + Vector3.UP * (floor_p.y - pos.y + 0.16 if low else randf_range(0.05, 0.36))
		var height_fraction := float(i - skirt_count) / maxf(float(column_count - 1), 1.0)
		var rise := randf_range(0.12, 0.50) if low else (0.12 + 3.7 * height_fraction)
		var drift := dir * (randf_range(1.3, 3.4) if low else randf_range(0.15, 0.95)) + Vector3.UP * rise
		lobes.append({"base": base, "drift": drift, "width": randf_range(1.9, 3.7), "low": low, "seed": randf(),
			"delay": randf_range(0.0, 0.055) if low else randf_range(0.0, 0.22),
			"life": randf_range(0.80, 1.55) if low else randf_range(2.45, 3.85)})
	for i in (9 if lite else 15):
		var dir := Vector3(randf_range(-1.0, 1.0), randf_range(0.05, 1.05), randf_range(-1.0, 1.0)).normalized()
		var start := pos + Vector3.UP * 0.14 + dir * randf_range(0.03, 0.30)
		_spawn_streak("fire", start, dir * randf_range(5.0, 18.0), randf_range(0.13, 0.48), randf_range(0.009, 0.022), floor_p.y)
	if grounded:
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(floor_p + Vector3.UP * 0.25, floor_p - Vector3.UP * 0.40, 1))
		var surface := _contact_surface(hit.get("collider"), floor_p, Vector3.UP)
		var chip := "wood_chip" if surface == "wood" else ("snow_chip" if surface == "snow" else "stone_chip")
		for i in (12 if lite else 22):
			var dir := Vector3(randf_range(-1.0, 1.0), randf_range(0.3, 1.35), randf_range(-1.0, 1.0)).normalized()
			_spawn_gfx_part(chip, floor_p + Vector3.UP * 0.10, dir * randf_range(3.0, 10.0), randf_range(0.55, 1.9), randf_range(0.45, 1.7), floor_p.y)
	var h := {"node": root_n, "kind": "frag_blast", "pos": pos, "age": 0.0, "dur": 3.9, "tick": 0.0,
		"radius": FRAG_RADIUS, "light": light, "flash": flash, "dust": batch, "lobes": lobes}
	_hazards.append(h)
	_update_frag_blast(h, 0.0)


func _update_frag_blast(h: Dictionary, age: float) -> void:
	var flash: MeshInstance3D = h.flash
	flash.visible = age < 0.045
	if flash.visible:
		flash.scale = Vector3(3.1, 2.15, 1.0) * (1.0 - 0.92 * smoothstep(0.012, 0.045, age))
	var light := h.light as OmniLight3D
	if light:
		light.light_energy = 27.0 * (1.0 - smoothstep(0.012, 0.045, age)) + 1.5 * exp(-age * 8.0)
	var batch: MultiMesh = h.dust
	for i in batch.instance_count:
		var l: Dictionary = h.lobes[i]
		var t := maxf(age - float(l.delay), 0.0)
		var u := clampf(t / float(l.life), 0.0, 1.0)
		var low := bool(l.low)
		var spread := 1.0 - exp(-t * (5.3 if low else 0.95))
		var center: Vector3 = l.base + l.drift * spread
		center.x += 0.18 * t * t if not low else 0.0
		var width := lerpf(0.75, float(l.width), 1.0 - exp(-t * (5.0 if low else 2.4)))
		var scale3 := Vector3(width, width * (0.35 if low else 0.98), 1.0)
		var alpha := (0.65 if low else 0.79) * (1.0 - smoothstep(0.36 if low else 0.56, 1.0, u))
		alpha *= smoothstep(-0.06, 0.06, age - float(l.delay))
		batch.set_instance_transform(i, Transform3D(Basis.from_scale(scale3), center))
		batch.set_instance_custom_data(i, Color(float(l.seed), u, alpha, maxf(0.0, 1.0 - age / 0.11)))


func _build_shock_canister() -> Node3D:
	var path := "res://assets/models/weapon_grenade_shock.glb"
	if not ResourceLoader.exists(path):
		return null
	if not _grenade_scene_cache.has(path):
		_grenade_scene_cache[path] = load(path)
	var pk := _grenade_scene_cache[path] as PackedScene
	if pk == null:
		return null
	var inst := pk.instantiate() as Node3D
	if inst == null:
		return null
	var web := OS.has_feature("web")
	for mn in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := mn as MeshInstance3D
		mi.layers = 1
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if web else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var bb := _grenade_local_aabb("shock", inst)
	var seat := Node3D.new()
	seat.name = "ShockCanister"
	if bb.size.y > 0.01:
		# Stand it upright with its base flat on the floor and its axis over ground zero
		var c := bb.get_center()
		inst.position = Vector3(-c.x, -bb.position.y, -c.z)
	seat.add_child(inst)
	var bm := ShaderMaterial.new()
	bm.shader = _get_shock_band_shader()
	bm.set_shader_parameter("band_h", GRENADE_SHOCK_BAND_H)
	bm.set_shader_parameter("glow", 1.5)
	bm.set_shader_parameter("axis_dir", Vector3.UP)
	for mn in inst.find_children("*", "MeshInstance3D", true, false):
		(mn as MeshInstance3D).material_overlay = bm
	seat.set_meta(&"band_mat", bm)
	seat.set_meta(&"inst", inst)
	seat.set_meta(&"top", bb.size.y if bb.size.y > 0.01 else 0.225)
	return seat


## Shock grenade active field: seated canister, EMP flash + plasma dome, organic floor corona, spatial arc loop
## and live branched lightning into every zombie it holds (plus chain arcs between them).
func _spawn_shock_field(fp: Vector3, warmup := false) -> void:
	_ensure_grenade_fx_assets()
	var web := OS.has_feature("web")
	var rad := SHOCK_RADIUS
	var root_n := Node3D.new()
	root_n.name = "ShockField"
	root_n.position = fp
	var tip_h := 0.24
	var band_mat: ShaderMaterial = null
	var can_inst: Node3D = null
	var can := _build_shock_canister()
	if can != null:
		can.rotation.y = randf() * TAU
		root_n.add_child(can)
		tip_h = float(can.get_meta(&"top", 0.225)) + 0.015
		band_mat = can.get_meta(&"band_mat") as ShaderMaterial
		can_inst = can.get_meta(&"inst") as Node3D
	var light: OmniLight3D = null
	if _is_compat_renderer:
		_pulse_fx_flash_light(fp + Vector3(0.0, tip_h + 0.25, 0.0), Color(0.42, 0.84, 1.0), 8.0, 0.68, rad * 1.35)
	else:
		light = OmniLight3D.new()
		light.position = Vector3(0.0, tip_h + 0.25, 0.0)
		light.light_color = Color(0.42, 0.84, 1.0)
		light.light_energy = 16.0
		light.omni_range = rad * 1.45
		light.omni_attenuation = 1.2
		light.shadow_enabled = false
		light.light_cull_mask = 0xFFFFD
		light.light_volumetric_fog_energy = 0.0
		light.light_bake_mode = Light3D.BAKE_DISABLED
		root_n.add_child(light)
	var field_mat: ShaderMaterial = null
	var fs := _get_electric_field_shader()
	if fs != null:
		var half := rad * 2.15 * 0.5
		field_mat = ShaderMaterial.new()
		field_mat.shader = fs
		field_mat.set_shader_parameter("seed", randf_range(0.0, 100.0))
		field_mat.set_shader_parameter("fade_alpha", 1.0)
		field_mat.set_shader_parameter("pulse_strength", 1.12)
		field_mat.set_shader_parameter("impact_ring", 0.0)
		var ray_n := 8 if (web or _is_compat_renderer) else 16
		var clr := _wall_clearance(fp, half, ray_n)
		var clip := PackedFloat32Array()
		for k in range(16):
			var v: float = clr[k >> 1] if ray_n == 8 else clr[k]
			clip.append(clampf((v + 0.08) / half, 0.05, 1.2))
		field_mat.set_shader_parameter("clip_r", clip)
		field_mat.set_shader_parameter("clip_on", 1.0)
		var fmi := MeshInstance3D.new()
		fmi.name = "ElectricField"
		fmi.mesh = _floor_fx_mesh(fp, rad * 2.15, field_mat, 0.08)
		fmi.material_override = field_mat
		fmi.extra_cull_margin = 1.0
		fmi.position.y = 0.025
		fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root_n.add_child(fmi)
	var dome_mat := ShaderMaterial.new()
	dome_mat.shader = _get_shock_dome_shader()
	dome_mat.set_shader_parameter("fade", 1.0)
	if _shock_dome_mesh == null:
		_shock_dome_mesh = SphereMesh.new()
		_shock_dome_mesh.radius = 1.0
		_shock_dome_mesh.height = 1.0
		_shock_dome_mesh.is_hemisphere = true
		_shock_dome_mesh.radial_segments = 20 if (web or _is_compat_renderer) else 32
		_shock_dome_mesh.rings = 8 if (web or _is_compat_renderer) else 12
	var dome := MeshInstance3D.new()
	dome.name = "EmpDome"
	dome.mesh = _shock_dome_mesh
	dome.material_override = dome_mat
	dome.scale = Vector3.ONE * 0.25
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_n.add_child(dome)
	var bolt_mesh := ImmediateMesh.new()
	var bolt_mi := MeshInstance3D.new()
	bolt_mi.name = "Lightning"
	bolt_mi.mesh = bolt_mesh
	bolt_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bolt_mi.top_level = true
	root_n.add_child(bolt_mi)
	var arc: AudioStreamPlayer3D = null
	if _sfx_shock_arc != null:
		var voices := 0
		for hh: Dictionary in _hazards:
			if is_instance_valid(hh.get("arc")):
				voices += 1
		if voices < (1 if web else 2):
			if _sfx_shock_arc_loop == null:
				_sfx_shock_arc_loop = _make_loop_stream(_sfx_shock_arc)
			arc = AudioStreamPlayer3D.new()
			arc.stream = _sfx_shock_arc_loop
			arc.unit_size = 4.5
			arc.max_distance = 30.0
			arc.volume_db = -5.0 - BLAST_TRIM_DB
			arc.pitch_scale = randf_range(0.96, 1.04)
			arc.position = Vector3(0.0, tip_h, 0.0)
			root_n.add_child(arc)
	_fx_parent().add_child(root_n)
	bolt_mi.global_transform = Transform3D.IDENTITY
	if arc:
		arc.play(randf_range(0.0, 1.5))
	var tip := fp + Vector3(0.0, tip_h, 0.0)
	for _k in range(12 if web else 34):
		var d := Vector3(randf_range(-1.0, 1.0), randf_range(0.15, 1.1), randf_range(-1.0, 1.0)).normalized()
		_spawn_gfx_part("spark_shock", tip, d * randf_range(3.5, 10.5), randf_range(0.35, 0.95), randf_range(0.7, 1.3), fp.y)
	var h := {
		"node": root_n,
		"light": light,
		"kind": "shock",
		"pos": fp,
		"radius": rad,
		"age": 0.0,
		"dur": SHOCK_DUR,
		"tick": 0.0,
		"fade": 1.0,
		"emitter": tip,
		"field_mat": field_mat,
		"dome": dome,
		"dome_mat": dome_mat,
		"band_mat": band_mat,
		"can_inst": can_inst,
		"bolt_mesh": bolt_mesh,
		"bolt_t": randf_range(0.06, 0.09),
		"arc": arc,
		"locked": [],
		"chains": [],
	}
	_hazards.append(h)
	if warmup:
		return # loading-screen pipeline warm-up: materials only, nobody gets shocked
	_shock_pulse(h)
	_shock_refresh_bolts(h)


func _update_shock_field(h: Dictionary, delta: float, age: float, fade: float) -> void:
	var web := OS.has_feature("web")
	var rad := float(h["radius"])
	h["fade"] = fade
	var u_ring := clampf(age / 0.32, 0.0, 1.0)
	var crackle := 0.75 + 0.25 * randf()
	var fm := h.get("field_mat") as ShaderMaterial
	if fm:
		fm.set_shader_parameter("impact_ring", 1.0 - (1.0 - u_ring) * (1.0 - u_ring))
		fm.set_shader_parameter("fade_alpha", fade)
		fm.set_shader_parameter("pulse_strength", (0.70 + 0.24 * crackle) * (1.0 + 0.38 * (1.0 - u_ring)))
	var dome := h.get("dome") as MeshInstance3D
	if dome != null:
		dome.visible = age < 0.42
		if dome.visible:
			dome.scale = Vector3.ONE * lerpf(0.25, rad, 1.0 - pow(1.0 - u_ring, 2.4))
			var dm := h.get("dome_mat") as ShaderMaterial
			if dm:
				dm.set_shader_parameter("fade", pow(1.0 - clampf(age / 0.42, 0.0, 1.0), 1.6))
	var light := h.get("light") as OmniLight3D
	if light != null:
		if age < 0.12:
			light.visible = true
			light.light_energy = lerpf(10.0, 3.0, age / 0.12)
		elif web:
			# WebGL2 per-object light budget: only the detonation flash gets a dynamic light
			light.visible = false
		else:
			light.light_energy = (3.0 + 2.6 * crackle * crackle) * fade
	var bm := h.get("band_mat") as ShaderMaterial
	var ci := h.get("can_inst") as Node3D
	if bm and ci != null:
		bm.set_shader_parameter("axis_origin", ci.global_position)
		bm.set_shader_parameter("axis_dir", Vector3.UP)
		bm.set_shader_parameter("glow", (1.1 + 1.6 * crackle) * maxf(fade, 0.15))
		bm.set_shader_parameter("t_anim", age)
	var arc := h.get("arc") as AudioStreamPlayer3D
	if arc != null:
		arc.volume_db = lerpf(-32.0, -5.0 - BLAST_TRIM_DB, fade)
	h["bolt_t"] = float(h.get("bolt_t", 0.0)) - delta
	if float(h["bolt_t"]) <= 0.0:
		h["bolt_t"] = randf_range(0.06, 0.09)
		_shock_refresh_bolts(h)
	h["tick"] = float(h["tick"]) + delta
	if float(h["tick"]) >= 0.30:
		h["tick"] = 0.0
		if fade > 0.05:
			_shock_pulse(h)


## Zombies the field holds (LOS inside the 7.2 m radius), plus up to 2 chain-lightning jumps per held zombie
## onto fresh zombies within 3.2 m of it.
func _shock_pulse(h: Dictionary) -> void:
	var pos: Vector3 = h["pos"]
	var rad := float(h["radius"])
	var locked: Array = []
	var taken := {}
	var all: Array = ZombieAI._all_zombies.duplicate()
	for z_raw in all:
		if not is_instance_valid(z_raw):
			continue
		var z := z_raw as ZombieAI
		if z == null or z.dead:
			continue
		if z.global_position.distance_to(pos) > rad or absf(z.global_position.y - pos.y) > 2.4:
			continue
		if not _has_aoe_los(pos, z.global_position):
			continue
		locked.append(z)
		taken[z.get_instance_id()] = true
		_zombie_apply_shock(z, 2.8, pos, false)
	var chains: Array = []
	var space := get_world_3d().direct_space_state
	for zf_raw in locked:
		if not is_instance_valid(zf_raw):
			continue
		var zf := zf_raw as ZombieAI
		var a := _shock_anchor(zf)
		var cnt := 0
		for z_raw in all:
			if cnt >= 2:
				break
			if not is_instance_valid(z_raw):
				continue
			var z2 := z_raw as ZombieAI
			if z2 == null or z2.dead or taken.has(z2.get_instance_id()):
				continue
			if z2.global_position.distance_to(zf.global_position) > SHOCK_CHAIN_RADIUS:
				continue
			var b := _shock_anchor(z2)
			if space:
				var q := PhysicsRayQueryParameters3D.create(a, b, 1)
				q.exclude = [get_rid()]
				if not space.intersect_ray(q).is_empty():
					continue
			taken[z2.get_instance_id()] = true
			chains.append([zf, z2])
			_zombie_apply_shock(z2, 2.4, zf.global_position, true)
			cnt += 1
	h["locked"] = locked
	h["chains"] = chains


func _zombie_apply_shock(z: ZombieAI, dur: float, src: Vector3, chain: bool) -> void:
	if z.get_method_argument_count(&"apply_shock") >= 3:
		z.call(&"apply_shock", dur, src, chain)
	else:
		z.call(&"apply_shock", dur)


func _shock_anchor(z: ZombieAI) -> Vector3:
	if z.has_method("get_shock_anchor_pos"):
		var v = z.call("get_shock_anchor_pos")
		if v is Vector3:
			return v
	return z.global_position + Vector3(0.0, 1.1, 0.0)


func _shock_refresh_bolts(h: Dictionary) -> void:
	var mesh := h.get("bolt_mesh") as ImmediateMesh
	if mesh == null:
		return
	var fade := float(h.get("fade", 1.0))
	if fade <= 0.03 or camera == null:
		mesh.clear_surfaces()
		return
	var web := OS.has_feature("web")
	var pos: Vector3 = h["pos"]
	var tip: Vector3 = h["emitter"]
	var rad := float(h["radius"])
	var space := get_world_3d().direct_space_state
	var bolts: Array = []
	var floor_y := pos.y + 0.03
	# 1) Ambient strikes out to the field perimeter (stopped by walls, sparking where they hit)
	var n_amb := randi_range(2, 3) if web else randi_range(4, 6)
	n_amb = maxi(1, int(round(float(n_amb) * clampf(fade * 1.6, 0.0, 1.0))))
	var spark_budget := 1 if web else 3
	for _k in range(n_amb):
		var ang := randf() * TAU
		var d := rad * randf_range(0.45, 1.0) * lerpf(0.6, 1.0, fade)
		var target := pos + Vector3(cos(ang) * d, 0.02, sin(ang) * d)
		var struck := false
		if space:
			var q := PhysicsRayQueryParameters3D.create(tip, target, 1)
			q.exclude = [get_rid()]
			var hh := space.intersect_ray(q)
			if not hh.is_empty():
				target = hh["position"] as Vector3
				struck = true
		if not struck:
			var fpp := _project_to_floor(target + Vector3(0.0, 0.6, 0.0))
			if absf(fpp.y - pos.y) < 1.5:
				target = fpp
		_add_lightning_bolt(bolts, tip, target, 0.016, randf_range(0.55, 1.0), 1 if web else 2, d * 0.10, floor_y)
		if spark_budget > 0 and randf() < 0.6:
			spark_budget -= 1
			for _s in range(2):
				_spawn_gfx_part("spark_shock", target + Vector3(0.0, 0.03, 0.0), Vector3(randf_range(-1.6, 1.6), randf_range(0.8, 2.6), randf_range(-1.6, 1.6)), randf_range(0.15, 0.35), randf_range(0.6, 1.0), target.y)
	# 2) Lock-on bolts into every held zombie
	for zr in h.get("locked", []):
		if not is_instance_valid(zr):
			continue
		var z := zr as ZombieAI
		if z == null or z.dead:
			continue
		_add_lightning_bolt(bolts, tip, _shock_anchor(z), 0.024, randf_range(0.85, 1.0), 1, 0.25, floor_y)
	# 3) Chain arcs zombie -> zombie
	for pr in h.get("chains", []):
		var pa: Array = pr
		if pa.size() < 2 or not is_instance_valid(pa[0]) or not is_instance_valid(pa[1]):
			continue
		var za := pa[0] as ZombieAI
		var zb := pa[1] as ZombieAI
		if za == null or zb == null or zb.dead:
			continue
		_add_lightning_bolt(bolts, _shock_anchor(za), _shock_anchor(zb), 0.02, randf_range(0.7, 1.0), 1, 0.1, floor_y)
	var k_fade := maxf(fade, 0.25)
	for b: Dictionary in bolts:
		b["a"] = float(b["a"]) * k_fade
	_rebuild_lightning_bolts(mesh, camera.global_position, bolts)


## Jagged lightning path: recursive midpoint displacement perpendicular to the strike axis, with an optional arch
## and a floor clamp so ground strikes crawl over the floor instead of through it.
static func _lightning_path(a: Vector3, b: Vector3, jag: float, levels: int, arch: float, floor_y: float) -> PackedVector3Array:
	var pts := PackedVector3Array([a, b])
	var seg_len := a.distance_to(b)
	var axis := (b - a) / seg_len if seg_len > 0.0001 else Vector3.UP
	var disp := seg_len * jag
	for _l in range(levels):
		var nxt := PackedVector3Array()
		for k in range(pts.size() - 1):
			var p0 := pts[k]
			var p1 := pts[k + 1]
			nxt.append(p0)
			var off := Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0))
			off -= axis * off.dot(axis)
			nxt.append((p0 + p1) * 0.5 + off * disp)
		nxt.append(pts[pts.size() - 1])
		pts = nxt
		disp *= 0.55
	var n := pts.size()
	for k in range(1, n - 1):
		var p := pts[k]
		p.y += sin(float(k) / float(n - 1) * PI) * arch
		if p.y < floor_y:
			p.y = floor_y
		pts[k] = p
	return pts


static func _add_lightning_bolt(bolts: Array, a: Vector3, b: Vector3, w: float, inten: float, forks: int, arch: float, floor_y: float) -> void:
	var dist := a.distance_to(b)
	if dist < 0.05:
		return
	var levels := 5 if dist > 4.0 else (4 if dist > 1.2 else 3)
	var pts := _lightning_path(a, b, 0.14, levels, arch, floor_y)
	bolts.append({"pts": pts, "w": w, "a": inten})
	var n := pts.size()
	if n < 4:
		return
	for _f in range(forks):
		if randf() > 0.65:
			continue
		var from := pts[randi_range(1, n - 3)]
		var rem := b - from
		var rl := rem.length()
		if rl < 0.2:
			continue
		var dir := (rem / rl + Vector3(randf_range(-0.9, 0.9), randf_range(-0.4, 0.7), randf_range(-0.9, 0.9))).normalized()
		var bpts := _lightning_path(from, from + dir * rl * randf_range(0.25, 0.5), 0.2, 3, 0.0, floor_y)
		bolts.append({"pts": bpts, "w": w * 0.55, "a": inten * 0.65})


static func _ensure_lightning_mat() -> StandardMaterial3D:
	if _bolt_mat == null:
		# Soft across-the-ribbon profile: transparent edges, hot centre line
		var grad := Gradient.new()
		grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		grad.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.0), Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.0)])
		var gt := GradientTexture2D.new()
		gt.gradient = grad
		gt.width = 64
		gt.height = 4
		gt.fill = GradientTexture2D.FILL_LINEAR
		gt.fill_from = Vector2(0.0, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		_bolt_mat = StandardMaterial3D.new()
		_bolt_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_bolt_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_bolt_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_bolt_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_bolt_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_bolt_mat.vertex_color_use_as_albedo = true
		_bolt_mat.disable_receive_shadows = true
		_bolt_mat.disable_fog = true
		_bolt_mat.albedo_texture = gt
	return _bolt_mat


## Camera-facing double-layer lightning ribbons (wide electric-cyan halo + thin white-hot core) into an ImmediateMesh.
## `bolts`: [{ "pts": PackedVector3Array (world), "w": half-width m, "a": intensity 0..1 }].
func _rebuild_lightning_bolts(mesh: ImmediateMesh, cam_pos: Vector3, bolts: Array) -> void:
	mesh.clear_surfaces()
	var any := false
	for b: Dictionary in bolts:
		if (b["pts"] as PackedVector3Array).size() >= 2:
			any = true
			break
	if not any:
		return
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _ensure_lightning_mat())
	for layer in range(2):
		var halo := layer == 0
		for b: Dictionary in bolts:
			var pts: PackedVector3Array = b["pts"]
			var n := pts.size()
			if n < 2:
				continue
			var w := float(b["w"]) * (4.5 if halo else 1.0)
			var inten := float(b["a"])
			var col := Color(0.25, 0.70, 1.0, 0.32 * inten) if halo else Color(0.86, 0.96, 1.0, inten)
			var prev_l := Vector3.ZERO
			var prev_r := Vector3.ZERO
			for k in range(n):
				var p := pts[k]
				var tng := pts[mini(k + 1, n - 1)] - pts[maxi(k - 1, 0)]
				var side := tng.cross(cam_pos - p)
				if side.length_squared() < 1e-10:
					side = Vector3.UP.cross(tng)
				if side.length_squared() < 1e-10:
					side = Vector3.RIGHT
				side = side.normalized() * w * (1.0 - 0.55 * float(k) / float(n - 1))
				var l := p - side
				var r := p + side
				if k > 0:
					mesh.surface_set_color(col)
					mesh.surface_set_uv(Vector2(0.0, 0.5))
					mesh.surface_add_vertex(prev_l)
					mesh.surface_set_uv(Vector2(1.0, 0.5))
					mesh.surface_add_vertex(prev_r)
					mesh.surface_set_uv(Vector2(1.0, 0.5))
					mesh.surface_add_vertex(r)
					mesh.surface_set_uv(Vector2(0.0, 0.5))
					mesh.surface_add_vertex(prev_l)
					mesh.surface_set_uv(Vector2(1.0, 0.5))
					mesh.surface_add_vertex(r)
					mesh.surface_set_uv(Vector2(0.0, 0.5))
					mesh.surface_add_vertex(l)
				prev_l = l
				prev_r = r
	mesh.surface_end()


func _ensure_fire_fx_assets() -> void:
	if _char_shader != null and _ember_mesh != null and _fire_shader != null:
		return
	if _fire_shader == null and ResourceLoader.exists("res://shaders/realistic_fire.gdshader"):
		_fire_shader = load("res://shaders/realistic_fire.gdshader") as Shader
		if _fire_shader and ResourceLoader.exists("res://assets/textures/fire_noise_256.png"):
			_fire_shader.set_default_texture_parameter(&"noise_tex", load("res://assets/textures/fire_noise_256.png") as Texture2D)
		# 32-frame (4 x 8) video plume for every rising flame that sets use_plume (pools, clinging napalm, burning
		# bodies). The file keeps its historical "_64" name.
		if _fire_shader and ResourceLoader.exists("res://assets/textures/fire_plume_sheet_64.png"):
			_fire_shader.set_default_texture_parameter(&"plume_tex", load("res://assets/textures/fire_plume_sheet_64.png") as Texture2D)
	if _smoke_wisp_tex == null and ResourceLoader.exists("res://assets/textures/gunsmoke_wisp.png"):
		_smoke_wisp_tex = load("res://assets/textures/gunsmoke_wisp.png") as Texture2D
	if _fire_plume_tex == null and ResourceLoader.exists("res://assets/textures/fire_plume_sheet.png"):
		_fire_plume_tex = load("res://assets/textures/fire_plume_sheet.png") as Texture2D
	if _napalm_puff_tex == null and ResourceLoader.exists("res://assets/textures/napalm_puff_sheet.png"):
		_napalm_puff_tex = load("res://assets/textures/napalm_puff_sheet.png") as Texture2D
	if _ember_mat == null:
		# Soft radial incandescent spark: white-hot pinpoint core -> orange-gold glow -> transparent rim
		var grad := Gradient.new()
		grad.offsets = PackedFloat32Array([0.0, 0.16, 0.42, 1.0])
		grad.colors = PackedColorArray([Color(1.0, 0.96, 0.82, 1.0), Color(1.0, 0.70, 0.22, 0.95), Color(1.0, 0.34, 0.04, 0.42), Color(0.8, 0.12, 0.0, 0.0)])
		var gt := GradientTexture2D.new()
		gt.gradient = grad
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 32
		gt.height = 32
		_ember_mat = StandardMaterial3D.new()
		_ember_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ember_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ember_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_ember_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_ember_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_ember_mat.billboard_keep_scale = true
		_ember_mat.disable_receive_shadows = true
		_ember_mat.albedo_texture = gt
		_ember_mat.albedo_color = Color(1.0, 0.62, 0.20, 1.0)
		_ember_mat.disable_fog = true
	if _ember_mesh == null:
		_ember_mesh = QuadMesh.new()
		_ember_mesh.size = Vector2(0.045, 0.045)
		_ember_mesh.material = _ember_mat
	if _char_shader == null:
		_char_shader = Shader.new()
		_char_shader.code = """shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, shadows_disabled;
uniform float fade_alpha = 1.0;
uniform float seed = 0.0;
uniform float snow_conform = 0.0;
uniform float conform_lift = 0.07;
uniform float ember_glow = 0.32;
uniform float ember_flicker = 0.0;
uniform float ember_specks = 0.0;
uniform float size_m = 3.0;
uniform float char_alpha = 0.80;
uniform float wall_soot = 0.0; // clinging wall fire: a blotchy, noise-eroded soot plume instead of a uniform oval
#include "res://shaders/snow_height.gdshaderinc"
void vertex(){
	if (snow_conform > 0.5) {
		vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		VERTEX.y += snow_height_fast(wp.xz) + conform_lift - wp.y;
	}
}
#include "res://shaders/scorch_noise.gdshaderinc"
void fragment(){
	vec2 p=(UV-0.5)*2.0;
	float r=length(p);
	float n=vn(p*3.5+seed)*0.6+vn(p*7.5-seed*1.7)*0.4;
	float mask=1.0-smoothstep(0.22,0.96,r+(n-0.5)*0.55);
	if(wall_soot>0.5){
		// soot climbing a wall: densest just above the seat of the fire, rising in ragged licks, eaten away into
		// blotches by low-frequency noise, so it never reads as a dark slab with a clean outline (WebGL2)
		float fb=vn(p*2.2+seed*1.3)*0.55+vn(p*5.1-seed)*0.30+vn(p*11.0+seed*0.4)*0.15;
		float lick=vn(vec2(p.x*3.4+seed*2.0,p.y*0.75-seed*0.3));
		float sr=length(vec2(p.x*1.08,(p.y+0.22)*mix(0.78,1.05,step(0.0,p.y+0.22))));
		mask=(1.0-smoothstep(0.12,0.86,sr+(fb-0.5)*0.80+(0.5-lick)*0.28*smoothstep(-0.2,0.6,p.y)));
		mask*=smoothstep(0.26,0.62,fb*0.62+lick*0.38+0.08*(1.0-r));
		// (wave F) a round radial feather that is fully transparent well inside the quad: no straight shade line
		// where a border ran across the dado next to wall-cling fire
		mask*=1.0-smoothstep(0.62,0.88,length(vec2(p.x,p.y*0.94)));
	}
	// the noise above can pull the outline out to the quad's border (alpha ~0.3 there): fade to zero before the edge,
	// or the quad shows as a dark rectangle with straight sides
	mask*=1.0-smoothstep(0.80,0.98,max(abs(p.x),abs(p.y)));
	float ember=smoothstep(0.52,0.85,mask*n)*ember_glow*(1.0-wall_soot);
	// Burnt-out fire: crisp pin-point embers scattered through the char, each winking on its own phase
	// (world-sized: ~1.5 cm sparks gathered in loose clusters, whatever the size of the decal)
	vec2 pm=p*size_m;
	float e1=vn(pm*9.0+seed*1.3);
	float e2=vn(pm*17.0-seed*0.7);
	float cl=smoothstep(0.50,0.74,vn(pm*0.9+seed*2.1));
	float tw=mix(1.0,0.35+0.65*sin(TIME*2.9+e2*43.0+e1*17.0+seed),ember_flicker);
	float specks=(smoothstep(0.83,0.89,e1)*0.8+smoothstep(0.86,0.91,e2))*cl*smoothstep(0.20,0.62,mask);
	ember=clamp(ember+specks*ember_specks*tw,0.0,1.6);
	ALBEDO=mix(vec3(0.025,0.02,0.018),vec3(0.95,0.22,0.02),clamp(ember,0.0,1.0))*(1.0+max(ember-1.0,0.0)*1.5);
	ALPHA=mask*char_alpha*fade_alpha;
	if(ALPHA<0.02)discard;
}"""


## Contract with world_builder (Agent B): destructible props and swinging lights react to explosions.
func _broadcast_blast(pos: Vector3, radius: float) -> void:
	var tree := get_tree()
	if tree == null:
		return
	tree.call_group("destructible_props", "apply_blast", pos, radius, 160.0)
	tree.call_group("swinging_lights", "apply_blast", pos, radius)


static func _make_loop_stream(src: AudioStream) -> AudioStream:
	# Seamless forward-looping copy of a one-shot WAV (keeps the shared imported resource untouched)
	if src == null:
		return null
	var wav := src as AudioStreamWAV
	if wav == null:
		return src
	if wav.loop_mode == AudioStreamWAV.LOOP_FORWARD and wav.loop_end > 0:
		return wav
	var dup := wav.duplicate() as AudioStreamWAV
	dup.loop_mode = AudioStreamWAV.LOOP_FORWARD
	dup.loop_begin = 0
	dup.loop_end = maxi(1, int(wav.get_length() * float(wav.mix_rate)) - 1)
	return dup


func _ensure_flamer_pilot() -> void:
	if is_instance_valid(_flamer_pilot_node):
		return
	_ensure_fire_fx_assets()
	if _fire_shader == null or weapon_pivot == null:
		return
	_flamer_pilot_mat = ShaderMaterial.new()
	_flamer_pilot_mat.shader = _fire_shader
	if _fire_plume_tex:
		_flamer_pilot_mat.set_shader_parameter("fire_tex", _fire_plume_tex)
		_flamer_pilot_mat.set_shader_parameter("has_fire_tex", 1.0)
	_flamer_pilot_mat.set_shader_parameter("atlas_fps", 24.0)
	_flamer_pilot_mat.set_shader_parameter("blue_core", 1.0)
	_flamer_pilot_mat.set_shader_parameter("flame_speed", 5.2)
	_flamer_pilot_mat.set_shader_parameter("phase_seed", randf_range(0.0, 40.0))
	_flamer_pilot_mat.set_shader_parameter("intensity", 1.35)
	_flamer_pilot_mat.set_shader_parameter("smoke_mix", 0.0)
	_flamer_pilot_mat.set_shader_parameter("fade_alpha", 1.0)
	_flamer_pilot_mat.set_shader_parameter("billboard_y", 0.0)
	_flamer_pilot_mat.set_shader_parameter("jet_mode", 0.0)
	# Crossed viewmodel quads (layer 2) so the pilot reads from every first-person angle without camera clipping
	var qm := QuadMesh.new()
	# Real M2 igniter flame is ~10-15 cm; at ~1 m from the eye anything smaller collapses to a few pixels
	qm.size = Vector2(0.060, 0.120)
	qm.center_offset = Vector3(0.0, 0.050, 0.0)
	_flamer_pilot_node = MeshInstance3D.new()
	_flamer_pilot_node.name = "FlamerPilot"
	_flamer_pilot_node.mesh = qm
	_flamer_pilot_node.material_override = _flamer_pilot_mat
	_flamer_pilot_node.layers = 2
	_flamer_pilot_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cross := MeshInstance3D.new()
	cross.mesh = qm
	cross.material_override = _flamer_pilot_mat
	cross.layers = 2
	cross.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cross.rotation.y = PI * 0.5
	_flamer_pilot_node.add_child(cross)
	_flamer_pilot_node.position = (WEAPONS[16]["muzzle"] as Vector3) + Vector3(0.0, 0.012, -0.025)
	_flamer_pilot_node.visible = false
	weapon_pivot.add_child(_flamer_pilot_node)


func _update_flamethrower_audio_and_pilot(delta: float) -> void:
	var firing := _flame_firing_timer > 0.0 and current_weapon == 16 and ammo_in_mag[16] > 0 and not dead
	var t_now := Time.get_ticks_msec() * 0.001
	# Trigger edges: punchy ignition whoomph on the pull, metallic valve snap + breathy flutter on the release
	if firing and not _flame_was_firing:
		_play_on(sfx_flame_fx, _sfx_flame_ignite, randf_range(0.96, 1.04), -1.0)
		_flame_tremor = 1.0
	elif not firing and _flame_was_firing:
		if current_weapon == 16 and not dead:
			_play_on(sfx_flame_fx, _sfx_flame_stop, randf_range(0.97, 1.03), -3.0)
			# Weighty settle: the heavy wand sags and rocks back as the fuel pressure drops off
			_vm_spring_v += Vector3(0.0, -0.18, 0.10)
			_vm_spring_rv += Vector3(-0.55, 0.0, 0.12)
	_flame_was_firing = firing
	if firing:
		_flame_firing_timer = maxf(0.0, _flame_firing_timer - delta)
		if sfx_flame_loop:
			if not sfx_flame_loop.playing:
				if _sfx_flame_jet_loop == null:
					# The napalm roar loops on its own clean, level-matched seam (import loop points); legacy jet as fallback
					_sfx_flame_jet_loop = _make_loop_stream(_sfx_napalm_roar if _sfx_napalm_roar else _sfx_flamethrower_jet)
				if _sfx_flame_jet_loop:
					sfx_flame_loop.stream = _sfx_flame_jet_loop
					sfx_flame_loop.volume_db = -16.0
					sfx_flame_loop.play(randf_range(0.35, 1.6))
			sfx_flame_loop.volume_db = move_toward(sfx_flame_loop.volume_db, -2.5, delta * 120.0)
			# Organic pressure flutter of the fuel valve & roaring burn
			var flutter := 1.01 + 0.035 * sin(t_now * 7.3) + 0.022 * sin(t_now * 13.7 + 1.3) + randf_range(-0.008, 0.008)
			sfx_flame_loop.pitch_scale = clampf(lerpf(sfx_flame_loop.pitch_scale, flutter, 1.0 - exp(-delta * 18.0)), 0.95, 1.07)
	else:
		if current_weapon != 16 or dead:
			_flame_firing_timer = 0.0
		if sfx_flame_loop and sfx_flame_loop.playing:
			sfx_flame_loop.volume_db = move_toward(sfx_flame_loop.volume_db, -34.0, delta * (32.5 / 0.18))
			if sfx_flame_loop.volume_db <= -33.9:
				sfx_flame_loop.stop()
	_update_flame_feel(delta, firing, t_now)
	_update_soot(delta)
	if is_instance_valid(_flamer_pilot_node):
		# (out during a tank swap until its igniter test relights it)
		var show_p := current_weapon == 16 and (not is_reloading or _flamer_relit) and not _quick_melee_active and ammo_in_mag[16] > 0 and not dead and not _grenade_hides_weapon(_grenade_throw_timer)
		_flamer_pilot_node.visible = show_p
		_flamer_flare = move_toward(_flamer_flare, 1.0 if (firing and show_p) else 0.0, delta * (14.0 if firing else 5.0))
		_flamer_relight_pop = move_toward(_flamer_relight_pop, 0.0, delta * 2.4)
		if show_p:
			var flick := 1.0 + 0.09 * sin(t_now * 23.0) + 0.06 * sin(t_now * 41.0 + 0.7) + randf_range(-0.03, 0.03)
			# A freshly lit pilot balloons, then pulls back to its idle size
			var pop := _flamer_relight_pop * _flamer_relight_pop
			var sc := lerpf(1.0, 1.45, _flamer_flare) * flick * (1.0 + 0.85 * pop)
			_flamer_pilot_node.scale = Vector3(sc * lerpf(1.0, 0.85, _flamer_flare), sc, sc)
			if _flamer_pilot_mat:
				# Forward+ (AgX): the flared blue igniter over the white-gold stream root read white-lavender at the
				# muzzle; there the burning stream swamps the pilot's blue while the trigger is held
				var fl_hot := 1.6 if not _is_compat_renderer else 2.0
				var fl_blue := 0.40 if not _is_compat_renderer else 0.93
				_flamer_pilot_mat.set_shader_parameter("intensity", lerpf(1.35, fl_hot, _flamer_flare) * flick)
				_flamer_pilot_mat.set_shader_parameter("blue_core", lerpf(1.0, fl_blue, _flamer_flare))


var _flame_wall_d: float = 11.5


## Spraying feel: a tight, heavy high-frequency mechanical tremor through the wand (no vertical rifle kick), and an
## intense organic orange firelight flicker riding the stream so walls, arches and the barrel catch the blaze.
func _update_flame_feel(delta: float, firing: bool, t_now: float) -> void:
	_flame_splash_cd = maxf(0.0, _flame_splash_cd - delta)
	_flame_wall_fire_cd = maxf(0.0, _flame_wall_fire_cd - delta)
	_flame_tremor = move_toward(_flame_tremor, 1.0 if firing else 0.0, delta * (12.0 if firing else 6.5))
	if _flame_tremor > 0.001:
		var k := _flame_tremor * (0.5 if is_ads else 1.0)
		_flame_vib_p = Vector3(randf_range(-1.0, 1.0) * 0.0015, randf_range(-1.0, 1.0) * 0.0018 + sin(t_now * 57.0) * 0.0008,
				0.0010 + randf_range(-1.0, 1.0) * 0.0011) * k
		_flame_vib_r = Vector3(randf_range(-1.0, 1.0) * 0.0050, randf_range(-1.0, 1.0) * 0.0032, randf_range(-1.0, 1.0) * 0.0058) * k
		if firing and not deterministic_camera:
			_cam_spring_vel += Vector3(randf_range(-1.0, 1.0) * 0.010, randf_range(-1.0, 1.0) * 0.012, 0.0) * k
	else:
		_flame_vib_p = Vector3.ZERO
		_flame_vib_r = Vector3.ZERO
	_flame_light_k = move_toward(_flame_light_k, 1.0 if firing else 0.0, delta * (11.0 if firing else 3.2))
	var lit := _flame_light_k > 0.005 and camera != null
	var pos := Vector3.ZERO
	var energy := 0.0
	if lit:
		var fwd := -camera.global_transform.basis.z
		var reach := clampf(_flame_wall_d - 0.6, 0.8, 4.2)
		pos = camera.global_position + fwd * reach + Vector3(0.0, -0.25, 0.0)
		var rp := _ribbon_light_pos()
		if rp.is_finite():
			# Ride the hot far third of the live stream (never deeper than ~4.5 m so the near walls catch the blaze)
			var cp := camera.global_position
			pos = cp + (rp - cp).limit_length(4.5)
		var flick := 0.70 + 0.16 * sin(t_now * 31.0) + 0.10 * sin(t_now * 53.0 + 1.7) + 0.06 * sin(t_now * 89.0 + 0.4) + randf_range(-0.07, 0.07)
		energy = 6.5 * _flame_light_k * flick
	if _flame_light != null and is_instance_valid(_flame_light):
		_flame_light.visible = lit
		if lit:
			_flame_light.global_position = pos
			_flame_light.light_energy = energy
	elif is_instance_valid(_fx_flash_light):
		# Compatibility / WebGL2: borrow the pooled flash light while spraying (only yield to bright blast flashes!)
		if lit and (_fx_flash_dur <= 0.0 or _fx_flash_peak <= 10.0):
			_flame_light_owns_flash = true
			_fx_flash_light.global_position = pos
			_fx_flash_light.light_color = Color(1.0, 0.48, 0.12)
			_fx_flash_light.omni_range = 12.0
			_fx_flash_light.light_energy = energy * 1.15
		elif _flame_light_owns_flash:
			_flame_light_owns_flash = false
			if _fx_flash_dur <= 0.0:
				_fx_flash_light.light_energy = 0.0


## Heavy oily soot billowing off the stream, splashes, burning fuel and burning bodies. One fixed MultiMesh (18
## instances on Web / Compat, 56 on desktop) recycled round-robin: no node, mesh or material is created per puff.
## `heat` (0..1) is how strongly the firelight below catches its underside when it is born.
func _ensure_soot() -> bool:
	if is_instance_valid(_soot_mmi):
		return true
	if not is_inside_tree():
		return false
	if _soot_shader == null and ResourceLoader.exists("res://shaders/soot_billow.gdshader"):
		_soot_shader = load("res://shaders/soot_billow.gdshader") as Shader
	# Dense lumpy charcoal billow (near-opaque core); the generic smoke puff is far too thin for napalm soot
	var tex: Texture2D = null
	if ResourceLoader.exists("res://assets/textures/soot_billow.png"):
		tex = load("res://assets/textures/soot_billow.png") as Texture2D
	if tex == null:
		if _smoke_puff_tex == null and ResourceLoader.exists("res://assets/textures/smoke_puff.png"):
			_smoke_puff_tex = load("res://assets/textures/smoke_puff.png") as Texture2D
		tex = _smoke_puff_tex if _smoke_puff_tex != null else _smoke_wisp_tex
	if _soot_shader == null or tex == null:
		return false
	var mat := ShaderMaterial.new()
	mat.shader = _soot_shader
	mat.set_shader_parameter("soot_tex", tex)
	if ResourceLoader.exists("res://assets/textures/fire_noise_256.png"):
		mat.set_shader_parameter("noise_tex", load("res://assets/textures/fire_noise_256.png") as Texture2D)
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE
	_soot_mm = MultiMesh.new()
	_soot_mm.transform_format = MultiMesh.TRANSFORM_3D
	_soot_mm.use_colors = true
	_soot_mm.use_custom_data = true
	_soot_mm.mesh = qm
	_soot_mm.instance_count = 18 if _flame_lite() else 56
	_soot_mm.custom_aabb = AABB(Vector3(-4096.0, -4096.0, -4096.0), Vector3(8192.0, 8192.0, 8192.0))
	_soot_mmi = MultiMeshInstance3D.new()
	_soot_mmi.name = "SootBillows"
	_soot_mmi.multimesh = _soot_mm
	_soot_mmi.material_override = mat
	_soot_mmi.layers = 1
	_soot_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_soot_mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_soot_mmi.top_level = true
	_fx_parent().add_child(_soot_mmi)
	_soot_mmi.global_transform = Transform3D.IDENTITY
	_soot_reset()
	return true


## Hides every billow (slots stay allocated).
func _soot_reset() -> void:
	_soot_live.clear()
	if _soot_mm == null:
		return
	var hidden := Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0.0, -500.0, 0.0))
	for j in range(_soot_mm.instance_count):
		_soot_mm.set_instance_transform(j, hidden)
		_soot_mm.set_instance_color(j, Color(0.0, 0.0, 0.0, 0.0))
		_soot_mm.set_instance_custom_data(j, Color(0.0, 1.0, 1.0, 0.0))


func _soot_write(s: Dictionary) -> void:
	var u := clampf(float(s["age"]) / float(s["dur"]), 0.0, 1.0)
	var sk := float(s["size"]) * lerpf(0.40, 1.65, sqrt(u))
	var slot := int(s["slot"])
	var pos: Vector3 = s["pos"]
	if s.has("wall_planes"):
		var fit := _fit_fire_card(pos, Vector3.ZERO, sk * sqrt(0.5), s["wall_planes"])
		pos = Vector3(fit.x, pos.y, fit.z)
		sk *= fit.y
	_soot_mm.set_instance_transform(slot, Transform3D(Basis.from_scale(Vector3.ONE * maxf(sk, 0.0001)), pos))
	# Quick swell in, long thinning fade; the underside glow dies as the billow rises out of the firelight
	var a := clampf(minf(1.0, u * 5.0) * (1.0 - u) * 1.2, 0.0, 1.0)
	_soot_mm.set_instance_color(slot, Color(float(s["heat"]) * pow(1.0 - u, 1.4), 0.0, 0.0, a))
	_soot_mm.set_instance_custom_data(slot, Color(float(s["seed"]), u, float(s["flip"]), 0.0))


func _spawn_soot(pos: Vector3, vel: Vector3, dur: float, size: float, heat := 0.55, walls: Array[Plane] = []) -> void:
	if not _ensure_soot():
		return
	_soot_next = (_soot_next + 1) % AutoGraphics.cap(_soot_mm.instance_count, AutoGraphics.particle_scale, 8)
	var slot := _soot_next
	for li in range(_soot_live.size() - 1, -1, -1):
		if int(_soot_live[li]["slot"]) == slot:
			_soot_live.remove_at(li)
	# Mirrored half the time so the recycled billows never repeat the same silhouette side by side
	var s := {"slot": slot, "pos": pos, "vel": vel, "age": 0.0, "dur": maxf(dur, 0.2), "size": size, "seed": randf(),
			"flip": -1.0 if randf() < 0.5 else 1.0, "heat": clampf(heat, 0.0, 1.0), "phase": randf() * TAU}
	if not walls.is_empty():
		s["wall_planes"] = walls
	_soot_live.append(s)
	_soot_write(s)


## Public entry for other actors (burning zombies trail their smoke into world space through the same pool).
func spawn_world_soot(pos: Vector3, vel: Vector3, dur: float, size: float, heat := 0.55) -> void:
	_spawn_soot(pos, vel, dur, size, heat)


func _impact_soot_planes(pos: Vector3, normal: Vector3) -> Array[Plane]:
	var planes: Array[Plane] = []
	if absf(normal.y) < 0.6 and normal.length_squared() > 0.5:
		planes.append(Plane(Vector3(normal.x, 0.0, normal.z).normalized(), pos))
	return planes


func _update_soot(delta: float) -> void:
	if _soot_mm == null:
		_soot_live.clear()
		return
	var i := _soot_live.size() - 1
	while i >= 0:
		var s: Dictionary = _soot_live[i]
		s["age"] = float(s["age"]) + delta
		if float(s["age"]) >= float(s["dur"]):
			var slot := int(s["slot"])
			_soot_mm.set_instance_transform(slot, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0.0, -500.0, 0.0)))
			_soot_mm.set_instance_color(slot, Color(0.0, 0.0, 0.0, 0.0))
			_soot_live.remove_at(i)
			i -= 1
			continue
		var vel: Vector3 = s["vel"]
		# Hot soot rides the thermal: buoyant rise, air drag and a lazy curl
		vel *= exp(-delta * 1.25)
		vel.y += 1.15 * delta
		vel.x += sin(float(s["age"]) * 2.3 + float(s["phase"])) * 0.35 * delta
		s["vel"] = vel
		s["pos"] = (s["pos"] as Vector3) + vel * delta
		_soot_write(s)
		i -= 1


## Stream impact on a wall / crate / floor: hot metallic sparks skitter off the surface, a soot billow rolls up, and on
## walls a clinging napalm patch keeps burning (floor puddles are laid by _fire_flamethrower's pool ray).
func _flame_surface_splash(pos: Vector3, n: Vector3, _collider) -> void:
	if _flame_splash_cd > 0.0:
		return
	var lite := _flame_lite()
	_flame_splash_cd = 0.22 if lite else 0.09
	var t1 := n.cross(Vector3.UP)
	if t1.length_squared() < 0.01:
		t1 = n.cross(Vector3.RIGHT)
	t1 = t1.normalized()
	var t2 := n.cross(t1).normalized()
	for _k in range(1 if lite else 4):
		var a := randf() * TAU
		var sv := (t1 * cos(a) + t2 * sin(a)) * randf_range(2.5, 5.5) + n * randf_range(0.6, 1.8) + Vector3(0.0, randf_range(0.4, 1.4), 0.0)
		_spawn_gfx_part("spark_fire", pos + n * 0.05, sv, randf_range(0.18, 0.42), randf_range(0.7, 1.1), pos.y - 1.6)
	if not lite or randf() < 0.5:
		_spawn_soot(pos + n * 0.25 + Vector3(0.0, 0.3, 0.0), n * 0.4 + Vector3(0.0, randf_range(0.6, 1.1), 0.0), randf_range(1.8, 2.8), randf_range(1.0, 1.5), 0.85, _impact_soot_planes(pos, n))
	if absf(n.y) < 0.6 and _flame_wall_fire_cd <= 0.0 and pos.distance_to(global_position) >= 1.6:
		_flame_wall_fire_cd = 0.40 if lite else 0.26
		_spawn_wall_napalm(pos, n)


## Burning napalm clinging to a vertical / angled surface. Everything is built in the wall's own frame (x along the
## wall, y up the wall, z = surface normal): flame sheets seated flush on the surface 4 cm out and canted sheets whose
## roots stay on the wall while their tops lean into the room, over a dark scorch decal that outlives the flames.
## No camera-facing cards (they hung in mid-air in horizontal tiers). Kept as a "fire" hazard (same fade, embers and
## burn ticks as floor pools). Capped: 2 on Web / Compat, 6 on desktop; a hit near a live patch refuels it instead of
## stacking (contacts closer than 0.95 m merge).
func _spawn_wall_napalm(pos: Vector3, n: Vector3) -> void:
	_ensure_fire_fx_assets()
	if _fire_shader == null:
		return
	var lite := _flame_lite()
	var walls: Array[Dictionary] = []
	for hh: Dictionary in _hazards:
		if bool(hh.get("wall", false)) and float(hh["age"]) < float(hh["dur"]) * 0.78:
			if (hh["pos"] as Vector3).distance_to(pos) < 0.95 and (hh.get("n", n) as Vector3).dot(n) > 0.5:
				hh["age"] = minf(float(hh["age"]), 0.35)
				hh["dur"] = maxf(float(hh["dur"]), randf_range(4.8, 6.0))
				return
			walls.append(hh)
	var cap := 2 if lite else 6
	for wi in range(maxi(0, walls.size() - (cap - 1))):
		walls[wi]["age"] = maxf(float(walls[wi]["age"]), float(walls[wi]["dur"]) * 0.78)
	n = n.normalized()
	var up := Vector3.UP - n * n.dot(Vector3.UP)
	up = up.normalized() if up.length_squared() > 0.01 else Vector3.UP
	var t1 := up.cross(n).normalized()
	var root_n := Node3D.new()
	root_n.transform = Transform3D(Basis(t1, up, n), pos + n * 0.04)
	var fire_mats: Array[ShaderMaterial] = []
	var fire_nodes: Array[MeshInstance3D] = []
	var fire_base_hs: Array[float] = []
	var fire_seat_ys: Array[float] = []
	var fire_base_ints: Array[float] = []
	# Scorch decal on the wall itself (1.2 cm proud of the surface), feathered and irregular
	var char_mat: ShaderMaterial = null
	var char_mi: MeshInstance3D = null
	if _char_shader != null:
		char_mat = ShaderMaterial.new()
		char_mat.shader = _char_shader
		char_mat.render_priority = -2
		char_mat.set_shader_parameter("fade_alpha", 0.0)
		char_mat.set_shader_parameter("seed", randf_range(0.0, 50.0))
		char_mat.set_shader_parameter("snow_conform", 0.0)
		# (lighter on Compatibility: its crushed blacks turned the same decal into a hard dark hole in a lit wall)
		char_mat.set_shader_parameter("char_alpha", 0.50 if _is_compat_renderer else 0.74)
		char_mat.set_shader_parameter("wall_soot", 1.0)
		char_mat.set_shader_parameter("size_m", 1.8)
		var cq := QuadMesh.new()
		cq.size = Vector2(randf_range(1.45, 1.75), randf_range(1.75, 2.10))
		char_mi = MeshInstance3D.new()
		char_mi.name = "WallScorch"
		char_mi.mesh = cq
		char_mi.material_override = char_mat
		char_mi.position = Vector3(0.0, 0.34, -0.028)
		char_mi.layers = 1
		char_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root_n.add_child(char_mi)
	# [yaw about the wall's up axis, outward cant of the top, lateral offset, width, height, low lick]
	var cards: Array = [
		[0.0, 0.0, randf_range(-0.10, 0.10), randf_range(0.80, 1.05), randf_range(1.05, 1.35), 0.0],
		[randf_range(0.38, 0.55), 0.36, randf_range(-0.20, 0.0), randf_range(0.62, 0.84), randf_range(0.80, 1.05), 0.0],
	]
	if not lite:
		cards.append([0.0, 0.0, randf_range(0.18, 0.34) * (1.0 if randf() < 0.5 else -1.0), randf_range(0.55, 0.75), randf_range(0.62, 0.86), 0.0])
		cards.append([-randf_range(0.38, 0.55), 0.40, randf_range(0.0, 0.20), randf_range(0.60, 0.80), randf_range(0.52, 0.70), 1.0])
	for fi in range(cards.size()):
		var c: Array = cards[fi]
		var sm := ShaderMaterial.new()
		sm.shader = _fire_shader
		sm.set_shader_parameter("has_fire_tex", 0.0)
		sm.set_shader_parameter("use_plume", 1.0)
		sm.set_shader_parameter("flip_x", -1.0 if (fi % 2) == 1 else 1.0)
		sm.set_shader_parameter("base_blue", randf_range(0.20, 0.40))
		sm.set_shader_parameter("flame_speed", randf_range(3.0, 4.2))
		sm.set_shader_parameter("phase_seed", randf_range(0.0, 40.0))
		var f_int := randf_range(1.02, 1.20)
		sm.set_shader_parameter("intensity", f_int)
		sm.set_shader_parameter("smoke_mix", randf_range(0.55, 0.75))
		sm.set_shader_parameter("low_lick", float(c[5]))
		sm.set_shader_parameter("fade_alpha", 1.0)
		sm.set_shader_parameter("billboard_y", 0.0) # world-anchored on the wall
		# canted sheets fade out at grazing angles; every sheet has all four edges eaten by turbulence
		sm.set_shader_parameter("view_fade", 1.0 if absf(float(c[0])) > 0.05 else 0.0)
		sm.set_shader_parameter("edge_erode", 1.0)
		sm.set_shader_parameter("jet_mode", 0.0)
		sm.set_shader_parameter("blue_core", 0.0)
		var pw: float = float(c[3]) * (1.2 if lite else 1.0)
		var ph: float = c[4]
		var qm := QuadMesh.new()
		qm.size = Vector2(pw, ph)
		# Pivot at the root of the flame, so canting / scaling the sheet never lifts its base off the wall
		qm.center_offset = Vector3(0.0, ph * 0.5, 0.0)
		qm.material = sm
		var fmi := MeshInstance3D.new()
		fmi.mesh = qm
		var seat_y := -0.30 - float(fi) * 0.045
		# A sheet yawed off the wall would push one side into the plaster and show a hard straight intersection
		# line: it stands off by its own half-width x sin(yaw), so only its eroded edge comes near the surface
		var stand_off := 0.012 * float(fi) + pw * 0.5 * absf(sin(float(c[0]))) + (0.01 if absf(float(c[0])) > 0.05 else 0.0)
		fmi.transform = Transform3D(Basis(Vector3.UP, float(c[0])) * Basis(Vector3.RIGHT, float(c[1])),
				Vector3(float(c[2]), seat_y, stand_off))
		fmi.layers = 1
		fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root_n.add_child(fmi)
		fire_mats.append(sm)
		fire_nodes.append(fmi)
		# base height 0: the hazard update only scales these sheets (their pivot is already on the root line)
		fire_base_hs.append(0.0)
		fire_seat_ys.append(seat_y)
		fire_base_ints.append(f_int)
	var light: OmniLight3D = null
	if not lite:
		# Desktop: the clinging fire keeps lighting the wall and the floor in front of it after the trigger is released
		light = OmniLight3D.new()
		light.position = Vector3(0.0, 0.35, 0.45)
		light.shadow_enabled = false
		light.light_cull_mask = 0xFFFFD
		light.light_color = Color(1.0, 0.40, 0.07)
		light.light_energy = 0.0
		light.omni_range = 4.6
		light.light_volumetric_fog_energy = 0.6
		root_n.add_child(light)
	# Spatial crackle (shares the bounded voice count with floor pools)
	var crackle: AudioStreamPlayer3D = null
	if _sfx_fire_crackle != null:
		var voices := 0
		for hh: Dictionary in _hazards:
			if is_instance_valid(hh.get("crackle")):
				voices += 1
		if voices < (2 if OS.has_feature("web") else 4):
			if _sfx_fire_crackle_loop == null:
				_sfx_fire_crackle_loop = _make_loop_stream(_sfx_fire_crackle)
			crackle = AudioStreamPlayer3D.new()
			crackle.stream = _sfx_fire_crackle_loop
			crackle.unit_size = 2.6
			crackle.max_distance = 12.0
			crackle.volume_db = -22.0
			crackle.pitch_scale = randf_range(1.02, 1.18)
			crackle.position = Vector3(0.0, 0.3, 0.2)
			root_n.add_child(crackle)
	_fx_parent().add_child(root_n)
	if crackle:
		crackle.play(randf_range(0.0, 2.4))
	_hazards.append({
		"node": root_n, "light": light, "light_e": 2.3, "kind": "fire", "pos": pos, "radius": 0.9, "age": 0.0,
		"dur": randf_range(4.8, 6.0), "tick": 0.0, "ember_t": randf_range(0.0, 0.1),
		"fire_mats": fire_mats, "fire_nodes": fire_nodes, "fire_base_hs": fire_base_hs, "fire_seat_ys": fire_seat_ys,
		"fire_base_ints": fire_base_ints, "smoke": [], "char_mat": char_mat, "char_node": char_mi, "ground_mat": null, "crackle": crackle,
		"wall_planes": _impact_soot_planes(pos, n),
		"from_flamer": false, "satellite": true, "wall": true, "n": n, "spread_left": 0, "spread_t": 9.0, "soot_t": randf_range(0.2, 0.6),
	})


func _clear_soot() -> void:
	if is_instance_valid(_soot_mmi):
		_soot_mmi.queue_free()
	_soot_mmi = null
	_soot_mm = null
	_soot_live.clear()
	_soot_next = 0


## Upright heat-shimmer card over a large fire (desktop Forward+ only: returns null on Compatibility / WebGL2, where a
## screen-texture read costs a full-frame copy). The caller drives "fade_alpha".
func _make_heat_shimmer(parent: Node3D, local_pos: Vector3, size: Vector2) -> ShaderMaterial:
	if _is_compat_renderer or OS.has_feature("web"):
		return null
	if _shimmer_shader == null and ResourceLoader.exists("res://shaders/heat_shimmer.gdshader"):
		_shimmer_shader = load("res://shaders/heat_shimmer.gdshader") as Shader
	if _shimmer_shader == null:
		return null
	var sm := ShaderMaterial.new()
	sm.shader = _shimmer_shader
	sm.render_priority = -3 # before the flame cards: they paint over it, only the background wavers
	if ResourceLoader.exists("res://assets/textures/fire_noise_256.png"):
		sm.set_shader_parameter("noise_tex", load("res://assets/textures/fire_noise_256.png") as Texture2D)
	sm.set_shader_parameter("seed", randf_range(0.0, 10.0))
	sm.set_shader_parameter("fade_alpha", 0.0)
	var qm := QuadMesh.new()
	qm.size = size
	var mi := MeshInstance3D.new()
	mi.name = "HeatShimmer"
	mi.mesh = qm
	mi.material_override = sm
	mi.position = local_pos
	mi.layers = 1
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(mi)
	return sm


## A fire that has burnt out hands its char decal over: the mark stays for SCORCH_DUR seconds.
func _retire_fire_to_scorch(h: Dictionary) -> void:
	var cn = h.get("char_node")
	var cm := h.get("char_mat") as ShaderMaterial
	if cn == null or not is_instance_valid(cn) or cm == null or not is_inside_tree():
		return
	var node := cn as Node3D
	var xf := node.global_transform
	if node.get_parent():
		node.get_parent().remove_child(node)
	_fx_parent().add_child(node)
	node.global_transform = xf
	var cap := AutoGraphics.cap(4 if _flame_lite() else 10, AutoGraphics.particle_scale, 2)
	while _scorches.size() >= cap:
		var old: Dictionary = _scorches.pop_front()
		if is_instance_valid(old.get("node")):
			(old["node"] as Node).queue_free()
	var wall := bool(h.get("wall", false))
	_scorches.append({"node": node, "mat": cm, "age": 0.0, "pos": h["pos"], "radius": float(h["radius"]), "wall": wall,
			"n": h.get("n", Vector3.UP), "wall_planes": h["wall_planes"], "wisp_t": randf_range(0.15, 0.6), "wisps": wall or not bool(h.get("satellite", false))})


func _update_scorches(delta: float) -> void:
	var i := _scorches.size() - 1
	while i >= 0:
		var sc: Dictionary = _scorches[i]
		sc["age"] = float(sc["age"]) + delta
		var u := float(sc["age"]) / SCORCH_DUR
		var node = sc.get("node")
		if u >= 1.0 or not is_instance_valid(node):
			if is_instance_valid(node):
				(node as Node).queue_free()
			_scorches.remove_at(i)
			i -= 1
			continue
		var mat := sc.get("mat") as ShaderMaterial
		# Embers glow hot for the first seconds and are out by half-time; the char itself fades over the last third
		var ember := pow(1.0 - smoothstep(0.0, 0.5, u), 1.6)
		if mat:
			mat.set_shader_parameter("fade_alpha", 1.0 - smoothstep(0.68, 1.0, u))
			mat.set_shader_parameter("ember_glow", 0.05 + 0.12 * ember)
			mat.set_shader_parameter("ember_specks", 1.3 * ember)
			mat.set_shader_parameter("ember_flicker", 1.0)
		if bool(sc.get("wisps", false)) and u < 0.6:
			sc["wisp_t"] = float(sc["wisp_t"]) - delta
			if float(sc["wisp_t"]) <= 0.0:
				sc["wisp_t"] = randf_range(0.45, 0.9) * (2.0 if _flame_lite() else 1.0) * (1.0 + 2.5 * u)
				var r := float(sc["radius"]) * 0.38
				var wp: Vector3 = sc["pos"]
				if bool(sc["wall"]):
					wp += (sc["n"] as Vector3) * 0.12 + Vector3(randf_range(-0.3, 0.3), randf_range(-0.1, 0.5), randf_range(-0.3, 0.3))
				else:
					wp += Vector3(randf_range(-r, r), 0.12, randf_range(-r, r))
				# Thin grey smoulder: small, slow, barely lit
				_spawn_soot(wp, Vector3(randf_range(-0.10, 0.10), randf_range(0.30, 0.55), randf_range(-0.10, 0.10)),
						randf_range(2.4, 3.4), randf_range(0.42, 0.78), 0.30 * ember, sc["wall_planes"])
		i -= 1


func _clear_scorches() -> void:
	for sc: Dictionary in _scorches:
		if is_instance_valid(sc.get("node")):
			(sc["node"] as Node).queue_free()
	_scorches.clear()


## Compatibility / WebGL2: the one pooled firelight rides the nearest burning pool / wall fire for its entire life.
## A fire close to the current seat is followed smoothly; a different fire is crossfaded to (dip, move, rise), so the
## light never slides through a wall or pops. `target` = Vector3.INF when nothing burns.
func _update_pool_fire_light(delta: float, target: Vector3, energy: float) -> void:
	if not is_instance_valid(_pool_fire_light):
		return
	if target.is_finite() and energy > 0.05:
		# Hung 2.6 m over the fire (lower under a low ceiling), shining down and out over floor and walls
		var lift := 2.6
		var space := get_world_3d().direct_space_state
		if space:
			var cq := PhysicsRayQueryParameters3D.create(target, target + Vector3(0.0, 2.9, 0.0), 1)
			cq.exclude = [get_rid()]
			var ch := space.intersect_ray(cq)
			if not ch.is_empty():
				lift = maxf(0.5, (ch["position"] as Vector3).y - target.y - 0.25)
		target += Vector3(0.0, lift, 0.0)
		# (Compatibility crushes the toe: at 1.45x the room round a burning pool stayed near black; the fire must
		# visibly light floor, walls and props out to several metres)
		energy *= 2.5
		var cur := _pool_fire_light.global_position
		if _pool_fire_e < 0.08 or cur.distance_to(target) < 2.2:
			_pool_fire_light.global_position = target if _pool_fire_e < 0.08 else cur.lerp(target, 1.0 - exp(-delta * 6.0))
			_pool_fire_e = lerpf(_pool_fire_e, energy, 1.0 - exp(-delta * 5.5))
		else:
			_pool_fire_e = move_toward(_pool_fire_e, 0.0, delta * 22.0)
	else:
		_pool_fire_e = move_toward(_pool_fire_e, 0.0, delta * 9.0)
	if _pool_fire_e <= 0.001:
		_pool_fire_e = 0.0
		if _pool_fire_light.light_energy != 0.0:
			_pool_fire_light.light_energy = 0.0
		return
	var t_f := Time.get_ticks_msec() * 0.001
	_pool_fire_light.light_energy = _pool_fire_e * (0.82 + 0.12 * sin(t_f * 23.0) + 0.06 * sin(t_f * 41.0 + 1.3) + 0.05 * sin(t_f * 7.3))


func _spawn_flame_ember(pos: Vector3, vel: Vector3, dur: float) -> void:
	_ensure_fire_fx_assets()
	if _ember_mesh == null:
		return
	var cap := AutoGraphics.cap(20 if OS.has_feature("web") else 56, AutoGraphics.particle_scale, 6)
	while _flame_embers.size() >= cap:
		var old: Dictionary = _flame_embers.pop_front()
		if is_instance_valid(old.get("node")):
			(old["node"] as Node).queue_free()
	var mi := MeshInstance3D.new()
	mi.mesh = _ember_mesh
	mi.layers = 1
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fx_parent().add_child(mi)
	mi.global_position = pos
	var sz := randf_range(0.55, 1.25)
	mi.scale = Vector3.ONE * sz
	_flame_embers.append({
		"node": mi,
		"vel": vel,
		"age": 0.0,
		"dur": maxf(dur, 0.1),
		"size": sz,
		"seed": randf_range(0.0, TAU),
	})


func _update_flame_embers(delta: float) -> void:
	if _flame_embers.is_empty():
		return
	var i := _flame_embers.size() - 1
	while i >= 0:
		var e: Dictionary = _flame_embers[i]
		var node := e.get("node") as MeshInstance3D
		e["age"] = float(e["age"]) + delta
		var dur := float(e["dur"])
		if not is_instance_valid(node) or float(e["age"]) >= dur:
			if is_instance_valid(node):
				node.queue_free()
			_flame_embers.remove_at(i)
			i -= 1
			continue
		var age := float(e["age"])
		var u := age / dur
		var sd := float(e["seed"])
		var vel: Vector3 = e["vel"]
		# Buoyant thermal lift + turbulent swirl, with air drag bleeding off the initial burst
		vel *= exp(-delta * 1.6)
		vel.y += 1.75 * delta
		vel.x += sin(age * 8.5 + sd) * 1.1 * delta
		vel.z += cos(age * 7.1 + sd * 1.7) * 1.1 * delta
		e["vel"] = vel
		node.global_position += vel * delta
		var flick := 0.78 + 0.22 * sin(age * 31.0 + sd * 3.0)
		node.scale = Vector3.ONE * (float(e["size"]) * (1.0 - u * u) * flick + 0.001)
		node.transparency = clampf(smoothstep(0.55, 1.0, u), 0.0, 0.98)
		i -= 1


## The four bins retain the phase, colour and burn rate of each plume. A live
## card is never shared between fires: its fade and transform belong to its bed.
func _new_floor_card(role: int) -> MeshInstance3D:
	if _fire_shader == null:
		_ensure_fire_fx_assets()
	var core := role == 0
	var layer := maxi(0, role - 1)
	var mat := ShaderMaterial.new()
	mat.shader = _fire_shader
	mat.set_shader_parameter("use_plume", 1.0)
	mat.set_shader_parameter("flip_x", -1.0 if _floor_card_rng.randf() < 0.5 else 1.0)
	mat.set_shader_parameter("base_blue", _floor_card_rng.randf_range(0.30, 0.50))
	mat.set_shader_parameter("flame_speed", _floor_card_rng.randf_range(3.2, 4.4) if layer == 2 else _floor_card_rng.randf_range(2.6, 3.6))
	mat.set_shader_parameter("phase_seed", _floor_card_rng.randf_range(0.0, 40.0))
	var smoke: float = [_floor_card_rng.randf_range(0.68, 0.86), _floor_card_rng.randf_range(0.48, 0.68), 0.24][layer]
	mat.set_shader_parameter("smoke_mix", smoke * 0.22 if core and _is_compat_renderer else smoke)
	mat.set_shader_parameter("low_lick", 1.0 if layer == 2 else 0.0)
	mat.set_shader_parameter("billboard_y", 0.0 if core else 1.0)
	mat.set_shader_parameter("view_fade", 1.0 if core else 0.0)
	var mi := MeshInstance3D.new()
	mi.mesh = _pool_quad
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta(&"pool_role", role)
	mi.set_meta(&"peak", [_floor_card_rng.randf_range(1.06, 1.22), _floor_card_rng.randf_range(0.95, 1.10), _floor_card_rng.randf_range(0.86, 1.00)][layer])
	return mi


func _recycle_floor_cards(h: Dictionary) -> void:
	if not h.has("fire_base_ws") or h["fire_base_ws"].is_empty():
		return
	for mi: MeshInstance3D in h["fire_nodes"]:
		if not is_instance_valid(mi):
			continue
		var bin: Array = _idle_floor_cards[int(mi.get_meta(&"pool_role"))]
		if bin.size() < 64:
			if mi.get_parent() != null:
				mi.get_parent().remove_child(mi)
			mi.visible = false
			if is_instance_valid(_floor_card_pool):
				_floor_card_pool.add_child(mi)
			bin.append(mi)


const FIRE_CARD_CLEARANCE := 0.09

## Keep the most restrictive parallel face; opposite walls remain separate constraints.
func _add_fire_plane(walls: Array[Plane], wall: Plane) -> void:
	for i in walls.size():
		if walls[i].normal.is_equal_approx(wall.normal):
			if wall.d > walls[i].d:
				walls[i] = wall
			return
	walls.append(wall)


class FireRoom:
	var walls: Array[Plane] = []
	var headroom := INF


## Probe once above furniture, not at each card. The overlap catches pillars
## between fan rays and upper walls and vault panels above the ray height.
func _fire_room(center: Vector3, reach: float) -> FireRoom:
	var room := FireRoom.new()
	var walls := room.walls
	var space := get_world_3d().direct_space_state
	var start := center + Vector3.UP * 1.35
	var box := BoxShape3D.new()
	# Include the vertical brick plinth immediately below the tunnel's springline.
	box.size = Vector3(reach * 2.0, 4.40, reach * 2.0)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform.origin = center + Vector3.UP * 3.36
	query.collision_mask = 1
	var exclude: Array[RID] = [get_rid()]
	query.exclude = exclude
	for h in space.intersect_shape(query, 128):
		var body := h.collider as CollisionObject3D
		if not body:
			continue
		if body is DestructibleProp or body.get_meta(&"surface", "") == "snow":
			exclude.append(body.get_rid())
			continue
		var owner_id := body.shape_find_owner(h.shape)
		var owner := body.shape_owner_get_owner(owner_id) as CollisionShape3D
		if not owner or not owner.shape is BoxShape3D:
			continue
		# A supporting plane through the closest point separates the finite box
		# without extending both faces of a pillar corner into free space.
		var half_size := (owner.shape as BoxShape3D).size * 0.5
		var basis := owner.global_basis
		var thin := half_size.min_axis_index()
		var top_normal := absf(basis[thin].normalized().y)
		if top_normal > 0.5:
			# Horizontal / ceiling / table slabs are not vertical walls; headroom is measured directly over the pool below.
			continue
		var right := Vector3(basis.x.x, 0.0, basis.x.z).normalized()
		var back := right.cross(Vector3.UP)
		# Use the whole horizontal footprint: an inclined vault face is closer at
		# its top than where the horizontal probe crosses it.
		var rel := start - owner.global_position
		var rx := absf(right.dot(basis.x)) * half_size.x + absf(right.dot(basis.y)) * half_size.y + absf(right.dot(basis.z)) * half_size.z
		var rz := absf(back.dot(basis.x)) * half_size.x + absf(back.dot(basis.y)) * half_size.y + absf(back.dot(basis.z)) * half_size.z
		var nearest := owner.global_position + right * clampf(right.dot(rel), -rx, rx) + back * clampf(back.dot(rel), -rz, rz)
		var normal := Vector3(start.x - nearest.x, 0.0, start.z - nearest.z)
		# The pool can land on a plinth inside the upper wall's footprint; push
		# inward from the nearest face rather than letting that constraint vanish.
		if normal.length_squared() <= 0.000001:
			var dx := rx - absf(right.dot(rel))
			var dz := rz - absf(back.dot(rel))
			normal = right * (1.0 if right.dot(rel) >= 0.0 else -1.0) if dx < dz else back * (1.0 if back.dot(rel) >= 0.0 else -1.0)
			nearest += normal * minf(dx, dz)
		if normal.length_squared() > 0.000001 and normal.length_squared() <= reach * reach:
			_add_fire_plane(walls, Plane(normal.normalized(), nearest))
	var ray := PhysicsRayQueryParameters3D.create(start, start, 1, exclude)
	for i in 16:
		var angle := TAU * i / 16.0
		ray.to = start + Vector3(cos(angle), 0.0, sin(angle)) * reach
		var hit := space.intersect_ray(ray)
		if not hit.is_empty():
			var n: Vector3 = hit.normal
			if absf(n.y) < 0.5:
				_add_fire_plane(walls, Plane(Vector3(n.x, 0.0, n.z).normalized(), hit.position as Vector3))
	# A face hidden behind nearer walls cannot bound this pool. Clip its boundary
	# line to the other free half-spaces once, instead of testing it on every card.
	for i in range(walls.size() - 1, -1, -1):
		var face := walls[i]
		var line_origin := face.project(center)
		var tangent := face.normal.cross(Vector3.UP)
		var lo := -INF
		var hi := INF
		for other in walls:
			var slope := tangent.dot(other.normal)
			if absf(slope) < 0.00001:
				continue
			var cross_at := -other.distance_to(line_origin) / slope
			if slope > 0.0:
				lo = maxf(lo, cross_at)
			else:
				hi = minf(hi, cross_at)
		if lo > hi + 0.001:
			walls.remove_at(i)
	# Measure ceiling / vault headroom directly above the fuel bed with upward rays so distant log stacks,
	# yard tables, and remote stair slabs never flatten open-air or tall-room fires.
	var bed_r := clampf(maxf(reach - 1.5, 0.5) * 0.68, 0.45, 1.85)
	var up_ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, 1, exclude)
	for ui in 9:
		var p_xz := Vector3(center.x, center.y, center.z)
		if ui > 0:
			var ua := TAU * float(ui - 1) / 8.0
			var dir := Vector3(cos(ua), 0.0, sin(ua))
			var d := bed_r
			for w in walls:
				var wn := w.normal.dot(dir)
				if wn < -0.001:
					var allow := (w.distance_to(center) - 0.15) / (-wn)
					d = minf(d, maxf(allow, 0.0))
			p_xz += dir * d
		# Start above furniture height (1.15 m) so desks, tables, benches, and log stacks never act as a ceiling,
		# while real ceilings, stair soffits, lintels, and the tunnel brick vault are always caught.
		up_ray.from = Vector3(p_xz.x, center.y + 1.15, p_xz.z)
		up_ray.to = Vector3(p_xz.x, center.y + 6.0, p_xz.z)
		var uhit := space.intersect_ray(up_ray)
		if not uhit.is_empty():
			var un: Vector3 = uhit.normal
			if un.y < -0.20:
				var clr := (uhit.position as Vector3).y - center.y - FIRE_CARD_CLEARANCE / maxf(-un.y, 0.35)
				if clr > 0.25:
					room.headroom = minf(room.headroom, clr)
	return room


## right is zero for a billboard (its radius sweeps every azimuth). The return
## value holds a world-space seat in XZ and the usable fraction of the span in Y.
func _fit_fire_card(center: Vector3, right: Vector3, span: float, walls: Array[Plane]) -> Vector3:
	var seat := center
	# Opposing walls can leave a narrower corridor than the requested card. Keep
	# the centre between them and reduce the span to the room available on both sides.
	for wall in walls:
		var extent := span if right == Vector3.ZERO else span * absf(wall.normal.dot(right))
		var shift := extent + FIRE_CARD_CLEARANCE - wall.distance_to(seat)
		if shift <= 0.0:
			continue
		for opposite in walls:
			var closing := -opposite.normal.dot(wall.normal)
			if closing > 0.001:
				var gap := opposite.distance_to(seat) - wall.distance_to(seat)
				shift = minf(shift, maxf(gap / (1.0 + closing), 0.0))
		seat += wall.normal * shift
	var fraction := 1.0
	for wall in walls:
		var extent := span if right == Vector3.ZERO else span * absf(wall.normal.dot(right))
		fraction = minf(fraction, (wall.distance_to(seat) - FIRE_CARD_CLEARANCE) / maxf(extent, 0.0001))
	return Vector3(seat.x, clampf(fraction, 0.0, 1.0), seat.z)


func _spawn_hazard_pool(kind: String, pos: Vector3, dur: float, radius: float, from_flamer := false, satellite := false) -> void:
	if kind == "shock":
		_spawn_shock_field(pos)
		return
	_ensure_fire_fx_assets()
	var is_web := OS.has_feature("web")
	# Big grenade pools: measure free floor around the centre so flames and the char decal stay on this side of walls
	# (flamethrower puddles too: a puddle laid at the foot of a wall no longer pokes its flames through it)
	var clip_walls := kind == "fire"
	var clear_rays := PackedFloat32Array()
	if from_flamer:
		# If spraying near an existing live flamethrower blaze, refuel & expand it instead of culling earlier fire!
		for hh: Dictionary in _hazards:
			if str(hh.get("kind", "")) == "fire" and bool(hh.get("from_flamer", false)):
				var hpos: Vector3 = hh["pos"]
				if hpos.distance_to(pos) < 1.35 and absf(hpos.y - pos.y) < 1.2:
					hh["age"] = minf(float(hh["age"]), 0.40)
					hh["dur"] = maxf(float(hh["dur"]), dur)
					hh["radius"] = minf(float(hh["radius"]) + 0.25, 3.6)
					hh["spread_left"] = maxi(int(hh.get("spread_left", 0)), 1 if not satellite else 0)
					return
		# Keep the clinging napalm trail bounded while allowing a huge sweeping fire wall (4 on Compat/Web, 14 on Desktop Forward+)
		var flamer_cap := 4 if (is_web or _is_compat_renderer) else 14
		var live: Array[Dictionary] = []
		for hh: Dictionary in _hazards:
			if bool(hh.get("from_flamer", false)) and float(hh["age"]) < float(hh["dur"]) * 0.78:
				live.append(hh)
		var excess := live.size() - (flamer_cap - 1)
		for li in range(maxi(0, excess)):
			var oh: Dictionary = live[li]
			oh["age"] = maxf(float(oh["age"]), float(oh["dur"]) * 0.78)
	var root_n := Node3D.new()
	root_n.position = pos + Vector3(0.0, 0.02, 0.0)
	var light: OmniLight3D = null
	# On gl_compatibility / WebGL2, NEVER allocate dynamic hazard OmniLights mid-combat (triggers shader-bucket
	# recompile & 8-light overflow); pulse the persistent pooled _fx_flash_light instead!
	if _is_compat_renderer or is_web:
		if not satellite:
			if kind == "frag_flash":
				_pulse_fx_flash_light(pos + Vector3(0.0, 0.72, 0.0), Color(1.0, 0.56, 0.16), 14.0, 0.45, radius * 2.2)
			elif kind == "fire":
				# Ignition flash only: the persistent _pool_fire_light carries the fire for the rest of its life
				_pulse_fx_flash_light(pos + Vector3(0.0, 0.72, 0.0), Color(1.0, 0.42, 0.08), 5.2, 0.5, radius * 1.8)
	elif not satellite:
		light = OmniLight3D.new()
		light.position = Vector3(0.0, 0.72, 0.0)
		light.shadow_enabled = false
		light.light_cull_mask = 0xFFFFD
		# Desktop Forward+ only: fire pools illuminate 3D volumetric fog with flickering amber-orange air scatter!
		light.light_volumetric_fog_energy = 1.55 if (kind == "fire" and not is_web and not _is_compat_renderer) else 0.0
		light.omni_range = radius * 2.2
		if kind == "shock":
			light.light_color = Color(0.25, 0.82, 1.0)
			light.light_energy = 5.5
		elif kind == "frag_flash":
			light.light_color = Color(1.0, 0.56, 0.16)
			light.light_energy = 12.0
		else:
			light.light_color = Color(1.0, 0.38, 0.06)
			light.light_energy = 5.0
			if from_flamer:
				# Up to 14 flamethrower puddles burn at once: at full pool brightness each, their summed light
				# and fog scatter washed the whole room to one flat orange and buried the flames in it
				light.light_volumetric_fog_energy = 0.7
		root_n.add_child(light)

	var fire_mats: Array[ShaderMaterial] = []
	var fire_nodes: Array[MeshInstance3D] = []
	var fire_base_ws: Array[float] = []
	var fire_base_hs: Array[float] = []
	var fire_seat_ys: Array[float] = []
	var fire_base_ints: Array[float] = []
	var smoke_entries: Array[Dictionary] = []
	var char_mat: ShaderMaterial = null
	var char_node: MeshInstance3D = null
	var shimmer_mat: ShaderMaterial = null
	var ground_mat: ShaderMaterial = null
	var walls: Array[Plane] = []

	if kind == "fire":
		clear_rays = _wall_clearance(pos, radius, 8)
		var snow_seat := _is_snow_floor(root_n.position)
		# Organic feathered-edge scorched soot & glowing ember char stain on the floor (ZERO circular cylinder primitives!)
		if _char_shader != null:
			var char_mi := MeshInstance3D.new()
			var char_sz := radius * 1.65
			if clip_walls:
				char_sz = clampf(2.0 * (_min_of(clear_rays, radius) + 0.35), 1.2, char_sz)
			char_mat = ShaderMaterial.new()
			char_mat.shader = _char_shader
			char_mat.render_priority = -2 # floor decals draw before the flames standing on them
			char_mat.set_shader_parameter("fade_alpha", 1.0)
			char_mat.set_shader_parameter("seed", randf_range(0.0, 50.0))
			char_mat.set_shader_parameter("char_alpha", 0.88)
			char_mat.set_shader_parameter("size_m", char_sz)
			char_node = char_mi
			char_mi.mesh = _floor_fx_mesh(root_n.position, char_sz, char_mat, 0.06) if snow_seat else _pool_floor
			if not snow_seat:
				char_mi.scale = Vector3(char_sz * 0.5, 1.0, char_sz * 0.5)
			char_mi.material_override = char_mat
			char_mi.extra_cull_margin = 1.0
			char_mi.position.y = 0.012
			char_mi.layers = 1
			char_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_n.add_child(char_mi)

		# Burning liquid-fuel sheet: smooth procedural fire licking across the floor itself (draped over the snow
		# drifts on the snowfield), so the blaze reads as spilled fuel burning, not flame cards standing on the ground
		if _fire_shader != null:
			var gsz := radius * 2.05
			ground_mat = ShaderMaterial.new()
			if clip_walls and clear_rays.size() == 8:
				# Per-direction stop: the fuel pools up against walls / props instead of the whole sheet shrinking
				var wc := PackedFloat32Array()
				for k in range(8):
					wc.append(clampf((clear_rays[k] - 0.15) / (gsz * 0.5), 0.12, 2.0))
				ground_mat.set_shader_parameter("use_wall_clear", 1.0)
				ground_mat.set_shader_parameter("wall_clear", wc)
			ground_mat.shader = _fire_shader
			ground_mat.render_priority = -1
			ground_mat.set_shader_parameter("ground_fire_mode", 1.0)
			ground_mat.set_shader_parameter("billboard_y", 0.0)
			ground_mat.set_shader_parameter("jet_mode", 0.0)
			ground_mat.set_shader_parameter("has_fire_tex", 0.0)
			ground_mat.set_shader_parameter("phase_seed", randf_range(0.0, 40.0))
			ground_mat.set_shader_parameter("flame_speed", randf_range(2.2, 3.0))
			ground_mat.set_shader_parameter("intensity", 0.95)
			ground_mat.set_shader_parameter("base_blue", 0.0)
			ground_mat.set_shader_parameter("smoke_mix", 0.0)
			ground_mat.set_shader_parameter("fade_alpha", 1.0)
			ground_mat.set_shader_parameter("fuel_coverage", 0.18)
			ground_mat.set_shader_parameter("sheet_half_m", gsz * 0.5)
			var gmi := MeshInstance3D.new()
			gmi.mesh = _floor_fx_mesh(root_n.position, gsz, ground_mat, 0.05) if snow_seat else _pool_floor
			if not snow_seat:
				gmi.scale = Vector3(gsz * 0.5, 1.0, gsz * 0.5)
			gmi.material_override = ground_mat
			gmi.extra_cull_margin = 1.0
			gmi.position.y = 0.02 # unrotated: wall_clear rays are in world XZ
			gmi.layers = 4 # rendered by main camera (0xFFFFF), excluded from Forward+ blood Decals (cull_mask=1)
			gmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_n.add_child(gmi)

		var room := _fire_room(root_n.position, radius + 1.5)
		walls = room.walls
		# Dense brush-fire mass rising off the burning fuel. Every quad is a packed row of licking tongues, layered as a
		# tall roaring core, a mid ring and low wide ground licks at the rim, so from any angle it reads as one blaze.
		if _fire_shader != null:
			var r_sc := clampf(radius / 3.0, 0.58, 1.32)
			# (the cards are smaller than they used to be and fill the whole bed, so the big Molotov pool carries more
			# of them: about the same total flame area as the old 20 wide sheets)
			var core_cnt := 3 if from_flamer else 6
			var mid_cnt := 3 if from_flamer else 11
			var lick_cnt := 3 if from_flamer else 11
			if satellite:
				core_cnt = 2
				mid_cnt = 4
				lick_cnt = 3
			if is_web or _is_compat_renderer:
				# WebGL2 / Compatibility: crisp 1-sample video-plume fire sheets (3 crossed core planes + 3-7 spread
				# wide flames -> a seamless roaring blaze at 60 FPS)
				core_cnt = 3
				mid_cnt = 2 if (from_flamer or satellite) else 5
				lick_cnt = 1 if satellite else (2 if from_flamer else 4)
			var plume_cnt := core_cnt + mid_cnt + lick_cnt
			var web_w := 1.28 if (is_web or _is_compat_renderer) else 1.0
			var rim_max := 0.62 if (radius > 4.0 and not from_flamer) else 0.50
			# Layout: three crossed world-anchored planes at the heart of the pool, then every other tongue on a
			# jittered golden-angle spiral over the WHOLE fuel bed (equal floor area per card). The interior is as
			# densely planted as the rim, so from a balcony the pool is one solid irregular blaze, not a ring of cards
			# standing round an empty middle. Height falls from the tall roaring centre to low ragged rim licks, and
			# every card draws its own height / width, so no two neighbours line up into a fence.
			var core3 := 3 if core_cnt >= 3 else 0
			var spiral0 := randf() * TAU
			for fi in range(plume_cnt):
				var is_3d_core := fi < core3
				var rr := 0.0
				if not is_3d_core:
					rr = sqrt(clampf((float(fi - core3) + 0.5 + randf_range(-0.38, 0.38)) / float(maxi(plume_cnt - core3, 1)), 0.0, 1.0))
				var layer := 0 if rr < 0.36 else (1 if rr < 0.74 else 2)
				var role := 0 if is_3d_core else layer + 1
				# Bushy, wide billowing proportions matching real brush/napalm fire instead of tall skinny spikes
				var ph: float
				var pw: float
				if is_3d_core:
					pw = randf_range(1.40, 1.90) * r_sc * web_w
					ph = randf_range(1.15, 1.60) * r_sc
				else:
					ph = 1.62 * lerpf(1.0, 0.44, pow(rr, 1.25)) * randf_range(0.76, 1.24) * r_sc
					pw = clampf(ph * randf_range(0.95, 1.35) * lerpf(1.0, 1.35, rr) * web_w, 0.65, 2.30)
				var yaw_rad := float(fi) * (PI / 3.0) + randf_range(-0.18, 0.18) if is_3d_core else 0.0
				var orientation := Basis(Vector3.UP, yaw_rad)
				var ang := spiral0 + float(fi) * 2.39996 + randf_range(-0.34, 0.34)
				# (rr ^ 1.15 leans the spiral toward the middle: the heart of the pool is the densest part)
				# Flames the fuel bed has not reached yet would float on bare floor: everything stays inside its outline.
				# The whole spiral is scaled into that limit (clamping it parked every outer card on one circle).
				var bed_r := maxf(minf(rim_max * radius, radius * 0.86 * 0.80 - pw * 0.30), 0.0)
				var dist: float = pow(rr, 1.30) * bed_r * randf_range(0.82, 1.06)
				var seat_off := Vector3(cos(ang) * dist, 0.0, sin(ang) * dist)
				# The shader leans a billboard about its root by up to 0.775 radians.
				var span := pw * 0.5 if is_3d_core else Vector2(pw * 0.5, ph * sin(0.775)).length()
				var fit := _fit_fire_card(root_n.position + seat_off, orientation.x if is_3d_core else Vector3.ZERO, span, walls)
				if fit.y * pw < 0.18:
					continue
				seat_off = Vector3(fit.x - root_n.position.x, 0.0, fit.z - root_n.position.z)
				pw *= fit.y
				ph = minf(ph * fit.y, room.headroom / (FLAME_SEAT_K + 0.5))
				var bin: Array = _idle_floor_cards[role]
				var fmi: MeshInstance3D = _new_floor_card(role) if bin.is_empty() else bin.pop_back()
				if fmi.get_parent() != null:
					fmi.get_parent().remove_child(fmi)
				fmi.visible = true
				var sm := fmi.material_override as ShaderMaterial
				var f_int := float(fmi.get_meta(&"peak"))
				sm.set_shader_parameter("intensity", f_int)
				sm.set_shader_parameter("fade_alpha", 1.0)
				sm.set_shader_parameter("seat_conform", 1.0 if snow_seat else 0.0)
				if _is_compat_renderer and layer < 2:
					sm.set_shader_parameter("edge_erode", 1.0 if is_3d_core or not walls.is_empty() else 0.0)
				# Seat each tongue on the real surface (snow drifts and ruts) so none floats or sinks out of sight
				var seat_y := _floor_fx_local_y(root_n.position, seat_off) if snow_seat else 0.0
				# (the lowest 9 % of a flame card is always clear, so its root sits 8 % under the fuel surface: the
				# ragged base then starts right on the floor instead of hovering over it)
				fmi.transform = Transform3D(orientation.scaled_local(Vector3(pw, ph, 1.0)), seat_off + Vector3.UP * (ph * FLAME_SEAT_K + seat_y))
				fire_seat_ys.append(seat_y)
				root_n.add_child(fmi)
				fire_mats.append(sm)
				fire_nodes.append(fmi)
				fire_base_ws.append(pw)
				fire_base_hs.append(ph)
				fire_base_ints.append(f_int)
			# Hot air over the big fires makes the brickwork / doorway behind them waver (desktop Forward+ only)
			if not satellite and radius >= 2.4:
				var live_sh := 0
				for hh: Dictionary in _hazards:
					if hh.get("shimmer_mat") != null:
						live_sh += 1
				if live_sh < 4:
					var size := Vector2(radius * 1.15, 2.6 * r_sc + 1.0)
					var fit := _fit_fire_card(root_n.position, Vector3.ZERO, size.x * 0.5, walls)
					if size.x * fit.y >= 0.18:
						var bottom := 0.9 + 1.55 * r_sc - size.y * 0.5
						size.y = clampf(room.headroom - bottom, 0.0, size.y)
						var offset := Vector3(fit.x - root_n.position.x, bottom + size.y * 0.5, fit.z - root_n.position.z)
						if size.y > 0.1:
							shimmer_mat = _make_heat_shimmer(root_n, offset, Vector2(size.x * fit.y, size.y))

		# Dense procedural billowing fire-underlit smoke column rising above every blaze (oily soot top + glowing orange underside!)
		if _fire_shader != null:
			var lean_fx := is_web or _is_compat_renderer
			var smoke_cnt := (1 if lean_fx else 2) if from_flamer else (1 if lean_fx else 4)
			if satellite:
				smoke_cnt = 0 if lean_fx else 1
			for si in range(smoke_cnt):
				var smat := ShaderMaterial.new()
				smat.shader = _fire_shader
				smat.set_shader_parameter("smoke_plume_mode", 1.0)
				smat.set_shader_parameter("billboard_y", 1.0)
				smat.set_shader_parameter("jet_mode", 1.0)
				smat.set_shader_parameter("phase_seed", randf_range(0.0, 50.0))
				smat.set_shader_parameter("flame_speed", randf_range(1.4, 2.2))
				smat.set_shader_parameter("intensity", 1.15)
				smat.set_shader_parameter("smoke_mix", 0.62)
				smat.set_shader_parameter("fade_alpha", 0.0)
				var sz := randf_range(1.25, 1.95) * clampf(radius / 3.0, 0.70, 1.35)
				var smi := MeshInstance3D.new()
				var base_xz := Vector2(randf_range(-0.35, 0.35), randf_range(-0.35, 0.35)) * radius
				# Smoke faces the camera in both axes, grows to 2.05x and drifts as it rises.
				var envelope := sz * 2.05 * sqrt(0.5) + Vector2(0.32, 0.28).length()
				var fit := _fit_fire_card(root_n.position + Vector3(base_xz.x, 0.0, base_xz.y), Vector3.ZERO, envelope, walls)
				if fit.y * sz < 0.18:
					smi.free()
					continue
				base_xz = Vector2(fit.x - root_n.position.x, fit.z - root_n.position.z)
				sz = minf(sz * fit.y, room.headroom / (2.05 * sqrt(2.0)))
				smi.mesh = _pool_quad
				smi.material_override = smat
				smi.scale = Vector3(sz, sz, 1.0)
				smi.position = Vector3(base_xz.x, minf(1.05 + float(si) * 0.42, room.headroom - sz * sqrt(0.5)), base_xz.y)
				smi.layers = 1
				smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root_n.add_child(smi)
				smoke_entries.append({
					"node": smi,
					"mat": smat,
					"size": sz,
					"headroom": room.headroom,
					"drift_scale": fit.y,
					"base_x": base_xz.x,
					"base_z": base_xz.y,
					"phase": float(si) / float(maxi(smoke_cnt, 1)),
					"speed": randf_range(0.36, 0.58),
				})
	elif kind == "frag_flash":
		# Turbulent expanding blast fireball + dark concussion soot puff for Frag & RPG-7 detonations!
		if _fire_shader != null:
			var blast_cnt := 2 if OS.has_feature("web") else 4
			for bi in range(blast_cnt):
				var sm := ShaderMaterial.new()
				sm.shader = _fire_shader
				if _napalm_puff_tex:
					sm.set_shader_parameter("fire_tex", _napalm_puff_tex)
					sm.set_shader_parameter("has_fire_tex", 1.0)
					sm.set_shader_parameter("atlas_fps", randf_range(16.0, 24.0))
					sm.set_shader_parameter("flip_x", -1.0 if (bi % 2) == 1 else 1.0)
				sm.set_shader_parameter("age_norm", 0.0)
				sm.set_shader_parameter("flame_speed", 4.5)
				sm.set_shader_parameter("phase_seed", randf_range(0.0, 30.0))
				sm.set_shader_parameter("intensity", 1.55)
				sm.set_shader_parameter("smoke_mix", 0.64)
				sm.set_shader_parameter("fade_alpha", 1.0)
				sm.set_shader_parameter("billboard_y", 1.0)
				sm.set_shader_parameter("jet_mode", 1.0)
				var qm := QuadMesh.new()
				qm.size = Vector2(1.0, 1.0)
				qm.material = sm
				var bmi := MeshInstance3D.new()
				bmi.mesh = qm
				bmi.position = Vector3(randf_range(-0.35, 0.35), 0.55 + float(bi) * 0.22, randf_range(-0.35, 0.35))
				bmi.scale = Vector3.ONE * (0.45 * clampf(radius / 3.0, 0.7, 1.5))
				bmi.layers = 1
				bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root_n.add_child(bmi)
				fire_mats.append(sm)
				fire_nodes.append(bmi)

	# Spatial gasoline crackle & roar on burning pools (bounded voice count so many pools never stack into mud)
	var crackle: AudioStreamPlayer3D = null
	if kind == "fire" and _sfx_fire_crackle != null and not satellite:
		var voices := 0
		for hh: Dictionary in _hazards:
			if is_instance_valid(hh.get("crackle")):
				voices += 1
		if voices < (2 if is_web else 4):
			if _sfx_fire_crackle_loop == null:
				_sfx_fire_crackle_loop = _make_loop_stream(_sfx_fire_crackle)
			crackle = AudioStreamPlayer3D.new()
			crackle.stream = _sfx_fire_crackle_loop
			crackle.unit_size = 3.5
			crackle.max_distance = 14.0
			crackle.volume_db = -20.0
			crackle.pitch_scale = randf_range(0.92, 1.08)
			crackle.position = Vector3(0.0, 0.45, 0.0)
			root_n.add_child(crackle)

	_fx_parent().add_child(root_n)
	if crackle:
		crackle.play(randf_range(0.0, 2.4))
	_hazards.append({
		"node": root_n,
		"light": light,
		"kind": kind,
		"pos": pos,
		"radius": radius,
		"age": 0.0,
		"dur": dur,
		"tick": 0.0,
		"ember_t": randf_range(0.0, 0.1),
		"fire_mats": fire_mats,
		"fire_nodes": fire_nodes,
		"fire_base_ws": fire_base_ws,
		"fire_base_hs": fire_base_hs,
		"fire_seat_ys": fire_seat_ys,
		"fire_base_ints": fire_base_ints,
		"smoke": smoke_entries,
		"wall_planes": walls,
		"char_mat": char_mat,
		"char_node": char_node,
		"shimmer_mat": shimmer_mat,
		"ground_mat": ground_mat,
		"crackle": crackle,
		"from_flamer": from_flamer,
		"satellite": satellite,
		"spread_left": (1 if is_web else 2) if (kind == "fire" and not satellite) else 0,
		"spread_t": randf_range(0.95, 1.65),
	})
	if from_flamer and kind == "fire":
		_hazards[-1]["light_e"] = 2.6


func _update_hazards(delta: float) -> void:
	if is_instance_valid(_fx_flash_light) and _fx_flash_dur > 0.0:
		_fx_flash_age += delta
		if _fx_flash_age >= _fx_flash_dur:
			_fx_flash_light.light_energy = 0.0
			_fx_flash_dur = 0.0
			if is_instance_valid(_fx_flash_spot):
				_fx_flash_spot.light_energy = 0.0
			_fx_flash_spot_peak = 0.0
		else:
			var uf := clampf(_fx_flash_age / _fx_flash_dur, 0.0, 1.0)
			var flick := 0.88 + 0.12 * sin(_fx_flash_age * 29.0)
			_fx_flash_light.light_energy = _fx_flash_peak * (1.0 - uf) * (1.0 - uf) * flick
			if is_instance_valid(_fx_flash_spot) and _fx_flash_spot_peak > 0.0:
				_fx_flash_spot.light_energy = _fx_flash_spot_peak * (1.0 - uf) * (1.0 - uf) * flick
	elif is_instance_valid(_fx_flash_spot) and _fx_flash_spot.light_energy != 0.0:
		# idle guard: the room spot only ever lives inside a flash pulse
		_fx_flash_spot.light_energy = 0.0
		_fx_flash_spot_peak = 0.0
	_update_scorches(delta)
	# Wave-persistent blast scars are static decals: they never count as live FX for the light idle guards
	var live_fx := false
	for hz: Dictionary in _hazards:
		if str(hz.get("kind", "")) != "crater":
			live_fx = true
			break
	if not live_fx:
		if (_is_compat_renderer or OS.has_feature("web")) and is_instance_valid(_fx_flash_light) and _fx_flash_dur <= 0.0 and not _flame_light_owns_flash:
			_fx_flash_light.light_energy = 0.0
		if _hazards.is_empty():
			_update_pool_fire_light(delta, Vector3.INF, 0.0)
			return
	var best_fire_d := 18.0
	var best_fire_pos := Vector3.INF
	var best_fire_src := Vector3.INF
	var best_fire_e := 0.0
	var i := _hazards.size() - 1
	while i >= 0:
		var h: Dictionary = _hazards[i]
		var nv = h.get("node")
		h["age"] = float(h["age"]) + delta
		var dur: float = float(h["dur"])
		if not is_instance_valid(nv) or float(h["age"]) >= dur:
			if is_instance_valid(nv):
				if str(h["kind"]) == "fire":
					_recycle_floor_cards(h)
					_retire_fire_to_scorch(h) # the char decal stays behind, embers dying, wisps rising
				(nv as Node).queue_free()
			_hazards.remove_at(i)
			i -= 1
			continue
		var age_f: float = float(h["age"])
		var fade := clampf(1.0 - maxf(0.0, (age_f - dur * 0.7) / maxf(dur * 0.3, 0.05)), 0.0, 1.0)
		var kind := str(h["kind"])
		var lv = h.get("light")
		var light: OmniLight3D = lv as OmniLight3D if is_instance_valid(lv) else null
		if kind == "frag_blast":
			_update_frag_blast(h, age_f)
		elif kind == "shock":
			_update_shock_field(h, delta, age_f, fade)
		elif kind == "crater":
			var cm := h.get("char_mat") as ShaderMaterial
			if cm:
				cm.set_shader_parameter("fade_alpha", 1.0 - smoothstep(dur * 0.90, dur, age_f))
		elif kind == "flash":
			if light != null:
				var uf := clampf(age_f / dur, 0.0, 1.0)
				light.light_energy = float(h.get("peak", 8.0)) * (1.0 - uf) * (1.0 - uf)
		else:
			if light != null:
				var flicker := 0.82 + 0.30 * sin(age_f * 21.0) + 0.14 * sin(age_f * 37.0)
				light.light_energy = (12.0 if kind == "frag_flash" else float(h.get("light_e", 4.8))) * fade * flicker * (clampf(age_f / 0.25, 0.0, 1.0) if h.has("light_e") else 1.0)
		var fmats: Array = h.get("fire_mats", [])
		var fnodes: Array = h.get("fire_nodes", [])
		var fbhs: Array = h.get("fire_base_hs", [])
		var fsys: Array = h.get("fire_seat_ys", [])
		if kind == "fire":
			var rise_in := clampf(age_f / 0.18, 0.15, 1.0)
			var h_sc := rise_in * lerpf(0.32, 1.0, fade)
			var fints: Array = h.get("fire_base_ints", [])
			var widths: Array = h.get("fire_base_ws", [])
			for fi in range(fmats.size()):
				var sm := fmats[fi] as ShaderMaterial
				if sm:
					sm.set_shader_parameter("fade_alpha", fade)
					# Each layer keeps its own heat (core hottest, rim licks cooler) while the blaze dies back
					var b_int := float(fints[fi]) if fi < fints.size() else 1.0
					sm.set_shader_parameter("intensity", b_int * lerpf(0.60, 1.0, fade))
			for fi in range(fnodes.size()):
				var fn := fnodes[fi] as MeshInstance3D
				if is_instance_valid(fn):
					fn.scale = Vector3(lerpf(0.68, 1.0, fade), h_sc, 1.0)
					if fi < widths.size(): # floor cards use the shared unit mesh; cling cards retain their authored pivot
						fn.scale *= Vector3(float(widths[fi]), float(fbhs[fi]), 1.0)
					if fi < fbhs.size():
						fn.position.y = float(fbhs[fi]) * FLAME_SEAT_K * h_sc + (float(fsys[fi]) if fi < fsys.size() else 0.0)
			var cmat := h.get("char_mat") as ShaderMaterial
			if cmat:
				# The scorch grows in under the flames and then stays: it is handed to _scorches when the fire dies
				cmat.set_shader_parameter("fade_alpha", clampf(age_f / 0.6, 0.0, 1.0))
				cmat.set_shader_parameter("ember_glow", lerpf(0.32, 0.16, 1.0 - fade))
				cmat.set_shader_parameter("ember_specks", 1.3 * (1.0 - fade))
				cmat.set_shader_parameter("ember_flicker", 1.0 - fade)
			var shm := h.get("shimmer_mat") as ShaderMaterial
			if shm:
				shm.set_shader_parameter("fade_alpha", fade * rise_in)
			var gmat := h.get("ground_mat") as ShaderMaterial
			if gmat:
				# Fuel runs out across the floor in the first moments, then the sheet draws in as it burns off
				gmat.set_shader_parameter("fuel_coverage", clampf(age_f / 0.35, 0.18, 1.0))
				gmat.set_shader_parameter("fade_alpha", fade)
			var crk := h.get("crackle") as AudioStreamPlayer3D
			if is_instance_valid(crk):
				crk.volume_db = lerpf(-30.0, -4.0 - BLAST_TRIM_DB, clampf(fade * rise_in, 0.0, 1.0))
			# Dynamic creeping fire spread: burning napalm / gasoline ignites adjacent floor patches organically
			var sp_left := int(h.get("spread_left", 0))
			if sp_left > 0 and fade > 0.55:
				h["spread_t"] = float(h.get("spread_t", 1.2)) - delta
				if float(h["spread_t"]) <= 0.0:
					h["spread_left"] = sp_left - 1
					h["spread_t"] = randf_range(1.4, 2.3)
					var cur_fire_cnt := 0
					for hh_c: Dictionary in _hazards:
						if str(hh_c.get("kind", "")) == "fire":
							cur_fire_cnt += 1
					var max_total_fire := 5 if OS.has_feature("web") else 22
					if cur_fire_cnt < max_total_fire:
						var base_p: Vector3 = h["pos"]
						var ang_s := randf_range(0.0, TAU)
						var dist_s := randf_range(1.45, 2.45)
						var cand_p := _project_to_floor(base_p + Vector3(cos(ang_s) * dist_s, 0.35, sin(ang_s) * dist_s))
						var clear_from_existing := true
						for hh_e: Dictionary in _hazards:
							if str(hh_e.get("kind", "")) == "fire" and (hh_e["pos"] as Vector3).distance_to(cand_p) < 1.15:
								clear_from_existing = false
								break
						if clear_from_existing and absf(cand_p.y - base_p.y) <= 1.2 and _has_aoe_los(base_p, cand_p):
							_spawn_hazard_pool("fire", cand_p, randf_range(7.2, 9.2), clampf(float(h["radius"]) * 0.78, 1.6, 2.6), bool(h.get("from_flamer", false)), true)
			# Clinging napalm (walls) and flamethrower puddles roll up heavy oily charcoal soot (pooled billboards)
			if (bool(h.get("wall", false)) or bool(h.get("from_flamer", false))) and fade > 0.3:
				h["soot_t"] = float(h.get("soot_t", 0.5)) - delta
				if float(h["soot_t"]) <= 0.0:
					h["soot_t"] = randf_range(0.9, 1.5) if _flame_lite() else randf_range(0.35, 0.65)
					var sp: Vector3 = (h["pos"] as Vector3) + Vector3(randf_range(-0.2, 0.2), 0.75, randf_range(-0.2, 0.2))
					_spawn_soot(sp, Vector3(randf_range(-0.2, 0.2), randf_range(0.7, 1.1), randf_range(-0.2, 0.2)), randf_range(2.0, 3.0), randf_range(1.0, 1.6), 0.8, h["wall_planes"])
			# Glowing embers lofted off the burning fuel on the thermal column
			h["ember_t"] = float(h.get("ember_t", 0.0)) - delta
			if float(h["ember_t"]) <= 0.0 and fade > 0.2:
				var web_e := OS.has_feature("web")
				var sat_k := 2.0 if bool(h.get("satellite", false)) else 1.0
				h["ember_t"] = (randf_range(0.16, 0.28) if web_e else randf_range(0.04, 0.09)) * sat_k
				# Sparks race up out of the flame tips on the thermal column (faster near the hot core)
				var er := float(h["radius"]) * 0.30
				var ep: Vector3 = (h["pos"] as Vector3) + Vector3(randf_range(-er, er), randf_range(0.55, 1.45), randf_range(-er, er))
				var ev := Vector3(randf_range(-0.55, 0.55), randf_range(2.0, 3.8), randf_range(-0.55, 0.55))
				_spawn_flame_ember(ep, ev, randf_range(0.7, 1.4))
			var sm_arr: Array = h.get("smoke", [])
			for se: Dictionary in sm_arr:
				var snode := se.get("node") as MeshInstance3D
				var smat_v = se.get("mat")
				if is_instance_valid(snode) and smat_v != null:
					var cyc := fmod(float(se["phase"]) + age_f * float(se["speed"]), 1.0)
					var sc_s := lerpf(0.75, 2.05, cyc) * float(se["size"])
					snode.position = Vector3(
						float(se["base_x"]) + sin(age_f * 1.4 + float(se["phase"]) * TAU) * 0.32 * cyc * float(se["drift_scale"]),
						minf(0.95 + cyc * 2.45, float(se["headroom"]) - sc_s * sqrt(0.5)),
						float(se["base_z"]) + cos(age_f * 1.1 + float(se["phase"]) * TAU) * 0.28 * cyc * float(se["drift_scale"])
					)
					snode.scale = Vector3(sc_s, sc_s, 1.0)
					if smat_v is ShaderMaterial:
						var s_sh := smat_v as ShaderMaterial
						s_sh.set_shader_parameter("fade_alpha", sin(cyc * PI) * 0.78 * fade)
						s_sh.set_shader_parameter("intensity", lerpf(1.25, 0.15, cyc) * fade)
					elif smat_v is StandardMaterial3D:
						(smat_v as StandardMaterial3D).albedo_color.a = sin(cyc * PI) * 0.38 * fade
		elif kind == "frag_flash":
			var u := clampf(age_f / maxf(dur, 0.05), 0.0, 1.0)
			var blast_r := clampf(float(h["radius"]) / 3.0, 0.75, 1.55)
			for fi in range(fmats.size()):
				var sm := fmats[fi] as ShaderMaterial
				if sm:
					sm.set_shader_parameter("fade_alpha", clampf(1.0 - pow(u, 1.4), 0.0, 1.0))
					sm.set_shader_parameter("intensity", lerpf(1.75, 0.35, u))
					sm.set_shader_parameter("smoke_mix", lerpf(0.28, 0.94, u))
					sm.set_shader_parameter("age_norm", u)
			for fi in range(fnodes.size()):
				var fn := fnodes[fi] as MeshInstance3D
				if is_instance_valid(fn):
					var ex := lerpf(0.45, 2.35, sqrt(u)) * blast_r
					fn.scale = Vector3(ex, ex, 1.0)
					fn.position.y += delta * 1.6
		if kind == "fire":
			var fpos_l: Vector3 = h["pos"]
			var fd_l := global_position.distance_to(fpos_l)
			# Hysteresis for the pooled firelight: the fire it is already riding counts as 35 % nearer, so a
			# satellite pocket igniting a step closer does not make the light dip and jump
			if _pool_fire_src.is_finite() and fpos_l.distance_squared_to(_pool_fire_src) < 0.09:
				fd_l *= 0.65
			if fd_l < best_fire_d:
				best_fire_d = fd_l
				best_fire_pos = fpos_l + ((h.get("n", Vector3.UP) as Vector3) * 0.55 if bool(h.get("wall", false)) else Vector3(0.0, 0.80, 0.0))
				best_fire_e = 6.4 * fade * clampf(float(h["radius"]) / 2.6, 0.65, 1.35)
				best_fire_src = fpos_l
			h["tick"] = float(h["tick"]) + delta
			if float(h["tick"]) >= 0.30:
				h["tick"] = 0.0
				var pos: Vector3 = h["pos"]
				var rad: float = float(h["radius"])
				for z_raw in ZombieAI._all_zombies.duplicate():
					if not is_instance_valid(z_raw):
						continue
					var z := z_raw as ZombieAI
					if z == null or z.dead:
						continue
					if z.global_position.distance_to(pos) <= rad and absf(z.global_position.y - pos.y) <= 2.4 and _has_aoe_los(pos, z.global_position):
						z.apply_burn(3.5, 32.0)
				if not dead and global_position.distance_to(pos) <= rad * 0.82 and absf(global_position.y - pos.y) <= 1.8:
					take_blast_damage(10.0, pos, "FIRE")
		i -= 1
	# Compatibility / WebGL2: the nearest live fire (pool or wall) keeps bathing the surrounding walls / floor in
	# flickering firelight for its ENTIRE life through the dedicated pooled _pool_fire_light. Blast flashes and the
	# flamethrower stream have their own pooled light and can no longer steal or cut it.
	_pool_fire_src = best_fire_src
	_update_pool_fire_light(delta, best_fire_pos, best_fire_e)


const FLAME_SEAT_K := 0.42 # floor flame card centre height as a share of its own height (0.5 = bottom edge on the floor)
const FLAME_JET_SPEED_MIN := 13.5
const FLAME_JET_SPEED_MAX := 17.5


func _spawn_flame_jet_stream(w: Dictionary) -> void:
	_ensure_fire_fx_assets()
	if _fire_shader == null:
		return
	var was_flowing := _flame_emit_window > 0.0
	_flame_emit_w = w
	_flame_emit_window = float(w["fire_rate"]) * 1.4
	if was_flowing:
		# Trigger held: the per-tick nozzle emitter in _update_flame_jets keeps the lance fed. Re-bursting
		# every shot would leave the nozzle bare for most of each 75 ms shot interval (puffs outrun it at 15 m/s).
		return
	# Trigger pull: lay the whole lance out at once so fuel reaches 1.3 m on the very first frame
	var staggers: Array[float] = [0.12, 0.36, 0.64, 0.96, 1.32]
	if OS.has_feature("web"):
		staggers = [0.12, 0.45, 0.85]
	var fr := _flame_stream_frame(w, 0.022)
	for ji in range(staggers.size()):
		_emit_flame_puff(fr, staggers[ji], ji)
	_flame_emit_accum = 0.0


func _tick_flame_emitter(delta: float) -> void:
	# Continuous nozzle emitter: one puff every ~0.18 m of travel (0.40 m on web) seeded at the 0.12 m stagger,
	# so the stream stays attached to the nozzle tip on every rendered frame, not just on shot frames.
	if _flame_emit_window <= 0.0:
		return
	_flame_emit_window -= delta
	if current_weapon != 16 or dead or is_reloading or ammo_in_mag[16] <= 0 or _flame_emit_w.is_empty() or _fire_shader == null:
		_flame_emit_window = 0.0
		_flame_emit_accum = 0.0
		return
	var mean_speed := (FLAME_JET_SPEED_MIN + FLAME_JET_SPEED_MAX) * 0.5
	var interval := (0.86 if OS.has_feature("web") else 0.18) / mean_speed
	_flame_emit_accum += delta
	if _flame_emit_accum < interval:
		return
	var fr := _flame_stream_frame(_flame_emit_w, 0.012)
	var n := 0
	while _flame_emit_accum >= interval and n < 3:
		_flame_emit_accum -= interval
		# Puffs released earlier within this tick have already travelled further down the stream
		_emit_flame_puff(fr, 0.12 + minf(_flame_emit_accum * mean_speed, 0.30), randi() % 2)
		n += 1
	_flame_emit_accum = minf(_flame_emit_accum, interval)


func _flame_stream_frame(w: Dictionary, axis_jitter: float) -> Dictionary:
	var start_w := weapon_pivot.to_global(w["muzzle"] as Vector3)
	var fwd := -camera.global_transform.basis.z
	var right := camera.global_transform.basis.x
	var up := camera.global_transform.basis.y
	# Guard against wall-clipping when standing right next to a wall
	var space := get_world_3d().direct_space_state
	if space:
		var cq := PhysicsRayQueryParameters3D.create(camera.global_position, start_w, 1)
		cq.exclude = [get_rid()]
		var ch := space.intersect_ray(cq)
		if not ch.is_empty():
			start_w = (ch["position"] as Vector3) + (ch["normal"] as Vector3) * 0.14
	# Puffs share a jittered axis so the rope of fuel stays tight
	var axis := (fwd + right * randf_range(-axis_jitter, axis_jitter) + up * randf_range(-axis_jitter * 0.73, axis_jitter * 0.73)).normalized()
	return {"start": start_w, "axis": axis, "right": right, "up": up, "space": space}


func _flame_lite() -> bool:
	return OS.has_feature("web") or _is_compat_renderer


func _release_flame_puff(node: MeshInstance3D) -> void:
	if not is_instance_valid(node):
		return
	if _flame_lite() and _flame_puff_pool.size() < 40:
		node.visible = false
		_flame_puff_pool.append(node)
	else:
		node.queue_free()


func _emit_flame_puff(fr: Dictionary, stagger: float, flip_idx: int) -> void:
	var web := OS.has_feature("web")
	var max_jets := 24 if web else 80
	if _flame_jets.size() >= max_jets:
		var old: Dictionary = _flame_jets.pop_front()
		_release_flame_puff(old.get("node") as MeshInstance3D)
	var start_w: Vector3 = fr["start"]
	var axis: Vector3 = fr["axis"]
	var right: Vector3 = fr["right"]
	var up: Vector3 = fr["up"]
	var space: PhysicsDirectSpaceState3D = fr["space"]
	var sm: ShaderMaterial = null
	var mi: MeshInstance3D = null
	if _flame_lite():
		if _flame_puff_quad == null:
			_flame_puff_quad = QuadMesh.new()
			_flame_puff_quad.size = Vector2(1.0, 1.0)
		while mi == null and not _flame_puff_pool.is_empty():
			var cand: MeshInstance3D = _flame_puff_pool.pop_back()
			if is_instance_valid(cand):
				mi = cand
		if mi == null:
			mi = MeshInstance3D.new()
			mi.mesh = _flame_puff_quad
			mi.layers = 1
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# A recycled puff keeps its own ShaderMaterial: WebGL2 re-uses it instead of allocating one per puff
		sm = mi.material_override as ShaderMaterial
		mi.visible = true
	if sm == null:
		sm = ShaderMaterial.new()
		sm.shader = _fire_shader
	# Use procedural billowing turbulent napalm_ball (zero blurry flipbook grid!)
	sm.set_shader_parameter("has_fire_tex", 0.0)
	sm.set_shader_parameter("flip_x", -1.0 if (flip_idx % 2) == 1 else 1.0)
	sm.set_shader_parameter("blue_core", 0.0)
	sm.set_shader_parameter("nozzle_core", 1.0)
	sm.set_shader_parameter("age_norm", 0.0)
	sm.set_shader_parameter("flame_speed", randf_range(3.8, 5.4))
	sm.set_shader_parameter("phase_seed", randf_range(0.0, 50.0))
	sm.set_shader_parameter("intensity", 1.62)
	sm.set_shader_parameter("smoke_mix", 0.28)
	sm.set_shader_parameter("fade_alpha", 1.0)
	sm.set_shader_parameter("billboard_y", 1.0)
	sm.set_shader_parameter("jet_mode", 1.0)
	if mi != null:
		mi.material_override = sm
	else:
		var qm := QuadMesh.new()
		qm.size = Vector2(1.0, 1.0)
		qm.material = sm
		mi = MeshInstance3D.new()
		mi.mesh = qm
		mi.layers = 1
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var spread_dir := (axis + right * randf_range(-0.015, 0.015) + up * randf_range(-0.012, 0.012)).normalized()
	var spawn_pt := start_w + spread_dir * stagger
	var hit_wall := false
	if space and stagger > 0.01:
		var sq := PhysicsRayQueryParameters3D.create(start_w, spawn_pt, 1)
		sq.exclude = [get_rid()]
		var sh := space.intersect_ray(sq)
		if not sh.is_empty():
			spawn_pt = (sh["position"] as Vector3) + (sh["normal"] as Vector3) * 0.14
			hit_wall = true
	if mi.get_parent() == null:
		_fx_parent().add_child(mi)
	mi.global_position = spawn_pt
	# Web emits about half as many puffs: each one is ~25% larger so the stream reads as one continuous rope
	var sc0 := 0.35 if web else 0.28
	mi.scale = Vector3(sc0, sc0, 1.0)
	var dur := randf_range(0.78, 1.06)
	_flame_ray_tick += 1
	_flame_jets.append({
		"node": mi,
		"mat": sm,
		"vel": Vector3(0.0, 0.85, 0.0) if hit_wall else (spread_dir * randf_range(FLAME_JET_SPEED_MIN, FLAME_JET_SPEED_MAX) + velocity * (0.35 * float(fr.get("inherit", 1.0)))),
		"age": 0.0,
		"dur": dur + (0.35 if hit_wall else 0.0),
		"stopped": hit_wall,
		"sc0": sc0,
		"sc1": 2.05 if web else 1.72,
		"ray_from": spawn_pt,
		"ray_phase": _flame_ray_tick % 3,
		"player": float(fr.get("inherit", 1.0)) > 0.0,
	})


## Enemy napalm (INCINERATOR X-09): the same pooled flame billboards as the flamethrower, fired from any nozzle / axis.
func emit_enemy_flame_puff(origin: Vector3, axis: Vector3, stagger: float, idx: int = 0) -> void:
	_ensure_fire_fx_assets()
	if _fire_shader == null or not is_inside_tree():
		return
	var ax := axis.normalized()
	var right := ax.cross(Vector3.UP)
	right = right.normalized() if right.length_squared() > 1e-4 else Vector3.RIGHT
	var up := right.cross(ax).normalized()
	_emit_flame_puff({"start": origin, "axis": ax, "right": right, "up": up, "space": get_world_3d().direct_space_state, "inherit": 0.0}, stagger, idx)


func _update_flame_jets(delta: float) -> void:
	_advance_flame_jets(delta)
	# Emit after advancing so fresh puffs render at the nozzle stagger instead of a tick downstream
	_tick_flame_emitter(delta)


func _advance_flame_jets(delta: float) -> void:
	if _flame_jets.is_empty():
		return
	var space := get_world_3d().direct_space_state
	# Web / Compatibility: each puff sweeps its wall-collision ray every 3rd tick (staggered across puffs) over the
	# whole distance travelled since its last check, so nothing tunnels while the ray count drops by two thirds.
	var lite := _flame_lite()
	var tick_phase := Engine.get_physics_frames() % 3
	var i := _flame_jets.size() - 1
	while i >= 0:
		var fj: Dictionary = _flame_jets[i]
		var node := fj["node"] as MeshInstance3D
		fj["age"] = float(fj["age"]) + delta
		var dur: float = float(fj["dur"])
		if not is_instance_valid(node) or float(fj["age"]) >= dur:
			_release_flame_puff(node)
			_flame_jets.remove_at(i)
			i -= 1
			continue
		var u := clampf(float(fj["age"]) / maxf(dur, 0.05), 0.0, 1.0)
		var age_s := float(fj["age"])
		var vel: Vector3 = fj["vel"]
		if not bool(fj["stopped"]):
			# Liquid napalm: the gelled fuel leaves the nozzle fast and tight, then the heavy rope sags into a visible
			# gravity arc (-5.2 m/s^2 once it is well out of the shroud); only the cooling soot tail turns buoyant
			vel *= exp(-delta * 1.7)
			if age_s < 0.07:
				vel.y -= 1.2 * delta
			elif u < 0.60:
				vel.y -= 5.2 * delta
			else:
				vel.y += 1.6 * delta
			# Oily charcoal soot curls off the outer / upper edge of the cooling stream
			if u > 0.42 and u < 0.80 and not bool(fj.get("sooted", false)) and randf() < (0.10 if lite else 0.30):
				fj["sooted"] = true
				_spawn_soot(node.global_position + Vector3(randf_range(-0.15, 0.15), 0.25, randf_range(-0.15, 0.15)),
						vel * 0.18 + Vector3(randf_range(-0.3, 0.3), randf_range(0.5, 1.0), randf_range(-0.3, 0.3)), randf_range(1.6, 2.6), randf_range(0.9, 1.4))
			var p0 := node.global_position
			var p1 := p0 + vel * delta
			var ray_now := not lite or int(fj.get("ray_phase", 0)) == tick_phase or u > 0.9
			if lite and ray_now:
				p0 = fj.get("ray_from", p0)
			if space and ray_now and p0.distance_squared_to(p1) > 0.0001:
				fj["ray_from"] = p1
				var q := PhysicsRayQueryParameters3D.create(p0, p1, 1)
				q.exclude = [get_rid()]
				var h := space.intersect_ray(q)
				if not h.is_empty():
					# Clinging splash: burning fuel sticks to the wall/floor, blooms out across it and licks upward
					var hn := h["normal"] as Vector3
					node.global_position = (h["position"] as Vector3) + hn * 0.12
					# Radial bloom: the splat spreads along the surface instead of stopping dead
					var tang := vel - hn * vel.dot(hn)
					vel = Vector3(0.0, 0.85, 0.0) + tang.limit_length(2.4) * 0.35
					fj["stopped"] = true
					fj["splat"] = true
					fj["dur"] = minf(dur + 0.32, float(fj["age"]) + 0.62)
					var n_emb := 1 + (randi() % 2)
					for _e in range(n_emb):
						var ev := (hn * randf_range(0.6, 1.4) + Vector3(randf_range(-0.9, 0.9), randf_range(0.8, 2.0), randf_range(-0.9, 0.9)))
						_spawn_flame_ember(node.global_position, ev, randf_range(0.6, 1.2))
					if bool(fj.get("player", false)):
						_flame_surface_splash(h["position"] as Vector3, hn, h.get("collider"))
				else:
					node.global_position = p1
			else:
				node.global_position = p1
		else:
			node.global_position += vel * delta
		fj["vel"] = vel
		var sc0 := float(fj.get("sc0", 0.28))
		var sc := lerpf(sc0, float(fj.get("sc1", 1.72)), pow(u, 0.56))
		if bool(fj["stopped"]):
			sc = maxf(sc, 0.72)
		node.scale = Vector3(sc, sc, 1.0)
		var sm := fj["mat"] as ShaderMaterial
		if sm:
			sm.set_shader_parameter("age_norm", u)
			# White-hot pressurised core for the first ~0.14 s, then thermal cooling into gold / amber downrange
			var core_k := 1.0 - smoothstep(0.05, 0.15, age_s)
			sm.set_shader_parameter("nozzle_core", core_k)
			# Thermal cooling down the stream: white-hot at the nozzle, then the energy drops off quickly so the filmic
			# tonemapper keeps the body saturated gold -> deep amber instead of washing it out to pastel
			var cool_i := lerpf(0.88, 0.42, smoothstep(0.12, 0.85, u)) * (1.0 + 0.30 * core_k)
			sm.set_shader_parameter("intensity", cool_i * (1.18 if bool(fj.get("splat", false)) else 1.0))
			sm.set_shader_parameter("smoke_mix", lerpf(0.28, 0.96, smoothstep(0.26, 0.90, u)))
			sm.set_shader_parameter("fade_alpha", clampf(1.0 - smoothstep(0.68, 1.0, u), 0.0, 1.0))
		i -= 1


func _flame_los(origin: Vector3, target: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	if space == null:
		return true
	var q := PhysicsRayQueryParameters3D.create(origin, target, 1)
	q.exclude = [get_rid()]
	return space.intersect_ray(q).is_empty()


## Builds the persistent stream mesh once: RIB_PLANES x RIB_N x 2 vertices with static UV / plane-id attributes and
## a static index buffer. Every frame only the vertex positions are rewritten in place (no node, mesh or surface is
## created while spraying).
func _ensure_napalm_ribbon() -> void:
	if is_instance_valid(_rib_mi):
		return
	if _napalm_ribbon_shader == null and ResourceLoader.exists("res://shaders/napalm_ribbon.gdshader"):
		_napalm_ribbon_shader = load("res://shaders/napalm_ribbon.gdshader") as Shader
	if _napalm_jet_tex == null and ResourceLoader.exists("res://assets/textures/napalm_jet_sheet_32.png"):
		_napalm_jet_tex = load("res://assets/textures/napalm_jet_sheet_32.png") as Texture2D
	if _napalm_ribbon_shader == null or _napalm_jet_tex == null:
		return
	var nv := RIB_PLANES * RIB_N * 2
	_rib_pos.resize(nv)
	_rib_spine.resize(RIB_N)
	_rib_width.resize(RIB_N)
	_rib_u.resize(RIB_N)
	for i in range(RIB_N):
		_rib_u[i] = pow(float(i) / float(RIB_N - 1), RIB_U_POW)
	_rib_hist_p.resize(RIB_HIST)
	_rib_hist_d.resize(RIB_HIST)
	_rib_hist_v.resize(RIB_HIST)
	_rib_hist_t.resize(RIB_HIST)
	_rib_hist_head = -1
	_rib_hist_count = 0
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	uvs.resize(nv)
	cols.resize(nv)
	for k in range(RIB_PLANES):
		for i in range(RIB_N):
			var u := _rib_u[i]
			for sd in range(2):
				var vi := (k * RIB_N + i) * 2 + sd
				_rib_pos[vi] = Vector3(float(sd) * 0.01, 0.0, -u)
				uvs[vi] = Vector2(u, float(sd))
				cols[vi] = Color(float(k) * 0.5, 0.0, 0.0, 1.0)
			if i < RIB_N - 1:
				var a := (k * RIB_N + i) * 2
				idx.append_array(PackedInt32Array([a, a + 1, a + 2, a + 1, a + 3, a + 2]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _rib_pos
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	_rib_mesh = ArrayMesh.new()
	_rib_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	# World-space stream: the culling box spans the whole reachable volume, visibility is toggled instead
	_rib_mesh.custom_aabb = AABB(Vector3(-4096.0, -4096.0, -4096.0), Vector3(8192.0, 8192.0, 8192.0))
	# Positions-only vertex stream (no normals): the in-place region update is exactly 12 bytes per vertex
	var surf: Dictionary = RenderingServer.mesh_get_surface(_rib_mesh.get_rid(), 0)
	var vdata: PackedByteArray = surf.get("vertex_data", PackedByteArray())
	_rib_inplace = vdata.size() == nv * 12
	if not _rib_inplace:
		push_warning("napalm ribbon: unexpected vertex stride (%d bytes for %d verts), rebuilding the surface per frame" % [vdata.size(), nv])
	_rib_mat = ShaderMaterial.new()
	_rib_mat.shader = _napalm_ribbon_shader
	_rib_mat.set_shader_parameter("jet_tex", _napalm_jet_tex)
	if ResourceLoader.exists("res://assets/textures/fire_noise_256.png"):
		_rib_mat.set_shader_parameter("noise_tex", load("res://assets/textures/fire_noise_256.png") as Texture2D)
	_rib_mat.set_shader_parameter("seed", randf_range(0.0, 20.0))
	_rib_mi = MeshInstance3D.new()
	_rib_mi.name = "NapalmStream"
	_rib_mi.mesh = _rib_mesh
	_rib_mi.material_override = _rib_mat
	_rib_mi.layers = 1
	_rib_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rib_mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_rib_mi.top_level = true
	_rib_mi.visible = false
	_fx_parent().add_child(_rib_mi)
	_rib_mi.global_transform = Transform3D.IDENTITY
	# Cross-section cards: a fixed 12-instance MultiMesh (transform + custom data rewritten in place per frame)
	_rib_cards_mat = _rib_mat.duplicate() as ShaderMaterial
	_rib_cards_mat.set_shader_parameter("card_mode", 1.0)
	var cq := QuadMesh.new()
	cq.size = Vector2.ONE
	_rib_cards_mm = MultiMesh.new()
	_rib_cards_mm.transform_format = MultiMesh.TRANSFORM_3D
	_rib_cards_mm.use_custom_data = true
	_rib_cards_mm.mesh = cq
	_rib_cards_mm.instance_count = RIB_CARDS
	_rib_cards_mm.custom_aabb = _rib_mesh.custom_aabb
	for j in range(RIB_CARDS):
		_rib_cards_mm.set_instance_transform(j, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))
		_rib_cards_mm.set_instance_custom_data(j, Color(0.0, 0.0, float(j) * 0.618 - floorf(float(j) * 0.618), 0.0))
	_rib_cards_mi = MultiMeshInstance3D.new()
	_rib_cards_mi.name = "NapalmStreamCards"
	_rib_cards_mi.multimesh = _rib_cards_mm
	_rib_cards_mi.material_override = _rib_cards_mat
	_rib_cards_mi.layers = 1
	_rib_cards_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rib_cards_mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_rib_cards_mi.top_level = true
	_rib_cards_mi.visible = false
	_fx_parent().add_child(_rib_cards_mi)
	_rib_cards_mi.global_transform = Transform3D.IDENTITY


func _rib_hist_push(p: Vector3, d: Vector3, v: Vector3) -> void:
	_rib_hist_head = (_rib_hist_head + 1) % RIB_HIST
	_rib_hist_p[_rib_hist_head] = p
	_rib_hist_d[_rib_hist_head] = d
	_rib_hist_v[_rib_hist_head] = v
	_rib_hist_t[_rib_hist_head] = _rib_clock
	_rib_hist_count = mini(_rib_hist_count + 1, RIB_HIST)


## Nozzle pose `age` seconds ago, interpolated from the emission history (clamped to the oldest sample).
## Returns [position, direction, inherited velocity].
func _rib_hist_at(age: float) -> Array:
	var want := _rib_clock - age
	var j := _rib_hist_head
	for _n in range(_rib_hist_count - 1):
		var jp := (j - 1 + RIB_HIST) % RIB_HIST
		if _rib_hist_t[jp] <= want:
			var t0 := _rib_hist_t[jp]
			var t1 := _rib_hist_t[j]
			var f := clampf(float((want - t0) / maxf(t1 - t0, 1e-5)), 0.0, 1.0)
			return [_rib_hist_p[jp].lerp(_rib_hist_p[j], f), _rib_hist_d[jp].lerp(_rib_hist_d[j], f).normalized(), _rib_hist_v[jp].lerp(_rib_hist_v[j], f)]
		j = jp
	return [_rib_hist_p[j], _rib_hist_d[j], _rib_hist_v[j]]


## Point of the liquid fuel that left the nozzle `age` seconds ago and has flown `s` metres along its own aim:
## drag-limited travel, gravity sag and a slight organic sway that grows toward the tip.
func _rib_point(age: float, s: float, u: float) -> Vector3:
	var e := _rib_hist_at(age)
	var p0: Vector3 = e[0]
	var d: Vector3 = e[1]
	var vi: Vector3 = e[2]
	var tf := -log(maxf(1.0 - RIB_DRAG * s / RIB_V0, 0.05)) / RIB_DRAG
	var p := p0 + d * s + vi * tf * 0.35
	p.y -= 0.5 * RIB_GRAV * tf * tf
	var sw := u * u * (0.55 + 0.45 * u)
	var side := d.cross(Vector3.UP)
	side = side.normalized() if side.length_squared() > 1e-4 else Vector3.RIGHT
	p += side * (sin(_rib_clock * 5.3 + u * 6.1) * 0.085 + sin(_rib_clock * 9.1 + u * 11.3) * 0.040) * sw
	p.y += (sin(_rib_clock * 4.1 + u * 7.7) * 0.060) * sw
	return p


## Time of flight to cover `s` metres with drag.
func _rib_tof(s: float) -> float:
	return -log(maxf(1.0 - RIB_DRAG * s / RIB_V0, 0.05)) / RIB_DRAG


## Per-frame stream update (render rate, after the viewmodel pose is final so the stream stays seated on the nozzle).
func _update_napalm_ribbon(delta: float) -> void:
	var firing := _flame_firing_timer > 0.0 and current_weapon == 16 and ammo_in_mag[16] > 0 and not dead and not is_reloading
	if firing:
		_ensure_napalm_ribbon()
	if not is_instance_valid(_rib_mi):
		return
	_rib_clock += delta
	if firing:
		if _rib_release_t >= 0.0 or _rib_alpha <= 0.001:
			# Fresh pull: the fuel front leaves the nozzle again
			if _rib_alpha <= 0.001:
				_rib_fire_t = 0.0
				_rib_hist_count = 0
			_rib_release_t = -1.0
		_rib_fire_t += delta
		_rib_alpha = move_toward(_rib_alpha, 1.0, delta * 14.0)
		var nozzle := weapon_pivot.to_global(WEAPONS[16]["muzzle"] as Vector3)
		var space := get_world_3d().direct_space_state
		if space:
			var cq := PhysicsRayQueryParameters3D.create(camera.global_position, nozzle, 1)
			cq.exclude = [get_rid()]
			var ch := space.intersect_ray(cq)
			if not ch.is_empty():
				nozzle = (ch["position"] as Vector3) + (ch["normal"] as Vector3) * 0.14
		# Aim: the stream converges on the crosshair at the wall / reach distance, lofted slightly against the sag
		var ab := _projectile_basis()
		var conv := clampf(_flame_wall_d, 3.0, 9.0)
		var aim_pt := camera.global_position - ab.z * conv
		var dirv := (aim_pt - nozzle).normalized()
		dirv = (dirv + Vector3.UP * (0.006 * conv)).normalized()
		_rib_hist_push(nozzle, dirv, velocity)
	elif _rib_alpha > 0.0:
		if _rib_release_t < 0.0:
			_rib_release_t = 0.0
		_rib_release_t += delta
		_rib_alpha = move_toward(_rib_alpha, 0.0, delta * 2.4)
	if _rib_alpha <= 0.001 or _rib_hist_count == 0 or (current_weapon != 16 and _rib_release_t < 0.0):
		_rib_mi.visible = false
		if is_instance_valid(_rib_cards_mi):
			_rib_cards_mi.visible = false
		_rib_alpha = 0.0
		_rib_hit = false
		return
	var lite := _flame_lite()
	# Fuel front in flight: it reaches the full RIB_REACH about 1 s after the pull. After release the tail (fuel that
	# left last) keeps flying away from the nozzle.
	var front_s := minf(RIB_REACH, RIB_V0 * (1.0 - exp(-RIB_DRAG * _rib_fire_t)) / RIB_DRAG)
	var tail_s := 0.0
	if _rib_release_t > 0.0:
		tail_s = minf(front_s, RIB_V0 * (1.0 - exp(-RIB_DRAG * _rib_release_t)) / RIB_DRAG)
	# Impact: sweep the trajectory against world geometry and zombies, stop at the first hit. The sweep has its own
	# fixed segment count (the render spine is 2.5x denser) and never looks further than the fuel has flown plus one
	# segment: what the stream has not reached yet cannot be hit, lit, burned or splashed.
	var space2 := get_world_3d().direct_space_state
	var hit_s := RIB_REACH
	var hit_raw := RIB_REACH
	_rib_hit = false
	_rib_hit_is_z = false
	if space2:
		var segs := RIB_SWEEP / 2 if lite else RIB_SWEEP
		var seg_len := (RIB_REACH - tail_s) / float(segs)
		var prev := _rib_point(_rib_tof(tail_s), tail_s, tail_s / RIB_REACH)
		var prev_s := tail_s
		for i in range(1, segs + 1):
			if prev_s > front_s + 0.05:
				break
			var s_i := tail_s + seg_len * float(i)
			var p_i := _rib_point(_rib_tof(s_i), s_i, s_i / RIB_REACH)
			var q := PhysicsRayQueryParameters3D.create(prev, p_i, 1 | 4)
			q.exclude = [get_rid()]
			var h := space2.intersect_ray(q)
			if not h.is_empty():
				var hp: Vector3 = h["position"]
				var seg := prev.distance_to(p_i)
				var f := prev.distance_to(hp) / maxf(seg, 0.001)
				var is_z := h.get("collider") is ZombieAI
				hit_raw = lerpf(prev_s, s_i, f)
				if hit_raw <= front_s + 0.05:
					# Walls: stop short so the planes never slice into the surface (the clinging splash covers the
					# impact). Zombies: the stream runs on into the body it engulfs.
					hit_s = hit_raw + (0.15 if is_z else -0.30)
					_rib_hit = true
					_rib_hit_is_z = is_z
					_rib_hit_pos = hp
					_rib_hit_n = h["normal"] as Vector3
				break
			prev = p_i
			prev_s = s_i
	_rib_front_s = front_s
	_rib_tail_s = tail_s
	_rib_hit_s = hit_raw if _rib_hit else RIB_REACH
	var head_s := clampf(minf(front_s, hit_s), tail_s + 0.05, RIB_REACH)
	_rib_len = head_s - tail_s
	# The splash flare eases in once the front is really on the surface (never pre-inflates a stream still in flight)
	_rib_bloom_k = move_toward(_rib_bloom_k, 1.0 if (_rib_hit and _rib_release_t < 0.0) else 0.0, delta * 7.0)
	# The stream is seen by whichever camera is drawing this viewport (the bodycam lens, or an observer / replay /
	# review camera): plane 0 and the cross-section cards turn toward that one
	var obs := get_viewport().get_camera_3d() if get_viewport() else null
	var cam_p := obs.global_position if obs else camera.global_position
	var far_w := clampf(1.00 + 0.05 * head_s, 1.00, 1.40)
	for i in range(RIB_N):
		var u := _rib_u[i]
		var s := lerpf(tail_s, head_s, u)
		_rib_spine[i] = _rib_point(_rib_tof(s), s, s / RIB_REACH)
		# A real jet flares fast out of the shroud (~0.75 m wide 2 m out), then billows toward the impact
		_rib_width[i] = lerpf(RIB_W0, far_w * RIB_W1K, 1.0 - exp(-s / RIB_W_FALL)) * (1.0 + RIB_BLOOM * _rib_bloom_k * smoothstep(0.62, 1.0, u))
	for i in range(RIB_N):
		var pa := _rib_spine[maxi(i - 1, 0)]
		var pb := _rib_spine[mini(i + 1, RIB_N - 1)]
		var tng := pb - pa
		tng = tng.normalized() if tng.length_squared() > 1e-8 else -camera.global_transform.basis.z
		var c := _rib_spine[i]
		var n0 := tng.cross(cam_p - c)
		n0 = n0.normalized() if n0.length_squared() > 1e-8 else camera.global_transform.basis.x
		var m := tng.cross(n0).normalized()
		var hw := _rib_width[i] * 0.5
		for k in range(RIB_PLANES):
			var th := float(k) * (PI / 3.0)
			var acr := (n0 * cos(th) + m * sin(th)) * hw
			var vi := (k * RIB_N + i) * 2
			_rib_pos[vi] = c - acr
			_rib_pos[vi + 1] = c + acr
	if _rib_inplace:
		RenderingServer.mesh_surface_update_vertex_region(_rib_mesh.get_rid(), 0, 0, _rib_pos.to_byte_array())
	else:
		var arr := _rib_mesh.surface_get_arrays(0)
		arr[Mesh.ARRAY_VERTEX] = _rib_pos
		_rib_mesh.clear_surfaces()
		_rib_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_rib_mi.visible = true
	var reach_k := clampf((head_s - tail_s) / maxf(hit_s - tail_s, 0.5), 0.15, 1.0)
	for mat: ShaderMaterial in [_rib_mat, _rib_cards_mat]:
		mat.set_shader_parameter("stream_alpha", _rib_alpha)
		mat.set_shader_parameter("tex_reach", reach_k)
		# The long burn-away fade belongs to the detached tail only; a held trigger keeps the jet on the nozzle
		mat.set_shader_parameter("tail_cut", 0.06 if _rib_release_t > 0.0 else 0.0)
		mat.set_shader_parameter("stream_len", _rib_len)
	# pressurised liquid-fuel core only while fuel is being forced out of the wand
	_rib_mat.set_shader_parameter("fuel_core", 1.0 if _rib_release_t < 0.0 else 0.0)
	_rib_mat.set_shader_parameter("w_tail_s", tail_s)
	_rib_mat.set_shader_parameter("w_head_s", head_s)
	_rib_mat.set_shader_parameter("w_far", far_w * RIB_W1K)
	_rib_mat.set_shader_parameter("w_bloom", RIB_BLOOM * _rib_bloom_k)
	_update_ribbon_cards(cam_p)
	_update_ribbon_impact_fx(delta, lite)


## Cross-section cards along the far part of the spine. Each one is weighted by how directly the stream runs toward
## or away from the camera there (|tangent . view|): full body when the stream is seen down its axis, gone side-on,
## where the crossed planes already read as one continuous jet. At the splash they stay on as the rolling billow.
func _update_ribbon_cards(cam_p: Vector3) -> void:
	if not is_instance_valid(_rib_cards_mi):
		return
	var any := false
	for j in range(RIB_CARDS):
		# Start right out of the nozzle (u = 0.05) so first-person spraying has ZERO pinched neck or floating gap!
		# Closer together toward the nozzle, where the jet is narrow (even spacing left gaps between the small near cards
		# and the first-person stream broke into beads)
		var u := 0.035 + 0.945 * pow(float(j) / float(RIB_CARDS - 1), 1.5)
		var fi := pow(u, 1.0 / RIB_U_POW) * float(RIB_N - 1)
		var i0 := mini(int(fi), RIB_N - 2)
		var f := fi - float(i0)
		var c := _rib_spine[i0].lerp(_rib_spine[i0 + 1], f)
		var tng := (_rib_spine[i0 + 1] - _rib_spine[i0])
		tng = tng.normalized() if tng.length_squared() > 1e-8 else Vector3.FORWARD
		var to_cam := cam_p - c
		var axial := absf(tng.dot(to_cam.normalized())) if to_cam.length_squared() > 1e-6 else 1.0
		var wgt := smoothstep(0.55, 0.92, axial) * lerpf(0.75, 0.92, u)
		var size := lerpf(_rib_width[i0], _rib_width[i0 + 1], f) * lerpf(1.18, 1.48, u)
		# The young jet (u < 0.45) is a narrow pressurised rope, not a cloud: seen from behind the nozzle its cards are
		# small and thin, so they string along the bright core instead of stacking into a soft orange ball 2 m out.
		# The billow belongs to the far flame front only.
		var young := 1.0 - smoothstep(0.18, 0.52, u)
		size *= lerpf(1.0, 0.36, young)
		wgt *= lerpf(1.0, 0.30, young)
		if _rib_bloom_k > 0.01 and u > 0.68:
			# Splash billow: the fuel piles up and rolls out into a fireball where it strikes. Right against a wall the
			# stream is only a metre or two long: the billow stays small there so the cards never fan out as a starburst.
			var sb := smoothstep(0.68, 0.95, u) * _rib_bloom_k
			wgt = maxf(wgt, 0.85 * sb)
			size *= 1.0 + 0.82 * sb * smoothstep(1.2, 4.5, _rib_len)
		if wgt < 0.01:
			size = 0.001
		else:
			any = true
		var seed_j := float(j) * 0.618 - floorf(float(j) * 0.618)
		_rib_cards_mm.set_instance_transform(j, Transform3D(Basis.from_scale(Vector3.ONE * size), c))
		_rib_cards_mm.set_instance_custom_data(j, Color(u, wgt, seed_j, 0.0))
	_rib_cards_mi.visible = any


## Impact-tip layers riding the ribbon: the clinging splash (sparks, cling fire, soot), embers, and heavy charcoal soot
## curling off the cooling upper edge of the far stream.
func _update_ribbon_impact_fx(delta: float, lite: bool) -> void:
	var spraying := _rib_release_t < 0.0
	_rib_soot_t -= delta
	_rib_ember_t -= delta
	if spraying and _rib_hit and _rib_front_reached():
		_flame_surface_splash(_rib_hit_pos, _rib_hit_n, null)
		if _rib_ember_t <= 0.0:
			_rib_ember_t = 0.16 if lite else 0.05
			var ev := _rib_hit_n * randf_range(0.6, 1.4) + Vector3(randf_range(-0.9, 0.9), randf_range(0.8, 2.0), randf_range(-0.9, 0.9))
			_spawn_flame_ember(_rib_hit_pos + _rib_hit_n * 0.12, ev, randf_range(0.6, 1.2))
	if _rib_soot_t <= 0.0 and _rib_len > 2.0:
		_rib_soot_t = 0.22 if lite else 0.075
		var u := randf_range(0.55, 0.98)
		var fi := pow(u, 1.0 / RIB_U_POW) * float(RIB_N - 1)
		var i0 := int(fi)
		var sp := _rib_spine[i0].lerp(_rib_spine[mini(i0 + 1, RIB_N - 1)], fi - float(i0))
		var w := _rib_width[i0]
		_spawn_soot(sp + Vector3(randf_range(-0.2, 0.2), w * 0.45 + 0.15, randf_range(-0.2, 0.2)),
				Vector3(randf_range(-0.35, 0.35), randf_range(0.8, 1.5), randf_range(-0.35, 0.35)), randf_range(1.8, 2.9), randf_range(1.1, 1.9) * (0.8 + 0.4 * u), 0.9,
				_impact_soot_planes(_rib_hit_pos, _rib_hit_n if _rib_hit else Vector3.ZERO))


## True once the fuel front has actually arrived at the impact point (no splash before the stream gets there).
func _rib_front_reached() -> bool:
	return _rib_hit and _rib_len > 0.0 and _rib_front_s >= _rib_hit_s - 0.3


## Length of live stream the fuel has actually covered this pull: min(fuel front, first contact). 0 on the tick the
## trigger is pulled and after it is released. Damage, burn and fuel deposition all sweep exactly this much.
func _rib_reached_s() -> float:
	if not is_instance_valid(_rib_mi) or _rib_hist_count == 0 or _rib_release_t >= 0.0:
		return 0.0
	return clampf(minf(_rib_front_s, _rib_hit_s + (0.15 if _rib_hit_is_z else 0.0)), 0.0, RIB_REACH)


## World position the flame light should ride: the hot far third of the live stream.
func _ribbon_light_pos() -> Vector3:
	if not is_instance_valid(_rib_mi) or not _rib_mi.visible:
		return Vector3.INF
	var k := int(float(RIB_N - 1) * pow(0.72, 1.0 / RIB_U_POW))
	return _rib_spine[k] + Vector3(0.0, 0.30, 0.0)


func _clear_napalm_ribbon() -> void:
	_rib_alpha = 0.0
	_rib_release_t = -1.0
	_rib_fire_t = 0.0
	_rib_hist_count = 0
	_rib_hit = false
	_rib_front_s = 0.0
	_rib_tail_s = 0.0
	_rib_hit_s = RIB_REACH
	_rib_hit_is_z = false
	_rib_bloom_k = 0.0
	if is_instance_valid(_rib_mi):
		_rib_mi.visible = false
	if is_instance_valid(_rib_cards_mi):
		_rib_cards_mi.visible = false


func _fire_flamethrower(w: Dictionary) -> void:
	var fresh := _flame_firing_timer <= 0.0
	_flame_firing_timer = 0.16
	if fresh:
		emit_player_noise(global_position, NOISE_FLAMETHROWER, "flamethrower")
	# The stream itself is the persistent napalm ribbon (_update_napalm_ribbon); no per-shot flame billboards
	_ensure_napalm_ribbon()
	var has_rib := is_instance_valid(_rib_mi)
	if not has_rib:
		_spawn_flame_jet_stream(w)
	elif fresh:
		# A new pull: the fuel front leaves the nozzle again. Damage, burn and fuel deposition all wait for it.
		_rib_fire_t = 0.0
		_rib_release_t = -1.0
		_rib_hist_count = 0
		_rib_front_s = 0.0
		_rib_hit = false
		_rib_hit_is_z = false
		_rib_hit_s = RIB_REACH
		_rib_bloom_k = 0.0
	var origin := camera.global_position
	var fwd := -_projectile_basis().z
	var space := get_world_3d().direct_space_state
	var reach := RIB_REACH
	var dmg_scale := 1.45 if is_weapon_upgraded(current_weapon) else 1.0
	# Wall distance straight down the stream axis (the stream never punches through solid walls)
	var wall_d := reach
	if space:
		var wq := PhysicsRayQueryParameters3D.create(origin, origin + fwd * reach, 1)
		wq.exclude = [get_rid()]
		var wh := space.intersect_ray(wq)
		if not wh.is_empty():
			wall_d = origin.distance_to(wh["position"])
	_flame_wall_d = wall_d
	# ---- What the fuel has actually reached: the live stream from the nozzle to min(fuel front, first contact).
	# A target 7 m out takes nothing until the visible front gets there (~0.5 s after the pull).
	var reached := minf(wall_d, reach) if not has_rib else _rib_reached_s()
	if reached < 0.12:
		return
	var use_hist := has_rib and _rib_hist_count > 0
	var n_s := clampi(int(ceil(reached / 0.7)) + 1, 2, 18)
	var pts := PackedVector3Array()
	var pts_s := PackedFloat32Array()
	pts.resize(n_s)
	pts_s.resize(n_s)
	for k in range(n_s):
		var s := reached * float(k) / float(n_s - 1)
		pts_s[k] = s
		if use_hist:
			pts[k] = _rib_point(_rib_tof(s), s, s / RIB_REACH)
		else:
			var tf := _rib_tof(s)
			pts[k] = origin + fwd * s - Vector3(0.0, 0.5 * RIB_GRAV * tf * tf, 0.0)
	# The tip is a rolling fireball when the stream is piling up on a body or a surface
	var tip_r := 1.0 if (has_rib and _rib_hit and _rib_front_reached()) else 0.0
	var z_hit_set := {}
	# Point-blank reliability: direct skeleton raycast down the nozzle axis, no further than the fuel has flown
	var zh := ZombieAI.raycast_all_zombies(origin, fwd, minf(wall_d, reached + 0.35))
	if not zh.is_empty():
		var zd := zh["zombie"] as ZombieAI
		if is_instance_valid(zd) and not zd.dead:
			z_hit_set[zd] = true
	# Capsule sweep along the reached stream against every living zombie, LOS-gated by world geometry
	for z_raw in ZombieAI._all_zombies:
		var z := z_raw as ZombieAI
		if not is_instance_valid(z) or z.dead or not z.is_inside_tree() or z_hit_set.has(z):
			continue
		var zp := z.global_position
		if zp.distance_squared_to(origin) > (reached + 3.0) * (reached + 3.0):
			continue
		var best := false
		for hgt: float in [1.05, 0.55, 1.50]:
			var c := zp + Vector3(0.0, hgt, 0.0)
			var best_d := INF
			var best_p := pts[0]
			var best_s := 0.0
			for k in range(n_s - 1):
				var a := pts[k]
				var ab := pts[k + 1] - a
				var t := clampf((c - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
				var q := a + ab * t
				var d := q.distance_to(c)
				if d < best_d:
					best_d = d
					best_p = q
					best_s = lerpf(pts_s[k], pts_s[k + 1], t)
			# The jet widens downrange (stream half-width + body radius); the splash fireball covers the tip
			var rad := 0.55 + 0.07 * best_s
			if tip_r > 0.0 and best_s > reached - 0.45:
				rad = maxf(rad, tip_r)
			if best_d > rad or best_s < 0.12:
				continue
			if _flame_los(best_p, c):
				best = true
				break
		if best:
			z_hit_set[z] = true
	var any_live := false
	for zk in z_hit_set.keys():
		var z := zk as ZombieAI
		if not is_instance_valid(z) or z.dead:
			continue
		z.apply_burn(5.5, 58.0 * dmg_scale, true)
		z.apply_status_damage(float(w["damage"]) * dmg_scale)
		# apply_status_damage already emits hit_confirmed(false, true) on kill — never double-award points!
		if not z.dead:
			any_live = true
	if any_live and _flame_hit_tick_cd <= 0.0:
		_flame_hit_tick_cd = 0.14
		emit_signal("hit_confirmed", false, false)
	if not z_hit_set.is_empty():
		shots_hit += 1
	# Lay down persistent clinging napalm where the stream really lands (never ahead of it), so sweeping builds a
	# roaring fire wall: the contact point once the front has arrived, or under the spent tip at full reach
	if _flame_pool_cd <= 0.0 and space:
		var drop := Vector3.INF
		if has_rib:
			if _rib_hit and _rib_front_reached():
				# Floors take the pool on the spot; on a wall or a body the burning fuel runs down to its foot
				drop = _rib_hit_pos + (_rib_hit_n * 0.35 if absf(_rib_hit_n.y) < 0.6 else Vector3.ZERO)
			elif not _rib_hit and _rib_front_s >= RIB_REACH - 0.05:
				drop = pts[n_s - 1]
		else:
			var sag_dir := (fwd + Vector3(0.0, -0.10, 0.0)).normalized()
			var fq := PhysicsRayQueryParameters3D.create(origin, origin + sag_dir * reach, 1)
			fq.exclude = [get_rid()]
			var fhit := space.intersect_ray(fq)
			drop = (fhit["position"] as Vector3) if not fhit.is_empty() else origin + sag_dir * 7.5
		if drop.is_finite():
			var pool_p := _project_to_floor(drop + Vector3(0.0, 0.15, 0.0))
			if pool_p.distance_to(global_position) >= 1.8 and absf(pool_p.y - global_position.y) <= 3.5 and drop.y - pool_p.y <= 2.6:
				_flame_pool_cd = 0.24
				_spawn_hazard_pool("fire", pool_p, 11.5, 2.65, true)


func _fire_rpg_rocket() -> void:
	var origin := camera.global_position
	var launch_b := _projectile_basis()
	var fwd := -launch_b.z
	var space := get_world_3d().direct_space_state
	var base_dmg := float(WEAPONS[17]["damage"]) * (1.45 if is_weapon_upgraded(17) else 1.0)
	var spawn_p := origin + fwd * 0.65 - launch_b.y * 0.06
	var max_spawn_d := origin.distance_to(spawn_p)
	var spawn_nrm := Vector3.UP
	if space:
		var sq := PhysicsRayQueryParameters3D.create(origin, spawn_p, 1)
		sq.exclude = [get_rid()]
		var sh := space.intersect_ray(sq)
		if not sh.is_empty():
			max_spawn_d = origin.distance_to(sh["position"] as Vector3)
			spawn_p = (sh["position"] as Vector3) + (sh["normal"] as Vector3) * 0.12
			spawn_nrm = sh["normal"] as Vector3
	# Immediate point-blank zombie check so close zombies within 0.65m never let rockets pass through!
	var pb_zh := ZombieAI.raycast_all_zombies(origin, fwd, max_spawn_d)
	if not pb_zh.is_empty():
		_pose_part("warhead", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, false)
		_detonate_rpg(pb_zh["pos"] as Vector3, base_dmg, -fwd, pb_zh["zombie"] as ZombieAI)
		return
	var r_node := Node3D.new()
	# Clone the actual photoreal PBR PG-7V Warhead mesh from weapon_rpg7.glb (AGENTS.md Rule #1!)
	var cloned_wh := false
	if _w_parts.has("warhead"):
		for wn in _w_parts["warhead"]:
			var wmi := wn as MeshInstance3D
			if wmi and wmi.mesh:
				var mi := MeshInstance3D.new()
				mi.mesh = wmi.mesh
				for si in range(wmi.mesh.get_surface_count()):
					var sm := wmi.get_active_material(si)
					if sm: mi.set_surface_override_material(si, sm)
				mi.position = Vector3(0.0, 0.0, 0.35)
				mi.layers = 1
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				r_node.add_child(mi)
				cloned_wh = true
				break
	if not cloned_wh:
		var body := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.012; cm.bottom_radius = 0.042; cm.height = 0.42; cm.radial_segments = 12
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.24, 0.30, 0.18); mat.metallic = 0.35; mat.roughness = 0.55
		cm.material = mat
		body.mesh = cm
		body.rotation.x = -PI * 0.5
		body.layers = 1
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r_node.add_child(body)
	if not OS.has_feature("web"):
		var exhaust := OmniLight3D.new()
		exhaust.position = Vector3(0.0, 0.0, 0.25)
		exhaust.light_color = Color(1.0, 0.56, 0.16)
		exhaust.light_energy = 4.5
		exhaust.omni_range = 6.0
		exhaust.shadow_enabled = false
		exhaust.light_cull_mask = 0xFFFFD
		exhaust.light_volumetric_fog_energy = 0.0
		r_node.add_child(exhaust)
	_fx_parent().add_child(r_node)
	r_node.global_position = spawn_p
	r_node.look_at(spawn_p + fwd * 10.0, Vector3.UP)
	_rockets.append({
		"node": r_node,
		"vel": fwd * 32.0,
		"age": 0.0,
		"dmg": base_dmg,
	})
	_pose_part("warhead", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, false)


func _update_rockets(delta: float) -> void:
	if _rockets.is_empty():
		return
	var space := get_world_3d().direct_space_state
	var i := _rockets.size() - 1
	while i >= 0:
		var r: Dictionary = _rockets[i]
		var node: Node3D = r["node"]
		if not is_instance_valid(node):
			_rockets.remove_at(i)
			i -= 1
			continue
		r["age"] = float(r["age"]) + delta
		var vel: Vector3 = r["vel"]
		vel.y -= 2.2 * delta
		var p0 := node.global_position
		var p1 := p0 + vel * delta
		var step := p1 - p0
		var step_d := step.length()
		var hit_pos := Vector3.ZERO
		var hit_nrm := Vector3.UP
		var direct_z: ZombieAI = null
		var did_hit := false
		if space and step_d > 0.001:
			var q := PhysicsRayQueryParameters3D.create(p0, p1, 1)
			q.exclude = [get_rid()]
			var wh := space.intersect_ray(q)
			var max_zd := p0.distance_to(wh["position"]) if not wh.is_empty() else step_d
			var zh := ZombieAI.raycast_all_zombies(p0, step / step_d, max_zd)
			if not zh.is_empty():
				hit_pos = zh["pos"] as Vector3
				hit_nrm = -(step / step_d)
				direct_z = zh["zombie"] as ZombieAI
				did_hit = true
			elif not wh.is_empty():
				hit_nrm = wh["normal"] as Vector3
				hit_pos = (wh["position"] as Vector3) + hit_nrm * 0.15
				did_hit = true
		if did_hit or float(r["age"]) >= 4.5:
			var dpos := hit_pos if did_hit else p1
			_detonate_rpg(dpos, float(r["dmg"]), hit_nrm, direct_z)
			node.queue_free()
			_rockets.remove_at(i)
		else:
			node.global_position = p1
			node.look_at(p1 + vel.normalized() * 4.0, Vector3.UP)
			r["vel"] = vel
		i -= 1


func _detonate_rpg(pos: Vector3, base_dmg: float, blast_normal: Vector3 = Vector3.UP, direct_target: ZombieAI = null) -> void:
	var dist_p := global_position.distance_to(pos)
	trauma = minf(1.0, trauma + clampf(1.0 - dist_p / 18.0, 0.25, 1.0))
	if sfx_gun and _weapon_audio.size() > 2 and _weapon_audio[2]:
		_play_gun_sfx(_weapon_audio[2], 0.44)
	var radius := 7.5
	for z_raw in ZombieAI._all_zombies.duplicate():
		var z := z_raw as ZombieAI
		if not is_instance_valid(z) or z.dead:
			continue
		var is_direct := (z == direct_target)
		var d_horiz := Vector2(z.global_position.x - pos.x, z.global_position.z - pos.z).length()
		if is_direct or (d_horiz <= radius and absf(z.global_position.y - pos.y) <= 3.8 and _has_aoe_los(pos, z.global_position, blast_normal)):
			var falloff := 1.0 if is_direct else clampf(1.0 - (d_horiz / radius) * 0.65, 0.35, 1.0)
			var dir := (z.global_position + Vector3(0, 1.0, 0) - pos).normalized()
			if dir.length_squared() < 0.01:
				dir = -camera.global_transform.basis.z
			# RPG-7 shaped-charge warhead punches straight through chest armor on direct hits!
			var armor_bypass := (1.0 / maxf(z._chest_armor_mult, 0.35)) if is_direct else 1.0
			z.prime_blast_death(dir, falloff)
			var res := z.apply_shot([{"zone": "CHEST", "pos": z.global_position + Vector3(0, 1.0, 0), "dir": dir, "dmg": base_dmg * falloff * armor_bypass, "dist": d_horiz}], 2)
			if not bool(res.get("corpse_hit", false)):
				emit_signal("hit_confirmed", bool(res.get("headshot", false)), bool(res.get("killed", false)))
			if not z.dead and z.has_method("apply_knockback"):
				z.apply_knockback(dir * (10.0 * falloff))
	if dist_p <= 5.0 and absf(global_position.y - pos.y) <= 3.0 and _has_aoe_los(pos, global_position, blast_normal):
		take_blast_damage(clampf(55.0 * (1.0 - dist_p / 5.0), 14.0, 55.0), pos, "YOUR OWN ROCKET")
	_spawn_hazard_pool("frag_flash", pos, 0.45, 4.2)
	_spawn_hazard_pool("fire", _project_to_floor(pos), 4.5, 2.8)
	_broadcast_blast(pos, radius)
	emit_player_noise(pos, NOISE_EXPLOSION, "explosion")


func get_spread_now() -> float:
	# Live cone half-angle (tangent units) shared by the shot maths and the HUD crosshair
	var w: Dictionary = WEAPONS[current_weapon]
	if bool(w.get("is_melee", false)) or bool(w.get("is_bow", false)):
		return 0.0
	var is_shotgun := (current_weapon == 2 or current_weapon == 9 or current_weapon == 11)
	var mult := (0.55 if is_ads else 1.0) if is_shotgun else (0.14 if is_ads else 0.72)
	var extra := 0.0
	if not is_shotgun:
		var move := clampf(Vector2(velocity.x, velocity.z).length() / 4.1, 0.0, 1.5)
		extra = 0.0065 * move + _spread_bloom * 0.011 + _sprint_blend * 0.012
		if not is_on_floor():
			extra += 0.014
		if is_ads:
			extra *= 0.22
		if is_crouching:
			mult *= 0.8
			extra *= 0.7
	var cone := float(w["spread"]) * mult + extra
	if is_shotgun and has_attachment(current_weapon, "choke"):
		cone *= 0.62 # tightened shot pattern
	if perks.has("deadshot"):
		cone *= 0.6
	return cone


## Armour-defeating multiplier for a weapon: AP rounds / AP flechette (+55%) and Deadshot (+30%) stack.
func get_armor_pierce_mult(idx: int) -> float:
	var k := 1.0
	if has_attachment(idx, "ap_rounds"):
		k *= AP_ARMOR_MULT
	if has_attachment(idx, "ap_flechette"):
		k *= AP_ARMOR_MULT
	if perks.has("deadshot"):
		k *= 1.30
	return k


## True when a hit on `zone` lands on armour: riot helmet / shield, plate carrier, boiler armour, butcher pauldron.
static func _zone_is_armored(z: ZombieAI, zone: String) -> bool:
	if z == null or not is_instance_valid(z):
		return false
	if zone == "SHIELD":
		return true
	if zone == "HEAD":
		var hh = z.get("_helmet_hp")
		if hh != null and float(hh) > 0.0:
			return true
	if zone == "CHEST":
		var cam = z.get("_chest_armor_mult")
		if cam != null and float(cam) < 0.99:
			return true
	if z.variant == ZombieAI.Variant.SIEGE_BRUTE and (zone == "CHEST" or zone == "HEAD"):
		return true
	if z.variant == ZombieAI.Variant.BUTCHER and (zone == "CHEST" or zone == "ARM_L" or zone == "ARM_R"):
		return true
	return false


## Per-hit damage scale from AP upgrades and Deadshot (armoured zones) and Deadshot's headshot bonus.
func _zone_damage_mult(z: ZombieAI, zone: String, armor_k: float) -> float:
	var k := 1.0
	if armor_k > 1.0 and _zone_is_armored(z, zone):
		k *= armor_k
	if zone == "HEAD" and perks.has("deadshot"):
		k *= 1.15
	return k


## Bodycam-side armour feedback from ZombieAI.apply_shot() result flags (all optional).
func _play_armor_feedback(shield: bool, helmet_hit: bool, helmet_broken: bool, armor: bool) -> void:
	if sfx_armor_fb == null:
		return
	var st: AudioStream = null
	var pitch := 1.0
	if helmet_broken and _sfx_helmet_break:
		st = _sfx_helmet_break
		pitch = randf_range(0.96, 1.06)
	elif shield and _sfx_shield_clang:
		st = _sfx_shield_clang
		pitch = randf_range(0.94, 1.08)
	elif (helmet_hit or armor or shield) and _sfx_armor_clank:
		st = _sfx_armor_clank
		pitch = randf_range(1.05, 1.22) if helmet_hit else randf_range(0.9, 1.05)
	if st == null:
		return
	sfx_armor_fb.stream = st
	sfx_armor_fb.pitch_scale = pitch
	sfx_armor_fb.volume_db = -4.0 if helmet_broken else -7.5
	sfx_armor_fb.play()


func get_fire_mode_label(idx: int) -> String:
	var w: Dictionary = WEAPONS[idx]
	if bool(w.get("is_melee", false)):
		return "MELEE"
	if bool(w.get("is_bow", false)):
		return "DRAW"
	if bool(w.get("is_flamethrower", false)):
		return "STREAM"
	if int(w.get("burst_count", 0)) > 1:
		return "BURST"
	if bool(w["auto"]):
		return "AUTO"
	if idx == 2:
		return "PUMP"
	if idx == 7 or idx == 14:
		return "BOLT"
	if idx == 11:
		return "BREAK"
	if idx == 6:
		return "DA"
	return "SEMI"


static func get_penetration(idx: int) -> int:
	# Extra bodies a round passes through
	match idx:
		7, 13, 14: return 2 # full-power rifle cartridges
		1, 8, 10, 12, 6: return 1 # intermediate rifles and the .44
	return 0


static func get_falloff_mult(idx: int, dist: float) -> float:
	# Damage falloff by weapon class: [full-damage range, minimum-damage range, floor]
	var r0 := 30.0
	var r1 := 70.0
	var floor_m := 0.8
	match idx:
		0, 5: # 9mm pistol and SMG
			r0 = 12.0; r1 = 34.0; floor_m = 0.55
		6:
			r0 = 16.0; r1 = 40.0; floor_m = 0.65
		2, 9: # buckshot
			r0 = 6.5; r1 = 22.0; floor_m = 0.30
		11: # sawed-off
			r0 = 4.0; r1 = 13.0; floor_m = 0.22
		7, 13, 14:
			return 1.0
	if dist <= r0:
		return 1.0
	return lerpf(1.0, floor_m, clampf((dist - r0) / (r1 - r0), 0.0, 1.0))


static func describe_weapon(idx: int) -> String:
	# One-line stat readout for purchase prompts and the loadout screen
	var w: Dictionary = WEAPONS[idx]
	if bool(w.get("is_melee", false)):
		return ""
	var pel := int(w["pellets"])
	var dmg_s := ("%dx%d" % [int(w["damage"]), pel]) if pel > 1 else str(int(w["damage"]))
	var rpm := int(round(60.0 / maxf(float(w["fire_rate"]), 0.02)))
	var mode := "AUTO" if bool(w["auto"]) else ("BURST" if int(w.get("burst_count", 0)) > 1 else "SEMI")
	var parts: Array[String] = ["DMG %s" % dmg_s, "%d RPM" % rpm, "MAG %d" % int(w["mag_size"]), mode]
	var pen := get_penetration(idx)
	if pen > 0:
		parts.append("PIERCES %d" % pen)
	return "  ·  ".join(parts)


## Trigger pulled on an empty gun with nothing to reload: the striker / hammer / valve clicks on nothing and the hands
## flinch (the muzzle dips into a recoil that never comes). Rate-limited like a shot, so a held trigger doesn't buzz.
func _dry_fire_click() -> void:
	var cls := _weapon_weight_class(current_weapon)
	var pitch := 0.86 if cls <= 1 else (0.62 if cls == 4 else 0.72)
	_play_reload_sfx(_sfx_flashlight_click, pitch * randf_range(0.97, 1.03), -5.0)
	var wk := _weapon_weight_k(current_weapon)
	_vm_spring_rv += Vector3(-0.26, randf_range(-0.04, 0.04), 0.06) / wk
	_vm_spring_v += Vector3(0.0, -0.010, -0.012) / wk
	if current_weapon == 6:
		_revolver_hammer = 1.0
	fire_cd = maxf(fire_cd, 0.24)


func fire_weapon(is_burst_shot: bool = false) -> bool:
	var w: Dictionary = WEAPONS[current_weapon]
	if ammo_in_mag[current_weapon] <= 0:
		if bool(w.get("is_flamethrower", false)) and ammo_reserve[current_weapon] <= 0:
			emit_signal("status_message", "FLAMETHROWER TANK EMPTY (LIMITED FUEL)")
			_dry_fire_click()
			fire_cd = 0.35
			return false
		if not start_reload() and not is_reloading and ammo_reserve[current_weapon] <= 0:
			_dry_fire_click()
		return false
	ammo_in_mag[current_weapon] -= 1
	shots_fired += 1
	_spread_bloom = minf(1.0, _spread_bloom + (0.34 if not bool(w["auto"]) else 0.16))
	if ammo_in_mag[current_weapon] <= 0:
		weapon_chambered[current_weapon] = false
		if current_weapon == 13:
			# Iconic M1 Garand en-bloc clip PING + the empty steel clip flipping out of the open breech!
			if sfx_casing:
				if _sfx_garand_ping:
					sfx_casing.stream = _sfx_garand_ping
					sfx_casing.pitch_scale = randf_range(0.97, 1.04)
					sfx_casing.play()
				elif not _sfx_shell_clink.is_empty():
					sfx_casing.stream = _sfx_shell_clink[0]
					sfx_casing.pitch_scale = 2.15
					sfx_casing.play()
			_spawn_garand_clip_eject()
	# 3-Round Burst scheduling (FAMAS F1)!
	var b_cnt := int(w.get("burst_count", 0))
	if b_cnt > 1 and not is_burst_shot and ammo_in_mag[current_weapon] > 0:
		_burst_remaining = mini(b_cnt - 1, ammo_in_mag[current_weapon])
		_burst_timer = float(w.get("burst_interval", 0.058))
	# Carry cooldown overshoot on automatic weapons so MP5 (0.068s) fires at true RPM instead of quantizing to 60Hz ticks!
	if bool(w["auto"]):
		fire_cd = maxf(0.0, fire_cd) + float(w["fire_rate"])
	elif not is_burst_shot:
		fire_cd = float(w["fire_rate"])

	var is_sup := has_attachment(current_weapon, "suppressor")
	# The bow family reports from _fire_bow_arrow and the flamethrower once per trigger pull
	if bool(w.get("is_rpg", false)):
		emit_player_noise(global_position, NOISE_ROCKET_LAUNCH, "gunshot")
	elif not (bool(w.get("is_crossbow", false)) or bool(w.get("is_flamethrower", false)) or bool(w.get("is_bow", false))):
		emit_player_noise(global_position, NOISE_SUPPRESSED if is_sup else NOISE_GUNSHOT, "gunshot_suppressed" if is_sup else "gunshot")
	var f_scale_base := float(w["flash_scale"]) * (0.42 if is_sup else 1.0)
	var rb_fx := _rb_active()
	muzzle_elapsed = 0.0
	_muzzle_hold = true
	# REAL BODYCAM: the shot strobes the room (10.5 m of warm light) instead of a 5.5 m flicker at the muzzle
	muzzle_peak_e = (5.6 if rb_fx else 2.8) * f_scale_base * randf_range(0.88, 1.15)
	var flash_rng := 10.5 if rb_fx else 5.5
	if absf(muzzle_light.omni_range - flash_rng) > 0.01:
		muzzle_light.omni_range = flash_rng
		muzzle_light.omni_attenuation = 1.25 if rb_fx else 1.65
	if f_scale_base > 0.05:
		muzzle_light.visible = true
		muzzle_light.light_energy = muzzle_peak_e
		muzzle_vm_light.visible = true
		muzzle_vm_light.light_energy = minf(muzzle_peak_e * 0.38, 1.25)
		_flash_shadow_boost = 1.0
		_barrel_heat_timer = 1.4
		_barrel_heat_step = 0.22

	var m_dist: float = absf((w["muzzle"] as Vector3).z)
	var space := get_world_3d().direct_space_state
	if space:
		var wq := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position - _aim_basis().z * (m_dist + 0.25), 1)
		var whit := space.intersect_ray(wq)
		if whit:
			var safe_d := maxf(0.18, camera.global_position.distance_to(whit["position"]) - 0.16)
			muzzle_light.position = Vector3(0.0, 0.03, -safe_d)
		else:
			muzzle_light.position = w["muzzle"]
		muzzle_vm_light.position = muzzle_light.position

	if f_scale_base > 0.05 and current_weapon != 16:
		muzzle_flash_timer = 0.036
		muzzle_flash_rig.visible = true
		muzzle_flash_rig.rotation.z = randf() * TAU
		# REAL BODYCAM: a larger, hotter flash card (the wide chest lens shrinks the muzzle to a few dozen pixels)
		var fscale: float = f_scale_base * randf_range(0.86, 1.18) * (1.55 if rb_fx else 1.0)
		muzzle_flash_rig.scale = Vector3.ONE * fscale
		var seed_v := randf() * 100.0
		for fi in range(_flash_mats.size()):
			var fm := _flash_mats[fi]
			fm.set_shader_parameter("flash_seed", seed_v)
			fm.set_shader_parameter("cool_t", 0.0)
			fm.set_shader_parameter("intensity", (3.1 if fi == 0 else 2.8) * (1.45 if rb_fx else 1.0))

	if VFXManager.instance and f_scale_base > 0.05:
		VFXManager.instance.spawn_muzzle_sparks(muzzle_flash_rig.global_position, -camera.global_transform.basis.z, current_weapon == 2 or current_weapon == 9 or current_weapon == 11 or current_weapon == 16)

	if muzzle_smoke and f_scale_base > 0.05:
		if _is_compat_renderer or OS.has_feature("web"):
			muzzle_smoke.restart()
			muzzle_smoke.emitting = true
		else:
			var smoke_xf := muzzle_smoke.global_transform.translated_local(Vector3(0.0, 0.02, -0.08))
			for _s in range(2):
				var sv := -camera.global_transform.basis.z * randf_range(0.25, 0.58) + camera.global_transform.basis.x * randf_range(0.08, 0.26) + Vector3(0.0, randf_range(0.36, 0.72), 0.0)
				muzzle_smoke.emit_particle(smoke_xf, sv, Color.WHITE, Color.WHITE, GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_VELOCITY)

	if current_weapon != 2 and current_weapon != 6 and current_weapon != 7 and current_weapon != 11 and current_weapon != 14 and current_weapon != 15 and current_weapon != 16 and current_weapon != 17:
		_eject_brass_casing(w, current_weapon == 9)
	bolt_blowback = 1.0
	if current_weapon == 1:
		_m16_dust_open = true
	if current_weapon == 2:
		shotgun_pump_timer = 0.42
		shotgun_pump_did_sfx = false
	if current_weapon == 6:
		_revolver_cyl_angle += TAU / 6.0
		_revolver_hammer = 1.0
	if current_weapon == 7 or current_weapon == 14:
		_hunting_bolt_timer = 0.78
		_hunting_bolt_did_sfx = false

	var rec_mult := 0.65 if is_sup else 1.0
	if current_weapon == 16:
		# M2 flamethrower: no rifle climb. The wand buzzes with a tight mechanical tremor instead (_update_flame_feel)
		rec_mult = 0.0
	# REAL BODYCAM: the chest lens barely nods with a shot; the wrists take the kick (see the pitch routing below)
	recoil_vel.y += w["recoil_pitch"] * rec_mult * (0.65 if is_ads else 1.0) * (0.45 if rb_fx else 1.0)
	cancel_weapon_inspect()
	# A shot presents the muzzle forward at once: most of the tuck is gone before the first frame of the flash is drawn
	_tuck_fire_relief = TUCK_FIRE_SNAP
	_wall_tuck *= 0.22
	_wall_tuck_v = 0.0
	if deterministic_camera:
		recoil_z += w["recoil_kick"] * rec_mult
	elif current_weapon == 16:
		recoil_z += w["recoil_kick"] * 0.04 # fuel pressure pushes the wand back a hair while it flows
	else:
		# Viewmodel kick is a multi-axis 2nd-order spring (climb, wrist snap, roll, shoulder compression, micro-overshoot)
		recoil_z += w["recoil_kick"] * rec_mult * 0.18
		_fire_recoil_spring(w, rec_mult)
	recoil_roll += randf_range(-0.018, 0.018) * rec_mult * (0.5 if is_ads else 1.0)
	recoil_fov = 1.15 * rec_mult
	trauma = minf(1.0, trauma + (0.28 if (current_weapon == 2 or current_weapon == 9 or current_weapon == 11 or current_weapon == 17) else (0.14 if current_weapon == 1 else (0.02 if current_weapon == 16 else 0.11))))
	# Subtle 1-frame CMOS exposure flash when firing unsuppressed weapons (bodycam auto-iris pulse!)
	if not is_sup and current_weapon != 4 and current_weapon != 15:
		var exp_add := 0.20 if (current_weapon == 2 or current_weapon == 9 or current_weapon == 11 or current_weapon == 17) else (0.08 if current_weapon == 16 else 0.11)
		if rb_fx and current_weapon != 16:
			# Cheap CMOS sensor: the muzzle flash blows the exposure for one frame before the iris catches it
			exp_add = (0.44 if exp_add > 0.15 else 0.32) * clampf(f_scale_base, 0.35, 1.0)
			exposure_kick = minf(0.52, exposure_kick + exp_add)
		else:
			exposure_kick = minf(0.28, exposure_kick + exp_add)
	var climb_kick: float = float(w["recoil_pitch"]) * rec_mult * 0.32
	if rb_fx:
		# ~65 % of the climb jumps the wrists inside the free-aim cone (barrel, sights and rounds go with it) and
		# springs back; only the remaining third walks the torso camera up for good
		var wrist := climb_kick * RB_RECOIL_WRIST * RB_RECOIL_WRIST_GAIN * (0.78 if is_ads else 1.0)
		# impulse sized so the first peak of the damped spring lands on `wrist`
		var wd := sqrt(1.0 - RB_REC_Z * RB_REC_Z)
		var v_k := RB_REC_W / exp(-RB_REC_Z * atan2(wd, RB_REC_Z) / wd)
		_fa_rec_v += Vector2(randf_range(-0.38, 0.38) * wrist, wrist) * v_k
		climb_kick *= 1.0 - RB_RECOIL_WRIST
	pitch = clamp(pitch + climb_kick, -1.35, 1.35)

	# Pooled polyphonic gunshot playback (NEVER swaps stream on an active voice, preserving 100% of reverb tails!)
	var shot_stream: AudioStream = null
	if current_weapon < _weapon_audio_vars.size():
		var vars_arr: Array = _weapon_audio_vars[current_weapon]
		if not vars_arr.is_empty():
			_gun_alt_flip = (_gun_alt_flip + 1) % vars_arr.size()
			shot_stream = vars_arr[_gun_alt_flip]
	elif current_weapon < _weapon_audio.size():
		shot_stream = _weapon_audio[current_weapon]
	# The M2 flamethrower is carried by the continuous looping jet roar (sfx_flame_loop), never per-tick booms
	if shot_stream and current_weapon != 16:
		var pitch_s := randf_range(1.25, 1.38) if is_sup else (0.58 if current_weapon == 17 else randf_range(0.95, 1.04))
		_play_gun_sfx(shot_stream, pitch_s)

	# Specialized non-hitscan weapon dispatchers (Crossbow, Flamethrower, RPG-7)!
	if bool(w.get("is_crossbow", false)):
		_fire_bow_arrow(1.0, 15)
		return true
	if bool(w.get("is_flamethrower", false)):
		_fire_flamethrower(w)
		return true
	if bool(w.get("is_rpg", false)):
		_fire_rpg_rocket()
		return true

	var origin := camera.global_position
	# Rounds leave along the aimed barrel: free-aim offset at the hip, exact camera centre in ADS / deterministic runs
	var aim_b := _aim_basis()
	var fwd := -aim_b.z
	var right := aim_b.x
	var up := aim_b.y
	# Consistent shotgun buckshot spread for M870 (2), Benelli M4 (9), and Sawed-Off DB (11)!
	var is_shotgun := (current_weapon == 2 or current_weapon == 9 or current_weapon == 11)
	var spread: float = get_spread_now()
	var dmg_per_hit: float = float(w["damage"]) * (1.45 if is_weapon_upgraded(current_weapon) else 1.0)
	var pen_left_base := get_penetration(current_weapon)
	var impact_fx_budget := 3 if int(w["pellets"]) > 1 else 1
	var z_hits := {}
	# Weapon-class upgrades: choke stretches buckshot range, Dragon's Breath trades a little punch for fire,
	# flechettes pierce one more body, AP / Deadshot defeat armour
	var choke_k := 1.4 if (is_shotgun and has_attachment(current_weapon, "choke")) else 1.0
	var dragon := is_shotgun and has_attachment(current_weapon, "dragons_breath")
	if dragon:
		dmg_per_hit *= 0.88
		_spawn_dragons_breath_fx(origin, fwd)
	if has_attachment(current_weapon, "ap_flechette"):
		pen_left_base += 1
	var armor_k := get_armor_pierce_mult(current_weapon)

	for _p in range(w["pellets"]):
		var dir := (fwd + right * randf_range(-spread, spread) + up * randf_range(-spread, spread)).normalized()
		var wall_excl: Array[RID] = [get_rid()]
		var wall_hit := {}
		for _retry in range(3):
			var wq_hit := PhysicsRayQueryParameters3D.create(origin, origin + dir * 75.0, 1)
			wq_hit.collide_with_areas = false
			wq_hit.collide_with_bodies = true
			wq_hit.exclude = wall_excl
			wall_hit = space.intersect_ray(wq_hit)
			if wall_hit.is_empty():
				break
			var wc = wall_hit["collider"]
			if wc is InteractableObject and (wc as InteractableObject).kind == InteractableObject.Kind.BARRICADE:
				wall_excl.append((wc as CollisionObject3D).get_rid())
				wall_hit = {}
				continue
			break
		var max_dist := origin.distance_to(wall_hit["position"]) if not wall_hit.is_empty() else 75.0

		# Walk the bullet through bodies: rifle-calibre rounds over-penetrate into whoever stands behind, losing energy each time
		var pierced: Array = []
		var pen_left := pen_left_base
		var carry := 1.0
		var hit_any_body := false
		while true:
			var z_hit := ZombieAI.raycast_all_zombies(origin, dir, max_dist, pierced)
			if z_hit.is_empty():
				break
			var z := z_hit["zombie"] as ZombieAI
			if not is_instance_valid(z):
				break
			hit_any_body = true
			var h_dist := float(z_hit["dist"])
			var hz_s := str(z_hit["zone"])
			if not z_hits.has(z):
				z_hits[z] = []
			(z_hits[z] as Array).append({
				"zone": hz_s,
				"pos": z_hit["pos"],
				"dir": dir,
				"dmg": dmg_per_hit * carry * get_falloff_mult(current_weapon, h_dist / choke_k) * _zone_damage_mult(z, hz_s, armor_k),
				"dist": h_dist,
				"armor_pierce": armor_k,
			})
			if pen_left <= 0 or z.dead:
				break
			pen_left -= 1
			carry *= 0.62
			pierced.append(z)
		if hit_any_body:
			continue

		if not wall_hit.is_empty():
			# Contract with world_builder (Agent B): destructible props take per-round damage, swinging lights get nudged
			var wcol = wall_hit["collider"]
			if wcol != null and is_instance_valid(wcol):
				var w_dist := origin.distance_to(wall_hit["position"])
				var bullet_dmg := dmg_per_hit * get_falloff_mult(current_weapon, w_dist)
				if (wcol as Object).has_method("take_prop_damage"):
					wcol.take_prop_damage(bullet_dmg, wall_hit["position"], dir, "bullet")
				if (wcol as Object).has_method("apply_bullet_impulse"):
					# Gentle by default; shotgun/rifle hits inside 5 m swing the fixture harder
					var close_heavy := w_dist < 5.0 and (is_shotgun or pen_left_base > 0)
					wcol.apply_bullet_impulse(wall_hit["position"], dir, clampf(bullet_dmg / 40.0, 0.2, 1.5) * (1.6 if close_heavy else 1.0))
			if impact_fx_budget > 0:
				impact_fx_budget -= 1
				if VFXManager.instance:
					VFXManager.instance.spawn_surface_impact(wall_hit["position"], wall_hit["normal"], dir, wall_hit["collider"], current_weapon)

	var any_zombie_hit := false
	var any_live_hit := false
	var any_live_headshot := false
	var any_gore_crunch := false
	var fb_shield := false
	var fb_helmet := false
	var fb_helmet_broken := false
	var fb_armor := false
	for z_key in z_hits.keys():
		var z := z_key as ZombieAI
		var arr: Array = z_hits[z_key]
		var res := z.apply_shot(arr, current_weapon)
		var is_hs := bool(res.get("headshot", false))
		var killed := bool(res.get("killed", false))
		var corpse_hit := bool(res.get("corpse_hit", false))
		var did_dismember := bool(res.get("dismembered", false))
		fb_shield = fb_shield or bool(res.get("shield_hit", false))
		fb_helmet = fb_helmet or bool(res.get("helmet_hit", false))
		fb_helmet_broken = fb_helmet_broken or bool(res.get("helmet_broken", false))
		fb_armor = fb_armor or bool(res.get("armor_hit", false))
		if dragon and is_instance_valid(z) and not z.dead:
			z.apply_burn(3.2, 30.0)
		any_zombie_hit = true
		any_gore_crunch = any_gore_crunch or is_hs or did_dismember
		if not corpse_hit:
			any_live_hit = true
			any_live_headshot = any_live_headshot or is_hs
			emit_signal("hit_confirmed", is_hs, killed)

	if any_live_hit:
		shots_hit += 1
	if any_zombie_hit:
		if sfx_hit:
			var pool := _sfx_hit_head if any_gore_crunch else _sfx_hit_flesh
			if not pool.is_empty():
				sfx_hit.stream = pool[randi() % pool.size()]
				sfx_hit.pitch_scale = randf_range(0.92, 1.08)
				sfx_hit.play()
		if any_live_hit and sfx_hit_tick and _sfx_hit_confirm:
			sfx_hit_tick.stream = _sfx_hit_confirm
			sfx_hit_tick.pitch_scale = 1.18 if any_live_headshot else 0.96
			sfx_hit_tick.play()
	if fb_shield or fb_helmet or fb_helmet_broken or fb_armor:
		_play_armor_feedback(fb_shield, fb_helmet, fb_helmet_broken, fb_armor)
	return true


## Dragon's Breath: a gout of burning magnesium sparks streaming out of the muzzle.
func _spawn_dragons_breath_fx(origin: Vector3, fwd: Vector3) -> void:
	var mz := muzzle_flash_rig.global_position if is_instance_valid(muzzle_flash_rig) else origin + fwd * 0.6
	var right := camera.global_transform.basis.x
	var up := camera.global_transform.basis.y
	for _k in range(4 if OS.has_feature("web") else 10):
		var v := (fwd + right * randf_range(-0.09, 0.09) + up * randf_range(-0.06, 0.09)).normalized() * randf_range(11.0, 21.0)
		_spawn_flame_ember(mz + fwd * randf_range(0.05, 0.6), v, randf_range(0.25, 0.55))
	muzzle_peak_e *= 1.35


func get_looked_interactable() -> InteractableObject:
	if interact_ray and interact_ray.is_colliding():
		var c = interact_ray.get_collider()
		if c is InteractableObject:
			return c
	return null


func try_interact() -> String:
	var obj := get_looked_interactable()
	if obj:
		var msg := obj.interact(game_manager, self)
		if msg != "":
			emit_signal("status_message", msg)
		return msg
	return ""


## A Bloater's chest-sac blast hits the player through take_damage(pdmg, sac_pos); recognise it by the detonated
## exploder whose sac sits at from_pos so Blast Shield applies without touching ZombieAI.
func _is_bloater_blast(from_pos: Vector3) -> bool:
	if from_pos == Vector3.ZERO:
		return false
	for z_raw in ZombieAI._all_zombies:
		var z := z_raw as ZombieAI
		if z == null or not is_instance_valid(z) or z.variant != ZombieAI.Variant.EXPLODER:
			continue
		var det = z.get("_exploder_detonated")
		if det == null or not bool(det):
			continue
		if (z.global_position + Vector3(0.0, 1.0, 0.0)).distance_to(from_pos) < 0.35:
			return true
	return false


func take_damage(amount: float, from_pos: Vector3 = Vector3.ZERO) -> void:
	if dead:
		incoming_attacker = null
		return
	# Melee guard: a blow from the front is parried outright inside the window, otherwise mostly soaked
	if _melee_blocking and current_weapon == 3:
		amount = _melee_defend(amount, from_pos)
		if amount <= 0.0:
			return
	else:
		incoming_attacker = null
	if damage_invuln > 0.0 or god_mode:
		return
	if perks.has("blastshield") and _is_bloater_blast(from_pos):
		amount *= BLASTSHIELD_SELF_MULT
	damage_invuln = 0.35
	if _bow_drawing:
		cancel_bow_draw(true)
	health = max(0.0, health - amount)
	damage_taken_total += amount
	regen_delay = 3.5 if perks.has("adrenal") else 5.0
	last_damage_dir = from_pos
	last_damage_time = Time.get_ticks_msec() * 0.001
	_melee_charging = false
	_melee_charge = 0.0
	damage_flash = min(1.0, damage_flash + clampf(0.35 + amount / 45.0, 0.45, 0.85))
	ads_lockout = 0.22
	trauma = minf(1.0, trauma + clampf(0.25 + amount / 60.0, 0.3, 0.7))
	hit_glitch = clampf(amount / 70.0, 0.14, 0.42)
	hit_ca_boost = 0.018

	var kick_side := 1.0
	if from_pos != Vector3.ZERO:
		var local_src := camera.global_transform.basis.inverse() * (from_pos - camera.global_position).normalized()
		hit_dir_screen = Vector2(clampf(local_src.x, -1.0, 1.0), clampf(-local_src.y, -1.0, 1.0))
		kick_side = -signf(local_src.x) if absf(local_src.x) > 0.08 else (1.0 if randf() < 0.5 else -1.0)
	else:
		hit_dir_screen = Vector2(0.0, 0.2)
		kick_side = 1.0 if randf() < 0.5 else -1.0

	hit_roll_kick += kick_side * 0.12
	hit_pitch_kick += randf_range(0.05, 0.09)

	if sfx_slash and not _sfx_player_slash.is_empty():
		sfx_slash.stream = _sfx_player_slash[randi() % _sfx_player_slash.size()]
		sfx_slash.pitch_scale = randf_range(0.92, 1.08)
		sfx_slash.play()
	if sfx_hurt and _sfx_player_hurt:
		sfx_hurt.stream = _sfx_player_hurt
		sfx_hurt.pitch_scale = randf_range(0.94, 1.06)
		sfx_hurt.play()

	if health <= 0.0:
		dead = true
		_reset_time_scale()
		stop_melee_block()
		_melee_counter_window = 0.0
		_burst_remaining = 0
		_burst_timer = 0.0
		if grabbed_by != null:
			end_grab(false)
		if _quick_melee_active:
			_quick_melee_active = false
			_melee_timer = 0.0
			for ri in range(_weapon_rigs.size()):
				if is_instance_valid(_weapon_rigs[ri]):
					_weapon_rigs[ri].visible = (ri == current_weapon)
		emit_signal("player_died")


func heal_full(reset_unlocks: bool = false) -> void:
	_clear_concussion()
	health = max_health
	dead = false
	velocity = Vector3.ZERO
	is_ads = false
	_ads_blend = 0.0
	recoil_vel = Vector2.ZERO
	trauma = 0.0
	damage_flash = 0.0
	damage_invuln = 0.0
	hit_glitch = 0.0
	hit_ca_boost = 0.0
	_base_head_roll = 0.0
	head.rotation.z = 0.0
	_reset_bodycam_layers()
	cancel_bow_draw(false)
	# Clear all live/stuck world arrows cleanly on restart!
	for a: Dictionary in _arrows:
		if is_instance_valid(a.get("node")):
			(a["node"] as Node).queue_free()
	_arrows.clear()
	for g: Dictionary in _grenades:
		if is_instance_valid(g.get("node")):
			(g["node"] as Node).queue_free()
	_grenades.clear()
	_cancel_grenade_throw(true)
	_grenade_cd = 0.0
	_melee_parry_hold = 0.0
	_melee_parry_whip = 0.0
	_melee_guard_brace = 0.0
	for h: Dictionary in _hazards:
		if is_instance_valid(h.get("node")):
			_recycle_floor_cards(h)
			(h["node"] as Node).queue_free()
	_hazards.clear()
	_clear_scorches()
	if is_instance_valid(_pool_fire_light):
		_pool_fire_light.light_energy = 0.0
		_pool_fire_e = 0.0
	for gp: Dictionary in _gfx_parts:
		if is_instance_valid(gp.get("node")):
			(gp["node"] as Node).queue_free()
	_gfx_parts.clear()
	_streaks.clear()
	if _streak_mesh:
		_streak_mesh.clear_surfaces()
	for sn in _grenade_sfx_nodes:
		if is_instance_valid(sn):
			sn.queue_free()
	_grenade_sfx_nodes.clear()
	for r: Dictionary in _rockets:
		if is_instance_valid(r.get("node")):
			(r["node"] as Node).queue_free()
	_rockets.clear()
	for fj: Dictionary in _flame_jets:
		if is_instance_valid(fj.get("node")):
			(fj["node"] as Node).queue_free()
	_flame_jets.clear()
	for pn in _flame_puff_pool:
		if is_instance_valid(pn):
			pn.queue_free()
	_flame_puff_pool.clear()
	for fe: Dictionary in _flame_embers:
		if is_instance_valid(fe.get("node")):
			(fe["node"] as Node).queue_free()
	_flame_embers.clear()
	_clear_napalm_ribbon()
	_flame_firing_timer = 0.0
	_flame_hit_tick_cd = 0.0
	_flamer_flare = 0.0
	_flame_was_firing = false
	_flame_tremor = 0.0
	_flame_vib_p = Vector3.ZERO
	_flame_vib_r = Vector3.ZERO
	_flame_light_k = 0.0
	if is_instance_valid(_flame_light):
		_flame_light.visible = false
	_clear_soot()
	_delayed_sfx.clear()
	_melee_drag_timer = 0.0
	_clear_grenade_aim()
	if sfx_flame_loop and sfx_flame_loop.playing:
		sfx_flame_loop.stop()
	if is_instance_valid(_flamer_pilot_node):
		_flamer_pilot_node.visible = false
	_bow_nock_sfx_played = false
	_burst_remaining = 0
	_burst_timer = 0.0
	_flame_pool_cd = 0.0
	_flame_emit_window = 0.0
	_flame_emit_accum = 0.0
	_quick_melee_active = false
	_melee_timer = 0.0
	_melee_hitstop_timer = 0.0
	_melee_charging = false
	_melee_charge = 0.0
	_melee_charge_pose = 0.0
	_melee_lunge_timer = 0.0
	_shove_cd = 0.0
	_reset_time_scale()
	stamina = max_stamina
	_stamina_regen_delay = 0.0
	_melee_winded = false
	stop_melee_block()
	_melee_block_cd = 0.0
	_melee_guard_pose = 0.0
	_melee_counter_window = 0.0
	_melee_counter_target = null
	_melee_is_counter = false
	_melee_kick_kind = ""
	_lmb_pending = false
	_melee_tap_buffer = 0.0
	incoming_attacker = null
	parry_flash = 0.0
	blood_splash = 0.0
	_kick_tilt = 0.0
	_stomp_drop = 0.0
	_guard_jolt = 0.0
	_clear_snow_fx()
	if not _thrown.is_empty():
		_return_thrown_weapon(false)
	if reset_unlocks:
		set_melee_blood(0.0, "*")
	grabbed_by = null
	grab_struggle = 0.0
	grab_immunity = 0.0
	slow_timer = 0.0
	slow_mult = 1.0
	_ext_vel = Vector3.ZERO
	regen_delay = 0.0
	last_damage_time = -99.0
	if reset_unlocks:
		shots_fired = 0
		shots_hit = 0
		damage_taken_total = 0.0
		perks.clear()
		max_health = 100.0
		health = max_health
		last_hit_by = ""
		firearm_slots = [0]
		special_slot = -1
		owned_melee = ["knife"]
		select_melee_weapon("knife")
		grenade_counts = {"frag": 2, "molotov": 1, "shock": 1}
		equipped_grenade = "frag"
		weapon_attachments.clear()
		_sync_unlocked_from_loadout()
		upgraded_weapons.resize(WEAPONS.size())
		weapon_chambered.resize(WEAPONS.size())
		for wi in range(WEAPONS.size()):
			upgraded_weapons[wi] = false
			weapon_chambered[wi] = true
		equipped_melee_id = "knife"
		for k in _melee_nodes.keys():
			if is_instance_valid(_melee_nodes[k]):
				(_melee_nodes[k] as Node3D).visible = (str(k) == "knife")
		_sync_melee_left_grip()
		_equip_weapon(0, true)
	for i in range(WEAPONS.size()):
		if reset_unlocks or not is_no_refill_weapon(i):
			ammo_in_mag[i] = get_weapon_mag_size(i)
			ammo_reserve[i] = WEAPONS[i]["reserve_max"]
			weapon_chambered[i] = true


## Everything a story-campaign checkpoint restores, as plain values. A thrown melee weapon is still on loan, so it is
## listed as carried. Unlock flags are not stored: import_campaign_loadout derives them from the slots.
func export_campaign_loadout() -> Dictionary:
	var melee: Array = Array(owned_melee).duplicate()
	var melee_id := equipped_melee_id
	if not _thrown.is_empty():
		var mid := str(_thrown["id"])
		if not melee.has(mid) and not (mid == "bat" and melee.has("bat_spiked")):
			melee.append(mid)
		if melee_id == "":
			melee_id = mid
	var attach := {}
	for k in weapon_attachments:
		attach[int(k)] = (weapon_attachments[k] as Dictionary).duplicate()
	return {
		"version": 1,
		"health": health,
		"max_health": max_health,
		"stamina": stamina,
		"current_weapon": current_weapon,
		"firearm_slots": Array(firearm_slots).duplicate(),
		"special_slot": special_slot,
		"owned_melee": melee,
		"equipped_melee_id": melee_id,
		"ammo_in_mag": Array(ammo_in_mag).duplicate(),
		"ammo_reserve": Array(ammo_reserve).duplicate(),
		"weapon_chambered": Array(weapon_chambered).duplicate(),
		"upgraded_weapons": Array(upgraded_weapons).duplicate(),
		"weapon_attachments": attach,
		"grenade_counts": grenade_counts.duplicate(),
		"equipped_grenade": equipped_grenade,
		"perks": perks.duplicate(),
		"flashlight_on": flashlight_on,
	}


## Restores a loadout from export_campaign_loadout (also after a JSON round trip). Anything in flight is put away first,
## unknown weapons are dropped, and the unlock flags are rebuilt from the restored slots.
func import_campaign_loadout(data: Dictionary) -> void:
	if data.is_empty():
		return
	if not _thrown.is_empty():
		_return_thrown_weapon(false)
	if is_grenade_throwing():
		_cancel_grenade_throw(true)
	cancel_bow_draw(false)
	stop_melee_block()
	dead = false
	max_health = maxf(1.0, float(data.get("max_health", 100.0)))
	health = clampf(float(data.get("health", max_health)), 1.0, max_health)
	stamina = clampf(float(data.get("stamina", max_stamina)), 0.0, max_stamina)
	_stamina_regen_delay = 0.0
	_melee_winded = false
	perks = (data.get("perks", {}) as Dictionary).duplicate()

	var count := WEAPONS.size()
	var slots: Array[int] = []
	for v in data.get("firearm_slots", [0]):
		var wi := int(v)
		if wi >= 0 and wi < count and wi != 3 and not bool(WEAPONS[wi].get("is_special", false)) and not slots.has(wi) and slots.size() < MAX_FIREARM_SLOTS:
			slots.append(wi)
	if slots.is_empty():
		slots.append(0)
	firearm_slots = slots
	var spec := int(data.get("special_slot", -1))
	special_slot = spec if spec >= 0 and spec < count and bool(WEAPONS[spec].get("is_special", false)) else -1

	var attach: Dictionary = data.get("weapon_attachments", {})
	weapon_attachments.clear()
	for k in attach:
		var wi := int(k)
		if wi >= 0 and wi < count:
			weapon_attachments[wi] = (attach[k] as Dictionary).duplicate()
	var upg: Array = data.get("upgraded_weapons", [])
	upgraded_weapons.resize(count)
	for i in range(count):
		upgraded_weapons[i] = bool(upg[i]) if i < upg.size() else false
	var mags: Array = data.get("ammo_in_mag", [])
	var reserve: Array = data.get("ammo_reserve", [])
	var chambered: Array = data.get("weapon_chambered", [])
	weapon_chambered.resize(count)
	for i in range(count):
		ammo_in_mag[i] = int(mags[i]) if i < mags.size() else get_weapon_mag_size(i)
		ammo_reserve[i] = int(reserve[i]) if i < reserve.size() else int(WEAPONS[i]["reserve_max"])
		weapon_chambered[i] = bool(chambered[i]) if i < chambered.size() else true

	var gren: Dictionary = data.get("grenade_counts", {})
	grenade_counts = {"frag": int(gren.get("frag", 0)), "molotov": int(gren.get("molotov", 0)), "shock": int(gren.get("shock", 0))}
	var g_id := str(data.get("equipped_grenade", "frag"))
	equipped_grenade = g_id if grenade_counts.has(g_id) else "frag"

	var melee: Array[String] = []
	for v in data.get("owned_melee", ["knife"]):
		var mid := str(v)
		if MELEE_CATALOG.has(mid) and not melee.has(mid):
			melee.append(mid)
	owned_melee = melee
	var melee_id := str(data.get("equipped_melee_id", ""))
	if not melee.has(melee_id):
		melee_id = melee[0] if not melee.is_empty() else ""
	select_melee_weapon(melee_id) # also rebuilds unlocked_weapons from the slots

	for wi: int in firearm_slots:
		ensure_weapon_rig(wi)
	if special_slot >= 0:
		ensure_weapon_rig(special_slot)
	var cur := int(data.get("current_weapon", firearm_slots[0]))
	if cur < 0 or cur >= count or not unlocked_weapons[cur]:
		cur = firearm_slots[0]
	_equip_weapon(cur, true)
	set_flashlight_silent(bool(data.get("flashlight_on", false)))
