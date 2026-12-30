class_name ZombieMind
extends RefCounted
## What one zombie wants. They stand about and wander in loose groups until they see somebody or hear something. Then they
## come, through doors, windows and over low fences. What they don't see they don't know: whoever gets out of sight is looked
## for where they were seen last, then a little farther the way they went, then around there, and is forgotten.
## ZombieCrowd lets them think and step and knows what there is to see and hear; the body is ZombieShow's.

enum { IDLE, WANDER, SEEK, HUNT, THUMP }

const KNOWS := 0.7                   ## seconds it can still tell where somebody is who went out of sight
const SLOWEST := 0.72                ## m/s when it is after somebody. They shamble, all of them ...
const FASTEST := 1.12                ## ... and nobody runs.
const DOUBTS := 0.35                 ## this wary it stops and stares
const LOOKS := 0.70                  ## and this wary it goes to look what that was
const CLOSE := 0.85                  ## how near it goes to whoever it hunts, meters
const ARMS := 1.05                   ## and how near it stands to what it bangs on
const BLOWS := 0.55                  ## seconds between two blows, as in the move "thump"
const WANDERS := 0.44                ## m/s
const REACHES := 0.88                ## how far its hands and face are ahead of it when it is after somebody ...
const HITS := 1.00                   ## ... when it bangs on something ...
const ELBOWS := 0.44                 ## ... to the sides ...
const BACK := 0.27                   ## ... behind it ...
const STANDS := 0.36                 ## ... and when it isn't: so far it stays from walls, or leans back
const GROUP := 20                    ## at most so many follow one another

var z: ZombieShow
var crowd: ZombieCrowd
var state := IDLE:
	set(v):
		if v != state:
			state = v
			tell()
var goal := Vector3.ZERO             ## where it wants to be
var step_to := Vector3.INF           ## the next bit of the way there
var gate := {}                       ## what it bangs on: see ZombiePaths._gate(), or {"type": "car", "car"}
var seen := -INF                     ## when it saw somebody last
var spot := Vector3.ZERO             ## where that was ...
var heading := Vector3.ZERO          ## ... and which way they went, m/s
var wary := 0.0                      ## 0 to 1: at 1 it is sure that there is somebody
var keen := false                    ## it lost somebody and looks for them, rather than for what made a noise
var fast := 0.9                      ## m/s when it hunts: every one has its own
var gait := "hunt"
var leader: ZombieMind
var followers := 0
var strayed := false                 ## it is no longer where it was put
var next := 0.0                      ## when it moves again
var last := 0.0
var _think := 0.0
var _until := 0.0                    ## when it gives up
var _trail := PackedVector3Array()   ## the rest of the way as it was found last
var _around_until := 0.0             ## until then it doesn't walk straight there: something is in the way that doesn't show
var _arrives := 1.3                  ## how near the goal is near enough: they don't all want the same spot
var _pondered := 0.0
var _wait := 0.0                     ## seconds it still stands there
var _searches := 0
var _side := 1.0                     ## to which side it tries to get around things
var _stuck := 0.0
var _hits := 0.0
var _speed := 0.0
var _lean := Vector3.ZERO            ## how far its body is drawn beside where it is, not to stick through a wall
var _more := Vector3.ZERO                     ## and how much more than thought that has to be
var _felt_at := Vector3.INF          ## where it stood, and turned to, when it last felt for walls
var _felt_yaw := 0.0
var _felt_until := 0.0
var _drop := 0.0                     ## how fast it falls
var _from := Vector3.ZERO            ## it is drawn on the way from here to _at
var _at := Vector3.ZERO
var _t := 1.0
var _over := 0.1
var _yaw := 0.0
var _hurt := -1                      ## what was broken when it last looked, see _move_body()
var _arms := true
var _limps := ""
var _stands := "idle"


func _init(who: ZombieShow, crowd_: ZombieCrowd) -> void:
	z = who
	crowd = crowd_
	fast = crowd.rng.randf_range(SLOWEST, FASTEST) * (0.88 if z.actor.kind == "zombie_big" else 1.0)
	gait = "walk" if fast < 0.82 else "lurch" if crowd.rng.randf() < 0.5 else "hunt"
	_pondered = crowd.time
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
	_trail.clear()
	strayed = true
	tell()


func shift(by: Vector3) -> void:
	_at -= by
	_from -= by
	goal -= by
	spot -= by
	_trail.clear()
	if step_to != Vector3.INF:
		step_to -= by
	gate = {}
	tell()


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
	# (Whatever is set, changed or not, goes down to its bones, its skin and its body in the physics: only what changed.)
	if _t < 1.0:
		_t = minf(_t + delta / _over, 1.0)
		if _from != _at:
			z.global_position = _from.lerp(_at, _t)
	var yaw := z.rotation.y
	if absf(angle_difference(yaw, _yaw)) > 0.0005:
		z.rotation.y = rotate_toward(yaw, _yaw, delta * (3.8 if state >= HUNT else 1.7) * (0.45 if z.down else 1.0))
	if z.actor.position != _lean:
		z.actor.position = z.actor.position.move_toward(_lean, delta * 3.0)
	_move_body()


## Where C++ moves its body between two steps (ZombieShow._hand_over): what show() would go by, whenever that changes.
## It then asks for _move_body() once, when it next moves that body.
func tell() -> void:
	if z == null or not z._plain:
		return
	ZombieShow.bodies.aim(z, _from, _at, _t, _over, _yaw, 3.8 if state >= HUNT else 1.7, _lean)


func _move_body() -> void:
	var a := z.actor
	# (What is broken changes with a hit, not with a frame.)
	var hurt := z.injuries.broken.size() + 100 * z.injuries.severed.size()
	if hurt != _hurt:
		_hurt = hurt
		_arms = z.injuries.arm_works("l") or z.injuries.arm_works("r")
		_limps = "" if z.injuries.works("ankle", "l") and z.injuries.works("ankle", "r") else "limp_l" if not z.injuries.works("ankle", "l") else "limp_r"
	if z.down:
		if _arms and _speed > 0.05:
			a.pace("crawl", _speed)
		else:
			a.play("lie", 0.3)
	elif state == THUMP and _speed < 0.05:
		a.play("thump", 0.25)
	elif _speed < 0.08:
		a.play("stare" if state == SEEK else _stands, 0.35)
	elif _limps != "":
		a.pace(_limps, _speed)
	elif state >= SEEK and _speed > 0.3:
		a.pace(gait, _speed)
	else:
		a.pace("plod" if _stands == "stare" else "walk", _speed)


# ------------------------------------------------------------------ thinking

## A noise. `sure`: it goes there as fast as it can.
func hear(at: Vector3, sure := false) -> void:
	if z.dead or state >= HUNT or (keen and state == SEEK and not sure):
		return                           # it has something better to do
	if state == SEEK and _flat(goal - at) < 1.5 and _wait <= 0.0:
		return                           # on its way there
	goal = at
	keen = false
	heading = Vector3.ZERO
	_arrives = crowd.rng.randf_range(1.0, 4.5)
	state = SEEK
	_until = crowd.time + 20.0 + _flat(at - _at) / 0.4
	gate = {}
	step_to = Vector3.INF
	_searches = 2
	_wait = 0.0
	_think = minf(_think, crowd.rng.randf_range(0.1, 0.9))


func notice() -> void:
	var fresh := state != THUMP and crowd.time - seen > 6.0
	wary = 1.0
	_keep_in_sight()
	if state == HUNT:
		return
	state = HUNT
	gate = {}
	_wait = 0.0
	step_to = Vector3.INF
	if fresh:
		crowd.groan(self)


func _keep_in_sight() -> void:
	seen = crowd.time
	spot = crowd.prey
	heading = crowd.prey_goes
	goal = spot


## Nobody to be seen any more: to where they were last.
func _lose() -> void:
	state = SEEK
	keen = true
	gate = {}
	step_to = Vector3.INF
	goal = crowd.last_seen(spot)
	_arrives = crowd.rng.randf_range(0.7, 1.8)
	_searches = crowd.rng.randi_range(2, 4)
	_wait = 0.0
	_until = crowd.time + 25.0 + _flat(goal - _at) / 0.4


func _look() -> void:
	var gone_by := crowd.time - _pondered
	_pondered = crowd.time
	var plain := crowd.sees(self)
	if plain <= 0.0:
		if state in [IDLE, WANDER] and wary > LOOKS:
			hear(crowd.last_seen(spot))
		wary = maxf(wary - gone_by * 0.2, 0.0)
		if state <= SEEK:
			crowd.listen(self)
		return
	if state < HUNT:
		wary += minf(gone_by, 1.0) * (0.22 + 3.5 * plain * plain) * (2.0 if state == SEEK else 1.0)
		spot = crowd.prey
		if wary < 1.0:
			if wary > DOUBTS and state != SEEK:
				state = IDLE             # it stares
				step_to = Vector3.INF
				_wait = maxf(_wait, 2.0)
				_yaw = atan2(_at.x - spot.x, _at.z - spot.z)
			return
	if state != THUMP or (gate.get("type", "") != "car" and crowd.paths.is_clear(_at, crowd.prey)):
		notice()                         # (through a window it sees them too, and goes on banging)
	_keep_in_sight()


func _ponder() -> void:
	_think = crowd.rng.randf_range(0.28, 0.50)
	_look()
	var here := _at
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
			if crowd.time > _until:
				_rest()
			elif _at_the_truck():
				state = THUMP            # they went in there, and it is shut
				gate = {"type": "car", "car": crowd.shelter}
				_until = maxf(_until, crowd.time + 60.0)
			elif _wait <= 0.0 and (_flat(goal - here) < 0.6 or _flat(goal - here) < _arrives and crowd.paths.is_clear(here, goal)):
				_look_around()
			elif _wait <= 0.0:
				_find_way()
		HUNT:
			if crowd.time - seen > KNOWS or not crowd.present:
				_lose()
				_find_way()
				return
			spot = crowd.prey            # (they just went around the corner)
			goal = spot
			if crowd.shelter != null and crowd.shelter.gap(here) < ARMS + 0.35 and not crowd.shelter_open(here) and not z.down:
				state = THUMP
				gate = {"type": "car", "car": crowd.shelter}
				return
			_find_way()
		THUMP:
			if not _still_shut():
				gate = {}
				step_to = Vector3.INF
				if crowd.time - seen < KNOWS:
					state = HUNT
				else:
					state = SEEK
					_wait = 0.0
					_until = crowd.time + 25.0 + _flat(goal - here) / 0.4
			elif crowd.time > _until:
				gate = {}
				_rest()


## Does it stand at the shut truck that it saw or heard somebody in?
func _at_the_truck() -> bool:
	var c := crowd.shelter as Car
	return c != null and c.roomy and not z.down and c.gap(_at) < ARMS + 0.35 and c.aboard(goal + Vector3.UP * 0.3) and not crowd.shelter_open(_at)


## Nobody here. It goes on the way they went, looks around, tries near by, and in the end forgets.
func _look_around() -> void:
	step_to = Vector3.INF
	_trail.clear()
	if heading.length() > 0.5:
		var on := _at + heading.normalized() * 6.0
		heading = Vector3.ZERO
		var ground := crowd.ground(on)
		if not is_nan(ground):
			on.y = ground
			if crowd.paths.is_free(on):
				goal = crowd.last_seen(on)
				_yaw = atan2(_at.x - on.x, _at.z - on.z)
				_wait = crowd.rng.randf_range(0.2, 1.2)
				return
	_searches -= 1
	if _searches <= 0:
		_rest()
		return
	_wait = crowd.rng.randf_range(1.5, 4.5)
	_yaw += crowd.rng.randf_range(0.6, 2.4) * (1.0 if crowd.rng.randf() < 0.5 else -1.0)
	_arrives = 0.7
	var off := Vector2.from_angle(crowd.rng.randf() * TAU) * crowd.rng.randf_range(2.5, 7.0)
	var to := _at + Vector3(off.x, 0, off.y)
	goal = to if crowd.paths.is_clear(_at, to) else _at


func _rest() -> void:
	state = IDLE
	keen = false
	wary = minf(wary, DOUBTS)
	step_to = Vector3.INF
	_trail.clear()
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
	var far := _flat(goal - _at)
	if far > ZombiePaths.FAR - 2.0 or (crowd.time > _around_until and far < 30.0 and paths.is_clear(_at, goal)):
		step_to = goal                   # (very far away it goes by the direction alone)
		_trail.clear()
		return
	var way := paths.way(_at, goal)
	if not way.has("to"):
		# Not found yet: on along the way it knew before, or toward the goal if there is none.
		var on := _trail.size() - 1
		while on >= 0 and not paths.is_clear(_at, _trail[on]):
			on -= 1
		step_to = _trail[on] if on >= 0 else goal
		if on < 0 and far > 0.5:
			var toward := (goal - _at) * Vector3(1, 0, 1) / far
			if not paths.is_clear(_at, _at + toward * 0.9):
				step_to = Vector3.INF    # it doesn't push its face into the wall
				_yaw = atan2(-toward.x, -toward.z)
				_until -= 0.5            # and gives up earlier
		return
	step_to = way.to
	_trail = way.trail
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
			want = fast * (1.0 if keen else 0.85) if _wait <= 0.0 else 0.0
		HUNT:
			want = fast
		THUMP:
			_bang(dt)
			want = 0.6
			to = _stand_at_gate()
	if z.down:
		want = 0.32 if (z.injuries.arm_works("l") or z.injuries.arm_works("r")) and state != IDLE else 0.0
	elif state >= SEEK and not (z.injuries.works("ankle", "l") and z.injuries.works("ankle", "r")):
		want *= 0.6
	if to == Vector3.INF:
		want = 0.0
	var way := Vector3(to.x - _at.x, 0, to.z - _at.z) if want > 0.0 else Vector3.ZERO
	var far := way.length()
	if state == HUNT:
		var gap := _flat(crowd.prey - _at)
		if crowd.present and crowd.time - seen < KNOWS and gap < CLOSE and absf(crowd.prey.y - _at.y) < 1.2:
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
	_mind_walls()
	tell()


## A wall, a shut door or a corner is nearer than its hands and elbows reach: the body leans away from there.
func _mind_walls() -> void:
	if state == IDLE and _felt_at == _at and absf(angle_difference(_felt_yaw, z.rotation.y)) < 0.05 and crowd.time < _felt_until:
		return
	_felt_at = _at
	_felt_yaw = z.rotation.y
	_felt_until = crowd.time + 3.0       # (furniture may have come, or a door opened)
	_lean = Vector3.ZERO
	if z.down or crowd.player.global_position.distance_squared_to(_at) > 2500.0 or crowd.paths.is_free(_at, true):
		return
	var after := state >= SEEK
	for turn: float in [0.0, 0.5, -0.5, 1.2, -1.2]:
		var reach := (HITS if state == THUMP else REACHES if after else STANDS) if absf(turn) < 1.0 else ELBOWS
		var way := Vector3.FORWARD.rotated(Vector3.UP, turn)
		for up: float in [0.95, 1.4]:
			var from := _at + Vector3.UP * up
			var hit := crowd.paths.ray(from, from + z.global_basis * way * reach, 1)
			if hit.is_empty():
				continue
			var much := reach - Vector2(hit.position.x - _at.x, hit.position.z - _at.z).length()
			if much > -_lean.dot(way):   # (what the other rays asked for may do for this one)
				_lean -= way * (much + _lean.dot(way))
	# Fists that swing out farther than that show it themselves.
	_more = _more.move_toward(Vector3.ZERO, 0.003)
	for hand: String in ["hand_l", "hand_r"]:
		var at := z.actor.bone_place(hand).origin
		var out := (at - _at) * Vector3(1, 0, 1)
		var from := _at + Vector3.UP * (at.y - _at.y)
		var tip := at + out.normalized() * 0.12
		var hit := crowd.paths.ray(from, tip, 1)
		if not hit.is_empty():
			var n := (hit.normal as Vector3) * Vector3(1, 0, 1)
			n = (n if n.dot(out) < 0.0 else -n).normalized()
			_more += n * z.global_basis * maxf((hit.position - tip).dot(n), 0.0)
	_more = _more.limit_length(0.35)
	_lean = (_lean + _more).limit_length(0.7)
	# And not with its back through the wall behind it.
	var far := _lean.length()
	if far > 0.02:
		var back := _lean / far
		for up: float in [0.6, 1.3]:
			var hit := crowd.paths.ray(_at + Vector3.UP * up, _at + Vector3.UP * up + z.global_basis * back * (far + BACK), 1)
			if not hit.is_empty():
				far = minf(far, maxf(Vector2(hit.position.x - _at.x, hit.position.z - _at.z).length() - BACK, 0.0))
		_lean = back * far


## It got into a wall or a piece of furniture that wasn't there before: to the nearest free place on the same side.
func _get_out() -> void:
	var paths := crowd.paths
	for far: float in [0.12, 0.25, 0.4, 0.6]:
		for k in 8:
			var there := _at + Vector3(far, 0, 0).rotated(Vector3.UP, k * TAU / 8.0)
			if paths.is_free(there + Vector3.UP * 0.05) and paths.ray(_at + Vector3.UP * 0.9, there + Vector3.UP * 0.9).is_empty() and paths.ray(there + Vector3.UP * 0.9, _at + Vector3.UP * 0.9).is_empty():
				_at = there
				return
	# The ramp of a truck came down on it: it is on top of that.
	var hit := paths.ray(_at + Vector3.UP * 1.2, _at + Vector3.UP * 0.05, 1)
	if not hit.is_empty() and String(hit.collider.name).begins_with("Ramp") and (hit.normal as Vector3).y > 0.55 and paths.is_free(hit.position + Vector3.UP * 0.05):
		_at = hit.position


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
		if not stood:
			_get_out()
			stood = paths.is_free(_at)
		for turn: float in [0.0, 0.6 * _side, -0.6 * _side, 1.2 * _side, -1.2 * _side]:
			var d := move.rotated(Vector3.UP, turn) * (1.0 if turn == 0.0 else 0.75)
			var there := _at + d
			if (long > 0.3 or not stood) and not paths.ray(_at + Vector3.UP * 0.7, there + Vector3.UP * 0.7 + d.normalized() * 0.2).is_empty():
				continue
			if stood and not paths.is_free(there + Vector3.UP * 0.05):
				continue
			var ground := crowd.ground(there)
			if is_nan(ground) or ground - _at.y > ZombiePaths.UP + 0.1 or (state < SEEK and _at.y - ground > 0.7) or paths.deep(Vector3(there.x, ground, there.z)):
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
			_around_until = crowd.time + 6.0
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
