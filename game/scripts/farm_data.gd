class_name FarmData
extends RefCounted
## The fields of Michigan's farms and what grows on them: 430,000 real ones, drawn by the U.S. Department of
## Agriculture and packed by tools/farms.py, one file per 32 km region. paint() lays the fields of a tile over
## its land cover before GroundPaint chooses the textures. It is the end of July: wheat is ripe or already
## straw, hay is standing, cut or baled. Safe on worker threads.

const G = preload("res://scripts/ground_layers.gd")
const DIR := "res://data/farms"
const REGION := 32              ## tiles along one side of a file
const STEP := 4.0               ## meters: how exact the corners are
const TURNED := 128             ## added to a crop whose rows run east to west
const PERIOD := 8.0             ## all field textures repeat after a part of this

## What grows on a field, as in tools/farms.py. The last four are what the season has made of grain and hay.
enum {NONE, CORN, SOY, WHEAT, OATS, RYE, ALFALFA, HAY, PASTURE, BEANS, BEETS, POTATOES, VINES, CABBAGE, BLUEBERRIES, GRAPES,
	APPLES, CHERRIES, PEACHES, PEARS, CHRISTMAS, SUNFLOWERS, SORGHUM, FALLOW, CLOVER, SOD, PUMPKINS, STUBBLE, STRAW, CUT, BALED}

const NAMES := ["nothing", "corn", "soybeans", "wheat", "oats", "rye", "alfalfa", "hay", "pasture", "dry beans", "sugar beets",
	"potatoes", "cucumbers", "cabbage", "blueberries", "grapes", "apples", "cherries", "peaches", "pears", "Christmas trees",
	"sunflowers", "sorghum", "fallow land", "clover", "sod", "pumpkins", "wheat stubble", "straw bales", "cut hay", "hay bales"]

## The ground under each.
const GROUND := {
	CORN: G.CORN, SOY: G.SOY, WHEAT: G.WHEAT, OATS: G.OATS, RYE: G.WHEAT, ALFALFA: G.ALFALFA, HAY: G.MEADOW, PASTURE: G.PASTURE,
	BEANS: G.BEANS, BEETS: G.BEETS, POTATOES: G.POTATOES, VINES: G.VINES, CABBAGE: G.BEETS, BLUEBERRIES: G.BERRIES, GRAPES: G.BERRIES,
	APPLES: G.ORCHARD, CHERRIES: G.ORCHARD, PEACHES: G.ORCHARD, PEARS: G.ORCHARD, CHRISTMAS: G.LAWN_WILD, SUNFLOWERS: G.CORN, SORGHUM: G.CORN,
	FALLOW: G.TILLED, CLOVER: G.FLOWERS, SOD: G.TURF, PUMPKINS: G.VINES, STUBBLE: G.STUBBLE, STRAW: G.STUBBLE, CUT: G.HAY, BALED: G.HAY,
}
const FRUIT := [APPLES, CHERRIES, PEACHES, PEARS]                 ## trees, planted by Woods
const BUSHES := [BLUEBERRIES, GRAPES, CHRISTMAS]
const PLOTS := [HAY, BALED, PASTURE, ALFALFA, STUBBLE, CORN, SOY, FALLOW]   ## small farm land that isn't in the data

static var _regions := {}       ## Vector2i -> Region
static var _lock := Mutex.new()
static var _become := {}        ## crop -> what each kind of land cover turns into (255: stays, and nothing is farmed there)


static func _static_init() -> void:
	for crop in range(1, NAMES.size()):
		_become[crop] = _table(crop)


class Region:
	var angle := 0.0                       ## true north against the north of the map's grid, counterclockwise
	var crops := PackedByteArray()
	var first := PackedInt32Array()        ## where the corners of each field start in `at`
	var at := PackedVector2Array()         ## corners, meters from the region's south-west corner
	var tiles := {}                        ## tile in the region -> PackedInt32Array of fields, big ones first


static func region(r: Vector2i) -> Region:
	_lock.lock()
	if not _regions.has(r):
		if _regions.size() > 5:
			_regions.clear()
		_regions[r] = _read(r)
	var out: Region = _regions[r]
	_lock.unlock()
	return out


static func _read(r: Vector2i) -> Region:
	var out := Region.new()
	var path := "%s/%d_%d.bin" % [DIR, r.x, r.y]
	var raw := FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()
	if raw.is_empty():
		return out
	var b := raw.decompress_dynamic(1 << 25, FileAccess.COMPRESSION_GZIP)
	out.angle = b.decode_float(4)
	var n := b.decode_u32(8)
	out.crops = b.slice(12, 12 + n)
	var counts := b.slice(12 + n, 12 + n * 2)
	var firsts := 12 + n * 2
	var steps := firsts + n * 4
	var all := (b.size() - steps) / 4
	out.first.resize(n + 1)
	out.at.resize(all + n)
	var k := 0
	var s := 0
	for f in n:
		out.first[f] = k
		var x := b.decode_s16(firsts + f * 2)
		var y := b.decode_s16(firsts + (n + f) * 2)
		var low := Vector2i(x, y)
		var high := low
		out.at[k] = Vector2(x, y) * STEP
		k += 1
		for q in counts[f] - 1:
			x += b.decode_s16(steps + s * 2)
			y += b.decode_s16(steps + (all + s) * 2)
			s += 1
			out.at[k] = Vector2(x, y) * STEP
			k += 1
			low = low.min(Vector2i(x, y))
			high = high.max(Vector2i(x, y))
		for j in range(maxi(floori(low.y * STEP / 1000.0), 0), mini(floori(high.y * STEP / 1000.0), REGION - 1) + 1):
			for i in range(maxi(floori(low.x * STEP / 1000.0), 0), mini(floori(high.x * STEP / 1000.0), REGION - 1) + 1):
				var c := Vector2i(i, j)
				if not out.tiles.has(c):
					out.tiles[c] = PackedInt32Array()
				out.tiles[c].append(f)
	out.first[n] = k
	return out


## The fields that touch a tile, big ones first: [{"crop", "turned", "ring" (tile-local)}].
static func fields(i: int, j: int) -> Array:
	var home := Vector2i(floori(i / float(REGION)), floori(j / float(REGION)))
	var r := region(home)
	var out := []
	var here := Vector2i(i, j) - home * REGION
	for f: int in r.tiles.get(here, PackedInt32Array()):
		var ring := r.at.slice(r.first[f], r.first[f + 1])
		for q in ring.size():
			ring[q] = Vector2(ring[q].x - here.x * 1000.0, (here.y + 1) * 1000.0 - ring[q].y)
		out.append({"crop": r.crops[f] & 127, "turned": r.crops[f] >= TURNED, "ring": ring})
	return out


static func _table(crop: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(256)
	out.fill(255)
	var from := [GroundPaint.CROP, GroundPaint.MEADOW]
	var to := GroundPaint.CROP
	if crop in FRUIT:
		from += [GroundPaint.TREE, GroundPaint.SHRUB, GroundPaint.ORCHARD]
		to = GroundPaint.ORCHARD
	elif crop in BUSHES:
		from += [GroundPaint.TREE, GroundPaint.SHRUB, GroundPaint.ORCHARD, GroundPaint.WETLAND]
	elif crop == SOD:
		from += [GroundPaint.LAWN]
	for k: int in from:
		out[k] = to
	return out


## Lay the fields over a tile's land cover: `t.crops` gets what grows on every cell (+ TURNED), `t.rows` how to turn
## tile meters into meters across and along the rows (see across()), and `t.lc` farm land where there are fields.
static func paint(t: Dictionary, step: int) -> void:
	var m: int = t.m
	var crops := PackedByteArray()
	crops.resize(m * m)
	var i: int = t.i
	var j: int = t.j
	var r := region(Vector2i(floori(i / float(REGION)), floori(j / float(REGION))))
	var c := cos(r.angle)
	var s := sin(r.angle)
	t["rows"] = Vector4(c, s, fposmod(i * 1000.0 * c + (j + 1) * 1000.0 * s, PERIOD), fposmod(i * 1000.0 * s - (j + 1) * 1000.0 * c, PERIOD))
	var was: PackedByteArray = t.lc
	var lc := was.duplicate()
	var cell := 1000.0 / m
	for f: Dictionary in fields(i, j) if m >= 64 else []:
		var crop: int = f.crop
		var become: PackedByteArray = _become[crop]
		var code: int = crop + (TURNED if f.turned else 0)
		var ring: PackedVector2Array = f.ring
		var n := ring.size()
		var low := INF
		var high := -INF
		for p in ring:
			low = minf(low, p.y)
			high = maxf(high, p.y)
		var top := maxi(ceili(low / cell - 0.5), 0)
		if step > 1:
			top += top % step
		for row in range(top, mini(floori(high / cell - 0.5), m - 1) + 1, step):
			var y := (row + 0.5) * cell
			var cuts := PackedFloat32Array()
			var a := ring[n - 1]
			for b in ring:
				if (a.y > y) != (b.y > y):
					cuts.append(a.x + (b.x - a.x) * (y - a.y) / (b.y - a.y))
				a = b
			cuts.sort()
			for q in range(0, cuts.size() - 1, 2):
				var from := maxi(ceili(cuts[q] / cell - 0.5), 0)
				if step > 1:
					from += from % step
				for at in range(row * m + from, row * m + mini(floori(cuts[q + 1] / cell - 0.5), m - 1) + 1, step):
					var to := become[was[at]]
					if to != 255:
						lc[at] = to
						crops[at] = code
	t["lc"] = lc
	t["crops"] = crops


## Meters across the rows (x) and along them (y) for a place in the tile, or the other way round for TURNED fields.
static func across(rows: Vector4, p: Vector2) -> Vector2:
	return Vector2(p.x * rows.x - p.y * rows.y + rows.z, p.x * rows.y + p.y * rows.x + rows.w)


## Back from across() to the place in the tile.
static func place(rows: Vector4, q: Vector2) -> Vector2:
	var e := q.x - rows.z
	var s := q.y - rows.w
	return Vector2(e * rows.x + s * rows.y, -e * rows.y + s * rows.x)


## What grows at a place in a tile that was built, without TURNED. (Only every other cell: from afar the others are empty,
## and farms have to be the same from everywhere.)
static func at(t: Dictionary, p: Vector2) -> int:
	var crops: PackedByteArray = t.get("crops", PackedByteArray())
	if crops.is_empty():
		return NONE
	var m: int = t.m
	return crops[(clampi(int(p.y / 1000.0 * m), 0, m - 1) & ~1) * m + (clampi(int(p.x / 1000.0 * m), 0, m - 1) & ~1)] & 127
