extends RefCounted
class_name CampaignAudio
## Campaign one-shots by name. The sounds of the place (water drop, creak, breath, chain, latch groan, iron door, vault
## slam, pipe bang, stalker scrape) are recordings in SFX_DIR, mastered by tools/gen_horror_sfx.py. The interface and
## machinery clicks the project has no recording for (camera boot tone, radio click, tape, ratchet, thud, clank, knife
## switch, ballast hum, purge vent, key ring, klaxon) are synthesised once as 22 kHz mono AudioStreamWAV so web sample
## playback takes them.

const RATE := 22050
const SFX_DIR := "res://assets/audio/campaign/sfx/"
## Kinds that only ever play a recording. One whose file is missing is silent: there is no synthesised stand-in.
const RECORDED := ["drip", "creak", "breath", "chain", "groan", "door", "slam", "pipe_bang", "stalker_scrape"]
const SYNTHESISED := ["boot", "radio", "tape", "ratchet", "thud", "clank", "breaker", "hum", "vent", "keys", "klaxon"]

static var _cache: Dictionary = {}


static func get_stream(kind: String) -> AudioStreamWAV:
	if _cache.has(kind):
		return _cache[kind]
	var s := _recording(kind) if RECORDED.has(kind) else _synth(kind)
	_cache[kind] = s
	return s


static func kinds() -> Array:
	return RECORDED + SYNTHESISED


## Registers every one-shot as a web sample while the screen is black (a no-op elsewhere).
static func preregister() -> void:
	for k: String in kinds():
		var s := get_stream(k)
		if OS.has_feature("web"):
			AudioServer.register_stream_as_sample(s)


static func release() -> void:
	_cache.clear()


static func _recording(kind: String) -> AudioStreamWAV:
	var path := SFX_DIR + kind + ".wav"
	if ResourceLoader.exists(path):
		var s := load(path) as AudioStreamWAV
		if s != null:
			return s
	push_warning("CampaignAudio: no recording at %s" % path)
	return _wav(_buf(0.1))


static func _wav(samples: PackedFloat32Array, looped := false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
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
		_:
			b = _buf(0.1)
	return _wav(b)
