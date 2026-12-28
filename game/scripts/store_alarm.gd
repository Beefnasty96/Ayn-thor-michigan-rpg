class_name StoreAlarm
extends Node3D
## The alarm of a gun store that somebody pries open. It runs on its own battery for a minute and a half, with a red light over
## the door, and everything dead for blocks around comes to see what it is.

const LASTS := 90.0                  ## seconds
const LOUD := 2.6                    ## against a shot, see ZombieCrowd.SHOT
const EVERY := 2.5                   ## seconds between two calls
const COMING := 14                   ## zombies that were too far off to be there yet

var left := LASTS
var _call := 0.0
var _siren := AudioStreamPlayer3D.new()
var _light := OmniLight3D.new()
var _lamp := StandardMaterial3D.new()


## at: over the door, in the scene. host: what it is fixed to, and moves with.
static func start(host: Node3D, at: Vector3) -> StoreAlarm:
	var a := StoreAlarm.new()
	a.name = "Alarm"
	host.add_child(a)
	a.global_position = at
	a.add_to_group("alarms")
	return a


func _ready() -> void:
	var sound := GunSound.get_sound("siren")
	sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sound.loop_end = sound.data.size() / 2
	_siren.stream = sound
	_siren.unit_size = 22.0
	_siren.volume_db = -2.0
	_siren.max_distance = 400.0
	add_child(_siren)
	_siren.play()
	var bulb := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.07
	ball.height = 0.14
	ball.radial_segments = 8
	ball.rings = 4
	bulb.mesh = ball
	_lamp.albedo_color = Color(0.9, 0.08, 0.05)
	_lamp.emission_enabled = true
	_lamp.emission = Color(1.0, 0.1, 0.05)
	bulb.material_override = _lamp
	add_child(bulb)
	_light.light_color = Color(1.0, 0.15, 0.08)
	_light.omni_range = 9.0
	_light.shadow_enabled = false
	add_child(_light)


func _process(delta: float) -> void:
	left -= delta
	if left <= 0.0:
		queue_free()
		return
	var flash := 1.0 if fmod(left, 0.7) < 0.35 else 0.0
	_light.light_energy = 2.5 * flash
	_lamp.emission_energy_multiplier = 3.0 * flash
	_call -= delta
	if _call <= 0.0:
		_call = EVERY
		get_tree().call_group("ears", "hear", global_position, LOUD)
