class_name WebPackManager
## On-demand + silent background split-pack streamer for WebGL2 builds.
##
## Web builds partition assets losslessly into three content-hashed PCKs:
##   1. index.<hash>.pck        (Core + Chapter 1 — initial fast boot, ~20-26 MB Brotli!)
##   2. pack_ch2_5.<hash>.pck   (Chapters 2-5 props, hero pieces, weapons, kits, navmeshes & VO)
##   3. pack_horde.<hash>.pck   (Horde asylum, outdoor forest/mall, remaining weapons & bosses)
##
## On Desktop (Forward+ / Compatibility), every method is a zero-cost no-op returning true.
## On Web:
##   - Once the Title Screen / Ch1 is live, start_background_prefetch() silently streams pack_ch2_5
##     straight into the browser's OPFS disk cache (zero JS RAM overhead) while the player explores Ch1.
##   - Entering Chapters 2-5 or switching to Horde Mode calls ensure_pack(), which mounts the pack
##     into res:// via ProjectSettings.load_resource_pack("/packs/<key>.pck", false) (instant from OPFS
##     if already prefetched, or streaming from CDN with live progress updates otherwise).

static var _mounted: Dictionary = {}
static var _prefetch_started: bool = false


static func is_web() -> bool:
	return OS.has_feature("web") and ClassDB.class_exists("JavaScriptBridge")


static func has_pack_manifest(pack_key: String) -> bool:
	if not is_web():
		return false
	var res: Variant = JavaScriptBridge.eval(
		"Boolean(window.__deadcamHasPack && window.__deadcamHasPack(%s))" % JSON.stringify(pack_key), true
	)
	return bool(res)


static func is_mounted(pack_key: String) -> bool:
	if not is_web():
		return true
	if _mounted.get(pack_key, false):
		return true
	if not has_pack_manifest(pack_key):
		# Legacy single-pack Web export (no split packs in DEADCAM_BUILD.packs): everything is already in mainPack
		_mounted[pack_key] = true
		return true
	return false


## Quietly starts streaming Chapters 2-5 into OPFS disk storage once Ch1 / Title Screen is live.
static func start_background_prefetch() -> void:
	if _prefetch_started or not is_web():
		return
	_prefetch_started = true
	if is_mounted("ch2_5"):
		return
	JavaScriptBridge.eval("window.__deadcamPrefetchPack && window.__deadcamPrefetchPack('ch2_5')", true)


## Ensures `pack_key` (and any prerequisite pack) is downloaded, copied into Emscripten FS, and mounted into res://.
## `on_progress` receives (frac: float [0..1], detail: String). Returns true on success.
static func ensure_pack(tree: SceneTree, pack_key: String, on_progress: Callable = Callable()) -> bool:
	if not is_web():
		return true
	# Horde shares Ch2-5 weapons/kits/foliage (zero duplication across packs), so mount ch2_5 first.
	if pack_key == "horde" and not is_mounted("ch2_5"):
		var cb_dep := Callable()
		if on_progress.is_valid():
			cb_dep = func(f: float, det: String) -> void:
				on_progress.call(f * 0.45, det)
		var ok_dep := await _ensure_single_pack(tree, "ch2_5", cb_dep)
		if not ok_dep:
			return false
		var cb_main := Callable()
		if on_progress.is_valid():
			cb_main = func(f: float, det: String) -> void:
				on_progress.call(0.45 + f * 0.55, det)
		return await _ensure_single_pack(tree, "horde", cb_main)
	return await _ensure_single_pack(tree, pack_key, on_progress)


static func _ensure_single_pack(tree: SceneTree, pack_key: String, on_progress: Callable) -> bool:
	if is_mounted(pack_key):
		if on_progress.is_valid():
			on_progress.call(1.0, "SECTOR PACK MOUNTED")
		return true

	JavaScriptBridge.eval(
		"window.__deadcamRequestPack && window.__deadcamRequestPack(%s)" % JSON.stringify(pack_key), true
	)

	var label := "CHAPTERS 2-5" if pack_key == "ch2_5" else "HORDE SECTOR"
	var last_detail := ""
	var last_frac := -1.0
	var start_ms := Time.get_ticks_msec()

	while tree != null:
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
