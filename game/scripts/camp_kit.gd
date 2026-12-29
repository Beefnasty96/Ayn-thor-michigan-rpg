class_name CampKit
extends McFatMaker
## Builds what stands on campgrounds as models, each once (CampModels): Campgrounds puts them on the map in MultiMeshes.
## This file has the tools and everything small: tables, fire rings, posts, pumps, tents, gear. CampTrailers has the campers,
## CampHuts the cabins, bathhouses and toilets.
##
## A model stands in its own space: x to the right as you look at its front, y up from the ground, z towards you; (0, 0) is its
## middle. The material shows only the front of every face (WorldAssets.camp_material): a window pane that is drawn only from
## outside is dark glass from there, and clear for somebody in the room.
## Safe on a worker thread.

const OLD := Color(0.50, 0.42, 0.32, K.OLD_WOOD / 255.0)
const PINE := Color(0.62, 0.47, 0.30, K.PINE / 255.0)
const BROWN := Color(0.33, 0.22, 0.14, K.PLANKS / 255.0)          ## the paint of the DNR
const BROWN_PAINT := Color(0.29, 0.19, 0.12, K.PAINT / 255.0)
const TAN := Color(0.66, 0.57, 0.43, K.PAINT / 255.0)
const IRON := Color(0.13, 0.13, 0.13, K.STEEL / 255.0)
const RUST := Color(0.40, 0.24, 0.15, K.RUSTY / 255.0)
const GALVANIZED := Color(0.60, 0.61, 0.61, K.GALVANIZED / 255.0)
const CEMENT := Color(0.60, 0.58, 0.54, K.PEBBLED / 255.0)
const ASH := Color(0.30, 0.29, 0.28, K.PEBBLED / 255.0)
const CHAR := Color(0.09, 0.08, 0.075, K.OLD_WOOD / 255.0)
const BARK := Color(0.36, 0.28, 0.21, K.BARN / 255.0)
const CUT := Color(0.74, 0.60, 0.42, K.PINE / 255.0)
const PANE := Color(0.17, 0.22, 0.25, K.ENAMEL / 255.0)
const DARK := Color(0.07, 0.07, 0.075, K.CLOTH / 255.0)
const NET := Color(0.16, 0.17, 0.17, K.MESH / 255.0)
const CANVAS := Color(0.84, 0.84, 0.84, K.CLOTH / 255.0)          ## cloth that gets its colour from its place in the MultiMesh
const RUBBER := Color(0.10, 0.10, 0.10, K.PEBBLED / 255.0)
const ALUMINUM := Color(0.70, 0.71, 0.72, K.BRUSHED / 255.0)
const LEAVES := {"camper": Color(0.80, 0.80, 0.78, K.ENAMEL / 255.0), "flap": Color(0.62, 0.62, 0.62, K.CLOTH / 255.0), "steel": BROWN_PAINT, "screen": NET, "boards": Color(0.43, 0.30, 0.19, K.PLANKS / 255.0)}
const FABRICS := [Color(0.62, 0.17, 0.14), Color(0.16, 0.30, 0.50), Color(0.19, 0.38, 0.25), Color(0.78, 0.46, 0.14), Color(0.42, 0.42, 0.43), Color(0.45, 0.24, 0.48)]


## A finished model.
class Model:
	var name := ""
	var main: ArrayMesh                  ## its outside
	var buf: Buf                         ## the same before it was a mesh, only of what is in caves
	var far: Buf                         ## all of it with few triangles, for far away and for shadows
	var room: ArrayMesh                  ## what is inside, or null
	var solid: PackedVector3Array        ## collision triangles
	var containers: Array                ## as FurnitureMaker has them, places in the model's space
	var doors: Array                     ## [{"at": the foot of its hinge, "size": Vector2, "mesh", "swing": which way it opens, "roll", "word"}]
	var box: AABB                        ## of all of it
	var shape: ConcavePolygonShape3D     ## the same for the physics, or null
	var words: Array                     ## lettering: [[middle, which way it faces, text, height of capitals, widest, paint], ...]


var room := Buf.new()
var doors := []
var words := []
var indoors := false                     ## everything drawn now belongs to the inside
var plain := false                       ## it is being built for far away: large faces only, holes painted on
var _lost := Buf.new()                   ## where goes what nobody sees from there


func _init() -> void:
	rng.seed = 1


func model(name_: String) -> Model:
	var m := Model.new()
	var other: CampKit = get_script().new()
	other.plain = true
	other.rng.seed = hash(name_)
	other.build(name_)
	m.far = other.main
	rng.seed = hash(name_)
	build(name_)
	m.name = name_
	if name_.begins_with("cave_"):
		m.buf = main                     # CaveKit makes one mesh of all of them
	else:
		m.main = main.mesh()
	m.room = room.mesh()
	m.solid = solid
	if not solid.is_empty():
		m.shape = ConcavePolygonShape3D.new()
		m.shape.backface_collision = true
		m.shape.set_faces(solid)
	m.containers = containers
	m.doors = doors
	m.words = words
	var points := main.v
	m.box = AABB(points[0], Vector3.ZERO)
	for p in points:
		m.box = m.box.expand(p)
	return m


func build(name_: String) -> void:
	call("_c_" + name_)


# ------------------------------------------------------------------ tools

## (There is no separate mesh for the small parts here: what is small is left out of the simple version.)
func detail(on: bool) -> void:
	if plain:
		_b = _lost if indoors or on else main
	else:
		_b = room if indoors else main


## Draw something into the mesh of the inside.
func indoor(draw: Callable) -> void:
	if plain:
		return
	var keep := indoors
	indoors = true
	detail(false)
	draw.call()
	indoors = keep
	detail(false)


# How the simple shapes look from afar: thin things and small faces are left out, round things have few corners.

func box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col: Color, faces := ALL, up := false) -> void:
	if plain:
		var x := x1 - x0
		var y := y1 - y0
		var z := z1 - z0
		if x + y + z - maxf(x, maxf(y, z)) - minf(x, minf(y, z)) < 0.10:
			return
		faces &= ~BOTTOM
		if x * y < 0.04:
			faces &= ~(FRONT | BACK)
		if y * z < 0.04:
			faces &= ~(LEFT | RIGHT)
		if x * z < 0.04:
			faces &= ~TOP
	super(x0, x1, y0, y1, z0, z1, col, faces, up)


func soft(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, r: float, col: Color) -> void:
	if plain:
		box(x0, x1, y0, y1, z0, z1, col)
	else:
		super(x0, x1, y0, y1, z0, z1, r, col)


func rod(a: Vector3, b: Vector3, r: float, col: Color, sides := 6) -> void:
	if not plain:
		super(a, b, r, col, sides)
	elif r > 0.035:
		super(a, b, r, col, 4)


func turned(x: float, z: float, profile: Array, sides: int, col: Color, sx := 1.0, sz := 1.0, square := 2.0) -> void:
	if plain:
		if profile.all(func(p: Vector2) -> bool: return p.x * maxf(sx, sz) < 0.16):
			return
		sides = mini(sides, 8)
		if profile.size() > 4:
			profile = [profile[0], profile[int(profile.size() / 3.0)], profile[int(profile.size() * 0.6)], profile[-1]]
	super(x, z, profile, sides, col, sx, sz, square)


func bump(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	if not plain:
		super(x0, x1, y0, y1, z0, z1)


static func _skin(c: Color, skin: int) -> Color:
	return Color(c, skin / 255.0)


static func _dim(c: Color, k: float) -> Color:
	return Color(c.r * k, c.g * k, c.b * k, c.a)


## Draw something turned by so many degrees (against the clock, from above) at a place.
func turn(x: float, y: float, z: float, degrees: float, draw: Callable) -> void:
	inside(Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)), Vector3(x, y, z)), draw)


## A design of the furniture catalog with the middle of its back at a place, its front turned by so many degrees from z.
func piece(id: String, x: float, y: float, z: float, degrees := 0.0, wide := 0.0, style := "rustic") -> void:
	if plain:
		return
	var d := FurnitureCatalog.design(id)
	var size := FurnitureCatalog.size(rng, d)
	if wide > 0.0:
		size.x = wide
	var look := FurnitureCatalog.look(rng, d, style)
	var seed_ := rng.randi()
	var state := rng.state
	var own := rng.seed
	turn(x, y + float(d.get("hang", 0.0)), z, degrees, func():
		make(d, size, look, at * Transform3D(Basis.IDENTITY, Vector3(-size.x * 0.5, 0.0, 0.0)), seed_))
	rng.seed = own
	rng.state = state
	shift = Vector2.ZERO
	detail(false)


## Something to search that isn't in the catalog.
func hold(name_: String, pounds: int, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, design := "cooler") -> void:
	containers.append({"id": containers.size() + 1, "name": name_, "design": design, "lb": pounds, "box": AABB(Vector3(x0, y0, z0), Vector3(x1 - x0, y1 - y0, z1 - z0)), "at": at, "part": ""})


## White letters on something painted, read from the front.
func letters(mid: Vector3, text: String, caps: float, widest: float, paint: Color) -> void:
	words.append([at * mid, at.basis.z, text, caps, widest, paint])


## A flat shape given by its corners (in order round it) that faces `nrm`.
func fan(points: Array, nrm: Vector3, col: Color, uvs: Array) -> void:
	var i := _b.v.size()
	for q in points.size():
		_vert(points[q], nrm, col, uvs[q])
	for q in range(1, points.size() - 1):
		var a: Vector3 = points[0]
		if ((points[q] - a) as Vector3).cross(points[q + 1] - a).dot(nrm) > 0.0:
			_b.idx.append_array([i, i + q + 1, i + q])
		else:
			_b.idx.append_array([i, i + q, i + q + 1])


## A squared timber from a to b, w wide and d high.
func beam(a: Vector3, b: Vector3, w: float, d: float, c: Color) -> void:
	var z := b - a
	var long := z.length()
	if long < 0.01:
		return
	z /= long
	var x := (Vector3.UP if absf(z.y) < 0.95 else Vector3.BACK).cross(z).normalized()
	inside(Transform3D(Basis(x, z.cross(x), z), a), func(): box(-w * 0.5, w * 0.5, -d * 0.5, d * 0.5, 0.0, long, c))


## An upright convex shape (x, y) cut into pieces around its holes.
static func _cut(shape: PackedVector2Array, holes: Array) -> Array:
	var lo := shape[0]
	var up := shape[0]
	for p in shape:
		lo = lo.min(p)
		up = up.max(p)
	var stops := [lo.x, up.x]
	for h: Dictionary in holes:
		stops.append_array([h.x0, h.x1])
	stops.sort()
	var out := []
	for q in stops.size() - 1:
		var a: float = stops[q]
		var b: float = stops[q + 1]
		if b - a < 0.002:
			continue
		var rows := [[lo.y, up.y]]
		for h: Dictionary in holes:
			if float(h.x0) > (a + b) * 0.5 or float(h.x1) < (a + b) * 0.5:
				continue
			var left := []
			for r: Array in rows:
				if float(h.y0) > r[0]:
					left.append([r[0], minf(h.y0, r[1])])
				if float(h.y1) < r[1]:
					left.append([maxf(h.y1, r[0]), r[1]])
			rows = left
		for r: Array in rows:
			var part := GroundDrape._clip(GroundDrape._clip(shape, Vector2.RIGHT, a, -1.0), Vector2.RIGHT, b, 1.0)
			part = GroundDrape._clip(GroundDrape._clip(part, Vector2.DOWN, r[0], -1.0), Vector2.DOWN, r[1], 1.0)
			if part.size() >= 3:
				out.append(part)
	return out


static func oblong(x0: float, x1: float, y0: float, y1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])


## A wall under a gable: from x0 to x1, up to y1 at the sides and `rise` more in the middle.
static func gabled(x0: float, x1: float, y0: float, y1: float, rise: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2((x0 + x1) * 0.5, y1 + rise), Vector2(x0, y1)])


func panel(shape: PackedVector2Array, holes: Array, z: float, out: bool, col: Color, up := false) -> void:
	for part: PackedVector2Array in _cut(shape, holes):
		var points := []
		var uvs := []
		for p in part:
			points.append(Vector3(p.x, p.y, z))
			uvs.append(Vector2(p.y, p.x) if up else p)
		fan(points, Vector3.BACK if out else Vector3.FORWARD, col, uvs)


## A wall in a space of its own: x along it, y up, its outside at z = 0 facing z. Holes: {"x0", "x1", "y0", "y1"}, and
## "door": which leaf (see _leaf), "right": hinges on that side, "in": opens inwards; "open": nothing in it; else a window ("bars": how many panes).
func wall(shape: PackedVector2Array, holes: Array, thick: float, outside: Color, within: Color, trim: Color, up := false, frame := 0.055) -> void:
	if plain:
		panel(shape, [], 0.0, true, outside, up)
		_painted(holes, 0.012)
		return
	panel(shape, holes, 0.0, true, outside, up)
	indoor(func():
		panel(shape, holes, -thick, false, within, up)
		for h: Dictionary in holes:
			# The thickness of the wall.
			side(h.x0, h.y0, h.y1, -thick, 0.0, trim, true)
			side(h.x1, h.y0, h.y1, -thick, 0.0, trim, false)
			flat(h.x0, h.x1, -thick, 0.0, h.y1, trim, false)
			flat(h.x0, h.x1, -thick, 0.0, h.y0, trim, true))
	for h: Dictionary in holes:
		var door: bool = h.has("door")
		if not door and not h.has("open"):
			front(h.x0, h.x1, h.y0, h.y1, -0.012, PANE)
		if frame > 0.0:
			detail(true)
			var f := frame
			for x: Array in [[h.x0 - f, h.x0], [h.x1, h.x1 + f]]:
				box(x[0], x[1], h.y0 - (0.0 if door else f), h.y1 + f, 0.0, 0.022, trim, FRONT | LEFT | RIGHT | TOP, true)
			box(h.x0, h.x1, h.y1, h.y1 + f, 0.0, 0.022, trim, FRONT | TOP | BOTTOM)
			if not door:
				box(h.x0 - f, h.x1 + f, h.y0 - f, h.y0, 0.0, 0.035, trim, FRONT | TOP | BOTTOM | LEFT | RIGHT)
				for q in int(h.get("bars", 1)) - 1:
					var x := lerpf(h.x0, h.x1, (q + 1.0) / float(h.bars))
					box(x - 0.014, x + 0.014, h.y0, h.y1, -0.03, 0.01, trim, ALL, true)
			detail(false)
		if door:
			_hang_door(h, thick)
	var gaps := holes.filter(func(h): return h.has("door") or h.has("open"))
	for part: PackedVector2Array in _cut(shape, gaps):
		var lo := part[0]
		var hi := part[0]
		for p in part:
			lo = lo.min(p)
			hi = hi.max(p)
		bump(lo.x, hi.x, lo.y, hi.y, -maxf(thick, 0.08), 0.0)


## Windows and doors as they look from afar.
func _painted(holes: Array, z: float) -> void:
	for h: Dictionary in holes:
		front(h.x0, h.x1, h.y0, h.y1, z, LEAVES.get(h.get("door", ""), DARK) if h.has("door") or h.has("open") else PANE)


func _hang_door(h: Dictionary, thick: float) -> void:
	if plain:
		_painted([h], 0.0)
		return
	var wide: float = h.x1 - h.x0
	var high: float = h.y1 - h.y0
	var right: bool = h.get("right", false)
	var kind: String = h.door
	var foot := Transform3D(Basis(Vector3.UP, PI) if right else Basis.IDENTITY, Vector3(h.x1 if right else h.x0, h.y0, -thick * 0.5))
	var out := 1.0 if right else -1.0
	doors.append({"at": at * foot, "size": Vector2(wide, high), "mesh": _leaf(kind, wide, high), "swing": -out if h.get("in", false) else out, "roll": kind == "flap",
		"word": "tent" if kind == "flap" else "door"})


## The leaf of a door, from its hinge along x.
func _leaf(kind: String, w: float, h: float) -> ArrayMesh:
	var keep := _b
	var there := at
	_b = Buf.new()
	at = Transform3D.IDENTITY
	var g := 0.012
	match kind:
		"camper":
			soft(g, w - g, g, h - g, -0.018, 0.018, 0.012, Color(0.86, 0.86, 0.84, K.ENAMEL / 255.0))
			for z: float in [-0.020, 0.020]:
				box(w * 0.2, w * 0.8, h * 0.55, h * 0.88, minf(z, 0.0), maxf(z, 0.0), PANE)
			for z: float in [-0.05, 0.02]:
				soft(w - 0.13, w - 0.06, h * 0.43, h * 0.49, z, z + 0.03, 0.01, IRON)
		"flap":
			var c := _dim(CANVAS, 0.86)
			box(g, w - g, 0.0, h, -0.006, 0.006, c)
			for z: float in [-0.009, 0.009]:
				box(w * 0.16, w * 0.84, h * 0.50, h * 0.86, minf(z, 0.0), maxf(z, 0.0), NET)
				box(w * 0.5 - 0.012, w * 0.5 + 0.012, 0.0, h * 0.5, minf(z, 0.0), maxf(z, 0.0), IRON)
		"steel":
			box(g, w - g, g, h - g, -0.022, 0.022, BROWN_PAINT)
			for z: float in [-0.055, 0.022]:
				box(w - 0.16, w - 0.07, 0.95, 1.15, z, z + 0.033, ALUMINUM)
		"screen":
			for x: float in [g, w - 0.10]:
				box(x, x + 0.09, 0.0, h - g, -0.015, 0.015, OLD, ALL, true)
			for y: float in [0.02, h * 0.42, h - 0.11]:
				box(0.10, w - 0.10, y, y + 0.09, -0.015, 0.015, OLD)
			box(0.10, w - 0.10, 0.11, h * 0.42, -0.004, 0.004, NET)
			box(0.10, w - 0.10, h * 0.42 + 0.09, h - 0.11, -0.004, 0.004, NET)
		_:
			# Boards, with braces across them.
			var c := Color(0.45, 0.31, 0.20, K.PLANKS / 255.0)
			box(g, w - g, g, h - g, -0.020, 0.020, c, ALL, true)
			for z: Array in [[-0.040, -0.020], [0.020, 0.040]]:
				for y: float in [0.22, h - 0.36]:
					box(0.05, w - 0.05, y, y + 0.12, z[0], z[1], _dim(c, 0.8))
				soft(w - 0.12, w - 0.08, 0.92, 1.10, z[0] - 0.02, z[1] + 0.02, 0.01, IRON)
	var mesh := _b.mesh()
	_b = keep
	at = there
	return mesh


## A gable roof with its ridge along x, over walls from x0 to x1 and z0 to z1 that are y high.
func gable(x0: float, x1: float, z0: float, z1: float, y: float, rise: float, over: float, col: Color, under: Color, ends := -1.0, thick := 0.07) -> void:
	var half := (z1 - z0) * 0.5
	var mid := (z0 + z1) * 0.5
	var low := y - rise / half * over
	var a := x0 - (over if ends < 0.0 else ends)
	var b := x1 + (over if ends < 0.0 else ends)
	var slope := Vector2(half + over, y + rise - low).length()
	for s: float in [-1.0, 1.0]:
		var n := Vector3(0.0, half, s * rise).normalized()
		var p := [Vector3(a, low, mid + s * (half + over)), Vector3(b, low, mid + s * (half + over)), Vector3(b, y + rise, mid), Vector3(a, y + rise, mid)]
		var uv := [Vector2(0.0, a), Vector2(0.0, b), Vector2(slope, b), Vector2(slope, a)]
		var up := Vector3(0.0, thick, 0.0)
		quad(p[0] + up, p[1] + up, p[2] + up, p[3] + up, n, col, uv[0], uv[1], uv[2], uv[3])
		quad(p[0], p[1], p[2], p[3], -n, under, uv[0], uv[1], uv[2], uv[3])
		if plain:
			continue
		quad(p[0], p[1], p[1] + up, p[0] + up, Vector3(0, 0, s), _dim(under, 0.8), Vector2(a, 0), Vector2(b, 0), Vector2(b, thick), Vector2(a, thick))
		for e: Array in [[0, 3, Vector3.LEFT], [1, 2, Vector3.RIGHT]]:
			quad(p[e[0]], p[e[1]], p[e[1]] + up, p[e[0]] + up, e[2], _dim(under, 0.8), Vector2(0, 0), Vector2(slope, 0), Vector2(slope, thick), Vector2(0, thick))
		solid.append_array([at * p[0], at * p[1], at * p[2], at * p[0], at * p[2], at * p[3]])


## What one sees of such a roof from the room under it.
func ceiling(x0: float, x1: float, z0: float, z1: float, y: float, rise: float, col: Color) -> void:
	var mid := (z0 + z1) * 0.5
	var half := (z1 - z0) * 0.5
	var slope := Vector2(half, rise).length()
	for s: float in [-1.0, 1.0]:
		var low := y - 0.012
		quad(Vector3(x0, low, mid + s * half), Vector3(x1, low, mid + s * half), Vector3(x1, low + rise, mid), Vector3(x0, low + rise, mid), Vector3(0.0, -half, -s * rise).normalized(), col,
			Vector2(0.0, x0), Vector2(0.0, x1), Vector2(slope, x1), Vector2(slope, x0))


## A roof that slopes to all four sides.
func hip(x0: float, x1: float, z0: float, z1: float, y: float, rise: float, over: float, col: Color, under: Color) -> void:
	var a := Vector2(x0 - over, z0 - over)
	var b := Vector2(x1 + over, z1 + over)
	var w := b - a
	var r := minf(w.x, w.y) * 0.5
	var p := [Vector3(a.x, y, b.y), Vector3(b.x, y, b.y), Vector3(b.x, y, a.y), Vector3(a.x, y, a.y)]
	var tops := [Vector3(a.x + r, y + rise, (a.y + b.y) * 0.5), Vector3(b.x - r, y + rise, (a.y + b.y) * 0.5)] if w.x >= w.y else [Vector3((a.x + b.x) * 0.5, y + rise, b.y - r), Vector3((a.x + b.x) * 0.5, y + rise, a.y + r)]
	var near := [[0, 1], [1, 1], [1, 0], [0, 0]] if w.x >= w.y else [[0, 0], [0, 1], [1, 1], [1, 0]]
	for q in 4:
		var c: Vector3 = p[q]
		var d: Vector3 = p[(q + 1) % 4]
		var points := [c, d, tops[near[q][1]]]
		if near[q][0] != near[q][1]:
			points.append(tops[near[q][0]])
		var along := (d - c).normalized()
		var n := along.cross(points[2] - c).normalized()
		if n.y < 0.0:
			n = -n
		var into := n.cross(along)
		var uvs := points.map(func(e): return Vector2((e - c).dot(into), (e - c).dot(along)))
		fan(points, n, col, uvs)
		solid.append_array([at * points[0], at * points[1], at * points[2]])
	flat(a.x, b.x, a.y, b.y, y - 0.004, under, false)
	box(a.x, b.x, y - 0.14, y, b.y - 0.02, b.y, under, FRONT | BACK)
	box(a.x, b.x, y - 0.14, y, a.y, a.y + 0.02, under, FRONT | BACK)
	box(a.x, a.x + 0.02, y - 0.14, y, a.y, b.y, under, LEFT | RIGHT)
	box(b.x - 0.02, b.x, y - 0.14, y, a.y, b.y, under, LEFT | RIGHT)


## Steps before a door, down to the ground: x0 to x1 wide, from `high` at z0 outwards. People walk up a slope.
func stairs(x0: float, x1: float, high: float, z0: float, c: Color, run := 0.30) -> void:
	var n := maxi(1, ceili(high / 0.20))
	if plain:
		box(x0, x1, 0.0, high, z0, z0 + run * (n + 1) * 0.5, c, FRONT | TOP | LEFT | RIGHT)
		return
	var each := high / n
	for q in n:
		box(x0, x1, 0.0 if q == 0 else each * q - 0.02, each * (q + 1), z0, z0 + run * (n - q), c, FRONT | TOP | LEFT | RIGHT)
	var far := z0 + run * n + 0.12
	var a := at * Vector3(x0, high + 0.01, z0 - 0.02)
	var b := at * Vector3(x1, high + 0.01, z0 - 0.02)
	# (On into the ground: it may lie lower here.)
	var deep := 0.3 * (far - z0) / high
	var e := at * Vector3(x1, -0.32, far + deep)
	var d := at * Vector3(x0, -0.32, far + deep)
	solid.append_array([a, b, e, a, e, d])


# ------------------------------------------------------------------ on every campsite

## A picnic table of boards on a frame, its length along x.
func _picnic(frame: Color, boards: Color, long := 1.83) -> void:
	var h := long * 0.5
	if plain:
		box(-h, h, 0.72, 0.76, -0.36, 0.36, boards)
		for s: float in [-1.0, 1.0]:
			box(-h, h, 0.42, 0.46, s * 0.69 - 0.14, s * 0.69 + 0.14, boards)
		return
	for q in 5:
		box(-h, h, 0.72, 0.76, -0.36 + q * 0.145, -0.36 + q * 0.145 + 0.135, _dim(boards, 0.92 + 0.05 * (q % 3)))
	for s: float in [-1.0, 1.0]:
		for q in 2:
			var z := s * (0.62 + q * 0.145)
			box(-h, h, 0.42, 0.46, z - 0.068, z + 0.068, _dim(boards, 0.98 - 0.06 * q))
	for x: float in [-h * 0.66, h * 0.66]:
		beam(Vector3(x, 0.40, -0.80), Vector3(x, 0.40, 0.80), 0.05, 0.05, frame)
		beam(Vector3(x, 0.69, -0.35), Vector3(x, 0.69, 0.35), 0.05, 0.05, frame)
		for s: float in [-1.0, 1.0]:
			beam(Vector3(x, 0.0, s * 0.66), Vector3(x, 0.70, s * 0.22), 0.05, 0.05, frame)
	bump(-h, h, 0.0, 0.76, -0.36, 0.36)
	for s: float in [-1.0, 1.0]:
		bump(-h, h, 0.30, 0.46, s * 0.70 - 0.14, s * 0.70 + 0.14)


func _c_table() -> void:
	_picnic(_dim(OLD, 0.85), OLD)


func _c_table_steel() -> void:
	_picnic(GALVANIZED, Color(0.55, 0.40, 0.26, K.PINE / 255.0))


func _logs_in_fire(burnt: bool) -> void:
	detail(true)
	for q in 4:
		var way := Vector2.from_angle(q * 1.7 + 0.4)
		var c := CHAR if burnt or q > 1 else BARK
		rod(Vector3(-way.x * 0.24, 0.10 + 0.03 * q, -way.y * 0.24), Vector3(way.x * 0.26, 0.15 + 0.03 * q, way.y * 0.26), 0.042, c, 6)
	detail(false)


## The steel ring of the DNR with its grate.
func _c_ring() -> void:
	turned(0, 0, [Vector2(0.46, 0.0), Vector2(0.46, 0.28)], 14, RUST)
	turned(0, 0, [Vector2(0.43, 0.28), Vector2(0.43, 0.06)], 14, _dim(RUST, 0.4))
	turned(0, 0, [Vector2(0.46, 0.28), Vector2(0.43, 0.28)], 14, _dim(RUST, 1.2))
	turned(0, 0, [Vector2(0.43, 0.06), Vector2(0.0, 0.09)], 14, ASH)
	detail(true)
	for q in 6:
		var x := -0.20 + q * 0.08
		rod(Vector3(x, 0.33, -0.42), Vector3(x, 0.33, 0.02), 0.008, IRON, 4)
	for z: float in [-0.42, 0.02]:
		rod(Vector3(-0.22, 0.33, z), Vector3(0.22, 0.33, z), 0.010, IRON, 4)
	rod(Vector3(-0.22, 0.10, -0.42), Vector3(-0.22, 0.34, -0.42), 0.012, IRON, 4)
	rod(Vector3(0.22, 0.10, -0.42), Vector3(0.22, 0.34, -0.42), 0.012, IRON, 4)
	_logs_in_fire(true)
	bump(-0.40, 0.40, 0.0, 0.30, -0.40, 0.40)


func _c_ring_fresh() -> void:
	turned(0, 0, [Vector2(0.46, 0.0), Vector2(0.46, 0.28)], 14, _dim(RUST, 0.8))
	turned(0, 0, [Vector2(0.43, 0.28), Vector2(0.43, 0.06)], 14, _dim(RUST, 0.35))
	turned(0, 0, [Vector2(0.46, 0.28), Vector2(0.43, 0.28)], 14, RUST)
	turned(0, 0, [Vector2(0.43, 0.06), Vector2(0.0, 0.08)], 14, ASH)
	_logs_in_fire(false)
	bump(-0.40, 0.40, 0.0, 0.30, -0.40, 0.40)


## The big fire of a group camp, with logs to sit on round it.
func _c_campfire() -> void:
	for q in 13:
		var a := TAU * q / 13.0
		turn(cos(a) * 0.85, 0.0, sin(a) * 0.85, -rad_to_deg(a), func(): soft(-0.15, 0.15, -0.05, 0.22 + 0.05 * (q % 3), -0.21, 0.21, 0.07, _dim(CEMENT, 0.72 + 0.12 * (q % 3))))
	turned(0, 0, [Vector2(0.85, 0.03), Vector2(0.4, 0.08), Vector2(0.0, 0.12)], 12, ASH)
	inside(Transform3D(Basis.IDENTITY.scaled(Vector3(1.8, 1.5, 1.8)), Vector3.ZERO), func(): _logs_in_fire(true))
	for q in 5:
		turn(0, 0, 0, 20.0 + q * 72.0, func():
			rod(Vector3(-1.0, 0.21, 2.5), Vector3(1.0, 0.21, 2.5), 0.21, BARK, 8)
			for x: float in [-1.0, 1.0]:
				inside(Transform3D(Basis(Vector3.BACK, -PI * 0.5 * signf(x)), Vector3(x, 0.21, 2.5)), func(): turned(0, 0, [Vector2(0.21, 0.001), Vector2(0.0, 0.001)], 8, CUT))
			bump(-1.0, 1.0, 0.0, 0.40, 2.32, 2.68))
	bump(-0.9, 0.9, 0.0, 0.26, -0.9, 0.9)


## The post with the number of a site (Campgrounds writes it on).
func _c_post() -> void:
	box(-0.07, 0.07, 0.0, 0.92, -0.07, 0.07, BROWN_PAINT, SIDES, true)
	quad(Vector3(-0.07, 0.86, 0.07), Vector3(0.07, 0.86, 0.07), Vector3(0.07, 0.92, -0.07), Vector3(-0.07, 0.92, -0.07), Vector3(0, 0.92, 0.39), _dim(BROWN_PAINT, 1.3), Vector2.ZERO, Vector2(0.14, 0), Vector2(0.14, 0.14), Vector2(0, 0.14))
	bump(-0.07, 0.07, 0.0, 0.92, -0.07, 0.07)


## Electricity, and where the site is full, water.
func _c_pedestal() -> void:
	box(-0.10, 0.10, 0.0, 1.05, -0.08, 0.08, Color(0.40, 0.42, 0.40, K.ENAMEL / 255.0), ALL & ~BOTTOM)
	box(-0.13, 0.13, 0.62, 1.08, -0.11, 0.12, Color(0.46, 0.48, 0.46, K.ENAMEL / 255.0))
	detail(true)
	box(-0.10, 0.10, 0.68, 1.02, 0.12, 0.13, Color(0.36, 0.38, 0.36, K.ENAMEL / 255.0), FRONT | SIDES)
	soft(-0.05, 0.05, 0.72, 0.76, 0.13, 0.15, 0.008, IRON)
	box(-0.07, 0.07, 0.30, 0.42, 0.08, 0.083, Color(0.78, 0.62, 0.10, K.ENAMEL / 255.0), FRONT)
	detail(false)
	bump(-0.13, 0.13, 0.0, 1.08, -0.11, 0.12)


func _c_woodpile() -> void:
	for row in 3:
		for q in 6 - row:
			var x := -0.42 + q * 0.165 + row * 0.082
			rod(Vector3(x, 0.08 + row * 0.14, -0.21), Vector3(x + 0.01, 0.08 + row * 0.14, 0.21), 0.078, _dim(BARK, 0.85 + 0.1 * ((q + row) % 3)), 6)
	detail(true)
	for row in 3:
		for q in 6 - row:
			var x := -0.42 + q * 0.165 + row * 0.082
			inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x + 0.01, 0.08 + row * 0.14, 0.212)), func(): turned(0, 0, [Vector2(0.07, 0.0), Vector2(0.0, 0.0)], 6, _dim(CUT, 0.9 + 0.06 * (q % 3))))
	detail(false)
	bump(-0.5, 0.5, 0.0, 0.42, -0.21, 0.21)


# ------------------------------------------------------------------ for the whole campground

## A water spigot on a post over a square of gravel or concrete.
func _c_tap() -> void:
	box(-0.60, 0.60, -0.30, 0.05, -0.60, 0.60, CEMENT, ALL & ~BOTTOM)
	box(-0.07, 0.07, 0.05, 0.95, -0.07, 0.07, OLD, ALL & ~BOTTOM, true)
	detail(true)
	bar([Vector3(0, 0.80, 0.07), Vector3(0, 0.80, 0.16), Vector3(0, 0.74, 0.19)], 0.016, Color(0.70, 0.55, 0.25, K.BRUSHED / 255.0), 6)
	rod(Vector3(-0.04, 0.85, 0.12), Vector3(0.04, 0.85, 0.12), 0.012, Color(0.60, 0.10, 0.08, K.ENAMEL / 255.0), 5)
	turned(0, 0.28, [Vector2(0.16, 0.052), Vector2(0.0, 0.052)], 10, IRON)
	detail(false)
	bump(-0.07, 0.07, 0.0, 0.95, -0.07, 0.07)


## The hand pump of a rustic campground.
func _c_pump() -> void:
	var c := Color(0.20, 0.31, 0.22, K.ENAMEL / 255.0)
	box(-0.75, 0.75, -0.30, 0.10, -0.75, 0.75, CEMENT, ALL & ~BOTTOM)
	turned(0, 0, [Vector2(0.15, 0.10), Vector2(0.15, 0.13), Vector2(0.065, 0.15), Vector2(0.06, 0.95), Vector2(0.09, 0.97), Vector2(0.09, 1.22), Vector2(0.05, 1.28), Vector2(0.0, 1.29)], 10, c)
	bar([Vector3(0, 1.08, 0.05), Vector3(0, 1.08, 0.24), Vector3(0, 0.98, 0.31)], 0.035, c, 7)
	bar([Vector3(0, 1.26, 0), Vector3(0, 1.42, -0.02), Vector3(0, 1.38, -0.20), Vector3(0, 0.72, -0.52)], 0.018, c, 5)
	bump(-0.75, 0.75, -0.1, 0.10, -0.75, 0.75)
	bump(-0.09, 0.09, 0.10, 1.28, -0.10, 0.12)


## Where campers empty their tanks.
func _c_dump() -> void:
	box(-1.6, 1.6, -0.25, 0.04, -2.2, 2.2, CEMENT, ALL & ~BOTTOM)
	turned(0.4, 0.2, [Vector2(0.34, 0.042), Vector2(0.12, 0.030)], 12, _dim(CEMENT, 0.8))
	turned(0.4, 0.2, [Vector2(0.13, 0.05), Vector2(0.12, 0.07), Vector2(0.0, 0.07)], 10, IRON)
	for x: float in [-1.0, 1.1]:
		rod(Vector3(x, 0.0, -1.6), Vector3(x, 1.7, -1.6), 0.045, GALVANIZED, 6)
	bar([Vector3(-1.0, 1.68, -1.6), Vector3(-1.0, 1.85, -1.45), Vector3(-1.0, 1.7, -1.2), Vector3(-0.9, 0.5, -1.45)], 0.022, RUBBER, 5)
	box(0.80, 1.40, 1.20, 1.70, -1.56, -1.53, Color(0.62, 0.10, 0.08, K.ENAMEL / 255.0))
	letters(Vector3(1.10, 1.53, -1.525), "DUMP", 0.10, 0.50, Color(0.62, 0.10, 0.08))
	letters(Vector3(1.10, 1.36, -1.525), "STATION", 0.10, 0.52, Color(0.62, 0.10, 0.08))
	bump(-1.05, -0.95, 0.0, 1.7, -1.65, -1.55)
	bump(1.05, 1.15, 0.0, 1.7, -1.65, -1.55)


## A dumpster behind boards.
func _c_bin() -> void:
	var c := Color(0.17, 0.30, 0.22, K.ENAMEL / 255.0)
	box(-2.0, 2.0, -0.3, 0.05, -1.3, 1.3, CEMENT, ALL & ~BOTTOM)
	for w: Array in [[-1.95, -1.90, -1.25, 1.1], [1.90, 1.95, -1.25, 1.1], [-1.90, 1.90, -1.25, -1.20]]:
		box(w[0], w[1], 0.05, 1.75, w[2], w[3], BROWN, ALL & ~BOTTOM, true)
		bump(w[0], w[1], 0.0, 1.75, w[2], w[3])
	box(-0.95, 0.95, 0.20, 1.20, -0.85, 0.45, c)
	box(-0.88, 0.88, 0.05, 0.20, -0.7, 0.3, _dim(c, 0.6), SIDES)
	quad(Vector3(-0.98, 1.24, 0.50), Vector3(0.98, 1.24, 0.50), Vector3(0.98, 1.44, -0.88), Vector3(-0.98, 1.44, -0.88), Vector3(0, 1, 0.14), _dim(RUBBER, 1.6), Vector2.ZERO, Vector2(1.9, 0), Vector2(1.9, 1.4), Vector2(0, 1.4))
	front(-0.98, 0.98, 1.18, 1.24, 0.50, _dim(RUBBER, 1.6))
	fan([Vector3(-0.95, 1.2, 0.45), Vector3(-0.95, 1.24, 0.45), Vector3(-0.95, 1.43, -0.85), Vector3(-0.95, 1.2, -0.85)], Vector3.LEFT, c, [Vector2.ZERO, Vector2(0, 0.1), Vector2(1.3, 0.2), Vector2(1.3, 0)])
	fan([Vector3(0.95, 1.2, 0.45), Vector3(0.95, 1.24, 0.45), Vector3(0.95, 1.43, -0.85), Vector3(0.95, 1.2, -0.85)], Vector3.RIGHT, c, [Vector2.ZERO, Vector2(0, 0.1), Vector2(1.3, 0.2), Vector2(1.3, 0)])
	bump(-0.95, 0.95, 0.0, 1.35, -0.85, 0.48)
	hold("dumpster", 400, -0.95, 0.95, 0.2, 1.4, -0.85, 0.48, "garbage_plastic")


## The board where one registers: a map, the rules, envelopes and an iron tube for the money.
func _c_board() -> void:
	for x: float in [-0.95, 0.95]:
		box(x - 0.07, x + 0.07, 0.0, 2.05, -0.07, 0.07, OLD, SIDES, true)
		bump(x - 0.07, x + 0.07, 0.0, 2.05, -0.07, 0.07)
	box(-0.88, 0.88, 0.85, 1.90, -0.03, 0.03, BROWN)
	bump(-0.88, 0.88, 0.85, 1.90, -0.03, 0.03)
	gable(-1.05, 1.05, -0.30, 0.30, 2.05, 0.22, 0.10, Color(0.22, 0.30, 0.24, K.RIBBED / 255.0), OLD)
	detail(true)
	print_front(-0.80, -0.18, 1.00, 1.80, 0.034, print_of(K.MAP))
	print_front(-0.12, 0.28, 1.32, 1.80, 0.034, print_of(K.NOTICE))
	print_front(0.34, 0.80, 1.36, 1.80, 0.034, print_of(K.PINBOARD))
	print_front(-0.12, 0.20, 0.94, 1.26, 0.034, print_of(K.CALENDAR))
	box(0.34, 0.62, 0.96, 1.18, 0.03, 0.12, PINE)
	box(0.36, 0.60, 1.10, 1.24, 0.05, 0.09, Color(0.82, 0.80, 0.72, K.PAPER_EDGES / 255.0))
	detail(false)
	box(1.20, 1.34, 0.0, 1.10, -0.07, 0.07, RUST, ALL & ~BOTTOM)
	bump(1.20, 1.34, 0.0, 1.10, -0.07, 0.07)
	hold("box of registration envelopes", 3, 0.34, 0.62, 0.96, 1.24, 0.03, 0.12, "mail_sorter")


## The big sign at the entrance. Campgrounds writes the name on it.
func _c_sign() -> void:
	for x: float in [-1.55, 1.55]:
		box(x - 0.14, x + 0.14, -0.3, 1.95, -0.14, 0.14, OLD, ALL & ~BOTTOM, true)
		bump(x - 0.14, x + 0.14, 0.0, 1.95, -0.14, 0.14)
	box(-1.41, 1.41, 0.58, 1.78, -0.05, 0.05, BROWN_PAINT)
	for y: float in [0.52, 1.78]:
		box(-1.41, 1.41, y, y + 0.06, -0.075, 0.075, OLD)
	bump(-1.41, 1.41, 0.5, 1.84, -0.06, 0.06)
	for q in 9:
		soft(-1.6 + q * 0.4 - 0.2, -1.6 + q * 0.4 + 0.18, -0.1, 0.16 + 0.05 * (q % 3), -0.42 + 0.05 * (q % 2), 0.40, 0.09, _dim(CEMENT, 0.7 + 0.1 * (q % 4)))


## Swings, and a tower with a slide.
func _c_play() -> void:
	var red := Color(0.70, 0.15, 0.12, K.PLASTIC / 255.0)
	var blue := Color(0.14, 0.32, 0.58, K.PLASTIC / 255.0)
	var yellow := Color(0.86, 0.64, 0.14, K.PLASTIC / 255.0)
	# The swings.
	for x: float in [-4.6, -1.0]:
		for s: float in [-1.0, 1.0]:
			rod(Vector3(x, 0.0, s * 1.1), Vector3(x, 2.5, 0.0), 0.045, blue, 7)
			bump(x - 0.05, x + 0.05, 0.0, 1.2, s * 0.8 - 0.25, s * 0.8 + 0.25)
	rod(Vector3(-4.6, 2.5, 0), Vector3(-1.0, 2.5, 0), 0.05, blue, 7)
	for x: float in [-3.7, -1.9]:
		box(x - 0.22, x + 0.22, 0.52, 0.55, -0.09, 0.09, RUBBER)
		detail(true)
		for s: float in [-0.2, 0.2]:
			rod(Vector3(x + s, 0.54, 0), Vector3(x + s * 0.9, 2.5, 0), 0.010, GALVANIZED, 4)
		detail(false)
	# The tower.
	for x: float in [1.2, 2.6]:
		for z: float in [-0.7, 0.7]:
			box(x - 0.05, x + 0.05, 0.0, 2.5, z - 0.05, z + 0.05, PINE, ALL & ~BOTTOM, true)
			bump(x - 0.05, x + 0.05, 0.0, 2.5, z - 0.05, z + 0.05)
	box(1.2, 2.6, 1.22, 1.30, -0.7, 0.7, PINE)
	bump(1.2, 2.6, 1.22, 1.30, -0.7, 0.7)
	for z: float in [-0.7, 0.7]:
		box(1.25, 2.55, 1.45, 2.05, z - 0.02, z + 0.02, red)
		bump(1.25, 2.55, 1.30, 2.05, z - 0.03, z + 0.03)
	gable(1.2, 2.6, -0.7, 0.7, 2.5, 0.5, 0.15, blue, _dim(blue, 0.8))
	# The slide, and a ramp with cleats up to it.
	quad(Vector3(2.6, 1.32, -0.28), Vector3(2.6, 1.32, 0.28), Vector3(4.7, 0.20, 0.28), Vector3(4.7, 0.20, -0.28), Vector3(1.1, 2.1, 0), yellow, Vector2.ZERO, Vector2(0.56, 0), Vector2(0.56, 2.4), Vector2(0, 2.4))
	quad(Vector3(2.6, 1.27, -0.28), Vector3(2.6, 1.27, 0.28), Vector3(4.7, 0.15, 0.28), Vector3(4.7, 0.15, -0.28), Vector3(-1.1, -2.1, 0), yellow, Vector2.ZERO, Vector2(0.56, 0), Vector2(0.56, 2.4), Vector2(0, 2.4))
	for s: float in [-1.0, 1.0]:
		beam(Vector3(2.6, 1.40, s * 0.30), Vector3(4.7, 0.28, s * 0.30), 0.04, 0.20, yellow)
	var ramp := func(a: Vector3, b: Vector3, w: float):
		var o := Vector3(0, 0, w)
		solid.append_array([at * (a - o), at * (a + o), at * (b + o), at * (a - o), at * (b + o), at * (b - o)])
	ramp.call(Vector3(2.55, 1.32, 0), Vector3(4.8, 0.10, 0), 0.30)
	quad(Vector3(1.2, 1.31, -0.5), Vector3(1.2, 1.31, 0.5), Vector3(-0.35, 0.0, 0.5), Vector3(-0.35, 0.0, -0.5), Vector3(-1.3, 1.55, 0), PINE, Vector2.ZERO, Vector2(1, 0), Vector2(1, 2), Vector2(0, 2))
	quad(Vector3(1.2, 1.25, -0.5), Vector3(1.2, 1.25, 0.5), Vector3(-0.30, 0.0, 0.5), Vector3(-0.30, 0.0, -0.5), Vector3(1.3, -1.55, 0), _dim(PINE, 0.7), Vector2.ZERO, Vector2(1, 0), Vector2(1, 2), Vector2(0, 2))
	ramp.call(Vector3(1.25, 1.32, 0), Vector3(-0.45, -0.05, 0), 0.5)
	detail(true)
	for q in 5:
		var f := (q + 0.6) / 5.5
		box(lerpf(-0.35, 1.2, f) - 0.02, lerpf(-0.35, 1.2, f) + 0.02, 1.31 * f, 1.31 * f + 0.05, -0.45, 0.45, red)
	detail(false)


## A post for the picket line of horses.
func _c_picket() -> void:
	rod(Vector3(0, -0.2, 0), Vector3(0, 2.2, 0), 0.10, OLD, 7)
	turned(0, 0, [Vector2(0.10, 2.2), Vector2(0.0, 2.24)], 7, _dim(CUT, 0.8))
	detail(true)
	turned(0, 0, [Vector2(0.115, 1.90), Vector2(0.115, 1.95)], 7, IRON)
	detail(false)
	bump(-0.09, 0.09, 0.0, 2.2, -0.09, 0.09)


func _c_hitch() -> void:
	for x: float in [-1.6, 0.0, 1.6]:
		box(x - 0.07, x + 0.07, -0.2, 1.15, -0.07, 0.07, OLD, ALL & ~BOTTOM, true)
	rod(Vector3(-1.75, 1.08, 0), Vector3(1.75, 1.08, 0), 0.065, OLD, 7)
	bump(-1.7, 1.7, 0.95, 1.15, -0.07, 0.07)
	for x: float in [-1.6, 0.0, 1.6]:
		bump(x - 0.07, x + 0.07, 0.0, 1.15, -0.07, 0.07)


## Where the manure of the horses goes: three walls of concrete.
func _c_manure() -> void:
	for w: Array in [[-1.8, 1.8, -1.6, -1.4], [-1.8, -1.6, -1.4, 1.5], [1.6, 1.8, -1.4, 1.5]]:
		box(w[0], w[1], -0.3, 1.05, w[2], w[3], CEMENT, ALL & ~BOTTOM)
		bump(w[0], w[1], 0.0, 1.05, w[2], w[3])
	turned(0, -0.25, [Vector2(1.5, 0.0), Vector2(1.15, 0.45), Vector2(0.5, 0.80), Vector2(0.0, 0.86)], 9, Color(0.30, 0.23, 0.15, K.PEBBLED / 255.0), 1.0, 0.8)
	bump(-1.0, 1.0, 0.0, 0.5, -1.2, 0.6)


# ------------------------------------------------------------------ tents

## Guy lines from a place on a tent to pegs in the ground.
func _guy(a: Vector3, b: Vector3) -> void:
	detail(true)
	rod(a, b, 0.005, Color(0.80, 0.78, 0.68, K.CLOTH / 255.0), 3)
	rod(b + Vector3(0, -0.02, 0), b + Vector3(0, 0.07, 0), 0.010, GALVANIZED, 4)
	detail(false)


## A dome over crossed poles. half: of its floor; the front has the way in, under a little roof.
func _dome(half: Vector2, high: float) -> void:
	var line := [Vector2(1.0, 0.0), Vector2(0.95, 0.30), Vector2(0.78, 0.62), Vector2(0.48, 0.88), Vector2(0.20, 0.98), Vector2(0.0, 1.0)]
	var skin := line.map(func(p): return Vector2(p.x, p.y * high))
	turned(0, 0, skin, 12, CANVAS, half.x, half.y, 5.0)
	turned(0, 0, [Vector2(1.012, 0.0), Vector2(1.012, 0.10)], 12, Color(0.30, 0.30, 0.31, K.CLOTH / 255.0), half.x, half.y, 5.0)
	# The porch of the fly, with a zipper.
	var w := half.x * 0.62
	var top := Vector3(0, high * 0.90, half.y * 0.42)
	var tip := Vector3(0, high * 0.62, half.y + 0.38)
	for s: float in [-1.0, 1.0]:
		var low := Vector3(s * w, 0.02, half.y + 0.48)
		var back := Vector3(s * w * 1.30, 0.04, half.y * 0.90)
		for part: Array in [[top, tip, low], [top, low, back]]:
			var n: Vector3 = ((part[1] - part[0]) as Vector3).cross(part[2] - part[0]).normalized()
			fan(part, n if n.x * s > 0.0 else -n, _dim(CANVAS, 1.12), [Vector2.ZERO, Vector2(0.6, 0.2), Vector2(0.6, 1.0)])
	fan([tip, Vector3(-w, 0.02, half.y + 0.48), Vector3(w, 0.02, half.y + 0.48)], Vector3(0, 0.1, 1), _dim(CANVAS, 0.70), [Vector2(0.5, 0.6), Vector2.ZERO, Vector2(1, 0)])
	detail(true)
	rod(tip + Vector3(0, 0, 0.01), Vector3(0, 0.02, half.y + 0.49), 0.010, IRON, 4)
	for d: float in [-1.0, 1.0]:
		var points := []
		for q in range(-skin.size() + 1, skin.size()):
			var p: Vector2 = skin[skin.size() - 1 - absi(q)]
			var e := signf(q) * p.x * 0.875
			points.append(Vector3(e * half.x, p.y + 0.008, e * d * half.y))
		bar(points, 0.012, _dim(RUBBER, 1.5), 4)
	detail(false)
	for s: float in [-1.0, 1.0]:
		_guy(Vector3(s * half.x * 0.93, high * 0.42, 0), Vector3(s * (half.x + 0.55), 0, 0.1))
	bump(-half.x * 0.86, half.x * 0.86, 0.0, high * 0.62, -half.y * 0.86, half.y * 0.86)
	bump(-half.x * 0.5, half.x * 0.5, 0.0, high * 0.95, -half.y * 0.5, half.y * 0.5)


func _c_dome_small() -> void:
	_dome(Vector2(1.10, 0.85), 1.12)
	hold("two-person tent", 60, -1.0, 1.0, 0.0, 1.05, -0.8, 1.2, "cl_camping")


func _c_dome_big() -> void:
	_dome(Vector2(1.45, 1.30), 1.52)
	hold("four-person tent", 120, -1.4, 1.4, 0.0, 1.4, -1.25, 1.6, "cl_camping")


## Half a tube over three hoops, open towards z.
func _c_tunnel() -> void:
	var n := 8
	var rings := [[1.45, 1.05, 1.15], [0.0, 1.18, 1.32], [-1.55, 0.85, 0.80]]           # z, half its width, height
	var on := func(r: Array, q: int) -> Vector3:
		var a := PI * q / n
		return Vector3(cos(a) * float(r[1]), sin(a) * float(r[2]), r[0])
	for k in 2:
		for q in n:
			var p := [on.call(rings[k], q), on.call(rings[k], q + 1), on.call(rings[k + 1], q + 1), on.call(rings[k + 1], q)]
			var a := PI * (q + 0.5) / n
			quad(p[0], p[1], p[2], p[3], Vector3(cos(a), sin(a), 0), CANVAS if k == 0 or q % 2 == 0 else _dim(CANVAS, 0.92), Vector2(0, q * 0.4), Vector2(0, q * 0.4 + 0.4), Vector2(1.5, q * 0.4 + 0.4), Vector2(1.5, q * 0.4))
	for e: Array in [[rings[0], Vector3.BACK, _dim(CANVAS, 0.75)], [rings[2], Vector3.FORWARD, _dim(CANVAS, 0.85)]]:
		var points := []
		for q in n + 1:
			points.append(on.call(e[0], q))
		fan(points, e[1], e[2], points.map(func(p): return Vector2(p.x, p.y)))
	detail(true)
	for r: Array in rings:
		var points := []
		for q in n + 1:
			points.append(on.call(r, q) * Vector3(1.01, 1.01, 1.0))
		bar(points, 0.012, _dim(RUBBER, 1.5), 4)
	fan([Vector3(-0.42, 0.04, 1.46), Vector3(0.42, 0.04, 1.46), Vector3(0.42, 0.55, 1.46), Vector3(0.2, 0.88, 1.46), Vector3(-0.2, 0.88, 1.46), Vector3(-0.42, 0.55, 1.46)], Vector3.BACK, NET,
		[Vector2(0, 0), Vector2(0.84, 0), Vector2(0.84, 0.5), Vector2(0.6, 0.85), Vector2(0.2, 0.85), Vector2(0, 0.5)])
	detail(false)
	_guy(Vector3(0, 0.80, -1.55), Vector3(0, 0, -2.3))
	for s: float in [-1.0, 1.0]:
		_guy(Vector3(s * 0.8, 0.8, 1.45), Vector3(s * 1.3, 0, 2.0))
	bump(-0.95, 0.95, 0.0, 0.85, -1.4, 1.4)
	hold("tunnel tent", 90, -1.0, 1.0, 0.0, 1.2, -1.5, 1.5, "cl_camping")


## A tent one can stand in. x0..x1, z0..z1: its floor; the way in is on the front.
func _cabin_tent(half: Vector2, walls: float, rise: float, door_x: float, cloth: Color) -> void:
	var dw := 0.94
	var door := {"x0": door_x - dw * 0.5, "x1": door_x + dw * 0.5, "y0": 0.02, "y1": 1.96, "door": "flap"}
	var front_holes := [door]
	var wx := -signf(door_x) * half.x * 0.45 if absf(door_x) > 0.1 else half.x * 0.62
	if half.x > 1.4:
		front_holes.append({"x0": wx - 0.36, "x1": wx + 0.36, "y0": 1.05, "y1": 1.65})
	var within := _dim(cloth, 0.92)
	var t := 0.02
	inside(Transform3D(Basis.IDENTITY, Vector3(0, 0, half.y)), func(): wall(gabled(-half.x, half.x, 0.0, walls, rise), front_holes, t, cloth, within, _dim(cloth, 0.6), false, 0.03))
	turn(0, 0, -half.y, 180.0, func(): wall(gabled(-half.x, half.x, 0.0, walls, rise), [{"x0": -0.5, "x1": 0.5, "y0": 1.0, "y1": 1.6}], t, cloth, within, _dim(cloth, 0.6), false, 0.03))
	for s: float in [-1.0, 1.0]:
		turn(s * half.x, 0, 0, s * 90.0, func(): wall(oblong(-half.y, half.y, 0.0, walls), [{"x0": -0.45, "x1": 0.45, "y0": 0.95, "y1": 1.55}], t, _dim(cloth, 0.94), within, _dim(cloth, 0.6), false, 0.03))
	# The roof runs from front to back.
	turn(0, 0, 0, 90.0, func(): gable(-half.y, half.y, -half.x, half.x, walls, rise, 0.18, _dim(cloth, 1.12), within, 0.22, 0.015))
	indoor(func():
		flat(-half.x, half.x, -half.y, half.y, 0.025, Color(0.32, 0.36, 0.34, K.CLOTH / 255.0))
		turn(0, 0, 0, 90.0, func(): ceiling(-half.y, half.y, -half.x, half.x, walls, rise, _dim(within, 1.08))))
	bump(-half.x, half.x, -0.05, 0.025, -half.y, half.y)
	detail(true)
	for x: float in [-half.x, half.x]:
		for z: float in [-half.y, half.y]:
			rod(Vector3(x * 1.012, 0, z * 1.012), Vector3(x * 1.012, walls, z * 1.012), 0.014, GALVANIZED, 5)
	detail(false)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_guy(Vector3(x * half.x, walls * 0.95, z * half.y), Vector3(x * (half.x + 0.8), 0, z * (half.y + 0.5)))


func _sleeper(x: float, z: float, degrees: float, c: Color) -> void:
	turn(x, 0.03, z, degrees, func():
		soft(-0.36, 0.36, 0.0, 0.07, 0.0, 1.95, 0.03, Color(0.24, 0.30, 0.36, K.CLOTH / 255.0))
		soft(-0.33, 0.33, 0.06, 0.17, 0.42, 1.92, 0.05, _skin(c, K.QUILT))
		soft(-0.22, 0.22, 0.07, 0.18, 0.08, 0.38, 0.05, Color(0.80, 0.78, 0.72, K.CLOTH / 255.0)))


## A pack leaning on something behind it.
func _backpack(x: float, z: float, degrees: float, c: Color) -> void:
	turn(x, 0.0, z, degrees, func():
		soft(-0.17, 0.17, 0.0, 0.52, -0.12, 0.12, 0.07, _skin(c, K.CLOTH))
		soft(-0.13, 0.13, 0.05, 0.28, 0.10, 0.20, 0.04, _dim(_skin(c, K.CLOTH), 0.8))
		soft(-0.18, 0.18, 0.50, 0.58, -0.13, 0.13, 0.04, _dim(_skin(c, K.CLOTH), 0.7))
		rod(Vector3(-0.22, 0.64, 0), Vector3(0.22, 0.64, 0), 0.07, Color(0.30, 0.42, 0.30, K.CLOTH / 255.0), 8)
		hold("backpack", 35, -0.2, 0.2, 0.0, 0.66, -0.14, 0.2, "suitcase"))


func _duffel(x: float, z: float, degrees: float, c: Color) -> void:
	turn(x, 0.0, z, degrees, func():
		soft(-0.32, 0.32, 0.0, 0.28, -0.15, 0.15, 0.10, _skin(c, K.CLOTH))
		bar([Vector3(-0.14, 0.26, 0), Vector3(-0.08, 0.36, 0), Vector3(0.08, 0.36, 0), Vector3(0.14, 0.26, 0)], 0.012, IRON, 4)
		hold("duffel bag", 40, -0.32, 0.32, 0.0, 0.34, -0.15, 0.15, "suitcase"))


func _gas_lamp(x: float, y: float, z: float) -> void:
	turn(x, y, z, 0.0, func():
		var c := Color(0.25, 0.36, 0.26, K.ENAMEL / 255.0)
		turned(0, 0, [Vector2(0.075, 0.0), Vector2(0.075, 0.08), Vector2(0.035, 0.10)], 8, c)
		turned(0, 0, [Vector2(0.05, 0.10), Vector2(0.055, 0.16), Vector2(0.05, 0.22)], 8, Color(0.78, 0.76, 0.62, K.PLASTIC / 255.0))
		turned(0, 0, [Vector2(0.08, 0.22), Vector2(0.05, 0.26), Vector2(0.0, 0.28)], 8, c))


func _c_tent_cabin() -> void:
	_cabin_tent(Vector2(1.60, 1.55), 1.98, 0.38, -0.55, CANVAS)
	indoor(func():
		_sleeper(0.95, -1.45, 0.0, FABRICS[1])
		_sleeper(0.10, -1.45, 0.0, FABRICS[0])
		_backpack(-1.30, -1.25, 20.0, FABRICS[3])
		_duffel(-1.32, 0.10, 90.0, FABRICS[2])
		_gas_lamp(-1.20, 0.03, -0.65))


func _c_tent_big() -> void:
	_cabin_tent(Vector2(2.45, 1.65), 1.98, 0.46, 0.0, CANVAS)
	# A sail over the way in.
	quad(Vector3(-1.5, 1.98, 1.66), Vector3(1.5, 1.98, 1.66), Vector3(1.5, 1.92, 3.1), Vector3(-1.5, 1.92, 3.1), Vector3.UP, _dim(CANVAS, 1.1), Vector2.ZERO, Vector2(3, 0), Vector2(3, 1.4), Vector2(0, 1.4))
	quad(Vector3(-1.5, 1.97, 1.66), Vector3(1.5, 1.97, 1.66), Vector3(1.5, 1.91, 3.1), Vector3(-1.5, 1.91, 3.1), Vector3.DOWN, _dim(CANVAS, 0.8), Vector2.ZERO, Vector2(3, 0), Vector2(3, 1.4), Vector2(0, 1.4))
	for x: float in [-1.48, 1.48]:
		rod(Vector3(x, 0, 3.08), Vector3(x, 1.94, 3.08), 0.016, GALVANIZED, 5)
		bump(x - 0.03, x + 0.03, 0.0, 1.9, 3.05, 3.11)
		_guy(Vector3(x, 1.92, 3.08), Vector3(x * 1.4, 0, 3.8))
	indoor(func():
		# An air bed on one side, bags on the other, a curtain between them.
		turn(-1.55, 0.03, -0.60, 0.0, func():
			soft(-0.75, 0.75, 0.0, 0.24, -1.0, 1.0, 0.07, Color(0.25, 0.32, 0.44, K.VELVET / 255.0))
			soft(-0.74, 0.74, 0.20, 0.31, -0.45, 1.0, 0.05, _skin(FABRICS[2], K.QUILT))
			for x: float in [-0.38, 0.38]:
				soft(x - 0.28, x + 0.28, 0.22, 0.36, -0.95, -0.58, 0.06, Color(0.82, 0.80, 0.75, K.CLOTH / 255.0))
			bump(-0.72, 0.72, 0.0, 0.26, -0.98, 0.98))
		_sleeper(2.0, -1.55, 0.0, FABRICS[0])
		_sleeper(1.2, -1.55, 0.0, FABRICS[3])
		panel(oblong(-2.4, -0.5, 0.3, 2.0), [], -1.6, true, Color(0.55, 0.57, 0.55, K.CLOTH / 255.0))
		_duffel(1.9, 1.20, 90.0, FABRICS[4])
		_backpack(0.35, -1.45, 0.0, FABRICS[1])
		_backpack(-2.15, 1.35, 90.0, FABRICS[5])
		_gas_lamp(0.6, 0.03, -0.9))
	piece("tote", 1.35, 0.025, 1.52, 180.0)


## A canvas tent on a frame of poles, with cots and a stove: hunters and riders have those.
func _c_tent_wall() -> void:
	var cloth := Color(0.80, 0.76, 0.66, K.CLOTH / 255.0)
	_cabin_tent(Vector2(1.85, 2.3), 1.98, 0.62, 0.0, cloth)
	for z: float in [-2.45, 2.45]:
		beam(Vector3(-1.05, 0, z), Vector3(0.08, 2.88, z), 0.07, 0.07, PINE)
		beam(Vector3(1.05, 0, z), Vector3(-0.08, 2.88, z), 0.07, 0.07, PINE)
		for s: float in [-1.0, 1.0]:
			bump(s * 0.88 - 0.20, s * 0.88 + 0.20, 0.0, 0.9, z - 0.05, z + 0.05)
	beam(Vector3(0, 2.72, -2.7), Vector3(0, 2.72, 2.7), 0.08, 0.08, PINE)
	indoor(func():
		for s: float in [-1.0, 1.0]:
			turn(s * 1.35, 0.03, -1.2, 0.0, func():
				for z: float in [-0.9, 0.9]:
					bar([Vector3(-0.35, 0.40, z), Vector3(-0.30, 0.0, z), Vector3(0.30, 0.0, z), Vector3(0.35, 0.40, z)], 0.014, GALVANIZED, 5)
				soft(-0.38, 0.38, 0.36, 0.41, -0.98, 0.98, 0.02, Color(0.30, 0.34, 0.24, K.CLOTH / 255.0))
				soft(-0.33, 0.33, 0.40, 0.50, -0.60, 0.95, 0.04, _skin(FABRICS[0] if s > 0.0 else FABRICS[4], K.PLAID))
				soft(-0.22, 0.22, 0.40, 0.50, -0.94, -0.62, 0.04, Color(0.80, 0.78, 0.72, K.CLOTH / 255.0))
				bump(-0.36, 0.36, 0.0, 0.42, -0.95, 0.95))
		_stove_wood(-1.15, 0.03, 1.55, 90.0, 0.55)
		_duffel(1.45, 0.45, 90.0, FABRICS[2])
		_gas_lamp(0.0, 0.03, -2.05))
	rod(Vector3(-1.42, 1.0, 1.55), Vector3(-1.42, 3.1, 1.55), 0.06, IRON, 8)
	indoor(func(): piece("footlocker", 1.55, 0.025, 1.6, -90.0))


## What a storm or somebody in a hurry left of a tent.
func _c_tent_flat() -> void:
	var rim := []
	for q in 9:
		var a := TAU * q / 9.0
		rim.append(Vector3(cos(a) * (1.35 + 0.25 * sin(q * 2.4)), 0.02, sin(a) * (1.05 + 0.25 * cos(q * 3.1))))
	var peaks := [Vector3(-0.4, 0.22, 0.1), Vector3(0.5, 0.34, -0.2)]
	for q in 9:
		var a: Vector3 = rim[q]
		var b: Vector3 = rim[(q + 1) % 9]
		var top: Vector3 = peaks[0] if (a + b).x < 0.0 else peaks[1]
		var n := (b - a).cross(top - a).normalized()
		fan([a, b, top], n if n.y > 0.0 else -n, _dim(CANVAS, 0.82 + 0.12 * (q % 3)), [Vector2.ZERO, Vector2(0.8, 0), Vector2(0.4, 1)])
	for q in [2, 6]:
		fan([rim[q], peaks[0], peaks[1]], Vector3(0, 1, 0.4 if q < 5 else -0.4), CANVAS, [Vector2.ZERO, Vector2(0.8, 0), Vector2(0.4, 1)])
	bar([Vector3(-1.5, 0.05, 0.6), Vector3(-0.4, 0.30, 0.2), Vector3(0.5, 0.42, -0.2), Vector3(1.1, 0.75, -0.7)], 0.013, _dim(RUBBER, 1.5), 4)
	hold("collapsed tent", 60, -1.3, 1.3, 0.0, 0.4, -1.0, 1.0, "cl_camping")


# ------------------------------------------------------------------ gear

func _chair_folding(x: float, z: float, degrees: float, c: Color) -> void:
	turn(x, 0.0, z, degrees, func():
		var cloth := _skin(c, K.CLOTH)
		for s: float in [-1.0, 1.0]:
			rod(Vector3(s * 0.30, 0.0, -0.24), Vector3(s * 0.28, 0.46, 0.24), 0.011, IRON, 4)
			rod(Vector3(s * 0.30, 0.0, 0.26), Vector3(s * 0.30, 0.95, -0.30), 0.011, IRON, 4)
			box(s * 0.30 - 0.045, s * 0.30 + 0.045, 0.62, 0.635, -0.22, 0.24, cloth)
		quad(Vector3(-0.27, 0.46, 0.24), Vector3(0.27, 0.46, 0.24), Vector3(0.27, 0.40, -0.20), Vector3(-0.27, 0.40, -0.20), Vector3(0, 1, -0.1), cloth, Vector2.ZERO, Vector2(0.5, 0), Vector2(0.5, 0.5), Vector2(0, 0.5))
		quad(Vector3(-0.27, 0.45, 0.24), Vector3(0.27, 0.45, 0.24), Vector3(0.27, 0.39, -0.20), Vector3(-0.27, 0.39, -0.20), Vector3(0, -1, 0.1), _dim(cloth, 0.7), Vector2.ZERO, Vector2(0.5, 0), Vector2(0.5, 0.5), Vector2(0, 0.5))
		quad(Vector3(-0.28, 0.42, -0.18), Vector3(0.28, 0.42, -0.18), Vector3(0.28, 0.96, -0.32), Vector3(-0.28, 0.96, -0.32), Vector3(0, 0.25, 1), cloth, Vector2.ZERO, Vector2(0.5, 0), Vector2(0.5, 0.5), Vector2(0, 0.5))
		quad(Vector3(-0.28, 0.42, -0.19), Vector3(0.28, 0.42, -0.19), Vector3(0.28, 0.96, -0.33), Vector3(-0.28, 0.96, -0.33), Vector3(0, -0.25, -1), _dim(cloth, 0.8), Vector2.ZERO, Vector2(0.5, 0), Vector2(0.5, 0.5), Vector2(0, 0.5))
		bump(-0.28, 0.28, 0.0, 0.62, -0.26, 0.24))


## A chair that fell over.
func _chair_fallen(x: float, z: float, degrees: float, c: Color) -> void:
	inside(Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(x, 0.32, z)), func(): _chair_folding(0, 0, 0, c))


## Chairs round a fire that is at (0, 0).
func _circle(list: Array) -> void:
	for e: Array in list:
		var a := deg_to_rad(e[0])
		_chair_folding(sin(a) * float(e[1]), cos(a) * float(e[1]), float(e[0]) + 180.0 + float(e[2]), FABRICS[e[3]] if int(e[3]) >= 0 else CANVAS)


func _c_seats_two() -> void:
	_circle([[150.0, 1.35, 8.0, -1], [205.0, 1.40, -10.0, -1]])           # (their colour comes from their place)
	piece("cooler", 1.25, 0.0, -1.0, 200.0)


func _c_seats_four() -> void:
	_circle([[95.0, 1.45, 6.0, 0], [150.0, 1.40, -8.0, 3], [205.0, 1.40, 12.0, 4], [262.0, 1.50, -6.0, 2]])
	rod(Vector3(0.35, 0.0, -1.75), Vector3(0.35, 0.42, -1.75), 0.17, BARK, 9)
	turned(0.35, -1.75, [Vector2(0.17, 0.42), Vector2(0.0, 0.42)], 9, CUT)
	detail(true)
	rod(Vector3(0.31, 0.42, -1.74), Vector3(0.31, 0.54, -1.74), 0.032, Color(0.60, 0.62, 0.64, K.BRUSHED / 255.0), 8)
	detail(false)


## Left in a hurry.
func _c_seats_mess() -> void:
	_chair_fallen(-1.1, -0.8, 40.0, FABRICS[1])
	_circle([[170.0, 1.45, 30.0, 0]])
	piece("cooler", 1.35, 0.0, -0.4, 250.0)
	detail(true)
	for q in 7:
		var a := q * 2.1
		inside(Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(cos(a) * (0.7 + q * 0.12), 0.035, sin(a) * (0.7 + q * 0.12))), func(): turned(0, 0, [Vector2(0.0, 0.0), Vector2(0.032, 0.0), Vector2(0.032, 0.12), Vector2(0.0, 0.12)], 7, _skin(FABRICS[q % 6], K.BRUSHED)))
	detail(false)


## On a picnic table: a gas stove, a pot, cups, a jug, the lantern.
func _c_meal() -> void:
	inside(Transform3D(Basis.IDENTITY, Vector3(0, 0.76, 0)), func():
		box(-0.62, -0.12, 0.0, 0.10, -0.16, 0.18, Color(0.19, 0.34, 0.25, K.ENAMEL / 255.0))
		quad(Vector3(-0.62, 0.10, -0.16), Vector3(-0.12, 0.10, -0.16), Vector3(-0.12, 0.42, -0.24), Vector3(-0.62, 0.42, -0.24), Vector3(0, 0.2, 1), Color(0.19, 0.34, 0.25, K.ENAMEL / 255.0), Vector2.ZERO, Vector2(0.5, 0), Vector2(0.5, 0.3), Vector2(0, 0.3))
		quad(Vector3(-0.62, 0.10, -0.165), Vector3(-0.12, 0.10, -0.165), Vector3(-0.12, 0.42, -0.245), Vector3(-0.62, 0.42, -0.245), Vector3(0, -0.2, -1), Color(0.16, 0.30, 0.22, K.ENAMEL / 255.0), Vector2.ZERO, Vector2(0.5, 0), Vector2(0.5, 0.3), Vector2(0, 0.3))
		detail(true)
		turned(-0.50, 0.02, [Vector2(0.10, 0.11), Vector2(0.11, 0.24), Vector2(0.0, 0.24)], 10, Color(0.24, 0.32, 0.46, K.ENAMEL / 255.0))
		turned(-0.24, 0.02, [Vector2(0.09, 0.105), Vector2(0.0, 0.11)], 9, IRON)
		_gas_lamp(0.68, 0.0, -0.10)
		for q in 3:
			turned(0.12 + q * 0.17, 0.18 - 0.09 * (q % 2), [Vector2(0.032, 0.0), Vector2(0.042, 0.11), Vector2(0.034, 0.11), Vector2(0.028, 0.02), Vector2(0.0, 0.02)], 8, _skin(FABRICS[q], K.ENAMEL))
		turned(0.30, -0.18, [Vector2(0.12, 0.0), Vector2(0.13, 0.02), Vector2(0.0, 0.015)], 10, Color(0.80, 0.80, 0.76, K.PLASTIC / 255.0))
		soft(0.42, 0.58, 0.0, 0.26, -0.26, -0.10, 0.03, Color(0.52, 0.66, 0.74, K.PLASTIC / 255.0))
		detail(false)
		hold("camp stove and dishes", 25, -0.65, 0.65, 0.0, 0.4, -0.28, 0.28, "cl_camping"))


func _c_groceries() -> void:
	inside(Transform3D(Basis.IDENTITY, Vector3(0, 0.76, 0)), func():
		detail(false)
		soft(-0.55, -0.25, 0.0, 0.36, -0.13, 0.13, 0.03, Color(0.62, 0.48, 0.32, K.CARTON / 255.0))
		box(0.05, 0.48, 0.0, 0.22, -0.16, 0.16, Color(0.64, 0.50, 0.34, K.CARDBOARD / 255.0), ALL & ~TOP)
		detail(true)
		for q in 5:
			turned(-0.10 + 0.13 * (q % 2), -0.24 + q * 0.10, [Vector2(0.033, 0.0), Vector2(0.033, 0.12), Vector2(0.0, 0.12)], 7, _skin(FABRICS[q], K.BRUSHED))
		box(0.08, 0.45, 0.16, 0.17, -0.14, 0.14, Color(0.5, 0.5, 0.5, K.G_CANS / 255.0), TOP)
		detail(false)
		hold("box of groceries", 30, 0.05, 0.48, 0.0, 0.24, -0.16, 0.16, "box_small")
		hold("grocery bag", 15, -0.55, -0.25, 0.0, 0.38, -0.13, 0.13, "box_small"))


## A roof of cloth on four legs, with a folding table under it.
func _c_canopy() -> void:
	for x: float in [-1.45, 1.45]:
		for z: float in [-1.45, 1.45]:
			box(x - 0.018, x + 0.018, 0.0, 2.15, z - 0.018, z + 0.018, GALVANIZED, SIDES, true)
			bump(x - 0.03, x + 0.03, 0.0, 2.1, z - 0.03, z + 0.03)
	hip(-1.45, 1.45, -1.45, 1.45, 2.15, 0.72, 0.05, CANVAS, _dim(CANVAS, 0.75))
	piece("bk_table", 0.0, 0.0, -1.2, 0.0)
	piece("tote", -1.05, 0.0, -1.2, 0.0)
	piece("cooler", 1.15, 0.0, -1.1, -20.0)


## Totes, water and a grill.
func _c_supplies() -> void:
	piece("cl_camping", -0.75, 0.0, -0.3, 8.0)
	piece("tote_small", -0.72, 0.42, -0.26, -4.0)
	piece("crate_milk", 0.0, 0.0, -0.25, -12.0)
	var blue := Color(0.30, 0.44, 0.60, K.PLASTIC / 255.0)
	soft(0.42, 0.70, 0.0, 0.42, -0.30, 0.0, 0.05, blue)
	# A kettle grill.
	for q in 3:
		var a := TAU * q / 3.0
		rod(Vector3(1.15 + cos(a) * 0.26, 0.0, sin(a) * 0.26), Vector3(1.15 + cos(a) * 0.12, 0.45, sin(a) * 0.12), 0.013, GALVANIZED, 5)
	turned(1.15, 0, [Vector2(0.0, 0.36), Vector2(0.16, 0.40), Vector2(0.25, 0.52), Vector2(0.27, 0.62), Vector2(0.25, 0.72), Vector2(0.15, 0.82), Vector2(0.0, 0.85)], 12, IRON)
	detail(true)
	bar([Vector3(1.09, 0.84, 0), Vector3(1.09, 0.90, 0), Vector3(1.21, 0.90, 0), Vector3(1.21, 0.84, 0)], 0.012, OLD, 5)
	detail(false)
	bump(0.92, 1.38, 0.0, 0.8, -0.22, 0.22)


func _wheel(x: float, r: float) -> void:
	var points := []
	for q in 11:
		points.append(Vector3(x + cos(TAU * q / 10.0) * r, r + sin(TAU * q / 10.0) * r, 0))
	bar(points, 0.018, RUBBER, 5)
	detail(true)
	for q in 5:
		var a := PI * q / 5.0
		rod(Vector3(x - cos(a) * r, r - sin(a) * r, 0), Vector3(x + cos(a) * r, r + sin(a) * r, 0), 0.003, GALVANIZED, 3)
	detail(false)


func _bike(c: Color, r: float) -> void:
	var k := r / 0.33
	_wheel(-0.52 * k, r)
	_wheel(0.52 * k, r)
	var paint := _skin(c, K.ENAMEL)
	var low := Vector3(-0.08, 0.28, 0) * k
	var seat := Vector3(-0.22, 0.72, 0) * k
	var head := Vector3(0.34, 0.74, 0) * k
	for e: Array in [[low, seat], [low, head], [seat, head], [seat, Vector3(-0.52 * k, r, 0)], [low, Vector3(-0.52 * k, r, 0)], [head, Vector3(0.52 * k, r, 0)]]:
		rod(e[0], e[1], 0.017, paint, 5)
	bar([head, head + Vector3(-0.03, 0.14, 0), head + Vector3(0.0, 0.16, -0.28)], 0.012, IRON, 5)
	rod(head + Vector3(-0.03, 0.14, 0), head + Vector3(0.0, 0.16, 0.28), 0.012, IRON, 5)
	soft(seat.x - 0.13, seat.x + 0.11, seat.y + 0.08, seat.y + 0.13, -0.07, 0.07, 0.02, IRON)
	rod(seat, seat + Vector3(-0.01, 0.10, 0), 0.012, GALVANIZED, 5)


## Two bicycles leaning on each other.
func _c_bikes() -> void:
	inside(Transform3D(Basis(Vector3.RIGHT, 0.18), Vector3(0, 0, 0.16)), func(): _bike(FABRICS[0], 0.33))
	inside(Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(0.15, 0, -0.18)), func(): _bike(FABRICS[1], 0.26))
	bump(-0.8, 0.8, 0.0, 0.8, -0.15, 0.15)


## A wood stove with the pipe going up (`legs`: its middle that high over the ground).
func _stove_wood(x: float, y: float, z: float, degrees: float, size := 0.75) -> void:
	turn(x, y, z, degrees, func():
		inside(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size / 0.75), Vector3.ZERO), func():
			for a: float in [-0.24, 0.24]:
				for b: float in [-0.26, 0.26]:
					box(a - 0.02, a + 0.02, 0.0, 0.18, b - 0.02, b + 0.02, IRON, SIDES)
			box(-0.30, 0.30, 0.18, 0.72, -0.33, 0.33, IRON)
			box(-0.34, 0.34, 0.72, 0.76, -0.37, 0.37, _dim(IRON, 1.3))
			box(-0.20, 0.20, 0.30, 0.62, 0.33, 0.36, _dim(IRON, 1.4))
			soft(0.12, 0.17, 0.44, 0.48, 0.36, 0.42, 0.01, GALVANIZED)
			rod(Vector3(0, 0.76, -0.18), Vector3(0, 2.0, -0.18), 0.075, IRON, 9)
			bump(-0.34, 0.34, 0.0, 0.76, -0.37, 0.37)))


func _toilet_seat(x: float, z: float, degrees: float, y := 0.0) -> void:
	turn(x, y, z, degrees, func():
		turned(0, 0.32, [Vector2(0.20, 0.0), Vector2(0.23, 0.40), Vector2(0.24, 0.42), Vector2(0.15, 0.42)], 12, Color(0.80, 0.80, 0.76, K.PLASTIC / 255.0))
		turned(0, 0.32, [Vector2(0.15, 0.42), Vector2(0.15, 0.25), Vector2(0.0, 0.25)], 12, DARK)
		quad(Vector3(-0.20, 0.45, 0.10), Vector3(0.20, 0.45, 0.10), Vector3(0.18, 0.86, 0.03), Vector3(-0.18, 0.86, 0.03), Vector3(0, 0.1, 1), Color(0.16, 0.16, 0.16, K.PLASTIC / 255.0), Vector2.ZERO, Vector2(0.4, 0), Vector2(0.4, 0.4), Vector2(0, 0.4))
		bump(-0.22, 0.22, 0.0, 0.43, 0.08, 0.55))
