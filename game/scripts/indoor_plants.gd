class_name IndoorPlants
extends RefCounted
## Potted plants and cut flowers for the makers of furniture (FurnitureKit): every leaf is a folded, bent strip with a light
## rib and a dark half, because furniture has no pictures with gaps in them. Outdoors plants are cards: PlantKit.
## `few`: with fewer leaves, for what is seen from far away.

const BIG := ["rubber", "fiddle", "monstera", "palm", "snake", "lily"]
const SMALL := ["spider", "pothos", "succulent", "cactus", "aloe", "snake", "lily", "flowers"]
const A := Skins.PLASTIC / 255.0
const PETALS := [Color(0.90, 0.26, 0.34), Color(0.97, 0.80, 0.24), Color(0.95, 0.93, 0.90), Color(0.70, 0.44, 0.82), Color(0.96, 0.56, 0.28), Color(0.94, 0.56, 0.70)]
const HEART := Color(0.86, 0.62, 0.16)
const STEM := Color(0.36, 0.50, 0.22)
const WOODY := Color(0.44, 0.35, 0.25)
## Half as wide as `wide` says, at equal steps from the foot of the leaf to its tip.
const OVAL := [0.10, 0.86, 1.0, 0.72, 0.0]
const FIDDLE := [0.12, 0.66, 0.84, 1.0, 0.0]
const LANCE := [0.14, 0.90, 0.78, 0.42, 0.0]
const SWORD := [0.62, 0.92, 1.0, 0.80, 0.0]
const STRAP := [0.80, 1.0, 0.84, 0.50, 0.0]
const HEARTY := [0.70, 1.0, 0.72, 0.34, 0.0]
const THICK := [0.90, 1.0, 0.76, 0.44, 0.0]


static func _way(a: float) -> Vector3:
	return Vector3(cos(a), 0, sin(a))


## A leaf from `foot` towards `a` (around). It starts `rise` (radians) above the level and bends down by `droop` on its way.
## `edge`: another colour for its rim. `fold`: how far its halves are folded up. Returns its tip.
static func leaf(k: FurnitureKit, foot: Vector3, a: float, long: float, wide: float, rise: float, droop: float, shape: Array, c: Color,
		edge := Color(0, 0, 0, 0), fold := 0.35, few := false) -> Vector3:
	var d := _way(a)
	var side := Vector3(-d.z, 0, d.x)
	var n := shape.size() - 1
	var step := 2 if few else 1
	var rib := Color(c.lightened(0.20), A)
	var light := Color(c.lightened(0.05) if edge.a == 0.0 else edge, A)
	var dark := Color(c.darkened(0.20) if edge.a == 0.0 else edge.darkened(0.14), A)
	var p := foot
	for q in range(0, n, step):
		var t := rise - droop * (q + step * 0.5) / n
		var along := d * cos(t) + Vector3.UP * sin(t)
		var up := Vector3.UP * cos(t) - d * sin(t)
		var to := p + along * long * step / n
		var w0: float = shape[q] * wide * 0.5
		var w1: float = shape[q + step] * wide * 0.5
		var t0 := rise - droop * q / n
		var t1 := rise - droop * (q + step) / n
		for s: float in [-1.0, 1.0]:
			# The rims of two pieces meet: they are folded as the leaf is bent right there.
			var out0 := side * s * cos(fold) + (Vector3.UP * cos(t0) - d * sin(t0)) * sin(fold)
			var out1 := side * s * cos(fold) + (Vector3.UP * cos(t1) - d * sin(t1)) * sin(fold)
			_piece(k, [p, p + out0 * w0, to + out1 * w1, to], (up * cos(fold) - side * s * sin(fold)).normalized(), [rib, dark if s < 0.0 else light, dark if s < 0.0 else light, rib])
		p = to
	return p


## Four corners with a colour each.
static func _piece(k: FurnitureKit, p: Array, nor: Vector3, c: Array) -> void:
	var i: int = k._b.v.size()
	for q in 4:
		k._vert(p[q], nor, c[q], Vector2(0.03 * q, 0.02 * q))
	# Godot's front faces run clockwise.
	if (p[1] - p[0]).cross(p[2] - p[0]).dot(nor) > 0.0:
		k._b.idx.append_array([i, i + 2, i + 1, i, i + 3, i + 2])
	else:
		k._b.idx.append_array([i, i + 1, i + 2, i, i + 2, i + 3])


## One of BIG or SMALL, out of earth at `foot`: up to `h` high and `r` to each side.
static func grow(k: FurnitureKit, rng: RandomNumberGenerator, kind: String, foot: Vector3, r: float, h: float, few := false) -> void:
	var c: Color = {"rubber": Color(0.17, 0.34, 0.18), "fiddle": Color(0.29, 0.46, 0.20), "monstera": Color(0.18, 0.42, 0.20), "palm": Color(0.32, 0.50, 0.22),
		"snake": Color(0.23, 0.40, 0.25), "lily": Color(0.18, 0.38, 0.17), "spider": Color(0.38, 0.56, 0.26), "pothos": Color(0.34, 0.54, 0.22),
		"succulent": Color(0.44, 0.60, 0.48), "cactus": Color(0.28, 0.46, 0.27), "aloe": Color(0.36, 0.54, 0.38), "flowers": Color(0.26, 0.46, 0.20)}[kind]
	var bend := 0.0
	if rng.randf() < 0.10 and not kind in ["cactus", "succulent", "flowers"]:       # nobody has watered it
		c = c.lerp(Color(0.58, 0.46, 0.24), rng.randf_range(0.45, 0.9))
		bend = 0.5
	var tone := func() -> Color: return c.lightened(rng.randf_range(0.0, 0.12)).darkened(rng.randf_range(0.0, 0.10))
	var turn := rng.randf() * TAU
	if kind == "lily":
		h = minf(h, r * 1.7)
	match kind:
		"rubber", "fiddle":
			var stems := 1 if few else rng.randi_range(1, 3)
			for s in stems:
				var top := foot + _way(turn + s * 2.1) * r * 0.22 * minf(stems - 1, 1) + Vector3.UP * h * (0.86 - 0.17 * s)
				var root := foot + _way(turn + s * 2.1) * 0.02
				k.rod(root, top, 0.011, Color(WOODY, A), 4)
				var n := (14 if s == 0 else 8) if not few else 8
				for q in n:
					var t := (q + 0.6) / n
					var long := r * (0.86 - 0.26 * t) * rng.randf_range(0.88, 1.08)
					leaf(k, root.lerp(top, 0.24 + 0.76 * t), turn + q * 2.4, long, long * (0.46 if kind == "rubber" else 0.62), lerpf(0.35, 1.15, t) - bend, 0.75 + bend, OVAL if kind == "rubber" else FIDDLE, tone.call(), Color(0, 0, 0, 0), 0.25, few)
		"monstera":
			for q in 6 if few else 11:
				var t := (q + 0.5) / 11.0
				var a := turn + q * 2.4
				var top := foot + _way(a) * r * lerpf(0.62, 0.20, t) + Vector3.UP * h * lerpf(0.36, 0.84, t) * (1.0 - bend * 0.4)
				k.rod(foot + _way(a) * 0.015, top, 0.006, Color(STEM, A), 3)
				_split_leaf(k, top, a, r * rng.randf_range(0.56, 0.72), tone.call(), lerpf(-0.10, 0.45, t) - bend, few)
		"palm":
			for q in 6 if few else 9:
				_frond(k, rng, foot, turn + q * 2.4, r, h * (0.98 if q < 3 else rng.randf_range(0.62, 0.92)), tone.call(), bend, few)
		"snake":
			var n := 8 if few else 13
			for q in n:
				var out := sqrt((q + 0.3) / n)
				leaf(k, foot + _way(turn + q * 2.4) * r * 0.34 * out, turn + q * 2.4, h * lerpf(0.98, 0.52, out) * rng.randf_range(0.86, 1.0), minf(r * 0.30, 0.07), 1.52 - 0.22 * out, 0.10 + bend, SWORD, tone.call(), Color(0.52, 0.58, 0.30) if q % 7 < 6 else Color(0, 0, 0, 0), 0.30, few)
		"lily":
			for q in 9 if few else 17:
				var t := (q + 0.5) / 17.0
				var long := minf(h * 0.92, r * 1.45) * lerpf(0.80, 1.0, t)
				leaf(k, foot + _way(turn + q * 2.4) * 0.012, turn + q * 2.4, long, long * 0.29, lerpf(0.85, 1.38, t) - bend, 1.05 + bend * 0.6, LANCE, tone.call(), Color(0, 0, 0, 0), 0.40, few)
			if bend == 0.0:
				for q in 2 if few else 4:
					var a := turn + 0.9 + q * 1.7
					var top := foot + _way(a) * r * 0.34 + Vector3.UP * h * (0.96 - 0.08 * q)
					k.rod(foot, top, 0.0035, Color(STEM.lightened(0.15), A), 3)
					leaf(k, top - Vector3.UP * 0.01, a + 0.4, h * 0.16, h * 0.085, 1.25, 0.25, OVAL, Color(0.93, 0.93, 0.88), Color(0, 0, 0, 0), 0.45, true)
					k.rod(top, top + Vector3.UP * h * 0.07, 0.005, Color(0.88, 0.80, 0.44, A), 3)
		"spider":
			for q in 12 if few else 26:
				var t := (q + 0.5) / 26.0
				var long := r * lerpf(1.45, 0.95, t) * rng.randf_range(0.85, 1.1)
				leaf(k, foot + _way(turn + q * 2.4) * 0.006, turn + q * 2.4, long, r * 0.105, lerpf(0.75, 1.42, t), 1.9 - 0.5 * t, STRAP, Color(0.88, 0.90, 0.68), tone.call(), 0.20, few)
		"pothos":
			for q in 10 if few else 20:
				var t := (q + 0.5) / 20.0
				var a := turn + q * 2.4
				var top := foot + _way(a) * r * lerpf(0.80, 0.15, t) + Vector3.UP * lerpf(0.02, 0.58, t) * h * rng.randf_range(0.8, 1.0)
				k.rod(foot, top, 0.0025, Color(STEM.lightened(0.1), A), 3)
				leaf(k, top, a, r * rng.randf_range(0.42, 0.56), r * 0.40, lerpf(-0.45, 0.6, t), 0.6, HEARTY, tone.call(), Color(0, 0, 0, 0), 0.25, few)
		"succulent":
			for q in 14 if few else 26:
				var t := (q + 0.5) / 26.0
				var long := minf(r, h) * lerpf(0.86, 0.30, t)
				leaf(k, foot + Vector3.UP * h * 0.16 * t, turn + q * 2.4, long, long * lerpf(0.36, 0.52, t), lerpf(0.10, 1.25, t), -0.35, THICK, tone.call().lerp(Color(0.72, 0.50, 0.52), 0.22 * (1.0 - t)), Color(0, 0, 0, 0), 0.30, few)
		"cactus":
			_cactus(k, foot, h * 0.94, minf(r * 0.42, h * 0.24), c, few)
			if h > 0.22:
				_cactus(k, foot + _way(turn) * r * 0.42, h * 0.56, r * 0.26, c.lightened(0.07), few)
				_cactus(k, foot + _way(turn + 2.2) * r * 0.40, h * 0.40, r * 0.24, c.darkened(0.05), few)
			if not few:
				blossom(k, foot + Vector3.UP * h * 0.94, Vector3.UP, r * 0.20, PETALS[(rng.randi() % 2) * 5], HEART)
		"aloe":
			for q in 9 if few else 16:
				var t := (q + 0.5) / 16.0
				var long := minf(h, r * 1.3) * lerpf(0.80, 1.0, t)
				leaf(k, foot + _way(turn + q * 2.4) * 0.012, turn + q * 2.4, long, r * 0.20, lerpf(0.62, 1.44, t) - bend, -0.12 + bend, THICK, tone.call(), Color(0, 0, 0, 0), 0.55, few)
		"flowers":
			for q in 6 if few else 12:
				var t := (q + 0.5) / 12.0
				var long := minf(r, h) * rng.randf_range(0.72, 0.92)
				leaf(k, foot, turn + q * 2.4, long, long * 0.42, lerpf(0.25, 1.05, t), 0.7, OVAL, tone.call(), Color(0, 0, 0, 0), 0.3, few)
			bunch(k, rng, foot, r * 0.72, h * 0.94, 4 if few else 8, PETALS[rng.randi() % PETALS.size()], few)


## `n` flowers on stems out of `foot`. Without a colour: a bit of everything.
static func bunch(k: FurnitureKit, rng: RandomNumberGenerator, foot: Vector3, r: float, h: float, n: int, c := Color(0, 0, 0, 0), few := false) -> void:
	var turn := rng.randf() * TAU
	for q in n:
		var out := sqrt((q + 0.25) / n)
		var d := _way(turn + q * 2.4)
		var top := foot + d * r * out + Vector3.UP * h * (1.0 - 0.30 * out * out) * rng.randf_range(0.92, 1.0)
		k.rod(foot + d * 0.008, top, 0.0028, Color(STEM, A), 3)
		var mine: Color = c if c.a > 0.0 else PETALS[rng.randi() % PETALS.size()]
		blossom(k, top, (Vector3.UP * 0.9 + d * out).normalized(), clampf(maxf(r, 0.05) * 0.34, 0.018, 0.05), mine.lightened(rng.randf() * 0.12), HEART if mine != PETALS[1] else Color(0.40, 0.24, 0.12), few)


## A flower that looks towards `up`.
static func blossom(k: FurnitureKit, p: Vector3, up: Vector3, r: float, c: Color, heart: Color, few := false) -> void:
	var a := up.cross(Vector3.BACK if absf(up.z) < 0.8 else Vector3.RIGHT).normalized()
	var b := up.cross(a)
	var n := 5 if few else 7
	for q in n:
		var t := TAU * q / n
		var d := a * cos(t) + b * sin(t)
		var s := (b * cos(t) - a * sin(t)) * r * (0.52 if few else 0.40)
		var tint := c.darkened(0.10 * (q % 2))
		var mid := p + d * r * 0.62 + up * r * 0.26
		_piece(k, [p, mid - s, p + d * r + up * r * 0.20, mid + s], (up - d * 0.3).normalized(), [Color(c.darkened(0.28), A), Color(tint, A), Color(tint.lightened(0.10), A), Color(tint, A)])
	var e := r * 0.30
	var o := p + up * r * 0.16
	_piece(k, [o - a * e, o - b * e, o + a * e, o + b * e], up, [Color(heart, A), Color(heart.darkened(0.2), A), Color(heart, A), Color(heart.lightened(0.15), A)])


## A leaf of a Swiss cheese plant: fingers on both sides of a rib.
static func _split_leaf(k: FurnitureKit, foot: Vector3, a: float, long: float, c: Color, rise: float, few: bool) -> void:
	var d := _way(a)
	var side := Vector3(-d.z, 0, d.x)
	var n := 3 if few else 5
	var rib := Color(c.lightened(0.22), A)
	var gap := 0.86 if not few else 1.0
	for q in n:
		var t0 := float(q) / n
		var t1 := (q + gap) / n
		var tilt := rise - 0.9 * t0
		var along := d * cos(tilt) + Vector3.UP * sin(tilt)
		var up := Vector3.UP * cos(tilt) - d * sin(tilt)
		var p := foot + (d * cos(rise - 0.45 * t0) + Vector3.UP * sin(rise - 0.45 * t0)) * long * t0
		var w := long * 0.56 * sqrt(maxf(sin(PI * (0.20 + 0.72 * (t0 + t1) * 0.5)), 0.0))
		for s: float in [-1.0, 1.0]:
			var out := (side * s * 0.96 + up * 0.10).normalized()
			var tone := Color(c.darkened(0.16) if s < 0.0 else c, A)
			# Each finger points a little ahead; the first ones back, which makes the heart.
			var ahead := along * long * lerpf(-0.10, 0.20, t0)
			_piece(k, [p, p + out * w + ahead, p + along * long * (t1 - t0) + out * w * 0.90 + ahead, p + along * long * (t1 - t0) * 1.12], (up - side * s * 0.12).normalized(), [rib, tone, Color(tone.lightened(0.07), A), rib])
	var tilt_ := rise - 0.9
	var end := foot + (d * cos(rise - 0.42) + Vector3.UP * sin(rise - 0.42)) * long * 0.96
	var last := d * cos(tilt_) + Vector3.UP * sin(tilt_)
	_piece(k, [end - side * long * 0.13, end + last * long * 0.20, end + side * long * 0.13, end - last * long * 0.10], Vector3.UP * cos(tilt_) - d * sin(tilt_), [Color(c.darkened(0.16), A), Color(c, A), Color(c, A), rib])


## An arching frond with narrow leaflets on both sides.
static func _frond(k: FurnitureKit, rng: RandomNumberGenerator, foot: Vector3, a: float, r: float, h: float, c: Color, bend: float, few: bool) -> void:
	var d := _way(a)
	var side := Vector3(-d.z, 0, d.x)
	var n := 6 if few else 11
	var from := foot + d * 0.02
	var last := from
	for q in n + 1:
		var t := 0.30 + 0.70 * q / n
		var p := from + d * r * 0.92 * pow(t, 1.9) + Vector3.UP * h * (sin(t * 1.95) * 1.02 - bend * 0.35 * t * t)
		k.rod(last, p, 0.0045 if q else 0.008, Color(STEM.lerp(c, 0.4), A), 3)
		var along := (p - last).normalized()
		if q == 0:
			along = (d * 0.3 + Vector3.UP).normalized()
		var up := side.cross(along).normalized()
		if up.y < 0.0:
			up = -up
		last = p
		var long := r * 0.44 * sin(PI * (0.16 + 0.76 * q / n)) * rng.randf_range(0.9, 1.1)
		var w := r * (0.040 if not few else 0.075)
		for s: float in [-1.0, 1.0]:
			var out := (side * s * 0.80 + along * 0.62 + Vector3.DOWN * 0.16).normalized()
			var across := out.cross(up).normalized() * w
			var tone := Color(c if s > 0.0 else c.darkened(0.14), A)
			_piece(k, [p, p + out * long * 0.42 + across, p + out * long + Vector3.DOWN * long * 0.24, p + out * long * 0.42 - across], (up + side * s * 0.25).normalized(), [Color(c.lightened(0.14), A), tone, Color(tone.lightened(0.10), A), tone])


## A column with ribs.
static func _cactus(k: FurnitureKit, foot: Vector3, h: float, r: float, c: Color, few: bool) -> void:
	var n := 5 if few else 9
	var rings := [[0.0, 0.80], [0.35, 1.0], [0.78, 0.92], [0.94, 0.58], [1.0, 0.0]]
	for q in n:
		var a0 := TAU * q / n
		var a1 := TAU * (q + 0.5) / n
		for i in rings.size() - 1:
			for s: float in [-1.0, 1.0]:
				var ridge := _way(a0)
				var groove := _way(a0 + (a1 - a0) * s) * 0.76
				var y0: float = rings[i][0] * h
				var y1: float = rings[i + 1][0] * h
				var r0: float = rings[i][1] * r
				var r1: float = rings[i + 1][1] * r
				var nor := (ridge + _way(a0 + PI * 0.5 * s) * 0.8 + Vector3.UP * (r0 - r1) / maxf(y1 - y0, 0.01)).normalized()
				_piece(k, [foot + ridge * r0 + Vector3.UP * y0, foot + groove * r0 + Vector3.UP * y0, foot + groove * r1 + Vector3.UP * y1, foot + ridge * r1 + Vector3.UP * y1], nor,
					[Color(c.lightened(0.24), A), Color(c.darkened(0.22), A), Color(c.darkened(0.16), A), Color(c.lightened(0.28), A)])
