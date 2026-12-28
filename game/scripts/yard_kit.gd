class_name YardKit
extends RefCounted
## What stands in front yards (FrontYards puts it there): mailboxes, trash carts, hydrants, lamps, flags, benches, lawn
## ornaments, clipped shrubs and flowers. Every kind is one low poly mesh, drawn as one MultiMesh per kind and piece of a tile.
## They look towards +z. Tiles are built on worker threads: meshes() must have run on the main thread before.

enum {MAILBOX, BRICK_MAILBOX, CART, BIN, HYDRANT, LAMP, PATH_LIGHT, FLAGPOLE, FLAG, GNOME, FLAMINGO, GOOSE, BIRDBATH, ORB, BENCH, CHAIR, TRICYCLE,
	BALL, HOOP, FOR_SALE, YARD_SIGN, BARROW, HOSE, BOULDER, STONE, WELL, WHEEL, TANK, WOODPILE, COOLER, POT, BUSH, BOX, CONE, HOSTA, FLOWERS, TALL_GRASS, EDGE,
	WEED, DANDELION}
const KINDS := 40
## Hidden farther away than this (meters, and half a piece of a tile), and whether they cast shadows.
const VIEW := [120.0, 130.0, 110.0, 80.0, 110.0, 160.0, 45.0, 260.0, 130.0, 50.0, 60.0, 50.0, 70.0, 50.0, 90.0, 80.0, 60.0,
	45.0, 170.0, 110.0, 80.0, 70.0, 45.0, 90.0, 38.0, 130.0, 80.0, 200.0, 110.0, 90.0, 60.0, 110.0, 110.0, 130.0, 50.0, 60.0, 70.0, 60.0,
	26.0, 26.0]
const SHADOW := [MAILBOX, BRICK_MAILBOX, CART, LAMP, FLAGPOLE, BENCH, CHAIR, HOOP, FOR_SALE, WELL, TANK, WOODPILE, COOLER, BUSH, BOX, CONE, HYDRANT, WHEEL]
const PIECES := 8                ## a tile has 8 x 8
const TILE := 1000.0
## What stops people: half its width, its height, half its depth.
const SOLID := {MAILBOX: Vector3(0.08, 1.2, 0.22), BRICK_MAILBOX: Vector3(0.27, 1.45, 0.27), CART: Vector3(0.29, 1.08, 0.34), BIN: Vector3(0.2, 0.36, 0.3),
	HYDRANT: Vector3(0.14, 0.78, 0.14), LAMP: Vector3(0.09, 2.2, 0.09), FLAGPOLE: Vector3(0.07, 3.0, 0.07), BIRDBATH: Vector3(0.2, 0.8, 0.2),
	BENCH: Vector3(0.72, 0.46, 0.26), CHAIR: Vector3(0.34, 0.42, 0.36), HOOP: Vector3(0.1, 2.6, 0.1), FOR_SALE: Vector3(0.08, 1.8, 0.08),
	BOULDER: Vector3(0.42, 0.5, 0.36), WELL: Vector3(0.62, 1.0, 0.62), WHEEL: Vector3(0.6, 1.1, 0.08), TANK: Vector3(1.5, 1.35, 0.5),
	WOODPILE: Vector3(1.2, 1.0, 0.25), COOLER: Vector3(0.38, 0.8, 0.38), POT: Vector3(0.17, 0.4, 0.17), BARROW: Vector3(0.3, 0.5, 0.6),
	BUSH: Vector3(0.3, 0.6, 0.3), BOX: Vector3(0.34, 0.7, 0.34), CONE: Vector3(0.3, 1.3, 0.3)}

static var _meshes: Array = []
static var _material: ShaderMaterial


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://shaders/yard.gdshader")
	return _material


static func meshes() -> Array:
	if _meshes.is_empty():
		for kind in KINDS:
			_meshes.append(_make(kind))
	return _meshes


# ------------------------------------------------------------------ making the models

## Flat faces, each in one colour. The colour's alpha says how much of the tint of the single thing it takes.
class Maker:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var col := Color.WHITE
	var leaf := 0.0                  ## 1: leaves, the shader breaks it up
	var sway := 0.0                  ## meters it moves in the wind at 1 m above its foot

	func tint(shade := 1.0) -> Maker:
		col = Color(shade, shade, shade, 1.0)
		return self

	func paint(r: float, g: float, b: float) -> Maker:
		col = Color(r, g, b, 0.0)
		return self

	## A flat face. It looks away from `mid`.
	func face(p: Array, mid: Vector3) -> void:
		var nor := ((p[1] - p[0]) as Vector3).cross(p[2] - p[0]).normalized()
		var at := Vector3.ZERO
		for q: Vector3 in p:
			at += q
		at /= p.size()
		if nor.dot(at - mid) < 0.0:
			nor = -nor
			p = p.duplicate()
			p.reverse()
		for k in range(1, p.size() - 1):
			for q: Vector3 in [p[0], p[k + 1], p[k]]:
				v.append(q)
				n.append(nor)
				c.append(col)
				uv.append(Vector2(leaf, sway * maxf(q.y, 0.0)))

	## Something thin that is seen from both sides.
	func sheet(p: Array) -> void:
		var nor := ((p[1] - p[0]) as Vector3).cross(p[2] - p[0]).normalized()
		face(p, p[0] + nor)
		face(p, p[0] - nor)

	## A box from `lo` to `up`. `top`: how much smaller it is above.
	func box(lo: Vector3, up: Vector3, top := 1.0, turn := Basis.IDENTITY, at := Vector3.ZERO) -> void:
		var mid := (lo + up) * 0.5
		var q := []
		for y: float in [lo.y, up.y]:
			var f := top if y == up.y else 1.0
			for e: Vector2 in [Vector2(lo.x, lo.z), Vector2(up.x, lo.z), Vector2(up.x, up.z), Vector2(lo.x, up.z)]:
				q.append(turn * Vector3(mid.x + (e.x - mid.x) * f, y, mid.z + (e.y - mid.z) * f) + at)
		var m := turn * mid + at
		for k: Array in [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]:
			face([q[k[0]], q[k[1]], q[k[2]], q[k[3]]], m)

	## A tube or cone from a to b.
	func tube(a: Vector3, b: Vector3, ra: float, rb: float, sides: int, caps := true) -> void:
		var d := (b - a).normalized()
		var x := d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.UP).normalized()
		var y := d.cross(x)
		var mid := (a + b) * 0.5
		var low := []
		var high := []
		for k in sides:
			var w := TAU * (k + 0.5) / sides
			var o := x * cos(w) + y * sin(w)
			low.append(a + o * ra)
			high.append(b + o * rb)
		for k in sides:
			var e := (k + 1) % sides
			if rb < 0.001:
				face([low[k], low[e], b], mid)
			elif ra < 0.001:
				face([a, high[e], high[k]], mid)
			else:
				face([low[k], low[e], high[e], high[k]], mid)
		if caps and rb > 0.001:
			face(high, mid)
		if caps and ra > 0.001:
			face(low, mid)

	## A turned shape around an upright axis: pairs of radius and height from the bottom up.
	func turned(at: Vector3, line: Array, sides: int) -> void:
		for q in line.size() - 1:
			var a: Vector2 = line[q]
			var b: Vector2 = line[q + 1]
			for k in sides:
				var w0 := TAU * k / sides
				var w1 := TAU * (k + 1) / sides
				var p := []
				if a.x > 0.001:
					p.append(at + Vector3(cos(w0) * a.x, a.y, sin(w0) * a.x))
					p.append(at + Vector3(cos(w1) * a.x, a.y, sin(w1) * a.x))
				else:
					p.append(at + Vector3(0, a.y, 0))
				if b.x > 0.001:
					p.append(at + Vector3(cos(w1) * b.x, b.y, sin(w1) * b.x))
					p.append(at + Vector3(cos(w0) * b.x, b.y, sin(w0) * b.x))
				else:
					p.append(at + Vector3(0, b.y, 0))
				# Away from the axis, or from the middle of the ring where it is flat.
				var w := (w0 + w1) * 0.5
				var out := Vector3(cos(w), 0, sin(w))
				var slope := Vector2(b.y - a.y, a.x - b.x).normalized()
				var want := out * slope.x + Vector3.UP * slope.y
				var m := Vector3.ZERO
				for e: Vector3 in p:
					m += e
				face(p, m / p.size() - want)

	## A lump with flat faces. rough: how uneven.
	func ball(at: Vector3, r: Vector3, rings: int, sides: int, rough := 0.0, own := 1) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = own
		var rows := []
		for q in rings + 1:
			var a := PI * q / rings
			var row := []
			for k in sides:
				var w := TAU * (k + 0.5 * (q % 2)) / sides
				var f := 1.0 + (rng.randf() - 0.5) * 2.0 * rough
				row.append(at + Vector3(sin(a) * cos(w), -cos(a), sin(a) * sin(w)) * r * f)
				if q == 0 or q == rings:
					break
			rows.append(row)
		for q in rings:
			for k in sides:
				var e := (k + 1) % sides
				if q == 0:
					face([rows[0][0], rows[1][k], rows[1][e]], at)
				elif q == rings - 1:
					face([rows[q][k], rows[q][e], rows[rings][0]], at)
				elif q % 2 == 0:
					face([rows[q][k], rows[q][e], rows[q + 1][k]], at)
					face([rows[q][e], rows[q + 1][e], rows[q + 1][k]], at)
				else:
					face([rows[q][k], rows[q][e], rows[q + 1][e]], at)
					face([rows[q][k], rows[q + 1][e], rows[q + 1][k]], at)

	## A leaf that hangs over: from its root out and up, then down to its tip.
	func blade(root: Vector3, way: Vector3, long: float, rise: float, droop: float, wide: float) -> void:
		var side := Vector3(-way.z, 0, way.x) * wide * 0.5
		var mid := root + way * long * 0.55 + Vector3.UP * rise
		var tip := root + way * long + Vector3.UP * (rise - droop)
		sheet([root, mid + side, mid - side])
		sheet([mid - side, mid + side, tip])

	## Letters of 3 x 5 squares, both ways round. at: the middle, s: the size of a square.
	func text(words: String, at: Vector3, s: float) -> void:
		var wide := (words.length() * 4 - 1) * s
		for side: float in [1.0, -1.0]:
			for k in words.length():
				var glyph: Array = LETTERS.get(words[k], [0, 0, 0, 0, 0])
				for r in 5:
					var row: int = glyph[r]
					var x := 0
					while x < 3:
						if not (row >> (2 - x)) & 1:
							x += 1
							continue
						var e := x
						while e < 3 and (row >> (2 - e)) & 1:
							e += 1
						var x0 := -wide * 0.5 + (k * 4 + x) * s
						var x1 := -wide * 0.5 + (k * 4 + e) * s
						var y1 := (2.5 - r) * s
						face([at + Vector3(x0 * side, y1 - s, side * at.z - at.z), at + Vector3(x1 * side, y1 - s, side * at.z - at.z),
							at + Vector3(x1 * side, y1, side * at.z - at.z), at + Vector3(x0 * side, y1, side * at.z - at.z)], at - Vector3(0, 0, at.z) - Vector3(0, 0, side))
						x = e

	func mesh() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.surface_set_material(0, YardKit.material())
		return m


const LETTERS := {"F": [7, 4, 6, 4, 4], "O": [7, 5, 5, 5, 7], "R": [6, 5, 6, 5, 5], "S": [7, 4, 7, 1, 7], "A": [7, 5, 7, 5, 5], "L": [4, 4, 4, 4, 7],
	"E": [7, 4, 6, 4, 7], "V": [5, 5, 5, 5, 2], "T": [7, 2, 2, 2, 2]}


static func _make(kind: int) -> ArrayMesh:
	var m := Maker.new()
	match kind:
		MAILBOX:
			m.paint(0.46, 0.35, 0.24)
			m.box(Vector3(-0.05, -0.2, -0.05), Vector3(0.05, 1.02, 0.05))
			m.box(Vector3(-0.045, 0.86, -0.16), Vector3(0.045, 0.94, 0.22))
			m.box(Vector3(-0.035, -0.32, -0.03), Vector3(0.035, 0.05, 0.03), 1.0, Basis(Vector3.RIGHT, 0.75), Vector3(0, 0.86, 0.14))
			# The box: flat below, round above.
			m.tint()
			var ring := []
			for q in 7:
				var w := PI * q / 6.0
				ring.append(Vector3(cos(w) * 0.095, 1.12 + sin(w) * 0.10, 0.0))
			ring.append(Vector3(-0.095, 1.02, 0.0))
			ring.append(Vector3(0.095, 1.02, 0.0))
			var mid := Vector3(0, 1.1, 0.03)
			for q in ring.size():
				var a: Vector3 = ring[q]
				var b: Vector3 = ring[(q + 1) % ring.size()]
				m.face([a + Vector3(0, 0, -0.21), b + Vector3(0, 0, -0.21), b + Vector3(0, 0, 0.27), a + Vector3(0, 0, 0.27)], mid)
			m.face(ring.map(func(p): return p + Vector3(0, 0, -0.21)), mid)
			m.tint(0.82)
			m.face(ring.map(func(p): return p + Vector3(0, 0, 0.27)), mid)
			m.paint(0.78, 0.14, 0.10)
			m.box(Vector3(0.097, 1.08, -0.02), Vector3(0.108, 1.29, 0.01))
			m.box(Vector3(0.097, 1.22, 0.01), Vector3(0.108, 1.29, 0.09))
		BRICK_MAILBOX:
			m.tint()
			m.box(Vector3(-0.24, -0.25, -0.24), Vector3(0.24, 1.28, 0.24))
			for k in 5:                              # rows that stick out a little
				m.tint(0.90 if k % 2 == 0 else 1.10)
				m.box(Vector3(-0.248, 0.12 + k * 0.24, -0.248), Vector3(0.248, 0.23 + k * 0.24, 0.248))
			m.paint(0.70, 0.68, 0.63)
			m.box(Vector3(-0.29, 1.28, -0.29), Vector3(0.29, 1.35, 0.29))
			m.box(Vector3(-0.27, 1.35, -0.27), Vector3(0.27, 1.47, 0.27), 0.25)
			m.paint(0.10, 0.10, 0.11)
			m.box(Vector3(-0.11, 0.88, 0.22), Vector3(0.11, 1.10, 0.285))
		CART:
			m.tint()
			m.box(Vector3(-0.235, 0.09, -0.25), Vector3(0.235, 0.93, 0.27))
			# Wider above: a rim, and a lid that is higher at the back.
			m.tint(0.88)
			m.box(Vector3(-0.285, 0.90, -0.30), Vector3(0.285, 0.97, 0.33))
			m.tint(0.78)
			var lid := [Vector3(-0.29, 0.97, 0.34), Vector3(0.29, 0.97, 0.34), Vector3(0.29, 1.06, -0.30), Vector3(-0.29, 1.06, -0.30)]
			var under := Vector3(0, 0.9, 0)
			m.face(lid, under)
			m.face([Vector3(-0.29, 0.97, 0.34), Vector3(-0.29, 1.06, -0.30), Vector3(-0.29, 0.97, -0.30)], under)
			m.face([Vector3(0.29, 0.97, 0.34), Vector3(0.29, 1.06, -0.30), Vector3(0.29, 0.97, -0.30)], under)
			m.face([Vector3(-0.29, 0.97, -0.30), Vector3(0.29, 0.97, -0.30), Vector3(0.29, 1.06, -0.30), Vector3(-0.29, 1.06, -0.30)], under)
			m.box(Vector3(-0.22, 0.93, -0.39), Vector3(0.22, 0.97, -0.35))
			m.box(Vector3(-0.22, 0.93, -0.36), Vector3(-0.17, 0.97, -0.29))
			m.box(Vector3(0.17, 0.93, -0.36), Vector3(0.22, 0.97, -0.29))
			m.paint(0.08, 0.08, 0.085)
			m.tube(Vector3(-0.29, 0.12, -0.27), Vector3(-0.21, 0.12, -0.27), 0.12, 0.12, 8)
			m.tube(Vector3(0.21, 0.12, -0.27), Vector3(0.29, 0.12, -0.27), 0.12, 0.12, 8)
		BIN:
			m.tint()
			m.box(Vector3(-0.2, 0.0, -0.3), Vector3(0.2, 0.33, 0.3))
			m.tint(1.12)
			m.box(Vector3(-0.23, 0.29, -0.33), Vector3(0.23, 0.345, 0.33))
			m.paint(0.80, 0.78, 0.70)                # paper, a bottle, a can
			m.box(Vector3(-0.17, 0.33, -0.22), Vector3(0.08, 0.40, 0.06), 0.9, Basis(Vector3.UP, 0.3))
			m.paint(0.30, 0.50, 0.32)
			m.tube(Vector3(0.05, 0.37, 0.12), Vector3(-0.12, 0.42, 0.22), 0.045, 0.02, 5)
			m.paint(0.72, 0.16, 0.14)
			m.tube(Vector3(0.10, 0.34, -0.08), Vector3(0.12, 0.44, -0.04), 0.035, 0.035, 6)
		HYDRANT:
			m.tint()
			m.turned(Vector3.ZERO, [Vector2(0.17, -0.1), Vector2(0.17, 0.05), Vector2(0.11, 0.07), Vector2(0.105, 0.50), Vector2(0.14, 0.51), Vector2(0.14, 0.56)], 8)
			m.tint(1.12)
			m.turned(Vector3.ZERO, [Vector2(0.14, 0.56), Vector2(0.115, 0.66), Vector2(0.05, 0.73), Vector2(0.03, 0.73), Vector2(0.03, 0.79), Vector2(0.0, 0.79)], 8)
			m.tint(0.85)
			m.tube(Vector3(0, 0.40, 0.08), Vector3(0, 0.40, 0.20), 0.075, 0.075, 6)
			m.tube(Vector3(-0.19, 0.42, 0), Vector3(0.19, 0.42, 0), 0.05, 0.05, 6)
			m.paint(0.72, 0.72, 0.70)
			m.tube(Vector3(0, 0.40, 0.20), Vector3(0, 0.40, 0.23), 0.06, 0.05, 6)
		LAMP:
			m.tint()
			m.turned(Vector3.ZERO, [Vector2(0.11, -0.1), Vector2(0.11, 0.16), Vector2(0.05, 0.26), Vector2(0.038, 1.75), Vector2(0.075, 1.80), Vector2(0.09, 1.84)], 6)
			m.paint(0.98, 0.93, 0.76)
			m.turned(Vector3(0, 1.84, 0), [Vector2(0.08, 0.0), Vector2(0.115, 0.24)], 6)
			m.tint()
			m.turned(Vector3(0, 2.08, 0), [Vector2(0.15, 0.0), Vector2(0.06, 0.10), Vector2(0.0, 0.17)], 6)
		PATH_LIGHT:
			m.paint(0.12, 0.12, 0.13)
			m.tube(Vector3(0, -0.05, 0), Vector3(0, 0.26, 0), 0.012, 0.012, 4, false)
			m.paint(0.96, 0.92, 0.78)
			m.tube(Vector3(0, 0.26, 0), Vector3(0, 0.33, 0), 0.035, 0.04, 6)
			m.paint(0.14, 0.14, 0.15)
			m.tube(Vector3(0, 0.33, 0), Vector3(0, 0.38, 0), 0.075, 0.015, 6)
		FLAGPOLE:
			m.paint(0.80, 0.80, 0.80)
			m.tube(Vector3(0, -0.1, 0), Vector3(0, 6.2, 0), 0.045, 0.03, 6)
			m.paint(0.85, 0.68, 0.22)
			m.ball(Vector3(0, 6.26, 0), Vector3.ONE * 0.075, 4, 6)
			_flag(m, Transform3D(Basis.IDENTITY, Vector3(0.04, 6.1, 0)), 1.52, 0.92)
		FLAG:
			# On a bracket at a wall: the pole leans out.
			m.paint(0.88, 0.88, 0.86)
			var tip := Vector3(0, 0.98, 1.02)
			m.tube(Vector3.ZERO, tip, 0.014, 0.012, 5)
			m.paint(0.85, 0.68, 0.22)
			m.ball(tip, Vector3.ONE * 0.035, 3, 5)
			var up := tip.normalized()
			_flag(m, Transform3D(Basis(Vector3(0, -1, 0), up, Vector3(0, -1, 0).cross(up)), tip - up * 0.05), 0.92, 0.72, 0.4)
		GNOME:
			m.tint()
			m.turned(Vector3.ZERO, [Vector2(0.09, 0.0), Vector2(0.105, 0.10), Vector2(0.07, 0.21)], 7)
			m.paint(0.88, 0.66, 0.52)
			m.ball(Vector3(0, 0.25, 0.0), Vector3(0.06, 0.055, 0.06), 4, 6)
			m.ball(Vector3(0, 0.245, 0.065), Vector3.ONE * 0.018, 3, 5)
			m.paint(0.93, 0.93, 0.90)
			m.face([Vector3(-0.06, 0.24, 0.05), Vector3(0.06, 0.24, 0.05), Vector3(0.0, 0.09, 0.11)], Vector3(0, 0.2, 0))
			m.paint(0.80, 0.14, 0.12)
			m.tube(Vector3(0, 0.275, 0), Vector3(0, 0.47, -0.02), 0.075, 0.0, 7)
			m.paint(0.16, 0.13, 0.11)
			m.box(Vector3(-0.08, 0.0, 0.0), Vector3(-0.01, 0.045, 0.12))
			m.box(Vector3(0.01, 0.0, 0.0), Vector3(0.08, 0.045, 0.12))
		FLAMINGO:
			m.paint(0.20, 0.20, 0.21)
			m.tube(Vector3(-0.04, -0.05, 0), Vector3(-0.04, 0.46, 0), 0.007, 0.007, 4, false)
			m.tube(Vector3(0.04, -0.05, 0.03), Vector3(0.04, 0.46, 0.0), 0.007, 0.007, 4, false)
			m.paint(0.96, 0.42, 0.55)
			m.ball(Vector3(0, 0.54, -0.03), Vector3(0.09, 0.10, 0.19), 4, 6)
			m.tube(Vector3(0, 0.58, 0.10), Vector3(0, 0.74, 0.20), 0.045, 0.025, 5, false)
			m.tube(Vector3(0, 0.74, 0.20), Vector3(0, 0.89, 0.13), 0.025, 0.022, 5, false)
			m.ball(Vector3(0, 0.90, 0.16), Vector3(0.032, 0.034, 0.05), 4, 5)
			m.paint(0.12, 0.10, 0.10)
			m.tube(Vector3(0, 0.89, 0.20), Vector3(0, 0.84, 0.26), 0.018, 0.0, 4)
		GOOSE:
			# In a coat, as they stand on porches here.
			m.paint(0.95, 0.94, 0.90)
			m.ball(Vector3(0, 0.22, -0.02), Vector3(0.12, 0.17, 0.17), 5, 7)
			m.tube(Vector3(0, 0.30, 0.08), Vector3(0, 0.56, 0.10), 0.055, 0.035, 6, false)
			m.ball(Vector3(0, 0.58, 0.12), Vector3(0.045, 0.045, 0.06), 4, 6)
			m.paint(0.93, 0.55, 0.12)
			m.tube(Vector3(0, 0.575, 0.17), Vector3(0, 0.56, 0.25), 0.025, 0.0, 5)
			m.box(Vector3(-0.09, 0.0, -0.05), Vector3(0.09, 0.05, 0.12))
			m.tint()
			m.turned(Vector3(0, 0, -0.01), [Vector2(0.17, 0.12), Vector2(0.135, 0.28), Vector2(0.065, 0.36)], 7)
			m.tint(0.85)
			m.tube(Vector3(0, 0.605, 0.115), Vector3(0, 0.66, 0.11), 0.07, 0.03, 6)
		BIRDBATH:
			m.paint(0.70, 0.68, 0.64)
			m.turned(Vector3.ZERO, [Vector2(0.17, -0.05), Vector2(0.17, 0.05), Vector2(0.08, 0.12), Vector2(0.06, 0.45), Vector2(0.10, 0.62), Vector2(0.28, 0.73), Vector2(0.30, 0.78), Vector2(0.25, 0.78), Vector2(0.20, 0.72)], 8)
			m.paint(0.38, 0.58, 0.68)
			m.turned(Vector3.ZERO, [Vector2(0.235, 0.755), Vector2(0.0, 0.755)], 8)
		ORB:
			m.paint(0.68, 0.66, 0.62)
			m.turned(Vector3.ZERO, [Vector2(0.12, -0.05), Vector2(0.10, 0.05), Vector2(0.06, 0.12), Vector2(0.06, 0.38), Vector2(0.10, 0.46)], 6)
			m.tint()
			m.ball(Vector3(0, 0.57, 0), Vector3.ONE * 0.14, 6, 8)
		BENCH:
			m.tint()
			for k in 3:
				m.box(Vector3(-0.70, 0.42, -0.16 + k * 0.145), Vector3(0.70, 0.455, -0.04 + k * 0.145))
			for k in 3:
				m.box(Vector3(-0.70, 0.54 + k * 0.13, -0.235 - k * 0.03), Vector3(0.70, 0.64 + k * 0.13, -0.205 - k * 0.03))
			m.paint(0.10, 0.10, 0.11)
			for x: float in [-0.62, 0.56]:
				m.box(Vector3(x, 0.0, 0.17), Vector3(x + 0.06, 0.42, 0.23))
				m.box(Vector3(x, 0.0, -0.22), Vector3(x + 0.06, 0.42, -0.16))
				m.box(Vector3(x, 0.40, -0.30), Vector3(x + 0.06, 0.96, -0.25), 1.0, Basis.IDENTITY)
				m.box(Vector3(x, 0.60, -0.22), Vector3(x + 0.06, 0.64, 0.23))
		CHAIR:
			# The wooden kind with wide arms and a back like a fan.
			m.tint()
			var lean := Basis(Vector3.RIGHT, -0.36)
			for k in 5:
				var x := -0.24 + k * 0.105
				m.tint(1.0 - 0.05 * (k % 2))
				m.box(Vector3(x, 0.0, -0.012), Vector3(x + 0.092, 0.78 - 0.045 * absf(k - 2.0) * absf(k - 2.0), 0.012), 1.0, lean, Vector3(0, 0.26, -0.18))
			for k in 4:
				m.box(Vector3(-0.26, 0.0, -0.045), Vector3(0.26, 0.022, 0.045), 1.0, Basis(Vector3.RIGHT, -0.16), Vector3(0, 0.27 + k * 0.022, -0.12 + k * 0.115))
			m.tint(0.92)
			for x: float in [-0.34, 0.22]:
				m.box(Vector3(x, 0.52, -0.30), Vector3(x + 0.12, 0.545, 0.36))
				m.box(Vector3(x + 0.035, 0.0, 0.26), Vector3(x + 0.085, 0.52, 0.33))
				m.box(Vector3(x + 0.035, 0.0, -0.34), Vector3(x + 0.085, 0.52, -0.28))
		TRICYCLE:
			m.paint(0.10, 0.10, 0.11)
			m.tube(Vector3(-0.02, 0.17, 0.26), Vector3(0.02, 0.17, 0.26), 0.17, 0.17, 10)
			for x: float in [-0.19, 0.16]:
				m.tube(Vector3(x, 0.10, -0.20), Vector3(x + 0.03, 0.10, -0.20), 0.10, 0.10, 8)
			m.tint()
			m.tube(Vector3(0, 0.17, 0.26), Vector3(0, 0.50, 0.17), 0.018, 0.018, 5)
			m.tube(Vector3(0, 0.36, 0.20), Vector3(0, 0.14, -0.16), 0.022, 0.022, 5)
			m.box(Vector3(-0.18, 0.09, -0.24), Vector3(0.18, 0.12, -0.14))
			m.paint(0.92, 0.92, 0.90)
			m.tube(Vector3(-0.17, 0.51, 0.13), Vector3(0.17, 0.51, 0.13), 0.015, 0.015, 5)
			m.box(Vector3(-0.08, 0.27, -0.13), Vector3(0.08, 0.30, 0.06), 0.8)
		BALL:
			m.tint()
			m.ball(Vector3(0, 0.12, 0), Vector3.ONE * 0.12, 6, 8)
		HOOP:
			m.paint(0.16, 0.16, 0.17)
			m.box(Vector3(-0.42, 0.0, -0.75), Vector3(0.42, 0.17, 0.05), 0.85)
			m.tube(Vector3(0, 0.15, -0.30), Vector3(0, 2.95, 0.02), 0.045, 0.04, 6)
			m.tube(Vector3(0, 2.30, -0.05), Vector3(0, 2.95, 0.42), 0.025, 0.025, 5, false)
			m.paint(0.90, 0.90, 0.88)
			m.box(Vector3(-0.60, 2.86, 0.42), Vector3(0.60, 3.64, 0.46))
			m.paint(0.80, 0.16, 0.12)
			for e: Array in [[-0.24, 3.02, 0.24, 3.05], [-0.24, 3.36, 0.24, 3.39], [-0.24, 3.05, -0.21, 3.36], [0.21, 3.05, 0.24, 3.36]]:
				m.box(Vector3(e[0], e[1], 0.46), Vector3(e[2], e[3], 0.466))
			for k in 8:
				var w0 := TAU * k / 8.0
				var w1 := TAU * (k + 1) / 8.0
				m.paint(0.88, 0.34, 0.10)
				m.tube(Vector3(cos(w0) * 0.225, 3.05, 0.70 + sin(w0) * 0.225), Vector3(cos(w1) * 0.225, 3.05, 0.70 + sin(w1) * 0.225), 0.012, 0.012, 4, false)
				m.paint(0.93, 0.93, 0.92)
				if k % 2 == 0:
					m.sheet([Vector3(cos(w0) * 0.22, 3.04, 0.70 + sin(w0) * 0.22), Vector3(cos(w0 + 0.12) * 0.22, 3.04, 0.70 + sin(w0 + 0.12) * 0.22), Vector3(cos(w1) * 0.13, 2.68, 0.70 + sin(w1) * 0.13)])
		FOR_SALE:
			m.paint(0.93, 0.93, 0.91)
			m.box(Vector3(-0.045, -0.2, -0.045), Vector3(0.045, 1.85, 0.045))
			m.box(Vector3(-0.045, 1.62, -0.035), Vector3(1.02, 1.70, 0.035))
			m.tint()
			m.box(Vector3(0.18, 0.86, -0.012), Vector3(0.96, 1.52, 0.012))
			m.paint(0.95, 0.95, 0.93)
			m.text("FOR", Vector3(0.57, 1.33, 0.0135), 0.042)
			m.text("SALE", Vector3(0.57, 1.06, 0.0135), 0.042)
			m.paint(0.25, 0.25, 0.26)
			m.box(Vector3(0.25, 1.52, -0.006), Vector3(0.265, 1.62, 0.006))
			m.box(Vector3(0.87, 1.52, -0.006), Vector3(0.885, 1.62, 0.006))
		YARD_SIGN:
			m.paint(0.55, 0.55, 0.56)
			for x: float in [-0.18, 0.17]:
				m.box(Vector3(x, -0.1, -0.004), Vector3(x + 0.01, 0.35, 0.004))
			m.tint()
			m.box(Vector3(-0.30, 0.30, -0.006), Vector3(0.30, 0.72, 0.006))
			m.paint(0.95, 0.95, 0.93)
			m.text("VOTE", Vector3(0.0, 0.56, 0.0075), 0.03)
			m.box(Vector3(-0.24, 0.37, -0.0078), Vector3(0.24, 0.41, 0.0078))
		BARROW:
			m.paint(0.10, 0.10, 0.11)
			m.tube(Vector3(-0.045, 0.17, 0.58), Vector3(0.045, 0.17, 0.58), 0.17, 0.17, 9)
			m.tint()
			# The tray: open above, deeper in front.
			var floor_ := [Vector3(-0.17, 0.27, -0.16), Vector3(0.17, 0.27, -0.16), Vector3(0.17, 0.24, 0.34), Vector3(-0.17, 0.24, 0.34)]
			var rim := [Vector3(-0.31, 0.55, -0.40), Vector3(0.31, 0.55, -0.40), Vector3(0.31, 0.58, 0.55), Vector3(-0.31, 0.58, 0.55)]
			m.sheet(floor_)
			for k in 4:
				m.sheet([floor_[k], floor_[(k + 1) % 4], rim[(k + 1) % 4], rim[k]])
			m.paint(0.55, 0.42, 0.28)
			for x: float in [-0.23, 0.23]:
				m.tube(Vector3(x * 0.4, 0.17, 0.56), Vector3(x * 1.15, 0.48, -0.78), 0.02, 0.02, 5)
				m.box(Vector3(x - 0.015, 0.0, -0.30), Vector3(x + 0.015, 0.34, -0.26))
		HOSE:
			# Coiled up on the grass, one end wandering off.
			m.tint()
			for ring in 3:
				var r := 0.32 - ring * 0.045
				for k in 9:
					var w0 := TAU * k / 9.0 + ring
					var w1 := TAU * (k + 1) / 9.0 + ring
					m.tube(Vector3(cos(w0) * r, 0.015 + ring * 0.02, sin(w0) * r), Vector3(cos(w1) * r, 0.015 + ring * 0.02, sin(w1) * r), 0.013, 0.013, 4, false)
			var last := Vector3(0.32, 0.015, 0.0)
			for k in 7:
				var next := Vector3(0.45 + k * 0.17, 0.014, 0.16 * sin(k * 1.1) + 0.05 * k)
				m.tube(last, next, 0.013, 0.013, 4, false)
				last = next
			m.paint(0.80, 0.62, 0.20)
			m.tube(last, last + Vector3(0.10, 0.02, 0.0), 0.02, 0.012, 5)
		BOULDER:
			m.tint()
			m.ball(Vector3(0, 0.16, 0), Vector3(0.5, 0.36, 0.42), 5, 7, 0.14, 4)
		STONE:
			m.tint()
			m.ball(Vector3(0, 0.03, 0), Vector3(0.13, 0.085, 0.11), 3, 5, 0.12, 9)
		WELL:
			m.tint()
			m.turned(Vector3.ZERO, [Vector2(0.58, -0.05), Vector2(0.56, 0.62), Vector2(0.44, 0.62), Vector2(0.44, 0.2)], 8)
			m.paint(0.14, 0.18, 0.20)
			m.turned(Vector3.ZERO, [Vector2(0.44, 0.22), Vector2(0.0, 0.22)], 8)
			m.paint(0.47, 0.34, 0.22)
			for x: float in [-0.52, 0.46]:
				m.box(Vector3(x, 0.55, -0.03), Vector3(x + 0.06, 1.55, 0.03))
			m.tube(Vector3(-0.5, 1.22, 0), Vector3(0.62, 1.22, 0), 0.035, 0.035, 6)
			m.paint(0.42, 0.24, 0.18)
			var peak := [Vector3(-0.72, 1.92, 0), Vector3(0.72, 1.92, 0)]
			for z: float in [-0.52, 0.52]:
				m.sheet([Vector3(-0.72, 1.48, z), Vector3(0.72, 1.48, z), peak[1], peak[0]])
			m.paint(0.60, 0.60, 0.58)
			m.tube(Vector3(0.05, 0.80, 0), Vector3(0.05, 1.0, 0), 0.08, 0.10, 6)
		WHEEL:
			m.tint()
			for k in 12:
				var w0 := TAU * k / 12.0
				var w1 := TAU * (k + 1) / 12.0
				m.tint(1.0 - 0.06 * (k % 2))
				m.tube(Vector3(cos(w0) * 0.52, 0.50 + sin(w0) * 0.52, 0), Vector3(cos(w1) * 0.52, 0.50 + sin(w1) * 0.52, 0), 0.035, 0.035, 4, false)
				if k % 2 == 0:
					m.tube(Vector3(0, 0.50, 0), Vector3(cos(w0) * 0.52, 0.50 + sin(w0) * 0.52, 0), 0.02, 0.02, 4, false)
			m.tube(Vector3(0, 0.50, -0.09), Vector3(0, 0.50, 0.09), 0.075, 0.075, 7)
		TANK:
			m.paint(0.90, 0.90, 0.88)
			m.tube(Vector3(-1.18, 0.82, 0), Vector3(1.18, 0.82, 0), 0.47, 0.47, 10, false)
			m.tube(Vector3(1.18, 0.82, 0), Vector3(1.44, 0.82, 0), 0.47, 0.22, 10)
			m.tube(Vector3(-1.18, 0.82, 0), Vector3(-1.44, 0.82, 0), 0.47, 0.22, 10)
			m.turned(Vector3(0, 1.24, 0), [Vector2(0.19, 0.0), Vector2(0.17, 0.16), Vector2(0.0, 0.24)], 8)
			m.paint(0.60, 0.59, 0.56)
			for x: float in [-0.92, 0.72]:
				m.box(Vector3(x, -0.1, -0.36), Vector3(x + 0.2, 0.42, 0.36))
		WOODPILE:
			for r in 6:
				for k in 9 - r % 2:
					var shade := 0.82 + 0.05 * float((r * 7 + k * 5) % 7)
					m.paint(0.42 * shade, 0.31 * shade, 0.22 * shade)
					var at := Vector3(-1.08 + (k + 0.5 * (r % 2)) * 0.262, 0.09 + r * 0.155, 0.0)
					m.tube(at - Vector3(0, 0, 0.21), at + Vector3(0, 0, 0.21), 0.095, 0.095, 5, false)
					m.paint(0.80 * shade, 0.62 * shade, 0.42 * shade)
					for z: float in [-0.21, 0.21]:
						m.tube(at + Vector3(0, 0, z), at + Vector3(0, 0, z * 1.02), 0.09, 0.085, 5)
			m.paint(0.35, 0.26, 0.18)
			for x: float in [-1.24, 1.18]:
				m.box(Vector3(x, 0.0, -0.05), Vector3(x + 0.06, 1.1, 0.05))
		COOLER:
			m.paint(0.60, 0.59, 0.56)
			m.box(Vector3(-0.46, -0.05, -0.46), Vector3(0.46, 0.06, 0.46))
			m.paint(0.72, 0.71, 0.66)
			m.box(Vector3(-0.36, 0.06, -0.36), Vector3(0.36, 0.76, 0.36))
			m.paint(0.42, 0.42, 0.40)
			for k in 5:
				var y := 0.14 + k * 0.12
				m.box(Vector3(-0.32, y, -0.366), Vector3(0.32, y + 0.05, 0.366))
				m.box(Vector3(-0.366, y, -0.32), Vector3(0.366, y + 0.05, 0.32))
			m.paint(0.16, 0.16, 0.16)
			m.turned(Vector3.ZERO, [Vector2(0.29, 0.765), Vector2(0.07, 0.775), Vector2(0.0, 0.79)], 10)
		POT:
			m.paint(0.68, 0.36, 0.24)
			m.turned(Vector3.ZERO, [Vector2(0.11, 0.0), Vector2(0.155, 0.24), Vector2(0.175, 0.24), Vector2(0.175, 0.30), Vector2(0.145, 0.30), Vector2(0.13, 0.26)], 8)
			m.paint(0.24, 0.17, 0.12)
			m.turned(Vector3.ZERO, [Vector2(0.14, 0.27), Vector2(0.0, 0.27)], 8)
			_clump(m, 0.27, 6, 0.19, 0.13, 3)
		BUSH:
			m.leaf = 1.0
			m.tint(0.92)
			m.ball(Vector3(0, 0.40, 0), Vector3(0.48, 0.44, 0.46), 7, 10, 0.05, 2)
		BOX:
			m.leaf = 1.0
			m.tint(0.92)
			m.box(Vector3(-0.42, -0.05, -0.38), Vector3(0.42, 0.62, 0.38), 1.06)
			m.box(Vector3(-0.445, 0.62, -0.403), Vector3(0.445, 0.74, 0.403), 0.86)
		CONE:
			m.leaf = 1.0
			m.tint(0.92)
			m.turned(Vector3.ZERO, [Vector2(0.30, 0.0), Vector2(0.44, 0.22), Vector2(0.38, 0.65), Vector2(0.25, 1.20), Vector2(0.10, 1.66), Vector2(0.0, 1.85)], 9)
		HOSTA:
			m.sway = 0.10
			for ring in 2:
				for k in 8 - ring * 2:
					var w := TAU * (k + 0.4 * ring) / (8 - ring * 2)
					m.tint((0.80 if ring == 0 else 1.02) + 0.08 * (k % 2))
					var way := Vector3(cos(w), 0, sin(w))
					m.blade(way * 0.03, way, 0.40 - ring * 0.13, 0.19 + ring * 0.10, 0.09, 0.21 - ring * 0.04)
		FLOWERS:
			_clump(m, 0.0, 9, 0.27, 0.20, 5)
		TALL_GRASS:
			m.sway = 0.22
			for k in 16:
				var w := k * 2.4
				var way := Vector3(cos(w), 0, sin(w))
				m.tint(0.78 + 0.09 * (k % 4))
				var h := 0.75 + 0.30 * float((k * 7) % 5) / 4.0
				var side := Vector3(-way.z, 0, way.x) * 0.022
				var root := way * 0.05
				var bend := root + way * 0.12 + Vector3.UP * h * 0.6
				var tip := root + way * (0.34 + 0.02 * (k % 5)) + Vector3.UP * h
				m.sheet([root - side, root + side, bend + side, bend - side])
				m.sheet([bend - side, bend + side, tip])
				if k % 3 == 0:
					m.paint(0.80, 0.70, 0.52)
					m.tube(tip - Vector3.UP * 0.02, tip + way * 0.05 + Vector3.UP * 0.20, 0.022, 0.0, 4, false)
		WEED:
			# Grass and leaves out of a crack.
			m.sway = 0.10
			for k in 7:
				var w := k * 2.4
				var way := Vector3(cos(w), 0, sin(w))
				var side := Vector3(-way.z, 0, way.x) * (0.011 if k % 3 else 0.020)
				var h := 0.10 + 0.05 * float((k * 5) % 4)
				m.tint(0.42 + 0.05 * (k % 4))
				m.col = Color(m.col.r * 0.98, m.col.g * 1.12, m.col.b * 0.62, 1.0)
				m.sheet([way * 0.008 - side, way * 0.008 + side, way * (0.05 + 0.015 * (k % 3)) + Vector3.UP * h])
		DANDELION:
			m.sway = 0.08
			for k in 6:
				var w := TAU * k / 6.0
				var way := Vector3(cos(w), 0, sin(w))
				var side := Vector3(-way.z, 0, way.x) * 0.020
				m.col = Color(0.38 + 0.04 * (k % 2), 0.50 + 0.05 * (k % 2), 0.24, 1.0)
				m.sheet([Vector3(0, 0.005, 0), way * 0.06 + side + Vector3.UP * 0.035, way * (0.12 + 0.02 * (k % 2)) + Vector3.UP * 0.022, way * 0.06 - side + Vector3.UP * 0.035])
			for k in 2:
				var top := Vector3(0.028 - 0.055 * k, 0.13 + 0.04 * k, 0.018 * k)
				m.paint(0.46, 0.54, 0.28)
				m.sheet([Vector3(-0.003, 0, 0), Vector3(0.003, 0, 0), top])
				m.paint(0.94, 0.78, 0.16)
				m.turned(top, [Vector2(0.0, -0.008), Vector2(0.021, 0.006), Vector2(0.0, 0.014)], 5)
		EDGE:
			# One meter of the border of a bed; it is stretched to its length.
			m.tint()
			m.box(Vector3(-0.5, -0.08, -0.05), Vector3(0.5, 0.09, 0.05))
	return m.mesh()


## Leaves with flowers over them, about `wide` meters to all sides.
static func _clump(m: Maker, from: float, many: int, tall: float, wide: float, own: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = own
	m.sway = 0.12
	for k in many + 2:
		var w := TAU * k / (many + 2) + rng.randf() * 0.4
		var way := Vector3(cos(w), 0, sin(w))
		var shade := rng.randf_range(0.85, 1.15)
		m.paint(0.27 * shade, 0.42 * shade, 0.17 * shade)
		m.blade(Vector3(0, from, 0), way, wide * rng.randf_range(0.8, 1.15), tall * rng.randf_range(0.45, 0.7), tall * 0.25, 0.09)
	for k in many:
		var w := k * 2.4 + rng.randf() * 0.5
		var r := wide * sqrt((k + 0.4) / many)
		var at := Vector3(cos(w) * r, from + tall * rng.randf_range(0.85, 1.2) * (1.0 - 0.3 * r / wide), sin(w) * r)
		var big := rng.randf_range(0.042, 0.058)
		m.tint(rng.randf_range(0.86, 1.10))
		var rim := []
		for e in 5:
			var a := TAU * e / 5.0 + w
			rim.append(at + Vector3(cos(a) * big, 0.012, sin(a) * big))
		for e in 5:
			m.face([at - Vector3(0, 0.012, 0), rim[e], rim[(e + 1) % 5]], at - Vector3.UP)
		m.paint(0.93, 0.78, 0.25)
		m.face([at + Vector3(0.016, 0.006, 0), at + Vector3(-0.008, 0.006, 0.014), at + Vector3(-0.008, 0.006, -0.014)], at - Vector3.UP)
	m.sway = 0.0


## The flag of the United States, x away from the pole and y along it, in two bent halves. hang: how far its free end hangs down.
static func _flag(m: Maker, at: Transform3D, long: float, high: float, hang := 0.0) -> void:
	m.sway = 0.0
	var place := func(u: float, v: float) -> Vector3:
		return at * Vector3(u * long, -v * high - hang * 0.0, 0.10 * sin(u * 5.0) * u)
	var stops := [0.0, 0.4, 0.7, 1.0]
	for r in 13:
		for q in 3:
			var u0: float = stops[q]
			if r < 7 and q == 0:
				continue
			if r % 2 == 0:
				m.paint(0.70, 0.12, 0.15)
			else:
				m.paint(0.93, 0.93, 0.91)
			m.sheet([place.call(u0, r / 13.0), place.call(stops[q + 1], r / 13.0), place.call(stops[q + 1], (r + 1) / 13.0), place.call(u0, (r + 1) / 13.0)])
	m.paint(0.13, 0.19, 0.42)
	m.sheet([place.call(0.0, 0.0), place.call(0.4, 0.0), place.call(0.4, 7.0 / 13.0), place.call(0.0, 7.0 / 13.0)])
	m.paint(0.95, 0.95, 0.94)
	for r in 4:
		for k in 5 - r % 2:
			var c: Vector3 = place.call(0.05 + 0.075 * (k + 0.5 * (r % 2)), 0.08 + r * 0.125)
			for s: float in [-1.0, 1.0]:
				var o := at.basis.z * 0.004 * s
				var e := long * 0.013
				m.face([c + o + at.basis.x * e, c + o + at.basis.y * e, c + o - at.basis.x * e, c + o - at.basis.y * e], c)


# ------------------------------------------------------------------ putting them together

## Collects what stands in the yards of a tile, and what stops people.
class Parts:
	var list := {}                   ## Vector2i(kind, piece) -> what a MultiMesh takes
	var solid := PackedVector3Array()
	var count := 0

	## at: tile-local, the foot. way: where it looks. wide: stretched along its x.
	func put(kind: int, at: Vector3, way: Vector2, tint := Color.WHITE, size := 1.0, wide := 1.0, tall := 1.0) -> void:
		var piece := clampi(int(at.z / TILE * PIECES), 0, PIECES - 1) * PIECES + clampi(int(at.x / TILE * PIECES), 0, PIECES - 1)
		var key := Vector2i(kind, piece)
		if not list.has(key):
			list[key] = PackedFloat32Array()
		var x := size * wide
		list[key].append_array([way.y * x, 0.0, way.x * size, at.x, 0.0, size * tall, 0.0, at.y, -way.x * x, 0.0, way.y * size, at.z,
			tint.r, tint.g, tint.b, fposmod(at.x * 0.37 + at.z * 0.71, 1.0)])
		count += 1
		if SOLID.has(kind):
			var half: Vector3 = SOLID[kind] * size
			_block(at, way, half.x * wide, half.y * tall, half.z)

	func _block(at: Vector3, way: Vector2, x: float, high: float, z: float) -> void:
		var f := Vector3(way.x, 0, way.y) * z
		var s := Vector3(way.y, 0, -way.x) * x
		var q := [at - s - f, at + s - f, at + s + f, at - s + f]
		var up := Vector3.UP * high
		for k in 4:
			var a: Vector3 = q[k] - Vector3.UP * 0.1
			var b: Vector3 = q[(k + 1) % 4] - Vector3.UP * 0.1
			solid.append_array([a, a + up, b + up, a, b + up, b])
		solid.append_array([q[0] + up, q[1] + up, q[2] + up, q[0] + up, q[2] + up, q[3] + up])

	## {"parts": [[kind, MultiMesh], ...], "solid": shape or null}
	func done() -> Dictionary:
		var out := {"parts": [], "solid": FenceKit._shape(solid)}
		for key: Vector2i in list:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = YardKit._meshes[key.x]
			mm.instance_count = list[key].size() / 16
			mm.buffer = list[key]
			out.parts.append([key.x, mm])
		return out


## Adds them to the node of a tile.
static func show(node: Node3D, made: Dictionary) -> void:
	for part: Array in made.get("parts", []):
		var mi := MultiMeshInstance3D.new()
		mi.name = "Yard"
		mi.multimesh = part[1]
		mi.visibility_range_end = VIEW[part[0]] + TILE / PIECES * 0.7
		if not part[0] in SHADOW:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_to_group("yards")
		node.add_child(mi)
	if made.get("solid") == null:
		return
	var body := StaticBody3D.new()
	body.name = "Yard_solid"
	body.collision_layer = FenceKit.SOLID_LAYER
	body.collision_mask = 0
	var faces := CollisionShape3D.new()
	faces.shape = made.solid
	body.add_child(faces)
	node.add_child(body)
