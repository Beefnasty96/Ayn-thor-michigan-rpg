class_name CapitolExterior
extends CapitolKit
## The outside of the State Capitol: walls of sandstone with an order of pilasters to every storey, the portico and the porches with their
## stairs, the gables, the balustrades on the roofs, the dome on its ring of columns and the lantern, and what stands on the lawn.
## Safe on worker threads.

const FL := Capitol.FLOORS
const STONE := Color(0.97, 0.89, 0.75, CapitolPics.T_PLASTER / 255.0)      ## carved
const ASHLAR := Color(0.96, 0.90, 0.79, CapitolPics.T_ASHLAR / 255.0)      ## smooth blocks
const RUSTIC := Color(0.96, 0.90, 0.80, CapitolPics.T_RUSTIC / 255.0)      ## with deep joints
const LIMESTONE := Color(0.77, 0.74, 0.68, CapitolPics.T_RUSTIC / 255.0)
const DOME := Color(0.97, 0.93, 0.84, CapitolPics.T_PAINT / 255.0)         ## painted iron
const COPPER := Color(0.50, 0.50, 0.46, S.ROOF_SEAM / 255.0)
const FLAT := Color(0.44, 0.43, 0.41, S.ROOF_SEAM / 255.0)
const SASH := Color(0.36, 0.25, 0.18, S.F_PAINTED / 255.0)
const STEP := Color(0.72, 0.70, 0.65, S.CONCRETE_FLOOR / 255.0)
const IRON := Color(0.14, 0.15, 0.14, S.F_METAL / 255.0)
const BRONZE := Color(0.28, 0.33, 0.27, S.F_METAL / 255.0)
const DARK := Color(0.07, 0.07, 0.08, S.F_PAINTED / 255.0)
const LEAD := Color(0.58, 0.60, 0.60, S.F_METAL / 255.0)

var glass := Part.new()              ## for capitol_glass.gdshader
var far := false                     ## the whole thing from kilometers away
var _pics := CapitolPics


## {"near", "fine", "glass", "far", "shape"} for the tile it stands on, or only {"far"} for LOD_FAR.
static func build(t: Dictionary, near: bool) -> Dictionary:
	if not t.has("cap"):
		return {}
	var x := CapitolExterior.new()
	x.at = Capitol.transform()
	x.far = not near
	x._walls()
	x._roofs()
	x._dome()
	x._portico()
	x._porches()
	if not near:
		return {"far": x.main.mesh()}
	x._lawn(t)
	# What is seen of it from across the town, where all this is too much.
	var y := CapitolExterior.new()
	y.at = x.at
	y.far = true
	for f: Callable in [y._walls, y._roofs, y._dome, y._portico, y._porches]:
		f.call()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(x.solid)
	return {"near": x.main.mesh(), "fine": x.fine.mesh(), "glass": x.glass.mesh(), "far": y.main.mesh(), "shape": shape}


# ------------------------------------------------------------------ the walls

func _walls() -> void:
	var out := Capitol.outline()
	for q in out.size():
		var a := out[q]
		var b := out[(q + 1) % out.size()]
		var side := _right(a, b)
		_storeys(a, b, side)
	var core := Capitol.middle()
	for q in core.size():
		var a := core[q]
		var b := core[(q + 1) % core.size()]
		var side := _right(a, b)
		# Over the wings' roofs it goes on along the whole side.
		_storey(a, b, side, 4, FL[4], Capitol.HIGH_CORNICE, ASHLAR)
	# The plinth, and a belt under every floor.
	sweep(out, true, [Vector2(0.16, -0.5), Vector2(0.16, 0.45), Vector2(0.06, 0.62), Vector2(0.0, 0.64)], LIMESTONE)
	_belt(out, FL[1], 0.42)
	_belt(out, FL[2], 0.46)
	_belt(out, FL[3], 0.50)
	# The wings' cornice runs from the middle round each wing and back.
	for s: float in [1.0, -1.0]:
		var wing := PackedVector2Array()
		for p in out:
			if p.y * s >= Capitol.MIDDLE - 0.01 and absf(p.x) <= Capitol.PAVILION + 0.01:
				wing.append(p)
		_cornice(wing, false, Capitol.CORNICE, 1.0)
		_parapet(wing, false, Capitol.CORNICE, Capitol.ROOF + 0.1, 1.5)
	_belt(core, FL[4], 0.62)
	_cornice(core, true, Capitol.HIGH_CORNICE, 1.1)
	_parapet(core, true, Capitol.HIGH_CORNICE, Capitol.HIGH_ROOF + 0.1, 1.35)


func _belt(path: PackedVector2Array, y: float, high: float) -> void:
	sweep(path, true, [Vector2(0.0, y - high), Vector2(0.18, y - high + 0.03), Vector2(0.18, y - high * 0.45), Vector2(0.24, y - high * 0.42), Vector2(0.38, y - high * 0.16), Vector2(0.38, y), Vector2(0.0, y + 0.06)], STONE)


## Architrave, frieze and a corona on brackets.
func _cornice(path: PackedVector2Array, closed: bool, y: float, k: float) -> void:
	sweep(path, closed, [Vector2(0.0, y - 1.30 * k), Vector2(0.18, y - 1.27 * k), Vector2(0.18, y - 1.10 * k), Vector2(0.21, y - 1.09 * k), Vector2(0.21, y - 0.92 * k), Vector2(0.26, y - 0.88 * k), Vector2(0.12, y - 0.86 * k),
		Vector2(0.12, y - 0.48 * k), Vector2(0.20, y - 0.44 * k), Vector2(0.24, y - 0.34 * k), Vector2(0.24, y - 0.22 * k), Vector2(0.74, y - 0.20 * k), Vector2(0.74, y - 0.09 * k), Vector2(0.90, y + 0.02), Vector2(0.0, y + 0.08)], STONE)
	if far:
		return
	for q in (path.size() if closed else path.size() - 1):
		var a := path[q]
		var b := path[(q + 1) % path.size()]
		var l := a.distance_to(b)
		var side := _right(a, b)
		var e := (b - a) / l
		var n := maxi(1, roundi(l / 0.62))
		for i in n:
			var c := a + e * l * (i + 0.5) / n + side * 0.45
			box(c, e, 0.20, 0.46, y - 0.40 * k, y - 0.20 * k, STONE, false, true)
		# Dentils in the shade under it.
		detail(true)
		var m := maxi(1, roundi(l / 0.22))
		for i in m:
			box(a + e * l * (i + 0.5) / m + side * 0.17, e, 0.12, 0.14, y - 0.60 * k, y - 0.47 * k, STONE, false, true)
		detail(false)


## A low wall round the roof with a balustrade on it, and urns on the corners.
func _parapet(path: PackedVector2Array, closed: bool, y: float, roof: float, high: float) -> void:
	sweep(path, closed, [Vector2(-0.12, y), Vector2(-0.12, roof), Vector2(-0.52, roof)], ASHLAR, true)
	sweep(path, closed, [Vector2(-0.52, roof), Vector2(-0.52, roof - 0.35)], ASHLAR, false)
	var line := PackedVector2Array()
	var n := path.size()
	for k in n:
		var a := path[k - 1] if k > 0 or closed else path[k]
		var b := path[(k + 1) % n] if k < n - 1 or closed else path[k]
		var o0 := _right(a, path[k]) if a != path[k] else _right(path[k], b)
		var o1 := _right(path[k], b) if b != path[k] else o0
		line.append(path[k] - (o0 + o1) / maxf(1.0 + o0.dot(o1), 0.2) * 0.32)
	if far:
		sweep(line, closed, [Vector2(0.12, roof), Vector2(0.12, roof + high), Vector2(-0.12, roof + high), Vector2(-0.12, roof)], STONE)
		return
	for k in (n if closed else n - 1):
		var a := line[k]
		var b := line[(k + 1) % n]
		if a.distance_to(b) < 1.5:
			box((a + b) * 0.5, (b - a).normalized(), a.distance_to(b) + 0.36, 0.36, roof, roof + high, STONE, true)
			continue
		if _behind_gable(path[k], path[(k + 1) % n]):
			continue
		balustrade(PackedVector2Array([a, b]), false, roof, high, 0.26, STONE, 3.4, 0.36)
		_stand_ins(a, b, roof, high)
		if a.distance_to(b) > 4.0:
			for p: Vector2 in [a, b]:
				_urn(p, roof + high * 1.05)


## The gabled fronts have no balustrade.
func _behind_gable(a: Vector2, b: Vector2) -> bool:
	return (absf(a.x) > 27.5 and absf(b.x) > 27.5 and absf(a.y) < 9.0) or (absf(a.y) > 53.0 and absf(b.y) > 53.0)


## Balusters as plain posts, for when the turned ones are too far away to be drawn: thinner than those, so that they hide in them.
func _stand_ins(a: Vector2, b: Vector2, y: float, high: float) -> void:
	var l := a.distance_to(b)
	var e := (b - a) / l
	var bays := maxi(1, roundi(l / 3.4))
	for q in bays:
		var x0 := l * q / bays + 0.19
		var x1 := l * (q + 1) / bays - 0.19
		var n := maxi(1, roundi((x1 - x0) / 0.36))
		for i in n:
			var c := a + e * lerpf(x0, x1, (i + 0.5) / n)
			var s := e.orthogonal() * 0.028
			for o: float in [-1.0, 1.0]:
				face(c - e * 0.045 + s * o, c + e * 0.045 + s * o, y + high * 0.16, y + high * 0.86, s.normalized() * o, STONE)


func _urn(c: Vector2, y: float) -> void:
	box(c, Vector2.RIGHT, 0.34, 0.34, y, y + 0.10, STONE)
	turned(c, [Vector2(0.11, y + 0.10), Vector2(0.07, y + 0.20), Vector2(0.10, y + 0.26), Vector2(0.26, y + 0.52), Vector2(0.28, y + 0.66), Vector2(0.20, y + 0.74), Vector2(0.23, y + 0.80), Vector2(0.10, y + 0.92), Vector2(0.05, y + 1.02), Vector2(0.0, y + 1.10)], 10, STONE, false, 0.0, 1.0, false, true)


## All that is on one side of the building, from the ground to the third floor's ceiling.
func _storeys(a: Vector2, b: Vector2, side: Vector2) -> void:
	_storey(a, b, side, 0, -0.5, FL[1], LIMESTONE)
	_storey(a, b, side, 1, FL[1], FL[2], RUSTIC)
	_storey(a, b, side, 2, FL[2], FL[3], ASHLAR)
	_storey(a, b, side, 3, FL[3], FL[4], ASHLAR)
	var l := a.distance_to(b)
	if l < 3.0:
		return
	# An order of pilasters on each floor: at the corners, and on the fronts between the windows too.
	var e := (b - a) / l
	var spots := [0.52, l - 0.52]
	var list := Capitol.bays(a, b)
	list.sort()
	for k in list.size() - 1:
		if (l > 15.0 and l < 17.5) or absf(a.x) > 26.0 and absf(b.x) > 26.0 or list.size() == 5:
			spots.append((float(list[k]) + float(list[k + 1])) * 0.5)
	for x: float in spots:
		var p := a + e * x
		pilaster(p, side, FL[1] + 0.06, FL[2] - 0.42, 0.62, 0.15, "tuscan", RUSTIC, STONE)
		pilaster(p, side, FL[2] + 0.06, FL[3] - 0.46, 0.60, 0.15, "ionic", ASHLAR, STONE)
		pilaster(p, side, FL[3] + 0.06, (FL[4] if absf(p.x) > 26.0 or absf(p.y) < 17.1 else Capitol.CORNICE - 0.68) - 0.62, 0.58, 0.15, "corinthian", ASHLAR, STONE)


func _storey(a: Vector2, b: Vector2, side: Vector2, level: int, y0: float, y1: float, stone: Color) -> void:
	var list := Capitol.holes(a, b, level)
	if far:
		face(a, b, y0, y1, side, stone)
		for h: Array in list:
			var e := (b - a).normalized()
			face(a + e * h[0] + side * 0.05, a + e * h[1] + side * 0.05, h[2], h[3], side, DARK)
		return
	wall(a, b, y0, y1, side, stone, list, true)
	for h: Array in list:
		reveal(a, b, side, h, 0.0, Capitol.GLASS + 0.06, STONE, h[5])
		if h[5]:
			_door_hole(a, b, side, h, level)
		else:
			_window(a, b, side, h, Capitol.WINDOWS[level].over)


# ------------------------------------------------------------------ windows and doors

func _window(a: Vector2, b: Vector2, side: Vector2, h: Array, over: String) -> void:
	var e := (b - a).normalized()
	var x0: float = h[0]
	var x1: float = h[1]
	var y0: float = h[2]
	var y1: float = h[3]
	var c := (x0 + x1) * 0.5
	_panes(a, e, side, h)
	# A sill on two consoles.
	if over != "stone":
		box(a + e * c + side * 0.09, e, x1 - x0 + 0.44, 0.24, y0 - 0.14, y0, STONE, false, true)
		for s: float in [-1.0, 1.0]:
			box(a + e * (c + s * ((x1 - x0) * 0.5 + 0.06)) + side * 0.06, e, 0.14, 0.14, y0 - 0.36, y0 - 0.14, STONE, false, true)
	match over:
		"stone":
			# A flat arch of long stones.
			_keystone(a + e * c, e, side, y1 - 0.02, 0.46, 0.20, 0.30, 0.10)
		"keystone":
			trim(a, b, side, h, 0.20, 0.09, STONE)
			_keystone(a + e * c, e, side, y1 - 0.04, 0.62, 0.26, 0.40, 0.20)
			box(a + e * c + side * 0.13, e, x1 - x0 + 0.66, 0.26, y1 + 0.34, y1 + 0.50, STONE, false, true)
		"pediment":
			trim(a, b, side, h, 0.20, 0.09, STONE)
			var y := y1 + 0.38
			box(a + e * c + side * 0.07, e, x1 - x0 + 0.40, 0.14, y1 + 0.20, y, STONE)
			for s: float in [-1.0, 1.0]:
				box(a + e * (c + s * ((x1 - x0) * 0.5 + 0.30)) + side * 0.12, e, 0.16, 0.24, y1 - 0.34, y, STONE, false, true)
			_hood(a + e * c, e, side, y, (x1 - x0) * 0.5 + 0.48, 0.46, 0.30)
		"arch":
			trim(a, b, side, h, 0.22, 0.10, STONE)
			_keystone(a + e * c, e, side, y1 - 0.03, 0.50, 0.20, 0.32, 0.20)
			for s: float in [-1.0, 1.0]:
				box(a + e * (c + s * ((x1 - x0) * 0.5 + 0.13)) + side * 0.09, e, 0.36, 0.18, y1 - float(h[4]) - 0.12, y1 - float(h[4]) + 0.04, STONE, false, true)
		"frame":
			trim(a, b, side, h, 0.16, 0.08, STONE)


func _keystone(c: Vector2, e: Vector2, side: Vector2, y: float, high: float, w0: float, w1: float, proud: float) -> void:
	var o := c + side * proud
	quad(p3(o - e * w0 * 0.5, y), p3(o + e * w0 * 0.5, y), p3(o + e * w1 * 0.5, y + high), p3(o - e * w1 * 0.5, y + high), d3(side), STONE, Vector2.ZERO, Vector2(w0, 0), Vector2(w1, high), Vector2(0, high))
	for s: float in [-1.0, 1.0]:
		quad(p3(c + e * s * w0 * 0.5, y), p3(o + e * s * w0 * 0.5, y), p3(o + e * s * w1 * 0.5, y + high), p3(c + e * s * w1 * 0.5, y + high), d3(e * s), STONE, Vector2.ZERO, Vector2(proud, 0), Vector2(proud, high), Vector2(0, high))
	quad(p3(c - e * w0 * 0.5, y), p3(c + e * w0 * 0.5, y), p3(o + e * w0 * 0.5, y), p3(o - e * w0 * 0.5, y), Vector3.DOWN, STONE, Vector2.ZERO, Vector2(w0, 0), Vector2(w0, proud), Vector2(0, proud))


## A small gable over a window.
func _hood(c: Vector2, e: Vector2, side: Vector2, y: float, half: float, high: float, proud: float) -> void:
	box(c + side * proud * 0.5, e, half * 2.0, proud, y, y + 0.12, STONE, false, true)
	var o := c + side * (proud - 0.10)
	tri(p3(o - e * half, y + 0.12), p3(o + e * half, y + 0.12), p3(o, y + 0.12 + high), d3(side), STONE, Vector2(-half, 0), Vector2(half, 0), Vector2(0, high))
	for s: float in [-1.0, 1.0]:
		var p := c + e * s * (half + 0.05)
		var out := side * (proud + 0.03)
		var nrm := (d3(e * s) * high + Vector3.UP * half).normalized()
		quad(p3(p, y + 0.20), p3(p + out, y + 0.20), p3(c + out, y + 0.24 + high), p3(c, y + 0.24 + high), nrm, STONE, Vector2.ZERO, Vector2(proud, 0), Vector2(proud, half), Vector2(0, half))
		quad(p3(p + out, y + 0.10), p3(p + out, y + 0.20), p3(c + out, y + 0.24 + high), p3(c + out, y + 0.12 + high), d3(side), STONE, Vector2.ZERO, Vector2(0, 0.1), Vector2(half, 0.1), Vector2(half, 0))


## The glass and the sash of a window: two halves, the upper one with a post in the middle.
func _panes(a: Vector2, e: Vector2, side: Vector2, h: Array) -> void:
	var o := a - side * Capitol.GLASS
	var pts := arch(h[0], h[1], h[3], h[4])
	var outline_ := PackedVector2Array([Vector2(h[0], h[2]), Vector2(h[1], h[2])])
	for k in range(pts.size() - 1, -1, -1):
		outline_.append(pts[k])
	var keep := _p
	_p = glass
	var i := glass.v.size()
	var c := Vector2((h[0] + h[1]) * 0.5, (h[2] + h[3]) * 0.5)
	for p in outline_:
		_vert(p3(o + e * p.x, p.y), d3(side), Color.WHITE, p - c, -1)
	for k in range(1, outline_.size() - 1):
		_tri(i, i + k, i + k + 1, d3(side))
	_p = keep
	# Panes don't stop anybody's bullets, but people.
	for k in range(1, outline_.size() - 1):
		var q := [outline_[0], outline_[k], outline_[k + 1]].map(func(p): return at * p3(o + e * p.x, p.y))
		solid.append_array(q)
	var half: float = (h[1] - h[0]) * 0.5
	var mid_: float = lerpf(h[2], h[3] - h[4], 0.52)
	var cx: float = c.x
	for s: float in [-1.0, 1.0]:
		box(o + e * (cx + s * (half - 0.04)), e, 0.08, 0.10, h[2], h[3] - h[4], SASH)
	box(o + e * cx, e, half * 2.0, 0.10, h[2], h[2] + 0.10, SASH, false, true)
	box(o + e * cx, e, half * 2.0, 0.10, mid_ - 0.035, mid_ + 0.035, SASH, false, true)
	box(o + e * cx, e, 0.045, 0.07, h[2], h[3], SASH)
	if h[4] <= 0.0:
		box(o + e * cx, e, half * 2.0, 0.10, h[3] - 0.08, h[3], SASH, false, true)
	else:
		trim(o - e * 0.0, o + e, side, [h[0] + 0.08, h[1] - 0.08, h[2] + 0.1, h[3] - 0.08, maxf(h[4] - 0.08, 0.05)], 0.09, 0.05, SASH)
		box(o + e * cx, e, half * 2.0, 0.08, h[3] - h[4] - 0.03, h[3] - h[4] + 0.03, SASH, false, true)


## Round a pair of doors: a frame, and glass over them. The leaves are InteriorBuilder.door_multimeshes()'s.
func _door_hole(a: Vector2, b: Vector2, side: Vector2, h: Array, level: int) -> void:
	var e := (b - a).normalized()
	var o := a - side * (Capitol.GLASS + 0.05)
	var x0: float = h[0]
	var x1: float = h[1]
	var c := (x0 + x1) * 0.5
	var y: float = h[2] + InteriorBuilder.DOOR_H
	if level > 0:
		trim(a, b, side, h, 0.24, 0.12, STONE)
		_keystone(a + e * c, e, side, float(h[3]) - 0.04, 0.62, 0.28, 0.42, 0.22)
		box(a + e * c + side * 0.16, e, x1 - x0 + 0.80, 0.32, float(h[3]) + 0.36, float(h[3]) + 0.54, STONE, false, true)
	else:
		trim(a, b, side, h, 0.18, 0.08, STONE)
	for s: float in [-1.0, 1.0]:
		box(o + e * (c + s * ((x1 - x0) * 0.5 - 0.012)), e, 0.05, 0.14, h[2], h[3], SASH)
	box(o + e * c, e, x1 - x0, 0.14, y - 0.01, y + 0.13, SASH, true, true)
	var pane := h.duplicate()
	pane[2] = y + 0.10
	_panes(a, e, side, pane)


# ------------------------------------------------------------------ gables and roofs

## A gable: the triangle over a front, c the middle of its foot in the wall's plane, y the top of the cornice under it.
func _gable(c: Vector2, side: Vector2, y: float, half: float, high: float, back: float, picture_ := -1) -> void:
	var e := Vector2(-side.y, side.x)
	var o := c - side * 0.05
	# The field, set back between the moldings.
	if picture_ >= 0 and not far:
		# Four pictures side by side show one relief; cut to the triangle.
		for k in 4:
			for part in 6:
				var x0 := lerpf(-half, half, (k + part / 6.0) / 4.0)
				var x1 := lerpf(-half, half, (k + (part + 1) / 6.0) / 4.0)
				var h0 := high * (1.0 - absf(x0) / half)
				var h1 := high * (1.0 - absf(x1) / half)
				quad(p3(o + e * x0, y), p3(o + e * x1, y), p3(o + e * x1, y + h1), p3(o + e * x0, y + h0), d3(side), Color.WHITE,
					Vector2(part / 6.0, 1.0), Vector2((part + 1) / 6.0, 1.0), Vector2((part + 1) / 6.0, 1.0 - h1 / high), Vector2(part / 6.0, 1.0 - h0 / high), picture_ + k)
	else:
		tri(p3(o - e * half, y), p3(o + e * half, y), p3(o, y + high), d3(side), ASHLAR, Vector2(-half, 0), Vector2(half, 0), Vector2(0, high))
	# Moldings up both slopes.
	var wide := half + 0.9
	var top := y + high * wide / half
	var k := 0.62
	for s: float in [-1.0, 1.0]:
		var foot := c + e * s * wide
		var n3 := (d3(e * s) * (top - y) + Vector3.UP * wide).normalized()
		var out := side * 0.86
		var low := side * 0.42
		var p := [p3(foot, y), p3(c, top)]
		var lift := Vector3.UP * k
		var up := Vector3.UP * k * 0.45
		quad(p[0] + d3(out) + up, p[1] + d3(out) + up, p[1] + d3(out) + lift, p[0] + d3(out) + lift, d3(side), STONE, Vector2(0, 0), Vector2(wide, 0), Vector2(wide, k), Vector2(0, k))
		quad(p[0] + d3(low), p[1] + d3(low), p[1] + d3(low) + up, p[0] + d3(low) + up, d3(side), STONE, Vector2(0, 0), Vector2(wide, 0), Vector2(wide, k), Vector2(0, k))
		quad(p[0] + d3(low) + up, p[1] + d3(low) + up, p[1] + d3(out) + up, p[0] + d3(out) + up, -n3, STONE, Vector2(0, 0), Vector2(wide, 0), Vector2(wide, 0.4), Vector2(0, 0.4))
		quad(p[0] - d3(side) * 0.05, p[1] - d3(side) * 0.05, p[1] + d3(low), p[0] + d3(low), -n3, STONE, Vector2(0, 0), Vector2(wide, 0), Vector2(wide, 0.4), Vector2(0, 0.4))
		# The roof behind.
		quad(p[0] + d3(out) + lift, p[1] + d3(out) + lift, p[1] - d3(side) * back + lift, p[0] - d3(side) * back + lift, n3, COPPER, Vector2(0, 0), Vector2(0, wide), Vector2(back, wide), Vector2(back, 0), -1, true)
		quad(p[0] + d3(out), p[0] + d3(out) + lift, p[0] - d3(side) * back + lift, p[0] - d3(side) * back, d3(e * s), STONE, Vector2(0, 0), Vector2(0, k), Vector2(back, k), Vector2(back, 0))
	if not far:
		_palmette(c + side * 0.4, e, side, top + k)


## What stands on the tip of a gable.
func _palmette(c: Vector2, e: Vector2, side: Vector2, y: float) -> void:
	box(c, e, 0.7, 0.5, y - 0.35, y + 0.15, STONE)
	for k in 5:
		var t := (k - 2) * 0.42
		var w := e * sin(t)
		quad(p3(c, y + 0.1), p3(c + w * 0.7 - e * 0.13 * cos(t), y + 0.1 + cos(t) * 0.75), p3(c + w * 0.95, y + 0.1 + cos(t) * 1.0), p3(c + w * 0.7 + e * 0.13 * cos(t), y + 0.1 + cos(t) * 0.75), d3(side), STONE, Vector2.ZERO, Vector2(0, 0.7), Vector2(0.1, 1), Vector2(0.2, 0.7))
		quad(p3(c - side * 0.06, y + 0.1), p3(c - side * 0.06 + w * 0.7 - e * 0.13 * cos(t), y + 0.1 + cos(t) * 0.75), p3(c - side * 0.06 + w * 0.95, y + 0.1 + cos(t) * 1.0), p3(c - side * 0.06 + w * 0.7 + e * 0.13 * cos(t), y + 0.1 + cos(t) * 0.75), -d3(side), STONE, Vector2.ZERO, Vector2(0, 0.7), Vector2(0.1, 1), Vector2(0.2, 0.7))


func _roofs() -> void:
	var core := PackedVector2Array()
	for p in Capitol.middle():
		core.append(p - Vector2(signf(p.x), signf(p.y)) * 0.5)
	# The middle: flat, with a gabled roof from front to front, and the foot of the dome in it.
	flat(core, Capitol.HIGH_ROOF, true, FLAT, true, [circle(11.0, 32)])
	_gable(Vector2(Capitol.EAST, 0), Vector2.RIGHT, Capitol.HIGH_CORNICE + 0.06, Capitol.GABLE, 2.75, Capitol.EAST - 10.5, CapitolPics.RELIEF_1)
	_gable(Vector2(-Capitol.WEST, 0), Vector2.LEFT, Capitol.HIGH_CORNICE + 0.06, Capitol.GABLE, 2.75, Capitol.WEST - 10.5)
	for s: float in [1.0, -1.0]:
		var n := Vector2(0, s)
		# A wing: a low roof along its middle and one across its end.
		var eaves := Capitol.WING - 0.5
		var ridge := 27.4
		var y := Capitol.ROOF
		var end := 53.0
		var light_ := [20.5, 37.0, 3.9]           # the glass over the chamber: from, to, half its width
		for q: float in [-1.0, 1.0]:
			var e := Vector2(q, 0)
			var nrm := (d3(e) * (ridge - y) + Vector3.UP * eaves).normalized()
			var up := func(x: float) -> float: return lerpf(ridge, y, x / eaves)
			for r: Array in [[Capitol.MIDDLE - 0.1, light_[0], 0.0], [light_[0], light_[1], light_[2]], [light_[1], end, 0.0]]:
				quad(p3(n * r[0] + e * r[2], up.call(r[2])), p3(n * r[1] + e * r[2], up.call(r[2])), p3(n * r[1] + e * eaves, y), p3(n * r[0] + e * eaves, y), nrm, COPPER,
					Vector2(r[0], r[2]), Vector2(r[1], r[2]), Vector2(r[1], eaves), Vector2(r[0], eaves), -1, true)
			flat(PackedVector2Array([e * (Capitol.PAVILION - 0.5) + n * (Capitol.SHOULDER + 0.5), e * eaves + n * (Capitol.SHOULDER + 0.5), e * eaves + n * 51.2, e * (Capitol.PAVILION - 0.5) + n * 51.2]), y, true, FLAT, true)
			# Across: from the middle to the outside.
			for t: float in [-1.0, 1.0]:
				var foot := 44.0 + t * 6.4
				quad(p3(n * 44.0 + e * 3.6, 26.8), p3(n * 44.0 + e * (Capitol.PAVILION - 0.9), 26.8), p3(n * foot + e * (Capitol.PAVILION - 0.9), y), p3(n * foot + e * 3.6, y), (d3(n * t) * 1.45 + Vector3.UP * 6.4).normalized(), COPPER,
					Vector2(3.6, 0), Vector2(17.5, 0), Vector2(17.5, 6.5), Vector2(3.6, 6.5), -1, true)
			tri(p3(n * 37.6 + e * (Capitol.PAVILION - 0.9), y), p3(n * 50.4 + e * (Capitol.PAVILION - 0.9), y), p3(n * 44.0 + e * (Capitol.PAVILION - 0.9), 26.8), d3(e), ASHLAR, Vector2(-6.4, 0), Vector2(6.4, 0), Vector2(0, 1.5))
		_skylight(n, light_[0], light_[1], light_[2], ridge)
		_gable(n * Capitol.FRONTS[2][1], n, Capitol.CORNICE + 0.06, Capitol.FRONTS[2][0], 2.3, 9.0)
		# Ventilators and chimneys.
		for q: float in [-1.0, 1.0]:
			_ventilator(n * 45.2 + Vector2(q * 4.6, 0), 26.6)
			_chimney(n * 38.4 + Vector2(q * 16.4, 0), y, 29.6)
			_chimney(n * 14.6 + Vector2(q * 15.8, 0), Capitol.HIGH_ROOF, 32.6)


## Glass over a chamber's ceiling: a gable of panes on a low wall.
func _skylight(n: Vector2, from: float, to: float, half: float, ridge: float) -> void:
	var foot := ridge - 0.55
	var c := n * (from + to) * 0.5
	var ring := PackedVector2Array([c + Vector2(-half, -(to - from) * 0.5), c + Vector2(half, -(to - from) * 0.5), c + Vector2(half, (to - from) * 0.5), c + Vector2(-half, (to - from) * 0.5)])
	sweep(ring, true, [Vector2(0, foot - 0.3), Vector2(0, foot + 0.25), Vector2(-0.12, foot + 0.25)], LEAD, true)
	var y := foot + 0.25
	var top := ridge + 0.55
	for q: float in [-1.0, 1.0]:
		var e := Vector2(q, 0)
		var nrm := (d3(e) * (top - y) + Vector3.UP * half).normalized()
		quad(p3(n * from, top), p3(n * to, top), p3(n * to + e * half, y), p3(n * from + e * half, y), nrm, Color(0.30, 0.36, 0.40, S.F_METAL / 255.0), Vector2(from, 0), Vector2(to, 0), Vector2(to, half), Vector2(from, half), -1, true)
		if not far:
			detail(true)
			var bars := roundi((to - from) / 0.9)
			for k in bars + 1:
				var p := n * lerpf(from, to, float(k) / bars)
				rod(p3(p, top), p3(p + e * half, y), 0.035, LEAD, 4)
			detail(false)
	for p: float in [from, to]:
		tri(p3(n * p - Vector2(half, 0), y), p3(n * p + Vector2(half, 0), y), p3(n * p, top), d3(n) * (-1.0 if p == from else 1.0), LEAD, Vector2(-half, 0), Vector2(half, 0), Vector2(0, 0.8))
	rod(p3(n * from, top), p3(n * to, top), 0.07, LEAD, 6)


## An iron cupola that lets the air out of the attics.
func _ventilator(c: Vector2, y: float) -> void:
	turned(c, [Vector2(1.15, y - 0.8), Vector2(1.15, y + 0.6), Vector2(1.25, y + 0.7), Vector2(1.0, y + 0.8), Vector2(1.0, y + 2.6), Vector2(1.3, y + 2.8), Vector2(1.3, y + 2.95), Vector2(0.85, y + 3.5), Vector2(0.4, y + 3.9), Vector2(0.12, y + 4.1), Vector2(0.12, y + 4.6), Vector2(0.0, y + 5.2)], 8, DOME)
	if far:
		return
	for k in 8:
		var w := round_((k + 0.5) / 8.0, 0.94)
		var e := w.orthogonal().normalized()
		face(w + c + w.normalized() * 0.0 - e * 0.22, w + c + e * 0.22, y + 1.0, y + 2.4, w.normalized(), DARK)
	var o := circle(1.15, 8, c)
	for k in 8:
		block4(p3(o[k], y - 0.8), p3(o[(k + 1) % 8], y - 0.8), p3(o[(k + 1) % 8], y + 3.0), p3(o[k], y + 3.0))


func _chimney(c: Vector2, y: float, top: float) -> void:
	box(c, Vector2.RIGHT, 1.7, 0.95, y - 0.3, top - 0.55, ASHLAR, true)
	box(c, Vector2.RIGHT, 1.9, 1.15, top - 0.55, top - 0.32, STONE, false, true)
	box(c, Vector2.RIGHT, 2.05, 1.3, top - 0.32, top - 0.12, STONE, true, true)
	box(c, Vector2.RIGHT, 1.7, 0.95, top - 0.12, top, STONE)
	for k in 3:
		turned(c + Vector2((k - 1) * 0.5, 0), [Vector2(0.17, top), Vector2(0.14, top + 0.55), Vector2(0.18, top + 0.6), Vector2(0.0, top + 0.6)], 8, Color(0.55, 0.36, 0.27, S.TERRACOTTA / 255.0))


# ------------------------------------------------------------------ the dome

## Radius and height of the shell, from the laser scan.
const SHELL := [Vector2(7.32, 46.9), Vector2(7.22, 48.0), Vector2(7.12, 49.6), Vector2(6.98, 51.0), Vector2(6.74, 52.2), Vector2(6.44, 53.3), Vector2(6.06, 54.3), Vector2(5.62, 55.3), Vector2(5.10, 56.3), Vector2(4.50, 57.3), Vector2(3.82, 58.3), Vector2(3.05, 59.3), Vector2(2.55, 60.0)]
const RIBS := 16


func _dome() -> void:
	var k := 24 if far else 64
	var p := Capitol.PERISTYLE
	# The podium, up to the floor of the colonnade.
	round_wall(Vector2.ZERO, 11.0, Capitol.HIGH_ROOF - 1.2, p - 0.55, false, k, ASHLAR, [] if far else [[0.25, 1.3, Capitol.HIGH_ROOF + 0.02, Capitol.HIGH_ROOF + 2.25, 0.0]], true)
	turned(Vector2.ZERO, [Vector2(11.0, Capitol.HIGH_ROOF), Vector2(11.25, Capitol.HIGH_ROOF), Vector2(11.25, Capitol.HIGH_ROOF + 0.5), Vector2(11.0, Capitol.HIGH_ROOF + 0.6)], k, STONE, false, 0.265, 1.235)
	turned(Vector2.ZERO, [Vector2(11.0, p - 0.6), Vector2(11.18, p - 0.55), Vector2(11.18, p - 0.35), Vector2(11.45, p - 0.25), Vector2(11.45, p), Vector2(10.9, p)], k, STONE, false, 0.0, 1.0, true)
	ring(Vector2.ZERO, 7.8, 10.9, p, true, k, STEP, true)
	# The wall behind the columns, with windows on the stair inside and a door to it.
	var y1 := 41.0
	var gaps := []
	if not far:
		for i in RIBS:
			var turn_ := float(i) / RIBS
			if i == 4:
				gaps.append([turn_, 1.1, p, p + 2.3, 0.0])
			elif i % 2 == 0:
				gaps.append([turn_, 1.15, p + 1.3, p + 5.3, 0.575])
	round_wall(Vector2.ZERO, 7.8, p, 42.6, false, k, DOME, gaps, true)
	for h: Array in gaps:
		_round_window(h, 7.8, float(h[2]) > p)
	if not far:
		for i in RIBS:
			var w := round_((i + 0.5) / RIBS, 7.8)
			pilaster(w, w.normalized(), p, y1, 0.55, 0.12, "corinthian", DOME, DOME)
	# Twenty-four columns; at the four points of the compass four more stand out before them.
	var fits := 12 if not far else 6
	for i in 24:
		var w := round_((i + 0.5) / 24.0, 10.05)
		if far:
			turned(w, [Vector2(0.42, p), Vector2(0.38, y1)], fits, DOME)
		else:
			column(w, p, y1, 0.40, "corinthian", DOME, DOME, fits)
	turned(Vector2.ZERO, [Vector2(9.55, y1 + 0.02), Vector2(10.52, y1), Vector2(10.52, y1 + 0.35), Vector2(10.58, y1 + 0.36), Vector2(10.58, y1 + 0.62), Vector2(10.45, y1 + 0.66), Vector2(10.45, y1 + 1.00), Vector2(10.75, y1 + 1.12), Vector2(11.10, y1 + 1.20), Vector2(11.10, y1 + 1.36), Vector2(11.25, y1 + 1.5), Vector2(10.4, y1 + 1.55)], k, DOME)
	turned(Vector2.ZERO, [Vector2(9.55, y1 + 0.8), Vector2(9.55, y1 + 0.02)], k, DOME, true)
	ring(Vector2.ZERO, 7.8, 9.6, y1 + 0.8, false, k, DOME)
	ring(Vector2.ZERO, 7.8, 10.6, y1 + 1.55, true, k, FLAT, true)
	for q in 4:
		var w := round_(q / 4.0, 1.0)
		var e := w.orthogonal()
		for x: float in [-1.75, -0.85, 0.85, 1.75]:
			if far:
				turned(w * 12.0 + e * x, [Vector2(0.38, p), Vector2(0.34, y1)], 6, DOME)
			else:
				column(w * 11.95 + e * x, p, y1, 0.36, "corinthian", DOME, DOME, fits)
		box(w * 11.75 + e * 0.0, e, 4.8, 1.6, p - 0.55, p, STONE, true, true)
		box(w * 11.3, e, 4.7, 2.2, y1, y1 + 1.05, DOME, false, true)
		box(w * 11.45, e, 5.2, 2.9, y1 + 1.05, y1 + 1.5, DOME, true, true)
		_small_gable(w * 12.55, w, y1 + 1.5, 2.6, 1.0, 2.2)
	if not far:
		for i in RIBS * 2:
			if i % 8 in [0, 7]:
				continue
			var a := round_(float(i) / (RIBS * 2), 10.75)
			var b := round_(float(i + 1) / (RIBS * 2), 10.75)
			balustrade(PackedVector2Array([b, a]), false, y1 + 1.5, 1.1, 0.20, DOME, 2.2, 0.30)
	# The upper drum with small windows, and its cornice.
	var u := 42.5
	round_wall(Vector2.ZERO, 7.9, u, 46.3, false, k, DOME, [] if far else range(RIBS).map(func(i): return [float(i) / RIBS, 0.9, u + 1.3, u + 2.9, 0.0]), true)
	if not far:
		for i in RIBS:
			var h := [float(i) / RIBS, 0.9, u + 1.3, u + 2.9, 0.0]
			_round_window(h, 7.9, true)
			var w := round_((i + 0.5) / RIBS, 7.9)
			pilaster(w, w.normalized(), u + 0.05, 45.9, 0.62, 0.16, "tuscan", DOME, DOME)
	turned(Vector2.ZERO, [Vector2(7.9, 45.8), Vector2(8.08, 45.85), Vector2(8.08, 46.15), Vector2(8.45, 46.35), Vector2(8.45, 46.5), Vector2(8.6, 46.62), Vector2(7.7, 46.75), Vector2(7.7, 46.95), Vector2(7.3, 47.0)], k, DOME, false, 0.0, 1.0, true)
	# The shell: sixteen fields between ribs, an oval window in each.
	turned(Vector2.ZERO, SHELL, k, DOME, false, 0.0, 1.0, true, true)
	for i in RIBS:
		_rib((i + 0.5) / RIBS)
		if not far:
			_oval(float(i) / RIBS)
	_lantern()


## A window in a round wall.
func _round_window(h: Array, r: float, glazed: bool) -> void:
	var w := round_(h[0], 1.0)
	var e := w.orthogonal() * -1.0                 # (to the right for somebody who looks at it, so that a -> b has w on its right)
	var face_r := sqrt(r * r - float(h[1] * h[1]) * 0.25)
	var a := w * face_r - e * float(h[1]) * 0.5
	var b := w * face_r + e * float(h[1]) * 0.5
	if _right(a, b).dot(w) < 0.0:
		var c := a
		a = b
		b = c
	var hole := [0.0, float(h[1]), h[2], h[3], h[4], false]
	reveal(a, b, w, hole, -0.08, 0.38, DOME)
	trim(a, b, w, hole, 0.14, 0.10, DOME)
	if glazed:
		_panes(a, (b - a).normalized(), w, hole)
	else:
		_dark(a, b, w, h[2], h[3])


## An open doorway. From afar it is dark like the windows, and close by one sees what is behind it.
func _dark(a: Vector2, b: Vector2, out: Vector2, y0: float, y1: float) -> void:
	var keep := _p
	_p = glass
	face(a - out * 0.3, b - out * 0.3, y0, y1, out, Color.WHITE)
	_p = keep


func _small_gable(c: Vector2, side: Vector2, y: float, half: float, high: float, back: float) -> void:
	var e := Vector2(-side.y, side.x)
	tri(p3(c - e * half, y), p3(c + e * half, y), p3(c, y + high), d3(side), DOME, Vector2(-half, 0), Vector2(half, 0), Vector2(0, high))
	for s: float in [-1.0, 1.0]:
		var foot := c + e * s * (half + 0.2)
		var n3 := (d3(e * s) * high + Vector3.UP * half).normalized()
		var out := side * 0.3
		quad(p3(foot + out, y + 0.05), p3(c + out, y + high + 0.15), p3(c - side * back, y + high + 0.15), p3(foot - side * back, y + 0.05), n3, FLAT, Vector2.ZERO, Vector2(0, half), Vector2(back, half), Vector2(back, 0), -1, true)
		quad(p3(foot + out, y - 0.05), p3(foot + out, y + 0.05), p3(c + out, y + high + 0.15), p3(c + out, y + high), d3(side), DOME, Vector2.ZERO, Vector2(0, 0.1), Vector2(half, 0.1), Vector2(half, 0))


func _rib(turn_: float) -> void:
	var w := round_(turn_, 1.0)
	var e := w.orthogonal()
	var half := 0.20
	for q in SHELL.size() - 1:
		var p: Vector2 = SHELL[q]
		var r: Vector2 = SHELL[q + 1]
		var n2 := Vector2(r.y - p.y, p.x - r.x).normalized()
		var o := n2 * 0.16
		var h0 := half * (0.45 + 0.55 * p.x / 7.3)
		var h1 := half * (0.45 + 0.55 * r.x / 7.3)
		var a := [w * (p.x + o.x) - e * h0, w * (p.x + o.x) + e * h0, w * (r.x + o.x) + e * h1, w * (r.x + o.x) - e * h1]
		quad(p3(a[0], p.y + o.y), p3(a[1], p.y + o.y), p3(a[2], r.y + o.y), p3(a[3], r.y + o.y), d3(w) * n2.x + Vector3.UP * n2.y, DOME, Vector2(0, p.y), Vector2(0.4, p.y), Vector2(0.4, r.y), Vector2(0, r.y))
		if far:
			continue
		for s: float in [-1.0, 1.0]:
			quad(p3(w * p.x + e * s * h0, p.y), p3(w * (p.x + o.x) + e * s * h0, p.y + o.y), p3(w * (r.x + o.x) + e * s * h1, r.y + o.y), p3(w * r.x + e * s * h1, r.y), d3(e * s), DOME, Vector2.ZERO, Vector2(0.16, 0), Vector2(0.16, 1), Vector2(0, 1))


func _oval(turn_: float) -> void:
	var w := round_(turn_, 1.0)
	var e := w.orthogonal()
	var c := w * 7.17
	var y := 49.6
	var n := 14
	for k in n:
		var a := TAU * k / n
		var b := TAU * (k + 1) / n
		var p0 := Vector2(cos(a) * 0.42, sin(a) * 0.62)
		var p1 := Vector2(cos(b) * 0.42, sin(b) * 0.62)
		tri(p3(c + w * 0.03, y), p3(c + e * p0.x + w * 0.03, y + p0.y), p3(c + e * p1.x + w * 0.03, y + p1.y), d3(w), DARK, Vector2.ZERO, p0, p1)
		var q0 := p0 * 1.38
		var q1 := p1 * 1.38
		quad(p3(c + e * p0.x + w * 0.14, y + p0.y), p3(c + e * p1.x + w * 0.14, y + p1.y), p3(c + e * q1.x + w * 0.08, y + q1.y), p3(c + e * q0.x + w * 0.08, y + q0.y), d3(w), DOME, p0, p1, q1, q0)
		quad(p3(c + e * q0.x + w * 0.08, y + q0.y), p3(c + e * q1.x + w * 0.08, y + q1.y), p3(c + e * q1.x - w * 0.15, y + q1.y), p3(c + e * q0.x - w * 0.15, y + q0.y), (d3(e) * (p0.x + p1.x) + Vector3.UP * (p0.y + p1.y)).normalized(), DOME, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.2), Vector2(0, 0.2))


func _lantern() -> void:
	var y := Capitol.LANTERN
	var k := 16 if not far else 8
	# A ring one can walk on round its foot.
	turned(Vector2.ZERO, [Vector2(2.75, 59.7), Vector2(2.75, 60.6), Vector2(3.4, 61.2), Vector2(3.68, 61.6), Vector2(3.68, y - 0.12), Vector2(3.58, y)], k, DOME, false, 0.0, 1.0, true)
	ring(Vector2.ZERO, 0.0 if far else 2.0, 3.58, y, true, k, STEP, true)
	if not far:
		var rail := circle(3.42, 16)
		rail.reverse()
		for q in 16:
			balustrade(PackedVector2Array([rail[q], rail[(q + 1) % 16]]), false, y, 1.05, 0.13, DOME, 3.0, 0.24, q % 2 == 0)
	# Arches between eight columns, two cornices, the cap, the ball and the spire.
	var gaps := [] if far else range(4).map(func(i): return [i / 4.0, 1.0, y + 0.0, y + 2.7, 0.5]) + range(4).map(func(i): return [i / 4.0 + 0.125, 0.8, y + 1.0, y + 2.7, 0.4])
	round_wall(Vector2.ZERO, 2.15, y, 66.4, false, 32 if not far else 8, DOME, gaps, true)
	if not far:
		round_wall(Vector2.ZERO, 1.95, y, 66.0, true, 32, DOME, gaps, true)
		for h: Array in gaps:
			var w := round_(h[0], 1.0)
			var r := sqrt(2.15 * 2.15 - float(h[1] * h[1]) * 0.25)
			var e := w.orthogonal()
			var a := w * r + e * float(h[1]) * 0.5
			var b := w * r - e * float(h[1]) * 0.5
			if _right(a, b).dot(w) < 0.0:
				var c := a
				a = b
				b = c
			reveal(a, b, w, [0.0, h[1], h[2], h[3], h[4]], -0.03, 0.22, DOME)
			if float(h[2]) > y:
				_panes(a, (b - a).normalized(), w * 0.35, [0.0, h[1], h[2], h[3], h[4]])
		ring(Vector2.ZERO, 0.0, 1.96, 66.0, false, 32, DOME)
	else:
		for i in 8:
			var w := round_(i / 8.0, 2.13)
			var e := w.orthogonal().normalized() * 0.42
			face(w - e, w + e, y, y + 2.6, w.normalized(), DARK)
	for i in 8:
		var w := round_((i + 0.5) / 8.0, 2.30)
		if far:
			turned(w, [Vector2(0.17, y), Vector2(0.15, 65.6)], 5, DOME)
		else:
			column(w, y, 65.6, 0.16, "corinthian", DOME, DOME, 9)
	turned(Vector2.ZERO, [Vector2(2.15, 65.6), Vector2(2.72, 65.6), Vector2(2.72, 66.0), Vector2(3.0, 66.25), Vector2(3.0, 66.4), Vector2(2.4, 66.6), Vector2(2.2, 66.7), Vector2(2.2, 67.6), Vector2(2.35, 67.7), Vector2(2.68, 67.95), Vector2(2.68, 68.15), Vector2(2.2, 68.35), Vector2(2.15, 68.9), Vector2(2.0, 69.7), Vector2(1.7, 70.5),
		Vector2(1.25, 71.2), Vector2(0.75, 71.8), Vector2(0.45, 72.3), Vector2(0.42, 72.9), Vector2(0.62, 73.1), Vector2(0.55, 73.3), Vector2(0.24, 73.6), Vector2(0.20, 74.9), Vector2(0.34, 75.0)], k, DOME)
	turned(Vector2.ZERO, range(9).map(func(i): return Vector2(sin(PI * i / 8.0) * 0.55, 75.55 - cos(PI * i / 8.0) * 0.55)), k, DOME, false, 0.0, 1.0, false, true)
	turned(Vector2.ZERO, [Vector2(0.16, 76.0), Vector2(0.10, 76.6), Vector2(0.05, 78.6), Vector2(0.0, 79.9)], 8, DOME)


# ------------------------------------------------------------------ portico, porches, stairs

const PORTICO := [-6.6, -3.95, -1.35, 1.35, 3.95, 6.6]


## The two-storeyed porch on the east front.
func _portico() -> void:
	var x0 := Capitol.EAST
	var x1 := 32.4
	var half := 7.3
	var f1: float = FL[1]
	var f2: float = FL[2]
	var f3: float = FL[3]
	# What it stands on.
	_deck(rect(x0, x1, -half, half), -0.5, f1, LIMESTONE)
	for level in 2:
		var y0 := f1 if level == 0 else f2
		var y1 := (f2 if level == 0 else f3) - 0.85
		var order := "tuscan" if level == 0 else "ionic"
		for n: float in PORTICO:
			if far:
				turned(Vector2(31.6, n), [Vector2(0.46, y0), Vector2(0.42, y1)], 8, STONE)
			else:
				column(Vector2(31.6, n), y0, y1, 0.44 if level == 0 else 0.40, order, STONE, STONE)
		for s: float in [-1.0, 1.0]:
			if not far:
				column(Vector2(x0 + 0.65, s * 6.6), y0, y1, 0.44 if level == 0 else 0.40, order, STONE, STONE)
		_entablature(PackedVector2Array([Vector2(x0, -half + 0.2), Vector2(x1 - 0.3, -half + 0.2), Vector2(x1 - 0.3, half - 0.2), Vector2(x0, half - 0.2)]), y1, f2 if level == 0 else f3)
		# The floor above it, seen from below and from above.
		flat(rect(x0, x1 - 0.9, -half + 0.8, half - 0.8), y1 + 0.30, false, Color(0.80, 0.80, 0.74, S.COFFERED / 255.0))
		flat(rect(x0, x1 + 0.1, -half - 0.2, half + 0.2), f2 if level == 0 else f3, true, STEP, true)
		block4(p3(Vector2(x0, -half), y1 + 0.3), p3(Vector2(x1, -half), y1 + 0.3), p3(Vector2(x1, half), y1 + 0.3), p3(Vector2(x0, half), y1 + 0.3))
	# Balustrades: between the upper columns, and round the balcony on top.
	if not far:
		for k in PORTICO.size() - 1:
			balustrade(PackedVector2Array([Vector2(31.6, PORTICO[k] + 0.55), Vector2(31.6, PORTICO[k + 1] - 0.55)]), false, f2, 1.05, 0.22, STONE, 4.0, 0.30, false)
		for s: float in [-1.0, 1.0]:
			balustrade(PackedVector2Array([Vector2(x0 + 1.2, s * 6.75), Vector2(31.1, s * 6.75)]), false, f2, 1.05, 0.22, STONE, 4.0, 0.30, false)
			balustrade(PackedVector2Array([Vector2(x0 + 0.1, s * 7.0), Vector2(31.9, s * 7.0)]), false, f3, 1.15, 0.26, STONE, 4.2, 0.34)
			_urn(Vector2(31.9, s * 7.0), f3 + 1.2)
		balustrade(PackedVector2Array([Vector2(31.9, -7.0), Vector2(31.9, 7.0)]), false, f3, 1.15, 0.26, STONE, 2.8, 0.34)
	# The great stairs: up to a landing, and on.
	_stairs(Vector2(36.7, 0), Vector2.LEFT, 7.0, 1.9, f1, 13, 0.33)
	_deck(rect(36.7, 38.9, -7.0, 7.0), -0.5, 1.9, LIMESTONE)
	_stairs(Vector2(38.9 + 12 * 0.33, 0), Vector2.LEFT, 7.0, Capitol.GROUND, 1.9, 12, 0.33)
	for s: float in [-1.0, 1.0]:
		_cheek(s * 7.45, 32.4, 36.9, f1, f1 - 0.6)
		_cheek(s * 7.45, 36.9, 43.0, 1.9 + 0.35, 1.9 + 0.35)
		_lamp(Vector2(42.4, s * 7.45), 2.25, true)
		_lamp(Vector2(33.0, s * 7.45), f1, true)


func _entablature(path: PackedVector2Array, y0: float, y1: float) -> void:
	var h := y1 - y0
	sweep(path, false, [Vector2(-0.7, y0 + 0.3), Vector2(-0.7, y0), Vector2(0.0, y0), Vector2(0.0, y0 + h * 0.34), Vector2(0.05, y0 + h * 0.36), Vector2(-0.02, y0 + h * 0.40), Vector2(-0.02, y0 + h * 0.62), Vector2(0.10, y0 + h * 0.70), Vector2(0.38, y0 + h * 0.76), Vector2(0.38, y0 + h * 0.90), Vector2(0.48, y1), Vector2(-0.4, y1 + 0.02)], STONE)
	if far:
		return
	detail(true)
	for q in path.size() - 1:
		var a := path[q]
		var b := path[q + 1]
		var e := (b - a).normalized()
		var n := maxi(1, roundi(a.distance_to(b) / 0.24))
		for i in n:
			box(a.lerp(b, (i + 0.5) / n) + _right(a, b) * 0.09, e, 0.13, 0.16, y0 + h * 0.60, y0 + h * 0.74, STONE, false, true)
	detail(false)


## Something solid to walk on: sides and top.
func _deck(r: PackedVector2Array, y0: float, y1: float, stone: Color) -> void:
	sweep(r, true, [Vector2(0, y0), Vector2(0, y1 - 0.25), Vector2(0.10, y1 - 0.2), Vector2(0.10, y1)], stone, true)
	var top := PackedVector2Array()
	var c := (r[0] + r[2]) * 0.5
	for p in r:
		top.append(p + Vector2(signf(p.x - c.x), signf(p.y - c.y)) * 0.1)
	flat(top, y1, true, STEP, true)


## A flight of steps: from the middle of its foot, going up along `way`, half its width to either side.
func _stairs(foot: Vector2, way: Vector2, half: float, y0: float, y1: float, n: int, tread: float) -> void:
	var e := way.orthogonal()
	var up := (y1 - y0) / n
	if far:
		var top := foot + way * n * tread
		quad(p3(foot - e * half, y0), p3(foot + e * half, y0), p3(top + e * half, y1), p3(top - e * half, y1), (Vector3.UP * tread - d3(way) * up).normalized(), STEP, Vector2.ZERO, Vector2(half * 2, 0), Vector2(half * 2, 4), Vector2(0, 4))
		return
	for k in n:
		var a := foot + way * k * tread
		var b := a + way * tread
		var y := y0 + up * k
		face(a - e * half, a + e * half, y - (0.3 if k == 0 else 0.0), y + up, -way, STEP)
		quad(p3(a - e * half, y + up), p3(a + e * half, y + up), p3(b + e * half, y + up), p3(b - e * half, y + up), Vector3.UP, STEP, Vector2(0, 0), Vector2(half * 2.0, 0), Vector2(half * 2.0, tread), Vector2(0, tread))
	var top := foot + way * n * tread
	# (To walk on: a slope up to the very edge of what is above, which sticks out a little.)
	block4(p3(foot - e * half - way * tread * 0.6, y0), p3(foot + e * half - way * tread * 0.6, y0), p3(top + e * half - way * 0.12, y1), p3(top - e * half - way * 0.12, y1))


## The wall beside the stairs, x0 to x1, from height y0 to y1.
func _cheek(n: float, x0: float, x1: float, y0: float, y1: float) -> void:
	var w := 0.45
	var p := [Vector2(x0, n - w), Vector2(x1, n - w), Vector2(x1, n + w), Vector2(x0, n + w)]
	for s: Array in [[0, 1, Vector2(0, -1)], [3, 2, Vector2(0, 1)]]:
		quad(p3(p[s[0]], -0.5), p3(p[s[1]], -0.5), p3(p[s[1]], y1), p3(p[s[0]], y0), d3(s[2]), LIMESTONE, Vector2(x0, -0.5), Vector2(x1, -0.5), Vector2(x1, y1), Vector2(x0, y0), -1, true)
	face(p[1], p[2], -0.5, y1, Vector2.RIGHT, LIMESTONE, true)
	face(p[0], p[3], -0.5, y0, Vector2.LEFT, LIMESTONE, true)
	quad(p3(p[0], y0), p3(p[1], y1), p3(p[2], y1), p3(p[3], y0), Vector3.UP, STONE, p[0], p[1], p[2], p[3], -1, true)


## The one-storeyed porches in the north, the south and the west, each with a balcony on it.
func _porches() -> void:
	for d: Array in [[Vector2(0, 1), 53.6], [Vector2(0, -1), 53.6], [Vector2(-1, 0), Capitol.WEST]]:
		var way: Vector2 = d[0]
		var from: float = d[1]
		var keep := at
		# As if it stood in the east.
		at = at * Transform3D(Basis(Vector3.UP, way.angle()), Vector3.ZERO)
		var x1 := from + 3.6
		var half := 3.5
		var y1: float = FL[2] - 0.85
		_deck(rect(from, x1, -half, half), -0.5, FL[1], LIMESTONE)
		for n: float in [-2.95, -1.35, 1.35, 2.95]:
			if far:
				turned(Vector2(x1 - 0.7, n), [Vector2(0.44, FL[1]), Vector2(0.40, y1)], 8, STONE)
			else:
				column(Vector2(x1 - 0.7, n), FL[1], y1, 0.42, "tuscan", STONE, STONE)
		_entablature(PackedVector2Array([Vector2(from, -half + 0.05), Vector2(x1 - 0.2, -half + 0.05), Vector2(x1 - 0.2, half - 0.05), Vector2(from, half - 0.05)]), y1, FL[2])
		flat(rect(from, x1 - 0.8, -half + 0.6, half - 0.6), y1 + 0.30, false, Color(0.80, 0.80, 0.74, S.COFFERED / 255.0))
		flat(rect(from, x1 + 0.2, -half - 0.4, half + 0.4), FL[2], true, STEP, true)
		block4(p3(Vector2(from, -half), y1 + 0.3), p3(Vector2(x1, -half), y1 + 0.3), p3(Vector2(x1, half), y1 + 0.3), p3(Vector2(from, half), y1 + 0.3))
		if not far:
			for s: float in [-1.0, 1.0]:
				balustrade(PackedVector2Array([Vector2(from + 0.1, s * 3.3), Vector2(x1 - 0.3, s * 3.3)]), false, FL[2], 1.15, 0.24, STONE, 3.4, 0.32)
				_urn(Vector2(x1 - 0.3, s * 3.3), FL[2] + 1.2)
			balustrade(PackedVector2Array([Vector2(x1 - 0.3, -3.3), Vector2(x1 - 0.3, 3.3)]), false, FL[2], 1.15, 0.24, STONE, 3.4, 0.32)
		_stairs(Vector2(x1 + 25 * 0.29, 0), Vector2.LEFT, 3.2, Capitol.GROUND, FL[1], 25, 0.29)
		for s: float in [-1.0, 1.0]:
			_cheek(s * 3.65, x1, x1 + 7.2, FL[1], 0.55)
			_lamp(Vector2(x1 + 6.8, s * 3.65), 0.75, true)
			_lamp(Vector2(x1 + 0.35, s * 3.65), FL[1], true)
		at = keep


# ------------------------------------------------------------------ the lawn

## An iron post with a globe, like the gas lamps that stood here.
func _lamp(c: Vector2, y: float, small := false) -> void:
	if far:
		return
	var h := 1.7 if small else 3.2
	turned(c, [Vector2(0.20, y), Vector2(0.20, y + 0.12), Vector2(0.13, y + 0.22), Vector2(0.10, y + 0.5), Vector2(0.055, y + 0.62), Vector2(0.05, y + h - 0.2), Vector2(0.10, y + h - 0.1), Vector2(0.06, y + h)], 8, IRON)
	turned(c, [Vector2(0.10, y + h), Vector2(0.19, y + h + 0.12), Vector2(0.21, y + h + 0.24), Vector2(0.17, y + h + 0.38), Vector2(0.06, y + h + 0.46)], 10, Color(0.97, 0.94, 0.84, S.F_PLASTIC / 255.0), false, 0.0, 1.0, false, true)
	turned(c, [Vector2(0.10, y + h + 0.45), Vector2(0.03, y + h + 0.54), Vector2(0.0, y + h + 0.66)], 8, IRON)
	var o := circle(0.12, 6, c)
	for k in 6:
		block4(p3(o[k], y), p3(o[(k + 1) % 6], y), p3(o[(k + 1) % 6], y + h), p3(o[k], y + h))


func _lawn(t: Dictionary) -> void:
	var g := func(p: Vector2) -> float:
		var uv := Capitol.to_tile(p)
		return MapTileBuilder.height_at(t, uv.x, uv.y) - Capitol.Z
	# Lamps along the great walk to the east, and Austin Blair, governor in the Civil War, in the middle of it.
	for k in 4:
		for s: float in [-1.0, 1.0]:
			var p := Vector2(52.0 + k * 13.0, s * 6.4)
			_lamp(p, g.call(p))
	var b := Vector2(60.0, 0.0)
	_blair(b, g.call(b))
	for s: float in [-1.0, 1.0]:
		var p := Vector2(56.0, s * 17.0)
		_cannon(p, g.call(p))
		p = Vector2(47.0, s * 13.0)
		_flagpole(p, g.call(p), s > 0.0)
		for k in 2:
			p = Vector2(50.0 + k * 15.0, s * 8.6)
			_bench(p, g.call(p), -s)
	# The cornerstone in the northeast: 1872 on one side, 1878 on the other.
	var q := Vector2(Capitol.ARMS.east[1], Capitol.MIDDLE)
	picture(q + Vector2(0.012, -1.45), q + Vector2(0.012, -0.15), 0.9, 1.6, Vector2.RIGHT, _pics.STONE_1872, Color.WHITE, Vector2(1.0, 0.5))
	picture(q + Vector2(-1.45, 0.012), q + Vector2(-0.15, 0.012), 0.9, 1.6, Vector2(0, 1), _pics.STONE_1872, Color.WHITE, Vector2(1.0, 0.5), Vector2(0.0, 0.5))
	_heritage(g)


func _blair(c: Vector2, y: float) -> void:
	box(c, Vector2.RIGHT, 3.2, 3.2, y - 0.4, y + 0.25, STEP, true)
	box(c, Vector2.RIGHT, 2.6, 2.6, y + 0.25, y + 0.55, STEP, true)
	box(c, Vector2.RIGHT, 1.8, 1.8, y + 0.55, y + 2.6, Color(0.62, 0.60, 0.58, S.GRANITE / 255.0), true)
	box(c, Vector2.RIGHT, 2.1, 2.1, y + 2.6, y + 2.85, Color(0.66, 0.64, 0.61, S.GRANITE / 255.0), false, true)
	picture(c + Vector2(0.905, -0.8), c + Vector2(0.905, 0.8), y + 1.1, y + 1.9, Vector2.RIGHT, _pics.STONE_1872 + 1, Color.WHITE, Vector2(1.0, 0.5))
	var z := y + 2.85
	# A man in a long coat, a scroll in one hand.
	for s: float in [-1.0, 1.0]:
		turned(c + Vector2(0.0 + s * 0.05, s * 0.13), [Vector2(0.13, z), Vector2(0.11, z + 0.1), Vector2(0.10, z + 0.55), Vector2(0.13, z + 1.0)], 8, BRONZE, false, 0.0, 1.0, false, true)
	turned(c, [Vector2(0.36, z + 0.55), Vector2(0.31, z + 0.9), Vector2(0.25, z + 1.2), Vector2(0.29, z + 1.45), Vector2(0.31, z + 1.72), Vector2(0.22, z + 1.86), Vector2(0.10, z + 1.92), Vector2(0.085, z + 2.02)], 12, BRONZE, false, 0.0, 1.0, false, true)
	turned(c + Vector2(0.02, 0), [Vector2(0.07, z + 1.98), Vector2(0.125, z + 2.08), Vector2(0.14, z + 2.20), Vector2(0.12, z + 2.31), Vector2(0.0, z + 2.37)], 10, BRONZE, false, 0.0, 1.0, false, true)
	rod(p3(c + Vector2(0.05, 0.30), z + 1.72), p3(c + Vector2(0.14, 0.40), z + 1.32), 0.085, BRONZE, 7)
	rod(p3(c + Vector2(0.14, 0.40), z + 1.32), p3(c + Vector2(0.42, 0.30), z + 1.42), 0.07, BRONZE, 7)
	rod(p3(c + Vector2(0.44, 0.16), z + 1.40), p3(c + Vector2(0.44, 0.46), z + 1.48), 0.05, BRONZE, 6)
	rod(p3(c + Vector2(0.03, -0.30), z + 1.72), p3(c + Vector2(0.02, -0.40), z + 1.28), 0.085, BRONZE, 7)
	rod(p3(c + Vector2(0.02, -0.40), z + 1.28), p3(c + Vector2(0.10, -0.36), z + 0.92), 0.065, BRONZE, 7)


## One of the guns of the Loomis Battery.
func _cannon(c: Vector2, y: float) -> void:
	box(c, Vector2.RIGHT, 2.6, 2.2, y - 0.4, y + 0.12, STEP, true)
	var z := y + 0.95
	var gun := Color(0.36, 0.33, 0.24, S.F_METAL / 255.0)
	var wood := Color(0.33, 0.38, 0.30, S.F_WOOD / 255.0)
	rod(p3(c + Vector2(-0.6, 0), z), p3(c + Vector2(0.3, 0), z + 0.07), 0.15, gun, 10)
	rod(p3(c + Vector2(0.3, 0), z + 0.07), p3(c + Vector2(1.15, 0), z + 0.14), 0.11, gun, 10)
	rod(p3(c + Vector2(1.10, 0), z + 0.135), p3(c + Vector2(1.18, 0), z + 0.142), 0.14, gun, 10)
	rod(p3(c + Vector2(0, -0.8), z - 0.12), p3(c + Vector2(0, 0.8), z - 0.12), 0.05, IRON, 6)
	for s: float in [-1.0, 1.0]:
		rod(p3(c + Vector2(0.15, s * 0.2), z - 0.12), p3(c + Vector2(-1.35, s * 0.08), y + 0.22), 0.07, wood, 5)
		var hub := c + Vector2(0, s * 0.72)
		var n := 14
		for k in n:
			var a := TAU * k / n
			var b := TAU * (k + 1) / n
			rod(p3(hub + Vector2(cos(a) * 0.66, 0), z - 0.12 + sin(a) * 0.66), p3(hub + Vector2(cos(b) * 0.66, 0), z - 0.12 + sin(b) * 0.66), 0.045, wood, 4)
			rod(p3(hub, z - 0.12), p3(hub + Vector2(cos(a) * 0.64, 0), z - 0.12 + sin(a) * 0.64), 0.022, wood, 4)
	block4(p3(c + Vector2(-1.2, -0.8), y), p3(c + Vector2(1.0, -0.8), y), p3(c + Vector2(1.0, -0.8), z + 0.3), p3(c + Vector2(-1.2, -0.8), z + 0.3))
	block4(p3(c + Vector2(-1.2, 0.8), y), p3(c + Vector2(1.0, 0.8), y), p3(c + Vector2(1.0, 0.8), z + 0.3), p3(c + Vector2(-1.2, 0.8), z + 0.3))
	block4(p3(c + Vector2(-1.2, -0.8), z + 0.3), p3(c + Vector2(1.0, -0.8), z + 0.3), p3(c + Vector2(1.0, 0.8), z + 0.3), p3(c + Vector2(-1.2, 0.8), z + 0.3))


func _flagpole(c: Vector2, y: float, state: bool) -> void:
	turned(c, [Vector2(0.5, y - 0.3), Vector2(0.5, y + 0.25), Vector2(0.14, y + 0.3), Vector2(0.10, y + 6.0), Vector2(0.05, y + 14.0)], 8, LEAD, false, 0.0, 1.0, false)
	turned(c, [Vector2(0.0, y + 14.0), Vector2(0.10, y + 14.08), Vector2(0.10, y + 14.16), Vector2(0.0, y + 14.24)], 8, Color(0.75, 0.60, 0.25, S.F_METAL / 255.0))
	var o := circle(0.2, 6, c)
	for k in 6:
		block4(p3(o[k], y), p3(o[(k + 1) % 6], y), p3(o[(k + 1) % 6], y + 6.0), p3(o[k], y + 6.0))
	# Both sides of a flag in a light wind.
	var pic: int = _pics.FLAG_STATE if state else _pics.FLAG_USA
	var n := 6
	var way := Vector2(0.35, 0.94).normalized()
	for k in n:
		var p := [c + way * (0.1 + k * 2.6 / n), c + way * (0.1 + (k + 1) * 2.6 / n)]
		var w := [sin(k * 1.3) * 0.16 * k / n, sin((k + 1) * 1.3) * 0.16 * (k + 1) / n]
		var s := way.orthogonal()
		var a: Vector2 = p[0] + s * w[0]
		var b: Vector2 = p[1] + s * w[1]
		var out := (b - a).orthogonal().normalized()
		for f: float in [-1.0, 1.0]:
			var u0 := float(k) / n
			var u1 := float(k + 1) / n
			quad(p3(a, y + 12.2 - u0 * 0.1), p3(b, y + 12.2 - u1 * 0.1), p3(b, y + 13.8 - u1 * 0.1), p3(a, y + 13.8 - u0 * 0.1), d3(out * f), Color.WHITE, Vector2(u0, 1), Vector2(u1, 1), Vector2(u1, 0), Vector2(u0, 0), pic)


func _bench(c: Vector2, y: float, look: float) -> void:
	var wood := Color(0.45, 0.32, 0.20, S.F_WOOD / 255.0)
	var s := Vector2(0, look)
	for k in 4:
		box(c + s * (k * 0.12 - 0.12), Vector2.RIGHT, 1.8, 0.10, y + 0.42, y + 0.46, wood, false, true)
	for k in 3:
		box(c - s * (0.22 + k * 0.03), Vector2.RIGHT, 1.8, 0.03, y + 0.52 + k * 0.13, y + 0.62 + k * 0.13, wood, false, true)
	for x: float in [-0.75, 0.75]:
		box(c + Vector2(x, 0) - s * 0.03, Vector2.RIGHT, 0.06, 0.46, y - 0.1, y + 0.42, IRON)
		box(c + Vector2(x, 0) - s * 0.24, Vector2.RIGHT, 0.06, 0.05, y + 0.42, y + 0.9, IRON)
	block4(p3(c + Vector2(-0.9, -0.28), y), p3(c + Vector2(0.9, -0.28), y), p3(c + Vector2(0.9, -0.28), y + 0.46), p3(c + Vector2(-0.9, -0.28), y + 0.46))
	block4(p3(c + Vector2(-0.9, 0.28), y), p3(c + Vector2(0.9, 0.28), y), p3(c + Vector2(0.9, 0.28), y + 0.46), p3(c + Vector2(-0.9, 0.28), y + 0.46))
	block4(p3(c + Vector2(-0.9, -0.28), y + 0.46), p3(c + Vector2(0.9, -0.28), y + 0.46), p3(c + Vector2(0.9, 0.28), y + 0.46), p3(c + Vector2(-0.9, 0.28), y + 0.46))


## The four big skylights of Heritage Hall, the visitors' hall under the lawn.
func _heritage(g: Callable) -> void:
	for k in 4:
		var c := Vector2(-46.0, 18.0 + k * 12.5)
		var y: float = g.call(c)
		box(c, Vector2.RIGHT, 6.6, 9.4, y - 0.4, y + 0.45, Color(0.70, 0.68, 0.63, S.GRANITE / 255.0), true)
		quad(p3(c + Vector2(-3.0, -4.4), y + 0.47), p3(c + Vector2(3.0, -4.4), y + 0.47), p3(c + Vector2(3.0, 4.4), y + 0.47), p3(c + Vector2(-3.0, 4.4), y + 0.47), Vector3.UP, Color(0.28, 0.35, 0.39, S.F_METAL / 255.0), Vector2.ZERO, Vector2(6, 0), Vector2(6, 8.8), Vector2(0, 8.8))
		detail(true)
		for i in 5:
			box(c + Vector2(-3.0 + i * 1.5, 0), Vector2.RIGHT, 0.06, 8.8, y + 0.45, y + 0.51, LEAD)
		for i in 7:
			box(c + Vector2(0, -4.4 + i * 8.8 / 6.0), Vector2.RIGHT, 6.0, 0.06, y + 0.45, y + 0.51, LEAD)
		detail(false)
