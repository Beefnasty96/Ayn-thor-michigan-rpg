class_name TrimKit
extends RefCounted
## The small parts on and around houses: gutters and downspouts (Gutters), decks (YardDecks), steps to doors
## (FrontSteps) and power poles (PowerLines). Like fences (FenceKit), every part is one mesh that fence.gdshader stretches to its length and
## height, drawn as one MultiMesh per kind and piece of a tile.
## Tiles are built on worker threads: meshes() must have run on the main thread before.

enum {GUTTER, SPOUT, PLANKS, SHEET, POST, RAIL_WOOD, RAIL_METAL, STEP, POLE, ARM, KNOB, CAN, MAST, METER, BLOCK, SLAB}
const KINDS := 16
## Hidden farther away than this (meters, and half a piece of a tile).
const VIEW := [240.0, 150.0, 170.0, 240.0, 200.0, 130.0, 130.0, 150.0, 620.0, 400.0, 170.0, 420.0, 170.0, 90.0, 200.0, 170.0]
const PIECES := 4                ## a tile has 4 x 4
const UP := 1.0                  ## some parts are made this much higher: the shader draws dirt on what is at the bottom
const STRIP := 0.9               ## a strip of a deck's floor: six boards
const BOARDS := 6
const DEEP := 32.0               ## added to a part: put() says how deep it is (z)

static var _meshes: Array = []


static func meshes() -> Array:
	if _meshes.is_empty():
		for kind in KINDS:
			_meshes.append(_make(kind))
	return _meshes


static func _m(x: float) -> Vector2:
	return Vector2(0, x)


static func _make(kind: int) -> ArrayMesh:
	var s := FenceKit.Shape.new()
	var a := Vector2.ZERO
	var b := Vector2(1, 0)
	var top := Vector2(1, 0)
	s.layer = Surfaces.F_METAL
	s.part = FenceKit.RAILS
	match kind:
		GUTTER:
			# Seen along it: back, bottom, the bulge of the front, the lip, and the trough inside. z = 0 is the roof's edge.
			var line := [[-0.015, 0.0], [-0.015, -0.115], [0.070, -0.115], [0.082, -0.060], [0.120, -0.025], [0.120, 0.0], [0.108, 0.0], [0.100, -0.070], [-0.010, -0.070]]
			for q in line.size() - 1:
				var p: Array = line[q]
				var r: Array = line[q + 1]
				var nor := Vector3(0, -(r[0] - p[0]), r[1] - p[1]).normalized()
				for c: Array in [[a, p], [a, r], [b, r], [b, p]]:
					s.at(c[0], _m(UP + c[1][1]), c[1][0], nor)
				s.quad()
			s.box(a, a, _m(UP - 0.115), _m(UP), -0.015, 0.08, "l")
			s.box(b, b, _m(UP - 0.115), _m(UP), -0.015, 0.08, "r")
		SPOUT:
			s.part = FenceKit.POST
			s.box(_m(-0.038), _m(0.038), a, top, -0.028, 0.028, "flrtu")
		PLANKS:
			# Boards with dark gaps between them, and what one sees from below.
			var wide := STRIP / BOARDS
			s.layer = 0
			for q in BOARDS:
				s.box(a, b, _m(UP), _m(UP), q * wide + 0.004, (q + 1) * wide - 0.004, "t")
			s.part = FenceKit.STONE_PART
			s.layer = Surfaces.F_METAL
			s.box(a, b, _m(UP - 0.03), _m(UP - 0.03), 0.0, STRIP, "t")
			s.part = FenceKit.RAILS
			s.layer = Surfaces.F_WOOD_DARK
			s.box(a, b, _m(UP - 0.035), _m(UP - 0.035), 0.0, STRIP, "u")
		SHEET:
			s.layer = 0
			s.box(a, b, a, top, -0.02, 0.02, "fblrtu")
		POST:
			s.layer = 0
			s.part = FenceKit.POST
			s.box(_m(-0.045), _m(0.045), a, top, -0.045, 0.045, "fblrt")
		RAIL_WOOD, RAIL_METAL:
			var wood := kind == RAIL_WOOD
			s.layer = 0
			var half := 0.045 if wood else 0.022
			s.box(a, b, _m(UP + 0.93), _m(UP + 0.97), -half - 0.01, half + 0.01, "fbtu")
			s.box(a, b, _m(UP + 0.09), _m(UP + 0.15), -half * 0.6, half * 0.6, "fbtu")
			s.part = FenceKit.POST
			var thin := 0.018 if wood else 0.008
			for q in 14:
				var x := (q + 0.5) / 14.0
				s.box(Vector2(x, -thin), Vector2(x, thin), _m(UP + 0.13), _m(UP + 0.93), -thin, thin, "fblr")
		STEP:
			s.layer = 0
			s.box(a, b, a, top, 0.0, 0.29, "ftlr")
		BLOCK:
			s.layer = 0
			s.part = DEEP
			s.box(a, b, a, top, 0.0, 1.0, "flrt")
		SLAB:
			# 5 cm thick (FrontSteps.CAP).
			s.layer = 0
			s.part = DEEP
			s.box(a, b, _m(UP), _m(UP + 0.05), 0.0, 1.0, "flrtu")
		POLE:
			s.layer = Surfaces.F_WOOD_DARK
			s.part = FenceKit.POST
			var n := s.v.size()
			s.rod(a, 0.0, a, top, 0.15, 8)
			for q in range(n, s.v.size()):
				if s.v[q].y > 0.5:
					s.off[q].x *= 0.68          # thinner at the top
					s.v[q].z *= 0.68
		ARM:
			s.layer = Surfaces.F_WOOD_DARK
			s.box(a, b, _m(UP - 0.055), _m(UP + 0.055), 0.12, 0.21, "fbtulr")
		KNOB:
			s.layer = Surfaces.F_PLASTIC
			s.part = FenceKit.POST
			s.rod(a, 0.0, _m(UP), _m(UP + 0.13), 0.022, 5)
			s.rod(a, 0.0, _m(UP + 0.07), _m(UP + 0.17), 0.05, 6)
		CAN:
			s.part = FenceKit.POST
			s.rod(a, 0.42, _m(UP), _m(UP + 0.86), 0.23, 10)
			s.rod(a, 0.42, _m(UP + 0.86), _m(UP + 1.08), 0.03, 5)
			s.box(_m(-0.05), _m(0.05), _m(UP + 0.15), _m(UP + 0.7), 0.08, 0.24, "lrtu")
			s.box(_m(-0.16), _m(0.16), _m(UP), _m(UP), 0.26, 0.58, "u")
		MAST:
			s.part = FenceKit.POST
			s.rod(a, 0.0, a, top, 0.024, 6)
		METER:
			s.part = FenceKit.POST
			s.box(_m(-0.11), _m(0.11), _m(UP), _m(UP + 0.36), 0.0, 0.09, "flrtu")
			var n := s.v.size()
			s.rod(a, 0.0, _m(0.0), _m(0.07), 0.08, 9)
			for q in range(n, s.v.size()):
				# Lying: it looks out of the box.
				var p := Vector3(s.off[q].x, s.off[q].y, s.v[q].z)
				s.off[q] = Vector2(p.x, UP + 0.22 - p.z)
				s.v[q].z = 0.09 + p.y
				s.n[q] = Vector3(s.n[q].x, -s.n[q].z, s.n[q].y)
	var mesh := ArrayMesh.new()
	s.into(mesh, FenceKit.material())
	return mesh


# ------------------------------------------------------------------ putting them together

## Collects the parts of a tile, and what stops people.
class Parts:
	var list := {}                   ## Vector2i(kind, piece) -> [transforms, colours, customs]
	var solid := PackedVector3Array()
	var open := PackedVector3Array() ## railings: bullets go through, people climb over

	## A part whose x runs from a to b (also uphill), `high` tall. `side`: where its z points.
	func put(kind: int, a: Vector3, b: Vector3, high: float, side: Vector3, tint: Color, deep := 1.0) -> void:
		if (b - a).cross(Vector3.UP).dot(side) < 0.0:
			var c := a                       # or its faces would look inwards
			a = b
			b = c
		var piece := Vector2i((Vector2(a.x + b.x, a.z + b.z) * 0.5 / (1000.0 / PIECES)).floor()).clamp(Vector2i.ZERO, Vector2i.ONE * (PIECES - 1))
		var key := Vector2i(kind, piece.y * PIECES + piece.x)
		if not list.has(key):
			list[key] = [[], [], []]
		list[key][0].append(Transform3D(b - a, Vector3(0, high, 0), side, a))
		list[key][1].append(tint)
		list[key][2].append(Color((b - a).length(), high, fposmod((a.x + a.z) * 0.37, 1.0) * 3.0, deep))

	## A part at one place. `tip`: which way its height goes, if not straight up.
	func stand(kind: int, at: Vector3, high: float, side: Vector3, tint: Color, tip := Vector3.UP) -> void:
		var piece := Vector2i((Vector2(at.x, at.z) / (1000.0 / PIECES)).floor()).clamp(Vector2i.ZERO, Vector2i.ONE * (PIECES - 1))
		var key := Vector2i(kind, piece.y * PIECES + piece.x)
		if not list.has(key):
			list[key] = [[], [], []]
		list[key][0].append(Transform3D(tip.cross(side).normalized(), tip * high, side, at))
		list[key][1].append(tint)
		list[key][2].append(Color(1.0, high, fposmod((at.x + at.z) * 0.37, 1.0) * 3.0, 1.0))

	func face(to: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
		to.append_array([a, b, c, a, c, d])

	## An upright face from a to b, from `low` to `high` over their heights.
	func wall(a: Vector3, b: Vector3, low: float, high: float, thin := false) -> void:
		var quad := PackedVector3Array()
		face(quad, a + Vector3.UP * low, a + Vector3.UP * high, b + Vector3.UP * high, b + Vector3.UP * low)
		if thin:
			open.append_array(quad)
		else:
			solid.append_array(quad)

	## {"parts": [[kind, MultiMesh], ...], "solid", "open": shapes or null}
	func done() -> Dictionary:
		var out := {"parts": [], "solid": FenceKit._shape(solid), "open": FenceKit._shape(open)}
		for key: Vector2i in list:
			var l: Array = list[key]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = TrimKit._meshes[key.x]
			mm.instance_count = l[0].size()
			for k in l[0].size():
				mm.set_instance_transform(k, l[0][k])
				mm.set_instance_color(k, l[1][k])
				mm.set_instance_custom_data(k, l[2][k])
			out.parts.append([key.x, mm])
		return out


# ------------------------------------------------------------------ in the world

static var _wire: ShaderMaterial


static func wire_material() -> ShaderMaterial:
	if _wire == null:
		_wire = ShaderMaterial.new()
		_wire.shader = load("res://shaders/wire.gdshader")
	return _wire


## Adds the parts and wires of a tile to its node.
static func show(node: Node3D, trim: Dictionary) -> void:
	for part: Array in trim.get("parts", []):
		var mi := MultiMeshInstance3D.new()
		mi.name = "Trim"
		mi.multimesh = part[1]
		mi.visibility_range_end = VIEW[part[0]] + 140.0
		if not part[0] in [GUTTER, PLANKS, SHEET, POST, RAIL_WOOD, STEP, POLE, CAN, BLOCK]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mi)
	for mesh: ArrayMesh in trim.get("wires", []):
		var mi := MeshInstance3D.new()
		mi.name = "Wires"
		mi.mesh = mesh
		mi.material_override = wire_material()
		mi.visibility_range_end = PowerLines.VIEW + 180.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mi)
	for part: String in ["solid", "open"]:
		if trim.get(part) == null:
			continue
		var body := StaticBody3D.new()
		body.name = "Trim_" + part
		body.collision_layer = FenceKit.OPEN_LAYER if part == "open" else FenceKit.SOLID_LAYER
		body.collision_mask = 0
		if part == "open":
			body.add_to_group("fences")          # one can climb over a railing
		var faces := CollisionShape3D.new()
		faces.shape = trim[part]
		body.add_child(faces)
		node.add_child(body)
