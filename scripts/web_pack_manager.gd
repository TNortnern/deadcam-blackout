class_name WebPackManager
## On-demand + silent background 4-pack streamer for WebGL2 builds.
##
## Web builds partition assets losslessly with zero duplication into four content-hashed PCKs:
##   1. index.<hash>.pck        (Ultra-Slim Title-Boot: scripts, shaders, UI & Cell 04/Row arch, ~2.8-3.5 MB Br!)
##   2. pack_ch1.<hash>.pck     (Chapter 1 gameplay: zombies, shrouds, G17/Knife/Crowbar, Ch1 props, nav & audio)
##   3. pack_ch2_5.<hash>.pck   (Chapters 2-5 props, hero pieces, weapons, kits, navmeshes, snow & VO)
##   4. pack_horde.<hash>.pck   (Horde asylum, outdoor forest/mall, remaining weapons & bosses)
##
## On Desktop (Forward+ / Compatibility), every method is a zero-cost no-op returning true.
## On Web:
##   - The exact millisecond index.<hash>.pck finishes downloading, web_shell.html starts streaming pack_ch1
##     in the background while Godot boots and renders the live 60 FPS Title Screen.
##   - poll_auto_mount("ch1") mounts pack_ch1 into res:// in 1 frame the moment JS finishes staging it.
##   - Once Ch1 is ready, start_background_prefetch() silently streams pack_ch2_5 into OPFS disk cache.
##   - Entering Ch1 early, Ch2-5, or Horde Mode calls ensure_pack(), mounting prerequisites in order.

static var _mounted: Dictionary = {}
static var _prefetch_started: Dictionary = {}
static var _manifest_cache: Dictionary = {}
static var _last_poll_ms: Dictionary = {}
static var _gameplay_active_sent: int = -1


static func is_web() -> bool:
	return OS.has_feature("web") and ClassDB.class_exists("JavaScriptBridge")


## Tells the web shell whether active 3D gameplay is running so OPFS disk writes & background pack prefetches
## pause completely during live combat/movement and resume cleanly on Title / Pause / Chapter transitions!
static func set_gameplay_active(active: bool) -> void:
	if not is_web():
		return
	var flag := 1 if active else 0
	if _gameplay_active_sent == flag:
		return
	_gameplay_active_sent = flag
	JavaScriptBridge.eval(
		"window.__deadcamSetGameplayActive && window.__deadcamSetGameplayActive(%s)" % ("true" if active else "false"), true
	)


static func has_pack_manifest(pack_key: String) -> bool:
	if not is_web():
		return false
	if _manifest_cache.has(pack_key):
		return bool(_manifest_cache[pack_key])
	var res: Variant = JavaScriptBridge.eval(
		"Boolean(window.__deadcamHasPack && window.__deadcamHasPack(%s))" % JSON.stringify(pack_key), true
	)
	var has_it := bool(res)
	_manifest_cache[pack_key] = has_it
	return has_it


static func is_mounted(pack_key: String) -> bool:
	if not is_web():
		return true
	if _mounted.get(pack_key, false):
		return true
	if not has_pack_manifest(pack_key):
		# Legacy single-pack or 3-pack Web export without this key in DEADCAM_BUILD.packs
		_mounted[pack_key] = true
		return true
	return false


## Requests JS to download `pack_key` and stage it into Emscripten FS in the background (non-blocking).
static func request_background_mount(pack_key: String) -> void:
	if not is_web() or is_mounted(pack_key):
		return
	JavaScriptBridge.eval(
		"window.__deadcamRequestPack && window.__deadcamRequestPack(%s)" % JSON.stringify(pack_key), true
	)


## Non-blocking poll (throttled to 10 Hz): if JS finished staging `pack_key` into Emscripten FS, mounts it into res://.
## Returns true once mounted.
static func poll_auto_mount(pack_key: String) -> bool:
	if is_mounted(pack_key):
		return true
	var now_ms := Time.get_ticks_msec()
	var prev_ms := int(_last_poll_ms.get(pack_key, -1000))
	if now_ms - prev_ms < 100:
		return false
	_last_poll_ms[pack_key] = now_ms
	var raw_json: Variant = JavaScriptBridge.eval(
		"(window.__deadcamPackStatus ? window.__deadcamPackStatus(%s) : '')" % JSON.stringify(pack_key), true
	)
	var parsed: Variant = JSON.parse_string(str(raw_json)) if typeof(raw_json) == TYPE_STRING and str(raw_json) != "" else null
	if not (parsed is Dictionary):
		return false
	var st: Dictionary = parsed
	if str(st.get("state", "idle")) != "ready":
		return false
	var fs_path := str(st.get("path", "/packs/%s.pck" % pack_key))
	var ok := ProjectSettings.load_resource_pack(fs_path, false)
	if not ok:
		push_error("WebPackManager: auto-mount load_resource_pack failed for %s (%s)" % [pack_key, fs_path])
		return false
	_mounted[pack_key] = true
	_on_pack_mounted(pack_key)
	return true


## Quietly starts streaming a deferred pack (default: Chapters 2-5) into OPFS disk storage in the background.
static func start_background_prefetch(pack_key: String = "ch2_5") -> void:
	if _prefetch_started.get(pack_key, false) or not is_web():
		return
	_prefetch_started[pack_key] = true
	if is_mounted(pack_key):
		return
	JavaScriptBridge.eval(
		"window.__deadcamPrefetchPack && window.__deadcamPrefetchPack(%s)" % JSON.stringify(pack_key), true
	)


## Returns the prerequisite packs that must be mounted before `pack_key` (zero-duplication hierarchy).
static func _prerequisites_for(pack_key: String) -> Array[String]:
	match pack_key:
		"ch1_deep":
			return ["ch1"]
		"ch2_5":
			return ["ch1", "ch1_deep"]
		"horde":
			return ["ch1", "ch1_deep", "ch2_5"]
		_:
			return []


## Ensures `pack_key` (and every prerequisite pack) is downloaded, copied into Emscripten FS, and mounted into res://.
## `on_progress` receives (frac: float [0..1], detail: String). Returns true on success.
static func ensure_pack(tree: SceneTree, pack_key: String, on_progress: Callable = Callable()) -> bool:
	if not is_web():
		return true
	var needed: Array[String] = []
	for dep: String in _prerequisites_for(pack_key):
		if not is_mounted(dep):
			needed.append(dep)
	if not is_mounted(pack_key):
		needed.append(pack_key)
	if needed.is_empty():
		if on_progress.is_valid():
			on_progress.call(1.0, "SECTOR PACK MOUNTED")
		return true
	var count := needed.size()
	for idx in range(count):
		var k := needed[idx]
		var base_f := float(idx) / float(count)
		var span_f := 1.0 / float(count)
		var cb := Callable()
		if on_progress.is_valid():
			cb = func(f: float, det: String) -> void:
				on_progress.call(base_f + f * span_f, det)
		var ok := await _ensure_single_pack(tree, k, cb)
		if not ok:
			return false
	return true


static func _pack_label(pack_key: String) -> String:
	match pack_key:
		"ch1":
			return "CHAPTER 1"
		"ch1_deep":
			return "DEEP SECTOR"
		"ch2_5":
			return "CHAPTERS 2-5"
		"horde":
			return "HORDE SECTOR"
		_:
			return pack_key.to_upper()


static func _on_pack_mounted(pack_key: String) -> void:
	# Refresh cached audio tables when higher-tier packs mount mid-session so newly unlocked weapons/enemies
	# immediately find their WAVs without requiring a scene reload.
	# Dynamic load keeps WebPackManager zero-dependency for the ultra-slim Title-Boot PCK before pack_ch1 mounts!
	if pack_key == "ch2_5" or pack_key == "horde":
		if ResourceLoader.exists("res://scripts/zombie_ai.gd"):
			var z_scr := load("res://scripts/zombie_ai.gd") as GDScript
			if z_scr:
				z_scr.set("_extra_audio_loaded", false)
				z_scr.call("_ensure_extra_audio")
		var ml := Engine.get_main_loop()
		if ml is SceneTree:
			var root := (ml as SceneTree).root
			if root:
				for p in root.find_children("Player", "", true, false):
					if p.has_method("refresh_mounted_pack_audio"):
						p.call("refresh_mounted_pack_audio")


static func _ensure_single_pack(tree: SceneTree, pack_key: String, on_progress: Callable) -> bool:
	if is_mounted(pack_key):
		if on_progress.is_valid():
			on_progress.call(1.0, "SECTOR PACK MOUNTED")
		return true

	JavaScriptBridge.eval(
		"window.__deadcamRequestPack && window.__deadcamRequestPack(%s)" % JSON.stringify(pack_key), true
	)

	var label := _pack_label(pack_key)
	var last_detail := ""
	var last_frac := -1.0
	var start_ms := Time.get_ticks_msec()
	var last_poll_ms := -1000

	while tree != null:
		var now_ms := Time.get_ticks_msec()
		if now_ms - last_poll_ms < 60:
			await tree.process_frame
			continue
		last_poll_ms = now_ms
		var raw_json: Variant = JavaScriptBridge.eval(
			"(window.__deadcamPackStatus ? window.__deadcamPackStatus(%s) : '')" % JSON.stringify(pack_key), true
		)
		var parsed: Variant = JSON.parse_string(str(raw_json)) if typeof(raw_json) == TYPE_STRING and str(raw_json) != "" else null
		if parsed is Dictionary:
			var st: Dictionary = parsed
			var state := str(st.get("state", "idle"))
			var frac := clampf(float(st.get("frac", 0.0)), 0.0, 1.0)
			var loaded_mb := float(st.get("loaded", 0.0)) / 1000000.0
			var total_mb := float(st.get("total", 0.0)) / 1000000.0
			var rate := float(st.get("rate_mbs", 0.0))
			var from_cache := bool(st.get("from_cache", false))
			var detail := ""
			if state == "copying":
				detail = "MOUNTING %s ARCHIVE..." % label
			elif from_cache:
				detail = "%s  ·  RESTORING FROM LOCAL CACHE (%.1f / %.1f MB)" % [label, loaded_mb, total_mb]
			elif total_mb > 0.1:
				var rate_s := ("  ·  %.1f MB/s" % rate) if rate >= 0.1 else ""
				detail = "STREAMING %s  ·  %.1f / %.1f MB%s" % [label, loaded_mb, total_mb, rate_s]
			else:
				detail = "CONNECTING TO %s ARCHIVE..." % label

			if on_progress.is_valid() and (absf(frac - last_frac) >= 0.005 or detail != last_detail):
				last_frac = frac
				last_detail = detail
				on_progress.call(frac * 0.96, detail)

			if state == "ready":
				var fs_path := str(st.get("path", "/packs/%s.pck" % pack_key))
				if on_progress.is_valid():
					on_progress.call(0.98, "MOUNTING %s ASSETS..." % label)
				await tree.process_frame
				var ok := ProjectSettings.load_resource_pack(fs_path, false)
				if not ok:
					push_error("WebPackManager: load_resource_pack failed for %s (%s)" % [pack_key, fs_path])
					return false
				_mounted[pack_key] = true
				_on_pack_mounted(pack_key)
				if on_progress.is_valid():
					on_progress.call(1.0, "%s READY" % label)
				return true
			if state == "error":
				push_error("WebPackManager: failed to stream %s: %s" % [pack_key, str(st.get("error", "unknown"))])
				return false

		# Safety ceiling: 10 minutes max wait on extreme slow connections
		if Time.get_ticks_msec() - start_ms > 600000:
			push_error("WebPackManager: timed out waiting for %s" % pack_key)
			return false
		await tree.process_frame

	return false
