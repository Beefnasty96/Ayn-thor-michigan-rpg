class_name FootSound
extends Node
## The player's own steps: a few of them for each kind of ground (Footing.LOUD), made from numbers like the other noises.

const EACH := 3                      ## different ones of a kind
const VOICES := 4

## How each sounds: [seconds, thump (Hz), how much of it, hiss (0 dull to 1 bright), how much of it, how fast that fades,
## crunch: grains in it, how loud they are, ring (Hz) or 0]
const KINDS := {
	"carpet": [0.13, 70.0, 0.9, 0.06, 0.8, 30.0, 0, 0.0, 0.0],
	"moss": [0.16, 65.0, 0.7, 0.10, 0.9, 24.0, 0, 0.0, 0.0],
	"sand": [0.22, 60.0, 0.4, 0.30, 1.0, 17.0, 8, 0.2, 0.0],
	"needles": [0.20, 65.0, 0.6, 0.25, 0.8, 20.0, 7, 0.4, 0.0],
	"lawn": [0.18, 70.0, 0.6, 0.30, 0.7, 20.0, 0, 0.0, 0.0],
	"soil": [0.18, 75.0, 0.9, 0.12, 0.9, 22.0, 5, 0.3, 0.0],
	"dirt": [0.16, 85.0, 0.9, 0.22, 0.7, 28.0, 7, 0.3, 0.0],
	"rubber": [0.12, 110.0, 1.0, 0.20, 0.4, 45.0, 0, 0.0, 0.0],
	"grass": [0.22, 70.0, 0.5, 0.42, 0.9, 16.0, 4, 0.2, 0.0],
	"asphalt": [0.13, 115.0, 1.0, 0.40, 0.6, 42.0, 5, 0.2, 0.0],
	"concrete": [0.13, 130.0, 1.0, 0.45, 0.6, 46.0, 2, 0.2, 0.0],
	"mud": [0.26, 60.0, 0.8, 0.10, 1.2, 13.0, 9, 0.3, 0.0],
	"rock": [0.13, 150.0, 1.0, 0.50, 0.6, 44.0, 4, 0.4, 0.0],
	"tile": [0.15, 165.0, 0.9, 0.60, 0.6, 52.0, 0, 0.0, 940.0],
	"brush": [0.30, 65.0, 0.4, 0.55, 1.0, 12.0, 12, 0.5, 0.0],
	"wood": [0.19, 105.0, 1.2, 0.18, 0.5, 34.0, 0, 0.0, 215.0],
	"old_wood": [0.26, 92.0, 1.2, 0.18, 0.5, 26.0, 3, 0.5, 185.0],
	"crops": [0.32, 65.0, 0.4, 0.60, 1.0, 11.0, 16, 0.6, 0.0],
	"marsh": [0.32, 60.0, 0.6, 0.20, 1.2, 11.0, 14, 0.4, 0.0],
	"leaves": [0.30, 65.0, 0.4, 0.70, 0.8, 13.0, 26, 0.9, 0.0],
	"gravel": [0.24, 75.0, 0.5, 0.45, 0.7, 18.0, 34, 1.0, 0.0],
	"water": [0.38, 70.0, 0.5, 0.28, 1.3, 9.0, 18, 0.5, 0.0],
	"stones": [0.26, 90.0, 0.6, 0.45, 0.5, 20.0, 20, 1.2, 0.0],
	"metal": [0.34, 120.0, 0.9, 0.50, 0.4, 40.0, 0, 0.0, 480.0],
}

static var _made := {}               ## kind -> [AudioStreamWAV, ...]
static var _asked := false

var last := ""                       ## for tests: what was played, ...
var last_db := 0.0
var _voices: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	for _k in VOICES:
		var v := AudioStreamPlayer.new()
		add_child(v)
		_voices.append(v)
	if not _asked:
		_asked = true
		WorkerThreadPool.add_task(func() -> void:
			for kind: String in KINDS:
				var list := []
				for n in EACH:
					list.append(make(kind, n))
				(func() -> void: _made[kind] = list).call_deferred())


## A step that is heard `far` meters away.
func step(kind: String, far: float) -> void:
	last = kind
	last_db = loudness(far)
	if not _made.has(kind) or far <= 0.0:
		return
	var v := _voices[_next]
	_next = (_next + 1) % VOICES
	v.stream = _made[kind][randi() % EACH]
	v.volume_db = last_db + randf_range(-1.5, 1.0)
	v.pitch_scale = randf_range(0.92, 1.08)
	v.play()


static func loudness(far: float) -> float:
	return clampf(-17.0 + 16.0 * log(maxf(far, 0.05) / 7.0) / log(10.0), -40.0, -4.0)


static func make(kind: String, n: int) -> AudioStreamWAV:
	var k: Array = KINDS[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind) + n * 101
	var mix := PackedFloat32Array()
	mix.resize(int(GunSound.RATE * float(k[0])))
	var hz: float = k[1] * rng.randf_range(0.92, 1.08)
	var toe := rng.randf_range(0.045, 0.065)         # the heel first, then the ball of the foot
	var low := 0.0
	for q in mix.size():
		var t := float(q) / GunSound.RATE
		low = lerpf(low, rng.randf_range(-1.0, 1.0), k[3])
		var hiss := low / sqrt(float(k[3])) * 0.8
		var v: float = sin(TAU * (hz + hz * 0.6 * exp(-t * 60.0)) * t) * exp(-t * 34.0) * k[2]
		v += hiss * k[4] * smoothstep(0.0, 0.012, t) * exp(-t * float(k[5]))
		if t > toe:
			var u := t - toe
			v += 0.5 * (sin(TAU * hz * 1.2 * u) * exp(-u * 45.0) * k[2] + hiss * k[4] * exp(-u * float(k[5])))
		if k[8] > 0.0:
			v += 0.30 * exp(-t * (13.0 if kind == "metal" else 32.0)) * (sin(TAU * k[8] * t) + 0.5 * sin(TAU * k[8] * 2.71 * t))
		mix[q] = v
	for _g in int(k[6]):
		var from := int(rng.randf() * rng.randf() * mix.size() * 0.8)
		var pitch := rng.randf_range(300.0, 900.0) if kind in ["water", "marsh", "mud"] else rng.randf_range(1200.0, 4200.0)
		var loud: float = k[7] * rng.randf_range(0.15, 0.6)
		var fade := rng.randf_range(90.0, 320.0)
		for q in mini(int(GunSound.RATE * 0.03), mix.size() - from):
			var t := float(q) / GunSound.RATE
			mix[from + q] += loud * exp(-t * fade) * (0.5 * sin(TAU * pitch * t) + rng.randf_range(-0.7, 0.7))
	for q in mix.size():
		mix[q] *= smoothstep(1.0, 0.8, float(q) / mix.size())
	return GunSound._wav(mix, 0.8)
