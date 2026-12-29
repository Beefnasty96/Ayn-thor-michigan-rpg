class_name CarSound
extends RefCounted
## What cars sound like, made from numbers like EngineSound and GunSound.

const RATE := 22050
const IDLE := 1500.0                 ## rpm of the engine loops
static var _made := {}


static func get_sound(which: String) -> AudioStreamWAV:
	if not _made.has(which):
		match which:
			"engine4": _made[which] = _engine(4)
			"engine6": _made[which] = _engine(6)
			"engine8": _made[which] = _engine(8)
			"engine10": _made[which] = _engine(10)
			"starter": _made[which] = _starter()
			"screech": _made[which] = _screech()
			"scrabble": _made[which] = _scrabble()
			"horn": _made[which] = _horn()
			"crash": _made[which] = _crash()
			"door": _made[which] = _door()
			"pour": _made[which] = _pour()
			"ratchet": _made[which] = _ratchet()
	return _made[which]


static func _wav(mix: PackedFloat32Array, loop: bool, loud := 0.92) -> AudioStreamWAV:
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
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = mix.size()
	return wav


## A loop of 8 turns at 1,500 rpm. Fours buzz evenly, eights burble.
static func _engine(cylinders: int) -> AudioStreamWAV:
	var firings := cylinders / 2 * 8
	var period := int(RATE * 60.0 / IDLE * 2.0 / cylinders)
	var mix := PackedFloat32Array()
	mix.resize(period * firings)
	var rng := RandomNumberGenerator.new()
	rng.seed = cylinders * 7
	var strong := []
	for k in cylinders:
		strong.append(rng.randf_range(0.65, 1.0) if cylinders >= 8 else rng.randf_range(0.88, 1.0))
	var deep := {4: 96.0, 6: 82.0, 8: 62.0, 10: 56.0}[cylinders] as float
	for f in firings:
		var low := 0.0
		var amount: float = strong[f % cylinders]
		for k in int(RATE * 0.055):
			var t := float(k) / RATE
			low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.16)
			var v := sin(TAU * deep * t) * exp(-t * 48.0) + 0.45 * sin(TAU * deep * 2.1 * t + 0.6) * exp(-t * 80.0) + low * exp(-t * 95.0) * 0.8
			mix[(f * period + k) % mix.size()] += v * amount
	return _wav(mix, true)


## The starter turns the engine over: whirr, and a groan for every cylinder.
static func _starter() -> AudioStreamWAV:
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 0.5))
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for k in mix.size():
		var t := float(k) / RATE
		var slow := 0.5 + 0.5 * sin(TAU * 8.0 * t)
		mix[k] = (fmod(t * 208.0, 1.0) - 0.5) * (0.35 + 0.5 * slow) + 0.3 * sin(TAU * 416.0 * t) * slow + rng.randf_range(-0.16, 0.16) * (1.0 - slow)
	return _wav(mix, true, 0.8)


static func _screech() -> AudioStreamWAV:
	var mix := PackedFloat32Array()
	mix.resize(RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in mix.size():
		var t := float(k) / RATE
		var shake := 0.012 * sin(TAU * 7.0 * t) + 0.02 * sin(TAU * 3.0 * t)
		var v := 0.0
		for hz: float in [820.0, 1090.0, 1420.0]:
			v += sin(TAU * (hz * t) + shake * hz * 0.35) * (0.5 + 0.5 * sin(TAU * (hz / 410.0) * floorf(t * 4.0)))
		mix[k] = v * 0.4 + rng.randf_range(-0.5, 0.5)
	return _wav(mix, true, 0.6)


## Wheels that spin or slide on dirt: a rush with stones in it.
static func _scrabble() -> AudioStreamWAV:
	var mix := PackedFloat32Array()
	mix.resize(RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var low := 0.0
	var stone := 0.0
	for k in mix.size():
		low += (rng.randf_range(-1.0, 1.0) - low) * 0.22
		stone *= 0.985
		if rng.randf() < 40.0 / RATE:
			stone = rng.randf_range(0.4, 1.0)
		mix[k] = low * (0.8 + 0.2 * sin(TAU * 9.0 * k / RATE)) + stone * rng.randf_range(-0.6, 0.6)
	return _wav(mix, true, 0.6)


static func _horn() -> AudioStreamWAV:
	var mix := PackedFloat32Array()
	mix.resize(RATE / 2)
	for k in mix.size():
		var t := float(k) / RATE
		for hz: float in [400.0, 500.0]:
			for h in range(1, 7):
				mix[k] += sin(TAU * hz * h * t) / h * (1.0 if h % 2 == 1 else 0.6)
	return _wav(mix, true, 0.75)


static func _crash() -> AudioStreamWAV:
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 0.9))
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var low := 0.0
	for k in mix.size():
		var t := float(k) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, n, 0.12)
		mix[k] = low * 2.6 * exp(-t * 11.0) + n * 0.55 * exp(-t * 20.0) + 0.9 * sin(TAU * 58.0 * t) * exp(-t * 13.0)
		for m: Array in [[311.0, 7.0, 0.0], [523.0, 9.0, 0.02], [870.0, 12.0, 0.05], [1430.0, 14.0, 0.09]]:
			if t > m[2]:
				mix[k] += 0.22 * sin(TAU * m[0] * (t - m[2])) * exp(-(t - m[2]) * m[1])
	return _wav(mix, false)


static func _door() -> AudioStreamWAV:
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 0.34))
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var low := 0.0
	for k in mix.size():
		var t := float(k) / RATE
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.10)
		mix[k] = 0.5 * sin(TAU * 1900.0 * t) * exp(-t * 160.0)
		var u := t - 0.055
		if u > 0.0:
			mix[k] += low * 2.2 * exp(-u * 26.0) + 0.9 * sin(TAU * 84.0 * u) * exp(-u * 24.0)
	return _wav(mix, false)


## Gasoline running into a can or a tank.
static func _pour() -> AudioStreamWAV:
	var mix := PackedFloat32Array()
	mix.resize(RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for _b in 90:
		var from := rng.randi() % mix.size()
		var hz := rng.randf_range(280.0, 900.0)
		var long := rng.randf_range(0.015, 0.05)
		for k in int(long * RATE):
			var t := float(k) / RATE
			mix[(from + k) % mix.size()] += sin(TAU * hz * (1.0 + t * 6.0) * t) * sin(PI * t / long) * rng.randf_range(0.5, 1.0)
	for k in mix.size():
		mix[k] += rng.randf_range(-0.25, 0.25)
	return _wav(mix, true, 0.6)


## Somebody works on it with a wrench.
static func _ratchet() -> AudioStreamWAV:
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 1.3))
	for c: Array in [[0.02, 9], [0.62, 7]]:
		for n: int in c[1]:
			var from := int((float(c[0]) + n * 0.042) * RATE)
			for k in 500:
				var t := float(k) / RATE
				mix[from + k] += sin(TAU * 2350.0 * t) * exp(-t * 300.0) + 0.5 * sin(TAU * 900.0 * t) * exp(-t * 220.0)
	return _wav(mix, true, 0.7)
