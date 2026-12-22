class_name ZombieShow
extends Node3D
## A zombie to shoot at: stands where it is put and goes through its moves, as far as its injuries let it. Only a
## destroyed brain stops it for good. It doesn't hunt yet.

## [move, seconds]. Which list it follows depends on what still works.
const STANDING := [["idle", 4.4], ["walk", 5.1], ["idle", 2.2], ["attack", 1.5], ["run", 2.9]]
const LIMPING := [["limp", 7.6], ["idle", 2.2], ["attack", 1.5]]
const CRAWLING := [["crawl", 7.2], ["crawl_attack", 1.4], ["crawl", 3.6], ["crawl_attack", 1.4]]
const HELPLESS := [["lie", 6.4]]
const TOUGH := {"zombie_big": 1.35}  ## its joints and bones; the brain is no tougher than any other
const LIE := 45.0                    ## seconds a body stays

var actor: Character
var streamer: WorldStreamer
var injuries: Injuries
var dead := false
var down := false                    ## on the ground, for good
var _act := -1
var _left := 0.0
var _gone := 0.0
var _wounds: Array[Vector4] = []


func setup(world: WorldStreamer, kind: String) -> void:
	streamer = world
	actor = Character.create(kind)
	add_child(actor)
	injuries = Injuries.new(TOUGH.get(kind, 1.0))
	add_to_group("zombies")
	actor.brain = BodyHits.of(actor).brain   # also works the body out now, not at the first shot
	BoneView.on(self)
	streamer.origin_shifted.connect(_shift)


func _shift(shift: Vector3) -> void:
	global_position -= shift
	if actor.limp != null:
		actor.limp.shift(shift)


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
	var acts := _acts()
	_act = (_act + 1) % acts.size()
	_left = acts[_act][1]
	var move: String = acts[_act][0]
	if move == "limp":
		move = "limp_l" if not injuries.works("ankle", "l") else "limp_r"
	elif move == "crawl_attack":
		move = "crawl_attack_r" if injuries.arm_works("r") else "crawl_attack_l"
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


func _acts() -> Array:
	if down:
		return CRAWLING if injuries.arm_works("l") or injuries.arm_works("r") else HELPLESS
	return STANDING if injuries.works("ankle", "l") and injuries.works("ankle", "r") else LIMPING


## A bullet went through: `part` is from passes(), and the speeds are before and after. Returns what it did.
func shot(part: Dictionary, speed: float, left: float) -> Dictionary:
	var joules := Ballistics.energy(speed) - Ballistics.energy(left)
	var was_dead := dead
	var did := injuries.bullet(actor, part.bone, part.enter, part.exit, joules)
	_mark(part.uv, part.uv_scale, 0.075 if did.destroyed else 0.028)
	if left > 0.0:
		_mark(part.uv_out, part.uv_scale, 0.09 if did.destroyed else 0.04)
	react(did.destroyed)
	return {"kind": actor.kind, "flesh": part.part, "part": did.part, "damage": did.damage, "destroyed": did.destroyed,
		"left": injuries.left[did.part] if did.part != "" else 0.0, "killed": dead and not was_dead,
		"speed": speed, "speed_out": left, "joules": joules}


## Show what changed in `injuries`: call it after hurting any part.
func react(destroyed: bool) -> void:
	if destroyed:
		if actor.limp == null and not injuries.limp().is_empty():
			actor.limp = LimpLayer.on(actor)
		if actor.limp != null:
			actor.limp.hang(injuries.limp())
	if dead:
		return
	if injuries.dead():
		dead = true
		actor.act("die_down" if down else "die")
	elif not down and not injuries.can_stand():
		down = true
		_act = -1
		_left = 1.5
		actor.act("fall_down")
	elif destroyed:
		_act = -1                        # it may have to move another way now
		_left = 0.55 if not down else 0.0
		if not down:
			actor.act("hit", 0.06)
	elif not down:
		actor.act("hit", 0.06)
		_left = 0.55


## A hole and a stain on the skin.
func _mark(uv: Vector2, uv_scale: float, size: float) -> void:
	_wounds.append(Vector4(uv.x, uv.y, clampf(uv_scale, 0.15, 1.5), size))
	if _wounds.size() > 12:
		_wounds.pop_front()
	actor.show_wounds(_wounds)
