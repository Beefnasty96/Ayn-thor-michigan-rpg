class_name WorldStreamer
extends Node3D
## Streams 1 km tiles around a target and keeps a floating origin so positions stay
## small even though Michigan is ~900 km across.
##
## World coordinates are EPSG:3078 meters (x east, y north). A world point (x, y, z)
## sits at Vector3(x - origin.x, z, -(y - origin.y)) in the scene.

signal origin_shifted(offset: Vector3)

const TILE := 1000.0
const TREE_VIEW := 800.0     ## trees are hidden beyond this distance (meters)

@export var near_radius := 1     ## tiles (Chebyshev) with full detail and collision
@export var far_radius := 3      ## tiles with coarse terrain and buildings
@export var max_jobs := 3        ## concurrent background builds
@export var recenter_distance := 1500.0

var catalog: MapCatalog
var origin := Vector2.ZERO        ## world meters at the scene origin (always a tile corner)
var target: Node3D
var assets: WorldAssets

var _loaded := {}                 ## Vector2i -> {"node": Node3D, "lod": int, "data": Dictionary}
var _pending := {}                ## Vector2i -> lod being built
var _done: Array = []
var _mutex := Mutex.new()
var _tasks := {}                  ## task id -> Vector2i


func setup(map_catalog: MapCatalog, tree_density: float) -> void:
	catalog = map_catalog
	assets = WorldAssets.new(tree_density)


func set_origin_near(world_xy: Vector2) -> void:
	origin = Vector2(floor(world_xy.x / TILE) * TILE, floor(world_xy.y / TILE) * TILE)


func to_scene(world_xy: Vector2, z: float) -> Vector3:
	return Vector3(world_xy.x - origin.x, z, -(world_xy.y - origin.y))


func to_world(p: Vector3) -> Vector2:
	return Vector2(origin.x + p.x, origin.y - p.z)


func tile_of(world_xy: Vector2) -> Vector2i:
	return Vector2i(floori(world_xy.x / TILE), floori(world_xy.y / TILE))


func is_available(k: Vector2i) -> bool:
	var st := catalog.status(k)
	return st == MapCatalog.TILE or st == MapCatalog.WATER


## Produce the decoded data for a tile (worker-thread safe).
static func _source(cat: MapCatalog, k: Vector2i) -> Dictionary:
	match cat.status(k):
		MapCatalog.TILE:
			return MapTileBuilder.decode_tile(cat.read_tile(k), k.x, k.y)
		MapCatalog.WATER:
			return MapTileBuilder.water_tile(k.x, k.y, cat.water_level(k))
	return {}


## Terrain height at a world point, if its tile is loaded (else NAN).
func height_at(world_xy: Vector2) -> float:
	var k := tile_of(world_xy)
	if not _loaded.has(k):
		return NAN
	var d: Dictionary = _loaded[k].data
	return MapTileBuilder.height_at(d, world_xy.x - k.x * TILE, (k.y + 1) * TILE - world_xy.y)


## Synchronously build the tiles around a point (used at spawn and for screenshots).
func load_now(world_xy: Vector2, radius: int) -> void:
	var c := tile_of(world_xy)
	for dj in range(-radius, radius + 1):
		for di in range(-radius, radius + 1):
			var k := c + Vector2i(di, dj)
			var src := _source(catalog, k)
			if src.is_empty():
				continue
			var lod := MapTileBuilder.LOD_NEAR if maxi(absi(di), absi(dj)) <= near_radius else MapTileBuilder.LOD_FAR
			_attach(MapTileBuilder.build(src, lod, assets.shared))


func _process(_delta: float) -> void:
	if target == null:
		return
	_maybe_recenter()
	_collect_finished()
	_schedule()


func _maybe_recenter() -> void:
	var p := target.global_position
	if absf(p.x) < recenter_distance and absf(p.z) < recenter_distance:
		return
	var shift := Vector3(roundf(p.x / TILE) * TILE, 0, roundf(p.z / TILE) * TILE)
	origin += Vector2(shift.x, -shift.z)
	for k in _loaded:
		_loaded[k].node.position -= shift
	# Move the player with the world, so they stay at the same real-world spot.
	target.global_position -= shift
	origin_shifted.emit(shift)


func _schedule() -> void:
	var c := tile_of(to_world(target.global_position))
	# Wanted tiles, nearest first.
	var wanted := []
	var need_regions: Array = []
	for dj in range(-far_radius, far_radius + 1):
		for di in range(-far_radius, far_radius + 1):
			var k := c + Vector2i(di, dj)
			var st := catalog.status(k)
			if st == MapCatalog.NEED_PACK:
				var r := MapCatalog.region_of(k)
				if not r in need_regions:
					need_regions.append(r)
				continue
			if st == MapCatalog.NONE:
				continue
			var ring := maxi(absi(di), absi(dj))
			var lod := MapTileBuilder.LOD_NEAR if ring <= near_radius else MapTileBuilder.LOD_FAR
			wanted.append([ring, k, lod])
	wanted.sort_custom(func(a, b): return a[0] < b[0])
	# Map packs for the area around the player, the player's own region first.
	var here := MapCatalog.region_of(c)
	need_regions.sort_custom(func(a, b): return (a - here).length_squared() < (b - here).length_squared())
	for r in need_regions:
		catalog.request_pack(r)
	for w in wanted:
		if _pending.size() >= max_jobs:
			break
		var k: Vector2i = w[1]
		var lod: int = w[2]
		if _pending.has(k):
			continue
		if _loaded.has(k) and _loaded[k].lod == lod:
			continue
		_pending[k] = lod
		var cat := catalog
		var shared := assets.shared
		var id := WorkerThreadPool.add_task(func():
			var src := _source(cat, k)
			var res := {"i": k.x, "j": k.y, "lod": lod, "empty": true}
			if not src.is_empty():
				res = MapTileBuilder.build(src, lod, shared)
			_mutex.lock()
			_done.append(res)
			_mutex.unlock())
		_tasks[id] = k
	# Unload tiles that drifted out of range (one ring of hysteresis).
	for k: Vector2i in _loaded.keys():
		var d := k - c
		if maxi(absi(d.x), absi(d.y)) > far_radius + 1:
			_loaded[k].node.queue_free()
			_loaded.erase(k)


func _collect_finished() -> void:
	for id in _tasks.keys():
		if WorkerThreadPool.is_task_completed(id):
			WorkerThreadPool.wait_for_task_completion(id)
			_tasks.erase(id)
	_mutex.lock()
	var batch := _done
	_done = []
	_mutex.unlock()
	for res in batch:
		var k := Vector2i(res.i, res.j)
		_pending.erase(k)
		_attach(res)


func _attach(res: Dictionary) -> void:
	var k := Vector2i(res.i, res.j)
	if res.get("empty", false):
		return
	if _loaded.has(k):
		_loaded[k].node.queue_free()
	var node := Node3D.new()
	node.name = "Tile_%d_%d" % [k.x, k.y]
	node.position = to_scene(Vector2(k.x * TILE, (k.y + 1) * TILE), 0.0)
	_add_mesh(node, res.terrain, assets.terrain_material_for(res.landcover), "Terrain")
	_add_mesh(node, res.get("water"), assets.water_material, "Water")
	_add_mesh(node, res.get("roads"), assets.road_material, "Roads")
	var b := _add_mesh(node, res.get("buildings"), assets.building_material, "Buildings")
	if b and res.lod == MapTileBuilder.LOD_FAR:
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for mm: MultiMesh in res.get("trees", []):
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.visibility_range_end = TREE_VIEW
		node.add_child(mmi)
	if res.has("ground_shape"):
		var body := StaticBody3D.new()
		body.name = "Collision"
		var ground := CollisionShape3D.new()
		ground.shape = res.ground_shape
		var s: float = res.data.s
		# HeightMapShape3D is centred on its node with 1 unit spacing.
		ground.position = Vector3(TILE / 2, 0, TILE / 2)
		ground.scale = Vector3(s, s, s)
		body.add_child(ground)
		if res.get("building_shape"):
			var bs := CollisionShape3D.new()
			bs.shape = res.building_shape
			body.add_child(bs)
		node.add_child(body)
	add_child(node)
	_loaded[k] = {"node": node, "lod": res.lod, "data": res.data}


func _add_mesh(parent: Node3D, mesh: Mesh, mat: Material, label: String) -> MeshInstance3D:
	if mesh == null:
		return null
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = mesh
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func loaded_count() -> int:
	return _loaded.size()


func pending_count() -> int:
	return _pending.size()


func _exit_tree() -> void:
	for id in _tasks:
		WorkerThreadPool.wait_for_task_completion(id)
