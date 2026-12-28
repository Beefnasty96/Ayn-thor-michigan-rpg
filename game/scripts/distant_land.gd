class_name DistantLand
extends Node3D
## The land beyond the tiles of WorldStreamer, up to 10 miles away: for every tile one small mesh with everything in it, ground,
## water and the bigger buildings, all in plain colors. So a tile is one draw call without a texture, and nothing of its map
## data stays in memory. Nobody can walk here: the rest of the game only knows the tiles of WorldStreamer.

const TILE := WorldStreamer.TILE
const MAX_JOBS := 2
const EVERY := 0.25                  ## seconds between two looks around
const COARSE := 8000.0               ## meters: from here on half as many points and only what is really big
const SLACK := 700.0                 ## tiles stay until they are this much too far away, or on the wrong side of COARSE
const FINE_CELLS := 32
const COARSE_CELLS := 16
const WATER := [Color(0.10, 0.33, 0.40), Color(0.11, 0.27, 0.33), Color(0.17, 0.24, 0.20), Color(0.20, 0.24, 0.19)]      ## as in water.gdshader
const SKY_IN_WATER := Color(0.071, 0.172, 0.268)
const WALLS := [Color(0.62, 0.36, 0.28), Color(0.74, 0.70, 0.62), Color(0.80, 0.79, 0.76), Color(0.56, 0.54, 0.51), Color(0.66, 0.50, 0.38)]
const ROOFS := [Color(0.40, 0.39, 0.38), Color(0.55, 0.54, 0.52), Color(0.33, 0.31, 0.30)]

var world: WorldStreamer
var _tiles := {}                     ## Vector2i -> {"node" (null: nothing there), "coarse"}
var _tasks := {}                     ## Vector2i -> task
var _done: Array = []
var _mutex := Mutex.new()
var _queue: Array = []               ## [distance, tile, coarse], the nearest last
var _wait := 0.0
var _origin := Vector2.INF
var _material: ShaderMaterial


func setup(streamer: WorldStreamer) -> void:
	world = streamer
	_material = ShaderMaterial.new()
	_material.shader = load("res://shaders/distant.gdshader")
	world.origin_shifted.connect(func(_by): _place_all())


func busy() -> bool:
	return not _tasks.is_empty() or not _queue.is_empty()


func count() -> int:
	return _tiles.size()


## Look around at once, not in a moment.
func hurry() -> void:
	_wait = 0.0


func update(delta: float) -> void:
	if _origin != world.origin:
		_place_all()
	_collect()
	_wait -= delta
	if _wait <= 0.0:
		_look()
		_wait = EVERY
	# The land around the player comes first.
	while _tasks.size() < MAX_JOBS and not _queue.is_empty() and world.pending_count() == 0:
		var next: Array = _queue.pop_back()
		_start(next[1], next[2])


func _look() -> void:
	var here := world.to_world(world.target.global_position)
	for k: Vector2i in _tiles.keys():
		var d := WorldStreamer.away(k, here)
		if d > world.see + SLACK or world.see <= world.own_reach() or d < world.own_reach() - SLACK:
			_drop(k)
		elif _tiles[k].node != null:
			_tiles[k].node.visible = not world.is_loaded(k)
	_queue.clear()
	world.catalog.far_packs.clear()
	if world.see <= world.own_reach():
		return
	var c := world.tile_of(here)
	var n := ceili(world.see / TILE)
	var packs := {}                  # region -> how far it is
	for j in range(-n, n + 1):
		for i in range(-n, n + 1):
			var k := c + Vector2i(i, j)
			var d := WorldStreamer.away(k, here)
			if d >= world.see or d < world.own_reach() or _tasks.has(k):
				continue
			var coarse := d > COARSE
			if _tiles.has(k) and (_tiles[k].coarse == coarse or absf(d - COARSE) < SLACK):
				continue
			var st := world.catalog.status(k)
			if st == MapCatalog.TILE or st == MapCatalog.WATER:
				_queue.append([d, k, coarse])
			elif st == MapCatalog.NEED_PACK:
				var r := MapCatalog.region_of(k)
				packs[r] = minf(packs.get(r, INF), d)
	_queue.sort_custom(func(a, b): return a[0] > b[0])
	var nearest := packs.keys()
	nearest.sort_custom(func(a, b): return packs[a] < packs[b])
	world.catalog.want_far(nearest)


func _start(k: Vector2i, coarse: bool) -> void:
	var cat := world.catalog
	_tasks[k] = WorkerThreadPool.add_task(func():
		var mesh := build(cat, k, coarse)
		_mutex.lock()
		_done.append([k, coarse, mesh])
		_mutex.unlock())


func _collect() -> void:
	_mutex.lock()
	var batch := _done
	_done = []
	_mutex.unlock()
	for r: Array in batch:
		var k: Vector2i = r[0]
		WorkerThreadPool.wait_for_task_completion(_tasks[k])
		_tasks.erase(k)
		_drop(k)
		var node: MeshInstance3D = null
		if r[2] != null:
			node = MeshInstance3D.new()
			node.name = "Distant_%d_%d" % [k.x, k.y]
			node.mesh = r[2]
			node.material_override = _material
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.position = world.to_scene(Vector2(k.x * TILE, (k.y + 1) * TILE), 0.0)
			node.visible = not world.is_loaded(k)
			add_child(node)
		_tiles[k] = {"node": node, "coarse": r[1]}


func _drop(k: Vector2i) -> void:
	if _tiles.has(k):
		if _tiles[k].node != null:
			_tiles[k].node.queue_free()
		_tiles.erase(k)


## A tile of WorldStreamer has come or gone.
func give_way(k: Vector2i, there: bool) -> void:
	if _tiles.has(k) and _tiles[k].node != null:
		_tiles[k].node.visible = not there


func _place_all() -> void:
	_origin = world.origin
	for k: Vector2i in _tiles:
		if _tiles[k].node != null:
			_tiles[k].node.position = world.to_scene(Vector2(k.x * TILE, (k.y + 1) * TILE), 0.0)


func _exit_tree() -> void:
	for k: Vector2i in _tasks:
		WorkerThreadPool.wait_for_task_completion(_tasks[k])
	_tasks.clear()


# ------------------------------------------------------------------ one tile, on worker threads

## The vertices of a tile. COLOR.a: 1 for the ground, 0 for what lies or stands on it (see distant.gdshader).
class Land:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()

	func face(corners: Array, normal: Vector3, color: Color) -> void:
		var from := v.size()
		for p: Vector3 in corners:
			v.append(p)
			n.append(normal)
			c.append(color)
		for q in range(1, corners.size() - 1):
			MapTileBuilder._add_tri(idx, v, from, from + q, from + q + 1, normal)


static func build(cat: MapCatalog, k: Vector2i, coarse: bool) -> ArrayMesh:
	var land := Land.new()
	if cat.status(k) == MapCatalog.WATER:
		var z := cat.water_level(k)
		land.face([Vector3(0, z, 0), Vector3(TILE, z, 0), Vector3(TILE, z, TILE), Vector3(0, z, TILE)], Vector3.UP, _water(0))
	else:
		var raw := cat.read_tile(k)
		if raw.is_empty() or (raw.bin as PackedByteArray).size() < 16:
			return null
		_ground(land, raw.bin, k, COARSE_CELLS if coarse else FINE_CELLS)
		var vec: Variant = JSON.parse_string(raw.json)
		if vec is Dictionary:
			for w: Dictionary in vec.get("water", []):
				_lake(land, w)
			for b: Dictionary in vec.get("buildings", []):
				_building(land, b, coarse)
	if land.idx.is_empty():
		return null
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = land.v
	arr[Mesh.ARRAY_NORMAL] = land.n
	arr[Mesh.ARRAY_COLOR] = land.c
	arr[Mesh.ARRAY_INDEX] = land.idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


## The ground from the tile's bytes (see MapTileBuilder.decode_tile), looking only at the points that are used.
static func _ground(land: Land, buf: PackedByteArray, k: Vector2i, cells: int) -> void:
	var n := buf.decode_u16(4)
	var m := buf.decode_u16(6)
	if m == 0:
		m = n
	cells = mini(cells, mini(n, m))
	var step := n / cells
	var look := m / cells
	var t := {"i": k.x, "j": k.y, "m": m, "lc": buf.slice(16 + (n + 1) * (n + 1) * 2, 16 + (n + 1) * (n + 1) * 2 + m * m)}
	var layers := GroundPaint.layers(t, look)
	var side := cells + 1
	var h := PackedFloat32Array()
	h.resize(side * side)
	for r in side:
		for c in side:
			h[r * side + c] = buf.decode_u16(16 + (r * step * (n + 1) + c * step) * 2) * 0.01
	var s := TILE / cells
	for r in side:
		for c in side:
			var dx := (h[r * side + mini(c + 1, cells)] - h[r * side + maxi(c - 1, 0)]) / ((mini(c + 1, cells) - maxi(c - 1, 0)) * s)
			var dz := (h[mini(r + 1, cells) * side + c] - h[maxi(r - 1, 0) * side + c]) / ((mini(r + 1, cells) - maxi(r - 1, 0)) * s)
			land.v.append(Vector3(c * s, h[r * side + c], r * s))
			land.n.append(Vector3(-dx, 1.0, -dz).normalized())
			var layer := layers[mini(r, cells - 1) * look * m + mini(c, cells - 1) * look] & 63
			var color: Color = GroundPaint.G.COLORS[mini(layer, GroundPaint.G.COLORS.size() - 1)]
			color.a = 1.0
			land.c.append(color)
	for r in cells:
		for c in cells:
			var a := r * side + c
			land.idx.append_array([a, a + 1, a + side, a + 1, a + side + 1, a + side])
	# Skirts hide the cracks between tiles.
	for e: Array in [[0, 1, Vector3(0, 0, -1)], [cells * side, 1, Vector3(0, 0, 1)], [0, side, Vector3(-1, 0, 0)], [cells, side, Vector3(1, 0, 0)]]:
		var from := land.v.size()
		for q in side:
			var src: int = e[0] + q * e[1]
			land.v.append(land.v[src] - Vector3(0, 40.0, 0))
			land.n.append(land.n[src])
			land.c.append(land.c[src])
		for q in cells:
			var a: int = e[0] + q * e[1]
			var b: int = e[0] + (q + 1) * e[1]
			MapTileBuilder._add_tri(land.idx, land.v, a, b, from + q, e[2])
			MapTileBuilder._add_tri(land.idx, land.v, b, from + q + 1, from + q, e[2])


static func _water(kind: int) -> Color:
	var c := (WATER[kind] as Color).srgb_to_linear()
	c = Color(c.r * 1.25, c.g * 1.25, c.b * 1.25).lerp(SKY_IN_WATER, 0.3).linear_to_srgb()
	c.a = 0.0
	return c


static func _lake(land: Land, w: Dictionary) -> void:
	var color := _water(roundi(float(MapTileBuilder.WATER_KIND.get(w.get("k", "l"), 0.25)) * 4.0))
	if w.has("v"):                           # a river, see MapTileBuilder._river_mesh
		var v: Array = w.v
		for t in range(0, w.i.size() - 2, 3):
			var corners := []
			for e in 3:
				var q := int(w.i[t + e]) * 5
				corners.append(Vector3(v[q], v[q + 2], v[q + 1]))
			land.face(corners, Vector3.UP, color)
	elif w.has("t3"):
		for q in range(0, w.t3.size(), 9):
			land.face(range(q, q + 9, 3).map(func(e): return Vector3(w.t3[e], w.t3[e + 2], w.t3[e + 1])), Vector3.UP, color)
	else:
		for q in range(0, w.t.size(), 6):
			land.face(range(q, q + 6, 2).map(func(e): return Vector3(w.t[e], w.z, w.t[e + 1])), Vector3.UP, color)


## A plain block, if it is big enough to be seen from there. Houses aren't: they would be a dot.
static func _building(land: Land, b: Dictionary, coarse: bool) -> void:
	var o: Array = b.o
	if o.size() < 6:
		return
	var low := Vector2(INF, INF)
	var high := -low
	for q in range(0, o.size(), 2):
		var p := Vector2(o[q], o[q + 1])
		low = low.min(p)
		high = high.max(p)
	var base: float = b.b
	var top: float = b.t
	var ground := (high.x - low.x) * (high.y - low.y)
	if top - base < (14.0 if coarse else 9.0) and ground < (3000.0 if coarse else 500.0):
		return
	var h := hash(Vector2i(roundi(low.x), roundi(low.y)))
	var wall: Color = WALLS[h % WALLS.size()]
	var roof: Color = ROOFS[(h >> 4) % ROOFS.size()]
	wall.a = 0.0
	roof.a = 0.0
	var ring := InteriorBuilder._ring(b)
	var ccw := InteriorBuilder._signed_area(ring) > 0.0
	for q in ring.size():
		var a := ring[q]
		var c := ring[(q + 1) % ring.size()]
		var e := (c - a).normalized()
		var out := Vector3(e.y, 0, -e.x) if ccw else Vector3(-e.y, 0, e.x)
		land.face([Vector3(a.x, base, a.y), Vector3(c.x, base, c.y), Vector3(c.x, top, c.y), Vector3(a.x, top, a.y)], out, wall)
	var r: Array = b.get("r", [])
	for q in range(0, r.size(), 6):
		land.face([Vector3(r[q], top, r[q + 1]), Vector3(r[q + 2], top, r[q + 3]), Vector3(r[q + 4], top, r[q + 5])], Vector3.UP, roof)
	if b.has("g") and r.is_empty():
		var tris := InteriorBuilder.triangles(ring)
		for q in range(0, tris.size(), 3):
			land.face([0, 1, 2].map(func(e): return Vector3(ring[tris[q + e]].x, top, ring[tris[q + e]].y)), Vector3.UP, roof)
