class_name ZombieShow
extends Node3D
## A zombie on show: stands where it is put and goes through all its moves, over and over.

## [move, seconds]
const ACTS := [["idle", 4.4], ["walk", 5.1], ["run", 2.9], ["attack", 1.5], ["attack", 1.5], ["hit", 0.7], ["die", 4.0]]

var actor: Character
var streamer: WorldStreamer
var _act := -1
var _left := 0.0


func setup(world: WorldStreamer, kind: String) -> void:
	streamer = world
	actor = Character.create(kind)
	add_child(actor)
	streamer.origin_shifted.connect(func(shift: Vector3): global_position -= shift)


func stand(at: Vector3, yaw: float) -> void:
	var s := streamer.surface_at(streamer.to_world(at), at.y + 1.0)
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP, at + Vector3.DOWN * 3.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		at.y = hit.position.y            # a floor or the ground
	if not s.is_empty() and absf(float(s[0]) - at.y) < 0.3:
		at.y = maxf(at.y, float(s[0]))   # the road drawn just above it
	global_position = at
	rotation.y = yaw


func _process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	_act = (_act + 1) % ACTS.size()
	_left = ACTS[_act][1]
	var move: String = ACTS[_act][0]
	if move in Character.LOOPS:
		actor.play(move, 0.3)
	else:
		actor.act(move)
