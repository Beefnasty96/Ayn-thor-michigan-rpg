class_name Digs
extends RefCounted
## Holes in the ground: pits, trenches and tunnels the player digs, the dirt they pile up, and the
## room that basements take.
##
## The terrain is a grid of 7.8 m cells. One that somebody digs in, or that a basement reaches
## into, is cut out of the tile's terrain mesh and collision, and a patch takes its place. Dug
## ground is kept as a density (meters of dirt around a point, negative in the air) on a lattice
## of 39 cm; the patch is its surface (marching cubes), and exactly the terrain where nobody dug.
##
## Digging happens on a worker thread, one shovelful after the other. What was dug stays until
## the game ends. Coordinates are tile-local (u, z, v) as everywhere; lattice points and cells are
## counted over the whole map: east, and south from the map's origin.

const CELLS := 128                      ## terrain cells along a tile
const S := 1000.0 / CELLS               ## size of a cell
const N := 20                           ## lattice points along a cell
const H := S / N                        ## between two of them (meters)
const W := N + 3                        ## with the neighbours' (one before, two after)
const DEEPEST := 6.0                    ## there is rock below this, too hard for a shovel
const BEDROCK := 15.0                   ## ... and here for a pickaxe too
const SHELL := 0.25                     ## so much earth stays around sewers and bunkers, unless somebody breaks through (Breach)
const SPREAD := 0.62                    ## dirt that is put down makes a heap this much steeper than wide
const HIGHEST := 2.5                    ## how high dirt can be piled up
const CRUST := 0.8                      ## under roads and pavement
const THIN := 0.45                      ## ... with a pickaxe
const ROOTS := 1.6                      ## how deep the roots of a tree hold the ground, and how wide
const ROOT_BALL := 0.8
const FOOTING := 1.1                    ## foundations of houses without a basement reach this deep
const DARK := 8                         ## how many lattice steps daylight creeps into a tunnel
const HARD := [31, 32]                  ## G_ASPHALT, G_PAVING
const WET := "Too wet to dig"
const ROCK := "You hit solid rock"
const PAVED := "The pavement is too hard to dig"
enum {SHOVEL, PICKAXE, THROUGH}         ## what digs: the last is a pickaxe that just broke a wall

## Dirt was taken away or put down (cubic meters) around a point in the scene.
signal changed(at: Vector3, volume: float, added: bool)

var world: WorldStreamer
var _bricks := {}               ## cell -> the density in it, see _brick()
var _patches := {}              ## cell -> {"mesh", "shape", "node"}
var _cellars := {}              ## interior key -> {"k", "ring", "z": bottom, "cells"}
var _queue: Array = []          ## what is still to be done: {"cells"} or a shovelful
var _task := -1
var _result := {}


func _init(streamer: WorldStreamer) -> void:
	world = streamer
	if _table.is_empty():
		_make_table()


# ------------------------------------------------------------------ cells

## The cell at tile-local (u, v) of tile k.
static func cell_at(k: Vector2i, u: float, v: float) -> Vector2i:
	return Vector2i(k.x * CELLS + clampi(int(u / S), 0, CELLS - 1), -(k.y + 1) * CELLS + clampi(int(v / S), 0, CELLS - 1))


static func tile_of(g: Vector2i) -> Vector2i:
	return Vector2i(floori(float(g.x) / CELLS), -floori(float(g.y) / CELLS) - 1)


## Column and row of a cell in its tile.
static func _place(g: Vector2i) -> Vector2i:
	return Vector2i(posmod(g.x, CELLS), posmod(g.y, CELLS))


func _ready_tile(k: Vector2i) -> bool:
	return world.is_loaded(k) and world._loaded[k].lod == MapTileBuilder.LOD_NEAR and int(world._loaded[k].data.n) == CELLS \
		and not (world._loaded[k].ride as Dictionary).is_empty()


# ------------------------------------------------------------------ asking

## Is the ground at a point of the scene cut open, so that somebody may be below the terrain?
func is_open(at: Vector3) -> bool:
	var w := world.to_world(at)
	var k := world.tile_of(w)
	var p := world.to_tile(k, at)
	return _patches.has(cell_at(k, p.x, p.z))


## The ground under tile-local (u, z, v) where somebody dug: [height, normal, false], as from
## RideSurface.sample(). [] where the ground is as it was.
func surface(k: Vector2i, u: float, v: float, from_z: float) -> Array:
	var g := cell_at(k, u, v)
	if not _bricks.has(g):
		return []
	var fx := u / S * N
	var fy := v / S * N
	var o := Vector2i(floori(fx), floori(fy))
	var f := Vector2(fx - o.x, fy - o.y)
	var h := PackedFloat32Array()
	var any := false
	for q in 4:
		var i := o.x + (q & 1)
		var j := o.y + (q >> 1)
		var c := Vector2i(k.x * CELLS + floori(float(i) / N), -(k.y + 1) * CELLS + floori(float(j) / N))
		var b: Dictionary = _bricks.get(c, {})
		if b.is_empty():
			h.append(INF)
			continue
		var n := posmod(j, N) * N + posmod(i, N)
		any = any or b.lo[n] <= b.hi[n]
		h.append(_floor(b, n, from_z))
	if not any:
		return []
	for q in 4:
		if h[q] == INF:
			h[q] = MapTileBuilder.height_at(world._loaded[k].data, (o.x + (q & 1)) * H, (o.y + (q >> 1)) * H)
	var z := lerpf(lerpf(h[0], h[1], f.x), lerpf(h[2], h[3], f.x), f.y)
	var nrm := Vector3(h[0] + h[2] - h[1] - h[3], 2.0 * H, h[0] + h[1] - h[2] - h[3]).normalized()
	return [z, nrm, false]


## The highest floor of a column of dirt that is not above from_z.
static func _floor(b: Dictionary, n: int, from_z: float) -> float:
	var nz: int = b.nz
	var m := clampi(floori(from_z / H) + 1 - int(b.m0), 1, nz - 1)
	var d: PackedFloat32Array = b.d
	var o := n * nz
	# Out of the dirt first, then down to the next.
	while m < nz - 1 and d[o + m] > 0.0:
		m += 1
	while m > 0 and d[o + m] <= 0.0:
		m -= 1
	var a := d[o + m]
	return (int(b.m0) + m + (a / (a - d[o + m + 1]) if m < nz - 1 and a > 0.0 else 0.0)) * H


## Has the ground at tile-local (u, v) been dug or piled up? (Nothing grows there.)
static func bare_columns(bricks: Array) -> Dictionary:
	var out := {}
	for e: Array in bricks:
		var g: Vector2i = e[0]
		var b: Dictionary = e[1]
		for n in N * N:
			if b.lo[n] <= b.hi[n]:
				out[Vector2i(g.x * N + n % N, g.y * N + n / N)] = true
	return out


## The dug cells around tile-local (u, v), for bare_columns().
func dug_near(k: Vector2i, u: float, v: float, reach: float) -> Array:
	var out := []
	if _bricks.is_empty():
		return out
	var a := cell_at(k, u - reach, v - reach)
	var b := cell_at(k, u + reach, v + reach)
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			if _bricks.has(Vector2i(x, y)):
				out.append([Vector2i(x, y), _bricks[Vector2i(x, y)]])
	return out


## Why nobody can dig at a point of the scene: "", or something to tell the player.
func refusal(at: Vector3, pickaxe := false) -> String:
	var w := world.to_world(at)
	var k := world.tile_of(w)
	if not _ready_tile(k):
		return "Not here"
	var p := world.to_tile(k, at)
	var here: Dictionary = world._loaded[k]
	var wet := RideSurface.water_at(here.ride, p.x, p.z)
	if not wet.is_empty() and wet[0] > p.y - 0.3:
		return WET
	if Stadium.holds(here.data, Vector2(p.x, p.z), true):
		return "That is too hard to dig"
	if world.under.caves.near_rock(k, p):
		return ROCK
	var h := MapTileBuilder.height_at(here.data, p.x, p.z)
	# (Deeper down there is earth left around it anyway, see SHELL.)
	if world.under.in_the_way(k, p) and not (pickaxe and p.y < h - 2.5):
		return "There is a shaft here"
	if p.y < h - (BEDROCK if pickaxe else DEEPEST) + 0.35:
		return ROCK
	if p.y > h - (THIN if pickaxe else CRUST) + 0.1 and _paved(here.data, here.ride, p.x, p.z):
		return PAVED
	return ""


## The same for what a ray hit: Bullets.ray()'s answer, its normal toward the player.
func refusal_of(hit: Dictionary, pickaxe := false) -> String:
	var body: Node = hit.collider
	var at: Vector3 = hit.position
	if not body.is_in_group("ground"):
		# The tile's own body has the untouched ground, and also buildings, bridges and poles.
		var h := world.height_at(world.to_world(at))
		if body.name != "Collision" or absf(at.y - h) > 0.12 or (hit.normal as Vector3).y < 0.35:
			return "That is too hard to dig"
	var k := world.tile_of(world.to_world(at))
	if _ready_tile(k):
		var p := world.to_tile(k, at)
		if p.y > MapTileBuilder.height_at(world._loaded[k].data, p.x, p.z) - 1.0:
			for e: Array in _rings_near(world._loaded[k], p.x - S * 0.5, p.z - S * 0.5):
				if _outside(e[0], Vector2(p.x, p.z)) < 0.0:
					return "You can't dig through the floor"
	return refusal(at, pickaxe)


## How much of the sky a point of the scene sees, 0 to 1, with only dug ground in the way.
func sky_over(at: Vector3) -> float:
	var k := world.tile_of(world.to_world(at))
	if not is_open(at) or not world.is_loaded(k):
		return 1.0
	var p := world.to_tile(k, at)
	var seen := 0.0
	var all := 0.0
	for up: float in [1.0, 0.75, 0.35]:
		var many := 1 if up == 1.0 else 6
		var flat := sqrt(1.0 - up * up)
		for q in many:
			var d := Vector3(cos(TAU * q / many) * flat, up, sin(TAU * q / many) * flat)
			var share := up if many > 1 else 2.0
			all += share
			var free := true
			for n in range(1, 24):
				if _solid(k, p + d * n * H):
					free = false
					break
			if free:
				seen += share
	return seen / all


## Is a point (tile-local) in the dirt?
func _solid(k: Vector2i, p: Vector3) -> bool:
	if p.x < 0.0 or p.z < 0.0 or p.x >= 1000.0 or p.z >= 1000.0:
		return false
	var g := cell_at(k, p.x, p.z)
	if _bricks.has(g):
		var b: Dictionary = _bricks[g]
		var n := mini(int(fposmod(p.z, S) / H), N - 1) * N + mini(int(fposmod(p.x, S) / H), N - 1)
		var m := roundi(p.y / H) - int(b.m0)
		if m >= 0 and m < int(b.nz):
			return b.d[n * int(b.nz) + m] > 0.0
	return p.y < MapTileBuilder.height_at(world._loaded[k].data, p.x, p.z)


## Is a point of the scene in or right beside a building?
func near_building(at: Vector3) -> bool:
	var k := world.tile_of(world.to_world(at))
	if not _ready_tile(k):
		return false
	var p := world.to_tile(k, at)
	return _rings_near(world._loaded[k], p.x - S * 0.5, p.z - S * 0.5).any(func(e): return _outside(e[0], Vector2(p.x, p.z)) < 1.5)


static func _paved(t: Dictionary, ride: Dictionary, u: float, v: float) -> bool:
	var m: int = t.m
	var c := mini(int(v / 1000.0 * m), m - 1) * m + mini(int(u / 1000.0 * m), m - 1)
	if int(t.layers[c]) & 63 in HARD:
		return true
	var s := RideSurface.sample(t, ride, u, v, -INF)
	return s[2] or float(s[0]) > MapTileBuilder.height_at(t, u, v) + 0.06        # a sidewalk


# ------------------------------------------------------------------ digging

## Take a bite of `r` meters around a point of the scene out of the ground, or put as much there.
func dig(at: Vector3, r: float, add := false, with := SHOVEL) -> bool:
	var w := world.to_world(at)
	var k := world.tile_of(w)
	if not _ready_tile(k):
		return false
	var p := world.to_tile(k, at)
	var reach := (r / SPREAD if add else r) + 3.0 * H
	var a := Vector2i(k.x * CELLS + floori((p.x - reach) / S), -(k.y + 1) * CELLS + floori((p.z - reach) / S))
	var b := Vector2i(k.x * CELLS + floori((p.x + reach) / S), -(k.y + 1) * CELLS + floori((p.z + reach) / S))
	var cells := []
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			if not _ready_tile(tile_of(Vector2i(x, y))):
				return false
			cells.append(Vector2i(x, y))
	_queue.append({"cells": cells, "k": k, "p": p, "r": r, "add": add, "with": with})
	return true


# ------------------------------------------------------------------ basements

## The inside of a building with a basement was built: cut its outline out of the ground.
func open_cellar(key: String, k: Vector2i, ring: PackedVector2Array, z: float, over := false) -> void:
	var lo := Vector2(INF, INF)
	var up := Vector2(-INF, -INF)
	for p in ring:
		lo = lo.min(p)
		up = up.max(p)
	# A big one may reach under the next tiles: a part for each, in that tile's coordinates.
	const SIZE := WorldStreamer.TILE
	if not over:
		for j in range(floori(lo.y / SIZE), floori(up.y / SIZE) + 1):
			for i in range(floori(lo.x / SIZE), floori(up.x / SIZE) + 1):
				if Vector2i(i, j) != Vector2i.ZERO:
					var there := PackedVector2Array()
					for p in ring:
						there.append(p - Vector2(i, j) * SIZE)
					open_cellar("%s/%d_%d" % [key, i, j], k + Vector2i(i, -j), there, z, true)
	var cells := []
	var a := cell_at(k, lo.x, lo.y)
	var b := cell_at(k, up.x, up.y)
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			var at := _place(Vector2i(x, y))
			var r := Rect2(at.x * S, at.y * S, S, S)
			if not Geometry2D.intersect_polygons(ring, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])).is_empty():
				cells.append(Vector2i(x, y))
	_cellars[key] = {"k": k, "ring": ring, "z": z, "cells": cells}
	_again(cells)


func close_cellar(key: String) -> void:
	for part: String in _cellars.keys():        # a mall has several, and one may lie under several tiles
		if part.begins_with(key + "/"):
			close_cellar(part)
	if not _cellars.has(key):
		return
	var cells: Array = _cellars[key].cells
	_cellars.erase(key)
	_again(cells)


func _again(cells: Array) -> void:
	if not _queue.is_empty() and not _queue[-1].has("p"):
		for g: Vector2i in cells:
			if not g in _queue[-1].cells:
				_queue[-1].cells.append(g)
	else:
		_queue.append({"cells": cells.duplicate()})


# ------------------------------------------------------------------ keeping up

func pending() -> int:
	return _queue.size() + (1 if _task >= 0 else 0)


## Every frame: put what is finished into the world and start on the next.
func update() -> void:
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_apply(_result)
		_result = {}
	while not _queue.is_empty() and _task < 0:
		_start(_queue.pop_front())


func finish() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _start(job: Dictionary) -> void:
	job["here"] = {}
	job["bricks"] = {}
	job["cellars"] = {}
	job["close"] = []
	var cells := []
	for g: Vector2i in job.cells:
		var k := tile_of(g)
		if not _ready_tile(k):
			continue
		var rings := []
		for key: String in _cellars:
			if g in _cellars[key].cells:
				rings.append(_cellars[key])
		if rings.is_empty() and not _bricks.has(g) and not job.has("p"):
			job.close.append(g)
			continue
		job.cellars[g] = rings
		if not job.here.has(k):
			var tile: Dictionary = world._loaded[k]      # (gets new entries while the worker is busy)
			job.here[k] = {"data": tile.data, "ride": tile.ride, "occ": tile.get("occ", {}),
				"trunks": tile.get("trunks", {}), "doors": tile.doors,
				"sewers": tile.get("sewers", {}), "bunkers": tile.get("bunkers", []), "bites": world.breach.bites.get(k, []).duplicate()}
		cells.append(g)
	for g: Vector2i in cells:
		for y in range(-1, 2):
			for x in range(-1, 2):
				var o := g + Vector2i(x, y)
				if _bricks.has(o) and not job.bricks.has(o):
					job.bricks[o] = _own(_bricks[o])
	job.cells = cells
	if cells.is_empty():
		_apply(job)
		return
	_task = WorkerThreadPool.add_task(func(): _result = _work(job))


## A cell for the worker to change. The packed arrays in a dictionary are shared, also after duplicate(),
## and the player, the plants and the light read those of _bricks meanwhile.
static func _own(b: Dictionary) -> Dictionary:
	var o := b.duplicate()
	for part: String in ["d", "lo", "hi"]:
		o[part] = o[part].duplicate()
	return o


func _apply(job: Dictionary) -> void:
	var tiles := {}
	for g: Vector2i in job.close:
		if _patches.has(g):
			if is_instance_valid(_patches[g].node):
				_patches[g].node.queue_free()
			_patches.erase(g)
			tiles[tile_of(g)] = true
	if job.has("p"):
		for g: Vector2i in job.changed:
			_bricks[g] = job.bricks[g]
	for g: Vector2i in job.get("made", {}):
		if _patches.has(g) and is_instance_valid(_patches[g].node):
			_patches[g].node.queue_free()
		_patches[g] = job.made[g]
		_put(g)
		tiles[tile_of(g)] = true
	for k: Vector2i in tiles:
		_cut(k)
	if job.has("p"):
		var k: Vector2i = job.k
		var at: Vector3 = job.p
		changed.emit(world.to_scene(Vector2(k.x * WorldStreamer.TILE + at.x, (k.y + 1) * WorldStreamer.TILE - at.z), at.y), job.volume, job.add)


## A tile was (re)built: put its patches back in.
func attach(k: Vector2i) -> void:
	if not _ready_tile(k):
		return
	var any := false
	for g: Vector2i in _patches:
		if tile_of(g) == k:
			_put(g)
			any = true
	if any:
		_cut(k)
	# A basement that reaches under this tile was opened before it was there.
	for key: String in _cellars:
		var missing := (_cellars[key].cells as Array).filter(func(g): return tile_of(g) == k and not _patches.has(g))
		if not missing.is_empty():
			_again(missing)


func _put(g: Vector2i) -> void:
	var p: Dictionary = _patches[g]
	var k := tile_of(g)
	p.node = null
	if not world.is_loaded(k):
		return
	var tile: Dictionary = world._loaded[k]
	var node := StaticBody3D.new()
	node.name = "Dug_%d_%d" % [g.x, g.y]
	node.add_to_group("ground")
	if p.mesh != null:
		var mi := MeshInstance3D.new()
		mi.mesh = p.mesh
		if not tile.has("dirt"):
			tile["dirt"] = world.assets.dug_material_for((tile.node.get_node("Terrain") as MeshInstance3D).material_override)
		mi.material_override = tile.dirt
		node.add_child(mi)
	if p.shape != null:
		var cs := CollisionShape3D.new()
		cs.shape = p.shape
		node.add_child(cs)
	tile.node.add_child(node)
	p.node = node


## Take the cells with a patch out of a tile's terrain, and give back those that no longer have one.
func _cut(k: Vector2i) -> void:
	if not _ready_tile(k):
		return
	var tile: Dictionary = world._loaded[k]
	var was: Dictionary = tile.get("cut", {})
	var now := {}
	for g: Vector2i in _patches:
		if tile_of(g) == k:
			now[_place(g)] = true
	if was.keys() == now.keys():
		return
	tile["cut"] = now
	var mesh: ArrayMesh = (tile.node.get_node("Terrain") as MeshInstance3D).mesh
	for both: Array in [[was, now], [now, was]]:
		for c: Vector2i in both[0]:
			if both[1].has(c):
				continue
			var idx := PackedByteArray()
			idx.resize(12)
			if both[0] == was:
				var a := c.y * (CELLS + 1) + c.x
				var six := [a, a + 1, a + CELLS + 1, a + 1, a + CELLS + 2, a + CELLS + 1]        # as in _terrain_mesh
				for q in 6:
					idx.encode_u16(q * 2, six[q])
			RenderingServer.mesh_surface_update_index_region(mesh.get_rid(), 0, (c.y * CELLS + c.x) * 12, idx)
	# A height that is no number takes away the six triangles around it. It is the north-east corner
	# of the cell; the four that belong to its neighbours come back as faces.
	var t: Dictionary = tile.data
	var body: StaticBody3D = tile.node.get_node("Collision")
	var ground: CollisionShape3D = body.get_child(0)
	var h: PackedFloat32Array = t.h
	var data := PackedFloat32Array()
	data.resize(h.size())
	for q in h.size():
		data[q] = h[q] / S
	var faces := Stadium.open_shape(t, data)
	var done := {}
	for c: Vector2i in now:
		data[c.y * (CELLS + 1) + c.x + 1] = NAN
		for e: Array in [[c + Vector2i(0, -1), 1], [c + Vector2i(1, -1), 0], [c + Vector2i(1, -1), 1], [c + Vector2i(1, 0), 0]]:
			var o: Vector2i = e[0]
			if now.has(o) or done.has(e) or o.x >= CELLS or o.y < 0:
				continue
			done[e] = true
			var q := [o, o + Vector2i(1, 0), o + Vector2i(0, 1)] if int(e[1]) == 0 else [o + Vector2i(1, 0), o + Vector2i(1, 1), o + Vector2i(0, 1)]
			for p: Vector2i in q:
				faces.append(Vector3(p.x * S, h[p.y * (CELLS + 1) + p.x], p.y * S))
	(ground.shape as HeightMapShape3D).map_data = data
	var fill: CollisionShape3D = body.get_node_or_null("Rest")
	if fill == null:
		fill = CollisionShape3D.new()
		fill.name = "Rest"
		body.add_child(fill)
	if faces.is_empty():
		fill.shape = null
	else:
		var rest := ConcavePolygonShape3D.new()
		rest.backface_collision = true
		rest.set_faces(faces)
		fill.shape = rest


# ------------------------------------------------------------------ on the worker thread

static func _work(job: Dictionary) -> Dictionary:
	job["changed"] = []
	job["volume"] = 0.0
	if job.has("p"):
		_shovel(job)
	job["made"] = {}
	for g: Vector2i in job.cells:
		if not job.has("p") or g in job.changed:
			job.made[g] = _patch(job, g)
	return job


## The density of an untouched cell: "d" (N x N columns of nz values, from lattice height m0 up),
## "h" the terrain at its columns and the next ones, "lo"/"hi" what was changed in a column, "crust" how
## deep a column is too hard to dig, "sd" how far outside the nearest building it is, "under" how far down that one goes.
static func _brick(g: Vector2i, here: Dictionary) -> Dictionary:
	var t: Dictionary = here.data
	var at := _place(g)
	var u0 := at.x * S
	var v0 := at.y * S
	var h := PackedFloat32Array()
	var low := INF
	var high := -INF
	for j in range(-1, W - 1):
		for i in range(-1, W - 1):
			var z := MapTileBuilder.height_at(t, u0 + i * H, v0 + j * H)
			h.append(z)
			low = minf(low, z)
			high = maxf(high, z)
	var m0 := floori((low - BEDROCK) / H) - 3
	var nz := ceili((high + HIGHEST) / H) + 3 - m0
	var d := PackedFloat32Array()
	d.resize(N * N * nz)
	var crust := PackedFloat32Array()
	crust.resize(N * N)
	var hard := PackedByteArray()
	hard.resize((N + 2) * (N + 2))
	for j in N + 2:
		for i in N + 2:
			var u := clampf(u0 + (i - 1) * H, 0.0, 999.99)
			var v := clampf(v0 + (j - 1) * H, 0.0, 999.99)
			hard[j * (N + 2) + i] = 1 if _paved(t, here.ride, u, v) else 0
	var trunks := []
	for y in range(-1, 2):
		for x in range(-1, 2):
			trunks.append_array((here.trunks as Dictionary).get(at + Vector2i(x, y), []))
	var rings := _rings_near(here, u0, v0)
	var sd := PackedFloat32Array()
	sd.resize(N * N)
	var under := PackedFloat32Array()
	under.resize(N * N)
	under.fill(-INF)
	var bottoms := []
	for e: Array in rings:
		var plan: Dictionary = here.doors[e[2]]
		bottoms.append(float(plan.floor) - float(plan.cellar.depth) - SHELL if plan.has("cellar") else float(t.vec.buildings[e[2]].b) - FOOTING - SHELL)
	for j in N:
		for i in N:
			var n := j * N + i
			var z := h[(j + 1) * W + i + 1]
			for m in nz:
				d[n * nz + m] = z - (m0 + m) * H
			for q in 9:
				if hard[(j + q / 3) * (N + 2) + i + q % 3] != 0:
					crust[n] = CRUST
			var p := Vector2(u0 + i * H, v0 + j * H)
			for tree: Vector2 in trunks:
				if p.distance_to(tree) < ROOT_BALL:
					crust[n] = ROOTS
			sd[n] = INF
			for q in rings.size():
				var e: Array = rings[q]
				if (e[1] as Rect2).grow(minf(sd[n], 3.0)).has_point(p):
					var far := _outside(e[0], p)
					if far < sd[n]:
						sd[n] = far
						under[n] = bottoms[q]
	return {"d": d, "h": h, "m0": m0, "nz": nz, "crust": crust, "sd": sd, "under": under, "lo": _filled(1 << 20), "hi": _filled(-1), "rings": rings}


static func _filled(v: int) -> PackedInt32Array:
	var a := PackedInt32Array()
	a.resize(N * N)
	a.fill(v)
	return a


## Outlines of the buildings that reach into the cell at (u0, v0) or stand close to it: [[ring, its box, building]].
static func _rings_near(here: Dictionary, u0: float, v0: float) -> Array:
	var out := []
	var occ: Dictionary = here.get("occ", {})
	if occ.is_empty():
		return out
	var seen := {}
	var area := Rect2(u0, v0, S, S).grow(1.5)
	for y in range(floori(area.position.y / 8.0), floori(area.end.y / 8.0) + 1):
		for x in range(floori(area.position.x / 8.0), floori(area.end.x / 8.0) + 1):
			for bi: int in occ.cells.get(Vector2i(x, y), []):
				if seen.has(bi):
					continue
				seen[bi] = true
				var ring: PackedVector2Array = occ.rings[bi]
				var box := Rect2(ring[0], Vector2.ZERO)
				for p in ring:
					box = box.expand(p)
				if box.intersects(area):
					out.append([ring, box, bi])
	return out


## Meters from p to an outline, negative inside.
static func _outside(ring: PackedVector2Array, p: Vector2) -> float:
	var best := INF
	for q in ring.size():
		best = minf(best, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, ring[q], ring[(q + 1) % ring.size()])))
	return -sqrt(best) if Geometry2D.is_point_in_polygon(p, ring) else sqrt(best)


## One shovelful: change the density around job.p.
static func _shovel(job: Dictionary) -> void:
	var k: Vector2i = job.k
	var p: Vector3 = job.p
	var r: float = job.r
	var add: bool = job.add
	var with: int = job.get("with", SHOVEL)
	var deepest := DEEPEST if with == SHOVEL else BEDROCK
	var hollows := {}                       # tile -> is there something hollow around here?
	for k_: Vector2i in job.here:
		var q := p + Vector3((k.x - k_.x) * 1000.0, 0, (k_.y - k.y) * 1000.0)
		hollows[k_] = Breach.any_near(job.here[k_], Rect2(q.x, q.z, 0, 0).grow(r + 1.0))
	var ci := (k.x * CELLS) * N + p.x / H          # in lattice steps
	var cj := (-(k.y + 1) * CELLS) * N + p.z / H
	var cm := p.y / H
	var reach := r / H + 2.0
	var flatter := 1.0
	if add:
		reach = r / SPREAD / H + 2.0
		flatter = SPREAD * SPREAD
	var volume := 0.0
	var touched := {}
	for gj in range(ceili(cj - reach), floori(cj + reach) + 1):
		for gi in range(ceili(ci - reach), floori(ci + reach) + 1):
			var flat := (gi - ci) * (gi - ci) + (gj - cj) * (gj - cj)
			if flat > reach * reach:
				continue
			var g := Vector2i(floori(float(gi) / N), floori(float(gj) / N))
			if not job.bricks.has(g):
				job.bricks[g] = _brick(g, job.here[tile_of(g)])
			var b: Dictionary = job.bricks[g]
			var n := posmod(gj, N) * N + posmod(gi, N)
			var h: float = b.h[(posmod(gj, N) + 1) * W + posmod(gi, N) + 1]
			var wall := -float(b.sd[n]) - 0.05          # the ground under buildings stays
			if add and float(b.sd[n]) < 0.0:
				continue
			var under: float = b.under[n]
			var here: Dictionary = job.here[tile_of(g)]
			var at := _place(g)
			var u := at.x * S + posmod(gi, N) * H
			var w := at.y * S + posmod(gj, N) * H
			if b.sd[n] < 0.05:
				if with == THROUGH:
					under += SHELL
				for c: Dictionary in job.cellars.get(g, []):
					if Geometry2D.is_point_in_polygon(Vector2(u, w), c.ring):
						under = minf(under, float(c.z) - (0.0 if with == THROUGH else SHELL))
			var top := h + HIGHEST if add else h - (THIN if with != SHOVEL and absf(b.crust[n] - CRUST) < 0.01 else float(b.crust[n]))
			if not add and float(b.crust[n]) == 0.0:
				top = INF
			var nz: int = b.nz
			var m0: int = b.m0
			var o := n * nz
			var d: PackedFloat32Array = b.d
			var any := false
			for m in range(maxi(ceili(cm - reach), maxi(m0 + 1, ceili((h - deepest) / H))), mini(floori(cm + reach), m0 + nz - 2) + 1):
				if m * H > top:
					break
				var rough := ((hash(Vector3i(gi, m, gj)) & 255) / 255.0 - 0.5) * 0.14
				var ball := r + rough - sqrt(flat * flatter + (m - cm) * (m - cm)) * H         # positive inside
				var old := d[o + m - m0]
				var new := maxf(old, ball) if add else minf(old, maxf(-ball, wall) if m * H > under else -ball)
				if absf(new - old) < 0.002:
					continue
				if with != THROUGH and hollows[tile_of(g)] and _in_shell(here, Vector3(u, m * H, w)):
					continue
				d[o + m - m0] = new
				volume += clampf(0.5 + old / H, 0.0, 1.0) - clampf(0.5 + new / H, 0.0, 1.0)
				b.lo[n] = mini(b.lo[n], m)
				b.hi[n] = maxi(b.hi[n], m)
				any = true
			if any:
				b.d = d
				# Cells use the points on their far edges too.
				for e: Vector2i in [Vector2i.ZERO, Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1)]:
					if (e.x == 0 or posmod(gi, N) == 0) and (e.y == 0 or posmod(gj, N) == 0):
						touched[g + e] = true
	for g: Vector2i in touched:
		if not job.bricks.has(g):
			if not job.here.has(tile_of(g)):
				continue
			job.bricks[g] = _brick(g, job.here[tile_of(g)])
	job.changed = touched.keys().filter(func(g): return job.bricks.has(g))
	job.volume = absf(volume) * H * H * H


## The earth around something hollow, or in it.
static func _in_shell(here: Dictionary, p: Vector3, thick := SHELL) -> bool:
	if Sewers.holds(here.sewers, p, thick) if not here.sewers.is_empty() and not here.sewers.cells.is_empty() else false:
		return true
	for b: Dictionary in here.bunkers:
		if Bunkers.holds(b, p, thick):
			return true
	return false


# ------------------------------------------------------------------ the surface

static var _table: Array = []           ## which corners are dirt (bits) -> triangles, three edges each
static var _edge_from: Array = []       ## where an edge starts: [east, south, up]
static var _edge_axis := PackedInt32Array()


## Marching cubes. Corner c of a cube is at (c & 1, c >> 1 & 1, c >> 2): east, south, up. For each
## way its corners can be dirt or air, the lines the surface draws on the cube's sides are linked
## into loops. On a side with dirt in two opposite corners the two stay apart; that depends on the side
## alone, so neighbours always fit.
static func _make_table() -> void:
	var ends := []
	for axis in 3:
		for c in 8:
			if c & (1 << axis) == 0:
				ends.append([c, c | (1 << axis)])
				_edge_from.append([c & 1, c >> 1 & 1, c >> 2])
				_edge_axis.append(axis)
	var edge := {}
	for e in 12:
		edge[Vector2i(ends[e][0], ends[e][1])] = e
		edge[Vector2i(ends[e][1], ends[e][0])] = e
	# The corners of each side in order, seen from outside.
	var sides := []
	for axis in 3:
		for far in 2:
			var a := 1 << ((axis + 1) % 3)
			var b := 1 << ((axis + 2) % 3)
			var o := far << axis
			var list := [o, o | a, o | a | b, o | b]
			if far == 0:
				list.reverse()
			sides.append(list)
	for mask in 256:
		var next := {}
		for side: Array in sides:
			for q in 4:
				# Dirt that begins after corner q: walk to where it ends, the line goes back from there.
				if mask >> int(side[q]) & 1 == 1 or mask >> int(side[(q + 1) % 4]) & 1 == 0:
					continue
				var e := (q + 1) % 4
				while mask >> int(side[(e + 1) % 4]) & 1 == 1:
					e = (e + 1) % 4
				next[edge[Vector2i(side[q], side[(q + 1) % 4])]] = edge[Vector2i(side[e], side[(e + 1) % 4])]
		var tris := PackedInt32Array()
		while not next.is_empty():
			var loop := []
			var e: int = next.keys()[0]
			while next.has(e):
				loop.append(e)
				var to: int = next[e]
				next.erase(e)
				e = to
			for q in range(1, loop.size() - 1):
				tris.append_array([loop[0], loop[q], loop[q + 1]])
		_table.append(tris)


## The ground of a cell as it is now: {"mesh", "shape", "node"}.
static func _patch(job: Dictionary, g: Vector2i) -> Dictionary:
	var here: Dictionary = job.here[tile_of(g)]
	var t: Dictionary = here.data
	var m := Patch.new(t, _place(g), job.cellars.get(g, []).map(func(c): return c.ring))
	var b: Dictionary = job.bricks.get(g, {})
	var any := false
	if not b.is_empty():
		var near := {}
		for y in range(-1, 2):
			for x in range(-1, 2):
				if job.bricks.has(g + Vector2i(x, y)):
					near[Vector2i(x, y)] = job.bricks[g + Vector2i(x, y)]
		m.look_out(here, job.cellars.get(g, []))
		any = _dug(m, b, near)
	if not any:
		m.plain()
	elif b.rings.size() > 0:
		_foundations(m, b, here, job.cellars.get(g, []))
	return m.result()


## Fill in a cell in which somebody dug. False if nobody did after all.
static func _dug(s: Patch, b: Dictionary, near: Dictionary) -> bool:
	var h: PackedFloat32Array = b.h
	# How far down and up the changes go, for every column in and around the cell.
	var lo := PackedInt32Array()
	var hi := PackedInt32Array()
	lo.resize(W * W)
	hi.resize(W * W)
	var low := 1 << 20
	var high := -(1 << 20)
	var parts := []               # [brick, column in it] or null
	for j in range(-1, W - 1):
		for i in range(-1, W - 1):
			var c := (j + 1) * W + i + 1
			var o: Dictionary = near.get(Vector2i(floori(float(i) / N), floori(float(j) / N)), {})
			var n := posmod(j, N) * N + posmod(i, N)
			var ground := floori(h[c] / H)
			lo[c] = ground + 1
			hi[c] = ground
			parts.append(null)
			if not o.is_empty() and o.lo[n] <= o.hi[n]:
				parts[-1] = [o, n]
				lo[c] = mini(o.lo[n], ground)
				hi[c] = maxi(o.hi[n], ground)
				low = mini(low, lo[c])
				high = maxi(high, hi[c])
	if low == 1 << 20:
		return false
	for c in W * W:
		high = maxi(high, floori(h[c] / H))
		low = mini(low, floori(h[c] / H))
	low -= 2
	high += 3
	var nz := high - low + 1
	var a := PackedFloat32Array()
	a.resize(W * W * nz)
	for c in W * W:
		var z := h[c]
		var at := c * nz
		if parts[c] == null:
			for m in nz:
				a[at + m] = z - (low + m) * H
		else:
			var o: Dictionary = parts[c][0]
			var d: PackedFloat32Array = o.d
			var from: int = int(parts[c][1]) * int(o.nz) - int(o.m0) + low
			var first: int = int(o.m0) - low
			var last: int = first + int(o.nz) - 1
			for m in nz:
				a[at + m] = d[from + m] if m >= first and m <= last else z - (low + m) * H
	s.begin(a, h, low, nz, _daylight(near, low, nz))
	for j in N:
		for i in N:
			var c := (j + 1) * W + i + 1
			var four := [c, c + 1, c + W, c + W + 1]
			var is_dug := false
			var from := 1 << 20
			var to := -(1 << 20)
			for q: int in four:
				is_dug = is_dug or lo[q] <= hi[q]
				from = mini(from, mini(lo[q], hi[q]))
				to = maxi(to, hi[q])
			if not is_dug:
				s.square(i, j)
				continue
			var c0: int = c * nz
			var c1: int = c0 + nz
			var c2: int = c0 + W * nz
			var c3: int = c2 + nz
			var m := from - 1 - low
			var under := int(a[c0 + m] > 0.0) | int(a[c1 + m] > 0.0) << 1 | int(a[c2 + m] > 0.0) << 2 | int(a[c3 + m] > 0.0) << 3
			while m < to + 2 - low:
				var over := int(a[c0 + m + 1] > 0.0) | int(a[c1 + m + 1] > 0.0) << 1 | int(a[c2 + m + 1] > 0.0) << 2 | int(a[c3 + m + 1] > 0.0) << 3
				var mask := under | over << 4
				if mask != 0 and mask != 255:
					s.cube(c0 + m, _table[mask])
				under = over
				m += 1
	return true


## How much daylight reaches the air under the ground, for the columns up to DARK steps around a cell:
## all of it with the sky above, less with every step into a tunnel. Empty when there are no tunnels.
static func _daylight(near: Dictionary, low: int, nz: int) -> PackedFloat32Array:
	const R := N + 1 + 2 * DARK
	var light := PackedFloat32Array()
	light.resize(R * R * nz)
	light.fill(1.0)
	var dark := PackedByteArray()          # air that has no sky above
	dark.resize(R * R * nz)
	var left := []
	for j in R:
		for i in R:
			var x := i - DARK
			var y := j - DARK
			var b: Dictionary = near.get(Vector2i(floori(float(x) / N), floori(float(y) / N)), {})
			var at := (j * R + i) * nz
			if b.is_empty():
				continue
			var n := posmod(y, N) * N + posmod(x, N)
			if b.lo[n] > b.hi[n]:
				continue
			var d: PackedFloat32Array = b.d
			var o: int = n * int(b.nz) - int(b.m0) + low
			var covered := false
			for m in range(mini(nz - 1, int(b.m0) + int(b.nz) - 1 - low), maxi(0, int(b.m0) - low) - 1, -1):
				var air := d[o + m] <= 0.0
				if covered and air:
					dark[at + m] = 1
					light[at + m] = 0.0
					left.append(at + m)
				elif not air:
					covered = true
	if left.is_empty():
		return PackedFloat32Array()
	# From where it is light into the dark.
	var steps := [[1, 0.92], [-1, 0.80], [nz, 0.74], [-nz, 0.74], [R * nz, 0.74], [-R * nz, 0.74]]
	var lit := []
	var solid := func(n: int) -> bool: return dark[n] == 0
	for n: int in left:
		var best := 0.0
		for e: Array in steps:
			var o: int = n + int(e[0])
			if o < 0 or o >= light.size() or not solid.call(o):
				continue
			# Beside or above it: open air, or dirt?
			var c := o / nz
			var x := c % R - DARK
			var y := c / R - DARK
			var b: Dictionary = near.get(Vector2i(floori(float(x) / N), floori(float(y) / N)), {})
			if b.is_empty():
				continue
			var m := o % nz + low - int(b.m0)
			if m < 0 or m >= int(b.nz) or b.d[(posmod(y, N) * N + posmod(x, N)) * int(b.nz) + m] > 0.0:
				continue
			best = maxf(best, e[1])
		if best > 0.0:
			light[n] = best
			lit.append(n)
	while not lit.is_empty():
		var more := []
		for n: int in lit:
			for e: Array in steps:
				var o: int = n - int(e[0])
				if o >= 0 and o < light.size() and dark[o] == 1 and light[n] * float(e[1]) > light[o] + 0.02:
					light[o] = light[n] * float(e[1])
					more.append(o)
		lit = more
	return light


## Concrete below the walls of buildings, where somebody dug along them.
static func _foundations(s: Patch, b: Dictionary, here: Dictionary, cellars: Array) -> void:
	var beside := false
	for n in N * N:
		if b.sd[n] < 1.0 and b.lo[n] <= b.hi[n]:
			beside = true
			break
	if not beside:
		return
	var cell := Rect2(Vector2(s.at) * S, Vector2(S, S))
	for e: Array in b.rings:
		var ring: PackedVector2Array = e[0]
		var house: Dictionary = here.data.vec.buildings[e[2]]
		var top := float(house.b) + 0.01
		var bottom := top - FOOTING
		var plan: Dictionary = here.doors[e[2]]
		if plan.has("cellar"):
			bottom = float(plan.floor) - float(plan.cellar.depth) - 0.2
		var turn := InteriorBuilder._signed_area(ring) > 0.0
		for q in ring.size():
			var p0 := ring[q]
			var p1 := ring[(q + 1) % ring.size()]
			# (Only the stretch in this cell.)
			var t0 := 0.0
			var t1 := 1.0
			for a in 2:
				var d := p1[a] - p0[a]
				if absf(d) < 1e-6:
					if p0[a] < cell.position[a] or p0[a] >= cell.end[a]:
						t1 = -1.0
					continue
				var x := (cell.position[a] - p0[a]) / d
				var y := (cell.end[a] - p0[a]) / d
				t0 = maxf(t0, minf(x, y))
				t1 = minf(t1, maxf(x, y))
			if t1 - t0 < 1e-4:
				continue
			var out := Vector2(p1.y - p0.y, p0.x - p1.x).normalized() * (1.0 if turn else -1.0)
			s.concrete(p0.lerp(p1, t0), p0.lerp(p1, t1), bottom, top, out, here.bites)


## Collects the triangles of a patch.
class Patch:
	var at: Vector2i                  ## column and row of the cell in its tile
	var t: Dictionary
	var holes: Array                  ## outlines of basements
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()       ## dug, daylight, depth / 8 m, 0 for concrete
	var idx := PackedInt32Array()
	var _nrm := []                    ## of the terrain at the four corners
	var _z := []
	# While going through a dug cell:
	var _a: PackedFloat32Array        # the density
	var _h: PackedFloat32Array        # the terrain
	var _low := 0
	var _nz := 0
	var _light: PackedFloat32Array
	var _made: PackedInt32Array       # vertex on an edge of the lattice, or -1
	var _undug := {}                  # vertices that are where the terrain was
	# What is hollow in it:
	var _here := {}
	var _hollows := false
	var _bites := []
	var _cellars_ := []
	var _cuts := {}
	var _in := {}                     # vertex -> is it in there?

	func _init(tile: Dictionary, place: Vector2i, rings: Array) -> void:
		t = tile
		at = place
		holes = rings
		for q in 4:
			var col := at.x + (q & 1)
			var row := at.y + (q >> 1)
			var hs: PackedFloat32Array = t.h
			var w := CELLS + 1
			var l := maxi(col - 1, 0)
			var r := mini(col + 1, CELLS)
			var o := maxi(row - 1, 0)
			var u := mini(row + 1, CELLS)
			# (as in MapTileBuilder._terrain_mesh)
			_nrm.append(Vector3(-(hs[row * w + r] - hs[row * w + l]) / ((r - l) * S), 1.0, -(hs[u * w + col] - hs[o * w + col]) / ((u - o) * S)).normalized())
			_z.append(hs[row * w + col])

	## The terrain's height and normal at fractions of the cell.
	func _ground(f: Vector2) -> Array:
		if f.x + f.y <= 1.0:
			var r := 1.0 - f.x - f.y
			return [_z[0] * r + _z[1] * f.x + _z[2] * f.y, (_nrm[0] * r + _nrm[1] * f.x + _nrm[2] * f.y).normalized()]
		var r := f.x + f.y - 1.0
		return [_z[3] * r + _z[2] * (1.0 - f.x) + _z[1] * (1.0 - f.y), (_nrm[3] * r + _nrm[2] * (1.0 - f.x) + _nrm[1] * (1.0 - f.y)).normalized()]

	func _vertex(p: Vector3, nrm: Vector3, color: Color) -> int:
		v.append(p)
		n.append(nrm)
		uv.append(Vector2(p.x, p.z) / 1000.0)
		c.append(color)
		return v.size() - 1

	## A piece of untouched ground (tile-local, flat enough to lie on one of the cell's two triangles).
	func _flat(poly: PackedVector2Array) -> void:
		var tri := PackedInt32Array([0, 1, 2]) if poly.size() == 3 else Geometry2D.triangulate_polygon(poly)
		var first := v.size()
		for p in poly:
			var g := _ground(p / S - Vector2(at))
			_vertex(Vector3(p.x, g[0], p.y), g[1], Color(0, 1, 0, 1))
		for q in range(0, tri.size(), 3):
			MapTileBuilder._add_tri(idx, v, first + tri[q], first + tri[q + 1], first + tri[q + 2], Vector3.UP)

	## ... without what lies in a basement.
	func _clipped(poly: PackedVector2Array) -> void:
		var parts := [poly]
		for ring: PackedVector2Array in holes:
			var kept := []
			for part: PackedVector2Array in parts:
				kept.append_array(GroundDrape.without(part, ring))
			parts = kept
		for part: PackedVector2Array in parts:
			if part.size() >= 3 and absf(InteriorBuilder._signed_area(part)) > 1e-4:
				_flat(part)

	## The whole cell, with nothing dug in it.
	func plain() -> void:
		var a := Vector2(at) * S
		var e := a + Vector2(S, S)
		# In quarters, around the middle of a basement: none can lie all inside one of them.
		var m := (a + e) * 0.5
		for ring: PackedVector2Array in holes:
			var box := Rect2(ring[0], Vector2.ZERO)
			for p in ring:
				box = box.expand(p)
			if Rect2(a, e - a).encloses(box):
				m = box.get_center()
		for tri: PackedVector2Array in [PackedVector2Array([a, Vector2(e.x, a.y), Vector2(a.x, e.y)]), PackedVector2Array([Vector2(e.x, a.y), e, Vector2(a.x, e.y)])]:
			if holes.is_empty():
				_flat(tri)
				continue
			for r: Rect2 in [Rect2(a, m - a), Rect2(m, e - m), Rect2(Vector2(m.x, a.y), Vector2(e.x - m.x, m.y - a.y)), Rect2(Vector2(a.x, m.y), Vector2(m.x - a.x, e.y - m.y))]:
				for part in Geometry2D.intersect_polygons(tri, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])):
					_clipped(part)

	func begin(density: PackedFloat32Array, terrain: PackedFloat32Array, low: int, nz: int, light: PackedFloat32Array) -> void:
		_a = density
		_h = terrain
		_low = low
		_nz = nz
		_light = light
		_made.resize(density.size() * 3)
		_made.fill(-1)

	## A square of the lattice nobody dug in.
	func square(i: int, j: int) -> void:
		var a := Vector2(at) * S + Vector2(i, j) * H
		var tri := [PackedVector2Array([a, a + Vector2(H, 0), a + Vector2(0, H)]), PackedVector2Array([a + Vector2(H, 0), a + Vector2(H, H), a + Vector2(0, H)])]
		if not _over_hole(a, H):
			var first := v.size()
			for q in 4:
				var p := a + Vector2(q & 1, q >> 1) * H
				var g := _ground((p / S - Vector2(at)).clamp(Vector2.ZERO, Vector2.ONE))
				_vertex(Vector3(p.x, g[0], p.y), g[1], Color(0, 1, 0, 1))
			idx.append_array([first, first + 1, first + 2, first + 1, first + 3, first + 2])
			return
		for part: PackedVector2Array in tri:
			_clipped(part)

	func _over_hole(a: Vector2, size: float) -> bool:
		if holes.is_empty():
			return false
		var r := PackedVector2Array([a, a + Vector2(size, 0), a + Vector2(size, size), a + Vector2(0, size)])
		for ring: PackedVector2Array in holes:
			for p in r:
				if Geometry2D.is_point_in_polygon(p, ring):
					return true
			if not Geometry2D.intersect_polygons(r, ring).is_empty():
				return true
		return false

	## The surface in the cube whose lowest corner is lattice point `o`.
	func cube(o: int, tris: PackedInt32Array) -> void:
		for q in range(0, tris.size(), 3):
			var k := [0, 0, 0]
			for e in 3:
				var from: Array = Digs._edge_from[tris[q + e]]
				k[e] = _on_edge(o + (int(from[0]) + int(from[1]) * W) * _nz + int(from[2]), Digs._edge_axis[tris[q + e]])
			if k[0] == k[1] or k[1] == k[2] or k[0] == k[2]:
				continue
			if not holes.is_empty() and _undug.has(k[0]) and _undug.has(k[1]) and _undug.has(k[2]):
				var p := Vector2(minf(v[k[0]].x, minf(v[k[1]].x, v[k[2]].x)), minf(v[k[0]].z, minf(v[k[1]].z, v[k[2]].z)))
				if _over_hole(p, H):
					var part := PackedVector2Array([Vector2(v[k[0]].x, v[k[0]].z), Vector2(v[k[1]].x, v[k[1]].z), Vector2(v[k[2]].x, v[k[2]].z)])
					if absf(InteriorBuilder._signed_area(part)) > 1e-5:
						_clipped(part)
					continue
			if _hollows or not _bites.is_empty():
				_open_part(k)
			else:
				idx.append_array(k)

	## What is hollow around this cell: no earth is drawn in there.
	func look_out(here: Dictionary, cellars: Array) -> void:
		var cell := Rect2(Vector2(at) * S, Vector2(S, S)).grow(H)
		_here = here
		_hollows = Breach.any_near(here, cell)
		_bites = here.bites.filter(func(b): return cell.grow(1.0).has_point(Vector2(b.p.x, b.p.z)))
		_cellars_ = cellars if not _bites.is_empty() else []

	func _in_hollow(p: Vector3) -> bool:
		if _hollows and Breach.hollow(_here, p) != "":
			return true
		for c_: Dictionary in _cellars_:
			if p.y > float(c_.z) - 0.02 and Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), c_.ring):
				for b: Dictionary in _bites:
					if (b.box as AABB).grow(0.35).has_point(p):
						return true
		return false

	## A piece of the surface without what lies in a sewer, a bunker or behind the hole in the wall of a basement.
	func _open_part(k: Array) -> void:
		var in_ := []
		for i: int in k:
			if not _in.has(i):
				_in[i] = _in_hollow(v[i])
			in_.append(_in[i])
		var many := int(in_[0]) + int(in_[1]) + int(in_[2])
		if many == 3:
			return
		if many == 0:
			idx.append_array(k)
			return
		var poly := []
		for q in 3:
			if not in_[q]:
				poly.append(k[q])
			if in_[q] != in_[(q + 1) % 3]:
				poly.append(_between(k[(q + 1) % 3], k[q]) if in_[q] else _between(k[q], k[(q + 1) % 3]))
		for q in range(1, poly.size() - 1):
			idx.append_array([poly[0], poly[q], poly[q + 1]])

	## Where the wall is on the way from corner a, outside, to b, inside.
	func _between(a: int, b: int) -> int:
		var key := Vector2i(a, b)
		if _cuts.has(key):
			return _cuts[key]
		var lo := 0.0
		var hi := 1.0
		for _q in 6:
			var m := (lo + hi) * 0.5
			if _in_hollow(v[a].lerp(v[b], m)):
				hi = m
			else:
				lo = m
		_cuts[key] = _vertex(v[a].lerp(v[b], lo), n[a].lerp(n[b], lo).normalized(), c[a].lerp(c[b], lo))
		return _cuts[key]

	func _on_edge(o: int, axis: int) -> int:
		var made := _made[o * 3 + axis]
		if made >= 0:
			return made
		var o2 := o + ([_nz, W * _nz, 1][axis] as int)
		var d0 := _a[o]
		var d1 := _a[o2]
		var f := d0 / (d0 - d1)
		var i := o / _nz % W
		var j := o / _nz / W
		var m := o % _nz
		var p := Vector3(i - 1, m + _low, j - 1)
		p[[0, 2, 1][axis]] += f
		var spot := Vector2(p.x, p.z) / N
		var g := _ground(spot.clamp(Vector2.ZERO, Vector2.ONE))
		p = Vector3((at.x * S) + p.x * H, p.y * H, (at.y * S) + p.z * H)
		# How much the dirt here has changed.
		var inner := o if d0 > 0.0 else o2
		var outer := o2 if d0 > 0.0 else o
		var was := _h[inner / _nz] - (_low + inner % _nz) * H
		var was2 := _h[outer / _nz] - (_low + outer % _nz) * H
		var dug := clampf(maxf(absf(was - _a[inner]), absf(was2 - _a[outer])) / 0.16, 0.0, 1.0)
		var depth: float = float(g[0]) - p.y
		if absf(depth) > 0.10:
			dug = 1.0
		var nrm: Vector3 = g[1]
		if dug > 0.0:
			var s := _slope(o).lerp(_slope(o2), f)
			if s.length_squared() > 1e-8:
				nrm = nrm.lerp(s.normalized(), dug)
				nrm = nrm.normalized() if nrm.length_squared() > 1e-6 else s.normalized()
		var light := 1.0
		if not _light.is_empty():
			var r := N + 1 + 2 * DARK
			var x := outer / _nz % W - 1 + DARK
			var y := outer / _nz / W - 1 + DARK
			light = _light[(y * r + x) * _nz + outer % _nz]
		light *= 1.0 - 0.45 * smoothstep(0.0, 4.5, depth)
		var id := _vertex(p, nrm, Color(dug, light, clampf(depth / 8.0, 0.0, 1.0), 1.0))
		if dug < 0.02:
			_undug[id] = true
		_made[o * 3 + axis] = id
		return id

	## Away from the dirt.
	func _slope(o: int) -> Vector3:
		var i := o / _nz % W
		var j := o / _nz / W
		var w := W * _nz
		var x := (_a[o - _nz] if i > 0 else _a[o]) - (_a[o + _nz] if i < W - 1 else _a[o])
		var y := (_a[o - w] if j > 0 else _a[o]) - (_a[o + w] if j < W - 1 else _a[o])
		return Vector3(x, _a[o - 1] - _a[o + 1], y)

	func concrete(p0: Vector2, p1: Vector2, z0: float, z1: float, out: Vector2, bites: Array) -> void:
		var nrm := Vector3(out.x, 0, out.y)
		var p := [Vector3(p0.x, z0, p0.y), Vector3(p1.x, z0, p1.y), Vector3(p1.x, z1, p1.y), Vector3(p0.x, z1, p0.y)]
		var box := AABB(p[0], Vector3.ZERO).expand(p[2]).grow(0.05)
		var holes_ := bites.filter(func(b): return (b.box as AABB).intersects(box))
		for tri: Array in [[0, 1, 2], [0, 2, 3]]:
			var all := PackedVector3Array([p[tri[0]], p[tri[1]], p[tri[2]]])
			if not holes_.is_empty():
				all = Breach.without(all[0], all[1], all[2], holes_)
			for q in range(0, all.size(), 3):
				var first := v.size()
				for k in 3:
					_vertex(all[q + k], nrm, Color(1, 0.8, 0, 0))
				MapTileBuilder._add_tri(idx, v, first, first + 1, first + 2, nrm)

	func result() -> Dictionary:
		if idx.is_empty():
			return {"mesh": null, "shape": null, "node": null}
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_INDEX] = idx
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var faces := PackedVector3Array()
		faces.resize(idx.size())
		for q in idx.size():
			faces[q] = v[idx[q]]
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(faces)
		return {"mesh": mesh, "shape": shape, "node": null}
