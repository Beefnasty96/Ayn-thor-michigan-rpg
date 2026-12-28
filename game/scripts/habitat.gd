class_name Habitat
extends RefCounted
## Which animals live where: Michigan is divided into patches of 80 m, and what the map says about a patch (woods, fields
## and what grows on them, yards, pavement, water) says who may be there. The same patch always has the same animals.

const PATCH := 80.0
const NEAR := 110.0              ## meters: small animals are there from here on
const FAR := 260.0               ## deer, and whatever flocks
const NORTH := 420000.0          ## EPSG:3078: from about Clare up

const WOODS := [GroundPaint.TREE]
const OPEN := [GroundPaint.MEADOW, GroundPaint.CROP, GroundPaint.SCRUB]
const BRUSH := [GroundPaint.SHRUB, GroundPaint.SCRUB]
const YARDS := [GroundPaint.YARD, GroundPaint.LAWN, GroundPaint.GARDEN_TREE, GroundPaint.SPORTS, GroundPaint.GOLF]
const PAVED := [GroundPaint.ASPHALT, GroundPaint.PAVING]
const WET := [GroundPaint.WETLAND, GroundPaint.MOSS]
const HENS := ["hen_red", "hen_red", "hen_white", "hen_barred", "hen_buff", "hen_black"]
const ALOFT := 700.0             ## meters: who circles overhead is there from here on


## What a patch is like: the shares of what covers it, and places of each kind. {} while its tile isn't there in full.
static func look(world: WorldStreamer, c: Vector2i) -> Dictionary:
	var out := {"woods": [], "open": [], "brush": [], "yard": [], "paved": [], "water": [], "wet": [], "sand": [], "houses": 0}
	var from := Vector2(c) * PATCH
	if not world.has_surface(from + Vector2(PATCH, PATCH) * 0.5):
		return {}
	var known := 0
	for y in 6:
		for x in 6:
			var w := from + Vector2(x + 0.5, y + 0.5) * PATCH / 6.0
			var k := world.tile_of(w)
			if not world._loaded.has(k):
				continue
			known += 1
			var u := Vector2(w.x - k.x * 1000.0, (k.y + 1) * 1000.0 - w.y)
			if in_building(world._loaded[k].occ, u):
				continue
			var what := cover(world._loaded[k].data, u)
			for q: Array in [["woods", WOODS], ["open", OPEN], ["brush", BRUSH], ["yard", YARDS], ["paved", PAVED], ["wet", WET]]:
				if what in q[1]:
					out[q[0]].append(w)
			if what == GroundPaint.WATER:
				out.water.append(w)
			elif what == GroundPaint.SAND or what == GroundPaint.DUNE:
				out.sand.append(w)
	var mid := from + Vector2(PATCH, PATCH) * 0.5
	var k := world.tile_of(mid)
	var occ: Dictionary = world._loaded[k].occ
	if not occ.is_empty():
		var seen := {}
		var u := Vector2(mid.x - k.x * 1000.0, (k.y + 1) * 1000.0 - mid.y)
		for y in range(floori((u.y - 40.0) / 8.0), floori((u.y + 40.0) / 8.0) + 1):
			for x in range(floori((u.x - 40.0) / 8.0), floori((u.x + 40.0) / 8.0) + 1):
				for bi: int in occ.cells.get(Vector2i(x, y), []):
					seen[bi] = true
		out.houses = seen.size()
	out["known"] = maxi(known, 1)
	return out


## The land cover at a place in a tile (a class of GroundPaint).
static func cover(t: Dictionary, p: Vector2) -> int:
	var m: int = t.m
	var c := clampi(int(p.x / 1000.0 * m), 0, m - 1)
	var r := clampi(int(p.y / 1000.0 * m), 0, m - 1)
	return t.lc[r * m + c] & 127


static func in_building(occ: Dictionary, p: Vector2) -> bool:
	return InteriorBuilder._inside_other(occ, p, -1)


## Who lives in a patch: [{"kinds": [who, ...], "at": world point, "near": bool}, ...]. The first of `kinds` leads.
static func people(l: Dictionary, c: Vector2i) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([c.x, c.y, "wild"])
	var out := []
	var n := float(l.known)
	var woods: float = l.woods.size() / n
	var open: float = l.open.size() / n
	var brush: float = l.brush.size() / n
	var yard: float = l.yard.size() / n
	var paved: float = l.paved.size() / n
	var water: float = l.water.size() / n
	var wet: float = l.wet.size() / n
	var north: bool = (c.y + 0.5) * PATCH > NORTH
	var town := clampf(l.houses / 5.0 + paved * 1.5, 0.0, 1.0)
	var wild := (1.0 - town) * (1.0 - water)
	var add := func(chance: float, spots: Array, near: bool, who: Callable) -> void:
		# (Every question takes the same dice, so that one change here doesn't change everybody.)
		var roll := rng.randf()
		var seed_ := rng.randi()
		if roll < chance and not spots.is_empty():
			var own := RandomNumberGenerator.new()
			own.seed = seed_
			out.append({"kinds": who.call(own), "at": spots[own.randi() % spots.size()] + Vector2(own.randf_range(-6, 6), own.randf_range(-6, 6)), "near": near, "seed": own.randi()})
	var many := func(kinds: Array, own: RandomNumberGenerator, from: int, to: int) -> Array:
		return range(own.randi_range(from, to)).map(func(_q): return kinds[own.randi() % kinds.size()])

	# Deer, most where woods and fields meet.
	var edge := minf(woods + brush, 0.5) * minf(open, 0.5) * 4.0
	add.call((0.018 + 0.03 * woods + 0.13 * edge) * wild + 0.008 * yard * (1.0 - paved * 2.0), l.open + l.woods if open > 0.1 else l.woods + l.yard, false, func(own: RandomNumberGenerator) -> Array:
		var r := own.randf()
		if r < 0.24:
			return ["buck"]
		if r < 0.32:
			return ["buck", "buck"]
		var herd := ["doe"]
		for _q in own.randi_range(0, 3):
			herd.append("doe" if own.randf() < 0.55 else "fawn")
		return herd)
	# Squirrels wherever trees stand, bold in town.
	var trees := clampf(woods * 1.6 + yard * 0.7, 0.0, 1.0)
	add.call(0.52 * trees, l.woods + l.yard, true, func(own: RandomNumberGenerator) -> Array:
		var r := own.randf()
		var kind: String = ("red_squirrel" if r < 0.5 else "gray_squirrel" if r < 0.72 else "black_squirrel") if north or woods > 0.7 else ("fox_squirrel" if r < 0.48 else "gray_squirrel" if r < 0.74 else "black_squirrel" if r < 0.95 else "red_squirrel")
		return many.call([kind], own, 1, 3))
	add.call(0.15 * (yard * 0.8 + open * 0.7 + brush * 1.6 + 0.3 * edge), l.brush + l.open + l.yard, true, func(own: RandomNumberGenerator) -> Array: return many.call(["rabbit"], own, 1, 2))

	# Rarely somebody in town has chickens, more often out of town.
	add.call((0.012 if town > 0.5 else 0.04) if l.houses > 0 and yard > 0.25 and paved < 0.4 else 0.0, l.yard, true, func(own: RandomNumberGenerator) -> Array: return hens(own, own.randi_range(2, 6)))

	# Birds of the yards.
	add.call(0.26 * yard, l.yard, true, func(own: RandomNumberGenerator) -> Array: return many.call(["robin"], own, 1, 3))
	add.call(0.20 * yard * (0.4 + town), l.yard + l.paved, true, func(own: RandomNumberGenerator) -> Array: return many.call(["sparrow"], own, 3, 8))
	add.call(0.09 * (yard + woods * 0.6), l.yard + l.woods, true, func(_own: RandomNumberGenerator) -> Array: return ["cardinal", "cardinal_hen"])
	add.call(0.08 * (yard + woods), l.yard + l.woods, true, func(own: RandomNumberGenerator) -> Array: return many.call(["jay"], own, 1, 3))
	add.call(0.10 * (yard * 0.6 + woods), l.woods + l.yard, true, func(own: RandomNumberGenerator) -> Array: return many.call(["chickadee"], own, 2, 5))
	add.call(0.09 * (yard + open), l.yard + l.open, true, func(own: RandomNumberGenerator) -> Array: return many.call(["dove"], own, 2, 4))
	add.call(0.07 * (woods + yard * 0.3), l.woods + l.yard, true, func(_own: RandomNumberGenerator) -> Array: return ["woodpecker"])
	# Of fields and wet places.
	add.call(0.06 * open, l.open, true, func(own: RandomNumberGenerator) -> Array: return many.call(["goldfinch"], own, 2, 5))
	add.call(0.035 * open, l.open, true, func(own: RandomNumberGenerator) -> Array: return many.call(["bluebird"], own, 1, 2))
	add.call(0.05 * open + 0.45 * wet, l.wet + l.open, true, func(own: RandomNumberGenerator) -> Array: return many.call(["redwing"], own, 2, 6))
	add.call(0.075 * (open + woods * 0.4 + yard * 0.4), l.open + l.yard + l.woods, false, func(own: RandomNumberGenerator) -> Array: return many.call(["crow"], own, 2, 6))
	add.call(0.030 * open + 0.03 * yard, l.open + l.yard, false, func(own: RandomNumberGenerator) -> Array: return many.call(["starling"], own, 7, 18))
	add.call(0.20 * paved * town, l.paved, true, func(own: RandomNumberGenerator) -> Array: return many.call(["pigeon"], own, 4, 11))
	# On and beside the water.
	var shore: float = minf(water, 0.4) * 2.5
	add.call(0.16 * shore, l.water, false, func(own: RandomNumberGenerator) -> Array: return ["mallard", "mallard_hen"] + many.call(["mallard", "mallard_hen", "mallard_hen"], own, 0, 3))
	add.call(0.07 * shore + 0.012 * open, (l.water if water > 0.1 else []) + l.open, false, func(own: RandomNumberGenerator) -> Array: return many.call(["goose"], own, 4, 12))
	add.call(0.05 * shore if water > 0.75 and north else 0.0, l.water, false, func(own: RandomNumberGenerator) -> Array: return many.call(["loon"], own, 1, 2))
	add.call(0.07 * shore * (1.0 if water < 0.8 else 0.0) + 0.05 * wet, l.wet if not l.wet.is_empty() else l.water, false, func(_own: RandomNumberGenerator) -> Array: return ["heron"])
	add.call(0.12 * shore + 0.4 * l.sand.size() / n + 0.03 * paved, l.sand + l.paved if water < 0.5 else l.water, false, func(own: RandomNumberGenerator) -> Array: return many.call(["gull"], own, 2, 7))
	add.call(0.010 * open * wild, l.open, false, func(_own: RandomNumberGenerator) -> Array: return ["crane", "crane"])
	# To hunt.
	add.call((0.012 + 0.045 * edge) * wild, l.open + l.woods, false, func(own: RandomNumberGenerator) -> Array: return (["turkey"] if own.randf() < 0.6 else []) + many.call(["turkey_hen", "turkey_hen", "turkey_hen", "turkey"], own, 2, 6))
	add.call(0.030 * (open + brush) * wild if not north else 0.0, l.open + l.brush, true, func(own: RandomNumberGenerator) -> Array: return many.call(["pheasant"], own, 1, 2))
	add.call(0.055 * woods * wild if north else 0.012 * woods * wild, l.woods, true, func(own: RandomNumberGenerator) -> Array: return many.call(["grouse"], own, 1, 2))
	# Rarely.
	add.call(0.055 * (open + yard * 0.6 + brush + wet), l.open + l.yard + l.brush + l.wet, true, func(own: RandomNumberGenerator) -> Array:
		var r := own.randf()
		return many.call([("karner_blue" if r < 0.05 else "monarch" if r < 0.34 else "swallowtail" if r < 0.52 else "black_swallowtail" if r < 0.60 else "cabbage_white" if r < 0.78 else "sulphur" if r < 0.90 else "mourning_cloak" if r < 0.95 else "red_admiral")], own, 1, 2))
	return out


static func hens(rng: RandomNumberGenerator, n: int) -> Array:
	var out := []
	if n > 3 and rng.randf() < 0.75:
		out.append("rooster")
	var one: String = HENS[rng.randi() % HENS.size()]
	for _q in maxi(n - out.size(), 1):
		out.append(one if rng.randf() < 0.5 else HENS[rng.randi() % HENS.size()])
	if rng.randf() < 0.25:
		for _q in rng.randi_range(3, 6):
			out.append("chick")
	return out


## Who circles over a square kilometer.
static func aloft(k: Vector2i, shore: bool) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([k.x, k.y, "aloft"])
	var out := []
	if rng.randf() < 0.30:
		out.append("hawk")
	if rng.randf() < 0.24:
		for _q in rng.randi_range(1, 4):
			out.append("vulture")
	if rng.randf() < (0.22 if shore else 0.02):
		out.append("eagle")
	if rng.randf() < (0.5 if shore else 0.03):
		for _q in rng.randi_range(2, 6):
			out.append("gull")
	return out
