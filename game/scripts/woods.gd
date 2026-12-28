class_name Woods
extends RefCounted
## Plants the trees and shrubs of a tile: which of Michigan's 155 species (TreeModels, tools/trees/species.py) stands
## where depends on the part of the state, on whether the ground lies high or low, on water nearby, and on what
## the ground there looks like (GroundPaint.woods). The kinds of woods follow the natural communities of
## the Michigan Natural Features Inventory, much simplified. Always the same trees at the same place.
## Runs on worker threads.

const TILE := 1000.0
const CHUNKS := 7               ## a tile's far trees are drawn in 7 x 7 pieces
const CELL := 25.0              ## the grid in which NearTrees looks for trees
const BLOCKS := 16              ## heights are compared on a grid of 62 m
const GROVES := 64              ## how deep in the woods a place lies is told on a grid of some 16 m
const STAND := 45.0             ## trees of a kind stand together in patches about this large

## Trees per m² of each class of ground (GroundPaint), and shrubs and small trees below them.
const CHANCE := {
	GroundPaint.TREE: 0.0112, GroundPaint.GARDEN_TREE: 0.0041, GroundPaint.SHRUB: 0.0062, GroundPaint.SCRUB: 0.0040,
	GroundPaint.WETLAND: 0.0026, GroundPaint.MOSS: 0.0030,
}
const UNDER := 0.0045
## The same deep in the woods, where there is nothing but trees some 25 m around.
const DEEP := 0.0168
const DEEP_UNDER := 0.0110

## How often a tree of the woods is a sapling, a pole, tall, tall or leaning, and how often a lone one is young, grown or old.
const IN_WOODS := [0.10, 0.34, 0.64, 0.92, 1.0]
const ALONE := [0.32, 0.76, 1.0]
const ASHES := ["white_ash", "green_ash", "black_ash", "blue_ash", "pumpkin_ash"]
const OPEN := {"yard": true, "scrub": true, "wet_scrub": true}          ## where trees stand alone
const SMALL := ["yard", "under", "orchard"]
const ROW := 8.0                ## meters between the rows of an orchard, as in the ORCHARD ground, and between its trees
const IN_ROW := 6.0

static var _wet: FastNoiseLite
static var _kind: FastNoiseLite
static var _shares := {}        ## community -> per region [species, sums of their shares]
static var _strip: ArrayMesh
static var _snag := -1
static var _dying := {}         ## species -> share of its grown trees that are dead


## Once, on the main thread.
static func prepare() -> void:
	if _strip != null:
		return
	TreeModels.load_all()
	_strip = TreeModels.far_mesh()
	_wet = FastNoiseLite.new()
	_wet.seed = 21
	_wet.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_wet.frequency = 1.0 / 420.0
	_wet.fractal_octaves = 2
	_kind = FastNoiseLite.new()
	_kind.seed = 22
	_kind.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_kind.frequency = 1.0 / 330.0
	_kind.fractal_octaves = 3
	for c: String in TreeModels.communities:
		var per := []
		for r in 4:
			var who := PackedInt32Array()
			var sums := PackedFloat32Array()
			var sum := 0.0
			for n in TreeModels.species.size():
				var share: float = TreeModels.species[n].where.get(c, 0.0) * TreeModels.species[n].regions[r]
				if share > 0.0:
					sum += share
					who.append(n)
					sums.append(sum)
			per.append([who, sums])
		_shares[c] = per
	_snag = TreeModels.by_key.snag
	# The emerald ash borer has killed most of Michigan's grown ashes, elm disease many elms, blight the chestnuts.
	for key: String in ASHES:
		_dying[TreeModels.by_key[key]] = 0.6
	_dying[TreeModels.by_key.american_elm] = 0.25
	_dying[TreeModels.by_key.american_chestnut] = 0.4


## How much a place (EPSG:3078 meters) belongs to the south, the north, the eastern and the western Upper Peninsula.
static func regions_at(x: float, y: float) -> PackedFloat32Array:
	var kx := x / 1000.0
	var ky := y / 1000.0
	if ky > 588.0 or (kx < 470.0 and ky > 480.0):
		var west := smoothstep(455.0, 415.0, kx)
		return PackedFloat32Array([0.0, 0.0, 1.0 - west, west])
	var north := smoothstep(-18.0, 18.0, ky - 315.0 - (kx - 480.0) * 0.2)
	return PackedFloat32Array([1.0 - north, north, 0.0, 0.0])


## The kind of woods at a place. `rise`: how many meters it lies above its surroundings, `water`: a lake or river is near.
static func community(k: int, x: float, y: float, r: int, rise: float, water: bool) -> String:
	match k:
		GroundPaint.GARDEN_TREE:
			return "yard"
		GroundPaint.SHRUB, GroundPaint.SCRUB:
			return "wet_scrub" if water or rise < -2.5 else "scrub"
	var needles := GroundPaint.woods(x, y) < -0.12
	var wet := _wet.get_noise_2d(x, y) - rise * 0.10
	var kind := _kind.get_noise_2d(x, y)
	if k == GroundPaint.WETLAND:
		if kind > 0.12:
			return "wet_scrub"
		return "swamp" if r == 0 and not needles else "bog" if needles or r > 1 and kind < -0.2 else "wet_scrub" if kind > -0.1 else "swamp"
	if k == GroundPaint.MOSS:
		return "bog"
	if water and rise < 0.5 and not needles:
		return "floodplain" if r < 2 else "swamp"
	if wet > 0.34:
		if needles and r > 0:
			return "cedar_swamp" if kind > -0.25 else "bog"
		return "swamp"
	if needles:
		if r == 0:
			return "pine" if kind > 0.0 else "dry_oak"
		if r == 1:
			return "pine" if wet < 0.05 else "hemlock"
		return "boreal" if kind > -0.05 else "hemlock" if wet > -0.05 else "pine"
	if kind > (0.26 if r == 0 else 0.14):
		return "aspen"
	if r < 2:
		return "dry_oak" if wet < (0.02 if r == 0 else -0.10) else "mesic"
	return "boreal" if kind < -0.30 else "mesic"


static func _pick(shares: Array, at: float) -> int:
	var sums: PackedFloat32Array = shares[1]
	return shares[0][mini(sums.bsearch(at * sums[sums.size() - 1]), sums.size() - 1)]


## A number from 0 to 1 for a square of the map.
static func _chance(x: float, y: float, size: float, salt: int) -> float:
	return (hash(Vector3i(floori(x / size), floori(y / size), salt)) & 0xffff) / 65536.0


## -> {"far": MultiMeshes, "at", "model", "size", "own", "cells", "by_wall": those that reach into a building}: what NearTrees needs. `trunks` takes up where trees
## stand, terrain cell -> [Vector2].
static func plant(t: Dictionary, trunks: Dictionary, occ := {}, ways := {}) -> Dictionary:
	var m: int = t.m
	var s := TILE / m
	var lc: PackedByteArray = t.lc
	var x0: float = t.i * TILE
	var y0: float = (t.j + 1) * TILE
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(t.i, t.j))
	var lay := _lay(t)
	var rise: PackedFloat32Array = lay[0]
	var water: PackedByteArray = lay[1]
	var region := regions_at(x0 + 500.0, y0 - 500.0)
	var chance := PackedFloat32Array()
	chance.resize(256)
	for k: int in CHANCE:
		chance[k] = CHANCE[k] * s * s
	var under := UNDER * s * s
	var step := maxi(m / GROVES, 1)
	var chances := _deep(lc, m)          # of a tree, and of something small below them, by squares
	var lows := chances.duplicate()
	for q in chances.size():
		lows[q] = lerpf(under, DEEP_UNDER * s * s, chances[q])
		chances[q] = lerpf(chance[GroundPaint.TREE], DEEP * s * s, chances[q])
	var walls := _walls(occ)
	var fences: Dictionary = t.get("fence_cells", {})
	var pipes: Array = t.get("bunkers", []).filter(func(b): return b.has("pipe"))
	var houses: Array = t.get("tree_houses", [])
	var camps: Dictionary = t.get("camps", {}).get("keep", {})
	var yards: Dictionary = t.get("yard_keep", {})
	var walks: Dictionary = t.get("walks", {}).get("keep", {})
	var wilds: Dictionary = t.get("wilds", {}).get("keep", {})
	var out := {"at": PackedVector3Array(), "model": PackedInt32Array(), "size": PackedFloat32Array(), "own": PackedFloat32Array(), "cells": {}, "by_wall": {}}
	var buffers := []
	buffers.resize(CHUNKS * CHUNKS)
	for q in buffers.size():
		buffers[q] = PackedFloat32Array()
	for q in m * m:
		var k := lc[q]
		if chance[k] == 0.0:
			continue
		var below := false
		var here := chance[k]
		var small := under
		if k == GroundPaint.TREE:
			var grove := mini(q / m / step, GROVES - 1) * GROVES + mini(q % m / step, GROVES - 1)
			here = chances[grove]
			small = lows[grove]
		if rng.randf() >= here:
			if k != GroundPaint.TREE or rng.randf() >= small:
				continue
			below = true
		var c := q % m
		var r := q / m
		var u := (c + rng.randf()) * s
		var v := (r + rng.randf()) * s
		if fences.has(FenceKit.cell(Vector2(u, v))):
			# Beside a fence, not in it.
			u = clampf(u + (1.6 if rng.randf() < 0.5 else -1.6), 0.0, TILE)
			v = clampf(v + (1.6 if rng.randf() < 0.5 else -1.6), 0.0, TILE)
			if fences.has(FenceKit.cell(Vector2(u, v))):
				continue
		if not pipes.is_empty() and pipes.any(func(b): return minf(b.p.distance_to(Vector2(u, v)), b.pipe.distance_to(Vector2(u, v))) < 2.6):
			continue
		var x := x0 + u
		var y := y0 - v
		var at := rng.randf()
		var reg := 0
		while reg < 3 and at > region[reg]:
			at -= region[reg]
			reg += 1
		var b := mini(int(v / TILE * BLOCKS), BLOCKS - 1) * BLOCKS + mini(int(u / TILE * BLOCKS), BLOCKS - 1)
		var ground := MapTileBuilder.height_at(t, u, v)
		var what := "under" if below else community(k, x, y, reg, ground - rise[b], water[b] == 1)
		var shares: Array = _shares[what][reg]
		# Patches of a kind; often a street has only one.
		var sp: int
		if rng.randf() < (0.42 if what != "yard" else 0.28):
			var patch := STAND if what != "yard" else 90.0
			sp = _pick(shares, _chance(x + 14.0 * sin(y * 0.05), y + 14.0 * sin(x * 0.05), patch, 7 if rng.randf() < 0.65 else 8))
		else:
			sp = _pick(shares, rng.randf())
		var tight := what == "yard" and _is_tight(lc, m, c, r)
		var alone := OPEN.has(what) or (not below and _is_edge(lc, m, c, r) and rng.randf() < 0.6)
		var size := rng.randf_range(0.92, 1.08)
		var info: Dictionary = TreeModels.species[sp]
		var own := rng.randf()
		var k_model: int
		if not alone and _dying.has(sp) and rng.randf() < _dying[sp] or not below and what != "yard" and rng.randf() < 0.02:
			k_model = TreeModels.species[_snag].first + rng.randi() % int(TreeModels.species[_snag].count)
		elif info.count < 8:
			k_model = info.first + rng.randi() % int(info.count)
		else:
			var list: PackedInt32Array = info.open if alone else info.stand
			var roll := rng.randf() * (0.5 if below else 1.0)
			if not alone and not below:
				# Woods grew up together: here all are tall, there most are still young.
				var age := clampf(0.5 + _kind.get_noise_2d(x * 1.7 + 9000.0, y * 1.7) * 1.2, 0.0, 1.0)
				roll = pow(roll, lerpf(1.7, 0.5, age))
			var form := 0
			var odds: Array = ALONE if alone else IN_WOODS
			while roll > odds[form]:
				form += 1
			if tight:
				form = 0
				size *= 0.9
			k_model = list[form]
		if tight:
			size = minf(size, 4.4 / TreeModels.half[k_model])
		if not houses.is_empty() and houses.any(func(h): return TreeHouses.crowds(h, Vector2(u, v), TreeModels.half[k_model] * size)):
			continue
		if not camps.is_empty() and Campgrounds.crowds(camps, Vector2(u, v), TreeModels.half[k_model] * size):
			continue
		if FrontYards.crowded(yards, Vector2(u, v), 0.9 if not info.shrub else 1.3) or FrontYards.crowded(walks, Vector2(u, v), 0.6 if not info.shrub else 1.1) \
				or FrontYards.crowded(wilds, Vector2(u, v), 0.3 if not info.shrub else 0.9):
			continue
		if TreeModels.is_tree(k_model):
			if ways.has(Vector2i(int(u / WAY), int(v / WAY))) and ways[Vector2i(int(u / WAY), int(v / WAY))].any(func(w): return Vector2(w.x, w.y).distance_to(Vector2(u, v)) < w.z):
				continue
			if walls.has(Vector2i(int(u / 16.0), int(v / 16.0))) and _reaches_in(occ, Vector2(u, v), TreeModels.half[k_model] * size):
				out.by_wall[out.at.size()] = true
		# In the woods the shadows lie on top of each other: half of the tall trees and all small ones do without.
		var shadow := alone or not below and rng.randf() < 0.5
		_put(out, buffers, k_model, Vector3(u, ground, v), size, own + (0.0 if shadow else 2.0) + (4.0 if below else 0.0))
		if not info.shrub:
			var cell := Vector2i(int(u / t.s), int(v / t.s))
			if not trunks.has(cell):
				trunks[cell] = []
			trunks[cell].append(Vector2(u, v))
	_planted(t, occ, out, buffers, trunks)
	if lc.has(GroundPaint.ORCHARD):
		_orchards(t, region, rng, out, buffers, trunks)
	var far := []
	for q in buffers.size():
		if not buffers[q].is_empty():
			far.append(_pictures(buffers[q]))
	out["far"] = far
	return out


## What people have planted along streets and in front of their houses (FrontYards.trees).
static func _planted(t: Dictionary, occ: Dictionary, out: Dictionary, buffers: Array, trunks: Dictionary) -> void:
	for a: Array in t.get("planted", []):
		var p: Vector2 = a[1]
		var info: Dictionary = TreeModels.species[TreeModels.by_key[a[0]]]
		var own := YardFences._share(YardFences._hash(t, p, 53), 0)
		var k: int = (info.open[a[3]] if a[3] < 10 else info.stand[a[3] - 10]) if info.count >= 8 else info.first + int(own * 97.0) % int(info.count)
		var size := minf(minf(0.90 + 0.2 * own, a[2] / TreeModels.half[k]), a[4] / TreeModels.top[k])
		if not info.shrub and _reaches_in(occ, p, TreeModels.half[k] * size):
			out.by_wall[out.at.size()] = true
		_put(out, buffers, k, Vector3(p.x, MapTileBuilder.height_at(t, p.x, p.y), p.y), size, own)
		if not info.shrub:
			var cell := Vector2i(int(p.x / t.s), int(p.y / t.s))
			trunks[cell] = trunks.get(cell, []) + [p]


## Fruit trees on the rows of their fields (FarmData), one kind to a field.
static func _orchards(t: Dictionary, region: PackedFloat32Array, rng: RandomNumberGenerator, out: Dictionary, buffers: Array, trunks: Dictionary) -> void:
	var m: int = t.m
	var s := TILE / m
	var lc: PackedByteArray = t.lc
	var crops: PackedByteArray = t.crops
	var fences: Dictionary = t.get("fence_cells", {})
	var middle := FarmData.across(t.rows, Vector2(500.0, 500.0))
	var kinds := {}
	for turned in 2:
		var mid := Vector2(middle.y, middle.x) if turned else middle
		for row in range(floori((mid.x - 530.0) / ROW), ceili((mid.x + 530.0) / ROW)):
			for q in range(floori((mid.y - 530.0) / IN_ROW), ceili((mid.y + 530.0) / IN_ROW)):
				var a := (row + 0.5) * ROW
				var b := (q + 0.5) * IN_ROW
				var p := FarmData.place(t.rows, Vector2(b, a) if turned else Vector2(a, b))
				if p.x < 0.0 or p.y < 0.0 or p.x >= TILE or p.y >= TILE:
					continue
				var cell := int(p.y / s) * m + int(p.x / s)
				if lc[cell] != GroundPaint.ORCHARD or int(crops[cell] >= FarmData.TURNED) != turned:
					continue
				var crop := crops[cell] & 127
				if fences.has(FenceKit.cell(p)) or rng.randf() < 0.03:        # some have died
					continue
				if not kinds.has(crop):
					var luck := _chance(t.i * TILE + 500.0, t.j * TILE + 500.0, TILE, 5 + crop)
					kinds[crop] = TreeModels.by_key["apple"] if crop == FarmData.APPLES else TreeModels.by_key["sweet_cherry" if luck < 0.3 else "tart_cherry"] if crop == FarmData.CHERRIES \
						else TreeModels.by_key["peach"] if crop == FarmData.PEACHES else TreeModels.by_key["pear"] if crop == FarmData.PEARS else _pick(_shares["orchard"][1 if region[1] > 0.5 else 0], luck)
				var info: Dictionary = TreeModels.species[kinds[crop]]
				var k: int = info.open[1 if rng.randf() < 0.9 else 0] if info.count >= 8 else info.first + rng.randi() % int(info.count)
				var size := minf(1.0, IN_ROW * 0.58 / TreeModels.half[k]) * rng.randf_range(0.90, 1.08)
				_put(out, buffers, k, Vector3(p.x, MapTileBuilder.height_at(t, p.x, p.y), p.y), size, rng.randf())
				var at := Vector2i(int(p.x / t.s), int(p.y / t.s))
				trunks[at] = trunks.get(at, []) + [p]


const WAY := 4.0                ## the grid of ways()

## Where no trunk may stand because people walk there: [[point, meters around it], ...] by cell, for plant().
static func ways(points: Array) -> Dictionary:
	var out := {}
	for p: Array in points:
		var at: Vector2 = p[0]
		for y in range(floori((at.y - p[1]) / WAY), floori((at.y + p[1]) / WAY) + 1):
			for x in range(floori((at.x - p[1]) / WAY), floori((at.x + p[1]) / WAY) + 1):
				var cell := Vector2i(x, y)
				out[cell] = out.get(cell, []) + [Vector3(at.x, at.y, p[1])]
	return out


## The squares of 16 m with a building in them or in the next one: only there a crown can reach into one.
static func _walls(occ: Dictionary) -> Dictionary:
	var out := {}
	for c: Vector2i in occ.get("cells", {}):
		var at := Vector2i(floori(c.x * 0.5), floori(c.y * 0.5))
		if out.get(at, 0) == 2:
			continue
		for y in range(-1, 2):
			for x in range(-1, 2):
				out[at + Vector2i(x, y)] = maxi(out.get(at + Vector2i(x, y), 1), 1)
		out[at] = 2
	return out


## Does a crown this wide reach into a building?
static func _reaches_in(occ: Dictionary, p: Vector2, half: float) -> bool:
	for far: float in [half * 0.5, half]:
		for q in 8:
			if InteriorBuilder._inside_other(occ, p + Vector2.from_angle(TAU * q / 8.0) * far, -1):
				return true
	return false


static func _put(out: Dictionary, buffers: Array, k: int, at: Vector3, size: float, own: float) -> void:
	var n: int = out.at.size()
	out.at.append(at)
	out.model.append(k)
	out.size.append(size)
	out.own.append(fmod(own, 1.0))
	var cell := Vector2i(int(at.x / CELL), int(at.z / CELL))
	if not out.cells.has(cell):
		out.cells[cell] = PackedInt32Array()
	out.cells[cell].append(n)
	var q := mini(int(at.z / TILE * CHUNKS), CHUNKS - 1) * CHUNKS + mini(int(at.x / TILE * CHUNKS), CHUNKS - 1)
	buffers[q].append_array(_picture(k, at, size, own))


## The place in a MultiMesh of the picture of a tree.
static func _picture(k: int, at: Vector3, size: float, own: float) -> PackedFloat32Array:
	var w := TreeModels.half[k] * size
	var low := TreeModels.low[k] * size
	var strip := TreeModels.strips[k]
	return PackedFloat32Array([w, 0.0, 0.0, at.x, 0.0, TreeModels.top[k] * size - low, 0.0, at.y + low, 0.0, 0.0, w, at.z, k, strip.x, strip.y, own])


## The same for one tree alone.
static func picture(k: int, at: Vector3, size: float, own: float) -> MultiMesh:
	return _pictures(_picture(k, at, size, own))


static func _pictures(buffer: PackedFloat32Array) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _strip
	mm.instance_count = buffer.size() / 16
	mm.buffer = buffer
	return mm


## Something built stands or a street runs within some 8 m.
static func _is_tight(lc: PackedByteArray, m: int, c: int, r: int) -> bool:
	for o: Vector2i in [Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, -2), Vector2i(0, 2), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		var x := c + o.x
		var y := r + o.y
		if x >= 0 and y >= 0 and x < m and y < m and lc[y * m + x] & GroundPaint.NO_VEG:
			return true
	return false


## How deep in the woods each square of some 16 m lies: 0 at their edge, 1 with trees all around.
static func _deep(lc: PackedByteArray, m: int) -> PackedFloat32Array:
	var step := maxi(m / GROVES, 1)
	var count := PackedInt32Array()
	count.resize(GROVES * GROVES)
	for r in mini(m, GROVES * step):
		for c in mini(m, GROVES * step):
			if lc[r * m + c] == GroundPaint.TREE:
				count[r / step * GROVES + c / step] += 1
	var out := PackedFloat32Array()
	out.resize(GROVES * GROVES)
	for r in GROVES:
		for c in GROVES:
			var sum := 0
			for q in 9:
				sum += count[clampi(r + q / 3 - 1, 0, GROVES - 1) * GROVES + clampi(c + q % 3 - 1, 0, GROVES - 1)]
			out[r * GROVES + c] = smoothstep(0.62, 0.97, sum / (9.0 * step * step))
	return out


## The woods end within some 12 m.
static func _is_edge(lc: PackedByteArray, m: int, c: int, r: int) -> bool:
	for o: Vector2i in [Vector2i(-3, 0), Vector2i(3, 0), Vector2i(0, -3), Vector2i(0, 3)]:
		var x := c + o.x
		var y := r + o.y
		if x >= 0 and y >= 0 and x < m and y < m and (lc[y * m + x] & 127) != GroundPaint.TREE:
			return true
	return false


## Per block of 62 m: how high the country around it lies on average (some 300 m), and whether water is near.
static func _lay(t: Dictionary) -> Array:
	var n: int = t.n
	var h: PackedFloat32Array = t.h
	var mean := PackedFloat32Array()
	mean.resize(BLOCKS * BLOCKS)
	var step := maxi(1, n / BLOCKS)
	for r in BLOCKS:
		for c in BLOCKS:
			var y := mini(int((r + 0.5) * n / BLOCKS), n)
			var x := mini(int((c + 0.5) * n / BLOCKS), n)
			mean[r * BLOCKS + c] = 0.5 * h[y * (n + 1) + x] + 0.25 * (h[maxi(y - step / 2, 0) * (n + 1) + x] + h[y * (n + 1) + mini(x + step / 2, n)])
	var m: int = t.m
	var lc: PackedByteArray = t.lc
	var wet := PackedByteArray()
	wet.resize(BLOCKS * BLOCKS)
	for r in range(0, m, 2):
		for c in range(0, m, 2):
			if (lc[r * m + c] & 127) in [GroundPaint.WATER, GroundPaint.BANK]:
				wet[(r * BLOCKS / m) * BLOCKS + c * BLOCKS / m] = 1
	var around := PackedFloat32Array()
	around.resize(BLOCKS * BLOCKS)
	var near := PackedByteArray()
	near.resize(BLOCKS * BLOCKS)
	for r in BLOCKS:
		for c in BLOCKS:
			var sum := 0.0
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					var q := clampi(r + dy, 0, BLOCKS - 1) * BLOCKS + clampi(c + dx, 0, BLOCKS - 1)
					sum += mean[q]
					if absi(dx) + absi(dy) <= 1 and wet[q]:
						near[r * BLOCKS + c] = 1
			around[r * BLOCKS + c] = sum / 25.0
	return [around, near]
