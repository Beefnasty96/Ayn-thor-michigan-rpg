class_name GunSound
extends RefCounted
## The noises of the pistol, the axe, the shovel, doors and windows, made from numbers like the engine's.

const RATE := 22050
static var _made := {}


static func get_sound(which: String) -> AudioStreamWAV:
	if not _made.has(which):
		_made[which] = _make(which)
	return _made[which]


## Makes them while the game goes on: 20 to 35 ms each would be a hitch at the moment they are heard first.
static func prepare(those: Array) -> void:
	WorkerThreadPool.add_task(func() -> void:
		for which: String in those:
			var s := _make(which)
			(func() -> void: _made.get_or_add(which, s)).call_deferred())


static func _make(which: String) -> AudioStreamWAV:
	match which:
		"shot": return _shot()
		"shot_9": return _bang(1.0, 0.055, 0.9, 74.0, 0.30, 0.9, 9)
		"shot_22": return _bang(0.6, 0.030, 0.45, 150.0, 0.10, 0.6, 22)
		"shot_556": return _bang(1.5, 0.075, 1.0, 66.0, 0.42, 1.3, 556)
		"shot_308": return _bang(1.9, 0.090, 1.35, 50.0, 0.55, 1.3, 308)
		"shot_12": return _bang(1.6, 0.115, 1.6, 44.0, 0.40, 0.35, 12)
		"shot_quiet": return _puffed(0.42, 105.0)
		"shot_quiet_22": return _puffed(0.20, 260.0)
		"pump": return _clicks([[0.0, 0.8, 520.0], [0.035, 0.6, 980.0], [0.23, 1.0, 640.0], [0.255, 0.8, 1350.0]], 0.42)
		"bolt_open": return _clicks([[0.0, 0.6, 900.0], [0.12, 0.45, 520.0], [0.22, 0.9, 1300.0]], 0.36)
		"bolt_close": return _clicks([[0.0, 0.5, 700.0], [0.10, 0.9, 1150.0], [0.16, 0.7, 860.0]], 0.30)
		"round": return _clicks([[0.0, 0.35, 1900.0], [0.03, 0.5, 1100.0]], 0.09)
		"shell": return _clicks([[0.0, 0.5, 430.0], [0.07, 0.8, 760.0]], 0.18)
		"swish": return _swish()
		"chop": return _chop()
		"knock": return _knock()
		"dry": return _clicks([[0.0, 0.5, 2600.0]], 0.08)
		"mag_out": return _clicks([[0.0, 0.5, 1500.0], [0.05, 0.35, 900.0]], 0.2)
		"mag_in": return _clicks([[0.0, 0.45, 800.0], [0.045, 0.9, 1250.0]], 0.2)
		"slide": return _clicks([[0.0, 1.0, 1700.0], [0.012, 0.7, 2900.0]], 0.2)
		"flesh": return _thud(90.0, 0.35, 0.16)
		"glass": return _glass(1.3, 70, 1.0)
		"bits": return _glass(1.5, 26, 0.0)
		"door": return _door()
		"latch": return _clicks([[0.0, 0.5, 700.0], [0.06, 0.9, 1100.0]], 0.2)
		"rattle": return _clicks([[0.0, 0.8, 420.0], [0.09, 0.9, 520.0], [0.16, 0.6, 380.0], [0.26, 0.9, 470.0]], 0.42)
		"sash": return _sash()
		"dig": return _earth(0.52, 1.0)
		"dirt": return _earth(0.60, 0.0)
		"clang": return _clang()
		"lamp": return _clicks([[0.0, 0.7, 2100.0], [0.03, 0.4, 3300.0]], 0.09)
		"rung": return _clicks([[0.0, 0.8, 310.0], [0.02, 0.4, 740.0]], 0.16)
		"hatch": return _clicks([[0.0, 0.6, 240.0], [0.11, 0.9, 170.0], [0.13, 0.5, 520.0]], 0.4)
		"scrape": return _scrape()
		"lever": return _clicks([[0.0, 0.5, 620.0], [0.28, 0.3, 410.0], [0.62, 0.7, 380.0], [0.95, 0.5, 520.0]], 1.2)
		"paddle": return _splash()
		"drag": return _drag()
		"drip": return _drip()
		"reel": return _clicks([[0.0, 0.35, 1900.0], [0.05, 0.30, 2100.0], [0.10, 0.35, 1950.0]], 0.15)
		"squeak": return _squeak()
		"wall": return _thud(260.0, 0.8, 0.14)
		"heart": return _heart()
		"breath": return _breath()
		"gauze": return _gauze()
		"groan0", "groan1", "groan2", "groan3": return _groan(int(which.right(1)))
		"thump": return _thump()
		"shove": return _thud(120.0, 0.6, 0.20)
		"stomp": return _stomp()
		"pry": return _pry()
		"shutter": return _shutter()
		"siren": return _siren()
		"munch": return _munch()
		"gulp": return _gulp()
		"can": return _can()
		"rustle": return _rustle()
		"igniter": return _clicks([[0.0, 0.8, 3100.0], [0.16, 0.8, 3100.0], [0.32, 0.9, 3000.0], [0.34, 0.6, 380.0]], 0.5)
		"hiss_out": return _earth(0.7, 0.2)
		"cord": return _cord()
	return null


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


## Teeth in something crisp: three or four little crunches.
static func _munch() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 0.5))
	var low := 0.0
	for k in mix.size():
		var t := float(k) / RATE
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.24)
		for bite: Array in [[0.0, 1.0], [0.05, 0.5], [0.24, 0.8], [0.30, 0.4]]:
			var s := t - float(bite[0])
			if s > 0.0:
				mix[k] += low * exp(-s * 34.0) * minf(s * 500.0, 1.0) * float(bite[1])
	return _wav(mix, 0.7)


## Swallowing: a low note that slides up, twice.
static func _gulp() -> AudioStreamWAV:
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 0.5))
	for k in mix.size():
		var t := float(k) / RATE
		for one: float in [0.0, 0.25]:
			var s := t - one
			if s > 0.0 and s < 0.14:
				mix[k] += sin(TAU * (150.0 * s + 900.0 * s * s)) * sin(s / 0.14 * PI)
	return _wav(mix, 0.6)


## A blade that works its way round the lid of a can.
static func _can() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 0.5))
	var low := 0.0
	for k in mix.size():
		var t := float(k) / RATE
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.5)
		var saw := absf(sin(TAU * 3.0 * t))
		mix[k] = (low * 0.6 + sin(TAU * 2350.0 * t) * 0.16 + sin(TAU * 1480.0 * t) * 0.22) * saw * sin(t / 0.5 * PI)
	return _wav(mix, 0.6)


## A bag that is torn open.
static func _rustle() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 19
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 0.45))
	var loud := 0.0
	var last := 0.0
	for k in mix.size():
		if k % 160 == 0:
			loud = rng.randf() * rng.randf()
		var x := rng.randf_range(-1.0, 1.0)
		mix[k] = (x - last) * loud * sin(float(k) / mix.size() * PI)
		last = x
	return _wav(mix, 0.5)


## A shot: how long, how long the blast itself lasts, how much deep boom in it and at how many hertz, how long it rolls over the land, and how
## sharp the crack of a bullet faster than sound is.
static func _bang(length: float, blast: float, boom: float, hz: float, roll: float, crack: float, seed_: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * length))
	var low := 0.0
	var lower := 0.0
	for k in mix.size():
		var t := float(k) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, n, 0.5)
		lower = lerpf(lower, n, 0.05)
		var v := low * exp(-t / blast * 3.0) * 1.6 + n * crack * exp(-t * 420.0)
		v += sin(TAU * (hz + hz * 1.6 * exp(-t * 34.0)) * t) * exp(-t * 19.0) * boom
		v += lower * 3.4 * (exp(-t * 13.0) * 0.7 + roll * exp(-t * 3.6) * (0.75 + 0.25 * sin(t * 23.0)))
		mix[k] = tanh(v * 1.8) * minf(t * 5000.0, 1.0) * smoothstep(length, length * 0.7, t)
	return _wav(mix)


## The same through a suppressor: the action is louder than the shot.
static func _puffed(length: float, hz: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * length))
	var low := 0.0
	for k in mix.size():
		var t := float(k) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, n, 0.16)
		mix[k] = low * 2.0 * exp(-t * 30.0) + sin(TAU * hz * t) * exp(-t * 45.0) * 0.7
		if t > 0.03:
			mix[k] += (sin(TAU * 1700.0 * t) + n * 0.5) * exp(-(t - 0.03) * 150.0) * 0.25
		mix[k] *= minf(t * 1500.0, 1.0)
	return _wav(mix, 0.8)


## Two dull beats, felt more than heard.
static func _heart() -> AudioStreamWAV:
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 0.5))
	for k in mix.size():
		var t := float(k) / RATE
		for beat: Array in [[0.0, 1.0], [0.21, 0.7]]:
			var s := t - float(beat[0])
			if s > 0.0:
				mix[k] += sin(TAU * (52.0 + 30.0 * exp(-s * 40.0)) * s) * exp(-s * 17.0) * minf(s * 300.0, 1.0) * float(beat[1])
	return _wav(mix, 0.9)


## Somebody out of breath: in, and out again.
static func _breath() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 0.95))
	var low := 0.0
	var lower := 0.0
	for k in mix.size():
		var t := float(k) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, n, 0.30)
		lower = lerpf(lower, low, 0.12)
		var in_ := sin(clampf(t / 0.34, 0.0, 1.0) * PI)
		var out := sin(pow(clampf((t - 0.42) / 0.50, 0.0, 1.0), 0.6) * PI)
		mix[k] = (low - lower) * in_ * 0.55 + (lower * 2.2 + (low - lower) * 0.35) * out
	return _wav(mix, 0.8)


## Cloth that is wound around something.
static func _gauze() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 0.55))
	var low := 0.0
	for k in mix.size():
		var t := float(k) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, n, 0.25)
		mix[k] = (n - low) * pow(maxf(sin(t / 0.55 * PI), 0.0), 1.5) * (0.55 + 0.45 * sin(t * 46.0 + 6.0 * sin(t * 7.0)))
	return _wav(mix, 0.6)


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


## A blade pushed into the ground and the dirt it breaks loose. `cut` 0: only dirt that falls.
static func _earth(length: float, cut: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * length))
	var low := 0.0
	var lower := 0.0
	var grit := 0.0
	for k in mix.size():
		var t := float(k) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, n, 0.30)
		lower = lerpf(lower, n, 0.045)
		# Grains against the steel come in bursts.
		grit = maxf(grit * 0.985, rng.randf() if rng.randf() < 0.010 else 0.0)
		var push := smoothstep(0.0, 0.03, t) * smoothstep(0.20, 0.09, t) * cut
		var fall := smoothstep(0.10 * cut, 0.10 * cut + 0.09, t) * exp(-(t - 0.1 * cut) * 6.5) * smoothstep(length, length - 0.1, t)
		mix[k] = push * (low * 0.8 + (n - low) * 0.35 * grit + lower * 3.0) + fall * (low * grit * 1.1 + lower * 2.2)
	return _wav(mix, 0.75)


## A slab of iron dragged over stone, and let go.
static func _scrape() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 1.25))
	var low := 0.0
	var band := 0.0
	for k in mix.size():
		var t := float(k) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, n, 0.30)
		band = lerpf(band, low, 0.10)
		# It sticks and slips.
		var v := (low - band) * (0.6 + 0.4 * sin(TAU * (31.0 + 9.0 * sin(t * 7.0)) * t)) * smoothstep(0.0, 0.08, t) * smoothstep(0.86, 0.72, t)
		v += 0.22 * sin(TAU * 236.0 * t) * smoothstep(0.0, 0.1, t) * smoothstep(0.85, 0.6, t) * rng.randf_range(0.5, 1.0)
		if t > 0.84:
			var u := t - 0.84
			v += exp(-u * 11.0) * (sin(TAU * 172.0 * u) + 0.6 * sin(TAU * 407.0 * u) + 0.4 * sin(TAU * 811.0 * u)) + low * exp(-u * 40.0)
		mix[k] = v
	return _wav(mix, 0.8)


## A blade that goes into the water, and the swirl behind it.
static func _splash() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 0.75))
	var low := 0.0
	var lower := 0.0
	for k in mix.size():
		var t := float(k) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, n, 0.22)
		lower = lerpf(lower, n, 0.05)
		mix[k] = (low - lower) * (1.3 * smoothstep(0.0, 0.015, t) * exp(-t * 16.0) + 0.45 * smoothstep(0.05, 0.25, t) * smoothstep(0.75, 0.35, t))
	# Bubbles that close, and drops falling off the blade.
	for b in 26:
		var when := rng.randf_range(0.02, 0.60)
		var hz := rng.randf_range(420.0, 1500.0)
		var loud := rng.randf_range(0.04, 0.16)
		var from := int(when * RATE)
		for k in mini(int(RATE * 0.06), mix.size() - from):
			var t := float(k) / RATE
			mix[from + k] += loud * exp(-t * 70.0) * sin(TAU * (hz + hz * 6.0 * t) * t)
	return _wav(mix, 0.6)


## A hull that slides over grass and stones. Goes on and on.
static func _drag() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 43
	var mix := PackedFloat32Array()
	var long := int(RATE * 1.6)
	var over := int(RATE * 0.2)
	mix.resize(long + over)
	var low := 0.0
	var lower := 0.0
	var grit := 0.0
	for k in mix.size():
		var t := float(k) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, n, 0.35)
		lower = lerpf(lower, n, 0.04)
		grit = maxf(grit * 0.99, rng.randf() if rng.randf() < 0.004 else 0.0)
		mix[k] = (low - lower) * (0.35 + 0.5 * grit) + lower * 1.6 * (0.8 + 0.2 * sin(TAU * 7.0 * t))
	for k in over:
		mix[k] = lerpf(mix[long + k], mix[k], float(k) / over)       # the end runs into the beginning
	mix.resize(long)
	var wav := _wav(mix, 0.6)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = long
	return wav


## A drop into still water, in a vault.
static func _drip() -> AudioStreamWAV:
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 0.9))
	for e: Array in [[0.0, 1.0], [0.13, 0.34], [0.29, 0.20], [0.47, 0.10]]:
		for k in range(int(e[0] * RATE), mix.size()):
			var t := float(k) / RATE - float(e[0])
			mix[k] += e[1] * exp(-t * 38.0) * sin(TAU * (780.0 + 2300.0 * minf(t, 0.05) * 6.0) * t)
	return _wav(mix, 0.5)


## A bat: a few short, high chirps that fall.
static func _squeak() -> AudioStreamWAV:
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 0.34))
	for e: Array in [[0.0, 0.7, 7600.0], [0.055, 1.0, 8300.0], [0.13, 0.6, 7100.0], [0.19, 0.9, 8000.0], [0.27, 0.5, 6900.0]]:
		for k in range(int(e[0] * RATE), mini(int((e[0] + 0.035) * RATE), mix.size())):
			var t := float(k) / RATE - float(e[0])
			mix[k] += e[1] * sin(PI * t / 0.035) * sin(TAU * (e[2] * t - 26000.0 * t * t))
	return _wav(mix, 0.35)


## The flat of the shovel on something hard: sheet steel that rings and is stopped by the hands.
static func _clang() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 29
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 0.6))
	for k in mix.size():
		var t := float(k) / RATE
		mix[k] = sin(TAU * 140.0 * t) * exp(-t * 40.0) + rng.randf_range(-0.6, 0.6) * exp(-t * 110.0)
		for ring: Array in [[655.0, 0.42, 9.0], [1120.0, 0.34, 11.0], [1874.0, 0.28, 13.0], [2790.0, 0.16, 17.0], [4120.0, 0.08, 24.0]]:
			mix[k] += ring[1] * sin(TAU * ring[0] * t + 0.6 * sin(TAU * 31.0 * t)) * exp(-t * ring[2])
	return _wav(mix, 0.7)


## A pane that shatters: a crack, then bits of glass ringing as they land. `crack` 0: only the bits.
static func _glass(length: float, bits: int, crack: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * length))
	var last := 0.0
	for k in mini(mix.size(), int(RATE * 0.35)):
		var t := float(k) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		mix[k] = crack * ((n - last) * 0.9 * exp(-t * 18.0) + n * 0.8 * exp(-t * 70.0))
		last = n
	for b in bits:
		var when := rng.randf() * rng.randf() * (length - 0.25) if crack > 0.0 else rng.randf() * (length - 0.25)
		var hz := rng.randf_range(2300.0, 7200.0)
		var loud := rng.randf_range(0.08, 0.34) * (1.0 - 0.6 * when / length)
		var fade := rng.randf_range(22.0, 60.0)
		var from := int(when * RATE)
		for k in mini(int(RATE * 0.16), mix.size() - from):
			var t := float(k) / RATE
			mix[from + k] += loud * exp(-t * fade) * (sin(TAU * hz * t) + 0.5 * sin(TAU * hz * 1.53 * t))
	return _wav(mix, 0.8)


## A knob, and old hinges.
static func _door() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 0.62))
	var turn := 0.0
	var low := 0.0
	for k in mix.size():
		var t := float(k) / RATE
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.2)
		var click := exp(-t * 90.0) + 0.8 * exp(-absf(t - 0.07) * 120.0)
		mix[k] = click * (low * 1.6 + 0.5 * sin(TAU * 640.0 * t))
		# The creak: slip and stick, fast and slow.
		turn += (95.0 + 60.0 * sin(t * 9.0) + 25.0 * low) / RATE
		var slip := pow(1.0 - fposmod(turn, 1.0), 6.0)
		mix[k] += slip * 0.35 * sin(TAU * 820.0 * t) * smoothstep(0.1, 0.2, t) * smoothstep(0.62, 0.45, t)
	return _wav(mix, 0.6)


## A window sliding in its frame, and the stop.
static func _sash() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 0.55))
	var low := 0.0
	for k in mix.size():
		var t := float(k) / RATE
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.16)
		mix[k] = low * smoothstep(0.0, 0.08, t) * smoothstep(0.45, 0.40, t) * (0.6 + 0.4 * sin(TAU * 31.0 * t))
		if t > 0.42:
			mix[k] += (sin(TAU * 170.0 * t) + low) * exp(-(t - 0.42) * 45.0)
	return _wav(mix, 0.55)


## A dead throat: a low, broken voice that rises, holds and sinks. Four of them.
static func _groan(n: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 60 + n
	var long: float = [1.5, 2.1, 1.2, 1.8][n]
	var hz: float = [92.0, 74.0, 118.0, 84.0][n]
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * long))
	var turn := 0.0
	var low := 0.0
	var drift := 0.0
	# Two resonances: the mouth, half open.
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	for k in mix.size():
		var t := float(k) / RATE
		var u := t / long
		var noise := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, noise, 0.2)
		drift = lerpf(drift, noise, 0.002)
		turn += hz * (0.85 + 0.35 * sin(PI * pow(u, 0.7)) + drift * 5.0 + 0.03 * sin(TAU * 5.3 * t)) / RATE
		# The folds rattle: every other beat is weaker.
		var beat := fposmod(turn, 1.0)
		var voice := (1.0 - 2.0 * beat) * (0.65 + 0.35 * signf(sin(PI * floorf(turn) + 0.5))) + low * 0.9
		var f1: float = lerpf(380.0, 620.0, sin(PI * u)) / RATE * TAU
		var f2: float = [1050.0, 880.0, 1250.0, 960.0][n] / RATE * TAU
		a = Vector2(a.x + f1 * a.y, a.y + f1 * (voice - a.x - 0.22 * a.y))
		b = Vector2(b.x + f2 * b.y, b.y + f2 * (voice - b.x - 0.16 * b.y))
		mix[k] = (a.y + b.y * 0.45) * smoothstep(0.0, 0.18, u) * smoothstep(1.0, 0.65, u)
	return _wav(mix, 0.8)


## Fists on a door.
static func _thump() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 0.34))
	var low := 0.0
	for k in mix.size():
		var t := float(k) / RATE
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.15)
		mix[k] = sin(TAU * (88.0 + 50.0 * exp(-t * 60.0)) * t) * exp(-t * 19.0) + low * 1.6 * exp(-t * 34.0)
		if t > 0.05:
			mix[k] += low * 1.2 * exp(-(t - 0.05) * 26.0) * absf(sin(TAU * 23.0 * t))      # it rattles in its frame
	return _wav(mix, 0.85)


## A boot that comes down, and what gives way under it.
static func _stomp() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 72
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 0.32))
	var low := 0.0
	for k in mix.size():
		var t := float(k) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, n, 0.22)
		mix[k] = sin(TAU * (66.0 + 70.0 * exp(-t * 45.0)) * t) * exp(-t * 20.0) * 1.2 + low * 1.3 * exp(-t * 28.0)
		if t > 0.02 and rng.randf() < 0.012 * exp(-t * 9.0):
			mix[k] += n * 1.4                # cracks
	return _wav(mix, 0.9)


## Steel bent with a pry bar: it creaks, and slips with a bang.
static func _pry() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 83
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 1.1))
	var turn := 0.0
	for k in mix.size():
		var t := float(k) / RATE
		turn += lerpf(170.0, 310.0, t) * (1.0 + 0.10 * sin(TAU * 7.0 * t)) / RATE
		var grip := 0.4 + 0.6 * absf(sin(TAU * 13.0 * t))
		mix[k] = (fposmod(turn, 1.0) - 0.5) * 0.7 * grip * smoothstep(0.0, 0.1, t) * smoothstep(0.80, 0.70, t)
		if t > 0.78:
			var u := t - 0.78
			mix[k] += (sin(TAU * 118.0 * u) + 0.5 * sin(TAU * 433.0 * u) + 0.35 * sin(TAU * 1270.0 * u) + rng.randf_range(-0.7, 0.7) * exp(-u * 60.0)) * exp(-u * 13.0)
	return _wav(mix, 0.8)


## A steel shutter that rattles up.
static func _shutter() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 89
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 1.2))
	var since := 0.0
	for k in mix.size():
		var t := float(k) / RATE
		since += 1.0 / RATE
		if since > lerpf(0.075, 0.04, minf(t, 1.0)):
			since = 0.0
		mix[k] = (rng.randf_range(-1.0, 1.0) * exp(-since * 160.0) + 0.6 * sin(TAU * 620.0 * since) * exp(-since * 70.0) + 0.5 * sin(TAU * 150.0 * since) * exp(-since * 45.0)) * smoothstep(1.2, 1.05, t)
	return _wav(mix, 0.8)


## An alarm that goes up and down, once.
static func _siren() -> AudioStreamWAV:
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 1.0))
	var turn := 0.0
	for k in mix.size():
		var t := float(k) / RATE
		turn += lerpf(760.0, 1450.0, 0.5 - 0.5 * cos(TAU * t)) / RATE
		mix[k] = clampf(sin(TAU * turn) * 2.2, -1.0, 1.0) * 0.8 + 0.2 * sin(TAU * turn * 2.0)
	return _wav(mix, 0.7)


## Somebody pulls the cord of a small engine: it whirrs up, coughs, and once more.
static func _cord() -> AudioStreamWAV:
	var n := int(RATE * 1.0)
	var mix := PackedFloat32Array()
	mix.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var turn := 0.0
	var low := 0.0
	for k in n:
		var t := float(k) / RATE
		var pull := clampf(t / 0.30, 0.0, 1.0) * exp(-maxf(t - 0.30, 0.0) * 5.0)
		turn += (14.0 + 34.0 * pull) / RATE
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.3)
		mix[k] = (pow(maxf(sin(TAU * turn), 0.0), 5.0) * 0.8 * sin(TAU * 95.0 * t) + low * 0.35) * pull
	return _wav(mix, 0.8)
