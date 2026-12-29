class_name BoatMaker
extends RefCounted
## Builds canoes, kayaks and paddles from the numbers in BoatCatalog: one mesh each, drawn with boat.gdshader.
## In a boat -Z is the bow, the origin lies on the bottom in the middle. Safe on worker threads.
##
## What a point of the hull is called: `u` runs from -1 at the bow to 1 at the stern, `t` from 0 at the keel to 1 at
## the edge (gunwale).

## What it is made of. The number goes to the shader in the color's alpha.
enum { PLAIN, GLOSS, STRIPS, RIBS, METAL, BARK, WOOD, CLOTH, CAMO, CANE, KEVLAR, SKIN, LASHED, RUBBER }

const STUFF := {"plastic": PLAIN, "gloss": GLOSS, "strips": STRIPS, "metal": METAL, "canvas": GLOSS, "bark": BARK, "kevlar": KEVLAR,
	"skin": SKIN, "rubber": RUBBER}
const THICK := 0.012
const DRY := 0.022                   ## the floor inside lies at least this much above the water around it
const BLADE := 0.46

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var idx := PackedInt32Array()

var s: Dictionary                    ## the design
var half := 1.0
var fine := true


# ------------------------------------------------------------------ what comes out

## The whole boat. `fine` false: for far away.
static func boat(id: String, look: int, seed_: int, fine_ := true) -> ArrayMesh:
	var m := BoatMaker.new()
	m.s = BoatCatalog.ALL[id]
	m.half = float(m.s.long) * 0.5
	m.fine = fine_
	var colors: Array = m.s.looks[look]
	var camo := float(seed_ % 100) / 100.0 < float(m.s.get("camo", 0.0))
	if m.s.has("tubes"):
		m._inflatable(colors)
	elif m.s.type == BoatCatalog.CANOE:
		m._canoe(colors, camo, seed_)
	else:
		m._kayak(colors, camo)
	return m.mesh()


## Points around the hull for its collision.
static func corners(id: String) -> PackedVector3Array:
	var m := BoatMaker.new()
	m.s = BoatCatalog.ALL[id]
	m.half = float(m.s.long) * 0.5
	var out := PackedVector3Array()
	for u: float in [-0.99, -0.8, -0.45, 0.0, 0.45, 0.8, 0.99]:
		for t: float in [0.0, 0.45, 1.0]:
			var p := m.skin(u, t)
			out.append(p)
			out.append(Vector3(-p.x, p.y, p.z))
	return out


## The hole a boat makes in the water, for water.gdshader: how long and wide it is at the waterline (halves), and the
## exponents of its outline. A little smaller than the hull, so that nothing shows around it.
static func hole(id: String, depth: float) -> Array:
	var m: BoatMaker = MotorBoatMaker.of(id) if BoatCatalog.has_motor(id) else BoatMaker.new()
	m.s = BoatCatalog.ALL[id]
	m.half = float(m.s.long) * 0.5
	var long := 0.05
	for k in 40:
		var u := k / 40.0
		if m.keel(u) < depth and m.keel(-u) < depth:
			long = u
	var wide := m.wet(0.0, depth) * 0.96
	# The outline 1 - |x|^a, to the power b, that stays inside the hull.
	var a := 2.0
	var b := 1.0
	for trial: Vector2 in [Vector2(3.0, 0.55), Vector2(2.6, 0.65), Vector2(2.4, 0.75), Vector2(2.2, 0.85), Vector2(2.0, 1.0), Vector2(1.8, 1.2), Vector2(1.5, 1.5)]:
		a = trial.x
		b = trial.y
		var fits := true
		for k in range(1, 20):
			var f := k / 20.0
			fits = fits and wide * pow(1.0 - pow(f, a), b) < minf(m.wet(f * long, depth), m.wet(-f * long, depth))
		if fits:
			break
	return [long * m.half, wide, a, b]


## For a paddler sitting in it: is there something at the waterline this far from the middle?
func wet(u: float, depth: float) -> float:
	var best := 0.0
	for k in 25:
		var p := skin(u, k / 24.0)
		if p.y <= depth:
			best = maxf(best, p.x)
	return best


func mesh() -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = idx
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out


# ------------------------------------------------------------------ the shape of a hull

## Half its width at the edge.
func beam(u: float) -> float:
	var w := float(s.wide) * 0.5
	if u > 0.0 and s.has("transom"):
		return w * (1.0 - (1.0 - float(s.transom)) * pow(u, 2.4))
	return w * pow(maxf(1.0 - pow(absf(u), float(s.full)), 0.0), float(s.blunt))


func sheer(u: float) -> float:
	var high: float = s.bow
	if u > 0.0:
		high = lerpf(float(s.deep), high, 0.12 if s.has("transom") else 0.85)
	return lerpf(float(s.deep), high, pow(absf(u), 3.2))


## Height of the bottom: rockered, and rounding up into the stem at the ends.
func keel(u: float) -> float:
	var a := absf(u)
	var y := float(s.rocker) * pow(a, 2.6)
	if u > 0.0 and s.has("transom"):
		return y
	var from := 1.0 - clampf(float(s.bow) * (0.62 if s.type == BoatCatalog.CANOE else 1.1) / half, 0.06, 0.32)
	if a > from:
		var f := (a - from) / (1.0 - from)
		y += (sheer(u) * 0.97 - y) * (1.0 - sqrt(maxf(1.0 - f * f, 0.0)))
	return y


## A point of the outside, on the right.
func skin(u: float, t: float) -> Vector3:
	var a := t * PI * 0.5
	var ends := pow(absf(u), 2.6)
	if u > 0.0 and s.has("transom"):
		ends = 0.0
	var e := 2.0 / lerpf(float(s.boxy), 1.35, ends)
	var low := keel(u)
	return Vector3(beam(u) * pow(sin(a), e), low + (sheer(u) - low) * (1.0 - pow(maxf(cos(a), 0.0), e)), u * half)


## Half the width inside, at this height.
func inside(u: float, y: float) -> float:
	var best := 0.0
	for k in 17:
		var p := skin(u, k / 16.0)
		if p.y <= y + 0.005:
			best = maxf(best, p.x)
	return maxf(best - THICK, 0.0)


## Height of a kayak's deck.
func deck(u: float, x: float) -> float:
	var b := maxf(beam(u), 0.001)
	var f := clampf(1.0 - (x / b) * (x / b), 0.0, 1.0)
	var y := sheer(u) + float(s.crown) * f * (1.0 - pow(absf(u), 4.0)) * (1.15 if u < 0.0 else 0.85)
	if s.has("open_top"):
		y = maxf(y - _wells(u * half, absf(x)), minf(y, float(s.draft) + 0.035))
	return y


## Where one sits, puts the feet and stows things on a sit-on-top: how deep it is there.
func _wells(z: float, x: float) -> float:
	var at: float = s.seat[0]
	var small := minf(half / 1.6, 1.0)
	var w := float(s.wide) * 0.5
	var d := 0.095 * _bowl(z - at, 0.27, 0.05) * _bowl(x, w * 0.60, 0.05)
	d = maxf(d, 0.115 * _bowl(z - at + 0.76 * small, 0.36 * small, 0.05) * _bowl(x - w * 0.42, 0.085, 0.035))
	if half > 1.3:
		d = maxf(d, 0.075 * _bowl(z - at - 0.72 * small, 0.30 * small, 0.06) * _bowl(x, w * 0.55, 0.05))
	return d


static func _bowl(d: float, reach: float, soft: float) -> float:
	return smoothstep(reach + soft, reach - soft, absf(d))


# ------------------------------------------------------------------ surfaces

static func ink(color: Color, kind: int) -> Color:
	return Color(color.r, color.g, color.b, kind / 15.0)


func _add(p: Vector3, normal: Vector3, col: Color, at: Vector2, more := Vector2.ZERO) -> void:
	v.append(p)
	n.append(normal)
	c.append(col)
	uv.append(at)
	uv2.append(Vector2(p.y, 0.0) if more == Vector2.ZERO else more)


## A smooth surface over rows of points. `paint`: a color, or called with (row, column, point). The texture runs along
## z and, measured from the middle of each row, across.
func grid(rows: Array, paint: Variant) -> void:
	var base := v.size()
	var wide: int = rows[0].size()
	var last := rows.size() - 1
	var old := PackedVector3Array()
	old.resize(wide)
	for i in rows.size():
		var row: PackedVector3Array = rows[i]
		var before: PackedVector3Array = rows[maxi(i - 1, 0)]
		var after: PackedVector3Array = rows[mini(i + 1, last)]
		var across := PackedFloat32Array()
		across.resize(wide)
		for k in range(1, wide):
			across[k] = across[k - 1] + row[k].distance_to(row[k - 1])
		var mid := across[wide / 2]
		for k in wide:
			var normal := (after[k] - before[k]).cross(row[mini(k + 1, wide - 1)] - row[maxi(k - 1, 0)])
			if normal.length_squared() < 1e-12:
				normal = old[k] if i > 0 else (rows[1][mini(k + 1, wide - 1)] - rows[1][maxi(k - 1, 0)]).cross(Vector3.BACK) * -1.0
			normal = normal.normalized()
			old[k] = normal
			_add(row[k], normal, paint.call(i, k, row[k]) if paint is Callable else paint, Vector2(row[k].z, across[k] - mid))
	for i in last:
		for k in wide - 1:
			var a := base + i * wide + k
			idx.append_array([a, a + 1, a + wide, a + 1, a + wide + 1, a + wide])


func tube(pts: Array, r: Variant, paint: Color, sides := 6, closed := false) -> void:
	if not fine:
		sides = 3
	var rows := []
	var cnt := pts.size()
	var ax := Vector3.ZERO
	for i in cnt + (1 if closed else 0):
		var here: Vector3 = pts[i % cnt]
		var prev: Vector3 = pts[(i - 1 + cnt) % cnt] if closed or i > 0 else here
		var next: Vector3 = pts[(i + 1) % cnt] if closed or i < cnt - 1 else here
		var dir := (next - prev).normalized()
		if ax == Vector3.ZERO:
			ax = dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT)
		ax = (ax - dir * ax.dot(dir)).normalized()
		var ay := ax.cross(dir)
		var rad: float = r[i % cnt] if r is Array else r
		var row := PackedVector3Array()
		for k in sides + 1:
			var a := TAU * k / sides
			row.append(here + (ax * cos(a) + ay * sin(a)) * rad)
		rows.append(row)
	if closed:
		rows[-1] = rows[0]
	var from := v.size()
	grid(rows, paint)
	# The texture of a pole runs along it, whichever way that is.
	var far := 0.0
	for i in rows.size():
		if i > 0:
			far += (pts[i % cnt] as Vector3).distance_to(pts[i - 1])
		for k in sides + 1:
			uv[from + i * (sides + 1) + k].x = far


func box(center: Vector3, size: Vector3, paint: Color, b := Basis.IDENTITY) -> void:
	var h := size * 0.5
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var out := Vector3.ZERO
			out[axis] = side
			var p := Vector3.ZERO
			p[(axis + 1) % 3] = 1.0
			var q := out.cross(p)
			var base := v.size()
			var long := size[(axis + 1) % 3]
			var wide := absf(q.dot(size))
			for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				var at := center + b * ((out + p * e.x + q * e.y) * h)
				# The grain follows the longer side.
				var tex := Vector2(e.x * long, e.y * wide) * 0.5
				_add(at, b * out, paint, tex if long >= wide else Vector2(tex.y, tex.x))
			idx.append_array([base, base + 2, base + 1, base + 1, base + 2, base + 3])


## A flat lid with a rim, standing out of the deck.
func lid(center: Vector3, rx: float, rz: float, high: float, paint: Color, up := Vector3.UP) -> void:
	var b := Basis(Quaternion(Vector3.UP, up))
	var rows := []
	for r: Vector2 in [Vector2(1.0, -0.01), Vector2(1.0, high * 0.8), Vector2(0.93, high), Vector2(0.80, high), Vector2(0.76, high * 0.75), Vector2(0.0, high * 0.95)]:
		var row := PackedVector3Array()
		for k in 17:
			var a := TAU * k / 16.0
			row.append(center + b * Vector3(sin(a) * rx * r.x, r.y, cos(a) * rz * r.x))
		rows.append(row)
	grid(rows, paint)


func _stations(count: int, extra := []) -> Array:
	var out := []
	for k in count + 1:
		# Closer together toward the ends, where the shape changes.
		out.append(sin(lerpf(-1.0, 1.0, float(k) / count) * PI * 0.5) * 0.35 + lerpf(-1.0, 1.0, float(k) / count) * 0.65)
	if fine:
		extra = extra + [-0.985, -0.965, 0.965, 0.985]
	for e: float in extra:
		if out.all(func(o): return absf(o - e) > 0.004):
			out.append(e)
	out.sort()
	return out


## The hull from edge to edge, at these stations.
func _shell(stations: Array, steps: int) -> Array:
	var rows := []
	for u: float in stations:
		var row := PackedVector3Array()
		for k in range(-steps, steps + 1):
			var p := skin(u, absf(k) / float(steps))
			row.append(Vector3(p.x * signf(k), p.y, p.z))
		rows.append(row)
	return rows


## And its inside, a little smaller. The floor stays above the water.
func _lining(stations: Array, steps: int, top := 0.0) -> Array:
	var rows := []
	for u: float in stations:
		var row := PackedVector3Array()
		var w := maxf(beam(u), 0.001)
		for k in range(-steps, steps + 1):
			var p := skin(u, absf(k) / float(steps))
			p.x *= maxf(w - THICK, 0.0) / w
			p.y = maxf(p.y + THICK * 0.6 * (1.0 - absf(k) / float(steps)), minf(float(s.draft) + DRY, sheer(u) - 0.01)) - top * absf(k) / float(steps)
			row.append(Vector3(p.x * signf(k), p.y, p.z))
		rows.append(row)
	return rows


func _edge(from: float, to: float, side: float, count: int, y := 0.0, x := 0.0) -> Array:
	var pts := []
	for k in count + 1:
		var u := lerpf(from, to, float(k) / count)
		pts.append(Vector3(side * maxf(beam(u) + x, 0.0), sheer(u) + y, u * half))
	return pts


# ------------------------------------------------------------------ canoes

func _canoe(colors: Array, camo: bool, seed_: int) -> void:
	var stuff: int = CAMO if camo else STUFF[s.stuff]
	var metal: bool = s.stuff == "metal"
	var trim: Color = colors[2]
	var trim_kind := METAL if trim == BoatCatalog.ALLOY else PLAIN if trim == BoatCatalog.BLACK else WOOD
	if s.has("lashed"):
		trim_kind = LASHED
	var many := 26 if fine else 8
	var steps := 7 if fine else 3
	var stations := _stations(many)
	var out := ink(colors[0], stuff)
	var worn: bool = s.stuff == "canvas"
	grid(_shell(stations, steps), out)
	var lining := RIBS if s.has("ribs") else stuff
	if metal or worn and not s.has("ribs"):
		lining = METAL
	grid(_reversed(_lining(stations, steps)), ink(colors[1], lining))
	if s.has("transom"):
		_transom(ink(colors[0], stuff), ink(trim, trim_kind))
	# The rail along the edge, and little decks at the ends.
	var stern := 1.0
	for side: float in [-1.0, 1.0]:
		tube(_edge(-0.995, stern, side, many, 0.004, 0.002), 0.0135 if trim_kind != METAL else 0.011, ink(trim, trim_kind))
	for end: float in [-1.0, 1.0]:
		if end > 0.0 and s.has("transom"):
			continue
		var from := 1.0 - 0.36 / half
		var rows := []
		for k in 5:
			var u := lerpf(from, 0.995, k / 4.0) * end
			var y := sheer(u) + 0.006
			rows.append(PackedVector3Array([Vector3(-beam(u), y, u * half), Vector3(0, y + 0.014 * (1.0 - k / 4.0), u * half), Vector3(beam(u), y, u * half)]))
		if end < 0.0:
			rows.reverse()
		grid(_reversed(rows), ink(trim, METAL if metal else trim_kind if trim_kind != LASHED else WOOD))
	var wood := ink(BoatCatalog.ALLOY if metal else trim if trim_kind in [WOOD, LASHED] else BoatCatalog.ASH, METAL if metal else WOOD)
	for z: float in s.thwarts:
		var y := sheer(z / half) - 0.012
		var w := beam(z / half) - THICK
		if metal:
			tube([Vector3(-w, y, z), Vector3(w, y, z)], 0.014, wood)
		elif absf(z) < 0.1:
			# The yoke: hollowed out for the neck of whoever carries it.
			tube([Vector3(-w, y, z), Vector3(-0.24, y, z), Vector3(-0.10, y, z + 0.05), Vector3(0.10, y, z + 0.05), Vector3(0.24, y, z), Vector3(w, y, z)], [0.018, 0.022, 0.024, 0.024, 0.022, 0.018], wood)
		else:
			box(Vector3(0, y, z), Vector3(w * 2.0, 0.018, 0.055), wood)
	for z: float in s.benches:
		_bench(z, wood, metal)
	for z: float in s.get("pads", []):
		_pad(z)
	if not fine:
		return
	if s.has("bags"):
		for end: float in [-1.0, 1.0]:
			_airbag(end)
	if metal:
		_rivets(trim)
	if s.has("keel"):
		tube(_stations(14).map(func(u): return Vector3(0, keel(u * 0.86) - 0.002, u * 0.86 * half)), 0.008, ink(colors[0].darkened(0.1), METAL), 5)
	if s.has("number"):
		_number(10 + seed_ % 89)
	# A loop at each end for the rope.
	for end: float in [-1.0, 1.0]:
		if end > 0.0 and s.has("transom"):
			continue
		var tip := skin(0.985 * end, 0.8)
		tube([tip + Vector3(0, 0.03, 0), tip + Vector3(0, 0.035, 0.05 * end), tip + Vector3(0, -0.03, 0.055 * end), tip + Vector3(0, -0.045, 0)], 0.006, ink(BoatCatalog.BLACK, CLOTH), 5)


static func _reversed(rows: Array) -> Array:
	var out := rows.duplicate()
	out.reverse()
	return out


func _transom(paint: Color, trim: Color) -> void:
	var rows := []
	for f: float in [0.0, 1.0]:
		var row := PackedVector3Array()
		for k in range(-6, 7):
			var p := skin(1.0, absf(k) / 6.0)
			row.append(Vector3(p.x * signf(k), lerpf(p.y, sheer(1.0), f), p.z))
		rows.append(row)
	grid(rows, paint)
	grid(_reversed(rows.map(func(r): return PackedVector3Array(Array(r).map(func(p): return p - Vector3(0, 0, THICK * 1.5))))), paint)
	var w := beam(1.0)
	box(Vector3(0, sheer(1.0), half - 0.01), Vector3(w * 2.0, 0.03, 0.045), trim)


func _bench(z: float, wood: Color, metal: bool) -> void:
	var y := float(s.seat[1]) - 0.02
	var w := inside(z / half, y)
	if metal:
		# Bent sheet metal, with a lip.
		box(Vector3(0, y, z), Vector3(w * 2.0, 0.012, 0.26), wood)
		for e: float in [-0.13, 0.13]:
			box(Vector3(0, y - 0.018, z + e), Vector3(w * 2.0, 0.045, 0.008), wood)
		return
	for e: float in [-0.12, 0.12]:
		box(Vector3(0, y, z + e), Vector3(w * 2.0, 0.022, 0.034), wood)
	var broad := minf(w, 0.21)
	for e: float in [-1.0, 1.0]:
		box(Vector3(e * broad, y, z), Vector3(0.030, 0.022, 0.21), wood)
	box(Vector3(0, y + 0.004, z), Vector3(broad * 2.0 - 0.03, 0.010, 0.21), ink(Color(0.68, 0.53, 0.32) if s.has("cane") else Color(0.10, 0.10, 0.11), CANE))
	if not s.has("cane") and fine:
		for e: float in [-1.0, 1.0]:
			box(Vector3(e * w * 0.96, (y + sheer(z / half)) * 0.5, z), Vector3(0.012, sheer(z / half) - y, 0.22), wood)


## A seat of foam right on the floor.
func _pad(z: float) -> void:
	var y := float(s.seat[1])
	var grey := ink(Color(0.13, 0.13, 0.14), CLOTH)
	var low := float(s.draft)
	box(Vector3(0, (low + y) * 0.5 - 0.01, z), Vector3(0.36, y - low, 0.30), grey)
	if s.paddle == "double":
		box(Vector3(0, y + 0.11, z + 0.17), Vector3(0.34, 0.20, 0.035), grey, Basis(Vector3.RIGHT, 0.18))


## Air in the ends keeps a whitewater canoe up when it is full of water.
func _airbag(end: float) -> void:
	var rows := []
	for k in 9:
		var f := k / 8.0
		var u := lerpf(0.42, 0.95, f) * end
		var round_ := sin(minf(f * 5.0, 1.0) * PI * 0.5)
		var row := PackedVector3Array()
		for q in 11:
			var a := PI * q / 10.0
			var w := (beam(u) - 0.02) * round_
			row.append(Vector3(-cos(a) * w, sheer(u) - 0.10 + (0.11 * sin(a)) * round_, u * half))
		rows.append(row)
	grid(_reversed(rows) if end > 0.0 else rows, ink(Color(0.75, 0.72, 0.60), RUBBER))
	for k in 4:
		var u := lerpf(0.47, 0.80, k / 3.0) * end
		var w := beam(u)
		var x := lerpf(0.47, 0.80, (k + 0.6) / 3.0) * end
		tube([Vector3(-w, sheer(u), u * half), Vector3(0, sheer(u) + 0.035, (u + x) * 0.5 * half), Vector3(beam(x), sheer(x), x * half)], 0.004, ink(BoatCatalog.BLACK, CLOTH), 4)


## Two halves of sheet metal are riveted to the ends and along the bottom.
func _rivets(col: Color) -> void:
	for side: float in [-1.0, 1.0]:
		for k in 60:
			var u := lerpf(-0.93, 0.93, k / 59.0)
			var p := skin(u, 0.93)
			var q := skin(u, 0.86)
			var out := Vector3((p - q).y, -(p - q).x, 0).normalized()
			_dot(Vector3(side * p.x, p.y, p.z), Vector3(side * out.x, out.y, 0), ink(col.darkened(0.12), METAL))


func _dot(at: Vector3, out: Vector3, paint: Color) -> void:
	var a := Vector3.BACK * 0.006
	var b := out.cross(Vector3.BACK) * 0.006
	var base := v.size()
	_add(at + out * 0.004, out, paint, Vector2.ZERO)
	for e: Vector3 in [a, b, -a, -b]:
		_add(at + e, (e.normalized() + out * 0.4).normalized(), paint, Vector2.ZERO)
	for k in 4:
		idx.append_array([base, base + 1 + (k + 1) % 4, base + 1 + k])


## Big figures on both sides of the bow, as rental boats have them.
func _number(what: int) -> void:
	const LINES := {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcdfg"}
	const AT := {"a": [0.5, 1.0, 0], "b": [1.0, 0.75, 1], "c": [1.0, 0.25, 1], "d": [0.5, 0.0, 0], "e": [0.0, 0.25, 1], "f": [0.0, 0.75, 1], "g": [0.5, 0.5, 0]}
	var text := str(what)
	for side: float in [-1.0, 1.0]:
		for k in text.length():
			for bar: String in LINES[text[k]]:
				var e: Array = AT[bar]
				# Read from the left on both sides.
				var along := (k * 0.115 + float(e[0]) * 0.07) * side
				var start := -half * 0.62 - side * 0.09
				var u := (start - along) / half if side > 0.0 else (start - along) / half
				var t := 0.70 + float(e[1]) * 0.20
				var rows := []
				var hu := (0.045 if int(e[2]) == 0 else 0.011) / half
				var ht := 0.020 if int(e[2]) == 0 else 0.058
				for a: float in [-1.0, 1.0]:
					var row := PackedVector3Array()
					for b: float in [-1.0, 0.0, 1.0]:
						var p := skin(u + a * hu, t + b * ht) + Vector3(0.0035, 0, 0)
						row.append(Vector3(p.x * side, p.y, p.z))
					rows.append(row)
				grid(rows if side > 0.0 else _reversed(rows), ink(BoatCatalog.WHITE, PLAIN))


# ------------------------------------------------------------------ kayaks

## Half the width of the cockpit at a place, 0 where there is none.
func _hole_at(z: float) -> float:
	for h: Array in s.get("holes", []):
		var f := absf(z - float(h[0])) / float(h[1])
		if f < 1.0:
			return float(h[2]) * pow(1.0 - pow(f, 2.6), 0.5)
	return 0.0


func _kayak(colors: Array, camo: bool) -> void:
	var stuff: int = CAMO if camo else STUFF[s.stuff]
	var low: Color = colors[0]
	var high: Color = colors[1]
	var trim: Color = colors[2]
	var extra := []
	for h: Array in s.get("holes", []):
		for k in (17 if fine else 5):
			extra.append((float(h[0]) - float(h[1]) * cos(PI * k / (16.0 if fine else 4.0)) * 0.9999) / half)
		for end: float in [-1.0, 1.0]:
			extra.append((float(h[0]) + float(h[1]) * end * 1.0001) / half + 0.0045 * end)
	if s.has("open_top") and fine:
		for k in 40:
			extra.append((float(s.seat[0]) + lerpf(-1.25, 1.12, k / 39.0)) / half)
		extra = extra.filter(func(u): return absf(u) < 0.95)
	var stations := _stations(24 if fine else 8, extra)
	# Molded plastic of two colors runs together somewhere along the hull; glass fiber has a white bottom.
	var blend: bool = s.stuff == "plastic" and low != high
	var hue := func(_i: int, _k: int, p: Vector3) -> Color:
		if blend:
			var f := smoothstep(-0.35, 0.35, p.z / half + 0.22 * sin(p.x * 9.0 + p.z * 5.0) + 0.10 * sin(p.z * 17.0))
			return ink(low.lerp(high, f), stuff)
		return ink(low, stuff)
	grid(_shell(stations, 6 if fine else 3), hue)
	var columns := (9 if s.has("open_top") else 5) if fine else 2
	var top := func(i: int, k: int, p: Vector3) -> Color:
		return hue.call(i, k, p) if blend else ink(high, stuff)
	for side: float in [-1.0, 1.0]:
		var rows := []
		for u: float in stations:
			var row := PackedVector3Array()
			var b := beam(u)
			var from := minf(_hole_at(u * half), b * 0.94)
			for k in columns + 1:
				var x := lerpf(from, b, float(k) / columns)
				row.append(Vector3(side * x, deck(u, x), u * half))
			rows.append(row)
		grid(_reversed(rows) if side > 0.0 else rows, top)
		# The seam between hull and deck.
		if fine:
			tube(_edge(-0.99, 0.99, side, 30, 0.0, 0.001), 0.007, ink(trim if s.stuff in ["gloss", "strips"] else low.darkened(0.15), PLAIN), 5)
	var black := ink(BoatCatalog.BLACK, PLAIN)
	for h: Array in s.get("holes", []):
		_cockpit(h, stations, ink(trim, WOOD) if s.stuff in ["strips", "skin"] else black, low)
	if not fine:
		return
	var up_front := (float(s.holes[-1][0]) - float(s.holes[-1][1])) if s.has("holes") else float(s.seat[0]) - 1.2
	var behind := (float(s.holes[0][0]) + float(s.holes[0][1])) if s.has("holes") else float(s.seat[0]) + 0.45
	for l: Array in s.get("hatches", []):
		var u := float(l[0]) / half
		lid(Vector3(0, deck(u, 0.0) - 0.006, l[0]), l[2], l[1], 0.022, black if s.stuff == "gloss" else ink(high.darkened(0.25), stuff),
			Vector3(0, 0.1, -(deck(u + 0.02, 0.0) - deck(u - 0.02, 0.0)) * 0.1 / (0.04 * half)).normalized())
	_cords(int(s.get("cords", 0)), up_front, behind)
	# Handles at the ends.
	for end: float in [-1.0, 1.0]:
		var u := (1.0 - 0.16 / half) * end
		var at := Vector3(0, deck(u, 0.0), u * half)
		tube([at + Vector3(0, -0.01, -0.05), at + Vector3(0, 0.035, -0.04), at + Vector3(0, 0.035, 0.04), at + Vector3(0, -0.01, 0.05)], 0.0055, ink(BoatCatalog.BLACK, CLOTH), 5)
		tube([at + Vector3(-0.045, 0.036, 0), at + Vector3(0.045, 0.036, 0)], 0.011, black)
	if s.has("rudder"):
		var tail := Vector3(0, sheer(1.0) + 0.012, half - 0.02)
		box(tail + Vector3(0, 0.015, 0.03), Vector3(0.035, 0.05, 0.09), black)
		box(tail + Vector3(0, 0.055, -0.17), Vector3(0.006, 0.09, 0.38), ink(BoatCatalog.ALLOY, METAL))
	if s.has("open_top"):
		_seat_on_top(black)
	if s.has("angler"):
		_angler(black)


## The hole one sits in: a rim, the inside of the hull, seat and foot rests.
func _cockpit(h: Array, stations: Array, rim: Color, hull_color: Color) -> void:
	var z0 := float(h[0])
	var reach := float(h[1])
	var pts := []
	var low := []
	var count := 32 if fine else 10
	for k in count:
		var a := TAU * k / count
		var z := z0 - reach * cos(a) * 0.9999
		var x := _hole_at(z) * signf(sin(a))
		var y := deck(z / half, x)
		low.append(Vector3(x, y - 0.012, z))
		pts.append(Vector3(x, y + 0.026, z))
	var wall := []
	for ring: Array in [low, pts]:
		var row := PackedVector3Array(ring)
		row.append(ring[0])
		wall.append(row)
	grid(wall, rim)
	tube(pts, 0.011, rim, 6, true)
	var dark := ink(hull_color.lerp(Color(0.12, 0.12, 0.12), 0.65), RIBS if s.stuff == "skin" else PLAIN)
	var in_there := stations.filter(func(u): return u * half > z0 - reach - 0.55 and u * half < z0 + reach + 0.12)
	grid(_reversed(_lining(in_there, 5 if fine else 2, 0.012)), dark)
	if not fine:
		return
	# Nothing to see beyond the feet and behind the back.
	for e: int in [0, -1]:
		var u: float = in_there[e]
		var row := PackedVector3Array()
		var over := PackedVector3Array()
		for k in range(-5, 6):
			var p := skin(u, absf(k) / 5.0)
			row.append(Vector3(p.x * signf(k), maxf(p.y, 0.01), p.z))
			over.append(Vector3(p.x * signf(k), maxf(deck(u, p.x) - 0.004, p.y), p.z))
		grid([row, over], dark)
	var seat_z := z0 + reach * 0.42
	var y := float(s.draft) + DRY + 0.012
	var pan := []
	for k in 6:
		var f := k / 5.0
		var row := PackedVector3Array()
		for q in range(-4, 5):
			var x := q / 4.0
			row.append(Vector3(x * 0.185, y + 0.055 * x * x * x * x + 0.035 * pow(absf(f - 0.5) * 2.0, 2.0) * (1.0 if f < 0.5 else 0.3), seat_z + lerpf(-0.20, 0.17, f)))
		pan.append(row)
	grid(_reversed(pan), ink(Color(0.11, 0.11, 0.12), CLOTH))
	var back := []
	for k in 5:
		var f := k / 4.0
		var row := PackedVector3Array()
		for q in range(-4, 5):
			var x := q / 4.0
			var tall := 0.27 if reach > 0.45 else 0.15
			row.append(Vector3(x * lerpf(0.17, 0.145, f), y + 0.03 + tall * f - 0.03 * x * x * f, seat_z + 0.17 + 0.06 * f - 0.05 * x * x))
		back.append(row)
	grid(back, ink(Color(0.13, 0.13, 0.145), CLOTH))
	for side: float in [-1.0, 1.0]:
		var z := seat_z - 0.88
		var w := inside(z / half, y + 0.10)
		box(Vector3(side * (w - 0.05), y + 0.075, z), Vector3(0.09, 0.09, 0.02), ink(BoatCatalog.BLACK, PLAIN), Basis(Vector3.RIGHT, -0.25))


## Lines and stretchy cords on the deck. 1: a cross behind, 2: in front as well, 3: also lines all around.
func _cords(how_many: int, front: float, back: float) -> void:
	var cord := ink(Color(0.05, 0.05, 0.05), CLOTH)
	var on := func(x: float, z: float) -> Vector3:
		var w := beam(z / half)
		return Vector3(x * w, deck(z / half, x * w) + 0.007, z)
	var fields := []
	if how_many >= 1:
		fields.append([back + 0.12, back + 0.52])
	if how_many >= 2:
		fields.append([front - 0.50, front - 0.12])
	for f: Array in fields:
		if absf(f[0]) > half * 0.8 or absf(f[1]) > half * 0.8:
			continue
		for side: float in [-1.0, 1.0]:
			for k in 2:
				var a: float = lerpf(f[0], f[1], k * 0.5)
				var b: float = lerpf(f[0], f[1], k * 0.5 + 0.5)
				var pts := []
				for q in 7:
					var g := q / 6.0
					pts.append(on.call(side * lerpf(-0.72, 0.72, g), lerpf(a, b, g)))
				tube(pts, 0.0035, cord, 4)
		for z: float in [f[0], f[1]]:
			for side: float in [-1.0, 1.0]:
				_dot(on.call(side * 0.72, z), Vector3.UP, ink(BoatCatalog.BLACK, PLAIN))
	if how_many >= 3:
		for side: float in [-1.0, 1.0]:
			for f: Array in [[-half * 0.86, front - 0.05], [back + 0.05, half * 0.86]]:
				var pts := []
				for q in 13:
					pts.append(on.call(side * 0.84, lerpf(f[0], f[1], q / 12.0)))
				tube(pts, 0.0035, cord, 4)


## A cushion with a back, held by straps.
func _seat_on_top(black: Color) -> void:
	if s.has("angler"):
		return
	var z: float = s.seat[0]
	var y := deck(z / half, 0.0)
	var small := minf(half / 1.5, 1.0)
	box(Vector3(0, y + 0.018, z), Vector3(0.36, 0.030, 0.32) * Vector3(small, 1, small), ink(Color(0.12, 0.12, 0.13), CLOTH))
	var tilt := Basis(Vector3.RIGHT, 0.16)
	box(Vector3(0, y + 0.19 * small, z + 0.20 * small), Vector3(0.34, 0.33, 0.03) * small, ink(Color(0.14, 0.14, 0.15), CLOTH), tilt)
	for side: float in [-1.0, 1.0]:
		var w := beam((z - 0.35) / half) * 0.86
		tube([Vector3(side * 0.16 * small, y + 0.27 * small, z + 0.20 * small), Vector3(side * w, deck((z - 0.35) / half, w) + 0.01, z - 0.35)], 0.006, black, 4)


## All that somebody takes along for a day of fishing.
func _angler(black: Color) -> void:
	var z: float = s.seat[0]
	var y: float = float(s.seat[1]) - 0.03
	var alloy := ink(BoatCatalog.ALLOY.darkened(0.25), METAL)
	var web := ink(Color(0.15, 0.16, 0.15), CANE)
	# The chair: a frame with netting.
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.23, y - 0.13, z - 0.20), Vector3(side * 0.23, y, z - 0.22), Vector3(side * 0.23, y - 0.01, z + 0.17), Vector3(side * 0.22, y + 0.40, z + 0.27)], 0.011, alloy)
		tube([Vector3(side * 0.23, y - 0.13, z + 0.16), Vector3(side * 0.23, y - 0.01, z + 0.16)], 0.011, alloy)
	tube([Vector3(-0.22, y + 0.40, z + 0.27), Vector3(0.22, y + 0.40, z + 0.27)], 0.011, alloy)
	tube([Vector3(-0.23, y, z - 0.22), Vector3(0.23, y, z - 0.22)], 0.011, alloy)
	box(Vector3(0, y, z - 0.02), Vector3(0.44, 0.012, 0.38), web)
	box(Vector3(0, y + 0.21, z + 0.225), Vector3(0.42, 0.36, 0.012), web, Basis(Vector3.RIGHT, 0.24))
	# A milk crate behind it, with two rods.
	var at := z + 0.74
	var floor_y := deck(at / half, 0.0)
	var crate := ink(Color(0.10, 0.10, 0.11), PLAIN)
	for side: float in [-1.0, 1.0]:
		for bar in 4:
			box(Vector3(side * 0.155, floor_y + 0.03 + bar * 0.066, at), Vector3(0.012, 0.030, 0.31), crate)
			box(Vector3(0, floor_y + 0.03 + bar * 0.066, at + side * 0.155), Vector3(0.31, 0.030, 0.012), crate)
		for e: float in [-1.0, 1.0]:
			box(Vector3(side * 0.150, floor_y + 0.13, at + e * 0.150), Vector3(0.022, 0.25, 0.022), crate)
	for side: float in [-1.0, 1.0]:
		var foot := Vector3(side * 0.11, floor_y + 0.04, at + 0.12)
		var way := Vector3(side * 0.16, 1.0, 0.34).normalized()
		tube([foot, foot + way * 0.34], 0.013, ink(Color(0.45, 0.33, 0.20), CLOTH))
		tube([foot + way * 0.34, foot + way * 1.0, foot + way * 1.75 + Vector3(0, -0.02, 0.06)], [0.006, 0.004, 0.002], ink([Color(0.10, 0.10, 0.12), Color(0.35, 0.06, 0.05)][0 if side < 0 else 1], GLOSS), 5)
		tube([foot + way * 0.36 + Vector3(-0.02, 0, 0.045), foot + way * 0.36 + Vector3(0.03, 0, 0.045)], 0.026, ink(BoatCatalog.ALLOY, METAL), 8)
	# Rails and a holder in front.
	for side: float in [-1.0, 1.0]:
		tube(_edge((z - 0.75) / half, (z - 0.15) / half, side, 6, 0.018, -0.045), 0.009, black, 5)
	var hold := Vector3(beam((z - 0.75) / half) - 0.07, 0, z - 0.72)
	hold.y = deck(hold.z / half, hold.x)
	tube([hold, hold + Vector3(0, 0.10, 0)], 0.014, black)
	tube([hold + Vector3(0, 0.10, 0.05), hold + Vector3(0.02, 0.19, -0.11)], 0.026, black, 8)


# ------------------------------------------------------------------ the inflatable

func _inflatable(colors: Array) -> void:
	var r: float = s.tubes
	var skin_ := ink(colors[0], RUBBER)
	var second := ink(colors[1], RUBBER)
	var many := 22 if fine else 8
	var around := 12 if fine else 6
	var middle := func(u: float) -> Vector3:
		var w := maxf(float(s.wide) * 0.5 * pow(maxf(1.0 - pow(absf(u), float(s.full)), 0.0), float(s.blunt)) - r, 0.0)
		return Vector3(w, r + (float(s.bow) - float(s.deep)) * pow(absf(u), 3.0), u * (half - 0.05))
	for side: float in [-1.0, 1.0]:
		var pts := []
		var fat := []
		for k in many + 1:
			var u := lerpf(-1.0, 1.0, float(k) / many)
			var p: Vector3 = middle.call(u)
			pts.append(Vector3(p.x * side, p.y, p.z))
			fat.append(r * (1.0 - 0.45 * pow(absf(u), 8.0)))
		tube(pts, fat, skin_, around)
		# A stripe, and the rope one holds on to.
		if fine:
			var rope := []
			for k in 25:
				var u := lerpf(-0.8, 0.8, k / 24.0)
				var p: Vector3 = middle.call(u)
				rope.append(Vector3((p.x + r * 1.01) * side, p.y + 0.045 - 0.045 * absf(sin(k * PI / 4.0)), p.z))
			tube(rope, 0.006, ink(BoatCatalog.WHITE, CLOTH), 4)
	var bed := []
	for k in many + 1:
		var u := lerpf(-0.97, 0.97, float(k) / many)
		var p: Vector3 = middle.call(u)
		var y := maxf(p.y - r * 0.35, float(s.draft) + DRY)
		var row := PackedVector3Array()
		for q in 13:
			var x := lerpf(-1.0, 1.0, q / 12.0)
			row.append(Vector3(x * p.x, y + 0.012 * absf(sin(q * PI / 2.0)), p.z))
		bed.append(row)
	grid(_reversed(bed), second)
	# Its bottom, in case it lies upside down.
	grid(bed.map(func(row): return PackedVector3Array(Array(row).map(func(p): return Vector3(p.x, p.y - r * 0.75, p.z)))), second)
	var z: float = s.seat[0]
	for e: Array in [[z, 0.20], [z - 1.25, 0.12]]:
		_pillow(Vector3(0, float(s.draft) + 0.09, e[0]), Vector3(0.30, 0.075, e[1]), second)
	_pillow(Vector3(0, float(s.seat[1]) + 0.16, z + 0.27), Vector3(0.27, 0.19, 0.07), second)
	if fine:
		for side: float in [-1.0, 1.0]:
			var p: Vector3 = middle.call(0.55)
			lid(Vector3(p.x * side, p.y + r * 0.97, p.z), 0.028, 0.028, 0.012, ink(BoatCatalog.BLACK, PLAIN))


func _pillow(at: Vector3, size: Vector3, paint: Color) -> void:
	var rows := []
	for k in 7:
		var a := lerpf(-PI * 0.5, PI * 0.5, k / 6.0)
		var row := PackedVector3Array()
		for q in 13:
			var b := TAU * q / 12.0
			row.append(at + Vector3(signf(sin(b)) * pow(absf(sin(b)), 0.5) * pow(cos(a), 0.4) * size.x, sin(a) * size.y, signf(cos(b)) * pow(absf(cos(b)), 0.5) * pow(cos(a), 0.4) * size.z))
		rows.append(row)
	grid(rows, paint)


# ------------------------------------------------------------------ paddles

const SHORT := 1.42                  ## the canoe paddle, from the grip to the tip
const LONG := 2.20                   ## the kayak paddle

## Lies along Z: a canoe paddle from its grip at 0 to the tip of the blade, a kayak paddle around its middle.
static func paddle(kind: String, color: Color) -> ArrayMesh:
	var m := BoatMaker.new()
	if kind == "single":
		var wood := ink(BoatCatalog.ASH, WOOD)
		m.tube([Vector3(0, 0, 0.01), Vector3(0, 0, SHORT - BLADE + 0.1)], 0.0145, wood, 8)
		m.tube([Vector3(-0.052, 0, 0.0), Vector3(-0.02, 0, -0.004), Vector3(0.02, 0, -0.004), Vector3(0.052, 0, 0.0)], [0.012, 0.018, 0.018, 0.012], wood, 7)
		m._blade(SHORT - BLADE, SHORT, 0.098, wood if color == BoatCatalog.ASH else ink(color, PLAIN), 0.35)
	elif kind == "stick":
		# One long, narrow piece of wood, as in Greenland.
		var wood := ink(Color(0.60, 0.40, 0.22), WOOD)
		m.tube([Vector3(0, 0, -0.34), Vector3(0, 0, 0.34)], 0.017, wood, 8)
		m._blade(0.30, LONG * 0.5, 0.043, wood, 0.12)
		m._blade(-0.30, -LONG * 0.5, 0.043, wood, 0.12)
	else:
		var shaft := ink(Color(0.08, 0.08, 0.085), GLOSS)
		var end := LONG * 0.5
		m.tube([Vector3(0, 0, -end + 0.36), Vector3(0, 0, end - 0.36)], 0.0145, shaft, 8)
		for side: float in [-1.0, 1.0]:
			m._blade(side * (end - 0.47), side * end, 0.088, ink(color, PLAIN), 0.45)
			m.tube([Vector3(0, 0, side * 0.60), Vector3(0, 0, side * 0.615)], 0.032, ink(BoatCatalog.BLACK, RUBBER), 8)
	return m.mesh()


## A flat blade in the plane of X and Z. `quick`: how soon it gets wide.
func _blade(from: float, to: float, wide: float, paint: Color, quick: float) -> void:
	for face: float in [-1.0, 1.0]:
		var rows := []
		for k in 11:
			var f := k / 10.0
			var w := maxf(wide * smoothstep(-0.12, quick, f) * pow(maxf(1.0 - pow(f, 7.0), 0.0), 0.5), 0.012 if f < 0.5 else 0.0)
			var row := PackedVector3Array()
			for q in 5:
				var x := lerpf(-1.0, 1.0, q / 4.0)
				row.append(Vector3(x * w, face * (0.003 + (0.011 * (1.0 - f)) * (1.0 - x * x)), lerpf(from, to, f)))
			rows.append(row)
		grid(rows if (face > 0.0) == (to > from) else _reversed(rows), paint)
