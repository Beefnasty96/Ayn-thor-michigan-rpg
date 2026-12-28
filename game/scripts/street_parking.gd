class_name StreetParking
extends RefCounted
## Parking spots along the streets downtown: where the pavement between the curb and the fronts of buildings is
## wide, the curb steps back and marked spots take its place, at the height of the street. A sidewalk as wide as
## usual stays along the buildings. StreetEdges._dress() asks for the bays of each curb and moves it; the
## spots are kept in edges.parking (and in a loaded tile's "parking"), for cars. Safe on worker threads.

const ANGLED := 5.6                  ## depth of a bay with slanted spots,
const PARALLEL := 2.5                ## and of one with spots along the curb
const KEEP := 2.9                    ## of sidewalk that has to stay at least,
const WALK := 5.0                    ## and more than this only if there is no use for it:
const AISLE := 5.5                   ## room to drive between the street and the slanted spots, up to this
const TURN := PI / 3.0               ## of a slanted spot from the curb
const WIDE := 2.6
const LONG := 4.9
const ALONG := 6.4                   ## length of a spot along the curb
const CORNER := 9.5                  ## no spots this near to a street corner (the curb comes out again there),
const DRIVE := 1.5                   ## to a driveway
const CROSS := 2.5                   ## or a path across the street
const GAP := 9.0                     ## a bay goes on past a gap this wide between two buildings
const STEP := 1.0
const LINE := Color(0.86, 0.86, 0.83, 0.6)
const LINE_HALF := 0.055


## The bays of a run of curb (see StreetEdges), before its stations are made: [{"from", "to": meters along it, "taper",
## "deep", "slant": are its spots slanted}, ...]. Only inside the tile, so that both sides of an edge agree.
static func choose(run: Dictionary, normals: PackedVector2Array, hard: PackedByteArray, total: float, town: StreetData.Town,
		occ: Dictionary, poles: PackedVector2Array, lanes: Array, taken: Array) -> Array:
	if run.median or run.fill > 0.0 or occ.is_empty() or hard.find(1) < 0:
		return []
	var pts: PackedVector2Array = run.pts
	var along: PackedFloat32Array = run.along
	var last := pts.size() - 1
	var many := int(total / STEP)
	var room := PackedFloat32Array()     # pavement from the curb to the building, 0 no place, -1 no building
	room.resize(many)
	var inner := Rect2(0, 0, StreetEdges.TILE, StreetEdges.TILE).grow(-3.0)
	var q := 0
	for k in many:
		var s := (k + 0.5) * STEP
		while q < last - 1 and along[q + 1] < s:
			q += 1
		var n := normals[q]
		var p := pts[q].lerp(pts[q + 1], (s - along[q]) / maxf(along[q + 1] - along[q], 1e-4))
		if run.corner[q] or not hard[clampi(int(s / total * hard.size()), 0, hard.size() - 1)] or not inner.has_point(p) or not inner.has_point(p + n * 6.0):
			continue
		room[k] = -1.0
		var y := 1.0
		var far := StreetEdges.PLAZA if town.at(p) > StreetEdges.DOWNTOWN else 13.0
		while y < far:
			if InteriorBuilder._inside_other(occ, p + n * y, -1):
				room[k] = y - 0.25
				break
			y += 0.5
	if room.count(0.0) + room.count(-1.0) == many:
		return []
	# Not near corners, driveways, crosswalks and bends.
	var closed: bool = run.closed
	var keep_off := func(a: float, b: float) -> void:
		for k in range(floori(a / STEP), ceili(b / STEP)):
			if closed:
				room[posmod(k, many)] = 0.0
			elif k >= 0 and k < many:
				room[k] = 0.0
	for e in last:
		if run.corner[e]:
			if e > 0 and run.corner[e - 1]:
				continue
			var end := e
			while end < last and run.corner[end]:
				end += 1
			keep_off.call(along[e] - CORNER, along[end] + CORNER)
		elif e > 0 and normals[e].dot(normals[e - 1]) < 0.985:
			keep_off.call(along[e] - 1.5, along[e] + 1.5)
	for c: Array in run.cuts:
		var off: float = c[1] + c[2] + (DRIVE if c[3] else CROSS)
		keep_off.call(c[0] - off, c[0] + off)
	# Nor where a street sign or the mast of traffic lights stands.
	var box := StreetEdges._box(pts).grow(9.0)
	for p in poles:
		if not box.has_point(p):
			continue
		for e in last:
			var c := Geometry2D.get_closest_point_to_segment(p, pts[e], pts[e + 1])
			if c.distance_to(p) < 9.0 and normals[e].dot(p - c) > -1.0:
				keep_off.call(along[e] + pts[e].distance_to(c) - 1.5, along[e] + pts[e].distance_to(c) + 1.5)
	# Another street or a driveway behind the curb takes room away like a building.
	var reach := ANGLED + AISLE + WALK
	box = StreetEdges._box(pts).grow(reach)
	for l: Dictionary in lanes:
		if not (l.around as Rect2).intersects(box):
			continue
		for i in l.pts.size() - 1:
			var many_i := maxi(1, ceili(l.pts[i].distance_to(l.pts[i + 1]) / 3.0))
			for j in many_i + 1:
				var p: Vector2 = l.pts[i].lerp(l.pts[i + 1], float(j) / many_i)
				if not box.has_point(p):
					continue
				for e in last:
					var c := Geometry2D.get_closest_point_to_segment(p, pts[e], pts[e + 1])
					var off: float = c.distance_to(p) - l.half
					if l.bridge and off < 2.0:       # (The ground beside one doesn't stay with its slabs.)
						keep_off.call(along[e] + pts[e].distance_to(c) - 3.0, along[e] + pts[e].distance_to(c) + 3.0)
					if off > reach or normals[e].dot(p - c) < c.distance_to(p) * 0.5:
						continue
					var s := along[e] + pts[e].distance_to(c)
					for k in range(maxi(floori((s - 2.0 - l.half) / STEP), 0), mini(ceili((s + 2.0 + l.half) / STEP), many)):
						if room[k] != 0.0:
							room[k] = maxf(off if room[k] < 0.0 else minf(room[k], off), 0.0)
	keep_off.call(-2.0, 2.0)
	keep_off.call(total - 2.0, total + 2.0)
	var out := []
	var k := 0
	while k < many:
		if room[k] == 0.0:
			k += 1
			continue
		var to := k
		while to < many and room[to] != 0.0:
			to += 1
		_fill(out, room, k, to)
		k = to
	var kept := []
	for b: Dictionary in out:
		if _walk_left(b, run, occ, taken, kept):
			kept.append(b)
	return kept


## Makes a bay less deep where a building stands closer than it looked. Is it still deep enough, and clear of the
## other bays?
static func _walk_left(b: Dictionary, run: Dictionary, occ: Dictionary, taken: Array, kept: Array) -> bool:
	var line := PackedVector2Array()
	var ring := PackedVector2Array()
	for k in 9:
		var at := StreetEdges._along(lerpf(b.from + b.taper, b.to - b.taper, k / 8.0), run)
		line.append(at[0] + at[1] * b.deep)
		ring.append(at[0])
	for k in range(8, -1, -1):
		ring.append(line[k])
	b["ring"] = ring
	b["box"] = StreetEdges._box(ring)
	for other: Dictionary in taken + kept.filter(func(o): return b.from - o.to > 12.0):
		if (other.box as Rect2).grow(WALK).intersects(b.box):
			for wide in Geometry2D.offset_polygon(other.ring, KEEP, Geometry2D.JOIN_MITER):
				if not Geometry2D.intersect_polygons(wide, ring).is_empty():
					return false
	var least := INF
	for house in StreetEdges._houses(occ, StreetEdges._box(line).grow(KEEP)):
		for i in house.size():
			for q in line.size() - 1:
				var hit := Geometry2D.get_closest_points_between_segments(line[q], line[q + 1], house[i], house[(i + 1) % house.size()])
				least = minf(least, hit[0].distance_to(hit[1]))
	if least < KEEP - 0.3:
		b.deep -= KEEP - 0.3 - least
	for end: Array in [[b.from, b.from + b.taper], [b.to, b.to - b.taper]]:
		var at := StreetEdges._along(end[0], run)
		var to := StreetEdges._along(end[1], run)
		var back: Vector2 = to[0] + to[1] * b.deep
		for house in StreetEdges._houses(occ, StreetEdges._box(PackedVector2Array([at[0], back])).grow(KEEP)):
			for i in house.size():
				var hit := Geometry2D.get_closest_points_between_segments(at[0], back, house[i], house[(i + 1) % house.size()])
				if hit[0].distance_to(hit[1]) < KEEP - 0.35:
					return false
	return b.deep >= (ANGLED if b.slant else PARALLEL) - 0.001


## Finds bays between two places where none may be.
static func _fill(out: Array, room: PackedFloat32Array, from: int, to: int) -> void:
	# Gaps between buildings count as what is beside them, wide ones end the row.
	var use := room.slice(from, to)
	var k := 0
	while k < use.size():
		if use[k] > 0.0:
			k += 1
			continue
		var e := k
		while e < use.size() and use[e] < 0.0:
			e += 1
		var inside := k > 0 and e < use.size() and (e - k) * STEP <= GAP
		var z := minf(use[k - 1], use[e]) if inside else 0.0
		for i in range(k, e):
			use[i] = z
		k = e
	# Slanted ones where there is room for four or more, along the curb in the rest.
	var taken := PackedByteArray()
	taken.resize(use.size())
	for slant: bool in [true, false]:
		var need := (ANGLED if slant else PARALLEL) + KEEP
		var least := 4.0 * _pitch(true) + 5.0 if slant else 2.0 * ALONG + 2.4
		k = 0
		while k < use.size():
			if taken[k] or use[k] < need:
				k += 1
				continue
			var e := k
			var room_here := INF
			while e < use.size() and not taken[e] and use[e] >= need:
				room_here = minf(room_here, use[e])
				e += 1
			if (e - k) * STEP >= least:
				var deep := clampf(room_here - WALK, ANGLED, ANGLED + AISLE) if slant else PARALLEL
				out.append({"from": (from + k) * STEP, "to": (from + e) * STEP, "deep": deep, "slant": slant, "taper": 1.2 if not slant else deep * 0.45})
				for i in range(maxi(k - 1, 0), mini(e + 1, use.size())):
					taken[i] = 1
			k = e


## How much of the curb a spot takes.
static func _pitch(slant: bool) -> float:
	return WIDE / sin(TURN) if slant else ALONG


## How far the curb steps back at `s` meters along it.
static func shift_at(bays: Array, s: float) -> float:
	for b: Dictionary in bays:
		if s > b.from and s < b.to:
			return b.deep * minf(1.0, minf(s - b.from, b.to - s) / b.taper)
	return 0.0


## Lays out the spots of a run's bays. Adds to edges.parking {"at": middle, "yaw": where a parked car's nose
## points, "long", "wide"}, to run.lines the painted lines [[from, to], ...], and to edges.bays the ground they take:
## {"ring", "box", "lift", "of": the stations of its curb}. `place`: meters along the curb -> [place on the old curb, into the block].
static func lay_out(edges: Dictionary, run: Dictionary, place: Callable) -> void:
	run["lines"] = []
	var shapes: Array[PackedVector2Array] = []
	for b: Dictionary in run.bays:
		var ring := PackedVector2Array()
		var back := PackedVector2Array()
		var many := maxi(2, ceili((b.to - b.from) / 4.0))
		var stops := PackedFloat32Array([b.from, b.from + b.taper, b.to - b.taper, b.to])
		for k in range(1, many):
			stops.append(lerpf(b.from + b.taper, b.to - b.taper, float(k) / many))
		stops.sort()
		for s in stops:
			var at: Array = place.call(s)
			ring.append(at[0] - at[1] * 0.2)
			back.append(at[0] + at[1] * (shift_at(run.bays, s) + 0.02))
		back.reverse()
		ring.append_array(back)
		var middle: Array = place.call((b.from + b.to) * 0.5)
		edges.bays.append({"ring": ring, "box": StreetEdges._box(ring), "lift": middle[2], "of": run.at})
		var pitch := _pitch(b.slant)
		var length: float = b.to - b.from - 2.0 * b.taper
		# (A slanted row leans over its end, where the bay is still getting deeper.)
		var go: float = middle[3]
		var lean := maxf(LONG * (cos(TURN) - b.taper * sin(TURN) / b.deep), 0.0) + StreetEdges.GUTTER if b.slant else 0.0
		# On the inside of a bend they are closer together at the back.
		var tight := 1.0
		for k in 8:
			var s := lerpf(b.from + b.taper, b.to - b.taper - pitch, k / 7.0)
			var one: Array = place.call(s)
			var two: Array = place.call(s + pitch)
			tight = minf(tight, (one[0] + one[1] * b.deep).distance_to(two[0] + two[1] * b.deep) / pitch)
		pitch /= maxf(tight, 0.5)
		var cnt := maxi(1, int((length - lean) / pitch))
		var start: float = b.from + b.taper + (length - lean - cnt * pitch) * 0.5 + (lean if go > 0.0 else 0.0)
		var had := false                 # is there a spot before this line
		for k in cnt + 1:
			var at: Array = place.call(start + k * pitch)
			var n: Vector2 = at[1]
			var out: Vector2 = -n
			if b.slant:
				out = -(n * sin(TURN) + n.orthogonal() * go * cos(TURN))
			var foot: Vector2 = at[0] + n * b.deep + out * (StreetEdges.GUTTER / absf(out.dot(n)))
			var line := [foot, foot + out * ((LONG if b.slant else PARALLEL) - StreetEdges.GUTTER)]
			if k == cnt:
				if had:
					run.lines.append(line)
				continue
			at = place.call(start + (k + 0.5) * pitch)
			n = at[1]
			var way: Vector2 = n.orthogonal() * go
			var spot: Vector2 = at[0] + n * (b.deep - PARALLEL * 0.5 + 0.1)
			if b.slant:
				way = n * sin(TURN) + n.orthogonal() * go * cos(TURN)
				spot = at[0] + n * b.deep - way * (WIDE * 0.5 / tan(TURN) + LONG * 0.5)
			var made := {"at": spot, "yaw": atan2(-way.x, -way.y), "long": LONG if b.slant else ALONG, "wide": WIDE if b.slant else PARALLEL - 0.2}
			# (Where the curb bends, a straight one may not fit.)
			var fits := true
			var shape := corners(made)
			for c in shape:
				fits = fits and Geometry2D.is_point_in_polygon(c, ring)
			for other in shapes:
				fits = fits and Geometry2D.intersect_polygons(other, shape).is_empty()
			if had or fits:
				run.lines.append(line)
			had = fits
			if fits:
				edges.parking.append(made)
				shapes.append(shape)


## The pavement along the other curbs of a block ends where the parking spots of this one are.
static func clear(edges: Dictionary) -> void:
	for b: Dictionary in edges.bays:
		for run: Dictionary in edges.runs:
			var st: Dictionary = run.at
			if is_same(st, b.of) or not (b.box as Rect2).grow(StreetEdges.PLAZA).intersects(run.box):
				continue
			for k in st.p.size():
				var p: Vector2 = st.p[k]
				var deep: float = st.deep[k] + (0.0 if st.tight[k] else StreetEdges.BACK)
				if not (b.box as Rect2).grow(deep).has_point(p):
					continue
				for part in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([p, p + st.n[k] * deep]), b.ring):
					st.deep[k] = clampf(p.distance_to(part[0]) - 0.05, 0.3, st.deep[k])
					for near: int in [k - 1, k, k + 1]:
						st.tight[clampi(near, 0, st.p.size() - 1)] = 1


## The corners of a spot, a little inside its lines.
static func corners(spot: Dictionary) -> PackedVector2Array:
	var way: Vector2 = Vector2(-sin(spot.yaw), -cos(spot.yaw)) * (spot.long * 0.5 - 0.1)
	var side: Vector2 = way.normalized().orthogonal() * (spot.wide * 0.5 - 0.1)
	return PackedVector2Array([spot.at + way + side, spot.at - way + side, spot.at - way - side, spot.at + way - side])


## The bay that p is in, as its lift, or -1.
static func lift_at(edges: Dictionary, p: Vector2) -> float:
	for b: Dictionary in edges.get("bays", []):
		if (b.box as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, b.ring):
			return b.lift
	return -1.0
