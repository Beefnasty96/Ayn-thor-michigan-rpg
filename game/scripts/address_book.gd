class_name AddressBook
extends RefCounted
## The street addresses of Michigan, from tools/addresses.py: which numbers the buildings of a tile have, and
## finding an address somebody typed. The files are in data/addresses, for the whole state. Safe on worker threads.

const DIR := "res://data/addresses"
const REGION := 32
const TILE := 1000.0
## Flags of an address.
const ESTIMATED := 1             ## real street and ZIP code, the number is where the building is in the range of its block
const NO_BUILDING := 2           ## the map has no building there
const SUFFIX := 4
const ALSO := 8                  ## one more address of a building that has another number on it

const MOST := 30                 ## results of a search
## What people write out and the list has short (the other way round in names of cities).
const SHORT := {"street": "st", "avenue": "ave", "av": "ave", "road": "rd", "drive": "dr", "boulevard": "blvd", "court": "ct",
	"lane": "ln", "circle": "cir", "place": "pl", "parkway": "pkwy", "highway": "hwy", "trail": "trl", "terrace": "ter",
	"freeway": "fwy", "expressway": "expy", "square": "sq", "crossing": "xing", "cove": "cv", "point": "pt", "heights": "hts",
	"ridge": "rdg", "alley": "aly", "plaza": "plz"}
const WAYS := {"north": "n", "south": "s", "east": "e", "west": "w", "northeast": "ne", "northwest": "nw", "southeast": "se", "southwest": "sw"}
const LONG := {"st": "saint", "mt": "mount", "ft": "fort"}

static var _regions := {}        ## Vector2i -> decompressed file (empty: none)
static var _lock := Mutex.new()
static var _lines := PackedStringArray()     ## "Front St|49684|529_467,..." per street
static var _keys := PackedStringArray()      ## the same in small letters, in ABC order
static var _cities := {}         ## ZIP code -> names of the place, the most common first
static var _loading := Mutex.new()


## Reads whole numbers of 7 bits a byte.
class Reader:
	var b: PackedByteArray
	var o: int

	func _init(bytes: PackedByteArray, at: int) -> void:
		b = bytes
		o = at

	func number() -> int:
		var v := b[o] & 127
		var s := 7
		while b[o] > 127:
			o += 1
			v |= (b[o] & 127) << s
			s += 7
		o += 1
		return v


static func _region(r: Vector2i) -> PackedByteArray:
	_lock.lock()
	if not _regions.has(r):
		var path := "%s/%d_%d.bin" % [DIR, r.x, r.y]
		var raw := FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()
		if _regions.size() > 8:
			_regions.clear()
		_regions[r] = raw.decompress_dynamic(1 << 27, FileAccess.COMPRESSION_GZIP) if raw.size() > 0 else raw
	var out: PackedByteArray = _regions[r]
	_lock.unlock()
	return out


## Where a tile's addresses start in its region's file, -1: it has none.
static func _start(b: PackedByteArray, i: int, j: int) -> int:
	if b.size() < 6 or b.slice(0, 4).get_string_from_ascii() != "MIA1":
		return -1
	for k in b.decode_u16(4):
		var h := 6 + k * 6
		if b[h] == posmod(i, REGION) and b[h + 1] == posmod(j, REGION):
			return b.decode_u32(h + 2)
	return -1


## The addresses of a tile, or those on one street of it: [{"n": number, "suffix": "A", "street": line in the list of
## streets, "at": tile-local place (in the building), "flags"}], in the order of streets, then numbers.
static func read(i: int, j: int, only := -1) -> Array:
	var out := []
	var b := _region(Vector2i(floori(i / float(REGION)), floori(j / float(REGION))))
	var at := _start(b, i, j)
	if at < 0:
		return out
	var r := Reader.new(b, at)
	var street := 0
	for k in r.number():
		street += r.number()
		var size := r.number()
		var end := r.o + size
		if only >= 0 and street != only:
			if street > only:
				break
			r.o = end
			continue
		var n := 0
		while r.o < end:
			n += r.number()
			var p := b[r.o] | b[r.o + 1] << 8 | b[r.o + 2] << 16
			var a := {"n": n, "suffix": "", "street": street, "at": Vector2((p & 4095) + 0.5, (p >> 12) + 0.5) * 0.25, "flags": b[r.o + 3]}
			r.o += 4
			if a.flags & SUFFIX:
				a.suffix = b.slice(r.o + 1, r.o + 1 + b[r.o]).get_string_from_ascii()
				r.o += 1 + b[r.o]
			out.append(a)
	return out


## "1234", "1234A", "1234 1/2".
static func number_text(a: Dictionary) -> String:
	return "%d%s%s" % [a.n, " " if String(a.suffix).contains("/") else "", a.suffix]


# ------------------------------------------------------------------ the list of streets

## Reads the list of streets: takes a moment the first time, so not on the main thread.
static func load_list() -> bool:
	_loading.lock()
	if _lines.is_empty():
		var raw := FileAccess.get_file_as_bytes(DIR + "/streets.gz")
		if raw.size() > 0:
			var text := raw.decompress_dynamic(1 << 28, FileAccess.COMPRESSION_GZIP).get_string_from_ascii()
			var cut := text.find("\n\n")
			for line in text.substr(cut + 2).split("\n", false):
				var a := line.split("|")
				_cities[a[0]] = a.slice(1)
			text = text.left(cut)
			_keys = text.to_lower().split("\n")
			_lines = text.split("\n")
	_loading.unlock()
	return not _lines.is_empty()


static var _raw := PackedByteArray()         ## the list as it is written, and where each line of it starts: for single names
static var _starts := PackedInt32Array()


## The name of one street, without reading the whole list into memory as text. Takes a moment the first time: for worker threads.
static func one_name(id: int) -> String:
	_loading.lock()
	if _starts.is_empty():
		var packed := FileAccess.get_file_as_bytes(DIR + "/streets.gz")
		if packed.size() > 0:
			_raw = packed.decompress_dynamic(1 << 28, FileAccess.COMPRESSION_GZIP)
			var at := 0
			while at >= 0 and at < _raw.size() and _raw[at] != 10:
				_starts.append(at)
				at = _raw.find(10, at) + 1
			_raw = _raw.slice(0, at)
	var out := ""
	if id >= 0 and id < _starts.size():
		out = _raw.slice(_starts[id], _raw.find(124, _starts[id])).get_string_from_ascii()
	_loading.unlock()
	return out


## "412 Maple St", the address of a building, or "". ring: its walls in the tile. For worker threads.
static func of_building(k: Vector2i, ring: PackedVector2Array) -> String:
	var box := Rect2(ring[0], Vector2.ZERO)
	for p in ring:
		box = box.expand(p)
	var best := {}
	var best_d := 3.0
	for a: Dictionary in read(k.x, k.y):
		if a.flags & (NO_BUILDING | ALSO) or not box.grow(3.0).has_point(a.at):
			continue
		var d := 0.0
		if not Geometry2D.is_point_in_polygon(a.at, ring):
			d = INF
			for q in ring.size():
				d = minf(d, (a.at as Vector2).distance_to(Geometry2D.get_closest_point_to_segment(a.at, ring[q], ring[(q + 1) % ring.size()])))
		if best.is_empty() and d <= best_d or d < best_d:
			best_d = d
			best = a
	var name_ := one_name(best.street) if not best.is_empty() else ""
	return "" if name_ == "" else "%s %s" % [number_text(best), name_]


static func street_name(id: int) -> String:
	return _lines[id].get_slice("|", 0) if id < _lines.size() else ""


## "Traverse City, MI 49684"
static func place_name(id: int) -> String:
	var zip := _lines[id].get_slice("|", 1)
	var city: PackedStringArray = _cities.get(zip, PackedStringArray())
	return ("%s, MI %s" % [city[0], zip] if not city.is_empty() else "MI " + zip).strip_edges()


static func _tiles(id: int) -> Array:
	var out := []
	for t in _lines[id].get_slice("|", 2).split(","):
		out.append(Vector2i(int(t.get_slice("_", 0)), int(t.get_slice("_", 1))))
	return out


# ------------------------------------------------------------------ finding what was typed

## The streets that go with what was typed, without a house number: [line, ...].
static func _streets(words: PackedStringArray, city_words: PackedStringArray, split: bool) -> Array:
	var found := {}
	var zip := ""
	var rest := Array(city_words)
	# Without a comma it isn't clear where the city begins: try the longest street first.
	for k in range(words.size(), 0, -1):
		var town := rest if split else Array(words.slice(k))
		zip = ""
		var parts := []
		for w: String in town:
			if w.length() == 5 and w.is_valid_int():
				zip = w
			elif not (w in ["mi", "michigan", "usa"] and not parts.is_empty() or w == "mi"):
				parts.append(LONG.get(w, w))
		var city := " ".join(parts)
		for q in _spellings(words.slice(0, k)):
			for way: String in ["", "n ", "s ", "e ", "w ", "ne ", "nw ", "se ", "sw "]:
				var start: String = way + String(q)
				var whole := k < words.size() or split       # more follows, so the last word is complete
				var at := _keys.bsearch(start)
				while at < _keys.size() and _keys[at].begins_with(start) and found.size() < 3000:
					var after := _keys[at].unicode_at(start.length())
					if (not whole or after == 32 or after == 124) and _in_city(at, city, zip):
						found[at] = true
					at += 1
		if split or not found.is_empty():
			break
	return found.keys()


## The ways the list may spell a street: as typed, or shorter.
static func _spellings(words: PackedStringArray) -> Array:
	var all := [Array(words), [], []]
	for k in words.size():
		var w := words[k]
		all[1].append(SHORT.get(w, w) if k > 0 else w)
		all[2].append(SHORT.get(w, WAYS.get(w, w)) if k > 0 else WAYS.get(w, w))
	var out := []
	for a: Array in all:
		var s := " ".join(a)
		if not s in out:
			out.append(s)
	return out


static func _in_city(id: int, city: String, zip: String) -> bool:
	if city == "" and zip == "":
		return true
	var z := _keys[id].get_slice("|", 1)
	if zip != "":
		return z == zip
	for name: String in _cities.get(z, []):
		var words := []
		for w in name.to_lower().split(" ", false):
			words.append(LONG.get(w, w))
		if " ".join(words).begins_with(city):
			return true
	return false


## Finds an address the way people write it: "415 e front st, traverse city", "415 East Front Street 49684", "415 front".
## `here`: where the player is, in world meters. `stale` says that nobody waits for the answer any more.
## [{"title", "place", "note", "w": world meters, "at": tile-local, "k": tile, "flags"}], the best first.
static func find(text: String, here: Vector2, stale := Callable()) -> Array:
	if not load_list():
		return []
	var typed := text.to_lower().replace(".", " ").replace("#", " ").strip_edges()
	var route := RegEx.create_from_string("\\b(us|m) ?(\\d+)\\b")         # "US 41", "M72": the list has US-41, M-72
	typed = route.sub(typed, "$1-$2", true)
	var split := typed.contains(",")
	var words := typed.get_slice(",", 0).split(" ", false)
	var city := typed.substr(typed.find(",") + 1).replace(",", " ").split(" ", false) if split else PackedStringArray()
	if words.is_empty():
		return []
	var number := -1
	var suffix := ""
	var streets := []
	var digits := words[0].rstrip("abcdefghijklmnopqrstuvwxyz")
	if digits.is_valid_int() and words[0].length() - digits.length() < 2 and digits.length() < 7 and words.size() > 1:
		number = int(digits)
		suffix = words[0].substr(digits.length()).to_upper()
		var name := words.slice(1)
		if name.size() > 1 and name[0] == "1/2":
			suffix = name[0]
			name = name.slice(1)
		streets = _streets(name, city, split)
	var named := _only_streets(_streets(words, city, split), here)       # "8 Mile Rd" is a street, too
	if number < 0 and not split:
		# Airports, lighthouses and campgrounds, too: before the streets if that is what somebody means, else after the first few.
		var camps := Airfields.find(words, here) + Lighthouses.find(words, here) + Campgrounds.find(words, here)
		var first := words.size() > 1 or words[0].begins_with("camp") or words[0].begins_with("airp") or words[0].begins_with("lighth") or named.is_empty()
		var few := named.slice(0, 0 if first else 4)
		named = few + camps + named.slice(few.size())
	if number < 0 or streets.is_empty():
		return named.slice(0, MOST)
	# By region, so that each file is opened once.
	var todo := {}
	for id: int in streets:
		for k: Vector2i in _tiles(id):
			var r := Vector2i(floori(k.x / float(REGION)), floori(k.y / float(REGION)))
			if not todo.has(r):
				todo[r] = []
			todo[r].append([id, k])
	var best := {}                       # street -> its address nearest to the number
	for r: Vector2i in todo:
		if stale.is_valid() and stale.call():
			return []
		for e: Array in todo[r]:
			for a: Dictionary in read(e[1].x, e[1].y, e[0]):
				var off := absi(int(a.n) - number) * 4.0 + (0.0 if a.suffix == suffix else 1.0) + (0.5 if a.flags & NO_BUILDING else 0.0)
				if not best.has(e[0]) or off < float(best[e[0]].off):
					a["off"] = off
					a["k"] = e[1]
					best[e[0]] = a
	var out := []
	for id: int in best:
		var a: Dictionary = best[id]
		var w := _world(a.k, a.at)
		var exact := int(a.n) == number
		# Exact ones first, then by how far away they are; a number that isn't there counts by how far off it is.
		out.append({"title": "%s %s" % [number_text(a), street_name(id)], "place": place_name(id), "w": w, "k": a.k, "at": a.at, "flags": a.flags,
			"note": "" if exact else "nearest to %d" % number, "rank": w.distance_to(here) + (0.0 if exact else 1e7 + absi(int(a.n) - number) * 5e3)})
	out.sort_custom(func(p, q): return p.rank < q.rank)
	if not out.is_empty() and float(out[0].rank) < 1e7:
		out = out.filter(func(p): return float(p.rank) < 1e7)
	elif not named.is_empty():
		out.clear()
	return (named + out).slice(0, MOST)


## Streets when no number was typed: each leads to a building in its middle.
static func _only_streets(streets: Array, here: Vector2) -> Array:
	var out := []
	for id: int in streets:
		var tiles := _tiles(id)
		var k: Vector2i = tiles[tiles.size() / 2]
		out.append({"id": id, "k": k, "rank": _world(k, Vector2(500, 500)).distance_to(here)})
	out.sort_custom(func(p, q): return p.rank < q.rank)
	out = out.slice(0, MOST)
	for e: Dictionary in out:
		var on := read(e.k.x, e.k.y, e.id)
		var a: Dictionary = on[on.size() / 2]
		e.merge({"title": street_name(e.id), "place": place_name(e.id), "w": _world(e.k, a.at), "at": a.at, "flags": a.flags, "note": "street"})
	return out


static func _world(k: Vector2i, at: Vector2) -> Vector2:
	return Vector2(k.x * TILE + at.x, (k.y + 1) * TILE - at.y)
