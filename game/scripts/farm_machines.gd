class_name FarmMachines
extends BarnKit
## What stands about on a farm: tractors, wagons, plows, bales, troughs, a windmill. Drawn in a space of its own: x along it
## to its front, y up, the middle of its foot at 0. Safe on a worker thread.

const PAINTS := [
	{"name": "DEAR JOHN", "body": Color(0.13, 0.33, 0.12), "rim": Color(0.80, 0.64, 0.10), "text": Color(0.95, 0.80, 0.15)},
	{"name": "FARMALOT", "body": Color(0.55, 0.09, 0.07), "rim": Color(0.75, 0.73, 0.68), "text": Color(0.95, 0.95, 0.92)},
	{"name": "FJORD", "body": Color(0.16, 0.28, 0.50), "rim": Color(0.75, 0.75, 0.72), "text": Color(0.95, 0.95, 0.92)},
	{"name": "CUBOTTLE", "body": Color(0.66, 0.26, 0.06), "rim": Color(0.66, 0.26, 0.06), "text": Color(0.08, 0.08, 0.08)},
	{"name": "ALICE CHARMER", "body": Color(0.66, 0.30, 0.08), "rim": Color(0.76, 0.70, 0.56), "text": Color(0.10, 0.10, 0.12)}]
const RUST := Color(0.42, 0.30, 0.24)
const RUBBER := Color(0.085, 0.085, 0.09)
const SIZES := {"tractor": Vector2(3.9, 2.1), "wagon": Vector2(4.9, 2.2), "gravity": Vector2(4.0, 2.3), "plow": Vector2(3.0, 1.7), "disc": Vector2(2.6, 3.0),
	"spreader": Vector2(4.6, 2.1), "rake": Vector2(3.2, 2.6), "round_bales": Vector2(3.4, 1.7), "bales": Vector2(3.0, 1.9), "trough": Vector2(2.4, 0.9), "tank": Vector2(1.9, 1.3),
	"pallet": Vector2(1.25, 1.05), "ring": Vector2(2.1, 2.1), "windpump": Vector2(2.6, 2.6), "manure": Vector2(4.4, 3.4)}

var signs := []
var wheels := []                 ## where the wheels of windmills turn


## The meshes and shapes of all farms of a tile: "all" from afar, otherwise "near", "fine" and what stands about for every farm, and what one
## bumps into. The shapes of the barns stay in `barn.shapes`.
static func shells(farms: Array, tile: Dictionary, far: bool) -> Dictionary:
	if farms.is_empty():
		return {}
	var out := {"each": []}
	var kit: FarmMachines
	var walls := PackedVector3Array()
	var ground := PackedVector3Array()
	for f: Dictionary in farms:
		if kit == null or not far:
			kit = FarmMachines.new()
			kit.t = tile
			kit.coarse = far
		for barn: Dictionary in f.barns:
			kit._barn(barn)
		for s: Dictionary in f.silos:
			kit._silo(s)
		if not far:
			var each := {"near": kit.main.mesh(), "fine": kit.fine.mesh(), "reach": f.reach}
			# What stands about isn't seen from as far as the barns.
			kit.main = Buf.new()
			kit.fine = Buf.new()
			kit.detail(false)
			for e: Dictionary in f.props:
				kit._prop(e)
			each.merge({"props": kit.main.mesh(), "small": kit.fine.mesh(), "shadow": kit.shadow.mesh(), "signs": kit.signs, "wheels": kit.wheels})
			out.each.append(each)
			kit.hard.append_array(kit.solid)
			walls.append_array(kit.boards)
			ground.append_array(kit.hard)
	if far:
		out["all"] = kit.main.mesh()
		return out
	for part: Array in [["boards", walls], ["hard", ground]]:
		if not part[1].is_empty():
			var shape := ConcavePolygonShape3D.new()
			shape.backface_collision = true
			shape.set_faces(part[1])
			out[part[0]] = shape
	return out


## Something that stands about on a farm: {"kind", "p", "turn", "seed"}. It stands as steep as the ground.
func _prop(e: Dictionary) -> void:
	var d := Vector2.from_angle(e.turn)
	var o: Vector2 = e.p
	var size: Vector2 = SIZES[e.kind] * 0.36
	var h := func(q: Vector2) -> float: return MapTileBuilder.height_at(t, clampf(q.x, 0.0, 999.9), clampf(q.y, 0.0, 999.9))
	var w := Vector2(-d.y, d.x)
	var a: float = h.call(o + d * size.x) - h.call(o - d * size.x)
	var b_: float = h.call(o + w * size.y) - h.call(o - w * size.y)
	var x := Vector3(d.x * size.x * 2.0, a, d.y * size.x * 2.0).normalized()
	var z := Vector3(w.x * size.y * 2.0, b_, w.y * size.y * 2.0).normalized()
	if e.kind == "windpump":
		x = Vector3(d.x, 0, d.y)
		z = Vector3(w.x, 0, w.y)
	var y := z.cross(x).normalized()
	at = Transform3D(Basis(x, y, x.cross(y)), Vector3(o.x, h.call(o), o.y))
	shift = Vector2(rng.randf(), rng.randf())
	machine(e.kind, e.seed)
	if e.kind == "windpump":
		wheels.append(at * Transform3D(Basis.IDENTITY, Vector3(0.42, 9.2, 0)))
	at = Transform3D.IDENTITY
	shift = Vector2.ZERO



func machine(kind: String, seed_: int) -> void:
	var keep := rng.state
	var was := rng.seed
	rng.seed = seed_
	call("_m_" + kind)
	rng.seed = was
	rng.state = keep


func _paint(c: Color) -> Color:
	return Color(c, K.PAINT / 255.0)


func _iron(k := 1.0) -> Color:
	return Color(_shade(RUST, k), K.RUSTY / 255.0)


## A wheel that stands at x, z with its axle at y = r. lugs: a tractor's.
func _wheel(x: float, z: float, r: float, w: float, rim: Color, lugs := false) -> void:
	var n := 14
	var tire := Color(RUBBER, K.PLASTIC / 255.0)
	var tread := skin(K.FM_LUGS) if lugs else tire
	var girth := TAU * r / n
	inside(Transform3D(Basis.IDENTITY, Vector3(x, r, z)), func():
		for k in n:
			var a := Vector2.from_angle(TAU * k / n)
			var e := Vector2.from_angle(TAU * (k + 1) / n)
			var h := w * 0.5
			var m := (a + e).normalized()
			quad(Vector3(a.x * r, a.y * r, -h), Vector3(e.x * r, e.y * r, -h), Vector3(e.x * r, e.y * r, h), Vector3(a.x * r, a.y * r, h), Vector3(m.x, m.y, 0), tread, Vector2(0, k * girth), Vector2(0, (k + 1) * girth), Vector2(1, (k + 1) * girth), Vector2(1, k * girth))
			for s: float in [-1.0, 1.0]:
				var i := r * 0.62
				quad(Vector3(a.x * r, a.y * r, s * h), Vector3(e.x * r, e.y * r, s * h), Vector3(e.x * i, e.y * i, s * h * 1.05), Vector3(a.x * i, a.y * i, s * h * 1.05), Vector3(0, 0, s), tire, a, e, e * 0.6, a * 0.6)
				# The rim is a dish.
				quad(Vector3(a.x * i, a.y * i, s * h * 1.05), Vector3(e.x * i, e.y * i, s * h * 1.05), Vector3(0, 0, s * h * 0.35), Vector3(0, 0, s * h * 0.35), Vector3(m.x * -0.4, m.y * -0.4, s).normalized(), rim, a * i, e * i, Vector2.ZERO, Vector2.ZERO)
		turned_z(0, 0, -w * 0.42, w * 0.42, r * 0.13, _shade(rim, 0.7)))
	bump(x - r * 0.8, x + r * 0.8, 0.0, r * 1.8, z - w * 0.5, z + w * 0.5)


## A drum whose axis runs along z.
func turned_z(x: float, y: float, z0: float, z1: float, r: float, c: Color, n := 8) -> void:
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, y, 0)), func(): turned(0, 0, [Vector2(0.0, z0), Vector2(r, z0 + 0.001), Vector2(r, z1 - 0.001), Vector2(0.0, z1)], n, c))


func _sign(text: String, size: int, c: Color, where: Transform3D) -> void:
	signs.append({"text": text, "size": size, "color": c, "at": at * where})


func _m_tractor() -> void:
	var p_: Dictionary = PAINTS[rng.randi() % PAINTS.size()]
	var old := rng.randf()
	var body := Color((p_.body as Color).lerp(RUST, 0.25 * old), (K.PAINT if old < 0.5 else K.CHIPPED) / 255.0)
	var rim := Color(p_.rim, (K.PAINT if old < 0.6 else K.CHIPPED) / 255.0)
	var black := Color(0.10, 0.10, 0.11, K.PAINT / 255.0)
	for s: float in [-1.0, 1.0]:
		_wheel(-0.95, s * 0.80, 0.80, 0.42, rim, true)
		_wheel(1.35, s * 0.66, 0.43, 0.24, rim)
		# Fenders.
		var n := 5
		for k in n:
			var a := Vector2.from_angle(lerpf(0.45, 2.7, float(k) / n)) * 0.90
			var e := Vector2.from_angle(lerpf(0.45, 2.7, float(k + 1) / n)) * 0.90
			quad(Vector3(-0.95 + a.x, 0.80 + a.y, s * 0.50), Vector3(-0.95 + e.x, 0.80 + e.y, s * 0.50), Vector3(-0.95 + e.x, 0.80 + e.y, s * 0.98), Vector3(-0.95 + a.x, 0.80 + a.y, s * 0.98), Vector3(a.x + e.x, a.y + e.y, 0).normalized(), body,
				Vector2(0, k * 0.3), Vector2(0, k * 0.3 + 0.3), Vector2(0.5, k * 0.3 + 0.3), Vector2(0.5, k * 0.3))
			quad(Vector3(-0.95 + a.x, 0.80 + a.y, s * 0.50), Vector3(-0.95 + e.x, 0.80 + e.y, s * 0.50), Vector3(-0.95 + e.x * 0.55, 0.80 + e.y * 0.55, s * 0.50), Vector3(-0.95 + a.x * 0.55, 0.80 + a.y * 0.55, s * 0.50), Vector3(0, 0, -s), body, a, e, e * 0.5, a * 0.5)
	# Engine, hood, grille.
	box(-1.2, 1.55, 0.55, 0.92, -0.20, 0.20, black, ALL)
	turned_z(-0.95, 0.80, -0.62, 0.62, 0.13, black)
	turned_z(1.35, 0.43, -0.56, 0.56, 0.06, black)
	box(1.25, 1.45, 0.40, 0.70, -0.10, 0.10, black)
	soft(0.05, 1.72, 0.92, 1.36, -0.27, 0.27, 0.07, body)
	box(1.70, 1.735, 0.72, 1.28, -0.21, 0.21, Color(0.55, 0.55, 0.53, K.SLATS / 255.0), RIGHT | TOP | BOTTOM | FRONT | BACK)
	for s: float in [-1.0, 1.0]:
		turned_x(1.62, 1.18, s * 0.33, 0.085, Color(0.82, 0.82, 0.76, K.ENAMEL / 255.0))
		_sign(p_.name, 34, p_.text, Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI), Vector3(0.92, 1.17, s * 0.276)))
	# Where one sits.
	soft(-0.95, -0.50, 1.02, 1.12, -0.23, 0.23, 0.04, Color(0.13, 0.12, 0.11, K.LEATHER / 255.0))
	soft(-1.02, -0.92, 1.05, 1.42, -0.22, 0.22, 0.04, Color(0.13, 0.12, 0.11, K.LEATHER / 255.0))
	box(-0.85, -0.55, 0.92, 1.03, -0.1, 0.1, black)
	box(-0.45, 0.05, 0.60, 0.64, -0.48, 0.48, Color(0.22, 0.22, 0.22, K.TREAD / 255.0))
	detail(true)
	rod(Vector3(0.10, 1.28, 0), Vector3(-0.22, 1.52, 0), 0.022, black, 6)
	inside(Transform3D(Basis(Vector3.BACK, 0.65), Vector3(-0.23, 1.53, 0)), func():
		for k in 12:
			var a := Vector2.from_angle(TAU * k / 12) * 0.20
			var e := Vector2.from_angle(TAU * (k + 1) / 12) * 0.20
			rod(Vector3(a.x, 0, a.y), Vector3(e.x, 0, e.y), 0.014, black, 5)
		rod(Vector3(-0.2, 0, 0), Vector3(0.2, 0, 0), 0.010, black, 4)
		rod(Vector3(0, 0, -0.2), Vector3(0, 0, 0.2), 0.010, black, 4))
	detail(false)
	rod(Vector3(1.0, 1.32, 0.13), Vector3(1.0, 2.05, 0.13), 0.035, Color(0.30, 0.28, 0.26, K.RUSTY / 255.0), 7)
	turned(0.62, -0.13, [Vector2(0.05, 1.3), Vector2(0.05, 1.62), Vector2(0.09, 1.64), Vector2(0.09, 1.74), Vector2(0.0, 1.76)], 8, black)
	if rng.randf() < 0.4:
		# A roof against the sun.
		for x: float in [-1.15, -0.25]:
			for s: float in [-1.0, 1.0]:
				rod(Vector3(x, 1.0, s * 0.46), Vector3(x, 2.32, s * 0.46), 0.024, black, 6)
		soft(-1.45, 0.15, 2.30, 2.38, -0.66, 0.66, 0.03, body)
	# The hitch.
	rod(Vector3(-1.2, 0.62, 0.22), Vector3(-1.75, 0.42, 0.36), 0.03, black, 6)
	rod(Vector3(-1.2, 0.62, -0.22), Vector3(-1.75, 0.42, -0.36), 0.03, black, 6)
	box(-1.65, -1.1, 0.36, 0.40, -0.05, 0.05, black)
	bump(-1.2, 1.72, 0.4, 1.36, -0.30, 0.30)
	shade(-1.7, 1.8, -1.0, 1.0, 0.45, 0.3)


func turned_x(x: float, y: float, z: float, r: float, c: Color) -> void:
	inside(Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(x, y, z)), func(): turned(0, 0, [Vector2(r * 0.6, -0.12), Vector2(r, 0.0), Vector2(r * 0.9, 0.03), Vector2(0.0, 0.035)], 8, c))


## Frame, four wheels and a tongue that lies on the ground.
func _running_gear(long: float, wide: float, y: float, r: float, c: Color) -> void:
	for x: float in [-long * 0.32, long * 0.32]:
		for s: float in [-1.0, 1.0]:
			_wheel(x, s * wide * 0.5, r, 0.18, c)
		turned_z(x, r, -wide * 0.5, wide * 0.5, 0.045, _iron())
		box(x - 0.06, x + 0.06, r, y, -wide * 0.35, wide * 0.35, _iron(0.8))
	box(-long * 0.36, long * 0.40, r - 0.04, r + 0.06, -0.06, 0.06, _iron(0.9))
	_beam(Vector3(long * 0.36, r, 0), Vector3(long * 0.5 + 0.75, 0.07, 0), 0.08, 0.08, _iron(0.9), true)


func _m_wagon() -> void:
	var c := Color([Color(0.52, 0.14, 0.10), Color(0.20, 0.34, 0.20), Color(0.46, 0.42, 0.36)][rng.randi() % 3], K.CHIPPED / 255.0)
	_running_gear(4.0, 1.5, 0.78, 0.36, c)
	var wood := Color(0.52, 0.45, 0.35, K.OLD_WOOD / 255.0)
	for q in 8:
		var z := -1.05 + q * 0.2625
		box(-2.1, 2.1, 0.78, 0.83, z, z + 0.255, _tone(wood), ALL)
	for x: float in [-2.08, 2.04]:
		if x > 0.0 and rng.randf() < 0.5:
			continue
		for z: float in [-0.95, -0.32, 0.32, 0.95]:
			box(x, x + 0.05, 0.83, 2.05, z - 0.035, z + 0.035, _tone(wood), SIDES | TOP, true)
		for y: float in [1.1, 1.45, 1.80]:
			box(x + 0.05, x + 0.075, y, y + 0.10, -1.05, 1.05, _tone(wood), ALL)
	bump(-2.1, 2.1, 0.70, 0.83, -1.05, 1.05)
	bump(-2.1, -2.03, 0.83, 2.05, -1.05, 1.05)
	shade(-2.1, 2.1, -1.0, 1.0, 0.5, 0.25)
	var load_ := rng.randf()
	if load_ < 0.6:
		_stack(Vector3(-1.95, 0.83, -0.92), 4, 2, rng.randi_range(1, 4), 0.25)


## A wagon for grain: a hopper on wheels.
func _m_gravity() -> void:
	var c := Color([Color(0.55, 0.12, 0.08), Color(0.16, 0.34, 0.16), Color(0.70, 0.55, 0.10), Color(0.20, 0.30, 0.50)][rng.randi() % 4], K.PAINT / 255.0)
	_running_gear(3.2, 1.5, 0.85, 0.40, c)
	# Wide at the top, one side runs down to the chute.
	var lo := [Vector3(-0.9, 0.85, 0.2), Vector3(0.9, 0.85, 0.2), Vector3(0.9, 0.85, 0.72), Vector3(-0.9, 0.85, 0.72)]
	var mid := [Vector3(-1.6, 1.62, -1.12), Vector3(1.6, 1.62, -1.12), Vector3(1.6, 1.62, 1.12), Vector3(-1.6, 1.62, 1.12)]
	var up := []
	for v: Vector3 in mid:
		up.append(v + Vector3(0, 0.75, 0))
	for q in 4:
		var n := (q + 1) % 4
		for e: Array in [[lo, mid], [mid, up]]:
			var nrm := ((e[0][n] - e[0][q]) as Vector3).cross(e[1][q] - e[0][q]).normalized()
			if nrm.dot((e[0][q] + e[0][n]) as Vector3 - Vector3(0, 2, 0.4)) < 0.0:
				nrm = -nrm
			var w := (e[1][q] as Vector3).distance_to(e[1][n])
			quad(e[0][q], e[0][n], e[1][n], e[1][q], nrm, c, Vector2(0, 0), Vector2(w, 0), Vector2(w, 0.75), Vector2(0, 0.75))
	for x: float in [-1.6, -0.8, 0.0, 0.8, 1.6]:
		for s: float in [-1.0, 1.0]:
			box(x - 0.03, x + 0.03, 1.62, 2.38, s * 1.12 - 0.03, s * 1.12 + 0.03, _shade(c, 0.85), SIDES)
	quad(Vector3(-1.55, 2.2, -1.07), Vector3(1.55, 2.2, -1.07), Vector3(1.55, 2.12, 1.07), Vector3(-1.55, 2.12, 1.07), Vector3.UP, Color(0.72, 0.52, 0.16, K.PEBBLED / 255.0), Vector2(0, 0), Vector2(3, 0), Vector2(3, 2), Vector2(0, 2))
	box(-0.4, 0.4, 0.62, 1.0, 0.70, 0.95, _shade(c, 0.8))
	bump(-1.6, 1.6, 1.3, 2.38, -1.12, 1.12)
	bump(-0.9, 0.9, 0.6, 1.3, -0.5, 0.9)
	shade(-1.6, 1.6, -1.0, 1.0, 0.5, 0.3)


func _m_plow() -> void:
	var c := Color([Color(0.52, 0.12, 0.09), Color(0.17, 0.30, 0.50), Color(0.18, 0.36, 0.16)][rng.randi() % 3], K.CHIPPED / 255.0)
	_beam(Vector3(-1.4, 0.62, -0.62), Vector3(0.9, 0.62, 0.52), 0.10, 0.12, c, true)
	_beam(Vector3(0.9, 0.62, -0.45), Vector3(0.9, 0.62, 0.55), 0.10, 0.12, c, true)
	for q in 4:
		var x := 0.6 - q * 0.62
		var z := 0.38 - q * 0.31
		_beam(Vector3(x, 0.60, z), Vector3(x - 0.12, 0.10, z), 0.06, 0.10, c)
		# The share turns the earth over.
		var steel := Color(0.62, 0.60, 0.57, K.STEEL / 255.0)
		quad(Vector3(x + 0.26, 0.0, z + 0.02), Vector3(x - 0.30, 0.0, z - 0.32), Vector3(x - 0.42, 0.36, z - 0.40), Vector3(x + 0.02, 0.40, z + 0.02), Vector3(0.5, 0.35, -0.8).normalized(), steel, Vector2(0, 0), Vector2(0.6, 0), Vector2(0.6, 0.4), Vector2(0, 0.4))
	for z: float in [-0.35, 0.45]:
		rod(Vector3(0.9, 0.62, z), Vector3(1.25, 0.42, z * 0.9), 0.03, c, 6)
	rod(Vector3(0.9, 0.66, 0.05), Vector3(1.1, 1.15, 0.05), 0.035, c, 6)
	bump(-1.5, 1.0, 0.0, 0.72, -0.75, 0.6)
	shade(-1.5, 1.0, -0.7, 0.6, 0.4, 0.2)


func _m_disc() -> void:
	var c := Color([Color(0.16, 0.34, 0.16), Color(0.55, 0.12, 0.08), Color(0.48, 0.44, 0.38)][rng.randi() % 3], K.CHIPPED / 255.0)
	for x: float in [-0.75, 0.45]:
		box(x - 0.05, x + 0.05, 0.48, 0.58, -1.3, 1.3, c)
		for s: float in [-1.0, 1.0]:
			inside(Transform3D(Basis(Vector3.UP, s * (0.28 if x > 0.0 else -0.28)), Vector3(x, 0.24, s * 0.68)), func():
				turned_z(0, 0, -0.58, 0.58, 0.022, _iron())
				for q in 6:
					turned_z(0, 0, -0.55 + q * 0.21, -0.53 + q * 0.21, 0.24, Color(0.56, 0.52, 0.48, K.STEEL / 255.0), 10))
			box(x - 0.03, x + 0.03, 0.24, 0.5, s * 0.68 - 0.03, s * 0.68 + 0.03, c, SIDES)
	for z: float in [-0.5, 0.5]:
		box(-0.8, 0.5, 0.50, 0.57, z - 0.04, z + 0.04, _shade(c, 0.9))
		_beam(Vector3(0.5, 0.53, z), Vector3(1.35, 0.30, 0.0), 0.06, 0.06, c, true)
	bump(-1.0, 0.75, 0.0, 0.6, -1.35, 1.35)
	shade(-0.9, 0.7, -1.3, 1.3, 0.4, 0.2)


## A box on two wheels that throws manure.
func _m_spreader() -> void:
	var c := Color([Color(0.56, 0.24, 0.08), Color(0.16, 0.34, 0.16), Color(0.54, 0.12, 0.09)][rng.randi() % 3], K.CHIPPED / 255.0)
	for s: float in [-1.0, 1.0]:
		_wheel(-0.55, s * 0.85, 0.44, 0.24, c)
	var wood := Color(0.46, 0.38, 0.29, K.OLD_WOOD / 255.0)
	box(-1.55, 1.45, 0.62, 0.68, -0.66, 0.66, wood)
	for s: float in [-1.0, 1.0]:
		quad(Vector3(-1.55, 0.66, s * 0.62), Vector3(1.45, 0.66, s * 0.62), Vector3(1.45, 1.25, s * 0.78), Vector3(-1.55, 1.25, s * 0.78), Vector3(0, -0.2, s).normalized(), c, Vector2(0, 0), Vector2(3, 0), Vector2(3, 0.6), Vector2(0, 0.6))
	box(1.42, 1.46, 0.66, 1.4, -0.72, 0.72, c)
	quad(Vector3(-1.5, 1.05, -0.7), Vector3(1.42, 1.18, -0.7), Vector3(1.42, 1.12, 0.7), Vector3(-1.5, 0.95, 0.7), Vector3.UP, Color(0.24, 0.17, 0.10, K.PEBBLED / 255.0), Vector2(0, 0), Vector2(3, 0), Vector2(3, 1.4), Vector2(0, 1.4))
	for y: float in [0.78, 1.12]:
		turned_z(-1.66, y, -0.68, 0.68, 0.06, _iron())
		for q in 10:
			var a := q * 0.9
			var z := -0.62 + q * 0.138
			rod(Vector3(-1.66, y, z), Vector3(-1.66 + cos(a) * 0.17, y + sin(a) * 0.17, z), 0.012, _iron(0.8), 4)
	_beam(Vector3(1.4, 0.60, 0), Vector3(2.45, 0.09, 0), 0.09, 0.09, c, true)
	bump(-1.7, 1.46, 0.5, 1.25, -0.76, 0.76)
	shade(-1.6, 1.5, -0.8, 0.8, 0.45, 0.25)


## Wheels of wire that rake the hay together.
func _m_rake() -> void:
	var c := Color([Color(0.70, 0.50, 0.08), Color(0.55, 0.12, 0.08)][rng.randi() % 2], K.PAINT / 255.0)
	_beam(Vector3(1.5, 0.35, 0), Vector3(-0.2, 0.62, 0), 0.08, 0.10, c, true)
	for s: float in [-1.0, 1.0]:
		_wheel(-0.2, s * 0.62, 0.30, 0.16, c)
		_beam(Vector3(-0.2, 0.62, 0), Vector3(-1.5, 0.68, s * 1.25), 0.07, 0.09, c, true)
		for q in 3:
			var x := -0.55 - q * 0.45
			inside(Transform3D(Basis(Vector3.UP, s * 0.75), Vector3(x, 0.66, s * (0.38 + q * 0.42) + s * 0.18)), func():
				for k in 16:
					var a := Vector2.from_angle(TAU * k / 16)
					var e := Vector2.from_angle(TAU * (k + 1) / 16)
					rod(Vector3(a.x, a.y, 0) * 0.12, Vector3(a.x, a.y, 0) * 0.66, 0.006, Color(0.62, 0.60, 0.56, K.STEEL / 255.0), 3)
					rod(Vector3(a.x, a.y, 0) * 0.48, Vector3(e.x, e.y, 0) * 0.48, 0.012, c, 4))
	bump(-1.6, 0.2, 0.0, 1.0, -1.2, 1.2)
	shade(-1.5, 0.2, -1.1, 1.1, 0.3, 0.3)


## Square bales in layers, `gone`: how many are missing from the last one. From its corner: x to the right, z to the front.
func _stack(from: Vector3, nx: int, nz: int, ny: int, gone := 0.0) -> void:
	var l := 0.94
	var w := 0.46
	var h := 0.42
	for y in ny:
		var turn := y % 2 == 1
		var cols := nx if not turn else maxi(1, roundi(nx * l / w))
		var rows := nz * 2 if not turn else maxi(1, roundi(nz * 2 * w / l))
		var first := true
		var x0 := INF
		var x1 := -INF
		for r in rows:
			for q in cols:
				if y == ny - 1 and gone > 0.0 and rng.randf() < gone or y > 0 and y == ny - 2 and gone > 0.4 and rng.randf() < gone * 0.3:
					continue
				var sx := l if not turn else w
				var sz := w if not turn else l
				var o := from + Vector3(q * sx, y * h, r * sz)
				var j := rng.randf_range(0.0, 0.03)
				_bale(o + Vector3(j, 0, rng.randf_range(0.0, 0.02)), sx - 0.03, h - 0.01, sz - 0.02, turn, r == rows - 1, r == 0, q == 0, q == cols - 1, y == ny - 1 or gone > 0.0 and y == ny - 2)
				x0 = minf(x0, o.x)
				x1 = maxf(x1, o.x + sx)
				first = false
		if not first:
			bump(x0, x1, from.y + y * h, from.y + (y + 1) * h, from.z, from.z + rows * (w if not turn else l))


## One bale. Only the sides that can be seen, the others where it's asked for.
func _bale(o: Vector3, sx: float, sy: float, sz: float, turn: bool, f := true, k := true, l := true, r := true, u := true) -> void:
	var hay := skin(K.FM_BALE)
	var cut := skin(K.FM_STRAW)
	var was := shift
	shift = Vector2.ZERO
	var long := func(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3): quad(p0, p1, p2, p3, n, hay, Vector2(0, 0), Vector2(0.92, 0), Vector2(0.92, 0.42), Vector2(0, 0.42))
	var ends := func(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3): quad(p0, p1, p2, p3, n, cut, Vector2(o.x, 0), Vector2(o.x + 0.46, 0), Vector2(o.x + 0.46, 0.42), Vector2(o.x, 0.42))
	var a := o
	var e := o + Vector3(sx, sy, sz)
	var zs := long if not turn else ends
	var xs := ends if not turn else long
	if f or not turn or u:
		zs.call(Vector3(a.x, a.y, e.z), Vector3(e.x, a.y, e.z), Vector3(e.x, e.y, e.z), Vector3(a.x, e.y, e.z), Vector3.BACK)
	if k or u:
		zs.call(Vector3(a.x, a.y, a.z), Vector3(e.x, a.y, a.z), Vector3(e.x, e.y, a.z), Vector3(a.x, e.y, a.z), Vector3.FORWARD)
	if l or u:
		xs.call(Vector3(a.x, a.y, a.z), Vector3(a.x, a.y, e.z), Vector3(a.x, e.y, e.z), Vector3(a.x, e.y, a.z), Vector3.LEFT)
	if r or u:
		xs.call(Vector3(e.x, a.y, a.z), Vector3(e.x, a.y, e.z), Vector3(e.x, e.y, e.z), Vector3(e.x, e.y, a.z), Vector3.RIGHT)
	if u:
		if turn:
			quad(Vector3(a.x, e.y, a.z), Vector3(a.x, e.y, e.z), Vector3(e.x, e.y, e.z), Vector3(e.x, e.y, a.z), Vector3.UP, hay, Vector2(0, 0), Vector2(0.92, 0), Vector2(0.92, 0.42), Vector2(0, 0.42))
		else:
			quad(Vector3(a.x, e.y, a.z), Vector3(e.x, e.y, a.z), Vector3(e.x, e.y, e.z), Vector3(a.x, e.y, e.z), Vector3.UP, hay, Vector2(0, 0), Vector2(0.92, 0), Vector2(0.92, 0.42), Vector2(0, 0.42))
	shift = was


func _m_bales() -> void:
	_stack(Vector3(-1.41, 0, -0.92), 3, 2, rng.randi_range(2, 5), 0.35)
	shade(-1.4, 1.4, -0.9, 0.9, 0.5, 0.2)


## A round bale that lies on its side, its axis along x.
func round_bale(o: Vector3, r := 0.76, w := 1.22) -> void:
	inside(Transform3D(Basis(Vector3.UP, PI * 0.5), o + Vector3(0, r, 0)), func():
		var n := 14
		var straw := skin(K.FM_STRAW)
		for k in n:
			var a := Vector2.from_angle(TAU * k / n) * r
			var e := Vector2.from_angle(TAU * (k + 1) / n) * r
			var i := _b.v.size()
			quad(Vector3(a.x, a.y, -w * 0.5), Vector3(e.x, e.y, -w * 0.5), Vector3(e.x, e.y, w * 0.5), Vector3(a.x, a.y, w * 0.5), Vector3((a + e).x, (a + e).y, 0).normalized(), straw, Vector2(0, k * 0.34), Vector2(0, k * 0.34 + 0.34), Vector2(w, k * 0.34 + 0.34), Vector2(w, k * 0.34))
			for q in 4:
				var c := a if q in [0, 3] else e
				_b.n[i + q] = at.basis * Vector3(c.x, c.y, 0).normalized()
		var end := skin(K.FM_SPIRAL)
		var was := shift
		shift = Vector2.ZERO
		for s: float in [-1.0, 1.0]:
			for k in n:
				var a := Vector2.from_angle(TAU * k / n)
				var e := Vector2.from_angle(TAU * (k + 1) / n)
				quad(Vector3(0, 0, s * w * 0.5), Vector3(a.x * r, a.y * r, s * w * 0.5), Vector3(e.x * r, e.y * r, s * w * 0.5), Vector3(e.x * r, e.y * r, s * w * 0.5), Vector3(0, 0, s), end,
					Vector2(0.5, 0.5), Vector2(0.5, 0.5) + a * 0.49, Vector2(0.5, 0.5) + e * 0.49, Vector2(0.5, 0.5) + e * 0.49)
		shift = was)
	bump(o.x - w * 0.5, o.x + w * 0.5, o.y, o.y + r * 1.6, o.z - r * 0.75, o.z + r * 0.75)


func _m_round_bales() -> void:
	for q in 2:
		round_bale(Vector3(-0.75 + q * 1.4, 0, 0))
	if rng.randf() < 0.4:
		round_bale(Vector3(0.0, 0, 0) + Vector3(0, 1.30, 0.0))
	shade(-1.4, 1.4, -0.6, 0.6, 0.5, 0.25)


func _m_trough() -> void:
	# A steel tank that cattle drink from.
	var c := Color(0.66, 0.67, 0.66, K.RIBBED / 255.0)
	turned(0, 0, [Vector2(1.0, 0.0), Vector2(1.0, 0.56), Vector2(1.03, 0.58), Vector2(0.97, 0.58), Vector2(0.97, 0.42)], 16, c, 1.0, 0.36, 3.0)
	turned(0, 0, [Vector2(0.97, 0.44), Vector2(0.0, 0.441)], 16, Color(0.13, 0.20, 0.18, K.ENAMEL / 255.0), 1.0, 0.36, 3.0)
	bump(-1.0, 1.0, 0.0, 0.58, -0.36, 0.36)
	shade(-1.0, 1.0, -0.35, 0.35, 0.5, 0.15)


## Fuel for the tractor, on legs.
func _m_tank() -> void:
	var c := Color([Color(0.56, 0.12, 0.09), Color(0.72, 0.71, 0.66), Color(0.66, 0.50, 0.10)][rng.randi() % 3], K.CHIPPED / 255.0)
	inside(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 2.0, 0)), func():
		turned(0, 0, [Vector2(0.0, -0.80), Vector2(0.44, -0.76), Vector2(0.50, -0.70), Vector2(0.50, 0.70), Vector2(0.44, 0.76), Vector2(0.0, 0.80)], 14, c))
	for x: float in [-0.55, 0.55]:
		for s: float in [-1.0, 1.0]:
			_beam(Vector3(x * 1.15, 0.0, s * 0.52), Vector3(x, 1.72, s * 0.36), 0.05, 0.05, _iron())
		_beam(Vector3(x, 1.56, -0.42), Vector3(x, 1.56, 0.42), 0.05, 0.05, _iron(), true)
	detail(true)
	bar([Vector3(0.78, 1.68, 0), Vector3(0.88, 1.5, 0), Vector3(0.92, 0.7, 0.1), Vector3(0.90, 0.45, 0.25), Vector3(0.86, 1.2, 0.30)], 0.020, Color(0.08, 0.08, 0.08, K.PLASTIC / 255.0), 6)
	detail(false)
	_sign("DIESEL", 40, Color(0.95, 0.94, 0.90) if c.r > 0.5 and c.g < 0.3 else Color(0.12, 0.10, 0.10), Transform3D(Basis.IDENTITY, Vector3(0, 2.05, 0.505)))
	bump(-0.8, 0.8, 0.0, 2.5, -0.5, 0.5)
	shade(-0.7, 0.7, -0.5, 0.5, 0.35, 0.25)


## Sacks of feed on a pallet.
func _m_pallet() -> void:
	var wood := Color(0.60, 0.50, 0.36, K.OLD_WOOD / 255.0)
	for z: float in [-0.45, 0.0, 0.45]:
		box(-0.55, 0.55, 0.02, 0.11, z - 0.04, z + 0.04, wood, ALL)
	for q in 7:
		box(-0.55 + q * 0.165, -0.43 + q * 0.165, 0.11, 0.13, -0.5, 0.5, _tone(wood), ALL, false)
	var n := rng.randi_range(2, 6)
	for y in n:
		for q in 2:
			if y == n - 1 and q == 1 and rng.randf() < 0.5:
				continue
			_sack(Vector3(-0.27 + q * 0.54 + rng.randf_range(-0.02, 0.02), 0.13 + y * 0.13, rng.randf_range(-0.03, 0.03)))
	bump(-0.55, 0.55, 0.0, 0.13 + n * 0.13, -0.5, 0.5)
	shade(-0.55, 0.55, -0.5, 0.5, 0.5, 0.12)


## A sack that lies, its print up.
func _sack(o: Vector3) -> void:
	var w := 0.25
	var l := 0.43
	soft(o.x - w, o.x + w, o.y, o.y + 0.14, o.z - l, o.z + l, 0.06, Color(0.66, 0.58, 0.44, K.CLOTH / 255.0))
	print_top(o.x - w + 0.05, o.x + w - 0.05, o.z - l + 0.05, o.z + l - 0.05, o.y + 0.142, skin(K.FM_SACK))


## Where cattle eat a round bale.
func _m_ring() -> void:
	var c := Color(0.30, 0.42, 0.52, K.CHIPPED / 255.0)
	for y: float in [0.05, 0.55, 1.05]:
		for k in 14:
			var a := Vector2.from_angle(TAU * k / 14) * 1.0
			var e := Vector2.from_angle(TAU * (k + 1) / 14) * 1.0
			rod(Vector3(a.x, y, a.y), Vector3(e.x, y, e.y), 0.022, c, 5)
	for k in 14:
		var a := Vector2.from_angle(TAU * k / 14) * 1.0
		rod(Vector3(a.x, 0.05, a.y), Vector3(a.x, 1.05, a.y), 0.018, c, 5)
	round_bale(Vector3(0, 0, 0), 0.62, 1.05)
	bump(-0.9, 0.9, 0.0, 1.05, -0.9, 0.9)
	shade(-0.9, 0.9, -0.9, 0.9, 0.4, 0.2)


func _m_manure() -> void:
	var c := Color(0.25, 0.19, 0.12, K.PEBBLED / 255.0)
	turned(0, 0, [Vector2(2.1, -0.1), Vector2(1.7, 0.35), Vector2(1.0, 0.85), Vector2(0.4, 1.15), Vector2(0.0, 1.2)], 9, c, 1.0, 0.75)
	bump(-1.5, 1.5, -0.1, 0.5, -1.1, 1.1)


## A windmill that pumps water. Its wheel is a mesh of its own (FarmStreamer turns it).
func _m_windpump() -> void:
	var c := Color(0.60, 0.60, 0.58, K.GALVANIZED / 255.0)
	var h := 9.0
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_beam(Vector3(x * 1.1, -0.2, z * 1.1), Vector3(x * 0.12, h, z * 0.12), 0.05, 0.05, c)
	for q in range(1, 7):
		var y := q * h / 7.0
		var r := lerpf(1.1, 0.12, y / h)
		var y2 := (q - 1) * h / 7.0
		var r2 := lerpf(1.1, 0.12, y2 / h)
		var ring := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
		for k in 4:
			var a: Vector2 = ring[k]
			var e: Vector2 = ring[(k + 1) % 4]
			rod(Vector3(a.x * r, y, a.y * r), Vector3(e.x * r, y, e.y * r), 0.016, c, 4)
			rod(Vector3(a.x * r2, y2, a.y * r2), Vector3(e.x * r, y, e.y * r), 0.010, c, 4)
	rod(Vector3(0, -0.1, 0), Vector3(0, h, 0), 0.022, _iron(), 5)
	box(-0.6, 0.6, h - 0.8, h - 0.75, -0.6, 0.6, Color(0.46, 0.40, 0.33, K.OLD_WOOD / 255.0))
	# The tail that turns it into the wind.
	box(-0.2, 0.25, h + 0.05, h + 0.35, -0.12, 0.12, _iron(1.2))
	rod(Vector3(-0.2, h + 0.2, 0), Vector3(-1.5, h + 0.2, 0), 0.02, c, 5)
	_cutout([Vector2(-1.2, h - 0.12), Vector2(-2.1, h - 0.38), Vector2(-2.1, h + 0.78), Vector2(-1.2, h + 0.52)], Color(0.62, 0.20, 0.14, K.CHIPPED / 255.0))
	for s: Array in [[-1.1, -1.1], [1.1, -1.1], [1.1, 1.1], [-1.1, 1.1]]:
		bump(s[0] - 0.05, s[0] + 0.05, 0.0, 2.0, s[1] - 0.05, s[1] + 0.05)


## The wheel of a windmill, its axle along x.
static func wind_wheel() -> ArrayMesh:
	var kit := FarmMachines.new()
	var c := Color(0.68, 0.68, 0.66, K.GALVANIZED / 255.0)
	for k in 18:
		kit.inside(Transform3D(Basis(Vector3.RIGHT, TAU * k / 18.0), Vector3.ZERO), func():
			kit.quad(Vector3(0.10, 0.42, -0.045), Vector3(-0.02, 0.42, 0.045), Vector3(-0.05, 1.28, 0.16), Vector3(0.14, 1.28, -0.16), Vector3(0.8, 0, 0.6), c, Vector2(0, 0), Vector2(0.1, 0), Vector2(0.3, 0.9), Vector2(0, 0.9))
			kit.rod(Vector3(0.05, 0.0, 0), Vector3(0.05, 1.05, 0), 0.007, c, 3))
	for r: float in [0.48, 1.05]:
		for k in 18:
			var a := Vector2.from_angle(TAU * k / 18.0) * r
			var e := Vector2.from_angle(TAU * (k + 1) / 18.0) * r
			kit.rod(Vector3(0.05, a.x, a.y), Vector3(0.05, e.x, e.y), 0.010, c, 3)
	return kit.main.mesh()
