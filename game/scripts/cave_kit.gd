class_name CaveKit
extends RefCounted
## Makes what Caves planned into meshes: the rock is worked out on a lattice of half a meter and its surface drawn in flat pieces (the cubes of
## Digs). outside() is the rock over the mouth, made with the tile; inside() is all that lies behind it, made when somebody comes near.
## Safe on worker threads.

const H := 0.5
const SKIN := 0.45                   ## the made up ground around the rock lies so far below the real one: nobody sees it
const FAR := 1e6
const LIMESTONE := [Color(0.66, 0.62, 0.54), Color(0.60, 0.58, 0.54), Color(0.70, 0.64, 0.52)]
const TRAPROCK := [Color(0.44, 0.40, 0.38), Color(0.42, 0.42, 0.42), Color(0.47, 0.38, 0.35)]
const SMALL := 0.012                 ## no corner of a surface comes closer to one of the lattice: no slivers


## What the lattice knows in a box of the tile.
class Lattice:
	var o := Vector3i.ZERO           ## its first point, in steps
	var n := Vector3i.ZERO
	var v := PackedFloat32Array()    ## meters into the rock, away from what is hollow
	var rd := PackedFloat32Array()   ## ... and away from the open air
	var who := PackedByteArray()     ## the part of the cave that is nearest
	var kind := PackedByteArray()    ## of the open air: 1 the rock over the mouth, 0 the ground

	func _init(box: AABB) -> void:
		o = Vector3i((box.position / H).floor()) - Vector3i.ONE
		n = Vector3i((box.end / H).ceil()) + Vector3i.ONE * 2 - o
		var all := n.x * n.y * n.z
		v.resize(all)
		v.fill(FAR)
		rd.resize(all)
		rd.fill(FAR)
		kind.resize(all)
		who.resize(all)

	func at(i: Vector3i) -> int:
		return (i.z * n.x + i.x) * n.y + i.y


static func _hollow(l: Lattice, c: Dictionary) -> void:
	var bump := {}
	var quiet := {}
	for number in c.parts.size():
		var a: Caves.Part = c.parts[number]
		var box := a.box().grow(1.2)
		var lo := Vector3i((box.position / H).floor()).max(l.o)
		var up := Vector3i((box.end / H).ceil()).min(l.o + l.n - Vector3i.ONE)
		for z in range(lo.z, up.z + 1):
			for x in range(lo.x, up.x + 1):
				var q := Vector2(x, z) * H
				var key := Vector2i(x, z)
				if not bump.has(key):
					bump[key] = Caves.floor_at(c, q) + Caves.bump_at(c, q.x, q.y)
					quiet[key] = Caves.quiet_at(c, q)
				var f: float = bump[key]
				var i := l.at(Vector3i(x, lo.y, z) - l.o)
				for y in range(lo.y, up.y + 1):
					var p := Vector3(q.x, y * H, q.y)
					var d := a.far(p)
					if d < 1.3:
						d = maxf(d + Caves.rough_of(Caves._walls.get_noise_3dv(p), a.square, quiet[key]), f - p.y)
						if d < l.v[i]:
							l.v[i] = d
							l.who[i] = number
					i += 1


## Where the open air is, around the mouth.
static func _open(l: Lattice, t: Dictionary, c: Dictionary) -> void:
	var box := AABB(c.stones[0][0], Vector3.ZERO)
	for s: Array in c.stones:
		var r: float = maxf(s[1].x, s[1].z)
		box = box.merge(AABB(s[0] - Vector3(r, s[1].y, r), Vector3(r, s[1].y, r) * 2.0))
	box = box.grow(1.0)
	for z in l.n.z:
		for x in l.n.x:
			var q := Vector2(x + l.o.x, z + l.o.z) * H
			# (Where the ground is cut open for the way in, the floor of the cave takes its place.)
			var in_ := (q - (c.p as Vector2)).dot(c.dir)
			var cut := in_ > -0.7 and in_ < float(c.foot[0].distance_to(c.foot[1])) and absf((q - (c.p as Vector2)).dot((c.dir as Vector2).orthogonal())) < float(c.parts[0].ra) + 0.9
			var h := MapTileBuilder.height_at(t, q.x, q.y) - (0.0 if cut else SKIN)
			var stone := q.x > box.position.x and q.y > box.position.z and q.x < box.end.x and q.y < box.end.z
			var i := l.at(Vector3i(x, 0, z))
			for y in l.n.y:
				var p := Vector3(q.x, (y + l.o.y) * H, q.y)
				var d := h - p.y
				if d < 2.0:
					if stone:
						var r := -Caves.rock(c, p)
						# (Behind the mouth there is rock all around the way in, also where the stones leave a gap.)
						if in_ > 1.2:
							r = maxf(r, minf(0.85 - l.v[i], (in_ - 1.2) * 1.4))
						if r > d:
							d = r
							l.kind[i] = 1
					l.rd[i] = maxf(d, -FAR)
				i += 1


## Goes through the lattice: `take` gets the corners of each piece, which way it faces, and what it is: 0 a wall of the cave, 1 rock outside.
static func _surface(l: Lattice, take: Callable) -> void:
	var sy := 1
	var sx := l.n.y
	var sz := l.n.x * l.n.y
	var step := [0, sx, sz, sx + sz]                 # corners as in Digs: east, south, then up
	var s := PackedFloat32Array()
	s.resize(l.v.size())
	for i in s.size():
		var d := minf(l.v[i], l.rd[i])
		s[i] = d if absf(d) > SMALL else (SMALL if d > 0.0 else -SMALL)
	var axis := [sx, sz, sy]
	for z in l.n.z - 1:
		for x in l.n.x - 1:
			var i := (z * l.n.x + x) * l.n.y
			var under := int(s[i] > 0.0) | int(s[i + sx] > 0.0) << 1 | int(s[i + sz] > 0.0) << 2 | int(s[i + sx + sz] > 0.0) << 3
			for y in l.n.y - 1:
				i += 1
				var over := int(s[i] > 0.0) | int(s[i + sx] > 0.0) << 1 | int(s[i + sz] > 0.0) << 2 | int(s[i + sx + sz] > 0.0) << 3
				var mask := under | over << 4
				under = over
				if mask == 0 or mask == 255:
					continue
				var tris: PackedInt32Array = Digs._table[mask]
				for q in range(0, tris.size(), 3):
					var p := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
					var sum := 0.0
					var stone := 0
					for e in 3:
						var from: Array = Digs._edge_from[tris[q + e]]
						var a: int = Digs._edge_axis[tris[q + e]]
						var i0: int = i - 1 + step[int(from[0]) + 2 * int(from[1])] + int(from[2])
						var i1: int = i0 + axis[a]
						var f := s[i0] / (s[i0] - s[i1])
						var g := Vector3(x + int(from[0]), y + int(from[2]), z + int(from[1]))
						g[[0, 2, 1][a]] += f
						p[e] = (g + Vector3(l.o)) * H
						sum += lerpf(clampf(l.v[i0], -9.0, 9.0), clampf(l.v[i1], -9.0, 9.0), f) - lerpf(clampf(l.rd[i0], -9.0, 9.0), clampf(l.rd[i1], -9.0, 9.0), f)
						stone += l.kind[i0] + l.kind[i1]
					var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])
					if n.length_squared() < 1e-9:
						continue
					if sum < 0.0:
						take.call(p, n.normalized(), 0, l.who[i if s[i] <= 0.0 else i - 1])
					elif stone > 0:
						take.call(p, n.normalized(), 1, 0)


# ------------------------------------------------------------------ outside

static func outside(t: Dictionary, c: Dictionary) -> Dictionary:
	var box := AABB(c.stones[0][0], Vector3.ZERO)
	for s: Array in c.stones:
		var r: float = maxf(s[1].x, s[1].z) + 0.3
		box = box.merge(AABB(s[0] - Vector3(r, s[1].y, r), Vector3(r, s[1].y, r) * 2.0))
	var l := Lattice.new(box.grow(0.5))
	_hollow(l, c)
	_open(l, t, c)
	var rng := RandomNumberGenerator.new()
	rng.seed = c.seed
	var mine: bool = c.kind == "mine"
	var tint: Color = (TRAPROCK if mine else LIMESTONE)[rng.randi() % 3]
	var out := [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedColorArray()]
	_surface(l, func(p: Array, n: Vector3, what: int, _who: int) -> void:
		if what != 1:
			return
		var h := MapTileBuilder.height_at(t, p[0].x, p[0].z)
		if maxf(p[0].y, maxf(p[1].y, p[2].y)) < h - 0.4:
			return
		var shade := rng.randf_range(0.90, 1.08)
		var c0 := Color(tint.r * shade, tint.g * shade, tint.b * shade, rng.randf_range(0.25, 0.75))
		for q: Vector3 in p:
			out[0].append(q)
			out[1].append(n)
			out[2].append(Vector2(lerpf(0.62, 1.0, smoothstep(-0.2, 1.2, q.y - h)), 0.0))
			out[3].append(c0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = out[0]
	arrays[Mesh.ARRAY_NORMAL] = out[1]
	arrays[Mesh.ARRAY_TEX_UV] = out[2]
	arrays[Mesh.ARRAY_COLOR] = out[3]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return {"mesh": mesh, "shape": FenceKit._shape(out[0]), "plug": _plug(c), "spec": c}


## Until the inside is there, one sees that it is dark in there.
static func _plug(c: Dictionary) -> ArrayMesh:
	var w: float = c.parts[0].ra + 0.6
	var h: float = c.parts[0].ha + 0.5
	var mid: Vector2 = c.p + c.dir * 1.7
	var side: Vector2 = (c.dir as Vector2).orthogonal() * w
	var a := mid - side
	var b := mid + side
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(a.x, c.z - 0.8, a.y), Vector3(b.x, c.z - 0.8, b.y), Vector3(b.x, c.z + h, b.y), Vector3(a.x, c.z + h, a.y)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Painted on the board over a mine.
static func _board(node: Node3D, c: Dictionary) -> void:
	for e: Array in c.items:
		if e[0] != "cave_portal":
			continue
		for line: Array in [["DANGER", 0.075, 0.0030], ["OLD MINE    KEEP OUT", -0.085, 0.0017]]:
			var l := Label3D.new()
			l.text = line[0]
			l.font_size = 44
			l.pixel_size = line[2]
			l.outline_size = 0
			l.modulate = Color(0.45, 0.13, 0.09)
			l.shaded = true
			l.double_sided = false
			l.visibility_range_end = 40.0
			l.transform = place_of(e) * Transform3D(Basis(Vector3.BACK, 0.05), Vector3(0.1, 2.36, 0.17)) * Transform3D(Basis.IDENTITY, Vector3(0, line[1], 0.036))
			node.add_child(l)


static var _black: StandardMaterial3D

## On the main thread.
static func show(node: Node3D, made: Dictionary) -> void:
	if made.is_empty():
		return
	var mi := MeshInstance3D.new()
	mi.name = "Cave_rock"
	mi.mesh = made.mesh
	mi.material_override = WorldAssets.boulder_material()
	mi.visibility_range_end = Wilds.VIEW
	node.add_child(mi)
	if made.spec.kind == "mine":
		_board(node, made.spec)
	if _black == null:
		_black = StandardMaterial3D.new()
		_black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_black.albedo_color = Color(0.012, 0.013, 0.015)
		_black.cull_mode = BaseMaterial3D.CULL_DISABLED
	var plug := MeshInstance3D.new()
	plug.name = "Cave_plug"
	plug.mesh = made.plug
	plug.material_override = _black
	plug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plug.visibility_range_end = Wilds.VIEW
	node.add_child(plug)
	var body := StaticBody3D.new()
	body.name = "Cave_rock_solid"
	body.collision_layer = FenceKit.SOLID_LAYER
	body.collision_mask = 0
	var faces := CollisionShape3D.new()
	faces.shape = made.shape
	body.add_child(faces)
	node.add_child(body)


# ------------------------------------------------------------------ inside

## {"walls": [mesh, ...], "things": [mesh, ...], "shape", "cells": as Campgrounds.build() has them, "water": mesh or null}
static func inside(t: Dictionary, c: Dictionary) -> Dictionary:
	var box: AABB = c.bb
	var l := Lattice.new(box)
	_hollow(l, c)
	_open(l, t, c)
	var rng := RandomNumberGenerator.new()
	rng.seed = c.seed
	var mine: bool = c.kind == "mine"
	var tint: Color = (TRAPROCK if mine else LIMESTONE)[rng.randi() % 3]
	var hard := PackedVector3Array()
	const PIECE := 24.0              # one mesh for so many meters: what is behind the player isn't drawn
	var pieces := {}
	_surface(l, func(p: Array, n: Vector3, what: int, who: int) -> void:
		if what != 0:
			return
		var mid: Vector3 = (p[0] + p[1] + p[2]) / 3.0
		var key := Vector2i((Vector2(mid.x, mid.z) / PIECE).floor())
		if not pieces.has(key):
			pieces[key] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedColorArray()]
		var out: Array = pieces[key]
		var day := Caves.day_at((c.parts[who] as Caves.Part).from_mouth(Vector2(mid.x, mid.z)))
		var under := n.y > 0.72
		var shade := rng.randf_range(0.88, 1.08)
		var wet := 0.0
		if c.pool != null:
			wet = smoothstep(2.2, 0.2, Vector2(mid.x, mid.z).distance_to(c.pool[0]) - float(c.pool[1])) * float(under)
		var c0 := Color(tint.r * shade, tint.g * shade, tint.b * shade, day)
		for q: Vector3 in p:
			out[0].append(q)
			out[1].append(n)
			out[2].append(Vector2(wet, 1.0 if under else 0.0))
			out[3].append(c0)
			hard.append(q))
	var res := {"walls": [], "things": [], "cells": {}, "water": _pool(c), "tris": hard.size() / 3}
	for key: Vector2i in pieces:
		var e: Array = pieces[key]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = e[0]
		arrays[Mesh.ARRAY_NORMAL] = e[1]
		arrays[Mesh.ARRAY_TEX_UV] = e[2]
		arrays[Mesh.ARRAY_COLOR] = e[3]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		res.walls.append(mesh)
	_things(c, res, hard, PIECE)
	res["shape"] = FenceKit._shape(hard)
	return res


## Everything that stands in it, in one mesh for each piece.
static func _things(c: Dictionary, res: Dictionary, hard: PackedVector3Array, size: float) -> void:
	var pieces := {}
	for q in c.items.size():
		var e: Array = c.items[q]
		var at := place_of(e)
		var m := CampModels.of(e[0]) as CampKit.Model
		var key := Vector2i((Vector2(at.origin.x, at.origin.z) / size).floor())
		if not pieces.has(key):
			pieces[key] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedColorArray(), PackedVector2Array(), PackedInt32Array()]
		var b: Array = pieces[key]
		var from: int = b[0].size()
		var day := Caves.day_at(Caves.from_mouth(c, at.origin + Vector3.UP * 0.5))
		b[0].append_array(at * m.buf.v)
		b[1].append_array(Transform3D(at.basis.orthonormalized(), Vector3.ZERO) * m.buf.n)
		b[2].append_array(m.buf.uv)
		b[3].append_array(m.buf.c)
		var light := PackedVector2Array()
		light.resize(m.buf.v.size())
		light.fill(Vector2(day, 0.0))
		b[4].append_array(light)
		for i in m.buf.idx:
			b[5].append(from + i)
		hard.append_array(at * m.solid)
		if not m.containers.is_empty():
			var it := Campgrounds.Item.new()
			it.name = e[0]
			it.at = at
			it.id = "%s/%d" % [c.id, q]
			it.room = "mine" if e[0] in ["cave_tools", "cave_powder", "cave_cart", "cave_miner"] else "cave_stash" if e[0] in ["cave_trunk", "cave_ammo", "cave_rifles"] else "cave"
			res.cells.get_or_add(Vector2i((Vector2(at.origin.x, at.origin.z) / Campgrounds.CELL).floor()), []).append({"item": it})
	for key: Vector2i in pieces:
		var b: Array = pieces[key]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = b[0]
		arrays[Mesh.ARRAY_NORMAL] = b[1]
		arrays[Mesh.ARRAY_TEX_UV] = b[2]
		arrays[Mesh.ARRAY_COLOR] = b[3]
		arrays[Mesh.ARRAY_TEX_UV2] = b[4]
		arrays[Mesh.ARRAY_INDEX] = b[5]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		res.things.append(mesh)
		res.tris += b[5].size() / 3


## Where an entry of "items" stands: rails lie on the slope, a column is as high as its room.
static func place_of(e: Array) -> Transform3D:
	var way: Vector2 = e[2]
	var b := Campgrounds._facing(way)
	if e[0] == "cave_rails":
		# (z along the way)
		b.z = (b.z + Vector3.UP * float(e[4])).normalized()
		b.y = b.z.cross(b.x)
		b.z *= float(e[3])
	elif e.size() > 3:
		b.y *= float(e[3]) + 0.25
	return Transform3D(b, e[1])


static func _pool(c: Dictionary) -> ArrayMesh:
	if c.pool == null:
		return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p: Vector2 = c.pool[0]
	var n := 22
	for q in n:
		for r: Vector2 in [Vector2(0, 0), Vector2(q, 1), Vector2(q + 1, 1)]:
			var a := TAU * r.x / n
			var far: float = float(c.pool[1]) * (1.0 + 0.10 * sin(a * 3.0 + c.pool[1] * 9.0) + 0.05 * sin(a * 5.0)) * r.y
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(r.y, 0.0))
			st.add_vertex(Vector3(p.x + cos(a) * far, c.pool[2], p.y + sin(a) * far))
	return st.commit()
