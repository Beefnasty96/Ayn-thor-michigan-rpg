class_name ZombieCrowd
extends Node
## All zombies that have a mind (ZombieMind): what there is to see and hear for them, and in which order they think and
## step, so that hundreds of them don't cost too much. As in Project Zomboid they see badly and in front of them only,
## hear steps, shots, engines and breaking glass, call each other, and take doors and windows apart together.

const SEES := 32.0                   ## meters, in daylight, somebody who stands up and walks
const SNEAKS := 0.40                 ## so much of that somebody who sneaks, ...
const STILL := 0.75                  ## ... and somebody who doesn't move
const FEELS := 1.3                   ## this close it notices them behind its back too
const SHOT := 75.0                   ## how far a shot is heard. Other noises say how loud they are against it.
const ENGINE := 38.0
const CALLS := 9.0                   ## how far a groan calls others
const THUMPS := 0.20                 ## how loud banging on a door is, against a shot
const BANGS := {"door": 60.0, "bay": 160.0, "window": 4.0, "car": 26.0}      ## blows it takes, all of theirs together
const STRONG := {"zombie_big": 1.7}
const APART := 0.55                  ## meters between two of them
const SPEND := 1900                  ## microseconds of a FRAME for all of them, however many physics steps it has (below 60 frames
									## per second there are several: with so much for each step they would make a slow frame slower) ...
const SPEND_NATIVE := 1770            ## ... or this where C++ finds the ground under their steps (Native.on): they step as often in it
const SPEND_PATHS := 650             ## ... and for finding ways ...
const SPEND_PATHS_NATIVE := 380      ## ... where C++ does that (Native.on): it gets as far in this time
const CLOSE := 14.0                  ## these step the most often
const LEAVE := 150.0                 ## farther away than this from the player they stand still

var live := false                    ## zombies get minds. Not in most automated tests.
var player: Player
var world: WorldStreamer
var bullets: Bullets
var openings: Openings
var paths: ZombiePaths
var rng := RandomNumberGenerator.new()
var minds: Array[ZombieMind] = []
var time := 0.0
var present := false                 ## there is somebody to hunt ...
var prey := Vector3.ZERO             ## ... whose feet are here
var eyes := Vector3.ZERO
var prey_goes := Vector3.ZERO        ## m/s along the ground
var shelter: Vehicle                 ## the closed car they sit in, or null
var broke := []                      ## for tests: what they got through
var _pace := 0.0                     ## m/s
var _light := 1.0
var _light_timer := 0.0
var _next := 0
var _next_close := 0
var _close: Array[ZombieMind] = []   ## those around the player: they come first when there is too little time for all
var _frame := -1
var _since := 0.0
var _cells := {}                     ## where they stand: Vector2i(meters) -> minds
var _cells_timer := 0.0
var _harm := {}                      ## id of a gate -> blows it has taken
var _turns := 0
var _groans := 0.0
var _bangs := 0.0
var _sightings := []                 ## [place, time], see last_seen()
var _climbs := {}                    ## id of a gate -> until when somebody is on it


func setup(player_: Player, world_: WorldStreamer, bullets_: Bullets) -> void:
	player = player_
	world = world_
	bullets = bullets_
	openings = world.openings
	paths = ZombiePaths.new(world)
	paths.skip = [player.get_rid()]
	player.crowd = self
	rng.randomize()
	GunSound.prepare(["groan0", "groan1", "groan2", "groan3", "thump", "shove", "stomp", "glass", "door", "wall", "flesh"])
	add_to_group("crowd")
	add_to_group("ears")
	world.origin_shifted.connect(_shift)
	world.digs.changed.connect(func(_at, _much, _added): paths.forget())
	ZombieShow.bodies = ClassDB.instantiate(&"NativeBodies") if Native.on else null
	if ZombieShow.bodies != null:
		var mover := ZombieBodies.new()
		mover.name = "Bodies"
		get_parent().add_child.call_deferred(mover)
	print("Zombies find their ways with: ", Native.label(), "   (the library is older than its source: run native/build.sh)" if Native.on and Native.stale() else "")


func _shift(by: Vector3) -> void:
	paths.forget()
	for s: Array in _sightings:
		s[0] -= by


func adopt(z: ZombieShow) -> void:
	z.mind = ZombieMind.new(z, self)
	z.mind.last = time
	minds.append(z.mind)


func _physics_process(delta: float) -> void:
	time += delta
	_since += delta
	if minds.is_empty() or player == null or Engine.get_process_frames() == _frame:
		return
	_frame = Engine.get_process_frames()
	delta = _since
	_since = 0.0
	var began := Time.get_ticks_usec()
	paths.space = player.get_world_3d().direct_space_state
	_look_at_player(delta)
	if shelter == null and player.vehicle == null:
		shelter = Car.shut_in(player)        # hidden in the back of a truck
	_cells_timer -= delta
	if _cells_timer <= 0.0:
		_cells_timer = 0.15
		_sort()
	var turns := openings.turns + (player.fences.opened.size() * 100000 if player.fences != null else 0)
	if turns != _turns:                  # somebody opened or closed something
		_turns = turns
		paths.forget()
	var ease := 1.0 - 0.4 * FramePace.strain
	var spend_paths := int((SPEND_PATHS_NATIVE if Native.on else SPEND_PATHS) * ease)
	paths.work(delta, spend_paths)
	_groans -= delta
	_bangs -= delta
	if _groans <= 0.0:
		_moan()
	# (From the beginning of this step: sorting them and finding ways come out of the same time, or every fifth frame is longer.)
	var spend := int((SPEND_NATIVE if Native.on else SPEND) * ease)
	var until := maxi(began + spend + spend_paths, Time.get_ticks_usec() + spend / 2)
	for _i in _close.size():
		_next_close = (_next_close + 1) % _close.size()
		_turn_of(_close[_next_close])
		if Time.get_ticks_usec() > until - spend / 4:
			break                        # (the others get a quarter in any case)
	for _i in minds.size():
		_next = (_next + 1) % minds.size()
		if _turn_of(minds[_next]) and Time.get_ticks_usec() > until:
			break


## Lets it think and step if it is time for that.
func _turn_of(m: ZombieMind) -> bool:
	if m.next > time or not is_instance_valid(m.z):
		return false
	var d := m.z.global_position.distance_to(player.global_position)
	if d > LEAVE:
		m.next = time + 1.0 + rng.randf()
		m.last = time
		return false
	var every := 0.05 if d < CLOSE else 0.10 if d < 40.0 else 0.30
	if m.state == ZombieMind.IDLE:
		every = maxf(every, 0.2)
	m.step(minf(time - m.last, 0.6), every)
	m.last = time
	m.next = time + every
	return true


func _look_at_player(delta: float) -> void:
	_light_timer -= delta
	if _light_timer <= 0.0:
		_light_timer = 0.4
		_light = clampf(world.daylight_at(player.global_position + Vector3.UP), 0.0, 1.0)
		if player.lamp.visible:
			_light = maxf(_light, 0.9)
	present = not player.flying and not player.health.dead
	prey = player.global_position
	eyes = player.eyes()
	var v := player.vehicle
	shelter = v if v != null and v.shelters else null
	prey_goes = (v.linear_velocity if v != null else player.velocity) * Vector3(1, 0, 1)
	_pace = prey_goes.length()


func _sort() -> void:
	_cells.clear()
	_close.clear()
	for i in range(minds.size() - 1, -1, -1):
		var m := minds[i]
		if not is_instance_valid(m.z) or m.z.dead or m.z.is_queued_for_deletion():
			minds.remove_at(i)
			m.gone()
			continue
		if m.z.global_position.distance_squared_to(player.global_position) < CLOSE * CLOSE:
			_close.append(m)
		var c := _cell(m.z.global_position)
		if not _cells.has(c):
			_cells[c] = []
		_cells[c].append(m)


static func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x), floori(p.z))


func near(at: Vector3, reach: float) -> Array:
	var out := []
	var c0 := _cell(at - Vector3(reach, 0, reach))
	var c1 := _cell(at + Vector3(reach, 0, reach))
	for x in range(c0.x, c1.x + 1):
		for y in range(c0.y, c1.y + 1):
			for m: ZombieMind in _cells.get(Vector2i(x, y), []):
				if is_instance_valid(m.z) and not m.z.dead and m.z.global_position.distance_to(at) < reach:
					out.append(m)
	return out


# ------------------------------------------------------------------ seeing and hearing

## How plainly it sees somebody: 0 not at all, 1 right in front of its eyes.
func sees(m: ZombieMind) -> float:
	if not present:
		return 0.0
	var z := m.z
	var head := z.global_position + Vector3.UP * (0.45 if z.down else 1.5)
	var to := eyes - head
	var d := to.length()
	var hunts := m.state >= ZombieMind.HUNT
	var far := SEES * (0.35 + 0.65 * _light) * (1.3 if _pace > 5.5 else 1.0 if _pace > 0.8 else STILL)
	if player.vehicle != null:
		far *= 1.3
	elif player.sneaking:
		far *= SNEAKS
	if hunts:
		far = maxf(far * 1.25, 6.0)
	if d > far:
		return 0.0
	var ahead := Vector2(to.x, to.z).normalized().dot(Vector2(-z.global_basis.z.x, -z.global_basis.z.z).normalized())
	var close := FEELS * (0.6 if player.sneaking else 1.0)
	if ahead < (-0.1 if hunts else 0.25) and d > close:
		return 0.0                       # behind its back
	if not clear_sight(head, eyes) and (player.sneaking or player.vehicle != null or not clear_sight(head, eyes + Vector3.DOWN * 0.6)):
		return 0.0
	if d < close:
		return 1.0
	return clampf(1.0 - d / far, 0.02, 1.0) * lerpf(0.5, 1.0, clampf(ahead, 0.0, 1.0))


## The place where somebody was seen last. Those who lose them at about the same time all go to the same one, so that one
## search for the way there serves them all.
func last_seen(at: Vector3) -> Vector3:
	for s: Array in _sightings:
		if time - float(s[1]) < 3.0 and (s[0] as Vector3).distance_to(at) < 2.5:
			return s[0]
	_sightings.push_front([at, time])
	if _sightings.size() > 6:
		_sightings.pop_back()
	return at


## Nothing in between that hides somebody? Window panes don't.
func clear_sight(a: Vector3, b: Vector3) -> bool:
	var skip: Array[RID] = [player.get_rid()]
	if player.vehicle != null:
		skip.append(player.vehicle.get_rid())
	var way := (b - a).normalized()
	for _n in 4:
		var q := PhysicsRayQueryParameters3D.create(a, b, 1, skip)
		q.hit_back_faces = true
		var hit := paths.space.intersect_ray(q)
		if hit.is_empty():
			return true
		if openings.pane_at(hit.position).is_empty():
			return false
		a = hit.position + way * 0.03
	return false


## Does it hear whoever it can't see?
func listen(m: ZombieMind) -> void:
	if not present:
		return
	var far := 0.0
	if player.vehicle != null:
		far = (ENGINE * (player.vehicle as MotorBoat).state.heard() if player.vehicle is MotorBoat and (player.vehicle as MotorBoat).running else 0.0) if player.vehicle is Boat else ENGINE if not player.vehicle is Car else ENGINE * (player.vehicle as Car).state.heard() if (player.vehicle as Car).running else 0.0
	else:
		far = player.footing.heard()         # by the ground and how fast they go
	var d := m.z.global_position.distance_to(prey)
	if d < far and rng.randf() < 0.5:
		if d > far * 0.5 and not clear_sight(m.z.global_position + Vector3.UP * 1.5, eyes):
			return
		m.hear(last_seen(prey), true)


## A noise at a place in the scene. loud: 1 is a shot.
func hear(at: Vector3, loud: float) -> void:
	for m in minds:
		if is_instance_valid(m.z) and m.z.global_position.distance_to(at) < SHOT * loud * rng.randf_range(0.7, 1.0):
			m.hear(at, loud >= 0.2)


## It has seen somebody, and lets the others know.
func groan(m: ZombieMind) -> void:
	var at := m.z.global_position
	_say(m)
	for o in minds:
		if o != m and is_instance_valid(o.z) and o.state < ZombieMind.HUNT and o.z.global_position.distance_to(at) < CALLS:
			o.hear(m.goal, true)


func _say(m: ZombieMind) -> void:
	bullets.noise("groan%d" % (m.z.get_instance_id() % 4), m.z.global_position + Vector3.UP * (0.3 if m.z.low() else 1.5), -9.0 if m.state >= ZombieMind.HUNT else -15.0)


## Now and then one near by makes itself heard.
func _moan() -> void:
	_groans = rng.randf_range(1.6, 5.0)
	var close := near(player.global_position, 22.0)
	if not close.is_empty():
		_say(close[rng.randi() % close.size()])


## Somebody to follow: groups stay small.
func somebody_near(m: ZombieMind) -> ZombieMind:
	for o: ZombieMind in near(m.z.global_position, 14.0):
		if o != m and o.leader == null and o.followers < ZombieMind.GROUP and o.z.get_instance_id() < m.z.get_instance_id():
			o.followers += 1
			return o
	return null


# ------------------------------------------------------------------ moving

## Out of each other's way, and out of the player's.
func elbows(m: ZombieMind, dt: float) -> Vector3:
	var at := m._at
	var out := Vector3.ZERO
	var c := _cell(at)
	for x in range(-1, 2):
		for y in range(-1, 2):
			for o: ZombieMind in _cells.get(c + Vector2i(x, y), []):
				if o == m or not is_instance_valid(o.z) or o.z.dead or absf(o._at.y - at.y) > 1.5:
					continue
				var d := Vector3(at.x - o._at.x, 0, at.z - o._at.z)
				var far := d.length()
				var room := APART if not o.z.low() else APART * 0.7
				if far < room:
					out += (d / far if far > 0.01 else Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU)) * (room - far)
	return (out * minf(dt * 5.0, 0.5)).limit_length(0.25)


## The ground or floor below a place, with the road drawn on it, or NAN.
func ground(at: Vector3) -> float:
	var hit := paths.space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.9, at + Vector3.DOWN * 6.0, 1, paths.skip))
	if hit.is_empty():
		return NAN
	var y: float = hit.position.y
	var s := world.surface_at(world.to_world(at), y + 0.5)
	return maxf(y, float(s[0])) if not s.is_empty() and absf(float(s[0]) - y) < 0.3 else y


## What is left of the way the player wants to go with those in it who stand there.
func press(wish: Vector3) -> Vector3:
	if minds.is_empty() or wish == Vector3.ZERO:
		return wish
	var here := player.global_position
	for m: ZombieMind in near(here, 1.0):
		var to := m.z.global_position - here
		to.y = 0.0
		var far := to.length()
		if far < 0.6 and far > 0.05:
			var into := wish.dot(to / far)
			if into > 0.0:
				wish -= to / far * into * (0.35 if m.z.low() else 0.92)
	return wish


## Over a sill or a fence, one at a time.
func climb(m: ZombieMind, g: Dictionary, edge: Vector3, feet: Vector3) -> void:
	if float(_climbs.get(g.id, 0.0)) > time:
		return
	_climbs[g.id] = time + 1.1
	m.strayed = true
	broke.append("over_" + String(g.type))
	m.z.tumble(edge, feet)


# ------------------------------------------------------------------ taking things apart

## Is a side window of the car the player sits in gone, near this place?
func shelter_open(at: Vector3) -> bool:
	var c := shelter as Car
	return c != null and _window_of(c, at) == ""


## The window it can get at from there, or "" if that one is broken.
static func _window_of(c: Car, at: Vector3) -> String:
	if c.roomy:
		return c.barrier(at)
	var p := c.to_local(at)
	var part := ("win_f" if p.z < 0.25 else "win_r") + ("l" if p.x < 0.0 else "r")
	if not c.state.parts.has(part):
		part = "win_f" + part.right(1)
	if absf(p.z) > c.long * 0.5 - 0.3:
		part = "windshield" if p.z < 0.0 else "back_glass"
	return part if c.state.has(part) else ""


## One blow at what is in its way.
func blow_on(m: ZombieMind, g: Dictionary) -> void:
	var strong := float(STRONG.get(m.z.actor.kind, 1.0)) * rng.randf_range(0.7, 1.3)
	var at := m.z.global_position + Vector3.UP * 1.2 - m.z.global_basis.z * 0.5
	bullets.noise("thump", at, rng.randf_range(-7.0, -2.0))
	if _bangs <= 0.0:
		_bangs = 1.2
		get_tree().call_group("wildlife", "hear", at, THUMPS)
		for o in minds:                  # others come and help
			if o != m and is_instance_valid(o.z) and o.state < ZombieMind.HUNT and o.z.global_position.distance_to(at) < SHOT * THUMPS:
				o.hear(m.goal, true)
	if g.type == "car":
		var c: Car = g.car as Car
		var part := _window_of(c, m.z.global_position) if c != null else ""
		if part == "trunk":
			if "part" in c.state.hurt(part, strong * 100.0 / BANGS.bay):
				c.give_in()
				bullets.noise("wall", at, 3.0)
				get_tree().call_group("ears", "hear", at, 0.25)
				broke.append("back")
			return
		if part != "" and c.state.hurt(part, strong * 100.0 / BANGS.car).has("glass"):
			bullets.noise("glass", at, 0.0)
			get_tree().call_group("ears", "hear", at, 0.25)
			broke.append("car")
		return
	_harm[g.id] = float(_harm.get(g.id, 0.0)) + strong
	if g.type == "window":
		if _harm[g.id] >= BANGS.window:
			_harm.erase(g.id)
			bullets.smash(g.window, at, -m.z.global_basis.z * 2.0)
			broke.append("window")
	elif _harm[g.id] >= (BANGS.bay if openings.is_bay(g.key, g.n) else BANGS.door):
		_harm.erase(g.id)
		openings.burst(g.key, g.n)
		bullets.noise("wall", at, 3.0)
		bullets.noise("door", at, 0.0)
		bullets.puff(at, -m.z.global_basis.z, Color(0.45, 0.36, 0.26), 20, 2.5)
		get_tree().call_group("ears", "hear", at, 0.25)
		broke.append("door")


## How much of a door still holds, 0 to 1.
func holds(key: String, n: int) -> float:
	return clampf(1.0 - float(_harm.get("%s:%d" % [key, n], 0.0)) / BANGS.door, 0.0, 1.0)
