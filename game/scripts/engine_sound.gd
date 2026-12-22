class_name EngineSound
extends RefCounted
## Engine noises made from numbers, so the game ships no audio files. The player that
## loops them sets pitch_scale to follow the revs.

const RATE := 22050


## A loop of a single-cylinder four-stroke at about 2,400 rpm: a thump per firing with a
## short ring in the pipe, no two quite alike.
static func single_cylinder() -> AudioStreamWAV:
	var firings := 12
	var period := RATE / 40
	var count := period * firings
	var rng := RandomNumberGenerator.new()
	rng.seed = 450
	var mix := PackedFloat32Array()
	mix.resize(count)
	for f in firings:
		var strength := rng.randf_range(0.85, 1.0)
		var low := 0.0
		for k in period * 2:
			var t := float(k) / RATE
			var body := sin(TAU * 78.0 * t) * exp(-t * 60.0) + 0.55 * sin(TAU * 163.0 * t + 0.4) * exp(-t * 85.0)
			low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.25)
			var crack := low * exp(-t * 130.0) * 1.1
			# Tails run into the next firing, and the last one wraps to the start.
			mix[(f * period + k) % count] += (body + crack) * strength
	var peak := 0.0
	for v in mix:
		peak = maxf(peak, absf(v))
	var data := PackedByteArray()
	data.resize(count * 2)
	for k in count:
		data.encode_s16(k * 2, int(mix[k] / peak * 30000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	return wav
