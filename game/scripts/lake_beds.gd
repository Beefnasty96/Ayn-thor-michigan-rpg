class_name LakeBeds
extends RefCounted
## How deep the water really is: surveyed depths of the Great Lakes, the inland lakes and the rivers, from
## tools/depths.py. The map packs only have beds of a made up depth; this lowers or raises them. The files are in
## data/depths, one per region of 32 x 32 tiles, for the whole state. Safe on worker threads.

const DIR := "res://data/depths"
const MAGIC := 0x3144494D              ## "MID1"
const POSTS := 129                     ## of a tile with land in it, along each edge
const OPEN := 8                        ## cells along the edge of a tile of open water
const BELOW := 300.0                   ## beds are counted from this far below the sea
const ROW := 16                        ## bytes per tile in the list at the start

static var _files := {}                ## Vector2i(region) -> PackedByteArray (empty: none)
static var _open := {}                 ## Vector2i(region) -> depths of its open water, unpacked
static var _lock := Mutex.new()


static func _file(r: Vector2i) -> PackedByteArray:
	_lock.lock()
	if not _files.has(r):
		if _files.size() > 8:
			_files.clear()
			_open.clear()
		var path := "%s/%d_%d.bin" % [DIR, r.x, r.y]
		var raw := FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()
		_files[r] = raw if raw.size() > 12 and raw.decode_u32(0) == MAGIC else PackedByteArray()
	var out: PackedByteArray = _files[r]
	_lock.unlock()
	return out


## Where tile k is in the file of its region: the offset of its row, or -1.
static func _row(b: PackedByteArray, k: Vector2i, r: Vector2i) -> int:
	if b.is_empty():
		return -1
	var want := (k.x - r.x * MapCatalog.REGION) * MapCatalog.REGION + k.y - r.y * MapCatalog.REGION
	var lo := 0
	var hi := b.decode_u16(4) - 1
	while lo <= hi:                    # the rows are in order
		var mid := (lo + hi) >> 1
		var at := 12 + mid * ROW
		var id := b.decode_u16(at)
		if id == want:
			return at
		if id < want:
			lo = mid + 1
		else:
			hi = mid - 1
	return -1


## Give a decoded tile its real beds. `sum` is what its heights in the map pack add up to: the depths belong to
## one version of the map, on any other ground they are left out.
static func apply(t: Dictionary, sum: int) -> void:
	var k := Vector2i(t.i, t.j)
	var r := MapCatalog.region_of(k)
	var b := _file(r)
	var at := _row(b, k, r)
	if at < 0 or int(t.n) != POSTS - 1 or b.decode_u32(at + 4) != sum & 0xFFFFFFFF:
		return
	var count := b.decode_u16(at + 2)
	var low := (POSTS * POSTS + 7) / 8           # after a bit for every post
	var high := low + count
	var from := b.decode_u32(at + 8)
	var d := b.slice(from, from + b.decode_u32(at + 12)).decompress(high + count, FileAccess.COMPRESSION_DEFLATE)
	if d.size() != high + count:
		return
	# Decimeters above -BELOW, as steps from one post with a new height to the next: all low bytes, then all high ones.
	var h: PackedFloat32Array = t.h
	var v := 0
	var q := 0
	for e in low:
		var bits := d[e]
		var p := e * 8
		while bits != 0:
			if bits & 1:
				v = (v + (d[low + q] | d[high + q] << 8)) & 0xFFFF
				h[p] = v * 0.1 - BELOW
				q += 1
			bits >>= 1
			p += 1
	t.h = h


## The bed of a tile of open water, (OPEN + 1)^2 heights, or [] if it isn't known.
static func open_bed(k: Vector2i, level: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var r := MapCatalog.region_of(k)
	var b := _file(r)
	if b.is_empty():
		return out
	_lock.lock()
	if not _open.has(r):
		var from := 12 + b.decode_u16(4) * ROW
		_open[r] = b.slice(from, from + b.decode_u32(8)).decompress(b.decode_u16(6) * _open_size(), FileAccess.COMPRESSION_DEFLATE) if b.decode_u16(6) > 0 else PackedByteArray()
	var all: PackedByteArray = _open[r]
	_lock.unlock()
	var want := (k.x - r.x * MapCatalog.REGION) * MapCatalog.REGION + k.y - r.y * MapCatalog.REGION
	for q in all.size() / _open_size():
		var at := q * _open_size()
		if all.decode_u16(at) == want:
			out.resize((OPEN + 1) * (OPEN + 1))
			for e in out.size():
				out[e] = level - all.decode_u16(at + 2 + e * 2) * 0.1
			break
	return out


static func _open_size() -> int:
	return 2 + (OPEN + 1) * (OPEN + 1) * 2
