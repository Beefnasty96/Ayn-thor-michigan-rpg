class_name Airfields
extends RefCounted
## The airports of Michigan: 390 of them, from Detroit Metro to strips of grass behind a farm. Real runways, taxiways and aprons with
## what the FAA wants painted on them, lights, signs and windsocks, and parked planes (tools/airfields.py works out the lot).
## This is the plan of a tile and the list for the address search; AirfieldExterior makes the meshes, PlaneKit and AirfieldKit the
## models. The buildings are Airports.
## The same in every game; safe on worker threads.

const DIR := "res://data/airfields"
const REGION := 8
const TILE := MapTileBuilder.TILE
const KEEP := 6                          ## files that stay in memory
const SMALL := ["g", "u"]
## Kinds of ground that a mown strip replaces: not water, streets, parking lots, or what somebody planted at a house.
const WILD := [1, 2, 3, 4, 5, 9, 11, 13, 14, 16, 18, 22, 23]
const KINDS := {"c": "airport", "g": "airfield", "s": "airstrip"}

static var all := []                     ## [code, name, city, kind, x, y, x and y of where one arrives, its angle, the runway], see the tool
static var _files := {}
static var _order := []
static var _lock := Mutex.new()


static func load_list() -> void:
	_lock.lock()
	if all.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "/index.json"))
		if d is Array:
			all = d
	_lock.unlock()


## What a tile has, or {}.
static func of(k: Vector2i) -> Dictionary:
	var r := Vector2i(floori(k.x / float(REGION)), floori(k.y / float(REGION)))
	_lock.lock()
	if not _files.has(r):
		var path := "%s/%d_%d.json" % [DIR, r.x, r.y]
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		_files[r] = d.tiles if d is Dictionary else {}
		_order.append(r)
		if _order.size() > KEEP:
			_files.erase(_order.pop_front())
	var out: Dictionary = _files[r].get("%d_%d" % [k.x, k.y], {})
	_lock.unlock()
	return out


static func way(degrees: float) -> Vector2:
	return Vector2.from_angle(deg_to_rad(degrees))


# ------------------------------------------------------------------ the plan of a tile

## Changes the ground of a decoded tile and decides what stands there. Before the ground is painted.
static func plan(t: Dictionary, near: bool) -> void:
	if t.has("airfield") or t.get("open_water", false):
		return
	var data := of(Vector2i(t.i, t.j))
	var k := Vector2i(t.i, t.j)
	Airports.clear_ways(t)
	if data.is_empty() and Airports.towers(k).is_empty() and (not near or Hospital.near(k, 0.0, Airports.SET).is_empty()):
		return
	t["airfield"] = data
	_ground(t, data.get("l", {}))
	var out := {"items": [], "pads": [], "keep": {}, "numbers": [], "names": [], "huts": []}
	t["airfield_plan"] = out
	for e: Array in data.get("t", []):
		var p := Vector2(e[1], e[2]) * 0.01
		var id := "%s/%d_%d/%d_%d" % [e[0], t.i, t.j, e[1], e[2]]
		match String(e[0]):
			"plane":
				var kind: String = PlaneKit.TYPES[int(e[4])]
				if not near and kind in PlaneKit.SMALL_ONES:
					continue
				var name := "air_%s_%d_%d" % [kind, int(e[5]) % PlaneKit.looks(kind), int(e[6]) if e.size() > 6 else 0]
				var it := Campgrounds._put(t, out, name, p, way(e[3]), id, not kind in PlaneKit.SMALL_ONES)
				if not kind in PlaneKit.SMALL_ONES:
					_on_wheels(t, it)
				it.room = "airplane"
			"sock", "bar", "cone", "papi", "localizer", "glide", "weather", "guard", "beacon":
				if not near:
					continue
				var look: int = int(e[4]) if e.size() > 4 else 0
				if e[0] == "bar":
					look = 2 if e.size() > 5 and int(e[5]) == 1 else 0 if look == 5 else 1
				var it := Campgrounds._put(t, out, "air_%s_%d" % [e[0], look], p, way(e[3]), id, true)
				it.room = "airfield"
	Airports.stand(t, out, near)


## A large plane stands level, on the highest ground under its wheels.
static func _on_wheels(t: Dictionary, it: Campgrounds.Item) -> void:
	var high := -INF
	var box := CampModels.of(it.name).box
	for z: float in [box.end.z * 0.75, 0.0, -box.end.z * 0.1]:
		for x: float in [-3.0, 0.0, 3.0]:
			var q := it.at * Vector3(x, 0.0, z)
			if q.x > 0.0 and q.z > 0.0 and q.x < TILE and q.z < TILE:
				high = maxf(high, MapTileBuilder.height_at(t, q.x, q.z))
	if high > -INF:
		it.at.origin.y = high


## The land cover: asphalt and concrete where a real runway, taxiway or apron is, mown grass beside it. The map packs have a strip of
## asphalt on every runway, also on those of grass.
static func _ground(t: Dictionary, runs: Dictionary) -> void:
	var m: int = t.m
	var lc: PackedByteArray = t.lc
	var f := m / 256.0
	var paved := PackedByteArray()
	paved.resize(256 * 256)
	for what: String in runs:
		var code: int = {"a": GroundPaint.ASPHALT, "c": GroundPaint.PAVING}.get(what, GroundPaint.LAWN) | GroundPaint.NO_VEG
		var list: Array = runs[what]
		for q in range(0, list.size(), 3):
			for c in range(int(list[q + 1]), int(list[q + 2]) if what in ["a", "c"] else 0):
				paved[int(list[q]) * 256 + c] = 1
			for r in range(int(list[q] * f), maxi(int(list[q] * f) + 1, int((list[q] + 1) * f))):
				for c in range(int(list[q + 1] * f), int(list[q + 2] * f)):
					var i := r * m + c
					var old := lc[i] & 127
					if old == GroundPaint.WATER or what == "g" and not old in WILD or what == "u" and not old in WILD and old != GroundPaint.ASPHALT:
						continue
					lc[i] = code
	t.lc = lc
	t["airfield_paved"] = paved


## Is this a runway, a taxiway or an apron? Nobody parks a car there.
static func on_pavement(t: Dictionary, p: Vector2) -> bool:
	if not t.has("airfield_paved") or p.x < 0.0 or p.y < 0.0 or p.x >= Hospital.TILE or p.y >= Hospital.TILE:
		return false
	return t.airfield_paved[int(p.y / Hospital.TILE * 256.0) * 256 + int(p.x / Hospital.TILE * 256.0)] == 1


## The fence round it, for FenceKit.
static func enclose(t: Dictionary, yards: Dictionary) -> void:
	for f: Array in t.get("airfield", {}).get("f", []):
		var pts := PackedVector2Array()
		for q in range(1, f.size(), 2):
			pts.append(Vector2(f[q], f[q + 1]) * 0.01)
		var razor := int(f[0]) == 1
		yards.runs.append({"kind": FenceKit.RAZOR if razor else FenceKit.CHAIN, "high": 3.0 if razor else 2.1, "tint": Color(0.62, 0.64, 0.65), "pts": pts})


## Nothing is planted here, and no fence, shed or tree house of a yard stands here.
static func covers(t: Dictionary, p: Vector2) -> bool:
	return Campgrounds.crowds(t.get("airfield_plan", {}).get("keep", {}), p, 0.5)


# ------------------------------------------------------------------ finding them

## By name or code, for the search of AddressBook, in the same form: the big ones first.
static func find(words: PackedStringArray, here: Vector2) -> Array:
	load_list()
	var out := []
	var telling := Array(words).filter(func(w: String) -> bool: return not w in ["airport", "airfield", "airstrip", "field", "the"])
	if telling.is_empty():
		telling = Array(words)
	for a: Array in all:
		if String(a[1]) == "":
			continue
		var own := (String(a[1]) + " " + String(a[2])).to_lower().replace("-", " ").replace("/", " ").replace("'", "").replace(".", "").split(" ", false)
		own.append(String(a[0]).to_lower())
		if not telling.all(func(w: String) -> bool: return Array(own).any(func(o: String) -> bool: return o.begins_with(w.replace("'", "")))):
			continue
		var w := Vector2(a[6], a[7])
		var k := Vector2i((w / TILE).floor())
		out.append({"title": a[1], "place": "%s%s" % [a[2], (", " if a[2] != "" else "") + String(a[0]) if a[0] != "" else ""], "note": KINDS[a[3]], "w": w, "k": k, "at": Vector2(w.x - k.x * TILE, (k.y + 1) * TILE - w.y), "flags": AddressBook.NO_BUILDING,
			"look": way(a[8]), "rank": w.distance_to(here) + {"c": 0.0, "g": 200000.0, "s": 600000.0}[a[3]] - (1e6 if telling.has(String(a[0]).to_lower()) else 0.0)})
	out.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.rank < q.rank)
	return out
