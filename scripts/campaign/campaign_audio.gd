extends RefCounted
class_name CampaignAudio
## Campaign one-shots by name. The sounds of the place (water drop, creak, breath, chain, latch groan, iron door, vault
## slam, pipe bang, stalker scrape) are recordings in SFX_DIR, mastered by tools/gen_horror_sfx.py. The interface and
## machinery clicks the project has no recording for (camera boot tone, radio click, tape, ratchet, thud, clank, knife
## switch, ballast hum, purge vent, key ring, klaxon) are synthesised once as 22 kHz mono AudioStreamWAV so web sample
## playback takes them.
##
## Repetition: variation() gives every play of a kind its own pitch and level (spread per VARIANCE, never landing next
## to the previous draw), and gap_ok() / mark_played() keep one recording from answering itself across emitters. The
## spread leans down: a recording is never pushed far above the pitch it was mastered at.
##
## Layers: get_layer() builds the director's beds (turbine rumble, ballast mains hum, outdoor wind, the dread drone) as
## seamless loops at BED_RATE, plus the furnace fire as a looped copy of the fire recording. They are low and broadband:
## nothing in them is a high or sweeping tone. They are built once a session and registered behind the loading screen
## like every other sample (preregister_layers).

const RATE := 22050
## The beds carry nothing that needs more than 5 kHz: half rate halves their memory and their build time
const BED_RATE := 11025
const SFX_DIR := "res://assets/audio/campaign/sfx/"
## Kinds that only ever play a recording. One whose file is missing is silent: there is no synthesised stand-in.
const RECORDED := ["drip", "creak", "breath", "chain", "groan", "door", "slam", "pipe_bang", "stalker_scrape"]
const SYNTHESISED := ["boot", "radio", "tape", "ratchet", "thud", "clank", "breaker", "hum", "vent", "keys", "klaxon",
		"dread_pulse"]
## Looping beds (get_layer)
const LAYERS := ["turbine", "mains", "wind", "furnace", "dread"]
const FIRE_CRACKLE := "res://assets/audio/fire_crackle.wav"
## kind -> [pitch low, pitch high, level spread dB, seconds before an ambient emitter may play the kind again]
const VARIANCE := {
	"drip": [0.86, 1.05, 2.5, 2.4],
	"creak": [0.86, 1.06, 2.0, 4.5],
	"breath": [0.94, 1.04, 1.5, 7.0],
	"chain": [0.88, 1.06, 1.5, 3.5],
	"groan": [0.84, 1.03, 2.0, 8.0],
	"door": [0.95, 1.04, 1.0, 0.0],
	"slam": [0.92, 1.05, 1.0, 0.0],
	"pipe_bang": [0.80, 1.05, 2.0, 6.0],
	"stalker_scrape": [0.86, 1.06, 1.5, 5.0],
	"vent": [0.88, 1.08, 1.5, 3.0],
	"hum": [0.97, 1.03, 1.0, 0.0],
	"thud": [0.88, 1.06, 1.5, 0.0],
	"clank": [0.92, 1.06, 1.0, 0.0],
	"ratchet": [0.95, 1.05, 0.8, 0.0],
	"keys": [0.94, 1.06, 1.0, 0.0],
	"dread_pulse": [0.97, 1.03, 1.0, 0.0],
	"ambush_sting": [0.97, 1.02, 0.5, 0.0],
	"door_slam_heavy": [0.95, 1.03, 0.8, 0.0],
}
## Story cues: always heard as authored (never muffled by a wall, never held back by the director's quiet spells)
const CUES := ["ambush_sting", "door_slam_heavy", "klaxon", "boot", "radio", "tape", "power_surge"]
## kind -> [unit size, max distance] for a positional play; anything else carries 5 / 40 m
const REACH := {
	"klaxon": [6.0, 52.0],
	"pipe_bang": [6.0, 46.0],
}

## Verification sets this to walk the web code paths (nothing routed off the Master bus) on a desktop run. Sample
## registration always keys on the real platform.
static var force_web := false

static var _cache: Dictionary = {}
static var _layers: Dictionary = {} # layer kind -> AudioStreamWAV (or null): kept across chapters, built once
static var _registered: Dictionary = {} # layer kind -> true once registered as a web sample
static var _last_pitch: Dictionary = {}
static var _last_play: Dictionary = {}
static var _rng: RandomNumberGenerator = null


static func get_stream(kind: String) -> AudioStreamWAV:
	if _cache.has(kind):
		return _cache[kind]
	var s := _recording(kind) if RECORDED.has(kind) else _synth(kind)
	_cache[kind] = s
	return s


static func kinds() -> Array:
	return RECORDED + SYNTHESISED


## Registers every one-shot as a web sample while the screen is black (a no-op on desktop: desktop synthesises lazily).
static func preregister() -> void:
	if not OS.has_feature("web"):
		return
	for k: String in kinds():
		var s := get_stream(k)
		AudioServer.register_stream_as_sample(s)


static func release(include_layers := false) -> void:
	_cache.clear()
	if include_layers:
		_layers.clear()
		if not OS.has_feature("web"):
			_registered.clear()


## True where audio takes the web path: sample playback, every effect bus inert, nothing ever added to the bus layout.
static func web() -> bool:
	return force_web or OS.has_feature("web")


## A pitch scale (x) and a level offset in dB (y) for one play of kind. The pitch is drawn across the kind's VARIANCE
## range but never within a fifth of that range of the previous draw; the level spread leans quieter than authored.
static func variation(kind: String, rng: RandomNumberGenerator = null) -> Vector2:
	var r := rng if rng != null else _r()
	var v: Array = VARIANCE.get(kind, [1.0, 1.0, 0.0, 0.0])
	var lo := float(v[0])
	var hi := float(v[1])
	var pitch := 1.0
	if hi > lo:
		# never within a fifth of the range of this kind's last pitch: draw over the range with that window cut out
		var last := float(_last_pitch.get(kind, -10.0))
		var gap := (hi - lo) * 0.2
		var cut_lo := clampf(last - gap, lo, hi)
		var cut_hi := clampf(last + gap, lo, hi)
		var u := r.randf() * ((hi - lo) - (cut_hi - cut_lo))
		pitch = lo + u if lo + u < cut_lo else cut_hi + (u - (cut_lo - lo))
		_last_pitch[kind] = pitch
	var db := (r.randf() - r.randf()) * float(v[2])
	if db > 0.0:
		db *= 0.4
	return Vector2(pitch, db)


## Whether an ambient emitter may play kind now: false until its VARIANCE gap has passed since the kind last played
## anywhere (scripted plays always go ahead, and still count).
static func gap_ok(kind: String) -> bool:
	var v: Array = VARIANCE.get(kind, [])
	var gap := float(v[3]) if v.size() > 3 else 0.0
	if gap <= 0.0 or not _last_play.has(kind):
		return true
	return _now() - float(_last_play[kind]) >= gap


static func mark_played(kind: String) -> void:
	_last_play[kind] = _now()


## Seconds since kind last played anywhere (a large number if it never has).
static func since_played(kind: String) -> float:
	return _now() - float(_last_play[kind]) if _last_play.has(kind) else 1.0e6


## unit size (x) and max distance (y) for a positional play of kind
static func reach(kind: String) -> Vector2:
	var v: Array = REACH.get(kind, [5.0, 40.0])
	return Vector2(float(v[0]), float(v[1]))


static func is_cue(kind: String) -> bool:
	return CUES.has(kind)


## A looping bed by name (see LAYERS), built on first use and kept for the session. Null only for the furnace when the
## fire recording is missing.
static func get_layer(kind: String) -> AudioStreamWAV:
	if _layers.has(kind):
		return _layers[kind]
	var s: AudioStreamWAV = null
	match kind:
		"furnace":
			if ResourceLoader.exists(FIRE_CRACKLE):
				s = loop_of(load(FIRE_CRACKLE) as AudioStreamWAV)
		"turbine", "mains", "wind", "dread":
			s = _wav(_bed(kind), true, BED_RATE)
		_:
			push_warning("CampaignAudio: no layer %s" % kind)
	_layers[kind] = s
	return s


## Builds (and on web registers, once) the named beds while the screen is black (desktop builds lazily on first use).
static func preregister_layers(layer_kinds: Array = LAYERS) -> void:
	if not OS.has_feature("web"):
		return
	for k: String in layer_kinds:
		var s := get_layer(k)
		if s != null and not _registered.has(k):
			AudioServer.register_stream_as_sample(s)
			_registered[k] = true


## A looping copy of a one-shot recording (the original is never touched: other players use it as a one-shot).
static func loop_of(src: AudioStreamWAV) -> AudioStreamWAV:
	if src == null:
		return null
	var s := src.duplicate() as AudioStreamWAV
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = maxi(1, int(round(src.get_length() * float(src.mix_rate))))
	return s


static func _r() -> RandomNumberGenerator:
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.randomize()
	return _rng


static func _now() -> float:
	return float(Time.get_ticks_msec()) * 0.001


static func _recording(kind: String) -> AudioStreamWAV:
	var path := SFX_DIR + kind + ".wav"
	if ResourceLoader.exists(path):
		var s := load(path) as AudioStreamWAV
		if s != null:
			return s
	push_warning("CampaignAudio: no recording at %s" % path)
	return _wav(_buf(0.1))


static func _wav(samples: PackedFloat32Array, looped := false, rate := RATE) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.stereo = false
	s.data = bytes
	if looped:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = samples.size()
	return s


static func _buf(seconds: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(seconds * RATE))
	b.fill(0.0)
	return b


## One-pole low-pass noise burst with an exponential envelope, added into b from t0.
static func _noise(b: PackedFloat32Array, rng: RandomNumberGenerator, t0: float, dur: float, cut: float, gain: float,
		attack := 0.004, decay := 6.0) -> void:
	var a := clampf(1.0 - exp(-TAU * cut / float(RATE)), 0.0, 1.0)
	var lp := 0.0
	var i0 := int(t0 * RATE)
	var n := int(dur * RATE)
	for i in n:
		var j := i0 + i
		if j >= b.size():
			break
		var t := float(i) / RATE
		var env := minf(1.0, t / maxf(attack, 0.0005)) * exp(-t * decay / maxf(dur, 0.01))
		lp += a * (rng.randf_range(-1.0, 1.0) - lp)
		b[j] += lp * env * gain


## A damped sine partial (metal ring, mains tone), pitch sliding from f0 to f1.
static func _tone(b: PackedFloat32Array, t0: float, dur: float, f0: float, f1: float, gain: float, decay := 6.0,
		attack := 0.002) -> void:
	var i0 := int(t0 * RATE)
	var n := int(dur * RATE)
	var ph := 0.0
	for i in n:
		var j := i0 + i
		if j >= b.size():
			break
		var t := float(i) / RATE
		var k := t / maxf(dur, 0.001)
		ph += TAU * lerpf(f0, f1, k) / RATE
		var env := minf(1.0, t / maxf(attack, 0.0005)) * exp(-k * decay)
		b[j] += sin(ph) * env * gain


static func _synth(kind: String) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var b: PackedFloat32Array
	match kind:
		"boot":
			b = _buf(1.5)
			_tone(b, 0.05, 0.09, 1320.0, 1320.0, 0.20, 1.0)
			_tone(b, 0.18, 0.09, 1760.0, 1760.0, 0.20, 1.0)
			_tone(b, 0.34, 0.95, 240.0, 1040.0, 0.045, 1.2, 0.2)
			_noise(b, rng, 0.34, 0.9, 5200.0, 0.045, 0.05, 2.0)
		"radio":
			b = _buf(0.55)
			_noise(b, rng, 0.0, 0.05, 6000.0, 0.75, 0.001, 3.0)
			_noise(b, rng, 0.05, 0.42, 2400.0, 0.20, 0.02, 1.2)
			_tone(b, 0.07, 0.07, 1900.0, 1900.0, 0.12, 1.0)
		"tape":
			b = _buf(0.7)
			_noise(b, rng, 0.0, 0.03, 5000.0, 0.65, 0.001, 3.0)
			_noise(b, rng, 0.09, 0.03, 3500.0, 0.45, 0.001, 3.0)
			_noise(b, rng, 0.12, 0.55, 4200.0, 0.07, 0.05, 0.8)
		"clank":
			b = _buf(0.9)
			for f: float in [310.0, 742.0, 1260.0, 2110.0]:
				_tone(b, 0.0, 0.8, f, f * 0.99, 0.18, 6.0)
			_noise(b, rng, 0.0, 0.06, 4200.0, 0.55, 0.001, 4.0)
		"ratchet":
			b = _buf(0.22)
			_noise(b, rng, 0.0, 0.025, 5200.0, 0.55, 0.001, 4.0)
			_tone(b, 0.0, 0.14, 690.0, 660.0, 0.16, 6.0)
			_tone(b, 0.0, 0.10, 1980.0, 1950.0, 0.08, 7.0)
		"thud":
			b = _buf(0.55)
			_tone(b, 0.0, 0.30, 96.0, 52.0, 0.60, 5.0)
			_noise(b, rng, 0.0, 0.16, 650.0, 0.50, 0.002, 5.0)
			_noise(b, rng, 0.06, 0.28, 2100.0, 0.22, 0.01, 4.0)
		"breaker":
			# a knife switch thrown home: the blade's slap, then the contactor's second knock
			b = _buf(0.75)
			_noise(b, rng, 0.0, 0.05, 5200.0, 0.80, 0.001, 4.0)
			_tone(b, 0.0, 0.35, 150.0, 96.0, 0.55, 6.0)
			_tone(b, 0.0, 0.50, 1480.0, 1450.0, 0.10, 7.0)
			_noise(b, rng, 0.11, 0.04, 3200.0, 0.55, 0.001, 4.0)
			_tone(b, 0.11, 0.55, 100.0, 100.0, 0.16, 3.5)
		"hum":
			# a ballast striking: two ticks and the mains tone coming up
			b = _buf(0.9)
			_noise(b, rng, 0.0, 0.015, 7000.0, 0.60, 0.001, 3.0)
			_noise(b, rng, 0.11, 0.015, 7000.0, 0.45, 0.001, 3.0)
			_tone(b, 0.12, 0.76, 100.0, 100.0, 0.22, 2.2, 0.06)
			_tone(b, 0.12, 0.76, 300.0, 300.0, 0.08, 2.6, 0.08)
			_tone(b, 0.12, 0.60, 2100.0, 2100.0, 0.018, 2.0, 0.10)
		"vent":
			b = _buf(2.8)
			_noise(b, rng, 0.0, 2.8, 3400.0, 0.46, 0.18, 2.4)
			_noise(b, rng, 0.0, 2.4, 480.0, 0.60, 0.25, 2.0)
			_noise(b, rng, 0.0, 0.07, 5000.0, 0.50, 0.001, 4.0)
		"keys":
			b = _buf(0.5)
			for k in 7:
				var t := 0.01 + float(k) * 0.042 + rng.randf_range(-0.012, 0.012)
				var f := rng.randf_range(2600.0, 4400.0)
				_tone(b, maxf(0.0, t), 0.16, f, f * 0.995, 0.11, 7.0)
				_noise(b, rng, maxf(0.0, t), 0.02, 7000.0, 0.14, 0.001, 4.0)
		"klaxon":
			b = _buf(1.5)
			for k in 2:
				var t := 0.05 + float(k) * 0.72
				for f: float in [392.0, 523.0, 784.0]:
					_tone(b, t, 0.55, f, f * 0.97, 0.15, 1.1, 0.02)
				_noise(b, rng, t, 0.5, 1800.0, 0.05, 0.02, 1.0)
		"dread_pulse":
			# the dread underscore's beat: two felt sub-bass knocks (62 Hz falling to 41, then a softer 54 to 37),
			# nothing above a couple of hundred hertz
			b = _buf(0.75)
			_tone(b, 0.0, 0.26, 62.0, 41.0, 0.62, 5.5, 0.006)
			_tone(b, 0.0, 0.18, 124.0, 84.0, 0.15, 6.0, 0.006)
			_noise(b, rng, 0.0, 0.05, 190.0, 2.4, 0.003, 4.0)
			_tone(b, 0.2, 0.3, 54.0, 37.0, 0.44, 5.5, 0.008)
			_tone(b, 0.2, 0.2, 108.0, 74.0, 0.10, 6.0, 0.008)
			_noise(b, rng, 0.2, 0.04, 170.0, 1.6, 0.003, 4.0)
			# the knocks' onset edges otherwise leave a faint click up around 2 kHz: rounded off, it is a felt thud only
			_lowpass(b, 420.0)
			_normalize(b, 0.85)
		_:
			b = _buf(0.1)
	return _wav(b)


# --- beds -------------------------------------------------------------------------------------------------------
# Every tone below completes a whole number of cycles over its bed's length and every noise is folded over its own
# head, so the loop point is seamless. Levels are normalised: the director sets loudness.

static func _bed(kind: String) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("bed_" + kind)
	var b := PackedFloat32Array()
	match kind:
		"turbine":
			# a big rotor under load: deep broadband rumble, the shaft's 50 Hz family and a slow 1.33 Hz swell
			b = _bed_buf(3.0)
			_bed_noise(b, rng, 140.0, 0.0, 0.30)
			_bed_noise(b, rng, 520.0, 260.0, 0.07)
			_bed_tone(b, 50.0, 0.20, 0.0)
			_bed_tone(b, 100.0, 0.12, 1.1)
			_bed_tone(b, 200.0, 0.05, 2.3)
			_bed_am(b, 4.0 / 3.0, 0.15, 0.0)
		"mains":
			# a contactor cabinet: the 100 Hz family of mains hum with a faint arcing buzz chopped at 100 Hz
			b = _bed_buf(2.0)
			_bed_tone(b, 100.0, 0.36, 0.0)
			_bed_tone(b, 200.0, 0.16, 0.8)
			_bed_tone(b, 300.0, 0.09, 1.9)
			_bed_tone(b, 400.0, 0.035, 2.7)
			var buzz := _bed_buf(2.0)
			_bed_noise(buzz, rng, 1100.0, 180.0, 0.05)
			for i in b.size():
				var g := absf(sin(TAU * 50.0 * float(i) / BED_RATE))
				b[i] += buzz[i] * g * g * g * g * 2.6
			_bed_am(b, 0.5, 0.10, 0.0)
		"wind":
			b = _bed_wind(6.0, rng)
		"dread":
			# pressure, not a note: two sub-bass partials 1.75 Hz apart beating against each other, a felt octave and
			# rumble, swelling over four seconds
			b = _bed_buf(4.0)
			_bed_tone(b, 41.25, 0.30, 0.0)
			_bed_tone(b, 43.0, 0.24, 1.3)
			_bed_tone(b, 82.5, 0.10, 0.6)
			_bed_noise(b, rng, 75.0, 0.0, 0.16)
			_bed_noise(b, rng, 320.0, 90.0, 0.025)
			_bed_am(b, 0.25, 0.30, -PI * 0.5)
	_normalize(b, 0.9)
	return b


static func _bed_buf(seconds: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(seconds * BED_RATE))
	b.fill(0.0)
	return b


static func _bed_tone(b: PackedFloat32Array, f: float, gain: float, phase: float) -> void:
	var w := TAU * f / float(BED_RATE)
	for i in b.size():
		b[i] += sin(w * float(i) + phase) * gain


static func _bed_am(b: PackedFloat32Array, f: float, depth: float, phase: float) -> void:
	var w := TAU * f / float(BED_RATE)
	for i in b.size():
		b[i] *= 1.0 + depth * sin(w * float(i) + phase)


## Adds seamless band noise to b: two-pole low-passed at lp, less a two-pole low-pass at hp (when hp > 0), scaled to
## rms. The run past the loop end is folded over the head with an equal-power fade, so the loop point has no seam.
static func _bed_noise(b: PackedFloat32Array, rng: RandomNumberGenerator, lp: float, hp: float, rms: float) -> void:
	var n := b.size()
	var x := mini(int(0.25 * BED_RATE), n / 4)
	var s := PackedFloat32Array()
	s.resize(n + x)
	var a := 1.0 - exp(-TAU * lp / float(BED_RATE))
	var ah := (1.0 - exp(-TAU * hp / float(BED_RATE))) if hp > 0.0 else 0.0
	var l1 := 0.0
	var l2 := 0.0
	var h1 := 0.0
	var h2 := 0.0
	for i in 1024 + n + x:
		var w := rng.randf_range(-1.0, 1.0)
		l1 += a * (w - l1)
		l2 += a * (l1 - l2)
		h1 += ah * (w - h1)
		h2 += ah * (h1 - h2)
		if i >= 1024:
			s[i - 1024] = l2 - h2
	_fold_into(b, s, rms)


## Equal-power fold of s (the bed's length plus a crossfade run) into b, scaled so the result has the given rms.
static func _fold_into(b: PackedFloat32Array, s: PackedFloat32Array, rms: float) -> void:
	var n := b.size()
	var x := s.size() - n
	var acc := 0.0
	for i in s.size():
		acc += s[i] * s[i]
	var k := rms / maxf(sqrt(acc / float(s.size())), 1.0e-6)
	for i in n:
		var v := s[i]
		if i < x:
			var f := float(i) / float(x) * PI * 0.5
			v = s[i] * sin(f) + s[n + i] * cos(f)
		b[i] += v * k


## Outdoor wind: band noise whose level and brightness follow a gust contour that repeats exactly over the bed, under
## a low buffeting rumble. No whistle, no tone of any kind.
static func _bed_wind(seconds: float, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _bed_buf(seconds)
	var n := b.size()
	var x := mini(int(0.5 * BED_RATE), n / 4)
	var s := PackedFloat32Array()
	s.resize(n + x)
	var lo := PackedFloat32Array()
	lo.resize(n + x)
	var a_hp := 1.0 - exp(-TAU * 180.0 / float(BED_RATE))
	var a_lo := 1.0 - exp(-TAU * 120.0 / float(BED_RATE))
	var l1 := 0.0
	var l2 := 0.0
	var h1 := 0.0
	var h2 := 0.0
	var r1 := 0.0
	var r2 := 0.0
	var a := 0.1
	var g := 0.6
	for i in 1024 + n + x:
		var j := i - 1024
		if (i & 31) == 0:
			# the gust contour, from the sample's place in the loop
			var t := float(posmod(j, n)) / float(n)
			g = 0.62 + 0.24 * sin(TAU * t + 0.7) + 0.14 * sin(TAU * 2.0 * t + 2.1) + 0.06 * sin(TAU * 5.0 * t + 4.0)
			a = 1.0 - exp(-TAU * (380.0 + 1100.0 * g * g) / float(BED_RATE))
		var w := rng.randf_range(-1.0, 1.0)
		l1 += a * (w - l1)
		l2 += a * (l1 - l2)
		h1 += a_hp * (w - h1)
		h2 += a_hp * (h1 - h2)
		r1 += a_lo * (w - r1)
		r2 += a_lo * (r1 - r2)
		if j >= 0:
			s[j] = (l2 - h2) * pow(maxf(g, 0.05), 1.5)
			lo[j] = r2 * (0.5 + 0.5 * g)
	_fold_into(b, s, 0.24)
	_fold_into(b, lo, 0.12)
	return b


## Two one-pole low-pass passes in place (12 dB per octave above cut).
static func _lowpass(b: PackedFloat32Array, cut: float, rate := RATE) -> void:
	var a := clampf(1.0 - exp(-TAU * cut / float(rate)), 0.0, 1.0)
	var l1 := 0.0
	var l2 := 0.0
	for i in b.size():
		l1 += a * (b[i] - l1)
		l2 += a * (l1 - l2)
		b[i] = l2


static func _normalize(b: PackedFloat32Array, peak: float) -> void:
	var m := 0.0
	for v: float in b:
		m = maxf(m, absf(v))
	if m < 1.0e-6:
		return
	var k := peak / m
	for i in b.size():
		b[i] *= k
