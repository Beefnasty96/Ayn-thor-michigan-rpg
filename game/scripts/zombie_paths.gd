class_name ZombiePaths
extends RefCounted
## Ways for zombies around walls, furniture and fences to one place. The place is flooded outward in small cells, so any
## number of zombies can ask for the way to it. Closed doors, windows and low fences are part of the ways: whoever comes
## to one has to break it or tumble over it first (see ZombieMind). A flood is worked on a little in every frame.

const CELL := 0.4                    ## meters
const ROOM := 0.22                   ## half of what a zombie needs
const FAR := 20.0                    ## from the place
const UP := 0.5                      ## a step it gets up
const FALL := 1.3                    ## and one it gets down
const HIGHEST := 1.3                 ## fence it falls over
const OLD := 20.0                    ## seconds: then everything is looked at anew, furniture may have moved
const MOST := 3                      ## places at a time
const BAND := 0.7                    ## floors less than this apart are one
## What it costs, in fifths of a cell, to get through.
const SHUT_DOOR := 90
const SHUT_WINDOW := 110
const OPEN_WINDOW := 45
const OVER := 35
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

class Flood:
	var goal: Vector3
	var cost := {}                   ## cell -> cost from here to the place
	var next := {}                   ## cell -> the cell one goes to from it
	var gate := {}                   ## cell -> what is in between, see _gate()
	var y := {}                      ## cell -> the ground's height there
	var queue := {}                  ## cost -> cells
	var at := 0                      ## the cost it has got to
	var done := false
	var used := 0.0

var world: WorldStreamer
var space: PhysicsDirectSpaceState3D
var skip: Array[RID] = []            ## the player
var floods: Array[Flood] = []
var _spots := {}                     ## cell -> Vector2(height, 1 if there is room), as looked at from about that height
var _gates := {}                     ## [cell, direction] -> gate or {}
var _banned := {}                    ## id of a gate -> until when nobody tries it
var _age := 0.0
var _time := 0.0
var _body := CylinderShape3D.new()
var _shape := PhysicsShapeQueryParameters3D.new()


func _init(streamer: WorldStreamer) -> void:
	world = streamer
	_body.radius = ROOM
	_body.height = 1.15
	_shape.shape = _body
	_shape.collision_mask = 1 | FenceKit.OPEN_LAYER


## Something changed: a door burst, a window broke, the scene moved.
func forget() -> void:
	_spots.clear()
	_gates.clear()
	floods.clear()
	_age = 0.0


## Works on the floods for so many microseconds.
func work(delta: float, spend: int) -> void:
	_time += delta
	_age += delta
	if _age > OLD:
		_age = 0.0
		_spots.clear()
		_gates.clear()
	var until := Time.get_ticks_usec() + spend
	for f in floods.duplicate():
		if _time - f.used > 4.0:
			floods.erase(f)
		while not f.done and Time.get_ticks_usec() < until:
			_spread(f)


func ban(id: Variant, seconds := 25.0) -> void:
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
				best.y[n] = s.x
				best.queue[0] = [n]
				break
		best.done = best.queue.is_empty()
		floods.append(best)
	best.used = _time
	return best


## The next place to go to from `from` on the way to the goal: {"to": Vector3}, or with "gate" what has to be got through
## there, or {} if there is no way (or none was found yet: "wait").
func way(from: Vector3, goal: Vector3) -> Dictionary:
	var f := flood_to(goal)
	if f == null:
		return {"wait": true}
	var n: Variant = _nearest(f, from)
	if n == null:
		return {} if f.done else {"wait": true}
	var chain := [n]
	for _i in 7:
		if f.gate.has(n) or not f.next.has(n):
			break
		n = f.next[n]
		chain.append(n)
	for i in range(chain.size() - 1, -1, -1):
		var p := _place(chain[i], f)
		if i > 0 and not is_clear(from, p):
			continue
		var out := {"to": p}
		if f.gate.has(chain[i]):
			out["gate"] = f.gate[chain[i]]
		elif i == 0 and f.next.has(chain[0]):
			out.to = _place(f.next[chain[0]], f)
		return out
	return {}


## Can one walk straight from here to there?
func is_clear(a: Vector3, b: Vector3) -> bool:
	if absf(a.y - b.y) > 0.9 + 0.5 * Vector2(a.x - b.x, a.z - b.z).length():
		return false
	var way_ := Vector3(b.x - a.x, 0, b.z - a.z)
	if way_.length_squared() < 0.01:
		return true
	var side := way_.normalized().cross(Vector3.UP) * ROOM
	for off: Vector3 in [Vector3.UP * 0.5 + side, Vector3.UP * 0.5 - side, Vector3.UP * 1.3]:
		if not ray(a + off, b + off).is_empty():
			return false
	return true


func ray(a: Vector3, b: Vector3, mask := 1 | FenceKit.OPEN_LAYER) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, mask, skip)
	q.hit_back_faces = true
	return space.intersect_ray(q)


## Room for somebody standing here?
func is_free(at: Vector3) -> bool:
	_shape.transform.origin = at + Vector3.UP * 1.0
	_shape.exclude = skip
	return space.intersect_shape(_shape, 1).is_empty()


static func _cell(p: Vector3) -> Vector3i:
	return Vector3i(floori(p.x / CELL), roundi(p.y / BAND), floori(p.z / CELL))


static func _place(n: Vector3i, f: Flood) -> Vector3:
	return Vector3((n.x + 0.5) * CELL, f.y[n], (n.z + 0.5) * CELL)


func _nearest(f: Flood, p: Vector3) -> Variant:
	var c := _cell(p)
	var best: Variant = null
	var best_d := INF
	for r in [1, 2]:
		for x in range(-r, r + 1):
			for z in range(-r, r + 1):
				for b in [0, -1, 1]:
					var n := Vector3i(c.x + x, c.y + b, c.z + z)
					if not f.cost.has(n) or absf(f.y[n] - p.y) > 0.8:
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
func _spot(x: int, z: int, y: float) -> Vector2:
	var key := Vector3i(x, roundi(y / BAND), z)
	if _spots.has(key):
		return _spots[key]
	var p := Vector3((x + 0.5) * CELL, y, (z + 0.5) * CELL)
	var out := Vector2(y, 0.0)
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.0, p + Vector3.DOWN * (FALL + 0.2), 1, skip)
	var hit := space.intersect_ray(q)
	if not hit.is_empty() and (hit.normal as Vector3).y > 0.55:
		p.y = hit.position.y
		out.x = p.y
		if is_free(p) and not deep(p):
			out.y = 1.0
	_spots[key] = out
	return out


## Too deep to wade: they don't swim.
func deep(p: Vector3) -> bool:
	var w := world.water_at(world.to_world(p))
	return not w.is_empty() and float(w[0]) - p.y > 0.9


func _spread(f: Flood) -> void:
	while not f.queue.has(f.at):
		if f.queue.is_empty():
			f.done = true
			return
		f.at += 1
	var list: Array = f.queue[f.at]
	if list.is_empty():
		f.queue.erase(f.at)
		return
	var n: Vector3i = list.pop_back()
	if f.cost[n] < f.at:
		return                           # reached another way meanwhile
	var y: float = f.y[n]
	var here := _place(n, f)
	if Vector2(here.x - f.goal.x, here.z - f.goal.z).length() > FAR:
		return
	var open := {}
	for d: Vector2i in DIRS:
		var s := _spot(n.x + d.x, n.z + d.y, y)
		if s.y > 0.0 and _steps(s.x, y):
			open[d] = s.x
			_reach(f, n, Vector3i(n.x + d.x, roundi(s.x / BAND), n.z + d.y), s.x, 5, {})
			continue
		var g := _gate(n, d, here)
		if not g.is_empty():
			_reach(f, n, g.cell, (g.from as Vector3).y, int(g.cost), g)
	for d: Vector2i in [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
		if open.has(Vector2i(d.x, 0)) and open.has(Vector2i(0, d.y)):
			var s := _spot(n.x + d.x, n.z + d.y, y)
			if s.y > 0.0 and _steps(s.x, y):
				_reach(f, n, Vector3i(n.x + d.x, roundi(s.x / BAND), n.z + d.y), s.x, 7, {})


static func _steps(from: float, to: float) -> bool:
	return to - from < UP and from - to < FALL


func _reach(f: Flood, n: Vector3i, m: Vector3i, y: float, more: int, g: Dictionary) -> void:
	var c: int = int(f.cost[n]) + more
	if f.cost.has(m) and int(f.cost[m]) <= c:
		return
	f.cost[m] = c
	f.next[m] = n
	f.y[m] = y
	if g.is_empty():
		f.gate.erase(m)
	else:
		f.gate[m] = g
	if not f.queue.has(c):
		f.queue[c] = []
	f.queue[c].append(m)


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
		there.y = s.x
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
		out["to"] = here
		out["cell"] = Vector3i(x, roundi(there.y / BAND), z)
		out.cost += 5 * far
		break
	_gates[id] = out
	return out
