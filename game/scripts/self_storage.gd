class_name SelfStorage
extends RefCounted
## Every U-Haul and every self storage place in Michigan, as a parody (data/storage.json, written by tools/storage.py): where the
## real ones stand there are rows of units with roll-up doors, halls with corridors of units inside, offices, U-Howl stores, a fence
## with gates, and signs by the road. The big chains have a parody each, everybody else one of the fourteen names at the end of NAMES.
##
## prepare() takes the map's buildings there away and puts these up instead, before anything else is done with a tile. Each has
## b["sto"]: {"site": the place (see _site()), "kind": ROW ..., "o", "ex", "ey": its frame, "long", "wide", "z": its floor, "high":
## floor to eaves, "unit": how wide the units are, "ways": per wall, which of them can have a door, "seed", "first": its first
## number} and, from lay(), "units", "halls", "office", "load".
## In that frame x goes from the front (0) to the back, y from the left (0) to the right as one looks at the front. Walls and sides
## have the numbers of FloorPlanner: 0 the left one, 1 the back, 2 the right one, 3 the front.
##
## Behind each door is a unit, and in it could be anything: THEMES. StorageBuilder makes the inside, StorageFurnish fills it, and
## Openings knows the padlocks. Safe on worker threads.

const KIND := "storage"
const TILE := MapTileBuilder.TILE
enum { ROW, ROW_OFFICE, HALL, HALL_OFFICE, STORE }

const S = preload("res://scripts/surfaces.gd")
const U_HOWL := 0
const OWN := 9                      ## from here on: the names of places that belong to no chain
## name, what it says below, colors of the doors, the trim and the letters, walls (layer, color), roof, style of its sign
const BRANDS := [
	["U-HOWL", "MOVING & HOWLING", Color(0.86, 0.36, 0.06), Color(0.92, 0.91, 0.88), Color(0.10, 0.10, 0.11), [S.BOX_RIB, Color(0.90, 0.89, 0.86)], Color(0.62, 0.63, 0.63)],
	["PUBIC STORAGE", "KEEP IT TRIMMED. KEEP IT HERE.", Color(0.90, 0.40, 0.08), Color(0.38, 0.16, 0.44), Color(0.93, 0.92, 0.89), [S.CMU_PAINTED, Color(0.86, 0.82, 0.74)], Color(0.46, 0.26, 0.48)],
	["EXTRA SPACED STORAGE", "FAR OUT, MAN", Color(0.40, 0.62, 0.16), Color(0.16, 0.30, 0.18), Color(0.93, 0.93, 0.88), [S.STUCCO_JOINTS, Color(0.80, 0.78, 0.70)], Color(0.30, 0.42, 0.26)],
	["CUBEDUMB", "SQUARE UNITS FOR SQUARE PEOPLE", Color(0.74, 0.10, 0.12), Color(0.94, 0.93, 0.91), Color(0.94, 0.93, 0.91), [S.METAL_PANEL, Color(0.86, 0.86, 0.85)], Color(0.60, 0.60, 0.60)],
	["STORAGE NONSENSE", "IT MADE SENSE AT THE TIME", Color(0.10, 0.36, 0.60), Color(0.94, 0.76, 0.12), Color(0.95, 0.94, 0.90), [S.CMU_SPLIT, Color(0.76, 0.70, 0.60)], Color(0.24, 0.36, 0.50)],
	["IRRATIONAL STORAGE", "3.14159 STARS", Color(0.92, 0.74, 0.10), Color(0.14, 0.14, 0.15), Color(0.95, 0.80, 0.14), [S.BOX_RIB, Color(0.82, 0.81, 0.76)], Color(0.34, 0.34, 0.35)],
	["SIMPLY STUFFED STORAGE", "JUST SIT ON THE LID", Color(0.14, 0.44, 0.40), Color(0.94, 0.52, 0.16), Color(0.95, 0.94, 0.89), [S.STUCCO_JOINTS, Color(0.84, 0.79, 0.68)], Color(0.26, 0.40, 0.38)],
	["STORAGE SINS OF AMERICA", "WE WON'T TELL", Color(0.66, 0.08, 0.10), Color(0.12, 0.18, 0.40), Color(0.95, 0.94, 0.91), [S.BRICK_PAINTED, Color(0.84, 0.83, 0.79)], Color(0.20, 0.24, 0.38)],
	["AFTERLIFE STORAGE", "YOU CAN'T TAKE IT WITH YOU", Color(0.42, 0.58, 0.72), Color(0.90, 0.88, 0.80), Color(0.24, 0.30, 0.40), [S.CMU_PAINTED, Color(0.90, 0.89, 0.86)], Color(0.50, 0.55, 0.60)],
	["HOARDERS ANONYMOUS", "ONE BOX AT A TIME", Color(0.56, 0.42, 0.28), Color(0.30, 0.22, 0.16), Color(0.95, 0.92, 0.82), [S.BOX_RIB, Color(0.78, 0.72, 0.60)], Color(0.40, 0.32, 0.26)],
	["SKELETON'S CLOSET", "EVERYBODY HAS ONE", Color(0.16, 0.16, 0.18), Color(0.90, 0.88, 0.80), Color(0.93, 0.92, 0.86), [S.CMU, Color(0.62, 0.61, 0.58)], Color(0.26, 0.26, 0.28)],
	["JUNK IN THE TRUNK", "SELF STORAGE", Color(0.70, 0.28, 0.44), Color(0.96, 0.84, 0.30), Color(0.96, 0.94, 0.88), [S.BOX_RIB, Color(0.88, 0.84, 0.78)], Color(0.48, 0.30, 0.36)],
	["STOR-A-BODY", "NO QUESTIONS ASKED", Color(0.30, 0.42, 0.28), Color(0.80, 0.16, 0.12), Color(0.94, 0.92, 0.84), [S.CMU_PAINTED, Color(0.74, 0.76, 0.68)], Color(0.32, 0.36, 0.32)],
	["SHED HAPPENS", "SELF STORAGE", Color(0.44, 0.28, 0.16), Color(0.92, 0.86, 0.68), Color(0.96, 0.92, 0.78), [S.BOARD_BATTEN, Color(0.72, 0.58, 0.42)], Color(0.34, 0.24, 0.18)],
	["STASH ME OUTSIDE", "HOW ABOUT THAT", Color(0.10, 0.58, 0.62), Color(0.94, 0.44, 0.52), Color(0.97, 0.95, 0.90), [S.BOX_RIB, Color(0.90, 0.88, 0.84)], Color(0.28, 0.44, 0.48)],
	["GRANDMA'S OVERFLOW", "SHE KEPT EVERYTHING", Color(0.62, 0.46, 0.60), Color(0.92, 0.88, 0.80), Color(0.34, 0.20, 0.34), [S.LAP_WIDE, Color(0.86, 0.82, 0.76)], Color(0.46, 0.38, 0.46)],
	["DIVORCE STORAGE", "HALF OF IT IS YOURS", Color(0.58, 0.60, 0.62), Color(0.72, 0.12, 0.16), Color(0.95, 0.94, 0.92), [S.CMU_PAINTED, Color(0.82, 0.82, 0.80)], Color(0.42, 0.43, 0.45)],
	["LOCK STOCK & FORGOTTEN", "WHERE DID WE PUT THE KEY", Color(0.18, 0.28, 0.44), Color(0.80, 0.62, 0.26), Color(0.94, 0.84, 0.56), [S.BRICK_BLEND, Color(0.60, 0.42, 0.32)], Color(0.26, 0.30, 0.36)],
	["OUT OF SITE", "OUT OF MIND STORAGE", Color(0.24, 0.50, 0.24), Color(0.88, 0.88, 0.84), Color(0.95, 0.95, 0.90), [S.BOX_RIB, Color(0.80, 0.80, 0.76)], Color(0.30, 0.40, 0.30)],
	["KEEP YOUR CRAP", "AWAY FROM MY CRAP", Color(0.76, 0.52, 0.12), Color(0.28, 0.18, 0.10), Color(0.97, 0.90, 0.66), [S.CORRUGATED, Color(0.74, 0.75, 0.75)], Color(0.40, 0.32, 0.22)],
	["THE MITTEN BIN", "ONE HAND STORES THE OTHER", Color(0.12, 0.30, 0.56), Color(0.90, 0.72, 0.14), Color(0.96, 0.84, 0.30), [S.BOX_RIB, Color(0.84, 0.85, 0.86)], Color(0.22, 0.30, 0.42)],
	["UNIT-ED WE STAND", "UNTIL THE RENT IS DUE", Color(0.70, 0.12, 0.14), Color(0.14, 0.22, 0.46), Color(0.95, 0.94, 0.92), [S.METAL_PANEL, Color(0.88, 0.88, 0.87)], Color(0.24, 0.28, 0.42)],
	["MOM SAID MOVE IT", "SELF STORAGE", Color(0.88, 0.46, 0.22), Color(0.22, 0.42, 0.48), Color(0.97, 0.95, 0.90), [S.CMU_PAINTED, Color(0.86, 0.80, 0.70)], Color(0.40, 0.42, 0.42)],
]
## What may be in a unit, and how often. The ones before the bar are what most people keep.
const THEMES := {"empty": 11.0, "boxes": 15.0, "home": 15.0, "junk": 9.0, "clothes": 8.0, "vehicle": 11.0, "prepper": 5.5, "tools": 5.0,
	"office": 3.0, "sports": 3.5, "kids": 3.0, "holiday": 3.0, "books": 2.5, "band": 2.6, "antiques": 2.6, "stock": 2.6, "hoard": 4.0, "lived": 3.2, "sheets": 2.2,
	# strange ones
	"mannequins": 1.6, "taxidermy": 1.5, "gnomes": 1.1, "clown": 0.9, "shrine": 0.8, "coffins": 1.0, "still": 1.3, "ducks": 0.8, "dolls": 1.1, "statue": 0.9,
	"toilets": 0.8, "cage": 0.8, "wall": 1.1, "machine": 0.7, "alien": 0.6, "wax": 0.6, "grow": 1.0, "money": 0.5, "pigeons": 0.6}
## Those, and the ones of StorageOddities.
static var themes := THEMES.merged(StorageOddities.odds())
static var _all := _sum()
## Which cars people keep in a unit: the ones that are too good for the street, or that don't run.
const CARS := ["wiper", "corrodette", "scamaro", "rustang", "unchallenged", "discharger", "rustang", "corrodette", "fiasco", "crapalier", "grand_scam", "deranger", "scarokee", "less_10", "peon", "malibooze", "exploder", "magnumb", "lesobber",
	"devile", "roadmonster", "f_minus"]
## Nobody pays for a padlock on these, or they live in it.
const OPEN_ONES := ["empty", "lived"]
## Whoever looked in here left again without taking anything.
const NOBODY_WANTS := ["mannequins", "taxidermy", "gnomes", "clown", "shrine", "coffins", "ducks", "dolls", "statue", "toilets", "cage", "wall", "machine", "alien", "wax", "pigeons", "sheets"]
const PADLOCKED := 0.62             ## of the units with something in them; the others are shut or stand open, and somebody was there
const LEFT_UP := 0.42               ## of the others
const STEPS := 3                    ## with the pry bar until a padlock gives way

const CROSS := 2.3                  ## the corridor behind the office of a hall, from side to side
const AISLE := 1.8                  ## those between its units
const STRIP := 4.6                  ## how deep the units along its walls are
const WALL := 0.08
const MOST := 300                   ## units inside a hall; the rest of the biggest ones is walled off
const CEILING := 3.0                ## over the inside ones
const GATE_HIGH := 1.8

static var _sites := []
static var _on := {}                ## tile -> numbers of the places that reach onto it
static var _dealers := {}           ## tile -> signs of the U-Howl dealers
static var _read := false
static var _lock := Mutex.new()


# ------------------------------------------------------------------ the places

static func _load() -> void:
	_lock.lock()
	if not _read:
		_read = true
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/storage.json"))
		if data is Dictionary:
			_sites = data.sites
			for n in _sites.size():
				var s: Dictionary = _sites[n]
				var box := Rect2(s.x, s.y, 0, 0)
				var at := Vector2(s.x, s.y)
				for b: Array in s.b:
					box = box.merge(Rect2(at + Vector2(b[0], b[1]), Vector2.ZERO).grow(maxf(b[3], b[4]) * 0.72))
				for line: Array in s.f + s.g + [s.o]:
					for q in line.size() / 2:
						box = box.expand(at + Vector2(line[q * 2], line[q * 2 + 1]))
				if s.s is Array:
					box = box.expand(at + Vector2(s.s[0], s.s[1]))
				for j in range(floori(box.position.y / TILE), floori(box.end.y / TILE) + 1):
					for i in range(floori(box.position.x / TILE), floori(box.end.x / TILE) + 1):
						_on.get_or_add(Vector2i(i, j), []).append(n)
			for d: Array in data.dealers:
				_dealers.get_or_add(Vector2i(floori(float(d[0]) / TILE), floori(float(d[1]) / TILE)), []).append(d)
	_lock.unlock()


## Numbers of the places with anything on tile k.
static func sites_on(k: Vector2i) -> Array:
	_load()
	return _on.get(k, [])


static func dealers_on(k: Vector2i) -> Array:
	_load()
	return _dealers.get(k, [])


static func name_of(n: int) -> String:
	return BRANDS[n][0]


## The name as people write it.
static func title(n: int) -> String:
	return {0: "U-Howl Moving & Howling", 1: "Pubic Storage", 2: "Extra Spaced Storage", 3: "CubeDumb Self Storage", 4: "Storage Nonsense", 10: "Skeleton's Closet Self Storage",
		15: "Grandma's Overflow Storage", 17: "Lock Stock & Forgotten", 20: "The Mitten Bin"}.get(n, String(BRANDS[n][0]).capitalize())


static func _local(t: Dictionary, s: Dictionary, x: float, y: float) -> Vector2:
	return McFatface._local(t, float(s.x) + x, float(s.y) + y)


static func _way(deg: float) -> Vector2:
	return Vector2.from_angle(-deg_to_rad(deg))


## The outline of a building of the data, the front left corner first, then along the left side.
static func _corners(t: Dictionary, s: Dictionary, b: Array) -> Array:
	var f := _way(b[2])
	var ex := -f
	var ey := Vector2(-ex.y, ex.x)
	var o := _local(t, s, b[0], b[1]) + f * float(b[3]) * 0.5 - ey * float(b[4]) * 0.5
	return [o, ex, ey, PackedVector2Array([o, o + ex * float(b[3]), o + ex * float(b[3]) + ey * float(b[4]), o + ey * float(b[4])])]


## Asphalt round the buildings of a place, or gravel. Before the ground is painted.
static func pave(t: Dictionary) -> void:
	if t.has("sto") or t.get("open_water", false):
		return
	var m: int = t.m
	var cell := TILE / m
	var lc: PackedByteArray = t.lc
	var any := false
	for n: int in sites_on(Vector2i(t.i, t.j)):
		var s: Dictionary = _sites[n]
		var ground := GroundPaint.GRAVEL if int(s.n) >= OWN and hash([s.x, s.y, "gravel"]) % 100 < 42 else GroundPaint.ASPHALT
		for b: Array in s.b:
			var c := _corners(t, s, b)
			var box := Rect2(c[3][0], Vector2.ZERO)
			for p: Vector2 in c[3]:
				box = box.expand(p)
			box = box.grow(9.0)
			for y in range(maxi(0, floori(box.position.y / cell)), mini(m, ceili(box.end.y / cell))):
				for x in range(maxi(0, floori(box.position.x / cell)), mini(m, ceili(box.end.x / cell))):
					var p := Vector2(x + 0.5, y + 0.5) * cell - (c[0] as Vector2)
					var q := Vector2(p.dot(c[1]), p.dot(c[2]))
					# (More before the front and along the doors than elsewhere.)
					if q.x < -9.0 or q.x > float(b[3]) + 6.0 or q.y < -7.5 or q.y > float(b[4]) + 7.5:
						continue
					var code := lc[y * m + x] & 127
					if code != GroundPaint.PAVING and code != GroundPaint.WATER:
						lc[y * m + x] = ground | GroundPaint.NO_VEG
						any = true
	if any:
		t.lc = lc


## Works on a decoded tile, once, before anything else gets to know its buildings by their numbers.
static func prepare(t: Dictionary) -> void:
	if t.has("sto") or t.get("open_water", false):
		return
	pave(t)
	t["sto"] = []
	var list := sites_on(Vector2i(t.i, t.j))
	if list.is_empty():
		return
	if not t.vec.has("buildings"):
		t.vec["buildings"] = []
	var tile := Rect2(0, 0, TILE, TILE)
	for n: int in list:
		var s: Dictionary = _sites[n]
		var site := {"n": n, "brand": int(s.n), "seed": absi(hash([s.x, s.y, KIND])), "rents": int(s.d) == 1, "sign": {}, "bis": []}
		if s.s is Array:
			site.sign = {"at": _local(t, s, s.s[0], s.s[1]), "dir": _way(s.s[2]), "tall": int(s.s[3]) == 1}
		var mine := []
		var rings := []
		for q in (s.b as Array).size():
			var c := _corners(t, s, s.b[q])
			rings.append(c[3])
			if tile.has_point((c[3][0] + c[3][2]) * 0.5):
				mine.append(q)
		t.vec.buildings = _without(t, s, rings)
		var buildings: Array = t.vec.buildings
		for q: int in mine:
			buildings.append(_building(t, site, s.b[q], q))
		t.sto.append(site)


## The map's buildings, but for those these take the place of.
static func _without(t: Dictionary, s: Dictionary, rings: Array) -> Array:
	var points := range(0, (s.o as Array).size(), 2).map(func(q): return _local(t, s, s.o[q], s.o[q + 1]))
	var box := Rect2(_local(t, s, 0, 0), Vector2.ZERO)
	for r: PackedVector2Array in rings:
		for p in r:
			box = box.expand(p)
	for p: Vector2 in points:
		box = box.expand(p)
	box = box.grow(120.0)
	return (t.vec.buildings as Array).filter(func(b):
		if b.has("sto") or not box.has_point(Vector2(b.o[0], b.o[1])):
			return true
		var ring := InteriorBuilder._ring(b)
		if ring.size() < 3:
			return true
		for p: Vector2 in points:
			if Geometry2D.is_point_in_polygon(p, ring):
				return false
		var both := 0.0
		for r: PackedVector2Array in rings:
			for x in Geometry2D.intersect_polygons(ring, r):
				both += absf(InteriorBuilder._signed_area(x))
		return both < 0.35 * absf(InteriorBuilder._signed_area(ring)) and both < 40.0)


static func _building(t: Dictionary, site: Dictionary, b: Array, q: int) -> Dictionary:
	var c := _corners(t, _sites[site.n], b)
	var ring: PackedVector2Array = c[3]
	var o := []
	var low := INF
	for p in ring:
		o.append_array([p.x, p.y])
		low = minf(low, MapTileBuilder.height_at(t, p.x, p.y))
	var z: float = b[5]
	# (Where somebody levelled the ground since: never below it.)
	z = maxf(z, InteriorBuilder.floor_level(ring, t) - 0.10)
	var eave := z + float(b[6])
	var out := {"o": o, "i": [], "c": KIND, "b": minf(low, z) - 0.4, "t": eave}
	if int(b[7]) <= ROW_OFFICE and float(b[3]) > float(b[4]) * 1.12:
		out["g"] = o + [o[0], o[1]]
		out["e"] = eave
		out.t = eave + float(b[4]) * 0.5 * 0.09
	else:
		out["r"] = McFatface._flat_roof(ring)
	out["sto"] = {"site": site, "kind": int(b[7]), "o": c[0], "ex": c[1], "ey": c[2], "long": float(b[3]), "wide": float(b[4]), "z": z, "high": float(b[6]),
		"unit": float(b[8]), "ways": [b[9], b[11] if b.size() > 11 else "", b[10], ""] if b.size() < 13 else [b[9], b[12], b[10], b[11]],
		"seed": absi(hash([site.seed, q])), "first": (q % 90 + 1) * 100 + 1}
	lay(out.sto)
	return out


## [box, outline] of the ground within `off` meters of units that stand on the next tile: its doors aren't known on this one.
static func beyond(t: Dictionary, off: float) -> Array:
	var out := []
	for n: int in sites_on(Vector2i(t.i, t.j)):
		for b: Array in _sites[n].b:
			var c := _corners(t, _sites[n], b)
			var ring: PackedVector2Array = c[3]
			if int(b[7]) == STORE or Rect2(0, 0, TILE, TILE).has_point((ring[0] + ring[2]) * 0.5):
				continue
			var ex: Vector2 = c[1] * off
			var ey: Vector2 = c[2] * off
			ring = PackedVector2Array([ring[0] - ex - ey, ring[1] + ex - ey, ring[2] + ex + ey, ring[3] - ex + ey])
			var box := Rect2(ring[0], Vector2.ZERO)
			for p in ring:
				box = box.expand(p)
			if box.intersects(Rect2(0, 0, TILE, TILE)):
				out.append([box, ring])
	return out


## Notes where in the list its buildings are, once nobody takes any away any more.
static func number(t: Dictionary) -> void:
	for s: Dictionary in t.get("sto", []):
		s.bis = []
	for bi in (t.vec.get("buildings", []) as Array).size() if not (t.get("sto", []) as Array).is_empty() else 0:
		var b: Dictionary = t.vec.buildings[bi]
		if b.has("sto"):
			b.sto.site.bis.append(bi)


static func frame(sto: Dictionary) -> InteriorBuilder.Frame:
	var fr := InteriorBuilder.Frame.new(PackedVector2Array([sto.o, sto.o + sto.ex, sto.o + sto.ey]))
	fr.o = sto.o
	fr.ex = sto.ex
	fr.ey = sto.ey
	return fr


# ------------------------------------------------------------------ the units

## Divides a building into units. Each: {"r": Rect2 in the frame, "n": number on the door, "ways": [[side, middle along that side, width, height], ...]
## the first is the one with the padlock, "in": is its door in a corridor, "seed", "theme", "state": "lock", "shut" or "up", "top": how high it is}
static func lay(sto: Dictionary) -> void:
	sto["units"] = []
	sto["halls"] = []
	sto["office"] = Rect2()
	sto["load"] = Rect2()
	sto["outer"] = []                # other ways in: [side, middle, width, height, "main" / "load" / "exit"]
	if int(sto.kind) <= ROW_OFFICE:
		_row(sto)
	else:
		_hall(sto)
	var rng := RandomNumberGenerator.new()
	for k in (sto.units as Array).size():
		var u: Dictionary = sto.units[k]
		u["seed"] = absi(hash([sto.seed, k, "unit"]))
		u["n"] = int(sto.first) + k
		rng.seed = u.seed
		_choose(sto, u, rng)


static func _has(way: String, k: int) -> bool:
	return k >= 0 and k < way.length() and way[k] == "1"


static func _door_size(sto: Dictionary, wide: float) -> Vector2:
	var high: float = sto.high
	if wide >= 3.5 and high > 3.7:
		return Vector2(minf(wide - 0.5, 3.7), minf(high - 0.62, 3.75))
	return Vector2(minf(wide - 0.45, 3.0), minf(high - 0.42, 2.45))


static func _row(sto: Dictionary) -> void:
	var long: float = sto.long
	var wide: float = sto.wide
	var top: float = float(sto.high) - 0.06
	var x0 := 0.0
	if int(sto.kind) == ROW_OFFICE:
		x0 = minf(float(sto.unit) * 2.0, long * 0.6)
		sto.office = Rect2(0, 0, x0, wide)
		sto.outer.append([3, wide * 0.5, InteriorBuilder.DOOR_W, InteriorBuilder.DOOR_H, "main"])
	var left: String = sto.ways[0]
	var right: String = sto.ways[2]
	var n := maxi(left.length(), right.length())
	if n == 0:
		return
	var step := (long - x0) / n
	var size := _door_size(sto, step)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([sto.seed, "row"])
	var both := left != "" and right != ""
	var mid := wide * 0.5
	for k in n:
		var a := x0 + step * k
		var l := _has(left, k)
		var r := _has(right, k)
		var through := rng.randf() < 0.09
		if l and r and not through:
			sto.units.append({"r": Rect2(a, 0, step, mid), "ways": [[0, a + step * 0.5, size.x, size.y]], "in": false, "top": top})
			sto.units.append({"r": Rect2(a, mid, step, mid), "ways": [[2, a + step * 0.5, size.x, size.y]], "in": false, "top": top})
		elif l or r:
			var ways := []
			if l:
				ways.append([0, a + step * 0.5, size.x, size.y])
			if r:
				ways.append([2, a + step * 0.5, size.x, size.y])
			sto.units.append({"r": Rect2(a, 0, step, wide), "ways": ways, "in": false, "top": top})
		elif both or left != "" or right != "":
			continue                 # (nobody ever gets in there)


static func _hall(sto: Dictionary) -> void:
	var long: float = sto.long
	var wide: float = sto.wide
	var high: float = float(sto.high) - 0.08
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([sto.seed, "hall"])
	var ways: Array = sto.ways
	var front: String = ways[3]
	var back: String = ways[1]
	var x0 := 0.0
	var gate := NAN                  # where one comes in through the front, along it
	if int(sto.kind) != HALL:
		x0 = minf(7.0 if int(sto.kind) == HALL_OFFICE else 13.0, long * 0.45)
		var o := clampf(wide * 0.5, 6.0, 13.0) if int(sto.kind) == HALL_OFFICE else 26.0
		if wide - o < 4.0:
			o = wide
		var flip := rng.randf() < 0.5 and o < wide
		sto.office = Rect2(0, wide - o if flip else 0.0, x0, o)
		sto.outer.append([3, sto.office.get_center().y, InteriorBuilder.DOOR_W, InteriorBuilder.DOOR_H, "main"])
		if o < wide:
			sto.load = Rect2(0, 0.0 if flip else o, x0, wide - o)
			gate = sto.load.get_center().y
			var door := Vector2(minf(3.0, float(sto.load.size.y) - 0.8), minf(high - 0.4, 2.6))
			sto.outer.append([3, gate, door.x, door.y, "load"])
	var top := minf(high, 3.5)
	# Units along the walls, with doors to the outside.
	var deep := [0.0, 0.0]
	var n: int = maxi((ways[0] as String).length(), (ways[2] as String).length())
	var step := (long - x0) / maxi(n, 1)
	var size := _door_size(sto, step)
	for side in 2:
		if (ways[side * 2] as String).contains("1"):
			deep[side] = minf(STRIP + (rng.randf() * 1.4 if wide > 22.0 else 0.0), wide * 0.5)
	var y0: float = deep[0]
	var y1: float = wide - float(deep[1])
	var core := y1 - y0
	# How one gets to the corridors when there is no office: through the front, or a piece of a side.
	var skip := [-1, -1]
	if int(sto.kind) == HALL and core > 3.5:
		var pieces := front.length()
		var order := range(pieces)
		order.sort_custom(func(a, b): return absf(a - pieces * 0.5 + 0.5) < absf(b - pieces * 0.5 + 0.5))
		for k: int in order:
			var c := (k + 0.5) * wide / pieces
			if _has(front, k) and c > y0 + 1.4 and c < y1 - 1.4:
				gate = c
				sto.outer.append([3, c, 2.4, minf(high - 0.4, 2.45), "load"])
				break
		if is_nan(gate):
			for side in 2:
				if is_nan(gate) and _has(ways[side * 2], 0) and float(deep[side]) > 0.0 and step >= CROSS - 0.2:
					skip[side] = 0
					gate = 0.0
					sto.outer.append([side * 2, step * 0.5, minf(2.4, step - 0.5), minf(high - 0.4, 2.45), "load"])
					sto.halls.append(Rect2(0, 0.0 if side == 0 else y1, step, deep[side]))
	for side in 2:
		if float(deep[side]) == 0.0:
			continue
		for k in n:
			if k != skip[side] and _has(ways[side * 2], k):
				sto.units.append({"r": Rect2(x0 + step * k, 0.0 if side == 0 else y1, step, deep[side]), "ways": [[side * 2, x0 + step * (k + 0.5), size.x, size.y]], "in": false, "top": top})
	var open_back := back.contains("1")
	if core < 3.5 or is_nan(gate) and int(sto.kind) == HALL and not open_back:
		return
	# The corridors: one from side to side, and from it one between every two rows of units.
	var x1 := x0 + CROSS
	var many := maxi(1, roundi(core / 8.4))
	var each := core / many
	var depth := (each - AISLE) * 0.5
	var single := depth < 1.7
	var most := maxi(1, int(MOST / maxf((long - x1) / 3.0 * 2.0, 1.0)))
	var from := 0
	if many > most:
		var near := clampf(((sto.office.get_center().y if int(sto.kind) != HALL else gate) - y0) / each, 0.0, many - 1.0)
		from = clampi(roundi(near - most * 0.5), 0, many - most)
		many = most
		y1 = y0 + each * (from + many)
		if not is_nan(gate) and int(sto.kind) != HALL:      # it has to get to the office and the way in
			from = mini(from, maxi(floori((minf(gate, sto.office.get_center().y) - y0) / each), 0))
	y0 += each * from
	many = roundi((y1 - y0) / each)
	sto["core"] = Rect2(x0, y0, long - x0, y1 - y0)
	sto.halls.append(Rect2(x0, y0, CROSS, y1 - y0))
	var x2 := long
	if long - x1 > 34.0 and many > 1:
		x2 = long - CROSS
		sto.halls.append(Rect2(x2, y0, CROSS, y1 - y0))
	if x2 - x1 < 1.6:
		return
	var low := minf(high, CEILING)
	for m in many:
		var a := y0 + each * m
		var way := Rect2(x1, a + depth, x2 - x1, AISLE) if not single else Rect2(x1, a + each - AISLE, x2 - x1, AISLE)
		sto.halls.append(way)
		var c := way.get_center().y
		if back != "" and _has(back, floori(c / wide * back.length())) and (m % 3 == 1 or many < 3):
			sto.outer.append([1, c, InteriorBuilder.DOOR_W, InteriorBuilder.DOOR_H, "exit"])
		for side in (2 if not single else 1):
			var w := float([1.9, 2.5, 3.0, 3.0][rng.randi() % 4])
			var count := maxi(1, int((x2 - x1) / w))
			w = (x2 - x1) / count
			var d := depth if not single else each - AISLE
			for k in count:
				var r := Rect2(x1 + w * k, a if side == 0 else a + each - d, w, d)
				sto.units.append({"r": r, "ways": [[2 if side == 0 else 0, r.get_center().x, minf(w - 0.34, 2.5), minf(low - 0.35, 2.2)]], "in": true, "top": low})


static func _sum() -> float:
	var all := 0.0
	for k: String in themes:
		all += themes[k]
	return all


## Whose is it, what is in it, and who has been there since?
static func _choose(sto: Dictionary, u: Dictionary, rng: RandomNumberGenerator) -> void:
	var r: Rect2 = u.r
	var side: int = u.ways[0][0]
	var deep := r.size.y if side in [0, 2] else r.size.x
	var wide := r.size.x if side in [0, 2] else r.size.y
	var theme := ""
	var fits: bool = not u["in"] and deep >= 4.3 and float(u.ways[0][2]) >= 2.2
	for _try in 6:
		var x := rng.randf() * _all
		for k: String in themes:
			x -= themes[k]
			if x <= 0.0:
				theme = k
				break
		if theme == "vehicle" and not fits or r.get_area() < 6.5 and theme in ["band", "machine", "lived", "stock", "alien", "coffins", "statue", "wax", "cage"] or not StorageOddities.fits(theme, wide, deep):
			theme = ""
			continue
		break
	if theme == "":
		theme = "boxes"
	u["theme"] = theme
	u["deep"] = deep
	var open_one: bool = theme in OPEN_ONES
	if not open_one and rng.randf() < PADLOCKED:
		u["state"] = "lock"
	else:
		u["state"] = "up" if rng.randf() < (LEFT_UP if theme != "lived" else 0.12) else "shut"
	if theme == "vehicle":
		var car := _car_for(u, deep, rng)
		if car.is_empty():
			u.theme = "boxes"
		else:
			u["car"] = car
	# Who stands open was robbed first: a good car would be gone.
	if u.state == "up" and theme in ["vehicle", "money"]:
		u.theme = "junk"
		u.erase("car")


## What stands in a unit with a vehicle: {"kind", "long", "wide", "gap": from the door to its end, "nose": does it look to the door?}
static func _car_for(u: Dictionary, deep: float, rng: RandomNumberGenerator) -> Dictionary:
	var wide: float = (u.r as Rect2).size[0 if int(u.ways[0][0]) in [0, 2] else 1] - WALL
	var fits := []
	for kind: String in CARS:
		var c := CarCatalog.shape(kind)
		if float(c.long) < deep - 0.55 and float(c.wide) < minf(float(u.ways[0][2]) - 0.25, wide - 0.95) and float(c.high) < float(u.ways[0][3]) - 0.08:
			fits.append(kind)
	if fits.is_empty():
		return {}
	var kind: String = fits[rng.randi() % fits.size()]
	var shape := CarCatalog.shape(kind)
	return {"kind": kind, "long": shape.long, "wide": shape.wide, "gap": minf(0.45, (deep - float(shape.long)) * 0.5), "nose": rng.randf() < 0.35, "look": rng.randi()}


# ------------------------------------------------------------------ doors

static func door_paint(sto: Dictionary) -> Color:
	var c: Color = BRANDS[sto.site.brand][2]
	return Color(c.r, c.g, c.b, InteriorBuilder.DOOR_ROLL / 16.0)


## A door in side `side` of the building, its middle `mid` along it.
static func _outer(sto: Dictionary, t: Dictionary, ring: PackedVector2Array, side: int, mid: float, wide: float) -> Dictionary:
	var s: float = [mid, mid, float(sto.long) - mid, float(sto.wide) - mid][side] - wide * 0.5
	return InteriorBuilder._door_at(ring, 1.0, side, s, sto.z, t, wide)


## The plan of InteriorBuilder.plan_building: "inside" are the doors in the corridors, see InteriorBuilder.leaves().
static func plan_doors(b: Dictionary, t: Dictionary, ring: PackedVector2Array) -> Dictionary:
	var sto: Dictionary = b.sto
	var paint := door_paint(sto)
	var fr := frame(sto)
	var doors := []
	var inside := []
	for o: Array in sto.outer:
		var d := _outer(sto, t, ring, o[0], o[1], o[2])
		if o[4] == "load":
			d.merge({"w": o[2], "h": o[3], "bay": true, "back": true, "use": "load", "look": paint, "up": hash([sto.seed, "load"]) % 5 < 3})
		elif o[4] == "exit":
			d.merge({"back": true, "use": "exit", "look": Color(0.62, 0.63, 0.64, InteriorBuilder.DOOR_FLUSH / 16.0)})
		else:
			d.merge({"use": "main", "look": Color(0.30, 0.31, 0.33, InteriorBuilder.DOOR_GLASS / 16.0)})
		doors.append(d)
	for k in (sto.units as Array).size():
		var u: Dictionary = sto.units[k]
		for q in (u.ways as Array).size():
			var w: Array = u.ways[q]
			var d := {}
			if u["in"]:
				var into := Vector2(0, -1) if int(w[0]) == 2 else Vector2(0, 1)
				var y: float = u.r.end.y if int(w[0]) == 2 else u.r.position.y
				var c := fr.to_uv(Vector2(w[1], y))
				var in2: Vector2 = sto.ex * into.x + sto.ey * into.y
				var e := Vector2(in2.y, -in2.x)
				d = {"q": -1, "s": 0.0, "a": c - e * float(w[2]) * 0.5, "e": e, "in": in2, "c": c, "floor": sto.z, "ground": sto.z, "open": 0.0}
			else:
				d = _outer(sto, t, ring, w[0], w[1], w[2])
			d.merge({"w": w[2], "h": w[3], "bay": true, "look": paint, "unit": k, "no": u.n, "theme": u.theme, "up": u.state == "up" and q == 0})
			if u.state == "lock":
				d["padlock"] = true
			elif q > 0:
				d["bolted"] = true               # the other end of one that goes through is bolted on the inside
			(inside if u["in"] else doors).append(d)
	if doors.is_empty():
		return {}
	var plan: Dictionary = doors[0]
	plan["extra"] = doors.slice(1)
	plan["units"] = []
	if not inside.is_empty():
		plan["inside"] = inside
	return plan


## Windows of each wall, for Facade: only an office has some.
static func windows(b: Dictionary) -> Array:
	return [Facade.NONE, Facade.NONE, Facade.NONE, Facade.FRONT if (b.sto.office as Rect2).has_area() else Facade.NONE]


## See BuildingFinish.
static func finish(b: Dictionary) -> Dictionary:
	var brand: Array = BRANDS[b.sto.site.brand]
	var out := {"wall": S.tint(brand[5][0], brand[5][1]), "gable": S.tint(S.BOX_RIB, brand[5][1]), "roof": S.tint(S.ROOF_SEAM if b.has("g") else S.TPO, brand[6] if b.has("g") else Color(0.66, 0.66, 0.64))}
	if int(b.sto.kind) >= HALL:
		out["base"] = S.tint(S.CMU_SPLIT, (brand[5][1] as Color).darkened(0.28))
		out["base_h"] = 1.0
	return out


# ------------------------------------------------------------------ names

## Nobody is called by the real names any more, wherever they are listed.
static func rename(buildings: Array, listings: Dictionary) -> void:
	var haul := RegEx.create_from_string("(?i)\\bu[\\s-]*haul\\b")
	for bi: int in listings:
		if bi < buildings.size() and buildings[bi].has("sto"):
			listings[bi] = []
			continue
		var keep := []
		for p: Dictionary in listings[bi]:
			if haul.search(String(p.n)) != null:
				p = p.merged({"n": haul.sub(String(p.n), "U-Howl", true)}, true)
			elif String(p.k).contains("storage") and not String(p.k).contains("cold"):
				var n := absi(hash([p.n, "storage"]))
				p = p.merged({"n": title(OWN + n % (BRANDS.size() - OWN))}, true)
			keep.append(p)
		listings[bi] = keep


static func is_ours(b: Dictionary) -> bool:
	return b.has("sto")


## The unit of a door, or {}.
static func unit_of(b: Dictionary, d: Dictionary) -> Dictionary:
	return b.sto.units[d.unit] if b.has("sto") and d.has("unit") else {}
