extends RefCounted
class_name AutoGraphics
## Auto performance governor. It sits beside the three quality presets (their numbering and saved values are untouched)
## and trims work the player barely sees when a machine cannot hold frame rate.
##
## Two kinds of knob:
##   * LIVE (no reallocation, no shader change, safe mid-fight): zombie LOD and shadow distances, ember / soot / scorch
##     caps, corpse / ragdoll / decal caps, flashlight reach (which is also its shadow range).
##   * TRANSITION (reallocate render targets): 3D render scale and shadow atlas size. They only move when the caller
##     says the screen is black, through commit_transition().
##
## Every knob is a scale on the shipped value, so the FULL tier is exactly the game without a governor.

const POTATO := 0
const BALANCED := 1
const FULL := 2
const TIER_NAMES: Array[String] = ["POTATO", "BALANCED", "FULL"]

const TIERS: Array[Dictionary] = [
	{"lod": 0.62, "shadow": 0.62, "particles": 0.40, "corpses": 0.50, "decals": 0.50, "reach": 0.70,
			"render_scale": 0.85, "atlas": 1024},
	{"lod": 0.82, "shadow": 0.80, "particles": 0.70, "corpses": 0.70, "decals": 0.75, "reach": 0.85,
			"render_scale": 1.0, "atlas": 2048},
	{"lod": 1.0, "shadow": 1.0, "particles": 1.0, "corpses": 1.0, "decals": 1.0, "reach": 1.0,
			"render_scale": 1.0, "atlas": 8192},
]

const FLASHLIGHT_REACH := 26.0 # PlayerBodycam's beam range at the FULL tier

const SLOW_MS := 23.8 # slower than ~42 FPS counts towards a step down
const HEALTHY_MS := 18.2 # 55 FPS or better: nothing is ever taken away
const FAST_MS := 17.4 # headroom needed before a step back up
const SLOW_HOLD_S := 4.0
const FAST_HOLD_S := 20.0
const COOLDOWN_S := 10.0

# Current values, read by ZombieAI / PlayerBodycam / VFXManager. Static so those need no reference to GameManager;
# GameManager resets them every time a game scene starts.
static var tier: int = FULL
static var lod_scale: float = 1.0
static var shadow_scale: float = 1.0
static var particle_scale: float = 1.0
static var corpse_scale: float = 1.0
static var decal_scale: float = 1.0
static var reach_scale: float = 1.0
static var render_scale: float = 1.0 # transition knob
static var atlas_cap: int = 8192 # transition knob

var ms_ema: float = 16.7
var ceiling: int = FULL # the tier the hardware started at; recovery never climbs past it
var changes: int = 0
var _slow_s: float = 0.0
var _fast_s: float = 0.0
var _cooldown: float = 0.0


static func reset() -> void:
	set_tier(FULL)
	commit_transition()


## Live knobs only.
static func set_tier(t: int) -> void:
	tier = clampi(t, POTATO, FULL)
	var row: Dictionary = TIERS[tier]
	lod_scale = float(row["lod"])
	shadow_scale = float(row["shadow"])
	particle_scale = float(row["particles"])
	corpse_scale = float(row["corpses"])
	decal_scale = float(row["decals"])
	reach_scale = float(row["reach"])


## Apply the current tier's render-target knobs. Call only while the screen is black; returns true when they moved.
static func commit_transition() -> bool:
	var row: Dictionary = TIERS[tier]
	var sc := float(row["render_scale"])
	var at := int(row["atlas"])
	var moved := not is_equal_approx(sc, render_scale) or at != atlas_cap
	render_scale = sc
	atlas_cap = at
	return moved


## `base` entries scaled for the current tier, never fewer than `at_least` (or `base`, if that is smaller).
static func cap(base: int, scale: float, at_least: int = 1) -> int:
	return clampi(int(round(float(base) * scale)), mini(at_least, base), base)


## Starting tier from the GPU renderer string (on the web, the unmasked WEBGL_debug_renderer_info name).
static func tier_for_adapter(adapter_name: String) -> int:
	var a := adapter_name.to_lower()
	for kw in ["swiftshader", "llvmpipe", "softpipe", "basic render", "microsoft basic", "software"]:
		if kw in a:
			return POTATO
	if "uhd" in a or "iris" in a:
		return BALANCED
	for kw in ["hd graphics", "mali", "powervr", "gma "]:
		if kw in a:
			return POTATO
	if "radeon graphics" in a or "radeon(tm) graphics" in a or "vega" in a or "adreno" in a:
		return BALANCED
	for kw in ["nvidia", "geforce", "rtx", "quadro", "radeon rx", "radeon pro", "apple"]:
		if kw in a:
			return FULL
	if "intel" in a:
		return FULL if " arc" in a else BALANCED
	return BALANCED # unknown or withheld by the browser


## Starting tier on the web: the adapter's tier, at most BALANCED on phones and tablets (mobile GPUs, "Apple GPU"
## included, never start at FULL)
static func start_tier_for(adapter_name: String) -> int:
	var t := tier_for_adapter(adapter_name)
	if TouchControls.is_mobile_web():
		t = mini(t, BALANCED)
	return t


func begin(start_tier: int) -> void:
	set_tier(start_tier)
	ceiling = tier
	ms_ema = 16.7
	changes = 0
	_slow_s = 0.0
	_fast_s = 0.0
	_cooldown = 0.0


## Feed one live-match frame. Returns -1 / +1 when the tier changed (re-apply the live knobs), else 0.
func update(delta: float) -> int:
	if delta <= 0.0 or delta > 0.25:
		return 0 # a loading stall or an alt-tab is not a frame time
	ms_ema = lerpf(ms_ema, clampf(delta * 1000.0, 2.0, 100.0), 0.05)
	_cooldown = maxf(0.0, _cooldown - delta)
	if ms_ema > SLOW_MS:
		_slow_s += delta
	elif ms_ema <= HEALTHY_MS:
		_slow_s = 0.0
	else:
		_slow_s = maxf(0.0, _slow_s - delta)
	_fast_s = _fast_s + delta if ms_ema < FAST_MS else 0.0
	if _cooldown > 0.0:
		return 0
	var step := 0
	if _slow_s >= SLOW_HOLD_S and tier > POTATO:
		step = -1
	elif _fast_s >= FAST_HOLD_S and tier < ceiling:
		step = 1
	if step != 0:
		set_tier(tier + step)
		changes += 1
		_slow_s = 0.0
		_fast_s = 0.0
		_cooldown = COOLDOWN_S
	return step


static func describe() -> Dictionary:
	return {"tier": TIER_NAMES[tier], "lod_scale": lod_scale, "shadow_scale": shadow_scale,
			"particle_scale": particle_scale, "corpse_scale": corpse_scale, "decal_scale": decal_scale,
			"flashlight_reach_m": FLASHLIGHT_REACH * reach_scale, "render_scale": render_scale, "atlas_cap": atlas_cap}
