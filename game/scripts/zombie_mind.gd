class_name ZombieMind
extends RefCounted
## What one zombie wants. They stand about and wander in loose groups until they see somebody or hear something. Then they
## come, through doors, windows and over low fences, remember for a while where they saw them last, look around there and
## forget. ZombieCrowd lets them think and step and knows what there is to see and hear; the body is ZombieShow's.

enum { IDLE, WANDER, SEEK, HUNT, THUMP }

const REMEMBERS := 4.0               ## seconds it still knows where somebody is who went out of sight
const GIVES_UP := 40.0               ## seconds after it saw somebody last
const CLOSE := 0.85                  ## how near it goes to whoever it hunts, meters
const ARMS := 1.05                   ## and how near it stands to what it bangs on
const BLOWS := 0.55                  ## seconds between two blows, as in the move "thump"
const WANDERS := 0.44                ## m/s
const GROUP := 20                    ## at most so many follow one another

var z: ZombieShow
var crowd: ZombieCrowd
var state := IDLE
var goal := Vector3.ZERO             ## where it wants to be
var step_to := Vector3.INF           ## the next bit of the way there
var gate := {}                       ## what it bangs on: see ZombiePaths._gate(), or {"type": "car", "car"}
var seen := -INF                     ## when it saw somebody last
var fast := 1.7                      ## m/s when it hunts: every one has its own
var gait := "hunt"
var leader: ZombieMind
var followers := 0
var strayed := false                 ## it is no longer where it was put
var next := 0.0                      ## when it moves again
var last := 0.0
var _think := 0.0
var _until := 0.0                    ## when it gives up
var _wait := 0.0                     ## seconds it still stands there
var _searches := 0
var _side := 1.0                     ## to which side it tries to get around things
var _stuck := 0.0
var _hits := 0.0
var _speed := 0.0
var _drop := 0.0                     ## how fast it falls
var _from := Vector3.ZERO            ## it is drawn on the way from here to _at
var _at := Vector3.ZERO
var _t := 1.0
var _over := 0.1
var _yaw := 0.0
var _stands := "idle"


func _init(who: ZombieShow, crowd_: ZombieCrowd) -> void:
	z = who
	crowd = crowd_
	fast = crowd.rng.randf_range(1.3, 2.3) * (0.88 if z.actor.kind == "zombie_big" else 1.0)
	gait = "run" if fast > 2.05 else "lurch" if crowd.rng.randf() < 0.4 else "hunt"
	_stands = "idle" if crowd.rng.randf() < 0.6 else "stare"
	_side = 1.0 if crowd.rng.randf() < 0.5 else -1.0
	_wait = crowd.rng.randf_range(1.0, 22.0)
	_think = crowd.rng.randf() * 0.4
	stand()
	z.actor.play(_stands, 0.0)


## Its body was moved by something else: from here on.
func stand() -> void:
	_at = z.global_position
	_from = _at
	_t = 1.0
	_yaw = z.rotation.y
	_speed = 0.0
	_drop = 0.0
	step_to = Vector3.INF
	strayed = true


func shift(by: Vector3) -> void:
	_at -= by
	_from -= by
	goal -= by
	if step_to != Vector3.INF:
		step_to -= by
	gate = {}


## It is dead.
func gone() -> void:
	if leader != null:
		leader.followers -= 1
		leader = null
	gate = {}


## Would it grab somebody who is within reach now?
func wants() -> bool:
	return not z.busy() and (state == HUNT or (state == THUMP and gate.get("type", "") == "car"))


## Between two steps, in every frame.
func show(delta: float) -> void:
	if _t < 1.0:
		_t = minf(_t + delta / _over, 1.0)
		z.global_position = _from.lerp(_at, _t)
	z.rotation.y = rotate_toward(z.rotation.y, _yaw, delta * (3.8 if state >= HUNT else 1.7) * (0.45 if z.down else 1.0))
	_move_body()


func _move_body() -> void:
	var a := z.actor
	if z.down:
		var arms := z.injuries.arm_works("l") or z.injuries.arm_works("r")
		if arms and _speed > 0.05:
			a.pace("crawl", _speed)
		else:
			a.play("lie", 0.3)
	elif state == THUMP and _speed < 0.05:
		a.play("thump", 0.25)
	elif _speed < 0.08:
		a.play("stare" if state == SEEK else _stands, 0.35)
	elif not z.injuries.works("ankle", "l") or not z.injuries.works("ankle", "r"):
		a.pace("limp_l" if not z.injuries.works("ankle", "l") else "limp_r", _speed)
	elif _speed > 0.75:
		a.pace(gait if _speed > 1.0 or gait != "run" else "hunt", _speed)
	else:
		a.pace("plod" if _stands == "stare" else "walk", _speed)


# ------------------------------------------------------------------ thinking

## A noise. `sure`: it goes there as fast as it can.
func hear(at: Vector3, sure := false) -> void:
	if z.dead or (state == HUNT and crowd.time - seen < REMEMBERS):
		return
	if state == THUMP or (state == HUNT and not sure):
		return                           # it has something better to do
	goal = at
	state = SEEK
	_until = crowd.time + 15.0 + _flat(at - _at) / 0.7
	gate = {}
	step_to = Vector3.INF
	_searches = 2
	_wait = 0.0
	_think = minf(_think, crowd.rng.randf_range(0.1, 0.9))


func notice() -> void:
	seen = crowd.time
	_until = seen + GIVES_UP
	if state == HUNT:
		return
	var fresh := state != THUMP
	state = HUNT
	gate = {}
	_wait = 0.0
	step_to = Vector3.INF
	if fresh:
		crowd.groan(self)


func _ponder() -> void:
	_think = crowd.rng.randf_range(0.28, 0.50)
	var here := _at
	if crowd.sees(self):
		if state != THUMP or (gate.get("type", "") != "car" and crowd.paths.is_clear(here, crowd.prey)):
			notice()                     # (through a window it sees them too, and goes on banging)
		seen = crowd.time
		_until = seen + GIVES_UP
		goal = crowd.prey
	elif state in [IDLE, WANDER, SEEK]:
		crowd.listen(self)
	match state:
		IDLE:
			if _wait <= 0.0:
				_stroll()
		WANDER:
			if _flat(goal - here) < 0.7:
				_rest()
			else:
				step_to = goal
		SEEK:
			if _flat(goal - here) < 1.3 and crowd.paths.is_clear(here, goal) or crowd.time > _until:
				_look_around()
			elif _wait <= 0.0:
				_find_way()
		HUNT:
			if crowd.time - seen < REMEMBERS and crowd.present:
				goal = crowd.prey
			elif _flat(goal - here) < 1.2 or crowd.time > _until or not crowd.present:
				state = SEEK
				_searches = 3
				_look_around()
				return
			if crowd.shelter != null and crowd.shelter.gap(here) < ARMS + 0.35 and not crowd.shelter_open(here) and not z.down:
				state = THUMP
				gate = {"type": "car", "car": crowd.shelter}
				return
			_find_way()
		THUMP:
			if not _still_shut():
				state = HUNT if crowd.time - seen < REMEMBERS else SEEK
				gate = {}
				step_to = Vector3.INF
			elif crowd.time > _until:
				state = IDLE
				gate = {}
				_rest()


## Nobody here. It looks around, then tries near by, and in the end forgets.
func _look_around() -> void:
	_searches -= 1
	step_to = Vector3.INF
	if _searches <= 0 or crowd.time > _until:
		_rest()
		return
	state = SEEK
	_wait = crowd.rng.randf_range(1.5, 4.5)
	_yaw += crowd.rng.randf_range(-1.6, 1.6)
	var off := Vector2.from_angle(crowd.rng.randf() * TAU) * crowd.rng.randf_range(2.5, 7.0)
	var to := _at + Vector3(off.x, 0, off.y)
	goal = to if crowd.paths.is_clear(_at, to) else _at


func _rest() -> void:
	state = IDLE
	step_to = Vector3.INF
	_wait = crowd.rng.randf_range(5.0, 32.0)


func _stroll() -> void:
	_wait = crowd.rng.randf_range(4.0, 12.0)
	if z.down and crowd.rng.randf() < 0.6:
		return
	if leader == null or not is_instance_valid(leader.z) or leader.z.dead:
		leader = crowd.somebody_near(self)
	var to: Vector3
	if leader != null:
		if leader.state in [HUNT, SEEK, THUMP]:
			hear(leader.goal)
			return
		if _flat(leader._at - _at) < 4.0 and leader.state != WANDER:
			return
		to = (leader.goal if leader.state == WANDER else leader._at) + Vector3(crowd.rng.randf_range(-3, 3), 0, crowd.rng.randf_range(-3, 3))
	else:
		var off := Vector2.from_angle(crowd.rng.randf() * TAU) * crowd.rng.randf_range(4.0, 16.0)
		to = _at + Vector3(off.x, 0, off.y)
	goal = to
	state = WANDER
	step_to = goal


## The next bit of the way to the goal.
func _find_way() -> void:
	var paths := crowd.paths
	step_to = goal
	if _flat(goal - _at) < 30.0 and paths.is_clear(_at, goal):
		return
	if _flat(goal - _at) > ZombiePaths.FAR - 1.0:
		return                           # that far it goes by the direction alone
	var way := paths.way(_at, goal)
	if not way.has("to"):
		return
	step_to = way.to
	if way.has("gate") and _flat((way.gate.from as Vector3) - _at) < 1.0:
		_come_to(way.gate)


## It is at something that has to be got through.
func _come_to(g: Dictionary) -> void:
	step_to = g.from
	if z.down:
		return
	match g.type:
		"fence":
			crowd.climb(self, g, Vector3((g.from.x + g.to.x) * 0.5, g.top, (g.from.z + g.to.z) * 0.5), g.to)
		"window":
			if crowd.openings.state(g.window) == Openings.SHUT:
				_bang_on(g)
				return
			var w: Dictionary = g.window
			var inward := (_at - crowd.openings.place(w, 0.0, 0.0)).dot(Openings._flat(w.in)) < 0.0
			var through := crowd.openings.way_through(w, crowd.openings.state(w), inward, 0.0, crowd.paths.skip)
			if through.is_empty():
				crowd.paths.ban(g.id)
				return
			crowd.climb(self, g, Vector3(through.hole.x, through.low, through.hole.z), through.feet)
		"door":
			if crowd.openings.is_open(g.key, g.n):
				crowd.paths.forget()
			else:
				_bang_on(g)


func _bang_on(g: Dictionary) -> void:
	state = THUMP
	gate = g
	_hits = 0.0
	_until = maxf(_until, crowd.time + 60.0)


func _still_shut() -> bool:
	match gate.get("type", ""):
		"door":
			return not crowd.openings.is_open(gate.key, gate.n)
		"window":
			return crowd.openings.state(gate.window) == Openings.SHUT
		"car":
			return crowd.shelter == gate.car and crowd.shelter.gap(_at) < ARMS + 0.6 and not crowd.shelter_open(_at)
	return false


# ------------------------------------------------------------------ moving

func step(dt: float, interval: float) -> void:
	if z.busy():
		return
	if _at.distance_squared_to(z.global_position) > 4.0:
		stand()                          # something carried it off
	_think -= dt
	_wait -= dt
	if _think <= 0.0:
		_ponder()
		if z.busy():
			return
	var want := 0.0
	var to := step_to
	match state:
		WANDER:
			want = WANDERS
		SEEK:
			want = maxf(fast * 0.6, 0.8) if _wait <= 0.0 else 0.0
		HUNT:
			want = fast
		THUMP:
			_bang(dt)
			want = 0.6
			to = _stand_at_gate()
	if z.down:
		want = 0.32 if (z.injuries.arm_works("l") or z.injuries.arm_works("r")) and state != IDLE else 0.0
	elif want > 0.7 and not (z.injuries.works("ankle", "l") and z.injuries.works("ankle", "r")):
		want = 0.6
	if to == Vector3.INF:
		want = 0.0
	var way := Vector3(to.x - _at.x, 0, to.z - _at.z) if want > 0.0 else Vector3.ZERO
	var far := way.length()
	if state == HUNT:
		var gap := _flat(crowd.prey - _at)
		if crowd.present and gap < CLOSE and absf(crowd.prey.y - _at.y) < 1.2:
			want = 0.0                   # there
			_yaw = atan2(_at.x - crowd.prey.x, _at.z - crowd.prey.z)
	if far < 0.08:
		want = 0.0
	elif far < 0.35 and state in [HUNT, SEEK]:
		_think = minf(_think, 0.02)      # on to the next bit
	if want > 0.0:
		way /= far
		if _stuck > 0.0:
			way = way.rotated(Vector3.UP, 1.15 * _side)
			_stuck -= dt
		_yaw = atan2(-way.x, -way.z)
		# It has to turn first.
		want *= clampf(0.25 + 0.9 * cos(angle_difference(z.rotation.y, _yaw)), 0.0, 1.0)
	var move := way * minf(want * dt, far) + crowd.elbows(self, dt)
	# Never into whoever it hunts, not even pushed from behind.
	if crowd.present and absf(crowd.prey.y - _at.y) < 1.2:
		var apart := _flat(crowd.prey - _at)
		var after := Vector3(crowd.prey.x - _at.x - move.x, 0, crowd.prey.z - _at.z - move.z)
		if apart < 3.0 and after.length() < minf(apart, CLOSE * 0.8) and apart > 0.05:
			var toward := Vector3(crowd.prey.x - _at.x, 0, crowd.prey.z - _at.z) / apart
			move -= toward * maxf(move.dot(toward) - maxf(apart - CLOSE * 0.8, 0.0), 0.0)
	_go(move, dt, interval, want * dt)


func _stand_at_gate() -> Vector3:
	if gate.get("type", "") == "car":
		var c: Vehicle = gate.car
		_yaw = atan2(_at.x - c.global_position.x, _at.z - c.global_position.z)
		return Vector3.INF if c.gap(_at) < ARMS * 0.6 else c.global_position
	if gate.is_empty():
		return Vector3.INF
	if _flat((gate.from as Vector3) - _at) < 0.45:
		_yaw = atan2(gate.from.x - gate.to.x, gate.from.z - gate.to.z)
		return Vector3.INF
	return gate.from


func _bang(dt: float) -> void:
	_hits += dt
	if _hits < BLOWS:
		return
	_hits -= BLOWS
	if _speed < 0.05 or _hits > BLOWS:
		crowd.blow_on(self, gate)
		_hits = minf(_hits, BLOWS)


## As far as there is room, around what is in the way, and up and down with the ground.
func _go(move: Vector3, dt: float, interval: float, wanted: float) -> void:
	_from = z.global_position
	var long := move.length()
	var moved := 0.0
	if long > 0.004:
		var paths := crowd.paths
		var stood := paths.is_free(_at)
		for turn: float in [0.0, 0.6 * _side, -0.6 * _side, 1.2 * _side, -1.2 * _side]:
			var d := move.rotated(Vector3.UP, turn) * (1.0 if turn == 0.0 else 0.75)
			var there := _at + d
			if long > 0.3 and not paths.ray(_at + Vector3.UP * 0.7, there + Vector3.UP * 0.7 + d.normalized() * 0.2).is_empty():
				continue
			if stood and not paths.is_free(there + Vector3.UP * 0.05):
				continue
			var ground := crowd.ground(there)
			if is_nan(ground) or ground - _at.y > ZombiePaths.UP + 0.1 or (state < HUNT and _at.y - ground > 0.7) or paths.deep(Vector3(there.x, ground, there.z)):
				continue
			if turn != 0.0:
				_side = signf(turn)
			_at = Vector3(there.x, _at.y, there.z)
			_settle(ground, dt)
			moved = d.length()
			strayed = true
			break
	elif _drop > 0.0:
		var ground := crowd.ground(_at)
		if not is_nan(ground):
			_settle(ground, dt)
	_t = 0.0
	_over = maxf(interval, 0.02)
	_speed = lerpf(_speed, moved / maxf(dt, 0.001) if wanted > 0.0 else 0.0, 0.6)
	if wanted > 0.0 and moved < wanted * 0.25:
		if state == WANDER:
			_rest()
		elif _stuck <= 0.0:
			_side = -_side if crowd.rng.randf() < 0.4 else _side
			_stuck = crowd.rng.randf_range(0.4, 1.1)


## Down to the ground: over an edge it falls, and a long fall knocks it off its feet.
func _settle(ground: float, dt: float) -> void:
	if _at.y - ground < 0.6 and _drop <= 0.0:
		_at.y = ground
		return
	_drop += 12.0 * dt
	_at.y -= _drop * dt
	if _at.y <= ground:
		_at.y = ground
		var hard := _drop
		_drop = 0.0
		if hard > 6.0 and not z.down:
			z.global_position = _at
			z.fall(-z.global_basis.z, true)


static func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()
