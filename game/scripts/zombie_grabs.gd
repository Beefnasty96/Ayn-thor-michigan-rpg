class_name ZombieGrabs
extends Node
## Whoever a zombie gets within reach of gets its hands and teeth (one with a ZombieMind has to be after them). What it does then goes by the
## odds of Project Zomboid: where it gets hold of somebody, whether it scratches, tears or bites, what clothes keep out,
## and what gets into the blood.

## It tried: `part` is where, `kind` what it did, "" if it missed or clothes kept it out.
signal tried(zombie: ZombieShow, part: String, kind: String)

const REACH := 1.30                  ## meters, level, from the middle of one to the middle of the other
const HIGH := 1.4                    ## and up or down
const LONGER := 0.25                 ## so much farther one has to get away while the hands are coming
const ROUND := 0.12                  ## seconds in which it looks at all of them once
const BETWEEN := [1.5, 2.8]          ## seconds until the same one tries again
const MISS := 0.15
const MISS_CRAWLING := 0.50
const BITES := 0.15                  ## of what gets through; more from behind, and for each other one that is there
const BITES_BEHIND := 0.10
const BITES_CROWD := 0.08
const BITES_MOST := 0.50
const TEARS := 0.35                  ## of the rest
const STRONG := {"zombie_big": 1.3}
const DRAG := 4                      ## so many at once pull somebody down ...
const DRAGS := 0.10                  ## ... that often with each hold they get, less if the victim is strong
const BREATH := 2.0                  ## what it costs to tear loose
## Where one that stands gets hold of somebody, and one that crawls.
const HIGH_PARTS := ["hand_l", "hand_r", "forearm_l", "forearm_r", "upper_arm_l", "upper_arm_r", "chest", "belly", "head", "neck"]
const LOW_PARTS := ["foot_l", "foot_r", "lower_leg_l", "lower_leg_r", "foot_l", "foot_r", "lower_leg_l", "lower_leg_r", "thigh_l", "thigh_r"]

var player: Player
var wait := 0.0                      ## seconds in which they leave the player alone
var _all: Array[Node] = []
var _next := 0
var _rest := {}                      ## id of a zombie -> the time before which it does nothing
var _coming: Array[Dictionary] = []  ## {"zombie", "left"}: hands that are on their way
var _time := 0.0
var _rng := RandomNumberGenerator.new()


func setup(player_: Player) -> void:
	player = player_
	_rng.randomize()


func use_seed(seed_: int) -> void:
	_rng.seed = seed_


## Can they get at the player at all?
func _open() -> bool:
	if player.flying or player.health.dead or player.health.safe or wait > 0.0:
		return false
	var v := player.vehicle
	return v == null or ((not v.shelters or v is Car) and v.linear_velocity.length() < 2.0)


func _physics_process(delta: float) -> void:
	_time += delta
	wait -= delta
	if player == null or not _open():
		_coming.clear()
		return
	for c: Dictionary in _coming.duplicate():
		c.left -= delta
		if c.left <= 0.0:
			_coming.erase(c)
			if is_instance_valid(c.zombie):
				_land(c.zombie)
	# A few of them in each step, so that hundreds don't cost anything.
	if _next >= _all.size():
		_all = get_tree().get_nodes_in_group("zombies")
		_next = 0
		if _rest.size() > 200:
			_rest.clear()
	var here := player.global_position
	for _n in ceili(_all.size() * minf(delta / ROUND, 1.0)):
		if _next >= _all.size():
			break
		var z: Variant = _all[_next]
		_next += 1
		if is_instance_valid(z) and (z as Node3D).global_position.distance_squared_to(here) < 6.0:
			_look(z)


## Level and up: how far it is from the player. INF if it can't get there.
func _gap(z: ZombieShow) -> float:
	var off := z.global_position - player.global_position
	return INF if absf(off.y) > HIGH else Vector2(off.x, off.z).length()


func _look(z: ZombieShow) -> void:
	if z.dead or z.is_queued_for_deletion() or float(_rest.get(z.get_instance_id(), 0.0)) > _time or _gap(z) > REACH:
		return
	if z.mind != null and not z.mind.wants() or z.lying != "":
		return
	if player.vehicle != null and player.vehicle.shelters and not (z.mind != null and z.mind.crowd.shelter_open(z.global_position)):
		return
	if z.down and not z.injuries.arm_works("l") and not z.injuries.arm_works("r"):
		return
	if _between(z):
		return
	_rest[z.get_instance_id()] = _time + 1.0 + _rng.randf_range(BETWEEN[0], BETWEEN[1])
	_coming.append({"zombie": z, "left": z.lunge(player.global_position)})


## A wall, a fence or a window pane between them?
func _between(z: ZombieShow) -> bool:
	var skip: Array[RID] = [player.get_rid()]
	if player.vehicle != null:
		skip.append(player.vehicle.get_rid())
	var q := PhysicsRayQueryParameters3D.create(z.global_position + Vector3.UP * (0.4 if z.down else 1.2), player.global_position + Vector3.UP * (0.6 if z.down else 1.2),
		1 | FenceKit.OPEN_LAYER, skip)
	q.hit_back_faces = true
	return not player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## The hands get there: is anybody still there?
func _land(z: ZombieShow) -> void:
	if not z.lunging() or _gap(z) > REACH + LONGER or _between(z):
		return
	if _rng.randf() < (MISS_CRAWLING if z.down else MISS):
		tried.emit(z, "", "")
		return
	strike(z, _where(z.down))


func _where(low: bool) -> String:
	if low:
		return LOW_PARTS[_rng.randi() % LOW_PARTS.size()]
	if _rng.randf() < 0.10:
		return BodyHealth.PARTS.keys()[_rng.randi() % BodyHealth.PARTS.size()]
	var part: String = HIGH_PARTS[_rng.randi() % HIGH_PARTS.size()]
	if part in ["head", "neck"] and _rng.randf() < 0.70:
		part = HIGH_PARTS[_rng.randi() % HIGH_PARTS.size()]
	return part


## How likely it bites, with all that are around.
func bites(z: ZombieShow) -> float:
	var others := _all.filter(func(o): return is_instance_valid(o) and o != z and not o.dead and _gap(o) < REACH + 0.6).size()
	var to := z.global_position - player.global_position
	var behind := to.dot(player.global_basis.z) > 0.0
	return minf(BITES + (BITES_BEHIND if behind else 0.0) + BITES_CROWD * others, BITES_MOST)


## How many stand close enough to hold on.
func around() -> int:
	return _all.filter(func(o): return is_instance_valid(o) and not o.low() and _gap(o) < REACH + 0.15).size()


## It has the player by that part of the body.
func strike(z: ZombieShow, part: String) -> void:
	var kind := "bite" if _rng.randf() < bites(z) else "cut" if _rng.randf() < TEARS else "scratch"
	var kept_out := 1.0 - (1.0 - ClothesGuard.stops(player.body.outfit, part, kind == "bite", player.care)) * (1.0 - float(player.armor.call(part)))
	if player.carry != null:
		player.carry.struck(part)
	if _rng.randf() < kept_out:
		tried.emit(z, part, "")
		return
	var much: float = BodyHealth.KINDS[kind].harm * _rng.randf_range(0.8, 1.25) * float(STRONG.get(z.actor.kind, 1.0))
	player.health.hurt(part, much, kind, "a zombie")
	player.stamina.spend(BREATH)
	if not z.low() and _rng.randf() < DRAGS * (1.5 - 0.1 * player.skills.level("strength")) and around() >= DRAG:
		player.health.drag_down()
	player.health.catch_illness(kind)
	tried.emit(z, part, kind)
