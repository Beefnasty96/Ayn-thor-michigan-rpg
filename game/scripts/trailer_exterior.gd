class_name TrailerExterior
extends HotelExterior
## The entrance of the trailer parks on a tile (TrailerParks): the sign with the name and what the management wants known, the wall of
## mailboxes, and the blue tarps on roofs that leak. Safe on worker threads.

const TIE := Color(0.44, 0.32, 0.21, K.PAINT / 255.0)
const MAILBOX_ := Color(0.72, 0.73, 0.73, K.STEEL / 255.0)
const PARK_PAINTS := [[Color(0.16, 0.30, 0.22), Color(0.93, 0.90, 0.78)], [Color(0.36, 0.20, 0.14), Color(0.95, 0.88, 0.70)], [Color(0.90, 0.88, 0.80), Color(0.18, 0.24, 0.42)], [Color(0.18, 0.28, 0.46), Color(0.95, 0.94, 0.90)],
	[Color(0.88, 0.84, 0.70), Color(0.45, 0.15, 0.12)], [Color(0.20, 0.42, 0.44), Color(0.96, 0.92, 0.80)], [Color(0.80, 0.80, 0.78), Color(0.16, 0.16, 0.17)]]
## Under the name.
const PARK_SAYS := [["LOTS AVAILABLE", "ALWAYS WILL BE"], ["SPEED LIMIT 8 1/2", "WE WILL KNOW"], ["RENT IS DUE", "YES, YOU GARY"], ["NO DOGS OVER 40 LBS", "EXCEPT DUKE"], ["QUIET HOURS", "ARE A SUGGESTION"], ["FREE COUCH LOT 14", "YOU HAUL"],
	["TORNADO SHELTER", "IS THE LAUNDRY"], ["1ST MONTH FREE", "2ND MONTH DOUBLE"], ["55+ COMMUNITY", "MPH THAT IS"], ["OFFICE CLOSED", "SO IS RANDY"], ["WHOEVER TOOK THE", "GNOMES: WE KNOW"], ["SKIRTING IS", "MANDATORY"],
	["TARPS ARE", "NOT A ROOF"], ["NO BURN BARRELS", "BEFORE NOON"], ["GARAGE SALE", "SINCE 1997"], ["CABLE INCLUDED", "ASK YOUR NEIGHBOR"], ["HOMES FROM $4,900", "WHEELS EXTRA"], ["POOL OPENS", "WHEN GARY FIXES IT"],
	["WATCH FOR KIDS", "THEY BITE"], ["POTLUCK FRIDAY", "NO SQUIRREL"]]
const TARPS_ := [Color(0.16, 0.34, 0.62), Color(0.16, 0.34, 0.62), Color(0.16, 0.34, 0.62), Color(0.28, 0.40, 0.26), Color(0.46, 0.40, 0.30)]


static func build(t: Dictionary, _plans: Array, occ: Dictionary) -> Dictionary:
	if t.get("open_water", false):
		return {}
	var near := TrailerExterior.new()
	var tall := TrailerExterior.new()
	for o: TrailerExterior in [near, tall]:
		o._land = t
		o._occ = occ
	for p: Dictionary in TrailerParks.signs_on(Vector2i(t.i, t.j)):
		tall._sign_of(p)
		near._mail(p)
	for b: Dictionary in t.vec.get("buildings", []):
		if b.has("mh"):
			tall._tarp_on(b)
	if near.main.v.is_empty() and tall.main.v.is_empty():
		return {}
	near.at = Transform3D.IDENTITY
	var solid_ := near.solid
	solid_.append_array(tall.solid)
	near.labels.append_array(tall.labels)
	var idx: PackedInt32Array = near.main.idx.duplicate()
	for q: int in tall.main.idx:
		idx.append(q + near.main.v.size())
	var out := {"near": near.main.mesh(), "fine": near.fine.mesh(), "tall": tall.main.mesh(), "labels": near.labels, "tris": [near.main.v + tall.main.v, idx], "walls": solid_}
	if not solid_.is_empty():
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(solid_)
		out["shape"] = shape
	return out


## Puts the frame at a place of a park, if it is on this tile and free. What goes on the map as [x, y, degrees].
func _at_park(p: Dictionary, q: Array, back := false) -> bool:
	var c := McFatface._local(_land, p.x + q[0], p.y + q[1])
	if not Rect2(1, 1, TrailerParks.TILE - 2, TrailerParks.TILE - 2).has_point(c) or InteriorBuilder._inside_other(_occ, c, -1):
		return false
	var way := TrailerParks._way(q[2])
	_face(c, _low(_land, c, 0.8), -way if back else way)
	return true


# ------------------------------------------------------------------ the sign

func _sign_of(p: Dictionary) -> void:
	if not p.s is Array or not _at_park(p, p.s):
		return
	var s: int = p.seed
	var two: Array = PARK_PAINTS[s / 3 % PARK_PAINTS.size()]
	_main = two[0]
	_ink = two[1]
	var worn: float = p.worn
	_main = _main.lerp(Color(0.62, 0.60, 0.54), worn * 0.35)
	var say: Array = PARK_SAYS[s / 13 % PARK_SAYS.size()]
	var w := 1.75
	var style := s / 5 % 4 if worn < 0.6 else s / 5 % 2
	var foot := 0.95
	match style:
		0:
			# Two posts and a board, a shingle roof over it.
			for x: float in [-w - 0.08, w + 0.08]:
				box(x - 0.09, x + 0.09, -0.6, 2.75, -0.09, 0.09, TIE, SIDES | TOP)
				bump(x - 0.09, x + 0.09, 0.0, 2.7, -0.09, 0.09)
			_gable_cap(w + 0.35, 2.60, 0.42, 0.34, Color(0.34, 0.30, 0.27, K.PAINT / 255.0))
		1:
			# Railroad ties.
			for k in 3:
				box(-w - 0.4, w + 0.4, -0.4 + k * 0.26, -0.15 + k * 0.26, -0.24 + k * 0.02, 0.24 - k * 0.02, Color(0.30, 0.24, 0.19, K.PAINT / 255.0).lightened(0.04 * (k % 2)), ALL)
			bump(-w - 0.4, w + 0.4, 0.0, 0.4, -0.24, 0.24)
			for x: float in [-1.1, 1.1]:
				box(x - 0.07, x + 0.07, 0.3, foot + 0.2, -0.07, 0.07, TIE, SIDES)
		2:
			# Brick, with a cap.
			box(-w - 0.5, w + 0.5, -0.6, foot - 0.02, -0.32, 0.32, _brick(s), ALL & ~BOTTOM)
			for x: float in [-w - 0.25, w + 0.25]:
				box(x - 0.26, x + 0.26, foot - 0.02, 2.6, -0.32, 0.32, _brick(s), SIDES)
				box(x - 0.33, x + 0.33, 2.6, 2.72, -0.39, 0.39, Color(0.72, 0.69, 0.62, K.GRANITE / 255.0), ALL)
			bump(-w - 0.5, w + 0.5, -0.3, 2.6, -0.32, 0.32)
		3:
			# A wagon wheel on each side, as if anybody had come by wagon.
			for x: float in [-w - 0.08, w + 0.08]:
				box(x - 0.07, x + 0.07, -0.6, 2.55, -0.07, 0.07, EGGSHELL, SIDES | TOP)
				bump(x - 0.07, x + 0.07, 0.0, 2.5, -0.07, 0.07)
				_wagon_wheel(x + signf(x) * 0.62, 0.52, 0.52)
	bump(-w, w, foot - 0.1, 2.5, -0.08, 0.08)
	box(-w, w, foot + 0.55, 2.5, -0.06, 0.06, _of(_main, K.PAINT), ALL)
	box(-w, w, foot + 0.48, foot + 0.55, -0.075, 0.075, _of(_ink, K.PAINT), ALL)
	box(-w, w, 2.5, 2.56, -0.075, 0.075, _of(_ink, K.PAINT), ALL)
	box(-w + 0.1, w - 0.1, foot - 0.12, foot + 0.46, -0.05, 0.05, Color(0.93, 0.92, 0.87, K.PLASTIC / 255.0), ALL)
	_two_sided(func():
		_fit(TrailerParks.title(p).to_upper(), 0.0, 2.02, 0.07, w * 2.0 - 0.3, 0.86, _ink, 260.0)
		for k in 2:
			_letters(say[k], 0.0, foot + 0.30 - 0.25 * k, 0.06, 0.155, Color(0.11, 0.11, 0.12), w * 2.0 - 0.5, 110.0))


static func _brick(s: int) -> Color:
	return Color(BuildingFinish.BRICKS[s / 7 % 6], K.GRANITE / 255.0)


## The back slope of the little roof, and its ends.
func _gable_cap(x: float, y: float, z: float, high: float, col: Color) -> void:
	for s: float in [-1.0, 1.0]:
		var n := Vector3(0, z, s * high).normalized()
		quad(Vector3(-x, y, s * z), Vector3(x, y, s * z), Vector3(x, y + high, 0), Vector3(-x, y + high, 0), n, col, Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
		quad(Vector3(-x, y - 0.01, s * z), Vector3(x, y - 0.01, s * z), Vector3(x, y - 0.01, 0), Vector3(-x, y - 0.01, 0), Vector3.DOWN, col, Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
		for e: float in [-1.0, 1.0]:
			quad(Vector3(e * x * 0.98, y, 0), Vector3(e * x * 0.98, y, s * z), Vector3(e * x * 0.98, y + high, 0), Vector3(e * x * 0.98, y + high, 0), Vector3(e, 0, 0), col, Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))


func _wagon_wheel(x: float, y: float, r: float) -> void:
	for k in 10:
		var a := Vector3(x + cos(TAU * k / 10.0) * r, y + sin(TAU * k / 10.0) * r, 0)
		var b := Vector3(x + cos(TAU * (k + 1) / 10.0) * r, y + sin(TAU * (k + 1) / 10.0) * r, 0)
		rod(a, b, 0.035, TIE, 4)
		if k % 2 == 0:
			rod(Vector3(x, y, 0), a, 0.022, TIE, 4)
	rod(Vector3(x, y, -0.08), Vector3(x, y, 0.08), 0.08, TIE, 6)


# ------------------------------------------------------------------ the mail

## Rows of small doors on legs, as many as there are homes (up to what fits), under a roof if it is one of the better parks.
func _mail(p: Dictionary) -> void:
	if not p.m is Array or not _at_park(p, p.m):
		return
	var homes: int = p.h.size() / 7
	var units := clampi(ceili(homes / 16.0), 1, 6)
	var wide := 0.80
	var x0 := -units * wide * 0.5
	box(x0 - 0.35, -x0 + 0.35, -0.3, 0.05, -0.55, 0.75, CONCRETE, ALL & ~BOTTOM)
	for u in units:
		var x := x0 + (u + 0.5) * wide
		box(x - 0.10, x + 0.10, 0.05, 0.62, -0.10, 0.10, MAILBOX_, SIDES)
		box(x - 0.37, x + 0.37, 0.62, 1.62, -0.24, 0.24, MAILBOX_, ALL)
		bump(x - 0.37, x + 0.37, 0.0, 1.62, -0.24, 0.24)
		detail(true)
		for r in 4:
			for c in 4:
				var a := x - 0.335 + c * 0.17
				var h := 0.66 + r * 0.235
				var open := absi(hash([p.seed, u, r, c])) % 14
				var tone := 0.60 + 0.03 * (absi(hash([p.seed, u, r, c, 2])) % 4)
				box(a, a + 0.155, h, h + 0.215, 0.24, 0.25, Color(tone, tone + 0.01, tone + 0.01, K.STEEL / 255.0) if open else Color(0.09, 0.09, 0.10, K.STEEL / 255.0), FRONT)
				if open == 0:                     # somebody wanted a letter badly
					box(a - 0.01, a + 0.005, h, h + 0.215, 0.24, 0.39, MAILBOX_, ALL)
				else:
					box(a + 0.115, a + 0.135, h + 0.09, h + 0.12, 0.25, 0.257, Color(0.22, 0.22, 0.23, K.STEEL / 255.0), ALL)
		detail(false)
	if float(p.worn) < 0.55:
		for x: float in [x0 - 0.22, -x0 + 0.22]:
			for z: float in [-0.42, 0.55]:
				box(x - 0.045, x + 0.045, 0.05, 2.25, z - 0.045, z + 0.045, TIE, SIDES)
				bump(x - 0.045, x + 0.045, 0.0, 2.25, z - 0.045, z + 0.045)
		at = at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.07))
		_gable_cap(-x0 + 0.5, 2.25, 0.85, 0.42, Color(0.36, 0.33, 0.30, K.PAINT / 255.0))
	else:
		box(-0.30, 0.30, 1.62, 1.86, -0.03, 0.03, _of(Color(0.20, 0.30, 0.46), K.STEEL), ALL)
		_letters("MAIL", 0.0, 1.74, 0.035, 0.13, Color(0.95, 0.95, 0.92), 0.5, 60.0)


# ------------------------------------------------------------------ roofs

## A tarp over a part of the roof, held down by boards.
func _tarp_on(b: Dictionary) -> void:
	var mh: Dictionary = b.mh
	if float(mh.worn) < 0.62 or TrailerParks._share(mh.seed, 40) > 0.20:
		return
	var c: Color = TARPS_[int(mh.seed) / 9 % TARPS_.size()]
	var col := Color(c, K.PLASTIC / 255.0)
	var a0: float = mh.long * (0.06 + 0.5 * TrailerParks._share(mh.seed, 41))
	var a1: float = minf(a0 + 2.6 + 3.0 * TrailerParks._share(mh.seed, 42), mh.long - 0.1)
	var stops := [-0.06, 0.18, 0.5, 0.82, 1.06]
	at = Transform3D.IDENTITY
	var top: float = b.e
	var up := 0.05
	var place := func(a: float, u: float) -> Vector3:
		var q := TrailerYards._at(mh, a, u * mh.wide)
		return Vector3(q.x, top + TrailerYards.roof(mh, u * mh.wide) + up - (0.12 if u < 0.0 or u > 1.0 else 0.0), q.y)
	for k in stops.size() - 1:
		var p: Vector3 = place.call(a0, stops[k])
		var q: Vector3 = place.call(a1, stops[k])
		var r: Vector3 = place.call(a1, stops[k + 1])
		var s: Vector3 = place.call(a0, stops[k + 1])
		var n := (q - p).cross(s - p).normalized()
		n = n if n.y > 0.0 else -n
		quad(p, q, r, s, n, col, Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	for s: float in [-0.06, 1.06]:
		# It hangs over the eaves.
		var p: Vector3 = place.call(a0, s)
		var q: Vector3 = place.call(a1, s)
		var n := Vector3(mh.ay.x, 0, mh.ay.y) * signf(s - 0.5)
		var low := Vector3.UP * (0.22 + 0.3 * TrailerParks._share(mh.seed, 43))
		quad(p - low, q - low, q, p, n, col, Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	for f: float in [0.12, 0.88]:
		for u: Array in [[0.05, 0.48], [0.52, 0.95]]:
			rod(place.call(lerpf(a0, a1, f), u[0]) + Vector3.UP * 0.03, place.call(lerpf(a0, a1, f), u[1]) + Vector3.UP * 0.03, 0.035, TIE, 4)
