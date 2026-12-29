class_name CarMaker
extends RefCounted
## Models of cars, made in code from the numbers in CarCatalog.SHAPES: plain flat faces, no textures, matte.
## There is one mesh for a kind, in every color and in every state: each corner knows which part it belongs to, and
## car.gdshader leaves out the parts that are missing, dents what was hit and paints the rest (see CarState.look()).
##   CUSTOM0.rgb  a color of its own (for paint: how light)     CUSTOM0.a * 15  what it is made of
##   UV2.x        the part                                      surface 0 solid, surface 1 glass (near model only)
## Forward is -Z, the origin is on the street in the middle between the bumpers. Safe on worker threads.

enum { PAINT, SOLID, LAMP, TAIL, LINE, BLINK, GLOW, INDOORS }   ## what it is made of
enum { NONE, HOOD, TRUNK, DOOR_FL, DOOR_FR, DOOR_RL, DOOR_RR, WINDSHIELD, BACK_GLASS, WIN_FL, WIN_FR, WIN_RL, WIN_RR,
	HEAD_L, HEAD_R, TAIL_L, TAIL_R, TIRE_FL, TIRE_FR, TIRE_RL, TIRE_RR, STEERING }

const BLACK := Color(0.105, 0.105, 0.11)
const TRIM := Color(0.155, 0.155, 0.16)
const CHROME := Color(0.56, 0.57, 0.58)
const STEEL := Color(0.34, 0.35, 0.36)
const UNDER := Color(0.12, 0.115, 0.11)
const TYRE := Color(0.125, 0.125, 0.13)
const GLASS := Color(0.11, 0.135, 0.155)
const CABINS := [Color(0.27, 0.25, 0.23), Color(0.21, 0.22, 0.25), Color(0.33, 0.28, 0.22), Color(0.17, 0.17, 0.18)]
const WOOD := Color(0.36, 0.23, 0.12)
const LENS := Color(0.78, 0.80, 0.78)
const RED := Color(0.45, 0.05, 0.05)
const AMBER := Color(0.72, 0.36, 0.06)
const GOLD := Color(0.62, 0.47, 0.17)

const RAIL := 0.90                   ## the glass of the side windows ends here, between belt (0) and roof (1)
const DEEP := 0.075                  ## how thick the doors are
const TWIN := 0.27                   ## trucks have two wheels on each side in the back, so far apart
const TILE := 0.05                   ## foot of the side glass, same scale as RAIL
const FONT := {"A": 0x2BED, "B": 0x6BAE, "C": 0x3923, "D": 0x6B6E, "E": 0x79A7, "F": 0x79A4, "G": 0x396B, "H": 0x5BED, "I": 0x7497, "J": 0x126A, "K": 0x5BAD,
	"L": 0x4927, "M": 0x5FED, "N": 0x6B6D, "O": 0x2B6A, "P": 0x6BA4, "Q": 0x2B73, "R": 0x6BAD, "S": 0x388E, "T": 0x7492, "U": 0x5B6F, "V": 0x5B6A, "W": 0x5BFD,
	"X": 0x5AAD, "Y": 0x5A92, "Z": 0x72A7, "0": 0x7B6F, "1": 0x2C97, "2": 0x62A7, "3": 0x628E, "4": 0x5BC9, "5": 0x79AE, "6": 0x39EF, "7": 0x7292, "8": 0x7BEF, "9": 0x7BCE, "-": 0x01C0, ".": 0x0002, "'": 0x2400}
## Makes with a round sign and its color. All others that show one wear Chevrolame's bow tie.
const SIGNS := {"GMSick": Color(0.62, 0.06, 0.06), "Puick": Color(0.10, 0.16, 0.42), "Cadaverlac": Color(0.05, 0.05, 0.06), "Toyoyo": Color(0.62, 0.05, 0.06), "Hondon't": Color(0.62, 0.05, 0.06), "Missan": Color(0.09, 0.09, 0.10),
	"Hyundie": Color(0.08, 0.17, 0.42), "Killa": Color(0.62, 0.05, 0.06), "Volkswreck": Color(0.08, 0.20, 0.50), "Subarude": Color(0.08, 0.17, 0.48), "Mazdumb": Color(0.09, 0.09, 0.10),
	"BMWhy": Color(0.12, 0.35, 0.70), "Mercedeath-Bends": Color(0.09, 0.09, 0.10), "Porschlub": Color(0.75, 0.55, 0.10), "Land": Color(0.05, 0.24, 0.12)}
const PLATES := {"fiasco": "OH N0", "crapalier": "LEMON", "grand_scam": "SC4M", "lesobber": "N0T ME", "devile": "HE11", "roadmonster": "BUS M0M", "rustang": "RU5T", "corrodette": "MID1IFE",
	"exploder": "B00M", "scarokee": "SC4RED", "deranger": "NUTS", "f_minus": "D MINUS", "ramshackle": "HEMI1SH", "scaravan": "6 KIDS", "econo_lie": "FREE", "police": "D0NUT", "trooper": "TICKET",
	"taxi": "TIPS", "ambulance": "0UCH", "upset": "LATE", "fedup": "LATER",
	"silveradont": "MY BED", "silveradont_wt": "W0RK", "tahoax": "H0AX", "slumburban": "2 MPG", "trailblunder": "WR0NG", "less_10": "LESS", "scamaro": "SCAM", "impaler": "DRAC", "malibooze": "HICCUP",
	"disastro": "0H DEAR", "discharger": "N0 JUMP", "unchallenged": "B0RED", "magnumb": "NUMB", "wiper": "SQUEAK", "durangone": "G0NE", "dakoma": "ZZZZ", "peon": "SERF", "tepid": "MEH", "sheriff": "C0UNTY",
	"fire_pumper": "H0T", "fire_ladder": "UPPITY", "fire_tanker": "S0AKED", "fire_rescue": "ST0P DR0P", "fire_brush": "SM0KEY",
	"u_howl": "0W 0W 0W", "u_howl_big": "AW00", "penskunk": "PEW", "allmart_truck": "CHEAP", "weijer_truck": "W0NKY", "blunder": "STALE", "postal": "L0ST", "scamazon": "2 DAYS", "poomaster": "N0 2",
	"bumvee": "SH00T", "bumvee_gun": "PEW PEW", "bumvee_cargo": "SURPLUS", "bumvee_camper": "H0ME", "oshgosh": "BIB 0N", "blast_buggy": "KAB00M", "bummer": "3 MPG",
	"nevermore": "CAW CAW", "yuckon": "EW", "escalate": "HOLD ME", "scamry": "BEIGE", "corolled": "200K", "tacoma_tose": "ZZZ", "civic_doody": "PLOP", "discord": "MODS", "cr_vomit": "BLEH",
	"altercation": "SQU4RE", "rogue_state": "N0 LAW", "elantrash": "RAC00N", "sonotta": "ME", "soulless": "666", "sorrynto": "MY BAD", "jettison": "ABAND0N", "rabid": "WOOF", "outburst": "AAARGH",
	"forlorner": "ALONE", "mazdumb3": "DUH", "me_ouch_a": "0UCH", "bmwhy": "Y ME", "mercedeath": "RIP", "porschlub": "MID L1FE", "land_roller": "TOW ME"}

static var _built := {}              ## kind -> {"near", "far", "wheel": ArrayMesh, "arrays"}
static var _lock := Mutex.new()

var kind := ""
var s := {}                          ## the shape
var look := {}
var L := 0.0                         ## how long the body is: only the cab of a truck
var zero := 0.0                      ## the middle of the whole car, from the front bumper
var hw := 0.0                        ## half as wide as the car
var low := 0.0
var high := 0.0                      ## of the cabin
var crease := 0.0
var roof_w := 0.0                    ## half
var b0 := 0.0                        ## the bumpers, from here
var b1 := 0.0                        ## to here
var cabin := Color.WHITE
var two := false                     ## the lower half has a second color
var part := NONE
var _to_glass := false
var _indoors := false
var _a := [Pile.new(), Pile.new()]


## Corners of one surface.
class Pile:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedByteArray()
	var uv2 := PackedVector2Array()


## The meshes of a kind: made the first time, by whoever asks first.
static func of(kind_: String) -> Dictionary:
	_lock.lock()
	var have: Dictionary = _built.get(kind_, {})
	_lock.unlock()
	if not have.is_empty():
		return have
	var m := CarMaker.new()
	m._take(kind_)
	m._near()
	var near := m._a
	have = {"near": _mesh(near), "arrays": near[0], "glass": near[1]}
	m = CarMaker.new()
	m._take(kind_)
	m._far()
	have["far"] = _mesh(m._a)
	# What casts the shadow of the near model: the far one, a little smaller, so that it stays inside.
	var shade := Pile.new()
	var solid: Pile = m._a[0]
	shade.n = solid.n
	shade.c = solid.c
	shade.uv2 = solid.uv2
	var roomy: bool = m.s.has("cargo")
	for v in solid.v:
		if roomy:
			# What lies in the back has to be in the shade up to the walls.
			shade.v.append(Vector3(v.x * 0.975, (v.y - 0.3) * 0.985 + 0.3, v.z * 0.994))
		else:
			shade.v.append(Vector3(v.x * 0.86, (v.y - 0.3) * 0.89 + 0.3, v.z * 0.95))
	have["shade"] = _mesh([shade])
	m = CarMaker.new()
	m._take(kind_)
	m.part = NONE
	m._wheel(Vector3.ZERO, 1.0)
	have["wheel"] = _mesh(m._a)
	_lock.lock()
	_built[kind_] = have
	_lock.unlock()
	return have


static func is_built(kind_: String) -> bool:
	_lock.lock()
	var yes := _built.has(kind_)
	_lock.unlock()
	return yes


## One part of the near model on its own, with its hinge at the origin: for doors, hoods and trunk lids that stand open.
## half_: only what is on the left (-1) or the right (1), for doors with two leaves.
static func piece(kind_: String, which: Array, hinge: Vector3, half_ := 0.0) -> ArrayMesh:
	var have := of(kind_)
	var out := [Pile.new(), Pile.new()]
	for k in 2:
		var from: Pile = have.arrays if k == 0 else have.glass
		var to: Pile = out[k]
		for i in range(0, from.v.size(), 3):
			if int(from.uv2[i].x + 0.5) in which and (half_ == 0.0 or (from.v[i].x + from.v[i + 1].x + from.v[i + 2].x) * half_ > 0.0):
				for q in 3:
					to.v.append(from.v[i + q] - hinge)
					to.n.append(from.n[i + q])
					to.uv2.append(Vector2.ZERO)
				to.c.append_array(from.c.slice(i * 4, i * 4 + 12))
	return _mesh(out)


static func _mesh(piles: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for p: Pile in piles:
		if p.v.is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = p.v
		arr[Mesh.ARRAY_NORMAL] = p.n
		arr[Mesh.ARRAY_TEX_UV2] = p.uv2
		arr[Mesh.ARRAY_CUSTOM0] = p.c
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return mesh


func _take(kind_: String) -> void:
	kind = kind_
	s = CarCatalog.shape(kind_)
	look = CarCatalog.ALL[kind_].look
	L = s.get("cab", s.long)
	zero = float(s.long) * 0.5
	hw = float(s.get("cab_wide", s.wide)) * 0.5
	low = s.low
	high = s.get("head", s.high)
	crease = low + (float(s.cowl) - low) * 0.56
	roof_w = hw - (float(s.lean) if s.has("lean") else 0.10 if form_is("van") else 0.17 if s.has("square") or form_is("wagon") or form_is("pickup") else 0.235)
	b0 = low + 0.06
	b1 = minf(low + 0.30, float(s.nose) - 0.24)
	cabin = CABINS[absi(hash(kind_)) % CABINS.size()]
	two = look.has("two")


# ------------------------------------------------------------------ building blocks

func _v(x: float, y: float, at: float) -> Vector3:
	return Vector3(x, y, at - zero)


func tri(a: Vector3, b: Vector3, c: Vector3, out: Vector3, mat: int, col: Color) -> void:
	var n := (c - a).cross(b - a)
	if n.length_squared() < 1e-12:
		return
	n = n.normalized()
	if _indoors and mat == SOLID:
		mat = INDOORS
	var p: Pile = _a[1 if _to_glass else 0]
	p.v.append(a)
	if n.dot(out) >= 0.0:
		p.v.append(b)
		p.v.append(c)
	else:
		n = -n
		p.v.append(c)
		p.v.append(b)
	var bytes := [roundi(clampf(col.r, 0.0, 1.0) * 255.0), roundi(clampf(col.g, 0.0, 1.0) * 255.0), roundi(clampf(col.b, 0.0, 1.0) * 255.0), mat * 17]
	for _i in 3:
		p.n.append(n)
		p.uv2.append(Vector2(part, 0.0))
		for e: int in bytes:
			p.c.append(e)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, mat: int, col: Color) -> void:
	tri(a, b, c, out, mat, col)
	tri(a, c, d, out, mat, col)


func box(x0: float, x1: float, y0: float, y1: float, s0: float, s1: float, mat: int, col: Color, turn := Transform3D.IDENTITY) -> void:
	var p := []
	for k in 8:
		p.append(turn * _v(x1 if k & 1 else x0, y1 if k & 2 else y0, s1 if k & 4 else s0))
	var mid: Vector3 = turn * _v((x0 + x1) * 0.5, (y0 + y1) * 0.5, (s0 + s1) * 0.5)
	for f: Array in [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]:
		quad(p[f[0]], p[f[1]], p[f[2]], p[f[3]], (p[f[0]] + p[f[2]]) * 0.5 - mid, mat, col)


## Rings of points, joined to a skin. The faces look away from the middle of the rings.
func loft(rings: Array, mat: int, col: Color, closed := true, caps := true) -> void:
	for i in rings.size() - 1:
		var a: Array = rings[i]
		var b: Array = rings[i + 1]
		var mid := Vector3.ZERO
		for p: Vector3 in a + b:
			mid += p / (a.size() + b.size())
		for k in a.size() if closed else a.size() - 1:
			var n := (k + 1) % a.size()
			quad(a[k], a[n], b[n], b[k], (a[k] + b[n]) * 0.5 - mid, mat, col)
	if caps:
		for e: Array in [[rings[0], rings[1]], [rings[-1], rings[-2]]]:
			var out: Vector3 = (e[0] as Array).reduce(func(x, y): return x + y) / e[0].size() - (e[1] as Array).reduce(func(x, y): return x + y) / e[1].size()
			for k in range(1, e[0].size() - 1):
				tri(e[0][0], e[0][k], e[0][k + 1], out, mat, col)


func tube(a: Vector3, b: Vector3, r: float, mat: int, col: Color, sides := 6, caps := false) -> void:
	var d := (b - a).normalized()
	var x := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized() * r
	var y := d.cross(x)
	var ra := []
	var rb := []
	for k in sides:
		var o := x * cos(TAU * k / sides) + y * sin(TAU * k / sides)
		ra.append(a + o)
		rb.append(b + o)
	loft([ra, rb], mat, col, true, caps)


# ------------------------------------------------------------------ the shape of the sides

## How high the metal goes at a place along the car: hood, belt under the windows, trunk.
func shoulder(at: float) -> float:
	if at < float(s.s_cowl):
		return lerpf(s.nose, s.cowl, clampf(at / float(s.s_cowl), 0.0, 1.0))
	if at < float(s.s_glass):
		return lerpf(s.cowl, s.deck, (at - float(s.s_cowl)) / (float(s.s_glass) - float(s.s_cowl)))
	return lerpf(s.deck, s.tail, clampf((at - float(s.s_glass)) / maxf(L - float(s.s_glass), 0.01), 0.0, 1.0))


## Half the width of the body: widest at the crease, a little narrower at the bottom, the belt and both ends.
func half(at: float, y: float) -> float:
	var w := hw
	if y < crease:
		w -= 0.05 * (crease - y) / (crease - low)
	else:
		w -= (0.02 if s.has("square") else 0.05) * clampf((y - crease) / maxf(shoulder(at) - crease, 0.05), 0.0, 1.0)
	var bend := 0.05 if s.has("square") else 0.11
	var f := clampf(1.0 - at / 0.55, 0.0, 1.0)
	var r := clampf(1.0 - (L - at) / 0.50, 0.0, 1.0)
	return w - bend * f * f - bend * 0.75 * r * r


## The outline of a piece of the side from s0 to s1, from y0 up to the shoulder.
func _strip(s0: float, s1: float, y0: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	# Both ends lean the way the plates there do.
	if s0 < 0.01 and s.has("hull"):
		# Nothing before the wheel but the end of the fender.
		out.append_array([Vector2(0.16, CarBumVee.FOOT), Vector2(s.axle, CarBumVee.FOOT), Vector2(s.axle, y0)])
	elif s0 < 0.01:
		out.append_array([Vector2(0.0, b1), Vector2(0.0, y0)])
	else:
		out.append(Vector2(s0, y0))
	var end := s1
	if s1 > L - 0.01 and not form_is("pickup"):
		end = L - tail_lean()
		out.append_array([Vector2(L, y0), Vector2(L, b1)])
	else:
		out.append(Vector2(s1, y0))
	out.append(Vector2(end, shoulder(end)))
	for b: float in [s.s_glass, s.s_cowl]:
		if b > s0 + 0.01 and b < end - 0.01:
			out.append(Vector2(b, shoulder(b)))
	var from := (0.16 if s.has("hull") else 0.05) if s0 < 0.01 else s0
	out.append(Vector2(from, shoulder(from)))
	return out


## How far the plate at the back leans in at its top.
func tail_lean() -> float:
	return minf(L - float(s.s_glass), 0.05) if form_is("sedan") else L - float(s.s_glass)


func _arch(front: bool) -> PackedVector2Array:
	var c := Vector2(float(s.axle) + (0.0 if front else float(s.base)), s.r)
	if s.has("hull"):
		return CarBumVee.arch(c.x, s.r, front)
	var out := PackedVector2Array()
	for k in 16:
		out.append(c + Vector2.from_angle(TAU * k / 16.0) * (float(s.r) + 0.065))
	return out


## A piece of the side of the car. inset: so much deeper in, and seen from inside. proud: so much in front of the metal.
func _panel(poly: PackedVector2Array, side: float, mat: int, col: Color, inset := 0.0, proud := 0.0) -> void:
	var pieces: Array[PackedVector2Array] = [poly]
	var o := Vector3(side * proud, 0, 0)
	var before := _indoors
	_indoors = inset > 0.0
	for front in [true, false]:
		var next: Array[PackedVector2Array] = []
		for p in pieces:
			next.append_array(Geometry2D.clip_polygons(p, _arch(front)))
		pieces = next
	var xs := [-1.0, 0.24, 0.55, L - 0.50, L - 0.20, L + 1.0]
	var ys := [-1.0, crease, 9.0]
	for p in pieces:
		if Geometry2D.is_polygon_clockwise(p) and pieces.size() > 1 and absf(_area(p)) < 1e-5:
			continue
		for i in xs.size() - 1:
			for j in ys.size() - 1:
				var cell := PackedVector2Array([Vector2(xs[i], ys[j]), Vector2(xs[i + 1], ys[j]), Vector2(xs[i + 1], ys[j + 1]), Vector2(xs[i], ys[j + 1])])
				for q in Geometry2D.intersect_polygons(p, cell):
					var idx := Geometry2D.triangulate_polygon(q)
					var c := col
					if two and mat == PAINT and inset == 0.0 and j == 0:
						c = CarCatalog.COLORS[look.two]
					elif look.has("cladding") and mat == PAINT and inset == 0.0 and j == 0:
						c = TRIM
					var m := SOLID if c != col else mat
					for k in range(0, idx.size(), 3):
						var a := q[idx[k]]
						var b := q[idx[k + 1]]
						var d := q[idx[k + 2]]
						tri(_side(a, side, inset) + o, _side(b, side, inset) + o, _side(d, side, inset) + o, Vector3(side if inset == 0.0 else -side, 0, 0), m, c)
	_indoors = before


static func _area(p: PackedVector2Array) -> float:
	var sum := 0.0
	for k in p.size():
		sum += p[k].cross(p[(k + 1) % p.size()])
	return sum * 0.5


func _side(p: Vector2, side: float, inset := 0.0) -> Vector3:
	return _v(side * (half(p.x, p.y) - inset), p.y, p.x)


## The gap round a door: a thin dark line, which fades from afar.
func _gap(poly: PackedVector2Array, side: float, wide := 0.013) -> void:
	for front in [true, false]:
		var cut := Geometry2D.clip_polygons(poly, _arch(front))
		if cut.size() > 0:
			poly = cut[0]
	for k in poly.size():
		var a := poly[k]
		var b := poly[(k + 1) % poly.size()]
		var n := (b - a).normalized().orthogonal() * wide * 0.5
		var parts := 1
		if (a.y - crease) * (b.y - crease) < 0.0:
			parts = 2
		var mid := a.lerp(b, (crease - a.y) / (b.y - a.y)) if parts == 2 else b
		for e: Array in [[a, mid], [mid, b]].slice(0, parts):
			var o := Vector3(side * 0.004, 0, 0)
			quad(_side(e[0] + n, side) + o, _side(e[0] - n, side) + o, _side(e[1] - n, side) + o, _side(e[1] + n, side) + o, Vector3(side, 0, 0), LINE, BLACK)


# ------------------------------------------------------------------ the near model

func _near() -> void:
	var four: bool = (s.s_door as Array).size() == 3
	for side: float in [-1.0, 1.0]:
		_side_of(side, four)
		_windows(side, four, true)
	if s.has("hull"):
		CarBumVee.draw(self, true)
	else:
		_front()
		_hood()
	_glass_front()
	_roof()
	if s.get("hull", "") in ["slant", "camper"]:
		pass                                   # (drawn above)
	elif s.has("cargo"):
		_cargo_outside(true)
		_cargo_inside()
	elif s.has("rig"):
		CarRigs.draw(self, true)
	else:
		_back()
	_underneath()
	_indoors = true
	_inside()
	_indoors = false
	_extras()
	for k in 4:
		part = TIRE_FL + k
		var side := -1.0 if k % 2 == 0 else 1.0
		var at := Vector3(side * track_of(kind, k > 1), s.r, float(s.axle) + (0.0 if k < 2 else float(s.base)) - zero)
		_wheel(at, side)
		if k > 1 and is_truck():
			_wheel(at - Vector3(side * TWIN, 0, 0), side)
	part = NONE


## A ramp of metal, from the edge of the floor (at the origin) along +Z.
static func ramp(wide: float, size: float) -> ArrayMesh:
	var m := CarMaker.new()
	var w := wide * 0.5
	m.box(-w, w, -0.03, -0.012, 0.0, size, SOLID, STEEL * 1.15)
	for side: float in [-1.0, 1.0]:
		m.box(side * w - 0.025, side * w + 0.025, -0.06, 0.03, 0.0, size, SOLID, STEEL * 0.9)
	var n := maxi(int(size / 0.22), 3)
	for k in n:
		var z := (k + 0.5) * size / n
		m.box(-w + 0.03, w - 0.03, -0.012, 0.006, z - 0.02, z + 0.02, SOLID, STEEL * 1.5)
	return _mesh(m._a)


## Half the distance between the middles of two wheels.
func track() -> float:
	return hw - 0.145


static func track_of(kind_: String, rear := false) -> float:
	var sh := CarCatalog.shape(kind_)
	return float(sh.wide if rear else sh.get("cab_wide", sh.wide)) * 0.5 - 0.145


func is_truck() -> bool:
	return s.form == "truck"


func _side_of(side: float, four: bool) -> void:
	var d: Array = s.s_door
	var white := Color.WHITE
	var sill := low + float(s.get("sill", 0.09))
	part = NONE
	_panel(_strip(0.0, d[0], low), side, PAINT, white)
	var rest: Array[PackedVector2Array] = [_strip(d[-1], L, low)]
	if s.has("camper") and side > 0.0:
		# The door of the camper goes down into it.
		var g: Rect2 = s.camper.gate
		rest = Geometry2D.clip_polygons(rest[0], PackedVector2Array([g.position, Vector2(g.end.x, g.position.y), g.end + Vector2(0, 1), Vector2(g.position.x, g.end.y + 1.0)]))
	for p in rest:
		_panel(p, side, PAINT, white)
	# Under the doors.
	_panel(PackedVector2Array([Vector2(d[0], low), Vector2(d[-1], low), Vector2(d[-1], sill), Vector2(d[0], sill)]), side, PAINT, white)
	for k in d.size() - 1:
		part = (DOOR_FL if side < 0.0 else DOOR_FR) + k * 2
		var poly := _strip(d[k], d[k + 1], sill)
		_panel(poly, side, PAINT, white)
		_panel(poly, side, SOLID, cabin, DEEP)
		# Its edges, for when the one beside it is gone.
		for at: float in [d[k] + 0.004, d[k + 1] - 0.004]:
			var a := Vector2(at, sill if not _in_arch(Vector2(at, sill)) else float(s.r) + float(s.r) * 0.8)
			var b := Vector2(at, shoulder(at))
			quad(_side(a, side), _side(b, side), _side(b, side, DEEP), _side(a, side, DEEP), Vector3(0, 0, -1 if at < d[k] + 0.1 else 1), PAINT, white * 0.6)
		_gap(poly, side)
		# The handle, and an armrest inside.
		var h := Vector2(float(d[k + 1]) - 0.17, shoulder(d[k + 1]) - 0.10)
		var x := half(h.x, h.y)
		box(minf(side * (x - 0.02), side * (x + 0.018)), maxf(side * (x - 0.02), side * (x + 0.018)), h.y - 0.018, h.y + 0.018, h.x - 0.07, h.x + 0.07, SOLID, CHROME if look.has("chrome") else TRIM)
		var mid := (float(d[k]) + float(d[k + 1])) * 0.5
		var w := half(mid, crease) - DEEP
		box(minf(side * w, side * (w - 0.07)), maxf(side * w, side * (w - 0.07)), shoulder(mid) - 0.30, shoulder(mid) - 0.24, mid - 0.24, mid + 0.24, SOLID, cabin * 0.75)
		if k == 0:
			var m := Vector2(float(s.s_cowl) + 0.24, shoulder(s.s_cowl) + 0.09)
			var mx := half(m.x, m.y)
			box(minf(side * (mx - 0.02), side * (mx + 0.17)), maxf(side * (mx - 0.02), side * (mx + 0.17)), m.y - 0.06, m.y + 0.07, m.x - 0.05, m.x + 0.03, SOLID, CHROME if look.has("chrome") else TRIM)
	# The sill under the windows, between the metal and the inside.
	var stops: Array = [float(s.s_cowl)] + d + [float(s.s_glass) if is_truck() or not s.has("cargo") else float(s.cargo.from) - 0.05]
	for k in stops.size() - 1:
		if stops[k + 1] > stops[k] + 0.01:
			part = (DOOR_FL if side < 0.0 else DOOR_FR) + (k - 1) * 2 if k > 0 and k < stops.size() - 2 else NONE
			var a := Vector2(stops[k], shoulder(stops[k]))
			var b := Vector2(stops[k + 1], shoulder(stops[k + 1]))
			quad(_side(a, side), _side(b, side), _side(b, side, DEEP), _side(a, side, DEEP), Vector3.UP, SOLID, BLACK)
	part = NONE
	# Dark rings in the wheel arches, so that one doesn't look into the body.
	for front in ([true] if is_truck() else [true, false]):
		var arch := _arch(front)
		var c := Vector2(float(s.axle) + (0.0 if front else float(s.base)), s.r)
		for k in arch.size():
			var a := arch[k]
			var b := arch[(k + 1) % arch.size()]
			if maxf(a.y, b.y) < low + 0.02:
				continue
			a.y = maxf(a.y, low)
			b.y = maxf(b.y, low)
			quad(_side(a, side), _side(b, side), _side(b, side, 0.34), _side(a, side, 0.34), _v(0, c.y, c.x) - _v(0, (a.y + b.y) * 0.5, (a.x + b.x) * 0.5), SOLID, UNDER)
			if look.has("flares"):
				var o := Vector3(side * 0.035, 0, 0)
				var a2 := c + (a - c) * 1.17
				var b2 := c + (b - c) * 1.17
				quad(_side(a, side) + o, _side(b, side) + o, _side(b2, side) + o * 0.3, _side(a2, side) + o * 0.3, Vector3(side, 0, 0), SOLID, TRIM)
				quad(_side(a, side) + o, _side(b, side) + o, _side(b, side), _side(a, side), _v(0, c.y, c.x) - _v(0, (a.y + b.y) * 0.5, (a.x + b.x) * 0.5), SOLID, TRIM)
			# Behind the wheel.
			tri(_side(a, side, 0.34), _side(b, side, 0.34), _side(Vector2(c.x, maxf(c.y, low)), side, 0.34), Vector3(side, 0, 0), SOLID, UNDER)
		# Brake drum and axle, seen when the wheel is off.
		tube(_v(side * (track() - 0.10), s.r, c.x), _v(side * (track() + 0.02), s.r, c.x), float(s.r) * 0.42, SOLID, STEEL * 0.7, 10, true)


func _in_arch(p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p, _arch(true)) or Geometry2D.is_point_in_polygon(p, _arch(false))


## A place on the side of the cabin: f from 0 at the belt to 1 at the roof.
func _pane(at: float, f: float, side: float, inset := 0.0) -> Vector3:
	return _v(side * (lerpf(half(at, shoulder(at)) - 0.012, roof_w, f) - inset), lerpf(shoulder(at), high - 0.035, f), at)


## The side windows as edges from front to back, [at the belt, at the roof] each: pillar, glass, pillar, glass ...
func _edges(four: bool) -> Array:
	var d: Array = s.s_door
	var front := [float(s.s_cowl) + 0.01, float(s.s_roof)]
	var back := [float(s.s_glass), float(s.s_back)]
	var lean := (front[1] - front[0]) as float
	var out := [front, [front[0] + 0.09, front[1] + 0.05]]
	if form_is("van"):
		out.append_array([[d[1] - 0.05, d[1] - 0.05], back])
		return out
	if form_is("pickup"):
		if four:
			var foot := float(d[2]) - 0.05
			var post := 0.10 if s.has("hull") else 0.045
			out.append_array([[d[1] - post, d[1] - post], [d[1] + post, d[1] + post], [foot, minf(foot, back[1] - 0.10)], back])
		elif s.has("rear_side"):
			out.append_array([[d[1] - 0.05, d[1] - 0.05], [s.rear_side[0], s.rear_side[0]], [s.rear_side[1], s.rear_side[1]], back])
		else:
			out.append_array([[d[1] - 0.05, minf(d[1] - 0.05, back[1] - 0.08)], back])
		return out
	out.append([d[1] - 0.045, d[1] - 0.045])
	var c := minf(back[1] - 0.10, d[2] - 0.06 if four else back[0] - 0.30)
	if form_is("sedan"):
		var foot := minf(back[0] - 0.24, (d[2] + 0.02) if four else back[0] - 0.24)
		out.append_array([[d[1] + 0.045, d[1] + 0.045], [foot, minf(c, foot)], back])
	else:
		out.append([d[1] + 0.045, d[1] + 0.045])
		if four:
			out.append_array([[d[2] - 0.045, d[2] - 0.045], [d[2] + 0.045, d[2] + 0.045]])
		out.append_array([[back[0] - 0.16, back[1] - 0.10], back])
	return out if lean >= 0.0 else out


func form_is(what: String) -> bool:
	return s.form == what or s.get("like", "") == what


func _windows(side: float, four: bool, near: bool) -> void:
	var e := _edges(four)
	var out := Vector3(side, 0.3, 0)
	var roof_col := TRIM if look.has("vinyl") else Color.WHITE
	var roof_mat := SOLID if look.has("vinyl") else PAINT
	var hull: bool = s.has("hull")
	var foot := 0.13 if hull else TILE           # the frames are broad on some
	var rail := 0.84 if hull else RAIL
	var trim := Color.WHITE if hull else BLACK
	var trim_mat := PAINT if hull else SOLID
	for k in e.size() - 1:
		var glass := k % 2 == 1
		var p0: float = e[k][0]
		var p1: float = e[k + 1][0]
		var t0: float = e[k][1]
		var t1: float = e[k + 1][1]
		var at := func(f: float, end: int, inset: float) -> Vector3:
			return _pane(lerpf(p0 if end == 0 else p1, t0 if end == 0 else t1, f), f, side, inset)
		if glass:
			# The last one is fixed; those in the doors go with their number.
			part = (WIN_FL if side < 0.0 else WIN_FR) + (0 if k == 1 else 2)
			if k > 3:
				part = NONE
			_to_glass = near
			quad(at.call(foot, 0, 0.012), at.call(foot, 1, 0.012), at.call(rail, 1, 0.012), at.call(rail, 0, 0.012), out, SOLID, GLASS)
			_to_glass = false
			part = NONE
		else:
			var last := k == e.size() - 2
			var c := Color.WHITE if k == 0 or last or hull else BLACK
			quad(at.call(0.0, 0, 0.0), at.call(0.0, 1, 0.0), at.call(1.0, 1, 0.0), at.call(1.0, 0, 0.0), out, PAINT if c == Color.WHITE else SOLID, c)
			if near and not (last and s.has("cargo")):
				quad(at.call(0.0, 0, 0.035), at.call(0.0, 1, 0.035), at.call(1.0, 1, 0.035), at.call(1.0, 0, 0.035), -out, INDOORS, cabin * 0.8)
				if k > 0:
					quad(at.call(foot, 0, 0.0), at.call(foot, 0, 0.035), at.call(rail, 0, 0.035), at.call(rail, 0, 0.0), Vector3(0, 0, -1), SOLID, BLACK)
				if not last:
					quad(at.call(foot, 1, 0.0), at.call(foot, 1, 0.035), at.call(rail, 1, 0.035), at.call(rail, 1, 0.0), Vector3(0, 0, 1), SOLID, BLACK)
	# Above and below the glass.
	for r: Array in [[0.0, foot], [rail, 1.0]]:
		for k in range(1, e.size() - 2):
			var a: Array = e[k]
			var b: Array = e[k + 1]
			var q := func(x: Array, f: float, inset: float) -> Vector3: return _pane(lerpf(x[0], x[1], f), f, side, inset)
			quad(q.call(a, r[0], 0.0), q.call(b, r[0], 0.0), q.call(b, r[1], 0.0), q.call(a, r[1], 0.0), out, roof_mat if r[1] == 1.0 else trim_mat, roof_col if r[1] == 1.0 else trim)
			if near:
				quad(q.call(a, r[0], 0.035), q.call(b, r[0], 0.035), q.call(b, r[1], 0.035), q.call(a, r[1], 0.035), -out, INDOORS, cabin * 0.8)


## Bumper, grille, lights. The front is a sloping plate from the bumper to the edge of the hood.
func _front() -> void:
	part = NONE
	var nose := shoulder(0.05)
	var w0 := half(0.0, b1)
	var w1 := half(0.05, nose)
	var bright := CHROME if look.has("chrome") else TRIM
	quad(_v(-w0, b1, 0.0), _v(w0, b1, 0.0), _v(w1, nose, 0.05), _v(-w1, nose, 0.05), Vector3(0, 0, -1), PAINT, Color.WHITE)
	quad(_v(-w0, low, 0.0), _v(w0, low, 0.0), _v(w0, b1, 0.0), _v(-w0, b1, 0.0), Vector3(0, 0, -1), SOLID, UNDER)
	_bumper(0.0, -1.0, bright)
	if look.has("slit"):
		# The mouth is in the bumper.
		var y0 := minf(b0 + 0.05, lerpf(b0, b1, 0.38))
		var y1 := maxf(b1 - 0.07, lerpf(b0, b1, 0.62))
		quad(_v(-w0 * 0.56, y0, -0.089), _v(w0 * 0.56, y0, -0.089), _v(w0 * 0.50, y1, -0.089), _v(-w0 * 0.50, y1, -0.089), Vector3(0, 0, -1), SOLID, BLACK)
	# A place on the plate: x, and h from 0 at the bumper to 1 at the hood.
	var on := func(x: float, h: float, off: float) -> Vector3: return _v(x, lerpf(b1, nose, h), 0.05 * h - off)
	var h0 := 0.22
	var h1 := 0.86
	var grille: String = look.get("grille", "")
	var g := w0 * ({"": 0.46, "none": 0.50, "split": 0.52, "band": 0.44}.get(grille, 0.40) as float)
	var eyes: String = look.get("eyes", "")
	if look.has("pop_up"):
		h0 = 0.05
		h1 = 0.45
		g = w0 * 0.30
	if grille != "none" or eyes == "twin":
		quad(on.call(-g, h0 - 0.10, 0.008), on.call(g, h0 - 0.10, 0.008), on.call(g, h1, 0.008), on.call(-g, h1, 0.008), Vector3(0, 0, -1), SOLID, BLACK)
	match grille:
		"none":
			pass
		"split":
			# Two mouths, one above the other, and a bar with their sign between them.
			for h: float in [h0 + 0.02, h0 + 0.13, 0.68, 0.77]:
				quad(on.call(-g + 0.02, h, 0.014), on.call(g - 0.02, h, 0.014), on.call(g - 0.02, h + 0.035, 0.014), on.call(-g + 0.02, h + 0.035, 0.014), Vector3(0, 0, -1), SOLID, STEEL * 0.75)
			var long := w0 - 0.04 if eyes == "stacked" else g
			var metal := bright if look.has("chrome") else Color.WHITE if look.has("bumper") else STEEL
			quad(on.call(-long, 0.46, 0.028), on.call(long, 0.46, 0.028), on.call(long, 0.60, 0.028), on.call(-long, 0.60, 0.028), Vector3(0, 0, -1), PAINT if metal == Color.WHITE else SOLID, metal)
			_badge(on.call(0.0, 0.53, 0.034), 0.15)
		"band":
			var rim := CHROME * 0.9
			for h: float in [h0 - 0.10, h1 - 0.04]:
				quad(on.call(-g, h, 0.018), on.call(g, h, 0.018), on.call(g, h + 0.045, 0.018), on.call(-g, h + 0.045, 0.018), Vector3(0, 0, -1), SOLID, rim)
			quad(on.call(-g, 0.44, 0.014), on.call(g, 0.44, 0.014), on.call(g, 0.50, 0.014), on.call(-g, 0.50, 0.014), Vector3(0, 0, -1), SOLID, STEEL)
			_badge(on.call(0.0, 0.48, 0.022), 0.10)
		"tall":
			for k in 9:
				var x := lerpf(-g, g, k / 8.0)
				quad(on.call(x - 0.012, h0 - 0.10, 0.02), on.call(x + 0.012, h0 - 0.10, 0.02), on.call(x + 0.012, h1 + 0.06, 0.02), on.call(x - 0.012, h1 + 0.06, 0.02), Vector3(0, 0, -1), SOLID, CHROME)
			quad(on.call(-g - 0.02, h1, 0.022), on.call(g + 0.02, h1, 0.022), on.call(g + 0.02, h1 + 0.10, 0.022), on.call(-g - 0.02, h1 + 0.10, 0.022), Vector3(0, 0, -1), SOLID, CHROME)
		"slots":
			for k in 8:
				var x := lerpf(-g, g, k / 7.0)
				quad(on.call(x - 0.022, h0 - 0.10, 0.018), on.call(x + 0.022, h0 - 0.10, 0.018), on.call(x + 0.022, h1, 0.018), on.call(x - 0.022, h1, 0.018), Vector3(0, 0, -1), PAINT, Color.WHITE)
		"cross":
			quad(on.call(-0.035, h0 - 0.10, 0.02), on.call(0.035, h0 - 0.10, 0.02), on.call(0.035, h1, 0.02), on.call(-0.035, h1, 0.02), Vector3(0, 0, -1), SOLID, CHROME)
			quad(on.call(-g, 0.44, 0.02), on.call(g, 0.44, 0.02), on.call(g, 0.56, 0.02), on.call(-g, 0.56, 0.02), Vector3(0, 0, -1), SOLID, CHROME)
			for k in 2:
				var x := (g + 0.02) * (-1 if k == 0 else 1)
				quad(on.call(x - 0.03, h0 - 0.10, 0.02), on.call(x + 0.03, h0 - 0.10, 0.02), on.call(x + 0.03, h1 + 0.03, 0.02), on.call(x - 0.03, h1 + 0.03, 0.02), Vector3(0, 0, -1), SOLID, CHROME)
		_:
			for k in 3:
				var h := lerpf(h0, h1 - 0.12, k / 2.0)
				quad(on.call(-g, h, 0.016), on.call(g, h, 0.016), on.call(g, h + 0.05, 0.016), on.call(-g, h + 0.05, 0.016), Vector3(0, 0, -1), SOLID, bright)
	if SIGNS.has(_make()) and not grille in ["split", "band"]:
		_badge(on.call(0.0, 0.50, 0.034), 0.10)
	for side: float in [-1.0, 1.0]:
		var x0 := side * (g + 0.03)
		var x1 := side * (w0 - 0.02)
		# A socket, for when the lamp is gone, and the lamp.
		var face := Vector3(0, 0, -1)
		var inner := h1 - (0.26 if eyes == "angry" else 0.0)       # the brow comes down to the middle
		if eyes == "round":
			var mid := (x0 + x1) * 0.5
			var r := minf(absf(x1 - x0) * 0.48, (nose - b1) * 0.40)
			_disc(on.call(mid, 0.52, 0.004), r + 0.018, SOLID, BLACK)
			part = HEAD_L if side < 0.0 else HEAD_R
			_disc(on.call(mid, 0.52, 0.022), r, LAMP, LENS)
			quad(on.call(mid + side * r * 0.55, 0.12, 0.012), on.call(x1, 0.12, 0.004), on.call(x1, 0.24, 0.004), on.call(mid + side * r * 0.55, 0.24, 0.012), face, BLINK, AMBER)
			part = NONE
			continue
		quad(on.call(x0, h0, 0.004), on.call(x1, h0, 0.004), on.call(x1 * 0.995, h1, 0.004), on.call(x0, inner, 0.004), face, SOLID, BLACK)
		part = HEAD_L if side < 0.0 else HEAD_R
		var xm := lerpf(x0, x1, 0.78)
		var a := x0 + side * 0.01
		match eyes:
			"twin":
				var r := minf(absf(x1 - x0) * 0.23, (h1 - h0) * (nose - b1) * 0.46)
				for f: float in [0.26, 0.74]:
					_disc(on.call(lerpf(x0, x1, f), (h0 + h1) * 0.5, 0.022), r, LAMP, LENS)
			"stacked":
				quad(on.call(a, 0.61, 0.022), on.call(x1, 0.61, 0.008), on.call(x1 * 0.995, h1 - 0.03, 0.008), on.call(a, h1 - 0.03, 0.022), face, LAMP, LENS)
				quad(on.call(a, h0 + 0.02, 0.022), on.call(xm, h0 + 0.02, 0.022), on.call(xm, 0.45, 0.022), on.call(a, 0.45, 0.022), face, LAMP, LENS)
				quad(on.call(xm, h0 + 0.02, 0.022), on.call(x1, h0 + 0.02, 0.006), on.call(x1, 0.45, 0.006), on.call(xm, 0.45, 0.022), Vector3(side * 0.3, 0, -1), BLINK, AMBER)
			_:
				var brow := lerpf(inner, h1, 0.78)
				quad(on.call(a, h0 + 0.03, 0.022), on.call(xm, h0 + 0.03, 0.022), on.call(xm, brow - 0.03, 0.022), on.call(a, inner - 0.03, 0.022), face, LAMP, LENS)
				quad(on.call(xm, h0 + 0.03, 0.022), on.call(x1, h0 + 0.03, 0.006), on.call(x1 * 0.995, h1 - 0.03, 0.006), on.call(xm, brow - 0.03, 0.022), Vector3(side * 0.3, 0, -1), BLINK, AMBER)
		part = NONE
	if look.has("push"):
		for x: float in [-0.34, 0.34]:
			box(x - 0.03, x + 0.03, b0, nose - 0.02, -0.17, -0.12, SOLID, BLACK)
		for y: float in [b0 + 0.10, (b0 + nose) * 0.5 + 0.05, nose - 0.08]:
			box(-0.52, 0.52, y - 0.02, y + 0.02, -0.16, -0.12, SOLID, BLACK)


func _make() -> String:
	return String(CarCatalog.ALL[kind].n).get_slice(" ", 0)


## What a car wears on its nose. wide: half of it, meters.
func _badge(at: Vector3, wide: float) -> void:
	if not SIGNS.has(_make()):
		_bow_tie(at, wide)
		return
	var col: Color = SIGNS[_make()]
	var r := wide * 0.72
	_disc(at, r, SOLID, CHROME)
	_disc(at + Vector3(0, 0, -0.003), r * 0.78, SOLID, col)
	if _make() == "Toyoyo":              # a yo-yo
		_disc(at + Vector3(0, 0, -0.006), r * 0.45, SOLID, CHROME)
		_disc(at + Vector3(0, 0, -0.009), r * 0.20, SOLID, col)
	else:
		var a := at + Vector3(0, 0, -0.006)
		quad(a + Vector3(-r * 0.70, -r * 0.12, 0), a + Vector3(r * 0.70, -r * 0.12, 0), a + Vector3(r * 0.70, r * 0.16, 0), a + Vector3(-r * 0.70, r * 0.16, 0), Vector3(0, 0, -1), SOLID, CHROME)


## The sign of Chevrolame: the kind of bow tie one wears, a little crooked. wide: half of it, meters.
func _bow_tie(at: Vector3, wide: float) -> void:
	var out := Vector3(0, 0, -1)
	var turn := Basis(Vector3.BACK, 0.10)
	var p := func(x: float, y: float, off := 0.0) -> Vector3: return at + turn * Vector3(x * wide, y * wide, -off)
	for side: float in [-1.0, 1.0]:
		quad(p.call(side * 0.12, -0.10), p.call(side, -0.40), p.call(side, 0.40), p.call(side * 0.12, 0.10), out, SOLID, GOLD)
	quad(p.call(-0.15, -0.17, 0.002), p.call(0.15, -0.17, 0.002), p.call(0.15, 0.17, 0.002), p.call(-0.15, 0.17, 0.002), out, SOLID, GOLD * 1.2)


## A flat round thing that looks ahead (or back).
func _disc(mid: Vector3, r: float, mat: int, col: Color, way := -1.0, sides := 10) -> void:
	for k in range(1, sides - 1):
		var p := []
		for q: int in [0, k, k + 1]:
			var a := TAU * (q + 0.5) / sides
			p.append(mid + Vector3(cos(a), sin(a), 0) * r)
		tri(p[0], p[1], p[2], Vector3(0, 0, way), mat, col)


func _bumper(at: float, way: float, col: Color) -> void:
	var mat := SOLID
	if look.has("bumper"):
		mat = PAINT
		col = Color.WHITE
	var w := half(at, (b0 + b1) * 0.5) + 0.012
	var deep := 0.085
	var rows := []
	for q: Array in [[b0, 0.0], [b0 + 0.04, deep], [b1 - 0.05, deep], [b1 + 0.015, 0.0]]:
		var out := at + way * float(q[1])
		var back := at - way * 0.30
		var wide := half(back, (b0 + b1) * 0.5) + 0.018
		var bulge: float = 0.0 if q[1] > 0.0 else 0.02
		rows.append([_v(-wide + bulge, q[0], back), _v(-w + bulge, q[0], out - way * 0.05), _v(-w * 0.80, q[0], out), _v(w * 0.80, q[0], out), _v(w - bulge, q[0], out - way * 0.05), _v(wide - bulge, q[0], back)])
	for i in rows.size() - 1:
		for k in 5:
			var a: Vector3 = rows[i][k]
			var c: Vector3 = rows[i + 1][k + 1]
			var out := Vector3(a.x + c.x, 0.0, way) if k in [0, 4] else Vector3(0, 0, way)
			out.y = [-0.4, 0.0, 0.4][i]
			quad(rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k], out, mat, col)


## What color the racing stripes have.
func _stripe_color() -> Color:
	return CarCatalog.COLORS[look.stripes] if look.stripes is String else CarCatalog.COLORS.white


func _hood() -> void:
	var from := 0.05
	var to := float(s.s_cowl) - 0.09
	var rows := []
	for k in 4:
		var at := lerpf(from, to, k / 3.0)
		var y := shoulder(at)
		var w := half(at, y)
		var b := w - 0.09
		var up := 0.035 * sin(lerpf(0.25, 0.85, k / 3.0) * PI)
		rows.append([_v(-w, y, at), _v(-b, y + 0.006, at), _v(-b * 0.62, y + up, at), _v(b * 0.62, y + up, at), _v(b, y + 0.006, at), _v(w, y, at)])
	for i in 3:
		for k in 5:
			part = HOOD if k in [1, 2, 3] else NONE
			quad(rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k], Vector3.UP, PAINT, Color.WHITE)
	part = HOOD
	var o := Vector3(0, 0.004, 0)
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var a: Vector3 = rows[i][1 if side < 0 else 4] + o
			var b: Vector3 = rows[i + 1][1 if side < 0 else 4] + o
			var x := Vector3(0.012, 0, 0)
			quad(a - x * 0.5, a + x * 0.5, b + x * 0.5, b - x * 0.5, Vector3.UP, LINE, BLACK)
	if look.has("stripes"):
		for x: float in [-0.20, 0.20]:
			for i in 3:
				var up0 := (rows[i][2] as Vector3).y + 0.004
				var up1 := (rows[i + 1][2] as Vector3).y + 0.004
				var z0 := (rows[i][2] as Vector3).z
				var z1 := (rows[i + 1][2] as Vector3).z
				quad(Vector3(x - 0.10, up0, z0), Vector3(x + 0.10, up0, z0), Vector3(x + 0.10, up1, z1), Vector3(x - 0.10, up1, z1), Vector3.UP, SOLID, _stripe_color())
	if look.has("scoop"):
		# It breathes through a hole in the hood.
		var a := lerpf(from, to, 0.44)
		var b := lerpf(from, to, 0.86)
		var ya := shoulder(a) + 0.032
		var yb := shoulder(b) + 0.032
		var up := [_v(-0.21, ya + 0.055, a), _v(0.21, ya + 0.055, a), _v(0.17, yb + 0.010, b), _v(-0.17, yb + 0.010, b)]
		quad(up[0], up[1], up[2], up[3], Vector3.UP, PAINT, Color.WHITE)
		quad(_v(-0.23, ya, a), _v(0.23, ya, a), up[1], up[0], Vector3(0, 0, -1), SOLID, BLACK)
		for side: float in [-1.0, 1.0]:
			quad(_v(side * 0.23, ya - 0.01, a), up[1 if side > 0.0 else 0], up[2 if side > 0.0 else 3], _v(side * 0.19, yb - 0.01, b), Vector3(side, 0.3, 0), PAINT, Color.WHITE)
	if look.has("pop_up"):
		for x: float in [-0.62, 0.62]:
			quad(_v(x - 0.15, shoulder(0.16) + 0.034, 0.12), _v(x + 0.15, shoulder(0.16) + 0.034, 0.12), _v(x + 0.15, shoulder(0.36) + 0.036, 0.36), _v(x - 0.15, shoulder(0.36) + 0.036, 0.36), Vector3.UP, LINE, BLACK)
	part = NONE
	# The strip with the wipers.
	var y1 := shoulder(s.s_cowl)
	var w1 := half(s.s_cowl, y1)
	quad(_v(-w1, y1 - 0.004, to), _v(w1, y1 - 0.004, to), _v(w1, y1, float(s.s_cowl) + 0.01), _v(-w1, y1, float(s.s_cowl) + 0.01), Vector3.UP, SOLID, TRIM)
	for x: float in [-0.36, 0.16]:
		var a := _v(x, y1 + 0.02, float(s.s_cowl) - 0.02)
		var b := a + Vector3(-0.30, 0.04, 0.06)
		tube(a, b, 0.008, SOLID, BLACK, 4)
	# What is under the hood: a dark tub with an engine in it.
	var bottom := low + 0.10
	var y := minf(shoulder(0.12), y1) - 0.05
	var w := half(0.3, crease) - 0.16
	quad(_v(-w, bottom, 0.1), _v(w, bottom, 0.1), _v(w, bottom, to), _v(-w, bottom, to), Vector3.UP, SOLID, UNDER)
	for side: float in [-1.0, 1.0]:
		quad(_v(side * w, bottom, 0.1), _v(side * w, y, 0.1), _v(side * w, y + 0.03, to), _v(side * w, bottom, to), Vector3(-side, 0, 0), SOLID, UNDER * 1.4)
	quad(_v(-w, bottom, to), _v(w, bottom, to), _v(w, y1 - 0.02, to), _v(-w, y1 - 0.02, to), Vector3(0, 0, -1), SOLID, UNDER * 1.4)
	quad(_v(-w, bottom, 0.12), _v(w, bottom, 0.12), _v(w, y, 0.12), _v(-w, y, 0.12), Vector3(0, 0, 1), SOLID, UNDER * 1.4)
	var mid := (0.12 + to) * 0.5
	var long := minf((to - 0.30) * 0.42, 0.34)
	var top := y - 0.10
	box(-0.24, 0.24, bottom, top - 0.06, mid - long, mid + long, SOLID, STEEL * 0.8)
	for x: float in ([-0.17, 0.17] if CarCatalog.ALL[kind].cyl > 4 else [0.0]):
		box(x - 0.09, x + 0.09, top - 0.06, top, mid - long * 0.9, mid + long * 0.9, SOLID, [Color(0.35, 0.10, 0.08), Color(0.12, 0.18, 0.32), STEEL][absi(hash(kind)) % 3])
	tube(_v(0.0, top - 0.01, mid), _v(0.0, top + 0.05, mid), 0.15, SOLID, BLACK * 1.2, 10, true)
	if to < 0.6:
		return                                 # (the driver sits over the engine)
	box(w - 0.27, w - 0.05, bottom + 0.12, y - 0.10, to - 0.36, to - 0.16, SOLID, BLACK * 1.1)          # battery
	box(w - 0.25, w - 0.21, y - 0.10, y - 0.07, to - 0.31, to - 0.27, SOLID, RED)
	box(w - 0.12, w - 0.08, y - 0.10, y - 0.07, to - 0.31, to - 0.27, SOLID, STEEL)
	box(-w + 0.05, -w + 0.25, bottom + 0.15, y - 0.09, to - 0.34, to - 0.14, SOLID, Color(0.60, 0.62, 0.58))   # washer fluid
	box(-w * 0.75, w * 0.75, bottom + 0.05, y - 0.03, 0.14, 0.19, SOLID, BLACK)                             # radiator


func _glass_front() -> void:
	var y0 := shoulder(s.s_cowl)
	var x0 := half(s.s_cowl, y0) - 0.05
	var y1 := high - 0.035
	var a := [_v(-x0, y0 + 0.005, s.s_cowl), _v(x0, y0 + 0.005, s.s_cowl), _v(roof_w - 0.035, y1, s.s_roof), _v(-roof_w + 0.035, y1, s.s_roof)]
	_framed(a, WINDSHIELD, Vector3(0, 0.4, -1), s.get("frame", 0.035), Color.WHITE, PAINT)
	# The corner posts, between the glass and the sides.
	for side: float in [-1.0, 1.0]:
		var g0: Vector3 = a[1 if side > 0.0 else 0]
		var g1: Vector3 = a[2 if side > 0.0 else 3]
		quad(g0, _pane(float(s.s_cowl) + 0.01, 0.0, side), _pane(float(s.s_roof), 1.0, side), g1, Vector3(side * 0.5, 0.4, -1), PAINT, Color.WHITE)


## A window with a frame round it: corners low left, low right, high right, high left. wide: of the frame, meters.
func _framed(c: Array, which: int, out: Vector3, wide: float, col: Color, mat: int, near := true) -> void:
	var g := []
	var mid: Vector3 = (c[0] + c[1] + c[2] + c[3]) / 4.0
	for p: Vector3 in c:
		var d := mid - p
		g.append(p + Vector3(signf(d.x) * wide, 0, 0) + ((c[3] - c[0]) as Vector3).normalized() * wide * (1.0 if d.y > 0.0 else -1.0))
	var back := -out.normalized() * 0.02
	for k in 4:
		var n := (k + 1) % 4
		quad(c[k], c[n], g[n], g[k], out, mat, col)
		if near:
			quad(c[k] + back * 2.0, c[n] + back * 2.0, g[n] + back * 2.0, g[k] + back * 2.0, -out, INDOORS, cabin * 0.8)
			quad(g[k], g[n], g[n] + back * 2.0, g[k] + back * 2.0, mid - (g[k] + g[n]) * 0.5, SOLID, BLACK)
	var keep := part
	part = which
	_to_glass = near
	quad(g[0] + back, g[1] + back, g[2] + back, g[3] + back, out, SOLID, GLASS)
	_to_glass = false
	part = keep


func _roof() -> void:
	part = NONE
	var col := TRIM if look.has("vinyl") else Color.WHITE
	var mat := SOLID if look.has("vinyl") else PAINT
	var a: float = s.s_roof
	var b: float = s.s_back
	if s.has("cargo") and not is_truck() and not s.has("camper"):
		# Over the seats. The rest is in _high_roof().
		b = float(s.cargo.from) - 0.05
		quad(_v(-roof_w + 0.03, high - 0.06, a), _v(roof_w - 0.03, high - 0.06, a), _v(roof_w - 0.03, high - 0.06, b), _v(-roof_w + 0.03, high - 0.06, b), Vector3.DOWN, INDOORS, cabin.lightened(0.15))
		return
	var rows := []
	for q: Array in [[a, 0.0], [a + 0.16, 0.035], [b - 0.16, 0.035], [b, 0.0]]:
		var y := high - 0.035
		rows.append([_v(-roof_w, y, q[0]), _v(-roof_w * 0.72, y + float(q[1]), q[0]), _v(roof_w * 0.72, y + float(q[1]), q[0]), _v(roof_w, y, q[0])])
	for i in 3:
		for k in 3:
			quad(rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k], Vector3.UP, mat, col)
	var y := high - 0.06
	quad(_v(-roof_w + 0.03, y, a), _v(roof_w - 0.03, y, a), _v(roof_w - 0.03, y, b), _v(-roof_w + 0.03, y, b), Vector3.DOWN, INDOORS, cabin.lightened(0.15))
	if look.has("stripes"):
		for x: float in [-0.20, 0.20]:
			quad(_v(x - 0.10, high + 0.004, a + 0.12), _v(x + 0.10, high + 0.004, a + 0.12), _v(x + 0.10, high + 0.004, b - 0.12), _v(x - 0.10, high + 0.004, b - 0.12), Vector3.UP, SOLID, _stripe_color())


## Everything behind the last pillar: rear window and trunk, tailgate, or the bed of a pickup.
func _back() -> void:
	part = NONE
	var bright := CHROME if look.has("chrome") else TRIM
	_bumper(L, 1.0, bright)
	var w := half(L, b1)
	quad(_v(-w, low, L), _v(w, low, L), _v(w, b1, L), _v(-w, b1, L), Vector3(0, 0, 1), SOLID, UNDER)
	if form_is("pickup"):
		_bed()
		return
	var tail: float = s.tail
	var deck: float = s.deck
	var at: float = s.s_glass
	var tall := not form_is("sedan")
	# The rear window.
	var y0 := shoulder(at)
	var x0 := half(at, y0) - 0.05
	var y1 := high - 0.035
	var c := [_v(-x0, y0 + 0.005, at), _v(x0, y0 + 0.005, at), _v(roof_w - 0.035, y1, s.s_back), _v(-roof_w + 0.035, y1, s.s_back)]
	if tall:
		part = TRUNK
	_framed(c, BACK_GLASS, Vector3(0, 0.3, 1), 0.16 if form_is("van") else 0.05 if tall else 0.035, Color.WHITE, PAINT)
	part = NONE
	for side: float in [-1.0, 1.0]:
		var g0: Vector3 = c[1 if side > 0.0 else 0]
		var g1: Vector3 = c[2 if side > 0.0 else 3]
		quad(g0, _pane(at, 0.0, side), _pane(float(s.s_back), 1.0, side), g1, Vector3(side * 0.5, 0.3, 1), PAINT, Color.WHITE)
	# The plate at the end: x, h from 0 at the bumper to 1 at the top of the tail.
	var top := tail
	var lean := tail_lean()
	if tall:
		top = y0
	var on := func(x: float, h: float, off: float) -> Vector3: return _v(x, lerpf(b1, top, h), L - lean * h + off)
	var tw := half(L - lean, top)
	var inner := w - (0.17 if tall else 0.34)
	for side: float in [-1.0, 1.0]:
		quad(on.call(side * inner, 0.0, 0.0), on.call(side * w, 0.0, 0.0), on.call(side * tw, 1.0, 0.0), on.call(side * inner, 1.0, 0.0), Vector3(0, 0, 1), PAINT, Color.WHITE)
		var h0 := 0.30 if tall else 0.24
		var h1 := 0.86
		quad(on.call(side * (inner + 0.01), h0, 0.004), on.call(side * (w - 0.01), h0, 0.004), on.call(side * (minf(tw, w) - 0.015), h1, 0.004), on.call(side * (inner + 0.01), h1, 0.004), Vector3(0, 0, 1), SOLID, BLACK)
		part = TAIL_L if side < 0.0 else TAIL_R
		var hm := lerpf(h0, h1, 0.36)
		if look.get("tail", "") == "round":
			var r := minf((w - inner) * 0.21, (h1 - h0) * (top - b1) * 0.42)
			for f: float in [0.27, 0.75]:
				_disc(on.call(side * lerpf(inner, w, f), (h0 + h1) * 0.5, 0.018), r, TAIL, RED, 1.0)
				_disc(on.call(side * lerpf(inner, w, f), (h0 + h1) * 0.5, 0.022), r * 0.36, BLINK, LENS if f < 0.5 else AMBER, 1.0, 6)
			part = NONE
			continue
		quad(on.call(side * (inner + 0.02), hm, 0.018), on.call(side * (w - 0.015), hm, 0.018), on.call(side * (minf(tw, w) - 0.02), h1 - 0.03, 0.018), on.call(side * (inner + 0.02), h1 - 0.03, 0.018), Vector3(0, 0, 1), TAIL, RED)
		quad(on.call(side * (inner + 0.02), h0 + 0.03, 0.018), on.call(side * (w - 0.015), h0 + 0.03, 0.018), on.call(side * (w - 0.015), hm - 0.02, 0.018), on.call(side * (inner + 0.02), hm - 0.02, 0.018), Vector3(0, 0, 1), BLINK, AMBER if side < 0.0 or not tall else LENS)
		part = NONE
	part = TRUNK
	quad(on.call(-inner, 0.0, 0.0), on.call(inner, 0.0, 0.0), on.call(inner, 1.0, 0.0), on.call(-inner, 1.0, 0.0), Vector3(0, 0, 1), PAINT, Color.WHITE)
	quad(on.call(-inner, 0.0, -0.05), on.call(inner, 0.0, -0.05), on.call(inner, 1.0, -0.05), on.call(-inner, 1.0, -0.05), Vector3(0, 0, -1), SOLID, cabin * 0.7)
	for e: Array in [[-inner, 0.0, -inner, 1.0], [inner, 0.0, inner, 1.0]] + ([[0.0, 0.0, 0.0, 1.0]] if form_is("van") or look.has("barn_doors") else []):
		quad(on.call(float(e[0]) - 0.006, e[1], 0.004), on.call(float(e[0]) + 0.006, e[1], 0.004), on.call(float(e[2]) + 0.006, e[3], 0.004), on.call(float(e[2]) - 0.006, e[3], 0.004), Vector3(0, 0, 1), LINE, BLACK)
	if look.has("tail"):
		# A dark band from light to light; with some it burns all the way.
		quad(on.call(-inner, 0.24 if look.tail == "round" else 0.52, 0.006), on.call(inner, 0.24 if look.tail == "round" else 0.52, 0.006), on.call(inner, 0.86, 0.006), on.call(-inner, 0.86, 0.006), Vector3(0, 0, 1), SOLID, BLACK)
		if look.tail == "wide":
			quad(on.call(-inner + 0.01, 0.58, 0.016), on.call(inner - 0.01, 0.58, 0.016), on.call(inner - 0.01, 0.80, 0.016), on.call(-inner + 0.01, 0.80, 0.016), Vector3(0, 0, 1), TAIL, RED)
	_plate(on.call(0.0, 0.22 if look.get("tail", "") == "wide" else 0.42, 0.012), minf(1.0, inner * 1.4))
	if tall:
		box(-0.12, 0.12, lerpf(b1, top, 0.74), lerpf(b1, top, 0.74) + 0.03, L - lean * 0.74, L - lean * 0.74 + 0.02, SOLID, bright)
	else:
		# The lid.
		var rows := []
		for k in 3:
			var z := lerpf(at + 0.05, L - lean, k / 2.0)
			var y := shoulder(z)
			var x := half(z, y)
			var up := 0.022 if k == 1 else 0.008
			rows.append([_v(-x, y, z), _v(-x + 0.10, y + 0.004, z), _v(-x * 0.6, y + up, z), _v(x * 0.6, y + up, z), _v(x - 0.10, y + 0.004, z), _v(x, y, z)])
		for i in 2:
			for k in 5:
				part = TRUNK if k in [1, 2, 3] else NONE
				quad(rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k], Vector3.UP, PAINT, Color.WHITE)
				if k in [1, 2, 3]:
					var d := Vector3(0, -0.03, 0)
					quad(rows[i][k] + d, rows[i][k + 1] + d, rows[i + 1][k + 1] + d, rows[i + 1][k] + d, Vector3.DOWN, SOLID, cabin * 0.7)
		part = NONE
		var x := half(at, y0)
		quad(_v(-x, y0 - 0.002, at - 0.01), _v(x, y0 - 0.002, at - 0.01), _v(x, shoulder(at + 0.05), at + 0.05), _v(-x, shoulder(at + 0.05), at + 0.05), Vector3.UP, PAINT, Color.WHITE)
		part = TRUNK
		for k in 2:
			var i := 1 if k == 0 else 4
			for q in 2:
				var a: Vector3 = rows[q][i] + Vector3(0, 0.004, 0)
				var b: Vector3 = rows[q + 1][i] + Vector3(0, 0.004, 0)
				quad(a - Vector3(0.006, 0, 0), a + Vector3(0.006, 0, 0), b + Vector3(0.006, 0, 0), b - Vector3(0.006, 0, 0), Vector3.UP, LINE, BLACK)
		if look.has("spoiler"):
			var y := tail + 0.13
			box(-tw + 0.10, tw - 0.10, y, y + 0.025, L - 0.26, L - 0.05, PAINT, Color.WHITE)
			for q: float in [-tw * 0.62, tw * 0.62]:
				box(q - 0.03, q + 0.03, tail - 0.01, y, L - 0.20, L - 0.08, PAINT, Color.WHITE)
		# The inside of the trunk.
		part = NONE
		var f := low + 0.20
		var bw := half(L - 0.3, crease) - 0.12
		var z0 := at - 0.30
		quad(_v(-bw, f, z0), _v(bw, f, z0), _v(bw, f, L - 0.06), _v(-bw, f, L - 0.06), Vector3.UP, SOLID, cabin * 0.55)
		quad(_v(-bw, f, L - 0.06), _v(bw, f, L - 0.06), _v(bw, b1 + 0.02, L - 0.06), _v(-bw, b1 + 0.02, L - 0.06), Vector3(0, 0, -1), SOLID, cabin * 0.5)
		for side: float in [-1.0, 1.0]:
			quad(_v(side * bw, f, z0), _v(side * bw, deck - 0.03, z0), _v(side * bw, tail - 0.03, L - 0.06), _v(side * bw, f, L - 0.06), Vector3(-side, 0, 0), SOLID, cabin * 0.5)
	part = NONE


## A license plate (Michigan has them only at the back): blue on white.
func _plate(at: Vector3, room: float) -> void:
	var w := minf(0.155, room * 0.5)
	var o := Vector3(0, 0, 0.004)
	quad(at + Vector3(-w, -0.078, 0), at + Vector3(w, -0.078, 0), at + Vector3(w, 0.078, 0), at + Vector3(-w, 0.078, 0), Vector3(0, 0, 1), SOLID, Color(0.78, 0.79, 0.80))
	quad(at + o + Vector3(-w, 0.045, 0), at + o + Vector3(w, 0.045, 0), at + o + Vector3(w, 0.078, 0), at + o + Vector3(-w, 0.078, 0), Vector3(0, 0, 1), SOLID, Color(0.12, 0.25, 0.50))
	write(PLATES[kind], Transform3D(Basis.IDENTITY, at + o + Vector3(0, -0.016, 0)), 0.085, SOLID, Color(0.10, 0.16, 0.36), w * 1.85)


## Block letters, `tall` meters high, in the plane of `to` with their middle at its origin.
func write(text: String, to: Transform3D, tall: float, mat: int, col: Color, most := INF) -> void:
	var px := tall / 5.0
	var wide := (text.length() * 4 - 1) * px
	var py := px
	if wide > most:
		px *= most / wide
		wide = most
	for k in text.length():
		var bits: int = FONT.get(text[k].to_upper(), 0)
		for r in 5:
			var c := 0
			while c < 3:
				if not bits >> (14 - r * 3 - c) & 1:
					c += 1
					continue
				var from := c
				while c < 3 and bits >> (14 - r * 3 - c) & 1:
					c += 1
				var x0 := (k * 4 + from) * px - wide * 0.5
				var x1 := (k * 4 + c) * px - wide * 0.5
				var y1 := tall * 0.5 - r * py
				quad(to * Vector3(x0, y1 - py, 0), to * Vector3(x1, y1 - py, 0), to * Vector3(x1, y1, 0), to * Vector3(x0, y1, 0), to.basis.z, mat, col)


func bed_floor() -> float:
	return CarCatalog.bed_floor(s)


func _bed() -> void:
	var f := bed_floor()
	var z0 := float(s.s_glass) + 0.04
	var z1 := L - 0.06
	# The back of the cab, with its window.
	var y0 := shoulder(s.s_glass)
	var x0 := half(s.s_glass, y0) - 0.03
	var y1 := high - 0.035
	_framed([_v(-x0, y0 + 0.005, s.s_glass), _v(x0, y0 + 0.005, s.s_glass), _v(roof_w, y1, s.s_back), _v(-roof_w, y1, s.s_back)], BACK_GLASS, Vector3(0, 0.1, 1), 0.10, Color.WHITE, PAINT)
	quad(_v(-hw + 0.03, f, s.s_glass), _v(hw - 0.03, f, s.s_glass), _v(x0 + 0.02, y0 + 0.005, s.s_glass), _v(-x0 - 0.02, y0 + 0.005, s.s_glass), Vector3(0, 0, 1), PAINT, Color.WHITE)
	var liner := Color(0.12, 0.12, 0.125)
	var bw := hw - 0.13
	quad(_v(-bw, f, z0), _v(bw, f, z0), _v(bw, f, z1), _v(-bw, f, z1), Vector3.UP, SOLID, liner)
	for k in 7:
		var x := lerpf(-bw + 0.12, bw - 0.12, k / 6.0)
		box(x - 0.02, x + 0.02, f, f + 0.014, z0, z1 - 0.02, SOLID, liner * 1.35)
	quad(_v(-bw, f, z0), _v(bw, f, z0), _v(bw, shoulder(z0), z0), _v(-bw, shoulder(z0), z0), Vector3(0, 0, 1), SOLID, liner)
	for side: float in [-1.0, 1.0]:
		quad(_v(side * bw, f, z0), _v(side * bw, shoulder(z0), z0), _v(side * bw, shoulder(z1), z1), _v(side * bw, f, z1), Vector3(-side, 0, 0), SOLID, liner)
		quad(_v(side * bw, shoulder(z0), z0), _side(Vector2(z0, shoulder(z0)), side), _side(Vector2(L - 0.2, shoulder(L - 0.2)), side), _v(side * bw, shoulder(L - 0.2), L - 0.2), Vector3.UP, SOLID, TRIM)
		quad(_v(side * bw, shoulder(L - 0.2), L - 0.2), _side(Vector2(L - 0.2, shoulder(L - 0.2)), side), _side(Vector2(L, shoulder(L)), side), _v(side * bw, shoulder(L), L), Vector3.UP, SOLID, TRIM)
		# Wheel wells.
		var c := float(s.axle) + float(s.base)
		box(minf(side * bw, side * (bw - 0.20)), maxf(side * bw, side * (bw - 0.20)), f, f + 0.20, c - 0.42, c + 0.42, SOLID, liner * 1.2)
		# The corner with the lights.
		var w := half(L, b1)
		var inner := bw - 0.02
		quad(_v(side * inner, b1, L), _v(side * w, b1, L), _v(side * half(L, shoulder(L)), shoulder(L), L), _v(side * inner, shoulder(L), L), Vector3(0, 0, 1), PAINT, Color.WHITE)
		part = TAIL_L if side < 0.0 else TAIL_R
		var h0 := lerpf(b1, shoulder(L), 0.30)
		var h1 := lerpf(b1, shoulder(L), 0.88)
		quad(_v(side * (inner + 0.012), h0, L + 0.012), _v(side * (w - 0.012), h0, L + 0.012), _v(side * (w - 0.02), h1, L + 0.012), _v(side * (inner + 0.012), h1, L + 0.012), Vector3(0, 0, 1), TAIL, RED)
		part = NONE
	if f - 0.04 > b1:
		quad(_v(-bw, b1 - 0.02, L - 0.03), _v(bw, b1 - 0.02, L - 0.03), _v(bw, f, L - 0.03), _v(-bw, f, L - 0.03), Vector3(0, 0, 1), PAINT, Color.WHITE * 0.8)
	part = TRUNK
	box(-bw, bw, f - 0.04, shoulder(L), L - 0.055, L, PAINT, Color.WHITE)
	box(-0.13, 0.13, shoulder(L) - 0.15, shoulder(L) - 0.10, L, L + 0.015, SOLID, TRIM)
	part = NONE
	_plate(_v(0, (b0 + b1) * 0.5, L + 0.095), 1.0)


func _underneath() -> void:
	part = NONE
	if is_truck():
		_frame_rails()
		return
	var y := low + 0.015
	var w := hw - 0.10
	for r: Array in [[0.02, float(s.axle) - float(s.r) - 0.05, w], [float(s.axle) - float(s.r) - 0.05, float(s.axle) + float(s.r) + 0.05, w - 0.30],
			[float(s.axle) + float(s.r) + 0.05, float(s.axle) + float(s.base) - float(s.r) - 0.05, w],
			[float(s.axle) + float(s.base) - float(s.r) - 0.05, float(s.axle) + float(s.base) + float(s.r) + 0.05, w - 0.30],
			[float(s.axle) + float(s.base) + float(s.r) + 0.05, L - 0.02, w]]:
		if r[1] > r[0]:
			quad(_v(-r[2], y, r[0]), _v(r[2], y, r[0]), _v(r[2], y, r[1]), _v(-r[2], y, r[1]), Vector3.DOWN, SOLID, UNDER)
	for z: float in [float(s.axle), float(s.axle) + float(s.base)]:
		tube(_v(-track(), s.r, z), _v(track(), s.r, z), 0.035, SOLID, STEEL * 0.6, 5)
	tube(_v(0.30, low - 0.02, float(s.axle) + 0.5), _v(0.36, low - 0.02, L - 0.9), 0.025, SOLID, STEEL * 0.8, 5)
	tube(_v(0.36, low - 0.03, L - 1.0), _v(0.36, low - 0.03, L - 0.5), 0.075, SOLID, STEEL * 0.8, 7, true)
	tube(_v(0.42, low + 0.0, L - 0.55), _v(0.44, low + 0.0, L + 0.04), 0.025, SOLID, STEEL * 0.8, 6)


## Hips of whoever sits there: 0 the driver, 1 beside them, 2 and 3 behind.
static func seat_of(kind_: String, n: int) -> Vector3:
	var sh := CarCatalog.shape(kind_)
	var x := float(sh.get("cab_wide", sh.wide)) * 0.5 * 0.42
	return Vector3(-x if n % 2 == 0 else x, float(sh.seat[1]), float(sh.seat[0]) + (0.0 if n < 2 else 0.86) - float(sh.long) * 0.5)


## The middle of the steering wheel, and its plane: Z points at the driver.
static func wheel_of(kind_: String) -> Transform3D:
	var hips := seat_of(kind_, 0)
	var sh := CarCatalog.shape(kind_)
	var flat: bool = sh.form == "van" or sh.get("like", "") == "van"
	return Transform3D(Basis(Vector3.RIGHT, -0.85 if flat else -0.42), hips + Vector3(0, 0.28 if flat else 0.30, -0.47 if flat else -0.50))


func _inside() -> void:
	part = NONE
	var f := low + 0.05
	var w := hw - DEEP - 0.02
	var z0 := float(s.s_cowl) - 0.05
	var hips := seat_of(kind, 0)
	var back := L - 0.08
	var rear: bool = CarCatalog.ALL[kind].seats >= 4 and (not form_is("pickup") or CarCatalog.doors(kind) == 4)
	var bench := float(s.seat[0]) + 0.86
	if form_is("sedan"):
		back = float(s.s_glass) - (0.12 if rear else 0.30)
	elif form_is("pickup"):
		back = float(s.s_glass) - 0.02
	if s.has("cargo") or s.has("rig"):
		back = L - 0.06 if is_truck() else float(s.cargo.from) - 0.05
	var cloth := cabin
	# Floor, firewall, the walls where there are no doors.
	quad(_v(-w, f, z0), _v(w, f, z0), _v(w, f, back), _v(-w, f, back), Vector3.UP, SOLID, cabin * 0.45)
	quad(_v(-w, f, z0), _v(w, f, z0), _v(w, s.cowl, z0), _v(-w, s.cowl, z0), Vector3(0, 0, 1), SOLID, cabin * 0.4)
	for side: float in [-1.0, 1.0]:
		_panel(_strip(z0, s.s_door[0], low + 0.03), side, SOLID, cabin * 0.7, DEEP)
		if back > float(s.s_door[-1]) + 0.05:
			_panel(_strip(s.s_door[-1], back, low + 0.03), side, SOLID, cabin * 0.8, DEEP)
	if form_is("sedan"):
		var y := shoulder(back) - 0.03
		quad(_v(-w, f, back), _v(w, f, back), _v(w, y, back), _v(-w, y, back), Vector3(0, 0, -1), SOLID, cabin * 0.8)
		quad(_v(-w, y, back - 0.02), _v(w, y, back - 0.02), _v(w, shoulder(s.s_glass) - 0.01, s.s_glass), _v(-w, shoulder(s.s_glass) - 0.01, s.s_glass), Vector3.UP, SOLID, cabin * 0.7)
	elif s.has("cargo") or s.has("rig"):
		# The wall behind the seats, up to the roof.
		var x := roof_w - 0.03
		quad(_v(-w, f, back), _v(w, f, back), _v(w, shoulder(back), back), _v(-w, shoulder(back), back), Vector3(0, 0, -1), SOLID, cabin * 0.8)
		quad(_v(-w, shoulder(back), back), _v(w, shoulder(back), back), _v(x, high - 0.06, back), _v(-x, high - 0.06, back), Vector3(0, 0, -1), SOLID, cabin * 0.9)
		if not is_truck():
			_hatch(back - 0.004, f, -1.0, cabin * 0.62)
	elif form_is("pickup"):
		quad(_v(-w, f, back), _v(w, f, back), _v(w, shoulder(back), back), _v(-w, shoulder(back), back), Vector3(0, 0, -1), SOLID, cabin * 0.8)
	# The dash.
	var top: float = float(s.cowl) - 0.015
	var d := float(s.seat[0]) - 0.66
	d = maxf(d, float(s.s_cowl) + 0.10)
	var dash := cabin * 0.72
	loft([[_v(-w, top - 0.34, d - 0.10), _v(-w, top - 0.20, d), _v(-w, top - 0.03, d - 0.02), _v(-w, top, d - 0.10), _v(-w, top, s.s_cowl), _v(-w, top - 0.34, s.s_cowl)],
		[_v(w, top - 0.34, d - 0.10), _v(w, top - 0.20, d), _v(w, top - 0.03, d - 0.02), _v(w, top, d - 0.10), _v(w, top, s.s_cowl), _v(w, top - 0.34, s.s_cowl)]], SOLID, dash, true, false)
	box(hips.x - 0.21, hips.x + 0.21, top - 0.02, top + 0.045, d - 0.16, d + 0.01, SOLID, dash * 0.8)
	quad(_v(hips.x - 0.19, top - 0.13, d + 0.006), _v(hips.x + 0.19, top - 0.13, d + 0.006), _v(hips.x + 0.19, top - 0.015, d - 0.01), _v(hips.x - 0.19, top - 0.015, d - 0.01), Vector3(0, 0, 1), SOLID, BLACK)
	for k in 3:
		var x := hips.x + (k - 1) * 0.115
		var r := 0.048 if k == 1 else 0.036
		var ring := []
		for q in 8:
			ring.append(_v(x + cos(TAU * q / 8.0) * r, top - 0.072 + sin(TAU * q / 8.0) * r, d + 0.012 - sin(TAU * q / 8.0) * 0.004))
		for q in range(1, 7):
			tri(ring[0], ring[q], ring[q + 1], Vector3(0, 0, 1), GLOW, Color(0.62, 0.62, 0.56))
	box(-0.11, 0.13, top - 0.32, top - 0.06, d - 0.02, d + 0.015, SOLID, BLACK * 1.1)            # radio and heater
	box(-0.08, 0.10, top - 0.13, top - 0.09, d + 0.015, d + 0.02, GLOW, Color(0.20, 0.34, 0.24))
	for q: float in [-0.05, 0.01, 0.07]:
		box(q - 0.012, q + 0.012, top - 0.22, top - 0.195, d + 0.015, d + 0.03, SOLID, STEEL)
	box(w * 0.30, w * 0.86, top - 0.27, top - 0.12, d - 0.012, d + 0.008, SOLID, dash * 1.25)          # glove box
	# Seats.
	for n in (2 if CarCatalog.ALL[kind].seats > 1 else 1):
		_seat(seat_of(kind, n), 0.25 if hw > 0.86 else 0.23, cloth)
	if rear:
		var y: float = float(s.seat[1]) + 0.02
		for at: float in ([bench, bench + 0.90] if CarCatalog.ALL[kind].seats > 7 and bench + 1.3 < back else [bench]):
			box(-w + 0.08, w - 0.08, f, y - 0.03, at - 0.36, at + 0.10, SOLID, cloth)
			loft([[_v(-w + 0.08, y - 0.04, at + 0.06), _v(w - 0.08, y - 0.04, at + 0.06), _v(w - 0.08, y - 0.04, at + 0.20), _v(-w + 0.08, y - 0.04, at + 0.20)],
				[_v(-w + 0.10, y + 0.52, at + 0.20), _v(w - 0.10, y + 0.52, at + 0.20), _v(w - 0.10, y + 0.52, at + 0.29), _v(-w + 0.10, y + 0.52, at + 0.29)]], SOLID, cloth)
	if s.has("rear_side"):
		box(-w + 0.08, w - 0.08, f, float(s.seat[1]), back - 0.40, back - 0.02, SOLID, cloth)
	if kind == "ambulance":
		box(-0.32, 0.28, f + 0.35, f + 0.47, float(s.seat[0]) + 0.75, back - 0.45, SOLID, Color(0.70, 0.72, 0.70))
		box(-0.30, 0.26, f + 0.05, f + 0.35, float(s.seat[0]) + 0.95, back - 0.65, SOLID, STEEL)
		box(w - 0.38, w - 0.04, f, f + 1.10, float(s.seat[0]) + 0.70, back - 0.30, SOLID, Color(0.62, 0.64, 0.64))
	# Steering wheel, lever.
	part = STEERING
	_steering(wheel_of(kind))
	part = NONE
	var c := wheel_of(kind)
	tube(c.origin, _v(hips.x, top - 0.20, d - 0.05), 0.022, SOLID, BLACK, 5)
	if look.has("chrome") or form_is("van") or form_is("pickup") or form_is("wagon"):
		tube(c.origin + Vector3(0.02, -0.03, -0.05), c.origin + Vector3(0.20, 0.08, -0.03), 0.009, SOLID, CHROME, 5)
	else:
		box(-0.09, 0.09, f, f + 0.16, float(s.seat[0]) - 0.55, float(s.seat[0]) + 0.20, SOLID, cabin * 0.6)
		tube(_v(0, f + 0.15, float(s.seat[0]) - 0.36), _v(0, f + 0.33, float(s.seat[0]) - 0.30), 0.010, SOLID, CHROME, 5)
		box(-0.022, 0.022, f + 0.31, f + 0.37, float(s.seat[0]) - 0.32, float(s.seat[0]) - 0.27, SOLID, BLACK)
	# The mirror.
	box(-0.11, 0.11, high - 0.17, high - 0.115, float(s.s_roof) + 0.03, float(s.s_roof) + 0.055, SOLID, BLACK)


func _steering(at: Transform3D) -> void:
	var r := 0.185
	var ring := []
	for q in 14:
		var a := TAU * q / 14.0
		var c := Vector3(cos(a) * r, sin(a) * r, 0)
		var o := c.normalized()
		var sect := []
		for e in 4:
			var b := TAU * e / 4.0
			sect.append(at * (c + (o * cos(b) + Vector3.BACK * sin(b)) * 0.014))
		ring.append(sect)
	ring.append(ring[0])
	loft(ring, SOLID, BLACK * 1.1, true, false)
	for a: float in [PI, 0.0, -PI * 0.5]:
		var d := Vector3(cos(a), sin(a), 0)
		var side := d.cross(Vector3.BACK) * 0.018
		quad(at * (side + Vector3(0, 0, -0.01)), at * (-side + Vector3(0, 0, -0.01)), at * (d * r - side), at * (d * r + side), at.basis.z, SOLID, BLACK)
		quad(at * (side + Vector3(0, 0, -0.01)), at * (-side + Vector3(0, 0, -0.01)), at * (d * r - side), at * (d * r + side), -at.basis.z, SOLID, BLACK)
	tube(at * Vector3(0, 0, -0.03), at * Vector3(0, 0, 0.012), 0.055, SOLID, BLACK * 1.2, 8, true)


func _seat(hips: Vector3, w: float, col: Color) -> void:
	var f := low + 0.05
	var z := hips.z + zero
	var y := hips.y - 0.02
	box(hips.x - w, hips.x + w, y - 0.13, y, z - 0.34, z + 0.14, SOLID, col)
	box(hips.x - w * 0.8, hips.x + w * 0.8, f, y - 0.13, z - 0.24, z + 0.12, SOLID, BLACK)
	loft([[_v(hips.x - w, y - 0.04, z + 0.08), _v(hips.x + w, y - 0.04, z + 0.08), _v(hips.x + w, y - 0.04, z + 0.20), _v(hips.x - w, y - 0.04, z + 0.20)],
		[_v(hips.x - w * 0.92, y + 0.56, z + 0.24), _v(hips.x + w * 0.92, y + 0.56, z + 0.24), _v(hips.x + w * 0.92, y + 0.56, z + 0.33), _v(hips.x - w * 0.92, y + 0.56, z + 0.33)]], SOLID, col)
	box(hips.x - 0.12, hips.x + 0.12, y + 0.59, y + 0.76, z + 0.26, z + 0.33, SOLID, col * 0.9)


## Tire and rim. `side`: the way out.
func _wheel(at: Vector3, side: float) -> void:
	var r: float = s.r
	var wide: float = s.get("tire", 0.105 if hw < 0.95 else 0.12)
	var rim := r * (0.62 if not form_is("sedan") or hw > 0.9 else 0.66)
	var n := 14
	var ring := func(x: float, rr: float) -> Array:
		var out := []
		for k in n:
			out.append(at + Vector3(side * x, sin(TAU * k / n) * rr, cos(TAU * k / n) * rr))
		return out
	loft([ring.call(-wide, r * 0.93), ring.call(-wide * 0.72, r), ring.call(wide * 0.72, r), ring.call(wide, r * 0.93)], SOLID, TYRE, true, false)
	var out := Vector3(side, 0, 0)
	var disc := func(x0: float, r0: float, x1: float, r1: float, dir: Vector3, col: Color) -> void:
		var a: Array = ring.call(x0, r0)
		var b: Array = ring.call(x1, r1)
		for k in n:
			quad(a[k], a[(k + 1) % n], b[(k + 1) % n], b[k], dir, SOLID, col)
	disc.call(wide, r * 0.93, wide * 0.88, rim, out, TYRE)
	disc.call(-wide, r * 0.93, -wide * 0.8, r * 0.3, -out, UNDER)
	var metal := CarArmy.RIM if look.has("army") else CHROME * 0.86 if look.has("chrome") or CarCatalog.ALL[kind]["class"] == CarCatalog.SPORT else STEEL * 1.15
	disc.call(wide * 0.88, rim, wide * 0.52, rim * 0.88, out, metal)
	disc.call(wide * 0.52, rim * 0.88, wide * 0.66, rim * 0.30, out, metal * 0.9)
	disc.call(wide * 0.66, rim * 0.30, wide * 0.80, 0.0, out, metal * 1.1)
	# Holes, so that one sees it turn.
	for k in 5:
		var a := TAU * k / 5.0
		var c := at + Vector3(side * wide * 0.615, sin(a) * rim * 0.62, cos(a) * rim * 0.62)
		var u := Vector3(0, sin(a), cos(a)) * rim * 0.15
		var v := Vector3(0, cos(a), -sin(a)) * rim * 0.17
		quad(c + u * 0.9 - v, c + u * 0.9 + v, c - u - v * 0.7, c - u + v * 0.7, out, SOLID, BLACK)
		quad(c + u * 0.9 - v, c + u * 0.9 + v, c - u + v * 0.7, c - u - v * 0.7, out, SOLID, BLACK)


func _extras() -> void:
	part = NONE
	var a: float = s.s_roof
	var b: float = s.s_back
	if look.has("stripe") or look.has("wood"):
		for side: float in [-1.0, 1.0]:
			var cuts: Array = [0.30] + (s.s_door as Array) + [L - 0.22]
			for k in cuts.size() - 1:
				part = NONE
				if k > 0 and k < cuts.size() - 2:
					part = (DOOR_FL if side < 0.0 else DOOR_FR) + (k - 1) * 2
				var y0 := crease - 0.02
				var y1 := func(z: float) -> float: return minf(shoulder(z) - 0.09, crease + 0.19)
				var col: Color = WOOD
				if look.has("wood"):
					y0 = low + 0.20
				else:
					col = CarCatalog.COLORS[look.stripe]
				var c0: float = cuts[k] + 0.012
				var c1: float = cuts[k + 1] - 0.012
				_panel(PackedVector2Array([Vector2(c0, y0), Vector2(c1, y0), Vector2(c1, y1.call(c1)), Vector2(c0, y1.call(c0))]), side, SOLID, col, 0.0, 0.006)
	part = NONE
	if look.has("rack"):
		for side: float in [-1.0, 1.0]:
			var x := side * roof_w * 0.80
			box(x - 0.015, x + 0.015, high + 0.045, high + 0.075, a + 0.35, b - 0.15, SOLID, TRIM)
			for z: float in [a + 0.38, (a + b) * 0.5, b - 0.18]:
				box(x - 0.015, x + 0.015, high - 0.02, high + 0.05, z - 0.03, z + 0.03, SOLID, TRIM)
		for z: float in [a + 0.75, b - 0.50]:
			box(-roof_w * 0.80, roof_w * 0.80, high + 0.05, high + 0.07, z - 0.02, z + 0.02, SOLID, TRIM)
	if look.has("steps"):
		var d: Array = s.s_door
		for side: float in [-1.0, 1.0]:
			box(minf(side * (hw - 0.06), side * (hw + 0.07)), maxf(side * (hw - 0.06), side * (hw + 0.07)), low - 0.035, low + 0.015, d[0] + 0.02, minf(float(d[-1]), float(s.axle) + float(s.base) - float(s.r) - 0.10), SOLID, CHROME * 0.8 if look.has("chrome") and form_is("pickup") else TRIM)
	if look.has("vents"):
		for side: float in [-1.0, 1.0]:
			var z := float(s.axle) + float(s.r) + 0.14
			_panel(PackedVector2Array([Vector2(z, crease - 0.16), Vector2(z + 0.24, crease - 0.16), Vector2(z + 0.34, crease + 0.10), Vector2(z + 0.04, crease + 0.10)]), side, SOLID, BLACK, 0.0, 0.006)
	if look.has("toolbox"):
		var z := float(s.s_glass) + 0.07
		var y := shoulder(z)
		box(-hw + 0.06, hw - 0.06, y + 0.005, y + 0.10, z, z + 0.52, SOLID, CHROME * 0.85)
		box(-hw + 0.15, hw - 0.15, y - 0.26, y + 0.01, z + 0.02, z + 0.50, SOLID, CHROME * 0.75)
		for side: float in [-1.0, 1.0]:
			box(side * 0.55 - 0.05, side * 0.55 + 0.05, y + 0.03, y + 0.07, z + 0.52, z + 0.535, SOLID, BLACK)
	var m := a + 0.42
	if look.has("bar"):
		box(-0.56, 0.56, high - 0.01, high + 0.03, m - 0.10, m + 0.10, SOLID, BLACK)
		box(-0.55, -0.10, high + 0.03, high + 0.13, m - 0.11, m + 0.11, GLOW, Color(0.50, 0.05, 0.05))
		box(0.10, 0.55, high + 0.03, high + 0.13, m - 0.11, m + 0.11, GLOW, Color(0.06, 0.12, 0.50) if not kind in ["ambulance", "fire_brush"] else Color(0.50, 0.05, 0.05))
		box(-0.10, 0.10, high + 0.03, high + 0.11, m - 0.09, m + 0.09, SOLID, CHROME)
	if look.has("bubble"):
		tube(Vector3(0, high - 0.01, m - zero), Vector3(0, high + 0.05, m - zero), 0.13, SOLID, CHROME, 10, true)
		tube(Vector3(0, high + 0.05, m - zero), Vector3(0, high + 0.19, m - zero), 0.105, GLOW, Color(0.55, 0.05, 0.05), 10, true)
	if look.has("sign"):
		box(-0.26, 0.26, high - 0.01, high + 0.17, m - 0.07, m + 0.07, GLOW, Color(0.80, 0.78, 0.66))
		for turn: float in [0.0, PI]:
			write("TAXI", Transform3D(Basis(Vector3.UP, turn), Vector3(0, high + 0.085, m - zero) + Basis(Vector3.UP, turn).z * 0.076), 0.11, SOLID, BLACK, 0.46)
	if look.has("skid"):
		CarRigs.skid(self)
	if look.has("army"):
		CarArmy.fit(self, true)
	# What it says on the sides.
	var words: String = look.get("words", "")
	if words == "" or words == "TAXI" or is_truck() or s.has("cargo"):
		return
	var d: Array = s.s_door
	var on := (float(d[0]) + float(d[1])) * 0.5
	var y := (crease + shoulder(on)) * 0.5
	var tall := 0.13
	var col := Color(0.88, 0.88, 0.85)
	var most := float(d[1]) - float(d[0]) - 0.20
	if kind == "ambulance":
		on = (float(d[1]) + L) * 0.5
		y = 1.52
		tall = 0.24
		most = L - float(d[1]) - 0.6
		col = Color(0.55, 0.10, 0.08)
	for side: float in [-1.0, 1.0]:
		if tall < 0.2:
			part = DOOR_FL if side < 0.0 else DOOR_FR
		var x := half(on, y) + 0.012
		if y > shoulder(on):
			x = lerpf(half(on, shoulder(on)) - 0.012, roof_w, (y - shoulder(on)) / (high - 0.035 - shoulder(on))) + 0.02
		var up := Vector3(side * -0.06, 1, 0).normalized() if y > shoulder(on) else Vector3.UP
		var right := Vector3(0, 0, -side)
		write(words.split(" ")[-1] if tall < 0.2 else words, Transform3D(Basis(right, up, right.cross(up)), _v(side * x, y, on)), tall, SOLID, col, most)
	part = NONE


# ------------------------------------------------------------------ the far model

## The same car with some hundred triangles: no gaps, no inside, dark windows.
func _far() -> void:
	var four: bool = (s.s_door as Array).size() == 3
	var cuts := [0.16 if s.has("hull") else 0.0, 0.5, float(s.s_cowl), float(s.s_glass), L - 0.4, L]
	cuts.sort()
	for side: float in [-1.0, 1.0]:
		for k in cuts.size() - 1:
			if cuts[k + 1] - cuts[k] < 0.02:
				continue
			for y: Array in [[low, crease], [crease, -1.0]]:
				var a := Vector2(cuts[k], y[0])
				var b := Vector2(cuts[k + 1], y[0])
				var c := Vector2(cuts[k + 1], y[1] if y[1] > 0.0 else shoulder(cuts[k + 1]))
				var d := Vector2(cuts[k], y[1] if y[1] > 0.0 else shoulder(cuts[k]))
				var lower: bool = y[1] > 0.0
				var col := Color.WHITE
				if lower and two:
					col = CarCatalog.COLORS[look.two]
				elif lower and look.has("cladding"):
					col = TRIM
				elif look.has("wood") and lower:
					col = WOOD
				quad(_side(a, side), _side(b, side), _side(c, side), _side(d, side), Vector3(side, 0, 0), PAINT if col == Color.WHITE else SOLID, col)
		if look.has("stripe"):
			var o := Vector3(side * 0.02, 0, 0)
			quad(_side(Vector2(0.5, crease), side) + o, _side(Vector2(L - 0.4, crease), side) + o, _side(Vector2(L - 0.4, crease + 0.18), side) + o, _side(Vector2(0.5, crease + 0.18), side) + o, Vector3(side, 0, 0), SOLID, CarCatalog.COLORS[look.stripe])
		# Wheels: dark discs a little outside of the arch.
		for z: float in ([float(s.axle)] if is_truck() else [float(s.axle), float(s.axle) + float(s.base)]):
			part = (TIRE_FL if z == float(s.axle) else TIRE_RL) + (0 if side < 0.0 else 1)
			for q: Array in [[float(s.r) + 0.05, 0.004, UNDER], [float(s.r), 0.012, TYRE], [float(s.r) * 0.6, 0.02, STEEL]]:
				var ring := []
				for k in 8:
					var p := Vector2(z, s.r) + Vector2.from_angle(TAU * (k + 0.5) / 8.0) * float(q[0])
					ring.append(_v(side * (half(z, maxf(p.y, low)) + float(q[1])), p.y, p.x))
				if q[2] == UNDER:
					part = NONE
				for k in range(1, 7):
					tri(ring[0], ring[k], ring[k + 1], Vector3(side, 0, 0), SOLID, q[2])
				part = (TIRE_FL if z == float(s.axle) else TIRE_RL) + (0 if side < 0.0 else 1)
			part = NONE
		_windows(side, four, false)
	var nose: float = s.nose
	var w0 := half(0.0, b1)
	var bright := CHROME if look.has("chrome") else TRIM
	var ends := [[0.0, -1.0, nose], [L, 1.0, shoulder(L)]]
	if s.has("hull"):
		ends = [ends[1]] if s.hull in ["wagon", "bed"] else []
	elif is_truck() or s.has("cargo"):
		ends = [ends[0]]
	for e: Array in ends:
		var out := Vector3(0, 0, e[1])
		var w := half(e[0], b1)
		quad(_v(-w, b1, e[0]), _v(w, b1, e[0]), _v(w, e[2], e[0]), _v(-w, e[2], e[0]), out, PAINT, Color.WHITE)
		box(-w, w, b0, b1, float(e[0]) - 0.07, float(e[0]) + 0.07, PAINT if look.has("bumper") else SOLID, Color.WHITE if look.has("bumper") else bright)
		quad(_v(-w, low, e[0]), _v(w, low, e[0]), _v(w, b0, e[0]), _v(-w, b0, e[0]), out, SOLID, UNDER)
		var y0 := lerpf(b1, e[2], 0.25)
		var y1 := lerpf(b1, e[2], 0.85)
		var z: float = e[0] + e[1] * 0.02
		for side: float in [-1.0, 1.0]:
			part = (HEAD_L if e[1] < 0.0 else TAIL_L) + (0 if side < 0.0 else 1)
			quad(_v(side * w * 0.55, y0, z), _v(side * w * 0.97, y0, z), _v(side * w * 0.96, y1, z), _v(side * w * 0.55, y1, z), out, LAMP if e[1] < 0.0 else TAIL, LENS if e[1] < 0.0 else RED)
			part = NONE
		if e[1] > 0.0 and look.get("tail", "") == "wide":
			quad(_v(-w * 0.55, lerpf(y0, y1, 0.4), z), _v(w * 0.55, lerpf(y0, y1, 0.4), z), _v(w * 0.55, y1, z), _v(-w * 0.55, y1, z), out, TAIL, RED)
		if e[1] < 0.0 and look.get("grille", "") == "split":
			quad(_v(-w * 0.95, lerpf(y0, y1, 0.42), z - 0.01), _v(w * 0.95, lerpf(y0, y1, 0.42), z - 0.01), _v(w * 0.95, lerpf(y0, y1, 0.62), z - 0.01), _v(-w * 0.95, lerpf(y0, y1, 0.62), z - 0.01), out, SOLID, CHROME if look.has("chrome") else STEEL)
		if e[1] < 0.0 and look.get("grille", "") != "none":
			quad(_v(-w0 * 0.45, y0, z), _v(w0 * 0.45, y0, z), _v(w0 * 0.45, y1, z), _v(-w0 * 0.45, y1, z), out, SOLID, BLACK)
	# Hood, windshield, roof, rear window, trunk or bed.
	var yc := shoulder(s.s_cowl)
	var wc := half(s.s_cowl, yc)
	if s.has("hull"):
		CarBumVee.draw(self, false)
	else:
		quad(_v(-half(0.0, nose), nose, 0.0), _v(half(0.0, nose), nose, 0.0), _v(wc, yc, s.s_cowl), _v(-wc, yc, s.s_cowl), Vector3.UP, PAINT, Color.WHITE)
	var y1 := high - 0.035
	quad(_v(-wc, yc, s.s_cowl), _v(wc, yc, s.s_cowl), _v(roof_w, y1, s.s_roof), _v(-roof_w, y1, s.s_roof), Vector3(0, 0.4, -1), SOLID, GLASS)
	quad(_v(-roof_w, y1 + 0.02, s.s_roof), _v(roof_w, y1 + 0.02, s.s_roof), _v(roof_w, y1 + 0.02, s.s_back), _v(-roof_w, y1 + 0.02, s.s_back), Vector3.UP, PAINT if not look.has("vinyl") else SOLID, Color.WHITE if not look.has("vinyl") else TRIM)
	var yd := shoulder(s.s_glass)
	var wd := half(s.s_glass, yd)
	if look.has("army"):
		CarArmy.fit(self, false)
	if s.get("hull", "") in ["slant", "camper"]:
		return
	if s.has("cargo"):
		_cargo_outside(false)
		return
	if s.has("rig"):
		CarRigs.draw(self, false)
		return
	quad(_v(-wd, yd, s.s_glass), _v(wd, yd, s.s_glass), _v(roof_w, y1, s.s_back), _v(-roof_w, y1, s.s_back), Vector3(0, 0.3, 1), SOLID, GLASS)
	if form_is("pickup"):
		var f := bed_floor()
		quad(_v(-wd, f, s.s_glass), _v(wd, f, s.s_glass), _v(wd, yd, s.s_glass), _v(-wd, yd, s.s_glass), Vector3(0, 0, 1), PAINT, Color.WHITE)
		quad(_v(-hw + 0.1, f, s.s_glass), _v(hw - 0.1, f, s.s_glass), _v(hw - 0.1, f, L), _v(-hw + 0.1, f, L), Vector3.UP, SOLID, TRIM)
		for side: float in [-1.0, 1.0]:
			quad(_v(side * (hw - 0.1), f, s.s_glass), _v(side * (hw - 0.1), yd, s.s_glass), _v(side * (hw - 0.1), shoulder(L), L), _v(side * (hw - 0.1), f, L), Vector3(-side, 0, 0), SOLID, TRIM)
			quad(_v(side * (hw - 0.1), yd, s.s_glass), _v(side * wd, yd, s.s_glass), _v(side * half(L, shoulder(L)), shoulder(L), L), _v(side * (hw - 0.1), shoulder(L), L), Vector3.UP, SOLID, TRIM)
		quad(_v(-hw + 0.1, f, L - 0.05), _v(hw - 0.1, f, L - 0.05), _v(hw - 0.1, shoulder(L), L - 0.05), _v(-hw + 0.1, shoulder(L), L - 0.05), Vector3(0, 0, -1), SOLID, TRIM)
	else:
		var wt := half(L, shoulder(L))
		quad(_v(-wd, yd, s.s_glass), _v(wd, yd, s.s_glass), _v(wt, shoulder(L), L), _v(-wt, shoulder(L), L), Vector3.UP, PAINT, Color.WHITE)
	if look.has("stripes"):
		var c := _stripe_color()
		for x: float in [-0.20, 0.20]:
			quad(_v(x - 0.10, nose + 0.012, 0.0), _v(x + 0.10, nose + 0.012, 0.0), _v(x + 0.10, yc + 0.012, s.s_cowl), _v(x - 0.10, yc + 0.012, s.s_cowl), Vector3.UP, SOLID, c)
			quad(_v(x - 0.10, y1 + 0.032, float(s.s_roof) + 0.05), _v(x + 0.10, y1 + 0.032, float(s.s_roof) + 0.05), _v(x + 0.10, y1 + 0.032, float(s.s_back) - 0.05), _v(x - 0.10, y1 + 0.032, float(s.s_back) - 0.05), Vector3.UP, SOLID, c)
	if look.has("bar"):
		var m := float(s.s_roof) + 0.42
		box(-0.55, 0.0, high - 0.02, high + 0.13, m - 0.11, m + 0.11, GLOW, Color(0.50, 0.05, 0.05))
		box(0.0, 0.55, high - 0.02, high + 0.13, m - 0.11, m + 0.11, GLOW, Color(0.06, 0.12, 0.50) if not kind in ["ambulance", "fire_brush"] else Color(0.50, 0.05, 0.05))
	elif look.has("bubble") or look.has("sign"):
		var m := float(s.s_roof) + 0.42
		box(-0.11 if look.has("bubble") else -0.26, 0.11 if look.has("bubble") else 0.26, high - 0.02, high + 0.17, m - 0.09, m + 0.09, GLOW, Color(0.55, 0.05, 0.05) if look.has("bubble") else Color(0.80, 0.78, 0.66))


# ------------------------------------------------------------------ backs one can walk into

const PLANK := Color(0.40, 0.30, 0.19)
const WALL := Color(0.66, 0.66, 0.63)


## Half the width of the outside at a height, at the very back.
func _outer(y: float) -> float:
	if is_truck():
		return float(s.wide) * 0.5
	if y <= shoulder(L):
		return half(L, y)
	return lerpf(half(L, shoulder(L)) - 0.012, roof_w, clampf((y - shoulder(L)) / (high - 0.035 - shoulder(L)), 0.0, 1.0)) - 0.03 * clampf((y - high) / (float(s.high) - high), 0.0, 1.0)


## A doorway with a shut door, in the wall between the seats and the back. way: which way one looks at it from, along the car.
func _hatch(at: float, y: float, way: float, col: Color) -> void:
	var x0 := -0.02
	var x1 := 0.66
	var out := Vector3(0, 0, way)
	var top := minf(y + 1.90, high - 0.09)
	quad(_v(x0, y + 0.02, at), _v(x1, y + 0.02, at), _v(x1, top, at), _v(x0, top, at), out, SOLID, col)
	for e: Array in [[x0 - 0.03, x0, y + 0.02, top + 0.03], [x1, x1 + 0.03, y + 0.02, top + 0.03], [x0, x1, top, top + 0.03]]:
		quad(_v(e[0], e[2], at + way * 0.004), _v(e[1], e[2], at + way * 0.004), _v(e[1], e[3], at + way * 0.004), _v(e[0], e[3], at + way * 0.004), out, SOLID, STEEL * 0.8)
	box(x0 + 0.05, x0 + 0.09, y + 0.92, y + 1.08, minf(at, at + way * 0.04), maxf(at, at + way * 0.04), SOLID, STEEL)


## What is around the room in the back: the box of a truck, or what a van has above its cabin; the frame of the door, the door,
## the lights and what is written on it.
func _cargo_outside(near: bool) -> void:
	var c: Dictionary = s.cargo
	var top := float(s.high)
	var end := float(s.long)
	part = NONE
	if is_truck():
		_truck_box(near)
	else:
		_high_roof(near)
	# The back: a frame around the opening.
	var z := end - 0.03
	var open_x := float(c.half) - 0.05
	var sill := float(c.floor)
	var lintel := float(c.lintel)
	var out := Vector3(0, 0, 1)
	var foot := sill - 0.14 if is_truck() else b1
	var mat := SOLID if is_truck() else PAINT
	var col := STEEL * 1.35 if is_truck() else Color.WHITE
	var ys: Array = [foot, sill, lintel, top - 0.05]
	if not is_truck():
		ys.append_array([crease, shoulder(L), high])
		ys.sort()
	for i in ys.size() - 1:
		var y0: float = ys[i]
		var y1: float = ys[i + 1]
		if y1 - y0 < 0.005:
			continue
		if y1 > sill + 0.01 and y0 < lintel - 0.01:
			for side: float in [-1.0, 1.0]:
				quad(_v(side * open_x, y0, z), _v(side * _outer(y0), y0, z), _v(side * _outer(y1), y1, z), _v(side * open_x, y1, z), out, mat, col)
		else:
			quad(_v(-_outer(y0), y0, z), _v(_outer(y0), y0, z), _v(_outer(y1), y1, z), _v(-_outer(y1), y1, z), out, mat, col)
	var deep := z - 0.05
	if near:
		for side: float in [-1.0, 1.0]:
			quad(_v(side * open_x, sill, z), _v(side * open_x, lintel, z), _v(side * open_x, lintel, float(c.to) - 0.02), _v(side * open_x, sill, float(c.to) - 0.02), Vector3(-side, 0, 0), SOLID, STEEL)
		quad(_v(-open_x, lintel, z), _v(open_x, lintel, z), _v(open_x, lintel, float(c.to) - 0.02), _v(-open_x, lintel, float(c.to) - 0.02), Vector3.DOWN, SOLID, STEEL)
		quad(_v(-open_x, sill + 0.002, z), _v(open_x, sill + 0.002, z), _v(open_x, sill + 0.002, float(c.to) - 0.02), _v(-open_x, sill + 0.002, float(c.to) - 0.02), Vector3.UP, SOLID, STEEL * 0.8)
	else:
		# One sees no more than darkness when it is open.
		quad(_v(-open_x, sill, deep - 0.05), _v(open_x, sill, deep - 0.05), _v(open_x, lintel, deep - 0.05), _v(-open_x, lintel, deep - 0.05), out, SOLID, BLACK * 0.6)
	# The door.
	part = TRUNK
	var white := Color.WHITE
	quad(_v(-open_x, sill, deep), _v(open_x, sill, deep), _v(open_x, lintel, deep), _v(-open_x, lintel, deep), out, PAINT, white * 0.94)
	if near:
		quad(_v(-open_x, sill, deep - 0.03), _v(open_x, sill, deep - 0.03), _v(open_x, lintel, deep - 0.03), _v(-open_x, lintel, deep - 0.03), -out, INDOORS, WALL * 0.9)
		if c.door == "barn":
			quad(_v(-0.007, sill, deep + 0.003), _v(0.007, sill, deep + 0.003), _v(0.007, lintel, deep + 0.003), _v(-0.007, lintel, deep + 0.003), out, LINE, BLACK)
			box(0.05, 0.08, sill + 0.55, sill + 0.80, deep, deep + 0.025, SOLID, TRIM)
			for side: float in [-1.0, 1.0]:
				quad(_v(side * 0.12, shoulder(L) + 0.12, deep + 0.003), _v(side * (open_x - 0.10), shoulder(L) + 0.12, deep + 0.003), _v(side * (open_x - 0.10), high - 0.10, deep + 0.003), _v(side * 0.12, high - 0.10, deep + 0.003), out, SOLID, GLASS)
				quad(_v(side * 0.12, shoulder(L) + 0.12, deep - 0.033), _v(side * (open_x - 0.10), shoulder(L) + 0.12, deep - 0.033), _v(side * (open_x - 0.10), high - 0.10, deep - 0.033), _v(side * 0.12, high - 0.10, deep - 0.033), -out, INDOORS, GLASS * 1.6)
		else:
			var n := 5
			for k in range(1, n):
				var y := lerpf(sill, lintel, k / float(n))
				quad(_v(-open_x, y - 0.007, deep + 0.003), _v(open_x, y - 0.007, deep + 0.003), _v(open_x, y + 0.007, deep + 0.003), _v(-open_x, y + 0.007, deep + 0.003), out, LINE, BLACK)
				quad(_v(-open_x, y - 0.007, deep - 0.033), _v(open_x, y - 0.007, deep - 0.033), _v(open_x, y + 0.007, deep - 0.033), _v(-open_x, y + 0.007, deep - 0.033), -out, INDOORS, WALL * 0.45)
			box(-0.10, 0.10, sill + 0.10, sill + 0.15, deep, deep + 0.03, SOLID, STEEL)
			box(-0.02, 0.02, sill + 0.02, sill + 0.30, deep, deep + 0.012, SOLID, STEEL * 0.8)
	part = NONE
	# Bumper, lights, plate.
	var w := _outer(foot)
	if is_truck():
		var by := maxf(low - 0.02, 0.40)
		box(-w + 0.06, w - 0.06, by, by + 0.13, end - 0.10, end + 0.06, SOLID, STEEL)
		for side: float in ([-1.0, 1.0] if near else []):
			box(side * 0.75 - 0.03, side * 0.75 + 0.03, by + 0.13, foot, end - 0.10, end - 0.04, SOLID, STEEL * 0.8)
	else:
		_bumper(L, 1.0, TRIM) if near else box(-w, w, b0, b1, L - 0.07, L + 0.07, SOLID, TRIM)
		quad(_v(-w, low, L), _v(w, low, L), _v(w, b1, L), _v(-w, b1, L), out, SOLID, UNDER)
	for side: float in [-1.0, 1.0]:
		var x0 := side * (open_x + 0.015)
		var x1 := side * (_outer(sill + 0.3) - 0.012)
		var y0 := sill + 0.12
		var y1 := y0 + 0.38
		if is_truck():
			x0 = side * (w - 0.34)
			x1 = side * (w - 0.04)
			y0 = foot + 0.022
			y1 = sill - 0.022
		if near:
			quad(_v(x0, y0 - 0.015, z + 0.004), _v(x1, y0 - 0.015, z + 0.004), _v(x1, y1 + 0.015, z + 0.004), _v(x0, y1 + 0.015, z + 0.004), out, SOLID, BLACK)
		var xm := lerpf(x0, x1, 0.62) if is_truck() else x1
		var ym := y1 if is_truck() else lerpf(y0, y1, 0.62)
		part = TAIL_L if side < 0.0 else TAIL_R
		quad(_v(x0, y0, z + 0.014), _v(xm, y0, z + 0.014), _v(xm, ym, z + 0.014), _v(x0, ym, z + 0.014), out, TAIL, RED)
		if near:
			quad(_v(xm if is_truck() else x0, y0 if is_truck() else ym, z + 0.014), _v(x1, y0 if is_truck() else ym, z + 0.014), _v(x1, y1, z + 0.014), _v(xm if is_truck() else x0, y1, z + 0.014), out, BLINK, AMBER)
		part = NONE
		# Small ones up at the corners.
		if near:
			box(minf(side * (w - 0.20), side * (w - 0.08)), maxf(side * (w - 0.20), side * (w - 0.08)), top - 0.13, top - 0.09, z, z + 0.018, BLINK, RED * 1.2)
	if near:
		_plate(_v(-0.45, foot + 0.07, z + 0.01) if is_truck() else _v(0.0, (b0 + b1) * 0.5, L + 0.095), 0.8)
	_livery(near)


## The part of a tall van that is over its cabin.
func _high_roof(near: bool) -> void:
	var y0 := high - 0.035
	var y1 := float(s.high) - 0.05
	var y2 := float(s.high)
	var a: float = s.s_roof
	var b := float(s.long) - 0.03
	var brow: float = s.brow
	var top_w := roof_w - 0.03
	var up := Vector3.UP
	for side: float in [-1.0, 1.0]:
		var out := Vector3(side, 0.2, 0)
		quad(_v(side * roof_w, y0, a), _v(side * roof_w, y0, b), _v(side * top_w, y1, b), _v(side * top_w, y1, a + brow), out, PAINT, Color.WHITE)
		quad(_v(side * top_w, y1, a + brow), _v(side * top_w, y1, b), _v(side * (top_w - 0.10), y2, b), _v(side * (top_w - 0.10), y2, a + brow + 0.10), up, PAINT, Color.WHITE)
	quad(_v(-roof_w, y0, a), _v(roof_w, y0, a), _v(top_w, y1, a + brow), _v(-top_w, y1, a + brow), Vector3(0, 0.3, -1), PAINT, Color.WHITE)
	quad(_v(-top_w, y1, a + brow), _v(top_w, y1, a + brow), _v(top_w - 0.10, y2, a + brow + 0.10), _v(-top_w + 0.10, y2, a + brow + 0.10), Vector3(0, 1, -1), PAINT, Color.WHITE)
	quad(_v(-top_w + 0.10, y2, a + brow + 0.10), _v(top_w - 0.10, y2, a + brow + 0.10), _v(top_w - 0.10, y2, b), _v(-top_w + 0.10, y2, b), up, PAINT, Color.WHITE)
	if near:
		quad(_v(-top_w + 0.10, y2, b), _v(top_w - 0.10, y2, b), _v(top_w, y1, b), _v(-top_w, y1, b), Vector3(0, 0, 1), PAINT, Color.WHITE)
		if s.has("square"):
			for x: float in [-0.8, -0.16, 0.0, 0.16, 0.8]:
				box(x - 0.045, x + 0.045, y1 - 0.09, y1 - 0.05, a + brow - 0.02, a + brow + 0.01, BLINK, AMBER)


## The box of a truck, with corners of metal.
func _truck_box(near: bool) -> void:
	var c: Dictionary = s.cargo
	var x := float(s.wide) * 0.5
	var top := float(s.high)
	var foot := float(c.floor) - 0.14
	var a: float = s.box.from
	var b := float(s.long) - 0.03
	var attic: bool = s.box.has("attic")
	var white := Color.WHITE
	var ahead := Vector3(0, 0, -1)
	for side: float in [-1.0, 1.0]:
		var out := Vector3(side, 0, 0)
		quad(_v(side * x, foot, a), _v(side * x, foot, b), _v(side * x, top, b), _v(side * x, top, a), out, PAINT, white)
		if attic:
			var p: float = s.box.attic
			var y: float = s.box.sole
			quad(_v(side * x, y, p), _v(side * x, y, a), _v(side * x, top, a), _v(side * x, top, p + 0.22), out, PAINT, white)
	quad(_v(-x, top, a), _v(x, top, a), _v(x, top, b), _v(-x, top, b), Vector3.UP, PAINT, white)
	quad(_v(-x, foot, a), _v(x, foot, a), _v(x, float(s.box.sole) if attic else top, a), _v(-x, float(s.box.sole) if attic else top, a), ahead, PAINT, white)
	quad(_v(-x, foot, a), _v(x, foot, a), _v(x, foot, b), _v(-x, foot, b), Vector3.DOWN, SOLID, UNDER)
	if attic:
		var p: float = s.box.attic
		var y: float = s.box.sole
		quad(_v(-x, y, p), _v(x, y, p), _v(x, top, p + 0.22), _v(-x, top, p + 0.22), ahead, PAINT, white)
		quad(_v(-x, top, p + 0.22), _v(x, top, p + 0.22), _v(x, top, a), _v(-x, top, a), Vector3.UP, PAINT, white)
		quad(_v(-x, y, p), _v(x, y, p), _v(x, y, a), _v(-x, y, a), Vector3.DOWN, PAINT, white * 0.8)
	# The back of the cab, in the gap before the box.
	var yb := shoulder(L)
	var wb := half(L, yb)
	quad(_v(-wb, low, L), _v(wb, low, L), _v(wb, yb, L), _v(-wb, yb, L), Vector3(0, 0, 1), PAINT, white)
	quad(_v(-wb, yb, L), _v(wb, yb, L), _v(roof_w, high - 0.035, s.s_back), _v(-roof_w, high - 0.035, s.s_back), Vector3(0, 0.1, 1), PAINT, white)
	# Wheels of the far model.
	if not near:
		for side: float in [-1.0, 1.0]:
			part = TIRE_RL if side < 0.0 else TIRE_RR
			var z := float(s.axle) + float(s.base)
			for q: Array in [[s.r, 0.0, TYRE], [float(s.r) * 0.6, 0.01, STEEL]]:
				var ring := []
				for k in 8:
					var p := Vector2(z, s.r) + Vector2.from_angle(TAU * (k + 0.5) / 8.0) * float(q[0])
					ring.append(_v(side * (x - 0.04 + float(q[1])), p.y, p.x))
				for k in range(1, 7):
					tri(ring[0], ring[k], ring[k + 1], Vector3(side, 0, 0), SOLID, q[2])
					tri(ring[0], ring[k], ring[k + 1], Vector3(-side, 0, 0), SOLID, TYRE)
			part = NONE
		if look.has("fairing"):
			_fairing()
		return
	if look.has("fairing"):
		_fairing()
	var rim := STEEL * 1.35
	for side: float in [-1.0, 1.0]:
		var x0 := minf(side * (x - 0.02), side * (x + 0.012))
		var x1 := maxf(side * (x - 0.02), side * (x + 0.012))
		box(x0, x1, foot - 0.01, foot + 0.10, a - 0.01, b, SOLID, rim)
		box(x0, x1, top - 0.07, top + 0.012, (float(s.box.attic) + 0.20) if attic else a - 0.01, b, SOLID, rim)
		box(x0, x1, foot, top, b - 0.07, b, SOLID, rim)
		if attic:
			box(x0, x1, foot, s.box.sole, a - 0.012, a + 0.05, SOLID, rim)
		else:
			box(x0, x1, foot, top, a - 0.012, a + 0.05, SOLID, rim)
		for z: float in ([float(s.box.attic) + 0.30, b - 0.20] if attic else [a + 0.15, b - 0.20]):
			box(minf(side * x, side * (x + 0.03)), maxf(side * x, side * (x + 0.03)), top - 0.13, top - 0.09, z - 0.05, z + 0.05, BLINK, AMBER if z < zero else RED * 1.2)
		# Mirrors on long arms, a step to the cab, a tank.
		var d: Array = s.s_door
		if form_is("pickup"):
			box(minf(side * (hw - 0.16), side * (hw + 0.02)), maxf(side * (hw - 0.16), side * (hw + 0.02)), low - 0.20, low - 0.15, float(d[0]) + 0.25, float(d[1]) - 0.15, SOLID, STEEL * 0.9)
			box(minf(side * (hw - 0.04), side * hw), maxf(side * (hw - 0.04), side * hw), low - 0.15, low + 0.02, float(d[0]) + 0.30, float(d[0]) + 0.36, SOLID, STEEL * 0.7)
			tube(_v(side * (hw - 0.34), low - 0.02, a + 0.10), _v(side * (hw - 0.34), low - 0.02, a + 1.15), 0.27, SOLID, STEEL * 0.95, 10, true)
		# Mud flaps.
		var z1 := float(s.axle) + float(s.base) + float(s.r) + 0.12
		quad(_v(side * (x - 0.62), 0.16, z1), _v(side * (x - 0.02), 0.16, z1), _v(side * (x - 0.02), foot, z1), _v(side * (x - 0.62), foot, z1), Vector3(0, 0, 1), SOLID, BLACK)
		quad(_v(side * (x - 0.62), 0.16, z1 - 0.01), _v(side * (x - 0.02), 0.16, z1 - 0.01), _v(side * (x - 0.02), foot, z1 - 0.01), _v(side * (x - 0.62), foot, z1 - 0.01), Vector3(0, 0, -1), SOLID, BLACK)


## What leads the wind over the box.
func _fairing() -> void:
	var y := high - 0.03
	var a := float(s.s_roof) + 0.10
	var b := float(s.s_back) - 0.02
	var top := float(s.high) - 0.22
	var w := roof_w - 0.10
	loft([[_v(-w, y, a), _v(w, y, a), _v(w, y, b), _v(-w, y, b)], [_v(-w - 0.04, lerpf(y, top, 0.6), a + 0.32), _v(w + 0.04, lerpf(y, top, 0.6), a + 0.32), _v(w + 0.04, lerpf(y, top, 0.6), b), _v(-w - 0.04, lerpf(y, top, 0.6), b)],
		[_v(-w - 0.04, top, a + 0.62), _v(w + 0.04, top, a + 0.62), _v(w + 0.04, top, b), _v(-w - 0.04, top, b)]], PAINT, Color.WHITE)


## Under a truck: two long rails, the shaft, the axles.
func _frame_rails() -> void:
	var foot := float(s.get("cargo", s.get("rig")).floor) - 0.14
	var w := hw - 0.10
	quad(_v(-w, low + 0.015, 0.02), _v(w, low + 0.015, 0.02), _v(w, low + 0.015, float(s.axle) - float(s.r) - 0.05), _v(-w, low + 0.015, float(s.axle) - float(s.r) - 0.05), Vector3.DOWN, SOLID, UNDER)
	quad(_v(-w + 0.3, low + 0.015, float(s.axle) - float(s.r) - 0.05), _v(w - 0.3, low + 0.015, float(s.axle) - float(s.r) - 0.05), _v(w - 0.3, low + 0.015, float(s.axle) + float(s.r) + 0.05), _v(-w + 0.3, low + 0.015, float(s.axle) + float(s.r) + 0.05), Vector3.DOWN, SOLID, UNDER)
	quad(_v(-w, low + 0.015, float(s.axle) + float(s.r) + 0.05), _v(w, low + 0.015, float(s.axle) + float(s.r) + 0.05), _v(w, low + 0.015, L - 0.02), _v(-w, low + 0.015, L - 0.02), Vector3.DOWN, SOLID, UNDER)
	for side: float in [-1.0, 1.0]:
		box(side * 0.42 - 0.04, side * 0.42 + 0.04, foot - 0.20, foot, float(s.axle) + float(s.r) + 0.05, float(s.long) - 0.12, SOLID, UNDER * 1.3)
	var rear := float(s.axle) + float(s.base)
	tube(_v(-track_of(kind), s.r, s.axle), _v(track_of(kind), s.r, s.axle), 0.045, SOLID, STEEL * 0.6, 5)
	tube(_v(-track_of(kind, true), s.r, rear), _v(track_of(kind, true), s.r, rear), 0.07, SOLID, STEEL * 0.6, 6)
	tube(_v(0, s.r, rear - 0.16), _v(0, s.r, rear + 0.16), 0.17, SOLID, STEEL * 0.55, 8, true)
	tube(_v(0, float(s.r) + 0.03, rear), _v(0, low + 0.05, L - 0.4), 0.045, SOLID, STEEL * 0.7, 6)
	tube(_v(0.62, foot - 0.13, L - 0.2), _v(0.62, foot - 0.13, rear - 1.0), 0.03, SOLID, STEEL * 0.8, 5)
	tube(_v(0.62, foot - 0.15, rear - 1.6), _v(0.62, foot - 0.15, rear - 0.9), 0.10, SOLID, STEEL * 0.8, 7, true)
	for side: float in [-1.0, 1.0]:
		# Drums, seen when the wheels are off.
		tube(_v(side * (track_of(kind, true) - TWIN), s.r, rear), _v(side * (track_of(kind, true) + 0.02), s.r, rear), float(s.r) * 0.42, SOLID, STEEL * 0.7, 10, true)


## The room in the back.
func _cargo_inside() -> void:
	part = NONE
	_indoors = true
	var c: Dictionary = s.cargo
	var x: float = c.half
	var f: float = c.floor
	var t: float = c.top
	var a: float = c.from
	var b: float = c.to
	var loft_: Dictionary = s.get("loft", {})
	# Planks.
	var n := 7
	for k in n:
		var x0 := lerpf(-x, x, k / float(n))
		var x1 := lerpf(-x, x, (k + 1) / float(n))
		quad(_v(x0, f, a), _v(x1, f, a), _v(x1, f, b), _v(x0, f, b), Vector3.UP, SOLID, PLANK * (1.0 + 0.10 * sin(k * 2.4)))
	var up_to: float = t if loft_.is_empty() else loft_.floor
	quad(_v(-x, f, a), _v(x, f, a), _v(x, up_to, a), _v(-x, up_to, a), Vector3(0, 0, 1), SOLID, WALL * 0.92)
	if not is_truck():
		_hatch(a + 0.004, f, 1.0, STEEL * 1.3)
	# What is above the door.
	quad(_v(-x, c.lintel, b), _v(x, c.lintel, b), _v(x, t, b), _v(-x, t, b), Vector3(0, 0, -1), SOLID, WALL * 0.8)
	for side: float in [-1.0, 1.0]:
		quad(_v(side * x, f, a), _v(side * x, t, a), _v(side * x, t, b), _v(side * x, f, b), Vector3(-side, 0, 0), SOLID, WALL)
		quad(_v(side * x, f, b), _v(side * (x - 0.05), f, b), _v(side * (x - 0.05), c.lintel, b), _v(side * x, c.lintel, b), Vector3(0, 0, -1), SOLID, WALL * 0.8)
		# Rails of wood along the walls.
		for y: float in ([f + 0.30, f + 0.90, f + 1.50] if is_truck() else [f + 0.90]):
			box(minf(side * x, side * (x - 0.02)), maxf(side * x, side * (x - 0.02)), y - 0.05, y + 0.05, a + 0.01, b - 0.03, SOLID, PLANK * 1.25)
		if f < float(s.r) * 2.0 + 0.10 and not is_truck():
			var w := well(kind)
			box(side * w.x if side > 0.0 else -x, x if side > 0.0 else -w.x, f, w.y, float(s.axle) + float(s.base) - w.z, float(s.axle) + float(s.base) + w.z, SOLID, WALL * 0.7)
	for e: Array in c.get("shelves", []):
		for h: float in e[4]:
			box(minf(e[0] * x, e[0] * (x - e[3])), maxf(e[0] * x, e[0] * (x - e[3])), f + h - 0.03, f + h, e[1], e[2], SOLID, STEEL * 1.2)
		for z: float in [e[1], e[2]]:
			for q: float in [x - 0.03, x - float(e[3]) + 0.02]:
				box(e[0] * q - 0.018, e[0] * q + 0.018, f, f + float(e[4][-1]) + 0.12, z - 0.018, z + 0.018, SOLID, STEEL)
	# The roof lets some daylight through.
	var front: float = a if loft_.is_empty() else loft_.from
	quad(_v(-x, t, front), _v(x, t, front), _v(x, t, b), _v(-x, t, b), Vector3.DOWN, SOLID, Color(0.90, 0.90, 0.84))
	for k in 6:
		var z := lerpf(a + 0.3, b - 0.3, k / 5.0)
		box(-x, x, t - 0.035, t - 0.001, z - 0.02, z + 0.02, SOLID, WALL * 0.6)
	if not loft_.is_empty():
		var y: float = loft_.floor
		quad(_v(-x, y, front), _v(x, y, front), _v(x, y, a), _v(-x, y, a), Vector3.UP, SOLID, PLANK * 1.1)
		quad(_v(-x, y, front), _v(x, y, front), _v(x, t, front), _v(-x, t, front), Vector3(0, 0, 1), SOLID, WALL * 0.80)
		for side: float in [-1.0, 1.0]:
			quad(_v(side * x, y, front), _v(side * x, t, front), _v(side * x, t, a), _v(side * x, y, a), Vector3(-side, 0, 0), SOLID, WALL)
		box(-x, x, y - 0.05, y + 0.012, a - 0.02, a + 0.02, SOLID, STEEL)
	_indoors = false
	box(-0.10, 0.10, t - 0.05, t - 0.03, (a + b) * 0.5 - 0.16, (a + b) * 0.5 + 0.16, GLOW, Color(0.80, 0.80, 0.72))


## Over the rear wheels of a van the floor is higher at both sides: [half of what is free between, top, half as long as they are].
static func well(kind_: String) -> Vector3:
	var sh := CarCatalog.shape(kind_)
	return Vector3(float(sh.wide) * 0.5 - 0.40, float(sh.r) * 2.0 + 0.11, float(sh.r) + (0.12 if not sh.has("camper") else 0.0))      # (there the door is right beside it)


# ------------------------------------------------------------------ what is written on them

## Words on both sides: s and y of their middle.
func _sign(words: String, at: float, y: float, tall: float, col: Color, most: float) -> void:
	for side: float in [-1.0, 1.0]:
		var right := Vector3(0, 0, -side)
		write(words, Transform3D(Basis(right, Vector3.UP, right.cross(Vector3.UP)), _v(side * (_skin(at, y) + 0.014), y, at)), tall, SOLID, col, most)


## The same at the back, on the door.
func _back_sign(words: String, y: float, tall: float, col: Color, most: float) -> void:
	part = TRUNK
	write(words, Transform3D(Basis.IDENTITY, _v(0.0, y, float(s.long) - 0.074)), tall, SOLID, col, most)
	part = NONE


func _skin(at: float, y: float) -> float:
	if is_truck():
		return float(s.wide) * 0.5
	if y <= shoulder(at):
		return half(at, y)
	return lerpf(half(at, shoulder(at)) - 0.012, roof_w, clampf((y - shoulder(at)) / (high - 0.035 - shoulder(at)), 0.0, 1.0)) if y < high else roof_w


## A flat shape on both sides, corners [s, y].
func _patch(p: Array, col: Color, off := 0.006) -> void:
	for side: float in [-1.0, 1.0]:
		for k in range(1, p.size() - 1):
			var q := []
			for i: int in [0, k, k + 1]:
				q.append(_v(side * (_skin(p[i][0], p[i][1]) + off), p[i][1], p[i][0]))
			tri(q[0], q[1], q[2], Vector3(side, 0, 0), SOLID, col)


func _dot(at: float, y: float, r: float, col: Color, off := 0.008) -> void:
	var p := []
	for k in 10:
		p.append([at + cos(TAU * k / 10.0) * r, y + sin(TAU * k / 10.0) * r])
	_patch(p, col, off)


func _livery(near: bool) -> void:
	var c: Dictionary = s.cargo
	var a: float = float(s.box.from) + 0.06 if is_truck() else float(s.s_door[1]) + 0.10
	var b := float(s.long) - 0.12
	var mid := (a + b) * 0.5
	var long := b - a
	var foot := float(c.floor) - 0.03 if is_truck() else low + 0.30
	var top := float(s.high) - 0.09
	var col := CarCatalog.COLORS
	var ink := Color(0.10, 0.10, 0.11)
	match kind:
		"upset":
			var gold := Color(0.76, 0.58, 0.12)
			_sign("UPSet", mid, 1.86, 0.62, gold, long - 0.6)
			if near:
				_sign("WHAT CAN BROWN DO TO YOU", mid, 1.36, 0.10, gold, long - 0.8)
				_back_sign("UPSet", 1.95, 0.34, gold, 1.4)
		"fedup":
			_sign("FedUp", mid, 1.86, 0.62, col.plum, long - 0.6)
			if near:
				_sign("WHEN IT ABSOLUTELY MIGHT GET THERE", mid, 1.40, 0.09, col.orange, long - 0.4)
				_back_sign("FedUp", 1.95, 0.34, col.plum, 1.4)
		"blunder":
			var y := 1.90
			if near:
				var hues := [col.red, col.yellow, col.blue]
				var spots := [[0.08, 0.34, 0.26], [0.20, -0.42, 0.17], [0.33, 0.58, 0.14], [0.68, 0.60, 0.16], [0.80, -0.40, 0.24], [0.93, 0.36, 0.22], [0.55, -0.62, 0.13], [0.05, -0.62, 0.12], [0.97, -0.66, 0.10]]
				for k in spots.size():
					_dot(lerpf(a + 0.2, b - 0.2, spots[k][0]), y + float(spots[k][1]), spots[k][2], hues[k % 3])
			_sign("BLUNDER", mid, y + 0.18, 0.46, col.red, long * 0.62)
			_sign("BREAD", mid, y - 0.32, 0.38, col.blue, long * 0.40)
			if near:
				_sign("STALE SINCE MONDAY", mid, 1.12, 0.10, ink, long * 0.6)
				_back_sign("BLUNDER", 2.05, 0.26, col.red, 1.5)
		"postal":
			_patch([[a, 1.30], [b, 1.30], [b, 1.42], [a, 1.42]], col.blue)
			_patch([[a, 1.46], [b, 1.46], [b, 1.52], [a, 1.52]], col.red)
			_sign("US POSTAL", mid, 2.24, 0.34, col.navy, long * 0.8)
			_sign("DISSERVICE", mid, 1.82, 0.34, col.navy, long * 0.8)
			if near:
				_sign("LOST SINCE 1775", mid, 1.12, 0.12, ink, long * 0.6)
				_back_sign("RETURN TO SENDER", 2.05, 0.16, col.navy, 1.6)
		"scamazon":
			var white := Color(0.82, 0.84, 0.84)
			_sign("SCAMAZON", mid, 1.82, 0.36, white, long * 0.78)
			# Their smile, the other way round.
			var w := long * 0.27
			var n := 8 if near else 3
			for k in n:
				var u := lerpf(-1.0, 1.0, k / float(n))
				var v := lerpf(-1.0, 1.0, (k + 1) / float(n))
				var y0 := 1.52 - u * u * 0.15
				var y1 := 1.52 - v * v * 0.15
				_patch([[mid + u * w, y0 - 0.02 - 0.02 * (1.0 - u * u)], [mid + v * w, y1 - 0.02 - 0.02 * (1.0 - v * v)], [mid + v * w, y1 + 0.02], [mid + u * w, y0 + 0.02]], col.orange)
			if near:
				_sign("CRIME", mid, 1.12, 0.20, col.sky, long * 0.4)
				_back_sign("SCAMAZON", 2.22, 0.15, white, 1.3)
		"u_howl", "u_howl_big":
			var big := kind == "u_howl_big"
			var y0 := foot + 0.12
			var y1 := foot + 0.62
			_patch([[a, y0], [b, y0], [b, y1], [a, y1]], col.orange)
			_sign("U-HOWL", mid, lerpf(y1, top, 0.62), 0.74 if big else 0.62, ink, long * 0.78)
			if near:
				_sign("19.95 A SCREAM" if not big else "MOVING AND HOWLING SINCE 1945", mid, (y0 + y1) * 0.5, 0.24, Color(0.90, 0.88, 0.82), long * 0.86)
				_sign("MOM'S HIDEOUT", (float(s.box.attic) + 0.22 + a) * 0.5, lerpf(float(s.box.sole), top, 0.50), 0.11, col.orange, 0.84)
				# A moon to howl at.
				_dot(b - 0.42, top - 0.42, 0.30, Color(0.86, 0.72, 0.36))
				_dot(b - 0.54, top - 0.36, 0.25, Color(0.80, 0.80, 0.77), 0.012)
				_back_sign("U-HOWL", float(c.floor) + 1.35, 0.36, ink, 1.8)
				_back_sign("HONK IF SOMETHING FELL OUT", float(c.floor) + 0.62, 0.11, col.orange, 1.9)
		"penskunk":
			_sign("PENSKUNK", mid, lerpf(foot, top, 0.62), 0.66, ink, long * 0.80)
			_patch([[a, foot + 0.24], [b, foot + 0.24], [b, foot + 0.34], [a, foot + 0.34]], ink)
			_patch([[a, foot + 0.42], [b, foot + 0.42], [b, foot + 0.46], [a, foot + 0.46]], ink)
			if near:
				_sign("TRUCK RENTAL THAT STINKS", mid, lerpf(foot, top, 0.34), 0.15, ink, long * 0.72)
				_back_sign("PENSKUNK", float(c.floor) + 1.30, 0.30, ink, 1.8)
		"allmart_truck":
			_sign("ALL-MART", mid, lerpf(foot, top, 0.60), 0.70, col.blue, long * 0.74)
			_patch([[a, foot + 0.14], [b, foot + 0.14], [b, foot + 0.50], [a, foot + 0.50]], col.blue)
			if near:
				_sign("SAVE MONEY. EAT WORSE.", mid, foot + 0.32, 0.17, Color(0.90, 0.88, 0.82), long * 0.8)
				for k in 6:
					var d := Vector2.from_angle(TAU * k / 6.0 + PI / 6.0)
					var e := d.orthogonal() * 0.035
					var o := Vector2(b - 0.36, lerpf(foot, top, 0.80))
					var p := o + d * 0.07
					var q := o + d * 0.21
					_patch([[p.x - e.x, p.y - e.y], [q.x - e.x * 1.4, q.y - e.y * 1.4], [q.x + e.x * 1.4, q.y + e.y * 1.4], [p.x + e.x, p.y + e.y]], col.yellow)
				_back_sign("ALL-MART", float(c.floor) + 1.30, 0.30, col.blue, 1.8)
		"weijer_truck":
			_sign("WEIJER", mid, lerpf(foot, top, 0.60), 0.74, col.red, long * 0.66)
			_patch([[a, foot + 0.14], [b, foot + 0.14], [b, foot + 0.26], [a, foot + 0.26]], col.red)
			_patch([[a, foot + 0.32], [b, foot + 0.32], [b, foot + 0.44], [a, foot + 0.44]], col.navy)
			if near:
				_sign("FRESH ISH", mid, lerpf(foot, top, 0.29), 0.16, col.navy, long * 0.5)
				_back_sign("WEIJER", float(c.floor) + 1.30, 0.32, col.red, 1.8)
