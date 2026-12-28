class_name Sewers
extends RefCounted
## Plans the sewers under a tile: which streets of a city have a tunnel, how deep it lies, the chambers under
## the manholes, and the passages to the basements that have a way down. SewerKit builds them, Underground
## puts them into the world near the player.
##
## Everything comes from the roads, so no map data is needed. Neighboring tiles are planned apart from each
## other: where a tunnel crosses the border is worked out from the piece of road that both of them have.
## Safe on worker threads. Coordinates are tile-local: (u, v) with heights above the sea.
##
##   node: {"p", "z": the floor, "rc": radius, "high": floor to ceiling, "ways": the openings in its wall, "ladder", "name": street}
##         or {"p", "z", "border": axis} where a tunnel goes on in the next tile
##   way: {"dir": Vector2, "half": half its width, "far": from the middle, "edge" or "pass"}
##   edge: {"a", "b": nodes, "pts", "z", "side": half the tunnel's width to the right at every point}

const TILE := 1000.0
const TOWN := 0.95               ## town number (StreetData) from which streets have sewers
const ROADS := ["primary", "secondary", "tertiary", "residential", "unclassified", "living_street"]
const SINK := 9.2                ## the floor lies this far under the lowest ground around: out of a shovel's reach
const SLOPE := 0.10
const BORDER_SLOPE := 0.18
const HALF := 1.6                ## of the tunnel's width
const CHAMBER := 3.4             ## radius
const WIDEST := 5.4
const HIGH := 3.0                ## a chamber's ceiling
const NARROW := 0.55             ## half a passage's width
const PASS_HIGH := 2.15
const SMALL := 1.25              ## radius of the chamber at the end of a passage
const SHAFT := 0.50
const HOLE := 0.42               ## of a manhole
const LADDER := 0.70             ## half the piece of wall behind a ladder
const APART := 230.0             ## between two tunnels across a border
const SPACING := 80.0            ## between manholes
const CLOSE := 6.0               ## tunnels keep this far from each other
const SHARP := 40.0              ## degrees between two tunnels that meet
const LONGEST := 34.0            ## passage to a basement
const LINKS := 14                ## ... at most, per tile
const CELL := 50.0               ## Underground looks things up in cells of this size


static func empty() -> Dictionary:
	return {"nodes": [], "edges": [], "covers": [], "links": [], "cells": {}, "ends": []}


## plans: from InteriorBuilder.plan_building(); basements with a way down get "drain" in their "cellar".
static func plan(t: Dictionary, occ: Dictionary, plans: Array) -> Dictionary:
	var out := empty()
	if t.get("open_water", false):
		return out
	var town := StreetData.town(t.i, t.j)
	if town.most < TOWN:
		return out
	var net := _streets(t, town)
	if net.edges.is_empty():
		return out
	_choose(net, t)
	_chains(net, out)
	if out.edges.is_empty():
		return empty()
	_levels(out, t)
	_chambers(out)
	_links(out, t, occ, plans)
	_ladders(out, t, occ)
	_trim(out)
	_index(out)
	return out


# ------------------------------------------------------------------ the streets as a graph

static func _key(p: Vector2) -> Vector2i:
	return Vector2i((p * 100.0).round())


## Where roads cross the border, those that a tunnel follows: [{"p", "axis", "dir"}, ...]. Both tiles that share
## a border come to the same answer.
static func _crossings(lines: Array, town: StreetData.Town) -> Array:
	var out := []
	for side in 4:
		var axis := side & 1                              # 0: the border runs along v (u is fixed)
		var line := TILE if side > 1 else 0.0
		var found := []
		for n in lines.size():
			var pts: PackedVector2Array = lines[n].pts
			for q in pts.size() - 1:
				var a := pts[q]
				var b := pts[q + 1]
				if (a[axis] < line) == (b[axis] < line):
					continue
				var p := a.lerp(b, (line - a[axis]) / (b[axis] - a[axis]))
				p[axis] = line
				var dir := (b - a).normalized()
				if absf(dir[axis]) > 0.62 and p[1 - axis] > 14.0 and p[1 - axis] < TILE - 14.0 and town.at(p) >= TOWN:
					found.append({"p": p, "axis": axis, "dir": dir * signf(dir[axis]), "line": n, "seg": q})
		found.sort_custom(func(x, y): return x.p[1 - axis] < y.p[1 - axis])
		var last := -INF
		for c: Dictionary in found:
			if snappedf(c.p[1 - axis], 0.1) - last >= APART:
				last = snappedf(c.p[1 - axis], 0.1)
				out.append(c)
	return out


## {"at": places, "out": edges at each, "border": crossing or null for each, "edges": [{"a", "b", "pts", "long", "name"}]}
static func _streets(t: Dictionary, town: StreetData.Town) -> Dictionary:
	var lines := []
	for rd: Dictionary in t.vec.get("roads", []):
		if not String(rd.c) in ROADS or rd.has("br"):
			continue
		var pts := PackedVector2Array()
		var p: Array = rd.p
		for q in range(0, p.size(), 3):
			var at := Vector2(p[q], p[q + 1])
			if pts.is_empty() or pts[-1].distance_to(at) > 0.02:
				pts.append(at)
		if pts.size() > 1:
			lines.append({"pts": pts, "name": String(rd.get("n", ""))})
	var net := {"at": [], "out": [], "border": [], "edges": []}
	var crossings := {}
	for c: Dictionary in _crossings(lines, town):
		crossings[Vector2i(c.line, c.seg)] = c
	# The pieces of road inside, ending at those crossings.
	var runs := []
	for n in lines.size():
		var pts: PackedVector2Array = lines[n].pts
		var run := PackedVector2Array()
		var inside := Rect2(0, 0, TILE, TILE)
		for q in pts.size():
			var here := inside.has_point(pts[q])
			var c: Dictionary = crossings.get(Vector2i(n, q - 1), {})
			if not here:
				if not c.is_empty() and not run.is_empty():
					run.append(c.p)
				if run.size() > 1:
					runs.append([run, lines[n].name])
				run = PackedVector2Array()
				continue
			if run.is_empty() and not c.is_empty():
				run.append(c.p)
			if run.is_empty() or run[-1].distance_to(pts[q]) > 0.02:
				run.append(pts[q])
		if run.size() > 1:
			runs.append([run, lines[n].name])
	var border := {}
	for c: Dictionary in crossings.values():
		border[_key(c.p)] = c
	var many := {}
	for r: Array in runs:
		var pts: PackedVector2Array = r[0]
		for q in pts.size():
			var k := _key(pts[q])
			many[k] = int(many.get(k, 0)) + (2 if q > 0 and q < pts.size() - 1 else 1)
	var ids := {}
	var node := func(p: Vector2) -> int:
		var k := _key(p)
		if not ids.has(k):
			ids[k] = net.at.size()
			net.at.append(p)
			net.out.append([])
			net.border.append(border.get(k))
		return ids[k]
	for r: Array in runs:
		var pts: PackedVector2Array = r[0]
		var from := 0
		for q in range(1, pts.size()):
			if q < pts.size() - 1 and many[_key(pts[q])] == 2:
				continue
			var piece := pts.slice(from, q + 1)
			from = q
			var a: int = node.call(piece[0])
			var b: int = node.call(piece[-1])
			var long := _length(piece)
			if (net.border[a] != null and not net.out[a].is_empty()) or (net.border[b] != null and not net.out[b].is_empty()):
				continue                       # two roads in one place
			if a == b or town.at(piece[piece.size() / 2]) < TOWN:
				continue
			_edge(net, a, b, piece, long, r[1])
	_contract(net)
	return net


static func _edge(net: Dictionary, a: int, b: int, pts: PackedVector2Array, long: float, name: String) -> void:
	net.out[a].append(net.edges.size())
	net.out[b].append(net.edges.size())
	net.edges.append({"a": a, "b": b, "pts": pts, "long": long, "name": name})


static func _length(pts: PackedVector2Array) -> float:
	var sum := 0.0
	for q in pts.size() - 1:
		sum += pts[q].distance_to(pts[q + 1])
	return sum


## Junctions so close together that their chambers would touch become one.
static func _contract(net: Dictionary) -> void:
	var to := range(net.at.size())
	var find := func(n: int) -> int:
		while to[n] != n:
			n = to[n]
		return n
	for e: Dictionary in net.edges:
		if float(e.long) > 12.0:
			continue
		var a: int = find.call(e.a)
		var b: int = find.call(e.b)
		if a == b or (net.border[a] != null and net.out[b].size() != 2) or (net.border[b] != null and net.out[a].size() != 2):
			continue
		# (Not a whole row of them.)
		if net.at[a].distance_to(net.at[e.b]) > 16.0 or net.at[b].distance_to(net.at[e.a]) > 16.0:
			continue
		if net.border[b] != null or (net.border[a] == null and net.out[b].size() > net.out[a].size()):
			to[a] = b
		else:
			to[b] = a
	var was: Array = net.edges
	net.edges = []
	for n in net.out.size():
		net.out[n] = []
	for e: Dictionary in was:
		var a: int = find.call(e.a)
		var b: int = find.call(e.b)
		if a == b:
			continue
		var pa: Vector2 = net.at[a]
		var pb: Vector2 = net.at[b]
		var pts := PackedVector2Array([pa])
		for q in range(1, e.pts.size() - 1):
			if (a == e.a or pa.distance_to(e.pts[q]) > 6.0) and (b == e.b or pb.distance_to(e.pts[q]) > 6.0):
				pts.append(e.pts[q])
		pts.append(pb)
		_edge(net, a, b, pts, _length(pts), e.name)


## The way an edge leaves node n, seen `far` meters on.
static func _heading(e: Dictionary, n: int, far := 5.0) -> Vector2:
	var pts: PackedVector2Array = e.pts
	var from := pts[0] if int(e.a) == n else pts[-1]
	for q in range(1, pts.size()):
		var p := pts[q] if int(e.a) == n else pts[pts.size() - 1 - q]
		if p.distance_to(from) >= far:
			return (p - from).normalized()
	return ((pts[-1] if int(e.a) == n else pts[0]) - from).normalized()


# ------------------------------------------------------------------ which streets

## Marks the edges that get a tunnel ("in"): the shortest ways that join the border crossings and a junction in
## every quarter, and a few more, so that there are ways round.
static func _choose(net: Dictionary, t: Dictionary) -> void:
	var places := {}
	for n in net.at.size():
		if net.out[n].is_empty():
			continue
		if net.border[n] != null:
			places[Vector2i(-1 - n, 0)] = n
			continue
		if net.out[n].size() < 2:
			continue
		var c := Vector2i((net.at[n] / 250.0).floor())
		var mid := (Vector2(c) + Vector2(0.5, 0.5)) * 250.0
		if not places.has(c) or net.at[n].distance_to(mid) < net.at[places[c]].distance_to(mid):
			places[c] = n
	var wanted := {}
	for n: int in places.values():
		wanted[n] = true
	var near := {}                       # 8 m cell -> [[point, edge]] of the tunnels
	var used := {}                       # nodes on a tunnel
	while not wanted.is_empty():
		var start: int = wanted.keys()[0]
		wanted.erase(start)
		var here := {start: true}
		used[start] = true
		while true:
			var way := _nearest(net, here, wanted)
			if way.is_empty():
				break
			for e: int in way:
				if not net.edges[e].has("in") and _allowed(net, e, near):
					net.edges[e]["in"] = true
					_mark(net.edges[e].pts, e, near)
					for n: int in [net.edges[e].a, net.edges[e].b]:
						here[n] = true
						used[n] = true
						wanted.erase(n)
				elif not net.edges[e].has("in"):
					net.edges[e]["no"] = true
					break
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([t.i, t.j, "sewer"])
	for e in net.edges.size():
		var d: Dictionary = net.edges[e]
		if not d.has("in") and not d.has("no") and used.has(d.a) and used.has(d.b) and d.long > 60.0 and d.long < 400.0 and rng.randf() < 0.4 and _allowed(net, e, near):
			d["in"] = true
			_mark(d.pts, e, near)


## Edges from the tunnels there are (`here`: nodes) to the closest node in `wanted`, in order.
static func _nearest(net: Dictionary, here: Dictionary, wanted: Dictionary) -> Array:
	if wanted.is_empty():
		return []
	var dist := {}
	var by := {}
	var heap := []
	for n: int in here:
		dist[n] = 0.0
		_push(heap, [0.0, n])
	var done := {}
	while not heap.is_empty():
		var top: Array = _pop(heap)
		var n: int = top[1]
		if done.has(n):
			continue
		done[n] = true
		if wanted.has(n):
			var way := []
			while by.has(n):
				var e: int = by[n]
				way.push_front(e)
				n = net.edges[e].a if int(net.edges[e].b) == n else net.edges[e].b
			return way
		if net.border[n] != null and not here.has(n):
			continue
		for e: int in net.out[n]:
			var d: Dictionary = net.edges[e]
			if d.has("no") or d.has("in"):
				continue
			var o: int = d.a if int(d.b) == n else d.b
			var far: float = float(top[0]) + float(d.long)
			if not dist.has(o) or far < float(dist[o]):
				dist[o] = far
				by[o] = e
				_push(heap, [far, o])
	return []


static func _push(heap: Array, item: Array) -> void:
	heap.append(item)
	var n := heap.size() - 1
	while n > 0 and float(heap[(n - 1) / 2][0]) > float(heap[n][0]):
		var up := (n - 1) / 2
		var keep: Array = heap[up]
		heap[up] = heap[n]
		heap[n] = keep
		n = up


static func _pop(heap: Array) -> Array:
	var top: Array = heap[0]
	var last: Array = heap.pop_back()
	if heap.is_empty():
		return top
	heap[0] = last
	var n := 0
	while true:
		var low := n
		for c: int in [n * 2 + 1, n * 2 + 2]:
			if c < heap.size() and float(heap[c][0]) < float(heap[low][0]):
				low = c
		if low == n:
			return top
		var keep: Array = heap[low]
		heap[low] = heap[n]
		heap[n] = keep
		n = low
	return top


static func _mark(pts: PackedVector2Array, e: int, near: Dictionary) -> void:
	for p in _dense(pts, 3.0):
		var c := Vector2i((p / 8.0).floor())
		if not near.has(c):
			near[c] = []
		near[c].append([p, e])


static func _dense(pts: PackedVector2Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array([pts[0]])
	for q in pts.size() - 1:
		var n := maxi(1, ceili(pts[q].distance_to(pts[q + 1]) / step))
		for k in n:
			out.append(pts[q].lerp(pts[q + 1], (k + 1.0) / n))
	return out


## Does a tunnel along this edge keep clear of the others, and meet them at an angle that a chamber can have?
static func _allowed(net: Dictionary, e: int, near: Dictionary) -> bool:
	var d: Dictionary = net.edges[e]
	if d.long < 12.0:
		return false
	for n: int in [d.a, d.b]:
		var mine := _heading(d, n)
		for o: int in net.out[n]:
			if o != e and net.edges[o].has("in") and absf(mine.angle_to(_heading(net.edges[o], n))) < deg_to_rad(SHARP):
				return false
	for p in _dense(d.pts, 3.0):
		var c := Vector2i((p / 8.0).floor())
		for y in range(-1, 2):
			for x in range(-1, 2):
				for m: Array in near.get(c + Vector2i(x, y), []):
					if p.distance_to(m[0]) > CLOSE + 1.5:
						continue
					var o: Dictionary = net.edges[m[1]]
					var shared := -1
					for n: int in [d.a, d.b]:
						if n == int(o.a) or n == int(o.b):
							shared = n if shared < 0 or p.distance_to(net.at[n]) < p.distance_to(net.at[shared]) else shared
					if shared < 0 or p.distance_to(net.at[shared]) > 13.0:
						return false
	return true


# ------------------------------------------------------------------ tunnels and chambers

## Joins the chosen edges into tunnels from chamber to chamber, with a chamber every SPACING meters.
static func _chains(net: Dictionary, out: Dictionary) -> void:
	var at := []
	for n in net.at.size():
		at.append(net.out[n].filter(func(e): return net.edges[e].has("in")))
	var keep := {}
	for n in net.at.size():
		if at[n].is_empty():
			continue
		if at[n].size() == 2 and net.border[n] == null:
			var a := _heading(net.edges[at[n][0]], n)
			var b := _heading(net.edges[at[n][1]], n)
			if absf(a.angle_to(-b)) < deg_to_rad(40.0):
				continue
		keep[n] = out.nodes.size()
		if net.border[n] != null:
			var c: Dictionary = net.border[n]
			out.nodes.append({"p": c.p, "border": c.axis, "dir": c.dir, "ways": []})
		else:
			out.nodes.append({"p": net.at[n], "ways": [], "name": ""})
	var seen := {}
	for n: int in keep.keys():
		for first: int in at[n]:
			if seen.has(first):
				continue
			var pts := PackedVector2Array([net.at[n]])
			var names := []
			var here := n
			var e := first
			while true:
				seen[e] = true
				var d: Dictionary = net.edges[e]
				var part: PackedVector2Array = d.pts.duplicate()
				if int(d.a) != here:
					part.reverse()
				pts.append_array(part.slice(1))
				for _q in part.size() - 1:
					names.append(d.name)
				here = d.b if int(d.a) == here else d.a
				if keep.has(here):
					break
				e = at[here][0] if at[here][0] != e else at[here][1]
				if seen.has(e):
					break
			if keep.has(here):
				_divide(out, keep[n], keep[here], pts, names)


## A tunnel along pts, cut where chambers go: at sharp bends and every SPACING meters.
static func _divide(out: Dictionary, a: int, b: int, pts: PackedVector2Array, names: Array) -> void:
	var along := PackedFloat32Array([0.0])
	for q in pts.size() - 1:
		along.append(along[q] + pts[q].distance_to(pts[q + 1]))
	var whole := along[-1]
	var stops := []
	for q in range(1, pts.size() - 1):
		if absf((pts[q] - pts[q - 1]).angle_to(pts[q + 1] - pts[q])) > deg_to_rad(38.0) and along[q] > 12.0 and whole - along[q] > 12.0 and (stops.is_empty() or along[q] - along[stops[-1]] > 12.0):
			stops.append(q)
	var all := []
	for leg in stops.size() + 1:
		var q0: int = 0 if leg == 0 else stops[leg - 1]
		var q1: int = pts.size() - 1 if leg == stops.size() else stops[leg]
		var n := maxi(1, roundi((along[q1] - along[q0]) / SPACING))
		for k in range(1, n):
			var want := lerpf(along[q0], along[q1], float(k) / n)
			var best := q0
			for q in range(q0 + 1, q1):
				if absf(along[q] - want) < absf(along[best] - want):
					best = q
			if along[best] - along[q0] > 16.0 and along[q1] - along[best] > 16.0 and (all.is_empty() or along[best] - along[all[-1]] > 16.0):
				all.append(best)
		if leg < stops.size():
			all.append(q1)
	var from := 0
	var last := a
	for k in all.size() + 1:
		var q: int = all[k] if k < all.size() else pts.size() - 1
		var to := b
		if k < all.size():
			to = out.nodes.size()
			out.nodes.append({"p": pts[q], "ways": [], "name": names[q - 1]})
		for n: int in [last, to]:
			if out.nodes[n].get("name", "x") == "":
				out.nodes[n].name = names[mini(from, names.size() - 1)]
		out.edges.append({"a": last, "b": to, "pts": pts.slice(from, q + 1), "name": names[mini(from, names.size() - 1)]})
		from = q
		last = to


## How deep everything lies: SINK under the ground, and never steep.
static func _levels(out: Dictionary, t: Dictionary) -> void:
	for n: Dictionary in out.nodes:
		if n.has("border"):
			var line := Vector2(0, 2) if int(n.border) == 0 else Vector2(2, 0)          # (only what both tiles have)
			n["z"] = minf(MapTileBuilder.height_at(t, n.p.x, n.p.y), minf(MapTileBuilder.height_at(t, n.p.x - line.x, n.p.y - line.y), MapTileBuilder.height_at(t, n.p.x + line.x, n.p.y + line.y))) - SINK
		else:
			n["z"] = _lowest(t, n.p, CHAMBER + 0.8) - SINK
		n["max"] = n.z
	for e: Dictionary in out.edges:
		var z := PackedFloat32Array()
		for p: Vector2 in e.pts:
			z.append(_lowest(t, p, 2.2) - SINK)
		e["z"] = z
	for _turn in 40:
		var changed := false
		for e: Dictionary in out.edges:
			var z: PackedFloat32Array = e.z
			z[0] = out.nodes[e.a].z
			z[-1] = out.nodes[e.b].z
			for q in range(1, z.size()):
				z[q] = minf(z[q], z[q - 1] + SLOPE * e.pts[q].distance_to(e.pts[q - 1]))
			for q in range(z.size() - 2, -1, -1):
				z[q] = minf(z[q], z[q + 1] + SLOPE * e.pts[q].distance_to(e.pts[q + 1]))
			e.z = z
			for end: Array in [[e.a, 0], [e.b, -1]]:
				if z[end[1]] < float(out.nodes[end[0]].z) - 0.001:
					out.nodes[end[0]].z = z[end[1]]
					changed = true
		if not changed:
			break
	# At a border the next tile must come to the same height, whatever lies behind it here: from there it goes down
	# no steeper than this.
	for n: Dictionary in out.nodes:
		n["min"] = n.max if n.has("border") else -INF
	for _turn in 40:
		var changed := false
		for e: Dictionary in out.edges:
			var long := _length(e.pts)
			for way: Array in [[out.nodes[e.a], out.nodes[e.b]], [out.nodes[e.b], out.nodes[e.a]]]:
				if float(way[0].min) - BORDER_SLOPE * long > float(way[1].min) + 0.001:
					way[1].min = float(way[0].min) - BORDER_SLOPE * long
					changed = true
		if not changed:
			break
	for e: Dictionary in out.edges:
		var z: PackedFloat32Array = e.z
		var far := 0.0
		var long := _length(e.pts)
		for q in z.size():
			if q > 0:
				far += e.pts[q].distance_to(e.pts[q - 1])
			z[q] = maxf(z[q], maxf(float(out.nodes[e.a].min) - BORDER_SLOPE * far, float(out.nodes[e.b].min) - BORDER_SLOPE * (long - far)))
		e.z = z
	for n: Dictionary in out.nodes:
		n.z = maxf(n.z, n.min)


static func _lowest(t: Dictionary, p: Vector2, r: float) -> float:
	var z := MapTileBuilder.height_at(t, p.x, p.y)
	for q in 8:
		var o := p + Vector2.from_angle(TAU * q / 8.0) * r
		z = minf(z, MapTileBuilder.height_at(t, clampf(o.x, 0.0, TILE), clampf(o.y, 0.0, TILE)))
	return z


## The size of the chambers and the ways out of them.
static func _chambers(out: Dictionary) -> void:
	for k in out.edges.size():
		var e: Dictionary = out.edges[k]
		for n: int in [e.a, e.b]:
			var node: Dictionary = out.nodes[n]
			if not node.has("border"):
				node.ways.append({"dir": _heading(e, n, 4.0), "half": HALF, "edge": k})
	for node: Dictionary in out.nodes:
		if node.has("border"):
			continue
		var least := PI
		for a in node.ways.size():
			for b in a:
				least = minf(least, absf(node.ways[a].dir.angle_to(node.ways[b].dir)))
		node["rc"] = clampf(HALF / sin(maxf(least * 0.5 - 0.035, 0.05)), CHAMBER, WIDEST)
		node["high"] = HIGH


## Free stretches of a chamber's wall: [[from, to], ...] as angles, counted on past a full turn.
static func _gaps(node: Dictionary) -> Array:
	var taken := []
	for w: Dictionary in node.ways:
		var a := fposmod((w.dir as Vector2).angle(), TAU)
		var h := asin(minf(float(w.half) / float(node.rc), 0.99))
		taken.append([a - h, a + h])
	taken.sort_custom(func(x, y): return x[0] < y[0])
	if taken.is_empty():
		return [[0.0, TAU]]
	var out := []
	for q in taken.size():
		var to: float = taken[q + 1][0] if q + 1 < taken.size() else float(taken[0][0]) + TAU
		if to > float(taken[q][1]):
			out.append([taken[q][1], to])
	return out


# ------------------------------------------------------------------ ways up

## Passages from the chambers to basements close by.
static func _links(out: Dictionary, t: Dictionary, occ: Dictionary, plans: Array) -> void:
	var few := []
	for bi in plans.size():
		var p: Dictionary = plans[bi]
		if not p.has("cellar") or p.kind in [Mall.KIND, Stadium.KIND]:
			continue
		var home: bool = p.kind == "house"
		var ring: PackedVector2Array = occ.rings[bi]
		var dice := float(absi(hash([ring[0], "drain"])) % 1000) / 1000.0
		if dice < (0.14 if home else 0.85):
			few.append([dice + (0.5 if home else 0.0), bi])
	few.sort()
	var own := range(out.nodes.size()).filter(func(n): return not out.nodes[n].has("border"))
	for f: Array in few:
		if out.links.size() >= LINKS:
			return
		var bi: int = f[1]
		var ring: PackedVector2Array = occ.rings[bi]
		var box: Rect2 = plans[bi].bb
		var bottom := float(plans[bi].floor) - float(plans[bi].cellar.depth)
		var near := []
		for n: int in own:
			var d: float = WorldStreamer._rect_dist(box, out.nodes[n].p)
			if d < LONGEST and out.nodes[n].rc < d + 1.0:
				near.append([d, n])
		near.sort()
		var spots := []
		var nx := mini(ceili(box.size.x / 0.7), 40)
		var ny := mini(ceili(box.size.y / 0.7), 40)
		for y in ny:
			for x in nx:
				var p := box.position + box.size * Vector2((x + 0.5) / nx, (y + 0.5) / ny)
				var in_by := -Digs._outside(ring, p)
				if in_by > 1.0 and in_by < 1.75:
					spots.append(p)
		for e: Array in near.slice(0, 3):
			var node: Dictionary = out.nodes[e[1]]
			if bottom - float(node.z) < PASS_HIGH + 1.0:
				continue
			spots.sort_custom(func(a, b): return a.distance_squared_to(node.p) < b.distance_squared_to(node.p))
			var done := false
			for q in range(0, spots.size(), 3):
				if q > 30 or spots[q].distance_to(node.p) > LONGEST:
					break
				if _link_free(out, e[1], spots[q]):
					_link(out, e[1], bi, spots[q], ring, bottom, plans[bi])
					done = true
					break
			if done:
				break


static func _link_free(out: Dictionary, n: int, to: Vector2) -> bool:
	var node: Dictionary = out.nodes[n]
	var c: Vector2 = node.p
	var dir := (to - c).normalized()
	if c.distance_to(to) < float(node.rc) + 3.0:
		return false
	var a := dir.angle()
	var h := asin(NARROW / float(node.rc)) + 0.05
	var ok := false
	var room := 0.0
	for g: Array in _gaps(node):
		for turn: float in [0.0, TAU, -TAU]:
			if a + turn - h > float(g[0]) and a + turn + h < float(g[1]):
				ok = true
				room = maxf(room, maxf(a + turn - h - float(g[0]), float(g[1]) - a - turn - h))
		if not (a - h > float(g[0]) and a + h < float(g[1])) and not (a + TAU - h > float(g[0]) and a + TAU + h < float(g[1])):
			room = maxf(room, float(g[1]) - float(g[0]))
	if not ok or room < _ladder_needs(node):           # its own ladder needs a wall too
		return false
	var end := to + dir * 0.8
	for e: Dictionary in out.edges:
		var pts: PackedVector2Array = e.pts
		var mine: bool = int(e.a) == n or int(e.b) == n
		for q in pts.size() - 1:
			if mine and minf(pts[q].distance_to(c), pts[q + 1].distance_to(c)) < 5.5:
				continue
			var near := Geometry2D.get_closest_points_between_segments(c, end, pts[q], pts[q + 1])
			if near[0].distance_to(near[1]) < HALF + NARROW + 0.6:
				return false
	for o in out.nodes.size():
		var other: Dictionary = out.nodes[o]
		if o != n and not other.has("border") and Geometry2D.get_closest_point_to_segment(other.p, c, end).distance_to(other.p) < float(other.rc) + SMALL + 0.4:
			return false
	for l: Dictionary in out.links:
		var from: Vector2 = out.nodes[l.node].p
		var near := Geometry2D.get_closest_points_between_segments(c + dir * float(node.rc), end, from + (l.dir as Vector2) * float(out.nodes[l.node].rc), l.p)
		if near[0].distance_to(near[1]) < SMALL + 1.3:
			return false
	return true


static func _ladder_needs(node: Dictionary) -> float:
	return 2.0 * asin(LADDER / float(node.rc)) + 0.03


static func _link(out: Dictionary, n: int, bi: int, to: Vector2, ring: PackedVector2Array, bottom: float, plan: Dictionary) -> void:
	var node: Dictionary = out.nodes[n]
	var dir := (to - (node.p as Vector2)).normalized()
	var mid := Vector2.ZERO
	for p in ring:
		mid += p / ring.size()
	var step := Vector2.ZERO
	var best := -INF
	for q in 8:
		var o := Vector2.from_angle(dir.angle() + TAU * q / 8.0)
		var score := -Digs._outside(ring, to + o * 0.95) + o.dot((mid - to).normalized()) * 0.6
		if score > best:
			best = score
			step = o
	var small := {"p": to - dir * (sqrt(SMALL * SMALL - 0.25) - 0.54), "z": node.z, "rc": SMALL, "high": PASS_HIGH + 0.15, "small": true, "name": "",
		"ways": [{"dir": -dir, "half": NARROW, "pass": out.links.size()}]}
	node.ways.append({"dir": dir, "half": NARROW, "pass": out.links.size()})
	out.nodes.append(small)
	var land := to + step * 0.95
	small["ladder"] = _ladder(to, dir, node.z, bottom, Vector3(land.x, bottom, land.y), float(node.z) + float(small.high), bi)
	small.ladder["cellar"] = bi
	small["top"] = bottom
	plan.cellar["drain"] = {"p": to, "land": land, "z": node.z}
	out.links.append({"node": n, "end": out.nodes.size() - 1, "bi": bi, "p": to, "dir": dir})


## A ladder in a shaft around p; `dir`: the wall it hangs on. As in RoofAccess.
static func _ladder(p: Vector2, dir: Vector2, z: float, top: float, land: Vector3, ceiling: float, bi: int) -> Dictionary:
	return {"p": p + dir * RoofAccess.HANG, "in": dir, "off": 0.12, "body": p, "low": z, "top": maxf(top, land.y) + 0.05, "rail": top - 0.30, "land": land,
		"hatch": true, "ceiling": ceiling, "tint": Color(0.36, 0.30, 0.27), "bi": bi}


## Every chamber gets a ladder up to a manhole, where there is a place for one.
static func _ladders(out: Dictionary, t: Dictionary, occ: Dictionary) -> void:
	for n in out.nodes.size():
		var node: Dictionary = out.nodes[n]
		if node.has("border") or node.has("small"):
			continue
		# Some of the lamps still burn, a few of them badly.
		var dice := absi(hash([node.p.round(), t.i, t.j])) % 100
		node["lamp"] = 0.0 if dice > 45 else (-1.0 if dice < 9 else 1.0)
		var spots := []
		var needs := _ladder_needs(node)
		for g: Array in _gaps(node):
			var room := float(g[1]) - float(g[0]) - needs
			if room < 0.0:
				continue
			for k in 5:
				spots.append([absf(k - 2.0) * 0.1 - minf(room, 1.0), lerpf(float(g[0]) + needs * 0.5, float(g[1]) - needs * 0.5, k / 4.0)])
		spots.sort()
		for s: Array in spots:
			var dir := Vector2.from_angle(s[1])
			var far := sqrt(float(node.rc) * float(node.rc) - LADDER * LADDER)
			var p: Vector2 = node.p + dir * (far - 0.04 - SHAFT)
			var land := p + dir * 0.98
			if not Rect2(1.5, 1.5, TILE - 3.0, TILE - 3.0).has_point(p) or not Rect2(0.5, 0.5, TILE - 1.0, TILE - 1.0).has_point(land):
				continue
			if _built_on(occ, p, 1.0) or _built_on(occ, land, 0.5):
				continue
			var z := MapTileBuilder.height_at(t, p.x, p.y)
			var lz := MapTileBuilder.height_at(t, land.x, land.y)
			if absf(lz - z) > 0.5:
				continue
			node["ladder"] = _ladder(p, dir, node.z, z, Vector3(land.x, lz, land.y), float(node.z) + float(node.high), -1 - n)
			node["top"] = z - 0.12
			node.ladder["cover"] = out.covers.size()
			out.covers.append({"p": p, "z": z, "n": _normal(t, p), "node": n, "ring": circle(p, HOLE)})
			break


static func _built_on(occ: Dictionary, p: Vector2, r: float) -> bool:
	for o: Vector2 in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		if InteriorBuilder._inside_other(occ, p + o, -1):
			return true
	return false


static func _normal(t: Dictionary, p: Vector2) -> Vector3:
	var e := 0.2
	return Vector3(MapTileBuilder.height_at(t, p.x - e, p.y) - MapTileBuilder.height_at(t, p.x + e, p.y), 2.0 * e,
		MapTileBuilder.height_at(t, p.x, p.y - e) - MapTileBuilder.height_at(t, p.x, p.y + e)).normalized()


static func circle(c: Vector2, r: float, n := 12) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in n:
		out.append(c + Vector2.from_angle(TAU * (q + 0.5) / n) * r)
	return out


# ------------------------------------------------------------------ the last details

## Tunnels begin at the walls of their chambers.
static func _trim(out: Dictionary) -> void:
	for node: Dictionary in out.nodes:
		for w: Dictionary in node.ways:
			w["far"] = sqrt(float(node.rc) * float(node.rc) - float(w.half) * float(w.half))
	for k in out.edges.size():
		var e: Dictionary = out.edges[k]
		var pts: PackedVector2Array = e.pts
		var z: PackedFloat32Array = e.z
		var firsts := []
		for end in 2:
			var n: Dictionary = out.nodes[e.a if end == 0 else e.b]
			if n.has("border"):
				var h := HALF / absf(n.dir[n.border])
				var line := Vector2(0, h) if int(n.border) == 0 else Vector2(h, 0)
				firsts.append(line)
				var next := 1 if end == 0 else pts.size() - 2
				if pts.size() > 2 and pts[next].distance_to(n.p) < 0.8:
					pts.remove_at(next)
					z.remove_at(next)
				continue
			var way: Dictionary = n.ways.filter(func(w): return w.get("edge", -1) == k)[0] if end == 0 or int(e.a) != int(e.b) else n.ways.filter(func(w): return w.get("edge", -1) == k)[1]
			# The first point outside of the chamber's circle, and the wall before it.
			var q := 0 if end == 0 else pts.size() - 1
			var step := 1 if end == 0 else -1
			while q + step >= 0 and q + step < pts.size() and pts[q].distance_to(n.p) <= float(way.far) + 0.4:
				q += step
			var cut: Vector2 = n.p + (way.dir as Vector2) * float(way.far)
			if end == 0:
				pts = PackedVector2Array([cut]) + pts.slice(q)
				z = PackedFloat32Array([n.z]) + z.slice(q)
			else:
				pts = pts.slice(0, q + 1)
				pts.append(cut)
				z = z.slice(0, q + 1)
				z.append(n.z)
			firsts.append((way.dir as Vector2).orthogonal() * HALF * (1.0 if end == 0 else -1.0))
		# Not steep right behind a chamber either.
		for end in 2:
			var far := 0.0
			for m in range(1, z.size() - 1):
				var q := m if end == 0 else z.size() - 1 - m
				far += pts[q].distance_to(pts[q - 1 if end == 0 else q + 1])
				var from := z[0] if end == 0 else z[-1]
				z[q] = clampf(z[q], from - 0.22 * far, from + 0.22 * far)
				if far > 12.0:
					break
		var side := PackedVector2Array()
		for q in pts.size():
			if q == 0 or q == pts.size() - 1:
				side.append(firsts[0 if q == 0 else 1])
				continue
			var d0 := (pts[q] - pts[q - 1]).normalized()
			var d1 := (pts[q + 1] - pts[q]).normalized()
			var m := (d0 + d1).normalized().orthogonal()
			side.append(m * HALF / maxf(m.dot(d0.orthogonal()), 0.6))
		# The same side everywhere, also where the border gave it.
		for q: int in [0, side.size() - 1]:
			var d := pts[1] - pts[0] if q == 0 else pts[-1] - pts[-2]
			if side[q].dot(d.orthogonal()) < 0.0:
				side[q] = -side[q]
		e.pts = pts
		e.z = z
		e["side"] = side


static func _index(out: Dictionary) -> void:
	var put := func(p: Vector2, what: Array) -> void:
		var c := Vector2i((p / CELL).floor())
		if not out.cells.has(c):
			out.cells[c] = []
		if not what in out.cells[c]:
			out.cells[c].append(what)
	for n in out.nodes.size():
		if out.nodes[n].has("border"):
			continue
		put.call(out.nodes[n].p, ["n", n])
	for e in out.edges.size():
		for p in _dense(out.edges[e].pts, 20.0):
			put.call(p, ["e", e])
	for l in out.links.size():
		put.call(out.nodes[out.links[l].node].p, ["p", l])
		put.call(out.links[l].p, ["p", l])
	for e in out.edges.size():
		for end in 2:
			var n: Dictionary = out.nodes[out.edges[e].a if end == 0 else out.edges[e].b]
			if n.has("border"):
				out.ends.append({"p": n.p, "z": n.z, "axis": n.border, "edge": e, "end": end})


## Is a point (tile-local, y up) inside of the tunnels? `more`: that much around them counts too.
static func holds(s: Dictionary, p: Vector3, more := 0.0) -> bool:
	var at := Vector2(p.x, p.z)
	var c := Vector2i((at / CELL).floor())
	for y in range(-1, 2):
		for x in range(-1, 2):
			for w: Array in s.cells.get(c + Vector2i(x, y), []):
				if w[0] == "n":
					var n: Dictionary = s.nodes[w[1]]
					if at.distance_to(n.p) < float(n.rc) + more and p.y > float(n.z) - 0.6 - more and p.y < float(n.z) + float(n.high) + more:
						return true
					if n.has("ladder") and at.distance_to(n.ladder.body) < SHAFT + more and p.y > float(n.z) and p.y < float(n.top) + 0.2:
						return true
				elif w[0] == "e":
					var e: Dictionary = s.edges[w[1]]
					for q in e.pts.size() - 1:
						var near := Geometry2D.get_closest_point_to_segment(at, e.pts[q], e.pts[q + 1])
						if near.distance_to(at) < HALF + 0.1 + more:
							var z := lerpf(e.z[q], e.z[q + 1], near.distance_to(e.pts[q]) / maxf(e.pts[q].distance_to(e.pts[q + 1]), 0.01))
							if p.y > z - 0.6 - more and p.y < z + 2.7 + more:
								return true
				else:
					var l: Dictionary = s.links[w[1]]
					var n: Dictionary = s.nodes[l.node]
					if Geometry2D.get_closest_point_to_segment(at, n.p, l.p).distance_to(at) < NARROW + 0.1 + more and p.y > float(n.z) - 0.6 - more and p.y < float(n.z) + PASS_HIGH + more:
						return true
	return false
