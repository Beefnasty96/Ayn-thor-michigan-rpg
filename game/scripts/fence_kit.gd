class_name FenceKit
extends RefCounted
## The kinds of fences, their meshes and how runs of fence become panels. One panel of every kind is a mesh
## of 1 x 1 that the shader stretches to its length and height, so posts and boards keep their size
## (UV2: how many meters a corner is off its place). The panels of a kind are drawn as one MultiMesh per
## piece of a tile. Per panel: colour = tint and layer of the surface textures, custom = (length, height,
## meters from the start of the fence, 1 at the end of one).
## Tiles are built on worker threads: meshes() must have run on the main thread before.

## As in tools/streets.py; the last ones are only round prisons (JusticeGrounds).
enum {CHAIN, PRIVACY, PICKET, IRON, RAIL, WIRE, VINYL, WALL, STONE, HEDGE, GUARD, JERSEY, RAZOR, RAMPART}
const KINDS := 14
const LENGTH := [3.0, 2.4, 2.4, 2.4, 3.0, 3.6, 2.4, 3.0, 2.4, 2.0, 3.8, 3.0, 3.0, 6.0]
## Hidden farther away than this (meters, and half a piece of a tile).
const VIEW := [190.0, 380.0, 230.0, 200.0, 230.0, 150.0, 380.0, 420.0, 300.0, 380.0, 420.0, 420.0, 420.0, 1100.0]
## Bullets, looks and hands go through these.
const OPEN := [CHAIN, PICKET, IRON, RAIL, WIRE, RAZOR]
## Thin wood and plastic: bullets go through and lose some speed.
const BOARDS := [PRIVACY, VINYL]
const PIECES := 4                ## a tile has 4 x 4
const SOLID_LAYER := 1
const OPEN_LAYER := 16           ## collision layer (bit) of the fences in OPEN: only who walks or drives asks for it
const SINK := 0.12               ## how far panels reach into the ground
const GATE_OF := [CHAIN, PRIVACY, PICKET, IRON, RAIL, WIRE, VINYL, IRON, IRON, IRON, RAIL, RAIL, CHAIN, IRON]

static var _panels: Array = []
static var _gates: Array = []


static func meshes() -> Array:
	if _panels.is_empty():
		for kind in KINDS:
			_panels.append(_panel(kind, false))
			_gates.append(_panel(kind, true) if kind in GATE_OF else null)
	return _panels


static func gate_mesh(kind: int) -> Mesh:
	return _gates[GATE_OF[kind]]


# ------------------------------------------------------------------ the meshes

const POST := 1                  ## parts, see fence.gdshader
const RAILS := 2
const STONE_PART := 3
const SHEET := 5
const LAST := 16                 ## added: only at the end of a fence

class Shape:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var off := PackedVector2Array()
	var idx := PackedInt32Array()
	var layer := 0.0
	var part := 0.0

	## x and y: x is a share of the length plus meters, so are the heights.
	func at(x: Vector2, y: Vector2, z: float, nor: Vector3) -> void:
		v.append(Vector3(x.x, y.x, z))
		off.append(Vector2(x.y, y.y))
		n.append(nor)
		uv.append(Vector2(layer, part))

	func quad() -> void:
		var a := v.size() - 4
		idx.append_array([a, a + 1, a + 2, a, a + 2, a + 3])

	## A box, `faces`: which sides are there (f front, b back, l left, r right, t top).
	func box(x0: Vector2, x1: Vector2, y0: Vector2, y1: Vector2, z0: float, z1: float, faces := "fblrt") -> void:
		if "f" in faces:
			for c: Array in [[x0, y0], [x0, y1], [x1, y1], [x1, y0]]:
				at(c[0], c[1], z1, Vector3(0, 0, 1))
			quad()
		if "b" in faces:
			for c: Array in [[x1, y0], [x1, y1], [x0, y1], [x0, y0]]:
				at(c[0], c[1], z0, Vector3(0, 0, -1))
			quad()
		if "l" in faces:
			for c: Array in [[z0, y0], [z0, y1], [z1, y1], [z1, y0]]:
				at(x0, c[1], c[0], Vector3(-1, 0, 0))
			quad()
		if "r" in faces:
			for c: Array in [[z1, y0], [z1, y1], [z0, y1], [z0, y0]]:
				at(x1, c[1], c[0], Vector3(1, 0, 0))
			quad()
		if "t" in faces:
			for c: Array in [[x0, z0], [x1, z0], [x1, z1], [x0, z1]]:
				at(c[0], y1, c[1], Vector3(0, 1, 0))
			quad()
		if "u" in faces:
			for c: Array in [[x0, z1], [x1, z1], [x1, z0], [x0, z0]]:
				at(c[0], y0, c[1], Vector3(0, -1, 0))
			quad()

	## An upright rod with `sides` sides around (x, z).
	func rod(x: Vector2, z: float, y0: Vector2, y1: Vector2, r: float, sides: int) -> void:
		var a := v.size()
		for k in sides + 1:
			var w := TAU * k / sides
			var d := Vector3(cos(w), 0, sin(w))
			at(x + Vector2(0, d.x * r), y0, z + d.z * r, d)
			at(x + Vector2(0, d.x * r), y1, z + d.z * r, d)
		for k in sides:
			var i := a + k * 2
			idx.append_array([i, i + 3, i + 1, i, i + 2, i + 3])
		var top := v.size()
		at(x, y1 + Vector2(0, r * 0.6), z, Vector3.UP)
		for k in sides:
			idx.append_array([top, a + k * 2 + 1, a + k * 2 + 3])

	## A bar along the fence at height y.
	func bar(x0: Vector2, x1: Vector2, y: Vector2, z: float, r: float, sides: int) -> void:
		var a := v.size()
		for k in sides + 1:
			var w := TAU * (k + 0.5) / sides
			var d := Vector3(0, sin(w), cos(w))
			at(x0, y + Vector2(0, d.y * r), z + d.z * r, d)
			at(x1, y + Vector2(0, d.y * r), z + d.z * r, d)
		for k in sides:
			var i := a + k * 2
			idx.append_array([i, i + 2, i + 3, i, i + 3, i + 1])

	## A coil of razor wire along the fence: a tube whose UV is the way round it (fence_mesh.gdshader draws the loops).
	func coil(y: Vector2, z: float, r: float, sides: int) -> void:
		var a := v.size()
		part = 3.0
		for k in sides + 1:
			var w := TAU * k / sides
			var d := Vector3(0, sin(w), cos(w))
			layer = float(k) / sides
			at(Vector2.ZERO, y + Vector2(0, d.y * r), z + d.z * r, d)
			at(Vector2(1, 0), y + Vector2(0, d.y * r), z + d.z * r, d)
		for k in sides:
			var i := a + k * 2
			idx.append_array([i, i + 2, i + 3, i, i + 3, i + 1])
		part = 0.0
		layer = 0.0

	func into(mesh: ArrayMesh, mat: Material) -> void:
		if idx.is_empty():
			return
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = off
		arr[Mesh.ARRAY_INDEX] = idx
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(mesh.get_surface_count() - 1, mat)


static func _m(x: float) -> Vector2:
	return Vector2(0, x)


static func _panel(kind: int, gate: bool) -> ArrayMesh:
	if kind == HEDGE:
		return PlantKit.hedge_panel()      # leaves, by plant.gdshader
	var mesh := ArrayMesh.new()
	var s := Shape.new()             # the solid parts
	var g := Shape.new()             # what one sees through
	var a := Vector2.ZERO            # the ends ...
	var b := Vector2(1, 0)
	var low := _m(-SINK)             # ... and heights
	var top := Vector2(1, 0)
	if gate:
		a = _m(0.03)
		b = Vector2(1, -0.03)
		low = _m(0.06)
	var posts := func(half: float, zc: float, over: float, sides: int, layer: int) -> void:
		if gate:
			return
		s.layer = layer
		for end in 2:
			s.part = POST + (LAST if end == 1 else 0)
			var x := Vector2(end, 0)
			if sides == 4:
				s.box(x + _m(-half), x + _m(half), _m(-0.3), top + _m(over), zc - half, zc + half)
			else:
				s.rod(x, zc, _m(-0.3), top + _m(over), half, sides)
	match kind:
		CHAIN, IRON, WIRE:
			var steel := Surfaces.F_METAL
			var tube := 0.021 if kind == CHAIN else 0.016
			if kind == CHAIN:
				posts.call(0.03, 0.0, 0.03, 6, steel)
			elif kind == IRON:
				posts.call(0.032, 0.0, 0.05, 4, steel)
			else:
				posts.call(0.024, 0.0, 0.06, 4, steel)
			s.layer = steel
			s.part = RAILS
			if kind == CHAIN:
				s.bar(a, b, top + _m(-0.02), 0.0, tube, 4)
			elif kind == IRON:
				for y: Vector2 in [_m(0.14), top + _m(-0.32), top + _m(-0.14)]:
					s.box(a, b, y + _m(-0.016), y + _m(0.016), -0.013, 0.013, "fbtu")
			if gate:
				s.part = POST
				for x: Vector2 in [a, b]:
					s.rod(x, 0.0, low, top, tube, 4 if kind == IRON else 5)
				s.part = RAILS
				if kind != IRON:
					s.bar(a, b, low, 0.0, tube, 4)
					s.bar(a, b, top + _m(-0.02), 0.0, tube, 4)
				if kind == WIRE:
					for y: float in [0.3, 0.52, 0.75]:
						s.bar(a, b, Vector2(y, 0), 0.0, tube, 4)
				# The latch.
				s.part = STONE_PART
				s.box(Vector2(1, -0.10), Vector2(1, 0.03), Vector2(0.62, -0.03), Vector2(0.62, 0.03), -0.035, 0.035)
			if not (gate and kind == WIRE):
				for c: Array in [[a, low], [a, top], [b, top], [b, low]]:
					g.at(c[0], c[1], 0.0, Vector3(0, 0, 1))
				g.quad()
		RAZOR:
			posts.call(0.045, 0.0, 0.05, 6, Surfaces.F_METAL)
			s.layer = Surfaces.F_METAL
			s.part = RAILS
			s.bar(a, b, top + _m(-0.02), 0.0, 0.024, 4)
			for c: Array in [[a, low], [a, top], [b, top], [b, low]]:
				g.at(c[0], c[1], 0.0, Vector3(0, 0, 1))
			g.quad()
			# Coils on top, half way up and on the ground.
			g.coil(top + _m(0.26), 0.0, 0.32, 8)
			g.coil(_m(0.30), 0.0, 0.36, 8)
		RAMPART:
			# The wall of an old prison: a foot, buttresses, and a coping.
			s.part = 0.0
			s.box(a, b, _m(-0.6), top + _m(-0.10), -0.30, 0.30, "fb")
			s.box(a, b, _m(-0.6), _m(0.9), -0.42, 0.42, "fbt")
			for end in 2:
				s.part = LAST if end == 1 else 0
				s.box(Vector2(end, -0.42), Vector2(end, 0.42), _m(-0.6), top + _m(-0.10), -0.46, 0.46, "fblr")
				s.part += STONE_PART
				s.layer = Surfaces.CONCRETE_OLD
				s.box(Vector2(end, -0.50), Vector2(end, 0.50), top + _m(-0.10), top + _m(0.22), -0.54, 0.54, "fblrtu")
				s.layer = 0
			s.part = STONE_PART
			s.layer = Surfaces.CONCRETE_OLD
			s.box(a, b, top + _m(-0.10), top + _m(0.08), -0.40, 0.40, "fbtu")
		PRIVACY, VINYL:
			var wood := kind == PRIVACY
			var layer := 0 if wood else Surfaces.F_PLASTIC
			var half := 0.012 if wood else 0.022
			if wood:
				posts.call(0.045, -0.058, -0.02, 4, Surfaces.F_WOOD)
			else:
				posts.call(0.064, 0.0, 0.05, 4, Surfaces.F_PLASTIC)
			s.layer = layer
			s.part = SHEET
			s.box(a, b, low, top, -half, half, "fbt" + ("lr" if gate else ""))
			s.layer = Surfaces.F_WOOD if wood else Surfaces.F_PLASTIC
			s.part = RAILS
			if wood:
				for y: Vector2 in [_m(0.28), Vector2(0.5, 0), top + _m(-0.25)]:
					s.box(a, b, y + _m(-0.045), y + _m(0.045), -0.05, -half, "btu")
			else:
				for y: Vector2 in [low + _m(0.14), top + _m(-0.07)]:
					s.box(a, b, y + _m(-0.07), y + _m(0.07), -0.038, 0.038, "fbtu")
			if gate:
				_gate_iron(s, top, half)
		PICKET:
			posts.call(0.045, -0.05, 0.06, 4, Surfaces.F_WOOD)
			s.layer = Surfaces.F_WOOD
			s.part = RAILS
			for y: Vector2 in [_m(0.22), top + _m(-0.2)]:
				s.box(a, b, y + _m(-0.035), y + _m(0.035), -0.045, -0.009, "btfu")
			s.part = POST
			for k in 16:
				var x := (k + 0.5) / 16.0
				if gate and k % 2 == 1:
					continue
				var w := 0.044 if not gate else 0.036
				for f in 2:
					var z := 0.009 if f == 0 else -0.009
					var nor := Vector3(0, 0, 1 if f == 0 else -1)
					var i := s.v.size()
					s.at(Vector2(x, -w), low + _m(0.17 if not gate else 0.0), z, nor)
					s.at(Vector2(x, -w), top + _m(-0.05), z, nor)
					s.at(Vector2(x, 0), top, z, nor)
					s.at(Vector2(x, w), top + _m(-0.05), z, nor)
					s.at(Vector2(x, w), low + _m(0.17 if not gate else 0.0), z, nor)
					var order := [0, 1, 2, 0, 2, 3, 0, 3, 4]
					if f == 1:
						order.reverse()
					for e: int in order:
						s.idx.append(i + e)
			if gate:
				_gate_iron(s, top, 0.009)
		RAIL:
			posts.call(0.065, 0.0, 0.0, 5, Surfaces.F_WOOD_DARK)
			s.layer = Surfaces.F_WOOD_DARK
			s.part = RAILS
			for k in 3:
				var y := Vector2(0.24 + 0.30 * k, 0)
				s.bar(a if gate else a + _m(-0.06), b if gate else b + _m(0.06), y, 0.012 * (k - 1), 0.05 - 0.004 * k, 5)
			if gate:
				s.part = POST
				for x: Vector2 in [a + _m(0.03), b + _m(-0.03)]:
					s.box(x + _m(-0.045), x + _m(0.045), _m(0.1), Vector2(0.92, 0), -0.06, 0.06)
				_gate_iron(s, top, 0.05)
		WALL, STONE:
			var half := 0.1 if kind == WALL else 0.2
			s.part = 0.0
			s.box(a, b, _m(-0.3), top + _m(-0.06 if kind == WALL else 0.0), -half, half, "fbt")
			for end in 2:
				s.part = LAST if end == 1 else 0
				if kind == WALL:
					s.box(Vector2(end, -0.16), Vector2(end, 0.16), _m(-0.3), top + _m(0.06), -0.16, 0.16, "fblr")
					s.part += STONE_PART
					s.layer = Surfaces.CONCRETE_OLD
					s.box(Vector2(end, -0.19), Vector2(end, 0.19), top + _m(0.06), top + _m(0.13), -0.19, 0.19, "fblrtu")
					s.layer = 0
				else:
					s.box(Vector2(end, -0.02), Vector2(end, 0.02), _m(-0.3), top + _m(-0.01), -half, half, "l" if end == 0 else "r")
			if kind == WALL:
				s.part = STONE_PART
				s.layer = Surfaces.CONCRETE_OLD
				s.box(a, b, top + _m(-0.06), top, -half - 0.025, half + 0.025, "fbtu")
		GUARD:
			s.layer = Surfaces.GALVANIZED
			s.part = POST
			s.box(_m(-0.05), _m(0.05), _m(-0.3), top + _m(-0.02), -0.16, -0.03, "fblrt")
			s.part = RAILS
			# The W of the beam.
			var w := [[0.0, -0.31], [0.055, -0.25], [0.055, -0.20], [0.0, -0.155], [0.055, -0.11], [0.055, -0.06], [0.0, 0.0]]
			for q in w.size() - 1:
				var z0: float = w[q][0]
				var z1: float = w[q + 1][0]
				var y0 := top + _m(w[q][1])
				var y1 := top + _m(w[q + 1][1])
				var nor := Vector3(0, -(z1 - z0), y1.y - y0.y).normalized()
				for f in 2:
					var d := nor if f == 0 else -nor
					for c: Array in [[a, y0, z0], [a, y1, z1], [b, y1, z1], [b, y0, z0]] if f == 0 else [[b, y0, z0], [b, y1, z1], [a, y1, z1], [a, y0, z0]]:
						s.at(c[0], c[1], c[2], d)
					s.quad()
		JERSEY:
			s.layer = Surfaces.CONCRETE_OLD
			s.part = STONE_PART
			var w := [[0.30, -0.3], [0.30, 0.075], [0.17, 0.30], [0.08, -1.0]]
			for q in w.size() - 1:
				var y0 := _m(w[q][1])
				var y1 := _m(w[q + 1][1]) if w[q + 1][1] > 0.0 else top
				for f: float in [1.0, -1.0]:
					var z0: float = w[q][0] * f
					var z1: float = w[q + 1][0] * f
					var nor := Vector3(0, absf(z0 - z1), f * (0.4 if q > 0 else 1.0)).normalized()
					for c: Array in [[a, y0, z0], [a, y1, z1], [b, y1, z1], [b, y0, z0]] if f > 0.0 else [[b, y0, z0], [b, y1, z1], [a, y1, z1], [a, y0, z0]]:
						s.at(c[0], c[1], c[2], nor)
					s.quad()
			s.box(a, b, top, top, -0.08, 0.08, "t")
			for end in 2:
				s.part = STONE_PART + (LAST if end == 1 else 0)
				s.box(Vector2(end, 0), Vector2(end, 0), _m(-0.3), top, -0.13, 0.13, "l" if end == 0 else "r")
	s.into(mesh, material())
	g.into(mesh, _mesh_material(kind))
	return mesh


## The slanted board, hinges and latch of a wooden gate.
static func _gate_iron(s: Shape, top: Vector2, half: float) -> void:
	s.part = STONE_PART
	s.layer = Surfaces.F_METAL
	for y: Vector2 in [_m(0.30), top + _m(-0.27)]:
		s.box(_m(-0.02), _m(0.30), y + _m(-0.02), y + _m(0.02), half, half + 0.012, "fbrtu")
	s.box(Vector2(1, -0.12), Vector2(1, 0.03), Vector2(0.6, -0.03), Vector2(0.6, 0.03), -half - 0.04, half + 0.03)


static var _material: ShaderMaterial
static var _sheets := {}


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://shaders/fence.gdshader")
		_material.set_shader_parameter("surface_color", preload("res://textures/surfaces_color.webp"))
	return _material


static func _mesh_material(kind: int) -> ShaderMaterial:
	if not _sheets.has(kind):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/fence_mesh.gdshader")
		m.set_shader_parameter("pattern", {CHAIN: 0, RAZOR: 0, IRON: 1, WIRE: 2}.get(kind, 0))
		_sheets[kind] = m
	return _sheets[kind]


# ------------------------------------------------------------------ from runs to panels

## Turns runs of fence into panels: runs are [{"kind", "high", "tint": Color (alpha: layer / 255), "pts"}],
## gates [{"kind", "high", "tint", "a", "b", "id", "side"}] (hinge at a; they open towards `side`, 1 or -1, of a to b).
## {"panels": [[kind, MultiMesh], ...], "gates": [... with "mm", "index"], "solid", "boards", "open": shapes or null,
## "gate_cells": 32 m cell -> gates}.
static func build(runs: Array, gates: Array, t: Dictionary) -> Dictionary:
	var parts := {}                  # Vector2i(kind, piece) -> [transforms, colours, customs]
	var cells := {}
	var walls := [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]      # massive, boards, see-through
	for run: Dictionary in runs:
		var kind: int = run.kind
		var high: float = run.high
		var pts: PackedVector2Array = run.pts
		var tint: Color = run.tint
		var wall := 2 if kind in OPEN else 1 if kind in BOARDS else 0
		var faces: PackedVector3Array = walls[wall]
		var start := 0.0
		var thick: float = {HEDGE: 0.32, STONE: 0.2, RAMPART: 0.30}.get(kind, 0.0)
		for q in pts.size() - 1:
			var a := pts[q]
			var b := pts[q + 1]
			var long := a.distance_to(b)
			if long < 0.12:
				continue
			if thick > 0.0:
				# Fill the corners.
				var d := (b - a) / long * thick
				if q > 0:
					a -= d
				if q < pts.size() - 2:
					b += d
				long = a.distance_to(b)
			var n := maxi(1, roundi(long / LENGTH[kind]))
			for e in ceili(long / 1.2):
				cells[cell(a.lerp(b, minf(e * 1.2 / long, 1.0)))] = true
			var z0 := MapTileBuilder.height_at(t, a.x, a.y)
			# Collision: one face as long as the ground runs straight.
			var from := a
			var from_z := z0
			var last_z := z0
			var last := a
			for k in n:
				var p := a.lerp(b, float(k) / n)
				var p1 := a.lerp(b, float(k + 1) / n)
				var z1 := MapTileBuilder.height_at(t, p1.x, p1.y)
				_put(parts, kind, p, p1, z0, z1, high, tint, start + long * k / n, k == n - 1 and (thick > 0.0 or q == pts.size() - 2))
				if k > 0:
					var f := (float(k) - from.distance_to(a) / long * n) / (float(k + 1) - from.distance_to(a) / long * n)
					if absf(lerpf(from_z, z1, f) - last_z) > 0.06:
						_face(faces, from, last, from_z, last_z, high)
						from = last
						from_z = last_z
				last = p1
				last_z = z1
				z0 = z1
			_face(faces, from, b, from_z, last_z, high)
			start += long
		walls[wall] = faces
	var out := {"panels": [], "gates": gates, "gate_cells": {}, "solid": _shape(walls[0]), "boards": _shape(walls[1]), "open": _shape(walls[2])}
	for g: Dictionary in gates:
		var a: Vector2 = g.a
		g["base"] = Vector3(a.x, minf(MapTileBuilder.height_at(t, a.x, a.y), MapTileBuilder.height_at(t, g.b.x, g.b.y)), a.y)
		g["rise"] = maxf(MapTileBuilder.height_at(t, a.x, a.y), MapTileBuilder.height_at(t, g.b.x, g.b.y)) - g.base.y
		var there := Vector2i((a / 32.0).floor())
		out.gate_cells[there] = out.gate_cells.get(there, []) + [g]
		var key := Vector2i(int(GATE_OF[g.kind]) + 100, _piece(a))
		if not parts.has(key):
			parts[key] = [[], [], []]
		g["part"] = key
		g["index"] = parts[key][0].size()
		parts[key][0].append(gate_place(g, 0.0))
		parts[key][1].append(g.tint)
		parts[key][2].append(Color(g.a.distance_to(g.b), g.high, 0.0, 0.0))
	t["fence_cells"] = cells
	for key: Vector2i in parts:
		var list: Array = parts[key]
		var gate := key.x >= 100
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = _gates[key.x - 100] if gate else _panels[key.x]
		mm.instance_count = list[0].size()
		for k in list[0].size():
			mm.set_instance_transform(k, list[0][k])
			mm.set_instance_color(k, list[1][k])
			mm.set_instance_custom_data(k, list[2][k])
		out.panels.append([key.x % 100, mm])
		if gate:
			for g: Dictionary in gates:
				if g.part == key:
					g["mm"] = mm
	return out


## Places with a fence, so that no trees stand in them.
static func cell(p: Vector2) -> Vector2i:
	return Vector2i((p / 1.4).floor())


static func _piece(p: Vector2) -> int:
	return clampi(int(p.y / 1000.0 * PIECES), 0, PIECES - 1) * PIECES + clampi(int(p.x / 1000.0 * PIECES), 0, PIECES - 1)


static func _put(parts: Dictionary, kind: int, a: Vector2, b: Vector2, za: float, zb: float, high: float, tint: Color, start: float, last: bool) -> void:
	var key := Vector2i(kind, _piece((a + b) * 0.5))
	if not parts.has(key):
		parts[key] = [[], [], []]
	var d := b - a
	var n := Vector2(-d.y, d.x).normalized()
	parts[key][0].append(Transform3D(Vector3(d.x, zb - za, d.y), Vector3(0, high, 0), Vector3(n.x, 0, n.y), Vector3(a.x, za, a.y)))
	parts[key][1].append(tint)
	parts[key][2].append(Color(d.length(), high, fposmod(start, 60.0), 1.0 if last else 0.0))


## Where a gate is when it is `open` (0 to 1).
static func gate_place(g: Dictionary, open: float) -> Transform3D:
	var d: Vector2 = g.b - g.a
	d = d.rotated(open * 1.75 * float(g.side))
	var n := Vector2(-d.y, d.x).normalized()
	var h: float = g.high
	return Transform3D(Vector3(d.x, 0, d.y), Vector3(0, h, 0), Vector3(n.x, 0, n.y), g.base + Vector3(0, float(g.rise) * 0.5, 0))


static func _face(faces: PackedVector3Array, a: Vector2, b: Vector2, za: float, zb: float, high: float) -> void:
	if a.distance_squared_to(b) < 0.01:
		return
	var p0 := Vector3(a.x, za - 0.4, a.y)
	var p1 := Vector3(b.x, zb - 0.4, b.y)
	var u0 := Vector3(a.x, za + high, a.y)
	var u1 := Vector3(b.x, zb + high, b.y)
	faces.append_array([p0, u0, u1, p0, u1, p1])


static func _shape(faces: PackedVector3Array) -> ConcavePolygonShape3D:
	if faces.is_empty():
		return null
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(faces)
	return cut_up(s, faces)


const CUT := 125.0                   ## meters: pieces of a large shape
const LARGE := 6000                  ## corners

## A large shape also gets its pieces, as "cut": physics sorts all the faces of a shape at once when it comes into the world, which for the
## walls of a town takes 50 ms. Pieces can come one after the other (WorldStreamer._bring_in()).
static func cut_up(s: ConcavePolygonShape3D, faces: PackedVector3Array) -> ConcavePolygonShape3D:
	if faces.size() < LARGE:
		return s
	var own := {}
	for q in range(0, faces.size(), 3):
		var c := Vector2i(int(faces[q].x / CUT), int(faces[q].z / CUT))
		if not own.has(c):
			own[c] = PackedInt32Array()
		own[c].append(q)                  # (through "as" it would go into a copy)
	var out: Array[ConcavePolygonShape3D] = []
	for c: Vector2i in own:
		var few := PackedVector3Array()
		var from: PackedInt32Array = own[c]
		few.resize(from.size() * 3)
		for i in from.size():
			for e in 3:
				few[i * 3 + e] = faces[from[i] + e]
		var p := ConcavePolygonShape3D.new()
		p.backface_collision = s.backface_collision
		p.set_faces(few)
		out.append(p)
	s.set_meta("cut", out)
	return s


const FINE := 700                    ## faces in a piece of what is solid inside a building

## The same for the inside of one building, where the pieces have to be small (a building comes in while somebody stands in front of it):
## at most FINE faces each, which lie together, floor by floor. As "cut" too.
static func cut_fine(s: ConcavePolygonShape3D) -> void:
	if s == null or s.has_meta("cut"):
		return
	var faces := s.get_faces()
	var n := faces.size() / 3
	if n <= FINE * 3 / 2:
		return
	var low := faces[0]
	for q in range(0, faces.size(), 3):
		low = low.min(faces[q])
	var order := PackedInt64Array()      # floor, then a square of six meters, then the face's number
	order.resize(n)
	for f in n:
		var c := faces[f * 3] - low
		order[f] = (mini(int(c.y / 3.0), 1023) << 44) | (mini(int(c.x / 6.0), 4095) << 32) | (mini(int(c.z / 6.0), 4095) << 20) | f
	order.sort()
	var count := ceili(n / float(FINE))
	var out: Array[ConcavePolygonShape3D] = []
	for i in count:
		var from := n * i / count
		var to := n * (i + 1) / count
		var few := PackedVector3Array()
		few.resize((to - from) * 3)
		for j in range(from, to):
			var q := int(order[j] & 0xfffff) * 3
			few[(j - from) * 3] = faces[q]
			few[(j - from) * 3 + 1] = faces[q + 1]
			few[(j - from) * 3 + 2] = faces[q + 2]
		var p := ConcavePolygonShape3D.new()
		p.backface_collision = s.backface_collision
		p.set_faces(few)
		out.append(p)
	s.set_meta("cut", out)
