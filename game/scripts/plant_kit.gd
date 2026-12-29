class_name PlantKit
extends RefCounted
## Makes plants the way the trees are made: twigs, leaves and flowers drawn with all their leaves (tools/plants, textures/
## plants.webp) on cards that stand around the middle of the plant. plant.gdshader draws them. One mesh can be several kinds
## of plants: every plant picks one of the pictures (choices), so a bed of many kinds is still drawn at once.
## For YardKit (gardens), GroundCover (wild plants), CropPlants (fields) and FenceKit (hedges).

const P = preload("res://scripts/plant_pics.gd")
const EDGES := [0.0, 0.45, 1.0]         ## where P.SHAPE has its widths
const GOLDEN := 2.39996

static var _garden: ShaderMaterial
static var _hedge: ShaderMaterial
static var _wild := {}                  ## how far one sees them -> material


static func _made(what: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var plain: Shader = load("res://shaders/plant.gdshader")
	if what == "":
		m.shader = plain
	else:
		var s := Shader.new()
		s.code = plain.code.replace("shader_type spatial;", "shader_type spatial;\n#define %s" % what)
		m.shader = s
	m.set_shader_parameter("plants", load("res://textures/plants.webp"))
	return m


static func garden() -> ShaderMaterial:
	if _garden == null:
		_garden = _made("")
	return _garden


static func hedge() -> ShaderMaterial:
	if _hedge == null:
		_hedge = _made("HEDGE")
	return _hedge


static func wild(view: float) -> ShaderMaterial:
	if not _wild.has(view):
		_wild[view] = _made("WILD")
		_wild[view].set_shader_parameter("fade_end", view)
	return _wild[view]


static func way(a: float) -> Vector3:
	return Vector3(cos(a), 0, sin(a))


class Maker:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	var off := PackedFloat32Array()     ## only hedges: three numbers for each corner
	var rng := RandomNumberGenerator.new()
	var pic := 0
	var choices := 1
	var step := 0
	var col := Color(1, 1, 1, 1)
	## Light falls on the plant as on a ball around this point, and this much more from above.
	var middle := Vector3.ZERO
	var up := 0.3
	var foot := 0.55                    ## how light it is at the ground, and from which height on it is as light as can be
	var clear := 0.5
	var wind := 0.10                    ## meters that something 1 m above the ground moves

	func _init(seed_ := 1) -> void:
		rng.seed = seed_

	## Which picture; `many`: how many kinds of plants this is, `apart`: from the picture of one to that of the next.
	func use(picture: int, many := 1, apart := 1) -> Maker:
		pic = picture
		choices = many
		step = apart
		return self

	## The colour of what is grey in the pictures. all_of_it: takes the colour of the single plant too.
	func paint(color: Color, all_of_it := 0.0) -> Maker:
		col = Color(color.r, color.g, color.b, all_of_it)
		return self

	func tinted(shade := 1.0) -> Maker:
		col = Color(shade, shade, shade, 1.0)
		return self

	func light_at(p: Vector3) -> float:
		return lerpf(foot, 1.0, clampf(p.y / clear, 0.0, 1.0))

	func put(p: Vector3, nor: Vector3, tex: Vector2, shade: float) -> void:
		v.append(p)
		n.append(nor)
		c.append(col)
		uv.append(tex)
		uv2.append(Vector2(pic + clampf(p.y * wind, 0.0, 0.95), 2.0 * (choices + 16 * step) + clampf(shade, 0.02, 1.9)))

	func round_normal(p: Vector3) -> Vector3:
		var o := (p - middle).normalized()
		o.y += up
		return o.normalized()

	## Half the width that all choices of the picture need at a height of it.
	func need(t: float) -> float:
		var w := 0.02
		for k in choices:
			var s: Array = P.SHAPE[pic + k * step]
			w = maxf(w, lerpf(s[0], s[1], t / 0.45) if t < 0.45 else lerpf(s[1], s[2], (t - 0.45) / 0.55))
		return minf(w, 0.5)

	## A picture that grows from `root` along `along`. bend: how far its middle is off, in shares of its length. rows: 1 or 2.
	func card(root: Vector3, along: Vector3, across: Vector3, long: float, wide: float, light := 1.0, bend := 0.0, rows := 1) -> void:
		along = along.normalized()
		across = (across - along * across.dot(along)).normalized()
		var bulge := across.cross(along) * bend * long
		var i := v.size()
		var widest := maxf(need(0.0), maxf(need(0.45), need(1.0)))
		for t: float in ([0.0, 1.0] if rows == 1 else [0.0, 0.45, 1.0]):
			var w := widest if rows == 1 else need(t)
			var p := root + along * long * t + (bulge if t == 0.45 else Vector3.ZERO)
			for s: float in [-w, w]:
				var q := p + across * s * wide
				put(q, round_normal(q), Vector2(0.5 + s, 1.0 - t), light * light_at(q))
		for r in rows:
			idx.append_array([i, i + 1, i + 2, i + 1, i + 3, i + 2])
			i += 2

	## A long leaf that rises, bends over and hangs down to its tip: `rise` at its highest place, `droop` from there to the tip.
	func leaf(root: Vector3, a: float, long: float, rise: float, droop: float, wide: float, light := 1.0, parts := 2, roll := 0.0) -> void:
		var out := PlantKit.way(a)
		var side := (Vector3(-out.z, 0, out.x) * cos(roll) + Vector3.UP * sin(roll)).normalized()
		var i := v.size()
		var line := func(t: float) -> Vector3:
			var h := rise * (1.0 - pow(1.0 - minf(t / 0.6, 1.0), 2.0)) - droop * pow(maxf(0.0, (t - 0.35) / 0.65), 1.8)
			return root + out * long * (t - 0.10 * t * t) + Vector3.UP * h
		for q in parts + 1:
			var t := float(q) / parts
			var p: Vector3 = line.call(t)
			var d: Vector3 = (line.call(minf(t + 0.05, 1.0)) - line.call(maxf(t - 0.05, 0.0))).normalized()
			var nor := side.cross(d)
			nor = (nor if nor.y > 0.0 else -nor) * 0.7 + round_normal(p) * 0.5
			var w := minf(need(t) + 0.02, 0.5) if parts > 2 else maxf(need(0.45), need(t))
			for s: float in [-w, w]:
				var e := p + side * s * wide
				put(e, nor.normalized(), Vector2(0.5 + s, 1.0 - t), light * light_at(e) * (0.90 + 0.12 * t))
		for q in parts:
			idx.append_array([i, i + 1, i + 2, i + 1, i + 3, i + 2])
			i += 2

	## A stalk in the colour of paint().
	func stem(low: Vector3, high: Vector3, r: float, sides := 3) -> void:
		var was := [pic, choices, step]
		use(P.BOXWOOD_IN)
		pic = P.LONG_LEAF
		var i := v.size()
		for q in sides:
			var d := PlantKit.way(TAU * q / sides)
			put(low + d * r, d, Vector2(0.60, 0.55), light_at(low))
			put(high + d * r * 0.6, d, Vector2(0.60, 0.50), light_at(high))
		for q in sides:
			var a := i + q * 2
			var b := i + (q + 1) % sides * 2
			idx.append_array([a, a + 1, b, b, a + 1, b + 1])
		pic = was[0]
		choices = was[1]
		step = was[2]

	## A closed body, for the dark inside of a shrub: rings of (radius, height) from the bottom up, not quite round.
	func body(rings: Array, sides: int, light: float, meters := 0.9, uneven := 0.0, oval := 1.0) -> void:
		var i := v.size()
		var along := 0.0
		for r in rings.size():
			if r > 0:
				along += (rings[r] as Vector2).distance_to(rings[r - 1])
			for q in sides + 1:
				var d := PlantKit.way(TAU * q / sides)
				var f := 1.0 + uneven * sin(q % sides * 2.4 + r * 1.9)
				var p := Vector3(d.x * rings[r].x * f, rings[r].y, d.z * rings[r].x * f * oval)
				put(p, round_normal(p), Vector2(pingpong(rings[1].x * TAU * q / sides / meters, 0.96) + 0.02, 0.98 - pingpong(along / meters, 0.96)), light * light_at(p))
		var w := sides + 1
		for r in rings.size() - 1:
			for q in sides:
				var a := i + r * w + q
				idx.append_array([a, a + w, a + 1, a + 1, a + w, a + w + 1])

	func surface(out: ArrayMesh, material: Material) -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		arr[Mesh.ARRAY_INDEX] = idx
		var format := 0
		if not off.is_empty():
			arr[Mesh.ARRAY_CUSTOM0] = off
			format = Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, format)
		if material != null:
			out.surface_set_material(out.get_surface_count() - 1, material)
		return out

	func mesh(material: Material = null) -> ArrayMesh:
		return surface(ArrayMesh.new(), material)


# ------------------------------------------------------------------ what several of them share

## Cards that cross in the middle, then some that lean outwards around it. `high`, `wide`: of a card.
static func clump(m: Maker, at: Vector3, high: float, wide: float, crossed: int, around: int, out := 0.0, lean := 0.5, bend := 0.0, rows := 1) -> void:
	var a0 := m.rng.randf() * TAU
	for q in crossed:
		var a := a0 + PI * (q + m.rng.randf_range(-0.12, 0.12)) / crossed
		m.card(at, Vector3(m.rng.randf_range(-0.08, 0.08), 1, m.rng.randf_range(-0.08, 0.08)), way(a), high * m.rng.randf_range(0.92, 1.08), wide, 1.0, 0.0, rows)
	for q in around:
		var a := a0 + TAU * (q + m.rng.randf_range(-0.15, 0.15)) / around
		var d := way(a)
		m.card(at + d * out, Vector3.UP * cos(lean) + d * sin(lean), Vector3(-d.z, 0, d.x), high * m.rng.randf_range(0.85, 1.05), wide, m.rng.randf_range(0.9, 1.04), bend, rows)


## Twigs all over a round shrub. half: its size from the middle. low: from which height of the ball on (-1 to 1). `other`: every how many-th
## twig takes the next picture (with flowers).
static func twigs(m: Maker, mid: Vector3, half: Vector3, count: int, long: float, low := -0.55, other := 0, depth := 0.75) -> void:
	var first := m.pic
	for q in count:
		var h := lerpf(0.98, low, (q + 0.5) / count)
		var a := q * GOLDEN + m.rng.randf_range(-0.2, 0.2)
		var d := Vector3(cos(a) * sqrt(1.0 - h * h), h, sin(a) * sqrt(1.0 - h * h))
		# Most lie on the shrub like shingles, so that one sees their leaves from the front; every fourth sticks out.
		var out := 1.6 if q % 4 == 3 else m.rng.randf_range(0.45, 0.75)
		var lie := Vector3(m.rng.randf_range(-0.8, 0.8), 0.75, m.rng.randf_range(-0.8, 0.8))
		var along := ((lie - d * lie.dot(d)).normalized() + d * out).normalized()
		var size := long * m.rng.randf_range(0.82, 1.15)
		var tip := mid + d * half * m.rng.randf_range(0.95, 1.05) + along * size * (0.22 if out < 1.0 else 0.0)
		var across := along.cross(d).normalized().rotated(along, m.rng.randf_range(-0.35, 0.35))
		m.pic = first + (1 if other > 0 and q % other == 0 else 0)
		m.card(tip - along * size * depth, along, across, size, size, m.rng.randf_range(0.84, 1.08))
	m.pic = first


# ------------------------------------------------------------------ gardens

const SHRUBS := 5               ## box, hydrangea, spirea, rose, yew
const FLOWERS := 6              ## petunias, marigolds, geraniums, daisies, coneflowers, salvia
const GRASSES := 3

## A round shrub, 0.96 m wide and 0.84 m high.
static func bush() -> ArrayMesh:
	var m := Maker.new(11)
	m.middle = Vector3(0, 0.30, 0)
	m.up = 0.35
	m.clear = 0.70
	m.foot = 0.50
	m.wind = 0.03
	m.tinted(0.80).use(P.BOXWOOD_IN, SHRUBS, 3).body([Vector2(0.18, -0.04), Vector2(0.36, 0.18), Vector2(0.38, 0.42), Vector2(0.24, 0.65), Vector2(0.0, 0.70)], 8, 0.80, 0.9, 0.07)
	m.tinted().use(P.BOXWOOD, SHRUBS, 3)
	twigs(m, Vector3(0, 0.40, 0), Vector3(0.50, 0.47, 0.50), 58, 0.31, -0.62, 3)
	return m.mesh(garden())


## A piece of a low clipped hedge, 0.84 m along x.
static func box() -> ArrayMesh:
	var m := Maker.new(12)
	m.middle = Vector3(0, 0.25, 0)
	m.up = 0.4
	m.clear = 0.6
	m.foot = 0.52
	m.wind = 0.02
	m.tinted(0.92).use(P.BOXWOOD_IN)
	var half := Vector2(0.428, 0.36)
	var top := 0.68
	for q in 4:
		var d: Vector2 = [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)][q]
		var s := Vector2(d.y, -d.x)
		var f := absf(d.x) * half.x + absf(d.y) * half.y
		var w := absf(d.x) * half.y + absf(d.y) * half.x
		_sheet(m, Vector3(d.x * f, -0.05, d.y * f), Vector3(s.x * w, 0, s.y * w), Vector3(0, top + 0.05, 0), Vector3(d.x, 0.25, d.y).normalized(), 0.92, 0.1 * q)
	_sheet(m, Vector3(0, top, 0) - Vector3(0, 0, -half.y), Vector3(half.x, 0, 0), Vector3(0, 0, -half.y * 2.0), Vector3.UP, 1.0, 0.05)
	m.tinted()
	var stands := func(p: Vector3, d: Vector3, long: float) -> void:
		m.use(P.BOXWOOD if m.rng.randf() < 0.6 else P.PRIVET)
		var lie := Vector3(m.rng.randf_range(-1, 1), m.rng.randf_range(-0.1, 1.0), m.rng.randf_range(-1, 1))
		lie = (lie - d * lie.dot(d)).normalized()
		var along := (lie + d * 0.50).normalized()
		m.card(p - along * long * 0.45 + d * 0.005, along, along.cross(d), long, long, m.rng.randf_range(0.90, 1.08))
	for q in 14:
		stands.call(Vector3(lerpf(-0.40, 0.40, (q % 5 + 0.5) / 5.0) + m.rng.randf_range(-0.05, 0.05), top, lerpf(-0.30, 0.30, q / 13.0)), Vector3.UP, 0.27)
	for z: float in [1.0, -1.0]:
		for q in 11:
			stands.call(Vector3(lerpf(-0.42, 0.42, (q * 0.382 + 0.1) - floorf(q * 0.382 + 0.1)), 0.12 + 0.56 * q / 10.0, z * half.y), Vector3(0, 0, z), 0.26)
	for x: float in [1.0, -1.0]:
		for q in 5:
			stands.call(Vector3(x * half.x, 0.16 + 0.12 * q, -0.22 + 0.44 * (q * 0.618 - floorf(q * 0.618))), Vector3(x, 0, 0), 0.24)
	return m.mesh(garden())


## A flat piece of the inside of a hedge: from the middle of its lower edge, half its width, its height.
static func _sheet(m: Maker, low: Vector3, half: Vector3, high: Vector3, nor: Vector3, light: float, shift := 0.0) -> void:
	var i := m.v.size()
	var u := minf(half.length() * 2.0 / 0.9, 0.9)
	var t := minf(high.length() / 0.9, 0.96)
	for y: float in [0.0, 1.0]:
		for x: float in [-1.0, 1.0]:
			var p := low + half * x + high * y
			m.put(p, nor, Vector2(0.02 + minf(shift, 0.96 - u) + u * (x * 0.5 + 0.5), 0.98 - t * y), light * m.light_at(p))
	m.idx.append_array([i, i + 1, i + 2, i + 1, i + 3, i + 2])


## A small evergreen like a cone, 1.85 m high: arborvitae or spruce.
static func cone(high := 1.85, wide := 0.46, many := 92, view: Material = null) -> ArrayMesh:
	var m := Maker.new(13)
	m.middle = Vector3(0, high * 0.42, 0)
	m.up = 0.35
	m.clear = high * 0.55
	m.foot = 0.62
	m.wind = 0.015
	m.tinted(0.95).use(P.YEW_IN).body([Vector2(wide * 0.45, 0.0), Vector2(wide * 0.74, high * 0.12), Vector2(wide * 0.52, high * 0.42), Vector2(0.0, high * 0.93)], 7, 0.80, 0.9, 0.05)
	m.tinted().use(P.ARBORVITAE, 2, 1)
	for q in many:
		var t := pow((q + 0.5) / many, 1.25)
		var r := wide * (1.0 - t) * minf(1.0, 0.72 + t * 3.0)
		var a := q * GOLDEN
		var d := way(a)
		var along := (d * (0.95 if q % 3 == 0 else 0.42) + Vector3.UP * lerpf(0.75, 1.5, t) + Vector3(-d.z, 0, d.x) * m.rng.randf_range(-0.35, 0.35)).normalized()
		var long := lerpf(0.36, 0.24, t) * m.rng.randf_range(0.88, 1.12) * wide / 0.46
		var tip := Vector3(0, 0.10 + (high - 0.20) * t, 0) + d * r + Vector3.UP * long * 0.25
		m.card(tip - along * long * 0.85, along, Vector3(-d.z, 0, d.x).rotated(along, m.rng.randf_range(-0.8, 0.8)), long, long * 0.95, m.rng.randf_range(0.82, 1.08))
	for q in 2:
		m.card(Vector3(0, high - 0.36, 0), Vector3.UP, way(PI * 0.5 * q), 0.38, 0.20, 1.05)
	return m.mesh(view if view != null else garden())


static func hosta() -> ArrayMesh:
	var m := Maker.new(14)
	m.middle = Vector3(0, -0.10, 0)
	m.up = 0.7
	m.clear = 0.22
	m.foot = 0.50
	m.wind = 0.10
	m.use(P.HOSTA, 3, 1)
	for ring in 3:
		var n: int = [8, 6, 4][ring]
		for q in n:
			var a := TAU * (q + 0.5 * ring + m.rng.randf_range(-0.16, 0.16)) / n
			m.tinted(m.rng.randf_range(0.94, 1.10))
			var long: float = [0.43, 0.35, 0.25][ring] * m.rng.randf_range(0.9, 1.1)
			m.leaf(way(a) * 0.02, a, long, [0.17, 0.26, 0.31][ring] * m.rng.randf_range(0.9, 1.1), [0.12, 0.10, 0.05][ring], long * 0.74, [0.86, 0.97, 1.04][ring], 3, m.rng.randf_range(-0.25, 0.25))
	m.tinted().use(P.HOSTA_BLOOM)
	for q in 2:
		m.card(Vector3(0, 0.05, 0), Vector3(0.05, 1, 0), way(q * 1.7), 0.58, 0.40)
	return m.mesh(garden())


static func _flower_cards(m: Maker, from: float, size: float) -> void:
	m.middle = Vector3(0, from - 0.12, 0)
	m.up = 0.8
	m.clear = from + 0.20 * size
	m.foot = 0.55
	m.wind = 0.10
	m.tinted().use(P.PETUNIA, FLOWERS, 1)
	clump(m, Vector3(0, from - 0.01, 0), 0.38 * size, 0.42 * size, 3, 0)
	clump(m, Vector3(0, from - 0.01, 0), 0.35 * size, 0.40 * size, 0, 6, 0.06 * size, 0.42)
	clump(m, Vector3(0, from - 0.01, 0), 0.30 * size, 0.38 * size, 0, 5, 0.10 * size, 0.85)


## A clump of flowers, some 0.55 m wide. The plant's colour is that of the petals.
static func flowers() -> ArrayMesh:
	var m := Maker.new(15)
	_flower_cards(m, 0.0, 1.0)
	return m.mesh(garden())


## What grows out of a flower pot, for a second surface of the pot.
static func potted(out: ArrayMesh, from: float) -> void:
	var m := Maker.new(16)
	_flower_cards(m, from, 0.92)
	m.surface(out, garden())


## Ornamental grass, about 1.1 m high.
static func tall_grass() -> ArrayMesh:
	var m := Maker.new(17)
	m.middle = Vector3(0, 0.1, 0)
	m.up = 0.6
	m.clear = 0.55
	m.foot = 0.50
	m.wind = 0.16
	m.tinted().use(P.FOUNTAIN, GRASSES, 1)
	clump(m, Vector3.ZERO, 1.12, 1.05, 3, 0, 0.0, 0.0, 0.0, 2)
	clump(m, Vector3.ZERO, 0.98, 0.92, 0, 5, 0.03, 0.42, 0.06, 2)
	return m.mesh(garden())


## What comes up in cracks: grass, plantain or clover.
static func weed() -> ArrayMesh:
	var m := Maker.new(18)
	m.up = 1.0
	m.clear = 0.10
	m.foot = 0.65
	m.wind = 0.08
	m.tinted().use(P.WEED_GRASS, 3, 1)
	clump(m, Vector3(0, -0.005, 0), 0.21, 0.22, 2, 3, 0.01, 0.75)
	return m.mesh(garden())


static func dandelion(view: Material = null) -> ArrayMesh:
	var m := Maker.new(19)
	m.up = 1.0
	m.clear = 0.05
	m.foot = 0.72
	m.wind = 0.08
	m.tinted().use(P.DANDELION_LEAF)
	for q in 8:
		m.leaf(Vector3(0, 0.004, 0), TAU * (q + m.rng.randf_range(-0.2, 0.2)) / 8.0, m.rng.randf_range(0.12, 0.17), 0.035, 0.030, 0.065, m.rng.randf_range(0.88, 1.08), 2)
	m.use(P.DANDELION)
	for q in 2:
		m.card(Vector3.ZERO, Vector3.UP, way(0.4 + q * 1.5), 0.21, 0.18)
	return m.mesh(view if view != null else garden())


# ------------------------------------------------------------------ hedges

## A panel of a clipped hedge for FenceKit, stretched by plant.gdshader: x and y are shares of its length and height, `off` meters more.
static func hedge_panel() -> ArrayMesh:
	var m := Maker.new(20)
	m.wind = 0.0
	m.clear = 0.001
	m.foot = 1.0
	m.tinted(0.9).use(P.BOXWOOD_IN)
	# The inside, from the front over the top to the back: [height, meters more, depth, normal, how light].
	var line := [[0.0, -0.1, 0.33, Vector3(0, 0.1, 1), 0.52], [0.45, 0.0, 0.42, Vector3(0, 0.2, 1), 0.78], [0.90, 0.0, 0.40, Vector3(0, 0.6, 1), 0.92], [1.0, -0.03, 0.27, Vector3(0, 1, 0.4), 0.98],
		[1.0, -0.03, -0.27, Vector3(0, 1, -0.4), 0.98], [0.90, 0.0, -0.40, Vector3(0, 0.6, -1), 0.92], [0.45, 0.0, -0.42, Vector3(0, 0.2, -1), 0.78], [0.0, -0.1, -0.33, Vector3(0, 0.1, -1), 0.52]]
	var tall := [0.02, 0.45, 0.88, 0.98, 0.50, 0.02, 0.45, 0.90]
	for part in 3:                  # each picture is about a meter high
		var from: int = [0, 3, 4][part]
		var to: int = [3, 4, 7][part]
		for q in range(from, to):
			for e: Vector2 in [Vector2(0, q), Vector2(1, q), Vector2(0, q + 1), Vector2(1, q + 1)]:
				var o: Array = line[int(e.y)]
				_at(m, Vector3(e.x, o[0], o[2]), Vector2(0, o[1]), o[3], Vector2(0.02 + 0.96 * e.x, 0.98 - (tall[int(e.y)] if part != 1 else 0.3 + 0.6 * (e.y - 3))), o[4])
			var i := m.v.size() - 4
			m.idx.append_array([i, i + 2, i + 1, i + 1, i + 2, i + 3])
	for end in 2:
		for e: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(1, 1)]:
			_at(m, Vector3(end, e.y * 0.96, e.x * 0.36), Vector2(0, -0.1 * (1.0 - e.y)), Vector3(end * 2 - 1, 0.2, 0), Vector2(0.5 + e.x * 0.4, 0.96 - 0.9 * e.y), 0.6 + 0.35 * e.y, float(end))
		var i := m.v.size() - 4
		m.idx.append_array([i, i + 1, i + 2, i + 1, i + 3, i + 2])
	m.tinted()
	var twig := func(p: Vector3, d: Vector3, light: float, last := 0.0) -> void:
		m.use(P.PRIVET if m.rng.randf() < 0.6 else P.BOXWOOD)
		var long := m.rng.randf_range(0.30, 0.40)
		var lie := Vector3(m.rng.randf_range(-1, 1), m.rng.randf_range(0.0, 1.1), m.rng.randf_range(-1, 1))
		lie = (lie - d * lie.dot(d)).normalized()
		var along := (lie + d * 0.55).normalized()
		var across := along.cross(d).normalized()
		var w := m.need(0.45) * long
		var f := m.rng.randf_range(0.88, 1.08) * light
		for t: float in [0.0, 1.0]:
			for s: float in [-w, w]:
				var o := along * long * (t - 0.45) + across * s
				_at(m, p + Vector3(0, 0, o.z), Vector2(o.x, o.y), (d + Vector3(0, 0.35, 0) + o * 0.8).normalized(), Vector2(0.5 + s / long, 1.0 - t), f, last)
		var i := m.v.size() - 4
		m.idx.append_array([i, i + 1, i + 2, i + 1, i + 3, i + 2])
	for z: float in [1.0, -1.0]:
		for q in 20:
			var h := 0.10 + 0.85 * (q + 0.5) / 20.0
			var x := q * 0.618 + 0.2 * z
			twig.call(Vector3(x - floorf(x), h, z * (0.41 if h < 0.9 else 0.36)), Vector3(0, 0.15, z).normalized(), lerpf(0.62, 1.0, minf(h / 0.7, 1.0)))
	for q in 14:
		var x := q * 0.382 + 0.05
		twig.call(Vector3(x - floorf(x), 0.99, lerpf(-0.30, 0.30, (q + 0.5) / 14.0)), Vector3.UP, 1.04)
	for end in 2:
		for q in 7:
			twig.call(Vector3(end, 0.15 + 0.13 * q, 0.25 * sin(q * 2.4)), Vector3(end * 2 - 1, 0.1, 0).normalized(), lerpf(0.65, 1.0, q / 6.0), float(end))
	return m.mesh(hedge())


static func _at(m: Maker, p: Vector3, more: Vector2, nor: Vector3, tex: Vector2, light: float, last := 0.0) -> void:
	m.v.append(p)
	m.n.append(nor.normalized())
	m.c.append(m.col)
	m.uv.append(tex)
	m.uv2.append(Vector2(m.pic + 0.10 * clampf(light, 0.0, 1.0), 2.0 * (1 + 16) + light))
	m.off.append_array([more.x, more.y, last])


# ------------------------------------------------------------------ wild plants (GroundCover)

static func _low(seed_: int, clear: float, foot := 0.60, wind := 0.12) -> Maker:
	var m := Maker.new(seed_)
	m.middle = Vector3(0, -0.6, 0)
	m.up = 0.8
	m.clear = clear
	m.foot = foot
	m.wind = wind
	return m.tinted()


## Kind -> mesh, without material.
static func wild_plants() -> Dictionary:
	var out := {}
	var m := _low(31, 0.26, 0.62, 0.25)
	clump(m.use(P.GRASS, 3, 1), Vector3(0, -0.01, 0), 0.40, 0.52, 3, 0)
	out["grass"] = m.mesh()
	m = _low(38, 0.20, 0.74, 0.20)               # what stands in lawns and pastures: no ears
	clump(m.use(P.GRASS), Vector3(0, -0.01, 0), 0.22, 0.36, 3, 0)
	out["turf"] = m.mesh()
	m = _low(32, 0.60, 0.55, 0.18)
	clump(m.use(P.REED, 2, P.REED_LEAVES - P.REED), Vector3(0, -0.02, 0), 1.35, 1.05, 3, 0)
	out["tall"] = m.mesh()
	m = _low(33, 0.60, 0.55, 0.12)
	clump(m.use(P.CATTAIL), Vector3(0, -0.02, 0), 1.45, 1.05, 3, 0)
	out["cattail"] = m.mesh()
	m = _low(34, 0.55, 0.58, 0.16)
	clump(m.use(P.WHEAT), Vector3(0, -0.02, 0), 0.94, 0.86, 3, 0)
	out["wheat"] = m.mesh()
	m = _low(35, 0.30, 0.50, 0.12)
	m.use(P.FERN, 2, 1)
	for q in 8:
		var a := TAU * (q + m.rng.randf_range(-0.2, 0.2)) / 8.0
		m.leaf(way(a) * 0.02, a, m.rng.randf_range(0.56, 0.72), 0.36 + 0.12 * (q % 2), 0.22, 0.52, m.rng.randf_range(0.88, 1.06), 3, m.rng.randf_range(-0.15, 0.15))
	out["fern"] = m.mesh()
	m = _low(36, 0.30, 0.60, 0.16)
	clump(m.use(P.WILD, 5, 1), Vector3(0, -0.01, 0), 0.56, 0.52, 3, 0)
	out["flower"] = m.mesh()
	m = _low(37, 0.12, 0.65, 0.10)
	clump(m.use(P.WEED_CLOVER), Vector3(0, -0.01, 0), 0.24, 0.30, 2, 3, 0.02, 0.8)
	out["clover"] = m.mesh()
	out["dandelion"] = dandelion()
	# The floor of the woods.
	m = _low(39, 0.16, 0.66, 0.10)
	clump(m.use(P.TRILLIUM), Vector3(0, -0.01, 0), 0.32, 0.34, 2, 0)
	out["trillium"] = m.mesh()
	m = _low(40, 0.18, 0.62, 0.10)
	clump(m.use(P.MAYAPPLE, 3, 1), Vector3(0, -0.01, 0), 0.36, 0.38, 2, 0)
	out["woodflower"] = m.mesh()
	m = _low(41, 0.08, 0.80, 0.0)
	clump(m.use(P.MUSHROOMS, 2, 1), Vector3(0, -0.01, 0), 0.17, 0.19, 2, 0)
	out["mushroom"] = m.mesh()
	m = _low(42, 0.50, 0.66, 0.12)
	clump(m.use(P.SAPLING), Vector3(0, -0.02, 0), 1.15, 0.95, 2, 0)
	out["sapling"] = m.mesh()
	m = _low(43, 0.40, 0.55, 0.12)
	m.use(P.BRACKEN)
	for q in 5:
		var a := TAU * (q + m.rng.randf_range(-0.2, 0.2)) / 5.0
		m.leaf(way(a) * 0.03, a, m.rng.randf_range(0.62, 0.84), 0.52 + 0.14 * (q % 2), 0.16, 0.74, m.rng.randf_range(0.88, 1.06), 3, m.rng.randf_range(-0.12, 0.12))
	out["bracken"] = m.mesh()
	m = _low(44, 0.20, 0.62, 0.20)
	clump(m.use(P.SEDGE), Vector3(0, -0.01, 0), 0.36, 0.52, 3, 0)
	out["sedge"] = m.mesh()
	m = _low(45, 0.25, 0.62, 0.12)
	clump(m.use(P.HORSETAIL), Vector3(0, -0.01, 0), 0.50, 0.50, 2, 0)
	out["horsetail"] = m.mesh()
	# Tall flowers of dry and of wet places.
	m = _low(46, 0.45, 0.58, 0.14)
	clump(m.use(P.MILKWEED, 3, 1), Vector3(0, -0.01, 0), 0.90, 0.80, 3, 0)
	out["tall_flower"] = m.mesh()
	m = _low(47, 0.50, 0.58, 0.14)
	clump(m.use(P.JOE_PYE, 3, 1), Vector3(0, -0.01, 0), 1.10, 0.95, 3, 0)
	out["wet_flower"] = m.mesh()
	return out
