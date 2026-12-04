extends RefCounted
class_name ChapterDef
## Schema of one SUB-LEVEL ZERO chapter: everything CampaignWorld (geometry, culling, navigation, devices) and
## CampaignDirector (bodies, items, power, alarms, holdouts, checkpoints, story, chapter changes) need. Neither of them
## holds a chapter coordinate or id: a chapter is this data plus the geometry builder and the story hooks a subclass
## overrides. A chapter lives in its own chapter_NN_*.gd, its spoken lines in scripts/campaign/voice_chN.gd.
##
## Formats (room ids, sleeper ids, item ids and door ids are the chapter's own; keep them unique within the chapter)
##   rooms():         [{id, zone (HUD sector name), boxes: [AABB, ...]}]      first room whose box holds a point wins
##   portals():       [{a, b, box: AABB (the opening), door: "" | door id, see_through: bool}]
##   doors():         [{id, room, type: "swing_pair" | "swing" | "portcullis" | "slide_pair", pos, yaw, width, height,
##                    initial: 0..1}]  the chapter builds the leaves (CampaignWorld.make_door, then add_leaf /
##                    add_blocker, or CampaignWorld.add_lift_leaves)
##   items():         [{id, room, kind, pos, yaw, size, offset, ...}]  built by the chapter with CampaignWorld.make_item.
##                    Every kind accepts: label, requires_flag + refusal (prompt shown until the flag is set),
##                    sets_flag, noise (metres), sound (CampaignAudio kind), line (voice id), toast, checkpoint.
##       door / pry          door: id; pry also needs: melee id, needs_label, needs_detail, open_time
##       pickup_melee        melee: "crowbar" | "fire_axe" | ..., keep_melee (stays the equipped blade)
##       pickup_firearm      weapon: index or name ("M870", "MP5A3"), mag, reserve (rounds), equip (default true).
##                           Already owned: only the reserve rounds are added.
##       pickup_throwable    grenade: "frag" | "molotov" | "shock", count
##       pickup_ammo         rounds, weapon (default the G17)
##       pickup_part         (nothing extra)
##       pickup_key          sets_flag names the key
##       pickpocket          target: sleeper id, requires_target_dormant (true), silent_if_light_off (true: the beam on
##                           while taking it wakes him), follow (true: rides the target's hips), follow_offset (Vector3
##                           in the body's own space), refusal_awake, loud_toast, light_detail
##       glass_case          pos = pane centre, yaw: the pane faces +Z, pane: Vector2(width, height), reveals: [item
##                           ids locked behind the glass], key_flag + key_label (quiet unlock), hinge (-1 left, 1 right).
##                           [E] without the key, a bullet or a blade shatters it (14 m glass noise).
##       breaker             a switch listed by breaker_circuits()
##       holdout             holdout: holdout id
##       lore / crank / button / custom   (custom: once, default true)
##   low_zones():     [{under: AABB, mouth: AABB}]  crouch-only crawlspaces (`under` reaches a capsule radius past the
##                    low ceiling; `mouth` is the approach where a crouching player is made small enough to enter)
##   warmup_views():  [{pos, yaw, pitch}]  the web loader draws the staged chapter once from each
##   sleepers():      [{id, variant, pose, pos, yaw, shroud: bool, tag: "", proximity, boss: bool (never resettles),
##                    shroud_style: "" | "body_bag" (FLOOR pose only), hide, gear}]    live DORMANT bodies
##   corpses():       [{id, variant, pose, pos, yaw, shroud, shroud_style, hide: [mesh names], gear}]    dead for good
##   triggers():      [{id, box: AABB, checkpoint}]                            fire once per run, saved in checkpoints
##   checkpoints():   {id: {pos, yaw, label}}
##   cameras():       [{id, pos, yaw, pitch}]                                 fixed audit views
##   golden_path():   [{pos, act: "" | item id}]                              the walk the pacing budget is measured on
##
##   light_groups():  [{id, zone (darkness zone, default the id), rooms: [ids] (default the fixtures' rooms),
##                    fixtures: [{pos (fixture centre, under the ceiling), yaw, room, id}], delay (before the first tube),
##                    stagger (0.45 s between tubes), color, energy_forward, energy_compat, range,
##                    wake_dwell (1.2 s a body under a lit tube takes), wake_reach (1.7 m across the floor),
##                    dark_pose ("STANDING": how the woken settle again), settle_delay (2.0 s)}]
##                    Fixtures are shootable DestructibleProps, dark until their circuit is thrown. Every fixture of a
##                    zone broken: awake non-boss sleepers in its rooms settle once they lose the player (light off or
##                    line of sight broken). Keep <= 4 omnis reaching any one mesh.
##   breaker_circuits(): [{id, breakers: [item ids, all required], groups: [group ids, tick-on order], sets_flag, line,
##                    partial_line}]
##   alarms():        [{id, sources: [screamer sleeper ids] ([] = any screamer), wakes: [sleeper ids], rooms: [room ids],
##                    radius (26 m, through walls), cap (awake limit, default 6), stagger (0.18 s), once (true),
##                    shriek_on_wake (a woken source screams as soon as it is up), flag, line}]
##   holdouts():      [{id, seconds, start_trigger: trigger id (or an item of kind "holdout"), close: [door ids],
##                    open: [door ids, opened when it ends], strobes: [{pos, room, color}], vents: [Vector3],
##                    events: [{at (seconds), wake: [sleeper ids], spawn: [{variant, pos, yaw}], line, sound}],
##                    label, sets_flag, done_line, checkpoint}]
##   beacons():       [{id, room, pos, color, mode: "pulse" | "rotate", period, energy_forward, energy_compat, range}]
##                    unshadowed emergency lamps (counts toward the <= 4 omnis per mesh budget)
##
## Scares (CampaignDirector runs both from this data; every `pos` and waypoint is a floor point at y = 0 that is on the
## navigation mesh with 0.8 m clear all round, and nothing here may move a wall or a floor):
##   stalkers():      [{id, variant, waypoints: [Vector3, ...] (two or more; it is put out on the one farthest from the
##                    player with stone between them, never nearer than 8 m),
##                    start_trigger: trigger id | start_item: item id | start_flag: flag (none: from the chapter's first
##                    moment), sleeper: sleeper id (instead of a fresh body, that sleeper takes up the beat: roused if
##                    it sleeps, adopted as it is if it is up),
##                    speed_scale (0.5 of its pace), stalk (true: it works toward the waypoint nearest the player that
##                    the player is not looking at, never one within keep_off, 3.0 m; false: it walks them in order,
##                    there and back, or round with loop: true), dwell: [min, max] seconds it stands at each waypoint,
##                    alert_dist (5.0 m: this close with a line to the player it charges), ambush_on_back (true: it
##                    also charges a back kept turned on it inside back_dist, 9.0 m), stare_break (2.6 s: a beam on it
##                    from beyond alert_dist stops it dead, staring; taken off, it slips away to the far end of its
##                    beat; held this long, it charges), hears (9.0: a noise at least this many metres loud that
##                    carries to it sets it off; running always does),
##                    lose_after (0 = never: seconds out of the player's sight after which a hunting one goes back to
##                    prowling),
##                    sound ("stalker_scrape": what it is heard by while it prowls; "" = silent) + sound_every:
##                    [min, max] + sound_db, hunt_sound + hunt_db (a sound the moment it charges),
##                    grace (1.0 s before anything it does can land), enrage (3.0 s of sprint), hp_scale, gear,
##                    line (voice id, said the first time it charges)}]
##                    A live body that prowls instead of sleeping. Killed ones stay dead across a checkpoint; a live one
##                    is put back on its beat.
##   ambushes():      [{id, trigger: trigger id | item: item id | flag: flag | box: AABB (the last two are checked five
##                    times a second, so they can wait on requires_flag), requires_flag, unless_flag,
##                    chance (1.0: rolled once per run, so not every run is the same), delay (seconds),
##                    spawn: [{variant, pos, alt (used when `pos` is being looked at or is too near), yaw (default:
##                    facing the player), id, hp_scale}]  (a body is only ever set down unwatched: in the lamp's dark
##                    cut, or out of the player's view; stared at for 6 s it is given up),
##                    wake: [sleeper ids: up at once, no tell], backup: [spawn specs used when everybody in `wake` is
##                    dead], grace (1.2 s before anything this ambush sends can land a blow), enrage (seconds of
##                    sprint),
##                    slam_door: door id (an open door with a handle of its own slams shut; the handle works again),
##                    flicker: seconds (the flashlight stutters, then cuts out for the last 0.25 s),
##                    sound: "ambush_sting" | "door_slam_heavy" | "pipe_bang" | "stalker_scrape" | any CampaignAudio
##                    kind, sound_at: Vector3 (default: the door, the first body, else behind the player), sound_db,
##                    reposition: {id | ids: [the first still asleep], pos, yaw, pose ("STANDING"), wake (true: it comes
##                    the moment the player sees it within wake_dist, 7.0 m, or after wake_after, 10 s, if they never
##                    look), window (25 s to find a moment when neither place is in view)},
##                    trauma (camera jolt, 0..1), line (voice id), line_now, toast}]
##                    Fire once per run and are saved with the checkpoint. Whatever they spawn is not.

# ---- the campaign ----------------------------------------------------------------------------------------------------

## The chapters in play order: id -> script. Adding a chapter is adding a line here (and its voice_chN.gd to
## VoiceManifest).
const REGISTRY := {
	"ch1_oubliette": "res://scripts/campaign/chapters/chapter_01_oubliette.gd",
	"ch2_cellblock": "res://scripts/campaign/chapters/chapter_02_cellblock.gd",
	"ch3_cold_storage": "res://scripts/campaign/chapters/chapter_03_cold_storage.gd",
	"ch4_plant": "res://scripts/campaign/chapters/chapter_04_plant.gd",
	"ch5_surface": "res://scripts/campaign/chapters/chapter_05_surface.gd",
}

## Extra chapters registered at runtime (verification labs); never part of the shipped campaign order.
static var _extra: Dictionary = {}

## Wording of every campaign prompt, toast and loading line. A chapter overrides single entries with text_overrides().
const TEXT := {
	"load_assets": "LOADING CAMPAIGN...", "load_assets_detail": "CHAPTER ASSETS",
	"load_build": "BUILDING THE CHAPTER...", "load_nav": "LOADING NAVIGATION MESH...",
	"load_nav_detail": "CHAPTER PATHFINDING", "load_warm": "WARMING UP THE FEED...",
	"load_warm_bodies": "INFECTED, SIDEARM & BLADE", "load_warm_gore": "IMPACT & GORE", "load_warm_rooms": "ROOMS",
	"prompt_ammo": "[E] TAKE 9MM ROUNDS", "toast_ammo": "+%d 9MM ROUNDS", "detail_ammo": "+%d ROUNDS",
	"prompt_ammo_other": "[E] TAKE %s ROUNDS", "toast_ammo_other": "+%d %s ROUNDS",
	"prompt_lore": "[E] PLAY THE RECOVERED BODYCAM", "toast_lore": "BODYCAM EVIDENCE RECOVERED",
	"prompt_crank": "[E] HOLD  —  CRANK THE WINCH", "detail_crank": "GATE %d%%",
	"prompt_stand": "[STEP INSIDE FIRST]",
	"prompt_takedown": "[V]  SILENT TAKEDOWN (KNIFE)", "prompt_takedown_blade": "[LMB]  SILENT TAKEDOWN (KNIFE)",
	"prompt_firearm": "[E] TAKE THE %s", "toast_firearm": "%s ACQUIRED", "toast_firearm_ammo": "+%d %s ROUNDS",
	"prompt_throwable": "[E] TAKE %s", "toast_throwable": "+%d %s",
	"prompt_key": "[E] TAKE THE KEY", "prompt_pickpocket": "[E] LIFT THE KEY RING", "toast_pickpocket": "KEY RING TAKEN",
	"refusal_pickpocket": "HE'S UP — PUT HIM DOWN FIRST", "toast_pickpocket_loud": "THE BEAM WAKES HIM",
	"detail_pickpocket_light": "NOT WITH THE LIGHT ON",
	"prompt_glass": "[E] SMASH THE GLASS", "prompt_glass_key": "[E] UNLOCK THE CABINET", "toast_glass_key": "CABINET UNLOCKED",
	"prompt_breaker": "[E] THROW THE BREAKER", "toast_breaker": "BREAKER CLOSED  %d / %d", "toast_breaker_on": "CIRCUIT LIVE",
	"prompt_holdout": "[E] START THE CYCLE", "holdout_label": "PURGE CYCLE",
	"debrief_end": "END OF AVAILABLE CHAPTERS", "transit_sub": "SUB-LEVEL TRANSFER",
}


static func first_id() -> String:
	return str(REGISTRY.keys()[0])


static func has(chapter_id: String) -> bool:
	return REGISTRY.has(chapter_id) or _extra.has(chapter_id)


## Adds a chapter outside the campaign order (verification labs only).
static func register(chapter_id: String, script_path: String) -> void:
	_extra[chapter_id] = script_path


static func ids() -> Array:
	var out: Array = REGISTRY.keys()
	out.append_array(_extra.keys())
	return out


static func script_of(chapter_id: String) -> GDScript:
	var path := str(REGISTRY.get(chapter_id, _extra.get(chapter_id, REGISTRY[first_id()])))
	return load(path) as GDScript


static func create(chapter_id: String) -> ChapterDef:
	return script_of(chapter_id).new() as ChapterDef


static func registry() -> Dictionary:
	var out := {}
	for chapter_id: String in ids():
		out[chapter_id] = script_of(chapter_id)
	return out


## Every prop GLB any chapter loads by name.
static func all_glbs() -> Array:
	var out: Array = []
	for chapter_id: String in ids():
		for g: String in create(chapter_id).glb_list():
			if not out.has(g):
				out.append(g)
	return out


func text(key: String) -> String:
	var own := text_overrides()
	return str(own[key]) if own.has(key) else str(TEXT.get(key, ""))


func text_overrides() -> Dictionary:
	return {}


# ---- identity --------------------------------------------------------------------------------------------------------

func id() -> String:
	return ""


func number() -> int:
	return 0


func title() -> String:
	return ""


## "" until the next chapter exists; the debrief card offers CONTINUE when it is set.
func next_chapter() -> String:
	return ""


## Camera stamp while this chapter runs.
func unit_stamp() -> String:
	return ""


func nav_path() -> String:
	return ""


## Navigation bake window.
func bounds() -> AABB:
	return AABB()


## Prop GLB names (assets/models/<name>.glb) this chapter uses. Any other asset must be named by a full res:// literal in
## the chapter script so tools/list_unused_assets.gd keeps it in the web export.
func glb_list() -> Array:
	return []


## {ambient: Color, ambient_compat: float, ambient_forward: float, fog_density: float, volumetric_density: float,
##  fog_color: Color (Compatibility fog tint), volumetric_albedo: Color (Forward+ fog tint)}
func environment() -> Dictionary:
	return {}


# ---- layout ----------------------------------------------------------------------------------------------------------

func rooms() -> Array:
	return []


func portals() -> Array:
	return []


func doors() -> Array:
	return []


func items() -> Array:
	return []


func sleepers() -> Array:
	return []


func corpses() -> Array:
	return []


func triggers() -> Array:
	return []


func checkpoints() -> Dictionary:
	return {}


func first_checkpoint() -> String:
	return ""


func player_start() -> Dictionary:
	return {"pos": Vector3.ZERO, "yaw": 0.0}


## Where the menu camera sits.
func title_view() -> Dictionary:
	return {"pos": Vector3.ZERO, "yaw": 0.0}


func cameras() -> Array:
	return []


func golden_path() -> Array:
	return []


func low_zones() -> Array:
	return []


## Where the web loader looks from while it draws the staged chapter once (default: the audit cameras).
func warmup_views() -> Array:
	return cameras()


# ---- shared devices --------------------------------------------------------------------------------------------------

func light_groups() -> Array:
	return []


func breaker_circuits() -> Array:
	return []


func alarms() -> Array:
	return []


func holdouts() -> Array:
	return []


func beacons() -> Array:
	return []


# ---- scares ----------------------------------------------------------------------------------------------------------

## Bodies that prowl the dark between waypoints and hunt the player from behind or round a corner.
func stalkers() -> Array:
	return []


## One-off jump scares set off by a trigger box, an item or a flag.
func ambushes() -> Array:
	return []


# ---- geometry --------------------------------------------------------------------------------------------------------

## Builds the static geometry through the world's helpers. `world` is a CampaignWorld.
func build(_world: Node3D) -> void:
	pass


## The build split into [label, Callable] steps so the web loader can yield between rooms.
func build_steps(world: Node3D) -> Array:
	return [[title(), build.bind(world)]]


## Optional own look for one light fixture: add meshes under `body`, add the lamps to body.linked_lights and the glowing
## materials to body.glow_mats, set body.fx_center and add a BoxShape3D collider. Return false for the stock tube.
func build_fixture(_world: Node3D, _body: Node3D, _spec: Dictionary, _group: Dictionary) -> bool:
	return false


# ---- set pieces the director runs from data --------------------------------------------------------------------------

## {item, door, seconds, noise_radius, noise_every, lamp (node name), wakes: [[progress, sleeper id], ...],
##  done_line, and for a winch that starts without its handle: part (the pickup_part item id), spindle_prompt,
##  spindle_detail, spindle_flag, spindle_line, fit_prompt, fit_toast, fitted_flag}
func crank_spec() -> Dictionary:
	return {}


## {door (the lift doors), line (played over black), card_title, card_sub}
func finale_spec() -> Dictionary:
	return {}


## {line, black_seconds, fade_seconds, line_at, cues: [[seconds, sound], ...] (heard over the black; default: two creaks
## and a breath)}
func cold_open() -> Dictionary:
	return {}


## [{pos, sound (a CampaignAudio kind or a scare sound), every: [min, max], db, roam (metres: each time it sounds from
## somewhere new within this far of `pos`, so nobody learns where the pipe is)}]
func ambience() -> Array:
	return []


## {title, sub} of the card shown while the campaign travels into this chapter.
func transit_card() -> Dictionary:
	return {"title": title(), "sub": text("transit_sub")}


# ---- kit --------------------------------------------------------------------------------------------------------------

## Starting kit of a fresh run that carries nothing over (never called on a checkpoint restore or a chapter change).
func apply_starting_kit(_player: Node) -> void:
	pass


## After the kit carried from the previous chapter was imported (add or take away what the story says).
func apply_carried_kit(_player: Node) -> void:
	pass


## Extra firearm indices the warm-up should draw (item pickups are drawn anyway).
func warmup_weapons() -> Array:
	return []


## Extra ZombieAI.Variant ints spawned dynamically (outside sleepers/corpses/holdouts) that warm-up should draw.
func warmup_variants() -> Array:
	return []


# ---- story hooks (director is a CampaignDirector) --------------------------------------------------------------------

## A fresh start of this chapter (`carried` = the kit came from the previous chapter).
func on_chapter_start(_director: Node, _carried: bool) -> void:
	pass


## Re-applies world state that follows from saved flags (raised gates and the like; moved bodies, doors, power, broken
## fixtures and cases are restored by the director).
func on_restore(_director: Node) -> void:
	pass


func on_trigger(_director: Node, _trigger_id: String) -> void:
	pass


## After the director handled an item (opened, pried, picked up).
func on_item_used(_director: Node, _item_id: String) -> void:
	pass


## Non-null replaces the prompt the director would show for this item ("" hides it).
func item_prompt(_director: Node, _item: Node) -> Variant:
	return null


## The first time the knife could silently take a given sleeper.
func on_takedown_offer(_director: Node, _sleeper_id: String) -> void:
	pass


func on_sleeper_woke(_director: Node, _sleeper_id: String, _cause: String) -> void:
	pass


## Any body died; `sleeper_id` is "" for a holdout wave or other spawned enemy.
func on_enemy_died(_director: Node, _sleeper_id: String, _cause: String) -> void:
	pass


func on_circuit_powered(_director: Node, _circuit_id: String) -> void:
	pass


func on_fixture_broken(_director: Node, _fixture_id: String) -> void:
	pass


## Every fixture of a darkness zone is broken.
func on_zone_dark(_director: Node, _zone: String) -> void:
	pass


func on_alarm(_director: Node, _alarm_id: String, _source_id: String) -> void:
	pass


## `how`: "key" or "broken".
func on_case_opened(_director: Node, _item_id: String, _how: String) -> void:
	pass


func on_holdout_event(_director: Node, _holdout_id: String, _index: int) -> void:
	pass


func on_holdout_done(_director: Node, _holdout_id: String) -> void:
	pass


## A stalker stopped prowling and came for the player. `cause`: "close", "back", "stare", "noise" or "damage".
func on_stalker_hunt(_director: Node, _stalker_id: String, _cause: String) -> void:
	pass


## An ambush went off (after the director staged everything its data asked for).
func on_ambush(_director: Node, _ambush_id: String) -> void:
	pass


## Called every live frame for the chapter's own set pieces.
func on_tick(_director: Node, _delta: float) -> void:
	pass


## Called when the player emits noise (footsteps, shots, flamethrower, cranks, glass).
func on_noise(_director: Node, _pos: Vector3, _radius: float, _kind: String) -> void:
	pass


## Short diegetic goal line; the overlay shows it as a fading toast whenever it changes.
func objective(_director: Node) -> String:
	return ""
