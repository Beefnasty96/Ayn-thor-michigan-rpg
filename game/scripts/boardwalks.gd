class_name Boardwalks
extends RefCounted
## Wooden walkways: river walks, boardwalks in nature areas, docks and foot bridges ("br" of footways and paths), and
## the stairs of paths. The map has each of them as many short lines, at heights that don't always fit together.
## plan() makes one network of them:
##   * lines that touch or cross at about the same height are joined there,
##   * every joint gets one height, and nothing is steeper than SLOPE: over the ground and the water, as high as the map says over
##     roads, and down to the ground where a path or street goes on. If it can't get down in time, the walk goes on along the
##     path until it is down, or gets stairs,
##   * where a walk meets another tile it keeps the height that both know.
## The heights go back into the roads of the tile ("bw": BoardwalkKit draws it, not BridgeBuilder).
## Also places for benches and overlooks ("bays"). Part of BridgeEnds.prepare(). Worker threads.

const SLOPE := 0.08              ## no steeper than this
const STAIRS := 0.62
const DOWN := 0.10               ## where it goes on along a path to get down
const PIECE := 2.5               ## meters between the points of a line
const OVER_GROUND := 0.10
const OVER_WATER := 0.55
const ON_GROUND := 0.03          ## an end that lies on the ground
const SAME := 1.9                ## lines closer in height than this belong together where they cross: nobody fits between
const TILE := 1000.0
const GROUND_STAIRS := 0.45      ## steps on the ground that go up at least this much become real ones

const BAY := Vector2(4.6, 2.3)   ## an overlook beside the walk: along it, and how far out
const BAY_EVERY := 70.0
const LONG := 45.0               ## only walks this long have any

enum { ROAD, WALKS, RAIL }       # as in BridgeEnds

var t: Dictionary
var ways: Array                  # of BridgeEnds._ways()
var lines := []                  # {"c", "half", "pts", "z", "node", "own", "rd", "stairs", "stone"}
var waters: Waters
# joints and points of the lines
var at := PackedVector2Array()
var z := PackedFloat32Array()    # as the map has it, then as solved
var count := PackedInt32Array()  # how many pieces of line start there
var where := {}                  # place -> joints
var from := PackedInt32Array()   # the pieces: from, to, meters, steepest
var to := PackedInt32Array()
var long := PackedFloat32Array()
var steep := PackedFloat32Array()
var bays := []
var open := {}                   # ends at the deck of a road bridge


static func plan(tile: Dictionary, ways_: Array) -> void:
	var b := Boardwalks.new()
	b.t = tile
	b.ways = ways_
	b._collect()
	if b.lines.is_empty():
		return
	b.waters = Waters.new(tile)
	b._join()
	b._number()
	b._landings()
	b._number()
	b._solve()
	b._number()
	b._write()
	b._place_bays()
	tile["walks"] = {"lines": b.lines, "bays": b.bays, "keep": b._keep()}


# ------------------------------------------------------------------ the lines

func _collect() -> void:
	for w: Dictionary in ways:
		if w.kind != WALKS or w.lm or w.has("part_of"):
			continue
		var stairs: bool = w.c == "steps"
		var own: bool = not w.rd.is_empty()
		if not w.br and not (stairs and own and _climbs(w)):
			continue
		var stone: bool = not w.br and not _in_nature(w)
		var first := true
		for part: Array in _cut(w.pts, w.z, own):
			var pts := PackedVector2Array([part[0][0]])
			var zs := PackedFloat32Array([part[1][0]])
			var end: int = part[0].size() - 1
			for q in range(1, end + 1):
				var c: Vector2 = part[0][q]
				var far := pts[-1].distance_to(c)
				if far < 0.12:
					if q == end and pts.size() > 1:
						pts[-1] = c
						zs[-1] = part[1][q]
					continue
				var a := pts[-1]
				var z0 := zs[-1]
				var n := ceili(far / PIECE)
				for k in range(1, n + 1):
					pts.append(a.lerp(c, float(k) / n))
					zs.append(lerpf(z0, part[1][q], float(k) / n))
			if pts.size() < 2:
				continue
			var rd: Dictionary = w.rd
			if own and not first:
				rd = w.rd.duplicate()                # it leaves the tile and comes back
				t.vec.roads.append(rd)
			first = false
			lines.append({"c": w.c, "half": clampf(w.half, 0.6, 6.0), "pts": pts, "z": zs, "own": own, "rd": rd, "stairs": stairs, "stone": stone, "ground": not w.br, "box": StreetEdges._box(pts)})
		if own and first:
			w.rd["bw"] = 1                           # nothing left to draw


## The parts of a line that lie in the tile (`inside`), or around it: [[points, heights], ...]. The map's lines reach a little over
## the edge, and both tiles have that piece.
static func _cut(pts: PackedVector2Array, zs: PackedFloat32Array, inside: bool) -> Array:
	var out := []
	var here := Rect2(0, 0, TILE, TILE)
	var run := PackedVector2Array()
	var high := PackedFloat32Array()
	for q in pts.size() - 1:
		var a := pts[q]
		var b := pts[q + 1]
		var at := [0.0, 1.0]
		for axis in 2:
			for edge: float in [0.0, TILE]:
				if (a[axis] - edge) * (b[axis] - edge) < 0.0:
					at.append((edge - a[axis]) / (b[axis] - a[axis]))
		at.sort()
		for k in at.size() - 1:
			if at[k + 1] - at[k] < 1e-6:
				continue
			if here.has_point(a.lerp(b, (at[k] + at[k + 1]) * 0.5)) != inside:
				if run.size() > 1:
					out.append([run, high])
				run = PackedVector2Array()
				high = PackedFloat32Array()
				continue
			if run.is_empty():
				run.append(a.lerp(b, at[k]))
				high.append(lerpf(zs[q], zs[q + 1], at[k]))
			run.append(a.lerp(b, at[k + 1]))
			high.append(lerpf(zs[q], zs[q + 1], at[k + 1]))
	if run.size() > 1:
		out.append([run, high])
	return out


## Steps on the ground worth building.
func _climbs(w: Dictionary) -> bool:
	var a: Vector2 = w.pts[0]
	var b: Vector2 = w.pts[-1]
	var here := Rect2(1.0, 1.0, TILE - 2.0, TILE - 2.0)
	return here.has_point(a) and here.has_point(b) and absf(_h(a) - _h(b)) > GROUND_STAIRS and a.distance_to(b) > 1.0


## Do paths lead there, or is it in the woods or at the water? Else it is a stair in town.
func _in_nature(w: Dictionary) -> bool:
	for p: Vector2 in [w.pts[0], w.pts[-1]]:
		var k := _land(p)
		if k in [GroundPaint.TREE, GroundPaint.WATER, GroundPaint.WETLAND, GroundPaint.SHRUB]:
			return true
		for o: Dictionary in ways:
			if o.kind == WALKS and (o.br or o.c == "path") and o != w and (o.pts[0].distance_to(p) < 0.3 or o.pts[-1].distance_to(p) < 0.3):
				return true
	return false


func _land(p: Vector2) -> int:
	var m: int = t.m
	return t.lc[clampi(int(p.y / TILE * m), 0, m - 1) * m + clampi(int(p.x / TILE * m), 0, m - 1)] & 127


func _h(p: Vector2) -> float:
	return MapTileBuilder.height_at(t, p.x, p.y)


## Points where lines cross or touch, though the map doesn't say so.
func _join() -> void:
	var more := []
	for k in lines.size():
		more.append([])
	for a in lines.size():
		var la: Dictionary = lines[a]
		for b in range(a + 1, lines.size()):
			var lb: Dictionary = lines[b]
			var near: float = la.half + lb.half
			if not (la.box as Rect2).grow(near).intersects((lb.box as Rect2).grow(0.1)):
				continue
			for i in la.pts.size() - 1:
				var box := Rect2(la.pts[i], Vector2.ZERO).expand(la.pts[i + 1]).grow(0.05)
				if not box.intersects(lb.box, true):
					continue
				for j in lb.pts.size() - 1:
					if not box.intersects(Rect2(lb.pts[j], Vector2.ZERO).expand(lb.pts[j + 1]).grow(0.05)):
						continue
					var hit: Variant = Geometry2D.segment_intersects_segment(la.pts[i], la.pts[i + 1], lb.pts[j], lb.pts[j + 1])
					if hit != null and absf(la.z[i] - lb.z[j]) < SAME:
						more[a].append([i, hit])
						more[b].append([j, hit])
			for pair: Array in [[a, b], [b, a]]:
				var one: Dictionary = lines[pair[0]]
				var other: Dictionary = lines[pair[1]]
				for end: int in [0, -1]:
					var p: Vector2 = one.pts[end]
					if not (other.box as Rect2).grow(other.half + 0.3).has_point(p) or p.distance_to(other.pts[0]) < 0.15 or p.distance_to(other.pts[-1]) < 0.15:
						continue
					var on := BridgeEnds._nearest(other.pts, p)
					var oz: float = lerpf(other.z[on.q], other.z[on.q + 1], on.f)
					if on.d < other.half + 0.3 and absf(oz - one.z[end]) < SAME:
						more[pair[1]].append([on.q, on.p])
						if on.d > 0.1:
							more[pair[0]].append([-1 if end == 0 else one.pts.size(), on.p, oz])
	for k in lines.size():
		if not more[k].is_empty():
			_insert(lines[k], more[k])


## Puts points into a line: [[after which of its points (-1: before the first), place, height there or none], ...]
func _insert(l: Dictionary, points: Array) -> void:
	var pts := PackedVector2Array()
	var zs := PackedFloat32Array()
	for q in range(-1, l.pts.size() + 1):
		var inside: bool = q >= 0 and q < l.pts.size()
		if inside:
			_add(pts, zs, l.pts[q], l.z[q])
		var here := points.filter(func(p): return p[0] == q)
		if inside and here.size() > 1:
			var a: Vector2 = l.pts[q]
			here.sort_custom(func(x, y): return a.distance_squared_to(x[1]) < a.distance_squared_to(y[1]))
		for p: Array in here:
			var height: float
			if p.size() > 2:
				height = p[2]
				if not pts.is_empty() and p[1].distance_to(l.pts[0]) + p[1].distance_to(l.pts[-1]) < 0.1:
					continue
			else:
				var r := mini(q + 1, l.pts.size() - 1)
				var far: float = l.pts[q].distance_to(l.pts[r])
				height = lerpf(l.z[q], l.z[r], l.pts[q].distance_to(p[1]) / maxf(far, 0.01))
			_add(pts, zs, p[1], height)
			if p.size() > 2:
				break
	if pts.size() > 1:
		l.pts = pts
		l.z = zs
		l.box = StreetEdges._box(pts)


static func _add(pts: PackedVector2Array, zs: PackedFloat32Array, p: Vector2, height: float) -> void:
	if not pts.is_empty() and pts[-1].distance_to(p) < 0.02:
		return
	pts.append(p)
	zs.append(height)


# ------------------------------------------------------------------ joints

## Numbers the points of all lines: the same place and about the same height is the same joint.
func _number() -> void:
	at.clear()
	z.clear()
	count.clear()
	where.clear()
	from.clear()
	to.clear()
	long.clear()
	steep.clear()
	for l: Dictionary in lines:
		var node := PackedInt32Array()
		for q in l.pts.size():
			node.append(_joint(l.pts[q], l.z[q]))
		l["node"] = node
		for q in node.size() - 1:
			if node[q] == node[q + 1]:
				continue
			var far: float = maxf(l.pts[q].distance_to(l.pts[q + 1]), 0.02)
			from.append(node[q])
			to.append(node[q + 1])
			long.append(far)
			steep.append(clampf(absf(l.z[q + 1] - l.z[q]) / far, STAIRS, 0.85) if l.stairs else SLOPE)
			count[node[q]] += 1
			count[node[q + 1]] += 1


func _joint(p: Vector2, height: float) -> int:
	var cell := Vector2i((p * 5.0).floor())
	for y in range(cell.y - 1, cell.y + 2):
		for x in range(cell.x - 1, cell.x + 2):
			for n: int in where.get(Vector2i(x, y), []):
				if at[n].distance_to(p) < 0.12 and absf(z[n] - height) < SAME:
					z[n] = maxf(z[n], height)
					return n
	at.append(p)
	z.append(height)
	count.append(0)
	if not where.has(cell):
		where[cell] = []
	where[cell].append(at.size() - 1)
	return at.size() - 1


## Where three or more ways meet and where it turns sharply, the walk is level as far as its width goes: a point there on each
## of them.
func _landings() -> void:
	var wide := {}
	for l: Dictionary in lines:
		for n: int in l.node:
			if count[n] > 2:
				wide[n] = maxf(wide.get(n, 0.0), l.half)
		for q in range(1, l.pts.size() - 1):
			var a: Vector2 = (l.pts[q] - l.pts[q - 1]).normalized()
			if a.dot((l.pts[q + 1] - l.pts[q]).normalized()) <= BoardwalkKit.SHARP:
				wide[l.node[q]] = maxf(wide.get(l.node[q], 0.0), l.half)
	if wide.is_empty():
		return
	for l: Dictionary in lines:
		var more := []
		for q in l.node.size():
			if not wide.has(l.node[q]):
				continue
			for step: int in [-1, 1]:
				var left: float = wide[l.node[q]] + 0.15
				var i: int = q
				while i + step >= 0 and i + step < l.pts.size():
					var far: float = l.pts[i].distance_to(l.pts[i + step])
					if far > left + 0.05:
						more.append([i if step > 0 else i - 1, l.pts[i].lerp(l.pts[i + step], left / far)])
						break
					left -= far
					i += step
					if left < 0.05:
						break
		if not more.is_empty():
			_insert(l, more)
	set_meta("wide", wide.keys().map(func(n): return [at[n], z[n], wide[n]]))


# ------------------------------------------------------------------ heights

func _solve() -> void:
	var cnt := at.size()
	var free := PackedFloat32Array()     # what it has to stay above
	var hard := PackedFloat32Array()     # ... as something passes below
	var cap := PackedFloat32Array()      # below a bridge
	var fixed := PackedFloat32Array()    # INF: not
	var goal := PackedFloat32Array()     # where a way goes on on the ground: its height, else INF
	for list: PackedFloat32Array in [free, hard]:
		list.resize(cnt)
		list.fill(-INF)
	for list: PackedFloat32Array in [cap, fixed, goal]:
		list.resize(cnt)
		list.fill(INF)
	_dig()
	for l: Dictionary in lines:
		_look(l, free, hard, cap)
	_ends(goal, fixed)
	# Level where ways meet.
	for e in from.size():
		for w: Array in get_meta("wide", []):
			if absf(at[from[e]].x - w[0].x) < 8.0 and at[from[e]].distance_to(w[0]) < w[2] + 0.2 and at[to[e]].distance_to(w[0]) < w[2] + 0.2 and absf(z[from[e]] - w[1]) < SAME:
				steep[e] = 0.001
				break
	# Walks that lie partly on each other.
	_couple()
	# Lower towards places on the ground,
	var hi := goal.duplicate()
	_relax(hi, 1.0, true)
	var near := PackedFloat32Array()
	near.resize(cnt)
	for n in cnt:
		near[n] = 0.0 if goal[n] < INF else INF
	_relax_far(near)
	var lo := PackedFloat32Array()
	lo.resize(cnt)
	for n in cnt:
		if fixed[n] < INF:
			lo[n] = fixed[n]
		elif goal[n] < INF:
			lo[n] = maxf(goal[n], hard[n])
		else:
			lo[n] = maxf(maxf(free[n] - maxf(OVER_GROUND - 0.02 - near[n] * 0.03, 0.0), minf(z[n], hi[n])), hard[n])
			lo[n] = maxf(minf(lo[n], cap[n]), free[n] - OVER_GROUND if cap[n] < INF else -INF)
	# ... and never steeper than it may be.
	var out := lo.duplicate()
	_relax(out, 1.0, false)
	for turn in 10:
		var sum := PackedFloat32Array()
		var weight := PackedFloat32Array()
		sum.resize(cnt)
		weight.resize(cnt)
		for e in from.size():
			var w := 1.0 / maxf(long[e], 0.3) if steep[e] > 0.01 else 60.0
			sum[from[e]] += out[to[e]] * w
			sum[to[e]] += out[from[e]] * w
			weight[from[e]] += w
			weight[to[e]] += w
		for n in cnt:
			if fixed[n] == INF and goal[n] == INF and weight[n] > 0.0:
				out[n] = maxf(lo[n], lerpf(out[n], sum[n] / weight[n], 0.6))
	var most := fixed.duplicate()
	_relax(most, 2.0, true)
	for n in cnt:
		out[n] = fixed[n] if fixed[n] < INF else minf(out[n], most[n])
	z = out
	set_meta("hard", hard)
	set_meta("goal", goal)
	set_meta("fixed", fixed)
	for l: Dictionary in lines:
		_take(l)
	_get_down(goal, fixed)


func _take(l: Dictionary) -> void:
	for q in l.node.size():
		l.z[q] = z[l.node[q]]


## Spreads heights along the lines: up from the lowest (`low`) or down from the highest, at most `times` as steep as allowed.
func _relax(h: PackedFloat32Array, times: float, low: bool) -> void:
	for turn in 40:
		var moved := false
		for k in from.size() * 2:
			var e := k if k < from.size() else 2 * from.size() - 1 - k
			var a := from[e]
			var b := to[e]
			var by := long[e] * steep[e] * times
			if low:
				if h[a] + by < h[b] - 0.001:
					h[b] = h[a] + by
					moved = true
				elif h[b] + by < h[a] - 0.001:
					h[a] = h[b] + by
					moved = true
			elif h[a] - by > h[b] + 0.001:
				h[b] = h[a] - by
				moved = true
			elif h[b] - by > h[a] + 0.001:
				h[a] = h[b] - by
				moved = true
		if not moved:
			return


func _relax_far(h: PackedFloat32Array) -> void:
	for turn in 4:
		for k in from.size() * 2:
			var e := k if k < from.size() else 2 * from.size() - 1 - k
			h[to[e]] = minf(h[to[e]], h[from[e]] + long[e])
			h[from[e]] = minf(h[from[e]], h[to[e]] + long[e])


## Where a walk goes below a bridge and the bank comes up too far: the ground is lowered, so that one can walk upright.
func _dig() -> void:
	var side: float = t.s
	var n := int(t.n)
	var h: PackedFloat32Array = t.h
	var to_ := {}
	for l: Dictionary in lines:
		if l.stairs:
			continue
		var box := (l.box as Rect2).grow(l.half + 1.0)
		for o: Dictionary in ways:
			if not o.br or o.kind == WALKS or not (o.box as Rect2).grow(o.half).intersects(box):
				continue
			for q in l.pts.size():
				var p: Vector2 = l.pts[q]
				if not (o.box as Rect2).grow(o.half + 1.0).has_point(p):
					continue
				var on := BridgeEnds._nearest(o.pts, p)
				var deck: float = lerpf(o.z[on.q], o.z[on.q + 1], on.f)
				if on.d > o.half + 1.0 or deck - l.z[q] < 1.8:
					continue
				var most := deck - (4.6 if o.lm else 3.0) - OVER_GROUND - 0.05
				# (Not below the river beside it.)
				for k in 17:
					most = maxf(most, waters.level(p + Vector2.from_angle(TAU * k / 8.0) * (0.0 if k == 16 else 5.0 if k < 8 else 12.0)) + OVER_WATER)
				var c := Vector2i((p / side).floor())
				for y in range(c.y, c.y + 2):
					for x in range(c.x, c.x + 2):
						if x > 0 and y > 0 and x < n and y < n:
							var i := y * (n + 1) + x
							if h[i] > most and h[i] < most + 2.5:
								to_[i] = minf(to_.get(i, INF), most)
	for i: int in to_:
		var p := Vector2(i % (n + 1), i / (n + 1)) * side
		var free := true
		for o: Dictionary in ways:
			if free and not o.br and o.kind != WALKS and (o.box as Rect2).grow(o.half + 2.0).has_point(p):
				# (Right behind the bridge there is a slab.)
				var on := BridgeEnds._nearest(o.pts, p)
				free = on.d > o.half + 1.5 or minf(on.p.distance_to(o.pts[0]), on.p.distance_to(o.pts[-1])) < 3.0
		if free:
			h[i] = to_[i]
	t.h = h


## The ground, water and other ways under and over a line.
func _look(l: Dictionary, free: PackedFloat32Array, hard: PackedFloat32Array, cap: PackedFloat32Array) -> void:
	var box := (l.box as Rect2).grow(l.half + 12.0)
	var others := []
	for o: Dictionary in ways:
		if (o.box as Rect2).grow(o.half).intersects(box) and not o.has("part_of") and not (o.kind == WALKS and o.pts.size() == l.pts.size() and o.pts[0] == l.pts[0]):
			others.append(o)
	var last: int = l.pts.size() - 1
	for q in last + 1:
		var p: Vector2 = l.pts[q]
		var n: int = l.node[q]
		if not Rect2(-0.1, -0.1, TILE + 0.2, TILE + 0.2).has_point(p):
			free[n] = maxf(free[n], l.z[q])      # (the other tile knows)
			continue
		var way: Vector2 = (l.pts[mini(q + 1, last)] - l.pts[maxi(q - 1, 0)]).normalized()
		var side := Vector2(-way.y, way.x) * float(l.half) * 0.85
		var ground := _h(p)
		var top := ground
		if not _at_edge(p):
			top = maxf(ground, maxf(_h(p + side), _h(p - side)))
		var here := top + (OVER_GROUND if not l.ground else ON_GROUND)
		if l.stairs:
			here = maxf(here, _floor(p, 1.7))
		var water := waters.level(p)
		if water > ground:
			here = maxf(here, water + OVER_WATER)
		free[n] = maxf(free[n], here)
		for o: Dictionary in others:
			if not (o.box as Rect2).grow(o.half + l.half + 1.0).has_point(p):
				continue
			var on := BridgeEnds._nearest(o.pts, p)
			if on.d > o.half + l.half + 1.0:
				continue
			var over: float = l.z[q] - lerpf(o.z[on.q], o.z[on.q + 1], on.f)
			if over > 1.8 and over < 20.0 and not l.stairs:
				hard[n] = maxf(hard[n], l.z[q])
			elif over < -1.8 and o.br:
				cap[n] = minf(cap[n], l.z[q] - over - (4.6 if o.lm else 2.4 if o.kind == WALKS else 3.0))   # (its girders)


static func _at_edge(p: Vector2) -> bool:
	return p.x < 0.02 or p.y < 0.02 or p.x > TILE - 0.02 or p.y > TILE - 0.02


## Where the walks go over into something else.
func _ends(goal: PackedFloat32Array, fixed: PackedFloat32Array) -> void:
	var ground := {}                 # places of the ways on the ground
	var decks := []
	for w: Dictionary in ways:
		if w.kind == ROAD and w.br:
			decks.append(w)
		elif not w.br and w.c != "steps":
			for q in w.pts.size():
				var key := BridgeEnds._key(w.pts[q])
				ground[key] = maxf(ground.get(key, -INF), w.z[q])
	for n in at.size():
		var p := at[n]
		if not Rect2(-0.1, -0.1, TILE + 0.2, TILE + 0.2).has_point(p):
			fixed[n] = z[n]
			continue
		var here := _h(p)
		if _at_edge(p):
			var water := waters.level(p.clamp(Vector2(0.1, 0.1), Vector2(TILE - 0.1, TILE - 0.1)))
			fixed[n] = maxf(z[n], water + OVER_WATER if water > here else here + ON_GROUND)
			continue
		if ground.get(BridgeEnds._key(p), -INF) > z[n] - 1.6:          # (else it passes below)
			if waters.level(p) < here + 0.2:
				goal[n] = _floor(p)
			continue
		if count[n] != 1:
			continue
		# The end of a line: at the deck of a road bridge, or on land.
		var on_deck := false
		for w: Dictionary in decks:
			var wide: float = maxf(maxf(w.get("el", [w.half])[0], w.get("er", [w.half])[0]), w.half)
			if not (w.box as Rect2).grow(wide + 1.5).has_point(p):
				continue
			var on := BridgeEnds._nearest(w.pts, p)
			var dz: float = lerpf(w.z[on.q], w.z[on.q + 1], on.f)
			if on.d < wide + 1.2 and absf(dz - z[n]) < 1.6:
				fixed[n] = dz + (MapTileBuilder.CURB_H if on.d > w.half else 0.0)
				open[BridgeEnds._key(p)] = true
				on_deck = true
				break
		if not on_deck and z[n] - here < 1.3 and waters.level(p) < here:
			goal[n] = here + ON_GROUND
	for l: Dictionary in lines:
		if l.ground:
			for n: int in [l.node[0], l.node[-1]]:
				if count[n] == 1 or goal[n] < INF:
					goal[n] = maxf(_floor(at[n]), waters.level(at[n]) + OVER_WATER * 0.6)


## What one steps onto from the end of a walk: the ground, or the slab a street behind a bridge lies on.
func _floor(p: Vector2, more := 0.3) -> float:
	if not has_meta("slabs"):
		var all := []
		for rd: Dictionary in t.vec.get("roads", []):
			if (rd.has("slab") or rd.has("s0") or rd.has("s1")) and not rd.c in BridgeEnds.FOOT:
				var line := BridgeEnds.line_of(rd)
				line["half"] = float(rd.w) * 0.5
				line["box"] = StreetEdges._box(line.pts).grow(12.0)
				all.append(line)
		set_meta("slabs", all)
	var here := _h(p)
	var out := here + ON_GROUND
	for s: Dictionary in get_meta("slabs"):
		if (s.box as Rect2).has_point(p):
			var on := BridgeEnds._nearest(s.pts, p)
			var top: float = lerpf(s.z[on.q], s.z[on.q + 1], on.f) + (MapTileBuilder.CURB_H if on.d > s.half else 0.0)
			if on.d < maxf(s.el[on.q], s.er[on.q]) + more and absf(top - here) < (1.2 if more < 1.0 else 2.5):
				out = maxf(out, top)
	return out


## Points of different lines side by side on one deck go up and down together.
func _couple() -> void:
	for a in lines.size():
		var la: Dictionary = lines[a]
		for b in range(a + 1, lines.size()):
			var lb: Dictionary = lines[b]
			if la.stairs or lb.stairs or not (la.box as Rect2).grow(lb.half).intersects((lb.box as Rect2).grow(la.half)):
				continue
			var near: float = (la.half + lb.half) * 0.8
			for q in la.node.size():
				if not (lb.box as Rect2).grow(near).has_point(la.pts[q]):
					continue
				var on := BridgeEnds._nearest(lb.pts, la.pts[q])
				if on.d > near:
					continue
				var other: int = lb.node[on.q + (1 if on.f > 0.5 else 0)]
				if other != la.node[q] and absf(z[other] - z[la.node[q]]) < SAME:
					from.append(la.node[q])
					to.append(other)
					long.append(maxf(at[other].distance_to(at[la.node[q]]), 0.05))
					steep.append(0.02)


# ------------------------------------------------------------------ down to the ground

## Ends that are still too high: the walk goes on along the path, or gets stairs.
func _get_down(goal: PackedFloat32Array, fixed: PackedFloat32Array) -> void:
	var roads: Array = t.vec.roads
	var streets := []
	for w: Dictionary in ways:
		if w.kind == ROAD and not w.br:
			streets.append([w.pts, (w.box as Rect2).grow(w.half + 0.3), w.half + 0.3])
	for n in at.size():
		var ground := _h(at[n].clamp(Vector2.ZERO, Vector2(TILE, TILE)))
		var up := z[n] - _floor(at[n].clamp(Vector2.ZERO, Vector2(TILE, TILE)))
		if count[n] == 1 and goal[n] == INF and fixed[n] == INF or count[n] == 1 and _at_edge(at[n]):
			if up > 0.5 and up < 14.0 and _needs_way(n, goal, fixed):
				_flight(n, streets)
			continue
		if up < 0.12 or goal[n] == INF and not _at_edge(at[n]) or waters.level(at[n]) > ground:
			continue
		var some := false
		for rd: Dictionary in roads.duplicate():
			if rd.has("br") or not rd.c in BridgeEnds.FOOT or rd.c in ["steps", "crosswalk"]:
				continue
			var p: Array = rd.p
			var i := -1
			for q in p.size() / 3:
				if absf(p[q * 3] - at[n].x) < 0.13 and absf(p[q * 3 + 1] - at[n].y) < 0.13:
					i = q
					break
			if i < 0:
				continue
			if i > 0 and i < p.size() / 3 - 1:
				# It passes here: two paths from now on.
				var other := rd.duplicate()
				other.p = p.slice(i * 3)
				rd.p = p.slice(0, (i + 1) * 3)
				t.vec.roads.append(other)
				some = _along(other, 0, n, streets) or some
				some = _along(rd, 1, n, streets) or some
			else:
				some = _along(rd, 0 if i == 0 else 1, n, streets) or some
		if not some and not _at_edge(at[n]):
			_stairs_at(n, ground + ON_GROUND)


## A lone end high above dry land: does a path go on below it, or is there no other way up to this walk? (Else it is a place
## to look out from.)
func _needs_way(n: int, goal: PackedFloat32Array, fixed: PackedFloat32Array) -> bool:
	var p := at[n]
	if not Rect2(2.0, 2.0, TILE - 4.0, TILE - 4.0).has_point(p) or open.has(BridgeEnds._key(p)) or waters.level(p) > _h(p):
		return false
	if not lines.any(func(l): return l.own and not l.node.is_empty() and (l.node[0] == n or l.node[-1] == n)):
		return false
	for w: Dictionary in ways:
		if w.kind == WALKS and not w.br and w.c != "steps" and (w.box as Rect2).grow(1.0).has_point(p) and BridgeEnds._nearest(w.pts, p).d < 1.0:
			return true
	var seen := {n: true}
	var next := [n]
	while not next.is_empty():
		var a: int = next.pop_back()
		if a != n and (goal[a] < INF or fixed[a] < INF or z[a] - _h(at[a].clamp(Vector2.ZERO, Vector2(TILE, TILE))) < 0.5 and waters.level(at[a]) < z[a] - 0.5):
			return false
		for e in from.size():
			var b := to[e] if from[e] == a else from[e] if to[e] == a else -1
			if b >= 0 and not seen.has(b):
				seen[b] = true
				next.append(b)
	return true


## Stairs from a lone end down to the ground: straight on, or to the side where a street, a building or water is in the way.
func _flight(n: int, streets: Array) -> void:
	var l: Dictionary = lines.filter(func(o): return o.own and not o.node.is_empty() and (o.node[0] == n or o.node[-1] == n))[0]
	var p := at[n]
	var first: bool = l.node[0] == n
	var way: Vector2 = (p - l.pts[1 if first else l.pts.size() - 2]).normalized()
	var half: float = minf(l.half, 1.5)
	var flat: float = l.half + 0.15
	if get_meta("occ", {}).is_empty():
		set_meta("occ", InteriorBuilder.building_grid(t.vec.get("buildings", [])))
	var occ: Dictionary = get_meta("occ")
	var beside: Array = t.get("around", {}).get("buildings", []).filter(func(b): return StreetEdges._box(b.ring).grow(1.0).intersects(Rect2(p, Vector2.ZERO).grow(34.0)))
	if InteriorBuilder._inside_other(occ, p + way * 0.5, -1):
		return                                       # (it leads into a building)
	for turn: float in [0.0, 90.0, -90.0, 45.0, -45.0]:
		var d := way.rotated(deg_to_rad(turn))
		var side := Vector2(-d.y, d.x) * (half + 0.3)
		var s := 0.5
		var free := true
		var down := false
		while free and not down and s < 32.0:
			var c := p + d * s
			for q: Vector2 in [c - side, c, c + side]:
				if not Rect2(0.6, 0.6, TILE - 1.2, TILE - 1.2).has_point(q) or waters.level(q) > _h(q) or InteriorBuilder._inside_other(occ, q, -1) or beside.any(func(b): return Geometry2D.is_point_in_polygon(q, b.ring)) \
						or streets.any(func(o): return o[1].has_point(q) and BridgeEnds._nearest(o[0], q).d < o[2]):
					free = false
			down = z[n] - maxf(s - flat, 0.0) * STAIRS <= _h(c) + ON_GROUND
			s += 0.25
		if not free or not down:
			continue
		s = maxf(s - 0.25, flat + 0.5)
		var pts := PackedVector2Array([p, p + d * flat])
		var zs := PackedFloat32Array([z[n], z[n]])
		var end_z := _floor(p + d * s)
		var steps := maxi(ceili((s - flat) / 1.5), 1)
		for k in range(1, steps + 1):
			var c := p + d * lerpf(flat, s, float(k) / steps)
			pts.append(c)
			zs.append(maxf(lerpf(z[n], end_z, float(k) / steps), _h(c) + ON_GROUND))
		var piece := {"c": "steps", "w": half * 2.0, "br": 1, "a": 0.0, "p": []}
		t.vec.roads.append(piece)
		lines.append({"c": "steps", "half": half, "pts": pts, "z": zs, "own": true, "rd": piece, "stairs": true, "stone": false, "ground": false, "box": StreetEdges._box(pts), "down": true, "node": PackedInt32Array()})
		return


## The walk goes on from joint n along a path that starts (end 0) or ends (1) there. false: no room.
func _along(rd: Dictionary, end: int, n: int, streets: Array) -> bool:
	var pts := PackedVector2Array()
	for q in rd.p.size() / 3:
		pts.append(Vector2(rd.p[q * 3], rd.p[q * 3 + 1]))
	if end == 1:
		pts.reverse()
	var room := 0.0                  # how far it can go
	var stop := false
	for q in pts.size() - 1:
		var far := pts[q].distance_to(pts[q + 1])
		var k := 0.0
		while k < far:
			var p := pts[q].lerp(pts[q + 1], minf((k + 1.0) / far, 1.0))
			if not Rect2(0.5, 0.5, TILE - 1.0, TILE - 1.0).has_point(p) or waters.level(p) > _h(p) or streets.any(func(s): return s[1].has_point(p) and BridgeEnds._nearest(s[0], p).d < s[2]):
				stop = true
				break
			k += 1.0
			room += minf(1.0, far - k + 1.0)
		if stop or room > 70.0:
			break
	if room < minf((z[n] - _h(at[n])) * 1.2, 1.5):
		return false
	var land := func(slope: float) -> float:
		var s := 0.25
		while s < room:
			if z[n] - slope * s <= _h(_place(pts, s)) + ON_GROUND:
				return s
			s += 0.25
		return INF
	var slope := DOWN
	var s: float = land.call(slope)
	while s == INF and slope < 0.17:
		slope += 0.02
		s = land.call(slope)
	var stairs := s == INF
	if stairs:
		slope = 0.55
		s = land.call(slope)
		if s == INF:
			s = room
	var end_z := _floor(_place(pts, s))
	var line := PackedVector2Array([at[n]])
	var zs := PackedFloat32Array([z[n]])
	var steps := maxi(ceili(s / 1.5), 1)
	for k in range(1, steps + 1):
		var p := _place(pts, s * k / steps)
		line.append(p)
		zs.append(maxf(lerpf(z[n], end_z, float(k) / steps), _h(p) + ON_GROUND))
	var piece := {"c": "steps" if stairs else rd.c, "w": rd.w, "br": 1, "a": 0.0, "p": []}
	t.vec.roads.append(piece)
	lines.append({"c": piece.c, "half": clampf(float(rd.w) * 0.5, 0.6, 6.0), "pts": line, "z": zs, "own": true, "rd": piece, "stairs": stairs, "stone": false, "ground": false, "box": StreetEdges._box(line), "down": true, "node": PackedInt32Array()})
	# What is left of the path.
	var rest := []
	var gone := 0.0
	var started := false
	for q in pts.size():
		if q > 0:
			gone += pts[q - 1].distance_to(pts[q])
		if gone > s + 0.05:
			if not started:
				started = true
				rest.append([line[-1], end_z])
			rest.append([pts[q], _h(pts[q].clamp(Vector2.ZERO, Vector2(TILE, TILE)))])
	if rest.size() < 2:
		t.vec.roads.erase(rd)
		return true
	if end == 1:
		rest.reverse()
	var p := []
	for r: Array in rest:
		p.append_array([r[0].x, r[0].y, r[1]])
	rd.p = p
	return true


static func _place(pts: PackedVector2Array, s: float) -> Vector2:
	for q in pts.size() - 1:
		var far := pts[q].distance_to(pts[q + 1])
		if s <= far:
			return pts[q].lerp(pts[q + 1], s / maxf(far, 1e-4))
		s -= far
	return pts[-1]


## No path to go down on: the last meters of the lines that end at n become stairs.
func _stairs_at(n: int, down: float) -> void:
	for l: Dictionary in lines.duplicate():
		if not l.own or l.stairs or l.node.is_empty():
			continue
		for end in 2:
			var last: int = l.node.size() - 1
			if l.node[0 if end == 0 else last] != n:
				continue
			var need := (z[n] - down) / 0.55
			var s := 0.0
			var q := 0 if end == 0 else last
			var step := 1 if end == 0 else -1
			while s < need and q + step >= 0 and q + step <= last:
				s += l.pts[q].distance_to(l.pts[q + step])
				q += step
			if q + step < 0 or q + step > last:
				# All of it.
				var up: float = l.z[q]
				var by := 0.0
				for k in range(1, last + 1):
					var i := q - step * k
					by += l.pts[i].distance_to(l.pts[i + step])
					l.z[i] = maxf(lerpf(up, down, by / s), waters.level(l.pts[i]) + 0.12)
				l.stairs = true
				l.c = "steps"
				l.rd.c = "steps"
				continue
			var a := mini(q, 0 if end == 0 else last)
			var b := maxi(q, 0 if end == 0 else last)
			var pts: PackedVector2Array = l.pts.slice(a, b + 1)
			var zs: PackedFloat32Array = l.z.slice(a, b + 1)
			var gone := 0.0
			for k in pts.size():
				var i := k if end == 0 else pts.size() - 1 - k
				if k > 0:
					gone += pts[i].distance_to(pts[i - step])
				zs[i] = maxf(lerpf(down, l.z[q], gone / s), waters.level(pts[i]) + 0.12)
			var piece := {"c": "steps", "w": l.half * 2.0, "br": 1, "a": 0.0, "p": []}
			t.vec.roads.append(piece)
			lines.append({"c": "steps", "half": l.half, "pts": pts, "z": zs, "own": true, "rd": piece, "stairs": true, "stone": false, "ground": false, "box": StreetEdges._box(pts), "down": true, "node": PackedInt32Array()})
			l.pts = l.pts.slice(q) if end == 0 else l.pts.slice(0, q + 1)
			l.z = l.z.slice(q) if end == 0 else l.z.slice(0, q + 1)
			l.node = l.node.slice(q) if end == 0 else l.node.slice(0, q + 1)


# ------------------------------------------------------------------ and back into the tile

func _write() -> void:
	for l: Dictionary in lines:
		l["ends"] = [open.has(BridgeEnds._key(l.pts[0])), open.has(BridgeEnds._key(l.pts[-1]))]
		l["joints"] = {}
		for n: int in l.node:
			if count[n] > 2:
				l.joints[n] = true
		if not l.own:
			continue
		var p := []
		for q in l.pts.size():
			p.append_array([l.pts[q].x, l.pts[q].y, l.z[q]])
		var rd: Dictionary = l.rd
		rd["p"] = p
		rd["br"] = rd.get("br", 1)
		rd["bw"] = 1
		for key: String in ["rl", "rr", "pi", "sw", "s0", "s1", "el", "er"]:
			rd.erase(key)


## Places beside long walks to sit and look, and wide ends over the water.
func _place_bays() -> void:
	var ends := []
	for n in at.size():
		if count[n] == 1 and waters.level(at[n]) > _h(at[n].clamp(Vector2.ZERO, Vector2(TILE, TILE))):
			ends.append(at[n])
	var inside := Rect2(12.0, 12.0, TILE - 24.0, TILE - 24.0)
	for l: Dictionary in lines:
		if not l.own or l.stairs or l.has("down") or l.half < 0.7 or l.half > 2.6:
			continue
		var last: int = l.pts.size() - 1
		var all := 0.0
		for q in last:
			all += l.pts[q].distance_to(l.pts[q + 1])
		if all > 12.0:
			for end in 2:
				var q := 0 if end == 0 else last
				var p: Vector2 = l.pts[q]
				if l.node.size() != l.pts.size() or count[l.node[q]] != 1 or not p in ends or not inside.has_point(p) or ends.filter(func(o): return o.distance_to(p) < 30.0).size() > 1:
					continue
				var way: Vector2 = (p - l.pts[1 if end == 0 else last - 1]).normalized()
				var bay := {"p": p - way * 1.5, "way": Vector2(-way.y, way.x), "out": way, "z": l.z[q], "slope": 0.0, "size": Vector2(l.half * 2.0 + 2.6, 3.2), "in": 0.0, "end": true}
				if _room(bay, l):
					bays.append(bay)
		if all < LONG:
			continue
		var s := 0.0
		var next := 18.0 + 30.0 * _luck(l.pts[0])
		for q in range(1, last):
			s += l.pts[q - 1].distance_to(l.pts[q])
			if s < next or s > all - 12.0 or q >= l.node.size() or count[l.node[q]] != 2 or not inside.has_point(l.pts[q]):
				continue
			var way: Vector2 = (l.pts[q + 1] - l.pts[q - 1]).normalized()
			var straight := true
			for k in range(maxi(q - 2, 0), mini(q + 3, last + 1)):
				straight = straight and absf(way.cross(l.pts[k] - l.pts[q])) < 0.25
			var slope: float = (l.z[q + 1] - l.z[q - 1]) / maxf(l.pts[q + 1].distance_to(l.pts[q - 1]), 0.1)
			if not straight or absf(slope) > 0.03:
				continue
			var best := {}
			var most := -INF
			for sg: float in [-1.0, 1.0]:
				var out := Vector2(-way.y, way.x) * sg
				var bay := {"p": l.pts[q] + out * l.half, "way": way, "out": out, "z": l.z[q], "slope": slope, "size": BAY, "in": 0.05, "end": false}
				if not _room(bay, l):
					continue
				# Towards the water.
				var view := _luck(l.pts[q] * sg) * 0.5
				for far: float in [6.0, 12.0, 25.0]:
					var o: Vector2 = l.pts[q] + out * far
					view += 1.0 if waters.level(o) > _h(o) else 0.0
				if view > most:
					most = view
					best = bay
			if not best.is_empty():
				bays.append(best)
				next = s + BAY_EVERY * (0.8 + 0.5 * _luck(l.pts[q]))


func _luck(p: Vector2) -> float:
	return (hash(Vector3i(roundi(p.x + t.i * TILE), roundi((t.j + 1) * TILE - p.y), 77)) & 0xffff) / 65536.0


## Room for a bay: nothing in the way, and the ground lower.
func _room(bay: Dictionary, own: Dictionary) -> bool:
	var size: Vector2 = bay.size
	var ring := PackedVector2Array()
	for c: Vector2 in [Vector2(-0.5, 0), Vector2(0, 0), Vector2(0.5, 0), Vector2(-0.5, 1), Vector2(0, 1), Vector2(0.5, 1), Vector2(-0.5, 0.5), Vector2(0.5, 0.5)]:
		var p: Vector2 = bay.p + bay.way * c.x * size.x + bay.out * c.y * size.y
		ring.append(p)
		if _h(p) > bay.z - 0.06 or waters.level(p) > bay.z - 0.3:
			return false
	var mid: Vector2 = bay.p + bay.out * size.y * 0.5
	for w: Dictionary in ways:
		if w.rd == own.rd and own.own or not (w.box as Rect2).grow(w.half + 4.0).has_point(mid):
			continue
		if BridgeEnds._nearest(w.pts, mid).d < w.half + size.x * 0.5 + 0.6:
			return false
	for o: Dictionary in bays:
		if o.p.distance_to(bay.p) < 14.0:
			return false
	for b: Dictionary in t.vec.get("buildings", []):
		if b.o.size() < 6 or Vector2(b.o[0], b.o[1]).distance_to(mid) > 90.0:
			continue
		for q in range(0, b.o.size(), 2):
			var hit := Geometry2D.get_closest_point_to_segment(mid, Vector2(b.o[q], b.o[q + 1]), Vector2(b.o[(q + 2) % b.o.size()], b.o[(q + 3) % b.o.size()]))
			if hit.distance_to(mid) < size.x * 0.5 + 0.8:
				return false
	return true


## Where nothing may grow, for FrontYards.crowded().
func _keep() -> Dictionary:
	var keep := {"items": PackedFloat32Array(), "grid": {}}
	var enter := func(a: Vector2, b: Vector2, half: float) -> void:
		var id: int = keep.items.size() / 6
		keep.items.append_array([a.x, a.y, b.x, b.y, half, FrontYards.WALK])
		StreetEdges._mark(keep.grid, a, b, half + FrontYards.MARGIN, [id])
	for l: Dictionary in lines:
		for q in l.pts.size() - 1:
			enter.call(l.pts[q], l.pts[q + 1], l.half + 0.1)
	for b: Dictionary in bays:
		enter.call(b.p - b.way * b.size.x * 0.25, b.p + b.way * b.size.x * 0.25 + b.out * b.size.y * 0.5, b.size.y * 0.6 + 0.3)
	return keep


# ------------------------------------------------------------------ water

## How high the water stands at a place of a tile.
class Waters:
	const CELL := 32.0
	var tri := PackedFloat32Array()          # x, y, height of each corner
	var cells := {}

	func _init(t: Dictionary) -> void:
		for wb: Dictionary in t.vec.get("water", []):
			if wb.has("v"):
				for k: int in wb.i:
					tri.append_array([wb.v[k * 5], wb.v[k * 5 + 1], wb.v[k * 5 + 2]])
			elif wb.has("t3"):
				tri.append_array(PackedFloat32Array(wb.t3))
			else:
				for q in range(0, wb.t.size(), 2):
					tri.append_array([wb.t[q], wb.t[q + 1], wb.z])
		for q in range(0, tri.size() - 8, 9):
			var a := Vector2(tri[q], tri[q + 1])
			var b := Vector2(tri[q + 3], tri[q + 4])
			var c := Vector2(tri[q + 6], tri[q + 7])
			var lo := (a.min(b).min(c) / CELL).floor()
			var up := (a.max(b).max(c) / CELL).floor()
			for y in range(int(lo.y), int(up.y) + 1):
				for x in range(int(lo.x), int(up.x) + 1):
					var key := Vector2i(x, y)
					if not cells.has(key):
						cells[key] = []
					cells[key].append(q)

	## -INF: no water there.
	func level(p: Vector2) -> float:
		var out := -INF
		for q: int in cells.get(Vector2i((p / CELL).floor()), []):
			var a := Vector2(tri[q], tri[q + 1])
			var b := Vector2(tri[q + 3], tri[q + 4])
			var c := Vector2(tri[q + 6], tri[q + 7])
			if Geometry2D.point_is_inside_triangle(p, a, b, c):
				var whole := (b - a).cross(c - a)
				if absf(whole) < 1e-6:
					continue
				var fb := (p - a).cross(c - a) / whole
				var fc := (b - a).cross(p - a) / whole
				out = maxf(out, tri[q + 2] * (1.0 - fb - fc) + tri[q + 5] * fb + tri[q + 8] * fc)
		return out
