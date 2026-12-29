class_name TrailerParks
extends RefCounted
## Every trailer park in Michigan, with a home on every lot (data/trailer_parks, written by tools/trailer_parks.py): where the map
## knows a home, one of these stands in its place, and the lots it knows nothing of are filled too.
##
## prepare() takes the map's buildings there away and puts these up instead, before anything else is done with a tile. They are houses
## like others for whoever furnishes them, loots them or lives in them. What is special is in b["mh"]: {"model": see MODELS, "o": the
## corner at the front end on the side of the door, "ax", "ay": from there to the back end and to the other side, "long", "wide": in
## meters, "ft": width in feet, "z": the floor, "seed", "park": see _load(), {} if it stands alone, "worn": 0 to 1, "added": the map
## did not have it, "side": its long side looks at the road, "plan": see lay()}.
## Its walls have these numbers: 0 the side with the door, from the front to the back, 1 the back end, 2 the other side, from the back to
## the front, 3 the front end, which has the hitch and mostly looks at the road.
## TrailerKit has what stands around them. Safe on worker threads.

const S = preload("res://scripts/surfaces.gd")
const TILE := MapTileBuilder.TILE
const REGION := 32                       ## tiles
const FOOT := 0.3048
const CLASS := "static_caravan"
const EAVE := 2.50                       ## floor to eaves
const HALL := 1.30                       ## how wide the hallway is
const NEAR := 22.0                       ## from the middle of a home to anything of it, on the tiles beside its own

## name -> [roof: how high it is over half its width, is it bowed, how the walls look: see finish()]
const MODELS := {
	"canned": {"pitch": 0.15, "bow": true},        ## 1950s and 60s: aluminum in two colors
	"metal": {"pitch": 0.12, "bow": true},         ## 1970s: ribbed metal with a dark band
	"vinyl": {"pitch": 0.21, "bow": false},        ## 1980s and 90s: vinyl siding and shingles
	"modern": {"pitch": 0.25, "bow": false},       ## since 2010
	"double_metal": {"pitch": 0.13, "bow": false},
	"double": {"pitch": 0.25, "bow": false},
	"double_modern": {"pitch": 0.32, "bow": false}}

## Parks the lists have no name for.
const NAMES := ["Tornado Bait Estates", "Wheel Estates", "Double Wide Dreams", "Skirting the Issue", "Propane Acres", "Cinder Block Commons", "Lot Rent Landing", "Duct Tape Meadows",
	"Flamingo Flats", "The Rusty Hitch", "Tongue & Axle Village", "Kerosene Pines", "Not a Trailer Park Estates", "Lazy Hitch Court", "Tarp Roof Terrace", "Blue Tarp Village", "No Permit Pines", "Whispering Septics",
	"Extension Cord Estates", "Barking Dog Court", "Three Car Two Run Court", "Screen Door Shores", "Mudflap Meadows", "Busch Light Heights", "Carport Commons", "Slab City North", "Gravel Drive Gardens",
	"Last Payment Pines", "Repo Ridge", "Lattice Lane Village", "Space Heater Heights", "Possum Hollow Court", "Raccoon Run Estates", "Burn Barrel Bluffs", "Folding Chair Farms", "Leaky Roof Resort",
	"Wind Advisory Village", "Anchor Strap Acres", "Trailer Swift Court", "Half a House Village", "Permanent Temporary Court", "Hitch & Stay", "Axle Rose Gardens", "Dandelion Manor", "Loose Skirt Village",
	"Coin Laundry Court", "Slow Children Estates", "Generator Grove", "Expired Plates Park", "Deer Crossing Court"]

static var _on := {}                     ## tile -> [[park, numbers of its homes that reach onto it], ...]
static var _signs := {}                  ## tile -> [park, ...] whose entrance is there
static var _read := {}                   ## regions
static var _lock := Mutex.new()


# ------------------------------------------------------------------ the parks

## A park: {"n": its name, "x", "y": EPSG:3078, "s", "m": place and direction of the sign and the mailboxes or 0, "h": seven numbers for
## each home as in the file, "seed", "worn": 0 to 1, "old": 0 to 1, "own": is that its real name}
static func _load(region: Vector2i) -> void:
	_lock.lock()
	if not _read.has(region):
		_read[region] = true
		var path := "res://data/trailer_parks/%d_%d.json" % [region.x, region.y]
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		for p: Dictionary in data.parks if data is Dictionary else []:
			p["seed"] = absi(hash([int(p.x), int(p.y), "park"]))
			p.h = PackedInt32Array(p.h)
			p["own"] = p.n != ""
			if p.n == "":
				p.n = NAMES[p.seed % NAMES.size()]
			p["worn"] = (p.seed / 7 % 1000) / 1000.0
			p["old"] = _age(p)
			var here := {}
			for n in p.h.size() / 7:
				var at := Vector2(p.x + p.h[n * 7] * 0.1, p.y + p.h[n * 7 + 1] * 0.1)
				for d: Vector2 in [Vector2.ZERO, Vector2(-NEAR, -NEAR), Vector2(NEAR, -NEAR), Vector2(-NEAR, NEAR), Vector2(NEAR, NEAR)]:
					var k := Vector2i(((at + d) / TILE).floor())
					if not here.has(k):
						here[k] = {}
					here[k][n] = true
			for k: Vector2i in here:
				_on.get_or_add(k, []).append([p, here[k].keys()])
			for q: Variant in [p.s, p.m]:
				if q is Array:
					var k := Vector2i(((Vector2(p.x, p.y) + Vector2(q[0], q[1])) / TILE).floor())
					var list: Array = _signs.get_or_add(k, [])
					if not p in list:
						list.append(p)
	_lock.unlock()


## How old a park's homes are, 0 to 1: the narrow ones are the oldest.
static func _age(p: Dictionary) -> float:
	var slim := 0.0
	var n: int = p.h.size() / 7
	for q in n:
		slim += 1.0 if p.h[q * 7 + 4] <= 12 else 0.4 if p.h[q * 7 + 4] <= 14 else 0.0
	return clampf(slim / maxf(n, 1.0) * 1.2 + 0.35 * ((p.seed / 11 % 100) / 100.0 - 0.4), 0.0, 1.0)


static func _ready_for(k: Vector2i) -> void:
	# (A park is in the file its middle belongs to: none reaches farther than two tiles.)
	for d: Vector2i in [Vector2i(-2, -2), Vector2i(2, -2), Vector2i(-2, 2), Vector2i(2, 2)]:
		_load(Vector2i(floori((k.x + d.x) / float(REGION)), floori((k.y + d.y) / float(REGION))))


## [[park, numbers of its homes], ...] with anything on tile k.
static func parks_on(k: Vector2i) -> Array:
	_ready_for(k)
	return _on.get(k, [])


## The parks whose sign or mailboxes are on tile k.
static func signs_on(k: Vector2i) -> Array:
	_ready_for(k)
	return _signs.get(k, [])


static func title(p: Dictionary) -> String:
	return p.n


static func _way(deg: float) -> Vector2:
	return Vector2.from_angle(-deg_to_rad(deg))


## The frame of a home with its middle at c whose front end looks along f: [o, ax, ay, ring].
static func _frame(c: Vector2, f: Vector2, long: float, wide: float, right: bool) -> Array:
	var d := Vector2(-f.y, f.x) * (1.0 if right else -1.0)
	var o := c + f * long * 0.5 + d * wide * 0.5
	return [o, -f, -d, PackedVector2Array([o, o - f * long, o - f * long - d * wide, o - d * wide])]


## Works on a decoded tile, once, before anything else gets to know its buildings by their numbers.
static func prepare(t: Dictionary) -> void:
	if t.has("mh") or t.get("open_water", false):
		return
	t["mh"] = []
	var tile := Rect2(0, 0, TILE, TILE)
	var new := []
	var rings := []
	for e: Array in parks_on(Vector2i(t.i, t.j)):
		var p: Dictionary = e[0]
		t.mh.append(p)
		for n: int in e[1]:
			var q := n * 7
			var c := McFatface._local(t, p.x + p.h[q] * 0.1, p.y + p.h[q + 1] * 0.1)
			var fr := _frame(c, _way(p.h[q + 2]), p.h[q + 3] * FOOT, p.h[q + 4] * FOOT, p.h[q + 5] & 1 == 1)
			rings.append(fr[3])
			if tile.has_point(c):
				new.append(_home(t, fr, p.h[q + 3] * FOOT, p.h[q + 4], p.h[q + 6] + n * 1000, p, p.h[q + 5]))
	if not t.vec.has("buildings"):
		if new.is_empty():
			return
		t.vec["buildings"] = []
	if not rings.is_empty():
		_green(t, rings)
		t.vec.buildings = _without(t.vec.buildings, rings)
	# Those the map knows elsewhere, alone on somebody's land.
	var buildings: Array = t.vec.buildings
	for bi in buildings.size():
		if buildings[bi].c == CLASS:
			var one := _alone(t, buildings[bi])
			if not one.is_empty():
				buildings[bi] = one
	buildings.append_array(new)


## Where homes stand close together the map's picture from space sees only roofs and roads, and says that all of it is pavement. Then a park
## looks as if it stood on the parking lot beside it. There is grass around the homes instead; what of the pavement is left between them
## goes too, but not the lots next door.
static func _green(t: Dictionary, rings: Array) -> void:
	var m: int = t.m
	var cell := TILE / m
	var lc: PackedByteArray = t.lc
	var others := []
	for b: Dictionary in t.vec.get("buildings", []):
		if not b.c in ["static_caravan", "house", "", "shed", "garage"]:
			var ring := InteriorBuilder._ring(b)
			if ring.size() > 2 and absf(InteriorBuilder._signed_area(ring)) > 260.0:
				others.append([CarSpots._middle(ring), ring])
	var done := []
	for ring: PackedVector2Array in rings:
		var o := ring[0]
		var ax := ring[1] - ring[0]
		var ay := ring[3] - ring[0]
		var size := Vector2(ax.length(), ay.length())
		ax = ax.normalized()
		ay = ay.normalized()
		var box := Rect2(o, Vector2.ZERO).expand(ring[1]).expand(ring[2]).expand(ring[3]).grow(AROUND)
		for r in range(maxi(0, floori(box.position.y / cell)), mini(m, ceili(box.end.y / cell))):
			for c in range(maxi(0, floori(box.position.x / cell)), mini(m, ceili(box.end.x / cell))):
				var code := lc[r * m + c]
				if not code & 127 in [GroundPaint.ASPHALT, GroundPaint.PAVING]:
					continue
				var p := Vector2(c + 0.5, r + 0.5) * cell
				var q := Vector2((p - o).dot(ax), (p - o).dot(ay))
				if q.distance_to(q.clamp(Vector2.ZERO, size)) > AROUND:
					continue
				if others.any(func(e): return e[0].distance_to(p) < 160.0 and Geometry2D.is_point_in_polygon(p, e[1])):
					continue
				lc[r * m + c] = GroundPaint.LAWN | code & GroundPaint.NO_VEG
				done.append(Vector2i(c, r))
	if done.is_empty():
		return
	# Small pieces that are left between them.
	var seen := {}
	for from: Vector2i in done:
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var piece := [from + d]
			var here := {from + d: true}
			var n := 0
			while n < piece.size() and piece.size() <= SCRAP:
				var at: Vector2i = piece[n]
				n += 1
				if at.x < 0 or at.y < 0 or at.x >= m or at.y >= m or not lc[at.y * m + at.x] & 127 in [GroundPaint.ASPHALT, GroundPaint.PAVING] or seen.has(at):
					if n == 1:
						piece.clear()
					elif at.x < 0 or at.y < 0 or at.x >= m or at.y >= m or seen.has(at):
						piece.resize(SCRAP + 1)            # who knows how it goes on
					continue
				if at.x == 0 or at.y == 0 or at.x == m - 1 or at.y == m - 1:
					piece.resize(SCRAP + 1)            # it may be large on the next tile
					break
				for e: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					if not here.has(at + e) and at.x + e.x >= 0 and at.y + e.y >= 0 and at.x + e.x < m and at.y + e.y < m and lc[(at.y + e.y) * m + at.x + e.x] & 127 in [GroundPaint.ASPHALT, GroundPaint.PAVING]:
						here[at + e] = true
						piece.append(at + e)
			if piece.size() > SCRAP:
				seen.merge(here)
				continue
			for at: Vector2i in piece:
				lc[at.y * m + at.x] = GroundPaint.LAWN | lc[at.y * m + at.x] & GroundPaint.NO_VEG
	t.lc = lc


## The map's buildings, but for those these take the place of.
static func _without(buildings: Array, rings: Array) -> Array:
	var near := {}
	for r: PackedVector2Array in rings:
		var c := Vector2i(((r[0] + r[2]) * 0.5 / 16.0).floor())
		for y in range(-1, 2):
			for x in range(-1, 2):
				near.get_or_add(c + Vector2i(x, y), []).append(r)
	return buildings.filter(func(b):
		if b.has("sto"):
			return true
		var ring := InteriorBuilder._ring(b)
		if ring.size() < 3:
			return true
		var mine := absf(InteriorBuilder._signed_area(ring))
		if mine > 700.0:
			return true
		var both := 0.0
		for r: PackedVector2Array in near.get(Vector2i((CarSpots._middle(ring) / 16.0).floor()), []):
			for x in Geometry2D.intersect_polygons(ring, r):
				both += absf(InteriorBuilder._signed_area(x))
		# (A shed that a home of the usual size now reaches into goes too.)
		return both < (0.30 if mine > 40.0 else 0.03) * mine)


static func _alone(t: Dictionary, b: Dictionary) -> Dictionary:
	var ring := InteriorBuilder._ring(b)
	if ring.size() < 3 or not (b.i as Array).is_empty() or b.has("mh"):
		return {}
	var fr := InteriorBuilder.Frame.new(ring)
	var lo := Vector2(INF, INF)
	var up := Vector2(-INF, -INF)
	for p in ring:
		lo = lo.min(fr.to_f(p))
		up = up.max(fr.to_f(p))
	var size := up - lo
	if size.x < 8.5 or size.x > 25.5 or size.y < 2.7 or size.y > 10.2 or absf(InteriorBuilder._signed_area(ring)) < 0.80 * size.x * size.y:
		return {}
	var ft := 10
	for w: int in [12, 14, 16, 24, 28, 32]:
		if absf(w * FOOT - size.y) < absf(ft * FOOT - size.y):
			ft = w
	var c := fr.to_uv((lo + up) * 0.5)
	var seed_ := absi(hash([t.i, t.j, roundi(c.x), roundi(c.y)]))
	var frame_ := _frame(c, fr.ex if seed_ % 2 == 0 else -fr.ex, size.x, ft * FOOT, seed_ / 2 % 2 == 0)
	return _home(t, frame_, size.x, ft, seed_ % 1000000, {}, 0)


static func _home(t: Dictionary, fr: Array, long: float, ft: int, number: int, park: Dictionary, flags: int) -> Dictionary:
	var ring: PackedVector2Array = fr[3]
	var seed_ := absi(hash([number, park.get("seed", 5), "home"]))
	var low := INF
	var o := []
	for p in ring:
		o.append_array([p.x, p.y])
		low = minf(low, MapTileBuilder.height_at(t, p.x, p.y))
	var model := _model(ft, park.get("old", 0.45), seed_)
	var z := InteriorBuilder.floor_level(ring, t) + 0.40 + 0.22 * _share(seed_, 1)
	var wide := ft * FOOT
	var eave := z + EAVE
	var b := {"o": o, "i": [], "c": CLASS, "b": low - 0.4, "e": eave, "t": eave + wide * 0.5 * float(MODELS[model].pitch), "g": o + [o[0], o[1]]}
	b["mh"] = {"model": model, "o": fr[0], "ax": fr[1], "ay": fr[2], "long": long, "wide": wide, "ft": ft, "z": z, "seed": seed_, "park": park,
		"worn": clampf(0.55 * float(park.get("worn", 0.5)) + 0.6 * _share(seed_, 2) - 0.08, 0.0, 1.0), "added": flags & 2 != 0, "side": flags & 4 != 0}
	b.mh["plan"] = lay(b.mh)
	return b


static func _share(seed_: int, k: int) -> float:
	return (hash(Vector2i(seed_, k * 13 + 5)) & 0xffff) / 65536.0


static func _of(list: Array, seed_: int, k: int) -> Variant:
	return list[mini(int(_share(seed_, k) * list.size()), list.size() - 1)]


static func _model(ft: int, old: float, seed_: int) -> String:
	var r := _share(seed_, 3)
	if ft <= 12:
		return "canned" if r < 0.45 + 0.35 * old else "metal"
	if ft == 14:
		return "canned" if r < 0.12 * old + 0.03 else "metal" if r < 0.30 + 0.35 * old else "vinyl" if r < 0.96 else "modern"
	if ft == 16:
		return "metal" if r < 0.05 + 0.10 * old else "vinyl" if r < 0.84 else "modern"
	return "double_metal" if r < 0.08 + 0.25 * old else "double" if r < 0.88 else "double_modern"


const AROUND := 9.0                      ## meters of grass around a home where the map has pavement
const SCRAP := 40                        ## cells of pavement (15 square meters each) between homes that go too
const STEPS := 1.95                      ## how far the steps at a door come out

## The same at the front door: some have a porch.
static func steps_out(mh: Dictionary) -> float:
	return 2.9 if has_porch(mh) else STEPS


static func has_porch(mh: Dictionary) -> bool:
	return _share(mh.seed, 30) < (0.25 if mh.model in ["canned", "metal"] else 0.45)


## How far p is from its walls.
static func away(mh: Dictionary, p: Vector2) -> float:
	var q := Vector2((p - mh.o).dot(mh.ax), (p - mh.o).dot(mh.ay))
	return q.distance_to(q.clamp(Vector2.ZERO, Vector2(mh.long, mh.wide)))


## How far p is from the next home, not counting the one with this number.
static func next_home(t: Dictionary, but: int, p: Vector2) -> float:
	var best := INF
	for bi in t.vec.buildings.size():
		if bi != but and t.vec.buildings[bi].has("mh"):
			best = minf(best, away(t.vec.buildings[bi].mh, p))
	return best


static func is_double(mh: Dictionary) -> bool:
	return int(mh.ft) >= 20


# ------------------------------------------------------------------ the rooms

## {"rooms": [[from, to, from, to, what], ...] along the home from its front end and across it from the side of the door, "door", "back":
## how far from the front end the doors are (back: -1 none), "far": the back door is in wall 2, "n": windows of each wall, "ends": their
## styles at both ends}
static func lay(mh: Dictionary) -> Dictionary:
	var out := _single(mh) if not is_double(mh) else _double(mh)
	var long: float = mh.long
	# As many windows as leave the walls between the rooms alone.
	var lines := [[], []]
	for r: Array in out.rooms:
		for side in 2:
			if (r[2] < 0.01) if side == 0 else (r[3] > float(mh.wide) - 0.01):
				for x: float in [r[0], r[1]]:
					if x > 0.1 and x < long - 0.1 and not x in lines[side]:
						lines[side].append(x)
	out["n"] = [0, 0, 0, 0]
	for side in 2:
		var best := INF
		for n in range(maxi(2, floori(long / 5.4)), ceili(long / 2.5) + 1):
			var bw := (long - 2.0 * Facade.MARGIN) / n
			if bw < 2.1:
				break
			var cost := absf(long / n - 3.6) * 0.45
			for x: float in lines[side]:
				var off := absf(fposmod((x - Facade.MARGIN) / bw, 1.0) - 0.5) * bw
				if x > Facade.MARGIN and x < long - Facade.MARGIN and off < 0.62:
					cost += 1.0 + (0.62 - off)
			for d: Array in [[out.door, 0], [out.back, 2 if out.far else 0]]:
				if d[0] >= 0.0 and (d[1] == 0) == (side == 0):
					var at := _bay(d[0], n, bw)
					cost += absf(at - d[0]) * 0.8
					for r: Array in out.rooms:
						if d[0] > r[0] and d[0] < r[1] and (r[2] < 0.01 if side == 0 else r[3] > float(mh.wide) - 0.01):
							cost += 6.0 * maxf(0.0, maxf(r[0] + 0.75 - at, at - r[1] + 0.75))
			if out.back >= 0.0 and not out.far and side == 0 and is_equal_approx(_bay(out.door, n, bw), _bay(out.back, n, bw)):
				cost += 50.0
			if cost < best:
				best = cost
				out.n[side * 2] = n
	return out


static func _bay(x: float, n: int, bw: float) -> float:
	return Facade.MARGIN + (clampi(floori((x - Facade.MARGIN) / bw), 0, n - 1) + 0.5) * bw


## A home as wide as a truck may pull: the living room at one end, the best bedroom at the other, and a hallway on the side of the door
## that goes past everything between them.
static func _single(mh: Dictionary) -> Dictionary:
	var long: float = mh.long
	var wide: float = mh.wide
	var r := _share(mh.seed, 4)
	var kind := 0 if r < 0.62 else 1 if r < 0.82 or long < 15.0 else 2
	var parts := []                                   # [what, how long]: "hall:" beside the hallway
	match kind:
		0: parts = [["living", 5.3], ["kitchen", 3.2]]
		1: parts = [["kitchen", 3.4], ["living", 5.0]]
		2: parts = [["bedroom", 3.1], ["living", 4.8], ["kitchen", 3.1]]
	parts.append(["hall:bathroom", 2.2])
	if kind != 2 and long > 14.0 and wide - HALL > 2.1:
		parts.append(["hall:bedroom", 3.0])
		if long > 19.6:
			parts.append(["hall:bedroom", 2.8])
	elif kind == 2 and long > 18.5:
		parts.append(["hall:closet", 1.8])
	parts.append(["bedroom", 3.8])
	var sum := 0.0
	for p: Array in parts:
		sum += p[1]
	var bath := maxf(2.2 * long / sum, 2.1)           # any smaller and it is no room
	var f := (long - bath) / (sum - 2.2)
	var rooms := []
	var a := 0.0
	var hall := [INF, 0.0]
	var door := 0.0
	for p: Array in parts:
		var to: float = a + (p[1] * f if p[0] != "hall:bathroom" else bath)
		if String(p[0]).begins_with("hall:"):
			rooms.append([a, to, HALL, wide, String(p[0]).trim_prefix("hall:")])
			hall = [minf(hall[0], a), to]
		else:
			rooms.append([a, to, 0.0, wide, p[0]])
			if p[0] == "living":
				door = lerpf(a, to, 0.55)
		a = to
	rooms.append([hall[0], hall[1], 0.0, HALL, "hall"])
	var back := -1.0
	if hall[1] - hall[0] > 3.0 and _share(mh.seed, 5) < 0.75:
		back = lerpf(hall[0], hall[1], 0.6)
	return {"rooms": rooms, "door": door, "back": back, "far": false, "kind": kind,
		"ends": [Facade.APARTMENT if kind != 2 else Facade.HOUSE, Facade.HOUSE if _share(mh.seed, 6) < 0.35 else Facade.NONE]}


## Two halves put together: two bedrooms and a bath at one end, the best bedroom with its own at the other, everything else between them.
static func _double(mh: Dictionary) -> Dictionary:
	var long: float = mh.long
	var wide: float = mh.wide
	var f := clampf(long / 16.5, 0.76, 1.12)
	var one := 3.4 * f
	var two := long - 4.0 * f
	var bed := (wide - 2.0) * 0.5
	var at := bed + 2.0                                # where the living room ends and the kitchen begins
	var mid := lerpf(one, two, 0.48)
	var rooms := [[0.0, one, 0.0, bed, "bedroom"], [0.0, one, bed, at, "bathroom"], [0.0, one, at, wide, "bedroom"], [one, two, 0.0, at, "living"],
		[one, mid, at, wide, "kitchen"], [mid, two, at, wide, "dining"], [two, long, 0.0, wide - 2.3, "bedroom"], [two, long, wide - 2.3, wide, "bathroom"]]
	if two - one < 7.0:
		rooms[4][1] = two
		rooms.remove_at(5)
		mid = two
	if _share(mh.seed, 4) < 0.5:
		for r: Array in rooms:
			var a: float = r[0]
			r[0] = long - float(r[1])
			r[1] = long - a
		one = long - two
		two = long - 3.4 * f
		mid = lerpf(one, two, 0.52) if rooms.size() > 7 else one
		return {"rooms": rooms, "door": (one + two) * 0.5, "back": lerpf(one, mid, 0.5) if mid > one else (one + two) * 0.5, "far": true, "kind": 4, "ends": [Facade.HOUSE, Facade.HOUSE]}
	return {"rooms": rooms, "door": (one + two) * 0.5, "back": lerpf(mid, two, 0.5) if mid < two else (one + two) * 0.5, "far": true, "kind": 3, "ends": [Facade.HOUSE, Facade.HOUSE]}


## For InteriorBuilder.plan_building().
static func plan_doors(b: Dictionary, t: Dictionary, ring: PackedVector2Array, area: float) -> Dictionary:
	var mh: Dictionary = b.mh
	var lay_: Dictionary = mh.plan
	var half := InteriorBuilder.DOOR_W * 0.5
	var plan := InteriorBuilder._door_at(ring, area, 0, lay_.door - half, mh.z, t)
	plan["extra"] = []
	plan["units"] = []
	if lay_.back >= 0.0:
		var q := 2 if lay_.far else 0
		plan.extra.append(InteriorBuilder._door_at(ring, area, q, (lay_.back if q == 0 else mh.long - lay_.back) - half, mh.z, t))
		if not lay_.far:
			plan.extra[0]["hall"] = true
	var old: bool = mh.model in ["canned", "metal", "double_metal"]
	if old:
		var c: Color = _of([Color(0.84, 0.84, 0.81), Color(0.72, 0.71, 0.67), Color(0.40, 0.30, 0.22), Color(0.34, 0.42, 0.44)], mh.seed, 7)
		for d: Dictionary in [plan] + plan.extra:
			d["look"] = Color(c, (InteriorBuilder.DOOR_HALF_GLASS if is_same(d, plan) else InteriorBuilder.DOOR_FLUSH) / 16.0)
	return plan


## What a door into the hallway needs free behind it: no more than the hallway.
static func hall_zone(d: Dictionary) -> Rect2:
	var side := Vector2(-d["in"].y, d["in"].x) * 0.8
	return Rect2(d.c - side, Vector2.ZERO).expand(d.c + side).expand(d.c + d["in"] * (HALL - 0.2) + side).expand(d.c + d["in"] * (HALL - 0.2) - side)


## Styles and numbers of the windows of its walls, as Facade.layout() wants them.
static func windows(b: Dictionary) -> Array:
	var mh: Dictionary = b.mh
	var lay_: Dictionary = mh.plan
	var style: int = Facade.SHUTTERS if mh.model in ["vinyl", "double"] and _share(mh.seed, 8) < 0.55 else Facade.HOUSE
	var out := []
	for q in 4:
		var n: int = lay_.n[q]
		var s := style
		if q % 2 == 1:
			s = lay_.ends[0 if q == 3 else 1]
			n = 0 if s == Facade.NONE else 2 if is_double(mh) else 1
			if s == Facade.HOUSE:
				s = style if n == 1 and float(mh.wide) > 4.0 or n == 2 else Facade.HOUSE
		out.append([s, Facade.NONE, n] if n > 0 else [Facade.NONE, Facade.NONE])
	return out


## The rooms for FloorPlanner.solve(), in the frame of the building.
static func cells(b: Dictionary, fr: InteriorBuilder.Frame, front: int) -> Array:
	var mh: Dictionary = b.mh
	var out := []
	for r: Array in mh.plan.rooms:
		var p := fr.to_f(mh.o + mh.ax * r[0] + mh.ay * r[2])
		var q := fr.to_f(mh.o + mh.ax * r[1] + mh.ay * r[3])
		var more := {"hub": r[4] in ["hall", "living"]}
		out.append(FloorPlanner.cell(Rect2(p, Vector2.ZERO).expand(q), r[4], front, more))
	return out


## What its walls, floors and ceilings are inside.
static func finish_room(f: Dictionary, role: String, mh: Dictionary) -> void:
	var s: int = mh.seed
	var wood := Color(0.46, 0.31, 0.19) if _share(s, 9) < 0.6 else Color(0.62, 0.46, 0.29)
	if mh.model in ["canned", "metal", "double_metal"]:
		# Dark panels everywhere, and a carpet of its time.
		f.wall = S.tint(S.KNOTTY_PINE, Color(0.72, 0.52, 0.32)) if mh.model == "canned" and _share(s, 10) < 0.5 else S.tint(S.WOOD_PANEL, wood)
		f.low_h = 0.0
		f.ceiling = S.tint(S.POPCORN, Color(0.88, 0.86, 0.80))
		f.floor = S.tint(S.CARPET, _of([Color(0.62, 0.36, 0.16), Color(0.46, 0.44, 0.22), Color(0.54, 0.42, 0.28), Color(0.44, 0.24, 0.18), Color(0.58, 0.50, 0.38)], s, 11))
		if role in ["kitchen", "bathroom", "dining"]:
			f.floor = S.tint(S.LINOLEUM, _of([Color(0.72, 0.64, 0.42), Color(0.60, 0.62, 0.50), Color(0.70, 0.58, 0.46), Color(0.74, 0.72, 0.66)], s, 12))
			if role == "bathroom":
				f.wall = S.tint(S.PAINT, _of([Color(0.86, 0.74, 0.72), Color(0.72, 0.82, 0.78), Color(0.88, 0.84, 0.70)], s, 13))
			elif role == "kitchen" and _share(s, 14) < 0.4:
				f.wall = S.tint(_of([S.WP_PLAID, S.WP_FLORAL, S.WP_DOTS], s, 15), Color(0.86, 0.78, 0.58))
		return
	var newer: bool = mh.model in ["modern", "double_modern"]
	f.wall = S.tint(S.PAINT, _of([Color(0.90, 0.88, 0.82), Color(0.84, 0.78, 0.66), Color(0.88, 0.88, 0.86), Color(0.74, 0.79, 0.74), Color(0.72, 0.78, 0.84), Color(0.86, 0.74, 0.62), Color(0.88, 0.84, 0.66)] if not newer else [Color(0.86, 0.86, 0.85), Color(0.74, 0.76, 0.77)], s, 16))
	f.low_h = 0.0
	f.ceiling = S.tint(S.PAINT if newer else S.POPCORN, Color(0.93, 0.93, 0.91))
	if role == "living" and _share(s, 17) < 0.2:
		f.wall = S.tint(S.SHIPLAP, Color(0.90, 0.90, 0.87)) if newer else S.tint(S.WOOD_PANEL, wood)
	if role in ["kitchen", "bathroom", "dining"]:
		f.floor = S.tint(S.LAMINATE, Color(0.56, 0.48, 0.40)) if newer else S.tint(S.LINOLEUM, _of([Color(0.80, 0.78, 0.72), Color(0.70, 0.66, 0.58), Color(0.66, 0.70, 0.72)], s, 12))
	elif newer and role in ["living", "hall"]:
		f.floor = S.tint(S.LAMINATE, Color(0.56, 0.48, 0.40))
	else:
		f.floor = S.tint(S.CARPET, _of([Color(0.66, 0.60, 0.50), Color(0.52, 0.50, 0.47), Color(0.46, 0.50, 0.56), Color(0.52, 0.42, 0.36), Color(0.40, 0.46, 0.40)], s, 11))


# ------------------------------------------------------------------ outside

const TWO_TONE := [[Color(0.44, 0.68, 0.68), Color(0.92, 0.91, 0.87)], [Color(0.86, 0.56, 0.54), Color(0.93, 0.91, 0.87)], [Color(0.90, 0.76, 0.40), Color(0.93, 0.92, 0.88)], [Color(0.62, 0.20, 0.17), Color(0.90, 0.88, 0.83)],
	[Color(0.48, 0.60, 0.42), Color(0.91, 0.90, 0.84)], [Color(0.40, 0.52, 0.66), Color(0.91, 0.91, 0.89)], [Color(0.52, 0.36, 0.25), Color(0.86, 0.80, 0.68)], [Color(0.72, 0.73, 0.74), Color(0.84, 0.85, 0.85)]]
const RIBBED := [[Color(0.88, 0.85, 0.76), Color(0.42, 0.29, 0.20)], [Color(0.84, 0.80, 0.68), Color(0.52, 0.50, 0.26)], [Color(0.90, 0.88, 0.82), Color(0.66, 0.34, 0.16)], [Color(0.80, 0.76, 0.66), Color(0.30, 0.38, 0.32)],
	[Color(0.90, 0.89, 0.86), Color(0.32, 0.42, 0.56)], [Color(0.72, 0.62, 0.48), Color(0.36, 0.25, 0.18)], [Color(0.86, 0.86, 0.84), Color(0.58, 0.20, 0.18)]]
const VINYL := [Color(0.90, 0.89, 0.85), Color(0.90, 0.89, 0.85), Color(0.85, 0.82, 0.74), Color(0.80, 0.77, 0.68), Color(0.66, 0.72, 0.78), Color(0.62, 0.66, 0.62), Color(0.72, 0.62, 0.50), Color(0.70, 0.70, 0.69), Color(0.58, 0.64, 0.70),
	Color(0.84, 0.80, 0.64), Color(0.53, 0.58, 0.50), Color(0.78, 0.68, 0.64), Color(0.56, 0.57, 0.58)]
const DARK := [Color(0.29, 0.33, 0.37), Color(0.38, 0.40, 0.42), Color(0.90, 0.90, 0.88), Color(0.34, 0.42, 0.40), Color(0.56, 0.50, 0.42), Color(0.44, 0.50, 0.58)]


## For BuildingFinish. "bands": what the walls are made of from below, each [up to how high above the floor, colour].
static func finish(b: Dictionary) -> Dictionary:
	var mh: Dictionary = b.mh
	var s: int = mh.seed
	var worn: float = mh.worn
	var f := {"gable": null, "base": Color(), "base_h": 0.0, "trailer": true}
	var skirt := S.tint(S.BOX_RIB, Color(0.84, 0.83, 0.79))
	var r := _share(s, 20)
	if worn > 0.72 and r < 0.6:
		skirt = _of([S.tint(S.CORRUGATED_RUST, Color(0.62, 0.52, 0.44)), S.tint(S.BARN_BOARD, Color(0.50, 0.44, 0.37)), S.tint(S.CMU, Color(0.60, 0.59, 0.56)), S.tint(S.GROOVE_PANEL, Color(0.62, 0.50, 0.34))], s, 21)
	elif r < 0.25:
		skirt = _of([S.tint(S.CMU_PAINTED, Color(0.74, 0.72, 0.67)), S.tint(S.WOOD_SLATS, Color(0.60, 0.50, 0.38)), S.tint(S.BRICK_PAINTED, Color(0.78, 0.75, 0.68)), S.tint(S.CORRUGATED, Color(0.70, 0.71, 0.71))], s, 22)
	elif r < 0.45:
		skirt = S.tint(S.BOX_RIB, _of([Color(0.70, 0.64, 0.54), Color(0.60, 0.61, 0.62), Color(0.44, 0.35, 0.28)], s, 23))
	match String(mh.model):
		"canned":
			var two: Array = _of(TWO_TONE, s, 24)
			var fade: Callable = func(c: Color) -> Color: return c.lerp(Color(0.74, 0.72, 0.67), worn * 0.45)
			f["wall"] = S.tint(S.LAP_ALUMINUM, fade.call(two[1]))
			var low := S.tint(S.LAP_ALUMINUM, fade.call(two[0]))
			f["bands"] = [[-0.02, skirt], [0.78, low], [0.86, S.tint(S.METAL_PANEL, Color(0.80, 0.81, 0.82))], [INF, f.wall]] if _share(s, 25) < 0.7 else \
				[[-0.02, skirt], [0.10, f.wall], [0.55, f.wall], [0.63, S.tint(S.METAL_PANEL, Color(0.80, 0.81, 0.82))], [2.18, low], [INF, f.wall]]
			f["roof"] = _bow_roof(s, worn)
		"metal", "double_metal":
			var two: Array = _of(RIBBED, s, 24)
			f["wall"] = S.tint(S.BOX_RIB, (two[0] as Color).lerp(Color(0.66, 0.63, 0.56), worn * 0.4))
			var dark := S.tint(S.BOX_RIB, (two[1] as Color).lerp(Color(0.60, 0.57, 0.50), worn * 0.4))
			var how := _share(s, 25)
			if how < 0.4:
				f["bands"] = [[-0.02, skirt], [0.62, f.wall], [0.80, dark], [INF, f.wall]]
			elif how < 0.75:
				f["bands"] = [[-0.02, skirt], [0.80, dark], [INF, f.wall]]
			else:
				f["bands"] = [[-0.02, skirt], [2.20, f.wall], [INF, dark]]
			f["roof"] = _bow_roof(s, worn) if MODELS[mh.model].bow else S.tint(S.SHINGLE_WORN if worn > 0.5 else S.SHINGLE_TAB, _of(BuildingFinish.SHINGLES, s, 26))
		"modern", "double_modern":
			f["wall"] = S.tint(_of([S.LAP_WIDE, S.BOARD_BATTEN, S.LAP_WIDE], s, 24), _of(DARK, s, 25))
			skirt = S.tint(S.BOX_RIB, Color(0.40, 0.41, 0.42)) if r < 0.6 else S.tint(S.LEDGESTONE, Color(0.60, 0.57, 0.53))
			f["bands"] = [[-0.02, skirt], [INF, f.wall]]
			f["roof"] = S.tint(S.SHINGLE_ARCH, _of([Color(0.24, 0.24, 0.25), Color(0.34, 0.33, 0.33), Color(0.29, 0.29, 0.31)], s, 26))
			f.gable = S.tint(S.BOARD_BATTEN, f.wall) if _share(s, 27) < 0.5 else S.tint(S.SHAKES, Color(0.86, 0.86, 0.84))
		_:
			f["wall"] = S.tint(_of([S.LAP_WIDE, S.LAP_NARROW, S.LAP_DUTCH, S.LAP_WIDE], s, 24), (_of(VINYL, s, 25) as Color).lerp(Color(0.68, 0.67, 0.58), maxf(worn - 0.4, 0.0) * 0.5))
			f["bands"] = [[-0.02, skirt], [INF, f.wall]]
			f["roof"] = S.tint(S.SHINGLE_WORN if worn > 0.75 else S.SHINGLE_MOSS if worn > 0.68 else S.SHINGLE_TAB, _of(BuildingFinish.SHINGLES, s, 26))
			if is_double(mh) and _share(s, 27) < 0.35:
				f.gable = S.tint(S.SHAKES, f.wall)
	if f.gable == null:
		f.gable = f.bands[-1][1]
	return f


## Sheets of steel, painted white again every few years with stuff out of a bucket, or not.
static func _bow_roof(s: int, worn: float) -> Color:
	if worn > 0.78 and _share(s, 26) < 0.7:
		return S.tint(S.ROOF_RUST, Color(0.62, 0.55, 0.49))
	if _share(s, 26) < 0.3:
		return S.tint(S.ROOF_CORRUGATED, Color(0.66, 0.67, 0.67))
	return S.tint(S.TPO, Color(0.78, 0.78, 0.75).lerp(Color(0.58, 0.57, 0.53), worn))


## The part of a wall between z0 and z1 cut into its bands: [[from, to, colour], ...]
static func bands(list: Array, z0: float, z1: float, floor0: float, near := true) -> Array:
	var out := []
	var from := z0
	for n in list.size():
		var e: Array = list[n]
		if not near and n < list.size() - 1 and float(e[0]) - (float(list[n - 1][0]) if n > 0 else 0.0) < 0.3:
			continue                       # half a mile away a stripe is nothing
		var to := minf(z1, floor0 + float(e[0]))
		if to > from:
			out.append([from, to, e[1]])
			from = to
	return out


const BOWS := 6

static func is_bowed(b: Dictionary) -> bool:
	return b.has("mh") and MODELS[b.mh.model].bow


## A roof that is round from side to side, with a flat edge over the walls. As MapTileBuilder._gable_roof() draws a pitched one.
static func bowed_roof(b: Dictionary, base: float, wall: Color, roof: Color, verts: PackedVector3Array, norms: PackedVector3Array, cols: PackedColorArray, uvs: PackedVector2Array, uv2s: PackedVector2Array,
		idx: PackedInt32Array, near: bool) -> void:
	var mh: Dictionary = b.mh
	var rise: float = float(b.t) - float(b.e)
	var over := 0.05
	var half: float = float(mh.wide) * 0.5
	var mid: Vector2 = mh.o + mh.ay * half
	var n := BOWS if near else 2
	var line := []                               # [across from the middle, height over the eaves]
	for q in n + 1:
		var x := -1.0 + 2.0 * q / n
		line.append(Vector2(x * (half + over), rise * (1.0 - x * x) + 0.02))
	var put := func(p: Array, nor: Vector3, col: Color, uv: Array, seg: float) -> void:
		var i0 := verts.size()
		for k in p.size():
			verts.append(p[k])
			norms.append(nor)
			cols.append(col)
			uvs.append(uv[k])
			uv2s.append(Vector2(0.0, -seg))
		for k in range(1, p.size() - 1):
			MapTileBuilder._add_tri(idx, verts, i0, i0 + k, i0 + k + 1, nor)
	uv2s.resize(verts.size())
	var ends := [-over, float(mh.long) + over]
	var place := func(a: float, x: float, h: float) -> Vector3:
		var p: Vector2 = mid + mh.ax * a + mh.ay * x
		return Vector3(p.x, float(b.e) + h, p.y)
	var gone := 0.0
	for q in n:
		var u: Vector2 = line[q]
		var v: Vector2 = line[q + 1]
		var d := (v - u).normalized()
		var side: Vector2 = mh.ay * -d.y
		var long: float = ends[1] - ends[0]
		var next := gone + u.distance_to(v)
		put.call([place.call(ends[0], u.x, u.y), place.call(ends[1], u.x, u.y), place.call(ends[1], v.x, v.y), place.call(ends[0], v.x, v.y)], Vector3(side.x, d.x, side.y).normalized(), roof,
			[Vector2(0, gone), Vector2(long, gone), Vector2(long, next), Vector2(0, next)], 100.0)
		gone = next
	for k in 2:
		# The ends, and a strip of metal along the edge.
		var out: Vector2 = mh.ax * (-1.0 if k == 0 else 1.0)
		var p := [place.call(ends[k], -half - over, -0.10), place.call(ends[k], half + over, -0.10)]
		var uv := [Vector2(0, float(b.e) - 0.1 - base), Vector2(half * 2.0, float(b.e) - 0.1 - base)]
		for q in range(n, -1, -1):
			p.append(place.call(ends[k], line[q].x, line[q].y))
			uv.append(Vector2(line[q].x + half, float(b.e) + line[q].y - base))
		put.call(p, Vector3(out.x, 0, out.y), wall, uv, half * 2.0)
		if not near:
			continue
		var s := -1.0 if k == 0 else 1.0
		var away: Vector2 = mh.ay * s
		var x := s * (half + over)
		var length: float = ends[1] - ends[0]
		put.call([place.call(ends[0], x, -0.10), place.call(ends[1], x, -0.10), place.call(ends[1], x, 0.02), place.call(ends[0], x, 0.02)], Vector3(away.x, 0, away.y), roof,
			[Vector2(0, 0), Vector2(length, 0), Vector2(length, 0.12), Vector2(0, 0.12)], 100.0)
		put.call([place.call(ends[0], x, -0.10), place.call(ends[1], x, -0.10), place.call(ends[1], x - s * over, -0.10), place.call(ends[0], x - s * over, -0.10)], Vector3.DOWN, roof,
			[Vector2(0, 0), Vector2(length, 0), Vector2(length, 0.05), Vector2(0, 0.05)], 100.0)
