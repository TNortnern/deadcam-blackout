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
##  * Web build: every submitted ticket (plus its media) is also POSTed asynchronously to the page's own origin at
##    /api/feedback (serve_web.py), so playtesters' reports reach the dev machine instead of only their IndexedDB.

signal live_recording_finished(result: Dictionary)
## Web upload result for a local ticket id: ok = the dev server stored it; message = server id or the error
signal upload_finished(ticket_id: String, ok: bool, message: String)
## Web: server ticket list synced from GET /api/feedback (merges across tunnel URLs)
signal server_tickets_loaded(tickets: Array)

const DB_DIR := "user://feedback"
const MEDIA_DIR := "user://feedback/media"
const DB_PATH := "user://feedback/tickets.json"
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
  function post(path, body, cb) {
    var ctl = (typeof AbortController !== 'undefined') ? new AbortController() : null;
    var to = setTimeout(function () { if (ctl) ctl.abort(); }, 120000);
    fetch(window.location.origin + path, { method: 'POST', headers: { 'Content-Type': 'application/json' },
        body: body, signal: ctl ? ctl.signal : undefined, credentials: 'same-origin' })
      .then(function (r) { return r.text().then(function (t) { return { code: r.status, text: t }; }); })
      .then(function (res) {
        clearTimeout(to);
        var j = null; try { j = JSON.parse(res.text); } catch (e) {}
        if (res.code === 200 && j && j.ok) cb(true, res.code, String(j.id || ''));
        else cb(false, res.code, (j && j.error) ? String(j.error) : ('HTTP ' + res.code));
      })
      .catch(function (e) { clearTimeout(to); cb(false, 0, String((e && e.message) || e || 'network error')); });
  }
  fb.uploadSend = function (ticketJson, mediaName, mediaMime, thumbB64, cb) {
    var body;
    try {
      body = { ticket: JSON.parse(ticketJson) };
      if (fb.parts.length) { body.media_b64 = fb.parts.join(''); body.media_filename = mediaName; body.media_mime = mediaMime; }
      if (thumbB64) body.thumb_b64 = thumbB64;
      body = JSON.stringify(body);
    } catch (e) { fb.parts = []; cb(false, 0, 'could not build request'); return; }
    fb.parts = [];
    post('/api/feedback', body, cb);
  };
  fb.setStatus = function (id, status, cb) { post('/api/feedback/status', JSON.stringify({ id: id, status: status }), cb); };
  fb.listTickets = function (cb) {
    fetch(window.location.origin + '/api/feedback', { method: 'GET', credentials: 'same-origin', cache: 'no-store' })
      .then(function (r) { return r.text().then(function (t) { return { code: r.status, text: t }; }); })
      .then(function (res) { cb(res.code === 200, res.text); })
      .catch(function (e) { cb(false, ''); });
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
	var path := "%s/FB_shot_%s.png" % [MEDIA_DIR, stamp]
	var out := img.duplicate() as Image
	if out.get_width() > 1920:
		out.resize(1920, int(round(1920.0 * float(out.get_height()) / float(out.get_width()))), Image.INTERPOLATE_LANCZOS)
	if out.save_png(path) != OK:
		return {"ok": false, "error": "COULD NOT WRITE %s" % path}
	var thumb := _save_thumb(img, "%s/FB_shot_%s_thumb.png" % [MEDIA_DIR, stamp])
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
	var base := "%s/FB_clip%ds_%s" % [MEDIA_DIR, sec, _stamp()]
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
		var base := "%s/FB_live_%s" % [MEDIA_DIR, _stamp()]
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
		var base := "%s/FB_live_%s" % [MEDIA_DIR, _stamp()]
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
	return DB_PATH


func _ensure_dirs() -> void:
	if not DirAccess.dir_exists_absolute(MEDIA_DIR):
		DirAccess.make_dir_recursive_absolute(MEDIA_DIR)


func _load_db() -> Array:
	if not FileAccess.file_exists(DB_PATH):
		return []
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(DB_PATH))
	return parsed if parsed is Array else []


func _save_db(arr: Array) -> bool:
	_ensure_dirs()
	var f := FileAccess.open(DB_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(arr, "  "))
	f.close()
	return true


func list_tickets() -> Array:
	return _load_db()


## Web: fetch GET /api/feedback from the dev server so the TICKETS tab still shows server-saved tickets even on a new tunnel origin.
func fetch_server_tickets() -> void:
	if not _web:
		return
	var fb = _js_fb()
	if fb == null:
		return
	fb.listTickets(_js_callback(_on_server_tickets_loaded))


func _on_server_tickets_loaded(args: Array) -> void:
	var ok := args.size() > 0 and bool(args[0])
	var body := str(args[1]) if args.size() > 1 else ""
	if not ok or body == "":
		return
	var parsed = JSON.parse_string(body)
	if not (parsed is Dictionary) or not bool((parsed as Dictionary).get("ok", false)):
		return
	var srv: Variant = (parsed as Dictionary).get("tickets", [])
	if not (srv is Array):
		return
	var local_arr := _load_db()
	var seen_server_ids := {}
	for lt in local_arr:
		if lt is Dictionary:
			var sid := str((lt as Dictionary).get("server_id", ""))
			if sid != "":
				seen_server_ids[sid] = lt
	var merged: Array = []
	for st in (srv as Array):
		if not (st is Dictionary):
			continue
		var d: Dictionary = (st as Dictionary).duplicate(true)
		var sid := str(d.get("id", ""))
		if seen_server_ids.has(sid):
			# Sync latest server status back into the local ticket
			(seen_server_ids[sid] as Dictionary)["status"] = str(d.get("status", "open"))
		else:
			d["server_id"] = sid
			d["server_upload"] = "sent"
			merged.append(d)
	for lt in local_arr:
		merged.append(lt)
	server_tickets_loaded.emit(merged)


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
	# Web: "pending" until the dev server answers, then "sent" or "local_only". Desktop tickets stay on this machine.
	ticket["server_upload"] = "pending" if _web else "local"
	arr.append(ticket)
	var ok := _save_db(arr)
	log_event("TICKET %s SAVED" % ticket["id"])
	var out := ticket.duplicate()
	out["saved"] = ok
	out["db_path"] = DB_PATH
	out["uploading"] = false
	if _web:
		out["uploading"] = _web_upload(ticket)
		if not bool(out["uploading"]):
			_update_ticket(str(ticket["id"]), {"server_upload": "local_only", "server_error": "JS BRIDGE UNAVAILABLE"})
	return out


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


## Non-blocking upload of one ticket (+ media + thumbnail) to <page origin>/api/feedback via the browser's fetch().
## The media bytes cross the JS bridge as base64 slices; the request itself runs entirely in the browser and the
## answer comes back through upload_finished. Returns false if the request could not even be started.
func _web_upload(ticket: Dictionary) -> bool:
	var fb = _js_fb()
	if fb == null:
		return false
	var local_id := str(ticket.get("id", ""))
	var media_path := str(ticket.get("media_path", ""))
	var media_name := ""
	var media_mime := ""
	var note := ""
	fb.uploadBegin()
	if media_path != "" and FileAccess.file_exists(media_path):
		var bytes := FileAccess.get_file_as_bytes(media_path)
		if bytes.size() > UPLOAD_MAX_MEDIA_BYTES:
			note = "MEDIA OVER %d MB KEPT LOCAL" % (UPLOAD_MAX_MEDIA_BYTES >> 20)
		elif not bytes.is_empty():
			media_name = media_path.get_file()
			media_mime = str(ticket.get("media_mime", _mime_for(media_path)))
			var off := 0
			while off < bytes.size():
				fb.uploadPart(Marshalls.raw_to_base64(bytes.slice(off, mini(off + JS_RAW_CHUNK, bytes.size()))))
				off += JS_RAW_CHUNK
	var thumb_b64 := ""
	var thumb_path := str(ticket.get("thumbnail_path", ""))
	if thumb_path != "" and FileAccess.file_exists(thumb_path):
		thumb_b64 = Marshalls.raw_to_base64(FileAccess.get_file_as_bytes(thumb_path))
	var head := ticket.duplicate(true)
	head["upload_note"] = note
	fb.uploadSend(JSON.stringify(head), media_name, media_mime, thumb_b64, _js_callback(_on_upload_done.bind(local_id, note)))
	log_event("TICKET %s UPLOADING" % local_id)
	return true


func _on_upload_done(args: Array, local_id: String, note: String) -> void:
	var ok := args.size() > 0 and bool(args[0])
	var detail := str(args[2]) if args.size() > 2 else ""
	if ok:
		_update_ticket(local_id, {"server_upload": "sent", "server_id": detail, "server_error": note})
		log_event("TICKET %s SENT AS %s" % [local_id, detail])
	else:
		var code := int(args[1]) if args.size() > 1 else 0
		var err := ("HTTP %d: %s" % [code, detail]) if code > 0 else detail
		_update_ticket(local_id, {"server_upload": "local_only", "server_error": err.substr(0, 160)})
		log_event("TICKET %s NOT SENT (%s)" % [local_id, err.substr(0, 60)])
	upload_finished.emit(local_id, ok, detail if ok else (detail if detail != "" else "OFFLINE"))


func _update_ticket(id: String, fields: Dictionary) -> bool:
	var arr := _load_db()
	for t in arr:
		if t is Dictionary and str((t as Dictionary).get("id", "")) == id:
			(t as Dictionary).merge(fields, true)
			return _save_db(arr)
	return false


func set_ticket_status(id: String, new_status: String) -> bool:
	if not (new_status in STATUSES):
		return false
	var arr := _load_db()
	for t in arr:
		if t is Dictionary and str((t as Dictionary).get("id", "")) == id:
			(t as Dictionary)["status"] = new_status
			var sid := str((t as Dictionary).get("server_id", ""))
			if _web and sid != "":
				# Mirror the status on the dev server too (fire and forget; the local DB stays authoritative here)
				var fb = _js_fb()
				if fb != null:
					fb.setStatus(sid, new_status, _js_callback(func(r: Array) -> void:
						if r.size() > 0 and not bool(r[0]):
							log_event("STATUS SYNC FAILED FOR %s" % sid)))
			return _save_db(arr)
	# Server-only ticket (e.g. submitted from a previous tunnel URL): update directly on the dev server
	if _web and id.begins_with("WEB-"):
		var fb2 = _js_fb()
		if fb2 != null:
			fb2.setStatus(id, new_status, _js_callback(func(_r: Array) -> void:
				fetch_server_tickets()))
			return true
	return false


func cycle_ticket_status(id: String, current_status := "") -> String:
	for t in _load_db():
		if t is Dictionary and str((t as Dictionary).get("id", "")) == id:
			var cur := STATUSES.find(str((t as Dictionary).get("status", "open")))
			var nxt: String = STATUSES[(maxi(cur, 0) + 1) % STATUSES.size()]
			return nxt if set_ticket_status(id, nxt) else ""
	if _web and id.begins_with("WEB-"):
		var cur2 := STATUSES.find(current_status if current_status != "" else "open")
		var nxt2: String = STATUSES[(maxi(cur2, 0) + 1) % STATUSES.size()]
		return nxt2 if set_ticket_status(id, nxt2) else ""
	return ""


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
