class_name FieldTops
extends RefCounted
## Tall crops from far away: where GroundCover's plants end, a field of corn is one block as high as the corn, and
## blueberries, grapes and Christmas trees are long hedges. Near the player it all sinks into the ground
## (field_tops.gdshader). One mesh per tile. Runs on worker threads.

const G = preload("res://scripts/ground_layers.gd")
const TILE := 1000.0
const HIGH := 4.0               ## meters that an alpha of 1 stands for
const VIEW := 1300.0
const LONG := 32.0              ## meters after which hedges and edges follow the ground again

## Crop -> [height, ground texture that its leaves are taken from, meters between two rows of leaves in it, colour].
const BLOCK := {
	FarmData.CORN: [2.0, G.CORN, 0.8, Color(1.10, 1.02, 0.80)],
	FarmData.SUNFLOWERS: [1.6, G.CORN, 0.8, Color(1.55, 1.20, 0.55)],
	FarmData.SORGHUM: [1.15, G.CORN, 0.8, Color(1.35, 0.92, 0.62)],
	FarmData.WHEAT: [0.75, G.WHEAT, 0.2, Color(1.0, 1.0, 1.0)],
	FarmData.RYE: [0.95, G.WHEAT, 0.2, Color(0.95, 0.97, 0.95)],
	FarmData.OATS: [0.75, G.OATS, 0.2, Color(1.0, 1.0, 1.0)],
}
## Crop -> [height, half as wide, texture, meters between the hedges, colour].
const HEDGE := {
	FarmData.BLUEBERRIES: [1.35, 0.62, G.SOY, 4.0, Color(0.92, 0.95, 0.92)],
	FarmData.GRAPES: [1.85, 0.36, G.SOY, 4.0, Color(1.08, 1.02, 0.85)],
	FarmData.CHRISTMAS: [1.45, 0.55, G.SOY, 2.0, Color(0.66, 0.74, 0.70)],
}


static func build(t: Dictionary) -> ArrayMesh:
	var crops: PackedByteArray = t.crops
	var there := {}
	for code: int in BLOCK.keys() + HEDGE.keys():
		for c: int in [code, code + FarmData.TURNED]:
			if crops.has(c):
				there[c] = true
	if there.is_empty():
		return null
	var out := MapTileBuilder.Acc.new()
	var uv2 := PackedVector2Array()
	if there.keys().any(func(c): return BLOCK.has(c & 127)):
		_blocks(t, out, uv2)
	for c: int in there:
		if HEDGE.has(c & 127):
			_hedges(t, c, out, uv2)
	if out.v.is_empty():
		return null
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = out.v
	arr[Mesh.ARRAY_NORMAL] = out.n
	arr[Mesh.ARRAY_COLOR] = out.c
	arr[Mesh.ARRAY_TEX_UV] = out.uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


static func _quad(out: MapTileBuilder.Acc, uv2: PackedVector2Array, p: Array, normal: Vector3, colors: Array, uv: Array, look: Vector2) -> void:
	for q: int in [0, 1, 2, 0, 2, 3]:
		out.v.append(p[q])
		out.n.append(normal)
		out.c.append(colors[q])
		out.uv.append(uv[q])
		uv2.append(look)


static func _blocks(t: Dictionary, out: MapTileBuilder.Acc, uv2: PackedVector2Array) -> void:
	var m: int = t.m
	var cell := TILE / m
	var crops: PackedByteArray = t.crops
	var rows: Vector4 = t.rows
	var tall := PackedFloat32Array()             # per code
	tall.resize(256)
	for crop: int in BLOCK:
		tall[crop] = BLOCK[crop][0]
		tall[crop + FarmData.TURNED] = BLOCK[crop][0]
	# The tops, in squares as big as they fit.
	for y in range(0, m, 8):
		for x in range(0, m, 8):
			_tops(t, crops, tall, m, x, y, 8, out, uv2)
	# The edges, where something lower lies beside: first those that run east to west.
	for way in 2:
		for line in m + 1:
			for side: int in [-1, 0]:
				var there := line + side             # the row with the crop
				var beside := line - 1 - side        # and the one next to it
				if there < 0 or there >= m:
					continue
				var from := -1
				var code := 0
				for k in m + 1:
					var here := 0
					if k < m:
						here = crops[there * m + k] if way == 0 else crops[k * m + there]
						if tall[here] == 0.0:
							here = 0
						elif beside < 0 or beside >= m:
							here = 0                         # goes on in the next tile
						else:
							var next := crops[beside * m + k] if way == 0 else crops[k * m + beside]
							if tall[next] >= tall[here]:
								here = 0
					if here != code or (code and (k - from) * cell >= LONG):
						if code:
							_edge(t, way, line * cell, from * cell, k * cell, 1.0 if side == -1 else -1.0, code, out, uv2)
						from = k
						code = here


static func _tops(t: Dictionary, crops: PackedByteArray, tall: PackedFloat32Array, m: int, x: int, y: int, size: int, out: MapTileBuilder.Acc, uv2: PackedVector2Array) -> void:
	var code := crops[y * m + x]
	var same := true
	for r in range(y, y + size):
		for c in range(r * m + x, r * m + x + size):
			if crops[c] != code:
				same = false
				break
		if not same:
			break
	if not same:
		var half := size / 2
		_tops(t, crops, tall, m, x, y, half, out, uv2)
		_tops(t, crops, tall, m, x + half, y, half, out, uv2)
		_tops(t, crops, tall, m, x, y + half, half, out, uv2)
		_tops(t, crops, tall, m, x + half, y + half, half, out, uv2)
		return
	if tall[code] == 0.0:
		return
	var b: Array = BLOCK[code & 127]
	var cell := TILE / m
	var p := []
	var uv := []
	for o: Vector2i in [Vector2i(0, 0), Vector2i(size, 0), Vector2i(size, size), Vector2i(0, size)]:
		var at := Vector2(x + o.x, y + o.y) * cell
		p.append(Vector3(at.x, MapTileBuilder.height_at(t, at.x, at.y) + b[0], at.y))
		var q := FarmData.across(t.rows, at)
		uv.append(Vector2(q.y, q.x) if code >= FarmData.TURNED else q)
	var color := Color(b[3].r * 0.5, b[3].g * 0.5, b[3].b * 0.5, b[0] / HIGH)
	_quad(out, uv2, p, Vector3.UP, [color, color, color, color], uv, Vector2(b[1], b[2]))


## `way` 0: along the east-west line at v = `line`, from u = a to b; 1: the other way. `out_side` is where it looks.
static func _edge(t: Dictionary, way: int, line: float, a: float, b: float, out_side: float, code: int, out: MapTileBuilder.Acc, uv2: PackedVector2Array) -> void:
	var look: Array = BLOCK[code & 127]
	var p := []
	var ends := [Vector2(a, line), Vector2(b, line)] if way == 0 else [Vector2(line, a), Vector2(line, b)]
	for e: Vector2 in ends:
		var h := MapTileBuilder.height_at(t, e.x, e.y)
		p.append(Vector3(e.x, h - 0.1, e.y))
		p.append(Vector3(e.x, h + look[0], e.y))
	var normal := Vector3(0, 0.35, out_side) if way == 0 else Vector3(out_side, 0.35, 0)
	var top := Color(look[3].r * 0.5, look[3].g * 0.5, look[3].b * 0.5, look[0] / HIGH)
	var low := Color(top.r * 0.42, top.g * 0.44, top.b * 0.42, 0.0)
	# Leaves of one row of the texture, stretched upwards.
	var x := look[2] as float
	_quad(out, uv2, [p[0], p[1], p[3], p[2]], normal.normalized(), [low, top, top, low], [Vector2(x * 0.22, a), Vector2(x * 0.78, a), Vector2(x * 0.78, b), Vector2(x * 0.22, b)], Vector2(look[1], look[2]))


static func _hedges(t: Dictionary, code: int, out: MapTileBuilder.Acc, uv2: PackedVector2Array) -> void:
	var m: int = t.m
	var cell := TILE / m
	var crops: PackedByteArray = t.crops
	var rows: Vector4 = t.rows
	var look: Array = HEDGE[code & 127]
	var turned := code >= FarmData.TURNED
	# The part of the tile where they are, across and along the rows.
	var low := Vector2(INF, INF)
	var high := -low
	var at := crops.find(code)
	while at >= 0:
		var q := FarmData.across(rows, Vector2(at % m + 0.5, at / m + 0.5) * cell)
		q = Vector2(q.y, q.x) if turned else q
		low = low.min(q)
		high = high.max(q)
		at = crops.find(code, at + 1)
	for row in range(floori(low.x / look[3]), ceili(high.x / look[3]) + 1):
		var x: float = (row + 0.5) * look[3]
		var from := NAN
		var along := low.y - cell
		while along <= high.y + cell * 2.0:
			var p := FarmData.place(rows, Vector2(along, x) if turned else Vector2(x, along))
			var here := p.x >= 0.0 and p.y >= 0.0 and p.x < TILE and p.y < TILE and crops[int(p.y / cell) * m + int(p.x / cell)] == code
			if not is_nan(from) and (not here or along - from >= LONG):
				_ridge(t, look, turned, x, from, along, out, uv2)
				from = NAN
			if here and is_nan(from):
				from = along
			along += cell


static func _ridge(t: Dictionary, look: Array, turned: bool, x: float, a: float, b: float, out: MapTileBuilder.Acc, uv2: PackedVector2Array) -> void:
	var p := []
	for along: float in [a, b]:
		for side: float in [-look[1], 0.0, look[1]]:
			var w := FarmData.place(t.rows, Vector2(along, x + side) if turned else Vector2(x + side, along))
			p.append(Vector3(w.x, MapTileBuilder.height_at(t, w.x, w.y) + (look[0] if side == 0.0 else 0.0), w.y))
	var top := Color(look[4].r * 0.5, look[4].g * 0.5, look[4].b * 0.5, look[0] / HIGH)
	var low := Color(top.r * 0.45, top.g * 0.47, top.b * 0.45, 0.0)
	for side in 2:
		var foot: int = side * 2
		var normal: Vector3 = (p[foot] - p[1]) * Vector3(1, 0, 1)
		_quad(out, uv2, [p[foot], p[1], p[4], p[foot + 3]], (normal.normalized() + Vector3.UP * 0.6).normalized(), [low, top, top, low],
			[Vector2(0.0, a), Vector2(look[0], a), Vector2(look[0], b), Vector2(0.0, b)], Vector2(look[2], 0.5))
