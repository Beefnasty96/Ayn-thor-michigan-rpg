class_name StreetData
extends RefCounted
## What tools/streets.py found out about the state, one file per 32 km region: how much of a town every
## place is, and the fences that are on the map. Safe on worker threads.

const DIR := "res://data/streets"
const REGION := 32
const CELL := 125.0
const PER := 256                 ## town cells along one side of a region
const HEAD := 4

static var _regions := {}        ## Vector2i -> decompressed file (empty: none)
static var _lock := Mutex.new()


static func _region(r: Vector2i) -> PackedByteArray:
	_lock.lock()
	if not _regions.has(r):
		var path := "%s/%d_%d.bin" % [DIR, r.x, r.y]
		var raw := FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()
		if _regions.size() > 8:
			_regions.clear()
		_regions[r] = raw.decompress_dynamic(1 << 26, FileAccess.COMPRESSION_GZIP) if raw.size() > 0 else raw
	var out: PackedByteArray = _regions[r]
	_lock.unlock()
	return out


## How much of a town the places in and around a tile are, to ask often: see at(). 1.0 is like the older
## parts of a small city, 0.6 a loose suburb, 0 the country.
class Town:
	var q := PackedFloat32Array()    ## 12 x 12 cells, two beyond the tile on every side; row 0 is in the north
	var most := 0.0

	func at(p: Vector2) -> float:
		var x := clampf(p.x / CELL + 1.5, 0.0, 10.999)
		var y := clampf(p.y / CELL + 1.5, 0.0, 10.999)
		var c := int(x)
		var r := int(y)
		var k := r * 12 + c
		return lerpf(lerpf(q[k], q[k + 1], x - c), lerpf(q[k + 12], q[k + 13], x - c), y - r)


static func town(i: int, j: int) -> Town:
	var t := Town.new()
	t.q.resize(144)
	for r in 12:
		for c in 12:
			var x := i * 8 + c - 2
			var y := (j + 1) * 8 - 1 - (r - 2)
			var b := _region(Vector2i(floori(x / float(PER)), floori(y / float(PER))))
			var v := b[HEAD + posmod(y, PER) * PER + posmod(x, PER)] / 100.0 if b.size() > 0 else 0.0
			t.q[r * 12 + c] = v
			t.most = maxf(t.most, v)
	return t


## The mapped fences of a tile: [{"kind" (FenceKit), "high" (meters), "pts": PackedVector2Array}].
static func fences(i: int, j: int) -> Array:
	var out := []
	var b := _region(Vector2i(floori(i / float(REGION)), floori(j / float(REGION))))
	if b.is_empty():
		return out
	var o := HEAD + PER * PER
	var start := -1
	for k in b.decode_u16(o):
		var h := o + 2 + k * 6
		if b[h] == posmod(i, REGION) and b[h + 1] == posmod(j, REGION):
			start = b.decode_u32(h + 2)
			break
	if start < 0:
		return out
	var count := b.decode_u16(start)
	start += 2
	for k in count:
		var f := {"kind": b[start], "high": b[start + 1] * 0.05, "pts": PackedVector2Array()}
		var n := b[start + 2]
		start += 3
		for q in n:
			f.pts.append(Vector2(b.decode_s16(start), b.decode_s16(start + 2)) / 32.0)
			start += 4
		out.append(f)
	return out
