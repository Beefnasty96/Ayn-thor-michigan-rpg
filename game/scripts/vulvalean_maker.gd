class_name VulvaleanMaker
extends ClownMaker
## Builds the designs of FurnitureVulvalean: hoists with cars on them, toolboxes, tire machines and all else a
## mechanic has. `shop` (in a piece's look) says whose it is: 0 Vulvalean, 1 The Family Steal Mechanic.

const NAVY_V := Color(0.07, 0.16, 0.34, K.ENAMEL / 255.0)
const ORANGE_V := Color(0.93, 0.45, 0.10, K.ENAMEL / 255.0)
const TEAL_V := Color(0.055, 0.38, 0.40, K.ENAMEL / 255.0)
const MUSTARD_V := Color(0.90, 0.67, 0.17, K.ENAMEL / 255.0)
const IVORY_V := Color(0.95, 0.91, 0.80, K.ENAMEL / 255.0)
const RUBBER := Color(0.105, 0.105, 0.11, K.PLASTIC / 255.0)
const TREAD_ := Color(0.5, 0.5, 0.5, K.AM_TIRE / 255.0)
const IRON := Color(0.42, 0.43, 0.45, K.STEEL / 255.0)
const DARK_IRON := Color(0.20, 0.205, 0.21, K.STEEL / 255.0)
const RUST := Color(0.50, 0.33, 0.24, K.RUSTY / 255.0)
const DARK_GLASS := Color(0.13, 0.17, 0.19, K.ENAMEL / 255.0)
const KRAFT := Color(0.76, 0.62, 0.42, K.CARDBOARD / 255.0)
const CHROME_ := Color(0.80, 0.82, 0.84, K.ENAMEL / 255.0)
const CINDER := Color(0.60, 0.60, 0.58, K.TERRAZZO / 255.0)
const CAR_PAINTS := [Color(0.80, 0.81, 0.82), Color(0.90, 0.90, 0.89), Color(0.10, 0.10, 0.11), Color(0.36, 0.38, 0.41), Color(0.56, 0.08, 0.08), Color(0.11, 0.21, 0.42),
	Color(0.30, 0.44, 0.60), Color(0.62, 0.56, 0.45), Color(0.13, 0.29, 0.20), Color(0.72, 0.30, 0.10), Color(0.40, 0.10, 0.16), Color(0.86, 0.72, 0.20), Color(0.22, 0.48, 0.50)]
const BOX_PAINTS := [Color(0.66, 0.06, 0.06), Color(0.66, 0.06, 0.06), Color(0.09, 0.09, 0.10), Color(0.09, 0.09, 0.10), Color(0.08, 0.20, 0.50), Color(0.88, 0.40, 0.06), Color(0.12, 0.42, 0.20),
	Color(0.88, 0.72, 0.10), Color(0.46, 0.47, 0.50), Color(0.85, 0.85, 0.84), Color(0.36, 0.12, 0.44), Color(0.10, 0.44, 0.52)]

## Shapes of cars. body: from the tail to the nose [z, half width, sill, belt line, middle of the top]; cabin: where
## its glass begins and its roof ends, tail to nose [z, z, z, z]; roof; wheels at z; radius of a wheel.
const CARS := {
	"sedan": {"body": [[-2.36, 0.72, 0.36, 0.64, 0.68], [-2.29, 0.84, 0.27, 0.82, 0.92], [-1.75, 0.89, 0.22, 0.90, 0.99], [-1.2, 0.90, 0.20, 0.92, 0.99], [0.0, 0.91, 0.20, 0.91, 0.94],
		[0.85, 0.90, 0.20, 0.89, 0.98], [1.5, 0.89, 0.21, 0.83, 0.93], [2.12, 0.85, 0.24, 0.73, 0.80], [2.33, 0.72, 0.34, 0.58, 0.61]],
		"cabin": [-1.78, -1.02, 0.12, 0.98], "roof": 1.43, "wheels": [-1.38, 1.40], "r": 0.325},
	"hatch": {"body": [[-1.98, 0.74, 0.36, 0.72, 0.76], [-1.93, 0.83, 0.28, 0.90, 0.96], [-1.3, 0.86, 0.22, 0.95, 0.98], [0.0, 0.87, 0.20, 0.92, 0.95], [0.85, 0.86, 0.20, 0.90, 1.00],
		[1.4, 0.85, 0.22, 0.84, 0.95], [1.85, 0.80, 0.25, 0.74, 0.82], [2.02, 0.68, 0.34, 0.60, 0.63]],
		"cabin": [-1.94, -1.62, 0.12, 1.00], "roof": 1.49, "wheels": [-1.24, 1.24], "r": 0.31},
	"suv": {"body": [[-2.33, 0.80, 0.42, 0.88, 0.92], [-2.28, 0.90, 0.34, 1.04, 1.08], [-1.5, 0.94, 0.30, 1.07, 1.09], [0.0, 0.95, 0.29, 1.05, 1.07], [0.85, 0.94, 0.29, 1.03, 1.14],
		[1.6, 0.93, 0.30, 0.99, 1.10], [2.15, 0.89, 0.34, 0.90, 0.99], [2.33, 0.78, 0.44, 0.74, 0.78]],
		"cabin": [-2.27, -2.02, 0.15, 0.94], "roof": 1.79, "wheels": [-1.40, 1.42], "r": 0.375},
	"van": {"body": [[-2.46, 0.82, 0.38, 0.92, 0.96], [-2.42, 0.93, 0.30, 1.04, 1.08], [-1.5, 0.97, 0.26, 1.06, 1.08], [0.4, 0.97, 0.25, 1.04, 1.06], [1.25, 0.96, 0.25, 1.00, 1.09],
		[1.8, 0.93, 0.27, 0.90, 1.00], [2.25, 0.88, 0.30, 0.80, 0.88], [2.44, 0.74, 0.40, 0.66, 0.69]],
		"cabin": [-2.41, -2.24, 0.45, 1.42], "roof": 1.80, "wheels": [-1.52, 1.52], "r": 0.34},
	"pickup": {"body": [[-0.62, 0.95, 0.36, 1.08, 1.10], [0.0, 0.96, 0.35, 1.07, 1.09], [1.0, 0.95, 0.35, 1.06, 1.17], [1.7, 0.94, 0.36, 1.03, 1.15], [2.35, 0.91, 0.40, 0.96, 1.06], [2.56, 0.80, 0.48, 0.80, 0.84]],
		"cabin": [-0.60, -0.48, 0.24, 1.02], "roof": 1.84, "wheels": [-1.62, 1.68], "r": 0.395, "bed": -2.62},
}

var shop := 0


func make(design: Dictionary, size: Vector3, look: Dictionary, where: Transform3D, seed_: int) -> void:
	shop = look.get("shop", 0)
	super(design, size, look, where, seed_)


## The shop's colors: "main", "second", "light".
func _c(key: String) -> Color:
	match key:
		"main": return NAVY_V if shop == 0 else TEAL_V
		"second": return ORANGE_V if shop == 0 else MUSTARD_V
	return Color(0.93, 0.93, 0.92, K.ENAMEL / 255.0) if shop == 0 else IVORY_V


func _some(list: Array) -> Variant:
	return list[rng.randi() % list.size()]


## One of four small prints on a sheet: 0, 1 above, 2, 3 below.
func quarter(x0: float, x1: float, y0: float, y1: float, z: float, skin: int, n: int) -> void:
	patch(x0, x1, y0, y1, z, print_of(skin), n % 2 * 0.5 + 0.002, n % 2 * 0.5 + 0.498, 0.502 - n / 2 * 0.5, 0.998 - n / 2 * 0.5)


## One of four lines, four times as wide as high: no customers in the bay, office, restroom, please wait.
func line(x0: float, x1: float, y0: float, y1: float, z: float, row: int) -> void:
	patch(x0, x1, y0, y1, z, print_of(K.VV_BITS), 0.503, 0.997, 0.5 - (row + 1) * 0.125, 0.5 - row * 0.125)


## A dial with its hand in the red.
func _gauge(x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z)), func():
		var r := (x1 - x0) * 0.5
		turned(0.0, 0.0, [Vector2(r, 0.0), Vector2(r, 0.02), Vector2(r * 0.86, 0.022)], 14, BLACK)
		turned(0.0, 0.0, [Vector2(r * 0.86, 0.016), Vector2(0.0, 0.017)], 14, WHITE)
		rod(Vector3(-r * 0.15, 0.019, 0.0), Vector3(r * 0.66, 0.019, -r * 0.2), r * 0.05, RED, 4))


## A license plate, its middle at the origin.
func _plate() -> void:
	var v := 0.752 if (rng.randf() < 0.85) == (shop == 0) else 0.502
	patch(-0.155, 0.155, -0.08, 0.08, 0.0, print_of(K.VV_BITS), 0.503, 0.997, v, v + 0.246)


func brand_sign(x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	var m := (x0 + x1) * 0.5
	print_front(x0, m, y0, y1, z, print_of(K.VV_NAME_A if shop == 0 else K.FS_NAME_A))
	print_front(m, x1, y0, y1, z, print_of(K.VV_NAME_B if shop == 0 else K.FS_NAME_B))


func emblem(x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	print_front(x0, x1, y0, y1, z, print_of(K.VV_DROP if shop == 0 else K.FS_FAMILY))


# ------------------------------------------------------------------ cars

## A smooth skin over rows of points, all rows as long as each other.
func loft(rows: Array, col: Color, out: Vector3) -> void:
	var n: int = rows.size()
	var m: int = rows[0].size()
	var first := _b.v.size()
	var normals := []
	for i in n:
		for k in m:
			var along: Vector3 = rows[mini(i + 1, n - 1)][k] - rows[maxi(i - 1, 0)][k]
			var over: Vector3 = rows[i][mini(k + 1, m - 1)] - rows[i][maxi(k - 1, 0)]
			var nrm := along.cross(over).normalized()
			if nrm.dot((rows[i][k] as Vector3) - out) < 0.0:
				nrm = -nrm
			normals.append(nrm)
			_vert(rows[i][k], nrm, col, Vector2((rows[i][k] as Vector3).z, k * 0.2))
	for i in n - 1:
		for k in m - 1:
			var a := i * m + k
			var p: Vector3 = rows[i][k]
			var turn := ((rows[i + 1][k] as Vector3) - p).cross((rows[i + 1][k + 1] as Vector3) - p).dot(normals[a] + normals[a + m + 1]) > 0.0
			var f := first + a
			_b.idx.append_array([f, f + m + 1, f + m, f, f + 1, f + m + 1] if turn else [f, f + m, f + m + 1, f, f + m + 1, f + 1])


static func _section(s: Array) -> Array:
	var w: float = s[1]
	var lo: float = s[2]
	var belt: float = s[3]
	var top: float = s[4]
	var half := [Vector2(w * 0.92, lo), Vector2(w, lerpf(lo, belt, 0.45)), Vector2(w * 0.975, belt - 0.03), Vector2(w * 0.86, lerpf(belt, top, 0.55)), Vector2(w * 0.45, top)]
	var out := []
	for p: Vector2 in half:
		out.append(Vector3(p.x, p.y, s[0]))
	for q in range(4, -1, -1):
		out.append(Vector3(-half[q].x, half[q].y, s[0]))
	return out


## Half the width of a car at z.
static func _girth(body: Array, z: float) -> float:
	for q in body.size() - 1:
		if z <= float(body[q + 1][0]):
			return lerpf(body[q][1], body[q + 1][1], clampf((z - float(body[q][0])) / (float(body[q + 1][0]) - float(body[q][0])), 0.0, 1.0))
	return body.back()[1]


## A point on the right side of a car (on the left: s = -1), k of the way from its sill to its belt line.
static func _skin(body: Array, z: float, k: float, s: float, out := 0.004) -> Vector3:
	for q in body.size() - 1:
		if z <= float(body[q + 1][0]) or q == body.size() - 2:
			var f := clampf((z - float(body[q][0])) / (float(body[q + 1][0]) - float(body[q][0])), 0.0, 1.0)
			var a := _section(body[q])
			var b := _section(body[q + 1])
			var i := 0 if k < 0.45 else 1
			var g := k / 0.45 if i == 0 else (k - 0.45) / 0.55
			var p: Vector3 = (a[i] as Vector3).lerp(a[i + 1], g).lerp((b[i] as Vector3).lerp(b[i + 1], g), f)
			return Vector3(s * (p.x + out), p.y, z)
	return Vector3.ZERO


## A piece of a car's side in another color, from z0 to z1.
func _car_panel(body: Array, z0: float, z1: float, k0: float, k1: float, s: float, c: Color) -> void:
	var cuts := [k0, 0.45, k1] if k0 < 0.45 and k1 > 0.45 else [k0, k1]
	var n := maxi(1, ceili((z1 - z0) / 0.5))
	for i in n:
		var a := lerpf(z0, z1, float(i) / n)
		var b := lerpf(z0, z1, float(i + 1) / n)
		for j in cuts.size() - 1:
			quad(_skin(body, a, cuts[j], s), _skin(body, b, cuts[j], s), _skin(body, b, cuts[j + 1], s), _skin(body, a, cuts[j + 1], s), Vector3(s, 0.05, 0).normalized(), c,
				Vector2(a, cuts[j]), Vector2(b, cuts[j]), Vector2(b, cuts[j + 1]), Vector2(a, cuts[j + 1]))


## A wheel that stands across x, its middle at p. rim: false for a bare tire.
func wheel(p: Vector3, r: float, wide := 0.21, rim := true, out := 1.0) -> void:
	inside(Transform3D(Basis(Vector3.BACK, -PI * 0.5 * out), p), func():
		var h := wide * 0.5
		turned(0.0, 0.0, [Vector2(r, -h * 0.72), Vector2(r, h * 0.72)], 16, TREAD_)
		turned(0.0, 0.0, [Vector2(r * 0.60, -h), Vector2(r * 0.92, -h), Vector2(r, -h * 0.72)], 16, RUBBER)
		turned(0.0, 0.0, [Vector2(r, h * 0.72), Vector2(r * 0.92, h), Vector2(r * 0.60, h)], 16, RUBBER)
		if rim:
			turned(0.0, 0.0, [Vector2(0.0, -h * 0.5), Vector2(r * 0.62, -h * 0.5)], 12, DARK_IRON)
			inside(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, h * 0.96, 0)), func():
				quarter(-r * 0.63, r * 0.63, -r * 0.63, r * 0.63, 0.0, K.VV_BITS, 0))
		else:
			turned(0.0, 0.0, [Vector2(r * 0.60, h), Vector2(r * 0.60, -h)], 12, RUBBER))


## A tire lying flat, its lower side at y.
func flat_tire(x: float, y: float, z: float, r: float, wide := 0.21, rim := false) -> void:
	turned(x, z, [Vector2(r * 0.60, y), Vector2(r * 0.92, y), Vector2(r, y + wide * 0.14)], 14, RUBBER)
	turned(x, z, [Vector2(r, y + wide * 0.14), Vector2(r, y + wide * 0.86)], 14, TREAD_)
	turned(x, z, [Vector2(r, y + wide * 0.86), Vector2(r * 0.92, y + wide), Vector2(r * 0.60, y + wide)], 14, RUBBER)
	if rim:
		inside(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(x, y + wide * 0.97, z)), func():
			quarter(-r * 0.63, r * 0.63, -r * 0.63, r * 0.63, 0.0, K.VV_BITS, 0))
	else:
		turned(x, z, [Vector2(r * 0.60, y + wide), Vector2(r * 0.60, y + 0.01), Vector2(0.0, y + 0.01)], 12, Color(0.05, 0.05, 0.052, K.PLASTIC / 255.0))


## A car, its nose towards z, its middle over the origin and its tires on y = 0.
## o: "hood": open, "off": wheels that are gone (bits, from the left front one), "bent": how badly it hit
## something, "primer": panels in grey, "paper": windows taped off, "old": rust.
func car(kind: String, paint: Color, o := {}) -> void:
	var m: Dictionary = CARS[kind]
	var c := Color(paint, K.ENAMEL / 255.0) if not o.has("old") else Color(paint.lerp(Color(0.45, 0.42, 0.40), 0.4), K.PAINT / 255.0)
	var bent: float = o.get("bent", 0.0)
	var body: Array = (m.body as Array).duplicate(true)
	if bent > 0.0:
		for s: Array in body:
			if s[0] > 1.1:
				var k: float = (float(s[0]) - 1.1) * bent
				s[0] = float(s[0]) - k * 0.42
				s[1] = float(s[1]) * (1.0 - k * 0.10)
				s[4] = float(s[4]) + 0.16 * bent * absf(sin(float(s[0]) * 9.0))
	var rows := body.map(_section)
	if bent > 0.0:
		for i in rows.size():
			if body[i][0] > 0.9:
				for k in rows[i].size():
					rows[i][k] += Vector3(rng.randf_range(-0.09, 0.09), rng.randf_range(-0.07, 0.07), rng.randf_range(-0.10, 0.03)) * bent
	loft(rows, c, Vector3(0, 0.55, 0))
	# The ends and the bottom.
	for e: Array in [[rows[0], -1.0], [rows[-1], 1.0]]:
		var r: Array = e[0]
		for k in 4:
			quad(r[k], r[9 - k], r[8 - k], r[k + 1], Vector3(0, 0, e[1]), c, Vector2.ZERO, Vector2(1, 0), Vector2(1, 0.2), Vector2(0, 0.2))
	var tail: float = m.get("bed", body[0][0])
	var nose: float = body[-1][0]
	var sill: float = body[body.size() / 2][2]
	flat(-0.80, 0.80, tail + 0.12, nose - 0.10, sill + 0.01, DARK_IRON, false)
	if m.has("bed"):
		_truck_bed(m, c, sill)
	_underneath(m, tail, nose, sill)
	_cabin(m, body, c, o)
	_trim(m, body, c, o, tail, nose, sill)
	# Wheels.
	var r: float = m.r
	for k in 4:
		var s := 1.0 if k % 2 == 0 else -1.0
		var z: float = m.wheels[1 - k / 2]
		var g := 0.95 if m.has("bed") and k > 1 else _girth(body, z)
		if bent > 0.0 and k == 0:
			z -= 0.16 * bent
		# The arch: a dark round over the body.
		inside(Transform3D(Basis(Vector3.UP, PI * 0.5 * s), Vector3(s * (g + 0.006 + (0.05 * bent if z > 0.0 else 0.0)), r, z)), func():
			var pts := []
			for q in 15:
				var a := lerpf(-0.10, PI + 0.10, q / 14.0)
				pts.append(Vector3(cos(a), sin(a), 0) * (r + 0.05))
			for q in 14:
				quad(Vector3(0, -0.04, 0), pts[q], pts[q + 1], Vector3(0, -0.04, 0), Vector3.BACK, BLACK, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2.ZERO))
		if int(o.get("off", 0)) & (1 << k):
			inside(Transform3D(Basis(Vector3.BACK, -PI * 0.5 * s), Vector3(s * (g - 0.02), r, z)), func():
				turned(0.0, 0.0, [Vector2(0.150, -0.04), Vector2(0.150, 0.02), Vector2(0.07, 0.022), Vector2(0.06, 0.06), Vector2(0.0, 0.06)], 14, IRON))
		else:
			wheel(Vector3(s * (g - 0.075), r, z), r, 0.21, true, s)


func _cabin(m: Dictionary, body: Array, c: Color, o: Dictionary) -> void:
	var z: Array = m.cabin
	var roof: float = m.roof
	var g := DARK_GLASS if not o.has("paper") else KRAFT
	var low := func(at_: float) -> Vector2:                    # half width and height where the glass begins
		for q in body.size() - 1:
			if at_ <= float(body[q + 1][0]) or q == body.size() - 2:
				var f := clampf((at_ - float(body[q][0])) / (float(body[q + 1][0]) - float(body[q][0])), 0.0, 1.0)
				return Vector2(lerpf(body[q][1], body[q + 1][1], f) * 0.86, lerpf(lerpf(body[q][3], body[q][4], 0.5), lerpf(body[q + 1][3], body[q + 1][4], 0.5), f))
		return Vector2.ZERO
	var wide: float = (body[body.size() / 2][1] as float) * 0.70
	var b0: Vector2 = low.call(z[0])
	var b1: Vector2 = low.call(z[1])
	var b2: Vector2 = low.call(z[2])
	var b3: Vector2 = low.call(z[3])
	var y := roof - 0.05
	# Windshield and rear window.
	quad(Vector3(-b3.x * 0.94, b3.y, z[3]), Vector3(b3.x * 0.94, b3.y, z[3]), Vector3(wide * 0.94, y, z[2]), Vector3(-wide * 0.94, y, z[2]), Vector3(0, 0.6, 0.8).normalized(), g, Vector2.ZERO, Vector2(1.4, 0), Vector2(1.4, 0.8), Vector2(0, 0.8))
	quad(Vector3(-b0.x * 0.94, b0.y, z[0]), Vector3(b0.x * 0.94, b0.y, z[0]), Vector3(wide * 0.94, y, z[1]), Vector3(-wide * 0.94, y, z[1]), Vector3(0, 0.6, -0.8).normalized(), g, Vector2.ZERO, Vector2(1.4, 0), Vector2(1.4, 0.8), Vector2(0, 0.8))
	for s: float in [-1.0, 1.0]:
		var n := Vector3(s, 0.35, 0).normalized()
		var p := [Vector3(s * b0.x, b0.y, z[0]), Vector3(s * b1.x, b1.y, z[1]), Vector3(s * b2.x, b2.y, z[2]), Vector3(s * b3.x, b3.y, z[3])]
		var t1 := Vector3(s * wide, y, z[1])
		var t2 := Vector3(s * wide, y, z[2])
		quad(p[1], p[2], t2, t1, n, g, Vector2.ZERO, Vector2(1.2, 0), Vector2(1.2, 0.5), Vector2(0, 0.5))
		quad(p[2], p[3], t2, t2, n, g, Vector2.ZERO, Vector2(0.8, 0), Vector2(0, 0.5), Vector2(0, 0.5))
		quad(p[0], p[1], t1, t1, n, g if m.cabin[1] - m.cabin[0] > 0.5 else c, Vector2.ZERO, Vector2(0.6, 0), Vector2(0.6, 0.5), Vector2(0.6, 0.5))
		# Pillars.
		var off := Vector3(s * 0.006, 0.006, 0)
		rod(p[3] + off, t2 + off, 0.028, c, 5)
		rod(p[0] + off, t1 + off, 0.034, c, 5)
		var mid := lerpf(z[1], z[2], 0.46 if not m.has("bed") else 0.9)
		var bm: Vector2 = low.call(mid)
		rod(Vector3(s * bm.x, bm.y, mid) + off, Vector3(s * wide, y, mid) + off, 0.030, BLACK, 5)
		if float(z[2]) - float(z[1]) > 1.7:
			var back := lerpf(z[1], z[2], 0.10)
			bm = low.call(back)
			rod(Vector3(s * bm.x, bm.y, back) + off, Vector3(s * wide, y, back) + off, 0.045, c, 5)
	# The roof, a little round.
	var rows := []
	for e: Array in [[z[1] - 0.05, -0.022], [z[1] + 0.10, 0.03], [(z[1] + z[2]) * 0.5, 0.05], [z[2] - 0.10, 0.03], [z[2] + 0.05, -0.022]]:
		rows.append([Vector3(wide + 0.015, y - 0.01, e[0]), Vector3(wide * 0.90, y + float(e[1]) * 0.8 + 0.012, e[0]), Vector3(0, y + float(e[1]) + 0.018, e[0]), Vector3(-wide * 0.90, y + float(e[1]) * 0.8 + 0.012, e[0]), Vector3(-wide - 0.015, y - 0.01, e[0])])
	loft(rows, c, Vector3(0, 0.5, 0))
	if o.has("paper"):
		detail(true)
		for s: float in [-1.0, 1.0]:
			rod(Vector3(s * 0.4, b3.y, float(z[3])), Vector3(s * 0.3, y, float(z[2])), 0.012, Color(0.30, 0.50, 0.75, K.PAINT / 255.0), 4)
		detail(false)


func _truck_bed(m: Dictionary, c: Color, sill: float) -> void:
	var z0: float = m.bed
	var z1 := -0.66
	for s: float in [-1.0, 1.0]:
		var a := s * 0.95 if s < 0.0 else 0.80
		box(minf(a, s * 0.80), maxf(a, s * 0.95) if s > 0.0 else -0.80, sill + 0.10, 1.07, z0 + 0.03, z1, c)
		soft(minf(s * 0.77, s * 0.965), maxf(s * 0.77, s * 0.965), 1.06, 1.095, z0 + 0.02, z1, 0.015, BLACK)
	box(-0.95, 0.95, sill + 0.14, 1.08, z0, z0 + 0.06, c)
	box(-0.80, 0.80, 0.62, 1.07, z1 - 0.05, z1, c)
	flat(-0.80, 0.80, z0 + 0.05, z1, 0.64, Color(0.16, 0.16, 0.17, K.RIBBED / 255.0))
	soft(-0.92, 0.92, sill + 0.02, sill + 0.17, z0 - 0.10, z0 + 0.02, 0.03, CHROME_)


## What you see when it's up: exhaust, oil pan, axles, tank. Something always drips.
func _underneath(m: Dictionary, tail: float, nose: float, sill: float) -> void:
	var y := sill - 0.03
	var z0: float = m.wheels[0]
	var z1: float = m.wheels[1]
	detail(true)
	soft(-0.26, 0.22, y - 0.07, y + 0.06, z1 - 0.32, z1 + 0.26, 0.03, IRON)
	soft(-0.13, 0.13, y - 0.05, y + 0.05, z1 - 1.05, z1 - 0.32, 0.04, DARK_IRON)
	bar([Vector3(0.26, y - 0.01, z1 - 0.2), Vector3(0.30, y - 0.04, z1 - 0.9), Vector3(0.34, y - 0.04, z0 + 0.4)], 0.028, RUST, 6)
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.36, y - 0.05, z0 - 0.62)), func():
		turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(0.11, 0.01), Vector2(0.11, 0.55), Vector2(0.0, 0.56)], 10, RUST, 1.25, 0.8))
	rod(Vector3(0.50, y - 0.03, z0 - 0.6), Vector3(0.52, y - 0.02, tail - 0.02), 0.024, CHROME_, 6)
	soft(-0.62, 0.10, y - 0.06, y + 0.05, z0 + 0.22, z0 + 0.78, 0.04, Color(0.14, 0.14, 0.15, K.PLASTIC / 255.0))
	rod(Vector3(0, y - 0.01, z1 - 1.0), Vector3(0, y, z0), 0.03, IRON, 6)
	detail(false)
	for z: float in [z0, z1]:
		rod(Vector3(-0.72, m.r, z), Vector3(0.72, m.r, z), 0.035, DARK_IRON, 6)
	turned(0.0, z0, [Vector2(0.0, m.r - 0.14), Vector2(0.10, m.r - 0.09), Vector2(0.10, m.r + 0.06), Vector2(0.0, m.r + 0.08)], 8, IRON)


func _trim(m: Dictionary, body: Array, c: Color, o: Dictionary, tail: float, nose: float, sill: float) -> void:
	var tip: Array = body[-1]
	var bent: float = o.get("bent", 0.0)
	var w: float = body[-2][1]
	var y0: float = tip[2]
	var y1: float = tip[3]
	var zf: float = body[-2][0]
	# Bumper, grille, lights.
	if bent < 0.6:
		soft(-w * 0.94, w * 0.94, y0 - 0.08, y0 + 0.12, zf - 0.10, nose + 0.06, 0.05, Color(c.darkened(0.25), K.PLASTIC / 255.0) if not m.has("bed") else CHROME_)
	else:
		inside(Transform3D(Basis(Vector3.BACK, 0.16), Vector3(0.1, y0 - 0.14, nose - 0.02)), func(): soft(-w * 0.9, w * 0.9, -0.08, 0.10, -0.06, 0.08, 0.05, Color(c.darkened(0.25), K.PLASTIC / 255.0)))
	box(-w * 0.50, w * 0.50, y0 + 0.13, y1 + 0.03, nose - 0.03, nose + 0.012, Color(0.12, 0.12, 0.13, K.RIBBED / 255.0))
	for s: float in [-1.0, 1.0]:
		var out: bool = bent > 0.5 and s > 0.0
		soft(minf(s * w * 0.54, s * w * 0.93), maxf(s * w * 0.54, s * w * 0.93), y1 - 0.11, y1 + 0.06, zf - 0.06, nose - 0.02, 0.04, Color(0.88, 0.90, 0.91, K.ENAMEL / 255.0) if not out else BLACK)
		detail(true)
		box(minf(s * w * 0.80, s * w * 0.93), maxf(s * w * 0.80, s * w * 0.93), y1 - 0.09, y1 + 0.03, nose - 0.025, nose - 0.015, Color(0.95, 0.55, 0.12, K.ENAMEL / 255.0))
		detail(false)
	# The tail.
	var bw: float = 0.94 if m.has("bed") else float(body[1][1])
	var by: float = 0.90 if m.has("bed") else lerpf(body[0][2], body[0][3], 0.8)
	for s: float in [-1.0, 1.0]:
		var a := s * bw * 0.70
		var b := s * bw * 0.985
		soft(minf(a, b), maxf(a, b), by - 0.13, by + 0.10, tail - 0.015, tail + 0.16, 0.03, Color(0.70, 0.05, 0.05, K.ENAMEL / 255.0))
	if not m.has("bed"):
		soft(-bw * 0.94, bw * 0.94, float(body[0][2]) - 0.09, float(body[0][2]) + 0.12, tail - 0.06, tail + 0.16, 0.05, Color(c.darkened(0.25), K.PLASTIC / 255.0))
	inside(Transform3D(Basis(Vector3.UP, PI), Vector3(0, by - (0.10 if m.has("bed") else 0.02), tail - (0.012 if not m.has("bed") else 0.006))), func():
		_plate())
	# Doors: gaps, handles, mirrors, a dark sill.
	var cab: Array = m.cabin
	var from: float = maxf(cab[1], m.wheels[0] + 0.42) if not m.has("bed") else -0.50
	var to: float = float(cab[3]) - 0.10
	var mid := lerpf(from, to, 0.46)
	for s: float in [-1.0, 1.0]:
		if o.has("primer"):
			var grey := Color(0.52, 0.53, 0.54, K.PAINT / 255.0)
			if int(o.primer) & (1 if s > 0.0 else 2):
				_car_panel(m.body, mid, to, 0.06, 0.97, s, grey)
			if int(o.primer) & (4 if s > 0.0 else 8) and not m.has("bed"):
				_car_panel(m.body, from, mid, 0.06, 0.97, s, grey)
		detail(true)
		for z: float in ([from, mid, to] if not m.has("bed") else [from, to]):
			for e: Array in [[0.06, 0.45], [0.45, 0.97]]:
				rod(_skin(m.body, z, e[0], s, 0.0), _skin(m.body, z, e[1], s, 0.0), 0.006, BLACK, 4)
		if from < to:
			for z: Array in [[from, mid], [mid, to]]:
				rod(_skin(m.body, z[0], 0.06, s, 0.0), _skin(m.body, z[1], 0.06, s, 0.0), 0.006, BLACK, 4)
		for z: float in ([from + 0.16, mid + 0.16] if not m.has("bed") else [from + 0.16]):
			var p := _skin(m.body, z, 0.80, s)
			soft(minf(p.x, p.x + s * 0.024), maxf(p.x, p.x + s * 0.024), p.y - 0.015, p.y + 0.015, z - 0.07, z + 0.07, 0.01, c.darkened(0.1))
		detail(false)
		var h: float = m.body[2][3]
		var g1 := _girth(m.body, to)
		soft(minf(s * (g1 - 0.05), s * (g1 + 0.13)), maxf(s * (g1 - 0.05), s * (g1 + 0.13)), h + 0.02, h + 0.16, to - 0.12, to - 0.02, 0.03, c if rng.randf() < 0.6 else BLACK)
	if o.has("hood"):
		var za: float = float(cab[3]) + 0.04
		var zb: float = zf - 0.04
		var ya := 0.0
		var yb := 0.0
		for q in body.size() - 1:
			if za >= float(body[q][0]):
				ya = lerpf(body[q][4], body[q + 1][4], clampf((za - float(body[q][0])) / (float(body[q + 1][0]) - float(body[q][0])), 0, 1)) + 0.012
			if zb >= float(body[q][0]):
				yb = lerpf(body[q][4], body[q + 1][4], clampf((zb - float(body[q][0])) / (float(body[q + 1][0]) - float(body[q][0])), 0, 1)) + 0.012
		var hw := w * 0.80
		var keep := shift
		shift = Vector2.ZERO
		quad(Vector3(-hw, yb, zb), Vector3(hw, yb, zb), Vector3(hw, ya, za), Vector3(-hw, ya, za), Vector3.UP, print_of(K.VV_ENGINE), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
		shift = keep
		inside(Transform3D(Basis(Vector3.RIGHT, -1.05), Vector3(0, ya + 0.02, za)), func():
			soft(-hw, hw, 0.0, 0.035, 0.0, zb - za, 0.015, c)
			box(-hw * 0.8, hw * 0.8, -0.012, 0.0, 0.08, (zb - za) * 0.9, Color(0.20, 0.20, 0.21, K.CLOTH / 255.0)))
		rod(Vector3(hw * 0.86, yb, zb - 0.12), Vector3(hw * 0.86, ya + 0.62, za + 0.36), 0.008, IRON, 4)


func _paint() -> Color:
	return _some(CAR_PAINTS)


## A car for this shop: what it is and what state it is in.
func _any_car(o := {}) -> void:
	var kind: String = _l.get("car", _some(["sedan", "sedan", "suv", "suv", "pickup", "hatch", "van"]))
	if rng.randf() < 0.18:
		o["old"] = true
	if rng.randf() < 0.22 and not o.has("bent"):
		o["primer"] = 1 << (rng.randi() % 4)
	car(kind, _paint(), o)


static func car_size(kind: String) -> Vector3:
	var m: Dictionary = CARS[kind]
	return Vector3(2.1, m.roof, float(m.body[-1][0]) - float(m.get("bed", m.body[0][0])) + 0.12)


## Turn the space round so that a car stands in the middle of the piece: nose in (its tail towards you) or not.
func _parked(y: float, nose_in: bool, o := {}) -> void:
	inside(Transform3D(Basis(Vector3.UP, PI if nose_in else 0.0), Vector3(_w * 0.5, y, _dp * 0.5)), func(): _any_car(o))


# ------------------------------------------------------------------ hoists

## How high the hoist is (0.0: on the floor), and whether there is a car on it.
func _raised() -> Array:
	var most: float = _l.get("up", 1.80)
	var up := most if _l.has("up") or rng.randf() < 0.80 or most < 1.0 else most * rng.randf_range(0.30, 0.45)
	return [up, not _l.get("empty", rng.randf() < 0.12)]


func _on_hoist() -> Dictionary:
	var o := {}
	if rng.randf() < 0.45:
		o["off"] = _some([1, 2, 3, 4, 8, 12, 15])
	return o


## The box of a raised car, to bump your head on. When it is too low to walk under, all of it.
func _car_bump(up: float) -> void:
	bump(_w * 0.5 - 0.92, _w * 0.5 + 0.92, up + 0.20 if up > 1.6 else 0.0, up + 1.40, _dp * 0.5 - 2.2, _dp * 0.5 + 2.2)


## Two columns with arms that take a car under its sills.
func _vv_twopost() -> void:
	_w -= 0.20                       # (for the motor on the right column)
	var state := _raised()
	var up: float = state[0]
	var c: Color = _l.get("hoist", _some([_c("main"), _c("second"), RED, Color(0.12, 0.30, 0.62, K.ENAMEL / 255.0), Color(0.46, 0.48, 0.50, K.STEEL / 255.0), Color(0.88, 0.70, 0.10, K.ENAMEL / 255.0)]))
	var z := _dp * 0.5
	var arm := maxf(up + 0.10, 0.10)
	for s: float in [-1.0, 1.0]:
		var x := _w * 0.5 + s * (_w * 0.5 - 0.17)
		box(x - 0.24, x + 0.24, 0.0, 0.025, z - 0.26, z + 0.26, DARK_IRON)
		# A column: a channel, open towards the car.
		var back := x + s * 0.13
		box(minf(back, back + s * 0.02), maxf(back, back + s * 0.02), 0.02, _h, z - 0.16, z + 0.16, c, ALL, true)
		for e: float in [-1.0, 1.0]:
			box(minf(x - s * 0.13, back), maxf(x - s * 0.13, back), 0.02, _h, z + e * 0.15 - 0.015, z + e * 0.15 + 0.015, c, ALL, true)
		# The carriage and its two arms.
		box(minf(x - s * 0.15, x + s * 0.08), maxf(x - s * 0.15, x + s * 0.08), arm - 0.08, arm + 0.75, z - 0.12, z + 0.12, DARK_IRON)
		for e: float in [-1.0, 1.0]:
			var tip := Vector3(_w * 0.5 + s * 0.70, arm, z + e * (1.05 if state[1] else 0.95))
			var root := Vector3(x - s * 0.17, arm, z + e * 0.10)
			var d := (tip - root).normalized()
			var n := Vector3(-d.z, 0, d.x) * 0.055
			for k in 2:
				var y0 := arm - 0.045
				var nn := n * (1.0 if k == 0 else -1.0)
				quad(root + nn + Vector3.DOWN * 0.045, tip + nn + Vector3.DOWN * 0.045, tip + nn + Vector3.UP * 0.045, root + nn + Vector3.UP * 0.045, nn.normalized(), c, Vector2(0, y0), Vector2(1, y0), Vector2(1, y0 + 0.09), Vector2(0, y0 + 0.09))
			for v: float in [1.0, -1.0]:
				quad(root + n + Vector3.UP * 0.045 * v, tip + n + Vector3.UP * 0.045 * v, tip - n + Vector3.UP * 0.045 * v, root - n + Vector3.UP * 0.045 * v, Vector3.UP * v, c, Vector2(0, 0), Vector2(1, 0), Vector2(1, 0.1), Vector2(0, 0.1))
			turned(tip.x, tip.z, [Vector2(0.06, arm - 0.06), Vector2(0.06, arm + 0.05), Vector2(0.075, arm + 0.06), Vector2(0.075, arm + 0.09), Vector2(0.0, arm + 0.09)], 9, RUBBER)
		bump(x - 0.16, x + 0.16, 0.0, minf(_h, 3.0), z - 0.17, z + 0.17)
		detail(true)
		rod(Vector3(x, arm + 0.7, z), Vector3(x, _h - 0.06, z), 0.022, CHROME_, 6)
		for k in 4:                      # warning stripes near the floor
			box(minf(back + s * 0.02, back + s * 0.022), maxf(back + s * 0.02, back + s * 0.022), 0.10 + k * 0.16, 0.18 + k * 0.16, z - 0.16, z + 0.16, Color(0.95, 0.80, 0.10, K.PAINT / 255.0))
		detail(false)
	if _h > 3.3:
		box(0.04, _w - 0.04, _h - 0.10, _h, z - 0.11, z + 0.11, c)
	else:
		box(0.20, _w - 0.20, 0.0, 0.035, z - 0.16, z + 0.16, Color(0.40, 0.41, 0.42, K.TREAD / 255.0))
	# Motor, tank and buttons on the right one.
	var px := _w - 0.02
	soft(px, px + 0.0 + 0.20, 1.10, 1.45, z - 0.11, z + 0.11, 0.02, DARK_IRON)
	inside(Transform3D(Basis.IDENTITY, Vector3(px + 0.10, 0.0, z)), func(): turned(0.0, 0.0, [Vector2(0.0, 1.45), Vector2(0.085, 1.46), Vector2(0.085, 1.74), Vector2(0.0, 1.76)], 10, BLACK))
	detail(true)
	rod(Vector3(px + 0.12, 1.30, z + 0.11), Vector3(px + 0.12, 1.30, z + 0.24), 0.012, CHROME_, 5)
	_ball(Vector3(px + 0.12, 1.30, z + 0.25), 0.026, RED)
	for k in 2:
		quarter(px - 0.30, px - 0.05, 1.30 + k * 0.28, 1.55 + k * 0.28, z + 0.167, K.VV_POSTERS, (0 if shop == 0 else 2) + k)
	detail(false)
	if state[1]:
		_parked(up - 0.02, rng.randf() < 0.75, _on_hoist() if up > 1.0 else {"hood": true} if rng.randf() < 0.5 else {})
		_car_bump(up)
		if up > 1.6:
			_under_work()
	for k in 1 + rng.randi() % 3:
		var x := _w * 0.5 + rng.randf_range(-0.7, 0.7)
		var zz := z + rng.randf_range(-1.6, 1.6)
		var r := rng.randf_range(0.08, 0.32)
		shade(x - r, x + r, zz - r * 0.8, zz + r * 0.8, 0.55, 0.18)


## What stands under a raised car while they work on it.
func _under_work() -> void:
	var z := _dp * 0.5 + rng.randf_range(0.6, 1.2)
	match rng.randi() % 4:
		0, 1:
			_drain(_w * 0.5 + rng.randf_range(-0.2, 0.2), z, 1.35 + rng.randf() * 0.25)
		2:
			turned(_w * 0.5, z, [Vector2(0.19, 0.0), Vector2(0.24, 0.10), Vector2(0.23, 0.10), Vector2(0.20, 0.06), Vector2(0.0, 0.06)], 14, Color(0.10, 0.10, 0.12, K.PLASTIC / 255.0))


func _drain(x: float, z: float, h: float) -> void:
	for k in 3:
		var a := TAU * k / 3.0
		rod(Vector3(x, 0.10, z), Vector3(x + cos(a) * 0.24, 0.05, z + sin(a) * 0.24), 0.018, DARK_IRON, 5)
		_ball(Vector3(x + cos(a) * 0.24, 0.035, z + sin(a) * 0.24), 0.034, BLACK)
	turned(x, z, [Vector2(0.17, 0.10), Vector2(0.18, 0.14), Vector2(0.18, 0.62), Vector2(0.10, 0.70), Vector2(0.035, 0.72), Vector2(0.03, h - 0.12)], 12, _c("second"))
	turned(x, z, [Vector2(0.04, h - 0.12), Vector2(0.24, h), Vector2(0.225, h), Vector2(0.03, h - 0.09)], 14, DARK_IRON)


## Runways on four columns: you drive onto it.
func _vv_fourpost() -> void:
	_w -= 0.18
	var state := _raised()
	var up: float = maxf(state[0], 0.02) if not _d.get("low", false) else 0.55
	var c: Color = _some([_c("main"), _c("second"), Color(0.12, 0.30, 0.62, K.ENAMEL / 255.0), RED])
	var deck := up + 0.14
	for q in 4:
		var x := 0.10 if q % 2 == 0 else _w - 0.10
		var z := 0.35 if q < 2 else _dp - 0.35
		box(x - 0.10, x + 0.10, 0.0, _h, z - 0.10, z + 0.10, c, SIDES | TOP, true)
		box(x - 0.17, x + 0.17, 0.0, 0.02, z - 0.17, z + 0.17, DARK_IRON)
		bump(x - 0.11, x + 0.11, 0.0, _h, z - 0.11, z + 0.11)
	for z: float in [0.35, _dp - 0.35]:
		box(0.20, _w - 0.20, up - 0.02, up + 0.12, z - 0.08, z + 0.08, c)
	for s: float in [-1.0, 1.0]:
		var x := _w * 0.5 + s * 0.78
		box(x - 0.25, x + 0.25, up + 0.02, deck, 0.12, _dp - 0.12, Color(0.44, 0.45, 0.47, K.TREAD / 255.0))
		box(x - 0.255, x + 0.255, up + 0.02, deck - 0.02, 0.11, _dp - 0.11, c, LEFT | RIGHT)
		if up < 1.0:
			# Ramps to drive up.
			quad(Vector3(x - 0.22, 0.01, _dp + 0.0), Vector3(x + 0.22, 0.01, _dp + 0.0), Vector3(x + 0.22, deck, _dp - 0.12), Vector3(x - 0.22, deck, _dp - 0.12), Vector3(0, 0.6, 0.8), IRON, Vector2.ZERO, Vector2(0.5, 0), Vector2(0.5, 0.5), Vector2(0, 0.5))
		if _d.get("low", false):
			turned(x, _dp * 0.5 - 1.42, [Vector2(0.20, deck), Vector2(0.20, deck + 0.012), Vector2(0.0, deck + 0.013)], 14, CHROME_)
	soft(_w - 0.02, _w + 0.18, 1.05, 1.50, _dp - 0.48, _dp - 0.22, 0.02, DARK_IRON)
	if state[1]:
		inside(Transform3D(Basis(Vector3.UP, PI), Vector3(_w * 0.5, deck, _dp * 0.5)), func(): _any_car({"hood": true} if _d.get("low", false) and rng.randf() < 0.5 else {}))
	bump(_w * 0.5 - 1.05, _w * 0.5 + 1.05, up if up > 1.6 else 0.0, deck + (1.4 if state[1] else 0.0), 0.12, _dp - 0.12)
	if up > 1.6:
		_under_work()


## A table on crossed legs, sunk into the floor when it's down.
func _vv_scissor() -> void:
	var state := _raised()
	var up := minf(state[0], 0.85)
	var c: Color = _some([_c("main"), RED, _c("second")])
	box(_w * 0.5 - 0.95, _w * 0.5 + 0.95, 0.0, 0.03, _dp * 0.5 - 1.05, _dp * 0.5 + 1.05, Color(0.34, 0.35, 0.37, K.TREAD / 255.0))
	for s: float in [-1.0, 1.0]:
		var x := _w * 0.5 + s * 0.62
		box(x - 0.24, x + 0.24, up - 0.08, up + 0.02, _dp * 0.5 - 0.95, _dp * 0.5 + 0.95, c)
		for e: float in [-1.0, 1.0]:
			rod(Vector3(x + e * 0.05, 0.05, _dp * 0.5 - e * 0.85), Vector3(x + e * 0.05, up - 0.08, _dp * 0.5 + e * 0.85), 0.045, DARK_IRON, 6)
		for e: float in [-0.75, 0.75]:
			soft(x - 0.10, x + 0.10, up + 0.02, up + 0.12, _dp * 0.5 + e - 0.10, _dp * 0.5 + e + 0.10, 0.015, RUBBER)
	rod(Vector3(_w * 0.5, 0.10, _dp * 0.5 - 0.5), Vector3(_w * 0.5, up - 0.06, _dp * 0.5 + 0.3), 0.05, CHROME_, 8)
	soft(_w - 0.34, _w - 0.04, 0.0, 1.05, _dp * 0.5 - 1.6, _dp * 0.5 - 1.25, 0.02, c)
	detail(true)
	for k in 3:
		_ball(Vector3(_w - 0.27 + k * 0.08, 1.06, _dp * 0.5 - 1.42), 0.022, [RED, Color(0.2, 0.6, 0.25, K.PLASTIC / 255.0), YELLOW][k])
	detail(false)
	if state[1]:
		_parked(up - 0.08, rng.randf() < 0.7, _on_hoist() if rng.randf() < 0.7 else {"hood": true})
		bump(_w * 0.5 - 0.95, _w * 0.5 + 0.95, 0.0, up + 1.4, _dp * 0.5 - 2.25, _dp * 0.5 + 2.25)
	else:
		bump(_w * 0.5 - 0.95, _w * 0.5 + 0.95, 0.0, up, _dp * 0.5 - 1.05, _dp * 0.5 + 1.05)
	bump(_w - 0.34, _w - 0.04, 0.0, 1.05, _dp * 0.5 - 1.6, _dp * 0.5 - 1.25)


## The old kind: two shining pistons out of the floor.
func _vv_inground() -> void:
	var state := _raised()
	var up: float = maxf(state[0], 0.05)
	for e: float in [-0.95, 0.95]:
		var z := _dp * 0.5 + e
		turned(_w * 0.5, z, [Vector2(0.34, 0.012), Vector2(0.0, 0.013)], 16, DARK_IRON)
		turned(_w * 0.5, z, [Vector2(0.135, 0.0), Vector2(0.135, up + 0.04)], 16, CHROME_)
		box(_w * 0.5 - 0.62, _w * 0.5 + 0.62, up + 0.02, up + 0.12, z - 0.11, z + 0.11, _c("second"))
		for s: float in [-1.0, 1.0]:
			box(_w * 0.5 + s * 0.60 - 0.08, _w * 0.5 + s * 0.60 + 0.08, up + 0.10, up + 0.19, z - 0.16, z + 0.16, RUBBER)
		bump(_w * 0.5 - 0.15, _w * 0.5 + 0.15, 0.0, up, z - 0.15, z + 0.15)
	if state[1]:
		_parked(up - 0.01, rng.randf() < 0.7, _on_hoist())
		_car_bump(up)


# ------------------------------------------------------------------ cars on the floor

func _car_trunk() -> void:
	_container("trunk", 1.0, AABB(Vector3(_w * 0.5 - 0.9, 0.3, _dp - 1.3), Vector3(1.8, 0.95, 1.3)))


func _vv_car() -> void:
	var o := {}
	if rng.randf() < 0.6:
		o["hood"] = true
	_parked(0.0, true, o)
	_car_trunk()


## With a corner in the air and the wheel off.
func _vv_jacked() -> void:
	inside(Transform3D(Basis(Vector3.UP, PI), Vector3(_w * 0.5, 0.16, _dp * 0.5)), func(): _any_car({"off": _some([1, 2, 3, 12, 15])}))
	for q in 4:
		_jackstand(_w * 0.5 + (0.72 if q % 2 == 0 else -0.72), _dp * 0.5 + (0.75 if q < 2 else -0.80), 0.36)
	_car_trunk()


## Somebody has been here before you.
func _vv_blocks() -> void:
	inside(Transform3D(Basis(Vector3.UP, PI), Vector3(_w * 0.5, 0.10, _dp * 0.5)), func(): _any_car({"off": 15, "old": true}))
	for q in 4:
		var x := _w * 0.5 + (0.62 if q % 2 == 0 else -0.62)
		var z := _dp * 0.5 + (1.05 if q < 2 else -1.05)
		box(x - 0.20, x + 0.20, 0.0, 0.19, z - 0.10, z + 0.10, CINDER)
		box(x - 0.10, x + 0.10, 0.19, 0.33, z - 0.20, z + 0.20, CINDER)
	_car_trunk()


func _vv_wreck() -> void:
	_parked(0.0, true, {"bent": rng.randf_range(0.6, 1.0), "primer": rng.randi() % 16, "off": _some([0, 1, 1, 2])})
	_car_trunk()


## Ready for the paint: windows and tires papered over.
func _vv_masked() -> void:
	_parked(0.0, true, {"paper": true, "primer": 15})


## A platform with a tower that pulls cars straight by a chain.
func _vv_frame() -> void:
	var c := _c("second")
	for s: float in [-1.0, 1.0]:
		var x := _w * 0.5 + s * 0.80
		box(x - 0.24, x + 0.24, 0.32, 0.46, 0.05, _dp - 0.65, Color(0.44, 0.45, 0.47, K.TREAD / 255.0))
		quad(Vector3(x - 0.24, 0.0, _dp), Vector3(x + 0.24, 0.0, _dp), Vector3(x + 0.24, 0.46, _dp - 0.65), Vector3(x - 0.24, 0.46, _dp - 0.65), Vector3(0, 0.8, 0.6), IRON, Vector2.ZERO, Vector2(0.5, 0), Vector2(0.5, 0.8), Vector2(0, 0.8))
		for z: float in [0.4, _dp - 0.9]:
			box(x - 0.08, x + 0.08, 0.0, 0.32, z - 0.10, z + 0.10, DARK_IRON, SIDES)
	for z: float in [0.4, _dp - 0.9]:
		box(_w * 0.5 - 1.05, _w * 0.5 + 1.05, 0.16, 0.30, z - 0.07, z + 0.07, c)
	inside(Transform3D(Basis(Vector3.UP, PI), Vector3(_w * 0.5, 0.46, _dp * 0.5 - 0.1)), func(): _any_car({"bent": rng.randf_range(0.7, 1.0), "primer": rng.randi() % 16}))
	# The tower in a corner, its chain hooked to what was a fender.
	box(0.02, 0.22, 0.0, 2.05, 0.08, 0.28, c, SIDES | TOP, true)
	box(0.0, 0.60, 0.0, 0.14, 0.05, 0.31, c)
	turned(0.12, 0.18, [Vector2(0.055, 2.05), Vector2(0.055, 2.35), Vector2(0.0, 2.36)], 8, CHROME_)
	var a := Vector3(0.22, 1.30, 0.24)
	var b := Vector3(_w * 0.5 - 0.6, 1.02, 0.80)
	for k in 12:
		var p := a.lerp(b, (k + 0.5) / 12.0) + Vector3.DOWN * 0.06 * sin(PI * (k + 0.5) / 12.0)
		box(p.x - 0.03, p.x + 0.03, p.y - 0.012, p.y + 0.012, p.z - 0.012, p.z + 0.012, CHROME_)
	bump(0.0, 0.3, 0.0, 2.2, 0.0, 0.35)
	bump(_w * 0.5 - 1.05, _w * 0.5 + 1.05, 0.0, 1.9, 0.05, _dp - 0.1)


# ------------------------------------------------------------------ toolboxes

## A roll cab with one, two or three banks of drawers ("banks"), with a top chest ("chest"), a hutch ("hutch") or a
## locker at its side ("locker").
func _vv_toolbox() -> void:
	var c: Color = Color(_some(BOX_PAINTS), (K.ENAMEL if rng.randf() < 0.75 else K.HAMMERED) / 255.0)
	if _d.has("worn"):
		c = Color(_some(BOX_PAINTS).lerp(Color(0.5, 0.4, 0.35), 0.35), K.CHIPPED / 255.0)
	var trim: Color = _some([CHROME_, CHROME_, BLACK, Color(0.60, 0.62, 0.65, K.BRUSHED / 255.0)])
	var z1 := _dp - 0.045
	var y0 := 0.15
	var h1: float = float(_d.get("base", _h))
	var x1 := _w - float(_d.get("locker", 0.0))
	for q in 4:
		_caster(0.07 if q % 2 == 0 else _w - 0.07, 0.08 if q < 2 else z1 - 0.08)
	var parts: Array = _opt("parts", [])
	if not parts.is_empty():
		_container(parts[0], _opt("share", 0.6), AABB(Vector3.ZERO, Vector3(x1, h1, _dp)))
	_drawers(0.0, x1, y0, h1 - 0.03, z1, c, trim, int(_d.get("banks", 1)))
	if _d.has("locker"):
		var top := _h if _d.has("hutch") else h1
		_container(parts[parts.size() - 1], 0.25, AABB(Vector3(x1, 0, 0), Vector3(_w - x1, top, _dp)))
		soft(x1 + 0.004, _w, y0, top, 0.0, z1 - 0.006, 0.012, c)
		soft(x1 + 0.03, _w - 0.03, y0 + 0.04, top - 0.04, z1 - 0.01, z1 + 0.006, 0.008, c.lightened(0.04))
		detail(true)
		box(x1 + 0.05, x1 + 0.075, y0 + 0.5, y0 + 0.75, z1 + 0.006, z1 + 0.03, trim)
		quarter(x1 + 0.11, _w - 0.07, top - 0.36, top - 0.36 + (_w - x1 - 0.18), z1 + 0.008, K.VV_POSTERS, rng.randi() % 4)
		detail(false)
	# The top: a mat, or wood.
	soft(-0.005, x1 + (0.005 if x1 == _w else 0.0), h1 - 0.03, h1, 0.0, z1 + 0.012, 0.008, _some([BLACK, Color(0.70, 0.53, 0.34, K.BUTCHER / 255.0), Color(0.62, 0.63, 0.65, K.BRUSHED / 255.0)]))
	if _d.has("chest"):
		var w0 := 0.02
		_container(parts[1], 1.0 - float(_opt("share", 0.6)), AABB(Vector3(0, h1, 0), Vector3(_w, _h - h1, _dp)))
		_drawers(w0, _w - w0, h1 + 0.005, _h - 0.12, z1 - 0.05, c, trim, int(_d.get("banks", 1)))
		# Its lid stands open now and then.
		if rng.randf() < 0.4:
			box(w0, _w - w0, _h - 0.12, _h - 0.07, 0.0, z1 - 0.05, c, SIDES)
			flat(w0, _w - w0, 0.0, z1 - 0.05, _h - 0.10, BLACK)
			inside(Transform3D(Basis(Vector3.RIGHT, 1.45), Vector3(0, _h - 0.07, 0.03)), func(): soft(w0, _w - w0, -0.03, 0.0, -(z1 - 0.06), 0.0, 0.01, c))
			_loose_tools(0.08, _w - 0.08, _h - 0.095, 0.08, z1 - 0.12, 3)
		else:
			soft(w0, _w - w0, _h - 0.12, _h, 0.0, z1 - 0.045, 0.03, c)
	elif _d.has("hutch"):
		var over := h1 + 0.52
		front(0.02, x1 - 0.02, h1, over, 0.03, Color(0.30, 0.31, 0.33, K.PERFORATED / 255.0))
		for x: float in [0.0, x1 - 0.03]:
			box(x, x + 0.03, h1, _h, 0.0, z1 * 0.62, c)
		_container(parts[1], 0.25, AABB(Vector3(0, over, 0), Vector3(x1, _h - over, z1 * 0.66)))
		soft(0.0, x1, over, _h, 0.0, z1 * 0.62, 0.012, c)
		var n := maxi(1, roundi(x1 / 0.75))
		for q in n:
			soft(lerpf(0, x1, float(q) / n) + 0.015, lerpf(0, x1, float(q + 1) / n) - 0.015, over + 0.02, _h - 0.02, z1 * 0.62 - 0.01, z1 * 0.62 + 0.012, 0.008, c.lightened(0.05))
			detail(true)
			box(lerpf(0, x1, (q + 0.5) / n) - 0.12, lerpf(0, x1, (q + 0.5) / n) + 0.12, over + 0.03, over + 0.05, z1 * 0.62 + 0.012, z1 * 0.62 + 0.03, trim)
			detail(false)
		var side_ := 0.44
		var a := 0.08
		while a + side_ < x1 - 0.05:
			patch(a, a + side_, h1 + 0.04, h1 + 0.48, 0.036, print_of(K.VV_WRENCHES), 0.0, 1.0, 0.0, 1.0)
			a += side_ + 0.04
		_loose_tools(0.1, x1 - 0.1, h1, 0.12, z1 - 0.08, 4)
	else:
		_loose_tools(0.08, x1 - 0.08, h1, 0.08, z1 - 0.10, rng.randi_range(1, 4))
	# A handle to push it by, and somebody's name.
	detail(true)
	bar([Vector3(-0.002, h1 - 0.16, 0.10), Vector3(-0.055, h1 - 0.16, 0.10), Vector3(-0.055, h1 - 0.16, z1 - 0.10), Vector3(-0.002, h1 - 0.16, z1 - 0.10)], 0.013, trim, 6)
	if _w > 0.9:
		var e := rng.randf_range(0.10, 0.16)
		quarter(x1 * 0.5 - e * 0.5, x1 * 0.5 + e * 0.5, y0 + 0.05, y0 + 0.05 + e, z1 + 0.016, K.VV_POSTERS, rng.randi() % 4)
	detail(false)


func _caster(x: float, z: float) -> void:
	inside(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x + 0.022, 0.058, z)), func(): turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(0.058, 0.0), Vector2(0.058, 0.044), Vector2(0.0, 0.044)], 10, RUBBER))
	box(x - 0.035, x + 0.035, 0.10, 0.15, z - 0.045, z + 0.045, IRON)


## Drawers from thin above to deep below, each with a pull along its whole width; now and then one is open.
func _drawers(x0: float, x1: float, y0: float, y1: float, z1: float, c: Color, trim: Color, banks: int) -> void:
	box(x0, x1, y0, y1, 0.0, z1 - 0.012, c, ALL)
	front(x0 + 0.012, x1 - 0.012, y0 + 0.012, y1 - 0.012, z1 - 0.011, BLACK)
	var cuts := [0.0]
	for b in banks:
		cuts.append(float(b + 1) / banks if banks != 2 else [0.60, 1.0][b])
	var open_bank := rng.randi() % banks if rng.randf() < 0.45 else -1
	for b in banks:
		var a := lerpf(x0 + 0.018, x1 - 0.018, cuts[b]) + (0.006 if b > 0 else 0.0)
		var e := lerpf(x0 + 0.018, x1 - 0.018, cuts[b + 1]) - (0.006 if b < banks - 1 else 0.0)
		# Heights: thin ones on top.
		var hs := []
		var total := 0.0
		while total < y1 - y0 - 0.05:
			var h: float = [0.075, 0.075, 0.10, 0.10, 0.13, 0.15, 0.20, 0.25, 0.28][mini(hs.size() + rng.randi() % 2 + (1 if b == 1 else 0), 8)]
			hs.append(h)
			total += h
		var k := (y1 - y0 - 0.030) / total
		var open_ := rng.randi() % mini(hs.size(), 4) if b == open_bank else -1
		var y := y1 - 0.015
		for q in hs.size():
			var h: float = hs[q] * k
			var out := 0.30 if q == open_ else 0.0
			box(a, e, y - h + 0.004, y - 0.004, z1 - 0.012 + out, z1 + out, c, ALL & ~BACK if out == 0.0 else ALL)
			detail(true)
			box(a, e, y - 0.026, y - 0.006, z1 + out, z1 + 0.018 + out, trim, FRONT | TOP | BOTTOM)
			detail(false)
			if q == open_:
				for x: float in [a, e - 0.008]:
					box(x, x + 0.008, y - h + 0.02, y - 0.02, z1 - 0.01, z1 + out, c.darkened(0.2))
				flat(a, e, z1 - 0.01, z1 + out - 0.01, y - h * 0.75, BLACK)
				var s := shift
				shift = Vector2.ZERO
				quad(Vector3(a + 0.01, y - h * 0.73, z1 + out - 0.015), Vector3(e - 0.01, y - h * 0.73, z1 + out - 0.015), Vector3(e - 0.01, y - h * 0.73, z1), Vector3(a + 0.01, y - h * 0.73, z1), Vector3.UP, print_of(K.VV_WRENCHES), Vector2(0, 0.5), Vector2(1, 0.5), Vector2(1, 1), Vector2(0, 1))
				shift = s
			y -= h


## Things somebody will put away later.
func _loose_tools(x0: float, x1: float, y: float, z0: float, z1: float, n: int) -> void:
	detail(true)
	for k in n:
		var x := lerpf(x0, x1, (k + rng.randf_range(0.2, 0.8)) / n)
		var z := rng.randf_range(z0, z1)
		inside(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(x, y, z)), _loose_tool)
	detail(false)


const LOOSE := ["pliers", "adjustable_wrench", "torque_wrench", "rubber_mallet", "breaker_bar", "caliper_tool", "multimeter", "trim_tool", "wrench_set", "hacksaw", "scan_tool", "spring_compressor", "screwdriver_set", "hammer"]
## What hangs on boards, each as often as it is here.
const BOARD := ["wrench", "wrench", "wrench", "pliers", "pliers", "hammer", "hammer", "screwdriver", "screwdriver", "adjustable_wrench", "adjustable_wrench", "breaker_bar", "torque_wrench", "rubber_mallet", "hacksaw", "caliper_tool",
	"spring_compressor", "pipe_cutter", "glass_cups", "slim_jim", "trim_tool", "jumper_cables"]


## A board with holes and tools on hooks, some hooks empty. z: its front.
func _tool_wall(x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	detail(true)
	var x := x0 + 0.09
	while x < x1 - 0.06:
		var y := y1 - 0.05
		var wide := 0.12
		while y > y0 + 0.24:
			var id: String = BOARD[rng.randi() % BOARD.size()]
			var hue := rng.randi()
			var tall: float = ToolModels.HANG[id]
			if y - tall < y0 + 0.02:
				id = ["wrench", "screwdriver", "pliers"][hue % 3]
				tall = ToolModels.HANG[id]
				if y - tall < y0 + 0.01:
					break
			if rng.randf() < 0.85:
				wide = maxf(wide, 0.30 if id == "jumper_cables" else 0.19 if id in ["hacksaw", "spring_compressor", "hammer", "glass_cups"] else 0.12)
				rod(Vector3(x, y - 0.03, z), Vector3(x, y - 0.03, z + 0.025), 0.004, DARK_IRON, 4)
				inside(ToolModels.hung(x, y - tall * 0.5, z + 0.004), func():
					thing(id)
					ToolModels.draw(self, id, ToolModels.color(hue))
					done())
			y -= tall + 0.05
		x += wide
	detail(false)


## One of them, around the origin.
func _loose_tool() -> void:
	var kind := rng.randi() % 13
	if kind >= 8:                                # the better ones
		var id: String = LOOSE[rng.randi() % LOOSE.size()]
		thing(id)
		ToolModels.draw(self, id, ToolModels.color(rng.randi()))
		done()
		return
	match kind:
		0:       # wrench
			thing("wrench")
			box(-0.09, 0.09, 0.0, 0.010, -0.010, 0.010, CHROME_)
			turned(0.10, 0.0, [Vector2(0.022, 0.0), Vector2(0.022, 0.012), Vector2(0.0, 0.012)], 8, CHROME_)
			done()
		1:       # impact gun
			thing("impact_gun")
			inside(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.06, 0.05, 0)), func(): turned(0.0, 0.0, [Vector2(0.02, -0.05), Vector2(0.042, 0.0), Vector2(0.046, 0.13), Vector2(0.0, 0.14)], 9, _some([RED, BLACK, YELLOW])))
			box(-0.05, 0.0, 0.0, 0.05, 0.02, 0.17, BLACK)
			done()
		2:       # can of spray
			thing("spray_lube")
			turned(0.0, 0.0, [Vector2(0.032, 0.0), Vector2(0.032, 0.17), Vector2(0.014, 0.19), Vector2(0.012, 0.21), Vector2(0.0, 0.21)], 9, Color(_some(TOYS), K.ENAMEL / 255.0))
			done()
		3:       # a rag
			thing("rag")
			soft(-0.09, 0.09, 0.0, 0.03, -0.07, 0.07, 0.014, Color(0.62, 0.12, 0.10, K.CLOTH / 255.0))
			done()
		4:       # coffee, cold
			thing("mug")
			turned(0.0, 0.0, [Vector2(0.035, 0.0), Vector2(0.040, 0.10), Vector2(0.034, 0.10), Vector2(0.0, 0.075)], 9, _c("second"))
			done()
		5:       # sockets
			thing("socket_set")
			box(-0.12, 0.12, 0.0, 0.012, -0.02, 0.02, RED)
			for q in 7:
				turned(-0.10 + q * 0.033, 0.0, [Vector2(0.010 + q * 0.001, 0.012), Vector2(0.010 + q * 0.001, 0.045), Vector2(0.0, 0.045)], 6, CHROME_)
			done()
		6:       # box of parts
			thing("engine_parts")
			box(-0.08, 0.08, 0.0, 0.08, -0.05, 0.05, KRAFT)
			done()
		7:       # screwdriver
			thing("screwdriver")
			rod(Vector3(-0.02, 0.014, 0), Vector3(-0.12, 0.014, 0), 0.014, RED, 6)
			rod(Vector3(-0.02, 0.014, 0), Vector3(0.10, 0.010, 0), 0.004, CHROME_, 4)
			done()


## An open cart on wheels.
func _vv_cart() -> void:
	var c := Color(_some(BOX_PAINTS), K.ENAMEL / 255.0)
	for q in 4:
		var x := 0.03 if q % 2 == 0 else _w - 0.03
		var z := 0.03 if q < 2 else _dp - 0.03
		_caster(x, z)
		box(x - 0.018, x + 0.018, 0.12, _h, z - 0.018, z + 0.018, DARK_IRON, SIDES)
	for k in 3:
		var y: float = [0.16, 0.50, _h - 0.09][k]
		box(0.0, _w, y, y + 0.012, 0.0, _dp, c, TOP | BOTTOM)
		for e: Array in [[0.0, _w, 0.0, 0.012], [0.0, _w, _dp - 0.012, _dp], [0.0, 0.012, 0.0, _dp], [_w - 0.012, _w, 0.0, _dp]]:
			box(e[0], e[1], y, y + 0.09, e[2], e[3], c)
		if k == 2:
			_loose_tools(0.08, _w - 0.08, y + 0.012, 0.08, _dp - 0.08, 5)
		elif k == 1:
			thing("tool_case", ToolLoot.in_case(rng.randi()))
			soft(0.06, 0.34, y + 0.012, y + 0.16, 0.08, _dp - 0.10, 0.01, RED)
			done()
		else:
			row_of(0.04, _w - 0.04, y + 0.01, y + 0.27, _dp - 0.10, K.G_OIL)
	bar([Vector3(_w, _h - 0.05, 0.06), Vector3(_w + 0.07, _h + 0.02, 0.06), Vector3(_w + 0.07, _h + 0.02, _dp - 0.06), Vector3(_w, _h - 0.05, _dp - 0.06)], 0.012, CHROME_, 6)


# ------------------------------------------------------------------ benches

## A steel bench with drawers below and a board of tools behind it ("board"). on: what is mounted on it.
func _vv_bench() -> void:
	var c: Color = [Color(0.30, 0.34, 0.40, K.STEEL / 255.0), Color(0.24, 0.36, 0.36, K.STEEL / 255.0)][shop] if rng.randf() < 0.6 else Color(0.42, 0.43, 0.45, K.HAMMERED / 255.0)
	var top: Color = _some([Color(0.58, 0.44, 0.29, K.OLD_WOOD / 255.0), Color(0.60, 0.61, 0.62, K.BRUSHED / 255.0), Color(0.48, 0.36, 0.24, K.BUTCHER / 255.0)])
	var x := 0.05
	for q in 2:
		var w := minf(0.56, _w * 0.32)
		var a := 0.04 if q == 0 else _w - 0.04 - w
		if q == 1 and _w < 1.7:
			box(_w - 0.10, _w - 0.04, 0.0, _h - 0.05, 0.05, 0.11, c, SIDES)
			box(_w - 0.10, _w - 0.04, 0.0, _h - 0.05, _dp - 0.11, _dp - 0.05, c, SIDES)
			continue
		box(a, a + w, 0.05, _h - 0.05, 0.03, _dp - 0.06, c, ALL & ~TOP)
		var n := 4 if q == 0 else 1
		for k in n:
			var lo := lerpf(0.08, _h - 0.07, float(k) / n)
			var hi := lerpf(0.08, _h - 0.07, float(k + 1) / n) - 0.012
			soft(a + 0.012, a + w - 0.012, lo, hi, _dp - 0.065, _dp - 0.045, 0.006, c.lightened(0.08))
			detail(true)
			box(a + w * 0.5 - 0.07, a + w * 0.5 + 0.07, hi - 0.05, hi - 0.03, _dp - 0.045, _dp - 0.028, CHROME_)
			detail(false)
	box(0.10, _w - 0.10, 0.16, 0.19, 0.08, _dp - 0.10, c, TOP | FRONT)
	for k in 2 + rng.randi() % 3:
		x = lerpf(0.75, _w - 0.75, rng.randf()) if _w > 1.7 else lerpf(0.75, _w - 0.2, rng.randf())
		if rng.randf() < 0.5:
			flat_tire(x, 0.19, _dp * 0.45, 0.24)
		else:
			box(x - 0.13, x + 0.13, 0.19, 0.42, 0.16, 0.42, KRAFT)
	soft(0.0, _w, _h - 0.06, _h, 0.0, _dp, 0.008, top)
	_vise(_w - 0.30 if rng.randf() < 0.5 else 0.30)
	match String(_d.get("on", "")):
		"grinder":
			var g := _w * 0.5
			box(g - 0.06, g + 0.06, _h, _h + 0.13, _dp * 0.35, _dp * 0.35 + 0.12, DARK_IRON)
			inside(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(g + 0.13, _h + 0.20, _dp * 0.35 + 0.06)), func(): turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(0.075, 0.0), Vector2(0.075, 0.26), Vector2(0.0, 0.26)], 10, _c("main")))
			for s: float in [-1.0, 1.0]:
				inside(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(g + s * 0.20 + 0.02, _h + 0.20, _dp * 0.35 + 0.06)), func(): turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(0.10, 0.0), Vector2(0.10, 0.035), Vector2(0.0, 0.035)], 14, Color(0.55, 0.53, 0.50, K.TERRAZZO / 255.0)))
		"engine":
			_engine(_w * 0.5, _h, _dp * 0.5, 0.8)
		"alternators":
			for k in 4:
				turned(_w * 0.3 + k * 0.2, _dp * 0.42, [Vector2(0.075, _h), Vector2(0.08, _h + 0.10), Vector2(0.03, _h + 0.12), Vector2(0.03, _h + 0.16), Vector2(0.0, _h + 0.16)], 10, IRON if k % 2 else RUST)
		"radio":
			soft(_w * 0.4, _w * 0.4 + 0.40, _h, _h + 0.20, 0.10, 0.26, 0.02, BLACK)
			for k in 2:
				inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(_w * 0.4 + 0.09 + k * 0.22, _h + 0.09, 0.262)), func(): turned(0.0, 0.0, [Vector2(0.065, 0.0), Vector2(0.0, 0.004)], 12, Color(0.35, 0.35, 0.36, K.MESH / 255.0)))
			rod(Vector3(_w * 0.4 + 0.36, _h + 0.2, 0.18), Vector3(_w * 0.4 + 0.55, _h + 0.62, 0.18), 0.003, CHROME_, 4)
	_loose_tools(0.5, _w - 0.5, _h, 0.12, _dp - 0.12, 4)
	if _d.has("tall"):
		var hi: float = _d.tall
		box(0.0, _w, _h, hi, 0.0, 0.03, Color(0.80, 0.79, 0.75, K.PERFORATED / 255.0))
		var side_ := hi - _h - 0.08
		var n := maxi(1, int(_w / side_))
		for k in n:
			var a := _w * (k + 0.5) / n - side_ * 0.5
			if k % 2 == 0:
				_tool_wall(a, a + side_, _h + 0.22, hi - 0.02, 0.031)
			else:
				_belts(a + 0.05, a + side_ - 0.05, hi - 0.08, side_ * 0.8)


func _vise(x: float) -> void:
	var c: Color = _some([Color(0.18, 0.30, 0.48, K.HAMMERED / 255.0), Color(0.46, 0.10, 0.08, K.HAMMERED / 255.0), DARK_IRON])
	var z := _dp - 0.16
	turned(x, z, [Vector2(0.09, _h), Vector2(0.09, _h + 0.02), Vector2(0.05, _h + 0.05), Vector2(0.05, _h + 0.09)], 10, c)
	soft(x - 0.075, x + 0.075, _h + 0.08, _h + 0.20, z - 0.14, z + 0.02, 0.015, c)
	soft(x - 0.075, x + 0.075, _h + 0.08, _h + 0.20, z + 0.06, z + 0.12, 0.012, c)
	rod(Vector3(x, _h + 0.12, z), Vector3(x, _h + 0.12, z + 0.21), 0.016, CHROME_, 6)
	rod(Vector3(x - 0.09, _h + 0.12, z + 0.20), Vector3(x + 0.09, _h + 0.12, z + 0.20), 0.007, CHROME_, 5)


## Belts and hoses on nails, from x0 to x1 below y.
func _belts(x0: float, x1: float, y: float, most: float) -> void:
	detail(true)
	var x := x0 + 0.05
	while x < x1:
		var h := most * rng.randf_range(0.55, 1.0)
		var w := rng.randf_range(0.025, 0.05)
		thing("fan_belt")
		rod(Vector3(x, y, 0.0), Vector3(x, y + 0.01, 0.06), 0.004, CHROME_, 4)
		var pts := []
		for k in 13:
			var a := TAU * k / 12.0
			pts.append(Vector3(x + sin(a) * w * (0.75 - 0.35 * cos(a)), y - h * 0.5 + cos(a) * h * 0.5, 0.045))
		bar(pts, 0.007, RUBBER, 4)
		done()
		x += w * 2.0 + 0.045
	detail(false)


## A V6, more or less, standing at y. k: its size.
func _engine(x: float, y: float, z: float, k := 1.0) -> void:
	inside(Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3(x, y, z)), func():
		soft(-0.17, 0.17, 0.0, 0.16, -0.24, 0.24, 0.03, DARK_IRON)
		soft(-0.19, 0.19, 0.14, 0.40, -0.27, 0.27, 0.03, IRON)
		for s: float in [-1.0, 1.0]:
			inside(Transform3D(Basis(Vector3.BACK, -s * 0.55), Vector3(s * 0.14, 0.34, 0)), func():
				soft(-0.10, 0.10, 0.0, 0.20, -0.25, 0.25, 0.02, IRON)
				soft(-0.085, 0.085, 0.19, 0.26, -0.24, 0.24, 0.025, _c("second") if shop == 0 else RED))
			for q in 3:
				bar([Vector3(s * 0.26, 0.40, -0.16 + q * 0.16), Vector3(s * 0.33, 0.33, -0.15 + q * 0.15), Vector3(s * 0.31, 0.16, -0.05 + q * 0.04)], 0.022, RUST, 6)
		soft(-0.10, 0.10, 0.44, 0.62, -0.20, 0.20, 0.03, CHROME_)
		inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.20, 0.27)), func(): turned(0.0, 0.0, [Vector2(0.10, 0.0), Vector2(0.10, 0.05), Vector2(0.0, 0.05)], 12, DARK_IRON))
		inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.15, 0.40, 0.27)), func(): turned(0.0, 0.0, [Vector2(0.055, 0.0), Vector2(0.055, 0.05), Vector2(0.0, 0.05)], 10, CHROME_)))


# ------------------------------------------------------------------ tires

func _vv_tirestack() -> void:
	var r := _w * 0.5
	var y := 0.0
	var wide := minf(0.23, r * 0.7)
	while y + wide <= _h + 0.02:
		thing("tire", {"class": int(r * 1000.0) % 3, "cond": 70, "q": int(r * 7000.0) % 2})
		flat_tire(r + rng.randf_range(-0.02, 0.02), y, r + rng.randf_range(-0.02, 0.02), r * rng.randf_range(0.93, 0.99), wide, _d.get("rims", false))
		done()
		y += wide


## Tires side by side on two or three rails.
func _vv_tirerack() -> void:
	var rows: int = _d.get("rows", 2)
	var c: Color = _some([_c("main"), _c("second"), IRON])
	var r := minf(0.33, _dp * 0.55)
	for x: float in [0.0, _w - 0.05]:
		for z: float in [0.04, _dp - 0.09]:
			box(x, x + 0.05, 0.0, _h, z, z + 0.05, c, SIDES | TOP)
		for k in rows:
			box(x, x + 0.05, 0.08 + k * (_h - 0.10) / rows, 0.13 + k * (_h - 0.10) / rows, 0.08, _dp - 0.08, c)
	for k in rows:
		var y := 0.10 + k * (_h - 0.10) / rows
		for z: float in [_dp * 0.5 - 0.17, _dp * 0.5 + 0.17]:
			rod(Vector3(0.02, y, z), Vector3(_w - 0.02, y, z), 0.018, c, 6)
		var x := 0.09
		var room := (_h - 0.10) / rows
		var rr := minf(r, room * 0.50)
		while x + 0.20 < _w - 0.05:
			if rng.randf() < 0.88:
				thing("tire", {"class": k % 3, "cond": 100, "q": [1, 0, 1, 2, 1, 0, 2, 1][int(x * 40.0) % 8]})
				wheel(Vector3(x + 0.10, y + rr * 0.93, _dp * 0.5), rr * rng.randf_range(0.94, 1.0), 0.19, _d.get("rims", false))
				done()
			x += 0.215


## Takes tires off rims: a turntable, a tall arm, a pedal box.
func _vv_changer() -> void:
	var c: Color = _some([RED, _c("second"), Color(0.16, 0.34, 0.62, K.ENAMEL / 255.0)])
	soft(0.05, _w - 0.05, 0.0, 0.52, 0.15, _dp - 0.10, 0.03, c)
	turned(_w * 0.5, _dp * 0.52, [Vector2(0.10, 0.52), Vector2(0.10, 0.60), Vector2(0.27, 0.61), Vector2(0.27, 0.65), Vector2(0.0, 0.65)], 16, IRON)
	flat_tire(_w * 0.5, 0.66, _dp * 0.52, 0.32, 0.21, true)
	box(_w * 0.5 - 0.08, _w * 0.5 + 0.08, 0.0, _h - 0.05, 0.0, 0.14, c, SIDES | TOP, true)
	box(_w * 0.5 - 0.05, _w * 0.5 + 0.05, _h - 0.17, _h - 0.05, 0.05, _dp * 0.50 + 0.24, IRON)
	rod(Vector3(_w * 0.5, 0.96, _dp * 0.52 + 0.20), Vector3(_w * 0.5, _h, _dp * 0.52 + 0.20), 0.022, CHROME_, 8)
	soft(_w * 0.5 - 0.05, _w * 0.5 + 0.05, 0.90, 0.98, _dp * 0.52 + 0.14, _dp * 0.52 + 0.28, 0.015, RED)
	bar([Vector3(_w - 0.05, 0.40, 0.25), Vector3(_w + 0.02, 0.44, 0.35), Vector3(_w + 0.02, 0.46, _dp - 0.05)], 0.028, DARK_IRON, 6)
	detail(true)
	for k in 3:
		box(0.14 + k * 0.16, 0.24 + k * 0.16, 0.04, 0.07, _dp - 0.10, _dp + 0.02, CHROME_)
	_gauge(_w * 0.5 - 0.10, _w * 0.5 + 0.10, 0.20, 0.40, _dp - 0.098)
	detail(false)


## Spins a wheel to see where it is heavy.
func _vv_balancer() -> void:
	var c: Color = _some([_c("main"), RED, Color(0.45, 0.47, 0.50, K.ENAMEL / 255.0)])
	soft(0.05, _w - 0.38, 0.0, 0.88, 0.10, _dp - 0.05, 0.03, c)
	soft(0.0, _w - 0.34, 0.88, 0.94, 0.06, _dp, 0.015, BLACK)
	box(0.12, 0.20, 0.94, 1.12, 0.12, 0.18, DARK_IRON, SIDES)
	soft(0.02, _w - 0.42, 1.08, 1.48, 0.08, 0.16, 0.015, BLACK)
	quarter(0.06, _w - 0.46, 1.12, 1.44, 0.162, K.VV_BITS, 2)
	rod(Vector3(_w - 0.40, 0.70, _dp * 0.5), Vector3(_w - 0.02, 0.70, _dp * 0.5), 0.022, CHROME_, 8)
	wheel(Vector3(_w - 0.20, 0.70, _dp * 0.5), 0.31, 0.21, true)
	# Its guard, up.
	var pts := []
	for k in 7:
		var a := PI * (0.45 + 0.6 * k / 6.0)
		pts.append(Vector3(_w - 0.22, 0.70 + sin(a) * 0.42, _dp * 0.5 + cos(a) * 0.42))
	for k in 6:
		quad(pts[k] + Vector3(-0.14, 0, 0), pts[k] + Vector3(0.14, 0, 0), pts[k + 1] + Vector3(0.14, 0, 0), pts[k + 1] + Vector3(-0.14, 0, 0), (pts[k] + pts[k + 1]) * 0.5 - Vector3(_w - 0.22, 0.70, _dp * 0.5), c, Vector2.ZERO, Vector2(0.28, 0), Vector2(0.28, 0.2), Vector2(0, 0.2))


## A cage for tires that might not hold.
func _vv_tirecage() -> void:
	for k in 5:
		var z := 0.04 + k * (_dp - 0.08) / 4.0
		bar([Vector3(0.04, 0.0, z), Vector3(0.04, _h, z), Vector3(_w - 0.04, _h, z), Vector3(_w - 0.04, 0.0, z)], 0.024, _c("second"), 6)
	wheel(Vector3(_w * 0.5, _h * 0.44, _dp * 0.5), _h * 0.42, 0.26, true)
	box(0.0, _w, 0.0, 0.03, 0.0, _dp, DARK_IRON)


## A bath to look for bubbles.
func _vv_tiretank() -> void:
	box(0.0, _w, 0.0, _h, 0.0, _dp, Color(0.55, 0.57, 0.58, K.GALVANIZED / 255.0), SIDES)
	flat(0.02, _w - 0.02, 0.02, _dp - 0.02, _h - 0.10, Color(0.16, 0.24, 0.26, K.ENAMEL / 255.0))
	for e: Array in [[0.0, _w, 0.0, 0.02], [0.0, _w, _dp - 0.02, _dp], [0.0, 0.02, 0.0, _dp], [_w - 0.02, _w, 0.0, _dp]]:
		box(e[0], e[1], _h - 0.10, _h, e[2], e[3], Color(0.55, 0.57, 0.58, K.GALVANIZED / 255.0))
	flat_tire(_w * 0.5, _h - 0.16, _dp * 0.5, minf(_w, _dp) * 0.40)


# ------------------------------------------------------------------ on the floor of the shop

func _jackstand(x: float, z: float, h: float) -> void:
	thing("jack_stand")
	for q in 4:
		var s := Vector2(1 if q % 2 == 0 else -1, 1 if q < 2 else -1)
		rod(Vector3(x + s.x * 0.11, 0.0, z + s.y * 0.11), Vector3(x + s.x * 0.03, h * 0.62, z + s.y * 0.03), 0.014, _c("second"), 5)
	box(x - 0.022, x + 0.022, h * 0.35, h, z - 0.022, z + 0.022, IRON)
	box(x - 0.055, x + 0.055, h, h + 0.02, z - 0.03, z + 0.03, IRON)
	done()


func _vv_stands() -> void:
	for q in 4:
		_jackstand(0.14 + (q % 2) * (_w - 0.28), 0.14 + (q / 2) * (_dp - 0.28), _h - 0.02)


## Low, on four wheels, with a long handle.
func _vv_jack() -> void:
	thing("floor_jack")
	var c: Color = _some([RED, _c("second"), Color(0.16, 0.34, 0.62, K.ENAMEL / 255.0), Color(0.70, 0.70, 0.70, K.BRUSHED / 255.0)])
	for x: float in [0.03, _w - 0.06]:
		box(x, x + 0.03, 0.05, 0.16, 0.25, _dp - 0.02, c)
	for z: float in [0.32, _dp - 0.07]:
		inside(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(_w, 0.05, z)), func(): turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.05, _w), Vector2(0.0, _w)], 10, DARK_IRON))
	soft(0.09, _w - 0.09, 0.08, 0.17, 0.35, _dp - 0.12, 0.02, DARK_IRON)
	turned(_w * 0.5, _dp - 0.12, [Vector2(0.05, 0.14), Vector2(0.06, 0.19), Vector2(0.0, 0.19)], 10, RUBBER)
	rod(Vector3(_w * 0.5, 0.16, 0.34), Vector3(_w * 0.5, _h, 0.05), 0.018, CHROME_, 7)
	rod(Vector3(_w * 0.5, _h - 0.02, 0.055), Vector3(_w * 0.5, _h - 0.16, 0.10), 0.024, BLACK, 7)
	done()


func _vv_drain() -> void:
	_drain(_w * 0.5, _dp * 0.5, _h)


## A board on casters to lie on.
func _vv_creeper() -> void:
	soft(0.04, _w - 0.04, 0.07, 0.11, 0.02, _dp - 0.02, 0.02, _some([BLACK, _c("main"), RED]))
	soft(0.08, _w - 0.08, 0.10, 0.16, 0.03, 0.26, 0.03, Color(0.12, 0.12, 0.13, K.LEATHER_WORN / 255.0))
	for q in 6:
		_ball(Vector3(0.05 + (q % 2) * (_w - 0.10), 0.035, 0.08 + (q / 2) * (_dp - 0.16) * 0.5), 0.035, RUBBER)


## An engine hoist: legs, a mast, a boom with a chain, and somebody's engine.
func _vv_crane() -> void:
	var c: Color = _some([RED, _c("second"), Color(0.16, 0.34, 0.62, K.ENAMEL / 255.0)])
	for s: float in [-1.0, 1.0]:
		var x := _w * 0.5 + s * (_w * 0.5 - 0.06)
		box(x - 0.04, x + 0.04, 0.08, 0.16, 0.08, _dp - 0.05, c)
		for z: float in [0.12, _dp - 0.10]:
			_ball(Vector3(x, 0.045, z), 0.045, DARK_IRON)
	box(0.06, _w - 0.06, 0.08, 0.17, 0.10, 0.20, c)
	box(_w * 0.5 - 0.05, _w * 0.5 + 0.05, 0.16, _h * 0.80, 0.10, 0.20, c, SIDES | TOP, true)
	rod(Vector3(_w * 0.5, _h * 0.78, 0.15), Vector3(_w * 0.5, _h - 0.04, _dp * 0.70), 0.045, c, 6)
	rod(Vector3(_w * 0.5, _h * 0.32, 0.22), Vector3(_w * 0.5, _h * 0.86, _dp * 0.36), 0.035, CHROME_, 8)
	var hook := Vector3(_w * 0.5, _h - 0.05, _dp * 0.68)
	rod(hook, hook + Vector3.DOWN * (_h * 0.28), 0.010, CHROME_, 5)
	if rng.randf() < 0.75:
		_engine(_w * 0.5, _h * 0.72 - 0.62, _dp * 0.68, 0.95)
		for s: float in [-1.0, 1.0]:
			rod(hook + Vector3.DOWN * (_h * 0.26), Vector3(_w * 0.5 + s * 0.12, _h * 0.72 - 0.10, _dp * 0.68 + s * 0.16), 0.008, CHROME_, 4)


func _vv_enginestand() -> void:
	var c: Color = _some([RED, _c("main"), BLACK])
	box(_w * 0.5 - 0.05, _w * 0.5 + 0.05, 0.08, 0.15, 0.05, _dp - 0.05, c)
	box(0.03, _w - 0.03, 0.08, 0.15, 0.05, 0.13, c)
	box(_w * 0.5 - 0.05, _w * 0.5 + 0.05, 0.12, 0.82, 0.05, 0.14, c, SIDES | TOP)
	box(_w * 0.5 - 0.18, _w * 0.5 + 0.18, 0.62, 0.74, 0.14, 0.18, IRON)
	for p: Vector2 in [Vector2(0.06, 0.09), Vector2(_w - 0.06, 0.09), Vector2(_w * 0.5, _dp - 0.08)]:
		_ball(Vector3(p.x, 0.045, p.y), 0.045, RUBBER)
	_engine(_w * 0.5, 0.44, _dp * 0.55, 0.95)


## An air compressor: a tank with its motor on top, or standing.
func _vv_compressor() -> void:
	var c: Color = _some([_c("main"), RED, Color(0.35, 0.37, 0.40, K.ENAMEL / 255.0), Color(0.16, 0.34, 0.62, K.ENAMEL / 255.0)])
	var r := minf(_w, _dp) * 0.42
	if _h > 1.4:
		turned(_w * 0.5, _dp * 0.5, [Vector2(r * 0.55, 0.0), Vector2(r * 0.55, 0.12), Vector2(r * 0.8, 0.16), Vector2(r, 0.28), Vector2(r, _h - 0.62), Vector2(r * 0.7, _h - 0.48), Vector2(0.0, _h - 0.46)], 16, c)
		box(_w * 0.5 - r, _w * 0.5 + r, _h - 0.48, _h - 0.45, _dp * 0.5 - r * 0.7, _dp * 0.5 + r * 0.7, DARK_IRON)
		soft(_w * 0.5 - r * 0.8, _w * 0.5 - 0.02, _h - 0.45, _h - 0.05, _dp * 0.5 - 0.13, _dp * 0.5 + 0.13, 0.03, IRON)
		inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(_w * 0.5 + r * 0.5, _h - 0.28, _dp * 0.5 - 0.15)), func(): turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(0.10, 0.01), Vector2(0.10, 0.28), Vector2(0.0, 0.29)], 10, BLACK))
	else:
		inside(Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0.04, 0.12 + r * 0.8, _dp * 0.5)), func(): turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(r * 0.6, 0.03), Vector2(r * 0.8, 0.10), Vector2(r * 0.8, _w - 0.18), Vector2(r * 0.6, _w - 0.11), Vector2(0.0, _w - 0.08)], 14, c))
		for x: float in [0.18, _w - 0.22]:
			box(x, x + 0.05, 0.0, 0.20, _dp * 0.5 - r * 0.6, _dp * 0.5 + r * 0.6, DARK_IRON)
		var y := 0.12 + r * 1.6
		soft(0.20, 0.55, y, _h, _dp * 0.5 - 0.12, _dp * 0.5 + 0.12, 0.03, IRON)
		soft(0.62, minf(0.95, _w - 0.1), y, y + 0.22, _dp * 0.5 - 0.11, _dp * 0.5 + 0.11, 0.05, BLACK)
	detail(true)
	_gauge(_w * 0.5 - 0.06, _w * 0.5 + 0.06, 0.62, 0.74, _dp * 0.5 + r + 0.01)
	if _h > 1.4:
		emblem(_w * 0.5 - 0.11, _w * 0.5 + 0.11, 0.80, 1.02, _dp * 0.5 + r + 0.008)
	detail(false)


## MIG welder on a cart, its bottle behind it.
func _vv_welder() -> void:
	var c: Color = _some([RED, _c("main"), YELLOW])
	soft(0.04, _w - 0.04, 0.22, _h - 0.25, 0.28, _dp - 0.02, 0.02, c)
	box(0.0, _w, 0.12, 0.16, 0.02, _dp, DARK_IRON)
	turned(_w * 0.5, 0.15, [Vector2(0.11, 0.16), Vector2(0.11, _h - 0.18), Vector2(0.05, _h - 0.06), Vector2(0.035, _h), Vector2(0.0, _h)], 12, Color(0.32, 0.42, 0.36, K.PAINT / 255.0))
	for z: float in [0.12, _dp - 0.12]:
		for x: float in [0.0, _w]:
			inside(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x + 0.02, 0.08, z)), func(): turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(0.08, 0.0), Vector2(0.08, 0.04), Vector2(0.0, 0.04)], 10, RUBBER))
	detail(true)
	front(0.08, _w - 0.08, _h - 0.52, _h - 0.29, _dp - 0.015, BLACK)
	for k in 3:
		inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.12 + k * 0.08, _h - 0.41, _dp - 0.012)), func(): turned(0.0, 0.0, [Vector2(0.024, 0.0), Vector2(0.020, 0.02), Vector2(0.0, 0.02)], 8, CHROME_))
	var pts := []
	for k in 25:
		var a := k * 0.65
		pts.append(Vector3(_w + 0.02 + 0.01 * (k % 3), _h * 0.50 + cos(a) * 0.16, _dp * 0.6 + sin(a) * 0.12))
	bar(pts, 0.011, BLACK, 5)
	soft(_w * 0.5 - 0.12, _w * 0.5 + 0.12, _h - 0.25, _h - 0.02, _dp - 0.28, _dp - 0.08, 0.05, BLACK)       # the mask
	front(_w * 0.5 - 0.07, _w * 0.5 + 0.07, _h - 0.15, _h - 0.08, _dp - 0.078, Color(0.10, 0.22, 0.14, K.ENAMEL / 255.0))
	detail(false)


## A red tub with a brush, to wash parts in.
func _vv_partswasher() -> void:
	for q in 4:
		box(0.03 + (q % 2) * (_w - 0.10), 0.07 + (q % 2) * (_w - 0.10), 0.0, 0.55, 0.05 + (q / 2) * (_dp - 0.14), 0.09 + (q / 2) * (_dp - 0.14), DARK_IRON, SIDES)
	box(0.0, _w, 0.55, 0.88, 0.0, _dp, RED, ALL & ~TOP)
	flat(0.02, _w - 0.02, 0.02, _dp - 0.02, 0.76, Color(0.14, 0.14, 0.12, K.ENAMEL / 255.0))
	inside(Transform3D(Basis(Vector3.RIGHT, -1.25), Vector3(0, 0.89, 0.02)), func(): soft(0.0, _w, 0.0, 0.03, 0.0, _dp, 0.01, RED))
	turned(_w * 0.5, _dp * 0.5, [Vector2(0.17, 0.06), Vector2(0.17, 0.50), Vector2(0.0, 0.50)], 12, _c("main"))
	detail(true)
	bar([Vector3(_w * 0.7, 0.76, 0.06), Vector3(_w * 0.7, 1.10, 0.10), Vector3(_w * 0.6, 1.12, _dp * 0.4), Vector3(_w * 0.55, 1.0, _dp * 0.5)], 0.012, CHROME_, 6)
	turned(_w * 0.30, _dp * 0.55, [Vector2(0.08, 0.76), Vector2(0.08, 0.82), Vector2(0.03, 0.83), Vector2(0.03, 0.90), Vector2(0.0, 0.90)], 9, IRON)
	detail(false)


## A screen on wheels that says what is wrong with your car.
func _vv_diagnosis() -> void:
	soft(0.04, _w - 0.04, 0.16, 1.02, 0.03, _dp - 0.05, 0.02, _c("main"))
	for q in 4:
		_caster(0.08 + (q % 2) * (_w - 0.16), 0.08 + (q / 2) * (_dp - 0.18))
	for k in 3:
		soft(0.08, _w - 0.08, 0.22 + k * 0.25, 0.44 + k * 0.25, _dp - 0.055, _dp - 0.03, 0.01, _c("light"))
	soft(0.0, _w, 1.02, 1.06, 0.0, _dp, 0.012, BLACK)
	box(_w * 0.5 - 0.04, _w * 0.5 + 0.04, 1.06, 1.20, 0.08, 0.12, BLACK)
	soft(0.04, _w - 0.04, 1.16, _h, 0.06, 0.13, 0.015, BLACK)
	quarter(0.08, _w - 0.08, 1.20, _h - 0.04, 0.133, K.VV_BITS, 2)
	detail(true)
	soft(0.12, _w - 0.16, 1.06, 1.08, 0.20, 0.36, 0.006, BLACK)
	var pts := []
	for k in 9:
		pts.append(Vector3(_w - 0.02 + 0.03 * sin(k * 1.4), 1.0 - k * 0.07, _dp * 0.4 + 0.10 * cos(k * 1.4)))
	bar(pts, 0.008, BLACK, 5)
	detail(false)


## A press with a big yellow cylinder, for bearings and for arguments.
func _vv_press() -> void:
	var c: Color = _some([RED, _c("second"), Color(0.16, 0.34, 0.62, K.ENAMEL / 255.0)])
	for x: float in [0.02, _w - 0.12]:
		box(x, x + 0.10, 0.0, _h, _dp * 0.5 - 0.06, _dp * 0.5 + 0.06, c, SIDES | TOP, true)
		box(x - 0.01, x + 0.11, 0.0, 0.06, 0.0, _dp, c)
	box(0.0, _w, _h - 0.18, _h, _dp * 0.5 - 0.09, _dp * 0.5 + 0.09, c)
	box(0.03, _w - 0.03, 0.74, 0.86, _dp * 0.5 - 0.10, _dp * 0.5 + 0.10, IRON)
	turned(_w * 0.5, _dp * 0.5, [Vector2(0.07, 1.22), Vector2(0.09, 1.24), Vector2(0.09, _h - 0.18)], 12, DARK_IRON)
	turned(_w * 0.5, _dp * 0.5, [Vector2(0.0, 1.02), Vector2(0.035, 1.02), Vector2(0.035, 1.24)], 10, CHROME_)
	turned(_w * 0.5, _dp * 0.5, [Vector2(0.10, 0.86), Vector2(0.10, 0.94), Vector2(0.05, 0.95), Vector2(0.05, 1.0), Vector2(0.0, 1.0)], 10, IRON)
	rod(Vector3(_w - 0.02, 1.0, _dp * 0.5 + 0.06), Vector3(_w - 0.02, 1.45, _dp * 0.5 + 0.18), 0.014, CHROME_, 6)


## 55 gallons with a pump, one to three of them.
func _vv_drums() -> void:
	var n := maxi(1, int(_w / 0.60))
	for k in n:
		var x := _w * (k + 0.5) / n
		var r := minf(0.29, _dp * 0.48)
		var c: Color = _some([_c("main"), _c("second"), Color(0.14, 0.14, 0.15, K.ENAMEL / 255.0), RUST, Color(0.16, 0.36, 0.60, K.ENAMEL / 255.0)])
		turned(x, _dp * 0.5, [Vector2(r, 0.0), Vector2(r * 0.97, 0.03), Vector2(r * 0.97, 0.28), Vector2(r, 0.30), Vector2(r * 0.97, 0.32), Vector2(r * 0.97, 0.56), Vector2(r, 0.58), Vector2(r * 0.97, 0.60), Vector2(r * 0.97, 0.85), Vector2(r, 0.88), Vector2(r * 0.93, 0.88), Vector2(r * 0.93, 0.86), Vector2(0.0, 0.86)], 16, c)
		detail(true)
		if rng.randf() < 0.7:
			rod(Vector3(x, 0.86, _dp * 0.5 - 0.10), Vector3(x, 1.22, _dp * 0.5 - 0.10), 0.022, IRON, 7)
			bar([Vector3(x, 1.16, _dp * 0.5 - 0.10), Vector3(x + 0.10, 1.18, _dp * 0.5 + 0.02), Vector3(x + 0.12, 1.02, _dp * 0.5 + 0.12)], 0.014, BLACK, 6)
			rod(Vector3(x, 1.20, _dp * 0.5 - 0.10), Vector3(x - 0.16, 1.30, _dp * 0.5 - 0.10), 0.010, RED, 5)
		emblem(x - 0.11, x + 0.11, 0.60, 0.82, _dp * 0.5 + r + 0.004)
		detail(false)


## A tank with a gauge, where the old oil goes. Officially.
func _vv_oiltank() -> void:
	soft(0.0, _w, 0.22, _h, 0.0, _dp, 0.14, _some([Color(0.24, 0.26, 0.28, K.PAINT / 255.0), Color(0.16, 0.30, 0.22, K.PAINT / 255.0), RUST]))
	for q in 4:
		box(0.08 + (q % 2) * (_w - 0.22), 0.14 + (q % 2) * (_w - 0.22), 0.0, 0.26, 0.08 + (q / 2) * (_dp - 0.22), 0.14 + (q / 2) * (_dp - 0.22), DARK_IRON, SIDES)
	detail(true)
	turned(_w * 0.3, _dp * 0.5, [Vector2(0.10, _h - 0.01), Vector2(0.18, _h + 0.10), Vector2(0.17, _h + 0.10), Vector2(0.04, _h)], 12, _c("second"))
	_gauge(_w * 0.5 - 0.09, _w * 0.5 + 0.09, _h * 0.55, _h * 0.55 + 0.18, _dp + 0.003)
	rod(Vector3(_w * 0.5, 0.24, _dp - 0.06), Vector3(_w * 0.5, 0.16, _dp + 0.02), 0.025, IRON, 7)
	detail(false)
	shade(_w * 0.5 - 0.3, _w * 0.5 + 0.3, _dp - 0.1, _dp + 0.3, 0.5, 0.2)


## Steel shelves with boxes of parts, cans, bottles, whatever "goods" says.
func _vv_shelf() -> void:
	var c: Color = _some([IRON, _c("main"), Color(0.36, 0.37, 0.39, K.STEEL / 255.0)])
	var goods: Array = {"parts": [K.G_TOOLS, K.G_GADGETS], "oil": [K.G_OIL], "paint": [K.G_PAINT], "mix": [K.G_TOOLS, K.G_GADGETS, K.G_OIL, K.G_TOOLS]}[_d.get("goods", "mix")]
	for q in 4:
		box((q % 2) * (_w - 0.04), 0.04 + (q % 2) * (_w - 0.04), 0.0, _h, (q / 2) * (_dp - 0.04), 0.04 + (q / 2) * (_dp - 0.04), c, SIDES | TOP)
	var n := maxi(2, roundi(_h / 0.46))
	for k in n:
		var y := 0.08 + k * (_h - 0.10) / n
		var room := (_h - 0.10) / n - 0.06
		box(0.0, _w, y, y + 0.025, 0.0, _dp, c, ALL & ~BACK)
		if k == 0 and rng.randf() < 0.4 and _d.get("goods", "mix") != "oil":
			var x := 0.30
			while x < _w - 0.25:
				thing("tire", {"class": 0, "cond": 100, "q": 0})
				flat_tire(x, y + 0.025, _dp * 0.5, minf(0.25, _dp * 0.45), 0.15)
				done()
				x += 0.55
			continue
		var x := 0.05
		while x < _w - 0.12:
			var w := minf(rng.randf_range(0.35, 0.8), _w - 0.05 - x)
			if rng.randf() < 0.15 or w < 0.2:
				x += w * 0.5
				continue
			if rng.randf() < 0.28:
				thing("carton")
				box(x + 0.01, x + minf(w, 0.42), y + 0.025, y + 0.025 + room * rng.randf_range(0.5, 0.9), 0.06, _dp - 0.05, KRAFT)
				done()
				x += minf(w, 0.42) + 0.03
				continue
			var skin: int = _some(goods)
			row_of(x, x + w - 0.02, y + 0.025, y + 0.025 + minf(room, 0.34), _dp - 0.06, skin)
			x += w


## Rows of small bins in yellow, blue and red: bolts, clips, and more bolts.
func _vv_bins() -> void:
	box(0.0, _w, 0.0, _h, 0.0, 0.04, Color(0.40, 0.41, 0.43, K.RIBBED / 255.0))
	box(0.0, _w, 0.0, 0.06, 0.0, _dp, DARK_IRON)
	var rows := int((_h - 0.10) / 0.17)
	for r in rows:
		var y := 0.10 + r * 0.17
		var n := int(_w / (0.13 if r > rows / 2 else 0.20))
		var c := Color(TOYS[(r / 2) % 4], K.PLASTIC / 255.0)
		for k in n:
			var a := _w * k / n + 0.006
			var b := _w * (k + 1) / n - 0.006
			var d := lerpf(_dp, _dp * 0.6, float(r) / rows)
			box(a, b, y, y + 0.07, 0.04, d, c, FRONT | LEFT | RIGHT)
			flat(a, b, 0.04, d - 0.01, y + 0.045, _some([DARK_IRON, IRON, CHROME_, RUST]))


## Shop trash: a drum with more on it than in it.
func _vv_trash() -> void:
	var r := minf(_w, _dp) * 0.48
	turned(_w * 0.5, _dp * 0.5, [Vector2(r * 0.95, 0.0), Vector2(r, 0.4), Vector2(r * 0.96, 0.42), Vector2(r, 0.80), Vector2(r * 0.94, 0.80), Vector2(r * 0.94, 0.70), Vector2(0.0, 0.70)], 14, _some([RUST, _c("main"), Color(0.25, 0.26, 0.27, K.STEEL / 255.0)]))
	for k in 4:
		var x := _w * 0.5 + rng.randf_range(-0.14, 0.14)
		var z := _dp * 0.5 + rng.randf_range(-0.14, 0.14)
		inside(Transform3D(Basis(Vector3(0.6, 0.5, 0.4).normalized(), rng.randf() * TAU), Vector3(x, 0.80, z)), func(): box(-0.12, 0.12, -0.05, 0.05, -0.08, 0.08, _some([KRAFT, KRAFT, IVORY_V, BLACK])))


## The red can for rags that catch fire on their own.
func _vv_ragcan() -> void:
	turned(_w * 0.5, _dp * 0.5, [Vector2(_w * 0.44, 0.04), Vector2(_w * 0.48, 0.06), Vector2(_w * 0.48, _h - 0.08), Vector2(_w * 0.40, _h - 0.02), Vector2(0.0, _h)], 14, RED)
	box(_w * 0.5 - 0.08, _w * 0.5 + 0.08, 0.02, 0.05, _dp - 0.03, _dp + 0.05, DARK_IRON)
	detail(true)
	box(_w * 0.3, _w * 0.7, _h * 0.45, _h * 0.62, _dp * 0.5 + _w * 0.47, _dp * 0.5 + _w * 0.485, YELLOW)
	detail(false)


func _vv_cones() -> void:
	for k in 5:
		var y := k * 0.10
		if k == 0:
			box(0.0, _w, 0.0, 0.03, 0.0, _dp, Color(0.92, 0.36, 0.08, K.PLASTIC / 255.0))
		turned(_w * 0.5, _dp * 0.5, [Vector2(_w * 0.36, y + 0.03), Vector2(0.03, y + 0.50), Vector2(0.0, y + 0.50)], 10, Color(0.92, 0.36, 0.08, K.PLASTIC / 255.0))
	turned(_w * 0.5, _dp * 0.5, [Vector2(_w * 0.255, 0.60), Vector2(_w * 0.165, 0.73)], 10, WHITE)


## Bags of what they throw on spills.
func _vv_absorbent() -> void:
	for k in int(_h / 0.13):
		soft(rng.randf_range(0.0, 0.04), _w - rng.randf_range(0.0, 0.04), k * 0.13, k * 0.13 + 0.135, 0.02, _dp - 0.02, 0.05, _some([IVORY_V, Color(0.75, 0.80, 0.86, K.PLASTIC / 255.0), Color(0.80, 0.70, 0.52, K.CARDBOARD / 255.0)]))


## Exhaust pipes and mufflers on a rack.
func _vv_exhausts() -> void:
	for x: float in [0.05, _w - 0.09]:
		box(x, x + 0.04, 0.0, _h, 0.02, 0.06, IRON, SIDES | TOP)
		box(x, x + 0.04, 0.0, 0.04, 0.02, _dp, IRON)
		for k in 4:
			box(x, x + 0.04, 0.30 + k * 0.40, 0.33 + k * 0.40, 0.06, _dp - 0.05, IRON)
	for k in 4:
		var y := 0.33 + k * 0.40
		for q in 2 + rng.randi() % 2:
			var z := 0.12 + q * 0.13
			if z > _dp - 0.08:
				break
			var a := rng.randf_range(-0.08, 0.04)
			thing("muffler", {"class": k % 3, "cond": 100, "q": q % 3})
			bar([Vector3(a, y + 0.03, z), Vector3(_w * 0.55, y + 0.03, z), Vector3(_w * 0.65, y + 0.10, z), Vector3(_w - a, y + 0.10, z)], 0.028, _some([CHROME_, RUST, IRON]), 7)
			if q == 1:
				inside(Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(_w * 0.15, y + 0.09, z)), func(): turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(0.085, 0.01), Vector2(0.085, 0.44), Vector2(0.0, 0.45)], 10, IRON))
			done()


## Turns brake discs. Mostly it turns money.
func _vv_lathe() -> void:
	soft(0.0, _w, 0.0, 0.85, 0.0, _dp, 0.02, _c("main"))
	soft(0.05, _w * 0.55, 0.85, _h - 0.05, 0.05, _dp - 0.10, 0.04, Color(0.45, 0.50, 0.48, K.HAMMERED / 255.0))
	rod(Vector3(_w * 0.5, 1.05, _dp * 0.5), Vector3(_w - 0.05, 1.05, _dp * 0.5), 0.022, CHROME_, 8)
	inside(Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(_w * 0.72, 1.05, _dp * 0.5)), func(): turned(0.0, 0.0, [Vector2(0.03, 0.0), Vector2(0.16, 0.0), Vector2(0.16, 0.03), Vector2(0.08, 0.035), Vector2(0.08, 0.07), Vector2(0.0, 0.07)], 16, IRON))
	for k in 4:
		turned(0.14 + k * 0.03, _dp - 0.20, [Vector2(0.13, 0.86 + k * 0.022 - 0.01), Vector2(0.13, 0.875 + k * 0.022), Vector2(0.0, 0.876 + k * 0.022)], 14, RUST)


## A fan as big as a tractor wheel.
func _vv_fan() -> void:
	var r := minf(_w, _h) * 0.5
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(_w * 0.5, _h - r, 0.06)), func():
		turned(0.0, 0.0, [Vector2(r, 0.0), Vector2(r, _dp - 0.12), Vector2(r * 0.96, _dp - 0.12), Vector2(r * 0.96, 0.0)], 20, _c("second"))
		turned(0.0, 0.0, [Vector2(r * 0.96, _dp - 0.14), Vector2(0.0, _dp - 0.13)], 20, Color(0.30, 0.30, 0.31, K.MESH / 255.0)))
	for x: float in [_w * 0.18, _w * 0.82]:
		rod(Vector3(x, _h - r * 1.6, _dp * 0.4), Vector3(x, 0.05, _dp - 0.03), 0.018, DARK_IRON, 6)
		rod(Vector3(x, _h - r * 1.6, _dp * 0.4), Vector3(x, 0.05, 0.03), 0.018, DARK_IRON, 6)


## Batteries on a charger.
func _vv_batteries() -> void:
	box(0.0, _w, _h - 0.32, _h - 0.28, 0.0, _dp, IRON)
	box(0.0, _w, 0.12, 0.16, 0.0, _dp, IRON)
	for q in 4:
		box((q % 2) * (_w - 0.04), 0.04 + (q % 2) * (_w - 0.04), 0.0, _h - 0.28, (q / 2) * (_dp - 0.04), 0.04 + (q / 2) * (_dp - 0.04), IRON, SIDES)
	for y: float in [0.16, _h - 0.28]:
		var x := 0.05
		while x + 0.26 < _w:
			thing("battery", {"class": int(x * 3.6) % 3, "cond": 100, "q": 1 if y < 0.5 else int(x * 11.0) % 3})
			soft(x, x + 0.25, y, y + 0.19, 0.10, _dp - 0.10, 0.012, _some([BLACK, BLACK, Color(0.30, 0.32, 0.34, K.PLASTIC / 255.0)]))
			soft(x, x + 0.25, y + 0.17, y + 0.20, 0.10, _dp - 0.10, 0.008, _some([_c("second"), RED, Color(0.16, 0.36, 0.60, K.PLASTIC / 255.0)]))
			detail(true)
			for s: float in [0.05, 0.20]:
				turned(x + s, _dp * 0.5, [Vector2(0.012, y + 0.20), Vector2(0.010, y + 0.222), Vector2(0.0, y + 0.222)], 7, IRON)
			if rng.randf() < 0.4:
				bar([Vector3(x + 0.05, y + 0.22, _dp * 0.5), Vector3(x + 0.10, y + 0.32, _dp * 0.4), Vector3(_w - 0.1, _h - 0.05, 0.1)] if y > 0.3 else [Vector3(x + 0.05, y + 0.22, _dp * 0.5), Vector3(x + 0.06, y + 0.26, _dp * 0.45)], 0.008, RED, 5)
			detail(false)
			done()
			x += 0.28


## Refills air conditioners.
func _vv_acbox() -> void:
	soft(0.03, _w - 0.03, 0.12, _h - 0.10, 0.03, _dp - 0.04, 0.05, _some([Color(0.16, 0.36, 0.60, K.PLASTIC / 255.0), RED, _c("main")]))
	for q in 2:
		inside(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.05 + q * (_w - 0.06), 0.13, 0.12)), func(): turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.13, 0.05), Vector2(0.0, 0.05)], 12, RUBBER))
	box(0.10, _w - 0.10, 0.0, 0.13, _dp - 0.14, _dp - 0.08, DARK_IRON)
	inside(Transform3D(Basis(Vector3.RIGHT, -0.6), Vector3(0, _h - 0.14, _dp - 0.05)), func():
		soft(0.05, _w - 0.05, 0.0, 0.30, -0.05, 0.0, 0.01, BLACK)
		for k in 2:
			_gauge(0.08 + k * (_w - 0.14) * 0.5, 0.06 + (k + 1) * (_w - 0.14) * 0.5, 0.05, 0.05 + (_w - 0.18) * 0.5, 0.002))
	detail(true)
	for k in 2:
		bar([Vector3(0.12 + k * 0.1, _h * 0.7, _dp - 0.03), Vector3(0.10 + k * 0.1, _h * 0.35, _dp + 0.01), Vector3(0.20 + k * 0.1, _h * 0.30, _dp + 0.01), Vector3(0.24 + k * 0.1, _h * 0.65, _dp - 0.02)], 0.010, [RED, Color(0.16, 0.36, 0.70, K.PLASTIC / 255.0)][k], 5)
	detail(false)


## Catalytic converters. Nobody knows where they come from.
func _vv_converters() -> void:
	box(0.0, _w, 0.0, 0.40, 0.0, _dp, Color(0.62, 0.48, 0.32, K.PINE / 255.0), SIDES)
	flat(0.0, _w, 0.0, _dp, 0.34, BLACK)
	for k in 14:
		var p := Vector3(rng.randf_range(0.16, _w - 0.16), 0.36 + (k / 5) * 0.09, rng.randf_range(0.14, _dp - 0.14))
		thing("catalytic_converter")
		inside(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.BACK, PI * 0.5 + rng.randf_range(-0.2, 0.2)), p), func():
			turned(0.0, 0.0, [Vector2(0.026, -0.20), Vector2(0.028, -0.13), Vector2(0.075, -0.09), Vector2(0.075, 0.09), Vector2(0.028, 0.13), Vector2(0.026, 0.20)], 8, _some([RUST, IRON, RUST]), 1.2, 0.8))
		done()
	detail(true)
	box(_w * 0.5 - 0.24, _w * 0.5 + 0.24, 0.10, 0.28, _dp, _dp + 0.006, IVORY_V)
	strip(_w * 0.5 - 0.22, _w * 0.5 + 0.22, 0.13, 0.25, _dp + 0.008, K.FS_OUT if shop == 1 else K.VV_OUT, 0)
	detail(false)


## Car radios, still with their wires.
func _vv_radios() -> void:
	box(0.0, _w, 0.0, _h - 0.02, 0.0, _dp, KRAFT, SIDES)
	flat(0.0, _w, 0.0, _dp, _h - 0.10, BLACK)
	for k in 7:
		thing("car_radio")
		inside(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.5, 0.5)), Vector3(rng.randf_range(0.14, _w - 0.14), _h - 0.05, rng.randf_range(0.12, _dp - 0.12))), func():
			box(-0.09, 0.09, 0.0, 0.05, -0.07, 0.07, IRON)
			box(-0.09, 0.09, 0.0, 0.05, 0.07, 0.085, BLACK)
			box(-0.05, 0.05, 0.02, 0.04, 0.085, 0.087, Color(0.25, 0.75, 0.55, K.ENAMEL / 255.0)))
		done()


# ------------------------------------------------------------------ body work

## Doors, hoods and bumpers waiting for a car that wants them.
func _vv_panels() -> void:
	for x: float in [0.03, _w - 0.07]:
		for z: float in [0.03, _dp - 0.07]:
			box(x, x + 0.04, 0.0, _h, z, z + 0.04, _c("second"), SIDES | TOP)
	for y: float in [0.10, _h - 0.05]:
		for z: float in [0.03, _dp - 0.07]:
			box(0.03, _w - 0.03, y, y + 0.04, z, z + 0.04, _c("second"))
	var x := 0.14
	while x < _w - 0.16:
		var c := Color(_some(CAR_PAINTS + [Color(0.52, 0.53, 0.54)]), K.ENAMEL / 255.0)
		var h := rng.randf_range(0.62, 0.78)
		var d := _dp - 0.10
		if rng.randf() < 0.6:            # a door, on edge
			soft(x, x + 0.09, 0.15, 0.15 + h, 0.05, d, 0.03, c)
			bar([Vector3(x + 0.045, 0.13 + h, 0.10), Vector3(x + 0.05, 0.52 + h, d * 0.42), Vector3(x + 0.05, 0.54 + h, d - 0.10), Vector3(x + 0.045, 0.13 + h, d - 0.04)], 0.018, c, 5)
			quad(Vector3(x + 0.045, 0.15 + h, 0.12), Vector3(x + 0.045, 0.15 + h, d - 0.05), Vector3(x + 0.045, 0.52 + h, d - 0.10), Vector3(x + 0.045, 0.50 + h, d * 0.42), Vector3.RIGHT, DARK_GLASS, Vector2.ZERO, Vector2(1, 0), Vector2(1, 0.4), Vector2(0.4, 0.4))
		else:                            # a hood
			soft(x + 0.02, x + 0.06, 0.15, minf(1.25, _h - 0.1), 0.05, d, 0.02, c)
		x += 0.17


func _vv_bumpers() -> void:
	for x: float in [0.25, _w - 0.30]:
		box(x, x + 0.05, 0.0, _h, 0.0, 0.05, IRON, SIDES | TOP)
		box(x, x + 0.05, 0.0, 0.04, 0.0, _dp, IRON)
	for k in int((_h - 0.2) / 0.36):
		var y := 0.24 + k * 0.36
		var c := Color(_some(CAR_PAINTS), K.PLASTIC / 255.0)
		for x: float in [0.25, _w - 0.30]:
			box(x, x + 0.05, y - 0.04, y, 0.05, _dp - 0.06, IRON)
		soft(0.10, _w - 0.10, y, y + 0.22, _dp * 0.42, _dp - 0.05, 0.06, c)
		for s: float in [0.0, _w - 0.16]:
			soft(s, s + 0.16, y, y + 0.22, 0.10, _dp - 0.12, 0.06, c)


## Where colors are mixed until they are nearly the right one.
func _vv_mixing() -> void:
	box(0.0, _w, 0.05, 0.88, 0.02, _dp - 0.04, Color(0.62, 0.64, 0.66, K.BRUSHED / 255.0), ALL & ~TOP)
	for k in 3:
		soft(0.03 + k * _w / 3.0, (k + 1) * _w / 3.0 - 0.03, 0.10, 0.82, _dp - 0.045, _dp - 0.02, 0.01, Color(0.70, 0.72, 0.74, K.BRUSHED / 255.0))
	soft(-0.01, _w + 0.01, 0.88, 0.92, 0.0, _dp, 0.01, STEEL)
	for k in 2:
		var y := 1.24 + k * 0.32
		box(0.0, _w, y, y + 0.02, 0.0, 0.22, STEEL)
		var x := 0.08
		while x < _w - 0.06:
			thing("paint_can")
			turned(x, 0.12, [Vector2(0.055, y + 0.02), Vector2(0.055, y + 0.20), Vector2(0.045, y + 0.21), Vector2(0.0, y + 0.21)], 9, Color(0.72, 0.74, 0.76, K.STEEL / 255.0))
			turned(x, 0.12, [Vector2(0.057, y + 0.07), Vector2(0.057, y + 0.16)], 9, Color(_some(CAR_PAINTS + TOYS), K.ENAMEL / 255.0))
			done()
			x += 0.13
	for x: float in [0.0, _w - 0.02]:
		box(x, x + 0.02, 0.92, _h, 0.0, 0.22, STEEL)
	detail(true)
	soft(_w * 0.5 - 0.13, _w * 0.5 + 0.13, 0.92, 0.97, _dp * 0.45, _dp * 0.45 + 0.24, 0.01, BLACK)            # scales
	turned(_w * 0.5, _dp * 0.45 + 0.12, [Vector2(0.06, 0.97), Vector2(0.065, 1.09), Vector2(0.06, 1.09), Vector2(0.0, 1.06)], 10, Color(_some(CAR_PAINTS), K.ENAMEL / 255.0))
	for k in 3:
		_spraygun(_w * 0.72 + k * 0.10, 0.92, _dp * 0.6)
	for k in 9:                          # what dripped
		var x := rng.randf_range(0.1, _w - 0.1)
		var z := rng.randf_range(0.28, _dp - 0.05)
		turned(x, z, [Vector2(rng.randf_range(0.015, 0.05), 0.921), Vector2(0.0, 0.922)], 8, Color(_some(TOYS), K.ENAMEL / 255.0))
	detail(false)


func _spraygun(x: float, y: float, z: float) -> void:
	thing("spray_gun")
	rod(Vector3(x, y + 0.02, z), Vector3(x, y + 0.12, z + 0.02), 0.013, CHROME_, 6)
	rod(Vector3(x, y + 0.12, z - 0.05), Vector3(x, y + 0.12, z + 0.07), 0.016, CHROME_, 7)
	turned(x, z + 0.02, [Vector2(0.015, y + 0.135), Vector2(0.035, y + 0.15), Vector2(0.038, y + 0.23), Vector2(0.0, y + 0.235)], 9, _some([Color(0.75, 0.77, 0.80, K.ENAMEL / 255.0), RED]))
	done()


## Rolls of paper and tape on a stand.
func _vv_masking() -> void:
	for x: float in [0.03, _w - 0.06]:
		box(x, x + 0.03, 0.05, _h, _dp * 0.5 - 0.02, _dp * 0.5 + 0.02, IRON, SIDES | TOP)
		box(x, x + 0.03, 0.05, 0.09, 0.0, _dp, IRON)
	for k in 3:
		var y := 0.35 + k * (_h - 0.45) / 2.6
		inside(Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0.08, y, _dp * 0.5)), func(): turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(0.10, 0.0), Vector2(0.10, _w - 0.16), Vector2(0.0, _w - 0.16)], 12, KRAFT if k != 1 else Color(0.86, 0.90, 0.92, K.PLASTIC / 255.0)))
		quad(Vector3(0.08, y - 0.28, _dp * 0.5 + 0.10), Vector3(_w - 0.08, y - 0.28, _dp * 0.5 + 0.10), Vector3(_w - 0.08, y, _dp * 0.5 + 0.10), Vector3(0.08, y, _dp * 0.5 + 0.10), Vector3.BACK, KRAFT if k != 1 else Color(0.86, 0.90, 0.92, K.PLASTIC / 255.0), Vector2.ZERO, Vector2(1, 0), Vector2(1, 0.3), Vector2(0, 0.3))


## A wall of light in the paint booth.
func _vv_boothlight() -> void:
	box(0.0, _w, 0.0, _h, 0.0, _dp, WHITE)
	var n := maxi(1, roundi(_w / 0.32))
	for k in n:
		var x := _w * (k + 0.5) / n
		front(x - 0.05, x + 0.05, 0.05, _h - 0.05, _dp + 0.001, LAMP)


## Where the booth breathes out.
func _vv_boothfilter() -> void:
	box(0.0, _w, 0.0, _h, 0.0, _dp - 0.03, IRON)
	var n := maxi(1, roundi(_w / 0.55))
	var m := maxi(1, roundi(_h / 0.55))
	for i in n:
		for j in m:
			box(_w * i / n + 0.02, _w * (i + 1) / n - 0.02, _h * j / m + 0.02, _h * (j + 1) / m - 0.02, _dp - 0.03, _dp, Color(0.80, 0.82, 0.74, K.QUILT / 255.0).lerp(Color(TOYS[(i + j) % 6], K.QUILT / 255.0), rng.randf() * 0.25))


# ------------------------------------------------------------------ on the walls

func _vv_board() -> void:
	box(0.0, _w, 0.0, _h, 0.0, 0.02, [Color(0.80, 0.79, 0.75, K.PERFORATED / 255.0), Color(0.34, 0.38, 0.44, K.PERFORATED / 255.0), Color(0.62, 0.30, 0.14, K.PERFORATED / 255.0)][rng.randi() % 3])
	for e: Array in [[0.0, _w, 0.0, 0.025], [0.0, _w, _h - 0.025, _h], [0.0, 0.025, 0.025, _h - 0.025], [_w - 0.025, _w, 0.025, _h - 0.025]]:
		box(e[0], e[1], e[2], e[3], 0.0, 0.028, DARK_IRON)
	_tool_wall(0.03, _w - 0.03, 0.03, _h - 0.03, 0.022)


func _vv_belts() -> void:
	box(0.0, _w, 0.0, _h, 0.0, 0.015, Color(0.78, 0.77, 0.73, K.PERFORATED / 255.0))
	_belts(0.02, _w - 0.05, _h - 0.05, _h - 0.12)


## Hubcaps, by the wallful.
func _vv_hubcaps() -> void:
	var n := maxi(1, int(_w / 0.44))
	var m := maxi(1, int(_h / 0.44))
	for i in n:
		for j in m:
			if rng.randf() < 0.88:
				var x := _w * (i + 0.5) / n + rng.randf_range(-0.02, 0.02)
				var y := _h * (j + 0.5) / m + rng.randf_range(-0.02, 0.02)
				var c: Color = _some([CHROME_, STEEL, Color(0.55, 0.57, 0.60, K.STEEL / 255.0), RUST])
				thing("hubcap")
				inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, rng.randf() * TAU), Vector3(x, y, 0.0)), func():
					turned(0.0, 0.0, [Vector2(0.20, 0.0), Vector2(0.19, 0.03), Vector2(0.11, 0.045), Vector2(0.09, 0.03), Vector2(0.05, 0.05), Vector2(0.0, 0.055)], 14, c)
					for k in 6:
						var a := TAU * k / 6.0
						box(cos(a) * 0.15 - 0.012, cos(a) * 0.15 + 0.012, 0.036, 0.040, sin(a) * 0.15 - 0.012, sin(a) * 0.15 + 0.012, BLACK, TOP))
				done()


func _vv_plates() -> void:
	var n := maxi(1, int(_w / 0.33))
	var m := maxi(1, int(_h / 0.18))
	for i in n:
		for j in m:
			if rng.randf() < 0.85:
				var x := _w * (i + 0.5) / n
				var y := _h * (j + 0.5) / m
				inside(Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.07, 0.07)), Vector3(x, y, 0.004 + 0.003 * (i % 2))), func():
					_plate())


## A hose on a reel under the ceiling.
func _vv_reel() -> void:
	box(_w * 0.5 - 0.08, _w * 0.5 + 0.08, 0.05, _h, 0.0, 0.03, DARK_IRON)
	inside(Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0.06, _h * 0.5, 0.21)), func():
		turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(0.20, 0.0), Vector2(0.20, 0.015), Vector2(0.14, 0.015), Vector2(0.14, _w - 0.14), Vector2(0.20, _w - 0.14), Vector2(0.20, _w - 0.12), Vector2(0.0, _w - 0.12)], 16, _c("second"))
		turned(0.0, 0.0, [Vector2(0.17, 0.02), Vector2(0.17, _w - 0.145)], 14, _some([RED, BLACK, Color(0.16, 0.36, 0.70, K.PLASTIC / 255.0)])))
	rod(Vector3(_w * 0.5, _h * 0.4, 0.37), Vector3(_w * 0.5, -0.75, 0.36), 0.012, BLACK, 6)
	turned(_w * 0.5, 0.36, [Vector2(0.018, -0.88), Vector2(0.018, -0.75)], 7, CHROME_)


func _vv_prices() -> void:
	box(0.0, _w, 0.0, _h, 0.0, _dp - 0.005, _c("main"))
	print_front(0.03, _w - 0.03, 0.03, _h - 0.03, _dp, print_of(K.VV_PRICES if shop == 0 else K.FS_PRICES))


func _vv_poster() -> void:
	box(0.0, _w, 0.0, _h, 0.0, 0.008, BLACK)
	quarter(0.01, _w - 0.01, 0.01, _h - 0.01, 0.009, K.VV_POSTERS, shop * 2 + rng.randi() % 2)


func _vv_name() -> void:
	box(0.0, _w, 0.0, _h, 0.0, _dp - 0.004, _c("second"))
	brand_sign(0.02, _w - 0.02, 0.02, _h - 0.02, _dp)


func _vv_emblem() -> void:
	box(0.0, _w, 0.0, _h, 0.0, _dp - 0.004, _c("second"))
	emblem(0.02, _w - 0.02, 0.02, _h - 0.02, _dp)


## A line on a plate: no customers in the bay, office, restroom, please wait.
func _vv_sign() -> void:
	box(0.0, _w, 0.0, _h, 0.0, 0.01, RED)
	line(0.012, _w - 0.012, 0.012, _h - 0.012, 0.012, int(_l.get("row", 0)))


## A heater hung under the ceiling.
func _vv_heater() -> void:
	soft(0.0, _w, 0.0, _h, 0.04, _dp, 0.03, Color(0.60, 0.58, 0.52, K.PAINT / 255.0))
	front(0.05, _w - 0.05, 0.05, _h - 0.05, _dp + 0.002, Color(0.40, 0.39, 0.36, K.LOUVER / 255.0))
	bar([Vector3(_w * 0.5, _h, _dp * 0.5), Vector3(_w * 0.5, _h + 0.25, _dp * 0.5), Vector3(_w * 0.5, _h + 0.25, 0.0)], 0.05, Color(0.65, 0.67, 0.68, K.GALVANIZED / 255.0), 8)


func _vv_wallcab() -> void:
	var c := Color(_some(BOX_PAINTS), K.ENAMEL / 255.0)
	soft(0.0, _w, 0.0, _h, 0.0, _dp - 0.02, 0.01, c)
	for k in 2:
		soft(_w * 0.5 * k + 0.012, _w * 0.5 * (k + 1) - 0.012, 0.02, _h - 0.02, _dp - 0.022, _dp - 0.004, 0.008, c.lightened(0.05))
	detail(true)
	for s: float in [-0.05, 0.05]:
		box(_w * 0.5 + s - 0.01, _w * 0.5 + s + 0.01, _h * 0.35, _h * 0.6, _dp - 0.004, _dp + 0.014, CHROME_)
	detail(false)


# ------------------------------------------------------------------ for customers

## The counter: drawers and a till on their side, a front in the shop's colors on yours.
func _vv_counter() -> void:
	var z1 := _dp - 0.05
	box(0.0, _w, 0.08, _h - 0.05, 0.03, z1, _c("main"), ALL & ~TOP)
	box(0.0, _w, 0.0, 0.08, 0.06, z1 - 0.05, BLACK, SIDES)
	box(0.0, _w, 0.70, 0.78, z1, z1 + 0.008, _c("second"), ALL & ~BACK)
	soft(0.0, _w, _h - 0.05, _h, 0.0, _dp, 0.012, _some([Color(0.46, 0.47, 0.50, K.FORMICA / 255.0), Color(0.62, 0.48, 0.33, K.OAK / 255.0)]) if not _l.has("top_c") else _l.top_c)
	var parts: Array = _opt("parts", [])
	_container(parts[0], 0.6, AABB(Vector3.ZERO, Vector3(_w, _h, _dp)))
	_container(parts[1], 0.4, AABB(Vector3(0.04, _h, 0.04), Vector3(_w - 0.08, 0.40, _dp - 0.08)))
	emblem(_w * 0.5 - 0.24, _w * 0.5 + 0.24, 0.16, 0.64, z1 + 0.004)
	if _d.get("till", false):
		var x := _w * 0.5
		box(x - 0.05, x + 0.05, _h, _h + 0.14, 0.22, 0.28, BLACK)
		soft(x - 0.24, x + 0.24, _h + 0.10, _h + 0.42, 0.24, 0.28, 0.012, BLACK)
		inside(Transform3D(Basis(Vector3.UP, PI), Vector3(x, _h + 0.12, 0.238)), func(): quarter(-0.21, 0.21, 0.0, 0.28, 0.0, K.VV_BITS, 2))
		detail(true)
		soft(x - 0.20, x + 0.20, _h, _h + 0.02, 0.04, 0.18, 0.006, BLACK)
		soft(x + 0.33, x + 0.43, _h, _h + 0.05, _dp - 0.24, _dp - 0.09, 0.010, DARK_IRON)
		turned(x - 0.42, _dp - 0.16, [Vector2(0.045, _h), Vector2(0.045, _h + 0.015), Vector2(0.03, _h + 0.045), Vector2(0.012, _h + 0.055), Vector2(0.0, _h + 0.065)], 10, CHROME_)     # ring for service, in vain
		detail(false)
	else:
		# Oil on offer.
		box(0.08, _w - 0.08, _h, _h + 0.03, 0.10, _dp - 0.12, _c("second"))
		row_of(0.10, _w - 0.10, _h + 0.03, _h + 0.33, _dp - 0.14, K.G_OIL)
		row_of(0.10, _w - 0.10, _h + 0.03, _h + 0.33, _dp - 0.26, K.G_OIL)


## Everybody's keys, on hooks with numbers.
func _vv_keys() -> void:
	box(0.0, _w, 0.0, _h, 0.0, 0.025, Color(0.58, 0.42, 0.27, K.OAK / 255.0))
	detail(true)
	for r in int(_h / 0.13):
		for k in int(_w / 0.075):
			var x := 0.05 + k * 0.075
			var y := _h - 0.05 - r * 0.13
			rod(Vector3(x, y, 0.025), Vector3(x, y + 0.008, 0.05), 0.003, CHROME_, 4)
			if rng.randf() < 0.6:
				thing("old_car_key")
				box(x - 0.012, x + 0.012, y - 0.035, y - 0.005, 0.040, 0.046, Color(_some(TOYS), K.PLASTIC / 255.0))
				box(x - 0.005, x + 0.005, y - 0.075, y - 0.03, 0.041, 0.045, CHROME_)
				done()
	detail(false)


## Coffee from this morning. Which morning, nobody asks.
func _vv_coffee() -> void:
	box(0.0, _w, 0.06, _h - 0.03, 0.0, _dp - 0.03, _c("light"), ALL & ~TOP)
	for k in 2:
		soft(0.02 + k * _w * 0.5, (k + 1) * _w * 0.5 - 0.02, 0.10, _h - 0.06, _dp - 0.032, _dp - 0.012, 0.008, _c("main"))
	soft(-0.01, _w + 0.01, _h - 0.03, _h, 0.0, _dp, 0.01, Color(0.46, 0.47, 0.50, K.FORMICA / 255.0))
	soft(0.10, 0.34, _h, _h + 0.36, 0.08, 0.34, 0.02, BLACK)
	turned(0.22, 0.30, [Vector2(0.06, _h + 0.03), Vector2(0.075, _h + 0.08), Vector2(0.06, _h + 0.16), Vector2(0.0, _h + 0.16)], 10, Color(0.20, 0.10, 0.05, K.ENAMEL / 255.0))
	detail(true)
	for k in 3:
		turned(0.46 + k * 0.09, 0.18, [Vector2(0.032, _h), Vector2(0.040, _h + 0.11 + k * 0.03), Vector2(0.0, _h + 0.11 + k * 0.03)], 9, _c("second") if k != 1 else WHITE)
	soft(_w - 0.30, _w - 0.06, _h, _h + 0.06, 0.12, 0.34, 0.01, KRAFT)
	for k in 4:
		turned(_w - 0.24 + (k % 2) * 0.10, 0.18 + (k / 2) * 0.09, [Vector2(0.040, _h + 0.05), Vector2(0.040, _h + 0.075), Vector2(0.015, _h + 0.080), Vector2(0.012, _h + 0.06)], 9, [BUN, Color(0.36, 0.20, 0.12, K.PLASTIC / 255.0)][k % 2])
	detail(false)


## Two gumball machines on a stand.
func _vv_gumballs() -> void:
	for k in 2:
		var x := _w * (0.27 + 0.46 * k)
		rod(Vector3(x, 0.0, _dp * 0.5), Vector3(x, 0.72, _dp * 0.5), 0.03, DARK_IRON, 8)
		soft(x - 0.11, x + 0.11, 0.72, 0.94, _dp * 0.5 - 0.11, _dp * 0.5 + 0.11, 0.02, _c("second") if k == 0 else RED)
		turned(x, _dp * 0.5, [Vector2(0.09, 0.94), Vector2(0.125, 1.02), Vector2(0.125, 1.10), Vector2(0.08, _h - 0.05)], 12, Color(1, 1, 1, K.MF_BALLS / 255.0))
		turned(x, _dp * 0.5, [Vector2(0.09, _h - 0.06), Vector2(0.09, _h - 0.02), Vector2(0.0, _h)], 12, RED)
	turned(_w * 0.5, _dp * 0.5, [Vector2(minf(_w, _dp) * 0.5, 0.0), Vector2(minf(_w, _dp) * 0.48, 0.05), Vector2(0.0, 0.06)], 14, DARK_IRON)


## A table made of a tire, with magazines from when these cars were new.
func _vv_tiretable() -> void:
	var r := minf(_w, _dp) * 0.5
	flat_tire(_w * 0.5, 0.0, _dp * 0.5, r * 0.96, _h - 0.02, false)
	turned(_w * 0.5, _dp * 0.5, [Vector2(r, _h - 0.02), Vector2(r, _h), Vector2(0.0, _h)], 18, Color(0.55, 0.66, 0.68, K.ENAMEL / 255.0))
	detail(true)
	for k in 3:
		inside(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(_w * 0.5 + rng.randf_range(-0.1, 0.1), _h + 0.004 * k, _dp * 0.5 + rng.randf_range(-0.1, 0.1))), func(): print_top(-0.11, 0.11, -0.14, 0.14, 0.004, print_of(K.MAGAZINES)))
	detail(false)


## New tires on show, each with its sticker.
func _vv_tireshow() -> void:
	box(0.0, _w, 0.0, 0.12, 0.0, _dp, _c("main"))
	box(0.0, _w, 0.12, _h, 0.0, 0.03, _c("light"))
	var n := maxi(1, int(_w / 0.72))
	var m := maxi(1, int((_h - 0.12) / 0.72))
	for i in n:
		for j in m:
			var x := _w * (i + 0.5) / n
			var y := 0.12 + (_h - 0.12) * (j + 0.5) / m
			thing("tire", {"class": (i + j) % 3, "cond": 100, "q": [1, 2, 0, 1][(i + j * 2) % 4]})
			inside(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(x, y, 0.15)), func(): wheel(Vector3.ZERO, 0.32, 0.20, (i + j) % 2 == 0))
			done()
			detail(true)
			box(x - 0.11, x + 0.11, y - 0.36, y - 0.29, 0.24, 0.25, _c("second"))
			detail(false)
