class_name MapCatalog
extends Node
## Knows where every 1 km tile of Michigan comes from:
##   * downloaded 32 x 32 km map packs in user://map4/packs (the whole state, from the
##     GitHub "map-data" release), fetched on demand as the player travels;
##   * the Traverse City pilot built into the game (res://data), so it works offline.
## Thread-safe for reads from the streamer's worker threads.

signal pack_ready(region: Vector2i)
signal index_updated

const INDEX_URL := "https://github.com/Beefnasty96/Ayn-thor-michigan-rpg/releases/download/map-data-v4/index.json"
const PACK_URL := "https://github.com/Beefnasty96/Ayn-thor-michigan-rpg/releases/download/map-data-v4/"
const MAP_DIR := "user://map4"
const PACK_DIR := "user://map4/packs"
const REGION := 32

enum { NONE, TILE, WATER, NEED_PACK }

var builtin_root := "res://data"
var builtin_world: Dictionary = {}
var _builtin := {}            ## Vector2i -> true
var _builtin_water := {}      ## Vector2i -> level of open water tiles
var _index: Dictionary = {}   ## parsed index.json
var _index_packs := {}        ## Vector2i(region) -> pack entry
var _regions := {}            ## Vector2i(region) -> {"path", "tiles": {}, "water": {}, "level", "geo"}
var _mutex := Mutex.new()

## Downloads: one at a time, nearest first.
var _queue: Array[Vector2i] = []
var far_packs: Array[Vector2i] = []      ## for the land miles away (DistantLand), once nothing nearer is missing
var _http: HTTPRequest
var _current := Vector2i(-1, -1)
var _index_http: HTTPRequest
var download_error := ""

const RIM := 90.0             ## how much of the tiles around a tile knows, see around()
var _rims := {}               ## Vector2i -> {"roads", "buildings"} near the tile's edges


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(PACK_DIR)
	_remove_old_map()
	var text := FileAccess.get_file_as_string(builtin_root + "/world.json")
	if text != "":
		builtin_world = JSON.parse_string(text)
		for t in builtin_world.get("tiles", []):
			_builtin[Vector2i(int(t[0]), int(t[1]))] = true
		for t in builtin_world.get("water", []):
			_builtin_water[Vector2i(int(t[0]), int(t[1]))] = float(t[2])
	_load_index(FileAccess.get_file_as_string(MAP_DIR + "/index.json"))
	for f in DirAccess.get_files_at(PACK_DIR):
		if f.ends_with(".zip"):
			_open_pack(PACK_DIR + "/" + f)
	_http = HTTPRequest.new()
	_http.use_threads = true
	_http.download_chunk_size = 1 << 20
	_http.request_completed.connect(_on_pack_done)
	add_child(_http)
	_index_http = HTTPRequest.new()
	_index_http.request_completed.connect(_on_index_done)
	add_child(_index_http)
	_index_http.request(INDEX_URL)


## Packs of earlier map versions are never read again: free their space.
static func _remove_old_map() -> void:
	for dir in ["user://map/packs", "user://map", "user://map2/packs", "user://map2", "user://map3/packs", "user://map3"]:
		if not DirAccess.dir_exists_absolute(dir):
			continue
		for f in DirAccess.get_files_at(dir):
			if f.get_extension() in ["zip", "part", "json"]:
				DirAccess.remove_absolute(dir + "/" + f)
		DirAccess.remove_absolute(dir)


static func region_of(k: Vector2i) -> Vector2i:
	return Vector2i(floori(k.x / float(REGION)), floori(k.y / float(REGION)))


func has_full_map() -> bool:
	return not _index_packs.is_empty()


func status(k: Vector2i) -> int:
	if _builtin.has(k):
		return TILE
	if _builtin_water.has(k):
		return WATER
	var r := region_of(k)
	_mutex.lock()
	var reg: Dictionary = _regions.get(r, {})
	var known_pack := _index_packs.has(r)
	_mutex.unlock()
	if not reg.is_empty():
		if reg.tiles.has(k):
			return TILE
		if reg.water.has(k):
			return WATER
		return NONE
	return NEED_PACK if known_pack else NONE


func water_level(k: Vector2i) -> float:
	if _builtin_water.has(k):
		return _builtin_water[k]
	_mutex.lock()
	var reg: Dictionary = _regions.get(region_of(k), {})
	_mutex.unlock()
	if reg.is_empty():
		return 176.4
	return reg.water.get(k, reg.level)


## Local lon/lat approximation for the HUD, accurate within a region.
func geo_for(k: Vector2i) -> Dictionary:
	var r := region_of(k)
	_mutex.lock()
	var reg: Dictionary = _regions.get(r, {})
	var entry: Dictionary = _index_packs.get(r, {})
	_mutex.unlock()
	if reg.has("geo"):
		return reg.geo
	if entry.get("geo") is Dictionary:
		return entry.geo
	return builtin_world.get("geo", {})


static func _apply_geo(g: Dictionary, p: Vector2) -> Vector2:
	var dx := p.x - float(g.x0)
	var dy := p.y - float(g.y0)
	return Vector2(float(g.lon0) + float(g.dlon_dx) * dx + float(g.dlon_dy) * dy,
		float(g.lat0) + float(g.dlat_dx) * dx + float(g.dlat_dy) * dy)


static func _invert_geo(g: Dictionary, ll: Vector2) -> Vector2:
	var a := float(g.dlon_dx)
	var b := float(g.dlon_dy)
	var c := float(g.dlat_dx)
	var d := float(g.dlat_dy)
	var dl := ll.x - float(g.lon0)
	var dp := ll.y - float(g.lat0)
	var det := a * d - b * c
	return Vector2(float(g.x0) + (d * dl - b * dp) / det, float(g.y0) + (-c * dl + a * dp) / det)


func world_to_lonlat(p: Vector2) -> Vector2:
	return _apply_geo(geo_for(Vector2i(floori(p.x / 1000.0), floori(p.y / 1000.0))), p)


## lon/lat -> world meters: start from any linearisation, then refine with the one of
## the region the point falls in (each is exact to a few meters inside its region).
func lonlat_to_world(ll: Vector2) -> Vector2:
	var best: Dictionary = builtin_world.get("geo", {})
	var best_d := INF
	if not best.is_empty():
		best_d = ll.distance_squared_to(Vector2(float(best.lon0), float(best.lat0)))
	_mutex.lock()
	for e in _index_packs.values():
		var g = e.get("geo")
		if g is Dictionary:
			var d := ll.distance_squared_to(Vector2(float(g.lon0), float(g.lat0)))
			if d < best_d:
				best_d = d
				best = g
	_mutex.unlock()
	var p := _invert_geo(best, ll)
	for _i in 2:
		var g := geo_for(Vector2i(floori(p.x / 1000.0), floori(p.y / 1000.0)))
		if g.is_empty() or g == builtin_world.get("geo", {}):
			break
		p = _invert_geo(g, ll)
	return p


## Raw bytes of a tile: {"bin": PackedByteArray, "json": String} or {} if unavailable.
## Called from worker threads.
func read_tile(k: Vector2i) -> Dictionary:
	var name := "%d_%d" % [k.x, k.y]
	if _builtin.has(k):
		var bin_path := "%s/tiles/%s.bin" % [builtin_root, name]
		if FileAccess.file_exists(bin_path):
			return {"bin": FileAccess.get_file_as_bytes(bin_path),
				"json": FileAccess.get_file_as_string("%s/tiles/%s.json" % [builtin_root, name])}
	_mutex.lock()
	var reg: Dictionary = _regions.get(region_of(k), {})
	_mutex.unlock()
	if not reg.is_empty() and reg.tiles.has(k):
		var z := ZIPReader.new()
		if z.open(reg.path) == OK:
			var out := {"bin": z.read_file("tiles/%s.bin" % name),
				"json": z.read_file("tiles/%s.json" % name).get_string_from_utf8()}
			z.close()
			return out
	return {}


## Roads and buildings within RIM meters outside of tile k, in its coordinates, so that streets and yards
## go on from tile to tile. Worker threads. {"roads": as in the tiles but "pts" for "p", "buildings":
## [{"c": class, "ring"}]}. Tiles that aren't downloaded yet are left out.
func around(k: Vector2i) -> Dictionary:
	var out := {"roads": [], "buildings": []}
	var box := Rect2(0, 0, 1000, 1000).grow(RIM)
	for dj in range(-1, 2):
		for di in range(-1, 2):
			if di == 0 and dj == 0:
				continue
			var rim := _rim(k + Vector2i(di, dj))
			var by := Vector2(di, -dj) * 1000.0
			for r: Dictionary in rim.roads:
				if box.intersects(Rect2(r.box.position + by, r.box.size)):
					var near := r.duplicate()
					near.pts = Transform2D(0.0, by) * (r.pts as PackedVector2Array)
					out.roads.append(near)
			for b: Dictionary in rim.buildings:
				if box.has_point(b.ring[0] + by):
					out.buildings.append({"c": b.c, "ring": Transform2D(0.0, by) * (b.ring as PackedVector2Array)})
	return out


func _rim(k: Vector2i) -> Dictionary:
	_mutex.lock()
	var known: Dictionary = _rims.get(k, {})
	_mutex.unlock()
	if not known.is_empty():
		return known
	var out := {"roads": [], "buildings": []}
	var raw := read_tile(k) if status(k) == TILE else {}
	var vec: Variant = JSON.parse_string(raw.json) if not raw.is_empty() else null
	if vec is Dictionary:
		var inner := Rect2(0, 0, 1000, 1000).grow(-RIM)
		for r: Dictionary in vec.get("roads", []):
			if String(r.c).begins_with("water_"):
				continue
			# Only the stretches near an edge.
			var p: Array = r.p
			var run := PackedVector2Array()
			var z := PackedFloat32Array()
			var near := false
			for q in range(0, p.size(), 3):
				var at := Vector2(p[q], p[q + 1])
				var deep := inner.has_point(at)
				near = near or not deep
				run.append(at)
				z.append(p[q + 2])
				if deep or q + 3 >= p.size():
					if near and run.size() > 1:
						var part := {"c": r.c, "w": r.w, "pts": run, "z": z, "box": Rect2(run[0], Vector2.ZERO)}
						for e in run:
							part.box = part.box.expand(e)
						for more: String in ["br", "sw", "ow", "lk", "lm", "n"]:
							if r.has(more):
								part[more] = r[more]
						out.roads.append(part)
					run = PackedVector2Array([at])
					z = PackedFloat32Array([p[q + 2]])
					near = false
		for b: Dictionary in vec.get("buildings", []):
			if b.o.size() >= 6 and not inner.has_point(Vector2(b.o[0], b.o[1])):
				out.buildings.append({"c": b.c, "ring": InteriorBuilder._ring(b)})
	if status(k) != NEED_PACK:
		_mutex.lock()
		if _rims.size() > 90:
			_rims.clear()
		_rims[k] = out
		_mutex.unlock()
	return out


# ------------------------------------------------------------------ downloads

## Ask for a region's pack. Nearer requests should be made first each frame.
func request_pack(r: Vector2i) -> void:
	if _regions.has(r) or r == _current or r in _queue or not _index_packs.has(r):
		return
	_queue.append(r)
	_pump()


## The packs that only the distant land needs now, the nearest first. Those that it wanted before are forgotten.
func want_far(regions: Array) -> void:
	far_packs.assign(regions.filter(func(r): return not _regions.has(r) and r != _current and not r in _queue))
	_pump()


func clear_queue_except(keep: Array) -> void:
	_queue = _queue.filter(func(r): return r in keep)


func download_progress() -> Dictionary:
	if _current == Vector2i(-1, -1):
		return {}
	var total: int = _index_packs[_current].bytes
	return {"region": _current, "done": _http.get_downloaded_bytes(), "total": total,
		"queued": _queue.size() + far_packs.size()}


func _pump() -> void:
	if _current != Vector2i(-1, -1) or _queue.is_empty() and (far_packs.is_empty() or download_error != ""):
		return
	_current = _queue.pop_front() if not _queue.is_empty() else far_packs.pop_front()
	var entry: Dictionary = _index_packs[_current]
	_http.download_file = PACK_DIR + "/" + entry.file + ".part"
	var err := _http.request(PACK_URL + entry.file)
	if err != OK:
		download_error = "Download failed to start (%d)" % err
		_current = Vector2i(-1, -1)


func _on_pack_done(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	var r := _current
	_current = Vector2i(-1, -1)
	var entry: Dictionary = _index_packs.get(r, {})
	var part := PACK_DIR + "/" + str(entry.get("file", "x")) + ".part"
	var final := PACK_DIR + "/" + str(entry.get("file", "x"))
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		DirAccess.rename_absolute(part, final)
		if _open_pack(final):
			download_error = ""
			pack_ready.emit(r)
	else:
		DirAccess.remove_absolute(part)
		download_error = "Map download failed (result %d, HTTP %d). Check Wi-Fi." % [result, code]
		# Try again later instead of hammering the server.
		get_tree().create_timer(10.0).timeout.connect(func(): request_pack(r))
	_pump()


func _open_pack(path: String) -> bool:
	var z := ZIPReader.new()
	if z.open(path) != OK:
		DirAccess.remove_absolute(path)
		return false
	var meta = JSON.parse_string(z.read_file("region.json").get_string_from_utf8())
	z.close()
	if not meta is Dictionary:
		DirAccess.remove_absolute(path)
		return false
	var tiles := {}
	for t in meta.tiles:
		tiles[Vector2i(int(t[0]), int(t[1]))] = true
	var level := float(meta.water_level)
	var water := {}  ## Vector2i -> water level (m); each open-water tile knows its lake
	for t in meta.water:
		water[Vector2i(int(t[0]), int(t[1]))] = float(t[2]) if t.size() > 2 else level
	var info := {"path": path, "tiles": tiles, "water": water, "level": level}
	if meta.has("geo"):
		info["geo"] = meta.geo
	_mutex.lock()
	_regions[Vector2i(int(meta.region[0]), int(meta.region[1]))] = info
	_mutex.unlock()
	return true


func _load_index(text: String) -> void:
	if text == "":
		return
	var idx = JSON.parse_string(text)
	if not idx is Dictionary or not idx.has("packs"):
		return
	_index = idx
	var packs := {}
	for p in idx.packs:
		packs[Vector2i(int(p.r[0]), int(p.r[1]))] = p
	_mutex.lock()
	_index_packs = packs
	_mutex.unlock()
	index_updated.emit()


func _on_index_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		return  # Offline or no map release yet: keep the cached index / built-in pilot.
	var text := body.get_string_from_utf8()
	var f := FileAccess.open(MAP_DIR + "/index.json", FileAccess.WRITE)
	if f:
		f.store_string(text)
		f.close()
	_load_index(text)
