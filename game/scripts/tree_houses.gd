class_name TreeHouses
extends RefCounted
## Tree houses, few of them: in some back yards, and out in the woods where children, hunters or somebody hiding built one.
## plan() picks the places and the trees with the tile, TreeHouseKit builds them. Always the same ones at the same places.
## The tree that carries one is a grown one of a sturdy species; the limbs in the way of the house are sawn off, and
## Woods keeps other trees away from it. Safe on worker threads.
##
## A place is in the house's own space: the foot of the trunk is (0, 0), x to the right and z towards somebody who stands
## in front of it, y up from the ground at the trunk. As Vector2: (x, z).
##
## A tree house:
##   {"id", "kind", "seed", "woods": not in a yard, "bi": the house it belongs to or -1, "p": the trunk, "y": the ground there,
##    "at": Transform3D from its space to the tile, "model", "size", "turn": of the tree in this space, "trunk": TreeModels.limb(), "own": its green,
##    "trim": TreeModels.in_the_way(), "swing": where a limb carries one, or null, "reach": meters around the trunk that are taken}
##   and from design():
##   {"floor": height of it, "deck": Rect2, "poly": outline of the floor, "porch": Rect2 of a landing beside an outline that isn't a rectangle,
##    "cabin": Rect2 or none, "walls": [{"a", "b", "holes": [{"t0", "t1", "y0", "y1", "door"}]}], "high": of the walls,
##    "roof": {"type", "rise", "along"}, "ladder": {"type", "x", "z"}, "hatch": Rect2 or none, "slide": side or 0, "rails": which kind,
##    "posts": [Vector2], "age": 0 new to 1 falling apart}

## Of all houses with a back yard, so many have one: in cities, in suburbs and villages, in the country.
const YARDS := [0.0025, 0.006, 0.020]
const WOODS := 0.34              ## of the tiles with woods have one there
const EDGE := 14.0               ## meters from the edge of a tile
const ROAD := 26.0               ## in the woods: this far from roads ...
const HOUSE := 38.0              ## ... and buildings
const SPECIES := {
	"yard": ["sugar_maple", "red_maple", "silver_maple", "norway_maple", "white_oak", "bur_oak", "red_oak", "pin_oak", "black_walnut", "white_ash"],
	"woods": ["sugar_maple", "red_maple", "white_oak", "red_oak", "black_oak", "bur_oak", "silver_maple", "shagbark_hickory", "black_walnut"],
}
const IN_YARDS := {"club": 0.30, "fort": 0.20, "shack": 0.18, "round": 0.12, "nest": 0.14, "ruin": 0.06}
const IN_WOODS := {"blind": 0.26, "lookout": 0.18, "shack": 0.16, "fort": 0.10, "round": 0.06, "nest": 0.10, "ruin": 0.14}


# ------------------------------------------------------------------ where

## `yards`: what YardFences.plan() gave back. `taken`: [Vector2, ...] to stay away from.
static func plan(t: Dictionary, yards: Dictionary, occ: Dictionary, taken: Array) -> Array:
	var out := []
	if t.get("open_water", false):
		return out
	var site := Site.new(t, occ, taken)
	if yards.has("world"):
		var w: YardFences.World = yards.world
		for h: Dictionary in w.houses:
			if h.bi >= w.own or h["class"] == "static_caravan":
				continue
			var share: float = YARDS[0] if h.town >= 1.6 else YARDS[1] if h.town >= 0.8 else YARDS[2]
			if _dice([h.rnd, "tree house"]) >= share:
				continue
			var y := w._yard(h)
			var at := [] if y.is_empty() else YardFences.corners(y)
			if at.is_empty():
				continue
			var yard := PackedVector2Array([at[0][0], at[0][1], at[1][1], at[1][0]])
			var it := site.in_yard(yard, h, w)
			if not it.is_empty():
				out.append(it)
	if _dice([t.i, t.j, "tree house"]) < WOODS:
		var it := site.in_woods()
		if not it.is_empty():
			out.append(it)
	for n in out.size():
		out[n]["id"] = "t_%d_%d_%d" % [t.i, t.j, n]
	return out


## 0 to 1, always the same for the same things.
static func _dice(of: Array) -> float:
	return float(absi(hash(of)) % 100000) / 100000.0


## Would a tree with a crown so wide be in the way of the house?
static func crowds(h: Dictionary, p: Vector2, half: float) -> bool:
	var d := p.distance_to(h.p)
	return d < float(h.reach) + 0.8 or (d < float(h.reach) + minf(half, 5.0) * 0.8 and half > 1.0)


class Site:
	var t: Dictionary
	var occ: Dictionary
	var taken: Array
	var fences: Dictionary
	var m: int

	func _init(tile: Dictionary, occ_: Dictionary, taken_: Array) -> void:
		t = tile
		occ = occ_
		taken = taken_
		fences = t.get("fence_cells", {})
		m = t.m

	func ground(p: Vector2) -> float:
		return MapTileBuilder.height_at(t, p.x, p.y)

	func cover(p: Vector2) -> int:
		return Bunkers._cover_at(t, p)

	func built(p: Vector2, r: float) -> bool:
		for o: Vector2 in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
			if InteriorBuilder._inside_other(occ, p + o, -1):
				return true
			if (t.get("decks", []) as Array).any(func(way): return Geometry2D.is_point_in_polygon(p + o, way)):
				return true
		return false

	func in_yard(yard: PackedVector2Array, h: Dictionary, w: YardFences.World) -> Dictionary:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([h.rnd, "in a tree"])
		var f: Vector2 = h.f
		var ok := func(p: Vector2) -> bool:
			return Geometry2D.is_point_in_polygon(p, yard) and not built(p, 0.9) and not fences.has(FenceKit.cell(p)) and w._lane_free(p) \
				and not cover(p) in [GroundPaint.WATER, GroundPaint.BANK, GroundPaint.WETLAND]
		for _try in 5:
			var d := _begin(rng, IN_YARDS, "yard", "yard")
			for _place in 36:
				var a := rng.randf_range(0.10, 0.90)
				var b := rng.randf_range(0.25, 0.92)
				var p := yard[0].lerp(yard[3], a).lerp(yard[1].lerp(yard[2], a), b)
				var turn: float = [0.0, 0.0, 1.0, -1.0, 2.0][rng.randi() % 5] * PI * 0.5
				var it := _here(d, p, atan2(f.x, f.y) + turn, ok, 0.55, rng)
				if not it.is_empty():
					it["bi"] = h.bi
					return it
		return {}

	func in_woods() -> Dictionary:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([t.i, t.j, "in a tree"])
		var roads: Array = t.vec.get("roads", [])
		var ok := func(p: Vector2) -> bool:
			return cover(p) == GroundPaint.TREE and not built(p, 1.0) and not Wilds.taken(t, p, 0.6)
		var d := {}
		for n in 150:
			var p := Vector2(rng.randf_range(EDGE, 1000.0 - EDGE), rng.randf_range(EDGE, 1000.0 - EDGE))
			if cover(p) != GroundPaint.TREE or Sewers._normal(t, p).y < 0.965:
				continue
			var away := true
			for q in 12:
				var o := Vector2.from_angle(TAU * q / 12.0)
				away = away and cover(p + o * 7.0) == GroundPaint.TREE and not built(p + o * HOUSE, 1.0) and not built(p + o * HOUSE * 0.5, 1.0)
			if not away or Bunkers._road_near(roads, p, ROAD):
				continue
			if d.is_empty() or n % 10 == 0:
				d = _begin(rng, IN_WOODS, "woods", Woods.community(GroundPaint.TREE, t.i * 1000.0 + p.x, (t.j + 1) * 1000.0 - p.y, 0, 0.0, false))
			var it := _here(d, p, rng.randf() * TAU, ok, 0.8, rng)
			if not it.is_empty():
				it["bi"] = -1
				return it
		return {}

	## A design with a tree to carry it.
	func _begin(rng: RandomNumberGenerator, odds: Dictionary, where: String, community: String) -> Dictionary:
		var kind: String = odds.keys()[0]
		var x := rng.randf()
		for k: String in odds:
			kind = k
			x -= odds[k]
			if x < 0.0:
				break
		var woods := where == "woods"
		var high := TreeHouses._floor_of(kind, woods, rng)
		var list: Array = SPECIES[where]
		var sum := 0.0
		var shares := []
		var region := Woods.regions_at(t.i * 1000.0 + 500.0, t.j * 1000.0 + 500.0)
		for key: String in list:
			var info: Dictionary = TreeModels.species[TreeModels.by_key[key]]
			var here := 0.0
			for r in 4:
				here += region[r] * float(info.regions[r])
			sum += (0.4 + float(info.where.get(community, 0.0))) * here
			shares.append(sum)
		x = rng.randf() * sum
		var n := 0
		while n < list.size() - 1 and shares[n] < x:
			n += 1
		# The oldest or the grown ones, as straight as can be had.
		var info: Dictionary = TreeModels.species[TreeModels.by_key[list[n]]]
		var best := {}
		for k: int in (info.stand if woods else info.open):
			var trunk := TreeModels.limb(k)
			var size := rng.randf_range(0.92, 1.10)
			var at := TreeModels.trunk_at(trunk, high / size)
			var thick: float = at[1] * size
			var tall := TreeModels.height[k] * size
			if thick < 0.19 or tall < high + 7.0:
				continue
			if thick > 0.44:
				size *= 0.44 / thick
				at = TreeModels.trunk_at(trunk, high / size)
				thick = at[1] * size
			var over := TreeModels.trunk_at(trunk, (high + 2.0) / size)
			var lean := (Vector2(at[0].x, at[0].z).length() + Vector2(over[0].x, over[0].z).length()) * size
			var score := lean * 4.0 + (maxf(TreeModels.half[k] * size - 7.5, 0.0) * 0.5 if not woods else 0.0) + rng.randf() * 0.5 - thick
			if best.is_empty() or score < best.score:
				best = {"score": score, "model": k, "size": size, "trunk": trunk, "r": thick}
		if best.is_empty():          # a slim kind of tree: an oak instead
			var k: int = TreeModels.species[TreeModels.by_key.red_oak].open[1]
			best = {"model": k, "size": 1.0, "trunk": TreeModels.limb(k)}
			best["r"] = TreeModels.trunk_at(best.trunk, high)[1]
		best.erase("score")
		best["turn"] = rng.randf() * TAU
		best["own"] = rng.randf()
		best["woods"] = woods
		best["seed"] = rng.randi()
		best.merge(TreeHouses.design(kind, high, best.r, woods, rng))
		return best

	## That design with its trunk at p, turned by `yaw`, or {} if it doesn't fit there. `ok` says where it may be, `uneven`: how
	## much higher or lower than at the trunk the ground may be.
	func _here(d: Dictionary, p: Vector2, yaw: float, ok: Callable, uneven: float, rng: RandomNumberGenerator) -> Dictionary:
		if not Rect2(0, 0, 1000, 1000).grow(-EDGE).has_point(p) or taken.any(func(o): return p.distance_to(o) < 9.0):
			return {}
		var y := ground(p)
		var at := Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, y, p.y))
		var free := func(q: Vector2) -> bool:
			var o := at * Vector3(q.x, 0, q.y)
			return ok.call(Vector2(o.x, o.z)) and absf(ground(Vector2(o.x, o.z)) - y) < uneven
		for r: Rect2 in TreeHouses.claims(d):
			var nx := maxi(1, ceili(r.size.x / 0.9))
			var nz := maxi(1, ceili(r.size.y / 0.9))
			for i in nx + 1:
				for j in nz + 1:
					if not free.call(r.position + r.size * Vector2(float(i) / nx, float(j) / nz)):
						return {}
		var out := d.duplicate()
		out.merge({"p": p, "y": y, "at": at})
		var reach := 0.0
		for r: Rect2 in TreeHouses.claims(d):
			for q: Vector2 in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]:
				reach = maxf(reach, q.length())
		out["reach"] = reach
		var tree := Transform3D(Basis(Vector3.UP, d.turn).scaled(Vector3.ONE * float(d.size)), Vector3.ZERO)
		out["tree"] = tree
		out["trim"] = TreeModels.in_the_way(d.model, TreeHouses.room_for(d).map(func(b): return [tree, b]))
		out["swing"] = _swing(out, free, rng) if rng.randf() < (0.55 if not d.woods else 0.12) and float(d.age) < 0.9 else null
		return out

	## A limb to hang a swing from: [where the rope is tied, radius of the limb there], or null.
	func _swing(d: Dictionary, free: Callable, rng: RandomNumberGenerator) -> Variant:
		var all := TreeModels.limbs(d.model)
		var found := []
		for n in range(1, all.size()):
			if d.trim.limbs.has(n):
				continue
			for q in all[n].size() - 1:
				for f: float in [0.0, 0.5]:
					var p: Vector3 = (d.tree as Transform3D) * (all[n][q][0] as Vector3).lerp(all[n][q + 1][0], f)
					var r: float = lerpf(all[n][q][1], all[n][q + 1][1], f) * float(d.size)
					var o := Vector2(p.x, p.z)
					if p.y < 3.4 or p.y > 8.5 or r < 0.045:
						continue
					if TreeHouses.claims(d).any(func(c): return (c as Rect2).grow(0.75).has_point(o)) or o.length() < 1.6:
						continue
					found.append([p, r])
		for _try in mini(found.size(), 8):
			var e: Array = found[rng.randi() % found.size()]
			var o := Vector2(e[0].x, e[0].z)
			var good := true
			for q in 8:
				good = good and free.call(o + Vector2.from_angle(TAU * q / 8.0) * 1.1)
			if good:
				return e
		return null


# ------------------------------------------------------------------ what it looks like

static func _floor_of(kind: String, woods: bool, rng: RandomNumberGenerator) -> float:
	match kind:
		"blind": return rng.randf_range(2.9, 4.0)
		"lookout": return rng.randf_range(3.9, 5.2)
		"nest": return rng.randf_range(2.3, 3.2) if not woods else rng.randf_range(2.8, 4.2)
	return rng.randf_range(2.3, 2.9) if not woods else rng.randf_range(2.5, 3.6)


const DOOR := 0.88
const DOOR_HIGH := 1.88
const HOLE := Vector2(0.86, 0.90)        ## of a hatch in the floor
const OVER := 0.24                       ## of the roof, beyond the walls
const LAND := 0.55                       ## from the edge of the floor to where one steps off a ladder

static func design(kind: String, high: float, r: float, woods: bool, rng: RandomNumberGenerator) -> Dictionary:
	var d := {"kind": kind, "floor": high, "r": r, "slide": 0, "high": rng.randf_range(2.0, 2.15), "age": rng.randf_range(0.0, 0.55) if not woods else rng.randf_range(0.35, 0.85),
		"roof": {"type": "none", "rise": 0.0, "along": "z"}, "rails": "none", "posts": [], "walls": []}
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	var hatch := false
	var cabin := Rect2()
	var deck: Rect2
	var door_x := 0.0
	match kind:
		"club", "lookout":
			var big := kind == "lookout"
			var w := rng.randf_range(3.2, 3.8) + (0.4 if big else 0.0)
			var room := rng.randf_range(2.2, 2.6)
			var porch := rng.randf_range(1.2, 1.4)
			var where: String = ["back", "room", "porch"][rng.randi() % 3]
			match where:
				"back": deck = Rect2(-w * 0.5 + side * rng.randf_range(0.0, 0.7), r + 0.12, w, room + porch)
				"room": deck = _corner(side, r + 0.32, w, -(r + 0.32), room + porch)
				"porch": deck = _corner(side, r + 0.28, w, r + 0.28 - room - porch, room + porch)
			cabin = Rect2(deck.position, Vector2(w, room))
			if big:
				# The balcony goes round a second side, the one away from the tree.
				cabin.size.x -= 0.95
				if side < 0.0:
					cabin.position.x += 0.95
			var mid := cabin.get_center().x
			door_x = mid + side * rng.randf_range(0.15, 0.35) * (cabin.size.x - DOOR - 0.5)
			var x := rng.randf_range(0.55, deck.size.x * 0.45)
			d["ladder"] = {"type": "wood", "x": deck.end.x - x if side > 0.0 else deck.position.x + x, "z": deck.end.y}
			if where != "porch" and rng.randf() < 0.5:
				d.ladder.x = 2.0 * deck.get_center().x - d.ladder.x
			if not big and rng.randf() < 0.40:
				d.slide = side if d.ladder.x < deck.get_center().x == (side > 0.0) else -side
				if where == "porch" and d.slide != side:
					d.slide = 0
			elif not big and rng.randf() < 0.30 or big and high < 4.3 and rng.randf() < 0.3:
				d.ladder.type = "stairs"
			d["walls_of"] = ["boards", "lap", "logs", "boards", "ply"][rng.randi() % 5]
			d.roof = {"type": "gable", "rise": rng.randf_range(0.65, 1.0), "along": "z" if rng.randf() < 0.6 else "x"}
			d.rails = ["pickets", "cross", "planks", "pickets", "branches"][rng.randi() % 5]
			if big:
				d.walls_of = ["logs", "boards", "logs", "metal"][rng.randi() % 4]
		"fort":
			hatch = true
			var w := rng.randf_range(2.8, 3.5)
			deck = Rect2(-w * 0.5 + rng.randf_range(-0.35, 0.35), -(r + rng.randf_range(0.45, 0.75)), w, 0.0)
			deck.end.y = r + HOLE.y + rng.randf_range(1.05, 1.5)
			d.rails = "wall"
			d["walls_of"] = "boards"
			if rng.randf() < 0.45:
				d.roof = {"type": "tarp", "rise": 0.35, "along": "x"}
		"shack", "ruin":
			hatch = kind == "shack" and rng.randf() < 0.5
			var w := rng.randf_range(2.5, 3.0)
			if hatch:
				deck = Rect2(-w * 0.5 + side * 0.3, -(r + 0.16), w, 2.0 * r + 0.16 + HOLE.y + rng.randf_range(0.95, 1.2))
			else:
				deck = Rect2(-w * 0.5 + side * rng.randf_range(0.0, 0.6), r + 0.12, w, rng.randf_range(2.3, 2.8))
			cabin = deck
			door_x = deck.get_center().x + rng.randf_range(-0.5, 0.5) * (w - DOOR - 0.6)
			d["ladder"] = {"type": "rope" if rng.randf() < 0.25 else "wood", "x": door_x, "z": deck.end.y}
			d["walls_of"] = ["scrap", "ply", "scrap", "metal", "boards"][rng.randi() % 5]
			d.roof = {"type": "shed", "rise": rng.randf_range(0.30, 0.55), "along": "z"}
			if kind == "ruin":
				d.age = 1.0
				d.walls_of = "boards"
		"round":
			var big := maxf(rng.randf_range(2.10, 2.35), r + 1.75)
			var poly := PackedVector2Array()
			for q in 8:
				poly.append(Vector2.from_angle(TAU * (0.3125 - q / 8.0)) * big)          # from the front left
			d["poly"] = poly
			var flat := big * cos(PI / 8.0)
			deck = Rect2(-flat, -flat, 2.0 * flat, 2.0 * flat)
			cabin = deck
			d["porch"] = Rect2(-0.70, flat - 0.02, 1.40, 1.05)
			d["ladder"] = {"type": "wood" if rng.randf() < 0.7 else "rope", "x": 0.0, "z": flat + 1.03}
			d["walls_of"] = ["boards", "lap", "boards"][rng.randi() % 3]
			d.roof = {"type": "cone", "rise": rng.randf_range(1.0, 1.4), "along": "z"}
			d.rails = ["pickets", "branches"][rng.randi() % 2]
		"nest":
			var w := rng.randf_range(2.35, 2.75)
			deck = Rect2(-w * 0.5 + side * 0.25, -(r + rng.randf_range(0.25, 0.5)), w, 0.0)
			deck.end.y = r + rng.randf_range(1.5, 1.8)
			d["ladder"] = {"type": "rope" if rng.randf() < 0.6 else "wood", "x": deck.get_center().x + rng.randf_range(-0.5, 0.5) * (w - 1.3), "z": deck.end.y}
			d.rails = ["rope", "branches", "planks", "cross"][rng.randi() % 4]
			d["walls_of"] = "boards"
			if rng.randf() < 0.3:
				d.roof = {"type": "tarp", "rise": 0.35, "along": "x"}
		"blind":
			var w := rng.randf_range(1.85, 2.15)
			deck = Rect2(-w * 0.5, r + 0.15, w, rng.randf_range(1.85, 2.15))
			cabin = deck
			d["ladder"] = {"type": "wood", "x": 0.0, "z": deck.end.y}
			d["walls_of"] = "camo"
			d.roof = {"type": "shed", "rise": 0.22, "along": "z"}
	# The eaves hang lower than the walls are high, and there is to be room for a head under them.
	if d.roof.type == "gable":
		d.high += d.roof.rise * OVER / ((cabin.size.x if d.roof.along == "z" else cabin.size.y) * 0.5)
	elif d.roof.type == "cone":
		d.high += d.roof.rise * OVER / (deck.size.x * 0.5)
	d["deck"] = deck
	if not d.has("poly"):
		d["poly"] = _outline(deck)
	if hatch:
		d["ladder"] = {"type": "trunk", "x": 0.0, "z": r + 0.04}
		d["hatch"] = Rect2(-HOLE.x * 0.5, r + 0.03, HOLE.x, HOLE.y)
	if cabin.has_area():
		d["cabin"] = cabin
		var ring: PackedVector2Array = d.poly if kind == "round" else _outline(cabin)
		for q in ring.size():
			d.walls.append({"a": ring[q], "b": ring[(q + 1) % ring.size()], "holes": []})
		_open(d, 0 if not hatch else -1, door_x, rng)
	# Where the tree doesn't hold it up, posts do.
	if kind == "round":
		for q in 4:
			d.posts.append(Vector2.from_angle(PI * 0.25 + q * PI * 0.5) * (deck.size.x * 0.5 - 0.10))
		if high > 2.6:
			d.posts.append_array([Vector2(-0.62, d.ladder.z - 0.08), Vector2(0.62, d.ladder.z - 0.08)])
	else:
		for q: Vector2 in _outline(deck.grow(-0.07)):
			if q.length() > r + 0.75 or kind == "blind":
				d.posts.append(q)
	return d


## A floor whose corner the tree goes through: on its left if side > 0.
static func _corner(side: float, off: float, w: float, z0: float, deep: float) -> Rect2:
	return Rect2(-off if side > 0.0 else off - w, z0, w, deep)


## Its corners, from the front left against the clock as seen from above: every wall runs to the right for somebody outside.
static func _outline(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([Vector2(r.position.x, r.end.y), r.end, Vector2(r.end.x, r.position.y), r.position])


## Doors and windows. The first wall is the front.
static func _open(d: Dictionary, door: int, door_x: float, rng: RandomNumberGenerator) -> void:
	for n in d.walls.size():
		var w: Dictionary = d.walls[n]
		var long: float = (w.a as Vector2).distance_to(w.b)
		var way: Vector2 = ((w.b as Vector2) - (w.a as Vector2)) / long
		var from := 0.0
		if n == door:
			var t := clampf((Vector2(door_x, (w.a as Vector2).y) - w.a).dot(way), DOOR * 0.5 + 0.16, long - DOOR * 0.5 - 0.16)
			w.holes.append({"t0": t - DOOR * 0.5, "t1": t + DOOR * 0.5, "y0": 0.0, "y1": DOOR_HIGH, "door": true})
			from = t + DOOR * 0.5 + 0.2 if t < long * 0.5 else 0.0
			long = long if t < long * 0.5 else t - DOOR * 0.5 - 0.2
		var room := long - from
		if d.kind == "blind":
			if n != door:
				w.holes.append({"t0": 0.18, "t1": long - 0.18, "y0": 1.02, "y1": 1.42, "door": false})
			continue
		var wide := rng.randf_range(0.50, 0.85)
		if room < wide + 0.40 or rng.randf() < 0.22:
			continue
		var t := from + room * 0.5 + rng.randf_range(-0.3, 0.3) * (room - wide - 0.4)
		# Not where the trunk goes up right behind it.
		var mid: Vector2 = (w.a as Vector2) + way * t
		if mid.length() < float(d.r) + 0.5:
			continue
		var low := rng.randf_range(0.82, 1.0)
		w.holes.append({"t0": t - wide * 0.5, "t1": t + wide * 0.5, "y0": low, "y1": minf(low + rng.randf_range(0.5, 0.75), 1.78), "door": false})


## How high the underside of the roof is over the floor.
static func under_roof(d: Dictionary, p: Vector2) -> float:
	var c: Rect2 = d.get("cabin", d.deck)
	var rise: float = d.roof.rise
	match String(d.roof.type):
		"gable":
			var f := absf(p.x - c.get_center().x) / (c.size.x * 0.5) if d.roof.along == "z" else absf(p.y - c.get_center().y) / (c.size.y * 0.5)
			return float(d.high) + rise * (1.0 - f)
		"shed":
			return float(d.high) - 0.05 + rise * (p.y - c.position.y) / c.size.y
	return d.high


## What it takes up on the ground.
static func claims(d: Dictionary) -> Array:
	var out := [(d.deck as Rect2).grow(0.45)]
	var l: Dictionary = d.ladder
	if l.type == "stairs":
		out.append(Rect2(l.x - 0.6, l.z, 1.2, float(d.floor) * TreeHouseKit.FLIGHT + 1.0))
	elif l.type != "trunk":
		out.append(Rect2(l.x - 0.6, l.z - 0.5, 1.2, 1.7))
	if d.slide != 0:
		var x: float = d.deck.end.x if d.slide > 0 else d.deck.position.x
		var far := float(d.floor) * TreeHouseKit.SLIDE + 1.2
		out.append(Rect2(x if d.slide > 0 else x - far, slide_z(d) - 0.5, far, 1.0))
	return out


## The middle of a slide: of the porch.
static func slide_z(d: Dictionary) -> float:
	return ((d.cabin as Rect2).end.y + (d.deck as Rect2).end.y) * 0.5


## Where there can't be any limbs.
static func room_for(d: Dictionary) -> Array:
	var f: float = d.floor
	var deck: Rect2 = d.deck
	var up: float = 2.1
	if d.has("cabin"):
		var c := (d.cabin as Rect2).grow(0.32)
		var top := float(d.high) + float(d.roof.rise) + 0.12
		up = top if d.kind in ["shack", "ruin", "blind", "round"] else 2.1
		if up < top:
			return _boxes(d, up) + [_box(c, f - 0.2, f + top)]
	elif d.roof.type == "tarp":
		up = float(d.high) + 0.5
	return _boxes(d, up) if deck.has_area() else []


static func _boxes(d: Dictionary, up: float) -> Array:
	var f: float = d.floor
	var out := [_box((d.deck as Rect2).grow(0.25), f - 0.25, f + up)]
	for r: Rect2 in claims(d).slice(1):
		out.append(_box(r, 0.0, f + 2.0))
	return out


static func _box(r: Rect2, y0: float, y1: float) -> AABB:
	return AABB(Vector3(r.position.x, y0, r.position.y), Vector3(r.size.x, y1 - y0, r.size.y))


# ------------------------------------------------------------------ in the world

const VIEW := 420.0              ## the house itself
const FINE := 45.0               ## what is in it, and small parts
const TREE := 150.0              ## up to here its tree is a model, then a picture

## Puts what TreeHouseKit.build() made into a tile's node.
static func show(node: Node3D, h: Dictionary) -> void:
	var hold := Node3D.new()
	hold.name = "TreeHouse"
	hold.add_to_group("tree_houses")
	node.add_child(hold)
	for part: String in ["main", "fine", "shadow"]:
		if h[part] == null:
			continue
		var mi := MeshInstance3D.new()
		mi.name = part.capitalize()
		mi.mesh = h[part]
		mi.material_override = WorldAssets.furniture_shadow_material() if part == "shadow" else WorldAssets.mcfatface_material()
		mi.visibility_range_end = VIEW if part == "main" else FINE
		if part != "main":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hold.add_child(mi)
	for part: String in h.shapes:
		var body := StaticBody3D.new()
		body.name = "TreeHouse_" + part
		body.collision_layer = FenceKit.OPEN_LAYER if part == "rails" else FenceKit.SOLID_LAYER
		body.collision_mask = 0
		if part == "boards":
			body.add_to_group("boards")
		elif part == "rails":
			body.add_to_group("fences")
		var cs := CollisionShape3D.new()
		cs.shape = h.shapes[part]
		body.add_child(cs)
		hold.add_child(body)
	# Its tree: always the model nearby. The shadow comes from the picture, as with all trees.
	var tree := MeshInstance3D.new()
	tree.name = "Tree"
	tree.mesh = h.tree.mesh
	tree.transform = h.tree.at
	tree.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tree.visibility_range_end = TREE
	tree.add_to_group("tree_pictures")           # not a small thing: its picture takes over there
	tree.set_instance_shader_parameter("own", h.tree.own)
	hold.add_child(tree)
	var wood := TreeModels.solid_body(TreeModels.shapes(h.tree.wood))
	if wood != null:
		tree.add_child(wood)
	for far: bool in [false, true]:
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Far" if far else "Shade"
		mmi.multimesh = h.tree.picture
		mmi.visibility_range_end = WorldStreamer.TREE_VIEW
		mmi.add_to_group("tree_pictures")
		if far:
			mmi.visibility_range_begin = TREE
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		hold.add_child(mmi)
	if h.has("lid"):
		var hinge := Node3D.new()
		hinge.position = h.lid.at
		hinge.set_meta("way", h.lid.way)
		var lid := MeshInstance3D.new()
		lid.mesh = h.lid.mesh
		lid.material_override = WorldAssets.mcfatface_material()
		hinge.add_child(lid)
		var turned := Node3D.new()
		turned.transform = h.at
		turned.add_child(hinge)
		hold.add_child(turned)
		h["hinge"] = hinge
	for s: Dictionary in h.signs:
		var label := Label3D.new()
		label.text = s.text
		label.font_size = s.size
		label.pixel_size = 0.00635                 # 48 pixels per foot, like all textures (tools/texel.py)
		label.outline_size = 0
		label.modulate = s.color
		label.shaded = true
		label.double_sided = false
		label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		label.visibility_range_end = FINE
		label.transform = s.at
		hold.add_child(label)


## The ladders of a tile's tree houses near a place in it, as WorldStreamer.ladders_near() has them.
static func ladders_near(list: Array, here: Vector2, reach: float, node: Node3D) -> Array:
	var out := []
	for h: Dictionary in list:
		if h.has("way") and here.distance_to(h.way.body) < reach:
			out.append({"id": h.id, "l": h.way, "node": node, "lid": h.get("hinge")})
	return out
