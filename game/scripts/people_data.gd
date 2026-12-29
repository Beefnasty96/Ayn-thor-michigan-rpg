class_name PeopleData
extends RefCounted
## The people of Michigan, every one of them, from the census: how many are in every 50 m of the state, at home and at work or in
## a shop, and in which city, village or township that is (tools/people.py). plan() gives each of them a building, or a place
## in the street or yard outside it. It comes out the same every time, so that everybody has a number of their own and
## Residents can write down who is dead. Safe on worker threads.

const DIR := "res://data/people"
const REGION := 32                   ## tiles along one side of a file
const PER := 20                      ## cells along one side of a tile
const CELL := 50.0
const CELLS := PER * PER
const NONE := 255
const SEVERAL := 254

const OUT := [0.45, 0.40]            ## part of those at home, and of those at work, who are outside now
const OUT_OF := {"police": 0.06, "hospital": 0.25, "school": 0.30}         ## (jails and prisons are "police")
const HOMES := ["house", "apartment"]
const NOBODY := ["garage", "shed", "barn", "greenhouse"]
const HOME := 95.0                   ## m² of floor for each apartment
const STROLL := 45.0                 ## so far from the wall of their building they stand about, meters
const STREET := 0.55                 ## part of them that looks for a street, the others stand wherever they are
const TRIES := 8

static var _regions := {}            ## Vector2i -> decompressed file (empty: none)
static var _lock := Mutex.new()
static var _places := {}
static var _whole := {}              ## place -> see whole()


static func _region(r: Vector2i) -> PackedByteArray:
	_lock.lock()
	if not _regions.has(r):
		var path := "%s/%d_%d.bin" % [DIR, r.x, r.y]
		var raw := FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()
		if _regions.size() > 8:
			_regions.clear()
		_regions[r] = raw.decompress_dynamic(1 << 25, FileAccess.COMPRESSION_GZIP) if raw.size() > 0 else raw
	var out: PackedByteArray = _regions[r]
	_lock.unlock()
	return out


## Where a tile begins in its region's file, or -1.
static func _start(b: PackedByteArray, k: Vector2i) -> int:
	if b.is_empty():
		return -1
	var at := b.decode_u32(6 + b.decode_u16(4) * 2 + (posmod(k.y, REGION) * REGION + posmod(k.x, REGION)) * 4)
	return at if at > 0 else -1


static func _home(k: Vector2i) -> Vector2i:
	return Vector2i(floori(k.x / float(REGION)), floori(k.y / float(REGION)))


## How many people there are in each cell of a tile, row 0 in the north: [at home, at work or in a shop], or [] for nobody.
static func counts(k: Vector2i) -> Array:
	var b := _region(_home(k))
	var o := _start(b, k)
	if o < 0:
		return []
	o += 1 + (CELLS if b[o] == SEVERAL else 0)
	var out := []
	for _part in 2:
		var n := PackedInt32Array()
		n.resize(CELLS)
		var c := 0
		while c < CELLS:
			var v := 0
			var up := 0
			while b[o] > 127:
				v |= (b[o] & 127) << up
				up += 7
				o += 1
			v |= b[o] << up
			o += 1
			if v > 0:
				n[c] = v
				c += 1
				continue
			up = 0
			while b[o] > 127:
				v |= (b[o] & 127) << up
				up += 7
				o += 1
			c += (v | b[o] << up) + 1
			o += 1
		out.append(n)
	return out


## The city, village or township a place in the state is in: its number in places(), or -1.
static func place_at(w: Vector2) -> int:
	var k := Vector2i(floori(w.x / 1000.0), floori(w.y / 1000.0))
	return place_of(k, Vector2(w.x - k.x * 1000.0, (k.y + 1) * 1000.0 - w.y))


static func place_of(k: Vector2i, p: Vector2) -> int:
	var b := _region(_home(k))
	var o := _start(b, k)
	if o < 0:
		return -1
	var here := b[o]
	if here == SEVERAL:
		here = b[o + 1 + clampi(int(p.y / CELL), 0, PER - 1) * PER + clampi(int(p.x / CELL), 0, PER - 1)]
	return b.decode_u16(6 + here * 2) if here < SEVERAL else -1


## {"state": people, "counties": [[name, people], ...], "places": [[name, "city" / "village" / "township" / "charter township", county, people, the first part of the same city], ...]}
## A city in two counties, or a village in two townships, is there once for each.
static func places() -> Dictionary:
	_lock.lock()
	if _places.is_empty():
		_places = JSON.parse_string(FileAccess.get_file_as_string(DIR + "/places.json"))
	_lock.unlock()
	return _places


## All parts of the city or village this is one of, and how many people they have together: [parts, people]
static func whole(place: int) -> Array:
	var all: Array = places().places
	_lock.lock()
	if not _whole.has(place):
		var parts := range(all.size()).filter(func(q): return int(all[q][4]) == int(all[place][4]))
		_whole[place] = [parts, parts.reduce(func(sum, q): return sum + int(all[q][3]), 0)]
	var out: Array = _whole[place]
	_lock.unlock()
	return out


## "Garfield Township", "Lansing", "Village of Copemish" as people say it.
static func title(place: int) -> String:
	var p: Array = places().places[place]
	match String(p[1]):
		"village":
			return "Village of " + String(p[0])
		"township", "charter township":
			return String(p[0]) + " Township"
	return p[0]


## 113884 -> "113,884"
static func say(n: int) -> String:
	var s := str(n)
	for k in range(s.length() - 3, 0, -3):
		s = s.insert(k, ",")
	return s


# ------------------------------------------------------------------ everybody in their place

## A person's number in their tile: their cell, whether they were at home (0) or at work (1), and which of those they are.
static func number(cell: int, part: int, n: int) -> int:
	return (cell * 2 + part) << 16 | n


static func cell_of(id: int) -> int:
	return id >> 17


## Everybody in a tile: {"in": {building: PackedInt32Array of numbers}, "out": {cell they stand in: PackedInt32Array}, "at":
## {number: tile-local place, only of those outside}, "home": {number: the building they came out of, only of those outside}, "count"}.
static func plan(t: Dictionary, ride: Dictionary, occ: Dictionary, plans: Array) -> Dictionary:
	var k := Vector2i(t.i, t.j)
	var all := counts(k)
	var out := {"in": {}, "out": {}, "at": {}, "home": {}, "count": 0}
	if all.is_empty():
		return out
	var sorts := _buildings(occ, plans)
	var rng := RandomNumberGenerator.new()
	for part in 2:
		var n: PackedInt32Array = all[part]
		for cell in CELLS:
			if n[cell] == 0:
				continue
			rng.seed = hash(Vector3i(k.x, k.y, cell * 2 + part))
			out.count += n[cell]
			_settle(out, cell, part, n[cell], _near(sorts, cell, part), t, ride, occ, plans, rng)
	return out


## The buildings one can go into, by the cell their middle is in: [homes, others], each {cell: [building, ...]}.
static func _buildings(occ: Dictionary, plans: Array) -> Array:
	var out := [{}, {}]
	for bi in mini(plans.size(), occ.rings.size()):          # (the insides of stadiums come after the buildings)
		var d: Dictionary = plans[bi]
		if d.is_empty() or String(d.kind) in NOBODY:
			continue
		var ring: PackedVector2Array = occ.rings[bi]
		var c := middle(ring)
		var cell := clampi(int(c.y / CELL), 0, PER - 1) * PER + clampi(int(c.x / CELL), 0, PER - 1)
		var sort: Dictionary = out[0 if String(d.kind) in HOMES else 1]
		if not sort.has(cell):
			sort[cell] = []
		sort[cell].append(bi)
	return out


static func middle(ring: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	var area := 0.0
	var a := ring[ring.size() - 1] - ring[0]
	for q in ring:
		var b := q - ring[0]
		var x := a.cross(b)
		area += x
		sum += (a + b) * x
		a = b
	return ring[0] + (sum / (3.0 * area) if absf(area) > 0.01 else Vector2.ZERO)


## Where the people of a cell can be: in the right kind of building there, or in any, or in the nearest ones around it. (The game
## has changed some buildings, and the map and the census don't agree everywhere.)
static func _near(sorts: Array, cell: int, part: int) -> Array:
	for far in 3:
		for sort: Dictionary in [sorts[part], sorts[1 - part]]:
			var found := []
			for y in range(maxi(cell / PER - far, 0), mini(cell / PER + far, PER - 1) + 1):
				for x in range(maxi(cell % PER - far, 0), mini(cell % PER + far, PER - 1) + 1):
					found.append_array(sort.get(y * PER + x, []))
			if not found.is_empty():
				return found
	return []


static func _settle(out: Dictionary, cell: int, part: int, n: int, houses: Array, t: Dictionary, ride: Dictionary, occ: Dictionary, plans: Array,
		rng: RandomNumberGenerator) -> void:
	var weights := PackedFloat32Array()
	var most := 0
	for q in houses.size():
		var bi: int = houses[q]
		var b: Dictionary = occ.buildings[bi]
		var floor_ := absf(InteriorBuilder._signed_area(occ.rings[bi])) * maxf(roundf((float(b.t) - float(b.b)) / 3.4), 1.0)
		weights.append((1.0 if String(plans[bi].kind) == "house" else maxf(floor_ / HOME, 1.0)) if part == 0 else floor_)
		most = q if weights[q] > weights[most] else most
	var outside := n
	if not houses.is_empty():
		var share: float = OUT_OF.get(String(plans[houses[most]].kind), OUT[part])
		outside = int(n * share + rng.randf())
	var left := 0                        # of the household that is moving in
	var pick := 0
	for q in n:
		if not houses.is_empty() and left <= 0:
			pick = rng.rand_weighted(weights)
			left = 1
			if part == 0:                    # one household after another, each in a home of its own as long as there are enough
				left = 1 + rng.randi() % 4
				weights[pick] = maxf(weights[pick] - 1.0, 0.03)
		left -= 1
		var id := number(cell, part, q)
		if q % maxi(n, 1) >= outside:
			var bi: int = houses[pick]
			if not out["in"].has(bi):
				out["in"][bi] = PackedInt32Array()
			out["in"][bi].append(id)
			continue
		var p := _outside(cell, occ.rings[houses[pick]] if not houses.is_empty() else PackedVector2Array(), t, ride, occ, rng)
		out.at[id] = p
		if not houses.is_empty():
			out.home[id] = houses[pick]
		var c := clampi(int(p.y / CELL), 0, PER - 1) * PER + clampi(int(p.x / CELL), 0, PER - 1)
		if not out.out.has(c):
			out.out[c] = PackedInt32Array()
		out.out[c].append(id)


## Somewhere around a building, more often in the street than in the yard, or anywhere in the cell if there is none.
static func _outside(cell: int, ring: PackedVector2Array, t: Dictionary, ride: Dictionary, occ: Dictionary, rng: RandomNumberGenerator) -> Vector2:
	var corner := Vector2(cell % PER, cell / PER) * CELL
	var best := corner + Vector2(rng.randf(), rng.randf()) * CELL
	var fits := rng.randf() > STREET
	for k in TRIES:
		var p := corner + Vector2(rng.randf(), rng.randf()) * CELL
		if not ring.is_empty():
			# From a corner of its walls outward.
			var from := ring[rng.randi() % ring.size()]
			var way := (from - middle(ring)).normalized().rotated(rng.randf_range(-1.3, 1.3))
			p = from + way * (1.5 + STROLL * rng.randf())
		if p.x < 1.0 or p.y < 1.0 or p.x > 999.0 or p.y > 999.0 or InteriorBuilder._inside_other(occ, p, -1) or not RideSurface.water_at(ride, p.x, p.y).is_empty():
			continue
		if fits or RideSurface.on_road(ride, p):
			return p
		best = p
	return best
