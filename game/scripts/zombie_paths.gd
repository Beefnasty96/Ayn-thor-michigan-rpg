class_name ZombiePaths
extends RefCounted
## Ways for zombies around walls, furniture and fences to one place. The search begins at the place and spreads in small cells
## toward whoever asked (A*, the wrong way around), so what it found serves everybody else who goes there too. Closed doors,
## windows and low fences are part of the ways: whoever comes to one has to break it or tumble over it first (see
## ZombieMind). The searches are worked on a little in every frame.
##
## TWIN: native/src/paths.cpp does the same in C++, many times faster, and is what runs where the library is there (Native.on).
## This script is the fallback. Whoever changes one changes the other, and runs `--zombies=twin`, which compares their ways.

const CELL := 0.4                    ## meters
const ROOM := 0.27                   ## half of what a zombie needs
const ASIDE := 0.13                  ## in a narrow place it may stand so far from the middle of a cell
const FAR := 70.0                    ## from the place
const TIRES := 7000                  ## cells looked at for one who asks: then there is no way
const AHEAD := [28, 20, 14, 10, 7, 5, 3, 2, 1, 0]             ## cells further on that it tries to walk to straight
const UP := 0.5                      ## a step it gets up
const FALL := 1.3                    ## and one it gets down
const HIGHEST := 1.3                 ## fence it falls over
const OLD := 20.0                    ## seconds: then everything is looked at anew, furniture may have moved
const MOST := 7                      ## places at a time
const BAND := 0.7                    ## floors less than this apart are one
## What it costs, in fifths of a cell, to get through.
const SHUT_DOOR := 90
const SHUT_WINDOW := 110
const OPEN_WINDOW := 45
const OVER := 35
const ASIDES := [Vector2.ZERO, Vector2(ASIDE, 0), Vector2(-ASIDE, 0), Vector2(0, ASIDE), Vector2(0, -ASIDE), Vector2(ASIDE, ASIDE), Vector2(-ASIDE, ASIDE), Vector2(ASIDE, -ASIDE), Vector2(-ASIDE, -ASIDE)]
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

class Flood:
	var goal: Vector3
	var cost := {}                   ## cell -> cost from here to the place
	var next := {}                   ## cell -> the cell one goes to from it
	var gate := {}                   ## cell -> what is in between, see _gate()
	var spot := {}                   ## cell -> where in it one stands: Vector3(aside, height, aside)
	var queue := {}                  ## cost so far and at least still to come -> cells
	var at := 0                      ## where in the queue it has got to
	var done := false                ## nobody waits, or there is nothing left to look at
	var used := 0.0
	var asks := []                   ## cells of those who wait for a way
	var spent := 0                   ## cells looked at for the first of them
	var hopeless := {}               ## cells from which there is none
	var shut := {}                   ## cells that are finished

	func ask(c: Vector3i) -> void:
		if hopeless.has(c) or queue.is_empty():
			return
		for a: Vector3i in asks:
			if absi(a.x - c.x) <= 2 and absi(a.z - c.z) <= 2:
				return
		if asks.size() >= 24:
			return
		asks.append(c)
		done = false
		if asks.size() == 1:
			aim()

	## Sorts what is still to be looked at by the first who waits.
	func aim() -> void:
		spent = 0
		var all := []
		for c: int in queue:
			all.append_array(queue[c])
		queue.clear()
		at = 1 << 30
		for n: Vector3i in all:
			put(n)

	func put(n: Vector3i) -> void:
		if shut.has(n):
			return
		var c: int = cost[n]
		if not asks.is_empty():
			var x := absi(n.x - asks[0].x)
			var z := absi(n.z - asks[0].z)
			c += 5 * maxi(x, z) + 2 * mini(x, z)
		if queue.has(c):
			queue[c].append(n)
		else:
			queue[c] = [n]
		at = mini(at, c)

	func answered() -> void:
		asks.pop_front()
		while not asks.is_empty() and near(asks[0]):
			asks.pop_front()
		if asks.is_empty():
			done = true
		else:
			aim()

	func near(c: Vector3i) -> bool:
		for x in range(-1, 2):
			for z in range(-1, 2):
				for b in range(-1, 2):
					if shut.has(Vector3i(c.x + x, c.y + b, c.z + z)):
						return true
		return false

var world: WorldStreamer
var space: PhysicsDirectSpaceState3D:
	set(to):
		space = to
		if _native != null:
			_native.set_space(to)
var skip: Array[RID] = []:           ## the player
	set(to):
		skip = to
		if _native != null:
			_native.set_skip(to)
var _native: RefCounted              ## the same in C++, see TWIN above; null where the library is missing
var floods: Array[Flood] = []
var _spots := {}                     ## cell -> Vector4(height, 1 if there is room, how far aside from the middle), as looked at from about that height
var _gates := {}                     ## [cell, direction] -> gate or {}
var _banned := {}                    ## id of a gate -> until when nobody tries it
var _age := 0.0
var _time := 0.0
var _body := CylinderShape3D.new()
var _arms := CylinderShape3D.new()
var _shape := PhysicsShapeQueryParameters3D.new()


func _init(streamer: WorldStreamer, native := Native.on) -> void:
	world = streamer
	if native:
		_native = ClassDB.instantiate(&"NativePaths")
		_native.setup(world.openings, deep, FenceKit.OPEN_LAYER)
	_body.radius = ROOM
	_body.height = 1.15
	_arms.radius = 1.0
	_arms.height = 0.6
	_shape.shape = _body
	_shape.collision_mask = 1 | FenceKit.OPEN_LAYER


## Something changed: a door burst, a window broke, the scene moved.
func forget() -> void:
	if _native != null:
		_native.forget()
		return
	_spots.clear()
	_gates.clear()
	floods.clear()
	_age = 0.0


## Works on the floods for so many microseconds. (A negative `spend`: for so many cells, for tests that want the same every time.)
func work(delta: float, spend: int) -> void:
	if _native != null:
		_native.work(delta, spend)
		return
	_time += delta
	_age += delta
	if _age > OLD:
		_age = 0.0
		_spots.clear()
		_gates.clear()
	var until := Time.get_ticks_usec() + maxi(spend, 0)
	var left := -spend
	for f in floods.duplicate():
		if _time - f.used > 4.0:
			floods.erase(f)
		while not f.done and (left > 0 if spend < 0 else Time.get_ticks_usec() < until):
			left -= 1
			_spread(f)


func ban(id: Variant, seconds := 25.0) -> void:
	if _native != null:
		_native.ban(id, seconds)
		return
	_banned[id] = _time + seconds
	_gates.clear()
	floods.clear()


## The flood for this place, a new one if there is none.
func flood_to(goal: Vector3, near := 1.2) -> Flood:
	var best: Flood = null
	for f in floods:
		var d := f.goal.distance_to(goal)
		if d < near and (best == null or d < best.goal.distance_to(goal)):
			best = f
	if best == null:
		# While they follow somebody who walks, the last one serves until the new one has got as far.
		if floods.size() >= MOST:
			var oldest := floods[0]
			for f in floods:
				if f.used < oldest.used:
					oldest = f
			if _time - oldest.used < 0.6:
				return null
			floods.erase(oldest)
		best = Flood.new()
		best.goal = goal
		var c := _cell(goal)
		for off: Vector2i in [Vector2i.ZERO] + DIRS + [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1), Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
			var s := _spot(c.x + off.x, c.z + off.y, goal.y)
			if s.y > 0.0:
				var n := Vector3i(c.x + off.x, roundi(s.x / BAND), c.z + off.y)
				best.cost[n] = 0
				best.spot[n] = Vector3(s.z, s.x, s.w)
				best.queue[0] = [n]
				break
		best.done = true
		floods.append(best)
	best.used = _time
	return best


## The next place to go to from `from` on the way to the goal: {"to": Vector3}, or with "gate" what has to be got through
## there, or {} if there is no way (or none was found yet: "wait"). "trail": the places on the way after that one.
func way(from: Vector3, goal: Vector3) -> Dictionary:
	if _native != null:
		return _native.way(from, goal)
	var f := flood_to(goal)
	if f == null:
		return {"wait": true}
	var n: Variant = _nearest(f, from)
	if n == null:
		var c := _cell(from)
		if f.hopeless.has(c) or f.queue.is_empty():
			return {}
		f.ask(c)
		return {"wait": true}
	var chain := [n]
	for _i in 40:
		if f.gate.has(n) or not f.next.has(n):
			break
		n = f.next[n]
		chain.append(n)
	for i: int in [chain.size() - 1] + AHEAD:
		if i >= chain.size() or (i == chain.size() - 1 and i > AHEAD[0]):
			continue
		var p := _place(chain[i], f)
		if i > 0:
			# (Where the way takes a detour around something that doesn't show, water or a hole, not straight across.)
			if (int(f.cost[chain[0]]) - int(f.cost[chain[i]])) * CELL / 5.0 > from.distance_to(p) * 1.4 + 1.2 or not is_clear(from, p):
				continue
		var trail := PackedVector3Array()
		for k in range(i, chain.size(), 2):
			trail.append(_place(chain[k], f))
		var out := {"to": p, "trail": trail}
		if f.gate.has(chain[i]):
			out["gate"] = f.gate[chain[i]]
		elif i == 0 and f.next.has(chain[0]):
			out.to = _place(f.next[chain[0]], f)
		return out
	return {}


## Can one walk straight from here to there?
func is_clear(a: Vector3, b: Vector3) -> bool:
	if _native != null:
		return _native.is_clear(a, b)
	if absf(a.y - b.y) > 0.9 + 0.5 * Vector2(a.x - b.x, a.z - b.z).length():
		return false
	var way_ := Vector3(b.x - a.x, 0, b.z - a.z)
	if way_.length_squared() < 0.01:
		return true
	var side := way_.normalized().cross(Vector3.UP) * ROOM
	for off: Vector3 in [Vector3.UP * 0.5 + side, Vector3.UP * 0.5 - side, Vector3.UP * 1.3]:
		if not ray(a + off, b + off).is_empty():
			return false
	return absf(a.y - b.y) < UP or way_.length() > 8.0 or _climbs(a, b)


## Does the ground between two places near each other rise and fall gently enough to walk? (Not up onto a ramp from its side.)
func _climbs(a: Vector3, b: Vector3) -> bool:
	var parts := ceili(Vector2(b.x - a.x, b.z - a.z).length() / 0.3)
	var y := a.y
	for k in range(1, parts + 1):
		var p := a.lerp(b, float(k) / parts)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, maxf(y, p.y) + 1.0, p.z), Vector3(p.x, y - FALL, p.z), 1, skip))
		if hit.is_empty() or not _steps(y, hit.position.y):
			return false
		y = hit.position.y
	return true


func ray(a: Vector3, b: Vector3, mask := 1 | FenceKit.OPEN_LAYER) -> Dictionary:
	if _native != null:
		return _native.ray(a, b, mask)
	var q := PhysicsRayQueryParameters3D.create(a, b, mask, skip)
	q.hit_back_faces = true
	return space.intersect_ray(q)


## Room for somebody standing here? `wide`: with the arms stretched out.
func is_free(at: Vector3, wide := false) -> bool:
	if _native != null:
		return _native.is_free(at, wide)
	_shape.shape = _arms if wide else _body
	_shape.transform.origin = at + Vector3.UP * (1.2 if wide else 1.0)
	_shape.exclude = skip
	return space.intersect_shape(_shape, 1).is_empty()


## For tests that fail: how far the flood to a place has got.
func report(goal: Vector3) -> String:
	if _native != null:
		return _native.report(goal)
	var f := flood_to(goal)
	return "no flood" if f == null else "flood %d cells, done %s, gates %s" % [f.cost.size(), f.done, f.gate.values().map(func(g): return g.id)]


## The ground in a column and whether one can stand there, see _spot().
func spot(x: int, z: int, y: float) -> Vector4:
	return _native.spot(x, z, y) if _native != null else _spot(x, z, y)


static func _cell(p: Vector3) -> Vector3i:
	return Vector3i(floori(p.x / CELL), roundi(p.y / BAND), floori(p.z / CELL))


static func _place(n: Vector3i, f: Flood) -> Vector3:
	return Vector3((n.x + 0.5) * CELL, 0.0, (n.z + 0.5) * CELL) + f.spot[n]


func _nearest(f: Flood, p: Vector3) -> Variant:
	var c := _cell(p)
	var best: Variant = null
	var best_d := INF
	for r in [1, 2]:
		for x in range(-r, r + 1):
			for z in range(-r, r + 1):
				for b in [0, -1, 1]:
					var n := Vector3i(c.x + x, c.y + b, c.z + z)
					if not f.cost.has(n) or absf(f.spot[n].y - p.y) > UP + 0.05:
						continue
					var at := _place(n, f)
					var d := at.distance_to(p) + 0.02 * float(f.cost[n])
					if d < best_d and (r == 1 and absi(x) + absi(z) == 0 or ray(p + Vector3.UP * 0.7, at + Vector3.UP * 0.7).is_empty()):
						best_d = d
						best = n
		if best != null:
			return best
	return null


## The ground in a column, looked for from about the height y, and whether one can stand there.
func _spot(x: int, z: int, y: float) -> Vector4:
	var key := Vector3i(x, roundi(y / BAND), z)
	if _spots.has(key):
		return _spots[key]
	var p := Vector3((x + 0.5) * CELL, y, (z + 0.5) * CELL)
	var out := Vector4(y, 0.0, 0.0, 0.0)
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.0, p + Vector3.DOWN * (FALL + 0.2), 1, skip)
	var hit := space.intersect_ray(q)
	if not hit.is_empty() and (hit.normal as Vector3).y > 0.55:
		p.y = hit.position.y
		out.x = p.y
		for aside: Vector2 in ASIDES:
			var at := p + Vector3(aside.x, 0, aside.y)
			if is_free(at):
				if not deep(at):
					out = Vector4(p.y, 1.0, aside.x, aside.y)
				break
	_spots[key] = out
	return out


## Too deep to wade: they don't swim.
func deep(p: Vector3) -> bool:
	var w := world.water_at(world.to_world(p))
	return not w.is_empty() and float(w[0]) - p.y > 0.9


func _spread(f: Flood) -> void:
	if f.queue.is_empty() or f.spent > TIRES:
		f.hopeless[f.asks[0]] = true
		if f.queue.is_empty():
			for c: Vector3i in f.asks:
				f.hopeless[c] = true
			f.asks.clear()
			f.done = true
		else:
			f.answered()
		return
	while not f.queue.has(f.at):
		f.at += 1
	var list: Array = f.queue[f.at]
	if list.is_empty():
		f.queue.erase(f.at)
		return
	var n: Vector3i = list.pop_back()
	if f.shut.has(n):
		return                           # reached another way meanwhile
	f.shut[n] = true
	f.spent += 1
	var y: float = f.spot[n].y
	var here := _place(n, f)
	if Vector2(here.x - f.goal.x, here.z - f.goal.z).length() > FAR:
		return
	var open := {}
	for d: Vector2i in DIRS:
		var s := _spot(n.x + d.x, n.z + d.y, y)
		if s.y > 0.0 and _steps(s.x, y) and _joined(here, n.x + d.x, n.z + d.y, s):
			open[d] = true
			_reach(f, n, Vector3i(n.x + d.x, roundi(s.x / BAND), n.z + d.y), Vector3(s.z, s.x, s.w), 5, {})
			continue
		var g := _gate(n, d, here)
		if not g.is_empty():
			_reach(f, n, g.cell, g.spot, int(g.cost), g)
	for d: Vector2i in [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
		if open.has(Vector2i(d.x, 0)) and open.has(Vector2i(0, d.y)):
			var s := _spot(n.x + d.x, n.z + d.y, y)
			if s.y > 0.0 and _steps(s.x, y) and _joined(here, n.x + d.x, n.z + d.y, s):
				_reach(f, n, Vector3i(n.x + d.x, roundi(s.x / BAND), n.z + d.y), Vector3(s.z, s.x, s.w), 7, {})
	if absi(n.x - f.asks[0].x) <= 1 and absi(n.z - f.asks[0].z) <= 1 and absi(n.y - f.asks[0].y) <= 1:
		f.answered()


## Two that stand aside may have a thin wall between them.
func _joined(here: Vector3, x: int, z: int, s: Vector4) -> bool:
	var there := Vector3((x + 0.5) * CELL + s.z, s.x, (z + 0.5) * CELL + s.w)
	if Vector2(there.x - here.x, there.z - here.z).length() < CELL * 1.05:
		return true
	return ray(here + Vector3.UP * 0.9, there + Vector3.UP * 0.9).is_empty()


static func _steps(from: float, to: float) -> bool:
	return to - from < UP and from - to < FALL


func _reach(f: Flood, n: Vector3i, m: Vector3i, spot: Vector3, more: int, g: Dictionary) -> void:
	var c: int = int(f.cost[n]) + more
	if f.shut.has(m) or (f.cost.has(m) and int(f.cost[m]) <= c):
		return
	f.cost[m] = c
	f.next[m] = n
	f.spot[m] = spot
	if g.is_empty():
		f.gate.erase(m)
	else:
		f.gate[m] = g
	f.put(m)


## A door, a window or a low fence between this cell and one a little farther in that direction, or {}. Zombies come from
## there: {"type", "id", "cell", "from", "to", "cost", and "key", "n" of a door, "window", or "top" of a fence}.
func _gate(n: Vector3i, d: Vector2i, here: Vector3) -> Dictionary:
	var id := [n, d]
	if _gates.has(id):
		return _gates[id]
	var out := {}
	for far: int in [2, 3]:
		var x := n.x + d.x * far
		var z := n.z + d.y * far
		var there := Vector3((x + 0.5) * CELL, here.y, (z + 0.5) * CELL)
		var hit := ray(here + Vector3.UP * 0.9, there + Vector3.UP * 0.9)
		var low := ray(here + Vector3.UP * 0.5, there + Vector3.UP * 0.5) if hit.is_empty() else hit
		if low.is_empty():
			break                        # furniture or the like: around it
		var s := _spot(x, z, here.y)
		if s.y == 0.0:
			continue
		there += Vector3(s.z, s.x - there.y, s.w)
		var what := low.collider as Node
		if what == null:
			break
		if what.is_in_group("doors") and what.has_meta("key"):
			if world.openings.is_sealed(what.get_meta("key"), int(low.shape)):
				break                    # steel: they don't get through that
			out = {"type": "door", "key": what.get_meta("key"), "n": int(low.shape), "cost": SHUT_DOOR}
			out["id"] = "%s:%d" % [out.key, out.n]
		elif what.is_in_group("fences"):
			var top := 0.6
			while top < HIGHEST + 0.1 and not ray(here + Vector3.UP * top, there + Vector3.UP * top).is_empty():
				top += 0.15
			if top > HIGHEST or not ray(there + Vector3.UP * 1.5, here + Vector3.UP * 1.5).is_empty():
				break
			out = {"type": "fence", "top": here.y + top, "cost": OVER, "id": Vector3i(low.position * 1.5)}
		else:
			for up: float in [1.35, 1.75, 1.0]:
				var glass := ray(here + Vector3.UP * up, there + Vector3.UP * up, 1)
				if glass.is_empty():
					continue
				var w := world.openings.window_near(glass.position)
				if w.is_empty():
					continue
				var now := world.openings.state(w)
				out = {"type": "window", "window": w, "cost": SHUT_WINDOW if now == Openings.SHUT else OPEN_WINDOW, "id": "%s_%d" % [w.key, w.id]}
				break
			if out.is_empty():
				break
		if float(_banned.get(out.id, 0.0)) > _time:
			out = {}
			break
		out["from"] = there
		out["spot"] = Vector3(s.z, s.x, s.w)
		out["to"] = here
		out["cell"] = Vector3i(x, roundi(there.y / BAND), z)
		out.cost += 5 * far
		break
	_gates[id] = out
	return out
