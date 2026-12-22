class_name ZombieShow
extends Node3D
## A zombie to shoot at: stands where it is put and goes through its moves until it is killed. It doesn't hunt yet.

## [move, seconds]
const ACTS := [["idle", 4.4], ["walk", 5.1], ["idle", 2.2], ["attack", 1.5], ["run", 2.9]]
const HEALTH := {"zombie_man": 100.0, "zombie_woman": 90.0, "zombie_big": 170.0}
## Damage for each joule a bullet leaves behind. A round nose at 830 ft/s leaves about 250 in a chest, and flies on.
const HARM := {"head": 1.6, "neck": 0.55, "torso": 0.11, "arm": 0.07, "leg": 0.08, "hand": 0.05, "foot": 0.05}
const SPINE := 0.025                 ## a bullet this close to the middle of the spine cuts it, meters
const SPINE_HARM := 3.0
const LIE := 45.0                    ## seconds a body stays

var actor: Character
var streamer: WorldStreamer
var health := 100.0
var dead := false
var _act := -1
var _left := 0.0
var _gone := 0.0
var _wounds: Array[Vector4] = []


func setup(world: WorldStreamer, kind: String) -> void:
	streamer = world
	actor = Character.create(kind)
	add_child(actor)
	health = HEALTH[kind] if HEALTH.has(kind) else 100.0
	add_to_group("zombies")
	BodyHits.of(actor)                   # work it out now, not at the first shot
	streamer.origin_shifted.connect(_shift)


func _shift(shift: Vector3) -> void:
	global_position -= shift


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
	if dead:
		_gone += delta
		if _gone > LIE:
			queue_free()
		return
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


## The stretches of this body a bullet flying from a to b goes through.
func passes(a: Vector3, b: Vector3) -> Array:
	var mid := global_position + Vector3.UP * 0.9
	if Geometry3D.get_closest_point_to_segment(mid, a, b).distance_to(mid) > 2.2:
		return []
	return BodyHits.of(actor).trace(actor, a, b)


## A bullet went through: `part` is from passes(), and the speeds are before and after. Returns what it did.
func shot(part: Dictionary, speed: float, left: float) -> Dictionary:
	var joules := Ballistics.energy(speed) - Ballistics.energy(left)
	var where: String = part.part
	var harm: float = joules * HARM[where]
	if where in ["torso", "neck"] and _cuts_spine(part.enter, part.exit):
		where = "spine"
		harm *= SPINE_HARM
	var was_dead := dead
	health = maxf(health - harm, 0.0)
	_mark(part.uv, part.uv_scale, 0.028)
	if left > 0.0:
		_mark(part.uv_out, part.uv_scale, 0.04)
	if not dead:
		if health <= 0.0:
			dead = true
			actor.act("die")
		else:
			actor.act("hit", 0.06)
			_left = 0.55
	return {"kind": actor.kind, "part": where, "damage": harm, "health": health, "killed": dead and not was_dead,
		"speed": speed, "speed_out": left, "joules": joules}


func _cuts_spine(a: Vector3, b: Vector3) -> bool:
	var sk := actor.skeleton
	var last := Vector3.INF
	for bone: String in ["spine_01", "spine_02", "spine_03", "neck_01", "head"]:
		var p := sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone)).origin
		if last != Vector3.INF:
			var c := Geometry3D.get_closest_points_between_segments(a, b, last, p)
			if c[0].distance_to(c[1]) < SPINE:
				return true
		last = p
	return false


## A hole and a stain on the skin.
func _mark(uv: Vector2, uv_scale: float, size: float) -> void:
	_wounds.append(Vector4(uv.x, uv.y, clampf(uv_scale, 0.15, 1.5), size))
	if _wounds.size() > 12:
		_wounds.pop_front()
	actor.show_wounds(_wounds)
