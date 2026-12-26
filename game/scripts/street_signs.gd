class_name StreetSigns
extends RefCounted
## Stop and yield signs, street name plates and traffic lights of a tile. Where they stand comes
## from tools/signs.py (data/signs, one file per 32 km region, for the whole state); here they are
## put on the ground and turned into meshes. One material draws them all (sign.gdshader): the
## lettering is in textures/signs.png and the lights change in the shader.

const DIR := "res://data/signs"
const REGION := 32
const PER_SIDE := 4              ## a tile's signs are drawn in 4 x 4 pieces
const STOP := 1
const YIELD := 2
const ALL_WAY := 4
const WIRES := 1
const FLASHING := 2
## Exit signs.
const LEFT := 1
const OVERHEAD := 2
const GORE := 4
const ARROW := 8

## Meters. Real sizes, except that the name plates are a bit bigger to be readable on a handheld.
const STOP_SIZE := 0.76
const YIELD_SIZE := 0.91
const SIGN_LOW := 2.05           ## bottom edge of a sign
const PLATE_H := 0.27
const SIGN_ROOM := 0.45         ## between a street name and the traffic lights beside it
const LIGHTS_LOW := 5.3          ## bottom of the lights above the junction
const HEAD := Vector3(0.34, 1.02, 0.2)
const LENS := 0.135
const CAPS := 0.46               ## capital letters on exit signs
const LINE := 0.76               ## one line on them
const OVER_ROAD := 5.6           ## bottom of a sign above the road

## Alpha below 1: reflecting, stays readable in the shade.
const RED := Color(0.72, 0.07, 0.11, 0.5)
const GREEN := Color(0.0, 0.39, 0.24, 0.5)
const WHITE := Color(0.90, 0.90, 0.88, 0.5)
const STEEL := Color(0.60, 0.62, 0.63)
const BACK := Color(0.52, 0.54, 0.55)
const CABLE := Color(0.12, 0.12, 0.13)
const HOUSING := Color(0.80, 0.58, 0.06)
const FACE := Color(0.05, 0.05, 0.06)
const LENSES := [Color(0.95, 0.08, 0.05), Color(1.0, 0.66, 0.05), Color(0.10, 0.90, 0.45)]

static var _regions := {}        ## Vector2i -> decompressed file (empty: none)
static var _lock := Mutex.new()


# ------------------------------------------------------------------ data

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


## The signs of a tile (safe on worker threads). See pack_tile in tools/signs.py for the format.
## {"posts": [{"at", "kind", "way", "plates": [[text, way], ...]}],
##  "lights": [{"at", "style", "start", "poles": [Vector2], "spans": [{"a", "end", "b", "way",
##              "phase", "name", "sign", "heads": [0..1]}]}],
##  "exits": [{"at", "kind", "way", "number", "lines": [text]}]}, places in tile-local meters.
static func read(i: int, j: int) -> Dictionary:
	var out := {"posts": [], "lights": [], "exits": []}
	var b := _region(Vector2i(floori(i / float(REGION)), floori(j / float(REGION))))
	if b.size() < 6 or b.slice(0, 4).get_string_from_ascii() != "MIS2":
		return out
	var o := -1
	for k in b.decode_u16(4):
		var h := 6 + k * 6
		if b[h] == posmod(i, REGION) and b[h + 1] == posmod(j, REGION):
			o = b.decode_u32(h + 2)
			break
	if o < 0:
		return out
	var names := [""]
	var count := b.decode_u16(o)
	o += 2
	for k in count:
		names.append(b.slice(o + 1, o + 1 + b[o]).get_string_from_ascii())
		o += 1 + b[o]
	count = b.decode_u16(o)
	o += 2
	for k in count:
		var post := {"at": Vector2(b.decode_u16(o), b.decode_u16(o + 2)) / 64.0, "kind": b[o + 4], "way": _way(b[o + 5]), "plates": []}
		var plates := b[o + 6]
		o += 7
		for q in plates:
			post.plates.append([names[b.decode_u16(o)], _way(b[o + 2])])
			o += 3
		out.posts.append(post)
	count = b.decode_u16(o)
	o += 2
	for k in count:
		var at := Vector2(b.decode_u16(o), b.decode_u16(o + 2)) / 64.0
		var set_ := {"at": at, "style": b[o + 4], "start": b[o + 5], "poles": [], "spans": []}
		var n := b[o + 6]
		o += 7
		for q in n:
			set_.poles.append(at + _cm(b, o))
			o += 4
		n = b[o]
		o += 1
		for q in n:
			var span := {"a": b[o], "end": at + _cm(b, o + 1), "b": b[o + 5] if b[o + 5] < 255 else -1, "way": _way(b[o + 6]),
				"phase": b[o + 7], "name": names[b.decode_u16(o + 8)], "sign": b[o + 10] / 255.0, "heads": []}
			var heads := b[o + 11]
			o += 12
			for e in heads:
				span.heads.append(b[o + e] / 255.0)
			o += heads
			set_.spans.append(span)
		out.lights.append(set_)
	count = b.decode_u16(o)
	o += 2
	for k in count:
		var e := {"at": Vector2(b.decode_u16(o), b.decode_u16(o + 2)) / 64.0, "kind": b[o + 4], "way": _way(b[o + 5]),
			"number": names[b.decode_u16(o + 6)], "lines": []}
		var n := b[o + 8]
		o += 9
		for q in n:
			e.lines.append(names[b.decode_u16(o)])
			o += 2
		out.exits.append(e)
	return out


static func _cm(b: PackedByteArray, o: int) -> Vector2:
	return Vector2(b.decode_s16(o), b.decode_s16(o + 2)) / 100.0


## A direction of travel in the scene.
static func _way(a: int) -> Vector3:
	var r := a * TAU / 256.0
	return Vector3(cos(r), 0.0, -sin(r))


# ------------------------------------------------------------------ meshes

## Collects geometry for one mesh. Everything is drawn from both sides, so winding is free.
class Kit:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()

	func put(p: Vector3, nrm: Vector3, col: Color, tex := SignArt.BLANK, lamp := Vector2.ZERO) -> void:
		v.append(p)
		n.append(nrm)
		c.append(col)
		uv.append(tex / SignArt.SIZE)
		uv2.append(lamp)

	func quad(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, nrm: Vector3, col: Color) -> void:
		var o := v.size()
		for p: Vector3 in [p0, p1, p2, p3]:
			put(p, nrm, col)
		idx.append_array([o, o + 1, o + 2, o, o + 2, o + 3])

	## A piece of the sign picture, `size` meters, seen along `way`. `mirror` flips it.
	func picture(mid: Vector3, way: Vector3, size: Vector2, art: Rect2, col: Color, mirror := false) -> void:
		var r := way.cross(Vector3.UP) * size.x * 0.5
		var u := Vector3.UP * size.y * 0.5
		var x0 := art.end.x if mirror else art.position.x
		var x1 := art.position.x if mirror else art.end.x
		var o := v.size()
		put(mid - r + u, -way, col, Vector2(x0, art.position.y))
		put(mid + r + u, -way, col, Vector2(x1, art.position.y))
		put(mid + r - u, -way, col, Vector2(x1, art.end.y))
		put(mid - r - u, -way, col, Vector2(x0, art.end.y))
		idx.append_array([o, o + 1, o + 2, o, o + 2, o + 3])

	## A flat outline (corners from -1 to 1, y up) seen along `way`; art = null: plain.
	func plate(mid: Vector3, way: Vector3, half: Vector2, corners: PackedVector2Array, col: Color, art = null, lamp := Vector2.ZERO) -> void:
		var r := way.cross(Vector3.UP) * half.x
		var o := v.size()
		for q in corners:
			var tex := SignArt.BLANK
			if art != null:
				tex = art.position + art.size * Vector2(0.5 + 0.5 * q.x, 0.5 - 0.5 * q.y)
			put(mid + r * q.x + Vector3.UP * half.y * q.y, -way, col, tex, lamp)
		for q in range(1, corners.size() - 1):
			idx.append_array([o, o + q, o + q + 1])

	## An open tube between two points.
	func tube(a: Vector3, b: Vector3, ra: float, rb: float, sides: int, col: Color) -> void:
		var d := (b - a).normalized()
		var x := d.cross(Vector3.RIGHT if absf(d.x) < 0.7 else Vector3.FORWARD).normalized()
		var y := d.cross(x)
		var o := v.size()
		for q in sides:
			var s := x * cos(TAU * q / sides) + y * sin(TAU * q / sides)
			put(a + s * ra, s, col)
			put(b + s * rb, s, col)
		for q in sides:
			var e := (q + 1) % sides
			idx.append_array([o + q * 2, o + q * 2 + 1, o + e * 2 + 1, o + q * 2, o + e * 2 + 1, o + e * 2])

	## A box standing upright, its front seen along `way`.
	func box(mid: Vector3, way: Vector3, size: Vector3, col: Color, front: Color) -> void:
		var r := way.cross(Vector3.UP) * size.x * 0.5
		var u := Vector3.UP * size.y * 0.5
		var f := way * size.z * 0.5
		quad(mid - r + u - f, mid + r + u - f, mid + r - u - f, mid - r - u - f, -way, front)
		quad(mid - r + u + f, mid + r + u + f, mid + r - u + f, mid - r - u + f, way, col)
		quad(mid + r + u - f, mid + r + u + f, mid + r - u + f, mid + r - u - f, r.normalized(), col)
		quad(mid - r + u - f, mid - r + u + f, mid - r - u + f, mid - r - u - f, -r.normalized(), col)
		quad(mid - r + u - f, mid + r + u - f, mid + r + u + f, mid - r + u + f, Vector3.UP, col)
		quad(mid - r - u - f, mid + r - u - f, mid + r - u + f, mid - r - u + f, Vector3.DOWN, col)

	## A street name plate `high` meters high, at most `wide` wide, read along `way`.
	func name_plate(mid: Vector3, way: Vector3, text: String, high: float, wide: float) -> void:
		var scale := high / SignArt.PLATE
		var px := text_width(text)
		var squeeze := minf(1.0, wide / (px * scale))
		var r := way.cross(Vector3.UP)
		var at := -px * scale * squeeze * 0.5
		for q in range(-1, text.length() + 1):
			var code := SignArt.END if q < 0 or q == text.length() else clampi(text.unicode_at(q) - 32, 0, 94)
			var w: float = SignArt.LETTERS[code * 3 + 2]
			var art := Rect2(SignArt.LETTERS[code * 3], SignArt.ROWS_TOP + SignArt.ROW * SignArt.LETTERS[code * 3 + 1], w, SignArt.PLATE)
			w *= scale * squeeze
			picture(mid + r * (at + w * 0.5), way, Vector2(w, high), art, GREEN, q >= 0 and code == SignArt.END)
			at += w

	## Plain lettering, capitals `caps` meters high, squeezed to at most `wide`. `side` -1: `mid` is
	## its left end, 0: its middle.
	func words(mid: Vector3, way: Vector3, text: String, caps: float, wide: float, side := 0) -> void:
		var scale := caps / SignArt.CAPS
		var px := text_width(text) - 2.0 * SignArt.LETTERS[SignArt.END * 3 + 2]
		var squeeze := minf(1.0, wide / (px * scale))
		var r := way.cross(Vector3.UP)
		var at := -px * scale * squeeze * 0.5 if side == 0 else 0.0
		for q in text.length():
			var code := clampi(text.unicode_at(q) - 32, 0, 94)
			var w: float = SignArt.LETTERS[code * 3 + 2]
			var art := Rect2(SignArt.LETTERS[code * 3], SignArt.ROWS_TOP + SignArt.ROW * SignArt.LETTERS[code * 3 + 1] + SignArt.INNER.x,
				w, SignArt.INNER.y - SignArt.INNER.x)
			w *= scale * squeeze
			if code > 0:
				picture(mid + r * (at + w * 0.5), way, Vector2(w, art.size.y * scale), art, GREEN)
			at += w

	## A green panel with a white line along its edge.
	func panel(mid: Vector3, way: Vector3, size: Vector2) -> void:
		box(mid + way * 0.03, way, Vector3(size.x, size.y, 0.06), BACK, GREEN)
		var r := way.cross(Vector3.UP)
		var p := mid - way * 0.015
		var h := size * 0.5 - Vector2(0.05, 0.05)
		for s: float in [-1.0, 1.0]:
			var y := Vector3.UP * h.y * s
			var x := r * h.x * s
			quad(p + y - r * h.x, p + y + r * h.x, p + y * (1.0 - 0.05 / h.y) + r * h.x, p + y * (1.0 - 0.05 / h.y) - r * h.x, -way, WHITE)
			quad(p + x + Vector3.UP * h.y, p + x * (1.0 - 0.05 / h.x) + Vector3.UP * h.y, p + x * (1.0 - 0.05 / h.x) - Vector3.UP * h.y,
				p + x - Vector3.UP * h.y, -way, WHITE)

	static func text_width(text: String) -> float:
		var px: float = 2.0 * SignArt.LETTERS[SignArt.END * 3 + 2]
		for q in text.length():
			px += SignArt.LETTERS[clampi(text.unicode_at(q) - 32, 0, 94) * 3 + 2]
		return px

	func mesh() -> ArrayMesh:
		if idx.is_empty():
			return null
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m


static func _ring(n: int, turn: float, r := 1.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in n:
		out.append(Vector2(sin(TAU * (q + turn) / n), cos(TAU * (q + turn) / n)) * r)
	return out


## Everything for a tile: {"signs": [mesh, ...], "plates": [mesh, ...] (names, seen from less far),
## "shape": the poles of the lights, to bump into}. `occ`: InteriorBuilder.building_grid.
static func build(t: Dictionary, occ: Dictionary) -> Dictionary:
	var data := read(t.i, t.j)
	if data.posts.is_empty() and data.lights.is_empty() and data.exits.is_empty():
		return {}
	var kits := {}
	var names := {}
	var solid := PackedVector3Array()
	for post: Dictionary in data.posts:
		_post(t, occ, post, _piece(kits, post.at), _piece(names, post.at))
	for set_: Dictionary in data.lights:
		_lights(t, occ, set_, _piece(kits, set_.at), _piece(names, set_.at), solid)
	for e: Dictionary in data.exits:
		_exit(t, occ, e, _piece(kits, e.at), _piece(names, e.at), solid)
	var out := {"signs": [], "plates": []}
	for k: Kit in kits.values():
		var m := k.mesh()
		if m != null:
			out.signs.append(m)
	for k: Kit in names.values():
		var m := k.mesh()
		if m != null:
			out.plates.append(m)
	if not solid.is_empty():
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(solid)
		out["shape"] = shape
	return out


static func _piece(kits: Dictionary, at: Vector2) -> Kit:
	var k := Vector2i((at / (MapTileBuilder.TILE / PER_SIDE)).floor())
	if not kits.has(k):
		kits[k] = Kit.new()
	return kits[k]


## Out of a building's way, towards the road.
static func _outside(occ: Dictionary, p: Vector2, to_road: Vector2) -> Vector2:
	for step in 4:
		if not InteriorBuilder._inside_other(occ, p + to_road * step * 0.35, -1):
			return p + to_road * step * 0.35
	return p


static func _post(t: Dictionary, occ: Dictionary, post: Dictionary, kit: Kit, names: Kit) -> void:
	var way: Vector3 = post.way
	var right := way.cross(Vector3.UP)
	var at := _outside(occ, post.at, -Vector2(right.x, right.z))
	var foot := Vector3(at.x, MapTileBuilder.height_at(t, at.x, at.y), at.y)
	var kind: int = post.kind
	var top := SIGN_LOW
	var front := foot - way * 0.04
	if kind & STOP:
		var half := STOP_SIZE * 0.5
		var mid := front + Vector3.UP * (SIGN_LOW + half)
		var eight := _ring(8, 0.5, 1.0 / cos(PI / 8.0))
		kit.plate(mid, way, Vector2(half, half), eight, RED, SignArt.STOP)
		kit.plate(mid + way * 0.012, -way, Vector2(half, half), eight, BACK)
		top += STOP_SIZE
		if kind & ALL_WAY:
			var size := Vector2(0.6, 0.2)
			var low := front + Vector3.UP * (SIGN_LOW - 0.12)
			kit.picture(low, way, size, SignArt.ALL_WAY, RED)
			kit.quad(low + way * 0.012 + right * 0.3 + Vector3.UP * 0.1, low + way * 0.012 - right * 0.3 + Vector3.UP * 0.1,
				low + way * 0.012 - right * 0.3 - Vector3.UP * 0.1, low + way * 0.012 + right * 0.3 - Vector3.UP * 0.1, way, BACK)
	elif kind & YIELD:
		var high := YIELD_SIZE * sqrt(3.0) / 2.0
		var mid := front + Vector3.UP * (SIGN_LOW + high * 0.5)
		var three := PackedVector2Array([Vector2(-1, 1), Vector2(1, 1), Vector2(0, -1)])
		kit.plate(mid, way, Vector2(YIELD_SIZE, high) * 0.5, three, RED, SignArt.YIELD)
		kit.plate(mid + way * 0.012, way, Vector2(YIELD_SIZE, high) * 0.5, three, BACK)
		top += high
	else:
		top += 0.35
	var z := top + 0.02
	for plate: Array in post.plates:
		var text: String = plate[0]
		var along: Vector3 = plate[1]
		var face := along.cross(Vector3.UP)
		var mid := foot + Vector3.UP * (z + PLATE_H * 0.5)
		names.name_plate(mid - face * 0.008, face, text, PLATE_H, 2.4)
		names.name_plate(mid + face * 0.008, -face, text, PLATE_H, 2.4)
		z += PLATE_H + 0.02
	kit.tube(foot - Vector3.UP * 0.4, foot + Vector3.UP * (top + 0.02), 0.032, 0.032, 4, STEEL)


## The green signs at highway exits.
static func _exit(t: Dictionary, occ: Dictionary, e: Dictionary, kit: Kit, names: Kit, solid: PackedVector3Array) -> void:
	var at: Vector2 = e.at
	if InteriorBuilder._inside_other(occ, at, -1):
		return
	var kind: int = e.kind
	var way: Vector3 = e.way
	var right := way.cross(Vector3.UP)
	var left := bool(kind & LEFT)
	var scale := CAPS / SignArt.CAPS
	var tab := "EXIT " + String(e.number)
	var lines: Array = e.lines
	var wide := 1.7
	for text: String in lines:
		wide = maxf(wide, minf(Kit.text_width(text) * scale, 7.0) + 0.5)
	var arrow := 0.0
	if kind & ARROW:
		arrow = 0.75 if kind & GORE else 1.25
	var size := Vector2(wide + (0.0 if kind & GORE else arrow), lines.size() * LINE + 0.34)
	if kind & GORE:
		size = Vector2(maxf(Kit.text_width(tab) * scale + 0.3, 1.7), LINE + 1.05)
	var mid := Vector3(at.x, 0.0, at.y)
	var ground := MapTileBuilder.height_at(t, at.x, at.y)
	var span := right * size.x * 0.32
	if kind & OVERHEAD:
		# On a mast beside the road, its arms reaching over the lanes.
		var foot := mid
		mid += right * (size.x * 0.5 + 1.0) * (1.0 if left else -1.0)
		mid.y = MapTileBuilder.height_at(t, mid.x, mid.z) + OVER_ROAD + size.y * 0.5
		var a := Vector3(foot.x, ground - 0.5, foot.z)
		var b := Vector3(foot.x, mid.y + size.y * 0.5, foot.z)
		kit.tube(a, b, 0.22, 0.17, 7, STEEL)
		for s in 4:
			var u := Vector3(cos(TAU * s / 4.0), 0, sin(TAU * s / 4.0)) * 0.25
			var w := Vector3(cos(TAU * (s + 1) / 4.0), 0, sin(TAU * (s + 1) / 4.0)) * 0.25
			solid.append_array([a + u, b + u, b + w, a + u, b + w, a + w])
		for s: float in [-0.3, 0.3]:
			var arm := Vector3(foot.x, mid.y + size.y * s, foot.z) + way * 0.2
			kit.tube(arm, arm + (mid - foot) * Vector3(1, 0, 1) + (mid - foot).normalized() * Vector3(1, 0, 1) * size.x * 0.4, 0.09, 0.07, 5, STEEL)
	else:
		for s: float in [-1.0, 1.0]:
			ground = maxf(ground, MapTileBuilder.height_at(t, mid.x + span.x * s, mid.z + span.z * s))
		mid.y = ground + (1.5 if kind & GORE else 2.1) + size.y * 0.5
		for s: float in [-1.0, 1.0]:
			var foot := mid + span * s + way * 0.12
			foot.y = MapTileBuilder.height_at(t, foot.x, foot.z) - 0.4
			kit.tube(foot, Vector3(foot.x, mid.y + size.y * 0.42, foot.z), 0.07, 0.07, 5, STEEL)
	kit.panel(mid, way, size)
	var ink := mid - way * 0.03
	var turn := right * (-1.0 if left else 1.0)
	if kind & GORE:
		names.words(ink + Vector3.UP * (size.y * 0.5 - 0.5), way, tab, CAPS, size.x - 0.3)
		names.picture(ink - Vector3.UP * (size.y * 0.5 - 0.58), way, Vector2(0.85, 0.85), SignArt.ARROW, GREEN, left)
		return
	var x := ink - turn * arrow * 0.5
	for k in lines.size():
		names.words(x + Vector3.UP * (size.y * 0.5 - 0.17 - LINE * (k + 0.5)), way, lines[k], CAPS, size.x - arrow - 0.4)
	if arrow > 0.0:
		names.picture(ink + turn * (size.x * 0.5 - 0.75), way, Vector2(1.0, 1.0), SignArt.ARROW, GREEN, left)
	if e.number != "":
		# The number on a tab, on the side of the exit.
		var w := Kit.text_width(tab) * scale * 0.85 + 0.3
		var top := mid + Vector3.UP * (size.y * 0.5 + 0.33) + turn * (size.x - w) * 0.5
		kit.panel(top, way, Vector2(w, 0.66))
		names.words(top - way * 0.03, way, tab, CAPS * 0.85, w - 0.2)


static func _lights(t: Dictionary, occ: Dictionary, set_: Dictionary, kit: Kit, names: Kit, solid: PackedVector3Array) -> void:
	var c: Vector2 = set_.at
	var level := MapTileBuilder.height_at(t, c.x, c.y)
	var wires: bool = set_.style & WIRES
	var high := LIGHTS_LOW + HEAD.y + (0.75 if wires else 0.18)      # of the wire or arm over the road
	var feet: Array[Vector2] = []
	var tops := PackedFloat32Array()
	for p: Vector2 in set_.poles:
		var q := _outside(occ, p, (c - p).normalized())
		feet.append(q)
		var ground := MapTileBuilder.height_at(t, q.x, q.y)
		var top := maxf(level + high + (0.55 if wires else 0.0), ground + 4.0)
		tops.append(top)
		var a := Vector3(q.x, ground - 0.5, q.y)
		var b := Vector3(q.x, top + 0.25, q.y)
		kit.tube(a, b, 0.14, 0.10, 6, STEEL)
		kit.box(Vector3(q.x, ground + 0.12, q.y), Vector3.FORWARD, Vector3(0.42, 0.24, 0.42), STEEL.darkened(0.25), STEEL.darkened(0.25))
		for s in 4:
			var u := Vector3(cos(TAU * s / 4.0), 0, sin(TAU * s / 4.0)) * 0.17
			var w := Vector3(cos(TAU * (s + 1) / 4.0), 0, sin(TAU * (s + 1) / 4.0)) * 0.17
			solid.append_array([a + u, b + u, b + w, a + u, b + w, a + w])
	var taken := _heads_at(set_, feet)
	for span: Dictionary in set_.spans:
		var pa := feet[span.a]
		var pb: Vector2 = feet[span.b] if span.b >= 0 else span.end
		var a := Vector3(pa.x, tops[span.a] - 0.05, pa.y)
		var b := Vector3(pb.x, (tops[span.b] if span.b >= 0 else level + high + 0.12) - 0.05, pb.y)
		var sag := 0.5 if span.b >= 0 else 0.0
		var way: Vector3 = span.way
		if span.b >= 0:
			var from := a
			for q in range(1, 9):
				var to := _hang(a, b, sag, q / 8.0)
				kit.tube(from, to, 0.025, 0.025, 3, CABLE)
				from = to
		else:
			kit.tube(a, b, 0.075, 0.045, 5, STEEL)
		for f: float in span.heads:
			var from := _hang(a, b, sag, f)
			var mid := Vector3(from.x, level + LIGHTS_LOW + HEAD.y * 0.5, from.z)
			mid.y = minf(mid.y, from.y - HEAD.y * 0.5 - 0.08)
			kit.tube(from, mid + Vector3.UP * HEAD.y * 0.5, 0.025, 0.025, 3, CABLE)
			_head(kit, mid, way, int(span.phase), int(set_.start), bool(set_.style & FLASHING))
		if span.name != "":
			var w := minf(Kit.text_width(span.name) * 0.40 / SignArt.PLATE, 2.6)
			var f := _free_place(pa, pb, way, w, span.sign, taken)
			var over := f < 0.0            # no room between the lights: it stands on the wire
			var from := _hang(a, b, sag, span.sign if over else f)
			var mid := Vector3(from.x, from.y + 0.32 if over else minf(level + LIGHTS_LOW + 0.55, from.y - 0.3), from.z) - way * 0.09
			names.name_plate(mid, way, span.name, 0.40, 2.6)
			kit.box(mid + way * 0.02, way, Vector3(w, 0.40, 0.02), BACK, GREEN)
			if not over:
				taken.append([Vector2(from.x, from.z), w * 0.5, way])
			if span.b >= 0 or over:
				for side: float in [-0.35, 0.35]:
					var e := way.cross(Vector3.UP) * w * side
					kit.tube(mid + e + way * 0.03 + Vector3.UP * (-0.2 if over else 0.2), from + e, 0.012, 0.012, 3, CABLE)


## Where the lights of a junction hang, of all its wires (two may share one): [[place, half the width], ...]
static func _heads_at(set_: Dictionary, feet: Array[Vector2]) -> Array:
	var out := []
	for span: Dictionary in set_.spans:
		var a := feet[span.a]
		var b: Vector2 = feet[span.b] if span.b >= 0 else span.end
		for f: float in span.heads:
			out.append([a.lerp(b, f), HEAD.x * 0.5])
	return out


## Where on the wire from a to b a name `wide` meters long has nothing in front of it, as near as can be to
## `wish` (0 to 1), or -1. `taken`: see _heads_at().
static func _free_place(a: Vector2, b: Vector2, way: Vector3, wide: float, wish: float, taken: Array) -> float:
	var length := a.distance_to(b)
	if length < 0.1:
		return wish
	var right := Vector2(way.cross(Vector3.UP).x, way.cross(Vector3.UP).z).normalized()
	var best := -1.0
	for k in ceili(length / 0.1) + 1:
		var f := minf(k * 0.1 / length, 1.0)
		if best >= 0.0 and absf(f - wish) >= absf(best - wish):
			continue
		var p := a.lerp(b, f)
		# Not in the poles either.
		if (p - a).length() < wide * 0.5 + 0.3 or (p - b).length() < wide * 0.5 + 0.1:
			continue
		var free := true
		for t: Array in taken:
			if t.size() > 2 and (t[2] as Vector3).dot(way) < -0.9:
				continue           # another name, back to back with this one
			var off: Vector2 = (t[0] as Vector2) - p
			# Room to the side, so that it can be read from the sidewalk too, unless they hang well apart.
			if off.length() < 6.0 and absf(off.dot(right)) < wide * 0.5 + float(t[1]) + SIGN_ROOM and absf(off.dot(right.orthogonal())) < 2.5:
				free = false
				break
		if free:
			best = f
	return best


## A point on a wire that hangs through between two poles.
static func _hang(a: Vector3, b: Vector3, sag: float, f: float) -> Vector3:
	return a.lerp(b, f) - Vector3.UP * sag * 4.0 * f * (1.0 - f)


## One traffic light: red, yellow and green, seen by those driving along `way`.
static func _head(kit: Kit, mid: Vector3, way: Vector3, phase: int, start: int, flashing: bool) -> void:
	kit.box(mid, way, HEAD, HOUSING, FACE)
	var right := way.cross(Vector3.UP)
	var ring := _ring(8, 0.5)
	for lamp in 3:
		var p := mid - way * (HEAD.z * 0.5 + 0.012) + Vector3.UP * (0.325 * (1 - lamp))
		var code := 1.0 + phase * 3 + lamp
		if flashing:
			code = 7.0 if phase == 0 and lamp == 1 else 8.0 if phase == 1 and lamp == 0 else 9.0
		kit.plate(p, way, Vector2(LENS, LENS), ring, LENSES[lamp], null, Vector2(code, start))
		# A visor over each lens.
		var last := Vector3.ZERO
		for q in 5:
			var a := lerpf(-0.15, PI + 0.15, q / 4.0)
			var at := p + (right * cos(a) + Vector3.UP * sin(a)) * (LENS + 0.012)
			if q > 0:
				kit.quad(last, at, at - way * 0.2, last - way * 0.2, ((last + at) * 0.5 - p).normalized(), FACE)
			last = at
