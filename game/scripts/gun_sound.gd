class_name GunSound
extends RefCounted
## The noises of the pistol and the axe, made from numbers like the engine's.

const RATE := 22050
static var _made := {}


static func get_sound(which: String) -> AudioStreamWAV:
	if not _made.has(which):
		match which:
			"shot": _made[which] = _shot()
			"swish": _made[which] = _swish()
			"chop": _made[which] = _chop()
			"knock": _made[which] = _knock()
			"dry": _made[which] = _clicks([[0.0, 0.5, 2600.0]], 0.08)
			"mag_out": _made[which] = _clicks([[0.0, 0.5, 1500.0], [0.05, 0.35, 900.0]], 0.2)
			"mag_in": _made[which] = _clicks([[0.0, 0.45, 800.0], [0.045, 0.9, 1250.0]], 0.2)
			"slide": _made[which] = _clicks([[0.0, 1.0, 1700.0], [0.012, 0.7, 2900.0]], 0.2)
			"flesh": _made[which] = _thud(90.0, 0.35, 0.16)
			"wall": _made[which] = _thud(260.0, 0.8, 0.14)
	return _made[which]


static func _wav(mix: PackedFloat32Array, loud := 1.0) -> AudioStreamWAV:
	var peak := 0.001
	for v in mix:
		peak = maxf(peak, absf(v))
	var data := PackedByteArray()
	data.resize(mix.size() * 2)
	for k in mix.size():
		data.encode_s16(k * 2, int(mix[k] / peak * loud * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav


## A .45 is slower than sound, so there is no crack: a deep, round boom and its echo.
static func _shot() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1911
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 1.1))
	var low := 0.0
	var lower := 0.0
	for k in mix.size():
		var t := float(k) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, n, 0.42)
		lower = lerpf(lower, n, 0.055)
		var v := low * exp(-t * 58.0) * 1.5 + sin(TAU * (62.0 + 95.0 * exp(-t * 32.0)) * t) * exp(-t * 21.0) * 1.1
		v += lower * 3.2 * (exp(-t * 14.0) * 0.8 + 0.28 * exp(-t * 4.2))
		mix[k] = tanh(v * 1.7) * minf(t * 4000.0, 1.0) * smoothstep(1.1, 0.8, t)
	return _wav(mix)


static func _clicks(clicks: Array, length: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * length))
	for c: Array in clicks:
		for k in range(int(c[0] * RATE), mix.size()):
			var t := float(k) / RATE - float(c[0])
			mix[k] += c[1] * exp(-t * 130.0) * (sin(TAU * c[2] * t) + 0.6 * sin(TAU * c[2] * 2.37 * t) + rng.randf_range(-0.8, 0.8))
	return _wav(mix, 0.5)


static func _thud(hz: float, rough: float, length: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * length))
	var low := 0.0
	for k in mix.size():
		var t := float(k) / RATE
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.35)
		mix[k] = (sin(TAU * hz * t) * (1.0 - rough) + low * rough * 2.0) * exp(-t * 38.0)
	return _wav(mix, 0.8)


## The air around a swung axe: a rush that rises and falls.
static func _swish() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 0.32))
	var low := 0.0
	var lower := 0.0
	for k in mix.size():
		var t := float(k) / mix.size()
		var hump := pow(sin(PI * t), 2.5)
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.08 + 0.22 * hump)
		lower = lerpf(lower, low, 0.05)
		mix[k] = (low - lower) * hump
	return _wav(mix, 0.6)


## An edge going into a body: a heavy thump with a wet crack in it.
static func _chop() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 0.3))
	var low := 0.0
	for k in mix.size():
		var t := float(k) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, n, 0.25)
		mix[k] = sin(TAU * (75.0 + 60.0 * exp(-t * 40.0)) * t) * exp(-t * 22.0) + low * 1.8 * exp(-t * 30.0)
		if t > 0.012:
			mix[k] += n * 0.5 * exp(-(t - 0.012) * 160.0) + low * 0.9 * exp(-absf(t - 0.07) * 60.0)
	return _wav(mix, 0.85)


## Steel on something hard.
static func _knock() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 0.45))
	for k in mix.size():
		var t := float(k) / RATE
		mix[k] = sin(TAU * 170.0 * t) * exp(-t * 45.0) + rng.randf_range(-0.7, 0.7) * exp(-t * 90.0)
		for ring: Array in [[1430.0, 0.22, 14.0], [2310.0, 0.16, 18.0], [3770.0, 0.10, 25.0]]:
			mix[k] += ring[1] * sin(TAU * ring[0] * t) * exp(-t * ring[2])
	return _wav(mix, 0.75)
