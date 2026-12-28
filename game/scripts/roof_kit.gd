class_name RoofKit
extends RefCounted
## Draws the ladders to the roofs (see RoofAccess): one mesh for a stretch of ladder and one each for the top and
## the brackets, as MultiMeshes per piece of a tile, and the hatches.
## Tiles are built on worker threads: meshes() must have run on the main thread before.

const RUNG := 0.30
const STRETCH := 0.90            ## meters of a stretch, with its three rungs
const PIECES := 8                ## a tile has 8 x 8
const VIEW := 230.0
const GRIP := 1.05               ## how high the handrails stand over the roof's edge
enum {RUNGS, TOP, BRACKET}

static var _meshes: Array = []
static var _paint: ShaderMaterial


static func meshes() -> Array:
	if _meshes.is_empty():
		_paint = MeshKit.paint(0.55, 0.25, 0.5, false)
		var w := RoofAccess.WIDE * 0.5
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		for x: float in [-w, w]:
			_box(s, Vector3(x - 0.011, 0, -0.03), Vector3(x + 0.011, STRETCH, 0.03), "xXzZ")
		for k in 3:
			var y := RUNG * (k + 0.5)
			_box(s, Vector3(-w, y - 0.014, -0.014), Vector3(w, y + 0.014, 0.014), "yYzZ")
		_meshes.append(_done(s))
		# From the roof's edge up, over it (z from 0 to 1 is stretched) and down on the roof.
		s = SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		for x: float in [-w - 0.06, w + 0.06]:
			_box(s, Vector3(x - 0.02, -0.5, -0.02), Vector3(x + 0.02, GRIP, 0.02), "xXzZ")
			_box(s, Vector3(x - 0.02, GRIP - 0.04, -0.02), Vector3(x + 0.02, GRIP, 1.0), "xXyYzZ")
			_box(s, Vector3(x - 0.02, -0.02, 0.96), Vector3(x + 0.02, GRIP - 0.04, 1.0), "xXzZ")
		_meshes.append(_done(s))
		s = SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		for x: float in [-w, w]:
			_box(s, Vector3(x - 0.009, -0.022, 0), Vector3(x + 0.009, 0.022, 1), "xXyY")
		_meshes.append(_done(s))
	return _meshes


## Painted steel of some color, for what is made with _box().
static func steel(color: Color) -> ShaderMaterial:
	meshes()
	var m := _paint.duplicate() as ShaderMaterial
	m.set_shader_parameter("tint", color)
	return m


static func _done(s: SurfaceTool) -> ArrayMesh:
	s.set_material(_paint)
	return s.commit()


## A box with the sides named: x X left right, y Y below above, z Z front back.
static func _box(s: SurfaceTool, a: Vector3, b: Vector3, sides: String) -> void:
	var c := (a + b) * 0.5
	var h := (b - a) * 0.5
	for side in sides:
		var axis := "xyz".find(side.to_lower())
		var n := Vector3.ZERO
		n[axis] = -1.0 if side == side.to_lower() else 1.0
		var u := Vector3.ZERO
		u[(axis + 1) % 3] = 1.0
		var v := n.cross(u)
		var p := []
		for o: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			p.append(c + (n + u * o.x + v * o.y) * h)
		for k: int in [0, 2, 1, 0, 3, 2]:          # clockwise from outside
			s.set_normal(n)
			s.set_color(Color.WHITE)
			s.add_vertex(p[k])


## {"parts": [MultiMesh, ...], "cells": 32 m cell -> ladders} for a tile.
static func build(ladders: Array) -> Dictionary:
	var parts := {}
	var cells := {}
	for l: Dictionary in ladders:
		var p: Vector2 = l.p
		var there := Vector2i(((l.body as Vector2) / 32.0).floor())
		cells[there] = cells.get(there, []) + [l]
		var i := Vector3(l["in"].x, 0, l["in"].y)
		var turn := Basis(Vector3.UP.cross(i), Vector3.UP, i)
		var y0: float = float(l.low) + (0.0 if l.hatch else 0.12)
		var y1: float = float(l.rail) + (CURB_END if l.hatch else 0.0)
		var n := maxi(1, roundi((y1 - y0) / STRETCH))
		var tall := (y1 - y0) / n
		l["rung"] = tall / 3.0
		l["first"] = y0 + tall / 6.0
		var piece := Vector2i((p / (1000.0 / PIECES)).floor())
		for k in n:
			_put(parts, piece, RUNGS, turn * Basis.from_scale(Vector3(1, tall / STRETCH, 1)), Vector3(p.x, y0 + k * tall, p.y), l.tint)
		if not l.hatch:
			_put(parts, piece, TOP, turn * Basis.from_scale(Vector3(1, 1, float(l.off) + 0.40)), Vector3(p.x, l.rail, p.y), l.tint)
		var m := maxi(2, ceili((y1 - y0) / 2.6))
		for k in m:
			# To the wall. (What stands off far only touches it under the roof.)
			_put(parts, piece, BRACKET, turn * Basis.from_scale(Vector3(1, 1, float(l.off) + 0.02)), Vector3(p.x, lerpf(y0 + 0.4, float(l.get("wall_top", l.rail)) - 0.35, float(k) / (m - 1)), p.y), l.tint)
	var out := {"parts": [], "cells": cells}
	for key: Vector3i in parts:
		var list: Array = parts[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _meshes[key.z]
		mm.instance_count = list.size()
		for k in list.size():
			mm.set_instance_transform(k, list[k][0])
			mm.set_instance_color(k, list[k][1])
		out.parts.append(mm)
	return out


const CURB_END := RoofAccess.CURB - 0.04

static func _put(parts: Dictionary, piece: Vector2i, what: int, turn: Basis, at: Vector3, tint: Color) -> void:
	var key := Vector3i(piece.x, piece.y, what)
	if not parts.has(key):
		parts[key] = []
	parts[key].append([Transform3D(turn, at), tint])


static func show_part(node: Node3D, mm: MultiMesh) -> void:
	var mi := MultiMeshInstance3D.new()
	mi.name = "Ladders"
	mi.multimesh = mm
	mi.visibility_range_end = VIEW
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)


## The rim and the lid of a hatch on the roof. Returns the lid's hinge: Ladders opens it.
static func add_hatch(node: Node3D, l: Dictionary) -> Node3D:
	var i := Vector3(l["in"].x, 0, l["in"].y)
	var turn := Basis(Vector3.UP.cross(i), Vector3.UP, i)
	var half := RoofAccess.HATCH * 0.5
	var mid: Vector2 = l.p + l["in"] * (float(l.off) - half)
	var low := float(l.base) - float(l.rail) - 0.05
	var paint := Color(0.46, 0.47, 0.48)
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x: float in [-1.0, 1.0]:
		_box(s, Vector3(minf(x * half, x * (half + 0.05)), low, -half - 0.05), Vector3(maxf(x * half, x * (half + 0.05)), RoofAccess.CURB, half + 0.05), "xXYzZ")
		_box(s, Vector3(-half, low, minf(x * half, x * (half + 0.05))), Vector3(half, RoofAccess.CURB, maxf(x * half, x * (half + 0.05))), "YzZ")
	var rim := MeshInstance3D.new()
	rim.mesh = _done(s)
	rim.transform = Transform3D(turn, Vector3(mid.x, l.rail, mid.y))
	node.add_child(rim)
	# Hinged at a side, out of the way of who steps off.
	var to: Vector2 = Vector2(l.land.x, l.land.z) - mid
	var side := Vector2(turn.x.x, turn.x.z)
	var hinge := Node3D.new()
	var x := -1.0 if absf(to.dot(side)) < 0.6 or to.dot(side) > 0.0 else 1.0
	hinge.position = Vector3(x * (half + 0.06), RoofAccess.CURB, 0)
	hinge.set_meta("way", x)
	s = SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var far := -x * (2.0 * half + 0.13)
	_box(s, Vector3(minf(0.0, far), 0.005, -half - 0.07), Vector3(maxf(0.0, far), 0.055, half + 0.07), "xXyYzZ")
	var lid := MeshInstance3D.new()
	lid.mesh = _done(s)
	hinge.add_child(lid)
	rim.add_child(hinge)
	var gray := steel(paint)
	rim.material_override = gray
	lid.material_override = gray
	return hinge
