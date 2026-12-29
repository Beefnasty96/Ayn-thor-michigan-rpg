class_name CookSound
extends RefCounted
## What stoves, fires and generators sound like all the time, as loops, made from numbers like all sounds of the game.

const RATE := 22050
static var _made := {}


static func get_sound(which: String) -> AudioStreamWAV:
	if not _made.has(which):
		match which:
			"engine": _made[which] = EngineSound.single_cylinder()
			"hiss": _made[which] = _noise(1.2, 0.55, 0, 0.0)
			"bubble": _made[which] = _noise(2.2, 0.10, 46, 340.0)
			"sizzle": _made[which] = _noise(2.0, 0.75, 120, 2600.0)
			"crackle": _made[which] = _noise(3.0, 0.05, 34, 1500.0)
	return _made[which]


## Air through a small hole (bright: how much of it is high), and on it so many small pops around a pitch.
static func _noise(length: float, bright: float, pops: int, hz: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([length, bright, pops])
	var n := int(RATE * length)
	var mix := PackedFloat32Array()
	mix.resize(n)
	var low := 0.0
	for k in n + 2000:
		var v := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, v, clampf(bright, 0.03, 1.0))
		var x := (low if bright < 0.5 else v - low * 0.6) * (0.30 if pops > 0 else 1.0)
		# The end runs into the beginning.
		if k < n:
			mix[k] += x * minf(k / 2000.0, 1.0)
		else:
			mix[k - n] += x * (1.0 - (k - n) / 2000.0)
	for _k in pops:
		var from := rng.randi() % n
		var f := hz * rng.randf_range(0.6, 1.7)
		var loud := rng.randf_range(0.25, 1.0)
		var fades := rng.randf_range(60.0, 160.0) if hz < 1000.0 else rng.randf_range(250.0, 700.0)
		for q in int(RATE * 0.05):
			var t := float(q) / RATE
			mix[(from + q) % n] += sin(TAU * f * t * (1.0 + t * 6.0)) * exp(-t * fades) * loud
	return CarSound._wav(mix, true, 0.85)
