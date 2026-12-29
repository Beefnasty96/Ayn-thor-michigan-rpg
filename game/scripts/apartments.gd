class_name Apartments
extends RefCounted
## Apartment buildings in three levels: SHABBY, NORMAL and FANCY. tools/apartments.py says which building has which (from the
## census: rents, incomes, age) and which ones belong together: all buildings of a complex have the same level, look and name. The
## names are invented, so that no real place is called shabby.
##
## A building's part of it is in b.apt and plan.apt: {"level", "year", "seed" (of the complex), "no" (which of its buildings),
## "style" (see LOOKS), "name", "own": false for flats above a shop}. The outside is drawn by ApartmentExterior, rooms are laid
## out by ApartmentRooms and furnished by HomeFurnish and ApartmentFurnish. Everything here is safe on worker threads.

const S = preload("res://scripts/surfaces.gd")
const DIR := "res://data/apartments"
const REGION := 32
const NEAR := 1500.0               ## a building that isn't in the data is like the nearest one within this distance
enum { SHABBY, NORMAL, FANCY }
const LEVELS := ["shabby", "normal", "fancy"]

const BRICKWORK := [S.BRICK_PATCHED, S.BRICK_SOLDIER, S.STONE_VENEER, S.BRICK_LONG]          ## textures outside the list of masonry that belong to it

const DOOR_H := 2.15
const WINDOWLESS := [30, 14, 4]    ## % of the walls shorter than 14 m, by level
const TERRACE_DEEP := [1.25, 1.55, 1.80]          ## how far balconies come out, by level
const TERRACE_WIDE := [2.9, 3.5, 4.0]
const MOST_FLOORS := 12            ## higher buildings have no balconies one can walk on
const MOST_DOORS := 64             ## of balconies, in one building

## The looks of each level: [name, years it is likely in, only this high (storeys), walls, their colors, foot, its colors, foot's height
## (-1: the whole ground floor, 0: none), windows (ground floor, above), width of a bay]
const BRICK_REDS := [Color(0.55, 0.30, 0.24), Color(0.50, 0.26, 0.22), Color(0.62, 0.40, 0.30), Color(0.46, 0.30, 0.25)]
const BRICK_TANS := [Color(0.70, 0.58, 0.44), Color(0.64, 0.50, 0.38), Color(0.74, 0.66, 0.54), Color(0.60, 0.52, 0.45)]
const FADED := [Color(0.72, 0.68, 0.58), Color(0.62, 0.66, 0.62), Color(0.70, 0.62, 0.54), Color(0.58, 0.62, 0.66), Color(0.74, 0.70, 0.52), Color(0.66, 0.58, 0.56)]
const CONCRETE := [Color(0.62, 0.60, 0.56), Color(0.68, 0.64, 0.56), Color(0.56, 0.57, 0.57), Color(0.70, 0.66, 0.60)]
const VINYL := [Color(0.82, 0.76, 0.62), Color(0.62, 0.64, 0.65), Color(0.66, 0.56, 0.42), Color(0.48, 0.57, 0.65), Color(0.80, 0.76, 0.70), Color(0.52, 0.58, 0.47), Color(0.78, 0.68, 0.46), Color(0.54, 0.33, 0.28), Color(0.44, 0.47, 0.50)]
const TRENDY := [Color(0.80, 0.80, 0.78), Color(0.42, 0.44, 0.46), Color(0.70, 0.62, 0.52), Color(0.34, 0.40, 0.44), Color(0.62, 0.40, 0.28), Color(0.52, 0.56, 0.50)]
const DARK := [Color(0.28, 0.28, 0.30), Color(0.36, 0.33, 0.31), Color(0.24, 0.27, 0.31), Color(0.44, 0.34, 0.29)]
const PALE_STONE := [Color(0.74, 0.70, 0.62), Color(0.66, 0.64, 0.60), Color(0.80, 0.77, 0.70), Color(0.56, 0.54, 0.52)]
const CEDARS := [Color(0.62, 0.43, 0.27), Color(0.55, 0.37, 0.24), Color(0.68, 0.50, 0.33)]

const LOOKS := [
	[
		{"n": "walkup", "y": [0, 1965], "wall": [S.BRICK_PATCHED, S.BRICK_PATCHED, S.BRICK_SOOT], "c": BRICK_REDS + BRICK_TANS, "base": [S.CONCRETE_OLD, S.BRICK_PEELING], "bc": CONCRETE, "bh": 0.8, "g": Facade.PUNCHED, "u": Facade.PUNCHED, "bay": 4.6},
		{"n": "vinyl", "y": [1960, 2030], "f": 4, "wall": [S.SIDING_BROKEN], "c": FADED, "base": [S.BRICK_PATCHED, S.CMU_PAINTED], "bc": BRICK_REDS + CONCRETE, "bh": -1.0, "g": Facade.APARTMENT, "u": Facade.APARTMENT, "bay": 5.4},
		{"n": "block", "y": [1950, 1985], "wall": [S.CONCRETE_SPALLED], "c": CONCRETE + FADED, "base": [S.BRICK_PEELING, S.CMU_PAINTED], "bc": FADED, "bh": 1.0, "g": Facade.APARTMENT, "u": Facade.APARTMENT, "bay": 5.2},
		{"n": "painted", "y": [0, 1990], "wall": [S.BRICK_PEELING, S.STUCCO_CRACKED, S.CONCRETE_SPALLED], "c": FADED, "base": [S.BRICK_PATCHED], "bc": BRICK_REDS, "bh": -1.0, "g": Facade.PUNCHED, "u": Facade.APARTMENT, "bay": 5.0},
	],
	[
		{"n": "seventies", "y": [1955, 1988], "wall": [S.BRICK_SOLDIER], "c": BRICK_REDS + BRICK_TANS, "base": [S.BRICK_SOLDIER], "bc": BRICK_TANS, "bh": 0.0, "g": Facade.APARTMENT, "u": Facade.APARTMENT, "bay": 4.8, "bands": true},
		{"n": "garden", "y": [1975, 2030], "f": 4, "wall": [S.VINYL_SHAKE, S.LAP_WIDE, S.VINYL_SHAKE], "c": VINYL, "base": [S.STONE_VENEER, S.BRICK_SOLDIER], "bc": BRICK_TANS + PALE_STONE, "bh": -1.0, "g": Facade.SHUTTERS, "u": Facade.APARTMENT, "bay": 4.6},
		{"n": "stone", "y": [1990, 2030], "f": 6, "wall": [S.LAP_NARROW, S.VINYL_SHAKE, S.BOARD_BATTEN], "c": VINYL, "base": [S.STONE_VENEER], "bc": PALE_STONE, "bh": 1.1, "g": Facade.APARTMENT, "u": Facade.APARTMENT, "bay": 4.6},
		{"n": "prewar", "y": [0, 1960], "wall": [S.BRICK_COMMON, S.BRICK_FLEMISH, S.BRICK_SOLDIER], "c": BRICK_REDS + BRICK_TANS, "base": [S.ASHLAR, S.SANDSTONE], "bc": PALE_STONE, "bh": 1.0, "g": Facade.PUNCHED, "u": Facade.PUNCHED, "bay": 4.6},
		{"n": "highrise", "y": [1955, 2030], "from": 6, "wall": [S.BRICK_SOLDIER, S.CONCRETE_PANEL, S.BRICK_NORMAN], "c": BRICK_TANS + CONCRETE, "base": [S.STONE_VENEER, S.CONCRETE_BOARDS], "bc": PALE_STONE, "bh": -1.0, "g": Facade.OFFICE, "u": Facade.APARTMENT, "bay": 5.6},
	],
	[
		{"n": "boxes", "y": [1985, 2030], "wall": [S.PANEL_MIX], "c": TRENDY, "base": [S.BRICK_LONG, S.STONE_VENEER], "bc": DARK, "bh": -1.0, "g": Facade.FRONT, "u": Facade.OFFICE, "bay": 5.4},
		{"n": "loft", "y": [0, 2030], "wall": [S.BRICK_LONG], "c": DARK + BRICK_REDS + PALE_STONE, "base": [S.GRANITE, S.METAL_FINS], "bc": DARK, "bh": 0.9, "g": Facade.FRONT, "u": Facade.FRONT, "bay": 5.4},
		{"n": "fins", "y": [1995, 2030], "wall": [S.METAL_FINS], "c": TRENDY + DARK, "base": [S.PANEL_MIX, S.BRICK_LONG], "bc": TRENDY, "bh": -1.0, "g": Facade.FRONT, "u": Facade.FRONT, "bay": 5.4},
		{"n": "cedar", "y": [1980, 2030], "f": 5, "wall": [S.WOOD_SLATS, S.PANEL_MIX, S.CEDAR_BOARDS], "c": CEDARS, "base": [S.STONE_VENEER, S.BRICK_LONG], "bc": PALE_STONE + DARK, "bh": -1.0, "g": Facade.FRONT, "u": Facade.OFFICE, "bay": 5.4},
		{"n": "grand", "y": [0, 1950], "wall": [S.BRICK_ROMAN, S.TERRACOTTA, S.BRICK_BANDED], "c": BRICK_TANS + PALE_STONE, "base": [S.RUSTICATED, S.SANDSTONE], "bc": PALE_STONE, "bh": -1.0, "g": Facade.OFFICE, "u": Facade.PUNCHED, "bay": 5.0},
	],
]

## Invented names: the first and the last part, both by level, and some whole ones.
const FIRST := [
	["Roach", "Mildew", "Leaky", "Moldy", "Bedbug", "Rust", "Slumlord", "Evictor's", "Past Due", "Cracked", "Soggy", "No Heat", "Broken Promise", "Drafty", "Lost Deposit", "Flickering", "Brown Water", "Rat Tail", "Busted", "Dead Bulb"],
	["Beige", "Thin Wall", "No Pets", "Average", "Popcorn Ceiling", "Coin Laundry", "Fairly Quiet", "Two Month Notice", "Upstairs Neighbor", "Assigned Parking", "Mostly Fine", "Autumn-ish", "Microwave", "Plain Oak", "Tolerable", "Maple Adjacent", "Paper Plate", "Doorbell", "Junk Drawer", "Window Unit"],
	["Pretentia", "Granite Island", "Avocado", "Overpriced", "Exposed Brick", "Rooftop", "Valet", "Smug", "Artisan", "Infinity", "Concierge", "Gentry", "Second Yacht", "Trust Fund", "Oat Milk", "Heated Floor", "Wine Fridge", "Humblebrag", "Quartz", "Reclaimed"]]
const LAST := [
	["Manor", "Arms", "Court", "Terrace", "Gardens", "Heights", "Homes", "Village", "Towers", "Estates"],
	["Commons", "Village", "Apartments", "Pines", "Meadows", "Square", "Park", "Ridge", "Woods", "Place"],
	["Lofts", "Residences", "on the River", "Pointe", "Row", "Club", "House", "Collective", "Flats", "at the Park"]]
const WHOLE := [
	["The Water Is Brown", "Pay Cash Place", "Landlord Won't Fix It", "Heights of Regret", "Building Condemned-ish"],
	["Security Deposit Square", "Rent Went Up Again", "Parking Is Extra", "The Other Maple Court", "Quiet Hours After Ten"],
	["The Vantage Pointless", "Pool Not Included", "The Amenity", "Twelve Hundred a Closet", "The Lofty"]]

static var _regions := {}          ## Vector2i -> {"c", "b", "cells", "no"}
static var _lock := Mutex.new()
static var force := -1             ## tests: every building has this level


static func _region(r: Vector2i) -> Dictionary:
	_lock.lock()
	if not _regions.has(r):
		if _regions.size() > 12:
			_regions.clear()
		var path := "%s/%d_%d.json" % [DIR, r.x, r.y]
		var d := {"c": [], "b": PackedInt32Array(), "cells": {}, "no": PackedInt32Array()}
		if FileAccess.file_exists(path):
			var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
			d.c = raw.c
			d.b = PackedInt32Array(raw.b)
			var seen := {}
			for q in range(0, d.b.size(), 3):
				var key := Vector2i(d.b[q] >> 5, d.b[q + 1] >> 5)
				if not d.cells.has(key):
					d.cells[key] = []
				d.cells[key].append(q)
				seen[d.b[q + 2]] = int(seen.get(d.b[q + 2], -1)) + 1
				d.no.append(seen[d.b[q + 2]])
		_regions[r] = d
	var out: Dictionary = _regions[r]
	_lock.unlock()
	return out


static func middle(ring: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	var a := 0.0
	var o := ring[0]
	for q in ring.size():
		var p := ring[q] - o
		var n := ring[(q + 1) % ring.size()] - o
		var x := p.cross(n)
		a += x
		c += (p + n) * x
	return o + c / (3.0 * a) if absf(a) > 0.01 else o


## What is known about the apartments at a point of tile i, j: see the top. Never empty.
static func at(i: int, j: int, p: Vector2) -> Dictionary:
	var r := Vector2i(floori(i / float(REGION)), floori(j / float(REGION)))
	var d := _region(r)
	var e := (i - r.x * REGION) * 1000.0 + p.x
	var s := ((r.y + 1) * REGION - j - 1) * 1000.0 + p.y
	var best := -1
	var least := 12.0
	var c := Vector2i(int(e) >> 5, int(s) >> 5)
	for y in range(c.y - 1, c.y + 2):
		for x in range(c.x - 1, c.x + 2):
			for q: int in d.cells.get(Vector2i(x, y), []):
				var far := Vector2(d.b[q] - e, d.b[q + 1] - s).length()
				if far < least:
					least = far
					best = q
	var own := best >= 0
	if not own:
		least = NEAR
		for q in range(0, d.b.size(), 3):
			var far := Vector2(d.b[q] - e, d.b[q + 1] - s).length()
			if far < least:
				least = far
				best = q
	var here := absi(hash(Vector2i(int(e) / 8 + r.x * 4000, int(s) / 8 + r.y * 4000)))
	if best < 0:
		return {"level": [SHABBY, NORMAL, NORMAL, FANCY][here % 4], "year": 1950 + here / 7 % 65, "seed": here, "no": 0, "known": false}
	var cx: Array = d.c[d.b[best + 2]]
	return {"level": int(cx[0]), "year": int(cx[1]), "seed": absi(hash([int(cx[2]), r, d.b[best + 2]])) if own else here, "no": d.no[best / 3] if own else 0, "known": own}


## Notes down what kind of apartments building b has. own: it is a building of apartments, not a shop with some above it.
static func note(b: Dictionary, t: Dictionary, ring: PackedVector2Array, floors: int, own := true) -> Dictionary:
	var a := at(t.i, t.j, middle(ring))
	if force >= 0:
		a.level = force
	a["own"] = own
	a["style"] = _style(a, floors)
	a["name"] = name_of(a.level, a.seed)
	b["apt"] = a
	return a


static func _style(a: Dictionary, floors: int) -> int:
	var list: Array = LOOKS[a.level]
	var fit := []
	for q in list.size():
		var l: Dictionary = list[q]
		if floors > int(l.get("f", 99)) or floors < int(l.get("from", 0)):
			continue
		fit.append(q)
		if a.year >= l.y[0] and a.year <= l.y[1]:
			fit.append_array([q, q, q])
	return fit[int(a.seed) / 3 % fit.size()]


static func look(a: Dictionary) -> Dictionary:
	return LOOKS[a.level][a.style]


static func name_of(level: int, seed_: int) -> String:
	var r := seed_ / 11
	if r % 14 == 0:
		return WHOLE[level][r / 14 % WHOLE[level].size()]
	var last: String = LAST[level][r / 700 % LAST[level].size()]
	var first: String = FIRST[level][r / 17 % FIRST[level].size()]
	return ("The %s %s" if level == FANCY and r % 3 == 0 else "%s %s") % [first, last]


## Walls, foot and roof, for BuildingFinish. All buildings of a complex are alike.
static func finish(f: Dictionary, a: Dictionary, pitched: bool) -> void:
	var l := look(a)
	var r: int = int(a.seed) / 5
	var pick := func(list: Array, by: int) -> Variant: return list[r / by % list.size()]
	f.wall = S.tint(pick.call(l.wall, 1), pick.call(l.c, 7))
	if float(l.bh) != 0.0:
		f.base = S.tint(pick.call(l.base, 3), pick.call(l.bc, 11))
		f.base_h = l.bh
	f.gable = f.wall
	match int(a.level):
		SHABBY:
			f.roof = S.tint([S.SHINGLE_WORN, S.SHINGLE_MOSS][r % 2], [Color(0.38, 0.35, 0.32), Color(0.42, 0.34, 0.30), Color(0.34, 0.36, 0.34)][r / 2 % 3]) if pitched else S.tint([S.BITUMEN, S.ROOF_STAINED][r % 2], Color(0.40, 0.39, 0.38))
		NORMAL:
			f.roof = S.tint([S.SHINGLE_ARCH, S.SHINGLE_TAB, S.SHINGLE_BLEND][r % 3], [Color(0.36, 0.35, 0.35), Color(0.46, 0.38, 0.32), Color(0.30, 0.31, 0.34)][r / 2 % 3]) if pitched else S.tint([S.GRAVEL, S.TPO][r % 2], [Color(0.47, 0.45, 0.41), Color(0.66, 0.66, 0.64)][r % 2])
			if l.n in ["garden", "stone"] and r % 2 == 0:
				f.gable = S.tint(S.BOARD_BATTEN, f.wall)
		_:
			f.roof = S.tint([S.ROOF_SEAM, S.SLATE][r % 2], [Color(0.24, 0.25, 0.27), Color(0.36, 0.38, 0.40)][r % 2]) if pitched else S.tint(S.TPO, Color(0.70, 0.70, 0.68))


## The windows of every wall, for Facade.layout: [street level, above, bays]. Most short walls have none.
static func windows(a: Dictionary, ring: PackedVector2Array, floors: int, doors: Array, rnd: int) -> Array:
	var l := look(a)
	var out := []
	for q in ring.size():
		var seg := ring[q].distance_to(ring[(q + 1) % ring.size()])
		var room := seg - 2.0 * Facade.MARGIN
		var front := doors.any(func(d): return int(d.q) == q and not d.has("back"))
		if seg < 2.8 or not front and absi(hash(Vector2i(rnd, q))) % 100 < (WINDOWLESS[a.level] if seg < 14.0 else 0):
			out.append([Facade.NONE, Facade.NONE])
			continue
		var n := clampi(roundi(room / float(l.bay)), 1, 250)
		if front and n < 3:
			n = clampi(int(room / 2.9), 1, 3)
		# (Not wider than the bay there is.)
		out.append([l.g, l.u, n])
	return out


# ------------------------------------------------------------------ doors

## A way out at each end of the corridor of a long building, with a plain steel door. The way corridors run: FloorPlanner.corridor_layout().
static func back_doors(plan: Dictionary, t: Dictionary, ring: PackedVector2Array, _size: float, area: float, fl: float, occ: Dictionary, bi: int) -> void:
	var fr := InteriorBuilder.Frame.new(ring)
	var lo := Vector2(INF, INF)
	var up := Vector2(-INF, -INF)
	for p in ring:
		lo = lo.min(fr.to_f(p))
		up = up.max(fr.to_f(p))
	var size := up - lo
	if size.x < 19.0 or not FloorPlanner.corridor_fits(size) or size.y > 21.0:
		return
	var main := fr.dir_f(plan["in"])
	var y := (lo.y + up.y) * 0.5
	if absf(main.x) > 0.7:
		y = fr.to_f(plan.c).y
	for end: float in [lo.x, up.x]:
		if absf(main.x) > 0.7 and absf(fr.to_f(plan.c).x - end) < 3.0:
			continue
		var c := fr.to_uv(Vector2(end, y))
		for q in ring.size():
			var p0 := ring[q]
			var p1 := ring[(q + 1) % ring.size()]
			var seg := p0.distance_to(p1)
			var e := (p1 - p0) / maxf(seg, 0.01)
			var s := (c - p0).dot(e) - InteriorBuilder.DOOR_W * 0.5
			if absf(e.dot(fr.ey)) < 0.97 or absf((c - p0).cross(e)) > 0.6 or s < 0.35 or s + InteriorBuilder.DOOR_W > seg - 0.35:
				continue
			var d := InteriorBuilder._door_at(ring, area, q, s, fl, t)
			if fl - float(d.ground) > 1.7 or InteriorBuilder._inside_other(occ, d.c - d["in"] * 0.8, bi) or InteriorBuilder._inside_other(occ, d.c - d["in"] * 2.0, bi):
				break
			d["back"] = true
			d["stay"] = true
			d["h"] = InteriorBuilder.DOOR_H
			plan.extra.append(d)
			break


## Balconies one can walk out on, beside the windows of the upper floors: plan.terraces = [{"q", "s": where the door starts along the wall,
## "x": the middle of the balcony, "wide", "k": lowest floor, "n": how many floors}, ...] and the doors in plan.inside.
static func terraces(plan: Dictionary, t: Dictionary, ring: PackedVector2Array, area: float, occ: Dictionary, bi: int) -> void:
	plan.erase("terraces")
	plan.erase("inside")
	var f: Dictionary = plan.facade
	var a: Dictionary = plan.apt
	var floors := int(f.floors)
	if a.has("ways"):
		return                             # a skywalk's building: enough holes in its walls
	if floors < 2 or floors > MOST_FLOORS or float(f.storey) < 2.6 or not a.own:
		return
	var share := int(a.seed) / 13 % 10
	if share < [4, 1, 1][a.level] and look(a).n in ["walkup", "prewar", "grand", "painted", "loft"]:
		return                             # an old building without any
	var wide: float = TERRACE_WIDE[a.level]
	var deep: float = TERRACE_DEEP[a.level]
	# At the ends of a building with a corridor are baths and kitchens.
	var fr := InteriorBuilder.Frame.new(ring)
	var lo := Vector2(INF, INF)
	var up := -lo
	for p in ring:
		lo = lo.min(fr.to_f(p))
		up = up.max(fr.to_f(p))
	var ends := FloorPlanner.corridor_fits(up - lo)
	var list := []
	for q in ring.size():
		var w: Dictionary = f.walls[q]
		if int(w.n) < 2 or int(w.u) == Facade.NONE or int(w.from) > 0:
			continue
		var bw: float = w.bw
		var win := Facade.window_width(w.u, bw)
		if bw * 0.5 - win * 0.5 < 1.45:
			continue
		var p0 := ring[q]
		var seg: float = w.seg
		var e := (ring[(q + 1) % ring.size()] - p0) / seg
		if ends and absf(e.dot(fr.ey)) > 0.7:
			continue
		var out := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
		var last := -INF
		for bay in int(w.n):
			var c := Facade.MARGIN + (bay + 0.5) * bw
			# The door is beside the window, on the side away from the corner; in pairs, so that two balconies are neighbors.
			if bay % 3 == 2 and a.level == NORMAL or bay % 2 == 1 and a.level == SHABBY:
				continue
			var side := 1.0 if bay % 2 == 0 and bay < int(w.n) - 1 else -1.0
			var s := c + side * (win * 0.5 + 0.22 + InteriorBuilder.DOOR_W * 0.5) - InteriorBuilder.DOOR_W * 0.5
			var x := clampf(c + side * maxf(0.45, win * 0.5 + 0.72 - wide * 0.5 + 0.6), wide * 0.5 + 0.1, seg - wide * 0.5 - 0.1)
			if s < 0.3 or s + 1.0 > seg - 0.3 or absf(s + 0.5 - x) > wide * 0.5 - 0.55 or x - last < wide + 0.25:
				continue
			# Nothing over the way in.
			if InteriorBuilder.all_doors(plan).any(func(d): return int(d.q) == q and absf(float(d.s) + 0.5 - x) < wide * 0.5 + 0.9):
				continue
			var free := true
			for k in 3:
				var p := p0 + e * (x + wide * 0.5 * (k - 1)) + out * (deep + 0.5)
				free = free and InteriorBuilder.neighbour_top(occ, p, bi) < float(f.floor) + 1.0 and InteriorBuilder.neighbour_top(occ, p - out * deep * 0.7, bi) < float(f.floor) + 1.0
			if not free:
				continue
			last = x
			list.append({"q": q, "s": s, "x": x, "wide": wide, "k": 1, "n": floors - 1})
	while list.size() * (floors - 1) > MOST_DOORS:
		list = list.filter(func(l): return list.find(l) % 2 == 0)
	if list.is_empty():
		return
	plan["terraces"] = list
	var inside := []
	var leaf := [Color(0.62, 0.60, 0.55), Color(0.88, 0.88, 0.86), Color(0.20, 0.21, 0.22)][a.level] as Color
	for l: Dictionary in list:
		for k in range(int(l.k), int(l.k) + int(l.n)):
			var z := float(f.floor) + k * float(f.storey)
			var d := InteriorBuilder._door_at(ring, area, l.q, l.s, z, t)
			d["ground"] = z
			d["use"] = "balcony"
			d["look"] = Color(leaf, (InteriorBuilder.DOOR_GLASS if a.level != SHABBY else InteriorBuilder.DOOR_HALF_GLASS) / 16.0)
			inside.append(d)
	plan["inside"] = inside


## Cuts the doorways to the balconies into the pieces of wall q (Facade.pieces).
static func open_terraces(pieces: Array, plan: Dictionary, q: int, floor0: float) -> Array:
	for l: Dictionary in plan.get("terraces", []):
		if int(l.q) != q:
			continue
		for k in range(int(l.k), int(l.k) + int(l.n)):
			var z := floor0 + k * float(plan.facade.storey)
			var out := []
			for pc: Array in pieces:
				var x0 := maxf(pc[0], l.s)
				var x1 := minf(pc[1], float(l.s) + InteriorBuilder.DOOR_W)
				var z0 := maxf(pc[2], z)
				var z1 := minf(pc[3], z + DOOR_H)
				if x1 - x0 < 0.005 or z1 - z0 < 0.005:
					out.append(pc)
					continue
				for r: Array in [[pc[0], x0, pc[2], pc[3]], [x1, pc[1], pc[2], pc[3]], [x0, x1, pc[2], z0], [x0, x1, z1, pc[3]]]:
					if r[1] - r[0] > 0.005 and r[3] - r[2] > 0.005:
						out.append(r + [pc[4]])
			pieces = out
	return pieces
