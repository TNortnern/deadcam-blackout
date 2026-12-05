extends Node
class_name CampaignVoice
## Queues the spoken lines and times their subtitles on its own wall clock. get_playback_position() is never read: on
## web it lags about a second. A line with an OGG plays it (one short sample per line, registered behind a black
## screen); without one a placeholder cue plays and the subtitle holds for the manifest duration.

signal line_started(line_id: String)
signal line_finished(line_id: String)

const GAP := 0.35

var current_id: String = ""
var speaker: String = ""
var text: String = ""
## Wall-clock seconds the current line has been up, and how long it stays
var elapsed: float = 0.0
var duration: float = 0.0
var log: Array[Dictionary] = [] # {id, started_msec, ended_msec, ogg}
var _queue: Array[String] = []
var _gap := 0.0
var _last_usec := 0
var _player: AudioStreamPlayer = null
var _streams: Dictionary = {} # id -> AudioStream or null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_player = AudioStreamPlayer.new()
	_player.name = "VoicePlayer"
	add_child(_player)
	_last_usec = Time.get_ticks_usec()


func _notification(what: int) -> void:
	# Time spent paused never counts against a subtitle
	if what == NOTIFICATION_UNPAUSED:
		_last_usec = Time.get_ticks_usec()


## Loads (and on web registers) the OGGs of the given lines while the screen is black (desktop streams lazily on demand).
func preregister(line_ids: Array) -> void:
	if not OS.has_feature("web"):
		return
	for id: String in line_ids:
		var s := _stream_of(id)
		if s != null:
			AudioServer.register_stream_as_sample(s)


func _stream_of(line_id: String) -> AudioStream:
	if _streams.has(line_id):
		return _streams[line_id]
	var path := VoiceManifest.ogg_path(line_id)
	var s: AudioStream = null
	if ResourceLoader.exists(path):
		s = load(path) as AudioStream
	_streams[line_id] = s
	return s


## `now` cuts in front of whatever is playing or waiting.
func say(line_id: String, now := false) -> void:
	if not VoiceManifest.LINES.has(line_id):
		push_warning("Unknown voice line %s" % line_id)
		return
	if now:
		_queue.clear()
		_end_line()
		_gap = 0.0
		_queue.append(line_id)
	elif current_id != line_id and not _queue.has(line_id):
		_queue.append(line_id)


func is_busy() -> bool:
	return current_id != "" or not _queue.is_empty()


func stop_all() -> void:
	_queue.clear()
	_end_line()
	_gap = 0.0
	log.clear()


## Lets go of every loaded line (a chapter change: the next chapter registers its own behind black).
func release_streams() -> void:
	stop_all()
	_streams.clear()
	if _player:
		_player.stream = null


## 0..1 loudness for the comms meter (animated, not sampled: web gives no analyser on samples).
func level() -> float:
	if current_id == "":
		return 0.0
	var fade := clampf(minf(elapsed, duration - elapsed) * 5.0, 0.0, 1.0)
	return fade * (0.35 + 0.65 * absf(sin(elapsed * 11.3) * sin(elapsed * 4.1 + 1.7)))


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var d := float(now - _last_usec) / 1000000.0
	_last_usec = now
	if current_id != "":
		elapsed += d
		if elapsed >= duration:
			_end_line()
			_gap = GAP
		return
	if _gap > 0.0:
		_gap -= d
		return
	if not _queue.is_empty():
		_start_line(_queue.pop_front())


func _start_line(line_id: String) -> void:
	var line: Dictionary = VoiceManifest.LINES[line_id]
	current_id = line_id
	speaker = str(line["speaker"])
	text = str(line["text"])
	elapsed = 0.0
	duration = float(line["dur"])
	var s := _stream_of(line_id)
	if s != null:
		duration = clampf(s.get_length() + 0.25, 0.5, 12.0)
		_player.stream = s
		_player.volume_db = 0.0
	else:
		_player.stream = CampaignAudio.get_stream(str(line.get("cue", "breath")))
		_player.volume_db = -9.0
	_player.play()
	log.append({"id": line_id, "started_msec": Time.get_ticks_msec(), "ended_msec": 0, "ogg": s != null})
	line_started.emit(line_id)


func _end_line() -> void:
	if current_id == "":
		return
	var done := current_id
	current_id = ""
	speaker = ""
	text = ""
	if _player:
		_player.stop()
	if not log.is_empty():
		log[-1]["ended_msec"] = Time.get_ticks_msec()
	line_finished.emit(done)
