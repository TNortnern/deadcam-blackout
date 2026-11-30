extends Node
class_name FeedbackManager
## In-game "Report Feedback" backend.
##  * Clean pre-pause screenshots (captured on ESC before the pause overlay draws).
##  * A rolling 30 s replay buffer: 480x270 JPEG frames at 4 fps from a tiny GPU-downscaled capture viewport
##    (async readback on Forward+, ~1.5-3 MB RAM), sliced into 10 / 20 / 30 s clips on demand.
##  * Live recording (6 fps, 60 s cap) while the game keeps running.
##  * Web build: no replay ring (no readbacks at all during play). Live recording uses the browser's own encoder
##    (canvas.captureStream + MediaRecorder -> WebM/MP4, zero glReadPixels per frame); browsers without
##    MediaRecorder fall back to the GDScript Motion-JPEG path at 3 fps.
##  * A pure-GDScript Motion-JPEG writer: RIFF AVI (MJPG + idx1) everywhere, QuickTime .mov (Photo-JPEG) on macOS so
##    the clip opens natively in QuickTime Player. Plus a crisp PNG thumbnail.
##  * Rich debug metadata and a persistent JSON ticket database: user://feedback/tickets.json + user://feedback/media/.
##  * Server sync on EVERY platform: each ticket is saved locally first (nothing is lost offline), then POSTed with its
##    media to <server>/api/feedback (serve_web.py, SQLite-backed). Desktop uses a child HTTPRequest, the web build
##    the browser's fetch(). Tickets that could not be sent (offline, old builds that never uploaded) are retried by
##    sync_pending_tickets(); a stable anonymous client_id + the local ticket id make every retry idempotent on the
##    server. Status changes are mirrored to the server, and the TICKETS tab shows the shared server queue.
##  * Server URL: DEADCAM_FEEDBACK_URL (desktop env) > player override ([feedback] server_url in
##    user://deadcam_settings.cfg) > the page origin (web) > res://feedback_server.cfg > DEFAULT_SERVER_URL.

signal live_recording_finished(result: Dictionary)
## Upload result for a local ticket id: ok = the server stored it; message = server id (WEB-0001) or the error
signal upload_finished(ticket_id: String, ok: bool, message: String)
## Merged ticket list: the shared server queue (GET /api/feedback) plus every local ticket
signal server_tickets_loaded(tickets: Array)
## A sync_pending_tickets() batch finished: sent = stored on the server, failed = still queued locally
signal sync_finished(sent: int, failed: int)
## Endpoint / connectivity / pending-count changes (see server_status())
signal server_status_changed(info: Dictionary)

const DB_DIR := "user://feedback"
const MEDIA_DIR := "user://feedback/media"
const DB_PATH := "user://feedback/tickets.json"
const CLIENT_ID_FILE := "client_id.txt"
const SETTINGS_PATH := "user://deadcam_settings.cfg"
const BUNDLED_SERVER_CFG := "res://feedback_server.cfg"
## Last-resort endpoint when feedback_server.cfg was not packed into an export
const DEFAULT_SERVER_URL := "https://objects-normally-guide-horn.trycloudflare.com"
const HTTP_TIMEOUT_S := 45.0
## No TCP/TLS connection after this long = unreachable. Godot otherwise needs ~30 s to notice a refused connection
## on Windows (45 s for "localhost"), which would stall every queued ticket behind a dead local server.
const CONNECT_TIMEOUT_S := 10.0
const RING_FPS := 4.0
const RING_SECONDS := 30
const RING_FRAMES := 120
const LIVE_FPS := 6.0
## Web: every capture is a synchronous glReadPixels (a GPU-process round trip that can freeze the browser for tens of
## milliseconds) followed by a single-threaded WASM JPEG encode, so the passive replay ring is off and live recording
## only reads back 3 frames a second, and only while the player has explicitly started a recording.
const WEB_LIVE_FPS := 3.0
const LIVE_MAX_S := 60.0
const CAP_W := 480
const CAP_H := 270
const JPG_QUALITY := 0.72
const MAX_EVENTS := 12
const STATUSES := ["open", "in_progress", "resolved"]
const CATEGORIES := ["BUG", "BALANCE", "ANIMATION", "MAP", "OTHER"]
## Web MediaRecorder: 12 fps at 1.2 Mbit/s keeps a full 60 s recording near 9 MB (server cap 25 MB)
const WEB_REC_FPS := 12
const WEB_REC_BPS := 1200000
## Web WebM mode still grabs one tiny 480x270 frame now and then for the ticket thumbnail
const WEB_THUMB_EVERY_S := 4.0
const WEB_STOP_TIMEOUT_S := 10.0
const UPLOAD_MAX_MEDIA_BYTES := 25 * 1024 * 1024
## Byte / char chunk sizes for moving media across the JS bridge: 3-byte-aligned raw slices encode to base64 pieces
## that concatenate into the exact base64 of the whole file, and 4-char-aligned base64 slices decode independently.
const JS_RAW_CHUNK := 786432
const JS_B64_CHUNK := 1048576
const JS_HELPER := """
(function () {
  if (window.__deadcamFB) return;
  var fb = { rec: null, chunks: [], b64: '', parts: [], mime: '', done: null };
  function canvasEl() { return document.getElementById('canvas') || document.querySelector('canvas'); }
  fb.recMime = function () {
    try {
      var cv = canvasEl();
      if (typeof MediaRecorder === 'undefined' || !cv || !cv.captureStream || !MediaRecorder.isTypeSupported) return '';
      var types = ['video/webm;codecs=vp8', 'video/webm;codecs=vp9', 'video/webm', 'video/mp4'];
      for (var i = 0; i < types.length; i++) { if (MediaRecorder.isTypeSupported(types[i])) return types[i]; }
    } catch (e) {}
    return '';
  };
  fb.start = function (fps, bps) {
    var mime = fb.recMime();
    if (!mime) return '';
    try {
      var stream = canvasEl().captureStream(fps);
      var r = new MediaRecorder(stream, { mimeType: mime, videoBitsPerSecond: bps });
      fb.chunks = []; fb.b64 = ''; fb.mime = mime.split(';')[0];
      r.ondataavailable = function (e) { if (e.data && e.data.size) fb.chunks.push(e.data); };
      r.onstop = function () {
        stream.getTracks().forEach(function (t) { t.stop(); });
        var blob = new Blob(fb.chunks, { type: fb.mime });
        fb.chunks = [];
        var cb = fb.done; fb.done = null;
        if (!blob.size) { if (cb) cb('', 0, 0); return; }
        var rd = new FileReader();
        rd.onload = function () {
          var s = String(rd.result); fb.b64 = s.substring(s.indexOf(',') + 1);
          if (cb) cb(fb.mime, fb.b64.length, blob.size);
        };
        rd.onerror = function () { if (cb) cb('', 0, 0); };
        rd.readAsDataURL(blob);
      };
      r.onerror = function () { try { r.stop(); } catch (e) {} };
      r.start(1000);
      fb.rec = r;
      return mime;
    } catch (e) { fb.rec = null; return ''; }
  };
  fb.stop = function (cb) {
    fb.done = cb;
    if (fb.rec && fb.rec.state !== 'inactive') { var r = fb.rec; fb.rec = null; r.stop(); return true; }
    fb.rec = null; fb.done = null; return false;
  };
  fb.chunk = function (i, n) { return fb.b64.substr(i * n, n); };
  fb.release = function () { fb.b64 = ''; };
  fb.uploadBegin = function () { fb.parts = []; };
  fb.uploadPart = function (s) { fb.parts.push(s); };
  fb.origin = function () { try { return String(window.location.origin || ''); } catch (e) { return ''; } };
  // cb(code, text): code = HTTP status, or 0 with the network error as text
  function req(method, url, body, cb) {
    var ctl = (typeof AbortController !== 'undefined') ? new AbortController() : null;
    var to = setTimeout(function () { if (ctl) ctl.abort(); }, 120000);
    var opts = { method: method, cache: 'no-store', mode: 'cors', signal: ctl ? ctl.signal : undefined };
    if (body) { opts.headers = { 'Content-Type': 'application/json' }; opts.body = body; }
    fetch(url, opts)
      .then(function (r) { return r.text().then(function (t) { return { code: r.status, text: t }; }); })
      .then(function (res) { clearTimeout(to); cb(res.code, res.text); })
      .catch(function (e) { clearTimeout(to); cb(0, String((e && e.message) || e || 'network error')); });
  }
  fb.request = function (method, url, body, cb) { req(method, url, body, cb); };
  fb.uploadSend = function (url, envelopeJson, mediaName, mediaMime, cb) {
    var body;
    try {
      body = JSON.parse(envelopeJson);
      if (fb.parts.length) { body.media_b64 = fb.parts.join(''); body.media_filename = mediaName; body.media_mime = mediaMime; }
      body = JSON.stringify(body);
    } catch (e) { fb.parts = []; cb(0, 'could not build request'); return; }
    fb.parts = [];
    req('POST', url, body, cb);
  };
  window.__deadcamFB = fb;
})();
"""

var game_manager: Node = null
## Media attached to the report currently being written ({} = none)
var pending_media: Dictionary = {}
var last_encode_ms: float = 0.0

var _ring: Array[PackedByteArray] = []
var _ring_accum: float = 0.0
var _live: bool = false
var _live_t: float = 0.0
var _live_accum: float = 0.0
var _live_frames: Array[PackedByteArray] = []
var _pre_pause_image: Image = null
var _events: Array[String] = []
var _cap_vp: SubViewport = null
var _cap_rect: TextureRect = null
var _cap_active: bool = false
var _rd: RenderingDevice = null
var _async_busy: bool = false
var _async_failed: bool = false
var _web: bool = OS.has_feature("web")
var _web_grab_pending: bool = false
var _world_tex: Texture2D = null
## Web live recording: "webm" = browser MediaRecorder, "mjpeg" = GDScript frame capture fallback
var _web_rec_mode: String = ""
var _web_thumb_jpg: PackedByteArray = PackedByteArray()
var _web_thumb_t: float = 0.0
var _web_stop_pending: bool = false
var _web_stop_wait: float = 0.0
var _web_stop_hit_cap: bool = false
var _web_stop_secs: float = 0.0
## window.__deadcamFB (JavaScriptObject) and the live JS callbacks, which must stay referenced until they fire
var _js = null
var _js_cbs: Dictionary = {}
var _js_cb_seq: int = 0
## Local storage (overridable with use_storage_dir(), e.g. by tests, so they never touch the player's tickets)
var _db_dir: String = DB_DIR
var _media_dir: String = MEDIA_DIR
var _db_path: String = DB_PATH
var _client_id: String = ""
## Server endpoint resolution cache; _url_session is an override for this run only (set_server_url)
var _url_session: String = ""
var _url_cache: Dictionary = {}
## Upload queue: local ticket ids, sent one at a time
var _queue: Array[String] = []
var _active_upload: String = ""
var _batch_running: bool = false
var _batch_sent: int = 0
var _batch_failed: int = 0
var _fetch_busy: bool = false
var _fetch_again: bool = false
## Last server ticket list (GET /api/feedback), merged with the local DB by ticket_view()
var _server_cache: Array = []
## -1 unknown, 0 unreachable, 1 reachable
var server_online: int = -1
## Server traffic: -1 = automatic, 0 = off, 1 = on. Automatic is OFF for any --script run (tools/verify_phase*.gd,
## benches, smoke harnesses submit tickets inside the real game and must never post them to the live server) and in
## deterministic / bench mode; on for real play. Tests that exercise the network set 1 explicitly.
var network_mode: int = -1
var server_last_error: String = ""


## False on the web build: the passive 4 fps replay ring would stall the browser four times a second during combat.
func replay_buffer_enabled() -> bool:
	return not _web


func live_fps() -> float:
	return WEB_LIVE_FPS if _web else LIVE_FPS


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_dirs()


## window.__deadcamFB, installed on first use (web only). null on desktop or if the JS bridge is unavailable.
func _js_fb():
	if not _web:
		return null
	if _js == null:
		JavaScriptBridge.eval(JS_HELPER, true)
		_js = JavaScriptBridge.get_interface("__deadcamFB")
	return _js


## Wraps a GDScript callable as a JS function and keeps it alive until it has fired once.
func _js_callback(fn: Callable):
	_js_cb_seq += 1
	var key := _js_cb_seq
	var wrapped := func(args: Array) -> void:
		# Run inside the engine's own frame, never re-entrantly from a browser event handler
		fn.call_deferred(args)
		_release_js_cb.call_deferred(key)
	var cb = JavaScriptBridge.create_callback(wrapped)
	_js_cbs[key] = [cb, wrapped]
	return cb


func _release_js_cb(key: int) -> void:
	_js_cbs.erase(key)


## True when this browser can record the canvas natively (MediaRecorder + captureStream).
func web_native_recording_available() -> bool:
	var fb = _js_fb()
	return fb != null and str(fb.recMime()) != ""


## Builds the 480x270 capture viewport. The world texture is drawn through the same bodycam post material the HUD
## uses, so clips carry the lens/grain look; the GPU does the downscale and the CPU only ever reads 0.5 MB.
func setup(world_tex: Texture2D, post_material: Material) -> void:
	if _cap_vp != null:
		return
	_world_tex = world_tex
	_cap_vp = SubViewport.new()
	_cap_vp.name = "FeedbackCapture"
	_cap_vp.size = Vector2i(CAP_W, CAP_H)
	_cap_vp.disable_3d = true
	_cap_vp.transparent_bg = false
	_cap_vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	_cap_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_cap_vp)
	_cap_rect = TextureRect.new()
	_cap_rect.texture = world_tex
	_cap_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cap_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_cap_rect.position = Vector2.ZERO
	_cap_rect.size = Vector2(CAP_W, CAP_H)
	_cap_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if post_material:
		_cap_rect.material = post_material
	_cap_vp.add_child(_cap_rect)
	_rd = RenderingServer.get_rendering_device()


# ---------------------------------------------------------------------------------------------------------------------
# Capture loop
# ---------------------------------------------------------------------------------------------------------------------

func _capture_possible() -> bool:
	if DisplayServer.get_name() == "headless" or _cap_vp == null:
		return false
	if game_manager == null or not is_instance_valid(game_manager):
		return false
	if bool(game_manager.get("deterministic_mode")) or bool(game_manager.get("bench_mode")):
		return false
	var pl = game_manager.get("player")
	if pl == null or not is_instance_valid(pl) or bool(pl.get("deterministic_camera")):
		return false
	return true


func _set_cap_active(on: bool) -> void:
	if _cap_active == on or _cap_vp == null:
		return
	_cap_active = on
	_cap_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


func _process(delta: float) -> void:
	if _web_stop_pending:
		# The browser encoder normally hands the file back within a frame or two; never leave the UI waiting forever
		_web_stop_wait += delta
		if _web_stop_wait >= WEB_STOP_TIMEOUT_S:
			_web_stop_pending = false
			if _js != null:
				_js.release()
			live_recording_finished.emit({"ok": false, "error": "BROWSER RECORDER DID NOT RETURN THE VIDEO"})
	var live_game := _capture_possible() and bool(game_manager.get("game_active"))
	var paused := get_tree().paused
	if not live_game or paused:
		_set_cap_active(false)
		_web_grab_pending = false
		return
	if _web:
		_process_web(delta)
		return
	_set_cap_active(true)
	if _live:
		_live_t += delta
		_live_accum += delta
		var step := 1.0 / LIVE_FPS
		if _live_accum >= step:
			_live_accum = fmod(_live_accum, step)
			_grab_frame("live")
		if _live_t >= LIVE_MAX_S:
			stop_live_recording(true)
		return
	_ring_accum += delta
	var ring_step := 1.0 / RING_FPS
	if _ring_accum >= ring_step:
		_ring_accum = fmod(_ring_accum, ring_step)
		_grab_frame("ring")


## Web capture path: the capture viewport never renders during normal play (zero readbacks, zero extra post pass).
## While a live recording runs, it renders exactly one frame per capture tick (UPDATE_ONCE) and that frame is read
## back on the next tick, so the 480x270 post pass and the readback both happen only 3 times a second.
## In WebM mode the browser records the canvas itself; this only renders + reads back one 480x270 thumbnail frame
## every few seconds.
func _process_web(delta: float) -> void:
	_set_cap_active(false)
	if not _live:
		_web_grab_pending = false
		return
	_live_t += delta
	var webm := _web_rec_mode == "webm"
	if _web_grab_pending:
		_web_grab_pending = false
		_grab_frame("thumb" if webm else "live")
	if webm:
		_web_thumb_t += delta
		if _web_thumb_t >= WEB_THUMB_EVERY_S and _cap_vp != null:
			_web_thumb_t = 0.0
			_cap_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			_web_grab_pending = true
		if _live_t >= LIVE_MAX_S:
			stop_live_recording(true)
		return
	_live_accum += delta
	var step := 1.0 / WEB_LIVE_FPS
	if _live_accum >= step and _cap_vp != null:
		_live_accum = fmod(_live_accum, step)
		_cap_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		_web_grab_pending = true
	if _live_t >= LIVE_MAX_S:
		stop_live_recording(true)


func _grab_frame(target: String) -> void:
	if _cap_vp == null:
		return
	if _rd != null and not _async_failed:
		# Forward+ / Mobile: asynchronous GPU readback, so the 4-6 fps capture never stalls the frame
		if _async_busy:
			return
		var rd_tex := RenderingServer.texture_get_rd_texture(_cap_vp.get_texture().get_rid())
		if rd_tex.is_valid():
			_async_busy = true
			if _rd.texture_get_data_async(rd_tex, 0, _on_async_frame.bind(target)) == OK:
				return
			_async_busy = false
		_async_failed = true
	# Compatibility / WebGL2: the capture target is tiny, so a synchronous read is a few hundred KB
	var img := _cap_vp.get_texture().get_image()
	if img != null and not img.is_empty():
		_store_frame(img, target)


func _on_async_frame(data: PackedByteArray, target: String) -> void:
	_async_busy = false
	if data.size() != CAP_W * CAP_H * 4:
		_async_failed = true
		return
	var img := Image.create_from_data(CAP_W, CAP_H, false, Image.FORMAT_RGBA8, data)
	_store_frame(img, target)


func _store_frame(img: Image, target: String) -> void:
	if (target == "live" or target == "thumb") and not _live:
		return
	if img.get_format() != Image.FORMAT_RGB8:
		img.convert(Image.FORMAT_RGB8)
	if img.get_width() != CAP_W or img.get_height() != CAP_H:
		img.resize(CAP_W, CAP_H, Image.INTERPOLATE_BILINEAR)
	var jpg := img.save_jpg_to_buffer(JPG_QUALITY)
	if jpg.is_empty():
		return
	if target == "live":
		_live_frames.append(jpg)
	elif target == "thumb":
		_web_thumb_jpg = jpg
	else:
		_ring.append(jpg)
		while _ring.size() > RING_FRAMES:
			_ring.pop_front()


func buffered_seconds() -> float:
	return float(_ring.size()) / RING_FPS


func clear_buffer() -> void:
	_ring.clear()
	_ring_accum = 0.0


func _grab_root_image() -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	var vp := get_viewport()
	if vp == null or vp.get_texture() == null:
		return null
	var img := vp.get_texture().get_image()
	if img == null or img.is_empty():
		return null
	if img.get_format() != Image.FORMAT_RGB8:
		img.convert(Image.FORMAT_RGB8)
	return img


## Call BEFORE the pause overlay becomes visible (ESC): keeps a clean full-resolution gameplay frame. Every pause
## replaces (or clears) the previous frame, so a screenshot can never come from an earlier pause or an earlier run.
func capture_pre_pause() -> void:
	_pre_pause_image = null
	if not _capture_possible():
		return
	_pre_pause_image = _grab_root_image()


## Call when the game resumes or the run resets: the held frame no longer matches what the player is reporting.
func invalidate_pre_pause() -> void:
	_pre_pause_image = null


## The 3D world render target on its own (no HUD, no pause overlay): the clean fallback when no pre-pause frame
## exists, e.g. Report Feedback opened from the title screen or the pre-pause readback failed.
func _grab_world_image() -> Image:
	if DisplayServer.get_name() == "headless" or _world_tex == null:
		return null
	var img := _world_tex.get_image()
	if img == null or img.is_empty():
		return null
	if img.get_format() != Image.FORMAT_RGB8:
		img.convert(Image.FORMAT_RGB8)
	return img


func _overlay_open() -> bool:
	return game_manager != null and is_instance_valid(game_manager) and game_manager.has_method("_is_any_overlay_open") and bool(game_manager.call("_is_any_overlay_open"))


# ---------------------------------------------------------------------------------------------------------------------
# Media API
# ---------------------------------------------------------------------------------------------------------------------

func capture_screenshot() -> Dictionary:
	var img: Image = null
	if _pre_pause_image != null and not _pre_pause_image.is_empty():
		img = _pre_pause_image
	elif _overlay_open() or get_tree().paused:
		# A menu is on screen: never photograph the dark pause overlay, use the clean world frame instead
		img = _grab_world_image()
	if img == null or img.is_empty():
		img = _grab_root_image()
	if img == null or img.is_empty():
		return {"ok": false, "error": "SCREENSHOT UNAVAILABLE ON THIS DISPLAY"}
	_ensure_dirs()
	var stamp := _stamp()
	var path := "%s/FB_shot_%s.png" % [_media_dir, stamp]
	var out := img.duplicate() as Image
	if out.get_width() > 1920:
		out.resize(1920, int(round(1920.0 * float(out.get_height()) / float(out.get_width()))), Image.INTERPOLATE_LANCZOS)
	if out.save_png(path) != OK:
		return {"ok": false, "error": "COULD NOT WRITE %s" % path}
	var thumb := _save_thumb(img, "%s/FB_shot_%s_thumb.png" % [_media_dir, stamp])
	var res := {"ok": true, "media_type": "screenshot", "media_path": path, "thumbnail_path": thumb,
		"clip_duration_s": 0.0, "clip_frames": 0, "width": out.get_width(), "height": out.get_height()}
	log_event("SCREENSHOT CAPTURED")
	return res


func clip_last_seconds(sec: int) -> Dictionary:
	if not replay_buffer_enabled():
		return {"ok": false, "error": "REPLAY CLIPS ARE OFF ON WEB FOR SMOOTH 60 FPS - USE SCREENSHOT OR LIVE RECORD"}
	sec = clampi(sec, 1, RING_SECONDS)
	var n := mini(_ring.size(), int(round(float(sec) * RING_FPS)))
	if n <= 0:
		return {"ok": false, "error": "NO GAMEPLAY BUFFERED YET - PLAY A FEW SECONDS FIRST"}
	var frames: Array[PackedByteArray] = _ring.slice(_ring.size() - n)
	_ensure_dirs()
	var base := "%s/FB_clip%ds_%s" % [_media_dir, sec, _stamp()]
	var t0 := Time.get_ticks_usec()
	var path := _write_video(frames, RING_FPS, base)
	last_encode_ms = float(Time.get_ticks_usec() - t0) / 1000.0
	if path == "":
		return {"ok": false, "error": "CLIP ENCODE FAILED"}
	var thumb := ""
	if _pre_pause_image != null and get_tree().paused:
		thumb = _save_thumb(_pre_pause_image, base + "_thumb.png")
	if thumb == "":
		thumb = _save_thumb_from_jpg(frames[frames.size() - 1], base + "_thumb.png")
	log_event("CLIP %ds SAVED (%d FRAMES)" % [sec, n])
	return {"ok": true, "media_type": "clip_%ds" % sec, "media_path": path, "thumbnail_path": thumb,
		"clip_duration_s": float(n) / RING_FPS, "clip_frames": n, "encode_ms": snappedf(last_encode_ms, 0.1)}


func start_live_recording() -> bool:
	if _live or _web_stop_pending or not _capture_possible():
		return false
	_web_rec_mode = ""
	if _web:
		# Browser-native capture first: smooth video, zero per-frame readbacks; MJPEG frames only as the fallback
		var fb = _js_fb()
		var mime := str(fb.start(WEB_REC_FPS, WEB_REC_BPS)) if fb != null else ""
		_web_rec_mode = "webm" if mime != "" else "mjpeg"
		_web_thumb_jpg = PackedByteArray()
		_web_thumb_t = WEB_THUMB_EVERY_S - 0.5
	_live = true
	_live_t = 0.0
	_live_accum = 1.0 / live_fps()
	_web_grab_pending = false
	_live_frames.clear()
	log_event("LIVE RECORDING STARTED%s" % (" (BROWSER VIDEO)" if _web_rec_mode == "webm" else ""))
	return true


func is_recording() -> bool:
	return _live


## True between F9 and the browser encoder handing the finished WebM back (web only, usually under a second)
func is_finishing_recording() -> bool:
	return _web_stop_pending


func live_elapsed() -> float:
	return _live_t


func stop_live_recording(hit_cap := false) -> Dictionary:
	if not _live:
		return {"ok": false, "error": "NOT RECORDING"}
	_live = false
	_web_grab_pending = false
	if _web and _web_rec_mode == "webm":
		return _stop_web_native(hit_cap)
	var rec_fps := live_fps()
	var frames: Array[PackedByteArray] = _live_frames.duplicate()
	_live_frames.clear()
	var res: Dictionary
	if frames.is_empty():
		res = {"ok": false, "error": "RECORDING TOO SHORT"}
	else:
		_ensure_dirs()
		var base := "%s/FB_live_%s" % [_media_dir, _stamp()]
		var t0 := Time.get_ticks_usec()
		var path := _write_video(frames, rec_fps, base)
		last_encode_ms = float(Time.get_ticks_usec() - t0) / 1000.0
		if path == "":
			res = {"ok": false, "error": "RECORDING ENCODE FAILED"}
		else:
			# Web: no full-canvas readback when F9 stops a recording mid-fight; the last captured frame is the thumbnail
			var shot := _grab_root_image() if not _web else null
			var thumb := _save_thumb(shot, base + "_thumb.png") if shot != null else ""
			if thumb == "":
				thumb = _save_thumb_from_jpg(frames[frames.size() - 1], base + "_thumb.png")
			res = {"ok": true, "media_type": "live_recording", "media_path": path, "thumbnail_path": thumb,
				"clip_duration_s": snappedf(float(frames.size()) / rec_fps, 0.01), "clip_frames": frames.size(),
				"encode_ms": snappedf(last_encode_ms, 0.1), "hit_cap": hit_cap}
			pending_media = res
	log_event("LIVE RECORDING STOPPED (%.1fs)" % _live_t)
	live_recording_finished.emit(res)
	return res


## Stops the browser MediaRecorder. The finished file arrives asynchronously (_on_web_video), which then emits
## live_recording_finished exactly like the MJPEG path does.
func _stop_web_native(hit_cap: bool) -> Dictionary:
	var fb = _js_fb()
	_web_stop_hit_cap = hit_cap
	_web_stop_secs = _live_t
	log_event("LIVE RECORDING STOPPED (%.1fs)" % _live_t)
	if fb == null or not bool(fb.stop(_js_callback(_on_web_video))):
		var res := {"ok": false, "error": "BROWSER RECORDER WAS NOT RUNNING"}
		live_recording_finished.emit(res)
		return res
	_web_stop_pending = true
	_web_stop_wait = 0.0
	return {"ok": true, "pending": true}


func _on_web_video(args: Array) -> void:
	if not _web_stop_pending:
		return  # timed out already
	_web_stop_pending = false
	var mime := str(args[0]) if args.size() > 0 else ""
	var b64_len := int(args[1]) if args.size() > 1 else 0
	var res: Dictionary
	if mime == "" or b64_len <= 0:
		res = {"ok": false, "error": "RECORDING TOO SHORT"}
	else:
		# Pull the base64 across the bridge in 1 MB slices (no single giant string allocation in the WASM heap)
		var bytes := PackedByteArray()
		var n := int(ceil(float(b64_len) / float(JS_B64_CHUNK)))
		for i in range(n):
			bytes.append_array(Marshalls.base64_to_raw(str(_js.chunk(i, JS_B64_CHUNK))))
		_js.release()
		var ext := ".mp4" if mime.contains("mp4") else ".webm"
		_ensure_dirs()
		var base := "%s/FB_live_%s" % [_media_dir, _stamp()]
		var path := base + ext
		var fa := FileAccess.open(path, FileAccess.WRITE)
		if bytes.is_empty() or fa == null:
			res = {"ok": false, "error": "COULD NOT SAVE THE BROWSER RECORDING"}
		else:
			fa.store_buffer(bytes)
			fa.close()
			var thumb := _save_thumb_from_jpg(_web_thumb_jpg, base + "_thumb.png") if not _web_thumb_jpg.is_empty() else ""
			res = {"ok": true, "media_type": "live_recording", "media_path": path, "thumbnail_path": thumb,
				"media_mime": mime, "media_bytes": bytes.size(), "video_codec": ext.trim_prefix(".").to_upper(),
				"clip_duration_s": snappedf(_web_stop_secs, 0.01), "clip_frames": int(round(_web_stop_secs * float(WEB_REC_FPS))),
				"encode_ms": 0.0, "hit_cap": _web_stop_hit_cap}
			pending_media = res
	_web_thumb_jpg = PackedByteArray()
	live_recording_finished.emit(res)


func load_thumbnail(path: String) -> Texture2D:
	if path == "" or not FileAccess.file_exists(path):
		return null
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		return null
	return ImageTexture.create_from_image(img)


func media_badge(media: Dictionary) -> String:
	var mt := str(media.get("media_type", "none"))
	var file := str(media.get("media_path", "")).get_file()
	match mt:
		"none":
			return "NO MEDIA ATTACHED"
		"screenshot":
			return "SCREENSHOT  ·  %dx%d  ·  %s" % [int(media.get("width", 0)), int(media.get("height", 0)), file]
		"live_recording":
			if media.has("video_codec"):
				return "LIVE REC %.1fs  ·  %s %d FPS  ·  %.1f MB  ·  %s" % [float(media.get("clip_duration_s", 0.0)), str(media["video_codec"]), WEB_REC_FPS, float(media.get("media_bytes", 0)) / 1048576.0, file]
			return "LIVE REC %.1fs  ·  %d frames  ·  %s" % [float(media.get("clip_duration_s", 0.0)), int(media.get("clip_frames", 0)), file]
	return "CLIP %ds  ·  %d frames  ·  %s" % [int(round(float(media.get("clip_duration_s", 0.0)))), int(media.get("clip_frames", 0)), file]


## Desktop: reveal the media in the OS. Web: hand the bytes to the browser as a download.
func open_media(path: String) -> bool:
	if path == "" or not FileAccess.file_exists(path):
		return false
	if OS.has_feature("web"):
		var bytes := FileAccess.get_file_as_bytes(path)
		if bytes.is_empty():
			return false
		JavaScriptBridge.download_buffer(bytes, path.get_file(), _mime_for(path))
		return true
	return OS.shell_open(ProjectSettings.globalize_path(path)) == OK


# ---------------------------------------------------------------------------------------------------------------------
# Metadata + event log
# ---------------------------------------------------------------------------------------------------------------------

func log_event(msg: String) -> void:
	var t := 0.0
	if game_manager != null and is_instance_valid(game_manager):
		t = float(game_manager.get("run_time"))
	_events.append("[%02d:%02d] %s" % [int(t / 60.0), int(t) % 60, msg])
	while _events.size() > MAX_EVENTS:
		_events.pop_front()


func recent_events() -> Array[String]:
	return _events.duplicate()


func _build_version() -> String:
	var v := str(ProjectSettings.get_setting("application/config/version", ""))
	if v == "":
		v = "dev"
	return "%s %s / Godot %s" % [str(ProjectSettings.get_setting("application/config/name", "DEADCAM")), v, str(Engine.get_version_info().get("string", "?"))]


func collect_metadata(gm: Node, player: Node) -> Dictionary:
	var md := {}
	md["timestamp_utc"] = Time.get_datetime_string_from_system(true) + "Z"
	md["build_version"] = _build_version()
	md["platform"] = OS.get_name() + (" (web)" if OS.has_feature("web") else "")
	md["renderer"] = RenderingServer.get_current_rendering_method()
	var vs := get_viewport().get_visible_rect().size if get_viewport() else Vector2.ZERO
	md["viewport"] = "%dx%d" % [int(vs.x), int(vs.y)]
	md["fps"] = int(Engine.get_frames_per_second())
	md["memory_static_mb"] = snappedf(float(OS.get_static_memory_usage()) / 1048576.0, 0.1)
	var zone := "Unknown"
	var pos := Vector3.ZERO
	if player != null and is_instance_valid(player):
		pos = (player as Node3D).global_position
		md["player_pos"] = [snappedf(pos.x, 0.01), snappedf(pos.y, 0.01), snappedf(pos.z, 0.01)]
		md["player_yaw"] = snappedf(rad_to_deg(float(player.get("yaw"))), 0.1)
		md["player_pitch"] = snappedf(rad_to_deg(float(player.get("pitch"))), 0.1)
		md["health"] = snappedf(float(player.get("health")), 0.1)
		md["max_health"] = snappedf(float(player.get("max_health")), 0.1)
		md["stamina"] = snappedf(float(player.get("stamina")), 0.1)
		var wi := int(player.get("current_weapon"))
		md["weapon_idx"] = wi
		md["weapon_name"] = str(PlayerBodycam.WEAPONS[wi]["name"]) if wi >= 0 and wi < PlayerBodycam.WEAPONS.size() else "?"
		md["melee_id"] = str(player.get("equipped_melee_id"))
		var mags: Array = player.get("ammo_in_mag")
		var res: Array = player.get("ammo_reserve")
		md["ammo_mag"] = int(mags[wi]) if wi >= 0 and wi < mags.size() else 0
		md["ammo_reserve"] = int(res[wi]) if wi >= 0 and wi < res.size() else 0
		md["perks"] = Array(player.call("get_perk_tags")) if player.has_method("get_perk_tags") else []
		md["dead"] = bool(player.get("dead"))
	if gm != null and is_instance_valid(gm):
		var w = gm.get("world")
		if w != null and is_instance_valid(w) and w.has_method("zone_name_at"):
			zone = str(w.call("zone_name_at", pos))
		md["wave"] = int(gm.get("wave"))
		md["points"] = int(gm.get("points"))
		md["kills"] = int(gm.get("kills"))
		md["run_time_s"] = snappedf(float(gm.get("run_time")), 0.1)
		md["power_on"] = bool(gm.get("power_restored"))
		md["extraction_active"] = bool(gm.get("extraction_active"))
		md["game_active"] = bool(gm.get("game_active"))
		md["quality_preset"] = int(gm.get("quality_preset"))
		if w != null and is_instance_valid(w):
			md["daylight"] = bool(w.get("daylight_mode"))
		var variants := {}
		var alive := 0
		var zr = gm.get("zombies_root")
		if zr != null and is_instance_valid(zr):
			var names: Array = ZombieAI.Variant.keys()
			for z in (zr as Node).get_children():
				if z is ZombieAI and not (z as ZombieAI).dead:
					alive += 1
					var vi := int((z as ZombieAI).variant)
					var vn: String = str(names[vi]) if vi >= 0 and vi < names.size() else str(vi)
					variants[vn] = int(variants.get(vn, 0)) + 1
		md["active_zombies"] = alive
		md["zombie_variants"] = variants
	md["zone"] = zone
	md["recent_events"] = recent_events()
	return md


func metadata_strip(md: Dictionary) -> String:
	var pos: Array = md.get("player_pos", [0, 0, 0])
	return "%s  ·  WAVE %d  ·  %s  ·  POS %.1f, %.1f, %.1f  ·  %d FPS  ·  %s" % [
		str(md.get("zone", "?")).to_upper(), int(md.get("wave", 0)), str(md.get("weapon_name", "?")),
		float(pos[0]) if pos.size() > 0 else 0.0, float(pos[1]) if pos.size() > 1 else 0.0, float(pos[2]) if pos.size() > 2 else 0.0,
		int(md.get("fps", 0)), str(md.get("renderer", "?")).to_upper()]


# ---------------------------------------------------------------------------------------------------------------------
# Ticket database
# ---------------------------------------------------------------------------------------------------------------------

func get_db_path() -> String:
	return _db_path


func _ensure_dirs() -> void:
	if not DirAccess.dir_exists_absolute(_media_dir):
		DirAccess.make_dir_recursive_absolute(_media_dir)


func _load_db() -> Array:
	if not FileAccess.file_exists(_db_path):
		return []
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(_db_path))
	return parsed if parsed is Array else []


func _save_db(arr: Array) -> bool:
	_ensure_dirs()
	# Temp file + rename, so a crash mid-write can never truncate the ticket database
	var tmp := _db_path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(arr, "  "))
	f.close()
	if DirAccess.rename_absolute(tmp, _db_path) == OK:
		return true
	var g := FileAccess.open(_db_path, FileAccess.WRITE)
	if g == null:
		return false
	g.store_string(JSON.stringify(arr, "  "))
	g.close()
	DirAccess.remove_absolute(tmp)
	return true


## Points the local ticket store at another folder (tests). Never needed in the game itself.
func use_storage_dir(dir: String) -> void:
	_db_dir = dir.trim_suffix("/")
	_media_dir = _db_dir + "/media"
	_db_path = _db_dir + "/tickets.json"
	_client_id = ""
	_ensure_dirs()


## Local tickets only (user://feedback/tickets.json).
func list_tickets() -> Array:
	return _load_db()


## What the TICKETS tab shows: the last server queue merged with every local ticket (no network round trip).
func ticket_view() -> Array:
	return _merge_server(_server_cache, false)


func network_enabled() -> bool:
	if network_mode >= 0:
		return network_mode == 1
	if _web:
		return true
	if OS.get_cmdline_args().has("--script"):
		return false
	if game_manager != null and is_instance_valid(game_manager) and (bool(game_manager.get("deterministic_mode")) or bool(game_manager.get("bench_mode"))):
		return false
	return true


func pending_count() -> int:
	var n := 0
	for t in _load_db():
		if t is Dictionary and str((t as Dictionary).get("server_upload", "")) != "sent":
			n += 1
	return n


func _find_ticket(id: String) -> Dictionary:
	for t in _load_db():
		if t is Dictionary and str((t as Dictionary).get("id", "")) == id:
			return t
	return {}


func submit_ticket(category: String, description: String, media: Dictionary = {}, metadata: Dictionary = {}) -> Dictionary:
	var arr := _load_db()
	var next := 1
	for t in arr:
		if t is Dictionary:
			var idn := str((t as Dictionary).get("id", "")).trim_prefix("FB-")
			if idn.is_valid_int():
				next = maxi(next, int(idn) + 1)
	var cat := category.to_upper()
	if not (cat in CATEGORIES):
		cat = "OTHER"
	var mt := str(media.get("media_type", "none")) if media.get("ok", true) else "none"
	var ticket := {
		"id": "FB-%04d" % next,
		"created_at_utc": Time.get_datetime_string_from_system(true) + "Z",
		"status": "open",
		"category": cat,
		"description": description.strip_edges(),
		"media_type": mt,
		"media_path": str(media.get("media_path", "")) if mt != "none" else "",
		"thumbnail_path": str(media.get("thumbnail_path", "")) if mt != "none" else "",
		"clip_duration_s": float(media.get("clip_duration_s", 0.0)) if mt != "none" else 0.0,
		"clip_frames": int(media.get("clip_frames", 0)) if mt != "none" else 0,
		"metadata": metadata,
	}
	if mt != "none" and media.has("media_mime"):
		ticket["media_mime"] = str(media["media_mime"])
	# Saved locally first on every platform; "pending" until the server answers, then "sent" or "local_only"
	var online := network_enabled()
	ticket["server_upload"] = "pending" if online else "local_only"
	if not online:
		ticket["server_error"] = "SERVER SYNC OFF FOR AUTOMATED RUNS"
	arr.append(ticket)
	var ok := _save_db(arr)
	log_event("TICKET %s SAVED" % ticket["id"])
	var out := ticket.duplicate()
	out["saved"] = ok
	out["db_path"] = _db_path
	out["uploading"] = false
	out["server_url"] = server_url()
	if ok and online:
		# A fresh report jumps the queue, ahead of any older tickets still being synced
		var tid := str(ticket["id"])
		_queue.erase(tid)
		_queue.insert(0, tid)
		_batch_running = true
		out["uploading"] = true
		_pump_queue()
	return out


# ---------------------------------------------------------------------------------------------------------------------
# Server endpoint + client identity
# ---------------------------------------------------------------------------------------------------------------------

## Stable anonymous id for this install (user://feedback/client_id.txt). With the local ticket id it lets the server
## recognise a retried upload, so a ticket is never stored twice however often it is re-sent.
func client_id() -> String:
	if _client_id != "":
		return _client_id
	var path := _db_dir + "/" + CLIENT_ID_FILE
	if FileAccess.file_exists(path):
		var s := FileAccess.get_file_as_string(path).strip_edges()
		if s.length() >= 16 and s.length() <= 64 and s.is_valid_hex_number():
			_client_id = s
			return _client_id
	_client_id = Crypto.new().generate_random_bytes(16).hex_encode()
	_ensure_dirs()
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(_client_id)
		f.close()
	return _client_id


## "https://host" from whatever a player pastes ("host", "host/", "https://host/feedback", ".../api/feedback").
static func normalize_server_url(raw: String) -> String:
	var u := raw.strip_edges()
	if u == "":
		return ""
	while u.ends_with("/"):
		u = u.trim_suffix("/")
	for tail in ["/api/feedback", "/feedback", "/index.html"]:
		if u.to_lower().ends_with(tail):
			u = u.substr(0, u.length() - tail.length())
	while u.ends_with("/"):
		u = u.trim_suffix("/")
	if not (u.begins_with("http://") or u.begins_with("https://")):
		var host := u.split("/")[0].split(":")[0]
		var local := host == "localhost" or host.is_valid_ip_address()
		u = ("http://" if local else "https://") + u
	return u


func _read_bundled_url() -> String:
	if not FileAccess.file_exists(BUNDLED_SERVER_CFG):
		return ""
	# Tolerant line parser: accepts url=https://... with or without quotes, ; or # comments, any [section]
	for line in FileAccess.get_file_as_string(BUNDLED_SERVER_CFG).split("\n"):
		var l := line.strip_edges()
		if l.begins_with("url") and l.contains("="):
			var key := l.substr(0, l.find("=")).strip_edges()
			if key == "url":
				return normalize_server_url(l.substr(l.find("=") + 1).strip_edges().trim_prefix("\"").trim_suffix("\""))
	return ""


func _read_settings_url() -> String:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) != OK:
		return ""
	return normalize_server_url(str(cf.get_value("feedback", "server_url", "")))


func _page_origin() -> String:
	if not _web:
		return ""
	var fb = _js_fb()
	var o := str(fb.origin()) if fb != null else ""
	return o if (o.begins_with("http://") or o.begins_with("https://")) else ""


## {"url", "source"}: session > env (desktop) > settings override > page origin (web) > bundled cfg > built-in default.
func server_endpoint() -> Dictionary:
	if _url_session != "":
		return {"url": _url_session, "source": "session"}
	if _url_cache.is_empty():
		var env := normalize_server_url(OS.get_environment("DEADCAM_FEEDBACK_URL")) if not _web else ""
		var user := _read_settings_url()
		var page := _page_origin()
		var bundled := _read_bundled_url()
		if env != "":
			_url_cache = {"url": env, "source": "env"}
		elif user != "":
			_url_cache = {"url": user, "source": "override"}
		elif page != "":
			_url_cache = {"url": page, "source": "page"}
		elif bundled != "":
			_url_cache = {"url": bundled, "source": "bundled"}
		else:
			_url_cache = {"url": DEFAULT_SERVER_URL, "source": "default"}
	return _url_cache


func server_url() -> String:
	return str(server_endpoint().get("url", DEFAULT_SERVER_URL))


## Points feedback at another server. persist = save it as the player's override in user://deadcam_settings.cfg
## (other settings in that file are kept). An empty url clears the override. Returns the normalised URL.
func set_server_url(url: String, persist := true) -> String:
	var n := normalize_server_url(url)
	var old := server_url()
	_url_session = n
	_url_cache = {}
	if persist:
		var cf := ConfigFile.new()
		cf.load(SETTINGS_PATH)
		if n == "":
			if cf.has_section_key("feedback", "server_url"):
				cf.erase_section_key("feedback", "server_url")
		else:
			cf.set_value("feedback", "server_url", n)
		cf.save(SETTINGS_PATH)
	if server_url() != old:
		_server_cache = []
		server_online = -1
		server_last_error = ""
		log_event("FEEDBACK SERVER -> %s" % server_url())
	_emit_status()
	return server_url()


## Everything the TICKETS tab status bar needs.
func server_status() -> Dictionary:
	var ep := server_endpoint()
	return {"url": str(ep.get("url", "")), "source": str(ep.get("source", "")), "online": server_online,
		"server_count": _server_cache.size() if server_online == 1 else -1, "pending": pending_count(),
		"syncing": _active_upload != "" or not _queue.is_empty(), "error": server_last_error}


func _emit_status() -> void:
	server_status_changed.emit(server_status())


# ---------------------------------------------------------------------------------------------------------------------
# HTTP (desktop HTTPRequest / web fetch)
# ---------------------------------------------------------------------------------------------------------------------

static func _http_result_text(result: int) -> String:
	match result:
		HTTPRequest.RESULT_CANT_CONNECT:
			return "CAN'T CONNECT TO SERVER"
		HTTPRequest.RESULT_CANT_RESOLVE:
			return "CAN'T RESOLVE SERVER HOST"
		HTTPRequest.RESULT_CONNECTION_ERROR:
			return "CONNECTION ERROR"
		HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR:
			return "TLS HANDSHAKE FAILED"
		HTTPRequest.RESULT_NO_RESPONSE:
			return "NO RESPONSE FROM SERVER"
		HTTPRequest.RESULT_TIMEOUT:
			return "SERVER TIMED OUT"
		HTTPRequest.RESULT_BODY_SIZE_LIMIT_EXCEEDED:
			return "RESPONSE TOO LARGE"
		HTTPRequest.RESULT_REDIRECT_LIMIT_REACHED:
			return "TOO MANY REDIRECTS"
		HTTPRequest.RESULT_REQUEST_FAILED:
			return "REQUEST FAILED"
	return "NETWORK ERROR %d" % result


## One JSON request. cb(code: int, text: String, err: String): code = HTTP status, or 0 with err saying why no answer
## arrived. Always asynchronous. Desktop: a throwaway child HTTPRequest (no threads; it inherits PROCESS_MODE_ALWAYS,
## so requests keep running while the game is paused in the ESC menu). Web: the browser's fetch().
func _http(method: String, url: String, body: PackedByteArray, timeout_s: float, cb: Callable) -> void:
	if _web:
		var fb = _js_fb()
		if fb == null:
			cb.call_deferred(0, "", "JS BRIDGE UNAVAILABLE")
			return
		var body_s := body.get_string_from_utf8() if not body.is_empty() else ""
		fb.request(method, url, body_s, _js_callback(func(args: Array) -> void:
			var code := int(args[0]) if args.size() > 0 else 0
			var text := str(args[1]) if args.size() > 1 else ""
			if code > 0:
				cb.call(code, text, "")
			else:
				cb.call(0, "", text.to_upper() if text != "" else "NETWORK ERROR")))
		return
	if not is_inside_tree():
		# HTTPRequest only runs inside the scene tree (e.g. called before this node was added): retry next frame
		_http.call_deferred(method, url, body, timeout_s, cb)
		return
	var req := HTTPRequest.new()
	req.use_threads = false
	req.timeout = timeout_s
	add_child(req)
	var state := {"done": false}
	req.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, resp: PackedByteArray) -> void:
		if state["done"]:
			return
		state["done"] = true
		req.queue_free()
		if result != HTTPRequest.RESULT_SUCCESS:
			cb.call(0, "", _http_result_text(result))
		else:
			cb.call(code, resp.get_string_from_utf8(), ""))
	# By instance id: capturing the node itself would make this lambda reference a freed object after completion
	var req_id := req.get_instance_id()
	get_tree().create_timer(CONNECT_TIMEOUT_S, true).timeout.connect(func() -> void:
		var live := instance_from_id(req_id) as HTTPRequest
		if state["done"] or live == null:
			return
		var hs := live.get_http_client_status()
		if hs == HTTPClient.STATUS_RESOLVING or hs == HTTPClient.STATUS_CONNECTING:
			state["done"] = true
			live.cancel_request()
			live.queue_free()
			cb.call(0, "", "CAN'T CONNECT TO SERVER (NO ANSWER IN %d s)" % int(CONNECT_TIMEOUT_S)))
	var headers := PackedStringArray(["Accept: application/json", "User-Agent: DEADCAM-Feedback/1.0 (%s)" % OS.get_name()])
	var err: int
	if method == "POST":
		headers.append("Content-Type: application/json")
		err = req.request_raw(url, headers, HTTPClient.METHOD_POST, body)
	else:
		err = req.request(url, headers, HTTPClient.METHOD_GET)
	if err != OK:
		req.queue_free()
		cb.call_deferred(0, "", "INVALID SERVER URL" if err == ERR_INVALID_PARAMETER else "REQUEST FAILED TO START (%s)" % error_string(err))


static func _server_error(code: int, text: String, err: String) -> String:
	if code <= 0:
		return err if err != "" else "OFFLINE"
	var parsed = JSON.parse_string(text) if text != "" else null
	if parsed is Dictionary and str((parsed as Dictionary).get("error", "")) != "":
		return "HTTP %d: %s" % [code, str((parsed as Dictionary)["error"])]
	return "HTTP %d" % code


# ---------------------------------------------------------------------------------------------------------------------
# Upload queue
# ---------------------------------------------------------------------------------------------------------------------

## Queues every local ticket the server does not have yet (server_upload != "sent": failed uploads, interrupted ones,
## and "local" tickets from older desktop builds that never uploaded) and sends them one by one. Also re-pushes status
## changes that never reached the server. Returns how many tickets are now waiting or uploading.
func sync_pending_tickets() -> int:
	if not network_enabled():
		return 0
	var arr := _load_db()
	var dirty := false
	for t in arr:
		if not (t is Dictionary):
			continue
		var d: Dictionary = t
		var id := str(d.get("id", ""))
		if id == "":
			continue
		if str(d.get("server_upload", "")) != "sent":
			if id != _active_upload and not (id in _queue):
				_queue.append(id)
				d["server_upload"] = "pending"
				dirty = true
		elif str(d.get("status_sync", "")) != "" and str(d.get("server_id", "")) != "":
			_push_status(id, str(d["server_id"]), str(d.get("status", "open")))
	if dirty:
		_save_db(arr)
	var waiting := _queue.size() + (1 if _active_upload != "" else 0)
	if waiting > 0:
		_batch_running = true
		log_event("SYNCING %d FEEDBACK TICKET%s" % [waiting, "" if waiting == 1 else "S"])
	_pump_queue()
	_emit_status()
	return waiting


func is_syncing() -> bool:
	return _active_upload != "" or not _queue.is_empty()


func _pump_queue() -> void:
	if _active_upload != "":
		return
	while not _queue.is_empty():
		var id: String = _queue.pop_front()
		var t := _find_ticket(id)
		if t.is_empty() or str(t.get("server_upload", "")) == "sent":
			continue
		_active_upload = id
		_emit_status()
		if _web:
			_web_upload(t)
		else:
			_desktop_upload(t)
		return
	if _batch_running:
		_batch_running = false
		var sent := _batch_sent
		var failed := _batch_failed
		_batch_sent = 0
		_batch_failed = 0
		_emit_status()
		sync_finished.emit(sent, failed)
		fetch_server_tickets()


## The JSON body for POST /api/feedback, without media_b64 (added by the platform uploader). Local-only fields
## (absolute user:// paths, upload bookkeeping) stay on this machine.
func _upload_envelope(ticket: Dictionary, note: String) -> Dictionary:
	var head := ticket.duplicate(true)
	for k in ["server_upload", "server_error", "server_id", "server_url", "media_path", "thumbnail_path", "status_sync", "sent_at_utc"]:
		head.erase(k)
	head["upload_note"] = note
	var md: Dictionary = ticket.get("metadata", {}) if ticket.get("metadata", {}) is Dictionary else {}
	var env := {
		"ticket": head,
		"client_id": client_id(),
		"local_id": str(ticket.get("id", "")),
		"client_platform": str(md.get("platform", "Web" if _web else OS.get_name())),
		"renderer": str(md.get("renderer", RenderingServer.get_current_rendering_method())),
	}
	var thumb_path := str(ticket.get("thumbnail_path", ""))
	if thumb_path != "" and FileAccess.file_exists(thumb_path):
		var tb := FileAccess.get_file_as_bytes(thumb_path)
		if not tb.is_empty() and tb.size() <= 2 * 1024 * 1024:
			env["thumb_b64"] = Marshalls.raw_to_base64(tb)
	return env


## Media bytes for an upload (empty if none / missing / over the server cap) and the note explaining a skip.
func _upload_media(ticket: Dictionary) -> Array:
	var media_path := str(ticket.get("media_path", ""))
	if media_path == "":
		return [PackedByteArray(), ""]
	if not FileAccess.file_exists(media_path):
		return [PackedByteArray(), "MEDIA FILE MISSING ON CLIENT"]
	var bytes := FileAccess.get_file_as_bytes(media_path)
	if bytes.size() > UPLOAD_MAX_MEDIA_BYTES:
		return [PackedByteArray(), "MEDIA OVER %d MB KEPT LOCAL" % (UPLOAD_MAX_MEDIA_BYTES >> 20)]
	return [bytes, ""]


## Desktop (Windows / macOS / Linux): native HTTPRequest POST of the ticket + base64 media + thumbnail.
func _desktop_upload(ticket: Dictionary) -> void:
	var local_id := str(ticket.get("id", ""))
	var media := _upload_media(ticket)
	var bytes: PackedByteArray = media[0]
	var note: String = media[1]
	var env := _upload_envelope(ticket, note)
	if not bytes.is_empty():
		var media_path := str(ticket.get("media_path", ""))
		env["media_b64"] = Marshalls.raw_to_base64(bytes)
		env["media_filename"] = media_path.get_file()
		env["media_mime"] = str(ticket.get("media_mime", _mime_for(media_path)))
	var body := JSON.stringify(env).to_utf8_buffer()
	# 45 s for a normal report; big clips get extra time at a pessimistic ~256 KB/s uplink
	var timeout := maxf(HTTP_TIMEOUT_S, HTTP_TIMEOUT_S + float(body.size()) / 262144.0)
	var url := server_url()
	log_event("TICKET %s UPLOADING" % local_id)
	_http("POST", url + "/api/feedback", body, timeout, _on_upload_response.bind(local_id, note, url))


## Web: the same request through the browser's fetch(). Media crosses the JS bridge as base64 slices.
func _web_upload(ticket: Dictionary) -> void:
	var local_id := str(ticket.get("id", ""))
	var url := server_url()
	var fb = _js_fb()
	if fb == null:
		_on_upload_response.call_deferred(0, "", "JS BRIDGE UNAVAILABLE", local_id, "", url)
		return
	var media := _upload_media(ticket)
	var bytes: PackedByteArray = media[0]
	var note: String = media[1]
	var media_path := str(ticket.get("media_path", ""))
	fb.uploadBegin()
	var off := 0
	while off < bytes.size():
		fb.uploadPart(Marshalls.raw_to_base64(bytes.slice(off, mini(off + JS_RAW_CHUNK, bytes.size()))))
		off += JS_RAW_CHUNK
	var env := _upload_envelope(ticket, note)
	var media_name := media_path.get_file() if not bytes.is_empty() else ""
	var media_mime := str(ticket.get("media_mime", _mime_for(media_path))) if not bytes.is_empty() else ""
	fb.uploadSend(url + "/api/feedback", JSON.stringify(env), media_name, media_mime, _js_callback(func(args: Array) -> void:
		var code := int(args[0]) if args.size() > 0 else 0
		var text := str(args[1]) if args.size() > 1 else ""
		_on_upload_response(code, text if code > 0 else "", "" if code > 0 else (text.to_upper() if text != "" else "NETWORK ERROR"), local_id, note, url)))
	log_event("TICKET %s UPLOADING" % local_id)


func _on_upload_response(code: int, text: String, err: String, local_id: String, note: String, url: String) -> void:
	var sid := ""
	var detail := ""
	if code == 200:
		var parsed = JSON.parse_string(text)
		if parsed is Dictionary and bool((parsed as Dictionary).get("ok", false)) and str((parsed as Dictionary).get("id", "")) != "":
			sid = str((parsed as Dictionary)["id"])
		else:
			detail = "BAD SERVER RESPONSE"
	else:
		detail = _server_error(code, text, err)
	var ok := sid != ""
	if ok:
		_update_ticket(local_id, {"server_upload": "sent", "server_id": sid, "server_error": note, "server_url": url,
			"sent_at_utc": Time.get_datetime_string_from_system(true) + "Z"})
		_batch_sent += 1
		server_online = 1
		server_last_error = ""
		log_event("TICKET %s SENT AS %s" % [local_id, sid])
	elif url != server_url():
		# The endpoint was changed while this was in flight: retry at the new one instead of giving up
		_update_ticket(local_id, {"server_upload": "pending", "server_error": ""})
		_queue.erase(local_id)
		_queue.insert(0, local_id)
	else:
		_update_ticket(local_id, {"server_upload": "local_only", "server_error": detail.substr(0, 160)})
		_batch_failed += 1
		log_event("TICKET %s NOT SENT (%s)" % [local_id, detail.substr(0, 60)])
		if code <= 0:
			# Server unreachable: the rest of the batch would only time out one by one. Keep them queued locally for
			# the next sync (startup, opening Report Feedback, SYNC NOW).
			server_online = 0
			server_last_error = detail
			if not _queue.is_empty():
				var arr := _load_db()
				for t in arr:
					if t is Dictionary and str((t as Dictionary).get("id", "")) in _queue:
						(t as Dictionary)["server_upload"] = "local_only"
						(t as Dictionary)["server_error"] = "QUEUED - SERVER UNREACHABLE (%s)" % detail.substr(0, 100)
				_save_db(arr)
				_batch_failed += _queue.size()
				_queue.clear()
	_active_upload = ""
	if ok or url == server_url():
		upload_finished.emit(local_id, ok, sid if ok else detail)
	_pump_queue()
	_emit_status()


func _update_ticket(id: String, fields: Dictionary) -> bool:
	var arr := _load_db()
	for t in arr:
		if t is Dictionary and str((t as Dictionary).get("id", "")) == id:
			(t as Dictionary).merge(fields, true)
			return _save_db(arr)
	return false


# ---------------------------------------------------------------------------------------------------------------------
# Shared server queue + status mirroring
# ---------------------------------------------------------------------------------------------------------------------

## GET <server>/api/feedback on desktop and web. Emits server_tickets_loaded(merged) on success and
## server_status_changed either way.
func fetch_server_tickets() -> void:
	if not network_enabled():
		return
	if _fetch_busy:
		_fetch_again = true
		return
	_fetch_busy = true
	var url := server_url()
	_http("GET", url + "/api/feedback", PackedByteArray(), 20.0, _on_server_list.bind(url))


func _on_server_list(code: int, text: String, err: String, url: String) -> void:
	_fetch_busy = false
	if url != server_url():
		# The endpoint changed while this was in flight: ask the new one instead
		fetch_server_tickets()
		return
	var srv: Variant = null
	if code == 200:
		var parsed = JSON.parse_string(text)
		if parsed is Dictionary and bool((parsed as Dictionary).get("ok", false)):
			srv = (parsed as Dictionary).get("tickets", [])
	if not (srv is Array):
		server_online = 0
		server_last_error = _server_error(code, text, err) if code != 200 else "BAD SERVER RESPONSE"
		_emit_status()
	else:
		server_online = 1
		server_last_error = ""
		_server_cache = srv
		var merged := _merge_server(_server_cache, true)
		_emit_status()
		server_tickets_loaded.emit(merged)
	if _fetch_again:
		_fetch_again = false
		fetch_server_tickets()


## Server tickets not matching a local one + every local ticket, oldest first. persist = write repairs to the local
## DB: newer server status for sent tickets, and local tickets the server already holds (an upload whose answer was
## lost) are marked sent.
func _merge_server(srv: Array, persist: bool) -> Array:
	var local_arr := _load_db()
	var by_sid := {}
	var by_local := {}
	for lt in local_arr:
		if lt is Dictionary:
			var d: Dictionary = lt
			if str(d.get("server_id", "")) != "":
				by_sid[str(d["server_id"])] = d
			by_local[str(d.get("id", ""))] = d
	var me := client_id()
	var dirty := false
	var merged: Array = []
	for st in srv:
		if not (st is Dictionary):
			continue
		var d: Dictionary = (st as Dictionary).duplicate(true)
		var sid := str(d.get("id", ""))
		var lt: Dictionary = by_sid.get(sid, {})
		if lt.is_empty() and str(d.get("client_id", "")) == me and by_local.has(str(d.get("local_id", ""))):
			var cand: Dictionary = by_local[str(d.get("local_id", ""))]
			if str(cand.get("server_upload", "")) != "sent" and str(cand.get("id", "")) != _active_upload:
				cand["server_upload"] = "sent"
				cand["server_id"] = sid
				cand["server_error"] = ""
				_queue.erase(str(cand.get("id", "")))
				dirty = true
				lt = cand
		if not lt.is_empty():
			var srv_status := str(d.get("status", "open"))
			if srv_status in STATUSES and str(lt.get("status", "open")) != srv_status and str(lt.get("status_sync", "")) == "":
				lt["status"] = srv_status
				dirty = true
			continue
		d["server_id"] = sid
		d["server_upload"] = "sent"
		d["server_only"] = true
		merged.append(d)
	if dirty and persist:
		_save_db(local_arr)
	merged.append_array(local_arr)
	merged.sort_custom(func(a, b) -> bool:
		return str((a as Dictionary).get("created_at_utc", "")) < str((b as Dictionary).get("created_at_utc", "")))
	return merged


## POST <server>/api/feedback/status for a sent local ticket. status_sync stays set until the server confirms, so a
## refresh never overwrites the player's newer status and the next sync re-sends it.
func _push_status(local_id: String, sid: String, new_status: String) -> void:
	if not network_enabled():
		return
	var body := JSON.stringify({"id": sid, "status": new_status, "client_id": client_id(), "local_id": local_id}).to_utf8_buffer()
	_http("POST", server_url() + "/api/feedback/status", body, 20.0, func(code: int, _text: String, err: String) -> void:
		var t := _find_ticket(local_id)
		if t.is_empty() or str(t.get("status", "")) != new_status:
			return  # changed again meanwhile; that newer request settles it
		if code == 200:
			_update_ticket(local_id, {"status_sync": ""})
		elif code == 404 or code == 400:
			_update_ticket(local_id, {"status_sync": ""})  # the server cannot take it; stop retrying
			log_event("STATUS SYNC REJECTED FOR %s (HTTP %d)" % [sid, code])
		else:
			_update_ticket(local_id, {"status_sync": "failed"})
			log_event("STATUS SYNC FAILED FOR %s (%s)" % [sid, err if err != "" else "HTTP %d" % code]))


func set_ticket_status(id: String, new_status: String) -> bool:
	if not (new_status in STATUSES):
		return false
	var arr := _load_db()
	for t in arr:
		if t is Dictionary and str((t as Dictionary).get("id", "")) == id:
			var d: Dictionary = t
			d["status"] = new_status
			var sid := str(d.get("server_id", ""))
			var mirror := sid != "" and str(d.get("server_upload", "")) == "sent" and network_enabled()
			if mirror:
				d["status_sync"] = "pending"
			var ok := _save_db(arr)
			if mirror:
				_push_status(id, sid, new_status)
			# Not sent yet: the upload carries the current status
			return ok
	# Server-only ticket (another playtester's, or from an earlier install): update it directly on the server
	if id.begins_with("WEB-") and network_enabled():
		for st in _server_cache:
			if st is Dictionary and str((st as Dictionary).get("id", "")) == id:
				(st as Dictionary)["status"] = new_status
		var body := JSON.stringify({"id": id, "status": new_status}).to_utf8_buffer()
		_http("POST", server_url() + "/api/feedback/status", body, 20.0, func(code: int, _text: String, err: String) -> void:
			if code != 200:
				log_event("STATUS SYNC FAILED FOR %s (%s)" % [id, err if err != "" else "HTTP %d" % code])
			fetch_server_tickets())
		return true
	return false


func cycle_ticket_status(id: String, current_status := "") -> String:
	for t in _load_db():
		if t is Dictionary and str((t as Dictionary).get("id", "")) == id:
			var cur := STATUSES.find(str((t as Dictionary).get("status", "open")))
			var nxt: String = STATUSES[(maxi(cur, 0) + 1) % STATUSES.size()]
			return nxt if set_ticket_status(id, nxt) else ""
	if id.begins_with("WEB-"):
		var cur2 := STATUSES.find(current_status if current_status != "" else "open")
		var nxt2: String = STATUSES[(maxi(cur2, 0) + 1) % STATUSES.size()]
		return nxt2 if set_ticket_status(id, nxt2) else ""
	return ""


## Opens a server-stored media file (another playtester's screenshot / clip) in the OS browser or a new tab.
func open_server_media(file_name: String) -> bool:
	if file_name == "":
		return false
	var url := "%s/api/feedback/media/%s" % [server_url(), file_name.uri_encode()]
	if _web:
		var win = JavaScriptBridge.get_interface("window")
		if win == null:
			return false
		win.open(url, "_blank")
		return true
	return OS.shell_open(url) == OK


func _mime_for(path: String) -> String:
	match path.get_extension().to_lower():
		"png":
			return "image/png"
		"jpg", "jpeg":
			return "image/jpeg"
		"webm":
			return "video/webm"
		"mp4":
			return "video/mp4"
		"mov":
			return "video/quicktime"
	return "video/x-msvideo"


# ---------------------------------------------------------------------------------------------------------------------
# Video + thumbnail writers (pure GDScript, no external binaries)
# ---------------------------------------------------------------------------------------------------------------------

func _stamp() -> String:
	var d := Time.get_datetime_dict_from_system(true)
	return "%04d%02d%02d_%02d%02d%02d_%03d" % [int(d["year"]), int(d["month"]), int(d["day"]), int(d["hour"]), int(d["minute"]), int(d["second"]), Time.get_ticks_msec() % 1000]


func _write_video(frames: Array[PackedByteArray], fps: float, base_path: String) -> String:
	# QuickTime Player cannot open AVI on current macOS, so Macs get the same Motion-JPEG frames in a .mov
	if OS.get_name() == "macOS":
		var mov := base_path + ".mov"
		return mov if _write_mjpeg_mov(frames, fps, CAP_W, CAP_H, mov) else ""
	var avi := base_path + ".avi"
	return avi if _write_mjpeg_avi(frames, fps, CAP_W, CAP_H, avi) else ""


func _fourcc(buf: StreamPeerBuffer, s: String) -> void:
	buf.put_data(s.to_ascii_buffer())


## RIFF AVI 1.0, one Motion-JPEG video stream ('MJPG'), '00dc' chunks and an idx1 key-frame index.
func _write_mjpeg_avi(frames: Array, fps: float, width: int, height: int, out_path: String) -> bool:
	var n := frames.size()
	if n == 0:
		return false
	var max_sz := 0
	var movi_payload := 0
	for f in frames:
		var fb: PackedByteArray = f
		max_sz = maxi(max_sz, fb.size())
		movi_payload += 8 + fb.size() + (fb.size() & 1)
	var hdrl_size := 4 + (8 + 56) + (8 + 4 + (8 + 56) + (8 + 40))
	var movi_size := 4 + movi_payload
	var idx_size := 16 * n
	var buf := StreamPeerBuffer.new()
	buf.big_endian = false
	_fourcc(buf, "RIFF")
	buf.put_u32(4 + (8 + hdrl_size) + (8 + movi_size) + (8 + idx_size))
	_fourcc(buf, "AVI ")
	_fourcc(buf, "LIST")
	buf.put_u32(hdrl_size)
	_fourcc(buf, "hdrl")
	_fourcc(buf, "avih")
	buf.put_u32(56)
	buf.put_u32(int(round(1000000.0 / fps)))     # dwMicroSecPerFrame
	buf.put_u32(int(float(max_sz) * fps))         # dwMaxBytesPerSec
	buf.put_u32(0)                                # dwPaddingGranularity
	buf.put_u32(0x10)                             # dwFlags = AVIF_HASINDEX
	buf.put_u32(n)                                # dwTotalFrames
	buf.put_u32(0)                                # dwInitialFrames
	buf.put_u32(1)                                # dwStreams
	buf.put_u32(max_sz + 8)                       # dwSuggestedBufferSize
	buf.put_u32(width)
	buf.put_u32(height)
	for _i in range(4):
		buf.put_u32(0)                            # dwReserved
	_fourcc(buf, "LIST")
	buf.put_u32(4 + (8 + 56) + (8 + 40))
	_fourcc(buf, "strl")
	_fourcc(buf, "strh")
	buf.put_u32(56)
	_fourcc(buf, "vids")
	_fourcc(buf, "MJPG")
	buf.put_u32(0)                                # dwFlags
	buf.put_u16(0)                                # wPriority
	buf.put_u16(0)                                # wLanguage
	buf.put_u32(0)                                # dwInitialFrames
	buf.put_u32(1000)                             # dwScale
	buf.put_u32(int(round(fps * 1000.0)))         # dwRate  (rate / scale = fps)
	buf.put_u32(0)                                # dwStart
	buf.put_u32(n)                                # dwLength
	buf.put_u32(max_sz + 8)                       # dwSuggestedBufferSize
	buf.put_32(-1)                                # dwQuality (default)
	buf.put_u32(0)                                # dwSampleSize
	buf.put_16(0)
	buf.put_16(0)
	buf.put_16(width)
	buf.put_16(height)                            # rcFrame
	_fourcc(buf, "strf")
	buf.put_u32(40)
	buf.put_u32(40)                               # BITMAPINFOHEADER.biSize
	buf.put_32(width)
	buf.put_32(height)
	buf.put_u16(1)                                # biPlanes
	buf.put_u16(24)                               # biBitCount
	_fourcc(buf, "MJPG")                          # biCompression
	buf.put_u32(width * height * 3)               # biSizeImage
	buf.put_32(0)
	buf.put_32(0)
	buf.put_u32(0)
	buf.put_u32(0)
	_fourcc(buf, "LIST")
	buf.put_u32(movi_size)
	var movi_pos := buf.get_position()
	_fourcc(buf, "movi")
	var offsets := PackedInt64Array()
	var sizes := PackedInt64Array()
	for f in frames:
		var fb: PackedByteArray = f
		offsets.append(buf.get_position() - movi_pos)
		sizes.append(fb.size())
		_fourcc(buf, "00dc")
		buf.put_u32(fb.size())
		buf.put_data(fb)
		if fb.size() & 1:
			buf.put_u8(0)
	_fourcc(buf, "idx1")
	buf.put_u32(idx_size)
	for i in range(n):
		_fourcc(buf, "00dc")
		buf.put_u32(0x10)                         # AVIIF_KEYFRAME
		buf.put_u32(int(offsets[i]))
		buf.put_u32(int(sizes[i]))
	var fa := FileAccess.open(out_path, FileAccess.WRITE)
	if fa == null:
		return false
	fa.store_buffer(buf.data_array)
	fa.close()
	return true


func _atom_begin(buf: StreamPeerBuffer, kind: String) -> int:
	var at := buf.get_position()
	buf.put_u32(0)
	_fourcc(buf, kind)
	return at


func _atom_end(buf: StreamPeerBuffer, at: int) -> void:
	var end := buf.get_position()
	buf.seek(at)
	buf.put_u32(end - at)
	buf.seek(end)


func _put_matrix(buf: StreamPeerBuffer) -> void:
	for v in [0x00010000, 0, 0, 0, 0x00010000, 0, 0, 0, 0x40000000]:
		buf.put_u32(v)


## QuickTime .mov with a single Photo-JPEG ('jpeg') video track; every sample is a key frame in one chunk.
func _write_mjpeg_mov(frames: Array, fps: float, width: int, height: int, out_path: String) -> bool:
	var n := frames.size()
	if n == 0:
		return false
	var timescale := 600
	var delta := int(round(float(timescale) / fps))
	var duration := delta * n
	var buf := StreamPeerBuffer.new()
	buf.big_endian = true
	var a := _atom_begin(buf, "ftyp")
	_fourcc(buf, "qt  ")
	buf.put_u32(0x00000200)
	_fourcc(buf, "qt  ")
	_atom_end(buf, a)
	var mdat := _atom_begin(buf, "mdat")
	var data_off := buf.get_position()
	for f in frames:
		var fb: PackedByteArray = f
		buf.put_data(fb)
	_atom_end(buf, mdat)
	var moov := _atom_begin(buf, "moov")
	a = _atom_begin(buf, "mvhd")
	buf.put_u32(0)                 # version/flags
	buf.put_u32(0)                 # creation
	buf.put_u32(0)                 # modification
	buf.put_u32(timescale)
	buf.put_u32(duration)
	buf.put_u32(0x00010000)        # rate 1.0
	buf.put_u16(0x0100)            # volume 1.0
	for _i in range(10):
		buf.put_u8(0)
	_put_matrix(buf)
	for _i in range(6):
		buf.put_u32(0)             # preview/poster/selection/current
	buf.put_u32(2)                 # next track id
	_atom_end(buf, a)
	var trak := _atom_begin(buf, "trak")
	a = _atom_begin(buf, "tkhd")
	buf.put_u32(0x0000000F)        # version 0, enabled | in movie | in preview | in poster
	buf.put_u32(0)
	buf.put_u32(0)
	buf.put_u32(1)                 # track id
	buf.put_u32(0)
	buf.put_u32(duration)
	buf.put_u32(0)
	buf.put_u32(0)
	buf.put_u16(0)                 # layer
	buf.put_u16(0)                 # alternate group
	buf.put_u16(0)                 # volume
	buf.put_u16(0)
	_put_matrix(buf)
	buf.put_u32(width << 16)
	buf.put_u32(height << 16)
	_atom_end(buf, a)
	var mdia := _atom_begin(buf, "mdia")
	a = _atom_begin(buf, "mdhd")
	buf.put_u32(0)
	buf.put_u32(0)
	buf.put_u32(0)
	buf.put_u32(timescale)
	buf.put_u32(duration)
	buf.put_u16(0)                 # language
	buf.put_u16(0)                 # quality
	_atom_end(buf, a)
	a = _atom_begin(buf, "hdlr")
	buf.put_u32(0)
	_fourcc(buf, "mhlr")
	_fourcc(buf, "vide")
	buf.put_u32(0)
	buf.put_u32(0)
	buf.put_u32(0)
	buf.put_u8(0)                  # empty pascal name
	_atom_end(buf, a)
	var minf := _atom_begin(buf, "minf")
	a = _atom_begin(buf, "vmhd")
	buf.put_u32(0x00000001)
	buf.put_u16(0x0040)            # graphics mode: dither copy
	buf.put_u16(0x8000)
	buf.put_u16(0x8000)
	buf.put_u16(0x8000)
	_atom_end(buf, a)
	a = _atom_begin(buf, "hdlr")
	buf.put_u32(0)
	_fourcc(buf, "dhlr")
	_fourcc(buf, "alis")
	buf.put_u32(0)
	buf.put_u32(0)
	buf.put_u32(0)
	buf.put_u8(0)
	_atom_end(buf, a)
	var dinf := _atom_begin(buf, "dinf")
	a = _atom_begin(buf, "dref")
	buf.put_u32(0)
	buf.put_u32(1)
	var al := _atom_begin(buf, "alis")
	buf.put_u32(0x00000001)        # self reference
	_atom_end(buf, al)
	_atom_end(buf, a)
	_atom_end(buf, dinf)
	var stbl := _atom_begin(buf, "stbl")
	a = _atom_begin(buf, "stsd")
	buf.put_u32(0)
	buf.put_u32(1)
	var sd := _atom_begin(buf, "jpeg")
	for _i in range(6):
		buf.put_u8(0)
	buf.put_u16(1)                 # data reference index
	buf.put_u16(0)                 # version
	buf.put_u16(0)                 # revision
	buf.put_u32(0)                 # vendor
	buf.put_u32(0)                 # temporal quality
	buf.put_u32(512)               # spatial quality
	buf.put_u16(width)
	buf.put_u16(height)
	buf.put_u32(72 << 16)
	buf.put_u32(72 << 16)
	buf.put_u32(0)                 # data size
	buf.put_u16(1)                 # frames per sample
	var cname := "Photo - JPEG".to_ascii_buffer()
	buf.put_u8(cname.size())
	buf.put_data(cname)
	for _i in range(31 - cname.size()):
		buf.put_u8(0)
	buf.put_u16(24)                # depth
	buf.put_16(-1)                 # no colour table
	_atom_end(buf, sd)
	_atom_end(buf, a)
	a = _atom_begin(buf, "stts")
	buf.put_u32(0)
	buf.put_u32(1)
	buf.put_u32(n)
	buf.put_u32(delta)
	_atom_end(buf, a)
	a = _atom_begin(buf, "stsc")
	buf.put_u32(0)
	buf.put_u32(1)
	buf.put_u32(1)
	buf.put_u32(n)
	buf.put_u32(1)
	_atom_end(buf, a)
	a = _atom_begin(buf, "stsz")
	buf.put_u32(0)
	buf.put_u32(0)
	buf.put_u32(n)
	for f in frames:
		var fz: PackedByteArray = f
		buf.put_u32(fz.size())
	_atom_end(buf, a)
	a = _atom_begin(buf, "stco")
	buf.put_u32(0)
	buf.put_u32(1)
	buf.put_u32(data_off)
	_atom_end(buf, a)
	_atom_end(buf, stbl)
	_atom_end(buf, minf)
	_atom_end(buf, mdia)
	_atom_end(buf, trak)
	_atom_end(buf, moov)
	var fa := FileAccess.open(out_path, FileAccess.WRITE)
	if fa == null:
		return false
	fa.store_buffer(buf.data_array)
	fa.close()
	return true


func _save_thumb(img: Image, path: String) -> String:
	if img == null or img.is_empty():
		return ""
	var t := img.duplicate() as Image
	if t.get_format() != Image.FORMAT_RGB8:
		t.convert(Image.FORMAT_RGB8)
	var tw := mini(640, t.get_width())
	t.resize(tw, maxi(1, int(round(float(tw) * float(t.get_height()) / float(t.get_width())))), Image.INTERPOLATE_LANCZOS)
	return path if t.save_png(path) == OK else ""


func _save_thumb_from_jpg(jpg: PackedByteArray, path: String) -> String:
	var img := Image.new()
	if img.load_jpg_from_buffer(jpg) != OK:
		return ""
	return path if img.save_png(path) == OK else ""
