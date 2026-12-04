extends Node
class_name CampaignDirector
## Runs a story chapter on top of GameManager: bodies, wake rules, interactables, the crank, power and light, alarms,
## timed holdouts, checkpoints, story triggers, voice and overlay, the finale and the change to the next chapter. Every
## coordinate, id and set-piece number comes from the running ChapterDef; GameManager calls into this wherever Horde
## mode would run waves.
##
## Darkness is containment: a sleeper wakes to a flashlight held on it for longer than FLASH_DWELL (a quick sweep is
## safe), to a body within PROXIMITY metres, or to a noise that carries to it (PlayerBodycam.noise_emitted). Damage
## wakes it on its own (ZombieAI.dormant_disturb), except a knife swing, which kills it where it sleeps
## (CampaignZombie). Every wake is reported once through ZombieAI.dormant_woke. A lit fixture overhead exposes a
## sleeper the way a held beam does; a Screamer's cry carries through walls to the bodies its alarm names.

signal chapter_ready
signal chapter_completed
## A chapter change has built the next chapter and handed the player back
signal chapter_changed(chapter_id: String)

const WAKE_POLL := 0.2 # 5 Hz
const FLASH_DWELL := 1.2
const FLASH_HALF_ANGLE_DEG := 22.0 # the hot spot of the 55 degree beam
const FLASH_RANGE := 14.0
const PROXIMITY := 2.2
## Creeping (crouched) closes the distance a sleeper notices: inside it, a knife (reach 2.15 m) can be used unheard
const CROUCH_PROXIMITY := 0.9
const WAKE_TELL := 0.65
## Noise and light never have more than this many up at once (damage always wakes)
const AWAKE_CAP := 6
## A noise with no open way to a body only reaches this share of its radius
const SOUND_THROUGH_WALL := 0.35
const MP5_INDEX := 5
## Boots hammering on stone carry: running past a sleeper is never silent. Walking and creeping are.
const SPRINT_NOISE := 6.0
const SPRINT_NOISE_EVERY := 0.45
const SPRINT_SPEED_MIN := 4.6 # a walk tops out at 4.1
const WARM_ROOMS_FROM := 0.74 # loading bar where the web room warm-up starts
## The player's capsule (see PlayerBodycam) and its size inside a crawlspace
const STAND_HEIGHT := 1.72
const CRAWL_HEIGHT := 1.12
## How close a crouched knife is offered as a silent kill (the swing reaches 2.15 m)
const TAKEDOWN_RANGE := 2.0
const TAKEDOWN_AIM_DOT := 0.8
## A prone body lies a few millimetres off the floor: sight to it is tested this far up, so the floor never hides it
const TAKEDOWN_SIGHT_LIFT := 0.12
## Health a chapter is never entered below
const HEALTH_FLOOR := 50.0
## A lit fixture exposes what lies within this far across the floor (light groups may override: wake_reach)
const GLARE_REACH := 1.7
## An alarm also takes the sleepers sharing the screamer's room, this close
const ALARM_NEAR := 8.0
const ALARM_RADIUS := 26.0
## How long a source woken by "shriek_on_wake" may take to get up before its cry is given up
const SHRIEK_WINDOW := 8.0
## The settings of the world a chapter change hands on to the next one
const WORLD_SETTINGS := ["user_pom_level", "user_voxel_gi_enabled", "user_vol_fog_enabled", "user_ssr_enabled",
		"user_ssao_enabled", "quality_preset", "real_bodycam_lighting", "debug_lock_env"]
const LAMP_RED := Color(1.0, 0.10, 0.05)
const LAMP_GREEN := Color(0.18, 1.0, 0.32)
## Close-range exposure: campaign bodies are drier and darker than the Horde set, so the beam never clips them
const SKIN_DARKEN := 0.62
const CLOTH_DARKEN := 0.60
const SKIN_WET_MAX := 0.45
const CLOTH_WET_MAX := 0.15
const SKIN_TINT_DEFAULT := Color(1.06, 1.02, 0.98)
const CLOTH_TINT_DEFAULT := Color(0.55, 0.56, 0.52)
## Scare sounds that ship as recordings; every other sound kind is a CampaignAudio one-shot. A kind neither knows falls
## back to the nearest thing the project always has.
const SCARE_SOUNDS := {
	"ambush_sting": "res://assets/audio/ambush_sting.wav",
	"door_slam_heavy": "res://assets/audio/door_slam_heavy.wav",
}
const SCARE_FALLBACK := {"ambush_sting": "groan", "door_slam_heavy": "slam", "pipe_bang": "clank", "stalker_scrape": "creak"}
## A prowler is never put on its beat nearer the player than this, nor anywhere the player has a line to
const STALKER_SPAWN_MIN := 8.0
const STALKER_SOUND_RANGE := 26.0
## A turned back has to stay turned this long before a prowler takes it
const STALKER_BACK_HOLD := 0.6
## Nothing an ambush sends is ever spawned nearer the player than this
const AMBUSH_MIN_DIST := 2.8
## How long an ambush waits for a moment when its spawn point is not being looked at before it gives the body up
const AMBUSH_PATIENCE := 6.0
## The flashlight sputter ends in a dark cut this long (or 55% of a shorter sputter)
const SPUTTER_DARK := 0.25
const SPUTTER_TAIL := 0.16

var gm: GameManager = null
var voice: CampaignVoice = null
var overlay: CampaignOverlay = null
## id -> {id, z, spec, shroud, husk, corpse, pose, tag, lit, glare, proximity}
var bodies: Dictionary = {}
## One entry per wake: {id, pose, cause, dwell, t}. Read by verification and telemetry.
var wake_log: Array[Dictionary] = []
var takedown_log: Array[Dictionary] = []
var flags: Dictionary = {}
var fired: Dictionary = {} # trigger id -> true
var used: Dictionary = {} # item id -> true
var elapsed := 0.0
var takedowns := 0
var woken := 0
var evidence := 0
var checkpoint_id := ""
var loading := false
var finishing := false
var completed := false
var cranking := false
## Shared devices: live circuits, shot-out fixtures, cabinets ("key" | "broken"), finished holdouts, raised alarms
var power: Dictionary = {}
var broken_fixtures: Dictionary = {}
var case_state: Dictionary = {}
var holdouts_done: Dictionary = {}
var alarm_log: Array[Dictionary] = [] # {alarm, source, woken: [ids], t}
var resettle_log: Array[Dictionary] = [] # {id, zone, t}
## Scares. Off: no prowler is put out and no ambush goes off (verification walks that need an empty corridor).
var scares_enabled := true
var stalker_log: Array[Dictionary] = [] # {id, event: "spawn" | "freeze" | "hunt" | "dead", cause, t}
var ambush_log: Array[Dictionary] = [] # {id, event: "fired" | "skipped" | "bodies" | "moved", t}

var _chapter_fallback: ChapterDef = null
var _sleeper_ids: Array[String] = []
var _calm_cache: Dictionary = {}
var _generation := 0
var _pristine := false
var _poll_accum := 0.0
var _crank := 0.0
var _crank_noise_t := 0.0
var _ratchet_t := 0.0
var _crank_woken: Dictionary = {}
var _pending: Array = [] # [seconds left, Callable]
var _open_t := -1.0
var _open_fast := -1.0
var _open_cues: Dictionary = {}
var _finish_t := 0.0
var _finish_step := 0
var _objective_line := ""
var _ambient: Array = [] # {player, t, min, max}
var _damage_base := 0.0
var _damage_mark := 0.0
## Bodies under a sheet are kept apart from the live infected, so the weapon light treats a sleeper and a corpse alike
var _covered_root: Node3D = null
var _relocated: Dictionary = {} # sleeper id -> [x, y, z, yaw, pose]
var _sprint_t := 0.0
var _crawl_small := false
var _crawl_forced := false
var _takedown_offered: Dictionary = {}
var takedown_target: String = "" # the sleeper the knife is being offered against
var _switching := false # a chapter change owns the screen
var _carry: Dictionary = {} # the kit the next fresh start brings with it
var _entry_kit: Dictionary = {} # the kit this chapter was entered with ({} = its own starting kit)
var _title_labels: Dictionary = {} # title card label -> [template, what was written]
var _holdout: Dictionary = {} # the running one: {spec, t, events, next, was_open}
var _spawned: Array = [] # enemies spawned by holdouts and chapter hooks
var _dark: Dictionary = {} # zone -> true once every fixture of it is broken
var _calm_time: Dictionary = {} # sleeper id -> seconds it has had nothing to find in the dark
var _shriek: Dictionary = {} # sleeper id -> seconds left to cry out once it is up
var _stalkers: Dictionary = {} # stalker id -> {spec, z, state, idx, dir, wait, stare, unlit, back, sound_t}
var _stalkers_dead: Dictionary = {} # stalker id -> true (saved)
var _ambushes_fired: Dictionary = {} # ambush id -> true from the moment it is tripped
var _ambushes_done: Dictionary = {} # ambush id -> true once it has played out (saved)
var _ambush_live: Array = [] # running ambushes: {spec, t, stage, at, wait, left: [spawn specs still to place]}
var _ambush_watch: Array = [] # jobs waiting on the player: {kind: "slam" | "move" | "found", t, ...}
var _slammed: Dictionary = {} # door id -> true while a slammed door has not been opened again (saved)
var _scare_owner: ChapterDef = null # the chapter the two lists below were read from
var _stalker_specs: Array = []
var _ambush_specs: Array = []
var _scare_streams: Dictionary = {} # sound kind -> AudioStream
var _sputter: Dictionary = {} # the running flashlight sputter: {t, len, dark, seed}
var _sputter_saved: Array = [] # [Light3D, energy] pairs dimmed for the frame being drawn
var _sputter_cone := false # the beam cone was hidden for the frame being drawn


func setup(game_manager: GameManager) -> void:
	gm = game_manager
	process_mode = Node.PROCESS_MODE_PAUSABLE
	# verification walks that want the corridors as empty as they were: godot ... -- --no-scares
	scares_enabled = not OS.get_cmdline_user_args().has("--no-scares")


func _exit_tree() -> void:
	_end_crawl()
	_end_sputter()
	if _covered_root != null and is_instance_valid(_covered_root):
		_covered_root.queue_free()
	_calm_cache.clear()
	_scare_streams.clear()
	CampaignShroud.release()
	CampaignAudio.release()


func _world() -> CampaignWorld:
	return gm.world as CampaignWorld if gm != null else null


func chapter() -> ChapterDef:
	var w := _world()
	if w != null and w.chapter != null:
		return w.chapter
	if _chapter_fallback == null:
		_chapter_fallback = ChapterDef.create(ChapterDef.first_id())
	return _chapter_fallback


func player_start() -> Array:
	var s := chapter().player_start()
	return [s["pos"], float(s["yaw"])]


func title_yaw() -> float:
	return float(chapter().title_view().get("yaw", 0.0))


# ---- GameManager hooks -----------------------------------------------------------------------------------------------

## The goal line is the overlay's own fading toast; the Horde objective widget stays empty.
func objective() -> Dictionary:
	return {}


## Called after GameManager filled the shared HUD context; `campaign_hud` hides every Horde-only widget.
func fill_hud_context(ctx: Dictionary) -> void:
	ctx["campaign_stamp"] = chapter().title()
	ctx["campaign_hud"] = true
	ctx["unit_stamp"] = chapter().unit_stamp()


## Replaces the Horde kill pay-outs: only the run statistics move.
func on_zombie_died(z: ZombieAI, is_headshot: bool, cause: String) -> void:
	gm.kills += 1
	if is_headshot:
		gm.headshots += 1
	if not loading:
		chapter().on_enemy_died(self, (z as CampaignZombie).sleeper_id if z is CampaignZombie else "", cause)


## The chapter's own debrief (no wave, points or best-run records). REDEPLOY resumes the last checkpoint.
func on_player_died() -> void:
	cranking = false
	_end_crawl()
	_offer_takedown(null)
	_pending.clear()
	_shriek.clear()
	_ambush_live.clear()
	_ambush_watch.clear()
	_end_sputter()
	_stop_holdout()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if voice:
		voice.stop_all()
	if gm.hud == null:
		return
	var p := gm.player
	var cp: Dictionary = chapter().checkpoints().get(checkpoint_id, {})
	gm.hud.show_defeat({"info": chapter().title()}, "SIGNAL LOST", [
		["CHAPTER", "%02d" % chapter().number()],
		["CHECKPOINT", str(cp.get("label", "—"))],
		["TIME", _clock(elapsed)],
		["KILLS", str(gm.kills)],
		["HEADSHOTS", str(gm.headshots)],
		["DAMAGE TAKEN", str(int(damage_taken()))],
		["SLEEPERS WOKEN", str(woken)],
		["KILLED BY", p.last_hit_by if p.last_hit_by != "" else "THE INFECTED"],
	])


func on_extraction_complete() -> void:
	gm._stop_evac_fx()


## A broken prop's noise already reached the sleepers through noise_emitted; there are no salvage drops down here.
## Lamps and cabinet glass also change the chapter's state.
func on_prop_broken(prop: Node, _at_pos: Vector3) -> void:
	if loading:
		return
	if prop is CampaignFixture:
		_on_fixture_broken(prop as CampaignFixture)
	elif prop is CampaignGlassCase:
		_open_case((prop as CampaignGlassCase).case_id, "broken")


# ---- chapter lifecycle -----------------------------------------------------------------------------------------------

## Behind the menu: the chapter staged and the player's lamp on its title view, so the feed shows where the story starts.
func show_title() -> void:
	if _switching or gm.player == null or _world() == null:
		return
	_ensure_ui()
	reset_chapter()
	_place_player(chapter().title_view())
	gm.player.set_flashlight_silent(true)
	_spawn_chapter()
	_pristine = true
	_world().update_zone_culling(gm.player.camera)
	# The HUD writes its record line after this call, so the title is relabelled one step later
	_label_title.call_deferred()


## The core title card still names the R0 preview; name the chapter that is actually loaded.
func _label_title() -> void:
	if gm.hud == null or gm.hud.title_panel == null:
		return
	var number_text := "CHAPTER %d" % chapter().number()
	for n in gm.hud.title_panel.find_children("*", "Label", true, false):
		var l := n as Label
		var seen: Array = _title_labels.get(l, ["", ""])
		# a label the HUD has just rewritten is a fresh template; one still showing our text is relabelled from the old
		var template := l.text if l.text.contains("CHAPTER 0") else (str(seen[0]) if l.text == str(seen[1]) else "")
		if template == "":
			continue
		l.text = template.replace("CHAPTER 0 PREVIEW", chapter().title()).replace("CHAPTER 0", number_text)
		_title_labels[l] = [template, l.text]


## Starts or resumes the chapter. The load runs behind the black curtain; `chapter_ready` fires when it is playable.
## The save decides which chapter a deploy belongs to: another one than the built one is travelled to first.
func begin_chapter() -> void:
	if _switching:
		return
	_ensure_ui()
	var want := CampaignCheckpoint.boot_chapter(chapter().id())
	if want != chapter().id() and load_chapter(want, CampaignCheckpoint.carry_into(want)):
		return
	var save := CampaignCheckpoint.resumable(chapter().id())
	var keep := _pristine
	if not keep:
		reset_chapter()
	_pristine = false
	_generation += 1
	loading = true
	if overlay:
		overlay.reset()
		overlay.set_curtain(1.0)
	gm.player.input_enabled = false
	_connect_player()
	_load(save, _generation)


func _load(save: Dictionary, generation: int) -> void:
	# Two frames so the black curtain is on screen before any body is built
	var tree := get_tree()
	await tree.process_frame
	await tree.process_frame
	if generation != _generation or not is_inside_tree():
		return
	var w := _world()
	if bodies.is_empty():
		_spawn_chapter()
	_build_ambience()
	if save.is_empty():
		# booted straight into the chapter after a finished one (quit on its debrief card): its kit still comes along
		if _carry.is_empty():
			_carry = CampaignCheckpoint.carry_into(chapter().id())
		_start_fresh()
	else:
		_restore(save)
	gm.apply_transition_graphics()
	if w.nav_region != null:
		w.swap_navigation(w.nav_region.navigation_mesh)
	w.update_zone_culling(gm.player.camera)
	loading = false
	if gm.game_active and not tree.paused and not gm.player.dead:
		gm.player.input_enabled = true
	chapter_ready.emit()


func _start_fresh() -> void:
	var p := gm.player
	var c := chapter()
	_place_player(c.player_start())
	var carried := not _carry.is_empty()
	if carried:
		p.import_campaign_loadout(_carry)
		p.health = clampf(maxf(HEALTH_FLOOR, p.health), 1.0, p.max_health)
		c.apply_carried_kit(p)
		_entry_kit = p.export_campaign_loadout()
	else:
		c.apply_starting_kit(p)
		_entry_kit = {}
	_carry = {}
	gm.kills = 0
	gm.headshots = 0
	_damage_base = 0.0
	_damage_mark = p.damage_taken_total
	_save(c.first_checkpoint())
	c.on_chapter_start(self, carried)
	_start_stalkers()
	_open_cues.clear()
	_open_fast = -1.0
	if c.cold_open().is_empty():
		_open_t = -1.0
		if overlay:
			overlay.set_curtain(1.0)
			overlay.fade_curtain(0.0, 1.6)
	else:
		_open_t = 0.0


func _restore(save: Dictionary) -> void:
	var p := gm.player
	var c := chapter()
	var w := _world()
	p.heal_full(true)
	p.import_campaign_loadout(save["loadout"])
	p.health = clampf(maxf(HEALTH_FLOOR, float(save.get("health", p.max_health))), 1.0, p.max_health)
	_entry_kit = (save.get("entry", {}) as Dictionary).duplicate(true)
	var pos: Array = save["pos"]
	_place_player({"pos": Vector3(float(pos[0]), float(pos[1]), float(pos[2])), "yaw": float(save.get("yaw", 0.0))})
	p.set_flashlight_silent(bool(save.get("flashlight", false)))
	checkpoint_id = str(save.get("checkpoint", c.first_checkpoint()))
	flags = (save.get("flags", {}) as Dictionary).duplicate()
	for t in save.get("triggers", []):
		fired[str(t)] = true
	for id in save.get("pickups", []):
		used[str(id)] = true
		if w.items.has(str(id)):
			(w.items[str(id)] as CampaignInteractable).set_spent(true)
	for id2 in save.get("doors", []):
		if w.doors.has(str(id2)):
			used["open:" + str(id2)] = true
			(w.doors[str(id2)] as CampaignDoor).set_fraction(1.0)
	_set_crank(float(save.get("crank", 0.0)))
	var states: Dictionary = save.get("sleepers", {})
	var moved: Dictionary = save.get("relocated", {})
	for mid in moved:
		var m: Array = moved[mid]
		var pose := str(m[4])
		# Killed after it had got up: it lies where it was, it does not stand there dead
		if pose == "STANDING" and str(states.get(mid, "dormant")) != "dormant":
			pose = "FLOOR"
		relocate_sleeper(str(mid), Vector3(float(m[0]), float(m[1]), float(m[2])), float(m[3]), pose)
	for sid in states:
		var st := str(states[sid])
		if st == "dormant" or not bodies.has(str(sid)):
			continue
		_restore_dead(bodies[str(sid)], st)
	_restore_devices(save)
	_restore_scares(save)
	elapsed = float(save.get("elapsed", 0.0))
	takedowns = int(save.get("takedowns", 0))
	woken = int(save.get("woken", 0))
	evidence = int(save.get("evidence", 0))
	gm.kills = int(save.get("kills", 0))
	gm.headshots = int(save.get("headshots", 0))
	_damage_base = float(save.get("damage_taken", 0.0))
	_damage_mark = p.damage_taken_total
	c.on_restore(self)
	_open_t = -1.0
	if overlay:
		overlay.set_curtain(1.0)
		overlay.fade_curtain(0.0, 1.6)


func _restore_dead(rec: Dictionary, how: String) -> void:
	var z := rec["z"] as CampaignZombie
	if not is_instance_valid(z) or z.dead:
		return
	z.make_corpse()
	z.taken_down = how == "taken"
	var shroud: Variant = rec["shroud"]
	if shroud != null and is_instance_valid(shroud):
		if how == "taken":
			(shroud as CampaignShroud).stain(z._bone_w(z.spine2_bone))
		else:
			z.remove_meta(&"under_shroud")
			z.visible = true
			(shroud as CampaignShroud).set_covered(false)


## Puts the built chapter back to its first moment. `keep_screen` leaves the overlay as it is (a chapter change).
func reset_chapter(keep_screen := false) -> void:
	if _switching and not keep_screen:
		return # nothing may reset a chapter that is being replaced
	_generation += 1
	loading = false
	finishing = false
	completed = false
	cranking = false
	_pristine = false
	_finish_t = 0.0
	_finish_step = 0
	_open_t = -1.0
	_poll_accum = 0.0
	_clear_bodies()
	flags.clear()
	fired.clear()
	used.clear()
	wake_log.clear()
	takedown_log.clear()
	_pending.clear()
	_crank_woken.clear()
	_relocated.clear()
	_takedown_offered.clear()
	_stop_holdout()
	power.clear()
	broken_fixtures.clear()
	case_state.clear()
	holdouts_done.clear()
	alarm_log.clear()
	resettle_log.clear()
	_dark.clear()
	_calm_time.clear()
	_shriek.clear()
	_reset_scares()
	for node: Variant in _spawned:
		if is_instance_valid(node):
			(node as Node).queue_free()
	_spawned.clear()
	_sprint_t = 0.0
	_end_crawl()
	_offer_takedown(null)
	elapsed = 0.0
	takedowns = 0
	woken = 0
	evidence = 0
	checkpoint_id = ""
	_objective_line = ""
	_damage_base = 0.0
	if gm != null and gm.player != null:
		_damage_mark = gm.player.damage_taken_total
	if _world() != null:
		_world().reset_dynamic()
		_set_crank(0.0)
	if voice:
		voice.stop_all()
	if overlay and not keep_screen:
		overlay.reset()


func _place_player(spot: Dictionary) -> void:
	var p := gm.player
	p.global_position = spot["pos"]
	p.velocity = Vector3.ZERO
	p.yaw = float(spot.get("yaw", 0.0))
	p.pitch = float(spot.get("pitch", 0.0))
	p.rotation.y = p.yaw
	if p.head:
		p.head.rotation = Vector3(p.pitch, 0.0, 0.0)
	p.reset_physics_interpolation()
	_world().update_zone_culling(p.camera)


func _connect_player() -> void:
	var p := gm.player
	if not p.noise_emitted.is_connected(_on_player_noise):
		p.noise_emitted.connect(_on_player_noise)


func _ensure_ui() -> void:
	if overlay != null or gm.hud == null or gm.hud.campaign_overlay_mount == null:
		return
	voice = CampaignVoice.new()
	voice.name = "CampaignVoice"
	add_child(voice)
	overlay = CampaignOverlay.new()
	overlay.setup(gm.hud, voice)
	gm.hud.campaign_overlay_mount.add_child(overlay)
	overlay.replay_requested.connect(replay_chapter)
	overlay.title_requested.connect(return_to_title)
	overlay.continue_requested.connect(next_chapter)
	var w := _world()
	for id in w.items:
		(w.items[id] as CampaignInteractable).director = self


# ---- bodies ----------------------------------------------------------------------------------------------------------

func _spawn_chapter() -> void:
	var w := _world()
	for id in w.items:
		(w.items[id] as CampaignInteractable).director = self
	for spec: Dictionary in chapter().sleepers():
		_spawn_body(spec, false)
	for spec2: Dictionary in chapter().corpses():
		_spawn_body(spec2, true)


func _make_zombie(variant: int, pos: Vector3, yaw: float, covered := false) -> CampaignZombie:
	var z := CampaignZombie.new()
	z.variant = variant as ZombieAI.Variant
	z.target = gm.player
	(_covered_bodies() if covered else gm.zombies_root).add_child(z)
	z.global_position = pos
	z.rotation.y = yaw
	z.reset_physics_interpolation()
	z.screamed.connect(_on_scream)
	return z


func _covered_bodies() -> Node3D:
	if _covered_root == null or not is_instance_valid(_covered_root):
		_covered_root = Node3D.new()
		_covered_root.name = "CampaignCoveredBodies"
		gm.zombies_root.get_parent().add_child(_covered_root)
	return _covered_root


## Once up, a sleeper joins the live infected: the weapon light, the crowd rules and the feed see it like any other.
func _join_live(node: Variant) -> void:
	if not is_instance_valid(node):
		return
	var z := node as CampaignZombie
	if z.is_queued_for_deletion() or z.dead or z.get_parent() == gm.zombies_root:
		return
	var burning: bool = z._burn_shell_on
	var growling := z.growl_player != null and z.growl_player.playing
	z.reparent(gm.zombies_root)
	# ZombieAI leaves its own register on the way out of the tree
	if not ZombieAI._all_zombies.has(z):
		ZombieAI._all_zombies.append(z)
	if burning:
		z._attach_burn_shell(true)
	if growling:
		z.growl_player.play()
	z.reset_physics_interpolation()


func _spawn_body(spec: Dictionary, corpse: bool) -> Dictionary:
	var w := _world()
	var id := str(spec["id"])
	var pose := str(spec["pose"])
	var shrouded := bool(spec.get("shroud", false))
	var z := _make_zombie(int(spec["variant"]), spec["pos"], float(spec.get("yaw", 0.0)), shrouded)
	z.sleeper_id = id
	z.died.connect(gm._on_zombie_died)
	if not z.enter_dormant(pose):
		push_warning("Body %s could not enter pose %s" % [id, pose])
	for prefix: String in spec.get("hide", []):
		for n in z.find_children("*", "MeshInstance3D", true, false):
			if str(n.name).begins_with(prefix):
				(n as MeshInstance3D).visible = false
	_calm_materials(z)
	if spec.has("gear"):
		_dress_gear(z, spec["gear"])
	if corpse:
		z.make_corpse()
	else:
		z.dormant_woke.connect(_on_sleeper_woke)
		z.silent_takedown.connect(_on_takedown)
		if not _sleeper_ids.has(id):
			_sleeper_ids.append(id)
	var shroud: CampaignShroud = null
	if shrouded:
		shroud = CampaignShroud.drape(z, hash(id), str(spec.get("shroud_style", "")))
		w.room(w.room_at(spec["pos"])).add_child(shroud)
		shroud.fit_to(z)
		w.track_shroud(shroud, w.room_at(spec["pos"]))
		z.set_meta(&"under_shroud", true)
		z.visible = false
	w.track(z)
	var rec := {"id": id, "z": z, "spec": spec, "shroud": shroud, "husk": null, "corpse": corpse, "pose": pose,
			"tag": str(spec.get("tag", "")), "lit": 0.0, "glare": 0.0, "proximity": float(spec.get("proximity", PROXIMITY))}
	bodies[id] = rec
	return rec


func _clear_bodies() -> void:
	for id in bodies:
		var rec: Dictionary = bodies[id]
		for key: String in ["z", "shroud", "husk"]:
			var n: Variant = rec.get(key)
			if n != null and is_instance_valid(n):
				(n as Node).queue_free()
	bodies.clear()
	_sleeper_ids.clear()
	if _world() != null:
		_world().clear_tracked()


## Moves a still-sleeping body somewhere else in a new pose; its sheet stays behind as a crumpled heap. The move is
## saved with the checkpoint.
func relocate_sleeper(id: String, pos: Vector3, yaw: float, pose: String) -> void:
	if not bodies.has(id):
		return
	var rec: Dictionary = bodies[id]
	var old: Variant = rec["z"]
	if old != null and is_instance_valid(old):
		(old as Node).queue_free()
	var husk: Variant = rec["shroud"] if rec["shroud"] != null else rec["husk"]
	if husk != null and is_instance_valid(husk):
		(husk as CampaignShroud).set_covered(false)
	var spec: Dictionary = (rec["spec"] as Dictionary).duplicate()
	spec["pos"] = pos
	spec["yaw"] = yaw
	spec["pose"] = pose
	spec["shroud"] = false
	spec.erase("proximity")
	_spawn_body(spec, false)["husk"] = husk
	_relocated[id] = [pos.x, pos.y, pos.z, yaw, pose]


func body(id: String) -> CampaignZombie:
	if not bodies.has(id):
		return null
	var z: Variant = bodies[id]["z"]
	return z as CampaignZombie if is_instance_valid(z) else null


func sleeper_ids() -> Array[String]:
	return _sleeper_ids


func sleeper_alive(id: String) -> bool:
	var z := body(id)
	return z != null and not z.dead


func sleeper_dormant(id: String) -> bool:
	var z := body(id)
	return z != null and not z.dead and z.is_dormant() and not z.is_waking()


func sleeping_count() -> int:
	var n := 0
	for id in _sleeper_ids:
		var z := body(id)
		if z != null and not z.dead and z.is_dormant() and not z.is_waking():
			n += 1
	return n


## Sleepers that are up or getting up.
func awake_count() -> int:
	var n := 0
	for id in _sleeper_ids:
		var z := body(id)
		if z != null and not z.dead and (not z.is_dormant() or z.is_waking()):
			n += 1
	return n


func _uncover(rec: Dictionary) -> void:
	var z: Variant = rec["z"]
	if is_instance_valid(z):
		(z as Node).remove_meta(&"under_shroud")
		(z as Node3D).visible = true
		_join_live.call_deferred(z)
	var shroud: Variant = rec["shroud"]
	if shroud != null and is_instance_valid(shroud):
		(shroud as CampaignShroud).slide_off()


func _record_of(z: Node) -> Dictionary:
	for id in bodies:
		var v: Variant = bodies[id]["z"]
		if is_instance_valid(v) and v == z:
			return bodies[id]
	return {}


func _on_sleeper_woke(z: Node, cause: String) -> void:
	var rec := _record_of(z)
	if rec.is_empty():
		return
	woken += 1
	wake_log.append({"id": rec["id"], "pose": rec["pose"], "cause": cause, "dwell": float(rec["lit"]), "t": elapsed})
	_uncover(rec)
	_calm_time.erase(rec["id"])
	_arm_shriek(str(rec["id"]), z as CampaignZombie)
	chapter().on_sleeper_woke(self, str(rec["id"]), cause)


func _on_takedown(z: CampaignZombie) -> void:
	var rec := _record_of(z)
	if rec.is_empty():
		return
	takedowns += 1
	takedown_log.append({"id": rec["id"], "pose": rec["pose"], "t": elapsed})
	var shroud: Variant = rec["shroud"]
	if shroud != null and is_instance_valid(shroud):
		(shroud as CampaignShroud).stain(z._bone_w(z.spine2_bone))


## Chapter-authored uniform look for one body: "tint_mul" multiplies the fabric tint, "recloth" swaps the textures of
## the surface whose albedo file name contains "match", every other key is a gear-shader parameter. The materials are
## copied, so no other body changes.
func _dress_gear(z: ZombieAI, gear: Dictionary) -> void:
	for n in z.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for si in mi.mesh.get_surface_count():
			var sm := mi.get_active_material(si) as ShaderMaterial
			if sm == null or sm.shader == null or not sm.shader.resource_path.ends_with("zombie_tactical_gear.gdshader"):
				continue
			var own := sm.duplicate() as ShaderMaterial
			for key: String in gear:
				if key == "tint_mul":
					var tint: Color = own.get_shader_parameter("fabric_tint")
					own.set_shader_parameter("fabric_tint", tint * (gear[key] as Color))
				elif key != "recloth":
					own.set_shader_parameter(key, gear[key])
			if gear.has("recloth"):
				_recloth(own, gear["recloth"])
			mi.set_surface_override_material(si, own)


func _recloth(mat: ShaderMaterial, spec: Dictionary) -> void:
	var albedo := mat.get_shader_parameter("albedo_tex") as Texture2D
	if albedo == null or not albedo.resource_path.get_file().contains(str(spec["match"])):
		return
	mat.set_shader_parameter("albedo_tex", load(str(spec["albedo"])))
	mat.set_shader_parameter("normal_tex", load(str(spec["normal"])))
	mat.set_shader_parameter("uv_scale", spec["uv_scale"])
	mat.set_shader_parameter("uv_offset", Vector2.ZERO)
	mat.set_shader_parameter("fabric_tint", spec["tint"])
	mat.set_shader_parameter("mud_strength", spec["mud_strength"])
	mat.set_shader_parameter("blood_stain_strength", spec["blood_stain_strength"])


## Drier, darker copies of the body's skin, cloth and gear materials (shared per source material).
func _calm_materials(z: ZombieAI) -> void:
	for n in z.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.material_override != null:
			continue
		for si in mi.mesh.get_surface_count():
			var calm := _calmed(mi.get_active_material(si))
			if calm != null:
				mi.set_surface_override_material(si, calm)


func _calmed(m: Material) -> Material:
	if m == null:
		return null
	var key := m.get_instance_id()
	if _calm_cache.has(key):
		return _calm_cache[key]
	var out: Material = null
	if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
		var path := (m as ShaderMaterial).shader.resource_path
		if path.ends_with("zombie_necrotic_skin.gdshader"):
			out = _dim_shader(m as ShaderMaterial, "skin_tint", SKIN_TINT_DEFAULT, SKIN_DARKEN, "blood_wetness", SKIN_WET_MAX, 0.9)
		elif path.ends_with("zombie_tactical_gear.gdshader"):
			out = _dim_shader(m as ShaderMaterial, "fabric_tint", CLOTH_TINT_DEFAULT, CLOTH_DARKEN, "wet_rain_strength", CLOTH_WET_MAX, 0.45)
	elif m is StandardMaterial3D and not (m as StandardMaterial3D).emission_enabled:
		var d := m.duplicate() as StandardMaterial3D
		var a := d.albedo_color.a
		d.albedo_color = Color(d.albedo_color.r * 0.65, d.albedo_color.g * 0.65, d.albedo_color.b * 0.65, a)
		d.roughness = maxf(d.roughness, 0.8)
		out = d
	_calm_cache[key] = out
	if out != null:
		_calm_cache[out.get_instance_id()] = null # never darkened twice
	return out


func _dim_shader(src: ShaderMaterial, tint_name: String, tint_default: Color, k: float, wet_name: String, wet_max: float,
		wet_default: float) -> ShaderMaterial:
	var d := src.duplicate() as ShaderMaterial
	var tv: Variant = d.get_shader_parameter(tint_name)
	var tint: Color = tv if tv is Color else tint_default
	d.set_shader_parameter(tint_name, Color(tint.r * k, tint.g * k, tint.b * k, tint.a))
	var wv: Variant = d.get_shader_parameter(wet_name)
	d.set_shader_parameter(wet_name, minf(float(wv) if wv != null else wet_default, wet_max))
	return d


# ---- per-frame -------------------------------------------------------------------------------------------------------

## Called by GameManager every frame while the run is live.
func tick(delta: float) -> void:
	if loading or finishing:
		return
	elapsed += delta
	_enforce_loadout_rules()
	_tick_pending(delta)
	# A frame hitch adds at most one poll step, so a stall never turns a quick sweep into a long stare
	_poll_accum += delta
	if _poll_accum >= WAKE_POLL:
		_poll_accum = minf(_poll_accum - WAKE_POLL, WAKE_POLL)
		poll(WAKE_POLL)
		_tick_resettle(WAKE_POLL)
		_tick_stalkers(WAKE_POLL)
		_tick_ambush_watch(WAKE_POLL)
	for id in _sleeper_ids:
		var z := body(id)
		if z != null and not z.dead and z.is_dormant() and not z.has_meta(&"under_shroud"):
			z._update_eyeshine(delta)
	_tick_triggers()
	_tick_footsteps(delta)
	_tick_crawl()
	_offer_takedown(_takedown_candidate())
	_tick_crank(delta)
	_tick_followers()
	_tick_shrieks(delta)
	_tick_holdout(delta)
	_tick_ambushes(delta)
	_tick_sputter(delta)
	chapter().on_tick(self, delta)
	_tick_objective()


func _process(delta: float) -> void:
	if gm == null or loading:
		return
	if finishing:
		_tick_finale(delta)
		return
	if not gm.game_active:
		return
	_tick_cold_open(delta)
	for e: Dictionary in _ambient:
		e["t"] = float(e["t"]) - delta
		if float(e["t"]) <= 0.0:
			var a := e["player"] as AudioStreamPlayer3D
			if is_instance_valid(a) and gm.player != null:
				var roam := float(e.get("roam", 0.0))
				if roam > 0.0:
					# never from the same place twice: nobody learns where the pipe is
					a.global_position = (e["at"] as Vector3) + Vector3(randf_range(-roam, roam), 0.0, randf_range(-roam, roam))
				if a.global_position.distance_to(gm.player.global_position) <= a.max_distance + 2.0:
					a.pitch_scale = randf_range(0.88, 1.12)
					a.play()
			e["t"] = randf_range(float(e["min"]), float(e["max"]))


## Timed calls, in the order they were queued; one that queues or clears others never disturbs the walk.
func _tick_pending(delta: float) -> void:
	var due: Array[Callable] = []
	var i := 0
	while i < _pending.size():
		var e: Array = _pending[i]
		e[0] = float(e[0]) - delta
		if float(e[0]) <= 0.0:
			due.append(e[1])
			_pending.remove_at(i)
		else:
			i += 1
	for call in due:
		if call.is_valid():
			call.call()


## Campaign loadout rules that must hold however the kit was granted (checkpoint, pickup, bench): the MP5 never
## takes a suppressor, so it can never fire quietly.
func _enforce_loadout_rules() -> void:
	var p := gm.player
	if p != null and p.has_attachment(MP5_INDEX, "suppressor"):
		(p.weapon_attachments[MP5_INDEX] as Dictionary).erase("suppressor")


func _tick_objective() -> void:
	if overlay == null or overlay.curtain_alpha > 0.05:
		return
	var line := chapter().objective(self)
	if line != _objective_line:
		_objective_line = line
		overlay.show_objective(line)


func _tick_triggers() -> void:
	var at := gm.player.global_position + Vector3(0.0, 0.9, 0.0)
	for t: Dictionary in chapter().triggers():
		var id := str(t["id"])
		if fired.has(id) or not (t["box"] as AABB).has_point(at):
			continue
		fired[id] = true
		chapter().on_trigger(self, id)
		_trip_ambushes("trigger", id)
		for h: Dictionary in chapter().holdouts():
			if str(h.get("start_trigger", "")) == id:
				start_holdout(str(h["id"]))
		if t.has("checkpoint"):
			_save(str(t["checkpoint"]))


func _tick_cold_open(delta: float) -> void:
	if _open_t < 0.0 or overlay == null:
		return
	_open_t += delta
	var spec := chapter().cold_open()
	var black := float(spec.get("black_seconds", 6.0))
	var fade := float(spec.get("fade_seconds", 10.0))
	if _open_t >= 0.25 and not _open_cues.has("boot"):
		_open_cues["boot"] = true
		_sound_2d("boot", -6.0)
	if _open_t >= float(spec.get("line_at", 2.0)) and not _open_cues.has("line"):
		_open_cues["line"] = true
		say(str(spec.get("line", "")))
	for cue: Array in spec.get("cues", [[3.9, "creak"], [black + 2.0, "breath"], [black + 5.5, "creak"]]):
		var key := "%s%d" % [cue[1], int(float(cue[0]) * 10.0)]
		if _open_t >= float(cue[0]) and not _open_cues.has(key):
			_open_cues[key] = true
			_sound_2d(str(cue[1]), -10.0)
	# Reaching for the switch or taking a step brings the picture up early
	if _open_fast < 0.0 and _open_t > 1.0 and gm.player.input_enabled and (Input.is_action_just_pressed("flashlight")
			or Input.get_vector("move_left", "move_right", "move_forward", "move_backward").length() > 0.5):
		_open_fast = _open_t
	var a := 1.0 - smoothstep(black, black + fade, _open_t)
	if _open_fast >= 0.0:
		a = minf(a, 1.0 - clampf((_open_t - _open_fast) / 1.4, 0.0, 1.0))
	overlay.set_curtain(a)
	if a <= 0.0:
		_open_t = -1.0


# ---- movement rules --------------------------------------------------------------------------------------------------

## A sprint is heard: footfalls reach SPRINT_NOISE metres every SPRINT_NOISE_EVERY seconds.
func _tick_footsteps(delta: float) -> void:
	var p := gm.player
	if not p.is_sprinting or not p.is_on_floor() or Vector2(p.velocity.x, p.velocity.z).length() < SPRINT_SPEED_MIN:
		_sprint_t = 0.0
		return
	_sprint_t -= delta
	if _sprint_t <= 0.0:
		_sprint_t += SPRINT_NOISE_EVERY
		p.emit_player_noise(p.global_position, SPRINT_NOISE, "sprint")


## Crawlspaces: a crouching body at the mouth is made small enough to go in and cannot stand up under the stone;
## whatever follows drops to all fours.
func _tick_crawl() -> void:
	var zones := chapter().low_zones()
	if zones.is_empty():
		return
	var p := gm.player
	var at := p.global_position + Vector3(0.0, 0.3, 0.0)
	var under := false
	var near := false
	for zone: Dictionary in zones:
		under = under or (zone["under"] as AABB).has_point(at)
		near = near or (zone["mouth"] as AABB).has_point(at)
	_set_player_small(under or (near and Input.is_action_pressed("crouch")))
	if under and not Input.is_action_pressed("crouch"):
		Input.action_press("crouch")
		_crawl_forced = true
	elif _crawl_forced and not under:
		_release_forced_crouch()
	var followers: Array = []
	for id in _sleeper_ids:
		followers.append(body(id))
	for node: Variant in _spawned: # prowlers and whatever an ambush sent
		if is_instance_valid(node):
			followers.append(node)
	for follower: Variant in followers:
		var z := follower as CampaignZombie
		if z == null or z.dead or z.is_crawler or z.is_dormant() or z.is_prowling() or z.variant == ZombieAI.Variant.HELLHOUND:
			continue
		var zp := z.global_position + Vector3(0.0, 0.3, 0.0)
		for zone2: Dictionary in zones:
			if (zone2["under"] as AABB).has_point(zp) or (under and (zone2["mouth"] as AABB).has_point(zp)):
				z.enter_crawler()
				break


func _set_player_small(small: bool) -> void:
	if small == _crawl_small or gm == null or gm.player == null:
		return
	for child in gm.player.get_children():
		var cs := child as CollisionShape3D
		if cs != null and cs.shape is CapsuleShape3D:
			(cs.shape as CapsuleShape3D).height = CRAWL_HEIGHT if small else STAND_HEIGHT
			cs.position.y = (cs.shape as CapsuleShape3D).height * 0.5
			_crawl_small = small
			return


func _end_crawl() -> void:
	if _crawl_forced:
		_release_forced_crouch()
	_set_player_small(false)


## Give back the crouch the stone forced. action_release() would also drop a key the player has since taken hold of and
## stand them up at the mouth of the drain, so a held key is left alone: its own release ends the forced press too.
func _release_forced_crouch() -> void:
	_crawl_forced = false
	for ev: InputEvent in InputMap.action_get_events("crouch"):
		if ev is InputEventKey:
			var key := ev as InputEventKey
			if (key.physical_keycode != KEY_NONE and Input.is_physical_key_pressed(key.physical_keycode)) \
					or (key.keycode != KEY_NONE and Input.is_key_pressed(key.keycode)):
				return
		elif ev is InputEventMouseButton and Input.is_mouse_button_pressed((ev as InputEventMouseButton).button_index):
			return
		elif ev is InputEventJoypadButton:
			for pad in Input.get_connected_joypads():
				if Input.is_joy_button_pressed(pad, (ev as InputEventJoypadButton).button_index):
					return
	Input.action_release("crouch")


## The dormant body a crouched knife could kill where it sleeps (never a covered one: the sheets keep their secret).
func _takedown_candidate() -> CampaignZombie:
	var p := gm.player
	if p.dead or not p.input_enabled or not p.is_crouching or p.equipped_melee_id != "knife" or cranking:
		return null
	var cam := p.camera
	var eye := cam.global_position
	var aim := -cam.global_transform.basis.z
	var best: CampaignZombie = null
	var best_dot := -1.0
	for id in _sleeper_ids:
		var z := body(id)
		if z == null or z.dead or not z.is_dormant() or z.is_waking() or z.has_meta(&"under_shroud"):
			continue
		var dot := _takedown_aim(z, eye, aim)
		if dot > best_dot:
			best_dot = dot
			best = z
	return best


## How squarely the blade is on a body: the best aim over its trunk and head, or -1 when none of them is within reach,
## under the eye and in open sight. A prone body's chest can lie just past reach while its hips are under the knife, so
## one point is not enough.
func _takedown_aim(z: CampaignZombie, eye: Vector3, aim: Vector3) -> float:
	var best := -1.0
	for bone: int in [z.spine2_bone, z.hips_bone, z.neck_bone, z.head_bone]:
		if bone < 0:
			continue
		var at := z._bone_w(bone)
		if player_distance(at) > TAKEDOWN_RANGE:
			continue
		var dot := aim.dot((at - eye).normalized())
		if dot < TAKEDOWN_AIM_DOT or dot <= best:
			continue
		if _has_sight(Vector3(at.x, maxf(at.y, z.global_position.y + TAKEDOWN_SIGHT_LIFT), at.z)):
			best = dot
	return best


func _offer_takedown(z: CampaignZombie) -> void:
	takedown_target = z.sleeper_id if z != null else ""
	if overlay == null:
		return
	var line := ""
	if z != null:
		# With the blade already in hand the swing is the trigger; with a gun up it is the quick-melee key
		line = chapter().text("prompt_takedown_blade" if gm.player.current_weapon == 3 else "prompt_takedown")
		if not _takedown_offered.has(takedown_target):
			_takedown_offered[takedown_target] = true
			chapter().on_takedown_offer(self, takedown_target)
	overlay.show_takedown(line)


# ---- wake rules ------------------------------------------------------------------------------------------------------

func poll(step: float) -> void:
	var p := gm.player
	if p == null or p.camera == null or p.dead:
		return
	for id in _sleeper_ids:
		var rec: Dictionary = bodies[id]
		var z := body(id)
		if z == null or z.dead or not z.is_dormant() or z.is_waking():
			rec["lit"] = 0.0 # a body that settles back down starts its beam dwell from zero
			rec["glare"] = 0.0
			continue
		var chest := z._bone_w(z.spine2_bone)
		var head := z._bone_w(z.head_bone)
		var cause := ""
		var flat := Vector2(p.global_position.x - chest.x, p.global_position.z - chest.z).length()
		flat = minf(flat, Vector2(p.global_position.x - z.global_position.x, p.global_position.z - z.global_position.z).length())
		var reach := float(rec["proximity"])
		if p.is_crouching:
			reach = minf(reach, CROUCH_PROXIMITY)
		if flat <= reach and (_has_sight(chest) or _has_sight(head)):
			cause = "proximity"
		else:
			var lit := _in_beam(chest) or _in_beam(head)
			rec["lit"] = float(rec["lit"]) + step if lit else maxf(0.0, float(rec["lit"]) - step * 2.0)
			if float(rec["lit"]) > FLASH_DWELL + 0.001:
				cause = "flashlight"
		var dwell := _glare_dwell(z, chest, head)
		var glare := float(rec.get("glare", 0.0))
		rec["glare"] = glare + step if dwell > 0.0 else maxf(0.0, glare - step * 2.0)
		if cause == "" and dwell > 0.0 and float(rec["glare"]) > dwell + 0.001:
			cause = "fixture"
		if cause != "" and awake_count() < AWAKE_CAP:
			z.wake_from_dormant(p.global_position, WAKE_TELL, cause)


## Seconds a lit fixture overhead takes to rouse this body, or 0 when none shows it.
func _glare_dwell(z: CampaignZombie, chest: Vector3, head: Vector3) -> float:
	var w := _world()
	for fid in w.fixtures:
		var f := w.fixtures[fid] as CampaignFixture
		if not f.is_lit():
			continue
		var g: Dictionary = w.light_groups.get(f.group_id, {})
		var at := f.center_global()
		if at.y <= chest.y or Vector2(at.x - chest.x, at.z - chest.z).length() > float(g.get("wake_reach", GLARE_REACH)):
			continue
		var from := at + Vector3(0.0, -0.12, 0.0)
		var low := z.global_position.y + TAKEDOWN_SIGHT_LIFT
		if _ray_clear(from, Vector3(chest.x, maxf(chest.y, low), chest.z)) or _ray_clear(from, Vector3(head.x, maxf(head.y, low), head.z)):
			return float(g.get("wake_dwell", FLASH_DWELL))
	return 0.0


## Noise is handled one deferred step later, so a body hit by the same shot reports "damage" before "gunshot".
func _on_player_noise(pos: Vector3, radius: float, kind: String) -> void:
	if not loading and not finishing:
		_hear_noise.call_deferred(pos, radius, kind)


func _hear_noise(pos: Vector3, radius: float, kind: String) -> void:
	if not loading and not finishing:
		chapter().on_noise(self, pos, radius, kind)
		_stalkers_hear(pos, radius, kind)
	for id in _sleeper_ids:
		var z := body(id)
		if z == null or z.dead or not z.is_dormant() or z.is_waking():
			continue
		# The winch sleepers wake on the winch's own schedule, not on its first link
		if kind == "crank" and str(bodies[id]["tag"]) == "crank":
			continue
		if not noise_carries(pos, radius, z._bone_w(z.spine2_bone)):
			continue
		if awake_count() >= AWAKE_CAP:
			return
		z.wake_from_dormant(pos, WAKE_TELL, kind)


## Does a noise of `radius` at `from` reach `to`? Freely within a room, along an open line, or round through open
## doorways; with only stone or a shut door between, just SOUND_THROUGH_WALL of the radius.
func noise_carries(from: Vector3, radius: float, to: Vector3) -> bool:
	var d := from.distance_to(to)
	if d > radius:
		return false
	if d <= radius * SOUND_THROUGH_WALL:
		return true
	var w := _world()
	var a := w.room_at(from)
	var b := w.room_at(to)
	if a == b:
		return true
	var src := from
	src.y = maxf(src.y, 1.0)
	if _ray_clear(src, to):
		return true
	var length := _portal_path(a, src, b, to)
	return length >= 0.0 and length <= radius


## Shortest way from room a to room b through open doorways, or -1.
func _portal_path(a: String, from: Vector3, b: String, to: Vector3) -> float:
	var w := _world()
	var best := {a: [0.0, from]}
	var queue: Array[String] = [a]
	while not queue.is_empty():
		var r: String = queue.pop_front()
		var acc := float(best[r][0])
		var at: Vector3 = best[r][1]
		for p: Dictionary in w.portals():
			var other := ""
			if str(p["a"]) == r:
				other = str(p["b"])
			elif str(p["b"]) == r:
				other = str(p["a"])
			if other == "" or not w.portal_open(p):
				continue
			var c := (p["box"] as AABB).get_center()
			c.y = 1.4
			var n := acc + at.distance_to(c)
			if not best.has(other) or n < float(best[other][0]):
				best[other] = [n, c]
				queue.append(other)
	if not best.has(b):
		return -1.0
	return float(best[b][0]) + (best[b][1] as Vector3).distance_to(to)


func _in_beam(point: Vector3) -> bool:
	var p := gm.player
	if not p.flashlight_on:
		return false
	var lamp: Node3D = p.flashlight if p.flashlight != null else (p.camera as Node3D)
	var to := point - lamp.global_position
	var d := to.length()
	if d > FLASH_RANGE or d < 0.05:
		return false
	var aim := -lamp.global_transform.basis.z.normalized()
	return aim.dot(to / d) >= cos(deg_to_rad(FLASH_HALF_ANGLE_DEG)) and _has_sight(point)


func _has_sight(point: Vector3) -> bool:
	return _ray_clear(gm.player.camera.global_position, point)


## Nothing solid between a and b (colliders tagged see_through, like cell bars, do not count).
func _ray_clear(a: Vector3, b: Vector3) -> bool:
	var space := gm.world.get_world_3d().direct_space_state
	if space == null:
		return false
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	var skip: Array[RID] = [gm.player.get_rid()]
	for attempt in 8:
		q.exclude = skip
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return true
		var col: Object = hit.get("collider")
		if col == null or not col.has_meta(&"see_through"):
			return false
		skip.append(hit["rid"])
	return false


# ---- chapter hooks' toolbox ------------------------------------------------------------------------------------------

func say(line_id: String, now := false) -> void:
	if voice and line_id != "":
		voice.say(line_id, now)


func flag(key: String) -> bool:
	return bool(flags.get(key, false))


func set_flag(key: String, value := true) -> void:
	flags[key] = value


func has_melee(id: String) -> bool:
	return gm.player.owned_melee.has(id)


## True once an item has been taken or used up this run (checkpoints restore it).
func took(item_id: String) -> bool:
	return used.has(item_id)


## True from the moment the player got a door to give (or the gate fully up).
func door_open(id: String) -> bool:
	return used.has("open:" + id)


func player_position() -> Vector3:
	return gm.player.global_position


func player_distance(point: Vector3) -> float:
	var at := gm.player.global_position
	return Vector2(at.x - point.x, at.z - point.z).length()


func can_see_point(point: Vector3) -> bool:
	var w := _world()
	if not w.visible_set.has(w.room_at(point)):
		return false
	if not gm.player.camera.is_position_in_frustum(point):
		return false
	return _has_sight(point)


func crank_progress() -> float:
	return _crank


func damage_taken() -> float:
	return _damage_base + maxf(0.0, gm.player.damage_taken_total - _damage_mark)


## Wakes a sleeping body (false when it is not asleep). `from` is what it turns toward (default: the player).
func wake(id: String, cause := "scripted", from := Vector3.INF) -> bool:
	var z := body(id)
	if z == null or z.dead or not z.is_dormant() or z.is_waking():
		return false
	return z.wake_from_dormant(gm.player.global_position if from == Vector3.INF else from, WAKE_TELL, cause)


## Lowers an awake body back into a held pose; true when it took.
func settle(id: String, pose := "SEATED") -> bool:
	var z := body(id)
	if z == null or z.dead:
		return false
	z.settle_to_dormant(pose, 0.85)
	if not z.is_dormant():
		return false
	bodies[id]["pose"] = pose.to_upper()
	bodies[id]["lit"] = 0.0
	bodies[id]["glare"] = 0.0
	_calm_time.erase(id)
	return true


## A live enemy that is not one of the chapter's sleepers: {variant, pos, yaw}.
func spawn_enemy(spec: Dictionary) -> CampaignZombie:
	var z := _make_zombie(int(spec["variant"]), spec["pos"], float(spec.get("yaw", 0.0)))
	if spec.has("id"):
		z.sleeper_id = str(spec["id"])
	z.died.connect(gm._on_zombie_died)
	var arch := str(spec.get("boss_archetype", ""))
	match arch:
		"warden":
			z.make_boss_warden()
		"incinerator":
			z.make_boss_incinerator()
		"ravager":
			z.make_boss_ravager()
		"surgeon":
			z.make_boss_surgeon()
	if spec.has("hp_scale"):
		var s := maxf(0.15, float(spec["hp_scale"]))
		z.max_health *= s
		z.health = z.max_health
	_calm_materials(z)
	_spawned.append(z)
	return z


func start_finale() -> void:
	if not finishing:
		_start_finale()


func open_door(id: String, seconds := 1.6) -> void:
	var door := _world().doors.get(id) as CampaignDoor
	if door == null:
		return
	used["open:" + id] = true
	door.open(seconds)
	_sound("door", door.global_position + Vector3(0.0, 1.4, 0.0), 0.0)


func close_door(id: String, seconds := 1.1) -> void:
	var door := _world().doors.get(id) as CampaignDoor
	if door == null:
		return
	used.erase("open:" + id)
	if door.fraction <= 0.0 and not door.is_open():
		return
	door.close(seconds)
	_sound("slam", door.global_position + Vector3(0.0, 1.2, 0.0), 0.0)


func save_checkpoint(id: String) -> void:
	_save(id)


func toast(line: String) -> void:
	if gm.hud and line != "":
		gm.hud.show_toast(line)


func play_sound(kind: String, at: Vector3, db := 0.0) -> void:
	_sound(kind, at, db)


# ---- power and light --------------------------------------------------------------------------------------------------

func circuit_powered(circuit_id: String) -> bool:
	return power.has(circuit_id)


## True once every fixture of a darkness zone is broken.
func zone_dark(zone: String) -> bool:
	return _dark.has(zone)


## Makes a circuit live: its groups tick on one tube after another (at once when `instant`, as a restore does).
func power_circuit(circuit_id: String, instant := false) -> bool:
	var circuit := {}
	for c: Dictionary in chapter().breaker_circuits():
		if str(c["id"]) == circuit_id:
			circuit = c
	if circuit.is_empty() or power.has(circuit_id):
		return false
	power[circuit_id] = true
	var w := _world()
	var t := 0.0
	for gid in circuit.get("groups", []):
		var g: Dictionary = w.light_groups.get(str(gid), {})
		if g.is_empty():
			push_warning("Circuit %s names an unknown light group %s" % [circuit_id, gid])
			continue
		t += float(g.get("delay", 0.0))
		for fid in w.fixtures:
			var f := w.fixtures[fid] as CampaignFixture
			if f.group_id != str(gid):
				continue
			if instant:
				f.power_on(true)
			else:
				_pending.append([t, _tick_on.bind(f)])
				t += float(g.get("stagger", 0.45))
	if circuit.has("sets_flag"):
		set_flag(str(circuit["sets_flag"]))
	if not instant:
		say(str(circuit.get("line", "")))
		chapter().on_circuit_powered(self, circuit_id)
	return true


func _tick_on(fixture: Variant) -> void:
	if not is_instance_valid(fixture):
		return
	var f := fixture as CampaignFixture
	if f.is_broken:
		return
	f.power_on()
	_sound("hum", f.global_position, -8.0)


## A breaker went home: closes any circuit it completes and returns the toast.
func _throw_breaker(item_id: String) -> String:
	var c := chapter()
	var msg := ""
	for circuit: Dictionary in c.breaker_circuits():
		var list: Array = circuit.get("breakers", [])
		if not list.has(item_id) or power.has(str(circuit["id"])):
			continue
		var thrown := 0
		for b in list:
			if used.has(str(b)):
				thrown += 1
		if thrown < list.size():
			say(str(circuit.get("partial_line", "")))
			msg = c.text("toast_breaker") % [thrown, list.size()]
		else:
			power_circuit(str(circuit["id"]))
			msg = c.text("toast_breaker_on")
	return msg


func _on_fixture_broken(f: CampaignFixture) -> void:
	if broken_fixtures.has(f.fixture_id):
		return
	broken_fixtures[f.fixture_id] = true
	chapter().on_fixture_broken(self, f.fixture_id)
	_check_zone_dark(f.zone_id, true)


func _check_zone_dark(zone: String, announce: bool) -> void:
	if _dark.has(zone):
		return
	var w := _world()
	var any := false
	for fid in w.fixtures:
		var f := w.fixtures[fid] as CampaignFixture
		if f.zone_id == zone:
			if not f.is_broken:
				return
			any = true
	if any:
		_dark[zone] = true
		if announce:
			chapter().on_zone_dark(self, zone)


## Shot-out lights: an awake body in a dark zone that has nothing left to find lies down again.
func _tick_resettle(step: float) -> void:
	if _dark.is_empty():
		return
	var w := _world()
	for zone: String in _dark:
		var rooms: Array = []
		var pose := "STANDING"
		var delay := 2.0
		for g: Dictionary in chapter().light_groups():
			if str(g.get("zone", g["id"])) != zone:
				continue
			pose = str(g.get("dark_pose", pose))
			delay = float(g.get("settle_delay", delay))
			rooms.append_array(g.get("rooms", []))
		if rooms.is_empty():
			for fid in w.fixtures:
				var f := w.fixtures[fid] as CampaignFixture
				if f.zone_id == zone:
					rooms.append(f.room_id)
		for id in _sleeper_ids:
			var rec: Dictionary = bodies[id]
			var z := body(id)
			if z == null or z.dead or z.is_dormant() or z.is_waking() or z.is_crawler or bool((rec["spec"] as Dictionary).get("boss", false)):
				continue
			if not rooms.has(w.room_at(z.global_position)):
				continue
			if _finds_player(z, float(rec["proximity"])):
				_calm_time.erase(id)
				continue
			_calm_time[id] = float(_calm_time.get(id, 0.0)) + step
			if float(_calm_time[id]) >= delay and settle(id, pose):
				resettle_log.append({"id": id, "zone": zone, "t": elapsed})


## What keeps a body up in the dark: the player within its reach, or a lit weapon lamp it has a line to.
func _finds_player(z: CampaignZombie, reach: float) -> bool:
	var p := gm.player
	if p.is_crouching:
		reach = minf(reach, CROUCH_PROXIMITY)
	if player_distance(z.global_position) <= reach:
		return true
	return p.flashlight_on and _has_sight(z._bone_w(z.head_bone))


# ---- alarms ----------------------------------------------------------------------------------------------------------

## A Screamer cried out. The alarms that listen to it decide which sleepers wake; the others near it that are already
## up are driven on. A scream no alarm listens to is the ordinary one.
func _on_scream(source: Variant) -> void:
	if loading or finishing or gm.player.dead or not is_instance_valid(source):
		return
	var z := source as CampaignZombie
	var matched := false
	for a: Dictionary in chapter().alarms():
		var sources: Array = a.get("sources", [])
		if not sources.is_empty() and not sources.has(z.sleeper_id):
			continue
		matched = true
		if bool(a.get("once", true)) and flag("alarm:" + str(a["id"])):
			continue
		_raise_alarm(a, z)
	if matched:
		_scream_rattle(z)
	elif CombatDirector.instance:
		CombatDirector.instance.scream_wave(z.global_position, z)


## CombatDirector.scream_wave without its wake-all: only bodies already up are enraged, the feed still shakes.
func _scream_rattle(source: CampaignZombie) -> void:
	for node in ZombieAI._all_zombies:
		var other := node as ZombieAI
		if is_instance_valid(other) and not other.dead and other != source and not other.is_dormant() \
				and other.global_position.distance_to(source.global_position) < 17.0:
			other.enrage(6.5)
	var p := gm.player
	var d := p.global_position.distance_to(source.global_position)
	if d < 11.0:
		var k := 1.0 - d / 11.0
		p.trauma = minf(1.0, p.trauma + 0.35 + 0.35 * k)
		p.hit_glitch = maxf(p.hit_glitch, 0.22 + 0.3 * k)
		p.ads_lockout = maxf(p.ads_lockout, 0.35 + 0.5 * k)


## Through walls: the named sleepers, those in the alarm's rooms and those beside the screamer, nearest first.
func _raise_alarm(a: Dictionary, source: CampaignZombie) -> void:
	var aid := str(a["id"])
	set_flag("alarm:" + aid)
	var w := _world()
	var radius := float(a.get("radius", ALARM_RADIUS))
	var named: Array = a.get("wakes", [])
	var rooms: Array = a.get("rooms", [])
	var origin := source.global_position
	var here := w.room_at(origin)
	var targets: Array = []
	for id in _sleeper_ids:
		var z := body(id)
		if z == null or z == source or z.dead or not z.is_dormant() or z.is_waking():
			continue
		var d := z.global_position.distance_to(origin)
		var room := w.room_at(z.global_position)
		if d <= radius and (named.has(id) or rooms.has(room) or (room == here and d <= ALARM_NEAR)):
			targets.append([d, id])
	targets.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	var cap := int(a.get("cap", AWAKE_CAP))
	var count := mini(targets.size(), maxi(0, cap - awake_count()))
	var list: Array = []
	for i in count:
		var sid := str(targets[i][1])
		list.append(sid)
		_pending.append([float(a.get("stagger", 0.18)) * float(i), wake.bind(sid, "alarm", origin)])
	alarm_log.append({"alarm": aid, "source": source.sleeper_id, "woken": list, "t": elapsed})
	if a.has("flag"):
		set_flag(str(a["flag"]))
	say(str(a.get("line", "")))
	chapter().on_alarm(self, aid, source.sleeper_id)


## An alarm source with "shriek_on_wake" cries out as soon as it is on its feet.
func _arm_shriek(id: String, z: CampaignZombie) -> void:
	if z == null or z.variant != ZombieAI.Variant.SCREAMER:
		return
	for a: Dictionary in chapter().alarms():
		var sources: Array = a.get("sources", [])
		if bool(a.get("shriek_on_wake", false)) and (sources.is_empty() or sources.has(id)) \
				and not (bool(a.get("once", true)) and flag("alarm:" + str(a["id"]))):
			_shriek[id] = SHRIEK_WINDOW
			return


func _tick_shrieks(delta: float) -> void:
	if _shriek.is_empty():
		return
	for id: String in _shriek.keys():
		_shriek[id] = float(_shriek[id]) - delta
		var z := body(id)
		if z == null or z.dead or z.is_crawler or float(_shriek[id]) <= 0.0:
			_shriek.erase(id)
		elif not z.is_dormant() and not z.is_waking() and z.state == ZombieAI.State.CHASE:
			_shriek.erase(id)
			z._start_special("scream_wind", 0.45)


# ---- timed holdouts --------------------------------------------------------------------------------------------------

## The id of the running holdout, or "".
func holdout_running() -> String:
	return "" if _holdout.is_empty() else str((_holdout["spec"] as Dictionary)["id"])


## Shuts the doors, starts the strobes and the clock. False when it is unknown, running or already done.
func start_holdout(holdout_id: String) -> bool:
	if not _holdout.is_empty() or holdouts_done.has(holdout_id) or finishing:
		return false
	var spec := {}
	for h: Dictionary in chapter().holdouts():
		if str(h["id"]) == holdout_id:
			spec = h
	if spec.is_empty():
		return false
	var w := _world()
	var was_open: Array = []
	for did in spec.get("close", []):
		if used.has("open:" + str(did)) or (w.doors.has(did) and (w.doors[did] as CampaignDoor).fraction > 0.5):
			was_open.append(str(did))
		close_door(str(did))
	var events: Array = (spec.get("events", []) as Array).duplicate()
	events.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["at"]) < float(y["at"]))
	_holdout = {"spec": spec, "t": 0.0, "events": events, "next": 0, "was_open": was_open}
	_sound("klaxon", gm.player.global_position + Vector3(0.0, 2.2, 0.0), -4.0)
	return true


func _tick_holdout(delta: float) -> void:
	if _holdout.is_empty():
		return
	var spec: Dictionary = _holdout["spec"]
	var seconds := float(spec.get("seconds", 30.0))
	var t := float(_holdout["t"]) + delta
	_holdout["t"] = t
	var strobes: Array = _world().strobes.get(str(spec["id"]), [])
	var frozen := DestructibleProp.is_capture_frozen()
	for i in strobes.size():
		var phase := fposmod(t * 2.2 + 0.5 * float(i), 1.0)
		var lit := frozen or phase < 0.18 or (phase > 0.3 and phase < 0.42)
		CampaignWorld.set_strobe(strobes[i], 1.0 if lit else 0.04)
	var events: Array = _holdout["events"]
	while int(_holdout["next"]) < events.size() and t >= float((events[int(_holdout["next"])] as Dictionary)["at"]):
		var index := int(_holdout["next"])
		_holdout["next"] = index + 1
		_holdout_event(str(spec["id"]), events[index], index)
		if _holdout.is_empty():
			return
	if overlay:
		overlay.show_progress(str(spec.get("label", chapter().text("holdout_label"))), t / maxf(seconds, 0.1), seconds - t)
	if t >= seconds:
		_finish_holdout()


func _holdout_event(holdout_id: String, event: Dictionary, index: int) -> void:
	for sid in event.get("wake", []):
		wake(str(sid), "holdout")
	for sp: Dictionary in event.get("spawn", []):
		spawn_enemy(sp)
	say(str(event.get("line", "")), true)
	if event.has("sound"):
		_sound(str(event["sound"]), gm.player.global_position + Vector3(0.0, 2.2, 0.0), 0.0)
	chapter().on_holdout_event(self, holdout_id, index)


func _finish_holdout() -> void:
	var spec: Dictionary = _holdout["spec"]
	var id := str(spec["id"])
	_stop_holdout()
	holdouts_done[id] = true
	set_flag("holdout:" + id)
	if spec.has("sets_flag"):
		set_flag(str(spec["sets_flag"]))
	for v: Vector3 in spec.get("vents", []):
		_sound("vent", v, 3.0)
		if gm.vfx:
			gm.vfx.spawn_tinted_mist(v, Vector3.UP, Color(0.78, 0.84, 0.88, 0.5), 1.4)
	for did in spec.get("open", []):
		open_door(str(did), float(spec.get("open_time", 2.0)))
	say(str(spec.get("done_line", "")), true)
	chapter().on_holdout_done(self, id)
	if spec.has("checkpoint"):
		_save(str(spec["checkpoint"]))


## Ends the running holdout's staging (done, death or reset).
func _stop_holdout() -> void:
	if _holdout.is_empty():
		return
	var id := str((_holdout["spec"] as Dictionary)["id"])
	_holdout = {}
	var w := _world()
	if w != null:
		for entry: Dictionary in w.strobes.get(id, []):
			CampaignWorld.set_strobe(entry, 0.0)
	if overlay:
		overlay.hide_progress()


# ---- scares: prowlers, ambushes and the sputtering lamp ---------------------------------------------------------------

## The chapter's scare data, read once per built chapter.
func _read_scares() -> void:
	var c := chapter()
	if c == _scare_owner:
		return
	_scare_owner = c
	_stalker_specs = c.stalkers()
	_ambush_specs = c.ambushes()


func _reset_scares() -> void:
	_end_sputter()
	_stalkers.clear()
	_stalkers_dead.clear()
	_ambushes_fired.clear()
	_ambushes_done.clear()
	_ambush_live.clear()
	_ambush_watch.clear()
	_slammed.clear()
	stalker_log.clear()
	ambush_log.clear()


## Killed prowlers stay dead and ambushes that played out stay played; a live prowler goes back on its beat. An ambush
## that was tripped by the very thing that saved (or was still waiting for its moment) is owed, and goes off again.
## Doors that were slammed and not opened again are shut.
func _restore_scares(save: Dictionary) -> void:
	var w := _world()
	for did in save.get("slammed", []):
		var door := w.doors.get(str(did)) as CampaignDoor
		if door != null:
			door.set_fraction(0.0)
			_rearm_door(str(did))
	for sid in save.get("stalkers_dead", []):
		_stalkers_dead[str(sid)] = true
	for aid in save.get("ambushes", []):
		_ambushes_fired[str(aid)] = true
		_ambushes_done[str(aid)] = true
	_start_stalkers()
	if not scares_enabled:
		return
	_read_scares()
	var owed: Array = save.get("ambushes_owed", [])
	for spec: Dictionary in _ambush_specs:
		if owed.has(str(spec["id"])) and _trip_ambush(spec, true):
			# not while the picture is still coming up
			(_ambush_live[-1] as Dictionary)["t"] = float(_ambush_live[-1]["t"]) - 2.5


## Could the player be watching this point? (In frame, in the open and near enough to make anything out.)
func _watched(point: Vector3) -> bool:
	return player_distance(point) < 34.0 and can_see_point(point)


## Turns a body loose on the player with a fair start: nothing it does can land before `grace` seconds are up, and it
## announces itself (the Runner's shriek, anything else's snarl) the moment it starts.
func _send_at_player(z: CampaignZombie, grace: float, rage: float) -> void:
	z.attack_cd = maxf(z.attack_cd, grace)
	z._special_cd = maxf(z._special_cd, grace + 0.35)
	if rage > 0.0:
		z.enrage(rage)
	z.cry_out()


# prowlers

## Puts out every prowler whose moment has come (its trigger fired, its item was used, its flag is set) and that is
## neither out already nor dead.
func _start_stalkers() -> void:
	if not scares_enabled or gm == null or gm.player == null or _world() == null:
		return
	_read_scares()
	for spec: Dictionary in _stalker_specs:
		var id := str(spec["id"])
		if _stalkers.has(id) or _stalkers_dead.has(id):
			continue
		if spec.has("start_trigger") and not fired.has(str(spec["start_trigger"])):
			continue
		if spec.has("start_item") and not used.has(str(spec["start_item"])):
			continue
		if spec.has("start_flag") and not flag(str(spec["start_flag"])):
			continue
		_put_out_stalker(spec)


func _put_out_stalker(spec: Dictionary) -> void:
	var id := str(spec["id"])
	var points: Array = spec.get("waypoints", [])
	if points.size() < 2:
		push_warning("Stalker %s needs two waypoints or more" % id)
		_stalkers_dead[id] = true
		return
	var z: CampaignZombie = null
	var state := "prowl"
	var idx := 0
	if spec.has("sleeper"):
		# one of the chapter's own bodies takes up the beat: roused if it still sleeps, adopted as it is if it is up
		var sid := str(spec["sleeper"])
		z = body(sid)
		if z == null or z.dead:
			_stalkers_dead[id] = true
			return
		idx = _stalker_nearest(points, z.global_position)
		if z.is_dormant() or z.is_waking():
			state = "rise"
			if not z.is_waking():
				z.wake_from_dormant(points[idx], WAKE_TELL, "stalker")
		else:
			state = "hunt"
	else:
		var from := _stalker_far(points, -1, STALKER_SPAWN_MIN, true)
		if from < 0:
			return # every point of its beat is in the open or too near: the next poll tries again
		idx = (from + 1) % points.size()
		var a: Vector3 = points[from]
		var b: Vector3 = points[idx]
		var made := {"id": id, "variant": int(spec["variant"]), "pos": a, "yaw": atan2(b.x - a.x, b.z - a.z)}
		if spec.has("hp_scale"):
			made["hp_scale"] = spec["hp_scale"]
		z = spawn_enemy(made)
		if spec.has("gear"):
			_dress_gear(z, spec["gear"])
		_world().track(z)
	var every: Array = spec.get("sound_every", [9.0, 17.0])
	_stalkers[id] = {"spec": spec, "z": z, "state": state, "idx": idx, "dir": 1, "wait": -1.0, "stare": 0.0, "unlit": 0.0,
			"back": 0.0, "lost": 0.0, "sound_t": randf_range(float(every[0]) * 0.5, float(every[1]))}
	if state == "prowl":
		_stalker_walk(_stalkers[id], idx)
	stalker_log.append({"id": id, "event": "spawn", "cause": state, "t": elapsed})


func _stalker_walk(s: Dictionary, idx: int, hurry := 1.0) -> void:
	var spec: Dictionary = s["spec"]
	var points: Array = spec["waypoints"]
	s["idx"] = clampi(idx, 0, points.size() - 1)
	s["wait"] = -1.0
	(s["z"] as CampaignZombie).set_prowl(points[int(s["idx"])], float(spec.get("speed_scale", 0.5)) * hurry)


func _stalker_nearest(points: Array, at: Vector3) -> int:
	var best := 0
	var best_d := INF
	for i in points.size():
		var d := (points[i] as Vector3).distance_to(at)
		if d < best_d:
			best_d = d
			best = i
	return best


## The waypoint farthest from the player that they cannot see (never `skip`, never nearer than `min_gap`), or -1.
## `hidden` asks for more than a turned back: nothing but stone between it and the player (where a body is first put).
func _stalker_far(points: Array, skip: int, min_gap := 0.0, hidden := false) -> int:
	var best := -1
	var best_d := -1.0
	for i in points.size():
		var wp: Vector3 = points[i]
		var d := player_distance(wp)
		if i == skip or d < min_gap:
			continue
		if hidden and d < 34.0 and (_has_sight(wp + Vector3(0.0, 1.4, 0.0)) or _has_sight(wp + Vector3(0.0, 0.5, 0.0))):
			continue
		if not hidden and can_see_point(wp + Vector3(0.0, 1.2, 0.0)):
			continue
		if d > best_d:
			best_d = d
			best = i
	return best


## Where a prowler that the light has just left goes to ground: the nearest waypoint to itself that the player cannot
## see and is not standing near. It is gone when the beam comes back, but it has not gone far. -1 when there is none.
func _stalker_cover(points: Array, from: Vector3) -> int:
	var best := -1
	var best_d := INF
	for i in points.size():
		var wp: Vector3 = points[i]
		var d := wp.distance_to(from)
		if d < 1.5 or player_distance(wp) < 7.0 or can_see_point(wp + Vector3(0.0, 1.2, 0.0)):
			continue
		if d < best_d:
			best_d = d
			best = i
	return best if best >= 0 else _stalker_far(points, -1)


## Where a prowler goes next. Stalking, it works toward the waypoint nearest the player that the player cannot see,
## better still one at their back, with enough chance in it that it never comes the same way twice. Otherwise (or
## with nowhere unseen to go) it walks its beat: there and back, or round when the chapter says "loop".
func _stalker_pick(s: Dictionary, look: Vector3) -> int:
	var spec: Dictionary = s["spec"]
	var points: Array = spec["waypoints"]
	var cur := int(s["idx"])
	var n := points.size()
	if bool(spec.get("stalk", true)):
		var at := gm.player.global_position
		var keep_off := float(spec.get("keep_off", 3.0))
		var best := -1
		var best_score := -INF
		for i in n:
			var wp: Vector3 = points[i]
			var gap := player_distance(wp)
			if i == cur or gap < keep_off or can_see_point(wp + Vector3(0.0, 1.2, 0.0)):
				continue
			var dir := wp - at
			dir.y = 0.0
			var score := -gap + randf_range(0.0, 5.0)
			if dir.length_squared() > 0.01 and look.dot(dir.normalized()) < 0.0:
				score += 4.0
			if score > best_score:
				best_score = score
				best = i
		if best >= 0:
			return best
	if bool(spec.get("loop", false)):
		return (cur + 1) % n
	var step := int(s["dir"])
	if cur + step < 0 or cur + step >= n:
		step = -step
		s["dir"] = step
	return clampi(cur + step, 0, n - 1)


## Five times a second: every prowler decides whether to keep walking, stand in the light, slip away or charge.
func _tick_stalkers(step: float) -> void:
	_start_stalkers()
	if _stalkers.is_empty():
		return
	var p := gm.player
	if p == null or p.camera == null or p.dead:
		return
	var look := -p.camera.global_transform.basis.z
	look.y = 0.0
	look = look.normalized() if look.length_squared() > 0.0001 else Vector3.FORWARD
	for id: String in _stalkers.keys():
		var s: Dictionary = _stalkers[id]
		var zv: Variant = s["z"]
		if not is_instance_valid(zv) or (zv as CampaignZombie).dead:
			_stalkers.erase(id)
			_stalkers_dead[id] = true
			stalker_log.append({"id": id, "event": "dead", "cause": "", "t": elapsed})
			continue
		var z := zv as CampaignZombie
		var spec: Dictionary = s["spec"]
		var state := str(s["state"])
		if state == "rise":
			if not z.is_dormant() and not z.is_waking():
				s["state"] = "prowl"
				_stalker_walk(s, int(s["idx"]))
			continue
		var gap := player_distance(z.global_position)
		var face := z.face_focus_position()
		var chest := z.global_position + Vector3(0.0, 1.0, 0.0)
		var open := gap < 40.0 and (_has_sight(face) or _has_sight(chest))
		if state == "hunt":
			# a hunter that has lost its prey long enough goes back to working the dark (only where the chapter says so)
			var lose := float(spec.get("lose_after", 0.0))
			if lose <= 0.0 or open or gap < 4.0 or z.state != ZombieAI.State.CHASE or z.is_dormant() or z.is_waking() or z.is_crawler:
				s["lost"] = 0.0
				continue
			s["lost"] = float(s["lost"]) + step
			if float(s["lost"]) >= lose:
				s["state"] = "prowl"
				s["lost"] = 0.0
				s["stare"] = 0.0
				s["back"] = 0.0
				_stalker_walk(s, _stalker_pick(s, look))
				stalker_log.append({"id": id, "event": "prowl", "cause": "lost", "t": elapsed})
			continue
		# knocked about, hurt, burnt or shocked: it knows exactly where the player is
		if not z.is_prowling() or z.state != ZombieAI.State.CHASE:
			_stalker_hunt(id, "damage")
			continue
		if open and gap <= float(spec.get("alert_dist", 5.0)):
			_stalker_hunt(id, "close")
			continue
		var to_z := z.global_position - p.global_position
		to_z.y = 0.0
		if bool(spec.get("ambush_on_back", true)) and open and gap > 0.3 and gap <= float(spec.get("back_dist", 9.0)) \
				and look.dot(to_z.normalized()) < -0.25:
			s["back"] = float(s["back"]) + step
			if float(s["back"]) >= STALKER_BACK_HOLD:
				_stalker_hunt(id, "back")
				continue
		else:
			s["back"] = 0.0
		# the beam: it stops dead and stares. Held on it, the light brings it; taken off, it is gone when it comes back.
		if open and (_in_beam(face) or _in_beam(chest)):
			s["unlit"] = 0.0
			if not z.prowl_held():
				z.hold_prowl(true)
				stalker_log.append({"id": id, "event": "freeze", "cause": "beam", "t": elapsed})
			s["stare"] = float(s["stare"]) + step
			if float(s["stare"]) >= float(spec.get("stare_break", 2.6)):
				_stalker_hunt(id, "stare")
			continue
		if z.prowl_held():
			s["unlit"] = float(s["unlit"]) + step
			if float(s["unlit"]) >= 0.5:
				z.hold_prowl(false)
				var away := _stalker_cover(spec["waypoints"], z.global_position)
				_stalker_walk(s, away if away >= 0 else _stalker_pick(s, look), 1.5)
			continue
		s["stare"] = maxf(0.0, float(s["stare"]) - step * 0.5)
		if z.prowl_arrived():
			if float(s["wait"]) < 0.0:
				var dwell: Array = spec.get("dwell", [1.2, 3.5])
				s["wait"] = randf_range(float(dwell[0]), float(dwell[1]))
			s["wait"] = float(s["wait"]) - step
			if float(s["wait"]) <= 0.0:
				_stalker_walk(s, _stalker_pick(s, look))
		# what it is heard by, somewhere out in the dark
		s["sound_t"] = float(s["sound_t"]) - step
		if float(s["sound_t"]) <= 0.0:
			var every: Array = spec.get("sound_every", [9.0, 17.0])
			s["sound_t"] = randf_range(float(every[0]), float(every[1]))
			var kind := str(spec.get("sound", "stalker_scrape"))
			if kind != "" and gap <= STALKER_SOUND_RANGE:
				_sound(kind, z.global_position + Vector3(0.0, 0.6, 0.0), float(spec.get("sound_db", -3.0)))


## The prowl is over: it comes for the player, with its cry and a moment's grace.
func _stalker_hunt(id: String, cause: String) -> void:
	if not _stalkers.has(id):
		return
	var s: Dictionary = _stalkers[id]
	var zv: Variant = s["z"]
	if str(s["state"]) == "hunt" or not is_instance_valid(zv) or (zv as CampaignZombie).dead:
		return
	var z := zv as CampaignZombie
	var spec: Dictionary = s["spec"]
	s["state"] = "hunt"
	s["lost"] = 0.0
	z.hold_prowl(false)
	z.end_prowl()
	_send_at_player(z, float(spec.get("grace", 1.0)), float(spec.get("enrage", 3.0)))
	if spec.has("hunt_sound"):
		_sound(str(spec["hunt_sound"]), z.global_position + Vector3(0.0, 1.3, 0.0), float(spec.get("hunt_db", 2.0)))
	if spec.has("line") and not flag("stalker_said:" + id):
		set_flag("stalker_said:" + id)
		say(str(spec["line"]))
	stalker_log.append({"id": id, "event": "hunt", "cause": cause, "t": elapsed})
	chapter().on_stalker_hunt(self, id, cause)


## A noise the player made: a prowler it carries to stops prowling. The winch and a knife in the dark are not its cue.
func _stalkers_hear(pos: Vector3, radius: float, kind: String) -> void:
	if _stalkers.is_empty() or kind == "crank" or kind == "takedown":
		return
	for id: String in _stalkers.keys():
		var s: Dictionary = _stalkers[id]
		var zv: Variant = s["z"]
		if str(s["state"]) != "prowl" or not is_instance_valid(zv):
			continue
		if radius < float((s["spec"] as Dictionary).get("hears", 9.0)) and kind != "sprint":
			continue
		if noise_carries(pos, radius, (zv as CampaignZombie).global_position + Vector3(0.0, 1.0, 0.0)):
			_stalker_hunt(id, "noise")


# ambushes

## A trigger fired or an item was used: every ambush hung on it goes off.
func _trip_ambushes(event: String, key: String) -> void:
	if loading or finishing or not scares_enabled:
		return
	_read_scares()
	for spec: Dictionary in _ambush_specs:
		if str(spec.get(event, "")) == key:
			_trip_ambush(spec)


## Starts one ambush unless it has gone off already, its flags say no, or its dice do (one roll per run; `sure` is an
## ambush that already won its roll and is owed after a checkpoint restore).
func _trip_ambush(spec: Dictionary, sure := false) -> bool:
	var id := str(spec["id"])
	if _ambushes_fired.has(id) or gm.player.dead:
		return false
	if spec.has("requires_flag") and not flag(str(spec["requires_flag"])):
		return false
	if spec.has("unless_flag") and flag(str(spec["unless_flag"])):
		return false
	_ambushes_fired[id] = true
	if not sure and randf() > float(spec.get("chance", 1.0)):
		_ambushes_done[id] = true
		ambush_log.append({"id": id, "event": "skipped", "t": elapsed})
		return false
	_ambush_live.append({"spec": spec, "t": -float(spec.get("delay", 0.0)), "staged": false, "left": [], "wait": 0.0})
	return true


## Every frame: a tripped ambush waits out its delay, plays its cue, then puts its bodies out. A body is never set down
## where the player is looking: it waits for the lamp's dark cut or a turned head, and after AMBUSH_PATIENCE seconds of
## being stared at the ambush keeps its cue and gives the body up.
func _tick_ambushes(delta: float) -> void:
	var i := 0
	while i < _ambush_live.size():
		var a: Dictionary = _ambush_live[i]
		var spec: Dictionary = a["spec"]
		a["t"] = float(a["t"]) + delta
		if float(a["t"]) < 0.0:
			i += 1
			continue
		if not bool(a["staged"]):
			a["staged"] = true
			_stage_ambush(a)
		var left: Array = a["left"]
		var cover := _sputter_dark()
		var k := 0
		while k < left.size():
			var sp: Dictionary = left[k]
			var spot := _ambush_spot(sp, cover)
			if spot == Vector3.INF:
				k += 1
				continue
			var made := sp.duplicate()
			made["pos"] = spot
			if not made.has("yaw"):
				var to := gm.player.global_position - spot
				made["yaw"] = atan2(to.x, to.z)
			_send_at_player(spawn_enemy(made), float(spec.get("grace", 1.2)), float(spec.get("enrage", 0.0)))
			left.remove_at(k)
		if not left.is_empty():
			a["wait"] = float(a["wait"]) + delta
			if float(a["wait"]) < AMBUSH_PATIENCE:
				i += 1
				continue
			ambush_log.append({"id": str(spec["id"]), "event": "bodies_dropped", "t": elapsed})
		_ambush_live.remove_at(i)
		_ambushes_done[str(spec["id"])] = true
		ambush_log.append({"id": str(spec["id"]), "event": "fired", "t": elapsed})
		chapter().on_ambush(self, str(spec["id"]))


## Where one ambush body can be set down right now (its `pos`, else its `alt`), or INF when both are too near the
## player or being looked at. Under the cover of the lamp's dark cut nothing is being looked at.
func _ambush_spot(sp: Dictionary, cover: bool) -> Vector3:
	for key: String in ["pos", "alt"]:
		if not sp.has(key):
			continue
		var at: Vector3 = sp[key]
		if player_distance(at) < AMBUSH_MIN_DIST:
			continue
		if (cover and _dark_without_lamp(at)) or not _watched(at + Vector3(0.0, 1.2, 0.0)):
			return at
	return Vector3.INF


## With the flashlight out, is this spot black? Not under the open sky, and not within reach of a lit ceiling tube.
func _dark_without_lamp(at: Vector3) -> bool:
	if bool(chapter().environment().get("outdoor", false)):
		return false
	var w := _world()
	for fid in w.fixtures:
		var f := w.fixtures[fid] as CampaignFixture
		if not f.is_lit():
			continue
		var c := f.center_global()
		if Vector2(c.x - at.x, c.z - at.z).length() <= float((w.light_groups.get(f.group_id, {}) as Dictionary).get("range", 4.5)) + 1.0:
			return false
	return true


## The cue of an ambush: the door, the sleepers it rouses, the lamp, the sound, the body it moves, the jolt and the line.
func _stage_ambush(a: Dictionary) -> void:
	var spec: Dictionary = a["spec"]
	var p := gm.player
	var grace := float(spec.get("grace", 1.2))
	var rage := float(spec.get("enrage", 0.0))
	var source := Vector3.INF
	if spec.has("slam_door"):
		source = _slam_door(str(spec["slam_door"]))
	var up := 0
	for sid in spec.get("wake", []):
		var z := body(str(sid))
		if z == null or z.dead:
			continue
		up += 1
		if not z.is_dormant() or z.is_waking():
			continue # on its feet already: it needs no telling
		z.dormant_disturb("ambush")
		_send_at_player(z, grace, rage)
		if source == Vector3.INF:
			source = z.global_position + Vector3(0.0, 1.2, 0.0)
	var spawns: Array = (spec.get("spawn", []) as Array).duplicate()
	if up == 0:
		# everybody it would have roused is dead: the ambush still has somebody to send
		spawns.append_array(spec.get("backup", []))
	if source == Vector3.INF and not spawns.is_empty():
		source = ((spawns[0] as Dictionary)["pos"] as Vector3) + Vector3(0.0, 1.2, 0.0)
	a["left"] = spawns
	if spec.has("flicker"):
		sputter_flashlight(float(spec["flicker"]))
	if spec.has("sound"):
		var at: Vector3 = spec.get("sound_at", source)
		if at == Vector3.INF:
			# out of the dark at the player's back
			var back := p.camera.global_transform.basis.z
			back.y = 0.0
			at = p.global_position + back.normalized() * 4.0 + Vector3(0.0, 1.4, 0.0)
		_sound(str(spec["sound"]), at, float(spec.get("sound_db", 2.0)))
	if spec.has("reposition"):
		var move: Dictionary = spec["reposition"]
		_ambush_watch.append({"kind": "move", "ambush": str(spec["id"]), "spec": move, "t": float(move.get("window", 25.0))})
	var jolt := float(spec.get("trauma", 0.0))
	if jolt > 0.0:
		p.trauma = minf(1.0, p.trauma + jolt)
	say(str(spec.get("line", "")), bool(spec.get("line_now", false)))
	toast(str(spec.get("toast", "")))


## The opening a door stands in (its portal), for sound and for keeping it off the player's heels.
func _door_centre(door_id: String) -> Vector3:
	var w := _world()
	for portal: Dictionary in w.portals():
		if str(portal.get("door", "")) == door_id:
			var c := (portal["box"] as AABB).get_center()
			return Vector3(c.x, 1.2, c.z)
	var door := w.doors.get(door_id) as CampaignDoor
	return door.global_position + Vector3(0.0, 1.2, 0.0) if door != null else Vector3.INF


## Slams an open door shut. Only a door with a handle of its own (a "door" or "pry" item) is ever shut, and the handle
## works again afterwards, so nobody is locked in or out; a player standing in the opening is waited out first. Returns
## where the slam is heard from (INF when there is nothing to slam).
func _slam_door(door_id: String) -> Vector3:
	var w := _world()
	var door := w.doors.get(door_id) as CampaignDoor
	if door == null or not door.is_open() or _door_items(door_id).is_empty():
		return Vector3.INF
	var at := _door_centre(door_id)
	if player_distance(at) < 1.6:
		_ambush_watch.append({"kind": "slam", "door": door_id, "at": at, "t": 5.0})
	else:
		_do_slam(door_id, at)
	return at


## A slammed door stays "opened" as far as the story goes (objectives never step back); it is listed as slammed so a
## checkpoint puts it back shut, and its handle takes [E] again, from either side: the handle's box is made to stand
## proud of both faces of the door, so the look ray finds it before the leaf whichever side the player was shut on.
func _rearm_door(door_id: String) -> void:
	_slammed[door_id] = true
	var centre := _door_centre(door_id)
	for item: Variant in _door_items(door_id):
		var it := item as CampaignInteractable
		it.set_spent(false)
		used.erase(it.item_id)
		for child in it.get_children():
			var cs := child as CollisionShape3D
			var box := cs.shape as BoxShape3D if cs != null else null
			if box == null or centre == Vector3.INF:
				continue
			var plane := it.to_local(Vector3(centre.x, it.global_position.y, centre.z))
			var size := box.size
			if size.x <= size.z:
				cs.position.x = plane.x
				size.x = maxf(size.x, 0.9)
			else:
				cs.position.z = plane.z
				size.z = maxf(size.z, 0.9)
			box.size = size


func _door_items(door_id: String) -> Array:
	var out: Array = []
	var w := _world()
	for iid in w.items:
		var it := w.items[iid] as CampaignInteractable
		if str(it.spec.get("door", "")) == door_id and (it.item_kind == "door" or it.item_kind == "pry"):
			out.append(it)
	return out


func _do_slam(door_id: String, at: Vector3) -> void:
	var door := _world().doors.get(door_id) as CampaignDoor
	if door == null or not door.is_open():
		return
	door.close(0.24)
	_sound("door_slam_heavy", at, 5.0)
	_rearm_door(door_id)
	var p := gm.player
	p.trauma = minf(1.0, p.trauma + 0.3 * clampf(1.0 - player_distance(at) / 14.0, 0.0, 1.0))
	ambush_log.append({"id": door_id, "event": "slam", "t": elapsed})


## Five times a second: ambushes hung on a flag, doors waiting for the player to step clear, bodies waiting to be moved
## unseen and moved bodies waiting to be found.
func _tick_ambush_watch(step: float) -> void:
	if scares_enabled and not gm.player.dead:
		_read_scares()
		var at := gm.player.global_position + Vector3(0.0, 0.9, 0.0)
		for spec: Dictionary in _ambush_specs:
			if _ambushes_fired.has(str(spec["id"])):
				continue
			if (spec.has("flag") and flag(str(spec["flag"]))) or (spec.has("box") and (spec["box"] as AABB).has_point(at)):
				_trip_ambush(spec)
	for i in range(_ambush_watch.size() - 1, -1, -1):
		var job: Dictionary = _ambush_watch[i]
		job["t"] = float(job["t"]) - step
		var done := false
		match str(job["kind"]):
			"slam":
				if player_distance(job["at"]) >= 1.6:
					_do_slam(str(job["door"]), job["at"])
					done = true
			"move":
				done = _move_unseen(job)
			"found":
				done = _wake_when_found(job)
		if done or float(job["t"]) <= 0.0:
			_ambush_watch.remove_at(i)


## Moves a sleeping body to where the ambush wants it once neither place is in the player's sight. With "wake" the job
## then waits for the player to find it. True when the job is over.
func _move_unseen(job: Dictionary) -> bool:
	var move: Dictionary = job["spec"]
	var sid := ""
	for candidate in move.get("ids", [move.get("id", "")]):
		if sleeper_dormant(str(candidate)):
			sid = str(candidate)
			break
	if sid == "":
		return true # every one of them was woken or killed where it lay: the moment has passed
	job["id"] = sid
	var z := body(sid)
	var to: Vector3 = move["pos"]
	if player_distance(to) < 4.5 or can_see_point(z.global_position + Vector3(0.0, 0.6, 0.0)) or can_see_point(to + Vector3(0.0, 1.2, 0.0)):
		return false
	relocate_sleeper(sid, to, float(move.get("yaw", 0.0)), str(move.get("pose", "STANDING")))
	ambush_log.append({"id": str(job["ambush"]), "event": "moved", "t": elapsed})
	if not bool(move.get("wake", true)):
		return true
	job["kind"] = "found"
	job["t"] = float(move.get("wake_after", 10.0)) + WAKE_POLL * 2.0
	return false


## The body that was moved: the moment the player sees it within reach it lifts its head and comes (the ordinary tell,
## growl and all). Never looked at, it comes anyway once `wake_after` seconds are up.
func _wake_when_found(job: Dictionary) -> bool:
	var move: Dictionary = job["spec"]
	var sid := str(job["id"])
	if not sleeper_dormant(sid):
		return true
	var z := body(sid)
	var found := player_distance(z.global_position) <= float(move.get("wake_dist", 7.0)) and can_see_point(z.face_focus_position())
	if not found and float(job["t"]) > WAKE_POLL * 1.5:
		return false
	wake(sid, "ambush")
	return true


# the lamp

## The flashlight's voltage drops: it stutters two or three times, cuts out, and catches again `seconds` later. The lamp
## is never switched off, so nothing that asks whether the light is on notices: its light is only taken out of the
## frames that are drawn. False when the lamp is off or already sputtering.
func sputter_flashlight(seconds := 0.45) -> bool:
	var p := gm.player
	if p == null or p.dead or not p.flashlight_on or p.flashlight == null or seconds < 0.1 or not _sputter.is_empty():
		return false
	_sputter = {"t": 0.0, "len": seconds, "dark": minf(SPUTTER_DARK, seconds * 0.55), "seed": randi() % 997}
	if not RenderingServer.frame_pre_draw.is_connected(_sputter_pre_draw):
		RenderingServer.frame_pre_draw.connect(_sputter_pre_draw)
		RenderingServer.frame_post_draw.connect(_sputter_post_draw)
		# and once more before anything is processed, in case the renderer reports its frame late (threaded drawing)
		get_tree().process_frame.connect(_sputter_post_draw)
	ambush_log.append({"id": "", "event": "sputter", "t": elapsed})
	return true


func sputtering() -> bool:
	return not _sputter.is_empty()


## True while the sputter has the lamp fully out.
func _sputter_dark() -> bool:
	if _sputter.is_empty():
		return false
	var t := float(_sputter["t"])
	return t >= float(_sputter["len"]) - float(_sputter["dark"]) and t < float(_sputter["len"])


## Share of its light the lamp gives at this moment of the sputter: the stutter, the dark cut, then the bulb catching.
func _sputter_level() -> float:
	if _sputter.is_empty():
		return 1.0
	var t := float(_sputter["t"])
	var length := float(_sputter["len"])
	var lead := length - float(_sputter["dark"])
	if t < lead:
		# two dips, each long enough to survive the feed's temporal smoothing, the second from a weaker glow
		var u := t / maxf(lead, 0.01)
		var jitter := 0.12 * fposmod(sin(float(int(_sputter["seed"])) * 12.9898) * 43758.5453, 1.0)
		if u < 0.30:
			return 0.04
		if u < 0.52:
			return 0.78 + jitter
		if u < 0.76:
			return 0.08
		return 0.5 + jitter
	if t < length:
		return 0.0
	var u := (t - length) / SPUTTER_TAIL
	return 0.45 if u < 0.3 else (0.0 if u < 0.55 else 1.0)


func _tick_sputter(delta: float) -> void:
	if _sputter.is_empty():
		return
	_sputter["t"] = float(_sputter["t"]) + delta
	if float(_sputter["t"]) >= float(_sputter["len"]) + SPUTTER_TAIL or gm.player.dead or not gm.player.flashlight_on:
		_end_sputter()


## Just before a frame is drawn: the lamp and everything that rides on it is turned down for that frame only.
func _sputter_pre_draw() -> void:
	if _sputter.is_empty() or gm == null or gm.player == null or not _sputter_saved.is_empty():
		return
	var k := _sputter_level()
	if k >= 0.999:
		return
	var p := gm.player
	for light: Light3D in [p.flashlight, p.flashlight_spill, p.flashlight_bounce, p.vm_fill]:
		if light == null or not is_instance_valid(light) or not light.visible:
			continue
		var energy := light.light_energy
		_sputter_saved.append([light, energy])
		# never quite zero: a lamp at nothing drops out of the Compatibility light set and comes back with a hitch
		light.light_energy = maxf(energy * k, minf(energy, 0.001))
	if k < 0.3 and p.flashlight_cone != null and p.flashlight_cone.visible:
		p.flashlight_cone.visible = false
		_sputter_cone = true


func _sputter_post_draw() -> void:
	for pair: Array in _sputter_saved:
		if is_instance_valid(pair[0]):
			(pair[0] as Light3D).light_energy = float(pair[1])
	_sputter_saved.clear()
	if _sputter_cone:
		_sputter_cone = false
		if gm != null and gm.player != null and gm.player.flashlight_cone != null:
			gm.player.flashlight_cone.visible = true


func _end_sputter() -> void:
	_sputter = {}
	_sputter_post_draw()
	if RenderingServer.frame_pre_draw.is_connected(_sputter_pre_draw):
		RenderingServer.frame_pre_draw.disconnect(_sputter_pre_draw)
		RenderingServer.frame_post_draw.disconnect(_sputter_post_draw)
		if is_inside_tree() and get_tree().process_frame.is_connected(_sputter_post_draw):
			get_tree().process_frame.disconnect(_sputter_post_draw)


# the chapters' side of it

## The live body of a prowler, or null (not out yet, or dead).
func stalker(id: String) -> CampaignZombie:
	if not _stalkers.has(id):
		return null
	var zv: Variant = _stalkers[id]["z"]
	return zv as CampaignZombie if is_instance_valid(zv) else null


## "" (not out yet), "rise", "prowl", "hunt" or "dead".
func stalker_state(id: String) -> String:
	if _stalkers_dead.has(id):
		return "dead"
	return str(_stalkers[id]["state"]) if _stalkers.has(id) else ""


## Sends a prowler at the player now.
func release_stalker(id: String, cause := "scripted") -> void:
	_stalker_hunt(id, cause)


## True from the moment an ambush is tripped (whether or not its dice let it play).
func ambush_fired(id: String) -> bool:
	return _ambushes_fired.has(id)


## Sets off one of the chapter's ambushes by id (a story hook's own moment). False when it cannot go off.
func fire_ambush(id: String) -> bool:
	if not scares_enabled or loading or finishing:
		return false
	_read_scares()
	for spec: Dictionary in _ambush_specs:
		if str(spec["id"]) == id:
			return _trip_ambush(spec)
	return false


## A scare sound by name (see SCARE_SOUNDS) or any CampaignAudio kind, at a point.
func play_scare(kind: String, at: Vector3, db := 0.0) -> void:
	_sound(kind, at, db)


# ---- glass cabinets and pickpockets -----------------------------------------------------------------------------------

func _has_case_key(spec: Dictionary) -> bool:
	return spec.has("key_flag") and flag(str(spec["key_flag"]))


## The cabinet is open, one way or the other: what was behind the glass can be taken.
func _open_case(item_id: String, how: String) -> void:
	var w := _world()
	if case_state.has(item_id) or not w.items.has(item_id):
		return
	case_state[item_id] = how
	var it := w.items[item_id] as CampaignInteractable
	var spec := it.spec
	it.set_spent(true)
	used[item_id] = true
	for inner in spec.get("reveals", []):
		if w.items.has(str(inner)):
			(w.items[str(inner)] as CampaignInteractable).set_locked(false)
	if spec.has("sets_flag"):
		set_flag(str(spec["sets_flag"]))
	say(str(spec.get("line", "")))
	chapter().on_item_used(self, item_id)
	chapter().on_case_opened(self, item_id, how)
	_trip_ambushes("item", item_id)
	if spec.has("checkpoint"):
		_save(str(spec["checkpoint"]))


## [E] on a cabinet: the key swings it open without a sound; without it, an elbow goes through the glass.
func _use_case(it: CampaignInteractable) -> String:
	var glass := _world().cases.get(it.item_id) as CampaignGlassCase
	if glass == null:
		return ""
	if _has_case_key(it.spec):
		var msg := str(it.spec.get("toast", chapter().text("toast_glass_key")))
		glass.open_quietly()
		_sound("keys", it.global_position, -8.0)
		_open_case(it.item_id, "key")
		return msg
	# GameManager.on_prop_broken carries the 14 m glass noise and reports back to on_prop_broken above
	glass.take_prop_damage(999.0, glass.center_global(), -glass.global_transform.basis.z, "melee")
	return ""


## The sleeper an item is to be lifted off, while it lies asleep and the chapter asks for that.
func _asleep_target(spec: Dictionary) -> CampaignZombie:
	var z := body(str(spec.get("target", "")))
	return z if z != null and not z.dead and z.is_dormant() and not z.is_waking() else null


func _pickpocket_refused(spec: Dictionary) -> bool:
	var z := body(str(spec.get("target", "")))
	return bool(spec.get("requires_target_dormant", true)) and z != null and not z.dead and _asleep_target(spec) == null


## What rides on a sleeper (a key ring on its belt) follows its hips.
func _tick_followers() -> void:
	var w := _world()
	for id in w.items:
		var it := w.items[id] as CampaignInteractable
		if it.spent or it.item_kind != "pickpocket" or not bool(it.spec.get("follow", false)):
			continue
		var z := body(str(it.spec.get("target", "")))
		if z != null and z.hips_bone >= 0 and not z.has_meta(&"under_shroud"):
			it.global_position = z._bone_w(z.hips_bone) + z.global_transform.basis * (it.spec.get("follow_offset", Vector3.ZERO) as Vector3)


# ---- weapons --------------------------------------------------------------------------------------------------------

## A WEAPONS index from an index or the start of a weapon's name ("M870", "MP5A3"); -1 if there is none.
static func weapon_index(which: Variant) -> int:
	if which is int or which is float:
		var i := int(which)
		return i if i >= 0 and i < PlayerBodycam.WEAPONS.size() and i != 3 else -1
	var want := str(which).to_upper()
	for k in PlayerBodycam.WEAPONS.size():
		if k != 3 and want != "" and str(PlayerBodycam.WEAPONS[k]["name"]).to_upper().begins_with(want):
			return k
	return -1


## A gun off a rack: a new one comes with the chapter's rounds, a second one of a carried gun only gives its spare ones.
func _take_firearm(wi: int, spec: Dictionary) -> String:
	var p := gm.player
	var short := p._weapon_short_label(wi)
	var reserve := int(spec.get("reserve", -1))
	if p.firearm_slots.has(wi) or p.special_slot == wi:
		var add := reserve if reserve >= 0 else int(PlayerBodycam.WEAPONS[wi]["reserve_max"])
		p.ammo_reserve[wi] += add
		return chapter().text("toast_firearm_ammo") % [add, short]
	p.acquire_weapon(wi, bool(spec.get("equip", true)))
	if spec.has("mag"):
		p.ammo_in_mag[wi] = clampi(int(spec["mag"]), 0, p.get_weapon_mag_size(wi))
	if reserve >= 0:
		p.ammo_reserve[wi] = reserve
	return chapter().text("toast_firearm") % short


# ---- interactables ---------------------------------------------------------------------------------------------------

func item_prompt(it: CampaignInteractable) -> String:
	if loading or finishing:
		return ""
	var c := chapter()
	var own: Variant = c.item_prompt(self, it)
	if own != null:
		return str(own)
	var label := str(it.spec.get("label", ""))
	if it.item_kind in ["door", "pry"]:
		if used.has(it.item_id):
			return ""
		if it.item_kind == "pry" and not has_melee(str(it.spec.get("needs", ""))):
			return str(it.spec.get("needs_label", ""))
	if _refused(it.spec):
		return str(it.spec.get("refusal", ""))
	match it.item_kind:
		"door", "pry", "pickup_melee", "pickup_part", "custom":
			return "[E] " + label
		"pickup_firearm":
			var wi := weapon_index(it.spec.get("weapon", -1))
			if wi < 0:
				return ""
			return "[E] " + label if label != "" else c.text("prompt_firearm") % gm.player._weapon_short_label(wi)
		"pickup_throwable":
			var kind := str(it.spec.get("grenade", "frag"))
			return "[E] " + label if label != "" else c.text("prompt_throwable") % str(PlayerBodycam.GRENADE_LABELS.get(kind, kind))
		"pickup_key":
			return "[E] " + label if label != "" else c.text("prompt_key")
		"pickpocket":
			if _pickpocket_refused(it.spec):
				return str(it.spec.get("refusal_awake", c.text("refusal_pickpocket")))
			return "[E] " + label if label != "" else c.text("prompt_pickpocket")
		"glass_case":
			if _has_case_key(it.spec):
				var key_label := str(it.spec.get("key_label", ""))
				return "[E] " + key_label if key_label != "" else c.text("prompt_glass_key")
			return "[E] " + label if label != "" else c.text("prompt_glass")
		"breaker":
			return "[E] " + label if label != "" else c.text("prompt_breaker")
		"holdout":
			var hid := str(it.spec.get("holdout", ""))
			if not _holdout.is_empty() or holdouts_done.has(hid):
				return ""
			return "[E] " + label if label != "" else c.text("prompt_holdout")
		"pickup_ammo":
			var gun := weapon_index(it.spec.get("weapon", 0))
			return c.text("prompt_ammo") if gun == 0 else c.text("prompt_ammo_other") % gm.player._weapon_short_label(maxi(gun, 0))
		"lore":
			return c.text("prompt_lore")
		"crank":
			if _crank >= 1.0:
				return ""
			var spec := c.crank_spec()
			if crank_ready():
				return c.text("prompt_crank")
			return str(spec.get("fit_prompt" if used.has(str(spec.get("part", ""))) else "spindle_prompt", ""))
		"button":
			if not _stands_in(it.spec):
				return c.text("prompt_stand")
			return "[E] " + label
	return ""


func item_detail(it: CampaignInteractable) -> String:
	var c := chapter()
	match it.item_kind:
		"crank":
			if crank_ready():
				return c.text("detail_crank") % int(round(_crank * 100.0))
			var spec := c.crank_spec()
			return "" if used.has(str(spec.get("part", ""))) else str(spec.get("spindle_detail", ""))
		"pickup_ammo":
			return c.text("detail_ammo") % int(it.spec.get("rounds", 7))
		"pry":
			return "" if has_melee(str(it.spec.get("needs", ""))) else str(it.spec.get("needs_detail", ""))
		"pickpocket":
			if gm.player.flashlight_on and bool(it.spec.get("silent_if_light_off", true)) and _asleep_target(it.spec) != null:
				return str(it.spec.get("light_detail", c.text("detail_pickpocket_light")))
	return ""


func _refused(spec: Dictionary) -> bool:
	return spec.has("requires_flag") and not flag(str(spec["requires_flag"]))


## A winch that came without its handle turns only once the handle is on the spindle.
func crank_ready() -> bool:
	var spec := chapter().crank_spec()
	return not spec.has("part") or flag(str(spec.get("fitted_flag", "")))


## [E] on the winch before it is ready: look at the bare spindle, or seat the handle on it.
func _use_winch(it: CampaignInteractable) -> String:
	var spec := chapter().crank_spec()
	if crank_ready():
		return ""
	_sound("clank", it.global_position, -9.0)
	var msg := ""
	if used.has(str(spec["part"])):
		set_flag(str(spec["fitted_flag"]))
		_set_crank(_crank)
		msg = str(spec.get("fit_toast", ""))
	elif not flag(str(spec["spindle_flag"])):
		set_flag(str(spec["spindle_flag"]))
		say(str(spec.get("spindle_line", "")), true)
	chapter().on_item_used(self, it.item_id)
	_trip_ambushes("item", it.item_id)
	return msg


func _stands_in(spec: Dictionary) -> bool:
	return not spec.has("stand") or (spec["stand"] as AABB).has_point(gm.player.global_position + Vector3(0.0, 0.9, 0.0))


## [E] on an item. Returns the line for the HUD toast ("" for none).
func use_item(it: CampaignInteractable) -> String:
	if loading or finishing or gm.player.dead:
		return ""
	var p := gm.player
	var w := _world()
	var c := chapter()
	var msg := ""
	var at := it.global_position
	if it.item_kind == "pry" and not has_melee(str(it.spec.get("needs", ""))):
		_sound("clank", at, -16.0)
		return ""
	if _refused(it.spec):
		return ""
	match it.item_kind:
		"door", "pry":
			var door_id := str(it.spec["door"])
			it.set_spent(true)
			used["open:" + door_id] = true
			_slammed.erase(door_id)
			# The noise goes out while the door is still shut; the leaf gives a moment later
			p.emit_player_noise(at, float(it.spec.get("noise", 4.0)), "pry" if it.item_kind == "pry" else "door")
			_sound(str(it.spec.get("sound", "door")), at, 0.0)
			var door := w.doors[door_id] as CampaignDoor
			_pending.append([0.45 if it.item_kind == "pry" else 0.12, door.open.bind(float(it.spec.get("open_time", 1.6)))])
		"pickup_melee":
			it.set_spent(true)
			p.acquire_melee_weapon(str(it.spec["melee"]))
			# The new tool is taken, not swapped in: the blade the player knows stays on the melee key
			if it.spec.has("keep_melee"):
				p.select_melee_weapon(str(it.spec["keep_melee"]))
			p.emit_player_noise(at, float(it.spec.get("noise", 3.0)), "pickup")
			_sound(str(it.spec.get("sound", "clank")), at, -4.0)
			msg = str(it.spec.get("toast", ""))
		"pickup_part":
			it.set_spent(true)
			p.emit_player_noise(at, float(it.spec.get("noise", 2.0)), "pickup")
			_sound(str(it.spec.get("sound", "clank")), at, -6.0)
			msg = str(it.spec.get("toast", ""))
		"pickup_ammo":
			var gun := weapon_index(it.spec.get("weapon", 0))
			if gun < 0:
				return ""
			it.set_spent(true)
			var rounds := int(it.spec.get("rounds", 7))
			p.ammo_reserve[gun] += rounds
			_sound("clank", at, -18.0)
			msg = c.text("toast_ammo") % rounds if gun == 0 else c.text("toast_ammo_other") % [rounds, p._weapon_short_label(gun)]
		"pickup_firearm":
			var wi := weapon_index(it.spec.get("weapon", -1))
			if wi < 0:
				return ""
			it.set_spent(true)
			msg = _take_firearm(wi, it.spec)
			p.emit_player_noise(at, float(it.spec.get("noise", 3.0)), "pickup")
			_sound(str(it.spec.get("sound", "clank")), at, -4.0)
		"pickup_throwable":
			var kind := str(it.spec.get("grenade", "frag"))
			var held := int(p.grenade_counts.get(kind, 0))
			if held >= 6:
				return "" # full pouch: they stay where they are
			it.set_spent(true)
			p.add_grenade(kind, int(it.spec.get("count", 1)))
			if int(p.grenade_counts.get(p.equipped_grenade, 0)) <= 0:
				p.select_grenade(kind)
			p.emit_player_noise(at, float(it.spec.get("noise", 2.0)), "pickup")
			_sound(str(it.spec.get("sound", "clank")), at, -10.0)
			msg = c.text("toast_throwable") % [int(p.grenade_counts.get(kind, 0)) - held, str(PlayerBodycam.GRENADE_LABELS.get(kind, kind))]
		"pickup_key":
			it.set_spent(true)
			if float(it.spec.get("noise", 0.0)) > 0.0:
				p.emit_player_noise(at, float(it.spec["noise"]), "pickup")
			_sound(str(it.spec.get("sound", "keys")), at, -8.0)
		"pickpocket":
			if _pickpocket_refused(it.spec):
				return ""
			var asleep := _asleep_target(it.spec)
			if asleep != null and p.flashlight_on and bool(it.spec.get("silent_if_light_off", true)):
				asleep.wake_from_dormant(p.global_position, WAKE_TELL, "pickpocket")
				return str(it.spec.get("loud_toast", c.text("toast_pickpocket_loud")))
			it.set_spent(true)
			if float(it.spec.get("noise", 0.0)) > 0.0:
				p.emit_player_noise(at, float(it.spec["noise"]), "pickup")
			_sound(str(it.spec.get("sound", "keys")), at, -10.0)
			msg = c.text("toast_pickpocket")
		"glass_case":
			return _use_case(it)
		"breaker":
			it.set_spent(true)
			used[it.item_id] = true
			p.emit_player_noise(at, float(it.spec.get("noise", 5.0)), "breaker")
			_sound(str(it.spec.get("sound", "breaker")), at, 0.0)
			msg = _throw_breaker(it.item_id)
		"holdout":
			var hid := str(it.spec.get("holdout", ""))
			if not _holdout.is_empty() or holdouts_done.has(hid):
				return ""
			it.set_spent(true)
			_sound(str(it.spec.get("sound", "breaker")), at, -4.0)
			if not start_holdout(hid):
				it.set_spent(false)
				return ""
		"custom":
			if bool(it.spec.get("once", true)):
				it.set_spent(true)
			if float(it.spec.get("noise", 0.0)) > 0.0:
				p.emit_player_noise(at, float(it.spec["noise"]), "pickup")
			if it.spec.has("sound"):
				_sound(str(it.spec["sound"]), at, -6.0)
		"lore":
			it.set_spent(true)
			evidence += 1
			_sound("tape", at, -6.0)
			say(str(it.spec.get("line", "")), true)
			msg = c.text("toast_lore")
		"crank":
			return _use_winch(it)
		"button":
			if not _stands_in(it.spec):
				return ""
			it.set_spent(true)
			used[it.item_id] = true
			_sound("clank", at, -6.0)
			_start_finale()
			return ""
		_:
			return ""
	used[it.item_id] = true
	if it.spec.has("sets_flag"):
		set_flag(str(it.spec["sets_flag"]))
	if it.spec.has("toast"):
		msg = str(it.spec["toast"])
	if it.item_kind != "lore" and it.spec.has("line"):
		say(str(it.spec["line"]))
	c.on_item_used(self, it.item_id)
	_trip_ambushes("item", it.item_id)
	if it.spec.has("checkpoint"):
		_save(str(it.spec["checkpoint"]))
	return msg


# ---- the hand crank --------------------------------------------------------------------------------------------------

func _tick_crank(delta: float) -> void:
	var spec := chapter().crank_spec()
	if spec.is_empty():
		return
	var w := _world()
	var item := w.items.get(str(spec["item"])) as CampaignInteractable
	var p := gm.player
	var hold := item != null and _crank < 1.0 and crank_ready() and p.input_enabled and not p.dead and Input.is_action_pressed("interact") \
			and p.get_looked_interactable() == item
	if hold and not cranking:
		_crank_noise_t = 0.0 # the first links ring out at once
		_ratchet_t = 0.0
	cranking = hold
	if not hold:
		return
	var seconds := float(spec.get("seconds", 20.0))
	_set_crank(_crank + delta / seconds)
	_crank_noise_t -= delta
	if _crank_noise_t <= 0.0:
		_crank_noise_t += float(spec.get("noise_every", 3.5))
		p.emit_player_noise(item.global_position, float(spec.get("noise_radius", 14.0)), "crank")
		_sound("chain", item.global_position + Vector3(0.0, 1.2, 0.0), 3.0)
	_ratchet_t -= delta
	if _ratchet_t <= 0.0:
		_ratchet_t += 0.34
		_sound("ratchet", item.global_position, -7.0)
	var door := w.doors[str(spec["door"])] as CampaignDoor
	var wheel: Variant = door.get_meta(&"wheel", null)
	if wheel != null:
		(wheel as Node3D).rotate_object_local(door.get_meta(&"wheel_axis", Vector3.BACK), -delta * 2.3)
	for wake: Array in spec.get("wakes", []):
		var sid := str(wake[1])
		if _crank >= float(wake[0]) and not _crank_woken.has(sid):
			_crank_woken[sid] = true
			var z := body(sid)
			if z != null and not z.dead and z.is_dormant() and not z.is_waking():
				z.wake_from_dormant(p.global_position, WAKE_TELL, "crank")
	if _crank >= 1.0:
		cranking = false
		used["open:" + str(spec["door"])] = true
		item.set_spent(true)
		used[item.item_id] = true
		_sound("clank", door.global_position + Vector3(0.0, 2.6, 0.0), 4.0)
		say(str(spec.get("done_line", "")), true)


## Gate height, lamp colour and progress together (restore and reset use it too).
func _set_crank(v: float) -> void:
	var spec := chapter().crank_spec()
	var w := _world()
	_crank = clampf(v, 0.0, 1.0)
	if spec.is_empty() or w == null or not w.doors.has(str(spec.get("door", ""))):
		return
	var door := w.doors[str(spec["door"])] as CampaignDoor
	door.set_fraction(_crank)
	var wheel: Variant = door.get_meta(&"wheel", null)
	if wheel != null:
		(wheel as Node3D).visible = crank_ready()
	var green := _crank >= 1.0
	var color := LAMP_GREEN if green else LAMP_RED
	var lens := w.find_child(str(spec.get("lamp", "")), true, false) as MeshInstance3D
	if lens != null:
		var m := lens.material_override as StandardMaterial3D
		if m != null:
			m.albedo_color = color * 0.2
			m.emission = color
	var light := w.find_child(str(spec.get("light", "")), true, false) as Light3D
	if light != null:
		light.light_color = color


# ---- checkpoints -----------------------------------------------------------------------------------------------------

func _save(id: String) -> void:
	var c := chapter()
	var cp: Dictionary = c.checkpoints().get(id, {})
	if cp.is_empty():
		return
	checkpoint_id = id
	var p := gm.player
	var w := _world()
	var states := {}
	for sid in _sleeper_ids:
		var z := body(sid)
		var st := "dormant"
		if z == null or z.dead:
			st = "taken" if z != null and z.taken_down else "dead"
		states[sid] = st
	var opened: Array = []
	for did in w.doors:
		if used.has("open:" + str(did)):
			opened.append(did)
	var pickups: Array = []
	for iid in w.items:
		if (w.items[iid] as CampaignInteractable).spent:
			pickups.append(iid)
	var triggers: Array = fired.keys()
	if not _holdout.is_empty():
		# a holdout in progress is never saved half done: its start and the doors it shut are left as they were
		var running: Dictionary = _holdout["spec"]
		triggers.erase(str(running.get("start_trigger", "")))
		for iid2 in pickups.duplicate():
			if str((w.items[iid2] as CampaignInteractable).spec.get("holdout", "")) == str(running["id"]):
				pickups.erase(iid2)
		for did2 in _holdout["was_open"]:
			if not opened.has(did2):
				opened.append(did2)
	var at: Vector3 = cp["pos"]
	CampaignCheckpoint.write({
		"chapter": c.id(), "checkpoint": id, "label": cp.get("label", ""), "completed": false,
		"pos": [at.x, at.y, at.z], "yaw": float(cp.get("yaw", 0.0)),
		"health": p.health, "loadout": p.export_campaign_loadout(), "flashlight": p.flashlight_on,
		"sleepers": states, "doors": opened, "pickups": pickups, "crank": _crank,
		"flags": flags.duplicate(), "triggers": triggers, "kills": gm.kills, "headshots": gm.headshots,
		"power": power.keys(), "broken": broken_fixtures.keys(), "cases": case_state.duplicate(),
		"holdouts": holdouts_done.keys(), "entry": _entry_kit,
		"relocated": _relocated.duplicate(),
		"stalkers_dead": _stalkers_dead.keys(), "ambushes": _ambushes_done.keys(), "slammed": _slammed.keys(),
		"ambushes_owed": _ambush_live.map(func(a: Dictionary) -> String: return str((a["spec"] as Dictionary)["id"])),
		"elapsed": elapsed, "takedowns": takedowns, "woken": woken, "evidence": evidence, "damage_taken": damage_taken(),
	})


## The device half of a restore: cabinets, circuits, shot-out lamps and finished holdouts, all without ceremony.
func _restore_devices(save: Dictionary) -> void:
	var w := _world()
	var saved_cases: Dictionary = save.get("cases", {})
	for cid in saved_cases:
		var glass := w.cases.get(str(cid)) as CampaignGlassCase
		if glass == null:
			continue
		var how := str(saved_cases[cid])
		case_state[str(cid)] = how
		if how == "key":
			glass.open_quietly(true)
		else:
			glass.set_broken_quietly()
		var it := w.items.get(str(cid)) as CampaignInteractable
		if it == null:
			continue
		it.set_spent(true)
		for inner in it.spec.get("reveals", []):
			if w.items.has(str(inner)):
				(w.items[str(inner)] as CampaignInteractable).set_locked(false)
	for circuit in save.get("power", []):
		power_circuit(str(circuit), true)
	for fid in save.get("broken", []):
		var f := w.fixtures.get(str(fid)) as CampaignFixture
		if f == null:
			continue
		f.set_broken_quietly()
		broken_fixtures[str(fid)] = true
		_check_zone_dark(f.zone_id, false)
	for hid in save.get("holdouts", []):
		holdouts_done[str(hid)] = true


# ---- finale ----------------------------------------------------------------------------------------------------------

func _start_finale() -> void:
	finishing = true
	cranking = false
	_finish_t = 0.0
	_finish_step = 0
	_open_t = -1.0
	_pending.clear()
	_shriek.clear()
	_ambush_live.clear()
	_ambush_watch.clear()
	_end_sputter()
	_stop_holdout()
	_end_crawl()
	_offer_takedown(null)
	var p := gm.player
	p.input_enabled = false
	p.velocity = Vector3.ZERO
	p.damage_invuln = 120.0
	if voice:
		voice.stop_all()
	if overlay:
		overlay.show_objective("")


func _tick_finale(delta: float) -> void:
	_finish_t += delta
	var spec := chapter().finale_spec()
	var w := _world()
	var door := w.doors.get(str(spec.get("door", ""))) as CampaignDoor
	gm.player.input_enabled = false
	if _finish_step == 0 and _finish_t >= 0.2:
		_finish_step = 1
		if door:
			door.close(1.1)
			_sound("door", door.global_position + Vector3(0.0, 1.4, 0.0), 2.0)
	elif _finish_step == 1 and _finish_t >= 1.35:
		_finish_step = 2
		if door:
			_sound("slam", door.global_position + Vector3(0.0, 1.2, 0.0), 4.0)
		gm.player.trauma = minf(1.0, gm.player.trauma + 0.45)
		if overlay:
			overlay.fade_curtain(1.0, 1.1)
	elif _finish_step == 2 and _finish_t >= 2.8 and (overlay == null or overlay.curtain_alpha >= 0.999):
		_finish_step = 3
		_finish_t = 2.8
		# Behind black: the level is left behind, pending graphics changes land, the chapter is marked done
		gm.clear_zombies()
		_clear_bodies()
		gm.apply_transition_graphics()
		var c := chapter()
		# "carry" is what the next chapter is entered with, "entry" what a replay of this one starts from
		CampaignCheckpoint.write({"chapter": c.id(), "completed": true, "elapsed": elapsed, "kills": gm.kills,
				"takedowns": takedowns, "evidence": evidence, "carry": gm.player.export_campaign_loadout(), "entry": _entry_kit})
		say(str(spec.get("line", "")), true)
	elif _finish_step == 3 and _finish_t >= 6.4:
		_finish_step = 4
		_show_debrief()


func _show_debrief() -> void:
	var spec := chapter().finale_spec()
	gm.game_active = false
	gm.player.input_enabled = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	completed = true
	var logs := 0
	for it: Dictionary in chapter().items():
		if str(it["kind"]) == "lore":
			logs += 1
	var has_next := ChapterDef.has(chapter().next_chapter())
	if overlay:
		overlay.show_debrief(str(spec.get("card_title", "CHAPTER COMPLETE")), str(spec.get("card_sub", "")), [
			["TIME", _clock(elapsed)],
			["KILLS", str(gm.kills)],
			["HEADSHOTS", str(gm.headshots)],
			["SILENT KILLS", str(takedowns)],
			["DAMAGE TAKEN", str(int(damage_taken()))],
			["SLEEPERS WOKEN", str(woken)],
			["EVIDENCE", "%d / %d" % [evidence, logs]],
		], has_next, "" if has_next else chapter().text("debrief_end"))
	chapter_completed.emit()


func replay_chapter() -> void:
	if _switching:
		return
	CampaignCheckpoint.clear()
	_carry = _entry_kit.duplicate(true)
	if overlay:
		overlay.hide_debrief()
	gm.restart_game()


func return_to_title() -> void:
	if _switching:
		return
	if overlay:
		overlay.hide_debrief()
	gm.quit_to_title()


# ---- chapter change --------------------------------------------------------------------------------------------------

func switching() -> bool:
	return _switching


## CONTINUE on the debrief card: on to the next chapter with the kit in hand. False on the last one.
func next_chapter() -> bool:
	var to := chapter().next_chapter()
	if not ChapterDef.has(to):
		return false
	return load_chapter(to, gm.player.export_campaign_loadout())


## Leaves the built chapter behind: behind black all of it is freed, `to` is built, warmed and entered with `carry` (an
## export_campaign_loadout; {} for the chapter's own starting kit), from its first checkpoint. `chapter_changed`, then
## `chapter_ready`, fire when it is playable.
func load_chapter(to: String, carry: Dictionary = {}) -> bool:
	if _switching or not ChapterDef.has(to) or gm == null or gm.player == null or _world() == null or not is_inside_tree():
		return false
	_ensure_ui()
	_switching = true
	_change_chapter(to, carry.duplicate(true))
	return true


func _change_chapter(to: String, carry: Dictionary) -> void:
	var tree := get_tree()
	var p := gm.player
	_generation += 1
	loading = true
	finishing = false
	gm.game_active = false
	tree.paused = false
	p.input_enabled = false
	p.velocity = Vector3.ZERO
	p.set_physics_process(false)
	var def := ChapterDef.create(to)
	var card := def.transit_card()
	if overlay:
		overlay.reset()
		overlay.set_curtain(1.0)
		overlay.show_transit(str(card.get("title", "")), str(card.get("sub", "")))
	_clear_screen()
	await tree.process_frame
	await tree.process_frame
	_transit_progress(0.08, def.text("load_assets_detail"))
	_unload_chapter()
	await tree.process_frame
	_transit_progress(0.2, def.text("load_build"))
	await tree.process_frame
	await _build_chapter_world(to)
	await tree.process_frame
	_transit_progress(0.6, def.text("load_warm"))
	await run_warmup()
	_enter_chapter(carry)


func _clear_screen() -> void:
	var hud := gm.hud
	if hud != null:
		for panel: Variant in [hud.title_panel, hud.defeat_panel, hud.victory_panel, hud.settings_panel, hud.inventory_panel,
				hud.dev_panel, hud.feedback_panel]:
			if panel != null:
				(panel as Control).visible = false
	if gm.player.weapon_rig_holder:
		gm.player.weapon_rig_holder.visible = true
	# still inside the press that asked for the change, which is what a browser needs to capture the pointer
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _transit_progress(value: float, detail: String) -> void:
	if overlay:
		overlay.set_transit_progress(value, detail)


## Everything of the built chapter that outlives its world, or points into it.
func _unload_chapter() -> void:
	var old := _world()
	reset_chapter(true)
	loading = true
	gm.clear_zombies()
	if _covered_root != null and is_instance_valid(_covered_root):
		_covered_root.queue_free()
	_covered_root = null
	_ambient.clear() # the players are children of the world
	for child in get_children():
		if child is AudioStreamPlayer:
			child.queue_free()
	if voice:
		voice.release_streams()
	CampaignShroud.release()
	CampaignAudio.release()
	_calm_cache.clear()
	_scare_streams.clear()
	_scare_owner = null
	_stalker_specs = []
	_ambush_specs = []
	_chapter_fallback = null
	if gm.vfx:
		gm.vfx.clear_warmup_effects()
	gm.player.heal_full(true) # arrows, grenades, fire and rounds in flight
	ZombieAI.nav_enabled = false
	DestructibleProp.release_scene_state(old)
	for i in range(WorldBuilder._stair_flights.size() - 1, -1, -1):
		var flight: Variant = WorldBuilder._stair_flights[i]
		if not is_instance_valid(flight) or old.is_ancestor_of(flight):
			WorldBuilder._stair_flights.remove_at(i)


## Swaps the world node for one that builds `to`, with the player's graphics settings.
func _build_chapter_world(to: String) -> void:
	var tree := get_tree()
	var old := _world()
	var w := CampaignWorld.new()
	w.name = "World"
	w.chapter_id = to
	for key: String in WORLD_SETTINGS:
		w.set(key, old.get(key))
	var parent := old.get_parent()
	var index := old.get_index()
	# web only: materials are normalised after the static batching, as at boot, not node by node while it builds
	var canon := Callable(gm, "_on_canon_node_added")
	if tree.node_added.is_connected(canon):
		tree.node_added.disconnect(canon)
	parent.remove_child(old)
	old.queue_free()
	parent.add_child(w)
	parent.move_child(w, index)
	gm.world = w
	if OS.has_feature("web"):
		await w.build_world_web_async(null)
	else:
		w.build_world()
	WebMaterialCanon.release_scene_state()
	gm._enable_web_material_canon()
	gm._apply_viewport_perf()
	gm._apply_real_bodycam_mode()
	gm._apply_auto_knobs()


func _enter_chapter(carry: Dictionary) -> void:
	var p := gm.player
	var w := _world()
	p.heal_full(true)
	_carry = carry
	if bodies.is_empty():
		_spawn_chapter()
	_build_ambience()
	_start_fresh()
	gm.apply_transition_graphics()
	if w.nav_region != null:
		w.swap_navigation(w.nav_region.navigation_mesh)
	w.update_zone_culling(p.camera)
	p.set_physics_process(true)
	p.reset_physics_interpolation()
	if overlay:
		overlay.hide_transit()
	_objective_line = ""
	loading = false
	_switching = false
	gm.game_active = true
	p.input_enabled = true
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	chapter_changed.emit(w.chapter_id)
	chapter_ready.emit()


## A chapter change cannot be interrupted: keys and buttons wait until the player is handed back.
func _input(event: InputEvent) -> void:
	if _switching and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		get_viewport().set_input_as_handled()


static func _clock(seconds: float) -> String:
	var s := int(seconds)
	return "%d:%02d" % [s / 60, s % 60]


# ---- sound -----------------------------------------------------------------------------------------------------------

func _sound(kind: String, at: Vector3, db := 0.0) -> void:
	var w := _world()
	if w == null:
		return
	var a := AudioStreamPlayer3D.new()
	a.stream = _stream(kind)
	a.volume_db = db
	a.unit_size = 5.0
	a.max_distance = 40.0
	a.process_mode = Node.PROCESS_MODE_PAUSABLE
	w.add_child(a)
	a.global_position = at
	a.finished.connect(a.queue_free)
	a.play()


## The stream behind a sound name: its recording when it has one and the file is there, the synthesised one-shot of
## that kind, or the stand-in for a kind nothing knows yet. Never null, never an error.
func _stream(kind: String) -> AudioStream:
	if _scare_streams.has(kind):
		return _scare_streams[kind]
	var out: AudioStream = null
	var path := str(SCARE_SOUNDS.get(kind, ""))
	if path != "" and ResourceLoader.exists(path):
		out = load(path) as AudioStream
	if out == null:
		out = CampaignAudio.get_stream(kind)
		# CampaignAudio answers a name it does not know with a tenth of a second of silence
		if SCARE_FALLBACK.has(kind) and not CampaignAudio.kinds().has(kind) and (out == null or out.get_length() < 0.15):
			out = CampaignAudio.get_stream(str(SCARE_FALLBACK[kind]))
	_scare_streams[kind] = out
	return out


func _sound_2d(kind: String, db := 0.0) -> void:
	var a := AudioStreamPlayer.new()
	a.stream = _stream(kind)
	a.volume_db = db
	add_child(a)
	a.finished.connect(a.queue_free)
	a.play()


func _build_ambience() -> void:
	if not _ambient.is_empty() and is_instance_valid(_ambient[0]["player"]):
		return
	_ambient.clear()
	var w := _world()
	var idx := 0
	for spec: Dictionary in chapter().ambience():
		var a := AudioStreamPlayer3D.new()
		a.name = "Ambience"
		a.stream = _stream(str(spec["sound"]))
		a.volume_db = float(spec.get("db", -8.0))
		a.unit_size = 4.0
		a.max_distance = 24.0
		a.process_mode = Node.PROCESS_MODE_PAUSABLE
		w.add_child(a)
		a.global_position = spec["pos"]
		var every: Array = spec["every"]
		_ambient.append({"player": a, "t": randf_range(1.6, float(every[1])) + float(idx) * 1.1, "min": every[0], "max": every[1],
				"at": spec["pos"], "roam": float(spec.get("roam", 0.0))})
		idx += 1


# ---- loading-screen warmup -------------------------------------------------------------------------------------------

## Draws the chapter's bodies, sheets, weapons and combat effects once behind the loading screen so first contact never
## compiles a shader. Everything is staged relative to the chapter's own start, a few things at a time: a draw that
## links dozens of programs holds the browser for seconds, so the bar is moved and painted between such draws.
func run_warmup() -> void:
	var tree := get_tree()
	var p := gm.player
	var w := _world()
	var c := chapter()
	_ensure_ui()
	await _warm_step(0.665, c.text("load_warm_rooms"))
	# The warm-up has to draw everything: what the eye cannot reach now it will reach later, shader and all
	w.doorway_culling = false
	w.set_all_zones_visible_for_bake(true)
	var start := c.player_start()
	_place_player(start)
	var yaw := float(start.get("yaw", 0.0))
	var base: Vector3 = start["pos"]
	base.y = 0.0
	var ahead := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var side := Vector3(cos(yaw), 0.0, -sin(yaw))
	# the stonework first: with no lamp at all, with the lamps only, then under the weapon light as well
	var lamps: Array[Node] = w.find_children("*", "OmniLight3D", true, false)
	var torch: Array[Node] = [p.flashlight, p.flashlight_spill]
	p.set_flashlight_silent(true)
	await _draw_without(torch + lamps)
	await _warm_step(0.672, c.text("load_warm_rooms"))
	await _draw_without(torch)
	await _warm_step(0.679, c.text("load_warm_rooms"))
	await tree.process_frame
	await tree.process_frame
	var variants: Array = []
	for spec: Dictionary in c.sleepers() + c.corpses():
		if not variants.has(int(spec["variant"])):
			variants.append(int(spec["variant"]))
	for h: Dictionary in c.holdouts():
		for ev: Dictionary in h.get("events", []):
			for sp: Dictionary in ev.get("spawn", []):
				if sp.has("variant") and not variants.has(int(sp["variant"])):
					variants.append(int(sp["variant"]))
	for extra_v: Variant in c.warmup_variants():
		if not variants.has(int(extra_v)):
			variants.append(int(extra_v))
	# whatever prowls or jumps out is drawn here too, never first in play
	for prowler: Dictionary in c.stalkers():
		if prowler.has("variant") and not variants.has(int(prowler["variant"])):
			variants.append(int(prowler["variant"]))
	for ambush: Dictionary in c.ambushes():
		for sp2: Dictionary in ambush.get("spawn", []):
			if not variants.has(int(sp2["variant"])):
				variants.append(int(sp2["variant"]))
	var warm: Array[CampaignZombie] = []
	for fid in w.fixtures:
		(w.fixtures[fid] as CampaignFixture).power_on(true) # lit tubes are drawn here, not first in play
	for i in variants.size():
		await _warm_step(minf(0.685 + 0.008 * i, 0.709), c.text("load_warm_bodies"))
		var z := _make_zombie(variants[i], base + ahead * 2.3 + side * (-0.75 + 0.75 * i), yaw)
		z.move_speed = 0.0
		z.deterministic_pose = true
		z.enter_dormant("STANDING")
		_calm_materials(z)
		warm.append(z)
		await tree.process_frame
		await tree.process_frame
	await _warm_step(0.71, c.text("load_warm_bodies"))
	# A covered sheet, one sliding off and a thrown heap, in every wash
	var sheets: Array[CampaignShroud] = [CampaignShroud.make("SEATED", 0), CampaignShroud.make("FLOOR", 1),
			CampaignShroud.make("SEATED", 2)]
	var bagged := false
	for spec2: Dictionary in c.sleepers() + c.corpses():
		bagged = bagged or str(spec2.get("shroud_style", "")) == CampaignShroud.BAG
	if bagged:
		sheets.append(CampaignShroud.make("FLOOR", 3, CampaignShroud.BAG))
	for k in sheets.size():
		w.add_child(sheets[k])
		sheets[k].global_position = base + ahead * 1.7 + side * (-0.8 + 0.8 * mini(k, 2))
	var shards: Node3D = null
	if not w.fixtures.is_empty() or not w.cases.is_empty():
		shards = DestructibleProp.warm_glass_fx(w, p.camera.global_position - p.camera.global_transform.basis.z * 1.5)
	sheets[1].slide_off()
	sheets[2].set_covered(false)
	await tree.process_frame
	await _warm_step(0.715, c.text("load_warm_gore"))
	# the guns the chapter hands out, then the blade and the sidearm
	var guns: Array = c.warmup_weapons().duplicate()
	for it: Dictionary in c.items():
		if str(it["kind"]) == "pickup_firearm":
			guns.append(weapon_index(it.get("weapon", -1)))
	var drawn: Array = [3, 0]
	for g: Variant in guns:
		var gi := weapon_index(g)
		if gi > 0 and not drawn.has(gi):
			drawn.push_front(gi)
	for w_idx: int in drawn:
		p._equip_weapon(w_idx, true)
		await tree.process_frame
	await _warm_step(0.72, c.text("load_warm_gore"))
	p.muzzle_light.visible = true
	p.muzzle_light.light_energy = 1.2
	p.muzzle_flash_rig.visible = true
	if gm.vfx:
		gm.vfx.run_pipeline_warmup(p.camera.global_position, -p.camera.global_transform.basis.z)
	await tree.process_frame
	# On web the room-by-room pass that follows is the long part, so it owns the last quarter of the bar
	await _warm_step(0.73 if OS.has_feature("web") else 0.86, c.text("load_warm_gore"))
	if is_instance_valid(warm[0]):
		warm[0].apply_shot([{"zone": "HEAD", "pos": warm[0].face_focus_position(), "dir": ahead, "dmg": 400.0, "dist": 3.0}], 0)
	await tree.process_frame
	await tree.process_frame
	p.muzzle_light.light_energy = 0.0
	p.muzzle_light.visible = w._is_compat_renderer()
	p.muzzle_flash_rig.visible = false
	for sheet in sheets:
		sheet.queue_free()
	if shards != null:
		shards.queue_free()
	for fid2 in w.fixtures:
		(w.fixtures[fid2] as CampaignFixture).reset_prop()
	gm.clear_zombies()
	if gm.vfx:
		gm.vfx.clear_warmup_effects()
	if OS.has_feature("web"):
		await _warm_rooms()
	CampaignAudio.preregister()
	if OS.has_feature("web"):
		# the recorded scare sounds are samples too: registered behind the loading screen, not on the first scare
		for kind: String in SCARE_SOUNDS:
			var recorded := _stream(kind)
			if recorded != null:
				AudioServer.register_stream_as_sample(recorded)
	if voice:
		voice.preregister(VoiceManifest.ids_of(c.number()))
	p.set_flashlight_silent(false)
	p._equip_weapon(0)
	gm.kills = 0
	gm.headshots = 0
	gm.points = 0
	_place_player(start)
	w.set_all_zones_visible_for_bake(false)
	w.doorway_culling = true
	w.update_zone_culling(p.camera)
	await tree.process_frame


## Moves the bar and lets that frame reach the screen before whatever comes next holds the thread.
func _warm_step(progress: float, detail: String) -> void:
	_warm_status(progress, detail)
	await get_tree().process_frame


func _warm_status(progress: float, detail: String) -> void:
	if _switching:
		# a chapter change keeps its own card: the loading screen stays away
		_transit_progress(lerpf(0.6, 0.98, clampf((progress - 0.665) / 0.325, 0.0, 1.0)), detail)
		return
	if gm.hud:
		gm.hud.set_loading_status(chapter().text("load_warm"), progress, 4, detail)


## Web only. WebGL2 links a shader program the first time something is drawn with it, which stalls play for seconds. So
## the staged chapter is drawn once from the chapter's own warm-up views (doors open, every body in place, each melee
## weapon it hands out in view) and the combat effects are fired once in every room. The bar moves with every view.
func _warm_rooms() -> void:
	var tree := get_tree()
	var p := gm.player
	var c := chapter()
	var w := _world()
	_warm_status(WARM_ROOMS_FROM, c.text("load_warm_rooms"))
	_spawn_chapter()
	var doors: Dictionary = {}
	for did in w.doors:
		var door := w.doors[did] as CampaignDoor
		doors[did] = door.fraction
		door.set_fraction(1.0)
	var shown: Dictionary = {}
	for it: Dictionary in c.items():
		var node: Variant = p._melee_nodes.get(str(it.get("melee", "")))
		if node is Node3D:
			shown[node] = (node as Node3D).visible
			(node as Node3D).visible = true
	p._equip_weapon(3, true)
	await tree.process_frame
	await tree.process_frame
	for node2: Node3D in shown:
		node2.visible = shown[node2]
	p._equip_weapon(0, true)
	var fired_in: Dictionary = {}
	var views := c.warmup_views()
	var lamps: Array[Node] = w.find_children("*", "OmniLight3D", true, false)
	if p.flashlight_bounce:
		lamps.append(p.flashlight_bounce)
	var torch: Array[Node] = [p.flashlight, p.flashlight_spill]
	for i in views.size():
		var view: Dictionary = views[i]
		_warm_status(lerpf(WARM_ROOMS_FROM, 0.99, float(i) / float(views.size())), "%s  %d / %d" % [c.text("load_warm_rooms"), i + 1, views.size()])
		var before := _gl_links()
		var spot: Vector3 = view["pos"]
		_place_player({"pos": Vector3(spot.x, 0.02, spot.z), "yaw": view["yaw"], "pitch": view.get("pitch", -0.15)})
		if gm.vfx and not fired_in.has(w.room_at(spot)):
			fired_in[w.room_at(spot)] = true
			_warm_effects()
			await tree.process_frame
		await tree.process_frame
		await tree.process_frame
		# a program is also per set of lamps reaching a mesh: draw the view again without the weapon light, without the
		# lamps, then with neither
		var dark := await _draw_without(torch)
		var lampless := await _draw_without(lamps)
		var black := await _draw_without(torch + lamps)
		if before >= 0:
			print("CAMPAIGN_WARMUP view=%d room=%s links=%d no_torch=%d no_lamps=%d unlit=%d" % [i, w.room_at(spot),
					_gl_links() - before, dark, lampless, black])
	_warm_status(0.99, c.text("load_warm_rooms"))
	if gm.vfx:
		gm.vfx.clear_warmup_effects()
	for did2 in doors:
		(w.doors[did2] as CampaignDoor).set_fraction(float(doors[did2]))
	_clear_bodies()
	gm.clear_zombies()


## Draws two frames with these lights out and puts them back; returns how many programs that linked.
func _draw_without(lights: Array[Node]) -> int:
	var tree := get_tree()
	var before := _gl_links()
	var out: Array[Light3D] = []
	for n in lights:
		var light := n as Light3D
		if light != null and light.visible:
			light.visible = false
			out.append(light)
	await tree.process_frame
	await tree.process_frame
	for light2 in out:
		light2.visible = true
	return _gl_links() - before


## Shader programs linked so far, when a test page counts them (window.__glLinks); -1 otherwise.
func _gl_links() -> int:
	if not OS.has_feature("web"):
		return -1
	return int(JavaScriptBridge.eval("typeof window.__glLinks === 'number' ? window.__glLinks : -1", true))


## Particles, impacts and blood in front of the camera, without their sound.
func _warm_effects() -> void:
	var cam := gm.player.camera
	gm.vfx.run_pipeline_warmup(cam.global_position, -cam.global_transform.basis.z)
	for player: AudioStreamPlayer3D in gm.vfx._audio_pool:
		player.stop()
