class_name BridgeEnds
extends RefCounted
## Bridges and the ground they start from, made to fit when a tile is built. The ground of the map dips at river
## banks and in cuttings, some decks start down in that dip, and the grid of the ground (one post every 8 m) is
## too coarse to end exactly at a deck. So:
##   * a deck starts as high as the road comes in, and the road runs onto it in one smooth curve,
##   * the ground under the last meters of the road is raised (or lowered) to that curve,
##   * the deck goes on a few meters over the ground ("s0", "s1": slabs), where the grid can't follow,
##   * sidewalks that the map has as bridges of their own beside a road bridge become part of its deck ("el", "er"),
##   * where a path comes down from a foot bridge above the ground, the bridge goes on until it meets it.
## prepare() changes the tile's roads and heights before anything is built. Both tiles at an edge come to the same
## heights. Safe on worker threads.

const NEAR := 18.0               ## from here back the road is not in the dip any more
const FAR := 45.0
const ALONG := 80.0              ## a deck is raised over at most this length
const CURVE := 20.0              ## length of the curve onto a deck that was raised,
const EASY := 12.0               ## and onto others
const SLAB := 11.0               ## a deck goes on over the ground this far (a cell of the grid, slantwise)
const STEP := 2.8
const SIDE := 8.0                ## raised ground falls to the old one over this distance beside the road
const RISE := 4.0
const REACH := 9.5               ## a foot bridge up to this far from the edge of a road bridge is its sidewalk
const FOOT := ["footway", "sidewalk", "crosswalk", "path", "cycleway", "steps", "bridleway", "pedestrian"]
const TILE := 1000.0

enum { ROAD, WALKS, RAIL }


static func prepare(t: Dictionary) -> void:
	if t.get("open_water", false) or t.has("bridge_ends"):
		return
	t["bridge_ends"] = true
	var ways := _ways(t)
	if ways.is_empty():
		return
	var at := {}                     # place -> [way, point, ...]
	for w in ways.size():
		var pts: PackedVector2Array = ways[w].pts
		for q in pts.size():
			var key := _key(pts[q])
			if not at.has(key):
				at[key] = PackedInt32Array()
			at[key].append_array([w, q])
	_join_walks(ways)
	var joints := _joints(ways, at)
	var up := {}                     # place -> how much higher the deck gets there
	for j: Dictionary in joints:
		_aim(j)
		if j.up > 0.0:
			var deck: Dictionary = j.deck
			var long: float = deck.s[deck.s.size() - 1] if deck.met else ALONG
			for q in deck.s.size():
				var key := _key(deck.pts[q])
				up[key] = float(up.get(key, 0.0)) + float(j.up) * maxf(1.0 - deck.s[q] / maxf(long, 1.0), 0.0)
	for w: Dictionary in ways:
		if w.br and not up.is_empty():
			for q in w.pts.size():
				w.z[q] += float(up.get(_key(w.pts[q]), 0.0))
	for j: Dictionary in joints:
		_curve(j, up)
	_shape(t, ways, joints)
	_slabs(t, joints)
	_write(t, ways, joints)
	_down_to_ground(t)


static func _key(p: Vector2) -> Vector2i:
	return Vector2i((p * 5.0 + Vector2(0.025, 0.025)).floor())      # (places in the data are multiples of 0.01)


## The roads, paths and railways in and around the tile, [] if none of them is a bridge.
static func _ways(t: Dictionary) -> Array:
	var out := []
	var any := false
	for own in [true, false]:
		for rd: Dictionary in t.vec.get("roads", []) if own else t.get("around", {}).get("roads", []):
			var cls: String = rd.c
			if cls.begins_with("water_") or not own and not rd.has("z"):
				continue
			var pts := PackedVector2Array()
			var z := PackedFloat32Array()
			if own:
				var p: Array = rd.p
				for q in range(0, p.size() - 2, 3):
					pts.append(Vector2(p[q], p[q + 1]))
					z.append(p[q + 2])
			else:
				pts = rd.pts
				z = (rd.z as PackedFloat32Array).duplicate()
			if pts.size() < 2:
				continue
			var br := rd.has("br") and not String(rd.get("n", "")).contains("Skywalk")
			if rd.has("br") and not br:
				continue
			any = any or br
			var kind := RAIL if cls == "rail" else (WALKS if cls in FOOT else ROAD)
			out.append({"c": cls, "half": float(rd.w) * 0.5, "br": br, "kind": kind, "pts": pts, "z": z, "rd": rd if own else {}, "src": rd, "lm": rd.has("lm"), "sw": rd.has("sw"), "box": StreetEdges._box(pts).grow(0.5)})
	return out if any else []


# ------------------------------------------------------------------ sidewalks beside a bridge

## Foot bridges right beside a road bridge belong to its deck: how far that reaches to each side of the middle
## is put into "el" and "er", per point.
static func _join_walks(ways: Array) -> void:
	var roads := ways.filter(func(w): return w.br and w.kind == ROAD)
	for b: Dictionary in roads:
		var own := MapTileBuilder.SIDEWALK_W if b.sw else 0.45
		b["el"] = PackedFloat32Array()
		b["er"] = PackedFloat32Array()
		b.el.resize(b.pts.size())
		b.er.resize(b.pts.size())
		b.el.fill(b.half + own)
		b.er.fill(b.half + own)
		b["wide_box"] = StreetEdges._box(b.pts).grow(b.half + REACH + 3.0)
	for f: Dictionary in ways:
		if not f.br or f.kind != WALKS or f.c == "steps" or f.half > 3.0 or f.pts[0].distance_to(f.pts[-1]) < 8.0:
			continue
		var box: Rect2 = f.box
		var best := {}
		var most: float = f.pts.size() * 0.7
		for b: Dictionary in roads:
			if b.lm or not (b.wide_box as Rect2).intersects(box):
				continue
			var beside := 0
			for q in f.pts.size():
				if beside + f.pts.size() - q <= most:
					break
				var near := _nearest(b.pts, f.pts[q])
				var z: float = lerpf(b.z[near.q], b.z[near.q + 1], near.f)
				if near.d > b.half - 0.5 and near.d < b.half + REACH and absf(z - float(f.z[q])) < 3.0:
					beside += 1
			if beside > most:
				most = beside
				best = b
		if best.is_empty():
			continue
		f["part_of"] = best
		var last: int = best.pts.size() - 1
		for q in best.pts.size():
			var way: Vector2 = (best.pts[mini(q + 1, last)] - best.pts[maxi(q - 1, 0)]).normalized()
			var near := _nearest(f.pts, best.pts[q])
			var off: Vector2 = near.p - best.pts[q]
			var right := Vector2(-way.y, way.x).dot(off)
			if absf(way.dot(off)) < 14.0 and absf(right) > best.half - 0.5 and absf(right) < best.half + REACH:
				var side: PackedFloat32Array = best.er if right > 0.0 else best.el
				side[q] = maxf(side[q], absf(right) + f.half + 0.3)


## The nearest place on a line: {"d": distance, "q": piece, "f": how far along it, "p", "s": meters from its start}.
static func _nearest(pts: PackedVector2Array, p: Vector2) -> Dictionary:
	var out := {"d": INF, "q": 0, "f": 0.0, "p": pts[0], "s": 0.0}
	var s := 0.0
	for q in pts.size() - 1:
		var ab := pts[q + 1] - pts[q]
		var long := ab.length()
		var f := clampf((p - pts[q]).dot(ab) / maxf(long * long, 1e-6), 0.0, 1.0)
		var c := pts[q] + ab * f
		var d := p.distance_to(c)
		if d < out.d:
			out = {"d": d, "q": q, "f": f, "p": c, "s": s + long * f}
		s += long
	return out


# ------------------------------------------------------------------ where a deck meets the ground

## [{"at", "half", "kind", "deck", "road": what comes in on both sides (see _walk), "way", "end": the deck's}, ...]
static func _joints(ways: Array, at: Dictionary) -> Array:
	var found := {}
	var here := Rect2(0, 0, TILE, TILE).grow(FAR + 25.0)          # as far as a joint reaches
	for k in ways.size():
		var w: Dictionary = ways[k]
		if not w.br or w.kind == WALKS:
			continue
		var last: int = w.pts.size() - 1
		for end in 2:
			var q := 0 if end == 0 else last
			var key := _key(w.pts[q])
			var deck := _walk(ways, at, k, q, 1 if end == 0 else -1, ALONG)
			if deck.pts.size() < 2:
				continue
			var into := _way_out(deck.pts)
			# (Decks of two streets can start at one place.)
			var known: Array = found.get(key, [])
			var same := known.filter(func(o): return into.dot(o.into) > 0.95)
			if not same.is_empty() and same[0].count >= w.pts.size():
				continue
			# The road that goes straight on.
			var best := 0.6
			var next := []
			var corner := 0.0         # half the width of another street that comes in right here
			var list: PackedInt32Array = at[key]
			for e in range(0, list.size(), 2):
				var o: Dictionary = ways[list[e]]
				if o.kind == ROAD and w.kind == ROAD and list[e] != k:
					var i := list[e + 1]
					var along: Vector2 = (o.pts[mini(i + 1, o.pts.size() - 1)] - o.pts[maxi(i - 1, 0)]).normalized()
					if absf(along.cross(into)) > 0.6:
						corner = maxf(corner, o.half)
				if o.br or o.kind != w.kind:
					continue
				for step: int in [1, -1]:
					var i := list[e + 1]
					while i + step >= 0 and i + step < o.pts.size() and o.pts[i].distance_to(w.pts[q]) < 1.5:
						i += step
					var way: Vector2 = o.pts[i] - w.pts[q]
					if way.length() > 0.3 and -way.normalized().dot(into) > best:
						best = -way.normalized().dot(into)
						next = [list[e], list[e + 1], step]
			if next.is_empty() or not here.has_point(w.pts[q]):
				continue
			var road := _walk(ways, at, next[0], next[1], next[2], FAR + 1.0)
			if road.pts.size() < 2 or road.s[-1] < 2.0:
				continue
			if not same.is_empty():
				known.erase(same[0])
			known.append({"at": w.pts[q], "half": w.half, "kind": w.kind, "deck": deck, "road": road, "into": into, "way": w, "end": end, "corner": corner, "count": w.pts.size(), "lm": w.lm,
				"el": w.el[q] if w.has("el") else w.half + 0.45, "er": w.er[q] if w.has("er") else w.half + 0.45})
			found[key] = known
	var out := []
	for some: Array in found.values():
		out.append_array(some)
	return out


## Along a way and what goes on from it, up to `far` meters: {"pts", "z", "s": meters, "met": does it end where a
## bridge (or the ground) starts, "cross": meters to the first street that joins, "ways": seen}.
static func _walk(ways: Array, at: Dictionary, k: int, q: int, step: int, far: float) -> Dictionary:
	var w: Dictionary = ways[k]
	var pts := PackedVector2Array([w.pts[q]])
	var z := PackedFloat32Array([w.z[q]])
	var s := PackedFloat32Array([0.0])
	var seen := {k: true}
	var met := false
	var cross := INF
	while s[-1] < far:
		var n := q + step
		if n < 0 or n >= w.pts.size():
			if pts.size() < 2:
				break
			var way := (pts[-1] - pts[maxi(pts.size() - 3, 0)]).normalized()
			var best := 0.6
			var next := []
			var list: PackedInt32Array = at.get(_key(pts[-1]), PackedInt32Array())
			for e in range(0, list.size(), 2):
				var o: Dictionary = ways[list[e]]
				if o.kind != w.kind or seen.has(list[e]):
					continue
				if o.br != w.br:
					met = true
					continue
				for go: int in [1, -1]:
					var i := list[e + 1] + go
					if i < 0 or i >= o.pts.size():
						continue
					var dot := way.dot((o.pts[i] - o.pts[list[e + 1]]).normalized())
					if dot > best:
						best = dot
						next = [list[e], list[e + 1], go]
			if next.is_empty() or met and w.br:
				break
			met = false
			k = next[0]
			q = next[1]
			step = next[2]
			w = ways[k]
			seen[k] = true
			continue
		var long: float = pts[-1].distance_to(w.pts[n])
		q = n
		if long < 0.02:
			z[-1] = w.z[n]
			continue
		s.append(s[-1] + long)
		pts.append(w.pts[n])
		z.append(w.z[n])
	if not ways[seen.keys()[0]].br:
		cross = _crossing(ways, seen, pts, z, s)
	return {"pts": pts, "z": z, "s": s, "met": met, "cross": cross, "ways": seen}


## Meters along a line on the ground to the edge of the first street or railway that crosses or joins it there.
static func _crossing(ways: Array, seen: Dictionary, pts: PackedVector2Array, z: PackedFloat32Array, s: PackedFloat32Array) -> float:
	var out := INF
	var box := StreetEdges._box(pts)
	for k in ways.size():
		var o: Dictionary = ways[k]
		if o.br or o.kind == WALKS or seen.has(k) or not (o.box as Rect2).intersects(box, true):
			continue
		for i in o.pts.size() - 1:
			if not Rect2(o.pts[i], Vector2.ZERO).expand(o.pts[i + 1]).grow(0.5).intersects(box):
				continue
			for q in pts.size() - 1:
				var ab: Vector2 = pts[q + 1] - pts[q]
				var cd: Vector2 = o.pts[i + 1] - o.pts[i]
				if absf(ab.normalized().cross(cd.normalized())) < 0.4:
					continue
				var hit := Geometry2D.get_closest_points_between_segments(pts[q], pts[q + 1], o.pts[i], o.pts[i + 1])
				if hit[0].distance_to(hit[1]) < 0.3:
					var at := s[q] + pts[q].distance_to(hit[0])
					if at > 0.5 and absf(z[q] - float(o.z[i])) < 2.0:          # (not one that it goes over)
						out = minf(out, at - o.half)
					break
	return out


static func _way_out(pts: PackedVector2Array) -> Vector2:
	for p in pts:
		if p.distance_to(pts[0]) > 1.5:
			return (p - pts[0]).normalized()
	return (pts[-1] - pts[0]).normalized()


static func _height(line: Dictionary, s: float) -> float:
	var at: PackedFloat32Array = line.s
	var q := clampi(at.bsearch(s) - 1, 0, at.size() - 2)
	return lerpf(line.z[q], line.z[q + 1], clampf((s - at[q]) / maxf(at[q + 1] - at[q], 1e-4), 0.0, 1.0))


static func _place(line: Dictionary, s: float) -> Vector2:
	var at: PackedFloat32Array = line.s
	var q := clampi(at.bsearch(s) - 1, 0, at.size() - 2)
	return (line.pts[q] as Vector2).lerp(line.pts[q + 1], clampf((s - at[q]) / maxf(at[q + 1] - at[q], 1e-4), 0.0, 1.0))


## How high the deck has to start: where the road would be without the dip.
static func _aim(j: Dictionary) -> void:
	var road: Dictionary = j.road
	var room: float = road.s[-1]
	var z0: float = j.deck.z[0]
	j["up"] = 0.0
	if j.lm or room < 10.0:
		return
	var near := NEAR if room >= NEAR + 8.0 else room * 0.6
	var far := minf(FAR, room)
	var za := _height(road, near)
	var slope := (_height(road, far) - za) / (far - near)
	var up := minf(minf(za - slope * near, za), z0 + RISE) - z0
	if up > 0.04:
		j.up = up


## The road's height from the joint back: "long", "z0" to "z1" and the slopes there.
static func _curve(j: Dictionary, up: Dictionary) -> void:
	var road: Dictionary = j.road
	var room: float = road.s[-1]
	var deck: Dictionary = j.deck
	for q in deck.z.size():
		deck.z[q] += float(up.get(_key(deck.pts[q]), 0.0))
	j["long"] = minf(CURVE if j.up > 0.1 else EASY, room)
	j["z0"] = deck.z[0]
	j["z1"] = _height(road, j.long) - 0.05            # (the map's ground is that much under its roads)
	var d := minf(6.0, deck.s[-1])
	j["m0"] = clampf((deck.z[0] - _height(deck, d)) / d, -0.08, 0.08)
	j["m1"] = clampf((_height(road, minf(j.long + 6.0, room)) - _height(road, j.long)) / 6.0, -0.08, 0.08) if room > j.long + 1.0 else 0.0


## ... at `s` meters from it.
static func _on_curve(j: Dictionary, s: float) -> float:
	var l: float = j.long
	var f := clampf(s / l, 0.0, 1.0)
	var f2 := f * f
	var f3 := f2 * f
	return (2.0 * f3 - 3.0 * f2 + 1.0) * j.z0 + (f3 - 2.0 * f2 + f) * l * j.m0 + (3.0 * f2 - 2.0 * f3) * j.z1 + (f3 - f2) * l * j.m1


# ------------------------------------------------------------------ the ground

static func _shape(t: Dictionary, ways: Array, joints: Array) -> void:
	var side: float = t.s
	var w := int(t.n) + 1
	var h: PackedFloat32Array = t.h
	var sum := {}
	var most := {}
	for j: Dictionary in joints:
		var line := PackedVector2Array()
		var road: Dictionary = j.road
		var far: float = maxf(j.long, minf(road.s[-1], FAR))
		for q in road.s.size():
			if road.s[q] < far:
				line.append(road.pts[q])
		line.append(_place(road, far))
		var full := maxf(j.el, j.er) + 1.5 + side * 0.8
		var box := StreetEdges._box(line).grow(full + SIDE)
		var c0 := maxi(0, ceili(box.position.x / side))
		var c1 := mini(w - 1, floori(box.end.x / side))
		var r0 := maxi(0, ceili(box.position.y / side))
		var r1 := mini(w - 1, floori(box.end.y / side))
		if c0 > c1 or r0 > r1:
			continue
		var others := []
		for k in ways.size():
			var o: Dictionary = ways[k]
			if o.kind != WALKS and not road.ways.has(k) and not j.deck.ways.has(k) and (o.box as Rect2).grow(o.half + 3.0).intersects(box):
				others.append(o)
		for r in range(r0, r1 + 1):
			for c in range(c0, c1 + 1):
				var p := Vector2(c, r) * side
				var near := _nearest(line, p)
				if near.s < 0.01 and (p - j.at).dot(j.into) > 0.05:
					# Where a street crosses right behind the bridge there is no room for a slab: the bank comes up to
					# the deck from below.
					var under := _nearest(j.deck.pts, p) if road.cross < side else {}
					if not under.is_empty() and under.s < side + 1.0 and under.d < maxf(j.el, j.er) + side * 0.5:
						var top := _height(j.deck, under.s) - 0.06
						if h[r * w + c] > top - 2.5 and h[r * w + c] < top and not _wet(t, p):
							var one: Vector2 = sum.get(r * w + c, Vector2.ZERO)
							sum[r * w + c] = one + Vector2(top, 1.0)
							most[r * w + c] = 1.0
					continue
				if near.s > far - 0.01:
					continue
				var way: Vector2 = line[near.q + 1] - line[near.q]
				var right: bool = (way.cross(p - near.p) > 0.0) == (int(j.end) == 1)          # as seen along the bridge
				var wide: float = (j.er if right else j.el) + 1.5 + side * 0.8
				# Behind the curve comes the road, where it lies higher than the ground of the map (railways on their
				# banks), and slowly the old ground.
				var weight := (1.0 - smoothstep(wide, wide + SIDE, near.d)) * (1.0 - smoothstep(j.long, maxf(far, j.long + 0.1), near.s))
				if weight <= 0.001:
					continue
				var z := _line_z(j, near.s)
				if near.d > j.half + 3.0 and _wet(t, p):
					continue
				# A road below or above that has nothing to do with this one keeps the ground that is nearer to it.
				var free := true
				for o: Dictionary in others:
					if not (o.box as Rect2).grow(o.half + 4.0).has_point(p):
						continue
					var on := _nearest(o.pts, p)
					if near.d < j.half and on.d > o.half + 1.5 or on.d - o.half > near.d - j.half and (o.br or near.d < j.half + 3.0 or on.d > o.half + 4.0):
						continue
					var over: float = z - lerpf(o.z[on.q], o.z[on.q + 1], on.f)
					if over > (0.3 if o.br else 0.7) or over < -0.7 and near.d > j.half:
						free = false
						break
				if not free:
					continue
				var i := r * w + c
				var had: Vector2 = sum.get(i, Vector2.ZERO)
				# (Between two roads side by side at different heights a post belongs to the nearer one.)
				sum[i] = had + Vector2(z, 1.0) * weight * weight / (0.05 + pow(maxf(near.d - j.half, 0.0) / side, 4.0))
				most[i] = maxf(most.get(i, 0.0), weight)
	for i: int in sum:
		h[i] = lerpf(h[i], sum[i].x / sum[i].y, most[i])
	t.h = h


static func _wet(t: Dictionary, p: Vector2) -> bool:
	var cell := mini(int(p.y / TILE * t.m), t.m - 1) * int(t.m) + mini(int(p.x / TILE * t.m), t.m - 1)
	return (t.lc[cell] & 127) == GroundPaint.WATER


## The deck over the first meters of ground: [x, y, z, ...] from the joint outwards. It goes on where the ground
## can't come up to the road, because another road lies lower right beside it: then it stands on a wall there.
## What reaches into the next tile is built by that one.
static func _slabs(t: Dictionary, joints: Array) -> void:
	var here := Rect2(0, 0, TILE, TILE)
	for j: Dictionary in joints:
		var most: float = minf(j.road.s[-1], float(j.road.cross) - 1.0)
		var long := minf(SLAB, most)
		var corner: bool = j.corner > 0.0 or long < STEP
		if long < STEP:
			# Onto the crossing street, as far as the dip goes.
			most = minf(j.road.s[-1], SLAB)
			long = minf(STEP, most)
		var n := ceili(long / STEP)
		var at := PackedFloat32Array()
		for k in n + 1:
			at.append(long * k / n)
		while at[-1] + STEP < most and here.has_point(_place(j.road, at[-1])) and not _fits(t, j, at[-1]):
			at.append(at[-1] + STEP)
		var line := []
		var whole := true             # nothing of it is left out at the joint
		for k in range(1, at.size()):
			if not here.has_point(_place(j.road, (at[k - 1] + at[k]) * 0.5)):
				whole = whole and not line.is_empty()
				if line.is_empty():
					continue
				break
			for i: int in [k - 1, k] if line.is_empty() else [k]:
				var p := _place(j.road, at[i])
				line.append_array([p.x, p.y, _line_z(j, at[i]) + lerpf(0.022, 0.012, float(i) / at.size())])
		if line.is_empty():
			continue
		# No wider than there is room beside buildings.
		var room := INF
		var a0 := Vector2(line[0], line[1])
		var a1 := Vector2(line[-3], line[-2])
		var box := StreetEdges._box(PackedVector2Array([a0, a1])).grow(maxf(j.el, j.er) + 61.0)
		for b: Dictionary in t.vec.get("buildings", []):
			var o: Array = b.o
			if o.size() < 6 or not box.has_point(Vector2(o[0], o[1])):
				continue
			for q in range(0, o.size(), 2):
				var a := Vector2(o[q], o[q + 1])
				var c := Vector2(o[(q + 2) % o.size()], o[(q + 3) % o.size()])
				var hit := Geometry2D.get_closest_points_between_segments(a0, a1, a, c)
				room = minf(room, hit[0].distance_to(hit[1]))
		j["room"] = maxf(room - 0.3, j.half + 0.45) if not corner else j.half + 0.45
		if whole and not j.way.rd.is_empty():
			j["slab"] = line.slice(3)
		else:
			j["alone"] = line


## Height of the road's surface on the ground at `s` meters from the joint.
static func _line_z(j: Dictionary, s: float) -> float:
	return (_on_curve(j, s) if s < j.long else _height(j.road, s) - 0.05) - 0.01


static func _fits(t: Dictionary, j: Dictionary, s: float) -> bool:
	var p := _place(j.road, s)
	var way := (_place(j.road, s + 0.5) - _place(j.road, s - 0.5)).normalized()
	var z := _line_z(j, s)
	for off: float in [-j.half - 0.2, 0.0, j.half + 0.2]:
		var c := p + Vector2(-way.y, way.x) * off
		if absf(MapTileBuilder.height_at(t, c.x, c.y) - z) > 0.06:
			return false
	return true


# ------------------------------------------------------------------ and back into the tile

static func _write(t: Dictionary, ways: Array, joints: Array) -> void:
	for j: Dictionary in joints:
		if j.has("slab"):
			j.way.rd["s%d" % j.end] = j.slab
			j.way.rd["m%d" % j.end] = j.room
		elif j.has("alone"):
			var w: Dictionary = j.way
			var cnt: int = j.alone.size() / 3
			# (Its line runs away from the bridge, and left and right are those of the bridge.)
			var l := PackedFloat32Array()
			var r := PackedFloat32Array()
			l.resize(cnt)
			r.resize(cnt)
			l.fill(minf(j.er if j.end == 0 else j.el, j.room))
			r.fill(minf(j.el if j.end == 0 else j.er, j.room))
			var piece := {"c": w.c, "w": w.half * 2.0, "br": 1, "slab": 1, "a": 0.0, "p": j.alone, "el": l, "er": r}
			if maxf(l[0], r[0]) > w.half + MapTileBuilder.SIDEWALK_W - 0.1:
				piece["sw"] = 1
			for key: String in ["ow", "ln"]:
				if w.src.has(key):
					piece[key] = w.src[key]
			t.vec.roads.append(piece)
	var gone := {}
	var more := []
	for w: Dictionary in ways:
		var rd: Dictionary = w.rd
		if rd.is_empty() or not w.br:
			continue
		if w.has("part_of"):
			gone[rd] = true
			more.append_array(_rest(w))
			continue
		for q in w.z.size():
			rd.p[q * 3 + 2] = w.z[q]
		if w.has("el"):
			rd["el"] = w.el
			rd["er"] = w.er
			if maxf(Array(w.el).max(), Array(w.er).max()) > w.half + MapTileBuilder.SIDEWALK_W:
				_rails(w, ways)
				rd["sw"] = 1
	# No sidewalk and no railing where another street starts at the same place.
	for j: Dictionary in joints:
		var rd: Dictionary = j.way.rd
		if j.corner == 0.0 or not rd.has("el"):
			continue
		var cnt: int = rd.el.size()
		for side in 2:
			var mask := String(rd.get("rl" if side == 0 else "rr", "1".repeat(cnt)))
			for q in cnt:
				if j.way.pts[q].distance_to(j.at) < j.corner + 1.5:
					rd["el" if side == 0 else "er"][q] = j.half + 0.45
					if q < mask.length():
						mask[q] = "0"
			rd["rl" if side == 0 else "rr"] = mask
	# The ground roads, for signs and whatever else goes by them.
	for j: Dictionary in joints:
		for w: Dictionary in j.road.ways.keys().map(func(k): return ways[k]):
			if w.rd.is_empty():
				continue
			for q in w.pts.size():
				var near := _nearest(j.road.pts, w.pts[q])
				if near.d < 0.05 and near.s < j.long:
					w.rd.p[q * 3 + 2] = _on_curve(j, near.s)
	if not gone.is_empty():
		t.vec.roads = t.vec.roads.filter(func(r): return not gone.has(r)) + more


## What a foot bridge that became part of a road bridge has beyond its ends: paths on the ground.
static func _rest(f: Dictionary) -> Array:
	var b: Dictionary = f.part_of
	var out := []
	var last: int = f.pts.size() - 1
	for end in 2:
		var line := []
		var q := 0 if end == 0 else last
		while q >= 0 and q <= last:
			line.append_array([f.pts[q].x, f.pts[q].y, f.z[q]])
			var near := _nearest(b.pts, f.pts[q])
			var way: Vector2 = b.pts[near.q + 1] - b.pts[near.q]
			if absf(way.normalized().dot(f.pts[q] - near.p)) < 0.5:
				break
			q += 1 if end == 0 else -1
		if line.size() >= 6 and line.size() / 3 <= last:
			out.append({"c": f.c, "w": f.half * 2.0, "p": line})
	return out


## The railings of a deck that got wider: open where stairs or another deck come in.
static func _rails(w: Dictionary, ways: Array) -> void:
	var near := ways.filter(func(o): return o.br and o != w and not o.has("part_of") and (o.box as Rect2).grow(o.half + 1.0).intersects(w.wide_box))
	var last: int = w.pts.size() - 1
	for side in 2:
		var wide: PackedFloat32Array = w.el if side == 0 else w.er
		if Array(wide).max() <= w.half + MapTileBuilder.SIDEWALK_W:
			continue
		var mask := ""
		for q in w.pts.size():
			var way: Vector2 = (w.pts[mini(q + 1, last)] - w.pts[maxi(q - 1, 0)]).normalized()
			var p: Vector2 = w.pts[q] + Vector2(-way.y, way.x) * wide[q] * (-1.0 if side == 0 else 1.0)
			var open := false
			for o: Dictionary in near:
				var on := _nearest(o.pts, p)
				open = open or on.d < o.half + 1.2 and absf(o.z[on.q] - w.z[q]) < 2.5
			mask += "0" if open else "1"
		w.rd["rl" if side == 0 else "rr"] = mask


## Paths that come down from a foot bridge above the ground go on as a bridge until they reach it.
static func _down_to_ground(t: Dictionary) -> void:
	var roads: Array = t.vec.get("roads", [])
	var ends := {}                   # where foot bridges end
	for own in [true, false]:
		for rd: Dictionary in roads if own else t.get("around", {}).get("roads", []):
			if rd.has("br") and rd.c in FOOT:
				var pts: PackedVector2Array = rd.pts if not own else PackedVector2Array([Vector2(rd.p[0], rd.p[1]), Vector2(rd.p[-3], rd.p[-2])])
				for e in [0, -1]:
					var key := _key(pts[e])
					var z: float = rd.z[e] if not own else rd.p[2 if e == 0 else -1]
					if own or not ends.has(key):
						ends[key] = maxf(z, ends.get(key, -INF)) if own else z
	if ends.is_empty():
		return
	var paths := roads.filter(func(r): return not r.has("br") and r.c in FOOT and not r.c in ["steps", "crosswalk"])
	# (They don't run across a street.)
	var streets := []
	for rd: Dictionary in roads:
		if not rd.has("br") and not rd.c in FOOT and not String(rd.c).begins_with("water_"):
			var line := PackedVector2Array()
			for q in range(0, rd.p.size() - 2, 3):
				line.append(Vector2(rd.p[q], rd.p[q + 1]))
			streets.append([line, StreetEdges._box(line).grow(rd.w * 0.5 + 0.3), rd.w * 0.5 + 0.3])
	var again := true
	while again:
		again = false
		for rd: Dictionary in paths.duplicate():
			var p: Array = rd.p
			var cnt := p.size() / 3
			for end in 2:
				var first := 0 if end == 0 else cnt - 1
				var step := 1 if end == 0 else -1
				var from_z: float = ends.get(_key(Vector2(p[first * 3], p[first * 3 + 1])), -INF)
				if from_z - _ground(t, p, first) < 0.12:
					continue
				# (Down at an easy slope, also where the deck was raised.)
				p[first * 3 + 2] = from_z
				var q := first
				while float(p[q * 3 + 2]) - _ground(t, p, q) > 0.12 and q + step >= 0 and q + step < cnt and not _in_street(streets, p, q, q + step):
					var piece := _length(p, mini(q, q + step), maxi(q, q + step))
					var was: float = p[q * 3 + 2]
					q += step
					p[q * 3 + 2] = clampf(maxf(p[q * 3 + 2], _ground(t, p, q)), was - 0.12 * piece, maxf(was - 0.06 * piece, _ground(t, p, q)))
				if q == first:
					if q + step >= 0 and q + step < cnt:
						_lower(_deck_at(roads, p, first), _ground(t, p, first), 0.0, t)
					continue
				var street := q + step >= 0 and q + step < cnt and _in_street(streets, p, q, q + step)
				var from := mini(first, q)
				var line := p.slice(from * 3, (maxi(first, q) + 1) * 3)
				var on: bool = float(p[q * 3 + 2]) - _ground(t, p, q) > 0.12 and not street
				if not on:
					# Down to the ground there, not steeper than it has to be: the bridge gives way too.
					var end_z := _ground(t, p, q)
					var long := _length(p, from, maxi(first, q))
					var deck := _deck_at(roads, p, first)
					var slope := 0.09 if not deck.is_empty() else maxf(0.09, (float(p[first * 3 + 2]) - end_z) / maxf(long, 0.1))
					var s := 0.0
					var i := q
					while true:
						line[(i - from) * 3 + 2] = maxf(minf(p[i * 3 + 2], end_z + slope * s), _ground(t, p, i))
						if i == first:
							break
						s += _length(p, mini(i, i - step), maxi(i, i - step))
						i -= step
					_lower(deck, end_z, s, t)
				roads.append({"c": rd.c, "w": rd.w, "br": 1, "a": 0.0, "p": line})
				if on:                               # it is still up in the air where the next path starts
					var key := _key(Vector2(p[q * 3], p[q * 3 + 1]))
					again = again or not ends.has(key)
					ends[key] = p[q * 3 + 2]
				paths.erase(rd)
				var rest := p.slice(0, (from + 1) * 3) if end == 1 else p.slice(q * 3)
				if rest.size() >= 6:
					rd.p = rest
					paths.append(rd)
				else:
					roads.erase(rd)
				break
	t.vec.roads = roads


## Lowers the end of a foot bridge ([road, which end]) to a slope that ends `s` meters further on at `z`.
static func _lower(deck: Array, z: float, s: float, t: Dictionary) -> void:
	if deck.is_empty():
		return
	var p: Array = deck[0].p
	var cnt := p.size() / 3
	var i := 0 if deck[1] == 0 else cnt - 1
	var step := 1 if deck[1] == 0 else -1
	while i >= 0 and i < cnt and float(p[i * 3 + 2]) > z + 0.09 * s:
		p[i * 3 + 2] = maxf(z + 0.09 * s, minf(_ground(t, p, i), p[i * 3 + 2]))
		if i + step >= 0 and i + step < cnt:
			s += _length(p, mini(i, i + step), maxi(i, i + step))
		i += step


## The foot bridge that ends at a point of a path: [road, which end], or [].
static func _deck_at(roads: Array, p: Array, q: int) -> Array:
	var key := _key(Vector2(p[q * 3], p[q * 3 + 1]))
	for rd: Dictionary in roads:
		if rd.has("br") and rd.c in FOOT and rd.c != "steps":
			if _key(Vector2(rd.p[0], rd.p[1])) == key:
				return [rd, 0]
			if _key(Vector2(rd.p[-3], rd.p[-2])) == key:
				return [rd, 1]
	return []


static func _length(p: Array, from: int, to: int) -> float:
	var out := 0.0
	for q in range(from, to):
		out += Vector2(p[q * 3], p[q * 3 + 1]).distance_to(Vector2(p[q * 3 + 3], p[q * 3 + 4]))
	return out


static func _in_street(streets: Array, p: Array, i: int, j: int) -> bool:
	var a := Vector2(p[i * 3], p[i * 3 + 1])
	var b := Vector2(p[j * 3], p[j * 3 + 1])
	var box := Rect2(a, Vector2.ZERO).expand(b)
	for s: Array in streets:
		if not (s[1] as Rect2).intersects(box, true):
			continue
		for q in s[0].size() - 1:
			var hit := Geometry2D.get_closest_points_between_segments(a, b, s[0][q], s[0][q + 1])
			if hit[0].distance_to(hit[1]) < s[2]:
				return true
	return false


static func _ground(t: Dictionary, p: Array, q: int) -> float:
	return MapTileBuilder.height_at(t, p[q * 3], p[q * 3 + 1])


# ------------------------------------------------------------------ for drawing and driving

## A bridge with the slabs at its ends: {"pts", "z", "el", "er": how far the deck reaches to the left and right,
## "first", "last": the points of the bridge itself in it, "slab": it is all over the ground}.
static func line_of(rd: Dictionary) -> Dictionary:
	var pts := PackedVector2Array()
	var z := PackedFloat32Array()
	var el := PackedFloat32Array()
	var er := PackedFloat32Array()
	var p: Array = rd.p
	var cnt := p.size() / 3
	var half: float = rd.w * 0.5
	var plain := half + (MapTileBuilder.SIDEWALK_W if rd.has("sw") else (0.15 if rd.c in FOOT else 0.45))
	var wide := func(side: String, q: int) -> float: return rd[side][q] if rd.has(side) else plain
	var s0: Array = rd.get("s0", [])
	var s1: Array = rd.get("s1", [])
	for q in range(s0.size() / 3 - 1, -1, -1):
		pts.append(Vector2(s0[q * 3], s0[q * 3 + 1]))
		z.append(s0[q * 3 + 2])
		el.append(minf(wide.call("el", 0), rd.m0))
		er.append(minf(wide.call("er", 0), rd.m0))
	var first := pts.size()
	for q in cnt:
		pts.append(Vector2(p[q * 3], p[q * 3 + 1]))
		z.append(p[q * 3 + 2])
		el.append(wide.call("el", q))
		er.append(wide.call("er", q))
	for q in s1.size() / 3:
		pts.append(Vector2(s1[q * 3], s1[q * 3 + 1]))
		z.append(s1[q * 3 + 2])
		el.append(minf(wide.call("el", cnt - 1), rd.m1))
		er.append(minf(wide.call("er", cnt - 1), rd.m1))
	return {"pts": pts, "z": z, "el": el, "er": er, "first": first, "last": first + cnt - 1, "slab": rd.has("slab")}
