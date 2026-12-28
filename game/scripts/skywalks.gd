class_name Skywalks
extends RefCounted
## Bridges between buildings over a street, and tall buildings in their real shape. The map has a skywalk as a small house
## that stands on the street, and a block with a tower on it as one building of one height. res://data/skywalks.json
## (tools/skywalks.py, from laser scans) says what is really there; prepare() puts that in the place of the map's building.
## A skywalk stays a building, with "sky": "walk", "plain" (no windows) or "canopy". Its "b" is its underside. It has no
## inside, and nothing on the ground knows of it: InteriorBuilder.building_grid() leaves it out.

const PATH := "res://data/skywalks.json"
const SLAB := 0.35               ## from its underside to its floor

static var _tiles := {}
static var _read := false
static var _lock := Mutex.new()


static func on_tile(i: int, j: int) -> Array:
	_lock.lock()
	if not _read:
		_read = true
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if data is Dictionary:
			_tiles = data.tiles
	_lock.unlock()
	return _tiles.get("%d_%d" % [i, j], [])


## Before anything looks at the tile's buildings.
static func prepare(t: Dictionary) -> void:
	if t.has("sky") or t.get("open_water", false):
		return
	t["sky"] = true
	var buildings: Array = t.vec.get("buildings", [])
	var here := on_tile(t.i, t.j)
	# Real buildings that are put together from wings of their own (see Hospital) stay as they are on the map until then.
	var kept := {}
	if not here.is_empty():
		for e: Array in Hospital.on_tile(Vector2i(t.i, t.j)):
			var at: Array = e[0].bld[e[1]].at
			kept[McFatface._building_at(buildings, Hospital._local(t, e[0], Vector2(at[0], at[1])))] = true
	for e: Dictionary in here:
		var bi := _at(buildings, Vector2(e.at[0], e.at[1]))
		if bi < 0 or kept.has(bi) or buildings[bi].has("stadium") or buildings[bi].has("venue"):
			continue  # (Stadium has its own, better shape for it.)
		var old: Dictionary = buildings[bi]
		var made := []
		for n: Dictionary in e.new:
			made.append({"o": n.o, "i": [], "c": old.c, "b": old.b, "t": maxf(float(n.t), float(old.b) + 3.0), "r": _roof(n.o)})
		for d: Dictionary in e.decks:
			made.append({"o": d.o, "i": [], "c": "bridge", "b": float(d.z0), "t": float(d.z1), "r": _roof(d.o), "sky": d.k})
		if made.is_empty():
			continue
		_connect(t, made, e.get("ways", []), "%s_%d" % [old.c, bi])
		buildings[bi] = made[0]
		buildings.append_array(made.slice(1))


## Openings on the ground floor between pieces of a building, for towers that stand in the middle of it. The pieces that
## have some get a "ways": {"id", "fl": the floor, the same in all of them, "to": [{"at", "w", "to": id, "first"}, ...]}.
static func _connect(t: Dictionary, made: Array, ways: Array, id: String) -> void:
	if ways.is_empty():
		return
	var group := range(made.size())
	for w: Array in ways:
		var from: int = group[int(w[1])]
		var to: int = group[int(w[0])]
		group = group.map(func(g): return from if g == to else g)
		for n in 2:
			var b: Dictionary = made[int(w[n])]
			if not b.has("ways"):
				b["ways"] = {"id": "%s_%d" % [id, int(w[n])], "to": []}
			b.ways.to.append({"at": Vector2(w[2], w[3]), "w": float(w[4]), "to": "%s_%d" % [id, int(w[1 - n])], "first": n == 0})
	for k in made.size():
		if not made[k].has("ways"):
			continue
		var fl := -INF
		for o in made.size():
			if group[o] == group[k]:
				fl = maxf(fl, InteriorBuilder.floor_level(InteriorBuilder._ring(made[o]), t))
		made[k].ways["fl"] = fl


## The openings of piece b (building bi) as InteriorBuilder and Passages want them, like those of Hospital.
static func links(b: Dictionary, t: Dictionary, ring: PackedVector2Array, area: float, bi: int) -> Array:
	if not t.has("sky_ids"):
		t["sky_ids"] = {}
	t.sky_ids[b.ways.id] = bi
	var o := []
	for p in ring:
		o.append_array([p.x, p.y])
	var out := []
	for l: Dictionary in b.ways.to:
		var hit := Hospital._on_wall(o, l.at)
		var q: int = hit[0]
		var a := ring[q]
		var e := (ring[(q + 1) % ring.size()] - a).normalized()
		out.append({"q": q, "s": float(hit[1]) - l.w * 0.5, "w": l.w, "e": e, "in": Vector2(-e.y, e.x) if area > 0.0 else Vector2(e.y, -e.x),
			"c": a + e * float(hit[1]), "k": 0, "n": 1, "first": l.first, "to": l.to, "tile": Vector2i(t.i, t.j)})
	return out


## The building at p. (McFatface has one that is faster and doesn't look at buildings larger than 150 m.)
static func _at(buildings: Array, p: Vector2) -> int:
	for bi in buildings.size():
		var o: Array = buildings[bi].o
		if o.size() < 6 or absf(float(o[0]) - p.x) > 700.0 or absf(float(o[1]) - p.y) > 700.0:
			continue
		if Geometry2D.is_point_in_polygon(p, InteriorBuilder._ring(buildings[bi])):
			return bi
	return -1


static func _roof(o: Array) -> Array:
	var ring := InteriorBuilder._ring({"o": o})
	var out := []
	for k in InteriorBuilder.triangles(ring):
		out.append_array([ring[k].x, ring[k].y])
	return out
