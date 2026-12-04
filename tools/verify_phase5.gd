extends SceneTree
## Phase 5 regression: combat depth and traversal.
##   - every zombie variant reaches and hurts a stationary player, and every attack state / special is exercised
##   - every melee weapon's light combo, charged heavy and shove connect
##   - riot visor armour, perk dispensaries and the objective tracker behave
##   - the navigation mesh links every spawn to every zone, and the sealed stair flights stay unreachable
##   - the starting staircase can be walked up and down without getting stuck or going airborne
##   - shootable lamps kill their light, crates shatter, swinging fixtures react, corpses crumple onto the floor, and the
##     Warden Juggernaut + 60 s extraction finale only ends in victory once the countdown is out and the Warden is dead
##   - authored grenade throw, RMB guard rules, Spitter telegraph, Butcher, Siege Brute, forest building reachability,
##     reflection-probe atlas budget and the Report Feedback backend (clips, screenshot, metadata, ticket flow)
##   - grenade SFX, frag rest + 9.5 m blast, Molotov 5.4 m spread, Shock Grenade 7.2 m field + 3.2 m chain, every
##     variant's electrocution behaviour, the electrocution death finisher and restart cleanup
##   - Deadline Mall (gate, 14 spawns on the navmesh, charge-smashed props, Explosive Crossbow armory), the rip-saw trap
##     cycle, tailored workbench paths, sticky explosive broadheads, helmets / riot shields / leg-shot balance,
##     Hellhound, Ravager, late-wave scaling and a 32-zombie (22 on Compatibility) swarm stress tick
## Run on both renderers:  godot --path . --rendering-method <forward_plus|gl_compatibility> --script tools/verify_phase5.gd

var gm: GameManager
var p: PlayerBodycam
var seen_states := {}
var seen_special := {}

func _initialize() -> void:
	call_deferred("_run")

func _wait(n: int) -> void:
	for _i in range(n):
		await process_frame

func _phys(n: int) -> void:
	for _i in range(n):
		await physics_frame
		for z in gm.zombies_root.get_children():
			if z is ZombieAI:
				seen_states[ZombieAI.State.keys()[z.state]] = true
				if z._special != "":
					seen_special[z._special] = true

func _regroup(zs: Array[ZombieAI]) -> void:
	_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
	for k in range(zs.size()):
		var z := zs[k]
		if is_instance_valid(z) and not z.dead:
			z.global_position = Vector3(-0.7 + k * 0.7, 0.05, 2.5)
			z.velocity = Vector3.ZERO
			z._knockback_vel = Vector3.ZERO
			z.health = 9999.0


func _place_player(pos: Vector3, yaw: float) -> void:
	p.global_position = pos
	p.velocity = Vector3.ZERO
	p.yaw = yaw
	p.pitch = 0.0
	p.rotation.y = yaw
	p.health = p.max_health
	p.dead = false

func _run() -> void:
	GameManager.boot_mode = "horde"
	gm = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	gm.deterministic_mode = true
	root.add_child(gm)
	current_scene = gm
	await _wait(10)
	p = gm.player
	gm.deterministic_mode = false
	gm.start_game()
	gm.zombies_to_spawn = 0
	gm.wave_intermission_dur = 99999.0
	await _wait(4)
	p.god_mode = false
	var fails: Array[String] = []

	# --- 1. every variant alone against a stationary player for 9 s ---
	for v in ZombieAI.Variant.values():
		gm.clear_zombies()
		await _phys(2)
		_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
		p.grab_immunity = 0.0
		var z := gm.spawn_zombie_at(Vector3(0.5, 0.05, -7.0), v, 0.0, false)
		var hp0 := p.health
		var min_hp := hp0
		var max_dist := 0.0
		for _k in range(9):
			await _phys(60)
			min_hp = minf(min_hp, p.health)
			if is_instance_valid(z):
				max_dist = maxf(max_dist, z.global_position.distance_to(p.global_position))
			p.health = maxf(p.health, 60.0)
			if p.grabbed_by != null:
				for _s in range(5):
					p.struggle_against_grab()
		var alive := is_instance_valid(z) and not z.dead
		print("VARIANT ", ZombieAI.Variant.keys()[v], " kit_parts=", (z._kit_parts.size() if is_instance_valid(z) else -1), " player_min_hp=", snappedf(min_hp, 0.1), " alive=", alive, " end_dist=", snappedf(z.global_position.distance_to(p.global_position), 0.1) if is_instance_valid(z) else -1.0)
		if min_hp >= hp0 and v != ZombieAI.Variant.SCREAMER:
			fails.append("%s never damaged the player" % ZombieAI.Variant.keys()[v])
	# dedicated runner leap check from inside its trigger band
	gm.clear_zombies()
	await _phys(2)
	_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
	var rz := gm.spawn_zombie_at(Vector3(0.0, 0.05, -1.0), ZombieAI.Variant.RUNNER, 0.0, false)
	rz._special_cd = 0.0
	await _phys(150)
	# dedicated bruiser slam check: in reach, charge on cooldown, slam ready
	gm.clear_zombies()
	await _phys(2)
	_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
	var bz := gm.spawn_zombie_at(Vector3(0.0, 0.05, 2.2), ZombieAI.Variant.BRUISER, 0.0, false)
	bz._special_cd = 999.0
	for _k in range(20):
		bz._slam_cd = 0.0
		p.health = p.max_health
		await _phys(30)
		if seen_special.has("slam"):
			break
	print("STATES_SEEN ", seen_states.keys())
	print("SPECIALS_SEEN ", seen_special.keys())
	for need in ["WINDUP", "STRIKE", "RECOVER", "SPECIAL", "CHARGE", "LEAP", "GRAB"]:
		if not seen_states.has(need):
			fails.append("state never entered: " + need)
	for need in ["spit", "scream", "slam", "charge", "leap"]:
		if not seen_special.has(need):
			fails.append("special never used: " + need)

	# --- 2. every melee weapon: light combo, charged heavy, shove ---
	p.god_mode = true
	for mid in ["knife", "fire_axe", "machete", "bat", "bat_spiked", "crowbar"]:
		gm.clear_zombies()
		await _phys(2)
		_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
		p.acquire_melee_weapon(mid)
		p.equip_melee_slot()
		var zs: Array[ZombieAI] = []
		for k in range(3):
			var z := gm.spawn_zombie_at(Vector3(-0.7 + k * 0.7, 0.05, 2.5), ZombieAI.Variant.ASYLUM_PATIENT, 0.0, false)
			z.move_speed = 0.0
			z.attack_cd = 999.0
			z.max_health = 9999.0
			z.health = 9999.0
			zs.append(z)
		await _phys(4)
		var hits_light := 0
		for _sw in range(3):
			_regroup(zs)
			await _phys(2)
			p.trigger_melee(false)
			await _phys(int(p._melee_dur * 60.0) + 14)
			hits_light += p._melee_swing_hits.size()
		# Fresh standing targets for the heavy as well
		gm.clear_zombies()
		await _phys(3)
		_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
		zs.clear()
		for k in range(3):
			var zh := gm.spawn_zombie_at(Vector3(-0.7 + k * 0.7, 0.05, 2.5), ZombieAI.Variant.ASYLUM_PATIENT, 0.0, false)
			zh.move_speed = 0.0
			zh.attack_cd = 999.0
			zh.max_health = 9999.0
			zh.health = 9999.0
			zs.append(zh)
		await _phys(8)
		var hp_before := 0.0
		for z in zs:
			hp_before += z.health
		p._melee_charge = 1.0
		p.trigger_melee(true)
		var move := p._melee_move
		await _phys(int(p._melee_dur * 60.0) + 16)
		var hits_heavy := p._melee_swing_hits.size()
		var hp_after := 0.0
		var downed := 0
		var crawlers := 0
		for z in zs:
			if is_instance_valid(z):
				hp_after += z.health
				if z.state == ZombieAI.State.KNOCKDOWN:
					downed += 1
				if z.is_crawler:
					crawlers += 1
		# Fresh standing targets for the shove: the heavy may have left the first group flat, legless or dead
		gm.clear_zombies()
		await _phys(3)
		_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
		for k in range(3):
			var zf := gm.spawn_zombie_at(Vector3(-0.7 + k * 0.7, 0.05, 2.5), ZombieAI.Variant.ASYLUM_PATIENT, 0.0, false)
			zf.move_speed = 0.0
			zf.attack_cd = 999.0
		await _phys(8)
		p._shove_cd = 0.0
		p.trigger_shove()
		await _phys(24)
		var shoved := p._melee_swing_hits.size()
		print("MELEE ", mid, " light_hits(3 swings)=", hits_light, " heavy_move=", move, " heavy_hits=", hits_heavy, " heavy_dmg=", snappedf(hp_before - hp_after, 1.0), " knockdowns=", downed, " crawlers=", crawlers, " shove_hits=", shoved)
		if hits_light < 3:
			fails.append("%s light combo connected only %d times" % [mid, hits_light])
		if hits_heavy < 1:
			fails.append("%s heavy missed" % mid)
		if shoved < 1:
			fails.append("%s shove missed" % mid)

	# --- 3. bruiser armour: visor soaks headshots then breaks ---
	gm.clear_zombies()
	await _phys(2)
	var br := gm.spawn_zombie_at(Vector3(0.0, 0.05, -2.0), ZombieAI.Variant.BRUISER, 0.0, false)
	br.move_speed = 0.0
	await _phys(3)
	var h0 := br.health
	var res1 := br.apply_shot([{"zone": "HEAD", "pos": br.face_focus_position(), "dir": Vector3.FORWARD, "dmg": 38.0, "dist": 5.0}], 0)
	print("BRUISER helmet_hp0=", 150.0, " after_one_headshot hp_loss=", snappedf(h0 - br.health, 0.1), " headshot_flag=", res1["headshot"], " armor_block=", res1.get("armor_block"), " helmet_left=", br._helmet_hp)
	if br._kit_parts.size() > 0 and bool(res1["headshot"]):
		fails.append("bruiser visor did not block the first headshot")

	# --- 4. economy and progression plumbing ---
	gm.points = 12000
	gm.on_generator_activated()
	var perk_ok := 0
	var perk_ids := {}
	for inter: InteractableObject in gm.world.interactables:
		if inter.kind == InteractableObject.Kind.PERK:
			var detail := inter.get_prompt_detail(p)
			var prompt := inter.get_prompt(gm.points, p)
			var msg := inter.interact(gm, p)
			if inter.activated:
				perk_ok += 1
			perk_ids[inter.perk_id] = true
			print("PERK ", inter.perk_id, " prompt=", prompt, " -> ", msg)
			if detail == "" or detail != PlayerBodycam.get_perk_info(inter.perk_id):
				fails.append("perk %s detail line does not come from PlayerBodycam.get_perk_info" % inter.perk_id)
			if not (PlayerBodycam.get_perk_label(inter.perk_id) in prompt or (inter.perk_label != "" and inter.perk_label in prompt)):
				fails.append("perk %s prompt has no label: %s" % [inter.perk_id, prompt])
	print("PERKS tags=", p.get_perk_tags(), " max_hp=", p.max_health, " points_left=", gm.points)
	if perk_ok != 6:
		fails.append("expected 6 perks purchasable, got %d" % perk_ok)
	for need_perk in ["vitality", "quickhands", "adrenal", "deadshot", "staminup", "blastshield"]:
		if not perk_ids.has(need_perk) or not p.has_perk(need_perk):
			fails.append("perk %s missing or not granted" % need_perk)
		if PlayerBodycam.get_perk_info(need_perk) == "":
			fails.append("perk %s has no description" % need_perk)
	if p.get_perk_tags().size() != 6:
		fails.append("expected 6 perk HUD tags, got %s" % str(p.get_perk_tags()))
	print("OBJECTIVE ", gm.get_objective())

	# --- 5. navigation: every spawn reaches every zone; sealed flights are not reachable ---
	gm.clear_zombies()
	await _phys(4)
	var w: WorldBuilder = gm.world
	if not ZombieAI.nav_enabled:
		fails.append("navigation mesh not loaded")
	else:
		var map := ZombieAI.nav_map
		var spawns: Array[Vector3] = []
		spawns.append_array(w.spawn_points)
		for extra in [w.sawmill_spawn_points, w.boiler_spawn_points, w.morgue_spawn_points, w.biolab_spawn_points]:
			for sp: Vector3 in extra:
				if not spawns.has(sp):
					spawns.append(sp)
		var targets := {
			"lobby": Vector3(-1.2, 0.05, 3.6), "stair landing": Vector3(-8.6, 3.6, -2.0), "tunnel": Vector3(0.0, 0.05, -18.0),
			"courtyard": Vector3(0.0, 0.2, -40.0), "boiler wing": Vector3(18.0, 0.05, 3.0), "morgue": Vector3(-30.0, 1.3, -48.0),
			"sawmill yard": Vector3(0.0, 0.6, -85.0), "sawmill shed": Vector3(17.0, 0.6, -82.0),
			"bio-lab airlock": Vector3(-15.8, 0.05, -4.3), "bio-lab vault": Vector3(-27.0, 0.05, 1.2),
			"bio-lab transfer corridor": Vector3(-30.0, 1.45, -33.0),
		}
		# The 13 deep-forest spawns must be in the spawn set, and every forest building interior must be reachable
		if w.forest_spawn_points.size() != 13:
			fails.append("nav: expected 13 forest spawns, found %d" % w.forest_spawn_points.size())
		for fsp: Vector3 in w.forest_spawn_points:
			if not spawns.has(fsp):
				fails.append("nav: forest spawn %s missing from the spawn set" % str(fsp))
		for bname in ["Caretaker Farmhouse", "Ranger Outpost", "Logging Barn"]:
			var found := false
			for bzone: Dictionary in w.building_zones:
				if str(bzone["name"]) != bname:
					continue
				found = true
				var ins: AABB = bzone["inside"]
				var ctr := ins.get_center()
				var want := Vector3(ctr.x, ins.position.y + 0.3, ctr.z)
				var snap := NavigationServer3D.map_get_closest_point(map, want)
				print("NAV building ", bname, " interior=", want.snapped(Vector3.ONE * 0.01), " navmesh_point=", snap.snapped(Vector3.ONE * 0.01))
				if Vector2(snap.x - want.x, snap.z - want.z).length() > 1.2 or absf(snap.y - want.y) > 0.8:
					fails.append("nav: no navmesh on the %s floor" % bname)
				targets[bname.to_lower()] = snap
			if not found:
				fails.append("nav: building zone %s not registered" % bname)
		for tn in targets.keys():
			var tp: Vector3 = targets[tn]
			var unreachable := 0
			for sp in spawns:
				var path := NavigationServer3D.map_get_path(map, sp, tp, true)
				var ok := path.size() >= 2
				if ok:
					var last := path[path.size() - 1]
					ok = Vector2(last.x - tp.x, last.z - tp.z).length() < 2.2 and absf(last.y - tp.y) < 1.6 and Vector2(path[0].x - sp.x, path[0].z - sp.z).length() < 2.0
				if not ok:
					unreachable += 1
			print("NAV ", tn, " unreachable_spawns=", unreachable, "/", spawns.size())
			if unreachable > 0:
				fails.append("nav: %d spawns cannot reach %s" % [unreachable, tn])
		# Bio-Lab observation catwalk (y = 3.0): every map spawn reaches the vault floor above; the deck is checked from the
		# vault, the lobby, the morgue and every wing spawn (180 m forest queries exhaust the path-search polygon budget
		# on the floor directly beneath the deck, so they are covered by the vault leg instead)
		var deck := Vector3(-37.1, 3.05, -10.0)
		var deck_from: Array[Vector3] = [Vector3(-27.0, 0.05, 1.2), Vector3(-1.2, 0.05, 3.6), Vector3(-30.0, 1.3, -48.0)]
		deck_from.append_array(w.biolab_spawn_points)
		var deck_bad := 0
		for ds: Vector3 in deck_from:
			var dpath := NavigationServer3D.map_get_path(map, ds, deck, true)
			var dl := dpath[dpath.size() - 1] if dpath.size() > 0 else Vector3.INF
			if dpath.size() < 2 or Vector2(dl.x - deck.x, dl.z - deck.z).length() > 2.2 or absf(dl.y - deck.y) > 1.6:
				deck_bad += 1
		print("NAV bio-lab observation deck unreachable_from=", deck_bad, "/", deck_from.size())
		if deck_bad > 0:
			fails.append("nav: bio-lab observation deck unreachable from %d starts" % deck_bad)
		for dead_end: Vector3 in [Vector3(-5.24, 6.66, 2.2), Vector3(-4.3, 6.58, -2.6)]:
			var dp := NavigationServer3D.map_get_path(map, Vector3(-1.2, 0.05, 3.6), dead_end, true)
			if dp.size() >= 2 and dp[dp.size() - 1].distance_to(dead_end) < 1.5:
				fails.append("nav: sealed stair flight is reachable at %s" % str(dead_end))

	# --- 6. the starting staircase: up, down, and the sealed flights ---
	p.god_mode = true
	var up := await _walk_line(Vector3(-7.98, 0.0, 5.6), 0.0, 3.6)
	print("STAIR up end=", (up["end"] as Vector3).snapped(Vector3.ONE * 0.01), " air=", up["air"], " max_stall=", up["stall"])
	if absf((up["end"] as Vector3).y - 3.58) > 0.08 or int(up["air"]) > 2:
		fails.append("stairs: could not walk cleanly up the first flight")
	var down := await _walk_line(Vector3(-7.98, 3.58, -1.3), PI, 3.4)
	print("STAIR down end=", (down["end"] as Vector3).snapped(Vector3.ONE * 0.01), " air=", down["air"])
	if (down["end"] as Vector3).y > 0.06 or int(down["air"]) > 3:
		fails.append("stairs: descent left the ground (%d airborne frames)" % int(down["air"]))
	for blocked in [[Vector3(-5.27, 3.58, -2.5), PI, "south flight"], [Vector3(-8.9, 3.58, -2.6), -PI * 0.5, "return flight"]]:
		var bl := await _walk_line(blocked[0], float(blocked[1]), 3.0)
		print("STAIR sealed ", blocked[2], " end=", (bl["end"] as Vector3).snapped(Vector3.ONE * 0.01))
		if (bl["end"] as Vector3).y > 4.2:
			fails.append("stairs: the sealed %s can still be climbed" % str(blocked[2]))

	# --- 7. melee depth: stamina, guard / parry / counter, dropkick, head stomp, limb breaks, wall slam, throw ---
	await _melee_depth(fails)

	# --- 8. world life: shootable lamps / crates, swinging fixtures, ragdoll collapse, Warden boss + extraction ---
	await _world_life(fails)

	# --- 9. authored grenade throw, RMB guard / parry input, Spitter telegraph, Butcher, Siege Brute, renderer limits ---
	await _throw_and_guard(fails)
	await _heavy_variants(fails)
	_renderer_limits(fails)

	# --- 10. Report Feedback backend: screenshot, 10/20/30 s clips, metadata, ticket database ---
	await _feedback_backend(fails)

	# --- 11a. Wave 2 expansion: Deadline Mall, saw trap, tailored upgrades, explosive bolts, new enemies, swarm ---
	await _mall_and_traps(fails)
	await _tailored_upgrades(fails)
	await _new_enemies(fails)
	await _swarm_stress(fails)

	# --- 11. grenades & Shock Grenade: SFX, frag ballistics / blast, Molotov spread, shock reach + chain, per-variant
	#     electrocution, death finisher, restart cleanup (last: it restarts the run) ---
	await _grenades_and_shock(fails)

	for f in fails:
		print("PHASE5_FAIL: ", f)
	if fails.is_empty():
		print("PHASE5_VERIFY_PASS compat=", RenderingServer.get_current_rendering_method() == "gl_compatibility")
	quit(0 if fails.is_empty() else 1)


func _dummy(pos: Vector3, hp: float = 9999.0) -> ZombieAI:
	var z := gm.spawn_zombie_at(pos, ZombieAI.Variant.ASYLUM_PATIENT, 0.0, false)
	z.move_speed = 0.0
	z.attack_cd = 999.0
	z.max_health = hp
	z.health = hp
	return z


func _melee_depth(fails: Array[String]) -> void:
	var scores: Array[String] = []
	var on_score := func(kind: String, _amt: int) -> void: scores.append(kind)
	p.score_event.connect(on_score)
	p.god_mode = false
	p.grab_immunity = 99.0
	gm.clear_zombies()
	await _phys(3)
	_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
	p.acquire_melee_weapon("fire_axe")
	p.equip_melee_slot()
	await _phys(10)

	# Stamina: a light swing costs 11-20, regen refills after the pause, a winded swing still connects (slower, weaker)
	var za := _dummy(Vector3(0.0, 0.05, 2.6))
	p.pitch = -0.15
	await _phys(8)
	p.stamina = 100.0
	p._melee_combo_reset = 0.0
	p.trigger_melee(false)
	var light_cost := 100.0 - p.stamina
	var full_dur := p._melee_dur
	await _phys(int(p._melee_dur * 60.0) + 14)
	p.stamina = 40.0
	p._stamina_regen_delay = 0.0
	await _phys(60)
	var regen := p.stamina - 40.0
	p.stamina = 3.0
	p._melee_combo_reset = 0.0
	gm.clear_zombies()
	await _phys(3)
	_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
	p.pitch = -0.15
	za = _dummy(Vector3(0.0, 0.05, 2.6))
	await _phys(8)
	p.stamina = 3.0
	p.trigger_melee(false)
	var winded := p._melee_winded
	var winded_dur := p._melee_dur
	await _phys(int(p._melee_dur * 60.0) + 14)
	var winded_hits := p._melee_swing_hits.size()
	p.pitch = 0.0
	print("MELEE_DEPTH stamina light_cost=", snappedf(light_cost, 0.1), " regen_1s=", snappedf(regen, 0.1), " winded=", winded, " winded_dur=", snappedf(winded_dur, 0.01), " full_dur=", snappedf(full_dur, 0.01), " winded_hits=", winded_hits)
	# 11-20 by weapon weight, 20% cheaper with the adrenal perk and 30% cheaper with Stamin-Up (both bought in section 4)
	var cost_k := (0.8 if p.has_perk("adrenal") else 1.0) * (0.7 if p.has_perk("staminup") else 1.0)
	if light_cost < 11.0 * cost_k - 0.01 or light_cost > 20.0 * cost_k + 0.01:
		fails.append("melee depth: light swing stamina cost %.1f outside 11-20" % light_cost)
	if regen < 20.0:
		fails.append("melee depth: stamina regen too slow (%.1f in 1 s)" % regen)
	if not winded or winded_dur <= full_dur or winded_hits < 1:
		fails.append("melee depth: winded swing did not run slower and still connect")

	# Guard: a late block soaks most of the blow; a block inside the window is a perfect parry that opens a counter
	gm.clear_zombies()
	await _phys(3)
	_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
	var zb := _dummy(Vector3(0.0, 0.05, 2.6), 400.0)
	await _phys(8)
	p.stamina = 100.0
	p.damage_invuln = 0.0
	p.health = p.max_health
	p.start_melee_block()
	p._melee_block_elapsed = 0.6
	p.incoming_attacker = zb
	p.take_damage(20.0, zb.global_position + Vector3(0.0, 1.35, 0.0))
	var block_loss := p.max_health - p.health
	var block_cost := 100.0 - p.stamina
	p.stop_melee_block()
	await _phys(30)
	p.damage_invuln = 0.0
	p.health = p.max_health
	p.stamina = 40.0
	p._stamina_regen_delay = 99.0
	p.start_melee_block()
	p.incoming_attacker = zb
	p.take_damage(20.0, zb.global_position + Vector3(0.0, 1.35, 0.0))
	var parry_loss := p.max_health - p.health
	var vuln := zb.parry_vulnerable
	var stunned := zb.state == ZombieAI.State.STAGGER
	var window := p._melee_counter_window
	var st_parry := p.stamina
	p.stop_melee_block()
	await _phys(6)
	var counter_ok := p.trigger_melee_counter()
	await _phys(int(p._melee_dur * 60.0) + 20)
	var st_counter := p.stamina
	print("MELEE_DEPTH guard block_loss=", snappedf(block_loss, 0.1), "/20 block_stamina=", snappedf(block_cost, 0.1), " parry_loss=", parry_loss, " parry_vulnerable=", snappedf(vuln, 0.01), " stunned=", stunned, " counter_window=", snappedf(window, 0.01), " stamina 40->", snappedf(st_parry, 0.1), "->", snappedf(st_counter, 0.1), " counter=", counter_ok, " counter_kill=", zb.dead, " head_off=", zb.dismembered.has("HEAD"))
	if block_loss >= 8.0 or block_loss <= 0.0:
		fails.append("melee depth: block let through %.1f of 20 damage (want 0 < x < 8)" % block_loss)
	if block_cost < 22.0 * cost_k - 0.1:
		fails.append("melee depth: blocking did not drain stamina")
	if parry_loss > 0.0 or vuln <= 0.0 or not stunned or window <= 0.0:
		fails.append("melee depth: perfect parry failed (loss %.1f, vulnerable %.2f)" % [parry_loss, vuln])
	if not counter_ok or not zb.dead:
		fails.append("melee depth: counter-attack did not kill the parried zombie")
	if st_parry < 54.0 or st_counter < 82.0:
		fails.append("melee depth: parry/counter stamina refund missing (%.1f / %.1f)" % [st_parry, st_counter])
	p._stamina_regen_delay = 0.0

	# Flying dropkick: airborne V flattens every standing zombie in the cone
	gm.clear_zombies()
	await _phys(3)
	_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
	var dks: Array[ZombieAI] = [_dummy(Vector3(-0.6, 0.05, 2.3)), _dummy(Vector3(0.0, 0.05, 2.1)), _dummy(Vector3(0.6, 0.05, 2.3))]
	await _phys(10)
	p.global_position = Vector3(0.0, 1.25, 4.0)
	p.velocity = Vector3.ZERO
	await _phys(2)
	var airborne := not p.is_on_floor()
	p._shove_cd = 0.0
	p.trigger_shove()
	var dk_kind := p._melee_kick_kind
	await _phys(4)
	var dk_down := 0
	for z in dks:
		if is_instance_valid(z) and z.state == ZombieAI.State.KNOCKDOWN:
			dk_down += 1
	print("MELEE_DEPTH dropkick airborne=", airborne, " kind=", dk_kind, " knockdowns=", dk_down, "/3")
	if dk_kind != "dropkick" or dk_down < 3:
		fails.append("melee depth: dropkick knocked down %d/3 (kind %s)" % [dk_down, dk_kind])

	# Head stomp: V over a downed zombie obliterates the head
	gm.clear_zombies()
	await _phys(3)
	p._ext_vel = Vector3.ZERO
	_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
	await _phys(20)
	_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
	var zs := _dummy(Vector3(0.0, 0.05, 2.7), 300.0)
	await _phys(8)
	zs.enter_knockdown(Vector3(0.0, 0.0, -1.0))
	await _phys(12)
	p._shove_cd = 0.0
	p.trigger_shove()
	var st_kind := p._melee_kick_kind
	await _phys(3)
	print("MELEE_DEPTH stomp kind=", st_kind, " killed=", zs.dead, " head_off=", zs.dismembered.has("HEAD"))
	if st_kind != "stomp" or not zs.dead or not zs.dismembered.has("HEAD"):
		fails.append("melee depth: head stomp did not kill and remove the head")

	# Blunt limb consequences: kneecap (knockdown, then crawler) and arm break
	gm.clear_zombies()
	await _phys(3)
	_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
	p.acquire_melee_weapon("bat")
	p.equip_melee_slot()
	await _phys(6)
	var bat: Dictionary = PlayerBodycam.MELEE_CATALOG["bat"]
	var zk := _dummy(Vector3(-0.6, 0.05, 2.6), 400.0)
	var zarm := _dummy(Vector3(0.9, 0.05, 2.6), 400.0)
	await _phys(8)
	p._melee_is_heavy = false
	p._melee_power = 1.0
	p._melee_is_finisher = false
	p._melee_kick_kind = ""
	p._melee_move = "slash_rl"
	p._apply_melee_to_zombie(zk, {"zone": "LEG_L", "pos": zk.global_position + Vector3(0.1, 0.45, 0.0), "dist": 1.6}, Vector3(0.0, 0.0, -1.0), bat, false)
	var knee_down := zk.state == ZombieAI.State.KNOCKDOWN
	p._apply_melee_to_zombie(zk, {"zone": "LEG_L", "pos": zk.global_position + Vector3(0.1, 0.3, 0.0), "dist": 1.6}, Vector3(0.0, 0.0, -1.0), bat, false)
	var knee_crawl := zk.is_crawler
	p._apply_melee_to_zombie(zarm, {"zone": "ARM_R", "pos": zarm.global_position + Vector3(0.25, 1.35, 0.0), "dist": 1.8}, Vector3(1.0, 0.0, -0.4).normalized(), bat, false)
	var arm_t := zarm.disabled_arm_timer
	print("MELEE_DEPTH limbs knee_knockdown=", knee_down, " knee_crawler=", knee_crawl, " arm_disabled_s=", snappedf(arm_t, 0.1), " kneecap_event=", scores.has("KNEECAP BREAK"), " arm_event=", scores.has("ARM BREAK"))
	if not knee_down or not knee_crawl or not scores.has("KNEECAP BREAK"):
		fails.append("melee depth: blunt leg hit did not break the knee (knockdown then crawler)")
	if arm_t < 4.0 or not scores.has("ARM BREAK"):
		fails.append("melee depth: blunt arm hit did not break the arm")

	# Wall slam: a boot kick drives a zombie into a wall
	gm.clear_zombies()
	await _phys(3)
	var wall := StaticBody3D.new()
	var wcs := CollisionShape3D.new()
	var wbox := BoxShape3D.new()
	wbox.size = Vector3(5.0, 3.0, 0.4)
	wcs.shape = wbox
	wall.add_child(wcs)
	gm.world.add_child(wall)
	wall.global_position = Vector3(0.0, 1.5, -1.6)
	_place_player(Vector3(0.0, 0.05, 0.55), 0.0)
	await _phys(6)
	var zw := _dummy(Vector3(0.0, 0.05, -0.9), 400.0)
	await _phys(8)
	var hp_w := zw.health
	scores.clear()
	p._shove_cd = 0.0
	p.trigger_shove()
	var slammed := false
	for _f in range(40):
		await _phys(1)
		if scores.has("WALL SLAM"):
			slammed = true
			break
	await _phys(2)
	print("MELEE_DEPTH wall_slam=", slammed, " dmg=", snappedf(hp_w - zw.health, 0.1), " knockdown=", zw.state == ZombieAI.State.KNOCKDOWN)
	if not slammed or hp_w - zw.health < 35.0:
		fails.append("melee depth: kick into a wall did not wall-slam (dmg %.1f)" % (hp_w - zw.health))
	wall.queue_free()

	# Throw: the axe impales a zombie on a bone attachment, is yanked back out, and is never lost
	gm.clear_zombies()
	await _phys(3)
	_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
	p.acquire_melee_weapon("fire_axe")
	p.equip_melee_slot()
	await _phys(10)
	var zt := _dummy(Vector3(0.0, 0.05, 0.6))
	await _phys(8)
	p.pitch = -0.16
	p.head.rotation.x = -0.16
	p.stamina = 100.0
	var hp_t := zt.health
	var threw := p.trigger_melee_throw()
	var backup := p.equipped_melee_id
	await _phys(40)
	var stuck := str(p._thrown.get("state", "")) == "stuck_zombie"
	var att = p._thrown.get("attach")
	var attach_ok: bool = att is BoneAttachment3D and is_instance_valid(att) and (att as Node).get_parent() == zt.skeleton
	var dmg_t := hp_t - zt.health
	p.global_position = zt.global_position + Vector3(0.0, 0.0, 2.1)
	await _phys(2)
	var hp_y := zt.health
	var retrieved := p.try_retrieve_thrown(false)
	var yank := hp_y - zt.health
	print("MELEE_DEPTH throw threw=", threw, " backup=", backup, " stuck_in_zombie=", stuck, " bone_attach=", attach_ok, " dmg=", snappedf(dmg_t, 0.1), " retrieved=", retrieved, " yank_dmg=", snappedf(yank, 0.1), " equipped=", p.equipped_melee_id)
	if not threw or not stuck or not attach_ok:
		fails.append("melee depth: thrown axe did not impale on a bone attachment")
	if dmg_t < 150.0:
		fails.append("melee depth: thrown axe dealt only %.1f damage" % dmg_t)
	if not retrieved or not p._thrown.is_empty() or p.equipped_melee_id != "fire_axe" or yank < 15.0:
		fails.append("melee depth: retrieval failed (equipped %s, yank %.1f)" % [p.equipped_melee_id, yank])
	# Impale kill, then the corpse is cleaned up while the axe is still in it: it must come back to the inventory
	gm.clear_zombies()
	await _phys(3)
	_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
	p.equip_melee_slot()
	await _phys(6)
	var zk2 := _dummy(Vector3(0.0, 0.05, 0.6), 110.0)
	await _phys(8)
	p.pitch = -0.16
	p.head.rotation.x = -0.16
	scores.clear()
	p.trigger_melee_throw()
	await _phys(40)
	var impale_kill := zk2.dead and scores.has("IMPALE")
	gm.clear_zombies()
	await _phys(6)
	var returned := p._thrown.is_empty() and p.owned_melee.has("fire_axe")
	print("MELEE_DEPTH impale_kill=", impale_kill, " auto_returned_after_cleanup=", returned)
	if not impale_kill:
		fails.append("melee depth: thrown axe did not score an IMPALE kill")
	if not returned:
		fails.append("melee depth: weapon lost when the impaled body was cleaned up")
	p.pitch = 0.0
	p.grab_immunity = 0.0
	p.score_event.disconnect(on_score)


## World life: shootable lamps and crates, swinging fixtures, ragdoll collapse, Warden boss + extraction finale.
func _world_life(fails: Array[String]) -> void:
	gm.clear_zombies()
	await _phys(3)
	_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
	var lamp: DestructibleProp = null
	var crates: Array[DestructibleProp] = []
	for n in get_nodes_in_group("destructible_props"):
		var dp := n as DestructibleProp
		if dp == null or dp.is_broken:
			continue
		if lamp == null and dp.prop_type == "lamp" and not dp.linked_lights.is_empty() and str(dp.name).begins_with("DeskLamp"):
			lamp = dp
		elif dp.prop_type == "crate" and str(dp.get_meta(&"surface", "")) == "wood":
			crates.append(dp)
	if lamp == null:
		fails.append("world life: no shootable lobby desk lamp with a linked light")
	else:
		var l0: Light3D = lamp.linked_lights[0]
		var e0 := l0.light_energy
		lamp.take_prop_damage(6.0, lamp.center_global(), Vector3.FORWARD, "bullet")
		var survived := not lamp.is_broken
		lamp.take_prop_damage(60.0, lamp.center_global(), Vector3.FORWARD, "bullet")
		await _phys(12)
		var dark := lamp.is_broken and is_zero_approx(l0.light_energy) and not l0.visible
		print("WORLD_LIFE lamp=", lamp.name, " energy_before=", snappedf(e0, 0.01), " partial_hit_survived=", survived, " broken=", lamp.is_broken, " light_off=", dark, " collision_layer=", lamp.collision_layer)
		if e0 <= 0.0 or not survived or not dark or lamp.collision_layer != 0:
			fails.append("world life: shooting the desk lamp did not kill its linked light")
		lamp.reset_prop()
		await _phys(2)
		if lamp.is_broken or not l0.visible or absf(l0.light_energy - e0) > 0.01:
			fails.append("world life: lamp reset did not restore its light")
	if crates.size() < 2:
		fails.append("world life: expected at least two breakable crates, found %d" % crates.size())
	else:
		var c_shot := crates[0]
		var c_blast := crates[1]
		c_shot.take_prop_damage(200.0, c_shot.center_global(), Vector3.FORWARD, "bullet")
		c_blast.apply_blast(c_blast.center_global() + Vector3(0.8, 0.0, 0.0), 4.0, 160.0)
		var far := crates[2] if crates.size() > 2 else null
		var far_ok := true
		if far:
			far.apply_blast(far.center_global() + Vector3(30.0, 0.0, 0.0), 4.0, 160.0)
			far_ok = not far.is_broken
		await _phys(20)
		var splinters := 0
		for ch in c_shot.get_children():
			if ch is RigidBody3D:
				splinters += 1
		print("WORLD_LIFE crate_shot_broken=", c_shot.is_broken, " splinters=", splinters, " crate_blast_broken=", c_blast.is_broken, " out_of_range_untouched=", far_ok)
		if not c_shot.is_broken or splinters < 5:
			fails.append("world life: crate did not shatter into splinters on take_prop_damage")
		if not c_blast.is_broken:
			fails.append("world life: crate did not shatter from apply_blast")
		if not far_ok:
			fails.append("world life: crate broke from a blast 30 m away")
		c_shot.reset_prop()
		c_blast.reset_prop()

	# Swinging fixtures: the lobby chandelier takes the exact weapon-code calls
	var chand: Node3D = null
	for n in get_nodes_in_group("swinging_lights"):
		if str(n.name) == "ChandelierPendulum":
			chand = n
	if chand == null:
		fails.append("world life: lobby chandelier pendulum missing")
	else:
		chand.reset_swing()
		var fx: Vector3 = chand.fixture_global()
		p._broadcast_blast(fx + Vector3(1.2, -1.0, 0.0), 3.6)
		await _phys(30)
		var blast_ang: float = (chand.angle as Vector2).length()
		chand.reset_swing()
		var hb: Node = null
		for ch in chand.get_children():
			if ch is StaticBody3D and ch.has_method("apply_bullet_impulse"):
				hb = ch
		if hb:
			hb.apply_bullet_impulse(fx, Vector3(0.0, 0.0, -1.0), 1.0)
		await _phys(20)
		var bullet_ang: float = (chand.angle as Vector2).length()
		chand.reset_swing()
		# Unconfirmed rounds: the path from 80 m back up to where the round stopped must pass the fixture
		chand.apply_bullet_impulse(fx + Vector3(0.0, 0.0, -6.0), Vector3(0.0, 0.0, -1.0), 1.0)
		await _phys(1)
		var ray_hit: bool = (chand.ang_vel as Vector2).length() > 0.05
		chand.reset_swing()
		chand.apply_bullet_impulse(fx + Vector3(5.0, 0.0, -6.0), Vector3(0.0, 0.0, -1.0), 1.0)
		await _phys(1)
		var ray_miss: bool = (chand.ang_vel as Vector2).length() < 0.05
		chand.reset_swing()
		print("WORLD_LIFE chandelier blast_angle=", snappedf(blast_ang, 0.001), " hitbody_bullet_angle=", snappedf(bullet_ang, 0.001), " near_ray_kicks=", ray_hit, " far_ray_ignored=", ray_miss, " hitbody=", hb != null)
		if blast_ang < 0.05:
			fails.append("world life: grenade blast did not swing the chandelier")
		if hb == null or bullet_ang < 0.02:
			fails.append("world life: bullet on the chandelier hit body did not swing it")
		if not ray_hit or not ray_miss:
			fails.append("world life: chandelier ray proximity test wrong (hit %s, miss %s)" % [ray_hit, ray_miss])

	# Snappy ragdoll: a headshot corpse crumples to the floor fast and never tunnels through it
	for kind in ["headshot", "heavy_bat"]:
		gm.clear_zombies()
		await _phys(3)
		_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
		var zr := _dummy(Vector3(0.0, 0.05, 2.2), 60.0)
		await _phys(20)
		if kind == "headshot":
			zr.take_damage(500.0, zr.global_position + Vector3(0.0, 1.62, 0.0), Vector3(0.0, -0.05, -1.0).normalized(), "HEAD")
		else:
			zr.apply_melee({"zone": "CHEST", "pos": zr.global_position + Vector3(0.0, 1.2, 0.0), "dir": Vector3(0.0, 0.0, -1.0), "dmg": 500.0, "dist": 1.8},
					{"class": "blunt", "heavy": true, "poise": 120.0, "kb": Vector3(0.0, 0.0, -7.6)})
		var ys: Array[float] = []
		var min_y := 99.0
		var nan := false
		for f in range(48):
			await physics_frame
			var hb2: PhysicalBone3D = zr._pb_hips
			if hb2 and is_instance_valid(hb2):
				var hp3 := hb2.global_position
				if is_nan(hp3.x) or is_nan(hp3.y) or is_nan(hp3.z):
					nan = true
				min_y = minf(min_y, hp3.y)
				if f == 0 or f == 14 or f == 26 or f == 41:
					ys.append(snappedf(hp3.y, 0.01))
		var end_y := ys[ys.size() - 1] if ys.size() == 4 else 99.0
		print("WORLD_LIFE ragdoll ", kind, " dead=", zr.dead, " ragdoll=", zr._ragdoll_active, " pelvis_y@0/.25/.45/.70s=", ys, " min_y=", snappedf(min_y, 0.01), " nan=", nan)
		if not zr.dead or not zr._ragdoll_active or ys.size() != 4:
			fails.append("ragdoll: %s kill did not enter ragdoll" % kind)
		elif nan:
			fails.append("ragdoll: %s pelvis went NaN" % kind)
		elif end_y > 0.45:
			fails.append("ragdoll: %s pelvis still %.2f m up after 0.70 s" % [kind, end_y])
		elif min_y < -0.05:
			fails.append("ragdoll: %s pelvis tunnelled through the floor (%.2f)" % [kind, min_y])

	# Warden Juggernaut + 60 s extraction finale
	gm.clear_zombies()
	await _phys(3)
	_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
	var started := gm.start_extraction()
	await _phys(6)
	var w: ZombieAI = gm.warden
	var w_ok := w != null and is_instance_valid(w) and w.is_boss and w.rig_root != null and absf(w.rig_root.scale.x - 1.30) < 0.01 and w.max_health >= 1000.0
	var strobe_ok := w != null and is_instance_valid(w) and w._boss_strobe_mat != null
	var t0 := gm.extraction_t
	print("WORLD_LIFE extraction started=", started, " active=", gm.extraction_active, " t=", snappedf(t0, 0.01), " warden_ok=", w_ok, " strobe=", strobe_ok, " hp=", w.max_health if w else 0.0)
	if not started or not gm.extraction_active or t0 < 55.0 or t0 > 60.0:
		fails.append("extraction: start_extraction did not arm a 60 s countdown")
	if not w_ok or not strobe_ok:
		fails.append("extraction: Warden Juggernaut did not spawn as a 1.30x boss with its chest strobe")
	if gm.start_extraction():
		fails.append("extraction: a second start_extraction was accepted")
	# Countdown runs out with the Warden alive: the chopper must wait
	gm.extraction_t = 0.02
	await _wait(6)
	if gm.extraction_done or not gm.extraction_active:
		fails.append("extraction: victory fired while the Warden was still alive")
	var pts0 := gm.points
	var guard := 0
	while w and is_instance_valid(w) and not w.dead and guard < 40:
		w.take_damage(4000.0, w.global_position + Vector3(0.0, 1.4, 0.0), Vector3.FORWARD, "CHEST")
		guard += 1
		await _phys(1)
	gm.deterministic_mode = true # never write a best-run record from the test
	await _wait(6)
	var victory := gm.extraction_done and not gm.extraction_active and paused and gm.hud.victory_panel != null and gm.hud.victory_panel.visible
	print("WORLD_LIFE extraction warden_dead=", w.dead if w else false, " hits=", guard, " victory=", victory, " bonus=", gm.points - pts0)
	if not (w and w.dead):
		fails.append("extraction: Warden could not be killed")
	if not victory:
		fails.append("extraction: victory did not trigger after the countdown with the Warden dead")
	paused = false
	gm.hud.victory_panel.visible = false
	gm._reset_extraction()
	gm.deterministic_mode = false
	gm.clear_zombies()
	await _phys(4)
	if p.input_enabled == false:
		p.input_enabled = true


func _release_inputs() -> void:
	for a in ["aim", "sprint", "move_forward", "fire"]:
		Input.action_release(a)


## Authored KEY_G throw (grenade only spent at release, swap aborts for free) and the RMB guard rules.
func _throw_and_guard(fails: Array[String]) -> void:
	gm.clear_zombies()
	await _phys(3)
	_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
	p.god_mode = true
	p.input_enabled = true
	p.acquire_weapon(1, true)
	await _phys(30)
	p.grenade_counts = {"frag": 2, "molotov": 1, "shock": 1}
	p.equipped_grenade = "frag"
	p._grenade_cd = 0.0
	var g0 := p._grenades.size()
	var started := p.start_grenade_throw()
	var throwing := p.is_grenade_throwing()
	await _phys(18) # 0.30 s: pin pulled, not yet released
	var pre_count := int(p.grenade_counts["frag"])
	var pre_live := p._grenades.size() - g0
	await _phys(14) # 0.53 s: released
	var post_count := int(p.grenade_counts["frag"])
	var post_live := p._grenades.size() - g0
	await _phys(20) # 0.87 s: throw over, weapon back up
	var done := not p.is_grenade_throwing() and p.weapon_rig_holder.visible
	print("THROW frag started=", started, " throwing=", throwing, " count@0.30s=", pre_count, " live@0.30s=", pre_live, " count@0.53s=", post_count, " live@0.53s=", post_live, " finished=", done)
	if not started or not throwing:
		fails.append("throw: start_grenade_throw did not begin the authored throw")
	if pre_count != 2 or pre_live != 0:
		fails.append("throw: grenade spent before the 0.45 s release")
	if post_count != 1 or post_live != 1:
		fails.append("throw: release did not launch exactly one grenade (count %d, live %d)" % [post_count, post_live])
	if not done:
		fails.append("throw: the throw did not finish and re-raise the weapon by 0.87 s")
	# A weapon swap mid-throw aborts it before release and keeps the grenade
	for _k in range(60):
		await _phys(1)
		if p._grenade_cd <= 0.0:
			break
	p.equipped_grenade = "molotov"
	var m0 := int(p.grenade_counts["molotov"])
	var started2 := p.start_grenade_throw()
	await _phys(12)
	p._equip_weapon(0)
	await _phys(30)
	print("THROW abort started=", started2, " throwing_after_swap=", p.is_grenade_throwing(), " molotov ", m0, "->", p.grenade_counts["molotov"])
	if not started2 or p.is_grenade_throwing() or int(p.grenade_counts["molotov"]) != m0:
		fails.append("throw: swapping weapons mid-throw did not abort for free")
	for gd in p._grenades:
		if is_instance_valid(gd["node"]):
			(gd["node"] as Node).queue_free()
	p._grenades.clear()

	# RMB guard: overrides sprint, cuts a finished swing's follow-through, a tap still holds the full parry arc
	p.acquire_melee_weapon("fire_axe")
	p.equip_melee_slot()
	await _phys(30)
	p.stamina = 100.0
	p._melee_block_cd = 0.0
	Input.action_press("move_forward")
	Input.action_press("sprint")
	await _phys(20)
	var sprinting_before := p.is_sprinting
	Input.action_press("aim")
	await _phys(8)
	var guard_over_sprint := p._melee_blocking and not p.is_sprinting
	_release_inputs()
	await _phys(30)
	_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
	print("GUARD sprint_before=", sprinting_before, " blocking_while_sprint_held=", p._melee_blocking, " guard_over_sprint=", guard_over_sprint)
	if not sprinting_before:
		fails.append("guard: test could not establish a sprint before raising the guard")
	if not guard_over_sprint:
		fails.append("guard: RMB did not override sprint")
	p.stop_melee_block()
	p._melee_block_cd = 0.0
	await _phys(20)
	p.stamina = 100.0
	p._melee_combo_reset = 0.0
	p.trigger_melee(false)
	var cut_wait := 0
	while p._melee_timer > 0.0 and not (p._melee_swing_cancellable() and p._melee_timer > 0.12) and cut_wait < 90:
		await _phys(1)
		cut_wait += 1
	var timer_before := p._melee_timer
	Input.action_press("aim")
	await _phys(2)
	var cut := p._melee_blocking and p._melee_timer <= 0.0 and timer_before > 0.12
	Input.action_release("aim")
	print("GUARD swing_cancel timer_before=", snappedf(timer_before, 0.01), " blocking=", p._melee_blocking, " timer_after=", snappedf(p._melee_timer, 0.01), " ok=", cut)
	if not cut:
		fails.append("guard: RMB did not cut the swing follow-through into the guard")
	await _phys(40)
	p.stop_melee_block()
	p._melee_block_cd = 0.0
	await _phys(20)
	# Quick tap: one physics frame of RMB still holds the guard for >= PARRY_WINDOW (0.28 s)
	Input.action_press("aim")
	await _phys(1)
	Input.action_release("aim")
	var held_frames := 0
	for _f in range(60):
		await _phys(1)
		if not p._melee_blocking:
			break
		held_frames += 1
	var held_s := float(held_frames) / 60.0
	print("GUARD tap_hold_s=", snappedf(held_s, 0.01), " parry_window=", PlayerBodycam.PARRY_WINDOW)
	if held_s < PlayerBodycam.PARRY_WINDOW - 0.02 or held_s > 0.6:
		fails.append("guard: a quick RMB tap held the parry arc for %.2f s (want >= %.2f)" % [held_s, PlayerBodycam.PARRY_WINDOW])
	_release_inputs()
	p.stop_melee_block()


func _active_globs() -> int:
	var n := 0
	for g in CombatDirector.instance._globs:
		if bool(g["active"]):
			n += 1
	return n


func _heavy_dummy(v: int, pos: Vector3) -> ZombieAI:
	var z := gm.spawn_zombie_at(pos, v, 0.0, false)
	z.move_speed = 0.0
	z.attack_cd = 999.0
	z._special_cd = 999.0
	z._slam_cd = 999.0
	z.max_health = 5000.0
	z.health = 5000.0
	return z


## Spitter 1.15 s telegraph + interrupt, Butcher cleaver + knee drop, Siege Brute back tank + rupture blast.
func _heavy_variants(fails: Array[String]) -> void:
	p.god_mode = false
	p.grab_immunity = 99.0
	# Spitter: full charge releases a glob; a headshot mid-charge chokes it
	gm.clear_zombies()
	await _phys(4)
	_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
	var sp := _heavy_dummy(ZombieAI.Variant.SPITTER, Vector3(0.0, 0.05, -3.0))
	sp.target = p
	await _phys(20)
	var gl0 := _active_globs()
	sp._start_special("spit", ZombieAI.SPIT_WINDUP)
	var dur_ok := sp.state == ZombieAI.State.SPECIAL and sp._special == "spit" and absf(sp._special_dur - 1.15) < 0.001
	await _phys(36)
	var mid_charge := sp._special == "spit" and sp._tele_charge > 0.3 and _active_globs() == gl0
	await _phys(40)
	var released := _active_globs() > gl0 and sp._special == ""
	print("SPITTER windup=", snappedf(sp._special_dur, 0.01), " charging@0.6s=", mid_charge, " glob_released@1.27s=", released)
	if not dur_ok or not mid_charge or not released:
		fails.append("spitter: 1.15 s spit telegraph did not charge then release a glob")
	for _k in range(90):
		await _phys(1)
		if _active_globs() == 0:
			break
	p.health = p.max_health
	sp.state = ZombieAI.State.CHASE
	sp._special = ""
	await _phys(10)
	var gl1 := _active_globs()
	sp._start_special("spit", ZombieAI.SPIT_WINDUP)
	await _phys(36)
	sp.apply_shot([{"zone": "HEAD", "pos": sp.face_focus_position(), "dir": Vector3(0.0, 0.0, -1.0), "dmg": 30.0, "dist": 7.0}], 0)
	var interrupted := sp.state == ZombieAI.State.STAGGER and sp._special == ""
	await _phys(60)
	var no_glob := _active_globs() <= gl1
	print("SPITTER headshot_interrupt=", interrupted, " no_glob_after=", no_glob, " state=", ZombieAI.State.keys()[sp.state])
	if not interrupted or not no_glob:
		fails.append("spitter: a headshot mid-charge did not interrupt the spit")

	# Butcher: the telegraphed overhead cleave connects; 75+ leg damage drops it onto one knee
	gm.clear_zombies()
	await _phys(4)
	_place_player(Vector3(0.0, 0.05, 4.0), PI)
	p.yaw = 0.0
	p.rotation.y = 0.0
	var bu := _heavy_dummy(ZombieAI.Variant.BUTCHER, Vector3(0.0, 0.05, 2.1))
	bu.target = p
	await _phys(30)
	p.health = p.max_health
	p.damage_invuln = 0.0
	var hp_c := p.health
	bu._start_special("cleave_chop", 0.98)
	var cleave_hit := false
	for _k in range(90):
		await _phys(1)
		if p.health < hp_c - 20.0:
			cleave_hit = true
			break
	print("BUTCHER cleave_chop player_dmg=", snappedf(hp_c - p.health, 0.1), " kit=", bu._kit_parts.has("RightHand__BoneCleaver"))
	if not cleave_hit:
		fails.append("butcher: telegraphed overhead cleave never hit the player")
	if not bu._kit_parts.has("RightHand__BoneCleaver") or not bu._kit_parts.has("LeftShoulder__HookPauldron"):
		fails.append("butcher: cleaver / hook pauldron kit parts missing")
	p.health = p.max_health
	await _phys(60)
	bu.state = ZombieAI.State.CHASE
	bu._special = ""
	for _s in range(3):
		bu.apply_shot([{"zone": "LEG_L", "pos": bu.global_position + Vector3(0.12, 0.5, 0.0), "dir": Vector3(0.0, 0.0, -1.0), "dmg": 30.0, "dist": 4.0}], 0)
	var kneel_started := bu._kneel_stun_timer > 0.0 and bu.state == ZombieAI.State.STAGGER
	await _phys(20)
	var kneel_amt := bu._kneel_amt
	var hp_k := bu.health
	bu.apply_shot([{"zone": "HEAD", "pos": bu.face_focus_position(), "dir": Vector3(0.0, 0.0, -1.0), "dmg": 20.0, "dist": 4.0}], 0)
	var knelt_head := hp_k - bu.health
	await _phys(90)
	var recovered := bu._kneel_stun_timer <= 0.0
	print("BUTCHER kneel started=", kneel_started, " kneel_amt@0.33s=", snappedf(kneel_amt, 0.01), " knelt_headshot_dmg=", snappedf(knelt_head, 0.1), " recovered=", recovered)
	if not kneel_started or kneel_amt < 0.6:
		fails.append("butcher: leg damage did not drop it into the kneel stun (amt %.2f)" % kneel_amt)
	if knelt_head < 20.0 * 2.65 * 1.3:
		fails.append("butcher: knelt headshot bonus missing (%.1f dmg)" % knelt_head)
	if not recovered:
		fails.append("butcher: never stood back up from the kneel")

	# Siege Brute: shots on the back tank deal 2.2x through the armour; bursting it vents, then blows
	gm.clear_zombies()
	await _phys(4)
	_place_player(Vector3(0.0, 0.05, 8.0), 0.0)
	var sg := _heavy_dummy(ZombieAI.Variant.SIEGE_BRUTE, Vector3(0.0, 0.05, 0.0))
	sg.target = null
	sg.rotation.y = 0.0
	await _phys(20)
	sg.rotation.y = 0.0
	var fwd := Vector3(sin(sg.rotation.y), 0.0, cos(sg.rotation.y))
	var hp0 := sg.health
	sg.apply_shot([{"zone": "CHEST", "pos": sg.global_position + Vector3(0.0, 1.45, 0.0) + fwd * 0.3, "dir": -fwd, "dmg": 30.0, "dist": 2.0}], 0)
	var front_loss := hp0 - sg.health
	var hp1 := sg.health
	var tank_hp0 := sg._back_tank_hp
	sg.apply_shot([{"zone": "CHEST", "pos": sg._tank_world_pos(), "dir": fwd, "dmg": 30.0, "dist": 2.0}], 0)
	var tank_loss := hp1 - sg.health
	print("SIEGE front_chest_loss=", snappedf(front_loss, 0.1), " back_tank_loss=", snappedf(tank_loss, 0.1), " ratio_vs_raw=", snappedf(tank_loss / 30.0, 0.01), " tank_hp ", tank_hp0, "->", sg._back_tank_hp)
	if tank_loss < 30.0 * 2.2 - 0.5 or sg._back_tank_hp >= tank_hp0:
		fails.append("siege: back tank weak spot did not take 2.2x (%.1f from 30)" % tank_loss)
	if front_loss >= tank_loss * 0.5:
		fails.append("siege: front boiler armour did not soak compared with the tank")
	var guard := 0
	while sg._back_tank_hp > 0.0 and guard < 20:
		sg.apply_shot([{"zone": "CHEST", "pos": sg._tank_world_pos(), "dir": fwd, "dmg": 30.0, "dist": 2.0}], 0)
		guard += 1
	var venting := sg._vent_timer > 0.0 and not sg._tank_blown and sg.state == ZombieAI.State.STAGGER
	var hp_v := sg.health
	await _phys(125)
	var blown := sg._tank_blown and (sg.dead or sg.health < hp_v - 200.0)
	var tank_hidden: bool = not (sg._kit_parts["Spine2__BackTank"] as Node3D).visible if sg._kit_parts.has("Spine2__BackTank") else false
	print("SIEGE rupture venting=", venting, " blown=", blown, " tank_hidden=", tank_hidden, " dead=", sg.dead)
	if not venting:
		fails.append("siege: bursting the tank did not start the steam-vent panic")
	if not blown or not tank_hidden:
		fails.append("siege: the vented tank never blew")
	gm.clear_zombies()
	await _phys(4)
	p.health = p.max_health
	p.grab_immunity = 0.0
	p.god_mode = true


## Desktop reflection probes must fit the atlas (overflowing it crashes Forward+ in Godot 4.7.2).
func _renderer_limits(fails: Array[String]) -> void:
	var probes: int = gm.world.reflection_probes.size()
	var atlas := int(ProjectSettings.get_setting("rendering/reflections/reflection_atlas/reflection_count", 64))
	print("RENDER reflection_probes=", probes, " atlas_slots=", atlas)
	if probes > atlas:
		fails.append("render: %d reflection probes exceed the %d-slot atlas" % [probes, atlas])


func _file_head(path: String, n: int) -> PackedByteArray:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return PackedByteArray()
	var b := f.get_buffer(n)
	f.close()
	return b


## Screenshot, rolling 10/20/30 s Motion-JPEG clips, metadata and ticket status flow. Leaves the real DB untouched.
func _feedback_backend(fails: Array[String]) -> void:
	var fb := gm.feedback
	if fb == null:
		fails.append("feedback: FeedbackManager missing")
		return
	var had_db := FileAccess.file_exists(fb.DB_PATH)
	var backup := FileAccess.get_file_as_string(fb.DB_PATH) if had_db else ""
	var made: Array[String] = []
	_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
	p.input_enabled = true
	p.deterministic_camera = false
	# The extraction victory above ended the run; the replay ring only records a live run
	var was_active := gm.game_active
	gm.game_active = true
	fb.clear_buffer()
	var headless := DisplayServer.get_name() == "headless"
	var waited := 0
	while fb.buffered_seconds() < 1.0 and waited < 360 and not headless:
		await process_frame
		waited += 1
	var real_frames := fb._ring.size()
	print("FEEDBACK ring real_frames=", real_frames, " after_frames=", waited)
	if real_frames < 2 and not headless:
		fails.append("feedback: replay ring captured no gameplay frames")
	if real_frames > 0:
		# Pad the ring to the full 30 s with the captured frames so every clip length is exercised
		var src: Array[PackedByteArray] = fb._ring.duplicate()
		while fb._ring.size() < FeedbackManager.RING_FRAMES:
			fb._ring.append(src[fb._ring.size() % src.size()])
		for sec in [10, 20, 30]:
			var res: Dictionary = fb.clip_last_seconds(sec)
			var mp := str(res.get("media_path", ""))
			var tp := str(res.get("thumbnail_path", ""))
			made.append(mp)
			made.append(tp)
			var size := FileAccess.get_file_as_bytes(mp).size() if mp != "" else 0
			var head := _file_head(mp, 12)
			var header_ok := false
			if mp.ends_with(".avi") and head.size() == 12:
				header_ok = head.slice(0, 4).get_string_from_ascii() == "RIFF" and head.slice(8, 12).get_string_from_ascii() == "AVI " and head.decode_u32(4) == size - 8
			elif mp.ends_with(".mov") and head.size() == 12:
				header_ok = head.slice(4, 8).get_string_from_ascii() in ["ftyp", "moov", "mdat", "wide"]
			var want := int(sec * FeedbackManager.RING_FPS)
			print("FEEDBACK clip ", sec, "s ok=", res.get("ok"), " frames=", res.get("clip_frames"), " bytes=", size, " header_ok=", header_ok, " thumb=", FileAccess.file_exists(tp), " encode_ms=", res.get("encode_ms"))
			if not bool(res.get("ok", false)) or int(res.get("clip_frames", 0)) != want or size < want * 2000 or not header_ok or not FileAccess.file_exists(tp):
				fails.append("feedback: %d s clip invalid (frames %s, %d bytes, header %s)" % [sec, str(res.get("clip_frames")), size, str(header_ok)])
	if not headless:
		var shot: Dictionary = fb.capture_screenshot()
		var sp := str(shot.get("media_path", ""))
		made.append(sp)
		made.append(str(shot.get("thumbnail_path", "")))
		var png := _file_head(sp, 8)
		var png_ok := png.size() == 8 and png[0] == 0x89 and png.slice(1, 4).get_string_from_ascii() == "PNG"
		print("FEEDBACK screenshot ok=", shot.get("ok"), " ", shot.get("width"), "x", shot.get("height"), " png=", png_ok)
		if not bool(shot.get("ok", false)) or not png_ok:
			fails.append("feedback: screenshot capture failed")
	var md: Dictionary = fb.collect_metadata(gm, p)
	var missing: Array[String] = []
	for k in ["timestamp_utc", "build_version", "platform", "renderer", "viewport", "fps", "player_pos", "health", "weapon_name", "ammo_mag", "zone", "wave", "points", "active_zombies", "zombie_variants", "recent_events"]:
		if not md.has(k):
			missing.append(k)
	print("FEEDBACK metadata keys=", md.size(), " zone=", md.get("zone"), " renderer=", md.get("renderer"), " missing=", missing)
	if not missing.is_empty():
		fails.append("feedback: metadata missing %s" % str(missing))
	var t: Dictionary = fb.submit_ticket("BUG", "verify_phase5 temporary ticket", {}, md)
	var tid := str(t.get("id", ""))
	var s1 := fb.cycle_ticket_status(tid)
	var s2 := fb.cycle_ticket_status(tid)
	var stored := ""
	for row in fb.list_tickets():
		if row is Dictionary and str(row.get("id", "")) == tid:
			stored = str(row.get("status", ""))
	print("FEEDBACK ticket ", tid, " saved=", t.get("saved"), " status open->", s1, "->", s2, " stored=", stored)
	if not bool(t.get("saved", false)) or str(t.get("status", "")) != "open" or s1 != "in_progress" or s2 != "resolved" or stored != "resolved":
		fails.append("feedback: ticket submit / status flow broken")
	# Clean up: restore the real database exactly and delete every file this test wrote
	if had_db:
		var f := FileAccess.open(fb.DB_PATH, FileAccess.WRITE)
		f.store_string(backup)
		f.close()
	else:
		DirAccess.remove_absolute(fb.DB_PATH)
	for mpath in made:
		if mpath != "" and FileAccess.file_exists(mpath):
			DirAccess.remove_absolute(mpath)
	var restored := (FileAccess.get_file_as_string(fb.DB_PATH) == backup) if had_db else not FileAccess.file_exists(fb.DB_PATH)
	print("FEEDBACK cleanup db_restored=", restored, " files_removed=", made.size())
	if not restored:
		fails.append("feedback: test did not restore tickets.json")
	fb.clear_buffer()
	fb.pending_media = {}
	gm.game_active = was_active


func _walk_line(start: Vector3, yaw: float, secs: float) -> Dictionary:
	p.global_position = start
	p.velocity = Vector3.ZERO
	p.yaw = yaw
	p.pitch = 0.0
	p.rotation.y = yaw
	for _i in range(12):
		await physics_frame
	Input.action_press("move_forward")
	var air := 0
	var stall := 0
	var cur_stall := 0
	var last := p.global_position
	for _f in range(int(secs * 60.0)):
		await physics_frame
		if not p.is_on_floor():
			air += 1
		if p.global_position.distance_to(last) < 0.004:
			cur_stall += 1
			stall = maxi(stall, cur_stall)
		else:
			cur_stall = 0
		last = p.global_position
	Input.action_release("move_forward")
	await physics_frame
	return {"end": p.global_position, "air": air, "stall": stall}


func _visible_omnis(n: Node) -> int:
	var c := 0
	for l in n.find_children("*", "OmniLight3D", true, false):
		if (l as OmniLight3D).is_visible_in_tree() and (l as OmniLight3D).light_energy > 0.01:
			c += 1
	return c


func _gz(v: int, pos: Vector3, hp: float = 5000.0) -> ZombieAI:
	var z := _heavy_dummy(v, pos)
	z.max_health = hp
	z.health = hp
	z.target = p
	return z


func _clear_grenade_fx() -> void:
	for h: Dictionary in p._hazards:
		if is_instance_valid(h.get("node")):
			(h["node"] as Node).queue_free()
	p._hazards.clear()
	for g: Dictionary in p._grenades:
		if is_instance_valid(g.get("node")):
			(g["node"] as Node).queue_free()
	p._grenades.clear()


## Grenade / Shock Grenade suite: SFX assets, frag ballistics + 9.5 m blast, Molotov spread, shock field reach,
## chain lightning, per-variant electrocution behaviour, death finisher and restart cleanup.
func _grenades_and_shock(fails: Array[String]) -> void:
	gm.clear_zombies()
	_clear_grenade_fx()
	await _phys(4)
	_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
	p.god_mode = true
	p.grab_immunity = 99.0

	# 1. All six grenade / shock WAVs import and load as real AudioStreams (no synth fallback)
	var wavs := ["grenade_bounce_metal", "frag_explode", "molotov_shatter", "shock_detonate", "shock_arc_loop", "zombie_electrocute"]
	var bad_wav: Array[String] = []
	for wn in wavs:
		var path := "res://assets/audio/%s.wav" % wn
		if not ResourceLoader.exists(path) or not (load(path) is AudioStream):
			bad_wav.append(wn)
	var player_sfx := p._sfx_grenade_bounce != null and p._sfx_frag_explode != null and p._sfx_molotov_shatter != null and p._sfx_shock_detonate != null and p._sfx_shock_arc != null
	print("GRENADE_SFX missing=", bad_wav, " player_streams_loaded=", player_sfx)
	if not bad_wav.is_empty() or not player_sfx:
		fails.append("grenade sfx: WAVs missing or not loaded as AudioStream (%s, player=%s)" % [str(bad_wav), str(player_sfx)])

	# 2. Frag: bounces, then settles and stops spinning
	p.grenade_counts = {"frag": 2, "molotov": 1, "shock": 1}
	p.equipped_grenade = "frag"
	p._grenade_cd = 0.0
	var g0 := p._grenades.size()
	p.throw_grenade(false)
	var g: Dictionary = p._grenades[p._grenades.size() - 1] if p._grenades.size() > g0 else {}
	var rested := false
	var still := false
	if not g.is_empty():
		g["fuse"] = 99.0
		for _k in range(300):
			await _phys(1)
			if bool(g.get("rest", false)):
				rested = true
				break
		var n := g["node"] as Node3D
		var b0 := n.global_transform.basis
		await _phys(12)
		still = n.global_transform.basis.is_equal_approx(b0) and (g["vel"] as Vector3).length() < 0.05
	print("FRAG rest=", rested, " still_after_rest=", still, " bounces=", g.get("bounces", -1))
	if not rested or not still:
		fails.append("frag: grenade did not settle and stop spinning (rest=%s still=%s)" % [str(rested), str(still)])
	_clear_grenade_fx()

	# 3. Frag blast: kills inside 4.5 m, knocks back / damages at 8.5 m, crater + blast FX
	gm.clear_zombies()
	await _phys(3)
	var fp := Vector3(0.3, 0.05, 3.5)
	var z_near := _gz(ZombieAI.Variant.ASYLUM_PATIENT, fp + Vector3(0.0, 0.0, -4.0), 110.0)
	var z_far := _gz(ZombieAI.Variant.ASYLUM_PATIENT, fp + Vector3(0.0, 0.0, -8.5), 400.0)
	await _phys(20)
	var far_p0 := z_far.global_position
	p._detonate_frag(fp + Vector3(0.0, 0.1, 0.0))
	await _phys(12)
	var kinds := {}
	for h: Dictionary in p._hazards:
		kinds[str(h["kind"])] = true
	var far_hurt := is_instance_valid(z_far) and z_far.health < 400.0
	var far_moved := is_instance_valid(z_far) and z_far.global_position.distance_to(far_p0) > 0.05
	print("FRAG_BLAST near_dead=", z_near.dead, " far_hp=", snappedf(z_far.health, 1.0), " far_moved=", far_moved, " fx=", kinds.keys(), " radius=", PlayerBodycam.FRAG_RADIUS)
	if absf(PlayerBodycam.FRAG_RADIUS - 9.5) > 0.01 or not z_near.dead or not far_hurt or not far_moved:
		fails.append("frag: 9.5 m blast did not kill at 4 m and hurt / knock back at 8.5 m")
	if not kinds.has("frag_blast") or not kinds.has("crater"):
		fails.append("frag: blast FX or crater missing")
	_clear_grenade_fx()

	# 4. Molotov: 5.4 m core, satellite pockets, immediate splash ignition
	gm.clear_zombies()
	await _phys(3)
	var zm := _gz(ZombieAI.Variant.ASYLUM_PATIENT, fp + Vector3(0.0, 0.0, -2.5))
	await _phys(10)
	p._detonate_molotov(fp + Vector3(0.0, 0.2, 0.0), Vector3(0.0, -3.0, -14.0))
	await _phys(2)
	var core_r := 0.0
	var sats := 0
	for h: Dictionary in p._hazards:
		if str(h["kind"]) == "fire":
			if bool(h.get("satellite", false)):
				sats += 1
			else:
				core_r = maxf(core_r, float(h["radius"]))
	print("MOLOTOV core_r=", core_r, " satellites=", sats, " splash_burn=", snappedf(zm.burn_timer, 0.01))
	if absf(core_r - 5.4) > 0.01 or sats < 1 or zm.burn_timer <= 0.0:
		fails.append("molotov: 5.4 m core / satellite pools / splash ignition missing (r=%s sats=%d)" % [str(core_r), sats])
	_clear_grenade_fx()

	# 5. Shock field: 7.2 m primary + 3.2 m chain (9.0 m via 6.2 m), 14 m clear, seated canister, shader corona,
	#    3D ImmediateMesh lightning, no flat CylinderMesh disc
	gm.clear_zombies()
	await _phys(3)
	var sp_pos := Vector3(0.3, 0.05, 3.0)
	var zs: Array[ZombieAI] = []
	for d in [2.5, 6.2, 9.0, 14.0]:
		zs.append(_gz(ZombieAI.Variant.ASYLUM_PATIENT, sp_pos + Vector3(0.0, 0.0, -float(d))))
	await _phys(20)
	p._detonate_shock(sp_pos)
	await _phys(24)
	var timers: Array = []
	for z in zs:
		timers.append(snappedf(z.shock_timer, 0.01))
	var field: Dictionary = {}
	for h: Dictionary in p._hazards:
		if str(h["kind"]) == "shock":
			field = h
	var seated := false
	var shader_ok := false
	var bolts_ok := false
	var cyl := 0
	if not field.is_empty():
		var root_n := field["node"] as Node3D
		var can := root_n.find_child("ShockCanister", true, false) as Node3D
		if can:
			seated = absf(can.global_position.y - (field["pos"] as Vector3).y) < 0.06 and can.global_transform.basis.y.normalized().dot(Vector3.UP) > 0.99
		var ef := root_n.find_child("ElectricField", true, false) as MeshInstance3D
		if ef and ef.material_override is ShaderMaterial:
			var sh := (ef.material_override as ShaderMaterial).shader
			shader_ok = sh != null and sh.resource_path == "res://shaders/electric_field.gdshader"
		var lm := root_n.find_child("Lightning", true, false) as MeshInstance3D
		bolts_ok = lm != null and lm.mesh is ImmediateMesh and (lm.mesh as ImmediateMesh).get_surface_count() > 0
		for mi in root_n.find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).mesh is CylinderMesh:
				cyl += 1
	print("SHOCK_FIELD timers(2.5/6.2/9.0/14m)=", timers, " seated=", seated, " field_shader=", shader_ok, " bolts=", bolts_ok, " cylinders=", cyl, " r=", PlayerBodycam.SHOCK_RADIUS, " chain=", PlayerBodycam.SHOCK_CHAIN_RADIUS)
	if zs[0].shock_timer <= 0.0 or zs[1].shock_timer <= 0.0:
		fails.append("shock: zombies inside the 7.2 m field were not shocked")
	if zs[2].shock_timer <= 0.0:
		fails.append("shock: chain lightning did not jump 2.8 m from the 6.2 m zombie to the 9.0 m one")
	if zs[3].shock_timer > 0.0:
		fails.append("shock: the 14 m zombie was shocked (reach leak)")
	if not seated or not shader_ok or not bolts_ok or cyl > 0:
		fails.append("shock: canister seat / electric_field shader / ImmediateMesh bolts / flat disc check failed")
	_clear_grenade_fx()
	gm.clear_zombies()
	await _phys(3)

	# 6. Spitter: shock chokes the spit telegraph, no glob leaves
	var sp := _gz(ZombieAI.Variant.SPITTER, Vector3(0.0, 0.05, -1.0))
	await _phys(15)
	var gl0 := _active_globs()
	sp._start_special("spit", ZombieAI.SPIT_WINDUP)
	await _phys(18)
	sp.apply_shock(2.8, sp.global_position + Vector3(2.0, 0.0, 0.0))
	var spit_cancelled := sp._special != "spit" and sp._tele_charge <= 0.001
	await _phys(70)
	print("SPITTER_SHOCK cancelled=", spit_cancelled, " glob_leaked=", _active_globs() > gl0)
	if not spit_cancelled or _active_globs() > gl0:
		fails.append("shock: Spitter spit telegraph was not cancelled")
	gm.clear_zombies()
	await _phys(3)

	# 7. Screamer: shriek cancelled
	var sc := _gz(ZombieAI.Variant.SCREAMER, Vector3(0.0, 0.05, -1.0))
	await _phys(15)
	sc._start_special("scream", 1.25)
	await _phys(10)
	sc.apply_shock(2.8)
	print("SCREAMER_SHOCK special='", sc._special, "' state=", ZombieAI.State.keys()[sc.state])
	if sc._special == "scream" or sc.state == ZombieAI.State.SPECIAL:
		fails.append("shock: Screamer scream was not cancelled")
	gm.clear_zombies()
	await _phys(3)

	# 8. Exploder: sac overload only after >= 2.2 s of cumulative current
	var ex := _gz(ZombieAI.Variant.EXPLODER, Vector3(0.0, 0.05, -1.0))
	await _phys(15)
	var alive_at_1_8 := false
	for k in range(170):
		if k % 18 == 0:
			ex.apply_shock(2.8)
		await _phys(1)
		if k == 108:
			alive_at_1_8 = not ex.dead
		if ex.dead:
			break
	print("EXPLODER_SHOCK alive@1.8s=", alive_at_1_8, " overloaded=", ex.dead, " accum=", snappedf(ex._shock_accum, 0.01))
	if not alive_at_1_8 or not ex.dead:
		fails.append("shock: Exploder sac overload timing wrong (alive@1.8s=%s dead=%s)" % [str(alive_at_1_8), str(ex.dead)])
	gm.clear_zombies()
	await _phys(3)

	# 9. Siege Brute: current cooks the back tank; pound ring and bull rush cancelled
	var sg := _gz(ZombieAI.Variant.SIEGE_BRUTE, Vector3(0.0, 0.05, -1.0))
	await _phys(20)
	var tank0 := sg._back_tank_hp
	sg._start_special("siege_pound", 1.18)
	await _phys(6)
	var rings_before := CombatDirector.instance.active_slam_telegraphs(sg) if CombatDirector.instance else 0
	sg.apply_shock(2.8)
	await _phys(2)
	var rings_after := CombatDirector.instance.active_slam_telegraphs(sg) if CombatDirector.instance else 0
	await _phys(40)
	var tank_cooked := sg._back_tank_hp < tank0
	await _phys(80)
	sg.shock_timer = 0.0
	sg.state = ZombieAI.State.CHARGE
	sg.state_timer = 1.5
	sg._shock_age = 99.0
	sg.apply_shock(2.8)
	var rush_cancelled := sg.state != ZombieAI.State.CHARGE
	print("SIEGE_SHOCK tank ", tank0, "->", snappedf(sg._back_tank_hp, 0.1), " pound_rings ", rings_before, "->", rings_after, " bull_rush_cancelled=", rush_cancelled)
	if not tank_cooked or rings_before < 1 or rings_after != 0 or not rush_cancelled:
		fails.append("shock: Siege Brute tank damage / pound ring cancel / bull-rush cancel failed")
	gm.clear_zombies()
	await _phys(3)

	# 10. Butcher: electrocution buckles it into the stagger-kneel
	var bu := _gz(ZombieAI.Variant.BUTCHER, Vector3(0.0, 0.05, -1.0))
	await _phys(15)
	bu.apply_shock(2.8)
	await _phys(30)
	print("BUTCHER_SHOCK kneel=", snappedf(bu._kneel_amt, 0.01))
	if bu._kneel_amt < 0.2:
		fails.append("shock: Butcher did not drop into the stagger-kneel")
	gm.clear_zombies()
	await _phys(3)

	# 11. Warden: 0.55x duration, no stun-lock under a continuous field
	var wd := _gz(ZombieAI.Variant.BRUISER, Vector3(0.0, 0.05, -1.0))
	wd.make_boss_warden()
	wd.max_health = 50000.0
	wd.health = 50000.0
	await _phys(20)
	wd.apply_shock(2.8)
	var boss_dur := wd.shock_timer
	var stag := 0
	for k in range(150):
		if k % 18 == 0:
			wd.apply_shock(2.8)
		await _phys(1)
		if wd.state == ZombieAI.State.STAGGER:
			stag += 1
	print("WARDEN_SHOCK dur=", snappedf(boss_dur, 0.01), " stagger_frames=", stag, "/150")
	if absf(boss_dur - 2.8 * 0.55) > 0.02 or stag > 60:
		fails.append("shock: Warden duration %.2f (want 1.54) or stun-locked (%d/150 frames)" % [boss_dur, stag])
	gm.clear_zombies()
	await _phys(3)

	# 12. Electrocution death finisher: corpse arcs, no light leak, freed on settle
	var dz := _gz(ZombieAI.Variant.ASYLUM_PATIENT, Vector3(0.0, 0.05, -1.0), 120.0)
	await _phys(15)
	dz.apply_shock(2.8, dz.global_position + Vector3(1.5, 0.0, 0.0))
	await _phys(10)
	dz.apply_shot([{"zone": "CHEST", "pos": dz.global_position + Vector3(0.0, 1.2, 0.0), "dir": Vector3(-1.0, 0.0, 0.0), "dmg": 900.0, "dist": 2.0}], 0)
	await _phys(6)
	var corpse_arcs := dz.dead and dz._corpse_shock_timer > 0.0 and dz._shock_fx_on
	var leak := _visible_omnis(dz)
	for _k in range(360):
		await _phys(1)
		if not is_instance_valid(dz) or dz._shock_fx_mi == null:
			break
	var cleaned := not is_instance_valid(dz) or (dz._shock_fx_mi == null and not dz._shock_fx_on)
	print("SHOCK_DEATH corpse_arcs=", corpse_arcs, " visible_omni=", leak, " cleaned_on_settle=", cleaned)
	if not corpse_arcs or leak > 0 or not cleaned:
		fails.append("shock: electrocution death finisher arcs / light leak / settle cleanup failed")
	gm.clear_zombies()
	await _phys(3)

	# 13. Restart wipes live grenade FX (fields, blasts, streaks, craters)
	p._detonate_shock(Vector3(0.3, 0.05, 2.0))
	p._detonate_frag(Vector3(0.3, 0.15, 0.0))
	await _phys(3)
	var live_before := p._hazards.size()
	gm.restart_game()
	await _phys(6)
	gm.zombies_to_spawn = 0
	gm.wave_intermission_dur = 99999.0
	gm.clear_zombies()
	var orphans := 0
	for n in gm.find_children("ShockField", "Node3D", true, false):
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			orphans += 1
	print("RESTART_FX hazards ", live_before, "->", p._hazards.size(), " streaks=", p._streaks.size(), " orphan_fields=", orphans)
	if live_before == 0 or not p._hazards.is_empty() or not p._streaks.is_empty() or orphans > 0:
		fails.append("restart: grenade / shock FX survived a restart")
	p.god_mode = false


# ---------------------------------------------------------------------------------------------------------------------
# Wave 2 expansion
# ---------------------------------------------------------------------------------------------------------------------

func _find_inter(kind: int, key: String = "", val: String = "") -> InteractableObject:
	for inter: InteractableObject in gm.world.interactables:
		if is_instance_valid(inter) and inter.kind == kind and (key == "" or str(inter.get(key)) == val):
			return inter
	return null


## Deadline Mall gate + spawns on the navmesh, charge-smashed props, the Explosive Crossbow armory, the rip-saw trap.
func _mall_and_traps(fails: Array[String]) -> void:
	gm.clear_zombies()
	await _phys(3)
	var w: WorldBuilder = gm.world
	p.god_mode = true
	# Gate: unlocks, drops its collider, opens all 14 mall spawns into the live spawn set
	var gate := _find_inter(InteractableObject.Kind.BREACH_GATE, "gate_id", "mall")
	if gate == null:
		fails.append("mall: security gate not found")
	else:
		gm.points = 5000
		var gmsg := gate.interact(gm, p)
		var opened := 0
		for sp: Vector3 in w.mall_spawns:
			if w.spawn_points.has(sp):
				opened += 1
		print("MALL gate -> ", gmsg, " activated=", gate.activated, " layer=", gate.collision_layer, " spawns_open=", opened, "/", w.mall_spawns.size())
		if not gate.activated or gate.collision_layer != 0:
			fails.append("mall: security gate did not unlock")
		if w.mall_spawns.size() != 14 or opened != 14:
			fails.append("mall: expected 14 mall spawns opened, got %d/%d" % [opened, w.mall_spawns.size()])
	# Navmesh: every mall spawn reaches the atrium floor, the upper gallery and the asylum lobby
	if ZombieAI.nav_enabled and w.mall_group:
		var map := ZombieAI.nav_map
		var mx := w.mall_group.global_transform
		var mtargets := {"mall atrium": mx * Vector3(0.0, 0.05, 18.0), "mall gallery": mx * Vector3(13.5, 4.42, 0.0),
			"mall storefront": mx * Vector3(-20.5, 0.05, 12.8), "lobby": Vector3(-1.2, 0.05, 3.6)}
		for tn in mtargets.keys():
			var want: Vector3 = mtargets[tn]
			var tp := NavigationServer3D.map_get_closest_point(map, want)
			if Vector2(tp.x - want.x, tp.z - want.z).length() > 1.5 or absf(tp.y - want.y) > 0.9:
				fails.append("mall nav: no navmesh at the %s (want %s, nearest %s)" % [tn, str(want), str(tp)])
				continue
			var unreachable := 0
			for sp: Vector3 in w.mall_spawns:
				var path := NavigationServer3D.map_get_path(map, sp, tp, true)
				var ok := path.size() >= 2
				if ok:
					var last := path[path.size() - 1]
					ok = Vector2(last.x - tp.x, last.z - tp.z).length() < 2.2 and absf(last.y - tp.y) < 1.6 and Vector2(path[0].x - sp.x, path[0].z - sp.z).length() < 2.0
				if not ok:
					unreachable += 1
			print("MALL NAV ", tn, " unreachable_spawns=", unreachable, "/", w.mall_spawns.size())
			if unreachable > 0:
				fails.append("mall nav: %d mall spawns cannot reach the %s" % [unreachable, tn])
	elif not ZombieAI.nav_enabled:
		fails.append("mall nav: navigation mesh not loaded")
	# Breakable mall props: count them, smash one directly and one with a charging Butcher's body
	var mall_props: Array[DestructibleProp] = []
	for n in get_nodes_in_group("destructible_props"):
		if n is DestructibleProp and w.mall_group and w.mall_group.is_ancestor_of(n) and not (n as DestructibleProp).is_broken:
			mall_props.append(n as DestructibleProp)
	print("MALL breakable_props=", mall_props.size())
	if mall_props.size() < 40:
		fails.append("mall: expected 40+ breakable props, found %d" % mall_props.size())
	if mall_props.size() >= 2:
		var pa := mall_props[0]
		var smashed_a := pa.smash_by_charge(pa.center_global() + Vector3(0.0, 0.0, 0.4), 1.4, Vector3(0.0, 0.0, -1.0))
		var pb := mall_props[mall_props.size() - 1]
		var cz := gm.spawn_zombie_at(pb.center_global() - Vector3(0.0, pb.center_global().y - pb.global_position.y, 0.0) + Vector3(0.0, 0.1, 0.9), ZombieAI.Variant.BUTCHER, PI, false)
		cz.move_speed = 0.0
		cz.attack_cd = 999.0
		await _phys(3)
		cz._smash_cd = 0.0
		cz._smash_props(pb.center_global() - cz.global_position, 2.6)
		await _phys(2)
		print("MALL smash direct=", smashed_a, " broken=", pa.is_broken, " charge_body broken=", pb.is_broken, " (", pb.name, ")")
		if not smashed_a or not pa.is_broken:
			fails.append("mall: smash_by_charge did not shatter %s" % pa.name)
		if not pb.is_broken:
			fails.append("mall: a charging body did not smash %s" % pb.name)
		gm.clear_zombies()
		await _phys(3)
	# Explosive Crossbow armory wall-buy
	var xbow := _find_inter(InteractableObject.Kind.WALL_BUY, "wall_buy_id", "explosive_crossbow")
	if xbow == null:
		fails.append("mall: Explosive Crossbow armory mount not found")
	else:
		gm.points = 5000
		var xmsg := xbow.interact(gm, p)
		await _phys(4)
		print("MALL armory -> ", xmsg, " weapon=", p.current_weapon, " explosive=", p.has_attachment(15, "explosive_bolts"), " mag=", p.ammo_in_mag[15])
		if p.current_weapon != 15 or not p.has_attachment(15, "explosive_bolts") or p.ammo_in_mag[15] <= 0:
			fails.append("mall: armory did not equip the Explosive Crossbow (weapon 15 + explosive_bolts)")
	# Rip-saw trap: activate, shreds a zombie in the chute, then cools down and re-arms
	var saw := _find_inter(InteractableObject.Kind.TRAP, "trap_type", "sawblade")
	if saw == null:
		fails.append("saw trap not found")
	else:
		var fxp := saw.trap_fx_node.global_position if (saw.trap_fx_node and is_instance_valid(saw.trap_fx_node)) else saw.trap_zone_center
		var vic := _dummy(fxp - Vector3(0.0, 0.9, 0.0), 400.0)
		vic.global_position = fxp - Vector3(0.0, 0.9, 0.0)
		await _phys(2)
		gm.points = 5000
		var smsg := saw.interact(gm, p)
		var sparks_on := false
		for sp in saw.trap_sparks:
			sparks_on = sparks_on or sp.emitting
		var hp_v0 := vic.health
		await _phys(45)
		var hurt := (not is_instance_valid(vic)) or vic.dead or vic.health < hp_v0
		var was_active := saw.trap_state == InteractableObject.TrapState.ACTIVE
		saw.trap_timer = 0.02
		await _phys(4)
		var cooled := saw.trap_state == InteractableObject.TrapState.COOLDOWN
		var sparks_off := true
		for sp in saw.trap_sparks:
			sparks_off = sparks_off and not sp.emitting
		saw.trap_timer = 0.02
		await _phys(4)
		print("SAW TRAP -> ", smsg, " active=", was_active, " sparks=", saw.trap_sparks.size(), " emitting=", sparks_on, " victim_hurt=", hurt, " cooldown=", cooled, " sparks_off=", sparks_off, " ready=", saw.trap_state == InteractableObject.TrapState.READY)
		if not was_active or not hurt:
			fails.append("saw trap did not activate and shred a zombie in the chute")
		if saw.trap_sparks.size() > 0 and (not sparks_on or not sparks_off):
			fails.append("saw trap spark shower did not follow the active state")
		if not cooled or saw.trap_state != InteractableObject.TrapState.READY:
			fails.append("saw trap did not cool down and re-arm")
		gm.clear_zombies()
		await _phys(3)


## Tailored workbench paths (no red dot on the sawed-off) and sticky explosive broadheads vs a riot shield.
func _tailored_upgrades(fails: Array[String]) -> void:
	gm.clear_zombies()
	await _phys(3)
	p.god_mode = true
	_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
	var path11 := PlayerBodycam.get_upgrade_path(11)
	print("UPGRADE path sawed-off=", path11, " M870=", PlayerBodycam.get_upgrade_path(2), " G17=", PlayerBodycam.get_upgrade_path(0), " xbow=", PlayerBodycam.get_upgrade_path(15))
	if path11.has("optic"):
		fails.append("sawed-off upgrade path offers an optic")
	for need in ["speed_loader", "choke", "dragons_breath", "ap_flechette"]:
		if not path11.has(need):
			fails.append("sawed-off upgrade path is missing %s" % need)
	# Walk the real bench: MK-II, then every tailored step, collecting what it installs and prompts
	var bench := _find_inter(InteractableObject.Kind.UPGRADE_BENCH)
	if bench == null:
		fails.append("upgrade bench not found")
	else:
		bench.activated = true
		p.acquire_weapon(11, true)
		await _phys(4)
		var installed: Array[String] = []
		var prompts: Array[String] = []
		for _i in range(7):
			gm.points = 9000
			prompts.append(bench.get_prompt(gm.points, p))
			var bmsg := bench.interact(gm, p)
			prompts.append(bmsg)
		for id: String in ["optic", "suppressor", "ext_mag", "speed_loader", "choke", "dragons_breath", "ap_flechette"]:
			if p.has_attachment(11, id):
				installed.append(id)
		var all_text := " | ".join(prompts)
		print("UPGRADE bench sawed-off mk2=", p.is_weapon_upgraded(11), " installed=", installed, " detail=", bench.get_prompt_detail(p))
		print("UPGRADE bench prompts: ", all_text)
		if not p.is_weapon_upgraded(11):
			fails.append("bench did not MK-II the sawed-off")
		if installed.has("optic") or "RED-DOT" in all_text:
			fails.append("bench offered / installed a red dot on the sawed-off")
		for need in ["speed_loader", "choke", "dragons_breath", "ap_flechette"]:
			if not installed.has(need):
				fails.append("bench did not install %s on the sawed-off" % need)
		if p.get_next_workbench_upgrade(11) != "":
			fails.append("sawed-off path not complete after the bench walk")
		var bad := p.buy_attachment(11, "optic")
		if bool(bad.get("ok", false)):
			fails.append("buy_attachment accepted an optic on the sawed-off")
	# Sticky explosive broadhead: fire the real bolt at a guarding Shield Trooper and let the fuse run
	p.acquire_weapon(15, true)
	if not p.has_attachment(15, "explosive_bolts"):
		p.add_attachment(15, "explosive_bolts")
	p.ammo_in_mag[15] = maxi(1, p.ammo_in_mag[15])
	await _phys(4)
	var st := gm.spawn_zombie_at(Vector3(0.0, 0.05, -1.5), ZombieAI.Variant.SHIELD_TROOPER, 0.0, false)
	st.move_speed = 0.0
	st.attack_cd = 999.0
	await _phys(50)
	_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
	var aim := st.global_position + Vector3(0.0, 1.15, 0.0) - p.camera.global_position
	p.pitch = atan2(aim.y, Vector2(aim.x, aim.z).length())
	if p.head:
		p.head.rotation.x = p.pitch
	await _phys(2)
	var n0 := p._arrows.size()
	p._fire_bow_arrow(1.0, 15)
	var stuck := false
	var detonated := false
	for _f in range(150):
		await _phys(1)
		for a: Dictionary in p._arrows:
			if bool(a.get("explosive", false)) and bool(a.get("stuck", false)):
				stuck = true
		if stuck and p._arrows.size() <= n0:
			detonated = true
			break
	var st_dead := not is_instance_valid(st) or st.dead
	var st_broken := is_instance_valid(st) and st._shield_broken
	print("XBOW explosive bolt stuck=", stuck, " detonated=", detonated, " trooper_dead=", st_dead, " shield_broken=", st_broken)
	if not stuck or not detonated:
		fails.append("explosive broadhead did not stick and detonate")
	if not st_dead and not st_broken:
		fails.append("explosive broadhead neither killed the Shield Trooper nor shattered its shield")
	# break_shield() is the public hook the detonation uses
	var st2 := gm.spawn_zombie_at(Vector3(2.0, 0.05, -1.5), ZombieAI.Variant.SHIELD_TROOPER, 0.0, false)
	st2.move_speed = 0.0
	await _phys(3)
	st2.break_shield()
	if not st2._shield_broken:
		fails.append("ZombieAI.break_shield() did not shatter the riot shield")
	gm.clear_zombies()
	await _phys(3)


## Helmets, riot shield, leg-shot balance, Hellhound, Ravager, late-wave scaling.
func _new_enemies(fails: Array[String]) -> void:
	gm.clear_zombies()
	await _phys(3)
	p.god_mode = true
	_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
	# Helmet HP per variant (wave 1, unscaled)
	var want_helm := {ZombieAI.Variant.TACTICAL_SOLDIER: 55.0, ZombieAI.Variant.SHIELD_TROOPER: 85.0, ZombieAI.Variant.BRUISER: 150.0, ZombieAI.Variant.SIEGE_BRUTE: 180.0}
	gm.wave = 1
	for v in want_helm.keys():
		var hz := gm.spawn_zombie_at(Vector3(-3.0, 0.05, -4.0), v, 0.0, false)
		await _phys(2)
		print("HELMET ", ZombieAI.Variant.keys()[v], " hp=", hz._helmet_hp, " kit=", hz._kit_parts.size())
		if (v == ZombieAI.Variant.TACTICAL_SOLDIER or hz._kit_parts.size() > 0) and absf(hz._helmet_hp - float(want_helm[v])) > 0.5:
			fails.append("%s helmet HP is %.1f, expected %.1f" % [ZombieAI.Variant.keys()[v], hz._helmet_hp, float(want_helm[v])])
		gm.clear_zombies()
		await _phys(2)
	# Helmet knock-off: headshots are soaked until the helmet breaks, then a headshot is lethal
	var hs := gm.spawn_zombie_at(Vector3(0.0, 0.05, -2.0), ZombieAI.Variant.TACTICAL_SOLDIER, 0.0, false)
	hs.move_speed = 0.0
	hs.attack_cd = 999.0
	await _phys(3)
	var r1 := hs.apply_shot([{"zone": "HEAD", "pos": hs.face_focus_position(), "dir": Vector3(0, 0, -1), "dmg": 34.0, "dist": 5.0}], 0)
	var first_soaked := not hs.dead and not bool(r1.get("headshot", false))
	var shots := 1
	while is_instance_valid(hs) and not hs.dead and not hs._helmet_knocked and shots < 8:
		hs.health = hs.max_health
		hs.apply_shot([{"zone": "HEAD", "pos": hs.face_focus_position(), "dir": Vector3(0, 0, -1), "dmg": 34.0, "dist": 5.0}], 0)
		shots += 1
	var knocked := is_instance_valid(hs) and hs._helmet_knocked
	await _phys(2)
	var r_kill := hs.apply_shot([{"zone": "HEAD", "pos": hs.face_focus_position(), "dir": Vector3(0, 0, -1), "dmg": 60.0, "dist": 5.0}], 0) if (is_instance_valid(hs) and not hs.dead) else {}
	print("HELMET knock-off first_soaked=", first_soaked, " shots_to_knock=", shots, " knocked=", knocked, " bare_headshot=", r_kill.get("headshot", false), " killed=", r_kill.get("killed", false))
	if not first_soaked:
		fails.append("helmet did not soak the first headshot")
	if not knocked:
		fails.append("helmet never knocked off")
	if not bool(r_kill.get("headshot", false)):
		fails.append("bare head did not take a full headshot after the helmet came off")
	gm.clear_zombies()
	await _phys(3)
	# Riot shield blocks a frontal chest shot. Deadshot (bought in section 4) makes every round AP, so it is lifted
	# here to measure plain vs "armor_pierce" shield damage.
	var had_deadshot := p.perks.has("deadshot")
	p.perks.erase("deadshot")
	var sh := gm.spawn_zombie_at(Vector3(0.0, 0.05, -2.0), ZombieAI.Variant.SHIELD_TROOPER, 0.0, false)
	sh.move_speed = 0.0
	sh.attack_cd = 999.0
	await _phys(50)
	var sh_hp := sh.health
	var sh_hp0_shield := sh._shield_hp
	var rs := sh.apply_shot([{"zone": "CHEST", "pos": sh.global_position + Vector3(0, 1.2, 0.3), "dir": Vector3(0, 0, -1), "dmg": 40.0, "dist": 6.0}], 1)
	print("SHIELD frontal shield_hit=", rs.get("shield_hit", false), " hp_loss=", snappedf(sh_hp - sh.health, 0.1), " guard=", snappedf(sh._shield_guard, 0.01), " shield_hp=", sh._shield_hp)
	if not bool(rs.get("shield_hit", false)) or sh.health < sh_hp - 0.01:
		fails.append("riot shield did not block a frontal chest shot")
	var sp_hp := sh._shield_hp
	sh.apply_shot([{"zone": "CHEST", "pos": sh.global_position + Vector3(0, 1.2, 0.3), "dir": Vector3(0, 0, -1), "dmg": 40.0, "dist": 6.0, "armor_pierce": 1.55}], 1)
	print("SHIELD armor_pierce shot shield_dmg=", snappedf(sp_hp - sh._shield_hp, 0.1), " (plain 40)")
	if sp_hp - sh._shield_hp < 40.0 * 1.3:
		fails.append("\"armor_pierce\" hit did not shred the riot shield faster")
	if absf((sh_hp0_shield - sp_hp) - 40.0) > 0.5:
		fails.append("plain shot shield damage %.1f, expected 40 (AP leaking into plain rounds)" % (sh_hp0_shield - sp_hp))
	if had_deadshot:
		p.perks["deadshot"] = true
	gm.clear_zombies()
	await _phys(3)
	# Leg-shot balance: one rifle round to the leg never severs it or drops a crawler
	var lz := gm.spawn_zombie_at(Vector3(0.0, 0.05, -2.0), ZombieAI.Variant.TACTICAL_SOLDIER, 0.0, false)
	lz.move_speed = 0.0
	await _phys(3)
	lz.apply_shot([{"zone": "LEG_L", "pos": lz.global_position + Vector3(0, 0.5, 0), "dir": Vector3(0, 0, -1), "dmg": 78.0, "dist": 8.0}], 1)
	print("LEGSHOT one 78-dmg round: crawler=", lz.is_crawler, " severed=", lz.dismembered.has("LEG_L"), " dead=", lz.dead)
	if lz.is_crawler or lz.dismembered.has("LEG_L"):
		fails.append("a single leg shot severed / crippled the zombie")
	gm.clear_zombies()
	await _phys(3)
	# Hellhound: articulated quadruped spawns, closes distance, bites
	var hd := gm.spawn_zombie_at(Vector3(0.5, 0.05, -8.0), ZombieAI.Variant.HELLHOUND, 0.0, false)
	p.god_mode = false
	p.health = p.max_health
	await _phys(2)
	var d0 := hd.global_position.distance_to(p.global_position)
	var hp_p := p.health
	var min_d := d0
	for _k in range(6):
		await _phys(60)
		p.health = maxf(p.health, 60.0)
		if is_instance_valid(hd):
			min_d = minf(min_d, hd.global_position.distance_to(p.global_position))
		if p.grabbed_by != null:
			for _s in range(5):
				p.struggle_against_grab()
	var bit := p.health < hp_p or p.damage_taken_total > 0.0
	p.god_mode = true
	var hound_ok := true
	for nn in ["Body", "Head", "Jaw"]:
		hound_ok = hound_ok and hd._hound_nodes.has(nn)
	print("HELLHOUND nodes=", hd._hound_nodes.size(), " start_dist=", snappedf(d0, 0.1), " closest=", snappedf(min_d, 0.1), " damaged_player=", bit)
	if not hound_ok or hd._hound_nodes.size() < 8:
		fails.append("Hellhound quadruped rig incomplete (%d nodes)" % hd._hound_nodes.size())
	if min_d > 2.5:
		fails.append("Hellhound never closed on the player")
	if not bit:
		fails.append("Hellhound never damaged the player")
	gm.clear_zombies()
	await _phys(3)
	# Ravager boss: kit bolted on, boss stats
	var rv := gm.spawn_zombie_at(Vector3(0.0, 0.05, -6.0), ZombieAI.Variant.TACTICAL_SOLDIER, 0.0, false)
	var kit0 := rv._kit_parts.size()
	rv.make_boss_ravager()
	await _phys(3)
	var rv_parts: Array = []
	for k in rv._kit_parts.keys():
		rv_parts.append(str(k))
	print("RAVAGER boss=", rv.is_boss, " arche=", rv.boss_archetype, " hp=", rv.max_health, " scale=", rv.rig_root.scale.x, " kit_parts=", rv._kit_parts.size() - kit0, " ", rv_parts)
	if not rv.is_boss or rv.boss_archetype != "ravager" or rv._kit_parts.size() - kit0 < 3:
		fails.append("Ravager boss did not spawn with its kit")
	gm.clear_zombies()
	await _phys(3)
	# Progressive wave scaling
	gm.wave = 1
	var w1 := gm.spawn_zombie_at(Vector3(-2.0, 0.05, -6.0), ZombieAI.Variant.ASYLUM_PATIENT, 0.0, false)
	var hp1 := w1.max_health
	gm.wave = 12
	var w12 := gm.spawn_zombie_at(Vector3(2.0, 0.05, -6.0), ZombieAI.Variant.ASYLUM_PATIENT, 0.0, false)
	var hp12 := w12.max_health
	gm.wave = 1
	print("WAVE SCALING patient hp wave1=", hp1, " wave12=", hp12, " k=", snappedf(hp12 / maxf(hp1, 1.0), 0.01))
	if hp12 < hp1 * 1.5:
		fails.append("late-wave scaling too weak (wave 12 hp %.0f vs wave 1 %.0f)" % [hp12, hp1])
	gm.clear_zombies()
	await _phys(3)


## Swarm stress: 32 (Forward+) / 22 (Compatibility) concurrent mixed zombies chasing the player for 60 frames.
func _swarm_stress(fails: Array[String]) -> void:
	gm.clear_zombies()
	await _phys(4)
	p.god_mode = true
	var compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var count := 22 if compat else 32
	var w: WorldBuilder = gm.world
	# The open mall concourse: player at the entrance, the pack spread from 4 m to ~40 m (exercises distance LOD)
	var mx := w.mall_group.global_transform if w.mall_group else Transform3D(Basis.IDENTITY, Vector3(0, 0, -40))
	_place_player(mx * Vector3(0.0, 0.05, 20.0), 0.0)
	var mix := [ZombieAI.Variant.TACTICAL_SOLDIER, ZombieAI.Variant.ASYLUM_PATIENT, ZombieAI.Variant.RUNNER, ZombieAI.Variant.HELLHOUND,
		ZombieAI.Variant.SHIELD_TROOPER, ZombieAI.Variant.TACTICAL_SOLDIER, ZombieAI.Variant.RUNNER, ZombieAI.Variant.BRUISER,
		ZombieAI.Variant.ASYLUM_PATIENT, ZombieAI.Variant.SIEGE_BRUTE, ZombieAI.Variant.HELLHOUND, ZombieAI.Variant.BUTCHER]
	var zs: Array[ZombieAI] = []
	for i in range(count):
		var row := int(floor(i / 8.0))
		var col := i % 8
		# Rows at ~6 m, ~17 m, ~29 m and ~41 m from the player: the back rows stay past the 24 m LOD ring while they run
		var lp := Vector3(-9.0 + col * 2.6, 0.05, 14.0 - row * 11.5 - (col % 2) * 2.0)
		if count < 32 and row == 2:
			lp.z -= 11.5 # Compatibility's 22: its third row takes the far slot
		var z := gm.spawn_zombie_at(mx * lp, mix[i % mix.size()], 0.0, false)
		z.health = 99999.0
		z.max_health = 99999.0
		zs.append(z)
	await _phys(10)
	await _wait(10)
	var t0 := Time.get_ticks_usec()
	var frames := 60
	var lod_seen := 0
	for _f in range(frames):
		await process_frame
		var lod_now := 0
		for zl in zs:
			if is_instance_valid(zl) and not zl.dead and zl._lod_level >= 1:
				lod_now += 1
		lod_seen = maxi(lod_seen, lod_now)
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0 / float(frames)
	var alive := 0
	var finite := 0
	var far := 0
	for z in zs:
		if is_instance_valid(z) and not z.dead:
			alive += 1
			if z.global_position.is_finite():
				finite += 1
			if z.global_position.distance_to(p.global_position) > 24.0:
				far += 1
	print("SWARM renderer=", RenderingServer.get_current_rendering_method(), " spawned=", zs.size(), " active=", gm.zombies_root.get_child_count(), " alive=", alive, " finite=", finite, " beyond24m=", far, " lod_throttled_peak=", lod_seen, " avg_ms_per_frame=", snappedf(ms, 0.01), " fps=", snappedf(1000.0 / maxf(ms, 0.001), 0.1))
	if alive < count or finite < alive:
		fails.append("swarm: %d/%d zombies alive with finite positions" % [finite, count])
	if lod_seen < 1:
		fails.append("swarm: distance-LOD throttling never engaged (%d beyond 24 m)" % far)
	gm.clear_zombies()
	_place_player(Vector3(0.0, 0.05, 4.0), 0.0)
	await _phys(4)
