class_name AirfieldExterior
extends RefCounted
## The meshes of an airfield (see Airfields): pavement that follows the ground, the paint on it, the lights and signs beside it.
## The planes and all larger things are models that Campgrounds puts there.

const UP := 0.012                       ## of the pavement over the ground (streets lie over it)
const PAINT_UP := 0.024
const ORDER := 2.0
const PAINT_ORDER := 18.0
const PIECE := 250.0                    ## the lights and signs are cut into 4 x 4 pieces
const LIGHTS := 1300.0
const SIGNS := 380.0
const FAR := 1500.0
const CONCRETE := 400.0                 ## see road.gdshader: slabs of six meters
## Runway of asphalt, of concrete, taxiway of asphalt, other concrete, apron of asphalt.
const PAVED := [Color(0.215, 0.215, 0.225), Color(0.60, 0.59, 0.56), Color(0.26, 0.26, 0.265), Color(0.64, 0.63, 0.60), Color(0.30, 0.30, 0.30)]
const PAINTS := [Color(0.86, 0.86, 0.83, 0.6), Color(0.88, 0.70, 0.14, 0.6), Color(0.13, 0.13, 0.135, 0.6), Color(0.70, 0.13, 0.11, 0.6), Color(0.14, 0.30, 0.66, 0.6)]
const PLATES := {"r": Color(0.62, 0.07, 0.07), "b": Color(0.06, 0.06, 0.06), "y": Color(0.62, 0.44, 0.02), "w": Color(0.05, 0.05, 0.05)}


## {"paved": mesh, "paint": mesh, "lights": [meshes], "signs": [meshes], "set": what stands there, for Campgrounds}
static func build(t: Dictionary, near: bool, ground: GroundDrape, gates: Dictionary) -> Dictionary:
	var data: Dictionary = t.get("airfield", {})
	if data.is_empty() and t.get("airfield_plan", {}).get("items", []).is_empty():
		return {}
	var out := {"lights": [], "signs": []}
	if not near:
		out["set"] = Campgrounds.build(t, null, {}, t.airfield_plan)
		out.set.doors = []
		return out
	var acc := MapTileBuilder.Acc.new()
	for p: Array in data.get("p", []):
		_pave(acc, t, ground, p)
	out["paved"] = acc.mesh()
	acc = MapTileBuilder.Acc.new()
	for l: Array in data.get("m", []):
		for q in range(1, l.size() - 3, 2):
			_stripe(acc, ground, Vector2(l[q], l[q + 1]) * 0.01, Vector2(l[q + 2], l[q + 3]) * 0.01, float(l[-1]) * 0.005, PAINTS[int(l[0])], PAINT_UP if int(l[0]) != 2 else PAINT_UP - 0.006, PAINT_ORDER if int(l[0]) != 2 else PAINT_ORDER - 2.0)
	var lamps := {}
	var kits := {}
	for e: Array in data.get("t", []):
		var p := Vector2(e[1], e[2]) * 0.01
		var w := Airfields.way(e[3])
		match String(e[0]):
			"edge", "end", "taxi": _light(lamps, t, p, w, e)
			"sign": _sign(kits, t, p, w, e[4])
			"pad": _pad(acc, ground, p, w, float(e[4]) * 0.01, int(e[5]) == 1)
	out["paint"] = acc.mesh()
	for c: Vector2i in lamps:
		out.lights.append(lamps[c].mesh())
	for c: Vector2i in kits:
		out.signs.append(kits[c].mesh())
	out["set"] = Campgrounds.build(t, ground, gates, t.airfield_plan)
	return out


## p: [surface, the way of its slabs, runs of cells, outlines].
static func _pave(acc: MapTileBuilder.Acc, t: Dictionary, ground: GroundDrape, p: Array) -> void:
	var kind: int = p[0]
	var col := Color(PAVED[kind], 0.0)
	var slab := kind == 1 or kind == 3
	var uv2 := Vector2(ORDER, CONCRETE + 60.0 if slab else 60.0)
	var turn := Transform2D(-deg_to_rad(float(p[1])), Vector2.ZERO)
	var s: float = t.s
	var n: int = t.n
	var f := n / 128.0
	var runs: Array = p[2]
	if f != 1.0:
		for q in range(0, runs.size(), 3):
			ground.patch(acc, PackedVector2Array([Vector2(runs[q + 1], runs[q]) * s * f, Vector2(runs[q + 2], runs[q]) * s * f, Vector2(runs[q + 2], runs[q] + 1) * s * f, Vector2(runs[q + 1], runs[q] + 1) * s * f]), UP, col, uv2, turn.affine_inverse())
	else:
		# Cells that are paved all over are the ground's own triangles, a little higher.
		var cellars := not ground._cellars.is_empty()
		for q in range(0, runs.size(), 3):
			var r := int(runs[q])
			for c in range(int(runs[q + 1]), int(runs[q + 2])):
				if cellars and ground._by_cellar([Vector2(c, r) * s, Vector2(c + 1, r + 1) * s]):
					ground.patch(acc, PackedVector2Array([Vector2(c, r) * s, Vector2(c + 1, r) * s, Vector2(c + 1, r + 1) * s, Vector2(c, r + 1) * s]), UP, col, uv2, turn.affine_inverse())
					continue
				var i := acc.v.size()
				for e: Vector2i in [Vector2i(c, r), Vector2i(c + 1, r), Vector2i(c, r + 1), Vector2i(c + 1, r + 1)]:
					var g := e.y * (n + 1) + e.x
					acc.add(Vector3(e.x * s, ground.h[g] + UP, e.y * s), ground.nrm[g], col, turn * (Vector2(e) * s), uv2)
				acc.idx.append_array([i, i + 1, i + 2, i + 1, i + 3, i + 2])
	for ring: Array in p[3]:
		var pts := PackedVector2Array()
		for q in range(0, ring.size(), 2):
			pts.append(Vector2(ring[q], ring[q + 1]) * 0.01)
		ground.patch(acc, pts, UP, col, uv2, turn.affine_inverse())


## A painted line, cut where it goes over an edge of the ground's triangles.
static func _stripe(acc: MapTileBuilder.Acc, ground: GroundDrape, a: Vector2, b: Vector2, half: float, col: Color, up: float, order: float) -> void:
	var long := a.distance_to(b)
	if long < 0.05:
		return
	var off := (b - a).orthogonal() / long * half
	var cuts := [0.0, 1.0]
	for axis: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
		var x0 := a.dot(axis) / ground.s
		var x1 := b.dot(axis) / ground.s
		if absf(x1 - x0) > 1e-6:
			for k in range(ceili(minf(x0, x1)), floori(maxf(x0, x1)) + 1):
				cuts.append(clampf((k - x0) / (x1 - x0), 0.0, 1.0))
	cuts.sort()
	var before := -1
	var last := -1.0
	for x: float in cuts:
		if (x - last) * long < 0.05:
			continue
		last = x
		var m := a.lerp(b, x)
		var i := acc.v.size()
		for side: float in [1.0, -1.0]:
			var q := m + off * side
			ground._sample(q)
			acc.add(Vector3(q.x, ground._z + up, q.y), ground._nrm, col, Vector2(0.0, 0.3), Vector2(order, 60.0))
		if before >= 0:
			MapTileBuilder._add_tri(acc.idx, acc.v, before, before + 1, i, Vector3.UP)
			MapTileBuilder._add_tri(acc.idx, acc.v, before + 1, i + 1, i, Vector3.UP)
		before = i


## Where helicopters land: a square, a circle and an H.
static func _pad(acc: MapTileBuilder.Acc, ground: GroundDrape, p: Vector2, w: Vector2, half: float, blue: bool) -> void:
	var r := w.orthogonal()
	var col: Color = PAINTS[4 if blue else 0]
	var line := func(a: Vector2, b: Vector2, h: float, c: Color): _stripe(acc, ground, p + r * a.x + w * a.y, p + r * b.x + w * b.y, h, c, PAINT_UP, PAINT_ORDER)
	var e := half - 0.35
	for q in 4:
		var u := Vector2(e, e).rotated(PI * 0.5 * q)
		var v := Vector2(e, e).rotated(PI * 0.5 * (q + 1))
		line.call(u, v, 0.15, PAINTS[1])
	for q in 16:
		var u := Vector2.from_angle(TAU * q / 16.0) * half * 0.78
		var v := Vector2.from_angle(TAU * (q + 1) / 16.0) * half * 0.78
		line.call(u, v, 0.18, col)
	var h := half * 0.40
	for x: float in [-h * 0.62, h * 0.62]:
		line.call(Vector2(x, -h), Vector2(x, h), h * 0.13, PAINTS[0])
	line.call(Vector2(-h * 0.62, 0), Vector2(h * 0.62, 0), h * 0.13, PAINTS[0])


class Lamps:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()

	## An upright block; `shine`: a lamp, see the shader. half: how wide each way.
	func block(mid: Vector3, half: Vector3, col: Color, shine: bool, x := Vector3.RIGHT) -> void:
		var z := x.cross(Vector3.UP)
		for f: Array in [[Vector3.UP, x * half.x, z * half.z, half.y], [x, z * half.z, Vector3.UP * half.y, half.x], [-x, z * half.z, Vector3.UP * half.y, half.x], [z, x * half.x, Vector3.UP * half.y, half.z], [-z, x * half.x, Vector3.UP * half.y, half.z]]:
			var i := v.size()
			var o: Vector3 = f[0] * f[3]
			for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var way: Vector3 = o + f[1] * k.x + f[2] * k.y
				v.append(mid + way)
				n.append(way.normalized() if shine else f[0])
				uv.append(Vector2(way.length(), 0))
				c.append(Color(col, 1.0 if shine else 0.0))
			if (f[1] as Vector3).cross(f[2]).dot(f[0]) > 0.0:
				idx.append_array([i, i + 2, i + 1, i, i + 3, i + 2])
			else:
				idx.append_array([i, i + 1, i + 2, i, i + 2, i + 3])

	func mesh() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m


static func _light(lamps: Dictionary, t: Dictionary, p: Vector2, w: Vector2, e: Array) -> void:
	var c := Vector2i((p / PIECE).floor())
	if not lamps.has(c):
		lamps[c] = Lamps.new()
	var l: Lamps = lamps[c]
	var y := MapTileBuilder.height_at(t, p.x, p.y)
	var foot := Vector3(p.x, y, p.y)
	var x := Vector3(w.x, 0, w.y)
	l.block(foot + Vector3.UP * 0.13, Vector3(0.035, 0.16, 0.035), Color(0.78, 0.34, 0.10) if e[0] != "taxi" else Color(0.16, 0.22, 0.50), false, x)
	var mid := foot + Vector3.UP * 0.34
	match String(e[0]):
		"edge": l.block(mid, Vector3(0.075, 0.07, 0.075), Color(1.0, 0.72, 0.25) if e.size() > 4 and int(e[4]) == 1 else Color(1.0, 0.96, 0.84), true, x)
		"taxi": l.block(mid, Vector3(0.06, 0.07, 0.06), Color(0.20, 0.36, 1.0), true, x)
		_:
			# Green for who comes in, red for who runs out of runway.
			l.block(mid - x * 0.05, Vector3(0.05, 0.07, 0.075), Color(0.15, 0.95, 0.35), true, x)
			l.block(mid + x * 0.06, Vector3(0.045, 0.07, 0.075), Color(1.0, 0.16, 0.12), true, x)


## A sign beside a taxiway: panels in a row, each with letters. w: who reads it looks the other way.
static func _sign(kits: Dictionary, t: Dictionary, p: Vector2, w: Vector2, panels: Array) -> void:
	var c := Vector2i((p / PIECE).floor())
	if not kits.has(c):
		kits[c] = StreetSigns.Kit.new()
	var kit: StreetSigns.Kit = kits[c]
	var wide := 0.0
	for q: Array in panels:
		wide += _width(q[0])
	var look := Vector3(-w.x, 0, -w.y)                  # the way the reader looks
	var r := look.cross(Vector3.UP)
	var foot := Vector3(p.x, MapTileBuilder.height_at(t, p.x, p.y), p.y)
	var high := 0.92
	var mid := foot + Vector3.UP * (0.28 + high * 0.5)
	kit.box(mid - r * 0.0, look, Vector3(wide + 0.08, high + 0.08, 0.24), Color(0.55, 0.56, 0.57), Color(0.55, 0.56, 0.57))
	for x: float in [-wide * 0.35, wide * 0.35]:
		kit.tube(foot + r * x - Vector3.UP * 0.1, foot + r * x + Vector3.UP * 0.3, 0.05, 0.05, 5, Color(0.80, 0.34, 0.10))
	var x := -wide * 0.5
	for q: Array in panels:
		var own := _width(q[0])
		var at := mid + r * (x + own * 0.5) - look * 0.125
		Campgrounds._plate(kit, at, look, Vector2(own, high), PLATES[q[1]])
		Campgrounds._write(kit, at - look * 0.002, look, q[0], 0.52, own * 0.9, PLATES[q[1]], false)
		x += own


static func _width(text: String) -> float:
	return 0.42 + text.length() * 0.42


# ------------------------------------------------------------------ in the scene

static var _lamp_look: ShaderMaterial


static func show(node: Node3D, made: Dictionary, road_material: Material, sign_material: Material) -> void:
	if made.is_empty():
		return
	if _lamp_look == null:
		_lamp_look = ShaderMaterial.new()
		_lamp_look.shader = load("res://shaders/airfield_light.gdshader")
	var list := [[made.get("paved"), road_material, 0.0, "Airfield"], [made.get("paint"), road_material, 0.0, "AirfieldPaint"]]
	for m: ArrayMesh in made.lights:
		list.append([m, _lamp_look, LIGHTS, "AirfieldLights"])
	for m: ArrayMesh in made.signs:
		list.append([m, sign_material, SIGNS, "AirfieldSigns"])
	for e: Array in list:
		if e[0] != null:
			var mi := MeshInstance3D.new()
			mi.name = e[3]
			mi.mesh = e[0]
			mi.material_override = e[1]
			mi.visibility_range_end = e[2]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(mi)
	Campgrounds.show(node, made.get("set", {}), road_material, sign_material, "Airplanes", FAR)
