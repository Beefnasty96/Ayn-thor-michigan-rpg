class_name PowerLines
extends RefCounted
## Power lines along the streets of many neighborhoods and of country roads: wooden poles on one side, wires that sag
## between them, transformers, and a line from the nearest pole to every house.
## Which streets have them comes from the place alone, and a line always has a pole where its street leaves the tile,
## so the lines of two tiles meet. Safe on worker threads.

const VIEW := 420.0              ## of the wires
const NEIGHBORHOOD := 560.0      ## meters
const SHARE := 0.72              ## of the neighborhoods, and of the stretches of country road
const DOWNTOWN := 0.5            ## where big buildings cover this much of what houses cover, the wires are under the ground
const BLOCK := 125.0
const BUSY := ["primary", "secondary", "tertiary"]
const QUIET := ["residential", "unclassified"]
const SPAN := 38.0
const HIGH := 10.4               ## of a pole
const DROP := 7.3                ## where the lines to the houses leave
const NEUTRAL := 8.3
const PHONE := 6.3
const REACH := 36.0              ## from a pole to a house
const TILE := 1000.0
const PIECES := 4
const PERCH := 40.0              ## the grid in which birds look for a wire


## {"poles": [{"at", "z", "side": along its crossarm, "arm": bool, "can": bool}], "spans": [[pole, pole], ...]}
static func plan(t: Dictionary, occ: Dictionary, edges: Dictionary) -> Dictionary:
	var out := {"poles": [], "spans": []}
	if t.get("open_water", false):
		return out
	var streets := []
	for l: Dictionary in edges.lines:
		if l.way != null and not l.bridge and not l.link and (l.c in BUSY or l.c in QUIET):
			streets.append(l)
	var site := Site.new(t, occ, edges)
	for chain: Dictionary in _chains(streets):
		_along(out, site, chain)
	return out


## What a pole can't stand in.
class Site:
	var t: Dictionary
	var town: StreetData.Town
	var lines: Array
	var near: Dictionary
	var cells: Dictionary
	var rings: Array
	var small := PackedFloat32Array()    ## square meters of houses per BLOCK x BLOCK
	var big := PackedFloat32Array()      ## and of tall buildings that aren't houses
	var bays := []                   ## parking along the curb
	var stadiums := []               ## outlines of what is built at stadiums, and of the roofs over the drive at airports
	var signs := {}                  ## 4 m cell of a street sign or a mast of traffic lights

	func _init(tile: Dictionary, occ: Dictionary, edges: Dictionary) -> void:
		t = tile
		town = edges.town
		lines = edges.lines
		bays = edges.bays
		near = StreetEdges._segment_grid(lines)
		cells = occ.cells
		rings = occ.rings
		stadiums = Stadium.grounds(t, 1.0) + Airports.roofed(t)
		small.resize(64)
		big.resize(64)
		for b: Dictionary in t.vec.get("buildings", []):
			var c := Vector2i((Vector2(b.o[0], b.o[1]) / BLOCK).floor()).clamp(Vector2i.ZERO, Vector2i(7, 7))
			var area := absf(MapTileBuilder._ring_area(b.o))
			if area < 420.0:
				small[c.y * 8 + c.x] += area
			elif float(b.t) - float(b.b) > 7.5:
				big[c.y * 8 + c.x] += area
		var data := StreetSigns.read(t.i, t.j)
		for p: Dictionary in data.posts:
			signs[Vector2i((p.at as Vector2 / 4.0).floor())] = signs.get(Vector2i((p.at as Vector2 / 4.0).floor()), []) + [p.at]
		for s: Dictionary in data.lights:
			for p: Vector2 in s.poles:
				signs[Vector2i((p / 4.0).floor())] = signs.get(Vector2i((p / 4.0).floor()), []) + [p]

	## Tall buildings side by side?
	func downtown(p: Vector2) -> bool:
		var c := Vector2i((p / BLOCK).floor()).clamp(Vector2i.ZERO, Vector2i(7, 7))
		return big[c.y * 8 + c.x] > 2000.0 and big[c.y * 8 + c.x] > small[c.y * 8 + c.x] * DOWNTOWN

	## Is p clear of buildings, streets, paths and signs?
	func clear(p: Vector2) -> bool:
		for bi: int in cells.get(Vector2i((p / 8.0).floor()), []):
			for o: Vector2 in [Vector2.ZERO, Vector2(0.9, 0), Vector2(-0.9, 0), Vector2(0, 0.9), Vector2(0, -0.9)]:
				if Geometry2D.is_point_in_polygon(p + o, rings[bi]):
					return false
		if stadiums.any(func(r): return Geometry2D.is_point_in_polygon(p, r)):
			return false
		var home := Vector2i((p / 16.0).floor())
		for y in range(-1, 2):
			for x in range(-1, 2):
				var list: PackedInt32Array = near.get(home + Vector2i(x, y), PackedInt32Array())
				for e in range(0, list.size(), 2):
					var l: Dictionary = lines[list[e]]
					var gap: float = l.half + (0.45 if l.street else 0.25)
					if Geometry2D.get_closest_point_to_segment(p, l.pts[list[e + 1]], l.pts[list[e + 1] + 1]).distance_to(p) < gap:
						return false
		for b: Dictionary in bays:
			if (b.box as Rect2).grow(0.5).has_point(p) and Geometry2D.is_point_in_polygon(p, b.ring):
				return false
		home = Vector2i((p / 4.0).floor())
		for y in range(-1, 2):
			for x in range(-1, 2):
				for s: Vector2 in signs.get(home + Vector2i(x, y), []):
					if s.distance_to(p) < 1.3:
						return false
		return true


## Streets joined up at their ends where they go straight on: [{"pts", "half", "busy"}, ...], the last two per point
static func _chains(streets: Array) -> Array:
	var ends := {}                   # place -> [[street, 0: its start or 1: its end], ...]
	for n in streets.size():
		var pts: PackedVector2Array = streets[n].raw
		for e in 2:
			var key := Vector2i((pts[0 if e == 0 else pts.size() - 1] * 4.0).round())
			ends[key] = ends.get(key, []) + [[n, e]]
	var next := {}                   # Vector2i(street, end) -> the same of the one that goes on there
	for key: Vector2i in ends:
		var pairs := []
		var list: Array = ends[key]
		for a in list.size():
			for b in range(a + 1, list.size()):
				if list[a][0] == list[b][0]:
					continue
				var straight := -_out(streets[list[a][0]].raw, list[a][1]).dot(_out(streets[list[b][0]].raw, list[b][1]))
				if straight > 0.8:
					pairs.append([straight + (0.2 if streets[list[a][0]].c == streets[list[b][0]].c else 0.0), list[a], list[b]])
		pairs.sort_custom(func(p, q): return p[0] > q[0])
		for p: Array in pairs:
			var a := Vector2i(p[1][0], p[1][1])
			var b := Vector2i(p[2][0], p[2][1])
			if not next.has(a) and not next.has(b):
				next[a] = b
				next[b] = a
	var used := {}
	var out := []
	for n in streets.size():
		if used.has(n):
			continue
		# Back to where it begins, then along it.
		var at := Vector2i(n, 0)
		var seen := {n: true}
		while next.has(at) and not seen.has(next[at].x):
			at = Vector2i(next[at].x, 1 - next[at].y)
			seen[at.x] = true
		var pts := PackedVector2Array()
		var busy := []
		var widths := PackedFloat32Array()
		while not used.has(at.x):
			used[at.x] = true
			var raw: PackedVector2Array = streets[at.x].raw
			if at.y == 1:
				raw = raw.duplicate()
				raw.reverse()
			for q in raw.size():
				if pts.is_empty() or pts[pts.size() - 1].distance_to(raw[q]) > 0.05:
					pts.append(raw[q])
					widths.append(streets[at.x].half)
					busy.append(streets[at.x].c in BUSY)
			var far := Vector2i(at.x, 1 - at.y)
			if not next.has(far):
				break
			at = next[far]
		if pts.size() > 1:
			out.append({"pts": pts, "half": widths, "busy": busy})
	return out


## Which way a street leaves from one of its ends.
static func _out(pts: PackedVector2Array, end: int) -> Vector2:
	var n := pts.size()
	return (pts[mini(2, n - 1)] - pts[0]).normalized() if end == 0 else (pts[maxi(n - 3, 0)] - pts[n - 1]).normalized()


## Has this place power lines, for streets that run mostly east and west (or not)?
static func _has(t: Dictionary, town: StreetData.Town, p: Vector2, east: bool, busy: bool) -> bool:
	var q := town.at(p)
	var w := Vector2(t.i * TILE + p.x, (t.j + 1) * TILE - p.y)
	var rnd := absi(hash(Vector3i(floori(w.x / NEIGHBORHOOD), floori(w.y / NEIGHBORHOOD), 91)))
	if YardFences._share(rnd, 0) > SHARE:
		return false
	# In a grid of streets the lines run along those of one direction, and along the busy ones.
	return busy or q < 0.9 or east == (rnd & 1 == 0)


static func _along(out: Dictionary, site: Site, chain: Dictionary) -> void:
	var pts: PackedVector2Array = chain.pts
	var inside := Rect2(0, 0, TILE, TILE)
	# The parts inside the tile, from edge to edge: see _stretch()
	var part := []
	var s := 0.0
	for q in pts.size() - 1:
		var a := pts[q]
		var b := pts[q + 1]
		var d := (b - a).normalized()
		var f0 := 0.0
		var f1 := 1.0
		for axis in 2:
			var v: float = b[axis] - a[axis]
			if absf(v) < 0.0001:
				if a[axis] < 0.0 or a[axis] > TILE:
					f1 = -1.0
				continue
			var x0: float = -a[axis] / v
			var x1: float = (TILE - a[axis]) / v
			f0 = maxf(f0, minf(x0, x1))
			f1 = minf(f1, maxf(x0, x1))
		if f1 <= f0:
			if not part.is_empty():
				_stretch(out, site, part, s)
			part = []
			s = 0.0
			continue
		if part.is_empty():
			part.append([a.lerp(b, f0), d, chain.half[q], 0.0, f0 > 0.0, chain.busy[q]])
		s += a.distance_to(b) * (f1 - f0)
		part.append([a.lerp(b, f1), d, chain.half[q], s, f1 < 1.0, chain.busy[q]])
		if f1 < 1.0:
			_stretch(out, site, part, s)
			part = []
			s = 0.0
	if not part.is_empty():
		_stretch(out, site, part, s)


## Poles along a stretch of street. part: [[point, direction before it, half width, meters, at the edge of the tile, a busy street], ...]
static func _stretch(out: Dictionary, site: Site, part: Array, long: float) -> void:
	if long < (6.0 if part[0][4] or part[-1][4] else 24.0):
		return
	var n := maxi(1, roundi(long / SPAN))
	var last := -1
	var q := 1
	for k in n + 1:
		var want := long * k / n
		# On the same side whichever way the street was drawn. Where it leaves the tile, both tiles have to see it the same
		# way, so a line may cross the street halfway between two edges.
		var by: Array = part[0] if part[0][4] and (k * 2 <= n or not part[-1][4]) else part[-1]
		var way: Vector2 = by[1] if by[4] else part[-1][0] - part[0][0]
		var east := absf(way.x) > absf(way.y)
		var side := -1.0 if (way.x if east else way.y) < 0.0 else 1.0
		var busy: bool = by[5]
		var fixed: bool = k == 0 and part[0][4] or k == n and part[-1][4]
		var at := {}
		for move: float in [0.0] if fixed else [0.0, 2.5, -2.5, 5.0, -5.0, 8.0, -8.0, 11.0, -11.0, 14.0]:
			var x := want + move
			if x < 0.0 or x > long:
				continue
			q = 1
			while q < part.size() - 1 and part[q][3] < x:
				q += 1
			var from: Array = part[q - 1]
			var to: Array = part[q]
			var p: Vector2 = (from[0] as Vector2).lerp(to[0], clampf((x - from[3]) / maxf(to[3] - from[3], 0.001), 0.0, 1.0))
			var d: Vector2 = to[1]
			var over := Vector2(-d.y, d.x) * side
			# Between the curb and the sidewalk, or behind that.
			for off: float in [1.25, 0.95, 3.9] if site.town.at(p) >= StreetEdges.CURBS else [2.6, 3.8]:
				var foot := p + over * (float(to[2]) + off)
				if fixed or site.clear(foot) and Rect2(0, 0, TILE, TILE).has_point(foot):
					at = {"at": foot, "p": p, "d": d, "over": over}
					break
			if not at.is_empty():
				break
		if at.is_empty():
			continue                     # the next one is farther away then
		if not fixed and site.downtown(at.p) or not _has(site.t, site.town, at.p, east, busy):
			last = -1
			continue
		at["z"] = MapTileBuilder.height_at(site.t, clampf(at.at.x, 0.0, TILE), clampf(at.at.y, 0.0, TILE))
		at["arm"] = busy
		at["can"] = not fixed and YardFences._hash(site.t, at.at, 7) % 3 == 0
		at["side"] = at.over
		out.poles.append(at)
		var id: int = out.poles.size() - 1
		if last >= 0:
			var before: Dictionary = out.poles[last]
			var span: float = (before.at as Vector2).distance_to(at.at)
			if span < 85.0 and span > 3.0:
				out.spans.append([last, id])
		last = id


# ------------------------------------------------------------------ what one sees

class Wires:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()

	## A wire that hangs `sag` meters down in its middle.
	func hang(a: Vector3, b: Vector3, sag: float, r: float) -> void:
		var steps := clampi(ceili(a.distance_to(b) / 5.0), 3, 9)
		var from := v.size()
		for k in steps + 1:
			var f := float(k) / steps
			var p := a.lerp(b, f) - Vector3.UP * sag * 4.0 * f * (1.0 - f)
			var d := (b - a - Vector3.UP * sag * 4.0 * (1.0 - 2.0 * f)).normalized()
			for s: float in [-1.0, 1.0]:
				v.append(p)
				n.append(d)
				uv.append(Vector2(s, r))
		for k in steps:
			var i := from + k * 2
			idx.append_array([i, i + 1, i + 3, i, i + 3, i + 2])

	func mesh() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m


static func _wires(all: Dictionary, p: Vector2) -> Wires:
	var key := Vector2i((p / (TILE / PIECES)).floor()).clamp(Vector2i.ZERO, Vector2i.ONE * (PIECES - 1))
	if not all.has(key):
		all[key] = Wires.new()
	return all[key]


## The wires as meshes; poles and what hangs on them go into `parts`.
static func add(parts: TrimKit.Parts, lines: Dictionary, t: Dictionary, looks: Array, plans: Array, occ: Dictionary) -> Array:
	var all := {}
	var steel := Color(0.62, 0.64, 0.65)
	var fences: Dictionary = t.get("fence_cells", {})
	for p: Dictionary in lines.poles:
		var rnd := YardFences._hash(t, p.at, 3)
		var brown: Color = [Color(0.42, 0.34, 0.27), Color(0.50, 0.44, 0.37), Color(0.36, 0.29, 0.23)][rnd % 3]
		var over := Vector3(p.over.x, 0, p.over.y)
		var foot := Vector3(p.at.x, p.z, p.at.y)
		var turn := over.rotated(Vector3.UP, float(rnd % 60) * 0.1)
		parts.stand(TrimKit.POLE, foot - Vector3.UP * 0.3, HIGH + 0.3, turn, brown)
		for q in 4:
			var a := Vector3(0.13, 0, 0).rotated(Vector3.UP, TAU * q / 4.0)
			var b := Vector3(0.13, 0, 0).rotated(Vector3.UP, TAU * (q + 1) / 4.0)
			parts.wall(foot + a, foot + b, -0.3, 6.0)
		if p.arm:
			parts.put(TrimKit.ARM, foot + over * 1.15 + Vector3.UP * (HIGH - 0.45 - TrimKit.UP), foot - over * 1.15 + Vector3.UP * (HIGH - 0.45 - TrimKit.UP), 1.0, Vector3(p.d.x, 0, p.d.y), brown)
			for x: float in [-1.05, 1.05]:
				parts.stand(TrimKit.KNOB, foot + over * x + _arm(p) + Vector3.UP * (HIGH - 0.40 - TrimKit.UP), 1.0, over, Color(0.45, 0.47, 0.50))
		parts.stand(TrimKit.KNOB, foot + Vector3.UP * (HIGH - 0.02 - TrimKit.UP), 1.0, over, Color(0.45, 0.47, 0.50))
		if p.can:
			parts.stand(TrimKit.CAN, foot + Vector3.UP * (NEUTRAL + 0.25 - TrimKit.UP), 1.0, over, steel)
			_wires(all, p.at).hang(foot + over * 0.42 + Vector3.UP * (NEUTRAL + 1.3), foot + Vector3.UP * (HIGH + 0.12), 0.0, 0.006)
		fences[FenceKit.cell(p.at)] = true
	for s: Array in lines.spans:
		var a: Dictionary = lines.poles[s[0]]
		var b: Dictionary = lines.poles[s[1]]
		var from := Vector3(a.at.x, a.z, a.at.y)
		var to := Vector3(b.at.x, b.z, b.at.y)
		var long := from.distance_to(to)
		var w := _wires(all, (a.at + b.at) * 0.5)
		var sag := long * long * 0.00045
		w.hang(from + Vector3.UP * (HIGH + 0.13), to + Vector3.UP * (HIGH + 0.13), sag, 0.007)
		if a.arm and b.arm:
			for x: float in [-1.05, 1.05]:
				w.hang(from + Vector3(a.over.x, 0, a.over.y) * x + _arm(a) + Vector3.UP * (HIGH - 0.25), to + Vector3(b.over.x, 0, b.over.y) * x + _arm(b) + Vector3.UP * (HIGH - 0.25), sag, 0.007)
		w.hang(_beside(a, NEUTRAL), _beside(b, NEUTRAL), sag * 1.15, 0.010)
		w.hang(_beside(a, PHONE), _beside(b, PHONE), sag * 1.3, 0.020)
		for e in ceili(long / 1.2):
			# Trees keep out of the wires.
			fences[FenceKit.cell(a.at.lerp(b.at, minf(e * 1.2 / long, 1.0)))] = true
	t["fence_cells"] = fences
	# Birds sit on the lowest two wires.
	var perches := {}
	for s: Array in lines.spans:
		var a: Dictionary = lines.poles[s[0]]
		var b: Dictionary = lines.poles[s[1]]
		var sag: float = Vector3(a.at.x, a.z, a.at.y).distance_squared_to(Vector3(b.at.x, b.z, b.at.y)) * 0.00045
		var cell := Vector2i((((a.at as Vector2) + b.at) * 0.5 / PERCH).floor())
		perches[cell] = perches.get(cell, []) + [[_beside(a, NEUTRAL), _beside(b, NEUTRAL), sag * 1.15], [_beside(a, PHONE), _beside(b, PHONE), sag * 1.3]]
	t["wire_cells"] = perches
	_to_houses(parts, all, lines, t, looks, plans, occ)
	return all.values().map(func(w): return w.mesh())


## Crossarms are bolted to one face of the pole.
static func _arm(p: Dictionary) -> Vector3:
	return Vector3(p.d.x, 0, p.d.y) * 0.165


## On the street's side of a pole.
static func _beside(p: Dictionary, h: float) -> Vector3:
	return Vector3(p.at.x, p.z + h, p.at.y) - Vector3(p.over.x, 0, p.over.y) * 0.14


## A line from the nearest pole to every house, to a pipe at one of its corners that goes down to the meter.
static func _to_houses(parts: TrimKit.Parts, all: Dictionary, lines: Dictionary, t: Dictionary, looks: Array, plans: Array, occ: Dictionary) -> void:
	var at := {}
	for p: Dictionary in lines.poles:
		var key := Vector2i((p.at / REACH).floor())
		at[key] = at.get(key, []) + [p]
	if at.is_empty():
		return
	var gray := Color(0.58, 0.60, 0.61)
	for bi in looks.size():
		var look: Dictionary = looks[bi]
		if look.is_empty() or look.kind != "house":
			continue
		var ring: PackedVector2Array = occ.rings[bi]
		var home := Vector2i((ring[0] / REACH).floor())
		var near := []
		for y in range(-1, 2):
			for x in range(-1, 2):
				near.append_array(at.get(home + Vector2i(x, y), []))
		if near.is_empty():
			continue
		var turn := signf(InteriorBuilder._signed_area(ring))
		var doors := InteriorBuilder.all_doors(plans[bi])
		var best := {}
		var best_d := REACH
		for q in ring.size():
			var p0 := ring[q]
			var p1 := ring[(q + 1) % ring.size()]
			var long := p0.distance_to(p1)
			if long < 2.0:
				continue
			var e := (p1 - p0) / long
			var away := Vector2(e.y, -e.x) * turn
			for x: float in [0.33, long - 0.33]:
				var p := p0 + e * x
				for pole: Dictionary in near:
					var to: Vector2 = pole.at - p
					var d := to.length()
					if d < best_d and to.dot(away) > d * 0.25 and not doors.any(func(o): return (o.c as Vector2).distance_to(p) < 1.0):
						best_d = d
						best = {"p": p, "away": away, "pole": pole}
		if best.is_empty():
			continue
		var top: float = float(look.floor) + float(look.top) + 0.85
		var pole: Dictionary = best.pole
		if top > pole.z + DROP + 1.5:
			continue
		var p: Vector2 = best.p + best.away * 0.045
		var a := _beside(pole, minf(DROP, NEUTRAL - 0.2))
		var b := Vector3(p.x, top - 0.08, p.y)
		var free := true
		for k in range(1, 9):
			var f := k / 9.0
			var over := Vector2(a.x, a.z).lerp(p, f)
			if InteriorBuilder.neighbour_top(occ, over, bi) > lerpf(a.y, b.y, f) - 1.6:
				free = false
				break
		if not free:
			continue
		var side := Vector3(best.away.x, 0, best.away.y)
		var low: float = minf(float(look.floor) + 1.5, top - 1.6)
		low = maxf(low, MapTileBuilder.height_at(t, p.x, p.y) + 1.1)
		if top - low < 1.2:
			continue
		parts.stand(TrimKit.MAST, Vector3(p.x, low, p.y), top - low, side, gray)
		parts.stand(TrimKit.METER, Vector3(best.p.x, low - 0.3 - TrimKit.UP, best.p.y), 1.0, side, gray)
		_wires(all, (pole.at + p) * 0.5).hang(a, b, best_d * best_d * 0.0008 + 0.1, 0.011)
