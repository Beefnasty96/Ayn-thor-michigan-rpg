class_name DealerExterior
extends McFatExterior
## The outside of the car dealerships on a tile: a band of sheet metal round the roof, a portal in the chain's color with its emblem
## round the door, big letters, strings of pennants, a tube man, whoever stands on the roof, and the sign by the road. All of it is
## modeled, see DealerArt. Drawn in the tile's coordinates like McFatExterior. Safe on worker threads.

const METAL := Color(0.80, 0.81, 0.82, K.STEEL / 255.0)
const PENNANTS := [Color(0.86, 0.12, 0.10, K.PLASTIC / 255.0), Color(0.96, 0.96, 0.94, K.PLASTIC / 255.0), Color(0.12, 0.30, 0.72, K.PLASTIC / 255.0), Color(0.98, 0.82, 0.12, K.PLASTIC / 255.0)]
const POLES := 13.0               ## how far before the front the light poles stand

var _who := 0
var _mcf: Dictionary
var _band := Vector2(4.7, 6.1)    ## the edge of the roof, from and to


static func build(t: Dictionary, plans: Array, occ: Dictionary) -> Dictionary:
	if (t.get("dls", []) as Array).is_empty():
		return {}
	return _build_all(t, t.dls, plans, occ, DealerExterior.new(), DealerExterior.new())


func _begin(mcf: Dictionary) -> void:
	_mcf = mcf
	_style = mcf.style
	_who = clampi(_style - Dealer.FIRST, 0, Dealer.NAMES.size() - 1)
	_l = {"theme": _style}


func _store(t: Dictionary, mcf: Dictionary, plan: Dictionary, occ: Dictionary) -> void:
	_begin(mcf)
	mcf["things"] = []
	var high: float = mcf.high
	_band = Vector2(Dealer.ceiling(high - 0.02) + 0.12, high + 0.5) if not mcf.tall else Vector2(3.2, 4.5)
	super(t, mcf, plan, occ)


## Something stands here: no car may.
func _note(p: Vector2, r: float) -> void:
	_mcf.things.append([p, r])


# ------------------------------------------------------------------ the edge of the roof

func _roof_edge(ring: PackedVector2Array, area: float, walls: Array, high: float, tall: bool) -> void:
	var c := DealerArt.band(_who, K.RIBBED if _who >= Dealer.MAKES else K.STEEL)
	var y0 := _band.x
	var y1 := _band.y
	if tall:
		_sweep(ring, area, walls, [Vector2(0.0, y0), Vector2(0.18, y0), Vector2(0.18, y1), Vector2(0.0, y1 + 0.05)], c)
		return
	_sweep(ring, area, walls, [Vector2(0.0, y0), Vector2(0.16, y0), Vector2(0.16, y1), Vector2(-0.22, y1), Vector2(-0.22, high)], c)
	var trim := DealerArt.first(_who, K.STEEL) if DealerArt.first(_who).get_luminance() < 0.6 else DealerArt.extra(_who, K.STEEL)
	_sweep(ring, area, walls, [Vector2(0.16, y0), Vector2(0.20, y0), Vector2(0.20, y0 + 0.12), Vector2(0.16, y0 + 0.12)], trim)
	_sweep(ring, area, walls, [Vector2(0.16, y1 - 0.09), Vector2(0.20, y1 - 0.09), Vector2(0.20, y1 + 0.03), Vector2(-0.24, y1 + 0.03)], trim)


# ------------------------------------------------------------------ signs

## Where a point is on a wall that looks `out`, from p: x of _face().
static func _along(p: Vector2, out: Vector2, q: Vector2) -> float:
	return (q - p).dot(Vector2(out.y, -out.x))


func _signs(mcf: Dictionary, walls: Array, high: float, plan: Dictionary) -> void:
	var c: Vector2 = plan.c
	var out: Vector2 = -(plan["in"] as Vector2)
	# How far the front goes to both sides of the door.
	var lo := 0.0
	var hi := 0.0
	var jut := 0.0                 # how far parts of it stand out: the letters go before those
	for w: Dictionary in walls:
		if w.free and w.out.dot(out) > 0.99 and absf((w.mid - c).dot(out)) < 0.35:
			jut = maxf(jut, (w.mid - c).dot(out))
			for p: Vector2 in [w.a, w.b]:
				lo = minf(lo, _along(c, out, p))
				hi = maxf(hi, _along(c, out, p))
	# As far as nothing stands out before it or lies back: that would hide the letters.
	for w: Dictionary in walls:
		if w.out.dot(out) > 0.7 and absf((w.mid - c).dot(out)) >= 0.35:
			var a := _along(c, out, w.a)
			var b := _along(c, out, w.b)
			if maxf(a, b) < 0.5:
				lo = maxf(lo, maxf(a, b))
			elif minf(a, b) > -0.5:
				hi = minf(hi, minf(a, b))
	_face(c, _floor, out)
	var front_ := at
	var half := minf(clampf((hi - lo) * 0.22, 2.1, 4.4), (hi - lo) * 0.5)
	var cx := clampf(0.0, lo + half, hi - half)
	var deep := 1.5 if high > 5.2 else 0.9
	var y0 := maxf(2.95, _band.x - 1.1) if not mcf.tall else 3.0
	var y1 := _band.y + (0.9 if not mcf.tall else 0.5)
	var main_c := DealerArt.first(_who, K.ENAMEL)
	box(cx - half, cx + half, y0, y1, 0.03, deep, main_c, ALL & ~BACK)
	box(cx - half - 0.05, cx + half + 0.05, y0 - 0.10, y0, 0.03, deep + 0.05, METAL, ALL & ~BACK)
	if _band.y < y1:
		box(cx - half, cx + half, _band.y, y1, -0.30, 0.0, main_c, BACK | LEFT | RIGHT | TOP)
	for s: float in [-1.0, 1.0]:
		var x := cx + s * (half - 0.22)
		var ok := absf(x) > 1.25
		for d: Dictionary in InteriorBuilder.all_doors(plan):
			ok = ok and not ((d["in"] as Vector2).dot(out) < -0.9 and absf(_along(c, out, d.c) - x) < InteriorBuilder.door_w(d) * 0.5 + 0.5)
		if ok:
			var p := front_ * Vector3(x, 0, deep - 0.3)
			var foot := _low(_land, Vector2(p.x, p.z), 0.4) - _floor - 0.1
			box(x - 0.22, x + 0.22, foot, y0 - 0.10, deep - 0.48, deep - 0.04, main_c, SIDES)
			bump(x - 0.22, x + 0.22, foot, y0 - 0.10, deep - 0.48, deep - 0.04)
			_note(Vector2(p.x, p.z), 0.7)
	# The emblem on the portal. The name there, too, or in bigger letters beside it.
	var text: String = Dealer.SIGNS[_who]
	var under: String = Dealer.UNDER[_who]
	var tall_ := y1 - y0
	var span := DealerArt.width_of(text)
	var here := minf(tall_ * 0.30, (half * 2.0 - 0.6) / span)
	var rooms := [cx - half - lo, hi - cx - half]
	var side := 0 if rooms[0] > rooms[1] else 1
	var beside := minf(minf(1.15, (_band.y - _band.x) * 0.62), (float(rooms[side]) - 1.0) / span)
	var ink := DealerArt.ink(_who)
	var letters := ink
	if absf(ink.get_luminance() - DealerArt.band(_who).get_luminance()) < 0.3:
		letters = main_c if absf(main_c.get_luminance() - DealerArt.band(_who).get_luminance()) > 0.2 else CANDY_WHITE if DealerArt.band(_who).get_luminance() < 0.5 else SOOT
	var by := (_band.x + _band.y) * 0.5 + 0.02
	var z := (0.20 if not mcf.tall else 0.22) + jut
	if beside > here * 1.1:
		DealerArt.emblem(self, _who, cx, (y0 + y1) * 0.5 + (0.0 if under == "" else tall_ * 0.10), minf(tall_ * (0.40 if under == "" else 0.32), half * 0.8), deep, 0.14)
		if under != "":
			DealerArt.word(self, under, cx, y0 + 0.14, tall_ * 0.13, deep + 0.05, ink, half * 2.0 - 0.4, 0.05)
		var x := (lo + cx - half) * 0.5 if side == 0 else (hi + cx + half) * 0.5
		DealerArt.word(self, text, x, by - beside * 0.5, beside, z + 0.08, letters, INF, 0.10)
	else:
		DealerArt.emblem(self, _who, cx, y1 - tall_ * 0.36, minf(tall_ * 0.30, half * 0.8), deep, 0.14)
		DealerArt.word(self, text, cx, y0 + tall_ * (0.22 if under != "" else 0.10), here * 0.8, deep + 0.08, ink, half * 2.0 - 0.4, 0.08)
		if under != "":
			DealerArt.word(self, under, cx, y0 + tall_ * 0.06, tall_ * 0.10, deep + 0.05, ink, half * 2.0 - 0.6, 0.05)
		side = 1 - side
	# On the other side: what they promise.
	var room: float = rooms[1 - side]
	if room > 3.4:
		var x := (lo + cx - half) * 0.5 if side == 1 else (hi + cx + half) * 0.5
		var s := Dealer.SLOGANS[_who] as String
		var h := minf(minf(0.62, (_band.y - _band.x) * 0.4), (room - 0.8) / DealerArt.width_of(s))
		if h > 0.13:
			DealerArt.word(self, s, x, by - h * 0.5, h, z + 0.04, letters, INF, 0.04)
	_on_the_walls(walls, plan, out)


## Letters and banners on the other walls, and "SERVICE" over the doors for cars.
func _on_the_walls(walls: Array, plan: Dictionary, front_: Vector2) -> void:
	var doors := InteriorBuilder.all_doors(plan)
	var h := minf(0.8, (_band.y - _band.x) * 0.5)
	var by := (_band.x + _band.y) * 0.5
	var band := DealerArt.band(_who)
	var letters := CANDY_WHITE if band.get_luminance() < 0.45 else SOOT
	var signs_ := {}
	for w: Dictionary in walls:
		if not w.free or float(w.seg) < 3.0:
			continue
		_face(w.mid, _floor, w.out)
		var mine := doors.filter(func(d): return int(d.q) == int(w.q))
		var bays := mine.filter(func(d): return d.get("use", "") == "bay")
		var x1 := float(w.seg) * 0.5
		if not bays.is_empty():
			var mid := Vector2.ZERO
			for d: Dictionary in bays:
				mid += d.c / float(bays.size())
			var x := _along(w.mid, w.out, mid)
			var text := ["SERVICE", "SERVICE AND EXCUSES", "SERVICE SOMEDAY"][int(_mcf.seed) / 13 % 3] as String
			DealerArt.word(self, text, clampf(x, -x1 + 1.5, x1 - 1.5), by - h * 0.4, h * 0.8, 0.26, letters, minf(float(w.seg), 9.0) - 0.8, 0.06)
			continue
		if w.out.dot(front_) > 0.9 or int(_mcf.glass[w.q]) != Facade.NONE or w.out.dot(front_) < -0.5:
			continue
		# A blank wall at the side: the name once more, and a banner or two.
		var key := Vector2i(roundi(w.out.x), roundi(w.out.y))
		if signs_.has(key) or float(w.seg) < 5.0:
			continue
		signs_[key] = true
		if not _mcf.tall:
			DealerArt.word(self, Dealer.SIGNS[_who], 0.0, by - h * 0.4, h * 0.8, 0.26, letters, float(w.seg) - 1.2, 0.06)
		detail(true)
		var n := clampi(int(float(w.seg) / 5.0), 1, 3)
		for q in n:
			var x := lerpf(-x1, x1, (q + 0.5) / n)
			if mine.all(func(d): return absf(_along(w.mid, w.out, d.c) - x) > InteriorBuilder.door_w(d) * 0.5 + 1.5):
				_banner(x, minf(_band.x - 0.35, 3.3), 2.3, 1.45, q)
		detail(false)


## Vinyl on a wall, its upper edge at y. One corner has come off.
func _banner(x: float, y: float, w: float, h: float, n: int) -> void:
	var k := int(_mcf.seed) / 7 + n
	var c := [DealerArt.first(_who, K.CLOTH), Color(0.96, 0.95, 0.90, K.CLOTH / 255.0), Color(0.98, 0.84, 0.14, K.CLOTH / 255.0)][k % 3] as Color
	inside(Transform3D(Basis(Vector3.BACK, 0.05 if k % 2 == 0 else -0.04), Vector3(x, y - h, 0.0)), func():
		box(-w * 0.5, w * 0.5, 0.0, h, 0.02, 0.05, c, ALL & ~BACK)
		DealerArt.lines(self, Dealer.POSTERS[k % Dealer.POSTERS.size()], 0.0, 0.08, h - 0.08, 0.053, DealerArt.ink(_who) if k % 3 == 0 else Color(0.76, 0.08, 0.08, K.PAINT / 255.0), w - 0.24)
		for s: float in [-1.0, 1.0]:
			rod(Vector3(s * w * 0.48, h - 0.03, 0.03), Vector3(s * w * 0.52, h + 0.10, 0.0), 0.006, SOOT, 3))


func _over_door(d: Dictionary) -> void:
	var out: Vector2 = -(d["in"] as Vector2)
	match String(d.get("use", "")):
		"bay", "show":
			var half: float = d.w * 0.5
			if d.use == "bay":
				for s: float in [-1.0, 1.0]:
					var p: Vector2 = d.c + d.e * s * (half + 0.33) + out * 0.42
					_face(p, MapTileBuilder.height_at(_land, p.x, p.y), out)
					turned(0.0, 0.0, [Vector2(0.075, -0.3), Vector2(0.075, 1.02), Vector2(0.05, 1.08), Vector2(0.0, 1.10)], 9, Color(0.90, 0.70, 0.08, K.PAINT / 255.0))
					bump(-0.07, 0.07, 0.0, 1.05, -0.07, 0.07)
			_face(d.c, _floor, out)
			var frame := Color(0.32, 0.33, 0.34, K.STEEL / 255.0) if d.use == "bay" else DealerArt.first(_who, K.STEEL)
			for s: float in [-1.0, 1.0]:
				box(minf(s * half, s * (half + 0.10)), maxf(s * half, s * (half + 0.10)), 0.0, float(d.h) + 0.10, -0.02, 0.05, frame, ALL & ~BACK)
			box(-half, half, d.h, float(d.h) + 0.10, -0.02, 0.05, frame, ALL & ~BACK)
		"back":
			_face(d.c, _floor, out)
			detail(true)
			soft(-0.10, 0.10, 2.30, 2.44, 0.0, 0.16, 0.02, DARK_STEEL)
			detail(false)
		_:
			_face(d.c, _floor, out)
			detail(true)
			DealerArt.lines(self, "PUSH|YOUR LUCK", 1.05, 1.30, 1.55, 0.05, DealerArt.extra(_who), 0.42)
			detail(false)


# ------------------------------------------------------------------ before the building

func _spot_free(p: Vector2, r: float, occ: Dictionary, plan: Dictionary) -> bool:
	if not Rect2(2, 2, McFatface.TILE - 4, McFatface.TILE - 4).has_point(p) or _on_road(_land, p, 0.7):
		return false
	for o: Vector2 in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		if InteriorBuilder._inside_other(occ, p + o, -1):
			return false
	for d: Dictionary in InteriorBuilder.all_doors(plan):
		var o: Vector2 = p - d.c
		if o.dot(d["in"]) < 0.5 and o.dot(d["in"]) > -12.0 and absf(o.dot((d["in"] as Vector2).orthogonal())) < InteriorBuilder.door_w(d) * 0.5 + r + 0.4:
			return false
	return (_mcf.things as Array).all(func(e): return p.distance_to(e[0]) > r + float(e[1]))


func _terrace(t: Dictionary, mcf: Dictionary, walls: Array, plan: Dictionary, occ: Dictionary) -> void:
	var to: Vector2 = mcf.to
	var side := McFatface.right_of(to)
	var ring := InteriorBuilder._ring(t.vec.buildings[mcf.bi])
	var ext := McFatface.extent(ring, to)
	var front_: float = ext[0][1]
	var lo: float = ext[1][0]
	var hi: float = ext[1][1]
	var used := _who >= Dealer.MAKES
	# A man of cloth, near the front.
	if used or int(mcf.seed) / 3 % 3 == 0:
		for x: float in [0.10, 0.90, 0.25, 0.75]:
			var p := to * (front_ + 2.6) + side * lerpf(lo, hi, x)
			if _spot_free(p, 0.9, occ, plan):
				_face(p, _low(t, p, 0.5), to)
				DealerArt.tube_man(self, 5.2 + float(int(mcf.seed) % 5) * 0.3, DealerArt.first(_who, K.CLOTH) if int(mcf.seed) % 2 == 0 and _who != Dealer.CHEVROLAME else Color(0.92, 0.30, 0.10, K.CLOTH / 255.0), int(mcf.seed) / 9)
				bump(-0.32, 0.32, 0.0, 1.2, -0.30, 0.30)
				_note(p, 0.9)
				break
	# What it costs.
	var signs_ := 0
	for x: float in [0.5, 0.35, 0.65, 0.2, 0.8]:
		var p := to * (front_ + 2.0) + side * (lerpf(lo, hi, x) + rng.randf_range(-0.6, 0.6))
		if signs_ < (2 if used else 1) and _spot_free(p, 0.7, occ, plan):
			_face(p, _low(t, p, 0.4), to)
			detail(true)
			inside(Transform3D(Basis.IDENTITY, Vector3(-0.40, 0, -0.27)), func(): DealerArt.price_sign(self, _who, 0.80, 1.5, 0.54, int(mcf.seed) % 50 + signs_))
			detail(false)
			bump(-0.36, 0.36, 0.0, 1.4, -0.2, 0.2)
			_note(p, 0.7)
			signs_ += 1
	# Lamps before it, with pennants from one to the next and to the roof.
	var tops := []
	var door: float = (plan.c as Vector2).dot(side)
	var mid := (lo + hi) * 0.5
	if absf(mid - door) < 7.0:                # not before the sign over the door
		mid = door + (7.0 if mid > door else -7.0)
	for x: float in ([lo - 2.0, hi + 2.0] if hi - lo < 34.0 else [lo - 2.0, mid, hi + 2.0]):
		var found := false
		for far: float in [POLES, POLES - 3.0, POLES - 6.0, POLES + 3.0]:
			for off: float in [0.0, 1.5, -1.5]:
				var p := to * (front_ + far) + side * (x + off)
				if not found and _spot_free(p, 0.5, occ, plan):
					var y := _low(t, p, 0.4)
					_face(p, y, to)
					box(-0.22, 0.22, -0.4, 0.55, -0.22, 0.22, Color(0.66, 0.65, 0.62, K.TERRAZZO / 255.0), SIDES | TOP)
					box(-0.07, 0.07, 0.55, 6.4, -0.07, 0.07, METAL, SIDES | TOP)
					soft(-0.75, 0.75, 6.36, 6.52, -0.17, 0.17, 0.03, METAL)
					for s: float in [-1.0, 1.0]:
						flat(s * 0.5 - 0.2, s * 0.5 + 0.2, -0.12, 0.12, 6.355, Color(0.92, 0.92, 0.86, K.PLASTIC / 255.0))
					bump(-0.22, 0.22, 0.0, 3.0, -0.22, 0.22)
					_note(p, 0.5)
					tops.append(Vector3(p.x, y + 5.6, p.y))
					found = true
		if not found:
			tops.append(null)
	at = Transform3D.IDENTITY
	for q in tops.size():
		if tops[q] == null:
			continue
		var x: float = [lo, hi][q] if tops.size() == 2 else [lo, (lo + hi) * 0.5, hi][q]
		var corner := to * front_ + side * clampf(x, lo + 0.3, hi - 0.3)
		# (Only to a corner that is there.)
		if Geometry2D.is_point_in_polygon(corner - to * 0.6, ring):
			_pennants(Vector3(corner.x, _floor + _band.y, corner.y) + Vector3(to.x, 0, to.y) * 0.2, tops[q], q)
		if q + 1 < tops.size() and tops[q + 1] != null and (tops[q] as Vector3).distance_to(tops[q + 1]) < 42.0:
			_pennants(tops[q], tops[q + 1], q + 1)


## A string of little flags from a to b.
func _pennants(a: Vector3, b: Vector3, first: int) -> void:
	var l := a.distance_to(b)
	var n := maxi(3, int(l / 0.55))
	var sag := clampf(l * 0.045, 0.2, 1.1)
	var way := func(f: float) -> Vector3: return a.lerp(b, f) - Vector3(0, sin(PI * f) * sag, 0)
	var parts := 8
	for q in parts:
		rod(way.call(float(q) / parts), way.call(float(q + 1) / parts), 0.012, CANDY_WHITE, 3)
	var e := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var nrm := Vector3(e.z, 0, -e.x)
	for q in n:
		if hash([q, first, int(_mcf.seed)]) % 11 == 0:
			continue                     # torn off
		var p: Vector3 = way.call((q + 0.5) / n)
		var tip := p - Vector3(0, 0.34, 0) + nrm * (0.05 if q % 3 == 0 else -0.03)
		var c: Color = PENNANTS[(q + first) % PENNANTS.size()]
		var p0 := p - e * 0.13
		var p1 := p + e * 0.13
		quad(p0, p1, tip, tip, nrm, c, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
		quad(p1, p0, tip, tip, -nrm, c, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)


# ------------------------------------------------------------------ on the roof

func _roof_things(ring: PackedVector2Array, mcf: Dictionary) -> void:
	var to: Vector2 = mcf.to
	var ext := McFatface.extent(ring, to)
	var side := McFatface.right_of(to)
	var high: float = mcf.high
	var length: float = ext[0][1] - ext[0][0]
	var width: float = ext[1][1] - ext[1][0]
	var units := 1 if mcf.lay.small else 4
	for q in units:
		var p := to * lerpf(ext[0][0], ext[0][1], [0.24, 0.30, 0.48, 0.22][q]) + side * lerpf(ext[1][0], ext[1][1], [0.30, 0.72, 0.36, 0.52][q])
		if not [Vector2.ZERO, Vector2(1.1, 0), Vector2(-1.1, 0), Vector2(0, 1.1), Vector2(0, -1.1)].all(func(o): return Geometry2D.is_point_in_polygon(p + o, ring)):
			continue
		_face(p, _floor + high, to)
		if q % 2 == 0 and not mcf.lay.small:
			soft(-0.95, 0.95, 0.05, 0.95, -0.65, 0.65, 0.03, Color(0.70, 0.70, 0.68, K.STEEL / 255.0))
			turned(0.35, 0.0, [Vector2(0.42, 0.95), Vector2(0.42, 1.03), Vector2(0.0, 1.03)], 14, DARK_STEEL)
		else:
			turned(0.0, 0.0, [Vector2(0.24, 0.0), Vector2(0.24, 0.45), Vector2(0.34, 0.55), Vector2(0.34, 0.72), Vector2(0.0, 0.84)], 12, Color(0.62, 0.65, 0.67, K.GALVANIZED / 255.0))
	if _who < Dealer.MAKES and int(mcf.seed) / 19 % 2 == 1:
		return
	# He can be seen from far away.
	var tall_ := clampf(minf(length, width) * 0.36, 2.4, 4.8)
	var r := tall_ * 0.36
	for x: float in ([0.82, 0.18, 0.5, 0.35] if int(mcf.seed) % 2 == 0 else [0.18, 0.82, 0.5, 0.65]):
		var p := to * (float(ext[0][1]) - r - 1.0) + side * lerpf(ext[1][0], ext[1][1], x)
		if [Vector2.ZERO, Vector2(r, r), Vector2(-r, r), Vector2(r, -r), Vector2(-r, -r)].all(func(o): return Geometry2D.is_point_in_polygon(p + o, ring)):
			_face(p, _floor + high, to)
			box(-r, r, 0.0, 0.55, -r, r, DealerArt.first(_who, K.STEEL), SIDES | TOP)
			inside(Transform3D(Basis.IDENTITY, Vector3(0, 0.55, 0)), func(): DealerArt.mascot(self, _who, 0.0, 0.0, tall_))
			bump(-r * 0.8, r * 0.8, 0.0, tall_, -r * 0.7, r * 0.7)
			return


# ------------------------------------------------------------------ the sign by the road

func _twice(what: Callable) -> void:
	for turn: float in [0.0, PI]:
		inside(Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO), what)


func _roadside(t: Dictionary, mcf: Dictionary, occ: Dictionary) -> void:
	_begin(mcf)
	var p: Vector2 = mcf.sign.at
	if InteriorBuilder._inside_other(occ, p, -1):
		return
	var high: bool = mcf.sign.tall
	_face(p, _low(t, p, 0.6), mcf.sign.dir)
	var k := 2.3 if high else 1.0
	var main_c := DealerArt.first(_who, K.ENAMEL)
	var ink := DealerArt.ink(_who)
	var text: String = Dealer.SIGNS[_who]
	var under: String = Dealer.UNDER[_who]
	var d := 0.20 * k
	var foot := 14.5 if high else 2.7
	if _who < Dealer.MAKES and not high:
		# A slab, with the badge at its head.
		var w := 2.7
		box(-w * 0.5 - 0.15, w * 0.5 + 0.15, -0.6, 0.35, -0.5, 0.5, Color(0.62, 0.61, 0.58, K.TERRAZZO / 255.0), SIDES | TOP)
		box(-w * 0.5, w * 0.5, 0.35, 6.9, -d, d, main_c)
		for s: float in [-1.0, 1.0]:
			box(s * w * 0.5 - 0.05, s * w * 0.5 + 0.05, 0.35, 6.98, -d - 0.03, d + 0.03, METAL)
		bump(-w * 0.5, w * 0.5, 0.0, 6.0, -d, d)
		_twice(func():
			DealerArt.emblem(self, _who, 0.0, 5.55, 1.05, d, 0.09)
			DealerArt.word(self, text, 0.0, 3.62, 0.62, d + 0.05, ink, w - 0.35, 0.05)
			if under != "":
				DealerArt.word(self, under, 0.0, 3.36, 0.20, d + 0.03, ink, w - 0.4)
			box(-w * 0.5 + 0.15, w * 0.5 - 0.15, 1.05, 3.05, d, d + 0.03, CANDY_WHITE, ALL & ~BACK)
			DealerArt.lines(self, Dealer.POSTERS[int(mcf.seed) / 23 % Dealer.POSTERS.size()], 0.0, 1.15, 2.95, d + 0.034, SOOT, w - 0.5))
		return
	var w := 4.3 * k
	if high:
		turned(0.0, 0.0, [Vector2(0.55, -0.6), Vector2(0.55, 0.3), Vector2(0.42, 0.32), Vector2(0.30, foot + 0.5)], 14, METAL)
		bump(-0.4, 0.4, 0.0, foot, -0.4, 0.4)
	else:
		for s: float in [-1.0, 1.0]:
			box(s * w * 0.36 - 0.10, s * w * 0.36 + 0.10, -0.6, foot + 1.2, -0.10, 0.10, DARK_STEEL, SIDES)
			bump(s * w * 0.36 - 0.12, s * w * 0.36 + 0.12, 0.0, foot, -0.12, 0.12)
	var y := foot
	if not high:
		# Letters somebody puts up by hand.
		box(-w * 0.42, w * 0.42, y - 0.95, y - 0.05, -d * 0.6, d * 0.6, CANDY_WHITE)
		_twice(func(): DealerArt.lines(self, Dealer.POSTERS[int(mcf.seed) / 23 % Dealer.POSTERS.size()], 0.0, y - 0.92, y - 0.08, d * 0.6 + 0.004, SOOT, w * 0.78))
	var h := w * (0.24 if under == "" else 0.32)
	soft(-w * 0.5, w * 0.5, y, y + h, -d, d, 0.05, main_c)
	_twice(func():
		DealerArt.word(self, text, 0.0, y + h * (0.24 if under == "" else 0.42), h * (0.56 if under == "" else 0.44), d + 0.05 * k, ink, w - 0.4 * k, 0.05 * k)
		if under != "":
			DealerArt.word(self, under, 0.0, y + h * 0.12, h * 0.22, d + 0.03 * k, DealerArt.extra(_who), w - 0.6 * k, 0.03 * k))
	var r := w * 0.235
	_twice(func(): DealerArt.emblem(self, _who, 0.0, y + h + r * 1.12, r, 0.0, d * 1.1))
	bump(-w * 0.5, w * 0.5, y, y + h + r * 2.0, -d, d)
