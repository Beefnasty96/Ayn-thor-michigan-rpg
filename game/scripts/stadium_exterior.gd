class_name StadiumExterior
extends RefCounted
## The stadiums that stand on a tile (see stadium.gd), but for what is under a roof: seats (StadiumStands), what they play on
## with its goals, fences and nets, scoreboards, floodlights, press boxes; and of the arenas the roof and the entrances.
## Drawn in the tile's coordinates. Safe on worker threads.

const S = preload("res://scripts/surfaces.gd")
const M = preload("res://scripts/stadium_mesh.gd")
const PLAIN := 1.0 / 255.0
const KINDS := {"football": 0, "soccer": 1, "lacrosse": 2, "fieldhockey": 3, "baseball": 4, "softball": 4, "hockey": 5, "basketball": 6, "volleyball": 7}
const TURF := Color(0.27, 0.42, 0.17)
const OWN_TURF := {"rynearson": Color(0.40, 0.41, 0.42)}      ## the gray field in Ypsilanti
const YELLOW := Color(0.93, 0.76, 0.12, PLAIN)
const WHITE := Color(0.93, 0.93, 0.91, PLAIN)
const STEEL := Color(0.50, 0.52, 0.54, PLAIN)
const BLACK := Color(0.10, 0.10, 0.11, PLAIN)
const GREEN := Color(0.10, 0.24, 0.15, PLAIN)
const PANE := Color(0.20, 0.28, 0.33, PLAIN)
const COPING := Color(0.74, 0.73, 0.70, S.METAL_PANEL / 255.0)
const SEAT_VIEW := 85.0
const FINE_VIEW := 120.0
enum {NAME, WORD, LOGO, FACE}                                  ## the team's prints, see tools/make_stadium_signs.py

var rest := StadiumMesh.new()
var fine := StadiumMesh.new()
var signs := MallBuilder.Quads.new()
var nets := StadiumMesh.new()
var panes := MallBuilder.Quads.new()
var parts := []
var fields := []                       ## [mesh, for field.gdshader]
var solid := PackedVector3Array()
var near := true
var v: Dictionary
var _t: Dictionary
var _k: Vector2i
var _o: Vector2
var _occ: Dictionary
var _pads := []                        ## [ring, box, z]
var _cuts := []
var _stands := []                      ## [outline, box, number]
var _now := -1                         ## the stand being built
var _team: Color
var _other: Color
var indoor := false                    ## for StadiumBuilder: what is under a roof
var way := PackedVector2Array()        ## in there: the edge of the floor at street level
var keep := []                         ## and outlines where no column may stand


static func build(t: Dictionary, occ: Dictionary, near_: bool) -> Dictionary:
	var k := Vector2i(t.i, t.j)
	if t.get("open_water", false):
		return {}
	var here := Stadium.near(k).filter(func(v_): return Stadium.tile_of(v_) == k)
	if here.is_empty():
		return {}
	var e := StadiumExterior.new()
	e.near = near_
	for v_: Dictionary in here:
		e.start(t, v_, occ)
		e.place()
	var out := e.made()
	if near_ and not e.solid.is_empty():
		out["tris"] = [e.rest.v, e.rest.idx]
		out["walls"] = e.solid
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(e.solid)
		out["shape"] = shape
	return out


## Put what build() (or StadiumBuilder) made into the scene.
static func show_parts(node: Node3D, made: Dictionary, indoor: bool) -> void:
	if made.is_empty():
		return
	var walls := WorldAssets.stadium_material(indoor)
	var put := func(mesh: Mesh, mat: Material, name_: String, shadow: bool, from := 0.0, to := 0.0) -> void:
		if mesh == null:
			return
		var mi := MeshInstance3D.new()
		mi.name = name_
		mi.mesh = mesh
		mi.material_override = mat
		mi.visibility_range_begin = from
		mi.visibility_range_end = to
		if not shadow:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mi)
	put.call(made.get("rest"), walls, "Stadium", not indoor)
	put.call(made.get("fine"), walls, "StadiumFine", false, 0.0, FINE_VIEW)
	put.call(made.get("signs"), WorldAssets.stadium_sign_material(), "StadiumSigns", false)
	put.call(made.get("nets"), WorldAssets.net_material(), "StadiumNets", false, 0.0, 260.0)
	put.call(made.get("panes"), WorldAssets.mall_pane_material(), "StadiumGlass", false)
	for f: Array in made.get("fields", []):
		put.call(f[0], WorldAssets.pitch_material(f[1], indoor), "Field", false)
	for p: Array in made.get("parts", []):
		# Rows of seats up close, a slope from afar: both measured to the middle of the piece.
		if p[0] == null:
			put.call(p[1], walls, "SeatsFar", false)
			continue
		put.call(p[0], walls, "Seats", not indoor, 0.0, SEAT_VIEW)
		put.call(p[1], walls, "SeatsFar", false, SEAT_VIEW, 0.0)


## For show_parts().
func made() -> Dictionary:
	var out := {"rest": rest.mesh(), "fine": fine.mesh() if near else null, "signs": signs.mesh(), "nets": nets.mesh() if near else null, "panes": panes.mesh(), "fields": fields, "parts": []}
	for p: Array in parts:
		out.parts.append([p[0].mesh(), p[1].mesh()])
	return out


func start(t: Dictionary, v_: Dictionary, occ: Dictionary) -> void:
	_t = t
	_k = Vector2i(t.i, t.j)
	_occ = occ
	v = v_
	_o = Stadium.shift(v, _k)
	_team = Stadium.color(v, 0)
	_other = Stadium.color(v, 1)
	_pads = []
	_cuts = []
	_stands = []
	for p: Dictionary in v.pads:
		var ring := Stadium.local(v, _k, p.o)
		_pads.append([ring, Stadium.box_of(ring), float(p.z)])
	for c: Array in v.cut:
		var ring := Stadium.local(v, _k, c)
		_cuts.append([ring, Stadium.box_of(ring)])
	for n in v.stands.size():
		var ring := Stadium.outline(v.stands[n], _o)
		_stands.append([ring, Stadium.box_of(ring), n])
	for f: Dictionary in v.flights:
		# Free-standing stairs, with room to walk up to them and off them.
		var a := at(f.a)
		var b := at(f.b)
		var e := (b - a).normalized()
		var w := e.orthogonal() * (float(f.w) * 0.5 + 0.1)
		keep.append(PackedVector2Array([a - e * 1.2 - w, a - e * 1.2 + w, b + e * 2.4 + w, b + e * 2.4 - w]))


func place() -> void:
	if v.has("hall"):
		_hall()
		return
	_seats()
	for f: Dictionary in v.fields:
		_field(f)
	if v.has("track"):
		_race_track()
	for b: Array in v.boards:
		_board(b)
	for l: Array in v.lights:
		_light(l)
	for n in v.boxes.size():
		_press_box(v.boxes[n], StadiumBuilder.box_door(v, n))
	_name_outside()


# ------------------------------------------------------------------ what is where

func at(p: Array) -> Vector2:
	return Vector2(_o.x + float(p[0]), _o.y - float(p[1]))


func ground(p: Vector2) -> float:
	if p.x < 0.0 or p.y < 0.0 or p.x > Stadium.TILE or p.y > Stadium.TILE:
		# On the next tile: as the laser saw it behind the seats.
		if _now >= 0 and v.stands[_now].has("ground"):
			return v.stands[_now].ground
		return Stadium.low(v)
	return MapTileBuilder.raw_height_at(_t, p.x, p.y)


## What one stands on there: the field, or the ground.
func base_at(p: Vector2) -> float:
	for q: Array in _pads:
		if (q[1] as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, q[0]):
			return q[2]
	if indoor:
		return Stadium.low(v) if way.size() > 2 and Geometry2D.is_point_in_polygon(p, way) else float(v.hall.street)
	for q: Array in _cuts:
		if (q[1] as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, q[0]):
			return Stadium.low(v)
	return ground(p)


func is_free(p: Vector2, r: float) -> bool:
	for d: Vector2 in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		if InteriorBuilder._inside_other(_occ, p + d, -1):
			return false
		for s: Array in _stands:
			if s[2] != _now and (s[1] as Rect2).has_point(p + d) and Geometry2D.is_point_in_polygon(p + d, s[0]):
				return false
	return true


func column(p: Vector2) -> bool:
	return is_free(p, 0.5) and not keep.any(func(r): return Mall.away(p, r) < 0.5)


## Not where they play?
func open(p: Vector2) -> bool:
	for f: Dictionary in v.fields:
		var q := to_field(f, p)
		if f.k in ["baseball", "softball"]:
			if q.length() < 7.0 or (q.x > absf(q.y) - 3.0 and q.x > 0.0):
				return false
		elif absf(q.x) < float(f.l) * 0.5 + 1.0 and absf(q.y) < float(f.w) * 0.5 + 2.2:
			return false
	return true


## A field's own coordinates: x along it, y to the right.
func to_field(f: Dictionary, p: Vector2) -> Vector2:
	var q := p - at(f.c)
	var d := Vector2(float(f.d[0]), -float(f.d[1]))
	return Vector2(q.dot(d), q.dot(Vector2(-d.y, d.x)))


func from_field(f: Dictionary, x: float, y: float) -> Vector2:
	var d := Vector2(float(f.d[0]), -float(f.d[1]))
	return at(f.c) + d * x + Vector2(-d.y, d.x) * y


## x to the right as one looks at something that faces `out`, z toward the one who looks.
static func facing(p: Vector2, z: float, out: Vector2) -> Transform3D:
	return Transform3D(Basis(Vector3(out.y, 0, -out.x), Vector3.UP, Vector3(out.x, 0, out.y)), Vector3(p.x, z, p.y))


## One of the team's prints with its middle at x, y, z of `frame`, w meters wide.
func show(what: int, frame: Transform3D, x: float, y: float, z: float, w: float, number := -1) -> void:
	var h := w * (0.25 if what in [NAME, WORD] else 1.0) * 0.5
	var n: int = v.number if number < 0 else number
	var q := Vector2(n % 2, (n / 2) % 2) * 0.5
	var part: Rect2 = [Rect2(0, 0, 1, 0.25), Rect2(0, 0.25, 1, 0.25), Rect2(0, 0.5, 0.5, 0.5), Rect2(0.5, 0.5, 0.5, 0.5)][what]
	var a := q + part.position * 0.5 + Vector2(0.001, 0.001)
	var b := q + part.end * 0.5 - Vector2(0.001, 0.001)
	var c := frame * Vector3(x, y, z)
	var right := frame.basis.x * w * 0.5
	var up := frame.basis.y * h
	signs.add([c - right - up, c + right - up, c + right + up, c - right + up], frame.basis.z, [Vector2(a.x, b.y), b, Vector2(b.x, a.y), a], Vector2(1.0 + n / 4, 0.0))


func _box_solid(frame: Transform3D, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	StadiumMesh.solid_box(solid, frame, x0, x1, y0, y1, z0, z1)


# ------------------------------------------------------------------ seats

static func seats_for(v_: Dictionary, near_: bool, indoor: bool) -> StadiumStands:
	var s := StadiumStands.new()
	s.detail = near_
	s.indoor = indoor
	s.look = Stadium.look(v_)
	var a := Stadium.color(v_, 0)
	var b := Stadium.color(v_, 1)
	s.front_color = a.lerp(Color(0.5, 0.5, 0.5), 0.12)
	# (White or black chairs look like none: then in the other colour.)
	s.chairs = a if a.v > 0.22 and a.v - a.s * 0.4 < 0.80 else (b if b.v > 0.3 and b.s > 0.25 else a.lerp(Color(0.35, 0.40, 0.48), 0.5))
	if v_.key in ["comerica", "fordfield"]:
		s.chairs = {"comerica": Color(0.10, 0.26, 0.20), "fordfield": Color(0.10, 0.30, 0.52)}[v_.key]
	return s


func _seats() -> void:
	var s := seats_for(v, near, indoor)
	s.base_at = base_at
	s.is_free = is_free
	s.open = open
	s.column = column
	var doors := range(v.boxes.size()).map(func(n): return StadiumBuilder.box_door(v, n))
	for n in v.stands.size():
		_now = n
		s.bridged = {}
		for d: Dictionary in doors:
			if d.get("stand", -1) == n:
				s.bridged[d.station] = true
		s.stand(v.stands[n], _o)
	for f: Dictionary in v.flights:
		s.flight(f, _o)
	_now = -1
	parts.append_array(s.parts)
	rest.append(s.rest)
	fine.append(s.fine)
	solid.append_array(s.solid)
	for g: Array in s.doorways:
		_gate(g)


## Over a gate under the seats: what is in there.
func _gate(g: Array) -> void:
	var f := facing(g[0], g[2], g[1])
	rest.at = f
	var w: float = g[3] * 0.5
	rest.box(-w - 0.35, -w, -0.3, 2.75, 0.0, 0.22, Color(_team, PLAIN), M.ALL & ~M.BACK_, M.PLAIN)
	rest.box(w, w + 0.35, -0.3, 2.75, 0.0, 0.22, Color(_team, PLAIN), M.ALL & ~M.BACK_, M.PLAIN)
	rest.box(-w - 0.35, w + 0.35, 2.55, 3.35, 0.0, 0.26, Color(_team, PLAIN), M.ALL & ~M.BACK_, M.PLAIN)
	show(WORD, f, 0.0, 2.95, 0.28, minf(w * 2.0 + 0.5, 3.0))
	# A ramp from the ground.
	var z := ground(g[0] + g[1] * 1.2) - float(g[2])
	var a := Vector3(-w, 0, 0.0)
	var b := Vector3(w, 0, 0.0)
	rest.face(a + Vector3(0, minf(z, 0.0) - 0.02, 1.6), b + Vector3(0, minf(z, 0.0) - 0.02, 1.6), b, a, Vector3.UP, StadiumStands.STONE)
	StadiumMesh.solid_quad(solid, f * a, f * b, f * (b + Vector3(0, minf(z, 0.0) - 0.05, 1.7)), f * (a + Vector3(0, minf(z, 0.0) - 0.05, 1.7)))
	rest.at = Transform3D.IDENTITY


# ------------------------------------------------------------------ what they play on

## What field.gdshader wants to know.
static func field_look(v_: Dictionary, f: Dictionary) -> Dictionary:
	var a := Stadium.color(v_, 0)
	var b := Stadium.color(v_, 1)
	var out := {"kind": KINDS[f.k], "size": Vector2(f.l, f.w), "color_a": Vector3(a.r, a.g, a.b), "color_b": Vector3(b.r, b.g, b.b),
		"cell": Vector2(1 + int(v_.number) / 4, int(v_.number) % 4), "hash_y": 3.08 if v_.key == "fordfield" else 6.67}
	var g: Color = OWN_TURF.get(v_.key, TURF)
	out["turf"] = Vector3(g.r, g.g, g.b)
	if f.has("track"):
		var d := Vector2(f.d[0], f.d[1])
		var q := Vector2(float(f.track[0]) - float(f.c[0]), float(f.track[1]) - float(f.c[1]))
		out["oval"] = Vector4(q.dot(d), q.dot(Vector2(d.y, -d.x)), float(f.track[3]) * 0.5, f.track[4])
	return out


func _patch(m: StadiumMesh, f: Dictionary, ring: PackedVector2Array, z: float, what: float) -> void:
	var i := m.v.size()
	for p in ring:
		m.v.append(Vector3(p.x, z, p.y))
		m.n.append(Vector3.UP)
		m.c.append(Color.WHITE)
		m.uv.append(to_field(f, p))
		m.uv2.append(Vector2(what, 1.0))
	var tri := InteriorBuilder.triangles(ring)
	for q in range(0, tri.size(), 3):
		MapTileBuilder._add_tri(m.idx, m.v, i + tri[q], i + tri[q + 1], i + tri[q + 2], Vector3.UP)


func _field(f: Dictionary) -> void:
	var m := StadiumMesh.new()
	var first: bool = f == v.fields[0]
	for p: Array in _pads:
		if v.fields.size() > 1:
			var mid := (p[1] as Rect2).get_center()
			var best: Dictionary = f
			for o: Dictionary in v.fields:
				if at(o.c).distance_to(mid) < at(best.c).distance_to(mid) - 0.01:
					best = o
			if best != f:
				continue
		_patch(m, f, p[0], p[2], 0.0)
		StadiumMesh.solid_flat(solid, p[0], p[2])
	if m.idx.is_empty() and not first:
		return
	if f.k in ["baseball", "softball"]:
		var pad := Stadium.local(v, _k, f.pad)
		for inner in Geometry2D.offset_polygon(pad, -4.2, Geometry2D.JOIN_MITER):
			if absf(InteriorBuilder._signed_area(inner)) > 500.0:
				for piece in GroundDrape.without(pad, inner):
					_patch(m, f, piece, float(f.z) + 0.02, 1.0)
	fields.append([m.mesh(), field_look(v, f)])
	match String(f.k):
		"football":
			_football(f)
		"soccer":
			for way: float in [-1.0, 1.0]:
				_goal(f, way, 7.32, 2.44, 2.0)
			_benches(f, 14.0)
		"lacrosse":
			for way: float in [-1.0, 1.0]:
				_goal(f, way, 1.83, 1.83, 2.1, float(f.l) * 0.5 - 13.72)
			_benches(f, 10.0)
		"fieldhockey":
			for way: float in [-1.0, 1.0]:
				_goal(f, way, 3.66, 2.14, 1.2)
		"baseball", "softball":
			_ball_park(f)
		"hockey":
			_rink(f)
		"basketball":
			for way_: float in [-1.0, 1.0]:
				_hoop(f, way_)
			_court_side(f)
		"volleyball":
			_volley_net(f)
			_court_side(f)


func _rod(a: Vector3, b: Vector3, r: float, col: Color, sides := 5) -> void:
	rest.rod(a, b, r, col, sides)


func _pole_solid(p: Vector2, z: float, high: float, r := 0.12) -> void:
	StadiumMesh.solid_box(solid, Transform3D(Basis(), Vector3(p.x, z, p.y)), -r, r, 0.0, high, -r, r)


func _football(f: Dictionary) -> void:
	var z: float = f.z
	for way: float in [-1.0, 1.0]:
		var foot := from_field(f, way * (54.86 + 1.9), 0.0)
		var line_ := from_field(f, way * 54.86, 0.0)
		var a := Vector3(foot.x, z, foot.y)
		var b := Vector3(line_.x, z + 3.05, line_.y)
		_rod(a, a + Vector3(0, 2.1, 0), 0.10, YELLOW, 6)
		_rod(a + Vector3(0, 2.1, 0), b, 0.09, YELLOW, 6)
		_pole_solid(foot, z, 2.4, 0.2)
		for s: float in [-1.0, 1.0]:
			var q := from_field(f, way * 54.86, s * 2.82)
			var c := Vector3(q.x, z + 3.05, q.y)
			_rod(b, c, 0.07, YELLOW, 6)
			_rod(c, c + Vector3(0, 7.6, 0), 0.05, YELLOW, 5)
		# Pads round the foot.
		rest.at = Transform3D(Basis(), a)
		rest.box(-0.3, 0.3, 0.0, 1.8, -0.3, 0.3, Color(_team, PLAIN), M.ALL & ~M.BOTTOM, M.PLAIN)
		rest.at = Transform3D.IDENTITY
		for x: float in [54.86, 45.72]:
			for s: float in [-1.0, 1.0]:
				var q := from_field(f, way * x, s * 24.45)
				fine.at = Transform3D(Basis(), Vector3(q.x, z, q.y))
				fine.box(-0.05, 0.05, 0.0, 0.46, -0.05, 0.05, Color(0.95, 0.45, 0.1, PLAIN), M.ALL & ~M.BOTTOM, M.PLAIN)
	fine.at = Transform3D.IDENTITY
	_benches(f, 9.0)


## Benches for both teams beside a field.
func _benches(f: Dictionary, half: float) -> void:
	var y := float(f.w) * 0.5 + 3.4
	var d := Vector2(float(f.d[0]), -float(f.d[1]))
	for side: float in [-1.0, 1.0]:
		var c := from_field(f, 0.0, side * y)
		if f.k == "soccer":
			c = from_field(f, 0.0, y)
		if absf(base_at(c) - float(f.z)) > 0.1:
			continue
		for q: float in ([-0.35, 0.35] if f.k != "soccer" else [side * 0.9]):
			var p := c + d * q * half * 1.4
			var g := facing(p, f.z, (from_field(f, 0.0, 0.0) - c).normalized())
			fine.at = g
			var l := half * (0.40 if f.k != "soccer" else 0.32)
			fine.box(-l, l, 0.40, 0.46, -0.2, 0.2, StadiumStands.BENCH, M.ALL, M.PLAIN)
			fine.box(-l, l, 0.60, 0.90, -0.26, -0.22, Color(_team, PLAIN), M.ALL, M.PLAIN)
			for x: float in [-l + 0.2, 0.0, l - 0.2]:
				fine.box(x - 0.03, x + 0.03, 0.0, 0.9, -0.25, -0.19, STEEL, M.ALL & ~M.BOTTOM, M.PLAIN)
				fine.box(x - 0.03, x + 0.03, 0.0, 0.4, 0.10, 0.16, STEEL, M.ALL & ~M.BOTTOM, M.PLAIN)
			_box_solid(g, -l, l, 0.0, 0.46, -0.26, 0.2)
			if f.k == "soccer":
				# A roof over it.
				fine.box(-l - 0.3, l + 0.3, 2.0, 2.08, -0.9, 0.9, Color(_team, PLAIN), M.ALL, M.PLAIN)
				fine.box(-l - 0.3, l + 0.3, 0.0, 2.0, -0.92, -0.86, Color(0.72, 0.80, 0.84, PLAIN), M.ALL, M.PLAIN)
				_box_solid(g, -l - 0.3, l + 0.3, 0.0, 2.0, -0.95, -0.82)
	fine.at = Transform3D.IDENTITY


func _net(a: Vector3, b: Vector3, c: Vector3, d: Vector3, mesh := 0.12, cord := 0.003, col := WHITE) -> void:
	var i := nets.v.size()
	var w := a.distance_to(b)
	var h := a.distance_to(d)
	nets.quad(a, b, c, d, (b - a).cross(d - a).normalized(), col, Vector2.ZERO, Vector2(w, 0), Vector2(c.distance_to(d), h), Vector2(0, h))
	for q in 4:
		nets.uv2[i + q] = Vector2(mesh, cord)


## A goal at one end of a field: the middle of its line `from_end` meters from there.
func _goal(f: Dictionary, way: float, wide: float, high: float, deep: float, from_end := 0.0) -> void:
	var x := way * (float(f.l) * 0.5 - from_end)
	var z: float = f.z
	var p := []
	for q: Array in [[x, -0.5], [x, 0.5], [x + way * deep, 0.5], [x + way * deep, -0.5]]:
		var g := from_field(f, q[0], q[1] * wide)
		p.append(Vector3(g.x, z, g.y))
	var up := Vector3(0, high, 0)
	var col: Color = {"lacrosse": Color(0.95, 0.45, 0.12, PLAIN), "hockey": Color(0.80, 0.08, 0.08, PLAIN)}.get(f.k, WHITE)
	_rod(p[0], p[0] + up, 0.06, col, 6)
	_rod(p[1], p[1] + up, 0.06, col, 6)
	_rod(p[0] + up, p[1] + up, 0.06, col, 6)
	_rod(p[2], p[3], 0.03, STEEL)
	for s: int in [0, 1]:
		_rod(p[s], p[3 - s], 0.03, STEEL)
		_net(p[s], p[3 - s], p[s] + up, p[s] + up)
	_net(p[3], p[2], p[1] + up, p[0] + up)
	for q in 3:
		StadiumMesh.solid_wall(solid, Vector2(p[q + 1 if q < 2 else 3].x, p[q + 1 if q < 2 else 3].z), Vector2(p[(q + 2) % 4].x, p[(q + 2) % 4].z), z, z + (0.4 if q == 1 else high), z, z + (0.4 if q == 1 else high))


# ------------------------------------------------------------------ ice, courts

## Points round a rink, n to a corner, as [point, the way in].
func _rink_line(f: Dictionary, n := 6) -> Array:
	var a := float(f.l) * 0.5
	var b := float(f.w) * 0.5
	var r := 8.53
	var out := []
	for q: Array in [[1.0, 1.0, 0.0], [-1.0, 1.0, 90.0], [-1.0, -1.0, 180.0], [1.0, -1.0, 270.0]]:
		for k in n + 1:
			var g := deg_to_rad(float(q[2]) + 90.0 * k / n)
			var c := Vector2(q[0] * (a - r), q[1] * (b - r))
			out.append(c + Vector2(cos(g), sin(g)) * r)
	return out


## The boards round the ice with glass on them, the benches behind them and the goals.
func _rink(f: Dictionary) -> void:
	var z: float = f.z
	var line_ := _rink_line(f)
	var half := float(f.l) * 0.5
	var b := float(f.w) * 0.5
	# Straight pieces are split where there are gates: [x0, x1] on the benches' side and across, and at both ends.
	var walls := []
	for q in line_.size():
		var p: Vector2 = line_[q]
		var e: Vector2 = line_[(q + 1) % line_.size()]
		if p.distance_to(e) < 0.02:
			continue
		var cuts := []
		if absf(p.y - e.y) < 0.01 and p.distance_to(e) > 20.0:
			cuts = [[-6.4, -5.4, 1.4], [5.4, 6.4, 1.4]] if p.y > 0.0 else [[-0.5, 0.5, 1.4]]
		elif absf(p.x - e.x) < 0.01 and p.distance_to(e) > 6.0:
			cuts = [[-1.7, 1.7, 3.2]]                  # where the machine comes out
		walls.append([p, e, cuts])
	var board := Color(0.93, 0.93, 0.92, PLAIN)
	var kick := Color(0.94, 0.78, 0.16, PLAIN)
	var ads := 0
	for one: Array in walls:
		var a: Vector2 = one[0]
		var c: Vector2 = one[1]
		var l := a.distance_to(c)
		var e := (c - a) / l
		var axis := 0 if absf(e.x) > absf(e.y) else 1
		var stops := []                                  # [from, to] along the piece, closed
		var at_ := 0.0
		var gates: Array = one[2].map(func(g): 
			var s0: float = (float(g[0]) - a[axis]) / e[axis]
			var s1: float = (float(g[1]) - a[axis]) / e[axis]
			return [minf(s0, s1), maxf(s0, s1)])
		gates.sort()
		for g: Array in gates:
			stops.append([at_, g[0]])
			at_ = g[1]
		stops.append([at_, l])
		var high := 2.4 if axis == 1 or l < 6.0 else 1.5
		for s: Array in stops:
			var parts_ := maxi(1, roundi((float(s[1]) - float(s[0])) / 2.44))
			var p0 := a + e * float(s[0])
			var p1 := a + e * float(s[1])
			var w0 := from_field(f, p0.x, p0.y)
			var w1 := from_field(f, p1.x, p1.y)
			var mid := (w0 + w1) * 0.5
			var into := (from_field(f, 0.0, 0.0) - mid)
			var n := (w1 - w0).normalized().orthogonal()
			n = n if n.dot(into) > 0.0 else -n
			var back := n * -0.09
			var wide := w0.distance_to(w1)
			for side: float in [1.0, -1.0]:
				var off := Vector2.ZERO if side > 0.0 else back
				rest.wall(w0 + off, w1 + off, z, z + 0.2, z, z + 0.2, n * side, kick, M.PLAIN)
				rest.wall(w0 + off, w1 + off, z + 0.2, z + 1.03, z + 0.2, z + 1.03, n * side, board, M.PLAIN)
				rest.wall(w0 + off, w1 + off, z + 1.03, z + 1.07, z + 1.03, z + 1.07, n * side, Color(_team, PLAIN), M.PLAIN)
			rest.quad(Vector3(w0.x, z + 1.07, w0.y), Vector3(w1.x, z + 1.07, w1.y), Vector3(w1.x + back.x, z + 1.07, w1.y + back.y), Vector3(w0.x + back.x, z + 1.07, w0.y + back.y), Vector3.UP, Color(_team, PLAIN), Vector2.ZERO, Vector2(wide, 0), Vector2(wide, 0.1), Vector2(0, 0.1), M.PLAIN)
			for w: Vector2 in [w0, w1]:
				var q := (w1 - w0).normalized() * (-1.0 if w == w0 else 1.0)
				rest.wall(w, w + back, z, z + 1.07, z, z + 1.07, q, board, M.PLAIN)
			# No glass in front of the benches.
			var bench: bool = axis == 0 and p0.y > 0.0 and l > 20.0 and absf((p0.x + p1.x) * 0.5) < 3.0
			if not bench:
				_glass(w0 + back * 0.5, w1 + back * 0.5, z + 1.07, z + 1.07 + high)
				for k in parts_ + 1:
					var q := w0.lerp(w1, float(k) / parts_) + back * 0.5
					fine.rod(Vector3(q.x, z + 1.07, q.y), Vector3(q.x, z + 1.07 + high, q.y), 0.02, STEEL)
			StadiumMesh.solid_wall(solid, w0, w1, z, z + (1.07 if bench else 1.07 + high), z, z + (1.07 if bench else 1.07 + high))
			if wide > 5.0:
				# Everybody advertises: themselves.
				for k in maxi(1, floori(wide / 5.5)):
					var q := w0.lerp(w1, (k + 0.5) / maxi(1, floori(wide / 5.5)))
					show([NAME, WORD][ads % 2], facing(q, z, n), 0.0, 0.62, 0.012, 2.6)
					ads += 1
	for way_: float in [-1.0, 1.0]:
		_goal(f, way_, 1.83, 1.22, 1.0, 3.35)
	# The benches of both teams, and across from them the one of shame.
	for q: Array in [[-9.6, 1.0, 4.4], [9.6, 1.0, 4.4], [-3.4, -1.0, 1.6], [3.4, -1.0, 1.6]]:
		var p := from_field(f, q[0], float(q[1]) * (b + 1.0))
		if absf(base_at(p) - z) > 0.05:
			continue
		var g := facing(p, z, (from_field(f, q[0], 0.0) - p).normalized())
		fine.at = g
		var h: float = q[2]
		fine.box(-h, h, 0.38, 0.46, -0.30, 0.05, Color(0.62, 0.48, 0.30, S.F_WOOD / 255.0))
		for x: float in [-h + 0.2, 0.0, h - 0.2]:
			fine.box(x - 0.04, x + 0.04, 0.0, 0.38, -0.25, 0.0, STEEL, M.ALL & ~M.BOTTOM, M.PLAIN)
		_box_solid(g, -h, h, 0.0, 0.46, -0.30, 0.05)
		if float(q[1]) > 0.0:
			for x in 5:
				fine.rod(Vector3(lerpf(-h + 0.3, h - 0.3, x / 4.0), 0.47, 0.0), Vector3(lerpf(-h + 0.3, h - 0.3, x / 4.0) + 0.05, 1.55, 0.35), 0.018, Color(0.75, 0.62, 0.42, PLAIN) if x % 2 == 0 else BLACK)
	fine.at = Transform3D.IDENTITY


func _glass(a: Vector2, b: Vector2, y0: float, y1: float) -> void:
	var n := (b - a).normalized().orthogonal()
	var w := a.distance_to(b)
	panes.add([Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y)], Vector3(n.x, 0, n.y), [Vector2(0, y0), Vector2(w, y0), Vector2(w, y1), Vector2(0, y1)])


## A basket at one end of a court, on a stand with wheels.
func _hoop(f: Dictionary, way_: float) -> void:
	var z: float = f.z
	var x := way_ * float(f.l) * 0.5
	var out := (from_field(f, 0.0, 0.0) - from_field(f, way_, 0.0)).normalized()
	var p := from_field(f, x + way_ * 2.4, 0.0)
	var g := facing(p, z, out)
	rest.at = g
	# (z of the frame runs onto the court: the board hangs 3.6 m in front of the stand.)
	rest.box(-0.9, 0.9, 0.05, 0.55, -0.9, 0.9, Color(_team, PLAIN), M.ALL & ~M.BOTTOM, M.PLAIN)
	rest.box(-0.45, 0.45, 0.55, 1.9, 0.55, 0.9, Color(_team, PLAIN), M.ALL, M.PLAIN)
	rest.rod(Vector3(0, 0.5, -0.5), Vector3(0, 2.6, 0.5), 0.13, STEEL, 6)
	rest.rod(Vector3(0, 2.6, 0.5), Vector3(0, 3.35, 3.4), 0.11, STEEL, 6)
	rest.rod(Vector3(0, 0.6, -0.8), Vector3(0, 2.9, 1.6), 0.05, STEEL, 5)
	var bz := 3.62
	for s: float in [-1.0, 1.0]:
		rest.box(s * 0.915 - 0.025, s * 0.915 + 0.025, 2.90, 3.97, bz - 0.03, bz + 0.02, WHITE, M.ALL, M.PLAIN)
		rest.box(s * 0.305 - 0.025, s * 0.305 + 0.025, 3.08, 3.53, bz - 0.005, bz + 0.012, WHITE, M.ALL, M.PLAIN)
		rest.rod(Vector3(0, 3.0, 2.6), Vector3(s * 0.7, 3.2, bz - 0.03), 0.03, STEEL)
	for y: float in [2.90, 3.94]:
		rest.box(-0.94, 0.94, y, y + 0.05, bz - 0.03, bz + 0.02, WHITE, M.ALL, M.PLAIN)
	for y: float in [3.05, 3.50]:
		rest.box(-0.33, 0.33, y, y + 0.05, bz - 0.005, bz + 0.012, WHITE, M.ALL, M.PLAIN)
	rest.box(-0.94, 0.94, 2.82, 2.90, bz - 0.05, bz + 0.05, Color(_team, PLAIN), M.ALL, M.PLAIN)
	var a := g * Vector3(-0.9, 0, bz)
	var b := g * Vector3(0.9, 0, bz)
	_glass(Vector2(a.x, a.z), Vector2(b.x, b.z), z + 2.95, z + 3.94)
	# The rim, and its net.
	var c := Vector3(0, 3.05, bz + 0.38)
	var orange := Color(0.93, 0.36, 0.08, PLAIN)
	for k in 10:
		var g0 := TAU * k / 10.0
		var g1 := TAU * (k + 1) / 10.0
		var d0 := Vector3(cos(g0), 0, sin(g0))
		var d1 := Vector3(cos(g1), 0, sin(g1))
		rest.rod(c + d0 * 0.23, c + d1 * 0.23, 0.016, orange, 4)
		_net(g * (c + d0 * 0.13 - Vector3(0, 0.42, 0)), g * (c + d1 * 0.13 - Vector3(0, 0.42, 0)), g * (c + d1 * 0.23), g * (c + d0 * 0.23), 0.06, 0.004)
	rest.box(-0.05, 0.05, 3.0, 3.06, bz, bz + 0.16, orange, M.ALL, M.PLAIN)
	rest.at = Transform3D.IDENTITY
	_box_solid(g, -0.9, 0.9, 0.0, 1.9, -0.9, 0.9)


func _volley_net(f: Dictionary) -> void:
	var z: float = f.z
	var a := from_field(f, 0.0, -float(f.w) * 0.5 - 0.9)
	var b := from_field(f, 0.0, float(f.w) * 0.5 + 0.9)
	for p: Vector2 in [a, b]:
		_rod(Vector3(p.x, z, p.y), Vector3(p.x, z + 2.5, p.y), 0.05, STEEL, 6)
		rest.at = Transform3D(Basis(), Vector3(p.x, z, p.y))
		rest.box(-0.14, 0.14, 0.0, 1.8, -0.14, 0.14, Color(_team, PLAIN), M.ALL & ~M.BOTTOM, M.PLAIN)
		rest.at = Transform3D.IDENTITY
		_pole_solid(p, z, 2.5, 0.14)
	var low := Vector3(0, z + 1.43, 0)
	var up := Vector3(0, z + 2.38, 0)
	var p0 := Vector3(a.x, 0, a.y)
	var p1 := Vector3(b.x, 0, b.y)
	_net(p0 + low, p1 + low, p1 + up, p0 + up, 0.10, 0.004, Color(0.14, 0.14, 0.15))
	for y: float in [2.35, 1.43]:
		_rod(p0 + Vector3(0, z + y, 0), p1 + Vector3(0, z + y, 0), 0.03, WHITE)


## The table where they keep the score, and chairs for both teams.
func _court_side(f: Dictionary) -> void:
	var z: float = f.z
	var y := float(f.w) * 0.5 + 1.3
	var c := from_field(f, 0.0, y)
	if absf(base_at(c) - z) > 0.05:
		return
	var g := facing(c, z, (from_field(f, 0.0, 0.0) - c).normalized())
	fine.at = g
	rest.at = g
	rest.box(-2.6, 2.6, 0.0, 0.76, -0.3, 0.3, Color(_team, PLAIN), M.ALL & ~M.BOTTOM, M.PLAIN)
	rest.box(-2.65, 2.65, 0.76, 0.80, -0.36, 0.34, Color(0.88, 0.88, 0.86, PLAIN), M.ALL, M.PLAIN)
	for x: float in [-1.4, 0.2, 1.5]:
		fine.box(x - 0.24, x + 0.24, 0.80, 1.12, -0.10, -0.06, BLACK, M.ALL, M.PLAIN)
		fine.box(x - 0.22, x + 0.22, 0.80, 0.82, -0.30, -0.12, BLACK, M.ALL, M.PLAIN)
	_box_solid(g, -2.6, 2.6, 0.0, 0.8, -0.36, 0.34)
	rest.at = Transform3D.IDENTITY
	show(WORD, g, 0.0, 0.40, 0.31, 2.6)
	var seat := Color(_other if _other.v < 0.9 or _other.s > 0.2 else _team, PLAIN)
	for side: float in [-1.0, 1.0]:
		for k in 7:
			var x := side * (3.6 + k * 0.66)
			if absf(x) > float(f.l) * 0.5 - 0.5:
				break
			fine.box(x - 0.23, x + 0.23, 0.42, 0.47, -0.25, 0.22, seat, M.ALL, M.PLAIN)
			fine.box(x - 0.23, x + 0.23, 0.50, 0.88, -0.28, -0.24, seat, M.ALL, M.PLAIN)
			for s: float in [-0.2, 0.2]:
				fine.box(x + s - 0.015, x + s + 0.015, 0.0, 0.88, -0.27, -0.24, STEEL, M.ALL & ~M.BOTTOM, M.PLAIN)
				fine.box(x + s - 0.015, x + s + 0.015, 0.0, 0.42, 0.17, 0.20, STEEL, M.ALL & ~M.BOTTOM, M.PLAIN)
			_box_solid(g, x - 0.23, x + 0.23, 0.0, 0.47, -0.25, 0.22)
	fine.at = Transform3D.IDENTITY


# ------------------------------------------------------------------ ballparks

func _ball_park(f: Dictionary) -> void:
	var z: float = f.z
	var b: float = f.l
	var soft: bool = f.k == "softball"
	# Bases, the pitcher's plate.
	var d := b * 0.70711
	for q: Array in [[d, d], [d * 2.0, 0.0], [d, -d]]:
		var p := from_field(f, q[0], q[1])
		var turn := Vector2(float(f.d[0]), -float(f.d[1])).rotated(PI / 4)
		fine.at = facing(p, z, turn)
		fine.box(-0.19, 0.19, 0.0, 0.09, -0.19, 0.19, WHITE, M.ALL & ~M.BOTTOM, M.PLAIN)
	var home := from_field(f, 0.0, 0.0)
	fine.at = facing(home, z + 0.012, (from_field(f, 1.0, 0.0) - home))
	fine.face(Vector3(-0.215, 0, 0.215), Vector3(0.215, 0, 0.215), Vector3(0.215, 0, 0.0), Vector3(-0.215, 0, 0.0), Vector3.UP, WHITE, M.PLAIN)
	fine.face(Vector3(-0.215, 0, 0.0), Vector3(0.215, 0, 0.0), Vector3(0.0, 0, -0.215), Vector3(0.0, 0, -0.215), Vector3.UP, WHITE, M.PLAIN)
	var mound := 13.1 if soft else 18.44
	if not soft:
		# The mound.
		var p := from_field(f, mound, 0.0)
		var m := StadiumMesh.new()
		for ring_: Array in [[2.7, 0.0, 1.3, 0.22], [1.3, 0.22, 0.0, 0.25]]:
			for k in 14:
				var q := []
				for e: Array in [[ring_[0], ring_[1], k], [ring_[0], ring_[1], k + 1], [ring_[2], ring_[3], k + 1], [ring_[2], ring_[3], k]]:
					var g := p + Vector2.from_angle(TAU * float(e[2]) / 14.0) * float(e[0])
					q.append(Vector3(g.x, z + float(e[1]), g.y))
				var nrm := Vector3(((q[0] as Vector3).x + (q[1] as Vector3).x) * 0.5 - p.x, 12.0, ((q[0] as Vector3).z + (q[1] as Vector3).z) * 0.5 - p.y).normalized()
				m.quad(q[0], q[1], q[2], q[3], nrm, Color.WHITE, to_field(f, Vector2(q[0].x, q[0].z)), to_field(f, Vector2(q[1].x, q[1].z)), to_field(f, Vector2(q[2].x, q[2].z)), to_field(f, Vector2(q[3].x, q[3].z)))
				StadiumMesh.solid_quad(solid, q[0], q[1], q[2], q[3])
		fields.append([m.mesh(), fields[-1][1]])
	var pl := from_field(f, mound, 0.0)
	fine.at = facing(pl, z + (0.0 if soft else 0.24), from_field(f, 0.0, 0.0) - from_field(f, 1.0, 0.0))
	fine.box(-0.3, 0.3, 0.0, 0.03, -0.075, 0.075, WHITE, M.ALL & ~M.BOTTOM, M.PLAIN)
	fine.at = Transform3D.IDENTITY
	_outfield(f)
	_dugouts(f)
	_backstop(f)


## The wall round the outfield, with foul poles where it begins and ends and something dark behind center field.
func _outfield(f: Dictionary) -> void:
	var z: float = f.z
	var ring := Stadium.local(v, _k, f.fence)
	var big: bool = int(v.seats) >= 4000
	var high := 2.6 if big else 2.1
	var col := Color(_team.lerp(Color(0.05, 0.2, 0.12), 0.35) if not v.key == "comerica" else Color(0.08, 0.20, 0.16), S.F_FABRIC / 255.0)
	var home := from_field(f, 0.0, 0.0)
	var mid := ring.size() / 2
	var along := 0.0
	for q in ring.size() - 1:
		var a := ring[q]
		var b := ring[q + 1]
		var into := (home - (a + b) * 0.5).normalized()
		var top := z + high
		var ga := ground(a - into * 0.6)
		var gb := ground(b - into * 0.6)
		var w := into * 0.25
		rest.wall(a + w, b + w, z, top, z, top, into, col, 0.0, along)
		rest.wall(a, b, minf(ga, z) - 0.4, top, minf(gb, z) - 0.4, top, -into, Color(0.36, 0.38, 0.38, S.F_WOOD / 255.0), 0.0, along)
		var l := a.distance_to(b)
		rest.quad(Vector3(a.x, top, a.y), Vector3(b.x, top, b.y), Vector3(b.x + w.x, top, b.y + w.y), Vector3(a.x + w.x, top, a.y + w.y), Vector3.UP, YELLOW, Vector2.ZERO, Vector2(l, 0), Vector2(l, 0.2), Vector2(0, 0.2), M.PLAIN)
		rest.wall(a + w * 1.04, b + w * 1.04, top - 0.12, top, top - 0.12, top, into, YELLOW, M.PLAIN)
		StadiumMesh.solid_wall(solid, a + w, b + w, z - 0.5, maxf(top, maxf(ga, gb) + 1.1), z - 0.5, maxf(top, maxf(ga, gb) + 1.1))
		along += l
		if big and q % 3 == 1:
			# The team on it.
			var m := (a + b) * 0.5 + w
			show(WORD if q % 2 == 1 else NAME, facing(m, z, into), 0.0, high * 0.5, 0.03, minf(l * 0.86, high * 2.8))
	for e: int in [0, ring.size() - 1]:
		var p := ring[e] + (home - ring[e]).normalized() * 0.3
		_rod(Vector3(p.x, z, p.y), Vector3(p.x, z + (14.0 if big else 8.0), p.y), 0.09, YELLOW, 6)
		_pole_solid(p, z, 6.0)
	# The batter's eye.
	var c := ring[mid]
	var o := (home - c).normalized()
	var wide := 14.0 if big else 8.0
	var g := facing(c - o * 1.8, ground(c - o * 1.8), o)
	if is_free(c - o * 1.8, 4.0):
		rest.at = g
		var top := maxf(z + (10.0 if big else 6.5) - g.origin.y, 3.0)
		rest.box(-wide, wide, -0.5, top, -0.2, 0.2, Color(GREEN, S.F_WOOD / 255.0), M.ALL & ~M.BOTTOM)
		rest.at = Transform3D.IDENTITY
		_box_solid(g, -wide, wide, 0.0, top, -0.2, 0.2)


## Where the teams sit: half sunk they are not, for the ground is one piece; a roofed bench behind a rail.
func _dugouts(f: Dictionary) -> void:
	var z: float = f.z
	var b: float = f.l
	var big: bool = int(v.seats) >= 4000
	var half := 9.0 if big else 6.0
	var pad := Stadium.local(v, _k, f.pad)
	for side: float in [-1.0, 1.0]:
		# Along the foul line, as far out as the level ground goes.
		var along := Vector2(1.0, side) * 0.70711
		var out := Vector2(-1.0, side) * 0.70711
		var off := 0.0
		var c := along * b * 0.66
		while off < 22.0:
			var ok := true
			for q: float in [-1.0, 0.0, 1.0]:
				var e := c + along * half * q + out * (off + 2.8)
				ok = ok and Geometry2D.is_point_in_polygon(from_field(f, e.x, e.y), pad)
			if not ok:
				break
			off += 0.4
		if off < 5.0:
			continue
		var p := from_field(f, (c + out * (off + 0.6)).x, (c + out * (off + 0.6)).y)
		var to := from_field(f, (c + out * off).x, (c + out * off).y)
		var g := facing(p, z, (to - p).normalized())
		rest.at = g
		var wall_ := Color(0.62, 0.61, 0.58, S.CMU_PAINTED / 255.0)
		rest.box(-half, half, 0.0, 2.55, -1.75, -1.55, wall_, M.ALL & ~M.BOTTOM)
		rest.box(-half, -half + 0.2, 0.0, 2.55, -1.55, 1.2, wall_, M.ALL & ~M.BOTTOM)
		rest.box(half - 0.2, half, 0.0, 2.55, -1.55, 1.2, wall_, M.ALL & ~M.BOTTOM)
		rest.box(-half - 0.15, half + 0.15, 2.55, 2.85, -1.9, 1.5, Color(_team, S.METAL_PANEL / 255.0))
		fine.at = g
		fine.box(-half + 0.4, half - 0.4, 0.40, 0.47, -1.35, -0.95, Color(0.60, 0.46, 0.30, S.F_WOOD / 255.0))
		fine.box(-half + 0.4, half - 0.4, 0.47, 0.95, -1.40, -1.35, Color(0.60, 0.46, 0.30, S.F_WOOD / 255.0))
		for x in range(-3, 4):
			fine.box(x * half * 0.27 - 0.04, x * half * 0.27 + 0.04, 0.0, 0.4, -1.3, -1.0, STEEL, M.ALL & ~M.BOTTOM, M.PLAIN)
		# The bats, the helmets.
		for x in 5:
			fine.rod(Vector3(-half + 0.6 + x * 0.14, 0.05, -1.45), Vector3(-half + 0.6 + x * 0.14, 0.9, -1.5), 0.03, Color(0.72, 0.52, 0.30, PLAIN) if x % 2 == 0 else BLACK)
		# A rail in front, open at both ends.
		for y: float in [0.55, 1.05]:
			fine.rod(Vector3(-half + 1.6, y, 1.15), Vector3(half - 1.6, y, 1.15), 0.035, STEEL)
		for x in 5:
			var px := lerpf(-half + 1.6, half - 1.6, x / 4.0)
			fine.rod(Vector3(px, 0.0, 1.15), Vector3(px, 1.05, 1.15), 0.035, STEEL)
		show(WORD, g, 0.0, 2.70, 1.53, 1.15)
		for x: float in [-0.6, 0.6]:
			show(LOGO, g, x * half, 1.6, -1.53, 0.9)
		rest.at = Transform3D.IDENTITY
		fine.at = Transform3D.IDENTITY
		_box_solid(g, -half, half, 0.0, 2.85, -1.75, -1.5)
		_box_solid(g, -half, -half + 0.2, 0.0, 2.85, -1.55, 1.2)
		_box_solid(g, half - 0.2, half, 0.0, 2.85, -1.55, 1.2)
		_box_solid(g, -half + 0.4, half - 0.4, 0.0, 0.46, -1.4, -0.95)
		_box_solid(g, -half + 1.6, half - 1.6, 0.0, 1.05, 1.1, 1.2)
		StadiumMesh.solid_quad(solid, g * Vector3(-half, 2.85, -1.9), g * Vector3(half, 2.85, -1.9), g * Vector3(half, 2.85, 1.5), g * Vector3(-half, 2.85, 1.5))


## A net between home plate and the seats behind it.
func _backstop(f: Dictionary) -> void:
	var z: float = f.z
	var pad := Stadium.local(v, _k, f.pad)
	var high := 9.0 if int(v.seats) >= 4000 else 6.0
	var line_ := PackedVector2Array()
	for a in range(-75, 76, 25):
		# From home plate back to the edge of the level ground.
		var o := Vector2(-1.0, 0.0).rotated(deg_to_rad(a))
		var r := 3.0
		while r < 26.0:
			var e := o * (r + 0.7)
			if not Geometry2D.is_point_in_polygon(from_field(f, e.x, e.y), pad):
				break
			r += 0.25
		line_.append(from_field(f, (o * r).x, (o * r).y))
	for q in line_.size():
		var p := line_[q]
		_rod(Vector3(p.x, z, p.y), Vector3(p.x, z + high, p.y), 0.07, BLACK, 5)
		_pole_solid(p, z, high)
		if q > 0:
			var a := line_[q - 1]
			var up := Vector3(0, high, 0)
			var low := Vector3(0, 0.9, 0)
			_net(Vector3(a.x, z, a.y) + low, Vector3(p.x, z, p.y) + low, Vector3(p.x, z, p.y) + up, Vector3(a.x, z, a.y) + up, 0.045, 0.0011, Color(0.12, 0.12, 0.13))
			_rod(Vector3(a.x, z + high, a.y), Vector3(p.x, z + high, p.y), 0.03, BLACK)
			var into := (at(f.c) - (a + p) * 0.5).normalized()
			rest.wall(a, p, z, z + 0.95, z, z + 0.95, into, Color(_team, S.F_FABRIC / 255.0))
			rest.wall(a, p, z, z + 0.95, z, z + 0.95, -into, Color(_team, S.F_FABRIC / 255.0))
			StadiumMesh.solid_wall(solid, a, p, z, z + high, z, z + high)


# ------------------------------------------------------------------ the race track

func _race_track() -> void:
	var p: Array = v.track.p
	var m := StadiumMesh.new()
	var along := 0.0
	var wall_ := Color(0.88, 0.88, 0.86, S.CONCRETE_PANEL / 255.0)
	for q in p.size():
		var a: Array = p[q]
		var b: Array = p[(q + 1) % p.size()]
		var a0 := at([a[0], a[1]])
		var a1 := at([a[3], a[4]])
		var b0 := at([b[0], b[1]])
		var b1 := at([b[3], b[4]])
		var l := (a0.distance_to(b0) + a1.distance_to(b1)) * 0.5
		var w := a0.distance_to(a1)
		var c := [Vector3(a0.x, a[2], a0.y), Vector3(b0.x, b[2], b0.y), Vector3(b1.x, b[5], b1.y), Vector3(a1.x, a[5], a1.y)]
		var nrm: Vector3 = ((c[2] as Vector3) - c[0]).cross((c[1] as Vector3) - c[0]).normalized()
		m.quad(c[0], c[1], c[2], c[3], nrm if nrm.y > 0.0 else -nrm, Color.WHITE, Vector2(along, 0), Vector2(along + l, 0), Vector2(along + l, w), Vector2(along, w))
		StadiumMesh.solid_quad(solid, c[0], c[1], c[2], c[3])
		# The wall on the outside, with a fence on it.
		var into := (a1 - a0).normalized()
		var t := into * 0.4
		rest.wall(a0, b0, float(a[2]) - 0.2, float(a[2]) + 1.07, float(b[2]) - 0.2, float(b[2]) + 1.07, into, wall_, 0.0, along)
		rest.wall(a0 - t, b0 - t, float(a[2]) - 1.2, float(a[2]) + 1.07, float(b[2]) - 1.2, float(b[2]) + 1.07, -into, wall_, 0.0, along)
		rest.quad(Vector3(a0.x, float(a[2]) + 1.07, a0.y), Vector3(b0.x, float(b[2]) + 1.07, b0.y), Vector3(b0.x - t.x, float(b[2]) + 1.07, b0.y - t.y), Vector3(a0.x - t.x, float(a[2]) + 1.07, a0.y - t.y), Vector3.UP, wall_, Vector2.ZERO, Vector2(l, 0), Vector2(l, 0.4), Vector2(0, 0.4))
		StadiumMesh.solid_wall(solid, a0, b0, float(a[2]) - 0.2, float(a[2]) + 4.6, float(b[2]) - 0.2, float(b[2]) + 4.6)
		var fa := Vector3(a0.x - t.x * 0.5, float(a[2]) + 1.07, a0.y - t.y * 0.5)
		var fb := Vector3(b0.x - t.x * 0.5, float(b[2]) + 1.07, b0.y - t.y * 0.5)
		var up := Vector3(0, 3.6, 0)
		_net(fa, fb, fb + up, fa + up, 0.055, 0.0016, Color(0.62, 0.64, 0.66))
		for k in 3:
			var e := fa.lerp(fb, k / 3.0)
			fine.rod(e, e + up, 0.05, STEEL)
		if q % 12 == 6:
			show(NAME if q % 24 == 6 else WORD, facing(a0 + into * 0.02, float(a[2]), into), 0.0, 0.53, 0.02, 4.0)
		along += l
	var look := {"kind": 8, "size": Vector2(100, 22), "cell": Vector2(0, along * 0.02), "color_a": Vector3(_team.r, _team.g, _team.b), "color_b": Vector3(_other.r, _other.g, _other.b)}
	fields.append([m.mesh(), look])


# ------------------------------------------------------------------ what stands round them

func _board(b: Array) -> void:
	var p := at([b[0], b[1]])
	var a := deg_to_rad(float(b[2]))
	var out := Vector2(sin(a), -cos(a))
	var w: float = b[3]
	var h: float = b[4]
	var foot: float = b[5]
	var g := minf(float(b[6]), base_at(p))
	var f := facing(p, foot, out)
	rest.at = f
	var half := w * 0.5
	rest.box(-half, half, 0.0, h, -0.9, 0.0, Color(0.13, 0.14, 0.15, S.METAL_PANEL / 255.0))
	rest.box(-half - 0.15, half + 0.15, h, h + 0.35, -1.0, 0.12, Color(_team, PLAIN), M.ALL, M.PLAIN)
	rest.box(-half - 0.15, half + 0.15, -0.35, 0.0, -1.0, 0.12, Color(_team, PLAIN), M.ALL, M.PLAIN)
	for s: float in [-1.0, 1.0]:
		rest.box(s * (half + 0.075) - 0.15, s * (half + 0.075) + 0.15, 0.0, h, -1.0, 0.12, Color(_team, PLAIN), M.ALL, M.PLAIN)
	var many: int = 2 if w < 16.0 else (4 if w < 30.0 else 6)
	for k in many:
		var x := lerpf(-half * 0.72, half * 0.72, float(k) / (many - 1))
		var r := clampf(w * 0.014, 0.12, 0.45)
		rest.box(x - r, x + r, g - foot - 0.4, 0.0, -0.45 - r, -0.45 + r, Color(0.42, 0.44, 0.46, PLAIN), M.ALL & ~M.BOTTOM, M.PLAIN)
		_box_solid(f, x - r, x + r, g - foot, 0.0, -0.45 - r, -0.45 + r)
	_box_solid(f, -half, half, 0.0, h, -0.9, 0.0)
	rest.at = Transform3D.IDENTITY
	show(NAME, f, 0.0, h - w * 0.098, 0.05, w * 0.72)
	var y := h * 0.30
	show(FACE, f, 0.0, y, 0.05, h * 0.54)
	for s: float in [-1.0, 1.0]:
		show(LOGO if s < 0.0 else FACE, f, s * w * 0.375, y, 0.05, h * 0.54)
		show(WORD, f, s * w * 0.215, y, 0.05, w * 0.165)
	var back := facing(p - out * 0.92, foot, -out)
	show(NAME, back, 0.0, h * 0.5, 0.02, w * 0.9)


func _light(l: Array) -> void:
	var p := at([l[0], l[1]])
	var z: float = l[2]
	var high: float = l[3]
	var to := at(v.fields[0].c)
	if v.fields[0].k in ["baseball", "softball"]:
		to = from_field(v.fields[0], 32.0, 0.0)
	var out := (to - p).normalized()
	if int(l[4]) == 0:
		z = minf(z, base_at(p))
	var f := facing(p, z, out)
	rest.at = f
	var r := 0.20 if int(l[4]) == 1 else clampf(high * 0.014, 0.18, 0.42)
	rest.rod(Vector3(0, -0.4, 0), Vector3(0, high, 0), r, Color(0.60, 0.62, 0.63, PLAIN), 6)
	var rows := 4 if high > 20.0 else 3
	var cols := 7 if high > 20.0 else 5
	for y in rows:
		var h := high - y * 0.95
		rest.box(-cols * 0.42, cols * 0.42, h - 0.06, h + 0.06, -0.06, 0.06, STEEL, M.ALL, M.PLAIN)
		for x in cols:
			var c := (x - (cols - 1) * 0.5) * 0.82
			rest.box(c - 0.29, c + 0.29, h + 0.10, h + 0.66, 0.0, 0.24, Color(0.30, 0.31, 0.32, PLAIN), M.ALL & ~M.FRONT, M.PLAIN)
			rest.face(Vector3(c - 0.27, h + 0.12, 0.25), Vector3(c + 0.27, h + 0.12, 0.25), Vector3(c + 0.27, h + 0.64, 0.25), Vector3(c - 0.27, h + 0.64, 0.25), Vector3.BACK, Color(0.95, 0.96, 0.98, PLAIN), M.PLAIN)
	rest.at = Transform3D.IDENTITY
	_pole_solid(p, z, high, r)


## A press box behind the last rows: walls, a long window toward the field, and in it the door, with a bridge from the seats.
## What is inside: StadiumBuilder.
func _press_box(b: Dictionary, door: Dictionary) -> void:
	var p := Stadium.local(v, _k, b.p)
	var z: float = b.z
	var high := float(b.n) * 3.2
	var wall_ := Color(0.76, 0.75, 0.72, S.METAL_PANEL / 255.0)
	var mid := (p[0] + p[2]) * 0.5
	for q in 4:
		var a := p[q]
		var c := p[(q + 1) % 4]
		var o := ((a + c) * 0.5 - mid).normalized()
		var g := facing((a + c) * 0.5, z, o)
		var half := a.distance_to(c) * 0.5
		rest.at = g
		# (Boxes stand on their own feet behind the seats.)
		for n in int(b.n):
			var y := n * 3.2
			if q == 0:
				var stretches := [[-half, half]]
				var dx := INF
				if n == 0 and not door.is_empty():
					dx = (float(door.at) - half) * signf(g.basis.x.dot(Vector3(c.x - a.x, 0, c.y - a.y)))
					stretches = [[-half, dx - 0.55], [dx + 0.55, half]]
				for s: Array in stretches:
					rest.box(s[0], s[1], y - 0.25, y + 0.95, -0.2, 0.0, Color(_team, S.METAL_PANEL / 255.0))
					var p0 := g * Vector3(s[0], 0, -0.1)
					var p1 := g * Vector3(s[1], 0, -0.1)
					_glass(Vector2(p0.x, p0.z), Vector2(p1.x, p1.z), z + y + 0.95, z + y + 2.55)
				if dx < INF:
					rest.box(dx - 0.55, dx + 0.55, y - 0.25, y, -0.2, 0.0, Color(_team, S.METAL_PANEL / 255.0))
					rest.box(dx - 0.55, dx + 0.55, y + 2.2, y + 2.55, -0.18, -0.02, Color(_team, PLAIN), M.ALL, M.PLAIN)
					for e: float in [-0.55, 0.5]:
						rest.box(dx + e, dx + e + 0.05, y, y + 2.55, -0.18, -0.02, Color(_team, PLAIN), M.ALL, M.PLAIN)
					_bridge(g, dx, door, z)
				rest.box(-half, half, y + 2.55, y + 3.0, -0.2, 0.0, wall_)
				var many := maxi(2, roundi(half * 2.0 / 2.6))
				for k in many + 1:
					var x := clampf(lerpf(-half, half, float(k) / many), -half + 0.06, half - 0.06)
					if absf(x - dx) < 0.62:
						continue
					rest.box(x - 0.06, x + 0.06, y + 0.95, y + 2.55, -0.16, -0.04, Color(0.82, 0.82, 0.80, PLAIN), M.ALL, M.PLAIN)
			else:
				rest.box(-half, half, y - 0.25, y + 3.0, -0.2, 0.0, wall_)
				if q == 2 and half > 3.0:
					for k in range(-1, 2):
						rest.box(k * half * 0.6 - 0.7, k * half * 0.6 + 0.7, y + 1.1, y + 2.2, -0.02, 0.03, PANE, M.ALL & ~M.BACK_, M.PLAIN)
		if q == 0:
			# (In front of the edge of the roof.)
			show(NAME, g, 0.0, high - 0.05, 0.75, minf(half * 1.5, 9.0))
			rest.box(-minf(half * 0.8, 4.7), minf(half * 0.8, 4.7), high - 1.2, high + 1.1, 0.5, 0.7, Color(0.12, 0.13, 0.14, PLAIN), M.ALL, M.PLAIN)
		elif q == 2:
			show(NAME, g, 0.0, high - 0.75, 0.05, minf(half * 1.7, 14.0))
		if q == 0 and not door.is_empty():
			var e := (c - a).normalized()
			StadiumMesh.solid_wall(solid, a, a + e * (float(door.at) - 0.55), z - 0.25, z + high, z - 0.25, z + high)
			StadiumMesh.solid_wall(solid, a + e * (float(door.at) + 0.55), c, z - 0.25, z + high, z - 0.25, z + high)
			StadiumMesh.solid_wall(solid, a, c, z + 2.2, z + high, z + 2.2, z + high)
		else:
			StadiumMesh.solid_wall(solid, a, c, z - 0.25, z + high, z - 0.25, z + high)
	rest.at = Transform3D.IDENTITY
	for q in 4:
		var f := p[q].lerp(mid, 0.12)
		var g := base_at(f)
		for s: Array in _stands:
			if Geometry2D.is_point_in_polygon(f, s[0]):
				g = minf(g, z - 0.6)
		rest.at = Transform3D(Basis(), Vector3(f.x, 0, f.y))
		if z - g > 0.5:
			rest.box(-0.2, 0.2, g - 0.3, z - 0.2, -0.2, 0.2, STEEL, M.ALL & ~(M.TOP | M.BOTTOM), M.PLAIN)
	rest.at = Transform3D.IDENTITY
	rest.flat(p, z - 0.25, false, Color(0.45, 0.45, 0.45, S.METAL_DECK / 255.0))
	var roof := PackedVector2Array()
	for q in p:
		roof.append(q + (q - mid).normalized() * 0.5)
	rest.flat(roof, z + high + 0.15, true, Color(0.72, 0.72, 0.70, S.TPO / 255.0))
	rest.flat(roof, z + high - 0.12, false, wall_)
	for q in 4:
		var o := ((roof[q] + roof[(q + 1) % 4]) * 0.5 - mid).normalized()
		rest.wall(roof[q], roof[(q + 1) % 4], z + high - 0.12, z + high + 0.15, z + high - 0.12, z + high + 0.15, o, Color(_team, PLAIN), M.PLAIN)
	StadiumMesh.solid_flat(solid, roof, z + high + 0.15)


## From the last row to the door of a press box.
func _bridge(g: Transform3D, x: float, door: Dictionary, z: float) -> void:
	var s: Dictionary = v.stands[door.stand]
	var i: int = door.station
	var far := maxf(float(door.far), 0.0) + 0.1
	var y := seat_top(s, i) - z
	var a := Vector3(x, 0, 0.0)
	var b := Vector3(x, y, far)
	var w := Vector3(0.70, 0, 0)
	rest.face(b - w, b + w, a + w, a - w, Vector3.UP, StadiumStands.PLANK)
	rest.face(b - w - Vector3(0, 0.14, 0), b + w - Vector3(0, 0.14, 0), a + w - Vector3(0, 0.14, 0), a - w - Vector3(0, 0.14, 0), Vector3.DOWN, StadiumStands.PLANK_RISER)
	# One walks on a slope over the rows, see StadiumStands: from there up to the last row and over, or straight to the door.
	var p_: Array = s.p[i]
	var deep := Vector2(p_[0], p_[1]).distance_to(Vector2(p_[2], p_[3]))
	var on := minf(2.0, deep * 0.4)
	var foot := Vector3(x, StadiumBuilder.seat_z(s, i, 1.0 - (on - minf(float(door.far), 0.0)) / deep) - z - 0.08, far + on)
	var sill := a - Vector3(0, 0, 0.25)
	if far < 1.3:
		StadiumMesh.solid_quad(solid, g * (sill - w), g * (sill + w), g * (a + w), g * (a - w))
		StadiumMesh.solid_quad(solid, g * (a - w), g * (a + w), g * (foot + w), g * (foot - w))
	else:
		StadiumMesh.solid_quad(solid, g * (sill - w), g * (sill + w), g * (b + w + Vector3(0, 0, 0.3)), g * (b - w + Vector3(0, 0, 0.3)))
		StadiumMesh.solid_quad(solid, g * (b - w + Vector3(0, 0, 0.3)), g * (b + w + Vector3(0, 0, 0.3)), g * (foot + w), g * (foot - w))
	if far < 0.6:
		return
	for side: float in [-1.0, 1.0]:
		var p := a + w * side
		var q := b + w * side
		for h: float in [0.55, 1.05]:
			rest.rod(p + Vector3(0, h, 0), q + Vector3(0, h, 0), 0.03, STEEL)
		for k in maxi(1, roundi(far / 1.6)) + 1:
			var e := p.lerp(q, float(k) / maxi(1, roundi(far / 1.6)))
			rest.rod(e - Vector3(0, 0.14, 0), e + Vector3(0, 1.05, 0), 0.03, STEEL)
		StadiumMesh.solid_quad(solid, g * p, g * q, g * (q + Vector3(0, 1.05, 0)), g * (p + Vector3(0, 1.05, 0)))
		rest.rod(p.lerp(q, 0.5) - Vector3(0, 0.1, 0), p.lerp(q, 0.5) - Vector3(0, z + y - minf(base_at(Vector2((g * p.lerp(q, 0.5)).x, (g * p.lerp(q, 0.5)).z)), z - 0.3) + 0.3, 0), 0.06, STEEL)


## The last row of a stand at a station.
static func seat_top(s: Dictionary, i: int) -> float:
	return StadiumBuilder.seat_z(s, i, (int(s.n) - 0.5) / float(s.n))


## The stadium's name for those who come: on the back of the largest stand.
func _name_outside() -> void:
	var best := -1
	var most := 0.0
	for n in v.stands.size():
		var s: Dictionary = v.stands[n]
		var many: float = float(s.n) * s.p.size() * (0.4 if s.base == "open" else 1.0)
		if many > most and s.base != "deck":
			most = many
			best = n
	if best < 0:
		return
	var s: Dictionary = v.stands[best]
	_now = best
	var places := [s.p.size() / 2]
	if s.closed:
		places = [0, s.p.size() / 4, s.p.size() / 2, s.p.size() * 3 / 4]
	elif not v.boxes.is_empty():
		# Beside the press box, not in front of it: that one has the name on it already.
		var free := range(1, s.p.size() - 1).filter(func(i):
			var b := Vector2(s.p[i][2], s.p[i][3])
			return v.boxes.all(func(q): return Mall.away(b, PackedVector2Array((q.p as Array).map(func(c): return Vector2(c[0], c[1])))) > clampf(sqrt(float(v.seats)) * 0.055, 3.0, 12.0) + 1.5))
		free.sort_custom(func(a, b): return absi(a - s.p.size() / 2) < absi(b - s.p.size() / 2))
		places = free.slice(0, 1)
	for i: int in places:
		var a := at([s.p[i][0], s.p[i][1]])
		var b := at([s.p[i][2], s.p[i][3]])
		var out := (b - a).normalized()
		var top: float = s.p[i][8]
		var p := b + out * 0.3
		var g := ground(b + out * 2.0)
		var w := clampf(sqrt(float(v.seats)) * 0.11, 6.0, 24.0)
		var y := maxf(top, g) + 1.3
		# On posts above the last row, to be read from both sides.
		if not is_free(b + out * 1.2, 0.5):
			continue
		var f := facing(p, y, out)
		rest.at = f
		rest.box(-w * 0.5 - 0.2, w * 0.5 + 0.2, 0.5, w * 0.25 + 0.9, -0.35, 0.0, Color(0.14, 0.15, 0.16, S.METAL_PANEL / 255.0))
		for x: float in [-0.36, 0.0, 0.36]:
			rest.box(x * w - 0.12, x * w + 0.12, minf(g, top) - y - 0.3, 0.5, -0.3, -0.06, STEEL, M.ALL & ~M.BOTTOM, M.PLAIN)
		rest.at = Transform3D.IDENTITY
		show(NAME, f, 0.0, w * 0.125 + 0.7, 0.03, w)
		show(WORD, facing(p - out * 0.35, y, -out), 0.0, w * 0.125 + 0.7, 0.03, w)
	_now = -1


# ------------------------------------------------------------------ arenas

## A place's roof: from the walls up in one of five shapes. up: seen from above, else from inside, `drop` lower.
static func roof(m: StadiumMesh, r: Dictionary, ring: PackedVector2Array, up: bool, drop: float, col: Color, gable: Color, solid_ = null) -> void:
	var eave := float(r.eave) - drop
	var ridge := float(r.ridge) - drop
	var area := InteriorBuilder._signed_area(ring)
	var mid := Vector2.ZERO
	for p in ring:
		mid += p / ring.size()
	var way := 1.0 if up else -1.0
	var piece := func(q: Array) -> void:           # three or four corners in space
		var nrm: Vector3 = ((q[2] as Vector3) - q[0]).cross((q[1] as Vector3) - q[0])
		if nrm.length() < 1e-5 and q.size() > 3:
			nrm = ((q[3] as Vector3) - q[0]).cross((q[2] as Vector3) - q[0])
		if nrm.length() < 1e-5:
			return
		nrm = nrm.normalized() * signf(nrm.y if absf(nrm.y) > 1e-4 else 1.0) * way
		var e := Vector2(nrm.x, nrm.z)
		e = e.normalized() if e.length() > 0.02 else Vector2(0, 1)
		var s := Vector2(-e.y, e.x)
		var uv := []
		for p: Vector3 in q:
			var f := Vector2(p.x, p.z)
			uv.append(Vector2(f.dot(s), -f.dot(e) / maxf(absf(nrm.y), 0.2)))
		m.quad(q[0], q[1], q[2], q[mini(3, q.size() - 1)], nrm, col, uv[0], uv[1], uv[2], uv[mini(3, q.size() - 1)])
		if solid_ != null:
			(solid_ as PackedVector3Array).append_array([q[0], q[1], q[2]])
			if q.size() > 3:
				(solid_ as PackedVector3Array).append_array([q[0], q[2], q[3]])
	match String(r.k):
		"gable", "vault":
			var d := Vector2(float(r.d[0]), -float(r.d[1])).normalized()
			var a := Vector2(-d.y, d.x)
			var lo := INF
			var hi := -INF
			for p in ring:
				lo = minf(lo, p.dot(a))
				hi = maxf(hi, p.dot(a))
			var c := (lo + hi) * 0.5
			var half := (hi - lo) * 0.5
			var many: int = 2 if r.k == "gable" else 12
			var height := func(s: float) -> float:
				var u := clampf(absf(s - c) / half, 0.0, 1.0)
				return eave + (ridge - eave) * ((1.0 - u) if many == 2 else 1.0 - u * u)
			var cuts := []
			for k in many + 1:
				cuts.append(lo + (hi - lo) * k / many)
			for k in many:
				var s0: float = cuts[k] - (0.01 if k == 0 else 0.0)
				var s1: float = cuts[k + 1] + (0.01 if k == many - 1 else 0.0)
				var strip := PackedVector2Array([a * s0 + d * -4000.0 , a * s1 + d * -4000.0, a * s1 + d * 4000.0, a * s0 + d * 4000.0])
				for part in Geometry2D.intersect_polygons(ring, strip):
					var tri := InteriorBuilder.triangles(part)
					for q in range(0, tri.size(), 3):
						var three := []
						for e in 3:
							var p := part[tri[q + e]]
							three.append(Vector3(p.x, lerpf(height.call(cuts[k]), height.call(cuts[k + 1]), clampf((p.dot(a) - cuts[k]) / (cuts[k + 1] - cuts[k]), 0.0, 1.0)), p.y))
						piece.call(three)
			# The walls under it.
			for q in ring.size():
				var p0 := ring[q]
				var p1 := ring[(q + 1) % ring.size()]
				var e := (p1 - p0).normalized()
				var out := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
				var s0 := p0.dot(a)
				var s1 := p1.dot(a)
				var at_ := [0.0, 1.0]
				for s: float in cuts:
					if absf(s1 - s0) > 0.01 and (s - s0) / (s1 - s0) > 0.001 and (s - s0) / (s1 - s0) < 0.999:
						at_.append((s - s0) / (s1 - s0))
				at_.sort()
				for k in at_.size() - 1:
					var f0 := p0.lerp(p1, at_[k])
					var f1 := p0.lerp(p1, at_[k + 1])
					m.wall(f0, f1, eave - 0.05, maxf(height.call(f0.dot(a)), eave), eave - 0.05, maxf(height.call(f1.dot(a)), eave), out * way, gable, 0.0, p0.distance_to(f0))
		"dome", "mansard":
			var steps := [1.0, 0.86, 0.70, 0.52, 0.34, 0.16, 0.0]
			var rings := []
			if r.k == "mansard":
				rings = [[ring, eave], [McFatExterior._grown(ring, area, -float(r.slope)), ridge]]
			else:
				for f: float in steps.slice(0, -1):
					var one := PackedVector2Array()
					for p in ring:
						one.append(mid.lerp(p, f))
					rings.append([one, eave + (ridge - eave) * (1.0 - f * f)])
			for k in rings.size() - 1:
				for q in ring.size():
					var j := (q + 1) % ring.size()
					var four := []
					for e: Array in [[k, q], [k, j], [k + 1, j], [k + 1, q]]:
						var p: Vector2 = rings[e[0]][0][e[1]]
						four.append(Vector3(p.x, rings[e[0]][1], p.y))
					piece.call(four)
			var last: Array = rings[-1]
			for q in ring.size():
				var p0: Vector2 = last[0][q]
				var p1: Vector2 = last[0][(q + 1) % ring.size()]
				piece.call([Vector3(p0.x, last[1], p0.y), Vector3(p1.x, last[1], p1.y), Vector3(mid.x, ridge, mid.y)])
		_:
			var tri := InteriorBuilder.triangles(ring)
			for q in range(0, tri.size(), 3):
				var three := []
				for e in 3:
					three.append(Vector3(ring[tri[q + e]].x, eave, ring[tri[q + e]].y))
				piece.call(three)


func _hall() -> void:
	var h: Dictionary = v.hall
	var ring := Stadium.local(v, _k, h.ring)
	var area := InteriorBuilder._signed_area(ring)
	var l := Stadium.look(v)
	var wall_ := S.tint(l[0], l[1])
	var top := S.tint(l[5], l[6]) if l.size() > 5 else Color(0.72, 0.72, 0.70, S.TPO / 255.0)
	roof(rest, h.roof, ring, true, 0.0, top, wall_, solid)
	var eave: float = h.roof.eave
	var street: float = h.street
	# A cap of metal on the walls; round a flat roof they reach over it.
	var high := 1.0 if h.roof.k == "flat" else 0.35
	var outer := McFatExterior._grown(ring, area, 0.12)
	var inner := McFatExterior._grown(ring, area, -0.35)
	for q in ring.size():
		var j := (q + 1) % ring.size()
		var e := (ring[j] - ring[q]).normalized()
		var out := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
		var band := Color(_team, S.METAL_PANEL / 255.0)
		rest.wall(outer[q], outer[j], eave - 0.55, eave + high, eave - 0.55, eave + high, out, band)
		rest.wall(inner[q], inner[j], eave - 0.1, eave + high, eave - 0.1, eave + high, -out, COPING)
		var w := outer[q].distance_to(outer[j])
		rest.quad(Vector3(outer[q].x, eave + high, outer[q].y), Vector3(outer[j].x, eave + high, outer[j].y), Vector3(inner[j].x, eave + high, inner[j].y), Vector3(inner[q].x, eave + high, inner[q].y), Vector3.UP, COPING, Vector2.ZERO, Vector2(w, 0), Vector2(w, 0.4), Vector2(0, 0.4))
		rest.quad(Vector3(outer[q].x, eave - 0.55, outer[q].y), Vector3(outer[j].x, eave - 0.55, outer[j].y), Vector3(ring[j].x, eave - 0.55, ring[j].y), Vector3(ring[q].x, eave - 0.55, ring[q].y), Vector3.DOWN, band, Vector2.ZERO, Vector2(w, 0), Vector2(w, 0.1), Vector2(0, 0.1))
	var taken := {}
	for n in h.doors.size():
		_entrance(h.doors[n], n, ring, area, taken)
	_banners(ring, area, taken)
	_machines(ring)
	# (Its walls belong to the building.)
	StadiumMesh.solid_quad(solid, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)


func _entrance(d: Array, n: int, ring: PackedVector2Array, area: float, taken: Dictionary) -> void:
	var q: int = d[0]
	var p0 := ring[q]
	var p1 := ring[(q + 1) % ring.size()]
	var e := (p1 - p0).normalized()
	var out := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
	var c := p0 + e * float(d[1])
	var long_ := p0.distance_to(p1)
	var room := minf(float(d[1]), long_ - float(d[1]))
	if not taken.has(q):
		taken[q] = []
	taken[q].append(float(d[1]))
	var street: float = v.hall.street
	var high: float = float(v.hall.roof.eave) - street
	var f := facing(c, street, out)
	var half := clampf(room - 0.4, 1.8, 7.0 if n == 0 else 4.6)
	var top := clampf(high - 1.0, 3.6, 11.0 if n == 0 else 7.5)
	var stone := Stadium.look(v)
	var pier := S.tint(stone[2], stone[3])
	rest.at = f
	for s: float in [-1.0, 1.0]:
		var x := s * (half - 0.4)
		rest.box(x - 0.4, x + 0.4, -0.4, top, 0.0, 1.0, pier, M.ALL & ~M.BOTTOM)
		_box_solid(f, x - 0.4, x + 0.4, -0.4, 3.0, 0.0, 1.0)
	rest.box(-half, half, top - 0.6, top, 0.0, 1.15, Color(_team, S.METAL_PANEL / 255.0))
	# The ground lies a little below the floor: up to the doors over a slope.
	var w := half - 0.8
	var foot := -Stadium.LOW - 0.02
	var slope := [f * Vector3(-w, foot, 1.0), f * Vector3(w, foot, 1.0), f * Vector3(w, 0.0, -0.02), f * Vector3(-w, 0.0, -0.02)]
	rest.quad(slope[0], slope[1], slope[2], slope[3], Vector3.UP, Color(0.68, 0.67, 0.64, S.CONCRETE_FLOOR / 255.0), Vector2(-w, 1.0), Vector2(w, 1.0), Vector2(w, 0.0), Vector2(-w, 0.0))
	StadiumMesh.solid_quad(solid, slope[0], slope[1], slope[2], slope[3])
	# Glass over the doors, and a roof against the rain.
	rest.box(-half + 0.8, half - 0.8, 2.95, top - 0.6, 0.0, 0.14, PANE, M.FRONT, M.PLAIN)
	var many := maxi(2, roundi((half - 0.8) * 2.0 / 1.5))
	for k in many + 1:
		var x := lerpf(-half + 0.8, half - 0.8, float(k) / many)
		rest.box(x - 0.04, x + 0.04, 2.95, top - 0.6, 0.1, 0.22, Color(0.82, 0.83, 0.83, PLAIN), M.ALL & ~M.BACK_, M.PLAIN)
	var y := 4.4
	while y < top - 1.2:
		rest.box(-half + 0.8, half - 0.8, y - 0.04, y + 0.04, 0.1, 0.20, Color(0.82, 0.83, 0.83, PLAIN), M.FRONT | M.TOP | M.BOTTOM, M.PLAIN)
		y += 1.6
	rest.box(-half + 0.2, half - 0.2, 2.62, 2.95, 0.0, 2.7, Color(_team, S.METAL_PANEL / 255.0))
	StadiumMesh.solid_quad(solid, f * Vector3(-half, 2.95, 0), f * Vector3(half, 2.95, 0), f * Vector3(half, 2.95, 2.7), f * Vector3(-half, 2.95, 2.7))
	rest.at = Transform3D.IDENTITY
	show(WORD, f, 0.0, 2.785, 2.72, 1.3)
	var wide := minf(half * 2.0 - 2.0, (top - 3.8) * 4.0)
	if wide > 1.6:
		rest.at = f
		var mid_ := (2.95 + top - 0.6) * 0.5
		rest.box(-wide * 0.5 - 0.12, wide * 0.5 + 0.12, mid_ - wide * 0.125 - 0.12, mid_ + wide * 0.125 + 0.12, 0.14, 0.50, Color(0.13, 0.14, 0.15, PLAIN), M.ALL, M.PLAIN)
		rest.at = Transform3D.IDENTITY
		show(NAME, f, 0.0, mid_, 0.53, wide)


## Long flags on the walls between the entrances, and the name in large on the longest.
func _banners(ring: PackedVector2Array, area: float, taken: Dictionary) -> void:
	var street: float = v.hall.street
	var high: float = float(v.hall.roof.eave) - street
	if high < 6.5:
		return
	for q in ring.size():
		var p0 := ring[q]
		var p1 := ring[(q + 1) % ring.size()]
		var long_ := p0.distance_to(p1)
		if long_ < 6.0:
			continue
		var e := (p1 - p0) / long_
		var out := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
		var many := maxi(1, floori(long_ / 13.0))
		for k in many:
			var x := long_ * (k + 0.5) / many
			var c := p0 + e * x
			if InteriorBuilder._inside_other(_occ, c + out * 1.2, -1):
				continue
			if (taken.get(q, []) as Array).any(func(d): return absf(d - x) < 9.0):
				continue
			var f := facing(c, street, out)
			var tall := minf(high - 3.2, 9.0)
			var w := tall * 0.36
			var y0 := high - 1.0 - tall
			var col := _team if (q + k) % 2 == 0 else _other
			rest.at = f
			rest.box(-w * 0.5, w * 0.5, y0, y0 + tall, 0.10, 0.16, Color(col, S.F_FABRIC / 255.0))
			rest.rod(Vector3(-w * 0.5 - 0.2, y0 + tall, 0.13), Vector3(w * 0.5 + 0.2, y0 + tall, 0.13), 0.05, STEEL)
			rest.at = Transform3D.IDENTITY
			show(LOGO, f, 0.0, y0 + tall * 0.68, 0.19, w * 0.84)
			show(WORD, f, 0.0, y0 + tall * 0.30, 0.19, w * 0.92)


## Air for the many: machines on flat roofs.
func _machines(ring: PackedVector2Array) -> void:
	if not String(v.hall.roof.k) in ["flat", "mansard"]:
		return
	var z: float = v.hall.roof.ridge
	var box := Stadium.box_of(ring)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(v.key)
	var done := []
	for n in clampi(int(box.get_area() / 900.0), 3, 14):
		for tries in 12:
			var p := Vector2(rng.randf_range(box.position.x, box.end.x), rng.randf_range(box.position.y, box.end.y))
			if not Geometry2D.is_point_in_polygon(p, ring) or Mall.away(p, PackedVector2Array(ring)) > 0.0 or done.any(func(o): return p.distance_to(o) < 9.0):
				continue
			var ok := true
			for a in 8:
				ok = ok and Geometry2D.is_point_in_polygon(p + Vector2.from_angle(a * PI / 4) * (7.0 + (float(v.hall.roof.slope) if v.hall.roof.k == "mansard" else 0.0)), ring)
			if not ok:
				continue
			done.append(p)
			var f := Transform3D(Basis(Vector3.UP, -(ring[1] - ring[0]).angle()), Vector3(p.x, z, p.y))
			rest.at = f
			rest.box(-2.4, 2.4, 0.0, 0.35, -1.3, 1.3, STEEL, M.ALL & ~M.BOTTOM, M.PLAIN)
			rest.box(-2.2, 2.2, 0.35, 2.3, -1.1, 1.1, Color(0.70, 0.71, 0.70, S.METAL_PANEL / 255.0), M.ALL & ~M.BOTTOM)
			rest.box(-1.6, 0.4, 2.3, 2.6, -0.8, 0.8, Color(0.35, 0.36, 0.37, PLAIN), M.ALL & ~M.BOTTOM, M.PLAIN)
			_box_solid(f, -2.4, 2.4, 0.0, 2.3, -1.3, 1.3)
			break
	rest.at = Transform3D.IDENTITY
