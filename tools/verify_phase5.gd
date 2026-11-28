extends SceneTree
## Phase 5 regression: combat depth and traversal.
##   - every zombie variant reaches and hurts a stationary player, and every attack state / special is exercised
##   - every melee weapon's light combo, charged heavy and shove connect
##   - riot visor armour, perk dispensaries and the objective tracker behave
##   - the navigation mesh links every spawn to every zone, and the sealed stair flights stay unreachable
##   - the starting staircase can be walked up and down without getting stuck or going airborne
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
	gm.points = 5000
	gm.on_generator_activated()
	var perk_ok := 0
	for inter: InteractableObject in gm.world.interactables:
		if inter.kind == InteractableObject.Kind.PERK:
			var msg := inter.interact(gm, p)
			if inter.activated:
				perk_ok += 1
			print("PERK ", inter.perk_id, " -> ", msg)
	print("PERKS tags=", p.get_perk_tags(), " max_hp=", p.max_health, " points_left=", gm.points)
	if perk_ok != 3:
		fails.append("expected 3 perks purchasable, got %d" % perk_ok)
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
		for extra in [w.sawmill_spawn_points, w.boiler_spawn_points, w.morgue_spawn_points]:
			for sp: Vector3 in extra:
				if not spawns.has(sp):
					spawns.append(sp)
		var targets := {
			"lobby": Vector3(-1.2, 0.05, 3.6), "stair landing": Vector3(-8.6, 3.6, -2.0), "tunnel": Vector3(0.0, 0.05, -18.0),
			"courtyard": Vector3(0.0, 0.2, -40.0), "boiler wing": Vector3(18.0, 0.05, 3.0), "morgue": Vector3(-30.0, 1.3, -48.0),
			"sawmill yard": Vector3(0.0, 0.6, -85.0), "sawmill shed": Vector3(17.0, 0.6, -82.0),
		}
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
	# 11-20 by weapon weight, 20% cheaper with the adrenal perk bought in section 4
	var cost_k := 0.8 if p.has_perk("adrenal") else 1.0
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
	if block_cost < 22.0 * (0.8 if p.has_perk("adrenal") else 1.0) - 0.1:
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
